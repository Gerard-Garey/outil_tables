# Handoff — claude/table-reference-refus (23/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `0d6489b`, arbre propre, tout est poussé. Batteries (C.UTF-8) : unitaires 7842/0 sur le contenu de `0d6489b` avant de dernières retouches de commentaires (code R identique hors commentaires, vérifié) ; concordance `--strict` 852/0 après ces retouches ; reproductibilité 1042/0 sur le code de #417, avant l'entrée de catalogue et ces retouches. Locale C, sur #417 : non relancée après l'entrée de catalogue. CI : verte (sept contrôles) sur `3353a6a` ; en attente sur `0d6489b` au relevé, annulée par la poussée du présent handoff, dont la CI fait donc foi pour #417.

## 1. Suite prévue

Finir B71 (PR #624, brouillon), selon le § 1.74 de `docs/feuille-de-route.md`. Faites : étapes (0) à (0″), (1) #281 (`f440874`), (2) #398 (`9750ffe`), (3) #280 (`3353a6a`), (4) #417 (`016dc4b`, `0d6489b`), et l'alignement sur la revue de version du dépôt modèle (`d8f443f`, `db7d3a6`, hors périmètre d'issues, sur instruction du mainteneur).

**Première action** : lire la CI du commit de ce handoff, batteries sous la locale C comprises ; puis étape (5), #620 (rubrique 2). Ensuite (6) documentation, (7) revue finale, (8) consignation, (9) handoff et sortie du brouillon.

## 2. En cours, et pourquoi

**#620 : codée, auditée (conforme), validée par `actuary-approfondi` avec réserves, non commitée** : le mainteneur a demandé de s'arrêter après l'étape (4). Le correctif `620-final.patch` lui a été remis dans la conversation (SHA-256 `e874f255…4c43d5a`) ; il est perdu avec le conteneur s'il ne le rend pas.
- **Avec le correctif** : `git apply --check` passe sur `0d6489b`. Ajouter l'entrée de catalogue ci-dessous, lancer les trois batteries, commiter `moteur:` puis `docs:` et pousser les deux ensemble. Seul `test_donnees.R` a tourné sur la version finale (894/0 sous C.UTF-8 et C) ; reproductibilité 1042/0 avant deux retouches (un commentaire, un test).
- **Sans lui**, refaire par `coder-approfondi`, d'après la spécification (commentaire 7967853235 de la PR, § 1 et 2), dans `R/donnees.R` et `tests/unitaires/test_donnees.R` : tout tient dans `avertir_periode_apres_donnees()`, qui porte les deux avertissements exclusifs (#212, texte inchangé, puis `periode_depasse_derniere_date`), et la constante `SEUIL_ABSENCE_SORTIES <- 100` ; les deux textes de (c). Tests à ajouter au § 1.8, qui ne contrôle pas W : début 2015-01-21, fin 2015-07-29 silence, 2015-07-30 avertissement (e1 = 21, g = 190, W = 2015-01-11, part 99,5 %), date W et part contrôlées dans le texte.
- **Entrée de catalogue** `fonctions-donnees`, après `avertir_periode_apres_donnees()` :
  `\catalogue{fonctions-donnees}{SEUIL\_ABSENCE\_SORTIES} & constante & --- & $100$~: seuil de l'avertissement \code{periode\_depasse\_}\allowbreak\code{derniere\_date} \\`

**À documenter en (6), écrit nulle part ailleurs** :
- #620 : critère approché, seuil conventionnel, pas un test de niveau 1 % ; limites du § 1.5 de la spécification ; fausse alerte presque certaine sur une grande base (dès 20 000 lignes environ) sans mouvement du 25 au 31/12, pour 0,2 à 1,3 % de l'exposition ; le rythme se compte depuis W, la part d'exposition depuis le début de la période, sur les lignes avant fusion par tête ; « n'est pas signalée (issue #620) », au paragraphe de #212, devient faux ;
- #417 : un texte latin-1 non déclaré est refusé en session UTF-8 (voulu) ; un refus de forme (G2, G3) peut citer, échappé, un nom de paramètre mal encodé.

## 3. En attente du mainteneur

- **#620, non bloquant** : garder le critère et documenter la limite de fin d'année (a, recommandé), ou plancher de 15 jours (b), ou plancher de 1 % d'exposition (c, déconseillé). Le « 1 fausse alerte sur 100 au pire » présenté pour M1174 ne couvrait pas la fermeture de fin d'année.
- **Au prochain point d'étape** : reports après la v1 de #399 et de la méthode 4 (M1171), aucun décidé ; E2.12 contredit E1.4 et E2.13, à trancher même sans report.
- **Issue proposée, non créée** : mentions manquantes du rapport figé (§ 4 de l'avis de `regulatory`, commentaire 7967853980).
- **À l'ouverture de `claude/ponderation-montants`** : Q1 à Q4 de #623 (commentaire 7967852906).
- **Pièces à fournir si possible** : notice ACPR du 01/12/2023 ; orientation 25 révisée de l'EIOPA ; Fay et Feuer (1997), Dobson (1991), « Variance for Amount-Based Observed Rates » (SOA).
- Prochain numéro de décision libre : M1177.

## 4. Renvois

- **PR #624** : changements par commit, consultations, bilan du journal, spécification et avis en commentaires.
- **Décisions** : M1166 à M1176, `docs/feuille-de-route.md`, § 4.
- **Revue de version** : ADR 0026, `docs/agents/revue-de-version.md` ; versions au § 6 de la feuille de route, confirmées (M1176) : v1 en cours. `d8f443f` est à relire en (7).
- **À consigner en (8)** : étapes (1) à (4), que la feuille de route donne encore comme à faire ; mesures de #417 à l'ADR 0015, annotation du 22/12/2026, (d) (tableau de `016dc4b`) ; mention d'une ligne à l'ADR 0007, annotation du 05/11/2026, (g) ; correction du chiffre présenté pour M1174.
- **Documentation à reprendre en (6)** : surface d'impact au message de chaque commit `moteur:`. Le PDF n'a pas été recompilé avec `0d6489b`.
- **Handoff précédent** : `5cca8f9`.

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` pour #620 seulement si le correctif est perdu ; sinon la session l'applique, sans nouvel audit s'il est inchangé.
- `docwriter` une seule fois, en (6), puis `actuary-approfondi` sur le diff.
- En (7) : `audit` (effort `high`) et `/code-review` ; en (8) : `architect-approfondi`.
- Fable : 0/3 pour B71. Ajouter à la PR le bilan du journal de la prochaine session, sans remplacer celui-ci.
