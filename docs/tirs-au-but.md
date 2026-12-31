# Tirs au but (nom provisoire) – jeu à part

Jeu à part, inspiré de HandSlam, lancé le 14 décembre à la demande du porteur du projet. Comme Chifoumania – Riposte
(voir [`invaders.md`](invaders.md)) : **un projet séparé, suivi dans une session Claude à part. Les sessions HandSlam n'y
touchent pas, et ce projet ne touche pas à HandSlam** (ni à `app/`, ni à la base, ni à la mise en ligne). La feuille de route
de HandSlam n'y renvoie que par un lien.

- Prototype (un seul fichier) : [`prototypes/tirs-au-but.html`](prototypes/tirs-au-but.html).
- Page privée Claude pour l'essayer sur le téléphone : https://claude.ai/artifact/6MLZsK6XQhYDsnTjbAqX47 (visible seulement
  par le porteur du projet ; il peut la partager depuis son menu « Partager »). À republier à chaque changement du prototype.
  On l'essaie là, pas sur https://handslam.fr/preview/.

## Cercles d'amis et tournois (17 décembre, plan validé, rien de codé)
- Demande : des cercles (clubs d'amis) sur le principe de HandSlam, avec la possibilité de créer des tournois.
- Ce qui manque aujourd'hui : un compte qu'on garde en changeant de téléphone (identifiant anonyme seulement), une liste de
  membres à défier sans lien, et les notifications (une appli Play Store en WebView n'en aura pas : pastilles dans le jeu).
- Plan proposé : A) le cercle (nom, blason, responsable, invitation par lien, membres avec leur maillot, défier un membre
  en un geste, classement interne) + sauvegarde du compte par e-mail ; B) le fil du cercle (résultats, Une publiée,
  réactions) ; C) les tournois de cercle (coupe à élimination directe et championnat, date limite par tour, plan
  « en un bloc » préparé à l'inscription qui joue si le match n'est pas fini à temps ; trophée et marque du tenant du
  titre). Le championnat de cercle servirait de base à la ligue de la semaine.
- **Choix du porteur du projet (17 décembre)** : nom **« Cercle / Circle »** ; **sauvegarde du compte par e-mail obligatoire**
  pour créer ou rejoindre un cercle ; ordre **A, puis B, puis C** (son test entre chaque) ; **brassard de capitaine** pour le
  tenant du titre (validé).
- **Étape A codée le 17 décembre (version de test)** : serveur [`serveur/etape-14-cercles.sql`](../serveur/etape-14-cercles.sql)
  (tables `joueurs` (profil public), `sauvegardes`, `cercles`, `membres` ; colonne `invite` des duels ; fonctions
  `tab_moi`, `tab_sauver`, `tab_restaurer`, `tab_cercle_creer`, `tab_cercle_apercu`, `tab_cercle_rejoindre`,
  `tab_mes_cercles`, `tab_cercle`, `tab_cercle_modifier`, `tab_cercle_retirer`, `tab_cercle_quitter`,
  `tab_cercle_supprimer`, `tab_inviter`, `tab_refuser`), tests `tests-etape-14.sql`. Dans le jeu :
  - **Compte** (Vestiaire › Options › Mon compte, ou en créant/rejoignant un cercle) : e-mail puis code à 6 chiffres, sans
    mot de passe. Le compte invité du téléphone devient un compte sauvegardé (il garde ses duels). « J'ai déjà un compte »
    le retrouve sur un autre téléphone et propose de reprendre la sauvegarde (équipe, stats, carrière : envoyée au serveur
    au plus toutes les 2 minutes, et quand on quitte le jeu).
  - **Onglet Amis › Mes cercles** : créer un cercle (nom, emblème parmi 16, couleur du fond et du bord), page du cercle
    (blason, « Inviter des amis » = lien `?cercle=…`, classement par victoires entre membres, puis % ; responsable 👑 :
    modifier, changer le lien, retirer un membre, supprimer ; tout le monde : quitter). Le responsable qui part est
    remplacé par le plus ancien membre ; le dernier qui part supprime le cercle. 100 membres, 20 cercles par joueur.
  - **Défier un membre** : toucher un membre › Défier (tir par tir ou en un bloc) ; le défi lui est réservé et apparaît
    dans ses matchs (« Défi pour toi »), avec ✕ pour le refuser. Plus besoin d'envoyer un lien.
  - Vérifié le 17 décembre dans un navigateur, en français et en anglais, avec un faux Supabase branché sur la vraie base
    locale : compte (mauvais code, adresse déjà prise → connexion), création, invitation, défi réservé joué en un bloc,
    classement 1 V – 0 D, 3e téléphone qui retrouve le compte et la sauvegarde. Anciens tests (duel en ligne, direct,
    en un bloc, stats) sans erreur.
  - **Étape 14 collée dans Supabase le 17 décembre.** Envoi des e-mails (choix du porteur du projet, 17 décembre) : son
    compte Brevo de HandSlam, expéditeur `noreply@handslam.fr`, nom « Tirs au but » (provisoire, à changer quand le jeu aura
    son nom et son domaine ; limite de 300 e-mails par jour partagée avec HandSlam). Texte validé, modèles « Change Email
    Address » et « Magic Link » : sujet `Ton code / Your code : {{ .Token }}` ; corps « Tirs au but · Penalty Shootout /
    Ton code : {{ .Token }} — tape-le dans le jeu. Si tu n'as rien demandé, ignore ce message. / Your code: … ».
    **Réglé le 17 décembre** : clé SMTP Brevo « Supabase Tirs au but » (gardée seulement dans Supabase), Authentication →
    Emails → SMTP Settings (noreply@handslam.fr, « Tirs au but », smtp-relay.brevo.com, 587), modèles « Change Email
    Address » et « Magic Link » enregistrés. Premier essai : « Error sending email change email » (clé SMTP mal recopiée) ;
    réglé avec une nouvelle clé (« Supabase Tirs au but 2 », copiée avec le bouton Copier). **Le code arrive bien par
    e-mail (17 décembre).** À retenir : Brevo ne montre une clé qu'une fois ; ne jamais supprimer les anciennes clés (l'une
    sert à HandSlam). L'expéditeur noreply@handslam.fr est vérifié dans le compte Brevo utilisé.
- **Accueil (17 décembre, demande du porteur du projet)** : « Défier un ami » passe au-dessus de « Carrière ».
- **Idée ajoutée le 17 décembre : matchs par équipes de vrais joueurs.** On compose son équipe et chacun dirige 1 joueur ;
  équipes de **3** (3 tirs chacun puis mort subite) ou de **5**. Formule validée le 17 décembre (conseils de Claude) : chacun tire une fois et plonge une fois (au tir n° k, le joueur k
  d'une équipe tire, le joueur k de l'autre plonge, puis l'inverse) ; « en un bloc » (chacun prépare ses tirs, plongeons et
  réserves ; match joué quand tout le monde a fini ; date limite 24 h, l'ordi remplace un retardataire ; le direct plus tard) ;
  un capitaine compose l'équipe parmi les membres de son cercle et fixe l'ordre ; « à armes égales » (tous à 3★). Matchs
  entre deux équipes d'un cercle ou entre deux cercles. **Ordre : A (cercle), puis les équipes, puis B (fil), puis C (tournois).**


## Objectif Play Store (17 décembre, souhait du porteur du projet)
- Après le tour d'horizon des applis de tirs au but existantes (beaucoup d'applis d'adresse en temps réel, pleines de pub ;
  aucune avec duels à son rythme + championnat entre vrais joueurs + journal), il veut **construire l'appli pour le Play Store**.
- Chemin proposé, repris de HandSlam : appli Android **WebView** (pas TWA : en TWA Google ne comptait pas le temps de jeu des
  testeurs) dans un dossier `android/` de ce dépôt, fabriquée par GitHub Actions ; même compte développeur que HandSlam
  (déjà ouvert, pas de nouveau paiement) ; nouvelle clé de signature gardée par lui, hors de GitHub ; test fermé obligatoire
  (12 testeurs pendant 14 jours) ; page de confidentialité et de suppression des données ; fiche en français et en anglais.
- **À décider d'abord** (difficile à changer) : le **nom définitif**, puis l'**identifiant** de l'appli (définitif), et le
  **moment** (avant ou après la sortie de HandSlam, qui est en examen chez Google). Rien n'est commencé.
- **Décision du 17 décembre** : on prend le temps. **HandSlam d'abord** (réussir son lancement), pas de date pour celle-ci.
  Mais **le but reste de sortir l'appli** : garder en tête le Play Store dans chaque choix. Le nom sera **plutôt
  international** (qui marche en français et en anglais), à choisir plus tard. Rien de commencé côté Android.

## Idée : ligue entre vrais joueurs (réflexion du 17 décembre, rien de décidé)
- Demande : une carrière entre joueurs réels, une saison en 1 semaine, 1 match par jour, montée et descente.
- Piste proposée : divisions de 8 joueurs (7 journées = 7 jours), places vides comblées par les clubs de l'ordi de la
  carrière, journée de 24 h, forfait si on ne joue pas, nouveaux joueurs en bas. Demande le serveur (Supabase, avec une
  tâche qui clôt chaque journée). Question ouverte : la forme du match (tir par tir comme les duels, trop lent pour 1 par
  jour ; « en un bloc » : on prépare ses tirs et ses plongeons, le match se joue d'un coup ; ou en direct).
- **Choix du porteur du projet (17 décembre) : « les 3 »** : le match de ligue se joue en direct si les deux joueurs sont
  là, sinon avec les tirs et plongeons préparés « en un bloc ». Plan en 3 étapes validé le 17 décembre : 1) le match
  « en un bloc » (d'abord entre amis) ; 2) la ligue de la semaine (journée close à **minuit, heure de Paris**) ; 3) le direct.
  Plan « en un bloc » : 5 tirs et 5 plongeons, plus **5 de réserve** pour la mort subite, qui repartent en boucle au-delà.
- **Idée ajoutée le 17 décembre : tir par tir jusqu'à 20 h, puis le bloc.** Dans la journée, le match de ligue se joue
  tir par tir (ou en direct) ; à 20 h, ce qui reste se joue avec les plans préparés. Le serveur doit donc pouvoir finir un
  match déjà commencé avec les plans.
- Précision du 17 décembre : **dès le début de la journée, au choix tir par tir, en un bloc ou en direct ; à partir de
  l'heure limite, **20 h** (heure de Paris, choisie le 17 décembre), seulement en un bloc ou en direct.**
- **Étape 1 faite le 17 décembre : le duel « en un bloc » entre amis.** « Défier un ami » demande la forme (tir par tir,
  ou en un bloc) quand le serveur répond ; écran « Prépare ton match » (mini-cage par tir : 5 tirs, 5 plongeons, 5 + 5
  de réserve ; « Compléter au hasard ») ; lien envoyé à l'ami, qui prépare son plan ; le serveur joue tout le match et
  chacun le regarde (tableau rempli au fil des tirs), puis fiche et Une. Liste des matchs : « En un bloc · Le match est
  joué : viens le voir ! ». Changement : **au-delà de la réserve, le hasard choisit** (des réserves en boucle pouvaient
  se répéter à l'infini). Serveur : [`serveur/etape-13-en-un-bloc.sql`](../serveur/etape-13-en-un-bloc.sql)
  (`tab_bloc_creer`, `tab_bloc_jouer`, `tab_finir_bloc` qui sait aussi finir un match commencé), tests `tests-etape-13.sql`.
  Étape 13 collée dans Supabase le 17 décembre.

## Plan de la ligue de la semaine (proposé le 17 décembre, à valider ; code plus tard, il veut d'abord tout tester)
1. **Inscription** : carte « 🏅 Ligue » à l'accueil ; on entre le lundi suivant, dans la division la plus basse (en
   attendant : matchs amicaux, carrière). Son équipe, son maillot et sa compo (18 étoiles) comme d'habitude.
2. **Divisions de 8**, numérotées depuis la Division 1 ; on en ouvre une nouvelle en bas quand il y a assez de joueurs.
   Places vides : les clubs de l'ordi de la carrière (ils jouent tout seuls, avec leurs habitudes).
3. **La semaine** : 7 journées, du lundi au dimanche, un match par jour contre chaque autre équipe. Journée : de minuit à
   minuit, heure de Paris.
4. **Le match du jour** : en ouvrant son match, on prépare d'abord son plan « en un bloc » (le plan de secours), puis on
   peut jouer tir par tir ou en direct jusqu'à 20 h. À 20 h : plus de tir par tir ; tout match dont les deux plans sont
   prêts se termine avec les plans. Après 20 h, un plan manquant peut encore être donné (le match se joue aussitôt) ou le
   match joué en direct, jusqu'à minuit. Contre un club de l'ordi : on joue quand on veut, tout de suite.
5. **À minuit, sans plan** : défaite par forfait (score proposé 0–3) ; si aucun des deux n'a de plan, défaite pour les deux.
6. **Classement** : 3 points la victoire, puis la différence de buts, puis les buts marqués.
7. **Dimanche à minuit** : les 2 premiers montent, les 2 derniers descendent ; le 1er de chaque division gagne un trophée
   (« Champion de la semaine », et « Champion de la Ligue » en Division 1). Une spéciale.
8. **Inactif** : une semaine entière sans jouer (7 forfaits) → sorti de la ligue ; on peut se réinscrire.
9. **Prévenir les joueurs** : d'abord une pastille « Match du jour à jouer » dans le jeu ; des notifications sur le
   téléphone plus tard (plus de travail).
10. **Serveur** : nouvelles tables (semaines, divisions, matchs de ligue reliés aux duels), une tâche automatique chaque
   heure (Supabase gratuit : pg_cron) qui fait 20 h, minuit et le changement de semaine (heure de Paris, été comme
   hiver). Pas de coût prévu.
11. **En plusieurs fois** : 2a ligue en un bloc + clubs de l'ordi ; 2b tir par tir jusqu'à 20 h ; 3 le direct. Tests avec
   une fausse horloge pour simuler une semaine entière.
**Réponses du porteur du projet (17 décembre)** : forfait **0–3** ; on peut **entrer en cours de semaine en remplaçant un
club de l'ordi, mais en partant de 0 point** ; trophées « Champion de la semaine » et « Champion de la Ligue » validés.
**Beaucoup de joueurs (question du 17 décembre, 1 000 joueurs = 125 divisions)** : proposé une pyramide à niveaux,
comme les vrais championnats : niveau 1 = 1 division, niveau 2 = 2, niveau 3 = 4… chaque niveau a deux fois plus de
divisions (7 niveaux = 127 divisions = 1 016 places). Le 1er de chaque division monte, les 2 derniers descendent (cela
s'équilibre). Du bas vers le haut : 6 semaines au mieux. **Pyramide validée le 17 décembre.** Plan de la ligue complet ;
le code attend son signal (il teste d'abord la carrière et le bloc).
**Championnat Élite d'un mois (idée et validation du 17 décembre)**, plus prestigieux : 14 équipes, matchs aller-retour, puis
playoffs. **Validé** : saison Élite de 4 semaines = 28 jours : 26 journées (aller-retour), jour 27
demi-finales (1er–4e, 2e–3e), jour 28 finale → « Champion de la Ligue ». Les 3 derniers descendent au niveau 2. En dessous,
la pyramide de la semaine continue (divisions de 8) ; le niveau 2 (2 divisions) ne monte pas chaque semaine : ses
équipes cumulent les points gagnés au niveau 2 pendant le mois (« course à l'Élite »), et les 3 meilleures montent en
Élite à la fin du mois. Chaque semaine, les 2 derniers de chaque division du niveau 2 descendent et le 1er de chaque
division du niveau 3 monte (4 contre 4 : ça s'équilibre). Autre piste écartée pour l'instant : toutes les divisions au
mois (montée trop lente : 6 mois du bas vers le haut).

## Règle de travail : toujours en français ET en anglais (décision du 17 décembre)
- **Chaque changement du jeu se fait dans les deux langues, en même temps.** Tout nouveau texte visible passe par
  `L('français', 'english')` (textes écrits par le script) ou par la table `TEXTES_EN` (textes fixes de la page).
- **Les textes à valider** (titres et citations de la Une, répliques…) se proposent au porteur du projet **dans les deux
  langues**, avant de les mettre dans le jeu.
- Avant de pousser, on vérifie l'écran changé en français et en anglais.

## Mode carrière (réflexion du 17 décembre, rien de codé)
- Proposé : 1) l'échelle (divisions, boss, playoffs) ; 2) la saison complète (championnat de 8, playoffs, montée et
  descente, gestion du club) ; 3) le mélange (saison courte par division, en deux phases : d'abord divisions,
  championnat, playoffs ; puis progression des joueurs et recrutement). Idées propres aux tirs au but : adversaires avec
  des habitudes, rapport d'avant-match, ordi qui retient tes zones, Une qui suit la carrière, vitrine de trophées. Tout
  sur le téléphone, sans changement dans Supabase.
- **Choix du porteur du projet : le mélange, en version longue** (saisons qui s'enchaînent).
- Il a évoqué des joueurs réels aux noms déformés, puis y a renoncé : **joueurs et équipes inventés** (univers original,
  décision du 14 décembre maintenue), avec des personnalités. Carrière avec **montée et descente**. Feu vert pour
  préparer la phase 1 (17 décembre) : plan détaillé proposé, à valider avant de coder.
- Plan de la phase 1 proposé le 17 décembre. Précision du porteur du projet : **8 équipes par division, la sienne
  comprise** (au départ : 7 adversaires en 4e division, 8 dans chacune des autres ; 31 équipes de l'ordi en tout).
  Saison de 7 matchs. Les équipes de l'ordi montent et descendent aussi (résultats simulés), chaque division garde 8 équipes.
  Noms d'équipes, personnalités et titres des Unes spéciales proposés en français et en anglais : **validés le 17
  décembre** (Hérissons de Haie-Basse retirés de la 4e division). Il aimerait des noms « à la club de foot » (FC…,
  Olympique de…, Spartak, Étoile rouge de…, Torpedo, Atlético, Union) : proposition faite (nom de club + surnom
  validé) : **il choisit les noms de club** (17 décembre). Les sauvegardes gardent un numéro d'équipe, pas son nom :
  renommer reste facile (tableau `CLUBS` du jeu).
- **Phase 1 codée le 17 décembre** (`CLUBS`, `carriere()`, `penchant()`, `finirSaison()` dans `jeu/index.html`) :
  carte « 🏆 Carrière » à l'accueil ; écran avec le prochain match et le rapport sur l'adversaire, le classement (vert :
  monte ; or : playoffs ; rouge : descend), les playoffs, mes matchs, les trophées et l'historique ; « Recommencer une
  carrière ». Étoiles des adversaires selon leur division actuelle : 12 (4e), 15, 18, 21 (1re) pour les 6 alignés ;
  habitudes plus ou moins marquées (poids 0,8 en 4e, 0,55, 0,45, 0,35 en 1re) ; en 1re division, tous retiennent tes zones.
  Fin de saison : Une spéciale (titres validés) et message sur la fiche de fin ; « Suite de la carrière » remplace
  « Revanche ». Trophées aussi dans le Vestiaire. Rien dans Supabase (sauvegarde `tab-carriere` sur le téléphone).
  Un match abandonné ne compte pas (on peut le rejouer). Phase 2 à venir : progression des joueurs, recrutement.

## Décisions du porteur du projet (14 décembre)
- **Une séance de tirs au but en duel.** 3 zones, **gauche, milieu, droite**, pour le tireur comme pour le gardien : même
  zone = arrêt, zone différente = but.
- **On tire puis on garde, à tour de rôle.**
- **5 tirs chacun, puis mort subite** (un tir chacun jusqu'à ce que l'un marque et pas l'autre). La séance s'arrête dès qu'un
  joueur ne peut plus être rattrapé (par exemple 3-0 après trois tirs chacun), comme dans le vrai règlement.
- **Des maillots à personnaliser** (à la place des gants de HandSlam).
- **Un univers original** : pas d'équipes, de clubs ni de joueurs réels (pas de noms, logos, couleurs « officielles »).
- **Duels entre amis à tour de rôle, sans être connectés en même temps.**

## Ce que fait le prototype (14 décembre)
- **Accueil** : « Jouer contre l'ordi », « Défier un ami », « J'ai reçu un code », « Mon maillot », la liste « Mes duels
  entre amis » (à toi de jouer / en attente de… / terminé), et le son (coupable).
- **Mon maillot** : nom au dos (12 lettres), numéro (1 à 99), 8 motifs (uni, rayures, cerceaux, moitié-moitié, écharpe,
  damier, manches, chevron), couleur principale, seconde couleur, couleur du nom et du numéro (13 couleurs). Aperçu devant et
  dos. On le crée au premier match ; il est gardé sur le téléphone et suit le joueur dans tous ses duels (le gardien porte
  le même maillot, avec des gants de la seconde couleur).
- **Le match** : vue de derrière le tireur (on voit son nom et son numéro dans le dos), le gardien adverse dans la cage. On
  touche la cage là où on tire, ou là où on plonge. Élan, frappe, plongeon, « BUT ! » ou « ARRÊT ! », filet qui tremble,
  clameur ou « oh » du public, vibration. Tableau en haut : nom, score, une pastille par tir (verte = but, rouge = raté).
  Bandeau « MORT SUBITE » après 5 tirs chacun à égalité.
- **Contre l'ordi** : un adversaire tiré au sort parmi 6 personnages inventés (Moustik, Granite, Pivoine, Le Phare, Cactus,
  Mandarine), chacun avec son maillot. L'ordi joue au hasard une fois sur deux, sinon il vise ou plonge du côté que le joueur
  a le plus choisi dans ses derniers tirs.
- **Duel entre amis (chacun son tour)** : chaque tour tient en un message.
  1. Alice lance le duel et choisit son premier tir ; le jeu lui donne un message à copier (avec un code « TAB1.… ») qu'elle
     envoie par SMS ou WhatsApp.
  2. Bob ouvre le jeu, touche « J'ai reçu un code », colle le message. Il crée son maillot s'il n'en a pas, plonge sur le tir
     d'Alice (il voit tout de suite si c'est but), puis choisit son propre tir, et renvoie le message.
  3. Alice colle le message : elle revoit son tir (Bob a plongé), plonge sur celui de Bob, tire, renvoie… et ainsi de suite.
  4. À la fin, celui qui a fait le dernier plongeon envoie le résultat : l'autre revoit son dernier tir et l'écran de fin.
  Le code contient tout le duel (les deux maillots et tous les tirs) ; le tir pas encore joué y est brouillé pour qu'on ne le
  lise pas d'un coup d'œil. **Ce n'est pas un vrai secret** : quelqu'un de très motivé pourrait le décoder. Pour une vraie
  appli, il faudra un serveur (voir plus bas).
- Pourquoi un code à copier plutôt qu'un lien : la page privée Claude ne laisse pas passer un lien avec le duel dedans, ni
  le bouton « Partager » du téléphone. Dans une vraie appli, ce serait un lien qui ouvre directement le duel.

## Nouveau cadrage (14 décembre, d'après une image envoyée par le porteur du projet)
- Image de modèle : une capture d'un jeu de football connu (vue de derrière le tireur). **Elle sert seulement d'inspiration
  pour l'ambiance et le cadrage, on ne la recopie pas** (ni joueur, ni club, ni maillot réels).
- **Gros plan sur le tireur** : il est grand, en bas à gauche, de dos ; on lit bien son nom et son numéro. Le ballon est sur le
  point de penalty, à sa droite.
- **La cage au fond prend presque toute la largeur**, avec un filet à mailles carrées bien visible ; derrière, un **mur blanc**
  avec des photographes sur trépieds, et les tribunes au-dessus. Pelouse plus réaliste (grain, terre usée au point de
  penalty et devant la cage).
- **Les trois cases (gauche, milieu, droite) se voient en entier** : trois cadres blancs sur toute la cage, au-dessus du
  gardien (on le voit à travers), avec leur nom en haut ; la case touchée s'allume en jaune.
  15 décembre : il signale des cases décalées sur la cage (débord à gauche, vide à droite). Deux causes, corrigées : les
  cases étaient calées sur l'ancienne position de la caméra (elle bouge pendant le tir), et le petit zoom de la scène
  dessinée, jouée pendant le chargement de la 3D, restait appliqué aux cases.
- **5 cases ? (15 décembre)** : essayé (4 coins + milieu, environ 80 % de buts comme en vrai), puis **on reste à 3 cases**,
  décision du porteur du projet : avec 5 cases, chaque choix pèse moins et les habitudes de l'adversaire se lisent moins
  bien. **Idée pour plus tard** : un mode de jeu à part avec 5 cases et des règles plus variées (par exemple, gardien du bon
  côté mais à la mauvaise hauteur = petite chance d'arrêt « du bout des doigts » ; coins du haut un peu risqués).
- **Le ballon part là où on touche (15 décembre, demande du porteur du projet)** : quand on tire, l'endroit exact touché
  dans la case (haut, bas, près du poteau…) donne la trajectoire du ballon. La règle ne change pas : seule la case compte
  (le gardien arrête s'il part du bon côté). Entre amis, ce point voyage dans le code du duel (deux nombres de 0 à 100 en
  plus pour chaque tir ; les anciens codes restent lisibles). Si le temps est écoulé, le point est pris au hasard dans la case.
- **Célébrations et dépit (15 décembre, demande du porteur du projet ; « sans être exagéré »)** : après chaque tir, le
  tireur se retourne vers la caméra et fait un geste tiré au hasard. But : poing serré, index vers le ciel ou poings
  rageurs. Raté : mains sur la tête, mains sur le visage, ou bras ballants tête basse (il ne se retourne qu'à moitié). Le
  gardien qui arrête lève le poing au ciel (couché au sol s'il a plongé). Tir de la victoire : les deux bras levés et des
  petits sauts. Gestes dessinés dans le code (`CELEBRATIONS`, `DEPITS`, `VICTOIRE`) ; environ une demi-seconde de plus par
  tir. Les sauts sont coupés si le téléphone demande moins d'animations.
- **5 tireurs par équipe et visages variés (15 décembre, décision du porteur du projet)** : le joueur tire en premier, puis
  quatre coéquipiers au même maillot (autre visage, autre numéro, pas de nom dans le dos), puis on recommence en mort
  subite ; le gardien est un sixième joueur (n° 1). Tout se déduit de l'identifiant du joueur (`equipier`, `acteurs`) :
  rien de plus dans les codes de duel. Visages : 12 variantes MakeHuman dans `joueur.json` (traits africains, asiatiques,
  européens, tête carrée ou ovale, menton, nez large ou busqué, lèvres, mâchoire, âge, sourcils), mélangées différemment
  pour chaque joueur (`apparence(j).visage`) ; peau foncée → cheveux foncés le plus souvent.
- **Coiffures (15 décembre, demande du porteur du projet)** : six coiffures MakeHuman, licence CC0 (trouvées dans une copie
  publique des fichiers de MakeHuman sur GitHub) : trois courtes (`cheveux`, `cheveux_short03`, `cheveux_short04`),
  cheveux longs (`cheveux_long01`), queue de cheval (`cheveux_ponytail01`) et une longue tresse (`cheveux_braid01`).
  Toutes sont dans `joueur.json` ; le jeu n'affiche que celle du joueur (`apparence(j).coiffure`, courtes le plus
  souvent, plus de tresses pour les peaux foncées), teintée dans sa couleur de cheveux. La coiffure « afro » de MakeHuman
  a été écartée (elle ressemblait à une coupe courte et alourdissait le fichier). Pour garder `joueur.json` léger
  (4,4 Mo au lieu de 6,4) : poids des os et rotations des animations en entiers, indices sur 16 bits, déformations du
  visage ignorées sur les cheveux en dessous de 1,5 mm.

**Retour du porteur du projet (même jour)** : il préfère **la cage d'avant** (stade de nuit, projecteurs, panneaux
lumineux, cage en relief avec filet en losanges) : elle est remise, sans le mur blanc ni les photographes. On garde le **gros
plan sur le tireur** et les **trois cases visibles en entier**. Le maillot des joueurs faisait « une robe » : il est
raccourci, on voit le short en dessous (dans l'atelier, le maillot seul garde sa taille).

**Encore un retour (même jour)** : **cage agrandie** (elle prend presque toute la largeur, le gardien est plus grand) et
**maillot encore raccourci** (il s'arrête à la taille, nom et numéro un peu plus petits dans le dos).

**Photo de modèle (même jour)** : le porteur du projet a envoyé une image d'un penalty (vue de derrière le tireur) en
disant « je voudrais que ça ressemble à ça ». Fait, en gardant la grande cage : **public jusqu'au mur** (plus de projecteurs
ni de panneaux lumineux), **deux stadiers en gilet** (orange, vert fluo), **mur blanc avec photographes** derrière le filet,
**filet à mailles carrées**, pelouse plus verte avec du grain ; **gardien accroupi**, bras écartés vers le bas, prêt à
plonger ; **tireur qui court** vers le ballon ; **ballon blanc à bandes rouges** (dessin original). On ne reprend ni le joueur,
ni le maillot, ni le club de la photo. Le jeu reste dessiné : un rendu « comme une vraie photo » demanderait des images 3D
faites par un graphiste ou un outil d'images, chaque maillot à recolorer (plus lourd et payant, à décider plus tard).

## Essai en 3D (14 décembre, choix du porteur du projet)
- Après la photo de modèle, le dessin à plat « ne convient pas ». Trois pistes proposées (3D, fond en image réaliste, dessin
  animé soigné) : **il choisit la 3D**.
- Essai sur une page à part, pour comparer : [`prototypes/tirs-au-but-3d.html`](prototypes/tirs-au-but-3d.html), page privée
  https://claude.ai/artifact/2fzD4PH9ygJASwEzopeh4S . La version dessinée ne bouge pas.
- Technique : **Three.js** (bibliothèque 3D gratuite, chargée depuis cdn.jsdelivr.net, version 0.170.0). Tout est fait dans
  le code, sans fichier 3D à acheter : pelouse avec bandes, grain et lignes, cage aux vraies mesures (7,32 m × 2,44 m) avec
  filet qui se gonfle, mur blanc et photographes, tribunes et environ 1 300 spectateurs qui sautent sur un but, deux
  stadiers, lumière et ombres. Joueurs en 3D articulés (style « figurine »), avec **le maillot personnalisé enroulé sur le
  buste** (nom et numéro dans le dos). Caméra derrière le tireur, cadrée comme la photo ; le tireur prend son élan et frappe,
  le gardien plonge vraiment, le ballon tourne, confettis aux couleurs du tireur.
- Si la 3D ne se charge pas (vieux téléphone), le jeu reprend tout seul la scène dessinée.
- L'accueil reste dessiné pour l'instant. À vérifier sur son téléphone : la fluidité.
- Figurines jugées « ridicules » (il veut un niveau « PES sur PlayStation 2 », pas plus) : **vrais personnages 3D gratuits**
  à la place, validés sur images et vidéos (14 décembre). Corps : « Universal Base Characters » (homme) et animations :
  « Universal Animation Library » (attente, course, sprint, accroupi, saut), toutes deux de **Quaternius, licence CC0**
  (domaine public : gratuit, sans mention obligatoire ; on le crédite quand même). Les animations, faites pour un autre
  squelette, sont transférées sur ce corps une fois pour toutes ; le tout tient dans `prototypes/joueur.json` (3,4 Mo ; format
  glTF en JSON, car la page d'essai n'accepte pas les fichiers `.glb`).
  - Un premier mannequin (pièces assemblées) a été écarté : « le buste fait de 3 morceaux ».
  - Tenue peinte par le jeu sur le corps (maillot, short, chaussettes, chaussures, cheveux), visage et peau de la texture du
    modèle teintés selon le joueur ; maillot un peu ample à la taille et reliefs adoucis, pour un dos homogène (demande).
  - Frappe et plongeon dessinés dans le code par-dessus l'animation : armer, pied d'appui posé à côté du ballon (demande),
    frappe, accompagnement ; le gardien plonge bras tendus vers le ballon, à la bonne hauteur, puis retombe.
  - Page d'essai mise à jour le 14 décembre au soir. Reste à voir sur son téléphone : fluidité et temps de chargement.
  - Premier essai sur son téléphone : « le gardien ne part pas là où on clique ». Cause : pendant le téléchargement du joueur,
    le match tournait déjà mais l'écran montrait une scène 3D figée. Désormais la scène dessinée reste affichée (avec
    « Chargement de la 3D… ») et la 3D prend le relais entre deux tirs, une fois prête.
- 15 décembre : encore jugés « caricaturaux » (visages et frappe). Il demande plus de réalisme et choisit de commencer
  par la **capture de mouvement** et **MakeHuman** :
  - **Corps, visage, yeux, sourcils et cheveux : MakeHuman** (logiciel libre, éléments en **licence CC0**), homme jeune un
    peu musclé, 1,84 m, peau claire teintée selon le joueur, cheveux courts dans sa couleur. Construit une fois pour toutes
    par un script (hors du dépôt) : pose en T, squelette ramené aux mêmes noms d'os qu'avant ; les orteils sont fondus en
    une forme de chaussure. Matériaux nommés `corps`, `yeux`, `sourcils`, `cheveux`.
  - **Frappe : vraie capture de mouvement** (base de l'université Carnegie Mellon, enregistrement 11_01 « soccer kick »,
    libre d'utilisation), de l'élan à l'accompagnement ; le jeu place le joueur pour que son pied arrive sur le ballon
    (`CAPTURE` dans le prototype). Le plongeon du gardien reste dessiné dans le code (validé ; pas de plongeon dans la base).
  - Les autres animations (attente, sprint, accroupi, saut) restent celles de Quaternius, transférées sur ce corps.
  - `joueur.json` : 2,8 Mo. **Validé le 15 décembre** (« c'est très bien, on peut garder cette animation ») ; page d'essai mise à jour.
  - 15 décembre, à sa demande : **plongeon du gardien refait** (toujours dessiné dans le code, la base de capture n'a
    pas de plongeon de gardien). En trois temps : pas d'appel côté ballon depuis la position accroupie, poussée sur cette
    jambe (l'autre genou monte), vol allongé bras tendus vers le ballon ; c'est le bassin qui suit une courbe en l'air
    (le corps ne pivote plus autour des pieds), puis réception sur le côté, ballon ramené contre soi (`posesPlongeon`).
    Pendant le vol du ballon, la caméra glisse un peu du côté du plongeon et monte, pour que le tireur ne cache plus le
    gardien. Validé par le porteur du projet ; page d'essai mise à jour le 15 décembre.

## Compte à rebours (14 décembre, décision du porteur du projet)
- Pour tirer comme pour plonger, on a **5 secondes** (contre l'ordi comme entre amis ; 3 au départ, passé à 5 le 14 décembre à sa demande) : une pastille « 5, 4, 3, 2, 1 » et une barre
  qui se vide en haut de la scène, un petit « tic » chaque seconde, en rouge avec une vibration à la dernière. Trop tard : la
  zone est tirée au hasard. La durée se règle en une ligne (`DELAI` dans le prototype) ; à ajuster d'après les essais.

## Image de départ (proposé le 14 décembre)
- Le porteur du projet peut envoyer une photo ou une image pour améliorer les graphismes : soit elle sert de modèle (style,
  couleurs, ambiance) et les dessins sont refaits à la main dans le jeu, soit elle est mise directement dans le jeu (seulement
  une image à lui ou libre de droits, sans stade, club, marque ni joueur réels reconnaissables).

## Graphismes revus (14 décembre, demande du porteur du projet)
- **Stade de nuit** : ciel étoilé, deux projecteurs avec halos et faisceaux, tribunes pleines (public qui saute après un but,
  flashs d'appareils photo), panneaux lumineux autour du terrain, pelouse tondue en bandes, en perspective.
- **Cage en relief** (poteaux arrondis, filets sur les côtés, au fond et au-dessus).
- **Joueurs plus détaillés** : ombres et plis sur le maillot, chaussettes et chaussures, gants de gardien, visage ; couleur de
  peau, de cheveux et coiffure propres à chaque joueur (toujours les mêmes pour lui). Le gardien bouge en attendant le tir.
- **Animations** : élan du tireur, ballon qui tourne et monte en courbe avec son ombre au sol, gardien qui se ramasse puis
  plonge, caméra qui avance vers la cage ; sur un but : flash, filet qui se gonfle, confettis aux couleurs du tireur, écran qui
  tremble ; sur un arrêt : étincelles et ballon repoussé.
- **Tableau des scores** façon panneau lumineux, avec le maillot de chacun. Ballon dessiné en logo à l'accueil, et le stade
  derrière les deux joueurs.
- Les mouvements sont coupés si le téléphone demande moins d'animations (réglage d'accessibilité).

## Vérifié le 14 décembre
- Une partie complète contre l'ordi, et un duel complet entre deux téléphones simulés (11 messages échangés, 4-5 à la fin,
  les deux joueurs voient le même résultat), sans erreur, dans un navigateur.
- Les règles de fin : 3-0 après trois tirs chacun (fini), 5-5 (mort subite), 6-5 après le 6e tir d'Alice (pas fini tant que
  Bob n'a pas tiré), 6-5 après les deux (fini), 0-4 après quatre tirs chacun (fini).

## À décider par le porteur du projet
- **Le nom** (difficile à changer ensuite ; vérifier marque à l'INPI, nom sur le Play Store, nom de domaine). « Tirs au
  but » est un nom de travail, trop générique pour une marque.
- **Football ou un autre sport ?** Le prototype est du football (cage, ballon rond). Un univers plus décalé est possible
  (des animaux, des objets…) tant qu'il reste original.
- **Faut-il un serveur ?** Pour un vrai jeu entre amis (lien direct, notification « à toi de jouer », tirs vraiment cachés,
  liste de ses amis) il en faut un. Réutiliser celui de HandSlam (Supabase) ou en faire un à part : à décider, et à ne pas
  faire depuis une session HandSlam.
  - **Son souhait (15 décembre)** : ne plus passer par un code. Une fois le duel accepté et commencé, chacun a **24 h pour
    jouer son tour**, et une **notification** prévient quand c'est son tour. Cela demande le serveur (comptes ou pseudos,
    duels enregistrés, délai de 24 h, notifications) : choix à valider avec lui avant de commencer.
  - **15 décembre : il choisit un serveur à part** (Supabase, séparé de HandSlam) et commence à créer l'organisation de son
    côté.
  - **15 décembre : projet Supabase du jeu créé** (organisation « Tirs au but », offre gratuite, Europe ; code du projet
    `oihfdivzcayhabwyfzvf`). Identifiant anonyme par téléphone (« Allow anonymous sign-ins »). Étape 1 du serveur :
    [`serveur/etape-1-duels.sql`](../serveur/etape-1-duels.sql) (table `duels`
    fermée, fonctions `tab_creer`, `tab_duel`, `tab_rejoindre`, `tab_jouer`, `tab_mes_duels` ; tir caché à celui qui doit
    plonger ; 24 h pour jouer sinon forfait ; défi non accepté en 24 h annulé), tests dans `tests-etape-1.sql`. Le jeu ne
    s'en sert pas encore. **La page d'essai Claude ne peut pas parler à un serveur** : il faut une vraie adresse.
  - **15 décembre : le jeu a son propre dépôt public** (b-EnJaM1N/Tirs-au-but, choix du porteur du projet), en ligne sur
    GitHub Pages : https://b-enjam1n.github.io/Tirs-au-but/ (officielle, branche `main`) et `/preview/` (autres branches).
    Le robot de mise en ligne teste d'abord le serveur (`serveur/tests-etape-1.sql`). Les fichiers du prototype restent
    aussi dans le dépôt de HandSlam (docs/prototypes) tant qu'il n'a pas décidé de les y retirer.
  - **15 décembre : duels en ligne branchés.** « Défier un ami » : on tire, puis on envoie un **lien** (`?duel=…`) ; l'ami
    l'ouvre, crée son maillot s'il n'en a pas, plonge et tire ; ensuite chacun retrouve le duel dans « Matchs en cours »
    (« Jouer » quand c'est son tour). Plongeon et tir partent en deux appels (`tab_jouer` avec `d` seul, puis `s`), pour
    voir le résultat avant de tirer. 24 h pour jouer, sinon forfait ; défi non accepté en 24 h : annulé. Sans serveur
    (page d'essai Claude, pas de réseau), le jeu revient aux codes à recopier. Testé avec deux téléphones simulés et la
    vraie base SQL en local. Reste : les **notifications** « à toi de jouer » (pour l'instant, il faut ouvrir le jeu).
  - **16 décembre : jouer en direct, choix du porteur du projet : un seul menu**, le duel passe tout seul en direct quand
    les deux sont sur l'écran du duel (sinon il continue en différé, 24 h par tour). Celui qui attend redemande le duel
    toutes les 1,5 s (6 s après 10 minutes) ; dès que l'autre a joué, la suite s'enchaîne. Le serveur note qui est là
    ([`serveur/etape-2-direct.sql`](../serveur/etape-2-direct.sql) : `vu_a`/`vu_b`, `ami_la` si vu il y a moins de 15 s) :
    « 🟢 Bob est là : vous jouez en direct », et « il est là » dans « Matchs en cours » (liste rafraîchie toutes les 10 s).
    Un tir déjà montré n'est pas rejoué (`vus` sur le téléphone). Les étapes SQL se collent **dans l'ordre** (recoller
    l'étape 1 après la 2 enlèverait la présence : recoller alors la 2).
- **Affiche de l'accueil (16 décembre, choix du porteur du projet : « le face-à-face du penalty » + « de nuit sous les
  projecteurs »)** : vue de loin à longue focale, derrière son joueur (dos, nom et numéro), ballon au point de penalty,
  gardien adverse accroupi sur sa ligne ; ciel de nuit, projecteurs (contre-jour sur le tireur), public dans l'ombre, flashs
  d'appareils photo, coins assombris. Une image fixe, dessinée avec le moteur du match, qui reprend ensuite son éclairage
  de jour. Retouches du jour (demandes du porteur du projet) : cadrage plus serré ; **plus d'image dessinée (2D) avant la
  3D** : la dernière affiche 3D est gardée sur le téléphone et s'affiche tout de suite (fond de nuit au tout premier
  lancement) ; l'image dessinée ne sert que si la 3D ne peut pas se charger.
- **Gardien en attente (16 décembre)** : l'animation « accroupi » le penchait trop ; genoux toujours fléchis, mais buste
  redressé et bras écartés vers l'avant, mains ouvertes (`redresser`, aussi sur l'affiche) ; la posture s'efface
  progressivement au début du plongeon.
- **Carrure (16 décembre, choix du porteur du projet : « encore plus épais »)** : le corps MakeHuman est reconstruit avec
  plus de muscle et de corpulence (réglages `muscle` 0,85 et `poids` -0,45 vers « maxweight » dans la construction ;
  avant : 0,35 et 0,2 vers « minweight »), mêmes proportions, même taille (1,84 m) : buste et cuisses environ 12 % plus
  épais. **Gardien agrandi de 12 %** (environ 2,06 m ; la cage est à l'échelle réelle, 7,32 m × 2,44 m).
- **Caméra du match reculée (16 décembre, demande du porteur du projet)** : champ de 30° au lieu de 26°, la cage entière
  avec de la marge de chaque côté ; les cases de visée suivent la cage.
- **Tireur moins imposant (16 décembre, choix du porteur du projet parmi 4 essais)** : 1,69 m au lieu de 1,84 m (-8 %) et
  plus fin (-14 % en largeur par rapport à sa taille) ; le gardien garde ses +12 %. La course d'élan est raccourcie d'autant
  pour que le pied arrive toujours sur le ballon (`TIREUR` et `ECHELLE_SOL` dans `jeu/index.html`). Vaut aussi pour l'affiche.

- **Équipe personnalisée (16 décembre, choix du porteur du projet)** : l'écran « Mon équipe » (onglets Maillot / Joueurs) donne
  un nom d'équipe (16 lettres, affiché sous le nom dans le tableau des scores) et règle les 6 joueurs : les 5 tireurs dans
  l'ordre des tirs, puis le gardien. Pour chacun : nom au dos (sans nom : juste le numéro), taille (tireurs 1,62 / 1,69 /
  1,76 m ; gardien 1,98 / 2,06 / 2,14 m), corpulence (mince / normal / costaud : vraies silhouettes MakeHuman ajoutées au
  fichier des joueurs, 4,4 → 4,96 Mo), coiffure (courts, mèche, très courts, longs, queue de cheval, tresses, rasé), couleur
  des cheveux (7), couleur de peau (5), célébration après un but (au hasard ou l'une des 3 actuelles ; pas pour le gardien).
  Le visage reste tiré de l'identifiant. Portrait 3D du joueur dans l'écran (dessin si la 3D n'est pas prête). Sans équipe
  réglée, tout reste comme avant (équipe tirée de l'identifiant). Format partout (téléphone, codes, serveur) :
  `e = { n, j: [[nom, taille, corpulence, coiffure, cheveux, peau, célébration] × 6] }`. Le serveur la vérifie dans
  [`serveur/etape-3-equipes.sql`](../serveur/etape-3-equipes.sql) (à coller après les étapes 1 et 2 ; recoller l'étape 1
  seule effacerait cette vérification, il faudrait alors recoller l'étape 3) ; tests : `serveur/tests-etape-3.sql`.
  Les célébrations nouvelles viendront plus tard si le porteur du projet le demande.

- **Présentation du tireur (16 décembre, demande du porteur du projet)** : quand un tireur se place face au gardien, un bandeau
  en bas à gauche montre son numéro (aux couleurs du maillot), son nom (ou « N° x » s'il n'en a pas) et le nom de l'équipe,
  pendant 2,6 s. Séance à rallonge : les 5 tireurs reviennent dans le même ordre (comme jusqu'ici), en attendant la réponse du
  porteur du projet sur des joueurs 6, 7, 8…

- **Séance à rallonge (16 décembre, décision du porteur du projet)** : on garde 5 tireurs, qui reviennent dans le même ordre.
- **Menu et statistiques (16 décembre, demande du porteur du projet)** : menu du haut comme celui de HandSlam, « 🎮 Jouer »
  (l'accueil, inchangé), « 👥 Amis » (défier un ami, code reçu, matchs en cours ; pastille rouge s'il y a un duel à jouer),
  « 👕 Vestiaire ». Le Vestiaire montre d'abord les stats générales (matchs, victoires, défaites, tirs marqués, tirs arrêtés,
  meilleure série et série en cours, victoires contre l'ordi et contre des amis, buts par match, où on tire et ce qu'on y
  marque), puis une ligne par joueur (5 tireurs : buts sur tirs ; gardien : arrêts sur tirs subis) ; toucher un joueur ouvre
  son réglage, « Maillot et équipe » ouvre le maillot. Les stats sont gardées sur le téléphone (`tab-stats`) ; chaque match
  fini compte une fois (contre l'ordi, par code, en ligne, y compris les duels en ligne finis pendant l'absence du joueur,
  vus dans la liste) ; un duel annulé ne compte pas ; les stats d'un joueur sont celles de sa place dans l'ordre des tirs.

- **Vestiaire en menus à dérouler (16 décembre, demande du porteur du projet)** : « 📊 Mes statistiques » (ouvert au départ),
  « 🧍 Mes joueurs », « 👕 Maillot et équipe » (maillot devant/dos et bouton de réglage) ; chaque menu reste ouvert ou fermé
  comme on l'a laissé (`tab-tiroirs`).
- **Jetons et objets à gagner (idée du porteur du projet, 16 décembre, comme HandSlam)** : proposition faite (barème, boutique
  d'apparence), en attente : le porteur du projet a d'abord choisi l'orientation du jeu (ci-dessous).
- **Orientation du jeu (16 décembre, choix du porteur du projet)** : un mélange « risque contre sûreté » plutôt que la stratégie
  pure ou un jeu de gestion complet. Étapes : 1) 5 zones avec risque (fait) ; 2) niveaux des joueurs et option « à armes égales »
  entre amis (fait) ; plus tard, si ça plaît : entraînement avec les jetons, mode carrière contre l'ordi (divisions), budget.
- **5 zones de tir (16 décembre, choix du porteur du projet)** : 2 lucarnes, le milieu, 2 tirs en bas (ras de terre ou
  mi-hauteur). Grille de visée : lucarne et bas de chaque côté, milieu sur toute la hauteur. Le gardien choisit aussi une des
  5 zones. Règles (fonction `issue` du jeu, `tab_issue` du serveur, vérifiées identiques) : lucarne ratée 1 fois sur 6
  (poteau ou au-dessus), arrêtée 55 % du temps si le gardien y plonge, 10 % s'il plonge en bas du même côté ; bas jamais
  raté, arrêté si le gardien y plonge, 30 % du temps s'il plonge dans la lucarne du même côté ; milieu arrêté si le gardien
  reste au milieu. Contre un gardien qui choisit au hasard : 74 % de buts en bas, 80 % au milieu, 73 % en lucarne. Annonces
  « POTEAU ! » et « AU-DESSUS ! ». Le résultat est gardé dans le tir (`r` : b, a, p, h) : tiré au sort par le serveur au
  plongeon (duels en ligne, [`serveur/etape-4-cinq-zones.sql`](../serveur/etape-4-cinq-zones.sql), tests
  `tests-etape-4.sql`), par un tirage fixé par le duel et le numéro du tir (duels par code, version 2 des codes), au hasard
  contre l'ordi. Les duels commencés avant gardent 3 zones (une lucarne y compte comme le côté). L'ordi plonge 24 % à gauche,
  au milieu et à droite en bas, 14 % dans chaque lucarne (ou vers la zone préférée du joueur une fois sur deux) ; il tire
  24/18/24 % en bas et au milieu, 17 % dans chaque lucarne. Stats : réussite par zone, tirs ratés (poteau, au-dessus) ;
  « tirs arrêtés » ne compte que les vrais arrêts.
- **Niveaux des joueurs (16 décembre, demande du porteur du projet)** : chaque joueur (5 tireurs et le gardien) a de 1 à 5
  étoiles, réglées dans « Mon équipe » (onglet Joueurs) avec **18 points à répartir** (tous à 3 au départ : pour en monter
  un, il faut en baisser un autre ; une équipe qui dépasse 18 repasse à 3 partout). Niveau gardé en 8e valeur de chaque
  joueur de l'équipe.
- **Trois règles simples (16 décembre, choix du porteur du projet, remplacent celles des 5 zones ci-dessus)** :
  1) lucarne ratée (poteau ou au-dessus) 1 fois sur 4 / 5 / 6 / 8 / 10 selon le niveau du tireur (1★ à 5★) ;
  2) lucarne devinée : arrêtée 35 / 45 / 55 / 65 / 75 % du temps selon le niveau du gardien ;
  3) bas ou milieu deviné : toujours arrêté. Tout le reste est but (plus de demi-arrêts « même côté, mauvaise hauteur »).
  Calcul dans `issue(s, d, r1, r2, nt, ng)` du jeu et `tab_issue` du serveur
  ([`serveur/etape-6-regles-simples.sql`](../serveur/etape-6-regles-simples.sql), tests `tests-etape-6.sql`), vérifiés
  identiques sur 48 125 cas. Pourquoi le gardien peut arrêter une lucarne devinée : sinon tirer toujours en lucarne serait
  une méthode gagnante (90 % de buts à 5★). Pourquoi pas 1 sur 3 à 1★ : la lucarne n'aurait plus aucun intérêt.
  **Pas de méthode gagnante** : le jeu est une devinette ; contre un ami, une manie se punit (que des lucarnes à 5★ : 65 %
  de buts contre un gardien qui s'adapte, contre 78 % en variant). L'ordi joue le « mélange optimal » (`melangeOptimal` :
  équilibre calculé pour les niveaux en présence ; avec lui, toutes les zones rapportent autant, on ne peut pas l'exploiter ;
  il ne retient plus les habitudes du joueur). Buts marqués quand chacun joue au mieux : tireur 1★ 72 % (gardien 1★) à 71 %
  (gardien 5★), 3★ 78 à 75 %, 5★ 83 à 78 % ; 3★ contre 3★ : 76,5 %. Toutes les répartitions des 18 points ont été testées
  contre une équipe tout à 3★ : la meilleure ne rapporte que +0,03 but par séance de 5 tirs.
  **« À armes égales »** : case dans l'écran Amis (retenue sur le téléphone) ; le duel se joue alors avec tout le monde à 3★
  (titre « · à armes égales »). Serveur : [`serveur/etape-5-niveaux.sql`](../serveur/etape-5-niveaux.sql) (colonne `egal`,
  niveaux lus dans l'équipe au plongeon), tests `tests-etape-5.sql` ; duels par code : version 3 des codes (`eg:1`).
- **Plongeon « juste à côté » (16 décembre, demande du porteur du projet)** : quand le gardien part du bon côté mais à la
  mauvaise hauteur, il ne plonge plus vers son coin mais vers le ballon, un peu au-dessus (tir en bas) ou un peu en dessous
  (lucarne) : le ballon passe juste à côté des gants au lieu de passer loin sous lui. Depuis l'étape 6, c'est seulement une
  animation : c'est toujours but.

- **Règles validées (16 décembre)** : le porteur du projet a testé les trois règles simples et les niveaux : « Ça me paraît
  bon ». **À reprendre ensuite : les animations, qu'il trouve faibles** (lesquelles et quoi améliorer : à préciser avec lui).
  Précisé : 1) quand le gardien choisit un côté et que le tir est ailleurs (milieu…), il va au bout (mains près du poteau) :
  fait le 16 décembre ; 2) célébrations « simplistes et raides » : les 3 retravaillées et 4 ajoutées (demande du 16 décembre), fait le même
  jour : de vraies petites scènes animées d'environ 2,4 s (`CELEBRATIONS` : f(s) donne pose, mains, tête, course, saut,
  inclinaison ; genoux ou pieds posés au sol ; la caméra pivote pour suivre celui qui court) : poing serré (trois « Yes ! »,
  genou levé), index vers le ciel (petite course puis les deux index au ciel), poings rageurs (ramassé, poings qui
  tremblent, puis biceps et cri au ciel), glissade à genoux, l'avion (course en virage, bras tendus, penché), saut poing
  levé, main à l'oreille (tourné vers une tribune). Dans « Mon équipe », 8 choix (dont « Au hasard ») ; serveur :
  [`serveur/etape-7-celebrations.sql`](../serveur/etape-7-celebrations.sql) (célébration 0 à 7), tests `tests-etape-7.sql`.
  Si l'appareil demande moins d'animations, pas de course ni de saut ; 3) commentaires : jugés pertinents,
  à prévoir plus tard (décision du 16 décembre : « pour l'instant on se concentre sur le reste ») ; écrits ou voix à
  décider, textes à valider avant tout enregistrement.

- **Animations : priorité du porteur du projet (16 décembre)** : célébrations testées, « c'est mieux », améliorations à
  voir plus tard. Il attache beaucoup d'importance aux animations (jeu où la concurrence est forte), plus qu'aux graphismes
  qui peuvent rester simples. Piste à réfléchir (pas décidée, rien d'engagé) : travailler avec un service en ligne
  d'animation (bibliothèque de mouvements captés, outil d'animation, capture depuis une vidéo, ou un animateur), au besoin
  avec un abonnement d'un mois. Il demande d'abord un temps de réflexion.
- **Fiche de match et « Une » (demande du 16 décembre)** : avant le match, une fiche avec le nom des équipes, leurs stats,
  la compo (5 tireurs, niveaux) ; après le match, une fiche de stats du match et peut-être une « Une » de journal.
  Maquettes faites. Avant-match en deux panneaux, sur le modèle de la présentation de HandSlam (sa demande) : 1) face-à-face
  (bandeau, deux maillots en grand, VS, 5 lignes : face-à-face, % victoires, % tirs réussis, % arrêts, série) ; 2) feuille
  de match (compos dans l'ordre de passage, étoiles et % de réussite de chaque joueur, gardien : % d'arrêts). Fiche
  d'après-match et Une validées telles que maquettées. Journal : **Plein Filet** (choix du 16 décembre).
  **Fait le 16 décembre** : `presenterMatch` (panneau 1 « face-à-face », panneau 2 « feuille de match » ; une fois par duel
  entre amis, quand l'adversaire est connu ; à chaque match contre l'ordi), `ficheFin` (score, tir par tir, chiffres du match,
  homme du match : `hommeDuMatch`). Stats de l'adversaire : son profil porte ses stats en bref (`s`, 18 nombres :
  `resumeStats`), gardées par le serveur ([`serveur/etape-8-fiches.sql`](../serveur/etape-8-fiches.sql), tests
  `tests-etape-8.sql`) et par les codes. Contre l'ordi, stats inventées et fixes pour chaque rival (`statsOrdi`).
  Face-à-face : bilan contre chaque adversaire, gardé sur le téléphone (`stats.adv`), à partir du 16 décembre.
  **Une « Plein Filet » faite le 16 décembre** (bouton « 📰 Voir la Une » sur la fiche d'après-match, s'il y a un vainqueur) :
  `laUne` choisit la catégorie du titre, `voirUne` l'affiche, avec la photo prise pendant la célébration collective
  (`S3.photo`), légende, chapô, homme du match et sa citation, score final ; bouton Partager. Titres, légendes et citations
  validés le 16 décembre (tableaux `UNE`, `UNE_LEGENDES`, `UNE_CITATIONS`). Règle de la remontée (sa décision) : mené de
  **2 buts ou plus** → « LA REMONTADA DE [G] ! » ; mené d'**un seul** but → « [G] RENVERSE LA SITUATION ». Ensuite, dans
  l'ordre : mort subite, gardien héros, sans-faute, large victoire (3 buts d'écart), victoire serrée. Pour un même match, le
  texte tiré au sort est toujours le même.
  Étape 8 collée dans Supabase par le porteur du projet le 16 décembre.
- **Noms entiers (16 décembre, fait)** : sur la feuille de match et la fiche de fin, les noms longs passent sur deux lignes,
  toutes les lignes ont la même hauteur.
- **Compo avant le match (demande et décision du 16 décembre, faite)** : effectif de **8 joueurs** (7 de champ + le gardien).
  Avant chaque nouveau match (contre l'ordi, en créant ou en rejoignant un duel), l'écran « Ma compo » : 5 tireurs dans
  l'ordre de passage, le gardien, 2 remplaçants ; on touche deux joueurs pour les échanger. Aussi dans le Vestiaire
  (« Ma compo »). **Les 18 points d'étoiles comptent pour les 6 joueurs alignés** (son choix) : un remplaçant peut avoir
  autant d'étoiles qu'on veut, mais on ne peut pas l'aligner si ça dépasse 18. En mort subite, les 5 mêmes retirent dans
  le même ordre ; les remplaçants ne tirent pas. L'adversaire ne voit que les 6 alignés (pas le banc).
  Technique : sur le téléphone, `moi.e` = l'effectif (`j` : 8 joueurs, places 0-4, 6, 7 de champ, 5 gardien ; `o` : les 5
  tireurs dans l'ordre) ; le profil envoyé (`alignee`) ne porte que les 6 alignés, chacun avec sa place dans l'effectif en
  9e case (numéro, visage et stats suivent le joueur). Serveur : [`serveur/etape-9-compo.sql`](../serveur/etape-9-compo.sql)
  (garde cette 9e case), tests `tests-etape-9.sql`. Sans l'étape 9, le jeu marche mais les numéros suivent la place de tir.
- **Ratés des petits niveaux (décision du 16 décembre, version « douce », faite)** : pour qu'aligner 5-5-1-1-1 + gardien 5
  ne soit pas une combine, un tir en bas ou au milieu est raté 1 fois sur 10 (tireur 1★), 1 fois sur 20 (2★), jamais à
  partir de 3★ : sur le poteau en bas, au-dessus au milieu (même si le gardien a deviné). Simulation de 200 000 séances
  contre une équipe 3★ partout (montrée au porteur du projet, qui hésitait avec la version « moyenne » 1/8, 1/16) :
  5-5-1-1-1 G5 gagnait 50,5 %, passe à 47,8 % (moyenne : 47,1 %) ; 5-5-2-2-1 G3 : 50,1 → 48,2 % ; 4-4-3-3-1 G3 :
  50,2 → 49,6 % ; 3-3-3-2-2 G5 : 51,0 → 50,1 %. Les étoiles pèsent peu (3 points sur 100 au plus) : à revoir s'il veut
  qu'elles comptent plus. L'ordi joue le nouveau mélange optimal (`melangeOptimal`, vérifié avec un calcul d'équilibre).
  Serveur : [`serveur/etape-10-rates.sql`](../serveur/etape-10-rates.sql), tests `tests-etape-10.sql` ; même résultat
  côté jeu et serveur vérifié sur 75 625 cas. Étapes 9 et 10 collées dans Supabase le 16 décembre.
- **« Mon équipe », onglet Joueurs, en menus à dérouler (demande du 16 décembre, fait)** : la liste des 8 joueurs (dans
  l'ordre de la compo, puis gardien, puis remplaçants, avec leur rôle) ; aucun ouvert au départ ; toucher un joueur ouvre
  ses réglages juste en dessous (portrait, nom, niveau, apparence, célébration), le retoucher les referme.
- **Numéros au choix, taille et poids en jauges (demande et accord du 16 décembre, fait ; seulement visuels)** : chaque
  joueur a un numéro de 1 à 99 (le sien = celui du maillot, le gardien 1 par défaut) ; deux joueurs n'ont jamais le même :
  si le numéro est pris, ils échangent (message « Le n° 9 était à Zoé : il prend le n° 4 »). Taille de 1,55 à 2,15 m,
  poids de 45 à 130 kg ; la silhouette suit l'indice de masse corporelle (variantes mince / costaud du modèle 3D, un peu
  plus large ou plus fin aux extrêmes). Aucun effet sur le jeu (son choix : sinon tout le monde prendrait un gardien géant).
  Anciens joueurs convertis : petit / moyen / grand = 1,62 / 1,69 / 1,76 m (gardien 1,98 / 2,06 / 2,14 m) ; mince /
  normal / costaud = IMC 19 / 23 / 29. Format : taille (cm) et poids (kg) dans les cases 2 et 3, numéro en 10e case.
  Serveur : [`serveur/etape-11-numeros-mesures.sql`](../serveur/etape-11-numeros-mesures.sql), tests `tests-etape-11.sql`.
  Étape 11 collée dans Supabase le 16 décembre.
- **Version anglaise (demande du 16 décembre, fait)** : au premier lancement, un écran « Choisis ta langue / Choose your
  language » (🇫🇷 Français / 🇬🇧 English) ; ensuite, Vestiaire → « ⚙️ Options » → Langue (la page se recharge). Choix gardé
  sur l'appareil (`tab-langue`). Noms validés par le porteur du projet : le jeu **« Penalty Shootout »**, le journal
  **« Back of the Net »** (au lieu de « Plein Filet »). Tous les textes du jeu passent par `L('français', 'english')` ;
  les textes fixes de la page sont traduits par la table `TEXTES_EN`. Anglais britannique (« favourite », « kit »). Le
  serveur ne change pas : les deux langues jouent ensemble (un Français peut défier un Anglais).
  Fusionné dans la version officielle le 16 décembre.
- **Onglet Maillot allégé, short et chaussettes au choix (demande et accord du 16 décembre, fait)** : plus de cases « Mon
  nom (au dos) » et « Numéro » dans l'onglet Maillot (en double avec l'onglet Joueurs depuis l'effectif de 8). Le dos
  montre le nom et le numéro du 1er tireur. Le nom du joueur n° 1 reste celui que voient les amis ; au premier lancement,
  l'atelier ouvre directement ce joueur pour l'écrire. Nouvelles rangées « Couleur du short » et « Couleur des
  chaussettes » (mêmes couleurs que le maillot, plus « Auto » : l'ancien choix automatique, réglage de départ), avec un
  aperçu « Short et chaussettes ». Visible en 3D, sur les portraits et chez l'adversaire. Le liseré du short et la bande
  des chaussettes changent de couleur s'ils se confondraient. Format : `sh` et `ch` dans le maillot (absents = auto).
  Serveur : [`serveur/etape-12-short-chaussettes.sql`](../serveur/etape-12-short-chaussettes.sql), tests
  `tests-etape-12.sql`. Étape 12 collée dans Supabase le 17 décembre.
- **Célébration collective après une victoire (demande du 16 décembre, choix : « la ruée qui finit en cercle »)** : fait le
  même jour (`celebrationCollective`). Au tir de la victoire, les 5 coéquipiers du héros (le buteur, ou le gardien si le
  dernier tir est arrêté ou manqué) arrivent en courant de derrière la caméra, bras levés ; puis les 6 se tiennent par les
  épaules et sautent ensemble en tournant. La caméra recule et monte. Le gardien héros se relève d'abord. Pas de
  célébration collective si l'appareil demande moins d'animations.

## Marché des joueurs (17 décembre, décidé et codé, version de test)
- Demande du porteur du projet : un nouveau joueur joue **tout de suite** avec une équipe par défaut, puis compose son
  équipe en **recrutant** des joueurs types aux noms prédéfinis, dans un budget. Chaque recrue reste **personnalisable**.
- **18 crédits pour les 6 alignés** (remplacé le 17 décembre : 15 pour les 5 tireurs, gardien gratuit ; voir plus bas) (5 tireurs + gardien ; 1★ = 1 crédit) ; les 2 remplaçants ne comptent que s'ils sont
  alignés. Rien ne change au serveur ni à la compo.
- **Le joueur est l'entraîneur, pas un joueur** (validé le 17 décembre) : son pseudo (« Ton nom d'entraîneur », en haut de
  « Mon équipe ») est le nom que voient ses amis ; ses **8 joueurs viennent tous du marché**. Le 1er de l'effectif est un
  joueur comme les autres (son nom, ses étoiles) ; l'affiche de l'accueil montre le 1er tireur.
- **27 joueurs types validés** (liste `MARCHE` dans `jeu/index.html`, avec une phrase de présentation FR/EN) :
  5★ Teo Varga, Ilyes Barka, Nuno Ferraz ; 4★ Malik Ndour, Sven Holm, Luca Ferrand, Yuki Tanabe ; 3★ Bram Visser,
  Omar Haddad, Dani Ortega, Jonas Lind, Kenji Mori, Samy Belkir, Noah Kessler ; 2★ Ruben Costa, Milo Krantz, Ivo Petric,
  Elio Marchi ; 1★ Gus Bidault, Hugo Lapin, Paddy Moon ; gardiens Anton Brask 5★, Oscar Lund 4★, Félix Morel 3★,
  Tomas Reyes 3★, Jules Potier 2★, Barney Tuck 1★. Les noms pourront changer plus tard (simple réglage du jeu).
- **Équipe de départ** : les 7 joueurs de champ à 3★ + Félix Morel (18 crédits pile).
- Dans « Mon équipe », chaque joueur montre ses étoiles (fixes), sa présentation et **« 🔄 Recruter un autre joueur »** :
  la liste des joueurs types (gardiens pour le gardien), triés par étoiles ; grisés : celui déjà en place, ceux déjà
  recrutés (un joueur type une seule fois par équipe) et, pour un aligné, ceux qui font dépasser les 18 crédits. Le joueur
  recruté garde son numéro ; nom, apparence, numéro et célébration se changent ensuite.
- Contre l'ordi et en carrière : on joue directement. Le nom d'entraîneur et le maillot sont demandés au premier défi entre
  amis (ou en ouvrant un lien de duel). Aucun utilisateur encore : pas de transition.
- Pas de vente de crédits contre de l'argent (jamais payer pour gagner). Plus tard peut-être : une particularité de jeu
  par joueur type, et le marché dans la carrière (phase 2).

## Accueil, Vestiaire et Options (17 décembre, demande du porteur du projet, version de test)
- Le bouton « Mon équipe » de l'accueil est enlevé (doublon avec le Vestiaire) : l'accueil garde les 4 façons de jouer.
- Vestiaire rangé : en haut, la **carte de l'équipe** (maillot, nom d'équipe, nom d'entraîneur ; la toucher ouvre
  « Mon équipe ») ; puis 🧍 Mes joueurs (ouvert, avec « Ma compo »), 📊 Mes statistiques, 🏆 Trophées.
- **Options** : un écran à part, ouvert par une **roue ⚙️ à droite du menu du haut**, comme dans HandSlam (langue, mon
  compte) ; « Retour » ramène là où on était.

## Amis, annulation des matchs, photo d'équipe (17 décembre, demandes du porteur du projet, version de test)
- **Bulle « 1 » qui restait allumée** : un défi « en un bloc » qu'on a lancé comptait « à toi de jouer » alors qu'on a déjà
  donné son plan ; il compte maintenant « en attente de ton ami ».
- **Annuler un match en cours** (✕ sur chaque match) : serveur [`serveur/etape-15-annuler.sql`](../serveur/etape-15-annuler.sql)
  (`tab_annuler`, tests `tests-etape-15.sql`). Défi que personne n'a accepté : annulé, sans vainqueur. Match commencé avec
  un ami : abandon, l'ami gagne par forfait. Un duel par code (sans serveur) s'efface du téléphone. Un défi reçu se refuse
  toujours avec ✕ (`tab_refuser`).
- **Écran Amis rangé** : « Défier un ami » et « J'ai reçu un code » en haut, puis ⚔️ Matchs en cours, puis les cercles, puis
  ✅ Matchs terminés (menu à dérouler). La case « À armes égales » passe dans les Options (⚙️ › Défis entre amis).
- **Photo d'équipe** en haut du Vestiaire : en 3D, devant le but, 4 debout (dont le gardien) et 4 accroupis devant ;
  faite une fois et gardée sur le téléphone tant que l'équipe et le maillot ne changent pas.

## Composer son équipe après le premier match (17 décembre, demande du porteur du projet, version de test)
- Le nouveau joueur joue son **premier match sans rien régler** (équipe de départ). De retour à l'accueil, une fiche
  « Ton premier match est joué ! » propose : 🧩 **Composer mon équipe** (8 places vides, on touche une place pour ouvrir le
  marché ; compteur des crédits des 5 tireurs ; « Compléter au hasard » ; « C'est mon équipe » quand les 8 places sont
  prises), 🎲 **Au hasard** (le jeu tire 8 joueurs différents, 13 à 15 crédits pour les tireurs depuis le 17 décembre), ou « Garder cette équipe ».
- Au marché, un aligné ne prend que les crédits laissés par les autres, en gardant 1 crédit par place alignée encore vide.
- La fiche ne revient plus une fois le choix fait (clé `equipe-choisie`, sauvegardée avec le compte). Plus tard :
  Vestiaire › Mes joueurs › « 🧩 Recomposer toute l'équipe ». Un ✕ à côté de chaque joueur choisi libère sa place.

## Règles simplifiées : gardien sans étoiles (17 décembre, décision du porteur du projet, version de test)
- Après une fiche mémo et des simulations (aucune compo « cheatée » : 47 à 53 % de victoires selon la répartition), il a
  choisi **ma proposition** de règles et **enlevé les étoiles au gardien** : tous les gardiens se valent (niveau 3), seul
  leur look change ; au marché, ils sont **gratuits**. **15 crédits pour les 5 tireurs** (1★ = 1 crédit).
- Règles (jeu : `issue()` ; serveur : `etape-16-gardien-fixe.sql`, à coller après l'étape 15) :
  lucarne ratée (poteau ou au-dessus) 30 % (1★), 25, 20, 15, 10 % (5★) ; lucarne devinée et cadrée : arrêtée 55 % ;
  bas ou milieu raté 1 fois sur 10 (1★), 1 sur 20 (2★), jamais dès 3★ ; bas ou milieu deviné et cadré : arrêté, sauf
  1 fois sur 10 à 4★ et 2 fois sur 10 à 5★. Le reste est but.
- Avec le meilleur jeu des deux côtés (mélange optimal, calculé pour chaque niveau par `melangeOptimal`), un tireur marque
  66 % (1★), 70, 75, 78, 82 % (5★). L'ordi joue ce mélange.
- Carrière : étoiles des 5 tireurs des clubs 18, 15, 12, 9 de la 1re à la 4e division ; « tireurs vedettes » : étoiles
  concentrées sur les premiers (5-4-3-2-1 pour 15) ; sang-froid : leurs tireurs +1★ en mort subite. Les deux clubs
  « gardien vedette » (Grand-Givre, Aurore-Cité) n'ont plus d'avantage : nouveaux textes validés le 17 décembre, « Un gardien impossible à lire. » et « Point fort : un
  gardien impossible à lire. » (leur gardien plonge sans habitude).
- Fiche mémo à jour (intro sur les tirs risqués, % par étoiles, tableau par zone) : page privée Claude
  https://claude.ai/artifact/6zga6Vs7ixtjwRU84rHQGX.

## Maillot du gardien (17 décembre, demande du porteur du projet, version de test)
- Les règles simplifiées sont fusionnées (version officielle) et l'étape 16 est collée dans Supabase.
- Le gardien a son propre maillot, **automatique** (son choix) : une couleur vive bien différente du maillot de l'équipe
  (vert, orange, rose, jaune, gris, violet ou noir, la 1re assez éloignée), unie, chaussettes assorties (`maillotGardien`).

## Transferts (17 décembre, demande du porteur du projet, version de test)
- Le maillot du gardien est fusionné (version officielle).
- Vestiaire › Mes joueurs › **« 🔄 Transferts : changer un joueur »** : la fiche « Compose ton équipe », remplie avec
  l'équipe actuelle (ordre de passage gardé) ; on touche un joueur pour ouvrir le marché et le remplacer, les autres gardent
  leur nom et leur apparence ; « Valider ✓ ». « Recomposer toute l'équipe » reste à côté.

## Cartes de joueur (18 décembre, décision du porteur du projet ; étape 1 codée, version de test)
- Idée du porteur du projet : remplacer les étoiles par des **cartes** avec des **notes sur 20 (de 10 à 20, sans demi-point,
  on arrondit)**. Tireur : **précision** (gauche, droite), **puissance** (gauche, droite), **sang-froid**, **condition
  physique** ; 3 points d'écart au plus entre la gauche et la droite. Gardien : **détente** (à sa gauche, à sa droite),
  **présence**, **condition physique**. Mémos et cartes d'exemple sur des pages privées Claude (mémo « carte de joueur »,
  cartes de Jean-Pierre Parpaing, Enzo Chiffon, Safet Lukolis, et la carte gardien d'Anton Brask).
- Règles retenues :
  - **précision** : tir sur un côté cadré (50 + 2,5 × note) % du temps (15 = 87,5 %) ; au milieu, presque toujours cadré ;
  - **puissance** : tir deviné qui passe quand même : **10 % à 10, puis 5 % par point (16 = 40 %, 20 = 60 %)** (choix du
    porteur du projet : « ta recommandation ») ; au milieu, seulement au-dessus de 15 (12 % au plus) ;
  - **détente** du gardien : 3 points de moins (ou de plus) sur ce pourcentage par point au-dessus (ou au-dessous) de 15 ;
  - **sang-froid** (sous la pression, garde ses moyens (50 + 2,5 × note) % du temps), **condition** (en forme
    (50 + 2,5 × note) % des matchs ; pas en forme : −25 points en précision et en puissance), **présence** du gardien
    (sang-froid du tireur −2,5 points par point au-dessus de 15) : pour l'étape 4 ;
  - **note globale** : tireur (3 × précision + 2 × puissance + sang-froid + condition) ÷ 7 ; gardien (2 × détente +
    présence + condition) ÷ 4 ; arrondie.
- **Décisions du 18 décembre** : **tout le système de cartes dans le jeu** ; **3 zones** (gauche, milieu, droite : les
  lucarnes disparaissent) ; **gardien gratuit**, tous à 15 de note globale. Plan en 4 étapes, son test entre chaque :
  1) règles et marché (matchs contre l'ordi et carrière) ; 2) affichage des cartes partout (marché, vestiaire,
  avant-match, stats) ; 3) serveur (duels entre amis, nouvelle étape SQL, passage à 3 zones) ; 4) forme du moment,
  pression (naturelle et pouvoir du gardien), armes secrètes, adversaires en cartes dans la carrière.
- **Étape 1 (codée le 18 décembre)** : matchs contre l'ordi et carrière à 3 zones avec les cartes (`issue3`, `melange3`,
  `cartesDuTir` dans `jeu/index.html`) ; chaque joueur du marché a sa carte ; une note globale de 12 + n vaut n étoiles,
  donc le budget (15 crédits pour les 5 tireurs) ne change pas et les duels entre amis (5 zones, étoiles, serveur)
  continuent comme avant jusqu'à l'étape 3. Nouveaux au marché : Enzo Chiffon (4★), Jean-Pierre Parpaing (4★, « J-P
  Parpaing » au dos), Safet Lukolis (2★, « S. Lukolis » au dos). Carrière : cartes tirées des étoiles du club ; « tireurs
  précis » (+2 en précision, −3 en puissance) pour les anciens spécialistes de la lucarne ; gardien vedette à 17 ; habitudes
  revues pour 3 zones. Tant que l'étape 4 n'est pas faite, sang-froid, condition et présence ne jouent pas encore.

- **Décisions du 18 décembre (suite)** : **3 zones partout** (plus de 5 zones, même entre amis) et **2 modes** :
  **Normal** (le gardien part du bon côté : arrêt ; sinon : but ; pas de niveaux) et **Cartes** (notes des joueurs, 3 zones).
  Le mode se **choisit avant chaque match contre l'ordi** (le dernier choix est retenu) ; la **carrière** se joue toujours en
  Cartes ; les **duels entre amis** sont en mode Normal (le mode Cartes entre amis viendra avec l'étape du serveur). L'option
  « à armes égales » disparaît (le mode Normal la remplace). **Noms de famille seulement** pour les joueurs du marché
  (« Varga », « Parpaing »…) ; les joueurs déjà recrutés sont renommés. **Parpaing est droitier** : précision 15/17,
  puissance 15/17, « Son pied droit fait mal ».
- **Suite du 18 décembre** : le mode s'appelle **« Avancé »** (et non « Cartes ») ; il se choisit aussi **pour les duels
  entre amis** (avant chaque défi, tir par tir, en un bloc ou par codes).
- **Serveur, étape 17** ([`serveur/etape-17-trois-zones.sql`](../serveur/etape-17-trois-zones.sql), tests
  `tests-etape-17.sql`) : les nouveaux duels ont 3 zones ; colonne `avance` (mode choisi par celui qui lance le défi) ;
  `tab_marche` (les cartes du marché, même liste que `MARCHE` dans le jeu : à tenir à jour ensemble), `tab_equipe` garde
  le joueur du marché de chacun (`k`) et lui donne ses étoiles du marché, `tab_carte`, `tab_issue3` (mêmes résultats que
  `issue3` du jeu, vérifié sur 1 036 cas), `tab_resultat` ; les duels déjà commencés à 5 zones finissent avec leurs règles.
  Duels par codes en mode Avancé : code de version 4, résultat tiré du numéro du duel (le même sur les deux téléphones).
  **Collée dans Supabase le 18 décembre (« Success »).** Reste : ses essais sur la version de test, puis la fusion quand il la demande.
- **Voir les notes des joueurs (18 décembre, demande du porteur du projet, mode Avancé seulement)** :
  - feuille de match (avant le match) : sous chaque joueur, ses notes en bref ; on le touche pour voir sa carte en entier ;
  - **1 min 30 de préparation** au plus dans un duel tir par tir entre amis (pour ne pas faire partir l'autre en direct) :
    le compte à rebours s'affiche, puis le match démarre tout seul ; pas de limite contre l'ordi ;
  - pendant le match, sous la consigne : côté gauche et côté droit, précision 🎯 et puissance 💥 du tireur, détente 🧤 du
    gardien de ce côté-là ; touchée, la ligne montre les deux cartes en entier ;
  - fiche d'après-match : « Les cartes » en haut (touchables), les vrais chiffres du match restent en dessous.
- **Suite du 18 décembre (le porteur du projet trouvait les notes peu claires pendant le tir)** :
  - pendant le tir, plus de ligne de notes : **les chances s'affichent dans chaque case de la cage** (Gauche, Milieu,
    Droite) : « cadré x % » (ni poteau, ni au-dessus) et « passe x % » (le ballon rentre même si le gardien a deviné),
    détente du gardien comprise ; pas de pause ajoutée (une « marche vers le point de penalty » a été écartée) ;
  - en mode Avancé, **7 secondes** pour choisir au lieu de 5 ;
  - **le gardien ne change pas de niveau pour l'instant** : en mode Avancé, tous les gardiens comptent pour 15 partout
    (le choix au marché ne change que l'apparence) ; serveur : étape 18 (`serveur/etape-18-gardien-15.sql`),
    **collée dans Supabase le 18 décembre (« Success »)**.
    Exception gardée (il a répondu « oui ») : le « gardien vedette » des clubs de carrière (17 partout), côté ordi seulement.
- **Cartes simplifiées (18 décembre, après un avis demandé : il garde 3 zones et les deux modes)** : on n'affiche que ce
  qui compte aujourd'hui, **précision et puissance, gauche et droite** (« 🎯 G 16 · D 11 / 💥 G 15 · D 17 ») ; gardien :
  « 🧤 15 » (« Détente 15, comme tous les gardiens pour l'instant ») ; plus de note globale affichée ni de carte « en
  entier » à toucher. Sang-froid, condition et présence restent dans les données et reviendront à l'étape 4, quand ils
  agiront. À revoir alors : le texte de Ndour (« Le sang-froid fait homme ») qui parle d'une note cachée pour l'instant.
  Idée à tester avec lui : 5 matchs entre amis dans chaque mode pour voir lequel ils préfèrent rejouer.
- **Marché en catégories et en cartes (18 décembre, validé)** : tireurs triés par note, en 3 catégories repliables
  (« Les stars » 4 et 5 ★, « Les confirmés » 3 ★, « Les espoirs » 1 et 2 ★ ; Stars / Regulars / Prospects), une seule
  ouverte à la fois (d'office : celle du joueur actuel, sinon la meilleure qu'on peut se payer, entourée en or) ; dedans,
  les joueurs en grandes cartes qu'on fait défiler du doigt (maillot, nom, étoiles, phrase, 🎯 et 💥, bouton « Recruter
  (x crédits) », « Trop cher », « Déjà recruté » ou « Dans l'équipe »), avec des points pour se repérer. Gardiens : leurs
  cartes à faire défiler, sans catégories.
- **Ouvrir la carte d'un joueur à tout moment (18 décembre)** : un bouton 🃏 à côté de chaque joueur (ma compo, compose ton
  équipe / transferts, liste des joueurs du vestiaire), « 🃏 Voir sa carte » dans les réglages d'un joueur, et un toucher sur
  la ligne d'un joueur dans la feuille de match et la fiche de fin (mode Avancé). La carte s'ouvre par-dessus, sans rien
  changer (l'échange de place reste sur la ligne elle-même).
- **18 décembre, fin de journée** : il a demandé la fusion (version officielle) de tout le système cartes / 3 zones / modes
  Normal et Avancé, mais **il reste en réflexion** sur le fait de garder ou non ce système de cartes et de niveaux. Ne rien
  construire de plus dessus (étape 4, etc.) sans son accord ; lui redemander où il en est.
- **18 décembre, décision suivante : nouveau mode Avancé (les cartes sont mises de côté, pas supprimées)** :
  - le **mode Normal reste tel quel** (3 zones, bon côté = arrêt, sinon but) ;
  - le **mode Avancé change** : le tireur a **5 choix** (bas gauche, milieu, bas droite, lucarne gauche, lucarne droite ;
    la lucarne est le tir risqué) ; le **gardien a 3 choix** (gauche, milieu, droite ; plonger d'un côté couvre le bas et
    la lucarne de ce côté) et il a **le même niveau pour tous** ;
  - joueurs de **1 à 3 ★** : ★ ni précis ni puissant (rate le plus, surtout en lucarne) ; ★★ précis **ou** puissant
    (**profil fixe**, écrit au marché) ; ★★★ précis et puissant ; **10 crédits** pour les 5 tireurs ; **plus de remplaçants** ;
  - précision = risque de rater (peu en bas, beaucoup plus en lucarne) ; puissance = chance qu'une lucarne passe quand le
    gardien a deviné le côté ; un tir en bas deviné est arrêté (proposition, chiffres à valider dans un mémo) ;
  - il a demandé la **fusion** des cartes en attendant (la version officielle était cassée en ligne : le serveur, passé à
    l'étape 17, crée les duels à 3 zones alors que l'ancienne version officielle tirait encore dans les lucarnes).
  - **Chiffres validés (18 décembre, mémo « Mode Avancé : 5 tirs, 3 niveaux »)** : rate (précis) bas 3 %, milieu 2 %,
    lucarne 15 % ; (pas précis) 10 %, 6 %, 25 % ; lucarne devinée qui passe quand même : 75 % si puissant, sinon 15 % ; bas ou
    milieu deviné : arrêté. Réussite à l'équilibre : ★ 61 %, ★★ précis 65 %, ★★ puissant 68 %, ★★★ 77 %.
  - **Marché validé** : ★★★ Varga, Barka, Ferraz ; ★★ précis Holm, Tanabe, Chiffon, Ndour, Visser, Kessler ; ★★ puissant
    Parpaing, Lukolis, Costa, Ferrand, Ortega ; ★ les 10 autres ; catégories « Les stars », « Les confirmés », « Les espoirs » ;
    6 gardiens gratuits, tous égaux. L'ordi simple : cinq ★★ (précis, puissant en alternance).
  - **Codé le 18 décembre (version de test)** : moteur `issue5` / `melange5` ; équipe de départ cinq ★★ (10 crédits) ;
    plan « en un bloc » avec 5 cases de tir et 3 de plongeon ; duels par code en version 5 ; serveur **étape 19**
    (`serveur/etape-19-cinq-tirs.sql`, mêmes règles ; un jeu pas à jour garde l'ancien mode Avancé à cartes ; les anciens tests
    serveur passés à la nouvelle échelle d'étoiles). **Carrière (choix de Claude, à lui montrer)** : étoiles des clubs 12, 10, 8
    et 6 de la 1re à la 4e division (1 à 3 par tireur), les ★★ alternent précis et puissant, « tireurs très précis » : tous
    précis ; le « gardien impossible à lire » n'a plus de bonus (même niveau pour tous) mais joue toujours sans habitude ; les
    habitudes des clubs portent sur les côtés (une lucarne gauche compte comme un tir à gauche). **Étape 19 collée dans Supabase le 18 décembre (« Success »).** Textes raccourcis et choix de carrière validés ; **fusionné (version officielle) le 18 décembre** à sa demande.
  - **Après ses essais (18 décembre, soir)** : « l'ensemble est pas mal », mais **plus de pourcentages ni de statistiques
    sur la cage** (que ça reste un jeu, pas que de la stratégie) : quand un joueur s'élance, on montre seulement son niveau
    (★, ★★ Précis ou Puissant, ★★★), et on se limite à ça pour l'instant. Fait sur la version de test (le temps pour tirer
    reste à 7 s en Avancé ; les cartes du marché et du vestiaire gardent leur phrase avec les chances). **Ensuite : projet en
    pause** (il s'occupe de la sortie de HandSlam sur le Play Store) ; lui redemander avant de reprendre ou de fusionner.
- **19 décembre : le vrai duel en direct (essai avec un ami « catastrophique »)** : le direct était saccadé, avec des
  attentes, on ne savait pas quand l'autre allait tirer, et on choisissait son tir suivant à l'avance. Décisions : un
  **nouveau format « En direct »** dans « Défier un ami » (à côté de « Tir par tir », qui devient un jeu en différé sans
  promesse de direct, et de « En un bloc ») ; **le même tir au même moment sur les deux téléphones, avec le même chrono**
  (donné par le serveur) : le tireur choisit son tir pendant que le gardien choisit son plongeon, puis les deux voient le tir
  ensemble ; **pas de coup choisi à l'avance** ; **si un joueur ne choisit pas à temps, le hasard choisit pour lui** et le
  match continue (abandonné 24 h : fini au hasard, sans forfait). Rythme : 5 s pour choisir (7 en Avancé), 5 s pour voir le
  tir ; avant le 1er tir, la feuille de match (1 minute au plus, on commence 3 s après que les deux sont prêts).
  Serveur **étape 20** (`serveur/etape-20-direct.sql` : `tab_direct_creer`, `tab_direct_pret`, `tab_direct_coup`,
  `tab_direct_voir`), jeu : `tourDirect`. Version de test ; **étape 20 collée dans Supabase le 19 décembre (« Success »)**. Reste : son essai avec un ami, puis la fusion quand il la demande.

- **Notes des joueurs (29 décembre, idée du porteur du projet, codé le 29 décembre)** : pour simplifier le mode Avancé, **plus de
  lucarnes, 3 côtés** pour le tireur et le gardien. Tireur : **Précision /5 + Puissance /5** (note générale = la somme).
  Gardien : **Réflexes /5** (contre la puissance) et **Déstabilisation /5 = nombre de tireurs qu'il peut déstabiliser
  pendant la séance** (bouton avant le tir adverse, le tireur le voit ; proposition : −3 en précision sur ce tir, +1 en mort
  subite). Il a dit « Oui ça me va, prépare le mémo » : mémo des chiffres envoyé le 29 décembre (ratés selon la précision,
  tirs devinés qui passent selon Puissance − Réflexes, réussite de 57 à 80 %, budget proposé 35 points pour 5 tireurs et le
  gardien). **En attente de sa validation** (notes de 1 à 5, nom « Réflexes », −3, mort subite, budget) avant de coder.
  **Choix du porteur du projet (29 décembre) : le gardien a toujours 6 points et coûte 6 crédits** ; on choisit son style au
  recrutement : Réflexes 5 + 1 déstabilisation, 4 + 2 ou 3 + 3 (**déstabilisation plafonnée à 3**). Calcul : les trois styles se
  valent (3,05 à 3,09 buts encaissés sur 5 tirs contre une équipe moyenne). Budget proposé pour les 5 tireurs : 29 crédits.
  Mémo mis à jour ; reste à valider : notes de 1 à 5, nom (« Réflexes » ou « Arrêt de puissance »), −3, mort subite, budget.
  Vérifié le 29 décembre : un gardien à 5 points changerait peu (environ +0,1 but par séance) ; **il garde 6 points**. Aucune
  formule gagnante : tirer toujours au même endroit fait tomber à 15–40 % ; au marché, chaque point de note vaut à peu près
  pareil (deux stars à 10 + trois à 3 ≈ cinq à 6) ; précis et puissants de même note se valent à 1 % près.
  **Validé le 29 décembre** : notes de 1 à 5 ; la note du gardien contre la puissance s'appelle **« Main ferme »**
  (« Strong hands ») ; −3 en précision quand il est déstabilisé ; 29 crédits pour les 5 tireurs ; +1 déstabilisation en mort
  subite ; **version « accentuée »** (les notes comptent plus) : ratés côté 34 % − 7 %×précision (milieu la moitié), tir
  deviné qui passe côté 45 % + 13 %×(puissance − main ferme), milieu 30 % + 10 %×écart. Séance simulée : 29 crédits contre
  25 / 20 / 12 → 55 / 60 / 68 % de victoires. Question posée : tir puissant au choix ou puissance dans tous les tirs.
  **Réponse (29 décembre) : la puissance compte dans tous les tirs** (pas de « frappe en force » à choisir ; idée à garder
  pour plus tard). Animations de déstabilisation demandées, inspirées de gardiens qui gesticulent : **jambes qui flageolent
  comme des spaghettis**, **le gardien qui marche jusqu'au point de penalty face au tireur et y frotte sa chaussure**, **le
  gardien qui sautille de gauche à droite sur sa ligne en agitant les bras** (une des trois au hasard ; en direct, pas
  celle du point de penalty, trop longue). Aucun vrai joueur nommé dans le jeu.
  **Codé le 29 décembre (version de test)** : jeu (`NOTES`, `issueN`, `melangeN`, marché, compo, carrière, animations
  `destabiliser` en 3D et `destab-*` en 2D, bouton « 😵 Déstabiliser ») et serveur **étape 21**
  (`serveur/etape-21-notes.sql` : colonne `notes`, `tab_marche_n`, `tab_force`, `tab_issue_n`, `tab_destab_reste`,
  `tab_jouer` et `tab_direct_coup` avec `destab`, plan « en un bloc » avec `x`). Contre l'ordi, carrière, tir par tir, en
  un bloc (le gardien coche 😵 sur les tirs à déstabiliser ; en mort subite, automatique s'il lui en reste), en direct (le
  tireur le voit pendant qu'il choisit) et par code (version 6). Anciens défis en cours : gardent leurs règles. Les
  anciens tests du serveur sont mis à jour (tireurs sans joueur du marché à 5, depuis l'étape 21). Vérifié : tests du
  serveur (dont 1200 tirs identiques jeu/serveur), matchs dans un navigateur sans erreur (ordi, carrière, direct, bloc,
  tir par tir). **Étape 21 collée dans Supabase le 29 décembre (« Success »)** ; reste : son essai, la validation des textes, la fusion
  quand il la demande. (Ce soir-là, le projet Supabase gratuit était en pause, faute d'usage depuis une semaine : relancé
  par lui avec « Resume project », sans payer ; ça peut se reproduire tant que le jeu sert peu.)

## Idées du 30 décembre (porteur du projet, rien de codé, propositions en attente de son avis)
- **Carrière : des crédits qui montent avec la division.** Proposé : 20 crédits en 4e division, 25 en 3e, 30 en 2e, 35 en
  1re (montée : +5 ; descente : retour au budget de la division, transferts obligatoires si l'équipe coûte trop). Les clubs
  de l'ordi varient autour du budget de leur division (plus faibles et plus forts).
- **Carrière : une coupe** avec les 32 équipes des 4 divisions, à élimination directe (5 tours), jouée entre les matchs du
  championnat. Simulation (version accentuée, mélange optimal) : 25 crédits battent 35 crédits **38 %** du temps, 20 contre
  35 : 31 %, 25 contre 45 : 27 % ; à égalité : 50 %. Les exploits du petit contre le gros arrivent donc souvent. Nom à
  choisir (la « Coupe des Étoiles » existe déjà pour les 4 premiers de 1re division).
- **Animations plus travaillées, à partir de vraies vidéos.** Possible : on filme une personne (lui ou des amis, jamais des
  images de vrais matchs ni de vrais joueurs : droits et ressemblance), un logiciel libre de détection de posture en tire le
  squelette image par image, puis on l'applique aux joueurs 3D après nettoyage. Limites : une seule caméra donne des gestes
  un peu tremblants, les plongeons au sol sont les plus durs. Les services payants de capture par vidéo : seulement avec
  son accord (coût). Proposé : un petit essai d'abord (une course d'élan, un gardien qui sautille).
  30 décembre : il demande s'il existe des outils qui génèrent des vidéos réalistes de penaltys (générateurs de vidéo par
  IA). Réponse : bien pour la pub ; dans le jeu, plutôt **comme modèle de mouvement** pour les joueurs 3D (les vidéos ne
  portent pas son maillot, et il faudrait des dizaines de cas). Essai en cours : phrase (en anglais) donnée pour générer
  un gardien qui sautille sur sa ligne en agitant les bras, à essayer de son côté avec une offre gratuite.
  **Vidéo reçue le 30 décembre** (6 s, 1920 × 1080, caméra presque fixe, corps entier) : la détection de posture gratuite
  (MediaPipe, modèle « heavy ») trouve le corps sur les 144 images, squelette précis (bras levés, sauts, écart des jambes).
  La vidéo elle-même ne va pas dans le dépôt (public) ; seuls les mouvements en seraient tirés. Prochaine étape proposée :
  appliquer ces mouvements au gardien 3D (animation « sautille » de la déstabilisation).
  **Accord le 30 décembre ; codé (version de test)** : `SAUTILLE` dans le module 3D = 46 images (de 0,8 à 4,6 s de la vidéo,
  12 par seconde) avec la direction du buste, des bras et des jambes dans le repère du joueur, le pas de côté et la hauteur
  du saut (environ 6 Ko de nombres, sans la vidéo). Le pas de côté est doublé (la vidéo bouge peu). L'animation dure 3,75 s
  (avant : 2,6 s). Vidéo de comparaison envoyée (vidéo à gauche, gardien 3D à droite) : les poses correspondent bien.
  Outils (hors du jeu) : MediaPipe « pose landmarker heavy », conversion en Python ; à refaire de même pour d'autres gestes.
  30 décembre : phrase donnée pour une 2e vidéo, **les jambes en spaghetti** (même méthode ; aucun vrai joueur nommé).
  **Vidéo reçue et codée le jour même (version de test)** : le gardien fléchit les genoux, écarte les bras, se balance et
  manque de tomber d'un côté puis de l'autre. Squelette détecté sur les 144 images ; on garde de 1,2 à 4,6 s (41 images,
  12 par seconde), pieds au sol, balancement un peu élargi (× 1,5). Animation 'jambes' = 3,3 s (avant : 2,4 s). Le code
  est commun aux deux gestes (`MOUVEMENTS` : sautille, jambes). Vidéo de comparaison envoyée : les poses correspondent.
  30 décembre : phrase donnée pour la 3e vidéo, 'pied' : d'abord filmée de côté, puis **de face à sa demande** (caméra derrière le point de penalty, à la place du tireur ; on voit le gardien arriver de face).
  **Vidéo reçue et codée le jour même (version de test)** : 8 s, il marche vers la caméra, frotte sa chaussure sur le point
  (peu marqué dans la vidéo), se retourne, revient dos à la caméra et se remet face. Squelette détecté sur les 192 images,
  même de dos. En plus des membres : la distance parcourue (taille du gardien à l'écran) et son orientation (ligne des
  hanches et des épaules). Gardé de 0,2 à 7,4 s, **joué 1,4 fois plus vite** (5,1 s) pour laisser le temps de choisir son
  plongeon (chrono de 7 s en mode Avancé ; ce geste reste exclu du duel en direct). Les 3 gestes viennent maintenant de vidéos.
  30 décembre : phrase donnée pour la 4e vidéo, **la course d'élan et la frappe du tireur** (pied droit, filmée de derrière
  et un peu de côté, comme la caméra du jeu).
  Vidéo reçue le jour même, **non utilisée** (avis donné) : élan d'un ou deux pas seulement (pas 5-6), tête coupée au début,
  caméra qui avance au moment de la frappe. La course d'élan et la frappe du jeu sont déjà une vraie capture de mouvement
  (joueur réel, université Carnegie Mellon), meilleure que cette vidéo. On garde l'existant.
  30 décembre : ses crédits gratuits de l'outil vidéo sont épuisés ; il se demandait s'il fallait prendre un abonnement payant.
  Avis donné : **attendre**. Les 3 gestes du gardien sont faits, la frappe est déjà une vraie capture, et les zones de tir ne
  dépendent pas d'une vidéo. Plus tard, si besoin, un seul mois pour faire d'un coup les célébrations (et peut-être le plongeon).
  Sa décision : **pas d'abonnement** ; ses crédits gratuits reviennent un peu chaque jour, il fera les célébrations quand il en
  aura assez. Phrases prêtes dans `docs/videos-ia.md`.
- **Moment spectacle avant chaque tir (30 décembre, sa demande ; codé, version de test)** : il trouve la mécanique bien et
  simple, mais veut plus de spectacle. Avant le chrono (7 s), environ 5 s : le tireur arrive en trottinant le ballon dans les
  mains, s'accroupit pour le poser sur le point, se relève et recule jusqu'à son point d'élan ; **filmé de dos** (sa demande :
  on voit son nom et son numéro), puis gros plan sur le ballon, puis la caméra reprend sa place. Pendant ce temps, grande
  fiche du tireur en bas à gauche (« Au tir », numéro, nom, équipe, note /10, précision, puissance, sa phrase s'il vient du
  marché) et petite fiche du gardien en haut à droite (« Dans les buts », style, main ferme, déstabilisation). **Un toucher
  passe** directement au tir. Duel en direct : fiches seules, 1,8 s, sans attendre (le chrono du serveur tourne déjà).
  Contre l'ordi et tir par tir : avant chaque tir (et avant de plonger). Pas dans la revue d'un match en un bloc.
  Geste « poser le ballon » dessiné à la main pour l'instant ; phrase de vidéo (filmée de dos) donnée pour le remplacer
  quand il aura des crédits. Textes nouveaux : « Au tir / Taking the kick », « Dans les buts / In goal », « Touche l'écran
  pour passer / Tap the screen to skip » (**validés le 30 décembre** ; il teste). Il lance la vidéo « préparation du penalty, de dos ».
  **Vidéo reçue et codée le jour même (version de test)** : 8 s, caméra fixe, il s'éloigne avec le ballon, se penche (jambes
  tendues) pour le poser, se relève et recule. Squelette sur les 192 images. Gardé de 0,3 à 5,8 s, joué 1,1 fois plus vite
  (5 s) ; son trajet est ramené sur celui du jeu (arrivée → ballon → point d'élan) ; ballon lâché à 2,1 s. Remplace le geste
  dessiné à la main. Gros plan reculé (trop près au premier essai). Vidéo du résultat envoyée.
  Puis, à sa demande, **vue plus éloignée** (suivi de dos et gros plan reculés). Il a demandé les phrases des célébrations
  et d'une **panenka** (phrases dans `docs/videos-ia.md` ; la façon de jouer la panenka dans le jeu reste à décider).
  **Fusionné le 30 décembre à sa demande** (« la vue me va, tu peux fusionner ») : demande de fusion n° 13, version officielle en ligne.
- **Célébration « poings rageurs » tirée d'une vidéo (30 décembre ; codée, version de test)** : 1re vidéo de célébration
  reçue. Il tombe à genoux, poings serrés, se relève, bras ouverts, et crie au ciel. Gardé de 1 à 5,6 s, joué 1,4 fois plus vite
  (3,3 s ; avant 2,4 s) ; genoux posés au sol pendant qu'il est à genoux. Vidéo de comparaison envoyée. Restent : poing, index,
  glissade, avion, saut, oreille (phrases dans `docs/videos-ia.md`), et la panenka.
  Puis 2 autres vidéos le même jour, codées (version de test) : **glissade à genoux** (de 1,2 à 5 s, 1,3 fois plus vite ;
  course et direction gardées du jeu ; bras redressés car le coude est mal repéré) et **main à l'oreille** (de 1,3 à 5,3 s,
  1,3 fois plus vite). Il a demandé les phrases d'une nouvelle célébration **« chut »** (index sur la bouche ; nom proposé
  « Chut » / « Shush », à valider quand la vidéo arrivera) et de l'**index levé** (reformulée).
  Puis les phrases des 3 **gestes de dépit** (mains sur la tête, mains sur le visage, bras ballants), dans `docs/videos-ia.md`.
- **30 décembre, sa remarque importante** : les animations du tireur sont trop minimalistes ; il veut des frappes variées (plat
  du pied, coup de pied…). **Il préfère l'animation et la cohérence des animations au graphisme** : un style rétro de jeu vidéo
  lui va, il le préfère à de la 3D mal faite. Pistes proposées (en attente de son choix) : plusieurs frappes selon le tir
  (plat du pied pour les tirs placés en bas, coup de pied pour les tirs puissants et les lucarnes, panenka au milieu),
  de préférence de vraies captures de mouvement (même base libre que la frappe actuelle) plutôt que des vidéos IA ; et
  essayer un rendu rétro (image pixelisée, couleurs franches) sur la version de test, sans rien refaire, pour comparer.
  **Sa décision (30 décembre)** : d'abord varier les courses d'élan et les frappes (surfaces : coup de pied, intérieur, plat
  du pied ; et du **pointu** pour certains tireurs puissants mais pas précis, « ce serait marrant »), en gardant la 3D actuelle ;
  essais en 2D peut-être plus tard. Rappel : le joueur ne choisit pas la puissance, seulement le côté ; la puissance est une
  note du tireur. Trouvé dans la base libre (Carnegie Mellon) : 5 autres frappes d'un autre joueur (10_01 à 10_06, sauf 10_04),
  toutes du pied droit, **du plat / de l'intérieur du pied** (pied tourné de 60 à 73°), élans courts (10_01, 10_02), moyens
  (10_03, 10_05) et longs (10_06) ; la frappe actuelle (11_01) est plus de face. Pas de frappe du cou-de-pied franche ni de
  pointu dans la base : à faire en retouchant la cheville et le pied sur une capture, ou par vidéo.
  **Règles validées le 30 décembre et codées (version de test)** :
  - **6 élans** (11_01 et les 5 nouvelles frappes, transférées sur le joueur, `joueur.json`) ; chaque tireur garde toujours
    le même, tiré de son nom (`elanDe`). Le pied arrive sur le ballon pour les 6 (vérifié, moins de 12 cm).
  - **Surface de frappe** (`surfaceDe`, même résultat sur les deux téléphones d'un duel) : précis → surtout intérieur du pied
    (enroulé), puissant → surtout coup de pied (plus encore en lucarne), moyen → plat du pied ; puissance 4-5 et précision
    1-2 → pointu 3 fois sur 10 ; vers sa gauche l'intérieur est favorisé, vers sa droite le coup de pied et le plat.
    La jambe tourne (pied ouvert pour le plat et l'intérieur, dans l'axe pour le coup de pied et le pointu) et la cheville
    s'allonge pour le coup de pied (`surfacePied`). **Seule l'image change** : mêmes chances de marquer.
  - **Vol du ballon** selon la surface (`VOL`) : pointu 0,41 s, coup de pied 0,44 s (tendus), intérieur 0,55 s (enroulé :
    part vers la droite et revient), plat 0,6 s (avant : 0,55 s pour tous).
  - **Gauchers** (sa remarque du même jour : « il n'y a pas de gaucher ») : les 6 frappes existent aussi en miroir (clips
    `_G`, pied gauche) ; environ un tireur sur quatre est gaucher, toujours le même (tiré de son nom). Pour lui, le côté
    naturel de l'intérieur du pied est vers sa droite, et l'enroulé part dans l'autre sens.
  - C'était un vocal mal compris : il veut **refaire les plongeons du gardien** (aujourd'hui dessinés dans le code). Phrases
    de 4 vidéos données (ras du sol, mi-hauteur, lucarne, au milieu ; toujours vers sa droite, le jeu fera le miroir), dans
    `docs/videos-ia.md`.
  - **Dépit** : 2 de ses vidéos codées le même jour (version de test) : **mains sur la tête** (de 1,2 à 4,6 s) et **bras
    ballants** (de 1 à 4,2 s), 1,4 fois plus vite (environ 2,4 s au lieu de 1,5 s). La 3e vidéo envoyée était un doublon
    des mains sur la tête. Puis **mains sur le visage** reçue et codée (de 1 à 4,3 s, 1,4 fois plus vite ; coudes avancés et
    mains ramenées au visage, car les coudes étaient mal repérés) : les 3 dépits viennent de ses vidéos.
  - **Plongeon au ras du sol** reçu (vers sa gauche, filmé de face) et codé : bras, jambes, buste et rythme de l'inclinaison
    viennent de la vidéo (de 1,15 à 3,2 s, inclinaison retirée pour avoir les membres dans le repère du corps : `conv6.py`) ;
    miroir pour l'autre côté. **À sa demande, il va plus loin que dans la vidéo** (« il faudra le faire se coucher plus
    loin ») : la distance et la hauteur restent celles du jeu, jusqu'au ballon. Sert pour tous les plongeons pour l'instant
    (y compris lucarne, en attendant ses vidéos mi-hauteur et lucarne) ; au milieu, le saut reste dessiné.
- **31 décembre, écran de match** (sa demande, après essai) : « ça marche plutôt pas mal », mais l'affichage avant le tir est
  trop chargé. **Fiche du gardien retirée** du moment spectacle (on la voit avant le match) ; **fiche du tireur plus discrète**
  (petite, semi-transparente : numéro, « Au tir », nom, précision et puissance en points sur une ligne). **Écran plus haut** :
  barre du haut plus fine, et en 3D la scène prend la hauteur libre de l'écran (de 3/3,7 jusqu'à 3/5,2) ; la caméra élargit
  un peu son angle pour garder toute la cage. Puis, à sa demande, la **consigne** (« À toi de tirer », etc.) passe **en petit sur l'image**, en haut
  (le chrono descend juste en dessous), et l'image gagne la place libérée (jusqu'à 3/5,7).
- **31 décembre : fusionné à sa demande** (« Ok, tu peux fusionner », demande n° 14) : frappes variées, gauchers, dépits et
  plongeon tirés de ses vidéos, écran de match plus haut ; en ligne sur la version officielle.
- **31 décembre, son ressenti** : « c'est correct, mais ça ne me plaît pas » ; il ne prend pas de plaisir à regarder ni à
  jouer, et pour lui **le plus important est que les animations soient plaisantes**. Pas d'effets en plus : un rendu
  **cohérent et correct**, comme les séances de tirs au but des jeux de foot de la PlayStation 2. Mixamo regardé (gratuit,
  permis dans un jeu même vendu, mais redistribuer les fichiers est interdit : souci avec le dépôt public ; à décider).
  **Diagnostic** (tirs enregistrés image par image et mesurés) :
  1. tireur : sur certains buts, à-coup au début de la célébration (il se retourne d'un coup, le corps saute en une image) ;
  2. tireur : après la frappe, ses pieds glissent sur la pelouse pendant environ 0,5 s quand il revient en position (tous les tirs) ;
  3. gardien couché après le plongeon : petit saut du corps toutes les 2,2 s (l'animation de fond « Jump_Start » tourne en boucle) ;
  4. gardien : départ du plongeon brusque (le corps bouge de 25 cm en une image) et pieds qui glissent pendant le pas d'appel ;
  5. mélange de styles (5 sources d'animations différentes) : pas mesurable, mais probablement une grande part du ressenti.
  Caméra : aucun à-coup. Corrections proposées dans cet ordre (1 à 4) ; **il a dit oui**, faites le jour même (version de test) :
  1. retournement d'un coup : venait du fondu entre deux animations (une animation à peine commencée reprenait toute sa place
     pendant une image) et de la caméra qui sautait à sa place de départ ; fondu corrigé, caméra qui glisse, rotation plus lente ;
  2. pieds qui glissent après la frappe : le pied d'appui reste fixé au sol, l'autre fait un vrai petit pas (levé puis reposé) ;
     pendant les courses de célébration, les jambes vont au rythme de sa vraie vitesse (le sprint de l'animation va à 7 m/s) ;
  3. gardien couché qui tressautait : l'appel du plongeon ne tourne plus en boucle ;
  4. départ du plongeon : plus doux, et le corps ne s'enfonce plus de 20 cm dans la pelouse au décollage ;
  en plus : chute à genoux de la glissade et fin du saut de joie progressives (le corps tombait ou remontait en une image).
  Mesuré après : plus aucun saut du corps d'une image à l'autre sur 12 tirs (7 célébrations, arrêts, lucarne).
  Reste : la course des célébrations utilise le sprint ralenti (pas d'animation de petite course dans le jeu) ;
  le mélange des styles (point 5) à rediscuter.
  - **Panenka** : à sa demande, pas tout le temps, seulement pour un tir au milieu, de temps en temps, et avec un risque.
    Comment l'utiliser reste à décider (choix du joueur ou non) ; l'animation se préparera avec sa vidéo (phrase donnée).
- **Choix du porteur du projet (30 décembre)** : à la descente, **retour au budget de la division** (transferts si l'équipe
  coûte trop) ; la coupe s'appelle **« La coupe »** pour l'instant (nom à revoir peut-être). Il trouve 38 % trop élevé pour
  25 crédits contre 35 : il veut des écarts plus marqués. Simulations : renforcer les formules change peu (25 contre 35 :
  35 % « forte », 33 % « très forte », et les tireurs faibles ratent beaucoup plus) ; ce qui égalise, c'est que les deux
  gardiens sont pareils. Proposé : en carrière, **le gardien suit la division** (4 points en 4e, 5 en 3e, 6 en 2e, 7 en
  1re ; Main ferme plafonnée à 5, Déstabilisation à 3), pour le joueur comme pour les clubs → 25 contre 35 : **28 %**,
  20 contre 35 : 19 %, 25 contre 45 : 17 %. Avec en plus les formules « forte » : 26 %.
  **Validé le 30 décembre (« le gardien qui suit la division, tu peux coder »). Codé le 30 décembre (version de test)** :
  - la carrière a **sa propre équipe** (`car.e`), qui part à 19 crédits (Haddad, Mori, Belkir, Lapin, Petric ; Morel dans
    les buts) ; budget de la division (20 / 25 / 30 / 35), bouton « 🔄 Transferts » sur l'écran de la carrière ; trop cher
    pour la division (après une descente) : il faut un transfert avant de jouer. L'équipe habituelle (contre l'ordi, duels)
    ne change pas (`horsCarriere`, `ecrireMoi`) ;
  - **le gardien suit la division** (`gardienDiv`) : 4 / 5 / 6 / 7 points, le style garde son penchant (en 1re division,
    le mur et l'équilibré sont tous deux à 5 + 2) ; les trois styles restent équilibrés à chaque division (écart ≤ 0,1 but) ;
  - les clubs ont un budget de −3 à +3 autour de celui de leur division (`ecartClub`) ;
  - **La coupe** : 32 équipes tirées au sort chaque saison, 5 tours après les journées 1, 2, 4, 5 et 7 ; trophée 🥇 ; Une
    spéciale « [E] REMPORTE LA COUPE ! » (**textes validés le 30 décembre**). **Fusionné le 30 décembre** (avec les notes des joueurs, le duel en direct et le retrait des
    pourcentages) : version officielle. Les saisons commencées avant n'ont pas de coupe (elle arrive à
    la saison suivante).

## Premium et publicité (réflexion du 17 décembre, rien de codé, aucun détail commercial ici)
- Envie du porteur du projet : contrairement à HandSlam (appli passion), essayer une **formule premium** et peut-être
  monétiser ce jeu. **Jamais de pub qui interrompt le jeu** (rédhibitoire pour toutes ses applis).
- **Premium = personnalisation seulement, jamais d'avantage pour gagner** (le bluff reste à armes égales) : cérémonie
  d'entrée des joueurs (tunnel, chanson d'entrée), chants de supporters, banderoles et tifos au nom de l'équipe, avec son
  logo. Points d'attention : chants et musiques 100 % inventés (droits) ; logo **à composer** (emblèmes, formes, couleurs,
  comme le blason des cercles), pas d'image envoyée par le joueur (modération, logos de vrais clubs) ; sur le Play Store,
  achats obligatoirement par le paiement de Google (à ajouter à l'appli Android) ; démarches et statut : de son côté.
- **Pub dans le décor, sans rien couper** : panneaux derrière les buts, nom du stade (naming), encart sur la fiche
  d'avant-match ou d'après-match, encart dans la Une (elle se partage). Les régies automatiques rapportent très peu à
  petite échelle et ne remplissent pas des panneaux dans une scène 3D ; le plus réaliste : des **sponsors en direct**.
  Le jour où il y a de vraies pubs : cocher « contient des annonces » sur la fiche du Play Store.
- **Validé le 17 décembre : des fausses marques inventées (drôles) sur les panneaux**, pour l'ambiance et pour préparer
  les emplacements à de vraies pubs. Et **de la pub pour HandSlam** (son autre appli) sur les panneaux et dans un encart.
  Noms des fausses marques à proposer en français et en anglais, à valider avant de coder.
- Ordre conseillé : d'abord un jeu gratuit qui plaît et des joueurs, puis le premium (personnalisation), puis les sponsors.
  La cérémonie, les tifos et les panneaux peuvent être construits en version gratuite de base ; le premium ajoute des choix.

## Idées pour plus tard (rien de décidé)
- Le gardien qui « bluffe » (se déplace avant le tir), le tireur qui hésite dans l'élan.
- Une 4e et 5e zone (haut / bas) pour les joueurs confirmés, ou une jauge de puissance (trop fort = au-dessus).
- Des maillots à débloquer en gagnant (motifs rares), des chaussures, des gants de gardien, des stades (de nuit, sous la
  neige, sur la plage) ; toujours de l'apparence, jamais d'avantage pour gagner.
- Un petit championnat entre amis (classement des victoires), un tournoi à 8.
- Commentaires et chants de supporters (sur le modèle des voix de HandSlam).
