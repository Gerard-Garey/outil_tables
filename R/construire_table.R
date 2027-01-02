# -----------------------------------------------------------------------------
#  R/construire_table.R : point d'entrée unique, orchestration seule
#  (ADR 0004 ; ADR 0005, points 3 et 6 ; ADR 0007, points 3.1, 5 et 6 et
#  annotation du 17/10/2026 ; issues #11, #14 et #15)
#
#  - ETAPES, PARAMETRES_ETAPES : catalogue des étapes (ordre, fonction
#    d'étape, étapes préalables, aléa, table construite) et de leurs
#    paramètres (nom, type, domaine, condition d'un paramètre conditionnel :
#    recette, ou valeur d'un paramètre gouvernant de la même étape), recensé
#    par la documentation ; controler_parametres_recette() : présence des
#    paramètres conditionnels selon la recette retenue (ADR 0016, point 7.2) ;
#    controler_parametres_condition() : présence des paramètres conditionnels
#    selon la valeur de leur gouvernant (ADR 0017, point 3) ;
#  - table_construite() : table construite de l'étape productrice exécutée,
#    contrat commun contrôlé (ADR 0017, points 1.2 et 1.5), dont la grille
#    segments x âges de grille_plage() (module exposition ; #224) ;
#  - controler_table_finale() : contrat de la table finale x$table, assemblée
#    par table_finale() (module fermeture) dès qu'elle est déterminée (ADR
#    0020, points 2.2 et 2.3 ; #430), puis, sous la voie A de la table
#    unique, par un second passage de table_finale() sur la combinaison
#    (ADR 0022, points 3.1 à 3.4 ; #450) ; huitième élément `ponderation`
#    (ADR 0027 ; #632) ;
#  - valider_plan() : plan validé entièrement avant toute exécution (codes
#    structurels du plan ; valeurs contrôlées par les modules qui les
#    emploient, sans réimplémentation : controler_parametres_donnees(),
#    controler_parametres_exposition(), controler_parametres_brut(),
#    controler_gouvernants_lissage(), controler_parametres_lissage(),
#    controler_parametres_positionnement(), controler_methode_fermeture(),
#    controler_variante_methode_fermeture() (#432),
#    controler_parametres_fermeture(), controler_parametres_homogeneite(),
#    controler_parametres_coherence_regularite(),
#    controler_relation_table(), controler_parametres_validation(),
#    controler_parametres_importance_exclusions(),
#    controler_voie_table_unique(), controler_effet_structure() (#485),
#    controler_parametres_table_unique(), controler_parametres_incertitude(),
#    controler_admission_incertitude() (#643)) ; en dernier,
#    controler_textes_plan() (#634 : texte du plan non convertible en UTF-8) ;
#    exporté (contrôle de saisie à sens métier, E4.3) ;
#  - PARAMETRES_CLE_TABLE, controler_forme_tables(), cles_citees(),
#    controler_tables_reference(), controler_tables_rejeu() : tables de
#    référence reçues par l'argument tables_reference, contrôles 1.3 (entrée
#    de construire_table()) et 7 bis (rejeu) de l'ADR 0015 (#73) ;
#    table_citee() : table de la clé citée par une étape (`positionnement`,
#    #167 ; `coherence_regularite`, une par clé, #144 ; `validation`, #4) ;
#  - controler_plan_roles(), controler_entrees() : contrôle des entrées en
#    deux couches (#82) ; la première (plan, rôles, recette, convention,
#    matrice recette x étape x estimateur, provenance) est partagée par
#    construire_table() et rejouer_fiche() ; la
#    seconde y ajoute le contrôle 1.3, la convention de l'étape `lissage`
#    (controler_convention_lissage(), module lissage) et les contrôles
#    d'entrée des étapes qui lisent une table (controler_entrees_validation(),
#    module positionnement, pour `positionnement` puis `validation` si elle
#    cite une table ; controler_entrees_coherence_regularite(), module
#    validation, pour chaque table de `coherence_regularite`, #144), et n'est
#    appelée que par construire_table() ; toutes deux
#    rendent les valeurs validées transmises aux étapes ;
#  - construire_table() : contrôle les entrées une fois (controler_entrees()),
#    calcule l'empreinte des données, exécute les étapes dans l'ordre du plan
#    (executer_etape()), assemble l'objet `construction` et la fiche (module
#    `rapport`) ;
#  - executer_etape() : exécution d'une étape, d'un état à l'état suivant
#    (ADR 0028, point 2.1 ; #643), en transmettant les champs du plan et les
#    valeurs validées (p, recette, convention) en arguments nommés (une
#    fonction d'étape ne reçoit jamais le plan entier et ne contrôle rien) ;
#  - etat_vide(), RESTITUTIONS_NEUTRES, plan_replication(),
#    chaine_replication() : chaîne de la table avant marge rejouée sous des
#    poids de tirage, par executer_etape() (étape `incertitude` ; ADR 0028,
#    points 2.1 et 3 ; #643) ;
#  - suivre_experience() : point d'entrée du suivi d'expérience (E2.18 ; ADR
#    0029 ; #658) : valider_plan_suivi() et controler_entrees_suivi(), étapes
#    donnees et exposition par executer_etape() (sous une table de génération,
#    exposition_generation_suivi(), #663), calculer_suivi() (module
#    validation), objet `suivi` et sa fiche (module rapport) ; exporté ;
#  - rejouer_fiche() : rejeu outillé d'une fiche (E3.7 ; ADR 0012, point 3 ;
#    #86), de construction ou de suivi (ADR 0029, point 10.4 ; #661) :
#    contrôles de la fiche et des données, puis un seul appel de
#    construire_table(), ou de suivre_experience(), sur les rôles, le plan et la
#    provenance de la fiche, et les tables de référence reçues ou relues ; le contrôle 1.3 et les
#    contrôles d'entrée des étapes qui lisent une table (positionnement,
#    validation) sont faits une fois, par construire_table() (#82) ;
#    bilan des contrôles et des témoins, hors de l'objet ; exporté.
#
#  Aucun calcul. Peut appeler tous les modules sauf `simulation` (ADR 0007,
#  point 2.1).
# -----------------------------------------------------------------------------

# Champs de premier niveau du plan (ADR 0007, point 5.1 ; M48, M49). `graine`
# est requise dès qu'une étape du plan tire un aléa, interdite sinon.
# `inventaires` (grille des inventaires ; ADR 0014, point 4 ; ADR 0016,
# point 7.1 ; #180) est requis si la recette retenue emploie le rôle
# date_inventaire, interdit sinon (controler_inventaires_recette()) ; sa forme
# et son alignement sur la période sont contrôlés par valider_plan()
# (controler_inventaires_plan()). `validite_usage` (E3.8 ; ADR 0023, points 3.1
# et 3.2 ; M880, M886 ; #523) : bloc des champs déclarés de validité et
# d'usage, requis dans tout plan, vide explicite admis pour chacun de ses
# trois éléments ; contrôlé par controler_validite_usage() (module donnees),
# lu par la seule fiche (assembler_fiche()) : aucune étape ne le reçoit.
# `definition_montant` (E2.8 ; ADR 0027, point 5) : définition déclarée du
# montant, requise si et seulement si la recette est pondérée
# (controler_definition_montant_recette()), sans défaut ; forme contrôlée par
# controler_definition_montant() (module donnees).
CHAMPS_PLAN <- c("transition", "periode", "delai_declaration", "inventaires", "definition_montant", "segmentation",
                 "graine", "validite_usage", "etapes")
CHAMPS_PLAN_REQUIS <- c("transition", "periode", "delai_declaration", "segmentation", "validite_usage", "etapes")

# Étapes de la branche, dans l'ordre des modules : fonction d'étape (module),
# étapes préalables dont les résultats sont employés (colonne liste, vecteur
# vide sans préalable ; #15, spécification d'actuary, A.9, et #38 : `brut`
# emploie les fenêtres transmises par `exposition`, et non plus les
# observations de `donnees`, pour l'estimateur de Kaplan-Meier ; `donnees`
# reste dans les préalables de `brut`, préalable transitif par `exposition` :
# les détails du refus etape_prealable_manquante sont figés par les témoins
# de tests/unitaires/test_brut_kaplan_meier.R, #27), tirage d'un aléa.
# `validation` (#4 ; M242) : préalables `donnees` et `exposition` (`brut`
# n'en est pas un : mu^ s'obtient par taux_poisson()), aléatoire (Monte-Carlo,
# graine requise ; ADR 0015, point 7.2). `importance_exclusions` (#69 ;
# M242) : module `validation`, préalables `donnees` et `exposition`, non
# aléatoire ; après `validation`, dont elle lit le résultat (comparateur 2)
# si et seulement si `validation` est au plan. `positionnement` (#167 ; F4) :
# module `positionnement`, après `brut`, préalables `donnees` et
# `exposition`, non aléatoire. `homogeneite` (#168 ; F10) : module
# `validation`, après `positionnement` et avant `validation` (premier rang que
# permet l'ordre des modules), préalables `donnees` et `exposition`,
# aléatoire (Monte-Carlo conditionnel ; chaque étape aléatoire tire sous la
# graine du plan, flux propre, F11). `lissage` (#223 ; ADR 0017, point 2.1) :
# module `lissage`, après `brut` et avant `positionnement`, préalables
# `donnees`, `exposition` et `brut` (table binomial), non aléatoire. Colonne
# `table_construite` (ADR 0017, point 1.5) : nom de l'élément du `resultat`
# de l'étape productrice qui porte la table construite (`table_lissee` pour
# `lissage`, `table_positionnee` pour `positionnement`), NA pour les autres
# étapes ; lue par executer_etape() (table_construite()) et par
# valider_plan() (une seule étape productrice par plan, D9), aucun nom
# d'étape productrice n'est testé. `coherence_regularite` (#144 ; ADR 0017,
# point 13.1) : module `validation`, après `homogeneite` et avant
# `validation` (ordre des Lignes directrices, chap. 4 : II et III.1, puis
# III.2), préalables `donnees` et `exposition`, non aléatoire ; elle lit la
# table construite, dont l'étape productrice est exigée au plan par le refus
# coherence_sans_table_construite (valider_plan()). `fermeture` (#430 ; ADR
# 0020, point 6.1) : module `fermeture`, après `positionnement` et avant
# `homogeneite` (seul rang que permet l'ordre des modules), préalables
# `donnees` et `exposition`, non aléatoire, table_construite NA (elle ne
# produit pas de table construite, point 6.2) ; l'étape productrice est
# exigée au plan par le refus fermeture_sans_table_construite et son domaine
# (transition dont l'état de départ est porté par la tête) par le refus
# fermeture_transition_contrat (valider_plan() ; #461). `table_unique` (#450 ;
# ADR 0022, point 1.1) : module `fermeture`, après `fermeture` et avant
# `homogeneite`, préalables `donnees` et `exposition`, non aléatoire,
# table_construite NA ; l'étape productrice est exigée au plan par le refus
# table_unique_sans_table_construite et son domaine par le refus
# table_unique_transition_contrat (valider_plan()) ; la fermeture n'est pas
# requise. `incertitude` (#643 ; ADR 0028, point 1.1) : module `fermeture`,
# après `table_unique` et avant `marge` (elle porte sur la table avant marge et
# ne la modifie pas), préalables `donnees` et `exposition`, aléatoire (tirage
# des têtes sous la graine du plan, flux propre), table_construite NA ; l'étape
# productrice est exigée au plan par le refus incertitude_sans_table_finale
# (valider_plan()). `comparaison` (#524 ; ADR 0023, point 1.1) : module `validation`,
# au dernier rang (elle lit x$table telle que la construction la rend, après
# toute étape qui la détermine ; aucune étape ne lit son résultat),
# préalables `donnees` et `exposition`, non aléatoire, table_construite NA ;
# l'étape productrice est exigée au plan par le refus
# comparaison_sans_table_finale et son domaine (état d'arrivée de la
# transition `deces`, lu dans TRANSITIONS$arrivee) par le refus
# comparaison_transition_hors_deces (valider_plan()). `marge` (#530 ; ADR
# 0024, point 1.1) : module `fermeture`, après `incertitude` et avant
# `homogeneite` (rang 9 de 14 ; ADR 0028, point 1.1 : fermeture, table unique
# et marge gardent l'ordre des transformations de x$table), préalables `donnees` et
# `exposition`, non aléatoire, table_construite NA ; l'étape productrice est
# exigée au plan par le refus marge_sans_table_finale et son domaine (état
# d'arrivée `deces`, lu dans TRANSITIONS$arrivee, M920) par le refus
# marge_transition_hors_deces (valider_plan()).
ETAPES <- data.frame(
  etape = c("donnees", "exposition", "brut", "lissage", "positionnement", "fermeture", "table_unique", "incertitude",
            "marge", "homogeneite", "coherence_regularite", "validation", "importance_exclusions", "comparaison"),
  module = c("donnees", "exposition", "brut", "lissage", "positionnement", "fermeture", "fermeture", "fermeture",
             "fermeture", "validation", "validation", "validation", "validation", "validation"),
  fonction = c("preparer_donnees", "calculer_exposition", "calculer_taux_bruts", "calculer_lissage",
               "calculer_positionnement", "calculer_fermeture", "calculer_table_unique", "calculer_incertitude",
               "calculer_marge", "calculer_homogeneite", "calculer_coherence_regularite", "calculer_validation",
               "calculer_importance_exclusions", "calculer_comparaison"),
  prealable = I(list(character(0), "donnees", c("donnees", "exposition"), c("donnees", "exposition", "brut"),
                     c("donnees", "exposition"), c("donnees", "exposition"), c("donnees", "exposition"),
                     c("donnees", "exposition"), c("donnees", "exposition"), c("donnees", "exposition"),
                     c("donnees", "exposition"), c("donnees", "exposition"), c("donnees", "exposition"),
                     c("donnees", "exposition"))),
  aleatoire = c(FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, FALSE, TRUE, FALSE, TRUE, FALSE, FALSE),
  table_construite = c(NA, NA, NA, "table_lissee", "table_positionnee", NA, NA, NA, NA, NA, NA, NA, NA, NA),
  stringsAsFactors = FALSE
)

# Catalogue des paramètres par étape (ADR 0007, point 5.2 et annotation du
# 17/10/2026) : aucun défaut. Les valeurs sont contrôlées par le module de
# l'étape. Règle commune (#23) : chaque paramètre a exactement le type de base
# de la colonne `type` et ne porte aucun attribut (ni names, ni dim, ni
# classe), sinon refus sous le motif propre au paramètre. Colonne `recette`
# (ADR 0016, points 7.2 et 7.3 ; M331) : NA pour un paramètre requis sous
# toute recette (parametre_manquant, valider_plan()) ; le nom d'une recette
# du catalogue pour un paramètre conditionnel, requis sous cette recette et
# interdit sous les autres (parametre_manquant, parametre_inattendu,
# controler_parametres_recette(), après la sélection de la recette).
# Colonnes `selon` et `valeurs` (ADR 0017, points 3.2 et 3.3) : NA et
# character(0) pour un paramètre sans condition sur la valeur d'un autre ;
# sinon le nom du paramètre gouvernant de la même étape (sans condition, de
# type character) et les valeurs du gouvernant sous lesquelles le paramètre
# est requis, interdit sous les autres (parametre_manquant,
# parametre_inattendu, controler_parametres_condition(), dans
# valider_plan()). Un paramètre porte au plus une condition : `recette` ou
# `selon`. Règle 3.3 : un paramètre est requis quand sa condition est
# remplie et interdit sinon ; un paramètre sans condition est requis sous
# tous les plans.
PARAMETRES_ETAPES <- list(
  donnees = data.frame(
    parametre = "exclusions",
    type = "character",
    domaine = "codes de motif de ligne ou de tête, sans doublon ; vide explicite admis",
    recette = NA_character_,
    selon = NA_character_,
    valeurs = I(rep(list(character(0)), 1L)),
    stringsAsFactors = FALSE),
  exposition = data.frame(
    parametre = c("convention", "par_annee", "entree_entre_inventaires"),
    type = c("character", "logical", "character"),
    domaine = c("plus_fine, dernier_anniversaire ou age_atteint_annee", "TRUE ou FALSE",
                "premier_inventaire ou milieu (hypothèse d'entrée entre inventaires)"),
    recette = c(NA_character_, NA_character_, "stocks_successifs"),
    selon = NA_character_,
    valeurs = I(rep(list(character(0)), 3L)),
    stringsAsFactors = FALSE),
  brut = data.frame(
    parametre = c("estimateurs", "niveau"),
    type = c("character", "double"),
    domaine = c(paste("sous-ensemble non vide, sans doublon ni NA, de poisson, binomial et kaplan_meier ;",
                      "binomial et kaplan_meier refusés sous par_annee = TRUE ; résultats dans l'ordre",
                      "canonique"),
                "nombre double unique, fini, 0 < niveau \u2264 1 \u2212 2\u207b\u2075\u00b2"),
    recette = NA_character_,
    selon = NA_character_,
    valeurs = I(rep(list(character(0)), 2L)),
    stringsAsFactors = FALSE),
  # Lissage de Whittaker-Henderson (#223, #225 ; ADR 0017, point 3.4 ;
  # spécifications de forme, § 1) : deux gouvernants sans condition (methode,
  # critere_lissage) ; ponderation requise sous wh_quadratique, niveau sous
  # wh_poisson, parametre_lissage sous critere_lissage = declare,
  # intervalle_lissage sous critere_lissage = laml ; tous sans défaut,
  # entiers en double (M246), un integer est refusé (M257).
  lissage = data.frame(
    parametre = c("methode", "plage_ages", "ordre_difference", "critere_lissage", "ponderation", "niveau",
                  "parametre_lissage", "intervalle_lissage"),
    type = c("character", "double", "double", "character", "character", "double", "double", "double"),
    domaine = c(paste("wh_quadratique (critère quadratique de Whittaker-Henderson) ou wh_poisson (vraisemblance de",
                      "Poisson pénalisée sur ln mu)"),
                "deux valeurs entières, 0 <= min <= max",
                "nombre entier unique dans {1, 2, 3, 4}, au plus max(plage_ages) - min(plage_ages)",
                "declare ou laml ; laml refusé sous wh_quadratique",
                "uniforme ou exposition",
                "nombre double unique, fini, 0 < niveau \u2264 1 \u2212 2\u207b\u2075\u00b2 (intervalles de cr\u00e9dibilit\u00e9)",
                "nombre double unique, fini, strictement positif (h sous wh_quadratique, lambda sous wh_poisson)",
                "deux valeurs doubles finies 0 < a < b (bornes de lambda)"),
    recette = NA_character_,
    selon = c(NA, NA, NA, NA, "methode", "methode", "critere_lissage", "critere_lissage"),
    valeurs = I(list(character(0), character(0), character(0), character(0), "wh_quadratique", "wh_poisson",
                     "declare", "laml")),
    stringsAsFactors = FALSE),
  # Méthode requise, sans défaut (M293 ; brass, #588 ; glm_reference, #589) ;
  # plage_ages à valeur entière en double (M246, M257).
  positionnement = data.frame(
    parametre = c("methode", "table_reference", "plage_ages", "niveau"),
    type = c("character", "character", "double", "double"),
    domaine = c("smr (méthode 1), brass (méthode 2), glm_reference (méthode 3)",
                "clé de la table dans l'argument tables_reference, chaîne unique non vide",
                "deux valeurs entières, 0 <= min <= max, couvertes par la table",
                "nombre double unique, fini, 0 < niveau \u2264 1 \u2212 2\u207b\u2075\u00b2"),
    recette = NA_character_,
    selon = NA_character_,
    valeurs = I(rep(list(character(0)), 4L)),
    stringsAsFactors = FALSE),
  # Fermeture (#430 ; ADR 0020, points 7.1 à 7.5, annotation du 01/12/2026,
  # M655) : tous sans défaut ; methode, gouvernant à chaîne unique ; niveau,
  # scalaire de l'étape (P1) ; désignateurs des segments et paramètres par
  # segment en vecteurs parallèles, ordre reçu conservé (aucune entrée dans
  # ordres_canoniques()) ; plage d'ajustement sous les trois méthodes (#431) ;
  # niveau commun à tous les intervalles de l'étape (ADR 0020, annotation du
  # 02/12/2026, (a), M657) ; entiers en double (M246), un integer est refusé
  # (M257). Sensibilité (#432 ; ADR 0020, troisième annotation du 02/12/2026,
  # (b) et (d), M662 à M665) : âges, taux et convention requis dès que
  # l'étape est au plan, communs à toute la table (seconde exception au point
  # 7.3) ; grille des âges de fin de table de variante, commune, vide
  # explicite admis ; second gouvernant variante_methode (aucune ou une
  # méthode), dont dépendent les âges de la variante de méthode, par
  # segment. Procédure de type Coale-Kisker (#433 ; spécification
  # d'actuary-approfondi, commentaire 7348410036, § 3 ; M669 : l'âge pivot est
  # l'âge de raccordement) : cinq paramètres propres sous methode =
  # coale_kisker (plage d'ajustement sans objet), quatre sous
  # variante_methode = coale_kisker (aucune provenance de variante).
  fermeture = data.frame(
    parametre = c("methode", "niveau", "cle_sexe", "cle_segment", "age_raccordement", "age_fin_table",
                  "provenance_age_fin_table", "age_min_ajustement", "age_max_ajustement", "age_terminal",
                  "force_terminale", "provenance_force_terminale", "decalage_debut_fenetre_pente",
                  "decalage_fin_fenetre_pente", "ages_sensibilite",
                  "taux_techniques", "convention_paiement", "variantes_age_fin_table", "variante_methode",
                  "variante_age_raccordement", "variante_age_fin_table", "variante_age_min_ajustement",
                  "variante_age_max_ajustement", "variante_age_terminal", "variante_force_terminale",
                  "variante_decalage_debut_fenetre_pente", "variante_decalage_fin_fenetre_pente"),
    type = c("character", "double", "character", "character", "double", "double", "character", "double", "double",
             "double", "double", "character", "double", "double",
             "double", "double", "character", "double", "character", "double", "double", "double", "double",
             "double", "double", "double", "double"),
    domaine = c(paste("denuit_goderniaux, kannisto_k2 (maximum de vraisemblance de Poisson sur l'exposition centrale),",
                      "kannisto_k1 (moindres carr\u00e9s sur logit m_x) ou coale_kisker (proc\u00e9dure de type",
                      "Coale-Kisker, g\u00e9n\u00e9ralis\u00e9e) ; cha\u00eene unique, m\u00e9thode de tous les segments du plan"),
                paste("nombre double unique, fini, 0 < niveau \u2264 1 \u2212 2\u207b\u2075\u00b2 ; niveau de tous les intervalles de l'\u00e9tape :",
                      "intervalle des observations en zone ferm\u00e9e (exact de Poisson ; en montants, gamma de",
                      "Fay-Feuer et log-normal) et, sous kannisto_k2, intervalles",
                      "des param\u00e8tres (normaux sur l'\u00e9chelle de (ln b, c)) et des forces de cellule",
                      "(m\u00e9thode delta)"),
                paste("modalit\u00e9s de sexe des segments d\u00e9clar\u00e9s, une par segment, si sexe est dans la segmentation ;",
                      "character(0) explicite sinon"),
                paste("modalit\u00e9s du r\u00f4le segment des segments d\u00e9clar\u00e9s, une par segment, si segment est dans la",
                      "segmentation ; character(0) explicite sinon"),
                "x_r, un entier par segment",
                "\u03c9, un entier par segment, au plus 130 (AGE_ABERRANT) ; q_\u03c9 = 1",
                "texte libre obligatoire, un par segment (\u00ab choix de l'entreprise \u00bb admis)",
                "x*, un entier par segment",
                "x_max, un entier par segment",
                "x_T, \u00e2ge terminal, un entier par segment, x_r < x_T < \u03c9",
                paste("m_{x_T}, force terminale d\u00e9clar\u00e9e, un nombre fini par segment, m > 0 et 1 \u2212 exp(\u2212m) < 1",
                      "en double pr\u00e9cision"),
                "texte libre obligatoire, un par segment (\u00ab choix de l'entreprise \u00bb admis)",
                "d_l, d\u00e9but de la fen\u00eatre de pente relatif \u00e0 x_r (\u00e2ge pivot), un entier par segment, d_l < d_u",
                "d_u, fin de la fen\u00eatre de pente relative \u00e0 x_r (\u00e2ge pivot), un entier par segment",
                paste("\u00e2ges entiers strictement croissants, au moins un, communs \u00e0 tous les segments ; au moins le",
                      "premier \u00e2ge de la plage de la table construite, inf\u00e9rieurs \u00e0 chaque \u03c9 compar\u00e9"),
                paste("taux techniques finis, positifs ou nuls, strictement croissants, au moins un, communs \u00e0 tous les",
                      "segments"),
                "a_echoir ou echu (paiement annuel) ; cha\u00eene unique",
                paste("\u03c9\u2032 entiers strictement croissants, au plus 130, sup\u00e9rieurs au dernier \u00e2ge de la plage et \u00e0",
                      "chaque x_r, communs \u00e0 tous les segments ; numeric(0) explicite admis"),
                paste("aucune, denuit_goderniaux, kannisto_k2, kannisto_k1 ou coale_kisker ; cha\u00eene unique ; aucune :",
                      "pas de variante de m\u00e9thode (valeur explicite, non un d\u00e9faut)"),
                "x_r de la variante de m\u00e9thode, un entier par segment",
                "\u03c9 de la variante de m\u00e9thode, un entier par segment, au plus 130",
                "x* de la variante de m\u00e9thode, un entier par segment",
                "x_max de la variante de m\u00e9thode, un entier par segment",
                "x_T de la variante de m\u00e9thode, un entier par segment",
                "m_{x_T} de la variante de m\u00e9thode, un nombre fini par segment",
                "d_l de la variante de m\u00e9thode, un entier par segment",
                "d_u de la variante de m\u00e9thode, un entier par segment"),
    recette = NA_character_,
    selon = c(NA, NA, NA, NA, NA, NA, NA, "methode", "methode", rep("methode", 5L), NA, NA, NA, NA, NA,
              rep("variante_methode", 8L)),
    valeurs = I(c(list(character(0), character(0), character(0), character(0), character(0), character(0),
                       character(0), c("denuit_goderniaux", "kannisto_k2", "kannisto_k1"),
                       c("denuit_goderniaux", "kannisto_k2", "kannisto_k1")),
                  rep(list("coale_kisker"), 5L),
                  rep(list(character(0)), 5L),
                  rep(list(c("denuit_goderniaux", "kannisto_k2", "kannisto_k1", "coale_kisker")), 2L),
                  rep(list(c("denuit_goderniaux", "kannisto_k2", "kannisto_k1")), 2L),
                  rep(list("coale_kisker"), 4L))),
    stringsAsFactors = FALSE),
  # Table unique, voie A (#450 ; ADR 0022, points 2.1 à 2.3, M801) : tous
  # sans défaut ; voie, gouvernant unique sans condition (voie et grandeur
  # déclarées ensemble) ; désignateur cle_segment et paramètres par table
  # unique en vecteurs parallèles (convention de l'ADR 0020, point 7.3) ;
  # effectif et arrondi communs ; entiers en double (M246), un integer est
  # refusé (M257). Voie B (population_regroupee, #491 ; ADR 0022, point 2.2,
  # option E (a), M804) : seul niveau, requis (N1 (a), décision du mainteneur
  # du 07/12/2026, M810 ; #484) : niveau de l'intervalle exact de Poisson du
  # diagnostic de l'informativité de l'absence du sexe ((E-2), point 6.4),
  # scalaire, domaine niveau_admis() ; sans rôle sexe, sans effet (mention
  # fixe du rapport figé), la règle 3.3 de l'ADR 0017 ne conditionnant pas un
  # paramètre à un rôle. Effet de structure (#485 ; ADR 0024, point 7.2 et
  # annotation du 12/12/2026 ; M918, M923 E (a), M924, M928) : second
  # gouvernant effet_structure, sans condition, donc requis dans tout plan qui
  # porte l'étape, sous toute voie (« aucune » : valeur explicite ;
  # structure_declaree admise sous la combinaison seulement, refus
  # effet_structure_hors_combinaison) ; sous structure_declaree, une ligne par
  # (table unique, âge) en vecteurs parallèles (désignateur
  # structure_cle_segment, âges, effectifs des hommes et des femmes), puis
  # provenance, taux et convention de paiement (a_echoir ou echu, continu
  # refusé).
  table_unique = data.frame(
    parametre = c("voie", "cle_segment", "poids_hommes", "provenance_poids_hommes", "age_depart", "effectif_depart",
                  "arrondi", "niveau", "effet_structure", "structure_cle_segment", "structure_age",
                  "structure_effectif_hommes", "structure_effectif_femmes", "structure_provenance", "structure_taux",
                  "structure_convention_paiement"),
    type = c("character", "character", "double", "character", "double", "double", "character", "double",
             "character", "character", "double", "double", "double", "character", "double", "character"),
    domaine = c(paste("combinaison_qx (combinaison des tables finales par sexe en q_x), combinaison_lx (en l_x) ou",
                      "population_regroupee (estimation sur la population regroup\u00e9e, structure par sexe restitu\u00e9e si le",
                      "r\u00f4le sexe est d\u00e9clar\u00e9) ; cha\u00eene unique"),
                paste("modalit\u00e9s du r\u00f4le segment, une par table unique, si segment est dans la segmentation ;",
                      "character(0) explicite sinon"),
                "w, poids des hommes, un nombre de ]0, 1[ par table unique (celui des femmes en est le compl\u00e9ment)",
                "texte libre obligatoire, un par table unique, restitu\u00e9 tel quel",
                paste("x0, un entier par table unique, dans la plage de la table construite et inf\u00e9rieur \u00e0 l'\u00e2ge",
                      "de raccordement de chaque sexe (\u00e2ge estim\u00e9 des deux sexes)"),
                paste("L0, nombre double unique, fini, strictement positif ; sous arrondi = unite, entier et",
                      "inf\u00e9rieur \u00e0 2^52"),
                "aucun ou unite (demi vers le haut, floor(l + 0,5)) ; cha\u00eene unique",
                paste("niveau de l'intervalle exact de Poisson du rapport observ\u00e9s / attendus des lignes sans sexe,",
                      "nombre double unique, 0 < niveau \u2264 1 \u2212 2^-52 ; sans effet sans r\u00f4le sexe"),
                paste("aucune (valeur explicite : effet de structure sur le portefeuille observ\u00e9 seul) ou",
                      "structure_declaree (rapport des valeurs actuelles sous une structure par sexe d\u00e9clar\u00e9e, sous la",
                      "combinaison seulement) ; cha\u00eene unique"),
                paste("modalit\u00e9 du r\u00f4le segment de la table unique de chaque ligne d\u00e9clar\u00e9e, si segment est dans",
                      "la segmentation ; character(0) explicite sinon"),
                paste("\u00e2ge entier de chaque ligne d\u00e9clar\u00e9e, pr\u00e9sent dans la table unique et dans les deux tables",
                      "finales par sexe ; chaque (table unique, \u00e2ge) une seule fois"),
                "N^H_x, effectif d\u00e9clar\u00e9 des hommes de chaque ligne, fini, positif ou nul",
                "N^F_x, effectif d\u00e9clar\u00e9 des femmes de chaque ligne, fini, positif ou nul (N^H_x + N^F_x > 0)",
                "texte libre obligatoire, cha\u00eene unique, restitu\u00e9 tel quel",
                "taux techniques finis, positifs ou nuls, strictement croissants, au moins un",
                "a_echoir ou echu ; cha\u00eene unique (continu refus\u00e9, M924)"),
    recette = NA_character_,
    selon = c(NA, rep("voie", 7L), NA, rep("effet_structure", 7L)),
    valeurs = I(c(list(character(0)), rep(list(c("combinaison_qx", "combinaison_lx")), 3L),
                  rep(list("combinaison_lx"), 3L), list("population_regroupee"), list(character(0)),
                  rep(list("structure_declaree"), 7L))),
    stringsAsFactors = FALSE),
  # Bootstrap par têtes (#643 ; ADR 0028, point 1.2 ; M1243) : deux
  # paramètres sans condition et sans défaut ; replications, à valeur entière
  # en double (M246), un integer est refusé (M257).
  incertitude = data.frame(
    parametre = c("replications", "niveau"),
    type = c("double", "double"),
    domaine = c(paste("nombre entier unique, de 200 à 100 000, avec au moins 10 réplications au-delà de chaque borne :",
                      "200 au niveau 0,90, 400 à 0,95, 2 000 à 0,99"),
                "nombre double unique, fini, 0 < niveau \u2264 1 \u2212 2\u207b\u2075\u00b2"),
    recette = NA_character_,
    selon = NA_character_,
    valeurs = I(rep(list(character(0)), 2L)),
    stringsAsFactors = FALSE),
  # Marge (#530 ; ADR 0024, point 2.1 ; M913, M914) : sept paramètres, tous
  # sans condition et sans défaut ; tables désignées par cle_sexe et
  # cle_segment face aux clés de x$table déduites du plan (cles_table_plan()),
  # facteur et provenance par table en vecteurs parallèles (convention de
  # l'ADR 0020, point 7.3 : aucun recyclage, ordre reçu conservé) ; taux et
  # convention de la restitution de l'effet, communs à toutes les tables. Le
  # plafonnement n'est pas un paramètre (point 2.2 : règle plafonnement_un
  # nommée et restituée sous l'échelle qx). Marge par quantile (#531 ; ADR 0024,
  # annotation du 28/12/2026, (a)) : echelle est gouvernant ; facteur sous les
  # échelles qx et intensite, cinq paramètres quantile_* sous intensite_quantile.
  marge = data.frame(
    parametre = c("echelle", "cle_sexe", "cle_segment", "facteur", "quantile_niveau", "quantile_risque", "quantile_age",
                  "quantile_duree", "quantile_taux", "provenance_facteur", "taux_techniques", "convention_paiement"),
    type = c("character", "character", "character", "double", "double", "character", "double", "double", "double",
             "character", "double", "character"),
    domaine = c(paste("qx (q' = min(k q, 1), r\u00e8gle plafonnement_un), intensite (m' = k m, soit q' = \u2212expm1(k",
                      "log1p(\u2212q))) ou intensite_quantile (m\u00eame transformation, k calcul\u00e9) ; cha\u00eene unique"),
                "modalit\u00e9 de sexe de chaque table, si sexe est une cl\u00e9 de x$table ; character(0) sinon",
                "modalit\u00e9 du r\u00f4le segment de chaque table, si segment est une cl\u00e9 de x$table ; character(0) sinon",
                paste("k, un nombre fini strictement positif par table de x$table, uniforme sur tous ses \u00e2ges ; 1 admis",
                      "(marge neutre pour la table)"),
                "p, niveau de prudence, un nombre par table de x$table, 0,5 < p < 1",
                paste("longevite (quantile p de la rente de calage) ou deces (quantile 1 \u2212 p) ; cha\u00eene unique, commune \u00e0",
                      "toutes les tables"),
                "\u00e2ge entier de la rente de calage, positif ou nul, pr\u00e9sent dans chaque table",
                "dur\u00e9e de la rente de calage : numeric(0) explicite (viag\u00e8re) ou un entier au moins \u00e9gal \u00e0 1",
                "taux de la rente de calage, un nombre fini, positif ou nul",
                "texte libre obligatoire, un par table, restitu\u00e9 tel quel",
                paste("taux finis, positifs ou nuls, strictement croissants, au moins un : taux de la restitution de",
                      "l'effet, communs \u00e0 toutes les tables"),
                "a_echoir, echu ou continu ; cha\u00eene unique"),
    recette = NA_character_,
    selon = c(NA, NA, NA, rep("echelle", 6L), NA, NA, NA),
    valeurs = I(c(rep(list(character(0)), 3L), list(c("qx", "intensite")), rep(list("intensite_quantile"), 5L),
                  rep(list(character(0)), 3L))),
    stringsAsFactors = FALSE),
  # Test d'homogénéité entre segments (#168 ; F10) : paramètres à valeur
  # entière en double (M246), un integer est refusé (M257) ; segmentation du
  # plan non vide (refus homogeneite_sans_segmentation).
  homogeneite = data.frame(
    parametre = c("plage_ages", "tranches_age", "replications"),
    type = c("double", "double", "double"),
    domaine = c("deux valeurs entières, 0 <= min <= max",
                "bornes inférieures entières strictement croissantes, la première égale au minimum de plage_ages",
                "nombre entier unique, au moins 1 (réplications de Monte-Carlo)"),
    recette = NA_character_,
    selon = NA_character_,
    valeurs = I(rep(list(character(0)), 3L)),
    stringsAsFactors = FALSE),
  # Cohérence des taux et régularité de la table construite (#144 ; ADR
  # 0017, point 13.2 ; spécification de forme, § 1) : tous sans condition et
  # sans défaut ; entiers en double (M246), un integer est refusé (M257) ;
  # ordres canonisé par tri croissant (ordres_canoniques()) ; ordre entre
  # segments en trois vecteurs parallèles, longueur 0 explicite admise.
  coherence_regularite = data.frame(
    parametre = c("tables_reference", "plage_ages", "ordres", "ordre_variable", "ordre_superieur", "ordre_inferieur"),
    type = c("character", "double", "double", "character", "character", "character"),
    domaine = c(paste("clés de tables de l'argument tables_reference, évaluées en comparaison, sans NA, non vides, sans",
                      "doublon, dans l'ordre reçu ; vide explicite admis"),
                paste("deux valeurs entières, 0 <= min <= max, dans la plage de l'étape productrice et couvertes par",
                      "chaque table"),
                paste("au moins un entier >= 1, sans doublon, au plus max(plage_ages) - min(plage_ages) ; trié par",
                      "ordre croissant"),
                "variables de segmentation du plan, une par ordre déclaré ; vide explicite admis",
                "modalité attendue supérieure, une par ordre déclaré (H ou F pour sexe) ; vide explicite admis",
                "modalité attendue inférieure, une par ordre déclaré, différente de la supérieure ; vide explicite admis"),
    recette = NA_character_,
    selon = NA_character_,
    valeurs = I(rep(list(character(0)), 6L)),
    stringsAsFactors = FALSE),
  # Paramètres à valeur entière en double (M246) ; un integer est refusé
  # (M257). table_reference conditionnel au gouvernant relation_table (#224 ;
  # ADR 0017, point 3.4) : requis sous independante, ajustee_hors_outil et
  # positionnee, interdit sous lissee (aucune table de référence lue).
  validation = data.frame(
    parametre = c("table_reference", "relation_table", "plage_ages", "tranches_age", "niveau", "replications"),
    type = c("character", "character", "double", "double", "double", "double"),
    domaine = c("clé de la table dans l'argument tables_reference, chaîne unique non vide",
                paste("independante, ajustee_hors_outil, positionnee (étape positionnement au plan, même clé, même",
                      "plage) ou lissee (étape lissage au plan, même plage, sans table_reference)"),
                "deux valeurs entières, 0 <= min <= max, couvertes par la table",
                "bornes inférieures entières strictement croissantes, la première égale au minimum de plage_ages",
                "nombre double unique, fini, 0 < niveau \u2264 1 \u2212 2\u207b\u2075\u00b2",
                "nombre entier unique, au moins 1 (réplications de Monte-Carlo)"),
    recette = NA_character_,
    selon = c("relation_table", NA, NA, NA, NA, NA),
    valeurs = I(list(c("independante", "ajustee_hors_outil", "positionnee"), character(0), character(0), character(0),
                     character(0), character(0))),
    stringsAsFactors = FALSE),
  importance_exclusions = data.frame(
    parametre = "niveau",
    type = "double",
    domaine = "nombre double unique, fini, 0 < niveau \u2264 1 \u2212 2\u207b\u2075\u00b2",
    recette = NA_character_,
    selon = NA_character_,
    valeurs = I(rep(list(character(0)), 1L)),
    stringsAsFactors = FALSE),
  # Comparaison de tables (#524 ; ADR 0023, points 2.1 et 2.3) : tous sans
  # défaut ; comparaisons déclarées en lignes, huit vecteurs parallèles
  # (convention de l'ADR 0020, point 7.3 : même longueur T >= 1, aucun
  # recyclage, ordre reçu conservé ; cle_sexe et cle_segment de longueur T ou
  # 0) ; un gouvernant des cellules par domaine (cellules_tarif,
  # cellules_provisions ; règle 3.2 de l'ADR 0017) ; entiers en double (M246),
  # un integer est refusé (M257). Fermeture déclarée d'une table de
  # comparaison (#529 ; ADR 0024, point 8.1 ; M917 ; M923, E (a)) : gouvernant
  # methode_fermeture_comparaison, sans condition, donc requis dans tout plan
  # qui porte l'étape (« aucune » : valeur explicite) ; une ligne par couple
  # (table, sexe lu) fermé, en vecteurs parallèles, sous toute méthode ; plage
  # d'ajustement sous Denuit-Goderniaux et Kannisto K1 ; cinq paramètres de la
  # procédure de type Coale-Kisker sous celle-ci (noms calqués sur ceux de
  # l'étape fermeture ; âge de fin jamais nommé omega, M873).
  comparaison = data.frame(
    parametre = c("comparaison", "cle_sexe", "cle_segment", "nature", "domaine", "table", "sexe_table", "decalages",
                  "cellules_tarif", "ages_tarif", "taux_tarif", "generations_tarif", "annees_effet",
                  "cellules_provisions", "ages_provisions", "taux_provisions", "generations_provisions",
                  "annees_inventaire", "convention_paiement", "durees", "methode_fermeture_comparaison",
                  "fermeture_table", "fermeture_sexe_table", "fermeture_age_raccordement",
                  "fermeture_age_fin_table", "fermeture_provenance_age_fin_table", "fermeture_age_min_ajustement",
                  "fermeture_age_max_ajustement", "fermeture_age_terminal", "fermeture_force_terminale",
                  "fermeture_provenance_force_terminale",
                  "fermeture_decalage_debut_fenetre_pente", "fermeture_decalage_fin_fenetre_pente"),
    type = c(rep("character", 9L), rep("double", 4L), "character", rep("double", 4L), "character", "double",
             rep("character", 3L), rep("double", 2L), "character", rep("double", 4L), "character",
             rep("double", 2L)),
    domaine = c("identifiant de la comparaison de chaque ligne, texte libre non vide, restitué tel quel",
                "modalité de sexe du segment comparé, une par ligne, si sexe est une clé de x$table ; character(0) sinon",
                "modalité du rôle segment, une par ligne, si segment est une clé de x$table ; character(0) sinon",
                "rente_viagere (temporaire comprise), autre_cas_de_vie ou deces, une par ligne (aucune nature mixte)",
                "tarif ou provisions, un par ligne",
                "clé de la table de comparaison dans l'argument tables_reference, une par ligne",
                "sexe lu dans la table de comparaison (H, F ou ensemble), déclaré, un par ligne",
                "aucun, ou nom au catalogue des décalages embarqués, un par ligne",
                "aucune, ages, ages_generations ou ages_annees_effet ; chaîne unique",
                "âges d'entrée entiers, strictement croissants, au moins un",
                "taux finis, positifs ou nuls, strictement croissants, au moins un (taux technique du tarif déclaré, non vérifié)",
                "années de naissance entières, strictement croissantes",
                "années d'effet entières, strictement croissantes ; génération lue g = t - x",
                "aucune, ages, ages_generations ou ages_annees_inventaire ; chaîne unique",
                "âges entiers, strictement croissants, au moins un",
                "taux de provisionnement finis, positifs ou nuls, strictement croissants, au moins un",
                "années de naissance entières, strictement croissantes",
                "années d'inventaire entières, strictement croissantes ; génération lue g = t - x",
                "a_echoir, echu ou continu ; chaîne unique",
                paste("durées entières >= 1, strictement croissantes, des rentes temporaires des comparaisons de nature",
                      "rente_viagere du domaine tarif ; numeric(0) explicite : rentes viagères seules"),
                paste("aucune (aucune table de comparaison ferm\u00e9e, valeur explicite), denuit_goderniaux, kannisto_k1 ou",
                      "coale_kisker ; cha\u00eene unique, m\u00e9thode de toutes les tables de comparaison ferm\u00e9es (kannisto_k2",
                      "refus\u00e9, M917) ; tables du moment seules"),
                "cl\u00e9 de la table de comparaison ferm\u00e9e (cit\u00e9e par une ligne de comparaison), une par couple ferm\u00e9",
                "sexe lu dans la table ferm\u00e9e (H, F ou ensemble), un par couple ferm\u00e9",
                "x_r, un entier par couple ferm\u00e9, au plus le dernier \u00e2ge imprim\u00e9 plus un",
                paste("\u00e2ge de fin de table (q = 1 \u00e9crit), un entier par couple ferm\u00e9, sup\u00e9rieur au dernier \u00e2ge",
                      "imprim\u00e9 et \u00e0 x_r, au plus 130 (AGE_ABERRANT)"),
                "texte libre obligatoire, un par couple ferm\u00e9",
                "x*, un entier par couple ferm\u00e9, dans les \u00e2ges imprim\u00e9s",
                "x_max, un entier par couple ferm\u00e9, dans les \u00e2ges imprim\u00e9s",
                "x_T, \u00e2ge terminal, un entier par couple ferm\u00e9, x_r < x_T < \u00e2ge de fin",
                "m_{x_T}, force terminale d\u00e9clar\u00e9e, un nombre fini par couple ferm\u00e9, m > 0 et 1 \u2212 exp(\u2212m) < 1",
                "texte libre obligatoire, un par couple ferm\u00e9",
                "d_l, d\u00e9but de la fen\u00eatre de pente relatif \u00e0 x_r, un entier par couple ferm\u00e9, d_l < d_u",
                "d_u, fin de la fen\u00eatre de pente relative \u00e0 x_r, un entier par couple ferm\u00e9"),
    recette = NA_character_,
    selon = c(rep(NA, 9L), "cellules_tarif", "cellules_tarif", "cellules_tarif", "cellules_tarif", NA,
              "cellules_provisions", "cellules_provisions", "cellules_provisions", "cellules_provisions", NA, NA, NA,
              rep("methode_fermeture_comparaison", 12L)),
    valeurs = I(c(rep(list(character(0)), 9L),
                  rep(list(c("ages", "ages_generations", "ages_annees_effet")), 2L), list("ages_generations"),
                  list("ages_annees_effet"), list(character(0)),
                  rep(list(c("ages", "ages_generations", "ages_annees_inventaire")), 2L), list("ages_generations"),
                  list("ages_annees_inventaire"), list(character(0)), list(character(0)), list(character(0)),
                  rep(list(c("denuit_goderniaux", "kannisto_k1", "coale_kisker")), 5L),
                  rep(list(c("denuit_goderniaux", "kannisto_k1")), 2L), rep(list("coale_kisker"), 5L))),
    stringsAsFactors = FALSE)
)

# Paramètres du plan qui citent une table de référence par sa clé (ADR 0015,
# points 1.2 et 1.3 ; #73) : chemins « etapes/<étape>/<paramètre> », chacun
# un paramètre `character` de PARAMETRES_ETAPES, dans l'ordre des étapes : la
# clé de la table de l'étape `positionnement` (#167 ; F4), les clés des
# tables évaluées en comparaison par l'étape `coherence_regularite` (#144 ;
# ADR 0017, point 13.3 : k >= 0 clés, une par élément) et la clé de l'étape
# `validation` (#4), puis les clés des tables de comparaison de l'étape
# `comparaison` (#524 ; ADR 0023, point 2.4 : une clé par ligne, une clé
# pouvant servir à plusieurs lignes, l'ensemble des clés citées étant celui
# des valeurs distinctes). Les contrôles des tables reçues la prennent en
# argument (défaut), pour être testés par injection (M247).
PARAMETRES_CLE_TABLE <- c("etapes/positionnement/table_reference", "etapes/coherence_regularite/tables_reference",
                          "etapes/validation/table_reference", "etapes/comparaison/table")

# Champs d'un élément de fiche$tables_reference, dans l'ordre (ADR 0015,
# point 3.1 ; element_table_fiche(), module rapport).
CHAMPS_TABLE_FICHE <- c("nom", "statut", "source", "forme_origine", "parametres", "representation", "empreinte")

# Liste aux noms complets (noms_complets() de R/outils.R ; liste vide admise
# sans noms), sans autre attribut que names (ni data.frame, ni dim, ni
# classe ; #23). Les doublons ne sont pas contrôlés : le contrôle de `etapes`
# les admet, pour que le refus nommé etape_en_double les signale ensuite
# (#60).
liste_noms_complets <- function(x) forme_exacte(x, "list", "names") &&
  (!length(x) || noms_complets(names(x)))

# Liste nommée aux noms uniques, non vides, non manquants, sans autre
# attribut que names (#23) : liste_noms_complets() sans doublon.
liste_nommee <- function(x) liste_noms_complets(x) && !anyDuplicated(names(x))

# Graine du plan (#61 ; M243), appelée par valider_plan() après le contrôle
# des étapes préalables : `aleatoire` dit si une étape du plan tire un aléa
# (paramètre, pour tester les trois refus par injection tant qu'aucune étape
# n'est aléatoire). Ordre : graine_invalide (champ présent, NULL compris, et
# forme_graine() faux : même domaine que canoniser_plan()), puis
# graine_inattendue, puis graine_manquante. Rend NULL, invisible.
controler_graine_plan <- function(plan, aleatoire) {
  presente <- "graine" %in% names(plan)
  if (presente && !forme_graine(plan[["graine"]]))
    refuser("construire_table", "graine_invalide",
            formuler("La graine du plan doit être un nombre entier unique, fini, sans attribut, de valeur absolue au plus 2147483647."),
            list(graine = plan[["graine"]]))
  if (!aleatoire && presente)
    refuser("construire_table", "graine_inattendue",
            formuler("Le plan déclare une graine alors qu'aucune de ses étapes ne tire d'aléa."),
            list(graine = plan[["graine"]]))
  if (aleatoire && !presente)
    refuser("construire_table", "graine_manquante", formuler("Une étape du plan tire un aléa : la graine est requise."))
  invisible(NULL)
}

# Grille des inventaires du plan (champ `inventaires` ; ADR 0016, point 7.1 ;
# spécification d'actuary-approfondi de #180, § 2, M328), appelée par
# valider_plan() si le champ est présent, après controler_parametres_donnees()
# dont elle reçoit les valeurs validées du plan reçu : la période et le délai
# (#186 : le début est lu dans `periode`, la fin effective est celle de
# fin_effective(), module donnees, #308). Dans
# cet ordre :
#   - inventaires_invalides : classe Date exacte, stockage double ou integer,
#     sans autre attribut ; puis au moins deux dates, sans valeur manquante,
#     en jours entiers finis, dans le domaine des dates (dates_hors_domaine(),
#     module donnees, sur les valeurs finies), strictement croissantes (sur
#     les valeurs finies) ; tous les défauts constatés
#     sont cités (seul le premier groupe si la classe est en défaut) ;
#   - inventaires_periode : première date différente de la veille du début de
#     la période (t_1 = début - 1) ou dernière date différente de la fin
#     effective (t_M = fin - délai = borne - 1) ; une date d'inventaire désigne
#     l'état en fin de journée (A.0 : présence à l'instant d).
# Module construire_table. Rend NULL, invisible.
controler_inventaires_plan <- function(inventaires, periode, delai_declaration) {
  x <- inventaires
  defauts <- character(0)
  if (!forme_exacte(x, c("double", "integer"), "class") || !identical(class(x), "Date")) {
    defauts <- formuler("classe autre que Date exacte, stockage autre que double ou integer, ou autre attribut")
  } else {
    j <- as.numeric(unclass(x))
    if (length(j) < 2L) defauts <- c(defauts, formuler("moins de deux dates"))
    if (anyNA(j)) defauts <- c(defauts, formuler("valeur manquante"))
    k <- j[!is.na(j)]
    if (!all(is.finite(k) & k == trunc(k))) defauts <- c(defauts, formuler("date non entière ou non finie"))
    if (any(dates_hors_domaine(k[is.finite(k)]))) defauts <- c(defauts, formuler("date hors du domaine [0001-01-01, 9999-12-31]"))
    # Croissance jugée sur les valeurs finies seules (Inf - Inf = NaN).
    kf <- k[is.finite(k)]
    if (length(kf) > 1L && any(diff(kf) <= 0)) defauts <- c(defauts, formuler("dates non strictement croissantes"))
  }
  if (length(defauts))
    refuser("construire_table", "inventaires_invalides",
            formuler(paste("La grille des inventaires (champ « inventaires » du plan) doit être un vecteur de dates",
                           "(classe Date, sans autre attribut) d'au moins deux dates en jours entiers, sans valeur",
                           "manquante, dans le domaine [0001-01-01, 9999-12-31], strictement croissantes ; défaut(s) :",
                           "%s."),
                     paste(defauts, collapse = " ; ")),
            list(inventaires = inventaires))
  j <- as.numeric(unclass(x)); M <- length(j)
  attendu <- c(as.numeric(periode[["debut"]]) - 1, fin_effective(periode, delai_declaration))
  ecart <- c(j[1L] != attendu[1L], j[M] != attendu[2L])
  if (any(ecart)) {
    premier <- citer(format(structure(j[1L], class = "Date")))
    dernier <- citer(format(structure(j[M], class = "Date")))
    veille <- citer(format(structure(attendu[1L], class = "Date")))
    fin_eff <- citer(format(structure(attendu[2L], class = "Date")))
    ecarts <- character(0)
    if (ecart[1L]) ecarts <- c(ecarts, formuler("premier inventaire %s au lieu de %s", premier, veille))
    if (ecart[2L]) ecarts <- c(ecarts, formuler("dernier inventaire %s au lieu de %s", dernier, fin_eff))
    refuser("construire_table", "inventaires_periode",
            formuler(paste("Grille des inventaires non alignée sur la période d'observation : %s ; la première date",
                           "doit être la veille du début (%s) et la dernière la fin effective (%s : fin moins le",
                           "délai de déclaration), une date d'inventaire désignant l'état en fin de journée."),
                     paste(ecarts, collapse = " ; "), veille, fin_eff),
            list(inventaires = inventaires, attendu = structure(attendu, class = "Date"),
                 bornes = c("premier", "dernier")[ecart]))
  }
  invisible(NULL)
}

# Présence du champ `inventaires` selon la recette retenue (ADR 0016,
# point 7.1), appelée par controler_plan_roles() après controler_roles() :
# requis si la recette emploie le rôle date_inventaire parmi ses rôles requis
# (propriété de la recette, ADR 0016, point 4.4 ; recette `stocks_successifs`,
# #180), refus inventaires_manquants s'il est absent (aucun défaut
# implicite) ; interdit sous toute autre recette, refus inventaires_inattendus
# s'il est présent. Module construire_table. Rend NULL, invisible.
controler_inventaires_recette <- function(plan, recette) {
  requis <- "date_inventaire" %in% recette$roles_requis
  present <- "inventaires" %in% names(plan)
  if (requis && !present)
    refuser("construire_table", "inventaires_manquants",
            formuler(paste("La recette « %s » exige la grille des inventaires (champ « inventaires » du plan : dates",
                           "des inventaires, la première la veille du début de la période, la dernière la fin",
                           "effective) ; aucun défaut implicite, la construction est refusée."),
                     citer(recette$recette)),
            list(recette = recette$recette))
  if (!requis && present)
    refuser("construire_table", "inventaires_inattendus",
            formuler(paste("Le plan déclare une grille des inventaires (champ « inventaires ») alors que la recette",
                           "« %s » n'emploie pas de date d'inventaire ; la construction est refusée."),
                     citer(recette$recette)),
            list(recette = recette$recette, inventaires = plan[["inventaires"]]))
  invisible(NULL)
}

# Présence du champ `definition_montant` selon la pondération (ADR 0027,
# point 5.3), appelée par controler_plan_roles() après la sélection de la
# recette : requis si recette$ponderation_montants, refus
# definition_montant_manquante s'il est absent ; interdit sinon, refus
# definition_montant_inattendue s'il est présent. Module construire_table. Rend
# NULL, invisible.
controler_definition_montant_recette <- function(plan, recette) {
  present <- "definition_montant" %in% names(plan)
  if (recette$ponderation_montants && !present)
    refuser("construire_table", "definition_montant_manquante",
            formuler(paste("Le rôle « montant » est déclaré : le plan doit porter le champ definition_montant (nature,",
                           "date_mesure, reassurance) ; aucune valeur par défaut.")),
            list(champ = "definition_montant"))
  if (!recette$ponderation_montants && present)
    refuser("construire_table", "definition_montant_inattendue",
            formuler(paste("Le plan porte le champ definition_montant alors que le rôle « montant » n'est pas déclaré : la",
                           "construction ne serait pas pondérée.")),
            list(definition_montant = plan[["definition_montant"]]))
  invisible(NULL)
}

# Paramètres conditionnels à la recette (colonne `recette` de
# PARAMETRES_ETAPES ; ADR 0016, points 7.2 et 7.3 ; M331), appelée par
# controler_plan_roles() après la sélection de la recette (valider_plan(),
# qui ne connaît pas les rôles, n'exige que les paramètres sans recette et
# contrôle la forme d'un paramètre conditionnel présent). Pour chaque étape
# du plan, dans l'ordre du plan : paramètre attribué à la recette retenue et
# absent, refus parametre_manquant (aucun défaut implicite) ; paramètre
# attribué à une autre recette et présent, refus parametre_inattendu (un
# paramètre sans effet n'est pas admis). Module construire_table.
# `catalogue` : PARAMETRES_ETAPES par défaut, injectable par les tests
# (précédent M247, comme controler_parametres_condition() ; audit m3 de
# #224 : rend atteignables les messages à plusieurs recettes d'emploi, que
# le catalogue réel ne produit pas). Rend NULL, invisible.
controler_parametres_recette <- function(plan, recette, catalogue = PARAMETRES_ETAPES) {
  etapes <- plan[["etapes"]]
  for (nom in names(etapes)) {
    cat_e <- catalogue[[nom]]
    conditionnel <- !is.na(cat_e$recette)
    presents <- names(etapes[[nom]])
    sous <- conditionnel & cat_e$recette %in% recette$recette
    absents <- setdiff(cat_e$parametre[sous], presents)
    if (length(absents))
      refuser("construire_table", "parametre_manquant",
              formuler("Étape « %s » : paramètre(s) requis absent(s) %s sous la recette « %s » (aucun défaut implicite).",
                       citer(nom), liste_guillemets(absents), citer(recette$recette)),
              list(etape = nom, parametre = absents, recette = recette$recette))
    autres <- conditionnel & !sous
    inattendus <- intersect(cat_e$parametre[autres], presents)
    if (length(inattendus)) {
      # Recettes d'emploi, alternatives : « a » ou « b » (décision du
      # mainteneur du 11/11/2026).
      emploi <- unique(cat_e$recette[autres & cat_e$parametre %in% inattendus])
      recettes_emploi <- if (length(emploi) > 1L)
        formuler("%s ou %s", liste_guillemets(emploi[-length(emploi)]), liste_guillemets(emploi[length(emploi)]))
      else liste_guillemets(emploi)
      refuser("construire_table", "parametre_inattendu",
              formuler(paste("Étape « %s » : paramètre(s) %s sans objet pour la recette « %s » (employé(s) par la",
                             "recette %s) ; un paramètre sans effet n'est pas admis dans le plan."),
                       citer(nom), liste_guillemets(inattendus), citer(recette$recette), recettes_emploi),
              list(etape = nom, parametre = inattendus, recette = recette$recette))
    }
  }
  invisible(NULL)
}

# Paramètres conditionnels à la valeur d'un paramètre gouvernant de la même
# étape (colonnes `selon` et `valeurs` de PARAMETRES_ETAPES ; ADR 0017,
# points 3.2 et 3.3), appelée par valider_plan() pour chaque étape du plan,
# après le contrôle de forme et de domaine des gouvernants de l'étape et
# avant le contrôle des valeurs par le module. `catalogue_etape` : élément
# de PARAMETRES_ETAPES de l'étape (argument, pour être testée par injection,
# M247). Gouvernants dans l'ordre du catalogue ; pour chacun : paramètre
# requis sous la valeur du gouvernant et absent, refus parametre_manquant
# (aucun défaut implicite) ; paramètre qui dépend du gouvernant, requis
# sous d'autres valeurs et présent, refus parametre_inattendu (un paramètre
# sans effet n'est pas admis). Module construire_table. Un gouvernant
# absent ou qui n'est pas une chaîne unique est une erreur de programmation
# (gouvernant sans condition, donc exigé, et contrôlé avant). Rend NULL,
# invisible.
controler_parametres_condition <- function(nom_etape, parametres_etape, catalogue_etape) {
  presents <- names(parametres_etape)
  conditionnel <- !is.na(catalogue_etape$selon)
  gouvernants <- catalogue_etape$parametre[catalogue_etape$parametre %in% catalogue_etape$selon[conditionnel]]
  for (g in gouvernants) {
    valeur <- parametres_etape[[g]]
    if (!chaine_unique(valeur))
      stop(sprintf("controler_parametres_condition() : gouvernant « %s » de l'étape « %s » non contrôlé (erreur de programmation).",
                   g, nom_etape), call. = FALSE)
    depend <- conditionnel & catalogue_etape$selon %in% g
    sous <- depend & vapply(catalogue_etape$valeurs, function(v) valeur %in% v, NA)
    absents <- setdiff(catalogue_etape$parametre[sous], presents)
    if (length(absents))
      refuser("construire_table", "parametre_manquant",
              formuler("Étape « %s » : paramètre(s) requis absent(s) %s sous %s = « %s » (aucun défaut implicite).",
                       citer(nom_etape), liste_guillemets(absents), citer(g), citer(valeur)),
              list(etape = nom_etape, parametre = absents, gouvernant = g, valeur = valeur))
    autres <- depend & !sous
    inattendus <- intersect(catalogue_etape$parametre[autres], presents)
    if (length(inattendus)) {
      # Valeurs d'emploi du gouvernant, alternatives : « a » ou « b »
      # (décision du mainteneur du 11/11/2026).
      emploi <- unique(unlist(catalogue_etape$valeurs[autres & catalogue_etape$parametre %in% inattendus]))
      valeurs_emploi <- if (length(emploi) > 1L)
        formuler("%s ou %s", liste_guillemets(emploi[-length(emploi)]), liste_guillemets(emploi[length(emploi)]))
      else liste_guillemets(emploi)
      refuser("construire_table", "parametre_inattendu",
              formuler(paste("Étape « %s » : paramètre(s) %s sans objet sous %s = « %s » (employé(s) sous %s = %s) ;",
                             "un paramètre sans effet n'est pas admis dans le plan."),
                       citer(nom_etape), liste_guillemets(inattendus), citer(g), citer(valeur), citer(g),
                       valeurs_emploi),
              list(etape = nom_etape, parametre = inattendus, gouvernant = g, valeur = valeur))
    }
  }
  invisible(NULL)
}

# Domaine de l'étape `comparaison` (#524 ; ADR 0023, point 1.4 ; réserve R-d
# d'actuary-approfondi) : les tables de comparaison sont des tables de
# mortalité ; l'étape est admise si et seulement si l'état d'arrivée de la
# transition du plan, lu dans le catalogue `transitions` (TRANSITIONS par
# défaut, injecté par les tests, M247 ; colonne arrivee), est `deces`, sans
# nom de transition écrit dans le contrôle. Appelée par valider_plan() au rang
# de l'étape, après le contrôle de la transition par l'étape `donnees`
# (transition prise en charge, une ligne du catalogue). Refus
# comparaison_transition_hors_deces (module construire_table). Rend NULL,
# invisible.
controler_domaine_comparaison <- function(transition, transitions = TRANSITIONS) {
  l <- transitions[transitions$depart == transition[["depart"]] & transitions$arrivee == transition[["arrivee"]], ,
                   drop = FALSE]
  if (!identical(l$arrivee, "deces"))
    refuser("construire_table", "comparaison_transition_hors_deces",
            formuler(paste("Comparaison sous la transition \u00ab %s \u00bb -> \u00ab %s \u00bb, dont l'\u00e9tat",
                           "d'arriv\u00e9e n'est pas le d\u00e9c\u00e8s : refus\u00e9e. Les tables de comparaison",
                           "sont des tables de mortalit\u00e9 ; l'\u00e9tape comparaison n'est admise que sous une",
                           "transition d'\u00e9tat d'arriv\u00e9e deces (E2.17)."),
                     citer(transition[["depart"]]), citer(transition[["arrivee"]])),
            list(etape = "comparaison", transition = transition))
  invisible(NULL)
}

# Domaine de l'étape `marge` (#530 ; ADR 0024, point 1.4 ; M920) : critère de
# l'étape comparaison (état d'arrivée de la transition du plan `deces`, lu
# dans le catalogue `transitions`, TRANSITIONS par défaut, injecté par les
# tests, M247 ; colonne arrivee), sans nom de transition écrit dans le
# contrôle. Appelée par valider_plan() au rang de l'étape, après le contrôle
# de la transition par l'étape `donnees`. Refus marge_transition_hors_deces
# (module construire_table). Rend NULL, invisible.
controler_domaine_marge <- function(transition, transitions = TRANSITIONS) {
  l <- transitions[transitions$depart == transition[["depart"]] & transitions$arrivee == transition[["arrivee"]], ,
                   drop = FALSE]
  if (!identical(l$arrivee, "deces"))
    refuser("construire_table", "marge_transition_hors_deces",
            formuler(paste("Marge sous la transition \u00ab %s \u00bb -> \u00ab %s \u00bb, dont l'\u00e9tat",
                           "d'arriv\u00e9e n'est pas le d\u00e9c\u00e8s : refus\u00e9e. La marge (E2.16)",
                           "n'est sp\u00e9cifi\u00e9e que pour la mortalit\u00e9 (ADR 0024, point 1.4) ; l'\u00e9tape marge",
                           "n'est admise que sous une transition d'\u00e9tat d'arriv\u00e9e deces (sa marge sous une autre",
                           "transition n'est pas sp\u00e9cifi\u00e9e)."),
                     citer(transition[["depart"]]), citer(transition[["arrivee"]])),
            list(etape = "marge", transition = transition))
  invisible(NULL)
}

# Clés de x$table déduites du plan (ADR 0024, point 2.4 ; réserve R4
# d'actuary-approfondi pour la comparaison) : c("transition", segmentation),
# sans sexe sous l'étape table_unique (`noms` : noms des étapes du plan).
# Une seule définition, lue par valider_plan() pour les désignateurs des
# étapes comparaison et marge.
cles_table_plan <- function(segmentation, noms)
  c("transition", setdiff(segmentation, if ("table_unique" %in% noms) "sexe"))

# Textes du plan (#634 ; spécification d'actuary-approfondi,
# docs/recherche/2026-12-25-b74-specification-actuary.md, § 6.1), dernier appel
# de valider_plan() : les refus propres à chaque champ gardent leur motif et
# leur priorité. Parcourt `x` dans son ordre (les noms, puis les valeurs),
# listes comprises, et soumet chaque vecteur character et chaque vecteur de
# noms à etat_chaines() (outils) : un champ ajouté au plan est couvert
# d'office. Premier écart : refus texte_plan_non_convertible ; la chaîne fautive
# n'est jamais citée. Le message cite au plus NB_LIGNES_CITEES rangs,
# details$elements les porte tous. `champ` : chemin de `x` depuis la racine du plan, "" pour
# le plan ; « @noms » désigne les noms de l'objet (chemins du module rapport).
# Éléments lus par position. Module construire_table. Rend NULL, invisible.
controler_textes_plan <- function(x, champ = "") {
  controler <- function(chaines, chemin) {
    etat <- etat_chaines(chaines)
    if (!is.na(etat$motif))
      refuser("construire_table", "texte_plan_non_convertible",
              formuler(paste("Champ « %s » du plan : une chaîne ne se convertit pas en UTF-8 valide sans deviner son",
                             "encodage (élément(s) %s) : elle n'est pas retenue. Vérifier l'encodage déclaré de la chaîne",
                             "(fonction Encoding() de R), ou celui du fichier dont elle vient."),
                       citer(chemin),
                       paste0(paste(formuler("%d", utils::head(etat$lignes, NB_LIGNES_CITEES)), collapse = ", "),
                              if (length(etat$lignes) > NB_LIGNES_CITEES) " et suivants" else "")),
              list(champ = chemin, elements = etat$lignes, motif_ecriture = etat$motif))
  }
  noms <- attr(x, "names", exact = TRUE)
  if (!is.null(noms)) controler(noms, joindre_chemin(champ, "@noms"))
  if (is.character(x)) {
    controler(x, champ)
  } else if (is.list(x)) {
    segments <- segments_texte(noms, longueur_lue(x))
    for (i in seq_along(segments)) controler_textes_plan(.subset2(x, i), joindre_chemin(champ, segments[i]))
  }
  invisible(NULL)
}

# Valide le plan entier, sans rien exécuter (ADR 0007, point 5.4). Rend le
# plan, inchangé et invisible ; refuse (module construire_table pour les
# codes structurels ; module donnees, exposition ou brut pour les valeurs).
# Un paramètre conditionnel à la recette (colonne `recette` de
# PARAMETRES_ETAPES) n'est pas exigé ici (la recette n'est pas connue) : sa
# présence est contrôlée par controler_parametres_recette() ; sa forme l'est
# ici s'il est présent. Un paramètre conditionnel à la valeur d'un
# paramètre gouvernant (colonnes `selon` et `valeurs` ; ADR 0017, point 3.2)
# n'est pas exigé par la boucle des noms : sa présence est contrôlée dans la
# phase des valeurs, pour chaque étape du plan et dans l'ordre, après le
# contrôle de forme et de domaine des gouvernants de l'étape (fonction du
# module : controler_gouvernants_lissage() pour l'étape `lissage`,
# controler_relation_table() pour l'étape `validation`, #224) et avant le
# contrôle des valeurs par le module (controler_parametres_condition()).
# Une seule étape productrice d'une table construite par plan (colonne
# table_construite d'ETAPES ; ADR 0017, point 2.2 ; D9) : refus
# tables_construites_multiples, juste après l'ordre des étapes.
# En dernier, les textes du plan (controler_textes_plan() ; #634).
valider_plan <- function(plan) {
  refus_plan <- function(motif, message, details = list())
    refuser("construire_table", motif, message, details)
  if (!liste_nommee(plan) || !length(plan))
    refus_plan("plan_mal_forme",
               formuler(paste("Le plan doit être une liste nommée non vide, aux noms uniques, sans autre attribut",
                              "que ses noms (ADR 0007, point 5.1).")))
  inconnus <- setdiff(names(plan), CHAMPS_PLAN)
  if (length(inconnus))
    refus_plan("champ_inconnu",
               formuler("Champ(s) inconnu(s) du plan : %s (champs admis : %s).",
                        liste_guillemets(inconnus), liste_guillemets(CHAMPS_PLAN)),
               list(champ = inconnus))
  manquants <- setdiff(CHAMPS_PLAN_REQUIS, names(plan))
  if (length(manquants))
    refus_plan("champ_manquant",
               formuler("Champ(s) requis absent(s) du plan : %s (aucun défaut implicite).",
                        liste_guillemets(manquants)),
               list(champ = manquants))
  # Bloc validite_usage (#523 ; ADR 0023, point 3.3) : champ de premier
  # niveau, indépendant des étapes, contrôlé avant elles.
  controler_validite_usage(plan[["validite_usage"]])
  # Définition du montant (ADR 0027, point 5.3), si le champ est présent (sa
  # présence selon le rôle est contrôlée par controler_plan_roles()).
  if ("definition_montant" %in% names(plan)) controler_definition_montant(plan[["definition_montant"]])
  etapes <- plan[["etapes"]]
  if (!liste_noms_complets(etapes))
    refus_plan("etapes_mal_formees",
               formuler(paste("Le champ « etapes » doit être une liste nommée (nom d'étape -> liste de ses paramètres),",
                              "sans autre attribut que ses noms.")))
  if (!length(etapes))
    refus_plan("aucune_etape", formuler("Le plan ne déclare aucune étape."))
  noms <- names(etapes)
  doubles <- unique(noms[duplicated(noms)])
  if (length(doubles))
    refus_plan("etape_en_double",
               formuler("Étape(s) déclarée(s) plusieurs fois : %s.", liste_guillemets(doubles)),
               list(etape = doubles))
  inconnues <- setdiff(noms, ETAPES$etape)
  if (length(inconnues))
    refus_plan("etape_inconnue",
               formuler("Étape(s) inconnue(s) : %s (étapes disponibles : %s).",
                        liste_guillemets(inconnues), liste_guillemets(ETAPES$etape)),
               list(etape = inconnues))
  rang <- match(noms, ETAPES$etape)
  if (is.unsorted(rang, strictly = TRUE))
    refus_plan("etapes_hors_ordre",
               formuler("Étapes hors de l'ordre des modules : %s reçu, ordre attendu %s.",
                        liste_guillemets(noms), liste_guillemets(ETAPES$etape[sort(rang)])),
               list(etape = noms))
  productrices <- noms[!is.na(ETAPES$table_construite[rang])]
  if (length(productrices) > 1L)
    refus_plan("tables_construites_multiples",
               formuler(paste("Le plan déclare plusieurs étapes qui produisent une table construite (%s) : une seule",
                              "est admise par construction (décision D9 du 11/11/2026)."),
                        liste_guillemets(productrices)),
               list(etape = productrices))
  # Chaque préalable de chaque étape est contrôlé ; seuls les préalables
  # absents sont cités. `etape` et `prealable` sont les vecteurs aplatis ;
  # `prealables_par_etape` dit quel préalable manque à quelle étape (#27).
  absents <- lapply(ETAPES$prealable[rang], function(p) setdiff(p, noms))
  names(absents) <- noms
  sans_prealable <- lengths(absents) > 0L
  if (any(sans_prealable)) {
    manquants <- unique(unlist(absents))
    refus_plan("etape_prealable_manquante",
               formuler("Étape(s) %s sans %s %s.", liste_guillemets(noms[sans_prealable]),
                        if (length(manquants) == 1L) formuler("son étape préalable") else formuler("ses étapes préalables"),
                        liste_guillemets(manquants)),
               list(etape = noms[sans_prealable], prealable = manquants,
                    prealables_par_etape = absents[sans_prealable]))
  }
  # `fermeture` prolonge la table construite (ADR 0020, point 6.1) : une
  # étape productrice est exigée au plan (propriété table_construite
  # d'ETAPES, aucun nom de producteur testé) ; l'ordre des étapes la place
  # avant `fermeture`.
  if ("fermeture" %in% noms && !length(productrices))
    refus_plan("fermeture_sans_table_construite",
               formuler(paste("L'étape fermeture prolonge la table construite de la construction : une étape qui la",
                              "produit (lissage ou positionnement) doit figurer au plan, avant elle.")),
               list(etape = "fermeture"))
  # `table_unique` combine les tables finales par sexe, ou restitue la
  # structure par sexe de la table estimée sur la population regroupée (ADR
  # 0022, point 1.1 ; #491) : même exigence sous toute voie, par la même
  # propriété ; la fermeture n'est pas requise.
  if ("table_unique" %in% noms && !length(productrices))
    refus_plan("table_unique_sans_table_construite",
               formuler(paste("L'\u00e9tape table_unique porte sur la table de la construction (combinaison des tables",
                              "finales par sexe, ou estimation sur la population regroup\u00e9e) : une \u00e9tape qui produit",
                              "la table construite (lissage ou positionnement) doit figurer au plan, avant elle.")),
               list(etape = "table_unique"))
  # `comparaison` compare la table finale de la construction (ADR 0023,
  # point 1.1) : même exigence, par la même propriété.
  if ("comparaison" %in% noms && !length(productrices))
    refus_plan("comparaison_sans_table_finale",
               formuler(paste("L'\u00e9tape comparaison compare la table finale de la construction (x$table) \u00e0 des",
                              "tables de comparaison : une \u00e9tape qui produit la table construite (lissage ou",
                              "positionnement) doit figurer au plan, avant elle.")),
               list(etape = "comparaison"))
  # `incertitude` rejoue la construction de la table finale (ADR 0028, point
  # 1.1) : même exigence, par la même propriété.
  if ("incertitude" %in% noms && !length(productrices))
    refus_plan("incertitude_sans_table_finale",
               formuler(paste("L'étape incertitude rejoue la construction de la table finale : une étape qui produit la",
                              "table construite (lissage ou positionnement) doit figurer au plan, avant elle.")),
               list(etape = "incertitude"))
  # `marge` transforme la table finale de la construction (ADR 0024, point
  # 1.1) : même exigence, par la même propriété.
  if ("marge" %in% noms && !length(productrices))
    refus_plan("marge_sans_table_finale",
               formuler(paste(
                 "L'\u00e9tape marge transforme la table finale de la construction (x$table) par un facteur d\u00e9clar\u00e9 ou",
                 "calcul\u00e9 : une \u00e9tape qui produit la table construite (lissage ou positionnement) doit figurer au",
                 "plan, avant elle.")),
               list(etape = "marge"))
  controler_graine_plan(plan, any(ETAPES$aleatoire[rang]))
  for (nom in noms) {
    pe <- etapes[[nom]]
    attendus <- PARAMETRES_ETAPES[[nom]]$parametre
    if (!liste_nommee(pe))
      refus_plan("parametres_mal_formes",
                 formuler("Étape « %s » : ses paramètres doivent être une liste nommée, sans autre attribut que ses noms.",
                          citer(nom)),
                 list(etape = nom))
    inconnus <- setdiff(names(pe), attendus)
    if (length(inconnus))
      refus_plan("parametre_inconnu",
                 formuler("Étape « %s » : paramètre(s) inconnu(s) %s (paramètres admis : %s).",
                          citer(nom), liste_guillemets(inconnus), liste_guillemets(attendus)),
                 list(etape = nom, parametre = inconnus))
    sans_condition <- is.na(PARAMETRES_ETAPES[[nom]]$recette) & is.na(PARAMETRES_ETAPES[[nom]]$selon)
    manquants <- setdiff(attendus[sans_condition], names(pe))
    if (length(manquants))
      refus_plan("parametre_manquant",
                 formuler("Étape « %s » : paramètre(s) requis absent(s) %s (aucun défaut implicite).",
                          citer(nom), liste_guillemets(manquants)),
                 list(etape = nom, parametre = manquants))
  }
  # Valeurs : contrôlées par les modules (codes identiques par construction,
  # ADR 0007, annotation du 17/10/2026, point d), pour chaque étape du plan
  # dans l'ordre (celui d'ETAPES, contrôlé ci-dessus) : (1) forme et domaine
  # des gouvernants de l'étape, contrôle croisé compris (fonction du module ;
  # étapes `lissage` et `validation` dans cette version ; les gouvernants,
  # sans condition, sont présents) ; (2) présence des paramètres
  # conditionnels à la valeur d'un gouvernant (ADR 0017, point 3.2) ; (3)
  # valeurs, par la fonction de contrôle du module.
  for (nom in noms) {
    if (identical(nom, "lissage"))
      controler_gouvernants_lissage(etapes[["lissage"]][["methode"]], etapes[["lissage"]][["critere_lissage"]])
    if (identical(nom, "validation")) controler_relation_table(etapes[["validation"]][["relation_table"]])
    if (identical(nom, "fermeture")) {
      # Domaine de l'étape (#461 ; ADR 0020, annotation du 05/12/2026, avis
      # F461 ; E2.27, (3)) : les méthodes sont des lois de mortalité aux grands
      # âges (q_ω = 1) ; admise si et seulement si l'état de départ de la
      # transition est porté par la tête, lu dans TRANSITIONS$etat_de (aucun
      # nom de transition testé ; un porteur futur est refusé, non deviné).
      # Sûr à ce point : `donnees`, préalable de `fermeture` et antérieure dans
      # ETAPES, a refusé toute transition hors catalogue
      # (controler_transition_periode()) ; ligne_transition() rend une ligne.
      # Avant les paramètres de l'étape : en corriger un ne rendrait pas le
      # plan admissible.
      porteur <- ligne_transition(plan[["transition"]])$etat_de
      if (!identical(porteur, "tete"))
        refus_plan("fermeture_transition_contrat",
                   formuler(paste("Fermeture sous la transition \u00ab %s \u00bb -> \u00ab %s \u00bb, dont",
                                  "l'\u00e9tat de d\u00e9part est port\u00e9 par \u00ab %s \u00bb : refus\u00e9e.",
                                  "Les m\u00e9thodes de fermeture sont des lois de mortalit\u00e9 aux grands",
                                  "\u00e2ges, et q_\u03c9 = 1 ferait sortir \u00e0 \u03c9, par cette transition,",
                                  "toutes les unit\u00e9s encore dans l'\u00e9tat \u00ab %s \u00bb ; l'\u00e9tape",
                                  "fermeture n'est admise que sous une transition dont l'\u00e9tat de d\u00e9part",
                                  "est port\u00e9 par la t\u00eate (E2.27, (3))."),
                            citer(plan[["transition"]][["depart"]]), citer(plan[["transition"]][["arrivee"]]),
                            citer(porteur), citer(plan[["transition"]][["depart"]])),
                   list(etape = "fermeture", transition = plan[["transition"]], etat_de = porteur))
      controler_methode_fermeture(etapes[["fermeture"]][["methode"]])
      controler_variante_methode_fermeture(etapes[["fermeture"]][["variante_methode"]])
    }
    if (identical(nom, "table_unique")) {
      # Domaine de l'étape (#450 ; ADR 0022, point 1.3, M809, J ; E2.10) :
      # l'objet est défini pour la mortalité en v1 ; admise si et seulement si
      # l'état de départ de la transition est porté par la tête, lu dans
      # TRANSITIONS$etat_de (forme positive, aucun nom de transition testé ;
      # même place et même sûreté que pour `fermeture`). Puis voie, gouvernant,
      # et voie contre segmentation, avant la présence des paramètres.
      porteur <- ligne_transition(plan[["transition"]])$etat_de
      if (!identical(porteur, "tete"))
        refus_plan("table_unique_transition_contrat",
                   formuler(paste("Table unique sous la transition \u00ab %s \u00bb -> \u00ab %s \u00bb, dont l'\u00e9tat de d\u00e9part",
                                  "est port\u00e9 par \u00ab %s \u00bb : refus\u00e9e. La table unique est d\u00e9finie pour la",
                                  "mortalit\u00e9 dans cette version (E2.10, E2.11) ; son extension \u00e0 une autre transition n'est pas",
                                  "sp\u00e9cifi\u00e9e ; l'\u00e9tape table_unique n'est admise que sous une transition dont",
                                  "l'\u00e9tat de d\u00e9part est port\u00e9 par la t\u00eate."),
                            citer(plan[["transition"]][["depart"]]), citer(plan[["transition"]][["arrivee"]]),
                            citer(porteur)),
                   list(etape = "table_unique", transition = plan[["transition"]], etat_de = porteur))
      controler_voie_table_unique(etapes[["table_unique"]][["voie"]], plan[["segmentation"]])
      # Gouvernant de l'effet de structure (#485 ; ADR 0024, point 7.2 ;
      # M923, E (a)) : présent (sans condition, exigé par la boucle des
      # noms), contrôlé avec la voie avant les paramètres qui en dépendent.
      controler_effet_structure(etapes[["table_unique"]][["effet_structure"]], etapes[["table_unique"]][["voie"]])
    }
    # Domaine de l'étape marge (#530 ; ADR 0024, point 1.4 ; M920) : même
    # critère, même place et même sûreté que pour `comparaison` ; puis le
    # gouvernant echelle et, sous la marge par quantile, l'étape incertitude, dont
    # elle lit les réplications (#531 ; annotation du 28/12/2026, (b) et (g)).
    if (identical(nom, "marge")) {
      controler_domaine_marge(plan[["transition"]])
      controler_echelle_marge(etapes[["marge"]][["echelle"]])
      if (marge_par_quantile(etapes[["marge"]][["echelle"]]) && !("incertitude" %in% noms))
        refus_plan("marge_quantile_sans_incertitude",
                   formuler(paste("La marge par quantile (echelle intensite_quantile) lit les r\u00e9plications du bootstrap :",
                                  "l'\u00e9tape incertitude doit figurer au plan, avant elle.")),
                   list(etape = "marge", parametre = "echelle"))
    }
    if (identical(nom, "comparaison")) {
      # Domaine de l'étape (#524 ; ADR 0023, point 1.4 ; réserve R-d
      # d'actuary) : état d'arrivée `deces`, lu dans TRANSITIONS, même place et
      # même sûreté que pour `fermeture` ; puis les deux gouvernants des
      # cellules, avant la présence des paramètres qui en dépendent.
      controler_domaine_comparaison(plan[["transition"]])
      controler_gouvernants_comparaison(etapes[["comparaison"]][["cellules_tarif"]],
                                        etapes[["comparaison"]][["cellules_provisions"]])
      # Gouvernant de la fermeture des tables de comparaison (#529 ; ADR 0024,
      # point 8.1 ; M923, E (a)) : présent (sans condition, exigé par la
      # boucle des noms), contrôlé avant les paramètres qui en dépendent.
      controler_methode_fermeture_comparaison(etapes[["comparaison"]][["methode_fermeture_comparaison"]])
    }
    controler_parametres_condition(nom, etapes[[nom]], PARAMETRES_ETAPES[[nom]])
    switch(nom,
      donnees = {
        controler_parametres_donnees(plan[["transition"]], plan[["periode"]], plan[["delai_declaration"]],
                                     plan[["segmentation"]], etapes[["donnees"]][["exclusions"]])
        # Grille des inventaires, si le champ est présent (sa présence selon
        # la recette est contrôlée par controler_plan_roles(), qui connaît les
        # rôles).
        if ("inventaires" %in% names(plan)) controler_inventaires_plan(plan[["inventaires"]], plan[["periode"]], plan[["delai_declaration"]])
      },
      exposition = {
        pe <- etapes[["exposition"]]
        # Paramètres conditionnels à la recette : passés, par leur nom, quand
        # le plan les porte (un paramètre présent à NULL est passé et refusé
        # par controler_parametres_exposition(), qui lit son absence par
        # missing()) ; un paramètre conditionnel de plus n'ajoute aucune
        # branche. quote = TRUE : une valeur du plan qui est un objet de
        # langage n'est pas évaluée, elle est refusée comme toute valeur de
        # mauvais type.
        ce <- PARAMETRES_ETAPES[["exposition"]]
        do.call(controler_parametres_exposition,
                c(list(pe[["convention"]], pe[["par_annee"]]),
                  pe[intersect(ce$parametre[!is.na(ce$recette)], names(pe))]),
                quote = TRUE)
      },
      # `brut` a pour préalables `donnees` et `exposition` (contrôlés avant
      # elle) : par_annee est déjà validé.
      brut = controler_parametres_brut(etapes[["brut"]][["estimateurs"]], etapes[["brut"]][["niveau"]],
                                       etapes[["exposition"]][["par_annee"]]),
      # `lissage` (#223) : paramètres présents passés par leur nom (absent =
      # missing() dans controler_parametres_lissage()), quote = TRUE comme
      # pour `exposition` ; contexte : paramètres de l'étape brut et
      # par_annee, préalables contrôlés avant elle.
      lissage = {
        pl <- etapes[["lissage"]]
        do.call(controler_parametres_lissage,
                c(pl[intersect(PARAMETRES_ETAPES[["lissage"]]$parametre, names(pl))],
                  list(brut = etapes[["brut"]], par_annee = etapes[["exposition"]][["par_annee"]])),
                quote = TRUE)
      },
      positionnement = {
        pp <- etapes[["positionnement"]]
        controler_parametres_positionnement(pp[["methode"]], pp[["table_reference"]], pp[["plage_ages"]],
                                            pp[["niveau"]])
      },
      # `fermeture` (#430 ; ADR 0020, point 7.6) : paramètres présents passés
      # par leur nom (absent = missing() dans controler_parametres_fermeture()),
      # quote = TRUE comme pour `lissage` ; contexte : segmentation et plage
      # d'âges de l'étape productrice (exigée au plan, contrôlée avant elle).
      fermeture = {
        pf <- etapes[["fermeture"]]
        do.call(controler_parametres_fermeture,
                c(pf[intersect(PARAMETRES_ETAPES[["fermeture"]]$parametre, names(pf))],
                  list(segmentation = plan[["segmentation"]],
                       plage_table_construite = etapes[[productrices]][["plage_ages"]])),
                quote = TRUE)
      },
      # `table_unique` (#450 ; ADR 0022, point 2.5) : paramètres présents passés
      # par leur nom (absent = missing() dans
      # controler_parametres_table_unique()), quote = TRUE comme pour
      # `fermeture` ; contexte : segmentation, plage d'âges de l'étape
      # productrice et paramètres de l'étape fermeture (NULL si absente),
      # contrôlés avant elle.
      table_unique = {
        pt <- etapes[["table_unique"]]
        do.call(controler_parametres_table_unique,
                c(pt[intersect(PARAMETRES_ETAPES[["table_unique"]]$parametre, names(pt))],
                  list(segmentation = plan[["segmentation"]],
                       plage_table_construite = etapes[[productrices]][["plage_ages"]],
                       fermeture = etapes[["fermeture"]])),
                quote = TRUE)
      },
      # `incertitude` (#643 ; ADR 0028, points 1.2 et 7) : valeurs, admission des
      # méthodes du plan, puis exposition sans année (le positionnement par SMR
      # admet par_annee et rend une table : le refus est propre à l'étape ;
      # préalable `exposition` contrôlé avant elle).
      incertitude = {
        controler_parametres_incertitude(etapes[["incertitude"]][["replications"]], etapes[["incertitude"]][["niveau"]])
        controler_admission_incertitude(etapes)
        if (etapes[["exposition"]][["par_annee"]])
          refus_plan("incertitude_par_annee",
                     formuler(paste("L'\u00e9tape incertitude n'est pas mise en \u0153uvre sous une exposition d\u00e9coup\u00e9e par ann\u00e9e.",
                                    "Avec une table de r\u00e9f\u00e9rence sans axe d'ann\u00e9e, le positionnement par SMR rend la m\u00eame",
                                    "table sous par_annee = FALSE.")),
                     list(etape = "incertitude", parametre = "par_annee"))
      },
      # `marge` (#530 ; ADR 0024, point 2.4) : valeurs, puis désignateurs face
      # aux clés de x$table déduites du plan (cles_table_plan()).
      marge = {
        pm <- etapes[["marge"]]
        controler_parametres_marge(pm[["echelle"]], pm[["cle_sexe"]], pm[["cle_segment"]], pm[["facteur"]],
                                   pm[["provenance_facteur"]], pm[["taux_techniques"]], pm[["convention_paiement"]],
                                   cles_table_plan(plan[["segmentation"]], noms), pm[["quantile_niveau"]],
                                   pm[["quantile_risque"]], pm[["quantile_age"]], pm[["quantile_duree"]],
                                   pm[["quantile_taux"]])
        if (marge_par_quantile(pm[["echelle"]]))
          controler_replications_marge(pm[["quantile_niveau"]], etapes[["incertitude"]][["replications"]])
      },
      homogeneite = {
        ph <- etapes[["homogeneite"]]
        controler_parametres_homogeneite(ph[["plage_ages"]], ph[["tranches_age"]], ph[["replications"]],
                                         plan[["segmentation"]])
      },
      # `coherence_regularite` (#144 ; spécification de forme, § 1) : plage
      # d'âges de l'étape productrice du plan (colonne table_construite
      # d'ETAPES ; aucun nom de producteur passé), contrôlée avant elle, ou
      # NULL sans étape productrice (refus coherence_sans_table_construite).
      coherence_regularite = {
        pc <- etapes[["coherence_regularite"]]
        controler_parametres_coherence_regularite(pc[["tables_reference"]], pc[["plage_ages"]], pc[["ordres"]],
                                                  pc[["ordre_variable"]], pc[["ordre_superieur"]],
                                                  pc[["ordre_inferieur"]], plan[["segmentation"]],
                                                  if (length(productrices)) etapes[[productrices]][["plage_ages"]])
      },
      # `validation` (#224) : table_reference, conditionnel à relation_table,
      # passé par son nom s'il est au plan (absent = missing() dans
      # controler_parametres_validation()), quote = TRUE comme pour
      # `exposition` ; contexte : paramètres des étapes positionnement et
      # lissage (NULL si absentes).
      validation = {
        pv <- etapes[["validation"]]
        do.call(controler_parametres_validation,
                c(pv[intersect("table_reference", names(pv))],
                  list(relation_table = pv[["relation_table"]], plage_ages = pv[["plage_ages"]],
                       tranches_age = pv[["tranches_age"]], niveau = pv[["niveau"]],
                       replications = pv[["replications"]], positionnement = etapes[["positionnement"]],
                       lissage = etapes[["lissage"]])),
                quote = TRUE)
      },
      importance_exclusions = controler_parametres_importance_exclusions(etapes[["importance_exclusions"]][["niveau"]]),
      # `comparaison` (#524 ; ADR 0023, point 2.5) : paramètres présents passés
      # par leur nom (absent = missing() dans controler_parametres_comparaison()),
      # quote = TRUE comme pour `fermeture` ; puis les désignateurs face aux
      # clés de x$table déduites du plan (réserve R4 d'actuary-approfondi) :
      # c("transition", segmentation), sans sexe sous l'étape table_unique.
      comparaison = {
        pk <- etapes[["comparaison"]]
        do.call(controler_parametres_comparaison,
                pk[intersect(PARAMETRES_ETAPES[["comparaison"]]$parametre, names(pk))], quote = TRUE)
        controler_designateurs_comparaison(pk[["comparaison"]], pk[["cle_sexe"]], pk[["cle_segment"]],
                                           cles_table_plan(plan[["segmentation"]], noms))
      },
      stop(sprintf("valider_plan() : étape « %s » sans contrôle des valeurs (erreur de programmation).", nom),
           call. = FALSE))
  }
  controler_textes_plan(plan)
  invisible(plan)
}

# Vecteurs d'ordre des quatre champs du plan dont les valeurs forment un
# ensemble (ADR 0011, point 5.1 (h), quatrième annotation du 20/10/2026 ; #63),
# liste nommée par le chemin du champ dans le plan ; plus le paramètre
# `ordres` de l'étape `coherence_regularite` (#144 ; ADR 0017, point 13.2),
# ensemble d'entiers en double, marqué TRI_NUMERIQUE (module rapport) : tri
# croissant par canoniser_plan(). Une fonction, non une
# constante de premier niveau : les fichiers de R/ sont évalués par ordre
# alphabétique à l'installation, `construire_table.R` avant `donnees.R`,
# dont les constantes (ROLES_SEGMENTATION, MOTIFS_*) ne sont pas encore
# définies ; `brut.R` (ESTIMATEURS_BRUT) l'est déjà, mais la fonction les
# lit toutes trois au même endroit. Exclusions : union des motifs des
# recettes, motifs des lignes en tête (motifs_recettes(), ADR 0016,
# point 6.4). Usages déclarés du bloc validite_usage : ordre de la liste
# fermée USAGES_DECLARES (module donnees ; ADR 0011, annotation du
# 10/12/2026, (c) ; #523).
ordres_canoniques <- function()
  list(segmentation = ROLES_SEGMENTATION,
       "validite_usage/usage_declare" = USAGES_DECLARES,
       "etapes/donnees/exclusions" = motifs_recettes(),
       "etapes/brut/estimateurs" = ESTIMATEURS_BRUT,
       "etapes/coherence_regularite/ordres" = TRI_NUMERIQUE)

# --- tables de référence reçues (ADR 0015, points 1.3 et 4 ; #73) --------------

# Forme de l'argument `tables_reference` (contrôle 1.3, point 1 ; même contrôle
# au rejeu, 7 bis, point 0) : NULL, ou liste nommée (liste_nommee()) aux noms
# sans encodage « bytes » et écrivables dans la fiche (octets_chaines(),
# module rapport) ; list() équivaut à NULL. Puis, pour chaque élément, dans
# l'ordre des clés converties en UTF-8 et triées par octets : (a) classe
# table_reference exacte et colonnes du constructeur ; (b) reconstruction par
# table_reference() sur le data.frame nu de ses colonnes et ses métadonnées,
# sans refus ; (c) objet identical() à sa reconstruction (ordre canonique,
# valeurs contrôlées, attributs) ; (a) à (c) sont lues par
# etat_table_reference() (module donnees ; #253), que lit aussi le simulateur ;
# (d) élément de fiche (element_table_fiche(), module rapport) écrit en forme
# « texte » sous sa clé, puis relu identical() (décision Q1 du mainteneur,
# 06/11/2026). Premier défaut : refus
# tables_reference_mal_formees (module construire_table). Rend NULL sans
# table, sinon list(tables = objets, champ = éléments de fiche), tous deux
# nommés par clé, dans l'ordre des clés.
controler_forme_tables <- function(tables) {
  if (is.null(tables)) return(NULL)
  # Clés écrivables dans la fiche : refus d'octets_chaines() (module rapport)
  # rattrapé ; la clé en cause et le motif de l'écrivain vont dans les details
  # (audit de #73, m2), le message reste celui de l'argument.
  ecriture <- if (liste_nommee(tables) && !length(noms_bytes(tables)) && length(tables))
    tryCatch({ octets_chaines(attr(tables, "names", exact = TRUE), "tables_reference/@noms"); NULL },
             refus_tablexp = function(e) e)
  if (!liste_nommee(tables) || length(noms_bytes(tables)) || !is.null(ecriture))
    refuser("construire_table", "tables_reference_mal_formees",
            formuler(paste("L'argument « tables_reference » doit être NULL (aucune table de référence) ou une liste",
                           "nommée aux noms uniques, non vides, sans autre attribut que ses noms, d'objets rendus par",
                           "table_reference() (ADR 0015, point 1.1) ; reçu : objet de classe %s (type %s, longueur %d)."),
                     paste(citer(class(tables)), collapse = "/"), citer(typeof(tables)),
                     length(if (classe_bytes(tables)) unclass(tables) else tables)),
            list(cle = if (is.null(ecriture)) NA_character_
                       else attr(tables, "names", exact = TRUE)[ecriture$details$lignes],
                 lu = decrire_forme(list(tables_reference = tables), "tables_reference"),
                 attendu = texte_moteur("NULL ou liste nommée d'objets table_reference"), motif_constructeur = NA_character_,
                 chemin = if (is.null(ecriture)) NA_character_ else "tables_reference/@noms",
                 motif_ecriture = if (is.null(ecriture)) NA_character_ else ecriture$motif))
  if (!length(tables)) return(NULL)
  cles <- enc2utf8(attr(tables, "names", exact = TRUE))
  o <- order(cles, method = "radix")
  objets <- champ <- stats::setNames(vector("list", length(o)), cles[o])
  for (i in o) {
    k <- cles[i]
    x <- .subset2(tables, i)
    mal_formee <- function(texte, lu, attendu, motif = NA_character_, chemin = NA_character_)
      refuser("construire_table", "tables_reference_mal_formees",
              formuler(paste("Table de clé « %s » : %s. Chaque élément de « tables_reference » doit être l'objet rendu",
                             "par table_reference(), sans modification (classe, attributs, ordre canonique des lignes,",
                             "valeurs contrôlées), et ses métadonnées doivent s'écrire dans la fiche."),
                       citer(k), texte),
              list(cle = k, lu = lu, attendu = attendu, motif_constructeur = motif, chemin = chemin))
    # (a) à (c) : état de l'objet (etat_table_reference(), module donnees ; #253,
    # le simulateur lit la même règle) : classe exacte lue par attr() (une
    # classe « bytes » ne lève pas), colonnes du constructeur (age, sexe, qx,
    # puis au plus un axe temporel, celui que rend axe_temporel_table() ; ADR
    # 0019, point 2.2), liste des colonnes cohérente avec ses noms (#365 : une
    # liste plus courte que ses noms n'est pas lue), reconstruction par
    # table_reference() sur le data.frame nu des colonnes et les métadonnées de
    # l'objet (un attribut absent est passé NULL, que le constructeur refuse ;
    # une erreur R du data.frame nu vaut objet modifié), enfin identité avec la
    # reconstruction.
    etat <- etat_table_reference(x)
    if (!is.null(etat))
      mal_formee(formuler("%s", etat$constat), etat$lu, etat$attendu, etat$motif_constructeur)
    # (d) Écriture et relecture de l'élément de fiche, sous sa clé.
    el <- element_table_fiche(x)
    ecrit <- stats::setNames(list(el), k)
    octets <- tryCatch(texte_objet(ecrit, PREMIERE_LIGNE_FICHE, character(0)), refus_tablexp = function(e) e)
    if (inherits(octets, "refus_tablexp")) {
      ch <- octets$details$chemin
      if (is.null(ch)) ch <- octets$details$role
      if (!is.character(ch) || length(ch) != 1L) ch <- NA_character_
      mal_formee(formuler("métadonnée sans écriture exacte dans la fiche (%s)",
                          formuler("refus %s, %s", citer(octets$motif), citer(ch))),
                 octets$motif, texte_moteur("écriture du texte de fiche sans refus"), chemin = ch)
    }
    relu <- tryCatch(lire_texte(octets, PREMIERE_LIGNE_FICHE, "fiche"), refus_tablexp = function(e) e)
    # Refus de la relecture : motif et chemin gardés comme à l'écriture (#165).
    # Chemin : celui que porte le refus de lire_texte() (details$chemin, le
    # premier champ de la ligne refusée ; NA pour une ligne de commentaire, un
    # premier champ vide ou un refus avant découpage), sinon, en fin de texte, le
    # chemin attendu (details$attendu), sinon NA (#306).
    if (inherits(relu, "refus_tablexp")) {
      ch <- relu$details$chemin
      if (!is.character(ch) || length(ch) != 1L || is.na(ch)) ch <- relu$details$attendu
      if (!is.character(ch) || length(ch) != 1L) ch <- NA_character_
      mal_formee(formuler("métadonnée sans écriture exacte dans la fiche (%s)",
                          formuler("refus %s, %s", citer(relu$motif), citer(ch))),
                 relu$motif, texte_moteur("relecture du texte de fiche sans refus"), chemin = ch)
    }
    if (!identical(relu, ecrit))
      mal_formee(formuler("métadonnée sans écriture exacte dans la fiche (%s)", formuler("relecture différente")),
                 texte_moteur("élément relu différent"), texte_moteur("élément relu identical() à l'élément écrit"))
    objets[[k]] <- x
    champ[k] <- list(el)
  }
  list(tables = objets, champ = champ)
}

# Clés citées par le plan (ADR 0015, point 1.2 ; ADR 0017, point 13.3) : pour
# chaque chemin « etapes/<étape>/<paramètre> » de `parametres_cle` dont
# l'étape est au plan, la valeur du paramètre si c'est une chaîne unique (une
# clé), sinon, si c'est un character sans attribut, sans NA, à éléments non
# vides, une clé par élément, dans l'ordre (k >= 0 clés ; #144) ; la forme est
# contrôlée par le module de l'étape. Rend un data.frame (cle, parametre),
# dans l'ordre de `parametres_cle` ; une clé citée par deux paramètres y
# figure deux fois.
cles_citees <- function(plan, parametres_cle) {
  cle <- parametre <- character(0)
  for (chemin in parametres_cle) {
    s <- strsplit(chemin, "/", fixed = TRUE)[[1L]]
    v <- lire_chemin(plan, s)$valeur
    if (chaine_unique(v) || (forme_exacte(v, "character") && !anyNA(v) && all(nzchar(v)))) {
      cle <- c(cle, v); parametre <- c(parametre, rep(chemin, length(v)))
    }
  }
  data.frame(cle = cle, parametre = parametre, stringsAsFactors = FALSE)
}

# Écarts d'un élément de fiche$tables_reference (`element`, sept champs
# CHAMPS_TABLE_FICHE) à la table de même nom du catalogue (`table`, rendue par
# table_du_catalogue()) : le choix des champs en écart est fait par
# ecarts_table_catalogue() (module donnees, seule règle, lue aussi par le
# simulateur ; #393, option O3) sur les métadonnées de l'élément et, si `x`
# (objet reçu) est donné, sur ses valeurs (champ « empreinte ») ; le champ
# representation, constante REPRESENTATION_TABLE des deux côtés, n'est pas
# comparé. Assistant commun du contrôle de construction
# (table_embarquee_discordante, controler_tables_reference(), avec `x`) et du
# témoin « catalogue » du rejeu (controler_tables_rejeu(), temoin_catalogue(),
# sans `x` : l'empreinte y est contrôlée à l'étape (c)) ; ADR 0015, seconde
# annotation du 15/11/2026, (b) ; DF3 de #267.
# Rend list(champ, lu, attendu) : champs en écart dans l'ordre de
# CHAMPS_TABLE_FICHE (character(0) sans écart), valeurs brutes de l'élément
# (lu) et de l'élément formé par element_table_fiche() sur la table du
# catalogue (attendu), une par champ, sans citation : chaque appelant cite par
# sa propre règle.
ecarts_catalogue <- function(element, table, x = NULL) {
  champ <- ecarts_table_catalogue(element, table, x)
  if (!length(champ)) return(list(champ = character(0), lu = list(), attendu = list()))
  catalogue <- element_table_fiche(table)
  list(champ = champ, lu = lapply(champ, function(ch) element[[ch]]),
       attendu = lapply(champ, function(ch) catalogue[[ch]]))
}

# Contrôle 1.3 (ADR 0015, point 1.3 ; spécification de #73, § 3), à l'entrée
# de construire_table(), après controler_provenance() et avant toute étape ;
# refus de module construire_table, dans cet ordre : forme
# (controler_forme_tables()) ; clé citée par le plan et non reçue
# (table_reference_absente, premier paramètre dans l'ordre de
# `parametres_cle`) ; clé reçue citée par aucun paramètre
# (table_reference_inattendue, toutes citées) ; table de statut embarquee
# dont le nom est absent du catalogue `embarquees` (table_embarquee_absente),
# puis dont une métadonnée de l'élément de fiche (METADONNEES_TABLE : nom,
# statut, source, forme_origine, parametres, dont source et forme_origine,
# les seuls qui puissent différer ici (parametres vaut NULL des deux côtés
# pour une table embarquée)) ou les valeurs (champ
# « empreinte » de table) diffèrent de
# celles de la table du catalogue (ecarts_catalogue(), règle
# d'ecarts_table_catalogue(), module donnees ; table_embarquee_discordante ; details$champ :
# champs en écart, details$lu et $attendu : leurs valeurs, dans le même
# ordre), la table du catalogue étant construite par table_du_catalogue()
# (ADR 0018, point 1.4 : un refus de sa construction, table_embarquee_illisible
# ou refus de table_reference(), remonte tel quel).
# `parametres_cle` et `embarquees` : PARAMETRES_CLE_TABLE et
# TABLES_EMBARQUEES (contenus) par défaut, injectés par les tests (M247).
# Rend la valeur de fiche$tables_reference : NULL, ou liste des éléments par
# clé.
controler_tables_reference <- function(tables_reference, plan, parametres_cle = PARAMETRES_CLE_TABLE,
                                       embarquees = TABLES_EMBARQUEES) {
  f <- controler_forme_tables(tables_reference)
  champ <- f$champ
  recues <- if (is.null(champ)) character(0) else names(champ)
  citees <- cles_citees(plan, parametres_cle)
  absentes <- which(!citees$cle %in% recues)
  if (length(absentes)) {
    a <- absentes[1L]
    refuser("construire_table", "table_reference_absente",
            formuler(paste("Le plan cite la table de clé « %s » (paramètre %s) ; « tables_reference » %s. Passer la",
                           "table, rendue par table_reference(), sous cette clé : le moteur ne lit aucun fichier et ne",
                           "cherche aucune table par son nom."),
                     citer(citees$cle[a]), citer(citees$parametre[a]),
                     if (length(recues)) formuler("ne porte pas cette clé (clés reçues : %s)", liste_guillemets(recues))
                     else formuler("ne porte aucune table (NULL)")),
            list(cle = citees$cle[a], parametre = citees$parametre[a], lu = recues, attendu = citees$cle[a]))
  }
  inattendues <- recues[!recues %in% citees$cle]
  if (length(inattendues)) {
    attendues <- unique(citees$cle)
    refuser("construire_table", "table_reference_inattendue",
            formuler(paste("Table(s) de clé %s reçue(s) dans « tables_reference » et citée(s) par aucun paramètre du",
                           "plan (clés citées : %s) : une table de référence n'entre dans %s."),
                     liste_guillemets(inattendues),
                     if (length(attendues)) liste_guillemets(attendues) else formuler("aucune"),
                     if (identical(parametres_cle, PARAMETRES_CLE_TABLE_SUIVI)) "le suivi que si le plan de suivi la cite"
                     else formuler("la construction que si une étape la lit")),
            list(cle = inattendues, lu = inattendues, attendu = attendues))
  }
  catalogue <- attr(embarquees, "names", exact = TRUE)
  if (is.null(catalogue)) catalogue <- character(0)
  embarquees_recues <- recues[vapply(champ, function(e) identical(e$statut, "embarquee"), NA)]
  for (k in embarquees_recues) {
    nom <- champ[[k]]$nom
    if (!nom %in% catalogue)
      refuser("construire_table", "table_embarquee_absente",
              formuler(paste("Table de clé « %s », de statut « embarquee » et de nom « %s » : ce package n'embarque",
                             "aucune table de ce nom (tables embarquées : %s). Le statut « embarquee » est vérifié",
                             "contre le package ; une table importée se déclare de statut « importee »."),
                       citer(k), citer(nom), if (length(catalogue)) liste_guillemets(catalogue) else formuler("aucune")),
              list(cle = k, nom = nom, lu = nom, attendu = catalogue))
  }
  # Les métadonnées de l'élément de fiche (METADONNEES_TABLE : nom, statut,
  # source, forme_origine, parametres, dont source et forme_origine, les
  # seuls qui puissent différer ici (parametres vaut NULL des deux côtés pour
  # une table embarquée) : nom et statut sont ceux de la table du catalogue
  # lue) et les valeurs de l'objet reçu (champ
  # « empreinte ») sont comparées à celles de la table du catalogue
  # (ecarts_catalogue()) : la fiche reprend celles de l'objet reçu, et le rejeu
  # reconstruit la table depuis le catalogue (controler_tables_rejeu()) ; une
  # table embarquée reçue qui en diffère donnerait une fiche rejouée différente
  # de l'originale. Aucun remplacement par la table du catalogue : refus.
  for (k in embarquees_recues) {
    nom <- champ[[k]]$nom
    ec <- ecarts_catalogue(champ[[k]], table_du_catalogue(nom, embarquees), f$tables[[k]])
    discordants <- ec$champ
    if (length(discordants)) {
      texte_valeur <- function(v) if (is.character(v) && length(v) == 1L) v else paste(deparse(v), collapse = " ")
      lus <- vapply(ec$lu, texte_valeur, "", USE.NAMES = FALSE)
      attendus <- vapply(ec$attendu, texte_valeur, "", USE.NAMES = FALSE)
      ecarts <- vapply(seq_along(discordants), function(i)
                         formuler("« %s » : « %s » reçu, « %s » au catalogue", citer(discordants[i]), citer(lus[i]),
                                  citer(attendus[i])), "")
      un <- length(discordants) == 1L
      refuser("construire_table", "table_embarquee_discordante",
              formuler(paste("Table de clé « %s », de statut « embarquee » et de nom « %s » : %s de la fiche %s de %s",
                             "la table de ce nom embarquée dans le package installé (%s). Une table de statut",
                             "« embarquee » est celle du package, métadonnées comprises (source, forme d'origine,",
                             "paramètres, empreinte de table). Obtenir la table par table_embarquee(), ou la déclarer",
                             "de statut « importee » sous un autre nom."),
                       citer(k), citer(nom), if (un) "champ" else "champs",
                       if (un) formuler("différent") else formuler("différents"),
                       if (un) "celui de" else "ceux de", paste(ecarts, collapse = " ; ")),
              list(cle = k, nom = nom, champ = discordants, lu = lus, attendu = attendus))
    }
  }
  champ
}

# Contrôle 7 bis du rejeu (ADR 0015, point 4.2 ; spécification de #73, § 3),
# après le contrôle de l'empreinte des données et avant construire_table() :
# 0. forme de l'argument (controler_forme_tables()) ; 1. clés reçues absentes
# de fiche$tables_reference ou de statut embarquee dans la fiche
# (table_reference_inattendue, toutes citées) ; 2. pour chaque clé de la
# fiche, dans son ordre : (a) représentation (representation_table_non_admise),
# (b) origine, table construite par table_du_catalogue() à partir du contenu
# de `embarquees` (ADR 0018, point 1.4 ; nom absent :
# table_embarquee_absente) ou table reçue sous la clé (sinon
# table_reference_absente), (c) empreinte recalculée par empreinte_table()
# égale à celle de la fiche (empreinte_table_discordante). Le contrôle 1.3
# sur la liste assemblée et le plan de la fiche n'est pas fait ici : il l'est
# une fois, par construire_table(), que rejouer_fiche() appelle ensuite avec
# cette liste (#82 ; #164, point 2). Après (c), pour une table de statut
# embarquee : (d) écarts de ses métadonnées au catalogue du package installé
# (ecarts_catalogue(), sans comparaison des valeurs, couvertes par (c) ;
# témoin « catalogue », aucun refus ; #267).
# `fiche_tables` : champ fiche$tables_reference, de forme contrôlée
# (contrôle 2) ; `code_fiche` : empreinte du code lue dans la fiche, citée ;
# `suivi` : TRUE pour une fiche de suivi, que nomme alors le refus (c).
# Rend la liste assemblée (NULL sans table), les empreintes recalculées, les
# écarts (`ecarts` : list(cles, cle, champ, lu, attendu) ; cles : clés de
# statut embarquee, dans l'ordre de la fiche ; cle, champ, lu, attendu : une
# entrée par champ en écart, dans l'ordre des clés puis de CHAMPS_TABLE_FICHE ;
# lu et attendu : valeurs brutes) et les textes de la ligne « tables_reference » du
# bilan : `lu`, les empreintes de la fiche ; `attendu`, les empreintes
# recalculées avec leur origine (#160).
controler_tables_rejeu <- function(fiche_tables, tables_reference, code_fiche, embarquees = TABLES_EMBARQUEES,
                                   suivi = FALSE) {
  f <- controler_forme_tables(tables_reference)
  recues <- if (is.null(f)) character(0) else names(f$tables)
  cles <- if (is.null(fiche_tables)) character(0) else names(fiche_tables)
  statuts <- vapply(fiche_tables, function(e) e$statut, "")
  attendues <- cles[statuts != "embarquee"]
  trop <- recues[!recues %in% attendues]
  if (length(trop))
    refuser("construire_table", "table_reference_inattendue",
            formuler(paste("Rejeu : clé(s) %s reçue(s) dans « tables_reference », absente(s) de fiche/tables_reference",
                           "ou de statut « embarquee » (clés attendues : %s). Une table embarquée est relue par son nom",
                           "dans le package, jamais reçue."),
                     liste_guillemets(trop), if (length(attendues)) liste_guillemets(attendues) else formuler("aucune")),
            list(cle = trop, lu = trop, attendu = attendues))
  catalogue <- attr(embarquees, "names", exact = TRUE)
  if (is.null(catalogue)) catalogue <- character(0)
  assemblee <- list()
  empreintes <- origines <- character(0)
  ecarts <- list(cles = character(0), cle = character(0), champ = character(0), lu = list(), attendu = list())
  for (k in cles) {
    e <- fiche_tables[[k]]
    # (a) Représentation de l'empreinte de table.
    if (!identical(e$representation, REPRESENTATION_TABLE))
      refuser("construire_table", "representation_table_non_admise",
              formuler(paste("Table de clé « %s » (nom « %s ») : représentation « %s » lue dans la fiche, « %s »",
                             "attendue. Ce code calcule l'empreinte d'une table sous cette seule définition, et une",
                             "empreinte d'une autre définition ne lui est jamais égale ; aucune conversion n'est faite."),
                       citer(k), citer(e$nom), citer(e$representation), texte_moteur(REPRESENTATION_TABLE)),
              list(cle = k, nom = e$nom, lu = e$representation, attendu = REPRESENTATION_TABLE))
    # (b) Origine : relue dans le package, ou reçue.
    if (identical(e$statut, "embarquee")) {
      if (!e$nom %in% catalogue)
        refuser("construire_table", "table_embarquee_absente",
                formuler(paste("Table de clé « %s », de statut « embarquee » et de nom « %s » : ce package n'embarque",
                               "aucune table de ce nom (tables embarquées : %s) ; rejouer cette fiche avec le package",
                               "qui l'embarquait (empreinte du code de la fiche : %s)."),
                         citer(k), citer(e$nom), if (length(catalogue)) liste_guillemets(catalogue) else formuler("aucune"),
                         citer(code_fiche)),
                list(cle = k, nom = e$nom, lu = e$nom, attendu = catalogue))
      t <- table_du_catalogue(e$nom, embarquees)
      origine <- texte_moteur("relue dans le package")
    } else {
      if (!k %in% recues)
        refuser("construire_table", "table_reference_absente",
                formuler(paste("Rejeu : la fiche porte la table de clé « %s » (nom « %s », statut « %s », empreinte %s),",
                               "absente de l'argument « tables_reference » (%s). Une table importée ou synthétique est",
                               "une entrée du rejeu, comme les données : la passer sous cette clé."),
                         citer(k), citer(e$nom), citer(e$statut), citer(e$empreinte),
                         if (length(recues)) formuler("clés reçues : %s", liste_guillemets(recues))
                         else formuler("aucune table reçue")),
                list(cle = k, nom = e$nom, statut = e$statut, lu = recues, attendu = k))
      t <- f$tables[[k]]
      origine <- texte_moteur("reçue")
    }
    # (c) Empreinte recalculée.
    calculee <- empreinte_table(t)
    if (!identical(calculee, e$empreinte)) {
      complement <- if (identical(e$statut, "embarquee"))
        formuler(paste(" Le package installé a pu corriger cette table depuis %s (tableau avant / après",
                       "et visa, ADR 0006) ; rejouer avec le package de la fiche (empreinte du code %s)."),
                 if (suivi) "le suivi" else "la construction", citer(code_fiche))
      else if (identical(e$statut, "synthetique"))
        formuler(paste(" Une table synthétique calculée sur une autre plateforme peut différer au dernier bit",
                       "(fonctions de la libm) ; ses paramètres sont dans fiche/tables_reference/%s/parametres."),
                 citer(k))
      else ""
      refuser("construire_table", "empreinte_table_discordante",
              formuler(paste("Empreinte de la table de clé « %s » discordante : %s lue dans fiche/tables_reference",
                             "(nom « %s », statut « %s »), %s recalculée sur la table %s. L'empreinte porte sur la",
                             "représentation « %s » du contenu de la table (âge, sexe, année ou génération si présente, q_x ;",
                             "lignes dans l'ordre canonique) : une seule valeur de q_x différente au dernier bit suffit à la",
                             "changer. La table est une entrée %s : l'effet d'une autre table se mesure",
                             "par %s, non par le rejeu.%s"),
                       citer(k), citer(e$empreinte), citer(e$nom), citer(e$statut), citer(calculee), origine,
                       texte_moteur(REPRESENTATION_TABLE), if (suivi) "du suivi" else "de la construction",
                       if (suivi) "suivre_experience()" else "construire_table()", complement),
              list(cle = k, nom = e$nom, statut = e$statut, lu = e$empreinte, attendu = calculee, origine = origine))
    }
    # (d) Table embarquée : métadonnées de la fiche comparées à celles du
    #     catalogue du package installé, après l'empreinte (témoin, jamais
    #     refus ; ADR 0015, seconde annotation du 15/11/2026, (b) ; #267).
    if (identical(e$statut, "embarquee")) {
      ec <- ecarts_catalogue(e, t)
      ecarts$cles <- c(ecarts$cles, k)
      ecarts$cle <- c(ecarts$cle, rep(k, length(ec$champ)))
      ecarts$champ <- c(ecarts$champ, ec$champ)
      ecarts$lu <- c(ecarts$lu, ec$lu)
      ecarts$attendu <- c(ecarts$attendu, ec$attendu)
    }
    assemblee[k] <- list(t)
    empreintes <- c(empreintes, calculee)
    origines <- c(origines, origine)
  }
  names(empreintes) <- cles
  tables <- if (length(assemblee)) assemblee
  # Règle du bilan (#160, ADR 0015, point 4.3, annotation du 15/11/2026) :
  # `lu` = valeur telle que le rejeu la reçoit (la fiche), `attendu` = valeur
  # que le code installé oppose (recalculée, avec son origine).
  list(tables = tables, empreintes = empreintes, ecarts = ecarts,
       attendu = texte_moteur(if (!length(cles)) "aucune empreinte recalculée (aucune table reçue ni relue)"
                              else paste0(citer_segment(cles), " : ", empreintes, " (", origines, ")", collapse = " ; ")),
       lu = texte_moteur(if (!length(cles)) "aucune table de référence (fiche/tables_reference : NULL)"
                         else paste0(citer_segment(cles), " : ", vapply(fiche_tables, function(e) e$empreinte, ""),
                                     collapse = " ; ")))
}

# Contrôle 7 ter du rejeu (ADR 0023, point 4.4 ; #524), après le contrôle
# 7 bis et avant construire_table() : l'ensemble des noms de
# fiche$decalages_age (NULL : ensemble vide) doit être celui des décalages
# nommés par le plan canonique de la fiche, `noms_plan` (valeurs de
# etapes/comparaison/decalages autres que DECALAGES_AUCUN, distinctes, triées
# par octets ; character(0) sans étape comparaison ni décalage), comme
# construire_table() le forme (controler_entrees()) ; un décalage nommé par
# le plan et absent de la fiche, ou présent dans la fiche et non nommé par
# le plan, est refusé decalages_embarques_discordants. Puis chaque décalage
# nommé par fiche$decalages_age (forme contrôlée au contrôle 2), dans l'ordre
# de la fiche, est relu dans le catalogue `catalogue` du package installé
# (DECALAGES_EMBARQUES par défaut, injecté par les tests, M247) par
# decalages_du_catalogue() ; un nom absent du catalogue, ou un élément formé
# par fiche_decalages() différent de celui de la fiche (table, source,
# representation, empreinte), est refusé decalages_embarques_discordants
# (module construire_table). `code_fiche` : empreinte du code lue dans la
# fiche, citée. Rend NULL si le plan ne nomme aucun décalage, sinon les textes
# lu (identités de la fiche) et attendu (identités relues) de la ligne 9 du
# bilan (decalages_age ; ADR 0023, point 4.4 ; ADR 0012, annotation (e)).
controler_decalages_rejeu <- function(fiche_decalages, noms_plan, code_fiche, catalogue = DECALAGES_EMBARQUES) {
  noms_fiche <- names(fiche_decalages)
  if (is.null(noms_fiche)) noms_fiche <- character(0)
  manquants <- setdiff(noms_plan, noms_fiche)
  en_trop <- setdiff(noms_fiche, noms_plan)
  if (length(manquants) || length(en_trop))
    refuser("construire_table", "decalages_embarques_discordants",
            formuler(paste("Rejeu : décalages d'âge de la fiche discordants avec son plan (nommés par le plan, absents",
                           "de fiche$decalages_age : %s ; présents dans fiche$decalages_age, non nommés par le plan :",
                           "%s) ; fiche$decalages_age est formé par construire_table() à partir des décalages nommés",
                           "par etapes/comparaison/decalages. Rejouer la fiche telle que construire_table() l'a rendue",
                           "(empreinte du code %s)."),
                     if (length(manquants)) liste_guillemets(manquants) else formuler("aucun"),
                     if (length(en_trop)) liste_guillemets(en_trop) else formuler("aucun"),
                     citer(code_fiche)),
            list(champ = "decalages_age", manquants = manquants, en_trop = en_trop,
                 lu = noms_fiche, attendu = noms_plan))
  if (!length(noms_plan)) return(NULL)
  connus <- attr(catalogue, "names", exact = TRUE)
  if (is.null(connus)) connus <- character(0)
  relus <- list()
  for (nm in names(fiche_decalages)) {
    e <- fiche_decalages[[nm]]
    a <- if (nm %in% connus) fiche_decalages(stats::setNames(list(decalages_du_catalogue(nm, catalogue)), nm))[[nm]]
    if (is.null(a) || !identical(a, e)) {
      ecart <- if (is.null(a)) CHAMPS_DECALAGES_FICHE
               else CHAMPS_DECALAGES_FICHE[!vapply(CHAMPS_DECALAGES_FICHE, function(k) identical(a[[k]], e[[k]]), NA)]
      refuser("construire_table", "decalages_embarques_discordants",
              formuler(paste("Rejeu : décalages d'âge « %s » de la fiche %s ; le rejeu relit les décalages dans le",
                             "package installé et ne reçoit aucun décalage. Rejouer avec le package de la fiche",
                             "(empreinte du code %s)."),
                       sans_controle(nm),
                       if (is.null(a)) formuler("absents du catalogue des décalages embarqués (décalages embarqués : %s)",
                                                if (length(connus)) liste_guillemets(connus) else formuler("aucun"))
                       else formuler("différents de ceux du package installé (champ(s) %s)", liste_guillemets(ecart)),
                       citer(code_fiche)),
              list(nom = nm, champ = ecart, lu = e, attendu = a))
    }
    relus[[nm]] <- a
  }
  list(lu = formuler("%s", paste0(citer_segment(names(fiche_decalages)), " : ",
                                   vapply(fiche_decalages, function(e) sans_controle(e$empreinte), ""),
                                   collapse = " ; ")),
       attendu = formuler("%s", paste0(citer_segment(names(relus)), " : ",
                                        vapply(relus, function(e) sans_controle(e$empreinte), ""),
                                        " (relus dans le package)", collapse = " ; ")))
}

# Table de clé `cle` dans la liste `tables` (contrôlée par
# controler_forme_tables() : noms uniques, sans encodage « bytes ») ; clés
# comparées en UTF-8, comme le contrôle 1.3. Rend l'objet table_reference.
table_citee <- function(tables, cle) {
  k <- match(enc2utf8(cle), enc2utf8(attr(tables, "names", exact = TRUE)))
  if (is.na(k)) stop("table_citee() : clé citée absente des tables reçues (erreur de programmation).", call. = FALSE)
  .subset2(tables, k)
}

# --- contrôle des entrées (#82 ; ADR 0007, point 3.1 ; ADR 0012, point 3) ------

# Première couche, partagée par construire_table() (par controler_entrees())
# et rejouer_fiche() (contrôle 6), dans cet ordre : plan (valider_plan(),
# puis canoniser_plan()), rôles et recette (controler_roles(), qui rend la
# recette de deduire_recette() ; module donnees), présence de la grille des
# inventaires selon la recette (controler_inventaires_recette()) et de la
# définition du montant (controler_definition_montant_recette()), paramètres
# conditionnels à la recette (controler_parametres_recette()), convention
# (resoudre_convention(), si `exposition` est au plan ; module exposition),
# matrice recette x étape x estimateur (controler_matrice_recette(), module
# donnees ; ADR 0016, point 5.3), admission sous une pondération par les
# montants (controler_admission_ponderation(), si la recette est pondérée ;
# ADR 0027, point 3.3), provenance (controler_provenance()).
# Rend les valeurs validées : list(plan (canonique), p (transition, période
# et délai : valeurs_parametres_donnees(), module donnees, formée ici seule
# (#186), sur le plan canonique, plus la grille canonique p$inventaires si le
# plan la porte), recette, conv
# (NULL sans exposition)). Une seule source de la recette et de la convention
# pour les étapes et la fiche.
controler_plan_roles <- function(donnees, roles, plan, provenance) {
  plan <- canoniser_plan(valider_plan(plan), CHAMPS_PLAN, PARAMETRES_ETAPES, ordres_canoniques())
  recette <- controler_roles(donnees, roles, plan[["segmentation"]])
  controler_inventaires_recette(plan, recette)
  controler_definition_montant_recette(plan, recette)
  controler_parametres_recette(plan, recette)
  etapes_plan <- plan[["etapes"]]
  conv <- if ("exposition" %in% names(etapes_plan))
    resoudre_convention(etapes_plan[["exposition"]][["convention"]], recette$convention_native)
  # Seule formation de p (#186) : sur le plan canonique, avec la grille. Les
  # contrôles de valider_plan() (controler_parametres_donnees(),
  # controler_inventaires_plan()) lisent le plan reçu et ne forment pas p : le
  # p du plan reçu diffère du canonique par le stockage (bornes Date en integer,
  # période dans l'ordre (fin, debut), délai integer : identical() faux, mesuré)
  # et p$periode, p$delai_declaration entrent dans les résultats
  # (R/exposition.R).
  p <- valeurs_parametres_donnees(plan[["transition"]], plan[["periode"]], plan[["delai_declaration"]],
                                  plan[["inventaires"]], plan[["definition_montant"]])
  controler_matrice_recette(recette, roles, plan, conv, p)
  if (recette$ponderation_montants) controler_admission_ponderation(recette, plan, p)
  controler_provenance(provenance)
  list(plan = plan, p = p, recette = recette, conv = conv)
}

# Seconde couche, appelée par construire_table() seule, une fois, avant toute
# étape : controler_plan_roles(), puis le contrôle 1.3 des tables de
# référence (controler_tables_reference(), ADR 0015, point 1.3), puis, dans
# l'ordre des étapes, la convention retenue de l'étape `lissage`
# (controler_convention_lissage(), module lissage ; #223) et le
# contrôle d'entrée de chaque étape qui lit une table (ADR 0015, point 7.3 ;
# M253) : controler_entrees_validation() (module positionnement) sur la table
# citée par l'étape `positionnement` (#167), puis sur celle citée par l'étape
# `validation` si elle en cite une (table_reference au plan ; sous la
# relation lissee, aucune table n'est lue et la convention est garantie par
# controler_convention_lissage(), l'étape lissage étant imposée par
# lissage_absent ; #224) ; entre les deux, chaque table citée par l'étape
# `coherence_regularite`, dans l'ordre reçu
# (controler_entrees_coherence_regularite(), module validation ; #144).
# Rend les valeurs de controler_plan_roles(), plus tables_fiche (valeur de
# fiche$tables_reference), tables (table citée par étape, liste nommée par
# étape ; pour `coherence_regularite` et `comparaison`, liste nommée par clé,
# et, sous `comparaison`, `decalages` : objets decalages_age par nom ; vide
# sans table citée) et decalages_fiche (valeur de fiche$decalages_age). Au rejeu, ces
# contrôles ne sont faits qu'ici, par l'unique appel de construire_table()
# (#82 ; #164, point 2).
controler_entrees <- function(donnees, roles, plan, provenance, tables_reference) {
  e <- controler_plan_roles(donnees, roles, plan, provenance)
  etapes_plan <- e$plan[["etapes"]]
  tables_fiche <- controler_tables_reference(tables_reference, e$plan)
  if ("lissage" %in% names(etapes_plan)) controler_convention_lissage(e$conv$retenue)
  tables <- list()
  if ("positionnement" %in% names(etapes_plan)) {
    pp <- etapes_plan[["positionnement"]]
    tables$positionnement <- table_citee(tables_reference, pp[["table_reference"]])
    controler_entrees_validation(tables$positionnement, pp[["table_reference"]], e$conv$retenue,
                                 e$plan[["segmentation"]], pp[["plage_ages"]], "positionnement")
  }
  # Tables évaluées en comparaison par l'étape `coherence_regularite` (#144 ;
  # ADR 0017, point 13.3) : liste nommée par clé, dans l'ordre reçu, chaque
  # table contrôlée dans cet ordre (controler_entrees_coherence_regularite(),
  # module validation : table sans année, plage couverte ; ni sexe ni
  # convention exigés) ; liste vide sans clé.
  if ("coherence_regularite" %in% names(etapes_plan)) {
    pc <- etapes_plan[["coherence_regularite"]]
    cles <- pc[["tables_reference"]]
    tables$coherence_regularite <- stats::setNames(lapply(cles, function(k) table_citee(tables_reference, k)), cles)
    for (k in cles)
      controler_entrees_coherence_regularite(tables$coherence_regularite[[k]], k, pc[["plage_ages"]])
  }
  # Sous la relation positionnee, valider_plan() impose à la validation la
  # clé de table et la plage d'âges du positionnement : ce second contrôle
  # refait alors le premier, à l'identique. Il est gardé pour l'uniformité
  # (un contrôle par étape qui lit une table).
  if ("validation" %in% names(etapes_plan) && "table_reference" %in% names(etapes_plan[["validation"]])) {
    pv <- etapes_plan[["validation"]]
    tables$validation <- table_citee(tables_reference, pv[["table_reference"]])
    controler_entrees_validation(tables$validation, pv[["table_reference"]], e$conv$retenue,
                                 e$plan[["segmentation"]], pv[["plage_ages"]], "validation")
  }
  # Étape `comparaison` (#524 ; ADR 0023, points 2.4, 2.5 et 4.2) : tables
  # citées par clé (valeurs distinctes, dans l'ordre de première citation),
  # décalages nommés relus dans le catalogue du package (objets decalages_age,
  # par nom trié par octets), contrôle d'entrée du module validation
  # (controler_entrees_comparaison()), et valeur de fiche$decalages_age
  # (fiche_decalages()) ; NULL sans décalage.
  decalages_fiche <- NULL
  if ("comparaison" %in% names(etapes_plan)) {
    pk <- etapes_plan[["comparaison"]]
    cles <- unique(pk[["table"]])
    tables$comparaison <- stats::setNames(lapply(cles, function(k) table_citee(tables_reference, k)), cles)
    noms_d <- sort(enc2utf8(unique(pk[["decalages"]][pk[["decalages"]] != DECALAGES_AUCUN])), method = "radix")
    tables$decalages <- stats::setNames(lapply(noms_d, decalages_du_catalogue), noms_d)
    controler_entrees_comparaison(pk, tables$comparaison, tables$decalages)
    decalages_fiche <- fiche_decalages(tables$decalages)
  }
  c(e, list(tables_fiche = tables_fiche, tables = tables, decalages_fiche = decalages_fiche))
}

# Valeur de fiche$decalages_age (ADR 0023, point 4.2 ; ADR 0019, point 6.6) :
# NULL sans décalage ; sinon liste nommée par nom de décalages (noms de
# `decalages`, triés par octets), chaque élément la liste table (nom au
# catalogue de la table visée), source, representation
# (REPRESENTATION_DECALAGES), empreinte (empreinte_decalages(), module
# rapport ; validation n'en calcule aucune). Seul constructeur du champ.
CHAMPS_DECALAGES_FICHE <- c("table", "source", "representation", "empreinte")
fiche_decalages <- function(decalages) {
  if (!length(decalages)) return(NULL)
  lapply(decalages, function(d)
    list(table = attr(d, "table", exact = TRUE), source = attr(d, "source", exact = TRUE),
         representation = REPRESENTATION_DECALAGES, empreinte = empreinte_decalages(d)))
}

# Table construite de l'étape productrice `nom_etape` (ADR 0017, points 1.2
# et 1.5), appelée par executer_etape() juste après l'exécution d'une étape
# dont ETAPES$table_construite n'est pas NA, avant tout lecteur : `etapes` :
# étapes exécutées (dont `exposition`, préalable de toute étape
# productrice) ; `segmentation` : champ du plan. Contrat 1.2 contrôlé, toute
# violation est une erreur de programmation préfixée (stop(), jamais
# refuser() ; aucune erreur R générique, conditions d'actuary pour #224),
# dans l'ordre : paramètre plage_ages de l'étape (deux valeurs entières en
# double, min <= max) ; table d'exposition présente (data.frame), avec les
# clés de segmentation, age sans NA et la colonne evenements ; data.frame
# nu (classe exacte data.frame, attributs names, row.names et class seuls) ;
# au moins une ligne ; clés de segmentation présentes, dans l'ordre du champ
# segmentation (position des colonnes non contrôlée), sans NA ; age integer,
# qx double fini dans [0, 1], etat character sans NA (forme exacte, sans
# attribut) ; aucune colonne annee ; clés de même classe et de même type que
# celles de la table d'exposition ; clés et âges identical() à la grille
# segments x âges de la plage de grille_plage() (module exposition, sans
# année) sur la table d'exposition : mêmes segments, même ensemble et même
# ordre, chacun avec exactement les âges de la plage, croissants ;
# colonne facultative levier, si présente : double fini, sans NA, >= 0
# (ADR 0017, point 5.5 (i)) ; levier et colonne ddl_effectifs de la table
# segments du résultat présentes ensemble ou absentes ensemble (point 5.5
# (ii)) ; si présentes : clés de la table segments identical() aux segments
# de la grille, ddl_effectifs double fini, somme de levier par segment
# (dans l'ordre de la table) identical() à ddl_effectifs ; colonne
# dimension_non_penalisee de la table segments présente avec elles (les trois
# ensemble ou aucune ; point 5.7 (ii), #242) : integer, sans NA, entre 0 et le
# nombre de cellules du segment ; colonne ponderee de la table présente si et
# seulement si levier l'est (les quatre ensemble ou aucune ; point 5.8 (iii),
# #386) : logical, sans NA, levier == 0 exactement là où elle est fausse
# (implication). Rend list(table, plage_ages (paramètre
# plage_ages de l'étape), ddl_effectifs (table segments du résultat restreinte
# aux clés, à ddl_effectifs et à dimension_non_penalisee si elle porte ces
# colonnes, sinon NULL ; propriété du résultat, aucun nom d'étape testé)).
table_construite <- function(etapes, segmentation, nom_etape) {
  element <- ETAPES$table_construite[match(nom_etape, ETAPES$etape)]
  if (length(element) != 1L || is.na(element))
    stop(sprintf("table_construite() : l'étape « %s » ne produit pas de table construite (erreur de programmation).",
                 nom_etape), call. = FALSE)
  resultat <- etapes[[nom_etape]][["resultat"]]
  tab <- resultat[[element]]
  plage_ages <- etapes[[nom_etape]][["parametres"]][["plage_ages"]]
  hors_contrat <- function(quoi)
    stop(sprintf(paste("table_construite() : la table « %s » de l'étape « %s » ne tient pas le contrat de la table",
                       "construite : %s (erreur de programmation)."), element, nom_etape, quoi), call. = FALSE)
  if (!valeurs_entieres_double(plage_ages) || length(plage_ages) != 2L || plage_ages[1L] > plage_ages[2L] ||
      abs(plage_ages[2L]) > .Machine$integer.max || abs(plage_ages[1L]) > .Machine$integer.max)
    hors_contrat("paramètre plage_ages de l'étape absent ou mal formé")
  expo <- etapes[["exposition"]][["resultat"]][["exposition"]]
  if (!is.data.frame(expo) || !all(c(segmentation, "age") %in% names(expo)))
    hors_contrat("table de l'étape exposition absente ou sans les clés de segmentation")
  # Colonnes lues par grille_plage() (#224, audit m1) : evenements présente,
  # age sans NA (un NA rendrait l'indice de cellule NA).
  if (!("evenements" %in% names(expo))) hors_contrat("table de l'étape exposition sans la colonne evenements")
  if (anyNA(expo[["age"]])) hors_contrat("table de l'étape exposition avec un age NA")
  if (!identical(class(tab), "data.frame") ||
      !all(names(attributes(tab)) %in% c("names", "row.names", "class")))
    hors_contrat("data.frame nu attendu")
  if (!nrow(tab)) hors_contrat("table vide")
  pos <- match(segmentation, names(tab))
  if (anyNA(pos) || is.unsorted(pos, strictly = TRUE))
    hors_contrat("clés de segmentation absentes ou hors de l'ordre du champ segmentation")
  if (any(vapply(segmentation, function(k) anyNA(tab[[k]]), NA))) hors_contrat("clé de segmentation NA")
  if (!forme_exacte(tab[["age"]], "integer")) hors_contrat("colonne age integer attendue")
  q <- tab[["qx"]]
  if (!forme_exacte(q, "double") || anyNA(q) || !all(is.finite(q)) || !all(q >= 0 & q <= 1))
    hors_contrat("colonne qx double finie dans [0, 1] attendue")
  if (!forme_exacte(tab[["etat"]], "character") || anyNA(tab[["etat"]]))
    hors_contrat("colonne etat character sans NA attendue")
  if ("annee" %in% names(tab)) hors_contrat("colonne annee non admise")
  # Grille de référence : segments de la table d'exposition (dans son ordre)
  # x âges de la plage (ADR 0017, point 1.2 ; condition d'actuary pour #224).
  grille <- grille_plage(expo, segmentation, FALSE, plage_ages)
  cel <- grille$cellules
  for (k in segmentation)
    if (!identical(class(tab[[k]]), class(cel[[k]])) || !identical(typeof(tab[[k]]), typeof(cel[[k]])))
      hors_contrat(sprintf("clé « %s » de classe ou de type différent de celle de la table d'exposition", k))
  if (!identical(lapply(tab[c(segmentation, "age")], identity), lapply(cel[c(segmentation, "age")], identity)))
    hors_contrat(paste("clés et âges différents de la grille segments x âges de la plage sur la table d'exposition",
                       "(segment manquant ou en trop, segments permutés ou non contigus, âges incomplets ou non",
                       "croissants)"))
  # Colonne facultative levier (ADR 0017, point 5.5 (i)) : double fini, sans
  # NA, >= 0 (borne supérieure non fixée).
  avec_levier <- "levier" %in% names(tab)
  if (avec_levier) {
    lev <- tab[["levier"]]
    if (!forme_exacte(lev, "double") || anyNA(lev) || !all(is.finite(lev)) || !all(lev >= 0))
      hors_contrat("colonne levier double finie, sans NA, >= 0 attendue")
  }
  # Colonne facultative ponderee (cellule pondérée par le lisseur, ADR 0017,
  # point 5.8 (ii) et (iii)) : présente si et seulement si levier l'est ;
  # logical sans NA ; levier == 0 exactement sur toute cellule non pondérée
  # (implication seule : levier > 0 n'est pas exigé sur une cellule
  # pondérée, le refus d'un ajustement dégénéré appartient au lisseur).
  avec_ponderee <- "ponderee" %in% names(tab)
  if (avec_ponderee != avec_levier)
    hors_contrat(if (avec_levier) "colonne levier présente sans colonne ponderee"
                 else "colonne ponderee présente sans colonne levier")
  if (avec_ponderee) {
    pond <- tab[["ponderee"]]
    if (!forme_exacte(pond, "logical") || anyNA(pond))
      hors_contrat("colonne ponderee logical sans NA attendue")
    if (any(!pond & lev != 0))
      hors_contrat("colonne levier non nulle sur une cellule où ponderee est faux")
  }
  segs <- resultat[["segments"]]
  avec_ddl <- is.data.frame(segs) && "ddl_effectifs" %in% names(segs)
  avec_dim <- is.data.frame(segs) && "dimension_non_penalisee" %in% names(segs)
  # Une seule source (point 5.5 (ii)) : levier et ddl_effectifs ensemble ;
  # dimension_non_penalisee avec eux (point 5.7 (ii), #242) : les trois
  # colonnes présentes ou absentes ensemble.
  if (avec_levier != avec_ddl)
    hors_contrat(if (avec_levier) "colonne levier présente sans colonne ddl_effectifs de la table segments"
                 else "colonne ddl_effectifs de la table segments présente sans colonne levier")
  if (avec_dim != avec_ddl)
    hors_contrat(if (avec_ddl) "colonne ddl_effectifs présente sans colonne dimension_non_penalisee de la table segments"
                 else "colonne dimension_non_penalisee de la table segments présente sans colonne ddl_effectifs")
  ddl <- NULL
  if (avec_ddl) {
    seg_grille <- cel[!duplicated(grille$segment), segmentation, drop = FALSE]
    if (!all(segmentation %in% names(segs)) ||
        !identical(lapply(segs[segmentation], identity), lapply(seg_grille, identity)))
      hors_contrat("table segments du résultat aux clés différentes des segments de la grille")
    if (!forme_exacte(segs[["ddl_effectifs"]], "double") || !all(is.finite(segs[["ddl_effectifs"]])))
      hors_contrat("colonne ddl_effectifs de la table segments double finie attendue")
    sommes <- vapply(seq_len(nrow(seg_grille)), function(s) sum(lev[grille$segment == s]), 0)
    if (!identical(sommes, segs[["ddl_effectifs"]]))
      hors_contrat("somme de la colonne levier par segment différente de ddl_effectifs de la table segments")
    # Dimension de l'espace non pénalisé d_s (point 5.7 (ii)) : integer, sans
    # NA, 0 <= d_s <= n_s (nombre de cellules du segment dans la grille).
    d_s <- segs[["dimension_non_penalisee"]]
    if (!forme_exacte(d_s, "integer") || anyNA(d_s))
      hors_contrat("colonne dimension_non_penalisee de la table segments integer sans NA attendue")
    if (any(d_s < 0L | d_s > tabulate(grille$segment, nrow(seg_grille))))
      hors_contrat("colonne dimension_non_penalisee de la table segments hors de [0, nombre de cellules du segment]")
    ddl <- segs[c(segmentation, "ddl_effectifs", "dimension_non_penalisee")]
  }
  list(table = tab, plage_ages = plage_ages, ddl_effectifs = ddl)
}

# Contrat de la table finale (ADR 0020, point 2.3), contrôlé par
# executer_etape() juste après chaque appel de table_finale() (module
# fermeture), avant tout lecteur : `finale` : valeur rendue ; `construite` :
# valeur de table_construite() (table, plage_ages) ; `segmentation` : champ
# du plan ; `fermee` : étape fermeture au plan ; `ponderee` :
# recette$ponderation_montants ; `definition` : champ definition_montant du
# plan canonique (NULL s'il est absent). Toute violation est une erreur
# de programmation préfixée (stop(), jamais refuser()), dans l'ordre des
# invariants : (i) liste nue, seul attribut names, huit noms dans l'ordre
# (ADR 0024, point 4.1 : septième élément `marge` ; ADR 0027, annotation du
# 24/12/2026, (f) : huitième, `ponderation`) ; (xi) marge NULL (la table
# contrôlée ici est la table avant marge, aux deux premiers passages) ;
# (xii) ponderation non NULL si et seulement si `ponderee` ; non NULL : liste
# nue, role (chaîne unique, rôle de la famille `ponderation` de
# CATALOGUE_ROLES), puis nature, date_mesure et reassurance, identical() à
# ceux de `definition` (#632) ;
# (ii) axes et cles ; (iii) valeurs : data.frame nu, colonnes et types, clés
# de la classe et du type de la table construite, au moins une ligne, aucun
# NA hors etat_construite ; (iv) lignes de chaque table contiguës, âges
# croissants et contigus par table ; (v) qx fini dans [0, 1], intensite
# identical() à -log1p(-qx) ; (vi) états de
# ETATS_TABLE_FINALE dans l'ordre des blocs ; avec fermeture, une seule
# ligne fin_de_table par table, la dernière, qx == 1, Inf à cette seule
# ligne ; sans fermeture, tout estimee ; (vii) lignes estimee identical() aux
# lignes de la table construite d'âge inférieur au premier âge fermé (clés,
# age, qx ; etat recopié dans etat_construite), etat_construite des autres
# lignes égal à l'état du producteur dans la plage, NA au-delà ; (viii) mêmes
# segments, dans le même ordre, que la table construite ; (ix) zone_fermee
# NULL sans fermeture, sinon une ligne par segment dans leur ordre ;
# intensite_analytique non NULL si et seulement si la fermeture est de
# Kannisto (K2 ou K1 ; #431, ADR 0020, annotation du 02/12/2026, (f)) :
# structure exacte (deux lignes par segment, ln_b puis c), forme, age_min et
# age_max égaux à x_r et omega de zone_fermee, valeur finie, c > 0 ; sorties
# à 2 + (intensite_analytique non NULL) lignes ; (x) sous Kannisto, qx de
# [x_r, omega) identical() à valeurs_kannisto() (module fermeture) sur les
# paramètres relus dans intensite_analytique. Rend TRUE, invisible.
# Second passage (ADR 0022, point 3.6, M802) : `combinaison` (resultat de
# l'étape table_unique) et `par_sexe` (valeur du premier passage, contrôlée)
# non NULL ; invariants (i), (iv), (v), (vi), (xi), (xii) inchangés ; (ii') cles =
# c("transition", segmentation sans "sexe") ; (iii') valeurs sans colonne sexe,
# etat_construite NA sur toute ligne ; (vii') clés, age, qx et etat
# identical() à combinaison$valeurs_combinees ; (viii') une table par
# combinaison des clés restantes, dans l'ordre de première apparition dans la
# table construite, premier âge celui des tables par sexe, dernier âge le plus
# grand omega sous une fermeture, le dernier âge de la plage sinon ; (ix')
# zone_fermee identical() à celle du premier passage, intensite_analytique
# NULL, sorties à deux lignes. L'exactitude de la combinaison n'est pas
# recalculée ici (tests de combiner_tables_sexe()).
controler_table_finale <- function(finale, construite, segmentation, fermee, ponderee, definition, combinaison = NULL,
                                   par_sexe = NULL) {
  hors <- function(i, quoi)
    stop(sprintf("controler_table_finale() : invariant (%s) : %s (erreur de programmation).", i, quoi), call. = FALSE)
  noms <- c("axes", "cles", "valeurs", "sorties", "intensite_analytique", "zone_fermee", "marge", "ponderation")
  if (!forme_exacte(finale, "list", "names") || !identical(names(finale), noms))
    hors("i", "liste nue aux huit noms attendus")
  if (!is.null(finale[["marge"]])) hors("xi", "marge non NULL avant l'\u00e9tape marge")
  po <- finale[["ponderation"]]
  if (is.null(po) == ponderee)
    hors("xii", if (ponderee) "ponderation NULL sous une recette pondérée"
                else "ponderation non NULL sous une recette non pondérée")
  if (ponderee && (!forme_exacte(po, "list", "names") ||
                   !identical(names(po), c("role", ELEMENTS_DEFINITION_MONTANT)) || !chaine_unique(po[["role"]]) ||
                   !(po[["role"]] %in% CATALOGUE_ROLES$role[CATALOGUE_ROLES$famille == "ponderation"])))
    hors("xii", "ponderation : liste nue (role, nature, date_mesure, reassurance), role de la famille ponderation")
  if (ponderee && !identical(po[ELEMENTS_DEFINITION_MONTANT], definition[ELEMENTS_DEFINITION_MONTANT]))
    hors("xii", "ponderation différente de la définition du montant du plan")
  if (!is.null(combinaison)) {
    restantes <- setdiff(segmentation, "sexe")
    if (!identical(finale[["axes"]], "age") || !identical(finale[["cles"]], c("transition", restantes)))
      hors("ii'", "axes ou cles de la table unique")
    v <- finale[["valeurs"]]
    tc <- construite$table
    colonnes <- c("transition", restantes, "age", "qx", "intensite", "etat", "etat_construite")
    if (!identical(class(v), "data.frame") || !all(names(attributes(v)) %in% c("names", "row.names", "class")) ||
        !identical(names(v), colonnes) || !nrow(v))
      hors("iii'", "data.frame nu, colonnes dans l'ordre (sans sexe), au moins une ligne")
    for (k in restantes)
      if (!identical(class(v[[k]]), class(tc[[k]])) || !identical(typeof(v[[k]]), typeof(tc[[k]])))
        hors("iii'", sprintf("clé « %s » de classe ou de type différent de la table construite", k))
    if (!forme_exacte(v$transition, "character") || !forme_exacte(v$age, "integer") ||
        !forme_exacte(v$qx, "double") || !forme_exacte(v$intensite, "double") || !forme_exacte(v$etat, "character") ||
        !forme_exacte(v$etat_construite, "character"))
      hors("iii'", "types des colonnes")
    if (any(vapply(v[setdiff(colonnes, "etat_construite")], anyNA, NA))) hors("iii'", "NA hors etat_construite")
    if (!all(is.na(v$etat_construite))) hors("iii'", "etat_construite non NA")
    cle_de <- function(d, k) if (length(k))
      do.call(paste, c(unname(lapply(d[k], as.character)), list(sep = "\r"))) else rep("", nrow(d))
    cle_v <- cle_de(v, restantes)
    segs <- unique(cle_v)
    if (is.unsorted(match(cle_v, segs))) hors("iv", "âges non croissants ou non contigus, ou table non contiguë")
    for (s in segs)
      if (any(diff(v$age[cle_v == s]) != 1L)) hors("iv", "âges non croissants ou non contigus, ou table non contiguë")
    if (!all(is.finite(v$qx)) || !all(v$qx >= 0 & v$qx <= 1)) hors("v", "qx fini dans [0, 1]")
    if (!identical(v$intensite, -log1p(-v$qx))) hors("v", "intensite différente de -log1p(-qx)")
    rang <- match(v$etat, ETATS_TABLE_FINALE)
    if (anyNA(rang)) hors("vi", "état hors de ETATS_TABLE_FINALE")
    for (s in segs) {
      l <- which(cle_v == s)
      if (is.unsorted(rang[l])) hors("vi", "états hors de l'ordre des blocs")
      fin <- l[v$etat[l] == "fin_de_table"]
      if (fermee && (length(fin) != 1L || fin != l[length(l)] || v$qx[fin] != 1))
        hors("vi", "une seule ligne fin_de_table, la dernière, à qx = 1, attendue par table")
    }
    if (fermee && !identical(which(is.infinite(v$intensite)), which(v$etat == "fin_de_table")))
      hors("vi", "Inf hors des lignes fin_de_table")
    if (!fermee && !all(v$etat == "estimee")) hors("vi", "état autre que estimee sans fermeture")
    vc <- combinaison$valeurs_combinees
    if (!is.data.frame(vc) || !all(c(restantes, "age", "qx", "etat") %in% names(vc)) ||
        !identical(lapply(v[c(restantes, "age", "qx", "etat")], identity),
                   lapply(vc[c(restantes, "age", "qx", "etat")], identity)))
      hors("vii'", "clés, âges, qx ou états différents des valeurs combinées de l'étape table_unique")
    if (!identical(segs, unique(cle_de(tc, restantes))))
      hors("viii'", "tables uniques différentes, ou dans un autre ordre, des modalités de la table construite")
    pv <- par_sexe$valeurs
    cle_p <- cle_de(pv, restantes)
    z <- par_sexe$zone_fermee
    for (s in segs) {
      a <- v$age[cle_v == s]
      ap <- pv$age[cle_p == s]
      fin <- if (fermee) max(z$age_fin_table[cle_de(z, restantes) == s]) else construite$plage_ages[2L]
      if (!length(ap) || a[1L] != min(ap) || a[length(a)] != fin)
        hors("viii'", "premier âge ou dernier âge de la table unique")
    }
    if (!identical(finale[["zone_fermee"]], z)) hors("ix'", "zone_fermee différente de celle des tables finales par sexe")
    if (!is.null(finale[["intensite_analytique"]])) hors("ix'", "intensite_analytique non NULL sous la table unique")
    so <- finale[["sorties"]]
    if (!is.data.frame(so) || nrow(so) != 2L || !identical(so$sortie, c("qx", "intensite")))
      hors("ix'", "sorties à 2 lignes (qx, intensite)")
    return(invisible(TRUE))
  }
  if (!identical(finale[["axes"]], "age") || !identical(finale[["cles"]], c("transition", segmentation)))
    hors("ii", "axes ou cles")
  v <- finale[["valeurs"]]
  tc <- construite$table
  colonnes <- c("transition", segmentation, "age", "qx", "intensite", "etat", "etat_construite")
  if (!identical(class(v), "data.frame") || !all(names(attributes(v)) %in% c("names", "row.names", "class")) ||
      !identical(names(v), colonnes) || !nrow(v))
    hors("iii", "data.frame nu, colonnes dans l'ordre, au moins une ligne")
  for (k in segmentation)
    if (!identical(class(v[[k]]), class(tc[[k]])) || !identical(typeof(v[[k]]), typeof(tc[[k]])))
      hors("iii", sprintf("clé « %s » de classe ou de type différent de la table construite", k))
  if (!forme_exacte(v$transition, "character") || !forme_exacte(v$age, "integer") ||
      !forme_exacte(v$qx, "double") || !forme_exacte(v$intensite, "double") || !forme_exacte(v$etat, "character") ||
      !forme_exacte(v$etat_construite, "character"))
    hors("iii", "types des colonnes")
  if (any(vapply(v[setdiff(colonnes, "etat_construite")], anyNA, NA))) hors("iii", "NA hors etat_construite")
  cle_de <- function(d) if (length(segmentation))
    do.call(paste, c(unname(lapply(d[segmentation], as.character)), list(sep = "\r"))) else rep("", nrow(d))
  cle_v <- cle_de(v)
  cle_c <- cle_de(tc)
  segs <- unique(cle_v)
  # Lignes de chaque table contiguës, tables dans l'ordre de première
  # apparition (leur ordre est comparé à celui de la table construite en
  # (viii)) : le rang de la table de chaque ligne ne décroît jamais.
  if (is.unsorted(match(cle_v, segs))) hors("iv", "âges non croissants ou non contigus, ou table non contiguë")
  for (s in segs)
    if (any(diff(v$age[cle_v == s]) != 1L)) hors("iv", "âges non croissants ou non contigus, ou table non contiguë")
  if (!all(is.finite(v$qx)) || !all(v$qx >= 0 & v$qx <= 1)) hors("v", "qx fini dans [0, 1]")
  if (!identical(v$intensite, -log1p(-v$qx))) hors("v", "intensite différente de -log1p(-qx)")
  rang <- match(v$etat, ETATS_TABLE_FINALE)
  if (anyNA(rang)) hors("vi", "état hors de ETATS_TABLE_FINALE")
  for (s in segs) {
    l <- which(cle_v == s)
    if (is.unsorted(rang[l])) hors("vi", "états hors de l'ordre des blocs")
    fin <- l[v$etat[l] == "fin_de_table"]
    if (fermee && (length(fin) != 1L || fin != l[length(l)] || v$qx[fin] != 1))
      hors("vi", "une seule ligne fin_de_table, la dernière, à qx = 1, attendue par table")
  }
  if (fermee && !identical(which(is.infinite(v$intensite)), which(v$etat == "fin_de_table")))
    hors("vi", "Inf hors des lignes fin_de_table")
  if (!fermee && !all(v$etat == "estimee")) hors("vi", "état autre que estimee sans fermeture")
  if (!identical(segs, unique(cle_c))) hors("viii", "segments différents de ceux de la table construite")
  pmax_ <- construite$plage_ages[2L]
  for (s in segs) {
    l <- which(cle_v == s)
    lc <- which(cle_c == s)
    est <- l[v$etat[l] == "estimee"]
    autres <- setdiff(l, est)
    debut <- if (length(autres)) v$age[autres[1L]] else Inf
    ec <- lc[tc$age[lc] < debut]
    if (!identical(lapply(v[est, c(segmentation, "age", "qx"), drop = FALSE], identity),
                   lapply(tc[ec, c(segmentation, "age", "qx"), drop = FALSE], identity)) ||
        !identical(v$etat_construite[est], tc$etat[ec]))
      hors("vii", "lignes estimee différentes de la table construite")
    attendu <- tc$etat[lc][match(v$age[autres], tc$age[lc])]
    if (!identical(v$etat_construite[autres], attendu) || any(is.na(attendu) != (v$age[autres] > pmax_)))
      hors("vii", "etat_construite des lignes fermées")
  }
  z <- finale[["zone_fermee"]]
  if (!fermee && !is.null(z)) hors("ix", "zone_fermee non NULL sans fermeture")
  if (fermee && (!is.data.frame(z) || nrow(z) != length(segs) || !identical(cle_de(z), segs)))
    hors("ix", "zone_fermee : une ligne par segment, dans leur ordre")
  kannisto <- fermee && length(z$methode) && all(z$methode %in% METHODES_KANNISTO)
  ia <- finale[["intensite_analytique"]]
  so <- finale[["sorties"]]
  noms_sorties <- c("qx", "intensite", if (kannisto) "intensite_analytique")
  if (!is.data.frame(so) || nrow(so) != length(noms_sorties) || !identical(so$sortie, noms_sorties))
    hors("ix", sprintf("sorties à %d lignes (%s)", length(noms_sorties), paste(noms_sorties, collapse = ", ")))
  if (!kannisto && !is.null(ia)) hors("ix", "intensite_analytique non NULL hors fermeture de Kannisto")
  if (kannisto) {
    n <- length(segs)
    i2 <- rep(seq_len(n), each = 2L)
    if (!identical(class(ia), "data.frame") || !all(names(attributes(ia)) %in% c("names", "row.names", "class")) ||
        !identical(names(ia), c("transition", segmentation, "forme", "age_min", "age_max", "parametre", "valeur")) ||
        nrow(ia) != 2L * n || !identical(cle_de(ia), segs[i2]) || !identical(ia$transition, v$transition[seq_len(2L * n)]) ||
        !identical(ia$forme, rep("kannisto", 2L * n)) || !identical(ia$parametre, rep(c("ln_b", "c"), n)) ||
        !identical(ia$age_min, as.integer(z$age_raccordement[i2])) || !identical(ia$age_max, as.integer(z$age_fin_table[i2])) ||
        !forme_exacte(ia$valeur, "double") || !all(is.finite(ia$valeur)) || !all(ia$valeur[ia$parametre == "c"] > 0))
      hors("ix", "intensite_analytique : structure, forme, bornes d'âge, valeurs finies, c > 0")
    # (x) : q de [x_r, omega) recalculé depuis les paramètres relus.
    for (i in seq_len(n)) {
      l <- which(cle_v == segs[i] & v$age >= ia$age_min[2L * i] & v$age < ia$age_max[2L * i])
      q <- tryCatch(valeurs_kannisto(ia$valeur[2L * i - 1L], ia$valeur[2L * i], v$age[l], methode = z$methode[i]),
                    refus_tablexp = function(r) NULL)
      if (!identical(v$qx[l], q) || length(l) != ia$age_max[2L * i] - ia$age_min[2L * i])
        hors("x", "qx de la zone fermée différent du recalcul depuis intensite_analytique")
    }
  }
  invisible(TRUE)
}

# Contrôle propre de la table après marge (ADR 0024, point 4.2 ; #530),
# appelé par executer_etape() juste après le troisième passage de
# table_finale(), avant tout lecteur : `apres` : valeur rendue ; `avant` :
# table avant marge (x$table avant l'étape marge, déjà contrôlée par
# controler_table_finale()) ; `marge` : resultat de l'étape marge ;
# `ponderee` : recette$ponderation_montants. Toute
# violation est une erreur de programmation préfixée (stop(), jamais
# refuser()), dans l'ordre des invariants : (m-i) liste nue, seul attribut
# names, huit noms dans l'ordre ; (m-ii) axes et cles identical() à ceux
# d'avant ; (m-iii) valeurs : data.frame nu, mêmes colonnes et types ; clés,
# age, etat et etat_construite identical() à ceux d'avant ; (m-iv) qx fini
# dans [0, 1] et identical() à qx_apres de marge$valeurs_marge (mêmes clés,
# mêmes âges, même ordre), intensite identical() à -log1p(-qx) ; (m-v)
# qx_avant de marge$valeurs_marge identical() au qx d'avant ; (m-vi) q = 1
# conservé : toute ligne où avant vaut 1 vaut 1 ; ailleurs, qx ne vaut 1
# qu'aux âges à l'état de marge plafonnee ou arrondie_un ; (m-vii) élément
# marge : data.frame nu, une ligne par table dans l'ordre de valeurs, clés
# uniques, identical() aux colonnes de même nom de marge$tables ; (m-viii)
# marge neutre (tous les facteurs à 1) : les six premiers éléments
# identical() à ceux d'avant ; sinon intensite_analytique NULL, sorties à
# deux lignes (qx, intensite), zone_fermee identical() à celle d'avant ;
# (m-ix) ponderation non NULL si et seulement si `ponderee`, et identical() à
# celle d'avant, dont la forme est contrôlée par controler_table_finale()
# (ADR 0024, annotation du 24/12/2026 ; #632).
# L'exactitude de la transformation n'est pas recalculée ici (tests de
# appliquer_marge() ; précédent : ADR 0022, point 3.6). Rend TRUE, invisible.
controler_table_apres_marge <- function(apres, avant, marge, ponderee) {
  hors <- function(i, quoi)
    stop(sprintf("controler_table_apres_marge() : invariant (%s) : %s (erreur de programmation).", i, quoi),
         call. = FALSE)
  noms <- c("axes", "cles", "valeurs", "sorties", "intensite_analytique", "zone_fermee", "marge", "ponderation")
  if (!forme_exacte(apres, "list", "names") || !identical(names(apres), noms))
    hors("m-i", "liste nue aux huit noms attendus")
  if (!identical(apres[["axes"]], avant[["axes"]]) || !identical(apres[["cles"]], avant[["cles"]]))
    hors("m-ii", "axes ou cles diff\u00e9rents de ceux de la table avant marge")
  cles <- avant[["cles"]]
  v <- apres[["valeurs"]]; va <- avant[["valeurs"]]
  if (!identical(class(v), "data.frame") || !all(names(attributes(v)) %in% c("names", "row.names", "class")) ||
      !identical(names(v), names(va)) || !identical(vapply(v, typeof, ""), vapply(va, typeof, "")) ||
      !identical(lapply(v, class), lapply(va, class)) || nrow(v) != nrow(va))
    hors("m-iii", "valeurs : data.frame nu, m\u00eames colonnes, types et lignes que la table avant marge")
  fixes <- c(cles, "age", "etat", "etat_construite")
  if (!identical(lapply(v[fixes], identity), lapply(va[fixes], identity)))
    hors("m-iii", "cl\u00e9s, \u00e2ges, etat ou etat_construite diff\u00e9rents de ceux de la table avant marge")
  vm <- marge[["valeurs_marge"]]
  if (!is.data.frame(vm) || !all(c(cles, "age", "qx_avant", "qx_apres", "etat_marge") %in% names(vm)) ||
      !identical(lapply(vm[c(cles, "age")], identity), lapply(v[c(cles, "age")], identity)))
    hors("m-iv", "valeurs_marge aux cl\u00e9s ou aux \u00e2ges diff\u00e9rents de ceux de valeurs")
  if (!forme_exacte(v$qx, "double") || !all(is.finite(v$qx)) || !all(v$qx >= 0 & v$qx <= 1) ||
      !identical(v$qx, vm$qx_apres))
    hors("m-iv", "qx hors de [0, 1] ou diff\u00e9rent de qx_apres de valeurs_marge")
  if (!identical(v$intensite, -log1p(-v$qx))) hors("m-iv", "intensite diff\u00e9rente de -log1p(-qx)")
  if (!identical(vm$qx_avant, va$qx)) hors("m-v", "qx_avant de valeurs_marge diff\u00e9rent du qx de la table avant marge")
  un_avant <- va$qx == 1
  if (any(v$qx[un_avant] != 1)) hors("m-vi", "q = 1 de la table avant marge non conserv\u00e9")
  portes <- vm$etat_marge %in% c(ETATS_MARGE[["plafonnee"]], ETATS_MARGE[["arrondie_un"]])
  if (any(v$qx == 1 & !un_avant & !portes))
    hors("m-vi", "qx = 1 hors des \u00e2ges \u00e0 1 avant marge et des \u00e9tats plafonnee et arrondie_un")
  el <- apres[["marge"]]
  tb <- marge[["tables"]]
  cle_de <- function(d) do.call(paste, c(unname(lapply(d[cles], as.character)), list(sep = "\r")))
  colonnes <- c(cles, COLONNES_ELEMENT_MARGE)
  if (!identical(class(el), "data.frame") || !all(names(attributes(el)) %in% c("names", "row.names", "class")) ||
      !identical(names(el), colonnes) || !is.data.frame(tb) || !all(colonnes %in% names(tb)) ||
      !identical(cle_de(el), unique(cle_de(v))) || anyDuplicated(el[cle_naturelle_marge("marge", cles)]) ||
      !identical(lapply(el, identity), lapply(tb[colonnes], identity)))
    hors("m-vii", "\u00e9l\u00e9ment marge : data.frame nu, une ligne par table dans l'ordre de valeurs, cl\u00e9s uniques, \u00e9gal \u00e0 marge$tables")
  if (all(tb$facteur_marge == 1)) {
    if (!identical(apres[noms[1:6]], avant[noms[1:6]]))
      hors("m-viii", "marge neutre : six premiers \u00e9l\u00e9ments diff\u00e9rents de ceux de la table avant marge")
  } else {
    so <- apres[["sorties"]]
    if (!is.null(apres[["intensite_analytique"]]) || !is.data.frame(so) || nrow(so) != 2L ||
        !identical(so$sortie, c("qx", "intensite")) || !identical(apres[["zone_fermee"]], avant[["zone_fermee"]]))
      hors("m-viii", "intensite_analytique non NULL, sorties autres que (qx, intensite) ou zone_fermee chang\u00e9e")
  }
  if (is.null(apres[["ponderation"]]) == ponderee || !identical(apres[["ponderation"]], avant[["ponderation"]]))
    hors("m-ix", "ponderation non conforme \u00e0 la recette ou diff\u00e9rente de celle de la table avant marge")
  invisible(TRUE)
}

# Exécution d'une étape du plan (ADR 0028, point 2.1 ; #643) : corps unique de
# la boucle de construire_table(). `nom` : nom de l'étape ; `etat` : liste nue,
# décrite ci-dessous ; rend l'état suivant, de mêmes noms. L'état porte tout ce
# que l'étape lit : aucune valeur n'est prise ailleurs que dans `nom` et
# `etat`. Aucun calcul : appel de la fonction d'étape, rangement de son triplet,
# assemblage de la table finale par table_finale() et contrôles des contrats.
# Les valeurs sont relues sous les noms des variables de construire_table()
# d'avant #643 : l'appel porté par une erreur ou un avertissement de R levé
# dans une fonction d'étape (conditionCall()) s'écrit comme avant.
# Éléments que l'étape lit sans les changer :
#   donnees, roles : arguments de construire_table() ;
#   plan           : plan canonique (controler_entrees()) ;
#   entrees        : valeur de controler_entrees() (p, recette, conv, tables,
#                    identités de la fiche) ;
#   ponderation_x  : élément `ponderation` de x$table (ADR 0027, annotation du
#                    24/12/2026, (f) ; #632), passé aux trois appels de
#                    table_finale() ; NULL sans pondération.
# Éléments mis à jour (vides avant toute étape : etat_vide()) :
#   etapes, avertissements : triplets des étapes exécutées, dans l'ordre ;
#                    avertissements réunis ;
#   construite     : table construite de l'étape productrice exécutée (ADR
#                    0017, point 1.5 ; `lissage` ou `positionnement`), contrat
#                    contrôlé ; lue par l'étape validation sous la relation
#                    lissee (#224), en valeur ;
#   finale, table_x, unique_x, combinaison_x, avant_x : table finale (ADR
#                    0020, points 1.2 et 2.2), voir ci-dessous ;
#   fenetres, contributions, repliques : transmissions entre étapes hors de
#                    l'objet (#38 ; ADR 0028, point 4.5 et annotation du
#                    28/12/2026, (a)), voir en fin de fonction.
# Table finale (ADR 0020, points 1.2 et 2.2) : assemblée par un premier
# appel de table_finale() (module fermeture) dès qu'elle est déterminée, juste après
# l'étape fermeture si elle est au plan, sinon juste après l'étape
# productrice ; NULL sans étape productrice ; contrat contrôlé
# (controler_table_finale()) ; passée en valeur à coherence_regularite sous
# une fermeture (nature finale, point 9).
# Sous la voie A de la table unique (ADR 0022, points 3.1 à 3.4, M802) :
# `finale` reste la valeur de ce premier passage (tables finales par sexe),
# passée en valeur à l'étape table_unique et à coherence_regularite ; un
# second appel de table_finale(), juste après l'étape table_unique et si son
# resultat porte des valeurs combinées (propriété du résultat, aucune valeur
# de voie testée), assemble la table unique, rangée dans x$table
# (`table_x`). Sans second passage, x$table est `finale`. La table unique
# du second passage (`unique_x`, NULL sans second passage) est passée en
# valeur à coherence_regularite (nature unique, ADR 0022, points 7.1 et
# 7.2 ; #492). Sous la voie B (population regroupée, #491 ; point 3.7),
# le resultat de l'étape ne porte pas de valeurs combinées : aucun second
# passage, x$table est `finale`.
# Sous l'étape marge (ADR 0024, point 3.3 ; #530) : l'étape reçoit en
# valeur `table_x` (table avant marge, déterminée par les étapes qui la
# précèdent) ; un troisième appel de table_finale(), juste après l'étape et
# si son resultat porte des valeurs après marge (propriété du résultat,
# aucun nom d'étape testé), assemble la table après marge, rangée dans
# x$table et contrôlée par controler_table_apres_marge() ; `combinaison_x`
# est le resultat de table_unique passé au second passage (NULL sinon),
# repassé au troisième pour la table avant marge. `finale` et `unique_x`
# restent les tables avant marge (coherence_regularite, ADR 0024, point 1.6).
# La table avant marge (`avant_x`, NULL sans troisième passage) est
# conservée et passée en valeur avec x$table à coherence_regularite (nature
# apres_marge, #540 ; ADR 0024, annotation du 13/12/2026 (cinquième), (b)),
# dès que x$table porte un élément marge non NULL (propriété de la table,
# marge neutre comprise ; aucun nom d'étape testé).
# L'état est une liste de références : le former, le relire ou le rendre ne
# copie aucun des objets qu'il porte.
executer_etape <- function(nom, etat) {
  donnees <- etat[["donnees"]]
  roles <- etat[["roles"]]
  plan <- etat[["plan"]]
  entrees <- etat[["entrees"]]
  ponderation_x <- etat[["ponderation_x"]]
  etapes <- etat[["etapes"]]
  avertissements <- etat[["avertissements"]]
  construite <- etat[["construite"]]
  finale <- etat[["finale"]]
  table_x <- etat[["table_x"]]
  unique_x <- etat[["unique_x"]]
  combinaison_x <- etat[["combinaison_x"]]
  avant_x <- etat[["avant_x"]]
  fenetres <- etat[["fenetres"]]
  contributions <- etat[["contributions"]]
  repliques <- etat[["repliques"]]
  p <- entrees$p
  recette <- entrees$recette
  conv <- entrees$conv
  table_validation <- entrees$tables[["validation"]]
  etapes_plan <- plan[["etapes"]]
  fermee <- "fermeture" %in% names(etapes_plan)
  quantile_marge <- marge_par_quantile(etapes_plan[["marge"]][["echelle"]])
  pe <- etapes_plan[[nom]]
  r <- switch(nom,
    donnees = preparer_donnees(donnees, roles, p = p, segmentation = plan[["segmentation"]],
                               exclusions = pe[["exclusions"]], recette = recette,
                               sexe_table_unique = voie_population_regroupee(etapes_plan[["table_unique"]])),
    exposition = calculer_exposition(etapes[["donnees"]][["resultat"]][["observations"]], p = p,
                                     segmentation = plan[["segmentation"]], recette = recette, conv = conv,
                                     par_annee = pe[["par_annee"]],
                                     entree_entre_inventaires = pe[["entree_entre_inventaires"]],
                                     paliers = etapes[["donnees"]][["resultat"]][["paliers"]],
                                     contributions = "incertitude" %in% names(etapes_plan)),
    brut = calculer_taux_bruts(etapes[["exposition"]][["resultat"]][["exposition"]],
                               segmentation = plan[["segmentation"]],
                               par_annee = etapes[["exposition"]][["parametres"]][["par_annee"]],
                               convention = etapes[["exposition"]][["parametres"]][["convention"]][["retenue"]],
                               unite_exposition = etapes[["exposition"]][["parametres"]][["unite_exposition"]],
                               estimateurs = pe[["estimateurs"]], niveau = pe[["niveau"]], recette = recette,
                               observations = fenetres, p = p,
                               parametres_exposition = etapes[["exposition"]][["parametres"]]),
    lissage = calculer_lissage(etapes[["exposition"]][["resultat"]][["exposition"]],
                               brut = etapes[["brut"]][["resultat"]], segmentation = plan[["segmentation"]],
                               convention = etapes[["exposition"]][["parametres"]][["convention"]][["retenue"]],
                               methode = pe[["methode"]], plage_ages = pe[["plage_ages"]],
                               ordre_difference = pe[["ordre_difference"]], critere_lissage = pe[["critere_lissage"]],
                               ponderation = pe[["ponderation"]], niveau = pe[["niveau"]],
                               parametre_lissage = pe[["parametre_lissage"]],
                               intervalle_lissage = pe[["intervalle_lissage"]],
                               etat_de = p$transition$etat_de),
    positionnement = calculer_positionnement(etapes[["exposition"]][["resultat"]][["exposition"]],
                                             segmentation = plan[["segmentation"]],
                                             par_annee = etapes[["exposition"]][["parametres"]][["par_annee"]],
                                             convention = etapes[["exposition"]][["parametres"]][["convention"]][["retenue"]],
                                             table = entrees$tables[["positionnement"]],
                                             table_reference = pe[["table_reference"]], methode = pe[["methode"]],
                                             plage_ages = pe[["plage_ages"]], niveau = pe[["niveau"]],
                                             etat_de = p$transition$etat_de, recette = recette),
    fermeture = calculer_fermeture(construite$table, construite$plage_ages,
                                   etapes[["exposition"]][["resultat"]][["exposition"]],
                                   segmentation = plan[["segmentation"]], methode = pe[["methode"]],
                                   niveau = pe[["niveau"]], cle_sexe = pe[["cle_sexe"]],
                                   cle_segment = pe[["cle_segment"]], age_raccordement = pe[["age_raccordement"]],
                                   age_fin_table = pe[["age_fin_table"]],
                                   provenance_age_fin_table = pe[["provenance_age_fin_table"]],
                                   age_min_ajustement = pe[["age_min_ajustement"]],
                                   age_max_ajustement = pe[["age_max_ajustement"]],
                                   ages_sensibilite = pe[["ages_sensibilite"]],
                                   taux_techniques = pe[["taux_techniques"]],
                                   convention_paiement = pe[["convention_paiement"]],
                                   variantes_age_fin_table = pe[["variantes_age_fin_table"]],
                                   variante_methode = pe[["variante_methode"]],
                                   variante_age_raccordement = pe[["variante_age_raccordement"]],
                                   variante_age_fin_table = pe[["variante_age_fin_table"]],
                                   variante_age_min_ajustement = pe[["variante_age_min_ajustement"]],
                                   variante_age_max_ajustement = pe[["variante_age_max_ajustement"]],
                                   age_terminal = pe[["age_terminal"]], force_terminale = pe[["force_terminale"]],
                                   provenance_force_terminale = pe[["provenance_force_terminale"]],
                                   decalage_debut_fenetre_pente = pe[["decalage_debut_fenetre_pente"]],
                                   decalage_fin_fenetre_pente = pe[["decalage_fin_fenetre_pente"]],
                                   variante_age_terminal = pe[["variante_age_terminal"]],
                                   variante_force_terminale = pe[["variante_force_terminale"]],
                                   variante_decalage_debut_fenetre_pente = pe[["variante_decalage_debut_fenetre_pente"]],
                                   variante_decalage_fin_fenetre_pente = pe[["variante_decalage_fin_fenetre_pente"]],
                                   recette = recette),
    table_unique = calculer_table_unique(finale, etapes[["exposition"]][["resultat"]][["exposition"]],
                                         segmentation = plan[["segmentation"]], voie = pe[["voie"]],
                                         cle_segment = pe[["cle_segment"]], poids_hommes = pe[["poids_hommes"]],
                                         provenance_poids_hommes = pe[["provenance_poids_hommes"]],
                                         age_depart = pe[["age_depart"]], effectif_depart = pe[["effectif_depart"]],
                                         arrondi = pe[["arrondi"]], niveau = pe[["niveau"]],
                                         observations = etapes[["donnees"]][["resultat"]][["observations"]], p = p,
                                         recette = recette, conv = conv,
                                         par_annee = etapes_plan[["exposition"]][["par_annee"]],
                                         entree_entre_inventaires = etapes_plan[["exposition"]][["entree_entre_inventaires"]],
                                         role_sexe = "sexe" %in% names(roles),
                                         effet_structure = pe[["effet_structure"]],
                                         structure_cle_segment = pe[["structure_cle_segment"]],
                                         structure_age = pe[["structure_age"]],
                                         structure_effectif_hommes = pe[["structure_effectif_hommes"]],
                                         structure_effectif_femmes = pe[["structure_effectif_femmes"]],
                                         structure_provenance = pe[["structure_provenance"]],
                                         structure_taux = pe[["structure_taux"]],
                                         structure_convention_paiement = pe[["structure_convention_paiement"]]),
    # `incertitude` (#643 ; ADR 0028, points 2.2 et 9.3) : table avant marge en
    # valeur (table_x) ; de la construction, les seules valeurs que l'étape lit ;
    # la chaîne, en argument de type fonction ; réplications utiles rendues sous
    # une marge par quantile seulement (#531).
    incertitude = calculer_incertitude(table_x, replications = pe[["replications"]], niveau = pe[["niveau"]],
                                       graine = plan[["graine"]], unite_tiree = contributions$unite_tiree,
                                       population = denombrer_unites(contributions),
                                       critere_lissage = etapes_plan[["lissage"]][["critere_lissage"]],
                                       segments_lissage = etapes[["lissage"]][["resultat"]][["segments"]],
                                       rejouer = chaine_replication(etat), repliques = quantile_marge),
    # `marge` (#530 ; ADR 0024, point 1.5) : x$table avant marge en valeur
    # (table_x), paramètres du plan et usage déclaré (point 6.2) ; sous une marge
    # par quantile, réplications utiles et leur bilan, en valeur (#531).
    marge = calculer_marge(table_x, echelle = pe[["echelle"]], cle_sexe = pe[["cle_sexe"]],
                           cle_segment = pe[["cle_segment"]], facteur = pe[["facteur"]],
                           provenance_facteur = pe[["provenance_facteur"]], taux_techniques = pe[["taux_techniques"]],
                           convention_paiement = pe[["convention_paiement"]],
                           usage_declare = plan[["validite_usage"]][["usage_declare"]],
                           quantile_niveau = pe[["quantile_niveau"]], quantile_risque = pe[["quantile_risque"]],
                           quantile_age = pe[["quantile_age"]], quantile_duree = pe[["quantile_duree"]],
                           quantile_taux = pe[["quantile_taux"]],
                           critere_lissage = etapes_plan[["lissage"]][["critere_lissage"]], repliques = repliques,
                           bilan = if (quantile_marge) etapes[["incertitude"]][["resultat"]][["replications"]]),
    homogeneite = calculer_homogeneite(etapes[["exposition"]][["resultat"]][["exposition"]],
                                       segmentation = plan[["segmentation"]],
                                       par_annee = etapes[["exposition"]][["parametres"]][["par_annee"]],
                                       convention = etapes[["exposition"]][["parametres"]][["convention"]][["retenue"]],
                                       plage_ages = pe[["plage_ages"]], tranches_age = pe[["tranches_age"]],
                                       replications = pe[["replications"]], graine = plan[["graine"]],
                                       etat_de = p$transition$etat_de),
    coherence_regularite = calculer_coherence_regularite(construite = construite$table,
                                                         tables = entrees$tables[["coherence_regularite"]],
                                                         segmentation = plan[["segmentation"]],
                                                         plage_ages = pe[["plage_ages"]], ordres = pe[["ordres"]],
                                                         ordre_variable = pe[["ordre_variable"]],
                                                         ordre_superieur = pe[["ordre_superieur"]],
                                                         ordre_inferieur = pe[["ordre_inferieur"]],
                                                         convention = etapes[["exposition"]][["parametres"]][["convention"]][["retenue"]],
                                                         finale = if (fermee) finale, unique = unique_x,
                                                         marge_tables = if (!is.null(table_x[["marge"]]))
                                                           list(avant = avant_x, apres = table_x)),
    validation = calculer_validation(etapes[["exposition"]][["resultat"]][["exposition"]],
                                     segmentation = plan[["segmentation"]],
                                     par_annee = etapes[["exposition"]][["parametres"]][["par_annee"]],
                                     convention = etapes[["exposition"]][["parametres"]][["convention"]][["retenue"]],
                                     table = table_validation, table_reference = pe[["table_reference"]],
                                     relation_table = pe[["relation_table"]], plage_ages = pe[["plage_ages"]],
                                     tranches_age = pe[["tranches_age"]], niveau = pe[["niveau"]],
                                     replications = pe[["replications"]], graine = plan[["graine"]],
                                     positionnement = etapes[["positionnement"]],
                                     construite = construite$table, ddl_effectifs = construite$ddl_effectifs,
                                     etat_de = p$transition$etat_de, recette = recette),
    importance_exclusions = calculer_importance_exclusions(donnees, roles, etapes[["donnees"]],
                                                           etapes[["exposition"]], etapes[["validation"]],
                                                           table = table_validation, p = p,
                                                           recette = recette, conv = conv,
                                                           segmentation = plan[["segmentation"]],
                                                           niveau = pe[["niveau"]]),
    # `comparaison` (#524 ; ADR 0023, point 1.3) : x$table en valeur
    # (table_x, déterminée par les étapes qui la précèdent), tables et
    # décalages contrôlés avant toute étape, identités de la fiche.
    comparaison = calculer_comparaison(table_x, entrees$tables[["comparaison"]], entrees$tables[["decalages"]],
                                       entrees$tables_fiche, entrees$decalages_fiche, pe,
                                       etapes[["exposition"]][["parametres"]][["convention"]][["retenue"]]),
    stop(sprintf("construire_table() : étape « %s » sans fonction d'étape (erreur de programmation).", nom),
         call. = FALSE))
  etapes[[nom]] <- r[c("parametres", "resultat", "diagnostics")]
  if (!is.na(ETAPES$table_construite[match(nom, ETAPES$etape)]))
    construite <- table_construite(etapes, plan[["segmentation"]], nom)
  if ((fermee && nom == "fermeture") || (!fermee && !is.na(ETAPES$table_construite[match(nom, ETAPES$etape)]))) {
    finale <- table_finale(construite$table, construite$plage_ages, if (fermee) etapes[["fermeture"]][["resultat"]],
                           etapes[["donnees"]][["parametres"]][["transition"]], plan[["segmentation"]],
                           ponderation = ponderation_x)
    controler_table_finale(finale, construite, plan[["segmentation"]], fermee, recette$ponderation_montants,
                           plan[["definition_montant"]])
    table_x <- finale
  }
  if (!is.null(etapes[[nom]][["resultat"]][["valeurs_combinees"]])) {
    table_x <- table_finale(construite$table, construite$plage_ages, if (fermee) etapes[["fermeture"]][["resultat"]],
                            etapes[["donnees"]][["parametres"]][["transition"]], plan[["segmentation"]],
                            combinaison = etapes[[nom]][["resultat"]], ponderation = ponderation_x)
    controler_table_finale(table_x, construite, plan[["segmentation"]], fermee, recette$ponderation_montants,
                           plan[["definition_montant"]], combinaison = etapes[[nom]][["resultat"]], par_sexe = finale)
    unique_x <- table_x
    combinaison_x <- etapes[[nom]][["resultat"]]
  }
  if (!is.null(etapes[[nom]][["resultat"]][["valeurs_marge"]])) {
    avant_x <- table_x
    table_x <- table_finale(construite$table, construite$plage_ages, if (fermee) etapes[["fermeture"]][["resultat"]],
                            etapes[["donnees"]][["parametres"]][["transition"]], plan[["segmentation"]],
                            combinaison = combinaison_x, marge = etapes[[nom]][["resultat"]],
                            ponderation = ponderation_x)
    controler_table_apres_marge(table_x, avant_x, etapes[[nom]][["resultat"]], recette$ponderation_montants)
  }
  # Transmission entre étapes hors de l'objet (#38) : fenêtres des
  # observations rendues par `exposition` (préalable de `brut`, contrôlé
  # par valider_plan()), passées à `brut` (argument observations, évalué
  # pour Kaplan-Meier seulement) puis libérées ; ni dans etapes, ni dans
  # la fiche. Conservées seulement si le plan retient Kaplan-Meier ; le
  # résultat r de la fonction d'étape, qui les porte aussi, est libéré au
  # retour.
  if (nom == "exposition")
    fenetres <- if ("kaplan_meier" %in% etapes_plan[["brut"]][["estimateurs"]]) r[["fenetres"]]
  if (nom == "brut") fenetres <- NULL
  # De même, contributions à la table d'exposition (ADR 0028, point 4.5) :
  # rendues par `exposition` si l'étape incertitude est au plan (NULL sinon),
  # gardées jusqu'à elle, puis libérées.
  if (nom == "exposition") contributions <- r[["contributions"]]
  if (nom == "incertitude") contributions <- NULL
  # De même, réplications utiles (ADR 0028, annotation du 28/12/2026, (a) ;
  # #531) : rendues par `incertitude` sous une marge par quantile (NULL sinon),
  # passées à `marge`, puis libérées.
  if (nom == "incertitude") repliques <- r[["repliques"]]
  if (nom == "marge") repliques <- NULL
  avertissements <- rbind(avertissements, r$avertissements)
  # list() garde un élément NULL (etat[["x"]] <- NULL le retirerait).
  etat[c("etapes", "avertissements", "construite", "finale", "table_x", "unique_x", "combinaison_x", "avant_x",
         "fenetres", "contributions", "repliques")] <-
    list(etapes, avertissements, construite, finale, table_x, unique_x, combinaison_x, avant_x, fenetres, contributions,
         repliques)
  etat
}

# Éléments de l'état mis à jour par executer_etape(), vides : état d'avant toute
# étape. Seule définition, pour la construction et pour chaque réplication.
etat_vide <- function()
  list(etapes = list(), avertissements = avertissements_vides(), construite = NULL, finale = NULL, table_x = NULL,
       unique_x = NULL, combinaison_x = NULL, avant_x = NULL, fenetres = NULL, contributions = NULL, repliques = NULL)

# --- réplications de la table avant marge (étape incertitude ; ADR 0028, point 3 ; #643)

# Paramètres de restitution des étapes de la chaîne et leur valeur neutre, déjà
# admise au plan (ADR 0028, point 3.2) : une réplication ne calcule pas ce qui ne
# détermine pas la table, et le refus d'une variante n'y est pas compté.
# L'estimateur brut (ESTIMATEUR_LISSAGE, module lissage) et l'étape table_unique
# sous la population regroupée sont réglés par plan_replication(). Le classement
# de tous les paramètres de ces étapes est contrôlé par
# tests/unitaires/test_incertitude.R.
RESTITUTIONS_NEUTRES <- list(
  fermeture = list(variantes_age_fin_table = numeric(0), variante_methode = "aucune"),
  table_unique = list(effet_structure = "aucune"))

# Plan de réplication (ADR 0028, points 3.1 et 3.2), dérivé du plan canonique
# `plan` : ses étapes jusqu'à la table avant marge, `brut` seulement si `lissage`
# est au plan et sous le seul estimateur que lit sa méthode, `table_unique`
# seulement si elle combine des tables (sous la population regroupée elle ne
# détermine pas la table) ; paramètres de RESTITUTIONS_NEUTRES à leur valeur
# neutre, et les paramètres sans objet sous cette valeur retirés (ADR 0017,
# règle 3.3). Les autres champs et paramètres sont ceux du plan.
plan_replication <- function(plan) {
  etapes <- plan[["etapes"]]
  lissee <- "lissage" %in% names(etapes)
  etapes <- etapes[names(etapes) %in%
                     c("donnees", "exposition", if (lissee) "brut", "lissage", "positionnement", "fermeture",
                       if (!voie_population_regroupee(etapes[["table_unique"]])) "table_unique")]
  if (lissee) etapes[["brut"]][["estimateurs"]] <- ESTIMATEUR_LISSAGE[[etapes[["lissage"]][["methode"]]]]
  for (e in intersect(names(RESTITUTIONS_NEUTRES), names(etapes))) {
    catalogue <- PARAMETRES_ETAPES[[e]]
    for (q in names(RESTITUTIONS_NEUTRES[[e]])) {
      neutre <- RESTITUTIONS_NEUTRES[[e]][[q]]
      etapes[[e]][[q]] <- neutre
      sans_objet <- catalogue$parametre[catalogue$selon %in% q &
                                          !vapply(catalogue$valeurs, function(v) any(neutre %in% v), NA)]
      etapes[[e]] <- etapes[[e]][!(names(etapes[[e]]) %in% sans_objet)]
    }
  }
  plan[["etapes"]] <- etapes
  plan
}

# Chaîne de la table avant marge, prête à être rejouée (ADR 0028, points 2.1,
# 2.2 et 3.1). `etat` : état de la construction, contributions comprises. Rend
# une fonction d'un vecteur de poids (nombre de tirages de chaque unité tirée,
# integer), qui rend la table avant marge de la réplication, ou lève la
# condition d'une étape. Départ de chaque réplication : les étapes `donnees` et
# `exposition` de la construction, la table d'exposition étant resommée sous les
# poids, et tout le reste vide ; puis executer_etape() pour chaque étape
# suivante du plan de réplication. Diagnostics et avertissements sont jetés
# (point 3.4).
chaine_replication <- function(etat) {
  contributions <- etat[["contributions"]]
  deja <- c("donnees", "exposition")
  depart <- etat
  depart[["plan"]] <- plan_replication(etat[["plan"]])
  depart[names(etat_vide())] <- etat_vide()
  depart[["etapes"]] <- etat[["etapes"]][deja]
  a_rejouer <- setdiff(names(depart[["plan"]][["etapes"]]), deja)
  function(poids) {
    e <- depart
    colonnes <- sommer_contributions(contributions, poids)
    for (k in names(colonnes)) e[["etapes"]][["exposition"]][["resultat"]][["exposition"]][[k]] <- colonnes[[k]]
    for (nom in a_rejouer) e <- executer_etape(nom, e)
    e[["table_x"]]
  }
}

# Point d'entrée unique (ADR 0007, point 3.1).
#   donnees    : data.frame (le moteur ne lit pas de fichier) ;
#   roles      : vecteur de chaînes nommé rôle -> colonne ;
#   plan       : liste nommée (valider_plan()) ;
#   provenance : NULL (données construites en mémoire) ou list(fichier,
#                empreinte, algorithme) transmise par la couche de lecture :
#                trois vecteurs parallèles de longueur k >= 1, un élément
#                par fichier lu, dans l'ordre de la lecture (#181) ;
#   tables_reference : NULL, ou liste nommée par clé d'objets rendus par
#                table_reference(), chaque clé citée par un paramètre du plan
#                (ADR 0015, point 1 ; #73) ; identité de chaque table dans
#                fiche$tables_reference, aucune copie dans l'objet.
# Rend un objet de classe `construction` : table, etapes, avertissements,
# fiche, execution (seul champ qui change entre deux exécutions identiques).
construire_table <- function(donnees, roles, plan, provenance = NULL, tables_reference = NULL) {
  debut <- Sys.time()
  # Validation entière avant toute exécution (controler_entrees()) : plan,
  # rôles, recette et convention, provenance, tables de référence (1.3),
  # entrées des étapes qui lisent une table (7.3). Chaque contrôle s'exécute
  # ici une seule fois ; les fonctions d'étape reçoivent les valeurs validées
  # et n'en refont aucun (#22, #82).
  entrees <- controler_entrees(donnees, roles, plan, provenance, tables_reference)
  plan <- entrees$plan
  recette <- entrees$recette
  empreintes <- empreintes_construction(donnees, roles, provenance)

  # État initial, avant toute étape (éléments : executer_etape()).
  etat <- c(list(donnees = donnees, roles = roles, plan = plan, entrees = entrees,
                 ponderation_x = element_ponderation(roles, plan[["definition_montant"]])),
            etat_vide())
  for (nom in names(plan[["etapes"]])) etat <- executer_etape(nom, etat)
  etapes <- etat[["etapes"]]
  table_x <- etat[["table_x"]]
  avertissements <- etat[["avertissements"]]
  rownames(avertissements) <- NULL

  x <- structure(
    list(table = table_x, etapes = etapes, avertissements = avertissements,
         fiche = assembler_fiche(roles, plan, recette, etapes, avertissements, empreintes, provenance,
                                 entrees$tables_fiche, cles_table = table_x$cles,
                                 decalages_age = entrees$decalages_fiche,
                                 # Présence d'une zone fermée dans x$table
                                 # (NULL sans table finale : FALSE), pour le
                                 # seul drapeau de #541 (fiche_validite_usage()).
                                 zone_fermee = !is.null(table_x[["zone_fermee"]]))),
    class = "construction")
  # Empreinte du résultat sur l'objet assemblé, avant execution, hors de son
  # périmètre (ADR 0011, point 11.1 ; #67).
  x$fiche$empreintes$resultat <- empreinte_resultat(x)
  x$execution <- informations_execution(debut)
  x
}

# --- suivi d'expérience (E2.18 ; ADR 0029 ; #658) --------------------------------
#
# Second point d'entrée, de même forme que construire_table(), qu'il n'appelle
# pas et dont il ne change rien. Orchestration seule : le calcul est dans le module
# validation, le contrôle de la construction suivie et la fiche dans le module
# rapport, le contrôle du bloc `declarations` dans le module donnees.

# Champs de premier niveau du plan de suivi, dans l'ordre canonique (ADR 0029,
# point 9.1). CHAMPS_OBSERVATION_SUIVI : ceux d'un plan de construction, de mêmes
# règles, passés tels quels à controler_plan_roles() (plan_observation()).
# `inventaires` et `graine` sont conditionnels.
CHAMPS_OBSERVATION_SUIVI <- c("transition", "periode", "delai_declaration", "inventaires", "segmentation", "etapes")
CHAMPS_PLAN_SUIVI <- c(CHAMPS_OBSERVATION_SUIVI, "graine", "suivi", "declarations")
CHAMPS_CONDITIONNELS_SUIVI <- c("inventaires", "graine")
ETAPES_SUIVI <- c("donnees", "exposition")
# Paramètres du bloc `suivi`, puis de son élément `table`, dans l'ordre
# canonique ; `niveau`, `replications` et, dans `table`, tout sauf `origine` sont
# conditionnels. Domaines : controler_parametres_suivi() (module validation).
PARAMETRES_SUIVI <- c("table", "recouvrement", "niveau", "tranches_age", "replications")
PARAMETRES_TABLE_SUIVIE <- c("origine", "cle", "avant_marge", "marge")
# Paramètres du plan de suivi qui citent une clé de tables_reference (contrôle
# 1.3 ; comme PARAMETRES_CLE_TABLE).
PARAMETRES_CLE_TABLE_SUIVI <- c("suivi/table/cle", "suivi/table/avant_marge")
# Transitions suivies, codes du catalogue TRANSITIONS (v1 : vivant -> décès).
TRANSITIONS_SUIVIES <- "vivant_decede"

# Noms d'une liste du plan de suivi : `requis` tous présents
# (parametre_manquant), aucun hors d'`admis` (parametre_inconnu), aucun
# d'`interdits` (parametre_inattendu, sans emploi pour la raison `sous`).
# `lieu` : partie du plan, citée.
controler_noms_suivi <- function(presents, lieu, admis, requis, interdits = character(0), sous = "") {
  inconnus <- setdiff(presents, admis)
  if (length(inconnus))
    refuser("suivi", "parametre_inconnu",
            formuler("Plan de suivi, %s : élément(s) inconnu(s) %s (admis : %s).",
                     citer(lieu), liste_guillemets(inconnus), liste_guillemets(admis)),
            list(lieu = lieu, parametre = inconnus))
  inattendus <- intersect(interdits, presents)
  if (length(inattendus))
    refuser("suivi", "parametre_inattendu",
            formuler("Plan de suivi, %s : élément(s) %s sans emploi %s ; un paramètre sans effet n'est pas admis.",
                     citer(lieu), liste_guillemets(inattendus), citer(sous)),
            list(lieu = lieu, parametre = inattendus))
  manquants <- setdiff(requis, presents)
  if (length(manquants))
    refuser("suivi", "parametre_manquant",
            formuler("Plan de suivi, %s : élément(s) requis absent(s) %s (aucun défaut implicite).",
                     citer(lieu), liste_guillemets(manquants)),
            list(lieu = lieu, parametre = manquants))
  invisible(NULL)
}

# Partie « observation » du plan de suivi, mise en plan de construction réduit
# (ADR 0029, point 9.1) : interne, jamais restitué. validite_usage, requis dans
# tout plan de construction, y est vide.
plan_observation <- function(plan) {
  vide <- as.Date(character(0))
  c(plan[intersect(CHAMPS_OBSERVATION_SUIVI, names(plan))],
    list(validite_usage = list(date_certification = vide, echeance_validite = vide, usage_declare = character(0))))
}

# Valide ce qui est propre au plan de suivi, sans rien exécuter ; la partie
# « observation » l'est ensuite par controler_plan_roles(). Ordre : forme et
# champs ; étapes, exactement donnees et exposition (doublon, ordre et forme :
# valider_plan()) ; bloc `suivi` : origine, éléments de `table` selon elle, marge,
# recouvrement, niveau (requis si et seulement si le recouvrement est « aucun »,
# seul cas où des bornes sont produites ; seconde annotation du 30/12/2026, (d)),
# réplications selon les tests prévus (ADR 0029, point 12.1), puis valeurs ;
# graine ; déclarations ; textes. Rend le plan, invisible.
valider_plan_suivi <- function(plan) {
  if (!liste_nommee(plan) || !length(plan))
    refuser("suivi", "plan_mal_forme",
            formuler("Le plan de suivi doit être une liste nommée non vide, aux noms uniques, sans autre attribut que ses noms."))
  controler_noms_suivi(names(plan), "champs du plan", CHAMPS_PLAN_SUIVI, setdiff(CHAMPS_PLAN_SUIVI, CHAMPS_CONDITIONNELS_SUIVI))
  if (liste_noms_complets(plan[["etapes"]]))
    controler_noms_suivi(names(plan[["etapes"]]), "etapes", ETAPES_SUIVI, ETAPES_SUIVI)
  suivi <- plan[["suivi"]]
  forme <- function(x, lieu)
    if (!liste_nommee(x))
      refuser("suivi", "parametres_mal_formes",
              formuler("Plan de suivi : « %s » doit être une liste nommée, aux noms uniques, sans autre attribut que ses noms.",
                       citer(lieu)),
              list(lieu = lieu))
  forme(suivi, "suivi")
  controler_noms_suivi(names(suivi), "suivi", PARAMETRES_SUIVI, setdiff(PARAMETRES_SUIVI, c("niveau", "replications")))
  table <- suivi[["table"]]
  forme(table, "suivi/table")
  controler_noms_suivi(names(table), "suivi/table", PARAMETRES_TABLE_SUIVIE, "origine")
  controler_choix_suivi(table[["origine"]], "origine", ORIGINES_TABLE_SUIVIE, "origine_invalide")
  propres <- setdiff(PARAMETRES_TABLE_SUIVIE, "origine")
  if (identical(table[["origine"]], "reference")) {
    controler_noms_suivi(names(table), "suivi/table", PARAMETRES_TABLE_SUIVIE, propres)
    controler_choix_suivi(table[["marge"]], "marge", MARGES_TABLE_SUIVIE, "marge_invalide")
  } else
    controler_noms_suivi(names(table), "suivi/table", PARAMETRES_TABLE_SUIVIE, "origine", propres,
                         "sous l'origine construction, où ils se lisent dans l'objet")
  controler_choix_suivi(suivi[["recouvrement"]], "recouvrement", RECOUVREMENTS_SUIVI, "recouvrement_invalide")
  bornes <- identical(suivi[["recouvrement"]], "aucun")
  controler_noms_suivi(names(suivi), "suivi", PARAMETRES_SUIVI, if (bornes) "niveau" else character(0),
                       if (bornes) character(0) else "niveau",
                       "quand le recouvrement n'est pas « aucun » (aucune borne, aucun test)")
  tests <- tests_prevus_suivi(suivi)
  sans_test <- "quand aucun test n'est produit"
  controler_noms_suivi(names(suivi), "suivi", PARAMETRES_SUIVI, if (tests) "replications" else character(0),
                       if (tests) character(0) else "replications", sans_test)
  controler_parametres_suivi(suivi)
  presente <- "graine" %in% names(plan)
  if (presente && !forme_graine(plan[["graine"]]))
    refuser("suivi", "graine_invalide",
            formuler(paste("La graine du plan de suivi doit être un nombre entier unique, fini, sans attribut, de valeur absolue",
                           "au plus 2147483647.")),
            list(graine = plan[["graine"]]))
  if (presente && !tests)
    refuser("suivi", "graine_inattendue",
            formuler(paste("Le plan de suivi déclare une graine alors qu'aucun test n'est produit (recouvrement autre que",
                           "« aucun », ou aucune table sans marge) : aucun tirage n'est fait.")),
            list(graine = plan[["graine"]]))
  if (!presente && tests)
    refuser("suivi", "graine_manquante",
            formuler("Le suivi produit des tests par simulation de Monte-Carlo : la graine est requise."))
  controler_declarations_suivi(plan[["declarations"]], identical(table[["origine"]], "reference"))
  controler_textes_plan(plan[c("suivi", "declarations")])
  invisible(plan)
}

# Plan de suivi canonique : `observation`, plan canonique de la partie
# « observation » (canoniser_plan()), puis les champs propres au suivi, éléments
# dans l'ordre des constantes, clés d'une table par sexe dans celui de MODALITES_SEXE ;
# graine integer. Idempotent.
canoniser_plan_suivi <- function(plan, observation) {
  p <- observation[intersect(CHAMPS_OBSERVATION_SUIVI, names(observation))]
  if ("graine" %in% names(plan)) p[["graine"]] <- as.integer(plan[["graine"]])
  s <- plan[["suivi"]]
  s[["table"]] <- s[["table"]][intersect(PARAMETRES_TABLE_SUIVIE, names(s[["table"]]))]
  for (k in intersect(c("cle", "avant_marge"), names(s[["table"]]))) s[["table"]][[k]] <- ranger_cles_suivi(s[["table"]][[k]])
  p[["suivi"]] <- s[intersect(PARAMETRES_SUIVI, names(s))]
  p[["declarations"]] <- canoniser_declarations_suivi(plan[["declarations"]])
  p[intersect(CHAMPS_PLAN_SUIVI, names(p))]
}

# Contrôle du recouvrement déclaré (ADR 0029, point 8.3 et seconde annotation du
# 30/12/2026, (h), (j) et (k)), avant toute étape, sous « aucun » déclaré. Sous
# l'origine « construction », `lus` porte la période (début, fin effective) et
# l'empreinte des données de la construction ; sous « reference » (`lus` NULL), la
# période est celle des déclarations : une seule borne déclarée compte pour un
# jour, seul chevauchement qu'elle établit. `recette` : recette du suivi ;
# `role_annee` : TRUE si le rôle annee est déclaré. Refus recouvrement_contredit,
# même empreinte des données des deux côtés :
#   - agrégats (seam « cellules »), qui ne portent pas de dates : sans rôle annee,
#     quelles que soient les périodes ; avec lui, si elles ont une année civile
#     commune (M1311) ;
#   - autres recettes : si les périodes se chevauchent au jour (pour des agrégats,
#     la règle précédente a déjà refusé).
# Rend list(jour, annee, contenu, mention_periode_construction,
# mention_agregats_sans_annee) ; `contenu`, TRUE si le contenu des agrégats est
# à comparer à celui de la construction après l'étape exposition (même annotation,
# (m), M1312 : controler_contenu_suivi(), module validation) : construction et
# suivi en agrégats, suivi sans rôle annee. Les deux mentions, drapeaux de
# fiche/declarations (même annotation, (h), (n) et (y) ; #661), sous « aucun »
# seulement : `mention_periode_construction`, TRUE sous l'origine « reference » si la
# période de construction déclarée en partie, ou non déclarée, n'écarte ni n'établit
# un chevauchement (aucune borne ; début seul, antérieur au début du suivi ; fin
# seule, postérieure à sa fin effective) ; `mention_agregats_sans_annee`, TRUE si le
# suivi est en agrégats sans rôle annee, sous les deux origines. `jour` et `annee`,
# pour l'avertissement suivi_recouvrement_periodes : `jour`, TRUE si les périodes se chevauchent au
# jour ; `annee`, lue seulement sinon, année civile commune si un côté au moins est
# en agrégats (unité non_determinee pour la construction), NA_integer_ à défaut ;
# deux périodes disjointes en ont une au plus. Limites : un fichier commun en partie
# seulement, à exposition arrondie ou aux modalités renommées n'est pas reconnu ;
# pour des lignes, ou des agrégats avec rôle annee, l'empreinte seule juge : un
# fichier retrié, relu sous d'autres types ou d'autres rôles, ou une nouvelle
# extraction, n'est pas reconnu non plus.
controler_recouvrement_suivi <- function(plan, p, empreinte, lus, recette, role_annee) {
  sans_annee <- identical(recette$seam, "cellules") && !role_annee
  rendre <- function(jour = FALSE, annee = NA_integer_, contenu = FALSE, periode = FALSE, agregats = sans_annee)
    list(jour = jour, annee = annee, contenu = contenu, mention_periode_construction = periode,
         mention_agregats_sans_annee = agregats)
  if (!identical(plan[["suivi"]][["recouvrement"]], "aucun")) return(rendre(agregats = FALSE))
  pc <- plan[["declarations"]][["periode_construction"]]
  bornes <- if (!is.null(lus)) c(lus[["fiche/plan/periode"]][["debut"]], lus[["fiche/fin_effective"]])
            else c(pc[["debut"]], pc[["fin"]])
  if (!length(bornes)) return(rendre(periode = TRUE))
  bornes <- as.numeric(bornes)[c(1L, length(bornes))]
  annees <- function(debut, fin) seq(annee_du_jour(debut), annee_du_jour(fin))
  communes <- as.integer(intersect(annees(bornes[1L], bornes[2L]), annees(p$debut, p$borne - 1)))
  jour <- bornes[1L] < p$borne && bornes[2L] >= p$debut
  agregats <- identical(recette$seam, "cellules")
  meme_empreinte <- identical(lus[["fiche/empreintes/donnees"]], empreinte)
  details <- list(empreinte = empreinte, periode_construction = structure(bornes, class = "Date"),
                  periode_suivi = structure(c(p$debut, p$borne - 1), class = "Date"))
  if (meme_empreinte && agregats && (!role_annee || length(communes)))
    refuser("suivi", "recouvrement_contredit",
            formuler(paste("Recouvrement déclaré « aucun », alors que les agrégats du suivi sont ceux de la construction (même",
                           "empreinte) et que les mêmes décès y entrent (%s) : ils seraient comptés deux fois, et l'écart tiré",
                           "vers zéro. Passer les agrégats de la seule période de suivi, ou déclarer « chevauchement »."),
                     if (role_annee) formuler("année(s) commune(s) : %s", paste(formuler("%d", communes), collapse = ", "))
                     else formuler("aucune année déclarée")),
            c(details, list(annees = if (role_annee) communes)))
  if (meme_empreinte && jour)
    refuser("suivi", "recouvrement_contredit",
            formuler(paste("Recouvrement déclaré « aucun », alors que les données du suivi sont celles de la construction (même",
                           "empreinte) et que les deux périodes se chevauchent (construction du %s au %s, suivi du %s au %s) :",
                           "des décès seraient comptés deux fois, et l'écart tiré vers zéro. Déclarer « chevauchement », ou",
                           "suivre une période postérieure."),
                     citer(date_iso(bornes[1L])), citer(date_iso(bornes[2L])), citer(date_iso(p$debut)),
                     citer(date_iso(p$borne - 1))),
            details)
  construction_agregats <- identical(lus[["fiche/unite_observation"]], "non_determinee")
  annee <- if ((agregats || construction_agregats) && length(communes)) communes[1L] else NA_integer_
  # Une seule borne déclarée, hors du suivi (donc sans chevauchement au jour), qui
  # laisse ouvert le côté du suivi.
  ouverte <- is.null(lus) && ((!length(pc[["fin"]]) && bornes[1L] < p$debut) || (!length(pc[["debut"]]) && bornes[2L] > p$borne - 1))
  rendre(jour, annee, agregats && construction_agregats && !role_annee, periode = ouverte && is.na(annee))
}

# Première couche des contrôles d'entrée du suivi, partagée par suivre_experience()
# (par controler_entrees_suivi()) et rejouer_fiche() (contrôle 6 ; ADR 0029, seconde
# annotation, (z) ; #661). Ordre : plan de suivi ; transition suivie et rôle de
# pondération, avant la couche commune qui les admettrait ou les refuserait pour une
# autre raison ; couche commune controler_plan_roles() ; refus que la construction
# attache à l'étape `validation`, absente du plan réduit (ADR 0029, point 9.2) :
# exposition centrale (matrice des recettes, ligne `validation`) et convention d'âge.
# Rend les valeurs de controler_plan_roles() (dont `plan`, plan d'observation), plus
# plan_suivi (canonique).
controler_plan_roles_suivi <- function(donnees, roles, plan, provenance) {
  valider_plan_suivi(plan)
  tr <- plan[["transition"]]
  # Une transition mal formée ou hors catalogue est refusée par valider_plan().
  code <- if (liste_aux_noms(tr, c("depart", "arrivee")) && all(vapply(tr, chaine_unique, NA))) ligne_transition(tr)$code
  if (length(code) && !(code %in% TRANSITIONS_SUIVIES))
    refuser("suivi", "transition_non_suivie",
            formuler("Transition « %s » -> « %s » : le suivi d'expérience n'est produit que pour vivant -> deces dans cette version.",
                     citer(tr[["depart"]]), citer(tr[["arrivee"]])),
            list(transition = tr))
  if (forme_exacte(roles, "character", "names") && !is.null(element_ponderation(roles, NULL)))
    refuser("suivi", "montant_non_suivi",
            formuler(paste("Un rôle de pondération par les montants est déclaré : le suivi compte des décès, et le suivi en",
                           "montants n'est pas produit par cette version. Retirer ce rôle ; construire_table() rend le",
                           "rapport des montants observés aux montants attendus sous une table du moment (étape validation,",
                           "relation « independante »).")))
  e <- controler_plan_roles(donnees, roles, plan_observation(plan), provenance)
  m <- e$recette$matrice
  m <- m[m$etape == "validation", ]
  if (m$admis == "non" || (m$admis == "si_role" && !(m$role_requis %in% names(roles))))
    refuser("suivi", "exposition_centrale_absente",
            formuler(paste("Sous la recette « %s », les décès attendus exigent l'exposition centrale, et aucun rôle ne la porte :",
                           "le suivi est refusé."), citer(e$recette$recette)),
            list(recette = e$recette$recette, role = m$role_requis))
  if (!(e$conv$retenue %in% CONVENTIONS_VALIDATION))
    refuser("suivi", "convention_suivi_non_admise",
            formuler("Suivi d'expérience : convention d'âge retenue « %s » non admise (admise : %s).",
                     citer(e$conv$retenue), liste_guillemets(CONVENTIONS_VALIDATION)),
            list(convention = e$conv$retenue, attendu = CONVENTIONS_VALIDATION))
  c(e, list(plan_suivi = canoniser_plan_suivi(plan, e$plan)))
}

# Contrôle des entrées du suivi, une fois, avant toute étape. Ordre : première
# couche, controler_plan_roles_suivi() ; origine de la table et arguments ; tables de
# référence (contrôle 1.3) ou construction ; clés de la table ; date de naissance sous
# une table de génération. Rend les valeurs de
# controler_plan_roles_suivi(), plus suivie (table suivie), lus (valeurs lues dans la
# construction, ou NULL) et tables_fiche.
controler_entrees_suivi <- function(donnees, roles, plan, provenance, tables_reference, construction) {
  e <- controler_plan_roles_suivi(donnees, roles, plan, provenance)
  ps <- e$plan_suivi
  t <- ps[["suivi"]][["table"]]
  origine <- t[["origine"]]
  recu <- c(reference = longueur_lue(tables_reference) > 0L, construction = !is.null(construction))
  argument <- c(reference = "tables_reference", construction = "construction")
  if (!recu[[origine]])
    refuser("suivi", "table_suivie_absente",
            formuler("Sous l'origine « %s », la table suivie se passe par l'argument %s, qui est vide.",
                     citer(origine), citer(argument[[origine]])),
            list(origine = origine, argument = argument[[origine]]))
  autre <- setdiff(names(recu), origine)
  if (recu[[autre]])
    refuser("suivi", "table_suivie_inattendue",
            formuler("Sous l'origine « %s », l'argument %s doit valoir NULL : une seule table est suivie.",
                     citer(origine), citer(argument[[autre]])),
            list(origine = origine, argument = argument[[autre]]))
  tables_fiche <- lus <- NULL
  if (identical(origine, "reference")) {
    # cles_citees() lit des clés sans noms : ceux des sexes sont ôtés pour ce contrôle.
    cites <- ps
    cites[["suivi"]][["table"]] <- lapply(t, unname)
    tables_fiche <- controler_tables_reference(tables_reference, cites, PARAMETRES_CLE_TABLE_SUIVI)
    # Une table, ou une liste nommée par sexe.
    lues <- function(k) if (length(k) > 1L) lapply(k, function(n) table_citee(tables_reference, n))
                        else if (length(k)) table_citee(tables_reference, k)
    avant <- t[["avant_marge"]]
    suivie <- table_suivie_reference(lues(t[["cle"]]), t[["cle"]], lues(avant), avant, t[["marge"]])
  } else {
    lus <- controler_construction_suivie(construction, e$p$transition$code, e$conv$retenue)
    suivie <- table_suivie_construction(lus)
  }
  controler_cles_suivies(suivie$forme, ps[["segmentation"]])
  if (identical(suivie$forme$axe, "generation") && !("date_naissance" %in% names(roles)))
    refuser("suivi", "generation_sans_date_naissance",
            formuler(paste("Suivi d'expérience : %s de génération, et les observations, de",
                           "recette « %s », ne portent pas la date de naissance : l'année de naissance n'est pas connue, et elle",
                           "n'est jamais déduite de l'âge. Passer des observations en lignes, avec le rôle date_naissance, ou",
                           "suivre une table du moment."),
                     if (length(suivie$cle) > 1L) formuler("les tables de clés %s sont des tables", liste_guillemets(suivie$cle))
                     else formuler("la table de clé « %s » est une table", citer(suivie$cle)), citer(e$recette$recette)),
            list(cle = suivie$cle, recette = e$recette$recette))
  c(e, list(suivie = suivie, lus = lus, tables_fiche = tables_fiche))
}

# Étape `exposition` d'un suivi sous une table de génération (ADR 0029, point 4.1) :
# l'année de naissance y est une clé interne de segmentation. Colonne et clé ne sont
# posées que pour cette étape : l'étape `donnees` et le plan de l'état rendu sont ceux
# reçus. executer_etape() et le module exposition ne sont pas modifiés ;
# construire_table() ne passe jamais cette clé.
exposition_generation_suivi <- function(etat) {
  e <- etat
  e[["etapes"]][["donnees"]][["resultat"]][["observations"]] <-
    observations_generation(etat[["etapes"]][["donnees"]][["resultat"]][["observations"]])
  e[["plan"]][["segmentation"]] <- c(etat[["plan"]][["segmentation"]], CLE_GENERATION_SUIVI)
  e <- executer_etape("exposition", e)
  e[["etapes"]][["donnees"]] <- etat[["etapes"]][["donnees"]]
  e[["plan"]] <- etat[["plan"]]
  e
}

# Un refus d'une fonction partagée avec construire_table(), levé pendant un suivi
# ou le contrôle d'une fiche de suivi, dit que le suivi est refusé : le texte de la
# fonction partagée, celui d'une construction, n'est pas changé (ADR 0029, point 15).
refus_du_suivi <- function(expr) reformuler_refus(expr, "la construction est refusée", "le suivi est refusé")

# Point d'entrée du suivi d'expérience (ADR 0029, point 1).
#   donnees, roles, provenance : contrats de construire_table() ; ce sont les
#                observations de la période de suivi ;
#   plan       : plan de suivi, liste nommée (valider_plan_suivi()) ;
#   tables_reference : liste nommée par clé d'objets table_reference, sous
#                l'origine « reference » ; NULL sinon ;
#   construction : objet rendu par construire_table() dont la table est suivie,
#                sous l'origine « construction » ; NULL sinon.
# Rend un objet de classe `suivi` : etapes (donnees, exposition), suivi
# (parametres, resultat, diagnostics), avertissements, fiche, execution. Aucune
# copie de la table suivie : ses valeurs sont dans les cellules, son identité dans
# la fiche.
suivre_experience <- function(donnees, roles, plan, provenance = NULL, tables_reference = NULL, construction = NULL) refus_du_suivi({
  debut <- Sys.time()
  entrees <- controler_entrees_suivi(donnees, roles, plan, provenance, tables_reference, construction)
  plan <- entrees$plan_suivi
  empreintes <- empreintes_construction(donnees, roles, provenance, REPRESENTATION_RESULTAT_SUIVI)
  role_annee <- "annee" %in% names(roles)
  recouvrement <- controler_recouvrement_suivi(plan, entrees$p, empreintes$donnees, entrees$lus, entrees$recette, role_annee)

  # Étapes d'observation : celles de la construction, par executer_etape().
  etat <- c(list(donnees = donnees, roles = roles, plan = entrees$plan, entrees = entrees, ponderation_x = NULL), etat_vide())
  generation <- identical(entrees$suivie$forme$axe, "generation")
  for (nom in ETAPES_SUIVI)
    etat <- if (generation && nom == "exposition") exposition_generation_suivi(etat) else executer_etape(nom, etat)
  etapes <- etat[["etapes"]]
  pe <- etapes[["exposition"]][["parametres"]]
  s <- calculer_suivi(etapes[["exposition"]][["resultat"]][["exposition"]], segmentation = plan[["segmentation"]],
                      par_annee = pe[["par_annee"]], convention = pe[["convention"]][["retenue"]],
                      unite = etapes[["donnees"]][["parametres"]][["unite_observation"]], p = entrees$p,
                      suivie = entrees$suivie, suivi = plan[["suivi"]], recouvrement = recouvrement,
                      graine = plan[["graine"]],
                      exclues = lignes_exclues_suivi(donnees, roles, etapes[["donnees"]][["resultat"]][["lignes_exclues"]],
                                                     entrees$p, entrees$recette$seam, role_annee))
  avertissements <- rbind(etat[["avertissements"]], s$avertissements)
  rownames(avertissements) <- NULL

  x <- structure(
    list(etapes = etapes, suivi = s[c("parametres", "resultat", "diagnostics")], avertissements = avertissements,
         fiche = assembler_fiche_suivi(roles, plan, entrees$plan, entrees$recette, etapes, avertissements, empreintes,
                                       provenance, entrees$tables_fiche,
                                       if (!is.null(entrees$lus)) identite_construction_suivie(entrees$lus),
                                       s$diagnostics$tirages, recouvrement)),
    class = "suivi")
  x$fiche$empreintes$resultat <- empreinte_resultat(x, "suivi")
  x$execution <- informations_execution(debut)
  x
})

# --- rejeu outillé (ADR 0012, point 3 ; #86) -----------------------------------

# Valeur lue dans la fiche, pour un message ou le bilan du rejeu : NULL ->
# « absente » ; chaîne de longueur 1 sans attribut -> la chaîne (NA -> « NA ») ;
# autre -> « illisible (<type> de longueur <n>) ». La valeur est rendue brute :
# l'appelant la cite par sans_controle() pour un message ou une cellule du
# bilan (#142), et la laisse brute dans les `details`.
texte_lu <- function(v) {
  if (is.null(v)) return("absente")
  if (is.character(v) && is.null(attributes(v)) && length(v) == 1L) return(if (is.na(v)) "NA" else v)
  # length() dispatche sur la classe et lève sur une classe d'encodage
  # « bytes » (#128) : les attributs sont contrôlés avant length(), qui lit
  # la valeur sans sa classe.
  sprintf("illisible (%s de longueur %d)", typeof(v), length(if (classe_bytes(v)) unclass(v) else v))
}

# Valeur lue dans la fiche, citée dans un message de refus du rejeu : règle
# unique neutraliser_citation() (R/outils.R, #94) : caractères de contrôle et
# séparateurs de ligne écrits <U+XXXX>, chaîne « bytes » citée sous un repère
# (au lieu de l'erreur R de sprintf()), marque UTF-8.
sans_controle <- function(s) neutraliser_citation(s)

# Forme du champ `nom` de la liste `conteneur`, pour le refus
# fiche_non_conforme : « champ absent » (nom absent, ou conteneur qui n'est pas
# une liste), sinon « <type> de longueur <n> », complété au besoin par « , NA »,
# « , vide », « , attribut(s) <noms> » (names non cité pour une liste, dont
# les noms sont admis), « , noms en double : <noms> » et « , noms incomplets »
# (nom vide ou NA ; décision Q-A d'actuary, reprise de #86). Une valeur de
# classe d'encodage « bytes » est décrite sans sa classe (unclass()) pour
# length(), is.na() et names(), qui dispatchent et lèveraient une erreur R
# (#128) ; ses attributs, `class` compris, sont lus avant. Les noms en double
# sont cités un à un par sans_controle() : un nom « bytes » n'efface pas les
# autres (#128), et le premier nom « bytes » est cité par sa position, sous un
# repère (« nom(s) d'encodage bytes (n° k : <repère>) »).
decrire_forme <- function(conteneur, nom) {
  if (!is.list(conteneur) || !(nom %in% attr(conteneur, "names", exact = TRUE))) return("champ absent")
  v <- lire_champ(conteneur, nom)
  a <- names(attributes(v))
  if (classe_bytes(v)) v <- unclass(v)
  s <- formuler("%s de longueur %d", typeof(v), length(v))
  if (is.atomic(v) && length(v) == 1L && is.na(v)) s <- paste0(s, ", NA")
  else if (is.character(v) && length(v) == 1L && !nzchar(v)) s <- paste0(s, ", vide")
  if (is.list(v)) a <- setdiff(a, "names")
  if (length(a)) s <- paste0(s, ", attribut(s) ", paste(sans_controle(a), collapse = ", "))
  n <- names(v)
  if (!is.null(n)) {
    complets <- n[!is.na(n) & nzchar(n)]
    doubles <- unique(complets[duplicated(complets)])
    if (length(doubles)) s <- paste0(s, ", noms en double : ", paste(sans_controle(doubles), collapse = ", "))
    if (anyNA(n) || !all(nzchar(n[!is.na(n)]))) s <- paste0(s, ", noms incomplets")
    b <- noms_bytes(v)
    if (length(b)) s <- formuler("%s, nom(s) d'encodage bytes (n° %d : %s)", s, b[1L], sans_controle(n[b[1L]]))
  }
  s
}

# Paires « nom=valeur » d'une liste nommée de la fiche (versions,
# plateforme), lignes 11 et 12 du bilan, jointes par « ; » (#305 ; volet du
# rejeu de #302 ; spécification d'actuary-approfondi, Q2 et Q3, M526) : chaque
# nom par citer_chaine() en contexte « nom_paire » (NA écrit NA, nu ; nom
# « NA » ou à séparateur / , ; : ( ) = entre « … ») ; chaque valeur par
# citer_valeur_lue() en contexte « valeur_paire » (chaîne unique égale à
# « NA » ou « absente », ou qui contient « ; » ou « = », entre « … », comme
# toute chaîne réservée par citer_chaine() ; toute autre valeur décrite par
# sa forme, nue). Toute autre valeur que la liste nommée (non-liste,
# liste sans noms, liste de classe « bytes », dont names() lèverait une
# erreur R, #128) par citer_valeur_lue() en contexte « toujours » : une
# chaîne unique entre « … », toute autre valeur décrite par sa forme, nue.
# La cellule se découpe d'une seule façon : un nom nu ne contient ni « = » ni
# « ; », une valeur nue pas « ; », une forme citée finit au premier guillemet
# fermant. Un nom ou une valeur « bytes » est cité sous son repère, au lieu de
# l'erreur R de sprintf() ou de write.csv() ; ces champs sont des témoins,
# jamais motifs de refus (ADR 0012, point 3.6). texte_lu() garde sa valeur
# brute : il alimente aussi les `details` des refus.
paires_lues <- function(l) {
  n <- attr(l, "names", exact = TRUE)
  if (!is.list(l) || classe_bytes(l) || is.null(n)) return(citer_valeur_lue(l, "toujours"))
  paste(sprintf("%s=%s", citer_chaine(n, "nom_paire"), vapply(l, citer_valeur_lue, "", "valeur_paire", USE.NAMES = FALSE)),
        collapse = " ; ")
}

# Citation d'une chaîne lue dans la fiche et écrite dans une cellule du bilan
# du rejeu (forme F307 ; #307, spécification d'actuary-approfondi, option M ;
# M526 ; ADR 0012, annotation du 17/11/2026, point 3.6 ; #298 pour les
# segments). Constantes déclarées une fois : caractères réservés communs à
# tous les contextes (« < », guillemets ouvrant et fermant), séparateurs,
# mots et motifs réservés propres à chaque contexte, préfixe réservé de texte_lu(),
# remplacements d'une chaîne réservée (dans cet ordre, sur les octets). Les
# motifs non ASCII sont construits par octets, sans littéral ni marque
# d'encodage ; les caractères réservés sont cherchés par une alternance de
# littéraux sur les octets, jamais par une classe [...] d'expression régulière
# (elle comparerait des octets isolés et réserverait « ° » ou l'espace
# insécable, mesuré par actuary, #307) ; une seule recherche par chaîne
# (MOTIFS_RESERVES_CITATION, #308).
# Contextes (CITATION_CONTEXTES) :
#   segment       chemins des verdicts des lignes 11 à 13 et 16, clés des
#                 lignes 8 et 16 (citer_segment(), #298) : mot NA (#305) ;
#   nom_paire     noms des paires « nom=valeur » des lignes 11 et 12
#                 (paires_lues(), #305) : séparateurs du segment et « = »,
#                 mot NA ;
#   valeur_paire  valeurs des mêmes paires : séparateurs « ; » et « = », mots
#                 NA et absente (textes que paires_lues() écrit nus à cette
#                 place) ;
#   valeur_isolee ligne 15 pour une empreinte de fichier, ligne 6 pour un
#                 fichier de la provenance (k = 1) : mots NA, NULL, absente,
#                 textes que le bilan écrit nus à cette place, et toute chaîne
#                 NA(, NA)+ (motif ancré ^NA(, NA)+$ : forme d'une liste
#                 k >= 2 de NA, écrite nue à cette place) ;
#   toujours      lignes 10 et 14 (empreinte d'une autre forme que MD5), valeurs
#                 de la ligne 16, chaque élément des lignes 6 et 15 pour k >= 2 :
#                 toute chaîne est entre « … » ; aussi les lignes 11 et 12
#                 quand versions ou plateforme n'est pas une liste nommée.
GUILLEMETS_CITATION <- c(ouvrant = rawToChar(as.raw(c(0xC2, 0xAB))), fermant = rawToChar(as.raw(c(0xC2, 0xBB))))
CARACTERES_RESERVES_CITATION <- c("<", unname(GUILLEMETS_CITATION))
CITATION_CONTEXTES <- list(
  segment = list(separateurs = c("/", ",", ";", ":", "(", ")"), mots = "NA", motifs = character(0), toujours = FALSE),
  nom_paire = list(separateurs = c("/", ",", ";", ":", "(", ")", "="), mots = "NA", motifs = character(0), toujours = FALSE),
  valeur_paire = list(separateurs = c(";", "="), mots = c("NA", "absente"), motifs = character(0), toujours = FALSE),
  valeur_isolee = list(separateurs = character(0), mots = c("NA", "NULL", "absente"), motifs = "^NA(, NA)+$", toujours = FALSE),
  toujours = list(separateurs = character(0), mots = character(0), motifs = character(0), toujours = TRUE))
PREFIXE_RESERVE_CITATION <- "illisible ("
# Motif réservé de chaque contexte, un seul grepl() par chaîne (#308) : alternance
# de littéraux, sans classe [...] (qui comparerait des octets isolés : « ° » ou
# l'espace insécable seraient réservés, cf. ci-dessus). Alternants : un
# caractère réservé ou un séparateur du contexte, espace en tête ou en queue,
# mot réservé (chaîne entière), motifs réservés du contexte, préfixe réservé.
# Les métacaractères des séparateurs et du préfixe sont échappés. NA : aucun
# motif (tout NA s'écrit « NA » avant la recherche) ; contexte « toujours » :
# toute chaîne est réservée, motif inutilisé.
MOTIFS_RESERVES_CITATION <- lapply(CITATION_CONTEXTES, function(ctx) {
  litteral <- function(z) gsub("([][{}()|.*+?^$\\\\])", "\\\\\\1", z, useBytes = TRUE)
  paste(c(litteral(c(ctx$separateurs, CARACTERES_RESERVES_CITATION)), "^ ", " $",
          if (length(ctx$mots)) paste0("^(", paste(litteral(ctx$mots), collapse = "|"), ")$"),
          ctx$motifs, paste0("^", litteral(PREFIXE_RESERVE_CITATION))), collapse = "|")
})
REMPLACEMENTS_CITATION <- list(c("<", "<U+003C>"), c(GUILLEMETS_CITATION[["ouvrant"]], "<U+00AB>"),
                               c(GUILLEMETS_CITATION[["fermant"]], "<U+00BB>"))

# Cœur de la citation (forme F307), élément par élément de `x`, dans le
# contexte `contexte` (nom d'un élément de CITATION_CONTEXTES) :
#   - NA s'écrit « NA », nu, dans tous les contextes (chaîne, jamais
#     NA_character_ : #305, Q3 ; une chaîne « NA » est réservée là où le
#     mot NA l'est) ;
#   - une chaîne d'encodage « bytes » est citée sous le repère de
#     neutraliser_citation(), nu, sauf en contexte « toujours » où il est
#     entre « … » (limite L1 : deux chaînes « bytes » se citent de même ;
#     #128, #142) ;
#   - toute autre chaîne, convertie en UTF-8 si elle est en latin-1, est
#     réservée si le contexte est « toujours », si elle contient « < », un
#     guillemet ouvrant ou fermant, ou un séparateur de son contexte, si elle
#     commence ou finit par une espace, si elle est égale à un mot réservé ou
#     conforme à un motif réservé de son contexte, ou si elle commence par
#     « illisible ( » ; une chaîne non réservée est citée par
#     neutraliser_citation() ; une chaîne réservée s'écrit « « <s′> » », s′
#     étant la chaîne où « < », guillemet ouvrant et guillemet fermant sont
#     remplacés par <U+003C>, <U+00AB> et <U+00BB> (dans cet ordre, sur les
#     octets), puis neutraliser_citation().
# Une notation <U+XXXX> tapée ne se confond donc plus avec celle d'un
# caractère de contrôle neutralisé, et une forme citée finit au premier
# guillemet fermant : la cellule se découpe d'une seule façon (P1) et la
# citation est injective (P2), hors L1 et la limite L2 (une chaîne latin-1 et
# la même suite de caractères en UTF-8 se citent de même). Aux lignes 6 et 15,
# la jointure « , » d'une liste k >= 2 n'est pas un séparateur du contexte
# « valeur_isolee » : c'est le motif réservé ^NA(, NA)+$ qui sépare k = 1
# (chaîne « NA, NA » citée entre « … ») de k >= 2 (NA écrits nus, joints par
# « , ») ; tout autre élément d'une liste k >= 2 est entre « … ». La chaîne
# vide n'est réservée qu'en contexte « toujours ». Octets lus et remplacés
# (useBytes) : gsub() sans useBytes lève une erreur R sur une chaîne marquée
# UTF-8 sous la locale C (mesuré, #298) ; égalité aux mots, motifs et préfixe
# lus sur les octets.
citer_chaine <- function(x, contexte) {
  if (!is.character(x)) x <- as.character(x)
  ctx <- CITATION_CONTEXTES[[contexte]]
  motif <- MOTIFS_RESERVES_CITATION[[contexte]]
  entre_guillemets <- function(s) paste0(texte_moteur("« "), s, texte_moteur(" »"))
  une <- function(s) {
    if (is.na(s)) return("NA")
    if (Encoding(s) == "bytes") {
      r <- neutraliser_citation(s)
      return(if (ctx$toujours) entre_guillemets(r) else r)
    }
    y <- if (Encoding(s) == "latin1") enc2utf8(s) else s
    reserve <- ctx$toujours || grepl(motif, y, useBytes = TRUE)
    if (!reserve) return(neutraliser_citation(s))
    for (r in REMPLACEMENTS_CITATION) y <- gsub(r[1L], r[2L], y, fixed = TRUE, useBytes = TRUE)
    Encoding(y) <- if (validUTF8(y)) "UTF-8" else "unknown"
    entre_guillemets(neutraliser_citation(y))
  }
  vapply(x, une, "", USE.NAMES = FALSE)
}

# Valeur lue dans la fiche, citée dans une cellule du bilan du rejeu (#307) :
# chaîne unique sans attribut, non NA, par citer_chaine() dans le contexte
# `contexte` ; toute autre valeur décrite par sa forme, nue, par
# sans_controle(texte_lu()) (« absente », « NA », « illisible (<type> de
# longueur <n>) » ; limite L3 : le contenu d'une valeur qui n'est pas une
# chaîne unique n'est pas cité).
citer_valeur_lue <- function(v, contexte) {
  if (is.character(v) && is.null(attributes(v)) && length(v) == 1L && !is.na(v)) citer_chaine(v, contexte)
  else sans_controle(texte_lu(v))
}

# Fichier(s) lus dans la fiche, lignes 6 (noms des fichiers de la provenance)
# et 15 (empreintes de fichier) du bilan (#307, extension retenue par M526) :
# k >= 2 chaînes (provenance de k fichiers, #181 ; M332) citées une à une en
# contexte « toujours », NA écrit nu, jointes par « , » dans l'ordre de la
# fiche ; toute autre valeur par citer_valeur_lue() en contexte
# « valeur_isolee » (k = 1 : « NA », « NULL », « absente », une chaîne
# NA(, NA)+ — forme d'une liste k >= 2 de NA — ou une chaîne à caractère
# réservé s'écrivent entre « … »).
citer_fichiers_lus <- function(v) {
  if (is.character(v) && is.null(attributes(v)) && length(v) > 1L) paste(citer_chaine(v, "toujours"), collapse = ", ")
  else citer_valeur_lue(v, "valeur_isolee")
}

# Segment d'un chemin du bilan du rejeu (clé de tables_reference, nom lu dans
# la fiche ; #298, option (b) ; ADR 0012, annotation du 16/11/2026, (c)) :
# citer_chaine() en contexte « segment ». Les chemins joignent leurs segments
# par « / » et les chemins par « , », et les textes des lignes 8 et 16
# joignent « <clé> : <valeur> » par « ; ». Un segment qui contient l'un de
# / , ; : ( ) < « », qui commence ou finit par une espace ou qui égale « NA »
# (#305, Q3) est réservé : il s'écrit entre « … » (guillemets, une espace de
# chaque côté), « < », guillemet ouvrant et guillemet fermant devenant
# <U+003C>, <U+00AB> et <U+00BB>. Un segment non réservé est cité par
# neutraliser_citation(), comme avant ; NA s'écrit la chaîne « NA », nue, et
# une chaîne d'encodage « bytes » sous son repère, jamais entre « … ». NA, la
# chaîne « NA » et la chaîne vide s'écrivent donc NA, « NA » entre « … », et
# vide.
citer_segment <- function(x) citer_chaine(x, "segment")

# Chemins des feuilles qui diffèrent entre la fiche rendue (`rendu`) et la
# fiche reçue (`recu`) (descente D de la spécification de #86) : deux listes
# nommées sans classe, aux noms complets et uniques, sont parcourues sur
# l'union de leurs noms (ordre de la fiche rendue, puis noms propres à la fiche
# reçue) ; toute autre valeur est une feuille, dont une liste à nom
# d'encodage « bytes » (#128) : `[[` et %in% sur ses noms lèveraient une erreur
# R (mesuré) ; la liste est citée « différente » à son chemin. (Une classe
# « bytes » est déjà une feuille par is.object().) Un nœud qui diffère sans
# qu'aucun enfant ne diffère est cité « (ordre des champs ou attributs) » ;
# `racine` nomme le nœud de départ. Rend character(0) si identical(). Les
# comparaisons et les lectures par nom se font sur les noms bruts ; chaque
# segment de nom écrit dans un chemin est cité par citer_segment() (règle
# unique des valeurs de la fiche écrites dans le bilan, #142, complétée pour
# les chemins, #298) : un nom à caractère de contrôle ou qui n'est pas de
# l'UTF-8 valide ne coupe pas la cellule et ne la rend pas invalide, un nom
# qui contient un séparateur du bilan est entre « … ». Les littéraux non ASCII
# sont marqués par texte_moteur() avant tout collage à un nom cité (marqué
# UTF-8) : un littéral non marqué collé par paste() s'écrirait « <c3><a7> »
# sous la locale C (mesuré, #86 ; #127).
champs_differents <- function(rendu, recu, racine, chemin = character(0)) {
  if (identical(rendu, recu)) return(character(0))
  cite <- function(ch) paste(citer_segment(ch), collapse = "/")
  ici <- if (length(chemin)) cite(chemin) else racine
  descend <- function(v) is.list(v) && !is.object(v) && !length(noms_bytes(v)) &&
    noms_complets(names(v)) && !anyDuplicated(names(v))
  if (!descend(rendu) || !descend(recu)) return(ici)
  d <- character(0)
  for (n in union(names(rendu), names(recu))) {
    p <- cite(c(chemin, n))
    d <- c(d, if (!(n %in% names(recu))) paste(p, texte_moteur("(absent de la fiche reçue)"))
              else if (!(n %in% names(rendu))) paste(p, texte_moteur("(absent de la fiche rendue)"))
              else champs_differents(rendu[[n]], recu[[n]], racine, c(chemin, n)))
  }
  if (!length(d)) d <- paste(ici, "(ordre des champs ou attributs)")
  d
}

# Verdict d'un témoin par chemins (V2, V3) : « identique », ou « différente : »
# suivi des chemins de champs_differents().
verdict_chemins <- function(rendu, recu, racine) {
  d <- champs_differents(rendu, recu, racine)
  if (!length(d)) texte_moteur("identique") else paste0(texte_moteur("différente : "), paste(d, collapse = ", "))
}

# Forme d'une empreinte MD5 (#295 ; ADR 0012, annotation du 16/11/2026, (a)) :
# TRUE si et seulement si `v` est une chaîne unique (chaine_unique()) dont les
# octets sont exactement 32, chacun dans 0-9a-f (forme rendue par
# tools::md5sum() et md5_octets()). Lecture des octets (charToRaw()), sans
# expression régulière, conversion ni repli de casse : même résultat sous les
# locales C et UTF-8 ; une chaîne latin-1 ou « bytes » contient un octet
# >= 0x80 et n'a jamais cette forme. Rend TRUE ou FALSE, jamais NA.
forme_md5 <- function(v) {
  chaine_unique(v) && { o <- charToRaw(v); length(o) == 32L && all(o %in% charToRaw("0123456789abcdef")) }
}

# Verdict d'un témoin d'empreinte (V1 : lignes 10 et 14 du bilan) : « non
# déterminable » si l'un des deux côtés n'a pas la forme d'une empreinte MD5
# (forme_md5() : NA, absente, non-chaîne, chaîne d'une autre forme ; deux NA ne
# prouvent pas une identité, et une valeur qui n'est pas une empreinte ne
# permet de conclure ni à l'identité ni à l'écart ; #295), sinon « identique »
# ou « différente » entre deux MD5 bien formées.
verdict_chaines <- function(attendu, lu) {
  texte_moteur(if (!forme_md5(attendu) || !forme_md5(lu)) "non déterminable"
               else if (identical(attendu, lu)) "identique" else "différente")
}

# Empreinte lue dans la fiche, citée dans la colonne `lu` des lignes 10 et 14
# du bilan (#295, #307) : une chaîne de longueur 1 sans attribut, non NA, qui
# n'a pas la forme MD5 (forme_md5() ; chaîne vide comprise) est citée par
# citer_valeur_lue() en contexte « toujours » (entre « … », « < » et les
# guillemets d'une valeur écrits <U+003C>, <U+00AB>, <U+00BB>), suivie de
# « (forme invalide : … attendue) » ; toute autre valeur garde
# sans_controle(texte_lu()) (MD5 bien formée telle quelle, « absente », « NA »,
# « illisible (…) »). Texte formé par formuler() (#299) : la citation est
# insérée par %s, forme de citation déclarée de messages_refus.R.
texte_empreinte_lue <- function(v) {
  if (is.character(v) && is.null(attributes(v)) && length(v) == 1L && !is.na(v) && !forme_md5(v))
    return(formuler("%s (forme invalide : empreinte MD5 de 32 caractères hexadécimaux minuscules attendue)",
                    citer_valeur_lue(v, "toujours")))
  sans_controle(texte_lu(v))
}

# Verdict d'un témoin de liste nommée de la fiche (V2 : versions,
# plateforme) : « non déterminable » si le côté de la fiche reçue n'est pas une
# liste sans classe aux noms complets, ou porte un nom d'encodage « bytes »
# (#128 ; une classe « bytes » est déjà un objet), sinon verdict_chemins().
verdict_liste <- function(rendu, recu, racine) {
  if (!is.list(recu) || is.object(recu) || length(noms_bytes(recu)) || !noms_complets(names(recu)))
    return(texte_moteur("non déterminable"))
  verdict_chemins(rendu, recu, racine)
}

# Périmètre du témoin « fiche » : la fiche sans versions, plateforme,
# empreintes/resultat, empreintes/code, empreintes/statut_resultat_code.
perimetre_temoin_fiche <- function(f) {
  f[c("versions", "plateforme")] <- NULL
  if (is.list(f[["empreintes"]])) f[["empreintes"]][c("resultat", "code", "statut_resultat_code")] <- NULL
  f
}

# Témoin « catalogue » du rejeu (ligne 16 du bilan, temoin_catalogue ; ADR
# 0015, seconde annotation du 15/11/2026, (b) ; ADR 0012, annotation du
# 15/11/2026, (b) ; DF1, DF2, DF4, DF5 de #267) : métadonnées des tables de
# statut embarquee de la fiche (`lu`) comparées au catalogue du package
# installé (`attendu`). `ecarts` : écarts rendus par controler_tables_rejeu(),
# clés de statut embarquee comprises (ecarts$cles, ordre de la fiche) ;
# `verdict_code` : verdict du témoin du code (ligne 10, verdict_chaines()),
# dont se lit le régime, jamais identical() des empreintes (identical(NA, NA)
# vaut TRUE là où le verdict est « non déterminable »). Toutes les clés de
# statut embarquee sont citées par citer_segment() (#298), dans l'ordre de la
# fiche, jointes par « ; » :
# une clé en écart par un texte « <clé>/<champ> : <valeur> » par champ en
# écart (ordre de CHAMPS_TABLE_FICHE), une clé intacte par « <clé> :
# métadonnées du catalogue du package installé » (attendu) et « <clé> :
# métadonnées de la fiche » (lu). Verdict « identique » sans écart, sinon
# « différente : tables_reference/<clé>/<champ> » des seuls champs en écart
# (chemins joints par « , », comme verdict_chemins()) ; statut « comparaison
# exacte » sans écart, sinon le régime. Valeurs citées par citer_valeur_lue()
# en contexte « toujours » (#307) : chaîne unique sans attribut, non NA, entre
# « … » (« < » et les guillemets d'une valeur écrits <U+003C>, <U+00AB>,
# <U+00BB>) ; toute autre valeur par sans_controle(texte_lu()) (« absente »,
# « NA », « illisible (<type> de longueur <n>) »), jamais par deparse(). Rend
# c(attendu, lu, verdict, statut).
temoin_catalogue <- function(ecarts, verdict_code) {
  # Gabarits marqués avant tout collage (formuler(), texte_moteur()) : un
  # littéral non ASCII non marqué collé à une valeur citée marquée UTF-8
  # s'écrirait « <c2><ab> » sous la locale C (mesuré ; #86).
  if (!length(ecarts$cles))
    return(texte_moteur(c(attendu = "aucune métadonnée du catalogue opposée (aucune table de statut « embarquee »)",
                          lu = "aucune table de statut « embarquee » dans fiche/tables_reference",
                          verdict = "identique", statut = "comparaison exacte")))
  chemins <- paste0(citer_segment(ecarts$cle), "/", sans_controle(ecarts$champ))
  attendus <- lus <- character(0)
  for (k in ecarts$cles) {
    j <- which(ecarts$cle == k)
    if (length(j)) {
      # Textes formés par formuler() (#299) : chemin cité par citer_segment() et
      # valeurs par citer_valeur_lue() (vapply() de la forme de citation
      # déclarée de messages_refus.R).
      ch <- paste0(citer_segment(ecarts$cle[j]), "/", sans_controle(ecarts$champ[j]))
      attendus <- c(attendus, formuler("%s : %s (catalogue du package installé)", ch,
                                       vapply(ecarts$attendu[j], citer_valeur_lue, "", "toujours", USE.NAMES = FALSE)))
      lus <- c(lus, formuler("%s : %s", ch, vapply(ecarts$lu[j], citer_valeur_lue, "", "toujours", USE.NAMES = FALSE)))
    } else {
      attendus <- c(attendus, formuler("%s : métadonnées du catalogue du package installé", citer_segment(k)))
      lus <- c(lus, formuler("%s : métadonnées de la fiche", citer_segment(k)))
    }
  }
  if (!length(ecarts$champ)) {
    verdict <- texte_moteur("identique")
    statut <- texte_moteur("comparaison exacte")
  } else {
    verdict <- formuler("différente : %s", paste0("tables_reference/", chemins, collapse = ", "))
    statut <- if (identical(verdict_code, texte_moteur("identique")))
      texte_moteur(paste("comparaison exacte ; empreinte du code identique (temoin_code) : écart non imputable à une",
                         "évolution du catalogue"))
    else if (identical(verdict_code, texte_moteur("différente")))
      texte_moteur(paste("comparaison exacte ; empreinte du code différente (temoin_code) : écart imputable à la",
                         "fiche ou à une évolution du catalogue, non départagées"))
    else texte_moteur(paste("comparaison exacte ; empreinte du code non déterminable (temoin_code) : origine de",
                            "l'écart non déterminable"))
  }
  c(attendu = paste(attendus, collapse = " ; "), lu = paste(lus, collapse = " ; "), verdict = verdict, statut = statut)
}

# Contrôle 7 ter du rejeu d'un suivi (ADR 0029, point 10.4 et seconde annotation,
# (z) ; #661), après les tables et avant suivre_experience() : la construction reçue
# est celle de la fiche. `fiche_construction` : champ fiche$construction_suivie, de
# forme contrôlée (contrôle 2), NULL si et seulement si `construction` l'est
# (contrôle 3 bis). Classe et version par controler_classe_version(), puis
# représentation et empreinte du résultat consignées dans l'objet, comparées à celles
# de la fiche. L'empreinte n'est pas recalculée ici : suivre_experience() le fait une
# fois, avant toute étape (objet_modifie), avec le reste du contrôle. Rend les textes
# lu et attendu et le verdict de la ligne 9 du bilan (construction_suivie), et
# l'empreinte.
controler_construction_rejeu <- function(fiche_construction, construction) {
  if (is.null(fiche_construction))
    return(list(attendu = texte_moteur("aucune construction reçue (fiche/construction_suivie : NULL)"), lu = "NULL",
                verdict = texte_moteur("sans objet (fiche$construction_suivie NULL)"), empreinte = NULL))
  f <- controler_classe_version(construction, "table_suivie", "construction", VERSIONS_FICHE_SUIVIES)
  recue <- lire_champ(f, "empreintes")
  consignee <- lire_champ(fiche_construction, "empreintes")
  for (n in c("representation_resultat", "resultat")) {
    a <- if (is.list(recue)) lire_champ(recue, n)
    l <- lire_champ(consignee, n)
    if (!identical(a, l))
      refuser("construire_table", "construction_suivie_discordante",
              formuler(paste("Rejeu : l'objet construction reçu n'est pas celui du suivi (%s : %s dans la fiche, %s dans",
                             "l'objet). Le rejeu demande le même objet, bit pour bit ; une construction refaite sur une",
                             "autre machine peut différer au dernier chiffre. Passer l'objet conservé lors du suivi."),
                       sans_controle(paste0("empreintes/", n)), valeur_message(l), valeur_message(a)),
              list(champ = paste0("construction_suivie/empreintes/", n), lu = l, attendu = a))
  }
  resultat <- lire_champ(consignee, "resultat")
  list(attendu = formuler("%s (empreinte du résultat de l'objet reçu)", valeur_message(resultat)),
       lu = valeur_message(resultat), verdict = texte_moteur("conforme"), empreinte = resultat)
}

# Rejeu outillé d'une fiche (E3.7 ; ADR 0012, point 3 ; #86), de construction ou de
# suivi (ADR 0029, point 10.4 et seconde annotation, (z) ; #661 ; ce qu'une fiche de
# suivi change est dit en fin de commentaire).
#   donnees : data.frame (le moteur ne lit pas de fichier) ;
#   fiche   : liste de la fiche, relue de son texte par lire_fiche() ou prise
#             dans x$fiche ; rôles, plan et provenance en sont lus ;
#   tables_reference : NULL, ou liste nommée par clé des tables de statut
#             importee ou synthetique de fiche$tables_reference, reçues
#             comme les données ; une table embarquée est relue par son nom
#             dans le package, jamais reçue (ADR 0015, point 1.4 ; #73) ;
#   construction : NULL, ou l'objet `construction` dont la table était suivie, pour
#             une fiche de suivi qui porte construction_suivie.
# Contrôle, dans l'ordre, la nature des arguments, la forme des champs lus,
# version_fiche (VERSIONS_FICHE_REJEU), l'algorithme et la représentation de
# l'empreinte des données, les entrées de construire_table() de la première
# couche (controler_plan_roles() : mêmes contrôles, mêmes refus), l'empreinte
# des données, puis les tables de référence (contrôle 7 bis,
# controler_tables_rejeu() : forme, clés, représentation, origine, empreinte)
# et les décalages d'âge de la fiche (contrôle 7 ter,
# controler_decalages_rejeu() ; ADR 0023, point 4.4 ; #524) ;
# s'arrête au premier refus, sans appeler construire_table(). Appelle ensuite
# construire_table() une seule fois : le contrôle 1.3 sur la liste assemblée
# et les contrôles d'entrée des étapes qui lisent une table (positionnement,
# validation) y sont faits une fois, avant toute étape (mêmes motifs, mêmes
# messages ; #82 ; #164, point 2). Rend un objet de classe `rejeu` :
# construction, l'objet rendu par construire_table() sans retouche ; bilan,
# data.frame de 16 lignes (controle, attendu, lu, verdict, statut) :
# 9 contrôles, tous « conforme » dans un bilan rendu (la ligne 9,
# decalages_age, « sans objet (fiche$decalages_age NULL) » si le plan ne nomme aucun décalage ;
# ADR 0023, point 4.4 ; ADR 0012, annotation (e)), puis 7 témoins, jamais
# motifs de refus (le septième, temoin_catalogue, en dernière ligne ; #267).
# Fiche de suivi (nature_fiche() ; une fiche aux deux champs de version est refusée) :
# mêmes contrôles, dans le même ordre, sur version_fiche_suivi
# (VERSIONS_FICHE_SUIVI_REJEU) et construction_suivie au lieu de version_fiche et
# decalages_age ; première couche controler_plan_roles_suivi() ; contrôle 7 ter,
# controler_construction_rejeu() ; un seul appel, suivre_experience(). L'objet rendu
# a alors les éléments suivi et bilan ; trois lignes du bilan changent de nom :
# version_fiche_suivi, entrees_suivi et construction_suivie (rang de decalages_age).
# Contrôle 3 bis, pour les deux natures : l'argument construction est reçu si et
# seulement si la fiche porte construction_suivie.
rejouer_fiche <- function(donnees, fiche, tables_reference = NULL, construction = NULL) {
  # Message marqué UTF-8 sous toute locale (#94) : chaque message est formé
  # par formuler(), qui marque le gabarit avant sprintf() (#127).
  refus_rejeu <- function(motif, message, details = list())
    refuser("construire_table", motif, message, details)

  # 1. Nature des arguments : la fiche d'abord, puis les données (refus
  #    délégué à controler_roles(), motif donnees_mal_formees). Classe lue
  #    par a_classe() (R/outils.R : attr() et %in%), qui ne lève pas sur une
  #    classe d'encodage « bytes », là où inherits() lève (« translating
  #    strings with "bytes" encoding is not allowed », mesuré sous C et
  #    C.UTF-8 ; #94).
  if (a_classe(fiche, "construction"))
    refus_rejeu("fiche_non_conforme",
                formuler(paste("Rejeu : objet `construction` reçu à la place de sa fiche ; passer x$fiche, ou la fiche",
                               "relue de son texte par lire_fiche().")),
                list(champ = "(fiche)", lu = "construction", attendu = "liste nommée"))
  if (a_classe(fiche, "rejeu"))
    refus_rejeu("fiche_non_conforme",
                if ("suivi" %in% attr(fiche, "names", exact = TRUE))
                  formuler("Rejeu : objet `rejeu` reçu à la place d'une fiche ; passer r$suivi$fiche.")
                else formuler("Rejeu : objet `rejeu` reçu à la place d'une fiche ; passer r$construction$fiche."),
                list(champ = "(fiche)", lu = "rejeu", attendu = "liste nommée"))
  if (a_classe(fiche, "suivi"))
    refus_rejeu("fiche_non_conforme",
                formuler(paste("Rejeu : objet `suivi` reçu à la place de sa fiche ; passer x$fiche, ou la fiche",
                               "relue de son texte par lire_fiche().")),
                list(champ = "(fiche)", lu = "suivi", attendu = "liste nommée"))
  # Un nom du premier niveau d'encodage « bytes » : toute lecture par nom
  # (fiche[["version_fiche"]]...) lèverait une erreur R (#114), position
  # quelconque du nom ; cité par neutraliser_citation(), valeur brute dans
  # les details. Noms lus par attr(), non par names() : names() dispatche sur
  # la classe et lève sur une classe d'encodage bytes (noms_bytes(), mesuré).
  nf <- attr(fiche, "names", exact = TRUE)
  b <- if (is.list(fiche)) noms_bytes(fiche)
  if (length(b))
    refus_rejeu("fiche_non_conforme",
                formuler(paste("Rejeu : la fiche porte un nom de champ d'encodage « bytes » (champ n° %d : %s),",
                                 "non convertible en UTF-8 sans deviner ; aucun champ du premier niveau n'est lu par nom. Une fiche",
                                 "produite par le moteur ou relue par lire_fiche() n'en porte pas."),
                         b[1L], neutraliser_citation(nf[b[1L]])),
                list(champ = "(fiche)", lu = nf[b], attendu = "noms de champ sans encodage bytes"))
  if (!liste_nommee(fiche))
    refus_rejeu("fiche_non_conforme",
                formuler(paste("Rejeu : la fiche doit être une liste nommée aux noms uniques, sans autre attribut",
                                 "que ses noms ; reçu : objet de classe %s (type %s). Le rejeu ne lit aucun fichier :",
                                 "relire la fiche de ses octets par lire_fiche(readBin(fichier, \"raw\",",
                                 "file.size(fichier))), ou passer x$fiche."),
                         paste(neutraliser_citation(class(fiche)), collapse = "/"), typeof(fiche)),
                list(champ = "(fiche)", lu = class(fiche), attendu = "liste nommée"))
  # Nature de la fiche, construction ou suivi : branches de toute la suite.
  nature <- nature_fiche(fiche)
  if (identical(nature, "double"))
    refus_rejeu("fiche_non_conforme",
                formuler(paste("Rejeu : la fiche porte à la fois version_fiche et version_fiche_suivi ; une fiche est celle",
                               "d'une construction ou celle d'un suivi, jamais les deux.")),
                list(champ = c("version_fiche", "version_fiche_suivi"), lu = "deux champs de version",
                     attendu = "un seul champ de version"))
  suivi <- identical(nature, "suivi")
  champ_version <- if (suivi) "version_fiche_suivi" else "version_fiche"
  admises <- if (suivi) VERSIONS_FICHE_SUIVI_REJEU else VERSIONS_FICHE_REJEU
  appel <- if (suivi) "suivre_experience()" else "construire_table()"
  # classe_bytes() avant is.data.frame() : inherits() lève sur une classe « bytes » (#150) ;
  # controler_roles() refuse sous donnees_mal_formees ; !is.list() : même condition
  # que ce contrôle (objet classé « data.frame » qui n'est pas une liste, #312).
  if (classe_bytes(donnees) || !is.data.frame(donnees) || !is.list(donnees))
    controler_roles(donnees, character(0), character(0))

  # 2. Forme des champs lus avant l'appel (8) : tous les champs en
  #    défaut dans un seul refus ; aucun n'est complété ni converti.
  attendus <- texte_moteur(c(version_fiche = "integer de longueur 1, non NA, sans attribut",
                             version_fiche_suivi = "integer de longueur 1, non NA, sans attribut",
                             empreintes = "liste nommée aux noms uniques, sans autre attribut que ses noms",
                             "empreintes/algorithme" = "chaîne unique, non vide, non NA, sans attribut",
                             "empreintes/representation" = "chaîne unique, non vide, non NA, sans attribut",
                             "empreintes/donnees" = "chaîne unique, non vide, non NA, sans attribut",
                             roles = "champ présent", plan = "champ présent", provenance = "champ présent (NULL admis)",
                             tables_reference = paste(
                               "NULL, ou liste nommée non vide aux noms uniques, par clé triée par octets, d'éléments aux sept champs",
                               "nom, statut, source, forme_origine, parametres, representation, empreinte (dans cet",
                               "ordre) ; nom, representation, empreinte : chaînes uniques ; statut : synthetique,",
                               "embarquee ou importee"),
                             decalages_age = paste(
                               "NULL, ou liste nommée non vide aux noms uniques, par nom trié par octets, d'éléments aux",
                               "quatre champs table, source, representation, empreinte (dans cet ordre), chaînes uniques"),
                             construction_suivie = paste(
                               "NULL, ou liste dont empreintes/resultat et empreintes/representation_resultat sont des",
                               "chaînes uniques")))
  champ <- lu <- character(0)
  v <- fiche[[champ_version]]
  if (!(forme_exacte(v, "integer") && length(v) == 1L && !is.na(v))) {
    champ <- c(champ, champ_version); lu <- c(lu, decrire_forme(fiche, champ_version))
  }
  # `empreintes` : liste_nommee() et anyDuplicated(names()) ne lèvent pas sur un
  # nom « bytes » (mesuré), qui est signalé sous le champ `empreintes` avec les
  # autres défauts (#128) ; ses trois champs se lisent par lire_champ(), qui ne
  # traduit pas les noms (`[[` lèverait).
  e <- fiche[["empreintes"]]
  if (!liste_nommee(e) || length(noms_bytes(e))) {
    champ <- c(champ, "empreintes"); lu <- c(lu, decrire_forme(fiche, "empreintes"))
  }
  if (liste_nommee(e)) for (n in c("algorithme", "representation", "donnees")) if (!chaine_unique(lire_champ(e, n))) {
    champ <- c(champ, paste0("empreintes/", n)); lu <- c(lu, decrire_forme(e, n))
  }
  for (n in c("roles", "plan", "provenance")) if (!(n %in% names(fiche))) {
    champ <- c(champ, n); lu <- c(lu, "champ absent")
  }
  # `tables_reference` (ADR 0015, point 4.1) : contrôlé seulement si la
  # version est bien formée et admise ; sinon le contrôle 3 refuse la
  # version (une fiche 4, sans ce champ, est refusée version_fiche_non_admise).
  version_admise <- forme_exacte(v, "integer") && length(v) == 1L && !is.na(v) && v %in% admises
  if (version_admise) {
    ft <- fiche[["tables_reference"]]
    if (!("tables_reference" %in% names(fiche))) {
      champ <- c(champ, "tables_reference"); lu <- c(lu, "champ absent")
    } else if (!is.null(ft)) {
      if (!liste_nommee(ft) || !length(ft) || length(noms_bytes(ft)) || !all(validUTF8(names(ft)))) {
        champ <- c(champ, "tables_reference"); lu <- c(lu, decrire_forme(fiche, "tables_reference"))
      } else if (!identical(enc2utf8(names(ft)), sort(enc2utf8(names(ft)), method = "radix"))) {
        # Clés dans l'ordre de la fiche écrite par le moteur (tri par octets,
        # ADR 0015, point 3.1 ; audit de #73, m1).
        champ <- c(champ, "tables_reference")
        lu <- c(lu, formuler("clés %s hors de l'ordre par octets %s", liste_guillemets(names(ft)),
                             liste_guillemets(sort(enc2utf8(names(ft)), method = "radix"))))
      } else for (k in names(ft)) {
        el <- ft[[k]]
        if (!forme_exacte(el, "list", "names") || !identical(attr(el, "names", exact = TRUE), CHAMPS_TABLE_FICHE)) {
          champ <- c(champ, "tables_reference")
          lu <- c(lu, formuler("élément « %s » : %s, champs %s", sans_controle(k), decrire_forme(ft, k),
                               if (is.null(attr(el, "names", exact = TRUE))) formuler("sans noms")
                               else liste_guillemets(attr(el, "names", exact = TRUE))))
          break
        }
        mal <- c(nom = !chaine_unique(el[["nom"]]),
                 statut = !chaine_unique(el[["statut"]]) || !(el[["statut"]] %in% STATUTS_TABLE),
                 representation = !chaine_unique(el[["representation"]]),
                 empreinte = !chaine_unique(el[["empreinte"]]))
        if (any(mal)) {
          m <- names(mal)[mal][1L]
          champ <- c(champ, "tables_reference")
          lu <- c(lu, formuler("élément « %s », champ « %s » : %s", sans_controle(k), sans_controle(m),
                               decrire_forme(el, m)))
          break
        }
      }
    }
  }
  # `construction_suivie` (ADR 0029, seconde annotation, (z)) : champ toujours
  # présent d'une fiche de suivi, sous la même condition que tables_reference.
  if (version_admise && suivi) {
    cs <- fiche[["construction_suivie"]]
    ec <- if (is.list(cs)) lire_champ(cs, "empreintes")
    if (!("construction_suivie" %in% names(fiche))) {
      champ <- c(champ, "construction_suivie"); lu <- c(lu, "champ absent")
    } else if (!is.null(cs) &&
               !(is.list(ec) && chaine_unique(lire_champ(ec, "resultat")) && chaine_unique(lire_champ(ec, "representation_resultat")))) {
      champ <- c(champ, "construction_suivie"); lu <- c(lu, decrire_forme(fiche, "construction_suivie"))
    }
  }
  # `decalages_age` (ADR 0023, points 4.2 et 4.4 ; #524) : champ toujours
  # présent d'une fiche de construction 7, contrôlé sous la même condition que
  # tables_reference.
  if (version_admise && !suivi) {
    fd <- fiche[["decalages_age"]]
    if (!("decalages_age" %in% names(fiche))) {
      champ <- c(champ, "decalages_age"); lu <- c(lu, "champ absent")
    } else if (!is.null(fd) &&
               (!liste_nommee(fd) || !length(fd) || length(noms_bytes(fd)) || !all(validUTF8(names(fd))) ||
                !identical(enc2utf8(names(fd)), sort(enc2utf8(names(fd)), method = "radix")) ||
                !all(vapply(fd, function(el) forme_exacte(el, "list", "names") &&
                              identical(attr(el, "names", exact = TRUE), CHAMPS_DECALAGES_FICHE) &&
                              all(vapply(el, chaine_unique, NA)), NA)))) {
      champ <- c(champ, "decalages_age"); lu <- c(lu, decrire_forme(fiche, "decalages_age"))
    }
  }
  if (length(champ))
    refus_rejeu("fiche_non_conforme",
                formuler(paste("Fiche non conforme au rejeu : %s. Le rejeu ne lit que ces champs avant",
                                 "%s ; aucun n'est complété ni converti."),
                         paste(formuler("« %s » : %s au lieu de %s", champ, lu, attendus[champ]), collapse = " ; "), appel),
                list(champ = champ, lu = lu, attendu = unname(attendus[champ])))

  # 3. Version de la fiche admise : la version donne le sens des autres champs.
  versions_citees <- paste(formuler("%d", admises), collapse = ", ")
  if (!version_admise) {
    # Version de tablexp de la fiche (décision Q-E d'actuary, reprise de
    # #86) : « absente » si versions manque ou est une liste sans tablexp ;
    # versions[["tablexp"]] d'une liste qui l'a ; versions entier sinon.
    versions <- fiche[["versions"]]
    lus <- list(tablexp = texte_lu(if (is.list(versions)) lire_champ(versions, "tablexp") else versions),
                code = texte_lu(e[["code"]]),
                code_installe = texte_lu(EMPREINTE_CODE))
    refus_rejeu("version_fiche_non_admise",
                formuler(paste("Version de fiche non admise au rejeu : %s %d lue, version(s) admise(s)",
                                 "par ce code : %s. Fiche produite par tablexp %s, empreinte du code %s ; code installé :",
                                 "tablexp %s, empreinte du code %s. Aucune conversion de fiche n'est faite : rejouer",
                                 "cette fiche avec le code dont l'empreinte est celle de la fiche."),
                         champ_version, v, versions_citees,
                         sans_controle(lus$tablexp), sans_controle(lus$code),
                         as.character(utils::packageVersion("tablexp")), sans_controle(lus$code_installe)),
                c(list(lu = v, admises = admises), lus))
  }

  # 3 bis. Argument construction (ADR 0029, seconde annotation, (z)) : reçu si et
  #    seulement si la fiche porte construction_suivie.
  fiche_construction <- if (suivi) fiche[["construction_suivie"]]
  empreinte_suivie <- if (!is.null(fiche_construction)) lire_champ(lire_champ(fiche_construction, "empreintes"), "resultat")
  if (is.null(fiche_construction) && !is.null(construction))
    refus_rejeu("construction_inattendue",
                formuler(paste("Rejeu : un objet construction est reçu, alors que la fiche n'en demande pas (fiche de",
                               "construction, ou suivi d'une table de l'argument tables_reference). Laisser l'argument",
                               "construction à NULL.")),
                list(champ = "construction_suivie", lu = class(construction), attendu = "NULL"))
  if (!is.null(fiche_construction) && is.null(construction))
    refus_rejeu("construction_suivie_absente",
                formuler(paste("Rejeu : la fiche décrit le suivi de la table d'un objet construction, et l'argument",
                               "construction est vide. Passer l'objet construction conservé lors du suivi, dont l'empreinte",
                               "du résultat est %s."), valeur_message(empreinte_suivie)),
                list(champ = "construction_suivie", lu = "NULL", attendu = empreinte_suivie))

  # 4. et 5. Algorithme et représentation de l'empreinte des données.
  if (!identical(e[["algorithme"]], ALGORITHME_EMPREINTE))
    refus_rejeu("algorithme_empreinte_inconnu",
                formuler(paste("Algorithme d'empreinte « %s » lu dans la fiche, « %s » attendu : ce code ne calcule",
                                 "l'empreinte des données que par cet algorithme ; aucune comparaison n'est possible."),
                         sans_controle(e[["algorithme"]]), ALGORITHME_EMPREINTE),
                list(lu = e[["algorithme"]], attendu = ALGORITHME_EMPREINTE))
  if (!identical(e[["representation"]], ENTETE_CANONIQUE))
    refus_rejeu("representation_non_admise",
                formuler(paste("Représentation canonique « %s » lue dans la fiche, « %s » attendue : ce code calcule",
                                 "l'empreinte des données sous cette seule définition, et une empreinte d'une autre",
                                 "définition ne lui est jamais égale ; aucune conversion n'est faite."),
                         sans_controle(e[["representation"]]), ENTETE_CANONIQUE),
                list(lu = e[["representation"]], attendu = ENTETE_CANONIQUE))

  # 6. Entrées de construire_table(), ou de suivre_experience() : première couche
  #    de ses contrôles (controler_plan_roles(), partagée, #82 ;
  #    controler_plan_roles_suivi(), #661) ; les refus gardent leur
  #    module et leur message (celui d'un suivi, refus_du_suivi()).
  #    Requise avant l'empreinte des données (7) et les tables de la
  #    fiche (7 bis).
  roles <- fiche[["roles"]]
  entrees <- if (suivi) refus_du_suivi(controler_plan_roles_suivi(donnees, roles, fiche[["plan"]], fiche[["provenance"]]))
             else controler_plan_roles(donnees, roles, fiche[["plan"]], fiche[["provenance"]])
  plan <- entrees$plan
  recette <- entrees$recette

  # 7. Empreinte des données reçues contre celle de la fiche.
  empreinte <- empreinte_donnees(donnees, roles)
  if (!identical(empreinte, e[["donnees"]]))
    refus_rejeu("empreinte_donnees_discordante",
                formuler(paste("Empreinte des données discordante : %s lue dans la fiche, %s recalculée sur les",
                                 "données reçues (%d lignes). L'empreinte porte sur la représentation « %s » des",
                                 "colonnes des rôles de la fiche (%s), lignes dans l'ordre reçu : un autre ordre des",
                                 "lignes, une valeur ou un type de colonne différents suffisent à la changer ; les",
                                 "colonnes hors rôles n'y entrent pas."),
                         sans_controle(e[["donnees"]]), empreinte, .row_names_info(donnees, 2L),
                         ENTETE_CANONIQUE, liste_guillemets(unname(roles))),
                list(lu = e[["donnees"]], attendu = empreinte, lignes = .row_names_info(donnees, 2L),
                     colonnes = unname(roles)))

  # 7 bis. Tables de référence (ADR 0015, point 4.2) : reçues ou relues dans
  #    le package, empreinte de chacune contre la fiche. Le contrôle 1.3 sur
  #    la liste assemblée et les contrôles d'entrée des étapes qui lisent une
  #    table (positionnement, validation ; ancien 7 ter) sont faits une fois,
  #    par construire_table() (8), avant toute étape (#82 ; #164, point 2).
  tr <- controler_tables_rejeu(fiche[["tables_reference"]], tables_reference, texte_lu(e[["code"]]), suivi = suivi)
  # 7 ter. Décalages d'âge nommés par la fiche (ADR 0023, point 4.4 ; #524) :
  #    ensemble des noms égal à celui des décalages nommés par le plan
  #    canonique, puis relus dans le package installé, identité comparée à
  #    celle de la fiche ; ligne propre du bilan (ligne 9, decalages_age ;
  #    ADR 0012, annotation (e)) : « conforme », ou « sans objet » si le plan
  #    ne nomme aucun décalage (fiche$decalages_age alors NULL). Fiche de suivi :
  #    identité de la construction suivie, à la même ligne du bilan.
  d_plan <- plan[["etapes"]][["comparaison"]][["decalages"]]
  noms_plan <- if (is.null(d_plan)) character(0) else sort(enc2utf8(unique(d_plan[d_plan != DECALAGES_AUCUN])), method = "radix")
  dr <- if (suivi) controler_construction_rejeu(fiche_construction, construction)
        else controler_decalages_rejeu(fiche[["decalages_age"]], noms_plan, texte_lu(e[["code"]]))
  if (is.null(dr))
    dr <- list(attendu = texte_moteur("aucun décalage relu (fiche/decalages_age : NULL)"), lu = "NULL",
               verdict = texte_moteur("sans objet (fiche$decalages_age NULL)"))
  else if (!suivi) dr$verdict <- texte_moteur("conforme")

  # 8. Construction ou suivi, une seule fois, sur les rôles, le plan et la
  #    provenance de la fiche, et les tables assemblées.
  x <- if (suivi) suivre_experience(donnees, roles, fiche[["plan"]], fiche[["provenance"]], tr$tables, construction)
       else construire_table(donnees, roles, fiche[["plan"]], fiche[["provenance"]], tr$tables)
  r <- x$fiche
  if (!identical(r$empreintes$donnees, empreinte))
    stop("rejouer_fiche() : empreinte des données de la construction différente de celle du rejeu (erreur de programmation).",
         call. = FALSE)
  # Comparaison par clé (audit de #73, m1) : la fiche rendue range les clés
  # triées, tr$empreintes suit la fiche reçue.
  emp_rendues <- vapply(r$tables_reference, function(t) t$empreinte, "")
  if (!setequal(names(emp_rendues), names(tr$empreintes)) ||
      !identical(unname(emp_rendues[names(tr$empreintes)]), unname(tr$empreintes)))
    stop("rejouer_fiche() : empreintes des tables de la construction différentes de celles du rejeu (erreur de programmation).",
         call. = FALSE)
  if (suivi && !identical(r$construction_suivie$empreintes$resultat, dr$empreinte))
    stop("rejouer_fiche() : empreinte de la construction suivie différente de celle du rejeu (erreur de programmation).",
         call. = FALSE)

  # Bilan : 9 contrôles (passés), puis 7 témoins. Tout texte composé qui mêle
  # un littéral non ASCII à une valeur citée (marquée UTF-8) est formé par
  # formuler() (lignes 1 et 6), ou par paste() de morceaux déjà marqués
  # (texte_moteur(), citations : verdicts « différente : … » des lignes 11 à
  # 13 et 16) : un littéral non marqué collé à une citation marquée
  # s'écrirait « <c3><a9> » sous la locale C, et texte_moteur() après coup
  # viendrait trop tard (mesuré, #86 ; #127 ; tests/controles/locale_c.R,
  # noms non ASCII de la fiche, classe des données et provenance). Les
  # comparaisons sont faites sur les valeurs brutes, avant tout marquage ; les
  # valeurs lues viennent de lire_fiche() ou de x$fiche, au codage déjà
  # déterminé ; l'effet est mesuré identique sous C et C.UTF-8
  # (tests/controles/locale_c.R, bilan de R1) ; l'écart ne s'étend à aucune
  # comparaison.
  # Toute valeur ou tout nom de la fiche écrit dans une cellule du bilan est
  # cité par la règle unique neutraliser_citation() (#142), sous la forme F307
  # (citer_chaine(), #307, #305) : valeurs des lignes 6, 9 à 12, 14 à 16 par
  # sans_controle(texte_lu(v)), paires_lues(), texte_empreinte_lue(),
  # citer_fichiers_lus() ou citer_valeur_lue() ; clés de tables_reference de la
  # ligne 8 (empreintes recalculée et lue) et de la ligne 16, et segments des
  # chemins des verdicts des lignes 11 à 13 (champs_differents()) et 16
  # (temoin_catalogue()), par citer_segment(), contexte « segment » de F307
  # (#298 : un segment à séparateur est entre « … » ; #305 : NA écrit nu). Une
  # chaîne « bytes » y est écrite sous son repère (sinon sprintf() et
  # write.csv() du bilan lèveraient une erreur R), un caractère de contrôle
  # <U+XXXX>, un octet invalide <xx> : une ligne par cellule, UTF-8 valide.
  # Les lignes 1 à 5, 7 à 9 ne reçoivent que des valeurs refusées plus haut
  # si elles sont « bytes » ou invalides (contrôles 2 à 7 bis) ou recalculées
  # par le moteur ; la ligne 6, le nom du fichier de
  # la provenance, que controler_provenance() ne contraint pas, est cité ; la
  # ligne 16, valeurs des métadonnées des tables embarquées (source,
  # forme_origine, parametres, que le contrôle 2 ne contraint pas), par
  # temoin_catalogue().
  # Empreinte(s) de fichier de la fiche, témoin 15, et noms des fichiers de la
  # provenance (qui a passé controler_provenance()), ligne 6 : par
  # citer_fichiers_lus() (#307) : k >= 2 éléments (provenance de k fichiers,
  # #181 ; M332) chacun entre « … », NA écrit nu, dans l'ordre de la fiche ;
  # k = 1 en contexte « valeur_isolee » (chaîne nue sauf caractère ou mot
  # réservé) ; toute autre valeur par sans_controle(texte_lu()).
  ef <- e[["fichier"]]
  fichiers_lus <- citer_fichiers_lus(ef)
  pf <- fiche[["provenance"]][["fichier"]]
  provenance_lue <- if (is.null(fiche[["provenance"]])) "NULL" else citer_fichiers_lus(pf)
  conforme <- texte_moteur("conforme")
  forme <- texte_moteur("contrôle de forme")
  exacte <- texte_moteur("comparaison exacte")
  securite <- texte_moteur("exacte ; sans rôle de sécurité")
  # Témoin 16 (catalogue, #267) : régime lu sur le verdict de la ligne 10.
  verdict_code <- verdict_chaines(EMPREINTE_CODE, e[["code"]])
  tc <- temoin_catalogue(tr$ecarts, verdict_code)
  bilan <- data.frame(
    controle = c("nature_arguments", "forme_fiche", champ_version, "algorithme_empreinte", "representation",
                 if (suivi) "entrees_suivi" else "entrees_construction", "empreinte_donnees", "tables_reference",
                 if (suivi) "construction_suivie" else "decalages_age", "temoin_code", "temoin_versions",
                 "temoin_plateforme", "temoin_fiche", "temoin_empreinte_resultat", "temoin_empreinte_fichier",
                 "temoin_catalogue"),
    attendu = c(texte_moteur("fiche : liste nommée ; donnees : data.frame"),
                texte_moteur(paste(champ_version, ": integer de longueur 1, non NA, sans attribut ;",
                                   "empreintes/algorithme, empreintes/representation, empreintes/donnees :",
                                   "chaînes uniques ; roles, plan, provenance : présents ; tables_reference : NULL ou",
                                   if (suivi) "liste nommée par clé (sept champs) ; construction_suivie : NULL ou liste"
                                   else "liste nommée par clé (sept champs)")),
                versions_citees, ALGORITHME_EMPREINTE, ENTETE_CANONIQUE,
                texte_moteur(paste(if (suivi) "valider_plan_suivi(), valider_plan(), controler_roles(), recette et convention,"
                                   else "valider_plan(), controler_roles(), recette et convention,",
                                   "controler_matrice_recette(), controler_provenance() : aucun refus")),
                empreinte, tr$attendu, dr$attendu, texte_lu(EMPREINTE_CODE), paires_lues(r$versions), paires_lues(r$plateforme),
                texte_moteur(paste("fiche rendue par", paste0(appel, ","), "hors versions, plateforme,",
                                   "empreintes/resultat, empreintes/code, empreintes/statut_resultat_code")),
                texte_lu(r$empreintes$resultat),
                texte_moteur("non recalculée par le moteur (couche de lecture, E4.4)"), tc[["attendu"]]),
    lu = c(formuler("fiche : liste nommée de %d champs ; donnees : classe %s, %d lignes, %d colonnes",
                    length(fiche), paste(sans_controle(class(donnees)), collapse = "/"),
                    .row_names_info(donnees, 2L), longueur_lue(donnees)),
           texte_moteur("champs lus de la forme attendue"),
           sprintf("%d", v), e[["algorithme"]], e[["representation"]],
           # provenance_lue : NULL écrit « NULL », sinon citer_fichiers_lus()
           # (#307), insérée par %s (#299).
           formuler("étapes : %s ; rôles : %s ; recette : %s ; provenance : %s",
                    paste(sans_controle(names(plan[["etapes"]])), collapse = ", "),
                    paste(sans_controle(names(roles)), collapse = ", "), sans_controle(recette$recette),
                    provenance_lue),
           e[["donnees"]], tr$lu, dr$lu, texte_empreinte_lue(e[["code"]]), paires_lues(fiche[["versions"]]),
           paires_lues(fiche[["plateforme"]]), texte_moteur("fiche reçue, même périmètre"),
           texte_empreinte_lue(e[["resultat"]]), fichiers_lus, tc[["lu"]]),
    verdict = c(rep(conforme, 8L), dr$verdict,
                verdict_code,
                verdict_liste(r$versions, fiche[["versions"]], "versions"),
                verdict_liste(r$plateforme, fiche[["plateforme"]], "plateforme"),
                verdict_chemins(perimetre_temoin_fiche(r), perimetre_temoin_fiche(fiche), "fiche"),
                verdict_chaines(r$empreintes$resultat, e[["resultat"]]),
                texte_moteur("non vérifiée"), tc[["verdict"]]),
    statut = c(forme, forme, exacte, exacte, exacte, texte_moteur("contrôles délégués aux modules"), securite,
               securite, securite, securite, exacte, exacte, exacte, texte_moteur("témoin, même machine seulement"),
               texte_moteur("reprise de la fiche, non vérifiée par le moteur"), tc[["statut"]]),
    stringsAsFactors = FALSE)
  structure(if (suivi) list(suivi = x, bilan = bilan) else list(construction = x, bilan = bilan), class = "rejeu")
}
