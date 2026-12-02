# -----------------------------------------------------------------------------
#  R/fermeture.R : module `fermeture`, étape `fermeture` (méthode de
#  Denuit-Goderniaux) et assemblage de la table finale `x$table` (issue
#  #430 ; ADR 0020, points 2 à 8 et 16, annotation du 01/12/2026 (M655) ;
#  spécification de l'implémentation et des tests d'actuary-approfondi,
#  commentaire 7324853735 de #430 ; E2.12, E2.27)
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
#  - observations_zone_fermee() : décès, expositions, attendus et O/A en
#    zone fermée, sommés sur les années sous par_annee (ADR 0020, point
#    16.4 ; jamais grille_plage(), qui garde la dernière année) ;
#  - calculer_fermeture() : fonction d'étape ; elle lit la table construite
#    et la table d'exposition, en valeur, jamais etapes$lissage ni
#    etapes$positionnement (ADR 0020, point 6.3) ;
#  - table_finale() : producteur unique de x$table (ADR 0020, point 2),
#    fonction pure, appelée une seule fois par construire_table().
#
#  Ce module n'appelle que `outils` (refuser(), formuler(), forme_exacte(),
#  valeurs_entieres_double(), avertissements_vides(), texte_moteur(),
#  denombrement_entier() : décès en integer, ADR 0009, point 9.6) et
#  `donnees` (citer(), liste_guillemets(), MODALITES_SEXE, AGE_ABERRANT)
#  (ADR 0007, point 2.1 ; ADR 0020, point 13). Aucun aléa, aucun verdict.
# -----------------------------------------------------------------------------

# Méthodes de fermeture de cette version (#430 ; #431 ajoutera kannisto_k2 et
# kannisto_k1) : valeurs du paramètre gouvernant `methode`.
METHODES_FERMETURE <- "denuit_goderniaux"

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
# raccordement_hors_plage, age_fin_table_dans_plage (R2) ; sous
# Denuit-Goderniaux : plage_ajustement_invalide, raccordement_avant_ajustement.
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
  dg <- identical(methode, "denuit_goderniaux")
  if (dg) {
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
    if (dg) {
      xs <- age_min_ajustement[i]; xm <- age_max_ajustement[i]
      if (!valeurs_entieres_double(xs) || !valeurs_entieres_double(xm) ||
          !(pmin_ <= xs && xs < xm && xm <= pmax_))
        refuser("fermeture", "plage_ajustement_invalide",
                formuler(paste("Fermeture (Denuit-Goderniaux), segment %s : la plage d'ajustement [%s, %s] doit v\u00e9rifier",
                               "%d <= x* < x_max <= %d (au moins deux \u00e2ges, dans la plage de la table construite)."),
                         libelle_segment_fermeture(segs_decl[[i]]), texte_age_fermeture(xs), texte_age_fermeture(xm), pmin_, pmax_),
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

# Fonction d'étape `fermeture` (#430 ; spécification, § 1.3 à 1.6).
#   construite   : table construite de l'étape productrice (contrat contrôlé
#                  par construire_table()), en valeur ; plage_ages : sa plage ;
#   exposition   : table de l'étape exposition ; par_annee, segmentation ;
#   methode, niveau, cle_sexe, cle_segment, age_raccordement, age_fin_table,
#   provenance_age_fin_table, age_min_ajustement, age_max_ajustement :
#   valeurs du plan, contrôlées par valider_plan().
# Refus, dans l'ordre, tous les cas fautifs cités dans l'ordre des segments de
# la table construite : segments_fermeture_discordants ; fermeture_apres_q_un
# (R3 : q = 1 à un âge < x_r) ; etat_producteur_exclu (R9 : âge de [x*, x_max]
# à un état de ETATS_PRODUCTEUR_EXCLUS_FERMETURE) ;
# denuit_goderniaux_taux_hors_domaine (q hors de ]0, 1[ sur [x*, x_max]) ;
# puis denuit_goderniaux_valeur_degeneree (valeurs_denuit_goderniaux()).
# Rend list(parametres, resultat (segments, ages_fermes, remplacement,
# observations_ages, observations_groupes), diagnostics, avertissements),
# aucun avertissement.
calculer_fermeture <- function(construite, plage_ages, exposition, par_annee, segmentation, methode, niveau, cle_sexe,
                               cle_segment, age_raccordement, age_fin_table, provenance_age_fin_table,
                               age_min_ajustement, age_max_ajustement) {
  if (!identical(methode, "denuit_goderniaux"))
    stop("calculer_fermeture() : m\u00e9thode de fermeture non mise en \u0153uvre (erreur de programmation).", call. = FALSE)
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
  exclus <- cas(function(s, l) dans_p(s, l) & construite$etat[l] %in% ETATS_PRODUCTEUR_EXCLUS_FERMETURE)
  if (length(exclus$f))
    refuser("fermeture", "etat_producteur_exclu",
            formuler(paste("Fermeture : \u00e2ge(s) de la plage d'ajustement \u00e0 un \u00e9tat que la m\u00e9thode ne peut lire (%s :",
                           "segment, \u00e2ge, \u00e9tat) ; l'\u00e2ge n'est pas exclu en silence : d\u00e9placer x* ou x_max."),
                     paste(formuler("%s, \u00e2ge %d, \u00e9tat \u00ab %s \u00bb", vapply(valeurs_seg[exclus$s], libelle_segment_fermeture, ""),
                                    construite$age[exclus$f], citer(construite$etat[exclus$f])), collapse = " ; ")),
            list(segment = valeurs_seg[exclus$s], age = construite$age[exclus$f], etat = construite$etat[exclus$f]))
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
  # Ajustement et valeurs fermées, par segment.
  cle_expo <- cle_de(exposition)
  avec_centrale <- "exposition_centrale" %in% names(exposition)
  seg_l <- fer_l <- rem_l <- obs_a_l <- obs_g_l <- vector("list", length(segs))
  for (s in seq_along(segs)) {
    l <- lignes_seg[[s]]
    cles <- construite[premieres[s], segmentation, drop = FALSE]
    rownames(cles) <- NULL
    a <- ajuster_denuit_goderniaux(construite$age[l], construite$qx[l], xs[s], xm[s], om[s])
    if (!is.finite(a$c) || a$c >= 0)
      stop("calculer_fermeture() : c non fini ou positif ou nul (erreur de programmation).", call. = FALSE)
    ages_z <- seq(xr[s], om[s])
    q_z <- c(valeurs_denuit_goderniaux(a$c, ages_z[-length(ages_z)], om[s], valeurs_seg[[s]]), 1)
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
    sg$age_min_ajustement <- xs[s]; sg$age_max_ajustement <- xm[s]; sg$ages_ajustement <- as.integer(a$ages)
    sg$c_estime <- a$c; sg$r2_centre <- a$r2_centre; sg$etat_r2 <- a$etat_r2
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
  parametres <- list(methode = methode, niveau = niveau, cle_sexe = cle_sexe, cle_segment = cle_segment,
                     age_raccordement = age_raccordement, age_fin_table = age_fin_table,
                     provenance_age_fin_table = provenance_age_fin_table, age_min_ajustement = age_min_ajustement,
                     age_max_ajustement = age_max_ajustement, plage_table_construite = plage_ages,
                     forme = texte_moteur(FORME_DENUIT_GODERNIAUX),
                     reference_methode = texte_moteur(REFERENCE_METHODE_DENUIT_GODERNIAUX),
                     ecarts = texte_moteur(ECARTS_DENUIT_GODERNIAUX), statuts = texte_moteur(STATUTS_FERMETURE))
  list(parametres = parametres,
       resultat = list(segments = segments_df, ages_fermes = ages_fermes, remplacement = remplacement,
                       observations_ages = empiler(obs_a_l), observations_groupes = empiler(obs_g_l)),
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
# Rend list(axes, cles, valeurs, sorties, intensite_analytique (NULL),
# zone_fermee (NULL sans fermeture)) ; intensite = -log1p(-qx), Inf là où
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
  list(axes = "age", cles = c("transition", segmentation), valeurs = valeurs, sorties = texte_moteur(SORTIES_TABLE_FINALE),
       intensite_analytique = NULL, zone_fermee = zone)
}
