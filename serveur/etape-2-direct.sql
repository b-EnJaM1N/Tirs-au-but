-- Tirs au but — étape 2 : jouer en direct (décision du 16 décembre : un seul menu, le duel passe tout seul en direct
-- quand les deux joueurs sont sur l'écran du duel). Peut être relancé sans danger, après l'étape 1.
-- Celui qui attend redemande le duel toutes les 1,5 s (tab_duel) : le serveur note qu'il est là (vu_a / vu_b),
-- et chacun sait si l'autre est présent (« ami_la » : vu il y a moins de 15 s).

alter table public.duels add column if not exists vu_a timestamptz;
alter table public.duels add column if not exists vu_b timestamptz;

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
    'gagnant', x.gagnant, 'forfait', x.forfait, 'maj', x.maj, 'ami_la', coalesce(vu_ami > now() - interval '15 seconds', false));
end $$;

-- Voir un duel ; un joueur du duel est noté présent.
create or replace function public.tab_duel(duel uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels;
begin
  if qui is null then raise exception 'non connecté'; end if;
  perform tab_echeances(qui);
  update duels set vu_a = case when a = qui then now() else vu_a end, vu_b = case when b = qui then now() else vu_b end
    where id = duel and (a = qui or b = qui) returning * into x;
  if not found then select * into x from duels where id = duel; end if;
  if not found then return null; end if;
  return tab_vue(x, qui);
end $$;

revoke all on function public.tab_vue(public.duels, uuid), public.tab_duel(uuid) from public, anon, authenticated;
grant execute on function public.tab_duel(uuid) to authenticated;
