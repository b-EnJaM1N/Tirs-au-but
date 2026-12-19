-- Tirs au but : étape 20, le vrai duel en direct (19 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 19. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Décisions du porteur du projet : un nouveau format « En direct » (à côté de « Tir par tir » et « En un bloc ») : les deux
-- joueurs jouent le même tir au même moment, avec le même chrono ; le tireur choisit son tir pendant que le gardien choisit
-- son plongeon, puis les deux voient le tir ensemble. On ne peut pas choisir son coup à l'avance. Si un joueur ne choisit pas
-- à temps (chrono fini, téléphone en veille, connexion perdue), le hasard choisit pour lui et le match continue.
-- Le temps : 5 secondes pour choisir (7 en mode Avancé), puis 5 secondes pour voir le tir, et le tir suivant commence.
-- Avant le 1er tir : jusqu'à 1 minute pour regarder la feuille de match (on commence plus tôt si les deux sont prêts).
-- Les choix du tir en cours restent cachés (colonne « coup ») jusqu'à ce que les deux aient choisi.

alter table public.duels add column if not exists direct boolean not null default false;
alter table public.duels add column if not exists coup jsonb not null default '{}';
alter table public.duels add column if not exists echeance timestamptz; -- fin du chrono du tir en cours

-- le temps pour choisir, et le temps entre deux tirs (temps pour choisir + 5 s pour voir le tir)
create or replace function public.tab_direct_delai(x public.duels) returns interval
language sql immutable as $$ select case when x.avance then interval '7 seconds' else interval '5 seconds' end $$;
create or replace function public.tab_direct_cycle(x public.duels) returns interval
language sql immutable set search_path = public as $$ select interval '5 seconds' + tab_direct_delai(x) $$;

-- joue le tir en cours avec les choix reçus (le hasard pour ce qui manque)
create or replace function public.tab_direct_resoudre(x public.duels) returns public.duels
language plpgsql volatile set search_path = public as $$
declare n int := jsonb_array_length(x.tirs); s int; d int; g smallint;
  zg int := case when x.avance and x.zones = 5 then 3 else x.zones end; -- nouveau mode Avancé : le gardien a 3 choix
begin
  s := coalesce((x.coup->>'s')::int, floor(random() * x.zones)::int);
  d := coalesce((x.coup->>'d')::int, floor(random() * zg)::int);
  x.tirs := x.tirs || jsonb_build_array(jsonb_build_object('s', s, 'd', d, 'p', case when x.coup ? 's' then x.coup->'p' end,
    'r', tab_resultat(x, n, s, d)));
  x.coup := '{}';
  g := tab_bilan(x.tirs);
  if g is not null then x.fini := true; x.gagnant := g; x.echeance := null; end if;
  return x;
end $$;

-- joue les tirs dont le chrono est fini (2 s de marge pour la connexion) ; « tout » : jusqu'à la fin du match
create or replace function public.tab_direct_avancer(x public.duels, tout boolean) returns public.duels
language plpgsql volatile set search_path = public as $$
begin
  loop
    exit when x.fini or x.b is null or x.echeance is null or jsonb_array_length(x.tirs) >= 400;
    exit when not tout and now() <= x.echeance + interval '2 seconds';
    x := tab_direct_resoudre(x);
    if not x.fini then x.echeance := x.echeance + tab_direct_cycle(x); end if;
  end loop;
  return x;
end $$;

-- comme à l'étape 14 ; avant, les duels en direct abandonnés depuis 24 h sont finis au hasard
create or replace function public.tab_echeances(qui uuid) returns void
language plpgsql security definer set search_path = public as $$
declare r duels;
begin
  for r in select * from duels where direct and not fini and b is not null and limite < now() and (a = qui or b = qui) for update loop
    r := tab_direct_avancer(r, true);
    update duels set tirs = r.tirs, coup = r.coup, echeance = r.echeance, fini = r.fini, gagnant = r.gagnant, maj = now() where id = r.id;
  end loop;
  update duels set fini = true, maj = now(),
    forfait = b is not null,
    gagnant = case when b is null then null else 1 - tab_tour(tirs) end
  where not fini and limite < now() and (a = qui or b = qui or invite = qui);
end $$;

-- lancer un défi en direct (aucun tir choisi d'avance) ; le mode Avancé comme à l'étape 19
create or replace function public.tab_direct_creer(profil jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; av boolean := coalesce(profil->>'avance' = 'true', false);
begin
  if qui is null then raise exception 'non connecté'; end if;
  perform tab_echeances(qui);
  if (select count(*) from duels where a = qui and not fini) >= 20 then raise exception 'trop de défis en cours'; end if;
  insert into duels (a, profil_a, tirs, avance, direct, zones) values (qui, tab_profil(profil), '[]', av, true,
    case when av and profil->>'cinq' = 'true' then 5 else 3 end) returning * into x;
  return tab_vue(x, qui);
end $$;

-- comme à l'étape 14 ; en direct, le chrono du 1er tir démarre (1 minute de feuille de match au plus, puis le temps de choisir)
create or replace function public.tab_rejoindre(duel uuid, profil jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels;
begin
  if qui is null then raise exception 'non connecté'; end if;
  update duels set b = qui, profil_b = tab_profil(profil), limite = now() + interval '24 hours', maj = now(), vu_b = now(),
    echeance = case when direct then now() + interval '60 seconds' + case when avance then interval '7 seconds' else interval '5 seconds' end end,
    coup = '{}'
    where id = duel and b is null and a <> qui and not fini and not bloc and limite > now() and (invite is null or invite = qui) returning * into x;
  if not found then select * into x from duels where id = duel; end if;
  if not found then return null; end if;
  return tab_vue(x, qui);
end $$;

-- un duel en direct, vu par un joueur : joue d'abord les tirs dont le chrono est fini, et note qu'il est là
create or replace function public.tab_direct_voir(duel uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; moi int;
begin
  if qui is null then raise exception 'non connecté'; end if;
  perform tab_echeances(qui);
  select * into x from duels where id = duel for update;
  if not found then return null; end if;
  moi := case when qui = x.a then 0 when qui = x.b then 1 end;
  if x.direct then x := tab_direct_avancer(x, false); end if;
  update duels set tirs = x.tirs, coup = x.coup, echeance = x.echeance, fini = x.fini, gagnant = x.gagnant,
    vu_a = case when moi = 0 then now() else vu_a end, vu_b = case when moi = 1 then now() else vu_b end
    where id = duel returning * into x;
  return tab_vue(x, qui);
end $$;

-- prêt (feuille de match vue) : quand les deux le sont, le 1er tir commence 3 s plus tard
create or replace function public.tab_direct_pret(duel uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; moi int;
begin
  if qui is null then raise exception 'non connecté'; end if;
  select * into x from duels where id = duel for update;
  if not found then raise exception 'duel introuvable'; end if;
  moi := case when qui = x.a then 0 when qui = x.b then 1 end;
  if moi is null or not x.direct then raise exception 'pas ce duel'; end if;
  if not x.fini and x.b is not null and jsonb_array_length(x.tirs) = 0 and x.echeance is not null then
    x.coup := x.coup || jsonb_build_object(case moi when 0 then 'pa' else 'pb' end, true);
    if x.coup ? 'pa' and x.coup ? 'pb' then
      x.coup := '{}'; x.echeance := least(x.echeance, now() + interval '3 seconds' + tab_direct_delai(x));
    end if;
  end if;
  update duels set coup = x.coup, echeance = x.echeance, maj = now(),
    vu_a = case when moi = 0 then now() else vu_a end, vu_b = case when moi = 1 then now() else vu_b end
    where id = duel returning * into x;
  return tab_vue(x, qui);
end $$;

-- le choix d'un joueur pour le tir n (z : sa zone ; px, py : l'endroit touché, pour le tireur). Refusé en silence si ce
-- tir est déjà joué (trop tard : le hasard a choisi). Quand les deux ont choisi, le tir est joué tout de suite.
create or replace function public.tab_direct_coup(duel uuid, n int, z int, px int default null, py int default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; moi int; zg int;
begin
  if qui is null then raise exception 'non connecté'; end if;
  select * into x from duels where id = duel for update;
  if not found then raise exception 'duel introuvable'; end if;
  moi := case when qui = x.a then 0 when qui = x.b then 1 end;
  if moi is null or not x.direct then raise exception 'pas ce duel'; end if;
  x := tab_direct_avancer(x, false);
  zg := case when x.avance and x.zones = 5 then 3 else x.zones end;
  if not x.fini and x.b is not null and x.echeance is not null and jsonb_array_length(x.tirs) = n then
    if n % 2 = moi then
      if z is null or z < 0 or z >= x.zones then raise exception 'zone invalide'; end if;
      x.coup := (x.coup - 'pa' - 'pb') || jsonb_build_object('s', z, 'p', case when px between 0 and 100 and py between 0 and 100 then jsonb_build_array(px, py) end);
    else
      if z is null or z < 0 or z >= zg then raise exception 'zone invalide'; end if;
      x.coup := (x.coup - 'pa' - 'pb') || jsonb_build_object('d', z);
    end if;
    if x.coup ? 's' and x.coup ? 'd' then
      x := tab_direct_resoudre(x);
      if not x.fini then x.echeance := now() + tab_direct_cycle(x); end if;
    end if;
  end if;
  update duels set tirs = x.tirs, coup = x.coup, echeance = x.echeance, fini = x.fini, gagnant = x.gagnant,
    limite = now() + interval '24 hours', maj = now(),
    vu_a = case when moi = 0 then now() else vu_a end, vu_b = case when moi = 1 then now() else vu_b end
    where id = duel returning * into x;
  return tab_vue(x, qui);
end $$;

-- comme à l'étape 17 ; un duel en direct se joue avec tab_direct_coup
create or replace function public.tab_jouer(duel uuid, d int, s int default null, px int default null, py int default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; moi int; n int; g smallint; plonge boolean := false; tir jsonb;
begin
  if qui is null then raise exception 'non connecté'; end if;
  perform tab_echeances(qui);
  select * into x from duels where id = duel for update;
  if not found then raise exception 'duel introuvable'; end if;
  moi := case when qui = x.a then 0 when qui = x.b then 1 end;
  if moi is null or x.fini or x.bloc or x.direct or tab_tour(x.tirs) <> moi then raise exception 'pas ton tour'; end if;
  n := jsonb_array_length(x.tirs);
  if n > 0 and (x.tirs->-1->'d' is null or x.tirs->-1->'d' = 'null'::jsonb) then
    if d is null or d < 0 or d >= x.zones then raise exception 'zone invalide'; end if;
    tir := x.tirs->(n - 1);
    tir := tir || jsonb_build_object('d', d, 'r', tab_resultat(x, n - 1, (tir->>'s')::int, d));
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

-- comme à l'étape 17, plus le direct : le temps qui reste (« reste », en millièmes de seconde), si j'ai déjà choisi pour le
-- tir en cours (« choisi ») et si je suis prêt (« pret ») ; les choix du tir en cours ne sont jamais montrés
create or replace function public.tab_vue(x public.duels, qui uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare moi int := case when qui = x.a then 0 when qui = x.b then 1 end; tirs jsonb := x.tirs; n int := jsonb_array_length(x.tirs);
  vu_ami timestamptz := case moi when 0 then x.vu_b when 1 then x.vu_a end;
begin
  if n > 0 and not x.fini and (tirs->-1->'d' is null or tirs->-1->'d' = 'null'::jsonb) and moi is distinct from (n - 1) % 2 then
    tirs := jsonb_set(tirs, array[(n - 1)::text], '{"s": null, "d": null, "p": null}');
  end if;
  return jsonb_build_object('id', x.id, 'moi', moi, 'joueurs', jsonb_build_array(x.profil_a, x.profil_b), 'tirs', tirs,
    'tour', case when x.fini then null else tab_tour(x.tirs) end, 'limite', x.limite, 'fini', x.fini,
    'gagnant', x.gagnant, 'forfait', x.forfait, 'maj', x.maj, 'ami_la', coalesce(vu_ami > now() - interval '15 seconds', false),
    'zones', x.zones, 'egal', x.egal, 'bloc', x.bloc, 'avance', x.avance,
    'direct', x.direct, 'reste', case when x.direct and not x.fini and x.echeance is not null then round(extract(epoch from (x.echeance - now())) * 1000) end,
    'choisi', x.direct and moi is not null and case when n % 2 = moi then x.coup ? 's' else x.coup ? 'd' end,
    'pret', x.direct and moi is not null and x.coup ? case moi when 0 then 'pa' else 'pb' end,
    'pour', case when x.invite is not null and x.b is null then coalesce((select profil from joueurs where id = x.invite), '{"nom": "Joueur"}') end,
    'pour_moi', x.invite is not null and x.invite = qui and x.b is null);
end $$;

revoke all on function public.tab_direct_delai(public.duels), public.tab_direct_cycle(public.duels),
  public.tab_direct_resoudre(public.duels), public.tab_direct_avancer(public.duels, boolean), public.tab_echeances(uuid),
  public.tab_vue(public.duels, uuid) from public, anon, authenticated;
revoke all on function public.tab_direct_creer(jsonb), public.tab_rejoindre(uuid, jsonb), public.tab_direct_voir(uuid),
  public.tab_direct_pret(uuid), public.tab_direct_coup(uuid, int, int, int, int), public.tab_jouer(uuid, int, int, int, int) from public, anon;
grant execute on function public.tab_direct_creer(jsonb), public.tab_rejoindre(uuid, jsonb), public.tab_direct_voir(uuid),
  public.tab_direct_pret(uuid), public.tab_direct_coup(uuid, int, int, int, int), public.tab_jouer(uuid, int, int, int, int) to authenticated;
