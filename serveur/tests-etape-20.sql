-- Tests de etape-20-direct.sql (après les étapes 1 à 20).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.qui(uid text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', uid, false); execute format('set role %I', case when uid = '' then 'anon' else 'authenticated' end); end $$;
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
drop function if exists public.tab_jouer(uuid, int, int, int, int, boolean); -- (version de l'étape 21 : on teste ici celle de cette étape)
drop function if exists public.tab_direct_coup(uuid, int, int, int, int, boolean); -- (version de l'étape 21 : on teste ici celle de cette étape)
\ir etape-20-direct.sql
create temp table w20 (k text primary key, j jsonb); grant all on w20 to authenticated;
-- A lance un défi en direct : aucun tir, pas de chrono tant que l'ami n'est pas là
select pg_temp.qui('20202020-2020-2020-2020-202020202020');
insert into w20 select 'c', tab_direct_creer('{"nom":"A"}');
select pg_temp.ok((select (j->>'direct')::boolean and (j->>'zones')::int = 3 and jsonb_array_length(j->'tirs') = 0 and j->'reste' = 'null'::jsonb from w20 where k = 'c'),
  'défi en direct : 3 zones, aucun tir, pas encore de chrono');
-- B arrive : 1 minute de feuille de match au plus, puis 5 s pour choisir
select pg_temp.qui('02020202-0202-0202-0202-020202020202');
insert into w20 select 'b', tab_rejoindre((j->>'id')::uuid, '{"nom":"B"}') from w20 where k = 'c';
select pg_temp.ok((select (j->>'reste')::int between 60000 and 65500 from w20 where k = 'b'), 'l''ami arrive : le chrono du 1er tir démarre (65 s)');
do $$ begin perform tab_jouer((select (j->>'id')::uuid from w20 where k = 'c'), 1); raise exception 'ÉCHEC : tab_jouer accepté en direct';
exception when others then if sqlerrm like 'ÉCHEC%' then raise; end if; raise notice 'ok : un duel en direct ne se joue pas tir par tir'; end $$;
insert into w20 select 'pb', tab_direct_pret((j->>'id')::uuid) from w20 where k = 'c';
select pg_temp.ok((select (j->>'pret')::boolean and (j->>'reste')::int > 60000 from w20 where k = 'pb'), 'B prêt, A pas encore : on attend');
select pg_temp.qui('20202020-2020-2020-2020-202020202020');
insert into w20 select 'pa', tab_direct_pret((j->>'id')::uuid) from w20 where k = 'c';
select pg_temp.ok((select (j->>'reste')::int between 7000 and 8100 from w20 where k = 'pa'), 'les deux prêts : le 1er tir commence 3 s plus tard (8 s en tout)');
-- tir 0 : A tire à droite ; B ne voit rien de ce choix ; le gardien plonge au milieu : but
insert into w20 select 't0a', tab_direct_coup((j->>'id')::uuid, 0, 2, 80, 60) from w20 where k = 'c';
select pg_temp.ok((select (j->>'choisi')::boolean and jsonb_array_length(j->'tirs') = 0 from w20 where k = 't0a'), 'A a choisi, le tir attend le gardien');
select pg_temp.qui('02020202-0202-0202-0202-020202020202');
insert into w20 select 'vb', tab_direct_voir((j->>'id')::uuid) from w20 where k = 'c';
select pg_temp.ok((select not (j->>'choisi')::boolean and not (j::text like '%"s": 2%') from w20 where k = 'vb'), 'B ne voit pas le choix de A');
insert into w20 select 't0b', tab_direct_coup((j->>'id')::uuid, 0, 1) from w20 where k = 'c';
select pg_temp.ok((select jsonb_array_length(j->'tirs') = 1 and j->'tirs'->0->>'r' = 'b' and (j->'tirs'->0->>'s')::int = 2 and (j->'tirs'->0->>'d')::int = 1
  and j->'tirs'->0->'p' = '[80, 60]' and (j->>'reste')::int between 9000 and 10100 and not (j->>'choisi')::boolean from w20 where k = 't0b'),
  'les deux ont choisi : le tir est joué tout de suite (but), le suivant dans 10 s');
-- trop tard pour le tir 0 : refusé en silence
select pg_temp.qui('20202020-2020-2020-2020-202020202020');
insert into w20 select 'tard', tab_direct_coup((j->>'id')::uuid, 0, 0) from w20 where k = 'c';
select pg_temp.ok((select jsonb_array_length(j->'tirs') = 1 and not (j->>'choisi')::boolean from w20 where k = 'tard'), 'un choix pour un tir déjà joué : ignoré');
do $$ begin perform tab_direct_coup((select (j->>'id')::uuid from w20 where k = 'c'), 1, 3); raise exception 'ÉCHEC : plongeon en zone 3 accepté';
exception when others then if sqlerrm like 'ÉCHEC%' then raise; end if; raise notice 'ok : plongeon hors de la cage refusé'; end $$;
-- personne ne choisit à temps : le hasard joue le tir 1, et le suivant garde le rythme
reset role; update duels set echeance = now() - interval '3 seconds' where id = (select (j->>'id')::uuid from w20 where k = 'c');
select pg_temp.qui('20202020-2020-2020-2020-202020202020');
insert into w20 select 'h', tab_direct_voir((j->>'id')::uuid) from w20 where k = 'c';
select pg_temp.ok((select jsonb_array_length(j->'tirs') = 2 and j->'tirs'->1->>'r' in ('b', 'a') and (j->'tirs'->1->>'s')::int between 0 and 2
  and (j->>'reste')::int between 6000 and 7100 from w20 where k = 'h'), 'chrono fini : le hasard choisit, le tir suivant 10 s après le précédent');
-- abandonné depuis 24 h : fini au hasard jusqu'au bout
reset role; update duels set echeance = now() - interval '2 hours', limite = now() - interval '1 minute' where id = (select (j->>'id')::uuid from w20 where k = 'c');
select pg_temp.qui('02020202-0202-0202-0202-020202020202');
insert into w20 select 'f', tab_direct_voir((j->>'id')::uuid) from w20 where k = 'c';
reset role;
select pg_temp.ok((select (j->>'fini')::boolean and not coalesce((j->>'forfait')::boolean, false) and tab_bilan(j->'tirs') = (j->>'gagnant')::int and j->'reste' = 'null'::jsonb from w20 where k = 'f'),
  'abandonné : le match est fini au hasard, sans forfait');
-- nouveau mode Avancé en direct : 5 zones de tir, 3 de plongeon
select pg_temp.qui('20202020-2020-2020-2020-202020202020');
insert into w20 select 'av', tab_direct_creer('{"nom":"A","avance":true,"cinq":true}');
select pg_temp.ok((select (j->>'zones')::int = 5 and (j->>'avance')::boolean from w20 where k = 'av'), 'en direct, mode Avancé : 5 zones');
select pg_temp.qui('02020202-0202-0202-0202-020202020202');
select tab_rejoindre((j->>'id')::uuid, '{"nom":"B"}') from w20 where k = 'av';
do $$ begin perform tab_direct_coup((select (j->>'id')::uuid from w20 where k = 'av'), 0, 3); raise exception 'ÉCHEC : plongeon en zone 3 accepté (Avancé)';
exception when others then if sqlerrm like 'ÉCHEC%' then raise; end if; raise notice 'ok : Avancé : le gardien n''a que 3 choix'; end $$;
select pg_temp.qui('20202020-2020-2020-2020-202020202020');
insert into w20 select 'av4', tab_direct_coup((j->>'id')::uuid, 0, 4) from w20 where k = 'av';
select pg_temp.ok((select (j->>'choisi')::boolean from w20 where k = 'av4'), 'Avancé : tir en lucarne droite accepté');
-- les autres duels ne changent pas
insert into w20 select 'tp', tab_creer('{"nom":"A"}', 1);
select pg_temp.ok((select not (j->>'direct')::boolean and jsonb_array_length(j->'tirs') = 1 from w20 where k = 'tp'), 'tir par tir : inchangé');
reset role;
