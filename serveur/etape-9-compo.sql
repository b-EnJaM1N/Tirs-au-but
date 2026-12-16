-- Tirs au but : étape 9, la compo (16 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 8. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- L'effectif compte 8 joueurs : 7 joueurs de champ (places 0 à 4, 6 et 7) et le gardien (place 5). Avant le match,
-- l'entraîneur aligne 5 tireurs dans l'ordre de passage : le profil n'envoie que les 6 joueurs alignés (5 tireurs puis le
-- gardien), et chacun porte en 9e case sa place dans l'effectif (pour garder son numéro, son visage et ses stats).
-- Les 18 points d'étoiles comptent pour ces 6 joueurs alignés (comme avant). Places incohérentes : aucune place gardée.

create or replace function public.tab_equipe(e jsonb) returns jsonb
language plpgsql immutable set search_path = public as $$
declare res jsonb := '[]'; x jsonb; i int; niv int; total int := 0; places int[] := '{}'; q int; ok boolean := true;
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
    res := res || jsonb_build_array(jsonb_build_array(
      tab_texte(x->0, 12), tab_nombre(x->1, 2, 1), tab_nombre(x->2, 2, 1), tab_nombre(x->3, 6, 0),
      tab_nombre(x->4, 6, 0), tab_nombre(x->5, 4, 0), tab_nombre(x->6, 7, 0), niv));
  end loop;
  if total > 18 then -- trop de points : tout le monde au niveau 3
    for i in 0..5 loop res := jsonb_set(res, array[i::text, '7'], '3'); end loop;
  end if;
  if ok then
    for i in 0..5 loop res := jsonb_set(res, array[i::text], (res->i) || to_jsonb(places[i + 1])); end loop;
  end if;
  return jsonb_build_object('n', tab_texte(e->'n', 16), 'j', res);
end $$;

revoke all on function public.tab_equipe(jsonb) from public, anon, authenticated;
