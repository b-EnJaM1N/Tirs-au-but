-- Tests de etape-12-short-chaussettes.sql (après les étapes 1 à 12).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
select pg_temp.ok(tab_profil('{"nom":"A","m":{"c1":"#d62839","c2":"#111827","c3":"#ffffff","motif":"uni","num":7,"sh":"#ffffff","ch":"#ffc83d"}}')->'m'
  = '{"c1":"#d62839","c2":"#111827","c3":"#ffffff","motif":"uni","num":7,"sh":"#ffffff","ch":"#ffc83d"}', 'short et chaussettes gardés');
select pg_temp.ok(not (tab_profil('{"nom":"A","m":{"c1":"#d62839","sh":"","ch":"rouge"}}')->'m' ?| array['sh', 'ch']), 'auto ou couleur invalide : rien de gardé');
select pg_temp.ok(not (tab_profil('{"nom":"A","m":{"c1":"#d62839"}}')->'m' ? 'sh'), 'ancien maillot : inchangé');
