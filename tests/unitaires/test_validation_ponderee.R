# -----------------------------------------------------------------------------
#  tests/unitaires/test_validation_ponderee.R : rapport observé / attendu en
#  montants de l'étape `validation` (E2.8 ; issue #633 ; ADR 0027, point 13.3 et
#  annotation du 24/12/2026, (b) et (g))
#
#  Objets éprouvés :
#  - calculer_validation() sous le rôle, relations independante,
#    ajustee_hors_outil et positionnee : cellules_montants, rapport_oa_pondere,
#    sous_groupes_ponderes, SMR en nombres gardé, grandeurs en décomptes non
#    calculées, statuts, diagnostics, avertissement, absence de tirage ;
#  - rapports_montants() et bornes_sous_groupe(), en appel direct : cas limites et
#    gardes (corrections d'actuary du 24/12/2026, § 1.5) ;
#  - mention validation_ponderee du rapport figé ; rejeu ;
#  - loi vraie retrouvée sur un jeu simulé (constat).
#  L'admission de l'étape et le refus de la relation lissee sont dans
#  test_ponderation_montants.R ; la garde d'entrée seule, dans
#  test_positionnement_pondere.R.
#  Nature des attendus : valeurs de la spécification d'actuary (§ 6, calcul hors
#  moteur, 12 chiffres) et de ses corrections (§ 1.5) ; valeurs écrites à la
#  main ; identités, exactes ou à 1e-12 en relatif, quand le nom du test le dit ;
#  constat de simulation, quand il le dit.
#  Graines : plage 22 520 100 à 22 520 999, réservée aux tests de B73. La graine
#  du plan (1 ou 2, graines de garde) est sans effet sous le rôle.
# -----------------------------------------------------------------------------

D <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(e) e)
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], unlist(l[!k]), collapse = " ; ") }
proche <- function(a, b, rel = 1e-12) length(a) == length(b) && identical(is.na(a), is.na(b)) &&
  all(abs(a - b) <= rel * abs(b), na.rm = TRUE)
nu <- function(l) unlist(l, use.names = FALSE)
VU <- list(date_certification = D(character(0)), echeance_validite = D(character(0)), usage_declare = character(0))
DM <- list(nature = "capital décès", date_mesure = "constant", reassurance = "brut")
FF <- c("borne_inf_fay_feuer", "borne_sup_fay_feuer")
LN <- c("borne_inf_asymptotique", "borne_sup_asymptotique")
BORNES <- c(FF, LN)
RELATIONS <- c("independante", "ajustee_hors_outil", "positionnee")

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
sans <- function(...) ROLES[!(names(ROLES) %in% c(...))]
TABLE <- table_reference(data.frame(age = 51:52, sexe = "ensemble", qx = -expm1(-c(0.365, 0.73))), "forces 0,365 et 0,73",
                         "importee", "test_validation_ponderee.R")
plan_de <- function(relation, segmentation = character(0), pondere = TRUE, plage = c(51, 52), tranches = c(51, 52),
                    par_annee = FALSE, replications = 99, graine = 1L, periode = c("2021-01-01", "2022-12-31")) {
  p <- list(transition = list(depart = "vivant", arrivee = "deces"),
            periode = list(debut = D(periode[1L]), fin = D(periode[2L])), delai_declaration = 0)
  if (pondere) p$definition_montant <- DM
  c(p, list(segmentation = segmentation, validite_usage = VU,
            etapes = c(list(donnees = list(exclusions = character(0)),
                            exposition = list(convention = "plus_fine", par_annee = par_annee)),
                       if (relation == "positionnee")
                         list(positionnement = list(methode = "smr", table_reference = "t", plage_ages = plage, niveau = 0.95)),
                       list(validation = list(table_reference = "t", relation_table = relation, plage_ages = plage,
                                              tranches_age = tranches, niveau = 0.95, replications = replications))),
            graine = graine))
}
construire <- function(relation, d = JEU, roles = ROLES, table = TABLE, ...)
  construire_table(d, roles, plan_de(relation, pondere = "montant" %in% names(roles), ...), tables_reference = list(t = table))
val <- function(x) x$etapes$validation$resultat
lignes_de <- function(x, regroupement) { s <- val(x)$sous_groupes_ponderes; s[s$regroupement == regroupement, ] }

# --- jeu du § 6, quatre jeux d'identifiants (critère 8) ----------------------------------------

IDS <- list(oui_oui = character(0), oui_non = "id_contrat", non_oui = "id_tete", non_non = c("id_tete", "id_contrat"))
CONFIG <- list(oui_oui = c("a", NA), oui_non = c("a", "b"), non_oui = c("c", NA), non_non = c("c", "d"))
AVERT <- lapply(list(a = "chevauchements", b = c("ponderation_lignes_identiques", "chevauchements"),
                     c = c("unite_contrat", "ponderation_unite_contrat"), d = c("unite_contrat", "ponderation_unite_contrat")),
                c, "role_non_employe", "validation_ponderee_sans_tirage")
# Ensemble, independante : D, D^w, A^w, V, w_M, rapport, bornes (BORNES),
# concentration, décès effectifs, SMR en nombres.
GLOBAL <- list(
  a = c(3, 1190, 914.23, 1024100, 1000, 1.3016418188, 0.0785018380342, 6.26772125138, 0.245826152357, 6.89215288203,
        0.976467141881, 1.38277511962, 0.720980533526),
  b = c(3, 1240, 941.53, 1041600, 1000, 1.31700529988, 0.0916114478734, 6.1434370359, 0.262423019719, 6.60956863381,
        0.960061443932, 1.47619047619, 0.720980533526),
  c = c(4, 1190, 914.23, 1014100, 1000, 1.3016418188, 0.0802500139279, 6.25649113879, 0.247839713097, 6.83615794771,
        0.986096045755, 1.39641061039, 0.849798172934),
  d = c(5, 1240, 941.53, 1016600, 1000, 1.31700529988, 0.096374827104, 6.11636439008, 0.267584256064, 6.48208151495,
        0.983671060397, 1.51249262247, 0.951837045498))
# Sous-groupes 51 puis 52 : rapport, bornes (BORNES).
A51 <- c(0.195093400966, 0.00493933726465, 4.47634986441, 0.0274815381346, 1.38498198005)
B51 <- c(0.186715212622, 0.00472721990091, 4.28411526257, 0.0263013572503, 1.32550462293)
TRANCHES_INDEPENDANTE <- list(
  a = c(A51, 1.62154540327, 0.083672504452, 8.03698025193, 0.2893831278, 9.08625708368),
  b = c(B51, 1.64993812732, 0.0998063109492, 7.91093185069, 0.311950327087, 8.72669648853),
  c = c(A51, 1.62154540327, 0.0856717205712, 8.02243979664, 0.291838194618, 9.00981963073),
  d = c(B51, 1.64993812732, 0.105359099567, 7.8757331608, 0.318297209566, 8.55268517023))
PART_51 <- c(a = 0.224265228662, b = 0.227533907576, c = 0.224265228662, d = 0.227533907576)
TRANCHES_POSITIONNEE <- list(
  a = c(0.149882554592, 0.00211099732336, 3.72259918186, 0.011377091501, 1.43175795005,
        1.2457692891, 0.212895501612, 1.28849010465, 0.875178606176, 1.28581127317),
  b = c(0.14177255979, 0.00203299175172, 3.55333803022, 0.0111600756817, 1.33537027223,
        1.25279535888, 0.24790099517, 1.29395637588, 0.901214940987, 1.29126794581),
  c = c(0.149882554592, 0.00211093943458, 3.7098896168, 0.0114404840703, 1.42634843434,
        1.2457692891, 0.216569841889, 1.28849012139, 0.876742499305, 1.28579294635),
  d = c(0.14177255979, 0.00203285865168, 3.52128622033, 0.0113056965248, 1.32331860149,
        1.25279535888, 0.257342022574, 1.29395641508, 0.904764823323, 1.29122505243))
# Par sexe, positionnee, H : 51 (rapport 0), borne supérieure de Fay-Feuer ; 52,
# rapport = borne supérieure = 1 / pi, puis borne inférieure.
HOMMES <- list(a = c(5.594674285, 1.16344314559, 0.249031981899), b = c(5.12785995857, 1.17266548463, 0.287261059754),
               c = c(5.57082972856, 1.16344314559, 0.252929211209), d = c(5.0711044933, 1.17266548463, 0.297060769671))
en_ligne <- function(s) as.vector(t(as.matrix(s[c("rapport_oa", BORNES)])))
for (n in names(IDS)) for (rep in 1:2) {
  d <- if (rep == 1L) JEU else REPETE
  cfg <- CONFIG[[n]][rep]
  r <- sans(IDS[[n]])
  if (is.na(cfg))
    verifier(sprintf("critère 8, identifiants %s, K2 répétée (valeur écrite à la main) : refus ligne_invalide, contrat_duplique, sous les relations independante et positionnee", n), {
      e <- lapply(c("independante", "positionnee"), function(q) refus_de(construire(q, d, r)))
      all(vapply(e, function(k) !is.null(k) && identical(k$motif, "ligne_invalide") &&
                   identical(k$details$lignes, list(contrat_duplique = 2:3)), NA))
    })
  else {
    verifier(sprintf("critère 8, identifiants %s%s, configuration %s (valeurs de la spécification, 12 chiffres), independante : ensemble, SMR en nombres, tranches 51 et 52 ; avertissements", n, if (rep == 2L) ", K2 répétée" else "", cfg), {
      x <- construire("independante", d, r); e <- val(x)$rapport_oa_pondere; s <- val(x)$statistiques
      g <- unlist(e[c("evenements", "evenements_ponderes", "attendus_ponderes", "somme_carres_montants", "montant_maximal",
                      "rapport_oa", BORNES, "concentration_montant", "deces_effectifs")], use.names = FALSE)
      tous(list(ensemble = proche(c(g, s$valeur[s$statistique == "smr" & s$grandeur == "smr"]), GLOBAL[[cfg]], 2e-11),
                tranches = proche(en_ligne(lignes_de(x, "tranche")), TRANCHES_INDEPENDANTE[[cfg]], 2e-11),
                avertissements = if (setequal(x$avertissements$code, AVERT[[cfg]])) TRUE else paste(x$avertissements$code, collapse = ", ")))
    })
    verifier(sprintf("critère 8, identifiants %s%s, configuration %s (valeurs de la spécification, 12 chiffres), positionnee : part, rapport et bornes des tranches ; ensemble à 1, sans borne ; par sexe, cas limites, tranche seule sans borne, segments contraints", n, if (rep == 2L) ", K2 répétée" else "", cfg), {
      x <- construire("positionnee", d, r); y <- construire("positionnee", d, r, segmentation = "sexe")
      e <- val(x)$rapport_oa_pondere; s <- lignes_de(x, "tranche"); b <- lignes_de(y, "segment_tranche")
      h <- b[b$sexe == "H", ]; m <- HOMMES[[cfg]]; pi_ <- PART_51[[cfg]]
      tr <- lignes_de(y, "tranche"); sg <- lignes_de(y, "segment")
      tous(list(ensemble = proche(e$rapport_oa, 1) && all(is.na(e[BORNES])) && identical(e$etat, "contraint_par_positionnement"),
                part = proche(s$part_attendus, c(pi_, 1 - pi_), 1e-11), tranches = proche(en_ligne(s), TRANCHES_POSITIONNEE[[cfg]], 1e-10),
                etat = all(s$etat == "produite") && all(b$etat == "produite"),
                hommes_51 = identical(h$rapport_oa[1L], 0) && identical(h$borne_inf_fay_feuer[1L], 0) && proche(h$borne_sup_fay_feuer[1L], m[1L], 1e-10),
                hommes_52 = proche(c(h$rapport_oa[2L], h$borne_sup_fay_feuer[2L], 1 / h$part_attendus[2L], h$borne_inf_fay_feuer[2L]),
                                   m[c(2L, 2L, 2L, 3L)], 1e-10),
                log_normal = all(is.na(b[LN])),
                tranche_seule = all(tr$etat == "bornes_non_definies") && all(is.na(tr[BORNES])) && !anyNA(tr$rapport_oa),
                segments = all(sg$etat == "contraint_par_positionnement") && all(is.na(sg[BORNES])) && proche(sg$rapport_oa, c(1, 1))))
    })
  }
}

# --- structure, états, décomptes (critères 4, 5, 7, 14) ------------------------------------------

XS <- lapply(stats::setNames(RELATIONS, RELATIONS), construire, segmentation = "sexe", par_annee = TRUE)
XN <- lapply(stats::setNames(RELATIONS, RELATIONS), construire, roles = sans("montant"), segmentation = "sexe", par_annee = TRUE)
SOMMES <- c("evenements", "evenements_ponderes", "attendus_ponderes", "somme_carres_montants", "montant_maximal")
verifier("critère 14 (valeur écrite à la main) : colonnes, ordre et types des trois tables en montants, placées après monte_carlo ; clés, lignes et ordre de sous_groupes ; absentes sans le rôle ; trois relations", {
  tous(lapply(stats::setNames(RELATIONS, RELATIONS), function(q) {
    v <- val(XS[[q]]); w <- val(XN[[q]]); g <- v$sous_groupes_ponderes; e <- v$rapport_oa_pondere; cm <- v$cellules_montants
    cles <- c("regroupement", "sexe", "tranche_debut", "tranche_fin", "annee", "cellules_retenues")
    types <- function(d, entiers, textes) identical(unname(vapply(d, typeof, "")),
      ifelse(names(d) %in% entiers, "integer", ifelse(names(d) %in% textes, "character", "double")))
    tous(list(noms = identical(names(v), c(names(w), "cellules_montants", "rapport_oa_pondere", "sous_groupes_ponderes")),
              cellules = identical(names(cm), c("sexe", "age", "annee", "evenements", "evenements_ponderes",
                                                "exposition_centrale_ponderee", "attendus_ponderes", "somme_carres_montants",
                                                "montant_maximal", "tranche_age", "etat")),
              ensemble = nrow(e) == 1L && identical(names(e), c(SOMMES, "rapport_oa", BORNES, "concentration_montant",
                                                                "deces_effectifs", "etat")),
              groupes = identical(names(g), c(cles, SOMMES, "part_attendus", "rapport_oa", BORNES, "concentration_montant",
                                              "concentration_montant_reste", "deces_effectifs", "etat")),
              lignes = identical(g[cles], v$sous_groupes[cles]) && identical(g[cles], w$sous_groupes[cles]) && nrow(g) == 10L,
              decomptes = identical(g$evenements, v$sous_groupes$observes) && identical(cm[c("sexe", "age", "annee", "etat", "tranche_age")],
                                                                                         v$cellules[c("sexe", "age", "annee", "etat", "tranche_age")]),
              types = types(cm, c("age", "annee", "evenements", "tranche_age"), c("sexe", "etat")) && types(e, "evenements", "etat") &&
                types(g, c("tranche_debut", "tranche_fin", "annee", "cellules_retenues", "evenements"), c("regroupement", "sexe", "etat"))))
  }))
})
verifier("critères 4 et 5 (identité exacte), trois relations : SMR en nombres, attendus, écart, événements et, sous independante, bornes exactes identical() à la construction sans le rôle ; toute autre ligne présente, NA, non_calcule_sous_ponderation, statut « non calculé » ; sous positionnee, événements seuls ; mêmes lignes ; aucune séquence, aucun tirage", {
  tous(lapply(stats::setNames(RELATIONS, RELATIONS), function(q) {
    a <- val(XS[[q]]); b <- val(XN[[q]]); s <- a$statistiques; t <- b$statistiques
    g <- c("observes", if (q != "positionnee") c("attendus", "smr", "ecart", "borne_inf_exacte", "borne_sup_exacte"))
    k <- s$statistique == "smr" & s$grandeur %in% g
    tous(list(lignes = identical(s[1:2], t[1:2]), gardees = sum(k) == length(g) && identical(s[k, ], t[k, ]),
              ajustee = q != "ajustee_hors_outil" || identical(s$etat[k], c(rep("produite", 4L), rep("ddl_non_etabli", 2L))),
              autres = all(is.na(s$valeur[!k])) && all(s$etat[!k] == "non_calcule_sous_ponderation") &&
                identical(unique(s$statut[!k]), tablexp:::texte_moteur(tablexp:::NON_CALCULE)),
              sequences = nrow(a$sequences_runs) == 0L && identical(lapply(a$sequences_runs, class), lapply(b$sequences_runs, class)),
              tirages = identical(a$monte_carlo, list(replications = 99, tirages_effectues = 0L, graine = 1L))))
  }))
})
verifier("critères 4, 5 et 7 (identité exacte), tables en décomptes : sous_groupes, SMR et bornes identical() à ceux sans le rôle, p-valeurs NA (tests_non_calcules_sous_ponderation) sous independante, table identical() sous ajustee_hors_outil, événements seuls sous positionnee ; cellules, taux bruts identical(), résidus et fluctuation NA, attendus NA sous positionnee ; statuts correspondants", {
  P <- c("p_inferieure", "p_superieure", "p_centrale", "p_inferieure_asymptotique", "p_superieure_asymptotique", "p_centrale_asymptotique")
  R <- c("attendus", "smr", "borne_inf_exacte", "borne_sup_exacte")
  g <- lapply(XS, function(x) val(x)$sous_groupes); h <- lapply(XN, function(x) val(x)$sous_groupes)
  st <- function(x) x$etapes$validation$parametres$statuts_sous_groupes
  nc <- tablexp:::texte_moteur(tablexp:::NON_CALCULE)
  a <- g$independante; b <- h$independante; p <- g$positionnee; u <- h$positionnee
  F_ <- c("residu_reponse", "residu_pearson", "residu_deviance", "fluctuation_inf_exacte", "fluctuation_sup_exacte",
          "fluctuation_inf_asymptotique", "fluctuation_sup_asymptotique")
  cel <- vapply(RELATIONS, function(q) {
    x <- val(XS[[q]])$cellules; y <- val(XN[[q]])$cellules
    v <- c("sexe", "age", "annee", "exposition_centrale", "evenements", "qx_table", "taux_table", "taux_brut", "probabilite_brute",
           "tranche_age", "etat", if (q != "positionnee") "attendus")
    identical(names(x), names(y)) && identical(x[v], y[v]) && all(is.na(x[F_])) && (q != "positionnee" || all(is.na(x$attendus)))
  }, NA)
  tous(list(independante = identical(a[setdiff(names(a), c(P, "etat"))], b[setdiff(names(b), c(P, "etat"))]) && all(is.na(a[P])) &&
              all(a$etat == "tests_non_calcules_sous_ponderation") && all(b$etat == "produite"),
            ajustee = identical(g$ajustee_hors_outil, h$ajustee_hors_outil),
            positionnee = identical(p[setdiff(names(p), c(R, P, "etat"))], u[setdiff(names(u), c(R, P, "etat"))]) &&
              all(is.na(p[c(R, P)])) && all(p$etat == "non_calcule_sous_ponderation"),
            cellules = all(cel),
            statuts = identical(st(XS$ajustee_hors_outil), st(XN$ajustee_hors_outil)) &&
              identical(st(XS$independante)$statut == nc, st(XS$independante)$grandeur %in% c("p_valeurs", "p_valeurs_asymptotiques")) &&
              identical(st(XS$independante)[1:2, ], st(XN$independante)[1:2, ]) && all(st(XS$positionnee)$statut == nc)))
})
verifier("critère 7, relation positionnee : la table validée est la table pondérée : smr_positionnement = theta^w de smr_pondere, taux_positionne = theta^w mu~, attendus pondérés = theta^w E^w mu~ (1e-14 en relatif) ; qx de la table positionnée = 1 - exp(-taux_positionne)", {
  x <- XS$positionnee; v <- val(x); w <- x$etapes$positionnement$resultat
  th <- w$smr_pondere$smr[match(v$cellules$sexe, w$smr_pondere$sexe)]; cm <- v$cellules_montants
  tp <- w$table_positionnee; k <- match(paste(v$cellules$sexe, v$cellules$age), paste(tp$sexe, tp$age))
  tous(list(theta = identical(v$cellules$smr_positionnement, th) && !any(th %in% w$smr$smr),
            taux = identical(v$cellules$taux_positionne, th * v$cellules$taux_table),
            attendus = proche(cm$attendus_ponderes, th * w$cellules_montants$attendus_ponderes, 1e-14) &&
              identical(cm[SOMMES[-3L]], w$cellules_montants[SOMMES[-3L]]),
            table = proche(-expm1(-v$cellules$taux_positionne), tp$qx[k], 1e-14)))
})
verifier("aucune cellule retenue (valeur écrite à la main), relations independante et ajustee_hors_outil : toute grandeur NA sous aucune_cellule_retenue, sommes nulles, rapport NA ; les événements sont restitués en diagnostics, en nombres et en montants ; aucun refus", {
  t0 <- table_reference(data.frame(age = 51:52, sexe = "ensemble", qx = c(0, 0)), "q nul", "importee", "test")
  tous(lapply(c(independante = "independante", ajustee = "ajustee_hors_outil"), function(q) {
    x <- construire(q, table = t0); v <- val(x); g <- x$etapes$validation$diagnostics
    e <- rbind(v$rapport_oa_pondere, v$sous_groupes_ponderes[names(v$rapport_oa_pondere)])
    tous(list(etats = all(c(v$statistiques$etat, v$sous_groupes$etat, e$etat) == "aucune_cellule_retenue"),
              valeurs = all(is.na(v$statistiques$valeur)) && all(is.na(e[c("rapport_oa", BORNES, "concentration_montant", "deces_effectifs")])),
              sommes = all(e[SOMMES] == 0),
              diagnostics = identical(c(g$evenements_ponderes_sans_attendu, g$evenements_ponderes_hors_plage, g$evenements_ponderes_total), c(1190, 0, 1190)) &&
                identical(g$evenements_sans_attendu, 3L)))
  }))
})
verifier("critère 15 (valeur écrite à la main) : q~ nul à 51 ans, plage 51-52 puis 52 seule : D^w retenu (1 150), sans attendu (40) et hors plage (40) font le total (1 190) ; le groupe de 51 ans, à événement sans attendu, n'a ni rapport ni descriptif", {
  t0 <- table_reference(data.frame(age = 51:52, sexe = "ensemble", qx = c(0, -expm1(-0.73))), "q nul à 51", "importee", "test")
  f <- function(x) { g <- x$etapes$validation$diagnostics
    c(val(x)$rapport_oa_pondere$evenements_ponderes, g$evenements_ponderes_sans_attendu, g$evenements_ponderes_hors_plage, g$evenements_ponderes_total) }
  x <- construire("independante", table = t0); y <- construire("independante", table = t0, plage = c(52, 52), tranches = 52)
  s <- lignes_de(x, "tranche")
  tous(list(plage = identical(f(x), c(1150, 40, 0, 1190)), hors = identical(f(y), c(1150, 0, 40, 1190)),
            groupe = identical(s$etat, c("aucune_cellule_retenue", "produite")) && identical(s$evenements, c(0L, 2L)) &&
              is.na(s$rapport_oa[1L]) && is.na(s$concentration_montant[1L])))
})

# --- par année (critère 13) -------------------------------------------------------------------------

verifier("critère 13, par_annee = TRUE (l'année 2021 est l'âge 51, 2022 l'âge 52 ; valeurs de la spécification) : rapport par année avec bornes sous independante, seul sous ajustee_hors_outil ; sous positionnee, bornes_non_definies avec deux segments et, sans segmentation, deux intervalles, état produite", {
  a <- lapply(XS, lignes_de, "annee"); y <- lignes_de(construire("positionnee", par_annee = TRUE), "annee")
  r <- TRANCHES_INDEPENDANTE$a[c(1L, 6L)]
  tous(list(annees = all(vapply(a, function(s) identical(s$annee, 2021:2022), NA)),
            independante = proche(en_ligne(a$independante), TRANCHES_INDEPENDANTE$a, 2e-11) && all(a$independante$etat == "produite"),
            ajustee = proche(a$ajustee_hors_outil$rapport_oa, r, 2e-11) && all(is.na(a$ajustee_hors_outil[BORNES])) &&
              all(a$ajustee_hors_outil$etat == "ddl_non_etabli"),
            deux_segments = all(a$positionnee$etat == "bornes_non_definies") && all(is.na(a$positionnee[BORNES])) &&
              !anyNA(a$positionnee$rapport_oa) && all(is.na(a$positionnee$part_attendus)),
            sans_segmentation = proche(en_ligne(y), TRANCHES_POSITIONNEE$a, 1e-10) && all(y$etat == "produite")))
})

# --- cas limites et gardes, appel direct (critère 11) --------------------------------------------------

# Un segment de deux cellules, b puis r ; A^w sous la table de référence, ramené à
# la table positionnée par theta^w = D^w_s / A^w_s.
cellule <- function(D, Dw, V, w, Aw) data.frame(evenements = D, evenements_ponderes = Dw, exposition_centrale_ponderee = 1,
                                                 attendus_ponderes = Aw, somme_carres_montants = V, montant_maximal = w)
R_ORDINAIRE <- cellule(3, 300, 30000, 100, 400)
direct <- function(b, r = R_ORDINAIRE, relation = "positionnee") {
  cm <- rbind(b, r)
  if (relation == "positionnee") cm$attendus_ponderes <- sum(cm$evenements_ponderes) / sum(cm$attendus_ponderes) * cm$attendus_ponderes
  tablexp:::rapports_montants(cm, 1:2, 2L, c(1L, 1L), c(TRUE, TRUE), relation, 0.95)[1L, ]
}
ORDINAIRE <- cellule(3, 300, 30000, 100, 400)
CAS <- list(
  T2 = list(cellule(0, 0, 0, 1e-165, 1e-163), R_ORDINAIRE, c(0, 0, 0.0967980757341, NA, NA)),
  T3 = list(ORDINAIRE, cellule(0, 0, 0, 1e-165, 1e-163), c(1, 1, 1, NA, NA)),
  T4 = list(cellule(10, 1e154, 1e307, 1e153, 1e154), cellule(1, 1e-153, 1e-306, 1e-153, 1e-152), c(1, 1, 1, 1, 1)),
  T9 = list(cellule(0, 0, 0, 50, 100), R_ORDINAIRE, c(0, 0, 2.73753193671, NA, NA)),
  T10 = list(cellule(1, 1000, 1e6, 1000, 800), R_ORDINAIRE,
             c(1.15384615385, 0.0895564689324, 1.46471784322, 0.38619393129, 1.4546074904)))
for (n in names(CAS))
  verifier(sprintf("critère 11, cas %s (corrections d'actuary, § 1.5, 12 chiffres) : rapport du sous-groupe à son segment, intervalles de Fay-Feuer et log-normal, état produite", n), {
    k <- CAS[[n]]; s <- direct(k[[1L]], k[[2L]])
    v <- unlist(s[c("rapport_oa", BORNES)], use.names = FALSE)
    if (proche(v, k[[3L]], 1e-11) && identical(s$etat, "produite")) TRUE else paste(format(v, digits = 13), collapse = " ; ")
  })
REFUS <- list(
  T1 = list(cellule(24, 2.4e154, 2.4e307, 1e153, 1e154), "evenements_ponderes", 2.4e154),
  T5 = list(cellule(0, 0, 0, 1, 0), "attendus_ponderes", 0),
  T6 = list(cellule(1, 1, 1, 1, NaN), "attendus_ponderes", NaN),
  T7 = list(cellule(0, 0, 0, 1e-300, 1e-300), "part_attendus", 1e-310),
  T8 = list(cellule(1, 1e150, 1e300, 1e150, 1e-200), "attendus_ponderes", 1e-200))
for (n in names(REFUS))
  verifier(sprintf("critère 11, cas %s (corrections d'actuary, § 1.5) : refus ponderation_hors_plage, module validation, grandeur citée ; hors T7, propre à la relation positionnee, sous independante aussi, valeur citée", n), {
    k <- REFUS[[n]]
    r <- if (n == "T7") cellule(3, 300, 30000, 100, 1e10) else R_ORDINAIRE
    ok <- function(e) !is.null(e) && identical(c(e$module, e$motif, e$details$grandeur), c("validation", "ponderation_hors_plage", k[[2L]]))
    a <- refus_de(direct(k[[1L]], r)); b <- refus_de(direct(k[[1L]], r, "independante"))
    # Sous positionnee, un attendu NaN gagne tout le segment ; T8 y est admis par la
    # première garde ou refusé selon theta^w : seule independante cite A^w de l'entrée.
    if (n == "T7") tous(list(positionnee = ok(a) && abs(a$details$valeur / k[[3L]] - 1) < 1e-3, independante = is.null(b)))
    else tous(list(positionnee = ok(a), independante = ok(b) && identical(b$details$valeur, k[[3L]])))
  })
verifier("critère 11, reste du segment (valeur écrite à la main) : sommes du reste hors plage, celles du sous-groupe et de l'ensemble admises séparément : refus somme_carres_montants, module validation", {
  # Reste de deux cellules et trois sous-groupes : aucun groupe seul ne porte à la
  # fois un petit carré et un grand montant exposé ; le reste du groupe 1, si.
  cm <- rbind(cellule(1, 1e10, 1e20, 1e10, 1e10), cellule(1, 1e-100, 1e-200, 1e-100, 1), cellule(0, 0, 0, 1e60, 1))
  f <- function(g) refus_de(tablexp:::rapports_montants(cm, g, max(g), rep(1L, 3L), rep(TRUE, 3L), "positionnee", 0.95))
  a <- f(1:3); b <- f(c(1L, 1L, 1L))
  tous(list(refus = !is.null(a) && identical(c(a$module, a$details$grandeur), c("validation", "somme_carres_montants")) &&
              identical(a$details$valeur, 1e-200), ensemble = is.null(b)))
})
verifier("garde de sortie, plafond 1 / pi (valeurs écrites à la main) : borne supérieure au-dessus du plafond de 1e-9 en relatif refusée sous rapport_oa, écart de 1e-13 admis ; sans plafond, admise", {
  f <- function(s, ...) refus_de(tablexp:::controler_rapports_montants(1, list(c(0.5, s)), "validation", "rapport_oa", ...))
  e <- f(2 * (1 + 1e-9), plafond = 2)
  !is.null(e) && identical(c(e$module, e$motif, e$details$grandeur), c("validation", "ponderation_hors_plage", "rapport_oa")) &&
    is.null(f(2 * (1 + 1e-13), plafond = 2)) && is.null(f(2 * (1 + 1e-9)))
})
verifier("gardes sur 5 000 couples aléatoires sous-groupe et reste (constat sur un tirage, graine 22520106 ; montants de 1e-160 à 1e160) : tout refus est ponderation_hors_plage sous une grandeur d'entrée, jamais rapport_oa ; tout couple admis a un rapport et des bornes de Fay-Feuer finis et ordonnés", {
  n <- 5000L
  g <- tablexp:::sous_graine(22520106L, {
    m <- matrix(sample(c(0, 1, 2, 10, 300), 2L * n, TRUE), n); w <- matrix(10^stats::runif(2L * n, -160, 160), n)
    list(D = m, w = w, part = matrix(10^stats::runif(2L * n, -3, 0), n), A = matrix(10^stats::runif(2L * n, -160, 160), n))
  })
  g$D[rowSums(g$D) == 0, 2L] <- 1
  r <- lapply(seq_len(n), function(i) {
    x <- g$w[i, ] * g$part[i, ]; k <- function(j) cellule(g$D[i, j], g$D[i, j] * x[j], g$D[i, j] * x[j]^2, g$w[i, j], g$A[i, j])
    tryCatch(direct(k(1L), k(2L)), refus_tablexp = function(e) e)
  })
  refuse <- vapply(r, inherits, NA, "refus_tablexp")
  grandeurs <- unique(vapply(r[refuse], function(e) e$details$grandeur, ""))
  a <- do.call(rbind, r[!refuse])
  tous(list(nombres = sum(refuse) > 100L && sum(!refuse) > 1000L,
            motifs = if (all(grandeurs %in% c("attendus_ponderes", "evenements_ponderes", "somme_carres_montants", "part_attendus"))) TRUE
                     else paste(grandeurs, collapse = ", "),
            finis = all(is.finite(a$rapport_oa) & is.finite(a$borne_inf_fay_feuer) & is.finite(a$borne_sup_fay_feuer)),
            ordre = all(a$borne_inf_fay_feuer <= a$rapport_oa * (1 + 1e-12) & a$rapport_oa <= a$borne_sup_fay_feuer * (1 + 1e-12))))
})
# Deux cellules admises une à une par l'étape exposition, dont la réunion sort de
# la plage : un décès de 5e153 à 51 ans, un à 52 ans.
EXTREME <- JEU[c(6L, 7L), ]; EXTREME$montant <- 5e153
verifier("critère 9, garde atteinte par la construction (valeur écrite à la main) : deux cellules admises par l'étape exposition, ensemble refusé, evenements_ponderes, module validation ; construire_table() et rejouer_fiche()", {
  a <- refus_de(construire("independante", EXTREME))
  fi <- construire("independante")$fiche; fi$empreintes$donnees <- tablexp:::empreinte_donnees(EXTREME, ROLES)
  b <- refus_de(rejouer_fiche(EXTREME, fi, tables_reference = list(t = TABLE)))
  tous(list(motif = !is.null(a) && identical(c(a$module, a$motif), c("validation", "ponderation_hors_plage")),
            details = identical(a$details, list(grandeur = "evenements_ponderes", valeur = 1e154)),
            message = identical(conditionMessage(a), paste("Validation : « evenements_ponderes », agrégé sur un groupe de cellules, hors",
                                                           "de la plage de calcul du moteur ; vérifier la colonne du rôle « montant » et",
                                                           "son unité ; la construction est refusée.")),
            rejeu = !is.null(b) && identical(conditionMessage(a), conditionMessage(b)) && identical(a$details, b$details)))
})

# --- montants 1, montants x 100, aléa (critères 1, 2, 3, 6, 9, 12) ------------------------------------------

GRAINES_VALIDATION_PONDEREE <- c(jeu = 22520107L, montants = 22520108L)
FACTEURS <- c(H = 1, F = 0.6)
GM <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
VRAIE <- table_reference(data.frame(age = rep(0:120, 2L), sexe = rep(c("H", "F"), each = 121L), qx = c(GM$qx, 0.6 * GM$qx)),
                         "loi vraie du jeu simulé", "importee", "test_validation_ponderee.R")
PER <- c("2015-01-01", "2024-12-31")
# 20 000 têtes, une à trois lignes ; montants tirés par contrat sans lire le jeu,
# donc indépendants de la mortalité.
SIM <- local({
  j <- simuler_portefeuille(list(deces = list(table = GM, facteurs = FACTEURS),
                                 rachat = list(table = tablexp:::table_constante(0.05, 0:120, "rachat 5 %"),
                                               facteurs = c(H = 1, F = 1))),
                            list(mode = "uniforme_multi", n = 20000, proportion_hommes = 0.5, age_min = 40, age_max = 85,
                                 origine = D("2005-01-01"), loi_contrats = c(0.6, 0.3, 0.1)),
                            list(debut = D(PER[1L]), fin = D(PER[2L])), GRAINES_VALIDATION_PONDEREE[["jeu"]])
  j$montant <- tablexp:::sous_graine(GRAINES_VALIDATION_PONDEREE[["montants"]], exp(stats::rnorm(nrow(j), 5, 1)))
  j
})
RS <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
        date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie", montant = "montant")
TS <- table_reference(data.frame(age = 0:120, sexe = "ensemble", qx = 0.8 * GM$qx), "Gompertz-Makeham x 0,8", "importee",
                      "test_validation_ponderee.R")
sim <- function(relation, d = SIM, roles = RS, table = TS, segmentation = "sexe", ...)
  construire(relation, d, roles, table, segmentation = segmentation, plage = c(45, 90), tranches = c(45, 65, 80), periode = PER, ...)
UN <- SIM[!duplicated(SIM$id_tete), ]; UN$montant <- 1
verifier("critères 1 et 12 (identités à 1e-12 en relatif ; graine 22520107) : montant 1, un contrat par tête : sous independante, rapport et bornes de Fay-Feuer égaux au SMR et à ses bornes exactes, ensemble et sous-groupes ; sous positionnee, sous-groupes d'un segment, bornes de Fay-Feuer égales aux bornes binomiales exactes de la construction sans le rôle", {
  s <- RS[names(RS) != "montant"]
  a <- val(sim("independante", UN)); b <- val(sim("independante", UN, s)); p <- val(sim("positionnee", UN)); q <- val(sim("positionnee", UN, s))
  st <- function(g) b$statistiques$valeur[b$statistiques$statistique == "smr" & b$statistiques$grandeur == g]
  E <- c("smr", "borne_inf_exacte", "borne_sup_exacte"); G <- c("rapport_oa", FF)
  k <- q$sous_groupes$etat == "produite"
  tous(list(ensemble = proche(nu(a$rapport_oa_pondere[G]), nu(lapply(E, st))) && a$rapport_oa_pondere$evenements > 1000L,
            sous_groupes = proche(nu(a$sous_groupes_ponderes[G]), nu(b$sous_groupes[E])),
            positionnee = sum(k) == 6L && identical(p$sous_groupes_ponderes$etat == "produite", k) &&
              proche(nu(p$sous_groupes_ponderes[k, G]), nu(q$sous_groupes[k, E]))))
})
XI <- sim("independante"); XP <- sim("positionnee")
verifier("critère 2 (identité à 1e-12 en relatif ; graines 22520107 et 22520108) : montants x 100, plusieurs contrats par tête : rapports, bornes, part et descriptifs inchangés, ensemble et sous-groupes, relations independante et positionnee", {
  d <- SIM; d$montant <- 100 * d$montant
  k <- c("rapport_oa", BORNES, "concentration_montant", "deces_effectifs"); kg <- c(k, "part_attendus", "concentration_montant_reste")
  f <- function(x, y) proche(unlist(val(y)$rapport_oa_pondere[k]), unlist(val(x)$rapport_oa_pondere[k])) &&
    proche(unlist(val(y)$sous_groupes_ponderes[kg]), unlist(val(x)$sous_groupes_ponderes[kg]))
  tous(list(independante = f(XI, sim("independante", d)), positionnee = f(XP, sim("positionnee", d))))
})
verifier("critère 3, relation positionnee : ensemble et segments à 1 (1e-12), sans borne, contraint_par_positionnement ; partie d'un seul segment, deux intervalles, produite, part et concentration du reste renseignées ; plusieurs segments dont un partiel, bornes_non_definies ; part et reste NA ailleurs", {
  e <- val(XP)$rapport_oa_pondere; g <- val(XP)$sous_groupes_ponderes
  s <- g$regroupement == "segment"; p <- g$regroupement == "segment_tranche"; t <- g$regroupement == "tranche"
  tous(list(un = proche(c(e$rapport_oa, g$rapport_oa[s]), rep(1, 3L)) && all(is.na(e[BORNES])) && all(is.na(g[s, BORNES])) &&
              all(c(e$etat, g$etat[s]) == "contraint_par_positionnement"),
            partie = sum(p) == 6L && all(g$etat[p] == "produite") && !anyNA(g[p, c(BORNES, "part_attendus", "concentration_montant_reste")]) &&
              all(g$borne_inf_fay_feuer[p] < g$rapport_oa[p] & g$rapport_oa[p] < g$borne_sup_fay_feuer[p] &
                    g$borne_sup_fay_feuer[p] <= 1 / g$part_attendus[p]) && proche(as.vector(rowsum(g$part_attendus[p], g$sexe[p])), c(1, 1)),
            tranches = sum(t) == 3L && all(g$etat[t] == "bornes_non_definies") && all(is.na(g[t, BORNES])),
            ailleurs = all(is.na(g[!p, c("part_attendus", "concentration_montant_reste")]))))
})
verifier("critère 6 (identité exacte), relations independante et positionnee : aucun tirage, générateur global inchangé, même sous 2 147 483 647 réplications ; replications et graine ne changent que leurs échos et les empreintes ; un avertissement validation_ponderee_sans_tirage, texte d'actuary", {
  neutre <- function(x) {
    x$execution <- NULL; x$fiche$plan$graine <- NULL; x$fiche$plan$etapes$validation$replications <- NULL
    x$fiche$graine <- NULL; x$fiche$empreintes$resultat <- NULL
    x$etapes$validation$parametres$replications <- NULL
    x$etapes$validation$resultat$monte_carlo[c("replications", "graine")] <- NULL
    x
  }
  texte <- paste("Étape validation sous le rôle « montant » : aucun test n'est défini sur des montants et aucun tirage n'est effectué.",
                 "Les paramètres replications et graine, exigés par la forme du plan, sont sans effet sur les résultats. Les tests",
                 "relèvent d'une construction sans le rôle « montant » sur les mêmes données ; ils y portent sur des décomptes et,",
                 "sous la relation « positionnee », sur la table positionnée non pondérée, non sur la table pondérée.")
  tous(lapply(c(independante = "independante", positionnee = "positionnee"), function(q) {
    set.seed(3L); g <- .Random.seed
    a <- construire(q); inchange <- identical(g, .Random.seed)
    b <- construire(q, replications = 2147483647, graine = 2L)
    tous(list(generateur = inchange && identical(g, .Random.seed), echos = identical(neutre(a), neutre(b)),
              differents = !identical(a$fiche$empreintes$resultat, b$fiche$empreintes$resultat),
              tirages = identical(val(b)$monte_carlo, list(replications = 2147483647, tirages_effectues = 0L, graine = 2L)),
              avertissement = {
                w <- a$avertissements[a$avertissements$code == "validation_ponderee_sans_tirage", ]
                identical(w$message, texte) && identical(w$etape, "validation") && identical(w$nombre, 1L)
              }))
  }))
})
verifier("critère 9 (identité exacte) : rejeu de la fiche relue, objet identical() hors execution, trois relations, avertissement compris", {
  tous(lapply(XS, function(x) {
    r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(x$fiche)), tables_reference = list(t = TABLE))
    o <- Filter(function(o) is.list(o) && "etapes" %in% names(o), c(list(r), r))[[1L]]
    x$execution <- NULL; o$execution <- NULL
    identical(o, x) && sum(o$avertissements$code == "validation_ponderee_sans_tirage") == 1L
  }))
})

# --- loi vraie (critère 10) ----------------------------------------------------------------------------------

# Règle fixée avant le tirage : |D^w - A^w| <= 4 sqrt(V) sous la loi vraie. L'écart est
# une erreur d'estimation (exposition finie), non de Monte-Carlo ; une réplication,
# ni résultat exact ni mesure de couverture. Témoin de puissance :
# loi vraie x 0,8.
LV <- val(sim("independante", table = VRAIE))$rapport_oa_pondere
LV$z <- (LV$evenements_ponderes - LV$attendus_ponderes) / sqrt(LV$somme_carres_montants)
cat(sprintf("  -- loi vraie, montants indépendants (constat de simulation, une réplication) : %d décès, D^w / A^w %.4f, Z %.3f, décès effectifs %.0f\n",
            LV$evenements, LV$rapport_oa, LV$z, LV$deces_effectifs))
verifier("critère 10, loi vraie retrouvée (constat de simulation, une réplication ; graines 22520107 et 22520108) : 20 000 têtes, montants indépendants de la mortalité, validation contre la loi vraie : |D^w - A^w| <= 4 sqrt(V) ; témoin : hors de la région sous la loi vraie x 0,8", {
  t <- val(sim("independante", table = table_reference(data.frame(age = VRAIE$age, sexe = VRAIE$sexe, qx = 0.8 * VRAIE$qx),
                                                       "loi vraie x 0,8", "importee", "test")))$rapport_oa_pondere
  temoin <- abs(t$evenements_ponderes - t$attendus_ponderes) / sqrt(t$somme_carres_montants)
  if (length(unique(SIM$id_tete)) == 20000L && LV$evenements > 1000L && abs(LV$z) <= 4 && temoin > 4) TRUE
  else sprintf("Z = %.3f, témoin %.3f", LV$z, temoin)
})

# --- statuts (critère 14) ------------------------------------------------------------------------------------

stm <- function(x) x$etapes$validation$parametres$statuts_montants
verifier("critère 14 : statuts_montants, dernier élément des paramètres, une ligne par colonne de rapport_oa_pondere puis de sous_groupes_ponderes, dans l'ordre des colonnes, clés et etat exclus, trois relations ; absent sans le rôle ; hypothèse des intervalles à la place de l'hypothèse nulle", {
  tous(lapply(stats::setNames(RELATIONS, RELATIONS), function(q) {
    s <- stm(XS[[q]]); v <- val(XS[[q]]); p <- XS[[q]]$etapes$validation$parametres; n <- XN[[q]]$etapes$validation$parametres
    g <- setdiff(names(v$rapport_oa_pondere), "etat")
    h <- setdiff(names(v$sous_groupes_ponderes), c("regroupement", "sexe", "tranche_debut", "tranche_fin", "annee", "cellules_retenues", "etat"))
    tous(list(lignes = identical(s$table, rep(c("rapport_oa_pondere", "sous_groupes_ponderes"), c(length(g), length(h)))) &&
                identical(s$grandeur, c(g, h)) && identical(names(s), c("table", "grandeur", "statut")) && !anyNA(s$statut),
              place = identical(names(p), c(names(n), "statuts_montants")),
              autres = identical(p[setdiff(names(n), c("hypothese_nulle", "statuts_sous_groupes"))],
                                 n[setdiff(names(n), c("hypothese_nulle", "statuts_sous_groupes"))]),
              hypothese = startsWith(p$hypothese_nulle, "Aucune hypothèse nulle n'est testée : construction pondérée par les montants.")))
  }))
})
verifier("critère 14 : textes selon la relation (textes d'actuary) : bornes non produites sous ajustee_hors_outil et pour l'ensemble sous positionnee ; sous-groupes sous positionnee, partie d'un seul segment ; attendus de la table positionnée ; aucun « exact », aucun pourcentage", {
  b <- function(q, t) unique(stm(XS[[q]])$statut[stm(XS[[q]])$table == t & stm(XS[[q]])$grandeur %in% BORNES])
  a <- function(q) unique(stm(XS[[q]])$statut[stm(XS[[q]])$grandeur == "attendus_ponderes"])
  t <- unlist(lapply(XS, function(x) stm(x)$statut))
  E <- "rapport_oa_pondere"; G <- "sous_groupes_ponderes"
  tous(list(independante = length(b("independante", E)) == 2L && identical(b("independante", E), b("independante", G)) &&
              all(grepl(": table prise telle quelle ;", b("independante", E), fixed = TRUE)),
            ajustee = identical(b("ajustee_hors_outil", E), b("ajustee_hors_outil", G)) &&
              all(startsWith(b("ajustee_hors_outil", E), "non produites : nombre de paramètres")),
            ensemble = identical(b("positionnee", E), "non produites : rapport égal à 1 par construction (contraint_par_positionnement) ; NA"),
            sous_groupes = length(b("positionnee", G)) == 2L && all(grepl("il porte sur l'écart de forme, non sur le niveau de la table", b("positionnee", G), fixed = TRUE)),
            attendus = identical(a("independante"), a("ajustee_hors_outil")) && grepl("E^w mu~, mu~ = -ln(1 - q~)", a("independante"), fixed = TRUE) &&
              endsWith(a("positionnee"), "E^w theta^w mu~, attendus de la table positionnée"),
            sans_exact = length(t) == 78L && !any(grepl("exact", t, ignore.case = TRUE)) && !any(grepl("[0-9] ?%", t))))
})
verifier("critère 14 : sans id_tete, l'ajout « carrés … par contrat » suit le statut des bornes produites, de la somme des carrés, des deux concentrations et des décès effectifs, et d'eux seuls ; trois relations", {
  tous(lapply(stats::setNames(RELATIONS, RELATIONS), function(q) {
    s <- stm(construire(q, roles = sans("id_tete"), segmentation = "sexe", par_annee = TRUE)); t <- stm(XS[[q]])
    vises <- s$grandeur %in% c("somme_carres_montants", "concentration_montant", "concentration_montant_reste", "deces_effectifs") |
      (s$grandeur %in% BORNES & (q == "independante" | (q == "positionnee" & s$table == "sous_groupes_ponderes")))
    a <- s$statut != t$statut
    tous(list(lignes = identical(s[1:2], t[1:2]), vises = identical(a, vises) && sum(a) == c(independante = 15L, ajustee_hors_outil = 7L, positionnee = 11L)[[q]],
              prefixe = all(startsWith(s$statut[a], paste0(t$statut[a], " ; carrés"))),
              avec = !any(grepl("sommés par contrat", t$statut, fixed = TRUE))))
  }))
})
# Empreintes relevées le 25/12/2026 (#633), comme MD5_STATUTS_PONDERES
# (test_positionnement_pondere.R) : un texte visé ne change pas sans avis.
MD5_STATUTS_VALIDATION <- c(rapport = "8129abaefe22f821218b628f16e054fc", bornes = "432b18cb2a2e07a60bf0a2af0baab97d",
                            autres = "3e7868a76ecf90eacac1c85920695b6b", hypothese = "c931d56259df85beb774110bb15f975a")
verifier("textes de RAPPORT_OA_MONTANTS, de BORNES_OA_MONTANTS, d'ATTENDUS_OA_MONTANTS_POSITIONNEE et d'AUTRES_SOUS_GROUPES_MONTANTS, et de HYPOTHESE_VALIDATION_PONDEREE au MD5 épinglé", {
  o <- function(x) tablexp:::md5_octets(charToRaw(enc2utf8(paste(c(names(x), unname(x)), collapse = "\n"))))
  m <- c(o(tablexp:::RAPPORT_OA_MONTANTS), o(unlist(tablexp:::BORNES_OA_MONTANTS)),
         o(c(tablexp:::ATTENDUS_OA_MONTANTS_POSITIONNEE, tablexp:::AUTRES_SOUS_GROUPES_MONTANTS)), o(tablexp:::HYPOTHESE_VALIDATION_PONDEREE))
  if (identical(m, unname(MD5_STATUTS_VALIDATION))) TRUE else paste(m, collapse = " ; ")
})

# --- mention du rapport figé -----------------------------------------------------------------------------------

MR <- tablexp:::MENTIONS_RAPPORT
section <- function(x) {
  t <- rawToChar(ecrire_rapport(x)); Encoding(t) <- "UTF-8"
  l <- strsplit(t, "\n", fixed = TRUE)[[1L]]
  i <- match("<section id=\"etape_validation\">", l)
  l[i:(i + match("</section>", l[-seq_len(i)]))]
}
mention <- function(cle) paste0("<p>", tablexp:::echapper_html(MR[[cle]]), "</p>")
verifier("rapport figé, section etape_validation (ADR 0012, annotation du 24/12/2026, (a)), trois relations : validation_ponderee en tête sous le rôle, aucune mention de relation, d'hypothèse nulle, d'hypothèses des tests, de multiplicité ni de Monte-Carlo ; validation_reference_ponderee à la place de validation_reference, et l'inverse sans le rôle ; sans le rôle, validation_ponderee absente et mentions de relation présentes", {
  retirees <- c(grep("^validation_(independante|ajustee|positionnee|h0|hypotheses|monte_carlo)", names(MR), value = TRUE), "validation_multiplicite")
  tous(lapply(stats::setNames(RELATIONS, RELATIONS), function(q) {
    a <- section(XS[[q]]); b <- section(XN[[q]])
    p <- vapply(retirees, mention, "")
    tous(list(tete = identical(match(mention("validation_ponderee"), a), 3L), retirees = !any(p %in% a),
              reference = mention("validation_reference_ponderee") %in% a && !(mention("validation_reference") %in% a) &&
                mention("validation_reference") %in% b && !(mention("validation_reference_ponderee") %in% b),
              tables = any(grepl("sous_groupes_ponderes", a, fixed = TRUE)),
              sans = !(mention("validation_ponderee") %in% b) && sum(p %in% b) >= 2L))
  }))
})
verifier("rapport figé, sans id_tete sous le rôle : mention de l'unité contrat gardée, après validation_ponderee ; aucun « exact » dans validation_ponderee", {
  a <- section(construire("independante", roles = sans("id_tete")))
  match(mention("validation_unite_contrat"), a) > match(mention("validation_ponderee"), a) && !grepl("exact", MR[["validation_ponderee"]], fixed = TRUE)
})

# --- programmation -----------------------------------------------------------------------------------------------

verifier("calculer_validation() (appel direct) : colonnes pondérées sans recette, recette pondérée sans colonnes, relation lissee, positionnement non pondéré -> erreur de programmation ; recette NULL sans colonnes admise", {
  r <- tablexp:::deduire_recette(ROLES)
  f <- function(x, recette, relation = "independante", pos = NULL) tryCatch(tablexp:::calculer_validation(
    x$etapes$exposition$resultat$exposition, "sexe", TRUE, "dernier_anniversaire", TABLE, "t", relation, c(51, 52), c(51, 52), 0.95, 99, 1L,
    pos, NULL, NULL, "tete", recette), error = function(e) e)
  prog <- function(e) inherits(e, "error") && !inherits(e, "refus_tablexp") && grepl("incompatibles", conditionMessage(e), fixed = TRUE)
  a <- XS$positionnee; b <- XN$positionnee
  tous(list(sans_recette = prog(f(a, NULL)), sans_colonnes = prog(f(b, r)), lissee = prog(f(a, r, "lissee")),
            positionnement = prog(f(a, r, "positionnee", b$etapes$positionnement)) && prog(f(b, NULL, "positionnee", a$etapes$positionnement)),
            admises = identical(f(a, r)$resultat, val(XS$independante)) && identical(f(b, NULL)$resultat, val(XN$independante))))
})
