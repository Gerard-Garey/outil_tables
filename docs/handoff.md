# Handoff — claude/lissage-quadratique-statuts (05/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `827bd0c` (parent du commit de ce handoff), égale à `origin/claude/lissage-quadratique-statuts` au moment de la rédaction ; batteries sur une copie `git archive 827bd0c` (R 4.3.3, BLAS et LAPACK 3.12.0, hors plateforme de référence, `LC_ALL=C.UTF-8`) : unitaires 6282 tests, 0 échec, 1 échec attendu {#461} ; reproductibilité 774 tests, 0 échec, 20 « Verdict : OK » ; concordance `--strict` 696 tests, 0 échec ; CI de `827bd0c` : « Contrôles du dépôt », « Absence de Java », « Documentation » `success`, « Tests (R 4.3.3) » en cours au relevé (la CI qui fait foi est celle du commit de ce handoff, citée au corps de la PR #463).

Premier handoff écrit selon la règle alignée sur le dépôt modèle (ADR 0021, M726 ; `docs/agents/handoff.md`).

## 1. Suite prévue

- Le mainteneur fusionne la PR #463 (B49) par commit de fusion, la PR étant sortie du brouillon par la session une fois la CI verte sur le commit de ce handoff.
- Après la fusion : vérifier que #426, #427, #428 et #436 sont fermées ; puis point d'étape par `architect-approfondi`, premier commit de la branche suivante (M688). Dans l'ordre des rangs, la suivante est `claude/fermeture-suites` ; le choix revient au mainteneur (`docs/feuille-de-route.md`, § 1).
- Tout commit sur cette branche avant la fusion périme ce handoff : le réécrire, puis `bash .claude/outils/controle_handoff.sh origin/claude/lissage-quadratique-statuts` au statut 0 (`docs/agents/handoff.md`, « Sortir du brouillon »).

## 2. En cours, et pourquoi

Rien. Toutes les étapes (0) à (7′) du § 1.52 sont faites et commitées ; aucun travail non commité.

## 3. En attente du mainteneur

- Fusion de la PR #463.
- Issues proposées non créées, consignées au § 3 de `docs/feuille-de-route.md` (« Fin de branche de B49 ») : A (garde de `suites_bord_sans_deces()` contre un D négatif, constat m2 de la revue finale) ; B (consignation T0 du script de #426 trompeuse hors dépôt git, constat m3) ; C (commentaire « Constat de simulation » des témoins admis de `tests/unitaires/test_simulation.R`, proposé par `docwriter` à #427).
- Rattachement de #464 (statut de `sd_asym` dans les commentaires des scripts de mesure de #426), à proposer au point d'étape avec B : même script, même citation des MD5.
- Points ouverts (i) à (v) du § 1.52, « Points ouverts pour le mainteneur », dont la précision de l'entrée « Constat de mesure » de `CONTEXT.md` appliquée par `architect-approfondi` (retrait possible sur demande).
- À confirmer explicitement (relevé par `architect-approfondi`) : « rédige le handoff » signifie désormais « terminer les tâches autorisées, puis rédiger » (ADR 0021, point 2), et non plus « arrêter le travail » (M677).

## 4. Renvois

- PR #463 : corps (résultats, consultations, contrôles, bilan du journal).
- Plan, état de fin, écarts, décisions : `docs/feuille-de-route.md`, § 1.52 ; décisions M704 à M726, § 4 (prochain numéro libre : M727).
- Visas a priori validés a posteriori : M720 à M722 ; exception à E3.4 pour le bloc « Mesure sur R15 » : M723 ; valeurs du passage retirées : M724 ; #464 : M725 ; alignement du handoff : M726, ADR 0021.
- Constat de simulation de #426 : `3d3e1d5`, passage au commentaire 7429981025 de la PR #463.
- Commits de la session du 05/12/2026 : `git log --oneline ab8cb3e..HEAD`.

## 5. Skills, agents et workflows suggérés

- `architect-approfondi` pour le point d'étape après la fusion (ligne « Point d'étape après fusion »).
- `/code-review` à la revue finale de la branche suivante (ligne de PR, fiche `general-purpose`, M708).
- `docs/agents/handoff.md` avant de lire ou d'écrire le prochain handoff.
