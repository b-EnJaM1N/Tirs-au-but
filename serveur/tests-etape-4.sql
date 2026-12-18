-- Tests de etape-4-cinq-zones.sql (après les étapes 1 à 4).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.qui(uid text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', uid, false); execute format('set role %I', case when uid = '' then 'anon' else 'authenticated' end); end $$;
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
-- ces tests (et ceux des étapes 5 à 16) jouent des duels à 5 zones : depuis l'étape 17, les nouveaux duels en ont 3
-- (remis par tests-etape-17.sql)
alter table public.duels alter column zones set default 5;
-- les règles, une par une (mêmes cas que dans le jeu)
select pg_temp.ok(tab_issue(1, 1, .9, .9) = 'a' and tab_issue(1, 0, .5, .01) = 'b' and tab_issue(1, 3, .5, .01) = 'b', 'milieu');
select pg_temp.ok(tab_issue(0, 0, .5, .9) = 'a' and tab_issue(0, 3, .5, .2) = 'b' and tab_issue(0, 3, .5, .5) = 'b'
  and tab_issue(0, 4, .5, .2) = 'b' and tab_issue(2, 4, .5, .2) = 'b', 'bas');
select pg_temp.ok(tab_issue(3, 0, .1, .3) = 'p' and tab_issue(3, 0, .1, .6) = 'h' and tab_issue(3, 3, .5, .5) = 'a'
  and tab_issue(3, 3, .5, .6) = 'b' and tab_issue(3, 0, .5, .05) = 'b' and tab_issue(3, 2, .5, .05) = 'b' and tab_issue(4, 1, .5, .01) = 'b', 'lucarne');
select pg_temp.ok(tab_but('{"s": 0, "d": 1}') and not tab_but('{"s": 0, "d": 0}') and not tab_but('{"s": 3, "d": 1, "r": "h"}'), 'but : ancien et nouveau tir');
select pg_temp.ok(tab_bilan('[{"s":3,"d":1,"r":"p"},{"s":0,"d":1,"r":"b"}]') is null, 'bilan avec résultats');
-- un nouveau duel a 5 zones, le résultat est fixé au plongeon
create temp table w4 (k text primary key, j jsonb); grant all on w4 to authenticated;
select pg_temp.qui('66666666-6666-6666-6666-666666666666');
insert into w4 select 'c', tab_creer('{"nom":"A"}', 4);
select pg_temp.ok((select (j->>'zones')::int = 5 from w4 where k = 'c'), 'nouveau duel à 5 zones');
select pg_temp.qui('77777777-7777-7777-7777-777777777777');
select tab_rejoindre((j->>'id')::uuid, '{"nom":"B"}') from w4 where k = 'c' \g /dev/null
insert into w4 select 'd', tab_jouer((j->>'id')::uuid, 4) from w4 where k = 'c';
select pg_temp.ok((select j->'tirs'->0->>'r' in ('b', 'a', 'p', 'h') from w4 where k = 'd'), 'résultat tiré au plongeon');
select pg_temp.ok((select (j->'tirs'->0->>'d')::int = 4 from w4 where k = 'd'), 'plongeon dans la lucarne accepté');
-- un ancien duel (3 zones) refuse les lucarnes et garde ses règles
reset role;
insert into duels (a, b, profil_a, profil_b, tirs, zones) values ('66666666-6666-6666-6666-666666666666', '77777777-7777-7777-7777-777777777777',
  '{"nom":"A"}', '{"nom":"B"}', '[{"s": 2, "d": null, "p": null}]', 3);
insert into w4 select 'vieux', to_jsonb(id) from duels where zones = 3 and a = '66666666-6666-6666-6666-666666666666';
select pg_temp.qui('77777777-7777-7777-7777-777777777777');
do $$ begin perform tab_jouer((select (j#>>'{}')::uuid from w4 where k = 'vieux'), 3); raise exception 'accepté'; exception when others then
  if sqlerrm <> 'zone invalide' then raise; end if; end $$;
select pg_temp.ok(true, 'ancien duel : lucarne refusée');
insert into w4 select 'v2', tab_jouer((j#>>'{}')::uuid, 0) from w4 where k = 'vieux';
select pg_temp.ok((select j->'tirs'->0->>'r' = 'b' and (j->>'zones')::int = 3 from w4 where k = 'v2'), 'ancien duel : but si le gardien plonge ailleurs');
reset role;
