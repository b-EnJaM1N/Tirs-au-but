-- Tests de etape-10-rates.sql (après les étapes 1 à 10).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
select pg_temp.ok(tab_issue(0, 2, .05, .5, 1, 3) = 'p', '1 étoile, tir en bas : raté sur le poteau (r1 < 1/10)');
select pg_temp.ok(tab_issue(1, 0, .05, .5, 1, 3) = 'h', '1 étoile, tir au milieu : raté au-dessus');
select pg_temp.ok(tab_issue(0, 2, .11, .5, 1, 3) = 'b', '1 étoile, r1 >= 1/10 : but');
select pg_temp.ok(tab_issue(2, 0, .04, .5, 2, 3) = 'p', '2 étoiles : raté si r1 < 1/20');
select pg_temp.ok(tab_issue(2, 0, .06, .5, 2, 3) = 'b', '2 étoiles : but si r1 >= 1/20');
select pg_temp.ok(tab_issue(0, 2, 0, .5, 3, 3) = 'b', '3 étoiles : jamais raté');
select pg_temp.ok(tab_issue(0, 0, .5, .5, 1, 3) = 'a', 'deviné : arrêté');
select pg_temp.ok(tab_issue(3, 3, .5, .1, 1, 3) = 'a', 'lucarne : inchangée');
