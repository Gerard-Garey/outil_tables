# Handoff — claude/ponderation-positionnement (25/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `91b762e`. Batteries complètes sur un code identique à celui de `dab18d0` : unitaires 8187/0, reproductibilité 1085/0 avec 1 échec attendu (fichier R33 absent), concordance `--strict` 1015/0 avec 36 échecs attendus (entrées en attente de `docwriter`). CI entièrement verte à `c01f0b8`, dernier commit avant le plan de R33 ; celle du plan de R33 n'a pas tourné : la CI qui fait foi est celle du présent commit.

## 1. Suite prévue

B73 est en cours, PR #636 en brouillon. Étapes (1) à (6) faites, plan de R33 commité. **Première action : étape (R2), créer R33 sur la CI.**

1. Vérifier la CI du présent commit.
2. Lancer `references.yml` sur la branche : `mode` = `creation`, `plans` = `R33`, `motif` = « #633, création de R33, première table finale pondérée par les montants (étape (R2) de B73) ».
3. Comparer l'artefact aux valeurs de la spécification, § 8, puis présenter la table au mainteneur avec l'avis d'`actuary` : **visa**.
4. Commit de référence : `R33.tsv`, `SANS_REFERENCE <- character(0)` et les deux commentaires de `tests/test_reproductibilite.R` qui l'annoncent.
5. Compléter l'ADR 0009, annotation du 25/12/2026, (d) et (g), et l'ADR 0027, (f). Rejouer `test_reproductibilite.R` sur la machine de session : relever les trois copies de q_x de `coherence_regularite` et `regularite_r`.

Restent ensuite (7) documentation, (8) revue finale, (9) consignation et handoff de fin.

## 2. En cours, et pourquoi

Rien d'engagé et non commité. L'arrêt suit la demande du mainteneur (« Termine le plan de R33 puis rédige le handoff »). À savoir :

- **Avis du 25/12/2026** : `docs/recherche/2026-12-25-b73-*.md`. Ils l'emportent sur ceux du 24/12/2026 là où ils se recoupent ; les corps de #632 et #633 ne les citent pas.
- **Constat de couverture** : passage unique sur `314e565`, règles R0 à R3 non déclenchées. Ne pas le relancer sous une autre graine.
- **Relevés avant / après** : R1 à R32 inchangées de `f53e36e` à `c01f0b8`. Les faire sous la même locale : elle est consignée dans l'en-tête (64 lignes d'écart sans portée, sinon).
- **Quatre cœurs** : `nproc` affiche 1 dans le conteneur, à cause de `OMP_NUM_THREADS` ; `detectCores()` rend 4. Batterie unitaire complète, avec d'autres travaux en parallèle : 20 à 35 minutes.
- **Contextes élevés** : deux agents ont dépassé 400 000 tokens ; partir de consultations neuves.

## 3. En attente du mainteneur

- **Visa de R33** : à demander à (R2), sur le fichier de la CI. Avis d'`actuary` favorable. À signaler avec la demande : la clé `regularite_r` n'a sur R33 qu'une marge de 5,2 sous perturbation d'un ulp, sous la règle des dix fois ; classe maintenue avec motif (ADR 0009, 25/12/2026, (c)), critère inchangé.
- **Abonnement à la PR #636** : question posée le 24/12/2026, sans réponse ; la session n'est pas abonnée.
- **Pièces à fournir si possible** : Fay et Feuer (1997), Fay (1999), Tiwari, Li et Zou ; notice ACPR du 01/12/2023.
- Prochain numéro de décision libre : M1213.

## 4. Renvois

- **PR #636** : résultats, consultations, bilans du journal.
- **Plan** : `docs/feuille-de-route.md`, § 1.76, « Avancement au 25/12/2026 », dont les points de fin de branche (annotation (R1) de l'ADR 0009, critère 6 de #633, `regulatory` à informer de la phrase réécrite de `table_du_moment`).
- **Commits** : `cc3cdd0` (#632, étape (3)), `3252a02` (#633), `314e565` (script de couverture), `b191c0e` (relevé et avis), `7f2cfcf` (#628), `8f2b210` et `c01f0b8` (mention sans identifiant de tête), `669d7d5` et `dab18d0` (plan de R33).
- **R33** : `docs/recherche/2026-12-25-b73-r33-avis-actuary.md` ; spécification, § 8.
- **Graines prises en plus** : tests, 22 520 104 à 22 520 108 ; R33, 22 520 001 ; couverture, 22 521 001 à 22 521 308 et leurs essais à + 500.
- **Handoff précédent** : `f53e36e`.

## 5. Skills, agents et workflows suggérés

- (R2) : session seule ; `architect` pour compléter les annotations d'ADR.
- (7) : `docwriter`, une consultation par issue, l'une après l'autre, à partir des surfaces d'impact des messages de commit `moteur:` et `tests:` ; phrases et tableau de couverture : avis de clôture de (6), § 4. Puis `actuary-approfondi` et `regulatory`.
- (8) : `audit` (effort `high`) et `/code-review`.
- Compteur Fable : 1/3.
- Bilan du journal : deux bilans déjà au corps de la PR ; un conteneur neuf ajoute le sien.
