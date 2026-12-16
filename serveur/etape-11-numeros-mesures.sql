-- Tirs au but : étape 11, numéros au choix, taille et poids (16 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 10. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Chaque joueur : taille en cm (155 à 215) et poids en kg (45 à 130), seulement pour l'apparence (les anciennes valeurs
-- 0 à 2 restent valables) ; en 10e case, son numéro (1 à 99), choisi par l'entraîneur. Le reste comme à l'étape 9.

create or replace function public.tab_mesure(v jsonb, mini int, maxi int) returns int
language sql immutable set search_path = public as $$
  select case when tab_nombre(v, maxi, -1) between 0 and 2 or tab_nombre(v, maxi, -1) between mini and maxi
    then tab_nombre(v, maxi, -1) else 1 end
$$;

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
    niv := greatest(1, tab_nombre(x->7, 5, 3)); total := total + niv;
    q := tab_nombre(x->8, 7, -1);
    if q < 0 or (i = 5) <> (q = 5) or q = any(places) then ok := false; end if;
    places := places || q;
    nums := nums || tab_nombre(x->9, 99, 0);
    res := res || jsonb_build_array(jsonb_build_array(
      tab_texte(x->0, 12), tab_mesure(x->1, 155, 215), tab_mesure(x->2, 45, 130), tab_nombre(x->3, 6, 0),
      tab_nombre(x->4, 6, 0), tab_nombre(x->5, 4, 0), tab_nombre(x->6, 7, 0), niv));
  end loop;
  if total > 18 then -- trop de points : tout le monde au niveau 3
    for i in 0..5 loop res := jsonb_set(res, array[i::text, '7'], '3'); end loop;
  end if;
  for i in 0..5 loop
    nu := nums[i + 1]; fin := '[]';
    if ok or nu > 0 then fin := fin || case when ok then to_jsonb(places[i + 1]) else 'null'::jsonb end; end if;
    if nu > 0 then fin := fin || to_jsonb(nu); end if;
    res := jsonb_set(res, array[i::text], (res->i) || fin);
  end loop;
  return jsonb_build_object('n', tab_texte(e->'n', 16), 'j', res);
end $$;

revoke all on function public.tab_mesure(jsonb, int, int), public.tab_equipe(jsonb) from public, anon, authenticated;
