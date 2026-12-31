# Handoff — claude/suivi-experience (31/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `3ad3d30`. Batteries, machine de session, R 4.3.3, 0 échec : unitaires, 8 942 tests, et reproductibilité, 1 187, sur le code de `bcffe2b` avant une retouche de commentaire dans `tests/unitaires/test_suivi.R` (journaux de `coder-approfondi` lus par la session) ; concordance `--strict`, 992, lancée par la session sur ce code et la documentation de `6c2bac6`. CI : sept contrôles verts sur `371e587` (étape (2)) ; les commits de (3) sont poussés avec le handoff : la CI du présent commit fait foi.

## 1. Suite prévue

B78 (PR brouillon #665) : (1b), (2), (3) et le refus M1312 sont faits, audités et commités. Arrêt demandé par le mainteneur après (3). La suite commence au **point (D)**.

1. Se placer sur `claude/suivi-experience` et vérifier la CI de la tête.
2. **(D)** : #662 reste dans la branche, sauf avis contraire. Recommandation de la session : la garder, son constat peut changer les mentions de (5). Un repli demande l'accord du mainteneur.
3. **(4)** #662 : `coder-approfondi`, règle de lecture commitée avant le passage ; `audit` ; lecture par `actuary-approfondi`.
4. **(5)** #661, puis (R), (6), (7), (8) selon la feuille de route, § 1.81.

La liste de ce qu'il faut coder et mesurer en (4) et (5) est au § 1.81, « À prévoir aux étapes suivantes » : la donner telle quelle au développeur.

## 2. En cours, et pourquoi

Rien d'engagé ; arbre propre. À savoir :

- **Développeur neuf** : le contexte de `coder-approfondi` a atteint 841 025 tokens sur cette branche (bilan du journal). Le relancer neuf pour (4), avec l'ADR 0029 et le § 1.81, sans chercher à reprendre l'ancien.
- **L'ADR 0029 se lit par la fin** : la seconde annotation, (a) à (x), corrige ou précise le corps. (m) est M1312, (t) à (x) fixent les tests.
- **Consulter avant de coder** : pour (3), faire fixer les formes par `architect` et les textes par `actuary` avant le codage a évité une reprise de textes. À refaire pour (5), avec `regulatory` en plus.
- **Trois travaux en parallèle** : audit et `docwriter` sur des copies ou un clone, développeur dans l'arbre. Le catalogue se prépare dans le clone, puis se recopie.
- **Catalogue** : tout nom ajouté sous `R/` fait échouer la concordance, et trois tests unitaires avec elle. Un commit `docs:` minimal par étape, dans la même poussée.
- **Erreur de Monte-Carlo de la p des signes** : juste dans le suivi (`tests_suivi()`), encore sous-estimée dans la validation (#666). La section de la validation du document LaTeX donne aussi la formule simple : elle se corrige avec #666, pas ici.
- **Limite de M1312** : avec le rôle `annee`, un fichier retrié n'est pas refusé, seulement averti si une année est commune. C'est écrit à l'ADR, (m) ; la question posée au mainteneur ne portait que sur les agrégats sans année.
- **Constat de niveau** (`tests/mesures/constat_niveau_tests_suivi.R`) : X² à 5,75 % sur le premier cas, conforme à la règle et jugé un aléa du tirage par `actuary` (4,93 % sur 20 000 jeux nouveaux, mesure hors dépôt). Ne pas le relancer. Citer un taux simulé dans la documentation demande une exception du mainteneur (`docs/latex/CONVENTIONS.md`).
- **Graines** : restent dans la plage de B78, pour R37 et R38, 22 710 313 à 22 710 499 et 22 710 800 à 22 710 999. #662 demande une plage nouvelle ; celle que propose le § 1.81 est à redimensionner.
- **Points relevés par `docwriter`** pour (6) : le titre « Point d'entrée unique : `R/construire_table.R` » et la ligne E4.1 de la traçabilité ne couvrent plus tout ; probabilités de coïncidence de l'ADR, (m), à recalculer avant de les écrire.
- **Machine** : `rsync` absent ; la concordance dépasse 120 s et la reproductibilité dix minutes, à lancer en arrière-plan. TeX Live est installé dans ce conteneur, à réinstaller dans un neuf.
- **CI** : une poussée annule la CI du commit précédent ; chercher `cancelled` avant de conclure à un échec.

## 3. En attente du mainteneur

- Rien ne bloque la reprise.
- **Plus tard** : visa de R37 et R38 à l'étape (R) ; critère de #661 sur l'orientation 87, périmé, à actualiser avec son accord ; texte d'E2.18 avec #664 ; branche de #666, à fixer.
- **Article de Richards** (2016) : toujours non lu, à déposer ou hôte à autoriser avant la livraison.
- Prochain numéro de décision libre : M1313.

## 4. Renvois

- **PR #665** : avancement, consultations, bilan du journal. Fable : 1/3.
- **Feuille de route** : § 1.81 (plan, avancement, à prévoir), § 3 (« Étape (3) de B78 »), § 4 (M1297 à M1312).
- **ADR 0029** et ses deux annotations du 30/12/2026.
- **Commits** : (1b) `c16643f`, `237d5b6`, `74b9260` ; M1312 `9f6ac67`, `f91f356` ; (2) `05432dc`, `e1f2037`, `371e587` ; (3) `bcffe2b`, `6c2bac6`, `3ad3d30`.
- **Issue créée** : #666, sur accord du mainteneur.
- **Handoff précédent** : `fc1ff21`.

## 5. Skills, agents et workflows suggérés

- (4) : `coder-approfondi` (neuf), `audit`, `actuary-approfondi`.
- (5) : `architect-approfondi` pour les formes, `regulatory-approfondi` puis `actuary-approfondi` pour les textes, avant `coder-approfondi` ; puis `audit` et `docwriter`.
