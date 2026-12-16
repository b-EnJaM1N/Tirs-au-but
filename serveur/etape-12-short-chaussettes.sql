-- Tirs au but : étape 12, couleur du short et des chaussettes (16 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 11. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Le maillot garde en plus « sh » (short) et « ch » (chaussettes) quand ce sont des couleurs valables ;
-- sans elles, le jeu les choisit tout seul (comme avant). Le reste comme à l'étape 8.

create or replace function public.tab_profil(p jsonb) returns jsonb
language plpgsql immutable set search_path = public as $$
declare m jsonb := coalesce(p->'m', '{}'); c text; res jsonb; num int; e jsonb; st jsonb;
begin
  num := case when (m->>'num') ~ '^[0-9]{1,2}$' then greatest(1, (m->>'num')::int) else 1 end;
  res := jsonb_build_object(
    'u', left(regexp_replace(coalesce(p->>'u', ''), '[^A-Za-z0-9]', '', 'g'), 12),
    'nom', coalesce(nullif(left(regexp_replace(coalesce(p->>'nom', ''), '[<>&"]', '', 'g'), 12), ''), 'Joueur'),
    'm', jsonb_build_object(
      'motif', case when (m->>'motif') in ('uni', 'rayures', 'cerceaux', 'moitie', 'echarpe', 'damier', 'manches', 'chevron') then m->>'motif' else 'uni' end,
      'num', num));
  foreach c in array array['c1', 'c2', 'c3'] loop
    res := jsonb_set(res, array['m', c], to_jsonb(case when (m->>c) ~ '^#[0-9a-fA-F]{6}$' then m->>c else '#ffffff' end));
  end loop;
  foreach c in array array['sh', 'ch'] loop
    if (m->>c) ~ '^#[0-9a-fA-F]{6}$' then res := jsonb_set(res, array['m', c], to_jsonb(m->>c)); end if;
  end loop;
  e := tab_equipe(p->'e');
  if e is not null then res := res || jsonb_build_object('e', e); end if;
  st := tab_stats(p->'s');
  if st is not null then res := res || jsonb_build_object('s', st); end if;
  return res;
end $$;

revoke all on function public.tab_profil(jsonb) from public, anon, authenticated;
