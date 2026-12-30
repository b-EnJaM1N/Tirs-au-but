-- Tests de etape-11-numeros-mesures.sql (après les étapes 1 à 11).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
select pg_temp.ok(tab_equipe('{"n":"A","j":[["a",181,77,0,0,0,7,3,6,14],["",1,1,0,0,0,0,3,2,9],["",1,1,0,0,0,0,3,0,7],["",1,1,0,0,0,0,3,7,23],["",1,1,0,0,0,0,3,4,5],["",200,95,0,0,0,0,3,5,1]]}')->'j'
  = '[["a",181,77,0,0,0,7,5,6,14],["",1,1,0,0,0,0,5,2,9],["",1,1,0,0,0,0,5,0,7],["",1,1,0,0,0,0,5,7,23],["",1,1,0,0,0,0,5,4,5],["",200,95,0,0,0,0,3,5,1]]', 'taille, poids, places et numéros gardés (tireurs à 5 depuis l''étape 21)');
select pg_temp.ok((tab_equipe('{"n":"A","j":[["a",150,140,0,0,0,0,2],[],[],[],[],[]]}')->'j'->0) = '["a",1,1,0,0,0,0,5]', 'taille et poids hors limites : moyen');
select pg_temp.ok((tab_equipe('{"n":"A","j":[["a",2,0,0,0,0,0,2],[],[],[],[],[]]}')->'j'->0) = '["a",2,0,0,0,0,0,5]', 'anciennes valeurs 0 à 2 gardées');
select pg_temp.ok((tab_equipe('{"n":"A","j":[["a",170,70,0,0,0,0,2,null,10],[],[],[],[],[]]}')->'j'->0) = '["a",170,70,0,0,0,0,5,null,10]', 'numéro sans places : gardé à sa case');
select pg_temp.ok((tab_equipe('{"n":"A","j":[["a",170,70,0,0,0,0,2,null,100],[],[],[],[],[]]}')->'j'->0) = '["a",170,70,0,0,0,0,5]', 'numéro 100 : refusé');
