# Handoff — claude/refus-donnees-suites (25/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `39c17f8`. CI entièrement verte à ce commit : unitaires 8354 tests en C.UTF-8 et en C, reproductibilité 1086 (C.UTF-8) et 1085 (C), concordance `--strict` 932, 0 échec partout ; 8 échecs attendus en concordance (fonctions en liste d'attente, pour `docwriter`). Le présent commit ne change que ce fichier.

## 1. Suite prévue

B74, PR brouillon #639, plan au § 1.77 de la feuille de route. Les étapes (0) à (3) sont faites : #630, #569 et #576 sont codées et auditées. Première action : **étape (4), #634**, circuit 3 (`coder`, puis `audit`), d'après la spécification, § 6, et la forme F6 du § 1.77. Ensuite : (5) #631, (6) documentation, (7) revue finale, (8) consignation et handoff de fin.

## 2. En cours, et pourquoi

Rien d'engagé ; arrêt après l'étape (3) à la demande du mainteneur. À savoir :

- **Spécification** : son § 9 (annotation) l'emporte sur les § 1.7, 3.1, 3.3 et 4.1.
- **#634** : l'audit de #576 a trouvé un piège que #634 peut rencontrer. `x %in% y` lève une erreur R brute si `x` porte une chaîne « bytes » et que `y` porte du non-ASCII. `controler_caracteres_segment()` passe par les rangs des valeurs distinctes pour l'éviter.
- **#631** : les lignes des trois gardes citées au § 1.77 datent de `b9d8d34` ; les retrouver par `grep`.
- **Étape (6)** : la surface documentaire est dans les messages de `82f2ac5`, `b9538f3`, `33c5170` et `2d95127`. Deux limites à écrire : pas de garde sous le rachat (#640), et décès enregistré sous un autre identifiant (M1226).
- **Audits** : chacun a trouvé, par mutation, des règles justes sans test, ou un défaut. Demander à `coder` un test par règle, vérifié par mutation, a réduit les reprises.
- **Conteneur** : un seul processeur ; batterie unitaire d'environ 15 minutes. Lancer ici les fichiers touchés, en `LC_ALL=C.UTF-8` et en `C`, et laisser les batteries complètes à la CI (environ 30 minutes).
- **CI** : une poussée annule la CI en cours, et « Tests (R 4.3.3) » passe alors au rouge sur le commit remplacé. Ce n'est pas un défaut.

## 3. En attente du mainteneur

- Aucune décision ne bloque l'étape (4).
- **#640** : branche à décider au prochain point d'étape ; `architect` la propose hors plan, reportable.
- **Pièces à fournir si possible** (report du handoff précédent) : Fay et Feuer (1997), Fay (1999), Tiwari, Li et Zou ; notice ACPR du 01/12/2023.
- Prochain numéro de décision libre : M1228.

## 4. Renvois

- **PR #639** : état, effet sur les résultats, escalades, bilan du journal.
- **Plan et avancement** : `docs/feuille-de-route.md`, § 1.77 ; décisions M1215 à M1227, § 4.
- **Spécification** : `docs/recherche/2026-12-25-b74-specification-actuary.md`.
- **ADR** 0007, 0016, 0025 et 0027, annotations du 25/12/2026, acceptées (M1224) ; 0016 précisé (M1226, M1227).
- **Code** : #630, `82f2ac5` et `b9538f3` ; #569, `33c5170` ; #576, `2d95127`.
- **Issues** : #640 créée (M1227) ; #569, #576 et #634 amendées en commentaire.
- **Handoff précédent** : `37d5d12`.

## 5. Skills, agents et workflows suggérés

- Étapes (4) et (5) : `coder`, puis `audit` ; ou le workflow `circuit-technique`, sur commande explicite du mainteneur seulement. `actuary` vise le texte du refus de #634 s'il s'écarte de la spécification, § 6.1.
- Étape (6) : `docwriter`, une consultation neuve par issue, puis `actuary-approfondi`.
- Étape (7) : `audit` avec l'effort `high`, et `/code-review`.
