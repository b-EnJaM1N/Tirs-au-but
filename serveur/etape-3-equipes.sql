-- Tirs au but : étape 3, les équipes personnalisées (16 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 et 2. On peut la recoller sans risque.
-- Le profil d'un joueur garde maintenant son équipe : un nom d'équipe (16 lettres au plus) et 6 joueurs
-- (5 tireurs puis le gardien), chacun [nom, taille 0-2, corpulence 0-2, coiffure 0-6, cheveux 0-6, peau 0-4, célébration 0-3].
-- Tout est vérifié ici : un nombre hors des limites reprend sa valeur par défaut, les noms perdent les signes < > & ".

create or replace function public.tab_nombre(v jsonb, maxi int, defaut int) returns int
language sql immutable set search_path = public as $$
  select case when jsonb_typeof(v) = 'number' and (v #>> '{}') ~ '^[0-9]+$' and (v #>> '{}')::numeric <= maxi
    then (v #>> '{}')::int else defaut end
$$;

create or replace function public.tab_texte(v jsonb, n int) returns text
language sql immutable set search_path = public as $$
  select left(btrim(regexp_replace(case when jsonb_typeof(v) = 'string' then v #>> '{}' else '' end, '[<>&"]', '', 'g')), n)
$$;

create or replace function public.tab_equipe(e jsonb) returns jsonb
language plpgsql immutable set search_path = public as $$
declare res jsonb := '[]'; x jsonb; i int;
begin
  if jsonb_typeof(e) is distinct from 'object' or jsonb_typeof(e->'j') is distinct from 'array' then return null; end if;
  if jsonb_array_length(e->'j') < 6 then return null; end if;
  for i in 0..5 loop
    x := e->'j'->i;
    if jsonb_typeof(x) is distinct from 'array' then x := '[]'; end if;
    res := res || jsonb_build_array(jsonb_build_array(
      tab_texte(x->0, 12), tab_nombre(x->1, 2, 1), tab_nombre(x->2, 2, 1), tab_nombre(x->3, 6, 0),
      tab_nombre(x->4, 6, 0), tab_nombre(x->5, 4, 0), tab_nombre(x->6, 3, 0)));
  end loop;
  return jsonb_build_object('n', tab_texte(e->'n', 16), 'j', res);
end $$;

-- même profil qu'à l'étape 1, plus l'équipe s'il y en a une
create or replace function public.tab_profil(p jsonb) returns jsonb
language plpgsql immutable set search_path = public as $$
declare m jsonb := coalesce(p->'m', '{}'); c text; res jsonb; num int; e jsonb;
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
  return res;
end $$;

-- fonctions de calcul seulement (appelées par les autres) : personne ne les appelle directement
revoke execute on function public.tab_nombre(jsonb, int, int), public.tab_texte(jsonb, int), public.tab_equipe(jsonb), public.tab_profil(jsonb) from public, anon, authenticated;
