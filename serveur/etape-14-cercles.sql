-- Tirs au but : étape 14, les cercles (17 décembre, étape A du plan validé).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 13. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Un cercle : un nom, un blason (emblème + deux couleurs), un responsable, un lien d'invitation, 100 membres au plus,
-- 20 cercles au plus par joueur. Pour créer ou rejoindre un cercle, il faut avoir sauvegardé son compte par e-mail.
-- On peut défier un membre directement (le défi lui est réservé et apparaît dans ses matchs) ; il peut le refuser.
-- La sauvegarde du jeu (équipe, stats, carrière) est gardée pour le compte, lisible par lui seul.

-- le profil public de chaque joueur (nom, maillot, équipe), tel que les membres de ses cercles le voient
create table if not exists public.joueurs (
  id uuid primary key,
  profil jsonb not null,
  maj timestamptz not null default now()
);
alter table public.joueurs enable row level security;
revoke all on public.joueurs from anon, authenticated;

-- la sauvegarde du téléphone, pour la retrouver sur un autre
create table if not exists public.sauvegardes (
  id uuid primary key,
  d jsonb not null,
  maj timestamptz not null default now()
);
alter table public.sauvegardes enable row level security;
revoke all on public.sauvegardes from anon, authenticated;

create table if not exists public.cercles (
  id uuid primary key default gen_random_uuid(),
  nom text not null,
  blason jsonb not null,
  chef uuid not null,
  code text not null unique,
  cree timestamptz not null default now()
);
create table if not exists public.membres (
  cercle uuid not null references public.cercles (id) on delete cascade,
  joueur uuid not null,
  depuis timestamptz not null default now(),
  primary key (cercle, joueur)
);
create index if not exists membres_joueur on public.membres (joueur);
alter table public.cercles enable row level security;
alter table public.membres enable row level security;
revoke all on public.cercles, public.membres from anon, authenticated;

-- un défi réservé à un joueur (défier un membre de son cercle)
alter table public.duels add column if not exists invite uuid;
create index if not exists duels_invite on public.duels (invite, maj desc) where invite is not null;

-- le compte est-il sauvegardé par e-mail ? (un compte invité n'a pas d'e-mail)
create or replace function public.tab_a_email(qui uuid) returns boolean
language sql stable security definer set search_path = public, auth as $$
  select coalesce((select u.email is not null and u.email <> '' from auth.users u where u.id = qui), false)
$$;

create or replace function public.tab_code_cercle() returns text
language sql volatile as $$
  select string_agg(substr('abcdefghjkmnpqrstuvwxyz23456789', 1 + floor(random() * 31)::int, 1), '') from generate_series(1, 8)
$$;

create or replace function public.tab_nom_cercle(n text) returns text
language sql immutable as $$
  select nullif(btrim(left(regexp_replace(regexp_replace(coalesce(n, ''), '[<>&"\\]', '', 'g'), '\s+', ' ', 'g'), 24)), '')
$$;

-- blason : {"e": emblème de 0 à 15, "c1": fond, "c2": bord}
create or replace function public.tab_blason(b jsonb) returns jsonb
language sql immutable as $$
  select jsonb_build_object(
    'e', case when (b->>'e') ~ '^[0-9]{1,2}$' and (b->>'e')::int between 0 and 15 then (b->>'e')::int else 0 end,
    'c1', case when (b->>'c1') ~ '^#[0-9a-fA-F]{6}$' then b->>'c1' else '#1d4ed8' end,
    'c2', case when (b->>'c2') ~ '^#[0-9a-fA-F]{6}$' then b->>'c2' else '#ffffff' end)
$$;

-- garder son profil public à jour (appelé par le jeu en ouvrant les cercles et avant un défi)
create or replace function public.tab_moi(profil jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid();
begin
  if qui is null then raise exception 'non connecté'; end if;
  insert into joueurs (id, profil) values (qui, tab_profil(profil))
    on conflict (id) do update set profil = excluded.profil, maj = now();
end $$;

create or replace function public.tab_sauver(d jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid();
begin
  if qui is null then raise exception 'non connecté'; end if;
  if not tab_a_email(qui) then raise exception 'compte sans e-mail'; end if;
  if jsonb_typeof(d) <> 'object' or octet_length(d::text) > 300000 then raise exception 'sauvegarde invalide'; end if;
  insert into sauvegardes (id, d) values (qui, d) on conflict (id) do update set d = excluded.d, maj = now();
end $$;

create or replace function public.tab_restaurer() returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('d', d, 'maj', maj) from sauvegardes where id = auth.uid()
$$;

-- ce qu'un membre voit d'un cercle : les membres (profil, bilan entre membres), le responsable, le lien
create or replace function public.tab_vue_cercle(c public.cercles, qui uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('id', c.id, 'nom', c.nom, 'blason', c.blason, 'code', c.code, 'chef', c.chef = qui,
    'membres', coalesce((select jsonb_agg(jsonb_build_object(
        'id', m.joueur, 'moi', m.joueur = qui, 'chef', m.joueur = c.chef, 'depuis', m.depuis,
        'profil', coalesce(j.profil, '{"nom": "Joueur"}'),
        'v', (select count(*) from duels d join membres o on o.cercle = c.id and o.joueur = case when d.a = m.joueur then d.b else d.a end
               where d.fini and d.b is not null and (d.a = m.joueur or d.b = m.joueur) and d.gagnant = case when d.a = m.joueur then 0 else 1 end),
        'd', (select count(*) from duels d join membres o on o.cercle = c.id and o.joueur = case when d.a = m.joueur then d.b else d.a end
               where d.fini and d.b is not null and (d.a = m.joueur or d.b = m.joueur) and d.gagnant = case when d.a = m.joueur then 1 else 0 end))
      order by m.depuis)
      from membres m left join joueurs j on j.id = m.joueur where m.cercle = c.id), '[]'))
$$;

create or replace function public.tab_cercle_creer(nom text, blason jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); n text := tab_nom_cercle(nom); c cercles;
begin
  if qui is null then raise exception 'non connecté'; end if;
  if not tab_a_email(qui) then raise exception 'compte sans e-mail'; end if;
  if n is null or char_length(n) < 2 then raise exception 'nom invalide'; end if;
  if (select count(*) from membres where joueur = qui) >= 20 then raise exception 'trop de cercles'; end if;
  insert into cercles (nom, blason, chef, code) values (n, tab_blason(blason), qui, tab_code_cercle()) returning * into c;
  insert into membres (cercle, joueur) values (c.id, qui);
  return tab_vue_cercle(c, qui);
end $$;

-- avant de rejoindre : ce que montre le lien d'invitation
create or replace function public.tab_cercle_apercu(code text) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('nom', c.nom, 'blason', c.blason, 'membres', (select count(*) from membres m where m.cercle = c.id),
    'deja', exists (select 1 from membres m where m.cercle = c.id and m.joueur = auth.uid()),
    'id', case when exists (select 1 from membres m where m.cercle = c.id and m.joueur = auth.uid()) then c.id end)
  from cercles c where c.code = lower(btrim(tab_cercle_apercu.code))
$$;

create or replace function public.tab_cercle_rejoindre(code text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); c cercles;
begin
  if qui is null then raise exception 'non connecté'; end if;
  if not tab_a_email(qui) then raise exception 'compte sans e-mail'; end if;
  select * into c from cercles where cercles.code = lower(btrim(tab_cercle_rejoindre.code)) for update;
  if not found then raise exception 'cercle introuvable'; end if;
  if not exists (select 1 from membres where cercle = c.id and joueur = qui) then
    if (select count(*) from membres where joueur = qui) >= 20 then raise exception 'trop de cercles'; end if;
    if (select count(*) from membres where cercle = c.id) >= 100 then raise exception 'cercle plein'; end if;
    insert into membres (cercle, joueur) values (c.id, qui);
  end if;
  return tab_vue_cercle(c, qui);
end $$;

create or replace function public.tab_mes_cercles() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'nom', c.nom, 'blason', c.blason, 'chef', c.chef = auth.uid(),
    'membres', (select count(*) from membres o where o.cercle = c.id)) order by m.depuis), '[]')
  from membres m join cercles c on c.id = m.cercle where m.joueur = auth.uid()
$$;

create or replace function public.tab_cercle(cercle uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); c cercles;
begin
  if qui is null then raise exception 'non connecté'; end if;
  select * into c from cercles where id = cercle;
  if not found or not exists (select 1 from membres m where m.cercle = c.id and m.joueur = qui) then return null; end if;
  return tab_vue_cercle(c, qui);
end $$;

-- le responsable : renommer, changer le blason, changer le lien, retirer un membre, supprimer le cercle
create or replace function public.tab_cercle_modifier(cercle uuid, nom text, blason jsonb, nouveau_lien boolean default false) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); n text := tab_nom_cercle(nom); c cercles;
begin
  if qui is null then raise exception 'non connecté'; end if;
  if n is null or char_length(n) < 2 then raise exception 'nom invalide'; end if;
  update cercles set nom = n, blason = tab_blason(tab_cercle_modifier.blason),
    code = case when nouveau_lien then tab_code_cercle() else code end
    where id = cercle and chef = qui returning * into c;
  if not found then raise exception 'réservé au responsable'; end if;
  return tab_vue_cercle(c, qui);
end $$;

create or replace function public.tab_cercle_retirer(cercle uuid, joueur uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); c cercles;
begin
  if qui is null then raise exception 'non connecté'; end if;
  select * into c from cercles where id = cercle and chef = qui;
  if not found then raise exception 'réservé au responsable'; end if;
  if joueur = qui then raise exception 'le responsable ne se retire pas'; end if;
  delete from membres m where m.cercle = c.id and m.joueur = tab_cercle_retirer.joueur;
  return tab_vue_cercle(c, qui);
end $$;

-- quitter : si le responsable part, le plus ancien membre le remplace ; le dernier qui part supprime le cercle
create or replace function public.tab_cercle_quitter(cercle uuid) returns void
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); suivant uuid;
begin
  if qui is null then raise exception 'non connecté'; end if;
  delete from membres m where m.cercle = tab_cercle_quitter.cercle and m.joueur = qui;
  if not found then return; end if;
  select m.joueur into suivant from membres m where m.cercle = tab_cercle_quitter.cercle order by m.depuis limit 1;
  if suivant is null then delete from cercles where id = tab_cercle_quitter.cercle;
  else update cercles set chef = suivant where id = tab_cercle_quitter.cercle and chef = qui;
  end if;
end $$;

create or replace function public.tab_cercle_supprimer(cercle uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'non connecté'; end if;
  delete from cercles where id = cercle and chef = auth.uid();
  if not found then raise exception 'réservé au responsable'; end if;
end $$;

-- comme à l'étape 1, plus les défis réservés (annulés eux aussi s'ils ne sont pas acceptés en 24 h)
create or replace function public.tab_echeances(qui uuid) returns void
language sql security definer set search_path = public as $$
  update duels set fini = true, maj = now(),
    forfait = b is not null,
    gagnant = case when b is null then null else 1 - tab_tour(tirs) end
  where not fini and limite < now() and (a = qui or b = qui or invite = qui)
$$;

-- comme à l'étape 13, plus « pour » : le profil du joueur à qui le défi est réservé (tant qu'il ne l'a pas accepté)
create or replace function public.tab_vue(x public.duels, qui uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare moi int := case when qui = x.a then 0 when qui = x.b then 1 end; tirs jsonb := x.tirs; n int := jsonb_array_length(x.tirs);
  vu_ami timestamptz := case moi when 0 then x.vu_b when 1 then x.vu_a end;
begin
  if n > 0 and not x.fini and (tirs->-1->'d' is null or tirs->-1->'d' = 'null'::jsonb) and moi is distinct from (n - 1) % 2 then
    tirs := jsonb_set(tirs, array[(n - 1)::text], '{"s": null, "d": null, "p": null}');
  end if;
  return jsonb_build_object('id', x.id, 'moi', moi, 'joueurs', jsonb_build_array(x.profil_a, x.profil_b), 'tirs', tirs,
    'tour', case when x.fini then null else tab_tour(x.tirs) end, 'limite', x.limite, 'fini', x.fini,
    'gagnant', x.gagnant, 'forfait', x.forfait, 'maj', x.maj, 'ami_la', coalesce(vu_ami > now() - interval '15 seconds', false),
    'zones', x.zones, 'egal', x.egal, 'bloc', x.bloc,
    'pour', case when x.invite is not null and x.b is null then coalesce((select profil from joueurs where id = x.invite), '{"nom": "Joueur"}') end,
    'pour_moi', x.invite is not null and x.invite = qui and x.b is null);
end $$;

-- réserver son défi à un membre d'un de ses cercles (juste après l'avoir lancé)
create or replace function public.tab_inviter(duel uuid, joueur uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels;
begin
  if qui is null then raise exception 'non connecté'; end if;
  if joueur = qui or not exists (select 1 from membres m join membres o on o.cercle = m.cercle
      where m.joueur = qui and o.joueur = tab_inviter.joueur) then raise exception 'pas dans tes cercles'; end if;
  update duels set invite = joueur, maj = now() where id = duel and a = qui and b is null and not fini returning * into x;
  if not found then raise exception 'défi introuvable'; end if;
  return tab_vue(x, qui);
end $$;

-- refuser un défi qui m'est réservé (il est annulé)
create or replace function public.tab_refuser(duel uuid) returns void
language sql security definer set search_path = public as $$
  update duels set fini = true, gagnant = null, maj = now() where id = duel and invite = auth.uid() and b is null and not fini
$$;

-- comme à l'étape 13 : un défi réservé ne se rejoint que par son destinataire
create or replace function public.tab_rejoindre(duel uuid, profil jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels;
begin
  if qui is null then raise exception 'non connecté'; end if;
  update duels set b = qui, profil_b = tab_profil(profil), limite = now() + interval '24 hours', maj = now()
    where id = duel and b is null and a <> qui and not fini and not bloc and limite > now() and (invite is null or invite = qui) returning * into x;
  if not found then select * into x from duels where id = duel; end if;
  if not found then return null; end if;
  return tab_vue(x, qui);
end $$;

create or replace function public.tab_bloc_jouer(duel uuid, profil jsonb, plan jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels; pl jsonb := tab_plan(plan); t jsonb;
begin
  if qui is null then raise exception 'non connecté'; end if;
  if pl is null then raise exception 'plan invalide'; end if;
  perform tab_echeances(qui);
  select * into x from duels where id = duel for update;
  if not found then raise exception 'duel introuvable'; end if;
  if not x.bloc or x.fini or x.b is not null or x.a = qui or x.limite < now() or (x.invite is not null and x.invite <> qui) then return tab_vue(x, qui); end if;
  x.b := qui; x.profil_b := tab_profil(profil); x.plan_b := pl;
  t := tab_finir_bloc(x);
  update duels set b = x.b, profil_b = x.profil_b, plan_b = pl, tirs = t, fini = true, gagnant = tab_bilan(t), maj = now()
    where id = duel returning * into x;
  return tab_vue(x, qui);
end $$;

-- comme à l'étape 1, plus les défis qui me sont réservés
create or replace function public.tab_mes_duels() returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid();
begin
  if qui is null then raise exception 'non connecté'; end if;
  perform tab_echeances(qui);
  return coalesce((select jsonb_agg(tab_vue(x, qui) order by x.maj desc)
    from (select * from duels where a = qui or b = qui or (invite = qui and (b is null or b = qui)) order by maj desc limit 30) x), '[]');
end $$;

revoke all on function public.tab_a_email(uuid), public.tab_code_cercle(), public.tab_nom_cercle(text), public.tab_blason(jsonb),
  public.tab_moi(jsonb), public.tab_sauver(jsonb), public.tab_restaurer(), public.tab_vue_cercle(public.cercles, uuid),
  public.tab_cercle_creer(text, jsonb), public.tab_cercle_apercu(text), public.tab_cercle_rejoindre(text), public.tab_mes_cercles(),
  public.tab_cercle(uuid), public.tab_cercle_modifier(uuid, text, jsonb, boolean), public.tab_cercle_retirer(uuid, uuid),
  public.tab_cercle_quitter(uuid), public.tab_cercle_supprimer(uuid), public.tab_echeances(uuid), public.tab_vue(public.duels, uuid),
  public.tab_inviter(uuid, uuid), public.tab_refuser(uuid), public.tab_rejoindre(uuid, jsonb), public.tab_bloc_jouer(uuid, jsonb, jsonb),
  public.tab_mes_duels() from public, anon, authenticated;
grant execute on function public.tab_moi(jsonb), public.tab_sauver(jsonb), public.tab_restaurer(),
  public.tab_cercle_creer(text, jsonb), public.tab_cercle_apercu(text), public.tab_cercle_rejoindre(text), public.tab_mes_cercles(),
  public.tab_cercle(uuid), public.tab_cercle_modifier(uuid, text, jsonb, boolean), public.tab_cercle_retirer(uuid, uuid),
  public.tab_cercle_quitter(uuid), public.tab_cercle_supprimer(uuid), public.tab_inviter(uuid, uuid), public.tab_refuser(uuid),
  public.tab_rejoindre(uuid, jsonb), public.tab_bloc_jouer(uuid, jsonb, jsonb), public.tab_mes_duels() to authenticated;
