# Handoff — claude/stocks-suites (22/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `e09672c`, arbre propre. Batteries sur cet état (C.UTF-8, copie de l'arbre) : unitaires 7781/0, reproductibilité 1042/0 sans échec attendu, concordance `--strict` 851/0. CI : verte (sept contrôles) sur `c05b55b` ; celle de `e09672c`, lancée à la poussée, est annulée par la poussée du présent handoff. La CI qui fait foi est celle du commit du handoff.

## 1. Suite prévue

B70 est terminée : étapes (0) à (8) du § 1.73 de `docs/feuille-de-route.md`. La fusion de la PR #619 revient au mainteneur (commit de fusion).

Après la fusion : vérifier que #190, #216 et #212 sont fermées, puis point d'étape par `architect-approfondi`, qui fixe la branche suivante. Son premier commit est le point d'étape (M688).

## 2. En cours, et pourquoi

Rien.

**Ce que les commits ne disent pas.**
- `nproc` rend 1 dans ce conteneur parce que `OMP_NUM_THREADS` vaut 1 ; l'hôte a quatre cœurs (`nproc --all`), et la batterie unitaire emploie quatre fils. La mention « hôte à un cœur » du handoff précédent, et celle de l'en-tête de `tests/mesures/constat_stocks_fusion_tete.R`, sont inexactes. Les trois batteries peuvent être lancées ensemble.
- Les scripts des oracles indépendants (`audit`, `actuary`) sont au bloc-notes et disparaissent avec le conteneur ; leurs résultats sont dans les messages de commit, les ADR et le commentaire 7964512075 de #190.

## 3. En attente du mainteneur

- **Fusion** de la PR #619.
- **Trois issues proposées, non créées** : (a) statuts qui citent le relevé `tetes_multi_contrats`, absent sous les stocks en unité contrat ; (b) lignes d'une tête non contiguës si son identifiant arrive sous deux encodages ; (c) libellé « à partir de la fin effective » au lieu de « après ». Aucune ne change un nombre. Corps complets au corps de la PR #619.
- **Pour information**, M1158 s'appuyant sur la phrase corrigée : la réunion par tête retenue (F2) est légèrement biaisée sous `milieu` avec deux inventaires seulement (−0,633 % des décès attendus, constat de simulation) ; la règle écartée l'est davantage (−1,44 point contre −0,64). Le choix n'est pas remis en cause.
- Prochain numéro de décision libre : M1166.

## 4. Renvois

- **PR #619** : étapes, commits, agents, bilan du journal.
- **Consignation de fin** : § 1.73 de la feuille de route ; ADR 0009 (annotation), ADR 0007 et 0016 (mentions) du 22/12/2026.
- **Constat (C)** : commentaire 7964512075 de #190, sorties comprises.
- **Commits de cette session** : `5d05bbf` (C) ; `9d11e59`, `27f7ca1` (#212) ; `bfddf7d`, `c05b55b` (R) ; `7865a6c`, `06b415a`, `08a8012` (documentation) ; `0c85669` (corrections de la revue finale) ; `e09672c` (consignation).
- **Handoff précédent** : `0e356f3`.

## 5. Skills, agents et workflows suggérés

- Point d'étape après fusion : `architect-approfondi` ; bilan hors branche relevé avant de créer la branche suivante (M1064).
- Issue (a), si elle est créée : avis d'`actuary` avant le code.
- Fable : 1/3 pour B70, compteur clos avec la branche.
