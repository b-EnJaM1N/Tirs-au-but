-- Tests de etape-3-equipes.sql (après les étapes 1, 2 et 3).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.qui(uid text) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', uid, false); execute format('set role %I', case when uid = '' then 'anon' else 'authenticated' end); end $$;
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
select pg_temp.ok(not (tab_profil('{"nom":"A"}') ? 'e'), 'sans équipe : pas d''équipe');
select pg_temp.ok(tab_profil('{"nom":"A","e":{"n":"Les Fauves","j":[["Benji",0,2,6,6,4,3],["",1,1,0,0,0,0],["Zé",2,0,3,1,2,1],["",1,1,1,1,1,1],["",1,1,2,2,2,2],["Mur",2,2,5,0,4,0]]}}')
  ->'e' = '{"n":"Les Fauves","j":[["Benji",0,2,6,6,4,3,5],["",1,1,0,0,0,0,5],["Zé",2,0,3,1,2,1,5],["",1,1,1,1,1,1,5],["",1,1,2,2,2,2,5],["Mur",2,2,5,0,4,0,3]]}'::jsonb, 'équipe correcte gardée telle quelle (depuis l''étape 21 : tireurs sans joueur du marché à 5)');
select pg_temp.ok(tab_profil('{"e":{"n":"<b>Très très long nom d''équipe</b>","j":[["<i>Toto&\"</i>",9,-1,7,"x",5,9,99],[],null,1,{},["",1.5,1,1,1,1,1]]}}')
  ->'e' = '{"n":"bTrès très long ","j":[["iToto/i",1,1,0,0,0,0,5],["",1,1,0,0,0,0,5],["",1,1,0,0,0,0,5],["",1,1,0,0,0,0,5],["",1,1,0,0,0,0,5],["",1,1,1,1,1,1,3]]}'::jsonb, 'valeurs hors limites remises par défaut, signes retirés');
select pg_temp.ok(not (tab_profil('{"e":{"n":"X","j":[[],[]]}}') ? 'e'), 'moins de 6 joueurs : refusé');
select pg_temp.ok(not (tab_profil('{"e":"n''importe quoi"}') ? 'e'), 'pas un objet : refusé');
-- dans un vrai duel, l'ami voit l'équipe
create temp table w3 (k text primary key, j jsonb); grant all on w3 to authenticated;
select pg_temp.qui('44444444-4444-4444-4444-444444444444');
insert into w3 select 'c', tab_creer('{"nom":"A","e":{"n":"Les Fauves","j":[["A",0,0,0,0,0,0],["",1,1,1,1,1,1],["",1,1,1,1,1,1],["",1,1,1,1,1,1],["",1,1,1,1,1,1],["G",2,2,2,2,2,0]]}}', 0);
select pg_temp.qui('55555555-5555-5555-5555-555555555555');
select pg_temp.ok((select tab_rejoindre((j->>'id')::uuid, '{"nom":"B"}')->'joueurs'->0->'e'->>'n' = 'Les Fauves' from w3 where k = 'c'), 'l''ami voit le nom de l''équipe');
select pg_temp.qui('');
select pg_temp.ok(not has_function_privilege('anon', 'public.tab_equipe(jsonb)', 'execute'), 'tab_equipe pas appelable de l''extérieur');
reset role;
