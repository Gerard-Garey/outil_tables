# Handoff — claude/suites-table-unique (08/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré :
> - **Tête** : `c83e17f`, parent du commit de ce handoff et égale à `origin/claude/suites-table-unique`. PR brouillon #508.
> - **Batteries** sur l'arbre de `c83e17f` (*rapporté*, `coder`, après la retouche de libellé de TU14) :
>   - unitaires : 6588 tests, 0 échec ;
>   - concordance `--strict` : 725 tests, 0 échec, 1 attendu (`MOTIF_MANQUANT_CLES`, #494).
> - **Reproductibilité** : 810 tests, 0 échec, mesurée par le workflow sur l'arbre d'avant la retouche (*supposé* inchangé : seul le libellé d'un test unitaire a changé).
> - **CI** de `c83e17f` : aucun contrôle enregistré au relevé de 22:10 UTC. La poussée de ce handoff l'annule ; la CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

Reprendre B55 à l'étape (3), **#497** : plan au § 1.58 de `docs/feuille-de-route.md`, forme F497 (M817).
- Étendre `tests/mesures/regle_absolue_permutation.R` aux 50 clés `table_unique/` de R21 et R22, et à `exposition/resultat/exposition/exposition_centrale`.
- Vingt-trois permutations ; plage de graines réservée dans `tests/controles/graines_admises.csv`.
- Circuit 3 ; le workflow `circuit-technique` est possible sur ordre du mainteneur. Il l'a donné pour #500, pas encore pour #497.

Ensuite :
- (4) #496, après (3), avec l'avis d'`actuary-approfondi` ;
- (5) passage unique de `docwriter`, dans l'ordre #498, #494, #500, #497, #496 ;
- (6) revue finale ;
- (7) consignation de fin et sortie du brouillon.

Hors branche, deux correctifs rapides décidés sont à faire depuis `main`. Fusionner `main` dans B55 après chacun ; la fusion périme ce handoff.
- `repo:` pour #503 et #506 (M829). La PR #505 est fusionnée, rien ne bloque.
- `tests:` pour #504 et #507 (M830, M831).

## 2. En cours, et pourquoi

Aucun travail non commité (`git status` vide). Ce qui n'est écrit nulle part ailleurs :

- **#494** : la prémisse lisait mal `CONDITIONS_EVALUATION_MOTIFS`. Le défaut ne se reproduit pas (commentaire 7532147071 sur #494). Pour `docwriter`, d'après la surface d'impact du commit `1728205` :
  - la « Limite connue (issue #494) » de `docs/latex/doc_outil_tables.tex:8787` est fausse ;
  - il faut ajouter `MOTIF_MANQUANT_CLES` au catalogue `fonctions-donnees` (119 → 120 noms) et retirer sa ligne de `tests/concordance_attente.csv`, sinon la concordance compte un succès inattendu.
- **Ligne de commentaire `tests/reference/R22.tsv:31`** : elle porte l'ancienne `EMPREINTE_CODE` (`340a56eb…`, désormais `c0192541…`). Elle est traitée comme jeton et n'est pas comparée. Elle ne change qu'à une régression sur la CI ; aucune action dans B55.
- **Écart de décompte** : l'audit de la reprise de #494 a compté 811 tests de reproductibilité sur sa copie `git archive`, contre 810 dans l'arbre. La cause n'est pas isolée (*supposé* : environnement hors dépôt git). À confirmer sur la CI.
- **Avertissements** : la batterie unitaire affiche « There were 50 or more warnings ». Ils n'ont pas été examinés (*supposé* antérieur à B55).
- **`actuary`** a confirmé :
  - pour #500 : tolérance de 1e-14 maintenue, jeu conservé ;
  - pour #494 : la question d'un appel sans rôle de clé est inatteignable par `construire_table()`, aucune issue n'est à créer.

## 3. En attente du mainteneur

- Ordre éventuel du workflow `circuit-technique` pour #497.
- Précision du § 3 de `docs/agents/routage.md` (M833 : les fermetures ne comptent pas dans le lot), à porter au prochain commit `claude:`. Elle n'a pas encore été faite.

## 4. Renvois

- **PR #508** : le corps porte les lignes d'escalades et de relances, l'avancement et le bilan du journal ; `controle_bilan_journal.sh 508` au statut 0.
- **Commits** :
  - `2ada301` : point d'étape, M829 à M835 ;
  - `ce08c05` : fusion de `main` après la PR #505 (#501) ;
  - `1728205` : #494 ;
  - `c83e17f` : #500.
- **Run du workflow** : `wf_0d4f5541-423` (#500).
- **Issues créées** : #506 et #507 (I1 et I2 du point d'étape).
- **Feuille de route** : § 1.58 (plan), § 4 (M829 à M835 ; prochain numéro libre : M836).

## 5. Skills, agents et workflows suggérés

- Pour #497 :
  - le workflow `circuit-technique 497`, si le mainteneur l'ordonne ;
  - sinon `coder`, puis `audit` léger.
- Pour #496 : `actuary-approfondi` (avis de classe) ; `architect-approfondi` annote l'ADR 0009.
- Pour (6) : `audit` à l'effort `high`, avec `/code-review`. Joindre la CI de la tête au brief et lancer les témoins aussi sous `GITHUB_ACTIONS=true` (M832).
