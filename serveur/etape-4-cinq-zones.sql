-- Tirs au but : étape 4, les 5 zones de tir (16 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1, 2 et 3. On peut la recoller sans risque.
-- (Si on recolle un jour l'étape 1 ou 2, recoller ensuite celle-ci.)
-- Zones : 0 bas gauche, 1 milieu, 2 bas droite, 3 lucarne gauche, 4 lucarne droite. Les duels commencés avant gardent
-- leurs 3 zones (0 gauche, 1 milieu, 2 droite) et leurs règles (but si le gardien n'a pas plongé du bon côté).
-- Avec 5 zones, le résultat de chaque tir est tiré au sort ICI, au moment du plongeon, et gardé dans le tir (r) :
-- 'b' but, 'a' arrêt, 'p' poteau, 'h' au-dessus. Mêmes règles que le jeu (fonction issue dans jeu/index.html).

alter table public.duels add column if not exists zones smallint not null default 3;
alter table public.duels alter column zones set default 5;

create or replace function public.tab_zone(z int) returns boolean language sql immutable as $$ select z between 0 and 4 $$;

create or replace function public.tab_issue(s int, d int, r1 float8, r2 float8) returns text
language plpgsql immutable set search_path = public as $$
declare cote int[] := array[-1, 0, 1, -1, 1]; cs int := cote[s + 1]; cd int := cote[d + 1];
begin
  if s >= 3 then -- lucarne
    if r1 < 1.0 / 6 then return case when r2 < .4 then 'p' else 'h' end; end if;
    if d = s then return case when r2 < .55 then 'a' else 'b' end; end if;
    return case when cd = cs and r2 < .1 then 'a' else 'b' end;
  end if;
  if d = s then return 'a'; end if;
  return case when s <> 1 and d >= 3 and cd = cs and r2 < .3 then 'a' else 'b' end;
end $$;

-- un tir est un but si son résultat est 'b' (anciens duels : si le gardien n'a pas choisi la même zone)
create or replace function public.tab_but(t jsonb) returns boolean language sql immutable as $$
  select coalesce(t->>'r' = 'b', (t->>'s') <> (t->>'d'))
$$;

create or replace function public.tab_bilan(tirs jsonb) returns smallint
language plpgsql immutable set search_path = public as $$
declare buts int[] := array[0, 0]; pris int[] := array[0, 0]; k int := 0; t jsonb; j int; reste0 int; reste1 int;
begin
  for t in select value from jsonb_array_elements(tirs) loop
    exit when t->'d' is null or t->'d' = 'null'::jsonb;
    j := k % 2 + 1; pris[j] := pris[j] + 1;
    if tab_but(t) then buts[j] := buts[j] + 1; end if;
    k := k + 1;
  end loop;
  if pris[1] <= 5 and pris[2] <= 5 then
    reste0 := 5 - pris[1]; reste1 := 5 - pris[2];
    if buts[1] > buts[2] + reste1 then return 0; end if;
    if buts[2] > buts[1] + reste0 then return 1; end if;
    if pris[1] = 5 and pris[2] = 5 and buts[1] <> buts[2] then return case when buts[1] > buts[2] then 0 else 1 end; end if;
  elsif pris[1] = pris[2] and buts[1] <> buts[2] then
    return case when buts[1] > buts[2] then 0 else 1 end;
  end if;
  return null;
end $$;

-- comme à l'étape 2, plus le nombre de zones du duel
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
    'zones', x.zones);
end $$;

-- comme à l'étape 1, mais chaque zone est vérifiée selon le duel, et le résultat est tiré au sort au plongeon
create or replace function public.tab_jouer(duel uuid, d int, s int default null, px int default null, py int default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; moi int; n int; g smallint; plonge boolean := false; tir jsonb;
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
    tir := x.tirs->(n - 1);
    tir := tir || jsonb_build_object('d', d, 'r', case when x.zones = 5 then tab_issue((tir->>'s')::int, d, random(), random())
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

revoke all on function public.tab_zone(int), public.tab_issue(int, int, float8, float8), public.tab_but(jsonb), public.tab_bilan(jsonb),
  public.tab_vue(public.duels, uuid) from public, anon, authenticated;
revoke all on function public.tab_jouer(uuid, int, int, int, int) from public, anon;
grant execute on function public.tab_jouer(uuid, int, int, int, int) to authenticated;
