# Handoff — claude/catalogue-embarque-suites (09/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `9159555`, parent de ce commit, égale à `origin/claude/catalogue-embarque-suites` ; PR #512.
>
> Batteries :
> - sur une copie `git archive` de `64eee71`, dernier état du code (*rapporté* par `audit`, revue finale, effort `high`) : unitaire 6668 tests, 0 échec, sous C et sous C.UTF-8 ; reproductibilité 814 tests, 0 échec ; concordance `--strict` 731 tests, 0 échec ; `tables_embarquees.R`, `axe_temporel_hors_donnees.R`, `messages_refus.R` et `graphe_modules.R` au statut 0 ;
> - après `64eee71`, seuls des fichiers de documentation ont changé (`50de96b`, `9159555`) ; concordance `--strict` relancée par la session sur `9159555` : 731 tests, 0 échec.
>
> CI : 7/7 `success` sur `64eee71` et sur `50de96b` (*vérifié*, `check-runs`). Celle de `9159555` n'avait pas démarré à la rédaction ; la poussée de ce handoff la remplace.

## 1. Suite prévue

Les étapes (0) à (8) du plan (`docs/feuille-de-route.md`, § 1.59) sont faites. Il reste, dans l'ordre :

1. `controle_handoff.sh` et `controle_bilan_journal.sh 512` au statut 0 ;
2. CI verte sur le commit de ce handoff ;
3. sortie du brouillon de la PR #512 ;
4. fusion par le mainteneur (commit de fusion).

Après la fusion :
- vérifier que #288, #282, #270, #286 et #290 sont fermées ;
- point d'étape après B56 par `architect-approfondi`, premier commit de B57 (M688). Son contenu est au § 1.59, « suite ».

**Première action** : si la PR #512 est encore en brouillon, reprendre au point 1 ci-dessus. Si elle est fusionnée, faire le point d'étape.

## 2. En cours, et pourquoi

Rien de non commité. Ce qui n'est écrit nulle part ailleurs :

- **Constats mineurs de la revue finale laissés hors de la branche.** Ils sont reportés en issues proposées (I1 à I7), et aucune correction de code n'a suivi la revue. Raison : 0 bloquant, 0 majeur, et une correction aurait relancé une revue sur son diff.
- **Corrections après la revue finale.** Les quatre réserves de rédaction (`50de96b`) reprennent mot pour mot les formulations proposées par `actuary-approfondi` et `regulatory`. La session a relu le diff (`git diff --word-diff`) et relancé la concordance, sans renvoyer ce diff à un vérificateur.
- **Consignation de `architect-approfondi`.** Elle a atteint la limite de 80 tours, puis a été relancée une fois pour clore. Elle n'a pas relu tout son diff. La session l'a parcouru et a relancé la concordance (731 tests, 0 échec) avant `9159555`.
- **Remède corrigé pour I5.** Le cas qui détecte le retrait de `\t` est `"c 1.5 s.\t"`, et non `"c 1.5 s\t"` comme l'écrivait le handoff précédent (*rapporté* par `architect-approfondi`, mesure R 4.3.3). Les 33 cas existants n'ont pas été rejoués contre le mutant.
- **`main` locale périmée** dans le conteneur précédent. Mesurer `main...HEAD` après `git fetch origin main` : la base est `1204534`.

## 3. En attente du mainteneur

- **Fusion de la PR #512.**
- **Issues proposées, non créées : I1 à I7.** Titres et rattachements au § 3 de `docs/feuille-de-route.md`, « Fin de branche de B56 ». Les corps complets sont dans le rapport de la consignation, que résume ce paragraphe :
  - I1 : erreur R anonyme par `[[` dans `refuser_table_avec_axe()` et `catalogue_tables_embarquees()` ;
  - I2 : `~+~` non décodé dans `--file=`, 54 sites ;
  - I3 : formes non relevées par `axe_temporel_hors_donnees.R` ;
  - I4 : suites de #290 ;
  - I5 : témoin `\t` de `MOTIF_DUREE_MESUREE` ;
  - I6 : point de coupure dans un nom de `\catalogue` ;
  - I7 : tableau `tab:scripts-controle` incomplet, et appelant `app/` cité au présent.
- **#420** : fermeture `not_planned` à décider au point d'étape après B56 (M842).
- **Plancher de trois issues de B57** (`claude/tolerances-permutation`, #510 puis #509, M844) : accord sous le plancher, ou complément (I2 ou I5 possibles).

## 4. Renvois

- **PR #512** :
  - corps : avancement, escalades et lignes de trace ;
  - bilan du premier conteneur : commentaire 7559853258 ;
  - bilan de ce conteneur, borné `--depuis 2026-12-09T11:18:00Z` : commentaire de la PR.
- **Feuille de route** : § 1.59 (plan et état de fin) ; § 3 (I1 à I7) ; § 4, M840 à M847 ; prochain numéro libre M848.
- **Commits de cette session** :
  - `docwriter` : `428b3aa` (#288), `4e1bdcb` (#282 et README), `40e5b24` (#270), `9a641e1` (#286), `64eee71` (#290) ;
  - réserves : `50de96b` ;
  - consignation : `9159555`.
- **ADR** : 0019, mention datée du 09/12/2026 (seconde), point 2.4 ; 0015, mention datée du 09/12/2026 (annotation (c), neuf colonnes).
- **Handoff précédent** : `1a70243`.

## 5. Skills, agents et workflows suggérés

- **`architect-approfondi`** : point d'étape après B56 et plan de B57, avec I1 à I7, #420 et le plancher de B57. Prévoir un brief resserré, la consignation ayant atteint la limite de 80 tours.
- **`docwriter`** : I7, dans la prochaine branche qui le prend.
- **`coder`** (circuit 3) : I2, I3 et I5 si elles complètent B57.
