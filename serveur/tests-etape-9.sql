-- Tests de etape-9-compo.sql (après les étapes 1 à 9).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
select pg_temp.ok(tab_equipe('{"n":"A","j":[["a",1,1,0,0,0,7,3,6],["",1,1,0,0,0,0,3,2],["",1,1,0,0,0,0,3,0],["",1,1,0,0,0,0,3,7],["",1,1,0,0,0,0,3,4],["",1,1,0,0,0,0,3,5]]}')->'j'
  = '[["a",1,1,0,0,0,7,3,6],["",1,1,0,0,0,0,3,2],["",1,1,0,0,0,0,3,0],["",1,1,0,0,0,0,3,7],["",1,1,0,0,0,0,3,4],["",1,1,0,0,0,0,3,5]]', 'places dans l''effectif gardées');
select pg_temp.ok(jsonb_array_length(tab_equipe('{"n":"A","j":[[],[],[],[],[],[]]}')->'j'->0) = 8, 'sans places : comme avant');
select pg_temp.ok(jsonb_array_length(tab_equipe('{"n":"A","j":[["",1,1,0,0,0,0,3,1],["",1,1,0,0,0,0,3,1],["",1,1,0,0,0,0,3,0],["",1,1,0,0,0,0,3,7],["",1,1,0,0,0,0,3,4],["",1,1,0,0,0,0,3,5]]}')->'j'->0) = 8, 'deux fois la même place : aucune place');
select pg_temp.ok(jsonb_array_length(tab_equipe('{"n":"A","j":[["",1,1,0,0,0,0,3,5],["",1,1,0,0,0,0,3,1],["",1,1,0,0,0,0,3,0],["",1,1,0,0,0,0,3,7],["",1,1,0,0,0,0,3,4],["",1,1,0,0,0,0,3,6]]}')->'j'->0) = 8, 'le gardien en tireur : aucune place');
select pg_temp.ok(jsonb_array_length(tab_equipe('{"n":"A","j":[["",1,1,0,0,0,0,3,8],["",1,1,0,0,0,0,3,1],["",1,1,0,0,0,0,3,0],["",1,1,0,0,0,0,3,7],["",1,1,0,0,0,0,3,4],["",1,1,0,0,0,0,3,5]]}')->'j'->0) = 8, 'place 8 inconnue : aucune place');
select pg_temp.ok((select bool_and((x->>7)::int = 3) from jsonb_array_elements(tab_equipe('{"n":"A","j":[["",1,1,0,0,0,0,5,6],["",1,1,0,0,0,0,5,1],["",1,1,0,0,0,0,5,0],["",1,1,0,0,0,0,3,7],["",1,1,0,0,0,0,1,4],["",1,1,0,0,0,0,1,5]]}')->'j') x), 'trop de points alignés : tout le monde à 3');
select pg_temp.ok((tab_equipe('{"n":"A","j":[["",1,1,0,0,0,0,5,6],["",1,1,0,0,0,0,5,1],["",1,1,0,0,0,0,3,0],["",1,1,0,0,0,0,1,7],["",1,1,0,0,0,0,1,4],["",1,1,0,0,0,0,2,5]]}')->'j'->0->>7) = '5', '15 points pour les tireurs : gardés (depuis l''étape 16)');
-- un duel avec une compo : le niveau compte selon l'ordre aligné
select pg_temp.ok(tab_niveau(tab_profil('{"u":"x","nom":"X","m":{},"e":{"n":"A","j":[["",1,1,0,0,0,0,5,6],["",1,1,0,0,0,0,1,1],["",1,1,0,0,0,0,4,0],["",1,1,0,0,0,0,3,7],["",1,1,0,0,0,0,2,4],["",1,1,0,0,0,0,2,5]]}}'), 0) = 5, 'le 1er tireur aligné a son niveau');
