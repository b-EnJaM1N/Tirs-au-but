-- Tests de etape-6-regles-simples.sql (après les étapes 1 à 6).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
select pg_temp.ok(tab_issue(3, 0, .24, .3, 1, 3) = 'p' and tab_issue(3, 0, .24, .6, 2, 3) = 'h' and tab_issue(3, 0, .26, .6, 2, 3) = 'b'
  and tab_issue(3, 0, .14, .6, 4, 3) = 'h' and tab_issue(3, 0, .16, .6, 4, 3) = 'b' and tab_issue(4, 0, .09, .6, 5, 3) = 'h'
  and tab_issue(4, 0, .11, .6, 5, 3) = 'b', 'lucarne ratée (taux de l''étape 16 : 30 à 10 %)');
select pg_temp.ok(tab_issue(3, 3, .9, .54, 3, 1) = 'a' and tab_issue(3, 3, .9, .56, 3, 1) = 'b' and tab_issue(4, 4, .9, .54, 3, 5) = 'a'
  and tab_issue(4, 4, .9, .56, 3, 5) = 'b', 'lucarne devinée : arrêtée 55 % (depuis l''étape 16)');
select pg_temp.ok(tab_issue(3, 0, .9, .01, 3, 5) = 'b' and tab_issue(0, 3, .5, .01, 3, 5) = 'b' and tab_issue(2, 4, .5, .01, 3, 5) = 'b',
  'même côté, mauvaise hauteur : but');
select pg_temp.ok(tab_issue(0, 0, .9, .9, 5, 1) = 'a' and tab_issue(1, 1, .9, .9, 5, 1) = 'a' and tab_issue(2, 2, .9, .9, 5, 1) = 'a'
  and tab_issue(1, 0, .01, .01, 3, 5) = 'b', 'bas ou milieu deviné : arrêté, sinon but (3 étoiles : jamais raté depuis l''étape 10)');
select pg_temp.ok(tab_issue(3, 3, .9, .5) = tab_issue(3, 3, .9, .5, 3, 3), 'sans niveaux : niveau 3');
