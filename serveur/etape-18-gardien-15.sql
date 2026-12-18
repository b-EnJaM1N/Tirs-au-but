-- Tirs au but : étape 18, le gardien ne change pas de niveau (18 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 17. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Décision du porteur du projet : pour l'instant, en mode Avancé, tous les gardiens ont 15 partout (détente à gauche et à
-- droite, présence, condition), quel que soit le gardien choisi au marché. Comme dans le jeu (carteDe).

create or replace function public.tab_resultat(x public.duels, n int, s int, d int) returns text
language plpgsql volatile set search_path = public as $$
declare pt jsonb := case when n % 2 = 0 then x.profil_a else x.profil_b end; pg jsonb := case when n % 2 = 0 then x.profil_b else x.profil_a end;
  nt int := 3; ng int := 3;
begin
  if x.zones = 5 then
    if not x.egal then nt := tab_niveau(pt, (n / 2) % 5); ng := tab_niveau(pg, 5); end if;
    return tab_issue(s, d, random(), random(), nt, ng);
  end if;
  if x.avance then return tab_issue3(s, d, random(), random(), tab_carte(pt, (n / 2) % 5), array[15, 15, 15, 15]); end if;
  return case when s <> d then 'b' else 'a' end;
end $$;

revoke all on function public.tab_resultat(public.duels, int, int, int) from public, anon, authenticated;
