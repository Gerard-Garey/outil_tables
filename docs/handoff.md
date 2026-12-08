# Handoff — claude/table-unique (08/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `28d4e94` (parent du commit de ce handoff), égale à `origin/claude/table-unique` ; PR #493 en brouillon.
> - Batteries sur l'état final du code (`b441df9` pour `R/`, références à `6316290`), sous `LC_ALL=C.UTF-8`, `TABLEXP_FILS=2` : unitaires 6528 tests, 0 échec (*rapporté* par `coder-approfondi`, arbre de `b441df9`) ; reproductibilité 811 tests, 0 échec, 0 échec attendu (mesuré par la session sur une copie de l'arbre de `6316290`) ; concordance `--strict` 721 tests, 0 échec, 0 échec attendu, liste d'attente vide (*rapporté* par `docwriter` sur l'arbre de `28d4e94`).
> - CI : `a01d2b1` en cours au relevé (« Absence de Java », « Contrôles du dépôt », « Documentation » `success`) ; la CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

Il reste l'étape (7) du § 1.56 de `docs/feuille-de-route.md`, consignation de fin, puis la sortie du brouillon :

1. **Consignation de fin de B53 par `architect`** (première action), avec :
   - **M810** : N1 (a), `niveau` requis sous `population_regroupee` (décision du 07/12/2026) ; grain du diagnostic (E-2), âge et, sous `par_annee`, année (décision du 08/12/2026) ; numéros suivants pour le visa de R21 et R22 (08/12/2026) ;
   - annotations de l'ADR 0022 :
     - point 7.3, dernière phrase : il n'y a pas de colonne `sexe` à NA ; la colonne est `segment` (relevé de `docwriter`, #492) ;
     - point 8.2 : la mention (h4) `table_unique_par_sexe` n'est imprimée que si l'étape `fermeture` est au plan (`b441df9`) ;
     - point 15.3 : écarts aux textes (h2), visés par `actuary` ;
     - point 15.4 : forme `sans_objet` des triplets sur `sexe` sous la nature `unique`, et cas sans exposition centrale, confirmés par `actuary` le 08/12/2026 ;
   - amendements de `docs/exigences.md` (E2.7, E2.10) et de `CONTEXT.md` (« Sexe non renseigné ») : textes en rubrique 2, à reporter par la session avec les numéros M ; décider s'ils vont dans le commit de consignation ;
   - feuille de route : § 1.56 (étapes faites), § 2, § 3, § 4.
2. Puis, selon `docs/agents/handoff.md`, « Sortir du brouillon » :
   - handoff de fin de branche ;
   - `bash .claude/outils/controle_handoff.sh origin/claude/table-unique` ;
   - CI verte (quatre jobs) ;
   - case « Handoff à jour » de la PR ;
   - `gh api -X POST repos/Gerard-Garey/outil_tables/pulls/493/ccr/ready_for_review`.
   La revue finale (règle 10) est faite : toute nouvelle correction de code serait revue sur son diff.

## 2. En cours, et pourquoi

Rien de non commité. Ce qui n'est écrit nulle part ailleurs :

- **Fait depuis le handoff précédent (`5d68e68`)**, dans l'ordre :
  - (R) : plans `3faaa3b` ; ADR 0009 annotée `a926e93` ; tolérances `7df2532` ; création de R21 et R22 `5f049f9`, run 48015338000, visa du mainteneur du 08/12/2026 ;
  - (4) : `docwriter`, une consultation par issue : `6948986` (#450), `3a8bc15` (#492), `1e838eb` (#491), `af9bd0d` (#484), `715d1fc` (#475), chacune avec son commit `tests:` de liste d'attente ;
  - (5) : validation d'`actuary-approfondi`, conforme avec trois majeurs, corrigés en `2bfe99d` et revalidés conformes ;
  - (6) : `regulatory-approfondi`, conforme, aucun écart ;
  - (7) : revue finale, `audit` en effort `high` et `/code-review high`, conforme avec réserves. Les constats mineurs C1 à C4 ont été tranchés par `actuary` et corrigés par `coder-approfondi` (`e425d9b` pour #484, `b441df9` pour #450, audit léger conforme). R22 a été régénérée sur la CI (`6316290`, run 48039901337, visa d'`actuary`, texte de statut). La documentation suit en `a01d2b1` et `28d4e94`, validée par `actuary`.
- **Amendements rédigés par `actuary` le 08/12/2026, non reportés.** Les « M… » sont à numéroter à la consignation ; les textes se lisent à la lettre :
  - **E2.7** (`docs/exigences.md:23`) remplacer la phrase « un diagnostic de l'informativité de l'absence est restitué : … comparateur estimé. » par : « un diagnostic de l'informativité de l'absence est restitué, par segment : par âge, part de ces lignes dans les événements et dans l'exposition ; sur l'ensemble des âges, rapport observés / attendus de ces lignes sous les taux de Poisson des lignes renseignées, standardisé au grain de la table d'exposition du plan (âge et, sous une table par année, année ; décision du mainteneur du 08/12/2026, M…), avec l'intervalle exact de Poisson des observés au niveau déclaré `niveau` (E2.10), comparateur estimé, couverture non garantie, sans verdict ; sans exposition centrale, seuls les observés sont restitués, sans attendus ni intervalle, aucun attendu binomial n'étant substitué. » (la dernière proposition, « sans exposition centrale… », est facultative, au choix du mainteneur).
  - **`CONTEXT.md:47`**, « Sexe non renseigné » :
    - en-tête : « (terme ajouté le 07/12/2026, précisé le 08/12/2026 ; E2.7 amendée ; ADR 0022, point 6.4 ; M804, M806, M…) » ;
    - fin de l'entrée : « … accompagné d'un diagnostic de l'informativité de l'absence, par segment (parts par âge ; rapport observés / attendus standardisé au grain de la table d'exposition du plan — âge et, sous une table par année, année —, intervalle exact de Poisson au niveau déclaré, comparateur estimé ; E-2). »
  - **E2.10** (`docs/exigences.md:26`) :
    - (a) « **Voie B** : plan sans le sexe dans la segmentation, étape sous la population regroupée, sans autre paramètre ; » devient « **Voie B** : plan sans le sexe dans la segmentation, étape sous la population regroupée, avec pour seul autre paramètre le niveau `niveau` de l'intervalle exact de Poisson du diagnostic de l'informativité de l'absence du sexe (E2.7), déclaré sans valeur par défaut, dans le domaine de `niveau_admis()`, requis même sans rôle `sexe`, où il est sans effet, ce que le rapport figé dit (N1 (a), décision du mainteneur du 07/12/2026, M…) ; » ;
    - (b) « **Documentation** » : remplacer l'énoncé du choc par « elle énonce, comme résultat exact (algèbre, sur la règle sans arrondi ; sous `unite`, à l'arrondi près), sous q < 1 et k q < 1 pour chaque sexe, qu'en l_x, aux âges x ≥ x0 et sous q^H ≥ q^F aux âges de x0 à x, un choc multiplicatif k appliqué à la table unique est au moins aussi défavorable que le même choc appliqué à chaque sexe avant combinaison (q'^U_x ≤ k q^U_x si k > 1, pour un risque de décès ; q'^U_x ≥ k q^U_x si k < 1, pour un risque de longévité ; égalité en x0), et qu'en deçà de x0 le sens se renverse (sous q^H ≥ q^F aux âges de x à x0 − 1 : q'^U_x ≥ k q^U_x si k > 1, l'inverse si k < 1) ; en q_x, l'égalité q'^U_x = k q^U_x vaut à tout âge ; elle énonce aussi, au statut d'interprétation, qu'une table unique employée se choque directement ; » ;
    - (c), facultatif (observation O2 de `regulatory`) : « règlement délégué 2015/35 » devient « règlement délégué (UE) 2015/35 ».
- **Écarts relevés, non retenus** :
  - témoin de la branche de `defauts_constats()` qui saute un plan de `SANS_REFERENCE` sans fichier : branche dormante depuis `5f049f9` (mineur d'`audit`) ;
  - L0 sous-normal sans annulation, admis : précision relative de l^U dégradée, q^U intacts (observation d'`actuary`, sans portée pratique) ;
  - `%g` sur un L0 dénormal affiche la valeur stockée (9.99989e-321 pour 1e-320) : exact.
- **Conteneur** : une batterie à la fois, `TABLEXP_FILS=2`, mesures des agents sur copie `git archive` ; la session a commité avant la fin de chaque audit léger, pour protéger le travail. Chaque audit a confirmé que le code commité était identique au diff audité.
- **Fable** : 1/3 pour B53, inchangé.

## 3. En attente du mainteneur

- **Issues proposées, non créées** (texte dans les comptes rendus, à rédiger à la création, corps « Rédigé par l'agent … (IA) ») :
  1. `exposition/resultat/exposition/exposition_centrale` (1e-14) : marge de 1,6 à 1,9 sous permutation, contraire à la règle des dix fois de l'ADR 0009 (`actuary` ; ADR 0009, annotation du 08/12/2026, (i)) ;
  2. script `tests/mesures/` des tolérances de `table_unique` (R21, R22) : les mesures d'`actuary` sont hors dépôt (`coder`) ;
  3. légende de `tab:tolerances` à la limite de TeX (« Dimension too large ») (`docwriter`) ;
  4. `sec:verifications-construction` attribue à `test_construire_table.R` neuf refus de `valider_plan()` testés ailleurs (`docwriter`) ;
  5. test numérique de l'identité à trois groupes de la voie B (`docwriter`, soutenu par `actuary`).
- **Choix sur les amendements** (rubrique 2) : proposition facultative d'E2.7 (« sans exposition centrale… ») et E2.10 (c).
- **Branche assignée `ccr-136a593c-kgbaur`** encore présente sur `origin` : sa suppression (`git push origin --delete`) a été refusée par les permissions de la session ; à supprimer par le mainteneur.
- Toujours ouvert, non bloquant pour B53 : session « Accès_complet » pour #483 (relecture de II.3, ADR 0022, point 15.4).

## 4. Renvois

- PR #493 ; plan : § 1.56 de `docs/feuille-de-route.md`.
- ADR 0022 ; ADR 0009, annotation du 08/12/2026 (`a926e93`).
- Références : R21 et R22 créées en `5f049f9` (run 48015338000) ; R22 régénérée en `6316290` (run 48039901337).
- Commits de code de la reprise : `e425d9b` (#484), `b441df9` (#450). Chaque message porte son tableau avant / après et sa surface d'impact.
- Commentaire posté sur #490 : 7510430224 (décalage des en-têtes à R1 à R22).
- `EMPREINTE_CODE` : `340a56ebfbf6c7b4ff72d101f09a9fda` (depuis `b441df9`).

## 5. Skills, agents et workflows suggérés

- `architect` pour la consignation de fin (M810, annotations de l'ADR 0022, feuille de route), avec les textes de la rubrique 2 pour `docs/exigences.md` et `CONTEXT.md`.
- `docs/agents/handoff.md`, « Sortir du brouillon », pour le handoff de fin et la sortie du brouillon.
- Aucun nouvel agent de vérification n'est requis si la consignation ne touche que `docs/` hors `docs/latex/`. Si elle change le fond d'E2.7 ou d'E2.10 au-delà des textes visés, `actuary` les relit.
