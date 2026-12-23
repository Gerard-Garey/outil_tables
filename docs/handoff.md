# Handoff — claude/table-reference-refus (23/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `eab54f2`, arbre propre, tout est poussé. Batteries à `d979aed` (clone isolé) : unitaires 7873/0 sous C.UTF-8 et sous C ; reproductibilité 1042/0 et 1041/0 ; concordance `--strict` 854/0 (C.UTF-8). Depuis, documentation seule : concordance `--strict` 854/0 sur le contenu d'`eab54f2`, les deux autres batteries non relancées. CI : verte (sept contrôles) sur `d979aed` ; celle d'`eab54f2`, en cours, est annulée par la poussée du présent handoff. La CI qui fait foi est celle du commit du handoff.

## 1. Suite prévue

B71 est terminée : étapes (0) à (8) du § 1.74 de `docs/feuille-de-route.md`. La fusion de la PR #624 revient au mainteneur (commit de fusion).

Après la fusion : vérifier que #281, #398, #280, #417 et #620 sont fermées, relever le bilan hors branche, créer la branche locale, puis point d'étape par `architect-approfondi`, premier commit de la branche suivante (M688). Candidate selon l'ordre décidé : `claude/ponderation-montants` (#623, #622).

## 2. En cours, et pourquoi

Rien.

**Ce que les commits ne disent pas.**
- Le PDF se compile en session cloud : installer par `apt-get` les paquets de `docs/latex/CONVENTIONS.md`, § 6 ; polices et producteur identiques à ceux du PDF versionné. Le PDF versionné était en retard d'une entrée de catalogue (`0d6489b`) ; il ne l'est plus depuis `46f5179`.
- Les scripts de mesure d'`actuary-approfondi`, d'`audit` et de `docwriter` sont au bloc-notes et disparaissent avec le conteneur ; leurs résultats sont dans la documentation, les messages de commit et l'ADR 0015.

## 3. En attente du mainteneur

- **Fusion** de la PR #624.
- **Au prochain point d'étape** :
  - reports après la v1 de #399 et de la méthode 4 (M1171), aucun décidé ; E2.12 contredit E1.4 et E2.13, à trancher même sans report ;
  - rattachement de #625 (le refus dit « nom manquant » quand la cause est l'encodage).
- **Issue proposée, non créée** : mentions manquantes du rapport figé (§ 4 de l'avis de `regulatory`, commentaire 7967853980).
- **À l'ouverture de `claude/ponderation-montants`** : Q1 à Q4 de #623 (commentaire 7967852906).
- **Pièces à fournir si possible** : notice ACPR du 01/12/2023 ; orientation 25 révisée de l'EIOPA ; Fay et Feuer (1997), Dobson (1991), « Variance for Amount-Based Observed Rates » (SOA).
- Prochain numéro de décision libre : M1181.

## 4. Renvois

- **PR #624** : changements par commit, consultations, bilans du journal.
- **Consignation de fin** : § 1.74 de la feuille de route ; mentions du 23/12/2026 aux ADR 0007, 0015 et 0026.
- **Décisions de la session** : M1177 à M1180, `docs/feuille-de-route.md`, § 4.
- **Commits de la session** : `86bedc2`, `46f5179` (#620) ; `bd03127`, `a3f7ab6`, `f618c6c`, `3dad851`, `d979aed` (documentation, une issue par commit) ; `4aecb08` (revue de version, constats C2 à C4) ; `eab54f2` (consignation).
- **Handoff précédent** : `d526796`.

## 5. Skills, agents et workflows suggérés

- Point d'étape après fusion : `architect-approfondi`.
- `claude/ponderation-montants` : ADR demandé par la spécification de #623 (§ 5), rédigé par `architect-approfondi` avant le code ; puis `coder-approfondi` (circuit 1).
- Fable : 0/3 pour B71, compteur clos avec la branche.
