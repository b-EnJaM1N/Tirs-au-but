# Consignes pour Claude (jeu « Tirs au but », nom provisoire)

## Le porteur du projet
- Il est français, non-développeur, sur un téléphone Android. Explique simplement, en français, une étape à la fois.
- **Demande-lui avant tout choix qui coûte de l'argent ou qui est difficile à changer ensuite.**
- **Aucun mot de passe ni clé secrète dans le code : le dépôt est public.** Pas de détails sur ses démarches commerciales ou
  administratives dans les fichiers. (La clé « publishable » de Supabase est publique par nature.)
- Quand il faut coller du SQL dans Supabase depuis son téléphone, donne un lien `raw.githubusercontent.com` vers le fichier,
  et redonne **à chaque fois** le lien de l'éditeur SQL du projet du jeu :
  https://supabase.com/dashboard/project/oihfdivzcayhabwyfzvf/sql/new (ce n'est pas le projet de HandSlam).

## Façon de travailler
- On travaille sur la branche indiquée par la session, on pousse : la version à tester est en ligne sur
  https://b-enjam1n.github.io/tirs-au-but/preview/ ; il valide lui-même la fusion dans `main` → version officielle
  https://b-enjam1n.github.io/tirs-au-but/. Ne jamais fusionner sans qu'il le demande.
- **Toujours attendre son feu vert avant de publier un texte** (il se propose d'abord dans la conversation).
- Le jeu : un seul fichier HTML sans compilation (`jeu/index.html`, Three.js par jsdelivr) + le joueur 3D (`jeu/joueur.json`,
  MakeHuman CC0, animations Quaternius CC0 et CMU). Serveur : Supabase à part (`serveur/`, étapes SQL numérotées, testées
  par le robot de mise en ligne sur un PostgreSQL : `serveur/tests-etape-*.sql`).
- Univers original : pas d'équipes, de clubs ni de joueurs réels.
- **Toujours en français ET en anglais** (décision du 17 décembre) : tout nouveau texte passe par `L('français', 'english')`
  ou par la table `TEXTES_EN` ; les textes à valider se proposent dans les deux langues ; on vérifie les deux avant de pousser.
- HandSlam (dépôt b-EnJaM1N/PCF) est un autre jeu : on n'y touche pas depuis ce dépôt.

## Où en est le projet
Voir `docs/tirs-au-but.md` (décisions, étapes faites, idées). Le mettre à jour **le jour même** à chaque décision
importante : la session suivante ne sait que ce qui est écrit.
