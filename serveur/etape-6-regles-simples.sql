-- Tirs au but : étape 6, trois règles simples (16 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 5. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- 1) Lucarne ratée (poteau ou au-dessus) 1 fois sur 4 / 5 / 6 / 8 / 10 selon le niveau du tireur (1 à 5).
-- 2) Lucarne devinée : arrêtée 35 / 45 / 55 / 65 / 75 % du temps selon le niveau du gardien.
-- 3) Bas ou milieu deviné : toujours arrêté. Tout le reste est but.

create or replace function public.tab_issue(s int, d int, r1 float8, r2 float8, nt int, ng int) returns text
language plpgsql immutable set search_path = public as $$
declare rate float8[] := array[1.0 / 4, 1.0 / 5, 1.0 / 6, 1.0 / 8, 1.0 / 10]; al float8[] := array[.35, .45, .55, .65, .75];
begin
  if s >= 3 then -- lucarne
    if r1 < rate[nt] then return case when r2 < .4 then 'p' else 'h' end; end if;
    return case when d = s and r2 < al[ng] then 'a' else 'b' end;
  end if;
  return case when d = s then 'a' else 'b' end;
end $$;

revoke all on function public.tab_issue(int, int, float8, float8, int, int) from public, anon, authenticated;
