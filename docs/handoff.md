# Handoff — claude/marge (12/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `9ffe62b` (parent de ce commit), égale à `origin/claude/marge`, arbre propre ; PR brouillon #537.
>
> **Batteries** sur une copie isolée de `704c888`, sous `LC_ALL=C.UTF-8`, mesurées par `audit` à P5. `9ffe62b` ne change que `docs/feuille-de-route.md`. Non relancées par la session.
> - unitaires : 7223 tests, 0 échec ;
> - reproductibilité : 870 tests, 0 échec, 12 échecs attendus ;
> - concordance `--strict` : 962 tests, 0 échec, 51 échecs attendus.
>
> Contrôles de `tests/controles/` (dont `locale_c.R`, `graphe_modules.R`, `identite_batteries.R`, `messages_refus.R`) : OK.
>
> **CI** :
> - `704c888` : six contrôles `success`, « Batteries (R 4.3.3, C.UTF-8) » encore en cours à la poussée de `9ffe62b` (`gh api …/commits/704c888/check-runs`) ;
> - `9ffe62b` : pas encore lancée à la rédaction. La CI du commit de ce handoff fait foi.

## 1. Suite prévue

Les étapes P1 à P5 de la correction de forme (M930) sont faites. La consignation est au § 1.62 de `docs/feuille-de-route.md`, ligne « 12/12/2026, tête `704c888` ». Verdict de P5 : **« prêt pour (R) »**.

**Prochaine action** : obtenir les réponses du mainteneur aux trois questions du § 3, puis lancer (R). Selon les réponses, la suite est :
- un commit `moteur:` (circuit 1 : `coder-approfondi`, puis `audit` léger, puis `actuary`) pour Q1, N1 ou la mention ;
- puis (R) : plans définitifs de R25 à R27 par `actuary-approfondi` (taux de R26 à fixer) ;
- remesure du mode `b59` de `tests/mesures/regle_absolue_permutation.R` sur ces plans ;
- lignes R25 et R26 de `CONSTATS_HORS_PLATEFORME` établies par cette remesure ;
- **arrêt au visa du mainteneur** (M929), puis régénération sur la CI et annotation de l'ADR 0009 par `architect`.

Ensuite : (5) `docwriter`, (6) revue finale complète, (7) consignation de fin, handoff, sortie du brouillon (`docs/feuille-de-route.md`, § 1.62, ordre des étapes).

## 2. En cours, et pourquoi

Rien de non commité. Points qui ne sont écrits nulle part ailleurs :

- **Plans de mesure provisoires de P4** : ils sont embarqués dans le mode `b59`. Ce sont les plans de (A), avec les paramètres renommés par P1. Toute classe fixée par P4 est un constat sur ces plans, hors plateforme de référence (LAPACK 3.12). Si les plans définitifs diffèrent, il faut remesurer avant de créer les références : le mode `b59` tourne en 3 minutes environ.
- **Conditions de remesure posées par `actuary`** (commentaires de `tests/reference/outils_reference.R`) :
  - espérances après la marge : à remesurer si un q′ < 1 est plus proche de 1 que 1 − q′ = 2,9e-3 ;
  - écarts de la marge : à remesurer si |k − 1| < 0,1 ;
  - `esperance_vie_abregee_avant` : marge de 14,4 seulement, à surveiller.
- **Garde exacte `garde_qx_imprimes()`** : la branche « lecture fermee » du décompte `n_imp` (`tests/test_reproductibilite.R`) ne sera exercée qu'avec R27. Elle donne 1324 lignes sur le plan provisoire. Aucun axe « année » n'est exercé : une table de ce type ferait échouer la garde bruyamment.
- **Observation d'`actuary`**, toujours non instruite : sous la lecture `imprimee`, `dernier_age_valeur` de `facteurs` reçoit `L`, alors que le commentaire de `facteurs_ligne()` dit « premier âge sans q_x ».
- **TeX Live** n'est pas installé dans ce conteneur. Il faut l'installer avant (5) (paquets : `docs/latex/CONVENTIONS.md`, § 6).
- **Fichiers hors dépôt**, perdus avec le conteneur :
  - `/tmp/claude-0/s/991722556247/scratchpad/` : `p4/` (sorties du mode `b59`, journaux), `p5/w/` (scripts de (A) adaptés à la tête : `t*.R`, `diffA.R`, `homo.R`, `tol.R`), `audit_rep*/` (mutants de la garde) ;
  - `/tmp/claude-0/s/250449320234/scratchpad/audA/` : scripts d'origine de (A).

## 3. En attente du mainteneur

Trois questions à trancher **avant (R)**, car R26 et la régénération de R21 figeraient la structure :

- **Q1**, grandeur `facteur` de `STATUTS_MARGE` (`R/fermeture.R:4119`, test M14 de `tests/unitaires/test_marge.R`) :
  - (a) la renommer en `facteur_marge`, comme les autres grandeurs de statut qui portent le nom de leur colonne. Option recommandée par `actuary` ;
  - (b) la garder, en l'écrivant au point 16 de l'ADR 0024 : la ligne nomme k, à la fois paramètre et colonne.
- **N1**, mineur de P5 : homonymies de colonnes hors clé entre l'élément global et l'élément par âge de l'effet de structure. Les colonnes `transition, taux, effectif_hommes, effectif_femmes, rapport` sont dans `effet_structure_valeur` et `_ages`, et `evenements, attendus_*, rapport_attendus, etat` dans `effet_structure_attendus` et `_ages` (`R/fermeture.R:3664`, `:3674`, `:3721-3744`). La jointure naturelle donne 0 ligne. Options :
  - renommer les colonnes du global ;
  - borner la règle d'homonymie de l'annotation de l'ADR 0009 (note (i) pour (R)) aux colonnes de clé.

  À trancher par `architect` avec l'avis d'`actuary`.
- **Mention `table_apres_marge`** (`R/rapport.R:2936`), mineur de l'audit de P2 : la prose dit « échelle, facteur, provenance… », alors que `CONTEXT.md` (M931) déconseille « facteur » seul. La corriger change le texte de la mention, ce qui demande le visa d'`actuary`. La même liste figure dans `CONTEXT.md`.
- **Toujours ouverts** depuis le handoff `70ffd25` :
  - visa des références à (R) (M929) ;
  - issue proposée par `actuary` sur la pente négative Coale-Kisker (§ 3 de la feuille de route, bloc « B59, #529 ») ;
  - issue à rédiger sur le relevé figé de la couche texte des extraits du JOUE ;
  - question (Q2) de l'ADR 0024 (`AGE_ABERRANT`) ;
  - lieu hétérogène des statuts (hors B59, M933) ;
  - questions sur les textes de #530 à porter avant (5).

## 4. Renvois

- **PR #537** (corps, escalades).
- **Commits de cette session** :

  | Commit | Étape | Issue | Contenu |
  |---|---|---|---|
  | `d29ab84` | P2 | #530 | `facteur_marge` |
  | `c4123a2` | P3 | #485 | `structure_provenance`, MD5 des mentions |
  | `704c888` | P4 | — | 65 classes, garde exacte |
  | `9ffe62b` | consignation | — | — |

  Les messages portent les tableaux avant / après et les surfaces d'impact documentaire pour (5).
- **Feuille de route** :
  - § 1.62 : ligne « tête `704c888` », dépendances, notes pour (R) (i) à (iv), dont (ii) et (iii) tranchées par P4 ;
  - § 4 : M930 à M936, prochain numéro libre **M937**.
- **ADR** :
  - 0024, annotations du 12/12/2026 ;
  - 0009 : annotation à faire à (R), avec la règle d'homonymie, les 65 classes, la garde exacte et la règle absolue à échelle nulle (avis d'`actuary`, question 3 de P4).

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` (d'office, circuit 1) pour le commit qui suivra les réponses à Q1, N1 et sur la mention ; `audit` léger ; `actuary` pour le visa.
- `architect` (avec `actuary`) pour N1 si la règle de l'ADR 0009 est bornée.
- `actuary-approfondi` pour les plans définitifs de R25 à R27 ; `coder-approfondi` pour la remesure du mode `b59` ; `architect` pour l'annotation de l'ADR 0009.
- Fable : 2 consultations sur 3 consommées pour B59 ; aucune dans cette session.
