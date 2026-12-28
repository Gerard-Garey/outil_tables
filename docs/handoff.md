# Handoff — claude/bootstrap (28/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `ae7552b`. Batteries sur cette tête, machine de session, R 4.3.3, `LC_ALL=C.UTF-8` : unitaires 8 762 tests, reproductibilité 1 144, concordance `--strict` 939 ; 0 échec, aucun échec attendu, liste d'attente vide. CI de `ae7552b` : cinq contrôles en `success`, « Batteries (R 4.3.3, C.UTF-8) » encore en cours à la rédaction ; la CI qui fait foi est celle du présent commit.

## 1. Suite prévue

B75 (PR #645) est terminée ; la fusion revient au mainteneur (commit de fusion). Après elle :

1. Vérifier que #641, #642, #643, #644 et #646 sont fermées.
2. Créer la branche locale suivante **avant** de lancer la consultation du point d'étape (M1064), puis point d'étape et plan par `architect-approfondi`, premier commit de cette branche (M688).
3. Y soumettre au mainteneur les six propositions de la rubrique 3.

## 2. En cours, et pourquoi

Rien d'engagé ; arbre propre. À savoir :

- **Locale** : sans `LC_ALL=C.UTF-8`, un test de reproductibilité est sauté dans ce conteneur (1 143 au lieu de 1 144). Citer la locale avec le décompte.
- **Règle à ne pas casser** : l'export et le rapport figé lisent l'existence des intervalles dans la fiche, par l'absence de l'avertissement `incertitude_sans_bornes`. Renommer ce code change leurs mentions ; un test le détecte (ADR 0025, annotation du 28/12/2026).
- **Limite du test ci-dessus**, relevée par `audit`, sans suite donnée : il retire `etapes` pour `textes_export()`, non pour `ecrire_table_finale()` entière. Une lecture d'`etapes` ajoutée dans le corps de cette dernière ne serait pas vue. Il n'y en a pas aujourd'hui (*rapporté*).
- **Constat de couverture** : passé avec le script du commit `148535c`. Son en-tête a changé depuis (commentaire seul, `bb5a52d`), et `R/` aussi : le script actuel refuse les anciens fichiers de jeux. Pour refaire l'agrégation, partir d'un clone de `148535c`.
- **Graines** : employées dans `tests/` jusqu'à 22540015 ; constat 22541001 à 22547500 ; essais 22548001 à 22548850 ; hors dépôt 22540006, 22540007 et 22549101 à 22549600 (*rapporté*, handoff précédent). Aucune graine nouvelle dans `tests/` le 28/12/2026 (*rapporté*).
- **CI** : une poussée annule la CI du commit précédent, et « Tests (R 4.3.3) » apparaît alors en échec : vérifier `cancelled` d'abord.

## 3. En attente du mainteneur

- **Fusion de la PR #645**, une fois la CI verte.
- **Six propositions**, (a) à (f), à trancher au point d'étape : `docs/feuille-de-route.md`, § 3, « Fin de B75 ». Aucune issue n'est créée. Les deux qui engagent la suite : (d), une issue sur la couverture non mesurée sous les fermetures et sous `wh_poisson` à paramètre déclaré ; (f), inscrire l'essai de mutations dans `audit.md` et `coder.md`.
- Prochain numéro de décision libre : M1251.

## 4. Renvois

- **PR #645** : résultats modifiés, escalades, bilan du journal. Fable : 2/3.
- **Feuille de route** : § 1.78 (consignation de fin, écarts au plan, bilan des mutations), § 3 (« Fin de B75 »).
- **Commits du 28/12/2026** : `abe2f45` et `bb5a52d` (moteur) ; `a2ef2e4`, `7c603c5`, `a915e81`, `3f9803a` (documentation par issue) ; `859f644`, `ec05d69`, `4f5d1c7` (corrections) ; `fc8c89e` (test) ; `2e29e1a`, `ae7552b` (notes, consignation).
- **ADR** : 0028 ; annotations des ADR 0012 et 0025 du 28/12/2026.
- **Constat de couverture** : `docs/recherche/2026-12-27-b75-constat-couverture-actuary.md`, complément du 28/12/2026 compris.
- **Handoff précédent** : `b2d3a93`.

## 5. Skills, agents et workflows suggérés

- Point d'étape et plan : `architect-approfondi`.
- Si (d) est retenue : `actuary-approfondi` pour la spécification, avant tout code.
