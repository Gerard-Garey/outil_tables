# Handoff — claude/table-unique (08/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `bbda579` (parent du commit de ce handoff), égale à `origin/claude/table-unique` ; PR #493 en brouillon.
> - Batteries : lancées par `audit` sur une copie figée de l'arbre dont l'empreinte du code égale celle de `bbda579` (`cf6df4ae7835560ca9ba3571115e52c2`, remesurée par la session) : unitaires 6525 tests, 0 échec ; reproductibilité 774, 0 échec ; concordance `--strict` 807, 0 échec, 25 échecs attendus (entrées #450, #492, #491, #484 en attente de `docwriter`) ; `graphe_modules.R`, `messages_refus.R` (446 refus) conformes. Sous `LC_ALL=C.UTF-8`, `TABLEXP_FILS=2` (*rapporté*).
> - CI : `e6ce9e2`, `4e5401b`, `66f52c3` : sept contrôles `success` ; `bbda579` en file au relevé ; la CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

Les étapes (1), (2), (3) et (3′) du plan de B53 (§ 1.56 de `docs/feuille-de-route.md`) sont faites. Suite, dans l'ordre :

1. **(R) Références R21 et R22** : plan de R21 (voie A, `combinaison_lx`, ADR 0022, point 10) et de R22 (voie B, point 10.3 : `reference_defauts`, rôle `sexe` déclaré, **avec `niveau`**, introduit par #484) ; **visa du mainteneur avant toute génération**, puis régénération par la session sur la CI seule (workflow de régénération), annotation de l'ADR 0009. Première action : faire rédiger les deux plans et le tableau « avant / après » (nouvelles références) et les soumettre au mainteneur.
2. (4) `docwriter`, un commit `docs:` par issue (#450, #492, #491, #484, puis #475), à partir des surfaces d'impact documentaire des messages des quatre commits `moteur:` ; il retire les 25 entrées de `tests/concordance_attente.csv`.
3. (5) validation du diff de la documentation par `actuary` ; (6) revue finale complète (`audit` effort `high`, `regulatory` sur la mention (M-a) et sa variante voie B, `/code-review`) ; (7) consignation de fin par `architect`, puis handoff de fin de branche et sortie du brouillon.

## 2. En cours, et pourquoi

Rien de non commité. Ce qui n'est écrit nulle part ailleurs :

- **Conteneur instable** : trois redémarrages pendant la session (dont un pendant `coder-approfondi` sur #484, travail repris intact). Consigne maintenue : une batterie à la fois, `TABLEXP_FILS=2`, et chaque vérificateur mesure dans son propre dossier du scratchpad sur une copie figée (`git ls-files -co | tar`). La ligne `fiche/plateforme/release` du rapport figé change avec le noyau du conteneur, pas avec le code.
- **Lecture « ω^U compris »** (#450) : le refus `arrondi_lx_nul_avant_fin` porte aussi sur ω^U et sur l'âge qui suit le dernier âge ; la table unique 2024 publiée imprime l = 0 dans 41 générations (45 cellules) : le moteur les refuse au lieu de tronquer (avis d'`actuary`, consigné dans la PR, pour information du mainteneur ; `docwriter` l'écrira).
- **Écarts aux textes du point 15.3 de l'ADR 0022** (#492, (h2) des natures `finale` et `unique`) : visés par `actuary` (textes non couverts par l'acceptation) ; annotation du point 15.3 à faire par `architect` à la consignation.
- **`niveau`** a été introduit avec #484 et non #491 (ADR 0022, points 2.2, 6.4, 10.3 ; avis d'`actuary`) : à consigner en **M810** (N1 (a), décision du 07/12/2026) avec la décision du 08/12/2026 sur le grain du diagnostic (E-2) (âge et, sous `par_annee`, année) — prochain numéro libre M810 *supposé* inchangé (aucune consignation depuis `510d900`).
- **Fable** : 1/3 pour B53, inchangé.

## 3. En attente du mainteneur

- **Visa de R21 et R22** (étape (R)), avant toute régénération.
- **Session « Accès_complet » pour #483** : brief prêt, à coller comme premier message ; il n'est pas versé au dépôt (scratchpad de la session, perdu avec le conteneur) : à régénérer depuis le § 1.56 de la feuille de route et l'issue #483 si besoin. Non nécessaire pour terminer B53.
- Pour information : lecture « ω^U compris » (rubrique 2).

## 4. Renvois

- PR #493 (avancement, résultats modifiés, escalades et relances). Plan : § 1.56 de `docs/feuille-de-route.md` ; décisions M786 à M809 (§ 4).
- ADR 0022 (`docs/adr/0022-table-unique-etape-voies-contrat.md`, accepté) ; spécification d'`actuary`, commentaire 7405257799 de #450.
- Commits de code : `e6ce9e2` (#450, voie A), `4e5401b` (#492), `66f52c3` (#491, voie B), `bbda579` (#484) ; chaque message porte le tableau avant / après et la surface d'impact documentaire.
- Issues créées : #494 (doublons de cellules à clé `segment` manquante sous les agrégats), #495 (rapport de variance de (E-2)).
- `EMPREINTE_CODE` : `cf6df4ae7835560ca9ba3571115e52c2` ; références `tests/reference/` inchangées (R1 à R20 identiques à chaque étape).

## 5. Skills, agents et workflows suggérés

- `actuary` pour les plans de R21 et R22 (déjà fixés pour l'essentiel aux points 10.1 à 10.3 de l'ADR 0022), puis le mainteneur pour le visa ; la session pour la régénération sur la CI.
- `docwriter` (une consultation par issue), puis `actuary` (validation), `audit` (effort `high`), `regulatory`, `/code-review` ; `architect` pour la consignation (M810, annotation du point 15.3).
- `docs/agents/handoff.md` avant de relire ou de réécrire ce handoff.
