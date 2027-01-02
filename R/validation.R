# -----------------------------------------------------------------------------
#  R/validation.R : module `validation`, statistiques de validation d'une table
#  de référence prise telle quelle (p = 0) (issue #4 ; spécification
#  d'actuary-approfondi décidée, M217 ; avis de forme (0''), M242 à M248 ;
#  six points d'actuary-approfondi, M253 à M258 ; ADR 0015, point 7 et
#  seconde annotation du 06/11/2026 ; ADR 0007 et ADR 0012, secondes
#  annotations du 06/11/2026) ou de la table positionnée de la construction
#  (p = 1 par segment, relation `positionnee` ; #167, spécification
#  d'actuary-approfondi, § 8, M289 ; avis de forme (0''), F3, F5, F9, M292) ;
#  étape `homogeneite`, test d'homogénéité entre segments (#168 ; avis de
#  forme (0''), F10, F11) ; étape `coherence_regularite`, cohérence des taux
#  et régularité de la table construite (#144 ; ADR 0017, point 13) ; étape
#  `comparaison`, comparaison de la table finale à des tables de comparaison
#  (E2.17 ; #524 ; ADR 0023)
#
#  - controler_tranches_age(), controler_replications() : forme des tranches
#    d'âge et du nombre de réplications, sous le module de l'étape appelante
#    (`validation` ou `homogeneite`) ;
#  - controler_parametres_validation() : paramètres de l'étape (clé de table,
#    relation table / observations, plage d'âges, tranches, niveau,
#    réplications) ; appelée par valider_plan() seule (#82) ;
#    controler_relation_table() : forme et domaine du gouvernant
#    relation_table (#224), appelée par valider_plan() avant la présence des
#    paramètres conditionnels et par controler_parametres_validation() ;
#  - regrouper_cellules() : groupes de cellules sur lesquels X2 et G2 de
#    Monte-Carlo sont formés (#667 ; ADR 0015, annotation du 01/01/2027, (b)) ;
#  - statistiques_test() : statistiques des tests de Monte-Carlo (X2, G2,
#    leurs formes regroupées, signes, runs, Wilcoxon) sur une matrice de décès
#    (une colonne par jeu) : observé et répliques passent par la même fonction ;
#  - loi_runs(), wilcoxon_rangs(), probabilite_hors(),
#    probabilite_hors_binomiale() : briques exactes et asymptotiques ;
#  - cotes_signes(), loi_runs_sequence(), lois_runs_attendus(),
#    moments_lois_runs() : loi des suites calculée sur les attendus de chaque
#    cellule, après ajustement (#650) ; convoluer_lois_runs(), convolution
#    commune à cette loi et à loi_runs() ;
#  - statuts_validation() : statuts des grandeurs selon la relation
#    (STATUTS_VALIDATION_PAR_ETAT_DE, STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE,
#    STATUTS_VALIDATION_LISSEE_PAR_ETAT_DE), puis selon etat_de (#403) ;
#  - replications_poisson() et replications_multinomiales() (sous
#    sous_graine()), pvaleur_monte_carlo() ;
#  - support_binomiale(), binomiale_elaguee(), cout_convolution_binomiales(),
#    loi_somme_binomiales() : loi d'une somme de binomiales indépendantes
#    (convolution sur les supports, brique partagée avec #168, F3 ; aucune
#    allocation proportionnelle à n, #350) ;
#  - p_somme_binomiales_normale() : p-valeurs asymptotiques de cette somme
#    (approximation normale, correction de continuité ; #178) ;
#  - statistiques_validation() : S1 à S12 sur les cellules (cœur partagé avec
#    #69 et le suivi d'expérience, tests_suivi(), #660 ; ADR 0015, point 7.5) ;
#  - sous_groupes_validation(), sous_groupes_positionnee(),
#    segments_complets(), regroupements_validation() : S5 par regroupement ;
#  - statistiques_validation_ponderee(), sous_groupes_sans_tests() : grandeurs en
#    décomptes gardées sous une pondération par les montants ;
#    rapports_montants(), bornes_sous_groupe() : rapports D^w / A^w et leurs
#    intervalles ; statuts_validation_montants() : leurs statuts (ADR 0027, point
#    13.3 ; #633) ;
#  - calculer_validation() : fonction d'étape `validation` ;
#  - controler_parametres_homogeneite() : paramètres de l'étape
#    `homogeneite` ; appelée par valider_plan() seule ;
#  - somme_par(), score_homogeneite(), p_exacte_homogeneite() : tests du
#    score conditionnels aux décès de chaque strate (U, V, ddl, statistique
#    des répliques), p-valeur exacte à deux groupes ;
#  - calculer_homogeneite() : fonction d'étape `homogeneite` (#168) ;
#  - controler_parametres_coherence_regularite() : paramètres de l'étape
#    `coherence_regularite` ; appelée par valider_plan() seule ;
#    controler_entrees_coherence_regularite() : contrôle d'entrée de chaque
#    table de référence évaluée, appelé par controler_entrees() ;
#  - calculer_coherence_regularite() : fonction d'étape
#    `coherence_regularite` (#144) ;
#  - classe_motifs(), classer_lignes_exclues() : classes des motifs et des
#    lignes exclues (mesurable, non calculable faute de clé, non mesurable),
#    seule source des ensembles S (#69) ;
#  - retrait_contrefactuel() : événements et exposition retirés par
#    différence contrefactuelle (former_observations(),
#    evaluer_motifs(lignes_tete), calculer_exposition()) ;
#  - smr_comparateur_1(), smr_comparateur_2() : SMR des lignes exclues ;
#  - calculer_importance_exclusions() : fonction d'étape
#    `importance_exclusions` (#69) ;
#  - controler_gouvernants_comparaison(), controler_parametres_comparaison() :
#    gouvernants des cellules et paramètres de l'étape `comparaison`, appelés
#    par valider_plan() seule ; controler_entrees_comparaison() : contrôle
#    d'entrée des tables de comparaison et des décalages, appelé par
#    controler_entrees() ; cellules_comparaison(), cellules_domaines(),
#    serie_table(), series_comparaison() : cellules déclarées et suites des
#    q_x de comparaison (décalées par qx_decales(), module donnees) ;
#    fermeture déclarée d'une table de comparaison (#529 ; ADR 0024, point
#    8 ; M917) : controler_methode_fermeture_comparaison(),
#    controler_lignes_fermeture_comparaison() (plan, valider_plan() seule),
#    controler_fermetures_comparaison() (entrée), suites_fermees_comparaison()
#    (fermer_suite_qx(), module fermeture), vues_fermees_comparaison(),
#    series_fermees_comparaison(), element_fermetures_comparaison() ;
#    agreger_etats_ordre() : état de l'ordre d'un ensemble d'états ;
#    calculer_comparaison() : fonction d'étape `comparaison` (#524 ; ADR
#    0023), facteurs et espérances de vie par facteur_rente() (module
#    fermeture) ;
#  - controler_parametres_suivi(), table_suivie_reference(),
#    table_suivie_construction(), controler_cles_suivies(),
#    controler_contenu_suivi(), etats_cellules_suivi(), lignes_suivi(), intervalles_suivi(),
#    structure_suivi(), lignes_exclues_suivi(), ages_suivi(), tests_suivi(),
#    avertissements_suivi(), calculer_suivi() : suivi d'expérience (E2.18 ;
#    #658 à #660 ; ADR 0029), appelés par l'orchestration de suivre_experience().
#
#  Notations (M217) : D = evenements ; E^c = exposition_centrale ; q~ = q_x
#  de la table ; mu~ = -log1p(-q~) ; A = E^c mu~ (A = 0 si E^c = 0, même pour
#  q~ = 1) ; C+ = {A > 0}, cellules retenues, lu sur cet A = E^c mu~ de la
#  table passée à attendus_cellules() (référence sous `positionnee`, table
#  lissée sous `lissee`) ; sous `positionnee`, jamais sur l'attendu
#  positionné A_c défini plus bas (sous brass et glm_reference, A_c
#  (attendus_positionnes) peut valoir 0 en double sur C+ par
#  sous-dépassement, #597) ; r = D - A ; mu^ = D / E^c (taux_poisson(),
#  module brut) ; alpha = 1 - niveau. H0 (i) : D_c ~ Poisson(A_c)
#  indépendants ; exacte avec E^c fixe, asymptotique
#  sous le modèle de survie. p, nombre de paramètres estimés sur ces
#  données : 0 (`independante`) ;
#  `ajustee_hors_outil` : p non établi, aucune grandeur
#  sous H0 produite, aucun tirage (M254) ; `positionnee` : table positionnée
#  de l'étape `positionnement` de la même construction ; sous la méthode
#  smr, A_c = theta^_s E^c mu~_c (force de la référence multipliée par
#  theta^_s, jamais relue dans table_positionnee$qx), p = 1 par segment
#  positionné, ddl = n - S, lois sous H0 prises conditionnellement aux décès
#  O_s de chaque segment (D_c | O_s ~ Bin(O_s, pi_c), pi_c = A_c / A_s ;
#  multinomiale (O_s ; pi_c) pour les réplications), libres de theta ; sous
#  les méthodes brass (#588) et glm_reference (#589), A_c = E^c mu^_c lu
#  dans la colonne attendus_positionnes du positionnement, p = 2 ou 3 par
#  segment (lu du positionnement), ddl = n - p S, aucune loi exacte : p asymptotiques de
#  X2 et G2 (khi-deux à n - p S), p des suites, attendus tenus pour connus,
#  aucune p des signes ni de Wilcoxon (#650), aucun tirage ; `lissee` (#224 ; ADR 0017,
#  points 1.5, 5 et 10.2) : table lissée de l'étape `lissage` de la même
#  construction, reçue en valeur (table construite), A_c = E^c mu_c, mu_c =
#  -ln(1 - g_c), ddl = n - somme des leviers des cellules retenues (= n -
#  somme des nu_s, degrés de liberté effectifs du lissage, quand toute
#  cellule pondérée est retenue ; non entier), aucune loi exacte : p asymptotiques de X2 et G2 et
#  p des suites (attendus tenus pour connus) seules produites, au statut
#  d'approximation non établie, et aucune si ce ddl est inférieur à
#  DDL_MIN_TESTS_LISSAGE (#241) ; aucun tirage. Aucun verdict, aucun seuil (M217,
#  Q4). Formules sans attribution d'auteur (M200).
#  controler_entrees_validation(), apparier_table(), attendus_cellules() et
#  smr_poisson() sont dans R/positionnement.R (#167, F1) ;
#  CONVENTIONS_VALIDATION et controler_plage_ages() dans R/exposition.R,
#  valeurs_entieres_double() dans R/outils.R (ADR 0017, point 10.1).
#  Ce module n'appelle que `outils` (dont sous_graine(), par
#  replications_poisson() et replications_multinomiales() ;
#  valeurs_entieres_double()), `donnees` (liste_guillemets() ; pour #69 :
#  former_observations(), evaluer_motifs(), MOTIFS_TETE, MODALITES_CAUSE ; pour #144 :
#  citer(), MODALITES_SEXE, SEXES_TABLE),
#  `exposition` (calculer_exposition(), #69 ; controler_plage_ages() ;
#  grille_plage(), relation lissee, #224 ; agreger_montants(),
#  controler_sommes_montants(), controler_rapports_montants(),
#  refuser_montants_hors_plage() et identite_montants(), #633), `lissage`
#  (somme_differences_carrees(), #144 ; ADR 0017, point 10.3), `brut`
#  (taux_poisson() ; taux_poisson_pondere(), loi_gamma_montants() et les textes de
#  statut des montants, #633) et `positionnement` (controler_cle_table(),
#  apparier_table(), attendus_cellules(), smr_poisson() ;
#  former_cellules_montants() et STATUTS_SMR_PONDERE, #633) ; le
#  niveau est contrôlé ici sous le code niveau_invalide de `brut` (M253)
#  (ADR 0007, point 2.1 et seconde annotation du 06/11/2026, (d)). Les
#  arêtes vers donnees::table_reference relevées par graphe_modules.R sont
#  des homonymies de l'argument `table_reference` (clé de la table).
# -----------------------------------------------------------------------------

# Relation entre la table et les observations (ADR 0015, point 7.1 ; M237,
# M253 ; #167, F5, M289 ; #224, ADR 0017, point 5.1) -> nombre de paramètres
# estimés sur ces données : 0 (table prise telle quelle), NA (non établi,
# ddl_non_etabli) ; sous `positionnee` (table positionnée de la
# construction), NA signifie « lu du positionnement » (#588 ; avis de forme
# (0'') de B65, G3, P2) : p par segment positionné, lu dans
# etapes$positionnement$parametres$parametres_estimes (1 sous smr, 2 sous
# brass, 3 sous glm_reference), ddl = n - p S ; sous `lissee` (table lissée de la
# construction), NA signifie « non entier, lu par segment » (degrés de
# liberté effectifs nu_s de l'étape lissage, ddl = n - somme des leviers
# des cellules retenues) : le
# sens du NA est porté par le nom de la relation, sur lequel branchent tous
# les switch du module (erreur de programmation par défaut).
RELATIONS_TABLE <- c(independante = 0L, ajustee_hors_outil = NA_integer_, positionnee = NA_integer_, lissee = NA_integer_)
# Effectif maximal de la loi exacte de Wilcoxon par psignrank() (M256) :
# finie jusqu'à n = 1038 sur l'hôte de mesure, hypothèse non mesurée ailleurs.
N_MAX_WILCOXON_EXACT <- 1000
# Nombre maximal de résidus non nuls (somme sur les séquences) pour la loi
# exacte des suites par convolution (M2 de l'audit de #4) : au-delà, p exacte
# NA (effectif_au_dela_n_max), asymptotique et Monte-Carlo produites ; choix
# technique validé par actuary. Elle ne borne que la convolution, donc
# runs/p_exacte : après ajustement (#650), les lois par séquence sont toujours
# calculées, leur coût étant borné par AGE_ABERRANT (130 cellules au plus par
# séquence).
N_MAX_RUNS_EXACT <- 10000
# Attendus au moins réunis dans chaque groupe de cellules sur lequel X2 et G2 de
# Monte-Carlo sont formés (regrouper_cellules() ; #667 ; M1331, M1332).
# Convention de méthode, choisie sur des constats de simulation du projet, sans
# source ; ni paramètre du plan, ni tolérance numérique. Restituée dans
# `parametres` de l'étape `validation` et du suivi.
SEUIL_ATTENDUS_REGROUPEMENT <- 10
# Tolérance relative de la comparaison à ce seuil (#667) : sous positionnee après smr,
# les attendus d'un segment totalisent O_s, entier ; un total de 10 tomberait sinon
# d'un côté ou de l'autre du seuil selon l'arrondi. Tolérance numérique, non restituée.
TOLERANCE_SEUIL_REGROUPEMENT <- 1e-10
# Relation lissee (#241 ; M1259 ; ADR 0017, annotation du 28/12/2026) : ddl
# total (n - somme des leviers retenus) sous lequel, strictement, aucune p
# des cinq tests n'est produite (contraint_par_lissage). Convention de
# méthode, non une tolérance numérique ; citée par sa valeur dans les
# statuts, absente de `parametres`.
DDL_MIN_TESTS_LISSAGE <- 1
# Tolérance relative d'un résidu nul (M1 de l'audit de #4) : r = D - A est nul
# si |r| <= TOLERANCE_RESIDU_NUL x A (signe_residu()) ; un seul ensemble de
# zéros pour les signes, les suites et Wilcoxon, observé et répliques.
TOLERANCE_RESIDU_NUL <- 1e-10
# Nombre maximal d'éléments d'un bloc de réplications (cellules x
# réplications) : les réplications sont tirées par blocs de colonnes, à la
# suite, sous une seule graine (jamais par cellules) ; le découpage ne change
# aucun tirage (mesuré par le test J5).
ELEMENTS_BLOC_REPLICATIONS <- 2^22
# Nombre maximal de produits de la convolution directe de
# loi_somme_binomiales() (relation positionnee, sous-groupes de plusieurs
# segments ; F3, M185 ; audit A2) : coût calculé avant la convolution par
# cout_convolution_binomiales() ; au-delà, p-valeurs exactes NA, p-valeurs
# asymptotiques par p_somme_binomiales_normale() (convolution_au_dela_n_max ;
# #178). Le coût se calcule sur les longueurs des supports
# (support_binomiale(), sans former dbinom(0:n) ; #350) ; une binomiale
# seule n'a aucun produit et se calcule sur son support : 1 775 728 éléments
# au plus à n = .Machine$integer.max (garde du total des événements), en p =
# 0,5, sur 164 valeurs de p de 1e-12 à 1 - 1e-12 ; dbinom sur ce support en
# 0,11 s (mesuré le 23/11/2026, même hôte). Mesures (hôte cloud Linux, R
# 4.3.3, 07/11/2026 ; débit d'environ 1,1 à 1,4e8 produits/s) :
#   segments x n_s, pi                        produits        durée
#   2 x 50 000, 0,5                           73 599 241      0,61 s
#   3 x (20 000, 30 000, 10 000), (0,2 ; 0,7 ; 0,4)
#                                             64 905 001      0,52 s
#   2 x 100 000, 0,5                          147 452 449     1,28 s
#   8 x 12 500, 0,5                           507 804 829     3,79 s
N_MAX_PRODUITS_CONVOLUTION <- 1e8
# Identité de la note de méthode (M244 ; spécification, § 1), dans
# etapes$validation$parametres$reference_methode.
REFERENCE_METHODE_VALIDATION <- texte_moteur(paste(
  "note II1291-14 v1.4, « Critères de validation : aspects méthodologiques », fichier II1291-14_v1.4.pdf",
  "(jeu ISFA), SHA-256 1c653faf3f13e0d626cb7e7929eb46974cf773ccf65a12c7630b6bf51baba301 ;",
  "référence de place, statistiques sous leur forme usuelle, écarts",
  "documentés"))
# Parenthèse d'unité des hypothèses nulles de la validation (#361 ; #403,
# spécification d'actuary-approfondi, commentaire 7405982842, § 2, et avis
# de forme F403 (e)), écrite une fois, par porteur de l'état de départ :
# "tete" (texte de #361) ou "contrat" (contrats d'une même tête supposés
# indépendants). Renvoi à la colonne statut, sans la mention de
# mention_independance() (R/brut.R) : non dérivée d'elle.
parenthese_unite_validation <- function(etat_de)
  switch(etat_de,
         tete = paste("(sous l'unité contrat, les décès sont sur-dispersés : sens de l'erreur propre à chaque",
                      "grandeur, colonne statut de etapes/validation/resultat/statistiques)"),
         contrat = paste("(sous l'unité contrat, les contrats d'une même tête sont supposés indépendants : sens de",
                         "l'erreur en cas de dépendance propre à chaque grandeur, colonne statut de",
                         "etapes/validation/resultat/statistiques)"),
         stop("parenthese_unite_validation() : etat_de inconnu (erreur de programmation).", call. = FALSE))
# Hypothèse nulle (M217, § 1), dans les paramètres de l'étape ; un jeu par
# porteur de l'état de départ (jeux_par_etat_de(), R/brut.R ; #403, F403
# (c)), choisi dans calculer_validation().
HYPOTHESE_VALIDATION_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) texte_moteur(paste(
  "H0 (i) : D_c ~ Poisson(A_c) indépendants, A_c = E^c_c mu~_c, mu~_c = -ln(1 - q~_c) ; exacte avec E^c tenue",
  "pour fixe, asymptotique sous le modèle de survie (E^c aléatoire) ; unités d'observation indépendantes",
  parenthese_unite_validation(etat_de), "; cellule [x, x+1) de la convention dernier_anniversaire.")))
# Hypothèse nulle sous la relation positionnee (spécification de #167, § 8) ;
# même règle.
HYPOTHESE_VALIDATION_POSITIONNEE_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) texte_moteur(paste(
  "H0 (i) : D_c ~ Poisson(theta_s A~_c) indépendants, A~_c = E^c_c mu~_c, mu~_c = -ln(1 - q~_c), theta_s inconnu,",
  "un par segment, estimé par theta^_s = O_s / A~_s (étape positionnement) ; attendus de la table positionnée",
  "A_c = theta^_s A~_c ; conditionnellement à O_s, statistique exhaustive de theta_s, (D_c) suit la loi",
  "multinomiale (O_s ; pi_c), pi_c = A~_c / A~_s (= A_c / A_s), libre de theta_s ; exacte avec E^c tenue pour fixe,",
  "asymptotique sous le modèle de survie (E^c aléatoire) ; unités d'observation indépendantes",
  parenthese_unite_validation(etat_de), "; cellule [x, x+1) de la convention dernier_anniversaire.")))
# Hypothèse nulle sous la relation positionnee et une méthode ajustée par
# maximum de vraisemblance (brass, #588 ; avis de forme (0'') de B65, G3,
# G5) : aucune loi exacte. Texte commun aux méthodes 2 et 3, sans mot de la
# transition (identique sous les deux porteurs) ; recopié dans R/rapport.R
# (validation_h0_positionnee_ajustee), égalité gardée par
# tests/unitaires/test_positionnement_brass.R.
# Le texte du rapport est celui-ci sans la parenthèse d'unité
# (parenthese_unite_validation(), précédée d'une espace), que le rapport
# remplace par sa mention d'unité.
HYPOTHESE_VALIDATION_POSITIONNEE_AJUSTEE_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) texte_moteur(paste(
  "H0 : D_c ~ Poisson(E^c_c mu_c) indépendants, mu_c de la forme du positionnement",
  "(etapes/positionnement/parametres/methode), p paramètres inconnus par segment",
  "(etapes/positionnement/parametres/parametres_estimes) estimés par maximum de vraisemblance sur ces mêmes",
  "cellules ; A_c = E^c_c mu^_c (colonne taux_positionne de etapes/positionnement/resultat/cellules) ; aucune loi",
  "exacte ; X2 et G2 : loi du khi-deux à n - p S degrés de liberté, asymptotique ; suites : attendus tenus pour",
  "connus d'avance, niveau non établi ; signes et Wilcoxon : aucune p ; unités d'observation indépendantes",
  parenthese_unite_validation(etat_de), "; cellule [x, x+1) de la convention dernier_anniversaire.")))
# Hypothèse nulle sous la relation lissee (#224, spécification de forme,
# § 2) : aucune loi exacte. Un jeu par porteur de l'état de départ
# (jeux_par_etat_de(), R/brut.R), qui ne diffère que par le vocabulaire des
# événements (vocabulaire_transition(), R/brut.R ; #460).
HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) texte_moteur(paste(
  "Aucune loi exacte sous hypothèse nulle : A_c = E^c_c mu_c, mu_c = -ln(1 - g_c), g_c taux de la table lissée de",
  "cette construction, ajustée sur ces", vocabulaire_transition("pluriel", etat_de = etat_de),
  "(nu_s degrés de liberté effectifs par segment) ; seules sont produites",
  "les p asymptotiques de X2 et G2 à n - somme des leviers des cellules retenues degrés de liberté (= n - somme des",
  "nu_s en arithmétique exacte, quand toute cellule pondérée par le lissage est retenue) et les p des suites, attendus",
  "tenus pour connus d'avance, au statut d'approximation non établie ; aucune p des signes ni de Wilcoxon ; aucune p",
  "n'est produite si n - somme des leviers des cellules retenues <", DDL_MIN_TESTS_LISSAGE, "(état contraint_par_lissage) ;",
  "unités d'observation indépendantes ; cellule [x, x+1) de la convention dernier_anniversaire.")))

# États d'une cellule (M253, point 1), lus sur A = E^c mu~ de la table
# passée à attendus_cellules() (référence sous positionnee, table lissée sous
# lissee) ; sous positionnee, jamais sur l'attendu positionné A_c : retenue
# (A > 0, dans C+) ;
# sans_exposition (E^c = 0, D = 0) ; taux_table_nul (A = 0 avec E^c > 0, D =
# 0) ; evenement_sans_exposition (E^c = 0, D > 0) ; evenement_sous_taux_nul
# (A = 0 avec E^c > 0, D > 0). A = 0 avec E^c > 0 : q~ = 0 seulement ; un
# produit E^c mu~ nul (ou infini) en double à q~ > 0 sort de PLAGE_ATTENDUS
# et est refusé (attendus_hors_plage, attendus_cellules(), #360). Sous un
# positionnement ajusté (brass, glm_reference), une cellule retenue peut
# avoir un attendu positionné A_c (attendus_positionnes) nul en double
# (sous-dépassement ; #597, A1).
ETATS_CELLULE_VALIDATION <- c("retenue", "sans_exposition", "taux_table_nul", "evenement_sans_exposition",
                              "evenement_sous_taux_nul")
# États d'une grandeur (valeur NA hors `produite`).
# contraint_par_positionnement : grandeur sous H0 du SMR global sous la
# relation positionnee (SMR = 1 par construction, non produite), et toute
# grandeur de test sous positionnee quand ddl = n - S = 0 (une cellule
# retenue par segment : D_c = O_s, loi conditionnelle dégénérée ; audit A1) ; de
# même, sous smr, espérance de X2 regroupé, p et erreurs de Monte-Carlo de X2 et de G2
# quand chaque segment tient dans un seul groupe de cellules (D_g = A_g ; #667).
# Sous la relation lissee (#224) : contraint_par_lissage (bornes, p et
# racine cubique du SMR, table ajustée sur ces décès ; p asymptotiques de X2
# et G2, p des signes, des suites et de Wilcoxon et grandeurs dont elles
# dérivent, quand n - somme des leviers retenus < 1,
# DDL_MIN_TESTS_LISSAGE, #241) ; non_etabli_sous_lissage (espérances sous
# H0 (hors signes/esperance_positifs_h0), variance_h0, intervalles de fluctuation, p et erreurs de Monte-Carlo :
# A_c dépend des décès, aucun tirage ; p des signes et de Wilcoxon et
# grandeurs dont elles dérivent, #650).
# Sous la relation positionnee et une méthode ajustée (brass, #588 ; avis
# de forme (0'') de B65, G3) : non_etabli_sous_positionnement (mêmes
# grandeurs que non_etabli_sous_lissage ; grandeurs sous H0 du SMR global
# sous brass, lien non canonique) ; contraint_par_positionnement l'emporte
# quand ddl = n - p S = 0, et pour les grandeurs sous H0 du SMR global sous
# glm_reference (#589 : O = A à la convergence près, lien canonique).
# Sous une pondération par les montants (#633) : non_calcule_sous_ponderation,
# toute grandeur en décomptes hors du SMR (sous positionnee, hors du nombre
# d'événements).
ETATS_GRANDEUR_VALIDATION <- c("produite", "ddl_non_etabli", "aucune_cellule_retenue", "aucun_residu_non_nul",
                               "variance_nulle", "ex_aequo", "effectif_au_dela_n_max", "aucun_deces",
                               "variance_observee_nulle", "contraint_par_positionnement", "contraint_par_lissage",
                               "non_etabli_sous_lissage", "non_etabli_sous_positionnement",
                               "non_calcule_sous_ponderation")
# États d'une ligne de resultat$sous_groupes : produite ; ddl_non_etabli
# (ajustee_hors_outil) ; aucune_cellule_retenue ; sous la relation
# positionnee : contraint_par_positionnement (regroupement segment, et tout
# sous-groupe qui contient, pour chaque segment qu'il touche, toutes les
# cellules retenues de ce segment : O_b déterministe sachant les O_s ; SMR
# descriptif, bornes et p-valeurs NA ; C1), bornes_non_definies (sous-groupe
# de plusieurs segments : p-valeurs produites, bornes NA),
# convolution_au_dela_n_max (sous-groupe de plusieurs segments, coût de la
# convolution au-delà de N_MAX_PRODUITS_CONVOLUTION : p-valeurs exactes et
# bornes NA, p-valeurs asymptotiques produites à la place des exactes ;
# #178). Sous la relation lissee (#224) : SMR descriptif, bornes et
# p-valeurs NA ; contraint_par_lissage (regroupement segment, et tout
# sous-groupe qui contient, pour chaque segment qu'il touche, toutes les
# cellules retenues de ce segment), non_etabli_sous_lissage (autres
# sous-groupes). Sous la relation positionnee et la méthode brass (#588,
# G3) : SMR descriptif, bornes et p-valeurs NA, non_etabli_sous_positionnement
# pour tout sous-groupe à cellule retenue (regroupement segment compris).
# Sous la méthode glm_reference (#589) : contraint_par_positionnement pour
# le regroupement segment et tout sous-groupe dont chaque segment touché est
# entier dans le groupe ou saturé (règle C1), non_etabli_sous_positionnement
# pour les autres.
# Les colonnes p_*_asymptotique sont NA dans tout autre état.
# Sous une pondération par les montants (#633) : tests_non_calcules_sous_ponderation
# (independante : SMR et bornes produits, p-valeurs NA),
# non_calcule_sous_ponderation (positionnee : nombre d'événements seul). Les deux
# tables en montants, rapport_oa_pondere et sous_groupes_ponderes, n'emploient que
# produite, ddl_non_etabli, aucune_cellule_retenue, contraint_par_positionnement et
# bornes_non_definies (rapports_montants()).
ETATS_SOUS_GROUPES_VALIDATION <- c("produite", "ddl_non_etabli", "aucune_cellule_retenue",
                                   "contraint_par_positionnement", "bornes_non_definies", "convolution_au_dela_n_max",
                                   "contraint_par_lissage", "non_etabli_sous_lissage", "non_etabli_sous_positionnement",
                                   "non_calcule_sous_ponderation", "tests_non_calcules_sous_ponderation")

# Phrases des statuts des p asymptotiques sur attendus faibles (#179, #200),
# posées une fois pour STATUTS_VALIDATION_PAR_ETAT_DE et
# STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE :
# petits (réserve sur les attendus A_c petits), fin_x2 (niveau réel de la p
# de X2), g2 (espérance de la contribution d'une cellule à G2) ; puis, pour les p
# de Monte-Carlo (#667), regroupement (règle de regrouper_cellules()) et survie
# (niveau sous le modèle de survie), survie_esperance (espérance de X2 regroupé sous
# ce modèle), limite_wilcoxon et limite_signes (p restées
# cellule par cellule) ; enfin ajustee_x2 et ajustee_g2, limites des
# p asymptotiques des relations ajustées (lissee, positionnee après brass ou
# glm_reference ; spécification du 01/01/2027, § 16.4). Chaînes non
# marquées, comme leurs copies d'origine : le texte_moteur() de chaque table
# les marque après le paste (même parcours d'octets sous la locale C, #50).
PHRASES_ATTENDUS_FAIBLES <- list(
  petits = "approximation non garantie quand des attendus A_c sont petits",
  fin_x2 = paste("le niveau réel du test fondé sur cette p n'est pas établi en général et dépasse le niveau nominal",
                 "dans les constats de simulation du projet ; seule p_monte_carlo, calculée sur des cellules",
                 "regroupées, a un niveau garanti sous H0 (i), E^c tenue pour fixe"),
  g2 = paste("l'espérance de la contribution d'une cellule est inférieure à 1 pour A_c inférieur à 0,49 environ et",
             "supérieure à 1 au-delà (maximum voisin de 1,16), par sommation des probabilités (approximation",
             "numérique) : la p asymptotique est trop grande ou trop petite selon la répartition des A_c ; seule",
             "p_monte_carlo, calculée sur des cellules regroupées, a un niveau garanti sous H0 (i), E^c tenue pour",
             "fixe"),
  regroupement = paste("cellules retenues réunies, dans chaque séquence, de l'âge le plus élevé au plus bas, jusqu'à",
                       SEUIL_ATTENDUS_REGROUPEMENT, "attendus au moins par groupe",
                       "(etapes/validation/parametres/seuil_attendus_regroupement) ; les séquences dont le total est",
                       "inférieur sont réunies entières ; un reste rejoint un groupe déjà formé ; un seul groupe, sous",
                       "ce seuil, si le total général lui est inférieur ; seuil choisi sur des constats de simulation du",
                       "projet, sans source"),
  survie = paste("sous le modèle de survie, un événement interrompt l'exposition et réduit l'attendu auquel il est",
                 "comparé : le niveau n'y est pas un résultat établi ; le regroupement le ramène près de alpha dans les",
                 "constats de simulation du projet"),
  survie_esperance = paste("approximation sous le modèle de survie, où un événement interrompt l'exposition et réduit l'attendu",
                           "auquel il est comparé"),
  limite_wilcoxon = paste("calculée cellule par cellule : sous le modèle de survie, elle est trop souvent petite quand",
                          "beaucoup de cellules ont des attendus A_c très faibles, où un événement interrompt l'exposition",
                          "(constat de simulation du projet)"),
  limite_signes = paste("calculée cellule par cellule : sous le modèle de survie, son niveau dépasse un peu alpha quand",
                        "presque toutes les cellules ont des attendus A_c très faibles (constat de simulation du projet)"),
  ajustee_x2 = paste("constats de simulation du projet : quand des attendus A_c sont très faibles, cette p est souvent",
                     "trop petite pour une table juste, et le test voit mal une table fausse"),
  ajustee_g2 = paste("constats de simulation du projet : quand beaucoup d'attendus A_c sont très faibles, cette p est",
                     "trop grande et le test ne signale presque plus rien, que la table soit juste ou fausse ; quand les",
                     "cellules les plus âgées ne comptent que quelques unités d'observation, elle est un peu trop",
                     "souvent petite pour une table juste"))
# Statuts des signes, des suites et de Wilcoxon après ajustement (#650 ; M1334 à
# M1336 ; spécification du 01/01/2027, § 9.4, variante P6 (a)), posés une fois
# pour `lissee` et pour `positionnee` après brass ou glm_reference : aucune p des
# signes ni de Wilcoxon (l'état de la relation est ajouté en fin de texte),
# suites jugées sur les attendus de chaque cellule (lois_runs_attendus()).
# Chaînes non marquées, comme PHRASES_ATTENDUS_FAIBLES.
STATUTS_TESTS_AJUSTES <- list(
  esperance_positifs = paste("descriptif : somme sur C+ de P(X_c - A_c > 1e-10 A_c), X_c de loi de Poisson de moyenne A_c,",
                             "attendus tenus pour connus ; à comparer à positifs ; très inférieure à la moitié des cellules",
                             "quand beaucoup d'attendus sont faibles"),
  signes = paste("non produite : la table est ajustée sur ces observations ; la loi « une chance sur deux » rejette une",
                 "table juste quand des attendus sont très faibles, et la loi calculée sur les attendus ne rejette presque",
                 "jamais, que la table soit juste ou non (constats de simulation du projet) ; lire positifs et",
                 "esperance_positifs_h0, et le test des suites ; état"),
  runs_moments = paste("moments de la loi de runs/p_exacte, somme sur les séquences : résultat exact pour des attendus",
                       "connus d'avance, approximation ici, la table étant ajustée sur ces observations"),
  runs_asymptotique = paste("asymptotique pour des attendus connus d'avance : (R - esperance) / sqrt(variance), loi normale",
                            "centrée réduite, queue inférieure ; approximation ici, la table étant ajustée sur ces",
                            "observations ; état variance_nulle (NA) quand R est certain"),
  runs_exacte = paste("P(R <= r), conditionnellement à (n+, n-) par séquence, signes indépendants de probabilité",
                      "P(X_c > A_c), X_c de loi de Poisson de moyenne A_c : loi exacte pour des attendus connus d'avance",
                      "(récurrence sur les cellules, convolution par séquence, arithmétique flottante) ; elle redonne la loi",
                      "des ordres équiprobables quand ces probabilités sont égales ; approximation ici, la table étant",
                      "ajustée sur ces observations : niveau non établi, inférieur à alpha dans les constats de simulation",
                      "du projet ; peu puissante, et presque sans puissance quand l'ajustement est souple ; produite si la",
                      "somme des n est au plus N_MAX_RUNS_EXACT"),
  wilcoxon = paste("non produite : la table est ajustée sur ces observations ; l'hypothèse de différences symétriques",
                   "rejette une table juste quand des attendus sont très faibles, et le test ne rejette presque jamais sinon",
                   "(constats de simulation du projet) ; état"))

# Statuts (E2.20) des grandeurs de resultat$statistiques, une ligne par
# (statistique, grandeur), dans l'ordre du tableau ; sous_h0 : grandeur
# définie par H0 (p-valeur, intervalle, espérance ou variance sous H0,
# statistique standardisée, ddl), ou qui ne sert qu'à une p de Monte-Carlo
# (nombre de groupes, statistiques regroupées, #667), non produite sous
# `ajustee_hors_outil` (M254) ; les lignes `sous_groupes` décrivent resultat$sous_groupes.
# Textes marqués UTF-8 (texte_moteur(), comme STATUTS_POSITIONNEMENT_PAR_ETAT_DE).
# Mention d'indépendance des unités (#159), règle anti-doublon : la mention
# (mention_independance(), nature déclarée à chaque ligne, #330) s'ajoute
# ligne par ligne ci-dessous, en fin de statut des seules lignes qui
# affirment une loi (intervalle, p-valeur, loi de référence, espérance ou
# variance sous H0, niveau de Monte-Carlo ; sous_groupes : avant la relation
# ajustee_hors_outil), jamais dans les fragments exact_h0, mc ou chi2 ; les fragments collés par completer() (nc
# de STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE) et STATUTS_TESTS_AJUSTES ne
# contiennent jamais le marqueur « unités d'observation indépendantes » ;
# une table dérivée qui remplace une ligne de loi écrit sa propre mention.
# Pas de mention sur les estimations ponctuelles, décomptes, descriptifs,
# ddl, erreurs de Monte-Carlo ni sur les tests sous leurs hypothèses propres
# (signes, suites, Wilcoxon). Un jeu par porteur de l'état de départ
# (jeux_par_etat_de(), R/brut.R ; #403, F403 (c)), lu par selon_etat_de().
STATUTS_VALIDATION_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) {
  desc <- "descriptif : calcul direct sur les cellules retenues (C+), valeur en arithmétique flottante"
  exact_h0 <- paste("exact sous H0 (i), E^c tenue pour fixe ; asymptotique sous le modèle de survie ;",
                    "fonctions de répartition de Poisson (ppois), approximation numérique")
  chi2 <- "asymptotique : loi du khi-deux à n - p degrés de liberté (A_c -> infini dans chaque cellule retenue), p = 0"
  # Attendus faibles (#179 ; spécification (0'), M359, M360) : avertissement
  # sans seuil, chiffré par khi2_pearson/variance_h0 ; phrases posées une
  # fois (PHRASES_ATTENDUS_FAIBLES), communes aux deux tables de statuts.
  petits <- PHRASES_ATTENDUS_FAIBLES$petits
  fin_x2 <- PHRASES_ATTENDUS_FAIBLES$fin_x2
  g2 <- PHRASES_ATTENDUS_FAIBLES$g2
  # mc : p de Monte-Carlo des signes, des suites et de Wilcoxon, cellule par
  # cellule ; mc_regroupe : celles de X2 et G2, sur des cellules regroupées (#667).
  mc <- paste("niveau exact sous H0 (i), E^c tenue pour fixe : P_H0(p_MC <= alpha) <= alpha ; e est l'erreur due",
              "au nombre fini de réplications, distincte de l'erreur d'estimation")
  regroupement <- PHRASES_ATTENDUS_FAIBLES$regroupement
  survie <- PHRASES_ATTENDUS_FAIBLES$survie
  mc_regroupe <- paste("p de statistique_regroupee ; niveau exact sous H0 (i), E^c tenue pour fixe : P_H0(p_MC <= alpha)",
                       "<= alpha, le regroupement ne dépendant que des A_c ;", survie, "; e est l'erreur due au nombre",
                       "fini de réplications, distincte de l'erreur d'estimation ; queue supérieure ;",
                       mention_independance("tests", etat_de = etat_de))
  e_mc <- paste("erreur de Monte-Carlo e = sqrt(B p_MC (1 - p_MC)) / (B + 1), due au nombre fini de",
                "réplications, distincte de l'erreur d'estimation")
  e_mc_centrale <- paste("erreur de Monte-Carlo e = sqrt(B p_MC (2 - p_MC)) / (B + 1), écart type approché d'une p qui est",
                         "le double d'une proportion, due au nombre fini de réplications, distincte de l'erreur",
                         "d'estimation ; surestimée quand p_MC est voisine de 1")
  # Relation ajustee_hors_outil des p-valeurs de sous-groupe (#178, #200) :
  # fragment commun à sous_groupes/p_valeurs et p_valeurs_asymptotiques.
  ajustee_p <- paste("relation ajustee_hors_outil : non produites, nombre p de paramètres estimés non établi,",
                     "aucune p-valeur du sous-groupe (ddl_non_etabli) ; colonnes NA")
  # Limites écrites, non corrigées (#667 ; M1319, M1335).
  limite_wilcoxon <- PHRASES_ATTENDUS_FAIBLES$limite_wilcoxon
  limite_signes <- PHRASES_ATTENDUS_FAIBLES$limite_signes
  signes_h <- "P(r_c > 0) = 1/2 par cellule, ce qui n'est pas H0 (i)"
  runs_h <- paste("conditionnellement à (n+, n-) par séquence, sous l'hypothèse que tous les ordres des signes",
                  "sont équiprobables, ce qui n'est pas H0 (i)")
  zero <- "; zéro : |D - A| <= 1e-10 A"
  wilc_h <- "différences indépendantes et symétriques autour de 0, ce qui n'est pas H0 (i)"
  un_signe <- paste("état variance_nulle (NA) quand la variance conditionnelle de R est nulle : R est alors certain",
                    "(chaque séquence n'a qu'un signe, ou un résidu de chaque signe), p_exacte vaut 1")
  l <- list(
    c("residus", "au_dela_2", "FALSE", "descriptif : nombre de cellules retenues où |D - A| / sqrt(A) > 2"),
    c("residus", "esperance_au_dela_2", "TRUE", paste(exact_h0, "; somme sur C+ de P(|D_c - A_c| > 2 sqrt(A_c)) ;",
                                                           mention_independance("valeur_h0", etat_de = etat_de))),
    c("residus", "au_dela_3", "FALSE", "descriptif : nombre de cellules retenues où |D - A| / sqrt(A) > 3"),
    c("residus", "esperance_au_dela_3", "TRUE", paste(exact_h0, "; somme sur C+ de P(|D_c - A_c| > 3 sqrt(A_c)) ;",
                                                           mention_independance("valeur_h0", etat_de = etat_de))),
    c("khi2_pearson", "statistique", "FALSE",
      paste("descriptif : X2 = somme sur C+ de (D - A)^2 / A, cellule par cellule ; un seul événement dans une",
            "cellule d'attendu A_c très faible peut en faire l'essentiel")),
    c("khi2_pearson", "ddl", "TRUE", "n - p : n cellules retenues, p paramètres estimés sur ces données (0)"),
    c("khi2_pearson", "variance_h0", "TRUE",
      paste("exact sous H0 (i), E^c tenue pour fixe ; asymptotique sous le modèle de survie : Var(X2) = somme sur C+",
            "de (2 + 1/A_c) (moments de Poisson d'ordre 4), à comparer à 2 (n - p), variance de la loi de référence",
            "de khi2_pearson/p_asymptotique (les espérances sont égales) ; arithmétique flottante ;",
            mention_independance("variance", "Var(X2)", etat_de = etat_de))),
    c("khi2_pearson", "p_asymptotique", "TRUE",
      paste(chi2, "; queue supérieure ;", petits, ": sous H0 (i), E^c tenue pour fixe, E[X2] = n - p exactement mais",
            "Var(X2) = somme sur C+ de (2 + 1/A_c) > 2 (n - p) (moments de Poisson, résultat exact ;",
            "khi2_pearson/variance_h0) ;", fin_x2, ";", mention_independance("tests", etat_de = etat_de))),
    c("khi2_pearson", "groupes", "TRUE", paste("descriptif : nombre G de groupes ;", regroupement)),
    c("khi2_pearson", "statistique_regroupee", "TRUE",
      paste("descriptif : somme sur les groupes de (D_g - A_g)^2 / A_g, D_g et A_g sommes des D_c et des A_c du groupe ;",
            regroupement)),
    c("khi2_pearson", "esperance_regroupee_h0", "TRUE",
      paste("exact sous H0 (i), E^c tenue pour fixe : E[statistique_regroupee] = G ;",
            PHRASES_ATTENDUS_FAIBLES$survie_esperance, ";",
            mention_independance("valeur_h0", etat_de = etat_de))),
    c("khi2_pearson", "p_monte_carlo", "TRUE", mc_regroupe),
    c("khi2_pearson", "erreur_monte_carlo", "TRUE", e_mc),
    c("deviance", "statistique", "FALSE",
      "descriptif : G2 = 2 somme sur C+ de [D ln(D / A) - (D - A)] (0 ln 0 = 0), rapport de vraisemblance"),
    c("deviance", "ddl", "TRUE", "n - p : n cellules retenues, p paramètres estimés sur ces données (0)"),
    c("deviance", "p_asymptotique", "TRUE",
      paste(chi2, "; queue supérieure ;", petits, ": sous H0 (i), E^c tenue pour fixe,", g2, ";",
            mention_independance("tests", etat_de = etat_de))),
    c("deviance", "statistique_regroupee", "TRUE",
      paste("descriptif : 2 somme sur les groupes de [D_g ln(D_g / A_g) - (D_g - A_g)] ;", regroupement)),
    c("deviance", "p_monte_carlo", "TRUE", mc_regroupe),
    c("deviance", "erreur_monte_carlo", "TRUE", e_mc),
    c("smr", "observes", "FALSE", "descriptif : O = somme de D sur C+"),
    c("smr", "attendus", "FALSE", "descriptif : A = somme de A_c sur C+"),
    c("smr", "smr", "FALSE",
      "résultat exact : O / A, maximum de vraisemblance de theta dans le modèle D_c ~ Poisson(theta A_c)"),
    c("smr", "ecart", "FALSE", "descriptif : O - A"),
    c("smr", "borne_inf_exacte", "TRUE",
      paste("exact sous la loi supposée (O ~ Poisson, A fixe) : G_O^-1(alpha/2) / A, G_k loi gamma de forme k",
            "(0 si O = 0) ; couverture >= niveau (intervalle exact conservatif) ; qgamma, approximation numérique ;",
            mention_independance("intervalle", etat_de = etat_de))),
    c("smr", "borne_sup_exacte", "TRUE",
      paste("exact sous la loi supposée (O ~ Poisson, A fixe) : G_(O+1)^-1(1 - alpha/2) / A ; couverture >= niveau",
            "(intervalle exact conservatif) ; qgamma, approximation numérique ;",
            mention_independance("intervalle", etat_de = etat_de))),
    c("smr", "p_inferieure", "TRUE",
      paste(exact_h0, ": P(X <= O), X ~ Poisson(A) ;", mention_independance("tests", etat_de = etat_de))),
    c("smr", "p_superieure", "TRUE",
      paste(exact_h0, ": P(X >= O), X ~ Poisson(A) ;", mention_independance("tests", etat_de = etat_de))),
    c("smr", "p_centrale", "TRUE", paste(exact_h0, ": min(1, 2 min(P(X <= O), P(X >= O))) ;",
                                               mention_independance("tests", etat_de = etat_de))),
    c("smr", "z_racine_cubique", "TRUE",
      paste("asymptotique : racine cubique corrigée, O >= A : z = 3 sqrt(O) (1 - 1/(9 O) - (A/O)^(1/3)) ;",
            "O < A : O* = O + 1, z = 3 sqrt(O*) ((A/O*)^(1/3) + 1/(9 O*) - 1) ;",
            mention_independance("tests", etat_de = etat_de))),
    c("smr", "p_racine_cubique", "TRUE",
      paste("asymptotique : 1 - Phi(z), approximation de la p-valeur unilatérale exacte dans le sens de l'écart",
            "observé (P(X >= O) si O >= A, P(X <= O) sinon) ;", mention_independance("tests", etat_de = etat_de))),
    c("signes", "positifs", "FALSE", paste("descriptif : n+ = nombre de cellules retenues où D - A > 0", zero)),
    c("signes", "negatifs", "FALSE", paste("descriptif : n- = nombre de cellules retenues où D - A < 0", zero)),
    c("signes", "nuls", "FALSE",
      paste("descriptif : nombre de cellules retenues de résidu nul (retirées du test)", zero)),
    c("signes", "effectif", "FALSE", "descriptif : n = n+ + n-"),
    c("signes", "statistique", "TRUE",
      paste("asymptotique sous", signes_h, ": (|n+ - n-| - 1) / sqrt(n), loi normale centrée réduite")),
    c("signes", "p_asymptotique", "TRUE", paste("asymptotique sous", signes_h, ": min(1, 2 (1 - Phi(statistique)))")),
    c("signes", "p_exacte", "TRUE", paste("exacte sous", signes_h, ": loi binomiale (n, 1/2), p centrale ; pbinom")),
    c("signes", "esperance_positifs_h0", "TRUE",
      paste(exact_h0, ": somme sur C+ de P(D_c - A_c > 1e-10 A_c), diagnostic de l'écart entre H0 (i) et", signes_h,
            ";", mention_independance("valeur_h0", etat_de = etat_de))),
    c("signes", "p_monte_carlo", "TRUE",
      paste(mc, "; p centrale sur (n+ - n-) / sqrt(n), valeur 0 si n = 0 pour une réplique ; NA si n = 0 pour l'observé",
            ";", limite_signes, ";", mention_independance("niveau", etat_de = etat_de))),
    c("signes", "erreur_monte_carlo", "TRUE", e_mc_centrale),
    c("runs", "sequences", "FALSE",
      paste("descriptif : nombre de séquences (segment x année), âges croissants, résidus nuls retirés", zero)),
    c("runs", "runs", "FALSE", "descriptif : R = somme sur les séquences du nombre de suites de signes égaux"),
    c("runs", "esperance", "TRUE", paste("somme des moments par séquence", runs_h, ": 1 + 2 n+ n- / n")),
    c("runs", "variance", "TRUE",
      paste("somme des moments par séquence", runs_h, ": 2 n+ n- (2 n+ n- - n) / (n^2 (n - 1))")),
    c("runs", "statistique", "TRUE",
      paste("asymptotique", runs_h, ": (R - esperance) / sqrt(variance) ;", un_signe)),
    c("runs", "p_asymptotique", "TRUE",
      paste("asymptotique", runs_h, ": Phi(statistique), queue inférieure ;", un_signe)),
    c("runs", "p_exacte", "TRUE",
      paste("exacte", runs_h, ": P(R <= r), convolution des lois par séquence (lchoose, approximation numérique) ;",
            "produite si la somme des n est au plus N_MAX_RUNS_EXACT")),
    c("runs", "p_monte_carlo", "TRUE",
      paste(mc, "; queue inférieure sur R ; statistique R non conditionnelle à (n+, n-) : sensible au déséquilibre",
            "des signes comme au regroupement ;", mention_independance("niveau", etat_de = etat_de))),
    c("runs", "erreur_monte_carlo", "TRUE", e_mc),
    c("wilcoxon", "effectif", "FALSE",
      paste("descriptif : n = nombre de cellules retenues où la différence d = D / E^c - mu~ (= mu^ - mu~) est",
            "non nulle", zero)),
    c("wilcoxon", "nuls", "FALSE",
      paste("descriptif : nombre de cellules retenues de différence nulle (retirées du test)", zero)),
    c("wilcoxon", "groupes_ex_aequo", "FALSE", "descriptif : nombre de groupes de |mu^ - mu~| égaux (taille >= 2)"),
    c("wilcoxon", "w_plus", "FALSE", "descriptif : somme des rangs moyens de |mu^ - mu~| des différences positives"),
    c("wilcoxon", "variance", "TRUE",
      paste("sous l'hypothèse de", wilc_h, ": n (n + 1) (2 n + 1) / 24 - somme (t^3 - t) / 48 (ex aequo)")),
    c("wilcoxon", "statistique", "TRUE",
      paste("asymptotique sous l'hypothèse de", wilc_h,
            ": z = (w+ - n (n + 1) / 4 - signe x 1/2) / sqrt(variance), correction de continuité")),
    c("wilcoxon", "p_asymptotique", "TRUE",
      paste("asymptotique sous l'hypothèse de", wilc_h, ": p centrale min(1, 2 min(Phi(z), 1 - Phi(z)))")),
    c("wilcoxon", "p_exacte", "TRUE",
      paste("loi exacte sous l'hypothèse de", wilc_h, "; psignrank, approximation numérique (écart relatif mesuré",
            "<= 1e-13) ; sans ex aequo et n <= N_MAX_WILCOXON_EXACT ; p centrale")),
    c("wilcoxon", "p_monte_carlo", "TRUE",
      paste(mc, "; p centrale sur z, z = 0 si n = 0 pour une réplique ; NA si n = 0 pour l'observé ;",
            limite_wilcoxon, ";", mention_independance("niveau", etat_de = etat_de))),
    c("wilcoxon", "erreur_monte_carlo", "TRUE", e_mc_centrale),
    c("mape", "valeur", "FALSE", "descriptif, fragile : 100 / m+ somme sur C+, D > 0, de |D - A| / D (m+ cellules)"),
    c("r2", "valeur", "FALSE",
      paste("descriptif, fragile : 1 - somme (mu^ - mu~)^2 / somme (mu^ - moyenne de mu^)^2 sur C+ ; peut être",
            "négatif")),
    c("distance_probabilites", "valeur", "FALSE",
      "descriptif : somme sur C+ de |q^ - q~|, q^ = 1 - exp(-mu^) (échelle des probabilités)"),
    c("fluctuation", "hors_intervalle_exact", "TRUE",
      "nombre de cellules retenues où D est hors de [qpois(alpha/2, A), qpois(1 - alpha/2, A)]"),
    c("fluctuation", "esperance_hors_intervalle_exact", "TRUE",
      paste(exact_h0, ": somme sur C+ de P(D_c hors intervalle) ;", mention_independance("valeur_h0", etat_de = etat_de))),
    c("fluctuation", "hors_intervalle_asymptotique", "TRUE",
      "nombre de cellules retenues où D est hors de A +- z sqrt(A), z = qnorm(alpha/2, lower.tail = FALSE)"),
    c("fluctuation", "esperance_hors_intervalle_asymptotique", "TRUE",
      paste(exact_h0, ": somme sur C+ de P(D_c hors de A +- z sqrt(A)) ;",
            mention_independance("valeur_h0", etat_de = etat_de))),
    c("sous_groupes", "smr", "FALSE", "résultat exact : O / A du sous-groupe (cellules retenues)"),
    c("sous_groupes", "bornes_exactes", "TRUE",
      paste("relation independante, table prise telle quelle (nombre p de paramètres estimés sur ces données nul) :",
            "exactes sous la loi supposée, O ~ Poisson(A) avec A fixe : [G_O^-1(alpha/2), G_(O+1)^-1(1 - alpha/2)] / A,",
            "G_k loi gamma de forme k (0 si O = 0) ; couverture >= niveau (intervalle exact conservatif) ; qgamma,",
            "approximation numérique ;", mention_independance("intervalle", etat_de = etat_de),
            "; relation ajustee_hors_outil : non produites, nombre p de paramètres estimés non établi, aucun",
            "intervalle du sous-groupe (ddl_non_etabli) ; colonnes NA")),
    c("sous_groupes", "p_valeurs", "TRUE",
      paste("relation independante, table prise telle quelle (nombre p de paramètres estimés sur ces données nul) :",
            exact_h0, "; loi de référence du sous-groupe X ~ Poisson(A) ; aucune correction de multiplicité ;",
            mention_independance("tests", etat_de = etat_de), ";", ajustee_p)),
    c("sous_groupes", "p_valeurs_asymptotiques", "TRUE",
      paste("relation independante : non produites, la loi de Poisson exacte du sous-groupe étant toujours calculée",
            "(table prise telle quelle, nombre p de paramètres estimés sur ces données nul) ;", ajustee_p)))
  texte_moteur(data.frame(statistique = vapply(l, `[`, "", 1L), grandeur = vapply(l, `[`, "", 2L),
                          sous_h0 = vapply(l, `[`, "", 3L) == "TRUE", statut = vapply(l, `[`, "", 4L),
                          stringsAsFactors = FALSE))
})

# Statuts sous la relation positionnee (#167, spécification, § 8 ; F5 : les
# statuts « (0) » dépendent de la relation) : mêmes lignes (statistique,
# grandeur, sous_h0) que STATUTS_VALIDATION_PAR_ETAT_DE, statut remplacé là où la loi,
# les degrés de liberté ou la production changent ; A_c désigne les attendus
# de la table positionnée, A_c = theta^_s E^c mu~_c. Textes marqués UTF-8
# (texte_moteur()). Un jeu par porteur de l'état de départ, dérivé de
# l'élément de même nom de STATUTS_VALIDATION_PAR_ETAT_DE (#403, F403 (c)).
STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) {
  s <- selon_etat_de(STATUTS_VALIDATION_PAR_ETAT_DE, etat_de)
  # Mention d'indépendance précédée de « ; », nature déclarée à chaque
  # appel (#330).
  indep <- function(nature) paste(";", mention_independance(nature, etat_de = etat_de))
  cond <- paste("exact sous H0 (i) conditionnellement aux", vocabulaire_transition("pluriel", etat_de = etat_de),
                "observés O_s de chaque segment, E^c tenue pour fixe, quel que soit theta : D_c | O_s ~ Bin(O_s,",
                "pi_c), pi_c = A_c / A_s ; asymptotique sous le modèle de survie ; fonctions de répartition",
                "binomiales (pbinom), approximation numérique", indep("valeur_h0"))
  # Corps de la loi de référence (#179, spécification (0') et visa
  # d'actuary) : X2 et G2 ont le même corps, « (A_c -> infini dans chaque
  # cellule retenue) » ; seul G2 précise que ses seuils sont calculés sous
  # Poisson, sans conditionner par les O_s ; les deux finissent par indep("tests").
  loi_s <- "asymptotique : loi du khi-deux à n - S degrés de liberté"
  theta_s <- "theta estimé par maximum de vraisemblance sur ces cellules, un par segment positionné (S segments)"
  petits <- PHRASES_ATTENDUS_FAIBLES$petits
  fin_x2 <- PHRASES_ATTENDUS_FAIBLES$fin_x2
  g2 <- PHRASES_ATTENDUS_FAIBLES$g2
  var_s <- paste("Var(X2) = somme sur les segments de [2 (n_s - 1) + somme sur C+_s de 1/A_c - (n_s^2 + 2 n_s - 2) /",
                 "O_s]")
  # mc : p de Monte-Carlo des signes, des suites et de Wilcoxon (nature niveau,
  # #330) ; mc_regroupe : celles de X2 et G2 (nature tests), sur des cellules
  # regroupées (#667).
  mc <- paste("niveau exact sous H0 (i) conditionnellement aux O_s, E^c tenue pour fixe, quel que soit theta :",
              "P_H0(p_MC <= alpha | O_s) <= alpha ; réplications multinomiales (O_s ; pi_c) par segment ; e est",
              "l'erreur due au nombre fini de réplications, distincte de l'erreur d'estimation", indep("niveau"))
  survie <- PHRASES_ATTENDUS_FAIBLES$survie
  mc_regroupe <- paste("p de statistique_regroupee ; niveau exact sous H0 (i) conditionnellement aux O_s, E^c tenue pour",
                       "fixe, quel que soit theta : P_H0(p_MC <= alpha | O_s) <= alpha ; réplications multinomiales (O_s ;",
                       "pi_c) par segment, le regroupement ne dépendant que des A_c, fixés par les O_s ;", survie,
                       "; e est l'erreur due au nombre fini de réplications, distincte de l'erreur d'estimation ; queue",
                       "supérieure ; non produite si chaque segment tient dans un seul groupe (état",
                       "contraint_par_positionnement)", indep("tests"))
  ddl <- paste("n - S : n cellules retenues, p = 1 paramètre (theta) estimé sur ces données par segment positionné,",
               "S segments ; si n - S = 0 (une cellule retenue par segment) : loi conditionnelle dégénérée,",
               "D_c = O_s ; aucun test défini, aucun tirage (statistiques standardisées, moments des suites et",
               "variance de Wilcoxon, p-valeurs asymptotiques, exactes et de Monte-Carlo, erreurs de Monte-Carlo :",
               "état contraint_par_positionnement)")
  non <- paste("non produit : le SMR de la table positionnée vaut 1 par construction (theta estimé sur ces",
               "cellules) ; état contraint_par_positionnement")
  # nc est collé à un statut de STATUTS_VALIDATION_PAR_ETAT_DE, marqué UTF-8 : marqué
  # aussi, sinon paste0() le traduirait depuis le codage natif (installation
  # sous la locale C).
  nc <- texte_moteur(" ; table positionnée sur ces données : loi non corrigée de l'estimation de theta")
  remplacer <- function(stat, gr, texte) {
    k <- which(s$statistique == stat & s$grandeur == gr)
    if (length(k) != 1L)
      stop("STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE : ligne inconnue (erreur de programmation).", call. = FALSE)
    s$statut[k] <<- texte
  }
  # Statut complété marqué lui aussi (#673) : un texte posé par remplacer() ne
  # l'est pas encore, et paste0() le traduirait de même.
  completer <- function(stat, gr, suite = nc)
    remplacer(stat, gr, paste0(texte_moteur(s$statut[s$statistique == stat & s$grandeur == gr]), suite))
  for (k in 2:3)
    remplacer("residus", paste0("esperance_au_dela_", k),
              paste0(cond, " ; somme sur C+ de P(|D_c - A_c| > ", k, " sqrt(A_c))"))
  for (st in c("khi2_pearson", "deviance")) {
    remplacer(st, "ddl", ddl)
    completer(st, "statistique_regroupee",
              texte_moteur(" ; nulle par construction, à l'arrondi près, si chaque segment tient dans un seul groupe"))
    remplacer(st, "p_monte_carlo", mc_regroupe)
  }
  remplacer("khi2_pearson", "esperance_regroupee_h0",
            paste("exact sous H0 (i) conditionnellement aux O_s, E^c tenue pour fixe, quel que soit theta : somme sur les",
                  "groupes de Var(D_g | O_s) / A_g, égale à G - S quand aucun groupe ne réunit deux segments ;",
                  PHRASES_ATTENDUS_FAIBLES$survie_esperance,
                  "; non produite si chaque segment tient dans un seul groupe, n = S compris : D_g = A_g par",
                  "construction, statistiques regroupées nulles (état contraint_par_positionnement)", indep("valeur_h0")))
  remplacer("khi2_pearson", "variance_h0",
            paste("exact sous H0 (i) conditionnellement aux O_s, E^c tenue pour fixe, quel que soit theta ;",
                  "asymptotique sous le modèle de survie : Var(X2 | O_s) = somme sur les segments de [2 (n_s - 1) +",
                  "somme sur C+_s de 1/A_c - (n_s^2 + 2 n_s - 2) / O_s], A_c = O_s pi_c (moments multinomiaux",
                  "d'ordre 4), à comparer à 2 (n - S) ; arithmétique flottante", indep("valeur_h0")))
  remplacer("khi2_pearson", "p_asymptotique",
            paste0(loi_s, " (A_c -> infini dans chaque cellule retenue), ", theta_s, " ; queue supérieure ; ", petits,
                   " : sous H0 (i) conditionnellement aux O_s, E^c tenue pour fixe, E[X2] = n - S exactement et ",
                   var_s, " (moments multinomiaux, résultat exact ; khi2_pearson/variance_h0), supérieure à 2 (n - S)",
                   " quand des A_c sont petits devant ceux de leur segment, inférieure quand les A_c d'un segment",
                   " sont égaux ; ", fin_x2, " ", indep("tests")))
  remplacer("deviance", "p_asymptotique",
            paste0(loi_s, " (A_c -> infini dans chaque cellule retenue), ", theta_s, " ; queue supérieure ; ", petits,
                   " : sous H0 (i), E^c tenue pour fixe, pour des cellules de loi de Poisson d'espérance A_c, sans",
                   " conditionner par les O_s (conditionnellement aux O_s, D_c suit une loi binomiale et les valeurs",
                   " ci-après ne valent qu'approximativement, quand pi_c est petit), ", g2, " ", indep("tests")))
  remplacer("smr", "attendus",
            "descriptif : A = somme de A_c sur C+, A_c = theta^_s E^c mu~_c ; égal à O par construction, à l'arrondi près")
  remplacer("smr", "smr", "descriptif : O / A, égal à 1 par construction, à l'arrondi près")
  remplacer("smr", "ecart", "descriptif : O - A, nul par construction, à l'arrondi près")
  for (g in c("borne_inf_exacte", "borne_sup_exacte", "p_inferieure", "p_superieure", "p_centrale", "z_racine_cubique",
              "p_racine_cubique"))
    remplacer("smr", g, non)
  for (g in c("statistique", "p_asymptotique", "p_exacte")) completer("signes", g)
  remplacer("signes", "esperance_positifs_h0",
            paste(cond, ": somme sur C+ de P(D_c - A_c > 1e-10 A_c), diagnostic de l'écart entre H0 (i) et",
                  "P(r_c > 0) = 1/2 par cellule, ce qui n'est pas H0 (i)"))
  remplacer("signes", "p_monte_carlo",
            paste(mc, "; p centrale sur (n+ - n-) / sqrt(n), valeur 0 si n = 0 pour une réplique ; NA si n =",
                  "0 pour l'observé ;", PHRASES_ATTENDUS_FAIBLES$limite_signes))
  for (g in c("esperance", "variance", "statistique", "p_asymptotique", "p_exacte")) completer("runs", g)
  remplacer("runs", "p_monte_carlo",
            paste(mc, "; queue inférieure sur R ; statistique R non conditionnelle à (n+, n-) : sensible au",
                  "déséquilibre des signes comme au regroupement"))
  for (g in c("variance", "statistique", "p_asymptotique", "p_exacte")) completer("wilcoxon", g)
  remplacer("wilcoxon", "p_monte_carlo",
            paste(mc, "; p centrale sur z, z = 0 si n = 0 pour une réplique ; NA si n = 0 pour l'observé ;",
                  PHRASES_ATTENDUS_FAIBLES$limite_wilcoxon))
  # Différences, R2 et distance sur la table positionnée (mu_pos = theta^_s
  # mu~, q_pos = 1 - exp(-mu_pos) ; M309), non sur la référence.
  zero <- "; zéro : |D - A| <= 1e-10 A"
  remplacer("wilcoxon", "effectif",
            paste("descriptif : n = nombre de cellules retenues où la différence d = D / E^c - mu_pos (= mu^ - mu_pos),",
                  "mu_pos = theta^_s mu~ (force de la table positionnée), est non nulle", zero))
  remplacer("wilcoxon", "groupes_ex_aequo", "descriptif : nombre de groupes de |mu^ - mu_pos| égaux (taille >= 2)")
  remplacer("wilcoxon", "w_plus", "descriptif : somme des rangs moyens de |mu^ - mu_pos| des différences positives")
  remplacer("r2", "valeur",
            paste("descriptif, fragile : 1 - somme (mu^ - mu_pos)^2 / somme (mu^ - moyenne de mu^)^2 sur C+,",
                  "mu_pos = theta^_s mu~ (force de la table positionnée) ; peut être négatif"))
  remplacer("distance_probabilites", "valeur",
            paste("descriptif : somme sur C+ de |q^ - q_pos|, q^ = 1 - exp(-mu^), q_pos = 1 - exp(-theta^_s mu~)",
                  "(table positionnée ; échelle des probabilités)"))
  # État des grandeurs de test non produites quand n = S (#673), ajouté en fin de
  # statut ; les erreurs de X2 et de G2 ne le sont pas non plus quand chaque segment
  # tient dans un seul groupe, comme leur p. Marqués UTF-8, comme nc.
  contraint_ddl <- texte_moteur(" ; si ddl = 0 (une cellule retenue par segment) : non produite (état contraint_par_positionnement)")
  contraint_groupe <- texte_moteur(" ; non produite si chaque segment tient dans un seul groupe (état contraint_par_positionnement)")
  completer("khi2_pearson", "variance_h0", contraint_ddl)
  for (st in c("khi2_pearson", "deviance")) {
    completer(st, "p_asymptotique", contraint_ddl)
    completer(st, "erreur_monte_carlo", contraint_groupe)
  }
  for (st in c("signes", "runs", "wilcoxon"))
    for (g in c("statistique", "p_asymptotique", "p_exacte", "p_monte_carlo", "erreur_monte_carlo"))
      completer(st, g, contraint_ddl)
  for (g in c("esperance", "variance")) completer("runs", g, contraint_ddl)
  completer("wilcoxon", "variance", contraint_ddl)
  remplacer("fluctuation", "hors_intervalle_exact",
            "nombre de cellules retenues où D est hors de [qbinom(alpha/2, O_s, pi_c), qbinom(1 - alpha/2, O_s, pi_c)]")
  remplacer("fluctuation", "esperance_hors_intervalle_exact", paste(cond, ": somme sur C+ de P(D_c hors intervalle)"))
  remplacer("fluctuation", "hors_intervalle_asymptotique",
            paste("nombre de cellules retenues où D est hors de A +- z sqrt(A (1 - pi_c)), z = qnorm(alpha/2,",
                  "lower.tail = FALSE)"))
  remplacer("fluctuation", "esperance_hors_intervalle_asymptotique",
            paste(cond, ": somme sur C+ de P(D_c hors de A +- z sqrt(A (1 - pi_c)))"))
  deg <- paste("non produites pour le regroupement segment ni pour un sous-groupe qui contient, pour chaque segment",
               "qu'il touche, toutes les cellules retenues de ce segment (O_b déterministe sachant les O_s : état",
               "contraint_par_positionnement)")
  remplacer("sous_groupes", "smr",
            paste("descriptif : O / A du sous-groupe (cellules retenues), A attendus de la table positionnée ;",
                  "regroupement segment : 1 par construction (état contraint_par_positionnement)"))
  remplacer("sous_groupes", "bornes_exactes",
            paste("sous-groupe d'un seul segment : exactes conditionnellement à O_s, couverture >= niveau (intervalle",
                  "exact conservatif) de la probabilité conditionnelle qu'un",
                  vocabulaire_transition("singulier", etat_de = etat_de), "du segment tombe dans le sous-groupe,",
                  "divisée par pi_b = A_b / A_s : intervalle exact binomial (qbeta) divisé par pi_b ; qbeta,",
                  "approximation numérique ; non produites pour un sous-groupe de plusieurs segments (état",
                  "bornes_non_definies) ;", deg, indep("intervalle")))
  remplacer("sous_groupes", "p_valeurs",
            paste("exactes conditionnellement aux O_s : O_b | O_s ~ Bin(O_s, pi_b) pour un sous-groupe d'un seul",
                  "segment (pbinom) ; somme de binomiales indépendantes Bin(O_s, pi_b,s) pour un sous-groupe de",
                  "plusieurs segments (convolution des dbinom, approximation numérique ; produites si le nombre de",
                  "produits de la convolution est au plus N_MAX_PRODUITS_CONVOLUTION, état",
                  "convolution_au_dela_n_max sinon, p-valeurs asymptotiques produites à leur place) ;", deg,
                  "; aucune correction de multiplicité", indep("tests")))
  # p asymptotiques au-delà du plafond (#178 ; spécification (0'), M361).
  remplacer("sous_groupes", "p_valeurs_asymptotiques",
            paste("asymptotiques (sigma^2 -> infini) conditionnellement aux O_s : approximation normale de la somme",
                  "de binomiales indépendantes Bin(O_s, pi_b,s) d'un sous-groupe de plusieurs segments, moyenne somme",
                  "de O_s pi_b,s, variance sigma^2 = somme de O_s pi_b,s (1 - pi_b,s), correction de continuité",
                  "(P(O_b <= o) par Phi((o + 1/2 - moyenne) / sigma), P(O_b >= o) par 1 - Phi((o - 1/2 - moyenne) /",
                  "sigma)), p centrale min(1, 2 min) ; produites seulement si le nombre de produits de la convolution",
                  "dépasse N_MAX_PRODUITS_CONVOLUTION (état convolution_au_dela_n_max), les p-valeurs exactes étant",
                  "alors NA ; jamais produites à côté d'une p-valeur exacte ; erreur relative croissante dans les",
                  "queues (asymétrie de la somme, d'ordre 1/sigma) ; aucune correction de multiplicité",
                  indep("tests")))
  texte_moteur(s)
})

# Statuts sous la relation lissee (#224, spécification de forme, § 3) :
# mêmes lignes (statistique, grandeur, sous_h0) que l'élément de
# STATUTS_VALIDATION_PAR_ETAT_DE de même etat_de, dérivée par remplacement
# sur une copie de cet élément (le jeu reste inchangé) ; A_c désigne
# les attendus de la table lissée de la construction, A_c = E^c mu_c, mu_c =
# -ln(1 - g_c). Textes marqués UTF-8 (texte_moteur()). Aucune ligne ne garde
# la mention d'indépendance (#403, F403 (c) ; un test vérifiant que la
# dérivation depuis l'autre élément donne la même table) ; un jeu par porteur
# de l'état de départ (#460), qui ne diffère que par le vocabulaire des
# événements (vocabulaire_transition(), R/brut.R) ; etat_de choisit ce
# vocabulaire.
statuts_validation_lissee_depuis <- function(s, etat_de) {
  ev <- vocabulaire_transition("pluriel", etat_de = etat_de)
  lis <- "A_c attendus de la table lissée, A_c = E^c mu_c, mu_c = -ln(1 - g_c)"
  ne <- paste("non produit : A_c dépend des", ev, "observés par le lissage, aucune loi de D_c sous une hypothèse",
              "nulle n'est établie ; état non_etabli_sous_lissage")
  # État qui l'emporte sous un ddl insuffisant (#650), ajouté en fin de statut :
  # suites (insuffisant), signes et Wilcoxon, jamais produits (contraint).
  insuffisant <- paste("; si n - somme des leviers retenus <", DDL_MIN_TESTS_LISSAGE,
                       ": non produit (état contraint_par_lissage)")
  contraint <- paste("; si n - somme des leviers retenus <", DDL_MIN_TESTS_LISSAGE, ": état contraint_par_lissage")
  mc <- paste("non produite : aucune réplication sous la relation lissee (la table devrait être réajustée sur chaque",
              "réplique, hors du périmètre) ; état non_etabli_sous_lissage ; aucun tirage")
  ddl <- paste("n - somme sur les cellules retenues des éléments diagonaux de la matrice de lissage (leviers, colonne",
               "levier de la table lissée ; = n - somme des nu_s quand toute cellule pondérée par le lissage est",
               "retenue, en arithmétique exacte seulement : dans un segment qui interpole, ddl_effectifs reste la",
               "trace calculée en flottant, ddl_effectifs_retenus est posé exactement) : n cellules retenues, nu_s degrés de liberté effectifs du lissage",
               "du segment s (trace de la matrice de lissage, recopiés dans etapes/validation/parametres/ddl_effectifs ;",
               "somme des leviers retenus du segment dans ddl_effectifs_retenus), réel, en général non entier ;",
               "contribution d'un segment (qui compte exactement d_s cellules pondérées (colonne ponderee de la",
               "table construite), d_s dimension de",
               "l'espace non pénalisé du lissage (etapes/lissage/resultat/segments/dimension_non_penalisee, égale à",
               "l'ordre des différences z sous Whittaker-Henderson, cas normal comme Poisson), d_s >= 1 ; le lissage y",
               "interpole, chaque",
               "levier pondéré vaut 1 en arithmétique exacte) posée au nombre exact de ses cellules retenues de poids",
               "nul, 0 quand toutes sont pondérées ; ddl_effectifs_retenus = nombre de ses cellules retenues pondérées,",
               "interpolation_exacte vrai ; approximation : degrés de liberté résiduels du cas normal transposés au",
               "modèle de Poisson, aucun résultat de loi établi après lissage")
  p_asym <- paste("approximation non établie : loi du khi-deux à n - somme des leviers des cellules retenues degrés de",
                  "liberté (ligne ddl ; = n - somme des nu_s en arithmétique exacte, quand toute cellule pondérée par le",
                  "lissage est retenue ;",
                  "pchisq, ddl non entier), queue supérieure ; la table est ajustée sur ces", ev, ": le niveau réel du",
                  "test fondé sur cette p n'est pas établi en général ; approximation non garantie quand des attendus",
                  "A_c sont petits ; si ce ddl <", DDL_MIN_TESTS_LISSAGE, ": non produite (état",
                  "contraint_par_lissage), en particulier quand chaque segment interpole avec toutes ses cellules",
                  "retenues pondérées (ddl = 0 exactement) ; sous ce seuil, la table laisse aux données moins d'un degré",
                  "de liberté, et cette p tend vers 0 avec le ddl, même quand la table est juste")
  conservation <- paste("égal à 1 par construction sous wh_poisson (équation du score, à la convergence près) ; voisin",
                        "de 1 sous wh_quadratique pondération exposition quand E^c est voisine de E^i - D/2 (somme des",
                        "E^i g = somme des D exactement ; l'écart vient de E^c (-ln(1 - g)) différent de E^i g) ; aucune",
                        "conservation sous pondération uniforme")
  non <- paste("non produit : table lissée ajustée sur ces", ev, "; état contraint_par_lissage")
  zero <- "; zéro : |D - A| <= 1e-10 A"
  remplacer <- function(stat, gr, texte) {
    k <- which(s$statistique == stat & s$grandeur == gr)
    if (length(k) != 1L) stop("statuts_validation_lissee_depuis() : ligne inconnue (erreur de programmation).", call. = FALSE)
    s$statut[k] <<- texte
  }
  for (k in 2:3) remplacer("residus", paste0("esperance_au_dela_", k), ne)
  remplacer("khi2_pearson", "variance_h0", ne)
  remplacer("signes", "esperance_positifs_h0", STATUTS_TESTS_AJUSTES$esperance_positifs)
  for (g in c("hors_intervalle_exact", "esperance_hors_intervalle_exact", "hors_intervalle_asymptotique",
              "esperance_hors_intervalle_asymptotique"))
    remplacer("fluctuation", g, ne)
  for (st in c("khi2_pearson", "deviance", "signes", "runs", "wilcoxon")) {
    remplacer(st, "p_monte_carlo", mc)
    remplacer(st, "erreur_monte_carlo", mc)
  }
  for (st in c("khi2_pearson", "deviance")) {
    remplacer(st, "ddl", ddl)
    remplacer(st, "p_asymptotique",
              paste(p_asym, ";", PHRASES_ATTENDUS_FAIBLES[[if (st == "deviance") "ajustee_g2" else "ajustee_x2"]]))
    remplacer(st, "statistique_regroupee", mc)
  }
  for (g in c("groupes", "esperance_regroupee_h0")) remplacer("khi2_pearson", g, mc)
  remplacer("smr", "attendus", paste("descriptif : A = somme de A_c sur C+,", lis))
  remplacer("smr", "smr", paste("descriptif : O / A ;", conservation))
  remplacer("smr", "ecart",
            paste("descriptif : O - A ; nul par construction sous wh_poisson (équation du score, à la convergence",
                  "près) ; voisin de 0 sous wh_quadratique pondération exposition quand E^c est voisine de E^i -",
                  "D/2 (somme des E^i g = somme des D exactement ; l'écart vient de E^c (-ln(1 - g)) différent de",
                  "E^i g) ; aucune conservation sous pondération uniforme"))
  for (g in c("borne_inf_exacte", "borne_sup_exacte", "p_inferieure", "p_superieure", "p_centrale", "z_racine_cubique",
              "p_racine_cubique"))
    remplacer("smr", g, non)
  for (g in c("statistique", "p_asymptotique", "p_exacte"))
    remplacer("signes", g, paste(STATUTS_TESTS_AJUSTES$signes, "non_etabli_sous_lissage", contraint))
  for (g in c("esperance", "variance")) remplacer("runs", g, paste(STATUTS_TESTS_AJUSTES$runs_moments, insuffisant))
  for (g in c("statistique", "p_asymptotique"))
    remplacer("runs", g, paste(STATUTS_TESTS_AJUSTES$runs_asymptotique, insuffisant))
  remplacer("runs", "p_exacte", paste(STATUTS_TESTS_AJUSTES$runs_exacte, insuffisant))
  for (g in c("variance", "statistique", "p_asymptotique", "p_exacte"))
    remplacer("wilcoxon", g, paste(STATUTS_TESTS_AJUSTES$wilcoxon, "non_etabli_sous_lissage", contraint))
  # Différences, R2 et distance sur la table lissée (mu_lis = -ln(1 - g),
  # q_lis = g), comme sous positionnee (M309).
  remplacer("wilcoxon", "effectif",
            paste("descriptif : n = nombre de cellules retenues où la différence d = D / E^c - mu_lis (= mu^ - mu_lis),",
                  "mu_lis = -ln(1 - g) (force de la table lissée), est non nulle", zero))
  remplacer("wilcoxon", "groupes_ex_aequo", "descriptif : nombre de groupes de |mu^ - mu_lis| égaux (taille >= 2)")
  remplacer("wilcoxon", "w_plus", "descriptif : somme des rangs moyens de |mu^ - mu_lis| des différences positives")
  remplacer("r2", "valeur",
            paste("descriptif, fragile : 1 - somme (mu^ - mu_lis)^2 / somme (mu^ - moyenne de mu^)^2 sur C+,",
                  "mu_lis = -ln(1 - g) (force de la table lissée) ; peut être négatif"))
  remplacer("distance_probabilites", "valeur",
            "descriptif : somme sur C+ de |q^ - q_lis|, q^ = 1 - exp(-mu^), q_lis = g (table lissée ; échelle des probabilités)")
  remplacer("sous_groupes", "smr",
            paste("descriptif : O / A du sous-groupe (cellules retenues), A attendus de la table lissée ; regroupement",
                  "segment et tout sous-groupe qui contient toutes les cellules retenues de chaque segment qu'il",
                  "touche : état contraint_par_lissage"))
  sg <- paste0("relation lissee : non produites, table lissée ajustée sur ces ", ev, ", aucune loi du sous-groupe ",
               "établie (états contraint_par_lissage ou non_etabli_sous_lissage) ; colonnes NA")
  for (g in c("bornes_exactes", "p_valeurs", "p_valeurs_asymptotiques")) remplacer("sous_groupes", g, sg)
  texte_moteur(s)
}
STATUTS_VALIDATION_LISSEE_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de)
  statuts_validation_lissee_depuis(selon_etat_de(STATUTS_VALIDATION_PAR_ETAT_DE, etat_de), etat_de))

# Statuts sous la relation positionnee et une méthode ajustée par maximum de
# vraisemblance (#588 ; avis de forme (0'') de B65, G3) : mêmes lignes
# (statistique, grandeur, sous_h0) que l'élément de
# STATUTS_VALIDATION_PAR_ETAT_DE de même etat_de, dérivées par remplacement
# sur une copie (le jeu reste inchangé), comme sous lissee ; A_c désigne
# les attendus de la table positionnée, A_c = E^c mu^_c (colonne
# attendus_positionnes du positionnement). La loi multinomiale
# conditionnelle de smr ne vaut plus : espérances sous H0 (hors
# signes/esperance_positifs_h0), variance_h0,
# fluctuation, p et erreurs de Monte-Carlo non produits
# (non_etabli_sous_positionnement), aucun tirage ; p asymptotiques de X2 et
# G2 à n - p S ; suites jugées sur les attendus, au statut d'approximation ;
# aucune p des signes ni de Wilcoxon (#650). `methode` : brass (SMR global et sous-groupes non établis, lien
# non canonique) ; glm_reference (#589 : lien canonique avec constante, O_s
# = A_s dans chaque segment à la convergence près, d'où SMR global et
# sous-groupes formés de segments entiers contraint_par_positionnement,
# autres sous-groupes non établis). Un jeu par porteur de l'état de départ,
# par methode.
statuts_validation_positionnee_ajustee_depuis <- function(s, etat_de, methode) {
  if (!(identical(methode, "brass") || identical(methode, "glm_reference")))
    stop("statuts_validation_positionnee_ajustee_depuis() : méthode inconnue (erreur de programmation).", call. = FALSE)
  glm <- identical(methode, "glm_reference")
  pos <- if (glm) "A_c attendus de la table positionnée, A_c = E^c mu^_c, mu^_c taux ajusté (méthode glm_reference)"
         else "A_c attendus de la table positionnée, A_c = E^c mu^_c, mu^_c taux ajusté (méthode brass)"
  ne <- paste("non produit : A_c dépend des observations par l'ajustement du positionnement (maximum de",
              "vraisemblance sur ces données), aucune loi de D_c sous une hypothèse nulle n'est établie ; état",
              "non_etabli_sous_positionnement")
  mc <- paste("non produite : aucune réplication sous la relation positionnee après un positionnement ajusté (la",
              "table devrait être réajustée sur chaque réplique, hors du périmètre) ; état",
              "non_etabli_sous_positionnement ; aucun tirage")
  # Cellules retenues d'attendu positionné nul en double (#605 ; M1257,
  # M1258) : ni le ddl ni le classement des résidus ne testent « A_c vaut 0
  # en double » ; la cellule compte dans n et son résidu est nul par la règle
  # de signe_residu(), les statuts le disent. Fragments collés par
  # completer() à un statut marqué UTF-8 : marqués aussi, sinon paste0() les
  # traduirait depuis le codage natif (installation sous la locale C).
  terme_nul <- texte_moteur(paste(" ; terme posé à 0 où D = 0 et A_c est nul en double (sous-dépassement),",
                                  "approximation numérique de la valeur exacte du terme, égale à l'attendu exact,",
                                  "strictement positif"))
  residu_nul <- texte_moteur(paste(" ; y compris une cellule à D = 0 dont A_c est nul en double (sous-dépassement) :",
                                   "son résidu exact, opposé de l'attendu exact, est négatif"))
  ddl <- paste("n - p S : n cellules retenues, p paramètres estimés sur ces données par segment positionné",
               if (glm) "(etapes/positionnement/parametres/parametres_estimes ; 3 sous glm_reference), S segments ;"
               else "(etapes/positionnement/parametres/parametres_estimes ; 2 sous brass), S segments ;",
               "une cellule retenue compte dans n même si son attendu positionné est nul en double ; si",
               "n - p S = 0 : aucun test défini, aucun tirage (état contraint_par_positionnement)")
  # p asymptotiques de X2 et G2 : statut asymptotique établi (khi-deux à
  # n - p S, comme sous smr ; avis d'actuary-approfondi, Q3).
  p_asym <- paste("asymptotique : loi du khi-deux à n - p S degrés de liberté (A_c -> infini dans chaque cellule",
                  "retenue), p paramètres par segment estimés par maximum de vraisemblance sur ces cellules ; queue",
                  "supérieure ;", PHRASES_ATTENDUS_FAIBLES$petits, "; une cellule retenue à D = 0, d'attendu",
                  "voisin de 0, nul en double compris, compte pour un degré de liberté sans presque rien ajouter à la",
                  "statistique, ce qui augmente la p ; niveau réel à exposition finie non établi",
                  "(aucune p de Monte-Carlo sous cette relation) ; si n - p S = 0 : non produite (état",
                  "contraint_par_positionnement) ;", mention_independance("tests", etat_de = etat_de))
  sature <- paste("sauf segments saturés, n_s = p : D_c = A_c dans chaque cellule, à la convergence près, état",
                  "contraint_par_positionnement")
  non <- if (glm)
           paste("non produit : SMR = 1 par construction, O_s = A_s dans chaque segment à la convergence près",
                 "(équation du score de beta0 : lien canonique, constante dans le plan) ; état",
                 "contraint_par_positionnement")
         else
           paste("non produit : table positionnée ajustée sur ces données ; sous brass (lien non canonique), aucune",
                 "équation du score n'impose O = A et aucune loi du SMR sous une hypothèse nulle n'est établie ; état",
                 "non_etabli_sous_positionnement,", sature, "(ddl = n - p S = 0 : tous les segments saturés)")
  # Identité exacte sous brass (équation du score de alpha : somme de (D_c -
  # A_c) q^_c / mu^_c nulle, dmu/deta = q) ; avis d'actuary-approfondi, Q2.
  # Sous glm_reference, équation du score de beta0 : somme de (D_c - A_c)
  # nulle dans chaque segment.
  identite <- if (glm)
                paste("sous glm_reference, O - A = 0 à la convergence près : somme sur C+_s de (D_c - A_c) nulle dans",
                      "chaque segment (équation du score de beta0, lien canonique, constante dans le plan)")
              else
                paste("sous brass, O - A = somme sur C+ de (D_c - A_c)(1 - q^_c / mu^_c), q^_c = 1 - exp(-mu^_c), à",
                      "la convergence près (équation du score de alpha) : voisin de 0 aux faibles taux, 1 - q / mu = mu",
                      "/ 2 + O(mu^2)")
  zero <- "; zéro : |D - A| <= 1e-10 A"
  remplacer <- function(stat, gr, texte) {
    k <- which(s$statistique == stat & s$grandeur == gr)
    if (length(k) != 1L)
      stop("statuts_validation_positionnee_ajustee_depuis() : ligne inconnue (erreur de programmation).", call. = FALSE)
    s$statut[k] <<- texte
  }
  completer <- function(stat, gr, suite)
    remplacer(stat, gr, paste0(s$statut[s$statistique == stat & s$grandeur == gr], suite))
  for (k in 2:3) remplacer("residus", paste0("esperance_au_dela_", k), ne)
  remplacer("khi2_pearson", "variance_h0", ne)
  remplacer("signes", "esperance_positifs_h0", STATUTS_TESTS_AJUSTES$esperance_positifs)
  for (g in c("hors_intervalle_exact", "esperance_hors_intervalle_exact", "hors_intervalle_asymptotique",
              "esperance_hors_intervalle_asymptotique"))
    remplacer("fluctuation", g, ne)
  for (st in c("khi2_pearson", "deviance", "signes", "runs", "wilcoxon")) {
    remplacer(st, "p_monte_carlo", mc)
    remplacer(st, "erreur_monte_carlo", mc)
  }
  for (st in c("khi2_pearson", "deviance")) {
    remplacer(st, "ddl", ddl)
    remplacer(st, "p_asymptotique",
              paste(p_asym, ";", PHRASES_ATTENDUS_FAIBLES[[if (st == "deviance") "ajustee_g2" else "ajustee_x2"]]))
    remplacer(st, "statistique_regroupee", mc)
  }
  for (g in c("groupes", "esperance_regroupee_h0")) remplacer("khi2_pearson", g, mc)
  completer("khi2_pearson", "statistique", terme_nul)
  for (st in c("signes", "wilcoxon")) completer(st, "nuls", residu_nul)
  remplacer("smr", "attendus", paste("descriptif : A = somme de A_c sur C+,", pos))
  remplacer("smr", "smr", paste("descriptif : O / A ;", identite))
  remplacer("smr", "ecart", paste("descriptif : O - A ;", identite))
  for (g in c("borne_inf_exacte", "borne_sup_exacte", "p_inferieure", "p_superieure", "p_centrale", "z_racine_cubique",
              "p_racine_cubique"))
    remplacer("smr", g, non)
  # ddl = 0 (#650) : même règle que insuffisant et contraint sous lissee.
  insuffisant <- "; si n - p S = 0 : non produit (état contraint_par_positionnement)"
  contraint <- "; si n - p S = 0 : état contraint_par_positionnement"
  for (g in c("statistique", "p_asymptotique", "p_exacte"))
    remplacer("signes", g, paste(STATUTS_TESTS_AJUSTES$signes, "non_etabli_sous_positionnement", contraint))
  for (g in c("esperance", "variance")) remplacer("runs", g, paste(STATUTS_TESTS_AJUSTES$runs_moments, insuffisant))
  for (g in c("statistique", "p_asymptotique"))
    remplacer("runs", g, paste(STATUTS_TESTS_AJUSTES$runs_asymptotique, insuffisant))
  remplacer("runs", "p_exacte", paste(STATUTS_TESTS_AJUSTES$runs_exacte, insuffisant))
  for (g in c("variance", "statistique", "p_asymptotique", "p_exacte"))
    remplacer("wilcoxon", g, paste(STATUTS_TESTS_AJUSTES$wilcoxon, "non_etabli_sous_positionnement", contraint))
  # Différences, R2 et distance sur la table positionnée (mu_pos = mu^,
  # q_pos = 1 - exp(-mu^) ; M309).
  remplacer("wilcoxon", "effectif",
            paste("descriptif : n = nombre de cellules retenues où la différence d = D / E^c - mu_pos (= mu^ - mu_pos),",
                  "mu_pos taux de la table positionnée (colonne taux_positionne), est non nulle", zero))
  remplacer("wilcoxon", "groupes_ex_aequo", "descriptif : nombre de groupes de |mu^ - mu_pos| égaux (taille >= 2)")
  remplacer("wilcoxon", "w_plus", "descriptif : somme des rangs moyens de |mu^ - mu_pos| des différences positives")
  remplacer("r2", "valeur",
            paste("descriptif, fragile : 1 - somme (mu^ - mu_pos)^2 / somme (mu^ - moyenne de mu^)^2 sur C+,",
                  "mu_pos taux de la table positionnée ; peut être négatif"))
  remplacer("distance_probabilites", "valeur",
            paste("descriptif : somme sur C+ de |q^ - q_pos|, q^ = 1 - exp(-mu^), q_pos = 1 - exp(-mu_pos) (table",
                  "positionnée ; échelle des probabilités)"))
  # Sous glm_reference (#589), règle C1 : O_b = A_b à la convergence près
  # pour un sous-groupe qui contient, pour chaque segment qu'il touche,
  # toutes les cellules retenues de ce segment ou dont ce segment est saturé.
  complet <- paste("regroupement segment, et tout sous-groupe qui contient, pour chaque segment qu'il touche, toutes",
                   "les cellules retenues de ce segment ou dont ce segment est saturé (n_s = p) : O = A à la",
                   "convergence près (équation du score de beta0), état contraint_par_positionnement ; autres",
                   "sous-groupes à cellule retenue : état non_etabli_sous_positionnement")
  remplacer("sous_groupes", "smr",
            if (glm)
              paste("descriptif : O / A du sous-groupe (cellules retenues), A attendus de la table positionnée ;",
                    complet)
            else
              paste("descriptif : O / A du sous-groupe (cellules retenues), A attendus de la table positionnée ; tout",
                    "sous-groupe à cellule retenue, regroupement segment compris : état non_etabli_sous_positionnement,",
                    sature, "si toutes ses cellules retenues sont dans des segments saturés"))
  sg <- if (glm)
          paste("relation positionnee, méthode glm_reference : non produites, table positionnée ajustée sur ces",
                "données, aucune loi du sous-groupe établie ;", complet, "; colonnes NA")
        else
          paste("relation positionnee, méthode brass : non produites, table positionnée ajustée sur ces données,",
                "aucune loi du sous-groupe établie (état non_etabli_sous_positionnement,", sature,
                "si toutes ses cellules retenues sont dans des segments saturés) ; colonnes NA")
  for (g in c("bornes_exactes", "p_valeurs", "p_valeurs_asymptotiques")) remplacer("sous_groupes", g, sg)
  texte_moteur(s)
}
STATUTS_VALIDATION_POSITIONNEE_BRASS_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de)
  statuts_validation_positionnee_ajustee_depuis(selon_etat_de(STATUTS_VALIDATION_PAR_ETAT_DE, etat_de), etat_de,
                                                "brass"))
STATUTS_VALIDATION_POSITIONNEE_GLM_REFERENCE_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de)
  statuts_validation_positionnee_ajustee_depuis(selon_etat_de(STATUTS_VALIDATION_PAR_ETAT_DE, etat_de), etat_de,
                                                "glm_reference"))

# Statuts des grandeurs selon la relation (switch explicite, F5), puis selon
# le porteur de l'état de départ etat_de (#403, F403 (d) ; sous lissee,
# vocabulaire des événements seul, #460 ; contrôlé à l'entrée sous toute
# relation, comme dans les fonctions d'étape) ; sous positionnee, selon la
# méthode du positionnement methode_positionnement (#588 ; avis de forme
# (0'') de B65, G3) : obligatoire, sans défaut, NULL hors positionnee, une
# valeur de METHODES_POSITIONNEMENT sous positionnee (erreur de
# programmation sinon).
statuts_validation <- function(relation_table, etat_de, methode_positionnement) {
  if (missing(etat_de))
    stop("statuts_validation() : etat_de absent (erreur de programmation).", call. = FALSE)
  if (!etat_de_mention_admis(etat_de))
    stop(paste("statuts_validation() : etat_de hors de la forme admise (character de longueur 1 sans attribut,",
               "valeur de ETATS_DE_MENTION) (erreur de programmation)."), call. = FALSE)
  methode <- methode_positionnement_admise(relation_table, methode_positionnement, "statuts_validation()")
  switch(relation_table,
         independante = , ajustee_hors_outil = selon_etat_de(STATUTS_VALIDATION_PAR_ETAT_DE, etat_de),
         positionnee = switch(methode,
                              smr = selon_etat_de(STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE, etat_de),
                              brass = selon_etat_de(STATUTS_VALIDATION_POSITIONNEE_BRASS_PAR_ETAT_DE, etat_de),
                              glm_reference =
                                selon_etat_de(STATUTS_VALIDATION_POSITIONNEE_GLM_REFERENCE_PAR_ETAT_DE, etat_de)),
         lissee = selon_etat_de(STATUTS_VALIDATION_LISSEE_PAR_ETAT_DE, etat_de),
         stop("statuts_validation() : relation inconnue (erreur de programmation).", call. = FALSE))
}

# --- étape `validation` sous une pondération par les montants (#633 ; ADR 0027,
# point 13.3 et annotation du 24/12/2026, (b) et (g) ; textes d'actuary du même
# jour, sans chiffre de simulation)

# Statuts des deux tables en montants, par grandeur : RAPPORT_OA_MONTANTS,
# ATTENDUS_OA_MONTANTS_POSITIONNEE (hors positionnee : texte de
# STATUTS_SMR_PONDERE) et BORNES_OA_MONTANTS selon la relation ;
# BORNES_OA_MONTANTS$positionnee_ensemble : rapport_oa_pondere seul ;
# $positionnee_sous_groupes : sous_groupes_ponderes, où deux intervalles se lisent
# côte à côte pour la partie d'un seul segment (M1209).
RAPPORT_OA_MONTANTS <- texte_moteur(c(
  independante = "descriptif : D^w / A^w, montants des événements observés sur montants attendus sous la table validée",
  ajustee_hors_outil = "descriptif : D^w / A^w, montants des événements observés sur montants attendus sous la table validée",
  positionnee = paste("descriptif : D^w / A^w, montants des événements observés sur montants attendus sous la table",
                      "positionnée ; valeur calculée, égale à 1 par construction, à l'arrondi près, pour un segment entier",
                      "et pour l'ensemble")))
ATTENDUS_OA_MONTANTS_POSITIONNEE <- texte_moteur(paste(
  "descriptif : A^w = somme sur les cellules retenues de E^w theta^w mu~, attendus de la table positionnée"))
BORNES_OA_MONTANTS <- local({
  regime_groupe <- paste("asymptotique (plus grand montant au carré négligeable devant la variance des montants",
                         "d'événements, dans le sous-groupe et dans le reste du segment)")
  non_produites <- paste("; non produites pour un segment entier ou une réunion de segments entiers",
                         "(contraint_par_positionnement), ni pour un sous-groupe de plusieurs segments dont un partiel",
                         "(bornes_non_definies) ; NA ;")
  ddl <- "non produites : nombre de paramètres estimés sur ces données non établi (ddl_non_etabli) ; NA"
  contraint <- "non produites : rapport égal à 1 par construction (contraint_par_positionnement) ; NA"
  lapply(list(
    independante = c(
      bornes_fay_feuer = paste(REGIME_MONTANTS, ": table prise telle quelle ; quantiles gamma de mêmes moyenne et variance",
                               "estimées, borne supérieure augmentée du plus grand montant, divisés par A^w ;", HORS_REGIME_FF,
                               INDEP_MONTANTS),
      bornes_asymptotiques = paste(REGIME_MONTANTS, ": table prise telle quelle ; (D^w / A^w) exp(-+ z sqrt(V) / D^w) ;",
                                   HORS_REGIME_LN, INDEP_MONTANTS)),
    ajustee_hors_outil = c(bornes_fay_feuer = ddl, bornes_asymptotiques = ddl),
    positionnee_ensemble = c(bornes_fay_feuer = contraint, bornes_asymptotiques = contraint),
    positionnee_sous_groupes = c(
      bornes_fay_feuer = paste(regime_groupe, ": partie d'un seul segment ; intervalle du rapport du sous-groupe au segment",
                               "entier, qui tient compte de l'estimation de theta^w sur les mêmes montants : quantiles de la",
                               "part p = G_b / (G_b + G_r), G_b et G_r lois gamma de mêmes moyenne et variance que les",
                               "montants d'événements du sous-groupe et du reste du segment, l'une augmentée du plus grand",
                               "montant selon la borne, divisés par part_attendus ; à montants par unité d'observation tous",
                               "égaux, intervalle binomial conditionnel des décomptes ; hors de ce régime, couverture non",
                               "garantie, le plus souvent supérieure au niveau (constat de simulation) ; il porte sur l'écart",
                               "de forme, non sur le niveau de la table ; aucune correction de multiplicité", non_produites,
                               INDEP_MONTANTS),
      bornes_asymptotiques = paste(regime_groupe, ": partie d'un seul segment ; même rapport, quotient des montants",
                                   "d'événements du sous-groupe et du reste du segment de loi approchée log-normale ; hors de ce",
                                   "régime, l'intervalle peut être beaucoup trop étroit quand les montants sont dispersés",
                                   "(constat de simulation) ; non défini sans événement dans le sous-groupe ou dans le reste ;",
                                   "il porte sur l'écart de forme, non sur le niveau de la table ; aucune correction de",
                                   "multiplicité", non_produites, INDEP_MONTANTS))), texte_moteur)
})
AUTRES_SOUS_GROUPES_MONTANTS <- texte_moteur(c(
  part_attendus = paste("descriptif : pi, part du sous-groupe dans les attendus pondérés de son segment ; NA hors d'une partie",
                        "d'un seul segment"),
  concentration_montant_reste = paste("descriptif : w_M^2 / V du reste du segment ; aucun seuil ; NA hors d'une partie d'un",
                                      "seul segment, ou sans événement dans le reste")))
# Hypothèses des intervalles en montants, à la place de l'hypothèse nulle.
HYPOTHESE_VALIDATION_PONDEREE <- texte_moteur(paste(
  "Aucune hypothèse nulle n'est testée : construction pondérée par les montants. Hypothèses des intervalles pondérés :",
  "montants connus avant l'exposition qu'ils pondèrent, troncature à gauche et censure non informatives, unités",
  "d'observation indépendantes (les têtes ; les contrats, sans identifiant de tête) ; cellule [x, x+1) de la convention",
  "dernier_anniversaire."))

# parametres$statuts_montants (table, grandeur, statut) : une ligne par colonne de
# rapport_oa_pondere, puis de sous_groupes_ponderes, dans l'ordre des colonnes,
# clés et etat exclus. `par_tete` : montants d'une même tête sommés ; sinon, ajout
# de SANS_TETE aux bornes produites et aux grandeurs que la somme des carrés
# détermine, reste du segment compris.
statuts_validation_montants <- function(relation_table, par_tete) {
  positionnee <- identical(relation_table, "positionnee")
  bornes <- c(borne_inf_fay_feuer = "bornes_fay_feuer", borne_sup_fay_feuer = "bornes_fay_feuer",
              borne_inf_asymptotique = "bornes_asymptotiques", borne_sup_asymptotique = "bornes_asymptotiques")
  lignes <- function(table, jeu, groupes) {
    textes <- c(texte_moteur(statuts_sommes_montants("des cellules retenues")),
                attendus_ponderes = if (positionnee) ATTENDUS_OA_MONTANTS_POSITIONNEE
                                    else STATUTS_SMR_PONDERE[["attendus_ponderes"]],
                AUTRES_SOUS_GROUPES_MONTANTS, rapport_oa = RAPPORT_OA_MONTANTS[[relation_table]],
                BORNES_OA_MONTANTS[[jeu]])
    g <- c("evenements", "evenements_ponderes", "attendus_ponderes", "somme_carres_montants", "montant_maximal",
           if (groupes) "part_attendus", "rapport_oa", names(bornes), "concentration_montant",
           if (groupes) "concentration_montant_reste", "deces_effectifs")
    borne <- g %in% names(bornes)
    s <- unname(textes[ifelse(borne, bornes[g], g)])
    if (!par_tete) {
      ajout <- ifelse(borne, "bornes", sub("_reste$", "", g))
      k <- ajout %in% names(SANS_TETE) & (!borne | jeu %in% c("independante", "positionnee_sous_groupes"))
      s[k] <- paste(s[k], texte_moteur(SANS_TETE)[ajout[k]])
    }
    data.frame(table = table, grandeur = g, statut = s, stringsAsFactors = FALSE)
  }
  rbind(lignes("rapport_oa_pondere", if (positionnee) "positionnee_ensemble" else relation_table, FALSE),
        lignes("sous_groupes_ponderes", if (positionnee) "positionnee_sous_groupes" else relation_table, TRUE))
}

# Méthode du positionnement lue sous la relation positionnee (#588, G3) :
# methode_positionnement obligatoire (absent : erreur de programmation),
# NULL hors positionnee, chaîne de METHODES_POSITIONNEMENT sous positionnee ;
# `appelant` préfixe le message. Rend la méthode (chaîne) sous positionnee,
# NULL sinon.
methode_positionnement_admise <- function(relation_table, methode_positionnement, appelant) {
  if (missing(methode_positionnement))
    stop(sprintf("%s : methode_positionnement absent (erreur de programmation).", appelant), call. = FALSE)
  if (identical(relation_table, "positionnee")) {
    if (!is.character(methode_positionnement) || length(methode_positionnement) != 1L ||
        !(methode_positionnement %in% METHODES_POSITIONNEMENT))
      stop(sprintf(paste("%s : methode_positionnement hors de METHODES_POSITIONNEMENT sous la relation positionnee",
                         "(erreur de programmation)."), appelant), call. = FALSE)
    return(methode_positionnement)
  }
  if (!is.null(methode_positionnement))
    stop(sprintf("%s : methode_positionnement non NULL hors de la relation positionnee (erreur de programmation).",
                 appelant), call. = FALSE)
  NULL
}

# Forme des tranches d'âge (tranches_age_invalides) et du nombre de
# réplications (replications_invalides), sous le module de l'étape `etape`
# (`validation` ou `homogeneite`, #168 ; extraites de
# controler_parametres_validation(), messages inchangés). plage_ages est déjà
# contrôlée (controler_plage_ages()). Rendent TRUE, invisible.
ETAPES_TRANCHES_REPLICATIONS <- c("validation", "homogeneite")
# Le suivi d'expérience (#658) n'appelle que controler_replications() : ses
# tranches n'ont pas de plage d'âges (ADR 0029, point 9.1).
ETAPES_REPLICATIONS <- c(ETAPES_TRANCHES_REPLICATIONS, "suivi")
controler_tranches_age <- function(tranches_age, plage_ages, etape) {
  if (!(etape %in% ETAPES_TRANCHES_REPLICATIONS))
    stop("controler_tranches_age() : étape inconnue (erreur de programmation).", call. = FALSE)
  if (!valeurs_entieres_double(tranches_age) || !length(tranches_age) || is.unsorted(tranches_age, strictly = TRUE) ||
      tranches_age[1L] != plage_ages[1L] || tranches_age[length(tranches_age)] > plage_ages[2L])
    refuser(etape, "tranches_age_invalides",
            formuler(paste("Les tranches d'âge (tranches_age) doivent être les bornes inférieures, vecteur double sans",
                           "attribut de valeurs entières strictement croissantes, la première égale au minimum de",
                           "plage_ages, la dernière au plus égale à son maximum (un integer est refusé).")),
            list(tranches_age = tranches_age))
  invisible(TRUE)
}
controler_replications <- function(replications, etape) {
  if (!(etape %in% ETAPES_REPLICATIONS))
    stop("controler_replications() : étape inconnue (erreur de programmation).", call. = FALSE)
  if (!valeurs_entieres_double(replications) || length(replications) != 1L || replications < 1 ||
      replications > .Machine$integer.max)
    refuser(etape, "replications_invalides",
            formuler(paste("Le nombre de réplications de Monte-Carlo (replications) doit être un nombre double unique,",
                           "sans attribut, entier, au moins 1 et au plus 2147483647, sans défaut (un integer est",
                           "refusé).")),
            list(replications = replications))
  invisible(TRUE)
}

# Contrôle les paramètres propres à l'étape `validation` (valeurs ; les noms
# sont contrôlés par valider_plan()), dans l'ordre du catalogue. Forme exacte
# (#23) : type de base exact, aucun attribut, sinon refus sous le motif du
# paramètre ; un integer reçu pour plage_ages, tranches_age ou replications
# est refusé (M257). Clé et plage : controler_cle_table() et
# controler_plage_ages() (modules positionnement et exposition, sous le
# module validation ; #167, F2 ; ADR 0017, point 10.1). Puis, sous la relation positionnee (#167, F5), refus
# inter-étapes, dans l'ordre : positionnement_absent (étape positionnement
# absente du plan) ; plage_ages_differente_positionnement ;
# table_reference_differente_positionnement (la table validée est la table
# positionnée sur cette référence, sur cette plage : la contrainte
# somme A = O et les lois conditionnelles n'en tiennent qu'à ce prix).
# `positionnement` : paramètres de l'étape positionnement du plan (déjà
# contrôlés par valider_plan()), ou NULL si elle est absente (défaut NULL,
# comme `lissage` : omis sous positionnee, un appel direct reçoit le refus
# positionnement_absent, non une erreur R générique ; #240). Sous la
# relation lissee (#224 ; ADR 0017, point 15), dans l'ordre : lissage_absent
# (étape lissage absente du plan) ; plage_ages_differente_lissage (les ddl
# effectifs sont ceux du lissage sur ses cellules). `lissage` : paramètres de
# l'étape lissage du plan, ou NULL si elle est absente (défaut NULL : un
# appel direct hors lissee peut l'omettre, comme `positionnement` hors
# positionnee) ; lu sous la seule relation
# lissee. `table_reference` : absent (missing()) quand le plan ne le porte
# pas (paramètre conditionnel à relation_table, ADR 0017, point 3.4 ; sa
# présence est contrôlée par controler_parametres_condition()) ; sa forme
# n'est contrôlée que s'il est passé ; absent sous positionnee : erreur de
# programmation préfixée. Rend TRUE, invisible.
controler_parametres_validation <- function(table_reference, relation_table, plage_ages, tranches_age, niveau,
                                            replications, positionnement = NULL, lissage = NULL) {
  if (!missing(table_reference)) controler_cle_table(table_reference, "validation")
  controler_relation_table(relation_table)
  controler_plage_ages(plage_ages, "validation")
  controler_tranches_age(tranches_age, plage_ages, "validation")
  if (!niveau_admis(niveau))
    refuser("validation", "niveau_invalide",
            formuler(paste("Le niveau de confiance doit \u00eatre un nombre (double) unique, sans attribut, fini,",
                           "strictement sup\u00e9rieur \u00e0 0 et au plus \u00e9gal \u00e0 1 \u2212 2\u207b\u2075\u00b2",
                           "(0,9999999999999998) : entre cette valeur et 1, (1 + niveau)/2 s'arrondit \u00e0 1 en double pr\u00e9cision",
                           "et, dans certaines \u00e9tapes, une borne d'intervalle ne serait plus celle du niveau d\u00e9clar\u00e9.")),
            list(niveau = niveau))
  controler_replications(replications, "validation")
  if (identical(relation_table, "positionnee")) {
    if (is.null(positionnement))
      refuser("validation", "positionnement_absent",
              formuler(paste("La relation « positionnee » valide la table positionnée de cette construction : l'étape",
                             "positionnement doit figurer au plan (avant l'étape validation).")),
              list(relation_table = relation_table))
    if (!identical(plage_ages, positionnement[["plage_ages"]]))
      refuser("validation", "plage_ages_differente_positionnement",
              formuler(paste("Relation « positionnee » : la plage d'âges de la validation (%d à %d) doit être celle du",
                             "positionnement (%d à %d) : theta est estimé sur les cellules de cette plage, et les lois",
                             "conditionnelles des tests n'en tiennent qu'à ce prix (les tranches d'âge restent libres)."),
                       as.integer(plage_ages[1L]), as.integer(plage_ages[2L]),
                       as.integer(positionnement[["plage_ages"]][1L]), as.integer(positionnement[["plage_ages"]][2L])),
              list(plage_ages = plage_ages, plage_ages_positionnement = positionnement[["plage_ages"]]))
    if (missing(table_reference))
      stop(paste("controler_parametres_validation() : table_reference absent sous la relation positionnee (paramètre",
                 "conditionnel requis, contrôlé par controler_parametres_condition() ; erreur de programmation)."),
           call. = FALSE)
    if (!identical(table_reference, positionnement[["table_reference"]]))
      refuser("validation", "table_reference_differente_positionnement",
              formuler(paste("Relation « positionnee » : la clé de table de la validation (« %s ») doit être celle du",
                             "positionnement (« %s ») : elle désigne la référence de la table positionnée validée."),
                       citer(table_reference), citer(positionnement[["table_reference"]])),
              list(table_reference = table_reference,
                   table_reference_positionnement = positionnement[["table_reference"]]))
  }
  if (identical(relation_table, "lissee")) {
    if (is.null(lissage))
      refuser("validation", "lissage_absent",
              formuler(paste("La relation « lissee » valide la table lissée de cette construction : l'étape lissage",
                             "doit figurer au plan (avant l'étape validation).")),
              list(relation_table = relation_table))
    if (!identical(plage_ages, lissage[["plage_ages"]]))
      refuser("validation", "plage_ages_differente_lissage",
              formuler(paste("Relation « lissee » : la plage d'âges de la validation (%d à %d) doit être celle du",
                             "lissage (%d à %d) : les degrés de liberté effectifs sont ceux du lissage sur ses",
                             "cellules (les tranches d'âge restent libres)."),
                       as.integer(plage_ages[1L]), as.integer(plage_ages[2L]),
                       as.integer(lissage[["plage_ages"]][1L]), as.integer(lissage[["plage_ages"]][2L])),
              list(plage_ages = plage_ages, plage_ages_lissage = lissage[["plage_ages"]]))
  }
  invisible(TRUE)
}

# Forme et domaine de la relation entre la table et les observations
# (relation_table_invalide), paramètre gouvernant de l'étape `validation`
# (ADR 0017, point 3.4 ; #224) : appelée par valider_plan() avant le contrôle
# de présence des paramètres conditionnels (controler_parametres_condition())
# et par controler_parametres_validation(), à sa place, pour qu'un appel
# direct reste complet. Rend TRUE, invisible.
controler_relation_table <- function(relation_table) {
  if (!chaine_unique(relation_table) || !(relation_table %in% names(RELATIONS_TABLE)))
    refuser("validation", "relation_table_invalide",
            formuler(paste("La relation entre la table et les observations (relation_table) doit être une chaîne",
                           "unique, sans attribut, prise dans %s, sans défaut (ADR 0015, point 7.1)."),
                     liste_guillemets(names(RELATIONS_TABLE))),
            list(relation_table = relation_table))
  invisible(TRUE)
}

# P(X < l) + P(X > u), X ~ Poisson(A), par cellule (bornes réelles ou
# entières ; ppois d'un argument négatif vaut 0).
probabilite_hors <- function(A, l, u)
  stats::ppois(ceiling(l) - 1, A) + stats::ppois(floor(u), A, lower.tail = FALSE)
# Même probabilité sous X ~ Bin(n, p) (relation positionnee : loi
# conditionnelle D_c | O_s ; pbinom d'un argument négatif vaut 0).
probabilite_hors_binomiale <- function(n, p, l, u)
  stats::pbinom(ceiling(l) - 1, n, p) + stats::pbinom(floor(u), n, p, lower.tail = FALSE)

# Loi exacte du nombre total de suites R sur des séquences indépendantes
# (S7), conditionnellement à (n1, n2) par séquence, tous les ordres
# équiprobables : P(R = 2k) = 2 C(n1-1, k-1) C(n2-1, k-1) / C(n, n1) ;
# P(R = 2k+1) = [C(n1-1, k-1) C(n2-1, k) + C(n1-1, k) C(n2-1, k-1)] / C(n, n1) ;
# R = 1 si une seule modalité, 0 si la séquence est vide ; convolution
# directe. Rend le vecteur P(R = 0), P(R = 1)...
loi_runs <- function(n1, n2) {
  convoluer_lois_runs(lapply(seq_along(n1), function(s) {
    a <- n1[s]; b <- n2[s]; n <- a + b
    p <- numeric(n + 1L)
    if (!n) p[1L] <- 1
    else if (!a || !b) p[2L] <- 1
    else {
      r <- 2:n
      k <- r %/% 2
      lc <- lchoose(n, a)
      pair <- log(2) + lchoose(a - 1, k - 1) + lchoose(b - 1, k - 1) - lc
      impair <- exp(lchoose(a - 1, k - 1) + lchoose(b - 1, k) - lc) + exp(lchoose(a - 1, k) + lchoose(b - 1, k - 1) - lc)
      p[r + 1L] <- ifelse(r %% 2 == 0, exp(pair), impair)
    }
    p
  }))
}

# Loi d'une somme de nombres de suites indépendants, d'après leurs lois
# (vecteurs P(R = 0), P(R = 1)...) : convolution directe, dans leur ordre.
convoluer_lois_runs <- function(lois) {
  loi <- 1
  for (p in lois) {
    v <- numeric(length(loi) + length(p) - 1L)
    for (j in seq_along(p)) {
      ix <- j - 1L + seq_along(loi)
      v[ix] <- v[ix] + loi * p[j]
    }
    loi <- v
  }
  loi
}

# Loi des suites après ajustement (#650 ; M1335 ; spécification du 01/01/2027,
# § 5.2) : au lieu d'ordres équiprobables, chaque signe est positif avec la
# probabilité propre à sa cellule, P(X_c > A_c), X_c de loi de Poisson de moyenne
# A_c, attendus tenus pour connus, conditionnellement à (n+, n-) par séquence.
#
# Log-cotes ln P(X > A) - ln P(X < A), à la tolérance de signe_residu() : X est
# positif si X > A (1 + TOLERANCE_RESIDU_NUL), négatif si X < A (1 -
# TOLERANCE_RESIDU_NUL) ; un A entier à l'arrondi près ne change donc pas de côté.
# Logarithmes de ppois() : finis pour tout A > 0, même infime.
cotes_signes <- function(A) {
  if (any(!(A > 0)))
    stop("cotes_signes() : attendu nul d'une cellule de résidu non nul (erreur de programmation).", call. = FALSE)
  stats::ppois(floor(A * (1 + TOLERANCE_RESIDU_NUL)), A, lower.tail = FALSE, log.p = TRUE) -
    stats::ppois(ceiling(A * (1 - TOLERANCE_RESIDU_NUL)) - 1, A, log.p = TRUE)
}
# Loi du nombre de suites d'une séquence, sachant que n1 de ses signes sont
# positifs ; cotes : log-cotes de ses cellules de résidu non nul, par âge
# croissant. Vecteur P(R = 0), P(R = 1)... Ajouter une constante aux cotes ne
# change pas cette loi (résultat exact) : elle est prise telle que l'espérance du
# nombre de positifs soit n1, leur nombre le plus probable, ce qui évite un
# dénominateur nul en double ; sa valeur, donc la tolérance de uniroot(), est
# sans effet au-delà de l'arrondi. Récurrence sur les cellules : neg et pos,
# probabilités selon le signe de la dernière cellule, le nombre de suites (lignes)
# et le nombre de positifs (colonnes, à partir de 0).
loi_runs_sequence <- function(cotes, n1) {
  n <- length(cotes)
  if (!n) return(1)
  if (!n1 || n1 == n) return(c(0, 1))
  centre <- stats::qlogis(n1 / n)
  constante <- stats::uniroot(function(u) sum(stats::plogis(cotes + u)) - n1,
                              c(centre - max(cotes) - 1, centre - min(cotes) + 1))$root
  p <- stats::plogis(cotes + constante)
  q <- stats::plogis(-(cotes + constante))
  K <- min(2 * min(n1, n - n1) + 1, n)
  neg <- pos <- matrix(0, K, n1 + 1)
  neg[1L, 1L] <- q[1L]
  pos[1L, 2L] <- p[1L]
  suite <- function(m) rbind(0, m[-K, , drop = FALSE])
  for (k in 2:n) {
    suivant <- cbind(0, (pos + suite(neg))[, -(n1 + 1), drop = FALSE]) * p[k]
    neg <- (neg + suite(pos)) * q[k]
    pos <- suivant
  }
  loi <- neg[, n1 + 1] + pos[, n1 + 1]
  c(0, loi / sum(loi))
}
# Lois des séquences, dans leur ordre ; cellules rangées par séquence puis âge,
# résidus nuls retirés (signe = 0).
lois_runs_attendus <- function(signe, A, sequence)
  lapply(split(seq_along(A), match(sequence, unique(sequence))), function(i) {
    i <- i[signe[i] != 0]
    loi_runs_sequence(cotes_signes(A[i]), sum(signe[i] > 0))
  })
# Espérance et variance de la somme R des nombres de suites, et écart de R
# observé à l'espérance. Moments pris autour de la valeur la plus probable de
# chaque séquence : quand R est presque certain (attendus infimes), un moment
# calculé autour de 0 perdrait l'écart et la variance dans l'arrondi, et leur
# rapport serait quelconque.
moments_lois_runs <- function(lois, R) {
  m <- vapply(lois, function(l) {
    mode <- which.max(l) - 1
    d <- seq_along(l) - 1 - mode
    c(mode, sum(d * l), sum(d^2 * l) - sum(d * l)^2)
  }, numeric(3L))
  list(esperance = sum(m[1L, ]) + sum(m[2L, ]), variance = sum(m[3L, ]), ecart = R - sum(m[1L, ]) - sum(m[2L, ]))
}

# Rangs signés (S8) sur les différences d : zéros retirés et décomptés ;
# rangs moyens des |d| (ex aequo par égalité exacte) ; w+ ; variance corrigée
# des ex aequo ; z avec correction de continuité (forme de wilcox.test,
# correct = TRUE) ; z = 0 si aucune différence non nulle.
wilcoxon_rangs <- function(d) {
  nz <- d[d != 0]
  n <- length(nz)
  if (!n) return(list(effectif = 0, nuls = length(d), groupes = 0, w = 0, variance = 0, z = 0, ex_aequo = FALSE))
  a <- abs(nz)
  w <- sum(rank(a)[nz > 0])
  t <- tabulate(match(a, unique(a)))
  v <- n * (n + 1) * (2 * n + 1) / 24 - sum(t^3 - t) / 48
  c0 <- w - n * (n + 1) / 4
  list(effectif = n, nuls = length(d) - n, groupes = sum(t > 1L), w = w, variance = v,
       z = (c0 - sign(c0) * 0.5) / sqrt(v), ex_aequo = any(t > 1L))
}

# Signe d'un résidu r = D - A (vecteur ou matrice, A recyclé par colonne) :
# 0 si |r| <= TOLERANCE_RESIDU_NUL x A, sinon sign(r) ; seul ensemble de zéros
# des signes, des suites et de Wilcoxon, pour l'observé comme pour les
# répliques (M1 de l'audit de #4).
signe_residu <- function(r, A) {
  s <- sign(r)
  s[abs(r) <= TOLERANCE_RESIDU_NUL * A] <- 0
  s
}

# Groupes de cellules sur lesquels X2 et G2 de Monte-Carlo sont formés (#667 ;
# spécification du 01/01/2027, § 4.2 ; ADR 0015, annotation du même jour, (b)) :
# sans regroupement, une cellule de très faible attendu, où un événement
# interrompt l'exposition, donne un terme (D - A)^2 / A très grand.
#   A : attendus des cellules retenues, rangées par séquence, puis par âge
#   croissant ; sequence : séquence de chaque cellule ; seuil : attendus au moins
#   réunis par groupe. Les groupes ne dépendent que de A, jamais des événements.
# Dans chaque séquence, de l'âge le plus élevé au plus bas, un groupe se ferme dès
# que son cumul atteint le seuil ; le reste, aux âges les plus bas, rejoint le
# dernier groupe fermé de la séquence. Les séquences dont le total est sous le
# seuil sont réunies entières, dans leur ordre, par la même règle ; leur reste
# rejoint le dernier de leurs groupes, à défaut le dernier groupe formé par les
# autres séquences. Si rien n'atteint le seuil : un seul groupe. Deux cellules qui
# se suivent sont voisines même si des âges manquent entre elles. Rend le numéro de
# groupe de chaque cellule (integer, 1 à G : groupes des séquences, puis des
# séquences réunies). Le seuil est atteint dès que le cumul est au moins égal à
# seuil x (1 - TOLERANCE_SEUIL_REGROUPEMENT).
regrouper_cellules <- function(A, sequence, seuil) {
  atteint <- seuil * (1 - TOLERANCE_SEUIL_REGROUPEMENT)
  groupe <- integer(length(A))
  g <- 0L
  reste <- list()
  for (i in split(seq_along(A), match(sequence, unique(sequence)))) {
    premier <- g + 1L
    cumul <- 0
    for (k in rev(i)) {
      cumul <- cumul + A[k]
      groupe[k] <- g + 1L
      if (cumul >= atteint) {
        g <- g + 1L
        cumul <- 0
      }
    }
    if (g < premier) reste[[length(reste) + 1L]] <- i
    else groupe[i] <- pmin(groupe[i], g)
  }
  cumul <- 0
  for (i in reste) {
    cumul <- cumul + sum(A[i])
    groupe[i] <- g + 1L
    if (cumul >= atteint) {
      g <- g + 1L
      cumul <- 0
    }
  }
  # Reste final : le dernier groupe formé, quelle que soit l'étape ; sans aucun
  # groupe, toutes les cellules en forment un seul.
  pmin(groupe, max(g, 1L))
}

# Statistiques des tests de Monte-Carlo (M253, point 1 : « observé et
# répliques passent par la même fonction »), pour chaque colonne de la
# matrice Dm (cellules de C+ x jeux), cellules rangées par séquence puis âge ;
# debut : indice de la première ligne de la séquence de chaque ligne ; groupe :
# groupes de regrouper_cellules(), NULL là où aucune réplication n'existe. Rend
# list(khi2, deviance, signes = (n+ - n-) / sqrt(n) (0 si n = 0), runs = R,
# wilcoxon = z (0 si n = 0)) et, si `groupe` est donné, khi2_regroupe et
# deviance_regroupee (X2 et G2 des sommes par groupe), un élément par colonne.
statistiques_test <- function(Dm, A, Ec, mu, debut, groupe = NULL) {
  n <- nrow(Dm)
  r <- Dm - A
  l <- Dm * log(Dm / A)
  l[Dm == 0] <- 0
  sg <- signe_residu(r, A)
  pos <- colSums(sg > 0); neg <- colSums(sg < 0); nn <- pos + neg
  signes <- numeric(ncol(Dm))
  signes[nn > 0] <- (pos[nn > 0] - neg[nn > 0]) / sqrt(nn[nn > 0])
  # Suites : une ligne non nulle ouvre une suite si aucune ligne non nulle ne
  # la précède dans sa séquence, ou si la précédente non nulle est de signe
  # différent (zéros retirés, séquence recousue).
  dernier <- matrix(apply((sg != 0) * seq_len(n), 2L, cummax), nrow = n)
  prec <- rbind(0, dernier[-n, , drop = FALSE])
  valide <- prec >= debut & prec > 0
  sg_prec <- numeric(length(sg))
  sg_prec[valide] <- sg[(col(sg)[valide] - 1) * n + prec[valide]]
  nouveau <- sg != 0 & (!valide | sg_prec != sg)
  d <- Dm / Ec - mu
  d[sg == 0] <- 0
  # Terme de X2 0/0 (A = 0 par sous-dépassement sous un positionnement
  # ajusté, D = 0) posé à 0 : approximation numérique, le terme exact valant
  # l'attendu exact, positif, inférieur à E^c 2^-1075 ; 0 est le produit en
  # double de E^c par la force arrondie à 0, à au plus de l'ordre du plus
  # petit sous-normal du terme exact (#597, A1).
  x2 <- r^2 / A
  x2[Dm == 0 & A == 0] <- 0
  c(list(khi2 = colSums(x2), deviance = 2 * colSums(l - r), signes = signes, runs = colSums(nouveau),
         wilcoxon = vapply(seq_len(ncol(d)), function(j) wilcoxon_rangs(d[, j])$z, 0)),
    if (!is.null(groupe)) {
      Dg <- rowsum(Dm, groupe, reorder = TRUE)
      Ag <- as.numeric(rowsum(A, groupe, reorder = TRUE))
      lg <- Dg * log(Dg / Ag)
      lg[Dg == 0] <- 0
      list(khi2_regroupe = unname(colSums((Dg - Ag)^2 / Ag)), deviance_regroupee = unname(2 * colSums(lg - (Dg - Ag))))
    })
}

# Réplications de Monte-Carlo (M253, point 1 ; avis (0'')) : B jeux D* ~
# Poisson(A) (cellules de C+), tirés sous sous_graine(graine) par blocs de
# colonnes à la suite (ELEMENTS_BLOC_REPLICATIONS), chaque bloc réduit par
# `statistiques` (fonction d'une matrice, rendant une liste de vecteurs, un
# élément par colonne) ; un seul jeu de B réplications sert à toutes les
# statistiques. Rend la liste des vecteurs concaténés (longueur B).
replications_poisson <- function(A, B, graine, statistiques, elements_bloc = ELEMENTS_BLOC_REPLICATIONS) {
  n <- length(A)
  taille <- max(1, floor(elements_bloc / max(1, n)))
  sous_graine(graine, {
    morceaux <- list()
    fait <- 0
    while (fait < B) {
      m <- min(taille, B - fait)
      Dm <- matrix(stats::rpois(n * m, A), nrow = n)
      morceaux[[length(morceaux) + 1L]] <- statistiques(Dm)
      fait <- fait + m
    }
    stats::setNames(lapply(names(morceaux[[1L]]), function(k) unlist(lapply(morceaux, `[[`, k), use.names = FALSE)),
                    names(morceaux[[1L]]))
  })
}

# Réplications multinomiales conditionnelles par groupe (F3 ; #167,
# spécification, § 8 : le groupe est le segment pour p = 1 ; la cellule ou
# la strate pour #168) : B jeux D*, chaque groupe g tiré selon la loi
# multinomiale (effectifs[g] ; poids du groupe / leur somme), de sorte que
# la somme de D* sur le groupe vaut exactement effectifs[g] dans chaque
# réplique. `groupe` : indice de groupe de chaque cellule (1..G, G =
# length(effectifs)) ; `poids` : poids positifs des cellules (attendus).
# Ordre de tirage fixé : réplique par réplique, puis groupe par groupe dans
# l'ordre des indices, un appel rmultinom(1, effectifs[g], pi_g) chacun, sous
# sous_graine(graine) ; les répliques sont réduites par blocs de colonnes
# (ELEMENTS_BLOC_REPLICATIONS) par `statistiques`, comme
# replications_poisson() ; l'ordre réplique par réplique rend les tirages
# indépendants du découpage en blocs. Rend la liste des vecteurs concaténés
# (longueur B). Un groupe sans cellule n'est admis que d'effectif nul (il
# est sauté, sans tirage) : d'effectif positif, ses décès n'auraient aucune
# cellule où se répartir (erreur de programmation, contrôlée avant tout
# tirage). Un effectif au-delà de .Machine$integer.max (size de rmultinom())
# est aussi une erreur de programmation : les appelants rangent le total des
# événements en integer avant tout tirage (#348). Un poids non fini (NaN
# compris) ou une somme de poids d'un groupe non finie est aussi une erreur
# de programmation (#353) pour les appelants de l'homogénéité, qui tirent
# sur des expositions dont le total est gardé à l'étape exposition
# (LIMITE_SOMMES_DOUBLE, M579). L'appelant positionnee de
# statistiques_validation() tire sur les attendus Ar = theta^ A, que
# LIMITE_SOMMES_DOUBLE ne couvre pas : ils sont gardés par le refus
# attendus_hors_plage (attendus_cellules(), #360). Chaque A retenu est dans
# PLAGE_ATTENDUS = [1e-100, 1e100], theta^ = O_s / A_s avec O_s > 0
# (positionnement_sans_deces) et A_s <= n 1e100 (n cellules) : Ar est
# compris entre O_s 1e-100 / (n 1e100) et O_s, fini et positif. Sur ce chemin
# aussi, l'erreur « poids ou effectifs invalides » est une erreur de
# programmation.
replications_multinomiales <- function(poids, groupe, effectifs, B, graine, statistiques,
                                       elements_bloc = ELEMENTS_BLOC_REPLICATIONS) {
  n <- length(poids)
  G <- length(effectifs)
  if (length(groupe) != n || anyNA(groupe) || any(groupe < 1L | groupe > G) || !all(is.finite(poids)) ||
      any(!(poids > 0)) || anyNA(effectifs) || any(effectifs < 0) || any(effectifs > .Machine$integer.max))
    stop("replications_multinomiales() : groupes, poids ou effectifs invalides (erreur de programmation).",
         call. = FALSE)
  idx <- lapply(seq_len(G), function(g) which(groupe == g))
  if (any(!lengths(idx) & effectifs > 0))
    stop("replications_multinomiales() : groupe d'effectif positif sans cellule (erreur de programmation).",
         call. = FALSE)
  if (!all(is.finite(vapply(idx, function(i) sum(poids[i]), numeric(1L)))))
    stop("replications_multinomiales() : somme des poids d'un groupe non finie (erreur de programmation).",
         call. = FALSE)
  pi_g <- lapply(idx, function(i) poids[i] / sum(poids[i]))
  taille <- max(1, floor(elements_bloc / max(1, n)))
  sous_graine(graine, {
    morceaux <- list()
    fait <- 0
    while (fait < B) {
      m <- min(taille, B - fait)
      Dm <- matrix(0, nrow = n, ncol = m)
      for (j in seq_len(m)) for (g in seq_len(G))
        if (length(idx[[g]])) Dm[idx[[g]], j] <- stats::rmultinom(1L, effectifs[g], pi_g[[g]])
      morceaux[[length(morceaux) + 1L]] <- statistiques(Dm)
      fait <- fait + m
    }
    stats::setNames(lapply(names(morceaux[[1L]]), function(k) unlist(lapply(morceaux, `[[`, k), use.names = FALSE)),
                    names(morceaux[[1L]]))
  })
}

# Support {k : dbinom(k, n, p) > 0 en double} de Bin(n, p), sans former
# dbinom(0:n) (#350, règle (A) de la spécification d'actuary-approfondi,
# M580) : c(a, b), bornes entières du support. p = 0 ou n = 0 : c(0, 0) ;
# p = 1 : c(n, n) ; sinon bisection de chaque côté du mode m = (n + 1) p
# arrondi à l'entier inférieur, borné à [0, n], sur le prédicat dbinom(k, n,
# p) > 0 : O(log n) évaluations scalaires, aucune allocation proportionnelle
# à n. Statut de la contiguïté : en arithmétique réelle, le support de
# Bin(n, p), 0 < p < 1, est {0..n} ; la loi est log-concave, donc
# unimodale, et tout {k : f(k) > s} est un intervalle. Si dbinom() était
# correctement arrondie, {k : dbinom(k, n, p) > 0} serait donc exactement un
# intervalle, ce que suppose la bisection ; elle ne l'est pas : la
# contiguïté en double est mesurée, non démontrée. Seuil : l'arrondi à zéro,
# sous 2^-1075 (environ 2,5e-324, moitié du plus petit dénormalisé positif).
# Sur 44
# frontières (n de 1e6 à 2^31 - 1, p de 1e-6 à 1 - 1e-6), toutes à
# log-densité d'environ -745, pente de log dbinom entre voisins >= 1,65e-3
# contre un bruit de calcul <= 1,3e-12 (mesuré le 23/11/2026, actuary) ;
# selon la même mesure, un défaut éventuel n'omettrait qu'une masse
# < 1e-316, sans effet sur aucune p ni aucun verdict.
# Identité avec which(dbinom(0:n, n, p) > 0) mesurée sur 240 cas, n <= 5e6
# (spécification, § 2). Un mode de densité nulle en double est
# une erreur de programmation (inatteignable : P(X = m) >= 1 / (n + 1)).
support_binomiale <- function(n, p) {
  if (n == 0 || p == 0) return(c(0, 0))
  if (p == 1) return(c(n, n))
  positive <- function(k) stats::dbinom(k, n, p) > 0
  m <- min(n, max(0, floor((n + 1) * p)))
  if (!positive(m))
    stop("support_binomiale() : densité nulle au mode (erreur de programmation).", call. = FALSE)
  # Gauche : plus petit k de [0, m] de densité positive (dbinom(bas) = 0,
  # dbinom(haut) > 0).
  if (positive(0)) a <- 0 else {
    bas <- 0; haut <- m
    while (haut - bas > 1) {
      milieu <- floor((bas + haut) / 2)
      if (positive(milieu)) haut <- milieu else bas <- milieu
    }
    a <- haut
  }
  # Droite : plus grand k de [m, n] de densité positive (dbinom(bas) > 0,
  # dbinom(haut) = 0).
  if (positive(n)) b <- n else {
    bas <- m; haut <- n
    while (haut - bas > 1) {
      milieu <- floor((bas + haut) / 2)
      if (positive(milieu)) bas <- milieu else haut <- milieu
    }
    b <- bas
  }
  c(a, b)
}

# dbinom(k, n, p) sur le support de Bin(n, p) (support_binomiale() ; les
# valeurs hors du support sont des zéros exacts de dbinom, #350) : list(d,
# debut = première valeur de X gardée). Identique élément par élément à
# dbinom(0:n, n, p) restreint à ses valeurs non nulles.
binomiale_elaguee <- function(n, p) {
  s <- support_binomiale(n, p)
  list(d = stats::dbinom(s[1L]:s[2L], n, p), debut = s[1L])
}

# Coût de loi_somme_binomiales(n, p), calculé avant la convolution (audit
# A2) : somme sur k >= 2 de len(loi_(k-1)) x len(d_k), len(d_k) longueur
# du support de Bin(n_k, p_k) (support_binomiale() : aucun vecteur dbinom
# formé, #350), len(loi_k) = somme des len(d_j), j <= k, moins (k - 1) ; en
# O(somme des log n_s) évaluations de dbinom.
cout_convolution_binomiales <- function(n, p) {
  l <- vapply(seq_along(n), function(s) diff(support_binomiale(n[s], p[s])) + 1, 0)
  if (length(l) < 2L) return(0)
  cumul <- cumsum(l) - (seq_along(l) - 1)
  sum(cumul[-length(l)] * l[-1L])
}

# Loi d'une somme de binomiales indépendantes Bin(n_s, p_s) (F3 ; brique
# partagée avec #168) : convolution directe des dbinom élaguées
# (binomiale_elaguee()) ; approximation numérique (dbinom, sommes de
# produits). Rend la loi sur son support (#350) : le vecteur P(X = debut),
# ..., P(X = debut + longueur - 1), hors duquel P(X = k) est un zéro exact
# (aucun vecteur de longueur somme des n_s + 1 n'est formé), avec les
# attributs `debut` et `produits` (nombre de produits effectués, égal à
# cout_convolution_binomiales()). L'appelant indexe par k = debut +
# seq_along(loi) - 1.
loi_somme_binomiales <- function(n, p) {
  loi <- 1
  debut <- 0
  produits <- 0
  for (s in seq_along(n)) {
    e <- binomiale_elaguee(n[s], p[s])
    a <- e$d
    debut <- debut + e$debut
    if (s > 1L) produits <- produits + length(a) * length(loi)
    if (length(a) < length(loi)) {
      b <- a; a <- loi
    } else b <- loi
    v <- numeric(length(a) + length(b) - 1L)
    for (j in seq_along(b)) {
      ix <- j - 1L + seq_along(a)
      v[ix] <- v[ix] + a * b[j]
    }
    loi <- v
  }
  attr(loi, "debut") <- debut
  attr(loi, "produits") <- produits
  loi
}

# p-valeurs asymptotiques d'une somme X de binomiales indépendantes Bin(n_s,
# p_s) en o (#178 ; spécification (0'), M361) : approximation normale de
# moyenne mu = somme de n_s p_s et de variance sigma^2 = somme de n_s p_s (1 -
# p_s), avec correction de continuité : P(X <= o) par Phi((o + 1/2 - mu) /
# sigma), P(X >= o) par 1 - Phi((o - 1/2 - mu) / sigma) (pnorm(lower.tail =
# FALSE)), p centrale min(1, 2 min). sigma = 0 (toutes les p_s dans {0, 1})
# est inatteignable au-delà de N_MAX_PRODUITS_CONVOLUTION : erreur de
# programmation. Rend c(inferieure, superieure, centrale).
p_somme_binomiales_normale <- function(n, p, o) {
  mu <- sum(n * p)
  sigma <- sqrt(sum(n * p * (1 - p)))
  if (!isTRUE(sigma > 0))
    stop("p_somme_binomiales_normale() : variance nulle (erreur de programmation).", call. = FALSE)
  inf <- stats::pnorm((o + 0.5 - mu) / sigma)
  sup <- stats::pnorm((o - 0.5 - mu) / sigma, lower.tail = FALSE)
  c(inferieure = inf, superieure = sup, centrale = min(1, 2 * min(inf, sup)))
}

# p-valeur de Monte-Carlo (M253, point 1) : p = (1 + K) / (B + 1), K nombre
# de répliques au moins aussi extrêmes (sens superieure : T* >= T ;
# inferieure : T* <= T ; centrale : min(1, 2 min(p_inf, p_sup))) ; erreur e =
# sqrt(B p (1 - p)) / (B + 1), écart type d'une proportion, sous les sens
# superieure et inferieure ; sous le sens centrale (#666), où p est le double
# d'une proportion p/2, e = 2 sqrt(B (p/2) (1 - p/2)) / (B + 1) = sqrt(B p
# (2 - p)) / (B + 1), approchée : le minimum des deux queues et le plafond à 1
# sont ignorés, e est surestimée quand p est voisine de 1. Rend c(p, e).
pvaleur_monte_carlo <- function(t, t_rep, sens) {
  B <- length(t_rep)
  p_sup <- (1 + sum(t_rep >= t)) / (B + 1)
  p_inf <- (1 + sum(t_rep <= t)) / (B + 1)
  p <- switch(sens, superieure = p_sup, inferieure = p_inf, centrale = min(1, 2 * min(p_inf, p_sup)),
              stop("pvaleur_monte_carlo() : sens inconnu (erreur de programmation).", call. = FALSE))
  c(p = p, e = sqrt(B * p * ((if (sens == "centrale") 2 else 1) - p)) / (B + 1))
}

# Statistiques S1 à S12 sur des cellules (cœur partagé, ADR 0015, point 7.5) :
# reçoit des cellules (décès, exposition centrale, q~, état, séquence, âge),
# ne connaît pas l'origine des observations.
#   D, Ec, qx, mu, A, etat : par cellule (attendus_cellules()) ;
#   sequence : identifiant de séquence (segment x année) de chaque cellule ;
#   age : âge de chaque cellule ; niveau ;
#   relation_table : relation (RELATIONS_TABLE), lue par des switch
#   explicites sur son nom (F5) ;
#   replications, graine : Monte-Carlo (aucun tirage sous ajustee_hors_outil
#   ni sous lissee, ou si aucune cellule n'est retenue) ;
#   segment : indice de segment de chaque cellule (relation positionnee
#   seule : groupes des lois conditionnelles et des réplications
#   multinomiales ; NULL sinon). Sous positionnee, qx, mu et A sont ceux de
#   la table positionnée (theta^_s q~ sur l'échelle de la force) ;
#   somme_ddl : somme des leviers des cellules retenues (= somme des degrés
#   de liberté effectifs nu_s du lissage quand toute cellule pondérée est
#   retenue ; nombre de cellules retenues pondérées, exact, pour un segment
#   où le lissage interpole, #239 ; relation lissee seule, ddl = n - somme_ddl en double ; NULL
#   sinon). Sous
#   lissee, qx, mu et A sont ceux de la table lissée (#224) ;
#   etat_de : obligatoire, sans défaut, contrôlé par statuts_validation() : porteur de l'état de départ
#   (calculer_validation() ; #403), qui choisit le jeu de statuts
#   (statuts_validation()) ;
#   methode_positionnement : obligatoire, sans défaut, contrôlé par
#   statuts_validation() : NULL hors positionnee, méthode du positionnement
#   sous positionnee (#588 ; avis de forme (0'') de B65, G3) ;
#   parametres_estimes : relation positionnee seule, p par segment lu dans
#   etapes$positionnement$parametres$parametres_estimes (NULL sinon). Sous
#   positionnee et une méthode ajustée (brass), aucune loi conditionnelle :
#   espérances sous H0 (hors signes/esperance_positifs_h0), variance_h0,
#   fluctuation, p et erreurs de Monte-Carlo, signes et Wilcoxon (#650)
#   non_etabli_sous_positionnement, aucun tirage ; p asymptotiques de X2 et
#   G2 à n - p S ; grandeurs sous H0 du SMR global
#   non_etabli_sous_positionnement (brass), contraint_par_positionnement
#   (glm_reference, #589) ; ddl = 0 : contraint_par_positionnement l'emporte.
# Rend list(statistiques (format long, une ligne par ligne des statuts de la
# relation hors sous_groupes : statistique, grandeur, valeur, etat, statut),
# cellules (colonnes calculées par cellule), sequences (n+, n-, R par
# séquence, dans l'ordre des séquences), tirages_effectues).
statistiques_validation <- function(D, Ec, qx, mu, A, etat, sequence, age, niveau, relation_table,
                                    replications, graine, segment = NULL, somme_ddl = NULL, etat_de,
                                    methode_positionnement, parametres_estimes = NULL) {
  alpha <- 1 - niveau
  zq <- stats::qnorm(alpha / 2, lower.tail = FALSE)
  nc <- length(D)
  ret <- etat == "retenue"
  statuts <- statuts_validation(relation_table, etat_de, methode_positionnement)
  ajustee <- switch(relation_table, independante = FALSE, ajustee_hors_outil = TRUE, positionnee = FALSE, lissee = FALSE,
                    stop("statistiques_validation() : relation inconnue (erreur de programmation).", call. = FALSE))
  positionnee <- identical(relation_table, "positionnee")
  lissee <- identical(relation_table, "lissee")
  # Positionnement ajusté par maximum de vraisemblance (brass,
  # glm_reference) : aucune loi conditionnelle établie (#588, #589, G3).
  pos_ajuste <- positionnee && !identical(methode_positionnement, "smr")
  if (positionnee != !is.null(segment))
    stop("statistiques_validation() : segment requis sous la seule relation positionnee (erreur de programmation).",
         call. = FALSE)
  if (positionnee != !is.null(parametres_estimes) ||
      (positionnee && (!is.integer(parametres_estimes) || length(parametres_estimes) != 1L ||
                       is.na(parametres_estimes) || parametres_estimes < 1L)))
    stop(paste("statistiques_validation() : parametres_estimes (integer unique >= 1) requis sous la seule relation",
               "positionnee (erreur de programmation)."), call. = FALSE)
  if (lissee != !is.null(somme_ddl))
    stop("statistiques_validation() : somme_ddl requise sous la seule relation lissee (erreur de programmation).",
         call. = FALSE)
  # Cellules retenues rangées par séquence puis âge (ordre des suites).
  o <- which(ret)[order(sequence[ret], age[ret], method = "radix")]
  n <- length(o)
  Dr <- as.numeric(D[o]); Ar <- A[o]; Er <- Ec[o]; mur <- mu[o]; sr <- sequence[o]
  debut <- match(sr, sr)
  # Relation positionnee : segments des cellules retenues renumérotés
  # 1..S dans l'ordre de leur indice, O_s, pi_c = A_c / A_s (lois
  # conditionnelles, libres de theta).
  if (positionnee && n) {
    useg <- sort(unique(segment[o]))
    gr <- match(segment[o], useg)
    Os <- as.numeric(rowsum(Dr, gr, reorder = TRUE))
    pic <- Ar / as.numeric(rowsum(Ar, gr, reorder = TRUE))[gr]
    nr <- Os[gr]
  }
  mu_hat <- taux_poisson(D, Ec, niveau)$taux

  val <- list(); et <- list()
  pose <- function(s, g, v, e = "produite") {
    k <- paste(s, g, sep = "/")
    val[[k]] <<- v; et[[k]] <<- e
  }
  # Colonnes par cellule (NA hors C+).
  rep_na <- function() rep(NA_real_, nc)
  cl <- list(attendus = A, taux_brut = mu_hat, probabilite_brute = -expm1(-mu_hat), residu_reponse = rep_na(),
             residu_pearson = rep_na(), residu_deviance = rep_na(), fluctuation_inf_exacte = rep_na(),
             fluctuation_sup_exacte = rep_na(), fluctuation_inf_asymptotique = rep_na(),
             fluctuation_sup_asymptotique = rep_na())
  # Décomptes rangés en integer (#199 ; ADR 0009, point 9.6, (ii)) : n+, n- et
  # R d'une séquence sont bornés par le nombre de cellules retenues, les
  # tirages par replications (au plus .Machine$integer.max, contrôlé) ;
  # calculs en double.
  seqs <- data.frame(sequence = integer(0), positifs = integer(0), negatifs = integer(0), runs = integer(0))
  tirages <- 0L
  if (n) {
    rr <- Dr - Ar
    dev <- Dr * log(Dr / Ar); dev[Dr == 0] <- 0
    dev <- dev - rr
    cl$residu_reponse[o] <- rr
    rp <- rr / sqrt(Ar)
    # Résidu 0/0 (A = 0 par sous-dépassement, D = 0) posé à 0, sa limite
    # quand A tend vers 0 (#597, A1), comme le terme de X2 dans
    # statistiques_test().
    rp[Ar == 0 & Dr == 0] <- 0
    cl$residu_pearson[o] <- rp
    cl$residu_deviance[o] <- sign(rr) * sqrt(pmax(0, 2 * dev))
    # Probabilité hors de [l, u] sous la loi de la relation : Poisson(A_c)
    # (p = 0), binomiale conditionnelle Bin(O_s, pi_c) (positionnee, smr) ;
    # sous un positionnement ajusté, valeurs remplacées plus bas
    # (non_etabli_sous_positionnement).
    hors <- function(l, u)
      if (positionnee && !pos_ajuste) probabilite_hors_binomiale(nr, pic, l, u) else probabilite_hors(Ar, l, u)
    # S1 : décomptes au-delà de 2 et 3 (bornes A -+ k sqrt(A)) et espérances.
    for (k in 2:3) {
      lo <- Ar - k * sqrt(Ar); hi <- Ar + k * sqrt(Ar)
      pose("residus", paste0("au_dela_", k), sum(Dr < lo | Dr > hi))
      pose("residus", paste0("esperance_au_dela_", k), sum(hors(lo, hi)))
    }
    # Groupes de X2 et G2 de Monte-Carlo (#667), formés une fois, avant tout
    # tirage, sous les seules relations qui ont des réplications ; `contraint` :
    # chaque segment tient dans un seul groupe (n = S compris), D_g = A_g par
    # construction sous smr.
    replique <- !ajustee && !lissee && !pos_ajuste
    groupe <- if (replique) regrouper_cellules(Ar, sr, SEUIL_ATTENDUS_REGROUPEMENT)
    contraint <- replique && positionnee && all(groupe == groupe[match(gr, gr)])
    # Statistiques de test observées (même fonction que les répliques).
    t_obs <- statistiques_test(matrix(Dr, ncol = 1L), Ar, Er, mur, debut, groupe)
    # ddl = n - p (p = 0), n - S (un paramètre par segment positionné),
    # n - somme des leviers retenus en double (lissage, #224 ; ADR 0017,
    # point 5.5) ; NA sous ajustee_hors_outil (remplacé plus bas par
    # ddl_non_etabli).
    ddl <- switch(relation_table, independante = n - RELATIONS_TABLE[["independante"]],
                  ajustee_hors_outil = n - RELATIONS_TABLE[["ajustee_hors_outil"]],
                  positionnee = n - length(Os) * parametres_estimes,
                  lissee = n - somme_ddl,
                  stop("statistiques_validation() : relation inconnue (erreur de programmation).", call. = FALSE))
    # Relation positionnee, ddl = n - S = 0 (une cellule retenue par segment,
    # D_c = O_s : loi conditionnelle dégénérée ; audit A1) : branchement
    # explicite sur le décompte, aucun test défini, aucun tirage ; de même
    # sous un positionnement ajusté, ddl = n - p S = 0 (#588, G3).
    degenere <- positionnee && ddl == 0
    pose("khi2_pearson", "statistique", t_obs$khi2)
    pose("khi2_pearson", "ddl", ddl)
    # Variance exacte de X2 sous H0 (i), E^c tenue pour fixe (#179 ;
    # spécification (0'), M359) : moments de Poisson, somme sur C+ de
    # (2 + 1/A_c) ; moments multinomiaux conditionnels aux O_s, par segment
    # 2 (n_s - 1) + somme de 1/A_c - (n_s^2 + 2 n_s - 2) / O_s avec A_c =
    # O_s pi_c (loi des réplications ; O_s >= 1 par le refus
    # positionnement_sans_deces) ; NA sous ajustee_hors_outil (remplacé plus
    # bas par ddl_non_etabli).
    pose("khi2_pearson", "variance_h0", switch(relation_table,
      independante = sum(2 + 1 / Ar),
      ajustee_hors_outil = , lissee = NA_real_,
      positionnee = if (pos_ajuste) NA_real_ else {
        n_s <- tabulate(gr, nbins = length(Os))
        # nr * pic = O_s pi_c, l'espérance conditionnelle A_c = O_s pi_c que
        # nomment le statut et la documentation ; non remplacé par Ar =
        # theta^_s E^c mu~_c, qui ne lui est égal qu'à l'arrondi près (#200).
        inv_s <- as.numeric(rowsum(1 / (nr * pic), gr, reorder = TRUE))
        sum(2 * (n_s - 1) + inv_s - (n_s^2 + 2 * n_s - 2) / Os)
      },
      stop("statistiques_validation() : relation inconnue (erreur de programmation).", call. = FALSE)))
    # Sous lissee, ddl total n - somme des leviers retenus <
    # DDL_MIN_TESTS_LISSAGE (0 exactement quand le lissage interpole dans
    # chaque segment, #239) : aucune p des cinq tests (#241), grandeurs
    # remplacées plus bas (contraint_par_lissage) ; pchisq() non appelée,
    # un ddl négatif par arrondi y serait hors domaine ; elle admet des ddl
    # non entiers (L-b, D7).
    ddl_insuffisant <- lissee && !(ddl >= DDL_MIN_TESTS_LISSAGE)
    p_khi2 <- function(t) if (ddl_insuffisant) NA_real_ else stats::pchisq(t, ddl, lower.tail = FALSE)
    pose("khi2_pearson", "p_asymptotique", p_khi2(t_obs$khi2))
    pose("deviance", "statistique", t_obs$deviance)
    pose("deviance", "ddl", ddl)
    pose("deviance", "p_asymptotique", p_khi2(t_obs$deviance))
    if (replique) {
      pose("khi2_pearson", "groupes", max(groupe))
      pose("khi2_pearson", "statistique_regroupee", t_obs$khi2_regroupe)
      pose("deviance", "statistique_regroupee", t_obs$deviance_regroupee)
      # Espérance exacte sous H0 (i), E^c tenue pour fixe : G ; sous smr,
      # conditionnellement aux O_s, somme sur les groupes de Var(D_g | O_s) / A_g,
      # Var(D_g | O_s) = somme sur les segments de O_s P_gs (1 - P_gs), P_gs part
      # des attendus du segment s dans le groupe g.
      if (contraint) pose("khi2_pearson", "esperance_regroupee_h0", NA_real_, "contraint_par_positionnement")
      else pose("khi2_pearson", "esperance_regroupee_h0", switch(relation_table,
        independante = max(groupe),
        positionnee = {
          couple <- (groupe - 1) * length(Os) + gr
          u <- which(!duplicated(couple))
          P <- as.numeric(rowsum(pic, match(couple, couple[u]), reorder = TRUE))
          sum(Os[gr[u]] * P * (1 - P) / as.numeric(rowsum(Ar, groupe, reorder = TRUE))[groupe[u]])
        },
        stop("statistiques_validation() : relation sans réplications (erreur de programmation).", call. = FALSE)))
    }
    # S4 : SMR global.
    O <- sum(Dr); At <- sum(Ar)
    sm <- smr_poisson(O, At, niveau)
    pose("smr", "observes", O); pose("smr", "attendus", At); pose("smr", "smr", sm$smr); pose("smr", "ecart", O - At)
    if (positionnee) {
      # SMR de la table positionnée : 1 par construction sous smr (theta
      # estimé sur ces cellules) ; aucune grandeur sous H0. Sous brass (lien
      # non canonique), aucune loi établie (#588, G3), sauf ddl = 0 (tous les
      # segments saturés, n_s = p : D_c = A_c à la convergence près) :
      # contraint_par_positionnement, même priorité que les tests. Sous
      # glm_reference (#589), 1 par construction à la convergence près
      # (équation du score de beta0) : contraint_par_positionnement.
      for (g in c("borne_inf_exacte", "borne_sup_exacte", "p_inferieure", "p_superieure", "p_centrale",
                  "z_racine_cubique", "p_racine_cubique"))
        pose("smr", g, NA_real_, if (identical(methode_positionnement, "brass") && !degenere)
                                   "non_etabli_sous_positionnement" else "contraint_par_positionnement")
    } else if (lissee) {
      # Table lissée ajustée sur ces décès : aucune grandeur sous H0 du SMR.
      for (g in c("borne_inf_exacte", "borne_sup_exacte", "p_inferieure", "p_superieure", "p_centrale",
                  "z_racine_cubique", "p_racine_cubique"))
        pose("smr", g, NA_real_, "contraint_par_lissage")
    } else {
      pose("smr", "borne_inf_exacte", sm$borne_inf); pose("smr", "borne_sup_exacte", sm$borne_sup)
      pose("smr", "p_inferieure", sm$p_inferieure); pose("smr", "p_superieure", sm$p_superieure)
      pose("smr", "p_centrale", sm$p_centrale)
      pose("smr", "z_racine_cubique", sm$z); pose("smr", "p_racine_cubique", sm$p_z)
    }
    # S6 : signes.
    sgn <- signe_residu(rr, Ar)
    np <- sum(sgn > 0); nm <- sum(sgn < 0); ns <- np + nm
    pose("signes", "positifs", np); pose("signes", "negatifs", nm); pose("signes", "nuls", n - ns)
    pose("signes", "effectif", ns)
    pose("signes", "esperance_positifs_h0",
         sum(if (positionnee && !pos_ajuste)
               stats::pbinom(floor(Ar * (1 + TOLERANCE_RESIDU_NUL)), nr, pic, lower.tail = FALSE)
             else stats::ppois(floor(Ar * (1 + TOLERANCE_RESIDU_NUL)), Ar, lower.tail = FALSE)))
    if (ns) {
      xi <- (abs(np - nm) - 1) / sqrt(ns)
      pose("signes", "statistique", xi)
      pose("signes", "p_asymptotique", min(1, 2 * stats::pnorm(xi, lower.tail = FALSE)))
      pose("signes", "p_exacte", min(1, 2 * min(stats::pbinom(np, ns, 0.5), stats::pbinom(np - 1, ns, 0.5, lower.tail = FALSE))))
    } else for (g in c("statistique", "p_asymptotique", "p_exacte")) pose("signes", g, NA_real_, "aucun_residu_non_nul")
    # S7 : suites par séquence (zéros retirés).
    us <- unique(sr)
    n1 <- as.numeric(tabulate(match(sr[sgn > 0], us), nbins = length(us)))
    n2 <- as.numeric(tabulate(match(sr[sgn < 0], us), nbins = length(us)))
    # Une suite s'ouvre à la première cellule non nulle d'une séquence, ou
    # quand le signe change entre deux cellules non nulles consécutives.
    s_nz <- sr[sgn != 0]; g_nz <- sgn[sgn != 0]; k_nz <- length(s_nz)
    ouvre <- if (k_nz) c(TRUE, s_nz[-1L] != s_nz[-k_nz] | g_nz[-1L] != g_nz[-k_nz]) else logical(0)
    runs_s <- as.numeric(tabulate(match(s_nz[ouvre], us), nbins = length(us)))
    if (!identical(sum(runs_s), as.numeric(t_obs$runs)))
      stop("statistiques_validation() : décompte des suites par séquence incohérent (erreur de programmation).",
           call. = FALSE)
    seqs <- data.frame(sequence = us, positifs = as.integer(n1), negatifs = as.integer(n2), runs = as.integer(runs_s))
    m <- n1 + n2
    R <- t_obs$runs
    # Après ajustement (lissee, positionnee après brass ou glm_reference), loi
    # calculée sur les attendus de chaque cellule (#650) ; ordres équiprobables
    # sinon, et là où les grandeurs sont remplacées plus bas (contraint_par_*).
    lois <- if ((lissee || pos_ajuste) && !ddl_insuffisant && !degenere) lois_runs_attendus(sgn, Ar, sr)
    moments <- if (is.null(lois)) {
      mu_r <- ifelse(m > 0, 1 + ifelse(n1 * n2 > 0, 2 * n1 * n2 / m, 0), 0)
      v_r <- ifelse(n1 * n2 > 0, 2 * n1 * n2 * (2 * n1 * n2 - m) / (m^2 * (m - 1)), 0)
      list(esperance = sum(mu_r), variance = sum(v_r), ecart = R - sum(mu_r))
    } else moments_lois_runs(lois, R)
    pose("runs", "sequences", length(us)); pose("runs", "runs", R)
    pose("runs", "esperance", moments$esperance); pose("runs", "variance", moments$variance)
    if (!sum(m)) {
      for (g in c("statistique", "p_asymptotique", "p_exacte")) pose("runs", g, NA_real_, "aucun_residu_non_nul")
    } else {
      if (moments$variance > 0) {
        xr <- moments$ecart / sqrt(moments$variance)
        pose("runs", "statistique", xr); pose("runs", "p_asymptotique", stats::pnorm(xr))
      } else for (g in c("statistique", "p_asymptotique")) pose("runs", g, NA_real_, "variance_nulle")
      if (sum(m) > N_MAX_RUNS_EXACT) pose("runs", "p_exacte", NA_real_, "effectif_au_dela_n_max")
      else {
        loi <- if (is.null(lois)) loi_runs(n1, n2) else convoluer_lois_runs(lois)
        pose("runs", "p_exacte", min(1, sum(loi[seq_len(R + 1)])))
      }
    }
    # S8 : Wilcoxon sur d = D / E^c - mu~ (= (D - A) / E^c, forme qui garde les
    # ex aequo exacts des cellules D = 0 ; mu~ est mu_pos = theta^_s mu~ sous
    # positionnee), nul hors des résidus non nuls (même différence que
    # statistiques_test()).
    dw <- Dr / Er - mur
    dw[sgn == 0] <- 0
    wr <- wilcoxon_rangs(dw)
    pose("wilcoxon", "effectif", wr$effectif); pose("wilcoxon", "nuls", wr$nuls)
    pose("wilcoxon", "groupes_ex_aequo", wr$groupes); pose("wilcoxon", "w_plus", wr$w)
    if (wr$effectif) {
      pose("wilcoxon", "variance", wr$variance); pose("wilcoxon", "statistique", wr$z)
      pose("wilcoxon", "p_asymptotique", min(1, 2 * min(stats::pnorm(wr$z), stats::pnorm(wr$z, lower.tail = FALSE))))
      if (wr$ex_aequo) pose("wilcoxon", "p_exacte", NA_real_, "ex_aequo")
      else if (wr$effectif > N_MAX_WILCOXON_EXACT) pose("wilcoxon", "p_exacte", NA_real_, "effectif_au_dela_n_max")
      else pose("wilcoxon", "p_exacte",
                min(1, 2 * min(stats::psignrank(wr$w, wr$effectif),
                               stats::psignrank(wr$w - 1, wr$effectif, lower.tail = FALSE))))
    } else for (g in c("variance", "statistique", "p_asymptotique", "p_exacte"))
      pose("wilcoxon", g, NA_real_, "aucun_residu_non_nul")
    # S9 : MAPE sur les cellules retenues où D > 0.
    if (any(Dr > 0)) pose("mape", "valeur", 100 * mean(abs(rr[Dr > 0]) / Dr[Dr > 0]))
    else pose("mape", "valeur", NA_real_, "aucun_deces")
    # S10 : R2 sur les taux.
    mh <- Dr / Er
    sc <- sum((mh - mean(mh))^2)
    if (sc > 0) pose("r2", "valeur", 1 - sum((mh - mur)^2) / sc)
    else pose("r2", "valeur", NA_real_, "variance_observee_nulle")
    # S11 : distance sur l'échelle des probabilités.
    pose("distance_probabilites", "valeur", sum(abs(-expm1(-mh) - qx[o])))
    # S12 : intervalles de fluctuation, exact et asymptotique : Poisson(A_c)
    # (p = 0) ; binomiale Bin(O_s, pi_c), variance A_c (1 - pi_c)
    # (positionnee, smr ; sous un positionnement ajusté, Poisson puis
    # remplacées plus bas, non_etabli_sous_positionnement).
    if (positionnee && !pos_ajuste) {
      L <- stats::qbinom(alpha / 2, nr, pic); U <- stats::qbinom(alpha / 2, nr, pic, lower.tail = FALSE)
      la <- Ar - zq * sqrt(Ar * (1 - pic)); ua <- Ar + zq * sqrt(Ar * (1 - pic))
    } else {
      L <- stats::qpois(alpha / 2, Ar); U <- stats::qpois(alpha / 2, Ar, lower.tail = FALSE)
      la <- Ar - zq * sqrt(Ar); ua <- Ar + zq * sqrt(Ar)
    }
    cl$fluctuation_inf_exacte[o] <- L; cl$fluctuation_sup_exacte[o] <- U
    cl$fluctuation_inf_asymptotique[o] <- la; cl$fluctuation_sup_asymptotique[o] <- ua
    pose("fluctuation", "hors_intervalle_exact", sum(Dr < L | Dr > U))
    pose("fluctuation", "esperance_hors_intervalle_exact", sum(hors(L, U)))
    pose("fluctuation", "hors_intervalle_asymptotique", sum(Dr < la | Dr > ua))
    pose("fluctuation", "esperance_hors_intervalle_asymptotique", sum(hors(la, ua)))
    # Monte-Carlo : un seul jeu de B réplications, Poisson(A_c) (p = 0) ou
    # multinomiales (O_s ; pi_c) par segment (positionnee), sauf relation
    # ajustee_hors_outil (aucun tirage, M254), lissee (aucun tirage, #224) et
    # positionnee sous un positionnement ajusté (aucun tirage, #588, G3).
    if (replique && !degenere) {
      f_stat <- function(Dm) statistiques_test(Dm, Ar, Er, mur, debut, groupe)
      t_rep <- switch(relation_table,
                      independante = replications_poisson(Ar, replications, graine, f_stat),
                      positionnee = replications_multinomiales(Ar, gr, Os, replications, graine, f_stat),
                      stop("statistiques_validation() : relation sans réplications (erreur de programmation).",
                           call. = FALSE))
      tirages <- as.integer(replications)
      # Signes, suites, Wilcoxon : aucun résidu non nul observé (ns = 0) ->
      # p de Monte-Carlo et erreur NA, état aucun_residu_non_nul. X2 et G2 : sur
      # les groupes ; NA, état contraint_par_positionnement, si `contraint`.
      mc <- function(s, t, tr, sens) {
        non <- if (s %in% c("signes", "runs", "wilcoxon")) { if (!ns) "aucun_residu_non_nul" }
               else if (contraint) "contraint_par_positionnement"
        if (!is.null(non)) {
          pose(s, "p_monte_carlo", NA_real_, non)
          pose(s, "erreur_monte_carlo", NA_real_, non)
        } else {
          pe <- pvaleur_monte_carlo(t, tr, sens)
          pose(s, "p_monte_carlo", pe[["p"]]); pose(s, "erreur_monte_carlo", pe[["e"]])
        }
      }
      mc("khi2_pearson", t_obs$khi2_regroupe, t_rep$khi2_regroupe, "superieure")
      mc("deviance", t_obs$deviance_regroupee, t_rep$deviance_regroupee, "superieure")
      mc("signes", t_obs$signes, t_rep$signes, "centrale")
      mc("runs", t_obs$runs, t_rep$runs, "inferieure")
      mc("wilcoxon", t_obs$wilcoxon, t_rep$wilcoxon, "centrale")
    }
    # Grandeurs regroupées (#667), dans l'état de p_monte_carlo là où aucune
    # réplication n'existe.
    regroupees <- list(khi2_pearson = c("groupes", "statistique_regroupee", "esperance_regroupee_h0"),
                       deviance = "statistique_regroupee")
    # Positionnement ajusté (brass, #588, G3) : mêmes grandeurs non établies
    # que sous lissee (non_etabli_sous_positionnement), dont celles des signes et
    # de Wilcoxon (#650), colonnes fluctuation_* NA, aucun tirage ; avant la
    # règle ddl = 0, qui l'emporte.
    if (pos_ajuste) {
      mc_ <- c("p_monte_carlo", "erreur_monte_carlo")
      non_etablies <- list(residus = c("esperance_au_dela_2", "esperance_au_dela_3"),
                           khi2_pearson = c("variance_h0", regroupees$khi2_pearson, mc_),
                           deviance = c(regroupees$deviance, mc_),
                           signes = c("statistique", "p_asymptotique", "p_exacte", mc_), runs = mc_,
                           wilcoxon = c("variance", "statistique", "p_asymptotique", "p_exacte", mc_),
                           fluctuation = c("hors_intervalle_exact", "esperance_hors_intervalle_exact",
                                           "hors_intervalle_asymptotique", "esperance_hors_intervalle_asymptotique"))
      for (st in names(non_etablies)) for (g in non_etablies[[st]])
        pose(st, g, NA_real_, "non_etabli_sous_positionnement")
      cl[c("fluctuation_inf_exacte", "fluctuation_sup_exacte", "fluctuation_inf_asymptotique",
           "fluctuation_sup_asymptotique")] <- list(rep_na())
    }
    if (degenere) {
      mc_ <- c("p_monte_carlo", "erreur_monte_carlo")
      # Grandeurs regroupées : sous smr, posées plus haut (groupes et statistiques
      # produits) ; sous un positionnement ajusté, non produites.
      tests <- list(khi2_pearson = c("variance_h0", "p_asymptotique", if (pos_ajuste) regroupees$khi2_pearson, mc_),
                    deviance = c("p_asymptotique", if (pos_ajuste) regroupees$deviance, mc_),
                    signes = c("statistique", "p_asymptotique", "p_exacte", mc_),
                    runs = c("esperance", "variance", "statistique", "p_asymptotique", "p_exacte", mc_),
                    wilcoxon = c("variance", "statistique", "p_asymptotique", "p_exacte", mc_))
      for (st in names(tests)) for (g in tests[[st]]) pose(st, g, NA_real_, "contraint_par_positionnement")
    }
    if (ajustee) {
      for (k in which(statuts$sous_h0 & statuts$statistique != "sous_groupes")) {
        s <- statuts$statistique[k]; g <- statuts$grandeur[k]
        pose(s, g, NA_real_, "ddl_non_etabli")
      }
      cl[c("fluctuation_inf_exacte", "fluctuation_sup_exacte", "fluctuation_inf_asymptotique",
           "fluctuation_sup_asymptotique")] <- list(rep_na())
    }
    # Relation lissee (#224) : A_c dépend des décès par le lissage, aucune
    # loi de D_c sous une hypothèse nulle : espérances sous H0 (hors
    # signes/esperance_positifs_h0), variance_h0,
    # intervalles de fluctuation, p et erreurs de Monte-Carlo non produits
    # (non_etabli_sous_lissage) ; colonnes fluctuation_* NA ; aucun tirage.
    # Signes et Wilcoxon : aucune p après ajustement (#650 ; M1334, M1336).
    if (lissee) {
      mc_ <- c("p_monte_carlo", "erreur_monte_carlo")
      non_etablies <- list(residus = c("esperance_au_dela_2", "esperance_au_dela_3"),
                           khi2_pearson = c("variance_h0", regroupees$khi2_pearson, mc_),
                           deviance = c(regroupees$deviance, mc_),
                           signes = c("statistique", "p_asymptotique", "p_exacte", mc_), runs = mc_,
                           wilcoxon = c("variance", "statistique", "p_asymptotique", "p_exacte", mc_),
                           fluctuation = c("hors_intervalle_exact", "esperance_hors_intervalle_exact",
                                           "hors_intervalle_asymptotique", "esperance_hors_intervalle_asymptotique"))
      for (st in names(non_etablies)) for (g in non_etablies[[st]]) pose(st, g, NA_real_, "non_etabli_sous_lissage")
      cl[c("fluctuation_inf_exacte", "fluctuation_sup_exacte", "fluctuation_inf_asymptotique",
           "fluctuation_sup_asymptotique")] <- list(rep_na())
    }
    # Relation lissee, ddl total < DDL_MIN_TESTS_LISSAGE (#241) : p des cinq
    # tests et grandeurs dont elles dérivent non produites ; statistiques de
    # X2 et G2, ddl, décomptes et w+ restent produits ; les p de Monte-Carlo
    # gardent non_etabli_sous_lissage.
    if (ddl_insuffisant) {
      tests <- list(khi2_pearson = "p_asymptotique", deviance = "p_asymptotique",
                    signes = c("statistique", "p_asymptotique", "p_exacte"),
                    runs = c("esperance", "variance", "statistique", "p_asymptotique", "p_exacte"),
                    wilcoxon = c("variance", "statistique", "p_asymptotique", "p_exacte"))
      for (st in names(tests)) for (g in tests[[st]]) pose(st, g, NA_real_, "contraint_par_lissage")
    }
  }
  sv <- statuts[statuts$statistique != "sous_groupes", , drop = FALSE]
  cles <- paste(sv$statistique, sv$grandeur, sep = "/")
  stat <- data.frame(statistique = sv$statistique, grandeur = sv$grandeur,
                     valeur = vapply(cles, function(k) if (is.null(val[[k]])) NA_real_ else as.numeric(val[[k]]), 0,
                                     USE.NAMES = FALSE),
                     etat = vapply(cles, function(k) if (is.null(et[[k]])) "aucune_cellule_retenue" else et[[k]], "",
                                   USE.NAMES = FALSE),
                     statut = sv$statut, stringsAsFactors = FALSE)
  if (!all(names(val) %in% cles))
    stop("statistiques_validation() : grandeur hors de STATUTS_VALIDATION_PAR_ETAT_DE (erreur de programmation).",
         call. = FALSE)
  list(statistiques = stat, cellules = cl, sequences = seqs, tirages_effectues = tirages)
}

# Colonne annee d'un regroupement de sous_groupes_validation() : integer de
# longueur n_g. n_g = 0 : integer(0) (#210) ; longueur des années égale à n_g :
# as.integer() ; toute autre longueur est une erreur de programmation, jamais
# recyclée en silence (#217 ; rep_len() la masquerait).
annees_groupe <- function(an_g, n_g) {
  if (n_g == 0L) return(integer(0))
  if (length(an_g) != n_g)
    stop("annees_groupe() : longueur des années différente du nombre de groupes (erreur de programmation).", call. = FALSE)
  as.integer(an_g)
}

# Sous-groupes (S5 ; M253, point 5) : regroupements segment x tranche,
# tranche, segment (si la segmentation n'est pas vide), année (si
# par_annee), sur les cellules retenues ; selon la relation (switch
# explicite, F5) : p = 0 (independante) : Poisson exact (smr_poisson()) ;
# ajustee_hors_outil : O, A et SMR seuls, bornes et p-valeurs NA, état
# ddl_non_etabli ; positionnee (A attendus de la table positionnée) :
# sous_groupes_positionnee() ; lissee (A attendus de la table lissée, #224) :
# SMR descriptif, bornes et p-valeurs NA, état contraint_par_lissage pour le
# regroupement segment et pour tout groupe qui contient toutes les cellules
# retenues de chaque segment qu'il touche (segments_complets(), même
# détection par décompte que la règle C1 de positionnee),
# non_etabli_sous_lissage sinon ; groupe sans cellule retenue : état
# aucune_cellule_retenue. Sous positionnee, methode_positionnement (méthode
# du positionnement, requise ; NULL sous les autres relations, #588, G3) :
# smr, sous_groupes_positionnee() ; brass, SMR descriptif, bornes et
# p-valeurs NA, état non_etabli_sous_positionnement pour tout groupe à
# cellule retenue (regroupement segment compris), sauf groupe dont toutes
# les cellules retenues sont dans des segments saturés (nombre de cellules
# retenues du segment égal à parametres_estimes, p ; D_c = A_c à la
# convergence près) : contraint_par_positionnement ; glm_reference (#589),
# de même, contraint_par_positionnement aussi pour un groupe dont chaque
# segment touché est entier dans le groupe (segments_complets() ; O_s = A_s
# à la convergence près). parametres_estimes :
# requis sous positionnee et une méthode autre que smr. Regroupements :
# regroupements_validation().
sous_groupes_validation <- function(cellules, segment, segments_cles, tranche, tranches, plage_ages, D, A, ret,
                                    par_annee, niveau, relation_table, methode_positionnement = NULL,
                                    parametres_estimes = NULL) {
  if (identical(relation_table, "positionnee") != !is.null(methode_positionnement))
    stop(paste("sous_groupes_validation() : methode_positionnement requise sous la seule relation positionnee",
               "(erreur de programmation)."), call. = FALSE)
  fin_tranche <- c(tranches[-1L] - 1, plage_ages[2L])
  n_seg <- nrow(segments_cles)
  Dr <- ifelse(ret, as.numeric(D), 0); Ar <- ifelse(ret, A, 0); nr <- as.integer(ret)
  groupe <- function(nom, cle, n_g, seg_g, tr_g, an_g) {
    O <- vapply(seq_len(n_g), function(k) sum(Dr[cle == k]), 0)
    At <- vapply(seq_len(n_g), function(k) sum(Ar[cle == k]), 0)
    nb <- vapply(seq_len(n_g), function(k) sum(nr[cle == k]), 0L)  # dénombrement : integer (#174)
    d <- data.frame(regroupement = rep(nom, n_g), stringsAsFactors = FALSE)
    for (k in names(segments_cles)) d[[k]] <- segments_cles[[k]][seg_g]
    d$tranche_debut <- as.integer(tranches[tr_g])
    d$tranche_fin <- as.integer(fin_tranche[tr_g])
    if (par_annee) d$annee <- annees_groupe(an_g, n_g)  # integer de longueur n_g, y compris pour n_g = 0 (#210, #217)
    d$cellules_retenues <- nb
    d$observes <- denombrement_entier(O, "validation", "sous_groupes/observes")  # integer (#199) ; O reste double
    d$attendus <- At
    ok <- At > 0
    if (identical(relation_table, "positionnee") && identical(methode_positionnement, "smr")) {
      v <- sous_groupes_positionnee(nom, cle, n_g, segment, ret, Dr, Ar, O, At, niveau)
      for (c_ in names(v)) d[[c_]] <- v[[c_]]
      return(d)
    }
    if (identical(relation_table, "positionnee")) {
      # Positionnement ajusté (brass, #588, G3) : aucune loi du sous-groupe
      # établie, regroupement segment compris ; smr (double) et etat
      # (character) même sans groupe (#201). Sous glm_reference (#589),
      # règle C1 : O_b = A_b à la convergence près si chaque segment touché
      # est entier dans le groupe (équation du score de beta0) ou saturé.
      if (!(identical(methode_positionnement, "brass") || identical(methode_positionnement, "glm_reference")) ||
          !is.integer(parametres_estimes) || length(parametres_estimes) != 1L || is.na(parametres_estimes))
        stop(paste("sous_groupes_validation() : méthode de positionnement inconnue ou parametres_estimes absent",
                   "(erreur de programmation)."), call. = FALSE)
      na_g <- rep(NA_real_, n_g)
      smr <- na_g; smr[ok] <- (O / At)[ok]
      # État sur le décompte des cellules retenues, jamais sur A > 0 : un
      # groupe dont toutes les cellules retenues ont A = 0 (sous-dépassement,
      # D = 0) a des cellules retenues (#597, A1) ; son SMR, 0/0, reste NA.
      a_cellule <- nb > 0L
      etat <- rep("aucune_cellule_retenue", n_g); etat[a_cellule] <- "non_etabli_sous_positionnement"
      # Segments saturés : n_s cellules retenues = p (décompte, jamais un test
      # flottant D = A) ; segments entiers : segments_complets() (décompte).
      satures <- which(tabulate(segment[ret], nbins = n_seg) == parametres_estimes)
      glm <- identical(methode_positionnement, "glm_reference")
      for (k in which(a_cellule)) {
        if (glm) {
          sc <- segments_complets(ret & cle == k, segment, ret)
          if (all(sc$complet | sc$segments %in% satures)) etat[k] <- "contraint_par_positionnement"
        } else if (all(segment[ret & cle == k] %in% satures)) etat[k] <- "contraint_par_positionnement"
      }
      d$smr <- smr
      for (c_ in c("borne_inf_exacte", "borne_sup_exacte", "p_inferieure", "p_superieure", "p_centrale",
                   "p_inferieure_asymptotique", "p_superieure_asymptotique", "p_centrale_asymptotique"))
        d[[c_]] <- na_g
      d$etat <- etat
      return(d)
    }
    if (identical(relation_table, "lissee")) {
      # smr (double) et etat (character) même sans groupe (#201).
      na_g <- rep(NA_real_, n_g)
      smr <- na_g; smr[ok] <- (O / At)[ok]
      etat <- rep("aucune_cellule_retenue", n_g)
      for (k in which(ok))
        etat[k] <- if (identical(nom, "segment") || all(segments_complets(ret & cle == k, segment, ret)$complet))
                     "contraint_par_lissage" else "non_etabli_sous_lissage"
      d$smr <- smr
      for (c_ in c("borne_inf_exacte", "borne_sup_exacte", "p_inferieure", "p_superieure", "p_centrale",
                   "p_inferieure_asymptotique", "p_superieure_asymptotique", "p_centrale_asymptotique"))
        d[[c_]] <- na_g
      d$etat <- etat
      return(d)
    }
    ajustee <- switch(relation_table, independante = FALSE, ajustee_hors_outil = TRUE,
                      stop("sous_groupes_validation() : relation inconnue (erreur de programmation).", call. = FALSE))
    s <- smr_poisson(O, At, niveau)
    for (c_ in c("smr", "borne_inf", "borne_sup", "p_inferieure", "p_superieure", "p_centrale")) {
      v <- s[[c_]]; v[!ok] <- NA_real_
      if (ajustee && c_ != "smr") v[] <- NA_real_
      d[[switch(c_, borne_inf = "borne_inf_exacte", borne_sup = "borne_sup_exacte", c_)]] <- v
    }
    # p asymptotiques (#178 ; M361) : colonnes présentes sous les trois
    # relations, produites sous positionnee seule (NA ici).
    for (c_ in c("p_inferieure_asymptotique", "p_superieure_asymptotique", "p_centrale_asymptotique"))
      d[[c_]] <- rep(NA_real_, n_g)
    # character même sans groupe (#201) : ifelse() rend logical(0) sur ok vide.
    etat <- rep(if (ajustee) "ddl_non_etabli" else "produite", n_g); etat[!ok] <- "aucune_cellule_retenue"
    d$etat <- etat
    d
  }
  r <- do.call(rbind, lapply(regroupements_validation(cellules, segment, segments_cles, tranche, length(tranches), par_annee),
                             function(g) do.call(groupe, g)))
  rownames(r) <- NULL
  r
}

# Regroupements des sous-groupes, dans l'ordre des lignes restituées : segment x
# tranche, tranche, segment (si la segmentation n'est pas vide), année (si
# par_annee). Rend une liste ; élément : nom, cle (groupe de chaque cellule, de 1 à
# n_g), n_g, puis, par groupe, seg_g, tr_g et an_g (indice de segment, indice de
# tranche, année ; NA si sans objet). Commune aux sous-groupes en décomptes
# (sous_groupes_validation()) et en montants (calculer_validation() ; #633).
regroupements_validation <- function(cellules, segment, segments_cles, tranche, n_tr, par_annee) {
  n_seg <- nrow(segments_cles)
  na <- function(n) rep(NA_integer_, n)
  par_segment <- length(names(segments_cles)) > 0L
  c(if (par_segment)
      list(list(nom = "segment_tranche", cle = (segment - 1L) * n_tr + tranche, n_g = n_seg * n_tr,
                seg_g = rep(seq_len(n_seg), each = n_tr), tr_g = rep(seq_len(n_tr), times = n_seg), an_g = na(n_seg * n_tr))),
    list(list(nom = "tranche", cle = tranche, n_g = n_tr, seg_g = na(n_tr), tr_g = seq_len(n_tr), an_g = na(n_tr))),
    if (par_segment)
      list(list(nom = "segment", cle = segment, n_g = n_seg, seg_g = seq_len(n_seg), tr_g = na(n_seg), an_g = na(n_seg))),
    if (par_annee) {
      an <- sort(unique(cellules$annee))
      list(list(nom = "annee", cle = match(cellules$annee, an), n_g = length(an), seg_g = na(length(an)),
                tr_g = na(length(an)), an_g = an))
    })
}

# Sous-groupes sous la relation positionnee (#167, spécification, § 8) :
# pour chaque groupe k du regroupement `nom` (indices `cle` des cellules,
# n_g groupes ; O et At : décès et attendus de la table positionnée du
# groupe), colonnes smr, borne_inf_exacte, borne_sup_exacte, p_inferieure,
# p_superieure, p_centrale, p_inferieure_asymptotique,
# p_superieure_asymptotique, p_centrale_asymptotique, etat. Lois
# conditionnelles aux décès O_s de chaque segment s : O_b,s | O_s ~ Bin(O_s,
# pi_b,s), pi_b,s = A_b,s / A_s.
#   - regroupement segment, et tout groupe qui contient, pour chaque segment
#     qu'il touche, toutes les cellules retenues de ce segment (C1 : O_b
#     déterministe sachant les O_s ; détecté par les décomptes de cellules
#     retenues, jamais par un test flottant pi = 1) : SMR descriptif, bornes
#     et p-valeurs NA, état contraint_par_positionnement ;
#   - groupe d'un seul segment (cellules retenues d'un seul segment) :
#     p-valeurs binomiales exactes (pbinom), bornes de O_b / A_b par
#     l'intervalle exact binomial de pi_b (qbeta), divisé par pi_b ;
#   - groupe de plusieurs segments : p-valeurs exactes par la loi de la somme
#     des binomiales (loi_somme_binomiales() ; un segment complet y entre
#     avec pi = 1 exactement, loi dégénérée en O_s), bornes NA, état
#     bornes_non_definies ; coût (cout_convolution_binomiales()) au-delà
#     de n_max (N_MAX_PRODUITS_CONVOLUTION ; autre valeur pour les seuls
#     tests) : p-valeurs exactes et bornes NA, p-valeurs asymptotiques
#     (p_somme_binomiales_normale() ; #178), état convolution_au_dela_n_max ;
#     loi rendue sur son support, indexée par son attribut debut (#350) ;
#     une ligne ne porte jamais à la fois une p exacte et une p asymptotique ;
#   - groupe sans cellule retenue : NA, état aucune_cellule_retenue.
# Colonnes p_*_asymptotique NA hors de l'état convolution_au_dela_n_max.
# Détection d'un segment complet : segments_complets() (partagée avec la
# relation lissee, #224).
sous_groupes_positionnee <- function(nom, cle, n_g, segment, ret, Dr, Ar, O, At, niveau,
                                     n_max = N_MAX_PRODUITS_CONVOLUTION) {
  alpha <- 1 - niveau
  na <- rep(NA_real_, n_g)
  # smr (double) et etat (character) même sans groupe (#201) : ifelse() rend
  # logical(0) sur At vide.
  smr <- na; smr[At > 0] <- (O / At)[At > 0]
  etat <- rep("aucune_cellule_retenue", n_g); etat[At > 0] <- "produite"
  r <- list(smr = smr, borne_inf_exacte = na, borne_sup_exacte = na, p_inferieure = na,
            p_superieure = na, p_centrale = na, p_inferieure_asymptotique = na, p_superieure_asymptotique = na,
            p_centrale_asymptotique = na, etat = etat)
  if (identical(nom, "segment")) {
    r$etat[At > 0] <- "contraint_par_positionnement"
    return(r)
  }
  segs <- sort(unique(segment[ret]))
  Os <- vapply(segs, function(s_) sum(Dr[ret & segment == s_]), 0)
  As <- vapply(segs, function(s_) sum(Ar[ret & segment == s_]), 0)
  for (k in which(At > 0)) {
    dans <- ret & cle == k
    sc <- segments_complets(dans, segment, ret)
    sk <- sc$segments
    j <- match(sk, segs)
    complet <- sc$complet
    if (all(complet)) {
      r$etat[k] <- "contraint_par_positionnement"
      next
    }
    pib <- vapply(sk, function(s_) sum(Ar[dans & segment == s_]), 0) / As[j]
    pib[complet] <- 1
    ob <- O[k]
    if (length(sk) == 1L) {
      n <- Os[j]
      pinf <- stats::pbinom(ob, n, pib)
      psup <- stats::pbinom(ob - 1, n, pib, lower.tail = FALSE)
      r$borne_inf_exacte[k] <- if (ob > 0) stats::qbeta(alpha / 2, ob, n - ob + 1) / pib else 0
      r$borne_sup_exacte[k] <- if (ob < n) stats::qbeta(1 - alpha / 2, ob + 1, n - ob) / pib else 1 / pib
    } else if (cout_convolution_binomiales(Os[j], pib) > n_max) {
      pa <- p_somme_binomiales_normale(Os[j], pib, ob)
      r$p_inferieure_asymptotique[k] <- pa[["inferieure"]]
      r$p_superieure_asymptotique[k] <- pa[["superieure"]]
      r$p_centrale_asymptotique[k] <- pa[["centrale"]]
      r$etat[k] <- "convolution_au_dela_n_max"
      next
    } else {
      loi <- loi_somme_binomiales(Os[j], pib)
      k_loi <- attr(loi, "debut") + seq_along(loi) - 1
      pinf <- min(1, sum(loi[k_loi <= ob]))
      psup <- min(1, sum(loi[k_loi >= ob]))
      r$etat[k] <- "bornes_non_definies"
    }
    r$p_inferieure[k] <- pinf
    r$p_superieure[k] <- psup
    r$p_centrale[k] <- min(1, 2 * min(pinf, psup))
  }
  r
}

# Segments touchés par les cellules `dans` (logique, cellules retenues d'un
# groupe) et, pour chacun, si le groupe contient toutes ses cellules retenues
# (`ret`) : décompte des cellules retenues, jamais un test flottant pi = 1
# (règle C1 de la relation positionnee, #167 ; extraite de
# sous_groupes_positionnee() pour la relation lissee, #224, résultats
# inchangés). Rend list(segments (indices triés), complet (logique, un par
# segment)).
segments_complets <- function(dans, segment, ret) {
  sk <- sort(unique(segment[dans]))
  list(segments = sk,
       complet = vapply(sk, function(s_) sum(dans & segment == s_), 0L) ==
         vapply(sk, function(s_) sum(ret & segment == s_), 0L))
}

# --- étape `validation` sous une pondération par les montants (#633) : calcul

# Résultats en décomptes sous une pondération, à la place de
# statistiques_validation() (mêmes éléments, mêmes lignes, mêmes colonnes) : seul le
# SMR en nombres est calculé, sur les mêmes cellules et dans le même ordre, donc
# identical() à la construction sans le rôle ; sous positionnee, le seul nombre
# d'événements, un attendu y rapportant des décomptes à une table pondérée. Toute
# autre grandeur vaut NA sous non_calcule_sous_ponderation et prend le statut
# NON_CALCULE ; sans cellule retenue, aucune_cellule_retenue l'emporte comme état.
# Aucun test, aucun tirage. `A` : attendus en nombres sous la table de référence.
statistiques_validation_ponderee <- function(D, Ec, A, etat, sequence, age, niveau, relation_table, etat_de,
                                             methode_positionnement) {
  positionnee <- switch(relation_table, independante = , ajustee_hors_outil = FALSE, positionnee = TRUE,
                        stop("statistiques_validation_ponderee() : relation non admise (erreur de programmation).",
                             call. = FALSE))
  s <- statuts_validation(relation_table, etat_de, methode_positionnement)
  s <- s[s$statistique != "sous_groupes", , drop = FALSE]
  bornes <- c("borne_inf_exacte", "borne_sup_exacte")
  gardees <- c("observes", if (!positionnee) c("attendus", "smr", "ecart", bornes))
  k <- s$statistique == "smr" & s$grandeur %in% gardees
  stat <- data.frame(statistique = s$statistique, grandeur = s$grandeur, valeur = NA_real_,
                     etat = ifelse(k, "produite", "non_calcule_sous_ponderation"),
                     statut = ifelse(k, s$statut, texte_moteur(NON_CALCULE)), stringsAsFactors = FALSE)
  ret <- etat == "retenue"
  if (any(ret)) {
    # Ordre des sommes de statistiques_validation() : séquence, puis âge.
    o <- which(ret)[order(sequence[ret], age[ret], method = "radix")]
    O <- sum(as.numeric(D[o])); At <- sum(A[o])
    sm <- smr_poisson(O, At, niveau)
    v <- c(observes = O, attendus = At, smr = sm$smr, ecart = O - At, borne_inf_exacte = sm$borne_inf,
           borne_sup_exacte = sm$borne_sup)
    stat$valeur[k] <- unname(v[stat$grandeur[k]])
    if (identical(relation_table, "ajustee_hors_outil")) {
      b <- k & stat$grandeur %in% bornes
      stat$valeur[b] <- NA_real_
      stat$etat[b] <- "ddl_non_etabli"
    }
  } else stat$etat[] <- "aucune_cellule_retenue"
  na <- rep(NA_real_, length(D))
  mu_hat <- taux_poisson(D, Ec, niveau)$taux
  list(statistiques = stat,
       cellules = list(attendus = if (positionnee) na else A, taux_brut = mu_hat, probabilite_brute = -expm1(-mu_hat),
                       residu_reponse = na, residu_pearson = na, residu_deviance = na, fluctuation_inf_exacte = na,
                       fluctuation_sup_exacte = na, fluctuation_inf_asymptotique = na, fluctuation_sup_asymptotique = na),
       sequences = data.frame(sequence = integer(0), positifs = integer(0), negatifs = integer(0), runs = integer(0)),
       tirages_effectues = 0L)
}

# Sous-groupes en décomptes sous une pondération, d'après `sg`
# (sous_groupes_validation() ; sous positionnee, appelée sous
# ajustee_hors_outil : décomptes seuls, aucune loi) : sous independante, p-valeurs
# NA (tests_non_calcules_sous_ponderation) ; sous positionnee, attendus, SMR et
# bornes NA (non_calcule_sous_ponderation) ; aucune_cellule_retenue l'emporte.
sous_groupes_sans_tests <- function(sg, relation_table) {
  if (identical(relation_table, "ajustee_hors_outil")) return(sg)
  positionnee <- identical(relation_table, "positionnee")
  for (c_ in c(if (positionnee) c("attendus", "smr", "borne_inf_exacte", "borne_sup_exacte"),
               "p_inferieure", "p_superieure", "p_centrale"))
    sg[[c_]][] <- NA_real_
  sg$etat[sg$etat != "aucune_cellule_retenue"] <-
    if (positionnee) "non_calcule_sous_ponderation" else "tests_non_calcules_sous_ponderation"
  sg
}

# Intervalles du rapport (D^w_b / A^w_b) / (D^w_s / A^w_s) d'un sous-groupe b,
# partie d'un seul segment s, à ce segment, theta^w étant estimé sur les mêmes
# montants (ADR 0027, annotation du 24/12/2026, (b) ; formule d'actuary,
# corrections du même jour, § 1.2, dérivée et non attribuée). y, v, w : D^w, V et
# w_M ; suffixe b : sous-groupe, r : reste du segment ; pi_b : part des attendus
# pondérés du segment ; niveau. Vecteurs, yb + yr > 0, valeurs admises par
# controler_sommes_montants(). Fay-Feuer : quantiles de la part p = G_b / (G_b +
# G_r), rapport de deux lois gamma (loi_gamma_montants()), divisés par pi_b, donc au
# plus 1 / pi_b ; à montants égaux, bornes binomiales de sous_groupes_positionnee().
# Asymptotique : log-normal du quotient D^w_b / D^w_r, NA sans événement dans b ou
# dans r. Rend list(fay_feuer_inf, fay_feuer_sup, asymptotique_inf,
# asymptotique_sup).
bornes_sous_groupe <- function(yb, vb, wb, yr, vr, wr, pi_b, niveau) {
  alpha <- 1 - niveau
  z <- stats::qnorm(alpha / 2, lower.tail = FALSE)
  fi <- fs <- li <- ls <- rep(NA_real_, length(yb))
  kb <- yb > 0; kr <- yr > 0
  part <- function(q, qc, eb, er) eb * q / (eb * q + er * qc)
  fi[!kb] <- 0
  g <- loi_gamma_montants(yb[kb], vb[kb])
  h <- loi_gamma_montants(yr[kb], vr[kb], wr[kb])
  fi[kb] <- part(stats::qbeta(alpha / 2, g$forme, h$forme),
                 stats::qbeta(alpha / 2, h$forme, g$forme, lower.tail = FALSE), g$echelle, h$echelle)
  fs[!kr] <- 1
  h <- loi_gamma_montants(yb[kr], vb[kr], wb[kr])
  g <- loi_gamma_montants(yr[kr], vr[kr])
  fs[kr] <- part(stats::qbeta(alpha / 2, h$forme, g$forme, lower.tail = FALSE),
                 stats::qbeta(alpha / 2, g$forme, h$forme), h$echelle, g$echelle)
  k <- kb & kr
  s <- z * sqrt((sqrt(vb[k]) / yb[k])^2 + (sqrt(vr[k]) / yr[k])^2)
  u <- yr[k] / yb[k]
  li[k] <- 1 / (1 + exp(s) * u)
  ls[k] <- 1 / (1 + exp(-s) * u)
  list(fay_feuer_inf = fi / pi_b, fay_feuer_sup = fs / pi_b, asymptotique_inf = li / pi_b, asymptotique_sup = ls / pi_b)
}

# Rapports D^w / A^w de groupes de cellules (#633 ; ADR 0027, annotation du
# 24/12/2026, (g)).
#   cellules : table cellules_montants, attendus_ponderes sous la table validée ;
#   groupe, n : groupe de chaque cellule, de 1 à n ; segment : indice de segment ;
#   ret : cellules retenues, seules agrégées ; relation_table, niveau.
# Rapport toujours calculé, jamais posé. Intervalles et état : independante,
# taux_poisson_pondere(), produite ; ajustee_hors_outil, sans borne,
# ddl_non_etabli ; positionnee, réunion de segments entiers (segments_complets(),
# par décompte), sans borne, contraint_par_positionnement ; partie d'un seul
# segment, bornes_sous_groupe(), produite, part_attendus et
# concentration_montant_reste renseignées ; plusieurs segments dont un partiel, sans
# borne, bornes_non_definies. Groupe sans cellule retenue : sommes nulles, rapport
# NA, aucune_cellule_retenue. Refus ponderation_hors_plage, module validation :
# garde d'entrée sur chaque groupe à cellule retenue, par décompte, puis sur le
# reste du segment si l'intervalle est calculé, puis 1 / part_attendus fini ; garde
# de sortie sur chaque rapport. Rend un data.frame de n lignes.
rapports_montants <- function(cellules, groupe, n, segment, ret, relation_table, niveau) {
  prendre <- function(l, k) lapply(l, `[`, k)
  b <- agreger_montants(cellules, ifelse(ret, groupe, NA_integer_), n)
  retenu <- seq_len(n) %in% groupe[ret]
  controler_sommes_montants(prendre(b, retenu), "validation")
  t <- taux_poisson_pondere(b$evenements, b$evenements_ponderes, b$attendus_ponderes, b$somme_carres_montants,
                            b$montant_maximal, niveau)
  noms_bornes <- c("borne_inf_fay_feuer", "borne_sup_fay_feuer", "borne_inf_asymptotique", "borne_sup_asymptotique")
  na <- rep(NA_real_, n)
  bornes <- stats::setNames(rep(list(na), 4L), noms_bornes)
  part <- reste <- na
  plafond <- rep(Inf, n)
  etat <- rep("aucune_cellule_retenue", n)
  switch(relation_table,
    independante = {
      bornes <- t[noms_bornes]
      etat[retenu] <- "produite"
    },
    ajustee_hors_outil = etat[retenu] <- "ddl_non_etabli",
    positionnee = {
      for (k in which(retenu)) {
        dans <- ret & groupe == k
        sc <- segments_complets(dans, segment, ret)
        etat[k] <- if (all(sc$complet)) "contraint_par_positionnement"
                   else if (length(sc$segments) > 1L) "bornes_non_definies" else "produite"
        if (identical(etat[k], "produite")) {
          du_segment <- ret & segment == sc$segments
          r <- agreger_montants(cellules, ifelse(du_segment, 1L + (groupe != k), NA_integer_), 2L)
          controler_sommes_montants(prendre(r, 2L), "validation")
          part[k] <- r$attendus_ponderes[1L] / sum(r$attendus_ponderes)
          plafond[k] <- 1 / part[k]
          if (!is.finite(plafond[k])) refuser_montants_hors_plage("validation", "part_attendus", part[k])
          v <- bornes_sous_groupe(r$evenements_ponderes[1L], r$somme_carres_montants[1L], r$montant_maximal[1L],
                                  r$evenements_ponderes[2L], r$somme_carres_montants[2L], r$montant_maximal[2L], part[k],
                                  niveau)
          for (j in 1:4) bornes[[j]][k] <- v[[j]]
          if (r$evenements[2L] > 0) reste[k] <- r$montant_maximal[2L]^2 / r$somme_carres_montants[2L]
        }
      }
    },
    stop("rapports_montants() : relation non admise (erreur de programmation).", call. = FALSE))
  v <- prendre(bornes, retenu)
  controler_rapports_montants(t$taux[retenu], list(v[1:2], v[3:4]), "validation", "rapport_oa", plafond[retenu])
  data.frame(evenements = denombrement_entier(b$evenements, "validation", "rapports_montants/evenements"),
             b[c("evenements_ponderes", "attendus_ponderes", "somme_carres_montants", "montant_maximal")],
             part_attendus = part, rapport_oa = t$taux, bornes, concentration_montant = t$concentration_montant,
             concentration_montant_reste = reste, deces_effectifs = t$deces_effectifs, etat = etat,
             stringsAsFactors = FALSE)
}

# Étape `validation` du plan (#4).
#   exposition       : table de l'étape `exposition`
#                      (etapes$exposition$resultat$exposition) ;
#   segmentation     : clés de segmentation (champ du plan) ;
#   par_annee        : découpage par année de l'étape `exposition` ;
#   convention       : convention d'âge retenue par l'étape `exposition` ;
#   table            : objet table_reference de la clé citée (argument
#                      tables_reference de construire_table()), ou NULL
#                      sous la relation lissee (aucune table de référence) ;
#   table_reference, relation_table, plage_ages, tranches_age, niveau,
#   replications     : paramètres de l'étape (table_reference NULL sous
#                      lissee : paramètre absent du plan) ;
#   graine           : graine du plan (étape aléatoire, ADR 0015, point 7.2) ;
#   positionnement   : etapes$positionnement de la construction (parametres,
#                      resultat), ou NULL si l'étape n'est pas au plan ; lu
#                      sous la seule relation positionnee (F5) : méthode et
#                      p (parametres$methode, parametres$parametres_estimes ;
#                      #588, G3) ; sous smr, theta^ par segment
#                      (resultat$smr), sous brass, colonnes taux_positionne
#                      et attendus_positionnes de resultat$cellules, jamais
#                      table_positionnee$qx ; ignoré sous les autres
#                      relations ;
#   construite, ddl_effectifs : table construite de l'étape productrice du
#                      plan (colonne levier exigée sous lissee) et ddl
#                      effectifs par segment (clés, ddl_effectifs,
#                      dimension_non_penalisee : integer, sans NA, exigée
#                      sous lissee, #242), rendus par la fonction
#                      d'orchestration de la table construite
#                      (construire_table()), en valeur, ou NULL ; lus sous la
#                      seule relation lissee (#224 ; ADR 0017, points 1.5, 5,
#                      5.7 et 10.2), ignorés sous les autres. Argument nommé
#                      `construite`, non `table_construite` : graphe_modules.R
#                      lirait ce nom comme un appel de la fonction homonyme du
#                      module construire_table, interdit (ADR 0007, point
#                      2.1) ;
#   etat_de          : obligatoire, sans défaut, contrôlé à l'entrée : porteur de l'état de départ
#                      de la transition (p$transition$etat_de, passé par
#                      construire_table() ; #403, F403 (d)), qui choisit les
#                      statuts et l'hypothèse nulle (selon_etat_de(),
#                      R/brut.R) ; aucune fonction appelée ne lit
#                      p$transition ;
#   recette          : recette validée (deduire_recette()), dont sont lues les
#                      propriétés ponderation_montants et montants_par_tete
#                      (ADR 0027, point 2.2 ; #633) ; NULL (appel direct) : sans
#                      pondération. Son désaccord avec les colonnes pondérées de
#                      `exposition` ou avec le positionnement, comme la relation
#                      lissee (refusée avant toute étape, ADMISSION_PONDERATION),
#                      est une erreur de programmation.
# Sous une pondération par les montants (#633 ; ADR 0027, annotation du
# 24/12/2026, (g)) : aucun test, aucun tirage, replications et graine sans effet
# (avertissement validation_ponderee_sans_tirage) ; resultat porte en plus
# cellules_montants, rapport_oa_pondere (une ligne) et sous_groupes_ponderes, et
# parametres, statuts_montants ; diagnostics, trois totaux de montants. En
# décomptes ne restent que le SMR et ses bornes exactes, comme sans le rôle ; sous
# positionnee, dont theta est alors theta^w (smr_pondere), que les événements.
# Relation positionnee : la grille (clés, âges, E^c, D, q~) est celle du
# positionnement (même exposition, même table, même plage : contrôlé,
# erreur de programmation sinon) ; attendus A_c = theta^_s A~_c, force
# theta^_s mu~_c, q_c = 1 - exp(-theta^_s mu~_c) (critère d'actuary du
# 07/11/2026 : calculés sur la force, finis même si la table positionnée
# vaut 1 par arrondi, état qx_arrondi_un).
# Relation lissee (#224) : grille par grille_plage() (module exposition),
# clés et âges identical() à ceux de la table construite (erreur de
# programmation sinon) ; q_c = construite$qx, refus taux_table_egal_un
# (message propre) si q_c = 1 et E^c > 0, avant attendus_cellules() ; mu_c =
# -ln(1 - q_c), A_c = E^c mu_c ; ddl = n - somme des leviers
# (construite$levier) des cellules retenues, par segment puis sur les
# segments (= n - somme des ddl effectifs quand toute cellule pondérée par
# le lissage est retenue ; ADR 0017, point 5.5) ; contribution d'un segment
# où le lissage interpole : nombre exact de ses cellules retenues de poids
# nul (#239).
# Aucun contrôle (#82 ; ADR 0007, annotation du 17/10/2026, (c) et (d)) :
# construire_table() a validé la segmentation et les paramètres
# (valider_plan()), la table (contrôle 1.3) et les entrées
# (controler_entrees_validation()) une fois, dans controler_entrees().
# Rend list(parametres, resultat (cellules, statistiques, sous_groupes,
# sequences_runs, monte_carlo ; tables en montants sous une pondération),
# diagnostics, avertissements). Aucune copie de
# la table (ADR 0015, point 5).
calculer_validation <- function(exposition, segmentation, par_annee, convention, table, table_reference,
                                relation_table, plage_ages, tranches_age, niveau, replications, graine,
                                positionnement, construite, ddl_effectifs, etat_de, recette = NULL) {
  if (missing(etat_de))
    stop("calculer_validation() : etat_de absent (erreur de programmation).", call. = FALSE)
  if (!etat_de_mention_admis(etat_de))
    stop(paste("calculer_validation() : etat_de hors de la forme admise (character de longueur 1 sans attribut,",
               "valeur de ETATS_DE_MENTION) (erreur de programmation)."), call. = FALSE)
  manquantes <- setdiff(c(segmentation, "age", if (isTRUE(par_annee)) "annee", "evenements", "exposition_centrale"),
                        names(exposition))
  if (length(manquantes))
    stop(sprintf("calculer_validation() : colonne(s) %s absente(s) de la table d'exposition (erreur de programmation).",
                 paste(manquantes, collapse = ", ")), call. = FALSE)
  positionnee <- switch(relation_table, independante = , ajustee_hors_outil = , lissee = FALSE, positionnee = TRUE,
                        stop("calculer_validation() : relation inconnue (erreur de programmation).", call. = FALSE))
  lissee <- identical(relation_table, "lissee")
  if (positionnee && is.null(positionnement))
    stop("calculer_validation() : étape positionnement requise sous la relation positionnee (erreur de programmation).",
         call. = FALSE)
  ponderee <- isTRUE(recette$ponderation_montants)
  if (ponderee != ("evenements_ponderes" %in% names(exposition)) || (ponderee && lissee) ||
      (positionnee && ponderee != !is.null(positionnement$resultat$smr_pondere)))
    stop(paste("calculer_validation() : recette, relation, positionnement et colonnes pondérées de la table d'exposition",
               "incompatibles (erreur de programmation)."), call. = FALSE)
  # p : constante de la relation, ou, sous positionnee, lu du positionnement
  # (RELATIONS_TABLE[["positionnee"]] NA : « lu du positionnement » ; #588,
  # G3, P2).
  methode_pos <- if (positionnee) positionnement$parametres$methode
  pe <- if (positionnee) positionnement$parametres$parametres_estimes else RELATIONS_TABLE[[relation_table]]
  if (lissee && (is.null(construite) || is.null(ddl_effectifs) || !("levier" %in% names(construite)) ||
                 !forme_exacte(construite[["ponderee"]], "logical") || anyNA(construite[["ponderee"]]) ||
                 !forme_exacte(ddl_effectifs[["dimension_non_penalisee"]], "integer") ||
                 anyNA(ddl_effectifs[["dimension_non_penalisee"]])))
    stop(paste("calculer_validation() : table construite avec les colonnes levier et ponderee (logical, sans NA),",
               "ddl effectifs et dimension de l'espace non pénalisé (integer, sans NA) requis sous la relation",
               "lissee (erreur de programmation)."), call. = FALSE)
  if (lissee) {
    # Grille unique (ADR 0017, point 10.2), q de la table construite apparié
    # par (segment, âge) : clés et âges identiques, dans le même ordre.
    ap <- grille_plage(exposition, segmentation, par_annee, plage_ages)
    cel <- ap$cellules
    seg_cles <- cel[!duplicated(ap$segment), segmentation, drop = FALSE]
    rownames(seg_cles) <- NULL
    if (!identical(lapply(cel[c(segmentation, "age")], identity),
                   lapply(construite[c(segmentation, "age")], identity)) ||
        !identical(lapply(seg_cles, identity), lapply(ddl_effectifs[segmentation], identity)) ||
        !forme_exacte(ddl_effectifs[["ddl_effectifs"]], "double"))
      stop("calculer_validation() : grille différente de celle de la table construite (erreur de programmation).",
           call. = FALSE)
    # 0 <= d_s <= n_s (ADR 0017, point 5.7 (ii)), n_s compté sur la grille.
    d_s <- ddl_effectifs[["dimension_non_penalisee"]]
    if (any(d_s < 0L | d_s > tabulate(ap$segment, nrow(seg_cles))))
      stop(paste("calculer_validation() : dimension de l'espace non pénalisé hors de [0, nombre de cellules du",
                 "segment] (erreur de programmation)."), call. = FALSE)
    qx_c <- construite$qx
    un <- qx_c == 1 & cel$exposition_centrale > 0
    if (any(un))
      refuser("validation", "taux_table_egal_un",
              formuler(paste("Validation : %d cellule(s) exposée(s) où la table construite donne q_x = 1 (arrondi) :",
                             "l'attendu A = E^c (-ln(1 - q_x)) est infini, le modèle de Poisson ne s'applique pas."),
                       sum(un)),
              list(cellules = sum(un)))
    cel$qx_table <- qx_c
    ap$appariement_sexe <- "par_segment"
  } else {
    ap <- apparier_table(exposition, segmentation, par_annee, table, plage_ages, table_reference, "validation")
    cel <- ap$cellules
  }
  at <- attendus_cellules(cel$exposition_centrale, cel$evenements, cel$qx_table, table_reference, "validation")
  ret <- at$etat == "retenue"
  # Sous lissee (ADR 0017, point 5.5 (iii)) : leviers de la table construite,
  # lus cellule par cellule dans l'ordre de la grille, sommés par segment sur
  # les seules cellules retenues (C+) ; une cellule pondérée par le lissage
  # mais non retenue (E^c = 0 sous la recette agregats) en est exclue.
  # Interpolation exacte (#239), détectée par la structure, sans tolérance
  # (règle écrite une seule fois, ADR 0017, point 5.8 (v)) : segment k tel que
  # d_k >= 1 et qui compte exactement d_k cellules pondérées (colonne ponderee
  # de la table construite, déclarée par le lisseur, #386 ; d_k = colonne
  # dimension_non_penalisee de ddl_effectifs, dimension du noyau de la
  # pénalité du lisseur, #242), retenues ou non ; jamais quand d_k = 0
  # (pénalité définie positive : aucun levier ne vaut 1, point 5.8 (vi)). Exacte
  # sous l'unisolvence du noyau (point 5.8 (vii)). Le lissage y interpole, chaque
  # levier pondéré vaut 1 en arithmétique exacte (complément de Schur, avis
  # d'actuary) et la somme des leviers retenus est posée au nombre de
  # cellules retenues pondérées du segment : sa contribution au ddl vaut le
  # nombre exact de ses cellules retenues de poids nul, 0 quand toutes sont
  # pondérées (en flottant, écart de ±1e-15 à ±1e-11 sans cette règle).
  if (lissee) {
    lev <- construite$levier
    pond <- construite$ponderee
    interpolation <- vapply(seq_len(nrow(seg_cles)), function(k)
      d_s[k] >= 1L && sum(pond[ap$segment == k]) == d_s[k], NA)
    retenus <- vapply(seq_len(nrow(seg_cles)), function(k)
      if (interpolation[k]) as.numeric(sum(ret & ap$segment == k & pond)) else sum(lev[ret & ap$segment == k]), 0)
  }
  # Table validée : la référence (p = 0, ajustee_hors_outil), la table
  # positionnée, sur l'échelle de la force (positionnee), ou la table lissée
  # (lissee : qx_table porte g, taux_table mu = -ln(1 - g)).
  qx_v <- cel$qx_table; mu_v <- at$taux_table; A_v <- at$attendus
  if (positionnee) {
    pc <- positionnement$resultat$cellules
    colonnes <- c(segmentation, "age", if (isTRUE(par_annee)) "annee", "exposition_centrale", "evenements", "qx_table")
    smr_m <- identical(methode_pos, "smr")
    # Table des segments du positionnement : smr sous smr, ajustement sous
    # brass et glm_reference (#588, #589, G2) ; sous une pondération,
    # smr_pondere, dont la table positionnée est l'image (#633).
    sm <- if (ponderee) positionnement$resultat$smr_pondere
          else if (smr_m) positionnement$resultat$smr else positionnement$resultat$ajustement
    seg_cles <- cel[!duplicated(ap$segment), segmentation, drop = FALSE]
    rownames(seg_cles) <- NULL
    if (!identical(cel[colonnes], pc[colonnes]) || !identical(at$etat, pc$etat) ||
        !identical(seg_cles, sm[segmentation]) || !identical(positionnement$parametres$plage_ages, plage_ages))
      stop("calculer_validation() : grille différente de celle du positionnement (erreur de programmation).",
           call. = FALSE)
    if (smr_m) {
      theta <- sm$smr[ap$segment]
      mu_v <- theta * at$taux_table
      A_v <- theta * at$attendus
    } else {
      # Taux ajusté et attendus lus tels quels (G3).
      mu_v <- pc$taux_positionne
      A_v <- pc$attendus_positionnes
    }
    qx_v <- -expm1(-mu_v)
  }
  # Décomptes d'événements en double, puis rangement en integer (#199 ; ADR
  # 0009, point 9.6, (iii)) avant statistiques_validation() et tout tirage
  # (#348 ; forme F348 ; spécification d'actuary-approfondi, Q5) : sous
  # positionnee, l'effectif O_s tiré par rmultinom() est une somme partielle
  # d'événements positifs, au plus le total ; refus denombrement_hors_plage
  # au-delà de .Machine$integer.max, gardes dans leur ordre : pour toute
  # entrée qui atteint aujourd'hui les gardes, le refus et sa grandeur citée
  # restent identiques ; une entrée refusée plus loin sur
  # sous_groupes/observes (sous_groupes_validation()) cite désormais la
  # garde avancée, au même motif. Garde défensive : le total de l'étape
  # exposition est gardé (M397).
  sans_attendu <- at$etat %in% c("evenement_sans_exposition", "evenement_sous_taux_nul")
  ev_sans_d <- sum(as.numeric(cel$evenements[sans_attendu]))
  total_d <- sum(as.numeric(exposition$evenements))
  ev_sans <- denombrement_entier(ev_sans_d, "validation", "evenements_sans_attendu")
  ev_hors <- denombrement_entier(ap$hors_plage$evenements, "validation", "evenements_hors_plage")
  total <- denombrement_entier(total_d, "validation", "evenements_total")
  # Séquence des suites : segment x année.
  sequence <- if (isTRUE(par_annee)) (ap$segment - 1L) * length(unique(cel$annee)) + match(cel$annee, sort(unique(cel$annee)))
              else ap$segment
  s <- if (ponderee)
         statistiques_validation_ponderee(cel$evenements, cel$exposition_centrale, at$attendus, at$etat, sequence,
                                          cel$age, niveau, relation_table, etat_de, methode_pos)
       else
         statistiques_validation(cel$evenements, cel$exposition_centrale, qx_v, mu_v, A_v,
                                 at$etat, sequence, cel$age, niveau, relation_table, replications, graine,
                                 if (positionnee) ap$segment, if (lissee) sum(retenus), etat_de = etat_de,
                                 methode_positionnement = methode_pos, parametres_estimes = if (positionnee) pe)
  tranche <- findInterval(cel$age, tranches_age)
  cel$taux_table <- at$taux_table
  # smr_positionnement sous smr seulement ; taux_positionne sous les deux
  # méthodes (#588, G3).
  if (positionnee) {
    if (smr_m) cel$smr_positionnement <- theta
    cel$taux_positionne <- mu_v
  }
  for (k in names(s$cellules)) cel[[k]] <- s$cellules[[k]]
  cel$tranche_age <- as.integer(tranches_age[tranche])
  cel$etat <- at$etat
  segments_cles <- cel[!duplicated(ap$segment), segmentation, drop = FALSE]
  rownames(segments_cles) <- NULL
  sg <- if (ponderee)
          sous_groupes_sans_tests(
            sous_groupes_validation(cel, ap$segment, segments_cles, tranche, tranches_age, plage_ages, cel$evenements,
                                    at$attendus, ret, isTRUE(par_annee), niveau,
                                    if (positionnee) "ajustee_hors_outil" else relation_table),
            relation_table)
        else
          sous_groupes_validation(cel, ap$segment, segments_cles, tranche, tranches_age, plage_ages, cel$evenements,
                                  A_v, ret, isTRUE(par_annee), niveau, relation_table, methode_pos,
                                  if (positionnee && !smr_m) pe)
  # Grandeurs en montants (#633) : attendus sous la table validée, theta^w E^w mu~
  # sous positionnee ; ensemble des cellules retenues, puis mêmes sous-groupes,
  # dans le même ordre, que sous_groupes.
  if (ponderee) {
    fm <- former_cellules_montants(exposition, segmentation, par_annee, plage_ages, cel, at$taux_table, at$etat)
    cm <- fm$cellules
    if (positionnee) cm$attendus_ponderes <- theta * cm$attendus_ponderes
    cm$etat <- NULL
    cm$tranche_age <- cel$tranche_age
    cm$etat <- at$etat
    rapport <- function(cle, n) rapports_montants(cm, cle, n, ap$segment, ret, relation_table, niveau)
    ensemble <- rapport(rep(1L, nrow(cm)), 1L)
    ensemble <- ensemble[setdiff(names(ensemble), c("part_attendus", "concentration_montant_reste"))]
    rg <- regroupements_validation(cel, ap$segment, segments_cles, tranche, length(tranches_age), isTRUE(par_annee))
    sgp <- cbind(sg[seq_len(match("cellules_retenues", names(sg)))],
                 do.call(rbind, lapply(rg, function(g) rapport(g$cle, g$n_g))))
    dm <- identite_montants(ensemble$evenements_ponderes, sum(cm$evenements_ponderes[sans_attendu]),
                            fm$evenements_ponderes_hors_plage, sum(exposition$evenements_ponderes), nrow(exposition),
                            "validation")
  }
  # Séquences : clés du segment (et année).
  seq_cles <- cel[match(s$sequences$sequence, sequence), c(segmentation, if (isTRUE(par_annee)) "annee"), drop = FALSE]
  rownames(seq_cles) <- NULL
  sequences_runs <- cbind(seq_cles, s$sequences[c("positifs", "negatifs", "runs")])

  # Décomptes et identité des événements (M253, point 5).
  O <- sum(as.numeric(cel$evenements[ret]))
  # Identité vérifiée en double (décomptes rangés en integer avant les
  # statistiques, #348) ; l'avertissement qui suit cite la valeur rangée.
  if (!identical(O + ev_sans_d + ap$hors_plage$evenements, total_d))
    stop("calculer_validation() : décomptes d'événements incohérents (erreur de programmation).", call. = FALSE)
  avert <- avertissements_vides()
  if (any(sans_attendu))
    avert <- avertir(avert, "validation", "evenements_sans_attendu",
                     sprintf(paste("Validation : %d cellule(s) qui comptent %d événement(s) sans attendu (exposition",
                                   "nulle, ou q_x de la table nul) : statistiques non définies dans ces cellules (états",
                                   "evenement_sans_exposition, evenement_sous_taux_nul) ; événements restitués à part,",
                                   "non comptés dans O."),
                             sum(sans_attendu), ev_sans),
                     sum(sans_attendu))
  if (ponderee)
    avert <- avertir(avert, "validation", "validation_ponderee_sans_tirage",
                     paste("Étape validation sous le rôle « montant » : aucun test n'est défini sur des montants et aucun",
                           "tirage n'est effectué. Les paramètres replications et graine, exigés par la forme du plan, sont",
                           "sans effet sur les résultats. Les tests relèvent d'une construction sans le rôle « montant » sur",
                           "les mêmes données ; ils y portent sur des décomptes et, sous la relation « positionnee », sur la",
                           "table positionnée non pondérée, non sur la table pondérée."),
                     1)
  etats <- data.frame(etat = ETATS_CELLULE_VALIDATION,
                      cellules = vapply(ETATS_CELLULE_VALIDATION, function(e) sum(at$etat == e), 0L, USE.NAMES = FALSE),
                      evenements = denombrement_entier(vapply(ETATS_CELLULE_VALIDATION, function(e)
                        sum(as.numeric(cel$evenements[at$etat == e])), 0, USE.NAMES = FALSE),
                        "validation", "etats/evenements"),
                      stringsAsFactors = FALSE)
  # Sous lissee : table_reference et table_nom absents, ddl_effectifs
  # (clés, ddl_effectifs recopiés, ddl_effectifs_retenus : somme des leviers
  # des cellules retenues, en double, nombre de cellules retenues pondérées
  # sous interpolation exacte ; ADR 0017, point 5.5 (iii) ;
  # interpolation_exacte, logique par segment, #239) après
  # parametres_estimes (NA_integer_), appariement_sexe « par_segment » (#224).
  ddl_p <- if (lissee) {
    d_ <- ddl_effectifs[c(segmentation, "ddl_effectifs")]
    rownames(d_) <- NULL
    d_$ddl_effectifs_retenus <- retenus
    d_$interpolation_exacte <- interpolation
    d_
  }
  parametres <- c(if (!lissee) list(table_reference = table_reference, table_nom = attr(table, "nom", exact = TRUE)),
                  list(relation_table = relation_table, parametres_estimes = pe),
                  if (lissee) list(ddl_effectifs = ddl_p),
                  list(plage_ages = plage_ages,
                       tranches_age = tranches_age, niveau = niveau, replications = replications,
                       convention = convention, appariement_sexe = ap$appariement_sexe,
                       n_max_wilcoxon_exact = N_MAX_WILCOXON_EXACT, n_max_runs_exact = N_MAX_RUNS_EXACT,
                       seuil_attendus_regroupement = SEUIL_ATTENDUS_REGROUPEMENT,
                       hypothese_nulle = if (ponderee) HYPOTHESE_VALIDATION_PONDEREE else switch(relation_table,
                                                independante = , ajustee_hors_outil =
                                                  selon_etat_de(HYPOTHESE_VALIDATION_PAR_ETAT_DE, etat_de),
                                                positionnee =
                                                  if (smr_m)
                                                    selon_etat_de(HYPOTHESE_VALIDATION_POSITIONNEE_PAR_ETAT_DE, etat_de)
                                                  else
                                                    selon_etat_de(HYPOTHESE_VALIDATION_POSITIONNEE_AJUSTEE_PAR_ETAT_DE,
                                                                  etat_de),
                                                lissee =
                                                  selon_etat_de(HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE, etat_de),
                                                stop("calculer_validation() : relation inconnue (erreur de programmation).",
                                                     call. = FALSE)),
                       reference_methode = REFERENCE_METHODE_VALIDATION,
                       statuts_sous_groupes = texte_moteur(statuts_validation(relation_table, etat_de, methode_pos)[
                         statuts_validation(relation_table, etat_de, methode_pos)$statistique == "sous_groupes",
                         c("grandeur", "statut")])),
                  if (ponderee) list(statuts_montants = statuts_validation_montants(relation_table,
                                                                                    recette$montants_par_tete)))
  rownames(parametres$statuts_sous_groupes) <- NULL
  if (ponderee) {
    # Grandeurs en décomptes non calculées : toutes sous positionnee, les
    # p-valeurs sous independante.
    k <- switch(relation_table, independante = c("p_valeurs", "p_valeurs_asymptotiques"),
                positionnee = parametres$statuts_sous_groupes$grandeur)
    parametres$statuts_sous_groupes$statut[parametres$statuts_sous_groupes$grandeur %in% k] <- texte_moteur(NON_CALCULE)
  }
  list(parametres = parametres,
       resultat = c(list(cellules = cel, statistiques = texte_moteur(s$statistiques), sous_groupes = sg,
                         sequences_runs = sequences_runs,
                         monte_carlo = list(replications = replications, tirages_effectues = s$tirages_effectues,
                                            graine = graine)),
                    if (ponderee) list(cellules_montants = cm, rapport_oa_pondere = ensemble, sous_groupes_ponderes = sgp)),
       diagnostics = c(list(cellules = nrow(cel), cellules_retenues = sum(ret), etats = etats,
                          evenements_sans_attendu = ev_sans, cellules_hors_plage = ap$hors_plage$cellules,
                          evenements_hors_plage = ev_hors,
                          exposition_hors_plage = ap$hors_plage$exposition, evenements_total = total),
                       if (ponderee) dm),
       avertissements = avert)
}

# --- étape `homogeneite` (#168) ------------------------------------------------
#
# Test d'homogénéité entre segments (E2.9, E2.12 ; forme décidée par le
# mainteneur, M209 ; périmètre complet, M290 ; spécification
# d'actuary-approfondi, #168, commentaire 6705873492 ; avis de forme (0''),
# F10, F11, M292 ; F11 confirmé, M294). Notations : cellule c (âge, et année
# civile si par_annee) de plage_ages ; segment s ; D_sc décès, E_sc exposition
# centrale (étape exposition) ; D_.c et E_.c sommes sur les segments ;
# pi_sc = E_sc / E_.c. Strate : la cellule (test global, tranches), ou
# cellule x modalité de l'autre variable (test par variable) ; groupe : le
# segment, ou la modalité de la variable testée. H0 : taux communs aux
# groupes de chaque strate ; conditionnellement à D_.c, loi multinomiale
# (D_.c ; pi_c), libre du taux commun. T = U' V^- U, U = O - A, A = somme de
# D_. pi, V = somme de D_. (diag pi - pi pi'), sur les strates informatives
# (D_. > 0, au moins deux groupes exposés) ; ddl = rang de V. Aucun verdict,
# aucun seuil ; formules sans attribution (M200). Étape aléatoire : chaque
# jeu de réplications tire sous sous_graine(graine du plan), flux propre à
# l'étape (F11, M294).

# États d'un test (resultat$tests$etat) : produite ;
# evenement_sans_exposition (une cellule du test porte un événement sans
# exposition, E_sc = 0 et D_sc > 0 : test non produit, sans refus, décision
# 7 de #124, granularité Q4 de M290) ; moins_de_deux_segments_informatifs
# (ddl = 0 : tests non produits, sans refus) ; precision_insuffisante (un
# pivot de l'élimination sans soustraction de T n'est pas fini et > 0 : T
# non calculable par cette méthode en double précision, même critère et même
# fonction que theta_80 ; T et p-valeurs NA, aucun tirage, sans refus ;
# décision du mainteneur du 21/11/2026, M570, P1 (a) ; #334).
ETATS_TESTS_HOMOGENEITE <- c("produite", "evenement_sans_exposition", "moins_de_deux_segments_informatifs",
                             "precision_insuffisante")
# États de la p-valeur exacte (resultat$tests$etat_p_exacte) : ceux du test
# quand il n'est pas produit ; sinon produite (deux groupes comparés),
# plus_de_deux_groupes, convolution_au_dela_n_max (coût de la convolution
# au-delà de N_MAX_PRODUITS_CONVOLUTION, brique de #167, F3), ou
# non_produite_par_cette_version (somme des tranches : la loi exacte d'une
# somme de statistiques de tranche n'est pas mise en oeuvre).
ETATS_P_EXACTE_HOMOGENEITE <- c("produite", "plus_de_deux_groupes", "convolution_au_dela_n_max",
                                "non_produite_par_cette_version", "evenement_sans_exposition",
                                "moins_de_deux_segments_informatifs", "precision_insuffisante")
# États d'une ligne de resultat$segments, par priorité :
# evenement_sans_exposition pour un segment d'exposition nulle sur la portée
# qui y porte des décès (reprise de l'audit, m1) ; segment_sans_exposition
# (E_s = 0 sur la portée, sans décès : hors du test, hors de ddl, O = A = 0) ;
# evenement_sans_exposition (portée dont une cellule porte un événement sans
# exposition : z non produit) ; variance_nulle (V_ss, somme des w_sk sans
# soustraction (#334), nulle en double précision ; en arithmétique exacte,
# segment exposé dans aucune strate informative : cellules où il est seul
# exposé, ou sans décès ; par arrondi seulement quand tous les produits
# D_.c pi_sc pi_kc sont arrondis à 0 (sous 2^-1075 ≈ 2,5e-324 ; parts
# d'exposition infimes) ; z et theta_80 non définis ; aucun signal ; spécification
# d'actuary-approfondi de #336, D8, et de #333, Q4, § 1) ; produite.
ETATS_SEGMENTS_HOMOGENEITE <- c("produite", "segment_sans_exposition", "evenement_sans_exposition", "variance_nulle")
# Hypothèse nulle (spécification de #168, § 1), dans les paramètres de l'étape ;
# mention d'indépendance des unités (M278, #159) de nature tests_segments
# (#374, M604, D6 (a)), comme en fin des statuts des trois p-valeurs de
# STATUTS_HOMOGENEITE_PAR_ETAT_DE (#359, F359) ; un jeu par porteur de l'état
# de départ (jeux_par_etat_de(), R/brut.R ; #403, F403 (c)), choisi dans
# calculer_homogeneite().
HYPOTHESE_HOMOGENEITE_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) texte_moteur(paste(
  "H0 : D_sc ~ Poisson(E_sc mu_c) indépendants, mu_c commun à tous les segments s dans chaque cellule c de la",
  "plage (âge, et année civile si par_annee), force constante sur la cellule, exposition centrale E tenue pour",
  "fixe ; conditionnellement à D_.c, (D_1c, ..., D_Sc) suit la loi multinomiale (D_.c ; pi_c), pi_sc =",
  "E_sc / E_.c, libre de mu_c ; test par variable : mêmes lois, strates cellule x modalité de l'autre variable,",
  "groupes modalités de la variable testée ;", mention_independance("tests_segments", etat_de = etat_de))))
# Référence de méthode (forme M209, E2.12) : source relue sur l'image le
# 07/11/2026 (M290, M305) ; URL, SHA-256 des fichiers lus et pages
# consignés, écarts de l'outil à la source nommés.
REFERENCE_METHODE_HOMOGENEITE <- texte_moteur(paste(
  "Breslow N. E., Day N. E. (1987), Statistical Methods in Cancer Research, vol. II, IARC Scientific Publications",
  "n° 82 ; chap. 3, https://publications.iarc.who.int/download/SP82_vol2-3.pdf, SHA-256",
  "8c20ae8827229febf2f21aca19abf695ad436542ab5875ed2568d7232e6d0dba : § 3.5, éq. (3.13), p. 104 ; § 3.6, p. 107-108 ;",
  "§ 3.6 (f), éq. (3.23)-(3.24), p. 113-114 ; § 3.6 (g), p. 114-115 (exemple) ; chap. 4,",
  "https://publications.iarc.who.int/download/SP82_vol2-4.pdf,",
  "SHA-256 a270d917a68b30985b27c37f3d1cf7b1dbd92aed6bee1c7318c23f8863e0cac9 : § 4.2, p. 131-135 ; consultés le",
  "07/11/2026, lus sur l'image ; source de méthode, qui ne prescrit rien pour l'actuariat ; écarts documentés :",
  "degrés de liberté pris au rang de V (K - 1 dans la source), tests par tranche d'âge et leur somme, p-valeur",
  "exacte bilatérale à deux groupes et p-valeur de Monte-Carlo conditionnelle, absents de la source"))

# Écart minimal détectable par segment du test global (#218, E2.15 ;
# spécification d'actuary-approfondi, commentaire 7012205013 ; avis de forme
# F218, M545, D4 (a)) : conventions du package (niveau du test, puissance
# visée, seuil du signal ecart_minimal_detectable), restituées dans les
# paramètres de l'étape ; ce ne sont pas des paramètres du plan (format du
# plan et VERSION_FICHE inchangés). Seuil : décision du mainteneur du
# 11/11/2026, convention sans source chiffrée.
NIVEAU_ECART_MINIMAL <- 0.05
PUISSANCE_ECART_MINIMAL <- 0.80
SEUIL_ECART_MINIMAL <- 1.25
# États d'une branche de resultat$ecart_minimal, par priorité : état du test
# global s'il n'est pas produit (evenement_sans_exposition,
# moins_de_deux_segments_informatifs, precision_insuffisante : hérité sans
# signal, M570, P1 (a)) ; sinon état de la ligne globale du
# segment dans resultat$segments s'il n'est pas produit
# (segment_sans_exposition, variance_nulle ; evenement_sans_exposition) ;
# sinon produite, non_atteint quand la limite de lambda_s(theta) au bout de
# la branche reste au plus lambda_80 (1 + TOLERANCE_ECART_MINIMAL ; une
# limite +Inf compte au-delà, #338), ou precision_insuffisante quand la
# racine n'est pas calculable par cette méthode en double précision à cette
# tolérance, qu'elle soit ou non représentable (#340) : pivot de
# l'élimination non fini ou non positif (les deux branches), part
# d'exposition arrondie à 0 dans une strate où le segment et un autre
# segment sont exposés (limite non déterminée par le calcul : part du
# segment, branche + ; part des autres, branche - ; #333), limite NA, NaN
# ou -Inf, lambda_s encore au plus lambda_80 en |log theta| = 1024 (limite
# au-delà du seuil ; garde défensive), non-convergence d'uniroot (#339),
# postcondition non tenue (theta non fini, nul ou égal à 1, ou résidu au-delà
# de la tolérance) ; décision du mainteneur du 19/11/2026, (b) ; aucun
# signal. Valeur NA hors de l'état produite.
ETATS_ECART_MINIMAL_HOMOGENEITE <- c("produite", "non_atteint", "precision_insuffisante",
                                     "evenement_sans_exposition", "moins_de_deux_segments_informatifs",
                                     "segment_sans_exposition", "variance_nulle")
# Postcondition de la résolution : |lambda_s(theta_80) / lambda_80 - 1| au
# plus cette valeur (identité du critère 2 de #218), sinon état
# precision_insuffisante.
TOLERANCE_ECART_MINIMAL <- 1e-8
# Statut des deux branches de theta_80 (spécification, § 7 ; clause
# d'indépendance, Q3) : un gabarit, quatre substitutions d'une branche à
# l'autre. Sens de l'erreur sur la branche + (#331, spécification
# d'actuary-approfondi, Q5, corrigée à la reprise) : identité exacte theta -
# (1 + pi h)^2 = h (1 - 2 pi - pi^2 h), h = theta - 1, d'où rho > 1 si et
# seulement si pi < 1 / (1 + sqrt(theta)), soit theta < 1 + (1 - 2 pi) / pi^2
# (pi < 0,472 en theta_80 = 1,25) ; puissance réelle en approximation normale
# P(m, rho) = Phi((m - z) / rho) + Phi(-(m + z) / rho), croissante en m > 0 ;
# P = 0,80 en rho = 1, sous 0,80 sur (1, rho*), au moins 0,80 ailleurs (exact :
# en t = 1 / rho, dP/dt = a phi(a t) - b phi(b t) change de signe une seule
# fois), rho*^2 = 51,3865 (racine numérique, uniroot) ; rho^2 <= theta et max en
# theta de rho^2 = 1 / (4 pi (1 - pi)). Trois cas : prudent (rho <= 1) ;
# optimiste si rho reste sous rho* sur tout (1, theta_80] ; non établi sinon
# (puissance non monotone en theta). 51,38 (rho*^2 arrondi par défaut) et 0,0049
# (pi_c = 0,004889, racine de 1 / (4 pi (1 - pi)) = rho*^2, arrondi par excès)
# sont choisis pour que les conditions citées restent suffisantes. Branche -
# inchangée (rho < 1 pour pi < 0,5). etat_de : porteur de l'état de départ,
# qui choisit la cause de la mention d'indépendance (#403, F403 (c)) et le
# vocabulaire des événements (vocabulaire_transition(), R/brut.R ; #460).
statut_ecart_minimal <- function(superieur, etat_de) {
  paste("approximation asymptotique :", if (superieur) "plus petit theta > 1" else "plus grand theta < 1",
        "tel que lambda_s(theta) >= lambda_80, theta multipliant la force du seul segment s dans chaque cellule ;",
        "lambda_s(theta) = delta_s(theta)' V^- delta_s(theta), delta_s(theta) = somme sur les strates informatives",
        "du test global de D_.c (p_c(theta) - pi_c), p_jc(theta) = pi_jc w_j / somme sur k de pi_kc w_k, w_s =",
        "theta, w_j = 1 sinon : espérance exacte de U sachant les D_.c sous le modèle de Poisson à exposition tenue",
        "pour fixe ; V variance de U sous H0 (celle du test global) ; lambda_s(theta) strictement monotone sur",
        "chaque branche (exact), racine unique ; lambda_80 : non-centralité pour laquelle la loi du khi-deux non",
        "centrale à ddl degrés de liberté (ddl du test global) dépasse le quantile d'ordre 1 - niveau_ecart_minimal",
        "de la loi centrale avec la probabilité puissance_ecart_minimal (conventions) ; la variance de U sous",
        "l'alternative diffère de V : à deux segments en strate unique, en",
        "approximation normale, la puissance réelle en theta_80 s'écarte de puissance_ecart_minimal de 0,03 au plus",
        if (superieur) "quand theta_80 est au plus seuil_ecart_minimal,"
        else "quand theta_80 est au moins 1/seuil_ecart_minimal,",
        "davantage au-delà, et",
        if (superieur)
          paste("la valeur est prudente (theta_80 réel au plus aussi éloigné de 1) quand pi >= 1 / (1 +",
                "sqrt(theta_80)), pi part d'exposition du segment (environ 0,472 quand theta_80 vaut",
                "seuil_ecart_minimal), et, en deçà, où rho^2 = theta_80 / (1 + pi (theta_80 - 1))^2, rapport exact",
                "des variances de U sous l'alternative et sous H0, dépasse 1, optimiste (theta_80 réel plus éloigné",
                "de 1) si theta_80 <= 51,38 ou pi >= 0,0049, de sens non établi sinon (moins de 0,2",
                vocabulaire_transition("singulier", etat_de = etat_de), "attendu dans le segment en theta_80) ;")
        else "la valeur est prudente pour un segment minoritaire (theta_80 réel plus proche de 1) ;",
        "au-delà de deux segments ou à parts différentes entre strates, aucune borne établie ; lambda_80 (pchisq",
        "non centrale) et theta_80 (uniroot en log theta, lambda_s calculée sans soustraction) par résolution",
        "numérique : approximation numérique ; état non_atteint (NA) quand lambda_s(theta) reste au plus",
        "lambda_80 (1 + 1e-8), tolérance relative de la résolution numérique,",
        if (superieur) "lorsque theta tend vers l'infini ;" else "lorsque theta tend vers 0 ;",
        "état precision_insuffisante (NA) quand la racine n'est pas calculable par cette méthode en double",
        "précision à cette tolérance, qu'elle soit ou non représentable (pivot de l'élimination non fini ou non",
        "positif, limite indéterminée (dont une part d'exposition arrondie à 0 dans une strate où le segment et un",
        "autre segment sont exposés), résolution non convergée, ou postcondition |lambda_s(theta_80) / lambda_80 -",
        "1| <= 1e-8 non tenue) ;", mention_independance("ecart_minimal", etat_de = etat_de))
}

# Statuts (E2.20) des grandeurs de l'étape, par table du résultat (tests,
# segments, ecart_minimal) ; spécification de #168, § 4 ; deux lignes de
# ecart_minimal en fin (#218, spécification, § 7). Mention d'indépendance des
# p-valeurs de nature tests_segments (#374, M604, D6 (a)). Un jeu par porteur
# de l'état de départ (jeux_par_etat_de(), R/brut.R ; #403, F403 (c)), lu par
# selon_etat_de() dans calculer_homogeneite() ; événements nommés par
# vocabulaire_transition() (R/brut.R ; #460).
STATUTS_HOMOGENEITE_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) {
  ind <- mention_independance("tests_segments", etat_de = etat_de)
  ev <- vocabulaire_transition("pluriel", etat_de = etat_de)
  l <- list(
    c("tests", "strates_informatives",
      paste("décompte exact : strates (cellules ; cellule x modalité de l'autre variable pour un test par",
            "variable) où D_. > 0 et où au moins deux groupes sont exposés ; les autres strates apportent 0 à U",
            "et V (exact) ; somme_tranches : somme sur les tranches à ddl > 0")),
    c("tests", "groupes",
      paste("décompte exact : groupes (segments ; modalités de la variable testée) exposés dans une strate",
            "informative ; somme_tranches : NA (un décompte par tranche)")),
    c("tests", "statistique",
      paste("T = U' V^- U, U = O - A, V = somme sur les strates informatives de D_. (diag pi - pi pi') ; somme des T",
            "des tranches (ddl > 0) pour somme_tranches ; arithmétique flottante : par composante connexe du graphe",
            "groupes-strates, le groupe d'attendu A le plus grand (le plus petit indice à égalité) est la référence",
            "retirée ; V réduite factorisée par élimination sans soustraction (w_jk = somme sur les strates",
            "informatives de D_. pi_j pi_k, pivots formés de sommes de termes positifs), T = somme des y_i^2 / d_i, y",
            "obtenu de U des groupes retenus : approximation numérique ; T = +Inf quand la statistique dépasse le plus",
            "grand double ; état precision_insuffisante (T et p-valeurs NA) quand un pivot de l'élimination n'est",
            "pas fini et strictement positif")),
    c("tests", "ddl",
      paste("exact (combinatoire) : rang de V, nombre de groupes exposés dans les strates informatives moins nombre",
            "de composantes connexes du graphe groupes-strates ; somme des ddl des tranches pour somme_tranches")),
    c("tests", "p_asymptotique",
      paste("asymptotique : loi du khi-deux à ddl degrés de liberté quand l'information du test croît (plus",
            "petite valeur propre de V réduite -> infini), à nombre de groupes fixé, le nombre de strates étant",
            "fixe ou croissant (D_. pouvant rester borné dans chaque strate quand le nombre de strates croît) ;",
            "sous H0 avec E tenue pour fixe ; asymptotique aussi sous le modèle de survie ; queue supérieure ;",
            ind)),
    c("tests", "p_exacte",
      paste("exacte conditionnellement aux D_. de chaque strate sous H0, E tenue pour fixe, quand deux groupes",
            "seulement sont comparés ; asymptotique sous le modèle de survie ; O_1 somme de binomiales indépendantes",
            "Bin(D_., pi_1), groupe 1 : le groupe retenu, d'attendu A le plus petit, la référence (attendu le plus",
            "grand, le plus petit indice à égalité) étant retirée comme pour statistique ; p = P(|O_1 - A_1| >= |o_1 -",
            "A_1|), égalité à 1e-10 A_1 près ; convolution des dbinom,",
            "approximation numérique ; produite si le nombre de produits de la convolution est au plus",
            "N_MAX_PRODUITS_CONVOLUTION (état convolution_au_dela_n_max sinon) ; plus de deux groupes : état",
            "plus_de_deux_groupes ; somme_tranches : état non_produite_par_cette_version ;", ind)),
    c("tests", "p_monte_carlo",
      paste("niveau exact conditionnellement aux D_. de chaque strate sous H0, E tenue pour fixe : P_H0(p_MC <=",
            "alpha) <= alpha, p_MC = (1 + K) / (B + 1), queue supérieure ; asymptotique sous le modèle de survie ;",
            "réplications multinomiales (D_. ; pi) par strate sous la graine du plan, un seul jeu pour les tests",
            "global, tranche et somme_tranches, un jeu par test par variable ; e est l'erreur due au nombre fini de",
            "réplications, distincte de l'erreur d'estimation ;", ind)),
    c("tests", "erreur_monte_carlo",
      paste("erreur de Monte-Carlo e = sqrt(B p_MC (1 - p_MC)) / (B + 1), due au nombre fini de réplications,",
            "distincte de l'erreur d'estimation")),
    c("segments", "exposition_centrale",
      paste("descriptif : somme de E^c du segment sur les cellules de la portée (plage, ou tranche), hors cellules",
            "qui portent un événement sans exposition (restituées aux diagnostics)")),
    c("segments", "observes", paste("descriptif : O_s, somme des", ev, "du segment sur les mêmes cellules")),
    c("segments", "attendus",
      paste("descriptif : A_s = somme sur les mêmes cellules de D_.c pi_sc,", ev, "attendus si les taux étaient",
            "communs aux segments de chaque cellule (standardisation interne)")),
    c("segments", "rapport_observes_attendus",
      paste("descriptif : O_s / A_s, rapport interne au regroupé (standardisation interne) ; ce n'est pas un SMR",
            "rapporté à une table")),
    c("segments", "z",
      paste("z_s = (O_s - A_s) / sqrt(V_ss), écart réduit du segment au regroupé, de loi asymptotique N(0, 1) sous",
            "H0 (V_ss -> infini, même régime que p_asymptotique), E tenue pour fixe ; V_ss = somme des w_sk (k",
            "différent de s), sans soustraction ; U du groupe de référence de sa composante pris égal à moins la",
            "somme des U des autres groupes (identité exacte) ; aucune p-valeur produite ; calcul en arithmétique",
            "flottante, approximation numérique ; aucune correction de multiplicité ;",
            mention_independance("contraste_segments", etat_de = etat_de))),
    c("ecart_minimal", "theta_80_superieur", statut_ecart_minimal(TRUE, etat_de)),
    c("ecart_minimal", "theta_80_inferieur", statut_ecart_minimal(FALSE, etat_de)))
  texte_moteur(data.frame(table = vapply(l, `[`, "", 1L), grandeur = vapply(l, `[`, "", 2L),
                          statut = vapply(l, `[`, "", 3L), stringsAsFactors = FALSE))
})

# Contrôle les paramètres de l'étape `homogeneite` (valeurs ; les noms sont
# contrôlés par valider_plan()), dans l'ordre du catalogue, sous le module
# homogeneite : plage_ages (controler_plage_ages(), module exposition),
# tranches_age et replications (formes de `validation`), puis le refus
# inter-champs homogeneite_sans_segmentation (avis (0''), F10) :
# `segmentation` est le champ du plan, déjà contrôlé par
# controler_parametres_donnees(). Appelée par valider_plan() seule. Rend
# TRUE, invisible.
controler_parametres_homogeneite <- function(plage_ages, tranches_age, replications, segmentation) {
  controler_plage_ages(plage_ages, "homogeneite")
  controler_tranches_age(tranches_age, plage_ages, "homogeneite")
  controler_replications(replications, "homogeneite")
  if (!length(segmentation))
    refuser("homogeneite", "homogeneite_sans_segmentation",
            formuler(paste("Le test d'homogénéité compare les segments de la construction : le plan doit déclarer une",
                           "segmentation (champ segmentation non vide ; E2.9).")),
            list(segmentation = segmentation))
  invisible(TRUE)
}

# Somme de x par indice i (1..n), dans l'ordre des lignes ; 0 pour un
# indice sans ligne.
somme_par <- function(x, i, n) {
  s <- numeric(n)
  if (length(x)) {
    r <- rowsum(as.numeric(x), i, reorder = TRUE)
    s[as.integer(rownames(r))] <- r[, 1L]
  }
  s
}

# Élimination sans soustraction (type GTH) d'une matrice réduite V_g =
# diag(v_g) - W_g, v_j = somme des w_jk sur les groupes retenus (k != j)
# plus r_j, poids vers le groupe de référence de sa composante (forme F334,
# #334 ; spécification d'actuary-approfondi, Q3, § 1 ; correction (6′) de
# B30 pour theta_80). W : poids w_jk >= 0 hors diagonale (diagonale non lue),
# groupes retenus dans l'ordre où l'élimination les prend ; r : r_j >= 0.
# Pivot d_i = somme_{k > i} w_ik + r_i, multiplicateur L[k, i] = w_ki / d_i,
# puis w_kl += L[k, i] w_il et r_k += L[k, i] r_i : V_g = M diag(d) M', M
# unitriangulaire inférieure de termes -L ; seulement +, x et / sur des
# positifs. Évaluation de b' V_g^-1 b par colonne de B (m lignes) :
# substitution avant b_k += L[k, i] b_i, puis somme des b_i^2 / d_i
# (colSums). Seule élimination de l'étape, appelée par score_homogeneite()
# (statistique T) et par ecart_minimal_homogeneite() (lambda_s). Rend
# list(d (pivots), L (multiplicateurs), pivots (TRUE si tous les pivots
# sont finis et > 0), evaluer (fonction de B, une valeur par colonne)).
eliminer_sans_soustraction <- function(W, r) {
  m <- length(r)
  d <- numeric(m)
  L <- matrix(0, m, m)
  for (i in seq_len(m)) {
    k <- seq_len(m)[-seq_len(i)]
    d[i] <- sum(W[i, k]) + r[i]
    if (length(k)) {
      L[k, i] <- W[k, i] / d[i]
      W[k, k] <- W[k, k] + outer(L[k, i], W[i, k])
      r[k] <- r[k] + L[k, i] * r[i]
    }
  }
  evaluer <- function(B) {
    for (i in seq_len(m)) {
      k <- seq_len(m)[-seq_len(i)]
      if (length(k)) B[k, ] <- B[k, , drop = FALSE] + outer(L[k, i], B[i, ])
    }
    colSums(B * B / d)
  }
  list(d = d, L = L, pivots = all(is.finite(d) & d > 0), evaluer = evaluer)
}

# Cœur des tests du score conditionnels (spécification de #168, § 1), sur
# des lignes (groupe, strate) d'une portée : D décès, E exposition centrale,
# strate (1..K) et groupe (1..G) entiers ; aucune ligne d'une cellule qui
# porte un événement sans exposition (écartées par l'appelant) ; au plus une
# ligne par couple (strate, groupe) (lignes agrégées par l'appelant, #335 ;
# précondition contrôlée, erreur de programmation). Strate
# informative : D_. > 0 et au moins deux groupes à E > 0 ; ligne utilisée :
# strate informative et E > 0. Composantes connexes du graphe groupes-strates
# par union au plus petit indice ; système réduit : un groupe de référence
# (attendu le plus grand, le plus petit indice à égalité ; #334) retiré par
# composante (V réduite définie positive, U de somme nulle par composante :
# forme quadratique indépendante du choix en arithmétique exacte), factorisé
# par eliminer_sans_soustraction(). Rend list(O, A (par groupe, toutes les
# lignes), U (référence : moins la somme des autres U de sa composante), v
# (diagonale de V, par sommes hors diagonale), W (poids hors diagonale),
# utilisee (logique par ligne), presents, garde, ddl, strates_informatives,
# statistique (fonction d'une matrice de décès des lignes utilisées, une
# colonne par jeu ; observé et répliques passent par elle), pivots (TRUE si
# les pivots de l'élimination sont tous finis et > 0), t (observée ; NA si
# ddl = 0 ou pivots faux),
# poids, strate_tirage, effectifs (pour les réplications), groupe_utilise
# (groupe de chaque ligne utilisée) et composante (racine de la composante
# connexe de chaque groupe 1..G, lui-même pour un groupe absent), pour
# l'écart minimal détectable (#218), exacte (list(n, p, o, a) quand deux groupes seulement sont comparés, NULL
# sinon)).
score_homogeneite <- function(D, E, strate, groupe, K, G) {
  if (anyDuplicated((strate - 1) * as.numeric(G) + groupe))
    stop("score_homogeneite() : plusieurs lignes pour un même couple (strate, groupe) (erreur de programmation).",
         call. = FALSE)
  D <- as.numeric(D)
  Ds <- somme_par(D, strate, K)
  Es <- somme_par(E, strate, K)
  # ne compte des groupes distincts exposés (précondition : une ligne par
  # (strate, groupe)) ; strate informative : D_. > 0 et ne >= 2 (#336).
  ne <- somme_par(E > 0, strate, K)
  inf <- Ds > 0 & ne >= 2
  pi <- numeric(length(D))
  pos <- Es[strate] > 0
  pi[pos] <- E[pos] / Es[strate][pos]
  Ar <- Ds[strate] * pi
  u <- inf[strate] & E > 0
  gu <- as.integer(groupe[u]); Du <- D[u]; Au <- Ar[u]
  si <- which(inf)
  ru <- match(strate[u], si)
  presents <- sort(unique(gu))
  comp <- seq_len(G)
  racine <- function(g) { while (comp[g] != g) g <- comp[g]; g }
  for (gs in split(gu, ru)) {
    r <- unique(vapply(gs, racine, 0L))
    comp[r] <- min(r)
  }
  composante <- vapply(seq_len(G), racine, 0L)
  P <- matrix(0, length(si), G)
  P[cbind(ru, gu)] <- pi[u]
  # W : w_jk = somme sur les strates informatives de D_.c pi_jc pi_kc, hors
  # diagonale (diagonale 0), partagée avec ecart_minimal_homogeneite() ; v
  # (diagonale de V) par sommes hors diagonale, v_j = somme des w_jk (k !=
  # j), sans soustraction (identité exacte : somme des pi_kc = 1 sur les
  # lignes utilisées ; #334, spécification d'actuary-approfondi, Q3, § 1).
  # W symétrisée au bit avant tout usage : crossprod() ne garantit pas
  # w_jk == w_kj selon le BLAS ; sans cela v, et donc z, d'une paire de
  # segments en strates communes pouvaient différer au dernier bit (z non
  # opposés à deux segments ; revue finale de B33, m1, voie (b)). La moyenne
  # de deux doubles égaux est exacte : W déjà symétrique est inchangée.
  W <- crossprod(P, P * Ds[si])
  W <- (W + t(W)) / 2
  diag(W) <- 0
  v <- rowSums(W)
  # U = O - A par groupe : O somme d'entiers (exacte en double), A calculée
  # une fois ; deux jeux de mêmes O par groupe ont ainsi le même T au bit
  # près (ex aequo du Monte-Carlo préservés ; reprise de l'audit, C1).
  Ag <- rowsum(Au, gu, reorder = TRUE)[, 1L]
  # Groupe de référence de chaque composante : attendu A (lignes utilisées)
  # le plus grand, le plus petit indice à égalité (which.max) ; U d'un groupe
  # retenu a une erreur d'arrondi d'ordre eps A, et aucun U retenu ne subit
  # l'annulation d'un groupe dont la part tend vers 1 (#334, Q3, § 1, 3).
  A_u <- numeric(G)
  A_u[as.integer(names(Ag))] <- Ag
  ref <- vapply(split(presents, composante[presents]), function(m) m[which.max(A_u[m])], 0L, USE.NAMES = FALSE)
  garde <- setdiff(presents, ref)
  ref_de <- ref[match(composante[garde], composante[ref])]
  # T = U_g' V_g^-1 U_g par l'élimination sans soustraction (F334), groupes
  # retenus dans l'ordre croissant des indices, r_j = w_j,réf(j) ; T est
  # calculable si tous les pivots sont finis et > 0 (même critère que
  # theta_80 ; état precision_insuffisante du test sinon, décision du
  # mainteneur du 21/11/2026, M570, P1 (a)) ; T = +Inf quand la statistique
  # dépasse le plus grand double.
  el <- eliminer_sans_soustraction(W[garde, garde, drop = FALSE], W[cbind(garde, ref_de)])
  statistique <- function(Dm) {
    Um <- rowsum(Dm, gu, reorder = TRUE) - Ag
    Uk <- Um[match(garde, as.integer(rownames(Um))), , drop = FALSE]
    el$evaluer(Uk)
  }
  # U pour z : O - A des groupes retenus ; U du groupe de référence égal à
  # moins la somme des U des autres groupes de sa composante (identité
  # exacte : U somme à 0 dans chaque composante).
  U <- numeric(G)
  U[as.integer(names(Ag))] <- rowsum(Du, gu, reorder = TRUE)[, 1L] - Ag
  for (j in ref) U[j] <- -sum(U[setdiff(presents[composante[presents] == composante[j]], j)])
  ddl <- length(garde)
  exacte <- if (length(presents) == 2L && ddl == 1L)
    list(n = Ds[si], p = P[, garde], o = sum(Du[gu == garde]), a = sum(Au[gu == garde]))
  list(O = somme_par(D, groupe, G), A = somme_par(Ar, groupe, G), U = U, v = v, W = W,
       utilisee = u, presents = presents, garde = garde, ddl = ddl, strates_informatives = length(si),
       statistique = statistique, pivots = el$pivots,
       t = if (ddl && el$pivots) statistique(matrix(Du, ncol = 1L)) else NA_real_,
       poids = E[u], strate_tirage = ru, effectifs = Ds[si], groupe_utilise = gu,
       composante = composante, exacte = exacte)
}

# p-valeur exacte d'un test produit (score_homogeneite()) : deux groupes
# comparés, O_1 somme de binomiales indépendantes Bin(D_., pi_1) sur les
# strates informatives (loi_somme_binomiales(), brique de #167, F3), groupe
# 1 le groupe retenu (sc$garde : attendu A le plus petit, la référence étant
# retirée comme pour la statistique ; #334), p = P(|O_1 - A_1| >= |o_1 -
# A_1|), égalité à TOLERANCE_RESIDU_NUL x A_1 près ; en arithmétique exacte,
# O_1 - A_1 = -(O_2 - A_2) : p ne dépend du groupe retenu que par cette
# tolérance (rapportée à A_1) et par l'arrondi ; loi rendue sur son support,
# indexée par son attribut debut (une seule strate, même de 1e9 décès, est
# calculée sur son support, sans allocation proportionnelle à n ; #350) ;
# coût au-delà de N_MAX_PRODUITS_CONVOLUTION : état
# convolution_au_dela_n_max. Rend list(p, etat).
p_exacte_homogeneite <- function(sc) {
  e <- sc$exacte
  if (is.null(e)) return(list(p = NA_real_, etat = "plus_de_deux_groupes"))
  if (cout_convolution_binomiales(e$n, e$p) > N_MAX_PRODUITS_CONVOLUTION)
    return(list(p = NA_real_, etat = "convolution_au_dela_n_max"))
  loi <- loi_somme_binomiales(e$n, e$p)
  k <- attr(loi, "debut") + seq_along(loi) - 1
  ext <- abs(k - e$a) >= abs(e$o - e$a) - TOLERANCE_RESIDU_NUL * e$a
  list(p = min(1, sum(loi[ext])), etat = "produite")
}

# Non-centralité lambda_80 (#218, spécification, § 2) : P(khi2_ddl(lambda) >
# quantile d'ordre 1 - niveau de khi2_ddl) = puissance ; uniroot sur
# [0 ; haut], haut trouvé par doublement à partir de 1 (approximation
# numérique).
non_centralite_ecart_minimal <- function(ddl, niveau = NIVEAU_ECART_MINIMAL, puissance = PUISSANCE_ECART_MINIMAL) {
  q <- stats::qchisq(1 - niveau, ddl)
  f <- function(l) stats::pchisq(q, ddl, ncp = l, lower.tail = FALSE) - puissance
  haut <- 1
  while (f(haut) <= 0) haut <- 2 * haut
  stats::uniroot(f, c(0, haut), tol = 1e-13)$root
}

# Règle d'une branche de theta_80 (forme F339 ; #339 ; spécification
# d'actuary-approfondi, Q1 et Q2 de #338 et Q3 de #339). lambda : fonction
# de u = log theta (lambda_s du segment, limites exactes en +-Inf) ; signe : 1
# (theta > 1) ou -1 (theta < 1) ; lam80 : lambda_80 ; seuil : lambda_80 (1 +
# TOLERANCE_ECART_MINIMAL) ; pivots : TRUE si les pivots de la factorisation
# de L_s sont tous finis et > 0 (commun aux deux branches d'un segment, qui
# sont donc precision_insuffisante ensemble quand il est faux) ; maxiter :
# itérations de uniroot (1000L, sa valeur par défaut ; réduit seulement par
# les tests). Contrôles, dans cet ordre (Q1 et Q2 de #338) :
#   1. un pivot n'est pas fini et > 0 : precision_insuffisante, avant toute
#      évaluation de lambda (lambda n'est pas calculable : un d_i = +Inf
#      annule son terme et pourrait faire passer la limite sous le seuil,
#      donc un non_atteint, qui émet le signal, à tort) ;
#   2. limite lambda(+-infini) NA, NaN ou -Inf : precision_insuffisante
#      (garde défensive : avec des pivots finis et > 0, lambda est dans
#      [0 ; +Inf], sans NaN) ;
#   3. limite finie au plus seuil : non_atteint (une limite finie négative,
#      impossible, y tombe aussi) ;
#   4. sinon, limite +Inf comprise (la valeur exacte dépasse le plus grand
#      double, donc lambda_80 de très loin ; Inf <= seuil est faux) : racine
#      en u (uniroot, tolérance .Machine$double.eps) sur [h/2 (ou 0) ; h] (au
#      signe de la branche), h doublé depuis 1 tant que lambda(h) <=
#      lambda_80 et h < 1024 (lambda_s(+-1024) = lambda_s(+-infini)
#      exactement : exp(-1024) vaut 0 en double), de f(u) = min(lambda(u),
#      plus grand double) - lambda_80 : la troncature fait la substitution de
#      zeroin pour un +Inf en un point intérieur, sans son avertissement, et
#      ne change rien quand lambda est finie (Q1 de #338) ; si lambda(+-1024)
#      reste au plus lambda_80 : precision_insuffisante (voir le corps).
# uniroot sous check.conv = TRUE : la non-convergence en maxiter itérations
# devient precision_insuffisante, sans signal ; on la reconnaît à l'identité
# du message, régénéré par le même appel ngettext dans le domaine R-stats
# (l'erreur n'a pas de classe propre) ; toute autre erreur est relancée.
# lambda est sans avertissement (seulement +, x, /, exp, expm1, crossprod, sum
# sur des doubles) et sans NaN quand les pivots sont finis et > 0 ; les
# chemins qui suivent ne sont atteints par aucune donnée. Un NaN de lambda
# dans la boucle de doublement, en h < 1024, l'arrête sur l'erreur « missing
# value where TRUE/FALSE needed » ; en h = 1024, la condition vaut FALSE (NA
# && FALSE) et la boucle s'arrête sans erreur. Les bornes de uniroot ont donc
# été évaluées sans NaN par la boucle, sauf u = 0 (borne quand h = 1, que la
# boucle n'évalue pas) et |u| = 1024 : un NaN y donne l'erreur « f.lower =
# f(lower) is NA » (ou « f.upper = f(upper) is NA »). Seules les
# évaluations faites par zeroin sont sous le tryCatch de check.conv : un
# avertissement ou un NaN de lambda en un point intérieur y devient l'erreur
# relancée « convergence problem in zero finding: ... ». Un avertissement de
# lambda à la limite, dans la boucle de doublement, aux bornes évaluées par
# uniroot ou dans la postcondition n'est pas capté et sort tel quel. theta =
# exp(u) ; postcondition : theta fini, > 0, différent de 1, |lambda(log
# theta) / lambda_80 - 1| <= TOLERANCE_ECART_MINIMAL, sinon
# precision_insuffisante. Rend list(theta, etat).
resoudre_branche_ecart_minimal <- function(lambda, signe, lam80, seuil, pivots, maxiter = 1000L) {
  if (!pivots) return(list(theta = NA_real_, etat = "precision_insuffisante"))
  limite <- lambda(signe * Inf)
  if (is.na(limite) || limite == -Inf) return(list(theta = NA_real_, etat = "precision_insuffisante"))
  if (limite <= seuil) return(list(theta = NA_real_, etat = "non_atteint"))
  haut <- 1
  while (lambda(signe * haut) <= lam80 && haut < 1024) haut <- 2 * haut
  # lambda encore au plus lambda_80 en |u| = 1024 alors que la limite dépasse
  # le seuil : la précondition lambda(+-1024) = lambda(+-infini) n'est pas
  # tenue (le vrai lambda_s la tient), uniroot recevrait des bornes de même
  # signe et s'arrêterait ; racine non calculable par cette méthode (#340) :
  # precision_insuffisante, sans signal (constat CR2 de la revue finale de
  # B32). Un NaN en |u| = 1024 n'est pas capté ici (isTRUE) : uniroot lève
  # « f.upper = f(upper) is NA » (signe 1 ; « f.lower = f(lower) is NA »,
  # signe -1), comme avant.
  if (haut == 1024 && isTRUE(lambda(signe * haut) <= lam80))
    return(list(theta = NA_real_, etat = "precision_insuffisante"))
  bornes <- signe * c(if (haut > 1) haut / 2 else 0, haut)
  f <- function(u) min(lambda(u), .Machine$double.xmax) - lam80
  non_convergence <- sprintf(ngettext(maxiter, "_NOT_ converged in %d iteration", "_NOT_ converged in %d iterations",
                                      domain = "R-stats"), maxiter)
  r <- tryCatch(stats::uniroot(f, sort(bornes), tol = .Machine$double.eps, maxiter = maxiter, check.conv = TRUE),
                error = function(e) if (identical(conditionMessage(e), non_convergence)) NULL else stop(e))
  if (is.null(r)) return(list(theta = NA_real_, etat = "precision_insuffisante"))
  theta <- exp(r$root)
  if (!is.finite(theta) || theta <= 0 || theta == 1 ||
      !isTRUE(abs(lambda(log(theta)) / lam80 - 1) <= TOLERANCE_ECART_MINIMAL))
    return(list(theta = NA_real_, etat = "precision_insuffisante"))
  list(theta = theta, etat = "produite")
}

# Écart minimal détectable par segment du test global (#218 ; E2.15 ;
# spécification d'actuary-approfondi, commentaire 7012205013, § 2 et 4 ;
# avis de forme F218 ; correction du 19/11/2026, constat C1 de la revue
# finale de B30 : décisions du mainteneur du 19/11/2026, (a) clause « un seul
# système réduit » levée pour theta_80, (b) état precision_insuffisante).
# sc : objet de score_homogeneite() du test global ; etat_test : état du test
# global ; etats_segments : états des lignes globales de resultat$segments
# (un par segment, 1..S). V est celle du test global ; pour chaque segment s
# produit, s est la référence dans sa composante connexe C(s) (aucun ordre
# des segments ni référence du test global n'intervient) :
#   delta_j(theta) = -somme_c D_.c pi_jc h_c(theta), j dans C(s) \ {s}, de
#   même signe sur une branche ; lambda_s = b' L_s^-1 b, b_j = somme_c D_.c
#   pi_jc |h_c|, L_s = V restreinte à C(s) \ {s} (identité exacte avec
#   delta' V^- delta) ;
#   |h_c| en u = log theta sans soustraction, a_c = somme des E_kc (k != s) /
#   E_.c (jamais 1 - pi_sc) : pi_sc (-expm1(-u)) / (a_c e^-u + pi_sc) si
#   u >= 0, pi_sc (-expm1(u)) / (a_c + pi_sc e^u) sinon ; 0 si pi_sc = 0 ou
#   a_c = 0, sans terme (pi_sc = 0 : s non exposé dans la strate, h_c = 0
#   exact, ou part arrondie à 0 ; a_c = 0 : par arrondi seulement depuis
#   #335 ; une part arrondie à 0 rend la branche precision_insuffisante, #333) ;
#   limites exactes par les mêmes formules (1 en +infini, pi_sc / a_c en
#   -infini) ;
#   L_s = M diag(d) M' par élimination sans soustraction (type GTH), dans
#   l'ordre croissant des indices de C(s) \ {s}, sur w_jk = somme_c D_.c pi_jc
#   pi_kc et r_j = w_js : pivot d_i = somme_{k > i} w_ik + r_i, L[k, i] = w_ki
#   / d_i, w_kl += L[k, i] w_il, r_k += L[k, i] r_i ; évaluation : b_k +=
#   L[k, i] b_i, lambda_s = somme b_i^2 / d_i ; seulement +, x et / sur des
#   positifs ; factorisation une fois par segment, par
#   eliminer_sans_soustraction() sur sc$W (celle de la statistique du test,
#   F334, #334).
# Chaque branche (theta > 1, theta < 1) est résolue par
# resoudre_branche_ecart_minimal(), avec la fonction lambda_s du segment et
# le même indicateur des pivots pour les deux branches ; les voies vers
# precision_insuffisante (motif : racine non calculable par cette méthode en
# double précision à cette tolérance, #340) sont celles de cette fonction,
# énumérées au commentaire de ETATS_ECART_MINIMAL_HOMOGENEITE. Rend
# list(superieur, etat_superieur, inferieur, etat_inferieur, lambda_80),
# vecteurs de longueur S (lambda_80 : NA si le test global n'est pas
# produit).
ecart_minimal_homogeneite <- function(sc, etat_test, etats_segments, S) {
  sup <- rep(NA_real_, S); inf <- rep(NA_real_, S)
  e_sup <- rep(etat_test, S); e_inf <- rep(etat_test, S)
  if (!identical(etat_test, "produite"))
    return(list(superieur = sup, etat_superieur = e_sup, inferieur = inf, etat_inferieur = e_inf,
                lambda_80 = NA_real_))
  e_sup <- etats_segments; e_inf <- etats_segments
  lam80 <- non_centralite_ecart_minimal(sc$ddl)
  # non_atteint quand la limite reste au plus lambda_80 (1 +
  # TOLERANCE_ECART_MINIMAL) : seuil inclusif, à la tolérance relative de la
  # résolution (règle d'actuary, reprise de l'audit, M1).
  seuil <- lam80 * (1 + TOLERANCE_ECART_MINIMAL)
  ru <- sc$strate_tirage; gu <- sc$groupe_utilise
  n <- length(sc$effectifs)
  Ec <- somme_par(sc$poids, ru, n)
  # P[c, j] = pi_jc (strates informatives x groupes), cumulé par (strate,
  # segment) (somme des parts, sans soustraction ; constat C-R1 de l'audit,
  # décision du mainteneur du 20/11/2026, (a)) ; cumul gardé, sans objet
  # depuis #335 (une ligne par (strate, segment), précondition de
  # score_homogeneite()). W[j, k] = w_jk : matrice sc$W du test, formée une
  # fois par score_homogeneite() (même V que le test ; F334, #334).
  P <- matrix(somme_par(sc$poids / Ec[ru], ru + n * (gu - 1L), n * S), n, S)
  for (s in which(etats_segments == "produite")) {
    dans_s <- gu == s
    pis <- somme_par(sc$poids[dans_s], ru[dans_s], n) / Ec
    autres <- somme_par(sc$poids[!dans_s], ru[!dans_s], n) / Ec
    k_s <- pis > 0 & autres > 0
    # M[c, j] |h_c| (M = Pg, pi_jc des segments éliminés), |h_c| =
    # num_c / den_c, sans soustraction. |h_c| <= 1 en u >= 0 ; en u < 0, il
    # atteint pi_sc / a_c en -infini, environ 1e308 pour a_c voisin de
    # 1e-308, et déborde pour a_c dénormalisé plus petit. Le produit par D_c
    # vient en dernier (crossprod) : l'ancienne forme D_c |h_c| débordait dès
    # que ce produit dépassait le plus grand double, alors que M[c, j] |h_c|
    # <= pi_sc <= 1 puisque pi_jc <= a_c. Sur les lignes où |h_c| n'est pas
    # représentable, M / den est formé d'abord (<= 1, pi_jc <= a_c <= den_c),
    # puis multiplié par num_c <= pi_sc ; ailleurs M * |h_c| (C1 d'actuary,
    # décision du mainteneur du 20/11/2026, (b)).
    h_pond <- function(u, M) {
      num <- numeric(n); den <- rep(1, n)
      if (u >= 0) {
        num[k_s] <- -pis[k_s] * expm1(-u); den[k_s] <- autres[k_s] * exp(-u) + pis[k_s]
      } else {
        num[k_s] <- -pis[k_s] * expm1(u); den[k_s] <- autres[k_s] + pis[k_s] * exp(u)
      }
      h <- num / den
      Q <- M * h
      hors <- !is.finite(h)
      if (any(hors)) Q[hors, ] <- M[hors, , drop = FALSE] / den[hors] * num[hors]
      Q
    }
    # Élimination sur C(s) \ {s}, ordre croissant des indices, référence s
    # (eliminer_sans_soustraction(), partagée avec la statistique du test).
    garde <- setdiff(sc$presents[sc$composante[sc$presents] == sc$composante[s]], s)
    el <- eliminer_sans_soustraction(sc$W[garde, garde, drop = FALSE], sc$W[garde, s])
    Pg <- P[, garde, drop = FALSE]
    lambda <- function(u) el$evaluer(crossprod(h_pond(u, Pg), sc$effectifs))
    pivots <- el$pivots
    # Part arrondie à 0 (#333 ; spécification d'actuary-approfondi, Q4, § 3) :
    # dans une strate informative où s et un autre segment ont une ligne
    # utilisée (E > 0), une part calculée nulle perd le terme de la strate
    # dans la limite lambda_s(+-infini), qui n'est donc pas déterminée par le
    # calcul : part de s nulle, branche + precision_insuffisante ; part des
    # autres nulle, branche -. Sans signal (M551 (3)) ; aucun état nouveau.
    deux <- tabulate(ru[dans_s], n) > 0 & tabulate(ru[!dans_s], n) > 0
    nul <- list(theta = NA_real_, etat = "precision_insuffisante")
    b_sup <- if (any(deux & pis == 0)) nul else resoudre_branche_ecart_minimal(lambda, 1, lam80, seuil, pivots)
    sup[s] <- b_sup$theta; e_sup[s] <- b_sup$etat
    b_inf <- if (any(deux & autres == 0)) nul else resoudre_branche_ecart_minimal(lambda, -1, lam80, seuil, pivots)
    inf[s] <- b_inf$theta; e_inf[s] <- b_inf$etat
  }
  list(superieur = sup, etat_superieur = e_sup, inferieur = inf, etat_inferieur = e_inf, lambda_80 = lam80)
}

# Étape `homogeneite` du plan (#168).
#   exposition    : table de l'étape `exposition`
#                   (etapes$exposition$resultat$exposition) ;
#   segmentation  : clés de segmentation (champ du plan, non vide : contrôlé
#                   par valider_plan()) ;
#   par_annee, convention : de l'étape `exposition` (toutes conventions
#                   admises : comparaison interne, aucune table appariée) ;
#   plage_ages, tranches_age, replications : paramètres de l'étape ;
#   graine        : graine du plan (étape aléatoire ; F11 : chaque jeu de
#                   réplications sous sous_graine(graine), flux propre).
#   etat_de       : obligatoire, sans défaut, contrôlé à l'entrée : porteur de l'état de départ de
#                   la transition (p$transition$etat_de, passé par
#                   construire_table() ; #403, F403 (d)), qui choisit les
#                   statuts et l'hypothèse nulle (selon_etat_de(), R/brut.R).
# Segments : combinaisons des clés présentes dans la table d'exposition, dans
# son ordre ; cellules : (âge[, année]) de la plage présentes dans la table,
# par âge puis année. Tests (une ligne chacun, resultat$tests) : global ;
# chaque tranche d'âge ; somme des tranches (T = somme des T de tranche, ddl
# = somme des ddl) ; si la segmentation a deux variables, chaque variable
# conditionnellement à l'autre. Un jeu de réplications pour global, tranches
# et somme ; un par test par variable ; aucun tirage sans test produit.
# Écart minimal détectable par segment du test global (#218) : table
# ecart_minimal, une ligne par segment, et signal ecart_minimal_detectable.
# Aucun contrôle (#82) : valider_plan() a contrôlé les paramètres. Rend
# list(parametres, resultat (tests, segments, ecart_minimal, monte_carlo),
# diagnostics, avertissements).
calculer_homogeneite <- function(exposition, segmentation, par_annee, convention, plage_ages, tranches_age,
                                 replications, graine, etat_de) {
  if (missing(etat_de))
    stop("calculer_homogeneite() : etat_de absent (erreur de programmation).", call. = FALSE)
  if (!etat_de_mention_admis(etat_de))
    stop(paste("calculer_homogeneite() : etat_de hors de la forme admise (character de longueur 1 sans attribut,",
               "valeur de ETATS_DE_MENTION) (erreur de programmation)."), call. = FALSE)
  manquantes <- setdiff(c(segmentation, "age", if (isTRUE(par_annee)) "annee", "evenements", "exposition_centrale"),
                        names(exposition))
  if (length(manquantes))
    stop(sprintf("calculer_homogeneite() : colonne(s) %s absente(s) de la table d'exposition (erreur de programmation).",
                 paste(manquantes, collapse = ", ")), call. = FALSE)
  if (!length(segmentation))
    stop("calculer_homogeneite() : segmentation requise (erreur de programmation).", call. = FALSE)
  # Segments, dans l'ordre de la table d'exposition.
  cles_seg <- do.call(paste, c(unname(as.list(exposition[segmentation])), list(sep = "\r")))
  premiers <- !duplicated(cles_seg)
  segments <- exposition[premiers, segmentation, drop = FALSE]
  rownames(segments) <- NULL
  S <- nrow(segments)
  dans <- exposition$age >= plage_ages[1L] & exposition$age <= plage_ages[2L]
  ex <- exposition[dans, , drop = FALSE]
  sg <- match(cles_seg[dans], cles_seg[premiers])
  D <- as.numeric(ex$evenements)
  E <- ex$exposition_centrale
  # Cellules de la plage, par âge puis année.
  cle_cel <- if (isTRUE(par_annee)) paste(ex$age, ex$annee, sep = "\r") else as.character(ex$age)
  o <- if (isTRUE(par_annee)) order(ex$age, ex$annee, method = "radix") else order(ex$age, method = "radix")
  ucel <- unique(cle_cel[o])
  cel <- match(cle_cel, ucel)
  K <- length(ucel)
  nb <- length(tranches_age)
  fin_tranche <- as.integer(c(tranches_age[-1L] - 1, plage_ages[2L]))
  tranche <- findInterval(ex$age, tranches_age)
  tranche_cel <- tranche[match(seq_len(K), cel)]
  # Cellules qui portent un événement sans exposition (E_sc = 0, D_sc > 0) :
  # écartées des sommes, tests qui les contiennent non produits (Q4).
  fautive <- tabulate(cel[E == 0 & D > 0], K) > 0
  saine <- !fautive[cel]
  tranche_fautive <- tabulate(tranche_cel[fautive], nb) > 0
  toute_faute <- any(fautive)
  # Agrégation unique des lignes saines par (segment, cellule) (#335 ; forme
  # F335 ; spécification d'actuary-approfondi, Q1) : après l'écart des
  # cellules fautives, jugées ligne par ligne ci-dessus ; E = somme des E et
  # D = somme des D (en double), à la première occurrence du couple dans
  # l'ordre des lignes de la plage. Sous H0, la somme de Poisson de même force
  # est Poisson de l'exposition sommée (résultat exact) : le test compare des
  # segments, pas des lignes. Ce vecteur alimente tout l'aval (scores global,
  # par tranche et par variable, valeurs observées, diagnostics, exposition
  # des segments). Sans couple répété, il est identique, valeur et ordre, aux
  # lignes saines (flux des réplications inchangé, R11).
  i_s <- which(saine)
  couple <- (cel[i_s] - 1) * as.numeric(S) + sg[i_s]
  a <- match(couple, unique(couple))
  prem <- i_s[!duplicated(a)]
  n_a <- length(prem)
  D_a <- somme_par(D[i_s], a, n_a)
  E_a <- somme_par(E[i_s], a, n_a)
  # Garde défensive (#353 ; spécification d'actuary-approfondi, § 5.1) :
  # sous construire_table(), le total des expositions est gardé à l'étape
  # exposition (refus exposition_hors_plage, M579). En appel direct, elle
  # porte sur E_a, formée des seules cellules saines : une exposition non
  # finie d'une cellule saine, ou une somme de E_a au-delà de
  # LIMITE_SOMMES_DOUBLE (strate, segment ou groupe de tirage infini),
  # s'arrête ici, avant tout score. Une exposition Inf d'une cellule fautive
  # n'entre pas dans E_a et passe : elle donne des états
  # evenement_sans_exposition, sans aucune valeur non finie produite.
  if (!all(is.finite(E_a)) || !(sum(E_a) <= LIMITE_SOMMES_DOUBLE))
    stop(paste("calculer_homogeneite() : exposition agrégée non finie ou hors de la plage de calcul",
               "(erreur de programmation)."), call. = FALSE)
  cel_a <- cel[prem]
  sg_a <- sg[prem]
  tranche_a <- tranche[prem]

  # Décomptes d'événements en double, puis rangement en integer (#199 ; ADR
  # 0009, point 9.6, (iii)) avant tout score et tout tirage (#348 ; forme
  # F348 ; spécification d'actuary-approfondi, Q5) : l'effectif de toute
  # strate tirée par rmultinom() est une somme partielle d'événements
  # positifs, au plus le total ; total au plus .Machine$integer.max, donc
  # size valide ; sinon refus denombrement_hors_plage, gardes dans leur
  # ordre : pour toute entrée qui atteint aujourd'hui les gardes, le refus et
  # sa grandeur citée restent identiques ; une entrée refusée plus loin sur
  # segments/observes (portee()) cite désormais la garde avancée, au même
  # motif. Garde défensive : le total de l'étape exposition est gardé (M397).
  ev_fautives_d <- sum(D[!saine])
  total_d <- sum(as.numeric(exposition$evenements))
  ev_hors_d <- sum(as.numeric(exposition$evenements[!dans]))
  ev_fautives <- denombrement_entier(ev_fautives_d, "homogeneite", "evenements_cellules_evenement_sans_exposition")
  ev_hors <- denombrement_entier(ev_hors_d, "homogeneite", "evenements_hors_plage")
  total <- denombrement_entier(total_d, "homogeneite", "evenements_total")

  sc_g <- score_homogeneite(D_a, E_a, cel_a, sg_a, K, S)
  lignes_g <- which(sc_g$utilisee)
  sc_b <- lapply(seq_len(nb), function(b) {
    l <- tranche_a == b
    s <- score_homogeneite(D_a[l], E_a[l], cel_a[l], sg_a[l], K, S)
    s$position <- match(which(l)[s$utilisee], lignes_g)
    s
  })
  # Test produit : sans cellule fautive, ddl > 0 et pivots de l'élimination
  # finis et > 0 (sinon precision_insuffisante, décidé avant tout tirage :
  # aucun tirage pour ce test ; M570, P1 (a)). Somme des tranches :
  # precision_insuffisante si une tranche de ddl > 0 l'est.
  prod_g <- !toute_faute && sc_g$ddl > 0 && sc_g$pivots
  prod_b <- vapply(seq_len(nb), function(b) !tranche_fautive[b] && sc_b[[b]]$ddl > 0 && sc_b[[b]]$pivots, NA)
  ddl_b <- vapply(sc_b, function(s) s$ddl, 0L)
  pivots_b <- vapply(sc_b, function(s) s$pivots, NA)
  pivots_somme <- all(pivots_b[ddl_b > 0])
  prod_somme <- !toute_faute && sum(ddl_b) > 0 && pivots_somme

  # Réplications du jeu « cellules » : global, tranches, somme.
  jeux <- list()
  t_rep <- NULL
  t_obs <- NULL
  if (prod_g || any(prod_b)) {
    f_stat <- function(Dm) {
      r <- list(global = if (prod_g) sc_g$statistique(Dm) else rep(NA_real_, ncol(Dm)))
      somme <- numeric(ncol(Dm))
      for (b in which(prod_b)) {
        r[[paste0("tranche_", b)]] <- sc_b[[b]]$statistique(Dm[sc_b[[b]]$position, , drop = FALSE])
        somme <- somme + r[[paste0("tranche_", b)]]
      }
      r$somme_tranches <- somme
      r
    }
    t_rep <- replications_multinomiales(sc_g$poids, sc_g$strate_tirage, sc_g$effectifs, replications, graine, f_stat)
    # Valeurs observées du jeu par la même fonction que les répliques (global,
    # tranches, somme accumulée de la même façon ; reprise de l'audit, C2).
    t_obs <- f_stat(matrix(D_a[lignes_g], ncol = 1L))
    jeux$cellules <- replications
  } else jeux$cellules <- 0

  na_i <- NA_integer_
  ligne <- function(test, variable, conditionnellement_a, debut, fin, sc, t, ddl, etat, pe, mc) {
    data.frame(test = test, variable = variable, conditionnellement_a = conditionnellement_a,
               tranche_debut = as.integer(debut), tranche_fin = as.integer(fin),
               strates_informatives = if (is.null(sc)) na_i else as.integer(sc$strates_informatives),
               groupes = if (is.null(sc$presents)) na_i else length(sc$presents), statistique = t,
               ddl = as.integer(ddl),
               p_asymptotique = if (identical(etat, "produite")) stats::pchisq(t, ddl, lower.tail = FALSE)
                                else NA_real_,
               p_exacte = pe$p, etat_p_exacte = pe$etat, p_monte_carlo = mc[["p"]], erreur_monte_carlo = mc[["e"]],
               etat = etat, stringsAsFactors = FALSE)
  }
  non_produit <- function(etat) list(p = NA_real_, etat = etat)
  mc_na <- c(p = NA_real_, e = NA_real_)
  etat_test <- function(faute, ddl, pivots) if (faute) "evenement_sans_exposition"
                                           else if (ddl == 0L) "moins_de_deux_segments_informatifs"
                                           else if (!pivots) "precision_insuffisante" else "produite"
  tests <- list()
  e_g <- etat_test(toute_faute, sc_g$ddl, sc_g$pivots)
  tests[[1L]] <- ligne("global", NA_character_, NA_character_, na_i, na_i, sc_g,
                       if (prod_g) t_obs$global else NA_real_, if (toute_faute) na_i else sc_g$ddl, e_g,
                       if (prod_g) p_exacte_homogeneite(sc_g) else non_produit(e_g),
                       if (prod_g) pvaleur_monte_carlo(t_obs$global, t_rep$global, "superieure") else mc_na)
  for (b in seq_len(nb)) {
    e_b <- etat_test(tranche_fautive[b], ddl_b[b], pivots_b[b])
    tests[[length(tests) + 1L]] <-
      ligne("tranche", NA_character_, NA_character_, tranches_age[b], fin_tranche[b], sc_b[[b]],
            if (prod_b[b]) t_obs[[paste0("tranche_", b)]] else NA_real_, if (tranche_fautive[b]) na_i else ddl_b[b],
            e_b, if (prod_b[b]) p_exacte_homogeneite(sc_b[[b]]) else non_produit(e_b),
            if (prod_b[b]) pvaleur_monte_carlo(t_obs[[paste0("tranche_", b)]], t_rep[[paste0("tranche_", b)]],
                                               "superieure") else mc_na)
  }
  e_s <- etat_test(toute_faute, sum(ddl_b), pivots_somme)
  t_somme <- if (prod_somme) t_obs$somme_tranches else NA_real_
  # Somme des tranches : strates informatives des tranches à ddl > 0 ; groupes
  # NA (un décompte par tranche, non sommable ; reprise de l'audit, m2).
  sc_somme <- list(strates_informatives = sum(vapply(sc_b[ddl_b > 0], function(s) s$strates_informatives, 0L)))
  tests[[length(tests) + 1L]] <-
    ligne("somme_tranches", NA_character_, NA_character_, na_i, na_i, sc_somme, t_somme,
          if (toute_faute) na_i else sum(ddl_b), e_s,
          if (prod_somme) non_produit("non_produite_par_cette_version") else non_produit(e_s),
          if (prod_somme) pvaleur_monte_carlo(t_somme, t_rep$somme_tranches, "superieure") else mc_na)
  # Tests par variable, conditionnellement à l'autre (segmentation à deux
  # variables ; décision 6 de #124) : strates cellule x modalité de l'autre
  # variable, groupes modalités de la variable testée ; un jeu de
  # réplications par test.
  if (length(segmentation) == 2L) for (k in 1:2) {
    v <- segmentation[k]; w <- segmentation[3L - k]
    mv <- unique(segments[[v]]); mw <- unique(segments[[w]])
    # Lignes agrégées : (segment, cellule) unique, donc (strate, groupe) aussi.
    gv <- match(ex[[v]][prem], mv); gw <- match(ex[[w]][prem], mw)
    st <- (cel_a - 1L) * length(mw) + gw
    sc_v <- score_homogeneite(D_a, E_a, st, gv, K * length(mw), length(mv))
    prod_v <- !toute_faute && sc_v$ddl > 0 && sc_v$pivots
    nom_jeu <- paste0("variable_", v)
    mc <- mc_na
    if (prod_v) {
      r <- replications_multinomiales(sc_v$poids, sc_v$strate_tirage, sc_v$effectifs, replications, graine,
                                      function(Dm) list(t = sc_v$statistique(Dm)))
      mc <- pvaleur_monte_carlo(sc_v$t, r$t, "superieure")
      jeux[[nom_jeu]] <- replications
    } else jeux[[nom_jeu]] <- 0
    e_v <- etat_test(toute_faute, sc_v$ddl, sc_v$pivots)
    tests[[length(tests) + 1L]] <-
      ligne("variable", v, w, na_i, na_i, sc_v, if (prod_v) sc_v$t else NA_real_,
            if (toute_faute) na_i else sc_v$ddl, e_v,
            if (prod_v) p_exacte_homogeneite(sc_v) else non_produit(e_v), mc)
  }
  tests <- do.call(rbind, tests)
  rownames(tests) <- NULL

  # Observés et attendus par segment (portée globale, puis par tranche) ;
  # l_toutes : lignes de la plage de la portée (cellules fautives comprises) ;
  # l_a : lignes agrégées de la portée.
  portee <- function(nom, debut, fin, sc, l_toutes, l_a, faute) {
    # Variance non définie : inatteignable après la garde de E_a (#353) ;
    # sinon un indice NA écarterait l'état variance_nulle sans le dire.
    if (anyNA(sc$v))
      stop("calculer_homogeneite() : variance du score non définie (erreur de programmation).", call. = FALSE)
    e_tout <- somme_par(E[l_toutes], sg[l_toutes], S)
    d_tout <- somme_par(D[l_toutes], sg[l_toutes], S)
    d <- data.frame(portee = rep(nom, S), stringsAsFactors = FALSE)
    for (k in segmentation) d[[k]] <- segments[[k]]
    d$tranche_debut <- rep(as.integer(debut), S)
    d$tranche_fin <- rep(as.integer(fin), S)
    d$exposition_centrale <- somme_par(E_a[l_a], sg_a[l_a], S)
    d$observes <- denombrement_entier(sc$O, "homogeneite", "segments/observes")  # integer (#199)
    d$attendus <- sc$A
    # double et character même sans segment (#201) : ifelse() rend logical(0) sur S = 0.
    rap <- rep(NA_real_, S); pos <- which(sc$A > 0)
    rap[pos] <- sc$O[pos] / sc$A[pos]
    d$rapport_observes_attendus <- rap
    etat <- rep(if (faute) "evenement_sans_exposition" else "produite", S)
    if (!faute) etat[!(sc$v > 0)] <- "variance_nulle"
    etat[e_tout == 0] <- "segment_sans_exposition"
    etat[e_tout == 0 & d_tout > 0] <- "evenement_sans_exposition"
    z <- rep(NA_real_, S)
    ok <- etat == "produite"
    z[ok] <- sc$U[ok] / sqrt(sc$v[ok])
    d$z <- z
    d$etat <- etat
    d
  }
  seg <- c(list(portee("global", na_i, na_i, sc_g, rep(TRUE, nrow(ex)), rep(TRUE, n_a), toute_faute)),
           lapply(seq_len(nb), function(b) portee("tranche", tranches_age[b], fin_tranche[b], sc_b[[b]], tranche == b,
                                                  tranche_a == b, tranche_fautive[b])))
  # Écart minimal détectable (#218 ; F218) : une ligne par segment du test
  # global, dans l'ordre des lignes globales de seg ; V du test global (sc_g),
  # chaque segment pris pour référence dans sa composante (décision du
  # mainteneur du 19/11/2026, (a)).
  em_calc <- ecart_minimal_homogeneite(sc_g, e_g, seg[[1L]]$etat, S)
  em <- segments
  em$theta_80_superieur <- em_calc$superieur
  em$etat_superieur <- em_calc$etat_superieur
  em$theta_80_inferieur <- em_calc$inferieur
  em$etat_inferieur <- em_calc$etat_inferieur
  seg <- do.call(rbind, seg)
  rownames(seg) <- NULL

  # Décomptes et identité des événements ; Dc et nexp sur les lignes agrégées
  # (nexp : segments exposés de la cellule ; cellules fautives exclues des
  # diagnostics qui les emploient).
  Dc <- somme_par(D_a, cel_a, K)
  nexp <- somme_par(E_a > 0, cel_a, K)
  O <- sum(sc_g$O)
  # Identité vérifiée en double (décomptes rangés en integer avant les scores,
  # #348) ; l'avertissement qui suit cite la valeur rangée.
  if (!identical(O + ev_fautives_d + ev_hors_d, total_d))
    stop("calculer_homogeneite() : décomptes d'événements incohérents (erreur de programmation).", call. = FALSE)
  avert <- avertissements_vides()
  if (toute_faute)
    avert <- avertir(avert, "homogeneite", "evenements_sans_exposition",
                     sprintf(paste("Homogénéité : %d cellule(s) de la plage où un segment compte des événements sans",
                                   "exposition (%d événement(s) dans ces cellules) : cellules écartées des sommes, tests",
                                   "qui les contiennent non produits (état evenement_sans_exposition)."),
                             sum(fautive), ev_fautives),
                     sum(fautive))
  # Signal (#218, spécification, § 6) : segments dont une branche produite
  # dépasse le seuil (theta_80_superieur > seuil, theta_80_inferieur <
  # 1/seuil) ou dont une branche est non_atteint ; aucun signal hors des
  # états produite et non_atteint (precision_insuffisante compris :
  # décision du mainteneur du 19/11/2026, (b)). Avertissement, jamais un
  # refus.
  signale <- (em$etat_superieur == "produite" & em$theta_80_superieur > SEUIL_ECART_MINIMAL) |
    (em$etat_inferieur == "produite" & em$theta_80_inferieur < 1 / SEUIL_ECART_MINIMAL) |
    em$etat_superieur == "non_atteint" | em$etat_inferieur == "non_atteint"
  if (any(signale)) {
    virgule <- function(x) formatC(x, format = "f", digits = 2, decimal.mark = ",")
    avert <- avertir(avert, "homogeneite", "ecart_minimal_detectable",
                     sprintf(paste("Homogénéité : %d segment(s) pour lesquels le test global n'atteint pas la puissance %s",
                                   "au niveau %s face à un écart de force d'un facteur %s ou 1/%s (theta_80_superieur >",
                                   "%s, theta_80_inferieur < 1/%s ou branche non_atteint ;",
                                   "etapes/homogeneite/resultat/ecart_minimal) : approximation asymptotique, seuil",
                                   "conventionnel ; avertissement, ni refus ni verdict."),
                             sum(signale), virgule(PUISSANCE_ECART_MINIMAL), virgule(NIVEAU_ECART_MINIMAL),
                             virgule(SEUIL_ECART_MINIMAL), virgule(SEUIL_ECART_MINIMAL), virgule(SEUIL_ECART_MINIMAL),
                             virgule(SEUIL_ECART_MINIMAL)),
                     sum(signale))
  }
  list(parametres = list(plage_ages = plage_ages, tranches_age = tranches_age, replications = replications,
                         convention = convention, niveau_ecart_minimal = NIVEAU_ECART_MINIMAL,
                         puissance_ecart_minimal = PUISSANCE_ECART_MINIMAL,
                         seuil_ecart_minimal = SEUIL_ECART_MINIMAL,
                         hypothese_nulle = selon_etat_de(HYPOTHESE_HOMOGENEITE_PAR_ETAT_DE, etat_de),
                         statuts = selon_etat_de(STATUTS_HOMOGENEITE_PAR_ETAT_DE, etat_de),
                         reference_methode = REFERENCE_METHODE_HOMOGENEITE),
       # Tirages effectués par jeu en integer (#199), bornés par replications
       # (au plus .Machine$integer.max, contrôlé par controler_replications()).
       resultat = list(tests = tests, segments = seg, ecart_minimal = em,
                       monte_carlo = list(replications = replications, graine = graine,
                                          jeux = data.frame(jeu = names(jeux),
                                                            tirages_effectues = as.integer(unlist(jeux,
                                                                                                  use.names = FALSE)),
                                                            stringsAsFactors = FALSE))),
       diagnostics = list(cellules = K, cellules_informatives = sc_g$strates_informatives,
                          cellules_sans_deces = sum(!fautive & Dc == 0),
                          cellules_non_informatives = sum(!fautive & Dc > 0 & nexp < 2),
                          cellules_evenement_sans_exposition = sum(fautive),
                          evenements_cellules_evenement_sans_exposition = ev_fautives,
                          lignes_exposition_hors_plage = sum(!dans), evenements_hors_plage = ev_hors,
                          exposition_hors_plage = sum(exposition$exposition_centrale[!dans]),
                          evenements_total = total),
       avertissements = avert)
}

# --- étape `coherence_regularite` (#144) ----------------------------------------
#
# Cohérence des taux (Lignes directrices mortalité, chap. 4, II.1 et II.3) et
# régularité (chap. 4, III.1) de la table construite et des tables de
# référence désignées en comparaison (spécification de #144, critères C1 à
# C5, commentaire 6795722466 ; décisions D1 à D8 du mainteneur du 11/11/2026 ;
# spécification de forme, commentaire 6799631402 ; ADR 0017, point 13 ;
# M415). Notations : g_x = qx de la table évaluée, par segment, sur la plage
# [x_inf, x_sup] ; Delta^z par base::diff(, differences = z) (ADR 0017,
# point 10.3, aucune enveloppe) ; S_z par somme_differences_carrees() (module
# lissage), toujours sur qx (ADR 0017, point 13.5). Propriétés déterministes
# des tables : ni observation, ni hypothèse nulle, ni tirage, ni verdict, ni
# seuil, ni avertissement quand une inégalité n'est pas vérifiée (D4).
# Formules sans attribution d'auteur (M200). II.2 (table
# sélectionnée-finale) est hors de cette version (D7).

# Référence de méthode (texte de la spécification, § 3 ; source lue sur le
# rendu des pages par regulatory-approfondi, SHA-256 consigné, § 0).
REFERENCE_METHODE_COHERENCE_REGULARITE <- texte_moteur(paste(
  "Lignes directrices mortalité de la Commission d'agrément, version approuvée, insérée en tant que recommandation",
  "dans les règles professionnelles de l'Institut des actuaires par le Conseil d'administration du 20 juin 2006,",
  "chap. 4, II (p. 36-38) et III.1 (p. 38), SHA-256 70ba7463b840bb4fd378dd05c7dad66213239d0bb033ea126b7b0b4669d26835 ;",
  "propriétés déterministes de la table, sans seuil ni verdict"))

# Convention d'âge restituée pour une table de référence évaluée
# (spécification de forme, § 3 ; ADR 0017, point 13.4 : option « non portée
# par la table ») ; la table construite porte la convention retenue de
# l'étape exposition.
MENTION_CONVENTION_TABLE_REFERENCE <- texte_moteur(paste(
  "non portée par la table de référence : l'objet table_reference n'a pas de champ de convention d'âge ; voir sa",
  "source (colonne source)"))

# Nom restitué de la table construite (parametres$tables, colonne nom) : la
# table de l'étape productrice du plan, reçue en valeur (ADR 0017, point 1.5 :
# aucun nom d'étape productrice connu du lecteur).
NOM_TABLE_CONSTRUITE <- texte_moteur("table construite (table de l'étape productrice du plan)")

# Nom restitué de la table de nature finale (#430 ; ADR 0020, point 9.2) :
# la table finale x$table, reçue en valeur, évaluée seulement si l'étape
# fermeture est au plan.
NOM_TABLE_FINALE <- texte_moteur("table finale (x$table), zone ferm\u00e9e comprise")

# Sous une table unique par combinaison (#492 ; ADR 0022, points 7.2 et 7.4,
# textes (h1) et (h2) du point 15.3) : la nature finale lit les tables finales
# par sexe, x$table étant la table unique ; nom et statut de la colonne etat
# de la nature finale choisis par la présence de l'argument `unique`.
NOM_TABLE_FINALE_PAR_SEXE <- texte_moteur(paste(
  "tables finales par sexe (recalcul\u00e9es depuis les \u00e9tapes ; x$table est la table unique construite par",
  "l'outil), zone ferm\u00e9e comprise"))
STATUT_ETAT_FINALE_PAR_SEXE <- texte_moteur(paste(
  "\u00e9tat de l'\u00e2ge dans la table finale du sexe (estimee, remplacee, extrapolee, fin_de_table), recopi\u00e9 des",
  "tables finales par sexe ; NA sur les lignes des natures construite et reference ; sur les lignes de nature unique,",
  "\u00e9tat de la table unique construite par l'outil (statut de nature unique)"))

# Nom restitué de la table de nature unique (#492 ; ADR 0022, points 7.1 et
# 15.3, (h1)) : la table unique par combinaison, x$table, reçue en valeur.
NOM_TABLE_UNIQUE <- texte_moteur("table unique construite par l'outil (x$table), combinaison des tables finales par sexe")

# Statuts des colonnes etat_superieure et etat_inferieure de ordre_segments
# des natures finale et unique (#557 ; textes F0, F2 et U0 de la
# spécification d'actuary-approfondi, étape (0′) de B62) : vecteurs de
# longueur 2 (etat_superieure, etat_inferieure), lus dans
# STATUTS_FINALE_COHERENCE et STATUTS_UNIQUE_COHERENCE (F0, U0) ; F2
# remplace F0 sous une table unique (tables finales par sexe, que la marge
# ne touche pas). Variantes sous la marge : STATUT_ORDRE_FINALE_AVANT_MARGE
# et STATUT_ORDRE_UNIQUE_AVANT_MARGE.
STATUT_ORDRE_FINALE <- texte_moteur(sprintf(paste(
  "\u00e9tat de l'\u00e2ge (estimee, remplacee, extrapolee, fin_de_table) dans la table finale (x$table), pour le",
  "segment de la modalit\u00e9 de la colonne %s, lu \u00e2ge par \u00e2ge dans sa colonne etat ; NA sur les lignes des",
  "natures construite et reference"), c("superieure", "inferieure")))
STATUT_ORDRE_FINALE_PAR_SEXE <- texte_moteur(sprintf(paste(
  "\u00e9tat de l'\u00e2ge (estimee, remplacee, extrapolee, fin_de_table) dans la table finale du sexe, pour le",
  "segment de la modalit\u00e9 de la colonne %s, lu \u00e2ge par \u00e2ge dans la colonne etat des tables finales par",
  "sexe (recalcul\u00e9es depuis les \u00e9tapes) ; NA sur les lignes des natures construite et reference"),
  c("superieure", "inferieure")))
STATUT_ORDRE_UNIQUE <- texte_moteur(sprintf(paste(
  "\u00e9tat de l'\u00e2ge (estimee, remplacee, extrapolee, fin_de_table) dans la table unique construite par l'outil",
  "(x$table), pour le segment de la modalit\u00e9 de la colonne %s, lu \u00e2ge par \u00e2ge dans sa colonne etat",
  "(r\u00e8gle de l'\u00e9tat : statut de la colonne etat de nature unique, table ages) ; lignes pr\u00e9sentes",
  "seulement pour un ordre d\u00e9clar\u00e9 sur la variable segment (ordre d\u00e9clar\u00e9 sur sexe : ligne de",
  "synth\u00e8se sans_objet, aucune ligne) ; NA sur les lignes des natures construite et reference"),
  c("superieure", "inferieure")))

# Statuts (E2.20) propres à la nature unique (#492 ; ADR 0022, points 7.3 et
# 15.3, (h2) et (h3) ; #557 : etat_superieure et etat_inferieure de
# ordre_segments, STATUT_ORDRE_UNIQUE, après inegalite_verifiee), ajoutés
# après ceux de la nature finale quand la nature unique est évaluée ; mêmes
# colonnes.
STATUTS_UNIQUE_COHERENCE <- local({
  l <- list(
    c("ages", "etat", "unique",
      paste("\u00e9tat de l'\u00e2ge dans la table unique construite par l'outil, recopi\u00e9 de x$table : fin_de_table au",
            "plus grand \u03c9 ; sinon l'\u00e9tat le plus \u00e9loign\u00e9 de l'observation parmi les sexes qui contribuent \u00e0",
            "l'\u00e2ge ; estimee : la valeur ne d\u00e9pend que de valeurs \u00e0 l'\u00e9tat estimee des tables finales par sexe ;",
            "NA sur les lignes des natures construite et reference")),
    c("ages", "croissance", "unique",
      paste("croissance de q^U non h\u00e9rit\u00e9e des tables finales par sexe sous une combinaison en l_x (la part",
            "implicite des hommes varie avec l'\u00e2ge) ; h\u00e9rit\u00e9e sous une combinaison en q_x aux \u00e2ges o\u00f9 les deux",
            "tables par sexe la pr\u00e9sentent, la r\u00e9ciproque \u00e9tant fausse ; aucun verdict")),
    c("ages", "differences_croissantes", "unique",
      paste("en zone ferm\u00e9e des tables finales par sexe, des diff\u00e9rences premi\u00e8res non croissantes sont attendues",
            "par la forme aux tr\u00e8s grands \u00e2ges (Lignes directrices, chap. 4, II.1, p. 37 : exception des \u00e2ges tr\u00e8s",
            "\u00e9lev\u00e9s) ; s'y ajoutent, aux \u00e2ges de raccordement des sexes, la rencontre d'une valeur estim\u00e9e et",
            "d'une valeur de la loi de fermeture, et, sous une combinaison en l_x, la variation de la part implicite des",
            "hommes et la fin de table du sexe dont \u03c9 est le plus petit ; aucun verdict")),
    c("ages", "qx", "unique",
      paste("\u03c9 distincts des tables finales par sexe (combinaison en l_x) : q^U au plus petit \u03c9 contient la part",
            "\u03c0 de la convention q_\u03c9 = 1 de ce sexe ; une d\u00e9croissance de q^U est possible \u00e0 l'\u00e2ge suivant ;",
            "aucun verdict n'en est tir\u00e9")),
    c("ordre_segments", "inegalite_verifiee", "unique",
      paste("ordre d\u00e9clar\u00e9 sur la variable segment \u00e9valu\u00e9 par choix de l'outil, aux \u00e2ges communs aux deux",
            "segments : l'ordre entre segments n'est pas h\u00e9rit\u00e9 des tables finales par sexe d\u00e8s que les poids",
            "d\u00e9clar\u00e9s ou les parts implicites des hommes diff\u00e8rent d'un segment \u00e0 l'autre ; ordre d\u00e9clar\u00e9 sur",
            "sexe sans objet sur cette nature (aucune colonne sexe : ligne de synth\u00e8se sans_objet) ; aucun verdict")),
    c("ordre_segments", "etat_superieure", "unique", STATUT_ORDRE_UNIQUE[1L]),
    c("ordre_segments", "etat_inferieure", "unique", STATUT_ORDRE_UNIQUE[2L]),
    c("regularite", "regularite", "unique",
      paste("S_z non \u00e9valu\u00e9 sur la table de nature unique : les sauts en \u03c9, et \u00e0 l'\u00e2ge de fin de table du",
            "sexe dont \u03c9 est le plus petit, y domineraient")))
  texte_moteur(data.frame(table = vapply(l, `[`, "", 1L), grandeur = vapply(l, `[`, "", 2L),
                          nature = vapply(l, `[`, "", 3L), statut = vapply(l, `[`, "", 4L),
                          stringsAsFactors = FALSE))
})

# Statuts (E2.20) propres à la nature finale (#430 ; ADR 0020, points 9.3 et
# 16.1 ; spécification d'actuary-approfondi, § 1.8 ; #557 : etat_superieure
# et etat_inferieure de ordre_segments, STATUT_ORDRE_FINALE, après
# inegalite_verifiee), ajoutés à
# STATUTS_COHERENCE_REGULARITE quand la nature finale est évaluée ; mêmes
# colonnes.
STATUTS_FINALE_COHERENCE <- local({
  l <- list(
    c("ages", "etat", "finale",
      paste("\u00e9tat de l'\u00e2ge dans la table finale (estimee, remplacee, extrapolee, fin_de_table), recopi\u00e9 de x$table ;",
            "NA sur les lignes des natures construite et reference")),
    c("ages", "differences_croissantes", "finale",
      paste("en zone ferm\u00e9e, des diff\u00e9rences premi\u00e8res non croissantes sont attendues par la forme aux tr\u00e8s grands",
            "\u00e2ges (Lignes directrices, chap. 4, II.1, p. 37 : exception des \u00e2ges tr\u00e8s \u00e9lev\u00e9s) ; aucun verdict")),
    c("ordre_segments", "inegalite_verifiee", "finale",
      paste("ordre d\u00e9clar\u00e9 aux \u00e2ges communs aux deux segments, du premier \u00e2ge au plus petit \u03c9 ; l'\u00e2ge \u03c9 d'un segment",
            "compar\u00e9 \u00e0 un \u00e2ge non final de l'autre figure avec ses deux \u00e9tats ; aucun verdict")),
    c("ordre_segments", "etat_superieure", "finale", STATUT_ORDRE_FINALE[1L]),
    c("ordre_segments", "etat_inferieure", "finale", STATUT_ORDRE_FINALE[2L]),
    c("regularite", "regularite", "finale",
      paste("S_z non \u00e9valu\u00e9 sur la table de nature finale : le saut en \u03c9 y dominerait ; la discontinuit\u00e9 au",
            "raccordement est restitu\u00e9e par l'\u00e9tape `fermeture`")))
  texte_moteur(data.frame(table = vapply(l, `[`, "", 1L), grandeur = vapply(l, `[`, "", 2L),
                          nature = vapply(l, `[`, "", 3L), statut = vapply(l, `[`, "", 4L),
                          stringsAsFactors = FALSE))
})

# Nature apres_marge (#540 ; ADR 0024, points 1.6 et 10.3, annotation du
# 13/12/2026 (cinquième), (b) ; spécification d'actuary-approfondi,
# commentaire 7677419103 de #540 ; B1, B2, M958, M959) : nom restitué de la
# table après marge (x$table), reçue en valeur avec la table avant marge.
NOM_TABLE_APRES_MARGE <- texte_moteur("table apr\u00e8s marge (x$table)")

# Noms des natures finale et unique sous la marge (#540 ; correction Q2
# d'actuary) : elles lisent la table avant marge, x$table étant la table
# après marge ; choisis à la même condition que la nature apres_marge
# (marge_tables non NULL), noms d'origine sans marge.
NOM_TABLE_FINALE_AVANT_MARGE <- texte_moteur(
  "table finale avant marge (x$table est la table apr\u00e8s marge), zone ferm\u00e9e comprise")
NOM_TABLE_FINALE_PAR_SEXE_AVANT_MARGE <- texte_moteur(paste(
  "tables finales par sexe (recalcul\u00e9es depuis les \u00e9tapes ; x$table est la table unique construite par l'outil",
  "apr\u00e8s marge), zone ferm\u00e9e comprise"))
NOM_TABLE_UNIQUE_AVANT_MARGE <- texte_moteur(paste(
  "table unique construite par l'outil avant marge (x$table est la table apr\u00e8s marge), combinaison des tables",
  "finales par sexe"))

# Statuts de la colonne etat des natures finale (sans table unique) et
# unique sous la marge (#550 ; textes T1 et T3 d'actuary-approfondi,
# commentaire 7705406959 de #550 ; M984) : elles lisent la table avant
# marge, x$table étant la table après marge ; choisis à la même condition
# que les noms « avant marge » (marge_tables non NULL), textes d'origine
# sans marge. Sous une table unique, la colonne etat de la nature finale
# garde STATUT_ETAT_FINALE_PAR_SEXE (tables finales par sexe, que la marge
# ne touche pas).
STATUT_ETAT_FINALE_AVANT_MARGE <- texte_moteur(paste(
  "\u00e9tat de l'\u00e2ge dans la table finale avant marge (estimee, remplacee, extrapolee, fin_de_table), recopi\u00e9",
  "de cette table (x$table est la table apr\u00e8s marge ; la marge ne change que qx et intensite, la colonne etat",
  "est identique dans les deux tables) ; NA sur les lignes des natures construite et reference"))
STATUT_ETAT_UNIQUE_AVANT_MARGE <- texte_moteur(paste(
  "\u00e9tat de l'\u00e2ge dans la table unique construite par l'outil avant marge, recopi\u00e9 de cette table",
  "(x$table est la table apr\u00e8s marge ; la marge ne change que qx et intensite, la colonne etat est identique",
  "dans les deux tables) : fin_de_table au plus grand \u03c9 ; sinon l'\u00e9tat le plus \u00e9loign\u00e9 de",
  "l'observation parmi les sexes qui contribuent \u00e0 l'\u00e2ge ; estimee : la valeur ne d\u00e9pend que de valeurs",
  "\u00e0 l'\u00e9tat estimee des tables finales par sexe ; NA sur les lignes des natures construite et reference"))

# Statuts des colonnes etat_superieure et etat_inferieure de ordre_segments
# des natures finale (sans table unique) et unique sous la marge (#557 ;
# textes F1 et U1 de la spécification d'actuary-approfondi, étape (0′) de
# B62) : variantes « avant marge » de STATUT_ORDRE_FINALE et
# STATUT_ORDRE_UNIQUE, choisies à la même condition que les statuts etat
# « avant marge » (#550) ; sous une table unique, la nature finale garde
# STATUT_ORDRE_FINALE_PAR_SEXE.
STATUT_ORDRE_FINALE_AVANT_MARGE <- texte_moteur(sprintf(paste(
  "\u00e9tat de l'\u00e2ge (estimee, remplacee, extrapolee, fin_de_table) dans la table finale avant marge, pour le",
  "segment de la modalit\u00e9 de la colonne %s, lu \u00e2ge par \u00e2ge dans sa colonne etat (x$table est la table",
  "apr\u00e8s marge ; la marge ne change que qx et intensite, la colonne etat est identique dans les deux tables) ;",
  "NA sur les lignes des natures construite et reference"), c("superieure", "inferieure")))
STATUT_ORDRE_UNIQUE_AVANT_MARGE <- texte_moteur(sprintf(paste(
  "\u00e9tat de l'\u00e2ge (estimee, remplacee, extrapolee, fin_de_table) dans la table unique construite par l'outil",
  "avant marge, pour le segment de la modalit\u00e9 de la colonne %s, lu \u00e2ge par \u00e2ge dans sa colonne etat",
  "(x$table est la table apr\u00e8s marge ; la marge ne change que qx et intensite, la colonne etat est identique",
  "dans les deux tables ; r\u00e8gle de l'\u00e9tat : statut de la colonne etat de nature unique, table ages) ; lignes",
  "pr\u00e9sentes seulement pour un ordre d\u00e9clar\u00e9 sur la variable segment (ordre d\u00e9clar\u00e9 sur sexe :",
  "ligne de synth\u00e8se sans_objet, aucune ligne) ; NA sur les lignes des natures construite et reference"),
  c("superieure", "inferieure")))

# Statuts (E2.20) propres à la nature apres_marge (ligne 1 : texte du point 5
# de la spécification, visé ; lignes 2 et 3 : textes T4 et T5, #550, visés),
# ajoutés après ceux des natures finale et unique quand la nature apres_marge
# est évaluée ; mêmes colonnes. Lignes 2 et 3 (textes d'actuary-approfondi,
# commentaire 7705406959 de #550) : colonnes etat_superieure et
# etat_inferieure de ordre_segments.
STATUTS_APRES_MARGE_COHERENCE <- texte_moteur(data.frame(
  table = "ordre_segments", grandeur = c("inegalite_verifiee", "etat_superieure", "etat_inferieure"),
  nature = "apres_marge",
  statut = c(paste(
    "r\u00e9sultat exact sur les valeurs enregistr\u00e9es de la table apr\u00e8s marge (x$table), \u00e0",
    "tables fix\u00e9es : in\u00e9galit\u00e9 g_x(a) >= g_x(b) pour l'ordre d\u00e9clar\u00e9 (Lignes",
    "directrices, chap. 4, II.3), aux \u00e2ges communs aux deux segments ; la table apr\u00e8s marge est",
    "un \u00e9cart d\u00e9clar\u00e9 \u00e0 l'estimation (table/marge) ; sous des facteurs \u00e9gaux,",
    "l'ordre de la table avant marge est conserv\u00e9 au sens large (transformation croissante commune :",
    "exact en double pr\u00e9cision sous l'\u00e9chelle qx, l'arrondi correct de la multiplication",
    "\u00e9tant monotone ; en arithm\u00e9tique exacte sous l'\u00e9chelle intensite, la monotonie de",
    "log1p et expm1 en double pr\u00e9cision n'\u00e9tant pas garantie par la norme IEEE 754), des",
    "\u00e9galit\u00e9s \u00e9tant possibles aux \u00e2ges port\u00e9s \u00e0 1 ; sous des facteurs",
    "diff\u00e9rents, une inversion est possible ; croissance, diff\u00e9rences et r\u00e9gularit\u00e9",
    "non r\u00e9\u00e9valu\u00e9es apr\u00e8s marge ; aucun verdict"),
    sprintf(paste(
      "\u00e9tat de l'\u00e2ge (estimee, remplacee, extrapolee, fin_de_table) dans la table apr\u00e8s marge (x$table),",
      "pour le segment de la modalit\u00e9 de la colonne %s, lu \u00e2ge par \u00e2ge dans sa colonne etat, identique \u00e0",
      "celle de la table avant marge (la marge ne change que qx et intensite) ; l'\u00e9tat de marge de l'\u00e2ge",
      "(inchangee, un_conserve, plafonnee, arrondie_un, transformee) n'y figure pas : il est restitu\u00e9 par l'\u00e9tape",
      "marge (etapes/marge/resultat/valeurs_marge, colonne etat_marge)"), c("superieure", "inferieure"))),
  stringsAsFactors = FALSE))

# Variante d'un jeu de statuts sous la marge par quantile (#531 ; textes
# d'actuary-approfondi, 29/12/2026) : le fragment `avant` de `statuts`, qui dit la
# table après marge un écart déclaré, remplacé par `apres`. Il y figure dans un
# statut et un seul : sinon, erreur de programmation. Appelée par
# calculer_coherence_regularite() et calculer_comparaison().
variante_marge_quantile <- function(statuts, avant, apres) {
  avant <- texte_moteur(avant)
  if (sum(grepl(avant, statuts, fixed = TRUE)) != 1L)
    stop("variante_marge_quantile() : fragment absent ou r\u00e9p\u00e9t\u00e9 (erreur de programmation).", call. = FALSE)
  sub(avant, texte_moteur(apres), statuts, fixed = TRUE)
}

# Clés naturelles de resultat$ordre_segments et de
# resultat$ordre_segments_synthese (#540 ; ADR 0024, point 9.1, annotation
# du 13/12/2026 (cinquième), (c)), testées par anyDuplicated() (un NA compte
# comme une valeur). `autres` est un libellé (« v = m », joints par « ; ») :
# injectif tant qu'une seule autre variable entre dans la combinaison, ce que
# garantit la segmentation du plan (sous-ensemble de sexe et segment).
CLES_NATURELLES_COHERENCE <- list(
  ordre_segments = c("nature", "cle", "variable", "superieure", "inferieure", "autres", "age"),
  ordre_segments_synthese = c("nature", "cle", "variable", "superieure", "inferieure", "autres"))

# États d'une ligne de resultat$regularite (critère C5) : produite ;
# differences_nulles (somme des b_x^2 nulle : r et S^r non définis, NA) ;
# r_hors_domaine (r <= -1 : r restitué, S^r NA).
ETATS_REGULARITE <- c("produite", "differences_nulles", "r_hors_domaine")
# États d'une ligne de resultat$ordre_segments_synthese : produite ;
# sans_objet (table de référence sans les deux modalités de sexe du moteur,
# ou ordre déclaré sur une autre variable que sexe ; M415, Q1 ; table de
# nature unique et ordre déclaré sur une variable absente de ses clés, sexe :
# ADR 0022, point 7.3, #492).
ETATS_ORDRE_SEGMENTS <- c("produite", "sans_objet")

# Statuts (E2.20) des grandeurs de l'étape (textes de la spécification, C1 à
# C5 ; C3 sur une table de référence, M415) : table du résultat, grandeur,
# nature des tables évaluées concernées (toutes, construite ou reference),
# statut.
STATUTS_COHERENCE_REGULARITE <- local({
  c5 <- paste("résultat exact à g fixé (moindres carrés à un paramètre) : r = somme a_x b_x / somme b_x^2, a = Delta^z g,",
              "b = Delta^(z-1) g sur les m_z âges ; S^r = somme (a_x - r b_x)^2, égale en arithmétique exacte à",
              "S_z - (somme a b)^2 / somme b^2 <= S_z (Lignes directrices, chap. 4, III.1, p. 38, forme de la p. 33) ;",
              "arithmétique flottante ; sans seuil ni verdict")
  l <- list(
    c("ages", "croissance", "toutes",
      paste("résultat exact sur les valeurs enregistrées de la table : inégalité g_x <= g_(x+1) (Lignes directrices,",
            "chap. 4, II.1), comparaison en double précision ; un écart de l'ordre de la précision numérique de la",
            "construction de la table n'établit pas le sens de variation ; aucune exception d'âge appliquée, aucun",
            "verdict")),
    c("ages", "differences_croissantes", "toutes",
      paste("descriptif : delta2_x = (g_(x+2) - g_(x+1)) - (g_(x+1) - g_x) en arithmétique flottante, inégalité",
            "delta2_x >= 0 (Lignes directrices, chap. 4, II.1, p. 37 : vérification présentée comme facultative,",
            "« Il peut également être intéressant de vérifier si les différences premières des taux de décès",
            "augmentent avec l'âge ») ; erreur d'arrondi de l'ordre de 2u(|g_x| + 2|g_(x+1)| + |g_(x+2)|)",
            "(u = 2^-53), plus l'erreur numérique de la construction de la table : un delta2_x de cet ordre n'établit",
            "pas le signe ; aucune exception d'âge appliquée, aucun verdict")),
    c("ordre_segments", "inegalite_verifiee", "construite",
      paste("résultat exact sur les valeurs enregistrées : inégalité g_x(a) >= g_x(b) pour l'ordre déclaré (Lignes",
            "directrices, chap. 4, II.3) ; pour les sexes, propriété attendue « si les groupes constitués par les",
            "hommes et les femmes ont des distributions comparables vis-à-vis des autres critères influant sur le",
            "risque de mortalité » (p. 38) ; un défaut appelle une explication, aucun verdict")),
    c("ordre_segments", "inegalite_verifiee", "reference",
      "choix de l'outil, à finalité comparative, non prescrit par II.3"),
    c("regularite", "regularite", "toutes",
      paste("descriptif : S_z = somme sur [x_inf, x_sup - z] de (Delta^z g_x)^2, sans poids (Lignes directrices,",
            "chap. 4, III.1, et chap. 3, IV.2.a), arithmétique flottante ; aucune loi, aucun seuil ; dépend du niveau",
            "de la table (environ theta^2 sous un positionnement) et est dominée par les grands âges : comparable",
            "seulement entre tables du même segment, sur la même plage et au même z ; pour une table lissée par",
            "Whittaker-Henderson (a), au même z et sur la plage même du lissage, fonction non croissante du",
            "paramètre h en arithmétique exacte (résultat exact : pour h1 < h2, (h2 - h1)(S_z(g_h2) - S_z(g_h1))",
            "<= 0, somme des deux inégalités d'optimalité) ; sur une plage strictement contenue dans celle du",
            "lissage, S_z n'est pas monotone en h en général")),
    c("regularite", "r_estime", "toutes", c5),
    c("regularite", "regularite_r", "toutes", c5))
  texte_moteur(data.frame(table = vapply(l, `[`, "", 1L), grandeur = vapply(l, `[`, "", 2L),
                          nature = vapply(l, `[`, "", 3L), statut = vapply(l, `[`, "", 4L),
                          stringsAsFactors = FALSE))
})

# Contrôle les paramètres de l'étape `coherence_regularite` (valeurs ; les
# noms sont contrôlés par valider_plan()), sous le module
# coherence_regularite, dans l'ordre (spécification de forme, § 1) :
# cles_tables_invalides ; plage_ages_invalide (controler_plage_ages(),
# module exposition) ; ordres_invalides ; ordre_segments_invalide (tous les
# défauts cités : forme, longueurs différentes, variable hors de la
# segmentation, donc tout ordre sans segmentation, modalités égales, ordre en
# double, modalité hors de MODALITES_SEXE pour sexe) ;
# coherence_sans_table_construite (aucune étape productrice au plan :
# `plage_table_construite` NULL ; M415) ; plage_ages_hors_table_construite.
# `segmentation` : champ du plan, déjà contrôlé ; `plage_table_construite` :
# plage_ages de l'étape productrice du plan, contrôlée avant elle, ou NULL.
# Appelée par valider_plan() seule. Rend TRUE, invisible.
controler_parametres_coherence_regularite <- function(tables_reference, plage_ages, ordres, ordre_variable,
                                                      ordre_superieur, ordre_inferieur, segmentation,
                                                      plage_table_construite) {
  if (!forme_exacte(tables_reference, "character") || anyNA(tables_reference) || !all(nzchar(tables_reference)) ||
      anyDuplicated(tables_reference))
    refuser("coherence_regularite", "cles_tables_invalides",
            formuler(paste("Cohérence et régularité : les clés des tables de référence évaluées en comparaison",
                           "(tables_reference) doivent être un vecteur character sans attribut, sans NA, d'éléments",
                           "non vides et sans doublon, chacun le nom d'une table dans l'argument « tables_reference » ;",
                           "character(0) si aucune table de référence n'est évaluée.")),
            list(tables_reference = tables_reference))
  controler_plage_ages(plage_ages, "coherence_regularite")
  etendue <- plage_ages[2L] - plage_ages[1L]
  if (!valeurs_entieres_double(ordres) || !length(ordres) || any(ordres < 1) || anyDuplicated(ordres) ||
      any(ordres > etendue))
    refuser("coherence_regularite", "ordres_invalides",
            formuler(paste("Cohérence et régularité : les ordres des différences (ordres) doivent être un vecteur",
                           "double sans attribut d'au moins un entier >= 1, sans doublon, chacun au plus",
                           "max(plage_ages) - min(plage_ages) = %d (au moins un terme dans chaque somme de",
                           "régularité ; un integer est refusé)."), as.integer(etendue)),
            list(ordres = ordres, plage_ages = plage_ages))
  noms_ordre <- c("ordre_variable", "ordre_superieur", "ordre_inferieur")
  vecteurs <- list(ordre_variable, ordre_superieur, ordre_inferieur)
  defauts <- character(0)
  formes <- vapply(vecteurs, function(v) forme_exacte(v, "character") && !anyNA(v) && all(nzchar(v)), NA)
  if (!all(formes)) {
    defauts <- c(defauts, formuler("vecteur character sans attribut, sans NA, d'éléments non vides attendu pour %s",
                                   liste_guillemets(noms_ordre[!formes])))
  } else if (length(unique(lengths(vecteurs))) > 1L) {
    defauts <- c(defauts, formuler("longueurs différentes (%d, %d et %d)", length(ordre_variable),
                                   length(ordre_superieur), length(ordre_inferieur)))
  } else if (length(ordre_variable)) {
    hors <- unique(ordre_variable[!(ordre_variable %in% segmentation)])
    if (length(hors))
      defauts <- c(defauts, formuler("variable(s) %s hors de la segmentation du plan (%s)", liste_guillemets(hors),
                                     if (length(segmentation)) liste_guillemets(segmentation)
                                     else formuler("aucune variable de segmentation")))
    egales <- which(ordre_superieur == ordre_inferieur)
    if (length(egales))
      defauts <- c(defauts, formuler("modalités supérieure et inférieure égales (ordre(s) n° %s)",
                                     paste(vapply(egales, function(i) formuler("%d", i), ""), collapse = ", ")))
    triplets <- paste(ordre_variable, ordre_superieur, ordre_inferieur, sep = "\r")
    doubles <- which(duplicated(triplets))
    if (length(doubles))
      defauts <- c(defauts, formuler("ordre(s) déclaré(s) en double (ordre(s) n° %s)",
                                     paste(vapply(doubles, function(i) formuler("%d", i), ""), collapse = ", ")))
    sexe <- ordre_variable == "sexe"
    hors_sexe <- unique(c(ordre_superieur[sexe], ordre_inferieur[sexe]))
    hors_sexe <- hors_sexe[!(hors_sexe %in% MODALITES_SEXE)]
    if (length(hors_sexe))
      defauts <- c(defauts, formuler("modalité(s) de sexe %s hors de %s", liste_guillemets(hors_sexe),
                                     liste_guillemets(MODALITES_SEXE)))
  }
  if (length(defauts))
    refuser("coherence_regularite", "ordre_segments_invalide",
            formuler(paste("Cohérence et régularité : ordre entre segments (ordre_variable, ordre_superieur,",
                           "ordre_inferieur) invalide : %s. Trois vecteurs character parallèles de même longueur, un",
                           "ordre déclaré par position (variable de la segmentation du plan, modalité attendue",
                           "supérieure, modalité attendue inférieure, différentes ; H ou F pour sexe) ; character(0)",
                           "pour les trois si aucun ordre n'est déclaré."),
                     paste(defauts, collapse = " ; ")),
            list(ordre_variable = ordre_variable, ordre_superieur = ordre_superieur, ordre_inferieur = ordre_inferieur,
                 segmentation = segmentation))
  if (is.null(plage_table_construite))
    refuser("coherence_regularite", "coherence_sans_table_construite",
            formuler(paste("L'étape coherence_regularite évalue toujours la table construite de la construction : une",
                           "étape qui la produit (lissage ou positionnement) doit figurer au plan, avant elle.")),
            list(etape = "coherence_regularite"))
  if (plage_ages[1L] < plage_table_construite[1L] || plage_ages[2L] > plage_table_construite[2L])
    refuser("coherence_regularite", "plage_ages_hors_table_construite",
            formuler(paste("Cohérence et régularité : la plage d'âges %d à %d n'est pas contenue dans celle de la",
                           "table construite (%d à %d, plage d'âges de l'étape qui la produit)."),
                     as.integer(plage_ages[1L]), as.integer(plage_ages[2L]), as.integer(plage_table_construite[1L]),
                     as.integer(plage_table_construite[2L])),
            list(plage_ages = plage_ages, plage_table_construite = plage_table_construite))
  invisible(TRUE)
}

# Contrôle d'entrée avant exécution d'une table de référence évaluée en
# comparaison (ADR 0017, point 13.3 ; spécification de forme, § 1), appelé
# par controler_entrees() (construire_table()) pour chaque clé, dans l'ordre
# reçu : table sans axe temporel, refusée par refuser_table_avec_axe() (module
# donnees ; ADR 0019, point 2) : ni annee (table_annee_non_admise), ni
# generation (table_generation_non_admise) ; puis chaque sexe de la
# table couvre plage_ages (plage_ages_hors_table ; les âges d'un sexe sont
# contigus, contrôlé par table_reference()). Mêmes motifs que la validation,
# module coherence_regularite ; ni sexe ni convention exigés. Rend TRUE,
# invisible.
controler_entrees_coherence_regularite <- function(table, cle, plage_ages) {
  refuser_table_avec_axe(table, "coherence_regularite",
    c(annee = formuler(paste("Cohérence et régularité : la table de clé « %s » porte une colonne annee ; cette version",
                             "n'évalue que des tables sans année (ADR 0017, point 13.3)."), citer(cle)),
      generation = formuler(paste("Cohérence et régularité : la table de clé « %s » est une table de génération (colonne",
                                  "generation) ; cette version n'évalue que des tables sans axe temporel (ADR 0019)."),
                            citer(cle))),
    list(cle = cle))
  for (s in SEXES_TABLE[SEXES_TABLE %in% table$sexe]) {
    a <- table$age[table$sexe == s]
    if (min(a) > plage_ages[1L] || max(a) < plage_ages[2L])
      refuser("coherence_regularite", "plage_ages_hors_table",
              formuler(paste("Cohérence et régularité : la table de clé « %s » (sexe %s) couvre les âges %d à %d, qui",
                             "ne contiennent pas la plage d'âges %d à %d."),
                       citer(cle), citer(s), as.integer(min(a)), as.integer(max(a)), as.integer(plage_ages[1L]),
                       as.integer(plage_ages[2L])),
              list(cle = cle, sexe = s, ages_table = range(a), plage_ages = plage_ages))
  }
  invisible(TRUE)
}

# Fonction d'étape `coherence_regularite` (#144).
#   construite       : table construite de l'étape productrice, contrat
#                      contrôlé par la fonction de même nom du module
#                      construire_table, reçue en valeur (argument nommé
#                      comme celui de calculer_validation() : le nom de cette
#                      fonction ferait une arête interdite, graphe_modules.R) ;
#   tables           : tables de référence évaluées en comparaison, liste
#                      nommée par clé dans l'ordre reçu (vide sans clé),
#                      contrôlées par controler_entrees_coherence_regularite() ;
#   segmentation, plage_ages, ordres (canonisé, croissant), ordre_variable,
#   ordre_superieur, ordre_inferieur : valeurs du plan, contrôlées ;
#   convention       : convention retenue de l'étape exposition ;
#   finale           : table finale (x$table, liste ; #430), NULL sans étape
#                      fermeture au plan ; lue par nom de colonne dans
#                      finale$valeurs, jamais dans etapes ; sous une table
#                      unique par combinaison, tables finales par sexe ;
#   unique           : table unique par combinaison (x$table, liste ; #492 ;
#                      ADR 0022, points 7.1 et 7.2), NULL sinon ; segments lus
#                      par unique$cles (ADR 0020, point 3.2), valeurs par nom
#                      de colonne dans unique$valeurs ;
#   marge_tables     : list(avant, apres) (#540 ; ADR 0024, points 1.6 et
#                      10.3, annotation du 13/12/2026 (cinquième), (b)) : table
#                      avant marge et table après marge (x$table), listes,
#                      reçues en valeur dès que x$table porte un élément marge
#                      non NULL (marge neutre comprise), NULL sinon ; segments
#                      lus par apres$cles, valeurs par nom de colonne dans
#                      apres$valeurs et avant$valeurs (mêmes clés, âges et
#                      ordre des lignes, invariant (m-iii) de
#                      controler_table_apres_marge()) ; aucune lecture de
#                      etapes.
# Sans `finale`, sortie identique à celle de la version sans l'argument,
# structure comprise (ADR 0020, point 16.1). Avec `finale` : séries de nature
# finale après la table construite (un segment par segment de la table
# construite, du premier âge à omega inclus, étendue propre), C1 et C2 sur
# cette étendue, colonne etat ajoutée à resultat$ages (NA hors nature
# finale), C3 aux âges communs aux deux segments avec colonnes
# etat_superieure et etat_inferieure, aucune ligne de régularité, ligne
# finale dans parametres$tables après la table construite, statuts
# STATUTS_FINALE_COHERENCE (dont etat_superieure et etat_inferieure,
# STATUT_ORDRE_FINALE ; #557) ; diagnostics existants calculés sur les natures
# construite et reference seules, décomptes finale_* ajoutés.
# Avec `unique` (#492 ; ADR 0022, point 7.3) : séries de nature unique après
# celles de nature finale (une par table unique, dans l'ordre de ses lignes,
# étendue propre, omega compris), C1 et C2 sur cette étendue, colonne etat
# (recopiée de unique$valeurs), aucune ligne de régularité ; C3 aux âges
# communs aux deux segments pour un ordre sur une variable des clés de la
# table unique (segment), ligne de synthèse sans_objet sinon (sexe) ; ligne
# unique dans parametres$tables après la nature finale (ou la table construite
# sans fermeture) ; nom et statuts d'etat, d'etat_superieure et
# d'etat_inferieure de la nature finale remplacés par leur variante
# (NOM_TABLE_FINALE_PAR_SEXE, STATUT_ETAT_FINALE_PAR_SEXE,
# STATUT_ORDRE_FINALE_PAR_SEXE, avec ou sans marge ; #557) ; statuts
# STATUTS_UNIQUE_COHERENCE (dont etat_superieure et etat_inferieure,
# STATUT_ORDRE_UNIQUE ; #557) ; décomptes unique_* ajoutés. Sans
# `unique`, sortie identique à celle de la version sans l'argument.
# Avec `marge_tables` (#540) : nature apres_marge, C3 seulement (aucune ligne
# dans ages, coherence ni regularite) : une série par table de apres (clés de
# apres$cles hors transition), dans l'ordre de ses lignes, étendue propre,
# états lus âge par âge dans apres$valeurs$etat ; aux âges communs aux deux
# segments, pour un ordre sur une variable des clés de apres ; ligne de
# synthèse sans_objet sinon ; lignes après celles des natures finale et
# unique, avant celles des tables de référence ; à chaque âge examiné,
# l'inégalité est aussi évaluée sur les valeurs de avant aux mêmes clés et
# âges : inversion créée (vraie avant, fausse après) ou défaut levé (fausse
# avant, vraie après) ; colonnes etat_superieure et etat_inferieure
# présentes dans ordre_segments ; ligne apres_marge dans parametres$tables
# après les natures finale et unique, dont les noms prennent alors leur
# variante « avant marge » (NOM_TABLE_FINALE_AVANT_MARGE,
# NOM_TABLE_FINALE_PAR_SEXE_AVANT_MARGE, NOM_TABLE_UNIQUE_AVANT_MARGE),
# de même que le statut de leur colonne etat (STATUT_ETAT_FINALE_AVANT_MARGE
# sans table unique, STATUT_ETAT_UNIQUE_AVANT_MARGE ; #550) et de leurs
# colonnes etat_superieure et etat_inferieure de ordre_segments
# (STATUT_ORDRE_FINALE_AVANT_MARGE sans table unique,
# STATUT_ORDRE_UNIQUE_AVANT_MARGE ; #557) ; statuts
# STATUTS_APRES_MARGE_COHERENCE (inegalite_verifiee, etat_superieure,
# etat_inferieure ; sous la marge par quantile, variante_marge_quantile(), #531) ;
# décomptes apres_marge_* ajoutés. Sans `marge_tables`, sortie identique à
# celle de la version sans l'argument.
# Tables évaluées dans l'ordre : la table construite (segments dans l'ordre
# de ses lignes), puis les tables de référence dans l'ordre reçu (segments :
# sexes dans l'ordre de SEXES_TABLE). Sur la plage : C1 (delta1_x =
# g_(x+1) - g_x, test g_x <= g_(x+1)), C2 (delta2_x, Delta^2 de diff(), test
# delta2_x >= 0), C3 (sur la table construite : pour chaque ordre (v, a, b)
# et chaque combinaison des autres variables où les deux segments existent,
# e_x = g_x(a) - g_x(b), test g_x(a) >= g_x(b) ; une combinaison où l'un
# manque ne donne aucune ligne ; sur une table de référence : ordre sur sexe
# et table portant H et F évalué, sinon une ligne de synthèse sans_objet),
# C4 (S_z) et C5 (r = somme ab / somme b^2, S^r = somme (a - r b)^2, sans
# soustraction : jamais négative ; égale à S_z - (somme ab)^2 / somme b^2 en
# arithmétique exacte). Refus en cours d'étape : ordre_modalite_absente (modalité
# déclarée absente de tous les segments de la table construite). Aucun
# avertissement (D4). Âges en défaut restitués joints par « , » ("" sans
# âge en défaut). Rend list(parametres, resultat (ages, coherence,
# ordre_segments, ordre_segments_synthese, regularite), diagnostics,
# avertissements).
calculer_coherence_regularite <- function(construite, tables, segmentation, plage_ages, ordres, ordre_variable,
                                          ordre_superieur, ordre_inferieur, convention, finale = NULL, unique = NULL,
                                          marge_tables = NULL) {
  if (!is.data.frame(construite) || !all(c(segmentation, "age", "qx") %in% names(construite)))
    stop("calculer_coherence_regularite() : table construite absente ou incomplète (erreur de programmation).",
         call. = FALSE)
  if (is.null(tables)) tables <- list()
  ages <- seq(as.integer(plage_ages[1L]), as.integer(plage_ages[2L]))
  n_a <- length(ages)
  tc <- construite
  libelle <- function(valeurs)
    if (length(valeurs)) paste(paste(names(valeurs), "=", valeurs), collapse = " ; ") else "sans segmentation"
  # Modalités déclarées présentes dans au moins un segment de la table
  # construite (ordre_modalite_absente sinon, toutes citées).
  absentes <- character(0); details_absentes <- list()
  for (i in seq_along(ordre_variable)) {
    v <- ordre_variable[i]
    for (m in c(ordre_superieur[i], ordre_inferieur[i]))
      if (!(m %in% as.character(tc[[v]])) && !(paste(v, m) %in% names(details_absentes))) {
        absentes <- c(absentes, formuler("%s = « %s »", citer(v), citer(m)))
        details_absentes[[paste(v, m)]] <- c(variable = v, modalite = m)
      }
  }
  if (length(absentes))
    refuser("coherence_regularite", "ordre_modalite_absente",
            formuler(paste("Cohérence et régularité : modalité(s) déclarée(s) dans l'ordre entre segments absente(s) de",
                           "tous les segments de la table construite : %s."), paste(absentes, collapse = ", ")),
            list(variable = unname(vapply(details_absentes, `[[`, "", "variable")),
                 modalite = unname(vapply(details_absentes, `[[`, "", "modalite"))))

  # Séries évaluées : nature, clé, libellé du segment, valeurs des variables
  # du segment, g sur la plage.
  series <- list()
  cle_seg <- if (length(segmentation))
    do.call(paste, c(unname(lapply(tc[segmentation], as.character)), list(sep = "\r"))) else rep("", nrow(tc))
  for (u in unique(cle_seg)) {
    l <- which(cle_seg == u)
    m <- match(ages, tc$age[l])
    if (anyNA(m))
      stop("calculer_coherence_regularite() : âge de la plage absent de la table construite (erreur de programmation).",
           call. = FALSE)
    valeurs <- vapply(segmentation, function(v) as.character(tc[[v]][l[1L]]), "")
    series[[length(series) + 1L]] <- list(nature = "construite", cle = NA_character_, valeurs = valeurs,
                                          g = tc$qx[l[m]], ages = ages, etat = NULL)
  }
  # Nature finale (#430) : un segment par segment de la table construite,
  # dans son ordre, étendue propre (premier âge à omega).
  avec_finale <- !is.null(finale)
  if (avec_finale) {
    fv <- finale$valeurs
    cle_f <- if (length(segmentation))
      do.call(paste, c(unname(lapply(fv[segmentation], as.character)), list(sep = "\r"))) else rep("", nrow(fv))
    for (u in unique(cle_seg)) {
      l <- which(cle_f == u)
      if (!length(l))
        stop("calculer_coherence_regularite() : segment absent de la table finale (erreur de programmation).",
             call. = FALSE)
      valeurs <- vapply(segmentation, function(v) as.character(fv[[v]][l[1L]]), "")
      series[[length(series) + 1L]] <- list(nature = "finale", cle = NA_character_, valeurs = valeurs, g = fv$qx[l],
                                            ages = fv$age[l], etat = fv$etat[l])
    }
  }
  # Nature unique (#492) : une série par table unique (clés de unique$cles
  # hors transition), dans l'ordre de ses lignes, étendue propre.
  avec_unique <- !is.null(unique)
  avec_etat <- avec_finale || avec_unique
  if (avec_unique) {
    uv <- unique$valeurs
    seg_u <- setdiff(unique$cles, "transition")
    cle_u <- if (length(seg_u))
      do.call(paste, c(unname(lapply(uv[seg_u], as.character)), list(sep = "\r"))) else rep("", nrow(uv))
    for (u in base::unique(cle_u)) {
      l <- which(cle_u == u)
      valeurs <- vapply(seg_u, function(v) as.character(uv[[v]][l[1L]]), "")
      series[[length(series) + 1L]] <- list(nature = "unique", cle = NA_character_, valeurs = valeurs, g = uv$qx[l],
                                            ages = uv$age[l], etat = uv$etat[l])
    }
  }
  # Nature apres_marge (#540) : une série par table de la table après marge
  # (clés de apres$cles hors transition), dans l'ordre de ses lignes,
  # étendue propre ; g_avant : q de la table avant marge aux mêmes lignes
  # (clés, âges et ordre identiques, invariant (m-iii)).
  avec_marge <- !is.null(marge_tables)
  avec_etat_d <- avec_etat || avec_marge
  if (avec_marge) {
    mv <- marge_tables$apres$valeurs
    mv_avant <- marge_tables$avant$valeurs
    seg_m <- setdiff(marge_tables$apres$cles, "transition")
    if (!is.data.frame(mv) || !is.data.frame(mv_avant) ||
        !all(c(seg_m, "age", "qx") %in% names(mv)) || !all(c(seg_m, "age", "qx") %in% names(mv_avant)) ||
        nrow(mv) != nrow(mv_avant) ||
        !identical(lapply(mv[c(seg_m, "age")], identity), lapply(mv_avant[c(seg_m, "age")], identity)))
      stop(paste("calculer_coherence_regularite() : tables avant et apr\u00e8s marge aux cl\u00e9s ou aux \u00e2ges",
                 "diff\u00e9rents (erreur de programmation)."), call. = FALSE)
    cle_m <- if (length(seg_m))
      do.call(paste, c(unname(lapply(mv[seg_m], as.character)), list(sep = "\r"))) else rep("", nrow(mv))
    for (u in base::unique(cle_m)) {
      l <- which(cle_m == u)
      valeurs <- vapply(seg_m, function(v) as.character(mv[[v]][l[1L]]), "")
      series[[length(series) + 1L]] <- list(nature = "apres_marge", cle = NA_character_, valeurs = valeurs,
                                            g = mv$qx[l], ages = mv$age[l], etat = mv$etat[l], g_avant = mv_avant$qx[l])
    }
  }
  for (k in names(tables)) {
    t <- tables[[k]]
    for (s in SEXES_TABLE[SEXES_TABLE %in% t$sexe]) {
      l <- which(t$sexe == s)
      m <- match(ages, t$age[l])
      if (anyNA(m))
        stop(paste("calculer_coherence_regularite() : âge de la plage absent d'une table de référence (erreur de",
                   "programmation)."), call. = FALSE)
      series[[length(series) + 1L]] <- list(nature = "reference", cle = k, valeurs = c(sexe = s), g = t$qx[l[m]],
                                            ages = ages, etat = NULL)
    }
  }
  nature <- vapply(series, `[[`, "", "nature")
  cle <- vapply(series, `[[`, "", "cle")
  segment <- vapply(series, function(s) libelle(s$valeurs), "")

  # C1 et C2, par série.
  ages_l <- coherence_l <- regularite_l <- vector("list", length(series))
  for (j in seq_along(series)) {
    # Nature apres_marge : C3 seulement (#540).
    if (identical(nature[j], "apres_marge")) next
    g <- series[[j]]$g
    ages_j <- series[[j]]$ages
    n_j <- length(ages_j)
    d1 <- diff(g)
    d2 <- diff(g, differences = 2L)
    croissance <- g[-n_j] <= g[-1L]
    diff_croissantes <- d2 >= 0
    ages_l[[j]] <- data.frame(nature = rep(nature[j], n_j), cle = rep(cle[j], n_j), segment = rep(segment[j], n_j),
                              age = ages_j, qx = g, delta1 = c(d1, NA_real_), delta2 = c(d2, NA_real_, NA_real_),
                              croissance = c(croissance, NA), differences_croissantes = c(diff_croissantes, NA, NA),
                              stringsAsFactors = FALSE)
    if (avec_etat)
      ages_l[[j]]$etat <- if (is.null(series[[j]]$etat)) rep(NA_character_, n_j) else series[[j]]$etat
    a1 <- ages_j[which(!croissance)]
    a2 <- ages_j[which(!diff_croissantes)]
    coherence_l[[j]] <- data.frame(nature = nature[j], cle = cle[j], segment = segment[j],
                                   croissance_examinees = length(croissance), croissance_en_defaut = length(a1),
                                   croissance_ages_en_defaut = paste(a1, collapse = ", "),
                                   differences_examinees = length(diff_croissantes),
                                   differences_en_defaut = length(a2),
                                   differences_ages_en_defaut = paste(a2, collapse = ", "),
                                   stringsAsFactors = FALSE)
    # C4 et C5, par ordre (croissant) ; aucune ligne pour les natures finale
    # (ADR 0020, point 16.1) et unique (ADR 0022, point 7.3).
    if (nature[j] %in% c("finale", "unique")) next
    regularite_l[[j]] <- do.call(rbind, lapply(ordres, function(z) {
      mz <- n_a - as.integer(z)
      a <- diff(g, differences = z)
      b <- if (z == 1) g[seq_len(mz)] else diff(g, differences = z - 1)[seq_len(mz)]
      S <- somme_differences_carrees(g, z)
      sab <- sum(a * b)
      sbb <- sum(b^2)
      r <- if (sbb > 0) sab / sbb else NA_real_
      etat <- if (!(sbb > 0)) "differences_nulles" else if (r <= -1) "r_hors_domaine" else "produite"
      data.frame(nature = nature[j], cle = cle[j], segment = segment[j], ordre = z, termes = mz, regularite = S,
                 r_estime = r, regularite_r = if (identical(etat, "produite")) sum((a - r * b)^2) else NA_real_,
                 etat = etat, stringsAsFactors = FALSE)
    }))
  }
  ages_df <- do.call(rbind, ages_l)
  coherence <- do.call(rbind, coherence_l)
  regularite <- do.call(rbind, regularite_l)

  # C3 : ordre entre segments.
  detail <- data.frame(nature = character(0), cle = character(0), variable = character(0),
                       superieure = character(0), inferieure = character(0), autres = character(0),
                       age = integer(0), g_superieure = numeric(0), g_inferieure = numeric(0), ecart = numeric(0),
                       inegalite_verifiee = logical(0), stringsAsFactors = FALSE)
  synthese <- data.frame(nature = character(0), cle = character(0), variable = character(0),
                         superieure = character(0), inferieure = character(0), autres = character(0),
                         ages_examines = integer(0), ages_en_defaut = integer(0), liste_ages_en_defaut = character(0),
                         etat = character(0), stringsAsFactors = FALSE)
  if (avec_etat_d) {
    detail$etat_superieure <- character(0)
    detail$etat_inferieure <- character(0)
  }
  # Paire de séries aux âges `ages_p` (vecteur propre à la paire sous les
  # natures finale et unique : âges communs ; plage sinon) ; états des deux
  # séries (colonnes présentes seulement si la nature finale, la nature
  # unique ou la nature apres_marge est évaluée).
  paire <- function(nat, k, v, a, b, autres, ga, gb, ages_p = ages, ea = NULL, eb = NULL) {
    n_p <- length(ages_p)
    ok <- ga >= gb
    en_defaut <- ages_p[which(!ok)]
    d <- data.frame(nature = rep(nat, n_p), cle = rep(k, n_p), variable = rep(v, n_p),
                    superieure = rep(a, n_p), inferieure = rep(b, n_p), autres = rep(autres, n_p),
                    age = ages_p, g_superieure = ga, g_inferieure = gb, ecart = ga - gb,
                    inegalite_verifiee = ok, stringsAsFactors = FALSE)
    if (avec_etat_d) {
      d$etat_superieure <- if (is.null(ea)) rep(NA_character_, n_p) else ea
      d$etat_inferieure <- if (is.null(eb)) rep(NA_character_, n_p) else eb
    }
    list(detail = d,
         synthese = data.frame(nature = nat, cle = k, variable = v, superieure = a, inferieure = b, autres = autres,
                               ages_examines = n_p, ages_en_defaut = length(en_defaut),
                               liste_ages_en_defaut = paste(en_defaut, collapse = ", "), etat = "produite",
                               stringsAsFactors = FALSE))
  }
  sans_objet <- function(k, v, a, b, nat = "reference")
    data.frame(nature = nat, cle = k, variable = v, superieure = a, inferieure = b, autres = NA_character_,
               ages_examines = 0L, ages_en_defaut = NA_integer_, liste_ages_en_defaut = NA_character_,
               etat = "sans_objet", stringsAsFactors = FALSE)
  # Inversions créées et défauts levés par la marge (nature apres_marge).
  inversions_marge <- 0L
  defauts_leves_marge <- 0L
  for (nat_c in c("construite", if (avec_finale) "finale", if (avec_unique) "unique", if (avec_marge) "apres_marge")) {
    construites <- which(nature == nat_c)
    seg_c <- switch(nat_c, unique = seg_u, apres_marge = seg_m, segmentation)
    for (i in seq_along(ordre_variable)) {
      v <- ordre_variable[i]; a <- ordre_superieur[i]; b <- ordre_inferieur[i]
      # Natures unique et apres_marge : ordre sur une variable absente de
      # leurs clés (sexe sous une table unique), sans objet (ADR 0022, point
      # 7.3 ; #540).
      if (nat_c %in% c("unique", "apres_marge") && !(v %in% seg_c)) {
        synthese <- rbind(synthese, sans_objet(NA_character_, v, a, b, nat_c))
        next
      }
      autres_var <- setdiff(seg_c, v)
      cle_autres <- vapply(construites, function(j)
        paste(series[[j]]$valeurs[autres_var], collapse = "\r"), "")
      for (u in unique(cle_autres)) {
        dans <- construites[cle_autres == u]
        ja <- dans[vapply(dans, function(j) identical(unname(series[[j]]$valeurs[v]), a), NA)]
        jb <- dans[vapply(dans, function(j) identical(unname(series[[j]]$valeurs[v]), b), NA)]
        if (!length(ja) || !length(jb)) next
        autres <- if (length(autres_var)) libelle(series[[ja[1L]]]$valeurs[autres_var]) else "sans autre variable"
        sa <- series[[ja[1L]]]; sb <- series[[jb[1L]]]
        p <- if (identical(nat_c, "construite")) paire("construite", NA_character_, v, a, b, autres, sa$g, sb$g)
        else {
          communs <- intersect(sa$ages, sb$ages)
          ia <- match(communs, sa$ages); ib <- match(communs, sb$ages)
          paire(nat_c, NA_character_, v, a, b, autres, sa$g[ia], sb$g[ib], communs, sa$etat[ia], sb$etat[ib])
        }
        if (identical(nat_c, "apres_marge")) {
          ok_avant <- sa$g_avant[ia] >= sb$g_avant[ib]
          ok_apres <- p$detail$inegalite_verifiee
          inversions_marge <- inversions_marge + sum(ok_avant & !ok_apres)
          defauts_leves_marge <- defauts_leves_marge + sum(!ok_avant & ok_apres)
        }
        detail <- rbind(detail, p$detail)
        synthese <- rbind(synthese, p$synthese)
      }
    }
  }
  for (k in names(tables)) {
    sexes_k <- vapply(which(nature == "reference" & cle %in% k), function(j) series[[j]]$valeurs[["sexe"]], "")
    for (i in seq_along(ordre_variable)) {
      v <- ordre_variable[i]; a <- ordre_superieur[i]; b <- ordre_inferieur[i]
      if (identical(v, "sexe") && all(MODALITES_SEXE %in% sexes_k)) {
        ja <- which(nature == "reference" & cle %in% k & segment == libelle(c(sexe = a)))
        jb <- which(nature == "reference" & cle %in% k & segment == libelle(c(sexe = b)))
        p <- paire("reference", k, v, a, b, "sans autre variable", series[[ja]]$g, series[[jb]]$g)
        detail <- rbind(detail, p$detail)
        synthese <- rbind(synthese, p$synthese)
      } else synthese <- rbind(synthese, sans_objet(k, v, a, b))
    }
  }
  rownames(detail) <- NULL
  rownames(synthese) <- NULL

  tables_df <- data.frame(
    nature = c("construite", rep("reference", length(tables))),
    cle = c(NA_character_, names(tables)),
    nom = c(NOM_TABLE_CONSTRUITE, vapply(tables, function(t) attr(t, "nom", exact = TRUE), "", USE.NAMES = FALSE)),
    statut = c(NA_character_, vapply(tables, function(t) attr(t, "statut", exact = TRUE), "", USE.NAMES = FALSE)),
    source = c(NA_character_, vapply(tables, function(t) attr(t, "source", exact = TRUE), "", USE.NAMES = FALSE)),
    convention_age = c(convention, rep(MENTION_CONVENTION_TABLE_REFERENCE, length(tables))),
    sexes = c(NA_character_, vapply(tables, function(t) paste(SEXES_TABLE[SEXES_TABLE %in% t$sexe], collapse = ", "),
                                    "", USE.NAMES = FALSE)),
    stringsAsFactors = FALSE)
  statuts <- STATUTS_COHERENCE_REGULARITE
  ligne_t <- function(nat, nom)
    data.frame(nature = nat, cle = NA_character_, nom = nom, statut = NA_character_, source = NA_character_,
               convention_age = convention, sexes = NA_character_, stringsAsFactors = FALSE)
  if (avec_finale || avec_unique || avec_marge) {
    # Sous la marge (#540, Q2) : noms des natures finale et unique en variante
    # « avant marge ».
    nom_f <- if (avec_unique) { if (avec_marge) NOM_TABLE_FINALE_PAR_SEXE_AVANT_MARGE else NOM_TABLE_FINALE_PAR_SEXE }
             else if (avec_marge) NOM_TABLE_FINALE_AVANT_MARGE else NOM_TABLE_FINALE
    lignes <- rbind(if (avec_finale) ligne_t("finale", nom_f),
                    if (avec_unique) ligne_t("unique", if (avec_marge) NOM_TABLE_UNIQUE_AVANT_MARGE else NOM_TABLE_UNIQUE),
                    if (avec_marge) ligne_t("apres_marge", NOM_TABLE_APRES_MARGE))
    tables_df <- rbind(tables_df[1L, , drop = FALSE], lignes, tables_df[-1L, , drop = FALSE])
    rownames(tables_df) <- NULL
  }
  # Sous la marge (#550) : statut de la colonne etat des natures finale (sans
  # table unique) et unique en variante « avant marge ». Colonnes
  # etat_superieure et etat_inferieure de ordre_segments (#557) : variante
  # par sexe de la nature finale sous une table unique, avec ou sans marge,
  # sinon variante « avant marge » sous la marge ; variante « avant marge »
  # de la nature unique sous la marge.
  i_os <- c("etat_superieure", "etat_inferieure")
  if (avec_finale) {
    sf <- STATUTS_FINALE_COHERENCE
    j_os <- match(paste("ordre_segments", i_os), paste(sf$table, sf$grandeur))
    stopifnot(!anyNA(j_os))
    if (avec_unique) {
      sf$statut[sf$table == "ages" & sf$grandeur == "etat"] <- STATUT_ETAT_FINALE_PAR_SEXE
      sf$statut[j_os] <- STATUT_ORDRE_FINALE_PAR_SEXE
    } else if (avec_marge) {
      sf$statut[sf$table == "ages" & sf$grandeur == "etat"] <- STATUT_ETAT_FINALE_AVANT_MARGE
      sf$statut[j_os] <- STATUT_ORDRE_FINALE_AVANT_MARGE
    }
    statuts <- rbind(statuts, sf)
  }
  if (avec_unique) {
    su <- STATUTS_UNIQUE_COHERENCE
    if (avec_marge) {
      su$statut[su$table == "ages" & su$grandeur == "etat"] <- STATUT_ETAT_UNIQUE_AVANT_MARGE
      j_su <- match(paste("ordre_segments", i_os), paste(su$table, su$grandeur))
      stopifnot(!anyNA(j_su))
      su$statut[j_su] <- STATUT_ORDRE_UNIQUE_AVANT_MARGE
    }
    statuts <- rbind(statuts, su)
  }
  if (avec_marge) {
    sa <- STATUTS_APRES_MARGE_COHERENCE
    if (marge_par_quantile(marge_tables$apres$marge$echelle[1L]))
      sa$statut <- variante_marge_quantile(sa$statut, "un \u00e9cart d\u00e9clar\u00e9 \u00e0 l'estimation (table/marge)",
                                           paste("la transformation de la table avant marge par un facteur calcul\u00e9 par",
                                                 "table (table/marge), et non une estimation"))
    statuts <- rbind(statuts, sa)
  }
  # Diagnostics existants sur les natures construite et reference seules
  # (valeurs inchangées par les natures finale et unique).
  hf_c <- coherence$nature %in% c("construite", "reference")
  hf_s <- synthese$nature %in% c("construite", "reference")
  hf_d <- detail$nature %in% c("construite", "reference")
  diagnostics <- list(tables_evaluees = 1L + length(tables), segments_evalues = sum(nature %in% c("construite", "reference")),
                      ages_plage = n_a,
                      croissance_en_defaut = sum(coherence$croissance_en_defaut[hf_c]),
                      differences_en_defaut = sum(coherence$differences_en_defaut[hf_c]),
                      ordres_segments_declares = length(ordre_variable),
                      ordre_segments_comparaisons = sum(synthese$etat[hf_s] == "produite"),
                      ordre_segments_sans_objet = sum(synthese$etat[hf_s] == "sans_objet"),
                      ordre_segments_en_defaut = sum(!detail$inegalite_verifiee[hf_d]),
                      regularite_differences_nulles = sum(regularite$etat == "differences_nulles"),
                      regularite_r_hors_domaine = sum(regularite$etat == "r_hors_domaine"))
  if (avec_finale)
    diagnostics <- c(diagnostics,
                     list(finale_segments_evalues = sum(nature == "finale"),
                          finale_ages_evalues = sum(ages_df$nature == "finale"),
                          finale_croissance_en_defaut = sum(coherence$croissance_en_defaut[coherence$nature == "finale"]),
                          finale_differences_en_defaut = sum(coherence$differences_en_defaut[coherence$nature == "finale"]),
                          finale_ordre_segments_en_defaut = sum(!detail$inegalite_verifiee[detail$nature == "finale"])))
  if (avec_unique)
    diagnostics <- c(diagnostics,
                     list(unique_segments_evalues = sum(nature == "unique"),
                          unique_ages_evalues = sum(ages_df$nature == "unique"),
                          unique_croissance_en_defaut = sum(coherence$croissance_en_defaut[coherence$nature == "unique"]),
                          unique_differences_en_defaut = sum(coherence$differences_en_defaut[coherence$nature == "unique"]),
                          unique_ordre_segments_en_defaut = sum(!detail$inegalite_verifiee[detail$nature == "unique"]),
                          unique_ordre_segments_sans_objet = sum(synthese$etat[synthese$nature == "unique"] == "sans_objet")))
  if (avec_marge)
    diagnostics <- c(diagnostics,
                     list(apres_marge_ordre_segments_en_defaut =
                            sum(!detail$inegalite_verifiee[detail$nature == "apres_marge"]),
                          apres_marge_inversions = inversions_marge,
                          apres_marge_defauts_leves = defauts_leves_marge,
                          apres_marge_ordre_segments_sans_objet =
                            sum(synthese$etat[synthese$nature == "apres_marge"] == "sans_objet")))

  list(parametres = list(tables_reference = names(tables), plage_ages = plage_ages, ordres = ordres,
                         ordre_variable = ordre_variable, ordre_superieur = ordre_superieur,
                         ordre_inferieur = ordre_inferieur, tables = tables_df,
                         reference_methode = REFERENCE_METHODE_COHERENCE_REGULARITE,
                         statuts = statuts),
       resultat = list(ages = ages_df, coherence = coherence, ordre_segments = detail,
                       ordre_segments_synthese = synthese, regularite = regularite),
       diagnostics = diagnostics,
       avertissements = avertissements_vides())
}

# --- étape `importance_exclusions` (#69) ----------------------------------------
#
# Spécification d'actuary-approfondi décidée (#69, commentaire 6663938080 ;
# M215 : Q1 (b), Q2 à Q5 (a)) ; avis de forme (0'') (M242) ; décisions du
# 06/11/2026 (#69, commentaire 6686457325 ; M255, M259). Notations : R lignes
# conservées, S ensemble de lignes exclues mesurables ; D_e,c = D_c(R u S) -
# D_c(R), E_e,c = E_c(R u S) - E_c(R) dans l'unité d'observation de la
# construction (unité contrat : E(S) par additivité ; unité tête : sur les
# seules têtes touchées) ; niveau A : cellules âge (x année si par_annee),
# population regroupée ; niveau B : cellules de la construction. Aucun
# verdict, aucun seuil ; des agrégats seulement, aucun vecteur par ligne.

# Classes des motifs (§ 2) : toujours mesurables ; clé de cellule rendue
# manquante (mesurable si la clé n'est pas une clé des cellules, non
# calculable `cle_segmentation_manquante` sinon) ; id_tete_manquant mesurable
# en unité contrat seulement ; contrat_duplique mesurable en unité tête
# seulement (décision du mainteneur du 06/11/2026, option (b) : non mesurable
# en unité contrat, raison contrat_duplique_unite_contrat) ; tout autre motif
# (motifs de tête compris) non mesurable (Q5 (a) pour age_aberrant et
# annee_naissance_incoherente).
MOTIFS_MESURABLES_IMPORTANCE <- c("id_contrat_manquant", "contrat_duplique")
CLES_MOTIFS_IMPORTANCE <- c(sexe_manquant = "sexe", sexe_hors_modalites = "sexe", segment_manquant = "segment")
# États des événements déclarés d'une ligne exclue (§ 1.2), unité la ligne.
ETATS_EVENEMENTS_EXCLUS <- c("evenement_dans_fenetre", "sans_evenement_dans_fenetre", "evenement_date_inconnue",
                             "cause_inconnue_sortie_dans_fenetre", "cause_et_sortie_inconnues")
# États des grandeurs de l'étape et leur libellé (trois familles : non
# demandée par le plan, non produite par cette version, non calculable).
ETATS_IMPORTANCE <- texte_moteur(data.frame(
  etat = c("produite", "non_demandee_par_le_plan", "non_produite_par_cette_version", "aucune_ligne_mesurable",
           "cle_segmentation_manquante", "tete_indeterminee_apres_reintegration", "aucun_attendu",
           "observe_sans_attendu", "sans_exposition_retenue", "cellule_sans_valeur_table", "taux_table_egal_un",
           "attendus_hors_plage", "contrat_duplique_unite_contrat", "ddl_non_etabli"),
  libelle = c("produite", "non demandée par le plan", "non produite par cette version",
              "non calculable : aucune_ligne_mesurable", "non calculable : cle_segmentation_manquante",
              "non calculable : tete_indeterminee_apres_reintegration", "non calculable : aucun_attendu",
              "non calculable : observe_sans_attendu", "non calculable : sans_exposition_retenue",
              "non calculable : cellule_sans_valeur_table", "non calculable : taux_table_egal_un",
              "non calculable : attendus_hors_plage", "non calculable : contrat_duplique_unite_contrat",
              "non calculable : ddl_non_etabli"),
  stringsAsFactors = FALSE))
# Statuts (E2.20) des grandeurs de l'étape, par table du résultat.
# Mention d'indépendance des unités (#159) sur les seules lignes de loi
# (bornes, rapport_variance), même règle que STATUTS_VALIDATION_PAR_ETAT_DE, par
# mention_independance() (#330). Un jeu par porteur de l'état de départ
# (jeux_par_etat_de(), R/brut.R ; #403, F403 (c)), lu par selon_etat_de()
# dans statuts_importance(), sur p$transition$etat_de.
STATUTS_IMPORTANCE_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) {
  l <- list(
    c("volumes", "lignes", paste("décompte exact ; identité lignes_recues = lignes_conservees + lignes_exclues",
                                 "vérifiée")),
    c("motifs", "lignes", paste("décompte exact ; une ligne compte sous chacun de ses motifs, seule la ligne total",
                                "est distincte ; mesurable : tous les motifs de la ligne sont mesurables au niveau",
                                "(parametres/classes_motifs) ; non calculable au niveau B : une clé de segmentation",
                                "employée manque ; non mesurable : événements déclarés comptés, exposition et SMR non",
                                "calculés")),
    c("evenements_declares", "lignes",
      paste("décompte exact des lignes exclues par état de leurs déclarations (unité : la ligne), événement dans la",
            "fenêtre si cause = état d'arrivée et début <= sortie < borne ; cause_inconnue_sortie_dans_fenetre est",
            "une borne, pas un nombre d'événements")),
    c("evenements_declares", "tetes",
      paste("décompte exact des têtes distinctes (id_tete non manquant) des lignes evenement_dans_fenetre, dont les",
            "têtes déjà porteuses d'un événement compté par la construction ; NA si id_tete n'est pas déclaré")),
    c("retraits", "evenements_exposition",
      paste("différence contrefactuelle D_c(R u S) - D_c(R), E_c(R u S) - E_c(R), même recette, convention et",
            "fenêtre que la construction, dans son unité d'observation (unité contrat : E(S) par additivité ;",
            "unité tête : têtes touchées seules) ; décomptes et jours exacts, E^c en arithmétique flottante (nulle",
            "si aucun jour retiré) ; par motif, les différences ne s'additionnent pas")),
    c("retraits", "tetes_indeterminees",
      paste("unité tête, garde de réintégration : têtes où un motif de tête apparaît sur R_t u S (segmentation de",
            "la construction), retirées entièrement des retraits ; une valeur manquante (naissance, sexe, sexe",
            "hors modalités, segment) ne rend pas une tête indéterminée : il faut deux valeurs valides distinctes ;",
            "lignes_indeterminees : lignes de S de ces têtes ; NA en unité contrat")),
    c("retraits", "niveaux",
      paste("niveau A : population regroupée, cellules âge (x année si par_annee) ; niveau B : cellules de la",
            "construction (segment, âge [, année])")),
    c("smr_comparateur_1", "smr",
      paste("D_e / A, A = somme sur les cellules à exposition retenue positive de E^c_e mu^_r, mu^_r = D_r / E^c_r",
            "(taux de Poisson des lignes conservées, comparateur estimé) ; niveau A : standardisé sur l'âge (et",
            "l'année si par_annee), pas sur le segment")),
    c("smr_comparateur_1", "bornes_exactes",
      paste("exact sous D_e ~ Poisson(theta A), A tenu pour fixe ; le comparateur est estimé : la couverture n'est",
            "pas garantie ; qgamma, approximation numérique ;",
            mention_independance("intervalle", etat_de = etat_de))),
    c("smr_comparateur_1", "bornes_asymptotiques",
      paste("asymptotique : normal sur l'échelle de log(SMR), variance 1 / D_e ; non défini à D_e = 0 ;",
            mention_independance("intervalle", etat_de = etat_de))),
    c("smr_comparateur_1", "rapport_variance",
      paste("somme E^c_e^2 mu^_r / E^c_r / A : estimation par substitution de Var(A^) / E(D_e) ; Var(A^) exacte sous",
            "Poisson à mu connu, E^c fixe ;", mention_independance("variance", "Var(A^)", etat_de = etat_de))),
    c("smr_comparateur_1", "sans_exposition_retenue",
      "cellules retirées sans exposition retenue (E^c_r = 0) : D_e et E^c_e restitués à part, hors du SMR"),
    c("smr_comparateur_2", "smr",
      paste("D_e / A, A = somme E^c_e mu~, mu~ = -ln(1 - q~) de la table de l'étape validation, sur sa plage_ages,",
            "appariement de l'étape validation, cellules à A > 0 ; O et A excluent les cellules hors plage",
            "(événements et E^c comptés à part) ; non calculable dès qu'une cellule retirée est sans valeur de table",
            "(cellule_sans_valeur_table), à q~ = 1 avec E^c > 0 (taux_table_egal_un) ou à q~ > 0 et E^c > 0",
            "d'attendu hors de la plage de calcul du moteur",
            sprintf("[%g, %g]", PLAGE_ATTENDUS[1L], PLAGE_ATTENDUS[2L]),
            "(attendus_hors_plage), priorité dans cet ordre ; aucun agrégat partiel, ces cellules et leurs",
            "événements restitués à part ; table par sexe au niveau A : contrefactuel propre sans les lignes",
            "sexe_manquant et sexe_hors_modalites (non calculables)")),
    c("smr_comparateur_2", "bornes",
      paste("relation independante : bornes exactes, exact sous D_e ~ Poisson(theta A), A connu (table, E^c",
            "tenue pour fixe), qgamma, approximation numérique ; bornes asymptotiques, asymptotique (normal sur",
            "l'échelle de log(SMR), variance 1 / D_e ; non défini à D_e = 0) ;",
            mention_independance("intervalle", etat_de = etat_de),
            "; relation ajustee_hors_outil : valeurs ponctuelles seules, bornes non produites (ddl_non_etabli)")),
    c("smr_comparateur_2", "conserves",
      paste("SMR des lignes conservées de l'étape validation (etapes/validation/resultat/statistiques, smr),",
            "côte à côte, sans rapport entre eux")))
  texte_moteur(data.frame(table = vapply(l, `[`, "", 1L), grandeur = vapply(l, `[`, "", 2L),
                          statut = vapply(l, `[`, "", 3L), stringsAsFactors = FALSE))
})

# Contrôle le paramètre de l'étape (valeur ; le nom est contrôlé par
# valider_plan()) : niveau, double nu, 0 < niveau <= 1 - 2^-52 (niveau_admis()), même code que `brut`.
controler_parametres_importance_exclusions <- function(niveau) {
  if (!niveau_admis(niveau))
    refuser("importance_exclusions", "niveau_invalide",
            formuler(paste("Le niveau de confiance doit \u00eatre un nombre (double) unique, sans attribut, fini,",
                           "strictement sup\u00e9rieur \u00e0 0 et au plus \u00e9gal \u00e0 1 \u2212 2\u207b\u2075\u00b2",
                           "(0,9999999999999998) : entre cette valeur et 1, (1 + niveau)/2 s'arrondit \u00e0 1 en double pr\u00e9cision",
                           "et, dans certaines \u00e9tapes, une borne d'intervalle ne serait plus celle du niveau d\u00e9clar\u00e9.")),
            list(niveau = niveau))
  invisible(TRUE)
}

# Classe de chaque motif (§ 2) dans la configuration : unité d'observation et
# clés des cellules du niveau (`cles` : character(0) au niveau A, segmentation
# de la construction au niveau B, "sexe" pour le comparateur 2 au niveau A
# avec une table par sexe). Rend "M" (mesurable), "cle" (non calculable,
# clé manquante) ou "N" (non mesurable), un par motif.
classe_motifs <- function(motifs, unite, cles) {
  cl <- rep("N", length(motifs))
  cl[motifs %in% MOTIFS_MESURABLES_IMPORTANCE] <- "M"
  if (identical(unite, "contrat")) cl[motifs == "id_tete_manquant"] <- "M"
  if (identical(unite, "contrat")) cl[motifs == "contrat_duplique"] <- "N"
  k <- motifs %in% names(CLES_MOTIFS_IMPORTANCE)
  cl[k] <- ifelse(CLES_MOTIFS_IMPORTANCE[motifs[k]] %in% cles, "cle", "M")
  cl
}

# Seule fonction de classement des lignes exclues (condition 1 du visa
# d'actuary) : une ligne est M si tous ses motifs sont M, sinon N si l'un
# d'eux est N, sinon cle. `lignes_exclues` : liste nommée motif -> numéros de
# ligne (resultat$lignes_exclues de `donnees`). Rend list(lignes (croissantes,
# distinctes), classe).
classer_lignes_exclues <- function(lignes_exclues, unite, cles) {
  rang <- match(classe_motifs(names(lignes_exclues), unite, cles), c("M", "cle", "N"))
  l <- unlist(lignes_exclues, use.names = FALSE)
  if (is.null(l)) l <- integer(0)
  r <- rep.int(rang, lengths(lignes_exclues))
  o <- order(l, -r, method = "radix")
  prem <- !duplicated(l[o])
  list(lignes = l[o][prem], classe = c("M", "cle", "N")[r[o][prem]])
}

# Clé de cellule (clés de segmentation, âge [, année]) de chaque ligne d'une
# table de cellules.
cle_cellules <- function(t, cles, par_annee)
  do.call(paste, c(unname(as.list(t[c(cles, "age", if (isTRUE(par_annee)) "annee")])), list(sep = "\r")))

# Table d'exposition des lignes `lignes` de l'entrée (numéros croissants),
# segmentée par `cles` : former_observations() puis calculer_exposition(),
# une seule implémentation de la fusion et de l'exposition (M242), sous la
# recette, la convention et l'hypothèse d'entrée validées de la construction
# (ctx$recette, ctx$conv : une seule source, #82 ; ctx$entree_entre_inventaires,
# NULL sous les lignes, #216). NULL sans ligne. Sans refus de la période
# sans exposition (refuser_vide = FALSE, #210) : un sous-ensemble de lignes
# exclues peut n'avoir aucune exposition dans la période. Lignes extraites par
# la méthode « [ » de la classe de l'entrée (M499 (a)) et contrôlées par
# controler_lignes_extraites() avant former_observations() (#320 ; outil
# de #322, point 4), sinon refus donnees_mal_formees de l'étape
# importance_exclusions.
exposition_lignes <- function(lignes, cles, ctx) {
  if (!length(lignes)) return(NULL)
  extraites <- ctx$donnees[lignes, , drop = FALSE]
  controler_lignes_extraites(ctx$donnees, extraites, lignes, ctx$roles, "importance_exclusions")
  ob <- former_observations(ctx$recette, extraites, lignes, ctx$roles, cles, ctx$p, ctx$donnees)
  if (!identical(ob$unite, ctx$unite))
    stop("exposition_lignes() : unité d'observation différente de la construction (erreur de programmation).",
         call. = FALSE)
  calculer_exposition(ob$observations, ctx$p, cles, ctx$recette, ctx$conv,
                      ctx$par_annee, ctx$entree_entre_inventaires, refuser_vide = FALSE)$resultat$exposition
}

# Événements et exposition retirés par l'ensemble S (numéros de lignes
# exclues mesurables), cellules segmentées par `cles` (niveau). Unité
# contrat : exposition de S seule (additivité), sans garde. Unité tête :
# têtes touchées T (id_tete des lignes de S), lignes conservées R_t de ces
# têtes ; garde de réintégration : evaluer_motifs() sur le sous-tableau R_t
# u S, lignes_tete = toutes ses lignes (indices relatifs), segmentation et
# porteur de l'état de départ (ctx$p$transition$etat_de, #380) de la
# construction, seuls ses motifs de tête lus (ses motifs de ligne, dont
# contrat_duplique, dépendent du jeu entier) ; une tête qui porte un motif de
# tête est indéterminée et sort entièrement, comme une tête dont une ligne est
# exclue par la règle tete_observee_apres_deces (#630 : ses lignes propres ne
# sont plus dans R_t, et la ligne relue de S, réintégrée seule, l'exposerait
# après son décès) ; puis deux passages, R_t u S et R_t, sur les têtes
# restantes. Lignes extraites par la méthode « [ » de la classe de l'entrée
# et contrôlées par controler_lignes_extraites() (#320 ; texte d'actuary,
# Q-A1) : sous l'unité tête, l'étape fait, pour chaque
# ensemble d'exclusions, jusqu'à trois extractions contrôlées : R_t u S (avant
# evaluer_motifs()), puis ses lignes hors têtes indéterminées, puis les lignes
# conservées (R) des têtes restantes (exposition_lignes(), aucune extraction
# pour un sous-ensemble vide) ; sous l'unité contrat, une seule : S. Ensembles
# parcourus par niveau (A puis B) puis, dans chaque niveau, chaque motif
# déclaré (ordre de lignes_exclues de l'étape donnees) puis le total ; puis,
# si le comparateur 2 est produit, les mêmes ensembles sous ses clés (A : clé
# de la table, B : segmentation), qui rappellent retrait() de la même façon ;
# un ensemble sans ligne mesurable n'extrait rien, et un même couple (S, clés)
# n'est calculé qu'une fois (cache de calculer_importance_exclusions(), commun
# aux deux parcours : le second n'extrait que pour un couple absent du cache). Le
# refus est celui de la première extraction fausse ; `attendu` vaut le nombre
# de lignes qu'elle demande, qui peut donc être inférieur à |S| comme à
# |R_t u S|. Invariants (erreur de programmation) : S n'a que des lignes M
# (classer_lignes_exclues()) ; D_e,c >= 0, jours >= 0 ; E^c_e,c = 0 si aucun
# jour retiré, > 0 sinon. Rend list(cellules (clés, age [, annee],
# evenements_retires, exposition_jours_retiree, exposition_centrale_retiree ;
# cellules à jours ou événements retirés non nuls), tetes_touchees,
# tetes_indeterminees, lignes_indeterminees).
retrait_contrefactuel <- function(S, cles, ctx) {
  cl <- classer_lignes_exclues(ctx$lignes_exclues, ctx$unite, cles)
  mesurables <- cl$lignes[cl$classe == "M"]
  if (!length(S) || !all(S %in% mesurables) || is.unsorted(S, strictly = TRUE))
    stop("retrait_contrefactuel() : S vide, non trié ou hors des lignes mesurables (erreur de programmation).",
         call. = FALSE)
  pa <- ctx$par_annee
  colonnes <- c(cles, "age", if (isTRUE(pa)) "annee")
  if (identical(ctx$unite, "contrat")) {
    t_rs <- exposition_lignes(S, cles, ctx); t_r <- NULL
    touchees <- indeterminees <- lignes_ind <- NA_integer_
  } else {
    idt <- ctx$id_tete
    tt <- unique(idt[S])
    r_t <- ctx$R[idt[ctx$R] %in% tt]
    L <- sort(c(r_t, S))
    # Aucune ligne N (ni cle) n'entre dans lignes_tete (condition 1 du visa).
    if (any(L %in% cl$lignes[cl$classe != "M"]))
      stop("retrait_contrefactuel() : ligne non mesurable dans lignes_tete (erreur de programmation).", call. = FALSE)
    extraites <- ctx$donnees[L, , drop = FALSE]
    controler_lignes_extraites(ctx$donnees, extraites, L, ctx$roles, "importance_exclusions")
    ev <- evaluer_motifs(extraites, ctx$roles, ctx$p$debut, ctx$p$fin, ctx$p$borne,
                         ctx$segmentation, ctx$p$transition$etat_de, lignes_tete = seq_along(L))
    ti <- unique(idt[L[unique(unlist(ev$motifs[MOTIFS_TETE], use.names = FALSE))]])
    ti <- union(ti, intersect(tt, idt[ctx$lignes_exclues[["tete_observee_apres_deces"]]]))
    garde <- !(idt[L] %in% ti)
    t_rs <- exposition_lignes(L[garde], cles, ctx)
    t_r <- exposition_lignes(L[garde & L %in% ctx$R], cles, ctx)
    touchees <- length(tt); indeterminees <- length(ti); lignes_ind <- sum(idt[S] %in% ti)
  }
  if (is.null(t_rs))
    return(list(cellules = retrait_vide(ctx, cles), tetes_touchees = touchees, tetes_indeterminees = indeterminees,
                lignes_indeterminees = lignes_ind))
  De <- t_rs$evenements; Je <- t_rs$exposition_jours; Ee <- t_rs$exposition_centrale
  if (!is.null(t_r)) {
    k_rs <- cle_cellules(t_rs, cles, pa); k_r <- cle_cellules(t_r, cles, pa)
    k <- match(k_rs, k_r)
    absentes <- !(k_r %in% k_rs) & (t_r$evenements > 0L | t_r$exposition_jours > 0)
    if (any(absentes))
      stop("retrait_contrefactuel() : cellule de R absente de R u S (erreur de programmation).", call. = FALSE)
    a <- !is.na(k)
    De[a] <- De[a] - t_r$evenements[k[a]]
    Je[a] <- Je[a] - t_r$exposition_jours[k[a]]
    Ee[a] <- Ee[a] - t_r$exposition_centrale[k[a]]
  }
  if (any(De < 0L) || any(Je < 0))
    stop("retrait_contrefactuel() : événements ou jours retirés négatifs (erreur de programmation).", call. = FALSE)
  Ee[Je == 0] <- 0
  # Garde G2 (#360) : sous la recette en lignes, seule admise ici, les dates
  # sont entières et bornées, le total de l'exposition centrale retirée est
  # fini et majoré par LIMITE_SOMMES_DOUBLE (isTRUE() : une somme NaN lève
  # aussi cette erreur, et non « missing value where TRUE/FALSE needed »).
  if (!isTRUE(sum(Ee) <= LIMITE_SOMMES_DOUBLE))
    stop("retrait_contrefactuel() : exposition centrale retirée hors de la plage de calcul (erreur de programmation).",
         call. = FALSE)
  if (any(Je > 0 & !(Ee > 0)))
    stop("retrait_contrefactuel() : exposition centrale retirée non positive avec des jours retirés (erreur de programmation).",
         call. = FALSE)
  garder <- De > 0L | Je > 0
  cel <- t_rs[garder, colonnes, drop = FALSE]
  rownames(cel) <- NULL
  cel$evenements_retires <- De[garder]
  cel$exposition_jours_retiree <- Je[garder]
  cel$exposition_centrale_retiree <- Ee[garder]
  list(cellules = cel, tetes_touchees = touchees, tetes_indeterminees = indeterminees,
       lignes_indeterminees = lignes_ind)
}

# Cellules des lignes conservées au niveau A : table d'exposition de la
# construction sommée sur les segments, par âge (et année), dans l'ordre
# (âge [, année]).
cellules_regroupees <- function(exposition, par_annee) {
  k <- cle_cellules(exposition, character(0), par_annee)
  u <- unique(k)
  g <- match(k, u)
  prem <- exposition[!duplicated(g), c("age", if (isTRUE(par_annee)) "annee"), drop = FALSE]
  s <- rowsum(cbind(as.numeric(exposition$evenements), exposition$exposition_jours, exposition$exposition_centrale),
              g, reorder = TRUE)
  t <- prem
  t$evenements <- as.integer(s[, 1L]); t$exposition_jours <- s[, 2L]; t$exposition_centrale <- s[, 3L]
  o <- if (isTRUE(par_annee)) order(t$age, t$annee, method = "radix") else order(t$age, method = "radix")
  t <- t[o, , drop = FALSE]
  rownames(t) <- NULL
  t
}

# Comparateur 1 (§ 1.4) : taux bruts de Poisson des lignes conservées,
# mu^_r,c = D_r,c / E^c_r,c (taux_poisson(), module brut), cellule par
# cellule. `ret` : cellules retirées ; `conservees` : cellules des lignes
# conservées au même niveau. Rend list(cellules (ret complétée :
# evenements_conserves, exposition_centrale_conservee, taux_conserves,
# attendus_comparateur_1, etat_cellule), ligne (valeurs du SMR ; état
# sans_exposition_retenue si aucune cellule retirée n'a d'exposition
# retenue)).
smr_comparateur_1 <- function(ret, conservees, cles, par_annee, niveau) {
  k <- match(cle_cellules(ret, cles, par_annee), cle_cellules(conservees, cles, par_annee))
  mu_r <- taux_poisson(conservees$evenements, conservees$exposition_centrale, niveau)$taux
  Er <- numeric(nrow(ret)); Dr <- integer(nrow(ret)); mu <- rep(NA_real_, nrow(ret))
  a <- !is.na(k)
  Er[a] <- conservees$exposition_centrale[k[a]]; Dr[a] <- conservees$evenements[k[a]]
  ok <- Er > 0
  mu[ok] <- mu_r[k[ok]]
  att <- rep(NA_real_, nrow(ret)); att[ok] <- ret$exposition_centrale_retiree[ok] * mu[ok]
  ret$evenements_conserves <- Dr
  ret$exposition_centrale_conservee <- Er
  ret$taux_conserves <- mu
  ret$attendus_comparateur_1 <- att
  # character même sans cellule (#177) : ifelse() rend logical(0) sur ok vide.
  etat_cel <- rep("sans_exposition_retenue", nrow(ret)); etat_cel[ok] <- "produite"
  ret$etat_cellule <- etat_cel
  O <- sum(as.numeric(ret$evenements_retires[ok])); A <- sum(att[ok])
  rv <- if (is.finite(A) && A > 0) sum(ret$exposition_centrale_retiree[ok]^2 * mu[ok] / Er[ok]) / A else NA_real_
  # Garde G1 (#360) : sous la recette en lignes, seule admise ici (dates
  # entières et bornées), E <= 2^52 jours, E^c >= 1/366 par cellule exposée et
  # D <= 2^31 : attendus et rapport de variance finis, le rapport inférieur à
  # 4e79 (majoration exacte ; spécification d'actuary-approfondi de #360).
  if (!is.finite(A) || (A > 0 && !is.finite(rv)))
    stop("smr_comparateur_1() : attendus ou rapport de variance non finis (erreur de programmation).", call. = FALSE)
  tp <- taux_poisson(O, A, niveau)
  # Sommes d'événements rangées en integer (#199) : gardes défensives ; sous la
  # forme fenêtres, seule admise ici, le total est majoré par le nombre de lignes
  # (voir total_evenements_retires()).
  list(cellules = ret,
       ligne = list(observes = denombrement_entier(O, "importance_exclusions", "smr_comparateur_1/observes"),
                    attendus = A, smr = tp$taux, borne_inf_exacte = tp$borne_inf_exacte,
                    borne_sup_exacte = tp$borne_sup_exacte, borne_inf_asymptotique = tp$borne_inf_asymptotique,
                    borne_sup_asymptotique = tp$borne_sup_asymptotique,
                    rapport_variance = rv,
                    cellules_sans_exposition_retenue = sum(!ok),
                    evenements_sans_exposition_retenue = denombrement_entier(
                      sum(as.numeric(ret$evenements_retires[!ok])), "importance_exclusions",
                      "smr_comparateur_1/evenements_sans_exposition_retenue"),
                    exposition_centrale_sans_exposition_retenue = sum(ret$exposition_centrale_retiree[!ok]),
                    etat = if (nrow(ret) && !any(ok)) "sans_exposition_retenue"
                           else switch(tp$etat, defini = "produite", exposition_nulle = "aucun_attendu",
                                       evenement_sans_exposition = "observe_sans_attendu")))
}

# Comparateur 2 (§ 1.4 ; M242, M255) : table de l'étape validation sur sa
# plage_ages, même appariement (apparier_table(), sans refus des cellules
# sans valeur) et mêmes attendus (attendus_cellules()) ; O et A sur les
# cellules à A > 0 ; cellules hors plage exclues de O et A, restituées à
# part ; relation ajustee_hors_outil : bornes non produites. Tout ou rien
# (avis d'actuary, C2 ; étendu à attendus_hors_plage par l'avis
# d'actuary-approfondi de la revue finale de B37, #360) : une cellule retirée
# sans valeur de table (sexe absent), à q~ = 1 avec E^c > 0, ou exposée à
# q~ > 0 d'attendu E^c mu~ hors de PLAGE_ATTENDUS rend l'étape non calculable
# (O, A, SMR et bornes NA, aucun agrégat partiel) ; ces cellules sont écartées
# avant attendus_cellules(), qui ne lève ici ni taux_table_egal_un ni
# attendus_hors_plage. Ordre des états : cellule_sans_valeur_table, puis
# taux_table_egal_un, puis attendus_hors_plage, puis les états de
# taux_poisson(). Les décomptes des trois cas sont toujours restitués.
smr_comparateur_2 <- function(ret, cles, par_annee, table, plage_ages, cle_table, relation_table, niveau) {
  sans_valeur <- un <- hors_att <- 0L
  ev_sans_valeur <- ev_un <- ev_hors_att <- ev_sans_attendu <- ev_hors <- e_hors <- 0
  O <- 0; A <- 0
  if (nrow(ret)) {
    ex <- ret[c(cles, "age", if (isTRUE(par_annee)) "annee")]
    ex$exposition_centrale <- ret$exposition_centrale_retiree
    ex$evenements <- ret$evenements_retires
    ap <- apparier_table(ex, cles, par_annee, table, plage_ages, cle_table, "validation", refuser_sans_valeur = FALSE)
    c_ <- ap$cellules
    sv <- is.na(c_$qx_table)
    rempli <- c_$exposition_centrale > 0 | c_$evenements > 0L
    sans_valeur <- sum(sv & rempli); ev_sans_valeur <- sum(as.numeric(c_$evenements[sv]))
    q1 <- !sv & c_$qx_table == 1 & c_$exposition_centrale > 0
    un <- sum(q1); ev_un <- sum(as.numeric(c_$evenements[q1]))
    s <- !sv & !q1
    hp <- logical(nrow(c_))
    hp[s] <- hors_plage_attendus(c_$exposition_centrale[s], c_$qx_table[s])
    hors_att <- sum(hp); ev_hors_att <- sum(as.numeric(c_$evenements[hp]))
    g <- s & !hp
    at <- attendus_cellules(c_$exposition_centrale[g], c_$evenements[g], c_$qx_table[g], cle_table, "validation")
    r <- at$etat == "retenue"
    O <- sum(as.numeric(c_$evenements[g][r])); A <- sum(at$attendus[r])
    ev_sans_attendu <- sum(as.numeric(c_$evenements[g][at$etat %in% c("evenement_sans_exposition",
                                                                    "evenement_sous_taux_nul")]))
    ev_hors <- ap$hors_plage$evenements; e_hors <- ap$hors_plage$exposition
  }
  tp <- taux_poisson(O, A, niveau)
  # Bornes produites sous independante seule ; jamais appelée sous
  # positionnee (comparateur 2 non produit, Q6 ; F5).
  ind <- switch(relation_table, independante = TRUE, ajustee_hors_outil = FALSE,
                stop("smr_comparateur_2() : relation sans comparateur 2 (erreur de programmation).", call. = FALSE))
  etat <- if (sans_valeur > 0L) "cellule_sans_valeur_table"
          else if (un > 0L) "taux_table_egal_un"
          else if (hors_att > 0L) "attendus_hors_plage"
          else switch(tp$etat, defini = "produite", exposition_nulle = "aucun_attendu",
                      evenement_sans_exposition = "observe_sans_attendu")
  nc <- etat %in% c("cellule_sans_valeur_table", "taux_table_egal_un", "attendus_hors_plage")
  b <- function(v) if (ind && !nc) v else NA_real_
  # Sommes d'événements rangées en integer (#199) : gardes défensives ; sous la
  # forme fenêtres, seule admise ici, le total est majoré par le nombre de lignes
  # (voir total_evenements_retires()) ; calculs et états en double ci-dessus.
  ent <- function(v, g) denombrement_entier(v, "importance_exclusions", paste0("smr_comparateur_2/", g))
  list(observes = ent(if (nc) NA_real_ else O, "observes"), attendus = if (nc) NA_real_ else A,
       smr = if (nc) NA_real_ else tp$taux,
       borne_inf_exacte = b(tp$borne_inf_exacte), borne_sup_exacte = b(tp$borne_sup_exacte),
       borne_inf_asymptotique = b(tp$borne_inf_asymptotique), borne_sup_asymptotique = b(tp$borne_sup_asymptotique),
       cellules_sans_valeur_table = sans_valeur,
       evenements_sans_valeur_table = ent(ev_sans_valeur, "evenements_sans_valeur_table"),
       cellules_taux_table_egal_un = un, evenements_taux_table_egal_un = ent(ev_un, "evenements_taux_table_egal_un"),
       cellules_attendus_hors_plage = hors_att,
       evenements_attendus_hors_plage = ent(ev_hors_att, "evenements_attendus_hors_plage"),
       evenements_sans_attendu = ent(ev_sans_attendu, "evenements_sans_attendu"),
       evenements_hors_plage = ent(ev_hors, "evenements_hors_plage"),
       exposition_centrale_hors_plage = e_hors, etat = etat,
       etat_intervalle = if (!identical(etat, "produite")) etat else if (ind) "produite" else "ddl_non_etabli")
}

# État des déclarations de chaque ligne `lignes` (§ 1.2) : cause connue (dans
# MODALITES_CAUSE) ou non, sortie datée ou non, dans la fenêtre [début,
# borne) ou non ; `cible` : état d'arrivée de la transition. Colonnes lues sans
# dispatch (#255, #320 ; spécification d'actuary, Q1 de #322) : lire_champ()
# (aucun « [[ » : un nom de colonne d'encodage « bytes » ne lève pas), puis
# libellés d'un facteur par libelles_facteur(), valeurs d'une chaîne ou d'une
# Date (exactement Date, type_conforme()) par .subset() ; égal au bit près à
# l'ancienne lecture par « [[ » et « [ » sur un facteur nu, une chaîne ou une
# Date.
etats_evenements_exclus <- function(donnees, roles, lignes, debut, borne, cible) {
  v <- lire_champ(donnees, roles[["cause_sortie"]])
  cause <- if (a_classe(v, "factor")) libelles_facteur(v, lignes) else .subset(v, lignes)
  sor <- as.numeric(.subset(lire_champ(donnees, roles[["date_sortie"]]), lignes))
  connue <- !is.na(cause) & cause %in% MODALITES_CAUSE
  datee <- !is.na(sor)
  dans <- datee & sor >= debut & sor < borne
  etat <- rep("sans_evenement_dans_fenetre", length(lignes))
  etat[connue & cause == cible & dans] <- "evenement_dans_fenetre"
  etat[connue & cause == cible & !datee] <- "evenement_date_inconnue"
  etat[!connue & dans] <- "cause_inconnue_sortie_dans_fenetre"
  etat[!connue & !datee] <- "cause_et_sortie_inconnues"
  etat
}

# Ligne d'une table de résultat : data.frame d'une ligne (ensemble, niveau,
# valeurs de la liste v).
ligne_resultat <- function(ensemble, niveau, v)
  data.frame(c(list(ensemble = ensemble, niveau = niveau), v), stringsAsFactors = FALSE)

# Étape `importance_exclusions` du plan (#69).
#   donnees, roles     : entrée de construire_table() (data.frame reçu) ;
#   etape_donnees      : etapes$donnees (parametres, resultat) ;
#   etape_exposition   : etapes$exposition (parametres, resultat) ;
#   etape_validation   : etapes$validation, ou NULL si `validation` n'est pas
#                        au plan (comparateur 2 non demandé) ; sous les
#                        relations positionnee et lissee, comparateur 2 non
#                        produit (M289 ; M415, point H, #224) ;
#   table              : objet table_reference de l'étape validation, ou NULL
#                        (validation absente, ou relation lissee : aucune
#                        table de référence) ;
#   p                  : valeurs validées de la transition, de la période et
#                        du délai (valeurs_parametres_donnees()), dont
#                        p$periode et p$delai_declaration (#182), et
#                        p$transition$etat_de, qui choisit le jeu de statuts
#                        (#403, F403 (d)) ;
#   segmentation       : champ du plan ;
#   recette, conv      : recette et convention validées (deduire_recette(),
#                        resoudre_convention()), celles de l'étape exposition
#                        et de la fiche : les expositions contrefactuelles
#                        (exposition_lignes()) les emploient telles quelles, avec
#                        l'hypothèse d'entrée des paramètres d'etape_exposition
#                        (NULL sous les lignes ; #216) ;
#   niveau             : paramètre de l'étape.
# Aucun contrôle (#82) : construire_table() a validé la segmentation et le
# niveau (valider_plan()) avant toute étape.
# Rend list(parametres, resultat (volumes, motifs, evenements_declares,
# retraits, cellules_niveau_a, cellules_niveau_b, smr_comparateur_1,
# smr_comparateur_2), diagnostics, avertissements). Aucun vecteur par ligne.
calculer_importance_exclusions <- function(donnees, roles, etape_donnees, etape_exposition, etape_validation, table,
                                           p, recette, conv, segmentation, niveau) {
  # Table NULL si et seulement si l'étape validation est absente ou sous la
  # relation lissee (aucune table de référence ; switch sur le nom, #224).
  # Relation illisible (étape mal formée) : chaîne vide, erreur de
  # programmation par défaut du switch.
  sans_table <- is.null(etape_validation) || {
    rel <- etape_validation$parametres$relation_table
    switch(if (chaine_unique(rel)) rel else "", independante = , ajustee_hors_outil = , positionnee = FALSE,
           lissee = TRUE,
           stop("calculer_importance_exclusions() : relation inconnue (erreur de programmation).", call. = FALSE))
  }
  if (sans_table != is.null(table))
    stop("calculer_importance_exclusions() : étape validation et table incohérentes (erreur de programmation).",
         call. = FALSE)
  # Contrefactuel par lignes et fusion par tête : étape admise sans condition
  # par la ligne de matrice de la recette, et seam « fenêtres » ; le refus
  # utilisateur est levé en amont par controler_matrice_recette()
  # (importance_exclusions_agregats). Propriétés de la recette, jamais son
  # nom (ADR 0016, points 4.4 et 4.6).
  m <- recette$matrice
  ligne <- m[m$etape == "importance_exclusions" & is.na(m$estimateur), , drop = FALSE]
  if (nrow(ligne) != 1L || !identical(ligne$admis, "oui"))
    stop("calculer_importance_exclusions() : étape non admise par la matrice de la recette (erreur de programmation).",
         call. = FALSE)
  if (!identical(recette$seam, "fenetres"))
    stop("calculer_importance_exclusions() : recette sans fenêtres (erreur de programmation).", call. = FALSE)
  rd <- etape_donnees$resultat
  pe <- etape_exposition$parametres
  unite <- rd$unite_observation
  le <- rd$lignes_exclues
  n <- .row_names_info(donnees, 2L)
  if (!identical(as.numeric(n), as.numeric(length(rd$numeros_conserves) + rd$nombre_lignes_exclues)))
    stop("calculer_importance_exclusions() : lignes reçues différentes de conservées + exclues (erreur de programmation).",
         call. = FALSE)
  par_annee <- pe$par_annee
  expo <- etape_exposition$resultat$exposition
  ctx <- list(donnees = donnees, roles = roles, p = p,
              recette = recette, conv = conv, par_annee = par_annee,
              entree_entre_inventaires = pe$entree_entre_inventaires,
              unite = unite, segmentation = segmentation, lignes_exclues = le, R = rd$numeros_conserves,
              id_tete = lire_sans_vide(donnees, roles, "id_tete"),
              prototype = expo[0L, c(segmentation, "age", if (isTRUE(par_annee)) "annee"), drop = FALSE])
  # Ensembles : chaque motif déclaré (S_k), puis le total (lignes distinctes).
  ens <- c(names(le), "total")
  lignes_ens <- c(le, list(total = sort(unique(c(integer(0), unlist(le, use.names = FALSE))))))
  niveaux <- list(A = character(0), B = segmentation)
  classes <- lapply(niveaux, function(cl) classer_lignes_exclues(le, unite, cl))
  de_classe <- function(lig, cl, k) lig[lig %in% cl$lignes[cl$classe == k]]
  cache <- list()
  # Motif déclaré sans ligne (ou aucune exclusion : total vide ; avis
  # d'actuary, C1) : retrait nul, sans calcul contrefactuel (têtes 0 en unité
  # tête, NA en unité contrat).
  zero <- if (identical(unite, "tete")) 0L else NA_integer_
  retrait <- function(S, cles) {
    if (!length(S))
      return(list(cellules = retrait_vide(ctx, cles), tetes_touchees = zero, tetes_indeterminees = zero,
                  lignes_indeterminees = zero))
    for (e in cache) if (identical(e$cles, cles) && identical(e$S, S)) return(e$r)
    r <- retrait_contrefactuel(S, cles, ctx)
    cache[[length(cache) + 1L]] <<- list(cles = cles, S = S, r = r)
    r
  }

  # État initial d'un ensemble de lignes `lig` (S : ses lignes M) : produite
  # si S est non vide ou si l'ensemble n'a aucune ligne (retrait nul) ;
  # sinon cle_segmentation_manquante si une ligne est cle,
  # contrat_duplique_unite_contrat pour ce motif en unité contrat, sinon
  # aucune_ligne_mesurable (lignes toutes non mesurables).
  etat_ensemble <- function(ensemble, lig, S, n_cle)
    if (length(S) || !length(lig)) "produite" else if (n_cle) "cle_segmentation_manquante"
    else if (identical(unite, "contrat") && identical(ensemble, "contrat_duplique")) "contrat_duplique_unite_contrat"
    else "aucune_ligne_mesurable"
  indeterminee <- function(r) identical(unite, "tete") && r$tetes_touchees > 0L &&
    r$tetes_indeterminees == r$tetes_touchees

  # 1.1 Volumes et lignes par classe.
  volumes <- data.frame(lignes_recues = n, lignes_conservees = length(rd$numeros_conserves),
                        lignes_exclues = rd$nombre_lignes_exclues)
  motifs <- do.call(rbind, lapply(seq_along(ens), function(i) {
    lig <- lignes_ens[[i]]
    data.frame(ensemble = ens[i], lignes = length(lig),
               lignes_mesurables_niveau_a = length(de_classe(lig, classes$A, "M")),
               lignes_mesurables_niveau_b = length(de_classe(lig, classes$B, "M")),
               lignes_non_calculables_niveau_b = length(de_classe(lig, classes$B, "cle")),
               lignes_non_mesurables = length(de_classe(lig, classes$A, "N")), stringsAsFactors = FALSE)
  }))

  # 1.2 Événements déclarés sur les lignes exclues.
  tout <- lignes_ens$total
  etat_l <- etats_evenements_exclus(donnees, roles, tout, p$debut, p$borne, p$transition$arrivee)
  obs <- rd$observations
  ofin <- as.numeric(obs$fin)
  compte <- obs$cause == p$transition$arrivee & !is.na(ofin) & ofin >= p$debut & ofin < p$borne
  id_obs <- if (identical(unite, "tete")) obs$unite else obs$id_tete
  tetes_comptees <- unique(id_obs[compte])
  evenements <- do.call(rbind, lapply(seq_along(ens), function(i) {
    m <- match(lignes_ens[[i]], tout)
    e <- etat_l[m]
    d <- data.frame(ensemble = ens[i], lignes = length(m), stringsAsFactors = FALSE)
    for (s in ETATS_EVENEMENTS_EXCLUS) d[[s]] <- sum(e == s)
    ids <- if (is.null(ctx$id_tete)) NULL else ctx$id_tete[lignes_ens[[i]][e == "evenement_dans_fenetre"]]
    u <- unique(ids[!is.na(ids)])
    d$tetes_evenement_dans_fenetre <- if (is.null(ids)) NA_integer_ else length(u)
    d$tetes_deja_porteuses <- if (is.null(ids)) NA_integer_ else sum(u %in% tetes_comptees)
    d$lignes_evenement_sans_identifiant_tete <- if (is.null(ids)) NA_integer_ else sum(is.na(ids))
    d
  }))

  # 1.3 et 1.4 Retraits (niveaux A et B) et comparateur 1.
  conservees <- list(A = cellules_regroupees(expo, par_annee), B = expo)
  retraits <- list(); cellules <- list(A = list(), B = list()); smr1 <- list()
  for (nv in names(niveaux)) for (i in seq_along(ens)) {
    lig <- lignes_ens[[i]]
    S <- de_classe(lig, classes[[nv]], "M")
    n_cle <- length(de_classe(lig, classes[[nv]], "cle"))
    v <- list(lignes_mesurables = length(S), lignes_non_calculables = n_cle, tetes_touchees = NA_integer_,
              tetes_indeterminees = NA_integer_, lignes_indeterminees = NA_integer_, evenements_retires = NA_integer_,
              exposition_jours_retiree = NA_real_, exposition_centrale_retiree = NA_real_)
    etat <- etat_ensemble(ens[i], lig, S, n_cle)
    if (identical(etat, "produite")) {
      r <- retrait(S, niveaux[[nv]])
      v$tetes_touchees <- r$tetes_touchees; v$tetes_indeterminees <- r$tetes_indeterminees
      v$lignes_indeterminees <- r$lignes_indeterminees
      if (indeterminee(r)) {
        etat <- "tete_indeterminee_apres_reintegration"
      } else {
        v$evenements_retires <- total_evenements_retires(r$cellules$evenements_retires, ens[i], nv)  # integer (#174)
        v$exposition_jours_retiree <- sum(r$cellules$exposition_jours_retiree)
        v$exposition_centrale_retiree <- sum(r$cellules$exposition_centrale_retiree)
        s1 <- smr_comparateur_1(r$cellules, conservees[[nv]], niveaux[[nv]], par_annee, niveau)
        cel <- s1$cellules
        if (nrow(cel)) cellules[[nv]][[length(cellules[[nv]]) + 1L]] <- cbind(ensemble = rep(ens[i], nrow(cel)), cel,
                                                                               stringsAsFactors = FALSE)
        smr1[[length(smr1) + 1L]] <- ligne_resultat(ens[i], nv, s1$ligne)
      }
    }
    v$etat <- etat
    retraits[[length(retraits) + 1L]] <- ligne_resultat(ens[i], nv, v)
    if (!identical(etat, "produite"))
      smr1[[length(smr1) + 1L]] <- ligne_resultat(ens[i], nv, list(
        observes = NA_integer_, attendus = NA_real_, smr = NA_real_, borne_inf_exacte = NA_real_,
        borne_sup_exacte = NA_real_, borne_inf_asymptotique = NA_real_, borne_sup_asymptotique = NA_real_,
        rapport_variance = NA_real_, cellules_sans_exposition_retenue = NA_integer_,
        evenements_sans_exposition_retenue = NA_integer_, exposition_centrale_sans_exposition_retenue = NA_real_,
        etat = etat))
  }
  retraits <- do.call(rbind, retraits)
  smr1 <- do.call(rbind, smr1)
  # Ordre des lignes de smr_comparateur_1 : celui de retraits.
  smr1 <- smr1[match(paste(retraits$niveau, retraits$ensemble), paste(smr1$niveau, smr1$ensemble)), , drop = FALSE]
  rownames(smr1) <- NULL
  modele <- function(nv) {
    cel <- smr_comparateur_1(retrait_vide(ctx, niveaux[[nv]]), conservees[[nv]], niveaux[[nv]], par_annee,
                             niveau)$cellules
    cbind(ensemble = character(0), cel, stringsAsFactors = FALSE)
  }
  cellules <- lapply(stats::setNames(names(niveaux), names(niveaux)), function(nv) {
    t <- if (length(cellules[[nv]])) do.call(rbind, cellules[[nv]]) else modele(nv)
    rownames(t) <- NULL
    t
  })

  # Comparateur 2 : si et seulement si `validation` est au plan (M242), hors
  # relations positionnee (#167, Q6 ; F5) et lissee (M415, point H ; #224) :
  # la table de l'étape validation y est estimée sur les lignes conservées,
  # le comparateur 2 n'est pas produit (état non_produite_par_cette_version,
  # en attendant le comparateur 3).
  etat_c2 <- if (is.null(etape_validation)) "non_demandee_par_le_plan"
             else switch(etape_validation$parametres$relation_table, independante = , ajustee_hors_outil = "produite",
                         positionnee = , lissee = "non_produite_par_cette_version",
                         stop("calculer_importance_exclusions() : relation inconnue (erreur de programmation).",
                              call. = FALSE))
  smr2 <- NULL
  if (identical(etat_c2, "produite")) {
    pv <- etape_validation$parametres
    st <- etape_validation$resultat$statistiques
    val <- function(g) st$valeur[match(paste("smr", g, sep = "/"), paste(st$statistique, st$grandeur, sep = "/"))]
    # Clés des cellules du comparateur 2 : niveau A sans clé (table ensemble)
    # ou par sexe (table par sexe : contrefactuel propre S(2), M255) ;
    # niveau B, segmentation de la construction.
    cles2 <- list(A = if (identical(unique(table$sexe), "ensemble")) character(0) else "sexe", B = segmentation)
    smr2 <- do.call(rbind, lapply(names(cles2), function(nv) do.call(rbind, lapply(seq_along(ens), function(i) {
      cl2 <- classer_lignes_exclues(le, unite, cles2[[nv]])
      S <- de_classe(lignes_ens[[i]], cl2, "M")
      n_cle <- length(de_classe(lignes_ens[[i]], cl2, "cle"))
      etat <- etat_ensemble(ens[i], lignes_ens[[i]], S, n_cle)
      v <- NULL
      if (identical(etat, "produite")) {
        r <- retrait(S, cles2[[nv]])
        if (indeterminee(r))
          etat <- "tete_indeterminee_apres_reintegration"
        else v <- smr_comparateur_2(r$cellules, cles2[[nv]], par_annee, table, pv$plage_ages, pv$table_reference,
                                    pv$relation_table, niveau)
      }
      if (is.null(v))
        v <- list(observes = NA_integer_, attendus = NA_real_, smr = NA_real_, borne_inf_exacte = NA_real_,
                  borne_sup_exacte = NA_real_, borne_inf_asymptotique = NA_real_, borne_sup_asymptotique = NA_real_,
                  cellules_sans_valeur_table = NA_integer_, evenements_sans_valeur_table = NA_integer_,
                  cellules_taux_table_egal_un = NA_integer_, evenements_taux_table_egal_un = NA_integer_,
                  cellules_attendus_hors_plage = NA_integer_, evenements_attendus_hors_plage = NA_integer_,
                  evenements_sans_attendu = NA_integer_, evenements_hors_plage = NA_integer_,
                  exposition_centrale_hors_plage = NA_real_, etat = etat, etat_intervalle = etat)
      ligne_resultat(ens[i], nv, c(list(lignes_mesurables = length(S), lignes_non_calculables = n_cle), v,
                                   list(observes_conserves = denombrement_entier(
                                          val("observes"), "importance_exclusions",
                                          "smr_comparateur_2/observes_conserves"),
                                        attendus_conserves = val("attendus"),
                                        smr_conserves = val("smr"))))
    }))))
    rownames(smr2) <- NULL
  }

  comparateurs <- texte_moteur(data.frame(
    comparateur = 1:3,
    definition = c("taux bruts de Poisson des lignes conservées, mu^_r = D_r / E^c_r, cellule par cellule",
                   "table de référence de l'étape validation (etapes/validation/parametres : table_reference, plage_ages, relation_table)",
                   "table construite"),
    etat = c("produite", etat_c2, "non_produite_par_cette_version"),
    stringsAsFactors = FALSE))
  comparateurs$libelle <- ETATS_IMPORTANCE$libelle[match(comparateurs$etat, ETATS_IMPORTANCE$etat)]
  classes_motifs <- data.frame(motif = names(le), classe_niveau_a = classe_motifs(names(le), unite, character(0)),
                               classe_niveau_b = classe_motifs(names(le), unite, segmentation),
                               stringsAsFactors = FALSE)
  list(parametres = list(niveau = niveau, unite_observation = unite, segmentation = segmentation,
                         par_annee = par_annee, classes_motifs = classes_motifs, comparateurs = comparateurs,
                         etats = ETATS_IMPORTANCE,
                         statuts = statuts_importance(p$transition$etat_de, unite, le)),
       resultat = list(volumes = volumes, motifs = motifs, evenements_declares = evenements, retraits = retraits,
                       cellules_niveau_a = cellules$A, cellules_niveau_b = cellules$B, smr_comparateur_1 = smr1,
                       smr_comparateur_2 = smr2),
       diagnostics = list(calculs_contrefactuels = length(cache)),
       avertissements = avertissements_vides())
}

# Statuts de l'étape : ceux de la transition, la ligne retraits/tetes_
# indeterminees complétée si l'unité d'observation est la tête (décompte NA en
# unité contrat) et si la règle d'exclusion tete_observee_apres_deces écarte au
# moins une ligne (#630 ; garde de retrait_contrefactuel()).
statuts_importance <- function(etat_de, unite, lignes_exclues) {
  s <- selon_etat_de(STATUTS_IMPORTANCE_PAR_ETAT_DE, etat_de)
  if (identical(unite, "tete") && length(lignes_exclues[["tete_observee_apres_deces"]])) {
    k <- which(s$table == "retraits" & s$grandeur == "tetes_indeterminees")
    s$statut[k] <- paste0(s$statut[k], texte_moteur(
      paste(" ; compte aussi les têtes touchées écartées par la règle d'exclusion « tete_observee_apres_deces »,",
            "dont la trajectoire est indéterminée")))
  }
  s
}

# Total des événements retirés d'un ensemble, en integer (#174). La somme est
# formée en double, où elle ne déborde pas ; au-delà de .Machine$integer.max
# l'étape refuse, plutôt que de laisser as.integer() rendre NA avec un simple
# avertissement. Garde défensive : sous la forme fenêtres, seule admise ici, le
# décompte par cellule vient de tabulate() (exposition_fenetres()) et le total
# est majoré par le nombre de lignes des observations ; le cas est donc
# inatteignable par construire_table(), et testé en appel direct. Le refus
# evenements_hors_plage de l'étape exposition ne vaut que pour la forme cellules
# (exposition_cellules()), que cette étape n'admet pas.
total_evenements_retires <- function(evenements, ensemble, niveau) {
  n <- sum(as.numeric(evenements))
  if (n > .Machine$integer.max)
    refuser("importance_exclusions", "evenements_retires_hors_plage",
            formuler(paste("Le total des événements retirés (%.0f) pour l'ensemble « %s », niveau %s, est hors de la",
                           "plage des entiers du moteur (au plus %d) : la construction est refusée."),
                     n, citer(ensemble), citer(niveau),
                     .Machine$integer.max),
            list(ensemble = ensemble, niveau = niveau, evenements_retires = n))
  as.integer(n)
}

# Cellules retirées vides (gabarit des colonnes d'une table de cellules).
retrait_vide <- function(ctx, cles) {
  cel <- ctx$prototype[0L, c(cles, "age", if (isTRUE(ctx$par_annee)) "annee"), drop = FALSE]
  rownames(cel) <- NULL
  cel$evenements_retires <- integer(0); cel$exposition_jours_retiree <- numeric(0)
  cel$exposition_centrale_retiree <- numeric(0)
  cel
}

# --- comparaison de tables (E2.17 ; ADR 0023 ; #524) ---------------------------

# Listes fermées des paramètres de l'étape `comparaison` (ADR 0023, points 2.1
# et 2.3) : natures des contrats (aucune nature mixte, M875), domaines,
# valeurs des deux gouvernants des cellules, conventions de paiement (celles
# de facteur_rente(), module fermeture), décalages « aucun » (valeur
# explicite, non un défaut).
NATURES_COMPARAISON <- c("rente_viagere", "autre_cas_de_vie", "deces")
DOMAINES_COMPARAISON <- c("tarif", "provisions")
CELLULES_TARIF <- c("aucune", "ages", "ages_generations", "ages_annees_effet")
CELLULES_PROVISIONS <- c("aucune", "ages", "ages_generations", "ages_annees_inventaire")
CONVENTIONS_PAIEMENT_COMPARAISON <- c("a_echoir", "echu", "continu")
DECALAGES_AUCUN <- "aucun"
# Vecteurs parallèles des lignes du plan, dans l'ordre du catalogue ; clé
# d'unicité d'une ligne (ADR 0023, point 2.1, M885).
LIGNES_COMPARAISON <- c("comparaison", "cle_sexe", "cle_segment", "nature", "domaine", "table", "sexe_table",
                        "decalages")
CLE_LIGNE_COMPARAISON <- c("comparaison", "table", "sexe_table", "decalages")
# États de l'ordre des q_x (ADR 0023, point 5.5) ; porteurs des lignes du
# résultat (point 5.6). Vecteurs nommés par leur valeur : le code les lit par
# leur nom ([[ ]], sans nom en sortie), aucun littéral ailleurs.
ETATS_ORDRE_COMPARAISON <- c(ordre = "ordre", rupture = "rupture", sans_valeur = "sans_valeur")
PORTEURS_COMPARAISON <- c(table_experience = "table_experience", table_comparaison = "table_comparaison",
                          conjonction = "conjonction")
# Sens de l'inégalité par nature (point 5.6) : q de la table d'expérience au
# plus égal à celui de la table de comparaison sous les natures en cas de vie,
# au moins égal sous le décès.
SENS_COMPARAISON <- c(rente_viagere = "inferieur_ou_egal", autre_cas_de_vie = "inferieur_ou_egal",
                      deces = "superieur_ou_egal")
# Nombre de cellules citées dans le message de comparaison_cellule_hors_table
# (ADR 0023, point 9.2).
NB_CELLULES_CITEES <- 10L
# Fermeture déclarée d'une table de comparaison (#529 ; ADR 0024, points 8.1 à
# 8.4 et 9.1 ; M917) : valeur explicite du gouvernant
# methode_fermeture_comparaison sans fermeture (les méthodes admises sont
# METHODES_FERMETURE_SUITE, module fermeture) ; lectures d'une table de
# comparaison (colonne de clé lecture des cinq éléments en format long :
# imprimee, toujours restituée, et fermee, ajoutée par une fermeture
# déclarée) ; clé d'un couple fermé du plan (vecteurs parallèles) ; clés
# naturelles des éléments en format long du résultat, testées par unicité
# (leçon F1 de B58).
METHODE_FERMETURE_COMPARAISON_AUCUNE <- "aucune"
LECTURES_COMPARAISON <- c(imprimee = "imprimee", fermee = "fermee")
# Règle de lecture de la lecture imprimee, valeur constante de la colonne
# regle_lecture_imprimee de l'élément tables (table telle qu'imprimée, sous la
# convention R1 ; décision du mainteneur du 12/12/2026, D-A2).
REGLE_LECTURE_IMPRIMEE <- "telle_qu_imprimee_convention_r1"
CLE_FERMETURE_COMPARAISON <- c("fermeture_table", "fermeture_sexe_table")
CLES_NATURELLES_COMPARAISON <- local({
  six <- c("porteur", "comparaison", "table", "sexe_table", "decalages", "lecture")
  list(qx = c(six, "generation", "age"), ordre_synthese = c(six, "generation"),
       facteurs = c(six, "generation", "age", "duree", "taux"), esperances = c(six, "generation", "age"),
       ecarts = c(six, "generation", "age", "duree", "taux"), fermetures = c("table", "sexe_table"))
})

# Statuts (E2.20) des grandeurs de l'étape (ADR 0023, point 11 ; réserve R-c
# d'actuary-approfondi, textes repris tels que rendus).
STATUTS_COMPARAISON <- local({
  l <- list(
    c("qx_comparaison", paste("copie, ou copie à l'âge x + d(x), des q_x de l'objet table_reference cité, sans calcul",
                              "(transformation exacte) ; leur statut propre est celui de la table citée")),
    c("qx_experience", paste(
      "copie des q_x de x$table, sans calcul ; leur statut est celui de la sortie qx de x$table (table/sorties :",
      "\u00e9tape productrice, fermeture, table unique construite par l'outil par combinaison des tables finales par",
      "sexe (voie A), marge) ; sous une table unique construite par l'outil sur la population regroup\u00e9e (voie B),",
      "table/sorties porte le statut de l'\u00e9tape productrice et de la fermeture, la population regroup\u00e9e \u00e9tant",
      "d\u00e9crite par le statut \u00ab table \u00bb de etapes/table_unique/parametres")),
    c("facteurs_esperances_ecarts", paste(
      "calcul d\u00e9terministe \u00e0 partir des q_x (somme finie) : r\u00e9sultat exact en arithm\u00e9tique exacte, approximation",
      "num\u00e9rique en double pr\u00e9cision ; h\u00e9rite du statut des q_x somm\u00e9s : pour la table d'exp\u00e9rience, celui",
      "de la sortie qx de x$table (table/sorties ; sous une marge non neutre, \u00e9cart d\u00e9clar\u00e9 \u00e0 l'estimation, non",
      "estimation ; sous une table unique construite par l'outil par combinaison des tables finales par sexe (voie A),",
      "pond\u00e9ration conventionnelle d\u00e9clar\u00e9e ; sur la population regroup\u00e9e (voie B), aucune pond\u00e9ration",
      "d\u00e9clar\u00e9e, la table embarquant la structure par sexe du portefeuille observ\u00e9",
      "(etapes/table_unique/parametres, statut \u00ab table \u00bb)) ; pour une table de comparaison, celui de",
      "qx_comparaison, et de lecture_fermee sous la lecture ferm\u00e9e ; \u00e9carts et rapports : diff\u00e9rence et rapport de",
      "deux grandeurs de ces statuts, aucun intervalle ; convention continu et e\u030a_x : force constante sur chaque",
      "\u00e2ge entier, hypoth\u00e8se et non estimation")),
    c("convention_r1", paste("convention de l'outil, non estimation ; rend exactement les facteurs d'une table où q",
                             "vaudrait 1 au dernier âge à valeur ; l_L/l_x mesure la troncature")),
    c("ordre_qx", paste(
      "condition suffisante (résultat exact) de l'inégalité des facteurs à tout taux et à tout âge d'entrée de la",
      "génération, non nécessaire aux taux déclarés, l'état au dernier âge à valeur étant lu sous R1 ; comparaison",
      "exacte des q_x, sans tolérance")),
    c("verdict", "aucun : l'étape ne conclut ni à la conformité ni à la non-conformité"))
  texte_moteur(data.frame(grandeur = vapply(l, `[`, "", 1L), statut = vapply(l, `[`, "", 2L),
                          stringsAsFactors = FALSE))
})
# Statut de la lecture fermée (#529 ; ADR 0024, point 16), ligne ajoutée à
# STATUTS_COMPARAISON, toujours présente, fermeture déclarée ou non (une
# ligne par grandeur nommée dans la structure, même NULL ; décision du
# mainteneur du 12/12/2026, D-A6 ; texte de la reprise de #529 : actuary,
# point 6, et regulatory, Q4 (b)).
STATUT_LECTURE_FERMEE <- texte_moteur(data.frame(
  grandeur = "lecture_fermee",
  statut = paste(
    "sous une fermeture d\u00e9clar\u00e9e (methode_fermeture_comparaison autre que \u00ab aucune \u00bb ; sans objet",
    "sous \u00ab aucune \u00bb : aucune ligne de lecture fermee, fermetures NULL) :",
    "hypoth\u00e8se de l'utilisateur, non la table re\u00e7ue (imprim\u00e9e, import\u00e9e ou synth\u00e9tique) :",
    "qx_comparaison des lignes de lecture fermee, et facteurs, esp\u00e9rances et \u00e9carts qui en d\u00e9rivent",
    "; q_x de la table telle que re\u00e7ue avant l'\u00e2ge de raccordement, valeurs de la m\u00e9thode d\u00e9clar\u00e9e",
    "au-del\u00e0 (etapes/comparaison/resultat/fermetures) ; fonction d\u00e9terministe des q_x de la table et",
    "des param\u00e8tres d\u00e9clar\u00e9s (m\u00e9thode, \u00e2ges et plage d'ajustement ; pente, et ordonn\u00e9e sous Kannisto",
    "K1, ajust\u00e9es par moindres carr\u00e9s sur la plage d\u00e9clar\u00e9e sous Denuit-Goderniaux et Kannisto K1 ;",
    "force terminale d\u00e9clar\u00e9e sous la proc\u00e9dure de type Coale-Kisker) : r\u00e9sultat exact en",
    "arithm\u00e9tique exacte, approximation num\u00e9rique en double pr\u00e9cision ; les param\u00e8tres ajust\u00e9s",
    "d\u00e9crivent la forme des q_x de la table, ce ne sont pas des estimateurs (aucune observation,",
    "aucun intervalle) ; q = 1 \u00e9crit \u00e0 l'\u00e2ge de fin d\u00e9clar\u00e9, aucune convention R1 ; la ligne",
    "qx_comparaison vaut pour la lecture imprimee seule ; ne remplace pas la lecture imprimee sous",
    "R1"),
  stringsAsFactors = FALSE))

# Forme et domaine des deux gouvernants des cellules (cellules_tarif,
# cellules_provisions ; ADR 0023, point 2.3), appelée par valider_plan() avant
# la présence des paramètres qui en dépendent : chaîne unique de la liste
# fermée du domaine ; sinon refus comparaison_cellules_invalides (module
# validation), les deux gouvernants en défaut cités. Rend TRUE, invisible.
controler_gouvernants_comparaison <- function(cellules_tarif, cellules_provisions) {
  defauts <- c(cellules_tarif = !(chaine_unique(cellules_tarif) && cellules_tarif %in% CELLULES_TARIF),
               cellules_provisions = !(chaine_unique(cellules_provisions) &&
                                         cellules_provisions %in% CELLULES_PROVISIONS))
  if (any(defauts))
    refuser("validation", "comparaison_cellules_invalides",
            formuler(paste("Comparaison : gouvernant(s) des cellules %s invalide(s) ; cellules_tarif est une chaîne",
                           "unique parmi %s, cellules_provisions une chaîne unique parmi %s (« aucune » déclare qu'un",
                           "domaine n'est pas employé ; aucun défaut implicite)."),
                     liste_guillemets(names(defauts)[defauts]), liste_guillemets(CELLULES_TARIF),
                     liste_guillemets(CELLULES_PROVISIONS)),
            list(parametre = names(defauts)[defauts]))
  invisible(TRUE)
}

# Gouvernant methode_fermeture_comparaison (#529 ; ADR 0024, point 8.1 ; M917
# ; M923, E (a)), appelé par valider_plan() avant la présence des paramètres
# qui en dépendent : chaîne unique parmi « aucune » (valeur explicite, non un
# défaut) et METHODES_FERMETURE_SUITE (module fermeture) ; sinon refus
# comparaison_fermeture_methode_non_admise (module validation), qui dit pour
# kannisto_k2 qu'il exige décès et exposition. Rend TRUE, invisible.
controler_methode_fermeture_comparaison <- function(methode) {
  admises <- c(METHODE_FERMETURE_COMPARAISON_AUCUNE, METHODES_FERMETURE_SUITE)
  if (chaine_unique(methode) && methode %in% admises) return(invisible(TRUE))
  refuser("validation", "comparaison_fermeture_methode_non_admise",
          formuler(paste("Comparaison : m\u00e9thode de fermeture des tables de comparaison",
                         "(methode_fermeture_comparaison) %s ; cha\u00eene unique parmi %s (\u00ab aucune \u00bb : aucune",
                         "table de comparaison ferm\u00e9e, valeur explicite ; aucun d\u00e9faut implicite ; M917)."),
                   if (identical(methode, "kannisto_k2"))
                     formuler(paste("\u00ab kannisto_k2 \u00bb non admise : Kannisto K2 est un maximum de vraisemblance",
                                    "sur les d\u00e9c\u00e8s et l'exposition, qu'une table de comparaison ne porte pas"))
                   else formuler("invalide"),
                   liste_guillemets(admises)),
          list(methode_fermeture_comparaison = methode))
}

# Couples (table, sexe lu) fermés du plan (#529 ; ADR 0024, points 8.1 et
# 9.1), sous une méthode autre que « aucune » (présence des paramètres
# contrôlée avant par controler_parametres_condition()) : `f`, liste nommée
# des paramètres fermeture_* de l'étape ; `table`, `sexe_table` : lignes de
# comparaison, formes déjà contrôlées. Refus
# comparaison_fermeture_lignes_invalides (module validation), tous les
# défauts cités : vecteurs de forme invalide (clé : character sans NA,
# d'éléments non vides ; âges : double de valeurs entières finies, positives
# ou nulles, au plus .Machine$integer.max, un integer est refusé ; décalages
# de la fenêtre de pente : double de valeurs entières finies ; force
# terminale : double fini, > 0, -expm1(-m) < 1 ; provenances : character),
# longueurs inégales ou nulles (aucun recyclage), sexe lu hors de
# SEXES_TABLE, couple en double sur CLE_FERMETURE_COMPARAISON, couple non cité
# par une ligne de comparaison, provenance NA, vide ou faite de blancs. Les
# domaines relatifs aux âges imprimés sont contrôlés à l'entrée
# (controler_fermetures_comparaison()). Rend TRUE, invisible.
controler_lignes_fermeture_comparaison <- function(f, table, sexe_table) {
  cles <- CLE_FERMETURE_COMPARAISON
  ages <- intersect(c("fermeture_age_raccordement", "fermeture_age_fin_table", "fermeture_age_min_ajustement",
                      "fermeture_age_max_ajustement", "fermeture_age_terminal"), names(f))
  decal <- intersect(c("fermeture_decalage_debut_fenetre_pente", "fermeture_decalage_fin_fenetre_pente"), names(f))
  provs <- intersect(c("fermeture_provenance_age_fin_table", "fermeture_provenance_force_terminale"), names(f))
  borne <- .Machine$integer.max
  formes <- c(
    vapply(f[cles], function(v) forme_exacte(v, "character") && !anyNA(v) && all(nzchar(v)) &&
             !any(Encoding(v) == "bytes"), NA),
    vapply(f[ages], function(v) valeurs_entieres_double(v) && all(v >= 0) && all(v <= borne), NA),
    vapply(f[decal], function(v) valeurs_entieres_double(v) && all(abs(v) <= borne), NA),
    vapply(f[provs], function(v) forme_exacte(v, "character"), NA),
    if ("fermeture_force_terminale" %in% names(f)) {
      m <- f[["fermeture_force_terminale"]]
      c(fermeture_force_terminale = forme_exacte(m, "double") && !anyNA(m) && all(is.finite(m)) && all(m > 0) &&
          all(-expm1(-m) < 1))
    })
  defauts <- character(0)
  if (!all(formes)) {
    defauts <- formuler("forme invalide pour %s", liste_guillemets(names(formes)[!formes]))
  } else {
    n <- length(f[["fermeture_table"]])
    longueurs <- lengths(f)
    if (n < 1L || any(longueurs != n)) {
      defauts <- formuler("longueurs %s ; une valeur par couple ferm\u00e9, m\u00eame longueur T >= 1",
                          paste(formuler("%s : %d", citer(names(f)), longueurs), collapse = ", "))
    } else {
      hors <- unique(f[["fermeture_sexe_table"]][!(f[["fermeture_sexe_table"]] %in% SEXES_TABLE)])
      if (length(hors))
        defauts <- c(defauts, formuler("fermeture_sexe_table : valeur(s) %s hors de %s", liste_guillemets(hors),
                                       liste_guillemets(SEXES_TABLE)))
      couple <- paste(f[[cles[1L]]], f[[cles[2L]]], sep = "\r")
      doubles <- which(duplicated(couple))
      if (length(doubles))
        defauts <- c(defauts, formuler("couple(s) n\u00b0 %s en double sur (fermeture_table, fermeture_sexe_table)",
                                       paste(formuler("%d", doubles), collapse = ", ")))
      non_cites <- which(!(couple %in% paste(table, sexe_table, sep = "\r")))
      if (length(non_cites))
        defauts <- c(defauts, formuler(paste("couple(s) n\u00b0 %s cit\u00e9(s) par aucune ligne de comparaison (m\u00eame",
                                             "table et m\u00eame sexe lu)"),
                                       paste(formuler("%d", non_cites), collapse = ", ")))
      for (k in provs) {
        v <- f[[k]]
        vides <- which(is.na(v) | grepl("^[ \t\r\n]*$", v, useBytes = TRUE))
        if (length(vides))
          defauts <- c(defauts, formuler("%s : provenance absente (NA, vide ou faite de blancs) au(x) couple(s) n\u00b0 %s",
                                         citer(k), paste(formuler("%d", vides), collapse = ", ")))
      }
    }
  }
  if (length(defauts))
    refuser("validation", "comparaison_fermeture_lignes_invalides",
            formuler(paste("Comparaison : fermetures d\u00e9clar\u00e9es des tables de comparaison invalides : %s. Une",
                           "ligne par couple (table, sexe lu) ferm\u00e9, en vecteurs parall\u00e8les, sans recyclage ; chaque",
                           "couple est cit\u00e9 par au moins une ligne de comparaison ; \u00e2ges entiers en double (un integer",
                           "est refus\u00e9) ; provenance de l'\u00e2ge de fin obligatoire, en texte libre."),
                     paste(defauts, collapse = " ; ")),
            list(defauts = defauts))
  invisible(TRUE)
}

# Contrôle les paramètres de l'étape `comparaison` (valeurs ; les noms et la
# présence selon les gouvernants sont contrôlés par valider_plan()), sur le
# plan seul (ADR 0023, points 2.5 et 9.1), dans l'ordre :
#   comparaison_lignes_invalides (vecteurs des lignes : forme, longueurs,
#     listes fermées, ligne en double sur la clé (comparaison, table,
#     sexe_table, decalages)) ;
#   comparaison_incoherente (lignes d'un même identifiant de segment, de
#     nature ou de domaine différents) ;
#   comparaison_domaine_non_declare (ligne d'un domaine dont le gouvernant
#     vaut « aucune », ou domaine déclaré sans ligne) ;
#   comparaison_provisions_hors_nature (ligne « provisions » sous une nature
#     autre que rente_viagere) ;
#   decalages_hors_nature (décalages autres que « aucun » sous une nature
#     autre que autre_cas_de_vie ; M874) ;
#   decalages_inconnus (controler_decalages_cites(), module donnees) ;
#   comparaison_grille_invalide (âges, taux, générations, années des
#     domaines employés) ;
#   comparaison_convention_invalide (convention_paiement) ;
#   comparaison_duree_invalide (durées non entières, inférieures à 1, non
#     strictement croissantes, ou déclarées sans comparaison de nature
#     rente_viagere sous le domaine tarif ; M885) ;
#   comparaison_fermeture_lignes_invalides (couples fermés du plan, sous une
#     méthode de fermeture des tables de comparaison autre que « aucune » ;
#     controler_lignes_fermeture_comparaison() ; #529).
# Les paramètres conditionnels absents du plan arrivent manquants
# (missing()). Appelée par valider_plan() seule. Rend TRUE, invisible.
controler_parametres_comparaison <- function(comparaison, cle_sexe, cle_segment, nature, domaine, table, sexe_table,
                                             decalages, cellules_tarif, ages_tarif, taux_tarif, generations_tarif,
                                             annees_effet, cellules_provisions, ages_provisions, taux_provisions,
                                             generations_provisions, annees_inventaire, convention_paiement,
                                             durees, methode_fermeture_comparaison, fermeture_table,
                                             fermeture_sexe_table, fermeture_age_raccordement,
                                             fermeture_age_fin_table, fermeture_provenance_age_fin_table,
                                             fermeture_age_min_ajustement, fermeture_age_max_ajustement,
                                             fermeture_age_terminal, fermeture_force_terminale,
                                             fermeture_provenance_force_terminale,
                                             fermeture_decalage_debut_fenetre_pente,
                                             fermeture_decalage_fin_fenetre_pente) {
  lignes <- stats::setNames(list(comparaison, cle_sexe, cle_segment, nature, domaine, table, sexe_table, decalages),
                            LIGNES_COMPARAISON)
  defauts <- character(0)
  formes <- vapply(lignes, function(v) forme_exacte(v, "character") && !anyNA(v) && all(nzchar(v)) &&
                     !any(Encoding(v) == "bytes"), NA)
  if (!all(formes)) {
    defauts <- formuler("vecteur character sans attribut, sans NA, d'éléments non vides et d'encodage autre que « bytes » attendu pour %s",
                        liste_guillemets(names(lignes)[!formes]))
  } else {
    n <- length(comparaison)
    pleins <- c("comparaison", "nature", "domaine", "table", "sexe_table", "decalages")
    longueurs <- lengths(lignes)
    if (n < 1L || any(longueurs[pleins] != n) || any(!(longueurs[c("cle_sexe", "cle_segment")] %in% c(0L, n)))) {
      defauts <- formuler(paste("longueurs %s ; comparaison, nature, domaine, table, sexe_table et decalages ont une",
                                "même longueur T >= 1, cle_sexe et cle_segment la longueur T ou 0"),
                          paste(formuler("%s : %d", citer(names(lignes)), longueurs), collapse = ", "))
    } else {
      fermes <- list(nature = NATURES_COMPARAISON, domaine = DOMAINES_COMPARAISON, sexe_table = SEXES_TABLE)
      for (k in names(fermes)) {
        hors <- unique(lignes[[k]][!(lignes[[k]] %in% fermes[[k]])])
        if (length(hors))
          defauts <- c(defauts, formuler("%s : valeur(s) %s hors de %s", citer(k), liste_guillemets(hors),
                                         liste_guillemets(fermes[[k]])))
      }
      cle <- do.call(paste, c(lignes[CLE_LIGNE_COMPARAISON], sep = "\r"))
      doubles <- which(duplicated(cle))
      if (length(doubles))
        defauts <- c(defauts, formuler("ligne(s) n° %s en double sur (comparaison, table, sexe_table, decalages)",
                                       paste(formuler("%d", doubles), collapse = ", ")))
    }
  }
  if (length(defauts))
    refuser("validation", "comparaison_lignes_invalides",
            formuler(paste("Comparaison : lignes invalides : %s. Une ligne par couple (comparaison, table de comparaison),",
                           "en vecteurs parallèles, sans recyclage ; les lignes de même identifiant forment une",
                           "comparaison."),
                     paste(defauts, collapse = " ; ")),
            list(lignes = lignes))
  # Lignes d'une même comparaison : un segment, une nature, un domaine.
  attribut <- function(k) if (length(lignes[[k]])) lignes[[k]] else rep("", length(comparaison))
  ids <- unique(comparaison)
  incoherents <- ids[vapply(ids, function(id) {
    i <- comparaison == id
    any(vapply(c("cle_sexe", "cle_segment", "nature", "domaine"), function(k) length(unique(attribut(k)[i])) > 1L, NA))
  }, NA)]
  if (length(incoherents))
    refuser("validation", "comparaison_incoherente",
            formuler(paste("Comparaison(s) %s : leurs lignes déclarent des segments, des natures ou des domaines",
                           "différents ; une comparaison a un segment, une nature et un domaine (déclarer deux",
                           "comparaisons pour deux domaines)."),
                     liste_guillemets(incoherents)),
            list(comparaison = incoherents))
  gouvernants <- c(tarif = cellules_tarif, provisions = cellules_provisions)
  sans_domaine <- unique(domaine[gouvernants[domaine] == "aucune"])
  sans_ligne <- setdiff(names(gouvernants)[gouvernants != "aucune"], domaine)
  if (length(sans_domaine) || length(sans_ligne))
    refuser("validation", "comparaison_domaine_non_declare",
            formuler(paste("Comparaison : %s. Un domaine employé par une ligne déclare ses cellules (cellules_tarif ou",
                           "cellules_provisions autre que « aucune ») ; un domaine déclaré a au moins une ligne."),
                     paste(c(if (length(sans_domaine))
                               formuler("ligne(s) du domaine %s dont le gouvernant des cellules vaut « aucune »",
                                        liste_guillemets(sans_domaine)) else character(0),
                             if (length(sans_ligne))
                               formuler("domaine(s) %s déclaré(s) sans ligne", liste_guillemets(sans_ligne))
                             else character(0)),
                           collapse = " ; ")),
            list(domaine_sans_cellules = sans_domaine, domaine_sans_ligne = sans_ligne))
  hors_rente <- unique(comparaison[domaine == "provisions" & nature != "rente_viagere"])
  if (length(hors_rente))
    refuser("validation", "comparaison_provisions_hors_nature",
            formuler(paste("Comparaison(s) %s : domaine « provisions » sous une nature autre que « rente_viagere » ; le",
                           "domaine de comparaison « provisions » ne vaut que pour les rentes viagères (E2.17)."),
                     liste_guillemets(hors_rente)),
            list(comparaison = hors_rente))
  decales <- decalages != DECALAGES_AUCUN
  hors_nature <- which(decales & nature != "autre_cas_de_vie")
  if (length(hors_nature))
    refuser("validation", "decalages_hors_nature",
            formuler(paste("Comparaison : décalages d'âge déclarés à la (aux) ligne(s) n° %s sous une nature autre que",
                           "« autre_cas_de_vie » ; les décalages d'âge annexés à A132-18 ne s'appliquent que sous la",
                           "nature « autre contrat en cas de vie » (E2.17 ; M874)."),
                     paste(formuler("%d", hors_nature), collapse = ", ")),
            list(lignes = hors_nature, nature = nature[hors_nature], decalages = decalages[hors_nature]))
  controler_decalages_cites(decalages[decales])
  # Grilles des domaines employés : âges entiers >= 0 et taux >= 0, strictement
  # croissants, au moins un ; générations et années entières, strictement
  # croissantes, au moins une.
  presents <- list(ages_tarif = if (!missing(ages_tarif)) ages_tarif, taux_tarif = if (!missing(taux_tarif)) taux_tarif,
                   generations_tarif = if (!missing(generations_tarif)) generations_tarif,
                   annees_effet = if (!missing(annees_effet)) annees_effet,
                   ages_provisions = if (!missing(ages_provisions)) ages_provisions,
                   taux_provisions = if (!missing(taux_provisions)) taux_provisions,
                   generations_provisions = if (!missing(generations_provisions)) generations_provisions,
                   annees_inventaire = if (!missing(annees_inventaire)) annees_inventaire)
  arg <- function(a) presents[[a]]
  grilles <- list(tarif = c(ages = "ages_tarif", taux = "taux_tarif", generations = "generations_tarif",
                            annees = "annees_effet"),
                  provisions = c(ages = "ages_provisions", taux = "taux_provisions",
                                 generations = "generations_provisions", annees = "annees_inventaire"))
  defauts <- character(0)
  croissants <- function(v) length(v) >= 1L && !is.unsorted(v, strictly = TRUE)
  # Entiers représentables en integer (constat C2 de l'audit) : |v| au plus
  # .Machine$integer.max, contrôlé ici, avant toute coercition as.integer().
  borne <- .Machine$integer.max
  representables <- function(v) valeurs_entieres_double(v) && all(abs(v) <= borne)
  for (d in names(grilles)) {
    if (gouvernants[[d]] == "aucune") next
    g <- grilles[[d]]
    a <- arg(g[["ages"]]); t <- arg(g[["taux"]])
    ages_ok <- representables(a) && croissants(a) && all(a >= 0)
    if (!ages_ok)
      defauts <- c(defauts, formuler("%s : âges entiers >= 0, au plus %d, strictement croissants, au moins un, en double",
                                     citer(g[["ages"]]), borne))
    if (!(forme_exacte(t, "double") && !anyNA(t) && all(is.finite(t)) && croissants(t) && all(t >= 0)))
      defauts <- c(defauts, formuler("%s : taux finis >= 0, strictement croissants, au moins un", citer(g[["taux"]])))
    for (k in c("generations", "annees")) {
      v <- arg(g[[k]])
      if (!is.null(v) && !(representables(v) && croissants(v)))
        defauts <- c(defauts, formuler("%s : entiers de valeur absolue au plus %d, strictement croissants, au moins un, en double",
                                       citer(g[[k]]), borne))
      else if (!is.null(v) && k == "annees" && ages_ok && min(v) - max(a) < -borne)
        defauts <- c(defauts, formuler("%s : génération lue g = t - x inférieure à -%d", citer(g[[k]]), borne))
    }
  }
  if (length(defauts))
    refuser("validation", "comparaison_grille_invalide",
            formuler("Comparaison : cellules invalides : %s (un integer est refusé).", paste(defauts, collapse = " ; ")),
            list(defauts = defauts))
  if (!(chaine_unique(convention_paiement) && convention_paiement %in% CONVENTIONS_PAIEMENT_COMPARAISON))
    refuser("validation", "comparaison_convention_invalide",
            formuler(paste("Comparaison : la convention de paiement des facteurs de rente (convention_paiement) est une",
                           "chaîne unique parmi %s."),
                     liste_guillemets(CONVENTIONS_PAIEMENT_COMPARAISON)),
            list(convention_paiement = convention_paiement))
  rente_tarif <- any(nature == "rente_viagere" & domaine == "tarif")
  if (!(forme_exacte(durees, "double") && !anyNA(durees) && all(is.finite(durees)) && all(durees == trunc(durees)) &&
        all(durees >= 1) && all(durees <= .Machine$integer.max) && !is.unsorted(durees, strictly = TRUE)) ||
      (length(durees) && !rente_tarif))
    refuser("validation", "comparaison_duree_invalide",
            formuler(paste("Comparaison : durées des rentes temporaires (durees) invalides : entiers >= 1, au plus %d,",
                           "strictement croissants, en double (un integer est refusé) ; numeric(0) explicite pour les seules rentes",
                           "viagères ; durées déclarées seulement si une comparaison de nature « rente_viagere » porte sur",
                           "le domaine « tarif » (%s) (M885)."),
                     .Machine$integer.max,
                     if (rente_tarif) formuler("c'est le cas") else formuler("ce n'est pas le cas")),
            list(durees = durees, rente_tarif = rente_tarif))
  # Fermetures déclarées des tables de comparaison (#529) : gouvernant contrôlé
  # avant par controler_methode_fermeture_comparaison(), présence des
  # paramètres de la méthode par controler_parametres_condition() (ceux d'une
  # autre méthode, absents, ne sont pas lus).
  if (!identical(methode_fermeture_comparaison, METHODE_FERMETURE_COMPARAISON_AUCUNE)) {
    f <- list(fermeture_table = fermeture_table, fermeture_sexe_table = fermeture_sexe_table,
              fermeture_age_raccordement = fermeture_age_raccordement,
              fermeture_age_fin_table = fermeture_age_fin_table,
              fermeture_provenance_age_fin_table = fermeture_provenance_age_fin_table)
    f <- c(f, if (identical(methode_fermeture_comparaison, "coale_kisker"))
                list(fermeture_age_terminal = fermeture_age_terminal, fermeture_force_terminale = fermeture_force_terminale,
                     fermeture_provenance_force_terminale = fermeture_provenance_force_terminale,
                     fermeture_decalage_debut_fenetre_pente = fermeture_decalage_debut_fenetre_pente,
                     fermeture_decalage_fin_fenetre_pente = fermeture_decalage_fin_fenetre_pente)
              else list(fermeture_age_min_ajustement = fermeture_age_min_ajustement,
                        fermeture_age_max_ajustement = fermeture_age_max_ajustement))
    controler_lignes_fermeture_comparaison(f, table, sexe_table)
  }
  invisible(TRUE)
}

# Désignateurs des lignes face aux clés de x$table déduites du plan (réserve
# R4 d'actuary-approfondi ; ADR 0023, point 2.1), appelé par valider_plan()
# après controler_parametres_comparaison() (formes et longueurs 0 ou T déjà
# contrôlées) : `cles`, clés de la table finale déduites du plan,
# c("transition", segmentation), sans `sexe` sous l'étape table_unique
# (table_finale(), module fermeture) ; cle_sexe (cle_segment) porte une
# modalité par ligne si et seulement si sexe (segment) en est une clé. Refus
# comparaison_lignes_invalides (module validation). Seule l'absence d'une
# modalité dans la table finale reste à l'exécution
# (comparaison_segment_inconnu, calculer_comparaison()). Rend TRUE,
# invisible.
controler_designateurs_comparaison <- function(comparaison, cle_sexe, cle_segment, cles) {
  designateurs <- c(sexe = "cle_sexe", segment = "cle_segment")
  longueurs <- c(sexe = length(cle_sexe), segment = length(cle_segment))
  discordants <- names(designateurs)[(names(designateurs) %in% cles) != (longueurs == length(comparaison))]
  if (length(discordants))
    refuser("validation", "comparaison_lignes_invalides",
            formuler(paste("Comparaison : lignes invalides : désignateur(s) %s discordant(s) des clés de la table finale",
                           "déduites du plan (%s) : cle_sexe (cle_segment) porte une modalité par ligne si sexe (segment)",
                           "est une clé de x$table, character(0) sinon (sous l'étape table_unique, sexe n'est pas une",
                           "clé)."),
                     liste_guillemets(designateurs[discordants]), liste_guillemets(cles)),
            list(designateur = unname(designateurs[discordants]), cles = cles))
  invisible(TRUE)
}

# Cellules d'un domaine (ADR 0023, point 2.3), dans l'ordre de la grille :
# sous `ages`, les âges croissants (generation et annee NA) ; sous
# `ages_generations`, produit cartésien, générations croissantes puis âges
# croissants (annee NA) ; sous `ages_annees_effet` ou `ages_annees_inventaire`,
# années croissantes puis âges croissants, génération lue g = t - x. Rend
# data.frame(age, generation, annee), integer ; zéro ligne sous « aucune ».
cellules_comparaison <- function(cellules, ages, generations, annees) {
  vide <- data.frame(age = integer(0), generation = integer(0), annee = integer(0))
  if (identical(cellules, "aucune")) return(vide)
  a <- as.integer(ages)
  if (identical(cellules, "ages")) return(data.frame(age = a, generation = NA_integer_, annee = NA_integer_))
  if (identical(cellules, "ages_generations")) {
    g <- as.integer(generations)
    return(data.frame(age = rep(a, length(g)), generation = rep(g, each = length(a)), annee = NA_integer_))
  }
  t <- as.integer(annees)
  data.frame(age = rep(a, length(t)), generation = rep(t, each = length(a)) - rep(a, length(t)),
             annee = rep(t, each = length(a)))
}

# Cellules de chaque domaine lues dans les paramètres de l'étape (`p` : liste
# des paramètres du plan canonique) ; liste nommée tarif, provisions.
cellules_domaines <- function(p)
  list(tarif = cellules_comparaison(p$cellules_tarif, p$ages_tarif, p$generations_tarif, p$annees_effet),
       provisions = cellules_comparaison(p$cellules_provisions, p$ages_provisions, p$generations_provisions,
                                         p$annees_inventaire))

# Suite des q_x d'une table de référence `t` pour le sexe `s` et la génération
# `g` (ignorée pour une table sans axe ; NA pour une grille sans génération) :
# list(age_min, qx) le long de la génération, ou NULL si le groupe n'a aucune
# ligne. Les âges d'un groupe sont contigus (table_reference()).
serie_table <- function(t, s, g) {
  i <- t$sexe == s
  if (identical(axe_temporel_table(t), "generation")) i <- i & !is.na(g) & t$generation %in% g
  if (!any(i)) return(NULL)
  list(age_min = min(t$age[i]), qx = t$qx[i])
}

# Suites des q_x de comparaison de chaque ligne du plan (ADR 0023, points 6.1,
# 7.1 et 7.3), par génération des cellules du domaine de la ligne : liste (une
# par ligne) de listes nommées par génération (« NA » pour une table sans axe
# ou une grille sans génération), chacune list(age_min, qx) ou NULL (groupe
# absent de la table). Sous des décalages, la suite est celle des q'_x de
# qx_decales() (module donnees) du plus petit âge des cellules de la
# comparaison jusqu'à l'âge qui précède le premier âge sans q'_x (dernier âge
# à valeur de la table décalée) ; ses refus (decalages_table_discordante,
# decalages_age_hors_bande, decalages_hors_domaine) remontent tels quels.
# `tables` : tables par clé ; `decalages` : objets decalages_age par nom ;
# `cellules` : cellules_domaines().
series_comparaison <- function(p, tables, decalages, cellules) {
  lapply(seq_along(p$comparaison), function(i) {
    t <- tables[[p$table[i]]]
    s <- p$sexe_table[i]
    cel <- cellules[[p$domaine[i]]]
    gens <- if (identical(axe_temporel_table(t), "generation")) unique(cel$generation) else NA_integer_
    if (p$decalages[i] != DECALAGES_AUCUN) {
      d <- decalages[[enc2utf8(p$decalages[i])]]
      debut <- min(cel$age)
      a_s <- t$age[t$sexe == s]
      fin <- max(a_s) - min(d$decalage) + 1L
      q <- qx_decales(t, d, s, seq.int(debut, max(debut, fin)))
      k <- which(is.na(q$qx))
      n <- if (length(k)) k[1L] - 1L else nrow(q)
      return(stats::setNames(list(list(age_min = debut, qx = q$qx[seq_len(n)], age_lu = q$age_lu[seq_len(n)])), "NA"))
    }
    stats::setNames(lapply(gens, function(g) serie_table(t, s, g)), ifelse(is.na(gens), "NA", as.character(gens)))
  })
}

# Contrôle d'entrée de l'étape `comparaison`, avant toute étape (ADR 0023,
# points 2.5 et 9.2), appelé par controler_entrees() (module
# construire_table) : `p`, paramètres de l'étape du plan canonique ;
# `tables`, tables citées par clé (contrôle 1.3 fait) ; `decalages`, objets
# decalages_age par nom (decalages_du_catalogue(), module donnees). Refus
# (module validation, sauf mention), dans l'ordre, chaque contrôle sur toutes
# les lignes avant le suivant :
#   table_annee_non_admise (table à axe annee ; l'axe generation est admis) ;
#   comparaison_sexe_table_absent (sexe_table absent de la table) ;
#   comparaison_generations_manquantes (table de génération dans un domaine
#     dont les cellules n'ont pas de génération) ; comparaison_generations_sans_objet
#     (cellules à génération sans aucune table de génération dans le domaine) ;
#   comparaison_table_unique_hors_domaine (table de règle table_unique sous
#     « provisions » ou hors rente_viagere ; M872) ;
#   refus de qx_decales() (module donnees) ;
#   comparaison_cellule_hors_table (cellule (âge, génération) sans q_x dans
#     une table de comparaison, âge au moins égal à son dernier âge à valeur
#     compris : jamais de prolongement, M879 ; avis d'actuary-approfondi du
#     10/12/2026, point 1).
# Rend TRUE, invisible.
controler_entrees_comparaison <- function(p, tables, decalages) {
  n <- length(p$comparaison)
  for (i in seq_len(n)) {
    t <- tables[[p$table[i]]]
    # Seul l'axe annee est refusé (une table de génération est admise) : sous
    # cette garde, refuser_table_avec_axe() relit l'axe annee et n'écrit jamais
    # le texte generation (évalué avec le vecteur, jamais cité), passé pour la
    # seule forme c(annee = , generation = ) qu'exige
    # tests/controles/messages_refus.R.
    if (identical(axe_temporel_table(t), "annee"))
      refuser_table_avec_axe(t, "validation",
        c(annee = formuler(paste("Comparaison : la table de clé « %s » porte une colonne annee (table prospective) ;",
                                 "l'étape compare des tables du moment ou de génération (ADR 0023, point 9.2)."),
                           citer(p$table[i])),
          generation = formuler("Comparaison : la table de clé « %s » est une table de génération.", citer(p$table[i]))),
        list(cle = p$table[i]))
  }
  absents <- which(!vapply(seq_len(n), function(i) p$sexe_table[i] %in% tables[[p$table[i]]]$sexe, NA))
  if (length(absents)) {
    i <- absents[1L]
    refuser("validation", "comparaison_sexe_table_absent",
            formuler(paste("Comparaison « %s » : la table de clé « %s » ne porte pas le sexe déclaré « %s » (sexes de la",
                           "table : %s) ; le sexe lu dans une table de comparaison est déclaré, jamais déduit."),
                     citer(p$comparaison[i]), citer(p$table[i]), citer(p$sexe_table[i]),
                     liste_guillemets(SEXES_TABLE[SEXES_TABLE %in% tables[[p$table[i]]]$sexe])),
            list(comparaison = p$comparaison[i], cle = p$table[i], sexe_table = p$sexe_table[i]))
  }
  gouvernants <- c(tarif = p$cellules_tarif, provisions = p$cellules_provisions)
  generation_ligne <- vapply(seq_len(n), function(i) identical(axe_temporel_table(tables[[p$table[i]]]), "generation"), NA)
  manquantes <- which(generation_ligne & gouvernants[p$domaine] == "ages")
  if (length(manquantes))
    refuser("validation", "comparaison_generations_manquantes",
            formuler(paste("Comparaison : la (les) table(s) de génération de clé %s porte(nt) sur un domaine dont les",
                           "cellules n'ont pas de génération (cellules « ages ») ; déclarer « ages_generations » ou",
                           "la grille d'années de ce domaine."),
                     liste_guillemets(unique(p$table[manquantes]))),
            list(cle = unique(p$table[manquantes]), domaine = unique(p$domaine[manquantes])))
  sans_objet <- names(gouvernants)[gouvernants %in% c("ages_generations", "ages_annees_effet", "ages_annees_inventaire") &
                                     !vapply(names(gouvernants), function(d) any(generation_ligne & p$domaine == d), NA)]
  if (length(sans_objet))
    refuser("validation", "comparaison_generations_sans_objet",
            formuler(paste("Comparaison : domaine(s) %s déclaré(s) avec des cellules à génération sans aucune table de",
                           "génération ; un paramètre sans effet n'est pas admis (déclarer les cellules « ages »)."),
                     liste_guillemets(sans_objet)),
            list(domaine = sans_objet))
  regles <- vapply(seq_len(n), function(i) regle_comparaison_table(tables[[p$table[i]]]), "")
  hors <- which(regles %in% "table_unique" & (p$domaine == "provisions" | p$nature != "rente_viagere"))
  if (length(hors)) {
    i <- hors[1L]
    refuser("validation", "comparaison_table_unique_hors_domaine",
            formuler(paste("Comparaison « %s » : la table de clé « %s » (« %s ») n'est admise comme table de comparaison",
                           "que sous la nature « rente_viagere » et le domaine « tarif » (nature « %s », domaine « %s »",
                           "déclarés) ; A223-8-1 et A932-3-12 ne dérogent que pour « les tarifs » (E2.17 ; M872)."),
                     citer(p$comparaison[i]), citer(p$table[i]), citer(attr(tables[[p$table[i]]], "nom", exact = TRUE)),
                     citer(p$nature[i]), citer(p$domaine[i])),
            list(comparaison = p$comparaison[hors], cle = p$table[hors]))
  }
  cellules <- cellules_domaines(p)
  series <- series_comparaison(p, tables, decalages, cellules)
  hors_table <- NULL
  for (i in seq_len(n)) {
    cel <- cellules[[p$domaine[i]]]
    sr <- series[[i]]
    cle_g <- if (length(sr) == 1L && names(sr) == "NA") rep("NA", nrow(cel)) else as.character(cel$generation)
    hors_i <- vapply(seq_len(nrow(cel)), function(k) {
      s <- sr[[cle_g[k]]]
      is.null(s) || cel$age[k] < s$age_min || cel$age[k] > s$age_min + length(s$qx) - 1L
    }, NA)
    if (any(hors_i))
      hors_table <- rbind(hors_table, data.frame(comparaison = p$comparaison[i], cle = p$table[i],
                                                 age = cel$age[hors_i], generation = cel$generation[hors_i],
                                                 stringsAsFactors = FALSE))
  }
  if (!is.null(hors_table)) {
    k <- seq_len(min(nrow(hors_table), NB_CELLULES_CITEES))
    citees <- formuler("%s (%s, âge %d%s)", citer(hors_table$cle[k]), citer(hors_table$comparaison[k]), hors_table$age[k],
                       ifelse(is.na(hors_table$generation[k]), "", formuler(", génération %d", hors_table$generation[k])))
    refuser("validation", "comparaison_cellule_hors_table",
            formuler(paste("Comparaison : %d cellule(s) sans q_x dans leur table de comparaison : %s%s. Aucune table",
                           "n'est prolongée (M879) : une cellule s'arrête avant le dernier âge à valeur de la table",
                           "(premier âge sans q_x). Sous des cellules « ages_generations », la grille est le produit",
                           "cartésien des âges et des générations ; la grille naturelle d'un tarif est",
                           "« ages_annees_effet »."),
                     nrow(hors_table), paste(citees, collapse = ", "),
                     if (nrow(hors_table) > NB_CELLULES_CITEES)
                       formuler(" \u2026 (%d en tout ; liste compl\u00e8te dans les d\u00e9tails du refus)", nrow(hors_table)) else ""),
            list(cellules = hors_table))
  }
  controler_fermetures_comparaison(p, tables)
  invisible(TRUE)
}

# Contrôle d'entrée des fermetures déclarées des tables de comparaison (#529 ;
# ADR 0024, points 8.1, 8.2 et 11 ; M917), appelé par
# controler_entrees_comparaison() en dernier, avant toute étape ; sans effet
# sous la méthode « aucune ». `p` : paramètres de l'étape (couples contrôlés
# au plan par controler_lignes_fermeture_comparaison()) ; `tables` : tables
# citées par clé. Refus (module validation), dans l'ordre :
#   comparaison_fermeture_table_generation : table à axe generation (seules
#     les tables du moment se ferment, M917), toutes les clés citées ;
#   comparaison_fermeture_hors_domaine, couple par couple dans l'ordre
#     déclaré, premier couple en défaut (tous ses défauts cités) : L étant le
#     dernier âge imprimé du sexe lu et a0 le premier, raccordement au-delà
#     de L + 1 ; âge de fin non supérieur à L, au raccordement, ou supérieur
#     à AGE_ABERRANT ; sous Denuit-Goderniaux et Kannisto K1, plage
#     d'ajustement hors de [a0, L] ou de moins de deux âges, raccordement
#     avant elle ; sous la procédure de type Coale-Kisker, âge terminal non
#     supérieur au raccordement, âge de fin non supérieur à l'âge terminal,
#     ancrage x_r - 1 sous a0, fenêtre de pente vide ou hors de [a0, L] ; q = 1
#     imprimé avant le raccordement ; puis domaine de la méthode sur les q_x
#     imprimés lus (0 < q < 1 ; sous Kannisto K1, 0 < m < 1 et pente
#     strictement positive) ; enfin un refus de valeur dégénérée de
#     fermer_suite_qx() ou, sous Kannisto K1, de survie_kannisto_controlee()
#     (module fermeture), relayé sous ce motif dans le vocabulaire de la
#     comparaison, le motif, le message et les détails d'origine dans les
#     détails. Âges écrits par %.0f (valeurs entières en double, au plus
#     .Machine$integer.max au plan : écriture exacte, jamais %g).
# Rend TRUE, invisible.
controler_fermetures_comparaison <- function(p, tables) {
  methode <- p$methode_fermeture_comparaison
  if (identical(methode, METHODE_FERMETURE_COMPARAISON_AUCUNE)) return(invisible(TRUE))
  n <- length(p$fermeture_table)
  generation <- which(vapply(seq_len(n), function(k)
    identical(axe_temporel_table(tables[[p$fermeture_table[k]]]), "generation"), NA))
  if (length(generation))
    refuser("validation", "comparaison_fermeture_table_generation",
            formuler(paste("Comparaison : fermeture d\u00e9clar\u00e9e de la (des) table(s) de g\u00e9n\u00e9ration de cl\u00e9 %s ;",
                           "seules les tables du moment se ferment (M917) ; une table de g\u00e9n\u00e9ration est compar\u00e9e",
                           "telle qu'imprim\u00e9e, sous la convention R1."),
                     liste_guillemets(unique(p$fermeture_table[generation]))),
            list(cle = unique(p$fermeture_table[generation])))
  avec_plage <- methode %in% c("denuit_goderniaux", "kannisto_k1")
  for (k in seq_len(n)) {
    cle <- p$fermeture_table[k]; s <- p$fermeture_sexe_table[k]
    t <- tables[[cle]]
    i <- t$sexe == s
    age <- as.integer(t$age[i]); q <- t$qx[i]
    a0 <- min(age); L <- max(age)
    xr <- p$fermeture_age_raccordement[k]; fin <- p$fermeture_age_fin_table[k]
    d <- character(0)
    if (xr > L + 1)
      d <- c(d, formuler("\u00e2ge de raccordement %.0f au-del\u00e0 du dernier \u00e2ge imprim\u00e9 plus un (%d)", xr, L + 1L))
    if (fin <= L) d <- c(d, formuler("\u00e2ge de fin de table %.0f non sup\u00e9rieur au dernier \u00e2ge imprim\u00e9 (%d)", fin, L))
    if (fin <= xr)
      d <- c(d, formuler("\u00e2ge de fin de table %.0f non sup\u00e9rieur \u00e0 l'\u00e2ge de raccordement %.0f", fin, xr))
    if (fin > AGE_ABERRANT) d <- c(d, formuler("\u00e2ge de fin de table %.0f sup\u00e9rieur \u00e0 %d", fin, AGE_ABERRANT))
    if (avec_plage) {
      xs <- p$fermeture_age_min_ajustement[k]; xm <- p$fermeture_age_max_ajustement[k]
      if (!(a0 <= xs && xs < xm && xm <= L))
        d <- c(d, formuler(paste("plage d'ajustement [%.0f, %.0f] hors des \u00e2ges imprim\u00e9s ou de moins de deux \u00e2ges",
                                 "(%d <= x* < x_max <= %d)"), xs, xm, a0, L))
      if (xr < xs) d <- c(d, formuler("\u00e2ge de raccordement %.0f avant la plage d'ajustement (premier \u00e2ge %.0f)", xr, xs))
    } else {
      xt <- p$fermeture_age_terminal[k]
      dl <- p$fermeture_decalage_debut_fenetre_pente[k]; du <- p$fermeture_decalage_fin_fenetre_pente[k]
      if (xt <= xr)
        d <- c(d, formuler("\u00e2ge terminal x_T %.0f non sup\u00e9rieur \u00e0 l'\u00e2ge de raccordement %.0f", xt, xr))
      if (fin <= xt) d <- c(d, formuler("\u00e2ge de fin de table %.0f non sup\u00e9rieur \u00e0 l'\u00e2ge terminal x_T %.0f", fin, xt))
      if (xr - 1 < a0)
        d <- c(d, formuler("\u00e2ge d'ancrage x_r \u2212 1 = %.0f sous le premier \u00e2ge imprim\u00e9 (%d)", xr - 1, a0))
      if (dl >= du)
        d <- c(d, formuler("fen\u00eatre de pente vide (d\u00e9calages %.0f et %.0f, le d\u00e9but strictement inf\u00e9rieur \u00e0 la fin)",
                           dl, du))
      else if (xr + dl < a0 || xr + du > L)
        d <- c(d, formuler("fen\u00eatre de pente [%.0f, %.0f] hors des \u00e2ges imprim\u00e9s [%d, %d]", xr + dl, xr + du, a0, L))
    }
    un <- age[age < xr & q == 1]
    if (length(un))
      d <- c(d, formuler("q = 1 imprim\u00e9 \u00e0 l'(aux) \u00e2ge(s) %s, avant l'\u00e2ge de raccordement",
                         paste(formuler("%d", un), collapse = ", ")))
    # Domaine de la méthode sur les q_x imprimés lus (règles de l'étape
    # fermeture, ajuster_methode_fermeture(), module fermeture), si les âges
    # sont admis.
    if (!length(d)) {
      lus <- if (avec_plage) age >= xs & age <= xm
             else age == xr - 1 | (age >= xr + dl & age <= xr + du)
      m <- -log1p(-q[lus])
      dehors <- if (methode == "kannisto_k1") which(!(m > 0 & m < 1)) else which(!(q[lus] > 0 & q[lus] < 1))
      if (length(dehors))
        d <- formuler(paste("%s : q_x imprim\u00e9(s) hors du domaine de la m\u00e9thode (%s) aux \u00e2ges lus %s"),
                      citer(methode),
                      if (methode == "kannisto_k1") formuler("0 < m_x < 1, soit 0 < q_x < 1 \u2212 e\u207b\u00b9")
                      else formuler("0 < q_x < 1"),
                      paste(formuler("%d", age[lus][dehors]), collapse = ", "))
      else if (methode == "kannisto_k1") {
        c_ <- ajuster_kannisto_k1(age, q, xs, xm)$c
        if (!(c_ > 0))
          d <- formuler(paste("kannisto_k1 : pente \u0109 = %s non strictement positive (taux d\u00e9croissants sur la",
                              "plage d'ajustement)"), formuler("%.17g", c_))
      }
    }
    if (length(d))
      refuser("validation", "comparaison_fermeture_hors_domaine",
              formuler(paste("Comparaison, fermeture d\u00e9clar\u00e9e de la table de cl\u00e9 \u00ab %s \u00bb (sexe lu \u00ab %s \u00bb ;",
                             "\u00e2ges imprim\u00e9s %d \u00e0 %d) : %s. La fermeture prolonge la table imprim\u00e9e \u00e0 partir",
                             "de l'\u00e2ge de raccordement (au plus le dernier \u00e2ge imprim\u00e9 plus un) jusqu'\u00e0 l'\u00e2ge de fin",
                             "de table d\u00e9clar\u00e9 (q = 1), par la m\u00e9thode d\u00e9clar\u00e9e, sur les seuls q_x imprim\u00e9s."),
                       citer(cle), citer(s), a0, L, paste(d, collapse = " ; ")),
              list(cle = cle, sexe_table = s, couple = k, defauts = d))
    # Valeurs de la méthode (et, sous Kannisto K1, S(âge de fin) / S(x_r) de
    # la loi ajustée, restituée dans fermetures) : un refus de valeur
    # dégénérée du module fermeture est relayé dans le vocabulaire de la
    # comparaison (couple (table, sexe lu), âge, valeur, fermeture_age_fin_table),
    # sans « segment » ni omega ; message et détails d'origine dans les
    # détails du refus.
    tryCatch({
      su <- fermer_suite_qx(age, q, methode, xr, fin, if (avec_plage) xs else NA_integer_,
                            if (avec_plage) xm else NA_integer_,
                            if (!avec_plage) list(age_terminal = xt, force_terminale = p$fermeture_force_terminale[k],
                                                  decalage_debut = dl, decalage_fin = du),
                            c(table = cle, sexe_table = s))
      if (methode == "kannisto_k1")
        survie_kannisto_controlee(su$ajustement$ln_b, su$ajustement$c, as.integer(xr), as.integer(fin),
                                  c(table = cle, sexe_table = s), methode)
    },
    refus_tablexp = function(r) {
      dt <- r$details
      refuser("validation", "comparaison_fermeture_hors_domaine",
              if (!is.null(dt[["age"]]))
                formuler(paste("Comparaison, fermeture d\u00e9clar\u00e9e du couple (table \u00ab %s \u00bb, sexe lu \u00ab %s \u00bb) :",
                               "la m\u00e9thode \u00ab %s \u00bb rend \u00e0 l'\u00e2ge %s la valeur %s, hors de ]0, 1[ en double",
                               "pr\u00e9cision (\u00e2ge de fin de table fermeture_age_fin_table = %.0f) ; changer la plage",
                               "d'ajustement, l'\u00e2ge de raccordement ou fermeture_age_fin_table (sous la proc\u00e9dure de",
                               "type Coale-Kisker : la fen\u00eatre de pente, fermeture_age_terminal ou fermeture_force_terminale)."),
                         citer(cle), citer(s), citer(methode), formuler("%d", as.integer(dt$age)),
                         formuler("%.17g", dt$valeur), fin)
              else
                formuler(paste("Comparaison, fermeture d\u00e9clar\u00e9e du couple (table \u00ab %s \u00bb, sexe lu \u00ab %s \u00bb) :",
                               "sous la m\u00e9thode \u00ab %s \u00bb, la survie de la loi ajust\u00e9e entre l'\u00e2ge de raccordement",
                               "(%.0f) et l'\u00e2ge de fin de table fermeture_age_fin_table (%.0f) vaut %s, non finie ou nulle",
                               "en double pr\u00e9cision ; changer la plage d'ajustement ou fermeture_age_fin_table."),
                         citer(cle), citer(s), citer(methode), xr, fin, formuler("%.17g", dt$survie)),
              list(cle = cle, sexe_table = s, couple = k, motif_methode = r$motif, message_methode = conditionMessage(r),
                   details_methode = dt))
    })
  }
  invisible(TRUE)
}

# Rapport des facteurs de la colonne rapport de `ecarts` : rapport_facteurs(),
# module fermeture (déplacée par #530 ; ADR 0024, point 5.3), appelée par
# l'arête existante validation -> fermeture.

# État de l'ordre sur un ensemble d'états (ADR 0023, point 5.6 et annotation
# du 10/12/2026, (c) ; avis d'actuary-approfondi du 10/12/2026, point 2) :
# rupture si l'un vaut rupture ; ordre si tous valent ordre ou sans_valeur,
# l'un au moins ordre ; sans_valeur sinon, ensemble vide compris.
agreger_etats_ordre <- function(e) {
  E <- ETATS_ORDRE_COMPARAISON
  if (any(e == E[["rupture"]])) E[["rupture"]] else if (any(e == E[["ordre"]])) E[["ordre"]] else E[["sans_valeur"]]
}

# Suites fermées des couples (table, sexe lu) déclarés (#529 ; ADR 0024,
# points 8.2 et 8.3) : une par couple, dans l'ordre déclaré, par
# fermer_suite_qx() (module fermeture) sur les q_x imprimés du sexe lu ;
# list() sous la méthode « aucune ». Domaine contrôlé à l'entrée
# (controler_fermetures_comparaison()).
suites_fermees_comparaison <- function(p, tables) {
  methode <- p$methode_fermeture_comparaison
  if (identical(methode, METHODE_FERMETURE_COMPARAISON_AUCUNE)) return(list())
  avec_plage <- methode != "coale_kisker"
  lapply(seq_along(p$fermeture_table), function(k) {
    t <- tables[[p$fermeture_table[k]]]
    i <- t$sexe == p$fermeture_sexe_table[k]
    fermer_suite_qx(t$age[i], t$qx[i], methode, p$fermeture_age_raccordement[k], p$fermeture_age_fin_table[k],
                    if (avec_plage) p$fermeture_age_min_ajustement[k] else NA_integer_,
                    if (avec_plage) p$fermeture_age_max_ajustement[k] else NA_integer_,
                    if (!avec_plage) list(age_terminal = p$fermeture_age_terminal[k],
                                          force_terminale = p$fermeture_force_terminale[k],
                                          decalage_debut = p$fermeture_decalage_debut_fenetre_pente[k],
                                          decalage_fin = p$fermeture_decalage_fin_fenetre_pente[k]),
                    c(table = p$fermeture_table[k], sexe_table = p$fermeture_sexe_table[k]))
  })
}

# Vues fermées des tables citées par une fermeture (#529), par clé :
# data.frame(age, sexe, qx, etat) des seuls sexes fermés, attributs nom et
# statut recopiés de la table reçue (lus par qx_decales(), module donnees),
# sans axe temporel. Ce n'est pas un objet table_reference : la table fermée
# n'a pas d'identité propre (ADR 0024, point 8.3 ; empreinte prise sur la
# table reçue, avant toute transformation).
vues_fermees_comparaison <- function(p, tables, suites) {
  if (!length(suites)) return(list())
  cles <- unique(p$fermeture_table)
  stats::setNames(lapply(cles, function(cle) {
    k <- which(p$fermeture_table == cle)
    v <- do.call(rbind, lapply(k, function(j)
      data.frame(age = suites[[j]]$age, sexe = p$fermeture_sexe_table[j], qx = suites[[j]]$qx,
                 etat = suites[[j]]$etat, stringsAsFactors = FALSE)))
    rownames(v) <- NULL
    attr(v, "nom") <- attr(tables[[cle]], "nom", exact = TRUE)
    attr(v, "statut") <- attr(tables[[cle]], "statut", exact = TRUE)
    v
  }), cles)
}

# Suites des q_x de comparaison de chaque ligne sous la lecture fermee
# (#529 ; ADR 0024, points 8.3 et 8.4) : NULL pour une ligne dont le couple
# (table, sexe lu) n'est pas fermé ; sinon, comme series_comparaison(), une
# liste nommée « NA » (table du moment) de list(age_min, qx, etat, age_lu) :
# la suite fermée du couple, du premier âge imprimé à l'âge de fin (q = 1
# écrit), ou, sous des décalages, ses q'_x par qx_decales() (fermeture de la
# table imprimée puis lecture décalée, M917) jusqu'au dernier âge dont l'âge
# lu porte une valeur, l'état de chaque âge étant celui de son âge lu. Une
# suite qui ne s'achève pas sur l'âge de fin est une erreur de programmation.
series_fermees_comparaison <- function(p, vues, decalages, cellules, ferme_ligne) {
  lapply(seq_along(p$comparaison), function(i) {
    if (!ferme_ligne[i]) return(NULL)
    vue <- vues[[p$table[i]]]
    s <- p$sexe_table[i]
    j <- vue$sexe == s
    if (p$decalages[i] == DECALAGES_AUCUN) {
      sr <- list(age_min = min(vue$age[j]), qx = vue$qx[j], etat = vue$etat[j], age_lu = NULL)
    } else {
      d <- decalages[[enc2utf8(p$decalages[i])]]
      debut <- min(cellules[[p$domaine[i]]]$age)
      fin <- max(vue$age[j]) - min(d$decalage) + 1L
      q <- qx_decales(vue, d, s, seq.int(debut, max(debut, fin)))
      k <- which(is.na(q$qx))
      n <- if (length(k)) k[1L] - 1L else nrow(q)
      lu <- q$age_lu[seq_len(n)]
      sr <- list(age_min = debut, qx = q$qx[seq_len(n)], etat = vue$etat[j][match(lu, vue$age[j])], age_lu = lu)
    }
    if (!length(sr$etat) || !identical(sr$etat[length(sr$etat)], ETATS_SUITE_FERMEE[["fin_de_table"]]))
      stop("series_fermees_comparaison() : suite ferm\u00e9e sans \u00e2ge de fin (erreur de programmation).", call. = FALSE)
    list("NA" = sr)
  })
}

# Élément `fermetures` du résultat (#529 ; ADR 0024, points 8.4 et 9.1) :
# NULL sous la méthode « aucune » ; sinon une ligne par couple fermé, dans
# l'ordre déclaré, clé (table, sexe_table) : identité de la table (nom,
# statut, lus dans fiche$tables_reference), méthode, âges de raccordement et
# de fin et provenance de l'âge de fin, âges imprimés, ajustement (plage,
# nombre d'âges, paramètres ajustés ; sous Kannisto K1, S(âge de fin) /
# S(x_r) de la loi ajustée, survie_kannisto_controlee(), comme l'étape
# fermeture ; procédure de type Coale-Kisker : âge terminal, force terminale
# et sa provenance, fenêtre de pente, pente au pivot, courbure, nombre d'âges
# de [x_p, x_T] à pente négative, ages_pente_negative_coale_kisker(), sans
# avertissement), discontinuité au raccordement (q_{x_r} / q_{x_r - 1},
# états de ETATS_DISCONTINUITE ; premier_age_plage : x_r est le premier âge
# imprimé), nombres d'âges remplacés et extrapolés.
# Colonnes fixes, NA hors de leur méthode.
element_fermetures_comparaison <- function(p, tables, identites_tables, suites) {
  if (!length(suites)) return(NULL)
  methode <- p$methode_fermeture_comparaison
  ck <- identical(methode, "coale_kisker")
  d <- do.call(rbind, lapply(seq_along(suites), function(k) {
    su <- suites[[k]]; a <- su$ajustement
    cle <- p$fermeture_table[k]; e <- identites_tables[[cle]]
    t <- tables[[cle]]; i <- t$sexe == p$fermeture_sexe_table[k]
    a0 <- as.integer(min(t$age[i]))
    xr <- as.integer(p$fermeture_age_raccordement[k])
    q_avant <- if (xr == a0) NA_real_ else t$qx[i][match(xr - 1L, t$age[i])]
    etat_disc <- if (xr == a0) "premier_age_plage" else if (q_avant == 0) "q_avant_nul" else "produite"
    q_r <- su$qx[match(xr, su$age)]
    na_i <- NA_integer_; na_r <- NA_real_
    data.frame(
      table = cle, sexe_table = p$fermeture_sexe_table[k], nom = e$nom, statut = e$statut, methode = methode,
      age_raccordement = xr, age_fin_table = as.integer(p$fermeture_age_fin_table[k]),
      provenance_age_fin_table = p$fermeture_provenance_age_fin_table[k], premier_age_imprime = a0,
      dernier_age_imprime = as.integer(su$dernier_age_imprime),
      age_min_ajustement = if (ck) na_i else as.integer(p$fermeture_age_min_ajustement[k]),
      age_max_ajustement = if (ck) na_i else as.integer(p$fermeture_age_max_ajustement[k]),
      ages_ajustement = if (ck) na_i else as.integer(a$ages),
      ln_b_estime = if (identical(methode, "kannisto_k1")) a$ln_b else na_r,
      c_estime = if (ck) na_r else a$c,
      r2_centre = if (identical(methode, "denuit_goderniaux")) a$r2_centre else na_r,
      etat_r2 = if (identical(methode, "denuit_goderniaux")) a$etat_r2 else NA_character_,
      survie_loi_fin_sur_raccordement = if (identical(methode, "kannisto_k1"))
        survie_kannisto_controlee(a$ln_b, a$c, xr, as.integer(p$fermeture_age_fin_table[k]),
                                  c(table = cle, sexe_table = p$fermeture_sexe_table[k]), methode) else na_r,
      age_terminal = if (ck) as.integer(a$age_terminal) else na_i,
      force_terminale = if (ck) a$force_terminale else na_r,
      provenance_force_terminale = if (ck) p$fermeture_provenance_force_terminale[k] else NA_character_,
      age_debut_fenetre_pente = if (ck) as.integer(a$age_debut) else na_i,
      age_fin_fenetre_pente = if (ck) as.integer(a$age_fin) else na_i,
      pente_pivot = if (ck) a$pente else na_r, courbure = if (ck) a$courbure else na_r,
      ages_pente_negative = if (ck) length(ages_pente_negative_coale_kisker(a)) else na_i,
      q_raccordement = q_r, q_avant_raccordement = q_avant,
      discontinuite = if (identical(etat_disc, "produite")) q_r / q_avant else na_r,
      etat_discontinuite = etat_disc,
      ages_remplaces = sum(su$etat == ETATS_SUITE_FERMEE[["remplacee"]]),
      ages_extrapoles = sum(su$etat == ETATS_SUITE_FERMEE[["extrapolee"]]),
      stringsAsFactors = FALSE)
  }))
  rownames(d) <- NULL
  d
}

# Fonction d'étape `comparaison` (E2.17 ; ADR 0023 ; #524).
#   finale     : table finale x$table, en valeur (ADR 0023, point 1.3), lue par
#                ses noms (cles, valeurs), sans supposer sexe parmi les clés ;
#   tables     : tables de comparaison citées, par clé (contrôlées par
#                controler_entrees_comparaison()) ;
#   decalages  : objets decalages_age nommés par le plan, par nom (liste vide
#                sans décalage) ;
#   identites_tables : éléments de fiche$tables_reference, par clé (identité
#                recopiée, aucune empreinte calculée ici) ;
#   identites_decalages : éléments de fiche$decalages_age, par nom (NULL sans
#                décalage) ;
#   p          : paramètres de l'étape (plan canonique) ;
#   convention : convention d'âge retenue de l'étape exposition, restituée
#                (réserve R-e d'actuary).
# Refus à l'exécution (module validation ; ADR 0023, point 9.3) :
# comparaison_segment_inconnu (segment déclaré absent de la table finale ;
# les longueurs des désignateurs sont contrôlées au plan, réserve R4) ;
# comparaison_age_hors_table_finale (âge d'une cellule hors des âges du
# segment). Aucun refus d'une table non fermée (M887) : une table de
# comparaison, et la table d'expérience non fermée, sont lues sous la
# convention R1 ; l'état de l'ordre au dernier âge à valeur suit la règle R-a
# (point 5.5) ; une table d'expérience fermée a pour borne omega, aucun q
# implicite n'étant posé en omega + 1 (annotation du 10/12/2026, (a)).
# Tout facteur et toute espérance de vie sont des appels de facteur_rente()
# (module fermeture ; point 6.1) : facteur à la convention déclarée ; e_x,
# échu au taux 0 ; e̊_x, continu au taux 0 ; rentes temporaires par son
# argument duree. Conjonction (point 5.6) : extremum des facteurs (et des
# espérances), cellule par cellule, dans le sens de la nature, première table
# dans l'ordre du plan en cas d'égalité exacte (ex_aequo) ; des q_x,
# extremum par âge sur les tables qui ont une valeur (table_extremum,
# ex_aequo ; NA sur les lignes deux à deux). Clé naturelle d'une ligne de
# comparaison (CLE_LIGNE_COMPARAISON, M885 ; constat F1 de la revue finale) :
# qx, ordre_synthese, facteurs, esperances et ecarts portent, après table,
# sexe_table et decalages, recopiés du plan comme dans tables (porteur
# table_comparaison), NA_character_ sous les porteurs table_experience et
# conjonction ; sous la conjonction, qx et ecarts désignent la ligne qui
# atteint l'extremum par table_extremum, sexe_table_extremum et
# decalages_extremum, de même indice (NA ensemble sur les lignes deux à
# deux), première ligne du plan en cas d'égalité exacte, deux lignes de même
# clé de table comprises. Fermeture déclarée d'une table de comparaison
# (#529 ; ADR 0024, point 8.4 ; M917) : la lecture imprimee (convention R1)
# est toujours restituée, inchangée ; une ligne dont le couple (table, sexe
# lu) est déclaré fermé est lue aussi sous la lecture fermee (colonne de clé
# lecture, après decalages, dans qx, ordre_synthese, facteurs, esperances et
# ecarts ; NA_character_ sous le porteur table_experience, imprimee sous la
# conjonction, aucune conjonction sous fermee) : q = 1 écrit à l'âge de fin
# L_B, aucune marque R1 côté comparaison, âges y de x0 à max(L_A, L_B) ;
# colonne etat_comparaison de qx (ETATS_SUITE_FERMEE, état de l'âge lu ; NA
# sans valeur, et sous les porteurs table_experience et conjonction) ;
# colonne lue_fermee de tables ; élément fermetures
# (element_fermetures_comparaison()) ; ligne lecture_fermee des statuts,
# toujours présente ; colonne regle_lecture_imprimee de tables
# (REGLE_LECTURE_IMPRIMEE) ; colonne age_fin_cellules de facteurs (âge de fin,
# sur l'axe d'âge des cellules, de la suite lue fermée (décalage appliqué ; ω
# de la table d'expérience fermée sous table_experience) ; NA sous la
# convention R1 ; distinct de fermetures$age_fin_table sous décalage). Rend
# list(parametres, resultat (comparaisons, tables, decalages, fermetures
# (NULL sous la méthode « aucune »), qx, ordre_synthese,
# zone_fermee_experience (NULL si aucune comparaison ne porte sur une table
# fermée), facteurs, esperances, ecarts, statuts), diagnostics,
# avertissements).
calculer_comparaison <- function(finale, tables, decalages, identites_tables, identites_decalages, p, convention) {
  cles <- finale$cles
  v <- finale$valeurs
  n_l <- length(p$comparaison)
  # Désignateurs et segments (point 2.1 : cle_sexe si sexe est une clé de la
  # table finale, character(0) sinon ; de même cle_segment).
  # Longueurs contrôlées au plan contre les clés déduites du plan
  # (controler_designateurs_comparaison(), réserve R4) : un écart ici est une
  # erreur de programmation.
  designateurs <- c(sexe = "cle_sexe", segment = "cle_segment")
  if (any(vapply(names(designateurs), function(k) (k %in% cles) != (length(p[[designateurs[[k]]]]) == n_l), NA)))
    stop("calculer_comparaison() : désignateurs discordants des clés de x$table (erreur de programmation).",
         call. = FALSE)
  ligne_segment <- function(i) {
    sel <- rep(TRUE, nrow(v))
    for (k in names(designateurs)) if (k %in% cles) sel <- sel & v[[k]] == p[[designateurs[[k]]]][i]
    which(sel)
  }
  rangs <- lapply(seq_len(n_l), ligne_segment)
  inconnus <- which(lengths(rangs) == 0L)
  if (length(inconnus)) {
    i <- inconnus[1L]
    refuser("validation", "comparaison_segment_inconnu",
            formuler("Comparaison « %s » : segment déclaré (%s) absent de la table finale.", citer(p$comparaison[i]),
                     paste(formuler("%s = « %s »", citer(names(designateurs)[names(designateurs) %in% cles]),
                                    citer(vapply(designateurs[names(designateurs) %in% cles],
                                                 function(d) p[[d]][i], ""))), collapse = ", ")),
            list(comparaison = p$comparaison[i]))
  }
  cellules <- cellules_domaines(p)
  # Âges des cellules dans ceux du segment de la table finale.
  for (i in seq_len(n_l)) {
    a <- v$age[rangs[[i]]]
    hors <- setdiff(cellules[[p$domaine[i]]]$age, a)
    if (length(hors))
      refuser("validation", "comparaison_age_hors_table_finale",
              formuler(paste("Comparaison « %s » : âge(s) %s des cellules du domaine « %s » hors des âges du segment de",
                             "la table finale (%d à %d) ; la table d'expérience n'est pas prolongée."),
                       citer(p$comparaison[i]), paste(formuler("%d", sort(hors)), collapse = ", "), citer(p$domaine[i]),
                       min(a), max(a)),
              list(comparaison = p$comparaison[i], ages = sort(hors), ages_table = range(a)))
  }
  series <- series_comparaison(p, tables, decalages, cellules)
  # Fermetures déclarées (#529 ; ADR 0024, points 8.3 et 8.4) : suites fermées
  # des couples (table, sexe lu), vues fermées par clé de table, suites fermées
  # de chaque ligne qui cite un couple fermé (NULL sinon), table imprimée puis
  # lecture décalée (M917).
  if (!chaine_unique(p$methode_fermeture_comparaison))
    stop("calculer_comparaison() : methode_fermeture_comparaison absente du plan (erreur de programmation).",
         call. = FALSE)
  suites <- suites_fermees_comparaison(p, tables)
  couples <- if (length(suites)) paste(p$fermeture_table, p$fermeture_sexe_table, sep = "\r") else character(0)
  ferme_ligne <- paste(p$table, p$sexe_table, sep = "\r") %in% couples
  series_f <- series_fermees_comparaison(p, vues_fermees_comparaison(p, tables, suites), decalages, cellules,
                                         ferme_ligne)
  LEC <- LECTURES_COMPARAISON
  ids <- unique(p$comparaison)
  # Accumulateurs des éléments du résultat, une liste de data.frame par élément.
  acc <- list(comparaisons = list(), tables = list(), qx = list(), ordre_synthese = list(),
              zone_fermee_experience = list(), facteurs = list(), esperances = list(), ecarts = list())
  ajouter <- function(el, d) acc[[el]][[length(acc[[el]]) + 1L]] <<- d
  for (id in ids) {
    li <- which(p$comparaison == id)
    lf <- li[ferme_ligne[li]]
    i1 <- li[1L]
    nature <- p$nature[i1]; dom <- p$domaine[i1]
    inf <- SENS_COMPARAISON[[nature]] == "inferieur_ou_egal"
    extremum <- if (inf) max else min
    cel <- cellules[[dom]]
    n_c <- nrow(cel)
    taux <- if (dom == "tarif") p$taux_tarif else p$taux_provisions
    durees <- if (nature == "rente_viagere" && dom == "tarif") c(NA, as.integer(p$durees)) else NA_integer_
    n_d <- length(durees); n_t <- length(taux)
    paiement <- p$convention_paiement
    # Table d'expérience : suite du segment, fermeture (dernière ligne à l'état
    # fin_de_table, q_omega = 1 écrit) ou convention R1.
    r <- rangs[[i1]]
    a_min_A <- v$age[r][1L]; qA <- v$qx[r]; etat_A <- v$etat[r]
    dernier_A <- v$age[r][length(r)]
    fermee <- identical(etat_A[length(r)], "fin_de_table")
    L_A <- if (fermee) dernier_A else dernier_A + 1L
    # Zone fermée en regard (#434) : premier âge du segment dont l'état est
    # celui d'une zone fermée (remplacee, extrapolee, fin_de_table ; sous une
    # table unique, réunion des zones fermées des sexes contributeurs, lue
    # dans valeurs$etat), et omega ; NA pour une table non fermée. Lus dans
    # x$table, jamais recalculés.
    debut_zone_A <- if (fermee) min(v$age[r][etat_A %in% ETATS_TABLE_FINALE[ETATS_TABLE_FINALE != "estimee"]])
                    else NA_integer_
    fin_table_A <- if (fermee) dernier_A else NA_integer_
    # Facteurs d'une suite (q, a0) aux âges `ages` : tableau âges x durées x
    # taux, survie, troncature (âges x durées ; NA en viager).
    facteurs_suite <- function(q, a0, ages) {
      val <- array(NA_real_, c(length(ages), n_d, n_t)); tr <- matrix(NA, length(ages), n_d)
      surv <- NULL
      for (j in seq_len(n_d)) {
        f <- facteur_rente(q, a0, ages, taux, paiement, if (!is.na(durees[j])) durees[j])
        val[, j, ] <- f$valeur
        if (!is.na(durees[j])) tr[, j] <- f$tronquee
        surv <- f$survie_derniere
      }
      list(val = val, tronquee = tr, survie = surv,
           e = facteur_rente(q, a0, ages, 0, "echu")$valeur[, 1L],
           eo = facteur_rente(q, a0, ages, 0, "continu")$valeur[, 1L])
    }
    fA <- facteurs_suite(qA, a_min_A, cel$age)
    # Tables de comparaison : facteurs par génération des cellules, sous la
    # lecture imprimee (`sr` : series) ou fermee (series_f) ; L : sous la
    # lecture imprimee, dernier âge à valeur au sens de R1, c'est-à-dire
    # premier âge sans q_x (âge qui suit le dernier q_x, q = 1 implicite),
    # restitué dans facteurs$dernier_age_valeur ; sous la lecture fermee,
    # dernier âge de la suite (q = 1 écrit), restitué dans
    # facteurs$age_fin_cellules, dernier_age_valeur valant NA (M954).
    cle_g <- function(sr) if (identical(names(sr), "NA")) rep("NA", n_c) else as.character(cel$generation)
    facteurs_ligne <- function(sr, ecrite) {
      kg <- cle_g(sr)
      val <- array(NA_real_, c(n_c, n_d, n_t)); tr <- matrix(NA, n_c, n_d)
      surv <- e <- eo <- numeric(n_c); L <- integer(n_c)
      for (g in unique(kg)) {
        k <- which(kg == g); s <- sr[[g]]
        f <- facteurs_suite(s$qx, s$age_min, cel$age[k])
        val[k, , ] <- f$val; tr[k, ] <- f$tronquee; surv[k] <- f$survie; e[k] <- f$e; eo[k] <- f$eo
        L[k] <- as.integer(s$age_min + length(s$qx) - ecrite)
      }
      list(val = val, tronquee = tr, survie = surv, e = e, eo = eo, L = L)
    }
    fB <- lapply(li, function(i) facteurs_ligne(series[[i]], FALSE))
    fBf <- lapply(lf, function(i) facteurs_ligne(series_f[[i]], TRUE))
    multiple <- length(li) > 1L
    # États de l'ordre par (ligne, génération, âge), sur [x0_g, Ymax_g].
    gens <- unique(cel$generation)
    cle_gen <- function(g) if (is.na(g)) "NA" else as.character(g)
    suite_g <- function(sr, g) sr[[if (identical(names(sr), "NA")) "NA" else cle_gen(g)]]
    # Côté table d'expérience sur les âges y.
    cote_A <- function(y) {
      qA_y <- ifelse(y <= dernier_A, qA[pmin(y, dernier_A) - a_min_A + 1L], NA_real_)
      eA_y <- ifelse(y <= dernier_A, etat_A[pmin(y, dernier_A) - a_min_A + 1L], NA_character_)
      qtA <- qA_y; if (!fermee) qtA[y == L_A] <- 1
      list(q = qA_y, e = eA_y, qt = qtA)
    }
    # Ligne deux à deux de la ligne i du plan, suite s, sous la lecture
    # imprimee (ecrite FALSE : q = 1 implicite R1 au premier âge sans q_x,
    # L_B) ou fermee (ecrite TRUE : q = 1 écrit au dernier âge, L_B, aucune
    # marque R1 ; ADR 0024, point 8.4).
    ligne_qx <- function(i, s, ecrite, g, y, A) {
      Lv <- as.integer(s$age_min + length(s$qx))
      L_B <- Lv - ecrite
      k <- pmin(pmax(y - s$age_min + 1L, 1L), length(s$qx))
      qB_y <- ifelse(y < Lv, s$qx[k], NA_real_)
      lu <- if (is.null(s$age_lu)) rep(NA_integer_, length(y))
            else ifelse(y < Lv, s$age_lu[k], NA_integer_)
      etat_B <- if (ecrite) ifelse(y < Lv, s$etat[k], NA_character_)
                else ifelse(y < Lv, ETATS_SUITE_FERMEE[["imprimee"]], NA_character_)
      qtB <- qB_y; if (!ecrite) qtB[y == L_B] <- 1
      Lmin <- min(L_A, L_B)
      compare <- if (inf) A$qt <= qtB else A$qt >= qtB
      E <- ETATS_ORDRE_COMPARAISON
      etat <- ifelse(y > Lmin, E[["sans_valeur"]], ifelse(compare, E[["ordre"]], E[["rupture"]]))
      data.frame(porteur = PORTEURS_COMPARAISON[["table_comparaison"]], comparaison = id, table = p$table[i],
                 sexe_table = p$sexe_table[i], decalages = p$decalages[i],
                 lecture = LEC[[if (ecrite) "fermee" else "imprimee"]], generation = g, age = y,
                 qx_experience = A$q, etat_experience = A$e, qx_comparaison = qB_y,
                 age_lu = as.integer(lu), etat_comparaison = etat_B, ecart = A$q - qB_y, etat_ordre = etat,
                 r1_implicite_experience = !fermee & y == L_A & y <= Lmin,
                 r1_implicite_comparaison = if (ecrite) rep(FALSE, length(y)) else y == L_B & y <= Lmin,
                 table_extremum = NA_character_, sexe_table_extremum = NA_character_, decalages_extremum = NA_character_,
                 ex_aequo = NA, stringsAsFactors = FALSE)
    }
    # Synthèse de l'ordre d'une ligne (avis d'actuary-approfondi du
    # 10/12/2026, point 4), sur les états âge par âge.
    synthese <- function(d, g, x0) {
      avec <- which(d$etat_ordre != ETATS_ORDRE_COMPARAISON[["sans_valeur"]])
      ruptures <- d$age[d$etat_ordre == ETATS_ORDRE_COMPARAISON[["rupture"]]]
      L <- if (length(avec)) d$age[max(avec)] else NA_integer_
      kL <- if (length(avec)) max(avec) else NA_integer_
      rupture_L <- !is.na(kL) && d$etat_ordre[kL] == ETATS_ORDRE_COMPARAISON[["rupture"]]
      data.frame(
        porteur = d$porteur[1L], comparaison = id, table = d$table[1L], sexe_table = d$sexe_table[1L],
        decalages = d$decalages[1L], lecture = d$lecture[1L], generation = g, age_debut = x0,
        dernier_age_ordre = L, nombre_ruptures = length(ruptures),
        premier_age_defaut = if (length(ruptures)) min(ruptures) else NA_integer_,
        dernier_age_defaut = if (length(ruptures)) max(ruptures) else NA_integer_,
        age_debut_zone_fermee = debut_zone_A, age_fin_table_experience = fin_table_A,
        ordre_tenu_a_partir_de = if (rupture_L) NA_integer_ else if (length(ruptures)) max(ruptures) + 1L else x0,
        rupture_r1 = rupture_L && (d$r1_implicite_experience[kL] || d$r1_implicite_comparaison[kL]),
        stringsAsFactors = FALSE)
    }
    etats <- list(); etats_f <- list()
    for (g in gens) {
      kgen <- which(cel$generation %in% g)
      x0 <- min(cel$age[kgen])
      Ls <- vapply(seq_along(li), function(m) {
        s <- suite_g(series[[li[m]]], g)
        as.integer(s$age_min + length(s$qx))
      }, 0L)
      y <- seq.int(x0, max(L_A, Ls))
      A <- cote_A(y)
      qA_y <- A$q; eA_y <- A$e
      par_ligne <- lapply(seq_along(li), function(m) ligne_qx(li[m], suite_g(series[[li[m]]], g), FALSE, g, y, A))
      if (multiple) {
        # Conjonction des q_x (réserve R5 d'actuary-approfondi) : par âge,
        # extremum (minimum sous les natures en cas de vie, maximum sous le
        # décès) pris sur les tables qui ont une valeur, première table dans
        # l'ordre du plan qui l'atteint (table_extremum), ex_aequo si plusieurs
        # l'atteignent exactement ; NA si aucune table n'a de valeur. Lecture
        # imprimee seule (aucune conjonction sous la lecture fermee, ADR 0024,
        # point 8.4).
        qmat <- matrix(vapply(par_ligne, function(d) d$qx_comparaison, numeric(length(y))), nrow = length(y))
        rang_q <- apply(qmat, 1L, function(z) if (all(is.na(z))) NA_integer_
                                              else if (inf) which.min(z) else which.max(z))
        qc <- qmat[cbind(seq_len(length(y)), rang_q)]
        ex_q <- ifelse(is.na(qc), NA, rowSums(qmat == qc, na.rm = TRUE) > 1L)
        emat <- matrix(vapply(par_ligne, function(d) d$etat_ordre, character(length(y))), nrow = length(y))
        etat_c <- apply(emat, 1L, agreger_etats_ordre)
        # Marques R1 de la conjonction (constat C1 de l'audit) : à chaque âge,
        # seules comptent les lignes deux à deux qui déterminent l'état de la
        # conjonction (celles en rupture si elle est en rupture, celles en
        # ordre si elle est en ordre, aucune si elle est sans valeur) ; une
        # marque portée par une autre ligne ne la marque pas. rupture_r1 de la
        # conjonction (ordre_synthese) vaut donc TRUE si et seulement si une
        # même ligne deux à deux est en rupture et marquée R1 au même âge.
        marque <- function(champ) {
          mm <- matrix(vapply(par_ligne, `[[`, logical(length(y)), champ), nrow = length(y))
          rowSums(mm & emat == etat_c) > 0L
        }
        par_ligne[[length(par_ligne) + 1L]] <- data.frame(
          porteur = PORTEURS_COMPARAISON[["conjonction"]], comparaison = id, table = NA_character_,
          sexe_table = NA_character_, decalages = NA_character_, lecture = LEC[["imprimee"]], generation = g,
          age = y, qx_experience = qA_y, etat_experience = eA_y, qx_comparaison = qc, age_lu = NA_integer_,
          etat_comparaison = NA_character_, ecart = qA_y - qc, etat_ordre = etat_c,
          r1_implicite_experience = marque("r1_implicite_experience"),
          r1_implicite_comparaison = marque("r1_implicite_comparaison"),
          table_extremum = p$table[li][rang_q], sexe_table_extremum = p$sexe_table[li][rang_q],
          decalages_extremum = p$decalages[li][rang_q], ex_aequo = ex_q, stringsAsFactors = FALSE)
      }
      # Lignes de lecture fermee (#529 ; ADR 0024, point 8.4) : âges y de x0 à
      # max(L_A, L_B), L_B l'âge de fin de la ligne.
      par_ligne_f <- lapply(lf, function(i) {
        s <- suite_g(series_f[[i]], g)
        yf <- seq.int(x0, max(L_A, as.integer(s$age_min + length(s$qx) - 1L)))
        ligne_qx(i, s, TRUE, g, yf, cote_A(yf))
      })
      for (d in c(par_ligne, par_ligne_f)) {
        ajouter("qx", d)
        ajouter("ordre_synthese", synthese(d, g, x0))
      }
      etats[[cle_gen(g)]] <- par_ligne
      etats_f[[cle_gen(g)]] <- par_ligne_f
    }
    # Fenêtre d'ordre d'une ligne m (de `et`, états par génération), cellule
    # k, durée j (point 5.7 et annotation, (b)) : [x, L] en viager, [x, min(x
    # + n - 2, L)] à échoir et [x, min(x + n - 1, L)] échu ou continu pour n
    # termes ; x + n calculé en double (n peut atteindre
    # .Machine$integer.max, constat C2 de l'audit), le minimum, au plus L,
    # revient en integer ; L = min(L_A, L_B), L_B lu dans `Lb`.
    fenetre <- function(et, Lb, m, k, j) {
      x <- cel$age[k]
      d <- et[[cle_gen(cel$generation[k])]][[m]]
      L <- min(L_A, Lb[k])
      fin <- if (is.na(durees[j])) L
             else min(as.double(x) + as.double(durees[j]) - (if (paiement == "a_echoir") 2 else 1), L)
      list(debut = x, fin = as.integer(fin), etat = agreger_etats_ordre(d$etat_ordre[d$age >= x & d$age <= fin]))
    }
    fenetres <- function(et, fb) lapply(seq_along(fb), function(m) {
      f <- lapply(seq_len(n_c * n_d), function(z) fenetre(et, fb[[m]]$L, m, (z - 1L) %/% n_d + 1L, (z - 1L) %% n_d + 1L))
      list(debut = vapply(f, `[[`, 0L, "debut"), fin = vapply(f, `[[`, 0L, "fin"), etat = vapply(f, `[[`, "", "etat"))
    })
    # Lignes longues (cellule, durée, taux), taux le plus rapide.
    ik <- rep(seq_len(n_c), each = n_d * n_t)
    ij <- rep(rep(seq_len(n_d), each = n_t), n_c)
    ir <- rep(seq_len(n_t), n_d * n_c)
    tableau <- function(val) val[cbind(ik, ij, ir)]
    long_cellules <- function(porteur, table, sexe_table = NA_character_, decalages = NA_character_,
                              lecture = NA_character_)
      data.frame(porteur = porteur, comparaison = id, table = table, sexe_table = sexe_table, decalages = decalages,
                 lecture = lecture, generation = cel$generation[ik],
                 annee = cel$annee[ik], age = cel$age[ik], duree = durees[ij], taux = taux[ir],
                 stringsAsFactors = FALSE)
    ajouter("facteurs", cbind(long_cellules(PORTEURS_COMPARAISON[["table_experience"]], NA_character_),
                              data.frame(facteur = tableau(fA$val),
                                         dernier_age_valeur = if (fermee) NA_integer_ else L_A,
                                         age_fin_cellules = if (fermee) dernier_A else NA_integer_,
                                         survie_derniere = fA$survie[ik], tronquee = fA$tronquee[cbind(ik, ij)])))
    ajouter("esperances", data.frame(porteur = PORTEURS_COMPARAISON[["table_experience"]], comparaison = id,
                                     table = NA_character_, sexe_table = NA_character_, decalages = NA_character_,
                                     lecture = NA_character_, generation = cel$generation, annee = cel$annee,
                                     age = cel$age, esperance_vie_abregee = fA$e, esperance_vie_complete = fA$eo,
                                     stringsAsFactors = FALSE))
    ikj <- (ik - 1L) * n_d + ij
    # Facteurs, espérances et écarts des lignes deux à deux d'une lecture :
    # `lignes` (indices du plan), `fb` (facteurs_ligne()), `fen`
    # (fenetres()) ; sous la lecture fermee, la table est fermée, aucun
    # dernier âge à valeur R1 ; age_fin_cellules : âge de fin, sur l'axe
    # d'âge des cellules, de la suite lue fermée (décalage appliqué ; ω de la
    # table d'expérience fermée sous table_experience) ; NA sous la
    # convention R1 ; distinct de fermetures$age_fin_table sous décalage.
    deux_a_deux <- function(lignes, fb, fen, ecrite) {
      lec <- LEC[[if (ecrite) "fermee" else "imprimee"]]
      for (m in seq_along(lignes)) {
        i <- lignes[m]; b <- fb[[m]]
        ajouter("facteurs", cbind(long_cellules(PORTEURS_COMPARAISON[["table_comparaison"]], p$table[i],
                                                p$sexe_table[i], p$decalages[i], lec),
                                  data.frame(facteur = tableau(b$val),
                                             dernier_age_valeur = if (ecrite) NA_integer_ else b$L[ik],
                                             age_fin_cellules = if (ecrite) b$L[ik] else NA_integer_,
                                             survie_derniere = b$survie[ik], tronquee = b$tronquee[cbind(ik, ij)])))
        ajouter("esperances", data.frame(porteur = PORTEURS_COMPARAISON[["table_comparaison"]], comparaison = id,
                                         table = p$table[i], sexe_table = p$sexe_table[i],
                                         decalages = p$decalages[i], lecture = lec,
                                         generation = cel$generation, annee = cel$annee, age = cel$age,
                                         esperance_vie_abregee = b$e, esperance_vie_complete = b$eo,
                                         stringsAsFactors = FALSE))
        ajouter("ecarts", cbind(long_cellules(PORTEURS_COMPARAISON[["table_comparaison"]], p$table[i],
                                              p$sexe_table[i], p$decalages[i], lec),
                                data.frame(facteur_experience = tableau(fA$val), facteur_comparaison = tableau(b$val),
                                           ecart = tableau(fA$val) - tableau(b$val),
                                           rapport = rapport_facteurs(tableau(fA$val), tableau(b$val)),
                                           ordre_fenetre = fen[[m]]$etat[ikj], fenetre_debut = fen[[m]]$debut[ikj],
                                           fenetre_fin = fen[[m]]$fin[ikj], table_extremum = NA_character_,
                                           sexe_table_extremum = NA_character_, decalages_extremum = NA_character_,
                                           ex_aequo = NA, stringsAsFactors = FALSE)))
      }
    }
    fen <- fenetres(etats, fB)
    deux_a_deux(li, fB, fen, FALSE)
    if (multiple) {
      # Conjonction : extremum par cellule, première table dans l'ordre du plan.
      vals <- lapply(fB, function(b) tableau(b$val))
      vm <- matrix(unlist(vals), ncol = length(li))
      rang_ext <- apply(vm, 1L, function(z) if (inf) which.max(z) else which.min(z))
      fc <- vm[cbind(seq_len(nrow(vm)), rang_ext)]
      ex <- rowSums(vm == fc) > 1L
      choisir <- function(champ) vapply(seq_along(rang_ext), function(z) fB[[rang_ext[z]]][[champ]][ik[z]],
                                        if (champ == "L") 0L else 0)
      tr_c <- vapply(seq_along(rang_ext), function(z) fB[[rang_ext[z]]]$tronquee[ik[z], ij[z]], NA)
      ajouter("facteurs", cbind(long_cellules(PORTEURS_COMPARAISON[["conjonction"]], NA_character_,
                                              lecture = LEC[["imprimee"]]),
                                data.frame(facteur = fc, dernier_age_valeur = choisir("L"), age_fin_cellules = NA_integer_,
                                           survie_derniere = choisir("survie"), tronquee = tr_c)))
      em <- matrix(unlist(lapply(fB, `[[`, "e")), ncol = length(li))
      eom <- matrix(unlist(lapply(fB, `[[`, "eo")), ncol = length(li))
      ajouter("esperances", data.frame(porteur = PORTEURS_COMPARAISON[["conjonction"]], comparaison = id,
                                       table = NA_character_, sexe_table = NA_character_,
                                       decalages = NA_character_, lecture = LEC[["imprimee"]],
                                       generation = cel$generation, annee = cel$annee, age = cel$age,
                                       esperance_vie_abregee = apply(em, 1L, extremum),
                                       esperance_vie_complete = apply(eom, 1L, extremum), stringsAsFactors = FALSE))
      etat_c <- vapply(seq_along(ikj), function(z)
        agreger_etats_ordre(vapply(fen, function(f) f$etat[ikj[z]], "")), "")
      fin_c <- vapply(seq_along(ikj), function(z) max(vapply(fen, function(f) f$fin[ikj[z]], 0L)), 0L)
      ajouter("ecarts", cbind(long_cellules(PORTEURS_COMPARAISON[["conjonction"]], NA_character_,
                                            lecture = LEC[["imprimee"]]),
                              data.frame(facteur_experience = tableau(fA$val), facteur_comparaison = fc,
                                         ecart = tableau(fA$val) - fc, rapport = rapport_facteurs(tableau(fA$val), fc),
                                         ordre_fenetre = etat_c, fenetre_debut = cel$age[ik], fenetre_fin = fin_c,
                                         table_extremum = p$table[li][rang_ext],
                                         sexe_table_extremum = p$sexe_table[li][rang_ext],
                                         decalages_extremum = p$decalages[li][rang_ext], ex_aequo = ex,
                                         stringsAsFactors = FALSE)))
    }
    # Lecture fermee (#529), après la lecture imprimee et sa conjonction.
    if (length(lf)) deux_a_deux(lf, fBf, fenetres(etats_f, fBf), TRUE)
    seg <- v[r[1L], cles, drop = FALSE]
    rownames(seg) <- NULL
    # Lignes de x$table$zone_fermee du segment (#434), colonnes recopiées :
    # une ligne sous une table par segment, une par sexe contributeur sous
    # une table unique (colonne sexe de zone_fermee, hors des clés ; NA si
    # sexe est une clé de x$table).
    # Un segment à l'état fin_de_table sans ligne de zone_fermee (ou une
    # zone_fermee NULL) rompt l'invariant (ix) de controler_table_finale() :
    # erreur de programmation, jamais un résultat vide.
    if (fermee) {
      zf <- finale$zone_fermee
      if (!is.data.frame(zf))
        stop(paste("calculer_comparaison() : x$table$zone_fermee absent ou non tabulaire alors qu'un segment est à",
                   "l'état fin_de_table (invariant (ix) de controler_table_finale() ; erreur de programmation)."),
             call. = FALSE)
      kz <- rep(TRUE, nrow(zf))
      for (k in cles) kz <- kz & zf[[k]] == seg[[k]]
      kz <- which(kz)
      if (!length(kz))
        stop(paste("calculer_comparaison() : aucune ligne de x$table$zone_fermee pour un segment à l'état",
                   "fin_de_table (invariant (ix) de controler_table_finale() ; erreur de programmation)."),
             call. = FALSE)
      ajouter("zone_fermee_experience", data.frame(
        comparaison = rep(id, length(kz)),
        sexe = if (!"sexe" %in% cles && "sexe" %in% names(zf)) zf$sexe[kz] else rep(NA_character_, length(kz)),
        methode = zf$methode[kz], age_raccordement = zf$age_raccordement[kz], age_fin_table = zf$age_fin_table[kz],
        stringsAsFactors = FALSE))
    }
    ajouter("comparaisons", cbind(data.frame(comparaison = id, stringsAsFactors = FALSE), seg,
                                  data.frame(nature = nature, domaine = dom, sens = SENS_COMPARAISON[[nature]],
                                             nombre_tables = length(li), conjonction = multiple,
                                             cellules = if (dom == "tarif") p$cellules_tarif else p$cellules_provisions,
                                             convention_paiement = paiement, convention_age = convention,
                                             etat_experience = if (fermee) "fermee" else "non_fermee_convention_r1",
                                             age_fin_table_experience = if (fermee) dernier_A else NA_integer_,
                                             dernier_age_valeur_experience = if (fermee) NA_integer_ else L_A,
                                             stringsAsFactors = FALSE)))
    for (i in li) {
      t <- tables[[p$table[i]]]
      e <- identites_tables[[p$table[i]]]
      cs <- if (length(p$cle_sexe)) p$cle_sexe[i] else NA_character_
      ajouter("tables", data.frame(
        comparaison = id, table = p$table[i], sexe_table = p$sexe_table[i], nom = e$nom, statut = e$statut,
        source = e$source, representation = e$representation, empreinte = e$empreinte,
        axe_temporel = axe_temporel_table(t), decalages = p$decalages[i],
        decalages_appliques = p$decalages[i] != DECALAGES_AUCUN, regle_lecture_imprimee = REGLE_LECTURE_IMPRIMEE,
        lue_fermee = ferme_ligne[i],
        regle_comparaison = regle_comparaison_table(t), designation_sexe = designation_sexe_table(t),
        sexe_concordant = if (!is.na(cs) && cs %in% MODALITES_SEXE && p$sexe_table[i] %in% MODALITES_SEXE)
                            cs == p$sexe_table[i] else NA,
        stringsAsFactors = FALSE))
    }
  }
  empiler <- function(l) { d <- do.call(rbind, l); rownames(d) <- NULL; d }
  noms_d <- enc2utf8(unique(p$decalages[p$decalages != DECALAGES_AUCUN]))
  bandes <- if (length(noms_d)) empiler(lapply(sort(noms_d, method = "radix"), function(nm) {
    d <- decalages[[nm]]; e <- identites_decalages[[nm]]
    data.frame(nom = nm, table = e$table, age_min = d$age_min, age_max = d$age_max, decalage = d$decalage,
               source = e$source, representation = e$representation, empreinte = e$empreinte, stringsAsFactors = FALSE)
  }))
  statuts <- STATUTS_COMPARAISON
  if (marge_par_quantile(finale$marge$echelle[1L]))
    statuts$statut <- variante_marge_quantile(statuts$statut,
                                              "sous une marge non neutre, \u00e9cart d\u00e9clar\u00e9 \u00e0 l'estimation, non estimation",
                                              paste("sous la marge par quantile, transformation de la table avant marge par",
                                                    "un facteur calcul\u00e9, non estimation"))
  resultat <- list(comparaisons = empiler(acc$comparaisons), tables = empiler(acc$tables), decalages = bandes,
                   fermetures = element_fermetures_comparaison(p, tables, identites_tables, suites),
                   qx = empiler(acc$qx), ordre_synthese = empiler(acc$ordre_synthese),
                   zone_fermee_experience = if (length(acc$zone_fermee_experience)) empiler(acc$zone_fermee_experience),
                   facteurs = empiler(acc$facteurs),
                   esperances = empiler(acc$esperances), ecarts = empiler(acc$ecarts),
                   statuts = rbind(statuts, STATUT_LECTURE_FERMEE))
  list(parametres = c(p, list(convention_age = convention)),
       resultat = resultat,
       diagnostics = list(nombre_comparaisons = length(ids), nombre_lignes = n_l,
                          nombre_cellules_tarif = nrow(cellules$tarif), nombre_cellules_provisions = nrow(cellules$provisions)),
       avertissements = avertissements_vides())
}

# --- suivi d'expérience (E2.18 ; ADR 0029 ; #658) --------------------------------
#
# Comparaison d'une table existante, la table suivie, aux événements d'une
# période de suivi. Notations de l'en-tête du module. Appelée par la seule
# orchestration de suivre_experience() ; construire_table() n'emploie rien de
# cette section. La validation refuse une cellule qu'elle ne peut pas comparer ;
# le suivi la compte, par table et par motif (ADR 0029, point 7). Une fonction par
# table du résultat (lignes_suivi(), intervalles_suivi(), structure_suivi(),
# lignes_exclues_suivi(), #659 ; ages_suivi(), tests_suivi(), #660), assemblées par
# calculer_suivi().

# Listes fermées du bloc `suivi` du plan (ADR 0029, points 3.1 et 8.1).
ORIGINES_TABLE_SUIVIE <- c("reference", "construction")
MARGES_TABLE_SUIVIE <- c("sans_marge", "avec_marge", "non_declare")
RECOUVREMENTS_SUIVI <- c("aucun", "chevauchement", "inconnu")

# États d'une cellule sous une table (ADR 0029, point 7.3), lus dans cet ordre :
# sans_exposition est hors de l'identité, retenue est la seule comparée, les
# autres sont les motifs de non-comparaison. MOTIFS_SANS_VALEUR_SUIVI, même rang :
# sous une table de génération, l'année de naissance est jugée d'abord, l'âge
# ensuite, à l'intérieur de cette année. generation_hors_table : pour cette modalité
# des clés, la table n'a aucune valeur pour l'année de naissance, quel que soit l'âge ;
# age_hors_table : elle en a pour cette année de naissance, mais pas à cet âge. Sous une
# table du moment, seul age_hors_table existe (motifs_suivi()).
CLE_GENERATION_SUIVI <- "generation"
MOTIFS_SANS_VALEUR_SUIVI <- c("age_hors_table", "generation_hors_table")
MOTIFS_NON_COMPARES_SUIVI <- c(MOTIFS_SANS_VALEUR_SUIVI, "evenement_sans_exposition", "taux_table_egal_un",
                               "evenement_sous_taux_nul", "taux_table_nul")
ETATS_CELLULE_SUIVI <- c("sans_exposition", MOTIFS_NON_COMPARES_SUIVI, "retenue")

# Motifs de non-comparaison possibles sous une table d'axe `axe` (« aucun » ou
# « generation »), dans l'ordre de la liste fermée.
motifs_suivi <- function(axe)
  if (identical(axe, "generation")) MOTIFS_NON_COMPARES_SUIVI else setdiff(MOTIFS_NON_COMPARES_SUIVI, "generation_hors_table")

# Définition des attendus (mention D de l'avis d'actuary-approfondi du
# 30/12/2026, § 3), restituée dans suivi/parametres/definition_attendus.
DEFINITION_ATTENDUS_SUIVI <- texte_moteur(paste(
  "D\u00e9c\u00e8s attendus : dans chaque cellule compar\u00e9e, exposition observ\u00e9e pendant la p\u00e9riode de suivi, multipli\u00e9e par la",
  "force de mortalit\u00e9 de la table, \u2212ln(1 \u2212 q) ; puis somme. Ce nombre n'est pas une pr\u00e9vision faite avant la p\u00e9riode.",
  "Les d\u00e9c\u00e8s sont compt\u00e9s selon l'unit\u00e9 d'observation d\u00e9clar\u00e9e. Les cellules non compar\u00e9es sont d\u00e9compt\u00e9es \u00e0 part."))
# Phrase ajoutée à cette définition sous une table de génération (#663 ; textes de
# cet axe : actuary, visés par regulatory, 02/01/2027).
COMPLEMENT_ATTENDUS_GENERATION <- texte_moteur(paste(
  "Sous cette table de génération, le taux q est lu à l'âge et à l'année de naissance de la cellule, sans déduction ;",
  "l'année de naissance est l'année civile de la date de naissance."))

# Statuts des grandeurs produites (spécification, § 4.1 : descriptives, sans loi ;
# textes d'actuary) ; la ligne de la table avant marge n'est restituée que si
# cette table est connue, celle des bornes que si elles sont produites.
STATUTS_SUIVI <- texte_moteur(data.frame(
  grandeur = c("cellules/exposition_centrale", "cellules/evenements", "cellules/attendus", "cellules/attendus_avant_marge",
               "non_compares", "parametres/deces_construction", "lignes", "lignes/bornes", "ages", "ages/fluctuation",
               "intervalles", "tests", "structure", "lignes_exclues"),
  statut = c("descriptif : exposition centrale observée pendant la période de suivi",
             paste("descriptif : décompte exact des décès des lignes conservées, pendant la période de suivi, cellules non",
                   "comparées comprises"),
             rep(paste("descriptif : exposition observ\u00e9e multipli\u00e9e par la force de mortalit\u00e9 de la table, \u2212ln(1 \u2212 q), sans loi",
                       "suppos\u00e9e ; valeur manquante sans valeur de table ou sous q = 1 expos\u00e9"), 2L),
             "descriptif : décomptes exacts de cellules et d'événements ; exposition sommée en double précision",
             paste("descriptif : décès observés pendant la construction ; au plus ce nombre a servi à l'estimation ; valeur",
                   "manquante si inconnu"),
             paste("descriptif : exposition, décès observés, décès attendus, écart (observés moins attendus) et rapport des décès",
                   "observés aux décès attendus (SMR), sur les cellules comparées"),
             paste("bornes du rapport et de l'écart : exactes et conservatrices si les décès observés suivent une loi de Poisson,",
                   "unités d'observation indépendantes et exposition tenue pour fixe ; asymptotiques sous le modèle de survie. Si",
                   "l'écart varie d'une cellule à l'autre, l'intervalle porte sur sa moyenne pondérée par les décès attendus. Il ne",
                   "mesure que l'aléa des décès du suivi : il tient la table pour exacte et ne comprend pas l'incertitude de son",
                   "estimation"),
             paste("descriptif : exposition, décès observés, décès attendus, écart et rapport, par âge et par modalité que la",
                   "table distingue, sur les cellules comparées, toutes années réunies"),
             paste("exact sous l'hypoth\u00e8se test\u00e9e, exposition tenue pour fixe : quantiles de la loi de Poisson dont la moyenne est",
                   "le nombre de d\u00e9c\u00e8s attendus. Les bornes portent sur le nombre de d\u00e9c\u00e8s observ\u00e9s, non sur le rapport. Elles",
                   "valent \u00e2ge par \u00e2ge, non pour tous les \u00e2ges ensemble : sous cette hypoth\u00e8se, le nombre moyen d'\u00e2ges hors de",
                   "leurs bornes ne d\u00e9passe pas le nombre d'\u00e2ges multipli\u00e9 par (1 \u2212 niveau)"),
             paste("descriptif : d\u00e9comptes des intervalles rendus. Plafond exact : nombre d'intervalles compt\u00e9s multipli\u00e9 par",
                   "(1 \u2212 niveau) ; si la mortalit\u00e9 est celle de la table dans chaque cellule, le nombre moyen d'intervalles qui",
                   "excluent 1 ne le d\u00e9passe pas, sous la loi de Poisson \u00e0 exposition fixe. Des lignes se recoupent ou portent les",
                   "m\u00eames cellules : leurs intervalles ne sont pas ind\u00e9pendants"),
             paste("tests sur le cumul des années, cellules comparées de la table testée ; statut de chaque grandeur dans la",
                   "colonne statut. L'erreur de Monte-Carlo ne mesure que l'effet du nombre fini de réplications, non l'aléa des",
                   "décès"),
             paste("descriptif : exposition reçue, cellules non comparées comprises, pour le suivi et, si elle est connue, pour la",
                   "construction ; décès attendus sous la table suivie, sur les cellules comparées"),
             paste("descriptif : décès déclarés par les lignes exclues, non ajoutés aux décès observés ; une ligne individuelle",
                   "compte pour un décès, un agrégat pour ses événements, sauf si leur nombre est illisible ou hors de la",
                   "plage des entiers : la ligne est alors d'issue inconnue. Un décès porté par plusieurs lignes compte",
                   "plusieurs fois ; une ligne à deux motifs compte sous chacun, une fois au total")),
  stringsAsFactors = FALSE))
# Statuts qui remplacent ceux de même nom sous une table de génération.
STATUTS_GENERATION_SUIVI <- texte_moteur(c(
  ages = paste("descriptif : exposition, décès observés, décès attendus, écart et rapport, par âge, et par sexe si la table les",
               "distingue, sur les cellules comparées, toutes années et toutes années de naissance réunies"),
  tests = paste("tests sur le cumul des années et des années de naissance, cellules comparées de la table testée ; statut de",
                "chaque grandeur dans la colonne statut. L'erreur de Monte-Carlo ne mesure que l'effet du nombre fini de",
                "réplications, non l'aléa des décès")))

# États des âges de la table qui ont leur ligne, si elle porte une zone fermée
# (spécification, § 5) ; fin_de_table (q = 1) n'est jamais comparé.
ETATS_AGE_SUIVI <- c("estimee", "remplacee", "extrapolee")
# États d'une ligne (lignes_suivi()), du plafond (intervalles_suivi()), de la
# comparaison de structure (structure_suivi()) et des bornes de fluctuation par âge
# (ages_suivi(), calculer_suivi()), listes fermées (ADR 0029, seconde annotation du
# 30/12/2026, (q), (t) et (ac)) : en ajouter une valeur demande une annotation, avec
# sa mention au rapport.
ETATS_LIGNES_SUIVI <- c("produite", "recouvrement_declare", "recouvrement_inconnu", "aucune_cellule_comparee")
ETATS_FLUCTUATION_SUIVI <- c("produite", "table_non_testee")
ETATS_PLAFOND_SUIVI <- c("produite", "sans_objet", "sans_intervalle")
ETATS_STRUCTURE_SUIVI <- c("produite", "construction_inconnue", "exposition_centrale_absente", "cle_non_commune")

# États de la table `tests`, liste fermée (seconde annotation, (u)) : produite ;
# aucun_residu_non_nul, rendu par statistiques_validation() ; puis, pour toute la
# table, les raisons de ne pas produire les tests, dans leur ordre de priorité.
ETATS_TESTS_SUIVI <- c("produite", "aucun_residu_non_nul", "recouvrement_declare", "recouvrement_inconnu", "table_avec_marge",
                       "aucune_cellule_comparee")

# Hypothèse des tests (textes d'actuary), celle qui la remplace sous une table de
# génération, et complément sous une table sans clé sexe.
HYPOTHESE_TESTS_SUIVI <- texte_moteur(paste(
  "Hypothèse testée : pour chaque âge et chaque modalité que la table distingue, toutes années réunies, le nombre de décès",
  "observés suit une loi de Poisson dont la moyenne est le nombre de décès attendus sous la table testée ; les nombres des",
  "différentes cellules sont indépendants, l'exposition et la table sont tenues pour fixes."))
HYPOTHESE_TESTS_GENERATION_SUIVI <- texte_moteur(paste(
  "Hypothèse testée : pour chaque âge, et pour chaque sexe si la table les distingue, toutes années et toutes années de",
  "naissance réunies, le nombre de décès observés suit une loi de Poisson dont la moyenne est le nombre de décès attendus",
  "sous la table testée, somme des décès attendus de chaque année de naissance ; les nombres des différentes cellules",
  "testées sont indépendants, l'exposition et la table sont tenues pour fixes. Dans les statuts des tests, « modalité que",
  "la table distingue » désigne un sexe, non une année de naissance."))
HYPOTHESE_SEXES_REUNIS_SUIVI <- texte_moteur(paste(
  "La table ne distingue pas les sexes : les tests portent sur l'âge, sexes réunis, et supposent aussi que la répartition de",
  "l'exposition entre sexes, à chaque âge, est celle que la table représente."))

# Grandeurs de la table `tests`, liste fermée, dans l'ordre (seconde annotation,
# (u) ; grandeurs du X2 : annotation du 01/01/2027, (am)), et leur statut (textes
# d'actuary). Noms de statistiques_validation(), sauf `cellules`, propre au suivi.
GRANDEURS_TESTS_SUIVI <- local({
  p <- "Monte-Carlo : proportion des r\u00e9plications, observation comprise,"
  niveau <- paste("sous l'hypoth\u00e8se test\u00e9e, p est inf\u00e9rieure ou \u00e9gale \u00e0 un seuil \u03b1 dans une proportion \u03b1 des cas au plus ;",
                  "asymptotique sous le mod\u00e8le de survie. Plus petite valeur possible :")
  general <- paste("Le test r\u00e9agit aussi au niveau g\u00e9n\u00e9ral : si le rapport global s'\u00e9loigne nettement de 1, une petite valeur de p",
                   "ne dit rien de plus que lui")
  g <- rbind(
    c("khi2_pearson", "cellules", "descriptif : nombre de cellules testées, une par âge et par modalité que la table distingue"),
    c("khi2_pearson", "groupes",
      paste("descriptif : nombre de groupes. Dans chaque modalité que la table distingue, les âges sont réunis, du plus",
            "élevé au plus bas, jusqu'à", SEUIL_ATTENDUS_REGROUPEMENT, "décès attendus au moins par groupe. Les modalités qui",
            "n'en ont pas autant sont réunies entières ; un reste rejoint un groupe déjà formé. Si le total n'atteint pas",
            paste0(SEUIL_ATTENDUS_REGROUPEMENT, ","), "il n'y a qu'un groupe. Seuil choisi sur des simulations du projet, sans",
            "source")),
    c("khi2_pearson", "statistique_regroupee", "descriptif : somme sur les groupes de (observ\u00e9s \u2212 attendus)\u00b2 / attendus"),
    c("khi2_pearson", "esperance_regroupee_h0",
      paste("exact sous l'hypothèse testée, exposition tenue pour fixe : espérance de la statistique regroupée, égale au",
            "nombre de groupes ; sous le modèle de survie, approximation")),
    c("khi2_pearson", "p_monte_carlo",
      paste(p, "dont la statistique regroup\u00e9e est au moins aussi grande que celle observ\u00e9e ; sous l'hypoth\u00e8se test\u00e9e,",
            "exposition tenue pour fixe, p est inf\u00e9rieure ou \u00e9gale \u00e0 un seuil \u03b1 dans une proportion \u03b1 des cas au plus.",
            "Sous le mod\u00e8le de survie, un d\u00e9c\u00e8s interrompt l'exposition : cette proportion n'est qu'approch\u00e9e, et le",
            "regroupement la ram\u00e8ne pr\u00e8s de \u03b1 (constat de simulation). Plus petite valeur possible : 1/(B + 1), B \u00e9tant le",
            "nombre de r\u00e9plications.", general)),
    c("signes", "positifs", "descriptif : nombre de cellules testées où les décès observés dépassent les décès attendus"),
    c("signes", "negatifs", "descriptif : nombre de cellules testées où les décès observés sont inférieurs aux décès attendus"),
    c("signes", "nuls", "descriptif : nombre de cellules testées sans écart, retirées du test"),
    c("signes", "effectif", "descriptif : nombre de signes, positifs et négatifs réunis"),
    c("signes", "esperance_positifs_h0",
      paste("exact sous l'hypothèse testée, évalué en double précision : espérance du nombre de signes positifs ; elle s'éloigne",
            "de la moitié des cellules quand les décès attendus sont peu nombreux")),
    c("signes", "p_monte_carlo",
      paste("Monte-Carlo : p centrale, double de la plus petite des deux proportions de r\u00e9plications, observation comprise, au",
            "moins aussi extr\u00eames d'un c\u00f4t\u00e9 ou de l'autre, 1 au plus ;", niveau,
            "2/(B + 1), B \u00e9tant le nombre de r\u00e9plications. L'erreur de Monte-Carlo est \u221a(B p (2 \u2212 p))/(B + 1), \u00e9cart type",
            "approch\u00e9 d'une p qui est le double d'une proportion ; elle est surestim\u00e9e quand p est voisine de 1.", general)),
    c("runs", "sequences",
      "descriptif : nombre de séquences, une par modalité que la table distingue et qui a au moins une cellule comparée"),
    c("runs", "runs",
      paste("descriptif : nombre de suites de signes égaux, par âge croissant dans chaque séquence ; un âge non comparé ou sans",
            "écart est sauté")),
    c("runs", "p_monte_carlo",
      paste(p, "qui ont au plus autant de suites que l'observation ; peu de suites signale des \u00e9carts de m\u00eame signe \u00e0 des \u00e2ges",
            "voisins ;", niveau, "1/(B + 1), B \u00e9tant le nombre de r\u00e9plications.", general)))
  texte_moteur(data.frame(statistique = g[, 1L], grandeur = g[, 2L], statut = g[, 3L], stringsAsFactors = FALSE))
})

# Tests prévus par le plan (ADR 0029, point 12.1), règle lue dans le plan seul :
# recouvrement « aucun » et une table sans marge. Sous l'origine « construction »,
# le plan ne porte pas de marge, et l'objet donne toujours une telle table.
# `suivi` : bloc `suivi` du plan, gouvernants contrôlés. Rend TRUE ou FALSE.
tests_prevus_suivi <- function(suivi) {
  t <- suivi[["table"]]
  identical(suivi[["recouvrement"]], "aucun") &&
    (!identical(t[["marge"]], "avec_marge") || length(t[["avant_marge"]]) > 0L)
}

# Contrôle d'un gouvernant du bloc `suivi`, chaîne unique prise dans une liste
# fermée : origine, marge ou recouvrement. `motif` : motif du refus.
controler_choix_suivi <- function(valeur, parametre, valeurs, motif) {
  if (!chaine_unique(valeur) || !(valeur %in% valeurs))
    refuser("suivi", motif,
            formuler(paste("Plan de suivi : le paramètre « %s » doit être une chaîne unique, sans attribut, prise dans %s,",
                           "sans défaut."), citer(parametre), liste_guillemets(valeurs)),
            list(parametre = parametre, valeur = valeur, attendu = valeurs))
  invisible(TRUE)
}

# Forme d'un paramètre de clé du bloc `suivi/table` (ADR 0029, point 3.1) : « unique »,
# une clé ; « par_sexe », une clé pour chaque modalité de MODALITES_SEXE, qui la nomme,
# dans un ordre quelconque ; NA sinon.
forme_cle_suivi <- function(v) {
  if (chaine_unique(v)) "unique"
  else if (forme_exacte(v, "character", "names") && !anyNA(v) && all(nzchar(v)) && length(v) == length(MODALITES_SEXE) &&
           setequal(names(v), MODALITES_SEXE)) "par_sexe"
  else NA_character_
}
# Clés par sexe dans l'ordre de MODALITES_SEXE ; toute autre valeur, telle quelle.
ranger_cles_suivi <- function(v) if (identical(forme_cle_suivi(v), "par_sexe")) v[MODALITES_SEXE] else v

# Contrôle des valeurs du bloc `suivi` (ADR 0029, points 3 et 9), dont la forme,
# les noms et les gouvernants sont contrôlés (valider_plan_suivi(), module
# construire_table). Ordre : clés de table (une, ou une par sexe ; avant_marge de même
# forme que cle), marge face à la table avant marge, clé de la table avant marge autre
# que celle de la table suivie, niveau, tranches d'âges, réplications ; niveau et
# réplications, conditionnels, s'ils sont présents. La couverture des âges observés par les
# tranches ne se juge que sur les observations (calculer_suivi()).
controler_parametres_suivi <- function(suivi) {
  t <- suivi[["table"]]
  if (identical(t[["origine"]], "reference")) {
    cle <- t[["cle"]]
    avant <- t[["avant_marge"]]
    forme <- forme_cle_suivi(cle)
    if (is.na(forme) && is.character(cle) && length(cle) && !is.null(names(cle)) && all(names(cle) %in% MODALITES_SEXE))
      refuser("suivi", "cle_table_invalide",
              formuler(paste("Plan de suivi : « %s » doit donner une table pour chaque sexe (H et F). Si une seule table est",
                             "suivie, donner sa clé, chaîne unique sans nom."), citer("suivi/table/cle")),
              list(parametre = "cle", valeur = cle))
    if (is.na(forme))
      refuser("suivi", "cle_table_invalide",
              formuler(paste("Plan de suivi : « %s » doit être le nom, chaîne unique non vide sans attribut, d'une table",
                             "de l'argument « tables_reference », ou une clé par sexe, nommée H et F."), citer("suivi/table/cle")),
              list(parametre = "cle", valeur = cle))
    if (!identical(avant, character(0)) && !identical(forme_cle_suivi(avant), forme))
      refuser("suivi", "cle_table_invalide",
              formuler(paste("Plan de suivi : « %s » doit avoir la même forme que « %s » : une clé, ou une clé par sexe ;",
                             "character(0) si une table avant marge n'est pas connue."),
                       citer("suivi/table/avant_marge"), citer("suivi/table/cle")),
              list(parametre = "avant_marge", valeur = avant))
    if (length(avant) && !identical(t[["marge"]], "avec_marge"))
      refuser("suivi", "marge_incoherente",
              formuler(paste("Plan de suivi : une table avant marge est donnée (%s) alors que la marge de la table suivie",
                             "est déclarée « %s » ; elle n'est admise que sous « avec_marge »."),
                       liste_guillemets(avant), citer(t[["marge"]])),
              list(avant_marge = avant, marge = t[["marge"]]))
    # Une clé par sexe : la même des deux côtés pour un sexe est admise (marge sur
    # l'autre seul), non pour les deux.
    if (length(avant) && identical(enc2utf8(ranger_cles_suivi(avant)), enc2utf8(ranger_cles_suivi(cle))))
      refuser("suivi", "marge_incoherente",
              formuler(paste("Plan de suivi : %s %s à la fois comme table suivie, déclarée avec marge, et comme table avant",
                             "marge. Donner la clé de la table avant marge, ou character(0) si elle n'est pas connue ; si la table",
                             "suivie ne porte pas de marge, déclarer « sans_marge »."), liste_guillemets(cle),
                       if (length(cle) > 1L) formuler("sont données") else formuler("est donnée")),
              list(avant_marge = avant, cle = cle))
  }
  if ("niveau" %in% names(suivi) && !niveau_admis(suivi[["niveau"]]))
    refuser("suivi", "niveau_invalide",
            formuler(paste("Plan de suivi : le niveau de confiance doit \u00eatre un nombre (double) unique, sans attribut, fini,",
                           "strictement sup\u00e9rieur \u00e0 0 et au plus \u00e9gal \u00e0 1 \u2212 2\u207b\u2075\u00b2.")),
            list(niveau = suivi[["niveau"]]))
  tr <- suivi[["tranches_age"]]
  if (!valeurs_entieres_double(tr) || !length(tr) || is.unsorted(tr, strictly = TRUE) || tr[1L] < 0 ||
      tr[length(tr)] > .Machine$integer.max)
    refuser("suivi", "tranches_age_invalides",
            formuler(paste("Plan de suivi : les tranches d'âges (tranches_age) doivent être leurs bornes inférieures, vecteur",
                           "double sans attribut de valeurs entières positives ou nulles, strictement croissantes ; la",
                           "dernière tranche est ouverte (un integer est refusé).")),
            list(tranches_age = tr))
  if ("replications" %in% names(suivi)) controler_replications(suivi[["replications"]], "suivi")
  invisible(TRUE)
}

# Table suivie, forme interne commune (ADR 0029, point 2.1), liste nue :
#   valeurs : une ligne par (clés, [génération,] âge) : clés, [generation,] age, qx,
#     qx_avant_marge (NA si inconnue), etat_age (NA si inconnu) ; cles : clés
#     d'appariement que porte la table, hors génération ; axe : « aucun », ou
#     « generation » (année de naissance ; origine « reference » seule) ; marge :
#     valeur de MARGES_TABLE_SUIVIE ; avant_marge_connue.
# Chaque adapter rend list(forme, cle, cle_avant, tables_marge (libellés cités des
# tables sous marge), marge_sans_effet, deces_construction, unite (NULL si
# inconnue), structure) ; `cle` et `cle_avant` : clés de tables_reference (une, ou une
# par sexe, nommées H et F), NULL sous l'origine « construction » ; `structure` :
# list(etat, exposition), exposition centrale et événements reçus par la construction (clés de sa segmentation, age,
# evenements, exposition_centrale), NULL si l'état n'est pas « produite ».

# Table `t` de clé `k`, suivie ou avant marge (ADR 0029, points 3 et 4.3). `sexe` : NULL,
# ou modalité pour laquelle une table suivie par sexe est donnée, qu'elle doit porter
# seule. Refus : table_annee_non_admise, table_sexes_ambigus, table_modalite_absente
# (message : regulatory et actuary, 02/01/2027). Rend l'axe, « aucun » ou « generation ».
controler_table_suivie <- function(t, k, sexe = NULL) {
  sexes <- unique(t$sexe)
  axe <- axe_temporel_table(t)
  if (!is.na(axe) && axe != "generation")
    refuser("suivi", "table_annee_non_admise",
            formuler(paste("Suivi d'expérience : la table de clé « %s » porte une colonne annee ; le suivi d'une table par",
                           "année calendaire n'est pas produit par cette version."), citer(k)),
            list(cle = k))
  if ("ensemble" %in% sexes && length(sexes) > 1L)
    refuser("suivi", "table_sexes_ambigus",
            formuler(paste("Suivi d'expérience : la table de clé « %s » mêle la modalité « ensemble » et %s : l'appariement",
                           "par sexe serait ambigu."), citer(k), liste_guillemets(setdiff(sexes, "ensemble"))),
            list(cle = k, sexes = sexes))
  if (!is.null(sexe) && !(sexe %in% sexes))
    refuser("suivi", "table_modalite_absente",
            formuler(paste("Suivi d'expérience : la table de clé « %s », donnée pour le sexe « %s », ne porte pas cette modalité",
                           "(modalités lues : %s). L'appariement se fait sur la clé exacte, sans déduction : vérifier que les",
                           "clés de H et de F ne sont pas inversées. Cette version de l'outil ne suit pas un sexe sous une table",
                           "embarquée établie pour l'autre ; c'est une limite de l'outil, et non une règle de droit. Pour",
                           "appliquer cette table à tous les assurés, la faire entrer par table_reference(), de statut",
                           "« importee », sous un autre nom et sous la seule modalité « ensemble », et donner sa clé sans nom de",
                           "sexe. Une table qui ne distingue déjà pas les sexes se donne de même par sa seule clé, sans nom."),
                     citer(k), citer(sexe), liste_guillemets(sexes)),
            list(cle = k, sexe = sexe, sexes = sexes))
  if (!is.null(sexe) && length(sexes) > 1L)
    refuser("suivi", "table_sexes_ambigus",
            formuler(paste("Suivi d'expérience : la table de clé « %s », donnée pour le sexe « %s », porte aussi %s : ces valeurs",
                           "ne seraient pas lues. Donner une table d'un seul sexe, ou la clé de la table à deux sexes, sans nom."),
                     citer(k), citer(sexe), liste_guillemets(setdiff(sexes, sexe))),
            list(cle = k, sexe = sexe, sexes = sexes))
  if (is.na(axe)) "aucun" else axe
}

# Table avant marge `avant`, de clé `cle_avant`, face à la table suivie `table`, de clé
# `cle` (celles d'un même sexe sous une table par sexe) : mêmes modalités de sexe,
# mêmes générations, mêmes âges, sinon avant_marge_discordante.
controler_avant_marge_suivi <- function(avant, cle_avant, table, cle) {
  controler_table_suivie(avant, cle_avant)
  # Sans axe de génération, `generation` vaut NULL.
  if (!identical(unique(avant$generation), unique(table$generation)))
    refuser("suivi", "avant_marge_discordante",
            formuler(paste("Suivi d'expérience : la table avant marge de clé « %s » n'a pas les mêmes générations (années de",
                           "naissance) que la table suivie de clé « %s », ou une seule des deux est une table de génération ;",
                           "les deux rapports ne porteraient pas sur les mêmes décès."), citer(cle_avant), citer(cle)),
            list(cle = cle, avant_marge = cle_avant))
  if (!identical(avant$sexe, table$sexe) || !identical(avant$age, table$age) || !identical(avant$generation, table$generation))
    refuser("suivi", "avant_marge_discordante",
            formuler(paste("Suivi d'expérience : la table avant marge de clé « %s » n'a pas les mêmes modalités de sexe et",
                           "les mêmes âges que la table suivie de clé « %s » ; les deux rapports ne porteraient pas sur les",
                           "mêmes décès."), citer(cle_avant), citer(cle)),
            list(cle = cle, avant_marge = cle_avant))
  invisible(NULL)
}

# Adapter « référence » (point 2.2) : `table` et `avant` (NULL si inconnue) :
# objets table_reference contrôlés (contrôle 1.3) ; `cle`, `cle_avant` : leurs
# clés ; `marge` : déclarée au plan. Une table par sexe (point 3.2) : `cle` et
# `cle_avant` nommées H et F, `table` et `avant` listes parallèles ; les deux tables
# sont réunies en la forme d'une table à deux sexes ; leurs âges et leurs générations
# peuvent différer, non leur axe (table_generation_non_admise). Autres refus : controler_table_suivie(),
# controler_avant_marge_suivi().
# `tables_marge` : la table, ou la seule modalité de sexe dont un taux diffère
# (identical(), sans tolérance) de la table avant marge ; par sexe, chaque table sous
# marge, et son sexe ; `marge_sans_effet` : TRUE si aucun taux ne diffère.
table_suivie_reference <- function(table, cle, avant, cle_avant, marge) {
  sexes_cles <- names(cle)
  par_sexe <- !is.null(sexes_cles)
  tables <- if (par_sexe) table else list(table)
  avants <- if (par_sexe || is.null(avant)) avant else list(avant)
  axes <- vapply(seq_along(cle), function(i) controler_table_suivie(tables[[i]], cle[[i]], sexes_cles[i]), "")
  if (length(unique(axes)) > 1L) {
    g <- cle[[which(axes == "generation")]]
    m <- cle[[which(axes != "generation")]]
    refuser("suivi", "table_generation_non_admise",
            formuler(paste("Suivi d'expérience : la table de clé « %s » est une table de génération et celle de clé « %s » ne",
                           "l'est pas ; les deux tables d'un suivi par sexe doivent avoir le même axe."), citer(g), citer(m)),
            list(cle = cle, axes = axes))
  }
  generation <- axes[1L] == "generation"
  for (i in seq_along(avants)) controler_avant_marge_suivi(avants[[i]], cle_avant[[i]], tables[[i]], cle[[i]])
  lire <- function(l, colonne) unlist(lapply(l, `[[`, colonne), use.names = FALSE)
  sexe <- lire(tables, "sexe")
  cles <- if (identical(unique(sexe), "ensemble")) character(0) else "sexe"
  n <- length(sexe)
  valeurs <- data.frame(age = lire(tables, "age"), qx = lire(tables, "qx"),
                        qx_avant_marge = if (is.null(avant)) rep(NA_real_, n) else lire(avants, "qx"),
                        etat_age = rep(NA_character_, n), stringsAsFactors = FALSE)
  if (generation) valeurs <- data.frame(generation = lire(tables, "generation"), valeurs, stringsAsFactors = FALSE)
  if (length(cles)) valeurs <- data.frame(sexe = sexe, valeurs, stringsAsFactors = FALSE)
  # Modalités dont un taux au moins porte la marge, table avant marge connue.
  sexes <- unique(sexe)
  modifiees <- if (!is.null(avant))
    sexes[!vapply(sexes, function(s) identical(valeurs$qx[sexe == s], valeurs$qx_avant_marge[sexe == s]), NA)]
  citees <- if (par_sexe) sexes_cles[is.null(avant) | sexes_cles %in% modifiees]
            else if (length(modifiees) == 1L && length(sexes) > 1L) modifiees
  tables_marge <- if (!identical(marge, "avec_marge")) character(0)
                  else if (is.null(citees)) formuler("table de clé « %s »", citer(cle))
                  else vapply(citees, function(s) formuler("table de clé « %s », %s", citer(if (par_sexe) cle[[s]] else cle),
                                                           libelle_segment_fermeture(c(sexe = s))), "", USE.NAMES = FALSE)
  list(forme = list(valeurs = valeurs, cles = cles, axe = axes[1L], marge = marge,
                    avant_marge_connue = !is.null(avant)),
       cle = cle, cle_avant = if (!is.null(avant)) cle_avant,
       tables_marge = tables_marge, marge_sans_effet = !is.null(avant) && !length(modifiees),
       deces_construction = NA_integer_, unite = NULL, structure = list(etat = "construction_inconnue", exposition = NULL))
}

# Adapter « construction » (point 2.3) : `lus` : valeurs lues par
# lire_construction_suivie() (module rapport), seules lues. La table principale
# est la table après marge ; la table avant marge est alignée ligne à ligne sur
# elle (erreur de programmation sinon). Une marge neutre partout est « sans
# marge ». Seul calcul : décès observés pendant la construction. Structure « non
# produite » sans exposition centrale : aucun repli sur l'exposition initiale.
table_suivie_construction <- function(lus) {
  cles <- setdiff(lus[["table/cles"]], "transition")
  v <- lus[["table/valeurs"]]
  marge <- lus[["table/marge"]]
  avant <- lus[["etapes/marge/resultat/valeurs_marge"]]
  if (!is.null(marge) && !identical(as.list(avant[c(cles, "age")]), as.list(v[c(cles, "age")])))
    stop("table_suivie_construction() : table avant marge non alignée sur la table finale (erreur de programmation).",
         call. = FALSE)
  valeurs <- data.frame(v[c(cles, "age", "qx")],
                        qx_avant_marge = if (is.null(marge)) rep(NA_real_, nrow(v)) else avant$qx_avant,
                        etat_age = v$etat, stringsAsFactors = FALSE)
  rownames(valeurs) <- NULL
  ex <- lus[["etapes/exposition/resultat/exposition"]]
  centrale <- !is.null(ex$exposition_centrale) && any(ex$exposition_centrale > 0)
  sous_marge <- if (is.null(marge)) integer(0) else which(marge$facteur_marge != 1)
  list(forme = list(valeurs = valeurs, cles = cles, axe = "aucun",
                    marge = if (length(sous_marge)) "avec_marge" else "sans_marge", avant_marge_connue = !is.null(marge)),
       cle = NULL, cle_avant = NULL,
       tables_marge = vapply(sous_marge, function(i)
         libelle_segment_fermeture(vapply(cles, function(k) as.character(marge[[k]][i]), "")), ""),
       marge_sans_effet = FALSE,
       deces_construction = denombrement_entier(sum(as.numeric(ex$evenements)),
                                                "suivi", "deces_construction"),
       unite = lus[["fiche/unite_observation"]],
       structure = list(etat = if (centrale) "produite" else "exposition_centrale_absente",
                        exposition = if (centrale) ex[c(lus[["fiche/plan/segmentation"]], "age", "evenements", "exposition_centrale")]))
}

# Clés de la table suivie `forme` face à la segmentation du suivi (refus
# table_cle_non_segmentee), avant toute étape.
controler_cles_suivies <- function(forme, segmentation) {
  manquantes <- setdiff(forme$cles, segmentation)
  if (length(manquantes))
    refuser("suivi", "table_cle_non_segmentee",
            formuler(paste("Suivi d'expérience : la table suivie distingue %s, que la segmentation du suivi ne porte pas :",
                           "aucune de ses valeurs ne s'applique sans déduction ; segmenter les observations de même."),
                     liste_guillemets(manquantes)),
            list(cles = manquantes, segmentation = segmentation))
  invisible(TRUE)
}

# Observations de l'étape `donnees`, avec la clé interne de l'axe de génération
# (ADR 0029, point 4.1) : colonne `generation`, integer, année civile de la date de
# naissance. Passées à la seule étape `exposition` du suivi, jamais restituées.
observations_generation <- function(observations) {
  observations[[CLE_GENERATION_SUIVI]] <- as.integer(annee_du_jour(as.numeric(observations$date_naissance)))
  observations
}

# Cellules du suivi sous une table de génération (ADR 0029, points 4.4 et 7.2) : les
# lignes de la table d'exposition (clés, generation, age [, annee]), et non la grille
# dense de grille_plage(), qui croiserait chaque génération avec tous les âges du
# portefeuille, et non avec ses seuls âges observés. Ces lignes restent en majorité
# sans exposition sur une longue période découpée par année : la table d'exposition
# croise les âges de chaque génération avec toutes les années, alors qu'une génération
# n'a que deux âges par année civile. calculer_suivi() les garde pour tous ses calculs,
# à l'état sans_exposition, et ne les restitue pas.
# Ordre : segment (clés de segmentation, dans l'ordre de la table d'exposition), âge,
# année, génération. Rend les éléments `cellules` et `segment` de grille_plage(), plus
# la colonne `generation`.
cellules_generation_suivi <- function(exposition, segmentation, par_annee) {
  cle <- if (length(segmentation))
    do.call(paste, c(unname(as.list(exposition[segmentation])), list(sep = "\r"))) else rep("", nrow(exposition))
  segment <- match(cle, unique(cle))
  axes <- c("age", if (isTRUE(par_annee)) "annee", CLE_GENERATION_SUIVI)
  o <- do.call(order, c(list(segment), unname(as.list(exposition[axes])), list(method = "radix")))
  cellules <- exposition[o, c(segmentation, axes, "exposition_centrale", "evenements")]
  rownames(cellules) <- NULL
  list(cellules = cellules, segment = segment[o])
}

# Attendus et état de chaque cellule sous une table (ADR 0029, points 7.1 à 7.3) :
# les cellules sans valeur de table, ou exposées sous q = 1, sont mises à part
# avant attendus_cellules(), qui juge les autres. qx : NA sans valeur de table ;
# cle : clé citée par attendus_hors_plage, ou clé de chaque cellule sous une table par
# sexe, NULL pour une construction ;
# sans_valeur : motif de chaque cellule si elle n'a pas de valeur de table
# (MOTIFS_SANS_VALEUR_SUIVI). Rend list(attendus (NA pour les cellules mises à
# part), etat).
etats_cellules_suivi <- function(Ec, D, qx, cle, sans_valeur) {
  hors <- is.na(qx)
  un <- !hors & qx == 1 & Ec > 0
  jugees <- !hors & !un
  attendus <- rep(NA_real_, length(qx))
  etat <- character(length(qx))
  # Un appel par table : attendus_hors_plage cite celle de ses cellules.
  for (i in if (length(cle) > 1L) split(which(jugees), factor(cle[jugees], unique(cle))) else list(which(jugees))) {
    at <- attendus_cellules(Ec[i], D[i], qx[i], if (length(cle) > 1L) cle[i[1L]] else cle, "suivi")
    attendus[i] <- at$attendus
    etat[i] <- at$etat
  }
  etat[un] <- "taux_table_egal_un"
  etat[hors] <- sans_valeur[hors]
  etat[Ec == 0 & D == 0] <- "sans_exposition"
  if (!all(etat %in% ETATS_CELLULE_SUIVI))
    stop("etats_cellules_suivi() : état hors de la liste fermée (erreur de programmation).", call. = FALSE)
  list(attendus = attendus, etat = etat)
}

# Agrégats du suivi de même contenu que ceux de la construction, sous « aucun »
# déclaré et sans année (ADR 0029, seconde annotation du 30/12/2026, (m) ; M1312) :
# refus recouvrement_contredit, quelles que soient les périodes. L'empreinte des
# données, qui dépend de l'ordre des lignes, des types et des rôles, ne les
# reconnaît pas (controler_recouvrement_suivi(), module construire_table, qui dit
# aussi quand comparer).
#   exposition, segmentation : table de l'étape `exposition` du suivi et ses clés ;
#   construction : celle de la construction (élément `structure`), NULL sans
#   exposition centrale : rien n'est alors comparé.
# Événements et exposition centrale sont sommés par (clés communes, âge), sur les
# cellules à exposition ou à événement : mêmes cellules, événements égaux
# exactement, exposition égale à max(1e-12 ; 8·n·ε) près en relatif, n lignes
# sommées dans la plus longue des deux tables. Limite : un fichier commun en partie
# seulement, à exposition arrondie, ou dont les modalités sont renommées sous une
# clé commune, n'est pas reconnu. Rend NULL, invisible.
controler_contenu_suivi <- function(exposition, segmentation, construction) {
  if (is.null(construction)) return(invisible(NULL))
  cles <- c(intersect(segmentation, names(construction)), "age")
  sommer <- function(d) {
    d <- d[d$exposition_centrale > 0 | d$evenements > 0, ]
    cle <- do.call(paste, c(unname(lapply(d[cles], as.character)), list(sep = "\r")))
    noms <- unique(cle)
    somme <- function(x) as.numeric(rowsum(as.numeric(x), match(cle, noms)))
    list(noms = noms, evenements = somme(d$evenements), exposition = somme(d$exposition_centrale), n = nrow(d))
  }
  s <- sommer(exposition)
  k <- sommer(construction)
  if (length(s$noms) != length(k$noms)) return(invisible(NULL))
  # Une cellule du suivi absente de la construction donne NA : événements différents.
  i <- match(s$noms, k$noms)
  seuil <- max(1e-12, 8 * max(s$n, k$n) * .Machine$double.eps)
  if (identical(s$evenements, k$evenements[i]) && all(abs(s$exposition - k$exposition[i]) <= seuil * k$exposition[i]))
    refuser("suivi", "recouvrement_contredit",
            formuler(paste("Recouvrement déclaré « aucun », alors que les agrégats du suivi, sans année déclarée, ont les mêmes",
                           "décès et la même exposition que ceux de la construction dans chacune des %d cellules : les mêmes",
                           "décès seraient comptés deux fois, et l'écart tiré vers zéro. Passer les agrégats de la seule période",
                           "de suivi, ou déclarer « chevauchement »."), length(s$noms)),
            list(cellules = length(s$noms), cles = cles))
  invisible(NULL)
}

# Modalités `k` des clés `cles` (valeurs jointes par "\r"), citées dans un message.
modalites_citees_suivi <- function(cles, k)
  paste(formuler("(%s)", vapply(k, function(m) libelle_segment_fermeture(valeurs_table_marge(cles, m)), "",
                                USE.NAMES = FALSE)), collapse = ", ")

# Lignes du suivi sous une table (ADR 0029, points 5.5, 6.3 et 8.2 ;
# spécification, § 2) : global, puis année, tranche, clés de segmentation et leurs
# croisements, puis état de l'âge.
#   table : « suivie » ou « avant_marge » ; cellules, segment : grille et indice de
#   segment de chaque cellule (grille_plage()) ; tranches : bornes inférieures, la
#   dernière tranche étant ouverte (tranche_fin NA) ; attendus, comparee : attendus
#   de chaque cellule sous la table, et cellules comparées ; niveau : NULL hors du
#   recouvrement « aucun », où aucune borne n'est produite.
# Sommes sur les seules cellules comparées, dans l'ordre de la validation, pour des
# valeurs identical() dans le cas commun : segment, année, âge pour le global
# (statistiques_validation()), ordre de la grille ailleurs
# (sous_groupes_validation()). Rapport et bornes : smr_poisson(), seule source ;
# bornes de l'écart : bornes du rapport x A, moins A. Colonne `etat` : produite ;
# recouvrement_declare ou recouvrement_inconnu, sans borne ;
# aucune_cellule_comparee. Sous une segmentation par sexe et segment, une clé seule
# réunit les modalités de l'autre, et sexe_segment est le segment de la validation.
lignes_suivi <- function(table, cellules, segment, segmentation, par_annee, tranches, attendus, comparee,
                         recouvrement, niveau) {
  D <- as.numeric(cellules$evenements)
  Ec <- cellules$exposition_centrale
  toutes <- paste(segmentation, collapse = "_")
  # Dimensions : indice de chaque cellule et colonnes de chaque modalité.
  cles <- function(d) { d <- unique(d); rownames(d) <- NULL; d }
  dimension <- function(indice, colonnes) list(indice = indice, colonnes = colonnes, n = nrow(colonnes))
  dims <- list(tranche = dimension(findInterval(cellules$age, tranches),
                                   data.frame(tranche_debut = as.integer(tranches),
                                              tranche_fin = c(as.integer(tranches[-1L] - 1), NA_integer_))),
               etat_age = dimension(match(cellules$etat_age, ETATS_AGE_SUIVI),
                                    data.frame(etat_age = ETATS_AGE_SUIVI, stringsAsFactors = FALSE)))
  if (par_annee) {
    an <- sort(unique(cellules$annee))
    dims$annee <- dimension(match(cellules$annee, an), data.frame(annee = an))
  }
  for (k in segmentation)
    dims[[k]] <- dimension(match(cellules[[k]], unique(cellules[[k]])), cles(cellules[k]))
  if (length(segmentation) > 1L)
    dims[[toutes]] <- dimension(segment, cles(cellules[segmentation]))
  fermee <- any(cellules$etat_age %in% setdiff(ETATS_AGE_SUIVI, "estimee"))
  unites <- unique(c(segmentation, if (length(segmentation)) toutes))
  regroupements <- c(list(character(0)), if (par_annee) list("annee"), list("tranche"), as.list(unites),
                     if (par_annee) lapply(segmentation, function(k) c("annee", k)),
                     lapply(unites, function(k) c(k, "tranche")),
                     if (fermee) list("etat_age"))
  grille <- which(comparee)
  # which() garde l'ordre de la grille : segment, âge, année.
  sequence <- grille[order(segment[grille], if (par_annee) cellules$annee[grille] else rep(0L, length(grille)),
                           cellules$age[grille], method = "radix")]
  absentes <- cellules[NA_integer_, segmentation, drop = FALSE]
  modele <- data.frame(c(as.list(absentes), list(annee = NA_integer_, tranche_debut = NA_integer_, tranche_fin = NA_integer_,
                                                 etat_age = NA_character_)), stringsAsFactors = FALSE)
  bornes <- identical(recouvrement, "aucun")
  d <- do.call(rbind, lapply(regroupements, function(r) {
    n <- vapply(dims[r], `[[`, 0L, "n")
    total <- prod(n)
    rang <- if (length(r) == 2L) (dims[[r[1L]]]$indice - 1L) * n[2L] + dims[[r[2L]]]$indice
            else if (length(r)) dims[[r]]$indice else rep(1L, nrow(cellules))
    i <- if (length(r)) grille else sequence
    membres <- split(i, factor(rang[i], seq_len(total)))
    somme <- function(x) vapply(membres, function(m) sum(x[m]), 0, USE.NAMES = FALSE)
    lignes <- modele[rep(1L, total), , drop = FALSE]
    for (j in seq_along(r)) {
      l <- if (j == 2L) rep(seq_len(n[2L]), times = n[1L]) else rep(seq_len(n[1L]), each = total / n[1L])
      for (k in names(dims[[r[j]]]$colonnes)) lignes[[k]] <- dims[[r[j]]]$colonnes[[k]][l]
    }
    cbind(data.frame(table = table, regroupement = if (length(r)) paste(r, collapse = "_") else "global",
                     stringsAsFactors = FALSE)[rep(1L, total), ],
          lignes, exposition_centrale = somme(Ec), observes = somme(D), attendus = somme(attendus),
          cellules = lengths(membres, use.names = FALSE))
  }))
  O <- d$observes; A <- d$attendus
  s <- smr_poisson(O, A, if (bornes) niveau else NA_real_)
  vide <- d$cellules == 0L
  valeur <- function(x, produite = TRUE) { x[vide | !produite] <- NA_real_; x }
  d$observes <- denombrement_entier(O, "suivi", "lignes/observes")
  d$ecart <- valeur(O - A)
  d$ecart_borne_inf <- valeur(s$borne_inf * A - A, bornes)
  d$ecart_borne_sup <- valeur(s$borne_sup * A - A, bornes)
  d$rapport <- valeur(s$smr)
  d$borne_inf <- valeur(s$borne_inf, bornes)
  d$borne_sup <- valeur(s$borne_sup, bornes)
  d$etat <- ifelse(vide, "aucune_cellule_comparee",
                   switch(recouvrement, aucun = "produite", chevauchement = "recouvrement_declare",
                          inconnu = "recouvrement_inconnu",
                          stop("lignes_suivi() : recouvrement inconnu (erreur de programmation).", call. = FALSE)))
  if (!all(d$etat %in% ETATS_LIGNES_SUIVI))
    stop("lignes_suivi() : état hors de la liste fermée (erreur de programmation).", call. = FALSE)
  rownames(d) <- NULL
  d[c(setdiff(names(d), c("cellules", "etat")), "cellules", "etat")]
}

# Décompte des intervalles rendus par table (ADR 0029, point 6.3 ; spécification,
# § 4.4). `marge` : marge de la table suivie ; `sexe_reuni` : TRUE si la table ne
# distingue pas les sexes que les observations distinguent : 1 n'est pas la valeur
# attendue des lignes par sexe, qui sont rendues mais non comptées. Le plafond,
# nombre x (1 - niveau), est « sans_objet » pour la table suivie avec marge, dont 1
# n'est pas la valeur attendue ; « sans_intervalle » si aucun n'est compté.
intervalles_suivi <- function(lignes, marge, sexe_reuni, niveau) {
  r <- do.call(rbind, lapply(unique(lignes$table), function(t) {
    l <- lignes[lignes$table == t & lignes$etat == "produite", ]
    non_comptes <- if (sexe_reuni) !is.na(l$sexe) else rep(FALSE, nrow(l))
    l <- l[!non_comptes, ]
    etat <- if (!nrow(l)) "sans_intervalle" else if (t == "suivie" && identical(marge, "avec_marge")) "sans_objet"
            else "produite"
    data.frame(table = t, intervalles = nrow(l), intervalles_non_comptes = sum(non_comptes),
               excluent_un = sum(l$borne_inf > 1 | l$borne_sup < 1),
               plafond = if (etat == "produite") nrow(l) * (1 - niveau) else NA_real_, etat_plafond = etat,
               stringsAsFactors = FALSE)
  }))
  rownames(r) <- NULL
  if (!all(r$etat_plafond %in% ETATS_PLAFOND_SUIVI))
    stop("intervalles_suivi() : état hors de la liste fermée (erreur de programmation).", call. = FALSE)
  r
}

# Structure du portefeuille suivi et de la construction (ADR 0029, point 6.3 et
# seconde annotation du 30/12/2026, (f) ; XS9) : par tranche d'âges, puis par clé de
# segmentation.
#   exposition : table de l'étape `exposition` ; exposition centrale reçue, cellules
#   non comparées comprises ; cellules, attendus, comparee : grille et attendus sous
#   la table suivie, sur ses cellules comparées ; modalites : colonnes de clés de la
#   table suivie ; construction : élément `structure` de la table suivie.
# Une modalité présente d'un seul côté, ou dans la seule table, est gardée,
# exposition nulle ailleurs. Âges de la construction sous la première tranche : une
# ligne « avant_premiere_tranche ». Comparaison sur l'exposition seule et sur les
# clés communes ; etat_construction (ETATS_STRUCTURE_SUIVI) dit pourquoi elle
# n'est pas produite.
structure_suivi <- function(exposition, segmentation, tranches, cellules, attendus, comparee, modalites, construction) {
  # Totaux positifs : une cellule au moins est comparée, et la structure de la
  # construction n'est produite que sous une exposition centrale non nulle.
  part <- function(x) x / sum(x)
  A <- ifelse(comparee, attendus, 0)
  avant <- "avant_premiere_tranche"
  nom_tranche <- function(age) c(avant, as.character(as.integer(tranches)))[findInterval(age, tranches) + 1L]
  par_cle <- function(k) {
    lire <- function(d) if (identical(k, "tranche")) nom_tranche(d$age) else as.character(d[[k]])
    autre <- construction$exposition
    etat <- if (!is.null(autre) && !(k %in% c("tranche", names(autre)))) "cle_non_commune" else construction$etat
    if (!identical(etat, "produite")) autre <- NULL
    somme <- function(x, cle, m) vapply(m, function(j) sum(x[cle == j]), 0, USE.NAMES = FALSE)
    m <- if (identical(k, "tranche"))
      c(if (!is.null(autre) && any(autre$exposition_centrale[autre$age < tranches[1L]] > 0)) avant,
        as.character(as.integer(tranches)))
      else sort(unique(enc2utf8(c(lire(exposition), as.character(modalites[[k]]), if (!is.null(autre)) lire(autre)))),
                method = "radix")
    debut <- if (identical(k, "tranche")) match(m, as.character(as.integer(tranches))) else rep(NA_integer_, length(m))
    fin <- as.integer(c(tranches[-1L] - 1, NA))[debut]
    if (identical(m[1L], avant) && identical(k, "tranche")) fin[1L] <- as.integer(tranches[1L] - 1)
    E <- somme(exposition$exposition_centrale, lire(exposition), m)
    At <- somme(A, lire(cellules), m)
    Eb <- if (is.null(autre)) rep(NA_real_, length(m)) else somme(autre$exposition_centrale, lire(autre), m)
    data.frame(regroupement = k, modalite = m, tranche_debut = as.integer(tranches)[debut], tranche_fin = fin,
               exposition_centrale = E, part_exposition = part(E), attendus = At, part_attendus = part(At),
               exposition_construction = Eb, part_exposition_construction = if (is.null(autre)) Eb else part(Eb),
               etat_construction = etat, stringsAsFactors = FALSE)
  }
  r <- do.call(rbind, lapply(c("tranche", segmentation), par_cle))
  rownames(r) <- NULL
  if (!all(r$etat_construction %in% ETATS_STRUCTURE_SUIVI))
    stop("structure_suivi() : état hors de la liste fermée (erreur de programmation).", call. = FALSE)
  r
}

# Décès déclarés sur les lignes exclues (ADR 0029, point 6.3 ; spécification,
# § 9.2 ; #459) : une ligne « total », lignes distinctes, puis une par règle
# d'exclusion du plan. Rien n'est corrigé ni ajouté aux observés.
#   exclues : numéros de lignes par motif (étape `donnees`) ; p : valeurs validées
#   de la période ; seam : propriété de la recette ; role_annee : TRUE si le rôle
#   annee est déclaré.
# deces_periode : décès datés dans la période effective ; deces_sans_date : décès
# sans date ; lignes_issue_inconnue : lignes dont on ne sait pas si elles portent un
# décès, ou combien (cause inconnue, sortie dans la période ou sans date ; nombre
# d'événements illisible, ou au-delà de .Machine$integer.max sur une seule ligne :
# une valeur exclue ne fait pas refuser le suivi). Une somme de nombres lus au-delà
# de cette borne reste refusée (denombrement_hors_plage). Lignes :
# etats_evenements_exclus() ; une ligne d'inventaire ne porte pas d'issue.
# Agrégats : le nombre d'événements, dans la période si l'année déclarée en est,
# sans date si aucune année n'est lue.
lignes_exclues_suivi <- function(donnees, roles, exclues, p, seam, role_annee) {
  tout <- sort(unique(as.integer(unlist(exclues, use.names = FALSE))))
  colonne <- function(role) .subset(lire_champ(donnees, roles[[role]]), tout)
  if (identical(seam, "cellules")) {
    n <- as.numeric(colonne("evenements"))
    lue <- is.finite(n) & n >= 0 & n == trunc(n) & n <= .Machine$integer.max
    an <- if (role_annee) as.numeric(colonne("annee")) else rep(NA_real_, length(tout))
    dans <- !is.na(an) & an >= annee_du_jour(p$debut) & an <= annee_du_jour(p$borne - 1)
    periode <- ifelse(lue & dans, n, 0)
    sans_date <- ifelse(lue & is.na(an), n, 0)
    inconnue <- !lue & (dans | is.na(an))
  } else {
    etat <- etats_evenements_exclus(donnees, roles, tout, p$debut, p$borne, p$transition$arrivee)
    if ("type_ligne" %in% names(roles)) {
      type <- lire_champ(donnees, roles[["type_ligne"]])
      type <- if (a_classe(type, "factor")) libelles_facteur(type, tout) else .subset(type, tout)
      etat[type %in% "inventaire"] <- "sans_evenement_dans_fenetre"
    }
    periode <- as.numeric(etat == "evenement_dans_fenetre")
    sans_date <- as.numeric(etat == "evenement_date_inconnue")
    inconnue <- etat %in% c("cause_inconnue_sortie_dans_fenetre", "cause_et_sortie_inconnues")
  }
  ensembles <- c(list(total = tout), exclues)
  compter <- function(x, grandeur) denombrement_entier(vapply(ensembles, function(l) sum(x[match(l, tout)]), 0,
                                                              USE.NAMES = FALSE), "suivi", grandeur)
  data.frame(motif = names(ensembles), lignes = lengths(ensembles, use.names = FALSE),
             deces_periode = compter(periode, "lignes_exclues/deces_periode"),
             deces_sans_date = compter(sans_date, "lignes_exclues/deces_sans_date"),
             lignes_issue_inconnue = compter(as.numeric(inconnue), "lignes_exclues/lignes_issue_inconnue"),
             stringsAsFactors = FALSE)
}

# Table `ages` du suivi sous une table (ADR 0029, points 5.4 et 6.3 et seconde
# annotation du 30/12/2026, (t)) : cellules du cumul, une ligne par (clés de la
# table, âge), années et modalités que la table ne distingue pas réunies.
#   table : « suivie » ou « avant_marge » ; cellules : grille ; cles : clés de la
#   table ; attendus, comparee : attendus de chaque cellule sous la table, et
#   cellules comparées.
# Les cellules non comparées sont écartées avant de réunir : les sommes sont celles
# de la ligne `global`. Bornes de fluctuation à NA, état table_non_testee :
# calculer_suivi() pose celles de la table testée (tests_suivi()). Zéro ligne si
# aucune cellule n'est comparée.
ages_suivi <- function(table, cellules, cles, attendus, comparee) {
  i <- which(comparee)
  modalite <- if (length(cles)) do.call(paste, c(unname(lapply(cellules[i, cles, drop = FALSE], as.character)), list(sep = "\r")))
              else rep("", length(i))
  # Modalités dans l'ordre de la grille, puis âge croissant.
  rang <- match(modalite, unique(modalite))
  cle <- paste(rang, cellules$age[i], sep = "\r")
  premiers <- which(!duplicated(cle))
  premiers <- premiers[order(rang[premiers], cellules$age[i][premiers], method = "radix")]
  membres <- split(i, factor(cle, cle[premiers]))
  somme <- function(x) vapply(membres, function(m) sum(x[m]), 0, USE.NAMES = FALSE)
  O <- somme(as.numeric(cellules$evenements))
  A <- somme(attendus)
  n <- length(premiers)
  d <- data.frame(table = rep(table, n), cellules[i[premiers], c(cles, "age"), drop = FALSE],
                  exposition_centrale = somme(cellules$exposition_centrale),
                  observes = denombrement_entier(O, "suivi", "ages/observes"), attendus = A, ecart = O - A, rapport = O / A,
                  observes_fluctuation_inf = rep(NA_real_, n), observes_fluctuation_sup = rep(NA_real_, n),
                  cellules = lengths(membres, use.names = FALSE), etat_age = cellules$etat_age[i[premiers]],
                  etat_fluctuation = rep("table_non_testee", n), stringsAsFactors = FALSE)
  rownames(d) <- NULL
  d
}

# Tests du suivi sur le cumul (ADR 0029, points 5.4, 6.3 et 12.2 et seconde
# annotation du 30/12/2026, (u) et (v) ; annotation du 01/01/2027, (am)) : un seul
# appel de statistiques_validation(), seule source des statistiques, du
# regroupement des âges et du tirage.
#   ages : lignes `ages` de la table testée ; cles : clés de la table, dont chaque
#   modalité est une séquence ; etat : NULL si les tests sont à produire, sinon
#   l'état qui dit pourquoi ils ne le sont pas (ETATS_TESTS_SUIVI) : rien n'est alors
#   appelé ni tiré ; niveau, replications, graine : du plan ; etat_de : porteur de
#   la transition.
# mu = A / E et q = -expm1(-mu), par cellule du cumul. Rend list(tests, inf, sup
# (bornes exactes de fluctuation du nombre de décès, NULL sans test), tirages).
tests_suivi <- function(ages, cles, etat, niveau, replications, graine, etat_de) {
  tests <- data.frame(GRANDEURS_TESTS_SUIVI[c("statistique", "grandeur")], valeur = NA_real_, erreur_monte_carlo = NA_real_,
                      etat = if (is.null(etat)) "produite" else etat, statut = GRANDEURS_TESTS_SUIVI$statut,
                      stringsAsFactors = FALSE)
  if (!all(tests$etat %in% ETATS_TESTS_SUIVI))
    stop("tests_suivi() : état hors de la liste fermée (erreur de programmation).", call. = FALSE)
  if (!is.null(etat)) return(list(tests = tests, inf = NULL, sup = NULL, tirages = 0L))
  n <- nrow(ages)
  modalite <- if (length(cles)) do.call(paste, c(unname(lapply(ages[cles], as.character)), list(sep = "\r"))) else rep("", n)
  mu <- ages$attendus / ages$exposition_centrale
  s <- statistiques_validation(ages$observes, ages$exposition_centrale, -expm1(-mu), mu, ages$attendus, rep("retenue", n),
                               match(modalite, unique(modalite)), ages$age, niveau, "independante", replications, graine,
                               etat_de = etat_de, methode_positionnement = NULL)
  st <- s$statistiques
  lire <- function(grandeur, colonne) st[[colonne]][match(paste(tests$statistique, grandeur), paste(st$statistique, st$grandeur))]
  tests$valeur <- lire(tests$grandeur, "valeur")
  tests$etat <- lire(tests$grandeur, "etat")
  p <- tests$grandeur == "p_monte_carlo"
  tests$erreur_monte_carlo[p] <- lire("erreur_monte_carlo", "valeur")[p]
  # Grandeur propre au suivi : nombre de cellules.
  propre <- tests$grandeur == "cellules"
  tests$valeur[propre] <- n
  tests$etat[propre] <- "produite"
  if (!all(tests$etat %in% ETATS_TESTS_SUIVI))
    stop("tests_suivi() : état hors de la liste fermée (erreur de programmation).", call. = FALSE)
  list(tests = tests, inf = s$cellules$fluctuation_inf_exacte, sup = s$cellules$fluctuation_sup_exacte,
       tirages = s$tirages_effectues)
}

# Avertissements du suivi (ADR 0029, point 7.5), liste fermée, dans l'ordre.
#   non_compares : décomptes par (table, motif) ; suivie, segmentation, unite, p,
#   recouvrement, par_annee : voir calculer_suivi() ; modalites_table,
#   modalites_observees : modalités des clés de la table, jointes par "\r".
avertissements_suivi <- function(non_compares, suivie, segmentation, modalites_table, modalites_observees, unite, recouvrement,
                                 p, par_annee) {
  forme <- suivie$forme
  avert <- avertissements_vides()
  ajouter <- function(code, message, nombre) avert <<- avertir(avert, "suivi", code, message, nombre)
  for (t in unique(non_compares$table)) {
    nc <- non_compares[non_compares$table == t & non_compares$evenements > 0L, ]
    if (nrow(nc))
      ajouter("suivi_ages_non_compares",
              formuler(paste("%s : %d décès ne sont pas comparés (%s) ; l'exposition et les décès de leurs cellules n'entrent ni",
                             "dans les décès attendus, ni dans les décès observés du rapport."),
                       if (t == "suivie") "Table suivie" else "Table avant marge", sum(nc$evenements),
                       paste(formuler("%s : %d", citer(nc$motif), nc$evenements), collapse = " ; ")),
              sum(nc$evenements))
  }
  if (suivie$marge_sans_effet)
    ajouter("suivi_table_avec_marge",
            formuler(paste("Table suivie déclarée avec marge (table de clé %s), mais la table avant marge (clé %s) a",
                           "exactement les mêmes taux : soit la marge est neutre, soit la même table a été donnée deux fois. Dans",
                           "ce second cas, la table avant marge n'est pas connue, et les rapports et les tests présentés sous ce",
                           "nom portent sur une table avec marge."), liste_guillemets(suivie$cle),
                     liste_guillemets(suivie$cle_avant)), 1)
  else if (length(suivie$tables_marge))
    ajouter("suivi_table_avec_marge",
            formuler(paste("Table suivie avec marge (%s) : pour les tables citées et pour le global, 1 n'est pas la valeur attendue",
                           "du rapport des décès observés aux décès attendus, même si la mortalité est celle de la table avant",
                           "marge."),
                     paste(citer(suivie$tables_marge), collapse = " ; ")),
            length(suivie$tables_marge))
  if ("sexe" %in% segmentation && !("sexe" %in% forme$cles))
    ajouter("suivi_table_unique_par_sexe",
            formuler(paste("La table suivie ne distingue pas les sexes, alors que les observations les distinguent : par sexe, 1",
                           "n'est en général pas la valeur attendue du rapport ; le rapport global dépend aussi de la répartition du",
                           "portefeuille entre sexes.")), 1)
  sans_observation <- setdiff(modalites_table, modalites_observees)
  if (length(sans_observation))
    ajouter("suivi_modalite_sans_observation",
            formuler(paste("Modalité(s) de la table suivie sans exposition ni décès pendant la période de suivi : %s ; le suivi",
                           "n'en dit rien."),
                     modalites_citees_suivi(forme$cles, sans_observation)), length(sans_observation))
  if (!is.null(suivie$unite) && !identical(suivie$unite, unite))
    ajouter("suivi_unite_differente",
            if ("non_determinee" %in% c(suivie$unite, unite))
              formuler(paste("Unité d'observation : « %s » pour la construction, « %s » pour le suivi ; l'une n'est pas déterminée",
                             "(agrégats), et l'outil ne peut pas dire si elles sont les mêmes. Si elles diffèrent, le rapport peut",
                             "s'écarter de 1 sans que la mortalité ait changé."), citer(suivie$unite), citer(unite))
            else
              formuler(paste("Unité d'observation différente : « %s » pour la construction, « %s » pour le suivi ; le rapport peut",
                             "s'écarter de 1 sans que la mortalité ait changé, si le nombre de contrats par tête est lié à la",
                             "mortalité."), citer(suivie$unite), citer(unite)), 1)
  if (recouvrement$jour)
    ajouter("suivi_recouvrement_periodes",
            formuler(paste("Recouvrement déclaré « aucun », mais la période de construction de la table chevauche celle du suivi : si",
                           "des décès sont communs, l'écart est tiré vers zéro : la table paraît plus proche des observations",
                           "qu'elle ne l'est.")), 1)
  else if (!is.na(recouvrement$annee))
    ajouter("suivi_recouvrement_periodes",
            formuler(paste("Recouvrement déclaré « aucun », mais les périodes de construction et de suivi ont en commun l'année",
                           "civile %d, et des agrégats ne portent pas de dates au jour : l'outil ne peut pas vérifier que des",
                           "décès de cette année ne sont pas dans les deux. S'il y en a, l'écart est tiré vers zéro."),
                     recouvrement$annee), 1)
  if (p$delai_declaration == 0)
    ajouter("suivi_delai_nul",
            formuler(paste("Délai de déclaration nul : si des décès de la période ont été déclarés après l'extraction, ils manquent,",
                           "ce qui abaisse le rapport, la dernière année étant la plus touchée.")), 1)
  # Période effective [debut, borne) : multiple de douze mois si et seulement si
  # `borne` est un anniversaire du début (age_revolu(), règle du 29 février).
  if (age_revolu(p$debut, p$borne) == age_revolu(p$debut, p$borne - 1))
    ajouter("suivi_duree_non_annuelle",
            formuler(paste("La période effective du suivi, du %s au %s, n'est pas un nombre entier d'années : la saisonnalité de la",
                           "mortalité peut peser sur le rapport."), citer(date_iso(p$debut)), citer(date_iso(p$borne - 1))), 1)
  annees <- seq(annee_du_jour(p$debut), annee_du_jour(p$borne - 1))
  incompletes <- annees[premier_janvier(annees) < p$debut | premier_janvier(annees + 1) > p$borne]
  if (isTRUE(par_annee) && length(incompletes))
    ajouter("suivi_annee_incomplete",
            formuler(paste("Année(s) civile(s) incomplète(s) dans la période effective du suivi : %s ; les lignes de ces années ne",
                           "portent que sur une partie de l'année, et la saisonnalité de la mortalité peut peser sur leur",
                           "rapport."),
                     paste(formuler("%d", as.integer(incompletes)), collapse = ", ")), length(incompletes))
  if (!isTRUE(par_annee) && length(annees) > 1L)
    ajouter("suivi_annees_non_produites",
            formuler(paste("La période effective du suivi couvre %d années civiles, et l'exposition n'est pas découpée par année",
                           "(par_annee = FALSE) : les lignes par année ne sont pas produites."), length(annees)),
            length(annees))
  avert
}

# Calcul du suivi (ADR 0029, points 5 à 7).
#   exposition : table de l'étape `exposition` du suivi ; segmentation (du plan),
#   par_annee, convention : ses paramètres ; unite : unité d'observation du suivi ;
#   p : valeurs validées de la période (debut, borne, delai_declaration) ;
#   suivie : table suivie (table_suivie_reference() ou
#   table_suivie_construction()), clés contrôlées ; suivi : bloc `suivi` du plan
#   canonique ; recouvrement : list(jour, annee, contenu), rendue par
#   controler_recouvrement_suivi() (module construire_table) ; exclues : table
#   lignes_exclues_suivi() ; graine : graine du plan, NULL si absente, employée par la
#   seule statistiques_validation() (tests_suivi()).
# Cellules : grille_plage() sur l'étendue des âges de la table d'exposition, ou, sous
# une table de génération, cellules_generation_suivi() (la table d'exposition porte
# alors la clé `generation`, qui n'est pas dans `segmentation`) ; appariement sur la
# clé exacte (clés de la table, [génération,] âge), sans déduction. Lignes, table par
# âge et tests réunissent les générations.
# Refus : recouvrement_contredit (contenu des agrégats, avant tout autre calcul),
# tranches_age_incompletes, table_modalite_absente, attendus_hors_plage,
# aucune_cellule_comparable. Rend le triplet et les avertissements.
calculer_suivi <- function(exposition, segmentation, par_annee, convention, unite, p, suivie, suivi,
                           recouvrement, exclues, graine) {
  if (recouvrement$contenu) controler_contenu_suivi(exposition, segmentation, suivie$structure$exposition)
  forme <- suivie$forme
  v <- forme$valeurs
  joindre <- function(d, colonnes) if (length(colonnes))
    do.call(paste, c(unname(lapply(d[colonnes], as.character)), list(sep = "\r"))) else rep("", nrow(d))
  observees <- exposition$exposition_centrale > 0 | exposition$evenements > 0
  if (any(observees) && min(exposition$age[observees]) < suivi$tranches_age[1L])
    refuser("suivi", "tranches_age_incompletes",
            formuler(paste("Suivi d'expérience : la première tranche d'âges commence à %d ans, et des observations portent sur",
                           "l'âge %d : elles ne seraient dans aucune tranche. Abaisser la première borne de tranches_age."),
                     as.integer(suivi$tranches_age[1L]), min(exposition$age[observees])),
            list(tranches_age = suivi$tranches_age, age = min(exposition$age[observees])))
  modalites_table <- unique(joindre(v, forme$cles))
  modalites_observees <- unique(joindre(exposition, forme$cles)[observees])
  absentes <- setdiff(modalites_observees, modalites_table)
  if (length(absentes))
    refuser("suivi", "table_modalite_absente",
            formuler(paste("Suivi d'expérience : la table suivie n'a aucune valeur pour %s, que portent les observations ;",
                           "l'appariement se fait sur la clé exacte, sans déduction. Suivre une table qui les couvre, ou",
                           "retirer ces observations avant l'appel ; le suivi ne porte alors plus sur tout le portefeuille.%s"),
                     modalites_citees_suivi(forme$cles, absentes),
                     # Table reçue en objet table_reference : le sexe est sa seule clé.
                     if (is.null(suivie$cle)) ""
                     else formuler(paste(" Pour appliquer une table d'un seul sexe à tous les assurés, la faire entrer par",
                                         "table_reference(), de statut « importee », sous un autre nom et sous la seule modalité",
                                         "« ensemble »."))),
            list(cles = forme$cles, modalites = absentes))
  # L'étape exposition a refusé une période sans exposition : table non vide.
  generation <- identical(forme$axe, "generation")
  cel <- if (generation) cellules_generation_suivi(exposition, segmentation, par_annee)
         else grille_plage(exposition, segmentation, par_annee, range(exposition$age))
  segment <- cel$segment
  cel <- cel$cellules
  cles_valeur <- c(forme$cles, if (generation) CLE_GENERATION_SUIVI)
  groupe <- joindre(cel, cles_valeur)
  groupe_table <- joindre(v, cles_valeur)
  k <- match(paste(groupe, cel$age, sep = "\r"), paste(groupe_table, v$age, sep = "\r"))
  # Motif d'une cellule sans valeur de table : l'année de naissance est cherchée dans la
  # modalité de la cellule (`groupe`), non dans toute la table ; une modalité observée
  # est toujours dans la table (refus ci-dessus).
  sans_valeur <- if (generation) ifelse(groupe %in% groupe_table, "age_hors_table", "generation_hors_table")
                 else rep("age_hors_table", nrow(cel))
  motifs <- motifs_suivi(forme$axe)
  qx <- list(suivie = v$qx[k], avant_marge = if (forme$avant_marge_connue) v$qx_avant_marge[k])
  tables <- c("suivie", if (forme$avant_marge_connue) "avant_marge")
  # Clé citée par un refus : celle de la table, ou, par sexe, celle du sexe de la cellule.
  cle <- lapply(list(suivie = suivie$cle, avant_marge = suivie$cle_avant), function(k)
    if (length(k) > 1L) unname(k[as.character(cel$sexe)]) else k)
  par_table <- lapply(stats::setNames(tables, tables), function(t)
    etats_cellules_suivi(cel$exposition_centrale, cel$evenements, qx[[t]], cle[[t]], sans_valeur))
  comparee <- lapply(par_table, function(e) e$etat == "retenue")
  if (!any(comparee$suivie))
    refuser("suivi", "aucune_cellule_comparable",
            formuler(paste("Suivi d'expérience : aucune cellule n'est comparable sous la table suivie (%d cellule(s) à exposition",
                           "ou à événement, dont %d sans valeur dans la table)."),
                     sum(par_table$suivie$etat != "sans_exposition"), sum(par_table$suivie$etat %in% MOTIFS_SANS_VALEUR_SUIVI)),
            list(etats = table(factor(par_table$suivie$etat, c("sans_exposition", motifs, "retenue")))))
  cel$qx_table <- qx$suivie
  cel$attendus <- par_table$suivie$attendus
  cel$etat <- par_table$suivie$etat
  if (forme$avant_marge_connue) {
    cel$qx_avant_marge <- qx$avant_marge
    cel$attendus_avant_marge <- par_table$avant_marge$attendus
    cel$etat_avant_marge <- par_table$avant_marge$etat
  }
  cel$etat_age <- v$etat_age[k]

  # Décomptes par (table, motif), en double puis rangés en integer ; part que
  # l'autre table compare (NA sans autre table).
  D <- as.numeric(cel$evenements)
  Ec <- cel$exposition_centrale
  entiers <- function(x, grandeur) denombrement_entier(x, "suivi", grandeur)
  non_compares <- do.call(rbind, lapply(tables, function(t) {
    dans <- lapply(motifs, function(m) par_table[[t]]$etat == m)
    autre <- comparee[[setdiff(c("suivie", "avant_marge"), t)]]
    somme <- function(x, avec) vapply(dans, function(d) if (avec && is.null(autre)) NA_real_ else
      sum(x[if (avec) d & autre else d]), 0)
    un <- rep(1, length(D))
    data.frame(table = t, motif = motifs, cellules = entiers(somme(un, FALSE), "cellules"),
               evenements = entiers(somme(D, FALSE), "evenements"), exposition_centrale = somme(Ec, FALSE),
               cellules_autre_table = entiers(somme(un, TRUE), "cellules"),
               evenements_autre_table = entiers(somme(D, TRUE), "evenements"),
               exposition_autre_table = somme(Ec, TRUE), stringsAsFactors = FALSE)
  }))
  rownames(non_compares) <- NULL

  # Identité reçus = comparés + non comparés, par table (point 7.3) : exacte sur
  # les cellules et les événements ; sur l'exposition, tolérance
  # d'identite_montants(). Reçus lus dans la table d'exposition, hors de la grille.
  n <- nrow(exposition)
  recus <- c(sum(observees), sum(as.numeric(exposition$evenements)), sum(exposition$exposition_centrale))
  identite <- do.call(rbind, lapply(tables, function(t) {
    c_ <- comparee[[t]]
    nc <- non_compares[non_compares$table == t, ]
    compares <- c(sum(c_), sum(D[c_]), sum(Ec[c_]))
    non <- c(sum(nc$cellules), sum(as.numeric(nc$evenements)), sum(nc$exposition_centrale))
    if (!identical(as.numeric(compares[1:2] + non[1:2]), as.numeric(recus[1:2])) ||
        !isTRUE(abs(compares[3L] + non[3L] - recus[3L]) <= max(1e-12, 8 * n * .Machine$double.eps) * recus[3L]))
      stop("calculer_suivi() : cellules reçues, comparées et non comparées incohérentes (erreur de programmation).",
           call. = FALSE)
    data.frame(table = t, grandeur = c("cellules", "evenements", "exposition_centrale"), recus = recus,
               compares = compares, non_compares = non, stringsAsFactors = FALSE)
  }))
  rownames(identite) <- NULL

  lignes <- do.call(rbind, lapply(tables, function(t)
    lignes_suivi(t, cel, segment, segmentation, isTRUE(par_annee), suivi$tranches_age, par_table[[t]]$attendus,
                 comparee[[t]], suivi$recouvrement, suivi$niveau)))
  rownames(lignes) <- NULL
  intervalles <- intervalles_suivi(lignes, forme$marge, "sexe" %in% segmentation && !("sexe" %in% forme$cles), suivi$niveau)
  structure_ <- structure_suivi(exposition, segmentation, suivi$tranches_age, cel, par_table$suivie$attendus, comparee$suivie,
                                v[forme$cles], suivie$structure)

  # Table qui porte les tests (point 3.3), et raison de ne pas les produire.
  testee <- if (!tests_prevus_suivi(suivi)) "aucune" else if (forme$marge == "avec_marge") "avant_marge" else "suivie"
  sans_test <- if (testee == "aucune")
    switch(suivi$recouvrement, chevauchement = "recouvrement_declare", inconnu = "recouvrement_inconnu", aucun = "table_avec_marge")
    else if (!any(comparee[[testee]])) "aucune_cellule_comparee"
  ages <- lapply(stats::setNames(tables, tables), function(t)
    ages_suivi(t, cel, forme$cles, par_table[[t]]$attendus, comparee[[t]]))
  tests <- tests_suivi(ages[[testee]], forme$cles, sans_test, suivi$niveau, suivi$replications, graine, p$transition$etat_de)
  if (is.null(sans_test)) {
    ages[[testee]]$observes_fluctuation_inf <- tests$inf
    ages[[testee]]$observes_fluctuation_sup <- tests$sup
    ages[[testee]]$etat_fluctuation <- "produite"
  }
  ages <- do.call(rbind, unname(ages))
  if (!all(ages$etat_fluctuation %in% ETATS_FLUCTUATION_SUIVI))
    stop("calculer_suivi() : état des bornes de fluctuation hors de la liste fermée (erreur de programmation).", call. = FALSE)
  hypothese <- if (!is.null(sans_test)) NA_character_
               else paste(c(if (generation) HYPOTHESE_TESTS_GENERATION_SUIVI else HYPOTHESE_TESTS_SUIVI,
                            if (!("sexe" %in% forme$cles)) HYPOTHESE_SEXES_REUNIS_SUIVI), collapse = " ")

  absents <- c(if (!forme$avant_marge_connue) "cellules/attendus_avant_marge",
               if (!identical(suivi$recouvrement, "aucun")) "lignes/bornes", if (!is.null(sans_test)) "ages/fluctuation")
  statuts <- STATUTS_SUIVI[!(STATUTS_SUIVI$grandeur %in% absents), ]
  rownames(statuts) <- NULL
  # Sous une table de génération, les cellules sans exposition ni décès, hors de
  # l'identité, ne sont pas restituées ; ôtées après tout calcul, pour qu'une année sans
  # exposition garde ses lignes. La table de l'étape `exposition` les porte toutes.
  if (generation) {
    cel <- cel[cel$etat != "sans_exposition", , drop = FALSE]
    rownames(cel) <- NULL
  }
  definition <- DEFINITION_ATTENDUS_SUIVI
  if (generation) {
    statuts$statut[match(names(STATUTS_GENERATION_SUIVI), statuts$grandeur)] <- unname(STATUTS_GENERATION_SUIVI)
    definition <- texte_moteur(paste(definition, COMPLEMENT_ATTENDUS_GENERATION))
  }
  list(parametres = list(origine = suivi$table$origine, cle = if (is.null(suivie$cle)) character(0) else suivie$cle,
                         avant_marge = if (is.null(suivie$cle_avant)) character(0) else suivie$cle_avant,
                         marge = forme$marge, avant_marge_connue = forme$avant_marge_connue, table_testee = testee,
                         recouvrement = suivi$recouvrement, niveau = if (is.null(suivi$niveau)) NA_real_ else suivi$niveau,
                         tranches_age = suivi$tranches_age,
                         replications = if (is.null(suivi$replications)) NA_real_ else suivi$replications,
                         seuil_attendus_regroupement = SEUIL_ATTENDUS_REGROUPEMENT,
                         deces_construction = suivie$deces_construction, convention = convention,
                         cles_appariement = forme$cles, axe_table = forme$axe,
                         hypothese_nulle = texte_moteur(hypothese), definition_attendus = definition, statuts = statuts),
       resultat = list(cellules = cel, non_compares = non_compares, lignes = lignes, ages = ages, intervalles = intervalles,
                       tests = tests$tests, structure = structure_, lignes_exclues = exclues),
       diagnostics = list(identite = identite, tirages = tests$tirages),
       avertissements = avertissements_suivi(non_compares, suivie, segmentation, modalites_table, modalites_observees, unite,
                                             recouvrement, p, par_annee))
}
