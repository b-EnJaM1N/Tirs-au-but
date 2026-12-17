-- Tests de etape-15-annuler.sql (après les étapes 1 à 15).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.qui(uid text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', uid, false); execute format('set role %I', case when uid = '' then 'anon' else 'authenticated' end); end $$;
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
create or replace function pg_temp.refus(q text, m text) returns void language plpgsql as $$
begin execute q; raise exception 'ÉCHEC : %', m;
exception when others then if sqlerrm like 'ÉCHEC%' then raise; end if; raise notice 'ok : %', m; end $$;
reset role;
delete from duels where a::text like '15151515-%' or b::text like '15151515-%';
create temp table w15 (k text primary key, j jsonb); grant all on w15 to authenticated;
-- A lance un défi en un bloc, puis un défi tir par tir que B accepte
select pg_temp.qui('15151515-0000-0000-0000-00000000000a');
insert into w15 select 'bloc', tab_bloc_creer('{"nom": "Alice"}', '{"t": [0,1,2,3,4,0,1,2,3,4], "g": [0,1,2,3,4,0,1,2,3,4]}');
insert into w15 select 'tir', tab_creer('{"nom": "Alice"}', 1);
select pg_temp.qui('15151515-0000-0000-0000-00000000000b');
select tab_rejoindre(((select j from w15 where k = 'tir')->>'id')::uuid, '{"nom": "Bob"}');
select pg_temp.refus($$select tab_annuler(((select j from w15 where k = 'bloc')->>'id')::uuid)$$, 'un autre joueur ne peut pas annuler le défi');
select pg_temp.qui('15151515-0000-0000-0000-00000000000a');
insert into w15 select 'bloc2', tab_annuler(((select j from w15 where k = 'bloc')->>'id')::uuid);
select pg_temp.ok((select (j->>'fini')::boolean and j->'gagnant' = 'null'::jsonb and not (j->>'forfait')::boolean from w15 where k = 'bloc2'), 'défi pas encore accepté : annulé, sans vainqueur');
insert into w15 select 'tir2', tab_annuler(((select j from w15 where k = 'tir')->>'id')::uuid);
select pg_temp.ok((select (j->>'fini')::boolean and (j->>'gagnant')::int = 1 and (j->>'forfait')::boolean from w15 where k = 'tir2'), 'match commencé : abandon, l''ami gagne par forfait');
insert into w15 select 'tir3', tab_annuler(((select j from w15 where k = 'tir')->>'id')::uuid);
select pg_temp.ok((select (j->>'gagnant')::int = 1 from w15 where k = 'tir3'), 'un match fini ne change plus');
select pg_temp.qui('');
select pg_temp.refus($$select tab_annuler(((select j from w15 where k = 'tir')->>'id')::uuid)$$, 'pas connecté : refusé');
reset role;
