-- Tests de etape-17-trois-zones.sql (après les étapes 1 à 17).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.qui(uid text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', uid, false); execute format('set role %I', case when uid = '' then 'anon' else 'authenticated' end); end $$;
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
\ir etape-17-trois-zones.sql
select pg_temp.ok(tab_choix('{"t":[0,1,2,0,1,2,0,1,2,4]}', 't', 2, 3) = 2 and tab_choix('{"t":[0,1,2,0,1,2,0,1,2,4]}', 't', 9, 3) = 2
  and tab_choix('{"t":[0,1,2,0,1,2,0,1,2,4]}', 't', 10, 3) between 0 and 2, '3 zones : plan, réserve (ramenée à 0-2), puis le hasard');
create temp table w17 (k text primary key, j jsonb); grant all on w17 to authenticated;
-- tir par tir : un nouveau duel a 3 zones, et le résultat ne dépend que du côté
select pg_temp.qui('17171717-1717-1717-1717-171717171717');
insert into w17 select 'c', tab_creer('{"nom":"A","e":{"n":"A","j":[["",1,1,0,0,0,0,5,0],["",1,1,0,0,0,0,5,1],["",1,1,0,0,0,0,5,2],["",1,1,0,0,0,0,0,3],["",1,1,0,0,0,0,0,4],["",1,1,0,0,0,0,3,5]]}}', 0);
select pg_temp.ok((select (j->>'zones')::int = 3 from w17 where k = 'c'), 'nouveau duel : 3 zones');
select pg_temp.qui('71717171-7171-7171-7171-717171717171');
select tab_rejoindre((j->>'id')::uuid, '{"nom":"B"}') from w17 where k = 'c';
do $$ begin perform tab_jouer((select (j->>'id')::uuid from w17 where k = 'c'), 3, 1); raise exception 'ÉCHEC : zone 3 acceptée';
exception when others then if sqlerrm like 'ÉCHEC%' then raise; end if; raise notice 'ok : zone 3 refusée (3 zones)'; end $$;
insert into w17 select 'j', tab_jouer((j->>'id')::uuid, 2, 1) from w17 where k = 'c';
select pg_temp.ok((select j->'tirs'->0->>'r' = 'b' from w17 where k = 'j'), 'plongeon à droite sur un tir à gauche : but (malgré 5★)');
select pg_temp.qui('17171717-1717-1717-1717-171717171717');
insert into w17 select 'k', tab_jouer((j->>'id')::uuid, 1, 0) from w17 where k = 'c';
select pg_temp.ok((select j->'tirs'->1->>'r' = 'a' from w17 where k = 'k'), 'bon côté : arrêt');
-- en un bloc : 3 zones, mode Normal
select pg_temp.qui('17171717-1717-1717-1717-171717171717');
insert into w17 select 'b', tab_bloc_creer('{"nom":"A"}', '{"t":[0,0,0,0,0,0,0,0,0,0],"g":[1,1,1,1,1,1,1,1,1,1]}');
select pg_temp.qui('71717171-7171-7171-7171-717171717171');
insert into w17 select 'r', tab_bloc_jouer((j->>'id')::uuid, '{"nom":"B"}', '{"t":[1,1,1,1,1,1,1,1,1,1],"g":[2,2,2,2,2,2,2,2,2,2]}') from w17 where k = 'b';
select pg_temp.ok((select (j->>'zones')::int = 3 and (j->>'fini')::boolean and (j->>'gagnant')::int = 0 and jsonb_array_length(j->'tirs') = 6
  and (select bool_and(t->>'r' = case when i % 2 = 1 then 'b' else 'a' end) from jsonb_array_elements(j->'tirs') with ordinality e(t, i)) from w17 where k = 'r'),
  'en un bloc à 3 zones : A marque tout (gardien à droite), B est toujours arrêté (gardien au milieu) : 3-0');
reset role;
select pg_temp.ok((select bool_and((t->>'r') in ('b', 'a', 'p', 'h')) from jsonb_array_elements(tab_finir_bloc(jsonb_populate_record(null::public.duels, '{"tirs": [],
  "zones": 5, "egal": true, "bloc": true, "plan_a": {"t":[3,3,3,3,3,3,3,3,3,3],"g":[0,0,0,0,0,0,0,0,0,0]},
  "plan_b": {"t":[4,4,4,4,4,4,4,4,4,4],"g":[1,1,1,1,1,1,1,1,1,1]}}'))) t), 'un ancien duel à 5 zones garde ses règles');
