-- Tirs au but : étape 15, annuler un match en cours (17 décembre, demande du porteur du projet).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 14. On peut la recoller sans risque.
-- Un défi que personne n'a encore accepté : celui qui l'a lancé peut l'annuler (pas de vainqueur, comme un défi expiré).
-- Un match déjà commencé avec un ami (chacun son tour) : on peut l'abandonner, l'ami gagne par forfait.
create or replace function public.tab_annuler(duel uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare qui uuid := auth.uid(); x duels;
begin
  if qui is null then raise exception 'non connecté'; end if;
  select * into x from duels where id = duel for update;
  if not found or (qui <> x.a and qui is distinct from x.b) then raise exception 'duel introuvable'; end if;
  if x.fini then return tab_vue(x, qui); end if;
  if x.b is null then
    update duels set fini = true, gagnant = null, forfait = false, maj = now() where id = duel returning * into x;
  else
    update duels set fini = true, forfait = true, gagnant = case when qui = x.a then 1 else 0 end, maj = now()
      where id = duel returning * into x;
  end if;
  return tab_vue(x, qui);
end $$;
revoke all on function public.tab_annuler(uuid) from public, anon;
grant execute on function public.tab_annuler(uuid) to authenticated;
