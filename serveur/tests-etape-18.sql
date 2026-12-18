-- Tests de etape-18-gardien-15.sql (après les étapes 1 à 18).
set client_min_messages = notice;
\set QUIET on
\set ON_ERROR_STOP 1
create or replace function pg_temp.ok(c boolean, m text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'ÉCHEC : %', m; end if; raise notice 'ok : %', m; end $$;
reset role;
\ir etape-18-gardien-15.sql
-- Krantz (précision 14, puissance 13 à gauche) tire à gauche, le gardien Tuck (détente 13) a deviné : but 85 % × 25 % ≈
-- 21 % du temps avec un gardien à 15 (850 sur 4 000) ; avec la vraie détente de Tuck, ce serait 85 % × 31 % ≈ 26 % (1 054).
select pg_temp.ok((select count(*) filter (where r = 'b') between 750 and 950 from (select tab_resultat(jsonb_populate_record(null::public.duels,
  '{"zones": 3, "avance": true, "profil_a": {"e":{"k":["krantz"]}}, "profil_b": {"e":{"k":[null,null,null,null,null,"tuck"]}}}'), 0, 0, 0) r
  from generate_series(1, 4000)) z), 'mode Avancé : le gardien du marché compte comme un gardien à 15');
select pg_temp.ok((select bool_and(tab_resultat(jsonb_populate_record(null::public.duels, '{"zones": 3, "avance": false}'), 0, 0, 1) = 'b')
  and bool_and(tab_resultat(jsonb_populate_record(null::public.duels, '{"zones": 3, "avance": false}'), 0, 2, 2) = 'a') from generate_series(1, 20)),
  'mode Normal : inchangé');
