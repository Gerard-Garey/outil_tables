# -----------------------------------------------------------------------------
#  tests/unitaires/test_incertitude.R : étape incertitude, bootstrap par têtes
#  de la table finale avant marge (issue #643, étape (3b) ; E2.14 ; ADR 0028 ;
#  spécification d'actuary-approfondi,
#  docs/recherche/2026-12-26-b75-specification-643-644-actuary.md) ; mentions du
#  rapport figé et de l'export (section G ; #644)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  valeurs écrites ou calculées à la main ; formules recalculées dans le test ;
#  chaîne de substitution, qui impose le nombre de réplications refusées et les
#  tables rendues ; oracle de la base dupliquée : chaque tête y est écrite
#  autant de fois que son poids, sous des identifiants neufs, et
#  construire_table() en rend la table ou le refus ; identité exacte.
#  Graines (plage 22540000 à 22549999 de B75) : 22540008 (jeu à plusieurs
#  contrats par tête, en lignes et en stocks), 22540009 (jeu à un contrat),
#  22540010 (graine des plans et des appels directs), 22540011 (ordre des
#  lignes), 22540012 (poids de tirage des tests de la chaîne), 22540013 (jeu à
#  nombreux décès), 22540014 (état du générateur de l'appelant).
# -----------------------------------------------------------------------------

D <- as.Date
VIDE <- D(character(0))
GRAINES_INCERTITUDE <- c(multi = 22540008L, un_contrat = 22540009L, plan = 22540010L, ordre = 22540011L,
                         poids = 22540012L, deces = 22540013L, appelant = 22540014L)
G <- GRAINES_INCERTITUDE[["plan"]]
sous <- function(nom, expr) tablexp:::sous_graine(GRAINES_INCERTITUDE[[nom]], expr)
NS <- asNamespace("tablexp")
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
erreur_de <- function(expr) tryCatch({ force(expr); NULL }, error = function(e) e)
programmation <- function(e) inherits(e, "error") && !inherits(e, "refus_tablexp") &&
  grepl("erreur de programmation", conditionMessage(e), fixed = TRUE)
est <- function(r, module, motif) inherits(r, "refus_tablexp") && identical(c(r$module, r$motif), c(module, motif))
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], collapse = " ; ") }
COLONNES <- c("borne_inf", "borne_sup", "emc_borne_inf", "emc_borne_sup", "erreur_type_qx", "emc_erreur_type_qx",
              "erreur_type_ln_intensite", "emc_erreur_type_ln_intensite")

# --- jeux et plans ---------------------------------------------------------------------

PER <- list(debut = D("2015-01-01"), fin = D("2018-12-31"))
GRILLE <- D(c("2014-12-31", "2015-12-31", "2016-12-31", "2017-12-31", "2018-12-31"))
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
           date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
ROLES_ST <- c(id_contrat = "id_contrat", id_tete = "id_tete", type_ligne = "type_ligne", date_inventaire = "date_inventaire",
              sexe = "sexe", date_naissance = "date_naissance", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
SANS_TETE <- ROLES[names(ROLES) != "id_tete"]
LOI <- local({
  gm <- tablexp:::table_gompertz_makeham(2e-3, 2.5e-5, 1.1, 0:120)
  ra <- tablexp:::table_constante(0.08, 0:120, "rachat constant 8 %")
  list(deces = list(table = gm, facteurs = c(H = 1, F = 0.6)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
})
PF <- list(mode = "uniforme_multi", n = 3000, proportion_hommes = 0.5, age_min = 50, age_max = 85,
           origine = D("2010-01-01"), loi_contrats = c(0.4, 0.3, 0.3))
UN <- function(n, age_min) list(mode = "uniforme", n = n, proportion_hommes = 0.5, age_min = age_min, age_max = 85,
                                origine = D("2010-01-01"))
# Numéros de contrat permutés, lignes mélangées : les lignes d'une tête ne se suivent pas.
permuter <- function(d) { d <- d[sample.int(nrow(d)), ]; rownames(d) <- NULL; d }
melanger <- function(d) sous("ordre", { d$id_contrat <- sample.int(max(d$id_contrat))[d$id_contrat]; permuter(d) })
JEU <- melanger(simuler_portefeuille(LOI, PF, PER, GRAINES_INCERTITUDE[["multi"]]))
JEU_1 <- melanger(simuler_portefeuille(LOI, UN(2500, 50), PER, GRAINES_INCERTITUDE[["un_contrat"]]))
STOCKS <- melanger(simuler_portefeuille(LOI, PF, PER, GRAINES_INCERTITUDE[["multi"]],
                                        forme = list(nom = "stocks_successifs", inventaires = GRILLE)))
# Une tête sur vingt sans sexe renseigné (population regroupée).
JEU_B <- JEU
JEU_B$sexe[JEU_B$id_tete %% 20L == 0L] <- NA
TR <- list(tr = table_reference(data.frame(age = rep(0:120, 2L), sexe = rep(c("H", "F"), each = 121L),
                                           qx = pmin(1, rep(c(0.8, 0.5), each = 121L) * 1.2e-4 * 1.09^rep(0:120, 2L)),
                                           stringsAsFactors = FALSE), nom = "référence de test", statut = "importee",
                                source = "test"))

INC <- list(replications = 200, niveau = 0.9)
SMR <- list(methode = "smr", table_reference = "tr", plage_ages = c(55, 88), niveau = 0.95)
QUADRATIQUE <- list(methode = "wh_quadratique", plage_ages = c(55, 88), ordre_difference = 2, critere_lissage = "declare",
                    ponderation = "exposition", parametre_lissage = 100)
POISSON <- list(methode = "wh_poisson", plage_ages = c(55, 88), ordre_difference = 2, critere_lissage = "declare",
                niveau = 0.95, parametre_lissage = 100)
LAML <- list(methode = "wh_poisson", plage_ages = c(55, 88), ordre_difference = 2, critere_lissage = "laml", niveau = 0.95,
             intervalle_lissage = c(1, 1e8))
fermer <- function(methode, xr = c(86, 84), variante = list(variante_methode = "aucune"))
  c(list(methode = methode, niveau = 0.95, cle_sexe = c("H", "F"), cle_segment = character(0), age_raccordement = xr,
         age_fin_table = c(115, 115), provenance_age_fin_table = c("test", "test")),
    if (methode == "coale_kisker")
      list(age_terminal = c(105, 105), force_terminale = c(0.9, 0.7), provenance_force_terminale = c("test", "test"),
           decalage_debut_fenetre_pente = c(-8, -8), decalage_fin_fenetre_pente = c(1, 1))
    else list(age_min_ajustement = c(70, 70), age_max_ajustement = c(86, 86)),
    list(ages_sensibilite = c(60, 85), taux_techniques = c(0, 0.02), convention_paiement = "a_echoir",
         variantes_age_fin_table = c(110, 120)), variante)
DG <- fermer("denuit_goderniaux")
# Variante de méthode aux âges de la fermeture principale.
VARIANTE_K1 <- list(variante_methode = "kannisto_k1", variante_age_raccordement = c(86, 86),
                    variante_age_fin_table = c(115, 115), variante_age_min_ajustement = c(84, 84),
                    variante_age_max_ajustement = c(86, 86))
combiner <- function(voie, ..., structure = list(effet_structure = "aucune"))
  c(list(voie = voie, cle_segment = character(0), poids_hommes = 0.6, provenance_poids_hommes = "test"), list(...), structure)
LX <- combiner("combinaison_lx", age_depart = 55, effectif_depart = 1e5, arrondi = "aucun")
STRUCTURE <- list(effet_structure = "structure_declaree", structure_cle_segment = character(0), structure_age = c(60, 70),
                  structure_effectif_hommes = c(60, 40), structure_effectif_femmes = c(40, 60), structure_provenance = "test",
                  structure_taux = 0, structure_convention_paiement = "a_echoir")
REGROUPEE <- list(voie = "population_regroupee", niveau = 0.95, effet_structure = "aucune")

# Plan : étapes `...` après brut (posé si lissage y est), incertitude avant
# marge, puis `suite`.
plan_i <- function(..., incertitude = INC, suite = list(), segmentation = "sexe", transition = c("vivant", "deces"),
                   inventaires = NULL, graine = G, par_annee = FALSE) {
  e <- list(...)
  c(list(transition = list(depart = transition[1L], arrivee = transition[2L]), periode = PER, delai_declaration = 0),
    if (!is.null(inventaires)) list(inventaires = inventaires), list(segmentation = segmentation),
    if (!is.null(graine)) list(graine = graine),
    list(validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = character(0)),
         etapes = c(list(donnees = list(exclusions = character(0)),
                         exposition = c(list(convention = "plus_fine", par_annee = par_annee),
                                        if (!is.null(inventaires)) list(entree_entre_inventaires = "milieu"))),
                    if (!is.null(e$lissage)) list(brut = list(estimateurs = c("poisson", "binomial"), niveau = 0.95)),
                    e, if (!is.null(incertitude)) list(incertitude = incertitude), suite)))
}
construire <- function(d, plan, roles = ROLES) construire_table(d, roles, plan, tables_reference = tables_de(plan))
tables_de <- function(plan) if ("positionnement" %in% names(plan$etapes)) TR

# État de la construction juste avant l'étape incertitude, étapes exécutées une à
# une, et chaîne rejouée depuis cet état.
etat_avant <- function(d, plan, roles = ROLES) {
  en <- tablexp:::controler_entrees(d, roles, plan, NULL, tables_de(plan))
  etat <- c(list(donnees = d, roles = roles, plan = en$plan, entrees = en, ponderation_x = NULL), tablexp:::etat_vide())
  noms <- names(en$plan$etapes)
  Reduce(function(e, nom) tablexp:::executer_etape(nom, e), noms[seq_len(match("incertitude", noms) - 1L)], etat)
}
issue <- function(expr) tryCatch(expr, refus_tablexp = function(r) paste(r$module, r$motif))

# --- A. catalogues ----------------------------------------------------------------------

verifier("ETAPES (valeur écrite à la main) : incertitude au rang 8 de 14, après table_unique et avant marge ; module fermeture, calculer_incertitude, préalables donnees et exposition, aléatoire, table_construite NA ; deux paramètres double sans condition", {
  e <- tablexp:::ETAPES; k <- match("incertitude", e$etape); p <- tablexp:::PARAMETRES_ETAPES$incertitude
  tous(list(rang = identical(k, 8L) && nrow(e) == 14L && identical(e$etape[7:9], c("table_unique", "incertitude", "marge")),
            ligne = identical(c(e$module[k], e$fonction[k]), c("fermeture", "calculer_incertitude")) &&
              identical(e$prealable[[k]], c("donnees", "exposition")) && e$aleatoire[k] && is.na(e$table_construite[k]),
            parametres = identical(p$parametre, c("replications", "niveau")) && all(p$type == "double") &&
              all(is.na(p$recette)) && all(is.na(p$selon))))
})
verifier("MATRICE_RECETTES (valeur écrite à la main) : incertitude admise sous les lignes et les stocks, refusée sous les agrégats (incertitude_agregats)", {
  m <- tablexp:::MATRICE_RECETTES; m <- m[m$etape == "incertitude", ]
  identical(m$recette, c("lignes_dates_completes", "agregats", "stocks_successifs")) && all(is.na(m$estimateur)) &&
    identical(m$admis, c("oui", "non", "oui")) && identical(m$motif, c(NA, "incertitude_agregats", NA)) && all(is.na(m$role_requis))
})
completude <- function(a) {
  attendu <- c(paste("lissage methode", tablexp:::METHODES_LISSAGE), paste("lissage critere_lissage", tablexp:::CRITERES_LISSAGE),
               paste("positionnement methode", tablexp:::METHODES_POSITIONNEMENT),
               paste("fermeture methode", tablexp:::METHODES_FERMETURE), paste("table_unique voie", tablexp:::VOIES_TABLE_UNIQUE))
  lu <- paste(a$etape, a$parametre, a$valeur)
  !anyDuplicated(lu) && setequal(lu, attendu) && all(a$admis %in% c("oui", "non"))
}
verifier("ADMISSION_INCERTITUDE : complétude contre les catalogues de méthodes, de critères et de voies, quatorze lignes, toutes à oui ; témoins : ligne retirée, en double ou inconnue rejetée", {
  a <- tablexp:::ADMISSION_INCERTITUDE; autre <- a; autre$valeur[1L] <- "inconnue"
  completude(a) && nrow(a) == 14L && all(a$admis == "oui") && !completude(a[-9L, ]) && !completude(rbind(a, a[1L, ])) && !completude(autre)
})

# Classement de tous les paramètres des étapes de la chaîne (ADR 0028, point
# 3.2) : un paramètre ajouté fait échouer le test tant qu'il n'est pas classé.
CLASSES <- list(
  determine = c("lissage/methode", "lissage/plage_ages", "lissage/ordre_difference", "lissage/critere_lissage",
                "lissage/ponderation", "lissage/niveau", "lissage/parametre_lissage", "lissage/intervalle_lissage",
                "positionnement/methode", "positionnement/table_reference", "positionnement/plage_ages",
                "positionnement/niveau", "fermeture/methode", "fermeture/cle_sexe", "fermeture/cle_segment",
                "fermeture/age_raccordement", "fermeture/age_fin_table", "fermeture/age_min_ajustement",
                "fermeture/age_max_ajustement", "fermeture/age_terminal", "fermeture/force_terminale",
                "fermeture/decalage_debut_fenetre_pente", "fermeture/decalage_fin_fenetre_pente", "table_unique/voie",
                "table_unique/cle_segment", "table_unique/poids_hommes", "table_unique/age_depart",
                "table_unique/effectif_depart", "table_unique/arrondi"),
  neutralisee = c("brut/estimateurs", "fermeture/variantes_age_fin_table", "fermeture/variante_methode",
                  paste0("fermeture/variante_", c("age_raccordement", "age_fin_table", "age_min_ajustement", "age_max_ajustement",
                                                  "age_terminal", "force_terminale", "decalage_debut_fenetre_pente",
                                                  "decalage_fin_fenetre_pente")),
                  "table_unique/effet_structure",
                  paste0("table_unique/structure_", c("cle_segment", "age", "effectif_hommes", "effectif_femmes", "provenance",
                                                      "taux", "convention_paiement")),
                  "table_unique/niveau"),
  jetee = c("brut/niveau", "fermeture/niveau", "fermeture/provenance_age_fin_table", "fermeture/provenance_force_terminale",
            "fermeture/ages_sensibilite", "fermeture/taux_techniques", "fermeture/convention_paiement",
            "table_unique/provenance_poids_hommes"))
verifier("plan de réplication, classement (valeur écrite à la main) : chaque paramètre des cinq étapes de la chaîne est classé une fois ; les neutralisés, et eux seuls, sont retirés ou changés par plan_replication()", {
  pe <- tablexp:::PARAMETRES_ETAPES[c("brut", "lissage", "positionnement", "fermeture", "table_unique")]
  tout <- unlist(lapply(names(pe), function(e) paste(e, pe[[e]]$parametre, sep = "/")))
  # Plan fictif qui porte tous les paramètres, à une valeur qu'aucune règle ne lit.
  fictif <- list(etapes = lapply(pe, function(p) stats::setNames(as.list(rep("x", nrow(p))), p$parametre)))
  fictif$etapes$lissage$methode <- "wh_quadratique"
  r <- tablexp:::plan_replication(fictif)$etapes
  touche <- unlist(lapply(names(pe), function(e) {
    q <- pe[[e]]$parametre
    q <- q[!vapply(q, function(k) identical(r[[e]][[k]], fictif$etapes[[e]][[k]]), NA)]
    if (length(q)) paste(e, q, sep = "/")
  }))
  # niveau de table_unique : retiré avec l'étape, sous la population regroupée.
  tous(list(classes = !anyDuplicated(unlist(CLASSES)) && setequal(unlist(CLASSES), tout),
            touches = setequal(touche, setdiff(CLASSES$neutralisee, "table_unique/niveau")),
            neutres = identical(r$fermeture$variante_methode, tablexp:::VARIANTE_METHODE_AUCUNE) &&
              identical(r$fermeture$variantes_age_fin_table, numeric(0)) &&
              identical(r$table_unique$effet_structure, tablexp:::EFFETS_STRUCTURE[["aucune"]])))
})
verifier("plan de réplication (valeur écrite à la main) : étapes gardées ; brut seulement sous lissage, au seul estimateur que lit la méthode ; table_unique omise sous la population regroupée ; aucune étape après la chaîne ; plan admis par valider_plan() sans la graine", {
  pr <- function(p) tablexp:::plan_replication(p)
  marge <- list(marge = list(echelle = "qx"), homogeneite = list(), validation = list())
  a <- pr(plan_i(lissage = QUADRATIQUE, fermeture = fermer("coale_kisker", c(86, 86), VARIANTE_K1),
                 table_unique = combiner("combinaison_qx", structure = STRUCTURE), suite = marge))
  b <- pr(plan_i(positionnement = SMR, suite = marge)); b$etapes$brut <- NULL
  p <- plan_i(positionnement = SMR); p$etapes <- append(p$etapes, list(brut = list(estimateurs = "poisson", niveau = 0.95)), 2L)
  c_ <- pr(plan_i(lissage = LAML, table_unique = REGROUPEE, segmentation = character(0)))
  sans_graine <- a; sans_graine$graine <- NULL
  base <- c("donnees", "exposition")
  tous(list(etapes = identical(names(a$etapes), c(base, "brut", "lissage", "fermeture", "table_unique")) &&
              identical(names(b$etapes), c(base, "positionnement")) && identical(names(pr(p)$etapes), c(base, "positionnement")) &&
              identical(names(c_$etapes), c(base, "brut", "lissage")),
            estimateurs = identical(a$etapes$brut$estimateurs, "binomial") && identical(c_$etapes$brut$estimateurs, "poisson"),
            admis = is.null(refus_de(valider_plan(sans_graine)))))
})

# --- B. refus au plan --------------------------------------------------------------------

FICHE <- construire(JEU, plan_i(positionnement = SMR, incertitude = NULL, graine = NULL))$fiche
# Refus de construire_table() si rejouer_fiche(), sur la fiche au plan remplacé, rend le même ; NULL sinon.
refus_double <- function(plan, d = JEU, roles = ROLES, tables = TR) {
  f <- FICHE; f$plan <- plan; f$roles <- roles
  a <- refus_de(construire_table(d, roles, plan, tables_reference = tables))
  b <- refus_de(rejouer_fiche(d, f, tables_reference = tables))
  if (is.null(a) || !identical(a[c("module", "motif", "message", "details")], b[c("module", "motif", "message", "details")])) NULL else a
}
avec <- function(replications, niveau) plan_i(positionnement = SMR, incertitude = list(replications = replications, niveau = niveau))
MSG_REPLICATIONS <- "Le nombre de réplications (replications) doit être un nombre double unique, sans attribut, entier, de 200 à 100 000."
MSG_NIVEAU <- "Le niveau des intervalles doit être un nombre double unique, fini, strictement compris entre 0 et 1."
verifier("incertitude_sans_table_finale (texte d'actuary) : sans étape productrice ; construction et rejeu", {
  r <- refus_double(plan_i())
  est(r, "construire_table", "incertitude_sans_table_finale") &&
    identical(conditionMessage(r), paste("L'étape incertitude rejoue la construction de la table finale : une étape qui produit la table",
                                         "construite (lissage ou positionnement) doit figurer au plan, avant elle."))
})
verifier("incertitude_replications_invalides (texte d'actuary) : 199, 100001, 200,5, NA, infini, deux valeurs, integer, nom, texte, NULL ; construction et rejeu pour 199", {
  r <- list(refus_double(avec(199, 0.9)))
  v <- lapply(list(100001, 200.5, NA_real_, Inf, c(200, 300), 400L, c(a = 400), "400", NULL), function(b)
    refus_de(tablexp:::controler_parametres_incertitude(b, 0.9)))
  all(vapply(c(r, v), function(x) est(x, "fermeture", "incertitude_replications_invalides") &&
               identical(conditionMessage(x), MSG_REPLICATIONS), NA))
})
verifier("incertitude_niveau_invalide (texte d'actuary) : 0, 1, 1 - 2^-53, NA, deux valeurs, nom ; construction et rejeu pour 0 et 1", {
  r <- lapply(list(0, 1), function(n) refus_double(avec(400, n)))
  v <- lapply(list(1 - 2^-53, NA_real_, c(0.9, 0.95), c(a = 0.9), 1L), function(n)
    refus_de(tablexp:::controler_parametres_incertitude(400, n)))
  all(vapply(c(r, v), function(x) est(x, "fermeture", "incertitude_niveau_invalide") && identical(conditionMessage(x), MSG_NIVEAU), NA))
})
verifier("incertitude_replications_insuffisantes (texte d'actuary, bornes écrites à la main) : 399 et 400 à 0,95, 1 999 et 2 000 à 0,99, 200 à 0,90 et 201 à 0,901 ; le minimum cité est admis et le nombre qui le précède refusé ; construction et rejeu", {
  ctl <- function(b, n) refus_de(tablexp:::controler_parametres_incertitude(b, n))
  r <- refus_double(avec(399, 0.95))
  texte <- identical(conditionMessage(r), paste("Au niveau 0,95, 399 réplications laissent moins de 10 réplications au-delà de chaque borne : en",
                                                "déclarer au moins 400."))
  niveaux <- c(0.901, 0.925, 0.95, 0.975, 0.98, 0.99, 0.995, 0.999, 0.9998)
  juste <- vapply(niveaux, function(n) {
    m <- ctl(200, n)$details$minimum
    is.null(ctl(m, n)) && est(ctl(m - 1, n), "fermeture", "incertitude_replications_insuffisantes")
  }, NA)
  tous(list(refus = est(r, "fermeture", "incertitude_replications_insuffisantes"), texte = texte, minimum = all(juste),
            details = identical(r$details, list(replications = 399, niveau = 0.95, minimum = 400)),
            bornes = is.null(ctl(400, 0.95)) && is.null(ctl(2000, 0.99)) && is.null(ctl(200, 0.9)) &&
              identical(ctl(1999, 0.99)$details$minimum, 2000) && identical(ctl(200, 0.901)$details$minimum, 203),
            petit_niveau = is.null(ctl(200, 1e-6)), maximum = is.null(ctl(1e5, 0.9998))))
})
verifier("incertitude_replications_insuffisantes, minimum au-delà de 100 000 (texte d'actuary) : 0,9999 à 300 et à 100 000 réplications, 1 - 2^-52 ; même motif, mêmes détails, aucun nombre de réplications conseillé ; 0,9998 à 100 000 admis ; construction et rejeu", {
  ctl <- function(b, n) refus_de(tablexp:::controler_parametres_incertitude(b, n))
  exact <- function(r, b, n, minimum) est(r, "fermeture", "incertitude_replications_insuffisantes") &&
    identical(conditionMessage(r), paste("Le niveau déclaré demande plus de 100 000 réplications, maximum admis, pour en laisser 10 au-delà de",
                                         "chaque borne : déclarer un niveau d'au plus 0,9998.")) &&
    identical(names(r$details), c("replications", "niveau", "minimum")) && identical(r$details[1:2], list(replications = b, niveau = n)) &&
    isTRUE(proche(r$details$minimum, minimum, 1e-9, 0))
  tous(list(trois_cents = exact(refus_double(avec(300, 0.9999)), 300, 0.9999, 2e5), maximum = exact(ctl(1e5, 0.9999), 1e5, 0.9999, 2e5),
            extreme = exact(ctl(1e5, 1 - 2^-52), 1e5, 1 - 2^-52, 20 * 2^52), admis = is.null(ctl(1e5, 0.9998)),
            au_dessous = grepl("en déclarer au moins 100000.", conditionMessage(ctl(300, 0.9998)), fixed = TRUE)))
})
verifier("incertitude_par_annee (texte d'actuary) : positionnement par SMR sous par_annee = TRUE, plan admis sans l'étape ; construction et rejeu", {
  r <- refus_double(plan_i(positionnement = SMR, par_annee = TRUE))
  est(r, "construire_table", "incertitude_par_annee") &&
    identical(conditionMessage(r), paste("L'étape incertitude n'est pas mise en œuvre sous une exposition découpée par année. Avec une table de",
                                         "référence sans axe d'année, le positionnement par SMR rend la même table sous par_annee = FALSE.")) &&
    is.null(refus_de(valider_plan(plan_i(positionnement = SMR, par_annee = TRUE, incertitude = NULL, graine = NULL))))
})
verifier("incertitude_agregats (texte d'actuary) : recette agrégats, après une table positionnée ; construction et rejeu", {
  g <- data.frame(a = 55:88, s = "H", d = 10, e = 100)
  p <- plan_i(positionnement = SMR); p$etapes$exposition$convention <- "dernier_anniversaire"
  r <- refus_double(p, g, c(age = "a", sexe = "s", evenements = "d", exposition_centrale = "e"))
  est(r, "donnees", "incertitude_agregats") &&
    identical(conditionMessage(r), paste("Sous la recette « agregats », l'étape « incertitude » n'est pas admise ; la construction est refusée.",
                                         "Des agrégats ne portent aucune tête à tirer."))
})
verifier("graine requise par l'étape (règle existante) : graine_manquante", {
  est(refus_de(valider_plan(plan_i(positionnement = SMR, graine = NULL))), "construire_table", "graine_manquante")
})
verifier("incertitude_methode_non_admise (texte d'actuary), par injection de la constante : chacune des quatorze lignes mise à non refuse le plan qui l'emploie, par valider_plan(), et lui seul ; valeur sans ligne : erreur de programmation", {
  a <- tablexp:::ADMISSION_INCERTITUDE
  plans <- list(plan_i(lissage = QUADRATIQUE), plan_i(lissage = POISSON), plan_i(lissage = QUADRATIQUE), plan_i(lissage = LAML),
                plan_i(positionnement = SMR), plan_i(positionnement = modifyList(SMR, list(methode = "brass"))),
                plan_i(positionnement = modifyList(SMR, list(methode = "glm_reference"))))
  for (m in a$valeur[8:11]) plans <- c(plans, list(plan_i(lissage = QUADRATIQUE, fermeture = fermer(m))))
  plans <- c(plans, list(plan_i(lissage = QUADRATIQUE, table_unique = combiner("combinaison_qx")),
                         plan_i(lissage = QUADRATIQUE, table_unique = LX),
                         plan_i(lissage = QUADRATIQUE, table_unique = REGROUPEE, segmentation = character(0))))
  injecter <- function(valeur, expr) {
    unlockBinding("ADMISSION_INCERTITUDE", NS); assign("ADMISSION_INCERTITUDE", valeur, envir = NS)
    on.exit({ assign("ADMISSION_INCERTITUDE", a, envir = NS); lockBinding("ADMISSION_INCERTITUDE", NS) })
    force(expr)
  }
  refuse <- vapply(1:14, function(i) {
    n <- a; n$admis[i] <- "non"
    r <- injecter(n, refus_de(valider_plan(plans[[i]])))
    est(r, "fermeture", "incertitude_methode_non_admise") && is.null(refus_de(valider_plan(plans[[i]]))) &&
      identical(conditionMessage(r), sprintf("La méthode « %s » de l'étape « %s » n'est pas admise sous l'étape incertitude.", a$valeur[i], a$etape[i])) &&
      identical(r$details, list(etape = a$etape[i], parametre = a$parametre[i], valeur = a$valeur[i]))
  }, NA)
  autres <- vapply(1:14, function(i) { n <- a; n$admis[i] <- "non"; is.null(refus_de(tablexp:::controler_admission_incertitude(plans[[if (i == 5L) 1L else 5L]]$etapes, n))) }, NA)
  tous(list(refus = all(refuse), autres = all(autres),
            absente = programmation(erreur_de(tablexp:::controler_admission_incertitude(plans[[1L]]$etapes, a[-1L, ]))),
            double = programmation(erreur_de(tablexp:::controler_admission_incertitude(plans[[1L]]$etapes, rbind(a, a[1L, ]))))))
})

# --- C. formules d'un âge, règle des réplications refusées (formules recalculées dans le test) -----

intervalle <- function(q, niveau) tablexp:::intervalle_replications(q, niveau)
# Bornes, puis erreurs, recalculées ; ln : FALSE sans les deux erreurs de ln m_x.
recalcul <- function(q, niveau, ln = TRUE) {
  u <- length(q); a <- 1 - niveau; p <- c(a / 2, 1 - a / 2); de <- sqrt(p * (1 - p) / u)
  qu <- function(p) stats::quantile(q, p, type = 7, names = FALSE)
  emc <- function(v) { m <- v - mean(v); stats::sd(v) * sqrt((mean(m^4) / mean(m^2)^2 - 1) / (4 * u)) }
  c(qu(p), (qu(p + de) - qu(p - de)) / 2, stats::sd(q), emc(q), if (ln) { l <- log(-log(1 - q)); c(stats::sd(l), emc(l)) })
}
verifier("intervalle_replications() : bornes égales à quantile(type = 7), erreurs types et erreurs Monte-Carlo recalculées, à 1e-12 en relatif, pour 200 et 377 valeurs, aux niveaux 0,5, 0,9 et 0,95", {
  ok <- unlist(lapply(c(200L, 377L), function(u) lapply(c(0.5, 0.9, 0.95), function(n) {
    q <- sous("poids", stats::rbeta(u, 3, 40))
    r <- intervalle(q, n)
    identical(r$etat, "produite") && isTRUE(proche(r$valeurs, recalcul(q, n), rel = 1e-12, abs = 0))
  })))
  all(ok)
})
verifier("intervalle_replications(), cas dégénérés (valeurs écrites à la main) : q = 1 partout, q = 0 partout, étendue relative au plus 1e-12 -> sans_dispersion, bornes = quantiles, six erreurs à 0 ; étendue relative de 1e-11 -> produite ; q = 1 ou q = 0 dans une partie des réplications -> ln_intensite_infinie, erreurs de ln m_x NA, le reste fini ; deux valeurs équiprobables (b2 = 1, à l'arrondi près au-dessous de 1 pour 0,206 et 0,177) -> erreur Monte-Carlo de q_x nulle", {
  x <- sous("poids", stats::runif(200L, 0.1, 0.2))
  un <- replace(x, 1:30, 1); zero <- replace(x, 1:30, 0)
  partiel <- function(q) {
    r <- intervalle(q, 0.9)
    identical(r$etat, "ln_intensite_infinie") && identical(is.na(r$valeurs), rep(c(FALSE, TRUE), c(6L, 2L))) &&
      isTRUE(proche(r$valeurs[1:6], recalcul(q, 0.9, ln = FALSE), rel = 1e-12, abs = 0))
  }
  fixe <- function(v) list(valeurs = c(v, v, rep(0, 6L)), etat = "sans_dispersion")
  serre <- function(e) intervalle(rep(c(0.3, 0.3 * (1 + e)), 100L), 0.9)$etat
  deux <- intervalle(rep(c(0.206, 0.177), 200L), 0.95)$valeurs
  e2 <- (rep(c(0.206, 0.177), 200L) - mean(rep(c(0.206, 0.177), 200L)))^2
  tous(list(un = identical(intervalle(rep(1, 200L), 0.9), fixe(1)), zero = identical(intervalle(rep(0, 200L), 0.9), fixe(0)),
            serre = identical(c(serre(5e-13), serre(1e-11)), c("sans_dispersion", "produite")),
            partiel_un = partiel(un) && intervalle(un, 0.9)$valeurs[2L] == 1,
            partiel_zero = partiel(zero) && intervalle(zero, 0.9)$valeurs[1L] == 0,
            deux = mean(e2^2) / mean(e2)^2 < 1 && all(is.finite(deux)) && deux[6L] == 0))
})
verifier("bilan_replications() (valeurs calculées à la main) : 400 réplications, 100 refusées, niveau 0,95 : part 0,25, erreur Monte-Carlo, borne de Clopper-Pearson recalculée par la loi binomiale, masse de 0,7125 à 0,9625 ; 101 ou toutes refusées : part, erreur et borne rendues (borne 1 si toutes), masses NA ; refus admis au plus B %/% 4", {
  b <- function(B, k) tablexp:::bilan_replications(B, k, 0.95)
  r <- b(400L, 100L)
  tous(list(entiers = identical(as.list(r[1:4]), list(demandees = 400L, utiles = 300L, refusees = 100L, refusees_admises = 100L)),
            part = identical(r$part_refusee, 0.25) && isTRUE(proche(r$emc_part_refusee, sqrt(0.25 * 0.75 / 400), 1e-14, 0)),
            borne = isTRUE(proche(stats::pbinom(100, 400, r$borne_sup_part_refusee), 0.05, 1e-9, 0)),
            masse = isTRUE(proche(c(r$masse_min, r$masse_max), c(0.7125, 0.9625), 1e-14, 0)),
            au_dela = identical(b(400L, 101L)$part_refusee, 101 / 400) && isTRUE(proche(b(400L, 101L)$emc_part_refusee, sqrt(101 * 299 / 400^3), 1e-14, 0)) &&
              isTRUE(proche(stats::pbinom(101, 400, b(400L, 101L)$borne_sup_part_refusee), 0.05, 1e-9, 0)) &&
              identical(unlist(b(400L, 101L)[c("masse_min", "masse_max")], use.names = FALSE), c(NA_real_, NA_real_)),
            toutes = identical(unlist(b(400L, 400L)[c("part_refusee", "emc_part_refusee", "borne_sup_part_refusee", "masse_min", "masse_max")],
                                      use.names = FALSE), c(1, 0, 1, NA, NA)),
            admises = identical(vapply(c(200L, 203L, 401L), function(B) b(B, 0L)$refusees_admises, 0L), c(50L, 50L, 100L))))
})

# --- D. fonction d'étape sur une chaîne de substitution ---------------------------------------

# Table avant marge à deux tables et trois âges ; q_x d'une réplication : ceux de
# la table multipliés par une fonction des poids reçus ; dernier âge à q = 1.
T0 <- list(cles = c("transition", "sexe"),
           valeurs = data.frame(transition = "vivant_decede", sexe = rep(c("F", "H"), each = 3L), age = rep(60:62, 2L),
                                qx = c(0.01, 0.02, 1, 0.03, 0.04, 1), intensite = 0, etat = rep(c("estimee", "estimee", "fin_de_table"), 2L),
                                stringsAsFactors = FALSE))
QUELQUES <- 7L
substitut <- function(refusees = integer(0), motif = function(b) c("lissage", "motif_a"), rendre = identity) {
  b <- 0L; poids <- list(); q <- NULL
  f <- function(w) {
    b <<- b + 1L; poids[[b]] <<- w
    if (b %in% refusees) { m <- motif(b); tablexp:::refuser(m[1L], m[2L], "refus de substitution") }
    r <- T0; r$valeurs$qx <- pmin(1, T0$valeurs$qx * (0.5 + w[1L] / 4 + w[2L] / 9))
    q <<- cbind(q, r$valeurs$qx)
    rendre(r)
  }
  list(f = f, poids = function() poids, q = function() q)
}
etape <- function(s, B = 400, niveau = 0.95, unite = "tete", n = QUELQUES, critere = NULL, segments = NULL, graine = G, ...)
  tablexp:::calculer_incertitude(T0, B, niveau, graine, unite, list(unites = n, plusieurs_observations = 3L), critere, segments, s$f, ...)
verifier("calculer_incertitude(), chaîne de substitution, 400 réplications au niveau 0,95, de part et d'autre du seuil (valeurs écrites à la main) : 0 refus, bornes sans avertissement ; 1 et 100, bornes et incertitude_replications_refusees ; 101 et 400, aucune borne, état non_produite, incertitude_sans_bornes ; valeurs calculées sur les seules réplications utiles", {
  cas <- function(k) {
    s <- substitut(refusees = if (k) seq(400L, by = -1L, length.out = k)); r <- etape(s)
    v <- r$resultat$valeurs; m <- as.matrix(v[COLONNES]); code <- r$avertissements$code
    bornes <- k <= 100L
    attendu <- if (bornes) t(apply(s$q(), 1L, function(q) intervalle(q, 0.95)$valeurs)) else matrix(NA_real_, 6L, 8L)
    identical(unname(m), attendu) && length(s$poids()) == 400L &&
      identical(v$etat_incertitude, if (bornes) rep(c("produite", "produite", "ln_intensite_infinie"), 2L) else rep("non_produite", 6L)) &&
      identical(code, if (!k) character(0) else if (bornes) "incertitude_replications_refusees" else "incertitude_sans_bornes") &&
      identical(r$avertissements$nombre, if (k) k else integer(0)) &&
      identical(r$resultat$refus, data.frame(module = rep("lissage", k > 0L), motif = rep("motif_a", k > 0L), nombre = if (k) k else integer(0),
                                             stringsAsFactors = FALSE)) &&
      identical(r$resultat$replications$refusees, k) && identical(is.na(r$diagnostics$ages_estimation_hors_bornes), !bornes) &&
      identical(v[c("transition", "sexe", "age", "etat", "qx")], T0$valeurs[c("transition", "sexe", "age", "etat", "qx")])
  }
  k <- c(0L, 1L, 100L, 101L, 400L)
  tous(stats::setNames(lapply(k, cas), k))
})
verifier("avertissements de refus (textes d'actuary) : motifs par module et motif, triés, avec leur nombre ; masse et niveau en pour cent ; refus triés de même dans resultat$refus", {
  motifs <- list(c("fermeture", "motif_z"), c("lissage", "motif_b"), c("lissage", "motif_a"))
  a <- etape(substitut(refusees = 1:7, motif = function(b) motifs[[1L + b %% 3L]]))
  b <- etape(substitut(refusees = 1:120, motif = function(b) motifs[[1L + b %% 3L]]))
  tous(list(refus = identical(a$resultat$refus, data.frame(module = c("fermeture", "lissage", "lissage"), motif = c("motif_z", "motif_a", "motif_b"),
                                                           nombre = c(2L, 2L, 3L), stringsAsFactors = FALSE)),
            bornes = identical(a$avertissements$message, paste(
              "7 réplication(s) sur 400 refusée(s) par la construction (fermeture/motif_z : 2 ; lissage/motif_a : 2 ; lissage/motif_b : 3) : les",
              "intervalles décrivent les seules réplications acceptées. Entre 93,3 % et 95,1 % de la loi bootstrap est dans l'intervalle, au lieu de 95 %.")),
            sans = identical(b$avertissements$message, paste(
              "120 réplication(s) sur 400 refusée(s) (fermeture/motif_z : 40 ; lissage/motif_a : 40 ; lissage/motif_b : 40), plus d'un quart : aucun",
              "intervalle n'est rendu. La table n'est pas modifiée, mais le même plan échouerait souvent sur un portefeuille semblable. Revoir la",
              "plage d'âges, la méthode ou le paramètre de lissage."))))
})
verifier("incertitude_unite_contrat et incertitude_peu_evenements (textes d'actuary) : le premier sous l'unité contrat seulement, dénombré par les contrats tirés ; le second pour les tables lissées à moins de 600 événements (599, non 600), toutes nommées et dénombrées (deux segments) ; sa fin dépend du critère de lissage (laml, declare)", {
  seg <- data.frame(sexe = c("F", "H"), evenements = c(599L, 600L), stringsAsFactors = FALSE)
  r <- etape(substitut(), unite = "contrat", critere = "laml", segments = seg)
  d <- etape(substitut(), critere = "declare", segments = seg)$avertissements
  sans <- etape(substitut(), segments = seg[2L, ]); unique_ <- etape(substitut(), segments = data.frame(evenements = 12L))
  deux <- etape(substitut(), critere = "laml", segments = data.frame(sexe = c("F", "H"), evenements = c(54L, 111L), stringsAsFactors = FALSE))$avertissements
  tous(list(codes = identical(r$avertissements$code, c("incertitude_unite_contrat", "incertitude_peu_evenements")) &&
              identical(r$avertissements$nombre, c(7L, 1L)) && identical(unique(r$avertissements$etape), "incertitude"),
            contrat = identical(r$avertissements$message[1L], paste(
              "Aucun identifiant de tête déclaré : les contrats sont tirés comme s'ils étaient indépendants. Si une même personne a plusieurs",
              "contrats, les intervalles sont en général trop étroits.")),
            peu = identical(r$avertissements$message[2L], paste(
              "Table(s) lissée(s) sur moins de 600 événements : sexe = « F » (599). Constat de simulation : aux âges où les événements sont",
              "rares, l'intervalle contient la loi vraie moins souvent que son niveau.")),
            declare = identical(d$code, "incertitude_peu_evenements") && identical(d$nombre, 1L) && identical(d$message, paste(
              "Table(s) lissée(s) sur moins de 600 événements : sexe = « F » (599). Sous ce réglage du lissage, la couverture de l'intervalle",
              "n'a été mesurée sur aucun scénario de moins de 600 événements en moyenne.")),
            deux = identical(deux$code, "incertitude_peu_evenements") && identical(deux$nombre, 2L) && identical(deux$message, paste(
              "Table(s) lissée(s) sur moins de 600 événements : sexe = « F » (54) ; sexe = « H » (111). Constat de simulation : aux âges où",
              "les événements sont rares, l'intervalle contient la loi vraie moins souvent que son niveau.")),
            aucun = nrow(sans$avertissements) == 0L,
            unique = grepl("unique (sans segmentation) (12)", unique_$avertissements$message, fixed = TRUE)))
})
verifier("sans intervalle rendu (textes d'actuary) : incertitude_unite_contrat garde son code et son nombre, sans parler d'intervalles ; incertitude_peu_evenements n'est pas émis ; au seuil, les deux avertissements ordinaires", {
  seg <- data.frame(sexe = "F", evenements = 599L, stringsAsFactors = FALSE)
  a <- etape(substitut(refusees = 1:101), unite = "contrat", segments = seg)$avertissements
  b <- etape(substitut(refusees = 1:100), unite = "contrat", segments = seg)$avertissements
  tous(list(codes = identical(a$code, c("incertitude_unite_contrat", "incertitude_sans_bornes")) && identical(a$nombre, c(7L, 101L)),
            texte = identical(a$message[1L], paste("Aucun identifiant de tête déclaré : les contrats sont tirés comme s'ils étaient indépendants.",
                                                   "La part des réplications refusées est mesurée sous cette hypothèse.")),
            seuil = identical(b$code, c("incertitude_unite_contrat", "incertitude_replications_refusees", "incertitude_peu_evenements")) &&
              endsWith(b$message[1L], "les intervalles sont en général trop étroits.")))
})
verifier("poids tirés (recalculés dans le test) : tabulate(sample.int(n, n, TRUE), n) sous un seul sous_graine(), un appel de la chaîne par réplication ; mêmes 200 premières réplications à 200 et à 260 (préfixe stable), aussi si la chaîne ouvre elle-même un sous_graine() ; autre graine, autres poids", {
  n <- QUELQUES
  attendu <- tablexp:::sous_graine(G, lapply(1:260, function(b) tabulate(sample.int(n, n, replace = TRUE), n)))
  tirer <- function(B, graine = G, rendre = identity) { s <- substitut(rendre = rendre); etape(s, B, 0.9, graine = graine); s$poids() }
  tous(list(poids = identical(tirer(260), attendu), prefixe = identical(tirer(200), attendu[1:200]),
            chaine = identical(tirer(200, rendre = function(r) { tablexp:::sous_graine(1L, stats::runif(3L)); r }), attendu[1:200]),
            graine = !identical(tirer(200, graine = GRAINES_INCERTITUDE[["appelant"]]), attendu[1:200])))
})
verifier("état du générateur de l'appelant restauré, après une étape menée à terme et après une étape arrêtée (identité exacte)", {
  avant <- if (exists(".Random.seed", globalenv())) get(".Random.seed", globalenv())
  on.exit(if (is.null(avant)) rm(".Random.seed", envir = globalenv()) else assign(".Random.seed", avant, envir = globalenv()))
  set.seed(GRAINES_INCERTITUDE[["appelant"]]); e <- get(".Random.seed", globalenv())
  etape(substitut()); un <- identical(get(".Random.seed", globalenv()), e)
  erreur_de(etape(substitut(rendre = function(r) stop("arrêt"))))
  un && identical(get(".Random.seed", globalenv()), e)
})
verifier("seule une condition refus_tablexp compte : erreur ordinaire à la troisième réplication -> erreur qui cite son rang et son message d'origine, sans rien y ajouter ; table aux âges, aux clés ou au nombre de lignes différents -> erreur de programmation qui cite son rang ; jamais un refus", {
  au_rang <- function(k, g) { b <- 0L; function(r) { b <<- b + 1L; if (b == k) g(r) else r } }
  err <- function(g) erreur_de(etape(substitut(rendre = au_rang(3L, g))))
  cite <- function(e, quoi) programmation(e) && grepl(quoi, conditionMessage(e), fixed = TRUE) &&
    startsWith(conditionMessage(e), "calculer_incertitude()") && grepl(" 3 : ", conditionMessage(e), fixed = TRUE)
  change <- function(colonne, v) function(r) { r$valeurs[[colonne]][1L] <- v; r }
  o <- err(function(r) stop("panne"))
  tous(list(ordinaire = !inherits(o, "refus_tablexp") && startsWith(conditionMessage(o), "calculer_incertitude()") && endsWith(conditionMessage(o), " 3 : panne"), ages = cite(err(change("age", 59L)), "marge"),
            cles = cite(err(change("sexe", "H")), "marge"), lignes = cite(err(function(r) { r$valeurs <- r$valeurs[-6L, ]; r }), "marge")))
})
verifier("incertitude_unites_insuffisantes (texte d'actuary) : une unité refusée avant tout appel de la chaîne, deux admises", {
  s <- substitut(); r <- refus_de(etape(s, n = 1L))
  est(r, "fermeture", "incertitude_unites_insuffisantes") && !length(s$poids()) &&
    identical(conditionMessage(r), paste("Moins de deux têtes (ou contrats) contribuent à la table d'exposition : aucun rééchantillonnage",
                                         "possible.")) && is.list(etape(substitut(), n = 2L))
})
# Textes restitués, écrits à la main. Statut des bornes : au niveau `niveau`, écrit « 0,95 ».
STATUT_BORNES <- function(niveau) paste0(
  "Intervalle percentile du bootstrap par têtes (contrats à défaut), niveau nominal ", niveau, " : quantiles de type 7 des q_x des réplications utiles. ",
  "Statut asymptotique quand le nombre de têtes croît, à méthode, plage et paramètre de lissage fixés ; calculé par simulation, erreur Monte-Carlo ",
  "restituée à part. Aucune couverture n'est garantie. Intervalle âge par âge, non simultané : il ne se combine pas en intervalle d'une espérance de ",
  "vie ou d'une rente. Il porte sur la table avant marge, conditionnellement à l'acceptation du plan, aux exclusions et aux contrôles des données. ",
  "Il suppose les têtes indépendantes et la censure non informative. Il ne couvre pas : le biais de lissage, qui ne diminue pas avec l'exposition ",
  "sous wh_quadratique ; l'écart de forme du positionnement ; l'erreur de la table de référence ; le choix de la loi de fermeture, de ses âges et de ",
  "ses paramètres déclarés ; l'évolution future des taux. Aux âges extrapolés, un intervalle étroit reflète la contrainte de la loi, non la connaissance des grands âges.")
STATUT_LAML <- paste0(" Paramètre de lissage rechoisi à chaque réplication ; aucun résultat asymptotique n'est invoqué, seul un constat de simulation ",
                      "l'appuie.")
AUTRES_STATUTS <- c(
  erreurs_types = paste0("écart type (diviseur U - 1, U réplications utiles) de q_x et de ln m_x, m_x = -ln(1 - q_x), entre réplications utiles : même ",
                         "statut que les bornes ; NA pour ln m_x si un q_x utile vaut 0 ou 1"),
  emc_bornes = paste0("erreur Monte-Carlo, due au nombre de réplications, d'une borne Q(p) : [Q(p + d) - Q(p - d)] / 2, d = racine de p (1 - p) / U ; ",
                      "asymptotique quand U croît ; distincte de l'erreur d'estimation"),
  emc_erreurs_types = paste0("erreur Monte-Carlo d'une erreur type s : s fois la racine de (b2 - 1) / (4 U), b2 = m4 / m2^2 ; asymptotique quand U ",
                             "croît"),
  part_refusee = paste0("part f = k / B des réplications refusées, constat de simulation ; son erreur Monte-Carlo, racine de f (1 - f) / B, est ",
                        "asymptotique quand B croît"),
  borne_sup_part_refusee = "borne supérieure unilatérale à 95 % de la part refusée (Clopper-Pearson) : exacte sous la loi binomiale",
  masse = paste0("part de la loi bootstrap, réplications refusées comprises, contenue dans l'intervalle : de niveau (1 - f) à niveau (1 - f) + f. ",
                 "Encadrement tiré de P(I) = P(I | acceptée) (1 - f) + P(I et refusée), où P(I | acceptée) est prise égale au niveau : à l'erreur ",
                 "Monte-Carlo des bornes près, et hors des âges où des q_x se répètent (elle vaut 1 à un âge sans dispersion) ; f y est estimée ; NA ",
                 "sans intervalle"),
  portee = paste0("« aucun intervalle » ou « sans intervalle », dans les statuts des autres étapes et dans table/sorties, ne vise que les grandeurs ",
                  "que ces étapes calculent ; les intervalles de la présente étape portent sur les q_x de la table avant marge, table unique construite par l'outil comprise, ",
                  "et non sur les q_x modifiés par une marge"),
  etat_incertitude = paste0("produite : bornes et erreurs calculées ; sans_dispersion : aucune dispersion entre réplications (étendue relative au plus ",
                            "1e-12), valeur fixée par le plan, par la table de référence ou par l'arrondi déclaré, erreurs à 0, ce qui n'est pas une ",
                            "certitude sur le taux réel à cet âge ; ln_intensite_infinie : un q_x utile vaut 0 ou 1, erreurs de ln m_x à NA ; ",
                            "non_produite : plus d'un quart des réplications refusées, aucune borne ni erreur"))
statuts_attendus <- function(bornes) data.frame(grandeur = c("bornes", names(AUTRES_STATUTS)), statut = c(bornes, unname(AUTRES_STATUTS)),
                                                stringsAsFactors = FALSE)
REGLE_REFUS <- paste0("B réplications demandées, k refusées par la construction (condition de refus levée par la chaîne ; aucun tirage de remplacement) : ",
                      "si 4 k <= B, bornes et erreurs types sur les B - k réplications utiles ; si 4 k > B, aucune, à aucun âge. Comparaison sur ",
                      "entiers, pour la table entière ; le niveau n'entre pas dans le seuil.")
verifier("ages_estimation_hors_bornes, tolérance (valeurs écrites à la main) : q_x des réplications tous décalés, en relatif, de 1e-13 vers le haut ou vers le bas -> 0 ; de 1e-11 -> les quatre âges où q_x < 1, puis les six", {
  decale <- function(e) etape(substitut(rendre = function(r) { r$valeurs$qx <- pmin(1, T0$valeurs$qx * (1 + e)); r }))$diagnostics$ages_estimation_hors_bornes
  identical(vapply(c(1e-13, -1e-13, 1e-11, -1e-11), decale, 0L), c(0L, 0L, 4L, 6L))
})
verifier("contenu de l'étape (spécification, § 6 ; valeurs écrites à la main) : noms, types et ordre ; paramètres ; règle des refus et neuf statuts en entier, celui des bornes au niveau du plan et complété sous la seule LAML ; diagnostics integer ; estimation au-dessus ou au-dessous des bornes dénombrée", {
  r <- etape(substitut()); v <- r$resultat$valeurs; s <- r$parametres$statuts
  l <- etape(substitut(), critere = "laml")$parametres$statuts; q <- etape(substitut(), critere = "declare")$parametres$statuts
  hors <- function(k) etape(substitut(rendre = function(r) { r$valeurs$qx[1L] <- k * r$valeurs$qx[1L]; r }))$diagnostics$ages_estimation_hors_bornes
  tous(list(noms = identical(names(r), c("parametres", "resultat", "diagnostics", "avertissements")) &&
              identical(names(r$resultat), c("valeurs", "replications", "refus")) &&
              identical(names(v), c("transition", "sexe", "age", "etat", "qx", COLONNES, "etat_incertitude")) &&
              identical(names(r$resultat$replications), c("demandees", "utiles", "refusees", "refusees_admises", "part_refusee",
                                                          "emc_part_refusee", "borne_sup_part_refusee", "masse_min", "masse_max")),
            types = all(vapply(v[COLONNES], is.double, NA)) && all(vapply(r$resultat$replications, typeof, "") == rep(c("integer", "double"), c(4L, 5L))) &&
              identical(vapply(r$resultat$refus, typeof, ""), c(module = "character", motif = "character", nombre = "integer")),
            parametres = identical(names(r$parametres), c("replications", "niveau", "unite_tiree", "type_intervalle", "type_quantile", "regle_refus", "statuts")) &&
              identical(unname(r$parametres[1:5]), list(400, 0.95, "tete", "percentile", 7L)),
            regle_refus = identical(r$parametres$regle_refus, REGLE_REFUS),
            statut = identical(s, statuts_attendus(STATUT_BORNES("0,95"))) && identical(s, q),
            laml = identical(l, statuts_attendus(paste0(STATUT_BORNES("0,95"), STATUT_LAML))),
            diagnostics = identical(r$diagnostics, list(unites_tirees = 7L, unites_plusieurs_observations = 3L, ages = 6L, ages_estimation_hors_bornes = 0L)),
            hors = identical(c(hors(1 / 1000), hors(10)), c(1L, 1L))))
})

verifier("réplications utiles rendues (#531 ; ADR 0028, annotation du 28/12/2026, (a) ; identité exacte aux tables de la chaîne de substitution) : sur demande seulement ; 0, 1 et 100 refus sur 400, matrice double sans noms de dimensions, colonnes utiles dans l'ordre ; 101 refus, élément NULL ; table à une seule ligne, matrice à une ligne ; rien d'autre ne change", {
  cas <- function(k) {
    refusees <- if (k) as.integer(seq(2L, by = 3L, length.out = k)) else integer(0)
    s <- substitut(refusees); avec <- etape(s, repliques = TRUE); sans <- etape(substitut(refusees))
    q <- s$q(); dimnames(q) <- NULL
    identical(names(avec), c(names(sans), "repliques")) && identical(avec[names(sans)], sans) && !("repliques" %in% names(sans)) &&
      if (k > 100L) is.null(avec$repliques) else identical(avec$repliques, q) && identical(dim(avec$repliques), c(6L, 400L - k))
  }
  # Table à une seule ligne (SMR sur un âge, un segment) : la matrice reste une matrice.
  une <- list(cles = T0$cles, valeurs = T0$valeurs[1L, ]); b <- 0L
  l <- tablexp:::calculer_incertitude(une, 400, 0.95, G, "tete", list(unites = QUELQUES, plusieurs_observations = 0L), NULL, NULL, function(w) {
    b <<- b + 1L; if (b <= 3L) tablexp:::refuser("lissage", "motif_a", "refus de substitution")
    r <- une; r$valeurs$qx <- 0.01 * (1 + b / 1000); r
  }, repliques = TRUE)$repliques
  tous(list(aucun = cas(0L), un = cas(1L), seuil = cas(100L), au_dela = cas(101L),
            une_ligne = identical(l, matrix(0.01 * (1 + 4:400 / 1000), 1L, 397L))))
})

# --- E. chaîne réelle ---------------------------------------------------------------------------

K1 <- fermer("kannisto_k1")
PLANS <- list(
  smr = plan_i(positionnement = SMR), brass = plan_i(positionnement = modifyList(SMR, list(methode = "brass"))),
  glm = plan_i(positionnement = modifyList(SMR, list(methode = "glm_reference"))),
  quadratique = plan_i(lissage = QUADRATIQUE), poisson = plan_i(lissage = POISSON), laml = plan_i(lissage = LAML),
  denuit = plan_i(lissage = QUADRATIQUE, fermeture = fermer("denuit_goderniaux", variante = VARIANTE_K1)),
  k2 = plan_i(lissage = QUADRATIQUE, fermeture = fermer("kannisto_k2")), k1 = plan_i(lissage = POISSON, fermeture = K1),
  coale_kisker = plan_i(lissage = QUADRATIQUE, fermeture = fermer("coale_kisker")),
  lx = plan_i(lissage = QUADRATIQUE, fermeture = DG, table_unique = combiner("combinaison_lx", age_depart = 55, effectif_depart = 1e5,
                                                                             arrondi = "aucun", structure = STRUCTURE)),
  qx = plan_i(positionnement = SMR, fermeture = fermer("denuit_goderniaux", c(86, 86)), table_unique = combiner("combinaison_qx")),
  regroupee = plan_i(lissage = QUADRATIQUE, fermeture = modifyList(fermer("kannisto_k1", 86), list(
    cle_sexe = character(0), age_fin_table = 115, provenance_age_fin_table = "test", age_min_ajustement = 70, age_max_ajustement = 86)),
    table_unique = REGROUPEE, segmentation = character(0)))
JEUX <- function(nom) if (nom == "regroupee") JEU_B else JEU
ETATS <- stats::setNames(lapply(names(PLANS), function(nom) etat_avant(JEUX(nom), PLANS[[nom]])), names(PLANS))
CHAINES <- lapply(ETATS, tablexp:::chaine_replication)
verifier("poids tous égaux à 1 (identité exacte) : la chaîne rend la table avant marge, sous treize plans (méthodes de lissage et de positionnement, quatre fermetures, variante, trois voies de table unique, structure déclarée)", {
  ok <- vapply(names(PLANS), function(nom)
    identical(CHAINES[[nom]](rep(1L, length(ETATS[[nom]]$contributions$unites))), ETATS[[nom]]$table_x), NA)
  if (all(ok)) TRUE else names(ok)[!ok]
})

# Oracle de la base dupliquée. Identifiants des unités tirées, dans leur ordre,
# relus dans les observations de l'étape donnees ; sous les stocks (hypothèse
# milieu), observations qui ont une fenêtre.
unites_de <- function(etat, colonne) {
  o <- etat$etapes$donnees$resultat$observations
  if (!is.null(o$classe)) o <- o[o$classe %in% c("P0", "E", "ES"), ]
  unique(o[[if (colonne %in% names(o)) colonne else "unite"]])[etat$contributions$unites]
}
dupliquer <- function(d, colonne, ids, poids) do.call(rbind, lapply(seq_len(max(poids)), function(j) {
  e <- d[d[[colonne]] %in% ids[poids >= j], ]
  e$id_contrat <- paste(e$id_contrat, j, sep = "-"); e$id_tete <- paste(e$id_tete, j, sep = "-")
  e
}))
# Plan comparé : plan de réplication, sans graine ; sous la population regroupée, avec
# l'étape table_unique, dont l'étape donnees dépend.
plan_compare <- function(plan) {
  p <- tablexp:::plan_replication(plan); p$graine <- NULL
  if (identical(plan$etapes$table_unique$voie, "population_regroupee")) p$etapes$table_unique <- plan$etapes$table_unique
  p
}
tirer_poids <- function(n, k) sous("poids", lapply(seq_len(k), function(b) tabulate(sample.int(n, n, replace = TRUE), n)))
# Issues des k tirages : « table », motif du refus, ou l'écart constaté.
equivalence <- function(d, plan, etat, roles = ROLES, colonne = "id_tete", k = 8L, rel = 1e-10) {
  f <- tablexp:::chaine_replication(etat); ids <- unites_de(etat, colonne)
  vapply(tirer_poids(length(ids), k), function(w) {
    a <- issue(f(w)); b <- issue(construire(dupliquer(d, colonne, ids, w), plan_compare(plan), roles)$table)
    if (is.character(a) || is.character(b)) return(if (identical(a, b)) a else paste("ECART : issues", a[1L], "et", b[1L]))
    cles <- c(a$cles, "age", "etat", "etat_construite")
    if (!identical(a$valeurs[cles], b$valeurs[cles])) return("ECART : lignes ou états")
    p <- proche(a$valeurs$qx, b$valeurs$qx, rel = rel, abs = 1e-15)
    if (isTRUE(p)) "table" else paste("ECART :", p)
  }, "")
}
juger <- function(r) { e <- unlist(r); if (any(startsWith(e, "ECART"))) unique(e[startsWith(e, "ECART")]) else if (!any(e == "table")) "aucune table" else TRUE }
EQUIVALENCES <- stats::setNames(lapply(names(PLANS), function(nom)
  equivalence(JEUX(nom), PLANS[[nom]], ETATS[[nom]], rel = if (nom == "laml") 1e-4 else 1e-10)), names(PLANS))
verifier("poids tirés (oracle de la base dupliquée), lignes à plusieurs contrats par tête non contiguës, treize plans, huit tirages : même issue, table ou refus au même motif ; q_x à 1e-10 près en relatif (1e-4 sous LAML), mêmes clés, âges et états ; des tables et des refus parmi les issues", {
  j <- juger(EQUIVALENCES)
  if (!isTRUE(j)) j else if (!("lissage lissage_taux_hors_domaine" %in% unlist(EQUIVALENCES))) "aucun refus" else TRUE
})
verifier("poids tirés (oracle de la base dupliquée), autres entrées : lignes à un contrat par tête, stocks à plusieurs contrats par tête, sans identifiant de tête, rachat avec et sans lui ; positionnement par SMR ou lissage quadratique, avec fermeture et table unique hors rachat", {
  ra <- c("en_cours", "rachat")
  smr_lx <- function(...) plan_i(positionnement = SMR, fermeture = DG, table_unique = LX, ...)
  qu <- function(...) plan_i(lissage = QUADRATIQUE, fermeture = DG, ...)
  cas <- list(
    un = list(JEU_1, smr_lx(), ROLES), un_lisse = list(JEU_1, qu(), ROLES),
    stocks = list(STOCKS, smr_lx(inventaires = GRILLE), ROLES_ST), stocks_lisse = list(STOCKS, qu(inventaires = GRILLE), ROLES_ST),
    sans_tete = list(JEU_1, smr_lx(), SANS_TETE),
    rachat = list(JEU, plan_i(positionnement = SMR, transition = ra), ROLES),
    rachat_lisse = list(JEU, plan_i(lissage = QUADRATIQUE, transition = ra), ROLES),
    rachat_sans_tete = list(JEU, plan_i(lissage = QUADRATIQUE, transition = ra), SANS_TETE))
  tous(lapply(cas, function(k) juger(equivalence(k[[1L]], k[[2L]], etat_avant(k[[1L]], k[[2L]], k[[3L]]), k[[3L]],
                                                 if ("id_tete" %in% names(k[[3L]])) "id_tete" else "id_contrat", 3L))))
})
verifier("refus d'une variante de fermeture (ADR 0028, points 3.2 et 13, (vi)) : sur la base dupliquée, le plan entier est refusé par sa variante Kannisto K1, le plan de réplication rend la table, et la chaîne aussi : réplication utile", {
  p <- PLANS$denuit; p$graine <- NULL; p$etapes$incertitude <- NULL
  ids <- unites_de(ETATS$denuit, "id_tete")
  trouve <- FALSE
  for (w in tirer_poids(length(ids), 40L)) if (is.list(a <- issue(CHAINES$denuit(w)))) {
    r <- issue(construire(dupliquer(JEU, "id_tete", ids, w), p))
    if (is.character(r)) { trouve <- TRUE; break }
  }
  trouve && identical(r, "fermeture kannisto_k1_pente_non_positive") && identical(names(a), names(ETATS$denuit$table_x))
})
# Fonctions du package chargées d'avance : sous la locale C, le premier accès à une
# fonction à littéraux UTF-8 lève l'avertissement de R « strings not representable in
# native encoding » ; intercepté par tryCatch(warning = ), il interromprait ce
# chargement et ferait échouer aussi les tests suivants.
invisible(suppressWarnings(eapply(asNamespace("tablexp"), force, all.names = TRUE)))
verifier("poids extrêmes (ADR 0028, points 3.3 et 13, (viii)) : une unité tirée n fois, deux, cinq ou vingt unités seules tirées, événements concentrés, treize plans : une table ou un refus de la chaîne, jamais une erreur ordinaire, ni un avertissement R, ni un refus venu d'une restitution (survie ou série de Kannisto, décompte hors plage)", {
  issues <- unlist(lapply(names(PLANS), function(nom) {
    cn <- ETATS[[nom]]$contributions; n <- length(cn$unites)
    avec_ev <- which(cn$unites %in% cn$tete[cn$evenements$observation])
    lots <- sous("poids", c(lapply(c(1L, 2L, 5L, 20L), function(k) sample.int(n, k)), lapply(c(1L, 5L, 60L, 300L), function(k) avec_ev[sample.int(length(avec_ev), min(k, length(avec_ev)))])))
    vapply(lots, function(i) {
      w <- integer(n); w[i] <- as.integer(n %/% length(i))
      tryCatch({ CHAINES[[nom]](w); "table" }, refus_tablexp = function(r) if (!is.null(r$details$survie)) "RESTITUTION" else r$motif,
               error = function(e) paste("ERREUR", conditionMessage(e)), warning = function(e) paste("AVERTISSEMENT", conditionMessage(e)))
    }, "")
  }))
  mauvaises <- grepl("^ERREUR|^AVERTISSEMENT|^RESTITUTION|^denombrement_hors_plage$", issues)
  if (any(mauvaises)) unique(issues[mauvaises]) else sum(issues == "table") > 10L && sum(issues != "table") > 10L
})
verifier("chaîne et générateur (identité exacte) : l'état du générateur est le même avant et après chaque appel, sous treize plans ; état de la construction inchangé ; deux appels, même table", {
  w <- lapply(ETATS, function(e) tirer_poids(length(e$contributions$unites), 1L)[[1L]])
  copie <- unserialize(serialize(ETATS$lx$etapes, NULL))
  ok <- sous("poids", vapply(names(PLANS), function(nom) {
    e <- get(".Random.seed", globalenv()); issue(CHAINES[[nom]](w[[nom]])); identical(e, get(".Random.seed", globalenv()))
  }, NA))
  all(ok) && identical(ETATS$lx$etapes, copie) && identical(issue(CHAINES$smr(w$smr)), issue(CHAINES$smr(w$smr)))
})
verifier("départ de chaque réplication (ADR 0028, point 2.1) : étapes donnees et exposition de la construction, plan de réplication, tout autre élément mis à jour par executer_etape() vide", {
  e <- ETATS$lx; dep <- environment(CHAINES$lx)$depart; vides <- setdiff(names(tablexp:::etat_vide()), "etapes")
  identical(names(dep), names(e)) && identical(dep[vides], tablexp:::etat_vide()[vides]) && !is.null(e$combinaison_x) &&
    identical(dep$etapes, e$etapes[c("donnees", "exposition")]) && identical(dep$plan, tablexp:::plan_replication(e$plan))
})
verifier("contributions (ADR 0028, points 4.1 et 4.5) : demandées à l'étape exposition si et seulement si l'étape incertitude est au plan, gardées jusqu'à elle, puis libérées ; jamais dans les triplets", {
  porte <- function(plan) {
    en <- tablexp:::controler_entrees(JEU, ROLES, plan, NULL, tables_de(plan))
    etat <- c(list(donnees = JEU, roles = ROLES, plan = en$plan, entrees = en, ponderation_x = NULL), tablexp:::etat_vide())
    s <- Reduce(function(e, nom) tablexp:::executer_etape(nom, e), names(en$plan$etapes), etat, accumulate = TRUE)
    list(vapply(s, function(e) inherits(e$contributions, "contributions_exposition"), NA),
         all(vapply(s[[length(s)]]$etapes, function(t) identical(names(t), c("parametres", "resultat", "diagnostics")), NA)))
  }
  m <- list(marge = list(echelle = "qx", cle_sexe = c("H", "F"), cle_segment = character(0), facteur = c(1, 1), provenance_facteur = c("a", "b"),
                         taux_techniques = 0, convention_paiement = "a_echoir"))
  identical(porte(plan_i(positionnement = SMR, suite = m)), list(c(FALSE, FALSE, TRUE, TRUE, FALSE, FALSE), TRUE)) &&
    identical(porte(plan_i(positionnement = SMR, suite = m, incertitude = NULL, graine = NULL)), list(rep(FALSE, 5L), TRUE))
})
# Suite d'étapes sous une marge par quantile : échelle posée après les contrôles du
# plan, et calculer_marge() remplacée par un témoin, qui note ce qu'il reçoit et
# rend la marge déclarée : les deux suites ne diffèrent que par la transmission.
# Constructions entières sous un plan à marge par quantile : test_marge_quantile.R.
MARGE_QX <- list(echelle = "qx", cle_sexe = c("H", "F"), cle_segment = character(0), facteur = c(0.9, 1.1), provenance_facteur = c("a", "b"),
                 taux_techniques = 0, convention_paiement = "a_echoir")
verifier("réplications utiles transmises (#531 ; ADR 0028, annotation du 28/12/2026, (a) ; identité exacte) : gardées de l'étape incertitude à l'étape marge si et seulement si la marge est par quantile, reçues par elle avec le bilan, puis libérées ; égales aux tables rejouées par la chaîne ; triplet et avertissements de l'étape incertitude identiques ; jamais dans les triplets", {
  suivre <- function(quantile) {
    en <- tablexp:::controler_entrees(JEU, ROLES, plan_i(positionnement = SMR, suite = list(marge = MARGE_QX)), NULL, TR)
    etat <- c(list(donnees = JEU, roles = ROLES, plan = en$plan, entrees = en, ponderation_x = NULL), tablexp:::etat_vide())
    if (quantile) etat$plan$etapes$marge$echelle <- "intensite_quantile"
    recu <- NULL
    executer <- tablexp:::executer_etape
    environment(executer) <- list2env(list(calculer_marge = function(table, echelle, ..., repliques, bilan) {
      recu <<- list(repliques = repliques, bilan = bilan)
      tablexp:::calculer_marge(table, echelle = "qx", ...)
    }), parent = NS)
    list(etats = Reduce(function(e, nom) executer(nom, e), names(en$plan$etapes), etat, accumulate = TRUE), recu = recu)
  }
  a <- suivre(TRUE); b <- suivre(FALSE); fin <- a$etats[[6L]]
  gardees <- function(s) vapply(s$etats, function(e) !is.null(e$repliques), NA)
  avant <- a$etats[[4L]]; m <- a$etats[[5L]]$repliques
  chaine <- tablexp:::chaine_replication(avant); n <- length(avant$contributions$unites)
  rejouees <- tablexp:::sous_graine(G, vapply(1:200, function(i) chaine(tabulate(sample.int(n, n, replace = TRUE), n))$valeurs$qx,
                                              numeric(nrow(avant$table_x$valeurs))))
  tous(list(gardees = identical(gardees(a), c(FALSE, FALSE, FALSE, FALSE, TRUE, FALSE)) && !any(gardees(b)),
            noms = all(vapply(a$etats, function(e) "repliques" %in% names(e), NA)),
            recues = identical(a$recu, list(repliques = m, bilan = fin$etapes$incertitude$resultat$replications)) &&
              identical(b$recu, list(repliques = NULL, bilan = NULL)),
            tables = identical(m, rejouees),
            triplets = identical(fin$etapes, b$etats[[6L]]$etapes) && identical(fin$avertissements, b$etats[[6L]]$avertissements) &&
              all(vapply(fin$etapes, function(t) identical(names(t), c("parametres", "resultat", "diagnostics")), NA)),
            table = identical(fin$table_x, b$etats[[6L]]$table_x)))
})
verifier("calculer_marge(), contrôle de forme des réplications utiles (#531) : sans réplications ni bilan, avec une matrice conforme, ou sans matrice au-delà du quart de refus, même résultat ; ligne ou colonne de trop, integer, vecteur, matrice sans bilan, matrice absente ou de trop selon le bilan -> erreur de programmation", {
  m <- function(...) tablexp:::calculer_marge(T0, "qx", c("F", "H"), character(0), c(0.9, 1.1), c("a", "b"), 0, "a_echoir", character(0), ...)
  bilan <- tablexp:::bilan_replications(400L, 100L, 0.95); trop <- tablexp:::bilan_replications(400L, 101L, 0.95)
  Q <- function(n = 6L, u = 300L) matrix(0.5, n, u)
  erreur <- function(...) programmation(erreur_de(m(...)))
  tous(list(conforme = identical(m(repliques = Q(), bilan = bilan), m()), sans_intervalle = identical(m(repliques = NULL, bilan = trop), m()),
            ligne = erreur(repliques = Q(n = 7L), bilan = bilan), colonne = erreur(repliques = Q(u = 301L), bilan = bilan),
            entiers = erreur(repliques = matrix(1L, 6L, 300L), bilan = bilan), vecteur = erreur(repliques = rep(0.5, 1800L), bilan = bilan),
            sans_bilan = erreur(repliques = Q(), bilan = NULL), absente = erreur(repliques = NULL, bilan = bilan),
            de_trop = erreur(repliques = Q(u = 299L), bilan = trop)))
})
verifier("denombrer_unites() (valeurs calculées à la main) : unités tirées, et celles à plusieurs observations contributrices ; une observation contribue par un morceau, un événement ou une sortie concurrente, une fois si elle porte plusieurs termes ; observations sans contribution non comptées", {
  # Tête 1 : observations 1 et 2, morceaux ; tête 2 : 3 (morceau et événement) et 4, sans contribution ; tête 3 : 5 (événement)
  # et 6 (sortie) ; tête 4 : 7 et 8, sans contribution, hors population ; tête 5 : 9, deux morceaux.
  cn <- list(tete = c(1L, 1L, 2L, 2L, 3L, 3L, 4L, 4L, 5L), unites = c(1L, 2L, 3L, 5L), morceaux = list(observation = c(1L, 2L, 3L, 9L, 9L)),
             evenements = list(observation = c(3L, 5L)), sorties_concurrentes = list(observation = 6L))
  vide <- list(observation = integer(0))
  identical(tablexp:::denombrer_unites(cn), list(unites = 4L, plusieurs_observations = 2L)) &&
    identical(tablexp:::denombrer_unites(list(tete = integer(0), unites = integer(0), morceaux = vide, evenements = vide, sorties_concurrentes = vide)),
              list(unites = 0L, plusieurs_observations = 0L))
})

# --- F. constructions entières --------------------------------------------------------------------

# Plan complet : table unique en l_x à effectif arrondi (q = 0 dans une partie des
# réplications), marge non neutre, étapes aléatoires après l'étape.
SUITE <- list(marge = list(echelle = "qx", cle_sexe = character(0), cle_segment = character(0), facteur = 1.1, provenance_facteur = "test",
                           taux_techniques = 0, convention_paiement = "a_echoir"),
              homogeneite = list(plage_ages = c(55, 88), tranches_age = c(55, 75), replications = 99),
              validation = list(relation_table = "lissee", plage_ages = c(55, 88), tranches_age = c(55, 75), niveau = 0.95, replications = 99),
              importance_exclusions = list(niveau = 0.95))
COMPLET <- function(incertitude) plan_i(lissage = POISSON, table_unique = combiner("combinaison_lx", age_depart = 55, effectif_depart = 400, arrondi = "unite"),
                                        incertitude = incertitude, suite = SUITE)
XI <- construire(JEU, COMPLET(INC)); X0 <- construire(JEU, COMPLET(NULL))
verifier("avec l'étape, tout autre élément est identical() à celui du plan sans elle (#643, critère 7) : table après marge, chaque triplet, étapes aléatoires comprises, avertissements des autres étapes ; fiche : mêmes noms, version 8, seuls le plan, l'empreinte du résultat et les avertissements diffèrent", {
  a <- XI$avertissements[XI$avertissements$etape != "incertitude", ]; rownames(a) <- NULL
  fi <- XI$fiche; f0 <- X0$fiche
  differents <- names(fi)[!vapply(names(fi), function(n) identical(fi[[n]], f0[[n]]), NA)]
  e0 <- f0$empreintes; ei <- fi$empreintes; e0$resultat <- ei$resultat <- NULL
  tous(list(table = identical(XI$table, X0$table) && !is.null(XI$table$marge), etapes = identical(XI$etapes[names(X0$etapes)], X0$etapes),
            ordre = identical(setdiff(names(XI$etapes), names(X0$etapes)), "incertitude"), avertissements = identical(a, X0$avertissements),
            fiche = identical(names(fi), names(f0)) && identical(fi$version_fiche, 8L) && identical(e0, ei) &&
              setequal(differents, c("empreintes", "plan", "avertissements"))))
})
verifier("table visée (identité exacte) : clés, âges, états et q_x de la table avant marge, non de x$table ; q = 0 dans une partie des réplications -> ln_intensite_infinie ; avertissement des tables lissées à moins de 600 événements", {
  v <- XI$etapes$incertitude$resultat$valeurs; avant <- XI$etapes$marge$resultat$valeurs_marge
  tous(list(avant = identical(v$qx, avant$qx_avant) && !identical(v$qx, XI$table$valeurs$qx) && identical(v[c("transition", "age", "etat")], XI$table$valeurs[c("transition", "age", "etat")]),
            etats = all(c("produite", "ln_intensite_infinie") %in% v$etat_incertitude),
            encadre = all(v$borne_inf <= v$borne_sup & v$borne_inf >= 0 & v$borne_sup <= 1),
            avertissement = "incertitude_peu_evenements" %in% XI$avertissements$code))
})
XL <- construire(JEU_1, plan_i(lissage = LAML))
verifier("statut des bornes d'une construction entière (texte écrit à la main) : complété sous un lissage choisi par la LAML, 200 réplications au niveau 0,90 ; sans complément sous un paramètre déclaré ; les autres statuts et la règle des refus sont les mêmes", {
  l <- XL$etapes$incertitude; d <- XI$etapes$incertitude
  tous(list(laml = identical(l$parametres$statuts, statuts_attendus(paste0(STATUT_BORNES("0,9"), STATUT_LAML))),
            declare = identical(d$parametres$statuts, statuts_attendus(STATUT_BORNES("0,9"))),
            regle = identical(l$parametres$regle_refus, REGLE_REFUS) && identical(d$parametres$regle_refus, REGLE_REFUS),
            produites = "produite" %in% l$resultat$valeurs$etat_incertitude))
})
verifier("incertitude_peu_evenements d'une construction entière (textes écrits à la main) : constat de simulation sous un lissage choisi par la LAML ; sous un paramètre déclaré, wh_poisson et wh_quadratique, couverture non mesurée", {
  fin <- function(x, texte) {
    m <- x$avertissements$message[x$avertissements$code == "incertitude_peu_evenements"]
    length(m) == 1L && endsWith(m, texte)
  }
  constat <- "). Constat de simulation : aux âges où les événements sont rares, l'intervalle contient la loi vraie moins souvent que son niveau."
  non_mesuree <- paste("). Sous ce réglage du lissage, la couverture de l'intervalle n'a été mesurée sur aucun scénario de moins de 600",
                       "événements en moyenne.")
  tous(list(laml = fin(XL, constat), poisson_declare = fin(XI, non_mesuree),
            quadratique = fin(construire(JEU, plan_i(lissage = modifyList(QUADRATIQUE, list(plage_ages = c(65, 85))))), non_mesuree)))
})
verifier("reproductibilité (identité exacte ; #643, critère 3) : seconde exécution et rejeu de la fiche relue de ses octets identical() hors execution ; plan identical() après écriture et lecture ; rapport figé et export écrits", {
  r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(XI$fiche)))
  h <- rawToChar(ecrire_rapport(XI)); Encoding(h) <- "UTF-8"
  tous(list(seconde = identical(sans_execution(construire(JEU, COMPLET(INC))), sans_execution(XI)),
            rejeu = identical(sans_execution(r$construction), sans_execution(XI)),
            plan = identical(lire_plan(ecrire_plan(XI$fiche$plan)), XI$fiche$plan),
            rapport = grepl("<code>etapes/incertitude/resultat/valeurs</code>", h, fixed = TRUE), export = length(ecrire_table_finale(XI)) > 0L))
})

inc <- function(d, plan, roles = ROLES) construire(d, plan, roles)
res <- function(x) x$etapes$incertitude$resultat
PS <- plan_i(positionnement = modifyList(SMR, list(plage_ages = c(60, 80))))
PS_ST <- plan_i(positionnement = modifyList(SMR, list(plage_ages = c(60, 80))), inventaires = GRILLE)
XS <- inc(JEU, PS); XST <- inc(STOCKS, PS_ST, ROLES_ST)
verifier("lignes permutées (ADR 0028, points 5.3 et 13, (v)) : sous les lignes, même table et mêmes unités, intervalles différents ; sous les stocks, étape identical()", {
  l <- sous("ordre", { inc(permuter(JEU), PS) }); s <- sous("ordre", { inc(permuter(STOCKS), PS_ST, ROLES_ST) })
  tous(list(table = isTRUE(proche(l$table$valeurs$qx, XS$table$valeurs$qx, 1e-12, 0)),
            unites = identical(l$etapes$incertitude$diagnostics$unites_tirees, XS$etapes$incertitude$diagnostics$unites_tirees),
            differents = !any(res(l)$valeurs$borne_inf == res(XS)$valeurs$borne_inf), stocks = identical(s$etapes$incertitude, XST$etapes$incertitude)))
})
verifier("ligne hors de la période, ordre des unités tirées inchangé (ADR 0028, point 5.1) : tête nouvelle en première ligne, ligne d'une tête observée en fin de base, et, sous les stocks, contrat clos avant le premier inventaire de la dernière tête : resultat et diagnostics identical()", {
  hors <- function(tete, contrat, ne) data.frame(id_contrat = contrat, id_tete = tete, sexe = "H", date_naissance = ne, date_entree = D("2012-01-01"),
                                                 date_sortie = D("2013-01-01"), cause_sortie = "rachat", stringsAsFactors = FALSE)
  colonnes <- names(hors(1L, 1L, D("1950-01-01")))
  j <- JEU[JEU$sexe == "H" & !(JEU$id_tete %in% JEU$id_tete[JEU$date_entree < D("2014-01-01") | duplicated(JEU$id_tete)]), ][1L, ]
  b <- JEU[colonnes]
  neuve <- inc(rbind(hors(9999L, 99999L, D("1950-01-01")), b), PS); fin <- inc(rbind(b, hors(j$id_tete, 99998L, j$date_naissance)), PS)
  s <- STOCKS[STOCKS$id_tete == max(STOCKS$id_tete), ][1L, ]
  s$id_contrat <- -1L; s$type_ligne <- "evenement"; s$date_inventaire <- D(NA); s$date_sortie <- D("2014-06-01"); s$cause_sortie <- "rachat"
  st <- inc(rbind(s, STOCKS), PS_ST, ROLES_ST)
  meme <- function(x, y) identical(x$etapes$incertitude[c("resultat", "diagnostics")], y$etapes$incertitude[c("resultat", "diagnostics")])
  # La tête à qui `fin` ajoute une ligne n'a qu'un contrat : comptée, cette ligne changerait le décompte.
  tous(list(neuve = meme(neuve, XS), fin = meme(fin, XS), stocks = meme(st, XST), presente = nrow(j) == 1L && sum(JEU$id_tete == j$id_tete) == 1L))
})
verifier("ligne hors de la période d'une tête observée, reçue avant les autres têtes, sous les lignes (ADR 0028, points 5.1 et 5.3) : même table, même nombre d'unités, intervalles différents", {
  j <- JEU[nrow(JEU) - which(!duplicated(rev(JEU$id_tete)) & rev(!duplicated(JEU$id_tete)) & rev(JEU$date_entree >= D("2014-01-01")))[1L] + 1L, ]
  h <- j; h$id_contrat <- 99997L; h$date_entree <- D("2012-01-01"); h$date_sortie <- D("2013-01-01"); h$cause_sortie <- "rachat"
  y <- inc(rbind(h, JEU), PS)
  tous(list(table = identical(y$table, XS$table), unites = identical(y$etapes$incertitude$diagnostics$unites_tirees, XS$etapes$incertitude$diagnostics$unites_tirees),
            differents = !identical(res(y)$valeurs, res(XS)$valeurs)))
})
verifier("tête tirée d'un bloc (#643, critère 4) : rachat, plusieurs contrats par tête, lignes non contiguës : même table avec et sans id_tete, tirage par têtes différent du tirage par contrats, erreur type plus grande par têtes ; unité et avertissement restitués", {
  p <- PS; p$transition <- list(depart = "en_cours", arrivee = "rachat")
  # Contrats d'une même tête rendus dépendants : sortie du premier contrat reçu recopiée sur les autres.
  d <- JEU; k <- match(d$id_tete, d$id_tete)
  meme <- d$date_entree[k] <= d$date_entree & (is.na(d$date_sortie[k]) | d$date_sortie[k] > d$date_entree)
  d$date_sortie[meme] <- d$date_sortie[k][meme]; d$cause_sortie[meme] <- d$cause_sortie[k][meme]
  t <- inc(d, p); c_ <- inc(d, p, SANS_TETE)
  et <- res(t)$valeurs$erreur_type_ln_intensite; ec <- res(c_)$valeurs$erreur_type_ln_intensite
  tous(list(contigues = length(rle(d$id_tete)$lengths) > length(unique(d$id_tete)), table = identical(t$table, c_$table),
            unites = identical(c(t$etapes$incertitude$parametres$unite_tiree, c_$etapes$incertitude$parametres$unite_tiree), c("tete", "contrat")) &&
              t$etapes$incertitude$diagnostics$unites_tirees < c_$etapes$incertitude$diagnostics$unites_tirees &&
              t$etapes$incertitude$diagnostics$unites_plusieurs_observations > 100L && c_$etapes$incertitude$diagnostics$unites_plusieurs_observations == 0L,
            avertissement = !("incertitude_unite_contrat" %in% t$avertissements$code) && "incertitude_unite_contrat" %in% c_$avertissements$code,
            erreurs = all(et > 1.1 * ec)))
})
verifier("q = 0 dans la table de référence (ADR 0028, point 13, (ix)) : âge sans dispersion, bornes à 0, erreurs à 0 ; les autres âges produits", {
  t <- as.data.frame(TR$tr); zero <- table_reference(data.frame(age = t$age, sexe = t$sexe, qx = replace(t$qx, t$age == 61L, 0), stringsAsFactors = FALSE),
                                                     nom = "référence à zéro", statut = "importee", source = "test")
  v <- res(construire_table(JEU, ROLES, PS, tables_reference = list(tr = zero)))$valeurs; z <- v$age == 61L
  identical(v$etat_incertitude, ifelse(z, "sans_dispersion", "produite")) && all(v$qx[z] == 0) && all(as.matrix(v[z, COLONNES]) == 0)
})
verifier("deux têtes au moins, par construire_table() : une seule tête exposée -> incertitude_unites_insuffisantes", {
  d <- data.frame(id_contrat = 1L, id_tete = 1L, sexe = "H", date_naissance = D("1945-01-01"), date_entree = D("2014-01-01"), date_sortie = D("2017-06-01"),
                  cause_sortie = "deces", stringsAsFactors = FALSE)
  est(refus_de(inc(d, PS)), "fermeture", "incertitude_unites_insuffisantes")
})

# Erreur type de ln m_x sous SMR (#643, critère 8 corrigé) : racine de la somme par
# tête de (d_h - theta a_h)^2, sur D ; d_h et a_h sommés par tête dans le test, sur les
# morceaux et les événements de la construction.
verifier("SMR, plus de 1 000 décès par segment, 2 000 réplications : erreur_type_ln_intensite égale à racine(somme_h (d_h - theta a_h)^2) / D, à 5 % près, à tout âge", {
  loi <- LOI; loi$deces$facteurs <- c(H = 3, F = 3)
  d <- simuler_portefeuille(loi, UN(9000, 70), PER, GRAINES_INCERTITUDE[["deces"]])
  p <- plan_i(positionnement = modifyList(SMR, list(plage_ages = c(70, 88))), incertitude = list(replications = 2000, niveau = 0.95))
  x <- inc(d, p); v <- res(x)$valeurs; ex <- x$etapes$exposition$resultat$exposition
  cn <- etat_avant(d, p)$contributions; t <- as.data.frame(TR$tr)
  mu <- -log1p(-t$qx[match(paste(ex$sexe, ex$age), paste(t$sexe, t$age))])
  ok <- vapply(c("F", "H"), function(s) {
    dans <- ex$sexe == s & ex$age >= 70L & ex$age <= 88L; m <- cn$morceaux; e <- cn$evenements
    im <- dans[m$cellule]; ie <- dans[e$cellule]; n <- max(cn$tete)
    a_h <- numeric(n); r <- rowsum((m$exposition * mu[m$cellule])[im], cn$tete[m$observation[im]]); a_h[as.integer(rownames(r))] <- r[, 1L]
    d_h <- tabulate(cn$tete[e$observation[ie]], n)
    et <- v$erreur_type_ln_intensite[v$sexe == s]; attendu <- sqrt(sum((d_h - sum(d_h) / sum(a_h) * a_h)^2)) / sum(d_h)
    cat(sprintf("  -- erreur type de ln m_x, %s : %d décès, %.5f contre %.5f (rapport %.4f)\n", s, sum(d_h), et[1L], attendu, et[1L] / attendu))
    sum(d_h) >= 1000 && all(v$qx > 0 & v$qx < 1) && all(abs(et / attendu - 1) <= 0.05)
  }, NA)
  all(ok)
})

# --- G. rapport figé et export (#644, critère 1) ----------------------------------------------------

octets_texte <- function(o) { s <- rawToChar(o); Encoding(s) <- "UTF-8"; strsplit(s, "\n", fixed = TRUE)[[1L]] }
ECHAPPER <- list(c("&", "&amp;"), c("<", "&lt;"), c(">", "&gt;"), c("\"", "&quot;"))
esc <- function(t) Reduce(function(s, r) gsub(r[1L], r[2L], s, fixed = TRUE), ECHAPPER, t)
par <- function(t) paste0("<p>", esc(unname(t)), "</p>")
# Lignes de la section `id` du rapport ; paragraphes de cette section ; lignes de texte de l'export (clé en nom).
section_de <- function(x, id) {
  l <- octets_texte(ecrire_rapport(x)); d <- match(sprintf("<section id=\"%s\">", id), l)
  l[d:(d + match("</section>", l[-seq_len(d)]))]
}
paragraphes <- function(x, id) grep("^<p>", section_de(x, id), value = TRUE)
export_de <- function(x) {
  l <- octets_texte(ecrire_table_finale(x)); l <- substring(l[startsWith(l, "# ") & !grepl("\t", l, fixed = TRUE)], 3L)[-1L]
  k <- sub(" : .*$", "", l); stats::setNames(substring(l, nchar(k) + 4L), k)
}
md5_texte <- function(t) { f <- tempfile(); on.exit(unlink(f)); writeBin(charToRaw(enc2utf8(unname(t))), f); unname(tools::md5sum(f)) }
MR <- tablexp:::MENTIONS_RAPPORT
MARGE_HF <- list(marge = list(echelle = "qx", cle_sexe = c("H", "F"), cle_segment = character(0), facteur = c(1, 1.1),
                              provenance_facteur = c("a", "b"), taux_techniques = 0, convention_paiement = "a_echoir"))
be <- function(plan) { plan$validite_usage$usage_declare <- "best_estimate"; plan }
# Intervalles rendus (positionnement par SMR) ou non (lissage quadratique : plus de 50 refus sur 200) ;
# table fermée, avec marge (sans marge : contrat) ; usage best estimate ou non déclaré ; tirage par têtes ou par
# contrats. XI : table non fermée, avec marge, des âges à l'état ln_intensite_infinie, aucun à l'état sans_dispersion.
RENDUS <- function(...) plan_i(positionnement = SMR, fermeture = DG, suite = MARGE_HF, ...)
REFUSES <- function(...) plan_i(lissage = QUADRATIQUE, fermeture = DG, suite = MARGE_HF, ...)
sans_etape <- function(plan) { plan$etapes$incertitude <- NULL; plan$graine <- NULL; plan }
XG <- list(rendus = construire(JEU, be(RENDUS())), autre_usage = construire(JEU, RENDUS()), ouverte = XS,
           refuses = construire(JEU, be(REFUSES())), rendus_sans = construire(JEU, sans_etape(be(RENDUS()))),
           refuses_sans = construire(JEU, sans_etape(be(REFUSES()))),
           contrat = construire(JEU, be(plan_i(positionnement = SMR, fermeture = DG)), SANS_TETE),
           contrat_refuses = construire(JEU, REFUSES(), SANS_TETE), infinie = XI)
TITRE <- "Étape incertitude : intervalles par âge de la table finale avant marge (bootstrap par têtes, E2.14)"
verifier("rapport figé, section etape_incertitude (texte écrit à la main) : titre dans la section et dans la table des matières, avec et sans l'étape ; sans elle, « non demandée par le plan »", {
  l <- lapply(XG[c("rendus", "rendus_sans")], function(x) octets_texte(ecrire_rapport(x)))
  tous(list(titre = all(vapply(l, function(t) identical(t[match("<section id=\"etape_incertitude\">", t) + 1L], paste0("<h2>", TITRE, "</h2>")), NA)),
            table = all(vapply(l, function(t) sum(t == paste0("<li><a href=\"#etape_incertitude\">", TITRE, "</a></li>")) == 1L, NA)),
            absente = identical(paragraphes(XG$rendus_sans, "etape_incertitude"),
                                "<p>Étape « incertitude » : non demandée par le plan (chemin etapes/incertitude absent de l'objet).</p>")))
})
verifier("rapport figé, section etape_incertitude (clés écrites à la main) : mentions selon l'état lu dans l'objet (intervalles rendus ou non, âge sans dispersion, table fermée, unité tirée), dans l'ordre, et elles seules ; puis chaque élément de l'étape, statuts, réplications, motifs de refus et valeurs compris", {
  base <- c("portee", "replications")
  attendu <- list(rendus = c(base, "erreurs", "sans_dispersion", "table_fermee"), autre_usage = c(base, "erreurs", "sans_dispersion", "table_fermee"),
                  ouverte = c(base, "erreurs"), infinie = c(base, "erreurs"), refuses = c(base, "non_produite"),
                  contrat = c(base, "erreurs", "sans_dispersion", "table_fermee", "unite_contrat"), contrat_refuses = c(base, "non_produite", "unite_contrat"))
  mentions <- lapply(names(attendu), function(n) identical(paragraphes(XG[[n]], "etape_incertitude"), par(MR[paste0("incertitude_", attendu[[n]])])))
  chemins <- c("parametres/statuts", "resultat/valeurs", "resultat/replications", "resultat/refus")
  entiere <- lapply(XG[names(attendu)], function(x) { s <- section_de(x, "etape_incertitude")
    all(vapply(chemins, function(ch) sum(grepl(sprintf("<code>etapes/incertitude/%s</code>", ch), s, fixed = TRUE)) == 1L, NA)) &&
      any(startsWith(s, "<tr><td>etapes/incertitude/parametres/unite_tiree</td>")) })
  tous(c(stats::setNames(mentions, names(attendu)), entiere = all(unlist(entiere)),
         infinie_seule = identical(sort(unique(res(XI)$valeurs$etat_incertitude)), c("ln_intensite_infinie", "produite")),
         etats = all(res(XG$refuses)$valeurs$etat_incertitude == "non_produite") && res(XG$refuses)$replications$refusees > 50L))
})
verifier("rapport figé, section suffisance (textes écrits à la main ; actuary, 27/12/2026) : ligne sur la largeur des intervalles, une seule, selon que l'étape rend ses intervalles, n'en rend aucun ou n'est pas au plan", {
  attendu <- c(rendus = paste("Largeur des intervalles de la table finale avant marge : non calculée par le rapport ; bornes et erreurs types par âge :",
                              "etapes/incertitude/resultat/valeurs (section Étape incertitude)."),
               refuses = "Largeur des intervalles de la table finale avant marge : aucun intervalle rendu (section Étape incertitude).",
               rendus_sans = "Largeur des intervalles de la table finale : non demandée par le plan.")
  tous(lapply(stats::setNames(nm = names(attendu)), function(n)
    identical(grep("^<li>Largeur", section_de(XG[[n]], "suffisance"), value = TRUE), paste0("<li>", attendu[[n]], "</li>"))))
})
verifier("intervalles_incertitude() (valeurs écrites à la main), lue dans la fiche seule : étape au plan sans avertissement, ou avec incertitude_replications_refusees, vrai ; avec incertitude_sans_bornes, seul ou non, faux ; étape absente du plan, faux", {
  f <- function(codes, etapes = list(incertitude = list(replications = 200, niveau = 0.9))) tablexp:::intervalles_incertitude(list(
    fiche = list(plan = list(etapes = etapes), avertissements = data.frame(code = codes, stringsAsFactors = FALSE))))
  identical(c(f(character(0)), f("incertitude_replications_refusees"), f("incertitude_sans_bornes"),
              f(c("incertitude_unite_contrat", "incertitude_sans_bornes")), f(character(0), list(donnees = 1))),
            c(TRUE, TRUE, FALSE, FALSE, FALSE))
})
verifier("intervalles_incertitude() et l'export (ADR 0025, point 1.1) : la lecture de la fiche s'accorde avec le décompte des réplications et avec les états par âge ; lignes de texte de l'export identiques quand etapes est retiré de l'objet", {
  l <- lapply(XG, function(x) {
    r <- x$etapes$incertitude$resultat
    rendus <- !is.null(r) && r$replications$refusees <= r$replications$refusees_admises
    m <- tablexp:::selon_etat_de(tablexp:::MENTIONS_RAPPORT_PAR_ETAT_DE, tablexp:::etat_de_rapport(x))
    y <- x; y$etapes <- NULL
    identical(tablexp:::intervalles_incertitude(x), rendus) && identical(rendus, !is.null(r) && !("non_produite" %in% r$valeurs$etat_incertitude)) &&
      identical(tablexp:::textes_export(y, m), tablexp:::textes_export(x, m))
  })
  tous(c(l, deux_cas = length(unique(vapply(XG[!vapply(XG, function(x) is.null(x$etapes$incertitude), NA)], tablexp:::intervalles_incertitude, NA))) == 2L))
})
verifier("zone fermée sous un usage best estimate, intervalles rendus (texte de regulatory-approfondi et d'actuary-approfondi, épinglé par son MD5) : au rapport et à l'export, une fois, avec ou sans marge, sous la clé zone_fermee_best_estimate ; la mention d'avant #644, au même MD5, reste celle des intervalles non rendus et de l'étape absente ; les deux ne diffèrent que par la phrase sur les intervalles", {
  a <- MR[["zone_fermee_best_estimate"]]; b <- MR[["zone_fermee_best_estimate_incertitude"]]
  lire <- function(x) { p <- paragraphes(x, "table_finale"); e <- export_de(x); k <- names(e) == "zone_fermee_best_estimate"
    c(rapport_a = sum(p == par(a)), rapport_b = sum(p == par(b)), export_a = sum(e[k] == a), export_b = sum(e[k] == b), cles = sum(k)) }
  attendu <- function(...) stats::setNames(as.integer(c(...)), c("rapport_a", "rapport_b", "export_a", "export_b", "cles"))
  coupe <- function(t, debut, fin) c(sub(paste0(debut, ".*$"), "", t), sub(paste0("^.*", fin), "", t))
  tous(list(md5 = identical(c(md5_texte(a), md5_texte(b)), c("3b46d9b6db86eaf58667d6b5d9374045", "a50d3cbb984262e97da72a5cdccb539c")),
            rendus = identical(lire(XG$rendus), attendu(0, 1, 0, 1, 1)), refuses = identical(lire(XG$refuses), attendu(1, 0, 1, 0, 1)),
            sans = identical(lire(XG$rendus_sans), attendu(1, 0, 1, 0, 1)), autre_usage = identical(lire(XG$autre_usage), attendu(0, 0, 0, 0, 0)),
            sans_marge = is.null(XG$contrat$table$marge) && identical(lire(XG$contrat), attendu(0, 1, 0, 1, 1)),
            phrase = identical(coupe(a, "Aucun intervalle n'est", "extrapolation n'est pas quantifiée\\."), coupe(b, "L'étape incertitude restitue", "déclarées\\) n'est pas quantifiée\\."))))
})
T2 <- paste("Incertitude d'estimation : l'étape incertitude (etapes/incertitude, restituée par le rapport figé) rend, par âge, un intervalle de",
            "bootstrap sur les q_x de la table finale avant marge. Il est conditionnel aux hypothèses de construction déclarées, et sa couverture",
            "n'est pas garantie. Aucun intervalle n'est restitué sur les valeurs de table/valeurs modifiées par une marge. Là où table/sorties écrit",
            "qu'aucun intervalle n'est produit, ou que l'incertitude d'estimation n'est pas quantifiée, ce statut porte sur l'étape qu'il décrit, sans",
            "tenir compte de l'étape incertitude.")
verifier("table_incertitude (texte de regulatory-approfondi et d'actuary-approfondi) : au rapport et à l'export, une fois, quel que soit l'usage, juste après table_apres_marge sous une marge, table fermée ou non ; absente si aucun intervalle n'est rendu ou sans l'étape", {
  n <- vapply(XG, function(x) c(sum(paragraphes(x, "table_finale") == par(T2)), sum(names(export_de(x)) == "table_incertitude")), integer(2L))
  oui <- names(XG) %in% c("rendus", "autre_usage", "ouverte", "contrat", "infinie")
  p <- paragraphes(XG$rendus, "table_finale"); e <- export_de(XG$rendus)
  tous(list(presence = identical(unname(n), rbind(as.integer(oui), as.integer(oui))), texte = identical(unname(e[["table_incertitude"]]), T2),
            rapport = match(par(T2), p) == match(par(MR[["table_apres_marge"]]), p) + 1L,
            export = match("table_incertitude", names(e)) == match("table_apres_marge", names(e)) + 1L))
})
verifier("intervalles non rendus (identité exacte) : section table_finale du rapport et lignes de texte de l'export identiques à celles du plan sans l'étape ; intervalles rendus : elles n'en diffèrent que par les deux mentions", {
  egal <- function(x, y) identical(section_de(x, "table_finale"), section_de(y, "table_finale")) && identical(export_de(x), export_de(y))
  s <- section_de(XG$rendus, "table_finale"); e <- export_de(XG$rendus)
  s <- s[s != par(T2)]; s[s == par(MR[["zone_fermee_best_estimate_incertitude"]])] <- par(MR[["zone_fermee_best_estimate"]])
  e <- e[names(e) != "table_incertitude"]; e[["zone_fermee_best_estimate"]] <- MR[["zone_fermee_best_estimate"]]
  tous(list(refuses = egal(XG$refuses, XG$refuses_sans), rapport = identical(s, section_de(XG$rendus_sans, "table_finale")),
            export = identical(e, export_de(XG$rendus_sans))))
})
