-- Tirs au but : étape 10, les ratés des petits niveaux (16 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 9. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Les trois règles de l'étape 6, plus une (version « douce », choix du 16 décembre) :
-- 4) Tir en bas ou au milieu raté 1 fois sur 10 pour un tireur 1 étoile, 1 fois sur 20 pour 2 étoiles, jamais au-delà :
--    sur le poteau ('p') pour un tir en bas, au-dessus ('h') pour un tir au milieu.

create or replace function public.tab_issue(s int, d int, r1 float8, r2 float8, nt int, ng int) returns text
language plpgsql immutable set search_path = public as $$
declare rate float8[] := array[1.0 / 4, 1.0 / 5, 1.0 / 6, 1.0 / 8, 1.0 / 10]; al float8[] := array[.35, .45, .55, .65, .75];
  banal float8[] := array[1.0 / 10, 1.0 / 20, 0, 0, 0];
begin
  if s >= 3 then -- lucarne
    if r1 < rate[nt] then return case when r2 < .4 then 'p' else 'h' end; end if;
    return case when d = s and r2 < al[ng] then 'a' else 'b' end;
  end if;
  if r1 < banal[nt] then return case when s = 1 then 'h' else 'p' end; end if;
  return case when d = s then 'a' else 'b' end;
end $$;

revoke all on function public.tab_issue(int, int, float8, float8, int, int) from public, anon, authenticated;
