-- Tests de etape-2-direct.sql (après les étapes 1 et 2 et tests-etape-1.sql).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.qui(uid text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', uid, false); execute format('set role %I', case when uid = '' then 'anon' else 'authenticated' end); end $$;
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
create temp table w (k text primary key, j jsonb); grant all on w to authenticated;
select pg_temp.qui('11111111-1111-1111-1111-111111111111');
insert into w select 'c', tab_creer('{"nom":"A"}', 0);
select pg_temp.ok((select not (j->>'ami_la')::boolean from w where k = 'c'), 'personne en face au début');
select pg_temp.qui('22222222-2222-2222-2222-222222222222');
select tab_rejoindre((j->>'id')::uuid, '{"nom":"B"}') from w where k = 'c' \g /dev/null
select tab_duel((j->>'id')::uuid) from w where k = 'c' \g /dev/null
select pg_temp.qui('11111111-1111-1111-1111-111111111111');
select pg_temp.ok((select (tab_duel((j->>'id')::uuid)->>'ami_la')::boolean from w where k = 'c'), 'A voit que B est là');
select pg_temp.qui('22222222-2222-2222-2222-222222222222');
select pg_temp.ok((select (tab_duel((j->>'id')::uuid)->>'ami_la')::boolean from w where k = 'c'), 'B voit que A est là');
reset role; update duels set vu_b = now() - interval '1 minute' where id = (select (j->>'id')::uuid from w where k = 'c');
select pg_temp.qui('11111111-1111-1111-1111-111111111111');
select pg_temp.ok((select not (tab_duel((j->>'id')::uuid)->>'ami_la')::boolean from w where k = 'c'), 'B parti : plus là');
select pg_temp.qui('33333333-3333-3333-3333-333333333333');
select pg_temp.ok((select tab_duel((j->>'id')::uuid)->>'moi' is null from w where k = 'c'), 'un tiers ne devient pas présent');
