# -----------------------------------------------------------------------------
#  R/fermeture.R : module `fermeture`, étape `fermeture` (méthodes de
#  Denuit-Goderniaux, issue #430, et de Kannisto K2 et K1, issue #431) et
#  assemblage de la table finale `x$table` (ADR 0020, points 2 à 8 et 16,
#  annotations du 01/12/2026 (M655) et du 02/12/2026 (M657 à M659) ;
#  spécifications de l'implémentation et des tests d'actuary-approfondi,
#  commentaires 7324853735 de #430 et 7337279363 de #431 ; E2.12, E2.27)
#
#  - METHODES_FERMETURE, ETATS_TABLE_FINALE, ETATS_OBSERVATION_FERMEE,
#    ETATS_GROUPE_FERMEE, ETATS_PRODUCTEUR_EXCLUS_FERMETURE, textes fixes
#    (sorties de la table finale, forme, référence de méthode, écarts,
#    statuts de l'étape) ;
#  - controler_methode_fermeture(), controler_parametres_fermeture() :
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
#    16.4 ; jamais grille_plage(), qui garde la dernière année) ;
#  - calculer_fermeture() : fonction d'étape ; elle lit la table construite
#    et la table d'exposition, en valeur, jamais etapes$lissage ni
#    etapes$positionnement (ADR 0020, point 6.3) ;
#  - table_finale() : producteur unique de x$table (ADR 0020, point 2),
#    fonction pure, appelée une seule fois par construire_table() ; sous
#    Kannisto, intensite_analytique (paramètres ln b et c par segment) et
#    troisième ligne de `sorties`.
#
#  Ce module n'appelle que `outils` (refuser(), formuler(), forme_exacte(),
#  valeurs_entieres_double(), avertissements_vides(), texte_moteur(),
#  denombrement_entier() : décès en integer, ADR 0009, point 9.6) et
#  `donnees` (citer(), liste_guillemets(), MODALITES_SEXE, AGE_ABERRANT)
#  (ADR 0007, point 2.1 ; ADR 0020, point 13). Aucun aléa, aucun verdict.
# -----------------------------------------------------------------------------

# Méthodes de fermeture (#430 ; #431 : kannisto_k2 et kannisto_k1) : valeurs
# du paramètre gouvernant `methode` ; toutes ont une plage d'ajustement.
METHODES_FERMETURE <- c("denuit_goderniaux", "kannisto_k2", "kannisto_k1")

# Libellés des méthodes dans les messages (spécification de #431, § 1.1).
LIBELLES_METHODE_FERMETURE <- c(denuit_goderniaux = "Denuit-Goderniaux", kannisto_k2 = "Kannisto K2",
                                kannisto_k1 = "Kannisto K1")
METHODES_KANNISTO <- c("kannisto_k2", "kannisto_k1")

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
# resultat$observations_groupes (spécification, § 1.6).
ETATS_OBSERVATION_FERMEE <- c("produite", "exposition_nulle", "fin_de_table", "exposition_centrale_absente")
ETATS_GROUPE_FERMEE <- c("produite", "ensemble_vide", "attendus_nuls", "exposition_centrale_absente")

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
  "forme ln q = c(\u03c9 \u2212 x)\u00b2, q_\u03c9 = 1, d\u00e9riv\u00e9e nulle en \u03c9 ; ad\u00e9quation non document\u00e9e par une source lue (II1291-15,",
  "\u00a7 6 : partie compl\u00e9t\u00e9e \u00ab pas valid\u00e9e \u00bb)")

# Référence de méthode (statuts de docs/recherche/2026-11-05-sources-v1.md :
# II1291-11 v1.4, § 2.5, vérifié ; article de 2005 non lu). Texte visé par
# actuary (reprise de #430).
REFERENCE_METHODE_DENUIT_GODERNIAUX <- paste(
  "note II1291-11 v1.4, \u00ab Construction et validation des r\u00e9f\u00e9rences de mortalit\u00e9 de place \u00bb, fichier",
  "II1291-11_v1.4.pdf (jeu ISFA), SHA-256 57d86b3286b75105fba2602b38b43cd07f0329d68b92f019f96afd4607d25e3e,",
  "\u00a7 2.5, p. 9/37 (paragraphe \u00ab Fermeture des tables \u00bb) ; r\u00e9f\u00e9rence de place, \u00e9carts document\u00e9s ; fermeture",
  "d\u00e9crite d'apr\u00e8s cette note ; Denuit et Goderniaux (2005), \u00ab Closing and projecting life tables using",
  "log-linear models \u00bb, Bulletin of the Swiss Association of Actuaries (1), 29-48 : non lu, aucune forme",
  "n'est attribu\u00e9e \u00e0 l'article")

# Écarts documentés (E1 ; spécification, § 1.8 et constat C2).
ECARTS_DENUIT_GODERNIAUX <- paste(
  "\u03c9 et x* d\u00e9clar\u00e9s, ni fix\u00e9s ni choisis par l'outil ; quatre \u00e9carts d'ELT 1.7 non retenus, qui changent la",
  "valeur : plage born\u00e9e \u00e0 100 ans, x* choisi par le R\u00b2 ajust\u00e9 d'une quadratique non contrainte, \u03c9 = 130 \u00e9crit en",
  "dur, moyenne g\u00e9om\u00e9trique sur \u00b1 5 \u00e2ges au raccord ; l'estimation de c en deux temps par ELT donne la m\u00eame valeur",
  "(z = (\u03c9 \u2212 x)\u00b2 est dans l'espace des quadratiques) ; coquille de la note 2 de II1291-11 v1.4, p. 9/37",
  "(q = 1 \u2212 exp(1 \u2212 \u03c6)), non reprise.")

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
    c("intervalle", paste("intervalle exact de Poisson (Garwood) sur O/A, au niveau d\u00e9clar\u00e9 : [qgamma((1 \u2212 niveau)/2, O),",
                          "qgamma((1 + niveau)/2, O + 1)] / A, borne inf\u00e9rieure 0 si O = 0 ; exact sous O ~ Poisson(\u03b8 A)",
                          "\u00e0 table fix\u00e9e ; il porte sur O/A, non sur la loi de fermeture ; non calibr\u00e9 aux \u00e2ges remplac\u00e9s",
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
      "ad\u00e9quation : Lignes directrices mortalit\u00e9 (Institut des actuaires, 2006), chap. 3, II.5, p. 25/40 \u2014",
      "d'apr\u00e8s Thatcher, Kannisto et Vaupel (1998), sur la mortalit\u00e9 aux \u00e2ges de 80 ans et plus",
      "(donn\u00e9es de population), mod\u00e8le parmi ceux qui donnent les meilleurs ajustements, utilisable \u00ab pour",
      "prolonger les courbes de mortalit\u00e9 \u00bb ; Thatcher et al. (1998) : d\u00e9finition (logit \u03bc",
      "lin\u00e9aire en l'\u00e2ge) v\u00e9rifi\u00e9e, \u00e9criture param\u00e9trique au statut \u00ab incertain \u00bb",
      "; limites : p. 24/40, divergence des mod\u00e8les aux \u00e2ges tr\u00e8s \u00e9lev\u00e9s (\u00ab m\u00eame avec",
      "un ajustement tr\u00e8s similaire sur la plage 80-100 ans, on observe une divergence au-del\u00e0 de 100 ans",
      "\u00bb) ; p. 22/40, mod\u00e8les \u00ab largement valid\u00e9s pour des donn\u00e9es de population",
      "g\u00e9n\u00e9rale \u00bb, l'homog\u00e9n\u00e9it\u00e9 de la population \u00e9tudi\u00e9e \u00e9tant \u00e0",
      "v\u00e9rifier pour des donn\u00e9es d'assurance ; le mod\u00e8le n'a pas d'\u00e2ge limite (p. 24/40 : \u00ab il",
      "n'existe pas de limite maximale \u00e0 la dur\u00e9e de vie humaine \u00bb) : q_\u03c9 = 1 tronque le mod\u00e8le",
      "(convention de l'outil)")

REFERENCE_METHODE_KANNISTO <- paste("Institut des actuaires, Lignes directrices mortalit\u00e9 (recommandation du 20 juin 2006), chap. 3, II.5, p. 24",
      "et 25/40, https://www.institutdesactuaires.com/global/gene/link.php?doc_id=173&fg=1, consult\u00e9 le 02/12/2026,",
      "SHA-256 70ba7463b840bb4fd378dd05c7dad66213239d0bb033ea126b7b0b4669d26835 ; Thatcher A. R., Kannisto V., Vaupel J.",
      "W. (1998), The Force of Mortality at Ages 80 to 120, Odense Monographs on Population Aging 5 : ajustement par",
      "maximum de vraisemblance binomial sur 80-98 ans (K3), non retenu")

ECARTS_KANNISTO <- paste("K3 (maximum de vraisemblance binomial de la source, 80-98 ans) non retenu (E2.12, M80) ; K2 : vraisemblance de",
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
# Kannisto ajustée).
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
    c("intervalles_parametres", paste("intervalles de Wald \u03b8\u0302_j \u00b1 z se_j, z = qnorm((1 + niveau)/2),",
                                          "erreurs types tir\u00e9es de l'inverse de l'information de Fisher attendue au",
                                          "point estim\u00e9, calcul\u00e9e sur la plage d'ajustement ; asymptotiques et",
                                          "conditionnels \u00e0 la forme de Kannisto (l'erreur de mod\u00e8le n'est pas",
                                          "couverte) ; trop \u00e9troits en cas de surdispersion",
                                          "(h\u00e9t\u00e9rog\u00e9n\u00e9it\u00e9, d\u00e9pendance entre contrats d'une",
                                          "m\u00eame t\u00eate)")),
    c("force_cellule", paste("\u0394H_x = H(x + 1) \u2212 H(x) = log1p(plogis(ln b + c x) expm1(c))/c, identit\u00e9",
                                 "exacte (forme close) \u00e9valu\u00e9e par approximation num\u00e9rique (quelques",
                                 "unit\u00e9s de dernier rang) ; q_x = 1 \u2212 exp(\u2212\u0394H_x)")),
    c("intervalle_force_cellule", paste("m\u00e9thode delta sur logit \u0394H_x : bornes plogis(logit \u0394H_x",
                                            "\u00b1 z se), dans ]0, 1[, z = qnorm((1 + niveau)/2) ; asymptotique,",
                                            "conditionnel \u00e0 la forme de Kannisto, m\u00eame r\u00e9serve de",
                                            "surdispersion ; aux \u00e2ges de la plage d'ajustement seulement")),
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
    c("intervalle", paste("intervalle exact de Poisson (Garwood) sur O/A, au niveau d\u00e9clar\u00e9 : [qgamma((1",
                              "\u2212 niveau)/2, O), qgamma((1 + niveau)/2, O + 1)] / A, borne inf\u00e9rieure 0 si O = 0",
                              "; exact sous O ~ Poisson(\u03b8 A) \u00e0 table fix\u00e9e ; il porte sur O/A, non sur la",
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
                                      "porte un biais de forme (constat de calcul : \u22121,6e-4 en relatif pour b =",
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
    c("intervalle", paste("intervalle exact de Poisson (Garwood) sur O/A, au niveau d\u00e9clar\u00e9 : [qgamma((1",
                              "\u2212 niveau)/2, O), qgamma((1 + niveau)/2, O + 1)] / A, borne inf\u00e9rieure 0 si O = 0",
                              "; exact sous O ~ Poisson(\u03b8 A) \u00e0 table fix\u00e9e ; il porte sur O/A, non sur la",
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

# Libellé d'un segment cité dans un message : « sexe = « H », segment = « a » »
# (valeurs citées par citer()), « unique (sans segmentation) » sans
# segmentation. `valeurs` : character nommé par rôle.
libelle_segment_fermeture <- function(valeurs) {
  if (!length(valeurs)) return(formuler("unique (sans segmentation)"))
  paste(formuler("%s = \u00ab %s \u00bb", citer(names(valeurs)), citer(unname(valeurs))), collapse = ", ")
}

# Âge du plan écrit dans un message : %g d'un double unique, sinon une mention
# (texte formé, inséré par %s).
texte_age_fermeture <- function(v) {
  if (is.double(v) && length(v) == 1L) formuler("%g", v) else formuler("(valeur non double)")
}

# Contrôle les valeurs des paramètres de l'étape `fermeture` (les noms et la
# présence sont contrôlés par valider_plan() ; la méthode, par
# controler_methode_fermeture()), dans l'ordre de la spécification, § 1.3 :
# niveau_fermeture_invalide ; designateurs_fermeture_invalides (tous les
# défauts cités) ; longueur_parametre_fermeture (tous les paramètres en
# défaut cités ; aucun recyclage) ; age_raccordement_invalide ;
# age_fin_table_invalide (dont omega > AGE_ABERRANT, M655, P2) ;
# provenance_age_fin_table_invalide ; puis, segment par segment dans l'ordre
# déclaré, premier défaut : age_fin_table_inferieur_raccordement,
# raccordement_hors_plage, age_fin_table_dans_plage (R2) ; sous toute
# méthode de METHODES_FERMETURE (#431 : toutes ont une plage d'ajustement) :
# plage_ajustement_invalide (préfixe « Fermeture (<libellé>) »),
# raccordement_avant_ajustement.
# x_max < omega découle de R2 et de x_max <= max(plage) : aucune branche
# propre. Paramètres absents : missing() (seuls ceux de la méthode peuvent
# l'être, leur présence étant contrôlée avant). `segmentation` : champ du
# plan ; `plage_table_construite` : plage_ages de l'étape productrice,
# contrôlée avant elle. Module fermeture. Rend TRUE, invisible.
controler_parametres_fermeture <- function(methode, niveau, cle_sexe, cle_segment, age_raccordement, age_fin_table,
                                           provenance_age_fin_table, age_min_ajustement, age_max_ajustement,
                                           segmentation, plage_table_construite) {
  if (!forme_exacte(niveau, "double") || length(niveau) != 1L || !is.finite(niveau) || niveau <= 0 || niveau >= 1)
    refuser("fermeture", "niveau_fermeture_invalide",
            formuler(paste("Fermeture : le niveau de l'intervalle exact de Poisson des observations en zone ferm\u00e9e",
                           "(niveau) doit \u00eatre un nombre double unique, fini, 0 < niveau < 1.")),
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
  avec_plage <- methode %in% METHODES_FERMETURE
  if (avec_plage) {
    par_segment$age_min_ajustement <- if (!missing(age_min_ajustement)) age_min_ajustement
    par_segment$age_max_ajustement <- if (!missing(age_max_ajustement)) age_max_ajustement
  }
  longueurs <- names(par_segment)[lengths(par_segment) != k]
  if (length(longueurs))
    refuser("fermeture", "longueur_parametre_fermeture",
            formuler(paste("Fermeture : le(s) param\u00e8tre(s) %s doit(vent) porter une valeur par segment d\u00e9clar\u00e9 (%d) ;",
                           "aucune valeur n'est \u00e9tendue d'un segment \u00e0 l'autre."),
                     liste_guillemets(longueurs), k),
            list(parametre = longueurs, segments = k))
  if (!valeurs_entieres_double(age_raccordement) || any(age_raccordement < 0) ||
      any(age_raccordement > .Machine$integer.max))
    refuser("fermeture", "age_raccordement_invalide",
            formuler(paste("Fermeture : l'\u00e2ge de raccordement (age_raccordement) doit \u00eatre un vecteur double de valeurs",
                           "enti\u00e8res finies, positives ou nulles (un integer est refus\u00e9).")),
            list(age_raccordement = age_raccordement))
  if (!valeurs_entieres_double(age_fin_table) || any(age_fin_table < 0) || any(age_fin_table > AGE_ABERRANT))
    refuser("fermeture", "age_fin_table_invalide",
            formuler(paste("Fermeture : l'\u00e2ge de fin de table (age_fin_table) doit \u00eatre un vecteur double de valeurs",
                           "enti\u00e8res finies, au plus %d (q_\u03c9 = 1)."), AGE_ABERRANT),
            list(age_fin_table = age_fin_table, age_maximal = AGE_ABERRANT))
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
  xr <- as.integer(age_raccordement)
  om <- as.integer(age_fin_table)
  pmin_ <- as.integer(plage_table_construite[1L])
  pmax_ <- as.integer(plage_table_construite[2L])
  for (i in seq_len(k)) {
    if (om[i] <= xr[i])
      refuser("fermeture", "age_fin_table_inferieur_raccordement",
              formuler(paste("Fermeture, segment %s : l'\u00e2ge de fin de table (%d) doit \u00eatre strictement sup\u00e9rieur \u00e0 l'\u00e2ge",
                             "de raccordement (%d)."), libelle_segment_fermeture(segs_decl[[i]]), om[i], xr[i]),
              list(segment = i, age_fin_table = om[i], age_raccordement = xr[i]))
    if (xr[i] < pmin_ || xr[i] > pmax_ + 1L)
      refuser("fermeture", "raccordement_hors_plage",
              formuler(paste("Fermeture, segment %s : l'\u00e2ge de raccordement %d doit \u00eatre compris entre %d et %d (premier",
                             "\u00e2ge de la plage de la table construite, et dernier \u00e2ge plus un) : au-del\u00e0, la table finale",
                             "aurait un trou."), libelle_segment_fermeture(segs_decl[[i]]), xr[i], pmin_, pmax_ + 1L),
              list(segment = i, age_raccordement = xr[i], plage_table_construite = plage_table_construite))
    if (om[i] <= pmax_)
      refuser("fermeture", "age_fin_table_dans_plage",
              formuler(paste("Fermeture, segment %s : l'\u00e2ge de fin de table %d n'est pas sup\u00e9rieur au dernier \u00e2ge de la",
                             "plage de la table construite (%d) : des valeurs estim\u00e9es dispara\u00eetraient et q = 1 serait",
                             "impos\u00e9 \u00e0 un \u00e2ge estim\u00e9 ; \u03c9 \u00e9gal \u00e0 ce dernier \u00e2ge plus un est admis."),
                       libelle_segment_fermeture(segs_decl[[i]]), om[i], pmax_),
              list(segment = i, age_fin_table = om[i], plage_table_construite = plage_table_construite))
    if (avec_plage) {
      xs <- age_min_ajustement[i]; xm <- age_max_ajustement[i]
      if (!valeurs_entieres_double(xs) || !valeurs_entieres_double(xm) ||
          !(pmin_ <= xs && xs < xm && xm <= pmax_))
        refuser("fermeture", "plage_ajustement_invalide",
                formuler(paste("Fermeture (%s), segment %s : la plage d'ajustement [%s, %s] doit v\u00e9rifier",
                               "%d <= x* < x_max <= %d (au moins deux \u00e2ges, dans la plage de la table construite)."),
                         texte_moteur(LIBELLES_METHODE_FERMETURE[[methode]]), libelle_segment_fermeture(segs_decl[[i]]), texte_age_fermeture(xs), texte_age_fermeture(xm), pmin_, pmax_),
                list(segment = i, age_min_ajustement = xs, age_max_ajustement = xm,
                     plage_table_construite = plage_table_construite))
      if (xr[i] < xs)
        refuser("fermeture", "raccordement_avant_ajustement",
                formuler("Fermeture, segment %s : l'\u00e2ge de raccordement %d pr\u00e9c\u00e8de la plage d'ajustement (premier \u00e2ge %d).",
                         libelle_segment_fermeture(segs_decl[[i]]), xr[i], as.integer(xs)),
                list(segment = i, age_raccordement = xr[i], age_min_ajustement = xs))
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
# libelle_segment_fermeture() (NULL : non précisé, appel direct).
valeurs_denuit_goderniaux <- function(c, ages, omega, segment = NULL) {
  v <- exp(c * (as.double(omega) - as.double(ages))^2)
  degeneres <- which(v == 0 | v == 1)
  if (length(degeneres)) {
    i <- degeneres[1L]
    refuser("fermeture", "denuit_goderniaux_valeur_degeneree",
            formuler(paste("Fermeture (Denuit-Goderniaux), segment %s : la valeur ferm\u00e9e vaut %s \u00e0 l'\u00e2ge %d (< \u03c9), par",
                           "d\u00e9passement de la double pr\u00e9cision (c = %s) ; changer la plage d'ajustement ou \u03c9."),
                     if (is.null(segment)) formuler("(non pr\u00e9cis\u00e9)") else libelle_segment_fermeture(segment),
                     formuler("%.17g", v[i]),
                     as.integer(ages[i]), formuler("%.17g", c)),
            list(segment = segment, age = as.integer(ages[i]), valeur = v[i], c = c))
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
# kannisto_k2 ou kannisto_k1 (libellé du message).
valeurs_kannisto <- function(ln_b, c, ages, segment = NULL, methode) {
  v <- if (is.finite(expm1(c))) -expm1(-force_cellule_kannisto(ln_b, c, as.double(ages))) else rep(NaN, length(ages))
  degeneres <- which(is.na(v) | !(v > 0 & v < 1))
  if (length(degeneres)) {
    i <- degeneres[1L]
    refuser("fermeture", "kannisto_valeur_degeneree",
            formuler(paste("Fermeture (%s), segment %s : la valeur ferm\u00e9e vaut %s \u00e0 l'\u00e2ge %d (< \u03c9), hors de ]0, 1[",
                           "en double pr\u00e9cision (ln b = %s, c = %s) ; changer la plage d'ajustement."),
                     texte_moteur(LIBELLES_METHODE_FERMETURE[[methode]]),
                     if (is.null(segment)) formuler("(non pr\u00e9cis\u00e9)") else libelle_segment_fermeture(segment),
                     formuler("%.17g", v[i]), as.integer(ages[i]), formuler("%.17g", ln_b), formuler("%.17g", c)),
            list(segment = segment, age = as.integer(ages[i]), valeur = v[i], ln_b = ln_b, c = c))
  }
  v
}

# S(omega) / S(x_r) = exp(-(H(omega) - H(x_r))) sous la loi ajustée non
# tronquée, en forme close (même identité que force_cellule_kannisto() sur
# [x_r, omega) ; A6, § 1.8) ; réemployée par #432. Forme hybride (suites de
# l'audit de #431, C2 ; spécification d'actuary-approfondi de #236, § 7) : la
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

# --- observations en zone fermée (A3 ; ADR 0020, point 16.4 ; spécification, § 1.6)

# Intervalle exact de Poisson (Garwood) de O/A au niveau `niveau` : même
# arithmétique que stats::poisson.test(O, A, conf.level = niveau)$conf.int.
intervalle_garwood_fermeture <- function(o, a, niveau) {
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
#   sommes_zone_fermee() sur ces âges ; niveau.
# Rend list(ages, groupes) : data.frame des âges (omega compris) et des deux
# groupes (remplacee, extrapolee à exposition positive).
observations_zone_fermee <- function(cles, ages_fermes, sommes, niveau) {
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
    b <- intervalle_garwood_fermeture(base$evenements, A, niveau)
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
  list(ages = ages_df, groupes = groupes_df)
}

# --- fonction d'étape ----------------------------------------------------------------

# Restitutions propres à Kannisto K2 d'un segment (§ 1.4 et 1.6), à partir du
# point estimé : erreurs types et covariance de theta = (ln b, c) par
# l'inverse de l'information de Fisher attendue I(phi^) (transformée par T =
# [[1, -t0], [0, 1]]), intervalles de Wald, et par âge de la plage : force de
# cellule (forme close sur (ln b, c)), bornes de la méthode delta sur logit,
# attendus, résidus de Pearson et de déviance (0 ln 0 = 0), état.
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

# Fonction d'étape `fermeture` (#430, #431 ; spécifications de #430, § 1.3 à
# 1.6, et de #431, § 1.4 à 1.6).
#   construite   : table construite de l'étape productrice (contrat contrôlé
#                  par construire_table()), en valeur ; plage_ages : sa plage ;
#   exposition   : table de l'étape exposition ; par_annee, segmentation ;
#   methode, niveau, cle_sexe, cle_segment, age_raccordement, age_fin_table,
#   provenance_age_fin_table, age_min_ajustement, age_max_ajustement :
#   valeurs du plan, contrôlées par valider_plan().
# Refus, dans l'ordre, tous les cas fautifs cités dans l'ordre des segments de
# la table construite : segments_fermeture_discordants ; fermeture_apres_q_un
# (R3 : q = 1 à un âge < x_r), toutes méthodes ; puis
#   - Denuit-Goderniaux : etat_producteur_exclu (R9 : âge de [x*, x_max] à un
#     état de ETATS_PRODUCTEUR_EXCLUS_FERMETURE) ;
#     denuit_goderniaux_taux_hors_domaine (q hors de ]0, 1[ sur [x*, x_max]) ;
#     denuit_goderniaux_valeur_degeneree (valeurs_denuit_goderniaux()) ;
#   - Kannisto K1 : etat_producteur_exclu ; kannisto_k1_taux_hors_domaine
#     (m hors de ]0, 1[) ; kannisto_k1_pente_non_positive ;
#     kannisto_valeur_degeneree (valeurs_kannisto(), puis
#     survie_kannisto_controlee()) ;
#   - Kannisto K2 (états du producteur non lus, ADR 0020, point 16.9) :
#     kannisto_k2_exposition_centrale_absente ;
#     kannisto_k2_deces_sans_exposition ; kannisto_k2_ages_insuffisants ;
#     kannisto_k2_sans_deces ; puis, segment par segment, premier en défaut :
#     kannisto_k2_non_convergence, kannisto_k2_information_non_definie_positive,
#     kannisto_k2_pente_non_positive ; kannisto_valeur_degeneree (idem).
# Sous K2, décès et exposition centrale de la plage sont sommés par
# sommes_zone_fermee() (années comprises sous par_annee, constat C4).
# Rend list(parametres, resultat (segments, ajustement_ages sous K2
# seulement, ages_fermes, remplacement, observations_ages,
# observations_groupes), diagnostics, avertissements), aucun avertissement.
calculer_fermeture <- function(construite, plage_ages, exposition, par_annee, segmentation, methode, niveau, cle_sexe,
                               cle_segment, age_raccordement, age_fin_table, provenance_age_fin_table,
                               age_min_ajustement, age_max_ajustement) {
  if (!(length(methode) == 1L && methode %in% METHODES_FERMETURE))
    stop("calculer_fermeture() : m\u00e9thode de fermeture non mise en \u0153uvre (erreur de programmation).", call. = FALSE)
  libelle <- LIBELLES_METHODE_FERMETURE[[methode]]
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
  xr <- as.integer(age_raccordement[j]); om <- as.integer(age_fin_table[j])
  xs <- as.integer(age_min_ajustement[j]); xm <- as.integer(age_max_ajustement[j])
  prov <- provenance_age_fin_table[j]
  pmax_ <- as.integer(plage_ages[2L]); pmin_ <- as.integer(plage_ages[1L])
  lignes_seg <- lapply(segs, function(s) which(cle_tc == s))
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
            formuler(paste("Fermeture : q = 1 \u00e0 un \u00e2ge estim\u00e9, en de\u00e7\u00e0 de l'\u00e2ge de raccordement (%s : segment, \u00e2ge, \u00e9tat",
                           "du producteur) ; la table aurait l_x nul puis des \u00e2ges \u00e0 q < 1. Placer l'\u00e2ge de raccordement",
                           "au plus \u00e0 cet \u00e2ge."),
                     paste(formuler("%s, \u00e2ge %d, \u00e9tat \u00ab %s \u00bb", vapply(valeurs_seg[q_un$s], libelle_segment_fermeture, ""),
                                    construite$age[q_un$f], citer(construite$etat[q_un$f])), collapse = " ; ")),
            list(segment = valeurs_seg[q_un$s], age = construite$age[q_un$f], etat = construite$etat[q_un$f]))
  dans_p <- function(s, l) construite$age[l] >= xs[s] & construite$age[l] <= xm[s]
  if (methode != "kannisto_k2") {
    exclus <- cas(function(s, l) dans_p(s, l) & construite$etat[l] %in% ETATS_PRODUCTEUR_EXCLUS_FERMETURE)
    if (length(exclus$f))
      refuser("fermeture", "etat_producteur_exclu",
              formuler(paste("Fermeture : \u00e2ge(s) de la plage d'ajustement \u00e0 un \u00e9tat que la m\u00e9thode ne peut lire (%s :",
                             "segment, \u00e2ge, \u00e9tat) ; l'\u00e2ge n'est pas exclu en silence : d\u00e9placer x* ou x_max."),
                       paste(formuler("%s, \u00e2ge %d, \u00e9tat \u00ab %s \u00bb", vapply(valeurs_seg[exclus$s], libelle_segment_fermeture, ""),
                                      construite$age[exclus$f], citer(construite$etat[exclus$f])), collapse = " ; ")),
              list(segment = valeurs_seg[exclus$s], age = construite$age[exclus$f], etat = construite$etat[exclus$f]))
  }
  if (methode == "denuit_goderniaux") {
    hors <- cas(function(s, l) dans_p(s, l) & !(construite$qx[l] > 0 & construite$qx[l] < 1))
    if (length(hors$f))
      refuser("fermeture", "denuit_goderniaux_taux_hors_domaine",
              formuler(paste("Fermeture (Denuit-Goderniaux) : ln q n'est d\u00e9fini que pour 0 < q < 1 sur la plage",
                             "d'ajustement ; hors domaine : %s (segment, \u00e2ge, q, \u00e9tat)."),
                       paste(formuler("%s, \u00e2ge %d, q = %s, \u00e9tat \u00ab %s \u00bb",
                                      vapply(valeurs_seg[hors$s], libelle_segment_fermeture, ""), construite$age[hors$f],
                                      formuler("%.17g", construite$qx[hors$f]), citer(construite$etat[hors$f])),
                             collapse = " ; ")),
              list(segment = valeurs_seg[hors$s], age = construite$age[hors$f], qx = construite$qx[hors$f],
                   etat = construite$etat[hors$f]))
  }
  cle_expo <- cle_de(exposition)
  avec_centrale <- "exposition_centrale" %in% names(exposition)
  # Ajustements, par segment : list(ln_b, c, ...) selon la méthode.
  ajust <- vector("list", length(segs))
  if (methode == "kannisto_k1") {
    hors <- cas(function(s, l) dans_p(s, l) & !(-log1p(-construite$qx[l]) > 0 & -log1p(-construite$qx[l]) < 1))
    if (length(hors$f))
      refuser("fermeture", "kannisto_k1_taux_hors_domaine",
              formuler(paste("Fermeture (Kannisto K1) : logit m_x n'est d\u00e9fini que pour 0 < m_x < 1, soit 0 < q_x < 1 \u2212 e\u207b\u00b9",
                             "(\u2248 0,632), sur la plage d'ajustement ; hors domaine : %s (segment, \u00e2ge, q, \u00e9tat)."),
                       paste(formuler("%s, \u00e2ge %d, q = %s, \u00e9tat \u00ab %s \u00bb",
                                      vapply(valeurs_seg[hors$s], libelle_segment_fermeture, ""), construite$age[hors$f],
                                      formuler("%.17g", construite$qx[hors$f]), citer(construite$etat[hors$f])),
                             collapse = " ; ")),
              list(segment = valeurs_seg[hors$s], age = construite$age[hors$f], qx = construite$qx[hors$f],
                   etat = construite$etat[hors$f]))
    for (s in seq_along(segs)) {
      l <- lignes_seg[[s]]
      ajust[[s]] <- ajuster_kannisto_k1(construite$age[l], construite$qx[l], xs[s], xm[s])
    }
    c_k1 <- vapply(ajust, `[[`, 0, "c")
    neg <- which(!(c_k1 > 0))
    if (length(neg))
      refuser("fermeture", "kannisto_k1_pente_non_positive",
              formuler(paste("Fermeture (Kannisto K1) : la pente \u0109 doit \u00eatre strictement positive (taux croissants avec",
                             "l'\u00e2ge) ; en d\u00e9faut : %s (segment, \u0109)."),
                       paste(formuler("%s, \u0109 = %s", vapply(valeurs_seg[neg], libelle_segment_fermeture, ""), formuler("%.17g", c_k1[neg])), collapse = " ; ")),
              list(segment = valeurs_seg[neg], c = c_k1[neg]))
  }
  if (methode == "kannisto_k2") {
    if (!avec_centrale)
      refuser("fermeture", "kannisto_k2_exposition_centrale_absente",
              formuler(paste("Fermeture (Kannisto K2) : le maximum de vraisemblance de Poisson exige l'exposition centrale,",
                             "absente de la table d'exposition (recette agr\u00e9gats \u00e0 exposition initiale seule) ; d\u00e9clarer le",
                             "r\u00f4le exposition_centrale ou retenir Kannisto K1.")),
              list(colonnes = names(exposition)))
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
              formuler(paste("Fermeture (Kannisto K2) : d\u00e9c\u00e8s \u00e0 un \u00e2ge de la plage d'ajustement d'exposition centrale",
                             "nulle (%s : segment, \u00e2ge, d\u00e9c\u00e8s) ; la vraisemblance y est nulle pour tout param\u00e8tre ;",
                             "l'\u00e2ge n'est pas exclu en silence : d\u00e9placer x* ou x_max."),
                       paste(formuler("%s, \u00e2ge %d, %s d\u00e9c\u00e8s", vapply(valeurs_seg[sd], libelle_segment_fermeture, ""), ad, formuler("%.17g", dd)),
                             collapse = " ; ")),
              list(segment = valeurs_seg[sd], age = ad, evenements = dd))
    n_pos <- vapply(sp, function(e) sum(e$E > 0), 0L)
    peu <- which(n_pos < 2L)
    if (length(peu))
      refuser("fermeture", "kannisto_k2_ages_insuffisants",
              formuler(paste("Fermeture (Kannisto K2) : moins de deux \u00e2ges d'exposition centrale positive sur la plage",
                             "d'ajustement (%s : segment, nombre d'\u00e2ges) ; deux param\u00e8tres ne sont pas identifiables."),
                       paste(formuler("%s, %d", vapply(valeurs_seg[peu], libelle_segment_fermeture, ""), n_pos[peu]), collapse = " ; ")),
              list(segment = valeurs_seg[peu], ages = n_pos[peu]))
    sans <- which(vapply(sp, function(e) sum(e$D), 0) == 0)
    if (length(sans))
      refuser("fermeture", "kannisto_k2_sans_deces",
              formuler(paste("Fermeture (Kannisto K2) : aucun d\u00e9c\u00e8s sur la plage d'ajustement (segment(s) %s) ; le",
                             "maximum de vraisemblance n'existe pas (b \u2192 0)."),
                       paste(vapply(valeurs_seg[sans], libelle_segment_fermeture, ""), collapse = " ; ")),
              list(segment = valeurs_seg[sans]))
    for (s in seq_along(segs)) {
      e <- sp[[s]]
      t0 <- (xs[s] + xm[s] + 1) / 2
      dep <- depart_kannisto_k2(e$ages, e$D, e$E, t0)
      r <- ajuster_kannisto_k2(e$ages, e$D, e$E, t0, dep)
      if (r$etat %in% c("iterations", "pas", "valeur_non_finie"))
        refuser("fermeture", "kannisto_k2_non_convergence",
                formuler(paste("Fermeture (Kannisto K2), segment %s : le maximum de vraisemblance n'est pas atteint (\u00e9tat",
                               "\u00ab %s \u00bb apr\u00e8s %d it\u00e9ration(s), dernier point ln b = %s, c = %s) ; le maximum peut ne",
                               "pas exister (par exemple, d\u00e9c\u00e8s concentr\u00e9s au dernier \u00e2ge de la plage d'ajustement) :",
                               "d\u00e9placer x* ou x_max, ou retenir Kannisto K1."),
                         libelle_segment_fermeture(valeurs_seg[[s]]), citer(r$etat), r$iterations,
                         formuler("%.17g", r$a - r$c * t0), formuler("%.17g", r$c)),
                list(segment = valeurs_seg[[s]], etat = r$etat, iterations = r$iterations, ln_b = r$a - r$c * t0,
                     c = r$c))
      fisher_ok <- identical(r$etat, "convergee") && information_definie_positive(r$I)
      if (!fisher_ok)
        refuser("fermeture", "kannisto_k2_information_non_definie_positive",
                formuler(paste("Fermeture (Kannisto K2), segment %s : la matrice d'information %s n'est pas d\u00e9finie",
                               "positive au point atteint (ln b = %s, c = %s) : le point n'est pas un maximum local strict ou",
                               "les intervalles ne sont pas d\u00e9finis ; d\u00e9placer x* ou x_max, ou retenir Kannisto K1."),
                         libelle_segment_fermeture(valeurs_seg[[s]]), if (identical(r$etat, "information")) formuler("observ\u00e9e")
                         else formuler("de Fisher"),
                         formuler("%.17g", r$a - r$c * t0), formuler("%.17g", r$c)),
                list(segment = valeurs_seg[[s]], etat = r$etat, ln_b = r$a - r$c * t0, c = r$c))
      if (!(r$c > 0))
        refuser("fermeture", "kannisto_k2_pente_non_positive",
                formuler(paste("Fermeture (Kannisto K2), segment %s : la pente estim\u00e9e \u0109 = %s n'est pas strictement",
                               "positive (taux d\u00e9croissants avec l'\u00e2ge sur la plage d'ajustement) ; la loi de Kannisto",
                               "exige c > 0."), libelle_segment_fermeture(valeurs_seg[[s]]), formuler("%.17g", r$c)),
                list(segment = valeurs_seg[[s]], c = r$c))
      ajust[[s]] <- list(ln_b = r$a - r$c * t0, c = r$c, a = r$a, centre = t0, depart = dep, ajustement = r, sp = e)
    }
  }
  # Valeurs fermées et restitutions, par segment.
  seg_l <- fer_l <- rem_l <- obs_a_l <- obs_g_l <- aj_l <- vector("list", length(segs))
  z <- stats::qnorm((1 + niveau) / 2)
  for (s in seq_along(segs)) {
    l <- lignes_seg[[s]]
    cles <- construite[premieres[s], segmentation, drop = FALSE]
    rownames(cles) <- NULL
    ages_z <- seq(xr[s], om[s])
    if (methode == "denuit_goderniaux") {
      a <- ajuster_denuit_goderniaux(construite$age[l], construite$qx[l], xs[s], xm[s], om[s])
      if (!is.finite(a$c) || a$c >= 0)
        stop("calculer_fermeture() : c non fini ou positif ou nul (erreur de programmation).", call. = FALSE)
      q_z <- c(valeurs_denuit_goderniaux(a$c, ages_z[-length(ages_z)], om[s], valeurs_seg[[s]]), 1)
    } else {
      a <- ajust[[s]]
      q_z <- c(valeurs_kannisto(a$ln_b, a$c, ages_z[-length(ages_z)], valeurs_seg[[s]], methode), 1)
    }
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
    o <- observations_zone_fermee(cles, af[c("age", "qx", "etat")], sm, niveau)
    obs_a_l[[s]] <- o$ages
    obs_g_l[[s]] <- o$groupes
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
  kannisto <- methode %in% METHODES_KANNISTO
  parametres <- list(methode = methode, niveau = niveau, cle_sexe = cle_sexe, cle_segment = cle_segment,
                     age_raccordement = age_raccordement, age_fin_table = age_fin_table,
                     provenance_age_fin_table = provenance_age_fin_table, age_min_ajustement = age_min_ajustement,
                     age_max_ajustement = age_max_ajustement, plage_table_construite = plage_ages,
                     forme = texte_moteur(if (kannisto) FORME_KANNISTO else FORME_DENUIT_GODERNIAUX),
                     reference_methode = texte_moteur(if (kannisto) REFERENCE_METHODE_KANNISTO
                                                      else REFERENCE_METHODE_DENUIT_GODERNIAUX),
                     ecarts = texte_moteur(if (kannisto) ECARTS_KANNISTO else ECARTS_DENUIT_GODERNIAUX),
                     statuts = texte_moteur(switch(methode, denuit_goderniaux = STATUTS_FERMETURE,
                                                   kannisto_k2 = STATUTS_KANNISTO_K2, kannisto_k1 = STATUTS_KANNISTO_K1)))
  if (methode == "kannisto_k2") parametres$algorithme <- texte_moteur(ALGORITHME_KANNISTO_K2)
  resultat <- list(segments = segments_df)
  if (methode == "kannisto_k2") resultat$ajustement_ages <- empiler(aj_l)
  resultat <- c(resultat, list(ages_fermes = ages_fermes, remplacement = remplacement,
                               observations_ages = empiler(obs_a_l), observations_groupes = empiler(obs_g_l)))
  list(parametres = parametres, resultat = resultat,
       diagnostics = list(segments_fermes = length(segs), ages_remplaces = sum(ages_fermes$etat == "remplacee"),
                          ages_extrapoles = sum(ages_fermes$etat == "extrapolee"),
                          ages_ajustement = sum(segments_df$ages_ajustement)),
       avertissements = avertissements_vides())
}

# --- table finale (ADR 0020, points 1 à 5) ---------------------------------------------

# Producteur unique de x$table (ADR 0020, point 2.1), fonction pure, appelée
# une fois par construire_table() dès que la table est déterminée.
#   construite : table construite (data.frame) ; plage_ages : sa plage ;
#   fermeture  : resultat de l'étape fermeture, ou NULL sans fermeture ;
#   transition : code de transition (etapes$donnees$parametres$transition) ;
#   segmentation : champ du plan.
# Rend list(axes, cles, valeurs, sorties, intensite_analytique (NULL sans
# fermeture de Kannisto), zone_fermee (NULL sans fermeture)) ; intensite = -log1p(-qx), Inf là où
# qx vaut 1 ; l_fin_sur_l_raccordement = exp(-somme des intensités de x_r à
# omega - 1, dans l'ordre des âges).
table_finale <- function(construite, plage_ages, fermeture, transition, segmentation) {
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
  list(axes = "age", cles = c("transition", segmentation), valeurs = valeurs, sorties = texte_moteur(sorties),
       intensite_analytique = analytique, zone_fermee = zone)
}
