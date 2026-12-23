---
status: accepted
date: 2026-12-05
---

# Handoff dans le fichier unique `docs/handoff.md`, porté par un commit qui ne contient que lui, dernier de la branche de travail, exigé à jour avant la sortie du brouillon

*Rédigé par `architect` (fiche de base) le 05/12/2026, dans la branche de travail `claude/lissage-quadratique-statuts` (B49, PR #463), sur l'arbre de travail à `97b16cd`. Décision du mainteneur du 05/12/2026 (**M726**), rapportée par la session principale : les douze écarts entre la règle de ce dépôt et celle du dépôt modèle public `Gerard-Garey/Modele_vibe_code` (ADR 0004 de ce dépôt modèle, fusion `f77ba92` du 05/12/2026, PR #10 `claude/handoff-fichier`) ont tous été approuvés. Numéros de ligne relevés à `97b16cd` ; le nom de l'objet (puce, règle, section) fait foi (M77, (b)).*

*Organisation du travail seulement : aucun effet sur les résultats.*

## Contexte

1. **Règle du 03/12/2026, sans ADR.** Le mainteneur a remplacé le handoff en commentaire de PR (règle introduite par `0c344e2`, B23, sans numéro M ; SHA hors de l'historique superficiel de la session, cité d'après M677) par un fichier `docs/handoff.md` : décision **M677** (`docs/feuille-de-route.md`, § 4), portée par la puce « Handoff en fichier `docs/handoff.md` » de `CLAUDE.md`, « Git et GitHub » (commit `4b10107`, PR #441, fusion `589981d` ; phrase du conflit à la fusion de `main` : `b979795`, D1 (b) du point d'étape après B46). M677 précise : « aucun ADR créé, aucune annotation des ADR 0001 et 0013, aucune ligne dans `docs/agents/` ». Cette règle laissait ouverts plusieurs points que l'usage a montrés :
   - le handoff « peut accompagner le dernier commit, sans commit propre ni domaine distinct » : la consignation `ab8cb3e` de B49 porte à la fois `docs/feuille-de-route.md` et `docs/handoff.md` (mesure : `bash .claude/outils/controle_handoff.sh ab8cb3e`, statut 1, « il touche d'autres chemins que docs/handoff.md : M docs/feuille-de-route.md ») ; le handoff de B48 était, lui, un commit seul (`b6e1330`, statut 0 au même script) ;
   - rien ne dit qu'un handoff doive être le **dernier** commit avant la fusion : un commit postérieur peut laisser à `main` un handoff qui ne décrit pas sa tête ;
   - le handoff est admis sur une branche de correctif rapide, ce qui contredit la condition « un seul domaine de commit » quand le correctif n'est pas `docs:` ;
   - aucune trame : le contenu varie d'une branche à l'autre (le handoff de B48 reproduit le bilan du journal, que le § 7 de `docs/agents/routage.md` place dans la PR) ;
   - « une session qui reprend le lit là avant tout » : lecture à chaque démarrage.
2. **Le dépôt modèle a tranché ces points** le 05/12/2026 (ADR 0004 du modèle, quinze questions posées en entretien au mainteneur, skill `grilling` du plugin `mattpocock-skills`), avec un script de contrôle (`.claude/outils/controle_handoff.sh`), une case du modèle de PR et un document d'étapes (`docs/agents/handoff.md`). Le mainteneur a demandé d'aligner ce dépôt sur le modèle (tâche ajoutée au périmètre de B49 le 05/12/2026, hors issue ; `docs/feuille-de-route.md`, § 1.52, étape (7′)).
3. **Skill `/handoff` du plugin.** Il écrit dans le répertoire temporaire du système (ADR 0004 du modèle, contexte) : sans règle du dépôt, `/handoff` et « rédige le handoff » auraient deux destinations.

## Décision

Arrêtée par le mainteneur le 05/12/2026 (M726), sur la liste de douze écarts présentée par la session ; elle remplace la puce « Handoff en fichier `docs/handoff.md` » de `CLAUDE.md` (M677) par la puce « Handoff dans `docs/handoff.md` » (`CLAUDE.md:33` à `97b16cd`). Les points 1 à 13 reprennent ceux de l'ADR 0004 du modèle, adaptés au dépôt ; les points 14 et 15 sont propres à ce dépôt et gardés de M677. Entre crochets, l'écart de M726 dont le point procède.

1. **Fichier** : le handoff est le fichier unique `docs/handoff.md` de la branche de travail, réécrit en entier à chaque passation ; les précédents se lisent dans l'historique git. Il n'est jamais supprimé et arrive dans `main` à la fusion. (Inchangé depuis M677.)
2. **« Rédige le handoff »** : la session termine les tâches que le mainteneur a autorisées, puis rédige ; si une tâche bute sur un point de décision (visa, question de fond, batterie en échec qu'elle ne sait pas corriger), elle s'arrête là et rédige quand même le handoff, qui dit ce qui reste et pourquoi. Le sens change par rapport à M677 (« arrêter le travail, rédiger ») [écart 8 : étapes « Écrire » de `docs/agents/handoff.md`].
3. **Commit** : un commit de domaine `docs:` qui ne contient que `docs/handoff.md`, le dernier de la session, poussé ; la réponse de la session donne le chemin et le SHA [écart 1]. Le handoff n'accompagne plus un autre commit.
4. **Fin de branche de travail** : la session rédige un handoff d'office ; en cours de branche, seulement sur demande. (Inchangé depuis M677.)
5. **Verrou** : la PR de la branche de travail ne sort pas du brouillon tant que le dernier commit de la branche n'est pas celui du handoff. Tout commit postérieur (correction après revue, fusion de `main`, régénération de référence) le périme et oblige à le réécrire avant la sortie du brouillon, ou, si la PR est déjà sortie, avant de rendre la main pour la fusion. La règle 10 de `CLAUDE.md` le rappelle : le handoff de fin de branche vient après la revue finale complète et ses corrections, en dernier commit [écart 2].
6. **Contrôle du verrou** : `.claude/outils/controle_handoff.sh`, copié tel quel du modèle (fichiers identiques, `diff` vide, mode 100755), vérifie que le commit désigné (par défaut `HEAD`) n'est pas une fusion, ne touche que `docs/handoff.md` et le laisse non vide ; la session le lance sur `origin/<branche>` avant la sortie du brouillon et cite sa sortie. Le modèle de PR gagne la case « Handoff à jour ». Pas de job de CI [écart 3].
7. **Sortie du brouillon** : par la session, une fois la CI verte constatée sur le commit du handoff (les quatre jobs de `.github/workflows/ci.yml`) ; elle rend ensuite la main au mainteneur pour la fusion [écart 10].
8. **Correctifs rapides** : aucun `docs/handoff.md` sur une branche de correctif rapide, ni d'office ni sur demande ; le corps de la PR du correctif en tient lieu. Si le mainteneur demande un handoff à ce moment, la session demande où le déposer [écart 4]. Remplace « (ou dans la branche du correctif rapide en cours) » de M677.
9. **Sans branche de travail ouverte** : en lecture, le handoff de `main` fait foi ; en écriture, la session demande au mainteneur où le déposer et n'écrit rien (aucun push direct sur `main`) [écart 5].
10. **Lecture** : seulement sur demande du mainteneur (« lis le handoff »), pas à chaque démarrage ; à la tête de la branche de travail ; la session signale les commits faits après lui [écart 6]. Remplace « une session qui reprend le lit là avant tout » de M677. Une PR de branche de travail sortie du brouillon et pas encore fusionnée reste, pour le handoff, la branche de travail : il se lit à sa tête et s'y réécrit après tout nouveau commit ; le point 9 ne vise que l'absence de toute PR de branche de travail ouverte, en brouillon ou non [écart 7 ; annotation du 05/12/2026 de l'ADR 0004 du modèle].
11. **Contenu** : en-tête (branche, date, cours ou fin de branche, « Rédigé par la session principale (IA) », état mesuré : tête, batteries, CI) et cinq rubriques — (1) Suite prévue ; (2) En cours, et pourquoi ; (3) En attente du mainteneur ; (4) Renvois ; (5) Skills, agents et workflows suggérés ; règles : renvoyer plutôt que recopier, « mesuré » ou « supposé », aucun secret ni donnée personnelle, court et lisible à froid [écart 8].
12. **Où vit la trame** : `CLAUDE.md` porte la règle et renvoie à `docs/agents/handoff.md` (quand, écrire, sortir du brouillon, lire, trame, règles de rédaction), adapté au dépôt (consignation de fin d'`architect` avant le handoff, commandes `gh api` du dépôt, règle de conflit du point 14) [écart 8].
13. **Skill `/handoff` du plugin** : dans ce dépôt, il vaut « rédige le handoff » ; la destination est `docs/handoff.md`, les principes de contenu du skill restent [écart 9].
14. **Conflit à la fusion de `main`** (gardé de M677, `b979795`) : un conflit sur `docs/handoff.md` à la fusion de `main` dans une branche se résout en gardant la version de la branche qui reçoit `main` ; le handoff fusionné reste lisible dans l'historique git. La fusion est un commit postérieur au handoff : point 5.
15. **Handoffs antérieurs** (gardé de M677) : les handoffs déposés en commentaire de PR avant le 03/12/2026, dont ceux que citent les ADR 0007, 0009, 0011 et 0018, restent cités tels quels.

Le vocabulaire est fixé par l'entrée « Handoff » de `CONTEXT.md` [écart 11] ; le présent ADR est l'écart 12.

## Options écartées

Les raisons sont celles que consigne l'ADR 0004 du modèle (« sans raison consignée » quand il n'en note aucune) ; une remarque propre à ce dépôt est signalée comme telle.

- **Commentaire de PR** (règle antérieure à M677) : déjà écarté par M677 ; motif du mainteneur au modèle : une session qui reprend n'a qu'à se placer sur la branche de travail et lire un fichier de `docs/`.
- **Un fichier par branche, ou un fichier daté par handoff** : la session devrait chercher le bon ; un chemin fixe se lit sans recherche.
- **Handoff joint au dernier commit de tâche** (permis par M677) : il serait écrit avant que l'état final existe, ne pourrait citer ni le SHA ni les batteries mesurées dessus, et se mêlerait à un commit qui peut porter un tableau avant / après. *Remarque propre à ce dépôt* : c'est le cas de `ab8cb3e` (contexte, point 1).
- **« À jour » = un handoff de fin de branche existe**, sans exiger qu'il soit le dernier commit : le handoff pourrait être en retard sur la tête reçue par `main`.
- **Handoff sur une branche de correctif rapide, même sur demande** (permis par M677) : conflit possible sur le fichier quand `main` est fusionnée dans la branche de travail, et exception à « un seul domaine de commit ».
- **Branche dédiée au handoff quand aucune branche de travail n'est ouverte** : sans raison consignée au modèle. *Remarque propre à ce dépôt* : cohérent avec M688 (pas de branche dédiée au point d'étape) et avec l'interdiction du push direct sur `main`.
- **Lecture à chaque démarrage de session** (M677) : le handoff serait lu même quand il ne sert pas.
- **Contenu en cinq rubriques de compte rendu** (État, Fait, Reste à faire, Points ouverts, Escalades) : « Fait » et « Escalades » doublent les commits et la PR (ici, le § 7 de `docs/agents/routage.md` place les escalades au corps de la PR).
- **Trame du skill telle quelle** : elle n'a pas de rubrique « En attente du mainteneur ». **Contenu libre** (de fait, M677) : sans raison consignée au modèle.
- **Job de CI pour le verrou** : au modèle, la CI ne distingue pas une branche de travail d'un correctif rapide (aucune convention de nom) et échouerait à chaque commit de cours de branche. *Remarque propre à ce dépôt* : la seconde raison vaut telle quelle (la CI tourne à chaque poussée sur la PR, `.github/workflows/ci.yml`, déclencheur `pull_request`) ; la première est affaiblie, `.claude/outils/branche_de_travail.sh` identifiant la branche de travail par sa PR brouillon, mais un job limité à la sortie du brouillon ne serait un contrôle requis du ruleset qu'en échouant aussi, ou en se déclarant sans objet, sur les PR de correctif rapide : piste non instruite, à rouvrir par une issue si le verrou est enfreint.
- **Case de PR seule, sans script** : contraire au principe 7 des workflows (`CLAUDE.md` : « tout contrôle mécanique est un script »).
- **Trame entière dans `CLAUDE.md`** : elle serait chargée à chaque session.
- **Skill de projet** : un mécanisme de plus, et un nom en collision avec `/handoff` du plugin.
- **Deux usages distincts** (`docs/handoff.md` pour « rédige le handoff », répertoire temporaire pour `/handoff`) : risque de confusion.
- **Sortie du brouillon par le mainteneur** : sans raison consignée au modèle.
- **Abandonner la règle de conflit du point 14** (alignement intégral sur le modèle, qui n'en a pas) : gardée par M726. *Remarque propre à ce dépôt* : avec le point 8, elle ne sert plus qu'en vague (ADR 0013), où chaque branche porte son propre `docs/handoff.md`.

Sans objet ici : le **gabarit vide à `docs/handoff.md`** et l'étape du README « Démarrer un projet à partir du modèle » (propres au dépôt modèle).

## Conséquences

- **Fichiers** :
  - `CLAUDE.md` : puce « Handoff en fichier `docs/handoff.md` » (M677) remplacée par « Handoff dans `docs/handoff.md` » ; règle 10 : handoff de fin de branche après la revue finale et ses corrections, en dernier commit (commit `b069834`, session) ;
  - `docs/agents/handoff.md` (nouveau, `b069834`) : quand, écrire, sortir du brouillon, lire, trame, règles de rédaction ;
  - `.claude/outils/controle_handoff.sh` (nouveau, `b069834`), copie du modèle ;
  - `.github/pull_request_template.md` : case « Handoff à jour » (`97b16cd`) ;
  - `CONTEXT.md` : entrée « Handoff » ; `docs/feuille-de-route.md` : M726, étape (7′) du § 1.52 (commit `docs:` qui porte le présent ADR).
- **Aucune fiche d'agent, aucun workflow, aucun job de CI, aucune ligne de `README.md` ni de `docs/agents/routage.md` modifiés** : aucun d'eux ne mentionnait le handoff (`grep -rn -i handoff README.md .claude/agents .claude/workflows docs/agents/routage.md`, sortie vide à `97b16cd`). Les ADR 0001 et 0013 ne sont pas annotés : la règle ne touche ni le routage ni les bornes d'une vague, et le point 14 couvre la fusion de `main` en vague.
- **Effet sur les résultats** : aucun (organisation du travail seulement ; ni `R/`, ni `tests/`, ni `inst/`).
- **Relevé par `architect`, à la rédaction** :
  - la tête citée dans l'en-tête du handoff est le parent du commit qui le porte (un fichier ne peut contenir le SHA de son propre commit) ; le SHA du commit du handoff est celui que donne la réponse de la session (point 3) ;
  - la CI de cette tête est souvent encore en cours à la rédaction, et la poussée du handoff l'annule (`.github/workflows/ci.yml`, `concurrency`, `cancel-in-progress: true`, lignes 18-20 à `97b16cd`) : la CI qui fait foi pour la sortie du brouillon est celle du commit du handoff (point 7) ;
  - `docs/handoff.md` est écrit par la session principale et n'est pas de la documentation de fond : la règle 9 (passage unique de `docwriter`) et la troisième condition du correctif rapide sont inchangées ;
  - le script lit l'historique : dans un clone superficiel dont le commit contrôlé est le bord, il sort au statut 2 (« controle impossible ») ; le clone de la session du 05/12/2026 est superficiel (`git rev-parse --is-shallow-repository` : `true`), ce qui n'a pas gêné le contrôle de `HEAD`, `b6e1330` et `ab8cb3e` (statuts 1, 0, 1).
- **Ce que l'ADR ne règle pas** :
  - **verrou non imposé par la machine** : ni la CI ni le ruleset de `main` ne l'imposent (point 6) ; il repose sur la session, par le script et la case du modèle de PR ;
  - **contrôle de forme seulement** : le script établit que le dernier commit ne touche que `docs/handoff.md` ; il ne dit ni si ce handoff est de fin de branche, ni si son contenu est exact ;
  - **dérive par rapport au modèle** : le script est une copie ; une évolution au modèle ne se propage pas d'elle-même (alignement à la main, sur décision du mainteneur).
- **Première application** : le handoff de fin de B49, après l'étape (7′) du § 1.52 (`docs/feuille-de-route.md`).

Issues : aucune (tâche ajoutée au périmètre de B49 par le mainteneur le 05/12/2026, hors issue ; M726).

**Annotation du 2026-12-22** (ADR 0026, revue de version) : le point 7 est complété. L'événement `ready_for_review` ajouté à la CI la relance à la sortie du brouillon ; la session attend ce second passage vert avant de rendre la main, pour toute branche de travail (`docs/agents/handoff.md`, « Sortir du brouillon », étape 5).
