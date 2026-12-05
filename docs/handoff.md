# Handoff — claude/fermeture-suites (05/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `5eb572f` (parent du commit de ce handoff), égale à `origin/claude/fermeture-suites` à la rédaction ; batteries sur une copie `git archive 5eb572f` (R 4.3.3, BLAS et LAPACK de référence 3.12.0, hors plateforme de référence, `LC_ALL=C.UTF-8`) : unitaires 6285 tests, 0 échec, 1 échec attendu {#461} ; reproductibilité 774 tests, 0 échec ; concordance `--strict` 696 tests, 0 échec ; CI de `5eb572f` : « Contrôles du dépôt », « Absence de Java », « Documentation » `success`, « Tests (R 4.3.3) » en cours au relevé (CI de `c3f9de9` et de `3bef61d` : quatre jobs `success`).

## 1. Suite prévue

- Étape (2) du § 1.53 : **#461** (circuit 1, `coder-approfondi` d'office), sur la spécification d'`actuary-approfondi` (commentaire 7438993795 de #461) et l'avis F461 définitif (§ 1.53 ; ADR 0020, annotation du 05/12/2026, acceptée, M740). E2.27 (3) est déjà amendé (`4805cd1`, M738). Le même commit change l'échec attendu `{#461}` de `tests/unitaires/test_fermeture.R` en test ordinaire (sinon succès inattendu) et corrige les deux commentaires périmés laissés par #453 : `R/fermeture.R:1854` (« maximum local strict » → « maximum local strict au seuil de convergence ») et `tests/unitaires/test_fermeture.R:957` (citer le commentaire 7439484180 d'`actuary` au lieu de « texte de l'issue #453 »). Puis `audit` léger et validation d'`actuary-approfondi`.
- Ensuite, dans l'ordre du § 1.53 : (3) #449 (refus aux six sites, M739 ; prédicat `niveau_admis()` dans `R/outils.R` selon F449 ; ligne `entree,niveau_admis,#449,…` dans `tests/concordance_attente.csv` au commit, sinon `concordance_doc_moteur.R --strict` échoue, mesuré par `architect-approfondi`) ; (4) #438 ; (5) #448 (spécification 7439072602 : T80 à T82 dans `test_jugement_fermeture.R`) ; (6) `docwriter`, une consultation et un commit `docs:` par issue, #5 compris (`docs/latex/doc_outil_tables.tex:17930-17932`) ; (7) à (9).
- Lancer les batteries sous `LC_ALL=C.UTF-8` : sous la locale C, la reproductibilité compte 773 tests au lieu de 774 (T1 sauté hors UTF-8 ; la CI en compte 775 puis 774 ; mesuré par `audit`).

## 2. En cours, et pourquoi

Rien de non commité. Écarts au plan à connaître :
- Les tests de (E3) sont **T83 à T85**, non T80 à T82 : ces numéros sont réservés aux tests de #448 par la spécification d'`actuary` déjà déposée.
- (E3) **lit à l'exécution** le relevé versé `tests/contre_verification/valeurs_denuit_goderniaux_elt.csv`, selon le précédent du dépôt (`test_lissage_quadratique.R` section I, `test_lissage_poisson.R:1134`, `test_brut_kaplan_meier.R:508`), au lieu de recopier les valeurs en littéraux. Question de lecture ouverte, rubrique 3.
- (E2) a été exécutée par la session sur une copie `git archive c1e2dc3`, avec l'archive CRAN `ELT_1.7.tar.gz` (SHA-256 conforme), locale C : écarts au moteur ≤ 6,7e-16 sur c et ≤ 1,0e-15 sur les valeurs fermées (tolérance 1e-12) ; `opt_age` = x* et q(130) = 1 exactement (message de `3bef61d`).
- `coder` (Sonnet) a été interrompu une fois par une erreur d'API (HTTP 403, `oauth_org_not_allowed`), puis relancé sur ordre du mainteneur. Si l'erreur revient, le circuit s'arrête (`CLAUDE.md` : aucun remplacement silencieux de modèle).

## 3. En attente du mainteneur

- **Lecture de la règle « valeurs écrites en dur dans les tests »** (`CLAUDE.md`, ADR 0002, `CONTEXT.md:114`, § 1.53 (E3)) face à la pratique établie de lecture à l'exécution d'un relevé figé et versé (relevée par `audit` à l'audit de (E3)) : (a) la pratique vaut lecture de la règle, à aligner dans `CLAUDE.md`, l'ADR 0002 et le § 1.53 (par `architect`) ; (b) littéraux exigés pour T83 à T85.
- Le choix de trois tests au lieu de huit pour #448 (lecture « une assertion nommée par valeur » de la spécification ; sans enjeu de fond selon `actuary-approfondi`) : par défaut, trois.
- Issues proposées, non créées :
  - masquage du helper `dg()` de `tests/unitaires/test_fermeture.R:92` par `dg <- rv(...)` dans T60 (`:1141`), défaut latent (`audit`, audit de (E3)) ; `tests:`, `bug`, `needs-triage` ;
  - littéral d'en-tête non ASCII écrit sur une connexion UTF-8 dans `tests/contre_verification/facteur_rente_lifecontingencies.R`, même motif que le constat majeur de (E1), non mesuré (`audit`) ; `tests:`, `bug`, `needs-triage` ;
  - « recoupement » employé pour une contre-vérification dans `tests/unitaires/test_lissage_quadratique.R:605` (`audit`, constat m3 de (E3), `CONTEXT.md:114-115`) ; `tests:`, `enhancement`, `needs-triage`.
- **#466** (issue C, correctif rapide `tests:` décidé par D3 (a)) : demande une branche temporaire partie de `main` et sa PR ; non ouverte, le mainteneur ayant demandé de pousser sur la branche de travail. À autoriser explicitement.
- Suppression sur GitHub de l'ancienne branche `claude/charming-allen-gckek7` : refusée au proxy de la session (HTTP 403) ; `architect` l'a relevée absente du distant ensuite (`git ls-remote`), à confirmer.
- La consignation de l'avancement de (1), (E1) à (E3) au § 1.53 n'est pas faite (dernière consignation : `92458a3`) : à la prochaine consignation d'`architect`.

## 4. Renvois

- PR #465 (brouillon) : corps à jour (avancement, escalades, bilan du journal de la session 1).
- Plan et décisions : `docs/feuille-de-route.md`, § 1.53 ; M727 à M740, § 4 (prochain numéro libre : M741).
- Spécifications et avis : #461 (7438993795), #449 (7438994057), #448 (7439072602), #5 (7439215498, jeu ELT), #453 (7439484180, textes finaux).
- Issues créées : #466, #467, #468.
- Commits de la session : `git log --oneline 04dfc4a..5eb572f` ; `EMPREINTE_CODE` : `591a339f…` → `c240a854…` (`c3f9de9`).
- ELT : archive CRAN `https://cran.r-project.org/src/contrib/Archive/ELT/ELT_1.7.tar.gz`, SHA-256 `0c3127a9cac3c4ee6b79a52ec726db5b6667c8ffd734471fdf3af5f96d66f7d9`.

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` pour (2) #461 et (5) #448 (circuit 1, d'office) ; `coder` pour (3) #449 et (4) #438 ; `audit` léger après chacun, mesures sur copie `git archive`.
- `actuary-approfondi` pour la validation de (2) et l'avis de conformité de (5) ; `actuary` pour les messages de #449.
- `architect` (fiche de base) pour consigner l'avancement et la décision sur la rubrique 3.
- `docs/agents/handoff.md` avant de lire ou de réécrire ce handoff.
