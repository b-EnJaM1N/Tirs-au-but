-- Tirs au but : étape 5, les niveaux des joueurs (16 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 4. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Chaque joueur de l'équipe a un niveau de 1 à 5 (8e case de son tableau) ; 18 points au plus pour les 6 joueurs, sinon tout
-- le monde revient à 3. Le niveau du tireur règle ses lucarnes ratées, celui du gardien ses arrêts quand il a deviné.
-- Un duel peut être « à armes égales » (tout le monde niveau 3) : le créateur l'indique dans son profil ("egal": true).

alter table public.duels add column if not exists egal boolean not null default false;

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
      tab_nombre(x->4, 6, 0), tab_nombre(x->5, 4, 0), tab_nombre(x->6, 3, 0), niv));
  end loop;
  if total > 18 then -- trop de points : tout le monde au niveau 3
    for i in 0..5 loop res := jsonb_set(res, array[i::text, '7'], '3'); end loop;
  end if;
  return jsonb_build_object('n', tab_texte(e->'n', 16), 'j', res);
end $$;

-- niveau du joueur n° i (0-4 tireurs, 5 gardien) d'un profil ; 3 sans équipe
create or replace function public.tab_niveau(profil jsonb, i int) returns int language sql immutable as $$
  select coalesce(case when (profil->'e'->'j'->i->>7) ~ '^[1-5]$' then (profil->'e'->'j'->i->>7)::int end, 3)
$$;

create or replace function public.tab_issue(s int, d int, r1 float8, r2 float8, nt int, ng int) returns text
language plpgsql immutable set search_path = public as $$
declare cote int[] := array[-1, 0, 1, -1, 1]; cs int := cote[s + 1]; cd int := cote[d + 1];
  rate float8[] := array[.25, .2, 1.0 / 6, .125, 1.0 / 12]; al float8[] := array[.4, .47, .55, .62, .7];
  alb float8[] := array[.04, .07, .1, .13, .16]; abh float8[] := array[.18, .24, .3, .36, .42];
begin
  if s >= 3 then -- lucarne
    if r1 < rate[nt] then return case when r2 < .4 then 'p' else 'h' end; end if;
    if d = s then return case when r2 < al[ng] then 'a' else 'b' end; end if;
    return case when cd = cs and r2 < alb[ng] then 'a' else 'b' end;
  end if;
  if d = s then return 'a'; end if;
  return case when s <> 1 and d >= 3 and cd = cs and r2 < abh[ng] then 'a' else 'b' end;
end $$;
create or replace function public.tab_issue(s int, d int, r1 float8, r2 float8) returns text language sql immutable as $$
  select public.tab_issue(s, d, r1, r2, 3, 3)
$$;

-- comme à l'étape 4, plus « à armes égales »
create or replace function public.tab_vue(x public.duels, qui uuid) returns jsonb
language plpgsql stable set search_path = public as $$
declare moi int := case when qui = x.a then 0 when qui = x.b then 1 end; tirs jsonb := x.tirs; n int := jsonb_array_length(x.tirs);
  vu_ami timestamptz := case moi when 0 then x.vu_b when 1 then x.vu_a end;
begin
  if n > 0 and not x.fini and (tirs->-1->'d' is null or tirs->-1->'d' = 'null'::jsonb) and moi is distinct from (n - 1) % 2 then
    tirs := jsonb_set(tirs, array[(n - 1)::text], '{"s": null, "d": null, "p": null}');
  end if;
  return jsonb_build_object('id', x.id, 'moi', moi, 'joueurs', jsonb_build_array(x.profil_a, x.profil_b), 'tirs', tirs,
    'tour', case when x.fini then null else tab_tour(x.tirs) end, 'limite', x.limite, 'fini', x.fini,
    'gagnant', x.gagnant, 'forfait', x.forfait, 'maj', x.maj, 'ami_la', coalesce(vu_ami > now() - interval '15 seconds', false),
    'zones', x.zones, 'egal', x.egal);
end $$;

-- comme à l'étape 1, plus « à armes égales » (lu dans le profil du créateur)
create or replace function public.tab_creer(profil jsonb, s int, px int default null, py int default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels;
begin
  if qui is null then raise exception 'non connecté'; end if;
  if not tab_zone(s) then raise exception 'zone invalide'; end if;
  perform tab_echeances(qui);
  if (select count(*) from duels where a = qui and not fini) >= 20 then raise exception 'trop de défis en cours'; end if;
  insert into duels (a, profil_a, tirs, egal) values (qui, tab_profil(profil), jsonb_build_array(tab_tir(s, px, py)),
    coalesce(profil->>'egal' = 'true', false)) returning * into x;
  return tab_vue(x, qui);
end $$;

-- comme à l'étape 4, avec les niveaux du tireur et du gardien
create or replace function public.tab_jouer(duel uuid, d int, s int default null, px int default null, py int default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; moi int; n int; g smallint; plonge boolean := false; tir jsonb; nt int := 3; ng int := 3;
begin
  if qui is null then raise exception 'non connecté'; end if;
  perform tab_echeances(qui);
  select * into x from duels where id = duel for update;
  if not found then raise exception 'duel introuvable'; end if;
  moi := case when qui = x.a then 0 when qui = x.b then 1 end;
  if moi is null or x.fini or tab_tour(x.tirs) <> moi then raise exception 'pas ton tour'; end if;
  n := jsonb_array_length(x.tirs);
  if n > 0 and (x.tirs->-1->'d' is null or x.tirs->-1->'d' = 'null'::jsonb) then
    if d is null or d < 0 or d >= x.zones then raise exception 'zone invalide'; end if;
    if not x.egal then -- tir n° n-1 : tireur de l'équipe (n-1) % 2, à la place ((n-1) / 2) % 5 ; gardien de l'autre équipe
      nt := tab_niveau(case when (n - 1) % 2 = 0 then x.profil_a else x.profil_b end, ((n - 1) / 2) % 5);
      ng := tab_niveau(case when (n - 1) % 2 = 0 then x.profil_b else x.profil_a end, 5);
    end if;
    tir := x.tirs->(n - 1);
    tir := tir || jsonb_build_object('d', d, 'r', case when x.zones = 5 then tab_issue((tir->>'s')::int, d, random(), random(), nt, ng)
      when (tir->>'s')::int <> d then 'b' else 'a' end);
    x.tirs := jsonb_set(x.tirs, array[(n - 1)::text], tir);
    plonge := true;
  end if;
  g := tab_bilan(x.tirs);
  if g is null and (s is not null or not plonge) then
    if s is null or s < 0 or s >= x.zones then raise exception 'zone invalide'; end if;
    x.tirs := x.tirs || jsonb_build_array(tab_tir(s, px, py));
  end if;
  update duels set tirs = x.tirs, fini = g is not null, gagnant = g, limite = now() + interval '24 hours', maj = now()
    where id = duel returning * into x;
  return tab_vue(x, qui);
end $$;

revoke all on function public.tab_equipe(jsonb), public.tab_niveau(jsonb, int), public.tab_issue(int, int, float8, float8, int, int),
  public.tab_issue(int, int, float8, float8), public.tab_vue(public.duels, uuid) from public, anon, authenticated;
revoke all on function public.tab_creer(jsonb, int, int, int), public.tab_jouer(uuid, int, int, int, int) from public, anon;
grant execute on function public.tab_creer(jsonb, int, int, int), public.tab_jouer(uuid, int, int, int, int) to authenticated;
