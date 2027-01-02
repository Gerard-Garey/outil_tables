# -----------------------------------------------------------------------------
#  tests/reference/outils_reference.R : outillage des références de
#  non-régression (issue #17 ; ADR 0009, corps et annotations du 17/10/2026)
#
#  Chargé par tests/test_reproductibilite.R, produire_references.R et
#  comparer_references.R par charger_utf8() (parse(encoding = "UTF-8") : les
#  littéraux non ASCII de l'outillage sont marqués UTF-8 quelle que soit la
#  locale, mesuré en C et C.UTF-8) ; R de base, sans évaluation de code à la
#  lecture (ni source(), ni eval(parse()), ni dget() sur un fichier de
#  référence).
#
#  Chaînes (ADR 0007, point 9.3) : toute chaîne écrite passe par
#  utf8_ou_refus(), qui applique la règle de tablexp:::octets_chaines() (une
#  chaîne au codage « bytes », non UTF-8 valide, ou non ASCII non marquée
#  dans une session ni UTF-8 ni latin-1 est refusée, jamais convertie).
#
#  - plans_reference(), jeu_reference(), jeu_reference_defauts(),
#    agregats_reference(), stocks_reference(), stocks_multi_reference(),
#    multi_reference() : plans de référence et leurs entrées (points 4.1 et
#    4.3 ; R6 : première annotation, (b) ; R7 : #32 ;
#    R8 : #166, avec `tables_reference`, table importée en valeurs
#    littérales ; R9 : #166, avec `entree`, une entrée par plan, annotation du
#    07/11/2026, (d) ; R10 : #167, positionnement par SMR et validation de la
#    table positionnée ; R11 : #168, test d'homogénéité entre segments ;
#    R12 : #168, le même test sous H0 vraie ; R13 : #169, recette agrégats,
#    entrée agregats_reference() ; R14 : #180, recette stocks successifs,
#    entrée stocks_reference() ; R15 à R17 : B19, lissage de
#    Whittaker-Henderson (#223, #225), coherence_regularite (#144) et
#    validation de la table lissée (#224) ; R18 : #430, fermeture de
#    Denuit-Goderniaux ; R19 : #431, Kannisto K2 ; R20 : #433, type
#    Coale-Kisker ; R21 : #450, table unique par combinaison en l_x ; R22 :
#    #491 et #484, population regroupée ; R23 : #524, comparaison à des
#    tables de référence (table finale de R19, fermée), avec validité et
#    usage déclarés, tables embarquées lues par tables_reference_r23() ;
#    R24 : #524, le plan de R23 sans fermeture (table finale de R15, non
#    fermée ; M898) ; R25 : #530, le plan de R18 avec une marge sur q_x ;
#    R26 : #530 et #485, le plan de R21 avec une structure par sexe déclarée
#    et une marge sur l'intensité ; R27 : #529 et #530, le plan de R23 avec
#    la fermeture de Kannisto K1 de deux tables de comparaison et une marge
#    neutre ; R28 : #588, le plan de R10 sous la méthode brass, sur TD 88-90
#    embarquée (clé td, tables_reference_td()) ; R29 : #589, le plan de R28
#    sous la méthode glm_reference ; R30 : #190, le plan de R14 sur des stocks
#    à plusieurs contrats par tête, réunis par tête, entrée
#    stocks_multi_reference() ; R31 : #190, le même jeu propre en lignes,
#    entrée multi_reference() ; R32 : #627, taux bruts pondérés par les
#    montants sur le jeu de R1, entrée montants_reference() ; R33 : #632 et
#    #633, la même entrée, positionnement par SMR pondéré par les montants,
#    fermeture, cohérence et validation pondérées ; R34 et R35 : #644,
#    étape incertitude (bootstrap par têtes), sur l'entrée de R30 et sur le
#    plan de R18 ; R36 : #531, le plan de R35 avec une marge par quantile du
#    bootstrap, sous un usage déclaré ; plans de méthode,
#    point 5.2) ;
#  - plans_suivi_reference(), jeu_suivi_reference() : plans de suivi
#    d'expérience R37 et R38 (R39 : son entrée est jeu_suivi_generation_reference(),
#    #663) et leur entrée commune (ADR 0029, seconde
#    annotation, (ae) ; #661), hors de plans_reference(), dont les lecteurs
#    appellent construire_table() ; tous_plans_reference() réunit les deux ;
#  - tirer_entree(nom), entrees_des_plans(plans) : tirage de l'entrée d'un
#    plan, chaque entrée distincte une seule fois ;
#  - aplatir_construction(x) : objet `construction` ou `suivi` -> grandeurs (chemin,
#    type, valeurs), moins `execution`, `fiche$versions`, `fiche$plateforme`
#    (point 1.1) et, dans un suivi, `fiche$construction_suivie$version_tablexp`
#    (annotation du 31/12/2026, (b)) ; valeurs de fiche/empreintes/resultat et
#    /code, et des deux mêmes empreintes de la construction suivie, remplacées
#    par le jeton "<md5>" si et seulement si elles ont la forme ^[0-9a-f]{32}$
#    (CHEMINS_JETON_MD5 ; annotation du 20/10/2026, seconde, #67) ; tables de lignes de RESUMES_PAR_EMPREINTE résumées par
#    @lignes et @empreinte (point 1.2) ; lignes @ de structure (point 2.3) ;
#    refus d'écriture (condition de classe `refus_reference`, chemin fautif)
#    sur toute classe ou tout attribut hors format ;
#  - ecrire_reference(grandeurs, fichier, entete) : TSV UTF-8, LF, octet par
#    octet, valeurs par tablexp:::ecrire_valeurs() en forme « texte »
#    (doubles en %.17g ; ADR 0007, point 9.3 ; ADR 0011, point 7) ;
#  - lire_reference(fichier) : lecture stricte (tout double hors de la forme
#    de `%.17g` est refusé ; hors Windows, tout texte différent de
#    sprintf("%.17g") de la valeur lue l'est aussi : double_lu()) ; aller-retour
#    exact (point 2.4) ;
#  - TOLERANCES, tolerance_de(chemin) : classes de tolérance, clé qualifiée
#    `<table>/<colonne>` prioritaire, recherche par le suffixe le plus long
#    (seconde annotation, (a)) ;
#  - comparer_references(reference, obtenu, tolerances, echelles, constats) :
#    empreinte des données en premier (point 3.2), structure exacte (point
#    3.1), valeurs élément par élément (point 3.3 ; seconde annotation, (c)) ;
#    un double sans classe est un échec (point 3.4) ; éléments couverts par
#    ECHELLES_ABSOLUES jugés par la règle absolue |a - b| <= tau x facteur x S
#    (S lue côté référence ; déclaration invalide : échec, jamais de repli ;
#    S = 0 admise, sous une référence nulle et comparaison exacte, aux seules
#    lignes à `echelle_nulle` ; #542),
#    et, si `constats` (chemins du plan, passés par la batterie seule en
#    régime de constat) n'est pas vide, requalification en « constat hors
#    plateforme de référence » sous condition de cause (ADR 0009, annotation
#    du 26/11/2026, (b) et (f) ; #243) ; strict par défaut ;
#  - echelle_de(), CLASSES_ABSOLUES, ECHELLES_ABSOLUES,
#    CONSTATS_HORS_PLATEFORME, VALIDATION_HORS_TABLE_LISSEE,
#    regime_comparaison(plateforme, entete), verrou_regimes(regimes) : règle
#    absolue, déclarations, régime de comparaison et son verrou (même
#    annotation, (b), (f) 2 et 3, (g) 3) ; échelle déclarée des résidus de
#    la validation et invariant (xi) des facteurs de cellule,
#    violation_facteur_cellule() (annotation du 29/11/2026, (b) et (d) ;
#    #385) ;
#  - garde_qx_imprimes(qx, tables) : garde exacte des q recopiés dans
#    comparaison/resultat/qx, lignes imprimee et lignes de conjonction
#    (étape P4 de B59, Q-A1 : qx_comparaison en 1e-12, compensée par cette
#    garde) ;
#  - imprimer_comparaison(r) : impression du point 3.5 (régime, compteurs
#    des constats et des déclarations d'échelle invalides, une ligne par
#    classe absolue ; annotation du 26/11/2026, (g) 1) ;
#  - references_orphelines(dossier) : fichiers sans plan (point 3.7) ;
#  - regle_mode(), controle_bascule(), sortie_interdite() : règles des modes
#    du workflow (point 5.2) et garde du dossier de sortie (point 9.4,
#    portable : forme_chemin()), appliquées par produire_references.R ;
#  - identifiant_plateforme(racine) : bloc de tests/controles/plateforme.R
#    (ADR 0008, point 5), pour l'en-tête (point 2.2).
#
#  Décision d'implémentation (signalée à actuary) : un vecteur atomique nommé
#  (fiche/roles, fiche/generateur) porte, comme une liste, sa ligne
#  `chemin/@noms` ; sans elle, un changement de noms passerait inaperçu.
# -----------------------------------------------------------------------------

# Chargement d'un fichier de l'outillage, littéraux marqués UTF-8 (même
# fonction, recopiée, dans les scripts qui chargent celui-ci).
charger_utf8 <- function(fichier, envir) {
  for (e in parse(fichier, encoding = "UTF-8", keep.source = FALSE)) eval(e, envir)
  invisible(envir)
}

FORMAT_REFERENCE <- "tablexp reference 1"
CHEMIN_EMPREINTE_DONNEES <- "fiche/empreintes/donnees"
# Comparaison de forme (ADR 0009, annotation du 20/10/2026, seconde ; #67) :
# les seuls chemins dont la valeur est remplacée par JETON_MD5, liste
# fermée, jamais une règle générique sur la forme hexadécimale (condition 1 :
# fiche/empreintes/donnees et les lignes @empreinte restent comparées en
# valeur). Valeurs réelles dans l'en-tête, hors comparaison (condition 2). Les
# deux derniers, propres à une fiche de suivi : empreintes de la construction
# suivie, qui varient pour les mêmes raisons (annotation du 31/12/2026, (a) ;
# #661) ; son empreinte des données reste comparée en valeur ((c)).
CHEMINS_JETON_MD5 <- c("fiche/empreintes/resultat", "fiche/empreintes/code",
                       "fiche/construction_suivie/empreintes/resultat", "fiche/construction_suivie/empreintes/code")
JETON_MD5 <- "<md5>"
CHEMIN_REPRESENTATION <- "fiche/empreintes/representation"
CHEMIN_RESUMES <- "etapes/donnees/resultat"
RESUMES_PAR_EMPREINTE <- c("lignes_conservees", "numeros_conserves", "lignes_exclues",
                           "observations", "observation_des_lignes", "paliers")
TYPES_REFERENCE <- c("double", "integer", "logical", "character", "Date", "factor", "NULL")

# Classes de tolérance (ADR 0009, point 3.4 et seconde annotation, (b)) ;
# 0 : classe exacte (égalité élément par élément par identical()). Seules
# les grandeurs de type double consultent cette table ; les autres types et
# les lignes @ sont exacts par leur type. Toute modification est annotée
# dans l'ADR 0009, datée, avec l'avis d'actuary (point 9.3).
# Classe `optimisation` (ADR 0009, annotation du 12/11/2026, (b) ; #225) :
# 1e-3, constat de mesure (dix fois l'écart maximal mesuré sous perturbation
# de l'ordre de l'arrondi, 3,88e-5, arrondi à la décimale supérieure),
# chemins `lissage/*` seuls (M416, option (delta)) ; jugement
# d'actuary-approfondi du 12/11/2026 sous M420, (4).
CLASSES_TOLERANCE <- c(exacte = 0, "1e-14" = 1e-14, "1e-12" = 1e-12, "1e-10" = 1e-10, optimisation = 1e-3)
# Aucune clé pour une grandeur de type integer (quatrième annotation, (b)) :
# une clé la classerait aussi si elle redevenait double, et masquerait ce
# retour à doubles_sans_tolerance().
TOLERANCES <- c(
  # Aucune clé nue (#175) : toute clé commence par le nom de l'étape
  # (`donnees`, `exposition`, `brut`, `lissage`, `positionnement`, `fermeture`,
  # `homogeneite`, `coherence_regularite`, `validation`,
  # `importance_exclusions`, `table_unique`, `comparaison`), par `table/` (table finale, #430) ou par
  # `fiche/` (écho du plan et des hypothèses : fiche/plan/…,
  # fiche/hypotheses_<étape>/…). Une colonne de même nom d'une étape ultérieure
  # (#167, #168) ne reçoit ainsi aucune classe sans contrôle de complétude
  # (point 3.4) ; les invariants de test_reproductibilite.R le contrôlent.
  # Étapes exposition et brut (R1 à R9). Classes par nature de calcul.
  # exacte : doubles à valeur entière ou déclarée (point 3.4)
  "exposition/resultat/exposition/exposition_jours" = 0,
  "exposition/diagnostics/exposition_jours" = 0,
  # R14 (#180, recette stocks successifs) : jours de l'exposition imputée sous
  # l'hypothèse d'entrée « milieu », somme de différences de jours entiers
  # (R/exposition.R, fenetres_stocks_successifs()), exacte comme
  # exposition_jours.
  "exposition/diagnostics/exposition_imputee_jours" = 0,
  "exposition/parametres/delai_declaration" = 0, "fiche/plan/delai_declaration" = 0,
  "brut/parametres/niveau" = 0, "brut/niveau" = 0, "fiche/hypotheses_brut/niveau" = 0,
  "brut/parametres/tolerance_effectif" = 0, "fiche/hypotheses_brut/tolerance_effectif" = 0,
  # 1e-12 : somme d'un grand nombre de termes dont l'ordre suit celui des lignes
  # reçues (#496, décision du mainteneur du 09/12/2026 ; marge >= 10 à 1e-12
  # mesurée par tests/mesures/regle_absolue_permutation.R 497, 23 permutations)
  "exposition/resultat/exposition/exposition_centrale" = 1e-12,
  "exposition/resultat/exposition/complement_initial_cellule" = 1e-12,
  "exposition/resultat/exposition/complement_initial_fenetre" = 1e-12,
  # R13 (#169, recette agrégats ; avis d'actuary) : exposition initiale
  # déclarée, sommée par cellule (seam cellules), 1e-14 ; poids des exclusions
  # de l'étape donnees (diagnostic Q6 ; table vide dans R13, sans exclusion) :
  # evenements, sommes d'entiers sur les cellules sans motif de valeur
  # (R/donnees.R, observations_agregats()), exacte ; expositions, sommes de
  # valeurs reçues, 1e-14.
  "exposition/resultat/exposition/exposition_initiale" = 1e-14,
  "donnees/diagnostics/releves/poids_exclusions/evenements" = 0,
  "donnees/diagnostics/releves/poids_exclusions/exposition_centrale" = 1e-14,
  "donnees/diagnostics/releves/poids_exclusions/exposition_initiale" = 1e-14,
  # 1e-12 : grandeurs pondérées par les montants (R32, #627 ; ADR 0027, point
  # 11.2 ; avis d'actuary-approfondi des 23 et 24/12/2026) : sommes d'un grand
  # nombre de termes et fonctions spéciales. Sous des montants entiers, onze de
  # ces grandeurs sont exactes ; la clé vaut aussi pour des montants non entiers.
  "exposition/resultat/exposition/exposition_jours_ponderee" = 1e-12,
  "exposition/resultat/exposition/exposition_centrale_ponderee" = 1e-12,
  "exposition/resultat/exposition/evenements_ponderes" = 1e-12,
  "exposition/resultat/exposition/somme_carres_montants" = 1e-12,
  "exposition/resultat/exposition/montant_maximal" = 1e-12,
  "exposition/diagnostics/exposition_jours_ponderee" = 1e-12,
  "exposition/diagnostics/evenements_ponderes" = 1e-12,
  "brut/resultat/poisson_pondere/exposition_centrale_ponderee" = 1e-12,
  "brut/resultat/poisson_pondere/evenements_ponderes" = 1e-12,
  "brut/resultat/poisson_pondere/somme_carres_montants" = 1e-12,
  "brut/resultat/poisson_pondere/montant_maximal" = 1e-12,
  "brut/resultat/poisson_pondere/taux" = 1e-12,
  "brut/resultat/poisson_pondere/borne_inf_fay_feuer" = 1e-12,
  "brut/resultat/poisson_pondere/borne_sup_fay_feuer" = 1e-12,
  "brut/resultat/poisson_pondere/borne_inf_asymptotique" = 1e-12,
  "brut/resultat/poisson_pondere/borne_sup_asymptotique" = 1e-12,
  "brut/resultat/poisson_pondere/probabilite" = 1e-12,
  "brut/resultat/poisson_pondere/probabilite_borne_inf_fay_feuer" = 1e-12,
  "brut/resultat/poisson_pondere/probabilite_borne_sup_fay_feuer" = 1e-12,
  "brut/resultat/poisson_pondere/probabilite_borne_inf_asymptotique" = 1e-12,
  "brut/resultat/poisson_pondere/probabilite_borne_sup_asymptotique" = 1e-12,
  "brut/resultat/poisson_pondere/concentration_montant" = 1e-12,
  "brut/resultat/poisson_pondere/deces_effectifs" = 1e-12,
  # Positionnement, fermeture et validation pondérés par les montants (R33,
  # #632, #633 ; spécification d'actuary-approfondi du 24/12/2026, § 8, noms de
  # ses corrections, § 2.1) : 71 clés posées avant la création de R33.
  # 1e-12 : sommes d'un grand nombre de termes, rapports et bornes (gamma,
  # log-normal), images par q = 1 - (1 - q~)^theta.
  "positionnement/resultat/smr_pondere/evenements_ponderes" = 1e-12,
  "positionnement/resultat/smr_pondere/attendus_ponderes" = 1e-12,
  "positionnement/resultat/smr_pondere/somme_carres_montants" = 1e-12,
  "positionnement/resultat/smr_pondere/montant_maximal" = 1e-12,
  "positionnement/resultat/smr_pondere/smr" = 1e-12,
  "positionnement/resultat/smr_pondere/borne_inf_fay_feuer" = 1e-12,
  "positionnement/resultat/smr_pondere/borne_sup_fay_feuer" = 1e-12,
  "positionnement/resultat/smr_pondere/borne_inf_asymptotique" = 1e-12,
  "positionnement/resultat/smr_pondere/borne_sup_asymptotique" = 1e-12,
  "positionnement/resultat/smr_pondere/concentration_montant" = 1e-12,
  "positionnement/resultat/smr_pondere/deces_effectifs" = 1e-12,
  "positionnement/resultat/cellules_montants/evenements_ponderes" = 1e-12,
  "positionnement/resultat/cellules_montants/exposition_centrale_ponderee" = 1e-12,
  "positionnement/resultat/cellules_montants/attendus_ponderes" = 1e-12,
  "positionnement/resultat/cellules_montants/somme_carres_montants" = 1e-12,
  "positionnement/resultat/cellules_montants/montant_maximal" = 1e-12,
  "positionnement/resultat/table_positionnee/borne_inf_fay_feuer" = 1e-12,
  "positionnement/resultat/table_positionnee/borne_sup_fay_feuer" = 1e-12,
  "positionnement/diagnostics/evenements_ponderes_sans_attendu" = 1e-12,
  "positionnement/diagnostics/evenements_ponderes_hors_plage" = 1e-12,
  "positionnement/diagnostics/evenements_ponderes_total" = 1e-12,
  "fermeture/resultat/observations_ages_ponderees/evenements_ponderes" = 1e-12,
  "fermeture/resultat/observations_ages_ponderees/exposition_centrale_ponderee" = 1e-12,
  "fermeture/resultat/observations_ages_ponderees/somme_carres_montants" = 1e-12,
  "fermeture/resultat/observations_ages_ponderees/montant_maximal" = 1e-12,
  "fermeture/resultat/observations_groupes_ponderees/evenements_ponderes" = 1e-12,
  "fermeture/resultat/observations_groupes_ponderees/exposition_centrale_ponderee" = 1e-12,
  "fermeture/resultat/observations_groupes_ponderees/somme_carres_montants" = 1e-12,
  "fermeture/resultat/observations_groupes_ponderees/montant_maximal" = 1e-12,
  "fermeture/resultat/observations_groupes_ponderees/concentration_montant" = 1e-12,
  "fermeture/resultat/observations_groupes_ponderees/deces_effectifs" = 1e-12,
  "validation/resultat/cellules_montants/evenements_ponderes" = 1e-12,
  "validation/resultat/cellules_montants/exposition_centrale_ponderee" = 1e-12,
  "validation/resultat/cellules_montants/attendus_ponderes" = 1e-12,
  "validation/resultat/cellules_montants/somme_carres_montants" = 1e-12,
  "validation/resultat/cellules_montants/montant_maximal" = 1e-12,
  "validation/resultat/rapport_oa_pondere/evenements_ponderes" = 1e-12,
  "validation/resultat/rapport_oa_pondere/attendus_ponderes" = 1e-12,
  "validation/resultat/rapport_oa_pondere/somme_carres_montants" = 1e-12,
  "validation/resultat/rapport_oa_pondere/montant_maximal" = 1e-12,
  "validation/resultat/rapport_oa_pondere/rapport_oa" = 1e-12,
  # Quatre bornes NA sous la relation positionnee de R33 (rapport égal à 1 par
  # construction) : classe de complétude (point 3.4).
  "validation/resultat/rapport_oa_pondere/borne_inf_fay_feuer" = 1e-12,
  "validation/resultat/rapport_oa_pondere/borne_sup_fay_feuer" = 1e-12,
  "validation/resultat/rapport_oa_pondere/borne_inf_asymptotique" = 1e-12,
  "validation/resultat/rapport_oa_pondere/borne_sup_asymptotique" = 1e-12,
  "validation/resultat/rapport_oa_pondere/concentration_montant" = 1e-12,
  "validation/resultat/rapport_oa_pondere/deces_effectifs" = 1e-12,
  "validation/resultat/sous_groupes_ponderes/evenements_ponderes" = 1e-12,
  "validation/resultat/sous_groupes_ponderes/attendus_ponderes" = 1e-12,
  "validation/resultat/sous_groupes_ponderes/somme_carres_montants" = 1e-12,
  "validation/resultat/sous_groupes_ponderes/montant_maximal" = 1e-12,
  "validation/resultat/sous_groupes_ponderes/part_attendus" = 1e-12,
  "validation/resultat/sous_groupes_ponderes/rapport_oa" = 1e-12,
  "validation/resultat/sous_groupes_ponderes/concentration_montant" = 1e-12,
  "validation/resultat/sous_groupes_ponderes/concentration_montant_reste" = 1e-12,
  "validation/resultat/sous_groupes_ponderes/deces_effectifs" = 1e-12,
  "validation/diagnostics/evenements_ponderes_sans_attendu" = 1e-12,
  "validation/diagnostics/evenements_ponderes_hors_plage" = 1e-12,
  "validation/diagnostics/evenements_ponderes_total" = 1e-12,
  # 1e-10 : bornes du rapport d'une partie d'un segment (quantiles bêta) ;
  # écart relatif d'au plus 2,1e-13 sous une perturbation des entrées de 2e-14
  # (constat de mesure d'actuary-approfondi) : marge 5 à 1e-12.
  "validation/resultat/sous_groupes_ponderes/borne_inf_fay_feuer" = 1e-10,
  "validation/resultat/sous_groupes_ponderes/borne_sup_fay_feuer" = 1e-10,
  "validation/resultat/sous_groupes_ponderes/borne_inf_asymptotique" = 1e-10,
  "validation/resultat/sous_groupes_ponderes/borne_sup_asymptotique" = 1e-10,
  # optimisation : attendus pondérés, rapport et bornes en zone fermée,
  # classe de leurs homologues en décomptes (fonctions de table/valeurs/qx).
  "fermeture/resultat/observations_ages_ponderees/attendus_ponderes" = 1e-3,
  "fermeture/resultat/observations_ages_ponderees/rapport_oa" = 1e-3,
  "fermeture/resultat/observations_groupes_ponderees/attendus_ponderes" = 1e-3,
  "fermeture/resultat/observations_groupes_ponderees/rapport_oa" = 1e-3,
  "fermeture/resultat/observations_groupes_ponderees/borne_inf_fay_feuer" = 1e-3,
  "fermeture/resultat/observations_groupes_ponderees/borne_sup_fay_feuer" = 1e-3,
  "fermeture/resultat/observations_groupes_ponderees/borne_inf_asymptotique" = 1e-3,
  "fermeture/resultat/observations_groupes_ponderees/borne_sup_asymptotique" = 1e-3,
  # 1e-12 : somme d'un grand nombre de termes dont l'ordre suit celui des lignes
  # reçues (#496, décision du mainteneur du 09/12/2026 ; marge >= 10 à 1e-12
  # mesurée par tests/mesures/regle_absolue_permutation.R 497, 23 permutations)
  "brut/resultat/poisson/exposition_centrale" = 1e-12, "brut/resultat/poisson/taux" = 1e-12,
  "brut/resultat/binomial/exposition_initiale" = 1e-12, "brut/resultat/binomial/taux" = 1e-12,
  # 1e-14 : arithmétique IEEE de base (point 3.4)
  "brut/resultat/kaplan_meier_sauts/age_exact" = 1e-14,
  "brut/resultat/kaplan_meier_sauts/variance_log_survie_cellule" = 1e-14,
  # 1e-12 : fonctions spéciales et libm (point 3.4)
  "brut/resultat/poisson/borne_inf_exacte" = 1e-12, "brut/resultat/poisson/borne_sup_exacte" = 1e-12,
  "brut/resultat/poisson/borne_inf_asymptotique" = 1e-12,
  "brut/resultat/poisson/borne_sup_asymptotique" = 1e-12,
  "brut/resultat/poisson/probabilite" = 1e-12,
  "brut/resultat/poisson/probabilite_borne_inf_exacte" = 1e-12,
  "brut/resultat/poisson/probabilite_borne_sup_exacte" = 1e-12,
  "brut/resultat/poisson/probabilite_borne_inf_asymptotique" = 1e-12,
  "brut/resultat/poisson/probabilite_borne_sup_asymptotique" = 1e-12,
  "brut/resultat/binomial/borne_inf_exacte" = 1e-12, "brut/resultat/binomial/borne_sup_exacte" = 1e-12,
  "brut/resultat/binomial/borne_inf_asymptotique" = 1e-12,
  "brut/resultat/binomial/borne_sup_asymptotique" = 1e-12,
  "brut/resultat/kaplan_meier/borne_inf_asymptotique" = 1e-12,
  "brut/resultat/kaplan_meier/borne_sup_asymptotique" = 1e-12,
  "brut/resultat/kaplan_meier/taux" = 1e-12, "brut/resultat/kaplan_meier/variance" = 1e-12,
  "brut/resultat/kaplan_meier_sauts/survie_cellule" = 1e-12,
  # Validation et importance des exclusions (R8, #166). Toute clé de ces deux
  # étapes commence par le nom de l'étape : `<étape>/resultat/<table>/<colonne>`
  # pour les tables du résultat, `<étape>/parametres/<paramètre>` et
  # `<étape>/diagnostics/…`, et `<étape>/<paramètre>` pour l'écho du plan dans
  # la fiche (fiche/plan/etapes/<étape>/…). Les tables génériques (`cellules`,
  # `statistiques`…) d'une étape ultérieure (#167, #168) ne reçoivent ainsi
  # aucune classe sans contrôle de complétude (point 3.4).
  # exacte : paramètres déclarés et leurs échos, exposition en jours,
  # recopie de la table reçue (qx_table, aucune opération). Les dénombrements
  # sont des integer, sans clé (ADR 0009, point 9.6 ; 27 clés retirées par
  # #199).
  "validation/parametres/plage_ages" = 0, "validation/parametres/tranches_age" = 0,
  "validation/parametres/niveau" = 0, "validation/parametres/replications" = 0,
  "validation/parametres/n_max_wilcoxon_exact" = 0, "validation/parametres/n_max_runs_exact" = 0,
  "validation/parametres/seuil_attendus_regroupement" = 0,
  "validation/resultat/cellules/qx_table" = 0,
  "validation/resultat/monte_carlo/replications" = 0,
  "importance_exclusions/parametres/niveau" = 0,
  "importance_exclusions/resultat/retraits/exposition_jours_retiree" = 0,
  "importance_exclusions/resultat/cellules_niveau_a/exposition_jours_retiree" = 0,
  "importance_exclusions/resultat/cellules_niveau_b/exposition_jours_retiree" = 0,
  "validation/plage_ages" = 0, "validation/tranches_age" = 0, "validation/niveau" = 0,
  "validation/replications" = 0, "importance_exclusions/niveau" = 0,
  # 1e-12 : somme d'un grand nombre de termes dont l'ordre suit celui des lignes
  # reçues (#496, décision du mainteneur du 09/12/2026 ; marge >= 10 à 1e-12
  # mesurée par tests/mesures/regle_absolue_permutation.R 497, 23 permutations)
  "validation/resultat/cellules/exposition_centrale" = 1e-12,
  "validation/resultat/cellules/taux_brut" = 1e-12,
  # 1e-14 : sommes d'expositions hors de la plage, quotients IEEE sans libm
  "validation/diagnostics/exposition_hors_plage" = 1e-14,
  "importance_exclusions/resultat/retraits/exposition_centrale_retiree" = 1e-14,
  "importance_exclusions/resultat/cellules_niveau_a/exposition_centrale_retiree" = 1e-14,
  "importance_exclusions/resultat/cellules_niveau_b/exposition_centrale_retiree" = 1e-14,
  "importance_exclusions/resultat/smr_comparateur_1/rapport_variance" = 1e-14,
  "importance_exclusions/resultat/smr_comparateur_1/exposition_centrale_sans_exposition_retenue" = 1e-14,
  "importance_exclusions/resultat/smr_comparateur_2/exposition_centrale_hors_plage" = 1e-14,
  # 1e-12 : sommes par cellule d'exposition conservée et grandeurs qui en
  # dérivent (taux, attendus), dont l'ordre des additions suit celui des lignes
  # reçues (#509, visa du mainteneur du 09/12/2026) ; marges mesurées (23
  # permutations, 7 plans, hors plateforme de référence) de 1,93 à 2,92 à
  # 1e-14, de 193 à 292 à 1e-12
  "importance_exclusions/resultat/cellules_niveau_a/exposition_centrale_conservee" = 1e-12,
  "importance_exclusions/resultat/cellules_niveau_a/taux_conserves" = 1e-12,
  "importance_exclusions/resultat/cellules_niveau_a/attendus_comparateur_1" = 1e-12,
  "importance_exclusions/resultat/cellules_niveau_b/exposition_centrale_conservee" = 1e-12,
  "importance_exclusions/resultat/cellules_niveau_b/taux_conserves" = 1e-12,
  "importance_exclusions/resultat/cellules_niveau_b/attendus_comparateur_1" = 1e-12,
  # 1e-10 : taux_table (taux de la table évaluée, par log1p/expm1 sur l'âge)
  # et attendus (somme de E^c mu~) ; écart maximal mesuré 1,7e-13 sous
  # permutation (23 permutations, 7 plans, hors plateforme de référence) : marge
  # 5,87 à 5,89 à 1e-12, 587 à 589 à 1e-10 (#509, visa du mainteneur du
  # 09/12/2026) ; 1e-10 et non `optimisation` ; écart à la lettre de M416, (3)
  # (ADR 0009, annotation du 12/11/2026, (c)), décidé par le mainteneur le
  # 09/12/2026
  "validation/resultat/cellules/taux_table" = 1e-10,
  "validation/resultat/cellules/attendus" = 1e-10,
  # 1e-12 : log1p, exp, racines, qpois, qgamma, ppois, pnorm, pchisq, Monte-Carlo
  "validation/resultat/cellules/smr_positionnement" = 1e-12,
  "validation/resultat/cellules/taux_positionne" = 1e-12,
  "validation/resultat/cellules/probabilite_brute" = 1e-12,
  # residu_reponse, residu_pearson, residu_deviance et
  # fluctuation_inf_asymptotique : jugés par la règle absolue
  # d'ECHELLES_ABSOLUES (ADR 0009, annotation du 29/11/2026, (b) ; #385) ;
  # leur classe relative ne sert qu'à la complétude (point 3.4) et n'est
  # jamais un repli pour un élément couvert.
  "validation/resultat/cellules/residu_reponse" = 1e-12,
  "validation/resultat/cellules/residu_pearson" = 1e-12,
  "validation/resultat/cellules/residu_deviance" = 1e-12,
  "validation/resultat/cellules/fluctuation_inf_exacte" = 1e-12,
  "validation/resultat/cellules/fluctuation_sup_exacte" = 1e-12,
  "validation/resultat/cellules/fluctuation_inf_asymptotique" = 1e-12,
  "validation/resultat/cellules/fluctuation_sup_asymptotique" = 1e-12,
  # 1e-10 : statistiques/valeur (statistiques des tests de validation, lignes
  # hors ECHELLES_ABSOLUES) ; écart maximal mesuré 1,45e-13 sous permutation :
  # marge 6,88 à 1e-12, 688 à 1e-10 (23 permutations, 7 plans, hors plateforme
  # de référence ; #509, visa du mainteneur du 09/12/2026)
  "validation/resultat/statistiques/valeur" = 1e-10,
  "validation/resultat/sous_groupes/attendus" = 1e-12,
  "validation/resultat/sous_groupes/smr" = 1e-12,
  "validation/resultat/sous_groupes/borne_inf_exacte" = 1e-12,
  "validation/resultat/sous_groupes/borne_sup_exacte" = 1e-12,
  "validation/resultat/sous_groupes/p_inferieure" = 1e-12,
  "validation/resultat/sous_groupes/p_superieure" = 1e-12,
  "validation/resultat/sous_groupes/p_centrale" = 1e-12,
  "validation/resultat/sous_groupes/p_inferieure_asymptotique" = 1e-12,
  "validation/resultat/sous_groupes/p_superieure_asymptotique" = 1e-12,
  "validation/resultat/sous_groupes/p_centrale_asymptotique" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_1/attendus" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_1/smr" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_1/borne_inf_exacte" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_1/borne_sup_exacte" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_1/borne_inf_asymptotique" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_1/borne_sup_asymptotique" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_2/attendus" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_2/smr" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_2/borne_inf_exacte" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_2/borne_sup_exacte" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_2/borne_inf_asymptotique" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_2/borne_sup_asymptotique" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_2/attendus_conserves" = 1e-12,
  "importance_exclusions/resultat/smr_comparateur_2/smr_conserves" = 1e-12,
  # Positionnement (#167), préparées pour le plan de méthode de (R) ; classes
  # de la spécification d'actuary-approfondi (§ 5 : observes exacte ;
  # bornes, qx et ses bornes 1e-12), complétées sur
  # le modèle de `validation` pour les cellules, les paramètres et les
  # diagnostics. Toute clé commence par `positionnement/` (#175).
  # exacte : paramètres déclarés, recopie de la table reçue (dénombrements en
  # integer, sans clé : #199)
  "positionnement/parametres/plage_ages" = 0, "positionnement/parametres/niveau" = 0,
  "positionnement/resultat/cellules/qx_table" = 0,
  "positionnement/resultat/table_positionnee/qx_reference" = 0,
  "positionnement/plage_ages" = 0, "positionnement/niveau" = 0,
  # 1e-12 : somme d'un grand nombre de termes dont l'ordre suit celui des
  # lignes reçues (#509, visa du mainteneur du 09/12/2026) ; marge mesurée
  # (23 permutations, 7 plans, hors plateforme de référence) 2,18 à 1e-14,
  # 218 à 1e-12
  "positionnement/resultat/cellules/exposition_centrale" = 1e-12,
  # 1e-14 : sommes et quotients IEEE
  "positionnement/diagnostics/exposition_hors_plage" = 1e-14,
  # 1e-12 : log1p, expm1, exp, qnorm, qgamma ; attendus et smr (somme de
  # E^c mu~, mu~ par log1p) : spécification corrigée par l'avis d'actuary du
  # 07/11/2026
  "positionnement/resultat/smr/attendus" = 1e-12,
  "positionnement/resultat/smr/smr" = 1e-12,
  "positionnement/resultat/cellules/taux_table" = 1e-12,
  "positionnement/resultat/cellules/attendus" = 1e-12,
  "positionnement/resultat/smr/borne_inf_exacte" = 1e-12,
  "positionnement/resultat/smr/borne_sup_exacte" = 1e-12,
  "positionnement/resultat/smr/borne_inf_asymptotique" = 1e-12,
  "positionnement/resultat/smr/borne_sup_asymptotique" = 1e-12,
  "positionnement/resultat/table_positionnee/qx" = 1e-12,
  "positionnement/resultat/table_positionnee/borne_inf_exacte" = 1e-12,
  "positionnement/resultat/table_positionnee/borne_sup_exacte" = 1e-12,
  # 1e-10 : bornes asymptotiques de la table positionnée (règle des dix fois
  # sur R29, marge 6,8 à 1e-12, ADR 0009 annotation du 11/11/2026 (b) ; visa du
  # mainteneur du 17/12/2026 ; étape (R) de B65, P4 ; relâche aussi R10 et
  # R13 ; tests/mesures/regle_absolue_permutation.R b65).
  "positionnement/resultat/table_positionnee/borne_inf_asymptotique" = 1e-10,
  "positionnement/resultat/table_positionnee/borne_sup_asymptotique" = 1e-10,
  # Méthodes brass (#588) et glm_reference (#589) : 23 clés posées avant la
  # création de R28 et R29 (étape (R) de B65 ; P3 et P4 acceptés par le
  # mainteneur le 17/12/2026 ; plan d'actuary-approfondi ; marges de la règle
  # des dix fois mesurées par tests/mesures/regle_absolue_permutation.R b65,
  # 23 permutations, plans R28 et R29).
  # exacte : constantes du moteur recopiées, valeurs de départ déclarées
  # (brass : alpha = 0, beta = 1 ; glm_reference : beta1 = 1, beta2 = 0).
  "positionnement/parametres/constantes/valeur" = 0,
  "positionnement/parametres/depart" = 0,
  "positionnement/parametres/depart/beta1" = 0,
  "positionnement/parametres/depart/beta2" = 0,
  # 1e-12 : départ beta0 (log d'un rapport de sommes), taux et attendus
  # positionnés, estimations, corrélations, grandeurs d'ajustement et
  # log-vraisemblances (sommes par cellule, log, exp).
  "positionnement/parametres/depart/beta0" = 1e-12,
  "positionnement/resultat/cellules/taux_positionne" = 1e-12,
  "positionnement/resultat/cellules/attendus_positionnes" = 1e-12,
  "positionnement/resultat/coefficients/estimation" = 1e-12,
  "positionnement/resultat/covariance/correlation" = 1e-12,
  "positionnement/resultat/ajustement/attendus" = 1e-12,
  "positionnement/resultat/ajustement/log_vraisemblance" = 1e-12,
  "positionnement/resultat/ajustement/deviance" = 1e-12,
  "positionnement/resultat/ajustement/khi2_pearson" = 1e-12,
  "positionnement/resultat/ajustement/dispersion" = 1e-12,
  "positionnement/resultat/colinearite/correlation_beta1_beta2" = 1e-12,
  "positionnement/resultat/rapport_vraisemblance/log_vraisemblance_smr" = 1e-12,
  "positionnement/resultat/rapport_vraisemblance/log_vraisemblance_glm_reference" = 1e-12,
  # 1e-10 : inverse de l'information de Fisher (erreurs types, covariance),
  # conditionnement et VIF, statistique du rapport de vraisemblance
  # (différence de log-vraisemblances voisines) et sa p asymptotique.
  "positionnement/resultat/coefficients/erreur_type" = 1e-10,
  "positionnement/resultat/covariance/covariance" = 1e-10,
  "positionnement/resultat/colinearite/conditionnement" = 1e-10,
  "positionnement/resultat/colinearite/vif_z_x" = 1e-10,
  "positionnement/resultat/rapport_vraisemblance/statistique" = 1e-10,
  "positionnement/resultat/rapport_vraisemblance/p_asymptotique" = 1e-10,
  # Homogénéité entre segments (#168), préparées pour le plan de méthode de
  # (R), sur le modèle de `validation` : paramètres déclarés, dénombrements
  # et sommes d'entiers exacts ; sommes, produits et quotients IEEE à 1e-14 ;
  # dbinom (p exacte) et Monte-Carlo à 1e-12 ; grandeurs dérivées de
  # U = O - A (statistique du score, z, p asymptotique) à 1e-10 (décision du
  # mainteneur du 08/11/2026, sur avis d'actuary). Toute clé commence par
  # `homogeneite/` (#175).
  # exacte (dénombrements en integer, sans clé : #199)
  "homogeneite/parametres/plage_ages" = 0, "homogeneite/parametres/tranches_age" = 0,
  "homogeneite/parametres/replications" = 0,
  "homogeneite/resultat/monte_carlo/replications" = 0,
  "homogeneite/plage_ages" = 0, "homogeneite/tranches_age" = 0, "homogeneite/replications" = 0,
  # 1e-14
  "homogeneite/resultat/segments/exposition_centrale" = 1e-14,
  "homogeneite/resultat/segments/attendus" = 1e-14,
  "homogeneite/resultat/segments/rapport_observes_attendus" = 1e-14,
  "homogeneite/diagnostics/exposition_hors_plage" = 1e-14,
  # p exacte, classée 1e-12 sur avis d'actuary du 08/11/2026, reclassée à 1e-10
  # (#509, visa du mainteneur du 09/12/2026 ; écart maximal mesuré 1,7e-13 sous
  # permutation, marge 5,88 à 1e-12, 588 à 1e-10 ; 23 permutations, 7 plans,
  # hors plateforme de référence) ; motif d'origine : elle dépend des
  # attendus par pi = E_g / E_strate (score_homogeneite()) et par la
  # frontière |k - A_1| >= |o_1 - A_1|, tenue à TOLERANCE_RESIDU_NUL x A_1
  # près ; elle ne contient pas la différence O - A, donc pas d'annulation.
  # L'erreur relative de pi entre dans dbinom avec un facteur borné, d'ordre
  # z sqrt(Var(O_1)) / (1 - pi) sur la queue (mesuré par actuary : <= 9e-15
  # pour +-4 ulp sur pi, jusqu'à 16 000 décès, z = 4) ; marge qui décroît
  # comme z sqrt(n) : passer à 1e-10 si un futur jeu de référence atteint
  # ~1e6 décès par strate en queue lointaine (motif : conditionnement en
  # pi). p de Monte-Carlo (1 + K) / (B + 1) et son erreur : comptage de
  # répliques.
  "homogeneite/resultat/tests/p_exacte" = 1e-10,
  "homogeneite/resultat/tests/p_monte_carlo" = 1e-12,
  "homogeneite/resultat/tests/erreur_monte_carlo" = 1e-12,
  # 1e-10 : U = O - A, différence de deux grandeurs proches (annulation :
  # écart relatif de U de l'ordre de eps A / |U|), puis T = U' V^- U,
  # z = U / sqrt(v) et pchisq(T, ddl)
  "homogeneite/resultat/tests/statistique" = 1e-10, "homogeneite/resultat/tests/p_asymptotique" = 1e-10,
  "homogeneite/resultat/segments/z" = 1e-10,
  # Écart minimal détectable (#218) : constantes du package restituées dans
  # les paramètres, exactes (spécification d'actuary-approfondi, § 5) ;
  # theta_80, racine (uniroot, tolérance .Machine$double.eps) en u = log
  # theta de lambda_s(u) = lambda_80, lambda_s = b' L_s^-1 b calculée sans
  # soustraction (correction du 19/11/2026, constat C1 de la revue finale de
  # B30 : sommes, produits et quotients de positifs, élimination de type GTH,
  # erreur relative de quelques eps, sans annulation de U = O - A) : une
  # erreur relative eps de lambda_s donne sur u une erreur relative d'environ
  # eps / 2 au premier ordre près de theta = 1 (lambda_s proportionnelle à
  # u^2), soit sur theta_80 une erreur relative d'environ eps |log theta| / 2,
  # plus eps environ de la tolérance de uniroot ; écart relatif mesuré entre
  # l'ancien calcul (système réduit du test global) et celui-ci : 4,8e-16 sur
  # R11, 8,6e-16 sur R12 ; écart relatif à une référence en précision
  # étendue (Decimal, 80 chiffres ; script hors dépôt, mesure ponctuelle du
  # 19/11/2026, constat de mesure) : 9,9e-16 au plus avant, 1,3e-16 au plus
  # après, sur R11 et R12 ; classe de la statistique, 1e-10, conservée (avis
  # d'actuary ; ADR 0009, point 9.3 ; décision du mainteneur du 19/11/2026,
  # (c)) ; condition de réexamen : ADR 0009, troisième annotation du
  # 19/11/2026, point (f).
  "homogeneite/parametres/niveau_ecart_minimal" = 0, "homogeneite/parametres/puissance_ecart_minimal" = 0,
  "homogeneite/parametres/seuil_ecart_minimal" = 0,
  "homogeneite/resultat/ecart_minimal/theta_80_superieur" = 1e-10,
  "homogeneite/resultat/ecart_minimal/theta_80_inferieur" = 1e-10,
  # Lissage de Whittaker-Henderson (#223, #225 ; R15 à R17) et ddl effectifs
  # de la validation `lissee` (#224) : clés de l'ADR 0009, annotation du
  # 12/11/2026, (e) (liste d'actuary-approfondi). Toute clé commence par
  # `lissage/` ou `validation/` (#175) ; aucune clé pour une grandeur integer
  # (nombre d'itérations compris, point 9.6).
  # optimisation (1e-3) : valeurs itérées sous (b) (PIRLS, lambda par la
  # LAML), même chemin sous (a) (ADR 0017, point 8.3) ; résidus de
  # conservation nuls à l'arrondi près sous (a), à la convergence du PIRLS près sous (b) : écart relatif sans objet, limite
  # écrite en (d) 5 (règle absolue proposée en #243).
  "lissage/resultat/table_lissee/qx" = 1e-3,
  "lissage/resultat/table_lissee/borne_inf_credibilite" = 1e-3,
  "lissage/resultat/table_lissee/borne_sup_credibilite" = 1e-3,
  "lissage/resultat/table_lissee/levier" = 1e-3,
  "lissage/resultat/segments/parametre_lissage" = 1e-3,
  "lissage/resultat/segments/ddl_effectifs" = 1e-3,
  "lissage/resultat/segments/regularite" = 1e-3,
  "lissage/resultat/segments/laml" = 1e-3,
  "lissage/resultat/segments/deviance_penalisee" = 1e-3,
  "lissage/resultat/segments/residu_conservation_0" = 1e-3,
  "lissage/resultat/segments/residu_conservation_1" = 1e-3,
  # 1e-14 : sommes d'expositions hors de la plage
  "lissage/diagnostics/exposition_centrale_hors_plage" = 1e-14,
  "lissage/diagnostics/exposition_initiale_hors_plage" = 1e-14,
  # exacte : paramètres déclarés
  "lissage/parametres/plage_ages" = 0, "lissage/parametres/ordre_difference" = 0,
  "lissage/parametres/niveau" = 0, "lissage/parametres/parametre_lissage" = 0,
  "lissage/parametres/intervalle_lissage" = 0, "lissage/parametres/constantes/valeur" = 0,
  # 1e-12 : ddl effectifs de la validation `lissee` (M416, option (delta) :
  # les chemins de la validation gardent 1e-12)
  "validation/parametres/ddl_effectifs/ddl_effectifs" = 1e-12,
  "validation/parametres/ddl_effectifs/ddl_effectifs_retenus" = 1e-12,
  # Avis d'actuary du 12/11/2026 (étape (R) de B19 ; troisième annotation
  # du 11/11/2026, (d)) : doubles de R15 à R17 hors de la liste (e), classés
  # par nature de calcul (point 3.4). Lissage sous (a) seulement (R15).
  # poids w = E^i / moyenne de E^i : quotient de sommes d'exposition, d'où 1e-12
  # (#496, décision du mainteneur du 09/12/2026 ; marge >= 10 à 1e-12 mesurée
  # par tests/mesures/regle_absolue_permutation.R 497, 23 permutations).
  "lissage/resultat/table_lissee/poids" = 1e-12,
  # 1e-12 : produits sous (a) seule, jamais itérés (hors du champ de la
  # classe `optimisation`, troisième annotation du 11/11/2026, (c)) ; dix
  # fois l'écart maximal mesuré sous 5 permutations (3,05e-14), avis
  # d'actuary du 12/11/2026.
  "lissage/resultat/segments/critere" = 1e-12,
  # 1e-10 : fidelite, reclassée de 1e-12 ; écart maximal mesuré 1,08e-13 sous
  # 23 permutations (7 plans, hors plateforme de référence) : marge 9,23 à
  # 1e-12, 923 à 1e-10 (#509, visa du mainteneur du 09/12/2026)
  "lissage/resultat/segments/fidelite" = 1e-10,
  # Avis d'actuary du 12/11/2026 (étape (R) de B19) : écho des paramètres
  # déclarés de lissage dans la fiche (fiche/plan/etapes/lissage/…), exacte,
  # comme `validation/plage_ages`.
  "lissage/plage_ages" = 0, "lissage/ordre_difference" = 0, "lissage/niveau" = 0,
  "lissage/parametre_lissage" = 0, "lissage/intervalle_lissage" = 0,
  # Avis d'actuary du 12/11/2026 (étape (R) de B19) : coherence_regularite
  # (#144 ; R15). Étape sans libm (diff(), sommes, produits, un quotient).
  # Toute clé commence par `coherence_regularite/` (#175).
  # exacte : paramètres déclarés et leurs échos (ordres canonisé par tri,
  # valeurs inchangées), ordre z recopié du plan, recopies de q de la table
  # évaluée (aucune opération, comme `validation/resultat/cellules/qx_table`).
  "coherence_regularite/parametres/plage_ages" = 0, "coherence_regularite/parametres/ordres" = 0,
  "coherence_regularite/plage_ages" = 0, "coherence_regularite/ordres" = 0,
  "coherence_regularite/resultat/regularite/ordre" = 0,
  "coherence_regularite/resultat/ages/qx" = 0,
  "coherence_regularite/resultat/ordre_segments/g_superieure" = 0,
  "coherence_regularite/resultat/ordre_segments/g_inferieure" = 0,
  # 1e-14 : différences (delta1, delta2, ecart) : arithmétique IEEE de base.
  # Annulation : une variation d'un ulp de q en amont se lit amplifiée
  # (constat, lignes permutées de R15 : delta1 2,5e-11) ; sur la plateforme
  # de référence, q est identique au bit près (même argument que (delta),
  # annotation du 12/11/2026, (d) 1). Ces trois clés sont jugées par la
  # règle absolue d'ECHELLES_ABSOLUES (ADR 0009, annotation du 26/11/2026,
  # (b)) ; leur classe relative ne sert qu'à la complétude (point 3.4) et
  # n'est jamais un repli pour un élément couvert.
  "coherence_regularite/resultat/ages/delta1" = 1e-14,
  "coherence_regularite/resultat/ages/delta2" = 1e-14,
  "coherence_regularite/resultat/ordre_segments/ecart" = 1e-14,
  # 1e-10 : agrégats S_z (somme des carrés des différences d'ordre z),
  # r = somme ab / somme b^2 et S^r = somme (a - r b)^2, sous la règle
  # relative 3.3 (ADR 0009, annotation du 26/11/2026, (d) ; M429) : écarts
  # relatifs sous permutation des lignes de R15 jusqu'à 9,65e-13 (vingt-trois
  # permutations, constat de mesure rapporté) ; 1e-12 n'en couvrirait que
  # 1,04 fois le plus grand. Reclassées de 1e-14.
  # regularite_r sous R33 (table positionnée) : 6,3e-12 sous 23 permutations
  # (marge 15,8), 1,9e-11 sous 8 perturbations d'un ulp des montants
  # et de la table lue (marge 5,2). Reste d'une table presque géométrique : classe maintenue,
  # majorant au premier ordre 7,0e-11 à un ulp par q (ADR 0009, annotation du
  # 25/12/2026, (c), avis d'actuary).
  "coherence_regularite/resultat/regularite/regularite" = 1e-10,
  "coherence_regularite/resultat/regularite/r_estime" = 1e-10,
  "coherence_regularite/resultat/regularite/regularite_r" = 1e-10,
  # Table finale (#430 ; ADR 0020, points 3 et 16.5 ; spécification
  # d'actuary-approfondi, § 3) : toute clé commence par `table/` (invariant
  # (e) de test_reproductibilite.R). qx en optimisation (décidé, R5 :
  # recopie du q de la table construite, classe la plus large des
  # producteurs) ; intensite et l_omega / l_x_r en optimisation (jamais plus
  # stricte que qx), classe confirmée par constat de mesure à l'étape (R1)
  # (a1e3677 ; ADR 0009, annotation du 02/12/2026, (c)) ; pas de la sortie,
  # déclaré, exacte. Paramètres de la loi de Kannisto (#431 ; spécification
  # d'actuary-approfondi, commentaire 7337279363, § 3 ; R19) : valeur en
  # optimisation, jamais plus stricte que ln_b_estime et c_estime, classe
  # définitive à l'étape (R2) de B46 (caebf60 ; avis d'actuary du
  # 02/12/2026) (age_min et age_max integer, sans clé).
  "table/valeurs/qx" = 1e-3, "table/valeurs/intensite" = 1e-3,
  "table/zone_fermee/l_fin_sur_l_raccordement" = 1e-3,
  "table/sorties/pas" = 0,
  "table/intensite_analytique/valeur" = 1e-3,
  # Marge (#530 ; R25, R26 ; ADR 0024) : facteur k, recopié par table (élément
  # table/marge, colonne facteur_marge, D-A1). Exacte jusqu'à #531 ; en
  # optimisation depuis la marge par quantile, dont le facteur est calculé d'après
  # des q_x de cette classe (ADR 0009, annotation du 28/12/2026, (c)). Sous un
  # facteur déclaré, la recopie exacte est gardée par le test de R25 à R27 de
  # test_reproductibilite.R.
  "table/marge/facteur_marge" = 1e-3,
  # Étape table_unique (#450, #491, #484 ; R21, R22 ; ADR 0022, point 10.4) :
  # toute clé commence par `table_unique/` (#175). Clés posées à l'étape (R) de
  # B53 avant la création de R21 et de R22 (précédent : les 33 clés provisoires
  # de R18, dcbc41c), classes confirmées ou fixées par l'avis d'actuary du
  # 08/12/2026 sur mesure (8 perturbations à 2^-52 et 23 permutations de R21
  # et R22, hors plateforme de référence : constats de mesure, pas bornes
  # démontrées ; annotation de l'ADR 0009 de l'étape (R) de B53).
  # exacte : paramètres déclarés et leurs échos dans la fiche (w, x0, L0,
  # niveau), poids recopié dans resultat/tables, écart relatif de l'arrondi
  # (nul sous arrondi = aucun, aucune référence sous unite, point 10.2).
  "table_unique/parametres/poids_hommes" = 0, "table_unique/parametres/age_depart" = 0,
  "table_unique/parametres/effectif_depart" = 0, "table_unique/parametres/niveau" = 0,
  "table_unique/poids_hommes" = 0, "table_unique/age_depart" = 0, "table_unique/effectif_depart" = 0,
  "table_unique/niveau" = 0,
  "table_unique/resultat/tables/poids_hommes" = 0, "table_unique/resultat/tables/ecart_relatif_max_arrondi" = 0,
  # optimisation : valeurs combinées et tables par sexe, calculées sur la
  # table construite (lissée sous R21) et fermée par Kannisto K2 : jamais plus
  # stricte que table/valeurs/qx, dont elles sont des fonctions (l_x = produit
  # de 1 - q_x, π_x = rapport de l_x normalisés) ; écart relatif maximal
  # mesuré 4,69e-13 (qx), seuil d'arrêt 1e-4 non atteint ; valeurs_combinees/qx
  # recopie table/valeurs/qx mais suit la classe de sa source, la recopie est
  # contrôlée par le test TU7 (avis d'actuary du 08/12/2026, (b)).
  "table_unique/resultat/valeurs_combinees/qx" = 1e-3, "table_unique/resultat/valeurs_combinees/part_hommes" = 1e-3,
  "table_unique/resultat/valeurs_combinees/lx_avant_arrondi" = 1e-3,
  "table_unique/resultat/valeurs_combinees/lx" = 1e-3,
  "table_unique/resultat/valeurs_combinees/qx_sans_arrondi" = 1e-3,
  "table_unique/resultat/tables_par_sexe/qx" = 1e-3,
  # Effet de structure (#485 ; ADR 0024, points 7.1 et 13.1) : six clés des
  # doubles que R21 porte sous « aucune » (règle de complétude, point 3.4).
  # 1e-10 (étape P4 de B59 ; classe provisoire « optimisation » de 73c5ba2
  # resserrée selon la méthode d'actuary : 1e-10 si la marge y est >= 10) :
  # attendus (somme de E^c m, m = -log1p(-q)) et leur rapport, fonctions des
  # q de x$table et des tables par sexe ; écart relatif maximal mesuré
  # 4,92e-13 (23 permutations de R21 et du plan provisoire de R26,
  # perturbations à 1 ulp sans effet ;
  # tests/mesures/regle_absolue_permutation.R b59, hors
  # plateforme de référence : constat de mesure, pas borne démontrée) :
  # marge 203 à 1e-10, 2,03 à 1e-12.
  "table_unique/resultat/effet_structure_attendus/attendus_unique" = 1e-10,
  "table_unique/resultat/effet_structure_attendus/attendus_par_sexe" = 1e-10,
  "table_unique/resultat/effet_structure_attendus/rapport_attendus" = 1e-10,
  "table_unique/resultat/effet_structure_attendus_ages/attendus_unique" = 1e-10,
  "table_unique/resultat/effet_structure_attendus_ages/attendus_par_sexe" = 1e-10,
  "table_unique/resultat/effet_structure_attendus_ages/rapport_attendus" = 1e-10,
  # Effet de structure sous « structure_declaree » (#485 ; R26 ; ADR 0024,
  # point 13.3) : 22 clés posées à l'étape P4 de B59 avant la création de
  # R26 (précédent : étape (R) de B53), classe a priori par famille
  # d'opérations (avis d'actuary, handoff de B59, § 2) confirmée par la règle
  # des dix fois sur 23 permutations du plan provisoire de R26 (plan de R21,
  # structure déclarée aux âges 60 à 95) et des perturbations à 1 ulp des
  # effectifs déclarés et de k (tests/mesures/regle_absolue_permutation.R
  # b59, hors plateforme de référence : constats de mesure, pas bornes
  # démontrées). exacte : taux déclarés recopiés, effectifs déclarés
  # recopiés ou sommés (entiers), paramètres structure_* dans la fiche
  # (écart nul).
  "table_unique/resultat/effet_structure_valeur/taux" = 0,
  "table_unique/resultat/effet_structure_valeur/effectif_hommes" = 0,
  "table_unique/resultat/effet_structure_valeur/effectif_femmes" = 0,
  "table_unique/resultat/effet_structure_valeur_ages/taux" = 0,
  "table_unique/resultat/effet_structure_valeur_ages/effectif_hommes" = 0,
  "table_unique/resultat/effet_structure_valeur_ages/effectif_femmes" = 0,
  "table_unique/structure_age" = 0, "table_unique/structure_effectif_hommes" = 0,
  "table_unique/structure_effectif_femmes" = 0, "table_unique/structure_taux" = 0,
  # exacte : échos des mêmes paramètres dans etapes/table_unique/parametres
  # (#485 ; ADR 0007, point 6.1 ; écho ajouté sous structure_declaree seulement,
  # recopie des valeurs du plan : écart nul), classe des échos de la fiche.
  "table_unique/parametres/structure_age" = 0, "table_unique/parametres/structure_effectif_hommes" = 0,
  "table_unique/parametres/structure_effectif_femmes" = 0, "table_unique/parametres/structure_taux" = 0,
  # 1e-14 : part des hommes déclarée, quotient d'effectifs déclarés (écart
  # 3,67e-16 sous perturbation, nul sous permutation : marge 27).
  "table_unique/resultat/effet_structure_valeur_ages/part_hommes_declaree" = 1e-14,
  # optimisation : part des hommes implicite, fonction des q de la table
  # unique et des tables par sexe (jamais plus stricte que table/valeurs/qx) ;
  # écart 2,26e-14 (1e-12 y tiendrait, marge 44 ; classe a priori gardée).
  "table_unique/resultat/effet_structure_valeur_ages/part_hommes_implicite" = 1e-3,
  # 1e-12 (M899) : facteurs de rente (facteur_rente()), valeurs pondérées,
  # rapports et survie_derniere (exp(-H_L), nulle pour une table fermée : non
  # exercée sous R26) ; écart maximal 9,82e-15 (marge >= 102).
  "table_unique/resultat/effet_structure_valeur/valeur_unique" = 1e-12,
  "table_unique/resultat/effet_structure_valeur/valeur_par_sexe" = 1e-12,
  "table_unique/resultat/effet_structure_valeur/rapport" = 1e-12,
  "table_unique/resultat/effet_structure_valeur_ages/facteur_unique" = 1e-12,
  "table_unique/resultat/effet_structure_valeur_ages/facteur_hommes" = 1e-12,
  "table_unique/resultat/effet_structure_valeur_ages/facteur_femmes" = 1e-12,
  "table_unique/resultat/effet_structure_valeur_ages/survie_derniere_unique" = 1e-12,
  "table_unique/resultat/effet_structure_valeur_ages/survie_derniere_hommes" = 1e-12,
  "table_unique/resultat/effet_structure_valeur_ages/survie_derniere_femmes" = 1e-12,
  "table_unique/resultat/effet_structure_valeur_ages/rapport" = 1e-12,
  # 1e-14 : quotients de décomptes entiers (parts d'événements, écart nul),
  # sommes et parts globales de structure_sexe_globale/ (écart <= 4,87e-16,
  # marge >= 20,5 sous permutation) et exposition de informativite_sexe/
  # (écart nul) (avis d'actuary du 08/12/2026, (c) 2).
  "table_unique/resultat/part_observee/part_hommes_evenements" = 1e-14,
  "table_unique/resultat/structure_sexe/part_hommes_evenements" = 1e-14,
  "table_unique/resultat/structure_sexe/part_non_renseigne_evenements" = 1e-14,
  "table_unique/resultat/structure_sexe_age/part_hommes_evenements" = 1e-14,
  "table_unique/resultat/structure_sexe_age/part_non_renseigne_evenements" = 1e-14,
  "table_unique/resultat/structure_sexe_globale/part_hommes_evenements" = 1e-14,
  "table_unique/resultat/structure_sexe_globale/part_non_renseigne_evenements" = 1e-14,
  "table_unique/resultat/structure_sexe_globale/exposition_centrale_hommes" = 1e-14,
  "table_unique/resultat/structure_sexe_globale/exposition_centrale_femmes" = 1e-14,
  "table_unique/resultat/structure_sexe_globale/exposition_centrale_non_renseigne" = 1e-14,
  "table_unique/resultat/structure_sexe_globale/exposition_centrale" = 1e-14,
  "table_unique/resultat/structure_sexe_globale/part_hommes_exposition_centrale" = 1e-14,
  "table_unique/resultat/structure_sexe_globale/part_non_renseigne_exposition_centrale" = 1e-14,
  "table_unique/resultat/informativite_sexe/exposition_centrale_non_renseigne" = 1e-14,
  "table_unique/resultat/informativite_sexe/exposition_centrale_hors_comparateur" = 1e-14,
  # 1e-12 : sommes d'exposition par âge et leurs rapports, de part_observee/,
  # structure_sexe/ et structure_sexe_age/ (15 clés ; écart maximal mesuré
  # 5,45e-15 sous 23 permutations, marge de 1,8 à 3,3 à 1e-14 contre >= 180 à
  # 1e-12 : règle des dix fois, troisième annotation de l'ADR 0009, (b) ;
  # précédent : ajustement_ages/exposition_centrale, (R2) de B46) ;
  # exposition_centrale_non_renseigne par âge suit sa famille (sa marge de
  # 19,6 tient au petit nombre de lignes sans sexe, 500, non à la nature du
  # calcul) ; avis d'actuary du 08/12/2026, (c) 1 et annotation de l'ADR 0009
  # de l'étape (R) de B53.
  "table_unique/resultat/part_observee/exposition_centrale_hommes" = 1e-12,
  "table_unique/resultat/part_observee/exposition_centrale" = 1e-12,
  "table_unique/resultat/part_observee/part_hommes_exposition_centrale" = 1e-12,
  "table_unique/resultat/structure_sexe/exposition_centrale_hommes" = 1e-12,
  "table_unique/resultat/structure_sexe/exposition_centrale_femmes" = 1e-12,
  "table_unique/resultat/structure_sexe/exposition_centrale_non_renseigne" = 1e-12,
  "table_unique/resultat/structure_sexe/exposition_centrale" = 1e-12,
  "table_unique/resultat/structure_sexe/part_hommes_exposition_centrale" = 1e-12,
  "table_unique/resultat/structure_sexe/part_non_renseigne_exposition_centrale" = 1e-12,
  "table_unique/resultat/structure_sexe_age/exposition_centrale_hommes" = 1e-12,
  "table_unique/resultat/structure_sexe_age/exposition_centrale_femmes" = 1e-12,
  "table_unique/resultat/structure_sexe_age/exposition_centrale_non_renseigne" = 1e-12,
  "table_unique/resultat/structure_sexe_age/exposition_centrale" = 1e-12,
  "table_unique/resultat/structure_sexe_age/part_hommes_exposition_centrale" = 1e-12,
  "table_unique/resultat/structure_sexe_age/part_non_renseigne_exposition_centrale" = 1e-12,
  # 1e-12 : attendus A = somme de E^c_NR m^ (m^ taux brut des lignes
  # renseignées, aucune dépendance au lissage), rapport O/A et bornes de
  # l'intervalle exact de Poisson (qgamma, comme brut/resultat/poisson/
  # borne_inf_exacte) ; écart <= 4,04e-16, marge >= 2475 (avis d'actuary du
  # 08/12/2026, (d)).
  "table_unique/resultat/informativite_sexe/attendus" = 1e-12,
  "table_unique/resultat/informativite_sexe/rapport_oa" = 1e-12,
  "table_unique/resultat/informativite_sexe/borne_inf" = 1e-12,
  "table_unique/resultat/informativite_sexe/borne_sup" = 1e-12,
  # Étape fermeture (#430 ; R18) : toute clé commence par `fermeture/`
  # (#175). exacte : paramètres déclarés et leurs échos dans la fiche,
  # plage recopiée (décès en integer, sans clé : ADR 0009, point 9.6).
  "fermeture/parametres/niveau" = 0, "fermeture/parametres/age_raccordement" = 0,
  "fermeture/parametres/age_fin_table" = 0, "fermeture/parametres/age_min_ajustement" = 0,
  "fermeture/parametres/age_max_ajustement" = 0, "fermeture/parametres/plage_table_construite" = 0,
  "fermeture/niveau" = 0, "fermeture/age_raccordement" = 0, "fermeture/age_fin_table" = 0,
  "fermeture/age_min_ajustement" = 0, "fermeture/age_max_ajustement" = 0,
  # Sensibilité (#432 ; R18, R19) : exacte, paramètres déclarés (âges, taux,
  # grille omega', âges de la variante de méthode) et leurs échos dans la
  # fiche ; taux recopié dans resultat/sensibilite (NA pour les espérances).
  "fermeture/parametres/ages_sensibilite" = 0, "fermeture/parametres/taux_techniques" = 0,
  "fermeture/parametres/variantes_age_fin_table" = 0, "fermeture/parametres/variante_age_raccordement" = 0,
  "fermeture/parametres/variante_age_fin_table" = 0, "fermeture/parametres/variante_age_min_ajustement" = 0,
  "fermeture/parametres/variante_age_max_ajustement" = 0,
  "fermeture/ages_sensibilite" = 0, "fermeture/taux_techniques" = 0, "fermeture/variantes_age_fin_table" = 0,
  "fermeture/variante_age_raccordement" = 0, "fermeture/variante_age_fin_table" = 0,
  "fermeture/variante_age_min_ajustement" = 0, "fermeture/variante_age_max_ajustement" = 0,
  "fermeture/resultat/sensibilite/taux" = 0,
  # Procédure de type Coale-Kisker (#433 ; R20 ; spécification
  # d'actuary-approfondi, commentaire 7348410036, § 9 ; classes définitives
  # à l'étape (R2) de B46, après le protocole
  # tests/mesures/tolerance_optimisation.R R20, caebf60 ; avis d'actuary du
  # 02/12/2026 ; annotation de l'ADR 0009 à venir) : exacte, paramètres déclarés
  # et leurs échos dans la fiche, force terminale recopiée (valeur déclarée)
  # et centre de la fenêtre de pente ((l + u + 1) / 2, demi-entier exact).
  "fermeture/parametres/age_terminal" = 0, "fermeture/parametres/force_terminale" = 0,
  "fermeture/parametres/decalage_debut_fenetre_pente" = 0, "fermeture/parametres/decalage_fin_fenetre_pente" = 0,
  "fermeture/age_terminal" = 0, "fermeture/force_terminale" = 0, "fermeture/decalage_debut_fenetre_pente" = 0,
  "fermeture/decalage_fin_fenetre_pente" = 0,
  "fermeture/resultat/segments/force_terminale" = 0, "fermeture/resultat/segments/centre_fenetre_pente" = 0,
  # 1e-14 : expositions recopiées ou sommées, comme
  # exposition/resultat/exposition/exposition_centrale.
  "fermeture/resultat/segments/exposition_au_dela_fin_table" = 1e-14,
  "fermeture/resultat/observations_ages/exposition_initiale" = 1e-14,
  # Kannisto K2 (#431 ; R19) : exposition centrale sommée sur la plage
  # d'ajustement, comme ci-dessus.
  "fermeture/resultat/segments/exposition_ajustement" = 1e-14,
  # 1e-12 (#431 ; R19) : exposition centrale par âge de la plage
  # d'ajustement, reclassée de 1e-14 à l'étape (R2) de B46 : écart relatif
  # sous permutation des lignes de l'entrée de R19 jusqu'à 2,89e-15 (avis
  # d'actuary, marge 3,5 sous 1e-14, 346 sous 1e-12) ; 2,83e-15 sur les
  # vingt-trois graines de tests/mesures/regle_absolue_permutation.R
  # (comparer_references(), contre tests/reference/R19.tsv ; marge 3,5 et
  # 353) ; avis d'actuary du 02/12/2026, visa du mainteneur du 02/12/2026,
  # annotation de l'ADR 0009 à venir.
  "fermeture/resultat/ajustement_ages/exposition_centrale" = 1e-12,
  # 1e-12 : observations_ages/exposition_centrale, copie, dans les plans mesurés,
  # de exposition/resultat/exposition/exposition_centrale (non de
  # ajustement_ages/exposition_centrale : même fonction, autres âges ; une copie
  # prend la classe de sa source, ADR 0009, annotation du 08/12/2026, (d) 5, et
  # troisième annotation du 09/12/2026, (b)) ; sa marge propre est de 12 à 1e-14, 1,2e3 à 1e-12 (écart maximal
  # 8,3e-16 ; 23 permutations, 7 plans, hors plateforme de référence ; #509,
  # visa du mainteneur du 09/12/2026)
  "fermeture/resultat/observations_ages/exposition_centrale" = 1e-12,
  # 1e-12 (#431 ; R19) : départ de K2, forme close sur des sommes
  # (moindres carrés de logit(D/E^c)).
  "fermeture/resultat/segments/depart_ln_b" = 1e-12, "fermeture/resultat/segments/depart_c" = 1e-12,
  # optimisation : grandeurs calculées sur la table construite (lissée sous
  # R18), classe confirmée par le protocole de
  # tests/mesures/tolerance_optimisation.R étendu à R18 à l'étape (R1)
  # (a1e3677 ; ADR 0009, annotation du 02/12/2026, (c)).
  "fermeture/resultat/segments/c_estime" = 1e-3, "fermeture/resultat/segments/r2_centre" = 1e-3,
  "fermeture/resultat/segments/q_raccordement" = 1e-3, "fermeture/resultat/segments/q_avant_raccordement" = 1e-3,
  "fermeture/resultat/segments/discontinuite" = 1e-3,
  "fermeture/resultat/ages_fermes/qx" = 1e-3,
  "fermeture/resultat/remplacement/qx_construite" = 1e-3, "fermeture/resultat/remplacement/qx_fermee" = 1e-3,
  "fermeture/resultat/remplacement/rapport" = 1e-3,
  "fermeture/resultat/observations_ages/attendus" = 1e-3, "fermeture/resultat/observations_ages/rapport_oa" = 1e-3,
  "fermeture/resultat/observations_groupes/attendus" = 1e-3,
  "fermeture/resultat/observations_groupes/rapport_oa" = 1e-3,
  "fermeture/resultat/observations_groupes/borne_inf" = 1e-3,
  "fermeture/resultat/observations_groupes/borne_sup" = 1e-3,
  # optimisation (#431 ; spécification, § 3 ; R19) : grandeurs issues du
  # Newton-Raphson de K2 (c_estime, ci-dessus, porte aussi K2 et K1),
  # mesurées par tests/mesures/tolerance_optimisation.R R19 ; classe
  # définitive à l'étape (R2) de B46 (caebf60 ; avis d'actuary du
  # 02/12/2026).
  "fermeture/resultat/segments/ln_b_estime" = 1e-3,
  "fermeture/resultat/segments/erreur_type_ln_b" = 1e-3, "fermeture/resultat/segments/erreur_type_c" = 1e-3,
  "fermeture/resultat/segments/covariance_ln_b_c" = 1e-3,
  "fermeture/resultat/segments/borne_inf_ln_b" = 1e-3, "fermeture/resultat/segments/borne_sup_ln_b" = 1e-3,
  "fermeture/resultat/segments/borne_inf_c" = 1e-3, "fermeture/resultat/segments/borne_sup_c" = 1e-3,
  "fermeture/resultat/segments/deviance" = 1e-3,
  "fermeture/resultat/segments/survie_loi_fin_sur_raccordement" = 1e-3,
  "fermeture/resultat/ajustement_ages/force_cellule" = 1e-3,
  "fermeture/resultat/ajustement_ages/borne_inf_force_cellule" = 1e-3,
  "fermeture/resultat/ajustement_ages/borne_sup_force_cellule" = 1e-3,
  "fermeture/resultat/ajustement_ages/attendus" = 1e-3,
  "fermeture/resultat/ajustement_ages/residu_pearson" = 1e-3,
  "fermeture/resultat/ajustement_ages/residu_deviance" = 1e-3,
  # optimisation (#432 ; R18, R19, R20) : sensibilité calculée sur la table
  # finale et ses variantes (q de la table construite, classe la plus large
  # des producteurs ; paramètres des variantes réajustés sur elle), jamais
  # plus stricte que table/valeurs/qx ; classe définitive à l'étape (R2) de
  # B46, confirmée par le protocole de tests/mesures/tolerance_optimisation.R
  # (caebf60 ; avis d'actuary du 02/12/2026). Écarts et écarts relatifs :
  # différences entre deux tables, sensibles à l'annulation ;
  # sensibilite/ecart est jugée par la règle absolue d'ECHELLES_ABSOLUES
  # (échelle valeur_table_finale, (R2) de B46) ; sa classe relative ne sert
  # qu'à la complétude (point 3.4) et n'est jamais un repli pour un élément
  # couvert.
  "fermeture/resultat/sensibilite_variantes/c_estime" = 1e-3,
  "fermeture/resultat/sensibilite_variantes/ln_b_estime" = 1e-3,
  "fermeture/resultat/sensibilite_variantes/l_fin_sur_l_raccordement" = 1e-3,
  "fermeture/resultat/sensibilite_variantes/majorant_reste_relatif" = 1e-3,
  # optimisation (#433 ; R20 ; spécification, § 9) : forces lues sur la
  # table construite (lissée), pente au pivot et courbure qui en dérivent,
  # par segment et dans sensibilite_variantes ; classe définitive à l'étape
  # (R2) de B46 (caebf60 : écart relatif de la courbure 8,57e-14 ; avis
  # d'actuary du 02/12/2026) ; réserve : la classe relative est fragile pour
  # la courbure près de 0 (cas quasi gompertzien ; 1,8e-3 et 4,2e-3 sous
  # R20).
  "fermeture/resultat/segments/force_ancrage" = 1e-3, "fermeture/resultat/segments/force_debut_fenetre_pente" = 1e-3,
  "fermeture/resultat/segments/force_fin_fenetre_pente" = 1e-3, "fermeture/resultat/segments/pente_pivot" = 1e-3,
  "fermeture/resultat/segments/courbure" = 1e-3,
  "fermeture/resultat/sensibilite_variantes/pente_pivot" = 1e-3,
  "fermeture/resultat/sensibilite_variantes/courbure" = 1e-3,
  "fermeture/resultat/sensibilite/valeur" = 1e-3, "fermeture/resultat/sensibilite/part_zone_fermee" = 1e-3,
  "fermeture/resultat/sensibilite/valeur_table_finale" = 1e-3, "fermeture/resultat/sensibilite/ecart" = 1e-3,
  "fermeture/resultat/sensibilite/ecart_relatif" = 1e-3,
  # Étape comparaison (#524 ; R23, R24 ; ADR 0023) : toute clé commence par
  # `comparaison/` (#175). 27 clés posées à l'étape (R) de B58 avant la création
  # de R23 et de R24 (précédent : étape (R) de B53), classes du plan
  # d'actuary-approfondi de l'étape (R) de B58, § 2, mesurées sous 23
  # permutations de l'entrée de R23 et de R24 (graines 22028701 à 22028703 et
  # 22028711 à 22028730, hors plateforme de référence : constats de mesure, pas
  # bornes démontrées) ; décision du mainteneur du 10/12/2026 (M899) pour la
  # classe 1e-12 des facteurs, espérances, survie_derniere et rapport.
  # exacte : paramètres déclarés et leurs échos dans la fiche ; taux déclaré
  # recopié (précédent : fermeture/resultat/sensibilite/taux). Les q de la
  # table de comparaison recopiés (lus, décalés, ou extremum sous la
  # conjonction : aucune arithmétique), exacts jusqu'à l'étape P4 de B59,
  # restent exacts par garde_qx_imprimes() (ci-dessous) : lignes d'état
  # imprimee et lignes de conjonction.
  "comparaison/parametres/ages_tarif" = 0, "comparaison/parametres/taux_tarif" = 0,
  "comparaison/parametres/annees_effet" = 0, "comparaison/parametres/ages_provisions" = 0,
  "comparaison/parametres/taux_provisions" = 0, "comparaison/parametres/annees_inventaire" = 0,
  "comparaison/parametres/durees" = 0,
  "comparaison/ages_tarif" = 0, "comparaison/taux_tarif" = 0, "comparaison/annees_effet" = 0,
  "comparaison/ages_provisions" = 0, "comparaison/taux_provisions" = 0, "comparaison/annees_inventaire" = 0,
  "comparaison/durees" = 0,
  "comparaison/resultat/facteurs/taux" = 0, "comparaison/resultat/ecarts/taux" = 0,
  # 1e-12 (étape P4 de B59, Q-A1 ; avis d'actuary) : qx_comparaison porte,
  # sous la lecture fermee (#529), des q calculés (âges remplacés et
  # extrapolés, loi ajustée par exp et log de la libm) : écart relatif
  # maximal 1,53e-15 sous perturbation à 1 ulp des q imprimés (marge 654 ;
  # tests/mesures/regle_absolue_permutation.R b59, plan provisoire de R27).
  # Desserrée d'exacte : les lignes recopiées restent exactes par la garde
  # garde_qx_imprimes() : lignes recopiées de la table imprimée
  # (etat_comparaison « imprimee », sous les deux lectures) et lignes de
  # conjonction (extremum recopié de sa ligne source, R/validation.R) ;
  # exercée sur R23 et R24 par test_reproductibilite.R (décomptes, témoins
  # d'un ulp sur une ligne de conjonction et sur sa source) et sur la fixture
  # K1 de tests/unitaires/test_comparaison_fermee.R (T15).
  "comparaison/resultat/qx/qx_comparaison" = 1e-12,
  # optimisation : copie de table/valeurs/qx, qui prend la classe de sa source
  # (ADR 0009, annotation du 08/12/2026, (d) 5 ; écart relatif maximal mesuré
  # 9,1e-14) ; qx/ecart, différence de deux q, sensible à l'annulation (écart
  # relatif sous permutation jusqu'à 2,75e-10), est jugée par la règle absolue
  # d'ECHELLES_ABSOLUES (échelle qx_experience, facteur 2, abs_1e-12 ; ligne
  # ajoutée au commit de création de R23 et R24, exécution 48684220799,
  # précédent a65b850) ; sa classe relative ne sert qu'à la complétude
  # (point 3.4).
  "comparaison/resultat/qx/qx_experience" = 1e-3, "comparaison/resultat/qx/ecart" = 1e-3,
  # 1e-12 (M899) : facteurs de rente (somme finie d'ordre fixé,
  # facteur_rente()), espérances de vie, survie_derniere (exp(-H_L), nulle pour
  # une table fermée) et rapport des facteurs, par exp et log1p de la libm ;
  # marge mesurée de 95 à 108 (aucun écart pour survie_derniere sous R23, 27
  # sous R24). ecarts/ecart, différence de deux facteurs du même ordre, est
  # jugée par la règle absolue d'ECHELLES_ABSOLUES (échelle
  # facteur_experience, facteur 2, abs_1e-12 ; marge 210 et 217 ; ligne ajoutée
  # au commit de création de R23 et R24, exécution 48684220799) ; sa classe relative ne sert qu'à la complétude. Écart au précédent de fermeture/resultat/sensibilite/valeur
  # (classe optimisation, grandeur calculée sur une table lissée, annotation
  # du 02/12/2026, (c) 1), décidé par le mainteneur (M899) : 1e-3 sur un
  # facteur de rente laisserait passer en silence un changement de 0,1 %.
  # Condition de réexamen (M899) : tout nouveau plan qui compare une table
  # produite par une optimisation itérative (LAML, wh_poisson ; R16, R17)
  # remesure ces clés avant sa création.
  "comparaison/resultat/facteurs/facteur" = 1e-12, "comparaison/resultat/facteurs/survie_derniere" = 1e-12,
  "comparaison/resultat/ecarts/facteur_experience" = 1e-12,
  "comparaison/resultat/ecarts/facteur_comparaison" = 1e-12, "comparaison/resultat/ecarts/rapport" = 1e-12,
  "comparaison/resultat/ecarts/ecart" = 1e-12,
  "comparaison/resultat/esperances/esperance_vie_abregee" = 1e-12,
  "comparaison/resultat/esperances/esperance_vie_complete" = 1e-12,
  # Fermeture d'une table de comparaison (#529 ; R27 ; ADR 0024, point 8) :
  # 18 clés posées à l'étape P4 de B59 avant la création de R27, classe a
  # priori par famille d'opérations (avis d'actuary, handoff de B59, § 2)
  # confirmée par la règle des dix fois sur le plan provisoire de R27 (plan
  # de R23, Kannisto K1 de TH 00-02 et de la table importée de R8) : 23
  # permutations (sans effet : la fermeture ne lit que la table imprimée) et
  # perturbation à 1 ulp des q imprimés de la table importée
  # (tests/mesures/regle_absolue_permutation.R b59, hors plateforme de
  # référence : constats de mesure, pas bornes démontrées). exacte :
  # paramètres déclarés et leurs échos dans la fiche ; force terminale
  # recopiée (aucun élément fini sous K1) ; q_avant_raccordement, q imprimé
  # recopié.
  "comparaison/parametres/fermeture_age_raccordement" = 0, "comparaison/parametres/fermeture_age_fin_table" = 0,
  "comparaison/parametres/fermeture_age_min_ajustement" = 0, "comparaison/parametres/fermeture_age_max_ajustement" = 0,
  "comparaison/fermeture_age_raccordement" = 0, "comparaison/fermeture_age_fin_table" = 0,
  "comparaison/fermeture_age_min_ajustement" = 0, "comparaison/fermeture_age_max_ajustement" = 0,
  "comparaison/resultat/fermetures/force_terminale" = 0, "comparaison/resultat/fermetures/q_avant_raccordement" = 0,
  # 1e-12 : paramètres ajustés en forme close (K1, R/fermeture.R, sans
  # lm.fit ni itération), q de raccordement, discontinuité et survie de la
  # loi, par exp et log de la libm ; écart maximal 1,77e-15 sous
  # perturbation (marge 566). r2_centre, pente_pivot et courbure : aucun
  # élément fini sous K1 (classe de complétude, point 3.4).
  "comparaison/resultat/fermetures/ln_b_estime" = 1e-12, "comparaison/resultat/fermetures/c_estime" = 1e-12,
  "comparaison/resultat/fermetures/r2_centre" = 1e-12,
  "comparaison/resultat/fermetures/survie_loi_fin_sur_raccordement" = 1e-12,
  "comparaison/resultat/fermetures/pente_pivot" = 1e-12, "comparaison/resultat/fermetures/courbure" = 1e-12,
  "comparaison/resultat/fermetures/q_raccordement" = 1e-12, "comparaison/resultat/fermetures/discontinuite" = 1e-12,
  # Étape marge (#530 ; R25, R26 ; ADR 0024) : toute clé commence par
  # `marge/` (#175) ou par `table/` (table/marge, ci-dessus). 25 clés posées
  # à l'étape P4 de B59 avant la création de R25 et de R26, classe a priori
  # par famille d'opérations (avis d'actuary, handoff de B59, § 2) confirmée
  # par la règle des dix fois sur 23 permutations des plans provisoires de
  # R25 (plan de R18, k = 1 et 1,2 sur q) et de R26 (plan de R21, k = 0,9
  # sur l'intensité, taux de 0 et 2 %, non fixés par l'ADR) et des
  # perturbations à 1 ulp de k (tests/mesures/regle_absolue_permutation.R
  # b59, hors plateforme de référence : constats de mesure, pas bornes
  # démontrées). exacte : paramètres déclarés et leurs échos dans la fiche,
  # taux recopiés ; le facteur recopié dans tables est en optimisation (#531 ;
  # même motif et même garde que table/marge/facteur_marge, ci-dessus).
  "marge/parametres/facteur" = 0, "marge/parametres/taux_techniques" = 0,
  "marge/facteur" = 0, "marge/taux_techniques" = 0,
  "marge/resultat/tables/facteur_marge" = 1e-3, "marge/resultat/facteurs/taux" = 0,
  # optimisation : q avant la marge (recopie de table/valeurs/qx, classe de
  # sa source) et après (k q plafonné, ou 1 - (1 - q)^k) ; écart 4,69e-13.
  "marge/resultat/valeurs_marge/qx_avant" = 1e-3, "marge/resultat/valeurs_marge/qx_apres" = 1e-3,
  # 1e-12 (M899) : espérances et facteurs de rente de la table avant la
  # marge, facteurs après, rapport des facteurs, survie_derniere (nulle pour
  # une table fermée : non exercée sous R25 et R26) ; écart maximal 6,92e-14
  # (esperance_vie_abregee_avant : marge 14,4).
  "marge/resultat/valeurs_marge/esperance_vie_abregee_avant" = 1e-12,
  "marge/resultat/valeurs_marge/esperance_vie_complete_avant" = 1e-12,
  "marge/resultat/valeurs_marge/survie_derniere_avant" = 1e-12,
  "marge/resultat/valeurs_marge/survie_derniere_apres" = 1e-12,
  "marge/resultat/facteurs/facteur_avant" = 1e-12, "marge/resultat/facteurs/facteur_apres" = 1e-12,
  "marge/resultat/facteurs/rapport" = 1e-12,
  # 1e-10 : espérances après la marge, écart à la classe a priori 1e-12
  # (M899) : écart maximal 6,19e-13 (abrégée) et 1,04e-13 (complète) sous
  # permutation, marge 1,6 et 9,6 à 1e-12, 162 et 962 à 1e-10 (élément le
  # plus sensible : espérance de quelques centièmes d'année près du q porté
  # à 1 de R25). Cette classe est un constat de mesure (hors plateforme de
  # référence) sur les plans R21 et R25 à R27, pas une borne (ADR 0009,
  # annotation du 13/12/2026, (e)).
  # Un plan est remesuré par le mode b59 de tests/mesures/
  # regle_absolue_permutation.R (ou mode b76 pour une marge par quantile)
  # avant la création de sa référence si, à un
  # âge où q' != q, on a q' < 1 et 1 - q' < 2,9e-3 (minimum mesuré : 2,87e-3,
  # R25, table F). Les tables à k = 1 en sont exemptes : q' = q au bit près
  # par construction.
  "marge/resultat/valeurs_marge/esperance_vie_abregee_apres" = 1e-10,
  "marge/resultat/valeurs_marge/esperance_vie_complete_apres" = 1e-10,
  # optimisation : survies en zone fermée et jusqu'au premier âge porté à 1
  # (produits de 1 - q sur la zone ; valeurs de 1e-24 à 1e-7), tranchées par
  # la mesure et l'avis d'actuary (P4 de B59 ; note (R) (iii)) : sous R25,
  # survie_zone_avant est identical() à table/zone_fermee/
  # l_fin_sur_l_raccordement (optimisation), même nombre, et en prend la
  # classe ; conditionnement somme de q / (1 - q) sur la zone de 998 (H) et
  # 1041 (F) sous R25, sans borne quand q s'approche de 1 ; les survies
  # après la marge gardent la classe de leur source qx_apres. Écart maximal
  # 9,34e-13 (survie_porte_a_un_apres) : marge 1,07 à 1e-12, 107 à 1e-10.
  "marge/resultat/tables/survie_zone_avant" = 1e-3, "marge/resultat/tables/survie_zone_apres" = 1e-3,
  "marge/resultat/tables/survie_porte_a_un_avant" = 1e-3,
  "marge/resultat/tables/survie_porte_a_un_apres" = 1e-3,
  # Marge par quantile (#531 ; ADR 0009, annotation du 28/12/2026, (b)) : 21 clés
  # posées avant la création de R36. exacte : paramètres déclarés, leurs échos dans
  # la fiche et leur recopie par table.
  "marge/quantile_niveau" = 0, "marge/quantile_age" = 0, "marge/quantile_duree" = 0, "marge/quantile_taux" = 0,
  "marge/parametres/quantile_niveau" = 0, "marge/parametres/quantile_age" = 0,
  "marge/parametres/quantile_duree" = 0, "marge/parametres/quantile_taux" = 0,
  "marge/resultat/quantile/quantile_niveau" = 0, "marge/resultat/quantile/quantile_age" = 0,
  "marge/resultat/quantile/quantile_duree" = 0, "marge/resultat/quantile/quantile_taux" = 0,
  # optimisation : rente de la table et des réplications, facteur et erreurs
  # Monte-Carlo, fonctions de q_x de cette classe.
  "marge/resultat/quantile/grandeur_avant" = 1e-3, "marge/resultat/quantile/ecart_type_grandeur" = 1e-3,
  "marge/resultat/quantile/grandeur_quantile" = 1e-3, "marge/resultat/quantile/emc_grandeur" = 1e-3,
  "marge/resultat/quantile/grandeur_apres" = 1e-3, "marge/resultat/quantile/facteur_marge" = 1e-3,
  "marge/resultat/quantile/emc_facteur" = 1e-3,
  # 1e-14 : fonctions élémentaires des décomptes et du niveau.
  "marge/resultat/quantile/masse_min" = 1e-14, "marge/resultat/quantile/masse_max" = 1e-14,
  # Étape incertitude (#644 ; R34, R35 ; ADR 0028, point 12.3 ; spécification
  # d'actuary-approfondi du 26/12/2026, § 6) : toute clé commence par
  # `incertitude/` (#175). 18 clés posées avant la création des fichiers ; les
  # décomptes (demandées, utiles, refusées, admises, par motif, unités, âges)
  # sont integer, sans clé, donc comparés exactement.
  # exacte : paramètres déclarés et leurs échos dans la fiche.
  "incertitude/parametres/replications" = 0, "incertitude/parametres/niveau" = 0,
  "incertitude/replications" = 0, "incertitude/niveau" = 0,
  # optimisation : q_x de la table avant marge (classe de table/valeurs/qx) et
  # ce qui en dérive, réplication par réplication.
  "incertitude/resultat/valeurs/qx" = 1e-3,
  "incertitude/resultat/valeurs/borne_inf" = 1e-3, "incertitude/resultat/valeurs/borne_sup" = 1e-3,
  "incertitude/resultat/valeurs/emc_borne_inf" = 1e-3, "incertitude/resultat/valeurs/emc_borne_sup" = 1e-3,
  "incertitude/resultat/valeurs/erreur_type_qx" = 1e-3, "incertitude/resultat/valeurs/emc_erreur_type_qx" = 1e-3,
  "incertitude/resultat/valeurs/erreur_type_ln_intensite" = 1e-3,
  "incertitude/resultat/valeurs/emc_erreur_type_ln_intensite" = 1e-3,
  # 1e-14 : fonctions élémentaires des décomptes et du niveau.
  "incertitude/resultat/replications/part_refusee" = 1e-14, "incertitude/resultat/replications/emc_part_refusee" = 1e-14,
  "incertitude/resultat/replications/masse_min" = 1e-14, "incertitude/resultat/replications/masse_max" = 1e-14,
  # 1e-12 : quantile d'une loi bêta.
  "incertitude/resultat/replications/borne_sup_part_refusee" = 1e-12,
  # 1e-12 : écarts après - avant (espérances, facteurs), jugés par la règle
  # absolue d'ECHELLES_ABSOLUES (abs_1e-12, facteur 2, échelle soeur ;
  # précédent comparaison/resultat/ecarts/ecart), qui admet l'échelle nulle
  # sur ces trois lignes (#542 ; l'échelle soeur, esperance_vie_complete_avant
  # pour les deux espérances depuis #531, M1271, facteur_avant pour les
  # facteurs, vaut 0 au dernier âge d'une table fermée, et facteur_avant sous « echu ») ; la classe relative ci-dessous
  # ne sert plus qu'à la complétude (point 3.4), jamais de repli pour un
  # élément couvert. Historique de la classe relative (704c888, règle
  # relative faute de ligne déclarable) : écart relatif maximal 3,98e-14 sous
  # permutation, 1,9e-14 sous perturbation de k != 1 (marge 25). Sous une
  # table à k = 1, l'écart est nul par construction (appliquer_marge() rend
  # qx sans calcul, puis grandeurs_marge() s'applique au même vecteur avant
  # et après ; R25 table H, R27 entière) ; la règle absolue ne le juge plus
  # au bit près : |b| <= 2e-12 x S y est « sous tolérance » (effet en bandes,
  # comme à M671 pour sensibilite/ecart). L'identité est gardée par les tests
  # unitaires M1 (appliquer_marge(), k = 1 : qx identical()) et M7 T2 (marge
  # neutre : écarts nuls) de tests/unitaires/test_marge.R et par l'invariant
  # (m-viii) de controler_table_apres_marge(), non par cette tolérance ; k = 1
  # + 1 ulp les rend non nuls (changement de modèle, exclu de la mesure).
  # Classe : constat de mesure (hors plateforme
  # de référence) sur R21 et R25 à R27, pas une borne (ADR 0009, annotation
  # du 13/12/2026, (e)). Un plan est remesuré (mode b59, ou mode b76 pour
  # une marge par quantile, comme ci-dessus) avant la création de sa
  # référence si (i) une de ses tables a un k != 1 hors des couples
  # (échelle, k) mesurés, (qx, 1,2) et (intensite, 0,9), et de leurs voisins
  # à 1 ulp ; un k = 1 +- quelques ulp n'est pas mesuré ; (ii) ou si la
  # condition sur q' des espérances après la marge est remplie (1 - q' <
  # 2,9e-3 à un âge où q' != q) ; (iii) ou si |après| / |avant| dépasse 10 à
  # un âge (réserve d'actuary sur l'échelle `*_avant`, #542).
  "marge/resultat/valeurs_marge/ecart_esperance_vie_abregee" = 1e-12,
  "marge/resultat/valeurs_marge/ecart_esperance_vie_complete" = 1e-12,
  "marge/resultat/facteurs/ecart" = 1e-12,
  # Suivi d'expérience (#661 ; R37, R38 ; ADR 0029, seconde annotation, (ae)) : clés
  # sous `suivi/` et `fiche/plan/suivi/`, invariant (f) de test_reproductibilite.R.
  # Classes visées par actuary le 31/12/2026 (ADR 0029, seconde annotation, (ai)) :
  # constat de mesure sur 23 permutations des lignes du suivi et, pour R38, de l'entrée
  # de R25, hors plateforme de référence (tests/mesures/regle_absolue_permutation.R b78).
  # exacte : échos du plan ; quantiles de Poisson, à valeurs entières
  "suivi/parametres/niveau" = 0, "suivi/parametres/tranches_age" = 0, "suivi/parametres/replications" = 0,
  "suivi/parametres/seuil_attendus_regroupement" = 0,
  "fiche/plan/suivi/niveau" = 0, "fiche/plan/suivi/tranches_age" = 0, "fiche/plan/suivi/replications" = 0,
  "suivi/resultat/ages/observes_fluctuation_inf" = 0, "suivi/resultat/ages/observes_fluctuation_sup" = 0,
  # 1e-14 : une ou deux opérations sur des décomptes (écart nul mesuré)
  "suivi/resultat/intervalles/plafond" = 1e-14, "suivi/resultat/tests/erreur_monte_carlo" = 1e-14,
  # 1e-12 : sommes et parts d'exposition (écart maximal mesuré 3,8e-15, marge 264)
  "suivi/resultat/cellules/exposition_centrale" = 1e-12, "suivi/resultat/non_compares/exposition_centrale" = 1e-12,
  "suivi/resultat/non_compares/exposition_autre_table" = 1e-12, "suivi/resultat/lignes/exposition_centrale" = 1e-12,
  "suivi/resultat/ages/exposition_centrale" = 1e-12, "suivi/resultat/structure/exposition_centrale" = 1e-12,
  "suivi/resultat/structure/part_exposition" = 1e-12, "suivi/resultat/structure/exposition_construction" = 1e-12,
  "suivi/resultat/structure/part_exposition_construction" = 1e-12, "suivi/diagnostics/identite/recus" = 1e-12,
  "suivi/diagnostics/identite/compares" = 1e-12, "suivi/diagnostics/identite/non_compares" = 1e-12,
  # 1e-10 : taux de la table suivie et grandeurs qui en viennent, comme
  # validation/resultat/cellules/{taux_table, attendus} (écart maximal mesuré
  # 1,7e-13 sur R38, marge 588)
  "suivi/resultat/cellules/qx_table" = 1e-10, "suivi/resultat/cellules/attendus" = 1e-10,
  "suivi/resultat/cellules/qx_avant_marge" = 1e-10, "suivi/resultat/cellules/attendus_avant_marge" = 1e-10,
  "suivi/resultat/lignes/attendus" = 1e-10, "suivi/resultat/lignes/rapport" = 1e-10,
  "suivi/resultat/lignes/borne_inf" = 1e-10, "suivi/resultat/lignes/borne_sup" = 1e-10,
  "suivi/resultat/ages/attendus" = 1e-10, "suivi/resultat/ages/rapport" = 1e-10,
  "suivi/resultat/tests/valeur" = 1e-10, "suivi/resultat/structure/attendus" = 1e-10,
  "suivi/resultat/structure/part_attendus" = 1e-10,
  # Écarts O - A et leurs bornes, qui s'annulent : la classe relative ne suffit pas
  # (2,0e-11 mesuré, marge 5). Jugés par la règle absolue d'ECHELLES_ABSOLUES, à
  # l'échelle des attendus de la même ligne (marge 588) ; la classe relative ne sert
  # qu'à la complétude (invariant (i)).
  "suivi/resultat/lignes/ecart" = 1e-10, "suivi/resultat/lignes/ecart_borne_inf" = 1e-10,
  "suivi/resultat/lignes/ecart_borne_sup" = 1e-10, "suivi/resultat/ages/ecart" = 1e-10)

# --- règle absolue à une échelle déclarée (ADR 0009, annotation du 26/11/2026,
# (b) et (c) ; #243, M429, M604) -----------------------------------------------

# Classes absolues, distinctes de CLASSES_TOLERANCE : nom_classe() retrouve une
# classe relative par sa valeur, et 1e-10 comme 1e-12 sont déjà des classes
# relatives ((b) 1). Statut de tau : constat de mesure sur vingt-trois
# permutations des lignes de l'entrée, non borne
# démontrée ((c) 3) ; condition de réexamen : (c) 5.
CLASSES_ABSOLUES <- c("abs_1e-10" = 1e-10, "abs_1e-12" = 1e-12)

# Déclarations (b) 2 : une ligne couvre un chemin double si `cle` en est un
# suffixe, segment par segment (comme cles_de()). `selection` NA : tous les
# éléments sont couverts et `echelle` nomme une colonne soeur (même table,
# même longueur), S_i étant sa valeur à la ligne i ; sinon `selection` et
# `echelle` sont des égalités `colonne=valeur` séparées par `;`, sur des
# colonnes soeurs de type character, comparées en chaînes exactes, qui
# désignent chacune un élément et un seul du même vecteur (S : la valeur de
# l'élément désigné par `echelle`). Règle : |a - b| <= tau x facteur x S_i,
# S lue du côté de la référence, quels que soient les signes et la présence
# d'un zéro ((b) 3). Les colonnes sont découpées par strsplit(), jamais
# évaluées. Facteurs ((c) 1) : borne de l'erreur d'arrondi de la différence,
# exprimée en multiples de S. Chaque opérande qui porte une erreur d'arrondi
# compte pour |coefficient| x |opérande| / S. Différences de taux calculés,
# dont l'échelle est un opérande et dont les autres opérandes sont du même
# ordre : somme des |coefficients| (2 pour delta1 et ordre_segments/ecart, 4
# pour delta2). Différence entre un total calculé et un total observé pris
# pour échelle : 1, le total calculé étant de l'ordre de S (Sigma m = Sigma D
# à la convergence pour residu_conservation_0 ; A = O / SMR pour la ligne
# smr/ecart, approximation absorbée par la marge, (c) 4). 120 pour le moment
# d'ordre 1 (Sigma x D <= 120 Sigma D pour des âges au plus égaux à 120 :
# invariant (x), AGE_MAXIMAL_MOMENT). Statut : majoration heuristique, non
# borne démontrée ; tau est un constat de mesure ((c) 3). Résidus de la
# validation (annotation du 29/11/2026, (b) et (c) ; #385), échelle A
# (colonne soeur attendus), classe abs_1e-10 : residu_reponse = D - A,
# facteur 1 ; residu_pearson = (D - A) / sqrt(A), facteur 6, borne du
# facteur de cellule F_P = (D + A) / (2 A^(3/2)) ; residu_deviance, facteur
# 6, borne de F_D = |A - D| / (A |r_D|) augmentée d'une unité, réserve du
# bruit d'évaluation par annulation (heuristique) ; les deux bornes ne valent
# que sous l'invariant (xi), contrôlé par echelle_de().
# fluctuation_inf_asymptotique : échelle u_a (fluctuation_sup_asymptotique de
# la cellule), facteur 1. Écart de sensibilité de la fermeture
# (fermeture/resultat/sensibilite/ecart = valeur - valeur_table_finale ;
# #432 ; étape (R2) de B46) : échelle valeur_table_finale (colonne soeur,
# espérance de vie ou facteur de rente de la table finale, > 0), facteur 2
# (différence de deux opérandes de l'ordre de S), classe abs_1e-12 ; la
# classe relative ne suit pas l'annulation (écart relatif sous permutation
# jusqu'à 1,38e-07 sous R19 selon l'avis d'actuary, écart absolu de l'ordre
# d'un ulp de la valeur ; caebf60) ; max |a - b| / valeur_table_finale sur
# vingt-trois permutations (tests/mesures/regle_absolue_permutation.R
# modes 430, 431, 433, contre les fichiers commités) : 6,5e-14 (R18, marge
# 31), 1,33e-15 (R19, marge 1499), 2,26e-14 (R20, marge 88) ; avis
# d'actuary du 02/12/2026, visa du mainteneur du 02/12/2026, annotation de
# l'ADR 0009 à venir. Écarts de la comparaison (#524 ; R23, R24 ; plan
# d'actuary-approfondi de l'étape (R) de B58, § 2) : ecarts/ecart =
# facteur_experience - facteur_comparaison (rapport des deux de 0,68 à 1,57),
# échelle facteur_experience, facteur 2, abs_1e-12, même forme que
# sensibilite/ecart ; qx/ecart = différence de deux q, échelle qx_experience,
# facteur 2, abs_1e-12, même forme que delta1 ; max |a - b| / (facteur x S) sur
# vingt-trois permutations : marges 210 et 217 (ecarts/ecart, R23 et R24), 22
# et 22,1 (qx/ecart) ; lignes ajoutées au commit de création de R23 et R24
# (exécution 48684220799, sur 408f725, le 11/12/2026, visa du mainteneur ;
# précédent a65b850). Écarts « après - avant » de la marge (#542 ; R25, R26,
# R27) : marge/resultat/valeurs_marge/ecart_esperance_vie_abregee et
# ecart_esperance_vie_complete (échelle soeur esperance_vie_complete_avant pour
# les deux depuis #531, M1271 ; voir plus bas) et marge/resultat/facteurs/ecart (échelle
# facteur_avant), facteur 2, abs_1e-12, même forme que ecarts/ecart. Ces trois
# lignes seules portent `echelle_nulle` = TRUE : l'échelle soeur est nulle au
# dernier âge d'une table fermée (facteur_avant aussi sous la convention
# « echu »), où l'écart l'est aussi (q_omega = 1 conservé exactement) ; S = 0
# y est admise là où la valeur de référence est nulle (±0 confondus), et la
# comparaison y est exacte (|a - b| <= tau x facteur x 0 : norme infinie dès
# que a != b, aucun repli). Partout ailleurs, S = 0 reste une déclaration
# invalide (invariant (viii) d'echelle_de(), non amendé en général : décision
# B3 (a) du mainteneur, M960 ; annotation du 13/12/2026 de l'ADR 0009 ; avis
# d'actuary-approfondi, commentaire 7677419694 de #542). Marges (mode b59 de
# tests/mesures/regle_absolue_permutation.R, vingt-trois permutations et
# perturbations à 1 ulp, hors plateforme de référence : constats de mesure,
# non bornes) : marge minimale 14,3 (R25, ecart_esperance_vie_abregee), 4,31e3
# (R26, même clé), 72,7 et 4,6e3 (ecart_esperance_vie_complete, R25 et R26),
# 1,74e3 et 4,18e3 (facteurs/ecart, R25 et R26) ; aucun élément S = 0
# différent. Réserve (actuary) : l'échelle `*_avant` suppose |après| du même
# ordre que |avant|. Condition de remesure (iii) de #542, exécutable depuis
# #553 dans tests/test_reproductibilite.R (rapports_remesure_iii(),
# RAPPORT_REMESURE_MAXIMAL = 10) : dans toute référence lue qui porte l'une de
# ces trois clés, un rapport |après| / |avant| supérieur à 10 en un élément où
# « avant » est fini et strictement positif fait échouer la batterie. La règle
# absolue est alors à remesurer (mode b59 de
# tests/mesures/regle_absolue_permutation.R, ou mode b76 pour une marge par
# quantile). Échelle de
# ecart_esperance_vie_abregee (#531 ; décision du mainteneur du 29/12/2026,
# M1271 ; avis d'actuary-approfondi ; annotation de l'ADR 0009) :
# esperance_vie_complete_avant au lieu de esperance_vie_abregee_avant, classe et
# facteur inchangés. Sous la marge par quantile, le facteur est calculé et porte
# un bruit relatif d'environ 1e-13 ; à 129 ans, l'espérance abrégée se réduit à la
# probabilité de survivre un an (0,002 an), où ce bruit est multiplié par
# |ln(1 - q)|, environ 6 : marge 2,29 sur le plan de R36 (mode b76), pour 10
# exigés, et 20,9 avec la nouvelle échelle. L'espérance complète étant au moins
# égale à l'abrégée, les marges de R25 et de R26 augmentent : 713 et 4,79e3 au lieu
# de 14,3 et 4,31e3 (mode b59) ; les deux colonnes s'annulent aux mêmes âges dans
# R25 à R27. La condition (iii) lit alors, pour la clé abrégée aussi, le rapport des
# espérances complètes (rapports_remesure_iii() déduit ses colonnes de l'échelle),
# ce qui suffit : l'abrégée après marge ne dépasse pas la complète après marge.
# Écarts O - A du suivi et leurs bornes (#661 ; R37, R38 ; avis d'actuary du
# 31/12/2026) : échelle attendus de la même ligne, facteur 1, abs_1e-10, même forme que
# residu_reponse ; max |a - b| / S sur vingt-trois permutations : 1,7e-13, marge 588
# (mode b78). Limite : une ligne sans cellule comparée (état
# aucune_cellule_comparee) a des attendus nuls, donc une échelle S = 0 et une
# déclaration invalide ; R37 et R38 n'en portent aucune. Un plan qui en porterait
# demanderait d'abord d'admettre l'échelle nulle pour ces clés.
# À réexaminer si l'intensité ne croît pas avec l'âge aux âges élevés. Toute modification est
# annotée dans l'ADR 0009, datée, avec l'avis d'actuary (point 9.3).
ECHELLES_ABSOLUES <- data.frame(
  cle = c("lissage/resultat/segments/residu_conservation_0",
          "lissage/resultat/segments/residu_conservation_1",
          "validation/resultat/statistiques/valeur",
          "coherence_regularite/resultat/ages/delta1",
          "coherence_regularite/resultat/ages/delta2",
          "coherence_regularite/resultat/ordre_segments/ecart",
          "validation/resultat/cellules/residu_reponse",
          "validation/resultat/cellules/residu_pearson",
          "validation/resultat/cellules/residu_deviance",
          "validation/resultat/cellules/fluctuation_inf_asymptotique",
          "fermeture/resultat/sensibilite/ecart",
          "comparaison/resultat/ecarts/ecart",
          "comparaison/resultat/qx/ecart",
          "marge/resultat/valeurs_marge/ecart_esperance_vie_abregee",
          "marge/resultat/valeurs_marge/ecart_esperance_vie_complete",
          "marge/resultat/facteurs/ecart",
          "suivi/resultat/lignes/ecart",
          "suivi/resultat/lignes/ecart_borne_inf",
          "suivi/resultat/lignes/ecart_borne_sup",
          "suivi/resultat/ages/ecart"),
  selection = c(NA, NA, "statistique=smr;grandeur=ecart", rep(NA, 17L)),
  echelle = c("evenements", "evenements", "statistique=smr;grandeur=observes", "qx", "qx", "g_superieure",
              "attendus", "attendus", "attendus", "fluctuation_sup_asymptotique", "valeur_table_finale",
              "facteur_experience", "qx_experience",
              "esperance_vie_complete_avant", "esperance_vie_complete_avant", "facteur_avant", rep("attendus", 4L)),
  facteur = c(1, 120, 1, 2, 4, 2, 1, 6, 6, 1, 2, 2, 2, 2, 2, 2, rep(1, 4L)),
  classe = c("abs_1e-10", "abs_1e-10", "abs_1e-10", "abs_1e-12", "abs_1e-12", "abs_1e-12",
             "abs_1e-10", "abs_1e-10", "abs_1e-10", "abs_1e-10", "abs_1e-12", "abs_1e-12", "abs_1e-12",
             "abs_1e-12", "abs_1e-12", "abs_1e-12", rep("abs_1e-10", 4L)),
  echelle_nulle = c(rep(FALSE, 13L), rep(TRUE, 3L), rep(FALSE, 4L)),
  stringsAsFactors = FALSE)
# Invariant (x) : le facteur 120 de la clé CLE_MOMENT_AGE n'est une borne que
# si la plage d'âges du lissage (CHEMIN_PLAGE_LISSAGE, lue dans la référence)
# s'arrête au plus à AGE_MAXIMAL_MOMENT.
CLE_MOMENT_AGE <- "lissage/resultat/segments/residu_conservation_1"
CHEMIN_PLAGE_LISSAGE <- "etapes/lissage/parametres/plage_ages"
AGE_MAXIMAL_MOMENT <- 120
# Invariant (xi) (annotation du 29/11/2026, (d)) : pour tout élément de valeur
# de référence finie, F_P <= facteur de la ligne de CLE_RESIDU_PEARSON et
# F_D <= facteur - 1 de la ligne de CLE_RESIDU_DEVIANCE (limite 1 / sqrt(A)
# si r_D = 0) ; A lu dans la colonne soeur COLONNE_ATTENDUS_CELLULE, D dans
# COLONNE_EVENEMENTS_CELLULE, r_D dans le vecteur, côté référence. Les
# bornes se lisent sur la ligne d'ECHELLES_ABSOLUES, jamais en constante.
CLE_RESIDU_PEARSON <- "validation/resultat/cellules/residu_pearson"
CLE_RESIDU_DEVIANCE <- "validation/resultat/cellules/residu_deviance"
COLONNE_ATTENDUS_CELLULE <- "attendus"
COLONNE_EVENEMENTS_CELLULE <- "evenements"

# Verdicts propres aux règles de l'annotation du 26/11/2026 ((b) 5, (f) 4).
VERDICT_ECHELLE_INVALIDE <- "déclaration d'échelle invalide"
VERDICT_CONSTAT <- "constat hors plateforme de référence"

# --- règle (d) 4 arrêtée : constat hors plateforme de référence (ADR 0009,
# annotation du 26/11/2026, (f) ; #243, D11 de M604, M606) ---------------------

# Chemins complets, exacts (aucun préfixe), dont l'écart par des paires de
# valeurs finies devient « constat hors plateforme de référence » en régime
# de constat (regime_comparaison()), sous la condition de cause de (f) 4.
# Propriété du fichier de référence d'un plan, déclarée par plan ((f) 2) :
# R15, R18, R19, R20 et R21, les quatre recopies exactes de q (R18, R19, R20 :
# plan de R15 avec une fermeture, mêmes chemins en écart sous vingt-trois
# permutations, tests/mesures/regle_absolue_permutation.R modes 430, 431 et
# 433 ; R18 : avis d'actuary du 02/12/2026, étape (R1) de B46, #430 ; R19 et
# R20 : caebf60, avis d'actuary du 02/12/2026, étape (R2) de B46, #431,
# #433 ; R21 : plan de R19 avec une table unique, 1,5e-13 à 4,5e-13 sous
# vingt-trois permutations, avis d'actuary du 08/12/2026, (c) 1 et constats
# hors plateforme, étape (R) de B53, #450) ; R35 (plan de R18 avec l'étape
# incertitude, #644), les quatre lignes de R18, dont il reprend les étapes au
# bit près, posées avant la création de son fichier ; R36 (plan de R35 avec une
# marge par quantile, #531), les quatre lignes de R35 (mode b76 de
# tests/mesures/regle_absolue_permutation.R), posées de même ; R25 et R26 (plans de R18 et de
# R21 avec l'étape marge, #530, #485), les quatre recopies exactes de q,
# celles de leur parent (mode b59 de tests/mesures/regle_absolue_permutation.R,
# plans définitifs ; visa du mainteneur du 12/12/2026, M941, étape (R) de
# B59 ; lignes posées avant la création des fichiers, contrôlées à leur
# création, defauts_constats() de tests/test_reproductibilite.R) ; R16 et
# R17, les onze doubles de etapes/validation/ calculés à partir de la table
# lissée. Toute
# modification est une modification du critère : annotation datée, avec
# l'avis d'actuary (point 9.3). Les résidus de la validation de R15 n'y sont
# pas (#385, (i) 2).
CHEMINS_VALIDATION_LISSEE <- paste0("etapes/validation/", c(
  "parametres/ddl_effectifs/ddl_effectifs", "parametres/ddl_effectifs/ddl_effectifs_retenus",
  "resultat/cellules/qx_table", "resultat/cellules/taux_table", "resultat/cellules/attendus",
  "resultat/cellules/residu_reponse", "resultat/cellules/residu_pearson", "resultat/cellules/residu_deviance",
  "resultat/statistiques/valeur", "resultat/sous_groupes/attendus", "resultat/sous_groupes/smr"))
CHEMINS_RECOPIES_Q <- c("etapes/coherence_regularite/resultat/ages/qx",
                        "etapes/coherence_regularite/resultat/ordre_segments/g_superieure",
                        "etapes/coherence_regularite/resultat/ordre_segments/g_inferieure",
                        "etapes/validation/resultat/cellules/qx_table")
CONSTATS_HORS_PLATEFORME <- data.frame(
  plan = c(rep("R15", 4L), rep("R16", 11L), rep("R17", 11L), rep("R18", 4L), rep("R19", 4L), rep("R20", 4L),
           rep("R21", 4L), rep("R25", 4L), rep("R26", 4L), rep("R35", 4L), rep("R36", 4L)),
  chemin = c(CHEMINS_RECOPIES_Q, CHEMINS_VALIDATION_LISSEE, CHEMINS_VALIDATION_LISSEE, CHEMINS_RECOPIES_Q,
             CHEMINS_RECOPIES_Q, CHEMINS_RECOPIES_Q, CHEMINS_RECOPIES_Q, CHEMINS_RECOPIES_Q, CHEMINS_RECOPIES_Q,
             CHEMINS_RECOPIES_Q, CHEMINS_RECOPIES_Q),
  stringsAsFactors = FALSE)
# Invariant de complétude de (f) 2 : les douze doubles finis de
# etapes/validation/ de R16 et R17 qui ne dépendent pas de la table lissée
# (quatre échos du plan, trois constantes du module, dont le seuil de regroupement de
# #667, exposition hors plage, trois colonnes des cellules tirées des seules
# observations, nombre de réplications).
VALIDATION_HORS_TABLE_LISSEE <- paste0("etapes/validation/", c(
  "parametres/plage_ages", "parametres/tranches_age", "parametres/niveau", "parametres/replications",
  "parametres/n_max_wilcoxon_exact", "parametres/n_max_runs_exact", "parametres/seuil_attendus_regroupement",
  "diagnostics/exposition_hors_plage",
  "resultat/cellules/exposition_centrale", "resultat/cellules/taux_brut", "resultat/cellules/probabilite_brute",
  "resultat/monte_carlo/replications"))
# Préfixe des doubles dont la différence établit la condition de cause ((f) 4).
PREFIXE_CAUSE_CONSTAT <- "etapes/lissage/resultat/"

nom_classe <- function(tol) names(CLASSES_TOLERANCE)[match(tol, CLASSES_TOLERANCE)]

# Garde exacte des q recopiés de la comparaison (étape P4 de B59, Q-A1 ; avis
# d'actuary) : comparaison/resultat/qx/qx_comparaison est en classe 1e-12 (q
# calculés de la lecture fermee : remplacés, extrapolés) ; ses lignes
# recopiées restent exactes par cette garde, qui ne passe pas par TOLERANCES.
# Deux natures de recopie :
#  (i) lignes d'etat_comparaison égal à l'état « imprimee » de
#      ETATS_SUITE_FERMEE, sous les deux lectures (sous la lecture fermee, les
#      âges sous le raccordement sont aussi des recopies, R/validation.R,
#      ligne_qx()), jamais choisies par la colonne lecture : qx_comparaison
#      identical() au q de la table `tables[[table]]` lu à l'âge age_lu (l'âge
#      de la ligne si age_lu est NA : aucun décalage), au sexe sexe_table si la
#      table porte une colonne sexe, à la génération de la ligne si elle porte
#      une colonne generation ; une seule ligne de table exigée ;
#  (ii) lignes de porteur « conjonction » (extremum recopié, aucune
#      arithmétique ; R/validation.R, conjonction des q_x) : à q fini,
#      qx_comparaison identical() à celui de la ligne source, unique, de porteur
#      « table_comparaison », lecture imprimee, même comparaison, génération et
#      âge, de table, sexe_table et decalages égaux à table_extremum,
#      sexe_table_extremum et decalages_extremum ; à q NA, table_extremum NA
#      (aucune table n'a de valeur).
# `qx` : data.frame x$etapes$comparaison$resultat$qx ; `tables` : liste
# nommée des objets table_reference du plan. Rend TRUE, ou un texte qui nomme
# la première ligne en défaut et le nombre de lignes en défaut. Attributs
# `lignes` (lignes (i) gardées) et `lignes_conjonction` (lignes (ii) à q fini
# gardées).
garde_qx_imprimes <- function(qx, tables) {
  imprimee <- tablexp:::ETATS_SUITE_FERMEE[["imprimee"]]
  P <- tablexp:::PORTEURS_COMPARAISON
  k <- which(qx$etat_comparaison %in% imprimee)
  defauts <- character(0)
  for (i in k) {
    t <- tables[[qx$table[i]]]
    if (is.null(t)) { defauts <- c(defauts, sprintf("ligne %d : table %s absente", i, qx$table[i])); next }
    a <- if (is.na(qx$age_lu[i])) qx$age[i] else qx$age_lu[i]
    m <- t$age == a
    if ("sexe" %in% names(t)) m <- m & t$sexe == qx$sexe_table[i]
    if ("generation" %in% names(t)) m <- m & t$generation %in% qx$generation[i]
    m <- which(m)
    if (length(m) != 1L) {
      defauts <- c(defauts, sprintf("ligne %d (%s, %s, âge lu %d) : %d ligne(s) de table", i, qx$table[i], qx$sexe_table[i], a, length(m)))
    } else if (!identical(qx$qx_comparaison[i], t$qx[m])) {
      defauts <- c(defauts, sprintf("ligne %d (%s, %s, lecture %s, âge %d, âge lu %d) : %s au lieu de %s", i, qx$table[i],
                                    qx$sexe_table[i], qx$lecture[i], qx$age[i], a, sprintf("%.17g", qx$qx_comparaison[i]),
                                    sprintf("%.17g", t$qx[m])))
    }
  }
  meme <- function(u, v) (is.na(u) & is.na(v)) | (!is.na(u) & !is.na(v) & u == v)
  kc <- which(qx$porteur %in% P[["conjonction"]])
  n_conj <- 0L
  for (i in kc) {
    if (is.na(qx$qx_comparaison[i])) {
      if (!is.na(qx$table_extremum[i]))
        defauts <- c(defauts, sprintf("ligne %d (conjonction %s, âge %d) : q NA et table_extremum %s", i, qx$comparaison[i],
                                      qx$age[i], qx$table_extremum[i]))
      next
    }
    n_conj <- n_conj + 1L
    s_ <- which(qx$porteur %in% P[["table_comparaison"]] & qx$lecture %in% "imprimee" & qx$comparaison %in% qx$comparaison[i] &
                meme(qx$generation, qx$generation[i]) & qx$age %in% qx$age[i] & qx$table %in% qx$table_extremum[i] &
                qx$sexe_table %in% qx$sexe_table_extremum[i] & qx$decalages %in% qx$decalages_extremum[i])
    if (length(s_) != 1L) {
      defauts <- c(defauts, sprintf("ligne %d (conjonction %s, âge %d, extremum %s) : %d ligne(s) source", i, qx$comparaison[i],
                                    qx$age[i], qx$table_extremum[i], length(s_)))
    } else if (!identical(qx$qx_comparaison[i], qx$qx_comparaison[s_])) {
      defauts <- c(defauts, sprintf("ligne %d (conjonction %s, âge %d, extremum %s) : %s au lieu de %s (ligne source %d)", i,
                                    qx$comparaison[i], qx$age[i], qx$table_extremum[i], sprintf("%.17g", qx$qx_comparaison[i]),
                                    sprintf("%.17g", qx$qx_comparaison[s_]), s_))
    }
  }
  r <- if (length(defauts)) sprintf("%d ligne(s) en défaut ; %s", length(defauts), defauts[1L]) else TRUE
  attr(r, "lignes") <- length(k)
  attr(r, "lignes_conjonction") <- n_conj
  r
}

# --- entrée et plans de référence (ADR 0009, points 4.1 et 4.3) --------------

PERIODE_REFERENCE <- list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31"))
GRAINE_REFERENCE <- 20261016L
# Jeu propre multi-contrats de R30 et de R31 (#190, M1163, M1164) : une graine,
# deux entrées (le même jeu en stocks et en lignes ; réemploi A1 consigné à
# tests/controles/graines_admises.csv), distincte de GRAINE_REFERENCE.
GRAINE_REFERENCE_MULTI <- 22500001L
GRAINE_MONTE_CARLO_R8 <- 20261107L  # Monte-Carlo de la validation de R8 et de R9 (distincte de celle du jeu)
# Monte-Carlo de la validation de R10 (réplications multinomiales conditionnelles
# aux décès de chaque segment, relation positionnee) et du test d'homogénéité de
# R11 (réplications conditionnelles aux décès de chaque cellule) : une graine
# propre à chaque plan, distinctes entre elles, de celle du jeu
# (GRAINE_REFERENCE), de GRAINE_MONTE_CARLO_R8, de celle des défauts de R9
# (GRAINE_DEFAUTS_R9) et de toute graine d'un test ou d'une mesure du dépôt
# (recherche de 2026xxxx dans le dépôt entier au 07/11/2026 : 20261113 et
# 20261114 n'y figurent pas).
# R12 (#168, M307) : test d'homogénéité sous H0 exactement vraie (transition
# en_cours -> rachat, facteurs de rachat H = F = 1 dans simuler_reference()),
# où les p de Monte-Carlo ne sont pas au plancher et épinglent le flux des
# réplications ; graine propre, absente du dépôt au 07/11/2026 (20261115).
# R28 (#588) et R29 (#589) (étape (R) de B65 ; plan d'actuary-approfondi) :
# réemploi inerte de GRAINE_MONTE_CARLO_R10 (plan de R10, méthodes brass et
# glm_reference) : aucun tirage sous ces méthodes (monte_carlo$tirages_effectues
# = 0, contrôlé par tests/test_reproductibilite.R) ; un seul littéral.
GRAINE_MONTE_CARLO_R10 <- 20261113L
GRAINE_MONTE_CARLO_R11 <- 20261114L
GRAINE_MONTE_CARLO_R12 <- 20261115L
# R15 à R17 (B19, claude/lissage-whittaker ; M415) : Monte-Carlo de la
# validation de la table lissée (relation lissee), une graine propre à chaque
# plan, dans la plage de la porteuse [22011200 ; 22031199], k = 0
# (tests/controles/graines_admises.csv) ; R18 (#430), R19 (#431), R20 (#433) et
# R21 (#450) réemploient celle de R15 (réemploi A1 consigné au CSV ; M655, P3 ;
# M659, P-E ; R20 : admission a posteriori d'actuary du 03/12/2026, #447 : même
# jeu, même plan hors l'étape fermeture, comparaisons T42, T70 et T79 ; R21 :
# plan de R19, même jeu, même table construite lue par la validation, ADR 0022,
# point 10.2), de même que R25 et R26 (#530, #485 ; M941), R35 (#644 ; plan de
# R18 avec l'étape incertitude) et R36 (#531 ; plan et graine de R35 ; ADR 0009,
# annotation du 28/12/2026, (a)) ; R16 et R17
# sont lues aussi par tests/mesures/tolerance_optimisation.R, qui a mesuré la
# classe `optimisation` sur ces mêmes plans (#225 ; réemploi A1 consigné au
# CSV).
GRAINE_MONTE_CARLO_R15 <- 22011201L
GRAINE_MONTE_CARLO_R16 <- 22011202L
GRAINE_MONTE_CARLO_R17 <- 22011203L
ROLES_REFERENCE <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe",
                     date_naissance = "date_naissance", date_entree = "date_entree",
                     date_sortie = "date_sortie", cause_sortie = "cause_sortie")

# Entrée de R9 (#166 ; annotation du 07/11/2026, (d)) : le jeu de
# jeu_reference() (même loi, même portefeuille, même graine du jeu), altéré
# après son tirage complet par simuler_portefeuille(defauts =), sous une graine
# propre aux défauts, distincte de celle du jeu (GRAINE_REFERENCE) et de celle
# du Monte-Carlo (GRAINE_MONTE_CARLO_R8). Un motif par classe de mesurabilité
# de l'étape importance_exclusions : id_contrat_manquant (mesurable aux niveaux
# A et B), sexe_manquant (mesurable au niveau A, non calculable au niveau B
# sous la segmentation `sexe`), entree_manquante (non mesurable). Nombre fixe
# de lignes par motif, toutes causes de sortie admises. La graine des défauts
# diffère de 20261025, déjà employée par les tests unitaires
# (test_importance_exclusions.R, test_simulation.R) et tests/mesures/ (décision
# du mainteneur du 07/11/2026).
GRAINE_DEFAUTS_R9 <- 20261108L
MOTIFS_DEFAUTS_R9 <- c("id_contrat_manquant", "sexe_manquant", "entree_manquante")
NOMBRE_PAR_MOTIF_R9 <- 500L

# Jeu de l'entrée de référence : `defauts` NULL pour jeu_reference() (aucun
# défaut), sinon la liste (graine, declarations) de simuler_portefeuille() ;
# `forme` NULL pour les lignes individuelles, sinon la forme de
# simuler_portefeuille() (agregats_reference(), R13 ; #169 ;
# stocks_reference(), R14 ; #180). `multi` TRUE (R30, R31 ; #190) : même loi,
# même période, mêmes bornes d'âge et même origine, mode uniforme_multi,
# 50 000 têtes, 1, 2 ou 3 contrats de probabilités 0,6, 0,3 et 0,1, sous
# GRAINE_REFERENCE_MULTI. `periode`, `graine` : ceux du jeu, autres pour les
# observations d'un suivi (jeu_suivi_reference() ; #661). `deces` : loi vraie des
# décès, NULL pour celle qui précède (autre : jeu_suivi_generation_reference(), #663).
simuler_reference <- function(defauts = NULL, forme = NULL, multi = FALSE, periode = PERIODE_REFERENCE,
                              graine = if (multi) GRAINE_REFERENCE_MULTI else GRAINE_REFERENCE, deces = NULL) {
  gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  loi <- list(deces = if (is.null(deces)) list(table = gm, facteurs = c(H = 1, F = 0.6)) else deces,
              rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme", n = 1e5, proportion_hommes = 0.5, age_min = 20, age_max = 75,
             origine = as.Date("2005-01-01"))
  if (multi) {
    pf$mode <- "uniforme_multi"
    pf$n <- 5e4
    pf$loi_contrats <- c(0.6, 0.3, 0.1)
  }
  tablexp::simuler_portefeuille(loi, pf, periode, graine, defauts = defauts, forme = forme)
}

jeu_reference <- function() list(donnees = simuler_reference(), roles = ROLES_REFERENCE)

# Observations communes de R37 et de R38 (ADR 0029, seconde annotation, (ae) ;
# #661) : loi, portefeuille et rôles de simuler_reference(), sous une période de
# suivi postérieure à PERIODE_REFERENCE et une graine propre (plage 22710800 à
# 22710999, libre de B78). Les deux autres graines sont celles des tests de R37 et
# de R38.
PERIODE_SUIVI_REFERENCE <- list(debut = as.Date("2025-01-01"), fin = as.Date("2027-12-31"))
GRAINE_SUIVI_REFERENCE <- 22710800L
GRAINE_TESTS_R37 <- 22710801L
GRAINE_TESTS_R38 <- 22710802L
jeu_suivi_reference <- function()
  list(donnees = simuler_reference(periode = PERIODE_SUIVI_REFERENCE, graine = GRAINE_SUIVI_REFERENCE), roles = ROLES_REFERENCE)

# Observations de R39 (#663 ; spécification d'actuary-approfondi du 02/01/2027, § 5) :
# portefeuille, rachat, rôles et période de jeu_suivi_reference(), sous une graine propre.
# Loi vraie des décès : coupe de l'année 2026 de TGH05 et de TGF05, lue dans les tables
# embarquées (q à l'âge x pris à la génération min(2026 - x, 2005)) ; la dernière valeur
# est répétée jusqu'à 120 ans, et les facteurs valent 1. Le simulateur n'admet pas de
# table de génération. Seconde graine : tests de R39.
GRAINE_SUIVI_GENERATION_REFERENCE <- 22960000L
GRAINE_TESTS_R39 <- 22960001L
ANNEE_COUPE_R39 <- 2026L
tables_reference_r39 <- function()
  list(tgh = tablexp::table_embarquee("TGH05"), tgf = tablexp::table_embarquee("TGF05"))
loi_deces_r39 <- function() {
  coupe <- function(t) {
    k <- which(t$generation == pmin(ANNEE_COUPE_R39 - t$age, 2005L))
    k <- k[order(t$age[k])]
    if (!identical(t$age[k], seq_along(k) - 1L)) stop("coupe de R39 : âges non consécutifs depuis 0", call. = FALSE)
    data.frame(age = 0:120, sexe = t$sexe[1L], qx = t$qx[k][pmin(0:120 + 1L, length(k))], stringsAsFactors = FALSE)
  }
  t <- tables_reference_r39()
  list(table = tablexp::table_reference(rbind(coupe(t$tgh), coupe(t$tgf)), nom = "coupe 2026 de TGH05 et de TGF05",
                                        statut = "importee", source = "calculée par loi_deces_r39(), tests/reference/outils_reference.R"),
       facteurs = c(H = 1, F = 1))
}
jeu_suivi_generation_reference <- function()
  list(donnees = simuler_reference(periode = PERIODE_SUIVI_REFERENCE, graine = GRAINE_SUIVI_GENERATION_REFERENCE,
                                   deces = loi_deces_r39()), roles = ROLES_REFERENCE)

jeu_reference_defauts <- function() {
  declarations <- lapply(MOTIFS_DEFAUTS_R9, function(m)
    list(type = m, cible = c("deces", "rachat", "en_cours"), nombre = NOMBRE_PAR_MOTIF_R9))
  list(donnees = simuler_reference(list(graine = GRAINE_DEFAUTS_R9, declarations = declarations)),
       roles = ROLES_REFERENCE)
}

# Entrée de R13 (#169 ; spécification (0') de #169, § 12 ; avis (0''), G12) :
# forme « agrégats » de simuler_reference(), donc même loi, même portefeuille et
# GRAINE_REFERENCE (réemploi admis A1 de #176 ; aucun tirage supplémentaire) ;
# transition décès, convention dernier_anniversaire, sans année. Colonnes et
# rôles : sexe, age, exposition_centrale, exposition_initiale, evenements.
FORME_AGREGATS_R13 <- list(nom = "agregats", transition = list(depart = "vivant", arrivee = "deces"),
                           convention = "dernier_anniversaire", par_annee = FALSE)
ROLES_AGREGATS_R13 <- c(sexe = "sexe", age = "age", exposition_centrale = "exposition_centrale",
                        exposition_initiale = "exposition_initiale", evenements = "evenements")
agregats_reference <- function()
  list(donnees = simuler_reference(forme = FORME_AGREGATS_R13), roles = ROLES_AGREGATS_R13)

# Entrée de R14 (#180 ; spécification de #180, § 13, QS6 ; avis (0''), G12) :
# forme « stocks successifs » de simuler_reference(), donc même loi, même
# portefeuille et GRAINE_REFERENCE (réemploi admis A1 de #176 ; aucun tirage
# supplémentaire), sur la grille annuelle du 31/12/2014 au 31/12/2024 (t_1 =
# veille du début de PERIODE_REFERENCE, t_M = sa fin, délai nul). Rôles :
# id_tete, type_ligne, date_inventaire, sexe, date_naissance, date_sortie,
# cause_sortie (id_contrat, égal à id_tete, non déclaré : un contrat par tête ;
# R30 déclare les deux identifiants).
INVENTAIRES_R14 <- seq(as.Date("2014-12-31"), as.Date("2024-12-31"), by = "year")
FORME_STOCKS_R14 <- list(nom = "stocks_successifs", inventaires = INVENTAIRES_R14)
ROLES_STOCKS_R14 <- c(id_tete = "id_tete", type_ligne = "type_ligne", date_inventaire = "date_inventaire",
                      sexe = "sexe", date_naissance = "date_naissance", date_sortie = "date_sortie",
                      cause_sortie = "cause_sortie")
stocks_reference <- function()
  list(donnees = simuler_reference(forme = FORME_STOCKS_R14), roles = ROLES_STOCKS_R14)

# Entrées de R30 et de R31 (#190 ; spécification d'actuary-approfondi, § 7 ;
# M1163, M1164) : le même jeu propre multi-contrats (simuler_reference(multi =
# TRUE), même graine). R30 : sa forme « stocks successifs » sur la grille de
# R14, rôles de R14 et id_contrat. R31 : ses lignes individuelles, rôles de
# l'entrée `reference`.
ROLES_STOCKS_R30 <- c(id_contrat = "id_contrat", ROLES_STOCKS_R14)
stocks_multi_reference <- function()
  list(donnees = simuler_reference(forme = FORME_STOCKS_R14, multi = TRUE), roles = ROLES_STOCKS_R30)
multi_reference <- function() list(donnees = simuler_reference(multi = TRUE), roles = ROLES_REFERENCE)

# Entrée de R32 (#627 ; ADR 0027, point 11.2 ; loi des montants visée par
# actuary-approfondi le 24/12/2026) : le jeu de jeu_reference() et une colonne de
# montants entiers (rôle montant), tirée sous une graine propre sans lire les
# durées ni les causes de sortie. Montants entiers : l'empreinte des paliers
# (RESUMES_PAR_EMPREINTE) ne dépend pas de la plateforme.
GRAINE_MONTANTS_R32 <- 22510001L
montants_reference <- function() {
  j <- jeu_reference()
  j$donnees$montant <- tablexp:::sous_graine(GRAINE_MONTANTS_R32,
    sample(c(1000L, 5000L, 10000L, 50000L, 200000L), nrow(j$donnees), replace = TRUE, prob = c(0.4, 0.3, 0.2, 0.08, 0.02)))
  list(donnees = j$donnees, roles = c(j$roles, montant = "montant"))
}

# Graine de R33 (#632, #633) : déclarée dans le plan (étape validation), sans
# effet : aucun tirage sous une validation pondérée (ADR 0027, point 13.3).
GRAINE_MONTE_CARLO_R33 <- 22520001L
# Graine de R34 (#644) : tirage des têtes de l'étape incertitude, seule étape
# aléatoire du plan ; plage 22540000 à 22549999 de B75. R35 (plan de R18) garde
# la graine de R18 : une graine par plan, un flux par étape aléatoire.
GRAINE_INCERTITUDE_R34 <- 22540015L

# Entrée d'un plan (champ `entree` de plans_reference() : le nom de l'entrée) :
# `reference` (jeu_reference(), R1 à R8, R10 à R12, R15, R16, R18 à R21,
# R23 à R29, R35, R36),
# `reference_defauts` (jeu_reference_defauts(), R9, R22), `agregats_reference`
# (agregats_reference(), R13, R17), `stocks_reference` (stocks_reference(),
# R14), `stocks_multi_reference` (stocks_multi_reference(), R30, R34),
# `multi_reference` (multi_reference(), R31) ou `montants_reference`
# (montants_reference(), R32, R33) ; `suivi_reference` (jeu_suivi_reference()) pour
# les plans de suivi R37 et R38, `suivi_generation_reference`
# (jeu_suivi_generation_reference()) pour R39. Un nom plutôt qu'une fonction, pour que l'outillage tire chaque entrée distincte une seule fois
# (entrees_des_plans()).
tirer_entree <- function(nom)
  switch(nom, reference = jeu_reference(), reference_defauts = jeu_reference_defauts(),
         agregats_reference = agregats_reference(), stocks_reference = stocks_reference(),
         stocks_multi_reference = stocks_multi_reference(), multi_reference = multi_reference(),
         montants_reference = montants_reference(), suivi_reference = jeu_suivi_reference(),
         suivi_generation_reference = jeu_suivi_generation_reference(),
         stop("entrée de référence inconnue : ", nom, call. = FALSE))

# Entrées des plans `plans` : liste nommée (nom de l'entrée -> list(donnees,
# roles)), chaque entrée tirée une fois ; l'entrée d'un plan p est
# `entrees[[p$entree]]`.
entrees_des_plans <- function(plans) {
  noms <- unique(vapply(plans, function(p) {
    if (!is.character(p$entree) || length(p$entree) != 1L || is.na(p$entree))
      stop("plan ", if (is.null(p$identifiant)) "(sans identifiant)" else p$identifiant, " : champ entree absent ou non chaîne", call. = FALSE)
    p$entree
  }, ""))
  stats::setNames(lapply(noms, tirer_entree), noms)
}

# Table de référence de R8 (#166) : statut `importee`, en valeurs littérales
# (aucun calcul de la libm à l'exécution : la référence ne dépend ni d'une
# table synthétique, ADR 0015, point 2.3, ni de #163). Âges 20 à 90, sexes H
# et F. Les valeurs ont été produites une seule fois, hors de l'outillage, par
#   H : q_x = 1 - exp(-A - B c^x (c - 1) / ln c), A = 2e-4, B = 2,5e-5, c = 1,1
#       (loi de Gompertz-Makeham de jeu_reference()) ;
#   F : 0,6 fois q_H non arrondi ;
# chaque valeur est ensuite arrondie à 5 chiffres significatifs, puis recopiée
# ici : elles ne se recalculent pas. La table est indépendante des observations
# (aucun ajustement sur le jeu tiré).
AGES_TABLE_R8 <- 20:90
QX_TABLE_R8 <- list(
  H = c(
    0.00037639, 0.00039403, 0.00041344, 0.00043478, 0.00045825, 0.00048408,
    0.00051248, 0.00054373, 0.0005781, 0.0006159, 0.00065748, 0.00070322,
    0.00075353, 0.00080887, 0.00086974, 0.00093669, 0.0010103, 0.0010913,
    0.0011804, 0.0012784, 0.0013862, 0.0015047, 0.0016351, 0.0017785,
    0.0019362, 0.0021097, 0.0023005, 0.0025103, 0.002741, 0.0029948,
    0.0032738, 0.0035807, 0.0039181, 0.0042892, 0.0046972, 0.0051458,
    0.005639, 0.0061813, 0.0067774, 0.0074328, 0.0081532, 0.008945,
    0.0098153, 0.010772, 0.011823, 0.012978, 0.014246, 0.01564,
    0.017171, 0.018852, 0.020698, 0.022725, 0.024949, 0.02739,
    0.030068, 0.033005, 0.036226, 0.039756, 0.043625, 0.047862,
    0.052501, 0.057579, 0.063132, 0.069203, 0.075836, 0.083078,
    0.090978, 0.099589, 0.10897, 0.11917, 0.13026),
  F = c(
    0.00022584, 0.00023642, 0.00024806, 0.00026087, 0.00027495, 0.00029045,
    0.00030749, 0.00032624, 0.00034686, 0.00036954, 0.00039449, 0.00042193,
    0.00045212, 0.00048532, 0.00052184, 0.00056202, 0.0006062, 0.0006548,
    0.00070825, 0.00076705, 0.00083172, 0.00090284, 0.00098107, 0.0010671,
    0.0011617, 0.0012658, 0.0013803, 0.0015062, 0.0016446, 0.0017969,
    0.0019643, 0.0021484, 0.0023509, 0.0025735, 0.0028183, 0.0030875,
    0.0033834, 0.0037088, 0.0040665, 0.0044597, 0.0048919, 0.005367,
    0.0058892, 0.006463, 0.0070936, 0.0077865, 0.0085478, 0.009384,
    0.010303, 0.011311, 0.012419, 0.013635, 0.014969, 0.016434,
    0.018041, 0.019803, 0.021735, 0.023854, 0.026175, 0.028717,
    0.031501, 0.034547, 0.037879, 0.041522, 0.045502, 0.049847,
    0.054587, 0.059754, 0.065381, 0.071503, 0.078156))

tables_reference_r8 <- function() {
  list(tv = tablexp::table_reference(
    data.frame(age = rep(AGES_TABLE_R8, 2L), sexe = rep(c("H", "F"), each = length(AGES_TABLE_R8)),
               qx = c(QX_TABLE_R8$H, QX_TABLE_R8$F), stringsAsFactors = FALSE),
    nom = "table de référence de R8 (loi vraie arrondie, valeurs littérales)", statut = "importee",
    source = "valeurs littérales de tests/reference/outils_reference.R (QX_TABLE_R8), arrondies à 5 chiffres significatifs"))
}

# `exclusions`, `positionnement`, `homogeneite`, `validation`, `importance` et
# `graine` : étapes et graine facultatives (R8 ; R10 à R12 : #167, #168) ;
# absents, le plan est celui de R1 à R7 (champs et ordre inchangés). Les
# étapes sont écrites dans l'ordre d'ETAPES (R/construire_table.R).
# `lissage` et `coherence` (R15 à R17 : #223, #225, #144) : NULL (étapes
# absentes, plans R1 à R14 inchangés) ou les paramètres des étapes lissage et
# coherence_regularite.
# `fermeture` (R18, #430) : NULL (étape absente, plans R1 à R17 inchangés) ou
# les paramètres de l'étape fermeture, écrite entre l'étape productrice et
# coherence_regularite (ordre d'ETAPES).
# `table_unique` (R21 et R22, #450, #491, #484) : NULL (étape absente, plans
# R1 à R20 inchangés) ou les paramètres de l'étape table_unique, écrite après
# fermeture et avant homogeneite (ordre d'ETAPES).
# `marge` (R25 à R27, #530 ; R36, #531) : NULL (étape absente, plans R1 à R24
# inchangés) ou les paramètres de l'étape marge, écrite après table_unique et avant
# homogeneite (ordre d'ETAPES).
# `incertitude` (R34 et R35, #644 ; R36, #531) : NULL (étape absente, plans R1 à R33
# inchangés) ou les paramètres de l'étape incertitude, écrite entre table_unique
# et marge (ordre d'ETAPES).
# `inventaires` et `entree_entre_inventaires` (R14, #180) : NULL (champ et
# paramètre absents, plans R1 à R13 inchangés) ou la grille et l'hypothèse
# d'entrée de la recette des stocks successifs.
# `validite_usage` (#523 ; M886) : NULL (défaut, plans R1 à R22 inchangés) :
# bloc requis, vide explicite (aucun champ d'E3.8 déclaré), à sa place
# canonique, avant etapes ; sinon le bloc fourni (R23 et R24, #524), à la
# même place.
# `comparaison` (R23 et R24, #524) : NULL (étape absente, plans R1 à R22
# inchangés) ou les paramètres de l'étape comparaison, écrite en dernier,
# après importance_exclusions (ordre d'ETAPES).
plan_reference <- function(transition = c("vivant", "deces"), segmentation = "sexe", delai = 0,
                           convention = "plus_fine", par_annee = FALSE,
                           estimateurs = c("poisson", "binomial"), niveau = 0.95,
                           exclusions = character(0), positionnement = NULL, homogeneite = NULL,
                           validation = NULL, importance = NULL, graine = NULL,
                           inventaires = NULL, entree_entre_inventaires = NULL,
                           lissage = NULL, coherence = NULL, fermeture = NULL, table_unique = NULL,
                           marge = NULL, comparaison = NULL, validite_usage = NULL, incertitude = NULL) {
  exposition <- list(convention = convention, par_annee = par_annee)
  if (!is.null(entree_entre_inventaires)) exposition$entree_entre_inventaires <- entree_entre_inventaires
  etapes <- list(donnees = list(exclusions = exclusions), exposition = exposition,
                 brut = list(estimateurs = estimateurs, niveau = niveau))
  if (!is.null(lissage)) etapes$lissage <- lissage
  if (!is.null(positionnement)) etapes$positionnement <- positionnement
  if (!is.null(fermeture)) etapes$fermeture <- fermeture
  if (!is.null(table_unique)) etapes$table_unique <- table_unique
  if (!is.null(incertitude)) etapes$incertitude <- incertitude
  if (!is.null(marge)) etapes$marge <- marge
  if (!is.null(homogeneite)) etapes$homogeneite <- homogeneite
  if (!is.null(coherence)) etapes$coherence_regularite <- coherence
  if (!is.null(validation)) etapes$validation <- validation
  if (!is.null(importance)) etapes$importance_exclusions <- importance
  if (!is.null(comparaison)) etapes$comparaison <- comparaison
  plan <- list(transition = list(depart = transition[1L], arrivee = transition[2L]),
               periode = PERIODE_REFERENCE, delai_declaration = delai)
  if (!is.null(inventaires)) plan$inventaires <- inventaires
  plan$segmentation <- segmentation
  if (!is.null(graine)) plan$graine <- graine
  plan$validite_usage <- if (is.null(validite_usage))
    list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
         usage_declare = character(0))
  else validite_usage
  plan$etapes <- etapes
  plan
}

# Tables de R23 et R24 (#524) : la table importée de R8 (clé tv, comparaison
# en cas de décès) et quatre tables embarquées, lues par table_embarquee()
# (constantes du package, ADR 0015) : TGH05 et TGF05 (rentes viagères, en
# conjonction pour les hommes), Table unique 2024 (rente viagère des femmes) et
# TH 00-02 (autre contrat en cas de vie, avec et sans ses décalages d'âge).
tables_reference_r23 <- function()
  c(tables_reference_r8(), list(tgh05 = tablexp::table_embarquee("TGH05"),
                                tgf05 = tablexp::table_embarquee("TGF05"),
                                tu2024 = tablexp::table_embarquee("Table unique 2024"),
                                th0002 = tablexp::table_embarquee("TH 00-02")))

# Table de R28 et R29 (#588, #589 ; étape (R) de B65) : TD 88-90 embarquée,
# seule, sous la clé td (positionnement et validation de la table
# positionnée), lue par table_embarquee() (constante du package, ADR 0015).
tables_reference_td <- function() list(td = tablexp::table_embarquee("TD 88-90"))

# Tables lues par un plan : NULL, ou une fonction sans argument qui rend la
# liste nommée des objets `table_reference` (argument `tables_reference` de
# construire_table() et de rejouer_fiche(), ADR 0015). Fonction et non liste :
# plans_reference() est appelée avant le chargement de tablexp (par exemple par
# produire_references.R, qui lit les plans avant d'installer le package), et
# tablexp::table_reference() n'est alors pas disponible.
tables_du_plan <- function(p) if (is.null(p$tables_reference)) NULL else p$tables_reference()
# Tables à passer à rejouer_fiche() : celles du plan moins les tables de statut
# embarquee, relues par leur nom dans le package installé et dont la réception
# est refusée au rejeu (table_reference_inattendue, ADR 0015 ; R23, R24 et
# R27, #524 ; R28 et R29, #588, #589) ; NULL si aucune ne reste.
tables_du_rejeu <- function(p) {
  t <- tables_du_plan(p)
  t <- t[!vapply(t, function(e) identical(attr(e, "statut"), "embarquee"), NA)]
  if (length(t)) t else NULL
}

# Un identifiant n'est jamais réemployé (point 4.3). `entree` : nom de
# l'entrée du plan (tirer_entree()), `reference` pour R1 à R8, R10 à R12, R15,
# R16, R18 à R21, R23 à R29, R35, R36. R9 et R22 : `reference_defauts` ; R13 (#169) et R17 (#225) :
# `agregats_reference` ; R14 (#180) : `stocks_reference` ; R30 (#190) et R34 (#644) :
# `stocks_multi_reference` ; R31 (#190) : `multi_reference` ; R32 (#627) et
# R33 (#632, #633) : `montants_reference`.
plans_reference <- function() {
  p <- function(id, description, plan, tables_reference = NULL, entree = "reference")
    list(identifiant = id, description = description, plan = plan, tables_reference = tables_reference,
         entree = entree)
  # Étapes validation et importance_exclusions de R8 et de R9 : un seul texte.
  validation <- list(table_reference = "tv", relation_table = "independante",
                     plage_ages = c(20, 90), tranches_age = c(20, 50, 70),
                     niveau = 0.95, replications = 999)
  importance <- list(niveau = 0.95)
  # R10 (#167) : positionnement par SMR sur la table de R8, puis validation de
  # la table positionnée (relation positionnee : même clé de table et même
  # plage d'âges que le positionnement, tranches libres).
  positionnement <- list(methode = "smr", table_reference = "tv", plage_ages = c(20, 90), niveau = 0.95)
  validation_positionnee <- validation
  validation_positionnee$relation_table <- "positionnee"
  # R28 (#588) et R29 (#589) : plan de R10, méthodes 2 et 3, sur TD 88-90
  # embarquée (clé td), au positionnement et à la validation (relation
  # positionnee) ; graine de R10, aucun tirage sous ces méthodes (plan
  # d'actuary-approfondi, étape (R) de B65).
  positionnement_r28 <- modifyList(positionnement, list(methode = "brass", table_reference = "td"))
  positionnement_r29 <- modifyList(positionnement_r28, list(methode = "glm_reference"))
  validation_positionnee_td <- modifyList(validation_positionnee, list(table_reference = "td"))
  # R11 (#168) et R12 (#168, M307) : test d'homogénéité entre segments (sexe), sous H0 fausse (R1) et vraie (R5).
  homogeneite <- list(plage_ages = c(20, 90), tranches_age = c(20, 50, 70), replications = 999)
  # R15 à R17 (B19) : étapes lissage et coherence_regularite ; validation de
  # la table lissée (relation lissee, sans table_reference), tranches et
  # réplications de R8.
  validation_lissee <- list(relation_table = "lissee", plage_ages = c(20, 90), tranches_age = c(20, 50, 70),
                            niveau = 0.95, replications = 999)
  lissage_r15 <- list(methode = "wh_quadratique", plage_ages = c(20, 90), ordre_difference = 3,
                      critere_lissage = "declare", ponderation = "exposition", parametre_lissage = 1e4)
  coherence_r15 <- list(tables_reference = "tv", plage_ages = c(20, 90), ordres = c(3, 2, 1),
                        ordre_variable = "sexe", ordre_superieur = "H", ordre_inferieur = "F")
  lissage_r16 <- list(methode = "wh_poisson", plage_ages = c(20, 90), ordre_difference = 3, critere_lissage = "laml",
                      niveau = 0.95, intervalle_lissage = c(1, 1e12))
  fermeture_r18 <- list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = c("H", "F"),
                        cle_segment = character(0), age_raccordement = c(86, 88), age_fin_table = c(125, 130),
                        provenance_age_fin_table = c("valeur illustrative de la référence R18, jeu simulé, non calibrée",
                                                     "valeur de place (note II1291-11 v1.4, § 2.5), jeu simulé"),
                        age_min_ajustement = c(80, 82), age_max_ajustement = c(90, 90),
                        # Sensibilité (#432 ; spécification d'actuary-approfondi, commentaire
                        # 7344943365, § 5 ; ADR 0020, troisième annotation du 02/12/2026, (h)) :
                        # grille omega' 110 et 120, variante Kannisto K1 aux mêmes x*, x_max,
                        # x_r et omega (conseillée par I2) ; valeurs illustratives, non
                        # calibrées.
                        ages_sensibilite = c(60, 65, 85, 95, 100), taux_techniques = c(0, 0.025),
                        convention_paiement = "a_echoir", variantes_age_fin_table = c(110, 120),
                        variante_methode = "kannisto_k1", variante_age_raccordement = c(86, 88),
                        variante_age_fin_table = c(125, 130), variante_age_min_ajustement = c(80, 82),
                        variante_age_max_ajustement = c(90, 90))
  # R19 (#431) : Kannisto K2 ; désignateurs dans l'ordre F, H de la table
  # construite (R18 couvre l'ordre inverse) ; F raccordé à max + 1 (aucun âge
  # remplacé).
  fermeture_r19 <- list(methode = "kannisto_k2", niveau = 0.95, cle_sexe = c("F", "H"),
                        cle_segment = character(0), age_raccordement = c(91, 86), age_fin_table = c(130, 120),
                        provenance_age_fin_table = c("valeur de place (note II1291-11 v1.4, § 2.5), jeu simulé",
                                                     "valeur illustrative de la référence R19, jeu simulé, non calibrée"),
                        age_min_ajustement = c(70, 75), age_max_ajustement = c(90, 90),
                        # Sensibilité (#432 ; spécification, § 5) : grille omega' 105 et 110
                        # (illustration de l'issue), sans variante de méthode, convention
                        # échue ; variante non tronquée automatique sous Kannisto.
                        ages_sensibilite = c(60, 65, 85, 95, 100), taux_techniques = c(0, 0.025),
                        convention_paiement = "echu", variantes_age_fin_table = c(105, 110),
                        variante_methode = "aucune")
  # R20 (#433) : procédure de type Coale-Kisker, généralisée (x_p tenu pour
  # x_r, M669) ; désignateurs dans l'ordre H, F (comme R18) ; F à fenêtre
  # décentrée (centre 87, à 4 ans du pivot 91) ; variante de méthode Kannisto
  # K2 (conseillée par I2, absente de R18 et R19) ; valeurs illustratives, non
  # calibrées (spécification d'actuary-approfondi, commentaire 7348410036 de
  # #433, § 8, CK8, et § 9).
  provenance_r20 <- "valeur illustrative de la référence R20, jeu simulé, non calibrée"
  fermeture_r20 <- list(methode = "coale_kisker", niveau = 0.95, cle_sexe = c("H", "F"),
                        cle_segment = character(0), age_raccordement = c(86, 91), age_fin_table = c(120, 130),
                        provenance_age_fin_table = c(provenance_r20, provenance_r20),
                        age_terminal = c(110, 110), force_terminale = c(0.9, 0.7),
                        provenance_force_terminale = c(provenance_r20, provenance_r20),
                        decalage_debut_fenetre_pente = c(-4, -8), decalage_fin_fenetre_pente = c(3, -1),
                        ages_sensibilite = c(60, 65, 85, 95, 100), taux_techniques = c(0, 0.025),
                        convention_paiement = "a_echoir", variantes_age_fin_table = c(115, 125),
                        variante_methode = "kannisto_k2", variante_age_raccordement = c(86, 91),
                        variante_age_fin_table = c(120, 130), variante_age_min_ajustement = c(75, 75),
                        variante_age_max_ajustement = c(90, 90))
  lissage_r17 <- list(methode = "wh_poisson", plage_ages = c(20, 90), ordre_difference = 3,
                      critere_lissage = "declare", niveau = 0.95, parametre_lissage = 1e7)
  # R21 (#450 ; ADR 0022, point 10.2, M809) : table unique sous la combinaison
  # en l_x, poids des hommes 0,6, x0 = 20 (premier âge de la plage 20-90, estimé
  # dans les deux tables par sexe, x_r = 91 pour F et 86 pour H sous R19), L0 =
  # 100 000, sans arrondi ; valeurs illustratives, non calibrées.
  table_unique_r21 <- list(voie = "combinaison_lx", cle_segment = character(0), poids_hommes = 0.6,
                           provenance_poids_hommes = "valeur illustrative de la référence R21, jeu simulé, non calibrée",
                           age_depart = 20, effectif_depart = 1e5, arrondi = "aucun",
                           # Effet de structure (#485 ; ADR 0024, points 7.2 et 12.2 ; M923,
                           # E (a)) : gouvernant requis, « aucune » déclarée (valeur explicite).
                           effet_structure = "aucune")
  # R22 (#491, #484 ; ADR 0022, points 6.4 (N1 (a), M810) et 10.3, M805) :
  # population regroupée ; niveau 0,95, celui de brut, de la fermeture et de
  # la validation des autres plans (niveau_admis() n'en fixe que le domaine).
  # Effet de structure (#485) : gouvernant requis sous toute voie, seule
  # valeur admise sous la population regroupée (ADR 0024, annotation du
  # 12/12/2026, M928).
  table_unique_r22 <- list(voie = "population_regroupee", niveau = 0.95, effet_structure = "aucune")
  # R23 et R24 (#524 ; ADR 0023 ; plan d'actuary-approfondi de l'étape (R) de
  # B58, § 1 ; M898) : sept comparaisons, huit lignes (deux lignes de même nom
  # en conjonction : H face à TGH05 et TGF05) ; rentes viagères au tarif (H en
  # conjonction, F face à la table unique 2024) et aux provisions (H face à
  # TGH05, F face à TGF05) ; autre contrat en cas de vie face à TH 00-02 avec
  # ses décalages d'âge (F) et sans (H) ; décès face à la table importée de R8
  # (H) ; valeurs illustratives, non calibrées.
  comparaison_r23 <- list(
    comparaison = c("H_rente_tarif", "H_rente_tarif", "F_rente_tarif_tu", "H_rente_provisions", "F_rente_provisions",
                    "F_vie_decalee", "H_vie", "H_deces"),
    cle_sexe = c("H", "H", "F", "H", "F", "F", "H", "H"), cle_segment = character(0),
    nature = c(rep("rente_viagere", 5L), "autre_cas_de_vie", "autre_cas_de_vie", "deces"),
    domaine = c("tarif", "tarif", "tarif", "provisions", "provisions", "tarif", "tarif", "tarif"),
    table = c("tgh05", "tgf05", "tu2024", "tgh05", "tgf05", "th0002", "th0002", "tv"),
    sexe_table = c("H", "F", "ensemble", "H", "F", "H", "H", "H"),
    decalages = c(rep("aucun", 5L), "Décalages d'âge TH 00-02", "aucun", "aucun"),
    cellules_tarif = "ages_annees_effet", ages_tarif = c(45, 65, 85), taux_tarif = c(0, 0.02), annees_effet = 2025,
    cellules_provisions = "ages_annees_inventaire", ages_provisions = c(70, 80), taux_provisions = 0.005,
    annees_inventaire = 2024, convention_paiement = "a_echoir", durees = 10,
    # Fermeture des tables de comparaison (#529 ; ADR 0024, point 12.2 ; M923,
    # E (a)) : gouvernant requis, « aucune » déclarée (valeur explicite).
    methode_fermeture_comparaison = "aucune")
  # Validité et usage déclarés (E3.8 ; #523) : usage_declare dans un ordre non
  # canonique (exprès : la canonisation est ainsi épinglée).
  validite_usage_r23 <- list(date_certification = as.Date("2025-06-30"), echeance_validite = as.Date("2030-06-30"),
                             usage_declare = c("provisions_comptes_sociaux", "tarification"))
  # R25 (#530 ; ADR 0024, point 13.3 ; plan définitif d'actuary-approfondi,
  # étape (R) de B59) : plan de R18 avec l'étape marge sur l'échelle qx ;
  # désignateurs dans l'ordre H, F, inverse de celui de x$table (comme R18) ;
  # k = 1 pour H (table neutre sous une marge non neutre : intensite_analytique
  # NULL pour toutes les tables, point 17 (v)) et k = 1,2 pour F (q' plafonnés
  # à 1 de 120 à 129 ans, règle plafonnement_un ; inversion F > H de 116 à
  # 124 ans ; égalité à 125 ans, dernier âge de H) ; effet restitué aux taux 0
  # et 2 % (distincts de ceux de la sensibilité, 0 et 2,5 %), à échoir (la
  # convention échue porterait facteur_apres et rapport en classe 1e-10 :
  # facteur de quelques millièmes à 119 ans, q' = 0,9971 ; mesure du mode b59,
  # étape (R) de B59) ; usage déclaré tarification et best estimate
  # (avertissement marge_usage_best_estimate) ; valeurs illustratives, non
  # calibrées.
  marge_r25 <- list(echelle = "qx", cle_sexe = c("H", "F"), cle_segment = character(0), facteur = c(1, 1.2),
                    provenance_facteur = c("facteur illustratif de la référence R25 (marge neutre sur la table H), jeu simulé, non calibré",
                                           "facteur illustratif de la référence R25 (majoration de 20 % des q_x de la table F), jeu simulé, non calibré"),
                    taux_techniques = c(0, 0.02), convention_paiement = "a_echoir")
  validite_usage_r25 <- list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                             usage_declare = c("tarification", "best_estimate"))
  marge_r36 <- list(echelle = "intensite_quantile", cle_sexe = c("H", "F"), cle_segment = character(0),
                    quantile_niveau = c(0.95, 0.95), quantile_risque = "longevite", quantile_age = 65,
                    quantile_duree = numeric(0), quantile_taux = 0.02,
                    provenance_facteur = rep("niveau, risque et rente de calage illustratifs de la référence R36, jeu simulé, non calibrés", 2L),
                    taux_techniques = c(0, 0.02), convention_paiement = "a_echoir")
  # R26 (#530, #485 ; ADR 0024, points 7 et 13.3 ; plan définitif
  # d'actuary-approfondi, étape (R) de B59) : plan de R21 avec une structure
  # par sexe déclarée (âges 60 à 95 au pas de 5, effectifs du point 13.3,
  # taux 0 et 2 %, à échoir) et l'étape marge sur l'échelle intensite, k = 0,9
  # sur la table unique (abattement ; q = 1 conservé au dernier âge), effet
  # restitué aux taux 0 et 1,5 % sous la convention continue (taux et
  # convention distincts de ceux de la sensibilité, 0 et 2,5 % échu, et de la
  # structure, 0 et 2 % à échoir) ; usage déclaré provisions des comptes
  # sociaux seul (marge non neutre sans best estimate : aucun avertissement) ;
  # valeurs illustratives, non calibrées.
  table_unique_r26 <- c(modifyList(table_unique_r21, list(effet_structure = "structure_declaree")),
                        list(structure_cle_segment = character(0), structure_age = seq(60, 95, 5),
                             structure_effectif_hommes = c(600, 550, 500, 420, 330, 230, 130, 50),
                             structure_effectif_femmes = c(400, 420, 450, 460, 450, 400, 300, 160),
                             structure_provenance = "structure illustrative de la référence R26 (portefeuille de rentiers fictif), jeu simulé, non calibrée",
                             structure_taux = c(0, 0.02), structure_convention_paiement = "a_echoir"))
  marge_r26 <- list(echelle = "intensite", cle_sexe = character(0), cle_segment = character(0), facteur = 0.9,
                    provenance_facteur = "facteur illustratif de la référence R26 (abattement de 10 % de l'intensité de la table unique), jeu simulé, non calibré",
                    taux_techniques = c(0, 0.015), convention_paiement = "continu")
  validite_usage_r26 <- list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                             usage_declare = "provisions_comptes_sociaux")
  # R27 (#529, #530 ; ADR 0024, points 8 et 13.3 ; plan définitif
  # d'actuary-approfondi, étape (R) de B59) : plan de R23 avec la fermeture
  # de Kannisto K1 de deux tables de comparaison lues pour les hommes : TH
  # 00-02 (raccordement 100, âges imprimés remplacés de 100 à 109 et
  # extrapolés de 110 à 119, âge de fin 120 ; lue avec et sans ses décalages
  # d'âge) et la table importée de R8 (raccordement 91, dernier âge imprimé +
  # 1, âges extrapolés seuls, âge de fin 125 > 120, dernier âge de la table
  # d'expérience H) ; et une marge neutre (k = 1 pour H et F, échelle
  # intensite : copie à k = 1, six premiers éléments de x$table identiques à
  # ceux de R23) sous un usage qui comprend le best estimate (aucun
  # avertissement) ; taux et convention de l'effet (0 et 1 %, continue)
  # distincts de ceux de la sensibilité et de la comparaison ; valeurs
  # illustratives, non calibrées.
  comparaison_r27 <- c(modifyList(comparaison_r23, list(methode_fermeture_comparaison = "kannisto_k1")),
                       list(fermeture_table = c("th0002", "tv"), fermeture_sexe_table = c("H", "H"),
                            fermeture_age_raccordement = c(100, 91), fermeture_age_fin_table = c(120, 125),
                            fermeture_provenance_age_fin_table = c("âge de fin illustratif de la référence R27 (TH 00-02), non calibré",
                                                                   "âge de fin illustratif de la référence R27 (table importée de R8), jeu simulé, non calibré"),
                            fermeture_age_min_ajustement = c(85, 75), fermeture_age_max_ajustement = c(99, 90)))
  marge_r27 <- list(echelle = "intensite", cle_sexe = c("H", "F"), cle_segment = character(0), facteur = c(1, 1),
                    provenance_facteur = c("marge neutre de la référence R27 (table H)", "marge neutre de la référence R27 (table F)"),
                    taux_techniques = c(0, 0.01), convention_paiement = "continu")
  validite_usage_r27 <- modifyList(validite_usage_r23,
                                   list(usage_declare = c("provisions_comptes_sociaux", "tarification", "best_estimate")))
  list(
    R1 = p("R1", "décès, référence principale", plan_reference()),
    R2 = p("R2", "sans segmentation, délai 90, niveau 0,99",
           plan_reference(segmentation = character(0), delai = 90, niveau = 0.99)),
    R3 = p("R3", "convention forcée (age_atteint_annee)", plan_reference(convention = "age_atteint_annee")),
    R4 = p("R4", "par année (surface), Poisson seul", plan_reference(par_annee = TRUE, estimateurs = "poisson")),
    R5 = p("R5", "en cours -> racheté, unité contrat", plan_reference(transition = c("en_cours", "rachat"))),
    R6 = p("R6", "Kaplan-Meier (R1 avec kaplan_meier)",
           plan_reference(estimateurs = c("poisson", "binomial", "kaplan_meier"))),
    R7 = p("R7", "Kaplan-Meier sous age_atteint_annee (R3 avec kaplan_meier)",
           plan_reference(convention = "age_atteint_annee",
                          estimateurs = c("poisson", "binomial", "kaplan_meier"))),
    R8 = p("R8", "validation et importance des exclusions (R1 avec table importée ; exclusions déclarées, sans ligne touchée par l'entrée de référence)",
           plan_reference(exclusions = c("entree_manquante", "sexe_manquant"),
                          validation = validation, importance = importance, graine = GRAINE_MONTE_CARLO_R8),
           tables_reference = tables_reference_r8),
    R9 = p("R9", sprintf("validation et importance des exclusions sur une entrée à défauts injectés (plan de R8, exclusions id_contrat_manquant en plus ; %s, %d lignes chacun, graine des défauts %d)",
                         paste(MOTIFS_DEFAUTS_R9, collapse = ", "), NOMBRE_PAR_MOTIF_R9, GRAINE_DEFAUTS_R9),
           plan_reference(exclusions = c("id_contrat_manquant", "entree_manquante", "sexe_manquant"),
                          validation = validation, importance = importance, graine = GRAINE_MONTE_CARLO_R8),
           tables_reference = tables_reference_r8, entree = "reference_defauts"),
    R10 = p("R10", "positionnement par SMR sur la table de R8 et validation de la table positionnée (plan de R8 avec les étapes positionnement et validation en relation positionnee ; exclusions déclarées, sans ligne touchée par l'entrée de référence)",
            plan_reference(exclusions = c("entree_manquante", "sexe_manquant"), positionnement = positionnement,
                           validation = validation_positionnee, importance = importance,
                           graine = GRAINE_MONTE_CARLO_R10),
            tables_reference = tables_reference_r8),
    R11 = p("R11", "test d'homogénéité entre segments (R1 avec l'étape homogeneite)",
            plan_reference(homogeneite = homogeneite, graine = GRAINE_MONTE_CARLO_R11)),
    R12 = p("R12", "test d'homogénéité entre segments sous H0 (R5 avec l'étape homogeneite ; le sexe est sans effet sur la loi vraie du rachat) : épingle le flux des réplications",
            plan_reference(transition = c("en_cours", "rachat"), homogeneite = homogeneite,
                           graine = GRAINE_MONTE_CARLO_R12)),
    # R13 (#169 ; spécification (0') de #169, § 12) : recette « agrégats » sur la
    # forme agrégats de l'entrée de référence ; convention déclarée
    # dernier_anniversaire, sans année ; Poisson et binomial ; positionnement
    # par SMR sur la table de R8. Aucune étape aléatoire, aucune graine.
    R13 = p("R13", "recette agrégats (forme agrégats de l'entrée de référence, transition décès, dernier_anniversaire sans année ; Poisson, binomial, positionnement par SMR sur la table de R8)",
            plan_reference(convention = "dernier_anniversaire", positionnement = positionnement),
            tables_reference = tables_reference_r8, entree = "agregats_reference"),
    # R14 (#180 ; spécification de #180, § 13, QS6) : recette « stocks
    # successifs » sur la forme stocks de l'entrée de référence, grille
    # annuelle ; hypothèse d'entrée « milieu », convention plus_fine (native
    # dernier_anniversaire), sans année, aucune exclusion ; Poisson, binomial,
    # Kaplan-Meier au niveau 0,95. Aucune étape aléatoire, aucune graine.
    R14 = p("R14", "recette stocks successifs (forme stocks de l'entrée de référence, grille annuelle du 31/12/2014 au 31/12/2024, hypothèse d'entrée milieu ; Poisson, binomial, Kaplan-Meier)",
            plan_reference(estimateurs = c("poisson", "binomial", "kaplan_meier"), inventaires = INVENTAIRES_R14,
                           entree_entre_inventaires = "milieu"),
            entree = "stocks_reference"),
    # R15 (#223, #144 ; ADR 0017, « Références nouvelles proposées » ; M415,
    # M416 (2) ; visa d'actuary de #144) : Whittaker-Henderson (a), critère
    # quadratique, pondération par l'exposition, h = 1e4 déclaré, z = 3 sur
    # 20-90, convention dernier_anniversaire ; coherence_regularite sur la
    # table construite et la table de R8 en comparaison, ordres déclarés
    # c(3, 2, 1) non triés (exprès : la canonisation par tri croissant est
    # ainsi épinglée), ordre H >= F ; validation de la table lissée ;
    # aucune exclusion, sans importance_exclusions.
    R15 = p("R15", "Whittaker-Henderson (a) pondéré par l'exposition (h = 1e4 déclaré, z = 3, 20-90, dernier_anniversaire), cohérence et régularité (table de R8 en comparaison, ordres 3, 2, 1, H >= F) et validation de la table lissée",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, coherence = coherence_r15,
                           validation = validation_lissee, graine = GRAINE_MONTE_CARLO_R15),
            tables_reference = tables_reference_r8),
    # R16 (#225 ; M415) : Whittaker-Henderson (b), vraisemblance de Poisson
    # pénalisée sur ln mu, lambda choisi par la LAML sur [1, 1e12], z = 3 sur
    # 20-90, convention plus_fine ; validation de la table lissée. Plan
    # repris exactement de tests/mesures/tolerance_optimisation.R (PLAN_R16),
    # sur lequel la classe `optimisation` a été mesurée.
    R16 = p("R16", "Whittaker-Henderson (b), Poisson pénalisée sur ln mu, lambda par la LAML sur [1, 1e12] (z = 3, 20-90), et validation de la table lissée",
            plan_reference(lissage = lissage_r16, validation = validation_lissee, graine = GRAINE_MONTE_CARLO_R16)),
    # R17 (#225 ; M415) : recette agrégats (seam « cellules », entrée de R13),
    # convention dernier_anniversaire, Whittaker-Henderson (b), lambda = 1e7
    # déclaré, z = 3 sur 20-90 ; validation de la table lissée. Plan repris
    # exactement de tests/mesures/tolerance_optimisation.R (PLAN_R17).
    R17 = p("R17", "recette agrégats (entrée de R13), Whittaker-Henderson (b), Poisson pénalisée sur ln mu, lambda = 1e7 déclaré (z = 3, 20-90), et validation de la table lissée",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r17, validation = validation_lissee,
                           graine = GRAINE_MONTE_CARLO_R17),
            entree = "agregats_reference"),
    # R18 (#430 ; spécification d'actuary-approfondi, commentaire 7324853735,
    # § 3 ; M655, P3 : même jeu et même graine que R15) : plan de R15, avec
    # l'étape fermeture (Denuit-Goderniaux) entre lissage et
    # coherence_regularite ; désignateurs dans l'ordre H, F, inverse de celui
    # de la table construite (exprès : l'ordre reçu est conservé, les résultats
    # suivent celui de la table construite) ; valeurs illustratives, non
    # calibrées (raccord médiocre, forme mal spécifiée). Créée sous visa du
    # mainteneur à l'étape (R1) de B46 (d0b9d2a, M656).
    R18 = p("R18", "plan de R15 avec une fermeture de Denuit-Goderniaux (x* 80 et 82, x_max 90, x_r 86 et 88, omega 125 et 130, niveau 0,95), table finale fermée, sensibilité (âges 60 à 100, taux 0 et 2,5 %, à échoir ; omega' 110 et 120 ; variante Kannisto K1 aux mêmes x*, x_max, x_r et omega) et nature finale de coherence_regularite",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, coherence = coherence_r15,
                           validation = validation_lissee, graine = GRAINE_MONTE_CARLO_R15, fermeture = fermeture_r18),
            tables_reference = tables_reference_r8),
    # R19 (#431 ; spécification d'actuary-approfondi, commentaire 7337279363,
    # § 3 ; M659, P-E : même jeu et même graine que R15, réemploi A1 de
    # GRAINE_MONTE_CARLO_R15) : plan de R15, avec l'étape fermeture (Kannisto
    # K2) entre lissage et coherence_regularite ; valeurs illustratives, non
    # calibrées (forme mal spécifiée : Kannisto ajusté sur une loi de
    # Gompertz-Makeham, constat relevant de #236). Créée sous visa du
    # mainteneur à la régénération de fin (R2) de B46 (exécution 46941375623,
    # sur 0a653d7).
    R19 = p("R19", "plan de R15 avec une fermeture de Kannisto K2 (x* 70 et 75, x_max 90, x_r 91 et 86, omega 130 et 120, niveau 0,95), table finale fermée, intensité analytique, sensibilité (âges 60 à 100, taux 0 et 2,5 %, échu ; omega' 105 et 110 ; sans variante de méthode ; non tronquée automatique) et nature finale de coherence_regularite",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, coherence = coherence_r15,
                           validation = validation_lissee, graine = GRAINE_MONTE_CARLO_R15, fermeture = fermeture_r19),
            tables_reference = tables_reference_r8),
    # R20 (#433 ; spécification d'actuary-approfondi, commentaire 7348410036 :
    # même jeu (§ 8, CK8) et même plan hors fermeture (§ 9) que R15 ; réemploi
    # de GRAINE_MONTE_CARLO_R15 confirmé par le mainteneur (M686), après
    # l'admission a posteriori par actuary, #447) : plan de R15, avec l'étape
    # fermeture (procédure de type Coale-Kisker) entre lissage et
    # coherence_regularite ;
    # valeurs illustratives, non calibrées. Créée sous visa du mainteneur à
    # la régénération de fin (R2) de B46 (exécution 46941375623, sur
    # 0a653d7).
    R20 = p("R20", "plan de R15 avec une fermeture par une procédure de type Coale-Kisker (x_r 86 et 91, fenêtres (-4, 3) et (-8, -1), x_T 110, m_{x_T} 0,9 et 0,7, omega 120 et 130, niveau 0,95), table finale fermée, sensibilité (âges 60 à 100, taux 0 et 2,5 %, à échoir ; omega' 115 et 125 ; variante Kannisto K2 aux mêmes x_r et omega, x* 75, x_max 90) et nature finale de coherence_regularite",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, coherence = coherence_r15,
                           validation = validation_lissee, graine = GRAINE_MONTE_CARLO_R15, fermeture = fermeture_r20),
            tables_reference = tables_reference_r8),
    # R21 (#450 ; ADR 0022, point 10.2, plan accepté avec l'ADR, M809 : plan de
    # R19, même jeu, avec l'étape table_unique (voie A) après
    # fermeture ; réemploi de GRAINE_MONTE_CARLO_R15 déclaré comme
    # pour R18 à R20, M655, M659, M686). Aucune référence sous
    # arrondi = "unite" (point 10.2). Création à l'étape (R) de B53, sur la CI,
    # après visa du mainteneur (tables finales nouvelles).
    R21 = p("R21", "plan de R19 avec une table unique par combinaison en l_x (w 0,6 pour les hommes, x0 20, L0 100 000, sans arrondi ; fermeture de Kannisto K2, omega 130 et 120 distincts), tables finales par sexe, nature unique de coherence_regularite",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, coherence = coherence_r15,
                           validation = validation_lissee, graine = GRAINE_MONTE_CARLO_R15, fermeture = fermeture_r19,
                           table_unique = table_unique_r21),
            tables_reference = tables_reference_r8),
    # R22 (#491, #484 ; ADR 0022, point 10.3, décidé M805, point I (a), au plan
    # d'actuary ; N1 (a), M810 : niveau) : entrée reference_defauts (500 lignes
    # sans sexe parmi ses défauts), sans segmentation ; exclusions
    # id_contrat_manquant et entree_manquante (sexe_manquant n'est pas déclaré :
    # sous la voie B il n'est pas évalué, les lignes sans sexe sont gardées) ;
    # dernier_anniversaire ; Poisson et binomial ; lissage de R15 ;
    # table_unique sous population_regroupee ; rôle sexe déclaré ; ni
    # validation, ni graine. Protège la mécanique de la structure par sexe et
    # des lignes gardées, non (E-1) ni (E-2) (tests unitaires). Création à
    # l'étape (R) de B53, sur la CI, après visa du mainteneur (tables finales
    # nouvelles).
    R22 = p("R22", "population regroupée sur une entrée à défauts injectés (reference_defauts, sans segmentation ; exclusions id_contrat_manquant et entree_manquante ; dernier_anniversaire ; lissage de R15), structure par sexe de l'exposition et des événements, lignes sans sexe gardées et diagnostic de leur informativité",
            plan_reference(segmentation = character(0), convention = "dernier_anniversaire",
                           exclusions = c("id_contrat_manquant", "entree_manquante"), lissage = lissage_r15,
                           table_unique = table_unique_r22),
            entree = "reference_defauts"),
    # R23 (#524 ; plan d'actuary-approfondi de l'étape (R) de B58, § 1) : plan
    # de R19 sans coherence_regularite ni validation, avec l'étape comparaison
    # et un bloc validite_usage déclaré ; même jeu, table finale de R19 (lissage
    # de R15, fermeture de Kannisto K2) ; aucune étape aléatoire, aucune graine.
    # Création sur la CI, après visa du mainteneur (référence nouvelle).
    R23 = p("R23", "plan de R19 sans coherence_regularite ni validation (table finale de R19 : lissage de R15, fermeture de Kannisto K2), étape comparaison (sept comparaisons, huit lignes : rentes viagères au tarif face à TGH05 et TGF05 en conjonction (H) et à la table unique 2024 (F), aux provisions face à TGH05 (H) et TGF05 (F) ; autre contrat en cas de vie face à TH 00-02 avec décalages (F) et sans (H) ; décès face à la table importée de R8 (H) ; tarif : âges 45, 65, 85, effet 2025, taux 0 et 2 %, rente temporaire de 10 ans ; provisions : âges 70, 80, inventaire 2024, taux 0,5 % ; à échoir), validité et usage déclarés (tarification, provisions des comptes sociaux)",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, fermeture = fermeture_r19,
                           comparaison = comparaison_r23, validite_usage = validite_usage_r23),
            tables_reference = tables_reference_r23),
    # R24 (#524 ; M898, décision du mainteneur du 10/12/2026) : plan de R23 sans
    # fermeture (une table fermée et une non fermée ne tiennent pas dans un même
    # plan : refus segments_fermeture_discordants) ; table finale de R15, non
    # fermée : la règle R-a côté table d'expérience (q = 1 implicite après le
    # dernier âge, rupture_r1, rentes temporaires tronquées) est protégée de
    # bout en bout. Création sur la CI, après visa du mainteneur.
    R24 = p("R24", "plan de R23 sans fermeture (table finale de R15 : lissage de R15, non fermée), étape comparaison (mêmes sept comparaisons et huit lignes que R23, mêmes cellules de tarif et de provisions, à échoir ; q = 1 implicite après le dernier âge de la table d'expérience, rentes temporaires tronquées), validité et usage déclarés (tarification, provisions des comptes sociaux)",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15,
                           comparaison = comparaison_r23, validite_usage = validite_usage_r23),
            tables_reference = tables_reference_r23),
    # R25 à R27 (#530, #529, #485 ; ADR 0024, point 13.3 ; plans définitifs
    # d'actuary-approfondi de l'étape (R) de B59) : même entrée que leurs
    # parents (jeu_reference()) ; R25 et R26 : réemploi de
    # GRAINE_MONTE_CARLO_R15 déclaré comme pour R18 à R21 (validation lissée
    # identique à celle de R18 et de R21 : la marge suit table_unique, la
    # validation lit la table lissée) ; R27 : aucune étape aléatoire, aucune
    # graine. Création à l'étape (R) de B59, sur la CI, après visa du
    # mainteneur (références nouvelles : plans, M941 ; valeurs, M944).
    R25 = p("R25", "plan de R18 avec une marge sur q_x (k = 1 pour H, table neutre ; k = 1,2 pour F, q_x plafonnés à 1 de 120 à 129 ans), effet restitué (q_x, espérances, facteurs de rente aux taux 0 et 2 %, à échoir), usage déclaré tarification et best estimate (avertissement marge_usage_best_estimate)",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, coherence = coherence_r15,
                           validation = validation_lissee, graine = GRAINE_MONTE_CARLO_R15, fermeture = fermeture_r18,
                           marge = marge_r25, validite_usage = validite_usage_r25),
            tables_reference = tables_reference_r8),
    R26 = p("R26", "plan de R21 avec une structure par sexe déclarée (âges 60 à 95, taux 0 et 2 %, à échoir : effet de structure A^U / A^S par âge et global) et une marge sur l'intensité de la table unique (k = 0,9, effet restitué aux taux 0 et 1,5 %, continu), usage déclaré provisions des comptes sociaux (aucun avertissement)",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, coherence = coherence_r15,
                           validation = validation_lissee, graine = GRAINE_MONTE_CARLO_R15, fermeture = fermeture_r19,
                           table_unique = table_unique_r26, marge = marge_r26, validite_usage = validite_usage_r26),
            tables_reference = tables_reference_r8),
    R27 = p("R27", "plan de R23 avec la fermeture de Kannisto K1 de deux tables de comparaison lues pour les hommes (TH 00-02 : raccordement 100, ajustement 85 à 99, âge de fin 120, lue avec et sans décalages ; table importée de R8 : raccordement 91, ajustement 75 à 90, âge de fin 125), lectures imprimée et fermée, et une marge neutre (k = 1, intensité, taux 0 et 1 %, continu) sous un usage qui comprend le best estimate (aucun avertissement)",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, fermeture = fermeture_r19,
                           marge = marge_r27, comparaison = comparaison_r27, validite_usage = validite_usage_r27),
            tables_reference = tables_reference_r23),
    # R28 (#588) et R29 (#589) (étape (R) de B65 ; plans d'actuary-approfondi,
    # P1 et P2 acceptés par le mainteneur le 17/12/2026) : entrée de R10
    # (jeu_reference()), positionnement par les méthodes 2 et 3 sur TD 88-90
    # embarquée ; graine de R10, inerte. Création sur la CI, après visa du
    # mainteneur (références nouvelles).
    R28 = p("R28", "positionnement par le modèle relationnel de Brass (méthode 2, maximum de vraisemblance de Poisson) sur TD 88-90 et validation de la table positionnée (plan de R10, table de référence TD 88-90 embarquée, clé td, au positionnement et à la validation ; relation positionnee, p = 2, aucun tirage ; exclusions déclarées, sans ligne touchée par l'entrée de référence)",
            plan_reference(exclusions = c("entree_manquante", "sexe_manquant"), positionnement = positionnement_r28,
                           validation = validation_positionnee_td, importance = importance,
                           graine = GRAINE_MONTE_CARLO_R10),
            tables_reference = tables_reference_td),
    R29 = p("R29", "positionnement par le GLM de Poisson avec référence (méthode 3, lien log, ln mu~ et âge ; diagnostics de colinéarité et rapport de vraisemblance contre la méthode 1) sur TD 88-90 et validation de la table positionnée (plan de R28, méthode glm_reference ; relation positionnee, p = 3, aucun tirage)",
            plan_reference(exclusions = c("entree_manquante", "sexe_manquant"), positionnement = positionnement_r29,
                           validation = validation_positionnee_td, importance = importance,
                           graine = GRAINE_MONTE_CARLO_R10),
            tables_reference = tables_reference_td),
    # R30 (#190 ; spécification d'actuary-approfondi, § 7 ; M1158, M1163) :
    # plan de R14 sur des stocks à plusieurs contrats par tête, id_tete et
    # id_contrat déclarés : fenêtres formées contrat par contrat, puis réunies
    # par tête. R31 (M1164) : la jumelle, même jeu propre sous la recette des
    # lignes, mêmes estimateurs ; protège la réunion par tête des lignes.
    # Aucune étape aléatoire, aucune graine.
    R30 = p("R30", "recette stocks successifs à plusieurs contrats par tête, fenêtres des contrats réunies par tête (plan de R14, jeu multi-contrats de 50 000 têtes, rôles id_tete et id_contrat)",
            plan_reference(estimateurs = c("poisson", "binomial", "kaplan_meier"), inventaires = INVENTAIRES_R14,
                           entree_entre_inventaires = "milieu"),
            entree = "stocks_multi_reference"),
    R31 = p("R31", "recette lignes individuelles à plusieurs contrats par tête, contrats réunis par tête (jeu propre de R30 en lignes ; Poisson, binomial, Kaplan-Meier)",
            plan_reference(estimateurs = c("poisson", "binomial", "kaplan_meier")),
            entree = "multi_reference"),
    # R32 (#627 ; ADR 0027, point 11.2) : taux bruts de Poisson pondérés par les
    # montants (étapes donnees, exposition, brut) ; ni table finale, ni verdict,
    # ni étape aléatoire. Champs du plan dans l'ordre canonique.
    R32 = p("R32", "taux bruts de Poisson pondérés par les montants (jeu de R1 et montants entiers)",
            append(plan_reference(estimateurs = "poisson"),
                   list(definition_montant = list(nature = "montant simulé", date_mesure = "constant", reassurance = "brut")),
                   after = 3L),
            entree = "montants_reference"),
    # R33 (#632, #633 ; ADR 0027, point 11 ; spécification
    # d'actuary-approfondi du 24/12/2026, § 8) : plan de R32 avec le
    # positionnement par SMR sur la table de R8 (paramètres de R10), la
    # fermeture de R18, la cohérence de R15 et la validation positionnee de
    # R10 ; première table finale pondérée par les montants. Aucun tirage :
    # réplications et graine sans effet (avertissement). Trois recopies de q_x
    # calculés, en classe exacte, de coherence_regularite (ages/qx,
    # ordre_segments/g_superieure et g_inferieure) : sur un poste autre que la
    # plateforme de référence, un échec limité à elles n'est pas une régression
    # (actuary, 25/12/2026).
    R33 = p("R33", "positionnement par SMR pondéré par les montants, fermeture et validation (entrée de R32 ; table de R8, fermeture de Denuit-Goderniaux de R18, cohérence de R15, relation positionnee ; aucun tirage)",
            append(plan_reference(estimateurs = "poisson", positionnement = positionnement, fermeture = fermeture_r18,
                                  coherence = coherence_r15, validation = validation_positionnee,
                                  graine = GRAINE_MONTE_CARLO_R33),
                   list(definition_montant = list(nature = "montant simulé", date_mesure = "constant", reassurance = "brut")),
                   after = 3L),
            tables_reference = tables_reference_r8, entree = "montants_reference"),
    # R34 et R35 (#644 ; ADR 0028, point 12.1 ; spécification
    # d'actuary-approfondi du 26/12/2026, § 8) : étape incertitude, au nombre
    # minimal de réplications de chaque niveau. R34 : stocks à plusieurs contrats
    # par tête (entrée de R30), donc des têtes à plusieurs observations,
    # positionnement par SMR de R10. R35 : plan de R18 (table fermée), une partie
    # des réplications refusée, sous le seuil d'un quart. Aucun paramètre de
    # lissage choisi par optimisation.
    R34 = p("R34", "étape incertitude (bootstrap par têtes, 200 réplications, niveau 0,90) d'une table positionnée par SMR sur la table de R8, stocks successifs à plusieurs contrats par tête (entrée de R30)",
            plan_reference(estimateurs = "poisson", inventaires = INVENTAIRES_R14, entree_entre_inventaires = "milieu",
                           positionnement = positionnement, incertitude = list(replications = 200, niveau = 0.9),
                           graine = GRAINE_INCERTITUDE_R34),
            tables_reference = tables_reference_r8, entree = "stocks_multi_reference"),
    R35 = p("R35", "plan de R18 avec l'étape incertitude (bootstrap par têtes, 400 réplications, niveau 0,95) : table lissée puis fermée, une partie des réplications refusée",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, coherence = coherence_r15,
                           validation = validation_lissee, graine = GRAINE_MONTE_CARLO_R15, fermeture = fermeture_r18,
                           incertitude = list(replications = 400, niveau = 0.95)),
            tables_reference = tables_reference_r8),
    # R36 (#531 ; ADR 0009, annotation du 28/12/2026, (a) ; ADR 0024, annotation
    # du même jour) : plan et graine de R35 avec une marge par quantile (niveau
    # 0,95 par table, risque de longévité, rente viagère à 65 ans à 2 %, à échoir),
    # effet restitué aux taux de R25, et l'usage déclaré de R25 (tarification et
    # best estimate). Provenance : texte d'actuary-approfondi, 29/12/2026.
    R36 = p("R36", "plan de R35 avec une marge par quantile du bootstrap (niveau 0,95, risque de longévité, rente viagère à 65 ans au taux de 2 %), et un usage déclaré, tarification et best estimate, que R35 ne déclare pas",
            plan_reference(convention = "dernier_anniversaire", lissage = lissage_r15, coherence = coherence_r15,
                           validation = validation_lissee, graine = GRAINE_MONTE_CARLO_R15, fermeture = fermeture_r18,
                           incertitude = list(replications = 400, niveau = 0.95),
                           marge = marge_r36, validite_usage = validite_usage_r25),
            tables_reference = tables_reference_r8)
)
}

# Plans de suivi d'expérience (#661 ; ADR 0009, annotation du 30/12/2026 ; ADR 0029,
# point 13 et seconde annotation, (ae)), à part de plans_reference(), dont les
# lecteurs appellent construire_table() sur chaque plan. Mêmes champs, plus `nature`
# (« suivi » ; un plan de construction n'en porte pas) et `construction_suivie` :
# NULL, ou l'identifiant du plan de plans_reference() dont l'objet est suivi. Même
# plan, aux déclarations, à la table et à la graine près. R37 : table de R8, reçue
# en objet table_reference, sans marge, déclarations vides ; âges hors table, tests
# sur la table suivie. R38 : construction de R25 (marge, zone fermée), deux usages
# déclarés ; tests sur la table avant marge, structure comparée. R39 (#663) : TGH05 et
# TGF05 embarquées, une table par sexe, axe de génération ; déclarations vides.
plans_suivi_reference <- function() {
  vide <- as.Date(character(0))
  sans_declaration <- list(usage_suivi = character(0), date_extraction = vide, date_certification = vide, echeance_validite = vide,
                           periode_construction = list(debut = vide, fin = vide), statistiques_demandees = character(0),
                           changement_selection = character(0))
  plan <- function(table, graine, declarations)
    list(transition = list(depart = "vivant", arrivee = "deces"), periode = PERIODE_SUIVI_REFERENCE, delai_declaration = 0,
         segmentation = "sexe",
         etapes = list(donnees = list(exclusions = c("entree_manquante", "sexe_manquant")),
                       exposition = list(convention = "dernier_anniversaire", par_annee = TRUE)),
         graine = graine,
         suivi = list(table = table, recouvrement = "aucun", niveau = 0.95, tranches_age = c(20, 50, 70), replications = 999),
         declarations = declarations)
  list(
    R37 = list(identifiant = "R37", description = "suivi d'expérience de la table importée de R8 (table du moment reçue en table_reference, sans marge, clé tv), observations de 2025 à 2027 sous la loi de l'entrée de référence, sans recouvrement déclaré, déclarations vides",
               plan = plan(list(origine = "reference", cle = "tv", avant_marge = character(0), marge = "sans_marge"), GRAINE_TESTS_R37,
                           sans_declaration),
               tables_reference = tables_reference_r8, entree = "suivi_reference", nature = "suivi", construction_suivie = NULL),
    R38 = list(identifiant = "R38", description = "suivi d'expérience de la table finale de R25 (objet construction, marge et zone fermée), mêmes observations que R37, deux usages, dates et une statistique demandée déclarés",
               plan = plan(list(origine = "construction"), GRAINE_TESTS_R38,
                           list(usage_suivi = c("suivi_certification", "best_estimate"), date_extraction = as.Date("2028-01-31"),
                                date_certification = as.Date("2025-03-31"), echeance_validite = as.Date("2030-03-31"),
                                statistiques_demandees = "rapport par sexe et par tranche", changement_selection = character(0))),
               tables_reference = NULL, entree = "suivi_reference", nature = "suivi", construction_suivie = "R25"),
    R39 = list(identifiant = "R39", description = "suivi d'expérience sous TGH05 et TGF05 embarquées, une table par sexe (axe de génération, sans marge), observations de 2025 à 2027 sous la coupe 2026 de ces tables, sans recouvrement déclaré, déclarations vides",
               plan = plan(list(origine = "reference", cle = c(H = "tgh", F = "tgf"), avant_marge = character(0), marge = "sans_marge"),
                           GRAINE_TESTS_R39, sans_declaration),
               tables_reference = tables_reference_r39, entree = "suivi_generation_reference", nature = "suivi", construction_suivie = NULL))
}
# Tous les plans de référence, constructions puis suivis : lus par la production et
# par le contrôle des références orphelines.
tous_plans_reference <- function() c(plans_reference(), plans_suivi_reference())

# --- aplatissement (points 1 et 2.3) ------------------------------------------

refus_reference <- function(chemin, message) {
  stop(structure(class = c("refus_reference", "error", "condition"),
                 list(message = sprintf("référence, refus d'écriture : %s : %s",
                                        if (nzchar(chemin)) chemin else "(objet)", message),
                      chemin = chemin, call = NULL)))
}

# Règle d'octets_chaines() (R/rapport.R, ADR 0007, point 9.3), reprise par
# ::: : un refus_tablexp devient un refus d'écriture au chemin fautif.
utf8_ou_refus <- function(x, chemin) {
  x <- as.character(x)
  tryCatch(tablexp:::octets_chaines(x, chemin),
           refus_tablexp = function(e) refus_reference(chemin, conditionMessage(e)))
  enc2utf8(x)
}

joindre <- function(chemin, nom) if (nzchar(chemin)) paste0(chemin, "/", nom) else nom

# Noms admis dans un chemin : non vides (sinon [i]), sans `/`, tabulation,
# fin de ligne, ni `@` ou `#` initial, ni forme `[i]` ; uniques.
segments <- function(x, chemin) {
  n <- names(x)
  if (is.null(n)) n <- rep("", length(x))
  if (anyNA(n)) refus_reference(chemin, "nom manquant (NA)")
  vides <- !nzchar(n)
  bad <- !vides & (grepl("[/\t\n\r]", n, useBytes = TRUE) | grepl("^[@#]", n) | grepl("^\\[[0-9]+\\]$", n))
  if (any(bad)) refus_reference(chemin, sprintf("nom inadmissible dans un chemin : %s", n[bad][1L]))
  s <- ifelse(vides, sprintf("[%d]", seq_along(n)), n)
  if (anyDuplicated(s)) refus_reference(chemin, sprintf("nom en double : %s", s[duplicated(s)][1L]))
  s
}

attributs_hors <- function(x, admis) setdiff(names(attributes(x)), admis)

# Vecteur atomique comparé : rend list(type, valeurs) normalisée, ou refuse.
atome <- function(x, chemin) {
  if (is.factor(x)) {
    a <- attributs_hors(x, c("levels", "class", "names"))
    if (length(a) || !identical(class(x), "factor"))
      refus_reference(chemin, sprintf("facteur de classe %s ou d'attribut %s", paste(class(x), collapse = "/"),
                                      paste(a, collapse = ", ")))
    return(list(type = "factor", valeurs = utf8_ou_refus(unname(x), chemin)))
  }
  if (is.object(x)) {
    if (!identical(class(x), "Date"))
      refus_reference(chemin, sprintf("classe %s hors du format (version 1)", paste(class(x), collapse = "/")))
    a <- attributs_hors(x, c("class", "names"))
    if (length(a)) refus_reference(chemin, sprintf("attribut inattendu : %s", paste(a, collapse = ", ")))
    j <- unclass(unname(x))
    if (!is.double(j) && !is.integer(j)) refus_reference(chemin, "date de type non numérique")
    j <- as.double(j)
    if (any(!is.na(j) & (!is.finite(j) | j != floor(j))))
      refus_reference(chemin, "date non entière ou infinie (non représentable en %Y-%m-%d)")
    return(list(type = "Date", valeurs = structure(j, class = "Date")))
  }
  a <- attributs_hors(x, "names")
  if (length(a)) refus_reference(chemin, sprintf("attribut inattendu : %s", paste(a, collapse = ", ")))
  type <- switch(typeof(x), double = "double", integer = "integer", logical = "logical",
                 character = "character", NA_character_)
  if (is.na(type)) refus_reference(chemin, sprintf("type %s hors du format", typeof(x)))
  v <- unname(x)
  if (type == "character") v <- utf8_ou_refus(v, chemin)
  list(type = type, valeurs = v)
}

# Représentation canonique d'une table de lignes résumée (point 1.2) :
# data.frame : par colonne « #<nom><TAB><type> » puis ses valeurs ;
# vecteur : « #<nom><TAB><type> » puis ses valeurs ; liste : par élément
# « @<nom> » puis sa représentation. Attributs hors names, class et
# row.names ignorés (l'entrée est identifiée par fiche/empreintes/donnees).
octets_resume <- function(x, nom, chemin) {
  colonne <- function(v, n) {
    cc <- tryCatch(tablexp:::ecrire_valeurs(v, "texte", n), error = function(e)
      refus_reference(joindre(chemin, n), conditionMessage(e)))
    c(charToRaw(utf8_ou_refus(sprintf("#%s\t%s\n", n, cc$type), joindre(chemin, n))), cc$octets)
  }
  if (is.data.frame(x))
    return(unlist(lapply(names(x), function(n) colonne(x[[n]], n)), use.names = FALSE))
  if (is.list(x)) {
    s <- segments(x, chemin)
    return(unlist(lapply(seq_along(x), function(i)
      c(charToRaw(utf8_ou_refus(sprintf("@%s\n", s[i]), joindre(chemin, s[i]))), octets_resume(x[[i]], s[i], joindre(chemin, s[i])))),
      use.names = FALSE))
  }
  colonne(x, nom)
}

empreinte_resume <- function(x, nom, chemin) {
  f <- tempfile("reference_resume_")
  on.exit(unlink(f))
  writeBin(c(raw(0), octets_resume(x, nom, chemin)), f)
  unname(tools::md5sum(f))
}

# Rend list(types = <chr nommé par chemin>, valeurs = <liste nommée par
# chemin>), dans l'ordre de parcours en profondeur. Classe exacte `construction`
# ou `suivi` (ADR 0029, point 13.2), écrite sous @classe.
aplatir_construction <- function(x) {
  classe <- class(x)
  if (!is.list(x) || !(identical(classe, "construction") || identical(classe, "suivi")))
    refus_reference("", sprintf("objet de classe %s au lieu de construction ou de suivi", paste(classe, collapse = "/")))
  x$execution <- NULL
  if (is.list(x$fiche)) { x$fiche$versions <- NULL; x$fiche$plateforme <- NULL }
  if (is.list(x$fiche$construction_suivie)) x$fiche$construction_suivie$version_tablexp <- NULL
  acc <- new.env(parent = emptyenv())
  acc$types <- character(0); acc$valeurs <- list(); acc$n <- 0L
  ajouter <- function(chemin, type, valeurs) {
    acc$n <- acc$n + 1L
    acc$types[acc$n] <- type; names(acc$types)[acc$n] <- chemin
    acc$valeurs[acc$n] <- list(valeurs); names(acc$valeurs)[acc$n] <- chemin
  }
  noms <- function(chemin, x) ajouter(joindre(chemin, "@noms"), "character", segments_ecrits(x, chemin))
  segments_ecrits <- function(x, chemin) { segments(x, chemin); n <- names(x); if (is.null(n)) character(0) else utf8_ou_refus(n, chemin) }
  parcourir <- function(v, chemin, nom) {
    if (identical(dirname_chemin(chemin), CHEMIN_RESUMES) && nom %in% RESUMES_PAR_EMPREINTE) {
      ajouter(joindre(chemin, "@lignes"), "integer", as.integer(NROW(v)))
      ajouter(joindre(chemin, "@empreinte"), "character", empreinte_resume(v, nom, chemin))
      return(invisible())
    }
    if (is.null(v)) return(ajouter(chemin, "NULL", NULL))
    if (is.data.frame(v)) {
      a <- attributs_hors(v, c("names", "class", "row.names"))
      if (!identical(class(v), "data.frame") || length(a))
        refus_reference(chemin, sprintf("data.frame de classe %s ou d'attribut %s",
                                        paste(class(v), collapse = "/"), paste(a, collapse = ", ")))
      if (.row_names_info(v, type = 1L) > 0L) refus_reference(chemin, "noms de lignes non automatiques")
      s <- segments(v, chemin)
      ajouter(joindre(chemin, "@colonnes"), "character", utf8_ou_refus(names(v), chemin))
      ajouter(joindre(chemin, "@lignes"), "integer", nrow(v))
      for (i in seq_along(v)) {
        if (is.list(v[[i]])) refus_reference(joindre(chemin, s[i]), "colonne de type liste")
        parcourir(v[[i]], joindre(chemin, s[i]), s[i])
      }
      return(invisible())
    }
    if (is.list(v)) {
      admis <- if (nzchar(chemin)) "names" else c("names", "class")
      a <- attributs_hors(v, admis)
      if (length(a) || (nzchar(chemin) && is.object(v)))
        refus_reference(chemin, sprintf("liste de classe %s ou d'attribut %s",
                                        paste(class(v), collapse = "/"), paste(a, collapse = ", ")))
      s <- segments(v, chemin)
      noms(chemin, v)
      for (i in seq_along(v)) parcourir(v[[i]], joindre(chemin, s[i]), s[i])
      return(invisible())
    }
    if (!is.atomic(v)) refus_reference(chemin, sprintf("type %s hors du format", typeof(v)))
    r <- atome(v, chemin)
    if (!is.null(names(v))) noms(chemin, v)
    ajouter(chemin, r$type, r$valeurs)
  }
  ajouter("@classe", "character", classe)
  parcourir(unclass(x), "", "")
  # Jeton (annotation du 20/10/2026, seconde, (b)) : seulement un character de
  # longueur 1 de la forme ^[0-9a-f]{32}$ ; toute autre valeur (NA, majuscules,
  # autre longueur ou type) est gardée telle quelle, donc comparée au jeton de
  # la référence et relevée en écart. Chemin, type et longueur inchangés.
  for (chemin in intersect(CHEMINS_JETON_MD5, names(acc$valeurs))) {
    v <- acc$valeurs[[chemin]]
    if (identical(acc$types[[chemin]], "character") && length(v) == 1L && !is.na(v) &&
        grepl("^[0-9a-f]{32}$", v)) acc$valeurs[[chemin]] <- JETON_MD5
  }
  list(types = acc$types, valeurs = acc$valeurs)
}

dirname_chemin <- function(chemin) sub("/[^/]*$", "", chemin)

# --- écriture et lecture (points 2.1 à 2.4) -----------------------------------

octets_valeurs <- function(type, v, chemin) {
  if (type == "NULL" || !length(v)) return(raw(0))
  w <- if (type == "factor") factor(v, levels = unique(v)) else v
  tryCatch(tablexp:::ecrire_valeurs(w, "texte", chemin)$octets, error = function(e)
    refus_reference(chemin, conditionMessage(e)))
}

nettoyer_entete <- function(x) {
  y <- gsub("[\001-\037\177]", " ", utf8_ou_refus(x, "(en-tête)"), useBytes = TRUE)
  Encoding(y) <- "UTF-8"
  y
}

# entete : vecteur de chaînes nommé (clé -> valeur), écrit après la ligne de
# format, dans l'ordre ; une clé peut se répéter.
ecrire_reference <- function(grandeurs, fichier, entete = character(0)) {
  lf <- as.raw(10L); tab <- as.raw(9L)
  e <- c(paste0("# ", FORMAT_REFERENCE),
         if (length(entete)) sprintf("# %s : %s", nettoyer_entete(names(entete)), nettoyer_entete(entete)))
  morceaux <- vector("list", length(grandeurs$types) + 1L)
  morceaux[[1L]] <- unlist(lapply(utf8_ou_refus(e, "(en-tête)"), function(l) c(charToRaw(l), lf)), use.names = FALSE)
  chemins <- names(grandeurs$types)
  for (i in seq_along(chemins)) {
    type <- grandeurs$types[[i]]; v <- grandeurs$valeurs[[i]]
    if (!type %in% TYPES_REFERENCE) refus_reference(chemins[i], sprintf("type %s hors du format", type))
    o <- octets_valeurs(type, v, chemins[i])
    tete <- charToRaw(utf8_ou_refus(sprintf("%s\t%s\t%d", chemins[i], type, length(v)), chemins[i]))
    morceaux[[i + 1L]] <- if (length(o)) { o[o == lf] <- tab; o[length(o)] <- lf; c(tete, tab, o) } else c(tete, lf)
  }
  writeBin(unlist(morceaux, use.names = FALSE), fichier)
  invisible(fichier)
}

erreur_lecture <- function(fichier, message)
  stop(sprintf("référence illisible (%s) : %s", basename(fichier), message), call. = FALSE)

# Désechappement octet par octet (useBytes partout ; jamais substr(), qui
# compte en caractères sur une chaîne marquée UTF-8) ; le résultat est
# marqué UTF-8 et vérifié valide.
desechapper <- function(s, fichier, chemin) {
  na <- s == "NA"
  ok <- na | grepl('^".*"$', s, useBytes = TRUE)
  if (!all(ok)) erreur_lecture(fichier, sprintf("%s : chaîne sans guillemets", chemin))
  y <- sub('^"(.*)"$', "\\1", s[!na], useBytes = TRUE)
  m <- gregexpr("\\\\.|\"", y, useBytes = TRUE)
  table_esc <- c("\\\\" = "\\", "\\n" = "\n", "\\r" = "\r", "\\t" = "\t", "\\\"" = "\"")
  regmatches(y, m) <- lapply(regmatches(y, m), function(e) {
    r <- table_esc[e]
    if (anyNA(r)) erreur_lecture(fichier, sprintf("%s : échappement ou guillemet inattendu", chemin))
    unname(r)
  })
  Encoding(y) <- "UTF-8"
  if (!all(validUTF8(y))) erreur_lecture(fichier, sprintf("%s : chaîne qui n'est pas de l'UTF-8 valide", chemin))
  x <- rep(NA_character_, length(s))
  x[!na] <- y
  x
}

TEXTES_SPECIAUX_DOUBLE <- c("NA", "NaN", "Inf", "-Inf")

# Forme des textes de double que produit `%.17g` (conversion g de la norme C,
# précision 17, sans indicateur « # ») : NA, NaN, Inf, -Inf ; sinon au plus 17
# chiffres significatifs, zéros terminaux de la partie fractionnaire
# supprimés, notation fixe si l'exposant décimal X vérifie -4 <= X < 17 et
# notation à exposant (signé, deux chiffres au moins) sinon ; ni espace, ni
# « + » ou zéro de tête, ni hexadécimal. Cette forme est la même sur toutes
# les plateformes ; seuls les chiffres peuvent différer (voir double_lu()).
forme_double_17g <- function(s) {
  fixe <- grepl("^-?(0|[1-9][0-9]{0,16}(\\.[0-9]*[1-9])?|0\\.0{0,3}[1-9]([0-9]*[1-9])?)$", s)
  expo <- grepl("^-?[1-9](\\.[0-9]{0,15}[1-9])?e[-+]([0-9]{2}|[1-9][0-9]{2})$", s)
  x <- suppressWarnings(as.integer(sub("^.*e", "", s)))
  chiffres <- nchar(sub("^0+", "", gsub("[^0-9]", "", sub("e.*$", "", s))))
  s %in% TEXTES_SPECIAUX_DOUBLE | ((fixe | (expo & ((x <= -5L | x >= 17L) %in% TRUE))) & chiffres <= 17L)
}

# Lecture d'un double (ADR 0009, point 2.4 : mêmes valeurs au bit près). Un
# texte de 17 chiffres significatifs au plus désigne un seul double, mais
# as.numeric() (R_strtod) ne lit pas toujours ce double : certains décimaux
# acceptés par la forme de `%.17g` sont lus en un double voisin (ex.
# 0.001673229520730213 : 9ac77e84086a5b3f au lieu de 9bc77e84086a5b3f ;
# mesuré). Deux branches, selon la plateforme (`windows`) :
#  - hors Windows : preuve d'aller-retour. Le texte doit être égal à
#    sprintf("%.17g") de la valeur lue ; la bibliothèque C (glibc) arrondit
#    correctement (mesuré sous R 4.3.3 : 0 écart à l'arrondi correct de Python
#    sur 551 008 doubles tirés, et 0 texte relu en un autre double), donc un
#    texte ainsi reproduit est le seul texte de la valeur lue et as.numeric()
#    la lit sans erreur ; un texte lu de travers n'est pas reproduit : il est
#    refusé ;
#  - sous Windows (R 4.3.3 ucrt) : forme de `%.17g` seulement
#    (forme_double_17g()). Ce n'est pas une preuve d'aller-retour mais un
#    constat de mesure : as.numeric() relit au bit près les textes
#    correctement arrondis (0 erreur sur 300 000 tirés et sur les 42 952
#    textes des fichiers de la CI). La forme n'est pas comparée à sprintf :
#    sous Windows, sprintf n'arrondit pas toujours correctement le 17e chiffre
#    (36 694 écarts à l'arrondi correct de Python sur 551 008 doubles tirés,
#    dont 13 aux exposants décimaux de -5 à 5) et son texte ne se relit pas
#    toujours en le même double (5 sur 551 008, exposants au-delà de 266). Un
#    décimal hors de ces textes (ex. 0.001673229520730213) est accepté par la
#    forme et peut être lu de travers : les références sont produites par la
#    CI (Linux), jamais éditées à la main.
# Un dépassement (Inf) ou un sous-dépassement (0) du texte est refusé dans la
# branche Windows ; la branche stricte le refuse par la comparaison. `windows`
# et `formater` (sprintf("%.17g") d'une bibliothèque C simulée) ne servent
# qu'à tester chaque branche sur toute plateforme.
double_lu <- function(s, fichier, chemin, windows = .Platform$OS.type == "windows",
                      formater = function(v) sprintf("%.17g", v)) {
  v <- suppressWarnings(as.numeric(s))
  if (windows) {
    if (!all(forme_double_17g(s)))
      erreur_lecture(fichier, sprintf("%s : valeur hors de la forme de %%.17g (lecture sous Windows : forme seule, voir double_lu())", chemin))
    if (any(!s %in% TEXTES_SPECIAUX_DOUBLE & (!is.finite(v) | (v == 0 & !s %in% c("0", "-0")))))
      erreur_lecture(fichier, sprintf("%s : valeur hors de l'intervalle des doubles", chemin))
  } else if (!identical(formater(v), s)) {
    erreur_lecture(fichier, sprintf("%s : valeur non canonique pour le type double (différente de sprintf(\"%%.17g\") de la valeur lue)", chemin))
  }
  v
}

# Écriture canonique d'un vecteur de Date (ADR 0011, point 4 ; #19) pour le
# contrôle de lecture et les messages : %04d-%02d-%02d sur as.POSIXlt(), jetons
# NA et NaN. Ne passe pas par tablexp:::ecrire_valeurs() : la lecture et la
# comparaison s'exécutent sans installation de tablexp (comparer_references.R) ;
# c'est aussi une seconde écriture, indépendante de celle du moteur.
texte_dates <- function(v) {
  lt <- as.POSIXlt(structure(as.double(unclass(v)), class = "Date"))
  t <- sprintf("%04d-%02d-%02d", lt$year + 1900L, lt$mon + 1L, lt$mday)
  t[is.na(v)] <- "NA"; t[is.nan(unclass(v))] <- "NaN"
  t
}

# Domaine des dates [0001-01-01, 9999-12-31] (ADR 0011, point 4 ; #65), en
# jours depuis 1970-01-01 : mêmes bornes que dates_hors_domaine() du moteur
# (non appelée ici, comme texte_dates()). Hors domaine : refus à la lecture.
JOURS_DATES_REFERENCE <- c(-719162, 2932896)

valeurs_lues <- function(type, s, fichier, chemin) {
  canonique <- function(v, texte) {
    if (!identical(texte, s)) erreur_lecture(fichier, sprintf("%s : valeur non canonique pour le type %s", chemin, type))
    v
  }
  switch(type,
    double = double_lu(s, fichier, chemin),
    integer = { v <- suppressWarnings(as.integer(s)); canonique(v, ifelse(is.na(v), "NA", sprintf("%d", v))) },
    logical = { v <- c("TRUE" = TRUE, "FALSE" = FALSE, "NA" = NA)[s]
                if (anyNA(names(v))) erreur_lecture(fichier, sprintf("%s : logique invalide", chemin)); unname(v) },
    # Date : jetons NA et NaN lus tels quels (NaN en Date stockée NaN) ; forme
    # canonique (année sur quatre chiffres, ADR 0011, point 4 ; #19) contrôlée
    # par la réécriture de la valeur lue, texte_dates().
    Date = { u <- as.double(unclass(as.Date(ifelse(s %in% c("NA", "NaN"), NA_character_, s), format = "%Y-%m-%d")))
             u[s == "NaN"] <- NaN
             if (any(!is.na(u) & (u < JOURS_DATES_REFERENCE[1L] | u > JOURS_DATES_REFERENCE[2L])))
               erreur_lecture(fichier, sprintf("%s : date_hors_domaine : date hors du domaine [0001-01-01, 9999-12-31], sans écriture canonique", chemin))
             v <- structure(u, class = "Date")
             canonique(v, texte_dates(v)) },
    character = , factor = desechapper(s, fichier, chemin),
    erreur_lecture(fichier, sprintf("%s : type %s inconnu", chemin, type)))
}

lire_reference <- function(fichier) {
  o <- readBin(fichier, "raw", file.info(fichier)$size)
  if (!length(o)) erreur_lecture(fichier, "fichier vide")
  if (any(o == as.raw(13L))) erreur_lecture(fichier, "retour chariot (CR) présent")
  if (o[length(o)] != as.raw(10L)) erreur_lecture(fichier, "dernière ligne sans LF")
  texte <- rawToChar(o)
  Encoding(texte) <- "UTF-8"
  if (!validUTF8(texte)) erreur_lecture(fichier, "UTF-8 invalide")
  l <- strsplit(texte, "\n", fixed = TRUE, useBytes = TRUE)[[1L]]
  Encoding(l) <- "UTF-8"
  if (!identical(l[1L], paste0("# ", FORMAT_REFERENCE)))
    erreur_lecture(fichier, sprintf("première ligne « %s » au lieu de « # %s »", l[1L], FORMAT_REFERENCE))
  n_entete <- which(!startsWith(l, "#"))[1L] - 1L
  if (is.na(n_entete)) n_entete <- length(l)
  e <- sub("^# ", "", l[seq.int(2L, length.out = n_entete - 1L)])
  entete <- stats::setNames(sub("^.*? : ", "", e, perl = TRUE), sub(" : .*$", "", e, perl = TRUE))
  corps <- l[seq.int(n_entete + 1L, length.out = length(l) - n_entete)]
  champs <- lapply(strsplit(corps, "\t", fixed = TRUE, useBytes = TRUE), function(f) { Encoding(f) <- "UTF-8"; f })
  chemins <- vapply(champs, `[`, "", 1L)
  if (anyDuplicated(chemins)) erreur_lecture(fichier, sprintf("chemin en double : %s", chemins[duplicated(chemins)][1L]))
  types <- stats::setNames(vapply(champs, function(f) if (length(f) >= 2L) f[2L] else NA_character_, ""), chemins)
  valeurs <- stats::setNames(vector("list", length(champs)), chemins)
  for (i in seq_along(champs)) {
    f <- champs[[i]]
    if (length(f) < 3L || !types[[i]] %in% TYPES_REFERENCE)
      erreur_lecture(fichier, sprintf("ligne %d : chemin, type et longueur attendus", n_entete + i))
    n <- suppressWarnings(as.integer(f[3L]))
    if (is.na(n) || !identical(sprintf("%d", n), f[3L]) || length(f) - 3L != n)
      erreur_lecture(fichier, sprintf("%s : longueur %s pour %d valeur(s)", f[1L], f[3L], length(f) - 3L))
    if (types[[i]] == "NULL") {
      if (n != 0L) erreur_lecture(fichier, sprintf("%s : NULL de longueur %d", f[1L], n))
      next
    }
    valeurs[i] <- list(if (n) valeurs_lues(types[[i]], f[-(1:3)], fichier, f[1L]) else
      switch(types[[i]], double = numeric(0), integer = integer(0), logical = logical(0),
             Date = structure(numeric(0), class = "Date"), character(0)))
  }
  list(types = types, valeurs = valeurs, entete = entete)
}

# --- tolérances et comparaison (point 3) --------------------------------------

# Clés de `tolerances` qui classent `chemin`, de la plus longue à la plus
# courte (suffixes du chemin, segment par segment).
cles_de <- function(chemin, tolerances = TOLERANCES) {
  s <- strsplit(chemin, "/", fixed = TRUE)[[1L]]
  suffixes <- vapply(seq_along(s), function(k) paste(s[k:length(s)], collapse = "/"), "")
  suffixes[suffixes %in% names(tolerances)]
}
tolerance_de <- function(chemin, tolerances = TOLERANCES) {
  k <- cles_de(chemin, tolerances)
  if (!length(k)) return(list(cle = NA_character_, tol = NA_real_, autres = character(0)))
  list(cle = k[1L], tol = unname(tolerances[[k[1L]]]), autres = k[-1L])
}

texte_valeur <- function(v, type) {
  if (type == "double") return(sprintf("%.17g", v))
  if (type == "Date") return(texte_dates(v))
  if (type %in% c("character", "factor")) return(ifelse(is.na(v), "NA", sprintf("\"%s\"", encodeString(v))))
  ifelse(is.na(v), "NA", as.character(v))
}

# Paires élément par élément (seconde annotation, (c)) : identiques (au sens
# d'identical(), NA et NaN distingués), sinon jugées par la règle relative.
identiques_elements <- function(a, b) {
  if (is.double(a)) return((!is.na(a) & !is.na(b) & a == b) | (is.na(a) & is.na(b) & is.nan(a) == is.nan(b)))
  (is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)
}

# --- règle absolue : grammaire, couverture et échelle ((b) 2 à 5) --------------

# `cle` couvre `chemin` si elle en est un suffixe, segment par segment.
cle_couvre <- function(cle, chemin) chemin == cle | endsWith(chemin, paste0("/", cle))

# Égalités `colonne=valeur` séparées par `;` ((b) 2), découpées par
# strsplit(), jamais évaluées : vecteur nommé (colonne -> valeur), ou NULL si
# le texte sort de la grammaire (colonne : lettre puis lettres, chiffres ou
# `_` ; valeur non vide, sans `=` ni `;` ; colonne non répétée).
analyser_selection <- function(texte) {
  if (!is.character(texte) || length(texte) != 1L || is.na(texte) || !nzchar(texte)) return(NULL)
  morceaux <- strsplit(texte, ";", fixed = TRUE)[[1L]]
  if (!length(morceaux) || endsWith(texte, ";")) return(NULL)
  paires <- strsplit(morceaux, "=", fixed = TRUE)
  ok <- vapply(seq_along(morceaux), function(i)
    length(paires[[i]]) == 2L && !endsWith(morceaux[i], "=") &&
      grepl("^[A-Za-z][A-Za-z0-9_]*$", paires[[i]][1L]) && grepl("^[^=;]+$", paires[[i]][2L]), NA)
  if (!all(ok)) return(NULL)
  colonnes <- vapply(paires, `[`, "", 1L)
  if (anyDuplicated(colonnes)) return(NULL)
  stats::setNames(vapply(paires, `[`, "", 2L), colonnes)
}
nom_colonne_valide <- function(x) is.character(x) && length(x) == 1L && !is.na(x) && grepl("^[A-Za-z][A-Za-z0-9_]*$", x)

# Défauts de forme d'une table de déclarations (invariants (ii) à (iv) ; la
# couverture (v) et l'appartenance à TOLERANCES (i) sont contrôlées par la
# batterie, qui connaît les fichiers) ; character(0) si la table est conforme.
# `echelle_nulle` (logical, ni NA) : admission d'une échelle nulle, ligne par
# ligne, là où la valeur de référence est elle-même nulle (invariant (viii),
# annotation du 13/12/2026, B3 (a) ; #542).
defauts_forme_echelles <- function(echelles, classes = CLASSES_ABSOLUES) {
  colonnes <- c(cle = "character", selection = "character", echelle = "character", facteur = "double",
                classe = "character", echelle_nulle = "logical")
  if (!is.data.frame(echelles) || !identical(names(echelles), names(colonnes)) ||
      !identical(vapply(echelles, typeof, ""), colonnes))
    return("table : data.frame de colonnes cle, selection, echelle, classe (character), facteur (double) et echelle_nulle (logical) exigé, dans cet ordre")
  d <- character(0)
  for (i in seq_len(nrow(echelles))) {
    e <- echelles[i, ]; n <- sprintf("ligne %d (%s)", i, e$cle)
    if (is.na(e$cle) || !nzchar(e$cle)) d <- c(d, paste(n, ": cle vide"))
    if (is.na(e$echelle_nulle)) d <- c(d, paste(n, ": echelle_nulle manquante (viii)"))
    if (!(e$classe %in% names(classes))) d <- c(d, sprintf("%s : classe %s inconnue (ii)", n, e$classe))
    if (!is.finite(e$facteur) || e$facteur <= 0) d <- c(d, sprintf("%s : facteur %s non fini ou non strictement positif (iii)", n, format(e$facteur)))
    if (is.na(e$selection)) {
      if (!nom_colonne_valide(e$echelle)) d <- c(d, sprintf("%s : echelle %s : nom de colonne soeur attendu (iv)", n, e$echelle))
    } else {
      if (is.null(analyser_selection(e$selection))) d <- c(d, sprintf("%s : selection %s hors de la grammaire colonne=valeur;... (iv)", n, e$selection))
      if (is.null(analyser_selection(e$echelle))) d <- c(d, sprintf("%s : echelle %s hors de la grammaire colonne=valeur;... (iv)", n, e$echelle))
    }
  }
  doublons <- duplicated(paste(echelles$cle, ifelse(is.na(echelles$selection), "\001NA", echelles$selection), sep = "\002"))
  if (any(doublons)) d <- c(d, sprintf("couple (cle, selection) répété : %s (iv)", echelles$cle[doublons]))
  d
}

# Éléments d'un vecteur désignés par une sélection (vecteur nommé
# colonne -> valeur) sur les colonnes soeurs de `chemin` dans `reference` ;
# rend list(indices, raison) (raison NA si les colonnes sont admissibles).
designer <- function(sel, chemin, reference, n) {
  dossier <- dirname_chemin(chemin)
  masque <- rep(TRUE, n)
  for (col in names(sel)) {
    soeur <- joindre(dossier, col)
    if (!soeur %in% names(reference$types))
      return(list(indices = integer(0), raison = sprintf("colonne soeur %s absente de la référence", soeur)))
    if (!identical(reference$types[[soeur]], "character") || length(reference$valeurs[[soeur]]) != n)
      return(list(indices = integer(0), raison = sprintf("colonne soeur %s : character de longueur %d exigé", soeur, n)))
    v <- reference$valeurs[[soeur]]
    masque <- masque & !is.na(v) & v == enc2utf8(sel[[col]])
  }
  list(indices = which(masque), raison = NA_character_)
}

# Invariant (xi) sur le vecteur `a` (valeurs de référence de `chemin`, n
# éléments) : raison de la première violation, NA si aucune. `deviance` :
# FALSE pour residu_pearson (borne `facteur`), TRUE pour residu_deviance
# (borne `facteur` - 1). Colonnes soeurs attendus et evenements lues dans la
# référence ; absentes, d'un autre type que double ou integer, d'une autre
# longueur, ou non finies (attendus : non strictement positif) là où le
# résidu est fini : violation.
violation_facteur_cellule <- function(chemin, reference, a, n, facteur, deviance) {
  soeur <- function(col) {
    ch <- joindre(dirname_chemin(chemin), col)
    if (!ch %in% names(reference$types)) return(sprintf("colonne soeur %s absente de la référence (xi)", ch))
    if (!reference$types[[ch]] %in% c("double", "integer") || length(reference$valeurs[[ch]]) != n)
      return(sprintf("colonne soeur %s : double ou integer de longueur %d exigé (xi)", ch, n))
    as.double(reference$valeurs[[ch]])
  }
  A <- soeur(COLONNE_ATTENDUS_CELLULE); if (is.character(A)) return(A)
  D <- soeur(COLONNE_EVENEMENTS_CELLULE); if (is.character(D)) return(D)
  fin <- is.finite(a)
  if (any(fin & !is.finite(D)))
    return(sprintf("colonne soeur %s non finie pour un élément de résidu fini (xi)", COLONNE_EVENEMENTS_CELLULE))
  if (any(fin & !(is.finite(A) & A > 0)))
    return(sprintf("colonne soeur %s non finie ou non strictement positive pour un élément de résidu fini (xi)", COLONNE_ATTENDUS_CELLULE))
  F_ <- rep(NA_real_, n); i <- which(fin)
  if (deviance) {
    F_[i] <- ifelse(a[i] != 0, abs(A[i] - D[i]) / (A[i] * abs(a[i])), 1 / sqrt(A[i]))
    borne <- facteur - 1; nom <- "F_D"
  } else {
    F_[i] <- (D[i] + A[i]) / (2 * A[i]^1.5)
    borne <- facteur; nom <- "F_P"
  }
  v <- i[!(F_[i] <= borne)]
  if (!length(v)) return(NA_character_)
  k <- v[which.max(F_[v])]
  sprintf("facteur de cellule %s = %.6g au-delà de la borne %g (élément %d : D = %.17g, A = %.17g ; %d élément(s)) (xi)",
          nom, F_[k], borne, k, D[k], A[k], length(v))
}

# Couverture de `chemin` (double, n éléments) par les déclarations, lue du
# côté de la référence ((b) 3 et 5) : NULL si aucune ligne ne le couvre ;
# sinon list(couvert, S, facteur, tau, classe) par élément (NA hors
# couverture) et `invalide`, raisons des violations de (vii) à (xi) (vide si
# la déclaration est valide). Jamais de repli : une violation rend le vecteur
# entier invalide.
echelle_de <- function(chemin, reference, echelles = ECHELLES_ABSOLUES, classes = CLASSES_ABSOLUES) {
  lignes <- which(cle_couvre(echelles$cle, chemin))
  if (!length(lignes)) return(NULL)
  n <- length(reference$valeurs[[chemin]])
  a <- reference$valeurs[[chemin]]
  r <- list(couvert = rep(FALSE, n), S = rep(NA_real_, n), facteur = rep(NA_real_, n), tau = rep(NA_real_, n),
            classe = rep(NA_character_, n), invalide = character(0))
  invalide <- function(m) r$invalide <<- c(r$invalide, m)
  if (length(defauts_forme_echelles(echelles[lignes, , drop = FALSE], classes)))
    invalide("déclaration hors de la forme de (b) 2 (invariants (ii) à (iv))")
  else if (sum(is.na(echelles$selection[lignes])) > 1L || (anyNA(echelles$selection[lignes]) && length(lignes) > 1L))
    invalide("plusieurs déclarations couvrent le vecteur dont au moins une entière (selection NA)")
  if (length(r$invalide)) return(r)
  for (l in lignes) {
    e <- echelles[l, ]
    if (is.na(e$selection)) {
      soeur <- joindre(dirname_chemin(chemin), e$echelle)
      if (!soeur %in% names(reference$types)) { invalide(sprintf("échelle %s absente de la référence (vii)", soeur)); next }
      if (!reference$types[[soeur]] %in% c("double", "integer") || length(reference$valeurs[[soeur]]) != n) {
        invalide(sprintf("échelle %s : double ou integer de longueur %d exigé (vii)", soeur, n)); next
      }
      i <- seq_len(n); S <- as.double(reference$valeurs[[soeur]])
      etiquette <- soeur
    } else {
      d <- designer(analyser_selection(e$selection), chemin, reference, n)
      if (!is.na(d$raison)) { invalide(paste(d$raison, "(ix)")); next }
      if (length(d$indices) != 1L) {
        invalide(sprintf("sélection %s : %d élément(s) désigné(s) au lieu d'un seul (ix)", e$selection, length(d$indices))); next
      }
      j <- designer(analyser_selection(e$echelle), chemin, reference, n)
      if (!is.na(j$raison)) { invalide(paste(j$raison, "(ix)")); next }
      if (length(j$indices) != 1L || identical(j$indices, d$indices)) {
        invalide(sprintf("échelle %s : %d élément(s) désigné(s) au lieu d'un seul, distinct de la sélection (ix)",
                         e$echelle, length(j$indices))); next
      }
      i <- d$indices; S <- as.double(a[j$indices])
      etiquette <- sprintf("%s[%s]", chemin, e$echelle)
    }
    if (any(r$couvert[i])) { invalide(sprintf("élément couvert par deux déclarations (%s)", e$cle)); next }
    Si <- if (length(S) == 1L) rep(S, length(i)) else S[i]
    a_finie <- is.finite(a[i])
    # (viii) : S finie et strictement positive pour tout élément couvert de
    # valeur finie ; seule exception, une ligne qui déclare `echelle_nulle`
    # (annotation du 13/12/2026, B3 (a) ; #542) admet S = 0 (±0 confondus)
    # là où la valeur de référence est nulle (±0 confondus) ; la comparaison y
    # est alors exacte (|a - b| <= 0). S nulle ailleurs, négative ou non
    # finie : déclaration invalide, jamais de repli.
    nulle_admise <- isTRUE(e$echelle_nulle)
    mauvaise <- a_finie & !(is.finite(Si) & (Si > 0 | (nulle_admise & Si == 0)))
    if (any(mauvaise)) {
      invalide(sprintf("échelle %s non finie ou non strictement positive pour un élément couvert de valeur finie (viii)", etiquette)); next
    }
    if (any(a_finie & !is.na(Si) & Si == 0 & a[i] != 0)) {
      invalide(sprintf("échelle %s nulle sous une valeur de référence non nulle, y compris sur une ligne qui admet l'échelle nulle (viii)", etiquette)); next
    }
    if (cle_couvre(CLE_MOMENT_AGE, chemin)) {
      p <- reference$valeurs[[CHEMIN_PLAGE_LISSAGE]]
      if (!identical(reference$types[[CHEMIN_PLAGE_LISSAGE]], "double") || length(p) != 2L || !all(is.finite(p)) ||
          max(p) > AGE_MAXIMAL_MOMENT) {
        invalide(sprintf("%s : borne supérieure au plus %g exigée pour le facteur %g de %s (x)", CHEMIN_PLAGE_LISSAGE,
                         AGE_MAXIMAL_MOMENT, e$facteur, CLE_MOMENT_AGE)); next
      }
    }
    # Invariant (xi) (annotation du 29/11/2026, (d)) : facteurs de cellule des
    # résidus de Pearson et de déviance, bornes lues sur la ligne.
    pearson <- cle_couvre(CLE_RESIDU_PEARSON, chemin); deviance <- cle_couvre(CLE_RESIDU_DEVIANCE, chemin)
    if (pearson || deviance) {
      m <- violation_facteur_cellule(chemin, reference, a, n, e$facteur, deviance)
      if (!is.na(m)) { invalide(m); next }
    }
    r$couvert[i] <- TRUE; r$S[i] <- Si; r$facteur[i] <- e$facteur
    r$tau[i] <- classes[[e$classe]]; r$classe[i] <- e$classe
  }
  r
}

# --- régime de comparaison ((f) 3) --------------------------------------------

# Fonction pure : `plateforme` est identifiant_plateforme() de l'exécution
# (controle, defauts), `entete` celui du fichier de référence lu. Régime de
# constat si et seulement si (i) la plateforme d'exécution n'est pas la
# plateforme de référence (défauts non vides : prédicat de l'étape
# « Plateforme (mode strict) » de la CI), (ii) l'en-tête porte au moins une
# ligne `plateforme :` et (iii) ces lignes diffèrent de plateforme$controle ;
# toute indétermination vaut régime strict. Rend list(regime, raison, mixte) ;
# `mixte` : plateforme conforme et en-tête différent (bascule en cours,
# point 5.2), régime strict, mention imprimée.
regime_comparaison <- function(plateforme, entete) {
  strict <- function(raison, mixte = FALSE) list(regime = "strict", raison = raison, mixte = mixte)
  chaines <- function(x) is.character(x) && !anyNA(x)
  if (!is.list(plateforme) || !chaines(plateforme$controle) || !chaines(plateforme$defauts) ||
      !chaines(entete) || is.null(names(entete)))
    return(strict("indétermination (relevé de plateforme ou en-tête illisible)"))
  lignes <- unname(entete[names(entete) == "plateforme"])
  if (!length(plateforme$defauts)) {
    if (length(lignes) && !identical(lignes, plateforme$controle))
      return(strict("plateforme de référence, en-tête d'une autre plateforme (bascule en cours ?)", mixte = TRUE))
    return(strict("plateforme de référence"))
  }
  if (!length(lignes)) return(strict("en-tête sans ligne « plateforme : »"))
  if (identical(lignes, plateforme$controle)) return(strict("en-tête identique à la plateforme d'exécution"))
  list(regime = "constat", raison = "hors plateforme de référence, en-tête d'une autre plateforme", mixte = FALSE)
}

# Verrou en conditions réelles ((g) 3) : quand l'exécution se déclare sur
# l'image de référence (TABLEXP_IMAGE définie) ou sur la CI (GITHUB_ACTIONS
# vaut "true"), tout plan doit être en régime strict et aucun chemin de
# constat ne doit avoir été passé à sa comparaison. `regimes` : vecteur nommé
# (plan -> régime) ; `constats` : vecteur nommé (plan -> nombre de chemins de
# constat passés à la comparaison), vide par défaut. Rend TRUE, ou la raison
# (un échec, jamais une relaxation) ; NA si le verrou est sans objet (poste).
verrou_regimes <- function(regimes, constats = integer(0), image = Sys.getenv("TABLEXP_IMAGE", unset = NA),
                           github_actions = Sys.getenv("GITHUB_ACTIONS", unset = "")) {
  declare <- !is.na(image) || identical(github_actions, "true")
  if (!declare) return(NA)
  hors <- names(regimes)[regimes != "strict"]
  passes <- names(constats)[constats > 0L]
  if (length(hors) || length(passes))
    sprintf("exécution déclarée sur la plateforme de référence (TABLEXP_IMAGE définie, même vide, ou GITHUB_ACTIONS = true) et plan(s) hors régime strict : %s ; plan(s) dont la comparaison a reçu des chemins de constat : %s",
            if (length(hors)) paste(hors, collapse = ", ") else "aucun", if (length(passes)) paste(passes, collapse = ", ") else "aucun")
  else TRUE
}

comparer_references <- function(reference, obtenu, tolerances = TOLERANCES, echelles = ECHELLES_ABSOLUES,
                                constats = character(0)) {
  ch_r <- names(reference$types); ch_o <- names(obtenu$types)
  structure_ <- character(0)
  # Entrée, en premier (point 3.2).
  e_r <- if (CHEMIN_EMPREINTE_DONNEES %in% ch_r) reference$valeurs[[CHEMIN_EMPREINTE_DONNEES]] else NA_character_
  e_o <- if (CHEMIN_EMPREINTE_DONNEES %in% ch_o) obtenu$valeurs[[CHEMIN_EMPREINTE_DONNEES]] else NA_character_
  # Représentation canonique des deux côtés (NA si absente) : troisième cause
  # d'une entrée différente (annotation du 19/10/2026 (troisième), (f)).
  rep_de <- function(g) if (CHEMIN_REPRESENTATION %in% names(g$types) && length(g$valeurs[[CHEMIN_REPRESENTATION]]) == 1L)
    as.character(g$valeurs[[CHEMIN_REPRESENTATION]]) else NA_character_
  entree <- list(reference = e_r, obtenu = e_o, differente = !identical(e_r, e_o),
                 representation_reference = rep_de(reference), representation_obtenue = rep_de(obtenu))
  # Exigée des deux côtés (point 3.2) : son absence n'est jamais une égalité.
  for (cote in c("référence", "obtenu"))
    if (anyNA(if (cote == "obtenu") e_o else e_r))
      structure_ <- c(structure_, sprintf("%s : empreinte des données absente (%s)", CHEMIN_EMPREINTE_DONNEES, cote))
  for (c_ in setdiff(ch_r, ch_o)) structure_ <- c(structure_, sprintf("%s : manquant", c_))
  for (c_ in setdiff(ch_o, ch_r)) structure_ <- c(structure_, sprintf("%s : en trop", c_))
  communs <- ch_r[ch_r %in% ch_o]
  n <- length(communs)
  g <- data.frame(chemin = communs, type = character(n), longueur = integer(n), cle = NA_character_,
                  tolerance = NA_real_, n_differents = integer(n), ecart_relatif_max = NA_real_,
                  position = NA_integer_, avant = NA_character_, apres = NA_character_,
                  verdict = NA_character_, n_non_finis = integer(n), classe_absolue = NA_character_,
                  ecart_absolu_max = NA_real_, echelle = NA_real_, facteur = NA_real_, stringsAsFactors = FALSE)
  garde <- rep(TRUE, n)
  cm <- list(chemin = character(0), cle = character(0), classe = character(0), autres = character(0))
  invalides <- character(0)
  for (k in seq_len(n)) {
    c_ <- communs[k]
    t_r <- reference$types[[c_]]; t_o <- obtenu$types[[c_]]
    a <- reference$valeurs[[c_]]; b <- obtenu$valeurs[[c_]]
    if (!identical(t_r, t_o)) {
      structure_ <- c(structure_, sprintf("%s : type %s au lieu de %s", c_, t_o, t_r)); garde[k] <- FALSE; next
    }
    if (length(a) != length(b)) {
      structure_ <- c(structure_, sprintf("%s : longueur %d au lieu de %d", c_, length(b), length(a)))
      garde[k] <- FALSE; next
    }
    tol <- if (t_r == "double") tolerance_de(c_, tolerances) else list(cle = NA_character_, tol = 0, autres = character(0))
    if (length(tol$autres)) {
      cm$chemin <- c(cm$chemin, c_); cm$cle <- c(cm$cle, tol$cle)
      cm$classe <- c(cm$classe, nom_classe(tol$tol)); cm$autres <- c(cm$autres, paste(tol$autres, collapse = ", "))
    }
    # Règle absolue ((b) 3 et 5) : couverture et échelle lues côté référence,
    # invariants (vii) à (xi) contrôlés à chaque comparaison, même si le
    # vecteur est identique (propriétés du fichier commité).
    ech <- if (t_r == "double") echelle_de(c_, reference, echelles) else NULL
    invalide <- !is.null(ech) && length(ech$invalide)
    if (invalide) invalides <- c(invalides, paste0(c_, " : ", ech$invalide))
    couvert <- if (!is.null(ech) && !invalide) ech$couvert else rep(FALSE, length(a))
    if (any(couvert)) g$classe_absolue[k] <- paste(unique(ech$classe[couvert]), collapse = ", ")
    va <- if (t_r == "Date") unclass(a) else a; vb <- if (t_r == "Date") unclass(b) else b
    id <- if (t_r == "NULL") logical(0) else identiques_elements(va, vb)
    if (all(id) && !invalide) {
      g$type[k] <- t_r; g$longueur[k] <- length(a); g$cle[k] <- tol$cle; g$tolerance[k] <- tol$tol
      g$ecart_relatif_max[k] <- if (t_r == "double") 0 else NA_real_
      if (any(couvert)) g$ecart_absolu_max[k] <- 0
      g$verdict[k] <- if (t_r == "double" && is.na(tol$tol)) "sans tolérance déclarée" else "identique"
      next
    }
    non_fini <- if (t_r == "double") !is.finite(va) | !is.finite(vb) else is.na(va) | is.na(vb)
    pos_nf <- which(!id & non_fini)
    if (length(pos_nf)) {
      i <- pos_nf[1L]
      structure_ <- c(structure_, sprintf("%s : position des valeurs non finies ou manquantes différente (%d élément(s) ; élément %d : %s au lieu de %s)",
                                          c_, length(pos_nf), i, texte_valeur(b[i], t_r), texte_valeur(a[i], t_r)))
    }
    diff <- which(!id & !non_fini)
    sans_tol <- t_r == "double" && is.na(tol$tol)
    # Éléments couverts : |a - b| <= tau x facteur x S_i, quels que soient les
    # signes et la présence d'un zéro ; la classe relative n'est jamais un
    # repli. Éléments non couverts : règle relative 3.3, inchangée.
    # S = 0 (ligne qui admet l'échelle nulle, sous une référence nulle) :
    # |a - b| / 0 = Inf dès que a != b, donc « écart » ; a = b (±0
    # confondus) est déjà « identique » ci-dessus.
    dc <- diff[couvert[diff]]; dr <- diff[!couvert[diff]]
    rel <- if (t_r == "double" && length(dr))
      abs(va[dr] - vb[dr]) / pmax(abs(va[dr]), abs(vb[dr])) else numeric(0)
    meme_signe <- if (length(dr) && t_r == "double") sign(va[dr]) == sign(vb[dr]) & va[dr] != 0 & vb[dr] != 0 else logical(0)
    norm <- if (length(dc)) abs(va[dc] - vb[dc]) / (ech$facteur[dc] * ech$S[dc]) else numeric(0)
    hors_r <- if (t_r != "double" || sans_tol) rep(TRUE, length(dr)) else !(meme_signe & rel <= tol$tol)
    hors_c <- if (sans_tol) rep(TRUE, length(dc)) else !(norm <= ech$tau[dc])
    # Position imprimée : sans élément couvert, celle de l'écart relatif
    # maximal (règle inchangée) ; sinon, l'élément le plus défavorable,
    # rapporté à sa propre borne.
    j <- if (!length(dc)) {
      if (length(rel)) dr[which.max(rel)] else if (length(dr)) dr[1L] else if (length(pos_nf)) pos_nf[1L] else NA_integer_
    } else {
      rapport <- c(if (length(dr)) rel / if (sans_tol || t_r != "double") NA_real_ else tol$tol, norm / ech$tau[dc])
      rapport[is.na(rapport)] <- Inf
      c(dr, dc)[which.max(rapport)]
    }
    g$type[k] <- t_r; g$longueur[k] <- length(a); g$cle[k] <- tol$cle; g$tolerance[k] <- tol$tol
    g$n_differents[k] <- length(diff) + length(pos_nf)
    g$n_non_finis[k] <- length(pos_nf)
    g$ecart_relatif_max[k] <- if (length(rel)) max(rel) else if (t_r == "double") 0 else NA_real_
    if (any(couvert)) {
      g$ecart_absolu_max[k] <- if (length(norm)) max(norm) else 0
      m <- if (length(dc)) dc[which.max(norm)] else which(couvert)[1L]
      g$echelle[k] <- ech$S[m]; g$facteur[k] <- ech$facteur[m]
    }
    g$position[k] <- j
    if (!is.na(j)) { g$avant[k] <- texte_valeur(a[j], t_r); g$apres[k] <- texte_valeur(b[j], t_r) }
    g$verdict[k] <- if (sans_tol) "sans tolérance déclarée"
                    else if (invalide) VERDICT_ECHELLE_INVALIDE
                    else if (length(pos_nf) || any(hors_r) || any(hors_c)) "écart"
                    else if (length(diff)) "sous tolérance" else "identique"
  }
  g <- g[garde, , drop = FALSE]
  rownames(g) <- NULL
  # Constat hors plateforme de référence ((f) 4) : en régime de constat
  # (`constats` non vide, chemins du plan passés par la batterie seule), un
  # vecteur double déclaré en « écart » par des paires de valeurs finies est
  # requalifié, en dernier, si au moins un double de etapes/lissage/resultat/
  # n'est pas identique dans la même comparaison (condition de cause). Jamais
  # pour un écart structurel (absent de `g` ou position des non-finis), une
  # entrée différente, un double sans tolérance, une déclaration d'échelle
  # invalide ou un autre type.
  if (length(constats) && !entree$differente && !anyNA(c(e_r, e_o))) {
    # Cause établie par une différence de valeur (au moins un élément
    # différent), non par le verdict : un double du lissage identique mais
    # « sans tolérance déclarée » ou « déclaration d'échelle invalide » ne la
    # remplit pas (constat mineur 1 de l'audit léger de l'étape (1) de B39).
    cause <- any(g$type == "double" & startsWith(g$chemin, PREFIXE_CAUSE_CONSTAT) & g$n_differents > 0L)
    if (cause) {
      requalifie <- g$chemin %in% constats & g$type == "double" & g$verdict == "écart" & g$n_non_finis == 0L
      g$verdict[requalifie] <- VERDICT_CONSTAT
    }
  }
  cm <- as.data.frame(cm, stringsAsFactors = FALSE)
  sans <- g$chemin[g$verdict == "sans tolérance déclarée"]
  ok <- !entree$differente && !anyNA(c(e_r, e_o)) && !length(structure_) &&
    all(g$verdict %in% c("identique", "sous tolérance", VERDICT_CONSTAT))
  list(ok = ok, entree = entree, structure = structure_, grandeurs = g, sans_tolerance = sans,
       cles_multiples = cm, echelles_invalides = invalides, constats = constats)
}

# Doubles de `grandeurs` qu'aucune clé ne classe (règle de complétude,
# point 3.4) ; appliquée aussi à la production.
doubles_sans_tolerance <- function(grandeurs, tolerances = TOLERANCES) {
  d <- names(grandeurs$types)[grandeurs$types == "double"]
  d[vapply(d, function(c_) is.na(tolerance_de(c_, tolerances)$tol), NA)]
}

# Impression du point 3.5 ; rend les lignes (character).
imprimer_comparaison <- function(r, titre = "") {
  g <- r$grandeurs
  out <- if (nzchar(titre)) titre else character(0)
  out <- c(out, if (r$entree$differente)
    c(sprintf("  ENTRÉE DIFFÉRENTE : empreinte des données %s (référence) contre %s (obtenu)",
              r$entree$reference, r$entree$obtenu),
      "  entrée différente : écarts non interprétables comme un tableau avant / après ;",
      "  causes possibles : le simulateur a changé pour cette graine (ADR 0009, point 4.2), ou la plateforme a produit un tirage différent (ADR 0008, hypothèse sur la libm)",
      if (!is.na(r$entree$representation_reference) && !is.na(r$entree$representation_obtenue) &&
          !identical(r$entree$representation_reference, r$entree$representation_obtenue))
        sprintf("  ou la représentation canonique a changé (%s : « %s » (référence) contre « %s » (obtenu)) ; une entrée inchangée se prouve par la garde 3.2 de tests/test_reproductibilite.R",
                CHEMIN_REPRESENTATION, r$entree$representation_reference, r$entree$representation_obtenue))
    else sprintf("  Entrée : empreinte des données identique (%s)", r$entree$reference))
  # Régime de la comparaison ((g) 1) : strict sauf si la batterie a passé
  # des chemins de constat (régime de constat, (f) 5).
  n_constats <- sum(g$verdict == VERDICT_CONSTAT)
  out <- c(out, if (length(r$constats))
    sprintf("  Régime de la comparaison : constat hors plateforme de référence (%d chemin(s) déclaré(s) pour ce plan, ADR 0009, annotation du 26/11/2026, (f))", length(r$constats))
    else "  Régime de la comparaison : strict")
  out <- c(out, sprintf("  Bilan : %d grandeur(s) comparée(s) ; %d identique(s) au bit près ; %d à écart non nul sous tolérance ; %d en écart ; %d sans tolérance déclarée ; %d écart(s) structurel(s) ; %d constat(s) hors plateforme de référence ; %d déclaration(s) d'échelle invalide(s)",
                        nrow(g), sum(g$verdict == "identique"), sum(g$verdict == "sous tolérance"),
                        sum(g$verdict == "écart"), sum(g$verdict == "sans tolérance déclarée"), length(r$structure),
                        n_constats, sum(g$verdict == VERDICT_ECHELLE_INVALIDE)))
  if (n_constats)
    out <- c(out, sprintf("  NON JUGÉ hors plateforme de référence sur %d chemin(s) : le critère de non-régression est celui de la CI", n_constats))
  d <- g[g$type == "double" & !is.na(g$tolerance), , drop = FALSE]
  for (k in names(CLASSES_TOLERANCE)) {
    x <- d$ecart_relatif_max[d$tolerance == CLASSES_TOLERANCE[[k]]]
    out <- c(out, sprintf("  Écart relatif maximal, classe %-6s : %.3g (%d grandeur(s) double)", k,
                          if (length(x)) max(x) else 0, length(x)))
  }
  # Une ligne par classe absolue, toujours imprimée, même nulle ((g) 1) :
  # maximum de |a - b| / (facteur x S) sur les éléments couverts.
  for (k in names(CLASSES_ABSOLUES)) {
    x <- g$ecart_absolu_max[!is.na(g$classe_absolue) & g$classe_absolue == k]
    out <- c(out, sprintf("  Écart rapporté à facteur x échelle maximal, classe %-9s : %.3g (%d grandeur(s) double)", k,
                          if (length(x)) max(x) else 0, length(x)))
  }
  if (length(r$structure)) out <- c(out, paste0("  STRUCTURE : ", r$structure))
  for (m in r$echelles_invalides) out <- c(out, paste0("  DÉCLARATION D'ÉCHELLE INVALIDE : ", m))
  for (c_ in r$sans_tolerance) out <- c(out, sprintf("  grandeur sans tolérance déclarée : %s", c_))
  if (nrow(r$cles_multiples))
    out <- c(out, sprintf("  clé retenue : %s -> %s (classe %s ; aussi : %s)", r$cles_multiples$chemin,
                          r$cles_multiples$cle, r$cles_multiples$classe, r$cles_multiples$autres))
  e <- g[g$n_differents > 0L, , drop = FALSE]
  # Une grandeur jugée par la règle absolue l'indique, avec S, facteur et sa
  # classe ((g) 1) ; son écart relatif porte sur ses seuls éléments non
  # couverts.
  absolue <- ifelse(is.na(e$classe_absolue) | is.na(e$ecart_absolu_max), "",
                    sprintf(" | règle absolue : |a - b| / (facteur x S) max %.3g, S = %.17g, facteur = %.17g, classe %s",
                            e$ecart_absolu_max, e$echelle, e$facteur, e$classe_absolue))
  if (nrow(e))
    out <- c(out, "  Grandeurs à écart non nul (chemin | longueur | éléments différents | écart relatif max | position | avant | après | tolérance | verdict) :",
             sprintf("    %s | %d | %d | %s | %d | %s | %s | %s | %s%s", e$chemin, e$longueur, e$n_differents,
                     ifelse(is.na(e$ecart_relatif_max), "-", sprintf("%.3g", e$ecart_relatif_max)), e$position,
                     e$avant, e$apres, ifelse(is.na(e$tolerance), "aucune", nom_classe(e$tolerance)), e$verdict, absolue))
  c(out, sprintf("  Verdict : %s", if (r$ok) "OK" else "ECHEC"))
}

# Fichiers <id>.tsv de `dossier` sans plan de référence, de construction ou de
# suivi (point 3.7).
references_orphelines <- function(dossier, plans = tous_plans_reference()) {
  f <- list.files(dossier, pattern = "\\.tsv$")
  f[!sub("\\.tsv$", "", f) %in% names(plans)]
}

# Identifiant de plateforme (ADR 0008, point 5) : lignes contrôlées par
# tests/controles/plateforme.R, et lignes consignées sans contrôle.
identifiant_plateforme <- function(racine) {
  env <- new.env()
  charger_utf8(file.path(racine, "tests", "controles", "plateforme.R"), env)
  r <- env$relever_plateforme()
  list(controle = trimws(env$lignes_identifiant(r)), consigne = trimws(env$lignes_consignees()),
       defauts = env$defauts_plateforme(r))
}

# --- règles des modes du workflow (point 5.2) ----------------------------------

# Rend NA si le plan est admis dans ce mode, sinon la raison du refus.
# vise : plan dans --plans ; present : fichier commité ; reussie :
# comparaison au fichier commité réussie (FALSE s'il est absent).
regle_mode <- function(mode, vise, present, reussie) {
  if (mode == "releve") return(NA_character_)
  if (mode == "bascule") return(if (present) NA_character_ else "fichier commité absent")
  if (vise && mode == "creation")
    return(if (!present) NA_character_ else "un fichier commité existe déjà (une création ne modifie pas une référence)")
  if (vise && mode == "regeneration")
    return(if (present) NA_character_ else "fichier commité absent (c'est une création)")
  if (!present) return("fichier commité absent")
  if (!reussie) return("comparaison en écart")
  NA_character_
}

# Bascule : les en-têtes commités portent un même identifiant de plateforme,
# différent de celui de l'exécution. Rend NA si c'est le cas, sinon la raison.
controle_bascule <- function(plateformes_commises, courante) {
  u <- unique(plateformes_commises)
  if (length(u) != 1L || !length(u[[1L]]))
    return("identifiants de plateforme des en-têtes commités absents ou différents entre eux")
  if (identical(u[[1L]], courante))
    return("l'identifiant de plateforme de l'exécution est celui des en-têtes commités (ce n'est pas une bascule)")
  NA_character_
}

# Forme comparable d'un chemin, par le texte seul (aucun accès au système de
# fichiers) : absolu (relatif à `courant`), séparateur « / », sans « . », « .. »
# ni « / » final (`reduire = FALSE` conserve les « .. » : le texte est alors
# résolu par le système avant toute réduction, voir sortie_interdite()).
# `windows` : « \ » est un séparateur, un chemin absolu est `X:/...`,
# `//serveur/partage/...` (UNC, préfixes `\\?\` et `\\?\UNC\` compris) ou
# `/...` (lecteur du répertoire courant), `X:rel` est relatif au répertoire
# courant du lecteur X (ramené à `courant` si c'est le lecteur courant), et la
# casse est ignorée (lettre de lecteur comprise).
forme_chemin <- function(p, courant, windows = .Platform$OS.type == "windows", reduire = TRUE) {
  prefixe <- ""
  if (windows) {
    p <- gsub("\\", "/", p, fixed = TRUE); courant <- gsub("\\", "/", courant, fixed = TRUE)
    p <- sub("^//[?.]/", "", sub("^//[?.]/UNC/", "//", p))
    lecteur <- function(x) if (grepl("^[A-Za-z]:", x)) toupper(substr(x, 1L, 2L)) else ""
    if (grepl("^[A-Za-z]:([^/]|$)", p)) {
      base <- if (identical(lecteur(p), lecteur(courant))) courant else substr(p, 1L, 2L)
      p <- paste0(base, "/", substring(p, 3L))
    } else if (grepl("^/([^/]|$)", p)) {
      p <- paste0(lecteur(courant), p)
    } else if (!grepl("^(//|[A-Za-z]:/)", p)) {
      p <- paste0(courant, "/", p)
    }
    if (startsWith(p, "//")) { prefixe <- "/"; p <- substring(p, 2L) }
    else if (grepl("^[A-Za-z]:", p)) { prefixe <- substr(p, 1L, 2L); p <- substring(p, 3L) }
    p <- tolower(p); prefixe <- tolower(prefixe)
  } else if (!startsWith(p, "/")) p <- paste0(courant, "/", p)
  pile <- character(0)
  for (seg in strsplit(p, "/", fixed = TRUE)[[1L]]) {
    if (!nzchar(seg) || identical(seg, ".")) next
    if (reduire && identical(seg, "..")) pile <- pile[-length(pile)] else pile <- c(pile, seg)
  }
  paste0(prefixe, "/", paste(pile, collapse = "/"))
}

# Le dossier de sortie est-il tests/reference/ ou l'un de ses sous-dossiers ?
# Refusé si l'une des deux formes l'indique : la forme du texte (portable :
# séparateurs, lecteur, casse, UNC) et celle que résout le système de fichiers
# pour la partie existante (liens, noms courts), seulement si `windows` est
# la plateforme de l'hôte et `resoudre` vrai. `courant`, `windows` et
# `resoudre = FALSE` ne servent qu'à tester, par le texte seul et sur
# n'importe quelle plateforme, les formes de chemin d'une autre.
sortie_interdite <- function(sortie, commis, courant = getwd(), windows = .Platform$OS.type == "windows",
                             resoudre = TRUE) {
  dedans <- function(s, c_) identical(s, c_) || startsWith(s, paste0(c_, "/"))
  texte <- function(p) forme_chemin(p, courant, windows)
  # Ancêtre existant du texte BRUT (« .. » non réduits : sous POSIX, `<lien>/..`
  # est le parent de la cible du lien, pas celui du lien), résolu par le système ;
  # le reste du chemin lui est rattaché puis réduit.
  resolu <- function(p) {
    t <- forme_chemin(p, courant, windows, reduire = FALSE); reste <- character(0)
    while (!file.exists(t) && !identical(dirname(t), t)) { reste <- c(basename(t), reste); t <- dirname(t) }
    forme_chemin(file.path(normalizePath(t, winslash = "/", mustWork = FALSE), paste(reste, collapse = "/")), courant, windows)
  }
  dedans(texte(sortie), texte(commis)) ||
    (resoudre && identical(windows, .Platform$OS.type == "windows") && dedans(resolu(sortie), resolu(commis)))
}

# En-tête d'une référence (point 2.2), construit ici pour que ses clés non
# ASCII soient des littéraux marqués UTF-8.
entete_reference <- function(p, plateforme, x, ci, mode, date_utc) {
  c(identifiant = p$identifiant, description = p$description,
    stats::setNames(plateforme$controle, rep("plateforme", length(plateforme$controle))),
    stats::setNames(plateforme$consigne, rep("plateforme consignée", length(plateforme$consigne))),
    stats::setNames(unlist(x$fiche$versions), paste0("fiche$versions/", names(x$fiche$versions))),
    stats::setNames(unlist(x$fiche$plateforme), paste0("fiche$plateforme/", names(x$fiche$plateforme))),
    # Valeurs réelles des deux empreintes comparées par jeton, hors
    # comparaison (ADR 0009, annotation du 20/10/2026, seconde, (d) ; #67).
    stats::setNames(vapply(c("resultat", "code"), function(n) {
      v <- x$fiche$empreintes[[n]]
      if (is.character(v) && length(v) == 1L && !is.na(v)) v else "NA"
    }, ""), paste0("fiche$empreintes/", c("resultat", "code"))),
    # Mêmes empreintes de la construction suivie, dans une fiche de suivi (#661).
    if (is.list(x$fiche$construction_suivie))
      stats::setNames(vapply(c("resultat", "code"), function(n) as.character(x$fiche$construction_suivie$empreintes[[n]]), ""),
                      paste0("fiche$construction_suivie$empreintes/", c("resultat", "code"))),
    commit = ci$commit, execution = ci$execution, adresse = ci$adresse, mode = mode,
    date = date_utc,
    # Clé en chaîne, jamais en étiquette de c() : une étiquette est un symbole,
    # traduit en natif par parse() (« donn<U+00E9>es » en locale C, mesuré).
    stats::setNames(x$fiche$empreintes$donnees, "empreinte des données"))
}

# Lignes de texte en octets UTF-8, une par ligne, LF final (ecarts.txt).
octets_texte <- function(lignes) unlist(lapply(lignes, function(l) c(charToRaw(l), as.raw(10L))), use.names = FALSE)
