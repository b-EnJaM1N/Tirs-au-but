-- Tirs au but : étape 7, sept célébrations (16 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 6. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Célébration d'un joueur (7e case de son tableau) : 0 au hasard, 1 poing serré, 2 index vers le ciel, 3 poings rageurs,
-- 4 glissade à genoux, 5 l'avion, 6 saut poing levé, 7 main à l'oreille.

create or replace function public.tab_equipe(e jsonb) returns jsonb
language plpgsql immutable set search_path = public as $$
declare res jsonb := '[]'; x jsonb; i int; niv int; total int := 0;
begin
  if jsonb_typeof(e) is distinct from 'object' or jsonb_typeof(e->'j') is distinct from 'array' then return null; end if;
  if jsonb_array_length(e->'j') < 6 then return null; end if;
  for i in 0..5 loop
    x := e->'j'->i;
    if jsonb_typeof(x) is distinct from 'array' then x := '[]'; end if;
    niv := greatest(1, tab_nombre(x->7, 5, 3)); total := total + niv;
    res := res || jsonb_build_array(jsonb_build_array(
      tab_texte(x->0, 12), tab_nombre(x->1, 2, 1), tab_nombre(x->2, 2, 1), tab_nombre(x->3, 6, 0),
      tab_nombre(x->4, 6, 0), tab_nombre(x->5, 4, 0), tab_nombre(x->6, 7, 0), niv));
  end loop;
  if total > 18 then -- trop de points : tout le monde au niveau 3
    for i in 0..5 loop res := jsonb_set(res, array[i::text, '7'], '3'); end loop;
  end if;
  return jsonb_build_object('n', tab_texte(e->'n', 16), 'j', res);
end $$;

revoke all on function public.tab_equipe(jsonb) from public, anon, authenticated;
