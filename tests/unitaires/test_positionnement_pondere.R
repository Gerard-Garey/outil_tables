# -----------------------------------------------------------------------------
#  tests/unitaires/test_positionnement_pondere.R : positionnement par SMR
#  pondéré par les montants et table finale pondérée (E2.8 ; issue #632,
#  deuxième commit ; ADR 0027, point 13 et annotation du 24/12/2026)
#
#  Objets éprouvés :
#  - agreger_montants(), controler_sommes_montants(),
#    controler_rapports_montants(), identite_montants() (module exposition),
#    loi_gamma_montants() (module brut), en appel direct ;
#  - calculer_positionnement() sous le rôle : smr_pondere, cellules_montants,
#    table_positionnee, statuts, diagnostics, refus et avertissements ;
#  - élément `ponderation` de x$table par construire_table() ; rejeu.
#  Les refus des étapes et des méthodes non admises sont dans
#  test_ponderation_montants.R ; l'export et le rapport figé, dans
#  test_export.R ; les trois passages de table_finale(), dans test_marge.R et
#  test_table_unique.R.
#  Nature des attendus : valeurs de la spécification d'actuary (§ 6, calcul hors
#  moteur, 12 chiffres) et de ses corrections (§ 1.5) ; valeurs écrites à la
#  main ; identités, exactes ou à 1e-12 en relatif, quand le nom du test le dit.
#  Graines : plage 22 520 100 à 22 520 999, réservée aux tests de B73.
# -----------------------------------------------------------------------------

D <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(e) e)
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], unlist(l[!k]), collapse = " ; ") }
proche <- function(a, b, rel = 1e-12) length(a) == length(b) && identical(is.na(a), is.na(b)) &&
  all(abs(a - b) <= rel * abs(b), na.rm = TRUE)
VU <- list(date_certification = D(character(0)), echeance_validite = D(character(0)), usage_declare = character(0))
DM <- list(nature = "capital décès", date_mesure = "constant", reassurance = "brut")
BORNES <- c("borne_inf_fay_feuer", "borne_sup_fay_feuer", "borne_inf_asymptotique", "borne_sup_asymptotique")

# Jeu de la spécification, § 6 ; référence « ensemble » : forces 0,365 et 0,73.
JEU <- data.frame(
  contrat = paste0("K", 1:8), tete = c("T1", "T1", "T2", "T2", "T3", "T4", "T5", "T6"),
  sexe = c("H", "H", "H", "H", "F", "F", "H", "F"), naissance = D(rep("1970-01-01", 8)),
  entree = D(c("2021-01-01", "2021-07-01", "2021-01-01", "2021-10-01", "2021-01-01", "2021-04-01", "2022-01-01",
               "2021-01-01")),
  sortie = D(c("2022-07-01", "2022-07-01", "2021-10-01", NA, NA, "2021-09-01", "2022-10-01", "2022-04-01")),
  cause = c("deces", "deces", "rachat", "en_cours", "en_cours", "deces", "deces", "rachat"),
  montant = c(100, 50, 200, 80, 10, 40, 1000, 240), stringsAsFactors = FALSE)
REPETE <- JEU[c(1L, 2L, 2:8), ]; rownames(REPETE) <- NULL
ROLES <- c(id_contrat = "contrat", id_tete = "tete", sexe = "sexe", date_naissance = "naissance", date_entree = "entree",
           date_sortie = "sortie", cause_sortie = "cause", montant = "montant")
TABLE <- table_reference(data.frame(age = 51:52, sexe = "ensemble", qx = -expm1(-c(0.365, 0.73))), "forces 0,365 et 0,73",
                         "importee", "test_positionnement_pondere.R")
plan_de <- function(segmentation = character(0), pondere = TRUE, plage = c(51, 52), definition = DM, par_annee = FALSE,
                    exclusions = character(0), periode = c("2021-01-01", "2022-12-31")) {
  p <- list(transition = list(depart = "vivant", arrivee = "deces"),
            periode = list(debut = D(periode[1L]), fin = D(periode[2L])), delai_declaration = 0)
  if (pondere) p$definition_montant <- definition
  c(p, list(segmentation = segmentation, validite_usage = VU,
            etapes = list(donnees = list(exclusions = exclusions),
                          exposition = list(convention = "plus_fine", par_annee = par_annee),
                          positionnement = list(methode = "smr", table_reference = "t", plage_ages = plage, niveau = 0.95))))
}
sans <- function(...) ROLES[!(names(ROLES) %in% c(...))]
construire <- function(d = JEU, roles = ROLES, table = TABLE, ...)
  construire_table(d, roles, plan_de(pondere = "montant" %in% names(roles), ...), tables_reference = list(t = table))
pos <- function(x) x$etapes$positionnement$resultat

# --- jeu du § 6, quatre jeux d'identifiants (critères 4 et 6) ------------------------------

IDS <- list(oui_oui = character(0), oui_non = "id_contrat", non_oui = "id_tete", non_non = c("id_tete", "id_contrat"))
CONFIG <- list(oui_oui = c("a", NA), oui_non = c("a", "b"), non_oui = c("c", NA), non_non = c("c", "d"))
# Avertissements attendus sans segmentation : ceux de la pondération, plus ceux,
# antérieurs, du rôle sexe sans emploi et des contrats superposés d'une tête.
AVERT <- list(a = c("role_non_employe", "chevauchements"),
              b = c("ponderation_lignes_identiques", "role_non_employe", "chevauchements"),
              c = c("unite_contrat", "ponderation_unite_contrat", "role_non_employe"),
              d = c("unite_contrat", "ponderation_unite_contrat", "role_non_employe"))
# D, D^w, A^w, V, w_M, theta^w, bornes (BORNES), concentration, décès effectifs, SMR en nombres.
GLOBAL <- list(
  a = c(3, 1190, 914.23, 1024100, 1000, 1.3016418188, 0.0785018380342, 6.26772125138, 0.245826152357, 6.89215288203,
        0.976467141881, 1.38277511962, 0.720980533526),
  b = c(3, 1240, 941.53, 1041600, 1000, 1.31700529988, 0.0916114478734, 6.1434370359, 0.262423019719, 6.60956863381,
        0.960061443932, 1.47619047619, 0.720980533526),
  c = c(4, 1190, 914.23, 1014100, 1000, 1.3016418188, 0.0802500139279, 6.25649113879, 0.247839713097, 6.83615794771,
        0.986096045755, 1.39641061039, 0.849798172934),
  d = c(5, 1240, 941.53, 1016600, 1000, 1.31700529988, 0.096374827104, 6.11636439008, 0.267584256064, 6.48208151495,
        0.983671060397, 1.51249262247, 0.951837045498))
# Par sexe : theta^w et bornes de Fay-Feuer de H ; F identique dans les quatre configurations.
HOMMES <- list(a = c(1.5006002401, 0.077431677224, 7.43753117943), b = c(1.511982461, 0.0914612427908, 7.24947803216),
               c = c(1.5006002401, 0.0792817790974, 7.42407524372), d = c(1.511982461, 0.0965497481481, 7.21722239731))
FEMMES <- c(0.270507878542, 0.00684866652716, 6.20670868127, 0.0381046849512, 1.92035473977)
for (n in names(IDS)) for (rep in 1:2) {
  d <- if (rep == 1L) JEU else REPETE
  cfg <- CONFIG[[n]][rep]
  r <- sans(IDS[[n]])
  if (is.na(cfg))
    verifier(sprintf("jeu du § 6, identifiants %s, K2 répétée (valeur écrite à la main) : refus ligne_invalide, contrat_duplique sur deux lignes", n), {
      e <- refus_de(construire(d, r))
      !is.null(e) && identical(e$motif, "ligne_invalide") && identical(e$details$lignes, list(contrat_duplique = 2:3))
    })
  else
    verifier(sprintf("jeu du § 6, identifiants %s%s, configuration %s (valeurs de la spécification, 12 chiffres) : sommes, plus grand montant pris au maximum, theta^w, deux intervalles, descriptifs, SMR en nombres ; par sexe ; avertissements", n, if (rep == 2L) ", K2 répétée" else "", cfg), {
      x <- construire(d, r); s <- pos(x)$smr_pondere
      y <- construire(d, r, segmentation = "sexe"); t <- pos(y)$smr_pondere
      g <- function(l) unlist(l[c("evenements", "evenements_ponderes", "attendus_ponderes", "somme_carres_montants",
                                  "montant_maximal", "smr", BORNES, "concentration_montant", "deces_effectifs")],
                              use.names = FALSE)
      tous(list(global = proche(c(g(s), pos(x)$smr$smr), GLOBAL[[cfg]], 2e-11),
                hommes = proche(unlist(t[t$sexe == "H", c("smr", BORNES[1:2])], use.names = FALSE), HOMMES[[cfg]], 1e-10),
                femmes = proche(unlist(t[t$sexe == "F", c("smr", BORNES)], use.names = FALSE), FEMMES, 2e-11),
                avertissements = if (setequal(x$avertissements$code, AVERT[[cfg]])) TRUE else paste(x$avertissements$code, collapse = ", "),
                hypothese = identical(grepl("non sommés par tête", x$fiche$hypotheses_recette$enonce[4L], fixed = TRUE),
                                      cfg %in% c("c", "d"))))
    })
}

X <- construire(segmentation = "sexe")
X0 <- construire(roles = sans("montant"), segmentation = "sexe")

# --- résultat, critères 5, 9, 14 --------------------------------------------------------------

verifier("critère 5 (identité exacte) : à lignes égales, smr, cellules, etendue_ages et diagnostics existants identical() avec et sans le rôle ; sans le rôle, ni smr_pondere, ni cellules_montants, ni diagnostic de plus", {
  a <- pos(X); b <- pos(X0); da <- X$etapes$positionnement$diagnostics; db <- X0$etapes$positionnement$diagnostics
  tous(list(noms = identical(names(b), c("cellules", "smr", "table_positionnee", "etendue_ages")),
            noms_p = identical(names(a), c("cellules", "smr", "smr_pondere", "cellules_montants", "table_positionnee", "etendue_ages")),
            egaux = identical(a[c("cellules", "smr", "etendue_ages")], b[c("cellules", "smr", "etendue_ages")]),
            diagnostics = identical(da[names(db)], db) &&
              identical(setdiff(names(da), names(db)), c("evenements_ponderes_sans_attendu", "evenements_ponderes_hors_plage",
                                                         "evenements_ponderes_total"))))
})
verifier("critère 14 (valeur écrite à la main) : colonnes et types de smr_pondere, de cellules_montants (avec et sans année) et de table_positionnee ; bornes de Fay-Feuer avant etat, bornes exactes NA ; plus grand montant au maximum sur la plage (240, non 480)", {
  s <- pos(X)$smr_pondere; cm <- pos(X)$cellules_montants; tp <- pos(X)$table_positionnee
  ca <- pos(construire(segmentation = "sexe", par_annee = TRUE))$cellules_montants
  col <- c("evenements", "evenements_ponderes", "exposition_centrale_ponderee", "attendus_ponderes", "somme_carres_montants",
           "montant_maximal", "etat")
  tous(list(smr = identical(names(s), c("sexe", "evenements", "evenements_ponderes", "attendus_ponderes", "somme_carres_montants",
                                        "montant_maximal", "smr", BORNES, "concentration_montant", "deces_effectifs", "etat")),
            types = is.integer(s$evenements) && all(vapply(s[3:13], is.double, NA)) && all(s$etat == "produite"),
            cellules = identical(names(cm), c("sexe", "age", col)) && identical(names(ca), c("sexe", "age", "annee", col)),
            table = identical(names(tp), c("sexe", "age", "qx_reference", "qx", "borne_inf_exacte", "borne_sup_exacte",
                                           "borne_inf_asymptotique", "borne_sup_asymptotique", "borne_inf_fay_feuer",
                                           "borne_sup_fay_feuer", "etat")),
            exactes = identical(tp$borne_inf_exacte, rep(NA_real_, 4L)) && identical(tp$borne_sup_exacte, rep(NA_real_, 4L)),
            maximum = identical(s$montant_maximal[s$sexe == "F"], 240) && identical(cm$montant_maximal[cm$sexe == "F"], c(240, 240))))
})
verifier("table positionnée (calcul à la main, 1e-14 en relatif) : image de theta^w et de ses quatre bornes par 1 - exp(-theta mu~) ; qx de x$table identical() à celui de la table positionnée", {
  s <- pos(X)$smr_pondere; tp <- pos(X)$table_positionnee
  mu <- c(0.365, 0.73)[tp$age - 50L]; k <- match(tp$sexe, s$sexe)
  img <- function(v) -expm1(-s[[v]][k] * mu)
  tous(c(list(qx = proche(tp$qx, img("smr"), 1e-14), finale = identical(X$table$valeurs$qx, tp$qx)),
         stats::setNames(lapply(BORNES, function(b) proche(tp[[b]], img(b), 1e-14)), BORNES)))
})
verifier("par_annee = TRUE : cellules par année, sommes pondérées et theta^w égaux à ceux sans année à 1e-12 en relatif", {
  y <- construire(segmentation = "sexe", par_annee = TRUE); a <- pos(y)$smr_pondere; b <- pos(X)$smr_pondere
  k <- c("evenements_ponderes", "attendus_ponderes", "somme_carres_montants", "montant_maximal", "smr", BORNES)
  nrow(pos(y)$cellules_montants) == 8L && proche(unlist(a[k]), unlist(b[k]))
})
verifier("critère 9 par construire_table() (identité exacte) : ponderation = rôle déclaré suivi de la définition du plan ; NULL sans le rôle ; nature latin-1 recopiée, table finale et export identiques à ceux de la nature UTF-8", {
  l1 <- "rente \xe9"; Encoding(l1) <- "latin1"
  a <- construire(definition = list(nature = l1, date_mesure = "debut_observation", reassurance = "net"))
  b <- construire(definition = list(nature = "rente \u00e9", date_mesure = "debut_observation", reassurance = "net"))
  tous(list(egal = identical(X$table$ponderation, c(list(role = "montant"), X$fiche$plan$definition_montant)) &&
              identical(X$table$ponderation, c(list(role = "montant"), DM)),
            nul = identical(names(X0$table)[8L], "ponderation") && is.null(X0$table$ponderation),
            latin1 = identical(a$table, b$table) && identical(ecrire_table_finale(a), ecrire_table_finale(b))))
})
verifier("element_ponderation() (valeur écrite à la main) : NULL sans rôle de la famille ponderation, même avec une définition ; éléments dans l'ordre canonique", {
  e <- tablexp:::element_ponderation
  is.null(e(sans("montant"), DM)) && identical(e(ROLES, DM[3:1]), c(list(role = "montant"), DM))
})
verifier("critère 11 (identité exacte) : rejeu de la fiche relue, objet identical() hors execution, sous une nature à tabulation, guillemet et fin de ligne", {
  p <- modifyList(DM, list(nature = "a\tb\"c\nd"))
  x <- construire(segmentation = "sexe", definition = p)
  r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(x$fiche)), tables_reference = list(t = TABLE))
  o <- Filter(function(o) is.list(o) && "etapes" %in% names(o), c(list(r), r))[[1L]]
  x$execution <- NULL; o$execution <- NULL
  identical(o, x) && identical(x$table$ponderation$nature, "a\tb\"c\nd")
})

# --- montants 1 et montants x 100 (critères 2 et 3) --------------------------------------------

GRAINES_POSITIONNEMENT <- c(jeu = 22520101L, montants = 22520102L)
GM <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
TS <- table_reference(data.frame(age = 0:120, sexe = "ensemble", qx = 0.8 * GM$qx), "Gompertz-Makeham x 0,8", "importee",
                      "test_positionnement_pondere.R")
SIM <- local({
  j <- simuler_portefeuille(list(deces = list(table = GM, facteurs = c(H = 1, F = 0.6)),
                                 rachat = list(table = tablexp:::table_constante(0.05, 0:120, "rachat 5 %"),
                                               facteurs = c(H = 1, F = 1))),
                            list(mode = "uniforme_multi", n = 4000, proportion_hommes = 0.5, age_min = 40, age_max = 80,
                                 origine = D("2005-01-01"), loi_contrats = c(0.6, 0.4)),
                            list(debut = D("2015-01-01"), fin = D("2024-12-31")), GRAINES_POSITIONNEMENT[["jeu"]])
  j$montant <- tablexp:::sous_graine(GRAINES_POSITIONNEMENT[["montants"]], exp(stats::rnorm(nrow(j), 5, 1)))
  j
})
RS <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
        date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie", montant = "montant")
sim <- function(d, roles = RS) construire(d, roles, TS, segmentation = "sexe", plage = c(45, 85),
                                          periode = c("2015-01-01", "2024-12-31"))
verifier("critère 2 (identités à 1e-12 en relatif ; graine 22520101) : montant 1, une ligne par tête : theta^w = theta, bornes de Fay-Feuer = bornes exactes, bornes asymptotiques entre elles ; table positionnée et table finale égales", {
  d <- SIM[!duplicated(SIM$id_tete), ]; d$montant <- 1
  a <- sim(d); b <- sim(d, RS[names(RS) != "montant"])
  s <- pos(a)$smr_pondere; r <- pos(b)$smr; tp <- pos(a)$table_positionnee; tb <- pos(b)$table_positionnee
  tous(list(theta = proche(s$smr, r$smr), fay_feuer = proche(c(s$borne_inf_fay_feuer, s$borne_sup_fay_feuer), c(r$borne_inf_exacte, r$borne_sup_exacte)),
            asymptotique = proche(c(s$borne_inf_asymptotique, s$borne_sup_asymptotique), c(r$borne_inf_asymptotique, r$borne_sup_asymptotique)),
            deces = sum(s$evenements) > 200L && proche(s$deces_effectifs, as.double(r$observes)),
            table = proche(tp$qx, tb$qx) && proche(tp$borne_inf_fay_feuer, tb$borne_inf_exacte) && proche(tp$borne_sup_fay_feuer, tb$borne_sup_exacte),
            finale = proche(a$table$valeurs$qx, b$table$valeurs$qx)))
})
XS <- sim(SIM)
verifier("critère 3 (identité à 1e-12 en relatif ; graines 22520101 et 22520102) : montants x 100, plusieurs contrats par tête : theta^w, bornes, descriptifs, table positionnée et table finale inchangés ; theta^w différent de theta", {
  d <- SIM; d$montant <- 100 * d$montant
  y <- sim(d); a <- pos(XS)$smr_pondere; b <- pos(y)$smr_pondere
  k <- c("smr", BORNES, "concentration_montant", "deces_effectifs")
  tous(list(smr = proche(unlist(b[k]), unlist(a[k])), sommes = proche(b$evenements_ponderes, 100 * a$evenements_ponderes),
            table = proche(unlist(pos(y)$table_positionnee[c("qx", BORNES)]), unlist(pos(XS)$table_positionnee[c("qx", BORNES)])),
            finale = proche(y$table$valeurs$qx, XS$table$valeurs$qx), distinct = all(abs(a$smr / pos(XS)$smr$smr - 1) > 1e-3)))
})
verifier("identité des montants et diagnostics (calcul direct, 1e-12 en relatif) : événements pondérés hors de la plage et total, d'après la table d'exposition ; aucun sans attendu", {
  e <- XS$etapes$exposition$resultat$exposition; g <- XS$etapes$positionnement$diagnostics
  hors <- e$age < 45 | e$age > 85
  sum(e$evenements_ponderes[hors]) > 0 && proche(g$evenements_ponderes_hors_plage, sum(e$evenements_ponderes[hors])) &&
    proche(g$evenements_ponderes_total, sum(e$evenements_ponderes)) && identical(g$evenements_ponderes_sans_attendu, 0) &&
    proche(sum(pos(XS)$smr_pondere$evenements_ponderes), sum(e$evenements_ponderes[!hors]))
})
verifier("événements sans attendu (valeur écrite à la main) : q~ = 0 à 51 ans : D^w de cet âge (40) hors de theta^w et restitué à part, attendu pondéré 0, état evenement_sous_taux_nul", {
  t0 <- table_reference(data.frame(age = 51:52, sexe = "ensemble", qx = c(0, -expm1(-0.73))), "q nul à 51", "importee", "test")
  x <- construire(table = t0); g <- x$etapes$positionnement$diagnostics; cm <- pos(x)$cellules_montants
  tous(list(diagnostics = identical(c(g$evenements_ponderes_sans_attendu, g$evenements_ponderes_hors_plage, g$evenements_ponderes_total),
                                    c(40, 0, 1190)),
            cellule = identical(cm$etat, c("evenement_sous_taux_nul", "retenue")) && identical(cm$attendus_ponderes[1L], 0),
            smr = identical(pos(x)$smr_pondere$evenements_ponderes, 1150)))
})
verifier("identite_montants() (appel direct) : écart relatif de 1e-9 -> erreur de programmation, jamais un refus ; écart de 1e-13 admis ; tolérance 8 n eps au-delà de 1e-12 ; total nul admis", {
  f <- function(total, n = 10) tryCatch(tablexp:::identite_montants(1, 2, 3, total, n, "positionnement"), error = function(e) e)
  r <- f(6 * (1 + 1e-9))
  inherits(r, "error") && !inherits(r, "refus_tablexp") && grepl("erreur de programmation", conditionMessage(r), fixed = TRUE) &&
    is.list(f(6 * (1 + 1e-13))) && inherits(f(6 * (1 + 1e-10)), "error") && is.list(f(6 * (1 + 1e-10), 1e6)) &&
    is.list(tablexp:::identite_montants(0, 0, 0, 0, 1, "positionnement"))
})

# --- agrégation et gardes, appel direct (critère 13) ----------------------------------------------

verifier("agreger_montants() (valeur écrite à la main) : cinq sommes, maximum ; cellules hors de tout groupe écartées ; groupe sans cellule à 0", {
  d <- data.frame(evenements = c(1L, 0L, 2L, 5L), evenements_ponderes = c(10, 0, 30, 500), exposition_centrale_ponderee = c(1, 2, 3, 4),
                  attendus_ponderes = c(0.1, 0.2, 0.4, 9), somme_carres_montants = c(100, 0, 500, 1e5),
                  montant_maximal = c(10, 40, 20, 1000))
  r <- tablexp:::agreger_montants(d, c(1L, 1L, 3L, NA), 3L)
  identical(r, list(evenements = c(1, 0, 2), evenements_ponderes = c(10, 0, 30), exposition_centrale_ponderee = c(3, 0, 3),
                    attendus_ponderes = c(0.1 + 0.2, 0, 0.4), somme_carres_montants = c(100, 0, 500), montant_maximal = c(40, 0, 20)))
})
groupe <- function(D, Dw, Aw, V, w) list(evenements = D, evenements_ponderes = Dw, attendus_ponderes = Aw,
                                         somme_carres_montants = V, montant_maximal = w)
CAS <- list(
  T1 = list(groupe(24, 2.4e154, 1e154, 2.4e307, 1e153), "evenements_ponderes", 2.4e154),
  T5 = list(groupe(0, 0, 0, 0, 1), "attendus_ponderes", 0),
  T6 = list(groupe(1, 1, NaN, 1, 1), "attendus_ponderes", NaN),
  T8 = list(groupe(1, 1e150, 1e-200, 1e300, 1e150), "attendus_ponderes", 1e-200),
  "attendu infini" = list(groupe(1, 1, Inf, 1, 1), "attendus_ponderes", Inf),
  "attendu sous-normal" = list(groupe(0, 0, 1e-310, 0, 1e-310), "attendus_ponderes", 1e-310),
  # Carré de D^w + w_M et carré du rapport à A^w tous deux infinis : première
  # condition de la table du § 1.3 citée.
  "ordre des conditions" = list(groupe(1, 1e154, 1, 1e307, 1e154), "evenements_ponderes", 1e154),
  "carrés sous-normaux" = list(groupe(1, 1e-160, 1, 1e-320, 1e-160), "somme_carres_montants", 1e-320),
  "concentration infinie" = list(groupe(1, 1e-150, 1e150, 1e-300, 1e10), "somme_carres_montants", 1e-300))
PREFIXES <- c(positionnement = "Positionnement", fermeture = "Fermeture", validation = "Validation")
for (n in names(CAS))
  verifier(sprintf("garde d'entrée, cas %s (corrections d'actuary, § 1.3 et 1.5) : refus ponderation_hors_plage sous les modules positionnement, fermeture et validation, grandeur et valeur citées, un groupe ordinaire à côté", n), {
    k <- CAS[[n]]; g <- Map(c, groupe(3, 300, 400, 30000, 100), k[[1L]])
    tous(lapply(stats::setNames(names(PREFIXES), names(PREFIXES)), function(m) {
      r <- refus_de(tablexp:::controler_sommes_montants(g, m))
      !is.null(r) && identical(c(r$module, r$motif), c(m, "ponderation_hors_plage")) &&
        identical(r$details, list(grandeur = k[[2L]], valeur = k[[3L]])) &&
        identical(conditionMessage(r), sprintf(paste("%s : « %s », agrégé sur un groupe de cellules, hors de la plage de calcul du",
                                                     "moteur ; vérifier la colonne du rôle « montant » et son unité ; la construction",
                                                     "est refusée."), PREFIXES[[m]], k[[2L]]))
    }))
  })
verifier("garde de sortie (valeurs écrites à la main) : rapport ou borne NaN ou infini, borne inférieure négative ou au-dessus du rapport, borne supérieure au-dessous : refus, grandeur smr ; bornes NA et écart de 1e-13 admis ; sans borne, rapport seul ; étape inconnue : erreur de programmation", {
  f <- function(r, i = 0.5, s = 2, b = list(list(c(0.5, i), c(2, s)))) tryCatch(
    tablexp:::controler_rapports_montants(c(1, r), b, "positionnement", "smr"), error = function(e) e)
  refus <- function(e) inherits(e, "refus_tablexp") && identical(e$motif, "ponderation_hors_plage") && identical(e$details$grandeur, "smr")
  p <- tryCatch(tablexp:::controler_rapports_montants(NaN, list(), "brut", "smr"), error = function(e) e)
  tous(list(refus = all(vapply(list(f(NaN), f(Inf), f(1, NaN), f(1, 0.5, NaN), f(1, 0.5, Inf), f(1, -0.1), f(1, 1 + 1e-9),
                                    f(1, 0.5, 1 - 1e-9), f(NaN, b = list())), refus, NA)),
            admis = all(vapply(list(f(1), f(1, NA, NA), f(1, 1 + 1e-13, 1 - 1e-13), f(0, 0, 0.1), f(1, b = list())), is.null, NA)),
            etape = inherits(p, "error") && !inherits(p, "refus_tablexp")))
})
verifier("deux gardes sur 20 000 groupes aléatoires (constat sur un tirage, graine 22520103 ; montants de 1e-160 à 1e160) : tout groupe admis par la garde d'entrée a un rapport et des bornes finis et ordonnés, bornes log-normales NA à D = 0 seulement", {
  g <- tablexp:::sous_graine(22520103L, {
    n <- 20000L; morts <- sample(c(0, 1, 2, 10, 300), n, TRUE); w <- 10^stats::runif(n, -160, 160)
    part <- 10^stats::runif(n, -3, 0)
    groupe(morts, morts * w * part, 10^stats::runif(n, -160, 160), morts * (w * part)^2, w)
  })
  ok <- vapply(seq_len(20000L), function(i) is.null(refus_de(tablexp:::controler_sommes_montants(lapply(g, `[`, i), "fermeture"))), NA)
  a <- lapply(g, `[`, ok)
  r <- tablexp:::taux_poisson_pondere(a$evenements, a$evenements_ponderes, a$attendus_ponderes, a$somme_carres_montants, a$montant_maximal, 0.95)
  s <- refus_de(tablexp:::controler_rapports_montants(r$taux, list(r[BORNES[1:2]], r[BORNES[3:4]]), "fermeture", "rapport_oa"))
  tous(list(refuses = sum(!ok) > 100L && sum(ok) > 10000L, sortie = if (is.null(s)) TRUE else format(s$details$valeur),
            na = identical(is.na(r$borne_inf_asymptotique), a$evenements == 0) && !anyNA(r$borne_sup_fay_feuer)))
})
verifier("loi_gamma_montants() (valeur écrite à la main) : forme et échelle sans et avec le plus grand montant ; y = 0 : forme 1, échelle w, même pour w = 1e-165 (carré nul en double)", {
  f <- tablexp:::loi_gamma_montants
  identical(f(4, 8), list(forme = 2, echelle = 2)) && identical(f(c(4, 0, 0), c(8, 0, 0), c(2, 3, 1e-165)),
                                                                list(forme = c(3, 1, 1), echelle = c(2, 3, 1e-165)))
})
# Deux cellules admises une à une par l'étape exposition, dont la réunion sort
# de la plage : un décès de 5e153 à 51 ans, un à 52 ans (carré de D^w + w_M :
# 1e308 par cellule, 2,25e308 réunies).
EXTREME <- JEU[c(6L, 7L), ]; EXTREME$montant <- 5e153
verifier("garde atteinte par la construction (valeur écrite à la main) : deux cellules admises par l'étape exposition, segment refusé, evenements_ponderes, module positionnement ; construire_table() et rejouer_fiche()", {
  a <- refus_de(construire(EXTREME))
  p <- plan_de(); q <- p; q$etapes$positionnement <- NULL
  admis <- is.null(refus_de(construire_table(EXTREME, ROLES, q)))
  fi <- construire()$fiche; fi$empreintes$donnees <- tablexp:::empreinte_donnees(EXTREME, ROLES)
  b <- refus_de(rejouer_fiche(EXTREME, fi, tables_reference = list(t = TABLE)))
  tous(list(cellules = admis, motif = !is.null(a) && identical(c(a$module, a$motif), c("positionnement", "ponderation_hors_plage")),
            details = identical(a$details, list(grandeur = "evenements_ponderes", valeur = 1e154)),
            rejeu = !is.null(b) && identical(conditionMessage(a), conditionMessage(b)) && identical(a$details, b$details)))
})

# --- positionnement_sans_deces (critère 17) --------------------------------------------------------

verifier("critère 17 (texte d'actuary) : segment F sans décès, sous le rôle : un seul refus, texte et details$attendus en montants (A^w) ; sans le rôle, texte en nombres ; construction et rejeu", {
  d <- JEU; d$cause[6L] <- "rachat"
  a <- refus_de(construire(d, segmentation = "sexe")); b <- refus_de(construire(d, sans("montant"), segmentation = "sexe"))
  fi <- X$fiche; fi$empreintes$donnees <- tablexp:::empreinte_donnees(d, ROLES)
  r <- refus_de(rejouer_fiche(d, fi, tables_reference = list(t = TABLE)))
  attendu <- paste("Positionnement pondéré par les montants : 1 segment(s) sans décès observé sur les cellules retenues de la plage",
                   "d'âges 51 à 52 : « sexe » = « F » (A^w = %.17g). theta^w = D^w / A^w = 0 donnerait une table à mortalité nulle :",
                   "le positionnement est refusé. L'étape validation (relation independante) donne, sur ces données, le rapport en",
                   "montants, nul, et sa borne supérieure de Fay-Feuer, -ln(alpha/2) w_M / A^w, w_M plus grand montant exposé.")
  tous(list(motif = identical(c(a$module, a$motif), c("positionnement", "positionnement_sans_deces")),
            texte = if (gsub("[« ]|[ »]", "", conditionMessage(a)) == gsub("[« ]|[ »]", "", sprintf(attendu, a$details$attendus))) TRUE else conditionMessage(a),
            attendus = proche(a$details$attendus, 147.87), nombres = proche(b$details$attendus, 1.793) &&
              identical(b$motif, a$motif) && grepl("SMR et sa borne supérieure exacte", conditionMessage(b), fixed = TRUE),
            rejeu = !is.null(r) && identical(conditionMessage(r), conditionMessage(a)) && identical(r$details, a$details)))
})

verifier("garde d'entrée après les refus de segment (valeur écrite à la main) : segment F sans cellule retenue (q~ = 0 pour F), sous le rôle : positionnement_sans_attendu, non ponderation_hors_plage ; même refus sans le rôle", {
  t0 <- table_reference(data.frame(age = rep(51:52, 2L), sexe = rep(c("H", "F"), each = 2L), qx = c(0.3, 0.5, 0, 0),
                                   stringsAsFactors = FALSE), "q nul pour F", "importee", "test")
  a <- refus_de(construire(segmentation = "sexe", table = t0)); b <- refus_de(construire(roles = sans("montant"), segmentation = "sexe", table = t0))
  !is.null(a) && identical(c(a$module, a$motif), c("positionnement", "positionnement_sans_attendu")) &&
    identical(as.character(a$details$segments$sexe), "F") && identical(conditionMessage(a), conditionMessage(b)) &&
    identical(a$details, b$details)
})

# --- avertissements en theta^w --------------------------------------------------------------------

verifier("qx_arrondi_un lit theta^w (valeur écrite à la main) : theta^w mu~ >= 54 ln 2 et theta mu~ au-dessous : état, avertissement qui cite theta^w ; aucun sans le rôle", {
  d <- JEU; d$montant <- c(1, 1, 1, 1, 1, 1, 1e6, 1); d$entree[7L] <- D("2022-09-25")
  a <- construire(d); b <- construire(d, sans("montant"))
  s <- pos(a)$smr_pondere$smr
  m <- a$avertissements$message[a$avertissements$code == "qx_arrondi_un"]
  tous(list(theta = s * 0.73 >= 54 * log(2), etat = all(pos(a)$table_positionnee$etat[2L] == "qx_arrondi_un"),
            message = length(m) == 1L && grepl(sprintf("theta^w = %.17g, valeur(s) égale(s) à 1 : « qx »", s), m, fixed = TRUE),
            sans = identical(pos(b)$table_positionnee$etat, rep("produite", 2L)) && !any(b$avertissements$code == "qx_arrondi_un")))
})
verifier("positionnement_ages_sans_cellule_retenue nomme theta^w sous le rôle, theta^ sans lui", {
  t3 <- table_reference(data.frame(age = 51:53, sexe = "ensemble", qx = c(0.1, 0.2, 0.3)), "trois âges", "importee", "test")
  m <- function(r) { a <- construire(roles = r, table = t3, plage = c(51, 53))$avertissements
    a$message[a$code == "positionnement_ages_sans_cellule_retenue"] }
  grepl("de facteur theta^w constant", m(ROLES), fixed = TRUE) && grepl("de facteur theta^ constant", m(sans("montant")), fixed = TRUE)
})

# --- statuts (critères 10, 15, 16) ------------------------------------------------------------------

ST <- X$etapes$positionnement$parametres$statuts
ST0 <- X0$etapes$positionnement$parametres$statuts
verifier("critère 15 : une ligne par colonne, dans l'ordre des colonnes, pour smr_pondere et table_positionnee ; lignes de smr, qx_reference et etendue_ages identical() à celles sans le rôle ; sans le rôle, jeu inchangé", {
  g <- function(t) ST$grandeur[ST$table == t]
  meme <- function(s) paste(s$table, s$grandeur, s$statut)[s$table %in% c("smr", "etendue_ages") | s$grandeur == "qx_reference"]
  tous(list(ordre = identical(unique(ST$table), c("smr", "smr_pondere", "table_positionnee", "etendue_ages")),
            smr = identical(g("smr_pondere"), setdiff(names(pos(X)$smr_pondere), c("sexe", "etat"))),
            table = identical(g("table_positionnee"), setdiff(names(pos(X)$table_positionnee), c("sexe", "age", "etat"))),
            memes = identical(meme(ST), meme(ST0)),
            sans = identical(ST0, tablexp:::selon_etat_de(tablexp:::STATUTS_POSITIONNEMENT_PAR_ETAT_DE, "tete"))))
})
verifier("critère 15 : sans id_tete, l'ajout « carrés … par contrat » suit le statut des lignes énumérées (quatre bornes de smr_pondere et de table_positionnee, somme des carrés, concentration, décès effectifs) et d'elles seules", {
  s <- construire(roles = sans("id_tete"), segmentation = "sexe")$etapes$positionnement$parametres$statuts
  ajout <- s$statut != ST$statut
  vises <- (s$table %in% c("smr_pondere", "table_positionnee") & s$grandeur %in% BORNES) |
    s$grandeur %in% c("somme_carres_montants", "concentration_montant", "deces_effectifs")
  tous(list(lignes = identical(s[1:2], ST[1:2]), vises = identical(ajout, vises) && sum(vises) == 11L,
            prefixe = all(startsWith(s$statut[ajout], paste0(ST$statut[ajout], " ; carrés"))),
            bornes = all(endsWith(s$statut[s$grandeur %in% BORNES[1:2]], "les contrats d'une même tête sont nombreux")),
            avec = !any(grepl("par contrat", ST$statut, fixed = TRUE))))
})
# Empreintes relevées le 24/12/2026 (#632 ; smr_pondere : 25/12/2026, #633), sur les noms puis les textes, comme
# MD5_MENTIONS_RAPPORT (test_rejeu.R) : un texte visé ne change pas sans avis.
MD5_STATUTS_PONDERES <- c(smr_pondere = "bece1daba629f9c6f492fc6a5902e750", table_positionnee = "19d7a29571c09067417a06432d0f23f1")
verifier("textes de STATUTS_SMR_PONDERE et de STATUTS_TABLE_POSITIONNEE_PONDEREE au MD5 épinglé", {
  o <- function(x) tablexp:::md5_octets(charToRaw(enc2utf8(paste(c(names(x), unname(x)), collapse = "\n"))))
  m <- c(o(tablexp:::STATUTS_SMR_PONDERE), o(tablexp:::STATUTS_TABLE_POSITIONNEE_PONDEREE))
  if (identical(m, unname(MD5_STATUTS_PONDERES))) TRUE else paste(m, collapse = " ; ")
})
verifier("critères 10 et 15 : sous le rôle, statuts en montants sans « exact » (hors la chaîne « (q = q~ exactement) », identité aux âges où q~ vaut 0 ou 1) ni pourcentage, avec ou sans id_tete", {
  s <- rbind(ST, construire(roles = sans("id_tete"))$etapes$positionnement$parametres$statuts)
  t <- s$statut[s$table %in% c("smr_pondere", "table_positionnee") & s$grandeur != "qx_reference"]
  t <- sub("(q = q~ exactement)", "", t, fixed = TRUE)
  length(t) == 38L && !any(grepl("exact", t, ignore.case = TRUE)) && !any(grepl("[0-9] ?%", t))
})
verifier("critère 16, sans marge, par construire_table() : complément une fois en fin de chaque statut de sorties ; sinon table identical() à celle sans le rôle hors qx, intensite et ponderation", {
  comp <- tablexp:::texte_moteur(tablexp:::COMPLEMENT_SORTIES_PONDERATION)
  a <- X$table; b <- X0$table; v <- setdiff(names(b$valeurs), c("qx", "intensite"))
  identical(a$sorties$statut, paste0(b$sorties$statut, comp)) && identical(a$sorties[-6L], b$sorties[-6L]) &&
    identical(a$valeurs[v], b$valeurs[v]) && identical(a[c("axes", "cles", "intensite_analytique", "zone_fermee", "marge")],
                                                       b[c("axes", "cles", "intensite_analytique", "zone_fermee", "marge")])
})

# --- programmation (critère 12) -------------------------------------------------------------------

verifier("critère 12 : hors de R/donnees.R, aucune ligne de code de R/ ne porte la chaîne du nom du rôle", {
  f <- setdiff(list.files(file.path(RACINE, "R"), pattern = "[.]R$", full.names = TRUE), file.path(RACINE, "R", "donnees.R"))
  l <- unlist(lapply(f, function(k) sub("#.*$", "", readLines(k, encoding = "UTF-8", warn = FALSE))))
  length(f) > 5L && !any(grepl("[\"']montant[\"']", l))
})
verifier("calculer_positionnement() (appel direct) : colonnes pondérées sans recette, recette pondérée sans colonnes, ou méthode autre que smr -> erreur de programmation", {
  e <- X$etapes$exposition$resultat$exposition; e0 <- X0$etapes$exposition$resultat$exposition
  f <- function(expo, recette, methode = "smr") tryCatch(tablexp:::calculer_positionnement(
    expo, "sexe", FALSE, "dernier_anniversaire", TABLE, "t", methode, c(51, 52), 0.95, "tete", recette), error = function(e) e)
  r <- tablexp:::deduire_recette(ROLES)
  prog <- function(x) inherits(x, "error") && !inherits(x, "refus_tablexp") && grepl("incompatibles", conditionMessage(x), fixed = TRUE)
  prog(f(e, NULL)) && prog(f(e0, r)) && prog(f(e, r, "brass")) && identical(f(e, r)$resultat, pos(X)) &&
    identical(f(e0, NULL)$resultat, pos(X0))
})
