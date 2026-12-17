-- Tests de etape-14-cercles.sql (après les étapes 1 à 14).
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
-- A et B ont un e-mail, C est un invité (pas d'e-mail), D a un e-mail mais n'est pas dans le cercle
insert into auth.users (id, email) values ('14141414-0000-0000-0000-00000000000a', 'a@exemple.fr'),
  ('14141414-0000-0000-0000-00000000000b', 'b@exemple.fr'), ('14141414-0000-0000-0000-00000000000c', null),
  ('14141414-0000-0000-0000-00000000000d', 'd@exemple.fr') on conflict (id) do nothing;
-- (les tests peuvent être relancés : on efface ce qu'ils ont laissé)
delete from duels where a::text like '14141414-%' or b::text like '14141414-%';
delete from cercles where chef::text like '14141414-%';
delete from membres where joueur::text like '14141414-%';
create temp table w14 (k text primary key, j jsonb); grant all on w14 to authenticated;

select pg_temp.qui('14141414-0000-0000-0000-00000000000c');
select pg_temp.refus($$select tab_cercle_creer('Les Potes', '{}')$$, 'un invité sans e-mail ne crée pas de cercle');
select pg_temp.refus($$select tab_sauver('{"moi": {}}')$$, 'ni ne sauvegarde');

select pg_temp.qui('14141414-0000-0000-0000-00000000000a');
select tab_moi('{"nom": "Alice", "m": {"c1": "#ff0000"}}');
select pg_temp.refus($$select tab_cercle_creer(' <> ', '{}')$$, 'nom vide refusé');
insert into w14 select 'c', tab_cercle_creer('  Les   Potes <b>  ', '{"e": 3, "c1": "#112233", "c2": "javascript"}');
select pg_temp.ok((select j->>'nom' = 'Les Potes b' and (j->'blason'->>'e')::int = 3 and j->'blason'->>'c2' = '#ffffff'
  and (j->>'chef')::boolean and jsonb_array_length(j->'membres') = 1 and length(j->>'code') = 8 from w14 where k = 'c'), 'cercle créé, nom et blason nettoyés');
select tab_sauver('{"moi": {"nom": "Alice"}}');
select pg_temp.ok(tab_restaurer()->'d'->'moi'->>'nom' = 'Alice', 'sauvegarde relue par son compte');

select pg_temp.qui('14141414-0000-0000-0000-00000000000b');
select pg_temp.ok(tab_restaurer() is null, 'la sauvegarde des autres reste cachée');
select pg_temp.ok((select tab_cercle((j->>'id')::uuid) is null from w14 where k = 'c'), 'un non-membre ne voit pas le cercle');
select pg_temp.ok((select (tab_cercle_apercu(upper(j->>'code'))->>'membres')::int = 1 from w14 where k = 'c'), 'aperçu du lien');
select tab_moi('{"nom": "Bob"}');
insert into w14 select 'cb', tab_cercle_rejoindre(j->>'code') from w14 where k = 'c';
select pg_temp.ok((select jsonb_array_length(j->'membres') = 2 and not (j->>'chef')::boolean from w14 where k = 'cb'), 'B rejoint par le lien');
select pg_temp.ok((select jsonb_array_length(tab_cercle_rejoindre(j->>'code')->'membres') = 2 from w14 where k = 'c'), 'rejoindre deux fois ne change rien');
select pg_temp.ok(jsonb_array_length(tab_mes_cercles()) = 1, 'mes cercles');
select pg_temp.refus($$select tab_cercle_modifier((select (j->>'id')::uuid from w14 where k = 'c'), 'Pirates', '{}')$$, 'seul le responsable modifie');

select pg_temp.qui('14141414-0000-0000-0000-00000000000c');
select pg_temp.refus($$select tab_cercle_rejoindre((select j->>'code' from w14 where k = 'c'))$$, 'un invité sans e-mail ne rejoint pas');

-- A défie B directement
select pg_temp.qui('14141414-0000-0000-0000-00000000000a');
insert into w14 select 'd', tab_creer('{"nom": "Alice"}', 1);
insert into w14 select 'di', tab_inviter((j->>'id')::uuid, '14141414-0000-0000-0000-00000000000b') from w14 where k = 'd';
select pg_temp.ok((select j->'pour'->>'nom' = 'Bob' from w14 where k = 'di'), 'défi réservé à B');
select pg_temp.refus($$select tab_inviter((select (j->>'id')::uuid from w14 where k = 'd'), '14141414-0000-0000-0000-00000000000d')$$, 'pas de défi réservé hors de ses cercles');
select pg_temp.qui('14141414-0000-0000-0000-00000000000d');
select pg_temp.ok((select tab_rejoindre((j->>'id')::uuid, '{"nom": "Dan"}')->>'moi' is null from w14 where k = 'd'), 'un autre ne prend pas un défi réservé');
select pg_temp.qui('14141414-0000-0000-0000-00000000000b');
select pg_temp.ok((select bool_or((x->>'pour_moi')::boolean) from jsonb_array_elements(tab_mes_duels()) x), 'B voit le défi dans ses matchs');
select pg_temp.ok((select (tab_rejoindre((j->>'id')::uuid, '{"nom": "Bob"}')->>'moi')::int = 1 from w14 where k = 'd'), 'B accepte');
select pg_temp.ok((select (tab_jouer((j->>'id')::uuid, 2, 0)->>'moi')::int = 1 from w14 where k = 'd'), 'B plonge et tire');
-- un défi refusé
select pg_temp.qui('14141414-0000-0000-0000-00000000000a');
insert into w14 select 'r', tab_creer('{"nom": "Alice"}', 2);
select tab_inviter((j->>'id')::uuid, '14141414-0000-0000-0000-00000000000b') from w14 where k = 'r';
select pg_temp.qui('14141414-0000-0000-0000-00000000000b');
select tab_refuser((j->>'id')::uuid) from w14 where k = 'r';
select pg_temp.ok((select (tab_duel((j->>'id')::uuid)->>'fini')::boolean and tab_duel((j->>'id')::uuid)->>'gagnant' is null from w14 where k = 'r'), 'défi refusé : annulé');

-- bilan entre membres : un duel fini gagné par A
reset role;
update duels set fini = true, gagnant = 0 where id = (select (j->>'id')::uuid from w14 where k = 'd');
select pg_temp.qui('14141414-0000-0000-0000-00000000000b');
select pg_temp.ok((select (select (m->>'v')::int = 1 and (m->>'d')::int = 0 from jsonb_array_elements(tab_cercle((j->>'id')::uuid)->'membres') m where m->'profil'->>'nom' = 'Alice')
  and (select (m->>'v')::int = 0 and (m->>'d')::int = 1 from jsonb_array_elements(tab_cercle((j->>'id')::uuid)->'membres') m where (m->>'moi')::boolean) from w14 where k = 'c'), 'bilan entre membres');

-- le responsable retire, puis part : B devient responsable ; B part : le cercle disparaît
select pg_temp.qui('14141414-0000-0000-0000-00000000000a');
select pg_temp.ok((select jsonb_array_length(tab_cercle_modifier((j->>'id')::uuid, 'Pirates', '{"e": 5}', true)->'membres') = 2 from w14 where k = 'c'), 'le responsable modifie');
select pg_temp.ok((select tab_cercle_apercu(j->>'code') is null from w14 where k = 'c'), 'l''ancien lien ne marche plus');
select tab_cercle_quitter((j->>'id')::uuid) from w14 where k = 'c';
select pg_temp.qui('14141414-0000-0000-0000-00000000000b');
select pg_temp.ok((select (tab_cercle((j->>'id')::uuid)->>'chef')::boolean from w14 where k = 'c'), 'le plus ancien membre devient responsable');
select tab_cercle_quitter((j->>'id')::uuid) from w14 where k = 'c';
reset role;
select pg_temp.ok((select not exists (select 1 from cercles where id = (j->>'id')::uuid) from w14 where k = 'c'), 'le dernier qui part supprime le cercle');
