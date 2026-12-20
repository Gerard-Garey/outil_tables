# Handoff — claude/solveurs-suites (20/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `a4d2f6c` (dernier commit avant celui-ci).
>
> **Batteries** (R 4.3.3, `LC_ALL=C.UTF-8`, hôte de la session, hors plateforme de référence), sur une copie `git archive` de `1e22d5c` ; les commits suivants, `9f4a8a6` et `a4d2f6c`, ne touchent que `docs/feuille-de-route.md`, `CONTEXT.md` et `docs/adr/` :
> - unitaires : 7635 tests, 0 échec ;
> - reproductibilité : 999 tests, 0 échec, 0 échec attendu ;
> - concordance `--strict` : 847 tests, 0 échec (sur l'arbre à `1e22d5c`).
>
> **CI** : sur `a4d2f6c` au relevé, « Documentation », « Absence de Java » et « Contrôles du dépôt » en `success`, les trois jobs de batteries en cours ; la poussée de ce handoff les annule, la CI qui fait foi est celle du commit du handoff. Les `failure` de l'agrégateur sur `1e22d5c` et `9f4a8a6` viennent des annulations par poussée suivante (`cancel-in-progress`).

## 1. Suite prévue

B68 est terminée (§ 1.71 de `docs/feuille-de-route.md`, consignation de fin `9f4a8a6`). Restent :

1. CI verte sur le commit de ce handoff (quatre jobs de `.github/workflows/ci.yml`), puis `bash .claude/outils/controle_handoff.sh origin/claude/solveurs-suites` au statut 0, cases « Handoff à jour » de la PR #611 cochées, sortie du brouillon par `gh api -X POST repos/Gerard-Garey/outil_tables/pulls/611/ccr/ready_for_review`. La session en cours s'en charge ; si elle s'interrompt avant, une session suivante reprend ici.
2. Fusion par le mainteneur (commit de fusion), puis vérifier que #607, #610, #608 et #609 sont fermées.
3. Après la fusion : point d'étape d'`architect` (M688), qui soumet au mainteneur les cinq issues proposées du § 3 (« Fin de B68, en attente »).

## 2. En cours, et pourquoi

Rien de non commité.

**Ce que les commits ne disent pas.**
- La correction de #610 (M1136) est venue de la validation de la documentation : `actuary-approfondi` a retiré l'avis (β) qu'il avait donné plus tôt dans la branche, et `regulatory` l'a rejoint indépendamment. Le texte accepté sous M1134 a été amendé sur ce seul fragment.
- **Couverture du contrôle 7 pour `positionnement_ecart_note`** : M1138 a été appliquée par un marqueur sur une seconde citation du passage, dans la mention historique, parce que la forme `(fragment)` lit seulement du premier « au premier » qui suivent. Ce marqueur protège la valeur du moteur ; la ligne de la citation principale (`doc_outil_tables.tex`, vers 38258) reste hors contrôle, ce que signale un commentaire `%`. L'égalité de la citation entière (1142 points de code) n'a été établie que par des mesures ponctuelles (`docwriter`, `actuary`). Une forme de marqueur lisant la citation entière est l'issue proposée (iv).
- `coder-approfondi` a été appelé d'office pour la reprise de #610 (circuit 2, correction de conformité) ; la reprise de C3 a été confiée à `coder`.
- Les retouches `1e22d5c` ont été écrites par la session sur le texte même des vérificateurs, puis revues sur leur diff par `actuary`.
- La suppression de la branche assignée `claude/focused-carson-p5b0mw` (locale et distante) a été refusée par le mode d'autorisation de la session : elle existe encore sur `origin`, à supprimer par le mainteneur.
- TeX Live a été installé dans le conteneur pour recompiler le PDF (708 pages, 0 erreur, 79 Overfull comme avant).

## 3. En attente du mainteneur

- Fusion de la PR #611 après la sortie du brouillon.
- Cinq issues proposées, non créées (§ 3 de la feuille de route, « Fin de B68, en attente ») : (i) historique des régénérations du chapitre de reproductibilité ; (ii) décompte « douze entrées visées » ; (iii) contrôle 7 admettant la valeur `contrat` ; (iv) marqueur lisant une citation entière à guillemets intérieurs ; (v) concordance arrêtée dans `nchar()` sur une citation non UTF-8 sous une locale UTF-8.
- Suppression de la branche distante `claude/focused-carson-p5b0mw`.

## 4. Renvois

- **PR #611** : corps à jour (étapes (0) à (8), résultats modifiés, escalades, bilan `--depuis 2026-12-20T12:53:37Z`) ; `controle_bilan_journal.sh 611` et `controle_escalades.sh 611` au statut 0.
- **Décisions** : M1134, M1135 (commentaire 7887874184) ; M1136 à M1139 (commentaire 7893849745) ; consignées au § 4 de la feuille de route ; prochain numéro libre M1140.
- **Commits de fin** : reprises `2721f4e`, `ff54274`, `26e78d2`, `3f05b01` ; documentation `15e47dd`, `194257e`, `986db0c`, `646e01d`, `1e22d5c` ; consignation `9f4a8a6` ; ADR 0009 annoté `a4d2f6c`.
- **Issues** fermées par la fusion : #607, #610, #608, #609 ; hors périmètre : #605 (`claude/positionnement-derive`).
- **Handoff précédent** (cours de B68) : `6795b15`.

## 5. Skills, agents et workflows suggérés

- `architect-approfondi` pour le point d'étape après la fusion de B68, avec soumission des issues (i) à (v).
- Les issues (iii), (iv) et (v) touchent toutes `tests/concordance_doc_moteur.R` : une même branche d'outillage, circuit 3 (`circuit-technique`).
- Fable : 0/3 pour B68.
