-- Tests de etape-13-en-un-bloc.sql (après les étapes 1 à 13).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.qui(uid text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', uid, false); execute format('set role %I', case when uid = '' then 'anon' else 'authenticated' end); end $$;
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
select pg_temp.ok(tab_plan('{"t":[0,1,2,3,4,0,1,2,3,4],"g":[1,1,1,1,1,2,2,2,2,2]}') is not null, 'plan valable');
select pg_temp.ok(tab_plan('{"t":[0,1,2,3,4],"g":[1,1,1,1,1]}') is null and tab_plan('{"t":[0,1,2,3,9,0,1,2,3,4],"g":[1,1,1,1,1,2,2,2,2,2]}') is null, 'plan trop court ou zone 9 : refusé');
select pg_temp.ok(tab_choix('{"t":[0,1,2,3,4,5,6,7,8,9]}', 't', 4) = 4 and tab_choix('{"t":[0,1,2,3,4,5,6,7,8,9]}', 't', 9) = 9
  and tab_choix('{"t":[0,1,2,3,4,5,6,7,8,9]}', 't', 10) between 0 and 4, 'réserve, puis le hasard');
create temp table w13 (k text primary key, j jsonb); grant all on w13 to authenticated;
select pg_temp.qui('13131313-1313-1313-1313-131313131313');
-- A tire toujours au milieu et plonge toujours au milieu ; B tire toujours en bas à gauche et plonge à droite
insert into w13 select 'd', tab_bloc_creer('{"nom":"A"}', '{"t":[1,1,1,1,1,1,1,1,1,1],"g":[1,1,1,1,1,1,1,1,1,1]}');
select pg_temp.ok((select (j->>'bloc')::boolean and not (j->>'fini')::boolean and jsonb_array_length(j->'tirs') = 0 and j->'plan_a' is null from w13 where k = 'd'), 'défi en un bloc créé, plan caché');
do $$ begin perform tab_jouer((select (j->>'id')::uuid from w13 where k = 'd'), null, 1); raise exception 'ÉCHEC : coup par coup accepté';
exception when others then if sqlerrm like 'ÉCHEC%' then raise; end if; raise notice 'ok : pas de coup par coup dans un défi en un bloc'; end $$;
select pg_temp.qui('31313131-3131-3131-3131-313131313131');
select pg_temp.ok((select tab_rejoindre((j->>'id')::uuid, '{"nom":"B"}')->>'moi' is null from w13 where k = 'd'), 'pas de rejoindre sans plan');
insert into w13 select 'r', tab_bloc_jouer((j->>'id')::uuid, '{"nom":"B"}', '{"t":[0,0,0,0,0,0,0,0,0,0],"g":[2,2,2,2,2,2,2,2,2,2]}') from w13 where k = 'd';
select pg_temp.ok((select (j->>'fini')::boolean and (j->>'moi')::int = 1 and (j->>'bloc')::boolean from w13 where k = 'r'), 'le match se joue aussitôt');
select pg_temp.ok((select (select bool_and((t->>'s')::int = case when i % 2 = 1 then 1 else 0 end and (t->>'d')::int = case when i % 2 = 1 then 2 else 1 end)
  from jsonb_array_elements(j->'tirs') with ordinality e(t, i) where i <= 20) from w13 where k = 'r'), 'chaque tir suit les plans, réserve comprise (A tire en premier)');
select pg_temp.ok((select (tab_bloc_jouer((j->>'id')::uuid, '{"nom":"C"}', '{"t":[0,0,0,0,0,0,0,0,0,0],"g":[2,2,2,2,2,2,2,2,2,2]}')->>'moi') is not distinct from '1' from w13 where k = 'd'), 'rejouer ne change rien');
reset role;
select pg_temp.ok((select tab_bilan(j->'tirs') = (j->>'gagnant')::int and tab_bilan(j->'tirs') is not null from w13 where k = 'r'), 'vainqueur cohérent');
-- finir un match commencé tir par tir : le plongeon en attente vient du plan
select pg_temp.ok(jsonb_array_length(tab_finir_bloc(row(gen_random_uuid(), null, null, '{}', '{}',
  '[{"s":1,"d":null,"p":null}]', now(), false, null, false, now(), now(), null, null, 5, true,
  true, '{"t":[3,3,3,3,3,3,3,3,3,3],"g":[0,0,0,0,0,0,0,0,0,0]}', '{"t":[4,4,4,4,4,4,4,4,4,4],"g":[1,1,1,1,1,1,1,1,1,1]}')::public.duels)) >= 6, 'match commencé fini avec les plans');
