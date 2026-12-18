-- Tirs au but : étape 17, 3 zones partout (18 décembre).
-- À coller dans l'éditeur SQL de Supabase APRÈS les étapes 1 à 16. On peut la recoller sans risque.
-- (Si on recolle un jour une étape plus ancienne, recoller ensuite les suivantes, dans l'ordre.)
-- Décision du porteur du projet : plus de lucarnes, 3 zones (0 gauche, 1 milieu, 2 droite). Les duels entre amis se jouent
-- en mode « Normal » : le gardien plonge du bon côté, arrêt ; sinon, but (pas d'étoiles, pas de tir raté). Le mode
-- « Cartes » (notes des joueurs) viendra pour les duels dans une prochaine étape.
-- Les duels déjà commencés à 5 zones finissent avec leurs règles.

alter table public.duels alter column zones set default 3;

-- le n-ième choix d'un plan (n à partir de 0) : les 5 premiers, puis la réserve (5 à 9), puis le hasard parmi z zones
create or replace function public.tab_choix(plan jsonb, cle text, n int, z int) returns int
language sql volatile as $$
  select case when n < 10 then least((plan->cle->>n)::int, z - 1) else floor(random() * z)::int end
$$;

-- comme à l'étape 13, avec le nombre de zones du duel (3 zones : mode Normal)
create or replace function public.tab_finir_bloc(x public.duels) returns jsonb
language plpgsql volatile set search_path = public as $$
declare tirs jsonb := x.tirs; n int; s int; d int; nt int := 3; ng int := 3; cote int; pt jsonb; pg jsonb;
begin
  loop
    exit when tab_bilan(tirs) is not null;
    n := jsonb_array_length(tirs);
    exit when n >= 400; -- garde-fou (au hasard, la séance finit bien avant)
    cote := case when n > 0 and (tirs->-1->'d' is null or tirs->-1->'d' = 'null'::jsonb) then (n - 1) % 2 else n % 2 end;
    pt := case when cote = 0 then x.plan_a else x.plan_b end; pg := case when cote = 0 then x.plan_b else x.plan_a end;
    if n > 0 and (tirs->-1->'d' is null or tirs->-1->'d' = 'null'::jsonb) then
      n := n - 1; s := (tirs->n->>'s')::int; tirs := tirs - n; -- tir en attente : on garde le tir, le plongeon vient du plan
    else s := tab_choix(pt, 't', n / 2, x.zones);
    end if;
    d := tab_choix(pg, 'g', n / 2, x.zones);
    if x.zones = 5 then
      if not x.egal then
        nt := tab_niveau(case when cote = 0 then x.profil_a else x.profil_b end, (n / 2) % 5);
        ng := tab_niveau(case when cote = 0 then x.profil_b else x.profil_a end, 5);
      end if;
      tirs := tirs || jsonb_build_array(jsonb_build_object('s', s, 'd', d, 'p', null, 'r', tab_issue(s, d, random(), random(), nt, ng)));
    else
      tirs := tirs || jsonb_build_array(jsonb_build_object('s', s, 'd', d, 'p', null, 'r', case when s <> d then 'b' else 'a' end));
    end if;
  end loop;
  return tirs;
end $$;

revoke all on function public.tab_choix(jsonb, text, int, int), public.tab_finir_bloc(public.duels) from public, anon, authenticated;
