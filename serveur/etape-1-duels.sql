-- Tirs au but (jeu à part, serveur Supabase séparé de HandSlam) — étape 1 : les duels entre amis.
-- À coller dans l'éditeur SQL du projet Supabase du jeu. Peut être relancé sans danger.
-- Chaque téléphone a un identifiant anonyme (Authentication → « Allow anonymous sign-ins »).
-- La table n'est lisible par personne : tout passe par les fonctions ci-dessous, qui vérifient les règles
-- et cachent le tir de l'adversaire tant qu'on n'a pas plongé.

create table if not exists public.duels (
  id uuid primary key default gen_random_uuid(),
  a uuid not null,                         -- celui qui lance le défi (il tire en premier)
  b uuid,                                  -- l'ami, une fois qu'il a ouvert le lien
  profil_a jsonb not null,
  profil_b jsonb,
  tirs jsonb not null default '[]',        -- [{s: zone du tir, d: zone du plongeon (null en attente), p: [x, y] 0..100}]
  limite timestamptz not null default now() + interval '24 hours', -- celui qui doit jouer a jusque-là
  fini boolean not null default false,
  gagnant smallint,                        -- 0 = a, 1 = b, null = pas de vainqueur (défi jamais accepté)
  forfait boolean not null default false,
  cree timestamptz not null default now(),
  maj timestamptz not null default now()
);
create index if not exists duels_a on public.duels (a, maj desc);
create index if not exists duels_b on public.duels (b, maj desc);
alter table public.duels enable row level security;
revoke all on public.duels from anon, authenticated;

-- Score et fin de la séance (mêmes règles que le jeu : 5 tirs chacun, arrêt dès qu'on ne peut plus être rattrapé,
-- puis mort subite).
create or replace function public.tab_bilan(tirs jsonb) returns smallint
language plpgsql immutable set search_path = public as $$
declare buts int[] := array[0, 0]; pris int[] := array[0, 0]; k int := 0; t jsonb; j int; reste0 int; reste1 int;
begin
  for t in select value from jsonb_array_elements(tirs) loop
    exit when t->'d' is null or t->'d' = 'null'::jsonb;
    j := k % 2 + 1; pris[j] := pris[j] + 1;
    if (t->>'s') <> (t->>'d') then buts[j] := buts[j] + 1; end if;
    k := k + 1;
  end loop;
  if pris[1] <= 5 and pris[2] <= 5 then
    reste0 := 5 - pris[1]; reste1 := 5 - pris[2];
    if buts[1] > buts[2] + reste1 then return 0; end if;
    if buts[2] > buts[1] + reste0 then return 1; end if;
    if pris[1] = 5 and pris[2] = 5 and buts[1] <> buts[2] then return case when buts[1] > buts[2] then 0 else 1 end; end if;
  elsif pris[1] = pris[2] and buts[1] <> buts[2] then
    return case when buts[1] > buts[2] then 0 else 1 end;
  end if;
  return null;
end $$;

-- À qui de jouer (0 = a, 1 = b) : le gardien du tir en attente, sinon le prochain tireur.
create or replace function public.tab_tour(tirs jsonb) returns smallint
language sql immutable set search_path = public as $$
  select case
    when jsonb_array_length(tirs) > 0 and (tirs->-1->'d' is null or tirs->-1->'d' = 'null'::jsonb)
      then (1 - (jsonb_array_length(tirs) - 1) % 2)::smallint
    else (jsonb_array_length(tirs) % 2)::smallint end
$$;

-- Nom et maillot nettoyés (rien d'autre n'est gardé).
create or replace function public.tab_profil(p jsonb) returns jsonb
language plpgsql immutable set search_path = public as $$
declare m jsonb := coalesce(p->'m', '{}'); c text; res jsonb; num int;
begin
  num := case when (m->>'num') ~ '^[0-9]{1,2}$' then greatest(1, (m->>'num')::int) else 1 end;
  res := jsonb_build_object(
    'u', left(regexp_replace(coalesce(p->>'u', ''), '[^A-Za-z0-9]', '', 'g'), 12),
    'nom', coalesce(nullif(left(regexp_replace(coalesce(p->>'nom', ''), '[<>&"]', '', 'g'), 12), ''), 'Joueur'),
    'm', jsonb_build_object(
      'motif', case when (m->>'motif') in ('uni', 'rayures', 'cerceaux', 'moitie', 'echarpe', 'damier', 'manches', 'chevron') then m->>'motif' else 'uni' end,
      'num', num));
  foreach c in array array['c1', 'c2', 'c3'] loop
    res := jsonb_set(res, array['m', c], to_jsonb(case when (m->>c) ~ '^#[0-9a-fA-F]{6}$' then m->>c else '#ffffff' end));
  end loop;
  return res;
end $$;

create or replace function public.tab_zone(z int) returns boolean language sql immutable as $$ select z in (0, 1, 2) $$;
create or replace function public.tab_tir(s int, px int, py int) returns jsonb language sql immutable as $$
  select jsonb_build_object('s', s, 'd', null, 'p', case when px between 0 and 100 and py between 0 and 100 then jsonb_build_array(px, py) end)
$$;

-- Délai dépassé : celui qui devait jouer perd par forfait (un défi jamais accepté est simplement annulé).
create or replace function public.tab_echeances(qui uuid) returns void
language sql security definer set search_path = public as $$
  update duels set fini = true, maj = now(),
    forfait = b is not null,
    gagnant = case when b is null then null else 1 - tab_tour(tirs) end
  where not fini and limite < now() and (a = qui or b = qui)
$$;

-- Ce qu'un joueur voit d'un duel : le tir en attente reste caché à celui qui doit plonger (et à un visiteur).
create or replace function public.tab_vue(x public.duels, qui uuid) returns jsonb
language plpgsql stable set search_path = public as $$
declare moi int := case when qui = x.a then 0 when qui = x.b then 1 end; tirs jsonb := x.tirs; n int := jsonb_array_length(x.tirs);
begin
  if n > 0 and not x.fini and (tirs->-1->'d' is null or tirs->-1->'d' = 'null'::jsonb) and moi is distinct from (n - 1) % 2 then
    tirs := jsonb_set(tirs, array[(n - 1)::text], '{"s": null, "d": null, "p": null}');
  end if;
  return jsonb_build_object('id', x.id, 'moi', moi, 'joueurs', jsonb_build_array(x.profil_a, x.profil_b), 'tirs', tirs,
    'tour', case when x.fini then null else tab_tour(x.tirs) end, 'limite', x.limite, 'fini', x.fini,
    'gagnant', x.gagnant, 'forfait', x.forfait, 'maj', x.maj);
end $$;

-- Lancer un défi : le créateur tire tout de suite son premier tir.
create or replace function public.tab_creer(profil jsonb, s int, px int default null, py int default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels;
begin
  if qui is null then raise exception 'non connecté'; end if;
  if not tab_zone(s) then raise exception 'zone invalide'; end if;
  perform tab_echeances(qui);
  if (select count(*) from duels where a = qui and not fini) >= 20 then raise exception 'trop de défis en cours'; end if;
  insert into duels (a, profil_a, tirs) values (qui, tab_profil(profil), jsonb_build_array(tab_tir(s, px, py))) returning * into x;
  return tab_vue(x, qui);
end $$;

-- Voir un duel (lien d'invitation, ou un de ses duels).
create or replace function public.tab_duel(duel uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels;
begin
  if qui is null then raise exception 'non connecté'; end if;
  perform tab_echeances(qui);
  select * into x from duels where id = duel;
  if not found then return null; end if;
  return tab_vue(x, qui);
end $$;

-- L'ami accepte le défi en ouvrant le lien.
create or replace function public.tab_rejoindre(duel uuid, profil jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels;
begin
  if qui is null then raise exception 'non connecté'; end if;
  update duels set b = qui, profil_b = tab_profil(profil), limite = now() + interval '24 hours', maj = now()
    where id = duel and b is null and a <> qui and not fini and limite > now() returning * into x;
  if not found then select * into x from duels where id = duel; end if;
  if not found then return null; end if;
  return tab_vue(x, qui);
end $$;

-- Jouer son tour : plonger sur le tir en attente (d), puis tirer le sien (s) si la séance continue. Les deux peuvent se
-- faire en un appel ou en deux (d'abord le plongeon, pour voir le résultat, puis le tir).
create or replace function public.tab_jouer(duel uuid, d int, s int default null, px int default null, py int default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; moi int; n int; g smallint; plonge boolean := false;
begin
  if qui is null then raise exception 'non connecté'; end if;
  perform tab_echeances(qui);
  select * into x from duels where id = duel for update;
  if not found then raise exception 'duel introuvable'; end if;
  moi := case when qui = x.a then 0 when qui = x.b then 1 end;
  if moi is null or x.fini or tab_tour(x.tirs) <> moi then raise exception 'pas ton tour'; end if;
  n := jsonb_array_length(x.tirs);
  if n > 0 and (x.tirs->-1->'d' is null or x.tirs->-1->'d' = 'null'::jsonb) then
    if not tab_zone(d) then raise exception 'zone invalide'; end if;
    x.tirs := jsonb_set(x.tirs, array[(n - 1)::text, 'd'], to_jsonb(d));
    plonge := true;
  end if;
  g := tab_bilan(x.tirs);
  if g is null and (s is not null or not plonge) then
    if not tab_zone(s) then raise exception 'zone invalide'; end if;
    x.tirs := x.tirs || jsonb_build_array(tab_tir(s, px, py));
  end if;
  update duels set tirs = x.tirs, fini = g is not null, gagnant = g, limite = now() + interval '24 hours', maj = now()
    where id = duel returning * into x;
  return tab_vue(x, qui);
end $$;

-- Ses duels, les plus récents d'abord.
create or replace function public.tab_mes_duels() returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid();
begin
  if qui is null then raise exception 'non connecté'; end if;
  perform tab_echeances(qui);
  return coalesce((select jsonb_agg(tab_vue(x, qui) order by x.maj desc)
    from (select * from duels where a = qui or b = qui order by maj desc limit 30) x), '[]');
end $$;

-- Seuls les joueurs connectés (anonymes compris) appellent ces fonctions ; les autres restent internes.
revoke all on function public.tab_bilan(jsonb), public.tab_tour(jsonb), public.tab_profil(jsonb), public.tab_zone(int),
  public.tab_tir(int, int, int), public.tab_echeances(uuid), public.tab_vue(public.duels, uuid),
  public.tab_creer(jsonb, int, int, int), public.tab_duel(uuid), public.tab_rejoindre(uuid, jsonb),
  public.tab_jouer(uuid, int, int, int, int), public.tab_mes_duels() from public, anon, authenticated;
grant execute on function public.tab_creer(jsonb, int, int, int), public.tab_duel(uuid), public.tab_rejoindre(uuid, jsonb),
  public.tab_jouer(uuid, int, int, int, int), public.tab_mes_duels() to authenticated;
