-- Tirs au but : étape 16, règles simplifiées (17 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 15. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Seul le tireur a des étoiles (1 à 5) ; tous les gardiens se valent (niveau 3), et l'équipe a 15 crédits pour ses
-- 5 tireurs (au-delà, ils reviennent tous à 3).
--   1) Lucarne ratée (poteau ou au-dessus) 30 % du temps (1★), 25, 20, 15, 10 % (5★).
--   2) Lucarne devinée et cadrée : arrêtée 55 % du temps.
--   3) Bas ou milieu raté 1 fois sur 10 (1★), 1 fois sur 20 (2★), jamais à partir de 3★.
--   4) Bas ou milieu deviné et cadré : arrêté, sauf 1 fois sur 10 pour un tireur de 4★, 2 fois sur 10 pour 5★.
-- Le niveau du gardien (ng) reste dans la liste des paramètres pour les anciens appels, mais ne compte plus.

create or replace function public.tab_issue(s int, d int, r1 float8, r2 float8, nt int, ng int) returns text
language plpgsql immutable set search_path = public as $$
declare rate float8[] := array[.3, .25, .2, .15, .1]; banal float8[] := array[1.0/10, 1.0/20, 0, 0, 0];
  n int := least(5, greatest(1, coalesce(nt, 3)));
begin
  if s >= 3 then if r1 < rate[n] then return case when r2 < .4 then 'p' else 'h' end; end if;
    return case when d = s and r2 < .55 then 'a' else 'b' end; end if;
  if r1 < banal[n] then return case when s = 1 then 'h' else 'p' end; end if;
  return case when d = s and r2 >= greatest(0, n - 3) / 10.0 then 'a' else 'b' end;
end $$;
revoke all on function public.tab_issue(int, int, float8, float8, int, int) from public, anon, authenticated;

create or replace function public.tab_equipe(e jsonb) returns jsonb
language plpgsql immutable set search_path = public as $$
declare res jsonb := '[]'; x jsonb; i int; niv int; total int := 0; places int[] := '{}'; q int; ok boolean := true;
  nums int[] := '{}'; nu int; fin jsonb;
begin
  if jsonb_typeof(e) is distinct from 'object' or jsonb_typeof(e->'j') is distinct from 'array' then return null; end if;
  if jsonb_array_length(e->'j') < 6 then return null; end if;
  for i in 0..5 loop
    x := e->'j'->i;
    if jsonb_typeof(x) is distinct from 'array' then x := '[]'; end if;
    niv := case when i = 5 then 3 else greatest(1, tab_nombre(x->7, 5, 3)) end; -- le gardien : toujours 3
    if i < 5 then total := total + niv; end if;
    q := tab_nombre(x->8, 7, -1);
    if q < 0 or (i = 5) <> (q = 5) or q = any(places) then ok := false; end if;
    places := places || q;
    nums := nums || tab_nombre(x->9, 99, 0);
    res := res || jsonb_build_array(jsonb_build_array(
      tab_texte(x->0, 12), tab_mesure(x->1, 155, 215), tab_mesure(x->2, 45, 130), tab_nombre(x->3, 6, 0),
      tab_nombre(x->4, 6, 0), tab_nombre(x->5, 4, 0), tab_nombre(x->6, 7, 0), niv));
  end loop;
  if total > 15 then -- trop de crédits pour les 5 tireurs : tous au niveau 3
    for i in 0..4 loop res := jsonb_set(res, array[i::text, '7'], '3'); end loop;
  end if;
  for i in 0..5 loop
    nu := nums[i + 1]; fin := '[]';
    if ok or nu > 0 then fin := fin || case when ok then to_jsonb(places[i + 1]) else 'null'::jsonb end; end if;
    if nu > 0 then fin := fin || to_jsonb(nu); end if;
    res := jsonb_set(res, array[i::text], (res->i) || fin);
  end loop;
  return jsonb_build_object('n', tab_texte(e->'n', 16), 'j', res);
end $$;
revoke all on function public.tab_equipe(jsonb) from public, anon, authenticated;
