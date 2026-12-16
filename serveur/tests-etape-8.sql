-- Tests de etape-8-fiches.sql (après les étapes 1 à 8).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
select pg_temp.ok(tab_profil('{"nom":"A","s":[10,6,2,0,50,38,50,12,10,8,10,7,10,9,10,6,10,8]}')->'s' = '[10,6,2,0,50,38,50,12,10,8,10,7,10,9,10,6,10,8]', 'stats gardées');
select pg_temp.ok(not (tab_profil('{"nom":"A","s":[1,2,3]}') ? 's'), 'stats incomplètes : retirées');
select pg_temp.ok(not (tab_profil('{"nom":"A","s":[10,6,2,0,50,38,50,12,10,8,10,7,10,9,10,6,10,-8]}') ? 's'), 'nombre négatif : retirées');
select pg_temp.ok(not (tab_profil('{"nom":"A","s":[10,6,2,0,50,38,50,12,10,8,10,7,10,9,10,6,10,"<b>"]}') ? 's'), 'texte : retirées');
select pg_temp.ok(not (tab_profil('{"nom":"A","s":[10,6,2,0,50,38,50,12,10,8,10,7,10,9,10,6,10,1.5]}') ? 's'), 'décimal : retirées');
select pg_temp.ok(not (tab_profil('{"nom":"A"}') ? 's'), 'sans stats');
