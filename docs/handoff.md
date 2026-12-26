# Handoff — claude/refus-donnees-suites (26/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `ebc1513`. CI entièrement verte à `7ecc66b` (tout le code de la branche). Depuis : documentation et tests seulement (`82ab553`, `9ab129b`, `ebc1513`). À `9ab129b`, la CI était en cours quand la poussée du présent commit l'a annulée ; les trois fichiers de tests modifiés y passent en C.UTF-8 et en C (317 tests, 0 échec, *rapporté*). Concordance `--strict` à `ebc1513` : 909 tests, 0 échec, 0 échec attendu. La CI qui fait foi est celle du présent commit.

## 1. Suite prévue

B74 est terminée : #630, #569, #576, #634 et #631 sont codées, documentées et revues. La PR #639 attend la fusion par le mainteneur (commit de fusion). Première action après la fusion :

1. vérifier que les cinq issues sont fermées ;
2. point d'étape par `architect-approfondi`, premier commit de la branche suivante (M688). `claude/bootstrap` est prévue (feuille de route, § 2) ; sa création demande l'accord du mainteneur.

## 2. En cours, et pourquoi

Rien d'engagé. À savoir pour la suite :

- **Avant le plan de `claude/bootstrap`** : lire l'issue B proposée ci-dessous et #640 ; l'unité tirée est la tête, et les deux la touchent.
- **Mutations dès l'audit léger** : la revue finale a trouvé huit règles justes sans test que les audits légers n'avaient pas vues. La demande est à examiner au point d'étape.
- **Conteneur** : un seul processeur ; TeX y a été installé par `apt-get` (paquets de `docs/latex/CONVENTIONS.md`, § 6), à refaire dans un conteneur neuf. `absence_java.R` n'y conclut pas (le proxy refuse `packagemanager.posit.co`) : la lire sur la CI.

## 3. En attente du mainteneur

- **Fusion de la PR #639.**
- **Issue A**, à créer ou non (`bug`) : attribut étranger sur quatre âges d'ajustement de l'étape `fermeture`, admis par `valider_plan()`, erreur de programmation à l'empreinte.
- **Issue B**, à créer ou non (`enhancement`) : identifiant à caractère de commande ou à espace de bord, tête comptée deux fois sans signal.
- **Extension de #640** à l'unité tête (commentaire et titre). Piste d'`actuary` : déclarer indéterminée une tête touchée si une ligne exclue hors de l'ensemble réintégré atteste un décès antérieur à l'observation réintégrée ; le cas inverse reste à spécifier.
- **ADR 0027, point 2.2** : précision proposée pour les grandeurs pondérées dérivées (mention du 26/12/2026).
- **Pièces à fournir si possible** (report) : Fay et Feuer (1997), Fay (1999), Tiwari, Li et Zou ; notice ACPR du 01/12/2023.
- Prochain numéro de décision libre : M1228.

Corps des propositions A, B et #640 : feuille de route, § 3, « Fin de B74 ». `actuary` et `architect` recommandent les trois.

## 4. Renvois

- **PR #639** : effet sur les résultats, escalades, bilans du journal.
- **Consignation de fin** : `docs/feuille-de-route.md`, § 1.77 (étapes, critères, écarts au plan, calibration).
- **Spécification** : `docs/recherche/2026-12-25-b74-specification-actuary.md` ; son § 9 l'emporte.
- **ADR** 0007, 0016 et 0027 : mentions du 26/12/2026.
- **Code** : #630, `82f2ac5` et `b9538f3` ; #569, `33c5170` ; #576, `2d95127` ; #634, `3e37418` ; #631, `3b39526`.
- **Handoff précédent** : `4434870`.

## 5. Skills, agents et workflows suggérés

- Point d'étape et plan de la branche suivante : `architect-approfondi`.
- Issue B et #640, si elles sont retenues : `actuary-approfondi` spécifie d'abord, puis circuit 1.
- Issue A, si elle est retenue : circuit 3 (`coder`, puis `audit`).
