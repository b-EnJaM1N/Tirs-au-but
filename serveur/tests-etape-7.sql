-- Tests de etape-7-celebrations.sql (après les étapes 1 à 7).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
select pg_temp.ok((tab_equipe('{"n":"A","j":[["a",1,1,0,0,0,7,3],[],[],[],[],[]]}')->'j'->0->>6) = '7', 'célébration 7 gardée');
select pg_temp.ok((tab_equipe('{"n":"A","j":[["a",1,1,0,0,0,8,3],[],[],[],[],[]]}')->'j'->0->>6) = '0', 'célébration inconnue : au hasard');
