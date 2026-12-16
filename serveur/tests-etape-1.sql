-- Tests de etape-1-duels.sql sur un PostgreSQL local, après tests/base-de-donnees/simulateur-supabase.sql et le script.
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.qui(uid text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', uid, false); execute format('set role %I', case when uid = '' then 'anon' else 'authenticated' end); end $$;
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
create temp table v (k text primary key, j jsonb); grant all on v to authenticated, anon;
-- A crée un défi, tire à gauche
select pg_temp.qui('11111111-1111-1111-1111-111111111111');
insert into v select 'c', tab_creer('{"u":"aaa","nom":"Alice<b>","m":{"c1":"#d62839","c2":"bad","motif":"rayures","num":"7"}}', 0, 20, 80);
select pg_temp.ok((select j->'joueurs'->0->>'nom' = 'Aliceb' and j->'joueurs'->0->'m'->>'c2' = '#ffffff' from v where k='c'), 'profil nettoyé');
select pg_temp.ok((select (j->'tirs'->0->>'s')::int = 0 from v where k='c'), 'le tireur voit son tir');
-- lecture directe de la table interdite
do $$ begin perform * from duels; raise exception 'ÉCHEC lecture table'; exception when insufficient_privilege then raise notice 'ok : table fermée'; end $$;
-- B voit le duel, le tir est caché
select pg_temp.qui('22222222-2222-2222-2222-222222222222');
select pg_temp.ok((select (tab_duel((j->>'id')::uuid)->'tirs'->0->>'s') is null from v where k='c'), 'tir caché à l''ami');
do $$ begin perform tab_jouer((select (j->>'id')::uuid from v where k='c'), 1, 2); raise exception 'ÉCHEC'; exception when others then
  if sqlerrm like 'ÉCHEC%' then raise; end if; raise notice 'ok : pas de jeu avant de rejoindre'; end $$;
insert into v select 'r', tab_rejoindre((j->>'id')::uuid, '{"nom":"Bob"}') from v where k='c';
select pg_temp.ok((select (j->>'moi')::int = 1 and (j->>'tour')::int = 1 from v where k='r'), 'B a rejoint, à lui');
-- C ne peut pas prendre la place
select pg_temp.qui('33333333-3333-3333-3333-333333333333');
select pg_temp.ok((select tab_rejoindre((j->>'id')::uuid, '{"nom":"C"}')->>'moi' is null from v where k='c'), 'un tiers ne rejoint pas');
-- B plonge à droite (but d'A), tire au milieu
select pg_temp.qui('22222222-2222-2222-2222-222222222222');
insert into v select 'b1', tab_jouer((j->>'id')::uuid, 2, 1) from v where k='c';
select pg_temp.ok((select (j->'tirs'->0->>'d')::int = 2 and (j->'tirs'->1->>'s')::int = 1 and (j->>'tour')::int = 0 from v where k='b1'), 'B a plongé puis tiré');
do $$ begin perform tab_jouer((select (j->>'id')::uuid from v where k='c'), 1, 1); raise exception 'ÉCHEC'; exception when others then
  if sqlerrm like 'ÉCHEC%' then raise; end if; raise notice 'ok : pas deux fois de suite'; end $$;
-- A : le tir de B caché
select pg_temp.qui('11111111-1111-1111-1111-111111111111');
select pg_temp.ok((select (tab_mes_duels()->0->'tirs'->1->>'s') is null), 'tir de B caché à A');
-- on joue : A marque toujours, B rate toujours -> fin à 3-0 après 3 tirs chacun
do $$ declare id uuid := (select (j->>'id')::uuid from v where k='c'); r jsonb; i int; begin
  for i in 1..5 loop
    perform pg_temp.qui('11111111-1111-1111-1111-111111111111');
    r := tab_jouer(id, 1, 0); -- A plonge au milieu : B (qui tire milieu) est arrêté
    exit when (r->>'fini')::boolean;
    perform pg_temp.qui('22222222-2222-2222-2222-222222222222');
    r := tab_jouer(id, 2, 1);
    exit when (r->>'fini')::boolean;
  end loop;
  perform pg_temp.ok((r->>'fini')::boolean and (r->>'gagnant')::int = 0 and jsonb_array_length(r->'tirs') = 6, 'victoire 3-0 après trois tirs chacun');
end $$;
-- plongeon puis tir en deux appels
select pg_temp.qui('11111111-1111-1111-1111-111111111111');
insert into v select 'c3', tab_creer('{"nom":"A"}', 2);
select pg_temp.qui('22222222-2222-2222-2222-222222222222');
select tab_rejoindre((j->>'id')::uuid, '{"nom":"B"}') from v where k='c3' \g /dev/null
insert into v select 'p1', tab_jouer((j->>'id')::uuid, 0) from v where k='c3';
select pg_temp.ok((select jsonb_array_length(j->'tirs') = 1 and (j->'tirs'->0->>'s')::int = 2 and (j->>'tour')::int = 1 from v where k='p1'), 'plongeon seul : résultat visible, toujours à B de tirer');
insert into v select 'p2', tab_jouer((j->>'id')::uuid, null, 1) from v where k='c3';
select pg_temp.ok((select jsonb_array_length(j->'tirs') = 2 and (j->>'tour')::int = 0 from v where k='p2'), 'puis le tir : à A');
-- forfait après 24 h
select pg_temp.qui('11111111-1111-1111-1111-111111111111');
insert into v select 'c2', tab_creer('{"nom":"A"}', 1);
select pg_temp.qui('22222222-2222-2222-2222-222222222222');
select tab_rejoindre((j->>'id')::uuid, '{"nom":"B"}') from v where k='c2' \g /dev/null
reset role; update duels set limite = now() - interval '1 minute' where id = (select (j->>'id')::uuid from v where k='c2');
select pg_temp.qui('11111111-1111-1111-1111-111111111111');
select pg_temp.ok((select (x->>'gagnant')::int = 0 and (x->>'forfait')::boolean from jsonb_array_elements(tab_mes_duels()) x where x->>'id' = (select j->>'id' from v where k='c2')), 'forfait de B après 24 h');
-- visiteur sans identifiant
select pg_temp.qui('');
do $$ begin perform tab_mes_duels(); raise exception 'ÉCHEC'; exception when insufficient_privilege then raise notice 'ok : visiteur refusé'; end $$;
-- règles identiques au jeu
reset role;
select pg_temp.ok(tab_bilan('[{"s":0,"d":1},{"s":0,"d":0},{"s":0,"d":1},{"s":0,"d":0},{"s":0,"d":1},{"s":0,"d":0}]') = 0, '3-0 fini');
select pg_temp.ok(tab_bilan('[{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1}]') is null, '6-5 pas fini avant le tir de B');
select pg_temp.ok(tab_bilan('[{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":1},{"s":0,"d":0}]') = 0, '6-5 fini');
