# Handoff — claude/marge (12/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `602e87a` (parent de ce commit), égale à `origin/claude/marge`, arbre propre ; PR brouillon #537.
>
> **Batteries** sous `LC_ALL=C.UTF-8`, sur l'arbre de `602e87a`, mesurées par `coder-approfondi` puis par `audit` sur un clone isolé ; non relancées par la session :
> - unitaires : 7224 / 0 / 0 ;
> - reproductibilité : 916 / 0 / 3 échecs attendus (R25, R26, R27 : « fichier de référence absent ») ;
> - concordance `--strict` : 962 / 0 / 51.
>
> **CI** :
> - `1362b6e` : les huit contrôles du push sont `success`. Le contrôle « Références (R 4.3.3) » en `failure` est l'exécution de régénération 49018429238, dont l'échec était attendu (R25 à R27 sans fichier).
> - `602e87a` : pas encore vérifiée.
> - Exécution de **création** 49026773398 (mode `creation`, R25, R26, R27, sur `602e87a`) : lancée à 21:11 UTC, en cours à la rédaction.

## 1. Suite prévue

(R) est en cours, après le visa du mainteneur (M929) :

| Étape | Commit | Contenu |
|---|---|---|
| plans | `03cde6c` | plans R25 à R27 |
| correction #485 | `1362b6e` | écho de `effet_structure` et des `structure_*` |
| régénération | `602e87a` | 12 références R10, R13, R15 à R24 régénérées, transitions closes |

**Prochaine action** : récupérer l'artefact de l'exécution 49026773398 :
- `gh api repos/Gerard-Garey/outil_tables/actions/runs/49026773398/artifacts`, puis `…/actions/artifacts/<id>/zip` ;
- vérifier `md5sum -c MD5SUMS` ;
- lire `execution.txt` et `ecarts.txt` : R25 à R27 en « création », et les 24 autres en « comparaison réussie ».

**Présenter au mainteneur les valeurs de R25 à R27 avant de les verser** : c'est sa demande (« Viser, CI ensuite » : diff réel présenté avant versement). En particulier :
- les tables finales de R25 (F majorée et plafonnée) et de R26 (table unique abattue) ;
- l'effet de structure de R26 (`actuary-approfondi` a mesuré G = 0,98676 à 0 % et 0,98769 à 2 %) ;
- l'avertissement `marge_usage_best_estimate` de R25.

Après son accord, commit `tests:` sur le précédent `ca65006` (B58) :
- copier R25.tsv, R26.tsv et R27.tsv, puis contrôler par `cmp` ;
- `SANS_REFERENCE <- character(0)`, avec le commentaire « vide depuis la création de R25 à R27… » ;
- les 8 lignes de `CONSTATS_HORS_PLATEFORME` de R25 et R26 sont alors contrôlées contre les fichiers ;
- batteries attendues : 0 échec attendu en reproductibilité.

Passer ensuite par un audit léger, puis demander à `architect` :
- d'annoter l'ADR 0009 : règle d'homonymie bornée aux colonnes de clé (M938), Q-A1 en 1e-12 avec garde exacte, 69 classes nouvelles (65 + 4 clés exactes `table_unique/parametres/structure_*`), conditions de remesure reformulées, règle absolue à échelle nulle en piste ouverte avec une issue proposée (`enhancement`, `needs-triage` ; créée par la session, accord du mainteneur du 12/12/2026) ;
- d'annoter l'ADR 0024 : point 13.3 (quatre écarts de plan) et point 13.1 (écho de `parametres`) ;
- de consigner (R) au § 1.62 et la décision « corriger l'écho #485 avant (R) » au § 4 (prochain numéro libre **M941**).

Puis (5) `docwriter`, (6) revue finale complète, (7) consignation de fin, handoff et sortie du brouillon (§ 1.62, ordre des étapes).

## 2. En cours, et pourquoi

Rien de non commité. Points absents des autres documents :

- **Garde #529** (`tests/test_reproductibilite.R`) : elle ne compare plus les colonnes renommées à l'ancienne référence, chemins absents depuis la régénération. L'équivalence des renommages a été vérifiée une fois, par deux scripts de classement du diff (coder, audit) : type, longueur et valeurs identiques.
- **Questions de coder confirmées par `actuary`** :
  - `SANS_REFERENCE` : R26 → #485 (protège aussi #530) ;
  - ordre non canonique de `usage_declare` dans R25 et R27 : voulu, exception de canonisation, aucune valeur n'en dépend (mesuré).
- **Régénération 49018429238** : le processeur consigné de R23 et R24 passe de Intel Xeon à AMD EPYC (consigné sans contrôle).
- **Reste ouvert** :
  - l'observation d'`actuary` sur `dernier_age_valeur` (lecture `imprimee`) ;
  - TeX Live à installer avant (5).
- **Scratchpad** : l'ancien répertoire `/tmp/claude-0/s/991722556247/scratchpad/` (artefact `regen/`, scripts de classement et d'audit) a survécu au redémarrage du conteneur, sans garantie. Le nouveau est `/tmp/claude-0/s/350259135538/scratchpad/`.

## 3. En attente du mainteneur

- **Accord sur les valeurs de R25 à R27** produites par l'exécution 49026773398, avant leur versement (§ 1).
- **Toujours ouverts** :
  - issue proposée sur la pente négative Coale-Kisker ;
  - issue à rédiger sur la couche texte des extraits du JOUE ;
  - question (Q2) de l'ADR 0024 ;
  - lieu des statuts (hors B59) ;
  - questions sur les textes de #530, avant (5).

## 4. Renvois

- PR #537.
- Commits de cette session après le handoff `d699d37` : `03cde6c` (plans), `1362b6e` (#485, écho), `602e87a` (régénération) ; leurs messages portent les tableaux avant / après et les surfaces d'impact documentaire.
- Exécutions : régénération 49018429238, création 49026773398.
- Décisions du mainteneur du 12/12/2026, non encore numérotées, à consigner :
  - visa de (R) : plans avec écarts, création sur la CI après présentation, constats hors plateforme, graine, règle absolue en piste avec issue ;
  - correction de l'écho #485 avant (R) ;
  - versement des 12 références régénérées après présentation du diff.
- Feuille de route § 1.62, M930 à M940 ; ADR 0024 et 0009.

## 5. Skills, agents et workflows suggérés

- La session pour la création sur la CI et le commit de référence (jamais un agent) ; `coder-approfondi` pour le vidage de `SANS_REFERENCE` ; `audit` léger.
- `architect` pour les annotations des ADR 0009 et 0024 et la consignation.
- Ensuite : `docwriter` (#530, #529, #485), `actuary-approfondi`, `regulatory-approfondi`, `audit` effort `high` et `/code-review` à (6).
- Fable : 2 consultations sur 3 consommées pour B59.

## Annexe — diff des plans définitifs de R25 à R27 (versé au commit `03cde6c`, gardé pour mémoire) (`tests/reference/outils_reference.R`, base `ca629d3`, sortie de `diff`)

```
1338c1338
<                            comparaison = NULL, validite_usage = NULL) {
---
>                            marge = NULL, comparaison = NULL, validite_usage = NULL) {
1346a1347
>   if (!is.null(marge)) etapes$marge <- marge
1516a1518,1581
>   # R25 (#530 ; ADR 0024, point 13.3 ; plan définitif d'actuary-approfondi,
>   # étape (R) de B59) : plan de R18 avec l'étape marge sur l'échelle qx ;
>   # désignateurs dans l'ordre H, F, inverse de celui de x$table (comme R18) ;
>   # k = 1 pour H (table neutre sous une marge non neutre : intensite_analytique
>   # NULL pour toutes les tables, point 17 (v)) et k = 1,2 pour F (q' plafonnés
>   # à 1 de 120 à 129 ans, règle plafonnement_un ; inversion F > H de 116 à
>   # 124 ans ; égalité à 125 ans, dernier âge de H) ; effet restitué aux taux 0
>   # et 2 % (distincts de ceux de la sensibilité, 0 et 2,5 %), à échoir (la
>   # convention échue porterait facteur_apres et rapport en classe 1e-10 :
>   # facteur de quelques millièmes à 119 ans, q' = 0,9971 ; mesure du mode b59,
>   # étape (R) de B59) ; usage déclaré tarification et best estimate
>   # (avertissement marge_usage_best_estimate) ; valeurs illustratives, non
>   # calibrées.
>   marge_r25 <- list(echelle = "qx", cle_sexe = c("H", "F"), cle_segment = character(0), facteur = c(1, 1.2),
>                     provenance_facteur = c("facteur illustratif de la référence R25 (marge neutre sur la table H), jeu simulé, non calibré",
>                                            "facteur illustratif de la référence R25 (majoration de 20 % des q_x de la table F), jeu simulé, non calibré"),
>                     taux_techniques = c(0, 0.02), convention_paiement = "a_echoir")
>   validite_usage_r25 <- list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
>                              usage_declare = c("tarification", "best_estimate"))
>   # R26 (#530, #485 ; ADR 0024, points 7 et 13.3 ; plan définitif
>   # d'actuary-approfondi, étape (R) de B59) : plan de R21 avec une structure
>   # par sexe déclarée (âges 60 à 95 au pas de 5, effectifs du point 13.3,
>   # taux 0 et 2 %, à échoir) et l'étape marge sur l'échelle intensite, k = 0,9
>   # sur la table unique (abattement ; q = 1 conservé au dernier âge), effet
>   # restitué aux taux 0 et 1,5 % sous la convention continue (taux et
>   # convention distincts de ceux de la sensibilité, 0 et 2,5 % échu, et de la
>   # structure, 0 et 2 % à échoir) ; usage déclaré provisions des comptes
>   # sociaux seul (marge non neutre sans best estimate : aucun avertissement) ;
>   # valeurs illustratives, non calibrées.
>   table_unique_r26 <- c(modifyList(table_unique_r21, list(effet_structure = "structure_declaree")),
>                         list(structure_cle_segment = character(0), structure_age = seq(60, 95, 5),
>                              structure_effectif_hommes = c(600, 550, 500, 420, 330, 230, 130, 50),
>                              structure_effectif_femmes = c(400, 420, 450, 460, 450, 400, 300, 160),
>                              structure_provenance = "structure illustrative de la référence R26 (portefeuille de rentiers fictif), jeu simulé, non calibrée",
>                              structure_taux = c(0, 0.02), structure_convention_paiement = "a_echoir"))
>   marge_r26 <- list(echelle = "intensite", cle_sexe = character(0), cle_segment = character(0), facteur = 0.9,
>                     provenance_facteur = "facteur illustratif de la référence R26 (abattement de 10 % de l'intensité de la table unique), jeu simulé, non calibré",
>                     taux_techniques = c(0, 0.015), convention_paiement = "continu")
>   validite_usage_r26 <- list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
>                              usage_declare = "provisions_comptes_sociaux")
>   # R27 (#529, #530 ; ADR 0024, points 8 et 13.3 ; plan définitif
>   # d'actuary-approfondi, étape (R) de B59) : plan de R23 avec la fermeture
>   # de Kannisto K1 de deux tables de comparaison lues pour les hommes : TH
>   # 00-02 (raccordement 100, âges imprimés remplacés de 100 à 109 et
>   # extrapolés de 110 à 119, âge de fin 120 ; lue avec et sans ses décalages
>   # d'âge) et la table importée de R8 (raccordement 91, dernier âge imprimé +
>   # 1, âges extrapolés seuls, âge de fin 125 > 120, dernier âge de la table
>   # d'expérience H) ; et une marge neutre (k = 1 pour H et F, échelle
>   # intensite : copie à k = 1, six premiers éléments de x$table identiques à
>   # ceux de R23) sous un usage qui comprend le best estimate (aucun
>   # avertissement) ; taux et convention de l'effet (0 et 1 %, continue)
>   # distincts de ceux de la sensibilité et de la comparaison ; valeurs
>   # illustratives, non calibrées.
>   comparaison_r27 <- c(modifyList(comparaison_r23, list(methode_fermeture_comparaison = "kannisto_k1")),
>                        list(fermeture_table = c("th0002", "tv"), fermeture_sexe_table = c("H", "H"),
>                             fermeture_age_raccordement = c(100, 91), fermeture_age_fin_table = c(120, 125),
>                             fermeture_provenance_age_fin_table = c("âge de fin illustratif de la référence R27 (TH 00-02), non calibré",
>                                                                    "âge de fin illustratif de la référence R27 (table importée de R8), jeu simulé, non calibré"),
>                             fermeture_age_min_ajustement = c(85, 75), fermeture_age_max_ajustement = c(99, 90)))
>   marge_r27 <- list(echelle = "intensite", cle_sexe = c("H", "F"), cle_segment = character(0), facteur = c(1, 1),
>                     provenance_facteur = c("marge neutre de la référence R27 (table H)", "marge neutre de la référence R27 (table F)"),
>                     taux_techniques = c(0, 0.01), convention_paiement = "continu")
>   validite_usage_r27 <- modifyList(validite_usage_r23,
>                                    list(usage_declare = c("provisions_comptes_sociaux", "tarification", "best_estimate")))
1673c1738,1761
<             tables_reference = tables_reference_r23))
---
>             tables_reference = tables_reference_r23),
>     # R25 à R27 (#530, #529, #485 ; ADR 0024, point 13.3 ; plans définitifs
>     # d'actuary-approfondi de l'étape (R) de B59) : même entrée que leurs
>     # parents (jeu_reference()) ; R25 et R26 : réemploi de
>     # GRAINE_MONTE_CARLO_R15 déclaré comme pour R18 à R21 (validation lissée
>     # identique à celle de R18 et de R21 : la marge suit table_unique, la
>     # validation lit la table lissée) ; R27 : aucune étape aléatoire, aucune
>     # graine. Création à l'étape (R) de B59, sur la CI, après visa du
>     # mainteneur (références nouvelles, M929).
>     R25 = p("R25", "plan de R18 avec une marge sur q_x (k = 1 pour H, table neutre ; k = 1,2 pour F, q_x plafonnés à 1 de 120 à 129 ans), effet restitué (q_x, espérances, facteurs de rente aux taux 0 et 2 %, à échoir), usage déclaré tarification et best estimate (avertissement marge_usage_best_estimate)",
>             plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, coherence = coherence_r15,
>                            validation = validation_lissee, graine = GRAINE_MONTE_CARLO_R15, fermeture = fermeture_r18,
>                            marge = marge_r25, validite_usage = validite_usage_r25),
>             tables_reference = tables_reference_r8),
>     R26 = p("R26", "plan de R21 avec une structure par sexe déclarée (âges 60 à 95, taux 0 et 2 %, à échoir : effet de structure A^U / A^S par âge et global) et une marge sur l'intensité de la table unique (k = 0,9, effet restitué aux taux 0 et 1,5 %, continu), usage déclaré provisions des comptes sociaux (aucun avertissement)",
>             plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, coherence = coherence_r15,
>                            validation = validation_lissee, graine = GRAINE_MONTE_CARLO_R15, fermeture = fermeture_r19,
>                            table_unique = table_unique_r26, marge = marge_r26, validite_usage = validite_usage_r26),
>             tables_reference = tables_reference_r8),
>     R27 = p("R27", "plan de R23 avec la fermeture de Kannisto K1 de deux tables de comparaison lues pour les hommes (TH 00-02 : raccordement 100, ajustement 85 à 99, âge de fin 120, lue avec et sans décalages ; table importée de R8 : raccordement 91, ajustement 75 à 90, âge de fin 125), lectures imprimée et fermée, et une marge neutre (k = 1, intensité, taux 0 et 1 %, continu) sous un usage qui comprend le best estimate (aucun avertissement)",
>             plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, fermeture = fermeture_r19,
>                            marge = marge_r27, comparaison = comparaison_r27, validite_usage = validite_usage_r27),
>             tables_reference = tables_reference_r23)
> )
```
