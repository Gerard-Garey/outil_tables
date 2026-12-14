# Handoff — claude/marge-textes (14/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `4a239ce` (parent de ce commit) ; PR brouillon #555. Ce handoff remplace celui de B60 (`7a19ad5`).
>
> **Batteries** (conteneur, `LC_ALL=C.UTF-8`, session, sur `4a239ce`) :
>
> | Batterie | Tests | Échecs | Échecs attendus | Sortie |
> |---|---|---|---|---|
> | Unitaires | 7307 | 0 | 0 | 0 |
> | Reproductibilité | 958 | 0 | 3 (transitions #550 et #549 : R21, R25, R26) | 0 |
> | Concordance `--strict` | 806 | 0 | 3 (`usage_comprend_tarification`, #554 ; `STATUT_ETAT_FINALE_AVANT_MARGE` et `STATUT_ETAT_UNIQUE_AVANT_MARGE`, #550) | 0 |
>
> Unitaires 7307 / 0 aussi sous `LC_ALL=C` (audit). La locale par défaut du conteneur n'est pas UTF-8 : la reproductibilité y compte 957 (T1 sauté). Lancer les batteries avec `LC_ALL=C.UTF-8`.
>
> **CI** :
> - `4a239ce` : six contrôles en `success`, dont « Batteries (R 4.3.3, locale C) », et « Batteries (R 4.3.3, C.UTF-8) » en cours à l'écriture (*vérifié*, `gh api …/commits/4a239ce/check-runs`).
> - `82ff826` : « Batteries (R 4.3.3, locale C) » en échec ; c'est ce que corrige `4a239ce`.
>
> La CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

Les étapes (0) à (5) du plan de B61 sont faites (§ 1.64 de `docs/feuille-de-route.md` et commentaire 7715166067 de la PR #555). Dans l'ordre :

1. **Fusionner `main` dans `claude/marge-textes`.** La PR #556 (correctif rapide `claude:` de M974, matrice de `docs/agents/routage.md`, § 3) a été fusionnée le 14/12/2026 à 17:41:03 UTC, en `232cf9c` (*vérifié*, `gh api …/pulls/556`). Le mainteneur a demandé de ne pas la fusionner dans cette session : c'est la première tâche de la suivante. Fusion par commit de fusion ; un conflit sur `docs/handoff.md` se résout en gardant la version de la branche. La fusion périme ce handoff.
2. **(R)** Régénérer R21, R25 et R26 par le workflow « Références de non-régression » (`.github/workflows/references.yml`) :
   - mode `regeneration`, plans `R21,R25,R26`, motif `#550, #549` ;
   - visas d'`actuary` déjà obtenus, pas de visa du mainteneur (aucune table finale, aucun verdict) ;
   - procédure de B60 : message de `2ca56f6` (MD5SUMS de l'artefact vérifiés, copie par `cmp`, contrôle d'`audit` que les transitions appliquées aux références d'avant donnent exactement les nouvelles) ;
   - fermer les transitions #550 et #549 (`TRANSITIONS_EN_COURS` vide, `transition_550()`, `transition_549()` et leurs constantes retirées, reproductibilité 958 → 955 attendu, *supposé*).
3. **(6)** Passage unique de `docwriter` : un commit `docs:` par issue, dans l'ordre #554, #553, #550, #551, #549. Les surfaces d'impact sont dans les messages de commit. Le PDF `docs/latex/doc_outil_tables.pdf` n'a pas été recompilé depuis `82ff826` (pdflatex absent du conteneur) : le recompiler, ou reprendre l'artefact du job « Documentation ».
4. **(7)** Revue finale complète (règle 10) : `audit` en effort `high` et `/code-review` ; `regulatory` sur #549 ; validation de fin d'`actuary`.
5. **(8)** Consignation de fin par `architect-approfondi` (M974). Annotations à porter : `CONTEXT.md:44`, ADR 0022 (points 4.1 et 15.3, (h1), (h6)), E2.10 de `docs/exigences.md` (texte proposé par `actuary-approfondi`, commentaire 7705407886 de #549), ADR 0024 (point 6.2), ADR 0009 (condition (iii) exécutable, A8).
6. Handoff de fin de branche, puis sortie du brouillon (`docs/agents/handoff.md`).

## 2. En cours, et pourquoi

Rien de non commité. Points qui ne sont écrits nulle part ailleurs, ou seulement en partie :

- **Constats mineurs laissés ouverts**, à trancher à la revue finale (7), corriger ou proposer en issue :
  - **R1** (audit, reprise de #549) : la garde des relais de `tests/controles/table_unique_construite.R` (`relais_definis()`) n'examine que la dernière instruction d'un bloc `{ }`. Sans risque actuel : `refus_plan` n'a pas de bloc (`R/construire_table.R:867-868`).
  - **C1** (audit, correctif de locale C) : le message « exception périmée » (`tests/controles/table_unique_construite.R`, vers 259-260) laisse `exceptions$fichier` et `exceptions$fonction` marqués UTF-8 ; le libellé est abîmé sous `LC_ALL=C` si un nom n'est pas en ASCII. Même remarque pour `tx$fonction[g]` (vers 245).
  - **C2** (audit, même correctif) : `arbre_graines()` (`tests/unitaires/test_controles_depot_code.R:444-448`) écrit sans `enc2utf8()` ni `useBytes`, comme `modules_temoins()` avant `4a239ce`. Un futur témoin non ASCII y serait faussé sous `LC_ALL=C`.
- **Divergence sur les décomptes** : `regulatory` comptait 23 occurrences dans le champ intermédiaire de A2, `actuary-approfondi` 17. M983 a tranché pour 17 (refus en cours d'étape hors champ).
- **Bilan hors branche** : le rapport de point d'étape d'`architect` (fiche de base, écart de routage) a été rendu avant la création de la branche (15:27:31 UTC). Son bilan hors branche n'a pas été relevé avant la création : écart à consigner en (8).
- **Fichiers parasites hors du dépôt** : `/b_r.log` et `/b_c.log`, créés par erreur à la racine du conteneur par une commande de la session. Leur suppression a été refusée par la vérification de sécurité. Sans effet sur le dépôt.
- **Scratchpad** : les copies d'audit et les scripts de mesure des agents sont sous `/tmp/claude-0/s/601098880573/scratchpad/`. Ils disparaissent avec le conteneur ; tout ce qui sert est publié en commentaire de PR ou d'issue.

## 3. En attente du mainteneur

- **Fusion de `main` dans la branche** : demandée pour la session suivante (rubrique 1).
- Aucune décision en attente. Décisions de la session : M969 à M985 (§ 4 de `docs/feuille-de-route.md` ; prochain numéro libre M986). Issue créée : #557 (M985).
- **Toujours ouverts, hors plan** : #545, #546 (`claude/comparaison-suites`) ; #547 ; #552 avec #519 (M972) ; #557 (après B61).

## 4. Renvois

- **PR #555**, commentaires de la session :
  - 7715166067 : avancement des étapes (0) à (5), escalades, points à suivre ;
  - 7716793784 : bilan du journal (`controle_bilan_journal.sh 555` au statut 0).
- **Avis de (0′)** :
  - `regulatory` : 7705154931 et 7705163744 de #549 ;
  - `actuary-approfondi` : 7705406959 de #550, 7705407432 de #551, 7705407886 de #549.
- **Commits** (tableaux avant / après, visas et surfaces d'impact dans les messages) :

  | Étape | Commit(s) |
  |---|---|
  | (0) point d'étape | `8010be5` |
  | (0′) et M982 à M985 | `0d0a167` |
  | (1) #554 | `70ab552` |
  | (2) #553 | `88b30a9` |
  | (3) #550 | `27533c6` |
  | (4) #551 | `fb6b5d8` |
  | (5) #549 | `c5e5f62`, `82ff826` (`docs:` minimal, A6) |
  | correctif de la locale C | `4a239ce` |

- **PR #556** : fusionnée en `232cf9c`.
- **Feuille de route** : § 1.64 (plan de B61) ; § 4, M969 à M985.

## 5. Skills, agents et workflows suggérés

- **(R)** : la session seule (`gh api -X POST repos/Gerard-Garey/outil_tables/actions/workflows/references.yml/dispatches`, *supposé*, à vérifier), puis `audit` pour le contrôle des transitions.
- **(6)** : `docwriter`, une consultation par issue.
- **(7)** : `audit` (effort `high`), `/code-review`, `regulatory`, `actuary` ; mesures sur copie (`git archive`), jamais par `checkout` dans l'arbre.
- **(8)** : `architect-approfondi`.
- Lancer les batteries et briefer les agents avec `LC_ALL=C.UTF-8` ; donner à chaque agent un dossier `mktemp -d` propre.
- **Fable** : 0/3 consommé pour B61.
