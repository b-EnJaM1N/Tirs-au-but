-- Tirs au but : étape 13, le match « en un bloc » (17 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 12. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Chacun prépare d'avance ses 5 tirs et ses 5 plongeons, plus 5 de réserve pour la mort subite ; au-delà, le hasard
-- choisit (des réserves en boucle pourraient se répéter à l'infini). Quand les deux plans sont là, le serveur joue tout le match d'un coup (mêmes règles, mêmes niveaux).
-- Les plans ne sont jamais montrés. tab_finir_bloc sait aussi finir un match commencé tir par tir (pour la ligue).

alter table public.duels add column if not exists bloc boolean not null default false;
alter table public.duels add column if not exists plan_a jsonb;
alter table public.duels add column if not exists plan_b jsonb;

-- un plan valable : {"t": 10 zones de tir, "g": 10 zones de plongeon}, zones de 0 à 4 ; sinon null
create or replace function public.tab_plan(p jsonb) returns jsonb
language sql immutable set search_path = public as $$
  select case when jsonb_typeof(p->'t') = 'array' and jsonb_typeof(p->'g') = 'array'
    and jsonb_array_length(p->'t') = 10 and jsonb_array_length(p->'g') = 10
    and (select bool_and((x #>> '{}') ~ '^[0-4]$') from jsonb_array_elements((p->'t') || (p->'g')) x)
    then jsonb_build_object('t', p->'t', 'g', p->'g') end
$$;

-- le n-ième choix d'un plan (n à partir de 0) : les 5 premiers, puis la réserve (5 à 9), puis le hasard
create or replace function public.tab_choix(plan jsonb, cle text, n int) returns int
language sql volatile as $$
  select case when n < 10 then (plan->cle->>n)::int else floor(random() * 5)::int end
$$;

-- joue avec les plans tout ce qui reste du match (le plongeon d'un tir en attente, puis les tirs suivants)
create or replace function public.tab_finir_bloc(x public.duels) returns jsonb
language plpgsql volatile set search_path = public as $$
declare tirs jsonb := x.tirs; n int; s int; d int; nt int := 3; ng int := 3; cote int; pt jsonb; pg jsonb;
begin
  loop
    exit when tab_bilan(tirs) is not null;
    n := jsonb_array_length(tirs);
    exit when n >= 400; -- garde-fou (au hasard, la séance finit bien avant)
    cote := case when n > 0 and (tirs->-1->'d' is null or tirs->-1->'d' = 'null'::jsonb) then (n - 1) % 2 else n % 2 end;
    pt := case when cote = 0 then x.plan_a else x.plan_b end; pg := case when cote = 0 then x.plan_b else x.plan_a end;
    if n > 0 and (tirs->-1->'d' is null or tirs->-1->'d' = 'null'::jsonb) then
      n := n - 1; s := (tirs->n->>'s')::int; tirs := tirs - n; -- tir en attente : on garde le tir, le plongeon vient du plan
    else s := tab_choix(pt, 't', n / 2);
    end if;
    d := tab_choix(pg, 'g', n / 2);
    if not x.egal then
      nt := tab_niveau(case when cote = 0 then x.profil_a else x.profil_b end, (n / 2) % 5);
      ng := tab_niveau(case when cote = 0 then x.profil_b else x.profil_a end, 5);
    end if;
    tirs := tirs || jsonb_build_array(jsonb_build_object('s', s, 'd', d, 'p', null, 'r', tab_issue(s, d, random(), random(), nt, ng)));
  end loop;
  return tirs;
end $$;

-- comme à l'étape 5, plus « en un bloc »
create or replace function public.tab_vue(x public.duels, qui uuid) returns jsonb
language plpgsql stable set search_path = public as $$
declare moi int := case when qui = x.a then 0 when qui = x.b then 1 end; tirs jsonb := x.tirs; n int := jsonb_array_length(x.tirs);
  vu_ami timestamptz := case moi when 0 then x.vu_b when 1 then x.vu_a end;
begin
  if n > 0 and not x.fini and (tirs->-1->'d' is null or tirs->-1->'d' = 'null'::jsonb) and moi is distinct from (n - 1) % 2 then
    tirs := jsonb_set(tirs, array[(n - 1)::text], '{"s": null, "d": null, "p": null}');
  end if;
  return jsonb_build_object('id', x.id, 'moi', moi, 'joueurs', jsonb_build_array(x.profil_a, x.profil_b), 'tirs', tirs,
    'tour', case when x.fini then null else tab_tour(x.tirs) end, 'limite', x.limite, 'fini', x.fini,
    'gagnant', x.gagnant, 'forfait', x.forfait, 'maj', x.maj, 'ami_la', coalesce(vu_ami > now() - interval '15 seconds', false),
    'zones', x.zones, 'egal', x.egal, 'bloc', x.bloc);
end $$;

-- lancer un défi « en un bloc », avec son plan
create or replace function public.tab_bloc_creer(profil jsonb, plan jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; pl jsonb := tab_plan(plan);
begin
  if qui is null then raise exception 'non connecté'; end if;
  if pl is null then raise exception 'plan invalide'; end if;
  perform tab_echeances(qui);
  if (select count(*) from duels where a = qui and not fini) >= 20 then raise exception 'trop de défis en cours'; end if;
  insert into duels (a, profil_a, bloc, plan_a, egal) values (qui, tab_profil(profil), true, pl, coalesce(profil->>'egal' = 'true', false))
    returning * into x;
  return tab_vue(x, qui);
end $$;

-- l'ami accepte avec son plan : le match se joue aussitôt
create or replace function public.tab_bloc_jouer(duel uuid, profil jsonb, plan jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; pl jsonb := tab_plan(plan); t jsonb;
begin
  if qui is null then raise exception 'non connecté'; end if;
  if pl is null then raise exception 'plan invalide'; end if;
  perform tab_echeances(qui);
  select * into x from duels where id = duel for update;
  if not found then raise exception 'duel introuvable'; end if;
  if not x.bloc or x.fini or x.b is not null or x.a = qui or x.limite < now() then return tab_vue(x, qui); end if;
  x.b := qui; x.profil_b := tab_profil(profil); x.plan_b := pl;
  t := tab_finir_bloc(x);
  update duels set b = x.b, profil_b = x.profil_b, plan_b = pl, tirs = t, fini = true, gagnant = tab_bilan(t), maj = now()
    where id = duel returning * into x;
  return tab_vue(x, qui);
end $$;

-- comme à l'étape 1 : un défi « en un bloc » ne se rejoint qu'avec un plan (tab_bloc_jouer)
create or replace function public.tab_rejoindre(duel uuid, profil jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels;
begin
  if qui is null then raise exception 'non connecté'; end if;
  update duels set b = qui, profil_b = tab_profil(profil), limite = now() + interval '24 hours', maj = now()
    where id = duel and b is null and a <> qui and not fini and not bloc and limite > now() returning * into x;
  if not found then select * into x from duels where id = duel; end if;
  if not found then return null; end if;
  return tab_vue(x, qui);
end $$;

-- comme à l'étape 5 : pas de coup par coup dans un défi « en un bloc »
create or replace function public.tab_jouer(duel uuid, d int, s int default null, px int default null, py int default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; moi int; n int; g smallint; plonge boolean := false; tir jsonb; nt int := 3; ng int := 3;
begin
  if qui is null then raise exception 'non connecté'; end if;
  perform tab_echeances(qui);
  select * into x from duels where id = duel for update;
  if not found then raise exception 'duel introuvable'; end if;
  moi := case when qui = x.a then 0 when qui = x.b then 1 end;
  if moi is null or x.fini or x.bloc or tab_tour(x.tirs) <> moi then raise exception 'pas ton tour'; end if;
  n := jsonb_array_length(x.tirs);
  if n > 0 and (x.tirs->-1->'d' is null or x.tirs->-1->'d' = 'null'::jsonb) then
    if d is null or d < 0 or d >= x.zones then raise exception 'zone invalide'; end if;
    if not x.egal then
      nt := tab_niveau(case when (n - 1) % 2 = 0 then x.profil_a else x.profil_b end, ((n - 1) / 2) % 5);
      ng := tab_niveau(case when (n - 1) % 2 = 0 then x.profil_b else x.profil_a end, 5);
    end if;
    tir := x.tirs->(n - 1);
    tir := tir || jsonb_build_object('d', d, 'r', case when x.zones = 5 then tab_issue((tir->>'s')::int, d, random(), random(), nt, ng)
      when (tir->>'s')::int <> d then 'b' else 'a' end);
    x.tirs := jsonb_set(x.tirs, array[(n - 1)::text], tir);
    plonge := true;
  end if;
  g := tab_bilan(x.tirs);
  if g is null and (s is not null or not plonge) then
    if s is null or s < 0 or s >= x.zones then raise exception 'zone invalide'; end if;
    x.tirs := x.tirs || jsonb_build_array(tab_tir(s, px, py));
  end if;
  update duels set tirs = x.tirs, fini = g is not null, gagnant = g, limite = now() + interval '24 hours', maj = now()
    where id = duel returning * into x;
  return tab_vue(x, qui);
end $$;

revoke all on function public.tab_plan(jsonb), public.tab_choix(jsonb, text, int), public.tab_finir_bloc(public.duels),
  public.tab_vue(public.duels, uuid), public.tab_bloc_creer(jsonb, jsonb), public.tab_bloc_jouer(uuid, jsonb, jsonb),
  public.tab_rejoindre(uuid, jsonb), public.tab_jouer(uuid, int, int, int, int) from public, anon, authenticated;
grant execute on function public.tab_bloc_creer(jsonb, jsonb), public.tab_bloc_jouer(uuid, jsonb, jsonb),
  public.tab_rejoindre(uuid, jsonb), public.tab_jouer(uuid, int, int, int, int) to authenticated;
