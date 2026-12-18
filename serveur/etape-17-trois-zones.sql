-- Tirs au but : étape 17, 3 zones partout (18 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 16. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Décisions du porteur du projet : plus de lucarnes, 3 zones (0 gauche, 1 milieu, 2 droite), et deux modes, choisis par
-- celui qui lance le défi :
--   « Normal » : le gardien plonge du bon côté, arrêt ; sinon, but (pas de niveaux, pas de tir raté) ;
--   « Avancé » : les cartes des joueurs (notes sur 20) comptent, mêmes règles que dans le jeu (voir tab_issue3).
-- Les duels déjà commencés à 5 zones finissent avec leurs règles.

alter table public.duels alter column zones set default 3;
alter table public.duels add column if not exists avance boolean not null default false;

-- les joueurs du marché (même liste que MARCHE dans jeu/index.html) : étoiles, gardien, carte
-- tireur : [précision gauche, précision droite, puissance gauche, puissance droite, sang-froid, condition]
-- gardien : [détente à sa gauche, détente à sa droite, présence, condition]
create or replace function public.tab_marche(id text) returns table (etoiles int, gardien boolean, carte int[])
language sql immutable as $$
  select v.e, v.g, v.c from (values
    ('varga', 5, false, array[17, 17, 15, 15, 20, 17]),
    ('barka', 5, false, array[18, 17, 19, 17, 15, 15]),
    ('ferraz', 5, false, array[17, 17, 17, 16, 18, 16]),
    ('ndour', 4, false, array[16, 16, 14, 14, 20, 15]),
    ('holm', 4, false, array[17, 17, 14, 14, 17, 15]),
    ('ferrand', 4, false, array[16, 15, 17, 16, 14, 16]),
    ('tanabe', 4, false, array[18, 18, 12, 12, 16, 16]),
    ('visser', 3, false, array[15, 15, 15, 15, 15, 15]),
    ('haddad', 3, false, array[15, 15, 14, 14, 15, 18]),
    ('ortega', 3, false, array[15, 14, 15, 15, 16, 15]),
    ('lind', 3, false, array[14, 15, 15, 15, 15, 17]),
    ('mori', 3, false, array[14, 14, 15, 15, 19, 15]),
    ('belkir', 3, false, array[16, 14, 15, 13, 13, 16]),
    ('kessler', 3, false, array[15, 15, 15, 14, 14, 18]),
    ('costa', 2, false, array[12, 12, 18, 17, 13, 15]),
    ('krantz', 2, false, array[14, 14, 13, 13, 12, 18]),
    ('petric', 2, false, array[15, 15, 14, 14, 15, 10]),
    ('marchi', 2, false, array[15, 14, 13, 12, 12, 17]),
    ('bidault', 1, false, array[13, 13, 13, 13, 13, 13]),
    ('lapin', 1, false, array[11, 11, 16, 16, 15, 12]),
    ('moon', 1, false, array[13, 12, 16, 14, 14, 10]),
    ('chiffon', 4, false, array[18, 17, 13, 12, 17, 15]),
    ('parpaing', 4, false, array[15, 17, 15, 17, 16, 16]),
    ('lukolis', 2, false, array[11, 12, 18, 19, 13, 16]),
    ('brask', 5, true, array[16, 16, 15, 13]),
    ('lund', 4, true, array[15, 16, 14, 15]),
    ('morel', 3, true, array[15, 15, 15, 15]),
    ('reyes', 3, true, array[14, 14, 18, 14]),
    ('potier', 2, true, array[14, 17, 13, 16]),
    ('tuck', 1, true, array[13, 13, 17, 17])
  ) v(i, e, g, c) where v.i = id
$$;

-- l'équipe d'un profil : comme à l'étape 16, plus « k » (s'il est envoyé), le joueur du marché de chacun des 6 (ou null) ; un joueur du
-- marché a ses étoiles à lui (le gardien : toujours 3), et le budget de 15 crédits s'applique ensuite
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
    niv := case when i = 5 then 3 else greatest(1, tab_nombre(x->7, 5, 3)) end; -- le gardien : toujours 3
    id := case when jsonb_typeof(e->'k') = 'array' and jsonb_typeof(e->'k'->i) = 'string' then e->'k'->>i end;
    select * into m from tab_marche(id);
    if found and m.gardien = (i = 5) then
      ks := ks || to_jsonb(id);
      if i < 5 then niv := m.etoiles; end if;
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
  if total > 15 then -- trop de crédits pour les 5 tireurs : tous au niveau 3, sans carte du marché
    for i in 0..4 loop res := jsonb_set(res, array[i::text, '7'], '3'); ks := jsonb_set(ks, array[i::text], 'null'); end loop;
  end if;
  for i in 0..5 loop
    nu := nums[i + 1]; fin := '[]';
    if ok or nu > 0 then fin := fin || case when ok then to_jsonb(places[i + 1]) else 'null'::jsonb end; end if;
    if nu > 0 then fin := fin || to_jsonb(nu); end if;
    res := jsonb_set(res, array[i::text], (res->i) || fin);
  end loop;
  return jsonb_build_object('n', tab_texte(e->'n', 16), 'j', res) || case when jsonb_typeof(e->'k') = 'array' then jsonb_build_object('k', ks) else '{}' end;
end $$;

-- la carte du joueur n° i (0 à 4 : tireurs, 5 : gardien) d'un profil : celle du marché, sinon tirée de ses étoiles
-- (note 12 + étoiles partout) ; gardien sans carte : 15 partout
create or replace function public.tab_carte(profil jsonb, i int) returns int[]
language sql immutable set search_path = public as $$
  select coalesce((select m.carte from tab_marche(profil->'e'->'k'->>i) m where m.gardien = (i = 5)),
    case when i = 5 then array[15, 15, 15, 15] else array_fill(12 + tab_niveau(profil, i), array[6]) end)
$$;

-- un tir en mode Avancé (mêmes règles que issue3 dans le jeu) : c carte du tireur, g carte du gardien
--   tir sur un côté cadré (50 + 2,5 × précision de ce côté) % du temps (99 % au plus), raté : poteau ou au-dessus ;
--   au milieu, on rate trois fois moins (au-dessus) ;
--   tir cadré et deviné : sur un côté, il passe quand même (10 + 5 × (puissance − 10)) % du temps, moins 3 points par point
--   de détente du gardien au-dessus de 15 (entre 0 et 95 %) ; au milieu, 2,4 % par point de puissance au-dessus de 15.
create or replace function public.tab_issue3(s int, d int, r1 float8, r2 float8, c int[], g int[]) returns text
language plpgsql immutable as $$
declare x float8[]; pass float8[]; pm float8 := ((50 + 2.5 * c[1]) + (50 + 2.5 * c[2])) / 2; pu float8 := (c[3] + c[4]) / 2.0;
begin
  x := array[least(.99, (50 + 2.5 * c[1]) / 100), least(.995, 1 - (100 - pm) / 300), least(.99, (50 + 2.5 * c[2]) / 100)];
  -- zone 0 (gauche du tireur) : à droite du gardien
  pass := array[greatest(0, least(95, 10 + 5 * (c[3] - 10) - 3 * (g[2] - 15))) / 100.0, greatest(0, pu - 15) * .024,
    greatest(0, least(95, 10 + 5 * (c[4] - 10) - 3 * (g[1] - 15))) / 100.0];
  if r1 >= x[s + 1] then return case when s = 1 or r2 < .5 then 'h' else 'p' end; end if;
  return case when d = s and r2 >= pass[s + 1] then 'a' else 'b' end;
end $$;

-- le résultat d'un tir n (0, 1, …) du duel x, tiré au moment du plongeon
create or replace function public.tab_resultat(x public.duels, n int, s int, d int) returns text
language plpgsql volatile set search_path = public as $$
declare pt jsonb := case when n % 2 = 0 then x.profil_a else x.profil_b end; pg jsonb := case when n % 2 = 0 then x.profil_b else x.profil_a end;
  nt int := 3; ng int := 3;
begin
  if x.zones = 5 then
    if not x.egal then nt := tab_niveau(pt, (n / 2) % 5); ng := tab_niveau(pg, 5); end if;
    return tab_issue(s, d, random(), random(), nt, ng);
  end if;
  if x.avance then return tab_issue3(s, d, random(), random(), tab_carte(pt, (n / 2) % 5), tab_carte(pg, 5)); end if;
  return case when s <> d then 'b' else 'a' end;
end $$;

-- le n-ième choix d'un plan (n à partir de 0) : les 5 premiers, puis la réserve (5 à 9), puis le hasard parmi z zones
create or replace function public.tab_choix(plan jsonb, cle text, n int, z int) returns int
language sql volatile as $$
  select case when n < 10 then least((plan->cle->>n)::int, z - 1) else floor(random() * z)::int end
$$;

-- comme à l'étape 13, avec le nombre de zones et le mode du duel
create or replace function public.tab_finir_bloc(x public.duels) returns jsonb
language plpgsql volatile set search_path = public as $$
declare tirs jsonb := x.tirs; n int; s int; d int; cote int; pt jsonb; pg jsonb;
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
    d := tab_choix(pg, 'g', n / 2, x.zones);
    x.tirs := tirs; -- (tab_resultat lit les profils du duel)
    tirs := tirs || jsonb_build_array(jsonb_build_object('s', s, 'd', d, 'p', null, 'r', tab_resultat(x, n, s, d)));
  end loop;
  return tirs;
end $$;


-- lancer un défi tir par tir, ou en un bloc : le mode Avancé si le profil le demande ("avance": true)
create or replace function public.tab_creer(profil jsonb, s int, px int default null, py int default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels;
begin
  if qui is null then raise exception 'non connecté'; end if;
  if not coalesce(tab_zone(s), false) then raise exception 'zone invalide'; end if;
  perform tab_echeances(qui);
  if (select count(*) from duels where a = qui and not fini) >= 20 then raise exception 'trop de défis en cours'; end if;
  insert into duels (a, profil_a, tirs, avance, egal) values (qui, tab_profil(profil), jsonb_build_array(tab_tir(s, px, py)),
    coalesce(profil->>'avance' = 'true', false), coalesce(profil->>'egal' = 'true', false)) returning * into x;
  if s >= x.zones then raise exception 'zone invalide'; end if; -- 3 zones : 0, 1 ou 2 (le défi n'est pas gardé)
  return tab_vue(x, qui);
end $$;
create or replace function public.tab_bloc_creer(profil jsonb, plan jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; pl jsonb := tab_plan(plan);
begin
  if qui is null then raise exception 'non connecté'; end if;
  if pl is null then raise exception 'plan invalide'; end if;
  perform tab_echeances(qui);
  if (select count(*) from duels where a = qui and not fini) >= 20 then raise exception 'trop de défis en cours'; end if;
  insert into duels (a, profil_a, bloc, plan_a, avance, egal) values (qui, tab_profil(profil), true, pl, coalesce(profil->>'avance' = 'true', false),
    coalesce(profil->>'egal' = 'true', false))
    returning * into x;
  return tab_vue(x, qui);
end $$;

-- comme à l'étape 13, le résultat venant de tab_resultat
create or replace function public.tab_jouer(duel uuid, d int, s int default null, px int default null, py int default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; moi int; n int; g smallint; plonge boolean := false; tir jsonb;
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

-- comme à l'étape 14, plus le mode (« avance »)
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
    'pour', case when x.invite is not null and x.b is null then coalesce((select profil from joueurs where id = x.invite), '{"nom": "Joueur"}') end,
    'pour_moi', x.invite is not null and x.invite = qui and x.b is null);
end $$;

revoke all on function public.tab_choix(jsonb, text, int, int), public.tab_finir_bloc(public.duels), public.tab_marche(text),
  public.tab_equipe(jsonb), public.tab_carte(jsonb, int), public.tab_issue3(int, int, float8, float8, int[], int[]),
  public.tab_resultat(public.duels, int, int, int), public.tab_vue(public.duels, uuid) from public, anon, authenticated;
revoke all on function public.tab_creer(jsonb, int, int, int), public.tab_jouer(uuid, int, int, int, int), public.tab_bloc_creer(jsonb, jsonb) from public, anon;
grant execute on function public.tab_creer(jsonb, int, int, int), public.tab_jouer(uuid, int, int, int, int), public.tab_bloc_creer(jsonb, jsonb) to authenticated;
