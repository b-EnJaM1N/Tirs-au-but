-- Tirs au but : étape 8, les fiches de match (16 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 7. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Le profil d'un joueur peut porter ses stats en bref ("s" : 18 nombres entiers), pour la fiche d'avant-match de son
-- adversaire : matchs, victoires, séries de victoires et de défaites, tirs, buts, tirs subis, arrêts, puis tirs et buts de
-- chacun des 5 tireurs. Autre chose que 18 entiers de 0 à 999 999 : pas de stats.

create or replace function public.tab_stats(s jsonb) returns jsonb
language sql immutable set search_path = public as $$
  select case when jsonb_typeof(s) = 'array' and jsonb_array_length(s) = 18
    and (select bool_and(jsonb_typeof(x) = 'number' and (x #>> '{}') ~ '^[0-9]{1,6}$') from jsonb_array_elements(s) x)
    then s end
$$;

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
  e := tab_equipe(p->'e');
  if e is not null then res := res || jsonb_build_object('e', e); end if;
  st := tab_stats(p->'s');
  if st is not null then res := res || jsonb_build_object('s', st); end if;
  return res;
end $$;

revoke all on function public.tab_stats(jsonb), public.tab_profil(jsonb) from public, anon, authenticated;
