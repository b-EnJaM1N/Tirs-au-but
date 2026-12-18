-- Tirs au but : étape 19, le nouveau mode Avancé (18 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 18. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Décisions du porteur du projet : le mode Normal reste à 3 zones ; le mode Avancé devient :
--   le tireur a 5 choix (0 bas gauche, 1 milieu, 2 bas droite, 3 lucarne gauche, 4 lucarne droite), le gardien 3
--   (0 gauche, 1 milieu, 2 droite : un côté couvre le bas et la lucarne de ce côté) ;
--   tireurs de 1 à 3 étoiles : ★ ni précis ni puissant, ★★ précis OU puissant (profil fixe), ★★★ les deux ;
--   tous les gardiens ont le même niveau ; 10 crédits pour les 5 tireurs, plus de remplaçants.
--   Précis : rate en bas 3 %, au milieu 2 %, en lucarne 15 % (sinon 10, 6 et 25 %).
--   Puissant : une lucarne devinée passe quand même 75 % du temps (sinon 15 %). Bas ou milieu deviné : arrêté.
-- Mêmes règles que issue5 dans jeu/index.html. Les duels déjà commencés (cartes, ou anciens 5 zones) finissent avec
-- leurs règles. Seul un jeu à jour demande ce mode ("cinq": true) : un ancien jeu garde l'ancien mode Avancé.

-- les joueurs du marché, nouvelle échelle (même liste que MARCHE dans jeu/index.html) : étoiles, gardien, profil
-- ('p' précis, 'f' puissant, pour les ★★)
create or replace function public.tab_marche5(id text) returns table (etoiles int, gardien boolean, profil text)
language sql immutable as $$
  select v.e, v.g, v.p from (values
    ('varga', 3, false, ''), ('barka', 3, false, ''), ('ferraz', 3, false, ''),
    ('ndour', 2, false, 'p'), ('holm', 2, false, 'p'), ('ferrand', 2, false, 'f'), ('tanabe', 2, false, 'p'),
    ('visser', 2, false, 'p'), ('ortega', 2, false, 'f'), ('kessler', 2, false, 'p'), ('costa', 2, false, 'f'),
    ('chiffon', 2, false, 'p'), ('parpaing', 2, false, 'f'), ('lukolis', 2, false, 'f'),
    ('haddad', 1, false, ''), ('lind', 1, false, ''), ('mori', 1, false, ''), ('belkir', 1, false, ''),
    ('krantz', 1, false, ''), ('petric', 1, false, ''), ('marchi', 1, false, ''), ('bidault', 1, false, ''),
    ('lapin', 1, false, ''), ('moon', 1, false, ''),
    ('brask', 1, true, ''), ('lund', 1, true, ''), ('morel', 1, true, ''), ('reyes', 1, true, ''),
    ('potier', 1, true, ''), ('tuck', 1, true, '')
  ) v(i, e, g, p) where v.i = id
$$;

-- l'équipe d'un profil : comme à l'étape 17, avec 1 à 3 étoiles par tireur et 10 crédits ; trop de crédits : les 5
-- tireurs passent à 2 étoiles, sans joueur du marché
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
    niv := case when i = 5 then 3 else least(3, greatest(1, tab_nombre(x->7, 5, 2))) end; -- le gardien : toujours 3
    id := case when jsonb_typeof(e->'k') = 'array' and jsonb_typeof(e->'k'->i) = 'string' then e->'k'->>i end;
    select * into m from tab_marche5(id);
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
  if total > 10 then
    for i in 0..4 loop res := jsonb_set(res, array[i::text, '7'], '2'); ks := jsonb_set(ks, array[i::text], 'null'); end loop;
  end if;
  for i in 0..5 loop
    nu := nums[i + 1]; fin := '[]';
    if ok or nu > 0 then fin := fin || case when ok then to_jsonb(places[i + 1]) else 'null'::jsonb end; end if;
    if nu > 0 then fin := fin || to_jsonb(nu); end if;
    res := jsonb_set(res, array[i::text], (res->i) || fin);
  end loop;
  return jsonb_build_object('n', tab_texte(e->'n', 16), 'j', res) || case when jsonb_typeof(e->'k') = 'array' then jsonb_build_object('k', ks) else '{}' end;
end $$;

-- le niveau du tireur n° i (0 à 4) d'un profil : 'e' étoiles (1 à 3), 'p' précis, 'f' puissant (comme nivDe dans le jeu)
create or replace function public.tab_niv5(profil jsonb, i int) returns jsonb
language plpgsql immutable set search_path = public as $$
declare x text := profil->'e'->'j'->i->>7; e int := 2; pr text := 'p'; m record;
begin
  select * into m from tab_marche5(profil->'e'->'k'->>i);
  if found and not m.gardien then e := m.etoiles; pr := m.profil;
  elsif jsonb_typeof(profil->'e'->'j'->i) = 'array' and x ~ '^[0-9]{1,3}$' then e := least(3, greatest(1, x::int));
  end if;
  return jsonb_build_object('e', e, 'p', e = 3 or (e = 2 and pr <> 'f'), 'f', e = 3 or (e = 2 and pr = 'f'));
end $$;

-- un tir du nouveau mode Avancé (mêmes règles que issue5 dans le jeu) : 'b' but, 'a' arrêt, 'p' poteau, 'h' hors cadre
create or replace function public.tab_issue5(s int, d int, r1 float8, r2 float8, nv jsonb) returns text
language plpgsql immutable as $$
declare cote int[] := array[0, 1, 2, 0, 2]; rate float8[];
begin
  rate := case when (nv->>'p')::boolean then array[.03, .02, .03, .15, .15] else array[.10, .06, .10, .25, .25] end;
  if r1 >= 1 - rate[s + 1] then
    return case when s >= 3 then case when r2 < .4 then 'p' else 'h' end when s = 1 then 'h' else 'p' end;
  end if;
  if cote[s + 1] <> cote[d + 1] then return 'b'; end if;
  if s < 3 then return 'a'; end if;
  return case when r2 < case when (nv->>'f')::boolean then .75 else .15 end then 'b' else 'a' end;
end $$;

-- le résultat d'un tir n du duel x : le nouveau mode Avancé, sinon comme à l'étape 18
create or replace function public.tab_resultat(x public.duels, n int, s int, d int) returns text
language plpgsql volatile set search_path = public as $$
declare pt jsonb := case when n % 2 = 0 then x.profil_a else x.profil_b end; pg jsonb := case when n % 2 = 0 then x.profil_b else x.profil_a end;
  nt int := 3; ng int := 3;
begin
  if x.avance and x.zones = 5 then return tab_issue5(s, d, random(), random(), tab_niv5(pt, (n / 2) % 5)); end if;
  if x.zones = 5 then
    if not x.egal then nt := tab_niveau(pt, (n / 2) % 5); ng := tab_niveau(pg, 5); end if;
    return tab_issue(s, d, random(), random(), nt, ng);
  end if;
  if x.avance then return tab_issue3(s, d, random(), random(), tab_carte(pt, (n / 2) % 5), array[15, 15, 15, 15]); end if;
  return case when s <> d then 'b' else 'a' end;
end $$;

-- comme à l'étape 17 ; dans le nouveau mode Avancé, le gardien plonge parmi 3 zones (le tireur en a 5)
create or replace function public.tab_finir_bloc(x public.duels) returns jsonb
language plpgsql volatile set search_path = public as $$
declare tirs jsonb := x.tirs; n int; s int; d int; cote int; pt jsonb; pg jsonb;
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
    tirs := tirs || jsonb_build_array(jsonb_build_object('s', s, 'd', d, 'p', null, 'r', tab_resultat(x, n, s, d)));
  end loop;
  return tirs;
end $$;

-- lancer un défi : un jeu à jour demande le nouveau mode Avancé avec "avance": true et "cinq": true (5 zones de tir)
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
  if av and profil->>'cinq' = 'true' then update duels set zones = 5 where id = x.id returning * into x; end if;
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
  if av and profil->>'cinq' = 'true' then update duels set zones = 5 where id = x.id returning * into x; end if;
  return tab_vue(x, qui);
end $$;

revoke all on function public.tab_marche5(text), public.tab_equipe(jsonb), public.tab_niv5(jsonb, int),
  public.tab_issue5(int, int, float8, float8, jsonb), public.tab_resultat(public.duels, int, int, int),
  public.tab_finir_bloc(public.duels) from public, anon, authenticated;
revoke all on function public.tab_creer(jsonb, int, int, int), public.tab_bloc_creer(jsonb, jsonb) from public, anon;
grant execute on function public.tab_creer(jsonb, int, int, int), public.tab_bloc_creer(jsonb, jsonb) to authenticated;
