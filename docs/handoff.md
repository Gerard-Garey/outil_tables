# Handoff — claude/marge (12/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `ca629d3` (parent de ce commit), égale à `origin/claude/marge`, arbre propre ; PR brouillon #537.
>
> **Batteries** sous `LC_ALL=C.UTF-8`, sur l'état de `bb4fcf9` (dernier commit de code ; `ca629d3` ne touche que `CONTEXT.md` et la feuille de route) :
> - unitaires : 7223 / 0 / 0, mesurées par `coder-approfondi` ;
> - reproductibilité : 870 / 0 / 12 attendus, mesurées par `coder-approfondi` puis remesurées par `actuary-approfondi` sur une copie de `ca629d3` ;
> - concordance `--strict` : 962 / 0 / 51, mesurées par la session.
>
> **CI** de `ca629d3` : sept contrôles `success` (`gh api …/commits/ca629d3/check-runs`).

## 1. Suite prévue

B59 est à l'arrêt de **(R) au visa du mainteneur** (M929). P1 à P5 sont faits et consignés, M937 à M940 appliqués (`bb4fcf9`, `ca629d3`).

Le plan des références est rendu par `actuary-approfondi`. Le code est en annexe ci-dessous et le résumé au § 3. **Il n'est ni commité ni consigné.**

**Prochaine action** : présenter au mainteneur les points du § 3 et obtenir son visa. Ensuite, dans cet ordre :

1. **Commit des plans** (`tests:`), par `coder-approfondi` puis `audit` léger :
   - ajouter le diff de l'annexe à `plans_reference()` de `tests/reference/outils_reference.R` ;
   - inscrire R25 à R27 dans `SANS_REFERENCE` ;
   - étendre aux références R25 et R26 la ligne `22011201` de `tests/controles/graines_admises.csv` (réemploi de `GRAINE_MONTE_CARLO_R15`) ;
   - ajouter `CONSTATS_HORS_PLATEFORME` : `rep("R25", 4L)` et `rep("R26", 4L)` sur `CHEMINS_RECOPIES_Q` ;
   - poser les invariants entre références :
     - R25 contre R18, hors `marge` et `x$table` ;
     - R26 contre R21, hors `effet_structure_valeur(_ages)`, `marge` et `x$table` ;
     - R27 contre R23 : six éléments de `x$table` et lignes `imprimee` exacts ;
   - faire lire `PLANS_B59` par le mode `b59` depuis `plans_reference()`, puis le remesurer ;
   - vérifier le décompte `n_imp` de `garde_qx_imprimes()` sous R27 définitive (âge de fin 125).
2. **CI en mode `regeneration`** sur les 12 références en transition : R10, R13, R15 à R24. R25 à R27 y échouent « fichier commité absent », ce qui est attendu (précédent 48679237334). Retirer ensuite `transition_530/529/485` et vider `TRANSITIONS_EN_COURS`. Le mécanisme est dans `regle_mode()`, `tests/reference/outils_reference.R:2519` ; le précédent est B58, `408f725`.
3. **CI en mode `creation`** sur R25 à R27, puis vider `SANS_REFERENCE`.
4. **Annotations par `architect`** :
   - ADR 0009 : règle d'homonymie bornée aux colonnes de clé (M938) ; Q-A1 en 1e-12 avec garde exacte ; 65 classes ; conditions de remesure reformulées (« k ≠ 1 non mesuré », « q′ ≠ q ») ; règle absolue à échelle nulle en piste ouverte, avec une issue proposée ;
   - ADR 0024, point 13.3 : les écarts de plan du § 3.

Ensuite : (5) `docwriter`, (6) revue finale complète, (7) consignation de fin, handoff et sortie du brouillon (§ 1.62, ordre des étapes).

## 2. En cours, et pourquoi

Rien de non commité dans l'arbre. Les plans définitifs existent seulement dans le scratchpad et dans l'annexe ; le scratchpad disparaît avec le conteneur.

Mesures d'`actuary-approfondi`, faites sur une copie de `ca629d3` et sur un clone avec les plans collés :
- mode `b59` sur les plans définitifs : 10 / 0. Doubles nouveaux : R25 25, R26 47, R27 43 (18 en provisoire ; la marge neutre en ajoute). Aucune classe à changer ; la plus petite marge reste `esperance_vie_abregee_avant`, à 14,4 ;
- variante R25 en convention `echu` écartée : elle ferait passer `facteur_apres` et `rapport` en 1e-10 (marge de 1,62 à 1e-12) ;
- rejeu de la fiche et aller-retour du plan `identical()` ; plans de R1 à R24 inchangés.

**Non vérifié** :
- batteries unitaires et `locale_c.R` avec les plans collés ;
- diff réel des fichiers régénérés sur la CI.

**Reste ouvert** :
- l'observation d'`actuary` sur `dernier_age_valeur` (lecture `imprimee`) ;
- TeX Live, à installer avant (5) (paquets : `docs/latex/CONVENTIONS.md`, § 6).

## 3. En attente du mainteneur

**Visa de (R)** (M929) sur cinq points :

1. **Plans définitifs** de R25 à R27 (annexe), avec quatre écarts au point 13.3 de l'ADR 0024, chacun motivé dans les commentaires de l'annexe :
   - R26 : taux de la marge 0 et 1,5 % ;
   - R26 : convention `continu`, première référence qui l'exerce ;
   - R26 : usage `provisions_comptes_sociaux` au lieu d'un bloc vide ;
   - R27 : âge de fin de `tv` porté à 125, et marge neutre sous best estimate, seule référence à « marge neutre » au sens de `CONTEXT.md`.

   Option (b) : renoncer à ces écarts.
2. **Tables finales nouvelles** :
   - R25 : F majorée de 20 % et plafonnée à 1 de 120 à 129 ans ;
   - R26 : table unique abattue de 10 % sur l'intensité.

   Le visa porte aussi sur les valeurs des fichiers créés sur la CI.
3. **Régénération structurelle** des 12 références R10, R13, R15 à R24. `VERSION_FICHE` reste 7. Aucune table finale ni aucun verdict ne change ; les grandeurs communes sont identiques au bit près (mesuré). Écarts :

   | Références | Écart |
   |---|---|
   | les 12 | `table/marge` `NULL` |
   | R21 | effet de structure sous `aucune` : D = 4228, A^U = 4403,936186, A^S = 4222,053589, rapport 1,043079178 ; `statuts` passe de 8 à 10 lignes |
   | R23, R24 | `methode_fermeture_comparaison = aucune`, colonnes `lecture` et `etat_comparaison`, `regle_lecture_imprimee`, `age_fin_cellules` ; `statuts` passe de 6 à 7 lignes |
4. `CONSTATS_HORS_PLATEFORME` de R25 et R26, et réemploi de la graine `22011201`.
5. Contenu des annotations des ADR 0009 et 0024 (§ 1, point 4).

**Toujours ouverts** depuis les handoffs précédents :
- issue proposée sur la pente négative Coale-Kisker ;
- issue à rédiger sur la couche texte des extraits du JOUE ;
- question (Q2) de l'ADR 0024 ;
- lieu des statuts (hors B59) ;
- questions sur les textes de #530, à porter avant (5).

## 4. Renvois

- **PR #537**.
- **Commits de la session** :

  | Commit | Étape | Issue | Contenu |
  |---|---|---|---|
  | `d29ab84` | P2 | #530 | — |
  | `c4123a2` | P3 | #485 | — |
  | `704c888` | P4 | — | — |
  | `9ffe62b` | consignation | — | — |
  | `8c28722` | handoff précédent | — | — |
  | `bb4fcf9` | — | — | M937, M939, M940 |
  | `ca629d3` | consignation | — | M937 à M940, `CONTEXT.md` |

  Les messages de commit portent les tableaux avant / après et les surfaces d'impact documentaire, utiles pour (5).
- **Feuille de route**, § 1.62 :
  - lignes « tête `704c888` » et « tête `bb4fcf9` » ;
  - notes pour (R) ;
  - § 4 : M930 à M940 ; prochain numéro libre **M941**.

## 5. Skills, agents et workflows suggérés

- **Après le visa** :
  - `coder-approfondi` pour le commit des plans ; `audit` léger ;
  - la session pour les exécutions de la CI (régénération, création), jamais un agent ;
  - `architect` pour les annotations des ADR 0009 et 0024 et la consignation.
- **Ensuite** :
  - `docwriter`, une consultation et un commit par issue : #530, #529, #485 ;
  - `actuary-approfondi` et `regulatory-approfondi` à (5) et (6) ;
  - `audit` effort `high` et `/code-review` à (6).
- **Fable** : 2 sur 3 consommés pour B59, aucun dans cette session.

## Annexe — diff des plans définitifs de R25 à R27 (`tests/reference/outils_reference.R`, base `ca629d3`, sortie de `diff`)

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
