# Handoff — claude/marge-textes (15/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `9d97170` (parent de ce commit) ; PR #555, encore en brouillon à l'écriture. Ce handoff remplace celui de cours de branche (`fdee07a`).
>
> **Batteries** (conteneur, `LC_ALL=C.UTF-8`) :
>
> | Batterie | Tests | Échecs | Échecs attendus | Mesure |
> |---|---|---|---|---|
> | Unitaires | 7308 | 0 | 0 | `coder`, sur l'arbre de `c53d8fc`, aussi sous `LC_ALL=C` ; `audit` : 7307 / 0 sur `ac34648`, avant le témoin ajouté |
> | Reproductibilité | 955 | 0 | 0 | session sur `0368b87` ; `audit` sur `ac34648` |
> | Concordance `--strict` | 795 | 0 | 0 | session sur `cdc1ad1` |
>
> Depuis, seuls `docs/latex/doc_outil_tables.pdf` (`9d97170`) et le correctif `tests:` `c53d8fc` ont changé ; `c53d8fc` est couvert par la mesure unitaire de `coder` et par l'audit léger. La liste d'attente `tests/concordance_attente.csv` est réduite à son en-tête.
>
> **CI** :
> - `ac34648` : sept contrôles en `success` (*vérifié* par `architect-approfondi`).
> - `c53d8fc` : jobs de batteries `cancelled` par la poussée suivante (`cancel-in-progress`), « Tests (R 4.3.3) » en `failure` par voie de conséquence ; « Documentation » en `success`.
> - `9d97170` : en cours à l'écriture.
>
> La CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

Toutes les étapes du plan de B61 sont faites (§ 1.64 de `docs/feuille-de-route.md`, « Avancement au 15/12/2026 »). Reste la sortie du brouillon (`docs/agents/handoff.md`, « Sortir du brouillon », étapes 3 à 5) :

1. `bash .claude/outils/controle_handoff.sh origin/claude/marge-textes` au statut 0, sortie citée au corps de la PR, case « Handoff à jour » cochée. Le contrôle du bilan est déjà au statut 0 (`controle_bilan_journal.sh 555` ; commentaires 7716793784 et 7728047907).
2. CI verte sur le commit de ce handoff (les jobs de `.github/workflows/ci.yml`).
3. Sortie du brouillon : `gh api -X POST repos/Gerard-Garey/outil_tables/pulls/555/ccr/ready_for_review`, commande citée au corps de la PR.

Si la session qui a écrit ce handoff a fait ces trois étapes, la PR attend la fusion du mainteneur (commit de fusion). Après la fusion, vérifier que #554, #553, #550, #551 et #549 sont fermées.

## 2. En cours, et pourquoi

Rien de non commité. Points qui ne sont écrits qu'ici :

- **PDF** : `pdflatex` est absent du conteneur. Le PDF de `9d97170` est celui de l'artefact « doc_outil_tables » de l'exécution 49493550011, sur `c53d8fc`, copié sans modification.
- **E2.10 de `docs/exigences.md`** : `architect-approfondi` a jugé ce fichier hors de son domaine d'écriture et a rédigé le texte. La session l'a écrit, puis a repris mot pour mot la version corrigée de `regulatory`. Celle-ci ajoute la voie B (M808), la configuration du plan et « A132-18, septième alinéa ». La session a aussi repris, dans l'ADR 0022, l'attribution du hors champ à « M982, M983 ; avis d'`actuary-approfondi` » (observation O1 de `regulatory`).
- **Constats mineurs de la revue finale non corrigés**, à verser dans les issues proposées (a) et (b) (rubrique 3) :
  - R1 d'`audit` ;
  - les six remarques de `/code-review`, toutes sur `tests/controles/table_unique_construite.R` et `codes_usage_hors_donnees.R` ;
  - C2 d'`audit` (`arbre_graines()`, antérieur à B61) ;
  - le renvoi « annotation du 13/12/2026, (e) » de `tests/test_reproductibilite.R:1478-1479` (il faut « troisième annotation, (c) »).
- **Fichiers parasites** `/b_r.log` et `/b_c.log` de la session précédente : ils étaient dans l'ancien conteneur, sans objet ici.

## 3. En attente du mainteneur

- **Fusion de la PR #555**, une fois sortie du brouillon.
- **Création des issues proposées** (a) et (b), rédigées par `architect-approfondi`, texte au § 1.64 de `docs/feuille-de-route.md`. Pour (b) : issue ordinaire ou correctif rapide.
- **Suite après B61**, proposée et non décidée (§ 1.64) : (a) B62 `claude/export-table-finale` (#437, rang 13 *quinquies*, M973), puis une branche de suites (#557, (a), (b), #552 avec #519) ; ou (b) les suites d'abord.
- **Règle proposée** pour l'écart de routage : relever le bilan hors branche d'un point d'étape avant de créer la branche.
- **Aucune décision nouvelle** dans cette session ; prochain numéro libre : M986.

## 4. Renvois

- **PR #555** : corps (rubrique « Session du 15/12/2026 ») ; commentaire 7728047907 (bilan du journal de cette session).
- **Commits de cette session** :

  | Étape | Commit(s) |
  |---|---|
  | fusion de `main` (PR #556) | `47574fa` |
  | (R) R21, R25, R26 ; transitions #550, #549 closes | `0368b87` |
  | (6) #554 | `8bad3d3`, `28a419a` |
  | (6) #553 | `61a0280` |
  | (6) #550 | `085287f`, `68fcaea` |
  | (6) #551 | `a4a5939` |
  | (6) #549 | `ac34648` |
  | (7) corrections d'`actuary` (C1, C2) | `fdd61f7` |
  | (8) consignation, E2.10 | `cdc1ad1` |
  | (7) C1 d'`audit` | `c53d8fc` |
  | PDF | `9d97170` |

- **ADR annotés le 15/12/2026** : 0009, 0022, 0024. **`CONTEXT.md:44`**.
- **Feuille de route** : § 1.64.

## 5. Skills, agents et workflows suggérés

- **Sortie du brouillon** : la session seule (scripts de la rubrique 1).
- **Issues (a) et (b)**, une fois créées : circuit 3 (`coder` → `audit`), ou le workflow `circuit-technique` sur commande du mainteneur. Consulter `regulatory` si l'exemption « pour tous » de `MOTIF` change.
- **Point d'étape après la fusion** : `architect`, ou `architect-approfondi` selon la matrice de `docs/agents/routage.md` (§ 3 ; M974). Relever le bilan hors branche avant de créer la branche suivante.
- Lancer les batteries avec `LC_ALL=C.UTF-8`. Fable : 0/3 consommé pour B61.
