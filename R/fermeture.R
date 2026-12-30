# -----------------------------------------------------------------------------
#  R/fermeture.R : module `fermeture`, étape `fermeture` (méthodes de
#  Denuit-Goderniaux, issue #430, et de Kannisto K2 et K1, issue #431),
#  sensibilité des espérances de vie et des facteurs de rente (issue #432) et
#  assemblage de la table finale `x$table` (ADR 0020, points 2 à 10 et 16,
#  annotations du 01/12/2026 (M655) et du 02/12/2026 (M657 à M659, M662 à
#  M667) ; spécifications de l'implémentation et des tests
#  d'actuary-approfondi, commentaires 7324853735 de #430, 7337279363 de #431
#  et 7344943365 de #432 ; E2.12, E2.27)
#
#  - METHODES_FERMETURE, ETATS_TABLE_FINALE, ETATS_OBSERVATION_FERMEE,
#    ETATS_GROUPE_FERMEE, ETATS_PRODUCTEUR_EXCLUS_FERMETURE, textes fixes
#    (sorties de la table finale, forme, référence de méthode, écarts,
#    statuts de l'étape) ;
#  - controler_methode_fermeture(), controler_variante_methode_fermeture(),
#    controler_parametres_fermeture() (et ses aides
#    controler_ages_parametres_fermeture(), controler_segments_fermeture()) :
#    contrôles du plan, appelés par valider_plan() seule (ADR 0020,
#    point 7.6) ;
#  - ajuster_denuit_goderniaux(), valeurs_denuit_goderniaux() : méthode de
#    Denuit-Goderniaux, ln q_x = c (omega - x)^2, c par moindres carrés sans
#    constante sur la plage d'ajustement [x*, x_max] ;
#  - force_cellule_kannisto(), derivees_force_cellule_kannisto(),
#    valeurs_kannisto(), survie_kannisto() : loi de Kannisto, logit mu(x) =
#    ln b + c x, force de cellule en forme close ; ajuster_kannisto_k1()
#    (moindres carrés sur logit m_x) ; depart_kannisto_k2(),
#    ajuster_kannisto_k2() (maximum de vraisemblance de Poisson sur
#    l'exposition centrale, Newton-Raphson amorti écrit en R base, ADR 0020,
#    annotation du 02/12/2026, (c)) et leurs auxiliaires ;
#  - observations_zone_fermee() : décès, expositions, attendus et O/A en
#    zone fermée, sommés sur les années sous par_annee (ADR 0020, point
#    16.4 ; jamais grille_plage(), qui garde la dernière année) ; sous une
#    pondération par les montants (ADR 0027 ; #632),
#    observations_zone_fermee_ponderees() : les mêmes en montants, avec un
#    groupe au-delà de l'âge de fin de table ; statuts_fermeture_ponderes() :
#    leurs statuts ;
#  - calculer_fermeture() : fonction d'étape ; elle lit la table construite
#    et la table d'exposition, en valeur, jamais etapes$lissage ni
#    etapes$positionnement (ADR 0020, point 6.3) ;
#  - table_finale() : producteur unique de x$table (ADR 0020, point 2),
#    fonction pure, appelée par executer_etape() seule (module
#    construire_table), trois fois au plus par suite d'étapes exécutée
#    (ADR 0022, point 3.5, M802 : tables par segment du plan, puis, sous la
#    voie A de la table unique, la table unique ; ADR 0024, point 3.3 : puis,
#    sous l'étape marge, la table après marge) ; sous Kannisto,
#    intensite_analytique (paramètres ln b et c par segment) et troisième
#    ligne de `sorties` ; septième élément `marge` (NULL sans l'étape) ;
#    huitième élément `ponderation` (NULL sans pondération ; ADR 0027) ;
#  - marge (#530 ; ADR 0024, points 1 à 6 ; E2.16) : appliquer_marge(),
#    transformation d'une suite de q_x (échelles qx et intensite, règle
#    plafonnement_un, q = 1 conservé, copie à k = 1, états de marge),
#    fonction pure ; controler_parametres_marge() (contrôle du plan, appelé
#    par valider_plan() seule) ; calculer_marge() : fonction d'étape, qui
#    reçoit en valeur la table avant marge et l'usage déclaré, restitue
#    l'effet (q_x, e_x, e̊_x, facteurs de rente avant et après, par
#    facteur_rente()) et émet les avertissements marge_qx_arrondi_un et
#    marge_usage_best_estimate ; rapport_facteurs() (déplacée de
#    R/validation.R, ADR 0024, point 5.3) ; marge par quantile du bootstrap
#    (#531 ; ADR 0024, annotation du 28/12/2026) : controler_echelle_marge() et
#    controler_replications_marge() (contrôles du plan), facteur_quantile()
#    (facteur calé sur une rente déclarée, fonction pure) ;
#  - incertitude de la table finale avant marge (#643 ; ADR 0028 ; E2.14) :
#    ADMISSION_INCERTITUDE, controler_parametres_incertitude() et
#    controler_admission_incertitude() (contrôles du plan, appelés par
#    valider_plan() seule) ; bilan_replications(), règle des réplications
#    refusées ; intervalle_produit(), condition de production d'un intervalle ;
#    intervalle_replications(), bornes et erreurs d'un âge ;
#    calculer_incertitude() : fonction d'étape, bootstrap par têtes, qui reçoit
#    la chaîne de la construction en argument de type fonction et rend, sur
#    demande, les réplications utiles (#531) ;
#  - fermeture déclarée d'une table de comparaison (#529 ; ADR 0024, points
#    8.1 à 8.4 ; M917) : fermer_suite_qx(), fermeture d'une suite de q_x
#    imprimés par les fonctions d'ajustement et de valeurs de l'étape
#    fermeture (Denuit-Goderniaux, Kannisto K1, procédure de type
#    Coale-Kisker), fonction pure, appelée par le module validation ;
#    METHODES_FERMETURE_SUITE, ETATS_SUITE_FERMEE ;
#  - table unique, voie A (#450 ; ADR 0022, points 1 à 5 et 13 ; E2.10) :
#    controler_voie_table_unique(), controler_parametres_table_unique()
#    (contrôles du plan, appelés par valider_plan() seule) ;
#    combiner_tables_sexe() : règle unique de la combinaison des tables par
#    sexe en q_x ou en l_x (normalisation à l'âge de départ, arrondi, part
#    implicite des hommes, état de chaque âge), fonction pure ;
#    calculer_table_unique() : fonction d'étape, qui reçoit en valeur les
#    tables finales par sexe (premier passage de table_finale()) et la table
#    d'exposition ;
#  - effet de structure A^U / A^S (#485 ; ADR 0024, points 7, 9.1 et 11 ;
#    M918, M924) : controler_effet_structure() (gouvernant, appelée par
#    valider_plan()) et controler_structure_declaree() (appelée par
#    controler_parametres_table_unique()), contrôles du plan ;
#    effet_structure_attendus_table() (portefeuille observé) et
#    effet_structure_valeur_table() (structure par sexe déclarée, par
#    facteur_rente()), fonctions pures appelées par calculer_table_unique(),
#    avant marge ;
#  - table unique, voie B (#491 ; ADR 0022, points 5.2, 5.3 et 6.4) :
#    structure_par_sexe() : structure par sexe de l'exposition et des
#    événements, par une seconde table d'exposition (calculer_exposition(),
#    module exposition) ; voie_population_regroupee() : prédicat unique de la
#    voie B, lu par l'orchestration et par l'export de la table finale
#    (textes_export(), module rapport ; ADR 0025, point 1.2.1) ;
#    voie_combinaison() : son jumeau pour la voie A, lu par l'export de la
#    table finale (#577 ; ADR 0025, troisième annotation du 16/12/2026, (b)) ;
#  - facteur_rente() : fonction unique du facteur de rente, de e_x et de e̊_x,
#    table fermée ou convention R1 (#432 ; ADR 0020, point 10 et troisième
#    annotation du 02/12/2026, (e)) ; ajuster_methode_fermeture() :
#    ajustement par méthode, factorisé pour la fermeture principale et la
#    variante de méthode ; sensibilite_fermeture(),
#    serie_kannisto_non_tronquee() : restitutions sensibilite_variantes et
#    sensibilite de l'étape (point 8.4 ; rien dans x$table).
#
#  Ce module n'appelle que `outils` (refuser(), avertir(), formuler(),
#  forme_exacte(), valeurs_entieres_double(), avertissements_vides(),
#  texte_moteur(), denombrement_entier() : décès en integer, ADR 0009,
#  point 9.6),
#  `donnees` (citer(), liste_guillemets(), MODALITES_SEXE, AGE_ABERRANT,
#  usage_comprend_best_estimate() pour l'avertissement de la marge) et
#  `brut` pour mention_independance(), par la constante
#  MENTION_INTERVALLE_FERMETURE (#443) (ADR 0007, point 2.1 ; ADR 0020,
#  point 13), taux_poisson_pondere() et les textes de statut des montants (ADR
#  0027, annotation du 24/12/2026, (b) ; #632), et `exposition` pour
#  calculer_exposition(), par structure_par_sexe() (#491 ; ADR 0022, points 5.3
#  et 11), agreger_montants(), controler_sommes_montants(),
#  controler_rapports_montants() et refuser_montants_hors_plage() (#632). Aléa :
#  la seule étape `incertitude`, sous sous_graine() ; aucun verdict.
# -----------------------------------------------------------------------------

# Méthodes de fermeture (#430 ; #431 : kannisto_k2 et kannisto_k1 ; #433 :
# coale_kisker) : valeurs du paramètre gouvernant `methode`.
METHODES_FERMETURE <- c("denuit_goderniaux", "kannisto_k2", "kannisto_k1", "coale_kisker")

# Libellés des méthodes dans les messages (spécification de #431, § 1.1 ;
# spécification de #433, § 3).
LIBELLES_METHODE_FERMETURE <- c(denuit_goderniaux = "Denuit-Goderniaux", kannisto_k2 = "Kannisto K2",
                                kannisto_k1 = "Kannisto K1",
                                coale_kisker = "proc\u00e9dure de type Coale-Kisker")
METHODES_KANNISTO <- c("kannisto_k2", "kannisto_k1")
# Méthodes à plage d'ajustement [x*, x_max] (refus plage_ajustement_invalide
# et raccordement_avant_ajustement) ; la procédure de type Coale-Kisker n'en a
# pas (spécification de #433, § 3).
METHODES_AVEC_PLAGE <- c("denuit_goderniaux", "kannisto_k2", "kannisto_k1")

# Constantes du Newton-Raphson amorti de Kannisto K2 (spécification de #431,
# § 1.4 ; ADR 0020, annotation du 02/12/2026, (c)) : seuil de convergence sur
# le décrément de Newton lambda² = g' J^-1 g (lambda : pas restant en unités
# d'erreur type, critère invariant d'échelle) ; seuil sous lequel le pas de
# Newton entier est pris sans test de la vraisemblance (variation prédite
# lambda²/2 sous l'arrondi) ; itérations et demi-pas au plus ; pente de
# départ fixe (ordre de grandeur des pentes de Kannisto aux grands âges, sans
# effet mesuré sur le point atteint, T50).
KANNISTO_K2_SEUIL_DECREMENT <- 1e-16
KANNISTO_K2_SEUIL_NEWTON_PUR <- 1e-6
KANNISTO_K2_ITERATIONS_MAX <- 100L
KANNISTO_K2_DEMI_PAS_MAX <- 30L
KANNISTO_K2_PENTE_DEPART <- 0.1

# États d'un âge de la table finale (ADR 0020, point 4.1), dans l'ordre des
# blocs de chaque table.
ETATS_TABLE_FINALE <- c("estimee", "remplacee", "extrapolee", "fin_de_table")

# États d'un âge de resultat$observations_ages et d'un groupe de
# resultat$observations_groupes (spécification, § 1.6), et des deux tables en
# montants (#632) : non_calcule_sous_ponderation, dans les seules tables en
# décomptes d'une construction pondérée ; sans_attendu, groupe au-delà de l'âge
# de fin de table.
ETATS_OBSERVATION_FERMEE <- c("produite", "exposition_nulle", "fin_de_table", "exposition_centrale_absente",
                              "non_calcule_sous_ponderation")
ETATS_GROUPE_FERMEE <- c("produite", "ensemble_vide", "attendus_nuls", "exposition_centrale_absente",
                         "non_calcule_sous_ponderation", "sans_attendu")

# États de la discontinuité au raccordement (resultat$segments) et du rapport
# d'un âge remplacé (resultat$remplacement) : un rapport non défini (premier
# âge de la plage, dénominateur nul) vaut NA sous un état nommé, jamais Inf
# (reprise de #430).
ETATS_DISCONTINUITE <- c("produite", "premier_age_plage", "q_avant_nul")
ETATS_RAPPORT_REMPLACEMENT <- c("produite", "qx_construite_nulle")

# États du producteur qu'une méthode qui lit la table construite sur la plage
# d'ajustement ne peut lire (ADR 0020, point 16.9) : refus
# etat_producteur_exclu, jamais une exclusion silencieuse. Littéral :
# R/fermeture.R est évalué avant R/lissage.R (ordre alphabétique), où
# ETATS_TABLE_LISSEE est défini ; l'inclusion est un test.
ETATS_PRODUCTEUR_EXCLUS_FERMETURE <- "interpolee"

# Désignateurs des segments déclarés, un par rôle de ROLES_SEGMENTATION
# (module donnees), dans le même ordre (ADR 0020, point 7.3).
DESIGNATEURS_FERMETURE <- c(sexe = "cle_sexe", segment = "cle_segment")

# Complément du statut de chaque sortie d'une table finale pondérée par les
# montants (ADR 0020, annotation du 24/12/2026, (c) ; #632 ; texte d'actuary),
# ajouté par table_finale() à la table avant marge.
COMPLEMENT_SORTIES_PONDERATION <- paste(
  " ; construction pond\u00e9r\u00e9e par les montants (table/ponderation) : taux \u00e9tablis sur les montants des d\u00e9c\u00e8s et les",
  "montants expos\u00e9s, valables pour la r\u00e9partition des montants du portefeuille observ\u00e9")

# Sorties de la table finale (ADR 0020, points 3.4 et 16.13 ; spécification,
# § 1.8), textes repris mot pour mot, visés au rendu. Les textes fixes de ce
# module sont des littéraux, marqués UTF-8 par texte_moteur() à l'exécution :
# R/fermeture.R est évalué avant R/outils.R (ordre alphabétique).
SORTIES_TABLE_FINALE <- data.frame(
  sortie = c("qx", "intensite"),
  nature = c("probabilite_discrete", "constante_par_morceaux"),
  pas = c(1, 1),
  domaine = c(paste("\u00e2ges entiers de la table finale, du premier \u00e2ge \u00e0 \u03c9, ou au dernier \u00e2ge de la plage de la table",
                    "construite sans fermeture"),
              paste("\u00e2ges entiers de la table finale, du premier \u00e2ge \u00e0 \u03c9, ou au dernier \u00e2ge de la plage de la table",
                    "construite sans fermeture ; force constante sur chaque \u00e2ge [x, x + 1)")),
  regle = c("q_x = 1 \u2212 exp(\u2212m_x) : force constante sur l'\u00e2ge entier [x, x + 1) (r\u00e8gle unique du moteur)",
            "m_x = \u2212ln(1 \u2212 q_x), calcul\u00e9e par log1p ; image de q_x, aucune estimation propre"),
  statut = c(paste("\u00e2ge `estimee` : statut de la table construite (`etapes/<productrice>/parametres`) ; \u00e2ges",
                   "`remplacee` et `extrapolee` : statut de la m\u00e9thode de fermeture (`etapes/fermeture/parametres`),",
                   "et au-del\u00e0 de la plage de la table construite, extrapolation sous une forme suppos\u00e9e dont le",
                   "risque de mod\u00e8le n'est pas quantifi\u00e9 ; `fin_de_table` : q_\u03c9 = 1, convention d\u00e9clar\u00e9e de l'outil",
                   "qu'aucun texte ne prescrit (M406, (4e)), sans statut statistique"),
             paste("h\u00e9rite du statut de q_x \u00e2ge par \u00e2ge (approximation num\u00e9rique de quelques unit\u00e9s de dernier rang) ;",
                   "r\u00e8gle de lecture qui peut diff\u00e9rer de l'hypoth\u00e8se de r\u00e9partition de l'estimateur d'entr\u00e9e du",
                   "producteur (voir l'hypoth\u00e8se de l'\u00e9tape productrice) ; +\u221e l\u00e0 o\u00f9 q_x vaut 1 : \u00e0 \u03c9 par convention ;",
                   "\u00e0 un \u00e2ge \u00e0 l'\u00e9tat `taux_table_egal_un`, image exacte d'un taux de r\u00e9f\u00e9rence \u00e9gal \u00e0 1 ; \u00e0 un \u00e2ge \u00e0",
                   "l'\u00e9tat `qx_arrondi_un`, par arrondi en double pr\u00e9cision, l'intensit\u00e9 exacte du producteur \u00e9tant",
                   "finie (au moins 54 ln 2)")),
  stringsAsFactors = FALSE)

# Texte fixe de forme et d'adéquation de Denuit-Goderniaux (A5, M647 ;
# spécification, § 1.8).
FORME_DENUIT_GODERNIAUX <- paste(
  "forme ln q = c(\u03c9 \u2212 x)\u00b2, q_\u03c9 = 1, d\u00e9riv\u00e9e nulle en \u03c9 ; ad\u00e9quation non document\u00e9e par une source lue (note",
  "II1291-15 v1.5, r\u00e9f\u00e9rence de place, \u00a7 6, p. 20/35 : \u00ab la partie compl\u00e9t\u00e9e aux \u00e2ges \u00e9lev\u00e9s est assez",
  "formelle et n'est pas valid\u00e9e \u00bb)")

# Référence de méthode (statuts de docs/recherche/2026-11-05-sources-v1.md :
# II1291-11 v1.4, § 2.5, vérifié ; article de 2005 non lu). Texte visé par
# actuary (reprise de #430) ; adresses, dates de consultation et note
# II1291-15 v1.5, § 6, citée par FORME_DENUIT_GODERNIAUX, ajoutées par #443.
REFERENCE_METHODE_DENUIT_GODERNIAUX <- paste(
  "note II1291-11 v1.4, \u00ab Construction et validation des r\u00e9f\u00e9rences de mortalit\u00e9 de place \u00bb, fichier",
  "II1291-11_v1.4.pdf (jeu ISFA),",
  "https://www.ressources-actuarielles.net/EXT/ISFA/fp-isfa.nsf/0/7ad72b268cdaa41dc1257b720042873e/$FILE/II1291-11_v1.4.pdf,",
  "consult\u00e9 le 03/12/2026, SHA-256 57d86b3286b75105fba2602b38b43cd07f0329d68b92f019f96afd4607d25e3e,",
  "\u00a7 2.5, p. 9/37 (paragraphe \u00ab Fermeture des tables \u00bb) ; r\u00e9f\u00e9rence de place, \u00e9carts document\u00e9s ; fermeture",
  "d\u00e9crite d'apr\u00e8s cette note ; note II1291-15 v1.5, \u00ab Construction d'une table de mortalit\u00e9 par",
  "positionnement : mode d'emploi \u00bb, fichier II1291-15_v1.5.pdf (jeu ISFA),",
  "https://www.ressources-actuarielles.net/EXT/ISFA/fp-isfa.nsf/0/7ad72b268cdaa41dc1257b720042873e/$FILE/II1291-15_v1.5.pdf,",
  "consult\u00e9 le 03/12/2026, SHA-256 358ad1accf63e2fb714fc90e2a28565775ab093a53f49e33191be07e656a45af, \u00a7 6,",
  "p. 20/35 (\u00ab Fermeture des tables \u00bb), r\u00e9f\u00e9rence de place, cit\u00e9e pour l'ad\u00e9quation ; Denuit et",
  "Goderniaux (2005), \u00ab Closing and projecting life tables using",
  "log-linear models \u00bb, Bulletin of the Swiss Association of Actuaries (1), 29-48 : non lu, aucune forme",
  "n'est attribu\u00e9e \u00e0 l'article")

# Écarts documentés (E1 ; spécification, § 1.8 et constat C2).
ECARTS_DENUIT_GODERNIAUX <- paste(
  "\u03c9 et x* d\u00e9clar\u00e9s, ni fix\u00e9s ni choisis par l'outil ; quatre \u00e9carts d'ELT 1.7 non retenus, qui changent la",
  "valeur : plage born\u00e9e \u00e0 100 ans, x* choisi par le R\u00b2 ajust\u00e9 d'une quadratique non contrainte, \u03c9 = 130 \u00e9crit en",
  "dur, moyenne g\u00e9om\u00e9trique sur \u00b1 5 \u00e2ges au raccord ; l'estimation de c en deux temps par ELT donne la m\u00eame valeur",
  "(z = (\u03c9 \u2212 x)\u00b2 est dans l'espace des quadratiques) ; coquille de la note 2 de II1291-11 v1.4, p. 9/37",
  "(q = 1 \u2212 exp(1 \u2212 \u03c6)), non reprise.")

# Mention d'indépendance des unités du statut `intervalle` des quatre tables
# de statuts de l'étape (#443 ; texte d'actuary-approfondi, (0′) de B47,
# § 2.1 ; M278) : source unique mention_independance() de R/brut.R, nature
# intervalle, comme la validation et le positionnement pour le même
# intervalle sur O/A. Chaîne non marquée, collée ici à des littéraux \u
# marqués UTF-8 : marquée d'abord, selon la règle de texte_moteur() (R/outils.R,
# évalué après ce module), faute de quoi paste() en traduirait les octets sous
# une locale C (« unit<c3><a9>s »). Cause sous le décès (etat_de = "tete")
# seule : aucune table de fermeture n'est un jeu par porteur de l'état de
# départ (#403, F403 (f) ; M697) ; la fermeture sous une transition du
# contrat est refusée au plan (fermeture_transition_contrat, valider_plan() ;
# #461).
MENTION_INTERVALLE_FERMETURE <- local({
  m <- mention_independance("intervalle", etat_de = "tete")
  if (Encoding(m) == "unknown" && validUTF8(m)) Encoding(m) <- "UTF-8"
  m
})

# Statuts (E2.20) des grandeurs de l'étape (spécification, § 1.8) : grandeur,
# statut ; toujours toutes les lignes.
STATUTS_FERMETURE <- local({
  l <- list(
    c("c_estime", paste("calcul d\u00e9terministe \u00e0 partir de la table construite : c = \u03a3 z y / \u03a3 z\u00b2, z = (\u03c9 \u2212 x)\u00b2, y = ln q_x",
                        "sur [x*, x_max] (moindres carr\u00e9s sans constante) ; r\u00e9sultat exact en arithm\u00e9tique exacte,",
                        "approximation num\u00e9rique en double pr\u00e9cision ; sans intervalle, aucune propri\u00e9t\u00e9 d'estimateur",
                        "\u00e9tablie (E2.20)")),
    c("r2_centre", paste("descriptif : 1 \u2212 \u03a3 (y \u2212 c z)\u00b2 / \u03a3 (y \u2212 \u0233)\u00b2, R\u00b2 centr\u00e9 du mod\u00e8le contraint sans constante ;",
                         "peut \u00eatre n\u00e9gatif ; NA si les y sont \u00e9gaux (\u00e9tat variance_nulle) ; aucun seuil")),
    c("qx_remplacee", paste("q_x = exp(c (\u03c9 \u2212 x)\u00b2) aux \u00e2ges de la plage de la table construite \u00e0 partir de x_r ; calcul",
                            "d\u00e9terministe, sans intervalle")),
    c("qx_extrapolee", paste("valeur d'une forme suppos\u00e9e au-del\u00e0 de la plage de la table construite, dont le risque de",
                             "mod\u00e8le n'est pas quantifi\u00e9")),
    c("fin_de_table", "q_\u03c9 = 1, convention d\u00e9clar\u00e9e de l'outil qu'aucun texte ne prescrit (M406, (4e)), sans statut statistique"),
    c("discontinuite", paste("q_{x_r} / q_{x_r \u2212 1}, premi\u00e8re valeur ferm\u00e9e sur derni\u00e8re valeur estim\u00e9e ; descriptif,",
                             "aucun lissage du raccord ; NA si x_r est le premier \u00e2ge de la plage (\u00e9tat premier_age_plage)",
                             "ou si q_{x_r \u2212 1} vaut 0 (\u00e9tat q_avant_nul : rapport non d\u00e9fini, q_{x_r \u2212 1} restitu\u00e9)")),
    c("remplacement", paste("q ferm\u00e9 / q construit \u00e0 chaque \u00e2ge remplac\u00e9 ; descriptif ; NA si q construit vaut 0 (\u00e9tat",
                            "qx_construite_nulle : rapport non d\u00e9fini, les deux q restitu\u00e9s)")),
    c("attendus", paste("A_x = E^c_x m_x, m_x = \u2212ln(1 \u2212 q_x) de la table finale, tenue pour fixe ; d\u00e9c\u00e8s et exposition",
                        "somm\u00e9s sur les ann\u00e9es sous une table par ann\u00e9e")),
    c("intervalle", paste("intervalle exact de Poisson sur O/A, au niveau d\u00e9clar\u00e9 : [qgamma((1 \u2212 niveau)/2, O),",
                          "qgamma((1 + niveau)/2, O + 1)] / A, borne inf\u00e9rieure 0 si O = 0 ; exact sous O ~ Poisson(\u03b8 A)",
                          "\u00e0 table fix\u00e9e et E^c donn\u00e9e, couverture \u2265 niveau (intervalle exact conservatif),",
                          "asymptotique sous le mod\u00e8le de survie ; qgamma, approximation num\u00e9rique ;",
                          MENTION_INTERVALLE_FERMETURE,
                          "; il porte sur O/A, non sur la loi de fermeture ; non calibr\u00e9 aux \u00e2ges remplac\u00e9s",
                          "de la plage d'ajustement, o\u00f9 la loi a \u00e9t\u00e9 ajust\u00e9e sur ces m\u00eames observations (\u00e0 travers la",
                          "table construite) ; aux \u00e2ges extrapol\u00e9s, contr\u00f4le hors \u00e9chantillon, de faible puissance ;",
                          "aucun verdict")),
    c("exposition_centrale_absente", paste("sans exposition centrale (recette agr\u00e9gats \u00e0 exposition initiale seule) :",
                                           "d\u00e9c\u00e8s et exposition initiale restitu\u00e9s ; attendus, rapports et intervalles",
                                           "non calcul\u00e9s ; aucun attendu binomial substitu\u00e9 (convention unique des",
                                           "attendus sur E^c)")),
    c("au_dela_fin_table", paste("d\u00e9c\u00e8s et exposition aux \u00e2ges sup\u00e9rieurs \u00e0 \u03c9, restitu\u00e9s sans verdict : une exposition",
                                 "positive au-del\u00e0 de \u03c9 contredit q_\u03c9 = 1")))
  data.frame(grandeur = vapply(l, `[`, "", 1L), statut = vapply(l, `[`, "", 2L), stringsAsFactors = FALSE)
})

# --- loi de Kannisto (#431 ; spécification d'actuary-approfondi, commentaire
# 7337279363 de #431, § 1.7 ; ADR 0020, point 16.13 et annotation du
# 02/12/2026, (d) et (e)) : textes repris mot pour mot, visés au rendu.

# Troisième ligne de `sorties` sous une fermeture de Kannisto (K2 ou K1).
SORTIE_INTENSITE_ANALYTIQUE <- data.frame(
  sortie = "intensite_analytique", nature = "analytique", pas = NA_real_,
  domaine = "[x_r, \u03c9), \u00e2ges r\u00e9els, par segment",
  regle = paste("q_x = 1 \u2212 exp(\u2212(H(x + 1) \u2212 H(x))), H(t) = ln(1 + b e^{ct})/c, b = exp(ln_b), ln_b et c",
                "lus dans intensite_analytique ; forme d'\u00e9valuation : H(x + 1) \u2212 H(x) = log1p(plogis(ln_b + c",
                "x) expm1(c))/c"),
  statut = paste("loi de Kannisto ajust\u00e9e (K2 : estimation asymptotique, valeur obtenue par approximation",
                 "num\u00e9rique ; K1 : calcul d\u00e9terministe, sans intervalle) ; au-del\u00e0 de la plage de la table",
                 "construite, extrapolation sous une forme suppos\u00e9e ; non valable en \u03c9, o\u00f9 q_\u03c9 = 1",
                 "par convention"),
  stringsAsFactors = FALSE)

# Forme et adéquation (A5), référence de méthode (E2.25), écarts (E1),
# algorithme de K2 (§ 1.4).
FORME_KANNISTO <- paste("forme : logit \u03bc(x) = ln b + c x, lin\u00e9aire en l'\u00e2ge, \u03bc(x) = b e^{cx}/(1 + b e^{cx}) \u2192 1",
      "quand x \u2192 \u221e, d'o\u00f9 \u0394H_x < 1 et q_x < 1 \u2212 e\u207b\u00b9 \u00e0 tout \u00e2ge ;",
      "ad\u00e9quation : Lignes directrices, chap. 3, II.5, p. 25/40 \u2014",
      "d'apr\u00e8s Thatcher, Kannisto et Vaupel (1998), sur la mortalit\u00e9 aux \u00e2ges de 80 ans et plus,",
      "mod\u00e8le parmi ceux qui donnent les meilleurs ajustements, utilisable \u00ab pour",
      "prolonger les courbes de mortalit\u00e9 \u00bb ; Thatcher et al. (1998), chap. 2 : d\u00e9finition (logit \u03bc",
      "lin\u00e9aire en l'\u00e2ge) v\u00e9rifi\u00e9e, \u00e9criture param\u00e9trique au statut \u00ab incertain \u00bb",
      "; limites : p. 24/40, divergence des mod\u00e8les aux \u00e2ges tr\u00e8s \u00e9lev\u00e9s (\u00ab m\u00eame avec",
      "un ajustement tr\u00e8s similaire sur la plage 80-100 ans, on observe une divergence au-del\u00e0 de 100 ans",
      "\u00bb) ; p. 22/40, mod\u00e8les \u00ab largement valid\u00e9s pour des donn\u00e9es de population",
      "g\u00e9n\u00e9rale \u00bb, l'homog\u00e9n\u00e9it\u00e9 de la population \u00e9tudi\u00e9e \u00e9tant \u00e0",
      "v\u00e9rifier pour des donn\u00e9es d'assurance ; le mod\u00e8le n'a pas d'\u00e2ge limite (p. 24/40 : \u00ab il",
      "n'existe pas de limite maximale \u00e0 la dur\u00e9e de vie humaine \u00bb) : q_\u03c9 = 1 tronque le mod\u00e8le",
      "(convention de l'outil)")

REFERENCE_METHODE_KANNISTO <- paste("Lignes directrices mortalit\u00e9 de la Commission d'agr\u00e9ment, version approuv\u00e9e,",
      "ins\u00e9r\u00e9e en tant que recommandation dans les r\u00e8gles professionnelles de l'Institut des actuaires par le",
      "Conseil d'administration du 20 juin 2006, chap. 3, II (p. 22) et II.5 (p. 24-25),",
      "https://www.institutdesactuaires.com/global/gene/link.php?doc_id=173&fg=1, consult\u00e9 le 03/12/2026, SHA-256",
      "70ba7463b840bb4fd378dd05c7dad66213239d0bb033ea126b7b0b4669d26835 ; Thatcher A. R., Kannisto V., Vaupel J. W.",
      "(1998), The Force of Mortality at Ages 80 to 120, Monographs on Population Aging 5, Odense University Press",
      "(ann\u00e9e d'apr\u00e8s les Lignes directrices, p. 25, non imprim\u00e9e sur les pages lues), \u00e9dition",
      "\u00e9lectronique sans pagination, https://www.demogr.mpg.de/Papers/Books/Monograph5/, consult\u00e9e le",
      "03/12/2026 (collection et \u00e9diteur : mainfraim.htm, SHA-256",
      "0711ac79b75bc4822271dca836a5a7a99af72d755ba080359ec380c8e2ab64e8) : chap. 2, \u00ab Choice of models to be",
      "compared \u00bb, section \u00ab The Kannisto model \u00bb (choice.htm, SHA-256",
      "3783e8ffe6a5ae85550d06a82d57a95b262e3eed93787919e694bd49b2581655 ; formules choic1image15.gif, SHA-256",
      "b05ab64dbdc1a8b9906b7893f4c06e8c9258d70c09f0c7b0ebf11c314865f72f, et choic1image16.gif, SHA-256",
      "836ab8285978ecc6b0a5fb608d32f46079f6ee52fb23f6e6fdc53c53137da882 ; \u00e9q. (4), choic1image17.gif, SHA-256",
      "0edd6cb73a7081bd3e3050ab646a7799a381e3bd88eff2bd6bf6a8e8d886b3be ; \u00e9q. (5), choic1image18.gif, SHA-256",
      "6b286b1351012e0ac8bb362e5208dd9fb3be91ac9c8f4e665699b594d03aaff2), d\u00e9finition ; chap. 6, \u00ab Comparisons",
      "using pooled data \u00bb, section \u00ab Methodology and data \u00bb, (a) \u00e0 (c) (cdata.htm, SHA-256",
      "9df6fc6ed26f2d973551cac80b9189d8d4129aa2b5ac54686f4b7586c30a8843) : ajustement par maximum de vraisemblance",
      "binomial sur 80-98 ans (K3), non retenu")

ECARTS_KANNISTO <- paste("K3 (maximum de vraisemblance binomial de Thatcher, Kannisto et Vaupel (1998), 80-98 ans) non retenu",
      "(E2.12, M80) ; K2 : vraisemblance de",
      "Poisson sur l'exposition centrale avec la force de cellule \u0394H_x = \u222b_x^{x+1} \u03bc en forme close, non",
      "\u03bc en un point ; K1 : moindres carr\u00e9s ordinaires sur logit m_x, m_x = \u2212ln(1 \u2212 q_x) de la table",
      "construite, plac\u00e9 en x + \u00bd ; plage d'ajustement, \u00e2ge de raccordement et \u03c9 d\u00e9clar\u00e9s",
      "sans valeur par d\u00e9faut, aucun choisi par l'outil ; aucun lissage du raccord")

ALGORITHME_KANNISTO_K2 <- paste("Newton-Raphson amorti sur les param\u00e8tres centr\u00e9s (a = ln b + c t\u2080, t\u2080 milieu de la plage",
      "d'ajustement), information observ\u00e9e si elle est d\u00e9finie positive, information de Fisher sinon, demi-pas",
      "jusqu'\u00e0 hausse de la vraisemblance (30 au plus), pas entier d\u00e8s que le d\u00e9cr\u00e9ment de Newton",
      "\u03bb\u00b2 \u2264 1e-6 ; convergence : information observ\u00e9e d\u00e9finie positive et \u03bb\u00b2 \u2264",
      "1e-16 (\u00e9cart r\u00e9siduel de l'ordre de 1e-8 erreur type), 100 it\u00e9rations au plus ; d\u00e9part :",
      "moindres carr\u00e9s de logit(D/E^c) sur les \u00e2ges \u00e0 d\u00e9c\u00e8s, sinon (logit de",
      "min(\u03a3D/\u03a3E^c, \u00bd) ; c = 0,1) ; unicit\u00e9 du maximum non \u00e9tablie")

# Statuts (E2.20) des grandeurs de l'étape sous K2 et sous K1 (spécification
# de #431, § 1.2 et § 1.7) : grandeur, statut ; toujours toutes les lignes ;
# textes communs repris de STATUTS_FERMETURE (`intervalle` sous K1 identique),
# sauf `intervalle` sous K2 (lieu de l'ajustement) et `qx_remplacee` (loi de
# Kannisto ajustée). Réserve d'indépendance de `intervalles_parametres` et
# `intervalle_force_cellule` : MENTION_INTERVALLE_FERMETURE, écrite en entier
# sur chacune des deux lignes (#452 ; spécification d'actuary-approfondi,
# commentaire 7405983167 ; avis de forme F452) ; `parametres_estimes`,
# estimation ponctuelle, n'en porte pas (#159).
STATUTS_KANNISTO_K2 <- local({
  l <- list(
    c("parametres_estimes", paste("\u03b8\u0302 = (ln b\u0302, \u0109) maximise \u2113*(\u03b8) = \u03a3 [D_x ln",
                                      "\u0394H_x \u2212 E^c_x \u0394H_x] sur les \u00e2ges de [x*, x_max] d'exposition",
                                      "centrale positive (vraisemblance de Poisson \u00e0 exposition centrale fix\u00e9e,",
                                      "moins la constante \u03a3 D_x ln E^c_x ; convention 0 \u00b7 ln 0 = 0, les",
                                      "\u00e2ges d'exposition centrale nulle et sans d\u00e9c\u00e8s compt\u00e9s \u00e0",
                                      "part) ; d\u00e9c\u00e8s et exposition centrale somm\u00e9s par \u00e2ge sur les",
                                      "ann\u00e9es sous une table par ann\u00e9e (la vraisemblance par ann\u00e9e n'en",
                                      "diff\u00e8re que d'une constante) ; estimation de statut asymptotique (loi de",
                                      "Kannisto suppos\u00e9e exacte sur la plage d'ajustement, unit\u00e9s",
                                      "ind\u00e9pendantes), valeur obtenue par approximation num\u00e9rique (\u00e9cart",
                                      "r\u00e9siduel de l'ordre de 1e-8 erreur type)")),
    c("intervalles_parametres", paste("intervalles normaux sur l'\u00e9chelle de \u03b8 = (ln b, c) :",
                                          "\u03b8\u0302_j \u00b1 z se_j, z = qnorm((1 + niveau)/2),",
                                          "erreurs types tir\u00e9es de l'inverse de l'information de Fisher attendue au",
                                          "point estim\u00e9, calcul\u00e9e sur la plage d'ajustement ; asymptotiques et",
                                          "conditionnels \u00e0 la forme de Kannisto (l'erreur de mod\u00e8le n'est pas",
                                          "couverte) ;", MENTION_INTERVALLE_FERMETURE)),
    c("force_cellule", paste("\u0394H_x = H(x + 1) \u2212 H(x) = log1p(plogis(ln b + c x) expm1(c))/c, identit\u00e9",
                                 "exacte (forme close) \u00e9valu\u00e9e par approximation num\u00e9rique (quelques",
                                 "unit\u00e9s de dernier rang) ; q_x = 1 \u2212 exp(\u2212\u0394H_x)")),
    c("intervalle_force_cellule", paste("m\u00e9thode delta sur logit \u0394H_x : bornes plogis(logit \u0394H_x",
                                            "\u00b1 z se), dans ]0, 1[, z = qnorm((1 + niveau)/2) ; asymptotique,",
                                            "conditionnel \u00e0 la forme de Kannisto ;", MENTION_INTERVALLE_FERMETURE,
                                            "; aux \u00e2ges de la plage d'ajustement seulement")),
    c("residus", paste("r\u00e9sidus de Pearson (D \u2212 A)/\u221aA et de d\u00e9viance signe(D \u2212 A) \u221a(2",
                           "[D ln(D/A) \u2212 (D \u2212 A)]), A = E^c_x \u0394\u0124_x (colonne attendus de",
                           "ajustement_ages, sous la loi ajust\u00e9e ; distincts des attendus de la zone ferm\u00e9e),",
                           "convention 0 \u00b7 ln 0 = 0, sur les cellules somm\u00e9es par \u00e2ge ; descriptifs, sans",
                           "seuil, sans verdict ; NA aux \u00e2ges d'exposition centrale nulle (\u00e9tat",
                           "exposition_nulle)")),
    c("deviance", paste("somme des carr\u00e9s des r\u00e9sidus de d\u00e9viance sur les \u00e2ges d'exposition",
                            "centrale positive, avec ses degr\u00e9s de libert\u00e9 (nombre de ces \u00e2ges moins 2),",
                            "sur les cellules somm\u00e9es par \u00e2ge ; descriptive, aucune p-valeur, aucun verdict")),
    c("convergence", paste("algorithme d\u00e9crit par le texte `algorithme` des param\u00e8tres ; convergence",
                               "consign\u00e9e par le nombre d'it\u00e9rations ; le d\u00e9cr\u00e9ment de Newton final",
                               "n'est pas restitu\u00e9 (valeur de l'ordre de l'arrondi) ; unicit\u00e9 du maximum non",
                               "\u00e9tablie")),
    c("survie_loi_fin_sur_raccordement", paste("S(\u03c9)/S(x_r) = exp(\u2212(H(\u03c9) \u2212 H(x_r))) sous la loi",
                                                   "ajust\u00e9e non tronqu\u00e9e, H(\u03c9) \u2212 H(x_r) =",
                                                   "log1p(plogis(ln b + c x_r) expm1(c (\u03c9 \u2212 x_r)))/c ;",
                                                   "\u00e9gale \u00e0 l_\u03c9/l_{x_r} de la table finale en",
                                                   "arithm\u00e9tique exacte (somme t\u00e9lescopique), approximation",
                                                   "num\u00e9rique ; masse que q_\u03c9 = 1 fait mourir en \u03c9, que la",
                                                   "loi r\u00e9partirait au-del\u00e0 de \u03c9 ; si expm1(c (\u03c9 \u2212 x_r))",
                                                   "d\u00e9borde en double pr\u00e9cision, H(\u03c9) \u2212 H(x_r) est \u00e9valu\u00e9e par",
                                                   "ln(1 + e^u) = max(u, 0) + log1p(e^{\u2212|u|}), u = ln b + c t (identit\u00e9",
                                                   "exacte) ; S(\u03c9)/S(x_r) \u2265 e^{\u2212(\u03c9 \u2212 x_r)} > 0")),
    c("qx_remplacee", paste("q_x = 1 \u2212 exp(\u2212\u0394H_x) de la loi de Kannisto ajust\u00e9e, aux \u00e2ges de",
                                "la plage de la table construite \u00e0 partir de x_r ; statut des param\u00e8tres",
                                "estim\u00e9s, sans intervalle sur q_x hors de la plage d'ajustement")),
    c("qx_extrapolee", paste("valeur d'une forme suppos\u00e9e au-del\u00e0 de la plage de la table construite, dont",
                                 "le risque de mod\u00e8le n'est pas quantifi\u00e9")),
    c("fin_de_table", paste("q_\u03c9 = 1, convention d\u00e9clar\u00e9e de l'outil qu'aucun texte ne prescrit (M406,",
                                "(4e)), sans statut statistique")),
    c("discontinuite", paste("q_{x_r} / q_{x_r \u2212 1}, premi\u00e8re valeur ferm\u00e9e sur derni\u00e8re valeur",
                                 "estim\u00e9e ; descriptif, aucun lissage du raccord ; NA si x_r est le premier \u00e2ge",
                                 "de la plage (\u00e9tat premier_age_plage) ou si q_{x_r \u2212 1} vaut 0 (\u00e9tat",
                                 "q_avant_nul : rapport non d\u00e9fini, q_{x_r \u2212 1} restitu\u00e9)")),
    c("remplacement", paste("q ferm\u00e9 / q construit \u00e0 chaque \u00e2ge remplac\u00e9 ; descriptif ; NA si q",
                                "construit vaut 0 (\u00e9tat qx_construite_nulle : rapport non d\u00e9fini, les deux q",
                                "restitu\u00e9s)")),
    c("attendus", paste("A_x = E^c_x m_x, m_x = \u2212ln(1 \u2212 q_x) de la table finale, tenue pour fixe ;",
                            "d\u00e9c\u00e8s et exposition somm\u00e9s sur les ann\u00e9es sous une table par ann\u00e9e")),
    c("intervalle", paste("intervalle exact de Poisson sur O/A, au niveau d\u00e9clar\u00e9 : [qgamma((1",
                              "\u2212 niveau)/2, O), qgamma((1 + niveau)/2, O + 1)] / A, borne inf\u00e9rieure 0 si O = 0",
                              "; exact sous O ~ Poisson(\u03b8 A) \u00e0 table fix\u00e9e et E^c donn\u00e9e, couverture",
                              "\u2265 niveau (intervalle exact conservatif), asymptotique sous le mod\u00e8le de survie ;",
                              "qgamma, approximation num\u00e9rique ;", MENTION_INTERVALLE_FERMETURE,
                              "; il porte sur O/A, non sur la",
                              "loi de fermeture ; non calibr\u00e9 aux \u00e2ges remplac\u00e9s de la plage d'ajustement,",
                              "o\u00f9 la loi a \u00e9t\u00e9 ajust\u00e9e sur ces m\u00eames observations (directement :",
                              "la vraisemblance de K2 porte sur ces d\u00e9c\u00e8s et ces expositions) ; aux \u00e2ges",
                              "extrapol\u00e9s, contr\u00f4le hors \u00e9chantillon, de faible puissance ; aucun verdict")),
    c("au_dela_fin_table", paste("d\u00e9c\u00e8s et exposition aux \u00e2ges sup\u00e9rieurs \u00e0 \u03c9,",
                                     "restitu\u00e9s sans verdict : une exposition positive au-del\u00e0 de \u03c9",
                                     "contredit q_\u03c9 = 1")))
  data.frame(grandeur = vapply(l, `[`, "", 1L), statut = vapply(l, `[`, "", 2L), stringsAsFactors = FALSE)
})

STATUTS_KANNISTO_K1 <- local({
  l <- list(
    c("parametres_estimes", paste("calcul d\u00e9terministe \u00e0 partir de la table construite : \u0109 = \u03a3 (s",
                                      "\u2212 s\u0304)(y \u2212 \u0233) / \u03a3 (s \u2212 s\u0304)\u00b2, ln b\u0302 =",
                                      "\u0233 \u2212 \u0109 s\u0304, y = logit m_x, m_x = \u2212ln(1 \u2212 q_x), s = x +",
                                      "\u00bd, sur [x*, x_max] (moindres carr\u00e9s ordinaires) ; r\u00e9sultat exact en",
                                      "arithm\u00e9tique exacte, approximation num\u00e9rique en double pr\u00e9cision ;",
                                      "sans intervalle, aucune propri\u00e9t\u00e9 d'estimateur \u00e9tablie (E2.20) ;",
                                      "approxime logit \u03bc(x + \u00bd) par logit \u0394H_x,",
                                      "|\u0394H_x/\u03bc(x+\u00bd) \u2212 1| \u2264 2 sinh(c/2)/c \u2212 1 pour tout c > 0",
                                      "(\u2248 c\u00b2/24 quand c est petit) : sur une table exactement de Kannisto, \u0109",
                                      "porte un biais de forme (calcul d\u00e9terministe (approximation num\u00e9rique) ; valeur relev\u00e9e par",
                                      "constat de mesure : \u22121,6e-4 en relatif pour b =",
                                      "e\u207b\u00b9\u2070, c = 0,1, plage 80-100)")),
    c("survie_loi_fin_sur_raccordement", paste("S(\u03c9)/S(x_r) = exp(\u2212(H(\u03c9) \u2212 H(x_r))) sous la loi",
                                                   "ajust\u00e9e non tronqu\u00e9e, H(\u03c9) \u2212 H(x_r) =",
                                                   "log1p(plogis(ln b + c x_r) expm1(c (\u03c9 \u2212 x_r)))/c ;",
                                                   "\u00e9gale \u00e0 l_\u03c9/l_{x_r} de la table finale en",
                                                   "arithm\u00e9tique exacte (somme t\u00e9lescopique), approximation",
                                                   "num\u00e9rique ; masse que q_\u03c9 = 1 fait mourir en \u03c9, que la",
                                                   "loi r\u00e9partirait au-del\u00e0 de \u03c9 ; si expm1(c (\u03c9 \u2212 x_r))",
                                                   "d\u00e9borde en double pr\u00e9cision, H(\u03c9) \u2212 H(x_r) est \u00e9valu\u00e9e par",
                                                   "ln(1 + e^u) = max(u, 0) + log1p(e^{\u2212|u|}), u = ln b + c t (identit\u00e9",
                                                   "exacte) ; S(\u03c9)/S(x_r) \u2265 e^{\u2212(\u03c9 \u2212 x_r)} > 0")),
    c("qx_remplacee", paste("q_x = 1 \u2212 exp(\u2212\u0394H_x) de la loi de Kannisto ajust\u00e9e, aux \u00e2ges de",
                                "la plage de la table construite \u00e0 partir de x_r ; calcul d\u00e9terministe, sans",
                                "intervalle")),
    c("qx_extrapolee", paste("valeur d'une forme suppos\u00e9e au-del\u00e0 de la plage de la table construite, dont",
                                 "le risque de mod\u00e8le n'est pas quantifi\u00e9")),
    c("fin_de_table", paste("q_\u03c9 = 1, convention d\u00e9clar\u00e9e de l'outil qu'aucun texte ne prescrit (M406,",
                                "(4e)), sans statut statistique")),
    c("discontinuite", paste("q_{x_r} / q_{x_r \u2212 1}, premi\u00e8re valeur ferm\u00e9e sur derni\u00e8re valeur",
                                 "estim\u00e9e ; descriptif, aucun lissage du raccord ; NA si x_r est le premier \u00e2ge",
                                 "de la plage (\u00e9tat premier_age_plage) ou si q_{x_r \u2212 1} vaut 0 (\u00e9tat",
                                 "q_avant_nul : rapport non d\u00e9fini, q_{x_r \u2212 1} restitu\u00e9)")),
    c("remplacement", paste("q ferm\u00e9 / q construit \u00e0 chaque \u00e2ge remplac\u00e9 ; descriptif ; NA si q",
                                "construit vaut 0 (\u00e9tat qx_construite_nulle : rapport non d\u00e9fini, les deux q",
                                "restitu\u00e9s)")),
    c("attendus", paste("A_x = E^c_x m_x, m_x = \u2212ln(1 \u2212 q_x) de la table finale, tenue pour fixe ;",
                            "d\u00e9c\u00e8s et exposition somm\u00e9s sur les ann\u00e9es sous une table par ann\u00e9e")),
    c("intervalle", paste("intervalle exact de Poisson sur O/A, au niveau d\u00e9clar\u00e9 : [qgamma((1",
                              "\u2212 niveau)/2, O), qgamma((1 + niveau)/2, O + 1)] / A, borne inf\u00e9rieure 0 si O = 0",
                              "; exact sous O ~ Poisson(\u03b8 A) \u00e0 table fix\u00e9e et E^c donn\u00e9e, couverture",
                              "\u2265 niveau (intervalle exact conservatif), asymptotique sous le mod\u00e8le de survie ;",
                              "qgamma, approximation num\u00e9rique ;", MENTION_INTERVALLE_FERMETURE,
                              "; il porte sur O/A, non sur la",
                              "loi de fermeture ; non calibr\u00e9 aux \u00e2ges remplac\u00e9s de la plage d'ajustement,",
                              "o\u00f9 la loi a \u00e9t\u00e9 ajust\u00e9e sur ces m\u00eames observations (\u00e0",
                              "travers la table construite) ; aux \u00e2ges extrapol\u00e9s, contr\u00f4le hors",
                              "\u00e9chantillon, de faible puissance ; aucun verdict")),
    c("exposition_centrale_absente", paste("sans exposition centrale (recette agr\u00e9gats \u00e0 exposition",
                                               "initiale seule) : d\u00e9c\u00e8s et exposition initiale restitu\u00e9s ;",
                                               "attendus, rapports et intervalles non calcul\u00e9s ; aucun attendu",
                                               "binomial substitu\u00e9 (convention unique des attendus sur E^c)")),
    c("au_dela_fin_table", paste("d\u00e9c\u00e8s et exposition aux \u00e2ges sup\u00e9rieurs \u00e0 \u03c9,",
                                     "restitu\u00e9s sans verdict : une exposition positive au-del\u00e0 de \u03c9",
                                     "contredit q_\u03c9 = 1")))
  data.frame(grandeur = vapply(l, `[`, "", 1L), statut = vapply(l, `[`, "", 2L), stringsAsFactors = FALSE)
})

# --- procédure de type Coale-Kisker, généralisée (#433 ; spécification
# d'actuary-approfondi, commentaire 7348410036 de #433, § 2 à 5 ; M668, M669 ;
# ADR 0020, quatrième annotation du 02/12/2026) : textes repris mot pour mot,
# visés au commit.

# Forme et adéquation (A5), référence de méthode (citation sous M649,
# confirmée par M668), écarts (E1).
FORME_COALE_KISKER <- paste(
  "forme : ln m_x quadratique en x de x_p \u2212 1 \u00e0 x_T (k_x = ln(m_x/m_{x\u22121}) affine",
  "en x, k_x = k_{x_p} + s(x \u2212 x_p)), m_x = \u2212ln(1 \u2212 q_x) force constante de",
  "cellule, passant par m_{x_p\u22121} de la table construite et par m_{x_T} d\u00e9clar\u00e9e ;",
  "k_{x_p} pente moyenne de ln m sur la fen\u00eatre de pente d\u00e9clar\u00e9e ; l'\u00e2ge",
  "pivot x_p est l'\u00e2ge de raccordement ; m constant de x_T \u00e0 \u03c9 \u2212 1, r\u00e8gle",
  "non tir\u00e9e de la source (M406, (4d)) ; q_\u03c9 = 1 (convention de l'outil) ;",
  "ad\u00e9quation \u00e0 la plage d'\u00e2ges vis\u00e9e non document\u00e9e par une source lue")

REFERENCE_METHODE_COALE_KISKER <- paste(
  "Coale et Kisker (1990), Asian and Pacific Population Forum 4(1), p. 17-18,",
  "http://hdl.handle.net/10125/3598, consult\u00e9 le 25/10/2026 ; non relu sur l'image ; SHA-256",
  "non mesur\u00e9 ; MD5 d\u00e9clar\u00e9 par l'archive d4c43b24ed66cce463bdf779c22052b1, non",
  "mesur\u00e9 ; cit\u00e9e sans SHA-256 complet par d\u00e9rogation du mainteneur \u00e0 E2.25,",
  "pour cette source seulement (M649, confirm\u00e9e par M668) ; proc\u00e9dure d\u00e9crite",
  "d'apr\u00e8s le relev\u00e9 du 25/10/2026 (k_x = k\u2088\u2085 + s(x \u2212 85), s =",
  "\u2212[ln(m\u2088\u2084/m\u2081\u2081\u2080) + 26 k\u2088\u2085]/325, k\u2088\u2085 =",
  "ln(m\u2088\u2088/m\u2088\u2081)/7), dite \u00ab de type Coale-Kisker,",
  "g\u00e9n\u00e9ralis\u00e9e \u00bb")

ECARTS_COALE_KISKER <- paste(
  "g\u00e9n\u00e9ralis\u00e9e : \u00e2ge pivot (\u00e9gal \u00e0 l'\u00e2ge de raccordement), x_T,",
  "m_{x_T}, fen\u00eatre de pente et \u03c9 d\u00e9clar\u00e9s sans valeur par d\u00e9faut, aucune",
  "valeur de la source employ\u00e9e comme d\u00e9faut (d'apr\u00e8s le relev\u00e9, la source",
  "fixe x_p = 85, x_T = 110, m\u2081\u2081\u2080 = 1,0 pour les hommes et 0,8 pour les femmes,",
  "fen\u00eatre 81-88) ; m_{x_p\u22121} non liss\u00e9 (la source lisse m\u2088\u2084 sur 82-86,",
  "forme du lissage non relev\u00e9e) ; m lu comme force constante de cellule (la source raisonne",
  "sur un taux central : m = 1 donne q \u2248 0,632 contre 0,667 sous r\u00e9partition uniforme) ;",
  "s \u00e9crit sous sa forme alg\u00e9brique, le signe moins omis dans la formule imprim\u00e9e",
  "pour les hommes n'\u00e9tant pas repris ; m_{x_T} \u00e9gal \u00e0 la valeur d\u00e9clar\u00e9e",
  "par construction ; m constant au-del\u00e0 de x_T puis q_\u03c9 = 1, r\u00e8gle non tir\u00e9e",
  "de la source (M406, (4d))")

# Statuts (E2.20) des grandeurs de l'étape sous la procédure (spécification de
# #433, § 5) : grandeur, statut ; toujours toutes les lignes, suivies de
# STATUTS_SENSIBILITE_FERMETURE (inchangé) ; textes communs repris de
# STATUTS_FERMETURE (mêmes octets) ; qx_extrapolee : texte commun, puis « ; »
# et la phrase propre ; intervalle : début du texte commun (jusqu'à « non sur
# la loi de fermeture ; », recopié), puis la phrase propre, qui remplace la
# fin (lieu de l'ajustement, âges extrapolés). Ces
# phrases vivent ici, non dans les statuts communs de la sensibilité, pour ne
# pas changer les textes de R18.
STATUTS_COALE_KISKER <- local({
  commun <- function(g) STATUTS_FERMETURE$statut[match(g, STATUTS_FERMETURE$grandeur)]
  l <- list(
    c("parametres_calcules", paste("k_{x_p} = ln(m_u/m_l)/(u \u2212 l), [l, u] fen\u00eatre de pente, et s =",
                                   "[ln(m_{x_T}/m_{x_p\u22121}) \u2212 n k_{x_p}]/(n(n \u2212 1)/2), n = x_T \u2212 x_p +",
                                   "1, m = \u2212ln(1 \u2212 q) de la table construite \u00e0 x_p \u2212 1 et sur la",
                                   "fen\u00eatre ; calcul d\u00e9terministe, r\u00e9sultat exact en arithm\u00e9tique",
                                   "exacte, approximation num\u00e9rique en double pr\u00e9cision ; sans intervalle,",
                                   "aucune propri\u00e9t\u00e9 d'estimateur \u00e9tablie (E2.20) ; reproduit exactement",
                                   "une table dont ln m est quadratique sur les \u00e2ges lus et jusqu'\u00e0 x_T si la",
                                   "fen\u00eatre est centr\u00e9e sur x_p ((l + u + 1)/2 = x_p) et si m_{x_T} est sa",
                                   "valeur, en particulier une loi de Gompertz pour toute fen\u00eatre ; centre de la",
                                   "fen\u00eatre restitu\u00e9")),
    c("qx_remplacee", paste("q_x = 1 \u2212 exp(\u2212m_x), ln m_x = ln m_{x_p\u22121} + j k_{x_p} + s j(j \u2212",
                            "1)/2, j = x \u2212 x_p + 1, aux \u00e2ges de la plage de la table construite de",
                            "x_p \u00e0 x_T \u2212 1, et m_x = m_{x_T} d\u00e9clar\u00e9e aux \u00e2ges de la plage \u00e0",
                            "partir de x_T s'il y en a (r\u00e8gle non tir\u00e9e de la source, M406, (4d)) ;",
                            "calcul d\u00e9terministe, sans intervalle ; valeur d'une forme suppos\u00e9e d\u00e8s",
                            "l'\u00e2ge pivot, dont le risque de mod\u00e8le n'est pas quantifi\u00e9")),
    c("qx_extrapolee", paste(commun("qx_extrapolee"), "; de x_T \u00e0 \u03c9 \u2212 1, m constant \u00e9gal \u00e0",
                             "m_{x_T} d\u00e9clar\u00e9e, r\u00e8gle non tir\u00e9e de la source (M406, (4d))")),
    c("force_terminale", paste("m_{x_T} d\u00e9clar\u00e9e, hypoth\u00e8se de construction non estim\u00e9e, avec sa",
                               "provenance en texte libre (M647, A4), restitu\u00e9e telle quelle ; aucune valeur de",
                               "la source employ\u00e9e comme d\u00e9faut")),
    c("pente_negative", paste("nombre d'\u00e2ges de [x_p, x_T] o\u00f9 k_x < 0 ; avertissement",
                              "coale_kisker_pente_negative, sans refus ni verdict")),
    c("variante_age_fin_table", paste("k_{x_p} et s ne d\u00e9pendent pas de \u03c9 : une variante \u03c9\u2032 ne change",
                                      "que la queue \u00e0 m constant (x_T \u00e0 \u03c9\u2032 \u2212 1) et l'\u00e2ge",
                                      "o\u00f9 q = 1")),
    c("fin_de_table", commun("fin_de_table")),
    c("discontinuite", commun("discontinuite")),
    c("remplacement", commun("remplacement")),
    c("attendus", commun("attendus")),
    c("intervalle", paste("intervalle exact de Poisson sur O/A, au niveau d\u00e9clar\u00e9 : [qgamma((1 \u2212 niveau)/2, O),",
                          "qgamma((1 + niveau)/2, O + 1)] / A, borne inf\u00e9rieure 0 si O = 0 ; exact sous O ~ Poisson(\u03b8 A)",
                          "\u00e0 table fix\u00e9e et E^c donn\u00e9e, couverture \u2265 niveau (intervalle exact conservatif),",
                          "asymptotique sous le mod\u00e8le de survie ; qgamma, approximation num\u00e9rique ;",
                          MENTION_INTERVALLE_FERMETURE,
                          "; il porte sur O/A, non sur la loi de fermeture ; non calibr\u00e9 aux \u00e2ges de la",
                          "fen\u00eatre de pente lus par la proc\u00e9dure (\u00e0 travers la table construite) ; ailleurs, contr\u00f4le",
                          "de faible puissance ; aucun verdict")),
    c("exposition_centrale_absente", commun("exposition_centrale_absente")),
    c("au_dela_fin_table", commun("au_dela_fin_table")))
  data.frame(grandeur = vapply(l, `[`, "", 1L), statut = vapply(l, `[`, "", 2L), stringsAsFactors = FALSE)
})

# --- observations de la zone fermée en montants (#632 ; textes d'actuary du
# 24/12/2026 ; ADR 0027, annotation du même jour, (e))

# Statuts des deux tables en montants, par grandeur, sans chiffre de simulation ;
# bornes_* : statut commun aux deux bornes. Les textes du module brut sont marqués
# UTF-8 avant d'être assemblés, comme MENTION_INTERVALLE_FERMETURE.
# STATUTS_BORNES_MONTANTS_COALE_KISKER : bornes sous la procédure de type
# Coale-Kisker, qui n'a pas de plage d'ajustement.
STATUTS_FERMETURE_MONTANTS <- local({
  utf8 <- function(t) {
    k <- Encoding(t) == "unknown" & validUTF8(t)
    Encoding(t[k]) <- "UTF-8"
    t
  }
  regime <- utf8(REGIME_MONTANTS); indep <- utf8(INDEP_MONTANTS)
  c(exposition_centrale_ponderee = paste("descriptif : E^w, somme des montants en vigueur, chacun multipli\u00e9 par sa dur\u00e9e",
                                         "d'exposition centrale \u00e0 l'\u00e2ge ; somm\u00e9e sur les ann\u00e9es sous une table par",
                                         "ann\u00e9e et, pour un groupe, sur ses \u00e2ges"),
    attendus_ponderes = paste("A^w_x = E^w_x m_x, m_x = -ln(1 - q_x) de la table finale, tenue pour fixe ; montants des",
                              "d\u00e9c\u00e8s et montants expos\u00e9s somm\u00e9s sur les ann\u00e9es sous une table par ann\u00e9e"),
    rapport_oa_pondere = "descriptif : D^w / A^w, \u00e0 table fix\u00e9e ; non d\u00e9fini si A^w = 0",
    bornes_fay_feuer_ponderees = paste(regime, ": intervalle gamma de Fay-Feuer de D^w / A^w, \u00e0 table fix\u00e9e ;",
                                       utf8(HORS_REGIME_FF), "il porte sur D^w / A^w, non sur la loi de fermeture, et",
                                       "n\u00e9glige l'incertitude de la table ; non calibr\u00e9 aux \u00e2ges remplac\u00e9s de la plage",
                                       "d'ajustement, o\u00f9 la loi a \u00e9t\u00e9 ajust\u00e9e sur ces m\u00eames observations (\u00e0 travers la",
                                       "table construite) ; aux \u00e2ges extrapol\u00e9s, contr\u00f4le hors \u00e9chantillon, de faible",
                                       "puissance ; aucun verdict ;", indep),
    bornes_asymptotiques_ponderees = paste(regime, ": intervalle log-normal de D^w / A^w, \u00e0 table fix\u00e9e ;",
                                           utf8(HORS_REGIME_LN), "m\u00eames limites que l'intervalle de Fay-Feuer aux \u00e2ges",
                                           "remplac\u00e9s et extrapol\u00e9s ; aucun verdict ;", indep),
    au_dela_fin_table_pondere = paste("montants des d\u00e9c\u00e8s et montants expos\u00e9s aux \u00e2ges sup\u00e9rieurs \u00e0 \u03c9, restitu\u00e9s sans",
                                      "attendu ni verdict ; rapport, bornes, concentration_montant et deces_effectifs non calcul\u00e9s,",
                                      "NA ; un montant expos\u00e9 au-del\u00e0 de \u03c9 contredit q_\u03c9 = 1"),
    # Littéral non échappé, au même codage que les textes du module brut.
    utf8(statuts_sommes_montants("de l'âge ou des âges du groupe")))
})
STATUTS_BORNES_MONTANTS_COALE_KISKER <- local({
  utf8 <- function(t) {
    if (Encoding(t) == "unknown" && validUTF8(t)) Encoding(t) <- "UTF-8"
    t
  }
  regime <- utf8(REGIME_MONTANTS); indep <- utf8(INDEP_MONTANTS)
  c(bornes_fay_feuer_ponderees = paste(regime, ": intervalle gamma de Fay-Feuer de D^w / A^w, \u00e0 table fix\u00e9e ;",
                                       utf8(HORS_REGIME_FF), "il porte sur D^w / A^w, non sur la loi de fermeture, et",
                                       "n\u00e9glige l'incertitude de la table ; non calibr\u00e9 aux \u00e2ges de la fen\u00eatre de pente",
                                       "lus par la proc\u00e9dure (\u00e0 travers la table construite) ; ailleurs, contr\u00f4le de",
                                       "faible puissance ; aucun verdict ;", indep),
    bornes_asymptotiques_ponderees = paste(regime, ": intervalle log-normal de D^w / A^w, \u00e0 table fix\u00e9e ;",
                                           utf8(HORS_REGIME_LN), "m\u00eames limites que l'intervalle de Fay-Feuer aux \u00e2ges",
                                           "de la fen\u00eatre de pente et ailleurs ; aucun verdict ;", indep))
})

# Table des statuts de l'étape sous une pondération par les montants (#632) :
# `statuts` (grandeur, statut), où attendus et intervalle, grandeurs en
# décomptes, prennent NON_CALCULE, puis une ligne par grandeur en montants.
# `par_tete` : montants d'une même tête sommés ; sinon, ajout de SANS_TETE aux
# bornes et aux trois grandeurs que la somme des carrés détermine.
statuts_fermeture_ponderes <- function(statuts, methode, par_tete) {
  statuts$statut[statuts$grandeur %in% c("attendus", "intervalle")] <- texte_moteur(NON_CALCULE)
  s <- STATUTS_FERMETURE_MONTANTS
  if (identical(methode, "coale_kisker"))
    s[names(STATUTS_BORNES_MONTANTS_COALE_KISKER)] <- STATUTS_BORNES_MONTANTS_COALE_KISKER
  s <- texte_moteur(s)
  if (!par_tete) {
    ajout <- sub("^bornes_.*$", "bornes", names(s))
    k <- ajout %in% names(SANS_TETE)
    s[k] <- paste(s[k], texte_moteur(SANS_TETE)[ajout[k]])
  }
  rbind(statuts, data.frame(grandeur = names(s), statut = unname(s), stringsAsFactors = FALSE))
}

# --- sensibilité des espérances de vie et des facteurs de rente (#432 ;
# spécification d'actuary-approfondi, commentaire 7344943365 de #432, § 1 à
# 3 ; ADR 0020, point 8.4 et troisième annotation du 02/12/2026, M662 à M667)

# Conventions de paiement du facteur de rente (M665 : paiement annuel ; le
# fractionnement relève de #132) ; `continu` est une convention interne de
# facteur_rente() (e̊ au taux 0), jamais une valeur du plan.
CONVENTIONS_PAIEMENT_FERMETURE <- c("a_echoir", "echu")
# Valeur explicite du gouvernant variante_methode sans variante de méthode
# (M662 : valeur, non défaut).
VARIANTE_METHODE_AUCUNE <- "aucune"
# Variantes restituées, dans l'ordre des lignes de
# resultat$sensibilite_variantes (par segment) ; grandeurs de
# resultat$sensibilite ; états d'une ligne.
VARIANTES_SENSIBILITE <- c("table_finale", "non_tronquee", "age_fin_table", "methode", "methode_non_tronquee")
GRANDEURS_SENSIBILITE <- c("esperance_vie_abregee", "esperance_vie_complete", "facteur_rente")
ETATS_SENSIBILITE <- c("produite", "troncature_non_atteinte")
# Série non tronquée de Kannisto (F6) : reste majoré relatif au plus
# SERIE_KANNISTO_EPSILON ; âge de troncature cherché au plus
# SERIE_KANNISTO_PLAFOND ans au-delà de ω (garde-fou : sous i >= 0 et c > 0,
# jamais atteint en pratique ; atteint, la valeur vaut NA sous l'état
# troncature_non_atteinte, sans refus).
SERIE_KANNISTO_EPSILON <- .Machine$double.eps
SERIE_KANNISTO_PLAFOND <- 5000L

# Statuts (E2.20) des grandeurs de la sensibilité, communs aux trois méthodes
# et ajoutés aux statuts de l'étape (spécification de #432, § 3) : textes
# visés par actuary le 02/12/2026 (reprise de #432) ; toujours les six lignes.
STATUTS_SENSIBILITE_FERMETURE <- local({
  l <- list(
    c("esperance_vie_abregee", paste("e_x = \u03a3_{k=1}^{K} \u2096p_x, K = \u03c9 \u2212 x : esp\u00e9rance de vie abr\u00e9g\u00e9e (esp\u00e9rance du nombre",
                                     "d'ann\u00e9es enti\u00e8res v\u00e9cues au-del\u00e0 de x), facteur de rente \u00e9chue au taux 0 calcul\u00e9 par",
                                     "la m\u00eame fonction ; \u2096p_x = exp(\u2212\u03a3 m), m = \u2212ln(1 \u2212 q) ; somme jusqu'\u00e0 \u03c9, terme de \u03c9",
                                     "compris (q_\u03c9 = 1 annule les suivants) ; aucune hypoth\u00e8se de r\u00e9partition dans l'ann\u00e9e ;",
                                     "r\u00e9sultat exact en arithm\u00e9tique exacte, approximation num\u00e9rique ; h\u00e9rite du statut des",
                                     "q_x \u00e2ge par \u00e2ge (table construite en de\u00e7\u00e0 de x_r, forme suppos\u00e9e dans la zone ferm\u00e9e),",
                                     "sans intervalle")),
    c("esperance_vie_complete", paste("e\u030a_x = \u03a3_{k=0}^{K\u22121} \u2096p_x g(m_{x+k}), K = \u03c9 \u2212 x, g(y) = (1 \u2212 e^{\u2212y})/y, g(0) = 1, g(+\u221e) =",
                                      "0 : int\u00e9grale de la survie sous la r\u00e8gle unique du moteur (force constante sur chaque",
                                      "ann\u00e9e d'\u00e2ge [y, y + 1)), exacte sous cette r\u00e8gle, qui diff\u00e8re de e_x + \u00bd (r\u00e9partition",
                                      "uniforme, non retenue) ; q_\u03c9 = 1 (force infinie) : d\u00e9c\u00e8s en \u03c9, aucune dur\u00e9e v\u00e9cue",
                                      "au-del\u00e0 ; r\u00e9sultat exact en arithm\u00e9tique exacte, approximation num\u00e9rique ; h\u00e9rite du",
                                      "statut des q_x \u00e2ge par \u00e2ge (table construite en de\u00e7\u00e0 de x_r, forme suppos\u00e9e dans la",
                                      "zone ferm\u00e9e), sans intervalle")),
    c("facteur_rente", paste("\u00e4_x = \u03a3_{k=0}^{K} v\u1d4f \u2096p_x (\u00e0 \u00e9choir) ou a_x = \u03a3_{k=1}^{K} v\u1d4f \u2096p_x (\u00e9chu), K = \u03c9 \u2212 x, v = 1/(1",
                             "+ i), taux technique d\u00e9clar\u00e9, paiement annuel, facteur pur sans chargement ; \u2096p_x = exp(\u2212\u03a3",
                             "m), m = \u2212ln(1 \u2212 q) ; somme jusqu'\u00e0 \u03c9, terme de \u03c9 compris (q_\u03c9 = 1 annule les suivants) ;",
                             "r\u00e9sultat exact en arithm\u00e9tique exacte, approximation num\u00e9rique ; h\u00e9rite du statut des q_x",
                             "\u00e2ge par \u00e2ge (table construite en de\u00e7\u00e0 de x_r, forme suppos\u00e9e dans la zone ferm\u00e9e), sans",
                             "intervalle")),
    c("part_zone_fermee", paste("1 \u2212 Q^{<x_r}/Q, part de la valeur Q de la ligne port\u00e9e par les termes qui d\u00e9pendent d'au",
                                "moins une valeur de la zone ferm\u00e9e de sa table (x_r de la table de la ligne, variante",
                                "comprise) ; Q^{<x_r} : m\u00eame grandeur sur la table construite restreinte aux \u00e2ges < x_r,",
                                "somm\u00e9e jusqu'\u00e0 x_r, terme de x_r compris (convention R1) ; 1 pour e et e\u030a aux \u00e2ges \u2265 x_r,",
                                "1 \u2212 1/\u00e4_x pour la rente \u00e0 \u00e9choir ; borne sup\u00e9rieure, non atteinte (elle supposerait",
                                "q_{x_r} = 1), de la baisse relative de Q que permettrait toute fermeture au m\u00eame x_r ;",
                                "exacte, approximation num\u00e9rique")),
    c("ecart_variante", paste("Q_variante \u2212 Q_table_finale, et rapport \u00e0 Q_table_finale, aux m\u00eames \u00e2ge, taux et",
                              "convention ; diff\u00e9rence d\u00e9terministe entre deux hypoth\u00e8ses de fermeture, sans intervalle ;",
                              "ne mesure pas le risque de mod\u00e8le ; variante d'\u00e2ge de fin de table : sous Kannisto, ln b et",
                              "c sont gard\u00e9s, l'\u00e9cart est un pur effet de troncature ; sous Denuit-Goderniaux, c est",
                              "r\u00e9ajust\u00e9 pour chaque \u03c9\u2032 : l'\u00e9cart m\u00eale forme et troncature ; variante de m\u00e9thode : l'\u00e9cart",
                              "m\u00eale m\u00e9thode, plage d'ajustement, x_r et \u03c9 quand ils diff\u00e8rent")),
    c("non_tronquee", paste("loi de Kannisto ajust\u00e9e prolong\u00e9e sans q_\u03c9 = 1 (q_t = 1 \u2212 exp(\u2212\u0394H_t), t \u2265 x_r), restitu\u00e9e",
                            "pour la m\u00e9thode retenue (non_tronquee) et pour la variante de m\u00e9thode (methode_non_tronquee)",
                            "quand elles sont de Kannisto (K2, K1), sans objet sinon ; seule diff\u00e9rence avec la table",
                            "tronqu\u00e9e correspondante : l'\u00e9cart de non_tronquee mesure l'effet de q_\u03c9 = 1 ; pour",
                            "methode_non_tronquee, cet effet est la diff\u00e9rence \u00e0 la ligne methode, son \u00e9cart \u00e0 la table",
                            "finale m\u00ealant m\u00e9thode et troncature ; s\u00e9rie somm\u00e9e jusqu'\u00e0 l'\u00e2ge T (convention R1), plus",
                            "petit entier \u2265 \u03c9 o\u00f9 le reste, major\u00e9 (\u03bc croissante) par v^{T\u2212x} _{T\u2212x}p_x / (e^{\u03b4+\u03bc(T)} \u2212",
                            "1) (rente, e) ou _{T\u2212x}p_x / \u03bc(T) (e\u030a, au taux 0), ne d\u00e9passe pas \u03b5 fois la valeur",
                            "tronqu\u00e9e, qui minore la valeur (\u03b5 = 2^\u221252) ; approximation num\u00e9rique \u00e0 reste major\u00e9 ; si T",
                            "atteint \u03c9 + 5 000 sans que le reste soit ainsi major\u00e9, valeur NA sous l'\u00e9tat",
                            "troncature_non_atteinte")))
  data.frame(grandeur = vapply(l, `[`, "", 1L), statut = vapply(l, `[`, "", 2L), stringsAsFactors = FALSE)
})

# Mention d'une variante de la sensibilité dans un message de refus, insérée
# après « Fermeture » ou « Fermeture (<libellé>) » : texte vide pour la
# fermeture principale (`variante` NULL : messages inchangés) ; sinon
# « , variante de méthode », « , variante non tronquée », « , variante de
# méthode non tronquée » ou « , variante d'âge de fin de table <ω′> »
# (`variante` : methode, non_tronquee, methode_non_tronquee ou ω′).
mention_variante_fermeture <- function(variante = NULL) {
  if (is.null(variante)) ""
  else if (identical(variante, "methode")) formuler(", variante de m\u00e9thode")
  else if (identical(variante, "non_tronquee")) formuler(", variante non tronqu\u00e9e")
  else if (identical(variante, "methode_non_tronquee")) formuler(", variante de m\u00e9thode non tronqu\u00e9e")
  else formuler(", variante d'\u00e2ge de fin de table %d", as.integer(variante))
}

# --- contrôles du plan (ADR 0020, point 7.6) --------------------------------------

# Méthode de fermeture : chaîne unique de METHODES_FERMETURE (gouvernant des
# paramètres propres à la méthode ; contrôlée avant
# controler_parametres_condition()). Rend TRUE, invisible.
controler_methode_fermeture <- function(methode) {
  if (!forme_exacte(methode, "character") || length(methode) != 1L || is.na(methode) ||
      !(methode %in% METHODES_FERMETURE))
    refuser("fermeture", "methode_fermeture_invalide",
            formuler(paste("La m\u00e9thode de fermeture (methode) doit \u00eatre une cha\u00eene unique, sans attribut, prise dans %s,",
                           "sans d\u00e9faut ; elle s'applique \u00e0 tous les segments du plan."),
                     liste_guillemets(METHODES_FERMETURE)),
            list(methode = methode))
  invisible(TRUE)
}

# Variante de méthode de la sensibilité (#432, M662) : chaîne unique de
# VARIANTE_METHODE_AUCUNE et METHODES_FERMETURE, second gouvernant de
# l'étape (paramètres variante_age_*), contrôlé, comme `methode`, avant
# controler_parametres_condition(). Rend TRUE, invisible.
controler_variante_methode_fermeture <- function(variante_methode) {
  if (!forme_exacte(variante_methode, "character") || length(variante_methode) != 1L || is.na(variante_methode) ||
      !(variante_methode %in% c(VARIANTE_METHODE_AUCUNE, METHODES_FERMETURE)))
    refuser("fermeture", "variante_methode_invalide",
            formuler(paste("La variante de m\u00e9thode de la sensibilit\u00e9 (variante_methode) doit \u00eatre une cha\u00eene unique, sans",
                           "attribut, prise dans %s, sans d\u00e9faut (\u00ab aucune \u00bb : pas de variante de m\u00e9thode, valeur",
                           "explicite) ; elle s'applique \u00e0 tous les segments du plan."),
                     liste_guillemets(c(VARIANTE_METHODE_AUCUNE, METHODES_FERMETURE))),
            list(variante_methode = variante_methode))
  invisible(TRUE)
}

# Libellé d'un segment cité dans un message : « sexe = « H », segment = « a » »
# (valeurs citées par citer()), « unique (sans segmentation) » sans
# segmentation. `valeurs` : character nommé par rôle.
libelle_segment_fermeture <- function(valeurs) {
  if (!length(valeurs)) return(formuler("unique (sans segmentation)"))
  paste(formuler("%s = \u00ab %s \u00bb", citer(names(valeurs)), citer(unname(valeurs))), collapse = ", ")
}

# Âge du plan écrit dans un message : %g d'un double unique, sinon une mention
# (texte formé, inséré par %s) : « (valeur illisible) » pour ce qui n'est pas un
# vecteur de longueur 1 (dont NULL, élément non lu), « (valeur non double) »
# pour un élément unique d'un autre type. Longueur lue sur unclass(v), et
# sprintf() n'appelle aucune méthode sur un double (#647) : aucune méthode de
# la classe de la valeur n'est appelée.
texte_age_fermeture <- function(v) {
  if (!(is.atomic(v) || is.list(v)) || length(unclass(v)) != 1L) return(formuler("(valeur illisible)"))
  if (is.double(v)) formuler("%g", v) else formuler("(valeur non double)")
}

# Âges des tables d'une fermeture, segment par segment dans l'ordre déclaré,
# premier défaut (spécification de #430, § 1.3 ; partagé par la fermeture
# principale et la variante de méthode de #432) :
# age_fin_table_inferieur_raccordement, raccordement_hors_plage,
# age_fin_table_dans_plage (R2) ; sous une méthode de METHODES_AVEC_PLAGE :
# plage_ajustement_invalide (préfixe « Fermeture (<libellé>) » ; deux textes,
# dans cet ordre : la forme des éléments du segment, qui cite les paramètres
# en défaut, détail parametre, puis les bornes), raccordement_avant_ajustement
# ; sous la procédure de type Coale-Kisker
# (#433 ; spécification, § 3, refus 5), préfixe « Fermeture (procédure de
# type Coale-Kisker) » : coale_kisker_age_terminal_non_superieur_raccordement
# (x_T <= x_r), coale_kisker_age_fin_table_non_superieur_terminal (omega <=
# x_T, Q3), coale_kisker_ancrage_hors_plage (x_r - 1 < premier âge de la
# plage), coale_kisker_fenetre_pente_hors_plage (l < premier âge ou u >
# dernier âge, l = x_r + d_l, u = x_r + d_u ; x_p tenu pour x_r, M669).
#   methode ; segs_decl : valeurs des segments déclarés (libellés) ; xr, om :
#   x_r et omega en integer, contrôlés avant ; age_min_ajustement,
#   age_max_ajustement : valeurs du plan (NULL sans plage) ;
#   plage_table_construite ; variante : NULL (fermeture principale, messages
#   et détails inchangés) ou "methode" (mention « , variante de méthode »
#   après « Fermeture », détail objet = "variante") ; ck : NULL hors de la
#   procédure, sinon list(age_terminal, decalage_debut, decalage_fin), valeurs
#   du plan (double), de forme contrôlée avant.
# En dernier, sous une méthode de METHODES_AVEC_PLAGE, la forme des deux
# vecteurs de la plage (#641 ; plage_ajustement_invalide, paramètres en défaut
# cités) : le contrôle par segment, par indexation, perd leurs attributs ;
# placé après lui, il en garde les refus, leurs textes et leur ordre.
# L'élément d'un segment se lit sous tryCatch() (#647) : une méthode `[` de
# classe qui lève, ou une valeur non indexable, donne NULL, refusé pour sa
# forme ; de même un élément qui n'est pas de longueur 1. Aucune méthode de
# la classe d'un élément n'est ensuite appelée (texte_age_fermeture()).
# Rend TRUE, invisible.
controler_segments_fermeture <- function(methode, segs_decl, xr, om, age_min_ajustement, age_max_ajustement,
                                         plage_table_construite, variante = NULL, ck = NULL) {
  mention <- mention_variante_fermeture(variante)
  objet <- if (!is.null(variante)) list(objet = "variante")
  pmin_ <- as.integer(plage_table_construite[1L])
  pmax_ <- as.integer(plage_table_construite[2L])
  avec_plage <- methode %in% METHODES_AVEC_PLAGE
  nom_xs <- if (is.null(variante)) "age_min_ajustement" else "variante_age_min_ajustement"
  nom_xm <- if (is.null(variante)) "age_max_ajustement" else "variante_age_max_ajustement"
  element <- function(v, i) tryCatch(v[i], error = function(e) NULL)
  forme_element <- function(v) valeurs_entieres_double(v) && length(v) == 1L
  # Refus de forme ; i : segment, xs et xm ses éléments (NULL pour le
  # contrôle de fin, qui porte sur les vecteurs entiers).
  refuser_forme <- function(en_defaut, i = NULL, xs = NULL, xm = NULL) {
    lieu <- if (is.null(i)) "" else formuler(", segment %s", libelle_segment_fermeture(segs_decl[[i]]))
    plage <- if (is.null(i)) "" else
      formuler(" [%s, %s]", texte_age_fermeture(xs), texte_age_fermeture(xm))
    details <- if (!is.null(i)) list(segment = i, age_min_ajustement = xs, age_max_ajustement = xm,
                                     plage_table_construite = plage_table_construite)
    refuser("fermeture", "plage_ajustement_invalide",
            formuler(paste("Fermeture (%s)%s%s : le(s) param\u00e8tre(s) %s de la plage d'ajustement%s doit(vent) \u00eatre un",
                           "vecteur double de valeurs enti\u00e8res finies, sans attribut (un integer est refus\u00e9)."),
                     texte_moteur(LIBELLES_METHODE_FERMETURE[[methode]]), mention, lieu, liste_guillemets(en_defaut), plage),
            c(list(parametre = en_defaut), details, objet))
  }
  for (i in seq_along(xr)) {
    if (om[i] <= xr[i])
      refuser("fermeture", "age_fin_table_inferieur_raccordement",
              formuler(paste("Fermeture%s, segment %s : l'\u00e2ge de fin de table (%d) doit \u00eatre strictement sup\u00e9rieur \u00e0 l'\u00e2ge",
                             "de raccordement (%d)."), mention, libelle_segment_fermeture(segs_decl[[i]]), om[i], xr[i]),
              c(list(segment = i, age_fin_table = om[i], age_raccordement = xr[i]), objet))
    if (xr[i] < pmin_ || xr[i] > pmax_ + 1L)
      refuser("fermeture", "raccordement_hors_plage",
              formuler(paste("Fermeture%s, segment %s : l'\u00e2ge de raccordement %d doit \u00eatre compris entre %d et %d (premier",
                             "\u00e2ge de la plage de la table construite, et dernier \u00e2ge plus un) : au-del\u00e0, la table finale",
                             "aurait un trou."), mention, libelle_segment_fermeture(segs_decl[[i]]), xr[i], pmin_, pmax_ + 1L),
              c(list(segment = i, age_raccordement = xr[i], plage_table_construite = plage_table_construite), objet))
    if (om[i] <= pmax_)
      refuser("fermeture", "age_fin_table_dans_plage",
              formuler(paste("Fermeture%s, segment %s : l'\u00e2ge de fin de table %d n'est pas sup\u00e9rieur au dernier \u00e2ge de la",
                             "plage de la table construite (%d) : des valeurs estim\u00e9es dispara\u00eetraient et q = 1 serait",
                             "impos\u00e9 \u00e0 un \u00e2ge estim\u00e9 ; \u03c9 \u00e9gal \u00e0 ce dernier \u00e2ge plus un est admis."),
                       mention, libelle_segment_fermeture(segs_decl[[i]]), om[i], pmax_),
              c(list(segment = i, age_fin_table = om[i], plage_table_construite = plage_table_construite), objet))
    if (avec_plage) {
      xs <- element(age_min_ajustement, i); xm <- element(age_max_ajustement, i)
      en_defaut <- c(nom_xs, nom_xm)[c(!forme_element(xs), !forme_element(xm))]
      if (length(en_defaut)) refuser_forme(en_defaut, i, xs, xm)
      if (!(pmin_ <= xs && xs < xm && xm <= pmax_))
        refuser("fermeture", "plage_ajustement_invalide",
                formuler(paste("Fermeture (%s)%s, segment %s : la plage d'ajustement [%s, %s] doit v\u00e9rifier",
                               "%d <= x* < x_max <= %d (au moins deux \u00e2ges, dans la plage de la table construite)."),
                         texte_moteur(LIBELLES_METHODE_FERMETURE[[methode]]), mention, libelle_segment_fermeture(segs_decl[[i]]), texte_age_fermeture(xs), texte_age_fermeture(xm), pmin_, pmax_),
                c(list(segment = i, age_min_ajustement = xs, age_max_ajustement = xm,
                       plage_table_construite = plage_table_construite), objet))
      if (xr[i] < xs)
        refuser("fermeture", "raccordement_avant_ajustement",
                formuler("Fermeture%s, segment %s : l'\u00e2ge de raccordement %d pr\u00e9c\u00e8de la plage d'ajustement (premier \u00e2ge %d).",
                         mention, libelle_segment_fermeture(segs_decl[[i]]), xr[i], as.integer(xs)),
                c(list(segment = i, age_raccordement = xr[i], age_min_ajustement = xs), objet))
    }
    if (identical(methode, "coale_kisker")) {
      xt <- ck$age_terminal[i]
      l_ <- xr[i] + ck$decalage_debut[i]
      u_ <- xr[i] + ck$decalage_fin[i]
      seg <- libelle_segment_fermeture(segs_decl[[i]])
      if (xt <= xr[i])
        refuser("fermeture", "coale_kisker_age_terminal_non_superieur_raccordement",
                formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker)%s, segment %s : l'\u00e2ge terminal x_T (%s) doit \u00eatre",
                               "strictement sup\u00e9rieur \u00e0 l'\u00e2ge de raccordement %d, qui tient lieu d'\u00e2ge pivot (au moins",
                               "deux \u00e2ges de x_p \u00e0 x_T)."), mention, seg, texte_age_fermeture(xt), xr[i]),
                c(list(segment = i, age_terminal = xt, age_raccordement = xr[i]), objet))
      if (om[i] <= xt)
        refuser("fermeture", "coale_kisker_age_fin_table_non_superieur_terminal",
                formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker)%s, segment %s : l'\u00e2ge de fin de table %d doit",
                               "\u00eatre strictement sup\u00e9rieur \u00e0 l'\u00e2ge terminal x_T (%s) ; \u03c9 = x_T + 1 est admis (m_{x_T} au",
                               "seul \u00e2ge x_T, aucun \u00e2ge au-del\u00e0)."), mention, seg, om[i], texte_age_fermeture(xt)),
                c(list(segment = i, age_fin_table = om[i], age_terminal = xt), objet))
      if (xr[i] - 1L < pmin_)
        refuser("fermeture", "coale_kisker_ancrage_hors_plage",
                formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker)%s, segment %s : l'\u00e2ge d'ancrage x_r \u2212 1 = %d",
                               "est hors de la plage de la table construite (premier \u00e2ge %d) ; la proc\u00e9dure part de",
                               "m_{x_r \u2212 1} : placer l'\u00e2ge de raccordement au moins \u00e0 %d."),
                         mention, seg, xr[i] - 1L, pmin_, pmin_ + 1L),
                c(list(segment = i, age_raccordement = xr[i], plage_table_construite = plage_table_construite), objet))
      if (l_ < pmin_ || u_ > pmax_)
        refuser("fermeture", "coale_kisker_fenetre_pente_hors_plage",
                formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker)%s, segment %s : la fen\u00eatre de pente [%s, %s]",
                               "(x_r = %d, d\u00e9calages %s et %s) doit \u00eatre comprise dans la plage de la table construite",
                               "[%d, %d]."),
                         mention, seg, texte_age_fermeture(l_), texte_age_fermeture(u_), xr[i],
                         texte_age_fermeture(ck$decalage_debut[i]), texte_age_fermeture(ck$decalage_fin[i]), pmin_, pmax_),
                c(list(segment = i, age_debut_fenetre_pente = l_, age_fin_fenetre_pente = u_,
                       plage_table_construite = plage_table_construite), objet))
    }
  }
  if (avec_plage) {
    en_defaut <- c(nom_xs, nom_xm)[c(!valeurs_entieres_double(age_min_ajustement),
                                     !valeurs_entieres_double(age_max_ajustement))]
    if (length(en_defaut)) refuser_forme(en_defaut)
  }
  invisible(TRUE)
}

# Longueurs, x_r et omega des paramètres par segment d'une fermeture (même
# règle pour la fermeture principale et pour la variante de méthode de #432) :
# longueur_parametre_fermeture (tous les paramètres en défaut cités ; aucun
# recyclage) ; age_raccordement_invalide ; age_fin_table_invalide (dont
# omega > AGE_ABERRANT, M655, P2).
#   par_segment : liste nommée des paramètres par segment (noms du plan) ; k :
#   nombre de segments déclarés ; variante : NULL (fermeture principale,
#   messages et détails inchangés) ou "methode" (mention et noms
#   variante_age_*, détail objet = "variante").
# Rend TRUE, invisible.
controler_ages_parametres_fermeture <- function(par_segment, k, variante = NULL) {
  mention <- mention_variante_fermeture(variante)
  objet <- if (!is.null(variante)) list(objet = "variante")
  nom_xr <- if (is.null(variante)) "age_raccordement" else "variante_age_raccordement"
  nom_om <- if (is.null(variante)) "age_fin_table" else "variante_age_fin_table"
  age_raccordement <- par_segment[[nom_xr]]
  age_fin_table <- par_segment[[nom_om]]
  longueurs <- names(par_segment)[lengths(par_segment) != k]
  if (length(longueurs))
    refuser("fermeture", "longueur_parametre_fermeture",
            formuler(paste("Fermeture%s : le(s) param\u00e8tre(s) %s doit(vent) porter une valeur par segment d\u00e9clar\u00e9 (%d) ;",
                           "aucune valeur n'est \u00e9tendue d'un segment \u00e0 l'autre."),
                     mention, liste_guillemets(longueurs), k),
            c(list(parametre = longueurs, segments = k), objet))
  if (!valeurs_entieres_double(age_raccordement) || any(age_raccordement < 0) ||
      any(age_raccordement > .Machine$integer.max))
    refuser("fermeture", "age_raccordement_invalide",
            formuler(paste("Fermeture%s : l'\u00e2ge de raccordement (%s) doit \u00eatre un vecteur double de valeurs",
                           "enti\u00e8res finies, positives ou nulles (un integer est refus\u00e9)."), mention, nom_xr),
            c(stats::setNames(list(age_raccordement), nom_xr), objet))
  if (!valeurs_entieres_double(age_fin_table) || any(age_fin_table < 0) || any(age_fin_table > AGE_ABERRANT))
    refuser("fermeture", "age_fin_table_invalide",
            formuler(paste("Fermeture%s : l'\u00e2ge de fin de table (%s) doit \u00eatre un vecteur double de valeurs",
                           "enti\u00e8res finies, au plus %d (q_\u03c9 = 1)."), mention, nom_om, AGE_ABERRANT),
            c(stats::setNames(list(age_fin_table, AGE_ABERRANT), c(nom_om, "age_maximal")), objet))
  invisible(TRUE)
}

# Forme des paramètres propres à la procédure de type Coale-Kisker (#433 ;
# spécification, § 3, refus 3), après controler_ages_parametres_fermeture()
# (longueurs contrôlées) : coale_kisker_age_terminal_invalide (x_T : double de
# valeurs entières finies, positives ou nulles ; un integer est refusé) ;
# coale_kisker_force_terminale_invalide (m_{x_T} : double fini, > 0, avec
# -expm1(-m) < 1 en double précision, soit m < 37,43 environ) ;
# coale_kisker_fenetre_pente_invalide (d_l, d_u : double de valeurs entières
# finies, de signe quelconque, d_l < d_u par segment).
#   par_segment : liste nommée des paramètres par segment (noms du plan) ;
#   variante : NULL (fermeture principale) ou "methode" (noms variante_*,
#   mention « , variante de méthode », détail objet = "variante").
# Rend TRUE, invisible.
controler_parametres_coale_kisker <- function(par_segment, variante = NULL) {
  mention <- mention_variante_fermeture(variante)
  objet <- if (!is.null(variante)) list(objet = "variante")
  pre <- if (is.null(variante)) "" else "variante_"
  nom_xt <- paste0(pre, "age_terminal")
  nom_mt <- paste0(pre, "force_terminale")
  nom_dl <- paste0(pre, "decalage_debut_fenetre_pente")
  nom_du <- paste0(pre, "decalage_fin_fenetre_pente")
  xt <- par_segment[[nom_xt]]
  mt <- par_segment[[nom_mt]]
  dl <- par_segment[[nom_dl]]
  du <- par_segment[[nom_du]]
  if (!valeurs_entieres_double(xt) || any(xt < 0))
    refuser("fermeture", "coale_kisker_age_terminal_invalide",
            formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker)%s : l'\u00e2ge terminal x_T (%s) doit \u00eatre un vecteur",
                           "double de valeurs enti\u00e8res finies, positives ou nulles (un integer est refus\u00e9), sans",
                           "d\u00e9faut."), mention, nom_xt),
            c(stats::setNames(list(xt), nom_xt), objet))
  if (!forme_exacte(mt, "double") || anyNA(mt) || !all(is.finite(mt)) || any(mt <= 0) || any(-expm1(-mt) >= 1))
    refuser("fermeture", "coale_kisker_force_terminale_invalide",
            formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker)%s : la force terminale m_{x_T} (%s) doit \u00eatre un",
                           "vecteur double de valeurs finies, strictement positives, telles que q = 1 \u2212 exp(\u2212m) < 1 en",
                           "double pr\u00e9cision (m inf\u00e9rieure \u00e0 37,43 environ), sans d\u00e9faut."), mention, nom_mt),
            c(stats::setNames(list(mt), nom_mt), objet))
  if (!valeurs_entieres_double(dl) || !valeurs_entieres_double(du) || any(dl >= du))
    refuser("fermeture", "coale_kisker_fenetre_pente_invalide",
            formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker)%s : les d\u00e9calages de la fen\u00eatre de pente (%s et",
                           "%s), relatifs \u00e0 l'\u00e2ge de raccordement, doivent \u00eatre des vecteurs double de valeurs",
                           "enti\u00e8res finies, de signe quelconque, le d\u00e9but strictement inf\u00e9rieur \u00e0 la fin pour",
                           "chaque segment (un integer est refus\u00e9), sans d\u00e9faut."), mention, nom_dl, nom_du),
            c(stats::setNames(list(dl, du), c(nom_dl, nom_du)), objet))
  invisible(TRUE)
}

# Contrôle les valeurs des paramètres de l'étape `fermeture` (les noms et la
# présence sont contrôlés par valider_plan() ; la méthode et la variante de
# méthode, par controler_methode_fermeture() et
# controler_variante_methode_fermeture()), dans l'ordre de la spécification
# de #430, § 1.3 : niveau_fermeture_invalide ; designateurs_fermeture_invalides
# (tous les défauts cités) ; controler_ages_parametres_fermeture() ; sous la
# procédure de type Coale-Kisker (#433 ; spécification, § 3),
# controler_parametres_coale_kisker() ; provenance_age_fin_table_invalide ;
# sous la procédure, coale_kisker_provenance_force_terminale_invalide
# (segments en défaut cités) ; controler_segments_fermeture() ; puis
# la sensibilité (#432 ; ADR 0020, troisième annotation du 02/12/2026, (b)) :
# ages_sensibilite_invalides ; taux_techniques_invalides ;
# convention_paiement_invalide ; variantes_age_fin_table_invalides ;
# variante_age_fin_table_hors_domaine (segment par segment, puis omega' dans
# l'ordre ; sous la procédure, omega' <= x_T aussi refusé) ; sous une
# variante de méthode, controler_ages_parametres_fermeture(),
# controler_parametres_coale_kisker() sous une variante de la procédure, et
# controler_segments_fermeture() sur les paramètres variante_*
# (motifs réemployés, mention « , variante de méthode », détail objet =
# "variante") ; age_sensibilite_hors_table (âge inférieur au premier âge de la
# plage, puis, segment par segment, plus grand âge non inférieur à omega,
# à un omega', ou à l'omega de la variante de méthode).
# x_max < omega découle de R2 et de x_max <= max(plage) : aucune branche
# propre. Paramètres absents : missing() (seuls ceux de la méthode et de la
# variante de méthode peuvent l'être, leur présence étant contrôlée avant).
# `segmentation` : champ du plan ; `plage_table_construite` : plage_ages de
# l'étape productrice, contrôlée avant elle. Module fermeture. Rend TRUE,
# invisible.
controler_parametres_fermeture <- function(methode, niveau, cle_sexe, cle_segment, age_raccordement, age_fin_table,
                                           provenance_age_fin_table, age_min_ajustement, age_max_ajustement,
                                           age_terminal, force_terminale, provenance_force_terminale,
                                           decalage_debut_fenetre_pente, decalage_fin_fenetre_pente,
                                           ages_sensibilite, taux_techniques, convention_paiement,
                                           variantes_age_fin_table, variante_methode, variante_age_raccordement,
                                           variante_age_fin_table, variante_age_min_ajustement,
                                           variante_age_max_ajustement, variante_age_terminal,
                                           variante_force_terminale, variante_decalage_debut_fenetre_pente,
                                           variante_decalage_fin_fenetre_pente, segmentation, plage_table_construite) {
  if (!niveau_admis(niveau))
    refuser("fermeture", "niveau_fermeture_invalide",
            formuler(paste("Fermeture : le niveau des intervalles sur les observations en zone ferm\u00e9e",
                           "(niveau) doit \u00eatre un nombre double unique, fini, 0 < niveau \u2264 1 \u2212 2\u207b\u2075\u00b2",
                           "(0,9999999999999998 ; entre cette valeur et 1, (1 + niveau)/2 s'arrondit \u00e0 1 en double pr\u00e9cision).")),
            list(niveau = niveau))
  # Désignateurs.
  roles <- names(DESIGNATEURS_FERMETURE)
  des <- list(cle_sexe, cle_segment)
  defauts <- character(0)
  formes <- vapply(des, function(v) forme_exacte(v, "character") && !anyNA(v) && all(nzchar(v)), NA)
  presents <- logical(length(roles))
  if (!all(formes)) {
    defauts <- formuler("vecteur character sans attribut, sans NA, d'\u00e9l\u00e9ments non vides attendu pour %s",
                        liste_guillemets(DESIGNATEURS_FERMETURE[!formes]))
  } else {
    dans <- roles %in% segmentation
    n_des <- lengths(des)
    trop <- !dans & n_des > 0L
    if (any(trop))
      defauts <- c(defauts, formuler("d\u00e9signateur(s) %s non vide(s) pour un r\u00f4le absent de la segmentation du plan",
                                     liste_guillemets(DESIGNATEURS_FERMETURE[trop])))
    vides <- dans & n_des == 0L
    if (any(vides))
      defauts <- c(defauts, formuler("d\u00e9signateur(s) %s vide(s) pour un r\u00f4le de la segmentation du plan",
                                     liste_guillemets(DESIGNATEURS_FERMETURE[vides])))
    presents <- dans & n_des > 0L
    if (length(unique(n_des[presents])) > 1L) {
      defauts <- c(defauts, formuler("longueurs diff\u00e9rentes (%s)",
                                     paste(formuler("\u00ab %s \u00bb : %d", citer(unname(DESIGNATEURS_FERMETURE[presents])), n_des[presents]),
                                           collapse = ", ")))
    } else if (any(presents)) {
      tuples <- do.call(paste, c(unname(des[presents]), list(sep = "\r")))
      doubles <- which(duplicated(tuples))
      if (length(doubles))
        defauts <- c(defauts, formuler("segment(s) d\u00e9clar\u00e9(s) plusieurs fois (position(s) %s)",
                                       paste(formuler("%d", doubles), collapse = ", ")))
    }
    if (presents[1L]) {
      hors <- unique(cle_sexe[!(cle_sexe %in% MODALITES_SEXE)])
      if (length(hors))
        defauts <- c(defauts, formuler("modalit\u00e9(s) de sexe %s hors de %s", liste_guillemets(hors),
                                       liste_guillemets(MODALITES_SEXE)))
    }
  }
  if (length(defauts))
    refuser("fermeture", "designateurs_fermeture_invalides",
            formuler(paste("Fermeture : segments d\u00e9clar\u00e9s (cle_sexe, cle_segment) invalides : %s. Un d\u00e9signateur par r\u00f4le",
                           "de segmentation : un \u00e9l\u00e9ment par segment d\u00e9clar\u00e9 si le r\u00f4le est dans la segmentation du",
                           "plan, character(0) sinon ; chaque segment une seule fois."),
                     paste(defauts, collapse = " ; ")),
            list(cle_sexe = cle_sexe, cle_segment = cle_segment, segmentation = segmentation))
  k <- if (any(presents)) length(des[presents][[1L]]) else 1L
  # Valeurs des segments déclarés (character nommé par rôle), dans l'ordre
  # déclaré, citées par libelle_segment_fermeture().
  segs_decl <- lapply(seq_len(k), function(i) {
    v <- vapply(des[presents], function(d) d[i], "")
    names(v) <- roles[presents]
    v
  })
  # Paramètres par segment présents (ceux de la méthode le sont sous elle).
  par_segment <- list(age_raccordement = age_raccordement, age_fin_table = age_fin_table,
                      provenance_age_fin_table = provenance_age_fin_table)
  avec_plage <- methode %in% METHODES_AVEC_PLAGE
  ck <- identical(methode, "coale_kisker")
  if (avec_plage) {
    par_segment$age_min_ajustement <- if (!missing(age_min_ajustement)) age_min_ajustement
    par_segment$age_max_ajustement <- if (!missing(age_max_ajustement)) age_max_ajustement
  }
  # Sous la procédure (#433), ses cinq paramètres par segment : longueurs
  # contrôlées avec les autres (aucun recyclage).
  if (ck) {
    par_segment$age_terminal <- if (!missing(age_terminal)) age_terminal
    par_segment$force_terminale <- if (!missing(force_terminale)) force_terminale
    par_segment$provenance_force_terminale <- if (!missing(provenance_force_terminale)) provenance_force_terminale
    par_segment$decalage_debut_fenetre_pente <- if (!missing(decalage_debut_fenetre_pente)) decalage_debut_fenetre_pente
    par_segment$decalage_fin_fenetre_pente <- if (!missing(decalage_fin_fenetre_pente)) decalage_fin_fenetre_pente
  }
  controler_ages_parametres_fermeture(par_segment, k)
  if (ck) controler_parametres_coale_kisker(par_segment)
  prov_ok <- forme_exacte(provenance_age_fin_table, "character")
  en_defaut <- if (!prov_ok) seq_len(k) else
    which(is.na(provenance_age_fin_table) | grepl("^[ \t\r\n]*$", provenance_age_fin_table, useBytes = TRUE))
  if (length(en_defaut))
    refuser("fermeture", "provenance_age_fin_table_invalide",
            formuler(paste("Fermeture : la provenance de l'\u00e2ge de fin de table (provenance_age_fin_table) est",
                           "obligatoire pour chaque segment, en texte libre (\u00ab choix de l'entreprise \u00bb est une valeur",
                           "admise) ; segment(s) en d\u00e9faut : %s."),
                     paste(vapply(segs_decl[en_defaut], libelle_segment_fermeture, ""), collapse = " ; ")),
            list(segment = en_defaut))
  # Provenance de m_{x_T} (#433, A4) : même règle que celle de omega.
  if (ck) {
    pft <- par_segment$provenance_force_terminale
    en_defaut <- if (!forme_exacte(pft, "character")) seq_len(k) else
      which(is.na(pft) | grepl("^[ \t\r\n]*$", pft, useBytes = TRUE))
    if (length(en_defaut))
      refuser("fermeture", "coale_kisker_provenance_force_terminale_invalide",
              formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker) : la provenance de la force terminale",
                             "m_{x_T} (provenance_force_terminale) est obligatoire pour chaque segment, en texte libre",
                             "(\u00ab choix de l'entreprise \u00bb est une valeur admise) ; segment(s) en d\u00e9faut : %s."),
                       paste(vapply(segs_decl[en_defaut], libelle_segment_fermeture, ""), collapse = " ; ")),
              list(segment = en_defaut))
  }
  xr <- as.integer(age_raccordement)
  om <- as.integer(age_fin_table)
  pmin_ <- as.integer(plage_table_construite[1L])
  pmax_ <- as.integer(plage_table_construite[2L])
  ck_seg <- if (ck) list(age_terminal = par_segment$age_terminal, decalage_debut = par_segment$decalage_debut_fenetre_pente,
                         decalage_fin = par_segment$decalage_fin_fenetre_pente)
  controler_segments_fermeture(methode, segs_decl, xr, om, if (avec_plage) age_min_ajustement,
                               if (avec_plage) age_max_ajustement, plage_table_construite, ck = ck_seg)
  # Sensibilité (#432) : paramètres communs à toute la table (seconde
  # exception au point 7.3, M663), puis grille omega' et variante de méthode.
  if (!valeurs_entieres_double(ages_sensibilite) || !length(ages_sensibilite) || any(diff(ages_sensibilite) <= 0))
    refuser("fermeture", "ages_sensibilite_invalides",
            formuler(paste("Fermeture : les \u00e2ges de la sensibilit\u00e9 (ages_sensibilite) doivent former un vecteur double non",
                           "vide de valeurs enti\u00e8res finies, strictement croissantes (un integer est refus\u00e9 ; aucun tri",
                           "n'est fait), communs \u00e0 tous les segments.")),
            list(ages_sensibilite = ages_sensibilite))
  if (!forme_exacte(taux_techniques, "double") || !length(taux_techniques) || anyNA(taux_techniques) ||
      !all(is.finite(taux_techniques)) || any(taux_techniques < 0) || any(diff(taux_techniques) <= 0))
    refuser("fermeture", "taux_techniques_invalides",
            formuler(paste("Fermeture : les taux techniques de la sensibilit\u00e9 (taux_techniques) doivent former un vecteur",
                           "double non vide de valeurs finies, positives ou nulles (i >= 0), strictement croissantes",
                           "(aucun tri n'est fait), communs \u00e0 tous les segments.")),
            list(taux_techniques = taux_techniques))
  if (!forme_exacte(convention_paiement, "character") || length(convention_paiement) != 1L ||
      is.na(convention_paiement) || !(convention_paiement %in% CONVENTIONS_PAIEMENT_FERMETURE))
    refuser("fermeture", "convention_paiement_invalide",
            formuler(paste("Fermeture : la convention de paiement du facteur de rente (convention_paiement) doit \u00eatre une",
                           "cha\u00eene unique, sans attribut, prise dans %s (paiement annuel), sans d\u00e9faut."),
                     liste_guillemets(CONVENTIONS_PAIEMENT_FERMETURE)),
            list(convention_paiement = convention_paiement))
  w <- variantes_age_fin_table
  if (!valeurs_entieres_double(w) || any(w < 0) || any(w > AGE_ABERRANT) || any(diff(w) <= 0))
    refuser("fermeture", "variantes_age_fin_table_invalides",
            formuler(paste("Fermeture : la grille des \u00e2ges de fin de table des variantes (variantes_age_fin_table) doit",
                           "\u00eatre un vecteur double de valeurs enti\u00e8res finies, positives ou nulles, au plus %d,",
                           "strictement croissantes (aucun tri n'est fait), communes \u00e0 tous les segments ; numeric(0)",
                           "explicite : aucune variante d'\u00e2ge de fin de table."), AGE_ABERRANT),
            list(variantes_age_fin_table = w, age_maximal = AGE_ABERRANT))
  w <- as.integer(w)
  for (i in seq_len(k)) for (wj in w) {
    if (wj <= pmax_ || wj <= xr[i])
      refuser("fermeture", "variante_age_fin_table_hors_domaine",
              formuler(paste("Fermeture, segment %s : l'\u00e2ge de fin de table de variante %d (variantes_age_fin_table) doit",
                             "\u00eatre strictement sup\u00e9rieur au dernier \u00e2ge de la plage de la table construite (%d) et \u00e0",
                             "l'\u00e2ge de raccordement du segment (%d) ; il remplace l'\u00e2ge de fin de table de la m\u00e9thode",
                             "retenue."), libelle_segment_fermeture(segs_decl[[i]]), wj, pmax_, xr[i]),
              list(segment = i, variantes_age_fin_table = wj, plage_table_construite = plage_table_construite,
                   age_raccordement = xr[i]))
    # Sous la procédure (#433 ; spécification, § 3, refus 6) : omega' <= x_T.
    if (ck && wj <= ck_seg$age_terminal[i])
      refuser("fermeture", "variante_age_fin_table_hors_domaine",
              formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker), segment %s : l'\u00e2ge de fin de table de variante",
                             "%d (variantes_age_fin_table) doit \u00eatre strictement sup\u00e9rieur \u00e0 l'\u00e2ge terminal x_T du",
                             "segment (%s) ; il remplace l'\u00e2ge de fin de table de la m\u00e9thode retenue."),
                       libelle_segment_fermeture(segs_decl[[i]]), wj, texte_age_fermeture(ck_seg$age_terminal[i])),
              list(segment = i, variantes_age_fin_table = wj, age_terminal = ck_seg$age_terminal[i]))
  }
  avec_variante <- !identical(variante_methode, VARIANTE_METHODE_AUCUNE)
  vom <- integer(0)
  if (avec_variante) {
    pv <- list(variante_age_raccordement = if (!missing(variante_age_raccordement)) variante_age_raccordement,
               variante_age_fin_table = if (!missing(variante_age_fin_table)) variante_age_fin_table)
    vck <- identical(variante_methode, "coale_kisker")
    if (vck) {
      pv$variante_age_terminal <- if (!missing(variante_age_terminal)) variante_age_terminal
      pv$variante_force_terminale <- if (!missing(variante_force_terminale)) variante_force_terminale
      pv$variante_decalage_debut_fenetre_pente <- if (!missing(variante_decalage_debut_fenetre_pente))
        variante_decalage_debut_fenetre_pente
      pv$variante_decalage_fin_fenetre_pente <- if (!missing(variante_decalage_fin_fenetre_pente))
        variante_decalage_fin_fenetre_pente
    } else {
      pv$variante_age_min_ajustement <- if (!missing(variante_age_min_ajustement)) variante_age_min_ajustement
      pv$variante_age_max_ajustement <- if (!missing(variante_age_max_ajustement)) variante_age_max_ajustement
    }
    controler_ages_parametres_fermeture(pv, k, "methode")
    if (vck) controler_parametres_coale_kisker(pv, "methode")
    vom <- as.integer(pv$variante_age_fin_table)
    controler_segments_fermeture(variante_methode, segs_decl, as.integer(pv$variante_age_raccordement), vom,
                                 pv$variante_age_min_ajustement, pv$variante_age_max_ajustement,
                                 plage_table_construite, "methode",
                                 if (vck) list(age_terminal = pv$variante_age_terminal,
                                               decalage_debut = pv$variante_decalage_debut_fenetre_pente,
                                               decalage_fin = pv$variante_decalage_fin_fenetre_pente))
  }
  x0 <- ages_sensibilite[1L]
  if (x0 < pmin_)
    refuser("fermeture", "age_sensibilite_hors_table",
            formuler(paste("Fermeture : l'\u00e2ge de la sensibilit\u00e9 %s est inf\u00e9rieur au premier \u00e2ge de la plage de la table",
                           "construite (%d) ; les esp\u00e9rances et les facteurs de rente sont calcul\u00e9s aux \u00e2ges de la",
                           "table."), texte_age_fermeture(x0), pmin_),
            list(age = x0, plage_table_construite = plage_table_construite))
  x1 <- ages_sensibilite[length(ages_sensibilite)]
  for (i in seq_len(k)) {
    bornes <- c(om[i], w, vom[i][avec_variante])
    objets <- c("table", rep("variantes_age_fin_table", length(w)), if (avec_variante) "variante")
    j <- which(x1 >= bornes)
    if (length(j)) {
      j <- j[1L]
      refuser("fermeture", "age_sensibilite_hors_table",
              formuler(paste("Fermeture, segment %s : l'\u00e2ge de la sensibilit\u00e9 %s n'est pas inf\u00e9rieur \u00e0 %s (%d) ; les",
                             "esp\u00e9rances et les facteurs de rente sont calcul\u00e9s aux \u00e2ges x < \u03c9 de chaque table",
                             "compar\u00e9e."),
                       libelle_segment_fermeture(segs_decl[[i]]), texte_age_fermeture(x1),
                       if (objets[j] == "table") formuler("l'\u00e2ge de fin de table")
                       else if (objets[j] == "variante") formuler("l'\u00e2ge de fin de table de la variante de m\u00e9thode")
                       else formuler("un \u00e2ge de fin de table de variante"), bornes[j]),
              list(segment = i, age = x1, age_fin_table = bornes[j], objet = objets[j]))
    }
  }
  invisible(TRUE)
}

# --- méthode de Denuit-Goderniaux (P-2, § 1.3 ; spécification, § 1.4) -------------

# Ajustement sur la plage P = {âges de `age` dans [age_min, age_max]}, en
# ordre croissant : y = ln q_x, z = (omega - x)^2 ; c = somme z y / somme z^2
# (moindres carrés sans constante) ; R² centré du modèle contraint, NA sous
# l'état variance_nulle (y constants). Rend list(c, r2_centre, etat_r2,
# ages : nombre d'âges de P).
ajuster_denuit_goderniaux <- function(age, qx, age_min, age_max, omega) {
  o <- order(age)
  age <- age[o]; qx <- qx[o]
  p <- which(age >= age_min & age <= age_max)
  y <- log(qx[p])
  z <- (as.double(omega) - as.double(age[p]))^2
  c_ <- sum(z * y) / sum(z * z)
  sst <- sum((y - mean(y))^2)
  if (sst == 0) {
    r2 <- NA_real_; etat <- "variance_nulle"
  } else {
    r2 <- 1 - sum((y - c_ * z)^2) / sst; etat <- "produite"
  }
  list(c = c_, r2_centre = r2, etat_r2 = etat, ages = length(p))
}

# Valeurs fermées exp(c (omega - x)^2) aux âges `ages` (< omega) ; q_omega
# est le littéral 1, jamais calculé ici. Une valeur à 0 ou à 1 en double
# précision lève denuit_goderniaux_valeur_degeneree (premier âge en défaut) ;
# `segment` : valeurs du segment (character nommé par rôle), cité par
# libelle_segment_fermeture() (NULL : non précisé, appel direct) ;
# `variante` : NULL (fermeture principale) ou variante de la sensibilité
# (#432), citée par mention_variante_fermeture(), détail objet = "variante".
valeurs_denuit_goderniaux <- function(c, ages, omega, segment = NULL, variante = NULL) {
  v <- exp(c * (as.double(omega) - as.double(ages))^2)
  degeneres <- which(v == 0 | v == 1)
  if (length(degeneres)) {
    i <- degeneres[1L]
    mention <- mention_variante_fermeture(variante)
    refuser("fermeture", "denuit_goderniaux_valeur_degeneree",
            formuler(paste("Fermeture (Denuit-Goderniaux)%s, segment %s : la valeur ferm\u00e9e vaut %s \u00e0 l'\u00e2ge %d (< \u03c9), par",
                           "d\u00e9passement de la double pr\u00e9cision (c = %s) ; changer la plage d'ajustement ou \u03c9."),
                     mention, if (is.null(segment)) formuler("(non pr\u00e9cis\u00e9)") else libelle_segment_fermeture(segment),
                     formuler("%.17g", v[i]),
                     as.integer(ages[i]), formuler("%.17g", c)),
            c(list(segment = segment, age = as.integer(ages[i]), valeur = v[i], c = c),
              if (!is.null(variante)) list(objet = "variante")))
  }
  v
}

# --- loi de Kannisto (#431 ; spécification de #431, § 1.2 à 1.4 et 1.8) -----------

# Force de cellule DeltaH_x = H(x + 1) - H(x) de la loi de Kannisto, mu(t) =
# b e^(ct) / (1 + b e^(ct)), H(t) = ln(1 + b e^(ct)) / c, en forme close
# stable (constat C2) : log1p(plogis(ln b + c x) expm1(c)) / c, par
# l'identité exacte (1 + e^(u + c)) / (1 + e^u) = 1 + plogis(u) (e^c - 1).
# c fini, non nul, expm1(c) fini : contrôlés par l'appelant.
force_cellule_kannisto <- function(ln_b, c, ages) log1p(stats::plogis(ln_b + c * ages) * expm1(c)) / c

# Force de cellule et ses dérivées premières et secondes en paramètres
# centrés phi = (a, c), u_t = a + c t, s = x - t0 (formes closes de la
# spécification, § 1.3 ; vérifiées par différences centrées, T48). Rend
# list(d, da, dc, daa, dac, dcc), vecteurs parallèles à s.
derivees_force_cellule_kannisto <- function(a, c, s) {
  s0 <- stats::plogis(a + c * s)
  s1 <- stats::plogis(a + c * (s + 1))
  p0 <- s0 * (1 - s0)
  p1 <- s1 * (1 - s1)
  d <- log1p(s0 * expm1(c)) / c
  da <- (s1 - s0) / c
  dc <- ((s + 1) * s1 - s * s0) / c - d / c
  daa <- (p1 - p0) / c
  dac <- ((s + 1) * p1 - s * p0) / c - da / c
  dcc <- ((s + 1)^2 * p1 - s^2 * p0) / c - 2 * dc / c
  list(d = d, da = da, dc = dc, daa = daa, dac = dac, dcc = dcc)
}

# Valeurs fermées q_x = 1 - exp(-DeltaH_x) aux âges `ages` (< omega) ; q_omega
# est le littéral 1, jamais calculé ici. expm1(c) non fini, ou une valeur
# hors de ]0, 1[ en double précision (0 compris), lève
# kannisto_valeur_degeneree (premier âge en défaut) ; `segment` : valeurs du
# segment (character nommé par rôle), NULL en appel direct ; `methode` :
# kannisto_k2 ou kannisto_k1 (libellé du message) ; `variante` : comme
# valeurs_denuit_goderniaux() (#432). « (< ω) » du message, inexact sous la
# variante non tronquée (âges au-delà de ω), est laissé : le refus y est
# inatteignable, q de Kannisto étant croissant et au plus 1 − e⁻¹ (visa
# d'actuary du 02/12/2026).
valeurs_kannisto <- function(ln_b, c, ages, segment = NULL, methode, variante = NULL) {
  v <- if (is.finite(expm1(c))) -expm1(-force_cellule_kannisto(ln_b, c, as.double(ages))) else rep(NaN, length(ages))
  degeneres <- which(is.na(v) | !(v > 0 & v < 1))
  if (length(degeneres)) {
    i <- degeneres[1L]
    mention <- mention_variante_fermeture(variante)
    refuser("fermeture", "kannisto_valeur_degeneree",
            formuler(paste("Fermeture (%s)%s, segment %s : la valeur ferm\u00e9e vaut %s \u00e0 l'\u00e2ge %d (< \u03c9), hors de ]0, 1[",
                           "en double pr\u00e9cision (ln b = %s, c = %s) ; changer la plage d'ajustement."),
                     texte_moteur(LIBELLES_METHODE_FERMETURE[[methode]]), mention,
                     if (is.null(segment)) formuler("(non pr\u00e9cis\u00e9)") else libelle_segment_fermeture(segment),
                     formuler("%.17g", v[i]), as.integer(ages[i]), formuler("%.17g", ln_b), formuler("%.17g", c)),
            c(list(segment = segment, age = as.integer(ages[i]), valeur = v[i], ln_b = ln_b, c = c),
              if (!is.null(variante)) list(objet = "variante")))
  }
  v
}

# S(omega) / S(x_r) = exp(-(H(omega) - H(x_r))) sous la loi ajustée non
# tronquée, en forme close (même identité que force_cellule_kannisto() sur
# [x_r, omega) ; A6, § 1.8) ; appelée dans le module par
# survie_kannisto_controlee() seulement (restitution
# survie_loi_fin_sur_raccordement de K1 et K2) ; le code de #432 ne l'appelle
# pas, ses tests (test_facteur_rente.R) la prennent pour référence de la
# somme directe. Forme hybride (suites de l'audit de #431, C2 ;
# spécification d'actuary-approfondi de #236, § 7) : la
# forme close si expm1(c (omega - x_r)) est fini (bits inchangés) ; sinon,
# forme log-stable H(omega) - H(x_r) = (sp(ln b + c omega) - sp(ln b + c
# x_r)) / c, sp(u) = ln(1 + e^u) = max(u, 0) + log1p(e^-|u|) (identité
# exacte). Comme mu < 1, S(omega)/S(x_r) >= e^-(omega - x_r) >= e^-130 > 0
# (omega <= AGE_ABERRANT, contrôlé par le plan ; e^-130 représentable en
# double) : la valeur n'est jamais nulle pour des entrées finies du plan.
# Vectorisée élément par élément : arguments recyclés à la plus grande
# longueur, choix de la forme par élément selon expm1(c (omega - x_r)) fini
# (en scalaire, mêmes bits que la seule forme close) ; sp() par pmax().
survie_kannisto <- function(ln_b, c, x_r, omega) {
  n <- max(length(ln_b), length(c), length(x_r), length(omega))
  ln_b <- rep_len(ln_b, n); c <- rep_len(c, n)
  x_r <- rep_len(as.double(x_r), n); omega <- rep_len(as.double(omega), n)
  e <- expm1(c * (omega - x_r))
  v <- exp(-log1p(stats::plogis(ln_b + c * x_r) * e) / c)
  k <- which(!is.finite(e))
  if (length(k)) {
    sp <- function(u) pmax(u, 0) + log1p(exp(-abs(u)))
    v[k] <- exp(-(sp(ln_b[k] + c[k] * omega[k]) - sp(ln_b[k] + c[k] * x_r[k])) / c[k])
  }
  v
}

# survie_kannisto() contrôlée (restitution de l'étape) : une valeur non finie
# ou nulle lève kannisto_valeur_degeneree, jamais un 0 ou un NaN restitué
# (garde conservé : inatteignable pour des entrées finies du plan depuis la
# forme log-stable, atteint par une entrée NaN) ; `segment` et `methode` comme
# valeurs_kannisto().
survie_kannisto_controlee <- function(ln_b, c, x_r, omega, segment = NULL, methode) {
  v <- survie_kannisto(ln_b, c, x_r, omega)
  if (!(is.finite(v) && v > 0))
    refuser("fermeture", "kannisto_valeur_degeneree",
            formuler(paste("Fermeture (%s), segment %s : S(\u03c9)/S(x_r) de la loi ajust\u00e9e vaut %s, non fini ou nul en",
                           "double pr\u00e9cision (ln b = %s, c = %s, x_r = %d, \u03c9 = %d) ; changer la plage d'ajustement",
                           "ou \u03c9."),
                     texte_moteur(LIBELLES_METHODE_FERMETURE[[methode]]),
                     if (is.null(segment)) formuler("(non pr\u00e9cis\u00e9)") else libelle_segment_fermeture(segment),
                     formuler("%.17g", v), formuler("%.17g", ln_b), formuler("%.17g", c), as.integer(x_r),
                     as.integer(omega)),
            list(segment = segment, survie = v, ln_b = ln_b, c = c, age_raccordement = as.integer(x_r),
                 age_fin_table = as.integer(omega)))
  v
}

# Kannisto K1 : moindres carrés ordinaires de y = logit m_x, m_x = -ln(1 -
# q_x), sur s = x + 1/2, âges de la plage P = [age_min, age_max] (domaine
# 0 < m < 1 contrôlé par l'appelant). Rend list(ln_b, c, ages : nombre
# d'âges de P).
ajuster_kannisto_k1 <- function(age, qx, age_min, age_max) {
  o <- order(age)
  age <- age[o]; qx <- qx[o]
  p <- which(age >= age_min & age <= age_max)
  y <- stats::qlogis(-log1p(-qx[p]))
  s <- as.double(age[p]) + 0.5
  sc <- s - mean(s)
  c_ <- sum(sc * (y - mean(y))) / sum(sc * sc)
  list(ln_b = mean(y) - c_ * mean(s), c = c_, ages = length(p))
}

# Départ de K2 (§ 1.3) : moindres carrés de logit(D/E) sur s = x + 1/2 - t0
# aux âges où D > 0, E > 0 et D/E < 1 ; s'il y en a au moins deux et que la
# pente est positive, origine k1_taux_bruts, sinon (logit de min(somme D /
# somme E, 1/2), KANNISTO_K2_PENTE_DEPART), origine constante.
#   age, D, E : âges de la plage et sommes par âge ; centre : t0.
# Rend list(a, c, origine), a en paramètre centré.
depart_kannisto_k2 <- function(age, D, E, centre) {
  k <- which(D > 0 & E > 0)
  k <- k[D[k] / E[k] < 1]
  if (length(k) >= 2L) {
    y <- stats::qlogis(D[k] / E[k])
    s <- as.double(age[k]) + 0.5 - centre
    sc <- s - mean(s)
    c_ <- sum(sc * (y - mean(y))) / sum(sc * sc)
    if (c_ > 0) return(list(a = mean(y) - c_ * mean(s), c = c_, origine = "k1_taux_bruts"))
  }
  list(a = stats::qlogis(min(sum(D) / sum(E), 0.5)), c = KANNISTO_K2_PENTE_DEPART, origine = "constante")
}

# Information définie positive : finie et factorisation de Cholesky réussie.
information_definie_positive <- function(M) {
  all(is.finite(M)) && !inherits(tryCatch(chol(M), error = function(e) e), "error")
}

# Résolution de M x = g et inverse de M par la factorisation de Cholesky
# (M définie positive, contrôlée avant) : sans le refus de solve() sur un
# conditionnement faible, qui interromprait l'algorithme hors de tout état.
resoudre_cholesky <- function(M, g) { R <- chol(M); backsolve(R, backsolve(R, g, transpose = TRUE)) }
inverse_cholesky <- function(M) chol2inv(chol(M))

# Critère de K2 (§ 1.4) : l*(phi) = somme sur E > 0 de D ln DeltaH - E DeltaH,
# convention 0 ln 0 = 0 (M652, R4) ; -Inf si une force de cellule n'est pas
# finie ou est négative ou nulle là où D > 0.
critere_kannisto_k2 <- function(phi, s, D, E) {
  d <- log1p(stats::plogis(phi[1L] + phi[2L] * s) * expm1(phi[2L])) / phi[2L]
  if (anyNA(d) || any(!is.finite(d)) || any(d[D > 0] <= 0)) return(-Inf)
  l <- sum(D[D > 0] * log(d[D > 0])) - sum(E * d)
  if (is.finite(l)) l else -Inf
}

# Gradient, information observée J = -hessien de l* et information de Fisher
# I = somme E grad(DeltaH) grad(DeltaH)' / DeltaH, en phi (§ 1.4).
derivees_critere_kannisto_k2 <- function(phi, s, D, E) {
  g <- derivees_force_cellule_kannisto(phi[1L], phi[2L], s)
  pos <- D > 0
  r <- numeric(length(D)); r[pos] <- D[pos] / g$d[pos]
  v <- numeric(length(D)); v[pos] <- D[pos] / g$d[pos]^2
  w <- r - E
  j_ac <- sum(-w * g$dac + v * g$da * g$dc)
  i_ac <- sum(E * g$da * g$dc / g$d)
  list(g = c(sum(w * g$da), sum(w * g$dc)),
       J = matrix(c(sum(-w * g$daa + v * g$da^2), j_ac, j_ac, sum(-w * g$dcc + v * g$dc^2)), 2L),
       I = matrix(c(sum(E * g$da^2 / g$d), i_ac, i_ac, sum(E * g$dc^2 / g$d)), 2L))
}

# Kannisto K2 : maximum de vraisemblance de Poisson par Newton-Raphson
# amorti (§ 1.4), sur les âges d'exposition centrale positive.
#   age, D, E : âges de la plage et sommes par âge ; centre : t0 ; depart :
#   list(a, c) en paramètres centrés.
# Rend list(etat, a, c, iterations, J, I) : etat convergee, iterations, pas,
# valeur_non_finie ou information (aucun refus : l'appelant refuse en citant
# le segment) ; J et I au dernier point évalué (NULL si aucun).
ajuster_kannisto_k2 <- function(age, D, E, centre, depart) {
  k <- E > 0
  s <- as.double(age[k]) - centre; D <- as.double(D[k]); E <- as.double(E[k])
  phi <- c(depart$a, depart$c)
  fin <- function(etat, it, dv = NULL) list(etat = etat, a = phi[1L], c = phi[2L], iterations = as.integer(it),
                                           J = dv$J, I = dv$I)
  l <- critere_kannisto_k2(phi, s, D, E)
  if (!is.finite(l)) return(fin("valeur_non_finie", 0L))
  dv <- NULL
  for (it in seq_len(KANNISTO_K2_ITERATIONS_MAX)) {
    dv <- derivees_critere_kannisto_k2(phi, s, D, E)
    observee <- information_definie_positive(dv$J)
    if (!observee && !information_definie_positive(dv$I)) return(fin("information", it - 1L, dv))
    delta <- resoudre_cholesky(if (observee) dv$J else dv$I, dv$g)
    lambda2 <- sum(dv$g * delta)
    if (!is.finite(lambda2)) return(fin("valeur_non_finie", it - 1L, dv))
    if (lambda2 <= KANNISTO_K2_SEUIL_DECREMENT)
      return(fin(if (observee) "convergee" else "information", it - 1L, dv))
    if (observee && lambda2 <= KANNISTO_K2_SEUIL_NEWTON_PUR) {
      phi <- phi + delta
      l <- critere_kannisto_k2(phi, s, D, E)
      if (!is.finite(l)) return(fin("valeur_non_finie", it, dv))
      next
    }
    h <- 1
    accepte <- FALSE
    for (j in 0:KANNISTO_K2_DEMI_PAS_MAX) {
      essai <- phi + h * delta
      le <- critere_kannisto_k2(essai, s, D, E)
      if (is.finite(le) && le >= l) { accepte <- TRUE; break }
      h <- h / 2
    }
    if (!accepte) return(fin("pas", it, dv))
    phi <- essai; l <- le
  }
  fin("iterations", KANNISTO_K2_ITERATIONS_MAX, dv)
}

# --- procédure de type Coale-Kisker, généralisée (#433 ; spécification, § 2
# et 4) ------------------------------------------------------------------------

# Paramètres de la procédure sur la table construite d'un segment (C1 à C3) :
# m_a = -log1p(-q_a) aux âges lus A = {x_p - 1} U [l, u], l = x_p + d_l, u =
# x_p + d_u (domaine 0 < q < 1 sur A contrôlé par l'appelant) ; k_{x_p} =
# (ln m_u - ln m_l) / (u - l) (pente moyenne, identité télescopique) ; n =
# x_T - x_p + 1 ; s = (ln m_{x_T} - ln m_{x_p - 1} - n k_{x_p}) / (n (n - 1) /
# 2), unique s qui fait passer la courbe par m_{x_T}. x_p est l'âge de
# raccordement (M669).
#   age, qx : table construite du segment ; xp, dl, du, xT : entiers ; mT :
#   force terminale déclarée.
# Rend list(age_pivot, age_terminal, force_terminale, age_debut, age_fin,
# centre ((l + u + 1) / 2), force_ancrage, force_debut, force_fin, pente
# (k_{x_p}), courbure (s)).
parametres_coale_kisker <- function(age, qx, xp, dl, du, xT, mT) {
  m <- function(a) -log1p(-qx[match(a, age)])
  l <- xp + dl
  u <- xp + du
  ma <- m(xp - 1L)
  ml <- m(l)
  mu <- m(u)
  k <- (log(mu) - log(ml)) / (u - l)
  n <- xT - xp + 1
  s <- (log(mT) - log(ma) - n * k) / (n * (n - 1) / 2)
  list(age_pivot = xp, age_terminal = xT, force_terminale = mT, age_debut = l, age_fin = u, centre = (l + u + 1) / 2,
       force_ancrage = ma, force_debut = ml, force_fin = mu, pente = k, courbure = s)
}

# Forces constantes de cellule de la zone fermée, x_p à omega - 1 (C4, C5) :
# de x_p à x_T - 1, forme close ln m_x = ln m_{x_p - 1} + j k + s j (j - 1) /
# 2, j = x - x_p + 1, évaluée une fois par âge (sans accumulation) ; de x_T à
# omega - 1, m_{x_T} littéral déclaré (règle non tirée de la source, M406,
# (4d)). `a` : parametres_coale_kisker() ; omega > x_T (contrôlé par le plan).
forces_coale_kisker <- function(a, omega) {
  j <- seq_len(a$age_terminal - a$age_pivot)
  c(exp(log(a$force_ancrage) + j * a$pente + a$courbure * j * (j - 1) / 2), rep(a$force_terminale, omega - a$age_terminal))
}

# Valeurs fermées q_x = -expm1(-m_x) de x_p à omega - 1 (forces_coale_kisker()),
# q_omega étant le littéral 1, jamais calculé ici. Une force non finie ou un q
# hors de ]0, 1[ en double précision lève coale_kisker_valeur_degeneree
# (premier âge en défaut) ; `segment` et `variante` : comme
# valeurs_denuit_goderniaux().
valeurs_coale_kisker <- function(a, omega, segment = NULL, variante = NULL) {
  m <- forces_coale_kisker(a, omega)
  v <- -expm1(-m)
  degeneres <- which(is.na(m) | !is.finite(m) | is.na(v) | !(v > 0 & v < 1))
  if (length(degeneres)) {
    i <- degeneres[1L]
    mention <- mention_variante_fermeture(variante)
    age <- as.integer(a$age_pivot) + i - 1L
    refuser("fermeture", "coale_kisker_valeur_degeneree",
            formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker)%s, segment %s : la valeur ferm\u00e9e vaut %s \u00e0 l'\u00e2ge %d",
                           "(< \u03c9), hors de ]0, 1[ en double pr\u00e9cision (m = %s, k_{x_p} = %s, s = %s) ; changer la fen\u00eatre",
                           "de pente, x_T ou m_{x_T}."),
                     mention, if (is.null(segment)) formuler("(non pr\u00e9cis\u00e9)") else libelle_segment_fermeture(segment),
                     formuler("%.17g", v[i]), age, formuler("%.17g", m[i]), formuler("%.17g", a$pente),
                     formuler("%.17g", a$courbure)),
            c(list(segment = segment, age = age, valeur = v[i], force = m[i], pente = a$pente, courbure = a$courbure),
              if (!is.null(variante)) list(objet = "variante")))
  }
  v
}

# Âges de [x_p, x_T] où k_x = k_{x_p} + s (x - x_p) < 0 (C7).
ages_pente_negative_coale_kisker <- function(a) {
  x <- seq(a$age_pivot, a$age_terminal)
  x[a$pente + a$courbure * (x - a$age_pivot) < 0]
}

# --- observations en zone fermée (A3 ; ADR 0020, point 16.4 ; spécification, § 1.6)

# Intervalle exact de Poisson de O/A au niveau `niveau` : même arithmétique
# que stats::poisson.test(O, A, conf.level = niveau)$conf.int.
intervalle_poisson_exact_fermeture <- function(o, a, niveau) {
  alpha <- (1 - niveau) / 2
  c(if (o == 0) 0 else stats::qgamma(alpha, o), stats::qgamma(1 - alpha, o + 1)) / a
}

# Décès et expositions de la table d'exposition par (segment, âge), sommés sur
# toutes ses lignes dans leur ordre (années comprises sous par_annee ; jamais
# grille_plage(), qui garde la dernière année : R/exposition.R).
#   exposition : table de l'étape exposition ; cle_expo : clé de segment de
#   chaque ligne ; cle : clé du segment ; ages : âges voulus.
# Rend list(evenements, exposition_centrale (NA sans colonne),
# exposition_initiale (NA sans colonne)), vecteurs parallèles à `ages` ; un
# âge sans ligne vaut 0.
sommes_zone_fermee <- function(exposition, cle_expo, cle, ages) {
  lignes <- which(cle_expo == cle)
  a <- exposition$age[lignes]
  somme <- function(col) {
    if (!(col %in% names(exposition))) return(rep(NA_real_, length(ages)))
    v <- as.numeric(exposition[[col]][lignes])
    vapply(ages, function(x) sum(v[a == x]), 0)
  }
  list(evenements = somme("evenements"), exposition_centrale = somme("exposition_centrale"),
       exposition_initiale = somme("exposition_initiale"))
}

# Observations de la zone fermée d'un segment (spécification, § 1.6).
#   cles : clés du segment (data.frame d'une ligne) ; ages_fermes : âges x_r à
#   omega du segment, qx et etat (états de la table finale) ; sommes :
#   sommes_zone_fermee() sur ces âges ; niveau ; ponderee : table finale
#   pondérée par les montants (#632) : aucun attendu, qui rapporterait des
#   décomptes à cette table, état non_calcule_sous_ponderation à la place de
#   produite et de attendus_nuls ; événements et expositions inchangés.
# Rend list(ages, groupes) : data.frame des âges (omega compris) et des deux
# groupes (remplacee, extrapolee à exposition positive).
observations_zone_fermee <- function(cles, ages_fermes, sommes, niveau, ponderee = FALSE) {
  n <- nrow(ages_fermes)
  avec_centrale <- !anyNA(sommes$exposition_centrale)
  ec <- sommes$exposition_centrale
  ei <- sommes$exposition_initiale
  d <- sommes$evenements
  fin <- ages_fermes$etat == "fin_de_table"
  m <- -log1p(-ages_fermes$qx)
  attendus <- if (avec_centrale) ec * m else rep(NA_real_, n)
  attendus[fin] <- NA_real_
  rapport <- ifelse(!is.na(attendus) & attendus > 0, d / attendus, NA_real_)
  etat <- if (!avec_centrale) rep("exposition_centrale_absente", n) else ifelse(ec == 0, "exposition_nulle", "produite")
  etat[fin] <- "fin_de_table"
  ages_df <- cles[rep(1L, n), , drop = FALSE]
  rownames(ages_df) <- NULL
  ages_df$age <- ages_fermes$age
  ages_df$etat <- ages_fermes$etat
  ages_df$evenements <- denombrement_entier(d, "fermeture", "evenements")
  ages_df$exposition_centrale <- ec
  ages_df$exposition_initiale <- ei
  ages_df$attendus <- attendus
  ages_df$rapport_oa <- rapport
  ages_df$etat_observation <- etat
  groupe <- function(nom, dans) {
    if (!any(dans))
      return(list(ages = 0L, age_min = NA_integer_, age_max = NA_integer_, evenements = NA_real_, attendus = NA_real_,
                  rapport_oa = NA_real_, borne_inf = NA_real_, borne_sup = NA_real_, etat = "ensemble_vide"))
    a <- ages_fermes$age[dans]
    base <- list(ages = length(a), age_min = min(a), age_max = max(a), evenements = sum(d[dans]))
    na <- list(attendus = NA_real_, rapport_oa = NA_real_, borne_inf = NA_real_, borne_sup = NA_real_)
    if (!avec_centrale) return(c(base, na, list(etat = "exposition_centrale_absente")))
    A <- sum(attendus[dans])
    if (!(A > 0)) return(c(base, list(attendus = A, rapport_oa = NA_real_, borne_inf = NA_real_, borne_sup = NA_real_),
                           list(etat = "attendus_nuls")))
    b <- intervalle_poisson_exact_fermeture(base$evenements, A, niveau)
    c(base, list(attendus = A, rapport_oa = base$evenements / A, borne_inf = b[1L], borne_sup = b[2L],
                 etat = "produite"))
  }
  expose <- if (avec_centrale) !is.na(ec) & ec > 0 else !is.na(ei) & ei > 0
  g <- list(groupe("remplacee", ages_fermes$etat == "remplacee"),
            groupe("extrapolee", ages_fermes$etat == "extrapolee" & expose))
  groupes_df <- cles[rep(1L, 2L), , drop = FALSE]
  rownames(groupes_df) <- NULL
  groupes_df$groupe <- c("remplacee", "extrapolee")
  for (col in c("ages", "age_min", "age_max", "evenements", "attendus", "rapport_oa", "borne_inf", "borne_sup", "etat"))
    groupes_df[[col]] <- unlist(lapply(g, `[[`, col), use.names = FALSE)
  groupes_df$evenements <- denombrement_entier(groupes_df$evenements, "fermeture", "evenements")
  if (ponderee) {
    ages_df[c("attendus", "rapport_oa")] <- NA_real_
    ages_df$etat_observation[ages_df$etat_observation == "produite"] <- "non_calcule_sous_ponderation"
    groupes_df[c("attendus", "rapport_oa", "borne_inf", "borne_sup")] <- NA_real_
    groupes_df$etat[groupes_df$etat %in% c("produite", "attendus_nuls")] <- "non_calcule_sous_ponderation"
  }
  list(ages = ages_df, groupes = groupes_df)
}

# Observations en montants de la zone fermée d'un segment, table finale pondérée
# (#632 ; ADR 0027, annotation du 24/12/2026, (e) ; colonnes : corrections
# d'actuary du même jour, § 2.1).
#   cles, ages_fermes, niveau : comme observations_zone_fermee() ; cellules :
#   lignes du segment dans la table d'exposition, tous âges et toutes années.
# Âges sommés sur les années, puis groupes sommés sur les âges, par
# agreger_montants() (plus grand montant au maximum) ; A^w_x = E^w_x m_x, m_x =
# -ln(1 - q_x), aux âges exposés avant omega. Trois groupes : remplacee ;
# extrapolee, âges exposés ; au_dela_fin_table, âges supérieurs à omega à
# exposition ou à événement, sans attendu (sans_attendu). omega n'entre dans aucun
# groupe. Un groupe sans âge (ensemble_vide) ou sans âge exposé (attendus_nuls)
# n'a ni rapport ni bornes ; il n'est refusé que si le carré de D^w, dont
# dépendent les décès effectifs restitués, n'est pas fini.
# Refus ponderation_hors_plage : gardes d'entrée et de sortie du module
# exposition sur chaque âge, puis sur chaque groupe, dont un rapport est calculé ;
# ailleurs, sommes non finies, et carré de D^w d'un groupe attendus_nuls.
# Rend list(ages, groupes), data.frame.
observations_zone_fermee_ponderees <- function(cles, ages_fermes, cellules, niveau) {
  n <- nrow(ages_fermes)
  prendre <- function(l, k) lapply(l, `[`, k)
  sommes <- c("evenements_ponderes", "exposition_centrale_ponderee", "somme_carres_montants", "montant_maximal")
  controler <- function(l, calcule) {
    controler_sommes_montants(prendre(l, calcule), "fermeture")
    for (v in sommes) {
      hors <- !calcule & !is.finite(l[[v]])
      if (any(hors)) refuser_montants_hors_plage("fermeture", v, l[[v]][hors])
    }
  }
  repeter <- function(m) {
    d <- cles[rep(1L, m), , drop = FALSE]
    rownames(d) <- NULL
    d
  }
  ages <- c(ages_fermes$age, sort(unique(cellules$age[cellules$age > ages_fermes$age[n]])))
  etat <- c(ages_fermes$etat, rep("au_dela_fin_table", length(ages) - n))
  cellules$attendus_ponderes <- numeric(nrow(cellules))
  a <- agreger_montants(cellules, match(cellules$age, ages), length(ages))
  expose <- a$exposition_centrale_ponderee > 0
  calcule <- expose & etat %in% c("remplacee", "extrapolee")
  a$attendus_ponderes[calcule] <- a$exposition_centrale_ponderee[calcule] * -log1p(-ages_fermes$qx[which(calcule)])
  controler(a, calcule)
  rapport <- rep(NA_real_, length(ages))
  rapport[calcule] <- a$evenements_ponderes[calcule] / a$attendus_ponderes[calcule]
  controler_rapports_montants(rapport[calcule], list(), "fermeture", "rapport_oa")
  z <- seq_len(n)
  fin <- etat[z] == "fin_de_table"
  ages_df <- repeter(n)
  ages_df$age <- ages_fermes$age
  ages_df$etat <- ages_fermes$etat
  ages_df$evenements <- denombrement_entier(a$evenements[z], "fermeture", "evenements")
  ages_df$evenements_ponderes <- a$evenements_ponderes[z]
  ages_df$exposition_centrale_ponderee <- a$exposition_centrale_ponderee[z]
  ages_df$attendus_ponderes <- ifelse(fin, NA_real_, a$attendus_ponderes[z])
  ages_df$somme_carres_montants <- a$somme_carres_montants[z]
  ages_df$montant_maximal <- a$montant_maximal[z]
  ages_df$rapport_oa <- rapport[z]
  ages_df$etat_observation <- ifelse(fin, "fin_de_table", ifelse(expose[z], "produite", "exposition_nulle"))
  # Groupes.
  noms <- c("remplacee", "extrapolee", "au_dela_fin_table")
  rang <- match(etat, noms)
  rang[(etat == "extrapolee" & !expose) | (etat == "au_dela_fin_table" & !expose & a$evenements == 0)] <- NA
  nombre <- tabulate(rang, 3L)
  extreme <- function(f) vapply(1:3, function(g) if (nombre[g]) f(ages[rang %in% g]) else NA_integer_, 0L)
  b <- agreger_montants(a, rang, 3L)
  etat_g <- ifelse(nombre == 0L, "ensemble_vide",
                   ifelse(noms == "au_dela_fin_table", "sans_attendu",
                          ifelse(b$exposition_centrale_ponderee > 0, "produite", "attendus_nuls")))
  controler(b, etat_g == "produite")
  nuls <- etat_g == "attendus_nuls" & !is.finite(b$evenements_ponderes^2)
  if (any(nuls)) refuser_montants_hors_plage("fermeture", "evenements_ponderes", b$evenements_ponderes[nuls])
  k <- etat_g %in% c("produite", "attendus_nuls")
  bk <- prendre(b, k)
  t <- taux_poisson_pondere(bk$evenements, bk$evenements_ponderes, bk$attendus_ponderes, bk$somme_carres_montants,
                            bk$montant_maximal, niveau)
  p <- prendre(t, etat_g[k] == "produite")
  controler_rapports_montants(p$taux, list(p[c("borne_inf_fay_feuer", "borne_sup_fay_feuer")],
                                           p[c("borne_inf_asymptotique", "borne_sup_asymptotique")]),
                              "fermeture", "rapport_oa")
  for (v in names(b)) b[[v]][nombre == 0L] <- NA_real_
  b$attendus_ponderes[noms == "au_dela_fin_table"] <- NA_real_
  groupes_df <- repeter(3L)
  groupes_df$groupe <- noms
  groupes_df$ages <- nombre
  groupes_df$age_min <- extreme(min)
  groupes_df$age_max <- extreme(max)
  groupes_df$evenements <- denombrement_entier(b$evenements, "fermeture", "evenements")
  for (v in c("evenements_ponderes", "exposition_centrale_ponderee", "attendus_ponderes", "somme_carres_montants",
              "montant_maximal"))
    groupes_df[[v]] <- b[[v]]
  t$rapport_oa <- t$taux
  for (v in c("rapport_oa", "borne_inf_fay_feuer", "borne_sup_fay_feuer", "borne_inf_asymptotique",
              "borne_sup_asymptotique", "concentration_montant", "deces_effectifs")) {
    groupes_df[[v]] <- rep(NA_real_, 3L)
    groupes_df[[v]][k] <- t[[v]]
  }
  groupes_df$etat <- etat_g
  list(ages = ages_df, groupes = groupes_df)
}

# --- facteur de rente et espérances de vie (#432 ; ADR 0020, point 10 et
# troisième annotation du 02/12/2026, (e) ; spécification de #432, § 2) ------

# Fonction unique du facteur de rente (D15 (a), M648) : seule somme de survie
# du package ; #434 la réemploie en convention R1, sans la copier.
#   qx       : double fini dans [0, 1], longueur n >= 1, q aux âges age_min ..
#              age_min + n - 1 (q = 1 au dernier âge : table fermée ; sinon
#              convention R1, la somme s'arrêtant au dernier âge à valeur
#              age_min + n, terme compris, sans terme au-delà) ;
#   age_min  : entier ; ages : entiers de [age_min, age_min + n - 1] ;
#   taux     : double fini >= 0 (M664), au moins un ;
#   paiement : "a_echoir" (ä_x = somme_{k=0}^{K} v^k kp_x), "echu" (a_x =
#              somme_{k=1}^{K} v^k kp_x, sommé directement, sans ä - 1) ou
#              "continu" (convention interne : somme_{k=0}^{K-1} kp_x v^k
#              g(m_{x+k} + delta), g(y) = -expm1(-y)/y, g(0) = 1, g(+Inf) = 0 ;
#              e̊ au taux 0, force constante sur chaque âge) ;
#   K = age_min + n - x ; kp_x = exp(-H_k), H_k = somme des m de x à x + k - 1,
#   m = -log1p(-q) (règle unique du moteur, +Inf si q = 1) ; v^k kp_x calculé
#   en un seul exp(-(k delta + H_k)), delta = log1p(i) ; cumsum() repart de x
#   pour chaque âge (aucune différence de cumuls globaux) ; sum() dans l'ordre
#   croissant des âges. e_x est le facteur échu au taux 0.
# Une entrée invalide est une erreur de programmation (stop()) : le plan est
# validé avant. Fonction à une dimension (table de génération : l'appelant
# passe la diagonale).
#   duree    : NULL (rente viagère, chemin de calcul inchangé), ou entier n >= 1
#              (double ou integer à valeur entière finie) : rente temporaire de n
#              termes (#524 ; ADR 0023, point 6.3, M885) : sommes bornées à
#              k de 0 à min(n - 1, K) à échoir, de 1 à min(n, K) échu, et aux
#              min(n, K) premiers intervalles en continu ; la troncature par R1
#              reste celle de K ; ä_{x:1} = 1 en sort sans cas particulier.
# Rend list(valeur = matrice length(ages) x length(taux), survie_derniere =
# l_{age_min + n} / l_x par âge : 0 pour une table fermée, mesure de la
# troncature sous R1) ; sous duree = n, en plus, tronquee (réserve R-f
# d'actuary, ADR 0023, point 6.3) : par âge, TRUE si la rente temporaire est
# tronquée par la fin de la suite (n - 1 > K à échoir, n > K échu et
# continu) et que la survie au dernier âge est non nulle (survie_derniere > 0),
# FALSE sinon : une suite qui porte q = 1 à son dernier âge (table fermée)
# ne tronque rien, les termes au-delà sont nuls (réserve R1
# d'actuary-approfondi) ; l'élément n'existe pas sous duree = NULL, dont le
# résultat est identical() à celui de la fonction avant l'argument.
facteur_rente <- function(qx, age_min, ages, taux, paiement, duree = NULL) {
  entiers <- function(v) is.numeric(v) && !is.object(v) && length(v) >= 1L && !anyNA(v) && all(is.finite(v)) &&
    all(v == trunc(v))
  n <- length(qx)
  if (!(is.double(qx) && n >= 1L && !anyNA(qx) && all(qx >= 0 & qx <= 1)))
    stop("facteur_rente() : qx doit \u00eatre un double fini dans [0, 1], de longueur au moins 1 (erreur de programmation).",
         call. = FALSE)
  if (!(entiers(age_min) && length(age_min) == 1L))
    stop("facteur_rente() : age_min doit \u00eatre un entier unique fini (erreur de programmation).", call. = FALSE)
  if (!(entiers(ages) && all(ages >= age_min & ages <= age_min + n - 1)))
    stop("facteur_rente() : ages doit \u00eatre fait d'entiers de [age_min, age_min + n - 1] (erreur de programmation).",
         call. = FALSE)
  if (!(is.double(taux) && length(taux) >= 1L && !anyNA(taux) && all(is.finite(taux)) && all(taux >= 0)))
    stop("facteur_rente() : taux doit \u00eatre un double fini, positif ou nul (erreur de programmation).", call. = FALSE)
  if (!(is.character(paiement) && length(paiement) == 1L && !is.na(paiement) &&
        paiement %in% c("a_echoir", "echu", "continu")))
    stop("facteur_rente() : paiement doit \u00eatre a_echoir, echu ou continu (erreur de programmation).", call. = FALSE)
  if (!is.null(duree) && !(entiers(duree) && length(duree) == 1L && duree >= 1))
    stop("facteur_rente() : duree doit \u00eatre NULL ou un entier unique fini, au moins 1 (erreur de programmation).",
         call. = FALSE)
  m <- -log1p(-qx)
  delta <- log1p(taux)
  valeur <- matrix(NA_real_, length(ages), length(taux))
  survie <- numeric(length(ages))
  if (is.null(duree)) {
    # Rente viagère : chemin de calcul d'avant l'argument duree, texte inchangé
    # (bits inchangés, ADR 0023, point 6.3).
    for (a in seq_along(ages)) {
      j <- ages[a] - age_min + 1
      mm <- m[j:n]
      K <- length(mm)
      H <- c(0, cumsum(mm))
      survie[a] <- exp(-H[K + 1L])
      k <- 0:K
      for (r in seq_along(taux)) {
        e <- exp(-(k * delta[r] + H))
        valeur[a, r] <- switch(paiement,
          a_echoir = sum(e),
          echu = sum(e[-1L]),
          continu = {
            y <- mm + delta[r]
            g <- -expm1(-y) / y
            g[y == 0] <- 1
            g[y == Inf] <- 0
            sum(e[-(K + 1L)] * g)
          })
      }
    }
    return(list(valeur = valeur, survie_derniere = survie))
  }
  # Rente temporaire de n termes : mêmes m, delta, cumuls et termes, sommes
  # bornées à n termes.
  tronquee <- logical(length(ages))
  for (a in seq_along(ages)) {
    j <- ages[a] - age_min + 1
    mm <- m[j:n]
    K <- length(mm)
    H <- c(0, cumsum(mm))
    survie[a] <- exp(-H[K + 1L])
    k <- 0:K
    # Nombre de termes : à échoir, k de 0 à min(n - 1, K) ; échu, k de 1 à
    # min(n, K) ; continu, intervalles k de 0 à min(n, K) - 1.
    b <- switch(paiement, a_echoir = min(duree - 1, K), min(duree, K))
    tronquee[a] <- switch(paiement, a_echoir = duree - 1 > K, duree > K) && survie[a] > 0
    for (r in seq_along(taux)) {
      e <- exp(-(k * delta[r] + H))
      valeur[a, r] <- switch(paiement,
        a_echoir = sum(e[seq_len(b + 1)]),
        echu = sum(e[-1L][seq_len(b)]),
        continu = {
          y <- mm + delta[r]
          g <- -expm1(-y) / y
          g[y == 0] <- 1
          g[y == Inf] <- 0
          sum((e[-(K + 1L)] * g)[seq_len(b)])
        })
    }
  }
  list(valeur = valeur, survie_derniere = survie, tronquee = tronquee)
}

# Rapport de deux facteurs (ou de deux espérances) a / b, NA là où b vaut 0
# (jamais NaN ni Inf) : colonne rapport de `ecarts` de l'étape comparaison
# (constat C3 de l'audit de #524 ; mention comparaison_statuts) et de
# `facteurs` de l'étape marge (après / avant ; ADR 0024, point 5.3). Définie
# dans R/validation.R jusqu'à #530, déplacée ici sans changement de texte :
# une seule définition, que validation appelle par l'arête existante.
rapport_facteurs <- function(a, b) {
  r <- a / b
  r[which(b == 0)] <- NA_real_
  r
}

# Grandeurs de la sensibilité d'une table (q aux âges a0 .. a0 + n - 1) aux
# âges `ages` : e_x (facteur échu au taux 0), e̊_x (convention continu au taux
# 0), facteur de rente sous `convention` à chaque taux ; survie l_{a0 + n} /
# l_x. Rend list(e, eo (vecteurs), rente (matrice âges x taux), survie).
grandeurs_sensibilite <- function(q, a0, ages, taux, convention) {
  fe <- facteur_rente(q, a0, ages, 0, "echu")
  list(e = fe$valeur[, 1L], eo = facteur_rente(q, a0, ages, 0, "continu")$valeur[, 1L],
       rente = facteur_rente(q, a0, ages, taux, convention)$valeur, survie = fe$survie_derniere)
}

# --- ajustement par méthode (factorisé pour la fermeture principale et la
# variante de méthode de #432 ; bits de la fermeture principale inchangés) ---

# Refus et ajustements d'une méthode de fermeture, sur la table construite,
# tous les cas fautifs cités dans l'ordre des segments de la table
# construite : fermeture_apres_q_un (R3 : q = 1 à un âge < x_r), toutes
# méthodes ; puis
#   - Denuit-Goderniaux : etat_producteur_exclu (R9 : âge de [x*, x_max] à un
#     état de ETATS_PRODUCTEUR_EXCLUS_FERMETURE) ;
#     denuit_goderniaux_taux_hors_domaine (q hors de ]0, 1[ sur [x*, x_max]) ;
#   - Kannisto K1 : etat_producteur_exclu ; kannisto_k1_taux_hors_domaine
#     (m hors de ]0, 1[) ; kannisto_k1_pente_non_positive ;
#   - Kannisto K2 (états du producteur non lus, ADR 0020, point 16.9) :
#     kannisto_k2_exposition_centrale_absente ;
#     kannisto_k2_deces_sans_exposition ; kannisto_k2_ages_insuffisants ;
#     kannisto_k2_sans_deces ; puis, segment par segment, premier en défaut :
#     kannisto_k2_non_convergence, kannisto_k2_information_non_definie_positive,
#     kannisto_k2_pente_non_positive ;
#   - procédure de type Coale-Kisker (#433 ; spécification, § 4) :
#     etat_producteur_exclu (R9 : âge lu, x_r - 1 ou fenêtre de pente, à un
#     état de ETATS_PRODUCTEUR_EXCLUS_FERMETURE) ; coale_kisker_taux_hors_domaine
#     (q hors de ]0, 1[ à un âge lu ; un q = 1 de la fenêtre à un âge >= x_r
#     tombe ici, R3 ne couvrant que les âges < x_r). R9 et le domaine portent
#     sur toute la fenêtre plus l'ancre (C2 : la moyenne des pentes exige des
#     m finis), bien que les âges intérieurs ne changent pas la valeur.
# Sous K2, décès et exposition centrale de la plage sont sommés par
# sommes_zone_fermee() (années comprises sous par_annee, constat C4).
#   construite, lignes_seg, valeurs_seg, segs : table construite, lignes, valeurs
#   et clés des segments ; methode ; xr, om, xs, xm : x_r, omega, x* et x_max
#   par segment (integer, ordre des segments de la table construite ; x* et
#   x_max NA sous la procédure) ; exposition, cle_expo : table d'exposition
#   et clé de segment de ses lignes ; variante : NULL (fermeture principale :
#   messages et détails inchangés) ou "methode" (mention « , variante de
#   méthode » après « Fermeture » ou « Fermeture (<libellé>) », détail objet =
#   "variante") ; ck : NULL hors de la procédure, sinon list(age_terminal,
#   force_terminale, decalage_debut, decalage_fin) par segment (même ordre ;
#   âges et décalages en integer).
# Rend la liste des ajustements par segment : sous Denuit-Goderniaux,
# ajuster_denuit_goderniaux() (c, r2_centre, etat_r2, ages) ; sous K1,
# ajuster_kannisto_k1() (ln_b, c, ages) ; sous K2, list(ln_b, c, a, centre,
# depart, ajustement, sp) ; sous la procédure, parametres_coale_kisker().
ajuster_methode_fermeture <- function(construite, lignes_seg, valeurs_seg, segs, methode, xr, om, xs, xm, exposition,
                                      cle_expo, variante = NULL, ck = NULL) {
  mention <- mention_variante_fermeture(variante)
  objet <- if (!is.null(variante)) list(objet = "variante")
  # R3, R9 et domaine : tous les cas fautifs, dans l'ordre des segments ;
  # rend les lignes fautives de la table construite et l'indice de leur
  # segment.
  cas <- function(test) {
    f <- integer(0); sf <- integer(0)
    for (s in seq_along(segs)) {
      l <- lignes_seg[[s]]
      t <- l[test(s, l)]
      f <- c(f, t); sf <- c(sf, rep(s, length(t)))
    }
    list(f = f, s = sf)
  }
  q_un <- cas(function(s, l) construite$age[l] < xr[s] & construite$qx[l] == 1)
  if (length(q_un$f))
    refuser("fermeture", "fermeture_apres_q_un",
            formuler(paste("Fermeture%s : q = 1 \u00e0 un \u00e2ge estim\u00e9, en de\u00e7\u00e0 de l'\u00e2ge de raccordement (%s : segment, \u00e2ge, \u00e9tat",
                           "du producteur) ; la table aurait l_x nul puis des \u00e2ges \u00e0 q < 1. Placer l'\u00e2ge de raccordement",
                           "au plus \u00e0 cet \u00e2ge."),
                     mention,
                     paste(formuler("%s, \u00e2ge %d, \u00e9tat \u00ab %s \u00bb", vapply(valeurs_seg[q_un$s], libelle_segment_fermeture, ""),
                                    construite$age[q_un$f], citer(construite$etat[q_un$f])), collapse = " ; ")),
            c(list(segment = valeurs_seg[q_un$s], age = construite$age[q_un$f], etat = construite$etat[q_un$f]), objet))
  ck_m <- identical(methode, "coale_kisker")
  # Âges lus : plage d'ajustement [x*, x_max] ; sous la procédure, x_r - 1
  # et la fenêtre de pente [x_r + d_l, x_r + d_u].
  dans_p <- if (ck_m)
    function(s, l) construite$age[l] == xr[s] - 1L |
      (construite$age[l] >= xr[s] + ck$decalage_debut[s] & construite$age[l] <= xr[s] + ck$decalage_fin[s])
  else function(s, l) construite$age[l] >= xs[s] & construite$age[l] <= xm[s]
  if (methode != "kannisto_k2") {
    exclus <- cas(function(s, l) dans_p(s, l) & construite$etat[l] %in% ETATS_PRODUCTEUR_EXCLUS_FERMETURE)
    if (length(exclus$f)) {
      liste_exclus <- paste(formuler("%s, \u00e2ge %d, \u00e9tat \u00ab %s \u00bb", vapply(valeurs_seg[exclus$s], libelle_segment_fermeture, ""),
                                     construite$age[exclus$f], citer(construite$etat[exclus$f])), collapse = " ; ")
      refuser("fermeture", "etat_producteur_exclu",
              if (ck_m)
                formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker)%s : \u00e2ge(s) lu(s) par la proc\u00e9dure (x_r \u2212 1 et",
                               "fen\u00eatre de pente) \u00e0 un \u00e9tat qu'elle ne peut lire (%s : segment, \u00e2ge, \u00e9tat) ; l'\u00e2ge",
                               "n'est pas exclu en silence : d\u00e9placer l'\u00e2ge de raccordement ou la fen\u00eatre de pente."),
                         mention, liste_exclus)
              else
                formuler(paste("Fermeture%s : \u00e2ge(s) de la plage d'ajustement \u00e0 un \u00e9tat que la m\u00e9thode ne peut lire (%s :",
                               "segment, \u00e2ge, \u00e9tat) ; l'\u00e2ge n'est pas exclu en silence : d\u00e9placer x* ou x_max."),
                         mention, liste_exclus),
              c(list(segment = valeurs_seg[exclus$s], age = construite$age[exclus$f], etat = construite$etat[exclus$f]),
                objet))
    }
  }
  ajust <- vector("list", length(segs))
  if (ck_m) {
    hors <- cas(function(s, l) dans_p(s, l) & !(construite$qx[l] > 0 & construite$qx[l] < 1))
    if (length(hors$f))
      refuser("fermeture", "coale_kisker_taux_hors_domaine",
              formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker)%s : ln m n'est d\u00e9fini que pour 0 < q < 1 aux \u00e2ges",
                             "lus par la proc\u00e9dure (x_r \u2212 1 et fen\u00eatre de pente) ; hors domaine : %s (segment, \u00e2ge, q,",
                             "\u00e9tat)."),
                       mention,
                       paste(formuler("%s, \u00e2ge %d, q = %s, \u00e9tat \u00ab %s \u00bb",
                                      vapply(valeurs_seg[hors$s], libelle_segment_fermeture, ""), construite$age[hors$f],
                                      formuler("%.17g", construite$qx[hors$f]), citer(construite$etat[hors$f])),
                             collapse = " ; ")),
              c(list(segment = valeurs_seg[hors$s], age = construite$age[hors$f], qx = construite$qx[hors$f],
                     etat = construite$etat[hors$f]), objet))
    for (s in seq_along(segs)) {
      l <- lignes_seg[[s]]
      ajust[[s]] <- parametres_coale_kisker(construite$age[l], construite$qx[l], xr[s], ck$decalage_debut[s],
                                            ck$decalage_fin[s], ck$age_terminal[s], ck$force_terminale[s])
    }
  }
  if (methode == "denuit_goderniaux") {
    hors <- cas(function(s, l) dans_p(s, l) & !(construite$qx[l] > 0 & construite$qx[l] < 1))
    if (length(hors$f))
      refuser("fermeture", "denuit_goderniaux_taux_hors_domaine",
              formuler(paste("Fermeture (Denuit-Goderniaux)%s : ln q n'est d\u00e9fini que pour 0 < q < 1 sur la plage",
                             "d'ajustement ; hors domaine : %s (segment, \u00e2ge, q, \u00e9tat)."),
                       mention,
                       paste(formuler("%s, \u00e2ge %d, q = %s, \u00e9tat \u00ab %s \u00bb",
                                      vapply(valeurs_seg[hors$s], libelle_segment_fermeture, ""), construite$age[hors$f],
                                      formuler("%.17g", construite$qx[hors$f]), citer(construite$etat[hors$f])),
                             collapse = " ; ")),
              c(list(segment = valeurs_seg[hors$s], age = construite$age[hors$f], qx = construite$qx[hors$f],
                     etat = construite$etat[hors$f]), objet))
    for (s in seq_along(segs)) {
      l <- lignes_seg[[s]]
      a <- ajuster_denuit_goderniaux(construite$age[l], construite$qx[l], xs[s], xm[s], om[s])
      if (!is.finite(a$c) || a$c >= 0)
        stop("ajuster_methode_fermeture() : c non fini ou positif ou nul (erreur de programmation).", call. = FALSE)
      ajust[[s]] <- a
    }
  }
  avec_centrale <- "exposition_centrale" %in% names(exposition)
  if (methode == "kannisto_k1") {
    hors <- cas(function(s, l) dans_p(s, l) & !(-log1p(-construite$qx[l]) > 0 & -log1p(-construite$qx[l]) < 1))
    if (length(hors$f))
      refuser("fermeture", "kannisto_k1_taux_hors_domaine",
              formuler(paste("Fermeture (Kannisto K1)%s : logit m_x n'est d\u00e9fini que pour 0 < m_x < 1, soit 0 < q_x < 1 \u2212 e\u207b\u00b9",
                             "(\u2248 0,632), sur la plage d'ajustement ; hors domaine : %s (segment, \u00e2ge, q, \u00e9tat)."),
                       mention,
                       paste(formuler("%s, \u00e2ge %d, q = %s, \u00e9tat \u00ab %s \u00bb",
                                      vapply(valeurs_seg[hors$s], libelle_segment_fermeture, ""), construite$age[hors$f],
                                      formuler("%.17g", construite$qx[hors$f]), citer(construite$etat[hors$f])),
                             collapse = " ; ")),
              c(list(segment = valeurs_seg[hors$s], age = construite$age[hors$f], qx = construite$qx[hors$f],
                     etat = construite$etat[hors$f]), objet))
    for (s in seq_along(segs)) {
      l <- lignes_seg[[s]]
      ajust[[s]] <- ajuster_kannisto_k1(construite$age[l], construite$qx[l], xs[s], xm[s])
    }
    c_k1 <- vapply(ajust, `[[`, 0, "c")
    neg <- which(!(c_k1 > 0))
    if (length(neg))
      refuser("fermeture", "kannisto_k1_pente_non_positive",
              formuler(paste("Fermeture (Kannisto K1)%s : la pente \u0109 doit \u00eatre strictement positive (taux croissants avec",
                             "l'\u00e2ge) ; en d\u00e9faut : %s (segment, \u0109)."),
                       mention,
                       paste(formuler("%s, \u0109 = %s", vapply(valeurs_seg[neg], libelle_segment_fermeture, ""), formuler("%.17g", c_k1[neg])), collapse = " ; ")),
              c(list(segment = valeurs_seg[neg], c = c_k1[neg]), objet))
  }
  if (methode == "kannisto_k2") {
    if (!avec_centrale)
      refuser("fermeture", "kannisto_k2_exposition_centrale_absente",
              formuler(paste("Fermeture (Kannisto K2)%s : le maximum de vraisemblance de Poisson exige l'exposition centrale,",
                             "absente de la table d'exposition (recette agr\u00e9gats \u00e0 exposition initiale seule) ; d\u00e9clarer le",
                             "r\u00f4le exposition_centrale ou retenir Kannisto K1."), mention),
              c(list(colonnes = names(exposition)), objet))
    sp <- lapply(seq_along(segs), function(s) {
      a <- seq(xs[s], xm[s])
      sm <- sommes_zone_fermee(exposition, cle_expo, segs[s], a)
      list(ages = a, D = sm$evenements, E = sm$exposition_centrale)
    })
    sd <- integer(0); ad <- integer(0); dd <- numeric(0)
    for (s in seq_along(segs)) {
      f <- which(sp[[s]]$D > 0 & sp[[s]]$E == 0)
      sd <- c(sd, rep(s, length(f))); ad <- c(ad, sp[[s]]$ages[f]); dd <- c(dd, sp[[s]]$D[f])
    }
    if (length(sd))
      refuser("fermeture", "kannisto_k2_deces_sans_exposition",
              formuler(paste("Fermeture (Kannisto K2)%s : d\u00e9c\u00e8s \u00e0 un \u00e2ge de la plage d'ajustement d'exposition centrale",
                             "nulle (%s : segment, \u00e2ge, d\u00e9c\u00e8s) ; la vraisemblance y est nulle pour tout param\u00e8tre ;",
                             "l'\u00e2ge n'est pas exclu en silence : d\u00e9placer x* ou x_max."),
                       mention,
                       paste(formuler("%s, \u00e2ge %d, %s d\u00e9c\u00e8s", vapply(valeurs_seg[sd], libelle_segment_fermeture, ""), ad, formuler("%.17g", dd)),
                             collapse = " ; ")),
              c(list(segment = valeurs_seg[sd], age = ad, evenements = dd), objet))
    n_pos <- vapply(sp, function(e) sum(e$E > 0), 0L)
    peu <- which(n_pos < 2L)
    if (length(peu))
      refuser("fermeture", "kannisto_k2_ages_insuffisants",
              formuler(paste("Fermeture (Kannisto K2)%s : moins de deux \u00e2ges d'exposition centrale positive sur la plage",
                             "d'ajustement (%s : segment, nombre d'\u00e2ges) ; deux param\u00e8tres ne sont pas identifiables."),
                       mention,
                       paste(formuler("%s, %d", vapply(valeurs_seg[peu], libelle_segment_fermeture, ""), n_pos[peu]), collapse = " ; ")),
              c(list(segment = valeurs_seg[peu], ages = n_pos[peu]), objet))
    sans <- which(vapply(sp, function(e) sum(e$D), 0) == 0)
    if (length(sans))
      refuser("fermeture", "kannisto_k2_sans_deces",
              formuler(paste("Fermeture (Kannisto K2)%s : aucun d\u00e9c\u00e8s sur la plage d'ajustement (segment(s) %s) ; le",
                             "maximum de vraisemblance n'existe pas (b \u2192 0)."),
                       mention,
                       paste(vapply(valeurs_seg[sans], libelle_segment_fermeture, ""), collapse = " ; ")),
              c(list(segment = valeurs_seg[sans]), objet))
    for (s in seq_along(segs)) {
      e <- sp[[s]]
      t0 <- (xs[s] + xm[s] + 1) / 2
      dep <- depart_kannisto_k2(e$ages, e$D, e$E, t0)
      r <- ajuster_kannisto_k2(e$ages, e$D, e$E, t0, dep)
      if (r$etat %in% c("iterations", "pas", "valeur_non_finie"))
        refuser("fermeture", "kannisto_k2_non_convergence",
                formuler(paste("Fermeture (Kannisto K2)%s, segment %s : le maximum de vraisemblance n'est pas atteint (\u00e9tat",
                               "\u00ab %s \u00bb apr\u00e8s %d it\u00e9ration(s), dernier point ln b = %s, c = %s) ; le maximum peut ne",
                               "pas exister (par exemple, d\u00e9c\u00e8s concentr\u00e9s au dernier \u00e2ge de la plage d'ajustement) :",
                               "d\u00e9placer x* ou x_max, ou retenir Kannisto K1."),
                         mention, libelle_segment_fermeture(valeurs_seg[[s]]), citer(r$etat), r$iterations,
                         formuler("%.17g", r$a - r$c * t0), formuler("%.17g", r$c)),
                c(list(segment = valeurs_seg[[s]], etat = r$etat, iterations = r$iterations, ln_b = r$a - r$c * t0,
                       c = r$c), objet))
      fisher_ok <- identical(r$etat, "convergee") && information_definie_positive(r$I)
      if (!fisher_ok) {
        # Trois cas (#445, #453) : (a) ni J ni I (l'algorithme s'arr\u00eate au dernier point \u00e9valu\u00e9 ; I rendue par
        # ajuster_kannisto_k2()) ; (b) I d\u00e9finie positive, J non (convergence par le score de Fisher, \u00e9tat information) ;
        # (c) \u00e9tat convergee, I non (J d\u00e9finie positive : maximum local strict au seuil de convergence,
        # intervalles seuls non d\u00e9finis).
        ni_j_ni_i <- identical(r$etat, "information") && !information_definie_positive(r$I)
        refuser("fermeture", "kannisto_k2_information_non_definie_positive",
                if (ni_j_ni_i)
                  formuler(paste("Fermeture (Kannisto K2)%s, segment %s : ni la matrice d'information observ\u00e9e ni la matrice",
                                 "d'information de Fisher n'est d\u00e9finie positive au dernier point \u00e9valu\u00e9 (ln b = %s, c = %s,",
                                 "apr\u00e8s %d it\u00e9ration(s)) : l'algorithme s'y arr\u00eate sans convergence, aucune des deux ne",
                                 "permettant d'y calculer un pas ; le maximum peut ne pas exister ; d\u00e9placer x* ou x_max, ou retenir",
                                 "Kannisto K1."),
                           mention, libelle_segment_fermeture(valeurs_seg[[s]]),
                           formuler("%.17g", r$a - r$c * t0), formuler("%.17g", r$c), r$iterations)
                else if (identical(r$etat, "information"))
                  formuler(paste("Fermeture (Kannisto K2)%s, segment %s : au point atteint (ln b = %s, c = %s, apr\u00e8s %d it\u00e9ration(s)),",
                                 "la condition suffisante du second ordre n'est pas v\u00e9rifi\u00e9e (matrice d'information observ\u00e9e J non",
                                 "d\u00e9finie positive) : le point stationnaire n'est pas \u00e9tabli comme maximum local ; d\u00e9placer x* ou",
                                 "x_max, ou retenir Kannisto K1."),
                           mention, libelle_segment_fermeture(valeurs_seg[[s]]),
                           formuler("%.17g", r$a - r$c * t0), formuler("%.17g", r$c), r$iterations)
                else
                  formuler(paste("Fermeture (Kannisto K2)%s, segment %s : maximum local strict atteint au seuil de convergence",
                                 "(ln b = %s, c = %s, apr\u00e8s %d it\u00e9ration(s) ; matrice d'information observ\u00e9e J d\u00e9finie positive),",
                                 "mais l'information de Fisher n'est pas d\u00e9finie positive : les intervalles ne sont pas d\u00e9finis ;",
                                 "d\u00e9placer x* ou x_max, ou retenir Kannisto K1."),
                           mention, libelle_segment_fermeture(valeurs_seg[[s]]),
                           formuler("%.17g", r$a - r$c * t0), formuler("%.17g", r$c), r$iterations),
                c(list(segment = valeurs_seg[[s]], etat = r$etat, iterations = r$iterations, ln_b = r$a - r$c * t0,
                       c = r$c), objet))
      }
      if (!(r$c > 0))
        refuser("fermeture", "kannisto_k2_pente_non_positive",
                formuler(paste("Fermeture (Kannisto K2)%s, segment %s : la pente estim\u00e9e \u0109 = %s n'est pas strictement",
                               "positive (taux d\u00e9croissants avec l'\u00e2ge sur la plage d'ajustement) ; la loi de Kannisto",
                               "exige c > 0."), mention, libelle_segment_fermeture(valeurs_seg[[s]]), formuler("%.17g", r$c)),
                c(list(segment = valeurs_seg[[s]], c = r$c), objet))
      ajust[[s]] <- list(ln_b = r$a - r$c * t0, c = r$c, a = r$a, centre = t0, depart = dep, ajustement = r, sp = e)
    }
  }
  ajust
}

# Valeurs de la zone fermée d'un segment, x_r à omega (`ages_z`), q_omega
# littéral 1 : valeurs_denuit_goderniaux(), valeurs_kannisto() ou
# valeurs_coale_kisker() (#433 ; x_p = x_r, M669) sur [x_r, omega - 1] de
# l'ajustement `a` ; `segment` et `variante` : comme ces fonctions.
valeurs_zone_fermee <- function(methode, a, ages_z, omega, segment, variante = NULL) {
  ouverts <- ages_z[-length(ages_z)]
  if (methode == "denuit_goderniaux") c(valeurs_denuit_goderniaux(a$c, ouverts, omega, segment, variante), 1)
  else if (methode == "coale_kisker") c(valeurs_coale_kisker(a, omega, segment, variante), 1)
  else c(valeurs_kannisto(a$ln_b, a$c, ouverts, segment, methode, variante), 1)
}

# --- fermeture déclarée d'une table de comparaison (#529 ; ADR 0024, points 8.1
# à 8.4 ; M917) ---------------------------------------------------------------

# Méthodes admises pour fermer une table de comparaison (M917) : Kannisto K2,
# qui exige décès et exposition, n'en est pas (refus nommé du module
# validation, comparaison_fermeture_methode_non_admise).
METHODES_FERMETURE_SUITE <- c("denuit_goderniaux", "kannisto_k1", "coale_kisker")
# États par âge d'une suite de q_x fermée (ADR 0024, point 8.4) : valeur lue
# dans la table imprimée (âge < x_r), valeur de la méthode à un âge imprimé
# (x_r au dernier âge imprimé), au-delà du dernier âge imprimé, et q = 1 écrit
# à l'âge de fin. Vecteur nommé par sa valeur, lu par son nom.
ETATS_SUITE_FERMEE <- c(imprimee = "imprimee", remplacee = "remplacee", extrapolee = "extrapolee",
                        fin_de_table = "fin_de_table")

# Fermeture d'une suite de q_x imprimés (#529 ; ADR 0024, point 8.2) : une
# seule implémentation par méthode, celle de l'étape fermeture
# (ajuster_denuit_goderniaux(), ajuster_kannisto_k1(),
# parametres_coale_kisker(), valeurs_zone_fermee()), appliquée aux q_x `qx`
# des âges `age` (contigus, croissants) d'un couple (table, sexe lu) : q
# imprimé aux âges < x_r (état imprimee), valeurs de la méthode de x_r au
# dernier âge imprimé (remplacee) puis au-delà (extrapolee), q = 1 littéral à
# `age_fin` (fin_de_table ; jamais nommé omega, M873). Aucune table n'est
# construite : la suite fermée n'a pas d'identité propre (ADR 0024, point
# 8.3). Précondition : le domaine est contrôlé par l'appelant
# (controler_fermetures_comparaison(), module validation) ; un refus de valeur
# dégénérée des fonctions de valeurs remonte tel quel (module fermeture),
# `segment` (character nommé) cité. xs, xm : plage d'ajustement sous
# Denuit-Goderniaux et Kannisto K1 (ignorées sous la procédure) ; ck : NULL
# hors de la procédure de type Coale-Kisker, sinon list(age_terminal,
# force_terminale, decalage_debut, decalage_fin) (x_p = x_r, M669). Rend
# list(age, qx, etat, ajustement, dernier_age_imprime).
fermer_suite_qx <- function(age, qx, methode, xr, age_fin, xs = NA_integer_, xm = NA_integer_, ck = NULL,
                            segment = NULL) {
  if (!(length(methode) == 1L && methode %in% METHODES_FERMETURE_SUITE))
    stop("fermer_suite_qx() : m\u00e9thode non admise pour une table de comparaison (erreur de programmation).",
         call. = FALSE)
  age <- as.integer(age); xr <- as.integer(xr); age_fin <- as.integer(age_fin)
  a <- switch(methode,
    denuit_goderniaux = ajuster_denuit_goderniaux(age, qx, xs, xm, age_fin),
    kannisto_k1 = ajuster_kannisto_k1(age, qx, xs, xm),
    coale_kisker = parametres_coale_kisker(age, qx, xr, as.integer(ck$decalage_debut), as.integer(ck$decalage_fin),
                                           as.integer(ck$age_terminal), ck$force_terminale))
  ages_z <- seq.int(xr, age_fin)
  q_z <- valeurs_zone_fermee(methode, a, ages_z, age_fin, segment)
  avant <- age < xr
  L <- max(age)
  E <- ETATS_SUITE_FERMEE
  etat_z <- ifelse(ages_z <= L, E[["remplacee"]], E[["extrapolee"]])
  etat_z[length(ages_z)] <- E[["fin_de_table"]]
  list(age = c(age[avant], ages_z), qx = c(qx[avant], q_z), etat = c(rep(E[["imprimee"]], sum(avant)), etat_z),
       ajustement = a, dernier_age_imprime = L)
}

# --- sensibilité (#432 ; spécification, § 2 et 3) ------------------------------

# Variante non tronquée de Kannisto (F6) : q_t = 1 - exp(-DeltaH_t) pour t >=
# x_r (valeurs_kannisto()), sans q_omega = 1, sommée par facteur_rente() en
# convention R1 jusqu'à l'âge T, plus petit entier >= omega tel que, pour
# chaque âge, taux et grandeur, le majorant du reste B ne dépasse pas
# SERIE_KANNISTO_EPSILON fois la valeur tronquée `minorants` (qui minore la
# valeur non tronquée) : B = v^(T - x) l_T/l_x / expm1(delta + mu(T)) (rente,
# échue comme à échoir ; e au taux 0), B = v^(T - x) l_T/l_x / (mu(T) + delta)
# pour e̊ (au taux 0), mu croissante et DeltaH_t >= mu(T) pour t >= T. T est
# trouvé par pas doublés depuis omega puis par bissection (le majorant relatif max(B / valeur tronquée),
# comparé à SERIE_KANNISTO_EPSILON, décroît en T).
#   q_avant, a0 : q construits aux âges < x_r et premier âge ; ln_b, c_ :
#   loi ajustée ; x_r, omega ; ages, taux, convention ; minorants :
#   grandeurs_sensibilite() de la table tronquée ; segment, methode,
#   variante : comme valeurs_kannisto().
# Rend list(g (grandeurs, NA si le plafond est atteint), age_troncature,
# majorant (max de B / valeur tronquée à T), etat).
serie_kannisto_non_tronquee <- function(q_avant, a0, ln_b, c_, x_r, omega, ages, taux, convention, minorants,
                                        segment, methode, variante) {
  delta <- log1p(taux)
  essai <- function(T) {
    q <- c(q_avant, valeurs_kannisto(ln_b, c_, seq(x_r, T - 1L), segment, methode, variante))
    g <- grandeurs_sensibilite(q, a0, ages, taux, convention)
    mu <- stats::plogis(ln_b + c_ * T)
    s <- g$survie
    b_r <- outer(s, rep(1, length(taux))) * exp(-outer(T - ages, delta)) /
      matrix(expm1(delta + mu), length(ages), length(taux), byrow = TRUE)
    rel <- c(s / expm1(mu) / minorants$e, s / mu / minorants$eo, b_r / minorants$rente)
    maj <- max(rel)
    list(g = g, majorant = maj, ok = isTRUE(maj <= SERIE_KANNISTO_EPSILON))
  }
  plafond <- as.integer(omega) + SERIE_KANNISTO_PLAFOND
  bas <- as.integer(omega) - 1L
  T <- as.integer(omega)
  pas <- 1L
  repeat {
    r <- essai(T)
    if (r$ok) break
    if (T >= plafond) {
      na <- function(v) v * NA_real_
      return(list(g = list(e = na(minorants$e), eo = na(minorants$eo), rente = na(minorants$rente)),
                  age_troncature = T, majorant = r$majorant, etat = ETATS_SENSIBILITE[2L]))
    }
    bas <- T
    T <- min(T + pas, plafond)
    pas <- 2L * pas
  }
  while (T - bas > 1L) {
    milieu <- (bas + T) %/% 2L
    rm <- essai(milieu)
    if (rm$ok) { T <- milieu; r <- rm } else bas <- milieu
  }
  list(g = r$g, age_troncature = T, majorant = r$majorant, etat = ETATS_SENSIBILITE[1L])
}

# Restitutions de la sensibilité (#432 ; spécification, § 3), calculées en
# lecture seule après la fermeture principale (rien dans x$table) ; refus des
# variantes levés après ceux de la fermeture principale, dans l'ordre : âges
# de fin de table de variante (segment par segment, puis omega'), variante de
# méthode (refus de ajuster_methode_fermeture(), puis valeurs par segment).
#   construite, lignes_seg, valeurs_seg, segs, cles : table construite et
#   segments (cles : data.frame d'une ligne par segment) ; methode, ajust, xr,
#   om, xs, xm : fermeture principale ; q_fermees : q de la zone fermée
#   principale par segment (x_r à omega) ; ages, taux, convention, omegas :
#   paramètres de la sensibilité ; vmethode, vxr, vom, vxs, vxm : variante de
#   méthode (vmethode = VARIANTE_METHODE_AUCUNE : sans) ; exposition,
#   cle_expo : pour K2 ; vck : paramètres de la variante de méthode sous la
#   procédure de type Coale-Kisker (#433 ; argument ck de
#   ajuster_methode_fermeture()), NULL sinon.
# Sous la procédure (#433 ; spécification, § 6) : c_estime et ln_b_estime NA,
# x* et x_max NA ; variante omega' : k_{x_p} et s recopiés, seule la queue à
# m constant change ; aucune variante non tronquée ; colonnes pente_pivot et
# courbure (après ln_b_estime, NA sur les autres lignes) présentes si et
# seulement si la procédure est la méthode ou la variante de méthode.
# Rend list(variantes, sensibilite) (data.frame, spécification, § 3).
sensibilite_fermeture <- function(construite, lignes_seg, valeurs_seg, segs, cles, methode, ajust, xr, om, xs, xm,
                                  q_fermees, ages, taux, convention, omegas, vmethode, vxr, vom, vxs, vxm, exposition,
                                  cle_expo, vck = NULL) {
  kannisto <- methode %in% METHODES_KANNISTO
  ck_m <- identical(methode, "coale_kisker")
  avec_ck <- ck_m || identical(vmethode, "coale_kisker")
  avec_variante <- !identical(vmethode, VARIANTE_METHODE_AUCUNE)
  omegas <- as.integer(omegas)
  # Tête d'une table : q construits aux âges < x_r et premier âge.
  tete <- function(s, x_r) {
    l <- lignes_seg[[s]]
    e <- l[construite$age[l] < x_r]
    list(q = construite$qx[e], a0 = if (length(e)) construite$age[e][1L] else as.integer(x_r))
  }
  # Variantes tronquées : list(variante, methode, xr, om, xs, xm, c, ln_b, k,
  # s, q, a0, ajustement), par segment ; k et s : pente au pivot et courbure
  # sous la procédure, NA sinon ; c NA sous la procédure.
  tables <- lapply(seq_along(segs), function(s) {
    t <- tete(s, xr[s])
    a <- ajust[[s]]
    list(list(variante = "table_finale", methode = methode, xr = xr[s], om = om[s], xs = xs[s], xm = xm[s],
              c = if (ck_m) NA_real_ else a$c, ln_b = if (kannisto) a$ln_b else NA_real_,
              k = if (ck_m) a$pente else NA_real_, s = if (ck_m) a$courbure else NA_real_,
              q = c(t$q, q_fermees[[s]]), a0 = t$a0, a = a))
  })
  for (s in seq_along(segs)) for (w in omegas) {
    l <- lignes_seg[[s]]
    a <- if (methode == "denuit_goderniaux") {
      aw <- ajuster_denuit_goderniaux(construite$age[l], construite$qx[l], xs[s], xm[s], w)
      if (!is.finite(aw$c) || aw$c >= 0)
        stop("sensibilite_fermeture() : c non fini ou positif ou nul (erreur de programmation).", call. = FALSE)
      aw
    } else ajust[[s]]
    t <- tete(s, xr[s])
    q_z <- valeurs_zone_fermee(methode, a, seq(xr[s], w), w, valeurs_seg[[s]], w)
    tables[[s]] <- c(tables[[s]], list(list(variante = "age_fin_table", methode = methode, xr = xr[s], om = w,
                                            xs = xs[s], xm = xm[s], c = if (ck_m) NA_real_ else a$c,
                                            ln_b = if (kannisto) a$ln_b else NA_real_,
                                            k = if (ck_m) a$pente else NA_real_, s = if (ck_m) a$courbure else NA_real_,
                                            q = c(t$q, q_z), a0 = t$a0, a = a)))
  }
  if (avec_variante) {
    vkannisto <- vmethode %in% METHODES_KANNISTO
    vck_m <- identical(vmethode, "coale_kisker")
    ajust_v <- ajuster_methode_fermeture(construite, lignes_seg, valeurs_seg, segs, vmethode, vxr, vom, vxs, vxm,
                                         exposition, cle_expo, variante = "methode", ck = vck)
    for (s in seq_along(segs)) {
      a <- ajust_v[[s]]
      t <- tete(s, vxr[s])
      q_z <- valeurs_zone_fermee(vmethode, a, seq(vxr[s], vom[s]), vom[s], valeurs_seg[[s]], "methode")
      tables[[s]] <- c(tables[[s]], list(list(variante = "methode", methode = vmethode, xr = vxr[s], om = vom[s],
                                              xs = vxs[s], xm = vxm[s], c = if (vck_m) NA_real_ else a$c,
                                              ln_b = if (vkannisto) a$ln_b else NA_real_,
                                              k = if (vck_m) a$pente else NA_real_,
                                              s = if (vck_m) a$courbure else NA_real_, q = c(t$q, q_z), a0 = t$a0,
                                              a = a)))
    }
  }
  # Grandeurs, part de la zone fermée, variantes non tronquées et lignes.
  var_l <- sens_l <- vector("list", length(segs))
  for (s in seq_along(segs)) {
    ts <- tables[[s]]
    for (i in seq_along(ts)) {
      ts[[i]]$g <- grandeurs_sensibilite(ts[[i]]$q, ts[[i]]$a0, ages, taux, convention)
      d <- ts[[i]]$xr - ts[[i]]$a0 + 1L
      ts[[i]]$l_fin <- facteur_rente(ts[[i]]$q[d:(ts[[i]]$om - ts[[i]]$a0)], ts[[i]]$xr, ts[[i]]$xr, 0,
                                     "echu")$survie_derniere
      ts[[i]]$age_troncature <- NA_integer_
      ts[[i]]$majorant <- NA_real_
      ts[[i]]$etat <- ETATS_SENSIBILITE[1L]
    }
    # Non tronquées : après la table finale et après la variante de méthode.
    nt <- function(tr, nom) {
      t <- tete(s, tr$xr)
      r <- serie_kannisto_non_tronquee(t$q, t$a0, tr$ln_b, tr$c, tr$xr, tr$om, ages, taux, convention, tr$g,
                                       valeurs_seg[[s]], tr$methode, nom)
      c(tr[c("methode", "xr", "xs", "xm", "c", "ln_b", "k", "s")],
        list(variante = nom, om = NA_integer_, g = r$g, l_fin = NA_real_, age_troncature = as.integer(r$age_troncature),
             majorant = r$majorant, etat = r$etat))
    }
    ordre <- list(ts[[1L]])
    if (kannisto) ordre <- c(ordre, list(nt(ts[[1L]], "non_tronquee")))
    ordre <- c(ordre, ts[vapply(ts, `[[`, "", "variante") == "age_fin_table"])
    if (avec_variante) {
      tv <- ts[[length(ts)]]
      ordre <- c(ordre, list(tv))
      if (vmethode %in% METHODES_KANNISTO) ordre <- c(ordre, list(nt(tv, "methode_non_tronquee")))
    }
    # Q^{<x_r} (convention R1 sur la tête) : âges >= x_r, 1 pour la rente à
    # échoir, 0 sinon.
    avant <- function(x_r) {
      t <- tete(s, x_r)
      inf <- ages < x_r
      r <- list(e = numeric(length(ages)), eo = numeric(length(ages)),
                rente = matrix(if (convention == "a_echoir") 1 else 0, length(ages), length(taux)))
      if (any(inf)) {
        g <- grandeurs_sensibilite(t$q, t$a0, ages[inf], taux, convention)
        r$e[inf] <- g$e; r$eo[inf] <- g$eo; r$rente[inf, ] <- g$rente
      }
      r
    }
    gtf <- ordre[[1L]]$g
    nv <- length(ordre)
    cs <- cles[rep(s, nv), , drop = FALSE]
    rownames(cs) <- NULL
    vd <- cs
    vd$variante <- vapply(ordre, `[[`, "", "variante")
    vd$methode <- vapply(ordre, `[[`, "", "methode")
    vd$age_raccordement <- as.integer(vapply(ordre, `[[`, 0, "xr"))
    vd$age_fin_table <- as.integer(vapply(ordre, function(v) as.double(v$om), 0))
    vd$age_min_ajustement <- as.integer(vapply(ordre, `[[`, 0, "xs"))
    vd$age_max_ajustement <- as.integer(vapply(ordre, `[[`, 0, "xm"))
    vd$c_estime <- vapply(ordre, `[[`, 0, "c")
    vd$ln_b_estime <- vapply(ordre, `[[`, 0, "ln_b")
    if (avec_ck) {
      vd$pente_pivot <- vapply(ordre, `[[`, 0, "k")
      vd$courbure <- vapply(ordre, `[[`, 0, "s")
    }
    vd$l_fin_sur_l_raccordement <- vapply(ordre, `[[`, 0, "l_fin")
    vd$age_troncature_serie <- as.integer(vapply(ordre, function(v) as.double(v$age_troncature), 0))
    vd$majorant_reste_relatif <- vapply(ordre, `[[`, 0, "majorant")
    vd$etat <- vapply(ordre, `[[`, "", "etat")
    var_l[[s]] <- vd
    lignes <- lapply(ordre, function(v) {
      av <- avant(v$xr)
      blocs <- c(list(list(grandeur = GRANDEURS_SENSIBILITE[1L], taux = NA_real_, valeur = v$g$e, tf = gtf$e, qr = av$e),
                      list(grandeur = GRANDEURS_SENSIBILITE[2L], taux = NA_real_, valeur = v$g$eo, tf = gtf$eo, qr = av$eo)),
                 lapply(seq_along(taux), function(r)
                   list(grandeur = GRANDEURS_SENSIBILITE[3L], taux = taux[r], valeur = v$g$rente[, r], tf = gtf$rente[, r],
                        qr = av$rente[, r])))
      n_a <- length(ages)
      d <- data.frame(variante = rep(v$variante, n_a * length(blocs)),
                      age_fin_table = rep(as.integer(as.double(v$om)), n_a * length(blocs)),
                      grandeur = rep(vapply(blocs, `[[`, "", "grandeur"), each = n_a),
                      age = rep(as.integer(ages), length(blocs)),
                      taux = rep(vapply(blocs, `[[`, 0, "taux"), each = n_a),
                      stringsAsFactors = FALSE)
      valeur <- unlist(lapply(blocs, `[[`, "valeur"), use.names = FALSE)
      tf <- unlist(lapply(blocs, `[[`, "tf"), use.names = FALSE)
      qr <- unlist(lapply(blocs, `[[`, "qr"), use.names = FALSE)
      d$valeur <- valeur
      d$part_zone_fermee <- 1 - qr / valeur
      d$valeur_table_finale <- tf
      d$ecart <- valeur - tf
      d$ecart_relatif <- (valeur - tf) / tf
      d$etat <- rep(v$etat, nrow(d))
      d
    })
    sd <- do.call(rbind, lignes)
    ck <- cles[rep(s, nrow(sd)), , drop = FALSE]
    rownames(ck) <- NULL
    sens_l[[s]] <- cbind(ck, sd)
  }
  empiler <- function(l) { d <- do.call(rbind, l); rownames(d) <- NULL; d }
  list(variantes = empiler(var_l), sensibilite = empiler(sens_l))
}

# --- fonction d'étape ----------------------------------------------------------------

# Restitutions propres à Kannisto K2 d'un segment (§ 1.4 et 1.6), à partir du
# point estimé : erreurs types et covariance de theta = (ln b, c) par
# l'inverse de l'information de Fisher attendue I(phi^) (transformée par T =
# [[1, -t0], [0, 1]]), intervalles normaux sur l'échelle de theta, et par âge
# de la plage : force de cellule (forme close sur (ln b, c)), bornes de la
# méthode delta sur logit, attendus, résidus de Pearson et de déviance
# (0 ln 0 = 0), état.
#   ages, D, E : âges de la plage et sommes ; centre : t0 ; a, c_ : point
#   centré ; ln_b : a - c_ t0 ; V : inverse de I(phi^) ; z : quantile.
# Rend list(theta : list des colonnes de segments, ages : data.frame sans
# clés).
restitutions_kannisto_k2 <- function(ages, D, E, centre, a, c_, ln_b, V, z) {
  Tm <- matrix(c(1, 0, -centre, 1), 2L)
  Vt <- Tm %*% V %*% t(Tm)
  se <- sqrt(diag(Vt))
  dh <- force_cellule_kannisto(ln_b, c_, as.double(ages))
  g <- derivees_force_cellule_kannisto(a, c_, as.double(ages) - centre)
  se_l <- sqrt(V[1L, 1L] * g$da^2 + 2 * V[1L, 2L] * g$da * g$dc + V[2L, 2L] * g$dc^2) / (dh * (1 - dh))
  lg <- stats::qlogis(dh)
  pos <- E > 0
  A <- E * dh
  rr <- D - A
  dev <- D * log(D / A); dev[D == 0] <- 0
  dev <- dev - rr
  pearson <- rr / sqrt(A); pearson[!pos] <- NA_real_
  rdev <- sign(rr) * sqrt(pmax(0, 2 * dev)); rdev[!pos] <- NA_real_
  list(theta = list(erreur_type_ln_b = se[1L], erreur_type_c = se[2L], covariance_ln_b_c = Vt[1L, 2L],
                    borne_inf_ln_b = ln_b - z * se[1L], borne_sup_ln_b = ln_b + z * se[1L],
                    borne_inf_c = c_ - z * se[2L], borne_sup_c = c_ + z * se[2L], deviance = sum(rdev[pos]^2)),
       ages = data.frame(age = as.integer(ages), evenements = denombrement_entier(D, "fermeture", "evenements"),
                         exposition_centrale = E, force_cellule = dh, borne_inf_force_cellule = stats::plogis(lg - z * se_l),
                         borne_sup_force_cellule = stats::plogis(lg + z * se_l), attendus = A, residu_pearson = pearson,
                         residu_deviance = rdev, etat = ifelse(pos, "produite", "exposition_nulle"),
                         stringsAsFactors = FALSE))
}

# Fonction d'étape `fermeture` (#430, #431, #432, #433 ; spécifications de
# #430, § 1.3 à 1.6, de #431, § 1.4 à 1.6, de #432, § 2 et 3, et de #433,
# § 4 et 6).
#   construite   : table construite de l'étape productrice (contrat contrôlé
#                  par construire_table()), en valeur ; plage_ages : sa plage ;
#   exposition   : table de l'étape exposition, sommée sur toutes ses
#                  lignes (sommes_zone_fermee() et sommes au-delà de ω ;
#                  années comprises sous par_annee : aucun argument
#                  par_annee) ; segmentation ;
#   methode, niveau, cle_sexe, cle_segment, age_raccordement, age_fin_table,
#   provenance_age_fin_table, age_min_ajustement, age_max_ajustement (NULL
#   sous la procédure de type Coale-Kisker), age_terminal, force_terminale,
#   provenance_force_terminale, decalage_debut_fenetre_pente,
#   decalage_fin_fenetre_pente (NULL hors de la procédure),
#   ages_sensibilite, taux_techniques, convention_paiement,
#   variantes_age_fin_table, variante_methode, variante_age_raccordement,
#   variante_age_fin_table, variante_age_min_ajustement,
#   variante_age_max_ajustement, variante_age_terminal,
#   variante_force_terminale, variante_decalage_debut_fenetre_pente,
#   variante_decalage_fin_fenetre_pente (NULL sans variante de méthode, ou
#   hors de sa méthode) : valeurs du plan, contrôlées par valider_plan() ;
#   recette      : recette validée (deduire_recette()), dont sont lues les
#                  propriétés ponderation_montants et montants_par_tete (ADR
#                  0027, point 2.2 ; #632) ; NULL (appel direct) : sans
#                  pondération. Son désaccord avec la présence des colonnes
#                  pondérées de `exposition`, comme kannisto_k2 sous une
#                  pondération (refusée avant toute étape,
#                  ADMISSION_PONDERATION), est une erreur de programmation.
# Refus, dans l'ordre, tous les cas fautifs cités dans l'ordre des segments de
# la table construite : segments_fermeture_discordants ; ceux de
# ajuster_methode_fermeture() ; puis, segment par segment,
# denuit_goderniaux_valeur_degeneree (valeurs_denuit_goderniaux()),
# kannisto_valeur_degeneree (valeurs_kannisto(), puis
# survie_kannisto_controlee()) ou coale_kisker_valeur_degeneree
# (valeurs_coale_kisker()) ; enfin ceux des variantes de la sensibilité
# (sensibilite_fermeture()), mention de la variante dans le message.
# Avertissement (sous la procédure, fermeture principale seulement) :
# coale_kisker_pente_negative, une ligne par segment où k_x < 0 à au moins
# un âge de [x_p, x_T], nombre = nombre de ces âges.
# Rend list(parametres, resultat (segments, ajustement_ages sous K2
# seulement, ages_fermes, remplacement, observations_ages,
# observations_groupes, puis observations_ages_ponderees et
# observations_groupes_ponderees sous une pondération seulement (#632),
# sensibilite_variantes, sensibilite), diagnostics, avertissements). Sous une
# pondération, la table construite est pondérée : les deux premières tables
# d'observations n'ont ni attendu ni rapport, et le refus ponderation_hors_plage
# suit, par segment, ceux des valeurs fermées.
calculer_fermeture <- function(construite, plage_ages, exposition, segmentation, methode, niveau, cle_sexe,
                               cle_segment, age_raccordement, age_fin_table, provenance_age_fin_table,
                               age_min_ajustement, age_max_ajustement, ages_sensibilite, taux_techniques,
                               convention_paiement, variantes_age_fin_table, variante_methode,
                               variante_age_raccordement, variante_age_fin_table, variante_age_min_ajustement,
                               variante_age_max_ajustement, age_terminal = NULL, force_terminale = NULL,
                               provenance_force_terminale = NULL, decalage_debut_fenetre_pente = NULL,
                               decalage_fin_fenetre_pente = NULL, variante_age_terminal = NULL,
                               variante_force_terminale = NULL, variante_decalage_debut_fenetre_pente = NULL,
                               variante_decalage_fin_fenetre_pente = NULL, recette = NULL) {
  if (!(length(methode) == 1L && methode %in% METHODES_FERMETURE))
    stop("calculer_fermeture() : m\u00e9thode de fermeture non mise en \u0153uvre (erreur de programmation).", call. = FALSE)
  if (!(length(variante_methode) == 1L && variante_methode %in% c(VARIANTE_METHODE_AUCUNE, METHODES_FERMETURE)))
    stop("calculer_fermeture() : variante de m\u00e9thode non mise en \u0153uvre (erreur de programmation).", call. = FALSE)
  ponderee <- isTRUE(recette$ponderation_montants)
  if (ponderee != ("evenements_ponderes" %in% names(exposition)) ||
      (ponderee && "kannisto_k2" %in% c(methode, variante_methode)))
    stop(paste("calculer_fermeture() : recette, m\u00e9thode et colonnes pond\u00e9r\u00e9es de la table d'exposition",
               "incompatibles (erreur de programmation)."), call. = FALSE)
  cle_de <- function(d) if (length(segmentation))
    do.call(paste, c(unname(lapply(d[segmentation], as.character)), list(sep = "\r"))) else rep("", nrow(d))
  cle_tc <- cle_de(construite)
  segs <- unique(cle_tc)
  premieres <- match(segs, cle_tc)
  valeurs_seg <- lapply(premieres, function(l)
    stats::setNames(vapply(segmentation, function(v) as.character(construite[[v]][l]), ""), segmentation))
  # Segments déclarés, dans l'ordre de la segmentation du plan.
  des <- list(sexe = cle_sexe, segment = cle_segment)
  k <- length(age_raccordement)
  cle_decl <- if (length(segmentation))
    do.call(paste, c(unname(des[segmentation]), list(sep = "\r"))) else ""
  non_declares <- which(!(segs %in% cle_decl))
  absents <- which(!(cle_decl %in% segs))
  if (length(non_declares) || length(absents)) {
    segs_decl <- lapply(seq_len(k), function(i)
      stats::setNames(vapply(segmentation, function(v) des[[v]][i], ""), segmentation))
    aucun <- formuler("aucun")
    refuser("fermeture", "segments_fermeture_discordants",
            formuler(paste("Fermeture : les segments d\u00e9clar\u00e9s doivent \u00eatre exactement ceux de la table construite ; non",
                           "d\u00e9clar\u00e9(s) : %s ; d\u00e9clar\u00e9(s) absent(s) des donn\u00e9es : %s."),
                     if (length(non_declares))
                       paste(vapply(valeurs_seg[non_declares], libelle_segment_fermeture, ""), collapse = " ; ")
                     else aucun,
                     if (length(absents)) paste(vapply(segs_decl[absents], libelle_segment_fermeture, ""), collapse = " ; ")
                     else aucun),
            list(non_declares = valeurs_seg[non_declares], absents = segs_decl[absents]))
  }
  j <- match(segs, cle_decl)
  ck_m <- identical(methode, "coale_kisker")
  xr <- as.integer(age_raccordement[j]); om <- as.integer(age_fin_table[j])
  if (ck_m) {
    xs <- xm <- rep(NA_integer_, length(segs))
    ck <- list(age_terminal = as.integer(age_terminal[j]), force_terminale = force_terminale[j],
               decalage_debut = as.integer(decalage_debut_fenetre_pente[j]),
               decalage_fin = as.integer(decalage_fin_fenetre_pente[j]))
  } else {
    xs <- as.integer(age_min_ajustement[j]); xm <- as.integer(age_max_ajustement[j])
    ck <- NULL
  }
  prov <- provenance_age_fin_table[j]
  pmax_ <- as.integer(plage_ages[2L]); pmin_ <- as.integer(plage_ages[1L])
  lignes_seg <- lapply(segs, function(s) which(cle_tc == s))
  cle_expo <- cle_de(exposition)
  avec_centrale <- "exposition_centrale" %in% names(exposition)
  # Refus et ajustements de la méthode, par segment.
  ajust <- ajuster_methode_fermeture(construite, lignes_seg, valeurs_seg, segs, methode, xr, om, xs, xm, exposition,
                                     cle_expo, ck = ck)
  # Valeurs fermées et restitutions, par segment.
  seg_l <- fer_l <- rem_l <- obs_a_l <- obs_g_l <- obs_ap_l <- obs_gp_l <- aj_l <- vector("list", length(segs))
  avert <- avertissements_vides()
  z <- stats::qnorm((1 + niveau) / 2)
  for (s in seq_along(segs)) {
    l <- lignes_seg[[s]]
    cles <- construite[premieres[s], segmentation, drop = FALSE]
    rownames(cles) <- NULL
    ages_z <- seq(xr[s], om[s])
    a <- ajust[[s]]
    q_z <- valeurs_zone_fermee(methode, a, ages_z, om[s], valeurs_seg[[s]])
    etat_z <- ifelse(ages_z <= pmax_, "remplacee", "extrapolee")
    etat_z[length(ages_z)] <- "fin_de_table"
    af <- cles[rep(1L, length(ages_z)), , drop = FALSE]
    rownames(af) <- NULL
    af$age <- ages_z; af$qx <- q_z; af$etat <- etat_z
    fer_l[[s]] <- af
    # Remplacement : âges x_r à max(plage).
    r <- which(etat_z == "remplacee")
    qc <- construite$qx[l][match(ages_z[r], construite$age[l])]
    rp <- cles[rep(1L, length(r)), , drop = FALSE]
    rownames(rp) <- NULL
    rp$age <- ages_z[r]; rp$qx_construite <- qc; rp$qx_fermee <- q_z[r]
    nul <- qc == 0
    rapport <- q_z[r] / qc
    rapport[nul] <- NA_real_
    etat_r <- rep("produite", length(r))
    etat_r[nul] <- "qx_construite_nulle"
    rp$rapport <- rapport
    rp$etat_rapport <- etat_r
    rem_l[[s]] <- rp
    # Discontinuité.
    q_avant <- if (xr[s] == pmin_) NA_real_ else construite$qx[l][match(xr[s] - 1L, construite$age[l])]
    etat_disc <- if (xr[s] == pmin_) "premier_age_plage" else if (q_avant == 0) "q_avant_nul" else "produite"
    # Observations.
    sm <- sommes_zone_fermee(exposition, cle_expo, segs[s], ages_z)
    o <- observations_zone_fermee(cles, af[c("age", "qx", "etat")], sm, niveau, ponderee)
    obs_a_l[[s]] <- o$ages
    obs_g_l[[s]] <- o$groupes
    if (ponderee) {
      o <- observations_zone_fermee_ponderees(cles, af[c("age", "qx", "etat")], exposition[cle_expo == segs[s], ], niveau)
      obs_ap_l[[s]] <- o$ages
      obs_gp_l[[s]] <- o$groupes
    }
    # Au-delà de omega.
    au_dela <- which(cle_expo == segs[s] & exposition$age > om[s])
    expo_col <- if (avec_centrale) "exposition_centrale" else if ("exposition_initiale" %in% names(exposition))
      "exposition_initiale"
    sg <- cles
    sg$methode <- methode
    sg$age_raccordement <- xr[s]; sg$age_fin_table <- om[s]; sg$provenance_age_fin_table <- prov[s]
    sg$age_min_ajustement <- xs[s]; sg$age_max_ajustement <- xm[s]
    if (methode == "denuit_goderniaux") {
      sg$ages_ajustement <- as.integer(a$ages)
      sg$c_estime <- a$c; sg$r2_centre <- a$r2_centre; sg$etat_r2 <- a$etat_r2
    } else if (methode == "kannisto_k1") {
      sg$ages_ajustement <- as.integer(a$ages)
      sg$ln_b_estime <- a$ln_b; sg$c_estime <- a$c
      sg$survie_loi_fin_sur_raccordement <- survie_kannisto_controlee(a$ln_b, a$c, xr[s], om[s], valeurs_seg[[s]], methode)
    } else if (ck_m) {
      # Procédure de type Coale-Kisker (#433 ; spécification, § 4).
      neg <- ages_pente_negative_coale_kisker(a)
      sg$age_terminal <- as.integer(a$age_terminal); sg$force_terminale <- a$force_terminale
      sg$provenance_force_terminale <- provenance_force_terminale[j][s]
      sg$age_debut_fenetre_pente <- as.integer(a$age_debut); sg$age_fin_fenetre_pente <- as.integer(a$age_fin)
      sg$centre_fenetre_pente <- a$centre
      sg$force_ancrage <- a$force_ancrage
      sg$force_debut_fenetre_pente <- a$force_debut; sg$force_fin_fenetre_pente <- a$force_fin
      sg$pente_pivot <- a$pente; sg$courbure <- a$courbure
      sg$ages_pente_negative <- length(neg)
      if (length(neg))
        avert <- avertir(avert, "fermeture", "coale_kisker_pente_negative",
                         formuler(paste("Fermeture (proc\u00e9dure de type Coale-Kisker), segment %s : k_x < 0 \u00e0 %d \u00e2ge(s)",
                                        "de [x_p, x_T], de %d \u00e0 %d ans ; force d\u00e9croissante avec l'\u00e2ge dans la zone",
                                        "ferm\u00e9e ; aucun refus."),
                                  libelle_segment_fermeture(valeurs_seg[[s]]), length(neg), min(neg), max(neg)),
                         length(neg))
    } else {
      e <- a$sp
      rk <- restitutions_kannisto_k2(e$ages, e$D, e$E, a$centre, a$a, a$c, a$ln_b, inverse_cholesky(a$ajustement$I), z)
      aj <- cles[rep(1L, length(e$ages)), , drop = FALSE]
      rownames(aj) <- NULL
      aj_l[[s]] <- cbind(aj, rk$ages)
      pos <- e$E > 0
      sg$ages_ajustement <- as.integer(sum(pos)); sg$ages_exposition_nulle <- as.integer(sum(!pos))
      sg$evenements_ajustement <- denombrement_entier(sum(e$D), "fermeture", "evenements_ajustement")
      sg$exposition_ajustement <- sum(e$E)
      sg$ln_b_estime <- a$ln_b; sg$c_estime <- a$c
      for (n in names(rk$theta)) sg[[n]] <- rk$theta[[n]]
      sg$degres_liberte <- as.integer(sum(pos)) - 2L
      sg$iterations <- a$ajustement$iterations
      sg$origine_depart <- a$depart$origine
      sg$depart_ln_b <- a$depart$a - a$depart$c * a$centre; sg$depart_c <- a$depart$c
      sg$survie_loi_fin_sur_raccordement <- survie_kannisto_controlee(a$ln_b, a$c, xr[s], om[s], valeurs_seg[[s]], methode)
    }
    sg$q_raccordement <- q_z[1L]; sg$q_avant_raccordement <- q_avant; sg$discontinuite <- if (identical(etat_disc, "produite")) q_z[1L] / q_avant else NA_real_
    sg$etat_discontinuite <- etat_disc
    sg$evenements_au_dela_fin_table <- denombrement_entier(sum(as.numeric(exposition$evenements[au_dela])), "fermeture",
                                                           "evenements_au_dela_fin_table")
    sg$exposition_au_dela_fin_table <- if (is.null(expo_col)) NA_real_ else sum(exposition[[expo_col]][au_dela])
    seg_l[[s]] <- sg
  }
  empiler <- function(l) { d <- do.call(rbind, l); rownames(d) <- NULL; d }
  segments_df <- empiler(seg_l)
  ages_fermes <- empiler(fer_l)
  remplacement <- empiler(rem_l)
  # Sensibilité (#432), en lecture seule après la fermeture principale.
  avec_variante <- !identical(variante_methode, VARIANTE_METHODE_AUCUNE)
  cles_seg <- construite[premieres, segmentation, drop = FALSE]
  rownames(cles_seg) <- NULL
  vck_m <- identical(variante_methode, "coale_kisker")
  vck <- if (vck_m) list(age_terminal = as.integer(variante_age_terminal[j]), force_terminale = variante_force_terminale[j],
                         decalage_debut = as.integer(variante_decalage_debut_fenetre_pente[j]),
                         decalage_fin = as.integer(variante_decalage_fin_fenetre_pente[j]))
  sens <- sensibilite_fermeture(construite, lignes_seg, valeurs_seg, segs, cles_seg, methode, ajust, xr, om, xs, xm,
                                lapply(fer_l, `[[`, "qx"), ages_sensibilite, taux_techniques, convention_paiement,
                                variantes_age_fin_table, variante_methode,
                                if (avec_variante) as.integer(variante_age_raccordement[j]),
                                if (avec_variante) as.integer(variante_age_fin_table[j]),
                                if (avec_variante) { if (vck_m) rep(NA_integer_, length(segs))
                                                     else as.integer(variante_age_min_ajustement[j]) },
                                if (avec_variante) { if (vck_m) rep(NA_integer_, length(segs))
                                                     else as.integer(variante_age_max_ajustement[j]) },
                                exposition, cle_expo, vck)
  kannisto <- methode %in% METHODES_KANNISTO
  # Échos des paramètres déclarés, dans l'ordre du catalogue (paramètres
  # propres à la méthode, puis à la variante de méthode, selon leur méthode).
  parametres <- list(methode = methode, niveau = niveau, cle_sexe = cle_sexe, cle_segment = cle_segment,
                     age_raccordement = age_raccordement, age_fin_table = age_fin_table,
                     provenance_age_fin_table = provenance_age_fin_table)
  parametres <- c(parametres,
                  if (ck_m) list(age_terminal = age_terminal, force_terminale = force_terminale,
                                 provenance_force_terminale = provenance_force_terminale,
                                 decalage_debut_fenetre_pente = decalage_debut_fenetre_pente,
                                 decalage_fin_fenetre_pente = decalage_fin_fenetre_pente)
                  else list(age_min_ajustement = age_min_ajustement, age_max_ajustement = age_max_ajustement),
                  list(ages_sensibilite = ages_sensibilite, taux_techniques = taux_techniques,
                       convention_paiement = convention_paiement, variantes_age_fin_table = variantes_age_fin_table,
                       variante_methode = variante_methode))
  if (avec_variante)
    parametres <- c(parametres, list(variante_age_raccordement = variante_age_raccordement,
                                     variante_age_fin_table = variante_age_fin_table),
                    if (vck_m) list(variante_age_terminal = variante_age_terminal,
                                    variante_force_terminale = variante_force_terminale,
                                    variante_decalage_debut_fenetre_pente = variante_decalage_debut_fenetre_pente,
                                    variante_decalage_fin_fenetre_pente = variante_decalage_fin_fenetre_pente)
                    else list(variante_age_min_ajustement = variante_age_min_ajustement,
                              variante_age_max_ajustement = variante_age_max_ajustement))
  parametres <- c(parametres, list(
    plage_table_construite = plage_ages,
    forme = texte_moteur(if (kannisto) FORME_KANNISTO else if (ck_m) FORME_COALE_KISKER else FORME_DENUIT_GODERNIAUX),
    reference_methode = texte_moteur(if (kannisto) REFERENCE_METHODE_KANNISTO
                                     else if (ck_m) REFERENCE_METHODE_COALE_KISKER
                                     else REFERENCE_METHODE_DENUIT_GODERNIAUX),
    ecarts = texte_moteur(if (kannisto) ECARTS_KANNISTO else if (ck_m) ECARTS_COALE_KISKER else ECARTS_DENUIT_GODERNIAUX),
    statuts = texte_moteur(rbind(switch(methode, denuit_goderniaux = STATUTS_FERMETURE,
                                        kannisto_k2 = STATUTS_KANNISTO_K2, kannisto_k1 = STATUTS_KANNISTO_K1,
                                        coale_kisker = STATUTS_COALE_KISKER),
                                 STATUTS_SENSIBILITE_FERMETURE))))
  if (ponderee) parametres$statuts <- statuts_fermeture_ponderes(parametres$statuts, methode, recette$montants_par_tete)
  if (methode == "kannisto_k2") parametres$algorithme <- texte_moteur(ALGORITHME_KANNISTO_K2)
  resultat <- list(segments = segments_df)
  if (methode == "kannisto_k2") resultat$ajustement_ages <- empiler(aj_l)
  resultat <- c(resultat, list(ages_fermes = ages_fermes, remplacement = remplacement,
                               observations_ages = empiler(obs_a_l), observations_groupes = empiler(obs_g_l)),
                if (ponderee) list(observations_ages_ponderees = empiler(obs_ap_l),
                                   observations_groupes_ponderees = empiler(obs_gp_l)),
                list(sensibilite_variantes = sens$variantes, sensibilite = sens$sensibilite))
  list(parametres = parametres, resultat = resultat,
       diagnostics = list(segments_fermes = length(segs), ages_remplaces = sum(ages_fermes$etat == "remplacee"),
                          ages_extrapoles = sum(ages_fermes$etat == "extrapolee"),
                          ages_ajustement = if (ck_m) 0L else sum(segments_df$ages_ajustement),
                          variantes = nrow(sens$variantes), lignes_sensibilite = nrow(sens$sensibilite)),
       avertissements = avert)
}

# --- table unique, voie A (#450 ; ADR 0022, points 1 à 5, 13 et 15 ;
# spécification d'actuary-approfondi, commentaire 7405257799 de #450, § 2,
# § 4, § 5 et § 9 ; E2.10, E2.27) ------------------------------------------------

# Valeurs du gouvernant `voie` de l'étape table_unique (ADR 0022, point 2.1,
# M801) : voie A, combinaison des tables finales par sexe en q_x ou en l_x,
# voie et grandeur déclarées par une seule valeur ; voie B
# (population_regroupee, #491), estimation sur la population regroupée,
# structure par sexe restituée (points 5.2 et 5.3). Hors de ce domaine, la
# voie est refusée (voie_table_unique_invalide), jamais devinée. Les noms des
# voies ne sont écrits que dans ce module (point 6.4).
VOIES_TABLE_UNIQUE <- c("combinaison_qx", "combinaison_lx", "population_regroupee")
# Voie et grandeur restituées séparément dans etapes/table_unique/parametres
# (point 2.1) ; la grandeur n'existe que sous la combinaison (voies de
# GRANDEUR_TABLE_UNIQUE), la voie B n'en a pas.
VOIE_RESTITUEE_TABLE_UNIQUE <- c(combinaison_qx = "combinaison", combinaison_lx = "combinaison",
                                 population_regroupee = "population_regroupee")
GRANDEUR_TABLE_UNIQUE <- c(combinaison_qx = "qx", combinaison_lx = "lx")
# Règle d'arrondi des l^U sous combinaison_lx (Q5 (a), M781) : aucun, ou
# unite (demi vers le haut, floor(l + 0,5) ; round() n'est pas employé).
ARRONDIS_TABLE_UNIQUE <- c("aucun", "unite")
# Borne de l'arrondi demi vers le haut exact en double (avis d'actuary, Q1) :
# sous unite, L0 entier et inférieur à 2^52 au plan, L0 m inférieur à 2^52 à
# l'exécution.
BORNE_ARRONDI_TABLE_UNIQUE <- 2^52
# Règle nommée de la table unique (une par voie et par arrondi), clé des
# textes de `sorties` (ADR 0022, point 4.4, texte (h5)).
REGLES_TABLE_UNIQUE <- c("combinaison_qx", "combinaison_lx_aucun", "combinaison_lx_unite")

# Effet de structure A^U / A^S (#485 ; ADR 0024, points 7, 9.1, 11 et 16 ;
# M918, M924 ; spécification d'actuary-approfondi, commentaire 7625843914 de
# #485 ; spécification de #450, commentaire 7405257799, § 7.2 ; lecture de
# regulatory-approfondi, 7625844362). Valeurs du gouvernant effet_structure
# (point 7.2), vecteur nommé par sa valeur, lu par le nom : aucune (valeur
# explicite, non un défaut) ou structure_declaree (structure par sexe
# déclarée) ; sous la population regroupée, seule aucune est admise.
EFFETS_STRUCTURE <- c(aucune = "aucune", structure_declaree = "structure_declaree")
# Conventions de paiement de effet_structure_valeur (point 7.2 ; M924) : les
# deux conventions discrètes de facteur_rente() ; continu est refusé
# (effet_structure_convention_continue).
CONVENTIONS_PAIEMENT_EFFET_STRUCTURE <- c("a_echoir", "echu")
# États d'un âge de effet_structure_attendus_ages, dans l'ordre de priorité :
# age_hors_table (âge absent de la table unique ou de l'une des tables finales
# par sexe) ; q_un (q = 1 dans l'une des trois : intensité infinie, âge exclu,
# spécification de #450, § 7.2) ; exposition_centrale_absente (table
# d'exposition sans exposition centrale : aucun attendu calculé, aucun
# attendu binomial substitué) ; attendus_nuls (A^S = 0 à l'âge : rapport non
# défini) ; produite. Les deux premiers sont les âges exclus.
ETATS_EFFET_STRUCTURE_AGE <- c(age_hors_table = "age_hors_table", q_un = "q_un",
                               exposition_centrale_absente = "exposition_centrale_absente",
                               attendus_nuls = "attendus_nuls", produite = "produite")
# États de effet_structure_attendus (une ligne par table unique) :
# exposition_centrale_absente ; attendus_nuls (A^S = 0 sur les âges retenus,
# aucun âge retenu compris) ; produite.
ETATS_EFFET_STRUCTURE <- ETATS_EFFET_STRUCTURE_AGE[c("exposition_centrale_absente", "attendus_nuls", "produite")]
# Clés naturelles (point 9.1 ; leçon F1 de B58) : colonnes ajoutées aux
# colonnes de x$table$cles sous la combinaison (transition et clés de
# segmentation hors sexe ; correction 8 d'actuary-approfondi) pour chacun des
# quatre éléments ; clé de la structure déclarée du plan
# (structure_cle_segment si segment est dans la segmentation, structure_age).
# Lues par cle_naturelle_effet_structure(), le contrôle du plan et les tests
# d'unicité.
CLES_NATURELLES_EFFET_STRUCTURE <- list(effet_structure_attendus = character(0), effet_structure_attendus_ages = "age",
                                        effet_structure_valeur = "taux", effet_structure_valeur_ages = c("age", "taux"))
CLE_STRUCTURE_DECLAREE <- c("structure_cle_segment", "structure_age")

# Clé naturelle de l'élément `element` (nom de
# CLES_NATURELLES_EFFET_STRUCTURE) sous les clés `cles` de la table unique
# (x$table$cles). Rend un vecteur de noms de colonnes.
cle_naturelle_effet_structure <- function(element, cles) c(cles, CLES_NATURELLES_EFFET_STRUCTURE[[element]])

# Sorties de la table unique (ADR 0022, point 4.4 ; textes (h5) d'actuary,
# point 15.3, à viser) : mêmes sorties, natures, pas et règles de passage que
# SORTIES_TABLE_FINALE ; domaine et statut propres, un jeu par règle ;
# « table unique construite par l'outil », jamais « table unique » seul (A2
# de regulatory). Aucune troisième ligne : intensite_analytique est NULL
# sous la table unique, même sous Kannisto (spécification, § 2.5).
SORTIES_TABLE_UNIQUE <- local({
  domaine <- paste("\u00e2ges entiers de la table unique construite par l'outil, du premier \u00e2ge des tables finales par",
                   "sexe au plus grand \u03c9, ou au dernier \u00e2ge de la plage de la table construite sans fermeture")
  commun <- paste("transformation d\u00e9terministe des tables finales par sexe ; la pond\u00e9ration est une convention",
                  "d\u00e9clar\u00e9e (etapes/table_unique/parametres), sans propri\u00e9t\u00e9 d'estimateur ; statut statistique",
                  "h\u00e9rit\u00e9 des tables finales par sexe qui contribuent \u00e0 l'\u00e2ge \u2014 \u00e0 cet \u00e2ge sous combinaison_qx, aux",
                  "\u00e2ges compris entre x0 et x sous combinaison_lx (par la part implicite \u03c0_x) \u2014 : statut de la table",
                  "construite aux \u00e2ges `estimee`, de la m\u00e9thode de fermeture aux \u00e2ges `remplacee` et `extrapolee`,",
                  "convention q_\u03c9 = 1 sans statut statistique en fin de table ; sous combinaison_lx \u00e0 \u03c9 distincts, au",
                  "plus petit \u03c9, q^U contient la part de la convention q_\u03c9 = 1 de ce sexe ; aucun intervalle",
                  "calcul\u00e9 par l'\u00e9tape table_unique")
  statut_qx <- c(
    combinaison_qx = paste(
      "table unique construite par l'outil, combinaison en q_x des tables finales par sexe : q^U_x = w q^H_x + (1 \u2212",
      "w) q^F_x, w poids d\u00e9clar\u00e9 des hommes, constant en \u00e2ge, calcul\u00e9 q^F_x + w (q^H_x \u2212 q^F_x), \u00e9criture qui rend",
      "q exactement quand les deux tables sont \u00e9gales et 1 quand elles valent 1 ; formule exacte, valeur en double",
      "(approximation num\u00e9rique : quelques unit\u00e9s de dernier rang quand q^H et q^F sont du m\u00eame ordre, davantage",
      "par compensation quand w est proche de 1 et q^H tr\u00e8s inf\u00e9rieur \u00e0 q^F) ;", commun),
    combinaison_lx_aucun = paste(
      "table unique construite par l'outil, combinaison en l_x des tables finales par sexe, sans arrondi : l^U_x = L0",
      "[w l^H_x / l^H_{x0} + (1 \u2212 w) l^F_x / l^F_{x0}], q^U_x = 1 \u2212 l^U_{x+1} / l^U_x, calcul\u00e9 sur les l normalis\u00e9s",
      "(L0 = 1) : l'effectif de d\u00e9part L0 est exactement sans effet sur q^U ; identit\u00e9 exacte (alg\u00e8bre) q^U_x =",
      "\u03c0_x q^H_x + (1 \u2212 \u03c0_x) q^F_x, \u03c0_x part implicite des hommes parmi les survivants (\u03c0_{x0} = w) ; formule",
      "exacte, valeur en double (approximation num\u00e9rique dont l'erreur relative cro\u00eet comme l'inverse de q^U, par",
      "compensation dans 1 \u2212 l_{x+1} / l_x : de l'ordre de 1e-13 aux taux de 1e-3) ;", commun),
    combinaison_lx_unite = paste(
      "table unique construite par l'outil, combinaison en l_x des tables finales par sexe, arrondi d\u00e9clar\u00e9 \u00e0",
      "l'unit\u00e9 : l^U_x = floor(L0 [w l^H_x / l^H_{x0} + (1 \u2212 w) l^F_x / l^F_{x0}] + 0,5), q^U_x = 1 \u2212 l^U_{x+1} /",
      "l^U_x tir\u00e9 des l^U arrondis ; approximation par l'arrondi d\u00e9clar\u00e9, qui n'est plus l'image exacte de la",
      "r\u00e8gle sans arrondi (\u00e9cart restitu\u00e9 dans etapes/table_unique/resultat) ;", commun))
  # Cas admis par le code (avis d'actuary, B1, après Q2) : sans fermeture,
  # q^U = 1 sous combinaison_lx seulement au dernier âge, quand aucun des deux
  # sexes ne survit au-delà (l^U nul avant le dernier âge : refus
  # lx_unique_nul_avant_fin ; q^U arrondi à 1 en double avant le dernier âge :
  # refus qx_unique_un_avant_fin, #646 ; arrondi à l'unité qui pose q = 1 :
  # refus arrondi_lx_nul_avant_fin).
  statut_intensite <- paste(
    "h\u00e9rite du statut de q^U \u00e2ge par \u00e2ge, erreur num\u00e9rique comprise (\u2212log1p(\u2212q) conserve l'erreur relative de q",
    "aux petits taux) ; +\u221e l\u00e0 o\u00f9 q^U vaut 1 : au plus grand \u03c9 (convention q_\u03c9 = 1) ; sans fermeture, sous",
    "combinaison_qx, aussi \u00e0 un \u00e2ge o\u00f9 les deux tables par sexe valent 1, et sous combinaison_lx au dernier \u00e2ge",
    "de la table seulement, quand aucun des deux sexes ne survit au-del\u00e0 (q^U = 1 avant le dernier \u00e2ge est",
    "refus\u00e9)")
  sapply(REGLES_TABLE_UNIQUE, function(r) {
    s <- SORTIES_TABLE_FINALE
    s$domaine <- c(domaine, paste(domaine, "; force constante sur chaque \u00e2ge [x, x + 1)"))
    s$statut <- c(statut_qx[[r]], statut_intensite)
    s
  }, simplify = FALSE)
})

# Statuts (E2.20) des grandeurs de l'étape table_unique (spécification, § 4 ;
# ADR 0022, point 5.1 ; textes de l'avis d'actuary, B2) : grandeur, statut ;
# toujours toutes les lignes.
STATUTS_TABLE_UNIQUE <- local({
  l <- list(
    c("qx", paste("q^U : statut de la sortie qx de la table finale (table/sorties) ; la pond\u00e9ration est une",
                  "convention d\u00e9clar\u00e9e, sans propri\u00e9t\u00e9 d'estimateur")),
    c("part_hommes", paste("\u03c0_x, part implicite des hommes : sous combinaison_qx, \u00e9gale \u00e0 w \u00e0 chaque \u00e2ge ; sous",
                           "combinaison_lx, \u03c0_x = w (l^H_x / l^H_{x0}) / [w l^H_x / l^H_{x0} + (1 \u2212 w) l^F_x / l^F_{x0}],",
                           "l normalis\u00e9s non arrondis ; formule exacte (alg\u00e8bre) ; \u00e9gale \u00e0 w exactement sous",
                           "combinaison_qx ; valeur en double sous combinaison_lx (approximation num\u00e9rique)")),
    c("lx", paste("sous combinaison_lx : lx_avant_arrondi = L0 [w l^H_x / l^H_{x0} + (1 \u2212 w) l^F_x / l^F_{x0}], les l",
                  "de chaque sexe tir\u00e9s de ses q_x par produit des (1 \u2212 q), normalis\u00e9s \u00e0 1 en x0 (valeurs en double,",
                  "non arrondies) ; lx = floor(lx_avant_arrondi + 0,5) sous arrondi = unite, lx = lx_avant_arrondi",
                  "sous arrondi = aucun ; qx_sans_arrondi : q^U tir\u00e9 des l normalis\u00e9s non arrondis")),
    c("arrondi", paste("sous arrondi = unite : ages_qx_nul_arrondi, nombre d'\u00e2ges o\u00f9 l'arrondi rend q^U = 0 alors que",
                       "q^U sans arrondi est positif ; ecart_relatif_max_arrondi, maximum de |q^U \u2212 q^U sans arrondi| /",
                       "q^U sans arrondi sur les \u00e2ges o\u00f9 ce dernier est positif ; d\u00e9compte exact et \u00e9cart en double,",
                       "descriptifs, sans seuil ; 0 sous arrondi = aucun, NA si aucun \u00e2ge n'a q^U sans arrondi",
                       "positif ; absents sous combinaison_qx")),
    c("etat", paste("\u00e9tat de chaque \u00e2ge de la table unique construite par l'outil : fin_de_table au plus",
                    "grand \u03c9 ; sinon l'\u00e9tat le plus",
                    "\u00e9loign\u00e9 de l'observation (estimee < remplacee < extrapolee) parmi les sexes qui contribuent \u00e0",
                    "l'\u00e2ge (les deux sous combinaison_qx ; ceux dont l normalis\u00e9 est positif \u00e0 l'\u00e2ge sous",
                    "combinaison_lx), un sexe \u00e0 son propre \u03c9, en de\u00e7\u00e0 du plus grand, comptant comme extrapolee ;",
                    "estimee : la valeur ne d\u00e9pend que de valeurs \u00e0 l'\u00e9tat estimee des tables finales par sexe (sous",
                    "combinaison_lx, aux \u00e2ges compris entre x0 et x, en de\u00e7\u00e0 de x0 compris) ; r\u00e9sultat exact")),
    c("tables_par_sexe", paste("tables finales par sexe : table finale que rendrait le m\u00eame plan sans l'\u00e9tape",
                               "table_unique, recopi\u00e9e (cl\u00e9s, \u00e2ge, qx, \u00e9tat, \u00e9tat du producteur) ; source de la",
                               "combinaison ; recopie exacte (identical())")),
    c("part_observee", paste("part observ\u00e9e des hommes par \u00e2ge, aux \u00e2ges de la table unique construite par",
                             "l'outil : d\u00e9comptes exacts des",
                             "\u00e9v\u00e9nements (entiers) et exposition en flottant, somm\u00e9s sur les ann\u00e9es sous une table par",
                             "ann\u00e9e ; parts = quotient en double de ces sommes ; NA sous l'\u00e9tat denominateur_nul (total",
                             "nul \u00e0 l'\u00e2ge) ; restitu\u00e9e \u00e0 c\u00f4t\u00e9 de w et de \u03c0_x : le moteur ne calcule jamais w \u00e0 partir",
                             "des donn\u00e9es (ADR 0005, point 4)")),
    # Effet de structure (#485 ; ADR 0024, points 7.4 et 16 ; textes visés par
    # actuary à la reprise de #485).
    c("effet_structure_attendus", paste(
      "effet de structure sur le portefeuille observ\u00e9, mesur\u00e9 avant marge, tables fix\u00e9es : D, d\u00e9c\u00e8s",
      "observ\u00e9s aux \u00e2ges retenus (d\u00e9compte exact ; ceux des \u00e2ges exclus restitu\u00e9s \u00e0 part,",
      "evenements_ages_exclus) ; A^U = \u03a3 E^c_{s,x} m^U_x et A^S = \u03a3 E^c_{s,x} m^s_x, attendus sur",
      "l'exposition centrale de chaque cellule de la table d'exposition sous la table unique construite par",
      "l'outil et sous la",
      "table finale de son sexe, m = \u2212log1p(\u2212q) (force constante sur l'\u00e2ge entier), somm\u00e9s en double",
      "(approximation num\u00e9rique) ; rapport A^U / A^S, global et par \u00e2ge, NA sous attendus_nuls (global :",
      "aussi quand aucun \u00e2ge n'est retenu) ; \u00e2ges exclus : \u00e2ge absent de la table unique construite par",
      "l'outil ou de l'une des",
      "tables finales par sexe (age_hors_table), ou q = 1 dans l'une d'elles, quel que soit le sexe",
      "expos\u00e9 (q_un) ; sans exposition centrale, aucun attendu calcul\u00e9 (exposition_centrale_absente),",
      "aucun attendu binomial substitu\u00e9 ; le poids w de la combinaison est une convention de",
      "l'utilisateur ; A^U et A^S portent sur des tables estim\u00e9es et ne sont pas des attendus sous la loi",
      "vraie : le rapport n'est pas un test d'ajustement ; calcul d\u00e9terministe, sans intervalle ni",
      "verdict")),
    c("effet_structure_valeur", paste(
      "rapport des valeurs actuelles sous une structure par sexe d\u00e9clar\u00e9e, mesur\u00e9 avant marge, tables",
      "fix\u00e9es : R_x = \u00e4^U_x / (s_x \u00e4^H_x + (1 \u2212 s_x) \u00e4^F_x), s_x = N^H_x / (N^H_x + N^F_x), N effectifs",
      "d\u00e9clar\u00e9s ; global G = \u03a3 (N^H_x + N^F_x) \u00e4^U_x / \u03a3 (N^H_x \u00e4^H_x + N^F_x \u00e4^F_x), rapport des sommes",
      "sur les \u00e2ges d\u00e9clar\u00e9s ; facteurs de rente viag\u00e8re (facteur_rente(), convention a_echoir ou echu)",
      "sur la table unique construite par l'outil et sur les tables finales par sexe, NA l\u00e0 o\u00f9 le",
      "d\u00e9nominateur est nul ; sous",
      "combinaison_lx sans arrondi (arrondi = aucun), R_x = 1 et G = 1 exactement (alg\u00e8bre) quand s_x =",
      "\u03c0_x \u00e0 chaque \u00e2ge d\u00e9clar\u00e9, valeur en double (approximation num\u00e9rique) ; sous l'arrondi \u00e0 l'unit\u00e9,",
      "q^U est lu sur les l^U arrondis et \u03c0_x sur les l non arrondis : l'\u00e9cart \u00e0 1 quand s_x = \u03c0_x mesure",
      "alors l'arrondi ; sous combinaison_qx, la table unique construite par l'outil n'est pas le m\u00e9lange",
      "des survies par sexe",
      "et \u03c0_x vaut w \u00e0 tout \u00e2ge : R_x s'\u00e9carte de 1 m\u00eame quand s_x = w, et m\u00eale l'effet de la r\u00e8gle de",
      "combinaison \u00e0 celui de la structure d\u00e9clar\u00e9e ; sur une table non ferm\u00e9e, facteurs calcul\u00e9s sous la",
      "convention R1 (aucun paiement au-del\u00e0 de l'\u00e2ge qui suit le dernier \u00e2ge de la table) : rentes",
      "temporaires jusqu'\u00e0 cet \u00e2ge, non viag\u00e8res, survie au dernier \u00e2ge restitu\u00e9e par table",
      "(survie_derniere_unique, survie_derniere_hommes, survie_derniere_femmes ; 0 pour une table ferm\u00e9e)",
      "; les trois tables s'arr\u00eatant alors au m\u00eame \u00e2ge, l'identit\u00e9 R_x = 1 quand s_x = \u03c0_x tient aussi",
      "pour ces rentes tronqu\u00e9es ; structure d\u00e9clar\u00e9e et pond\u00e9ration : conventions de l'utilisateur ;",
      "calcul d\u00e9terministe, sans intervalle ni verdict ; NULL sous effet_structure = aucune")),
    c("intervalle", "l'\u00e9tape table_unique ne calcule aucun intervalle"))
  data.frame(grandeur = vapply(l, `[`, "", 1L), statut = vapply(l, `[`, "", 2L), stringsAsFactors = FALSE)
})

# États de la part observée (dénominateur nul : part NA sous cet état) ; ils
# valent aussi pour les parts de la structure par sexe de la voie B.
ETATS_PART_OBSERVEE <- c("produite", "denominateur_nul")

# Voie B (#491 ; ADR 0022, points 5.2 et 5.3 ; QM2 (b), M782 ; réponse (g)
# d'actuary, M809 ; spécification, § 3) : état de la structure par sexe,
# restituée si et seulement si le rôle sexe est déclaré.
ETATS_STRUCTURE_SEXE <- c("mesuree", "structure_sexe_non_mesurable")

# États du diagnostic de l'informativité de l'absence du sexe ((E-2), #484 ;
# ADR 0022, point 6.4 ; structure_par_sexe()) : rapport O/A et bornes
# produits ; ni événement ni exposition centrale des lignes sans sexe ;
# aucune cellule des lignes sans sexe avec exposition centrale des lignes
# renseignées (comparateur absent, reprise de #484) ; attendus nuls (rapport
# non défini) ; table d'exposition sans exposition
# centrale (attendus non calculés, aucun attendu binomial substitué).
ETATS_INFORMATIVITE_SEXE <- c("produite", "aucune_ligne_non_renseignee", "comparateur_absent", "attendus_nuls",
                              "exposition_centrale_absente")

# Statuts (E2.20) des grandeurs de l'étape table_unique sous la voie B
# (spécification, § 3 et § 4 ; ADR 0022, points 5.2 et 6.4, statut de la
# réponse (g) et de (E-2) ; textes visés par actuary, ceux de #484 à viser) :
# grandeur, statut ; toujours toutes les lignes.
STATUTS_TABLE_UNIQUE_REGROUPEE <- local({
  l <- list(
    c("table", paste("table finale (x$table) estim\u00e9e sur la population regroup\u00e9e par les \u00e9tapes du plan, sans",
                     "pond\u00e9ration d\u00e9clar\u00e9e : l'\u00e9tape table_unique n'en modifie aucune valeur ; les lignes sans",
                     "sexe y sont gard\u00e9es (motif sexe_manquant non \u00e9valu\u00e9 sous la voie B) ; sous les recettes en",
                     "lignes, elle est la m\u00eame avec ou sans le r\u00f4le sexe quand chaque sexe pr\u00e9sent vaut H ou F et est le",
                     "m\u00eame sur toutes les lignes conserv\u00e9es d'une t\u00eate ou d'une unit\u00e9 (sous le r\u00f4le sexe,",
                     "sexe_hors_modalites, tete_sexe_incoherent et unite_sexe_incoherent restent \u00e9valu\u00e9s ; sous les",
                     "agr\u00e9gats, les cellules sont distinctes par sexe) ; \u00e0 r\u00f4les identiques, elle est identique \u00e0 la",
                     "table du m\u00eame plan sans l'\u00e9tape tant qu'aucune ligne n'est sans sexe (sans l'\u00e9tape, sous le r\u00f4le",
                     "sexe, une telle ligne est refus\u00e9e ou exclue) ; sur une m\u00eame cellule, l'estimateur D / E^c",
                     "regroup\u00e9 vaut s^H_x m^H_x + s^F_x m^F_x + s^NR_x m^NR_x, s^H_x, s^F_x et s^NR_x parts des hommes,",
                     "des femmes et des lignes sans sexe dans l'exposition centrale de la cellule, un groupe sans exposition",
                     "n'y contribuant pas (identit\u00e9 exacte, alg\u00e8bre ; de m\u00eame pour D / E^i avec l'exposition",
                     "initiale) : la table embarque la structure par sexe du portefeuille observ\u00e9, pond\u00e9ration",
                     "implicite par l'exposition, variable avec l'\u00e2ge et la p\u00e9riode ; aucune identit\u00e9 de ce type n'est",
                     "affirm\u00e9e apr\u00e8s lissage ni pour Kaplan-Meier")),
    c("etat_structure_sexe", paste("mesuree : r\u00f4le sexe d\u00e9clar\u00e9, structure par sexe restitu\u00e9e ;",
                                   "structure_sexe_non_mesurable : r\u00f4le sexe non d\u00e9clar\u00e9, aucun d\u00e9compte par sexe")),
    c("structure_sexe", paste("structure par sexe de l'exposition et des \u00e9v\u00e9nements au grain de la table d'exposition du",
                              "plan (cl\u00e9s de la segmentation, ann\u00e9e sous une table par ann\u00e9e, \u00e2ge), tir\u00e9e d'une table",
                              "d'exposition par sexe que l'\u00e9tape calcule sur les observations transmises, sans modifier",
                              "celle du plan ; trois groupes : hommes, femmes et sexe non renseign\u00e9 (suffixe _non_renseigne :",
                              "lignes sans sexe gard\u00e9es sous la voie B ; libell\u00e9 de restitution, pas une modalit\u00e9 des",
                              "donn\u00e9es ; le sexe d'une t\u00eate ou d'une unit\u00e9 est la seule modalit\u00e9 valide de ses lignes",
                              "conserv\u00e9es, non renseign\u00e9 sans modalit\u00e9 valide) ; \u00e9v\u00e9nements par groupe : d\u00e9comptes exacts (entiers) ;",
                              "exposition par groupe : calcul en flottant ; chaque groupe est calcul\u00e9 directement, jamais par",
                              "diff\u00e9rence avec un total ; total = somme des trois groupes restitu\u00e9s, \u00e9gal \u00e0 la table",
                              "d'exposition du plan exactement pour les \u00e9v\u00e9nements, \u00e0 l'erreur d'arrondi des sommes pr\u00e8s pour",
                              "l'exposition (ordre des sommes ; quelques unit\u00e9s de dernier rang mesur\u00e9es, sans borne",
                              "g\u00e9n\u00e9rale) ; exposition initiale restitu\u00e9e seulement quand la table d'exposition du plan la",
                              "porte ; part des hommes et part du groupe non renseign\u00e9 = quotients en double du groupe par le",
                              "total (hommes, femmes et non renseign\u00e9s) ; NA sous l'\u00e9tat denominateur_nul (total nul)")),
    c("structure_sexe_age", paste("sommes par \u00e2ge (et par segment) des groupes de structure_sexe, sur les ann\u00e9es sous",
                                  "une table par ann\u00e9e ; totaux et parts recalcul\u00e9s sur ces sommes ; m\u00eames statuts ; les",
                                  "parts du groupe non renseign\u00e9 dans les \u00e9v\u00e9nements et dans l'exposition sont le diagnostic",
                                  "par \u00e2ge de l'informativit\u00e9 de l'absence du sexe ; aucun verdict")),
    c("structure_sexe_globale", paste("sommes sur tous les \u00e2ges et toutes les ann\u00e9es (par segment) des groupes de",
                                      "structure_sexe ; totaux et parts recalcul\u00e9s sur ces sommes, parts brutes, non",
                                      "standardis\u00e9es sur l'\u00e2ge ; m\u00eames statuts")),
    c("informativite_sexe", paste("diagnostic de l'informativit\u00e9 de l'absence du sexe, par segment, standardis\u00e9 au grain",
                                  "de la table d'exposition du plan (\u00e2ge et, sous une table par ann\u00e9e, ann\u00e9e) : O =",
                                  "\u00e9v\u00e9nements des lignes sans sexe aux cellules o\u00f9 E^c_R > 0 (d\u00e9compte exact) ; A = somme sur",
                                  "ces cellules de E^c_NR m^, m^ = D_R / E^c_R taux de Poisson des lignes renseign\u00e9es (hommes et",
                                  "femmes) de la cellule, comparateur estim\u00e9, calcul en flottant ; une cellule o\u00f9 D_R = 0",
                                  "contribue 0 \u00e0 A ; cellules o\u00f9 E^c_R = 0 : \u00e9v\u00e9nements et exposition centrale des lignes",
                                  "sans sexe restitu\u00e9s \u00e0 part (hors_comparateur), hors de O et de A ; rapport O/A ; sous",
                                  "l'\u00e9tat exposition_centrale_absente, aucune cellule n'est class\u00e9e faute d'exposition",
                                  "centrale : O = \u00e9v\u00e9nements des lignes sans sexe somm\u00e9s sur toutes les cellules (d\u00e9compte",
                                  "exact), exposition centrale des lignes sans sexe, A, rapport, bornes et colonnes hors_comparateur",
                                  "\u00e0 NA ; aucun verdict")),
    c("informativite_sexe_bornes", paste("intervalle exact de Poisson de O/A au niveau d\u00e9clar\u00e9 (niveau) : exact sous O ~",
                                         "Poisson(theta A), A tenu pour fixe ; le comparateur est estim\u00e9 : la couverture n'est pas",
                                         "garantie ; qgamma, approximation num\u00e9rique ;", MENTION_INTERVALLE_FERMETURE)),
    c("etat_informativite", paste("produite ; aucune_ligne_non_renseignee (ni \u00e9v\u00e9nement ni exposition centrale des lignes",
                                  "sans sexe) ; comparateur_absent (aucune cellule des lignes sans sexe n'a d'exposition",
                                  "centrale des lignes renseign\u00e9es : O = A = 0, rapport et bornes non d\u00e9finis, \u00e9v\u00e9nements et",
                                  "exposition centrale des lignes sans sexe tous restitu\u00e9s hors_comparateur) ; attendus_nuls",
                                  "(comparateur pr\u00e9sent, A = 0 : rapport et bornes non d\u00e9finis) ; exposition_centrale_absente",
                                  "(table d'exposition sans exposition centrale : O restitu\u00e9, somm\u00e9 sur toutes les cellules ;",
                                  "attendus, rapport, bornes et colonnes hors_comparateur \u00e0 NA, aucun attendu binomial",
                                  "substitu\u00e9)")),
    c("niveau", paste("niveau d\u00e9clar\u00e9 de l'intervalle de informativite_sexe, restitu\u00e9 tel quel ; sans effet sans r\u00f4le",
                      "sexe (aucun diagnostic calcul\u00e9) ou quand aucun segment n'est \u00e0 l'\u00e9tat produite (aucun",
                      "intervalle calcul\u00e9)")),
    c("grandeur", "sans objet sous la voie B : aucune grandeur combin\u00e9e, parametres ne porte que la voie et le niveau"),
    c("intervalle", paste("l'\u00e9tape table_unique ne calcule aucun intervalle sur la table ; seul intervalle : celui du",
                          "rapport O/A de informativite_sexe")))
  data.frame(grandeur = vapply(l, `[`, "", 1L), statut = vapply(l, `[`, "", 2L), stringsAsFactors = FALSE)
})

# Prédicat unique de la voie B (ADR 0022, point 6.4 ; (E-3)) : TRUE si et
# seulement si l'étape table_unique est au plan sous population_regroupee.
#   etape : paramètres de l'étape table_unique du plan (validés), NULL si elle
#   est absente.
# Lu par l'orchestration, qui en passe la valeur à preparer_donnees() (texte
# de l'avertissement role_non_employe), et par l'export de la table finale
# (textes_export(), module rapport ; ADR 0025, point 1.2.1), sur l'étape
# table_unique du plan de la fiche : les noms des voies ne sont écrits que
# dans ce module.
voie_population_regroupee <- function(etape) is.list(etape) && identical(etape[["voie"]], "population_regroupee")

# Prédicat unique de la voie A (#577 ; ADR 0022, point 2.1 ; ADR 0025, point
# 1.2.1 et troisième annotation du 16/12/2026, (b)), jumeau de
# voie_population_regroupee() : TRUE si et seulement si l'étape table_unique
# est au plan sous une voie de combinaison (voies de GRANDEUR_TABLE_UNIQUE,
# combinaison_qx ou combinaison_lx), quelle que soit la pondération ; FALSE
# sous la voie B, sans étape (NULL) et pour toute valeur hors de ces voies.
#   etape : paramètres de l'étape table_unique du plan (validés), NULL si elle
#   est absente.
# Lu par l'export de la table finale (textes_export(), module rapport), sur
# l'étape table_unique du plan de la fiche : les noms des voies ne sont écrits
# que dans ce module.
voie_combinaison <- function(etape) {
  is.list(etape) && chaine_unique(etape[["voie"]]) && etape[["voie"]] %in% names(GRANDEUR_TABLE_UNIQUE)
}

# Libellé d'une table unique dans un message : « segment = « a » », ou
# « unique (sans segmentation) » sans segment (libelle_segment_fermeture()).
libelle_table_unique <- function(restantes, valeur) {
  libelle_segment_fermeture(if (length(restantes)) stats::setNames(valeur, restantes) else character(0))
}

# Voie de la table unique (gouvernant ; ADR 0022, points 2.1, 2.4 et 13,
# rubriques 2 et 3), contrôlée par valider_plan() avant
# controler_parametres_condition() : chaîne unique de VOIES_TABLE_UNIQUE
# (voie_table_unique_invalide) ; sous la combinaison, `sexe` dans la
# segmentation du plan (combinaison_sans_sexe) ; sous la population
# regroupée, `sexe` hors de la segmentation du plan (regroupee_avec_sexe ; le
# rôle sexe n'est pas exigé, QM2 (b), M782 : aucun refus
# regroupee_sans_role_sexe). Rend TRUE, invisible.
controler_voie_table_unique <- function(voie, segmentation) {
  if (!forme_exacte(voie, "character") || length(voie) != 1L || is.na(voie) || !(voie %in% VOIES_TABLE_UNIQUE))
    refuser("fermeture", "voie_table_unique_invalide",
            formuler(paste("Table unique : la voie (voie) doit \u00eatre une cha\u00eene unique, sans attribut, prise dans %s,",
                           "sans d\u00e9faut ; sous la combinaison, elle d\u00e9clare ensemble la voie et la grandeur",
                           "combin\u00e9e (combinaison des tables finales par sexe en q_x ou en l_x) ; population_regroupee :",
                           "estimation sur la population regroup\u00e9e, structure par sexe restitu\u00e9e si le r\u00f4le sexe est",
                           "d\u00e9clar\u00e9."),
                     liste_guillemets(VOIES_TABLE_UNIQUE)),
            list(voie = voie))
  if (!(voie %in% names(GRANDEUR_TABLE_UNIQUE))) {
    if ("sexe" %in% segmentation)
      refuser("fermeture", "regroupee_avec_sexe",
              formuler(paste("Table unique sous la voie \u00ab %s \u00bb : l'estimation porte sur la population regroup\u00e9e ;",
                             "la segmentation du plan ne doit pas employer le sexe (segmentation re\u00e7ue : %s) ; pour",
                             "combiner des tables par sexe, d\u00e9clarer la voie \u00ab combinaison_qx \u00bb ou",
                             "\u00ab combinaison_lx \u00bb."),
                       citer(voie), liste_guillemets(segmentation)),
              list(voie = voie, segmentation = segmentation))
    return(invisible(TRUE))
  }
  if (!("sexe" %in% segmentation))
    refuser("fermeture", "combinaison_sans_sexe",
            formuler(paste("Table unique sous la voie \u00ab %s \u00bb : la combinaison porte sur les tables finales par sexe ;",
                           "la segmentation du plan doit employer le sexe (segmentation re\u00e7ue : %s)."),
                     citer(voie), if (length(segmentation)) liste_guillemets(segmentation) else formuler("aucune")),
            list(voie = voie, segmentation = segmentation))
  invisible(TRUE)
}

# Gouvernant effet_structure de l'étape table_unique (#485 ; ADR 0024, point
# 7.2 et annotation du 12/12/2026, M928), contrôlé par valider_plan() après
# controler_voie_table_unique() (voie valide) et avant
# controler_parametres_condition() (contrôle croisé de domaine avant le
# contrôle de présence, ADR 0017, point 3.2, complément du 11/11/2026) :
# chaîne unique de EFFETS_STRUCTURE (effet_structure_invalide) ; sous la
# population regroupée, seule « aucune » (effet_structure_hors_combinaison :
# les tables finales par sexe n'y existent pas). Rend TRUE, invisible.
controler_effet_structure <- function(effet_structure, voie) {
  if (!forme_exacte(effet_structure, "character") || length(effet_structure) != 1L || is.na(effet_structure) ||
      !(effet_structure %in% EFFETS_STRUCTURE))
    refuser("fermeture", "effet_structure_invalide",
            formuler(paste("Table unique : l'effet de structure (effet_structure) doit \u00eatre une cha\u00eene unique, sans",
                           "attribut, prise dans %s, sans d\u00e9faut : aucune (valeur explicite, aucune structure par sexe",
                           "d\u00e9clar\u00e9e) ou structure_declaree (rapport des valeurs actuelles sous une structure par sexe",
                           "d\u00e9clar\u00e9e)."),
                     liste_guillemets(unname(EFFETS_STRUCTURE))),
            list(effet_structure = effet_structure))
  if (!(voie %in% names(GRANDEUR_TABLE_UNIQUE)) && !identical(effet_structure, EFFETS_STRUCTURE[["aucune"]]))
    refuser("fermeture", "effet_structure_hors_combinaison",
            formuler(paste("Table unique sous la voie \u00ab %s \u00bb : l'effet de structure \u00ab %s \u00bb compare la table",
                           "unique aux tables finales par sexe, qui n'existent que sous la combinaison ; sous cette voie,",
                           "seule la valeur \u00ab %s \u00bb est admise."),
                     citer(voie), citer(effet_structure), citer(EFFETS_STRUCTURE[["aucune"]])),
            list(voie = voie, effet_structure = effet_structure))
  invisible(TRUE)
}

# Contrôle les valeurs des paramètres de l'étape table_unique (noms et
# présence contrôlés par valider_plan() ; voie par
# controler_voie_table_unique()), dans l'ordre (ADR 0022, points 2.2 à 2.5 et
# 13, rubriques 5 à 9) : cle_segment_table_unique_invalide ;
# longueur_parametre_table_unique (aucun recyclage) ; poids_hommes_invalide ;
# provenance_poids_hommes_invalide (tables en défaut citées) ; sous
# combinaison_lx : age_depart_invalide (entier, dans la plage de la table
# construite), age_depart_zone_fermee (x0 au moins égal à l'âge de
# raccordement d'un sexe de la table : âge non estimé), effectif_depart_invalide
# (fini, > 0, entier et inférieur à 2^52 sous unite), arrondi_invalide ; sous combinaison_qx et une
# fermeture : ages_differents_combinaison_qx (âges de fin de table des deux
# sexes différents). Paramètres absents : missing() (ceux de combinaison_lx).
#   segmentation : champ du plan ; plage_table_construite : plage_ages de
#   l'étape productrice, contrôlée avant elle ; fermeture : paramètres de
#   l'étape fermeture si elle est au plan (contrôlés avant elle), NULL sinon.
# Sous la population regroupée (#491), seul niveau (#484 ; ADR 0022, points
# 2.2 et 6.4, N1 (a), M810 ; présence contrôlée par
# controler_parametres_condition()) : niveau_table_unique_invalide hors de
# niveau_admis() (septième site du niveau de confiance ; ADR 0020, annotation
# du 05/12/2026, (c)).
# Structure par sexe déclarée (#485 ; ADR 0024, points 7.2 et 11 ; gouvernant
# effet_structure contrôlé avant par controler_effet_structure(), présence par
# controler_parametres_condition()), sous la combinaison et structure_declaree
# seulement, après les contrôles ci-dessus : controler_structure_declaree().
# Module fermeture. Rend TRUE, invisible.
controler_parametres_table_unique <- function(voie, cle_segment, poids_hommes, provenance_poids_hommes, age_depart,
                                              effectif_depart, arrondi, niveau, effet_structure, structure_cle_segment,
                                              structure_age, structure_effectif_hommes, structure_effectif_femmes,
                                              structure_provenance, structure_taux, structure_convention_paiement,
                                              segmentation, plage_table_construite, fermeture = NULL) {
  if (!(voie %in% names(GRANDEUR_TABLE_UNIQUE))) {
    if (!niveau_admis(niveau))
      refuser("fermeture", "niveau_table_unique_invalide",
              formuler(paste("Table unique sous la population regroup\u00e9e : le niveau de l'intervalle exact de Poisson du",
                             "rapport observ\u00e9s / attendus des lignes sans sexe (niveau) doit \u00eatre un nombre double",
                             "unique, fini, 0 < niveau \u2264 1 \u2212 2\u207b\u2075\u00b2 (0,9999999999999998 ; entre cette valeur et",
                             "1, (1 + niveau)/2 s'arrondit \u00e0 1 en double pr\u00e9cision).")),
              list(niveau = niveau))
    return(invisible(TRUE))
  }
  restantes <- setdiff(segmentation, "sexe")
  avec_segment <- length(restantes) > 0L
  # Désignateur des tables uniques (point 2.3) : un élément par modalité de
  # segment si segment est dans la segmentation, character(0) sinon.
  if (!forme_exacte(cle_segment, "character") || anyNA(cle_segment) || !all(nzchar(cle_segment)) ||
      (avec_segment && !length(cle_segment)) || (!avec_segment && length(cle_segment)) ||
      anyDuplicated(cle_segment))
    refuser("fermeture", "cle_segment_table_unique_invalide",
            formuler(paste("Table unique : le d\u00e9signateur des tables uniques (cle_segment) doit \u00eatre un vecteur character",
                           "sans attribut, sans NA ni \u00e9l\u00e9ment vide, sans doublon : une modalit\u00e9 de segment par table",
                           "unique si segment est dans la segmentation du plan, character(0) explicite sinon.")),
            list(cle_segment = cle_segment, segmentation = segmentation))
  k <- if (avec_segment) length(cle_segment) else 1L
  lx <- identical(voie, "combinaison_lx")
  par_table <- list(poids_hommes = poids_hommes, provenance_poids_hommes = provenance_poids_hommes)
  if (lx) par_table$age_depart <- if (!missing(age_depart)) age_depart
  longueurs <- names(par_table)[lengths(par_table) != k]
  if (length(longueurs))
    refuser("fermeture", "longueur_parametre_table_unique",
            formuler(paste("Table unique : le(s) param\u00e8tre(s) %s doit(vent) porter une valeur par table unique d\u00e9clar\u00e9e",
                           "(%d) ; aucune valeur n'est \u00e9tendue d'un segment \u00e0 l'autre."),
                     liste_guillemets(longueurs), k),
            list(parametre = longueurs, tables = k))
  if (!forme_exacte(poids_hommes, "double") || anyNA(poids_hommes) || !all(is.finite(poids_hommes)) ||
      any(poids_hommes <= 0 | poids_hommes >= 1))
    refuser("fermeture", "poids_hommes_invalide",
            formuler(paste("Table unique : le poids des hommes (poids_hommes) doit \u00eatre un vecteur double de valeurs",
                           "finies, strictement comprises entre 0 et 1, une par table unique (celui des femmes en est le",
                           "compl\u00e9ment) ; 0 et 1 rendraient la table d'un seul sexe.")),
            list(poids_hommes = poids_hommes))
  en_defaut <- if (!forme_exacte(provenance_poids_hommes, "character")) seq_len(k) else
    which(is.na(provenance_poids_hommes) | grepl("^[ \t\r\n]*$", provenance_poids_hommes, useBytes = TRUE))
  if (length(en_defaut))
    refuser("fermeture", "provenance_poids_hommes_invalide",
            formuler(paste("Table unique : la provenance du poids des hommes (provenance_poids_hommes) est obligatoire",
                           "pour chaque table unique, en texte libre, restitu\u00e9e telle quelle ; table(s) en d\u00e9faut :",
                           "%s."),
                     paste(vapply(en_defaut, function(i) libelle_table_unique(restantes, cle_segment[i]), ""),
                           collapse = " ; ")),
            list(table = en_defaut))
  pmin_ <- as.integer(plage_table_construite[1L])
  pmax_ <- as.integer(plage_table_construite[2L])
  # Âges de raccordement et de fin de table de la fermeture, par sexe, pour la
  # table unique i (NA si la fermeture ne déclare pas ce segment : le refus
  # segments_fermeture_discordants vient alors de l'étape fermeture).
  # Un désignateur d'encodage « bytes » de la fermeture n'égale aucune chaîne
  # d'un autre encodage, et %in% lèverait une erreur de R face à elle (#634) : il
  # est écarté de la comparaison, et le plan est refusé ensuite par
  # valider_plan() (texte_plan_non_convertible).
  fermeture_de <- function(i, nom) {
    if (is.null(fermeture)) return(c(H = NA_real_, F = NA_real_))
    segments <- fermeture[["cle_segment"]]
    if (avec_segment && Encoding(cle_segment[i]) != "bytes") segments[Encoding(segments) == "bytes"] <- NA
    vapply(c("H", "F"), function(s) {
      j <- which(fermeture[["cle_sexe"]] == s & (if (avec_segment) segments %in% cle_segment[i] else TRUE))
      if (length(j) == 1L) fermeture[[nom]][j] else NA_real_
    }, 0)
  }
  if (lx) {
    if (!valeurs_entieres_double(age_depart) || any(age_depart < pmin_ | age_depart > pmax_))
      refuser("fermeture", "age_depart_invalide",
              formuler(paste("Table unique : l'\u00e2ge de d\u00e9part (age_depart) doit \u00eatre un vecteur double de valeurs",
                             "enti\u00e8res finies (un integer est refus\u00e9), une par table unique, chacune dans la plage de la",
                             "table construite [%d, %d] : les poids se posent \u00e0 un \u00e2ge estim\u00e9 des deux sexes."),
                       pmin_, pmax_),
              list(age_depart = age_depart, plage_table_construite = plage_table_construite))
    for (i in seq_len(k)) {
      xr <- fermeture_de(i, "age_raccordement")
      ferme <- which(!is.na(xr) & age_depart[i] >= xr)
      if (length(ferme))
        refuser("fermeture", "age_depart_zone_fermee",
                formuler(paste("Table unique, table %s : l'\u00e2ge de d\u00e9part %d n'est pas \u00e0 l'\u00e9tat estimee dans la table",
                               "finale de chaque sexe (%s) ; il doit \u00eatre inf\u00e9rieur \u00e0 l'\u00e2ge de raccordement de chaque",
                               "sexe."),
                         libelle_table_unique(restantes, cle_segment[i]), as.integer(age_depart[i]),
                         paste(formuler("sexe \u00ab %s \u00bb : \u00e2ge de raccordement %d", citer(names(xr)[ferme]),
                                        as.integer(xr[ferme])), collapse = " ; ")),
                list(table = i, age_depart = age_depart[i], sexe = names(xr)[ferme],
                     age_raccordement = unname(xr[ferme])))
    }
    if (!forme_exacte(effectif_depart, "double") || length(effectif_depart) != 1L || is.na(effectif_depart) ||
        !is.finite(effectif_depart) || effectif_depart <= 0 ||
        (identical(arrondi, "unite") &&
           (effectif_depart != trunc(effectif_depart) || effectif_depart >= BORNE_ARRONDI_TABLE_UNIQUE)))
      refuser("fermeture", "effectif_depart_invalide",
              formuler(paste("Table unique : l'effectif de d\u00e9part (effectif_depart) doit \u00eatre un nombre double unique,",
                             "fini, strictement positif, commun \u00e0 toutes les tables uniques, et, sous arrondi =",
                             "\u00ab unite \u00bb, entier et inf\u00e9rieur \u00e0 2^52 (4 503 599 627 370 496), borne au-del\u00e0 de laquelle",
                             "l'arrondi demi vers le haut n'est plus exact en double.")),
              list(effectif_depart = effectif_depart, arrondi = arrondi))
    if (!forme_exacte(arrondi, "character") || length(arrondi) != 1L || is.na(arrondi) ||
        !(arrondi %in% ARRONDIS_TABLE_UNIQUE))
      refuser("fermeture", "arrondi_invalide",
              formuler(paste("Table unique : la r\u00e8gle d'arrondi des l^U (arrondi) doit \u00eatre une cha\u00eene unique, sans",
                             "attribut, prise dans %s (unite : demi vers le haut, floor(l + 0,5)), sans d\u00e9faut."),
                       liste_guillemets(ARRONDIS_TABLE_UNIQUE)),
              list(arrondi = arrondi))
  } else {
    # Rubrique 9 (Q6 (a)), part connue du plan : sous une fermeture, âges de
    # fin de table égaux entre les deux sexes de chaque table unique.
    for (i in seq_len(k)) {
      om <- fermeture_de(i, "age_fin_table")
      if (!anyNA(om) && om[["H"]] != om[["F"]])
        refuser("fermeture", "ages_differents_combinaison_qx",
                formuler(paste("Table unique sous la voie \u00ab combinaison_qx \u00bb, table %s : les tables finales par sexe",
                               "n'ont pas les m\u00eames \u00e2ges (\u00e2ge de fin de table %d pour les hommes, %d pour les",
                               "femmes) ; au-del\u00e0 du plus petit, la combinaison en q_x serait ind\u00e9finie et la table",
                               "non ferm\u00e9e : d\u00e9clarer la voie \u00ab combinaison_lx \u00bb ou un \u00e2ge de fin de table commun."),
                         libelle_table_unique(restantes, cle_segment[i]), as.integer(om[["H"]]), as.integer(om[["F"]])),
                list(table = i, age_fin_table = om))
    }
  }
  if (identical(effet_structure, EFFETS_STRUCTURE[["structure_declaree"]]))
    controler_structure_declaree(structure_cle_segment, structure_age, structure_effectif_hommes,
                                 structure_effectif_femmes, structure_provenance, structure_taux,
                                 structure_convention_paiement, avec_segment)
  invisible(TRUE)
}

# Structure par sexe déclarée de l'effet de structure (#485 ; ADR 0024,
# points 7.2, 9.1 et 11 ; M918, M924), contrôlée par
# controler_parametres_table_unique() sous structure_declaree : une ligne par
# (table unique, âge), en vecteurs parallèles (convention de l'ADR 0020, point
# 7.3 : aucun recyclage, ordre reçu conservé). Refus, dans l'ordre :
# structure_declaree_invalide (désignateur structure_cle_segment mal formé,
# ou non vide sans segment ; longueurs inégales, désignateur compris sous un
# segment ;
# âges non entiers en double ou négatifs ; ligne de clé naturelle
# CLE_STRUCTURE_DECLAREE en double ; effectifs non doubles, non finis ou
# négatifs ; somme N^H + N^F non finie ; effectifs des hommes et des
# femmes nuls à une même ligne ;
# provenance absente ; taux hors domaine ; convention hors de
# CONVENTIONS_PAIEMENT_EFFET_STRUCTURE et autre que continu) ;
# effet_structure_convention_continue (continu : l'identité R_x = 1 sous
# s_x = pi_x n'est exacte que sous les conventions discrètes, M924). Les
# tables uniques et âges déclarés sont confrontés aux tables à l'exécution
# (structure_declaree_discordante, calculer_table_unique()).
#   avec_segment : TRUE si la segmentation du plan porte un rôle autre que
#   sexe (le désignateur est alors requis, une valeur par ligne).
# Module fermeture. Rend TRUE, invisible.
controler_structure_declaree <- function(structure_cle_segment, structure_age, structure_effectif_hommes,
                                         structure_effectif_femmes, structure_provenance, structure_taux,
                                         structure_convention_paiement, avec_segment) {
  # Premier défaut relevé, dans l'ordre des contrôles (chacun suppose les
  # précédents passés), et ses détails.
  defaut <- NULL
  details <- NULL
  if (!forme_exacte(structure_cle_segment, "character") || anyNA(structure_cle_segment) ||
      !all(nzchar(structure_cle_segment)) || (!avec_segment && length(structure_cle_segment))) {
    defaut <- formuler(paste("le d\u00e9signateur des tables uniques (structure_cle_segment) doit \u00eatre un vecteur",
                             "character sans attribut, sans NA ni \u00e9l\u00e9ment vide : une modalit\u00e9 de segment par ligne si",
                             "segment est dans la segmentation du plan, character(0) explicite sinon"))
    details <- list(structure_cle_segment = structure_cle_segment)
  }
  # Longueur d'un paramètre de type faux non comparée ici : son type est
  # refusé ensuite, sous le même motif (règle commune, #23).
  n <- if (forme_exacte(structure_age, "double")) length(structure_age) else NA_integer_
  lg <- c(structure_cle_segment = if (avec_segment) length(structure_cle_segment) else NA_integer_,
          structure_effectif_hommes = if (forme_exacte(structure_effectif_hommes, "double"))
            length(structure_effectif_hommes) else NA_integer_,
          structure_effectif_femmes = if (forme_exacte(structure_effectif_femmes, "double"))
            length(structure_effectif_femmes) else NA_integer_)
  inegales <- names(lg)[!is.na(n) & !is.na(lg) & lg != n]
  if (is.null(defaut) && length(inegales)) {
    defaut <- formuler(paste("le(s) param\u00e8tre(s) %s doit(vent) porter une valeur par \u00e2ge d\u00e9clar\u00e9 (structure_age,",
                             "%d valeur(s)) ; aucune valeur n'est \u00e9tendue d'une ligne \u00e0 l'autre"),
                       liste_guillemets(inegales), n)
    details <- list(parametre = inegales, lignes = n)
  }
  if (is.null(defaut) && (!valeurs_entieres_double(structure_age) || any(structure_age < 0))) {
    defaut <- formuler(paste("les \u00e2ges (structure_age) doivent \u00eatre un vecteur double de valeurs enti\u00e8res finies,",
                             "positives ou nulles (un integer est refus\u00e9), un par ligne"))
    details <- list(structure_age = structure_age)
  }
  if (is.null(defaut)) {
    cle <- if (avec_segment) paste(structure_cle_segment, structure_age, sep = "\r") else as.character(structure_age)
    doubles <- which(duplicated(cle))
    if (length(doubles)) {
      defaut <- formuler(paste("ligne(s) d\u00e9clar\u00e9e(s) plusieurs fois pour une m\u00eame table unique et un m\u00eame",
                               "\u00e2ge (position(s) %s) : chaque (table unique, \u00e2ge) une seule fois"),
                         paste(formuler("%d", doubles), collapse = ", "))
      details <- list(position = doubles)
    }
  }
  effectifs <- list(structure_effectif_hommes = structure_effectif_hommes,
                    structure_effectif_femmes = structure_effectif_femmes)
  mal <- names(effectifs)[!vapply(effectifs, function(v) forme_exacte(v, "double") && !anyNA(v) && all(is.finite(v)) &&
                                                         all(v >= 0), NA)]
  if (is.null(defaut) && length(mal)) {
    defaut <- formuler(paste("le(s) effectif(s) %s doi(ven)t \u00eatre un vecteur double de valeurs finies, positives ou",
                             "nulles, une par ligne"),
                       liste_guillemets(mal))
    details <- list(parametre = mal)
  }
  if (is.null(defaut) && !all(is.finite(structure_effectif_hommes + structure_effectif_femmes))) {
    defaut <- formuler(paste("effectifs dont la somme N^H + N^F n'est pas finie en double pr\u00e9cision (d\u00e9passement) :",
                             "la part des hommes n'y est pas d\u00e9finie"))
    details <- list(parametre = c("structure_effectif_hommes", "structure_effectif_femmes"))
  }
  if (is.null(defaut)) {
    nuls <- which(structure_effectif_hommes == 0 & structure_effectif_femmes == 0)
    if (length(nuls)) {
      defaut <- formuler(paste("effectifs des hommes et des femmes tous deux nuls \u00e0 la (aux) ligne(s) %s : la part des",
                               "hommes n'y est pas d\u00e9finie"),
                         paste(formuler("%d", nuls), collapse = ", "))
      details <- list(position = nuls)
    }
  }
  if (is.null(defaut) &&
      (!chaine_unique(structure_provenance) || grepl("^[ \t\r\n]*$", structure_provenance, useBytes = TRUE))) {
    defaut <- formuler(paste("la provenance de la structure (structure_provenance) est un texte libre obligatoire,",
                             "cha\u00eene unique, ni NA, ni vide, ni faite de seuls blancs, restitu\u00e9e telle quelle"))
    details <- list(structure_provenance = structure_provenance)
  }
  if (is.null(defaut) &&
      (!forme_exacte(structure_taux, "double") || !length(structure_taux) || anyNA(structure_taux) ||
       !all(is.finite(structure_taux)) || any(structure_taux < 0) || is.unsorted(structure_taux, strictly = TRUE))) {
    defaut <- formuler(paste("les taux (structure_taux) doivent \u00eatre un vecteur double de taux finis, positifs ou nuls,",
                             "strictement croissants, au moins un"))
    details <- list(structure_taux = structure_taux)
  }
  # Convention : continu a son refus propre (M924), après les autres
  # contrôles de la structure ; toute autre valeur hors domaine est un défaut.
  continu <- identical(structure_convention_paiement, "continu")
  if (is.null(defaut) && !continu &&
      (!forme_exacte(structure_convention_paiement, "character") || length(structure_convention_paiement) != 1L ||
       is.na(structure_convention_paiement) ||
       !(structure_convention_paiement %in% CONVENTIONS_PAIEMENT_EFFET_STRUCTURE))) {
    defaut <- formuler("la convention de paiement (structure_convention_paiement) doit \u00eatre une cha\u00eene unique prise dans %s",
                       liste_guillemets(CONVENTIONS_PAIEMENT_EFFET_STRUCTURE))
    details <- list(structure_convention_paiement = structure_convention_paiement)
  }
  if (!is.null(defaut))
    refuser("fermeture", "structure_declaree_invalide",
            formuler(paste("Table unique, effet de structure : structure par sexe d\u00e9clar\u00e9e invalide : %s. La structure",
                           "d\u00e9clar\u00e9e porte une ligne par (table unique, \u00e2ge) en vecteurs parall\u00e8les",
                           "(structure_cle_segment, structure_age, structure_effectif_hommes, structure_effectif_femmes),",
                           "puis une provenance (structure_provenance), des taux (structure_taux) et une convention de",
                           "paiement (structure_convention_paiement), sans d\u00e9faut ; le moteur ne tire jamais la structure",
                           "des donn\u00e9es."),
                     defaut),
            details)
  if (continu)
    refuser("fermeture", "effet_structure_convention_continue",
            formuler(paste("Table unique, effet de structure : la convention de paiement \u00ab continu \u00bb",
                           "(structure_convention_paiement) est refus\u00e9e. Sous la combinaison en l_x sans arrondi (arrondi =",
                           "aucun), le rapport R_x vaut",
                           "exactement 1 quand la part d\u00e9clar\u00e9e des hommes s_x \u00e9gale la part implicite \u03c0_x sous les",
                           "conventions discr\u00e8tes ; sous continu, l'interpolation \u00e0 force constante, table par table, entre",
                           "deux \u00e2ges entiers rompt cette identit\u00e9, et le rapport ne mesurerait plus seulement l'effet de",
                           "structure. D\u00e9clarer %s."),
                     liste_guillemets(CONVENTIONS_PAIEMENT_EFFET_STRUCTURE)),
            list(structure_convention_paiement = structure_convention_paiement))
  invisible(TRUE)
}

# Âges cités dans un message (au plus cinq, puis leur nombre).
ages_cites_table_unique <- function(a) {
  a <- as.integer(a)
  if (length(a) <= 5L) paste(formuler("%d", a), collapse = ", ")
  else formuler("%s, ... (%d \u00e2ges)", paste(formuler("%d", a[1:5]), collapse = ", "), length(a))
}

# Règle unique de la combinaison des tables finales par sexe (ADR 0022,
# point 1.5 ; spécification, § 2.2, § 2.3, § 2.5 à § 2.7 ; E2.10), fonction
# pure : ni objet construction, ni exposition, ni aléa. Appelée par
# calculer_table_unique(), table unique par table unique, et par le témoin
# « table unique 2024 » (tests/unitaires/test_table_unique.R) sur les tables
# embarquées, génération par génération.
#   age_h, qx_h, etat_h, age_f, qx_f, etat_f : âges (integer, contigus,
#     croissants, même premier âge), q_x et états (ETATS_TABLE_FINALE) de la
#     table finale de chaque sexe ; sous combinaison en l_x, une table plus
#     courte que l'autre finit par q = 1 (fin de table) ;
#   grandeur : "qx" ou "lx" ; poids : w, poids des hommes, dans ]0, 1[ ;
#   age_depart, effectif_depart, arrondi : x0 (entier), L0 et règle d'arrondi
#     (grandeur "lx" seulement) ;
#   segment : valeurs des clés restantes de la table unique (character nommé
#     par rôle, character(0) sans segment), citées par
#     libelle_segment_fermeture() dans les refus.
# En q_x : âges identiques exigés (ages_differents_combinaison_qx) ; q^U =
# q^F + w (q^H - q^F), soit w q^H + (1 - w) q^F (écriture qui rend q exactement
# quand les deux tables sont égales, et 1 quand elles valent 1) ; pi = w.
# En l_x : l de chaque sexe par produit des (1 - q) depuis le premier âge,
# nul au-delà du dernier âge d'une table close ; normalisé à 1 en x0
# (effectif_nul_age_depart si l^s_{x0} = 0) ; m = w l^H + (1 - w) l^F
# normalisés ; table du premier âge au plus grand dernier âge ; refus
# effectif_depart_hors_domaine_numerique si L0 m n'est pas fini (sous unite :
# s'il atteint 2^52), ou s'il s'annule sous aucun là où m > 0 ;
# lx_unique_nul_avant_fin si m s'annule à un âge de la
# table (q^U non
# défini) ; sous aucun, q^U = 1 - m_{x+1} / m_x (L0 sans effet, exactement :
# ADR 0022, point 1.5) et l^U = L0 m, refus qx_unique_un_avant_fin si q^U
# vaut 1 en double avant le dernier âge (un sexe à q = 1, m_{x+1} <= 2^-54
# m_x ; avec ou sans fermeture, #646) ; sous unite, l^U = floor(L0 m + 0,5),
# refus arrondi_lx_nul_avant_fin si l^U s'annule à un âge de 1 à n + 1 où m
# n'est pas nul (q = 1
# avant la fin de table), q^U = 1 - l^U_{x+1} / l^U_x ; pi = w l^H / m.
# État (spécification, § 2.6 ; ADR 0022, point 4.3) : sexes contributeurs
# (les deux en q_x ; en l_x, ceux de l normalisé positif) ; fin_de_table au
# dernier âge si un contributeur y est en fin de table ; sinon l'état le plus
# éloigné de l'observation parmi les contributeurs, fin_de_table d'un sexe
# (son propre omega, en deçà du plus grand) compté extrapolee.
# Rend un data.frame : age (integer), qx, etat, part_hommes ; en l_x,
# lx_avant_arrondi, lx (après arrondi) et qx_sans_arrondi.
combiner_tables_sexe <- function(age_h, qx_h, etat_h, age_f, qx_f, etat_f, grandeur, poids, age_depart = NULL,
                                 effectif_depart = NULL, arrondi = NULL, segment = character(0)) {
  if (!(grandeur %in% c("qx", "lx")) || !length(age_h) || !length(age_f) || age_h[1L] != age_f[1L])
    stop("combiner_tables_sexe() : grandeur inconnue ou tables par sexe sans premier \u00e2ge commun (erreur de programmation).",
         call. = FALSE)
  if (grandeur == "qx") {
    if (!identical(age_h, age_f))
      refuser("fermeture", "ages_differents_combinaison_qx",
              formuler(paste("Table unique sous la voie \u00ab combinaison_qx \u00bb, table %s : les tables finales par sexe",
                             "n'ont pas les m\u00eames \u00e2ges (%d \u00e0 %d pour les hommes, %d \u00e0 %d pour les femmes) ;",
                             "d\u00e9clarer la voie \u00ab combinaison_lx \u00bb ou des tables de m\u00eames \u00e2ges."),
                       libelle_segment_fermeture(segment), age_h[1L], age_h[length(age_h)], age_f[1L],
                       age_f[length(age_f)]),
              list(ages_hommes = range(age_h), ages_femmes = range(age_f)))
    age <- age_h
    n <- length(age)
    res <- data.frame(age = age, qx = qx_f + poids * (qx_h - qx_f))
    part <- rep(poids, n)
    contrib_h <- contrib_f <- rep(TRUE, n)
  } else {
    fin_h <- age_h[length(age_h)]
    fin_f <- age_f[length(age_f)]
    if ((fin_h < fin_f && qx_h[length(qx_h)] != 1) || (fin_f < fin_h && qx_f[length(qx_f)] != 1))
      stop("combiner_tables_sexe() : table par sexe plus courte et non close (erreur de programmation).", call. = FALSE)
    age <- seq(age_h[1L], max(fin_h, fin_f))
    n <- length(age)
    # l aux âges age[1] .. dernier âge + 1 ; nul au-delà de la fin d'une
    # table close (q = 1 l'annule).
    survie <- function(q) { l <- cumprod(c(1, 1 - q)); c(l, rep(0, n + 1L - length(l))) }
    l_h <- survie(qx_h)
    l_f <- survie(qx_f)
    i0 <- as.integer(age_depart) - age[1L] + 1L
    nuls <- c(H = l_h[i0] == 0, F = l_f[i0] == 0)
    if (any(nuls))
      refuser("fermeture", "effectif_nul_age_depart",
              formuler(paste("Table unique, table %s : l'effectif de la table finale du sexe %s est nul \u00e0 l'\u00e2ge de",
                             "d\u00e9part %d (q = 1 \u00e0 un \u00e2ge ant\u00e9rieur) : les poids ne peuvent s'y poser ; d\u00e9clarer un",
                             "\u00e2ge de d\u00e9part ant\u00e9rieur."),
                       libelle_segment_fermeture(segment), liste_guillemets(names(nuls)[nuls]), as.integer(age_depart)),
              list(age_depart = age_depart, sexe = names(nuls)[nuls]))
    n_h <- l_h / l_h[i0]
    n_f <- l_f / l_f[i0]
    m <- poids * n_h + (1 - poids) * n_f
    # Domaine numérique de L0 (avis d'actuary, Q1 (b)) : L0 m fini à chaque
    # âge de la table ; sous unite, inférieur à 2^52 (arrondi demi vers le
    # haut exact en double). m est maximal au premier âge (l non croissants).
    unite <- identical(arrondi, "unite")
    lm <- effectif_depart * m[seq_len(n)]
    if (any(!is.finite(lm)) || (unite && any(lm >= BORNE_ARRONDI_TABLE_UNIQUE)))
      refuser("fermeture", "effectif_depart_hors_domaine_numerique",
              formuler(paste("Table unique, table %s : l'effectif de d\u00e9part %s, multipli\u00e9 par l'effectif normalis\u00e9 de la",
                             "table unique (jusqu'\u00e0 %s au premier \u00e2ge, %d, en de\u00e7\u00e0 de l'\u00e2ge de d\u00e9part %d), sort du",
                             "domaine du calcul en double (%s) ; d\u00e9clarer un effectif de d\u00e9part plus petit."),
                       libelle_segment_fermeture(segment), formuler("%g", effectif_depart), formuler("%g", m[1L]), age[1L],
                       as.integer(age_depart),
                       if (unite) formuler("l^U au moins \u00e9gal \u00e0 2^52, borne de l'arrondi demi vers le haut exact")
                       else formuler("l^U non fini")),
              list(effectif_depart = effectif_depart, maximum_normalise = m[1L]))
    # Sous aucun, L0 m nul (sous-dépassement en double) là où m > 0 : l^U
    # nul à un âge où la table unique ne l'est pas (avis d'actuary, C3) ; sous
    # unite, l'annulation par l'arrondi relève de arrondi_lx_nul_avant_fin.
    if (!unite && any(lm == 0 & m[seq_len(n)] > 0)) {
      pos <- m[seq_len(n)] > 0
      k <- which(pos)[which.min(m[seq_len(n)][pos])]
      refuser("fermeture", "effectif_depart_hors_domaine_numerique",
              formuler(paste("Table unique, table %s : l'effectif de d\u00e9part %s, multipli\u00e9 par l'effectif normalis\u00e9 de la",
                             "table unique (%s \u00e0 l'\u00e2ge %d, son plus petit positif), s'annule en double : l^U serait nul",
                             "\u00e0 un \u00e2ge o\u00f9 la table unique ne l'est pas ; d\u00e9clarer un effectif de d\u00e9part plus grand."),
                       libelle_segment_fermeture(segment), formuler("%g", effectif_depart), formuler("%g", m[k]), age[k]),
              list(effectif_depart = effectif_depart, minimum_normalise = m[k], age = age[k]))
    }
    zero <- which(m[seq_len(n)] == 0)
    if (length(zero))
      refuser("fermeture", "lx_unique_nul_avant_fin",
              formuler(paste("Table unique, table %s : l^U est nul \u00e0 un \u00e2ge de la table (%s), les deux tables finales",
                             "par sexe valant q = 1 \u00e0 un \u00e2ge ant\u00e9rieur \u00e0 son dernier \u00e2ge ; q^U n'y est pas d\u00e9fini, et",
                             "l'outil ne le devine pas."),
                       libelle_segment_fermeture(segment), ages_cites_table_unique(age[zero])),
              list(ages = age[zero]))
    q_sans <- 1 - m[-1L] / m[-(n + 1L)]
    if (unite) {
      la <- floor(effectif_depart * m + 0.5)
      # Avis d'actuary, Q2 (lecture « omega^U compris », M781 ; spécification,
      # § 2.7) : l^U arrondi nul à un âge k de 1 à n + 1 refusé, sauf là où m
      # est exactement nul (fin de table posée par une fermeture) ; âges cités :
      # ceux où q^U = 1 serait posé (âge k - 1 ; le premier âge si k = 1).
      zero <- which(la == 0 & m != 0)
      if (length(zero)) {
        ages_un <- unique(age[pmax(zero - 1L, 1L)])
        refuser("fermeture", "arrondi_lx_nul_avant_fin",
                formuler(paste("Table unique, table %s : l'arrondi \u00e0 l'unit\u00e9 annule l^U \u00e0 un \u00e2ge de la table ou \u00e0 l'\u00e2ge",
                               "qui suit son dernier \u00e2ge, ce qui pose q = 1 \u00e0 l'\u00e2ge (ou aux \u00e2ges) %s alors que la r\u00e8gle sans",
                               "arrondi y donne",
                               "q < 1 (dernier \u00e2ge de la table %d) ; augmenter l'effectif de d\u00e9part (effectif_depart) ou",
                               "d\u00e9clarer arrondi = \u00ab aucun \u00bb."),
                         libelle_segment_fermeture(segment), ages_cites_table_unique(ages_un), age[n]),
                list(ages = ages_un, effectif_depart = effectif_depart))
      }
      qx <- 1 - la[-1L] / la[-(n + 1L)]
      lx <- la[seq_len(n)]
    } else {
      qx <- q_sans
      # q^U arrondi à 1 en double avant le dernier âge (#646 ; M1245, M1246 ;
      # ADR 0022, annotation du 26/12/2026) : un sexe vaut q = 1 à cet âge et
      # m_{x+1} <= 2^-54 m_x ; critère de calcul, sans portée actuarielle.
      un <- which(qx[-n] == 1)
      if (length(un)) {
        finis <- c(H = any(qx_h[match(age[un], age_h)] == 1, na.rm = TRUE),
                   F = any(qx_f[match(age[un], age_f)] == 1, na.rm = TRUE))
        finis <- names(finis)[finis]
        suite <- if ("fin_de_table" %in% c(etat_h, etat_f))
          formuler(paste("La table du sexe %s y finit, et l'effectif survivant de l'autre sexe est n\u00e9gligeable devant",
                         "celui de cet \u00e2ge. D\u00e9clarer le m\u00eame \u00e2ge de fin de table pour les deux sexes",
                         "(age_fin_table), ou revoir la fermeture."),
                   liste_guillemets(finis))
        else
          formuler(paste("La table du sexe %s y vaut q = 1, et l'effectif survivant de l'autre sexe est n\u00e9gligeable",
                         "devant celui de cet \u00e2ge : les taux des \u00e2ges suivants porteraient sur un effectif nul \u00e0 la",
                         "pr\u00e9cision du calcul. Arr\u00eater la plage d'\u00e2ges au plus tard \u00e0 cet \u00e2ge, ou d\u00e9clarer une",
                         "fermeture dont l'\u00e2ge de raccordement ne d\u00e9passe pas cet \u00e2ge, avec le m\u00eame \u00e2ge de fin pour",
                         "les deux sexes."),
                   liste_guillemets(finis))
        refuser("fermeture", "qx_unique_un_avant_fin",
                formuler(paste("Table unique, table %s : q^U vaut 1 en double pr\u00e9cision \u00e0 l'\u00e2ge %s, avant le dernier \u00e2ge",
                               "de la table (%d). %s"),
                         libelle_segment_fermeture(segment), ages_cites_table_unique(age[un]), age[n], suite),
                list(ages = age[un], age_fin = age[n], sexe = finis))
      }
      lx <- effectif_depart * m[seq_len(n)]
    }
    res <- data.frame(age = age, qx = qx)
    part <- poids * n_h[seq_len(n)] / m[seq_len(n)]
    contrib_h <- n_h[seq_len(n)] > 0
    contrib_f <- n_f[seq_len(n)] > 0
  }
  # États (spécification, § 2.6).
  rang <- function(a, e, contrib) {
    r <- match(e[match(age, a)], ETATS_TABLE_FINALE)
    r[!is.na(r) & r == 4L] <- 3L
    r[is.na(r) | !contrib] <- 0L
    r
  }
  rang_u <- pmax(rang(age_h, etat_h, contrib_h), rang(age_f, etat_f, contrib_f))
  etat <- ETATS_TABLE_FINALE[rang_u]
  dernier <- c(etat_h[match(age[n], age_h)], etat_f[match(age[n], age_f)])[c(contrib_h[n], contrib_f[n])]
  if ("fin_de_table" %in% dernier) etat[n] <- "fin_de_table"
  res$etat <- etat
  res$part_hommes <- part
  if (grandeur == "lx") {
    res$lx_avant_arrondi <- effectif_depart * m[seq_len(n)]
    res$lx <- lx
    res$qx_sans_arrondi <- q_sans
  }
  res
}

# Structure par sexe de la voie B (#491 ; ADR 0022, points 5.2 et 5.3 ;
# réponse (g) d'actuary, M809 ; spécification, § 3), rôle sexe déclaré : une
# seconde table d'exposition, par sexe, calculée par calculer_exposition()
# (module exposition) sur les observations transmises, qui portent la colonne
# sexe dès que le rôle est déclaré, sous toute recette ; la table
# d'exposition du plan n'est pas modifiée (x$table non plus). Ses
# avertissements ne sont pas repris : ils portent sur les mêmes observations
# que ceux de l'étape exposition, déjà émis.
# Lignes sans sexe (#484 ; ADR 0022, point 6.4 ; E2.7) : sous la voie B, le
# motif sexe_manquant n'est pas évalué ; les observations sans sexe (NA,
# sexe d'une unité fusionnée selon (E-1), module donnees) forment des
# cellules de clé sexe NA de la table par sexe, restituées dans le groupe
# « sexe non renseigné » (suffixe _non_renseigne), libellé de restitution qui
# n'est pas une valeur des données.
#   observations : observations de l'étape donnees ; exposition : table de
#   l'étape exposition du plan (grain de la restitution) ; segmentation :
#   champ du plan (sans sexe, contrôlé) ; p, recette, conv : valeurs validées
#   de la construction ; par_annee, entree_entre_inventaires : paramètres de
#   l'étape exposition du plan ; niveau : niveau de l'intervalle du
#   diagnostic (valeur du plan, contrôlée par valider_plan()).
# Chaque groupe (hommes, femmes, sexe non renseigné) est la somme de ses
# cellules, calculée directement, jamais par différence avec un total ; le
# total est la somme des groupes, dans cet ordre ; les sommes par âge et
# globales sont recalculées sur les groupes, dans l'ordre des lignes. Une
# cellule par sexe hors du grain du plan, ou d'une modalité hors de
# MODALITES_SEXE et de NA, est une erreur de programmation.
# Diagnostic de l'informativité de l'absence du sexe ((E-2) d'actuary, M806 ;
# ADR 0022, point 6.4) : par âge, parts du groupe non renseigné dans les
# événements et dans l'exposition (colonnes part_non_renseigne_*) ; par
# segment (informativite_sexe), rapport observés / attendus des lignes sans
# sexe standardisé au grain de la table d'exposition du plan (âge et, sous
# par_annee, année ; décision du mainteneur du 08/12/2026, comme le
# comparateur 1 de l'étape importance_exclusions) : O, leurs événements ; A =
# somme sur les cellules de E^c_NR m^, m^ = D_R / E^c_R, taux de Poisson des
# lignes renseignées (hommes et femmes) de la cellule ; cellules où E^c_R = 0
# (m^ non défini) : événements et exposition des lignes sans sexe restitués à
# part (hors_comparateur), hors de O et de A ; intervalle exact de Poisson de
# O/A au niveau `niveau`, par intervalle_poisson_exact_fermeture() (une seule
# implémentation dans le module). États (ETATS_INFORMATIVITE_SEXE), dans
# l'ordre d'évaluation : exposition_centrale_absente (table d'exposition sans
# E^c : attendus non calculés, aucun attendu binomial substitué, règle
# d'E2.27 (3) (e) par analogie, confirmée par actuary) ;
# aucune_ligne_non_renseignee (ni événement ni exposition centrale du groupe
# non renseigné) ; comparateur_absent (aucune cellule qui porte des lignes
# sans sexe n'a E^c_R > 0 : O = A = 0, tout hors_comparateur) ; attendus_nuls
# (A = 0 : rapport non défini) ; produite.
# Rend list(structure_sexe (grain de la table d'exposition), structure_sexe_age
# (somme par âge et par segment), structure_sexe_globale (somme par segment),
# informativite_sexe (une ligne par segment)) ; colonnes des trois premières :
# clés, puis, pour evenements et pour chaque colonne d'exposition centrale ou
# initiale de la table du plan, ses trois groupes, son total, part_hommes_,
# part_non_renseigne_ et etat_part_.
structure_par_sexe <- function(observations, exposition, segmentation, p, recette, conv, par_annee,
                               entree_entre_inventaires, niveau) {
  par_sexe <- calculer_exposition(observations, p, c("sexe", segmentation), recette, conv, par_annee,
                                  entree_entre_inventaires)$resultat$exposition
  cle_de <- function(d, cles) do.call(paste, c(unname(lapply(d[cles], as.character)), list(sep = "\r")))
  grain <- c(segmentation, if ("annee" %in% names(exposition)) "annee", "age")
  cg <- cle_de(exposition, grain)
  cs <- cle_de(par_sexe, grain)
  sx <- as.character(par_sexe$sexe)
  if (!all(cs %in% cg) || anyDuplicated(paste(sx, cs, sep = "\r")) || !all(is.na(sx) | sx %in% MODALITES_SEXE))
    stop(paste("structure_par_sexe() : cellule par sexe hors du grain de la table d'exposition, en double ou de sexe hors",
               "des modalit\u00e9s (erreur de programmation)."), call. = FALSE)
  colonnes_expo <- intersect(c("exposition_centrale", "exposition_initiale"), names(exposition))
  # Groupes, dans l'ordre de restitution et de sommation du total.
  groupes <- list(list(suffixe = "_hommes", lignes = which(sx %in% "H")),
                  list(suffixe = "_femmes", lignes = which(sx %in% "F")),
                  list(suffixe = "_non_renseigne", lignes = which(is.na(sx))))
  suffixes <- vapply(groupes, `[[`, "", "suffixe")
  # Groupes sur des lignes groupées par `g` (facteur aux niveaux ordonnés) :
  # somme directe des cellules du groupe, 0 sans cellule.
  sommes <- function(base, cle_base, g) {
    d <- base
    for (gr in groupes) {
      i <- match(cle_base, cs[gr$lignes])
      for (col in c("evenements", colonnes_expo)) {
        v <- as.numeric(par_sexe[[col]][gr$lignes])[i]
        v[is.na(i)] <- 0
        d[[paste0(col, gr$suffixe)]] <- if (is.null(g)) v else vapply(split(v, g), sum, 0, USE.NAMES = FALSE)
      }
    }
    d
  }
  # Totaux, parts et états, recalculés sur les groupes du tableau `d`.
  completer <- function(d) {
    part <- function(h, t) { r <- h / t; r[t == 0] <- NA_real_; r }
    etat_part <- function(t) ifelse(t == 0, "denominateur_nul", "produite")
    o <- d[setdiff(names(d), grep("_(hommes|femmes|non_renseigne)$", names(d), value = TRUE))]
    for (col in c("evenements", colonnes_expo)) {
      v <- lapply(suffixes, function(sf) d[[paste0(col, sf)]])
      if (col == "evenements") {
        v <- lapply(seq_along(v), function(k) denombrement_entier(v[[k]], "fermeture", paste0("evenements", suffixes[[k]])))
        t <- denombrement_entier(as.numeric(v[[1L]]) + as.numeric(v[[2L]]) + as.numeric(v[[3L]]), "fermeture",
                                 "evenements")
      } else t <- v[[1L]] + v[[2L]] + v[[3L]]
      for (k in seq_along(v)) o[[paste0(col, suffixes[[k]])]] <- v[[k]]
      o[[col]] <- t
      o[[paste0("part_hommes_", col)]] <- part(as.numeric(v[[1L]]), as.numeric(t))
      o[[paste0("part_non_renseigne_", col)]] <- part(as.numeric(v[[3L]]), as.numeric(t))
      o[[paste0("etat_part_", col)]] <- etat_part(t)
    }
    rownames(o) <- NULL
    o
  }
  # Grain de la table d'exposition, dans l'ordre de ses lignes.
  base <- exposition[grain]
  rownames(base) <- NULL
  fin <- completer(sommes(base, cg, NULL))
  # Sommes par âge (et par segment), sur les années : segments dans l'ordre de
  # première apparition, âges croissants.
  seg <- if (length(segmentation)) cle_de(exposition, segmentation) else rep("", nrow(exposition))
  rang <- match(seg, unique(seg))
  ca <- paste(rang, exposition$age, sep = "\r")
  ordre <- order(rang, exposition$age, method = "radix")
  niveaux <- unique(ca[ordre])
  premiere <- ordre[!duplicated(ca[ordre])]
  base_age <- exposition[premiere, c(segmentation, "age"), drop = FALSE]
  rownames(base_age) <- NULL
  par_age <- completer(sommes(base_age, cg, factor(ca, levels = niveaux)))
  # Sommes globales, par segment.
  niveaux_seg <- unique(seg)
  base_glob <- exposition[match(niveaux_seg, seg), segmentation, drop = FALSE]
  rownames(base_glob) <- NULL
  globale <- completer(sommes(base_glob, cg, factor(seg, levels = niveaux_seg)))
  # Diagnostic de l'informativité, par segment, au grain de la table
  # d'exposition du plan (âge et, sous par_annee, année ; décision du
  # mainteneur du 08/12/2026), dans l'ordre de ses lignes.
  inf <- base_glob
  centrale <- "exposition_centrale" %in% colonnes_expo
  lignes_inf <- lapply(niveaux_seg, function(k) {
    l <- which(seg == k)
    dn <- as.numeric(fin$evenements_non_renseigne[l])
    if (!centrale)
      return(list(o = sum(dn), e = NA_real_, a = NA_real_, r = NA_real_, bi = NA_real_, bs = NA_real_,
                  oh = NA_real_, eh = NA_real_, etat = "exposition_centrale_absente"))
    en <- fin$exposition_centrale_non_renseigne[l]
    dr <- as.numeric(fin$evenements_hommes[l]) + as.numeric(fin$evenements_femmes[l])
    er <- fin$exposition_centrale_hommes[l] + fin$exposition_centrale_femmes[l]
    comp <- er > 0
    m <- dr[comp] / er[comp]
    o <- sum(dn[comp]); e <- sum(en[comp]); a <- sum(en[comp] * m)
    base_k <- list(o = o, e = e, a = a, r = NA_real_, bi = NA_real_, bs = NA_real_,
                   oh = sum(dn[!comp]), eh = sum(en[!comp]))
    porteuses <- dn > 0 | en > 0
    if (!any(porteuses)) return(c(base_k, list(etat = "aucune_ligne_non_renseignee")))
    if (!any(porteuses & comp)) return(c(base_k, list(etat = "comparateur_absent")))
    if (!(a > 0)) return(c(base_k, list(etat = "attendus_nuls")))
    b <- intervalle_poisson_exact_fermeture(o, a, niveau)
    base_k$r <- o / a; base_k$bi <- b[1L]; base_k$bs <- b[2L]
    c(base_k, list(etat = "produite"))
  })
  champ <- function(x) vapply(lignes_inf, `[[`, if (x == "etat") "" else 0, x)
  inf$evenements_non_renseigne <- denombrement_entier(champ("o"), "fermeture", "evenements_non_renseigne")
  inf$exposition_centrale_non_renseigne <- champ("e")
  inf$attendus <- champ("a")
  inf$rapport_oa <- champ("r")
  inf$borne_inf <- champ("bi")
  inf$borne_sup <- champ("bs")
  inf$evenements_hors_comparateur <- if (centrale) denombrement_entier(champ("oh"), "fermeture", "evenements_hors_comparateur")
                                     else rep(NA_integer_, length(lignes_inf))
  inf$exposition_centrale_hors_comparateur <- champ("eh")
  inf$etat <- champ("etat")
  if (!all(inf$etat %in% ETATS_INFORMATIVITE_SEXE))
    stop("structure_par_sexe() : \u00e9tat du diagnostic hors de ETATS_INFORMATIVITE_SEXE (erreur de programmation).",
         call. = FALSE)
  rownames(inf) <- NULL
  list(structure_sexe = fin, structure_sexe_age = par_age, structure_sexe_globale = globale,
       informativite_sexe = inf)
}

# Effet de structure sur le portefeuille observé d'une table unique
# (effet_structure_attendus ; #485 ; ADR 0024, points 7.1 (i), 7.3 et 7.4 ;
# spécification de #450, § 7.2 ; M918), calcul déterministe à tables fixées,
# avant marge : par âge x de la table d'exposition du segment (âges
# croissants), D_x (événements de toutes ses cellules, années et sexes
# compris), A^U_x = somme des E^c m^U_x et A^S_x = somme des E^c m^s_x sur ses
# cellules (s, sexe de la cellule), dans l'ordre des lignes, m = -log1p(-q).
# État de l'âge (ETATS_EFFET_STRUCTURE_AGE, dans l'ordre) : age_hors_table si
# x manque à l'une des trois tables, q_un si q = 1 dans l'une d'elles (âges
# exclus : attendus NA) ; exposition_centrale_absente (table sans exposition
# centrale : attendus NA) ; attendus_nuls si A^S_x = 0 ; produite. Rapport
# A^U / A^S par rapport_facteurs() (NA où A^S vaut 0). Global : D et attendus
# sommés sur les âges retenus (non exclus), dans l'ordre des âges ; âges
# exclus et leurs événements à part.
#   cles : clés de la table unique (data.frame d'une ligne, colonnes de
#   x$table$cles) ; exposition : table de l'étape exposition ; lignes : ses
#   lignes du segment (deux sexes) ; age_u, qx_u, age_h, qx_h, age_f, qx_f :
#   âges et q de la table unique et des tables finales par sexe.
# Rend list(global (une ligne), ages).
effet_structure_attendus_table <- function(cles, exposition, lignes, age_u, qx_u, age_h, qx_h, age_f, qx_f) {
  a <- exposition$age[lignes]
  sx <- as.character(exposition$sexe[lignes])
  ages <- sort(unique(a), method = "radix")
  mu_de <- function(age_t, qx_t, x) -log1p(-qx_t[match(x, age_t)])
  mu <- mu_de(age_u, qx_u, ages)
  mh <- mu_de(age_h, qx_h, ages)
  mf <- mu_de(age_f, qx_f, ages)
  centrale <- "exposition_centrale" %in% names(exposition)
  ec <- if (centrale) as.numeric(exposition$exposition_centrale[lignes])
  ev <- as.numeric(exposition$evenements[lignes])
  hors <- is.na(mu) | is.na(mh) | is.na(mf)
  un <- !hors & (mu == Inf | mh == Inf | mf == Inf)
  n <- length(ages)
  d <- numeric(n); au <- rep(NA_real_, n); as_ <- rep(NA_real_, n)
  for (k in seq_len(n)) {
    j <- which(a == ages[k])
    d[k] <- sum(ev[j])
    if (centrale && !hors[k] && !un[k]) {
      au[k] <- sum(ec[j] * mu[k])
      as_[k] <- sum(ec[j] * ifelse(sx[j] == "H", mh[k], mf[k]))
    }
  }
  E <- ETATS_EFFET_STRUCTURE_AGE
  # Affectations successives, de la priorité la plus basse à la plus haute
  # (centrale est un scalaire : pas d'ifelse() imbriqué, qui rendrait une
  # valeur de longueur 1 recopiée à tous les âges).
  etat <- rep(E[["produite"]], n)
  etat[!is.na(as_) & as_ == 0] <- E[["attendus_nuls"]]
  if (!centrale) etat[] <- E[["exposition_centrale_absente"]]
  etat[un] <- E[["q_un"]]
  etat[hors] <- E[["age_hors_table"]]
  par_age <- cles[rep(1L, n), , drop = FALSE]
  rownames(par_age) <- NULL
  par_age$age <- as.integer(ages)
  par_age$evenements <- denombrement_entier(d, "fermeture", "evenements")
  par_age$attendus_unique <- au
  par_age$attendus_par_sexe <- as_
  par_age$rapport_attendus <- rapport_facteurs(au, as_)
  par_age$etat <- unname(etat)
  exclu <- hors | un
  g <- cles
  rownames(g) <- NULL
  g$evenements <- denombrement_entier(sum(d[!exclu]), "fermeture", "evenements")
  g$ages_exclus <- sum(exclu)
  g$evenements_ages_exclus <- denombrement_entier(sum(d[exclu]), "fermeture", "evenements_ages_exclus")
  g$attendus_unique <- if (centrale) sum(au[!exclu]) else NA_real_
  g$attendus_par_sexe <- if (centrale) sum(as_[!exclu]) else NA_real_
  g$rapport_attendus <- rapport_facteurs(g$attendus_unique, g$attendus_par_sexe)
  # attendus_par_sexe n'est jamais NA ni NaN par construire_table() : une
  # exposition manquante ou non finie est refusée ou exclue
  # (exposition_manquante, exposition_non_finie, module donnees), une cellule
  # exclue est absente de la table d'exposition (exposition_cellules(), aucune
  # complétion), le total est borné (exposition_hors_plage, module exposition)
  # et m est fini et >= 0 aux âges retenus (q dans [0, 1], âges hors table et
  # q = 1 exclus) ; mesuré au § 1.63 (0')(iv) de B60.
  g$etat <- if (!centrale) E[["exposition_centrale_absente"]] else
    if (!(g$attendus_par_sexe > 0)) E[["attendus_nuls"]] else E[["produite"]]
  list(global = g, ages = par_age)
}

# Rapport des valeurs actuelles sous une structure par sexe déclarée d'une
# table unique (effet_structure_valeur ; #485 ; ADR 0024, points 7.1 (ii),
# 7.2 à 7.4 ; M918, M924), calcul déterministe à tables fixées, avant marge :
# à chaque âge déclaré (âges croissants) et à chaque taux, ä^U_x, ä^H_x et
# ä^F_x par facteur_rente() (rente viagère, convention déclarée) sur la table
# unique et sur les tables finales par sexe ; N_x = N^H_x + N^F_x ; R_x =
# N_x ä^U_x / (N^H_x ä^H_x + N^F_x ä^F_x), égal à ä^U_x / (s_x ä^H_x + (1 -
# s_x) ä^F_x), s_x = N^H_x / N_x ; global, rapport des sommes G = somme des
# N_x ä^U_x / somme des (N^H_x ä^H_x + N^F_x ä^F_x) sur les âges déclarés,
# dans l'ordre des âges (point 7.1, correction 2 d'actuary-approfondi) ;
# rapports par rapport_facteurs() (NA où le dénominateur vaut 0). Table non
# fermée : facteurs sous la convention R1 (rentes temporaires jusqu'à l'âge
# qui suit le dernier âge), survie au dernier âge de chaque table restituée
# (survie_derniere_unique, _hommes, _femmes ; 0 pour une table fermée) et
# colonne globale troncature (vraie si l'une est positive) ; aucun
# avertissement (reprise de #485, audit C1, forme (i) d'actuary).
#   cles : clés de la table unique (data.frame d'une ligne) ; ages, nh, nf :
#   âges et effectifs déclarés de la table unique (âges présents dans les
#   trois tables, contrôlés par l'appelant) ; taux, convention, provenance :
#   valeurs du plan ; age_u, qx_u, pi_u : âges, q et part implicite des
#   hommes de la table unique ; age_h, qx_h, age_f, qx_f : tables par sexe.
# Rend list(global (une ligne par taux), ages (une ligne par âge et taux)).
effet_structure_valeur_table <- function(cles, ages, nh, nf, taux, convention, provenance, age_u, qx_u, pi_u, age_h,
                                         qx_h, age_f, qx_f) {
  o <- order(ages, method = "radix")
  ages <- ages[o]; nh <- nh[o]; nf <- nf[o]
  ru <- facteur_rente(qx_u, age_u[1L], ages, taux, convention)
  rh <- facteur_rente(qx_h, age_h[1L], ages, taux, convention)
  rf <- facteur_rente(qx_f, age_f[1L], ages, taux, convention)
  fu <- ru$valeur; fh <- rh$valeur; ff <- rf$valeur
  n <- length(ages); t <- length(taux)
  ia <- rep(seq_len(n), each = t)
  it <- rep(seq_len(t), times = n)
  # Matrices âges x taux lues par ligne (âge, puis taux).
  lire <- function(m) m[cbind(ia, it)]
  num <- (nh[ia] + nf[ia]) * lire(fu)
  den <- nh[ia] * lire(fh) + nf[ia] * lire(ff)
  par_age <- cles[rep(1L, n * t), , drop = FALSE]
  rownames(par_age) <- NULL
  par_age$age <- as.integer(ages[ia])
  par_age$taux <- taux[it]
  par_age$effectif_hommes <- nh[ia]
  par_age$effectif_femmes <- nf[ia]
  par_age$part_hommes_declaree <- nh[ia] / (nh[ia] + nf[ia])
  par_age$part_hommes_implicite <- pi_u[match(ages[ia], age_u)]
  par_age$facteur_unique <- lire(fu)
  par_age$facteur_hommes <- lire(fh)
  par_age$facteur_femmes <- lire(ff)
  # Survie au dernier âge à valeur (convention R1 de facteur_rente() ; 0 pour
  # une table fermée), par table, ne dépend pas du taux.
  par_age$survie_derniere_unique <- ru$survie_derniere[ia]
  par_age$survie_derniere_hommes <- rh$survie_derniere[ia]
  par_age$survie_derniere_femmes <- rf$survie_derniere[ia]
  par_age$rapport <- rapport_facteurs(num, den)
  g <- cles[rep(1L, t), , drop = FALSE]
  rownames(g) <- NULL
  g$taux <- taux
  g$convention_paiement <- rep(convention, t)
  g$structure_provenance <- rep(provenance, t)
  g$ages_declares <- rep(n, t)
  g$effectif_hommes <- rep(sum(nh), t)
  g$effectif_femmes <- rep(sum(nf), t)
  g$valeur_unique <- vapply(seq_len(t), function(r) sum(num[it == r]), 0)
  g$valeur_par_sexe <- vapply(seq_len(t), function(r) sum(den[it == r]), 0)
  g$rapport <- rapport_facteurs(g$valeur_unique, g$valeur_par_sexe)
  # Troncature (convention R1) : vraie si l'une des trois survies au dernier
  # âge est positive à un âge déclaré quelconque (table non fermée).
  g$troncature <- rep(any(c(ru$survie_derniere, rh$survie_derniere, rf$survie_derniere) > 0), t)
  list(global = g, ages = par_age)
}

# Fonction d'étape table_unique (ADR 0022, points 3.3, 5.1 et 5.2).
# Voie A (combinaison) : elle lit en valeur les tables finales par sexe
# (premier passage de table_finale(), contrat contrôlé) et la table
# d'exposition, jamais etapes$fermeture, etapes$lissage ni l'objet ; elle ne
# recompose pas une table par sexe et ne ferme pas la combinaison.
# Voie B (population_regroupee, #491) : aucune valeur combinée (pas de second
# passage de table_finale() : x$table est celle du plan) ; rôle sexe déclaré,
# structure par sexe, groupe « sexe non renseigné » et diagnostic de
# l'informativité de l'absence du sexe (structure_par_sexe() ; #484) ; non
# déclaré, aucun décompte et l'état structure_sexe_non_mesurable (M782), le
# niveau, restitué, étant alors sans effet.
#   finale : tables finales par sexe (voie A) ; exposition : table de l'étape
#   exposition ; segmentation : champ du plan (sexe compris sous la voie A,
#   exclu sous la voie B, contrôlé) ;
#   voie, cle_segment, poids_hommes, provenance_poids_hommes, age_depart,
#   effectif_depart, arrondi, niveau : valeurs du plan, contrôlées par
#   valider_plan() (age_depart, effectif_depart et arrondi NULL sous
#   combinaison_qx ; niveau NULL sous la combinaison ; tous sauf voie et
#   niveau NULL sous la voie B) ;
#   observations, p, recette, conv, par_annee, entree_entre_inventaires,
#   role_sexe (rôle sexe déclaré) : lus sous la voie B seulement ;
#   effet_structure et structure_* (#485 ; ADR 0024, point 7.2) : valeurs du
#   plan (structure_* NULL sous aucune ; effet_structure « aucune » sous la
#   voie B, sans effet) ; renvoyés dans parametres (écho, ADR 0007, point
#   6.1) : effet_structure toujours, avant statuts ; les sept structure_*
#   sous structure_declaree seulement, après effet_structure.
# Effet de structure (#485 ; ADR 0024, points 7.3 et 7.4), voie A seulement,
# avant marge (l'étape précède marge) : effet_structure_attendus et
# effet_structure_attendus_ages toujours (effet_structure_attendus_table()) ;
# effet_structure_valeur et effet_structure_valeur_ages sous
# structure_declaree (effet_structure_valeur_table()), NULL sous aucune, leur
# nom gardé ; aucun élément sous la voie B. Colonnes de clé : celles de
# x$table$cles sous la combinaison (transition, clés hors sexe ; point 9.1).
# Refus (voie A), dans l'ordre : segments_table_unique_discordants (tables
# déclarées contre modalités de segment des tables finales par sexe) ;
# segment_sans_deux_sexes ; structure_declaree_discordante (segment déclaré
# absent des tables uniques, table unique sans ligne déclarée) ; puis, table
# par table, ceux de combiner_tables_sexe(), et
# structure_declaree_discordante (âge déclaré absent de la table unique ou de
# l'une des tables finales par sexe).
# Rend list(parametres, resultat (voie A : valeurs_combinees, tables,
# tables_par_sexe, part_observee, effet_structure_attendus,
# effet_structure_attendus_ages, effet_structure_valeur,
# effet_structure_valeur_ages ; voie B : etat_structure_sexe et, rôle sexe
# déclaré, les quatre tables de structure_par_sexe()), diagnostics,
# avertissements).
calculer_table_unique <- function(finale, exposition, segmentation, voie, cle_segment, poids_hommes,
                                  provenance_poids_hommes, age_depart = NULL, effectif_depart = NULL, arrondi = NULL,
                                  niveau = NULL, observations = NULL, p = NULL, recette = NULL, conv = NULL,
                                  par_annee = NULL, entree_entre_inventaires = NULL, role_sexe = FALSE,
                                  effet_structure, structure_cle_segment = NULL,
                                  structure_age = NULL, structure_effectif_hommes = NULL,
                                  structure_effectif_femmes = NULL, structure_provenance = NULL, structure_taux = NULL,
                                  structure_convention_paiement = NULL) {
  if (!(length(voie) == 1L && voie %in% VOIES_TABLE_UNIQUE))
    stop("calculer_table_unique() : voie hors du domaine (erreur de programmation).", call. = FALSE)
  if (!(chaine_unique(effet_structure) && effet_structure %in% EFFETS_STRUCTURE) ||
      (!(voie %in% names(GRANDEUR_TABLE_UNIQUE)) && !identical(effet_structure, EFFETS_STRUCTURE[["aucune"]])))
    stop("calculer_table_unique() : effet_structure hors du domaine ou d\u00e9clar\u00e9 sous la voie B (erreur de programmation).",
         call. = FALSE)
  if (!(voie %in% names(GRANDEUR_TABLE_UNIQUE))) {
    if ("sexe" %in% segmentation || !isTRUE(role_sexe) && !isFALSE(role_sexe) || !niveau_admis(niveau))
      stop(paste("calculer_table_unique() : segmentation avec sexe, role_sexe non logique ou niveau hors du domaine sous",
                 "la voie B (erreur de programmation)."), call. = FALSE)
    etat <- ETATS_STRUCTURE_SEXE[[if (role_sexe) 1L else 2L]]
    resultat <- c(list(etat_structure_sexe = etat),
                  if (role_sexe) structure_par_sexe(observations, exposition, segmentation, p, recette, conv, par_annee,
                                                    entree_entre_inventaires, niveau))
    return(list(parametres = list(voie = VOIE_RESTITUEE_TABLE_UNIQUE[[voie]], niveau = niveau,
                                  effet_structure = effet_structure,
                                  statuts = texte_moteur(STATUTS_TABLE_UNIQUE_REGROUPEE)),
                resultat = resultat,
                diagnostics = list(structure_sexe = etat,
                                   cellules = if (role_sexe) nrow(resultat$structure_sexe) else 0L),
                avertissements = avertissements_vides()))
  }
  if (!("sexe" %in% segmentation) || is.null(finale))
    stop("calculer_table_unique() : segmentation sans sexe ou table finale absente sous la combinaison (erreur de programmation).",
         call. = FALSE)
  grandeur <- GRANDEUR_TABLE_UNIQUE[[voie]]
  regle <- if (grandeur == "qx") "combinaison_qx" else paste0("combinaison_lx_", arrondi)
  restantes <- setdiff(segmentation, "sexe")
  cle_de <- function(d, cles) if (length(cles))
    do.call(paste, c(unname(lapply(d[cles], as.character)), list(sep = "\r"))) else rep("", nrow(d))
  v <- finale$valeurs
  cle_v <- cle_de(v, restantes)
  segs <- unique(cle_v)
  decl <- if (length(restantes)) cle_segment else ""
  non_declares <- segs[!(segs %in% decl)]
  absents <- decl[!(decl %in% segs)]
  if (length(non_declares) || length(absents)) {
    aucun <- formuler("aucune")
    refuser("fermeture", "segments_table_unique_discordants",
            formuler(paste("Table unique : les tables uniques d\u00e9clar\u00e9es (cle_segment) doivent \u00eatre exactement les",
                           "modalit\u00e9s de segment de la table construite ; non d\u00e9clar\u00e9e(s) : %s ; d\u00e9clar\u00e9e(s) absente(s)",
                           "des donn\u00e9es : %s."),
                     if (length(non_declares))
                       paste(vapply(non_declares, function(x) libelle_table_unique(restantes, x), ""), collapse = " ; ")
                     else aucun,
                     if (length(absents))
                       paste(vapply(absents, function(x) libelle_table_unique(restantes, x), ""), collapse = " ; ")
                     else aucun),
            list(non_declares = non_declares, absents = absents))
  }
  deux <- vapply(segs, function(s) all(MODALITES_SEXE %in% v$sexe[cle_v == s]), NA)
  if (!all(deux))
    refuser("fermeture", "segment_sans_deux_sexes",
            formuler(paste("Table unique : chaque table unique combine les tables finales des deux sexes (%s) ; table(s)",
                           "sans ses deux sexes dans la table construite : %s."),
                     liste_guillemets(MODALITES_SEXE),
                     paste(vapply(segs[!deux], function(x) libelle_table_unique(restantes, x), ""), collapse = " ; ")),
            list(tables = segs[!deux]))
  j <- match(segs, decl)
  cle_complete <- cle_de(v, segmentation)
  cle_expo <- cle_de(exposition, segmentation)
  colonnes_expo <- intersect(c("exposition_centrale", "exposition_initiale"), names(exposition))
  # Effet de structure (#485) : clés de la table unique (x$table$cles sous la
  # combinaison, point 9.1), lignes de la table d'exposition par table unique
  # (deux sexes) ; structure déclarée confrontée aux tables uniques.
  cles_u <- setdiff(finale$cles, "sexe")
  cle_expo_u <- cle_de(exposition, restantes)
  declaree <- identical(effet_structure, EFFETS_STRUCTURE[["structure_declaree"]])
  if (declaree) {
    seg_decl <- if (length(restantes)) structure_cle_segment else rep("", length(structure_age))
    hors_seg <- unique(seg_decl[!(seg_decl %in% segs)])
    sans_ligne <- segs[!(segs %in% seg_decl)]
    if (length(hors_seg) || length(sans_ligne)) {
      aucun <- formuler("aucune")
      refuser("fermeture", "structure_declaree_discordante",
              formuler(paste("Table unique, effet de structure : la structure par sexe d\u00e9clar\u00e9e doit porter au moins",
                             "une ligne pour chaque table unique et aucune ligne hors d'elles ; table(s) unique(s)",
                             "d\u00e9clar\u00e9e(s) absente(s) : %s ; table(s) unique(s) sans ligne d\u00e9clar\u00e9e : %s."),
                       if (length(hors_seg))
                         paste(vapply(hors_seg, function(x) libelle_table_unique(restantes, x), ""), collapse = " ; ")
                       else aucun,
                       if (length(sans_ligne))
                         paste(vapply(sans_ligne, function(x) libelle_table_unique(restantes, x), ""), collapse = " ; ")
                       else aucun),
              list(absentes = hors_seg, sans_ligne = sans_ligne))
    }
  }
  vc_l <- tab_l <- po_l <- esa_l <- esaa_l <- esv_l <- esva_l <- vector("list", length(segs))
  for (s in seq_along(segs)) {
    lh <- which(cle_v == segs[s] & v$sexe == "H")
    lf <- which(cle_v == segs[s] & v$sexe == "F")
    segment <- if (length(restantes)) stats::setNames(segs[s], restantes) else character(0)
    x0 <- if (grandeur == "lx") as.integer(age_depart[j[s]])
    comb <- combiner_tables_sexe(v$age[lh], v$qx[lh], v$etat[lh], v$age[lf], v$qx[lf], v$etat[lf], grandeur,
                                 poids_hommes[j[s]], x0, effectif_depart, arrondi, segment)
    n <- nrow(comb)
    cles <- v[rep(lh[1L], n), restantes, drop = FALSE]
    rownames(cles) <- NULL
    vc_l[[s]] <- cbind(cles, comb)
    # Table de la table unique (une ligne).
    tb <- v[lh[1L], restantes, drop = FALSE]
    rownames(tb) <- NULL
    tb$regle <- regle
    tb$poids_hommes <- poids_hommes[j[s]]
    tb$provenance_poids_hommes <- provenance_poids_hommes[j[s]]
    tb$age_min <- comb$age[1L]
    tb$age_max <- comb$age[n]
    if (grandeur == "lx") {
      tb$age_depart <- x0
      pos <- comb$qx_sans_arrondi > 0
      tb$ages_qx_nul_arrondi <- sum(comb$qx[pos] == 0)
      tb$ecart_relatif_max_arrondi <- if (any(pos))
        max(abs(comb$qx[pos] - comb$qx_sans_arrondi[pos]) / comb$qx_sans_arrondi[pos]) else NA_real_
    }
    tab_l[[s]] <- tb
    # Part observée des hommes par âge (QM3 (a), M783), aux âges de la table
    # unique, sommée sur les années (sommes_zone_fermee()).
    sh <- sommes_zone_fermee(exposition, cle_expo, cle_complete[lh[1L]], comb$age)
    sf <- sommes_zone_fermee(exposition, cle_expo, cle_complete[lf[1L]], comb$age)
    po <- cles
    po$age <- comb$age
    part <- function(h, t) { p <- h / t; p[t == 0] <- NA_real_; p }
    etat_part <- function(t) ifelse(t == 0, "denominateur_nul", "produite")
    eh <- denombrement_entier(sh$evenements, "fermeture", "evenements_hommes")
    et <- denombrement_entier(sh$evenements + sf$evenements, "fermeture", "evenements")
    po$evenements_hommes <- eh
    po$evenements <- et
    po$part_hommes_evenements <- part(as.numeric(eh), as.numeric(et))
    po$etat_part_evenements <- etat_part(et)
    for (col in colonnes_expo) {
      h <- sh[[col]]
      t <- h + sf[[col]]
      po[[paste0(col, "_hommes")]] <- h
      po[[col]] <- t
      po[[paste0("part_hommes_", col)]] <- part(h, t)
      po[[paste0("etat_part_", col)]] <- etat_part(t)
    }
    po_l[[s]] <- po
    # Effet de structure (#485), avant marge, sur la table unique et les
    # tables finales par sexe de ce segment.
    cu <- v[lh[1L], cles_u, drop = FALSE]
    rownames(cu) <- NULL
    lignes_u <- which(cle_expo_u == segs[s] & as.character(exposition$sexe) %in% MODALITES_SEXE)
    es <- effet_structure_attendus_table(cu, exposition, lignes_u, comb$age, comb$qx, v$age[lh], v$qx[lh], v$age[lf],
                                         v$qx[lf])
    esa_l[[s]] <- es$global
    esaa_l[[s]] <- es$ages
    if (declaree) {
      k <- which(seg_decl == segs[s])
      ad <- structure_age[k]
      absents_ <- ad[!(ad %in% comb$age & ad %in% v$age[lh] & ad %in% v$age[lf])]
      if (length(absents_))
        refuser("fermeture", "structure_declaree_discordante",
                formuler(paste("Table unique, effet de structure, table %s : \u00e2ge(s) d\u00e9clar\u00e9(s) %s absent(s) de la",
                               "table unique ou de l'une des tables finales par sexe (\u00e2ges de la table unique : %d \u00e0",
                               "%d ; hommes : %d \u00e0 %d ; femmes : %d \u00e0 %d) ; le facteur de rente n'y est pas d\u00e9fini."),
                         libelle_table_unique(restantes, segs[s]), ages_cites_table_unique(sort(absents_)),
                         comb$age[1L], comb$age[n], v$age[lh][1L], v$age[lh][length(lh)], v$age[lf][1L],
                         v$age[lf][length(lf)]),
                list(table = segs[s], age = absents_))
      ev <- effet_structure_valeur_table(cu, ad, structure_effectif_hommes[k], structure_effectif_femmes[k],
                                         structure_taux, structure_convention_paiement, structure_provenance, comb$age,
                                         comb$qx, comb$part_hommes, v$age[lh], v$qx[lh], v$age[lf], v$qx[lf])
      # Sommes N_x ä_x non finies (effectifs finis dont le produit ou la somme
      # dépasse la double précision ; reprise de #485, audit C3).
      if (!all(is.finite(c(ev$global$valeur_unique, ev$global$valeur_par_sexe))))
        refuser("fermeture", "structure_declaree_invalide",
                formuler(paste("Table unique, effet de structure, table %s : structure par sexe d\u00e9clar\u00e9e invalide :",
                               "les sommes des effectifs d\u00e9clar\u00e9s pond\u00e9r\u00e9s par les facteurs de rente ne sont pas",
                               "finies en double pr\u00e9cision (effectifs trop grands) ; r\u00e9duire l'\u00e9chelle des effectifs",
                               "d\u00e9clar\u00e9s, seules leurs proportions comptant dans les rapports."),
                         libelle_table_unique(restantes, segs[s])),
                list(table = segs[s]))
      esv_l[[s]] <- ev$global
      esva_l[[s]] <- ev$ages
    }
  }
  empiler <- function(l) { d <- do.call(rbind, l); rownames(d) <- NULL; d }
  valeurs_combinees <- empiler(vc_l)
  tables_par_sexe <- v[c(segmentation, "age", "qx", "etat", "etat_construite")]
  rownames(tables_par_sexe) <- NULL
  parametres <- list(voie = VOIE_RESTITUEE_TABLE_UNIQUE[[voie]], grandeur = grandeur, cle_segment = cle_segment,
                     poids_hommes = poids_hommes, provenance_poids_hommes = provenance_poids_hommes)
  if (grandeur == "lx")
    parametres <- c(parametres, list(age_depart = age_depart, effectif_depart = effectif_depart, arrondi = arrondi))
  # Écho du gouvernant effet_structure, toujours, et des sept paramètres de la
  # structure déclarée sous structure_declaree seulement (#485 ; ADR 0007,
  # point 6.1 : paramètres effectifs ; précédent d'age_depart).
  parametres <- c(parametres, list(regle = regle, effet_structure = effet_structure))
  if (declaree)
    parametres <- c(parametres, list(structure_cle_segment = structure_cle_segment, structure_age = structure_age,
                                     structure_effectif_hommes = structure_effectif_hommes,
                                     structure_effectif_femmes = structure_effectif_femmes,
                                     structure_provenance = structure_provenance, structure_taux = structure_taux,
                                     structure_convention_paiement = structure_convention_paiement))
  parametres <- c(parametres, list(statuts = texte_moteur(STATUTS_TABLE_UNIQUE)))
  list(parametres = parametres,
       resultat = list(valeurs_combinees = valeurs_combinees, tables = empiler(tab_l),
                       tables_par_sexe = tables_par_sexe, part_observee = empiler(po_l),
                       effet_structure_attendus = empiler(esa_l), effet_structure_attendus_ages = empiler(esaa_l),
                       effet_structure_valeur = if (declaree) empiler(esv_l),
                       effet_structure_valeur_ages = if (declaree) empiler(esva_l)),
       diagnostics = list(tables_uniques = length(segs), ages = nrow(valeurs_combinees),
                          ages_qx_nul_arrondi = if (grandeur == "lx") sum(vapply(tab_l, `[[`, 0L, "ages_qx_nul_arrondi"))
                                                else 0L),
       avertissements = avertissements_vides())
}

# --- incertitude de la table finale : bootstrap par têtes (#643 ; ADR 0028 ;
# E2.14 ; spécification d'actuary-approfondi,
# docs/recherche/2026-12-26-b75-specification-643-644-actuary.md) -----------

# Admission de chaque méthode sous l'étape incertitude (ADR 0028, point 7.4),
# format long et complet : une ligne par valeur de METHODES_LISSAGE,
# CRITERES_LISSAGE, METHODES_POSITIONNEMENT, METHODES_FERMETURE et
# VOIES_TABLE_UNIQUE. « oui » : la chaîne sous des poids de tirage rend la
# table de la base où les têtes sont dupliquées (équivalence testée) ; la
# couverture de l'intervalle n'est mesurée que pour une partie d'entre elles.
# Complétude contrôlée par tests/unitaires/test_incertitude.R ; une valeur sans
# ligne est une erreur de programmation, jamais une admission.
ADMISSION_INCERTITUDE <- data.frame(
  etape = c(rep("lissage", 4L), rep("positionnement", 3L), rep("fermeture", 4L), rep("table_unique", 3L)),
  parametre = c("methode", "methode", "critere_lissage", "critere_lissage", rep("methode", 7L), rep("voie", 3L)),
  valeur = c("wh_quadratique", "wh_poisson", "declare", "laml", "smr", "brass", "glm_reference",
             "denuit_goderniaux", "kannisto_k2", "kannisto_k1", "coale_kisker",
             "combinaison_qx", "combinaison_lx", "population_regroupee"),
  admis = rep("oui", 14L),
  stringsAsFactors = FALSE)

# Nombre de réplications (ADR 0028, point 8.3 ; M1243) : bornes du domaine, et
# réplications au moins au-delà de chaque borne de l'intervalle, à l'arrondi
# de 1 - niveau près.
REPLICATIONS_INCERTITUDE <- c(min = 200, max = 100000)
REPLICATIONS_AU_DELA <- 10 - 1e-9
# Étendue relative des q_x des réplications sous laquelle un âge est sans
# dispersion (valeur fixée par le plan, recalculée à l'arrondi près).
SEUIL_SANS_DISPERSION <- 1e-12
# Événements par table lissée sous lesquels l'étape avertit (seuil lu sur un
# seul scénario de simulation ; spécification, § 5).
SEUIL_PEU_EVENEMENTS <- 600L
# États d'un âge : bornes et erreurs types produites ; aucune dispersion entre
# réplications ; un q_x utile vaut 0 ou 1 (erreur type de ln m_x sans valeur) ;
# aucun intervalle, trop de réplications refusées.
ETATS_INCERTITUDE <- c(produite = "produite", sans_dispersion = "sans_dispersion",
                       ln_intensite_infinie = "ln_intensite_infinie", non_produite = "non_produite")

# Règle des réplications refusées, restituée dans parametres/regle_refus.
REGLE_REFUS_INCERTITUDE <- paste(
  "B réplications demandées, k refusées par la construction (condition de refus levée par la chaîne ; aucun tirage de",
  "remplacement) : si 4 k <= B, bornes et erreurs types sur les B - k réplications utiles ; si 4 k > B, aucune, à",
  "aucun âge. Comparaison sur entiers, pour la table entière ; le niveau n'entre pas dans le seuil.")

# Statuts (E2.20) des grandeurs de l'étape ; portée des mentions « aucun
# intervalle » des autres étapes ; sens des états d'un âge. %s de la ligne
# « bornes », la première : niveau ; COMPLEMENT_STATUT_LAML la suit si le paramètre de lissage est choisi
# par la LAML.
STATUTS_INCERTITUDE <- data.frame(
  grandeur = c("bornes", "erreurs_types", "emc_bornes", "emc_erreurs_types", "part_refusee", "borne_sup_part_refusee",
               "masse", "portee", "etat_incertitude"),
  statut = c(
    paste("Intervalle percentile du bootstrap par têtes (contrats à défaut), niveau nominal %s : quantiles de type 7",
          "des q_x des réplications utiles. Statut asymptotique quand le nombre de têtes croît, à méthode, plage et",
          "paramètre de lissage fixés ; calculé par simulation, erreur Monte-Carlo restituée à part. Aucune couverture",
          "n'est garantie. Intervalle âge par âge, non simultané : il ne se combine pas en intervalle d'une espérance",
          "de vie ou d'une rente. Il porte sur la table avant marge, conditionnellement à l'acceptation du plan, aux",
          "exclusions et aux contrôles des données. Il suppose les têtes indépendantes et la censure non informative.",
          "Il ne couvre pas : le biais de lissage, qui ne diminue pas avec l'exposition sous wh_quadratique ; l'écart de",
          "forme du positionnement ; l'erreur de la table de référence ; le choix de la loi de fermeture, de ses âges et",
          "de ses paramètres déclarés ; l'évolution future des taux. Aux âges extrapolés, un intervalle étroit reflète la",
          "contrainte de la loi, non la connaissance des grands âges."),
    paste("écart type (diviseur U - 1, U réplications utiles) de q_x et de ln m_x, m_x = -ln(1 - q_x), entre",
          "réplications utiles : même statut que les bornes ; NA pour ln m_x si un q_x utile vaut 0 ou 1"),
    paste("erreur Monte-Carlo, due au nombre de réplications, d'une borne Q(p) : [Q(p + d) - Q(p - d)] / 2,",
          "d = racine de p (1 - p) / U ; asymptotique quand U croît ; distincte de l'erreur d'estimation"),
    paste("erreur Monte-Carlo d'une erreur type s : s fois la racine de (b2 - 1) / (4 U), b2 = m4 / m2^2 ;",
          "asymptotique quand U croît"),
    paste("part f = k / B des réplications refusées, constat de simulation ; son erreur Monte-Carlo, racine de",
          "f (1 - f) / B, est asymptotique quand B croît"),
    paste("borne supérieure unilatérale à 95 % de la part refusée (Clopper-Pearson) : exacte sous la loi binomiale"),
    paste("part de la loi bootstrap, réplications refusées comprises, contenue dans l'intervalle : de niveau (1 - f) à",
          "niveau (1 - f) + f. Encadrement tiré de P(I) = P(I | acceptée) (1 - f) + P(I et refusée), où P(I | acceptée)",
          "est prise égale au niveau : à l'erreur Monte-Carlo des bornes près, et hors des âges où des q_x se répètent",
          "(elle vaut 1 à un âge sans dispersion) ; f y est estimée ; NA sans intervalle"),
    paste("« aucun intervalle » ou « sans intervalle », dans les statuts des autres étapes et dans table/sorties, ne vise",
          "que les grandeurs que ces étapes calculent ; les intervalles de la présente étape portent sur les q_x de la",
          "table avant marge, table unique construite par l'outil comprise, et non sur les q_x modifiés par une marge"),
    paste("produite : bornes et erreurs calculées ; sans_dispersion : aucune dispersion entre réplications (étendue",
          "relative au plus 1e-12), valeur fixée par le plan, par la table de référence ou par l'arrondi déclaré,",
          "erreurs à 0, ce qui n'est pas une certitude sur le taux réel à cet âge ; ln_intensite_infinie : un q_x utile",
          "vaut 0 ou 1, erreurs de ln m_x à NA ; non_produite : plus d'un quart des réplications refusées, aucune borne",
          "ni erreur")),
  stringsAsFactors = FALSE)
COMPLEMENT_STATUT_LAML <- paste(
  "Paramètre de lissage rechoisi à chaque réplication ; aucun résultat asymptotique n'est invoqué, seul un constat de",
  "simulation l'appuie.")

# Nombre v écrit dans un message, en %.15g et à virgule décimale (0,95).
nombre_a_virgule <- function(v) sub(".", ",", formuler("%.15g", v), fixed = TRUE)

# Contrôle des paramètres de l'étape `incertitude` (ADR 0028, points 1.2 et
# 8.3 ; spécification, § 5), dans l'ordre, premier défaut :
#   incertitude_replications_invalides (double unique sans attribut, à valeur
#     entière, dans REPLICATIONS_INCERTITUDE) ;
#   incertitude_niveau_invalide (niveau_admis()) ;
#   incertitude_replications_insuffisantes (moins de 10 réplications attendues
#     au-delà de chaque borne ; le minimum est cité, ou, s'il dépasse le
#     maximum admis, le plus haut niveau à déclarer).
# Module fermeture. Rend TRUE, invisible.
controler_parametres_incertitude <- function(replications, niveau) {
  if (!valeurs_entieres_double(replications) || length(replications) != 1L ||
      replications < REPLICATIONS_INCERTITUDE[["min"]] || replications > REPLICATIONS_INCERTITUDE[["max"]])
    refuser("fermeture", "incertitude_replications_invalides",
            formuler(paste("Le nombre de réplications (replications) doit être un nombre double unique, sans attribut,",
                           "entier, de 200 à 100 000.")),
            list(replications = replications))
  if (!niveau_admis(niveau))
    refuser("fermeture", "incertitude_niveau_invalide",
            formuler(paste("Le niveau des intervalles doit être un nombre double unique, fini, strictement compris entre",
                           "0 et 1.")),
            list(niveau = niveau))
  if (replications * (1 - niveau) / 2 < REPLICATIONS_AU_DELA) {
    minimum <- ceiling(2 * REPLICATIONS_AU_DELA / (1 - niveau))
    refuser("fermeture", "incertitude_replications_insuffisantes",
            if (minimum > REPLICATIONS_INCERTITUDE[["max"]])
              formuler(paste("Le niveau déclaré demande plus de 100 000 réplications, maximum admis, pour en laisser 10",
                             "au-delà de chaque borne : déclarer un niveau d'au plus 0,9998."))
            else
              formuler(paste("Au niveau %s, %.0f réplications laissent moins de 10 réplications au-delà de chaque",
                             "borne : en déclarer au moins %.0f."),
                       citer(nombre_a_virgule(niveau)), replications, minimum),
            list(replications = replications, niveau = niveau, minimum = minimum))
  }
  invisible(TRUE)
}

# Admission des méthodes du plan sous l'étape `incertitude` (ADR 0028, point
# 7.4), seul endroit où s'applique ADMISSION_INCERTITUDE. `etapes` : étapes du
# plan, gouvernants contrôlés ; `admission` : argument, pour être testée par
# injection. Premier « non », dans l'ordre de la constante : refus
# incertitude_methode_non_admise (module fermeture). Rend TRUE, invisible.
controler_admission_incertitude <- function(etapes, admission = ADMISSION_INCERTITUDE) {
  lus <- unique(admission[c("etape", "parametre")])
  for (i in which(lus$etape %in% names(etapes))) {
    e <- lus$etape[i]
    valeur <- etapes[[e]][[lus$parametre[i]]]
    k <- which(admission$etape == e & admission$parametre == lus$parametre[i] & admission$valeur == valeur)
    if (length(k) != 1L || !(admission$admis[k] %in% c("oui", "non")))
      stop(sprintf("controler_admission_incertitude() : %d ligne(s) d'admission pour (%s, %s, %s) (erreur de programmation).",
                   length(k), e, lus$parametre[i], citer(valeur)), call. = FALSE)
    if (identical(admission$admis[k], "non"))
      refuser("fermeture", "incertitude_methode_non_admise",
              formuler("La méthode « %s » de l'étape « %s » n'est pas admise sous l'étape incertitude.",
                       citer(valeur), citer(e)),
              list(etape = e, parametre = lus$parametre[i], valeur = valeur))
  }
  invisible(TRUE)
}

# Condition de production d'un intervalle, seul lieu où elle s'écrit, lue par les
# étapes incertitude et marge (ADR 0028, annotation du 28/12/2026, (c) ; #531).
# `bilan` : ligne rendue par bilan_replications(), ou liste de ses décomptes
# refusees et refusees_admises.
intervalle_produit <- function(bilan) bilan$refusees <= bilan$refusees_admises

# Règle des réplications refusées (ADR 0028, points 8.1 et 8.2 ; M1241, M1242),
# seul lieu où elle s'écrit : fonction de B = `demandees`, de k = `refusees`
# (integer) et du niveau. Rend la ligne resultat$replications : décomptes, plus
# grand k admis, part refusée, son erreur Monte-Carlo et sa borne supérieure,
# encadrement de la part de la loi bootstrap contenue dans l'intervalle (NA
# sans intervalle).
# L'intervalle est produit si et seulement si refusees <= refusees_admises, soit
# 4 k <= B (intervalle_produit()).
bilan_replications <- function(demandees, refusees, niveau) {
  f <- refusees / demandees
  admises <- demandees %/% 4L
  masse <- if (intervalle_produit(list(refusees = refusees, refusees_admises = admises))) niveau * (1 - f) + c(0, f)
           else c(NA_real_, NA_real_)
  data.frame(demandees = demandees, utiles = demandees - refusees, refusees = refusees,
             refusees_admises = admises, part_refusee = f, emc_part_refusee = sqrt(f * (1 - f) / demandees),
             borne_sup_part_refusee = if (refusees == demandees) 1 else
               stats::qbeta(0.95, refusees + 1, demandees - refusees),
             masse_min = masse[1L], masse_max = masse[2L])
}

# Quantile de type 7 de `x`, double trié par ordre croissant, aux probabilités `p`.
quantile_type_7 <- function(x, p) {
  u <- length(x)
  h <- (u - 1) * p + 1
  b <- floor(h)
  x[b] + (h - b) * (x[pmin(b + 1, u)] - x[b])
}

# Bornes et erreurs d'un âge (spécification, § 2) : `q`, q_x des réplications
# utiles, double fini dans [0, 1]. Quantiles de type 7 ; l'interpolation reste
# entre deux q_x calculés. Rend list(valeurs = les deux bornes puis les six
# erreurs, dans l'ordre des colonnes de resultat$valeurs ; etat).
intervalle_replications <- function(q, niveau) {
  u <- length(q)
  x <- sort(q)
  p <- c((1 - niveau) / 2, 1 - (1 - niveau) / 2)
  bornes <- quantile_type_7(x, p)
  if (x[u] - x[1L] <= SEUIL_SANS_DISPERSION * x[u])
    return(list(valeurs = c(bornes, numeric(6L)), etat = ETATS_INCERTITUDE[["sans_dispersion"]]))
  d <- sqrt(p * (1 - p) / u)
  # Erreur type et son erreur Monte-Carlo ; b2 >= 1, à l'arrondi près.
  erreurs <- function(v) {
    s <- stats::sd(v)
    e2 <- (v - mean(v))^2
    c(s, s * sqrt(max(0, mean(e2^2) / mean(e2)^2 - 1) / (4 * u)))
  }
  finie <- x[1L] > 0 && x[u] < 1
  list(valeurs = c(bornes, (quantile_type_7(x, p + d) - quantile_type_7(x, p - d)) / 2, erreurs(q),
                   if (finie) erreurs(log(-log1p(-q))) else c(NA_real_, NA_real_)),
       etat = ETATS_INCERTITUDE[[if (finie) "produite" else "ln_intensite_infinie"]])
}

# Fonction d'étape `incertitude` (#643 ; ADR 0028, points 2.2, 3, 5, 6, 8 et 9) :
# tire les unités avec remise, fait refaire la table sous leurs nombres de
# tirages, compte les refus et rend un intervalle par âge.
#   table            : x$table avant marge, en valeur ; jamais modifiée ;
#   replications, niveau : paramètres du plan, contrôlés ; graine : du plan ;
#   unite_tiree      : « tete » ou « contrat » (contributions_exposition) ;
#   population       : list(unites, plusieurs_observations)
#                      (denombrer_unites(), module exposition) ;
#   critere_lissage  : du plan, NULL sans étape lissage ;
#   segments_lissage : resultat$segments de l'étape lissage, NULL sans elle ;
#   rejouer          : fonction d'un vecteur de poids (integer, un par unité
#                      tirée), qui rend la table avant marge de la réplication
#                      ou lève une condition (chaine_replication(), module
#                      construire_table ; un substitut dans les tests) ;
#   repliques        : TRUE pour rendre aussi les réplications utiles (ADR 0028,
#                      annotation du 28/12/2026, (a) ; #531).
# Réplication refusée : condition refus_tablexp levée par `rejouer`, elle
# seule ; toute autre erreur (manque de mémoire compris) arrête la
# construction en citant le rang de la réplication et le message d'origine ;
# une table d'autres clés ou d'autres âges est une erreur de programmation
# (point 3.5). Un
# seul sous_graine() : les premières réplications ne changent pas si
# `replications` augmente (point 6). Refus : incertitude_unites_insuffisantes.
# Si repliques = TRUE, élément repliques de plus, ni dans l'objet résultat ni
# dans la fiche (point 11.1) : q_x des réplications utiles, matrice double sans
# noms de dimensions, une ligne par ligne de la table et dans son ordre, une
# colonne par réplication utile ; NULL si aucun intervalle n'est produit.
# resultat : valeurs (une ligne par ligne de la table), replications
# (bilan_replications()), refus (module, motif, nombre ; triés). diagnostics
# (integer) : unités tirées, dont celles à plusieurs observations, âges, âges
# dont la valeur estimée est hors de l'intervalle (à SEUIL_SANS_DISPERSION près ;
# NA sans intervalle).
calculer_incertitude <- function(table, replications, niveau, graine, unite_tiree, population, critere_lissage,
                                 segments_lissage, rejouer, repliques = FALSE) {
  n <- population$unites
  if (n < 2L)
    refuser("fermeture", "incertitude_unites_insuffisantes",
            formuler(paste("Moins de deux têtes (ou contrats) contribuent à la table d'exposition : aucun",
                           "rééchantillonnage possible.")),
            list(unites = n, unite_tiree = unite_tiree))
  v <- table$valeurs
  lignes <- lapply(v[c(table$cles, "age")], identity)
  B <- as.integer(replications)
  Q <- matrix(NA_real_, nrow(v), B)
  modules <- motifs <- rep(NA_character_, B)
  sous_graine(graine, for (b in seq_len(B)) {
    r <- tryCatch(rejouer(tabulate(sample.int(n, n, replace = TRUE), n)),
                  refus_tablexp = function(e) e,
                  error = function(e)
                    stop(sprintf("calculer_incertitude() : réplication %d : %s", b, conditionMessage(e)), call. = FALSE))
    if (inherits(r, "refus_tablexp")) {
      modules[b] <- r$module
      motifs[b] <- r$motif
    } else if (!identical(lapply(r$valeurs[c(table$cles, "age")], identity), lignes)) {
      stop(sprintf(paste("calculer_incertitude() : réplication %d : clés ou âges différents de ceux de la table avant",
                         "marge (erreur de programmation)."), b), call. = FALSE)
    } else Q[, b] <- r$valeurs$qx
  })
  utile <- is.na(motifs)
  k <- sum(!utile)
  bilan <- bilan_replications(B, k, niveau)
  produit <- intervalle_produit(bilan)
  colonnes <- c("borne_inf", "borne_sup", "emc_borne_inf", "emc_borne_sup", "erreur_type_qx", "emc_erreur_type_qx",
                "erreur_type_ln_intensite", "emc_erreur_type_ln_intensite")
  mesures <- matrix(NA_real_, nrow(v), length(colonnes), dimnames = list(NULL, colonnes))
  etats <- rep(ETATS_INCERTITUDE[["non_produite"]], nrow(v))
  if (produit) for (i in seq_len(nrow(v))) {
    m <- intervalle_replications(Q[i, utile], niveau)
    mesures[i, ] <- m$valeurs
    etats[i] <- m$etat
  }
  valeurs <- v[c(table$cles, "age", "etat", "qx")]
  for (nom in colonnes) valeurs[[nom]] <- mesures[, nom]
  valeurs$etat_incertitude <- etats

  # Refus par module et motif, triés par octets.
  o <- order(modules[!utile], motifs[!utile], method = "radix")
  refus <- data.frame(module = modules[!utile][o], motif = motifs[!utile][o], stringsAsFactors = FALSE)
  cle <- paste(refus$module, refus$motif, sep = "/")
  premier <- !duplicated(cle)
  refus <- refus[premier, , drop = FALSE]
  refus$nombre <- tabulate(match(cle, cle[premier]), nbins = sum(premier))
  rownames(refus) <- NULL

  avert <- avertissements_vides()
  if (identical(unite_tiree, "contrat"))
    avert <- avertir(avert, "incertitude", "incertitude_unite_contrat",
                     if (produit)
                       formuler(paste("Aucun identifiant de tête déclaré : les contrats sont tirés comme s'ils étaient",
                                      "indépendants. Si une même personne a plusieurs contrats, les intervalles sont en",
                                      "général trop étroits."))
                     else
                       formuler(paste("Aucun identifiant de tête déclaré : les contrats sont tirés comme s'ils étaient",
                                      "indépendants. La part des réplications refusées est mesurée sous cette hypothèse.")), n)
  if (k > 0L) {
    detail <- paste(formuler("%s : %d", citer(cle[premier]), refus$nombre), collapse = " ; ")
    pourcent <- function(p) formatC(100 * p, format = "f", digits = 1L, decimal.mark = ",")
    avert <- if (produit)
      avertir(avert, "incertitude", "incertitude_replications_refusees",
              formuler(paste("%d réplication(s) sur %d refusée(s) par la construction (%s) : les intervalles décrivent",
                             "les seules réplications acceptées. Entre %s %% et %s %% de la loi bootstrap est dans",
                             "l'intervalle, au lieu de %s %%."),
                       k, B, detail, citer(pourcent(bilan$masse_min)), citer(pourcent(bilan$masse_max)),
                       citer(nombre_a_virgule(100 * niveau))),
              k)
    else
      avertir(avert, "incertitude", "incertitude_sans_bornes",
              formuler(paste("%d réplication(s) sur %d refusée(s) (%s), plus d'un quart : aucun intervalle n'est rendu.",
                             "La table n'est pas modifiée, mais le même plan échouerait souvent sur un portefeuille",
                             "semblable. Revoir la plage d'âges, la méthode ou le paramètre de lissage."),
                       k, B, detail),
              k)
  }
  peu <- which(segments_lissage$evenements < SEUIL_PEU_EVENEMENTS)
  if (produit && length(peu)) {
    roles <- intersect(names(DESIGNATEURS_FERMETURE), names(segments_lissage))
    detail <- vapply(peu, function(i)
      formuler("%s (%d)", libelle_segment_fermeture(vapply(segments_lissage[i, roles, drop = FALSE], as.character, "")),
               segments_lissage$evenements[i]), "")
    detail <- paste(detail, collapse = " ; ")
    avert <- avertir(avert, "incertitude", "incertitude_peu_evenements",
                     if (identical(critere_lissage, "laml"))
                       formuler(paste("Table(s) lissée(s) sur moins de 600 événements : %s. Constat de simulation : aux âges",
                                      "où les événements sont rares, l'intervalle contient la loi vraie moins souvent que",
                                      "son niveau."), detail)
                     else
                       formuler(paste("Table(s) lissée(s) sur moins de 600 événements : %s. Sous ce réglage du lissage, la",
                                      "couverture de l'intervalle n'a été mesurée sur aucun scénario de moins de 600",
                                      "événements en moyenne."), detail),
                     length(peu))
  }

  statuts <- STATUTS_INCERTITUDE
  statuts$statut <- texte_moteur(statuts$statut)
  statuts$statut[1L] <- paste(c(sub("%s", nombre_a_virgule(niveau), statuts$statut[1L], fixed = TRUE),
                                if (identical(critere_lissage, "laml")) texte_moteur(COMPLEMENT_STATUT_LAML)),
                              collapse = " ")
  tolerance <- SEUIL_SANS_DISPERSION * v$qx
  c(list(
    parametres = list(replications = replications, niveau = niveau, unite_tiree = unite_tiree,
                      type_intervalle = "percentile", type_quantile = 7L,
                      regle_refus = texte_moteur(REGLE_REFUS_INCERTITUDE), statuts = texte_moteur(statuts)),
    resultat = list(valeurs = valeurs, replications = bilan, refus = refus),
    diagnostics = list(unites_tirees = n, unites_plusieurs_observations = population$plusieurs_observations,
                       ages = nrow(v),
                       ages_estimation_hors_bornes = if (produit)
                         sum(v$qx < valeurs$borne_inf - tolerance | v$qx > valeurs$borne_sup + tolerance)
                       else NA_integer_),
    avertissements = avert
  ), if (repliques) list(repliques = if (produit) Q[, utile, drop = FALSE]))
}

# --- marge (#530 ; ADR 0024, points 1 à 6, 9 et 16 ; E2.16 ; spécification
# d'actuary-approfondi, commentaire 7625841567 de #530 ; arbitrage,
# 7626722408 ; lecture de regulatory-approfondi, 7625841973) ----------------

# Échelles de la marge (M913), chaîne unique sans défaut : qx, q' = min(k q,
# 1), règle nommée plafonnement_un (M915) ; intensite, q' = -expm1(k
# log1p(-q)), soit mu' = k mu sous la règle unique du moteur (force constante
# sur l'âge entier, ADR 0017, point 1.3) ; intensite_quantile (#531 ; ADR 0024,
# annotation du 28/12/2026, (a)), même transformation que intensite, le facteur
# étant calculé au lieu d'être déclaré.
ECHELLES_MARGE <- c("qx", "intensite", "intensite_quantile")
# Échelle appliquée par appliquer_marge() sous chaque valeur de ECHELLES_MARGE.
ECHELLE_APPLIQUEE_MARGE <- c(qx = "qx", intensite = "intensite", intensite_quantile = "intensite")
# Marge par quantile du bootstrap : TRUE si `echelle` (NULL sans étape marge) la
# déclare. Seul lieu où cette valeur est reconnue.
marge_par_quantile <- function(echelle) identical(echelle, "intensite_quantile")
# Risques de la marge par quantile, chaîne unique sans défaut : longevite, la rente
# après marge atteint son quantile de niveau p ; deces, son quantile 1 - p.
RISQUES_MARGE_QUANTILE <- c("longevite", "deces")
# Règle de plafonnement par échelle (ADR 0024, point 2.2 : nommée et
# restituée, non déclarée ; NA sous intensite, où k mu ne dépasse jamais 1).
REGLE_PLAFONNEMENT_MARGE <- c(qx = "plafonnement_un", intensite = NA_character_, intensite_quantile = NA_character_)
# États de marge d'un âge (ADR 0024, point 3.2), dans l'ordre de priorité :
# k = 1 -> inchangee à tous les âges (q = 1 compris) ; sinon q = 1 ->
# un_conserve ; puis plafonnee (échelle qx, k q >= 1 en double précision) ;
# puis arrondie_un (échelle intensite, q' égal à 1 en double précision) ;
# sinon transformee (q = 0 compris). Vecteur nommé par sa valeur, lu par le
# nom ([[ ]]) : aucun littéral d'état ailleurs.
ETATS_MARGE <- c(inchangee = "inchangee", un_conserve = "un_conserve", plafonnee = "plafonnee",
                 arrondie_un = "arrondie_un", transformee = "transformee")
# Sens de la marge d'une table, lu de k (ADR 0024, point 2.3 : non déclaré).
SENS_MARGE <- c(abattement = "abattement", majoration = "majoration", neutre = "neutre")
# Conventions de paiement de la restitution de l'effet : les trois de
# facteur_rente() (ADR 0024, point 2.1 ; écart (vii) accepté).
CONVENTIONS_PAIEMENT_MARGE <- c("a_echoir", "echu", "continu")
# Lecture de la fin d'une table de x$table (règle de calculer_comparaison() :
# dernière ligne à l'état fin_de_table, q_omega = 1 écrit ; sinon convention
# R1 de facteur_rente()) ; valeurs de la colonne etat_experience de l'étape
# comparaison.
ETATS_FIN_TABLE_MARGE <- c(fermee = "fermee", non_fermee = "non_fermee_convention_r1")
# Colonnes de l'élément marge de x$table, après celles de x$table$cles
# (ADR 0024, point 3.5), une ligne par table, dans l'ordre de valeurs ; les
# mêmes colonnes ouvrent etapes$marge$resultat$tables.
COLONNES_ELEMENT_MARGE <- c("echelle", "facteur_marge", "provenance_facteur", "sens", "regle_plafonnement",
                            "ages_portes_a_un", "age_min_porte_a_un", "age_max_porte_a_un")
# Clés naturelles (ADR 0024, point 9.1 ; leçon F1 de B58) : colonnes ajoutées
# aux colonnes de x$table$cles pour chaque élément en format long (marge de
# x$table ; tables, valeurs_marge, facteurs et, sous la marge par quantile,
# quantile du resultat de l'étape) ;
# statuts a pour clé la seule colonne grandeur. Lues par
# cle_naturelle_marge(), par le contrôle de la table après marge et par les
# tests d'unicité.
CLES_NATURELLES_MARGE <- list(marge = character(0), tables = character(0), valeurs_marge = "age",
                              facteurs = c("age", "taux"), quantile = character(0))
CLE_STATUTS_MARGE <- "grandeur"

# Clé naturelle de l'élément `element` (nom de CLES_NATURELLES_MARGE, ou
# "statuts") sous les clés `cles` de x$table. Rend un vecteur de noms de
# colonnes.
cle_naturelle_marge <- function(element, cles) {
  if (identical(element, "statuts")) return(CLE_STATUTS_MARGE)
  if (!(length(element) == 1L && element %in% names(CLES_NATURELLES_MARGE)))
    stop("cle_naturelle_marge() : \u00e9l\u00e9ment hors de CLES_NATURELLES_MARGE (erreur de programmation).", call. = FALSE)
  c(cles, CLES_NATURELLES_MARGE[[element]])
}

# Statut de la table après la marge par quantile (#531 ; texte d'actuary-approfondi,
# visé par regulatory-approfondi, 28/12/2026, 2.8) : ligne qx_apres des statuts de
# l'étape, et sorties de la table (SORTIES_TABLE_APRES_MARGE).
STATUT_TABLE_MARGE_QUANTILE <- paste(
  "transformation d\u00e9terministe de la table avant marge par un facteur calcul\u00e9, lui-m\u00eame affect\u00e9 d'une erreur",
  "Monte-Carlo ; ce n'est ni une estimation de la loi de la transition, ni, en g\u00e9n\u00e9ral, une borne des q_x \u00e2ge par \u00e2ge")

# Sorties de la table après marge (ADR 0024, point 3.6) : mêmes sorties,
# natures, pas et règles de passage que SORTIES_TABLE_FINALE ; domaine et
# statut propres, un jeu par échelle (« après marge ») ; aucune troisième
# ligne (intensite_analytique NULL sous une marge non neutre). Le statut de
# chaque ligne est complété dans table_finale(), troisième passage, par celui
# de la même sortie de la table avant marge (décision du mainteneur du
# 13/12/2026 sur #530, option a) ; sous une marge neutre, table/sorties est
# celle de la table avant marge, inchangée.
SORTIES_TABLE_APRES_MARGE <- local({
  domaine <- "\u00e2ges entiers de la table apr\u00e8s marge : ceux de la table avant marge, inchang\u00e9s"
  commun <- paste("transformation d\u00e9terministe de la table avant marge (etapes/marge/resultat/valeurs_marge,",
                  "colonne qx_avant) : r\u00e9sultat exact en arithm\u00e9tique exacte, approximation num\u00e9rique en double",
                  "pr\u00e9cision ; ce n'est plus une estimation de la loi de la transition, mais un \u00e9cart d\u00e9clar\u00e9 \u00e0",
                  "cette estimation, k \u00e9tant une convention de l'utilisateur (table/marge) ; la colonne etat dit",
                  "d'o\u00f9 vient la valeur avant marge (estim\u00e9e, remplac\u00e9e, extrapol\u00e9e, fin de table) ;",
                  "l'incertitude d'estimation de la table avant marge se transmet \u00e0 q'_x, sans \u00eatre quantifi\u00e9e",
                  "(aucun intervalle)")
  commun_quantile <- paste(STATUT_TABLE_MARGE_QUANTILE,
                           "; \u00e0 facteur donn\u00e9, r\u00e9sultat exact en arithm\u00e9tique exacte, approximation num\u00e9rique en",
                           "double pr\u00e9cision ; statut du facteur : etapes/marge/resultat/statuts ; aucun intervalle",
                           "sur q'_x ; la colonne etat dit d'o\u00f9 vient la valeur avant marge (estim\u00e9e, remplac\u00e9e,",
                           "extrapol\u00e9e, fin de table)")
  statut_qx <- c(
    qx = paste("table apr\u00e8s marge, \u00e9chelle qx : q'_x = min(k q_x, 1), k facteur d\u00e9clar\u00e9 de la table ; r\u00e8gle",
               "plafonnement_un (\u00e2ge o\u00f9 k q_x >= 1 en double pr\u00e9cision : q'_x = 1, \u00e9tat de marge plafonnee) ;",
               "q_x = 1 conserv\u00e9 ; k = 1 : copie de q_x, sans calcul ;", commun),
    intensite = paste("table apr\u00e8s marge, \u00e9chelle intensite : q'_x = 1 \u2212 (1 \u2212 q_x)^k, calcul\u00e9",
                      "\u2212expm1(k log1p(\u2212q_x)), soit m'_x = k m_x sous la r\u00e8gle unique du moteur ; q_x = 1",
                      "conserv\u00e9 ; q'_x peut valoir 1 par arrondi en double pr\u00e9cision (\u00e9tat de marge",
                      "arrondie_un) ; k = 1 : copie de q_x, sans calcul ;", commun),
    intensite_quantile = paste("table apr\u00e8s marge, \u00e9chelle intensite, facteur calcul\u00e9 : q'_x = 1 \u2212 (1 \u2212 q_x)^k, calcul\u00e9",
                               "\u2212expm1(k log1p(\u2212q_x)), soit m'_x = k m_x sous la r\u00e8gle unique du moteur ; q_x = 1",
                               "conserv\u00e9 ; q'_x peut valoir 1 par arrondi en double pr\u00e9cision (\u00e9tat de marge",
                               "arrondie_un) ; k = 1 : copie de q_x, sans calcul ;", commun_quantile))
  statut_intensite <- paste(
    "image de q'_x par la r\u00e8gle unique du moteur (m'_x = \u2212ln(1 \u2212 q'_x), calcul\u00e9e par log1p) ; sous",
    "l'\u00e9chelle intensite, \u00e9gale \u00e0 k m_x \u00e0 l'arrondi pr\u00e8s, non au bit pr\u00e8s ; +\u221e l\u00e0 o\u00f9 q'_x vaut 1 : \u00e0 \u03c9",
    "(convention q_\u03c9 = 1), \u00e0 un q = 1 conserv\u00e9, \u00e0 un \u00e2ge plafonn\u00e9 (\u00e9chelle qx) ou arrondi \u00e0 1 (\u00e9chelle",
    "intensite) ; la loi analytique de la fermeture n'est pas restitu\u00e9e (intensite_analytique NULL ; elle",
    "reste dans etapes/fermeture/resultat)")
  sapply(ECHELLES_MARGE, function(e) {
    s <- SORTIES_TABLE_FINALE
    s$domaine <- c(domaine, paste(domaine, "; force constante sur chaque \u00e2ge [x, x + 1)"))
    s$statut <- c(statut_qx[[e]], statut_intensite)
    s
  }, simplify = FALSE)
})

# Règles nommées de l'étape (ADR 0024, point 5.1), restituées dans
# etapes/marge/parametres/regles : règle de l'échelle déclarée,
# plafonnement_un sous qx, q = 1 conservé, copie à k = 1, convention R1 si une
# table n'est pas fermée. Textes à viser par actuary. Sous la marge par quantile :
# règle echelle_intensite_quantile (ADR 0024, annotation du 28/12/2026, (i)) et
# règle de copie propre, la marge y étant non neutre même à k = 1 ((e)).
REGLES_MARGE <- c(
  echelle_qx = paste("\u00e9chelle qx : q'_x = min(k q_x, 1), un facteur k par table de x$table, uniforme sur tous ses",
                     "\u00e2ges, zone ferm\u00e9e comprise"),
  echelle_intensite = paste("\u00e9chelle intensite : q'_x = \u2212expm1(k log1p(\u2212q_x)), soit m'_x = k m_x (force",
                            "constante sur chaque \u00e2ge entier, r\u00e8gle unique du moteur), un facteur k par table de",
                            "x$table, uniforme sur tous ses \u00e2ges, zone ferm\u00e9e comprise"),
  echelle_intensite_quantile = paste(
    "\u00e9chelle intensite, facteur calcul\u00e9 : m'_x = k m_x, k solution de G(k) = Q, o\u00f9 G est la rente d\u00e9clar\u00e9e de la table",
    "apr\u00e8s marge et Q son quantile de type 7 dans les r\u00e9plications utiles, au niveau p (risque de long\u00e9vit\u00e9) ou 1 \u2212 p",
    "(risque de d\u00e9c\u00e8s) ; dichotomie sur ln k, arr\u00eat\u00e9e \u00e0 l'\u00e9galit\u00e9 en double pr\u00e9cision ou \u00e0 une largeur de 1e-14"),
  plafonnement_un = paste("plafonnement_un (\u00e9chelle qx) : un \u00e2ge o\u00f9 k q_x >= 1, \u00e9valu\u00e9 en double pr\u00e9cision, prend",
                          "q'_x = 1 (\u00e9tat de marge plafonnee) ; \u00e2ges restitu\u00e9s (table/marge,",
                          "etapes/marge/resultat/tables), ni refus ni avertissement"),
  un_conserve = paste("q_x = 1 conserv\u00e9 sous les deux \u00e9chelles (q_\u03c9 = 1 d'une table ferm\u00e9e, ou q = 1 d'un \u00e2ge",
                      "estim\u00e9) : \u00e9tat de marge un_conserve"),
  copie_facteur_un = paste("k = 1 exactement : q'_x est une copie de q_x, sans calcul (\u00e9tat de marge inchangee \u00e0",
                           "tous les \u00e2ges) ; la marge est neutre si et seulement si tous les facteurs valent 1"),
  copie_facteur_un_quantile = paste("k = 1 exactement : q'_x est une copie de q_x, sans calcul (\u00e9tat de marge",
                                    "inchangee \u00e0 tous les \u00e2ges) ; la marge par quantile reste non neutre"),
  convention_r1 = paste("table non ferm\u00e9e (derni\u00e8re ligne qui n'est pas \u00e0 l'\u00e9tat fin_de_table) : esp\u00e9rances de vie",
                        "et facteurs de rente lus sous la convention R1 de facteur_rente(), avant comme apr\u00e8s la marge",
                        "(somme arr\u00eat\u00e9e au dernier \u00e2ge \u00e0 valeur, \u00e2ge qui suit le dernier q_x, terme compris, sans terme",
                        "au-del\u00e0, soit exactement les grandeurs d'une table o\u00f9 q vaudrait 1 \u00e0 cet \u00e2ge) ; survie au dernier",
                        "\u00e2ge restitu\u00e9e (survie_derniere_avant, survie_derniere_apres)"))

# Statuts (E2.20) des grandeurs de l'étape (ADR 0024, point 16) : textes du
# module, propres à la marge (décision du mainteneur du 13/12/2026 sur #530 :
# ils ne reprennent plus mot pour mot STATUTS_COMPARAISON, sauf convention_r1,
# inchangée) ; qx_avant renvoie au statut de la table avant marge, repris
# dans table/sorties (table_finale(), troisième passage).
STATUTS_MARGE <- local({
  l <- list(
    c("facteur_marge", paste("k, facteur de marge de la table : convention de l'utilisateur, d\u00e9clar\u00e9e",
                             "dans le plan avec sa provenance (provenance_facteur), sans statut statistique")),
    c("qx_avant", paste("copie de la table avant marge (table finale que rendrait le m\u00eame plan sans l'\u00e9tape",
                        "marge) ; recopie exacte ; son statut (\u00e9tape productrice, fermeture ; sous la voie A, table",
                        "unique construite par l'outil par combinaison des tables finales par sexe) est celui de",
                        "table/sorties sous une marge neutre, et y est repris \u00e0 la suite du statut de la marge sous une",
                        "marge non neutre ; sur la population regroup\u00e9e (voie B), ce statut est celui de l'\u00e9tape",
                        "productrice et de la fermeture, la population regroup\u00e9e \u00e9tant d\u00e9crite par le statut",
                        "\u00ab table \u00bb de etapes/table_unique/parametres")),
    c("qx_apres", paste("transformation d\u00e9terministe de la table avant marge par la r\u00e8gle de l'\u00e9chelle d\u00e9clar\u00e9e :",
                        "r\u00e9sultat exact en arithm\u00e9tique exacte, approximation num\u00e9rique en double pr\u00e9cision ; ce",
                        "n'est plus une estimation de la loi de la transition, mais un \u00e9cart d\u00e9clar\u00e9 \u00e0 cette",
                        "estimation ; l'incertitude d'estimation de la table avant marge se transmet aux q apr\u00e8s",
                        "marge, sans \u00eatre quantifi\u00e9e (aucun intervalle)")),
    c("facteurs_esperances_ecarts", paste(
      "calcul d\u00e9terministe \u00e0 partir des q_x avant et apr\u00e8s marge (somme finie, facteur_rente()) : r\u00e9sultat",
      "exact en arithm\u00e9tique exacte, approximation num\u00e9rique en double pr\u00e9cision ; grandeurs avant marge :",
      "statut de qx_avant ; grandeurs apr\u00e8s marge : statut de qx_apres (\u00e9cart d\u00e9clar\u00e9 \u00e0 l'estimation, non",
      "estimation) ; \u00e9carts (apr\u00e8s \u2212 avant) et rapports (apr\u00e8s / avant, NA si l'avant vaut 0) : effet de la",
      "marge d\u00e9clar\u00e9e sur la table avant marge, non estimation d'un effet ; aucun intervalle ; convention",
      "continu et e\u030a_x : force constante sur chaque \u00e2ge entier, hypoth\u00e8se et non estimation")),
    c("convention_r1", paste("convention de l'outil, non estimation ; rend exactement les facteurs d'une table o\u00f9 q",
                             "vaudrait 1 au dernier \u00e2ge \u00e0 valeur ; l_L/l_x mesure la troncature")))
  data.frame(grandeur = vapply(l, `[`, "", 1L), statut = vapply(l, `[`, "", 2L), stringsAsFactors = FALSE)
})

# Statuts (E2.20) des colonnes de resultat$quantile propres à la marge par quantile
# (#531 ; textes d'actuary-approfondi, 29/12/2026), ajoutés à ceux de l'étape.
# grandeur_avant et grandeur_apres : ligne facteurs_esperances_ecarts.
STATUTS_GRANDEURS_MARGE_QUANTILE <- data.frame(
  grandeur = c("grandeur_quantile", "ecart_type_grandeur", "emc_grandeur", "emc_facteur", "masse_quantile"),
  statut = c(
    paste("quantile de type 7 de la rente d\u00e9clar\u00e9e entre les U r\u00e9plications utiles, au niveau p (risque de long\u00e9vit\u00e9) ou",
          "1 \u2212 p (risque de d\u00e9c\u00e8s) : cible du calage, que grandeur_apres atteint aux arrondis pr\u00e8s ; m\u00eame statut que le",
          "facteur (facteur_marge)"),
    paste("\u00e9cart type (diviseur U \u2212 1) de la rente d\u00e9clar\u00e9e entre les U r\u00e9plications utiles : erreur type d'estimation de",
          "la rente avant marge ; m\u00eame statut que le facteur (facteur_marge) ; son erreur Monte-Carlo n'est pas restitu\u00e9e ;",
          "la marge ne s'en d\u00e9duit pas"),
    paste("erreur Monte-Carlo, due au nombre de r\u00e9plications, du quantile Q(r) de la rente, r = p ou 1 \u2212 p :",
          "[Q(r + d) \u2212 Q(r \u2212 d)] / 2, d = racine de p (1 \u2212 p) / U ; asymptotique quand U cro\u00eet ; distincte de l'erreur",
          "d'estimation"),
    paste("erreur Monte-Carlo du facteur : demi-\u00e9cart entre les facteurs cal\u00e9s sur Q(r + d) et sur Q(r \u2212 d) ;",
          "asymptotique quand U cro\u00eet ; distincte de l'erreur d'estimation ; NA si l'un de ces deux facteurs n'existe",
          "pas, faute de solution entre exp(\u221232) et exp(32) : l'erreur n'est alors pas calcul\u00e9e, elle n'est pas nulle"),
    paste("masse_min et masse_max : part de la loi bootstrap, r\u00e9plications refus\u00e9es comprises, o\u00f9 la rente d\u00e9clar\u00e9e ne",
          "d\u00e9passe pas son quantile (risque de long\u00e9vit\u00e9) ou ne lui est pas inf\u00e9rieure (risque de d\u00e9c\u00e8s) : de p (1 \u2212 f) \u00e0",
          "p (1 \u2212 f) + f, f part des r\u00e9plications refus\u00e9es. Encadrement o\u00f9 la part des r\u00e9plications utiles est prise \u00e9gale",
          "\u00e0 p : \u00e0 l'erreur Monte-Carlo du quantile pr\u00e8s, et hors du cas o\u00f9 des rentes se r\u00e9p\u00e8tent ; f y est estim\u00e9e")),
  stringsAsFactors = FALSE)

# Statuts de l'étape sous la marge par quantile (#531) : ceux de STATUTS_MARGE, où
# facteur_marge et qx_apres (textes d'actuary-approfondi, visés par
# regulatory-approfondi, 28/12/2026, 2.7 et 2.8), qx_avant et
# facteurs_esperances_ecarts (textes d'actuary-approfondi, 29/12/2026) ont une
# variante, puis STATUTS_GRANDEURS_MARGE_QUANTILE. `age`, `duree`, `taux`,
# `convention`, `risque` : rente et risque déclarés ; `critere_lissage` : du plan,
# NULL sans étape lissage ; sous la LAML, complément propre à la marge.
statuts_marge_quantile <- function(age, duree, taux, convention, risque, critere_lissage) {
  s <- STATUTS_MARGE
  s$statut[s$grandeur == "facteur_marge"] <- paste(c(
    formuler(paste(
      "k, facteur calcul\u00e9 par l'outil : il multiplie l'intensit\u00e9 de la table de sorte que la rente d\u00e9clar\u00e9e (\u00e2ge %s, dur\u00e9e",
      "%s, taux %s, convention de paiement %s) atteigne, apr\u00e8s marge, son quantile de niveau p sous le risque de",
      "long\u00e9vit\u00e9, 1 \u2212 p sous le risque de d\u00e9c\u00e8s, dans les r\u00e9plications utiles du bootstrap par t\u00eates (contrats \u00e0 d\u00e9faut) ;",
      "p est le niveau d\u00e9clar\u00e9 de la table, le risque d\u00e9clar\u00e9 est : %s. La rente ainsi atteinte est une borne percentile",
      "unilat\u00e9rale. Statut asymptotique quand le nombre d'unit\u00e9s tir\u00e9es cro\u00eet, \u00e0 m\u00e9thode, plage et param\u00e8tre de lissage",
      "fix\u00e9s ; calcul\u00e9 par simulation, erreur Monte-Carlo restitu\u00e9e \u00e0 part ; niveau non garanti. Le quantile n'est cal\u00e9",
      "que pour cette rente et pour cette table : en g\u00e9n\u00e9ral, il ne se transpose ni \u00e0 une autre rente, ni \u00e2ge par \u00e2ge, ni",
      "\u00e0 l'ensemble des tables. Il est conditionnel \u00e0 l'acceptation du plan, aux exclusions et aux contr\u00f4les des donn\u00e9es ;",
      "il suppose les unit\u00e9s tir\u00e9es (t\u00eates, contrats \u00e0 d\u00e9faut) ind\u00e9pendantes et la censure non informative. Il ne couvre",
      "pas : le biais de lissage ; l'\u00e9cart de forme du positionnement et l'erreur de la table de r\u00e9f\u00e9rence ; le choix de",
      "la loi de fermeture, de ses \u00e2ges et de ses param\u00e8tres d\u00e9clar\u00e9s ; l'\u00e9cart entre le portefeuille observ\u00e9 et les",
      "engagements auxquels la table s'applique ; l'\u00e9volution future des taux ; les fluctuations futures des d\u00e9c\u00e8s. Ce",
      "facteur n'est ni la marge de risque, ni un choc du capital de solvabilit\u00e9 requis. Sens neutre : facteur \u00e9gal \u00e0 1,",
      "table inchang\u00e9e ; la marge par quantile reste non neutre au sens d'E2.16."),
      citer(nombre_a_virgule(age)), citer(libelle_duree_marge(duree)), citer(nombre_a_virgule(taux)), citer(convention),
      citer(libelle_risque_marge(risque))),
    if (identical(critere_lissage, "laml"))
      texte_moteur(paste("Param\u00e8tre de lissage rechoisi \u00e0 chaque r\u00e9plication : aucun r\u00e9sultat asymptotique n'est invoqu\u00e9, et",
                         "la couverture de la marge n'a pas \u00e9t\u00e9 mesur\u00e9e sous ce r\u00e9glage."))), collapse = " ")
  s$statut[s$grandeur == "qx_apres"] <- STATUT_TABLE_MARGE_QUANTILE
  s$statut[s$grandeur == "qx_avant"] <- paste(
    "copie de la table avant marge (table finale que rendrait le m\u00eame plan sans l'\u00e9tape marge) ; recopie exacte ;",
    "son statut (\u00e9tape productrice, fermeture ; sous la voie A, table unique construite par l'outil par",
    "combinaison des tables finales par sexe) est repris dans table/sorties, \u00e0 la suite du statut de la table",
    "apr\u00e8s marge, ou seul si tous les facteurs calcul\u00e9s valent exactement 1 ; sur la population regroup\u00e9e (voie",
    "B), ce statut est celui de l'\u00e9tape productrice et de la fermeture, la population regroup\u00e9e \u00e9tant d\u00e9crite par",
    "le statut \u00ab table \u00bb de etapes/table_unique/parametres")
  s$statut[s$grandeur == "facteurs_esperances_ecarts"] <- paste(
    "calcul d\u00e9terministe \u00e0 partir des q_x avant et apr\u00e8s marge (somme finie, facteur_rente()) : \u00e0 ces q_x donn\u00e9s,",
    "r\u00e9sultat exact en arithm\u00e9tique exacte, approximation num\u00e9rique en double pr\u00e9cision ; grandeurs avant marge :",
    "statut de qx_avant ; grandeurs apr\u00e8s marge : statut de qx_apres (transformation par un facteur calcul\u00e9, non",
    "estimation) ; seule la rente d\u00e9clar\u00e9e pour le calage est amen\u00e9e \u00e0 son quantile : en g\u00e9n\u00e9ral, les autres",
    "facteurs de rente et les esp\u00e9rances de vie apr\u00e8s marge n'atteignent pas le leur ; \u00e9carts (apr\u00e8s \u2212 avant) et",
    "rapports (apr\u00e8s / avant, NA si l'avant vaut 0) : effet de la marge par quantile sur la table avant marge,",
    "non estimation d'un effet ; aucun intervalle ; l'erreur Monte-Carlo du facteur se transmet aux grandeurs",
    "apr\u00e8s marge, aux \u00e9carts et aux rapports, et n'est restitu\u00e9e que pour la rente de calage",
    "(etapes/marge/resultat/quantile) ; convention continu et e\u030a_x : force constante sur chaque \u00e2ge entier,",
    "hypoth\u00e8se et non estimation")
  rbind(s, STATUTS_GRANDEURS_MARGE_QUANTILE)
}

# Durée (numeric(0) : viagère) et risque déclarés de la marge par quantile, en
# toutes lettres dans un texte.
libelle_duree_marge <- function(duree) {
  if (!length(duree)) return(formuler("viag\u00e8re"))
  if (duree == 1) formuler("1 an") else formuler("%s ans", citer(nombre_a_virgule(duree)))
}
libelle_risque_marge <- function(risque)
  if (risque == "longevite") formuler("long\u00e9vit\u00e9") else formuler("d\u00e9c\u00e8s")

# Transformation d'une suite de q_x par une marge (ADR 0024, point 3.2 ;
# M913, M915) : fonction pure, une seule définition. qx : double fini dans
# [0, 1] ; facteur : k, double fini > 0 ; echelle : chaîne de ECHELLES_MARGE.
# Règles : k = 1 exactement -> copie de qx, sans calcul ; q = 1 conservé
# sous les deux échelles ; échelle qx : min(k q, 1) ; échelle intensite :
# -expm1(k log1p(-q)) ; q = 0 donne 0 (et non -0) sous les deux échelles.
# Rend list(qx = q', etat = état de marge de chaque âge, ETATS_MARGE, ordre
# de priorité du point 3.2). Une entrée invalide est une erreur de
# programmation (le plan est validé avant).
appliquer_marge <- function(qx, facteur, echelle) {
  if (!(is.double(qx) && !anyNA(qx) && all(qx >= 0 & qx <= 1)) ||
      !(is.double(facteur) && length(facteur) == 1L && is.finite(facteur) && facteur > 0) ||
      !(is.character(echelle) && length(echelle) == 1L && echelle %in% ECHELLES_MARGE))
    stop("appliquer_marge() : qx, facteur ou echelle hors du domaine (erreur de programmation).", call. = FALSE)
  E <- ETATS_MARGE
  if (facteur == 1) return(list(qx = qx, etat = rep(E[["inchangee"]], length(qx))))
  un <- qx == 1
  etat <- rep(E[["transformee"]], length(qx))
  if (echelle == "qx") {
    kq <- facteur * qx
    q <- pmin(kq, 1)
    etat[!un & kq >= 1] <- E[["plafonnee"]]
  } else {
    q <- -expm1(facteur * log1p(-qx))
    etat[!un & q == 1] <- E[["arrondie_un"]]
  }
  q[un] <- 1
  q[qx == 0] <- 0
  etat[un] <- E[["un_conserve"]]
  list(qx = q, etat = etat)
}

# Valeurs des clés d'une table de x$table (`cle` : clés de segmentation
# jointes par "\r", rôles `roles` de x$table$cles hors transition), en
# character nommé par rôle, citées dans un message par
# libelle_segment_fermeture().
valeurs_table_marge <- function(roles, cle) {
  v <- if (length(roles)) strsplit(cle, "\r", fixed = TRUE)[[1L]] else character(0)
  names(v) <- roles
  v
}

# Contrôle du gouvernant `echelle` de l'étape `marge`, appelé par valider_plan()
# avant controler_parametres_condition() (ADR 0024, annotation du 28/12/2026, (b) ;
# précédent : controler_methode_fermeture_comparaison()) : chaîne unique de
# ECHELLES_MARGE, sinon refus marge_echelle_invalide (module fermeture). Rend TRUE,
# invisible.
controler_echelle_marge <- function(echelle) {
  if (!forme_exacte(echelle, "character") || length(echelle) != 1L || is.na(echelle) || !(echelle %in% ECHELLES_MARGE))
    refuser("fermeture", "marge_echelle_invalide",
            formuler(paste("Marge : l'\u00e9chelle (echelle) doit \u00eatre une cha\u00eene unique, sans attribut, prise dans %s,",
                           "sans d\u00e9faut : qx (q' = min(k q, 1), r\u00e8gle plafonnement_un), intensite (m' = k m) ou",
                           "intensite_quantile (m' = k m, k calcul\u00e9 d'apr\u00e8s les r\u00e9plications de l'\u00e9tape incertitude)."),
                     liste_guillemets(ECHELLES_MARGE)),
            list(echelle = echelle))
  invisible(TRUE)
}

# Contrôle croisé de la marge par quantile et du nombre de réplications de l'étape
# `incertitude` (ADR 0024, annotation du 28/12/2026, (b) ; spécification de #531,
# § 5), valeurs contrôlées avant : au moins 10 réplications attendues au-delà du
# plus grand des niveaux déclarés (REPLICATIONS_AU_DELA) ; sinon refus
# marge_quantile_replications_insuffisantes (module fermeture), qui cite le
# minimum ou, s'il dépasse le maximum admis, le plus haut niveau à déclarer. Rend
# TRUE, invisible.
controler_replications_marge <- function(quantile_niveau, replications) {
  p <- max(quantile_niveau)
  if (replications * (1 - p) >= REPLICATIONS_AU_DELA) return(invisible(TRUE))
  minimum <- ceiling(REPLICATIONS_AU_DELA / (1 - p))
  refuser("fermeture", "marge_quantile_replications_insuffisantes",
          if (minimum > REPLICATIONS_INCERTITUDE[["max"]])
            formuler(paste("Marge par quantile : le niveau d\u00e9clar\u00e9 demande plus de 100 000 r\u00e9plications, maximum admis de",
                           "l'\u00e9tape incertitude, pour en laisser 10 au-del\u00e0 du quantile : d\u00e9clarer un niveau d'au plus",
                           "0,9999."))
          else
            formuler(paste("Marge par quantile : au niveau %s, %.0f r\u00e9plications de l'\u00e9tape incertitude en laissent moins",
                           "de 10 au-del\u00e0 du quantile : en d\u00e9clarer au moins %.0f."),
                     citer(nombre_a_virgule(p)), replications, minimum),
          list(quantile_niveau = p, replications = replications, minimum = minimum))
}

# Contrôle des paramètres de l'étape `marge` sur le plan seul (ADR 0024,
# points 2.1, 2.4 et 11 ; les noms, la présence et `echelle` sont contrôlés
# avant, par valider_plan()), dans l'ordre, premier défaut :
#   marge_tables_invalides (désignateurs cle_sexe, cle_segment : vecteurs
#     character sans attribut, sans NA, d'éléments non vides ; un élément par
#     table si le rôle est une clé de x$table déduite du plan (`cles`,
#     cles_table_plan(), module construire_table), character(0) sinon ;
#     modalités de sexe de MODALITES_SEXE ; aucune table en double ; facteur (ou
#     quantile_niveau sous la marge par quantile) et provenance_facteur de
#     longueur T, nombre de tables déclarées, T = 1 sans désignateur ; aucun
#     recyclage) ;
#   marge_facteur_invalide (double sans attribut, fini, strictement positif ;
#     1 admis), ou, sous la marge par quantile (#531 ; ADR 0024, annotation du
#     28/12/2026, (a) et (g)) :
#   marge_quantile_niveau_invalide (double sans attribut, 0,5 < p < 1) ;
#   marge_quantile_risque_invalide (chaîne unique de RISQUES_MARGE_QUANTILE) ;
#   marge_quantile_grandeur_invalide (quantile_age, entier unique positif ou nul ;
#     quantile_duree, numeric(0) ou entier unique >= 1 ; quantile_taux, unique,
#     fini, >= 0) ;
#   marge_provenance_absente (character sans attribut, ni NA, ni vide, ni
#     fait de seuls blancs) ;
#   marge_taux_invalides (double sans attribut, non vide, fini, >= 0,
#     strictement croissant) ;
#   marge_convention_invalide (chaîne unique de CONVENTIONS_PAIEMENT_MARGE).
# Module fermeture. Rend TRUE, invisible.
controler_parametres_marge <- function(echelle, cle_sexe, cle_segment, facteur, provenance_facteur, taux_techniques,
                                       convention_paiement, cles, quantile_niveau = NULL, quantile_risque = NULL,
                                       quantile_age = NULL, quantile_duree = NULL, quantile_taux = NULL) {
  quantile <- marge_par_quantile(echelle)
  roles <- names(DESIGNATEURS_FERMETURE)
  des <- list(cle_sexe, cle_segment)
  defauts <- character(0)
  formes <- vapply(des, function(v) forme_exacte(v, "character") && !anyNA(v) && all(nzchar(v)), NA)
  presents <- logical(length(roles))
  if (!all(formes)) {
    defauts <- formuler("vecteur character sans attribut, sans NA, d'\u00e9l\u00e9ments non vides attendu pour %s",
                        liste_guillemets(DESIGNATEURS_FERMETURE[!formes]))
  } else {
    dans <- roles %in% cles
    n_des <- lengths(des)
    trop <- !dans & n_des > 0L
    if (any(trop))
      defauts <- c(defauts, formuler("d\u00e9signateur(s) %s non vide(s) pour un r\u00f4le qui n'est pas une cl\u00e9 de x$table",
                                     liste_guillemets(DESIGNATEURS_FERMETURE[trop])))
    vides <- dans & n_des == 0L
    if (any(vides))
      defauts <- c(defauts, formuler("d\u00e9signateur(s) %s vide(s) pour un r\u00f4le qui est une cl\u00e9 de x$table",
                                     liste_guillemets(DESIGNATEURS_FERMETURE[vides])))
    presents <- dans & n_des > 0L
    if (length(unique(n_des[presents])) > 1L) {
      defauts <- c(defauts, formuler("longueurs diff\u00e9rentes (%s)",
                                     paste(formuler("\u00ab %s \u00bb : %d", citer(unname(DESIGNATEURS_FERMETURE[presents])),
                                                    n_des[presents]), collapse = ", ")))
    } else if (any(presents)) {
      tuples <- do.call(paste, c(unname(des[presents]), list(sep = "\r")))
      doubles <- which(duplicated(tuples))
      if (length(doubles))
        defauts <- c(defauts, formuler("table(s) d\u00e9clar\u00e9e(s) plusieurs fois (position(s) %s)",
                                       paste(formuler("%d", doubles), collapse = ", ")))
    }
    if (presents[1L]) {
      hors <- unique(cle_sexe[!(cle_sexe %in% MODALITES_SEXE)])
      if (length(hors))
        defauts <- c(defauts, formuler("modalit\u00e9(s) de sexe %s hors de %s", liste_guillemets(hors),
                                       liste_guillemets(MODALITES_SEXE)))
    }
  }
  if (!length(defauts)) {
    k <- if (any(presents)) length(des[presents][[1L]]) else 1L
    # Longueur d'un paramètre de type faux non comparée ici : son type est
    # refusé sous son propre motif (règle commune, #23).
    par_table <- if (quantile) quantile_niveau else facteur
    longueurs <- c(facteur = if (forme_exacte(par_table, "double")) length(par_table) else k,
                   provenance_facteur = if (forme_exacte(provenance_facteur, "character")) length(provenance_facteur)
                                        else k)
    if (quantile) names(longueurs)[1L] <- "quantile_niveau"
    if (any(longueurs != k))
      defauts <- formuler("le(s) param\u00e8tre(s) %s doit(vent) porter une valeur par table d\u00e9clar\u00e9e (%d) ; aucune valeur n'est \u00e9tendue d'une table \u00e0 l'autre",
                          liste_guillemets(names(longueurs)[longueurs != k]), k)
  }
  if (length(defauts))
    refuser("fermeture", "marge_tables_invalides",
            formuler(paste("Marge : tables d\u00e9clar\u00e9es (cle_sexe, cle_segment, %s, provenance_facteur) invalides :",
                           "%s. Les cl\u00e9s de x$table d\u00e9duites du plan sont %s ; un d\u00e9signateur par r\u00f4le : un \u00e9l\u00e9ment par",
                           "table si le r\u00f4le est une cl\u00e9 de x$table, character(0) sinon (sous l'\u00e9tape table_unique,",
                           "sexe n'est pas une cl\u00e9) ; chaque table une seule fois."),
                     if (quantile) "quantile_niveau" else "facteur", paste(defauts, collapse = " ; "),
                     liste_guillemets(cles)),
            list(cle_sexe = cle_sexe, cle_segment = cle_segment, cles = cles))
  if (quantile) {
    if (!forme_exacte(quantile_niveau, "double") || anyNA(quantile_niveau) ||
        !all(quantile_niveau > 0.5 & quantile_niveau < 1))
      refuser("fermeture", "marge_quantile_niveau_invalide",
              formuler(paste("Marge par quantile : le niveau (quantile_niveau) doit \u00eatre un vecteur double, sans attribut, de",
                             "valeurs strictement comprises entre 0,5 et 1, une par table. C'est un niveau de prudence : le",
                             "c\u00f4t\u00e9 prudent est donn\u00e9 par quantile_risque (longevite : quantile p de la rente d\u00e9clar\u00e9e ;",
                             "deces : quantile 1 \u2212 p).")),
              list(quantile_niveau = quantile_niveau))
    if (!forme_exacte(quantile_risque, "character") || length(quantile_risque) != 1L ||
        !(quantile_risque %in% RISQUES_MARGE_QUANTILE))
      refuser("fermeture", "marge_quantile_risque_invalide",
              formuler(paste("Marge par quantile : le risque (quantile_risque) doit \u00eatre une cha\u00eene unique, sans attribut,",
                             "prise dans %s, sans d\u00e9faut."),
                       liste_guillemets(RISQUES_MARGE_QUANTILE)),
              list(quantile_risque = quantile_risque))
    if (!valeurs_entieres_double(quantile_age) || length(quantile_age) != 1L || quantile_age < 0 ||
        !valeurs_entieres_double(quantile_duree) || length(quantile_duree) > 1L || any(quantile_duree < 1) ||
        !forme_exacte(quantile_taux, "double") || length(quantile_taux) != 1L || !is.finite(quantile_taux) ||
        quantile_taux < 0)
      refuser("fermeture", "marge_quantile_grandeur_invalide",
              formuler(paste("Marge par quantile : la rente de calage est d\u00e9clar\u00e9e par un \u00e2ge (quantile_age), nombre double",
                             "unique, entier, positif ou nul, par une dur\u00e9e en ann\u00e9es (quantile_duree), numeric(0) pour une",
                             "rente viag\u00e8re ou nombre double unique, entier, au moins \u00e9gal \u00e0 1, et par un taux",
                             "(quantile_taux), nombre double unique, fini, positif ou nul ; tous sans attribut, sans",
                             "d\u00e9faut.")),
              list(quantile_age = quantile_age, quantile_duree = quantile_duree, quantile_taux = quantile_taux))
  } else if (!forme_exacte(facteur, "double") || anyNA(facteur) || !all(is.finite(facteur)) || any(facteur <= 0))
    refuser("fermeture", "marge_facteur_invalide",
            formuler(paste("Marge : le facteur (facteur) doit \u00eatre un vecteur double, sans attribut, de valeurs finies",
                           "strictement positives, une par table (k = 1 : marge neutre pour cette table ; k < 1 :",
                           "abattement ; k > 1 : majoration).")),
            list(facteur = facteur))
  en_defaut <- if (!forme_exacte(provenance_facteur, "character")) seq_len(k) else
    which(is.na(provenance_facteur) | grepl("^[ \t\r\n]*$", provenance_facteur, useBytes = TRUE))
  if (length(en_defaut))
    refuser("fermeture", "marge_provenance_absente",
            formuler(paste("Marge : la provenance %s (provenance_facteur) est un texte libre obligatoire,",
                           "une par table, ni NA, ni vide, ni fait de seuls blancs ; en d\u00e9faut \u00e0 la position %s."),
                     if (quantile) formuler("du niveau, du risque et de la rente d\u00e9clar\u00e9s") else "du facteur",
                     paste(formuler("%d", en_defaut), collapse = ", ")),
            list(positions = en_defaut))
  if (!forme_exacte(taux_techniques, "double") || !length(taux_techniques) || anyNA(taux_techniques) ||
      !all(is.finite(taux_techniques)) || any(taux_techniques < 0) || any(diff(taux_techniques) <= 0))
    refuser("fermeture", "marge_taux_invalides",
            formuler(paste("Marge : les taux techniques de la restitution de l'effet (taux_techniques) doivent former",
                           "un vecteur double non vide de valeurs finies, positives ou nulles (i >= 0), strictement",
                           "croissantes (aucun tri n'est fait), communs \u00e0 toutes les tables.")),
            list(taux_techniques = taux_techniques))
  if (!forme_exacte(convention_paiement, "character") || length(convention_paiement) != 1L ||
      is.na(convention_paiement) || !(convention_paiement %in% CONVENTIONS_PAIEMENT_MARGE))
    refuser("fermeture", "marge_convention_invalide",
            formuler(paste("Marge : la convention de paiement du facteur de rente (convention_paiement) doit \u00eatre",
                           "une cha\u00eene unique, sans attribut, prise dans %s, sans d\u00e9faut."),
                     liste_guillemets(CONVENTIONS_PAIEMENT_MARGE)),
            list(convention_paiement = convention_paiement))
  invisible(TRUE)
}

# Grandeurs de l'effet d'une suite de q (aux âges a0 .. a0 + n - 1), à tous
# ses âges, par facteur_rente() seule (D15 (a), M648 ; ADR 0024, point 5.3) :
# e_x (échu au taux 0), e̊_x (continu au taux 0), facteurs viagers aux taux
# déclarés sous la convention déclarée (matrice âges x taux), survie au
# dernier âge à valeur (l_{a0 + n} / l_x : 0 pour une table fermée, mesure de
# la troncature sous R1).
grandeurs_marge <- function(q, a0, taux, convention) {
  ages <- a0 + seq_along(q) - 1L
  fe <- facteur_rente(q, a0, ages, 0, "echu")
  list(e = fe$valeur[, 1L], eo = facteur_rente(q, a0, ages, 0, "continu")$valeur[, 1L],
       rente = facteur_rente(q, a0, ages, taux, convention)$valeur, survie = fe$survie_derniere)
}

# Survie l_{age_fin} / l_{age_debut} d'une suite de q (aux âges a0 ..),
# lue dans la survie que rend facteur_rente() sur la suite tronquée à
# age_fin - 1 ; 1 si age_fin = age_debut.
survie_entre_marge <- function(q, a0, age_debut, age_fin) {
  if (age_fin == age_debut) return(1)
  facteur_rente(q[(age_debut - a0 + 1L):(age_fin - a0)], age_debut, age_debut, 0, "echu")$survie_derniere
}

# Marge par quantile d'une table (#531 ; ADR 0024, annotation du 28/12/2026, (d) ;
# spécification, § 4) : fonction pure, déterministe.
#   qx, age_min : table avant marge, q aux âges age_min, age_min + 1... ;
#   repliques   : q_x des réplications utiles de la table (une colonne par
#                 réplication) ;
#   niveau      : p, 0,5 < p < 1 ; risque : longevite (quantile p de la rente) ou
#                 deces (quantile 1 - p) ;
#   age, duree, taux, convention : rente de calage (duree numeric(0) : viagère),
#                 calculée par facteur_rente() seule ;
#   valeurs     : clés de la table, citées dans un refus
#                 (libelle_segment_fermeture()).
# Facteur : k tel que la rente de appliquer_marge(qx, k, "intensite") égale le
# quantile de type 7 des rentes des réplications. La rente décroît quand k croît :
# dichotomie sur ln k, intervalle centré sur 0, [-1, 1] doublé jusqu'à [-32, 32],
# arrêtée à l'égalité en double précision ou à une largeur de 1e-14. k vaut
# exactement 1 si le quantile est la rente de la table avant marge. Aucun facteur si
# le quantile est, à SEUIL_SANS_DISPERSION près en valeur relative, l'une des deux
# limites de la rente : q = 0 partout où q < 1 (k tendant vers 0), q = 1 partout où
# q > 0 (k tendant vers l'infini) ; une solution n'y tiendrait qu'à l'arrondi (avis
# d'actuary-approfondi, 29/12/2026). Erreurs Monte-Carlo, d = racine de p (1 - p) / U : demi-écart des
# quantiles, et des facteurs, aux probabilités du quantile + d et - d ; celle du
# facteur est NA si l'un des deux facteurs n'existe pas.
# Refus (module fermeture) : marge_quantile_grandeur_hors_table (âge absent de la
# table, ou rente temporaire tronquée par la fin de la table) ;
# marge_quantile_sans_dispersion (étendue relative des rentes au plus
# SEUIL_SANS_DISPERSION) ; marge_quantile_facteur_introuvable (quantile hors des
# limites de la rente ou à l'une d'elles, ou facteur hors de [exp(-32), exp(32)]).
# Rend une liste de doubles, noms de colonnes de resultat$quantile.
facteur_quantile <- function(qx, age_min, repliques, niveau, risque, age, duree, taux, convention, valeurs) {
  age_max <- age_min + length(qx) - 1
  if (age < age_min || age > age_max)
    refuser("fermeture", "marge_quantile_grandeur_hors_table",
            formuler(paste("Marge par quantile : l'\u00e2ge de la rente d\u00e9clar\u00e9e (quantile_age, %.0f) n'est pas dans la table",
                           "%s, dont les \u00e2ges vont de %.0f \u00e0 %.0f."),
                     age, libelle_segment_fermeture(valeurs), age_min, age_max),
            list(quantile_age = age, table = valeurs, age_min = age_min, age_max = age_max))
  calage <- function(q) facteur_rente(q, age_min, age, taux, convention, if (length(duree)) duree)
  avant <- calage(qx)
  par_replique <- lapply(seq_len(ncol(repliques)), function(b) calage(repliques[, b]))
  if (isTRUE(avant$tronquee) || any(vapply(par_replique, function(r) isTRUE(r$tronquee), NA)))
    refuser("fermeture", "marge_quantile_grandeur_hors_table",
            formuler(paste("Marge par quantile : la rente temporaire d\u00e9clar\u00e9e (quantile_age %.0f, quantile_duree %.0f) d\u00e9passe",
                           "la fin de la table %s, qui n'est pas ferm\u00e9e et s'arr\u00eate \u00e0 %.0f ans. Fermer la table ou r\u00e9duire",
                           "la dur\u00e9e."),
                     age, duree, libelle_segment_fermeture(valeurs), age_max),
            list(quantile_age = age, quantile_duree = duree, table = valeurs, age_min = age_min, age_max = age_max))
  g <- sort(vapply(par_replique, function(r) r$valeur[1L], 0))
  u <- length(g)
  if (g[u] - g[1L] <= SEUIL_SANS_DISPERSION * g[u])
    refuser("fermeture", "marge_quantile_sans_dispersion",
            formuler(paste(
              "Marge par quantile : la rente d\u00e9clar\u00e9e de la table %s a la m\u00eame valeur dans toutes les r\u00e9plications",
              "utiles, \u00e0 1e-12 pr\u00e8s en valeur relative : elles n'y mesurent aucune incertitude d'estimation, et son",
              "quantile ne d\u00e9finit pas de marge. D\u00e9clarer une autre rente (quantile_age, quantile_duree)."),
                     libelle_segment_fermeture(valeurs)),
            list(table = valeurs, quantile_age = age, quantile_duree = duree))
  # Limites de la rente, jamais atteintes par un facteur fini : k tendant vers 0
  # (q = 0 partout où q < 1) et vers l'infini (q = 1 partout où q > 0). À une limite,
  # à SEUIL_SANS_DISPERSION près, une solution ne tiendrait qu'à l'arrondi.
  haut <- calage(ifelse(qx < 1, 0, 1))$valeur[1L]
  bas <- calage(ifelse(qx > 0, 1, 0))$valeur[1L]
  ecart_min <- SEUIL_SANS_DISPERSION * haut
  facteur_de <- function(cible) {
    if (cible == avant$valeur[1L]) return(1)
    if (haut - cible <= ecart_min || cible - bas <= ecart_min) return(NA_real_)
    apres <- function(t) calage(appliquer_marge(qx, exp(t), "intensite")$qx)$valeur[1L]
    borne <- 1
    while (apres(-borne) < cible || apres(borne) > cible) {
      if (borne == 32) return(NA_real_)
      borne <- 2 * borne
    }
    a <- -borne
    b <- borne
    while (b - a > 1e-14) {
      t <- (a + b) / 2
      v <- apres(t)
      if (v == cible) return(exp(t))
      if (v > cible) a <- t else b <- t
    }
    exp((a + b) / 2)
  }
  p <- if (risque == "longevite") niveau else 1 - niveau
  d <- sqrt(p * (1 - p) / u)
  cible <- quantile_type_7(g, p)
  autour <- quantile_type_7(g, c(p - d, p + d))
  k <- facteur_de(cible)
  if (is.na(k))
    refuser("fermeture", "marge_quantile_facteur_introuvable",
            formuler(paste(
              "Marge par quantile : aucun facteur compris entre exp(\u221232) et exp(32) n'am\u00e8ne, autrement que par",
              "arrondi, la rente d\u00e9clar\u00e9e de la table %s \u00e0 son quantile dans les r\u00e9plications. Cela se produit",
              "quand des q_x valent 0 ou 1, dans la table ou dans les r\u00e9plications, \u00e0 des \u00e2ges que lit cette rente",
              ": le facteur multiplie l'intensit\u00e9, il ne change pas un q_x de la table \u00e9gal \u00e0 0 ou \u00e0 1. D\u00e9clarer",
              "une autre rente (quantile_age, quantile_duree), ou revoir la plage d'\u00e2ges, la fermeture ou l'arrondi",
              "de la table. D\u00e9clarer un facteur l\u00e8verait le refus, sans changer ces q_x."),
                     libelle_segment_fermeture(valeurs)),
            list(table = valeurs, grandeur_avant = avant$valeur[1L], grandeur_quantile = cible))
  list(grandeur_avant = avant$valeur[1L], ecart_type_grandeur = stats::sd(g), grandeur_quantile = cible,
       emc_grandeur = (autour[2L] - autour[1L]) / 2,
       grandeur_apres = calage(appliquer_marge(qx, k, "intensite")$qx)$valeur[1L],
       facteur_marge = k, emc_facteur = abs(facteur_de(autour[2L]) - facteur_de(autour[1L])) / 2)
}

# Fonction d'étape `marge` (#530 ; ADR 0024, points 1.5, 3.2, 5 et 6).
#   table : x$table telle que la déterminent les étapes qui précèdent (table
#     avant marge), en valeur, contrat contrôlé (controler_table_finale()) ;
#   echelle, cle_sexe, cle_segment, facteur, provenance_facteur,
#     taux_techniques, convention_paiement : paramètres du plan, validés par
#     controler_parametres_marge() ;
#   usage_declare : plan$validite_usage$usage_declare (contrôlé), lu par le
#     seul prédicat usage_comprend_best_estimate() (module donnees), pour
#     l'avertissement marge_usage_best_estimate ; il n'entre ni dans
#     `parametres`, ni dans `resultat` (point 6.2, témoin T5d) ;
#   quantile_niveau, quantile_risque, quantile_age, quantile_duree,
#     quantile_taux : paramètres du plan sous la marge par quantile (facteur est
#     alors NULL), NULL sous les autres échelles ; critere_lissage : du plan, NULL
#     sans étape lissage, lu pour le statut du facteur calculé ;
#   repliques, bilan : sous une marge par quantile (#531 ; ADR 0028, annotation
#     du 28/12/2026, (a)), réplications utiles rendues par
#     calculer_incertitude() (NULL si aucun intervalle n'est produit) et
#     resultat$replications de la même étape ; NULL sous les autres échelles.
#     Forme contrôlée ici.
# Refus (exécution) : marge_tables_discordantes, tables déclarées
# différentes des tables de x$table ; sous la marge par quantile,
# marge_quantile_sans_intervalle et ceux de facteur_quantile(). Rend
# list(parametres, resultat (tables, valeurs_marge, facteurs, statuts et, sous la
# marge par quantile seulement, quantile : une ligne par table, ADR 0024,
# annotation du 28/12/2026, (f)), diagnostics, avertissements) ;
# n'écrit pas x$table : le troisième passage de table_finale() l'assemble
# (point 3.3). Avertissements : marge_qx_arrondi_un (âges à l'état
# arrondie_un, dénombrés) ; marge_usage_best_estimate si et seulement si
# l'usage déclaré comprend le best estimate et la marge n'est pas neutre
# (dénombrement : tables de facteur différent de 1 ; M919) ; la marge par
# quantile n'est jamais neutre et y compte toutes ses tables. Sous elle
# (annotation, (h)), dénombrement par tables : marge_quantile_zone_fermee, la
# rente de calage lit un âge dont l'état n'est pas « estimee » ;
# marge_quantile_sens_contraire, le facteur va contre le risque déclaré. Aucun
# refus pour un q porté à 1 ni pour l'usage déclaré.
calculer_marge <- function(table, echelle, cle_sexe, cle_segment, facteur, provenance_facteur, taux_techniques,
                           convention_paiement, usage_declare, quantile_niveau = NULL, quantile_risque = NULL,
                           quantile_age = NULL, quantile_duree = NULL, quantile_taux = NULL, critere_lissage = NULL,
                           repliques = NULL, bilan = NULL) {
  quantile <- marge_par_quantile(echelle)
  cles <- table$cles
  roles <- setdiff(cles, "transition")
  if (!all(roles %in% names(DESIGNATEURS_FERMETURE)))
    stop("calculer_marge() : cl\u00e9 de x$table hors des r\u00f4les de segmentation (erreur de programmation).", call. = FALSE)
  v <- table$valeurs
  attendues <- !is.null(bilan) && intervalle_produit(bilan)
  if (is.null(repliques) == attendues ||
      (attendues && !(is.double(repliques) && identical(dim(repliques), c(nrow(v), bilan$utiles)))))
    stop(paste("calculer_marge() : r\u00e9plications utiles autres qu'une matrice double d'une ligne par ligne de x$table et",
               "d'une colonne par r\u00e9plication utile du bilan (erreur de programmation)."), call. = FALSE)
  cle_de <- function(d) if (length(roles))
    do.call(paste, c(unname(lapply(d[roles], as.character)), list(sep = "\r"))) else rep("", nrow(d))
  cle_v <- cle_de(v)
  segs <- unique(cle_v)
  des <- list(sexe = cle_sexe, segment = cle_segment)
  decl <- if (length(roles)) do.call(paste, c(unname(des[roles]), list(sep = "\r"))) else ""
  if (length(decl) != length(if (quantile) quantile_niveau else facteur))
    stop("calculer_marge() : tables d\u00e9clar\u00e9es et facteurs de longueurs diff\u00e9rentes (erreur de programmation).",
         call. = FALSE)
  sans_facteur <- segs[!(segs %in% decl)]
  absentes <- decl[!(decl %in% segs)]
  if (length(sans_facteur) || length(absentes)) {
    aucune <- formuler("aucune")
    refuser("fermeture", "marge_tables_discordantes",
            formuler(paste("Marge : les tables d\u00e9clar\u00e9es (cle_sexe, cle_segment) doivent \u00eatre exactement les tables",
                           "de la table finale x$table ; aucune valeur n'est \u00e9tendue d'une table \u00e0 une autre ; table(s)",
                           "de x$table %s : %s ; table(s) d\u00e9clar\u00e9e(s) absente(s) de x$table : %s."),
                     if (quantile) formuler("sans niveau d\u00e9clar\u00e9") else "sans facteur",
                     if (length(sans_facteur))
                       paste(vapply(sans_facteur, function(s) libelle_segment_fermeture(valeurs_table_marge(roles, s)), ""), collapse = " ; ")
                     else aucune,
                     if (length(absentes))
                       paste(vapply(absentes, function(s) libelle_segment_fermeture(valeurs_table_marge(roles, s)), ""), collapse = " ; ")
                     else aucune),
            list(sans_facteur = sans_facteur, absentes = absentes))
  }
  if (quantile && !attendues)
    refuser("fermeture", "marge_quantile_sans_intervalle",
            formuler(paste("Marge par quantile : %d r\u00e9plications sur %d refus\u00e9es, plus d'un quart ; l'\u00e9tape incertitude ne",
                           "rend aucun intervalle et aucun quantile n'est d\u00e9fini. Retirer la marge par quantile, d\u00e9clarer un",
                           "facteur, ou revoir la plage d'\u00e2ges, la m\u00e9thode ou le param\u00e8tre de lissage."),
                     bilan$refusees, bilan$demandees),
            list(refusees = bilan$refusees, demandees = bilan$demandees))
  E <- ETATS_MARGE
  FT <- ETATS_FIN_TABLE_MARGE
  j <- match(segs, decl)
  n_t <- length(taux_techniques)
  tab_l <- vm_l <- fa_l <- qu_l <- vector("list", length(segs))
  zone_fermee <- logical(length(segs))
  for (s in seq_along(segs)) {
    l <- which(cle_v == segs[s])
    a <- v$age[l]; qa <- v$qx[l]; et <- v$etat[l]
    n <- length(l); a0 <- a[1L]
    if (quantile) {
      fq <- facteur_quantile(qa, a0, repliques[l, , drop = FALSE], quantile_niveau[j[s]], quantile_risque, quantile_age,
                             quantile_duree, quantile_taux, convention_paiement, valeurs_table_marge(roles, segs[s]))
      k <- fq$facteur_marge
      # Âges lus par la rente de calage, dans la limite du dernier de la table.
      lus <- a >= quantile_age
      if (length(quantile_duree))
        lus <- lus & a <= quantile_age + quantile_duree - if (convention_paiement == "a_echoir") 2 else 1
      zone_fermee[s] <- any(et[lus] != "estimee")
    } else k <- facteur[j[s]]
    am <- appliquer_marge(qa, k, ECHELLE_APPLIQUEE_MARGE[[echelle]])
    qb <- am$qx
    ga <- grandeurs_marge(qa, a0, taux_techniques, convention_paiement)
    gb <- grandeurs_marge(qb, a0, taux_techniques, convention_paiement)
    cles_l <- v[l, cles, drop = FALSE]
    rownames(cles_l) <- NULL
    vm <- cles_l
    vm$age <- a
    vm$qx_avant <- qa
    vm$qx_apres <- qb
    vm$etat_marge <- am$etat
    vm$esperance_vie_abregee_avant <- ga$e
    vm$esperance_vie_abregee_apres <- gb$e
    vm$ecart_esperance_vie_abregee <- gb$e - ga$e
    vm$esperance_vie_complete_avant <- ga$eo
    vm$esperance_vie_complete_apres <- gb$eo
    vm$ecart_esperance_vie_complete <- gb$eo - ga$eo
    vm$survie_derniere_avant <- ga$survie
    vm$survie_derniere_apres <- gb$survie
    vm_l[[s]] <- vm
    # Facteurs par (âge, taux), âge puis taux.
    i_a <- rep(seq_len(n), each = n_t)
    fa <- cles_l[i_a, , drop = FALSE]
    rownames(fa) <- NULL
    fa$age <- a[i_a]
    fa$taux <- rep(taux_techniques, n)
    fa$facteur_avant <- as.vector(t(ga$rente))
    fa$facteur_apres <- as.vector(t(gb$rente))
    fa$ecart <- fa$facteur_apres - fa$facteur_avant
    fa$rapport <- rapport_facteurs(fa$facteur_apres, fa$facteur_avant)
    fa_l[[s]] <- fa
    # Table (une ligne).
    portes <- a[am$etat %in% c(E[["plafonnee"]], E[["arrondie_un"]])]
    fermee <- identical(et[n], "fin_de_table")
    tb <- cles_l[1L, , drop = FALSE]
    tb$echelle <- echelle
    tb$facteur_marge <- k
    tb$provenance_facteur <- provenance_facteur[j[s]]
    tb$sens <- SENS_MARGE[[if (k < 1) "abattement" else if (k > 1) "majoration" else "neutre"]]
    tb$regle_plafonnement <- REGLE_PLAFONNEMENT_MARGE[[echelle]]
    tb$ages_portes_a_un <- length(portes)
    tb$age_min_porte_a_un <- if (length(portes)) min(portes) else NA_integer_
    tb$age_max_porte_a_un <- if (length(portes)) max(portes) else NA_integer_
    tb$etat_table <- FT[[if (fermee) "fermee" else "non_fermee"]]
    tb$age_min <- a0
    tb$age_max <- a[n]
    dz <- if (fermee) min(a[et != "estimee"]) else NA_integer_
    tb$debut_zone <- dz
    tb$survie_zone_avant <- if (fermee) survie_entre_marge(qa, a0, dz, a[n]) else NA_real_
    tb$survie_zone_apres <- if (fermee) survie_entre_marge(qb, a0, dz, a[n]) else NA_real_
    tb$survie_porte_a_un_avant <- if (length(portes)) survie_entre_marge(qa, a0, a0, min(portes)) else NA_real_
    tb$survie_porte_a_un_apres <- if (length(portes)) survie_entre_marge(qb, a0, a0, min(portes)) else NA_real_
    tab_l[[s]] <- tb
    if (quantile) {
      qu <- cles_l[1L, , drop = FALSE]
      qu$quantile_niveau <- quantile_niveau[j[s]]
      qu$quantile_risque <- quantile_risque
      qu$quantile_age <- quantile_age
      qu$quantile_duree <- if (length(quantile_duree)) quantile_duree else NA_real_
      qu$quantile_taux <- quantile_taux
      qu$convention_paiement <- convention_paiement
      qu$replications_utiles <- bilan$utiles
      for (nom in names(fq)) qu[[nom]] <- fq[[nom]]
      # Part de la loi bootstrap couverte, réplications refusées comprises.
      masse <- quantile_niveau[j[s]] * (1 - bilan$part_refusee) + c(0, bilan$part_refusee)
      qu$masse_min <- masse[1L]
      qu$masse_max <- masse[2L]
      qu_l[[s]] <- qu
    }
  }
  empiler <- function(l) { d <- do.call(rbind, l); rownames(d) <- NULL; d }
  tables <- empiler(tab_l)
  valeurs_marge <- empiler(vm_l)
  facteurs <- empiler(fa_l)
  # Avertissements (point 3.2 ; point 6.1, M919).
  avert <- avertissements_vides()
  arrondis <- valeurs_marge$etat_marge == E[["arrondie_un"]]
  if (any(arrondis)) {
    cle_vm <- cle_de(valeurs_marge)
    detail <- vapply(unique(cle_vm[arrondis]), function(s)
      formuler("table %s : \u00e2ge(s) %s", libelle_segment_fermeture(valeurs_table_marge(roles, s)),
               paste(formuler("%d", valeurs_marge$age[arrondis & cle_vm == s]), collapse = ", ")), "")
    avert <- avertir(avert, "marge", "marge_qx_arrondi_un",
                     formuler(paste("Marge (\u00e9chelle intensite) : %d \u00e2ge(s) o\u00f9 q < 1 et o\u00f9 q apr\u00e8s marge vaut 1 par",
                                    "arrondi en double pr\u00e9cision : %s. k m_x >= 54 ln 2 (environ 37,43) : exp(\u2212k m_x),",
                                    "inf\u00e9rieur \u00e0 2^-54, laisse 1 \u2212 exp(\u2212k m_x) arrondi \u00e0 1 (\u00e9tat de marge",
                                    "arrondie_un, compt\u00e9 dans ages_portes_a_un ; ni refus, ni plafonnement)."),
                              sum(arrondis), paste(detail, collapse = " ; ")),
                     sum(arrondis))
  }
  non_neutres <- if (quantile) nrow(tables) else sum(tables$facteur_marge != 1)
  cle_t <- cle_de(tables)
  if (non_neutres > 0L && usage_comprend_best_estimate(usage_declare)) {
    # Facteur rendu sans perte : premier rendu parmi %.15g, %.16g et %.17g
    # que as.numeric() relit égal à k (le plus court ; %.17g sinon) ; un k
    # différent de 1 n'est jamais écrit « 1 » (1 + 2^-52 ->
    # 1.0000000000000002 ; 1,2 -> 1.2). Texte d'un message, pas d'une
    # empreinte (ADR 0011, point 2.6 (iii)). Gabarits constants sous
    # formuler() (tests/controles/messages_refus.R, règles 1 et 2).
    parametre <- paste(vapply(seq_len(nrow(tables)), function(i) {
      k <- tables$facteur_marge[i]
      rendu_k <- if (as.numeric(sprintf("%.15g", k)) == k) formuler("%.15g", k)
                 else if (as.numeric(sprintf("%.16g", k)) == k) formuler("%.16g", k) else formuler("%.17g", k)
      if (quantile)
        formuler("niveau %s, facteur calcul\u00e9 %s (table %s)", citer(nombre_a_virgule(quantile_niveau[j[i]])),
                 citer(sub(".", ",", rendu_k, fixed = TRUE)), libelle_segment_fermeture(valeurs_table_marge(roles, cle_t[i])))
      else formuler("facteur %s (table %s)", rendu_k, libelle_segment_fermeture(valeurs_table_marge(roles, cle_t[i])))
    }, ""), collapse = ", ")
    avert <- avertir(avert, "marge", "marge_usage_best_estimate",
                     formuler(paste(
                       "Marge non neutre (forme : %s ; param\u00e8tre : %s) et usage d\u00e9clar\u00e9",
                       "comprenant le best estimate. Directive 2009/138/CE, article 77, paragraphe 2, deuxi\u00e8me",
                       "alin\u00e9a : \u00ab Le calcul de la meilleure estimation est fond\u00e9 sur des informations",
                       "actualis\u00e9es et cr\u00e9dibles et des hypoth\u00e8ses r\u00e9alistes [\u2026] \u00bb. Les conditions auxquelles",
                       "des hypoth\u00e8ses sont consid\u00e9r\u00e9es comme r\u00e9alistes sont fix\u00e9es par le r\u00e8glement d\u00e9l\u00e9gu\u00e9 (UE)",
                       "2015/35, article 22, paragraphe 1.%s Directive 2009/138/CE, article 77, paragraphe 1 : \u00ab La",
                       "valeur des provisions techniques est \u00e9gale \u00e0 la somme de la meilleure estimation et de",
                       "la marge de risque respectivement d\u00e9crites aux paragraphes 2 et 3. \u00bb L'outil ne calcule",
                       "pas la marge de risque%s. L'outil ne juge pas si la table apr\u00e8s la marge repose sur des hypoth\u00e8ses r\u00e9alistes :",
                       "cette appr\u00e9ciation rel\u00e8ve de l'entreprise."),
                       if (quantile)
                         formuler("quantile de l'incertitude d'estimation, sur la rente d\u00e9clar\u00e9e, risque de %s",
                                  citer(libelle_risque_marge(quantile_risque)))
                       else formuler("\u00e9chelle \u00ab %s \u00bb", citer(echelle)),
                       parametre,
                       # Texte de regulatory-approfondi (28/12/2026, D-a ; M1270).
                       if (quantile)
                         formuler(paste(
                           " Directive 2009/138/CE, article 77, paragraphe 2, premier alin\u00e9a : \u00ab La meilleure",
                           "estimation correspond \u00e0 la moyenne pond\u00e9r\u00e9e par leur probabilit\u00e9 des flux de tr\u00e9sorerie",
                           "futurs [\u2026] \u00bb ; la marge par quantile est cal\u00e9e sur un quantile, non sur une moyenne."))
                       else "",
                       if (quantile) formuler(", et la marge par quantile n'en tient pas lieu") else ""),
                     non_neutres)
  }
  if (any(zone_fermee))
    avert <- avertir(avert, "marge", "marge_quantile_zone_fermee",
                     formuler(paste(
                       "Marge par quantile cal\u00e9e sur une rente qui lit la zone ferm\u00e9e : le quantile ne tient compte ni du choix",
                       "de la loi de fermeture, ni de celui de ses \u00e2ges et de ses param\u00e8tres d\u00e9clar\u00e9s. Constat de simulation,",
                       "sous une loi vraie connue : pour certaines des combinaisons essay\u00e9es de loi de fermeture, de risque et",
                       "de rente, une marge au niveau de 95 %% n'a pas couvert la vraie valeur de la rente dans bien plus de",
                       "5 %% des portefeuilles.")),
                     sum(zone_fermee))
  contraires <- if (!quantile) FALSE else if (quantile_risque == "longevite") tables$facteur_marge > 1 else
    tables$facteur_marge < 1
  if (any(contraires))
    avert <- avertir(avert, "marge", "marge_quantile_sens_contraire",
                     formuler(paste(
                       "Table(s) %s : le facteur calcul\u00e9 va \u00e0 l'encontre du risque d\u00e9clar\u00e9 ; la marge diminue la rente d\u00e9clar\u00e9e",
                       "sous le risque de long\u00e9vit\u00e9, ou l'augmente sous le risque de d\u00e9c\u00e8s. Au moins la moiti\u00e9 des r\u00e9plications",
                       "donnent une rente plus petite (long\u00e9vit\u00e9) ou plus grande (d\u00e9c\u00e8s) que la table estim\u00e9e : les",
                       "r\u00e9plications sont d\u00e9cal\u00e9es ou, pour un niveau proche de 50 %%, l'erreur Monte-Carlo suffit \u00e0",
                       "l'expliquer. Aucun plancher n'est appliqu\u00e9."),
                       paste(vapply(cle_t[contraires], function(s)
                         libelle_segment_fermeture(valeurs_table_marge(roles, s)), ""), collapse = " ; ")),
                     sum(contraires))
  regles <- c(paste0("echelle_", echelle), if (echelle == "qx") "plafonnement_un", "un_conserve",
              if (quantile) "copie_facteur_un_quantile" else "copie_facteur_un",
              if (any(tables$etat_table == FT[["non_fermee"]])) "convention_r1")
  statuts <- if (quantile)
    statuts_marge_quantile(quantile_age, quantile_duree, quantile_taux, convention_paiement, quantile_risque,
                           critere_lissage)
  else STATUTS_MARGE
  list(parametres = c(list(echelle = echelle, cle_sexe = cle_sexe, cle_segment = cle_segment),
                      if (quantile) list(quantile_niveau = quantile_niveau, quantile_risque = quantile_risque,
                                         quantile_age = quantile_age, quantile_duree = quantile_duree,
                                         quantile_taux = quantile_taux)
                      else list(facteur = facteur),
                      list(provenance_facteur = provenance_facteur, taux_techniques = taux_techniques,
                           convention_paiement = convention_paiement,
                           regles = texte_moteur(data.frame(regle = regles, texte = unname(REGLES_MARGE[regles]),
                                                            stringsAsFactors = FALSE)))),
       resultat = c(list(tables = tables, valeurs_marge = valeurs_marge, facteurs = facteurs,
                         statuts = texte_moteur(statuts)), if (quantile) list(quantile = empiler(qu_l))),
       diagnostics = list(tables = nrow(tables), ages = nrow(valeurs_marge),
                          ages_portes_a_un = sum(tables$ages_portes_a_un)),
       avertissements = avert)
}

# --- table finale (ADR 0020, points 1 à 5) ---------------------------------------------

# Producteur unique de x$table (ADR 0020, point 2.1), fonction pure, appelée
# par executer_etape() seule (module construire_table) dès que la table est
# déterminée, trois fois au plus par suite d'étapes exécutée (ADR 0022, points
# 3.2 à 3.5, M802 ; ADR 0024, point 3.3 : troisième passage, après l'étape
# marge).
#   construite : table construite (data.frame) ; plage_ages : sa plage ;
#   fermeture  : resultat de l'étape fermeture, ou NULL sans fermeture ;
#   transition : code de transition (etapes$donnees$parametres$transition) ;
#   segmentation : champ du plan ;
#   combinaison : NULL (premier passage : tables par segment du plan), ou
#     resultat de l'étape table_unique sous la voie A (second passage).
# Rend list(axes, cles, valeurs, sorties, intensite_analytique (NULL sans
# fermeture de Kannisto), zone_fermee (NULL sans fermeture)) ; intensite = -log1p(-qx), Inf là où
# qx vaut 1 ; l_fin_sur_l_raccordement = exp(-somme des intensités de x_r à
# omega - 1, dans l'ordre des âges).
# Second passage (ADR 0022, points 3.4 et 4) : table unique, clés de la
# segmentation sans sexe ; valeurs (clés, âge, qx, état) recopiées de
# combinaison$valeurs_combinees, intensité par la règle unique, etat_construite
# NA sur toute ligne ; zone_fermee celle des tables finales par sexe, une ligne
# par table finale par sexe (colonne sexe hors de cles, M803) ;
# intensite_analytique NULL ; sorties de SORTIES_TABLE_UNIQUE selon la règle
# lue dans combinaison$tables. Avec combinaison = NULL, la valeur est celle de
# la fonction d'avant #450, inchangée.
# Septième élément `marge` (ADR 0024, points 3.4 et 3.5, M923) : NULL aux deux
# premiers passages, son nom gardé.
# Troisième passage (ADR 0024, points 3.3, 3.6 et 3.7 ; #530) : `marge`,
# resultat de l'étape marge (NULL par défaut d'argument de fonction interne,
# non de paramètre du plan) : la table avant marge est celle du même appel
# sans `marge` ; l'élément marge est la table par table de marge$tables
# (colonnes de cles puis COLONNES_ELEMENT_MARGE) ; sous une marge neutre
# (tous les facteurs à 1), les autres éléments sont ceux de la table
# avant marge ; sinon qx recopié de marge$valeurs_marge$qx_apres (lignes dans
# l'ordre de valeurs), intensite tirée de qx par la règle unique, etat et
# etat_construite recopiés, sorties de SORTIES_TABLE_APRES_MARGE selon
# l'échelle, intensite_analytique NULL, zone_fermee celle de la table avant
# marge (elle décrit la fermeture).
# Huitième élément `ponderation` (ADR 0027, point 13.2 et annotation du
# 24/12/2026, (f) ; ADR 0020, annotation du même jour ; #632) : valeur de
# l'argument, posée telle quelle à chaque passage, son nom gardé ; NULL sans
# pondération (défaut d'argument de fonction interne, non de paramètre du
# plan), sinon liste nue de quatre chaînes (role, nature, date_mesure,
# reassurance). Ni la combinaison ni la marge ne la changent. Forme et
# présence contrôlées par controler_table_finale(). Non NULL, elle ajoute
# COMPLEMENT_SORTIES_PONDERATION au statut de chaque ligne de `sorties` de la
# table avant marge, formée à chaque passage : il y figure une fois.
table_finale <- function(construite, plage_ages, fermeture, transition, segmentation, combinaison = NULL,
                         marge = NULL, ponderation = NULL) {
  cle_de <- function(d) if (length(segmentation))
    do.call(paste, c(unname(lapply(d[segmentation], as.character)), list(sep = "\r"))) else rep("", nrow(d))
  pmax_ <- as.integer(plage_ages[2L]); pmin_ <- as.integer(plage_ages[1L])
  colonnes <- c(segmentation, "age", "qx")
  if (is.null(fermeture)) {
    v <- construite[colonnes]
    etat_c <- construite$etat
    etat <- rep("estimee", nrow(v))
  } else {
    cle_tc <- cle_de(construite)
    af <- fermeture$ages_fermes
    cle_af <- cle_de(af)
    sg <- fermeture$segments
    cle_sg <- cle_de(sg)
    morceaux <- list(); etat_c <- character(0); etat <- character(0)
    for (s in unique(cle_tc)) {
      l <- which(cle_tc == s)
      xr <- sg$age_raccordement[match(s, cle_sg)]
      e <- l[construite$age[l] < xr]
      f <- which(cle_af == s)
      morceaux <- c(morceaux, list(construite[e, colonnes, drop = FALSE], af[f, colonnes, drop = FALSE]))
      etat_c <- c(etat_c, construite$etat[e],
                  construite$etat[l][match(af$age[f], construite$age[l])])
      etat <- c(etat, rep("estimee", length(e)), af$etat[f])
    }
    v <- do.call(rbind, morceaux)
  }
  rownames(v) <- NULL
  valeurs <- data.frame(transition = rep(transition, nrow(v)), stringsAsFactors = FALSE)
  for (k in segmentation) valeurs[[k]] <- v[[k]]
  valeurs$age <- v$age
  valeurs$qx <- v$qx
  valeurs$intensite <- -log1p(-v$qx)
  valeurs$etat <- etat
  valeurs$etat_construite <- etat_c
  zone <- NULL
  if (!is.null(fermeture)) {
    sg <- fermeture$segments
    cle_v <- cle_de(valeurs)
    cle_sg <- cle_de(sg)
    ordre <- match(unique(cle_de(construite)), cle_sg)
    sg <- sg[ordre, , drop = FALSE]
    cle_sg <- cle_sg[ordre]
    zone <- data.frame(transition = rep(transition, nrow(sg)), stringsAsFactors = FALSE)
    for (k in segmentation) zone[[k]] <- sg[[k]]
    borne <- function(s, et, f) {
      a <- valeurs$age[cle_v == cle_sg[s] & valeurs$etat == et]
      if (length(a)) f(a) else NA_integer_
    }
    n <- nrow(sg)
    zone$methode <- sg$methode
    zone$age_raccordement <- sg$age_raccordement
    zone$age_fin_table <- sg$age_fin_table
    zone$provenance_age_fin_table <- sg$provenance_age_fin_table
    zone$age_min_construite <- rep(pmin_, n)
    zone$age_max_construite <- rep(pmax_, n)
    zone$age_min_ajustement <- sg$age_min_ajustement
    zone$age_max_ajustement <- sg$age_max_ajustement
    zone$age_min_remplacee <- vapply(seq_len(n), borne, 0L, "remplacee", min)
    zone$age_max_remplacee <- vapply(seq_len(n), borne, 0L, "remplacee", max)
    zone$age_min_extrapolee <- vapply(seq_len(n), borne, 0L, "extrapolee", min)
    zone$age_max_extrapolee <- vapply(seq_len(n), borne, 0L, "extrapolee", max)
    zone$l_fin_sur_l_raccordement <- vapply(seq_len(n), function(s) {
      d <- cle_v == cle_sg[s] & valeurs$age >= sg$age_raccordement[s] & valeurs$age < sg$age_fin_table[s]
      exp(-sum(valeurs$intensite[d]))
    }, 0)
  }
  # Sous Kannisto (K2 ou K1 ; ADR 0020, points 3.4, 3.5 et annotation du
  # 02/12/2026, (d)) : deux lignes par segment (ln_b, c), dans l'ordre des
  # segments de la table construite, valeurs recopiées de `segments` ;
  # troisième ligne de `sorties`.
  analytique <- NULL
  sorties <- SORTIES_TABLE_FINALE
  if (!is.null(fermeture) && all(fermeture$segments$methode %in% METHODES_KANNISTO)) {
    n <- nrow(sg)
    i2 <- rep(seq_len(n), each = 2L)
    analytique <- data.frame(transition = rep(transition, 2L * n), stringsAsFactors = FALSE)
    for (k in segmentation) analytique[[k]] <- sg[[k]][i2]
    analytique$forme <- rep("kannisto", 2L * n)
    analytique$age_min <- as.integer(sg$age_raccordement[i2])
    analytique$age_max <- as.integer(sg$age_fin_table[i2])
    analytique$parametre <- rep(c("ln_b", "c"), n)
    analytique$valeur <- as.vector(rbind(sg$ln_b_estime, sg$c_estime))
    sorties <- rbind(sorties, SORTIE_INTENSITE_ANALYTIQUE)
  }
  if (is.null(combinaison)) {
    avant <- list(axes = "age", cles = c("transition", segmentation), valeurs = valeurs, sorties = texte_moteur(sorties),
                  intensite_analytique = analytique, zone_fermee = zone, marge = NULL, ponderation = ponderation)
  } else {
    restantes <- setdiff(segmentation, "sexe")
    vc <- combinaison$valeurs_combinees
    vu <- data.frame(transition = rep(transition, nrow(vc)), stringsAsFactors = FALSE)
    for (k in restantes) vu[[k]] <- vc[[k]]
    vu$age <- vc$age
    vu$qx <- vc$qx
    vu$intensite <- -log1p(-vc$qx)
    vu$etat <- vc$etat
    vu$etat_construite <- rep(NA_character_, nrow(vc))
    avant <- list(axes = "age", cles = c("transition", restantes), valeurs = vu,
                  sorties = texte_moteur(SORTIES_TABLE_UNIQUE[[combinaison$tables$regle[1L]]]), intensite_analytique = NULL,
                  zone_fermee = zone, marge = NULL, ponderation = ponderation)
  }
  if (!is.null(ponderation))
    avant$sorties$statut <- paste0(avant$sorties$statut, texte_moteur(COMPLEMENT_SORTIES_PONDERATION))
  if (is.null(marge)) return(avant)
  # Troisième passage : `avant` est la table avant marge (valeur de l'appel
  # sans `marge`).
  tb <- marge$tables
  element <- tb[c(avant$cles, COLONNES_ELEMENT_MARGE)]
  rownames(element) <- NULL
  if (all(tb$facteur_marge == 1)) {
    avant["marge"] <- list(element)
    return(avant)
  }
  v <- avant$valeurs
  v$qx <- marge$valeurs_marge$qx_apres
  v$intensite <- -log1p(-v$qx)
  # Statut de chaque sortie (décision du mainteneur du 13/12/2026 sur #530,
  # option a) : statut après marge de l'échelle, suivi du statut de la même
  # sortie de la table avant marge (lignes qx et intensite, lues par nom).
  sorties <- SORTIES_TABLE_APRES_MARGE[[tb$echelle[1L]]]
  sorties$statut <- paste0(sorties$statut, " ; statut de la table avant marge : ",
                           avant$sorties$statut[match(sorties$sortie, avant$sorties$sortie)])
  list(axes = avant$axes, cles = avant$cles, valeurs = v,
       sorties = texte_moteur(sorties), intensite_analytique = NULL,
       zone_fermee = avant$zone_fermee, marge = element, ponderation = avant$ponderation)
}
