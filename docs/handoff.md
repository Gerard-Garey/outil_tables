# Handoff — claude/export-table-finale (16/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `ff7a906` (dernier commit avant celui-ci).
>
> **Batteries** sur `ff7a906`, copie `git archive`, `LC_ALL=C.UTF-8` : unitaires 7437, reproductibilité 955, concordance `--strict` 806 ; 0 échec, 0 échec attendu, 0 succès inattendu (code de sortie 0 pour chacune).
>
> **CI** de `ff7a906` (relevé du 16/12/2026, `gh api …/commits/ff7a906/check-runs`) : Documentation, Absence de Java, Contrôles du dépôt, Locales et écritures `success` ; les deux jobs de batteries en cours au relevé, annulés par la poussée de ce handoff. La CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

B63 est terminée : revue finale faite, corrections revues, consignation de fin faite, PDF recompilé. La PR #567 sort du brouillon une fois la CI verte sur le commit de ce handoff, puis attend la **fusion par le mainteneur** (commit de fusion).

Après la fusion : vérifier que #563, #565, #566 et #437 sont fermées ; puis point d'étape d'`architect-approfondi` (M688), qui rattache les issues créées hors B63 (#568 à #573, #575) et celles que le mainteneur aura créées parmi P1 à P7.

## 2. En cours, et pourquoi

Rien de non commité.

Ce que les commits ne disent pas :
- **Phrase de la documentation à compléter** : `195adb9` écrit que le refus en amont d'une modalité porteuse d'un caractère C0 ou DEL « fera l'objet d'une issue » (C3 d'`actuary-approfondi`, mineur). À la création de P1, porter son numéro dans cette phrase (commit `docs:` d'une branche ultérieure).
- **#566** : se ferme par la PR, sans commit `docs:` propre. Son corps décrit mal la provenance (« seulement rapporté ») : à rectifier dans le commentaire de clôture, pas dans le corps.
- **Écart (iv) de la consignation** : le handoff `cd6397d` disait que la suppression de `Gerard-Garey-tempo-1` restait à faire par le mainteneur. Elle est déjà faite (`head_ref_deleted`, 12:28:17 UTC ; M1020 ; `f5beeec` reste accessible par `refs/pull/574/head`).
- **Mentions « M3, M6, M7, M8 »** du handoff `cd6397d` : ce sont les identifiants des mentions de l'ADR 0025, point 7.5.1, pas des décisions du § 4 (remarque de `regulatory-approfondi`).
- **Branche assignée de la session** (`claude/amazing-keller-h8ww1q`, poussée sur `origin`) : sa suppression, prescrite par `CLAUDE.md`, a été refusée par le classifieur de permissions. Elle reste à supprimer.

## 3. En attente du mainteneur

- **Fusion de la PR #567.**
- **Création des issues P1 à P7** (corps rédigés au § 3 de `docs/feuille-de-route.md`, bloc « Fin de B63, en attente » ; résumé dans le corps de la PR) ; **P2** (reprise de `table_unique_mention_a` sous la voie A) demande en outre une décision de fond.
- **Commentaire proposé sur #572** : `R/rapport.R:344`, littéral non ASCII de même classe.
- **Suppression de la branche `claude/amazing-keller-h8ww1q`** (rubrique 2).

## 4. Renvois

- **PR** : #567 (corps à jour : escalades de fin de branche, bilan du journal, contrôles).
- **Fin de branche** : `docs/feuille-de-route.md`, § 1.66, « Fin de branche de B63 » ; § 3, P1 à P7 ; § 4, M1016 complété, M1018 à M1020 (prochain numéro libre **M1021**).
- **ADR** : 0025, seconde annotation du 16/12/2026 (points 6.6, 8.4, 8.5, T9 ; (d) levé).
- **Commits de cette session** :

  | Objet | Commit |
  |---|---|
  | Test T12 des lignes `doubles`, `corps`, `export`, `etats` (C1 d'audit) | `beef853`, `9cd2d22` |
  | Retouches de la documentation (C1, C2 d'actuary ; Q1 (c) ; Q2) | `195adb9` |
  | Consignation de fin ; ADR 0025 ; `CONTEXT.md` | `3e8acf7` |
  | PDF (artefact CI, exécution 49819737980, sur `195adb9`) | `ff7a906` |

## 5. Skills, agents et workflows suggérés

- Après la fusion : `architect-approfondi` pour le point d'étape (M688) et le plan de la branche suivante.
- P2 : `actuary` (spécification), `regulatory` (lecture), si le mainteneur la retient.
- Fable : 1/3 consommé pour B63 (aucun report sur la branche suivante).
