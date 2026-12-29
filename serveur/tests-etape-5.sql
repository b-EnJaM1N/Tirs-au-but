-- Tests de etape-5-niveaux.sql (après les étapes 1 à 5).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.qui(uid text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', uid, false); execute format('set role %I', case when uid = '' then 'anon' else 'authenticated' end); end $$;
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
select pg_temp.ok(tab_issue(3, 0, .2, .9, 1, 3) = 'h' and tab_issue(3, 0, .2, .9, 3, 3) = 'b' and tab_issue(3, 0, .1, .9, 5, 3) = 'b', 'tireur : lucarne ratée selon son niveau');
select pg_temp.ok(tab_issue(3, 3, .9, .5, 3, 5) = 'a' and tab_issue(3, 3, .9, .6, 3, 3) = 'b' and tab_issue(3, 3, .9, .6, 3, 1) = 'b', 'gardien : lucarne arrêtée 55 % (même niveau pour tous depuis l''étape 16)');
select pg_temp.ok(tab_issue(0, 3, .5, .01, 3, 5) = 'b', 'gardien : tir en bas, plongé en haut du même côté (but depuis l''étape 6)');
select pg_temp.ok(tab_issue(3, 3, .9, .5) = tab_issue(3, 3, .9, .5, 3, 3), 'sans niveaux : niveau 3');
select pg_temp.ok(tab_profil('{"e":{"n":"X","j":[["",1,1,0,0,0,0,3],["",1,1,0,0,0,0,3],["",1,1,0,0,0,0,2],["",1,1,0,0,0,0,1],["",1,1,0,0,0,0,1],["",1,1,0,0,0,0,2]]}}')
  #>> '{e,j,0,7}' = '5', 'sans joueur du marché : tireurs à 5 (depuis l''étape 21)');
select pg_temp.ok(tab_profil('{"e":{"n":"X","k":["ferraz","varga","barka",null,null,null],"j":[["",1,1,0,0,0,0,5],["",1,1,0,0,0,0,5],["",1,1,0,0,0,0,5],["",1,1,0,0,0,0,2],["",1,1,0,0,0,0,2],["",1,1,0,0,0,0,2]]}}')
  #>> '{e,j,0,7}' = '5', 'trop de crédits (38 pour 29) : les tireurs à 5 (depuis l''étape 21)');
select pg_temp.ok(tab_profil('{"e":{"n":"X","j":[["",1,1,0,0,0,0,0],["",1,1,0,0,0,0],[],[],[],[]]}}') #>> '{e,j,0,7}' = '5'
  and tab_profil('{"e":{"n":"X","j":[["",1,1,0,0,0,0,0],["",1,1,0,0,0,0],[],[],[],[]]}}') #>> '{e,j,1,7}' = '5', 'niveau 0 ou absent → 5 (depuis l''étape 21)');
select pg_temp.ok(tab_niveau('{"e":{"j":[[],[],[],[],[],["",1,1,0,0,0,0,4]]}}', 5) = 4 and tab_niveau('{}', 2) = 3, 'niveau lu dans le profil');
create temp table w5 (k text primary key, j jsonb); grant all on w5 to authenticated;
select pg_temp.qui('88888888-8888-8888-8888-888888888888');
insert into w5 select 'eg', tab_creer('{"nom":"A","egal":true}', 1);
insert into w5 select 'no', tab_creer('{"nom":"A"}', 1);
select pg_temp.ok((select (j->>'egal')::boolean from w5 where k = 'eg') and (select not (j->>'egal')::boolean from w5 where k = 'no'), 'à armes égales choisi par le créateur');
select pg_temp.qui('99999999-9999-9999-9999-999999999999');
select tab_rejoindre((j->>'id')::uuid, '{"nom":"B"}') from w5 where k = 'eg' \g /dev/null
select pg_temp.ok((select tab_jouer((j->>'id')::uuid, 1)->'tirs'->0->>'r' = 'a' from w5 where k = 'eg'), 'plongeon au milieu sur un tir au milieu : arrêt');
reset role;
