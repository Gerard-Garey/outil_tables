---
status: accepted
date: 2026-12-23
---

# Tables pondérées par les montants (E2.8) : `montant` est un rôle facultatif de la recette des lignes, non une quatrième recette ; admission fermée, paliers de montant, grandeurs pondérées à côté des décomptes

**Résumé.** (1) `montant` entre dans les rôles facultatifs de la recette `lignes_dates_completes` ; la recette validée porte la propriété `ponderation_montants`, seule règle par laquelle un module sait qu'une construction est pondérée. (2) L'admission sous le rôle est fermée : constante `ADMISSION_PONDERATION` (porteur de la transition, étape, valeur de méthode), complète, testée, contrôlée dans la couche partagée avec le rejeu. (3) Les trois motifs de ligne du montant entrent dans `MOTIFS_LIGNES` (27 références régénérées en structure seule). (4) La définition du montant est un champ conditionnel `definition_montant` du plan. (5) `donnees` rend des paliers de montant par observation, `exposition` les découpe ; cinq colonnes pondérées s'ajoutent à la table d'exposition, une table `poisson_pondere` à l'étape `brut`, sans qu'aucune grandeur existante change de nom ni de sens. (6) Aucun module, aucune arête, aucun export, aucun champ de fiche nouveau : `VERSION_FICHE` reste 8.

*Proposé par `architect-approfondi` le 23/12/2026, à l'étape (0″) de `claude/ponderation-montants` (B72, PR brouillon #629, tête `a17b31f`), sur Fable (consultation 2/3 de la branche ; `docs/agents/routage.md`, § 4.1, cas 3, rédaction d'un ADR d'architecture ; M1192). **La décision revient au mainteneur** : les points à trancher à l'acceptation sont en fin d'ADR ; aucun code de #626 ni de #627 n'est écrit avant (plan de B72, étape P). #622 n'en dépend pas.*

*Sources : plan de B72 (`docs/feuille-de-route.md`, § 1.75, tableau des questions) ; décisions M1181 à M1196 du 23/12/2026, acquises ; spécification d'`actuary-approfondi` (commentaire 7967852906 de #623, citée « la spécification ») ; son avis de l'étape (0′), `docs/recherche/2026-12-23-ponderation-montants-complements.md` (cité « l'avis (0′) », § 1 à § 11), qui corrige la spécification et fait foi sur le fond ; examen de fond du présent ADR par `actuary-approfondi` (23/12/2026 ; `docs/recherche/2026-12-23-ponderation-montants-examen-adr-0027.md`, cité « l'examen ») : **visa sous corrections, C1 à C15, toutes portées dans le présent texte** ; issues #626 et #627 (corps lus par `gh api` le 23/12/2026) ; revue du plan sous Fable (constats 1, 2, 9, 13 et 14, rapport resté au bloc-notes de la session). **Le fond n'est pas rejugé ici** : formules, statuts et textes sont ceux de l'avis (0′) et de l'examen, auxquels le présent ADR renvoie ; il fixe la forme, et nomme chaque point où elle s'écarte de la spécification ou d'un ADR accepté.*

*Numéros de ligne relevés à `499d5a3` (`main`, base de la branche pour `R/` et `tests/`) ; le nom de l'objet fait foi (M77, (b)). Mesures d'`architect` : R 4.3.3, `tablexp` installé depuis `git archive 499d5a3` dans une bibliothèque temporaire, hôte cloud Linux, **hors plateforme de référence** ; scripts `m1_recette4.R`, `m2_role_facultatif.R`, `m3_paliers.R`, `m4_temps.R`, `m5_cas_bornes.R` et deux relevés de références en mode `releve`, restés au bloc-notes de la session, non versés ; les mesures M3 et M4 emploient un **prototype** écrit hors du dépôt, non revu. Marques : *vérifié* (lecture citée ou mesure exécutée), *hypothèse*, *non vérifié*. Les noms dits « indicatifs » sont fixés par `coder` ; tous les autres noms sont décidés ici. Les motifs de refus, les avertissements et leurs textes sont visés par `actuary` : textes de l'avis (0′), § 1, § 7, § 8 et § 9, et de l'examen, § 1, point 7 ; `coder` les reprend tels quels.*

***Statut : proposé (23/12/2026) ; accepté le même jour (M1197 à M1200), voir « Acceptation » ci-dessous.***

***Acceptation du 23/12/2026 (M1197 à M1200).*** *Accepté par le mainteneur le 23/12/2026, réponses aux questionnaires de la session principale (*rapportées* par la session), toutes conformes aux recommandations, après l'examen de fond d'`actuary-approfondi`. **A** et **C** : **M1197** ; **B** : option (A), **M1198** ; **D** : **M1199** ; **E** : **M1200**, à revoir au plan de B73. Les points sont soldés en fin d'ADR ; les options non retenues sont celles des points 1.4, 3.6, 4.3 et 1.3. Deux issues créées (**M1201**) : **#630** (point 4.4) et **#631** (point 2.3). Mis au statut accepté par `architect-approfondi` (Opus, sans Fable), à la tête `ff840fa`. Le fond et la forme du texte proposé (`690aec3`) sont inchangés.*

## Contexte

### Ce qui est acquis

1. **Fond** (M1183 à M1187 ; avis (0′)) : pondération sous la recette des lignes seule (M1186), sous une transition de la personne seule (M1187) ; un montant par contrat, de définition déclarée (M1184) ; estimateur de Poisson seul, avec l'intervalle gamma de Fay-Feuer et l'intervalle log-normal côte à côte, tous deux de statut asymptotique (M1183 ; avis (0′), § 5 et § 7) ; en v1, jusqu'au ratio O/A en montants (M1185).
2. **Découpage** (M1181, M1182) : B72 pose le rôle, l'exposition et les taux bruts pondérés, et **tous les refus** ; B73 lève ceux du positionnement par SMR, de la fermeture, de la marge, de la comparaison, de la cohérence et de la validation.
3. **Trois corrections de l'avis (0′) à la spécification**, reprises telles quelles : le montant d'une tête au décès est celui qui était en vigueur **juste avant** (§ 2) ; le plus grand montant d'une cellule est un **maximum instantané**, lu sur des paliers (§ 3) ; une ligne à montant invalide exclue par règle déclarée écarte **la ligne**, non la tête (§ 8).

### Ce que le code fait (*vérifié* à `499d5a3`)

- **Rôle.** `montant` est au catalogue (`CATALOGUE_ROLES`, `R/donnees.R:85`, famille `ponderation`, type `reel_strictement_positif`, que lui seul emploie). Aucune recette ne l'emploie : le déclarer est le refus 4 de `controler_roles()` (`role_non_pris_en_charge`, `:988`).
- **Recettes.** Trois lignes de `CATALOGUE_RECETTES` (`:318`), choisies par **rôles discriminants** deux à deux disjoints (ADR 0016, points 1.3, 1.4 et 2). `MATRICE_RECETTES` (`:370`) compte 48 lignes, 16 par recette : une par étape, trois pour les estimateurs de `brut`. Elle n'a **ni dimension de méthode, ni de variante, ni de transition**. L'exigence propre d'une méthode est un refus de son module (ADR 0017, point 4.1 ; ADR 0020, point 6.5), levé dans `valider_plan()`, **qui ne connaît pas les rôles** (`R/construire_table.R:866`).
- **Couche partagée.** `controler_plan_roles()` (`:1696`) enchaîne plan, rôles et recette, grille des inventaires, paramètres conditionnels à la recette, convention, matrice, provenance ; `rejouer_fiche()` l'appelle aussi (ADR 0016, point 5.3).
- **Seam « fenêtres ».** Sous l'unité tête, `construire_observations()` (`R/donnees.R:3292`) rend une observation par **composante fusionnée** d'une tête (`fusionner_intervalles()`, `:2503`) : les contrats n'existent plus au seam. `exposition_fenetres()` (`R/exposition.R:497`) découpe ces observations en cellules. L'objet `fenetres_exposition` ne porte aucun identifiant de tête. Une colonne ajoutée à `observations` changerait `etapes/donnees/resultat/observations/@empreinte` des **31** références.
- **Motifs.** Le tableau `etapes/donnees/diagnostics/motifs` liste tous les motifs de la recette, évalués ou non : 20 lignes sous les lignes, dans **27** références (toutes sauf R13, R14, R17 et R30). Un motif que la configuration n'évalue pas reste au tableau, à zéro, et une règle d'exclusion qui le vise donne l'avertissement `exclusion_motif_non_evalue`, non un refus (`CONDITIONS_EVALUATION_MOTIFS`, `:445` ; #404).
- **Fiche.** `VERSION_FICHE` vaut 8 (`R/rapport.R:105`). `hypotheses_recette` est un champ conditionnel existant, recopié par `assembler_fiche()` dès que l'étape `exposition` en porte (`:1377`) ; aujourd'hui absent sous les lignes (ADR 0016, point 8.1).

### Mesures qui portent la décision (*vérifiées*, hors plateforme de référence)

- **M1, quatrième recette par injection** (`deduire_recette(roles, catalogue, matrice)`) : avec `montant` pour discriminant propre, des rôles en lignes plus `montant` donnent le refus `recettes_concurrentes` ; de même avec `date_entree` partagé ; sans discriminant propre, l'erreur R « recettes … complètes sans discriminant concurrent (catalogue mal formé) ».
- **M2, rôle facultatif par prototype** (`montant` ajouté aux `facultatifs` de la recette des lignes, type `numerique`, trois motifs dans `MOTIFS_LIGNES`) : sous les agrégats et sous les stocks, le rôle est refusé **sans code nouveau** par le refus 8 existant (`role_non_pris_en_charge`, « Rôle déclaré que la recette « agregats » n'emploie pas : « montant » … employé par la recette « lignes_dates_completes » ») ; une colonne `integer` est admise ; une règle d'exclusion `montant_manquant` déclarée sans le rôle donne l'avertissement `exclusion_motif_non_evalue`.
- **Références sous ce prototype** (`produire_references.R --mode releve`, 31 plans) : **27 plans en écart**, chacun par les cinq mêmes grandeurs de `etapes/donnees/diagnostics/motifs` (`@lignes` 20 → 23 ; `motif`, `nature`, `nombre`, `exclu` de longueur 23) et par elles seules ; R13, R14, R17 et R30 identiques. Relevé témoin sur la copie non modifiée : 31 plans réussis ; les six écarts sous tolérance (1e-16) y sont les mêmes : ils tiennent à la plateforme, non au prototype.
- **M3, paliers** : sur le jeu du § 6 de l'avis (0′), le prototype rend les valeurs attendues (jours pondérés 205 030 et 354 600 ; D^w 40 et 1 150 ; somme des carrés 1 600 et 1 022 500 ; plus grand montant 240 et 1 000 ; à montants 1 : 1 797 et 1 455 jours, D^w 1 et 3) ; la variante K9 (contrat souscrit le jour du décès) ne change rien ; les cinq cas du tableau du § 2 donnent D^w = 1, 150, 1, 6 et 1, comme attendu.
- **M4, coût** (jeu synthétique, 1,3 contrat par tête, montants log-normaux) :

| Lignes conservées | Paliers | `donnees` + `exposition` aujourd'hui | Surcoût mesuré de la pondération | Mémoire maximale : aujourd'hui / étape ajoutée seule |
|---|---|---|---|---|
| 986 271 | 1 104 717 | 10,1 s | 4,4 s (paliers 1,0 ; découpage, sommes et maximum 3,4) | 885 Mo / 1 085 Mo |
| 4 931 424 | 5 524 408 | 50,7 s | 24,0 s (5,4 ; 18,6) | 4 445 Mo / 5 143 Mo |

### Ce qui rend la décision nécessaire

La pondération touche sept modules. Sans décision de forme : (a) chaque module testerait le rôle à sa façon ; (b) les refus seraient une liste ouverte, et une méthode ajoutée plus tard serait admise sous le rôle sans que rien n'échoue ; (c) les contrats, absents du seam, seraient reconstitués dans `exposition`. Test de suppression visé : retirer la pondération retire **un mot** du catalogue des recettes, **une constante** d'admission et sa fonction, **un champ** du plan, **une fonction** de paliers, un bloc de `exposition_fenetres()` et une fonction de `brut` ; rien d'autre.

## Décision

Proposée par `architect-approfondi`, **acceptée par le mainteneur le 23/12/2026** (M1197 à M1200 ; points A à E en fin d'ADR). Les points 13.2 et 13.3 sont acceptés dans leur principe et revus au plan de B73.

### 1. La pondération est un rôle facultatif de la recette des lignes (question de tête)

1.1. **Décision.** `montant` entre dans les `facultatifs` de la ligne `lignes_dates_completes` de `CATALOGUE_RECETTES`, et nulle part ailleurs. La recette retenue, son nom dans la fiche (`lignes_dates_completes`), sa sélection et « trois recettes » ne changent pas. Une recette d'exposition reste ce que l'ADR 0003, point 1, et l'ADR 0016 en font : la configuration du noyau pour une **forme d'entrée**. La pondération est une **mesure** portée par cette forme, non une forme.

1.2. **Type du rôle** : `numerique` (classe seule, `integer` ou `double` ; ADR 0016, point 6.5), les défauts de valeur devenant des motifs de ligne (point 4). Le code de type `reel_strictement_positif`, sans autre emploi, est retiré de `TYPES_ADMIS` et de `type_conforme()`.

1.3. **La dimension « recette » de l'admission est fermée par le catalogue lui-même** : une recette qui ne liste pas le rôle le refuse (refus 8, `role_non_pris_en_charge`, mesure M2), une recette future aussi, par défaut. **Écart à la spécification, § 3.1, et à #626** : les motifs `ponderation_agregats` et `ponderation_stocks` ne sont pas créés ; le refus existant nomme le rôle, la recette et la recette qui l'emploie. La raison (somme des carrés et plus grand montant non déductibles d'un agrégat ; montant variable d'un inventaire à l'autre) va dans la documentation. Visé par `actuary` (examen, § 1, point 6). La documentation dit aussi que des sommes de montants placées dans les rôles `evenements` et `exposition_centrale` des agrégats sont admises sans alerte, et que l'intervalle dit exact y dépend de l'unité monétaire.

1.4. **Options écartées.**
- **(b) Quatrième recette `lignes_ponderees`.** Elle obligerait à réécrire la sélection : mesure M1, les trois essais sont refusés ou en erreur, parce que deux recettes seraient complètes pour les mêmes rôles ; il faudrait remplacer les discriminants disjoints (ADR 0016, points 1.3, 1.4 et 2.2) par une règle « la plus spécifique ». Elle doublerait cinq bras de `switch` sur le nom de la recette des lignes (`R/donnees.R:2809`, `:2881`, `:3020`, `:3026` ; `R/exposition.R:502`) et un littéral (`R/donnees.R:1566`), 16 lignes de matrice, les lieux admis de `tests/controles/recettes_invariant.R`, et rendrait faux « trois recettes » en 35 endroits, dont 23 de `docs/latex/` (*vérifié*, `grep`). Elle ne règle ni la méthode, ni la variante, ni la transition, que la matrice ne connaît pas. Et la pondération des stocks, possible après la v1 (spécification, § 5), serait une cinquième recette : le produit recettes × pondération.
- **(c) Dimension de `MATRICE_RECETTES`.** 48 lignes deviendraient 96, presque toutes à `non`, sans couvrir davantage la méthode, la variante ni la transition ; la matrice resterait indexée par une recette qui n'est pas en cause.

1.5. **Effet sur les résultats** : aucun (une ligne de constante ; `catalogue_roles()$recettes` de `montant` passe de `""` à `lignes_dates_completes`, ce que la concordance et la documentation du catalogue suivent par un commit `docs:` minimal, exception de la règle 9).

### 2. Une seule règle dit qu'une construction est pondérée

2.1. La valeur validée que rend `deduire_recette()` gagne l'élément **`ponderation_montants`** (`logical(1)`) : `TRUE` si et seulement si un rôle déclaré est de la famille `ponderation` de `CATALOGUE_ROLES`. C'est une propriété de la recette, au sens de l'ADR 0016, point 4.4. Le nom évite `ponderee`, qui désigne déjà la cellule pondérée par un lisseur (colonne de la table construite, ADR 0017, point 5.8).

2.2. **Règle.** Hors de `R/donnees.R`, aucun module ne teste le nom du rôle (`"montant" %in% names(roles)`), ni la présence d'une colonne pondérée pour décider d'un calcul : il lit `recette$ponderation_montants`, que l'orchestration transmet avec `recette` (`preparer_donnees()`, `calculer_exposition()` et `calculer_taux_bruts()` la reçoivent déjà ; B73 la transmet aux étapes qu'elle ouvre). Lire le rôle pour l'inscrire reste admis.

2.3. **Contrôle** : `grep` à l'audit en B72 et B73 (`"montant"` hors de `R/donnees.R` ; colonnes pondérées lues sans la propriété) ; le script qui le remplacera est l'objet de **#631** (principe 7 des workflows ; M1201), après B73.

***Mention du 26/12/2026 (`architect-approfondi`, étape (8) de B74) : script livré, et portée du point 2.2.***

- *Point 2.3 : le script existe, `tests/controles/ponderation_hors_donnees.R` (`3b39526`, #631), exécuté par la CI ; il remplace le `grep` pour le rôle et les cinq colonnes du point 7. Trois lieux admis : les gardes de cohérence de `calculer_positionnement()`, `calculer_fermeture()` et `calculer_validation()`. Ses limites sont dans son en-tête : les grandeurs pondérées dérivées et les indirections par variable restent à l'audit.*
- *Point 2.2, question d'`audit` : vise-t-il les grandeurs pondérées dérivées, telles que `poisson_pondere`, testé par `is.null()` dans `calculer_taux_bruts()` (`R/brut.R:1097`) ? À la lettre, non : il nomme le rôle et les colonnes. Ce lieu est conforme aussi à l'intention : la table y est formée dans la même fonction, sous `recette$ponderation_montants` et l'estimateur `poisson` retenu (`R/brut.R:1008` et `:1031`, seule affectation, *vérifié*, `grep`) ; le test dit « cette table a été produite », non « la construction est pondérée ». Aucune correction requise.*
- *Précision **acceptée par le mainteneur le 26/12/2026** (M1232) : « La règle vaut aussi pour une grandeur pondérée dérivée (`poisson_pondere`, `smr_pondere`, attendus pondérés) lue dans la sortie d'un **autre** module : sa présence ne décide d'aucun calcul, sauf dans une garde qui la confronte à la propriété. Le module qui la forme peut tester sa propre sortie ; le rapport figé, qui n'a pas la recette, lit le résultat. » Aucun lieu contraire connu (`grep` des `is.null()` et `%in%` de `R/`, non exhaustif pour les indirections). Étendre le script n'est pas proposé.*

***Mention du 23/12/2026 (`architect-approfondi`, étape (2d) de #626) : deux choix non fixés par l'ADR, jugés conformes.***

- *`montants_par_tete` (`logical(1)`), seconde propriété de la recette validée : `TRUE` si la construction est pondérée et `id_tete` déclaré. Elle choisit un énoncé (point 9) et, en #627, l'ajout du point 6.6 ; elle ne dit jamais si une construction est pondérée : `FALSE` vaut aussi sans le rôle. `ponderation_montants` reste la seule règle du point 2.1, et `exposition` lit une propriété, non un nom de rôle (ADR 0016, point 4.4). **Limite** : `deduire_recette()` ne connaît pas la transition ; la propriété équivaut à « unité tête » parce que la transition du contrat est refusée sous le rôle (point 3.2). L'admettre un jour oblige à la redéfinir.*
- *La définition du montant arrive aux étapes par `p$definition_montant`, élément de `p` présent seulement si le champ l'est, comme `p$inventaires` : valeur du plan canonique, formée une fois par `controler_plan_roles()`, donc commune à `construire_table()` et à `rejouer_fiche()` (ADR 0007, point 5.1 ; ADR 0016, point 7.1). Aucun calcul ne se décide sur sa présence ; seul le rapport figé, qui n'a pas la recette, choisit ses mentions en lisant ce champ dans `fiche/plan` (ADR 0012, point 2.2).*
- *Effet sur les résultats : aucun sans le rôle.*

### 3. Admission fermée, en un seul endroit

3.1. **`ADMISSION_PONDERATION`**, constante du module `donnees`, à côté de `MATRICE_RECETTES`, en format long et **complet**. Colonnes : `dimension` (`porteur`, `etape` ou `valeur`), `etape`, `parametre`, `valeur`, `admis` (`oui` ou `non`), `motif` (`NA` si admis). Trois natures de lignes :
- `porteur` : une ligne par valeur distincte de `TRANSITIONS$etat_de` (`valeur` = `tete` ou `contrat`) ;
- `etape` : une ligne par étape de `ETAPES` ;
- `valeur` : pour chaque étape **admise** et chacun de ses paramètres de `PARAMETRES_ETAPES` dont le type n'est pas `double` (aujourd'hui `character`, et `logical` pour le seul `exposition` / `par_annee`), soit une ligne par valeur du catalogue du paramètre (choix d'estimateur, de méthode ou de variante), soit une seule ligne `valeur = NA`, « toute valeur admise » (texte libre, clé, désignateur, code de motif, `par_annee`). Un paramètre `double` est un réglage numérique, non un choix de méthode : il n'a pas de ligne.

3.2. **Contenu.**

| Ligne | Après #626 | Après #627 | Après B73 | Motif si refus |
|---|---|---|---|---|
| porteur `tete` | oui | oui | oui | |
| porteur `contrat` | non | non | non | `ponderation_transition_contrat` (texte : avis (0′), § 1) |
| `donnees`, `exposition` | oui | oui | oui | |
| `brut` | non | oui | oui | `ponderation_etape_non_admise` |
| `brut` / `estimateurs` = `poisson` | | oui | oui | |
| `brut` / `estimateurs` = `binomial`, `kaplan_meier` | | non | non | `binomial_pondere`, `kaplan_meier_pondere` |
| `lissage` | non | non | non | `lissage_pondere` |
| `positionnement`, `fermeture`, `marge`, `coherence_regularite`, `validation`, `comparaison` | non | non | oui | `ponderation_etape_non_admise` |
| `positionnement` / `methode` = `smr` ; `brass`, `glm_reference` | | | oui ; non | `positionnement_modele_pondere` (nom à arrêter au plan de B73) |
| `fermeture` / `methode` et `variante_methode` = `kannisto_k2` ; autres valeurs | | | non ; oui | `kannisto_k2_pondere` |
| `table_unique`, `homogeneite`, `importance_exclusions` | non | non | non | `table_unique_ponderee`, `homogeneite_ponderee`, `importance_exclusions_ponderee` |

`ponderation_etape_non_admise` est le motif d'une étape dont la forme pondérée n'est pas mise en œuvre dans la version du moteur ; les autres motifs disent une raison de fond (spécification, § 3.2). Les lignes `valeur = NA` (par exemple `donnees` / `exclusions`, `exposition` / `convention` et `par_annee`) ne sont pas listées ici. Les lignes de B73 sont indicatives : son plan les arrête ; `positionnement_modele_pondere` y est préféré à `positionnement_pondere`, nom sous lequel l'examen donne le texte, parce que `smr` sera admis.

**Textes** : examen, § 1, point 7, « Raisons des refus d'admission », repris tels quels à la suite de « Rôle « montant » : ». Seul `ponderation_transition_contrat` est un message complet (avis (0′), § 1), écrit sans ce préfixe. Un motif et son texte entrent au commit qui écrit leur première ligne : six en #626 (`ponderation_transition_contrat`, `ponderation_etape_non_admise`, `lissage_pondere`, `table_unique_ponderee`, `homogeneite_ponderee`, `importance_exclusions_ponderee`), deux en #627 (`binomial_pondere`, `kaplan_meier_pondere`), les autres en B73.

***Mention du 24/12/2026 (texte d'`actuary`, revue finale de B72, #626).*** *Le texte d'`importance_exclusions_ponderee` s'écarte de l'examen, § 1, point 7 : il précise qu'une construction sans le rôle ne mesure pas les exclusions faites sur le montant, dont les motifs n'y sont pas évalués. Le code fait foi.*

***Mention du 29/12/2026 (marge par quantile, #531 ; `07eef50`).*** *`ADMISSION_PONDERATION` gagne deux lignes de l'étape `marge`. `echelle` = `intensite_quantile` est à `non`, motif `incertitude_ponderee`. `quantile_risque` est à `oui`, toute valeur admise. La première est exigée par la complétude du point 3.4, (iii), puisque `ECHELLES_MARGE` gagne une valeur. Elle est jugée conforme : cette échelle lit les réplications de l'étape `incertitude`, elle-même refusée sous le rôle, d'où le même motif et aucun texte nouveau. En pratique, l'étape `incertitude`, qui précède `marge` dans le plan, est refusée la première ; la ligne est un second filet.*

3.3. **`controler_admission_ponderation(recette, plan, p)`**, module `donnees`, seul endroit où s'applique la constante. `controler_plan_roles()` l'appelle juste après `controler_matrice_recette()`, si `recette$ponderation_montants` : donc avant toute étape, et **dans la couche partagée avec `rejouer_fiche()`**. Ordre : le porteur de la transition (`p$transition$etat_de`) ; puis chaque étape du plan, dans l'ordre du plan : sa ligne `etape`, puis, pour chaque paramètre présent dont le type n'est pas `double`, dans l'ordre du catalogue, chaque valeur présente (comparée en texte). Premier `non` : refus, module `donnees`, motif de la ligne, `details = list(dimension, etape, parametre, valeur)`, message qui nomme le rôle, l'objet refusé et la raison (textes par motif, constante indicative `RAISONS_REFUS_PONDERATION` ; point 3.2). Une étape, un paramètre ou une valeur sans exactement une ligne est une **erreur de programmation** (`stop()`), jamais une admission.

3.4. **Complétude testée dans `tests/`** (`donnees` ne lit pas les constantes des modules supérieurs ; ADR 0016, point 5.4) : (i) chaque valeur de `TRANSITIONS$etat_de` et chaque étape de `ETAPES` a exactement une ligne ; (ii) pour chaque étape admise, chaque paramètre de `PARAMETRES_ETAPES` dont le type n'est pas `double` a ses lignes ; (iii) pour un paramètre à catalogue, ses lignes sont exactement les valeurs du catalogue du module, lu par le test : `ESTIMATEURS_BRUT`, `METHODES_LISSAGE`, `METHODES_POSITIONNEMENT`, `METHODES_FERMETURE`, `VARIANTE_METHODE_AUCUNE`, `VOIES_TABLE_UNIQUE`, `ECHELLES_MARGE`, `RELATIONS_TABLE`, `METHODES_FERMETURE_SUITE` ; (iv) aucun motif sans texte. Une étape, une méthode, une variante ou un paramètre non `double` (logique compris) ajoutés au moteur font donc échouer le test tant que leur admission n'est pas écrite. Exemple attendu : le bootstrap par têtes (`claude/bootstrap`) ne pourra pas entrer sans dire s'il est admis sous le rôle.

3.5. **Écarts déclarés à des ADR acceptés.**
- **ADR 0016, points 5.1 et 5.2** : la matrice n'est plus le seul objet d'admission, ni `controler_matrice_recette()` la seule fonction ; une seconde constante et une seconde fonction, dans le même module et la même couche. Motif : la pondération n'est pas une recette (point 1).
- **ADR 0017, point 4.1, et ADR 0020, point 6.5** (« l'exigence propre d'une méthode est un refus du module, non une ligne de matrice ») : sous le rôle, l'admission d'une méthode ou d'une variante est une ligne de la constante centrale. Motifs : le contrôle du module s'exécute dans `valider_plan()`, sans les rôles ; et une liste de refus par module est ouverte par défaut. La règle des deux points reste vraie hors pondération.

3.6. **Options écartées.** (a) *Liste de refus* (penchant initial du plan) : ouverte par défaut, et sans prise sur la recette ni la transition (revue du plan, constat 1). (b) *Refus dans les `controler_parametres_*()`* : écartés par l'ADR 0016, point 5.6 (a), pour la raison dite ci-dessus. (c) *Colonne d'admission dans `PARAMETRES_ETAPES`* : mêle la forme d'un paramètre et une règle de fond, et ne porte ni l'étape entière ni le porteur.

3.7. **Effet sur les résultats** : aucun sans le rôle (la fonction n'est pas appelée).

### 4. Motifs de ligne du montant : option (A)

4.1. **Décision.** `MOTIFS_MONTANT <- c("montant_manquant", "montant_non_fini", "montant_non_positif")`, ajoutés **en fin de `MOTIFS_LIGNES`** ; trois lignes de `CONDITIONS_EVALUATION_MOTIFS` (`roles = "montant"`) ; trois libellés. Sans le rôle, ils figurent au tableau des motifs, non évalués, à zéro : c'est la règle existante. Partage : `NA` et `NaN`, manquant ; `+Inf` et `-Inf`, non fini ; valeur au plus nulle, `-Inf` compris, non positif (motifs non exclusifs, comme pour les agrégats, `evaluer_motifs_agregats()`). L'avertissement `exclusion_montant` compte des lignes distinctes.

4.2. **Coût : 27 références régénérées, en structure seule** (mesuré : cinq grandeurs par plan, 135 lignes de tableau avant / après, aucun nombre d'estimation) ; visa d'`actuary` ; un commit propre de #626, le seul de l'issue qui change un résultat. L'ordre canonique des exclusions des plans existants ne change pas (mesuré : R9, R22 et les autres plans à exclusions n'ont pas d'autre écart).

4.3. **Option (B) écartée : 0 référence régénérée**, mais une seconde règle en trois endroits : le tableau aurait 20 ou 23 lignes sous une même recette ; `recette$motifs` dépendrait des rôles ; une exclusion `montant_*` déclarée sans le rôle serait un refus (`exclusion_hors_recette`) là où `id_tete_manquant` sans `id_tete` est un avertissement.

4.4. **Motifs de tête** (avis (0′), § 8). Une ligne dont le seul défaut est un motif de `MOTIFS_MONTANT` **reste dans l'évaluation des motifs de tête** : dans `evaluer_motifs()`, les lignes « propres » sont celles qui n'ont aucun motif de ligne **hors `MOTIFS_MONTANT`**. Sans le rôle, résultat identique. La règle d'exclusion écarte la ligne seule. Sans cette règle, un montant remis à zéro au décès ferait disparaître le décès et laisserait la tête exposée (*vérifié*, examen, § 1, point 11). Les autres motifs de ligne ont aujourd'hui ce même défaut (décès masqué, sans avertissement) : il est antérieur à B72, hors de son périmètre, et fait l'objet de **#630** (corps : examen, § 4 ; M1201), solution et branche à décider au prochain point d'étape.

4.5. **Avertissement `exclusion_montant`** (étape `donnees` ; texte et quatre nombres : avis (0′), § 8), dès qu'une ligne est exclue sous un motif de `MOTIFS_MONTANT`.

### 5. Définition du montant : champ `definition_montant` du plan

5.1. **Forme.** Champ de premier niveau, **requis si et seulement si `recette$ponderation_montants`** (précédent : `inventaires`, ADR 0014, point 4 ; ADR 0016, point 7.1), sans valeur par défaut. Liste nommée de trois chaînes uniques, sans autre attribut : `nature` (texte libre non vide), `date_mesure` (`constant`, `entree_contrat` ou `debut_observation`), `reassurance` (`brut` ou `net`) (avis (0′), § 9).

***Mention du 23/12/2026 (avis d'`actuary`, #626 ; codée en (2b), `6c75df7`).*** *`nature` « non vide » s'entend ainsi : une nature faite seulement d'espaces, de tabulations ou de retours à la ligne est refusée (`definition_montant_invalide`), comme pour les provenances déclarées.*

5.2. **Place** : dans `CHAMPS_PLAN`, après `inventaires` ; hors de `CHAMPS_PLAN_REQUIS`. `canoniser_plan()` range ses éléments dans l'ordre (`nature`, `date_mesure`, `reassurance`), valeurs inchangées. Aucune grammaire nouvelle attendue pour `ecrire_plan()` / `lire_plan()` (*hypothèse* : même forme que `validite_usage$usage_declare` ; aller-retour `identical()` à tester).

5.3. **Refus.**

| Motif | Module | Lieu | Cas |
|---|---|---|---|
| `definition_montant_invalide` | `donnees` | `valider_plan()`, par `controler_definition_montant()` (précédent : `controler_validite_usage()`) | forme, `nature` vide, `reassurance` hors de `brut`, `net` |
| `montant_mesure_apres_debut` | `donnees` | idem | `date_mesure = "sortie_ou_extraction"` (texte : avis (0′), § 9) |
| `date_mesure_inconnue` | `donnees` | idem | toute autre valeur |
| `definition_montant_manquante` | `construire_table` | `controler_plan_roles()`, après la recette (précédent : `controler_inventaires_recette()`) | rôle déclaré, champ absent |
| `definition_montant_inattendue` | `construire_table` | idem | champ présent sans le rôle |

Textes : avis (0′), § 9, pour `montant_mesure_apres_debut` ; examen, § 1, point 7, « Définition du montant », pour les quatre autres.

***Mention du 24/12/2026 (constat de la revue finale, #626 ; codée par `c70c9f2`).*** *`definition_montant_invalide` vaut aussi pour une `nature` que l'écrivain de la fiche n'admet pas (chaîne non convertible en UTF-8, ou d'encodage indéterminé dans la session) : refus dès `valider_plan()`, et non une erreur à l'empreinte du résultat, étapes déjà exécutées.*

5.4. **Options écartées.** (a) *Paramètre de l'étape `donnees` ou `exposition`, conditionnel au rôle* : aucune règle ne conditionne un paramètre à un rôle (ADR 0016, point 7.3 : à la recette ; ADR 0017, point 3.3 : à un gouvernant) ; la définition décrit les données, non une méthode. (b) *Texte libre pour la date de mesure* : ne permet pas de refuser le cas biaisé de 20 %. (c) *Valeur par défaut* : contraire à l'ADR 0005, point 3.

5.5. **Effet sur les résultats** : aucun (champ absent des plans existants ; `fiche/plan/@noms` inchangé).

### 6. Paliers de montant : ce que `donnees` rend, ce qu'`exposition` découpe

6.1. **Objet.** Sous le rôle, l'étape `donnees` rend `resultat$paliers`, `data.frame` nu, absent sinon (les noms de `resultat` des constructions existantes ne changent pas) :

| Colonne | Type | Sens |
|---|---|---|
| `observation` | `integer` | rang de l'observation (ligne de `resultat$observations`) qui contient le palier |
| `debut`, `fin` | `Date` | le palier est [`debut`, `fin`) ; `fin` `NA` si ouvert, comme `observations$fin` |
| `montant` | `double` | somme des montants des lignes conservées de l'observation en vigueur sur le palier |

Lignes triées par (`observation`, `debut`).

6.2. **Règles de construction**, écrites une fois dans `paliers_montant(observation, debut, fin, montant)` (module `donnees`, fonction pure ; arguments : une valeur par ligne conservée) :
- les bornes des paliers d'une observation sont les dates d'entrée et de fin distinctes de ses lignes ; un palier va d'une borne à la suivante ; **deux paliers voisins de même montant ne sont pas réunis** (aucun test d'égalité entre doubles) ; aucune grandeur n'en dépend, hors l'arrondi, seul le nombre de paliers change ;
- la colonne du rôle est **convertie en `double` avant toute somme** : une colonne `integer` est admise, et sa somme par `rowsum()` déborderait en `NA` ;
- le montant d'un palier est la **somme directe** des montants des lignes en vigueur, dans l'ordre des lignes, **jamais une différence de sommes cumulées** (les montants 1 donnent des entiers exacts ; un changement d'unité par une puissance de 2 est exact) ;
- les paliers d'une observation recouvrent exactement son intervalle, sans trou ; toute observation a au moins un palier ;
- une ligne de durée nulle n'entre dans aucun palier de durée positive ; une observation de durée nulle a un seul palier, de durée nulle, dont le montant est la somme des montants de ses lignes.

Sous l'unité contrat (aucun `id_tete`), chaque observation est un contrat et a un palier : les carrés sont alors sommés par contrat (point 6.6).

6.3. **Par où passe le montant.** `construire_observations()` lit la colonne du rôle et rend `paliers` (`NULL` sans le rôle) ; `former_observations()` et `preparer_donnees()` le transmettent. `calculer_exposition()` et `exposition_fenetres()` gagnent un argument **`paliers = NULL`**, en dernier ; `construire_table()` passe `etapes$donnees$resultat$paliers`. Aucune arête nouvelle au graphe des modules. `exposition` ne lit ni contrat, ni rôle, ni identifiant.

6.4. **Découpage.** Dans `exposition_fenetres()`, si `recette$ponderation_montants` : les paliers sont bornés à la période comme les observations, découpés par `decouper_cellules()` (et `decouper_annees()` sous `par_annee`) avec les composantes de naissance de leur observation, et sommés dans **les cellules des observations** (les paliers raffinent les observations : aucune cellule nouvelle). Le découpage des observations et toutes les colonnes existantes restent calculés **par le code actuel, sans changement** : à lignes égales, ils sont `identical()` à ceux de la construction sans le rôle.

6.5. **Montant au décès.** Le montant d'un événement est celui du **dernier palier de son observation, lu dans `resultat$paliers` avant tout bornage à la période** : un décès du premier jour de la période, ou d'une observation de durée nulle, est compté sans qu'aucun palier borné n'existe. Avec les refus en vigueur, c'est la règle de l'avis (0′), § 2 : contrats en vigueur juste avant le décès, sinon contrats entrés le jour du décès (*vérifié* par le prototype sur le jeu du § 6, sa variante K9, les cinq cas du tableau du § 2 et un décès le jour de l'anniversaire ; équivalence générale démontrée par `actuary`, et vérifiée sur 8 965 décès simulés, le 23/12/2026 ; examen, § 1, point 1). Chaque tête décédée n'ayant qu'une observation close par le décès, la somme des carrés par observation est la somme des carrés **par tête** (sous l'unité tête ; sans `id_tete`, point 6.6).

6.6. **Sans `id_tete`** sous une transition de la personne : avertissement **`ponderation_unite_contrat`** (étape `donnees` ; texte : examen, § 1, point 7) et ligne de statut de l'avis (0′), § 7 (« carrés sommés par contrat »).

***Mention du 24/12/2026 (avis d'`actuary`, constat de `/code-review`, #626).*** *Sans `id_contrat`, chaque ligne est comptée comme un contrat : une ligne répétée est sans effet sur les décomptes d'une tête, mais son montant s'ajoute. Avec `id_tete` et sans `id_contrat`, l'avertissement `ponderation_lignes_identiques` (étape `donnees`) compte les lignes conservées identiques à une autre sur toutes les colonnes de rôle ; l'énoncé de l'hypothèse `montants_par_tete` est complété dès que `id_contrat` manque. Propriété de recette `montants_par_ligne`. Écarté : exiger `id_contrat`, qui refuserait une base à une ligne par tête (E2.1) ; refuser les lignes identiques, deux contrats identiques pouvant exister.*

6.7. **Options écartées.** (a) *Exposition pondérée contrat par contrat, sans paliers* : exacte pour E^w, mais le plus grand montant instantané d'une tête exige de toute façon les paliers ; deux découpages au lieu d'un. (b) *Un seul découpage, celui des paliers, pour les décomptes aussi* : changerait l'ordre des sommes de E^c dans une construction pondérée ; les décomptes n'y seraient plus identiques à ceux de la construction non pondérée. (c) *Contrats reconstitués dans `exposition`* : contraire à l'ADR 0016, point 6.2 (les faits sont établis dans `donnees`). (d) *Colonne d'identifiant ou de montant ajoutée à `observations`* : change l'empreinte des observations des 31 références. (e) *Paliers hors de l'objet résultat* (transmis comme les fenêtres) : écartée, le certificateur doit pouvoir relire ce qui a été sommé ; coût à mesurer (point 11.5).

### 7. Table d'exposition sous le rôle

7.1. **Cinq colonnes `double`, ajoutées après les colonnes existantes, sous le rôle seulement** :

| Colonne | Sens (avis (0′), § 2 et § 3) |
|---|---|
| `exposition_jours_ponderee` | Σ montant du palier × jours du palier dans la cellule |
| `exposition_centrale_ponderee` | E^w : Σ montant du palier × durée du palier dans la cellule, la durée étant en unité de `exposition_centrale` |
| `evenements_ponderes` | D^w : Σ des montants au décès des événements de la cellule |
| `somme_carres_montants` | Σ des carrés de ces montants |
| `montant_maximal` | w_M : plus grand montant d'un palier exposé dans la cellule ou d'un événement de la cellule ; 0, et non `NA`, si la cellule n'a ni l'un ni l'autre : les montants conservés étant strictement positifs, 0 n'a pas d'autre sens, et c'est l'élément neutre du maximum |

Aucune colonne existante ne change de nom, de type ni de sens ; `evenements` reste un décompte `integer`.

7.2. **Refus `ponderation_hors_plage`** (module `exposition`) si le total d'une des quatre colonnes additives n'est pas au plus `LIMITE_SOMMES_DOUBLE` (somme non finie comprise ; précédent `exposition_hors_plage`), ou si une cellule qui compte un événement a une somme des carrés inférieure à `.Machine$double.xmin`, ou un carré de (D^w + w_M) non fini (sinon des bornes `NaN` sous l'état `defini`). Texte : examen, § 1, point 7 ; la colonne citée est celle qui dépasse, `somme_carres_montants` pour le deuxième cas, `evenements_ponderes` pour le troisième.

***Mention du 23/12/2026 (phrase d'`actuary`, #626 ; codée en (2d)).*** *Le même motif est levé dès l'étape `donnees` si le montant d'un palier n'est pas fini, dans la période ou hors d'elle : l'étape restitue cette somme, et un plan peut s'arrêter à elle.*

***Mention du 24/12/2026 (deux phrases d'`actuary`, #627 ; codées en (3a)).*** *Le même refus vaut pour une cellule exposée (`exposition_jours` > 0) dont E^w est inférieure à `.Machine$double.xmin`, ou dont le carré de (D^w + w_M) / E^w n'est pas fini ; colonne citée : `exposition_centrale_ponderee`. E^w = 0 équivaut alors à une cellule sans exposition.*

*Le même refus vaut pour une cellule qui compte un événement et dont le rapport w_M² / somme des carrés n'est pas fini ; colonne citée : `somme_carres_montants`. `concentration_montant` est alors fini dans toute cellule à événement.*

7.3. **Diagnostics et paramètres** de l'étape, sous le rôle : totaux `exposition_jours_ponderee` et `evenements_ponderes`, nombre de paliers et de paliers exposés (à ne pas présenter comme un nombre de changements de montant) ; `parametres$definition_montant` ; `parametres$hypotheses_recette` (point 9).

### 8. Taux bruts pondérés (#627)

8.1. **`ESTIMATEURS_BRUT` ne change pas** ; le plan déclare `estimateurs = "poisson"`. Sous le rôle, l'étape `brut` rend **deux tables** : `resultat$poisson`, inchangée (taux non pondéré, ses bornes, ses noms, son sens ; `identical()` à celle de la construction sans le rôle, à lignes égales), et **`resultat$poisson_pondere`**. Une colonne garde ainsi un seul sens : dans chaque table, `taux` est le taux de l'estimateur de la table, comme aujourd'hui entre `poisson` et `binomial`.

8.2. **Colonnes de `poisson_pondere`**, dans cet ordre : clés ; `evenements` ; `evenements_ponderes` ; `exposition_centrale_ponderee` ; `somme_carres_montants` ; `montant_maximal` ; `taux` (D^w / E^w) ; `borne_inf_fay_feuer`, `borne_sup_fay_feuer` ; `borne_inf_asymptotique`, `borne_sup_asymptotique` (log-normal) ; `probabilite` et ses quatre bornes, de mêmes suffixes ; `concentration_montant` (w_M² / somme des carrés) ; `deces_effectifs` (D^w² / somme des carrés) ; `etat`. **Aucune colonne `borne_*_exacte`** : le mot « exact » n'est jamais employé pour un taux pondéré (avis (0′), § 5 et § 7). `concentration_montant` et `deces_effectifs` valent `NA_real_` (jamais `NaN` ni `Inf`) sans décès ; le rapport écrit « non défini : aucun décès dans la cellule ». Sous l'état `evenement_sans_exposition`, elles restent définies.

***Mention du 24/12/2026 (constat de l'audit final, #627 ; codée en (3b)).*** *Le rapport écrit `NA`, valeur de l'objet (ADR 0012) ; « non défini : aucun décès dans la cellule » est la légende de ce `NA`, portée par la mention `ponderation_concentration` sous la table (`docs/recherche/2026-12-23-ponderation-montants-textes.md`, § 3.3).*

8.3. **Calcul** : `taux_poisson_pondere(D, Dw, Ew, V, wM, niveau)`, module `brut`, à côté de `taux_poisson()` ; formules, cas D = 0 et E^w = 0 : avis (0′), § 5 ; états de `ETATS_BRUT$poisson_pondere` : ceux de `poisson`.

8.4. **Statuts et hypothèses.** `STATUTS_BRUT` reste formé à l'installation et gagne les lignes d'estimateur `poisson_pondere` (taux et probabilité ; intervalles `sans objet (estimation ponctuelle)`, `gamma de Fay-Feuer`, `asymptotique`), textes de l'avis (0′), § 7 ; elles ne sont retenues que sous le rôle, avec, sans `id_tete`, l'ajout du point 6.6. `fiche$hypotheses_brut$estimateurs` reste `poisson`.

***Mention du 24/12/2026 (avis d'`actuary`, #627 ; codée en (3a)).*** *Statut de l'intervalle gamma de Fay-Feuer du taux : la coïncidence avec l'intervalle par quantiles gamma de l'estimateur `poisson` vaut « à montants par unité d'observation tous égaux », et non « à montants par tête tous égaux » (`docs/recherche/2026-12-23-ponderation-montants-textes.md`, § 2.1), faux sans `id_tete`.*

8.5. **Avertissement** `poisson_pondere_evenement_sans_exposition`, symétrique de l'existant (texte : examen, § 1, point 7).

### 9. Hypothèses déclarées, non vérifiables

Sous le rôle, `exposition` forme `parametres$hypotheses_recette` (nom indicatif de la fonction : `hypotheses_ponderation()`), au format existant (`code`, `enonce`, `nature`, `statut`), statut `STATUT_HYPOTHESE_DECLAREE` : nature et réassurance déclarées du montant ; date de mesure déclarée, donc montant connu au plus tard au début de l'exposition ; un montant par contrat, tenu constant dans le calcul sur sa durée ; montants d'une tête sommés (ou, sans `id_tete`, non sommés). Codes (`definition_montant`, `date_mesure_montant`, `montant_tenu_constant`, `montants_par_tete`), énoncés et natures : examen, § 1, point 7, « Hypothèses déclarées ». `assembler_fiche()` les recopie sans changement de code. **Écart déclaré à l'ADR 0016, point 8.1** : le champ `hypotheses_recette` n'est plus « absent sous `lignes_dates_completes` », mais absent sous cette recette **sans le rôle**.

***Mention du 24/12/2026 (#626).*** *Énoncé de `montants_par_tete` complété dès que `id_contrat` manque : mention du même jour au point 6.6.*

### 10. Fiche, rapport figé, rejeu

10.1. **`VERSION_FICHE` reste 8** : aucun champ de fiche n'est ajouté. La définition du montant est dans `fiche$plan` (ADR 0014, point 8 ; ADR 0016, points 7.1 et 8.2) ; `fiche$roles` porte `montant` ; `hypotheses_recette` et `hypotheses_brut$statuts` existent. Critère : `fiche/@noms` et `fiche/version_fiche` identiques de R1 à R31. **Écart à la spécification, § 5**, qui l'incrémentait.

10.2. **Rapport figé.** Chaque commit qui ajoute un élément à l'objet ajoute son rendu : après #626 comme après #627, `ecrire_rapport()` écrit une construction pondérée (test). Le rapport nomme la pondération, la définition déclarée, le statut de chaque borne, et montre les taux non pondérés à côté (#627). Statuts : avis (0′), § 7 ; phrases propres du rapport : dues par `actuary` (« Conséquences »).

10.3. **Rejeu.** `rejouer_fiche()` rejoue une fiche pondérée sans code nouveau : les contrôles des points 3 et 5 sont dans la couche partagée (test : chaque refus obtenu aussi par le rejeu).

### 11. Tests, références, simulateur, coûts

11.1. **Simulateur inchangé** (précédent R30). Les jeux pondérés sont écrits dans les tests : le jeu du § 6 de l'avis (0′), ligne par ligne ; un jeu simulé par `simuler_portefeuille()` auquel le test ajoute une colonne de montants tirée sous une graine de la plage 22 510 000 à 22 519 999, déclarée au commit qui l'emploie.

11.2. **Références.** À l'étape (R) : R13, R14 et R17 (#622) ; les 27 références en lignes (point 4.2) ; **R32 créée** (taux bruts pondérés, sans table finale : jeu de référence plus une colonne de montants, plan `donnees`, `exposition`, `brut`). Seule R30 reste intacte. Les chemins `double` nouveaux demandent une clé de `TOLERANCES` (ADR 0009, point 3.4), à déclarer par annotation de l'ADR 0009 à (R), sur avis d'`actuary` ; avis d'`actuary` du 23/12/2026 : 1e-12 pour les cinq colonnes du point 7.1, dans la table d'exposition et là où `poisson_pondere` les recopie, pour les totaux `exposition_jours_ponderee` et `evenements_ponderes` des diagnostics, et pour toutes les colonnes `double` de `poisson_pondere`, `concentration_montant` et `deces_effectifs` compris (écart maximal mesuré sous permutation des lignes : 1,3e-14). `paliers` entre dans `RESUMES_PAR_EMPREINTE` ; les montants de R32 sont entiers, pour que cette empreinte ne dépende pas de la plateforme.

***Mention du 24/12/2026 (étape (R) faite, #622, #626, #627).*** *Régénération de R1 à R29 et R31 (`5357806`), puis création de R32 (`f3a2a5c`), R30 sans écart ; 23 clés de `TOLERANCES` à 1e-12, sur avis d'`actuary` : ADR 0009, annotations du 24/12/2026.*

11.3. **Invariants à tester**, en plus des critères des issues : (i) à lignes égales, colonnes existantes de l'exposition et table `poisson` `identical()` avec et sans le rôle ; (ii) complétude du point 3.4 ; (iii) chaque refus des points 3, 5 et 7.2 levé seul, et par `rejouer_fiche()` ; (iv) `paliers` : recouvrement exact de chaque observation, somme des jours des paliers bornés à la période égale à `exposition_jours` ; (v) aller-retour du plan ; (vi) `resultat/@noms` de l'étape `donnees` inchangé sans le rôle ; (vii) `montant_maximal == 0` si et seulement si `exposition_jours == 0` et `evenements == 0` ; (viii) dans une cellule à D ≥ 1, à 1e-12 en relatif : 1 ≤ `deces_effectifs` ≤ D, `concentration_montant` ≥ 1/D, `concentration_montant` × `deces_effectifs` ≥ 1 ; sans décès, les deux `NA_real_` ; (ix) un décès le premier jour de la période : D = 1 et D^w = montant de la tête ; (x) une colonne `integer` dont une somme dépasse 2 147 483 647 ; (xi) chaque cas du point 7.2. **Tests existants à adapter** : ceux qui épinglent le refus actuel du rôle sont connus par lecture seulement (`tests/unitaires/test_catalogue_recettes.R:236`, `test_donnees.R:68`, `test_validation.R:610`) ; leur recensement par exécution de la batterie unitaire sur le prototype a été interrompu : *non vérifié*.

11.4. **Concordance.** Chaque commit `moteur:` qui ajoute une définition de premier niveau (`MOTIFS_MONTANT`, `ADMISSION_PONDERATION`, `controler_admission_ponderation`, `controler_definition_montant`, `paliers_montant`, `taux_poisson_pondere`…) vient avec un commit `docs:` minimal ou une ligne de `tests/concordance_attente.csv`.

11.5. **Temps et mémoire** (mesure M4, prototype) : sous le rôle seulement, de l'ordre de **+45 % sur `donnees` + `exposition`**, et un besoin de mémoire au moins égal à celui de la construction actuelle pendant le second découpage. Aucun coût sans le rôle. Le coût des paliers dans l'empreinte du résultat n'est pas mesuré. Critère 8 de #626 : mesure à 10⁶ et 5 × 10⁶ lignes, script versé sous `tests/mesures/`. Repli si la mémoire dépasse : libérer les morceaux des observations avant de découper les paliers, puis découpage par blocs ; aucun code compilé sans ADR (ADR 0002, point 6).

***Mention du 23/12/2026 (#626, étape (2d) ; critère 8).*** *Mesures rapportées par `coder-approfondi` (`tests/mesures/cout_ponderation_montants.R`), hors plateforme de référence, un seul passage par cas : ordres de grandeur.*

| Cas | Sans le rôle | Avec le rôle | Écart de temps |
|---|---|---|---|
| `donnees` + `exposition`, 10⁶ lignes | 7,5 s ; 669 Mo | 13,0 s ; 994 Mo | +73 % |
| `donnees` + `exposition`, 5 × 10⁶ lignes | 39,6 s ; 2 965 Mo | 82,0 s ; 4 324 Mo | +107 % |

*Le surcoût dépasse les +45 % du prototype et croît avec la base ; sa répartition par étape n'est pas mesurée, l'écart n'est donc pas expliqué. Les deux replis prévus sont employés : morceaux des observations libérés avant le découpage des paliers, et `paliers_montant()` par blocs (`COUPLES_BLOC_PALIERS`). Une tête à 10 000 contrats simultanés : 14,1 → 6,1 s et 4 154 → 308 Mo, sommes identiques au bit (12,4 s et 4,2 Go au message de `caf09cc`, autre passage). La mémoire est bornée ; le temps reste quadratique en nombre de contrats d'une même tête.*

***Mention du 24/12/2026 (#626, `c70c9f2`).*** *Avec `id_tete` et sans `id_contrat`, la recherche des lignes répétées (`lignes_repetees()`, point 6.6) s'ajoute : 1,6 s à 10⁶ lignes et 9,0 s à 5 × 10⁶ (*rapporté* par la session) ; 0,6 s et 3,3 s sur une autre base synthétique (mesure d'`architect`). Ordres de grandeur, hors plateforme de référence. Le tableau ci-dessus, mesuré avec les deux identifiants, ne la comprend pas.*

### 12. Étapes de code

**#626**, quatre commits `moteur:`, chacun cohérent seul :

| Commit | Contenu | Résultats |
|---|---|---|
| (2a) | `MOTIFS_MONTANT` dans `MOTIFS_LIGNES`, conditions, libellés, évaluation, règle des motifs de tête (point 4) | 27 références, structure seule ; tableau avant / après ; visa d'`actuary` |
| (2b) | type `numerique` et rôle facultatif (point 1) ; `ponderation_montants` (point 2) ; `ADMISSION_PONDERATION` complète, **toutes les étapes à `non`**, sa fonction et son test de complétude (point 3) ; `definition_montant` (point 5) | aucun ; le rôle est connu, toute étape est refusée |
| (2c) | `paliers_montant()`, `resultat$paliers`, avertissements `ponderation_unite_contrat` et `exclusion_montant` ; rendu au rapport ; ligne `donnees` à `oui` | aucun sans le rôle |
| (2d) | argument `paliers`, colonnes du point 7, refus `ponderation_hors_plage`, `hypotheses_recette` ; rendu ; ligne `exposition` à `oui` ; mesure de temps et de mémoire | aucun sans le rôle |

Après (2d), `brut` est refusé **en entier** sous le rôle (`ponderation_etape_non_admise`) : aucun taux non pondéré dans une construction dite pondérée.

**#627**, deux commits `moteur:` : (3a) `taux_poisson_pondere()`, table `poisson_pondere`, statuts, états, avertissement ; ligne `brut` à `oui` et lignes de ses estimateurs ; (3b) rendu au rapport figé, test sur les textes (« exact », « couverture au moins égale au niveau »), plan R32 inscrit sans référence jusqu'à (R). La contre-vérification par `asht` et le constat de couverture restent à l'étape (4) du plan.

***Mention du 24/12/2026 (avis d'`actuary`, #627, critère 8).*** *Le test de la loi vraie retrouvée sur un jeu simulé, à montants indépendants de la mortalité, est codé en (3b) (`tests/unitaires/test_ponderation_montants.R`).*

***Mention du 24/12/2026 (étape (4) faite, #627).*** *Relevé `asht` et constat de couverture versés par `b9c2519` ; visa d'`actuary-approfondi` : `docs/recherche/2026-12-24-couverture-taux-pondere-avis-etape-4.md`.*

### 13. Ce que B73 code (décidé ici dans son principe, arrêté à son plan)

13.1. **Lever des lignes de `ADMISSION_PONDERATION`** (point 3.2), en transmettant `recette$ponderation_montants` aux étapes ouvertes ; elles lisent les colonnes du point 7 : la somme des carrés et les événements pondérés s'ajoutent sur une plage d'âges, une année ou un segment (chaque tête n'a qu'un événement, donc une seule cellule), le plus grand montant s'y prend au maximum. Aucun palier n'est lu en aval de `exposition`.

13.2. **Nom de la pondération dans la table finale.** `x$table` gagne un **huitième élément `ponderation`**, toujours présent : `NULL` sans pondération ; sinon la liste (`role`, `nature`, `date_mesure`, `reassurance`). Précédent : l'élément `marge` (ADR 0024). Raison : la pondération change le sens des q_x (moyenne pondérée par les montants exposés, non transposable à un portefeuille de répartition différente) ; la table doit le dire seule, sans la fiche. L'export CSV l'écrit dans son en-tête avec les autres éléments de `x$table`, et par une mention de `mentions_table_finale()` (ADR 0025, points 2.5 et 4.1). **Coût** : `table/@noms` et un chemin de plus dans les 17 références à table finale, structure seule, visa du mainteneur ; à joindre à la régénération de B73. `VERSION_FICHE` n'en dépend pas.

13.3. **Validation sans tests.** Sous le rôle, l'étape `validation` rend le ratio O/A en montants et ne tire aucun aléa. `replications` et la graine **restent exigés par la forme du plan**, que `valider_plan()` contrôle sans les rôles, et sont sans effet : l'avertissement `validation_ponderee_sans_tirage` (texte : examen, § 1, point 7) et une mention de la section `validation` du rapport le disent, d'autant que la fiche écrit « graine du plan » (`graine_mention`). Précédent direct : sous `relation_table = ajustee_hors_outil`, `validation` exige `replications` et la graine et n'effectue aucun tirage (`tirages_effectues = 0`), parce que le caractère aléatoire est une constante de l'étape (ADR 0015, point 7.2) ; voir aussi #404 et M810. `tirages_effectues` vaut `0L` ; chaque test non calculé garde sa ligne, avec un état nommé ; la mention du rapport renvoie à une construction non pondérée pour les tests. **Écart déclaré** à la règle « un paramètre sans effet n'est pas admis » (ADR 0016, point 7.3 ; ADR 0007, point 5.1, graine), borné à ce cas et déjà admis dans le précédent cité. Option écartée : rendre `replications` et la graine conditionnels au rôle, ce qui demande une troisième sorte de paramètre conditionnel et un second contrôle de la graine après les rôles.

13.4. **#628** (mentions du rapport figé) garde sa forme à fixer au plan de B73 (M1196).

### 14. Identifiant de tête pour le bootstrap (`claude/bootstrap`, second consommateur)

14.1. **B72 n'ajoute aucun identifiant de tête au seam** : les paliers sont formés dans `donnees`, par observation, et une observation appartient à une seule tête. Le besoin relevé par la revue du plan (constat 13) est servi sans lui.

14.2. **Forme fixée pour `claude/bootstrap`**, qui la code : l'objet `fenetres_exposition` gagne un élément **`tete`** (`integer`, une valeur par observation : rang de la tête dans l'ordre de première apparition), formé par une seule fonction à partir des observations (`unite` sous l'unité tête, `id_tete` sous l'unité contrat quand il est déclaré, le rang de l'observation sinon). Il n'entre **ni dans `observations`, ni dans l'objet résultat, ni dans la fiche** : aucune référence ne change par ce seul ajout.

14.3. **L'unité tirée est distincte de l'unité de fusion** (condition de M1188) : `tete` désigne ce que le bootstrap tire, `observation` ce que la fusion a produit ; plusieurs observations peuvent avoir la même tête. Un bootstrap pondéré, hors v1, tirerait des têtes, donc leurs observations, donc leurs paliers par la colonne `observation` : les deux objets se raccordent sans réécriture. D'ici là, le bootstrap est refusé sous le rôle par une ligne de `ADMISSION_PONDERATION` (point 3.4).

## Options écartées

Les options propres à chaque point sont dans la « Décision » (1.4, 3.6, 4.3, 5.4, 6.7, 13.3). Deux options transversales :

- **Annotations seules, sans ADR** : trois décisions sont neuves (nature de la pondération ; admission fermée hors matrice ; paliers au seam), et six ADR acceptés sont précisés ou contredits en un point au moins.
- **Un module `ponderation`** : contraire à l'ADR 0007, point 1.2 (un module par famille de méthodes) ; le code propre tient dans `donnees` (faits), `exposition` (sommes) et `brut` (taux), et un module de plus changerait le graphe.

## Écarts à des ADR acceptés (récapitulatif)

| ADR, point | Écart | Où |
|---|---|---|
| 0003, points 2 et 4 | rôle `montant` admis, type `numerique` ; extension sur avis d'`actuary`, conforme au point | 1 |
| 0007, points 4.1, 5.1 et 6.3 | rôle facultatif à conditions propres ; champ conditionnel `definition_montant` ; ajouts compatibles à l'objet résultat | 1, 5, 6 à 8 |
| 0011, point 5.1 | `definition_montant` dans l'ordre de `CHAMPS_PLAN` et dans `canoniser_plan()` | 5.2 |
| 0016, points 5.1 et 5.2 | seconde constante et seconde fonction d'admission | 3.5 |
| 0016, point 8.1 | `hypotheses_recette` présent sous les lignes avec le rôle | 9 |
| 0016, point 7.3 ; 0007, point 5.1 | `replications` et graine sans effet sous une validation pondérée (B73) | 13.3 |
| 0017, point 4.1 ; 0020, point 6.5 | admission d'une méthode sous le rôle dans la constante centrale | 3.5 |
| 0020, point 3.1 ; 0024 | huitième élément de `x$table` (B73) | 13.2 |

Aucun invariant de `CLAUDE.md`, « Architecture », n'est touché : point d'entrée unique, « data.frame et des rôles », modules et graphe inchangés, aucune dépendance.

## Conséquences

- **Fichiers** (B72, après acceptation) : `R/donnees.R`, `R/construire_table.R`, `R/exposition.R`, `R/brut.R`, `R/rapport.R` (`canoniser_plan()`, rendu) ; tests dans des fichiers propres ; `tests/reference/outils_reference.R` (R32, tolérances) ; `tests/mesures/` ; `docs/latex/` par `docwriter` en fin de branche. `NAMESPACE` et `DESCRIPTION` inchangés.
- **Contrats partagés touchés** (`docs/agents/routage.md`, § 4.2) : catalogue des rôles et recettes ; format du plan ; objet résultat (ajouts compatibles). **Non touchés** : signatures de `construire_table()` et de `rejouer_fiche()`, format de la fiche, `ETAPES`, `MATRICE_RECETTES`, graphe d'appels, format des jeux simulés, critère de non-régression.
- **Effet sur les résultats : aucun par le présent ADR.** Par B72 : 27 références en structure seule (motifs) ; R13, R14 et R17 (#622) ; R32 créée ; aucune table finale, aucun verdict. Par B73 : 17 références en structure seule (élément `ponderation`), une référence à table finale pondérée créée, visa du mainteneur.
- **Annotations datées**, écrites par `architect` à l'acceptation (23/12/2026) : ADR 0003, 0007, 0011, 0016, 0017, 0020 ; ADR 0009 à l'étape (R) ; ***23/12/2026*** : ADR 0012, point 2.7, au commit (2c). **`CONTEXT.md`** : entrées « Table pondérée par les montants », « Montant », « Définition du montant », « Palier de montant », « Montant au décès », « Plus grand montant d'une cellule », « Admission sous pondération » ; « Recette d'exposition » et « Cellule pondérée » précisées. **`docs/exigences.md`, E2.8** : annotation portée à l'acceptation (texte de l'avis (0′), § 7, complété par la correction C14 de l'examen : carrés sommés par contrat si aucun identifiant de tête n'est déclaré).
- **Ce que l'ADR ne règle pas** : quelques textes encore dus par `actuary` avant le commit qui les emploie, tous les autres étant rendus (avis (0′) et examen) — les libellés des trois motifs de `MOTIFS_MONTANT` (2a), les phrases propres du rapport figé (2c, 2d, 3b), et, pour `STATUTS_BRUT` (3a), les statuts de `probabilite` et les colonnes `loi_supposee` et `calcul` des lignes `poisson_pondere` ; le masquage d'un décès par un motif de ligne autre que ceux du montant (examen, § 4 ; #630) ; l'algorithme de `paliers_montant()` et son coût, dus par `coder` et mesurés ; la forme de #628 ; le bootstrap pondéré, le binomial et le lissage pondérés, les stocks et les agrégats pondérés, le rachat (hors v1).
- **Critères d'acceptation mesurables**, en plus de ceux des issues : `"montant" %in% CATALOGUE_RECETTES$facultatifs[[1]]` ; `"ponderation_montants" %in% names(deduire_recette(roles))` ; `"definition_montant" %in% CHAMPS_PLAN` et non dans `CHAMPS_PLAN_REQUIS` ; `nrow(MATRICE_RECETTES) == 48` ; `VERSION_FICHE == 8L` ; `formals(calculer_exposition)` finit par `paliers` ; `identical(ESTIMATEURS_BRUT, c("poisson", "binomial", "kaplan_meier"))` ; `grep` du point 2.3 ; test de complétude vert ; `graphe_modules.R`, `recettes_invariant.R`, `messages_refus.R` et les trois batteries verts sous les deux locales.

## Points tranchés à l'acceptation (23/12/2026)

- **A. Nature** (point 1) : rôle facultatif de la recette des lignes — **accepté, M1197**. Écarté : quatrième recette.
- **B. Motifs** (point 4) : option (A), les trois motifs toujours au tableau, 27 références régénérées en structure seule — **accepté, M1198**. Écarté : option (B), aucune référence, une seconde règle.
- **C. Admission** (point 3) : constante centrale fermée et testée en complétude (paramètres logiques compris), avec les deux écarts du point 3.5 aux ADR 0017 (point 4.1) et 0020 (point 6.5) — **accepté, M1197**. Écarté : refus dans les modules.
- **D. Refus par recette** (point 1.3) : refus existant `role_non_pris_en_charge`, avec la mise en garde documentaire du point 1.3 — **accepté, M1199**. Écarté : deux motifs propres, `ponderation_agregats` et `ponderation_stocks`.
- **E. B73** (points 13.2 et 13.3) : huitième élément `ponderation` de `x$table` (17 références en structure, visa du mainteneur) et validation pondérée qui garde `replications` et la graine sans effet, avec avertissement — **principes acceptés, M1200**, à revoir au plan de B73.
- **F. Examen de fond d'`actuary-approfondi`** : rendu le 23/12/2026, visa sous les corrections C1 à C15, portées ci-dessus (`docs/recherche/2026-12-23-ponderation-montants-examen-adr-0027.md`).

Issues : #623, #626, #627, #622 ; #630 (point 4.4) et #631 (point 2.3) ; #628 et `claude/bootstrap` pour les points 13 et 14.

## Annotation du 24 décembre 2026 — points 4.4, 7.2, 8.3 et 13 : forme arrêtée de ce que B73 code (#632, #633, #628), et sort de #630

***Statut : proposée le 24/12/2026 ; acceptée le même jour par le mainteneur (étape P de B73, M1211), avec ses réponses à Q-M1 (M1209) et à Q-R1 (M1210) (*rapportées* par la session, questionnaires du 24/12/2026).*** *Trois rédactions avant l'acceptation : `bfe849c` ; `d5216e3`, après la relecture sous Fable (M1208) ; puis les corrections V1 à V4 du visa d'`actuary-approfondi` (`docs/recherche/2026-12-24-b73-visa-adr-0027-actuary.md`), qui ne changent ni formule ni résultat. L'acceptation ne vaut pas visa des références de (R1) ni de R33.*

*Rédigée par `architect-approfondi` (Opus, sans Fable) le 24/12/2026, étape (0″) de `claude/ponderation-positionnement` (B73, PR brouillon #636, tête `b5ca8c8`). Sources : spécification d'`actuary-approfondi` (`docs/recherche/2026-12-24-b73-specification-actuary.md`, « la spécification B73 »), lecture des textes par `regulatory-approfondi` (`docs/recherche/2026-12-24-b73-lecture-textes-regulatory.md`, « la lecture B73 ») et textes finals d'`actuary-approfondi` (`docs/recherche/2026-12-24-b73-textes-visa-actuary.md`, « les textes finals B73 »), confirmés par `regulatory-approfondi` (`…-b73-textes-confirmation-regulatory.md`) ; relecture sous Fable (`docs/recherche/2026-12-24-b73-relecture-fable.md`, constats C1 à C14) et **corrections d'`actuary-approfondi`** (`docs/recherche/2026-12-24-b73-corrections-specification-actuary.md`, « les corrections B73 »). **Ordre de priorité : le visa (« le visa B73 »), puis les corrections, puis les textes finals, puis la spécification.** Le visa remplace deux textes de statut des corrections, § 2.3 et § 3, qui ne portent plus aucun chiffre de simulation : ces chiffres vont à la documentation, tirés du constat de couverture. **Le fond n'est pas rejugé ici** : formules, statuts, états et textes sont ceux de ces avis, auxquels la présente annotation renvoie sans les recopier ; `coder` les y prend, sous les noms du point (c). Mesures d'`architect` : R 4.3.3, hors plateforme de référence. Marques : *vérifié* (lecture citée ou mesure exécutée), *hypothèse*, *non vérifié*. Rien de ce qui précède n'est réécrit.*

**(a) Point 4.4 — #630 décidée, hors de B73.** Le défaut des autres motifs de ligne (décès masqué) est corrigé par un **refus**, requis en v1, dans `claude/refus-donnees-suites`, juste après B73 (M1206). La règle du point 4.4, pour les seuls motifs du montant, est inchangée.

**(b) Une agrégation, deux gardes, deux formules.** Le point 13.1 dit que les étapes de B73 somment les colonnes du point 7 et prennent le plus grand montant au maximum. Chaque règle est écrite une fois :

| Règle | Lieu | Appelants |
|---|---|---|
| **Agrégation** sur des groupes de cellules : D, D^w, E^w ou A^w et somme des carrés en sommes, plus grand montant au **maximum** (nom indicatif `agreger_montants()`) | `exposition`, qui possède les colonnes | `positionnement`, `fermeture`, `validation` ; elle sert aussi au **reste d'un segment** |
| **Garde d'entrée**, sur les sommes d'un groupe, avant toute borne : conditions, ordre et grandeur citée des corrections B73, § 1.3 | `exposition`, à côté de `controler_plage_ponderation()` ; la condition sur 1/π est dans `validation` | les mêmes |
| **Garde de sortie**, sur le rapport et ses bornes : finis, ordonnés, au plus 1/π pour une partie de segment (corrections B73, § 1.4) | `exposition`, à côté de la garde d'entrée : elle lit des valeurs et ne connaît aucune formule | les mêmes |
| **Taux, SMR et rapport O/A** : `taux_poisson_pondere()`, A^w à la place de E^w (point 8.3) | `brut` | `brut`, `positionnement`, `fermeture`, `validation` |
| **Rapport d'un sous-groupe à son segment**, `bornes_sous_groupe()` (corrections B73, § 1.2 ; M1209) | `validation` : une seule relation et une seule étape l'emploient, à côté de `sous_groupes_positionnee()`, dont elle étend la règle | `validation` |

- **Refus.** Les deux gardes lèvent `ponderation_hors_plage`, motif du point 7.2, sous le **module de l'étape appelante**, reçue en argument (précédent : `controler_plage_ages()`), avec `details = list(grandeur, valeur)` et un seul texte.
- **Champ de la garde d'entrée.** `positionnement` : chaque segment, après les refus `positionnement_sans_attendu` et `positionnement_sans_deces`. `validation` : l'ensemble, tout sous-groupe qui a au moins une cellule retenue, **par décompte**, jamais par A^w > 0, et le **reste du segment** quand l'intervalle du sous-groupe est calculé. `fermeture` : les groupes qui ont au moins un âge exposé, et chaque ligne par âge exposée hors ω ; sans âge exposé, l'état `attendus_nuls` demeure, sans refus.
- **Pourquoi deux gardes.** Celle du point 7.2 porte sur chaque cellule ; après agrégation, des bornes infinies sortaient sous un état défini. Une garde d'entrée seule laissait encore passer des `NaN` sur des montants extrêmes (constat C1, *mesuré* par la relecture et par `actuary`). La forme retenue calcule en part, sans carré à D^w = 0. `PLAGE_ATTENDUS` ne s'applique pas à A^w : `attendus_cellules()` reste appelée sur les décomptes.
- **Lois gamma.** Forme et échelle, que deux formules emploient dans deux modules, sont extraites en `loi_gamma_montants()`, dans `brut`. Condition : table `poisson_pondere` `identical()` (R32 ; *vérifié* par `actuary` sur prototype, à refaire sur le code).
- **Textes de statut communs** aux trois étapes (régime, indépendance, statuts des sommes, complément sans identifiant de tête, « non calculé ») : dans `brut`, à côté de `mention_independance()`, le seul module que les trois appellent déjà pour des statuts. Même précaution de marquage que `MENTION_INTERVALLE_FERMETURE` pour les constantes de `R/fermeture.R`, évaluées avant `R/outils.R`.
- **Graphe** : `positionnement`, `fermeture` et `validation` peuvent appeler `exposition` et `brut` (`APPELS_AUTORISES`, `tests/controles/graphe_modules.R`, *vérifié*). Les commentaires d'en-tête de `R/fermeture.R` (« `calculer_exposition()` seule », « `mention_independance()` seule ») sont à mettre à jour.
- **Identité des montants** (`positionnement` et `validation`, comme l'identité des décomptes) : D^w retenu, sans attendu et hors plage d'âges font le total, à la tolérance des corrections B73, § 6 (C6), qui croît avec le nombre de cellules ; au-delà, erreur de programmation. Trois diagnostics sous le rôle : `evenements_ponderes_sans_attendu`, `evenements_ponderes_hors_plage`, `evenements_ponderes_total` (spécification B73, § 5).

**(c) Noms.** Ceux des avis sont retenus, sauf deux :

| Proposé | Retenu | Raison |
|---|---|---|
| `cellules_ponderees` (`positionnement` et `validation`) | **`cellules_montants`** | « cellule pondérée » désigne la cellule pondérée par un lisseur (`CONTEXT.md` ; ADR 0017, point 5.8) ; le point 2.1 évite déjà ce mot |
| `rapport_pondere` (`validation`) | **`rapport_oa_pondere`** | homonyme de la fonction `rapport_pondere()` de `R/rapport.R` : lu dans `validation`, il fait échouer `graphe_modules.R` (« appel interdit validation -> rapport », *vérifié* sur une copie) |

Les textes qui citent ces deux noms, ou leurs chemins, les prennent corrigés ; rien d'autre n'y change. Sont retenus tels quels : `smr_pondere`, `sous_groupes_ponderes`, `observations_ages_ponderees`, `observations_groupes_ponderees` ; les colonnes `attendus_ponderes`, `rapport_oa` (nom déjà employé par `fermeture`), `part_attendus`, `concentration_montant_reste` ; les états `non_calcule_sous_ponderation`, `tests_non_calcules_sous_ponderation` (famille `non_etabli_sous_…`) et `sans_attendu` ; le groupe `au_dela_fin_table` ; le motif `positionnement_modele_pondere` ; les codes `exclusion_segments_multiples` et `validation_ponderee_sans_tirage` ; les clés de mention du point (h) ; `parametres$statuts_montants` (point (g)) ; les fonctions `loi_gamma_montants()` et `bornes_sous_groupe()`. La fonction que les corrections B73, § 2.3, nomment `sommes_montants()` rend des textes : elle s'appelle `statuts_sommes_montants()`. Aucun de ces noms n'est l'homonyme d'un symbole de `R/` (*vérifié*, `grep`).

**(d) Point 13.1 — positionnement.** Sous le rôle, `resultat$smr` est `identical()` à celui de la construction sans le rôle, à lignes égales. S'ajoutent `resultat$smr_pondere` (mêmes segments, même ordre) et `resultat$cellules_montants`, aux colonnes et dans l'ordre des corrections B73, § 2.1. `table_positionnee` est la table **pondérée** : `qx` et bornes sont l'image de θ^w ; les bornes `borne_*_exacte` valent `NA` (précédent : `brass`, ADR 0015, annotation du 18/12/2026) ; `borne_inf_fay_feuer` et `borne_sup_fay_feuer` s'insèrent après les bornes asymptotiques, avant `etat`. L'état `qx_arrondi_un`, son avertissement et l'étape `validation` lisent `smr_pondere`, jamais `smr`. `brass` et `glm_reference` sont refusées sous `positionnement_modele_pondere`, nom arrêté ici. `positionnement_sans_deces` reste un seul refus, même motif et même place ; sous le rôle, son texte et `details$attendus` sont en montants (C11). Statuts : lignes ajoutées ou remplacées dans `parametres$statuts`, une par colonne.

**(e) Point 13.1 — fermeture.** Les deux tables en décomptes gardent événements et expositions ; attendus, rapports et bornes y valent `NA` sous `non_calcule_sous_ponderation` : la table fermée est pondérée, un attendu en nombres y mêlerait deux mesures. Deux tables propres portent les montants (colonnes : corrections B73, § 2.1), avec un troisième groupe, `au_dela_fin_table`. Statuts : `parametres$statuts` garde deux colonnes (`grandeur`, `statut`) ; sous le rôle, les lignes `attendus` et `intervalle` prennent le texte « non calculé », `au_dela_fin_table` est inchangée, et les lignes en montants s'ajoutent en fin, sous des noms de grandeur distincts (corrections B73, § 2.2).

**(f) Point 13.2 — élément `ponderation`.** Confirmé (M1205) : huitième, toujours présent, `NULL` sans le rôle ; sinon liste nue de quatre chaînes, `role`, `nature`, `date_mesure`, `reassurance`. `table_finale()` le reçoit par un argument et le pose à ses trois passages ; ni la marge ni la combinaison ne le changent. `controler_table_finale()` et `controler_table_apres_marge()` exigent huit noms, et `ponderation` non `NULL` **si et seulement si** `recette$ponderation_montants`. Sous le rôle, chaque ligne de `sorties$statut` reçoit le complément de la spécification B73, § 7.3, posé **dans `table_finale()`**, à la formation de la table avant marge : la fonction la recalcule à son troisième passage, et un complément posé par l'orchestration disparaîtrait sous une marge non neutre (C9).

**(g) Point 13.3 — validation.** Confirmé (M1205) : aucun tirage, `replications` et graine exigées et sans effet. Trois tables s'ajoutent sous le rôle : `cellules_montants`, `rapport_oa_pondere` (une ligne) et `sous_groupes_ponderes` (mêmes lignes, même ordre et mêmes clés que `sous_groupes`) ; colonnes : corrections B73, § 2.1. Précisions :
- **Décomptes gardés.** Sous `independante` et `ajustee_hors_outil`, la table validée est la référence, non la table pondérée : SMR, attendus et, sous la première, bornes exactes en nombres restent produits, `identical()` à la construction sans le rôle (principe du point 8.1). Sous `positionnee`, tout ce qui rapporterait des décomptes à la table pondérée vaut `NA` sous `non_calcule_sous_ponderation`.
- **Statistiques en nombres retirées, sous les trois relations** : tests, résidus, X² et G², `mape`, `r2`, distance et fluctuation. Celles qui ne sont pas des tests seraient justes sous `independante` ; elles sont laissées à une construction sans le rôle, qui les donne à l'identique (C7, application de M1185 et de M1205 ; présenté au mainteneur avec l'option de les garder sous `independante`, non retenue, M1211). Chaque ligne reste, `NA`, son statut remplacé ; `sequences_runs` a zéro ligne ; `tirages_effectues` vaut `0L`.
- **Rapport calculé, jamais posé** : un segment entier vaut 1 à l'arrondi près (C8), sans borne, sous `contraint_par_positionnement` ; plusieurs segments dont un partiel, sans borne, `bornes_non_definies`.
- **Lieu des statuts** (C2) : les tables nouvelles ont leurs statuts dans **`parametres$statuts_montants`** (`table`, `grandeur`, `statut` ; une ligne par colonne, texte selon la relation), formé sous le rôle seulement. Raison : `parametres$statuts_sous_groupes` a deux colonnes et décrit une seule table ; l'élargir changerait les références. Il garde, avec `statistiques$statut`, les grandeurs en décomptes. `cellules_montants` n'a pas de ligne propre. Le complément sans identifiant de tête s'ajoute aux lignes que les corrections B73, § 2.2, énumèrent, et à elles seules.
- **Partie d'un seul segment sous `positionnee`** (question Q-M1) : ***réponse du mainteneur, M1209 : (a), les deux intervalles côte à côte.*** État `produite`, colonnes `part_attendus` et `concentration_montant_reste` renseignées ; textes de statut : le visa B73, § 2. La variante (b), rapport seul (corrections B73, § 3), n'est pas codée ; elle reste le repli de la règle R2 du constat de couverture, sur décision du mainteneur.
- `relation_table = "lissee"` : ligne de refus sous `lissage_pondere`, que le test de complétude exige ; inatteignable aujourd'hui, l'étape `lissage` étant refusée avant.

**(h) Mentions, et leurs lieux** (textes : les textes finals B73, avec la phrase de `table_du_moment` et les mentions `positionnement_pondere` et `validation_ponderee` des corrections B73, § 6 ; `fermeture_ponderee` : spécification B73, § 7.5).

| Clé | Lieu | Rapport figé | CSV | Condition, lue dans l'objet |
|---|---|---|---|---|
| `table_ponderee` (quatre fragments), puis `table_ponderee_certification` | `mentions_table_finale()`, après les mentions existantes, `table_apres_marge` comprise | oui | oui | `table/ponderation` non `NULL` |
| `table_du_moment` (#628) | `mentions_table_finale()`, en dernier | oui | oui | table finale d'une transition d'état d'arrivée `deces` |
| `comparaison_table_ponderee` | `mentions_comparaison()`, après `comparaison_portee` | oui | non : l'étape n'est pas exportée | `table/ponderation` non `NULL`, toute nature de comparaison |
| `comparaison_rente_ponderee` | `mentions_comparaison()`, après `comparaison_rente_viagere` et `comparaison_provisions` | oui | non | en plus, au moins une comparaison de nature `rente_viagere`, quel que soit son domaine |
| `positionnement_pondere`, `fermeture_ponderee`, `validation_ponderee` | en tête de la section de leur étape | oui | non | plan de la fiche pondéré (point 10.2) |

- `table_ponderee_certification` suit la table, et non la section « Validité et usage déclarés » : elle dit une limite de la table quel que soit l'usage déclaré, et un CSV circule sans son rapport. Que l'outil ne prenne pas parti sur la certification d'une table pondérée répond à la question Q-R1 : ***réponse du mainteneur, M1210 : (a), l'outil ne prend pas parti.*** Le texte confirmé par `regulatory` est codé tel quel.
- Une mention sur la table lit `table/ponderation` ; une mention d'étape lit le plan de la fiche : aucune ne teste le rôle.
- La phrase sur l'arrêté du 1er août 2006 et la fin de `table_du_moment`, modifiées par `actuary`, sont confirmées par `regulatory` (`docs/recherche/2026-12-24-b73-textes-confirmation-regulatory.md`).
- La fin de `validation_ponderee` est celle de la variante (a) (corrections B73, § 6 ; M1209).

***Mention du 24/12/2026, après l'acceptation (#632, étapes (2) et (3)).*** *Un avis d'`actuary`, `docs/recherche/2026-12-24-b73-textes-etapes-2-3-actuary.md`, prend la **tête de l'ordre de priorité**, pour les textes seuls : il remplace `positionnement_pondere`, `fermeture_ponderee` et le quatrième fragment de `table_ponderee`, ajoute `positionnement_forme_ponderee` (ADR 0012, mention du même jour) et corrige, sous `coale_kisker`, les statuts des bornes de la fermeture, qui citaient une plage d'ajustement que cette procédure n'a pas. Il rend neutres, pour toute construction, le début du refus `niveau_fermeture_invalide` et le domaine du paramètre `niveau` de la fermeture, `valider_plan()` ne connaissant pas les rôles. Aucune formule, aucun état, aucun nom ne change ; ni message ni domaine de paramètre ne sont dans les références (à confirmer par le relevé, étape (3)).*

**(i) Point 13.4 — #628.** Mention 1 : **avertissement** `exclusion_segments_multiples` de l'étape `donnees` (précédent : `exclusion_montant`), un par motif exclu, sous une transition de la personne. Le code vérifie lui-même cette condition pour `unite_segment_incoherent`, que `CONDITIONS_EVALUATION_MOTIFS` ne lie pas au porteur (*vérifié*, `R/donnees.R`). **Le texte dépend du motif**, ici et dans le complément du refus `ligne_invalide` : la voie du couple tête et segment ne vaut que pour `tete_segment_incoherent` ; pour `unite_segment_incoherent`, la voie est de renoncer à la segmentation (textes finals B73, § 4 ; textes du refus : corrections B73, § 6, C13). Les avertissements étant dans `CHAMPS_FICHE_EXPORT`, la mention est au rapport **et** au CSV. Mention 2 : clé `table_du_moment`, ci-dessus. Aucun champ, aucun drapeau : `VERSION_FICHE` reste 8.

**(j) Effet sur les résultats.** Sans le rôle, **34 lignes et elles seules** : `table/@noms` et `table/ponderation` dans les 17 références à table finale (*mesuré* sur un prototype du seul élément `ponderation` ; le reste ne l'est pas). Les autres ajouts n'y touchent pas, sous quatre conditions que chaque commit vérifie :
1. tables, colonnes, diagnostics, statuts et hypothèses nouveaux ne sont formés **que sous le rôle**, sans élément `NULL` ni ligne à zéro ajoutés autrement ; `ponderation` est la seule exception ;
2. un état ajouté à une constante `ETATS_*` des étapes `fermeture`, `positionnement` et `validation` n'entre dans aucun objet : celles que B73 étend ne sont pas restituées (*vérifié*, `grep`) ;
3. aucun statut existant n'est reformulé hors du rôle : les tables `parametres/statuts` sont dans l'objet, et un mot changé toucherait toutes les références de l'étape ;
4. mentions et messages ne sont pas dans les références, qui figent l'objet et non son rendu ; aucun des 32 plans n'exclut de ligne sous `tete_segment_incoherent` ni `unite_segment_incoherent` (*vérifié*) : `exclusion_segments_multiples` n'y paraît pas.

Dans les 17 fichiers régénérés, l'en-tête (empreintes du résultat et du code, plateforme) change aussi : ce ne sont pas des grandeurs, elles se comptent à part des 34 lignes (relecture, § 5).

Les octets du rapport figé et du CSV de toute table finale de décès changent (`table_du_moment`, ligne `table/ponderation`) : ce n'est pas un résultat. R33 est créée ; ses clés de tolérance entrent par une annotation de l'ADR 0009 à l'étape (R2).

**(k) Options écartées.** (1) *Gardes dans `brut`, avec les formules* : la plage de calcul est une propriété des colonnes, contrôlée dans `exposition` depuis le point 7.2 ; un motif et un texte en deux lieux. *Garde d'entrée seule* : réfutée par C1. (2) *Formule du sous-groupe dans `brut`* : un seul appelant, dans un autre module. (3) *Colonnes pondérées ajoutées aux tables existantes* : une ligne porterait deux états et deux rapports. (4) *Statuts des tables nouvelles dans `parametres$statuts_sous_groupes`* : voir (g). (5) *Drapeau de `fiche$validite_usage` pour #628* : toutes les références changées et `VERSION_FICHE` incrémentée, pour un fait que l'objet dit déjà.

**Contrat partagé** : objet résultat (ajouts compatibles, ADR 0007, point 6.3). Catalogue des rôles, format du plan et de la fiche, signatures publiques, graphe : inchangés. ADR annotés le même jour, acceptés avec elle : 0012, 0015, 0020, 0023, 0024, 0025. Les écarts aux ADR 0007 et 0016 déclarés au point 13.3 sont inchangés.

Issues : #623, #628, #630, #632, #633. Décisions M1204 à M1206, M1208 à M1211. Branche `claude/ponderation-positionnement` (B73), PR #636.

## Annotation du 25 décembre 2026 — points 3.2, 8 et 13, et annotation du 24/12/2026, (b), (e), (g), (h) et (i) : constat des étapes (3) à (6) de B73 (#632, #633, #628)

*Rédigée par `architect` le 25/12/2026, sur `claude/ponderation-positionnement` (B73, PR #636). Annotation de **constat** : aucune décision nouvelle ; rien de ce qui précède n'est réécrit. Avis d'`actuary-approfondi` du 25/12/2026, sous `docs/recherche/` : `2026-12-25-b73-etape-3-reponses-actuary.md`, `…-etape-4-reponses-actuary.md`, `…-plan-couverture-precision-actuary.md`, `…-constat-couverture-avis-actuary.md` et `…-628-textes-actuary.md`. Ils passent en tête de l'ordre de priorité, chacun pour les points qu'il traite.*

**(a) Point 3.2 — état d'`ADMISSION_PONDERATION`** (*vérifié* sur le paquet installé). Les étapes `positionnement`, `fermeture`, `marge`, `coherence_regularite`, `validation` et `comparaison` sont admises ; `lissage`, `table_unique`, `homogeneite` et `importance_exclusions` restent refusées. Valeurs refusées : `binomial` et `kaplan_meier` (`brut`), `brass` et `glm_reference` (`positionnement`), `kannisto_k2` comme méthode et comme variante (`fermeture`), `lissee` (`validation`).

**(b) Motif `ponderation_etape_non_admise`** (question d'`audit`). Depuis #633, aucune ligne ne le porte. Il est gardé, avec son texte, pour une étape future dont la forme pondérée ne serait pas mise en œuvre : une étape ajoutée au moteur doit avoir sa ligne (points 3.1 et 3.4). Aucune construction ne pouvant le lever, il est éprouvé en appel direct, par injection d'une table d'admission modifiée (`tests/unitaires/test_ponderation_montants.R`).

**(c) Précisions des formes de l'annotation du 24/12/2026.**
- **(b), garde d'entrée de la fermeture** : « sans âge exposé, l'état `attendus_nuls` demeure, sans refus » a une limite. Un tel groupe garde `concentration_montant` et `deces_effectifs`, qui ne dépendent pas de A^w ; si (D^w)² n'est pas fini, `ponderation_hors_plage` est levé (grandeur `evenements_ponderes`). L'absence d'exposition ne provoque toujours aucun refus par elle-même.
- **(b), garde de sortie** : « au plus 1/π » s'entend de la seule **borne supérieure produite** d'une partie de segment, à 1e-12 près en relatif ; ni le rapport ni la borne inférieure ne sont comparés au plafond, l'ordre des bornes les y tenant quand la borne supérieure est produite (*lu*, `controler_rapports_montants()`, `R/exposition.R` ; revue finale de B73, `83bc806`).
- **(e), statuts** : une ligne `exposition_centrale_ponderee` s'ajoute à ceux de la fermeture.
- **(h), mentions** : `validation_reference_ponderee` s'ajoute, à la place de `validation_reference` ; liste et décompte : ADR 0012, mention du 25/12/2026.
- **(i), #628** : deux textes des corrections B73, § 6, sont remplacés, le refus `tete_segment_incoherent` (C13) et `table_du_moment` (C12). Le premier demandait de déclarer le recodage dans la provenance, qui ne l'admet pas : il renvoie au rapport sur le nettoyage des données, établi hors de l'outil.

**(d) Constat de couverture (étape (6)) : passé** au commit `314e565`, passage unique sous les graines définitives, 126 scénarios, hors plateforme de référence (relevé : `docs/recherche/2026-12-25-b73-constat-couverture-releve.md`). *Constats de simulation* pour R1 à R3 ; R0 est sans aléa.

| Règle d'arrêt | Comparaisons | Dépassements |
|---|---|---|
| R0, montants égaux | 54 (écart relatif maximal 1,3e-15) | 0 |
| R1, log-normal, partie A, g = 0 | 20 | 0 |
| R2, Fay-Feuer du rapport d'un sous-groupe à son segment | 126 (minimum 95,16 %) | 0 |
| R3, Fay-Feuer du SMR agrégé | 44 (minimum 95,01 %) | 0 |

- **w_M des règles R2 et R3**, parties B et B+ : plus grand montant exposé **du groupe** (sous-groupe, reste du segment) dans la réplication, comme le moteur ; pour le SMR agrégé, le plus grand des deux. « Plus grand palier du portefeuille », en B+, était une erreur de rédaction du plan, corrigée avant le passage ; cette variante est imprimée hors règle.
- **Conséquences** : la variante (a) de M1209, deux intervalles côte à côte, est maintenue ; le repli (b) n'est pas employé ; M1183 n'est pas rouverte.
- **Portée** : aucune couverture de Fay-Feuer inférieure à 94,5 % n'est établie dans ces scénarios, au niveau 95 %. Ce n'est pas une garantie : une grille finie n'établit pas de minimum. L'intervalle log-normal descend à 42,79 % pour le rapport et à 56,71 % pour le SMR.

**(e) Sans identifiant de tête.** La mention `ponderation_intervalles` et l'avertissement `ponderation_unite_contrat` limitent désormais au régime asymptotique l'affirmation « intervalles trop étroits » (texte : avis du constat, § 3 et complément). L'avertissement étant dans l'objet, l'empreinte du résultat change pour toute construction pondérée sans `id_tete` ; aucune référence ne le porte (*vérifié*).

**(f) Point 11 — R33** : ADR 0009, annotation du 25/12/2026. Créée sur la CI le 25/12/2026 (exécution 51787662344, sur `a8e0cdc` ; commit de référence `db5f818`) ; visa du mainteneur donné le même jour (**M1213**).

**Effet sur les résultats** : aucun taux, aucune table, aucun verdict ; R1 à R32 inchangées (*rapporté*, messages de `cc3cdd0` et `3252a02` ; relevé de l'étape (R2) pour #628, *vérifié*). **Contrat partagé** : inchangé.

Issues : #628, #632, #633. Décisions M1183, M1209, M1213. ADR 0009 et 0012. Branche `claude/ponderation-positionnement` (B73), PR #636.

## Annotation du 25 décembre 2026 — point 4.4 : le décès masqué par un autre motif de ligne, règle arrêtée (#630)

*Rédigée par `architect-approfondi` (Opus, sans Fable) le 25/12/2026, étape (0″) de `claude/refus-donnees-suites` (B74, PR brouillon #639), sur `215452c`, **avant tout code**. **Statut : acceptée le 25/12/2026 (M1224)** par le mainteneur (étape P de B74, *rapporté*), proposée le même jour. Rien de ce qui précède n'est réécrit. Fond, textes et cas tests : spécification d'`actuary-approfondi`, `docs/recherche/2026-12-25-b74-specification-actuary.md` (« la spécification B74 »), qui fait foi ; ses mesures sont citées *rapportées*. Les noms de fonctions nouvelles sont indicatifs.*

**(a) Renvoi soldé.** Le point 4.4 disait que les autres motifs de ligne avaient « aujourd'hui ce même défaut », et l'annotation du 24/12/2026, (a), qu'un refus le corrigerait. La règle est fixée à l'ADR 0016, annotation du même jour, (a) à (e) : `tete_observee_apres_deces` lit aussi les lignes écartées pour un autre motif, dans les deux sens (décès masqué, observation postérieure masquée ; M1215).

**(b) Règle du point 4.4, pour les seuls motifs du montant : inchangée.** Une ligne dont le seul défaut est son montant reste une ligne **propre** : les quatre motifs de tête s'y évaluent et s'y marquent. Une ligne qui porte un autre motif est seulement **relue** : elle témoigne pour le seul `tete_observee_apres_deces`, et n'est pas marquée. Les deux règles ne se confondent pas ; sans ligne relue, l'évaluation est celle d'aujourd'hui.

**Effet sur les résultats** : aucun par la présente annotation ; R32 et R33 identiques attendues (*rapporté*, prototype).

Issues : #630, #626. Décisions M1206, M1215. ADR 0016. Branche `claude/refus-donnees-suites` (B74), PR #639.

## Annotation du 26 décembre 2026 — points 14.2 et 14.3 : `tete` est porté par l'objet `contributions_exposition` ; ligne d'admission de l'étape `incertitude` (ADR 0028 ; #643)

*Rédigée par `architect-approfondi` le 26/12/2026, étape (0″) de `claude/bootstrap` (B75, PR brouillon #645), sur `61448f6`, sur Fable (consultation 2/3), **avant tout code**. **Statut : acceptée le 26/12/2026 (M1240)** par le mainteneur, avec l'ADR 0028 (étape P de B75, *rapporté*), proposée le même jour. Rien de ce qui précède n'est réécrit.*

**(a) Point 14.2 : le porteur change, la forme non.** `tete` reste un `integer`, une valeur par observation, rang de la tête dans l'ordre de première apparition, formé par une seule fonction, hors d'`observations`, de l'objet résultat et de la fiche. Il est porté par un objet **`contributions_exposition`**, rendu par le seam « fenêtres » quand l'étape `incertitude` est au plan, et non par `fenetres_exposition` (ADR 0028, point 4). Raisons : `fenetres_exposition` sert Kaplan-Meier, qui n'est pas rejoué, et se libère après `brut` ; former `tete` à chaque construction en changerait le temps sans l'étape. Sous les stocks, les observations du seam ne portent plus d'identifiant (`fenetres_stocks_successifs()`) : le bras de la recette le rend avec elles.

**(b) Point 14.3.** Le refus annoncé est la ligne d'étape `incertitude` de `ADMISSION_PONDERATION`, à `non`, motif `incertitude_ponderee` ; l'étape n'étant pas admise, elle n'a aucune ligne de valeur (point 3.4). L'unité tirée reste distincte de l'unité de fusion : ADR 0028, point 5.2.

**(c) Point 2.1, par analogie.** La recette validée gagne la propriété `unite_tiree`, à côté de `montants_par_tete` : aucun module ne teste le rôle `id_tete` pour savoir ce que le bootstrap tire.

**Effet sur les résultats** : aucun ; aucune référence ne change par ces seuls ajouts.

Issues : #643. Décisions M1188, M1235. ADR 0028. Branche `claude/bootstrap` (B75), PR #645.

## Annotation du 30 décembre 2026 — point 13.2 : une table finale pondérée n'est pas suivie en v1 (ADR 0029, point 14 ; #658)

*Rédigée par `architect-approfondi` (Opus, sans Fable) le 30/12/2026, étape P de `claude/suivi-experience` (B78, PR brouillon #665), sur `5b5f886`, avant tout code. **Statut : acceptée le 30/12/2026 (M1307)** par le mainteneur, avec l'ADR 0029 (*rapporté*). Rien de ce qui précède n'est réécrit.*

**Nouveau lecteur de l'élément `ponderation`.** `suivre_experience()` refuse, sous `table_ponderee_non_suivie`, un objet `construction` dont `table/ponderation` n'est pas `NULL` : le suivi compte des décès, la table décrit des montants, et le rapport O/A pourrait s'écarter de 1 sans que rien n'ait changé. Le refus tient jusqu'au suivi en montants (M1291). Deux conditions de `regulatory` : l'écart à E2.18 est nommé (#664, documentation), et le message ne laisse pas croire que la comparaison n'est plus due par l'entreprise.

**Élément absent.** Sous la fiche 8, un objet construit avant `04829ca` ne porte pas `ponderation` : l'absence se lit « sans pondération », car aucune table finale pondérée ne lui est antérieure (ADR 0029, point 2.5).

**Effet sur les résultats** : aucun.

Issue : #658. Décisions M1291, M1307. ADR 0029. Branche `claude/suivi-experience` (B78), PR #665.
