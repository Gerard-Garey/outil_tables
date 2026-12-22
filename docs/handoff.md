# Handoff — claude/table-reference-refus (22/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `9750ffe`, arbre propre, tout est poussé. Batteries sur cette tête (C.UTF-8, clone local) : unitaires 7810/0, reproductibilité 1042/0, concordance `--strict` 851/0, sans échec attendu. CI : verte (sept contrôles) sur `f440874` ; sur `9750ffe`, quatre contrôles verts et les deux batteries en cours au relevé, annulées par la poussée du présent handoff.

## 1. Suite prévue

Finir B71 (PR #624, brouillon), selon le § 1.74 de `docs/feuille-de-route.md`. Faites : étapes (0) à (0″), (1) #281 (`f440874`), (2) #398 (`9750ffe`).

**Première action** : étape (3), #280, par `coder` (circuit 3) ; spécification au commentaire 7967853235 de la PR, § 3.2. Puis (4) #417, (5) #620, (6) documentation, (7) revue finale, (8) consignation, (9) handoff et sortie du brouillon.

## 2. En cours, et pourquoi

**#280 : code écrit, arrêté avant vérification et audit, non commité** ; perdu avec le conteneur. Pour le refaire, dans `table_reference()` (`R/donnees.R:3729` et suivantes) :
- fonction locale `hors_entiers <- function(v) is.double(v) && any(abs(v) > .Machine$integer.max)`, appelée **après** le test `anyNA()` pour `age`, `annee` et `generation` (qui a déjà la borne en ligne : la remplacer) ;
- texte final « Après #280 » de la spécification ; il change aussi le texte attendu des tests #356 et #398 ;
- tests : bornes admises et refusées des deux côtés, aucun avertissement R.

**#417 : avis de forme (0″), part que l'ADR 0015 ne porte pas** (annotation du 22/12/2026, `4d1437f`, pour le reste) :
- `etat_chaines(x)`, dans `R/outils.R` après `vers_utf8_locale()`, rend `list(motif, lignes, utf8)` ; ordre obligatoire : `chaine_codage_bytes`, `chaine_codage_indetermine`, puis conversion, puis `chaine_non_utf8` ; les `NA` passent ;
- `octets_chaines()` (`R/rapport.R:168`) garde ses trois `refuser()` distincts, puis prend `utf8` ;
- appels dans `table_reference()` : `nom` avant `nom_cite <- citer(nom)` ; `source` après son refus `bytes` ; `parametres` après G1 à G3, un appel par élément, sur `c(names(parametres)[i], names(v), if (is.character(v)) unname(v))` ;
- commentaires à revoir : `R/outils.R` (en-tête), `R/donnees.R` (G1 à G3), `R/simulation.R` (`table_gompertz_makeham()`), `test_tables_reference.R`, `locale_c.R`, `locale_latin1.R` ;
- la concordance échoue tant que `etat_chaines()` manque au catalogue `fonctions-outils` de `docs/latex/` : commit `docs:` minimal, poussé avec le commit (4) ;
- pour l'étape (8) : mention d'une ligne dans l'ADR 0007, annotation du 05/11/2026, (g).

**#620** : critère décidé (M1174) ; circuit 1, donc `coder-approfondi`.

**Façon de faire de cette session** : l'issue finie est mise dans l'index, copiée par `git checkout-index` pour `audit` et `actuary`, pendant que `coder` commence la suivante sans toucher à l'index. Les batteries indépendantes se lancent ensemble.

## 3. En attente du mainteneur

- **Rien ne bloque B71.**
- **Au prochain point d'étape** : report après la v1 de #399 et de la méthode 4 (M1171). `actuary` et `regulatory` les jugent acceptables sous conditions (commentaires 7967853606 et 7967853980 de la PR) ; E2.12 contredit E1.4 et E2.13, à trancher même sans report. Aucun report n'est décidé.
- **Issue proposée, non créée** : mentions manquantes du rapport figé (biais de l'exclusion des têtes multi-segments ; table du moment sans évolution future) ; texte au § 4 de l'avis de `regulatory`.
- **À l'ouverture de `claude/ponderation-montants`** : Q1 à Q4 de la spécification de #623 (commentaire 7967852906 de l'issue).
- **Pièces à fournir si possible** : notice ACPR du 01/12/2023 ; orientation 25 révisée de l'EIOPA ; Fay et Feuer (1997), Dobson (1991), « Variance for Amount-Based Observed Rates » (SOA).
- Prochain numéro de décision libre : M1176.

## 4. Renvois

- **PR #624** : changements par commit, consultations, bilan du journal de cette session, spécification et avis en commentaires.
- **Décisions** : M1166 à M1175, `docs/feuille-de-route.md`, § 4. M1170 : la règle actuelle des branches de suites est gardée, contre la recommandation.
- **V1** : dix branches requises, dont huit de code ; 17 à 21 en estimation (« État du jalon v1 », § 2).
- **À consigner en (8)** : étapes (1) et (2), que la feuille de route donne encore comme en cours ou à faire.
- **Documentation à reprendre en (6)** : surface d'impact au message de chaque commit `moteur:`.
- **Handoff précédent** : `c2f11e4`.

## 5. Skills, agents et workflows suggérés

- `coder` pour #280 et #417, `coder-approfondi` pour #620 ; après chaque issue, `audit` léger et visa d'`actuary`.
- `docwriter` une seule fois, en (6), puis `actuary-approfondi` sur le diff.
- En (7) : `audit` (effort `high`) et `/code-review` ; en (8) : `architect-approfondi`.
- Fable : 0/3 pour B71. Bilan du journal : propre à chaque conteneur ; ajouter celui de la prochaine session à la PR, sans remplacer celui-ci.
