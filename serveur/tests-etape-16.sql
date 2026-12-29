-- Tests de etape-16-gardien-fixe.sql (après les étapes 1 à 16).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
select pg_temp.ok(tab_issue(3, 0, .29, .3, 1, 3) = 'p' and tab_issue(3, 0, .31, .3, 1, 3) = 'b' and tab_issue(4, 0, .24, .6, 2, 3) = 'h'
  and tab_issue(4, 0, .26, .6, 2, 3) = 'b' and tab_issue(3, 0, .19, .6, 3, 3) = 'h' and tab_issue(3, 0, .21, .6, 3, 3) = 'b'
  and tab_issue(3, 0, .14, .6, 4, 3) = 'h' and tab_issue(3, 0, .16, .6, 4, 3) = 'b' and tab_issue(4, 0, .09, .6, 5, 3) = 'h'
  and tab_issue(4, 0, .11, .6, 5, 3) = 'b', 'lucarne ratée 30, 25, 20, 15, 10 %');
select pg_temp.ok(tab_issue(3, 3, .9, .54, 3, 1) = 'a' and tab_issue(3, 3, .9, .56, 3, 1) = 'b' and tab_issue(4, 4, .9, .54, 5, 5) = 'a'
  and tab_issue(4, 4, .9, .56, 5, 5) = 'b', 'lucarne devinée : arrêtée 55 %, quel que soit le gardien');
select pg_temp.ok(tab_issue(0, 2, .05, .5, 1, 3) = 'p' and tab_issue(1, 0, .04, .5, 2, 3) = 'h' and tab_issue(0, 2, 0, .5, 3, 3) = 'b',
  'bas ou milieu raté 1 fois sur 10 (1★), 1 sur 20 (2★), jamais à 3★');
select pg_temp.ok(tab_issue(0, 0, .5, .01, 3, 3) = 'a' and tab_issue(1, 1, .5, .09, 4, 3) = 'b' and tab_issue(1, 1, .5, .11, 4, 3) = 'a'
  and tab_issue(2, 2, .5, .19, 5, 3) = 'b' and tab_issue(2, 2, .5, .21, 5, 3) = 'a', 'bas ou milieu deviné : passe 1 fois sur 10 (4★), 2 (5★)');
select pg_temp.ok(tab_issue(1, 1, .5, .01, 3, 1) = 'a' and tab_issue(1, 1, .5, .01, 3, 5) = 'a', 'le niveau du gardien ne compte plus');
select pg_temp.ok((select bool_and((x->>7)::int = case when i = 6 then 3 else 5 end) from jsonb_array_elements(tab_equipe('{"n":"A","k":["ferraz","varga","barka",null,null,null],"j":[["",1,1,0,0,0,0,5,6],["",1,1,0,0,0,0,5,1],["",1,1,0,0,0,0,3,0],["",1,1,0,0,0,0,2,7],["",1,1,0,0,0,0,1,4],["",1,1,0,0,0,0,1,5]]}')->'j') with ordinality o(x, i)), 'trop de crédits pour les tireurs : tous à 5 (depuis l''étape 21)');
select pg_temp.ok((tab_equipe('{"n":"A","j":[["",1,1,0,0,0,0,3,6],["",1,1,0,0,0,0,3,1],["",1,1,0,0,0,0,2,0],["",1,1,0,0,0,0,1,7],["",1,1,0,0,0,0,1,4],["",1,1,0,0,0,0,5,5]]}')->'j'->0->>7) = '5'
  and (tab_equipe('{"n":"A","j":[["",1,1,0,0,0,0,3,6],["",1,1,0,0,0,0,3,1],["",1,1,0,0,0,0,2,0],["",1,1,0,0,0,0,1,7],["",1,1,0,0,0,0,1,4],["",1,1,0,0,0,0,5,5]]}')->'j'->5->>7) = '3', 'tireurs à 5 sans joueur du marché ; le gardien revient à 3 (depuis l''étape 21)');
