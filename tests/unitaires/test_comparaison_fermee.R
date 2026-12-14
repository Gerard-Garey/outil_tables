# -----------------------------------------------------------------------------
#  tests/unitaires/test_comparaison_fermee.R : fermeture déclarée d'une table
#  de comparaison (issue #529 ; ADR 0024, points 8, 9, 11, 12.2, 15 et 16 ;
#  M917 ; spécification d'actuary-approfondi, commentaire 7625843146 de #529 ;
#  lecture de regulatory-approfondi, commentaire 7625843526) : gouvernant
#  requis methode_fermeture_comparaison de l'étape comparaison (« aucune »
#  explicite), refus nommés, fermer_suite_qx() (module fermeture), lecture
#  fermee ajoutée à la lecture imprimee (colonne de clé lecture, colonne
#  etat_comparaison de qx, colonne lue_fermee de tables, élément fermetures,
#  ligne lecture_fermee des statuts), règle de lecture d'une table fermée
#  (q = 1 écrit à l'âge de fin, aucune marque R1), fermeture puis lecture
#  décalée, mentions du rapport figé (« hypothèse de l'utilisateur »), clés
#  naturelles, rejeu.
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : motifs et modules des refus, ordre des
#    colonnes, états, âges, textes des mentions ;
#  - identité exacte (identical()) : lignes de lecture imprimee contre le même
#    plan sous « aucune », empreintes des tables, rejeu, aller-retour du plan ;
#  - recoupement par calcul direct (arithmétique différente de celle du
#    moteur) : paramètres et valeurs des méthodes de Denuit-Goderniaux
#    (lm.fit) et de Kannisto K1 (lm.fit, différence des H(x) en log1p(exp())),
#    facteurs de rente par cumprod(1 - q), à 1e-12 en relatif.
#  Jeux : ceux de tests/unitaires/test_comparaison.R (agrégats écrits à la
#  main, loi de Gompertz-Makeham, tables de comparaison écrites à la main),
#  recopiés ici, et tables embarquées ; aucune étape aléatoire. Témoins de
#  mutation : chaque test nomme la mutation qui le fait échouer.
# -----------------------------------------------------------------------------

D_ <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
controle <- function(r, motif, module = "validation", fragment = NULL) {
  if (is.null(r)) return("aucun refus levé")
  if (!identical(r$module, module)) return(sprintf("module « %s » (motif %s)", r$module, r$motif))
  if (!identical(r$motif, motif)) return(sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  if (!is.null(fragment) && !all(vapply(fragment, grepl, NA, conditionMessage(r), fixed = TRUE)))
    return(sprintf("message « %s »", conditionMessage(r)))
  TRUE
}
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], unlist(l[!k]), collapse = " ; ") }
modifier <- function(l, ...) { v <- list(...); for (n in names(v)) l[n] <- list(v[[n]]); l }
sans <- function(l, n) l[setdiff(names(l), n)]
html <- function(x) { h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"; h }
compter <- function(motif, texte) lengths(regmatches(texte, gregexpr(motif, texte, fixed = TRUE)))
ecart_rel <- function(a, b) max(abs(a / b - 1))
lignes_de <- function(d, k) { d <- d[k, , drop = FALSE]; rownames(d) <- NULL; d }

# --- jeux (ceux de test_comparaison.R) ---------------------------------------

AGES <- 40:95
mu_vrai <- function(x, f) f * (2e-4 + 2.5e-5 * 1.1^x)
EC <- round(2000 * exp(-0.03 * (AGES - 40)), 3)
JEU <- local({
  j <- data.frame(sexe = rep(c("H", "F"), each = length(AGES)), age = as.double(c(AGES, AGES)),
                  exposition_centrale = c(EC, EC * 1.1), stringsAsFactors = FALSE)
  j$evenements <- round(j$exposition_centrale * mu_vrai(j$age, ifelse(j$sexe == "H", 1, 0.6)))
  j$exposition_initiale <- j$exposition_centrale + j$evenements / 2
  j
})
ROLES <- c(sexe = "sexe", age = "age", evenements = "evenements", exposition_initiale = "exposition_initiale",
           exposition_centrale = "exposition_centrale")
q_ref <- function(f) -expm1(-mu_vrai(0:120, f))
T_HF <- table_reference(data.frame(age = rep(0:120, 2L), sexe = rep(c("H", "F"), each = 121L),
                                   qx = c(q_ref(1.2), q_ref(0.7)), stringsAsFactors = FALSE),
                        "Gompertz-Makeham écrite à la main", "importee",
                        "valeurs écrites dans tests/unitaires/test_comparaison_fermee.R")
# Table de comparaison importée du moment (H, F), âges 30 à 105.
T_CMP <- table_reference(data.frame(age = rep(30:105, 2L), sexe = rep(c("H", "F"), each = 76L),
                                    qx = c(q_ref(1.5)[31:106], q_ref(0.9)[31:106]), stringsAsFactors = FALSE),
                         "comparaison écrite à la main", "importee",
                         "valeurs écrites dans tests/unitaires/test_comparaison_fermee.R")
T_TH <- table_embarquee("TH 00-02")
DEC_TH <- "Décalages d'âge TH 00-02"
POS <- list(methode = "smr", table_reference = "tv", plage_ages = c(40, 90), niveau = 0.95)
COMP <- list(comparaison = c("H_rente", "F_rente"), cle_sexe = c("H", "F"), cle_segment = character(0),
             nature = c("rente_viagere", "rente_viagere"), domaine = c("tarif", "tarif"), table = c("cmp", "cmp"),
             sexe_table = c("H", "F"), decalages = c("aucun", "aucun"), cellules_tarif = "ages",
             ages_tarif = c(60, 65), taux_tarif = c(0, 0.02), cellules_provisions = "aucune",
             convention_paiement = "a_echoir", durees = c(1, 10), methode_fermeture_comparaison = "aucune")
plan_c <- function(comparaison = COMP) {
  list(transition = list(depart = "vivant", arrivee = "deces"),
       periode = list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), delai_declaration = 0,
       segmentation = "sexe",
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                             usage_declare = character(0)),
       etapes = list(donnees = list(exclusions = character(0)),
                     exposition = list(convention = "dernier_anniversaire", par_annee = FALSE),
                     positionnement = POS, comparaison = comparaison))
}
TABLES <- list(tv = T_HF, cmp = T_CMP)
construire <- function(p, tables = TABLES) construire_table(JEU, ROLES, p, tables_reference = tables)
rc <- function(p, tables = TABLES) refus_de(construire(p, tables))

# Fermetures déclarées : couple (cmp, H), raccordement 100, âge de fin 115,
# plage d'ajustement 85 à 99 (dernier âge imprimé 105).
avec_fermeture <- function(methode, ..., k = COMP) {
  f <- list(methode_fermeture_comparaison = methode, fermeture_table = "cmp", fermeture_sexe_table = "H",
            fermeture_age_raccordement = 100, fermeture_age_fin_table = 115,
            fermeture_provenance_age_fin_table = "choix de l'utilisateur, jeu écrit à la main")
  f <- c(f, if (methode == "coale_kisker")
              list(fermeture_age_terminal = 110, fermeture_force_terminale = 0.9,
                   fermeture_provenance_force_terminale = "valeur illustrative",
                   fermeture_decalage_debut_fenetre_pente = -10, fermeture_decalage_fin_fenetre_pente = -1)
            else list(fermeture_age_min_ajustement = 85, fermeture_age_max_ajustement = 99))
  modifier(c(sans(k, "methode_fermeture_comparaison"), f), ...)
}
K1 <- avec_fermeture("kannisto_k1")
DG <- avec_fermeture("denuit_goderniaux")
CK <- avec_fermeture("coale_kisker")
X0 <- construire(plan_c())
X_K1 <- construire(plan_c(K1))
X_DG <- construire(plan_c(DG))
X_CK <- construire(plan_c(CK))
R0 <- X0$etapes$comparaison$resultat
RK <- X_K1$etapes$comparaison$resultat
ELEMENTS <- c("qx", "ordre_synthese", "facteurs", "esperances", "ecarts")
CLES <- tablexp:::CLES_NATURELLES_COMPARAISON

# --- A. plan : gouvernant requis, refus nommés (ADR 0024, points 8.1, 11, 12.2) ---

verifier("P1 (valeur calculée à la main) gouvernant methode_fermeture_comparaison absent : refus parametre_manquant (module construire_table), message nommant l'étape comparaison et le paramètre (M923, E (a)) [mutation : défaut implicite « aucune »]", {
  controle(rc(plan_c(sans(COMP, "methode_fermeture_comparaison"))), "parametre_manquant", "construire_table",
           c("comparaison", "methode_fermeture_comparaison"))
})
verifier("P2 (valeur calculée à la main) méthode non admise : kannisto_k2 (message : décès et exposition), valeur inconnue, NA, vecteur de deux chaînes -> comparaison_fermeture_methode_non_admise (module validation) [mutation : kannisto_k2 dans la liste admise]", {
  tous(list(
    k2 = controle(rc(plan_c(modifier(COMP, methode_fermeture_comparaison = "kannisto_k2"))),
                  "comparaison_fermeture_methode_non_admise", fragment = c("kannisto_k2", "décès", "exposition")),
    inconnue = controle(rc(plan_c(modifier(COMP, methode_fermeture_comparaison = "gompertz"))),
                        "comparaison_fermeture_methode_non_admise"),
    na = controle(rc(plan_c(modifier(COMP, methode_fermeture_comparaison = NA_character_))),
                  "comparaison_fermeture_methode_non_admise"),
    deux = controle(rc(plan_c(modifier(COMP, methode_fermeture_comparaison = c("aucune", "kannisto_k1")))),
                    "comparaison_fermeture_methode_non_admise")))
})
verifier("P3 (valeur calculée à la main) paramètres conditionnels : fermeture_table sous « aucune » -> parametre_inattendu ; plage d'ajustement absente sous kannisto_k1 et paramètres de Coale-Kisker absents sous coale_kisker -> parametre_manquant ; plage déclarée sous coale_kisker -> parametre_inattendu (module construire_table)", {
  tous(list(
    inattendu = controle(rc(plan_c(modifier(COMP, fermeture_table = "cmp"))), "parametre_inattendu", "construire_table",
                         "fermeture_table"),
    plage = controle(rc(plan_c(sans(K1, "fermeture_age_min_ajustement"))), "parametre_manquant", "construire_table",
                     "fermeture_age_min_ajustement"),
    ck = controle(rc(plan_c(sans(CK, "fermeture_force_terminale"))), "parametre_manquant", "construire_table",
                  "fermeture_force_terminale"),
    plage_ck = controle(rc(plan_c(modifier(CK, fermeture_age_min_ajustement = 85))), "parametre_inattendu",
                        "construire_table", "fermeture_age_min_ajustement")))
})
verifier("P4 (valeur calculée à la main) couples fermés invalides -> comparaison_fermeture_lignes_invalides : longueurs inégales, couple en double (deux lignes de même clé (table, sexe lu)) ; deux sexes fermés d'une même table admis, clé (table, sexe_table) de fermetures unique, collision sans sexe_table (audit m3), couple cité par aucune ligne, âge non entier, âge integer, sexe lu hors liste, provenance faite de blancs, force terminale non admise [mutation : clé du couple amputée de fermeture_sexe_table]", {
  m <- "comparaison_fermeture_lignes_invalides"
  deux <- modifier(K1, fermeture_table = c("cmp", "cmp"), fermeture_sexe_table = c("H", "H"),
                   fermeture_age_raccordement = c(100, 100), fermeture_age_fin_table = c(115, 115),
                   fermeture_provenance_age_fin_table = c("a", "b"), fermeture_age_min_ajustement = c(85, 85),
                   fermeture_age_max_ajustement = c(99, 99))
  tous(list(
    longueurs = controle(rc(plan_c(modifier(K1, fermeture_age_fin_table = c(115, 116)))), m, fragment = "longueurs"),
    double = controle(rc(plan_c(deux)), m, fragment = "en double"),
    deux_sexes = {
      x <- construire(plan_c(modifier(deux, fermeture_sexe_table = c("H", "F"))))
      if (inherits(x, "refus_tablexp")) conditionMessage(x) else {
        fe <- x$etapes$comparaison$resultat$fermetures
        nrow(fe) == 2L && anyDuplicated(fe[CLES$fermetures]) == 0L &&
          anyDuplicated(fe[setdiff(CLES$fermetures, "sexe_table")]) > 0L
      }
    },
    non_cite = controle(rc(plan_c(modifier(K1, fermeture_table = "tv"))), m, fragment = "aucune ligne de comparaison"),
    non_cite_sexe = controle(rc(plan_c(modifier(K1, fermeture_sexe_table = "ensemble"))), m,
                             fragment = "aucune ligne de comparaison"),
    non_entier = controle(rc(plan_c(modifier(K1, fermeture_age_raccordement = 100.5))), m, fragment = "forme invalide"),
    integer = controle(rc(plan_c(modifier(K1, fermeture_age_fin_table = 115L))), m, fragment = "fermeture_age_fin_table"),
    sexe = controle(rc(plan_c(modifier(K1, fermeture_sexe_table = "X"))), m, fragment = "hors de"),
    provenance = controle(rc(plan_c(modifier(K1, fermeture_provenance_age_fin_table = " \t"))), m,
                          fragment = "provenance absente"),
    force = controle(rc(plan_c(modifier(CK, fermeture_force_terminale = 40))), m,
                     fragment = "fermeture_force_terminale")))
})
verifier("P5 (valeur calculée à la main) table de génération déclarée pour une fermeture (TGH05) : comparaison_fermeture_table_generation (M917), avant toute étape [mutation : contrôle d'axe retiré]", {
  k <- modifier(COMP, comparaison = "H_rente", cle_sexe = "H", nature = "rente_viagere", domaine = "tarif",
                table = "tgh", sexe_table = "H", decalages = "aucun", cellules_tarif = "ages_annees_effet",
                annees_effet = 2025, durees = numeric(0))
  f <- avec_fermeture("kannisto_k1", fermeture_table = "tgh", k = k)
  controle(rc(plan_c(f), tables = list(tv = T_HF, tgh = table_embarquee("TGH05"))),
           "comparaison_fermeture_table_generation", fragment = "tgh")
})
verifier("P6 (valeur calculée à la main) domaine -> comparaison_fermeture_hors_domaine : raccordement au-delà du dernier âge imprimé plus un (107), âge de fin non supérieur au dernier âge imprimé (105), âge de fin au-delà de 130, plage d'ajustement hors des âges imprimés, raccordement avant la plage ; âge 2^31 - 1 écrit en entier, jamais en notation scientifique (audit m1) ; Coale-Kisker : x_T non supérieur à x_r, fenêtre de pente hors des âges imprimés [mutation : borne L + 1 relâchée ; %g rétabli]", {
  m <- "comparaison_fermeture_hors_domaine"
  tous(list(
    raccordement = controle(rc(plan_c(modifier(K1, fermeture_age_raccordement = 107))), m, fragment = "plus un (106)"),
    raccordement_l1 = isTRUE(is.null(rc(plan_c(modifier(K1, fermeture_age_raccordement = 106))))),
    entier = controle(rc(plan_c(modifier(K1, fermeture_age_raccordement = 2147483647))), m,
                      fragment = "raccordement 2147483647 au-del\u00e0"),
    fin = controle(rc(plan_c(modifier(K1, fermeture_age_fin_table = 105))), m, fragment = "dernier âge imprimé (105)"),
    fin_130 = controle(rc(plan_c(modifier(K1, fermeture_age_fin_table = 131))), m, fragment = "130"),
    plage = controle(rc(plan_c(modifier(K1, fermeture_age_max_ajustement = 106))), m, fragment = "plage d'ajustement"),
    avant_plage = controle(rc(plan_c(modifier(K1, fermeture_age_raccordement = 84))), m, fragment = "avant la plage"),
    ck_terminal = controle(rc(plan_c(modifier(CK, fermeture_age_terminal = 100))), m, fragment = "x_T"),
    ck_fenetre = controle(rc(plan_c(modifier(CK, fermeture_decalage_fin_fenetre_pente = 6))), m,
                          fragment = "fenêtre de pente")))
})
verifier("P7 (valeur calculée à la main) q = 1 imprimé avant le raccordement, et q_x hors du domaine de Kannisto K1 (m >= 1) sur la plage : comparaison_fermeture_hors_domaine, âges cités [mutation : contrôle de q = 1 retiré]", {
  q <- q_ref(1.5)[31:106]; q[61] <- 1  # âge 90
  t_un <- table_reference(data.frame(age = 30:105, sexe = "H", qx = q), "q = 1 à 90 ans", "importee", "écrite à la main")
  q2 <- q_ref(1.5)[31:106]; q2[56] <- 0.7  # âge 85 : m = 1,20
  t_k1 <- table_reference(data.frame(age = 30:105, sexe = "H", qx = q2), "q = 0,7 à 85 ans", "importee", "écrite à la main")
  k <- modifier(COMP, comparaison = "H_rente", cle_sexe = "H", nature = "rente_viagere", domaine = "tarif",
                table = "cmp", sexe_table = "H", decalages = "aucun")
  tous(list(
    q_un = controle(rc(plan_c(avec_fermeture("kannisto_k1", k = k)), tables = list(tv = T_HF, cmp = t_un)),
                    "comparaison_fermeture_hors_domaine", fragment = c("q = 1", "90")),
    k1 = controle(rc(plan_c(avec_fermeture("kannisto_k1", k = k)), tables = list(tv = T_HF, cmp = t_k1)),
                  "comparaison_fermeture_hors_domaine", fragment = c("kannisto_k1", "85")),
    dg_admis = isTRUE(is.null(rc(plan_c(avec_fermeture("denuit_goderniaux", k = k)),
                                 tables = list(tv = T_HF, cmp = t_k1))))))
})
verifier("P8 (valeur calculée à la main) valeur dégénérée de la méthode relayée (Denuit-Goderniaux, q imprimés 1 - 2^-53 de 85 à 99 : c ≈ -2e-19, q fermé égal à 1 en double précision dès 100) : comparaison_fermeture_hors_domaine (module validation), message dans le vocabulaire de la comparaison (couple, âge 100, valeur 1, fermeture_age_fin_table = 115), sans « segment » ni ω ; motif et message d'origine (denuit_goderniaux_valeur_degeneree, module fermeture) dans les détails (audit m2) [mutation : refus du module fermeture remonté tel quel]", {
  q <- q_ref(1.5)[31:106]; q[56:70] <- 1 - 2^-53
  t <- table_reference(data.frame(age = 30:105, sexe = "H", qx = q), "q proches de 1", "importee", "écrite à la main")
  k <- modifier(COMP, comparaison = "H_rente", cle_sexe = "H", nature = "rente_viagere", domaine = "tarif",
                table = "cmp", sexe_table = "H", decalages = "aucun")
  r <- rc(plan_c(avec_fermeture("denuit_goderniaux", k = k)), tables = list(tv = T_HF, cmp = t))
  tous(list(
    refus = controle(r, "comparaison_fermeture_hors_domaine",
                     fragment = c("couple (table \u00ab cmp \u00bb, sexe lu \u00ab H \u00bb)", "\u00e0 l'\u00e2ge 100 la valeur 1,",
                                  "fermeture_age_fin_table = 115")),
    vocabulaire = !is.null(r) && !grepl("segment", conditionMessage(r), fixed = TRUE) &&
      !grepl("\u03c9", conditionMessage(r), fixed = TRUE),
    details = !is.null(r) && identical(r$details$motif_methode, "denuit_goderniaux_valeur_degeneree") &&
      grepl("segment", r$details$message_methode, fixed = TRUE) && identical(r$details$details_methode$age, 100L)))
})
verifier("P8b (valeur calculée à la main) survie dégénérée de Kannisto K1 relayée (survie_kannisto remplacée dans l'espace de noms par une fonction rendant 0, le temps d'un appel, puis restaurée ; garde inatteignable depuis un plan valide) : comparaison_fermeture_hors_domaine, branche « survie » du relais (détails sans champ age, mais age_raccordement et age_fin_table : la branche se choisit sur le champ age, lu par dt[[ ]] au nom exact ; avec deux champs age_*, dt$age rendrait aussi NULL, si bien que ce test ne distingue pas les deux lectures), message cite le raccordement 100 et l'âge de fin 115 ; motif d'origine kannisto_valeur_degeneree dans les détails [mutation : branches du relais interverties (choix sur la présence du champ survie, ou sur l'absence du champ age)]", {
  ns <- asNamespace("tablexp"); nom <- "survie_kannisto"
  ancienne <- get(nom, envir = ns)
  unlockBinding(nom, ns); assign(nom, function(ln_b, c, x_r, omega) 0, envir = ns)
  r <- tryCatch(rc(plan_c(K1)), finally = { assign(nom, ancienne, envir = ns); lockBinding(nom, ns) })
  dm <- if (!is.null(r)) r$details$details_methode
  tous(list(
    restaure = identical(get(nom, envir = ns), ancienne) && bindingIsLocked(nom, ns),
    refus = controle(r, "comparaison_fermeture_hors_domaine",
                     fragment = c("couple (table \u00ab cmp \u00bb, sexe lu \u00ab H \u00bb)",
                                  "la survie de la loi ajust\u00e9e entre l'\u00e2ge de raccordement", "(100)", "(115) vaut 0,")),
    details = !is.null(r) && identical(r$details$motif_methode, "kannisto_valeur_degeneree") &&
      !("age" %in% names(dm)) && identical(dm$age_raccordement, 100L) && identical(dm$age_fin_table, 115L)))
})

# --- B. restitution : la lecture imprimee demeure, la lecture fermee s'ajoute ------

verifier("T1 (identité exacte) sous une fermeture déclarée (K1, DG, CK), lignes de lecture autre que fermee identical() à celles du même plan sous « aucune », dans les cinq éléments en format long ; comparaisons, decalages et zone_fermee_experience identical() ; tables identical() hors lue_fermee (jamais substituée à R1, E2.17), colonne regle_lecture_imprimee constante (D-A2) [mutation : lignes imprimee remplacées par les lignes fermee]", {
  un <- function(x) {
    r <- x$etapes$comparaison$resultat
    el <- vapply(ELEMENTS, function(e) identical(lignes_de(r[[e]], !(r[[e]]$lecture %in% "fermee")), R0[[e]]), NA)
    tous(list(elements = if (all(el)) TRUE else paste(ELEMENTS[!el], collapse = ", "),
              autres = identical(r[c("comparaisons", "decalages", "zone_fermee_experience")],
                                 R0[c("comparaisons", "decalages", "zone_fermee_experience")]),
              tables = identical(sans(r$tables, "lue_fermee"), sans(R0$tables, "lue_fermee")),
              regle_tables = identical(r$tables$regle_lecture_imprimee, rep("telle_qu_imprimee_convention_r1", 2L)) &&
                !"lecture" %in% names(r$tables)))
  }
  tous(list(k1 = un(X_K1), dg = un(X_DG), ck = un(X_CK)))
})
verifier("T2 (valeur calculée à la main) lignes fermee : couple (cmp, H) seul, porteur table_comparaison seul (aucune conjonction, aucun porteur table_experience) ; lue_fermee TRUE pour H_rente, FALSE pour F_rente ; fermetures : une ligne (cmp, H), méthode, âges, provenance, statut importee ; statuts : ligne lecture_fermee ajoutée après les six de STATUTS_COMPARAISON [mutation : lecture fermee étendue au couple (cmp, F)]", {
  f <- lapply(ELEMENTS, function(e) lignes_de(RK[[e]], RK[[e]]$lecture %in% "fermee"))
  fe <- RK$fermetures
  tous(list(
    couple = all(vapply(f, function(d) nrow(d) > 0L && all(d$table == "cmp" & d$sexe_table == "H" &
                                                             d$comparaison == "H_rente"), NA)),
    porteur = all(vapply(f, function(d) all(d$porteur == "table_comparaison"), NA)),
    lue = identical(RK$tables$lue_fermee, c(TRUE, FALSE)),
    fermetures = nrow(fe) == 1L && identical(fe$table, "cmp") && identical(fe$sexe_table, "H") &&
      identical(fe$methode, "kannisto_k1") && identical(fe$age_raccordement, 100L) && identical(fe$age_fin_table, 115L) &&
      identical(fe$dernier_age_imprime, 105L) && identical(fe$premier_age_imprime, 30L) &&
      identical(fe$statut, "importee") && identical(fe$ages_remplaces, 6L) && identical(fe$ages_extrapoles, 9L) &&
      identical(fe$provenance_age_fin_table, K1$fermeture_provenance_age_fin_table),
    statuts = identical(RK$statuts, rbind(tablexp:::STATUTS_COMPARAISON, tablexp:::STATUT_LECTURE_FERMEE)) &&
      identical(RK$statuts$grandeur[7L], "lecture_fermee"),
    fermetures_aucune = "fermetures" %in% names(R0) && is.null(R0$fermetures)))
})
verifier("T3 (valeur calculée à la main) règle de lecture d'une table fermée (ADR 0024, point 8.4) : q = 1 écrit à l'âge de fin L_B = 115 (qx_comparaison 1, etat_comparaison fin_de_table), aucun r1_implicite_comparaison vrai, aucun âge au-delà de max(L_A, L_B) = 115, états imprimee (< 100), remplacee (100 à 105), extrapolee (106 à 114) ; sous la lecture imprimee, imprimee aux âges à valeur et NA au premier âge sans valeur (106, R1) ; facteurs fermés : dernier_age_valeur NA, age_fin_cellules 115 [mutation : 1 implicite à L_B + 1 sous la lecture fermee]", {
  q <- RK$qx
  f <- lignes_de(q, q$lecture == "fermee"); im <- lignes_de(q, q$lecture == "imprimee" & q$sexe_table == "H")
  e <- f$etat_comparaison; names(e) <- f$age
  ff <- lignes_de(RK$facteurs, RK$facteurs$lecture %in% "fermee")
  tous(list(
    fin = identical(f$qx_comparaison[f$age == 115L], 1) && identical(unname(e["115"]), "fin_de_table"),
    r1 = !any(f$r1_implicite_comparaison),
    ages = identical(range(f$age), c(60L, 115L)),
    etats = identical(unname(e[as.character(60:99)]), rep("imprimee", 40L)) &&
      identical(unname(e[as.character(100:105)]), rep("remplacee", 6L)) &&
      identical(unname(e[as.character(106:114)]), rep("extrapolee", 9L)),
    sans_valeur = all(f$etat_ordre[f$age > 91L] == "sans_valeur"),
    imprimee = identical(im$etat_comparaison[im$age <= 105L], rep("imprimee", sum(im$age <= 105L))) &&
      identical(max(im$age), 106L) && is.na(im$etat_comparaison[im$age == 106L]),
    facteurs = all(is.na(ff$dernier_age_valeur)) && all(ff$age_fin_cellules == 115L)))
})
verifier("T3b (valeur calculée à la main) table de comparaison courte (âges 30 à 85, H), fermée par Denuit-Goderniaux (raccordement 80, âge de fin 88) avant le premier âge sans valeur de la table d'expérience (L_A = 91) : sous la lecture imprimee, marque R1 au premier âge sans q_x (86) ; sous la lecture fermee, q = 1 écrit à 88 sans marque R1, état ordre à 88 (q d'expérience au plus 1), sans_valeur au-delà, âges jusqu'à max(L_A, L_B) = 91 [mutation : marque R1 posée à L_B sous la lecture fermee]", {
  t <- table_reference(data.frame(age = 30:85, sexe = "H", qx = q_ref(1.5)[31:86]), "table courte", "importee",
                       "écrite à la main")
  k <- modifier(COMP, comparaison = "H_rente", cle_sexe = "H", nature = "rente_viagere", domaine = "tarif",
                table = "cmp", sexe_table = "H", decalages = "aucun")
  f <- avec_fermeture("denuit_goderniaux", fermeture_age_raccordement = 80, fermeture_age_fin_table = 88,
                      fermeture_age_min_ajustement = 70, fermeture_age_max_ajustement = 79, k = k)
  x <- construire(plan_c(f), tables = list(tv = T_HF, cmp = t))
  if (inherits(x, "refus_tablexp")) return(conditionMessage(x))
  q <- x$etapes$comparaison$resultat$qx
  im <- lignes_de(q, q$lecture == "imprimee"); fe <- lignes_de(q, q$lecture == "fermee")
  tous(list(
    r1_imprimee = identical(im$age[im$r1_implicite_comparaison], 86L),
    r1_fermee = !any(fe$r1_implicite_comparaison) && identical(fe$qx_comparaison[fe$age == 88L], 1) &&
      identical(fe$etat_ordre[fe$age == 88L], "ordre") && all(fe$etat_ordre[fe$age > 88L] == "sans_valeur"),
    ages = identical(range(fe$age), c(60L, 91L)) && all(is.na(fe$qx_comparaison[fe$age > 88L])) &&
      all(is.na(fe$etat_comparaison[fe$age > 88L]))))
})
verifier("T4 (recoupement direct, 1e-12 en relatif) Kannisto K1 : ln b et c par lm.fit() de logit m_x sur s = x + 1/2 (85 à 99), q_x = 1 - exp(-(ln(1 + b e^{c(x+1)}) - ln(1 + b e^{cx})) / c) de 100 à 114 ; q imprimés recopiés au bit aux âges < 100 ; facteur viager et temporaire de 10 ans de la lecture fermee à 60 et 65 ans par cumprod(1 - q) [mutation : plage d'ajustement décalée d'un âge]", {
  a <- 85:99; q <- T_CMP$qx[T_CMP$sexe == "H"]; ag <- T_CMP$age[T_CMP$sexe == "H"]
  y <- stats::qlogis(-log1p(-q[match(a, ag)])); s <- a + 0.5
  co <- stats::lm.fit(cbind(1, s), y)$coefficients
  x <- 100:114
  H <- function(t) log1p(exp(co[[1]] + co[[2]] * t)) / co[[2]]
  qd <- -expm1(-(H(x + 1) - H(x)))
  fe <- RK$fermetures
  f <- lignes_de(RK$qx, RK$qx$lecture == "fermee")
  suite <- c(q[ag < 100L], qd, 1)
  somme <- function(x0, i, n = NULL) {
    p <- cumprod(c(1, 1 - suite[(x0 - 30L + 1L):length(suite)]))
    k <- seq_along(p) - 1L
    t <- p * (1 / (1 + i))^k
    if (is.null(n)) sum(t) else sum(t[seq_len(n)])
  }
  fac <- lignes_de(RK$facteurs, RK$facteurs$lecture %in% "fermee")
  attendu <- vapply(seq_len(nrow(fac)), function(j) somme(fac$age[j], fac$taux[j], if (is.na(fac$duree[j])) NULL else fac$duree[j]), 0)
  tous(list(
    parametres = ecart_rel(c(fe$ln_b_estime, fe$c_estime), unname(co)) <= 1e-12,
    valeurs = ecart_rel(f$qx_comparaison[match(x, f$age)], qd) <= 1e-12,
    imprimes = identical(f$qx_comparaison[f$age < 100L], q[ag >= 60L & ag < 100L]),
    facteurs = ecart_rel(fac$facteur, attendu) <= 1e-12))
})
verifier("T4b (recoupement direct, 1e-12 en relatif) Kannisto K1 : survie_loi_fin_sur_raccordement de fermetures égale à exp(-(H(115) - H(100))), H(t) = ln(1 + b e^{ct}) / c de la loi ajustée restituée ; NA sous Denuit-Goderniaux et Coale-Kisker ; ages_pente_negative NA hors de Coale-Kisker [mutation : survie prise à l'âge de fin plus un]", {
  fe <- RK$fermetures
  H <- function(t) log1p(exp(fe$ln_b_estime + fe$c_estime * t)) / fe$c_estime
  tous(list(k1 = ecart_rel(fe$survie_loi_fin_sur_raccordement, exp(-(H(115) - H(100)))) <= 1e-12,
            dg = is.na(X_DG$etapes$comparaison$resultat$fermetures$survie_loi_fin_sur_raccordement),
            ck = is.na(X_CK$etapes$comparaison$resultat$fermetures$survie_loi_fin_sur_raccordement),
            pente = is.na(fe$ages_pente_negative) && is.na(X_DG$etapes$comparaison$resultat$fermetures$ages_pente_negative)))
})
verifier("T5 (recoupement direct, 1e-12 en relatif) Denuit-Goderniaux : c par lm.fit() sans constante de ln q_x sur (115 - x)^2 (85 à 99), q_x = exp(c (115 - x)^2) de 100 à 114, q = 1 à 115 ; R² centré et discontinuité q_100 / q_99 restitués [mutation : âge de fin pris pour 116 dans l'ajustement]", {
  a <- 85:99; q <- T_CMP$qx[T_CMP$sexe == "H"]; ag <- T_CMP$age[T_CMP$sexe == "H"]
  z <- (115 - a)^2
  c_ <- stats::lm.fit(cbind(z), log(q[match(a, ag)]))$coefficients[[1]]
  x <- 100:114
  r <- X_DG$etapes$comparaison$resultat
  f <- lignes_de(r$qx, r$qx$lecture == "fermee")
  fe <- r$fermetures
  tous(list(
    c = ecart_rel(fe$c_estime, c_) <= 1e-12,
    valeurs = ecart_rel(f$qx_comparaison[match(x, f$age)], exp(c_ * (115 - x)^2)) <= 1e-12,
    fin = identical(f$qx_comparaison[f$age == 115L], 1),
    r2 = is.finite(fe$r2_centre) && identical(fe$etat_r2, "produite") && is.na(fe$ln_b_estime),
    discontinuite = identical(fe$etat_discontinuite, "produite") &&
      identical(fe$discontinuite, fe$q_raccordement / fe$q_avant_raccordement) &&
      identical(fe$q_avant_raccordement, q[ag == 99L])))
})
verifier("T6 (valeur calculée à la main) procédure de type Coale-Kisker : forces m_x = -log1p(-q_x) de 110 à 114 égales à la force terminale 0,9 déclarée (1e-12) ; colonnes d'ajustement NA, colonnes de la procédure renseignées (âge terminal 110, fenêtre 90 à 99) ; ages_pente_negative égal au nombre d'âges de ages_pente_negative_coale_kisker() sur les paramètres restitués, sans avertissement nouveau [mutation : force terminale ignorée]", {
  r <- X_CK$etapes$comparaison$resultat
  f <- lignes_de(r$qx, r$qx$lecture == "fermee")
  fe <- r$fermetures
  m <- -log1p(-f$qx_comparaison[f$age %in% 110:114])
  tous(list(
    terminale = length(m) == 5L && ecart_rel(m, rep(0.9, 5L)) <= 1e-12,
    colonnes = is.na(fe$age_min_ajustement) && is.na(fe$c_estime) && is.na(fe$ages_ajustement) &&
      identical(fe$age_terminal, 110L) && identical(fe$age_debut_fenetre_pente, 90L) &&
      identical(fe$age_fin_fenetre_pente, 99L) && identical(fe$force_terminale, 0.9) &&
      identical(fe$provenance_force_terminale, "valeur illustrative"),
    pente = identical(fe$ages_pente_negative,
                      length(tablexp:::ages_pente_negative_coale_kisker(list(age_pivot = 100L, age_terminal = 110L,
                                                                             pente = fe$pente_pivot, courbure = fe$courbure)))) &&
      is.na(fe$survie_loi_fin_sur_raccordement),
    avertissements = identical(X_CK$avertissements, X0$avertissements),
    memes_colonnes = identical(names(fe), names(RK$fermetures))))
})
verifier("T7 (identité exacte) empreinte de la table prise avant la transformation (ADR 0024, point 8.3) : fiche$tables_reference et colonne empreinte de tables identical() sous « aucune » et sous une fermeture ; la fiche ne gagne aucun champ, version_fiche 8 [mutation : empreinte prise sur la table fermée]", {
  tous(list(
    fiche = identical(X_K1$fiche$tables_reference, X0$fiche$tables_reference),
    tables = identical(RK$tables$empreinte, R0$tables$empreinte),
    champs = identical(names(X_K1$fiche), names(X0$fiche)) && identical(X_K1$fiche$version_fiche, 8L)))
})
verifier("T8 (valeur calculée à la main) fermeture puis lecture décalée (M917 ; A132-19) : TH 00-02 (H) fermée par Kannisto K1 (raccordement 105, âge de fin 115, plage 90 à 104), lue avec ses décalages d'âge sous autre_cas_de_vie : sous la lecture fermee, q_comparaison(y) égal à la valeur fermée à l'âge lu age_lu(y), état celui de l'âge lu, q = 1 au dernier âge (âge lu 115) ; la ligne sans décalages fermée aussi ; deux lignes fermées de même table ne différant que par les décalages : clés naturelles uniques (anyDuplicated()), collision sans decalages (audit m3) ; mention de la table embarquée [mutation : décalage appliqué avant la fermeture]", {
  k <- modifier(COMP, comparaison = c("F_vie", "F_vie"), cle_sexe = c("F", "F"), nature = rep("autre_cas_de_vie", 2L),
                table = c("th", "th"), sexe_table = c("H", "H"), decalages = c("aucun", DEC_TH), durees = numeric(0))
  f <- avec_fermeture("kannisto_k1", fermeture_table = "th", fermeture_age_raccordement = 105,
                      fermeture_age_min_ajustement = 90, fermeture_age_max_ajustement = 104, k = k)
  x <- construire(plan_c(f), tables = list(tv = T_HF, th = T_TH))
  if (inherits(x, "refus_tablexp")) return(conditionMessage(x))
  r <- x$etapes$comparaison$resultat
  q <- r$qx
  sans_d <- lignes_de(q, q$lecture == "fermee" & q$decalages == "aucun")
  dec <- lignes_de(q, q$lecture == "fermee" & q$decalages == DEC_TH)
  ferme <- tablexp:::fermer_suite_qx(T_TH$age[T_TH$sexe == "H"], T_TH$qx[T_TH$sexe == "H"], "kannisto_k1", 105, 115, 90, 104)
  v <- !is.na(dec$qx_comparaison)
  h <- html(x)
  cles_ok <- all(vapply(ELEMENTS, function(el) anyDuplicated(r[[el]][CLES[[el]]]) == 0L, NA))
  amputee <- vapply(ELEMENTS, function(el) {
    d <- r[[el]][r[[el]]$lecture %in% "fermee", , drop = FALSE]
    anyDuplicated(d[setdiff(CLES[[el]], "decalages")]) > 0L
  }, NA)
  tous(list(
    deux = nrow(sans_d) > 0L && nrow(dec) > 0L,
    cles = cles_ok,
    amputee = if (all(amputee)) TRUE else paste("sans collision :", paste(ELEMENTS[!amputee], collapse = ", ")),
    sans_decalage = identical(sans_d$qx_comparaison[!is.na(sans_d$qx_comparaison)],
                              ferme$qx[ferme$age >= 60L & ferme$age <= 115L]),
    decale = identical(dec$qx_comparaison[v], ferme$qx[match(dec$age_lu[v], ferme$age)]) &&
      identical(dec$etat_comparaison[v], ferme$etat[match(dec$age_lu[v], ferme$age)]),
    fin = identical(dec$age_lu[v][sum(v)], 115L) && identical(dec$qx_comparaison[v][sum(v)], 1) &&
      !any(dec$r1_implicite_comparaison),
    mention = compter("Hypothèse de l'utilisateur : fermeture déclarée de la table de comparaison &quot;th&quot;", h) == 1L &&
      compter("La table ainsi fermée n'est pas la table telle qu'imprimée au Journal officiel", h) == 1L &&
      compter("importée &quot;", h) == 0L))
})

# --- C. clés naturelles (ADR 0024, point 9) ---------------------------------------

verifier("T9 (valeur calculée à la main) clés naturelles des éléments en format long et de fermetures : aucune ligne en double (anyDuplicated(), NA compris) sur la clé entière, sous K1, DG et CK ; cas adverse : la même clé amputée de lecture entre en collision (lignes imprimee et fermee du même couple) [mutation : colonne lecture retirée de la clé]", {
  un <- function(r) all(vapply(names(CLES), function(el) is.null(r[[el]]) || anyDuplicated(r[[el]][CLES[[el]]]) == 0L, NA))
  amputee <- vapply(ELEMENTS, function(el) anyDuplicated(RK[[el]][setdiff(CLES[[el]], "lecture")]) > 0L, NA)
  tous(list(k1 = un(RK), dg = un(X_DG$etapes$comparaison$resultat), ck = un(X_CK$etapes$comparaison$resultat),
            aucune = un(R0), amputee = if (all(amputee)) TRUE else paste("sans collision :", paste(ELEMENTS[!amputee], collapse = ", ")),
            cle_fermetures = identical(CLES$fermetures, c("table", "sexe_table")),
            ordre = all(vapply(ELEMENTS, function(el) identical(names(RK[[el]])[seq_len(6L)], CLES[[el]][1:6]), NA))))
})
verifier("T10 (valeur calculée à la main) un couple fermé cité par deux lignes de comparaison (même table, même sexe lu, deux identifiants) : lu fermé sur les deux lignes, une seule ligne de fermetures, clés uniques [mutation : couple fermé lu sur sa première ligne seulement]", {
  k <- modifier(K1, comparaison = c("H_rente", "H_bis"), cle_sexe = c("H", "H"), sexe_table = c("H", "H"))
  x <- construire(plan_c(k))
  if (inherits(x, "refus_tablexp")) return(conditionMessage(x))
  r <- x$etapes$comparaison$resultat
  tous(list(lue = identical(r$tables$lue_fermee, c(TRUE, TRUE)), une = nrow(r$fermetures) == 1L,
            deux = identical(sort(unique(r$qx$comparaison[r$qx$lecture == "fermee"])), c("H_bis", "H_rente")),
            cles = all(vapply(ELEMENTS, function(el) anyDuplicated(r[[el]][CLES[[el]]]) == 0L, NA))))
})

# --- D. rapport figé, fiche, rejeu ------------------------------------------------

verifier("T11 (valeur calculée à la main) rapport figé : sous une fermeture, mention fixe « ne remplace pas, pour la règle des rentes viagères, la comparaison à la table imprimée sous R1 » et libellé « Hypothèse de l'utilisateur » de la table importée (clé, sexe lu, méthode, âges cités), une fois chacun ; sous « aucune », aucun des deux ; sections et nombre de mentions inchangés hors ces deux paragraphes [mutation : mention choisie par le nom de la méthode]", {
  h1 <- html(X_K1); h0 <- html(X0)
  libelle <- paste0("Hypothèse de l'utilisateur : fermeture déclarée de la table de comparaison importée &quot;cmp&quot;,",
                    " sexe lu dans la table &quot;H&quot; (méthode : &quot;kannisto_k1&quot; ; âge de raccordement : 100 ;",
                    " âge de fin de table : 115), appliquée par l'outil")
  tous(list(
    r1 = compter("ne remplace pas, pour la règle des rentes viagères, la comparaison à la table imprimée sous R1", h1) == 1L,
    libelle = compter(libelle, h1) == 1L,
    aucune = compter("Hypothèse de l'utilisateur", h0) == 0L && compter("ne remplace pas, pour la règle", h0) == 0L,
    paragraphes = compter("<p>", h1) - compter("<p>", h0) == 2L))
})
verifier("T11b (valeur calculée à la main) rapport figé, table de comparaison synthétique fermée : libellé « Hypothèse de l'utilisateur » de la table synthétique (pièces comparaison_fermee_1_synthetique et comparaison_fermee_2_synthetique), une fois, sans les textes de la table importée ni de la table embarquée ; mentions_fermetures_comparaison() sur un statut hors des trois valeurs : erreur de programmation (aucune branche par défaut) ; mention fixe : remplacement à partir de l'âge de raccordement cité (regulatory, Q4 (a)) [mutation : statut synthetique rendu par le texte importé]", {
  t_syn <- table_reference(data.frame(age = rep(30:105, 2L), sexe = rep(c("H", "F"), each = 76L),
                                      qx = c(q_ref(1.5)[31:106], q_ref(0.9)[31:106]), stringsAsFactors = FALSE),
                           "comparaison simulée", "synthetique", "valeurs écrites dans tests/unitaires/test_comparaison_fermee.R",
                           parametres = list(loi = "Gompertz-Makeham", facteurs = c(1.5, 0.9)))
  x <- construire(plan_c(K1), tables = list(tv = T_HF, cmp = t_syn))
  if (inherits(x, "refus_tablexp")) return(conditionMessage(x))
  h <- html(x)
  m <- tablexp:::MENTIONS_RAPPORT
  r <- x$etapes$comparaison$resultat
  r$fermetures$statut <- "inconnu"
  err <- tryCatch({ tablexp:::mentions_fermetures_comparaison(r, m); NULL }, error = function(e) e)
  tous(list(
    statut = identical(x$etapes$comparaison$resultat$fermetures$statut, "synthetique"),
    libelle = compter(paste0("Hypoth\u00e8se de l'utilisateur : fermeture d\u00e9clar\u00e9e de la table de comparaison synth\u00e9tique",
                             " &quot;cmp&quot;"), h) == 1L &&
      compter("la table synth\u00e9tique telle que re\u00e7ue est restitu\u00e9e par ailleurs.", h) == 1L,
    autres = compter("telle qu'import\u00e9e", h) == 0L && compter("Journal officiel", h) == 0L,
    erreur = inherits(err, "error") && !inherits(err, "refus_tablexp"),
    remplacement = compter(paste("les q_x de la table y sont remplac\u00e9s \u00e0 partir de l'\u00e2ge de raccordement",
                                 "(colonne etat_comparaison de etapes/comparaison/resultat/qx : remplacee, extrapolee,",
                                 "fin_de_table)"), h) == 1L))
})
verifier("T12 (identité exacte) aller-retour lire_plan(ecrire_plan()) du plan à fermeture (K1, CK) ; rejouer_fiche() : construction identical() hors execution [mutation : paramètre fermeture_* perdu à l'écriture]", {
  ok <- function(x) {
    p <- x$fiche$plan
    f <- lire_fiche(ecrire_fiche(x$fiche))
    r <- rejouer_fiche(JEU, f, tables_reference = TABLES)
    identical(lire_plan(ecrire_plan(p)), p) && identical(sans_execution(r$construction), sans_execution(x))
  }
  tous(list(k1 = ok(X_K1), ck = ok(X_CK)))
})
verifier("T13 (valeur calculée à la main) rejeu d'une fiche de version courante (8, #541) privée du gouvernant (cas de forme, ADR 0024, point 12.2 ; une fiche réellement antérieure à #529 est refusée sur sa version, D2 de test_validite_usage.R) : refus parametre_manquant (module construire_table) de valider_plan(), message nommant l'étape et le paramètre ; version_fiche 8 inchangée [mutation : absence lue comme « aucune »]", {
  f <- X0$fiche
  f$plan$etapes$comparaison$methode_fermeture_comparaison <- NULL
  f <- lire_fiche(ecrire_fiche(f))
  tous(list(version = identical(f$version_fiche, 8L),
            refus = controle(refus_de(rejouer_fiche(JEU, f, tables_reference = TABLES)), "parametre_manquant",
                             "construire_table", c("comparaison", "methode_fermeture_comparaison"))))
})
verifier("T14 (valeur calculée à la main) fermer_suite_qx() : Kannisto K2 et méthode inconnue -> erreur de programmation ; suite de x0 à l'âge de fin, états dans ETATS_SUITE_FERMEE, q imprimés recopiés au bit avant x_r, dernier_age_imprime ; METHODES_FERMETURE_SUITE sans kannisto_k2 [mutation : kannisto_k2 admis]", {
  q <- T_CMP$qx[T_CMP$sexe == "H"]; a <- T_CMP$age[T_CMP$sexe == "H"]
  s <- tablexp:::fermer_suite_qx(a, q, "denuit_goderniaux", 100, 115, 85, 99)
  err <- function(m) inherits(tryCatch(tablexp:::fermer_suite_qx(a, q, m, 100, 115, 85, 99), error = function(e) e), "error")
  tous(list(k2 = err("kannisto_k2"), inconnue = err("gompertz"),
            ages = identical(s$age, 30:115), etats = all(s$etat %in% tablexp:::ETATS_SUITE_FERMEE),
            imprimes = identical(s$qx[s$age < 100L], q[a < 100L]), L = identical(s$dernier_age_imprime, 105L),
            liste = identical(tablexp:::METHODES_FERMETURE_SUITE, c("denuit_goderniaux", "kannisto_k1", "coale_kisker"))))
})
# Garde exacte des q imprimés (étape P4 de B59, Q-A1 ; avis d'actuary) :
# garde_qx_imprimes() de tests/reference/outils_reference.R (chargé en UTF-8
# dans un environnement propre, comme dans test_fermeture.R), qui compense la
# classe 1e-12 de comparaison/resultat/qx/qx_comparaison dans TOLERANCES.
REF_GARDE <- new.env()
for (e_ in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8", keep.source = FALSE))
  eval(e_, REF_GARDE)
rm(e_)
verifier("T15 (identité exacte) garde_qx_imprimes() sous Kannisto K1 : lignes d'état imprimee gardées sous les deux lectures (lecture fermee : âges 60 à 99, sous le raccordement), lignes remplacee et extrapolee non gardées ; un q recopié décalé d'un ulp sous la lecture fermee est relevé, un q extrapolé décalé ne l'est pas [mutation : lignes gardées choisies par la colonne lecture]", {
  q <- RK$qx
  g <- REF_GARDE$garde_qx_imprimes(q, TABLES)
  imp <- q$etat_comparaison %in% "imprimee"
  fe_imp <- which(q$lecture == "fermee" & imp)
  fe_ext <- which(q$lecture == "fermee" & q$etat_comparaison %in% "extrapolee")
  un_ulp <- function(d, i) { d$qx_comparaison[i] <- d$qx_comparaison[i] * (1 + 2^-52); d }
  tous(list(
    garde = isTRUE(g) && identical(attr(g, "lignes"), sum(imp)),
    fermee = identical(q$age[fe_imp], 60:99),
    exclues = all(q$etat_comparaison[q$lecture == "fermee" & !imp] %in% c("remplacee", "extrapolee", "fin_de_table", NA)),
    releve = is.character(REF_GARDE$garde_qx_imprimes(un_ulp(q, fe_imp[1L]), TABLES)),
    non_garde = length(fe_ext) > 0L && isTRUE(REF_GARDE$garde_qx_imprimes(un_ulp(q, fe_ext[1L]), TABLES))))
})
verifier("T16 (identité exacte, table qx écrite à la main) garde_qx_imprimes(), appariement des lignes de conjonction : deux lignes source de même table ne différant que par sexe_table (cas 1), puis que par decalages (cas 2, âge lu 62 sous le décalage) ; la conjonction pointe l'une d'elles : garde vraie, deux lignes de conjonction gardées ; q de la conjonction recopié de l'autre source relevé [mutation : condition sexe_table_extremum ou decalages_extremum retirée de l'appariement, « 2 ligne(s) source »]", {
  t_ <- data.frame(age = c(60L, 60L, 62L), sexe = c("H", "F", "H"), qx = c(0.01, 0.02, 0.03), stringsAsFactors = FALSE)
  ligne <- function(porteur, comparaison, table, sexe, dec, q, lu, etat, te, se, de)
    data.frame(porteur = porteur, comparaison = comparaison, table = table, sexe_table = sexe, decalages = dec,
               lecture = "imprimee", generation = NA_integer_, age = 60L, qx_comparaison = q, age_lu = lu,
               etat_comparaison = etat, table_extremum = te, sexe_table_extremum = se, decalages_extremum = de,
               stringsAsFactors = FALSE)
  q <- rbind(ligne("table_comparaison", "C1", "t", "H", "aucun", 0.01, NA_integer_, "imprimee", NA, NA, NA),
             ligne("table_comparaison", "C1", "t", "F", "aucun", 0.02, NA_integer_, "imprimee", NA, NA, NA),
             ligne("conjonction", "C1", NA, NA, NA, 0.02, NA_integer_, NA, "t", "F", "aucun"),
             ligne("table_comparaison", "C2", "t", "H", "aucun", 0.01, NA_integer_, "imprimee", NA, NA, NA),
             ligne("table_comparaison", "C2", "t", "H", "D", 0.03, 62L, "imprimee", NA, NA, NA),
             ligne("conjonction", "C2", NA, NA, NA, 0.03, NA_integer_, NA, "t", "H", "D"))
  g <- REF_GARDE$garde_qx_imprimes(q, list(t = t_))
  autre <- function(i, v) { d <- q; d$qx_comparaison[i] <- v; d }
  tous(list(
    juste = isTRUE(g) && identical(attr(g, "lignes"), 4L) && identical(attr(g, "lignes_conjonction"), 2L),
    sexe = is.character(REF_GARDE$garde_qx_imprimes(autre(3L, 0.01), list(t = t_))),
    decalages = is.character(REF_GARDE$garde_qx_imprimes(autre(6L, 0.01), list(t = t_)))))
})
