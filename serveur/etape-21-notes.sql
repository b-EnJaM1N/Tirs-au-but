-- Tirs au but : étape 21, les notes des joueurs et la déstabilisation (29 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 20. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Décisions du porteur du projet (29 décembre, version « accentuée ») : le mode Avancé se joue sur 3 côtés (plus de
-- lucarnes). Un tireur a une Précision et une Puissance de 1 à 5 (sa note = la somme, de 2 à 10, et son prix au marché :
-- 29 crédits pour les 5 tireurs). Un gardien a 6 points entre Main ferme (contre la puissance) et Déstabilisation (1 à 3) :
-- son style vient du gardien recruté (le mur 5 + 1, l'équilibré 4 + 2, le provocateur 3 + 3). La déstabilisation est un
-- pouvoir : le gardien peut gêner autant de tireurs adverses pendant les 5 tirs (1 de plus pour toute la mort subite) ;
-- le tireur déstabilisé perd 3 points de précision sur ce tir.
-- Règles (mêmes que issueN dans jeu/index.html) : raté sur un côté 34 % − 7 % par point de précision (de 2 à 55 %), au
-- milieu la moitié (de 1 à 30 %) ; gardien du mauvais côté : but ; gardien qui a deviné : le tir passe quand même selon
-- Puissance − Main ferme, côté 45 % + 13 % par point d'écart (de 0 à 85 %), milieu 30 % + 10 % (de 0 à 65 %).
-- Seul un jeu à jour demande ce mode ("notes": true) ; les duels déjà commencés finissent avec leurs règles.

alter table public.duels add column if not exists notes boolean not null default false;

-- les notes du marché (mêmes que NOTES dans jeu/index.html) : précision et puissance des tireurs, style des gardiens
-- (0 le mur, 1 l'équilibré, 2 le provocateur)
create or replace function public.tab_marche_n(id text) returns table (p int, f int, style int, gardien boolean)
language sql immutable as $$
  select v.p, v.f, v.s, v.g from (values
    ('varga', 5, 4, 0, false),
    ('barka', 4, 5, 0, false),
    ('ferraz', 5, 5, 0, false),
    ('ndour', 4, 2, 0, false),
    ('holm', 4, 2, 0, false),
    ('tanabe', 5, 1, 0, false),
    ('visser', 3, 2, 0, false),
    ('kessler', 4, 2, 0, false),
    ('chiffon', 4, 3, 0, false),
    ('ferrand', 3, 3, 0, false),
    ('ortega', 2, 3, 0, false),
    ('costa', 2, 4, 0, false),
    ('parpaing', 2, 5, 0, false),
    ('lukolis', 1, 5, 0, false),
    ('haddad', 2, 2, 0, false),
    ('lind', 2, 1, 0, false),
    ('mori', 2, 2, 0, false),
    ('belkir', 3, 1, 0, false),
    ('krantz', 1, 2, 0, false),
    ('petric', 2, 1, 0, false),
    ('marchi', 1, 2, 0, false),
    ('bidault', 1, 1, 0, false),
    ('lapin', 1, 3, 0, false),
    ('moon', 1, 3, 0, false),
    ('brask', 0, 0, 0, true),
    ('reyes', 0, 0, 0, true),
    ('lund', 0, 0, 1, true),
    ('morel', 0, 0, 1, true),
    ('potier', 0, 0, 2, true),
    ('tuck', 0, 0, 2, true)
  ) v(i, p, f, s, g) where v.i = id
$$;

-- l'équipe d'un profil : comme à l'étape 19, mais la 8e case d'un tireur est sa note (2 à 10 : celle du joueur du marché,
-- sinon 5) ; plus de 29 crédits pour les 5 tireurs : ils redeviennent des tireurs à 5, sans joueur du marché
create or replace function public.tab_equipe(e jsonb) returns jsonb
language plpgsql immutable set search_path = public as $$
declare res jsonb := '[]'; x jsonb; i int; niv int; total int := 0; places int[] := '{}'; q int; ok boolean := true;
  nums int[] := '{}'; nu int; fin jsonb; ks jsonb := '[]'; id text; m record;
begin
  if jsonb_typeof(e) is distinct from 'object' or jsonb_typeof(e->'j') is distinct from 'array' then return null; end if;
  if jsonb_array_length(e->'j') < 6 then return null; end if;
  for i in 0..5 loop
    x := e->'j'->i;
    if jsonb_typeof(x) is distinct from 'array' then x := '[]'; end if;
    niv := case when i = 5 then 3 else 5 end; -- le gardien : 3 (sans prix)
    id := case when jsonb_typeof(e->'k') = 'array' and jsonb_typeof(e->'k'->i) = 'string' then e->'k'->>i end;
    select * into m from tab_marche_n(id);
    if found and m.gardien = (i = 5) then
      ks := ks || to_jsonb(id);
      if i < 5 then niv := m.p + m.f; end if;
    else ks := ks || 'null'::jsonb;
    end if;
    if i < 5 then total := total + niv; end if;
    q := tab_nombre(x->8, 7, -1);
    if q < 0 or (i = 5) <> (q = 5) or q = any(places) then ok := false; end if;
    places := places || q;
    nums := nums || tab_nombre(x->9, 99, 0);
    res := res || jsonb_build_array(jsonb_build_array(
      tab_texte(x->0, 12), tab_mesure(x->1, 155, 215), tab_mesure(x->2, 45, 130), tab_nombre(x->3, 6, 0),
      tab_nombre(x->4, 6, 0), tab_nombre(x->5, 4, 0), tab_nombre(x->6, 7, 0), niv));
  end loop;
  if total > 29 then
    for i in 0..4 loop res := jsonb_set(res, array[i::text, '7'], '5'); ks := jsonb_set(ks, array[i::text], 'null'); end loop;
  end if;
  for i in 0..5 loop
    nu := nums[i + 1]; fin := '[]';
    if ok or nu > 0 then fin := fin || case when ok then to_jsonb(places[i + 1]) else 'null'::jsonb end; end if;
    if nu > 0 then fin := fin || to_jsonb(nu); end if;
    res := jsonb_set(res, array[i::text], (res->i) || fin);
  end loop;
  return jsonb_build_object('n', tab_texte(e->'n', 16), 'j', res) || case when jsonb_typeof(e->'k') = 'array' then jsonb_build_object('k', ks) else '{}' end;
end $$;

-- les forces du joueur n° i (0 à 4 : un tireur, {p, f} ; 5 : le gardien, {m, d}) d'un profil (comme forcesProfil dans le jeu)
create or replace function public.tab_force(profil jsonb, i int) returns jsonb
language plpgsql immutable set search_path = public as $$
declare m record;
begin
  select * into m from tab_marche_n(profil->'e'->'k'->>i);
  if i = 5 then
    if found and m.gardien then return (array['{"m": 5, "d": 1}', '{"m": 4, "d": 2}', '{"m": 3, "d": 3}']::jsonb[])[m.style + 1]; end if;
    return '{"m": 4, "d": 2}';
  end if;
  if found and not m.gardien then return jsonb_build_object('p', m.p, 'f', m.f); end if;
  return '{"p": 3, "f": 2}';
end $$;

-- un tir (mêmes règles que issueN dans le jeu) : 'b' but, 'a' arrêt, 'p' poteau, 'h' hors cadre
create or replace function public.tab_issue_n(s int, d int, r1 float8, r2 float8, nt jsonb, g jsonb, destab boolean) returns text
language plpgsql immutable as $$
declare pr float8 := (nt->>'p')::int - case when destab then 3 else 0 end; e float8 := (nt->>'f')::int - (g->>'m')::int;
  rc float8 := least(0.55::float8, greatest(0.02::float8, 0.34::float8 - 0.07::float8 * pr));
  rm float8 := least(0.30::float8, greatest(0.01::float8, 0.17::float8 - 0.035::float8 * pr));
  pc float8 := least(0.85::float8, greatest(0::float8, 0.45::float8 + 0.13::float8 * e));
  pm float8 := least(0.65::float8, greatest(0::float8, 0.30::float8 + 0.10::float8 * e));
begin
  if r1 >= (1 - (case when s = 1 then rm else rc end)) then
    return case when s = 1 or r2 < 0.5 then 'h' else 'p' end;
  end if;
  if s <> d then return 'b'; end if;
  return case when r2 < (case when s = 1 then pm else pc end) then 'b' else 'a' end;
end $$;

-- les déstabilisations qui restent au gardien avant le tir n (son équipe garde les tirs de l'autre) : sa note pendant les
-- 5 tirs, 1 de plus en tout pour la mort subite
create or replace function public.tab_destab_reste(x public.duels, n int) returns int
language plpgsql stable set search_path = public as $$
declare g int := 1 - n % 2; faites int;
begin
  select count(*) into faites from jsonb_array_elements(x.tirs) with ordinality t(v, i)
    where i - 1 < n and (i - 1) % 2 <> g and v->>'x' = 'true';
  return greatest(0, (tab_force(case when g = 0 then x.profil_a else x.profil_b end, 5)->>'d')::int
    + case when n >= 10 then 1 else 0 end - faites);
end $$;

-- le résultat du tir n, avec ou sans déstabilisation (le mode des notes ; sinon comme à l'étape 19)
create or replace function public.tab_resultat_x(x public.duels, n int, s int, d int, destab boolean) returns text
language plpgsql volatile set search_path = public as $$
begin
  if x.notes then
    return tab_issue_n(s, d, random(), random(),
      tab_force(case when n % 2 = 0 then x.profil_a else x.profil_b end, (n / 2) % 5),
      tab_force(case when n % 2 = 0 then x.profil_b else x.profil_a end, 5), destab);
  end if;
  return tab_resultat(x, n, s, d);
end $$;

-- un tir joué : {s, d, p, r}, plus "x": true s'il a été déstabilisé
create or replace function public.tab_avec_x(tir jsonb, destab boolean) returns jsonb
language sql immutable as $$ select case when destab then tir || '{"x": true}' else tir end $$;

-- un plan « en un bloc » : comme à l'étape 13, plus les déstabilisations choisies pour les 10 tirs de l'ami ("x", facultatif)
create or replace function public.tab_plan(p jsonb) returns jsonb
language sql immutable set search_path = public as $$
  select case when jsonb_typeof(p->'t') = 'array' and jsonb_typeof(p->'g') = 'array'
    and jsonb_array_length(p->'t') = 10 and jsonb_array_length(p->'g') = 10
    and (select bool_and((x #>> '{}') ~ '^[0-4]$') from jsonb_array_elements((p->'t') || (p->'g')) x)
    then jsonb_build_object('t', p->'t', 'g', p->'g') || case when jsonb_typeof(p->'x') = 'array' and jsonb_array_length(p->'x') = 10
      and (select bool_and(jsonb_typeof(x) = 'boolean') from jsonb_array_elements(p->'x') x) then jsonb_build_object('x', p->'x') else '{}' end end
$$;

-- comme à l'étape 19 ; dans le mode des notes, le gardien déstabilise les tirs choisis dans son plan (en mort subite :
-- tout de suite, s'il lui en reste)
create or replace function public.tab_finir_bloc(x public.duels) returns jsonb
language plpgsql volatile set search_path = public as $$
declare tirs jsonb := x.tirs; n int; s int; d int; cote int; pt jsonb; pg jsonb; dx boolean;
  zg int := case when x.avance and x.zones = 5 then 3 else x.zones end;
begin
  loop
    exit when tab_bilan(tirs) is not null;
    n := jsonb_array_length(tirs);
    exit when n >= 400; -- garde-fou (au hasard, la séance finit bien avant)
    cote := case when n > 0 and (tirs->-1->'d' is null or tirs->-1->'d' = 'null'::jsonb) then (n - 1) % 2 else n % 2 end;
    pt := case when cote = 0 then x.plan_a else x.plan_b end; pg := case when cote = 0 then x.plan_b else x.plan_a end;
    if n > 0 and (tirs->-1->'d' is null or tirs->-1->'d' = 'null'::jsonb) then
      n := n - 1; s := (tirs->n->>'s')::int; tirs := tirs - n; -- tir en attente : on garde le tir, le plongeon vient du plan
    else s := tab_choix(pt, 't', n / 2, x.zones);
    end if;
    d := tab_choix(pg, 'g', n / 2, zg);
    x.tirs := tirs; -- (tab_resultat lit les profils du duel)
    dx := x.notes and (n >= 10 or coalesce(pg->'x'->>(n / 2) = 'true', false)) and tab_destab_reste(x, n) > 0;
    tirs := tirs || jsonb_build_array(tab_avec_x(jsonb_build_object('s', s, 'd', d, 'p', null, 'r', tab_resultat_x(x, n, s, d, dx)), dx));
  end loop;
  return tirs;
end $$;

-- lancer un défi : un jeu à jour demande le mode des notes avec "avance": true et "notes": true (3 zones)
create or replace function public.tab_creer(profil jsonb, s int, px int default null, py int default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; av boolean := coalesce(profil->>'avance' = 'true', false);
begin
  if qui is null then raise exception 'non connecté'; end if;
  if not coalesce(tab_zone(s), false) then raise exception 'zone invalide'; end if;
  perform tab_echeances(qui);
  if (select count(*) from duels where a = qui and not fini) >= 20 then raise exception 'trop de défis en cours'; end if;
  insert into duels (a, profil_a, tirs, avance, egal) values (qui, tab_profil(profil), jsonb_build_array(tab_tir(s, px, py)),
    av, coalesce(profil->>'egal' = 'true', false)) returning * into x;
  if av and profil->>'notes' = 'true' then update duels set zones = 3, notes = true where id = x.id returning * into x;
  elsif av and profil->>'cinq' = 'true' then update duels set zones = 5 where id = x.id returning * into x; end if;
  if s >= x.zones then raise exception 'zone invalide'; end if; -- (le défi n'est pas gardé)
  return tab_vue(x, qui);
end $$;
create or replace function public.tab_bloc_creer(profil jsonb, plan jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; pl jsonb := tab_plan(plan); av boolean := coalesce(profil->>'avance' = 'true', false);
begin
  if qui is null then raise exception 'non connecté'; end if;
  if pl is null then raise exception 'plan invalide'; end if;
  perform tab_echeances(qui);
  if (select count(*) from duels where a = qui and not fini) >= 20 then raise exception 'trop de défis en cours'; end if;
  insert into duels (a, profil_a, bloc, plan_a, avance, egal) values (qui, tab_profil(profil), true, pl, av,
    coalesce(profil->>'egal' = 'true', false))
    returning * into x;
  if av and profil->>'notes' = 'true' then update duels set zones = 3, notes = true where id = x.id returning * into x;
  elsif av and profil->>'cinq' = 'true' then update duels set zones = 5 where id = x.id returning * into x; end if;
  return tab_vue(x, qui);
end $$;
create or replace function public.tab_direct_creer(profil jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; av boolean := coalesce(profil->>'avance' = 'true', false);
begin
  if qui is null then raise exception 'non connecté'; end if;
  perform tab_echeances(qui);
  if (select count(*) from duels where a = qui and not fini) >= 20 then raise exception 'trop de défis en cours'; end if;
  insert into duels (a, profil_a, tirs, avance, direct, zones, notes) values (qui, tab_profil(profil), '[]', av, true,
    case when av and profil->>'cinq' = 'true' and profil->>'notes' is distinct from 'true' then 5 else 3 end,
    av and profil->>'notes' = 'true') returning * into x;
  return tab_vue(x, qui);
end $$;

-- comme à l'étape 20 ; le tir garde la déstabilisation choisie par le gardien (s'il lui en reste)
create or replace function public.tab_direct_resoudre(x public.duels) returns public.duels
language plpgsql volatile set search_path = public as $$
declare n int := jsonb_array_length(x.tirs); s int; d int; g smallint; dx boolean;
  zg int := case when x.avance and x.zones = 5 then 3 else x.zones end; -- ancien mode Avancé : le gardien a 3 choix
begin
  s := coalesce((x.coup->>'s')::int, floor(random() * x.zones)::int);
  d := coalesce((x.coup->>'d')::int, floor(random() * zg)::int);
  dx := x.notes and coalesce(x.coup->>'x' = 'true', false) and tab_destab_reste(x, n) > 0;
  x.tirs := x.tirs || jsonb_build_array(tab_avec_x(jsonb_build_object('s', s, 'd', d, 'p', case when x.coup ? 's' then x.coup->'p' end,
    'r', tab_resultat_x(x, n, s, d, dx)), dx));
  x.coup := '{}';
  g := tab_bilan(x.tirs);
  if g is not null then x.fini := true; x.gagnant := g; x.echeance := null; end if;
  return x;
end $$;

-- comme à l'étape 20, plus « destab » : le gardien déstabilise le tireur (tout de suite, avant même de choisir son
-- plongeon : z peut alors être vide ; le tireur le voit pendant qu'il choisit)
drop function if exists public.tab_direct_coup(uuid, int, int, int, int);
create or replace function public.tab_direct_coup(duel uuid, n int, z int, px int default null, py int default null, destab boolean default false) returns jsonb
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
      if destab and x.notes and not x.coup ? 'x' and tab_destab_reste(x, n) > 0 then x.coup := (x.coup - 'pa' - 'pb') || '{"x": true}'; end if;
      if z is not null then
        if z < 0 or z >= zg then raise exception 'zone invalide'; end if;
        x.coup := (x.coup - 'pa' - 'pb') || jsonb_build_object('d', z);
      elsif not destab then raise exception 'zone invalide';
      end if;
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

-- comme à l'étape 20, plus « destab » : le gardien qui plonge peut déstabiliser ce tir (s'il lui en reste)
drop function if exists public.tab_jouer(uuid, int, int, int, int);
create or replace function public.tab_jouer(duel uuid, d int, s int default null, px int default null, py int default null, destab boolean default false) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; moi int; n int; g smallint; plonge boolean := false; tir jsonb; dx boolean;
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
    dx := destab and x.notes and tab_destab_reste(x, n - 1) > 0;
    tir := tab_avec_x(tir || jsonb_build_object('d', d, 'r', tab_resultat_x(x, n - 1, (tir->>'s')::int, d, dx)), dx);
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

-- comme à l'étape 20, plus le mode des notes (« notes ») et, en direct, la déstabilisation du tir en cours (« destab » :
-- les deux joueurs la voient tout de suite)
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
    'zones', x.zones, 'egal', x.egal, 'bloc', x.bloc, 'avance', x.avance, 'notes', x.notes,
    'direct', x.direct, 'reste', case when x.direct and not x.fini and x.echeance is not null then round(extract(epoch from (x.echeance - now())) * 1000) end,
    'choisi', x.direct and moi is not null and case when n % 2 = moi then x.coup ? 's' else x.coup ? 'd' end,
    'pret', x.direct and moi is not null and x.coup ? case moi when 0 then 'pa' else 'pb' end,
    'destab', x.direct and x.coup ? 'x',
    'pour', case when x.invite is not null and x.b is null then coalesce((select profil from joueurs where id = x.invite), '{"nom": "Joueur"}') end,
    'pour_moi', x.invite is not null and x.invite = qui and x.b is null);
end $$;

revoke all on function public.tab_marche_n(text), public.tab_equipe(jsonb), public.tab_force(jsonb, int),
  public.tab_issue_n(int, int, float8, float8, jsonb, jsonb, boolean), public.tab_destab_reste(public.duels, int),
  public.tab_resultat_x(public.duels, int, int, int, boolean), public.tab_avec_x(jsonb, boolean), public.tab_plan(jsonb),
  public.tab_finir_bloc(public.duels), public.tab_direct_resoudre(public.duels), public.tab_vue(public.duels, uuid)
  from public, anon, authenticated;
revoke all on function public.tab_creer(jsonb, int, int, int), public.tab_bloc_creer(jsonb, jsonb), public.tab_direct_creer(jsonb),
  public.tab_direct_coup(uuid, int, int, int, int, boolean), public.tab_jouer(uuid, int, int, int, int, boolean) from public, anon;
grant execute on function public.tab_creer(jsonb, int, int, int), public.tab_bloc_creer(jsonb, jsonb), public.tab_direct_creer(jsonb),
  public.tab_direct_coup(uuid, int, int, int, int, boolean), public.tab_jouer(uuid, int, int, int, int, boolean) to authenticated;
