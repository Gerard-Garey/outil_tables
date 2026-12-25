# -----------------------------------------------------------------------------
#  tests/unitaires/test_fermeture_ponderee.R : fermeture d'une table pondérée par
#  les montants et étapes en aval, marge, cohérence et comparaison (E2.8 ; issue
#  #632, troisième commit ; ADR 0027, point 13 et annotation du 24/12/2026)
#
#  Objets éprouvés :
#  - observations_zone_fermee_ponderees() : par construction et, pour les gardes,
#    en appel direct ;
#  - calculer_fermeture() sous le rôle, par denuit_goderniaux, kannisto_k1 et
#    coale_kisker : tables en montants, tables en décomptes, statuts ;
#  - élément `ponderation` de x$table et complément des sorties par
#    construire_table(), sans marge, sous marge neutre et non neutre ; rejeu ;
#  - appel de la garde de sortie controler_rapports_montants() et ses arguments,
#    aux étapes positionnement, fermeture et validation, par construction ;
#  - mentions fermeture_ponderee, comparaison_table_ponderee et
#    comparaison_rente_ponderee du rapport figé.
#  Les refus des étapes et des méthodes non admises sont dans
#  test_ponderation_montants.R ; les gardes seules, dans
#  test_positionnement_pondere.R ; l'inventaire des mentions de l'export, dans
#  test_export.R.
#  Nature des attendus : valeurs de la spécification d'actuary (§ 6, calcul hors
#  moteur, 12 chiffres) ; valeurs écrites à la main ; formules réécrites dans le
#  test ; identités, exactes ou à 1e-12 en relatif, quand le nom du test le dit.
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
SOMMES <- c("evenements", "evenements_ponderes", "exposition_centrale_ponderee", "attendus_ponderes", "somme_carres_montants",
            "montant_maximal")

# Jeu de la spécification, § 6, naissances au 01/01/1930 (âges 91 et 92) ;
# référence : force 0,365 exp(0,1 (x - 91)) jusqu'à 91 ans, 0,73 à 92 ans.
JEU <- data.frame(
  contrat = paste0("K", 1:8), tete = c("T1", "T1", "T2", "T2", "T3", "T4", "T5", "T6"),
  sexe = c("H", "H", "H", "H", "F", "F", "H", "F"), naissance = D(rep("1930-01-01", 8)),
  entree = D(c("2021-01-01", "2021-07-01", "2021-01-01", "2021-10-01", "2021-01-01", "2021-04-01", "2022-01-01",
               "2021-01-01")),
  sortie = D(c("2022-07-01", "2022-07-01", "2021-10-01", NA, NA, "2021-09-01", "2022-10-01", "2022-04-01")),
  cause = c("deces", "deces", "rachat", "en_cours", "en_cours", "deces", "deces", "rachat"),
  montant = c(100, 50, 200, 80, 10, 40, 1000, 240), stringsAsFactors = FALSE)
REPETE <- JEU[c(1L, 2L, 2:8), ]; rownames(REPETE) <- NULL
ROLES <- c(id_contrat = "contrat", id_tete = "tete", sexe = "sexe", date_naissance = "naissance", date_entree = "entree",
           date_sortie = "sortie", cause_sortie = "cause", montant = "montant")
sans <- function(...) ROLES[!(names(ROLES) %in% c(...))]
TABLE <- table_reference(data.frame(age = 60:92, sexe = "ensemble",
                                    qx = -expm1(-c(0.365 * exp(0.1 * (60:91 - 91)), 0.73))), "forces du § 6", "importee",
                         "test_fermeture_ponderee.R")
modifier <- function(l, ...) { m <- list(...); l[names(m)] <- m; l }
FE <- list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = character(0), cle_segment = character(0),
           age_raccordement = 92, age_fin_table = 120, provenance_age_fin_table = "test", age_min_ajustement = 80,
           age_max_ajustement = 92, ages_sensibilite = 85, taux_techniques = 0, convention_paiement = "a_echoir",
           variantes_age_fin_table = numeric(0), variante_methode = "aucune")
plan_de <- function(fermeture, pondere, plage, segmentation, par_annee = FALSE, periode = c("2021-01-01", "2022-12-31"),
                    definition = DM, suite = list()) {
  p <- list(transition = list(depart = "vivant", arrivee = "deces"),
            periode = list(debut = D(periode[1L]), fin = D(periode[2L])), delai_declaration = 0)
  if (pondere) p$definition_montant <- definition
  c(p, list(segmentation = segmentation, validite_usage = VU,
            etapes = c(list(donnees = list(exclusions = character(0)),
                            exposition = list(convention = "plus_fine", par_annee = par_annee),
                            positionnement = list(methode = "smr", table_reference = "t", plage_ages = plage, niveau = 0.95),
                            fermeture = fermeture), suite)))
}
construire <- function(d = JEU, roles = ROLES, fermeture = FE, plage = c(60, 92), ...)
  construire_table(d, roles, plan_de(fermeture, "montant" %in% names(roles), plage, character(0), ...),
                   tables_reference = list(t = TABLE))
fer <- function(x) x$etapes$fermeture$resultat
groupe_de <- function(x, g) { d <- fer(x)$observations_groupes_ponderees; d[d$groupe == g, ] }

# --- jeu du § 6 : valeurs et quatre jeux d'identifiants (critères 4 et 6) ----------------------

# Plage 60-91, raccordement à 92 : 92 ans extrapolé ; plage 60-92 : remplacé.
FE91 <- modifier(FE, age_max_ajustement = 91)
X <- construire()
Y <- construire(fermeture = FE91, plage = c(60, 91))
verifier("critère 4, zone fermée du § 6 (valeurs de la spécification, 12 chiffres) : q92 fermé, A^w, rapport, bornes de Fay-Feuer et log-normales du groupe remplacee (plage 60-92) puis du groupe extrapolee (plage 60-91)", {
  v <- function(x, g) c(fer(x)$ages_fermes$qx[1L], unlist(groupe_de(x, g)[c("attendus_ponderes", "rapport_oa", BORNES)], use.names = FALSE))
  tous(list(remplacee = proche(v(X, "remplacee"), c(0.397244206571, 491.818687941, 2.33826007062, 0.120655317930, 11.5892838853,
                                                    0.417288971053, 13.1023356406), 1e-11),
            extrapolee = proche(v(Y, "extrapolee"), c(0.127630476464, 132.651662423, 8.66932218558, 0.447341096774, 42.9683751455,
                                                      1.54713865237, 48.5781588111), 1e-11)))
})
# Base du § 6 à 92 ans, sans segmentation : D, D^w, jours pondérés, V, w_M.
BASE92 <- list(a = c(2, 1150, 354600, 1022500, 1000), b = c(2, 1200, 363650, 1040000, 1000),
               c = c(3, 1150, 354600, 1012500, 1000), d = c(4, 1200, 363650, 1015000, 1000))
IDS <- list(oui_oui = character(0), oui_non = "id_contrat", non_oui = "id_tete", non_non = c("id_tete", "id_contrat"))
CONFIG <- list(oui_oui = c("a", NA), oui_non = c("a", "b"), non_oui = c("c", NA), non_non = c("c", "d"))
# Avertissements communs, antérieurs à la pondération : rôle sexe sans emploi,
# âges 60 à 90 de la plage sans observation.
AVERT <- lapply(list(a = "chevauchements", b = c("ponderation_lignes_identiques", "chevauchements"),
                     c = c("unite_contrat", "ponderation_unite_contrat"), d = c("unite_contrat", "ponderation_unite_contrat")),
                c, "role_non_employe", "positionnement_ages_sans_cellule_retenue")
for (n in names(IDS)) for (rep in 1:2) {
  d <- if (rep == 1L) JEU else REPETE
  cfg <- CONFIG[[n]][rep]
  r <- sans(IDS[[n]])
  if (is.na(cfg))
    verifier(sprintf("critère 6, zone fermée, identifiants %s, K2 répétée (valeur écrite à la main) : refus ligne_invalide, contrat_duplique", n), {
      e <- refus_de(construire(d, r))
      !is.null(e) && identical(e$motif, "ligne_invalide") && identical(e$details$lignes, list(contrat_duplique = 2:3))
    })
  else
    verifier(sprintf("critère 6, zone fermée, identifiants %s%s, configuration %s (base du § 6, formules réécrites, 1e-12) : sommes, plus grand montant, A^w de la table finale, rapport, quatre bornes, descriptifs ; statuts sans_tete ; avertissements", n, if (rep == 2L) ", K2 répétée" else "", cfg), {
      x <- construire(d, r); g <- groupe_de(x, "remplacee"); b <- BASE92[[cfg]]
      Dw <- b[2L]; V <- b[4L]; w <- b[5L]
      E <- b[3L] / 365; A <- E * -log1p(-x$table$valeurs$qx[x$table$valeurs$age == 92L])
      z <- stats::qnorm(0.975)
      att <- c(b[1L], Dw, E, A, V, w, Dw / A, stats::qgamma(0.025, Dw^2 / V) * V / Dw / A,
               stats::qgamma(0.975, (Dw + w)^2 / (V + w^2)) * (V + w^2) / (Dw + w) / A,
               Dw / A * exp(c(-1, 1) * z * sqrt(V) / Dw), w^2 / V, Dw^2 / V)
      s <- x$etapes$fermeture$parametres$statuts
      tous(list(valeurs = proche(unlist(g[c(SOMMES, "rapport_oa", BORNES, "concentration_montant", "deces_effectifs")], use.names = FALSE), att),
                statuts = identical(sum(grepl("; carrés", s$statut, fixed = TRUE)), if (cfg %in% c("c", "d")) 5L else 0L),
                avertissements = if (setequal(x$avertissements$code, AVERT[[cfg]])) TRUE else paste(x$avertissements$code, collapse = ", ")))
    })
}

# --- structure des tables (critères 5, 8, 14) -------------------------------------------------------

X0 <- construire(roles = sans("montant"))
verifier("critère 14 (valeur écrite à la main) : colonnes, ordre et types des deux tables en montants ; trois groupes ; ensemble_vide : 0 âge, le reste NA ; tables placées après observations_groupes ; absentes sans le rôle", {
  a <- fer(X)$observations_ages_ponderees; g <- fer(X)$observations_groupes_ponderees
  entiers <- c("evenements", "ages", "age_min", "age_max", "age")
  types <- function(d) all(vapply(names(d), function(k) typeof(d[[k]]), "") ==
                             ifelse(names(d) %in% entiers, "integer", ifelse(names(d) %in% c("etat", "groupe", "etat_observation"), "character", "double")))
  h <- construire_table(JEU, ROLES, plan_de(modifier(FE, cle_sexe = c("F", "H"), age_raccordement = c(92, 92), age_fin_table = c(120, 121),
                                                     provenance_age_fin_table = c("a", "b"), age_min_ajustement = c(80, 80),
                                                     age_max_ajustement = c(92, 92)), TRUE, c(60, 92), "sexe"),
                        tables_reference = list(t = TABLE))
  tous(list(ages = identical(names(a), c("age", "etat", SOMMES, "rapport_oa", "etat_observation")),
            groupes = identical(names(g), c("groupe", "ages", "age_min", "age_max", SOMMES, "rapport_oa", BORNES,
                                            "concentration_montant", "deces_effectifs", "etat")),
            types = types(a) && types(g),
            trois = identical(g$groupe, c("remplacee", "extrapolee", "au_dela_fin_table")) &&
              identical(g$etat, c("produite", "ensemble_vide", "ensemble_vide")) && identical(g$ages, c(1L, 0L, 0L)),
            vide = all(is.na(g[2:3, setdiff(names(g), c("groupe", "ages", "etat"))])),
            cles = identical(names(fer(h)$observations_ages_ponderees)[1:2], c("sexe", "age")) &&
              identical(fer(h)$observations_groupes_ponderees$sexe, rep(unique(as.character(fer(h)$segments$sexe)), each = 3L)),
            place = identical(names(fer(X)), append(names(fer(X0)), c("observations_ages_ponderees", "observations_groupes_ponderees"),
                                                    match("observations_groupes", names(fer(X0)))))))
})
verifier("critère 8 (identité exacte) : tables en décomptes sous le rôle : événements, expositions et âges identical() à la construction sans le rôle ; attendus, rapports et bornes NA, non_calcule_sous_ponderation à la place de produite et de attendus_nuls ; autres états inchangés ; aucun ajout sans le rôle", {
  a <- fer(X)$observations_ages; b <- fer(X0)$observations_ages; g <- fer(X)$observations_groupes; h <- fer(X0)$observations_groupes
  ka <- c("age", "etat", "evenements", "exposition_centrale", "exposition_initiale")
  kg <- c("groupe", "ages", "age_min", "age_max", "evenements")
  remp <- function(e) ifelse(e %in% c("produite", "attendus_nuls"), "non_calcule_sous_ponderation", e)
  # Âge 91 sans observation dans la zone fermée : groupe remplacee sans exposition.
  J2 <- JEU; J2$naissance <- D("1935-01-01")
  n <- construire(J2, plage = c(60, 92)); n0 <- construire(J2, sans("montant"))
  tous(list(noms = identical(names(a), names(b)) && identical(names(g), names(h)),
            egaux = identical(a[ka], b[ka]) && identical(g[kg], h[kg]) && "produite" %in% b$etat_observation && "produite" %in% h$etat,
            na = all(is.na(a[c("attendus", "rapport_oa")])) && all(is.na(g[c("attendus", "rapport_oa", "borne_inf", "borne_sup")])),
            etats = identical(a$etat_observation, remp(b$etat_observation)) && identical(g$etat, remp(h$etat)),
            nuls = identical(fer(n0)$observations_groupes$etat[1L], "attendus_nuls") &&
              identical(fer(n)$observations_groupes$etat[1L], "non_calcule_sous_ponderation"),
            nuls_montants = identical(groupe_de(n, "remplacee")$etat, "attendus_nuls") &&
              identical(groupe_de(n, "remplacee")$attendus_ponderes, 0) && is.na(groupe_de(n, "remplacee")$rapport_oa) &&
              all(is.na(groupe_de(n, "remplacee")[BORNES])),
            segments = identical(fer(X)$segments[c("evenements_au_dela_fin_table", "exposition_au_dela_fin_table")],
                                 fer(X0)$segments[c("evenements_au_dela_fin_table", "exposition_au_dela_fin_table")]),
            constantes = all(c(a$etat_observation, b$etat_observation, fer(X)$observations_ages_ponderees$etat_observation) %in%
                               tablexp:::ETATS_OBSERVATION_FERMEE) &&
              all(c(g$etat, h$etat, fer(X)$observations_groupes_ponderees$etat, "sans_attendu") %in% tablexp:::ETATS_GROUPE_FERMEE)))
})
# Montants à la main : période 2021-2023, une tête par âge, née un 1er janvier,
# observée trois ans ; fermeture à 86 ans, fin de table à 91 ans, plage 60-85.
GRAND <- data.frame(contrat = paste0("G", 1:6), tete = paste0("G", 1:6), sexe = "H",
                    naissance = D(c("1940-01-01", "1934-01-01", "1932-01-01", "1930-01-01", "1929-01-01", "1926-01-01")),
                    entree = D("2021-01-01"), sortie = D(c("2022-07-01", "2023-07-01", NA, "2022-07-01", NA, "2022-07-01")),
                    cause = c("deces", "deces", "en_cours", "deces", "en_cours", "deces"),
                    montant = c(10, 20, 30, 40, 50, 60), stringsAsFactors = FALSE)
FE_G <- modifier(FE, age_raccordement = 86, age_fin_table = 91, age_max_ajustement = 85)
verifier("groupe au-delà de l'âge de fin de table (valeur écrite à la main) : âges supérieurs à omega à exposition ou à événement, D, D^w, E^w, V sommés, w_M au maximum ; sans_attendu, attendu, rapport, bornes et descriptifs NA ; omega dans la table par âge (fin_de_table, attendu et rapport NA, montants présents) et dans aucun groupe ; mêmes D qu'en décomptes", {
  x <- construire(GRAND, fermeture = FE_G, plage = c(60, 85), periode = c("2021-01-01", "2023-12-31"))
  g <- groupe_de(x, "au_dela_fin_table"); a <- fer(x)$observations_ages_ponderees; w <- a[a$age == 91L, ]
  e <- x$etapes$exposition$resultat$exposition; h <- e[e$age > 91L, ]; o <- e[e$age == 91L, ]
  ex <- groupe_de(x, "extrapolee"); pa <- a[a$etat == "extrapolee" & a$etat_observation == "produite", ]
  tous(list(au_dela = identical(g$etat, "sans_attendu") && identical(g$evenements, 2L) && identical(g$evenements_ponderes, 100) &&
              identical(g$somme_carres_montants, 5200) && identical(g$montant_maximal, 60) &&
              identical(g$ages, length(unique(h$age[h$evenements > 0 | h$exposition_centrale_ponderee > 0]))) &&
              g$age_min > 91L && proche(g$exposition_centrale_ponderee, sum(h$exposition_centrale_ponderee)),
            na = all(is.na(g[c("attendus_ponderes", "rapport_oa", BORNES, "concentration_montant", "deces_effectifs")])),
            omega = identical(w$etat_observation, "fin_de_table") && is.na(w$attendus_ponderes) && is.na(w$rapport_oa) &&
              w$exposition_centrale_ponderee > 0 && proche(w$exposition_centrale_ponderee, sum(o$exposition_centrale_ponderee)),
            hors_groupes = identical(ex$age_max, 90L) && proche(ex$exposition_centrale_ponderee, sum(pa$exposition_centrale_ponderee)),
            decomptes = identical(fer(x)$segments$evenements_au_dela_fin_table, g$evenements)))
})
verifier("par_annee = TRUE : montants de la zone fermée sommés sur les années (plus grand montant au maximum), égaux à ceux sans année à 1e-12 en relatif, un âge observé sur deux années au moins", {
  f <- function(pa) construire(GRAND, fermeture = FE_G, plage = c(60, 85), periode = c("2021-01-01", "2023-12-31"), par_annee = pa)
  a <- f(TRUE); b <- f(FALSE); k <- c(SOMMES, "rapport_oa", BORNES)
  e <- a$etapes$exposition$resultat$exposition
  tous(list(annees = anyDuplicated(e$age[e$age > 85 & e$exposition_centrale_ponderee > 0]) > 0L,
            groupes = proche(unlist(fer(a)$observations_groupes_ponderees[k]), unlist(fer(b)$observations_groupes_ponderees[k])),
            ages = proche(unlist(fer(a)$observations_ages_ponderees[c(SOMMES, "rapport_oa")]),
                          unlist(fer(b)$observations_ages_ponderees[c(SOMMES, "rapport_oa")])),
            etats = identical(fer(a)$observations_groupes_ponderees$etat, fer(b)$observations_groupes_ponderees$etat)))
})

# --- trois méthodes, marge, cohérence, comparaison (critères 2, 3, 8, 9, 11, 16) --------------------

GRAINES_FERMETURE_PONDEREE <- c(jeu = 22520104L, montants = 22520105L)
GM <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
SIM <- local({
  j <- simuler_portefeuille(list(deces = list(table = GM, facteurs = c(H = 1, F = 0.6)),
                                 rachat = list(table = tablexp:::table_constante(0.05, 0:120, "rachat 5 %"),
                                               facteurs = c(H = 1, F = 1))),
                            list(mode = "uniforme_multi", n = 4000, proportion_hommes = 0.5, age_min = 45, age_max = 85,
                                 origine = D("2005-01-01"), loi_contrats = c(0.6, 0.4)),
                            list(debut = D("2015-01-01"), fin = D("2024-12-31")), GRAINES_FERMETURE_PONDEREE[["jeu"]])
  j$montant <- tablexp:::sous_graine(GRAINES_FERMETURE_PONDEREE[["montants"]], exp(stats::rnorm(nrow(j), 5, 1)))
  j
})
RS <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
        date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie", montant = "montant")
TS <- list(t = table_reference(data.frame(age = 0:120, sexe = "ensemble", qx = 0.8 * GM$qx), "Gompertz-Makeham x 0,8",
                               "importee", "test_fermeture_ponderee.R"),
           cmp = table_reference(data.frame(age = rep(30:105, 2L), sexe = rep(c("H", "F"), each = 76L),
                                            qx = c(0.7 * GM$qx[31:106], 0.5 * GM$qx[31:106])), "comparaison", "importee", "test"))
COMMUN <- list(niveau = 0.95, cle_sexe = c("H", "F"), cle_segment = character(0), age_raccordement = c(80, 82),
               age_fin_table = c(110, 115), provenance_age_fin_table = c("a", "b"), ages_sensibilite = c(60, 82),
               taux_techniques = c(0, 0.02), convention_paiement = "a_echoir", variantes_age_fin_table = numeric(0),
               variante_methode = "aucune")
PLAGE_AJ <- list(age_min_ajustement = c(70, 70), age_max_ajustement = c(85, 85))
METHODES <- list(
  denuit_goderniaux = c(list(methode = "denuit_goderniaux"), COMMUN, PLAGE_AJ),
  kannisto_k1 = c(list(methode = "kannisto_k1"), COMMUN, PLAGE_AJ),
  coale_kisker = c(list(methode = "coale_kisker"), COMMUN,
                   list(age_terminal = c(105, 105), force_terminale = c(0.9, 0.7), provenance_force_terminale = c("a", "b"),
                        decalage_debut_fenetre_pente = c(-6, -8), decalage_fin_fenetre_pente = c(3, 1))))
MARGE <- function(k) list(echelle = "qx", cle_sexe = c("H", "F"), cle_segment = character(0), facteur = k,
                          provenance_facteur = c("a", "b"), taux_techniques = c(0, 0.02), convention_paiement = "a_echoir")
COHERENCE <- list(tables_reference = character(0), plage_ages = c(45, 85), ordres = 1, ordre_variable = "sexe",
                  ordre_superieur = "H", ordre_inferieur = "F")
COMPARAISON <- list(comparaison = c("c_h", "c_f"), cle_sexe = c("H", "F"), cle_segment = character(0),
                    nature = c("rente_viagere", "rente_viagere"), domaine = c("tarif", "tarif"), table = c("cmp", "cmp"),
                    sexe_table = c("H", "F"), decalages = c("aucun", "aucun"), cellules_tarif = "ages", ages_tarif = c(60, 65),
                    taux_tarif = c(0, 0.02), cellules_provisions = "aucune", convention_paiement = "a_echoir", durees = c(1, 10),
                    methode_fermeture_comparaison = "aucune")
MARGES <- list(sans = NULL, neutre = c(1, 1), non_neutre = c(1, 1.2))
sim <- function(fermeture, marge = NULL, d = SIM, roles = RS, suite = TRUE, comparaison = COMPARAISON, definition = DM) {
  s <- c(if (!is.null(marge)) list(marge = MARGE(marge)),
         if (suite) list(coherence_regularite = COHERENCE), if (suite && !is.null(comparaison)) list(comparaison = comparaison))
  construire_table(d, roles, plan_de(fermeture, "montant" %in% names(roles), c(45, 85), "sexe",
                                     periode = c("2015-01-01", "2024-12-31"), definition = definition, suite = s),
                   tables_reference = if (suite && !is.null(comparaison)) TS else TS["t"])
}
COMP <- tablexp:::texte_moteur(tablexp:::COMPLEMENT_SORTIES_PONDERATION)
fois <- function(motif, t) lengths(regmatches(t, gregexpr(motif, t, fixed = TRUE)))
KS <- list()
for (m in names(METHODES)) {
  KS[[m]] <- lapply(MARGES, function(k) sim(METHODES[[m]], k))
  verifier(sprintf("critères 8, 9 et 16, méthode %s, par construire_table() (identité exacte) : table finale fermée sans marge, sous marge neutre et non neutre, cohérence et comparaison au plan ; ponderation = rôle et définition du plan, identical() aux trois ; complément une fois dans chaque statut des sorties ; tables d'observations en montants seules rapportées à la table", m), {
    attendu <- c(list(role = "montant"), DM)
    ok <- function(x) {
      g <- fer(x)$observations_groupes_ponderees; h <- fer(x)$observations_groupes; a <- fer(x)$observations_ages_ponderees
      vb <- if (is.null(x$table$marge)) x$table$valeurs$qx else x$etapes$marge$resultat$valeurs_marge$qx_avant
      if (is.null(vb)) return("valeurs avant marge")
      z <- x$table$valeurs$etat %in% c("remplacee", "extrapolee")
      p <- a$etat_observation == "produite"
      tous(list(etapes = all(c("fermeture", "coherence_regularite", "comparaison") %in% names(x$etapes)),
                ponderation = identical(x$table$ponderation, attendu),
                sorties = all(fois(COMP, x$table$sorties$statut) == 1L),
                fermee = sum(x$table$valeurs$etat == "fin_de_table") == 2L && any(z),
                decomptes = all(is.na(h$attendus)) && !any(h$etat == "produite") && all(is.na(fer(x)$observations_ages$rapport_oa)),
                montants = all(g$etat[g$groupe == "remplacee"] == "produite") && any(g$etat[g$groupe == "extrapolee"] == "produite") &&
                  proche(a$attendus_ponderes[p], (a$exposition_centrale_ponderee * -log1p(-fer(x)$ages_fermes$qx))[p]) && any(p),
                bornes = all(g$borne_inf_fay_feuer[g$etat == "produite"] < g$rapport_oa[g$etat == "produite"])))
    }
    k <- KS[[m]]
    c1 <- tous(lapply(k, ok))
    if (!isTRUE(c1)) return(c1)
    tous(list(neutre = identical(k$neutre$table$valeurs$qx, k$sans$table$valeurs$qx),
              non_neutre = !identical(k$non_neutre$table$valeurs$qx, k$sans$table$valeurs$qx),
              fermeture = identical(k$neutre$etapes$fermeture, k$sans$etapes$fermeture) &&
                identical(k$non_neutre$etapes$fermeture, k$sans$etapes$fermeture)))
  })
  verifier(sprintf("critère 11, méthode %s (identité exacte) : rejeu de la fiche relue, objet identical() hors execution, marge non neutre et comparaison comprises, nature à tabulation, guillemet et fin de ligne ; rapport figé et export écrits, la nature y est nommée", m), {
    x <- sim(METHODES[[m]], MARGES$non_neutre, definition = modifyList(DM, list(nature = "a\tb\"c\nd")))
    r <- rejouer_fiche(SIM, lire_fiche(ecrire_fiche(x$fiche)), tables_reference = TS)
    o <- Filter(function(o) is.list(o) && "etapes" %in% names(o), c(list(r), r))[[1L]]
    lire <- function(b) { t <- rawToChar(b); Encoding(t) <- "UTF-8"; t }
    nomme <- grepl("Montant déclaré : nature \"a\\tb\\\"c\\nd\"", lire(ecrire_table_finale(x)), fixed = TRUE) &&
      grepl("Montant déclaré : nature &quot;a\\tb\\&quot;c\\nd&quot;", lire(ecrire_rapport(x)), fixed = TRUE)
    x$execution <- NULL; o$execution <- NULL
    tous(list(rejeu = identical(o, x), nature = nomme))
  })
}
verifier("critère 2, trois méthodes (identités à 1e-12 en relatif ; graine 22520104) : montant 1, une ligne par tête : table finale fermée égale à celle sans le rôle ; rapports des groupes et bornes de Fay-Feuer égaux aux rapports et aux bornes exactes en nombres", {
  d <- SIM[!duplicated(SIM$id_tete), ]; d$montant <- 1
  tous(lapply(METHODES, function(f) {
    a <- sim(f, d = d, suite = FALSE); b <- sim(f, d = d, roles = RS[names(RS) != "montant"], suite = FALSE)
    g <- fer(a)$observations_groupes_ponderees; g <- g[g$groupe != "au_dela_fin_table", ]; h <- fer(b)$observations_groupes
    tous(list(table = proche(a$table$valeurs$qx, b$table$valeurs$qx), evenements = identical(g$evenements, h$evenements) && sum(h$evenements, na.rm = TRUE) > 50L,
              rapport = proche(g$rapport_oa, h$rapport_oa), attendus = proche(g$attendus_ponderes, h$attendus),
              bornes = proche(c(g$borne_inf_fay_feuer, g$borne_sup_fay_feuer), c(h$borne_inf, h$borne_sup))))
  }))
})
verifier("critère 3, trois méthodes (identités à 1e-12 en relatif ; graines 22520104 et 22520105) : montants x 100, plusieurs contrats par tête : table finale fermée, rapports, bornes et descriptifs inchangés", {
  d <- SIM; d$montant <- 100 * d$montant
  k <- c("rapport_oa", BORNES, "concentration_montant", "deces_effectifs")
  tous(lapply(stats::setNames(names(METHODES), names(METHODES)), function(m) {
    a <- KS[[m]]$sans; b <- sim(METHODES[[m]], d = d, suite = FALSE)
    proche(b$table$valeurs$qx, a$table$valeurs$qx) &&
      proche(unlist(fer(b)$observations_groupes_ponderees[k]), unlist(fer(a)$observations_groupes_ponderees[k]))
  }))
})

# --- gardes (critère 13) ---------------------------------------------------------------------------

CLE <- data.frame(row.names = 1L)
AF <- data.frame(age = 90:93, qx = c(0.2, 0.25, 0.3, 1), etat = c("remplacee", "extrapolee", "extrapolee", "fin_de_table"),
                 stringsAsFactors = FALSE)
cellules <- function(...) {
  r <- as.data.frame(do.call(rbind, list(...)))
  names(r) <- c("age", "evenements", "evenements_ponderes", "exposition_centrale_ponderee", "somme_carres_montants", "montant_maximal")
  r$age <- as.integer(r$age)
  r
}
direct <- function(...) tablexp:::observations_zone_fermee_ponderees(CLE, AF, cellules(...), 0.95)
hors_plage <- function(r, grandeur, valeur) {
  if (is.null(r)) "aucun refus"
  else if (!identical(c(r$module, r$motif), c("fermeture", "ponderation_hors_plage"))) paste(r$module, r$motif)
  else if (!identical(r$details$grandeur, grandeur) || !proche(r$details$valeur, valeur)) paste(r$details$grandeur, r$details$valeur)
  else if (!startsWith(conditionMessage(r), "Fermeture : « ")) conditionMessage(r) else TRUE
}
m91 <- -log1p(-0.25)
verifier("critère 13, gardes en appel direct (corrections d'actuary, § 1.5, à l'étape fermeture) : T1, somme de deux âges admis un à un, evenements_ponderes ; attendu infini, et T8, ligne par âge, attendus_ponderes ; module fermeture", {
  tous(list(T1 = hors_plage(refus_de(direct(c(91, 12, 1.2e154, 1e154, 1.2e307, 1e153), c(92, 12, 1.2e154, 1e154, 1.2e307, 1e153))),
                            "evenements_ponderes", 2.4e154),
            admis_un_a_un = is.null(refus_de(direct(c(91, 12, 1.2e154, 1e154, 1.2e307, 1e153)))),
            infini = hors_plage(refus_de(direct(c(91, 0, 0, Inf, 0, 1))), "attendus_ponderes", Inf),
            T8 = hors_plage(refus_de(direct(c(91, 1, 1e150, 1e-200, 1e300, 1e150))), "attendus_ponderes", 1e-200 * m91)))
})
verifier("critère 13, T5 à l'étape fermeture (valeur écrite à la main) : groupe sans âge exposé : attendus_nuls, attendu 0, aucun rapport ni borne, sans refus, événement compté ; zone sans aucune cellule : aucun refus ; décès sans exposition au-delà de omega compté", {
  r <- direct(c(90, 1, 5, 0, 25, 5), c(95, 1, 7, 0, 49, 7)); g <- r$groupes
  v <- direct(c(40, 1, 5, 1, 25, 5))$groupes
  tous(list(nuls = identical(g$etat, c("attendus_nuls", "ensemble_vide", "sans_attendu")) && identical(g$attendus_ponderes, c(0, NA, NA)) &&
              identical(g$evenements, c(1L, NA, 1L)) && all(is.na(g[c("rapport_oa", BORNES)])),
            au_dela = identical(g$age_min[3L], 95L) && identical(g$evenements_ponderes[3L], 7),
            vide = identical(v$etat, c("attendus_nuls", "ensemble_vide", "ensemble_vide"))))
})
verifier("groupe au-delà de omega (valeur écrite à la main) : âge sans exposition ni événement non compté : 95 vide, 96 observé, ages = 1, age_min = 96", {
  g <- direct(c(90, 0, 0, 1, 0, 5), c(95, 0, 0, 0, 0, 0), c(96, 1, 2, 1, 4, 2))$groupes[3L, ]
  identical(g$ages, 1L) && identical(g$age_min, 96L) && identical(g$age_max, 96L) && identical(g$etat, "sans_attendu")
})
# Cinq décès de durée nulle (entrée et sortie le même jour), de 86 à 90 ans, plus
# G1, dont le décès à 82 ans positionne la table : zone fermée sans exposition.
nuls_de <- function(montant) data.frame(
  contrat = c("G1", paste0("N", 1:5)), tete = c("G1", paste0("N", 1:5)), sexe = "H",
  naissance = D(c("1940-01-01", sprintf("%d-01-01", 2021 - 86:90))), entree = D(c("2021-01-01", rep("2021-07-01", 5L))),
  sortie = D(c("2022-07-01", rep("2021-07-01", 5L))), cause = "deces", montant = c(1, rep(montant, 5L)), stringsAsFactors = FALSE)
nuls_x <- function(montant) construire(nuls_de(montant), fermeture = modifier(FE, age_raccordement = 86, age_max_ajustement = 90),
                                       plage = c(60, 90), periode = c("2021-01-01", "2023-12-31"))
verifier("groupe attendus_nuls à événements, par construction (valeur écrite à la main) : cinq décès de durée nulle de 86 à 90 ans, montant 3,9e153 : refus ponderation_hors_plage, evenements_ponderes, module fermeture, jamais des décès effectifs infinis", {
  hors_plage(refus_de(nuls_x(3.9e153)), "evenements_ponderes", 5 * 3.9e153)
})
verifier("groupe attendus_nuls à événements, par construction (valeur écrite à la main) : les mêmes à montant 5 : aucun refus, concentration 0,2, 5 décès effectifs, attendu 0, rapport et bornes NA", {
  g <- groupe_de(nuls_x(5), "remplacee")
  tous(list(etat = identical(g$etat, "attendus_nuls") && identical(g$evenements, 5L), concentration = proche(g$concentration_montant, 0.2),
            effectifs = proche(g$deces_effectifs, 5), attendu = identical(g$attendus_ponderes, 0), na = all(is.na(g[c("rapport_oa", BORNES)]))))
})
verifier("sommes non finies là où aucun rapport n'est calculé (omega, au-delà de omega) : refus ponderation_hors_plage, somme citée, jamais une valeur infinie restituée", {
  k <- c(93, 1, 1e154, 1, 1e308, 1e154)
  tous(list(omega = hors_plage(refus_de(direct(k, k)), "somme_carres_montants", Inf),
            au_dela = hors_plage(refus_de(direct(c(95, k[-1L]), c(96, k[-1L]))), "somme_carres_montants", Inf)))
})
verifier("garde atteinte par la construction (valeur écrite à la main) : décès de 5e153 à 87 et à 88 ans, hors de la plage du positionnement, admis un à un : fermeture refusée, evenements_ponderes, module fermeture ; construire_table() et rejouer_fiche()", {
  per <- c("2021-01-01", "2023-12-31")
  d <- GRAND; d$montant <- 1; d$naissance[2:3] <- D(c("1934-01-01", "1933-01-01")); d$sortie[2:3] <- D("2021-07-01")
  d$cause[2:3] <- "deces"
  bon <- construire(d, fermeture = FE_G, plage = c(60, 85), periode = per)
  d$montant[2:3] <- 5e153
  a <- refus_de(construire(d, fermeture = FE_G, plage = c(60, 85), periode = per))
  un <- d; un$montant[3L] <- 1
  fi <- bon$fiche; fi$empreintes$donnees <- tablexp:::empreinte_donnees(d, ROLES)
  b <- refus_de(rejouer_fiche(d, fi, tables_reference = list(t = TABLE)))
  tous(list(refus = hors_plage(a, "evenements_ponderes", 1e154), seul = is.null(refus_de(construire(un, fermeture = FE_G, plage = c(60, 85), periode = per))),
            rejeu = !is.null(b) && identical(conditionMessage(a), conditionMessage(b)) && identical(a$details, b$details)))
})

# Appels de la garde de sortie controler_rapports_montants() pendant expr, dans
# l'ordre : fonction remplacée dans l'espace de noms par une copie qui relève ses
# arguments puis appelle l'originale ; toujours restaurée.
appels_garde_sortie <- function(expr) {
  ns <- asNamespace("tablexp"); nom <- "controler_rapports_montants"
  originale <- get(nom, envir = ns)
  appels <- list()
  poser <- function(f) { unlockBinding(nom, ns); assign(nom, f, envir = ns); lockBinding(nom, ns) }
  on.exit(poser(originale))
  poser(function(rapport, bornes, etape, grandeur, plafond = Inf) {
    appels[[length(appels) + 1L]] <<- list(rapport = rapport, bornes = lapply(bornes, function(b) unname(as.list(b))),
                                           etape = etape, grandeur = grandeur, plafond = plafond)
    originale(rapport, bornes, etape, grandeur, plafond)
  })
  force(expr)
  appels
}
verifier("garde de sortie appelée par les trois étapes, à ses quatre sites (identité exacte aux rapports et aux bornes restitués ; graines 22520104 et 22520105) : positionnement, un appel ; fermeture, par segment, âges sans borne puis groupes ; validation (relation positionnee), un appel par table de rapports, plafond 1 / pi des parties d'un seul segment ; module, grandeur, couples de Fay-Feuer et log-normal, plafond infini ailleurs", {
  x <- NULL; garde <- tablexp:::controler_rapports_montants
  a <- appels_garde_sortie(x <- construire_table(SIM, RS, c(plan_de(
    METHODES$denuit_goderniaux, TRUE, c(45, 85), "sexe", periode = c("2015-01-01", "2024-12-31"),
    suite = list(validation = list(table_reference = "t", relation_table = "positionnee", plage_ages = c(45, 85),
                                   tranches_age = c(45, 65, 75, 85), niveau = 0.95, replications = 99))), list(graine = 1L)),
    tables_reference = TS["t"]))
  # Appel attendu pour les lignes d (rapport en colonne r) d'une table restituée.
  attendu <- function(d, r, etape, bornes = TRUE, plafond = Inf) list(
    rapport = d[[r]], bornes = if (bornes) list(unname(as.list(d[BORNES[1:2]])), unname(as.list(d[BORNES[3:4]]))) else list(),
    etape = etape, grandeur = r, plafond = plafond)
  p <- x$etapes$positionnement$resultat$smr_pondere
  ages <- fer(x)$observations_ages_ponderees; ages <- ages[ages$etat_observation == "produite", ]
  groupes <- fer(x)$observations_groupes_ponderees; groupes <- groupes[groupes$etat == "produite", ]
  v <- x$etapes$validation$resultat
  tables <- c(list(v$rapport_oa_pondere), unname(split(v$sous_groupes_ponderes, factor(v$sous_groupes_ponderes$regroupement,
                                                                                       unique(v$sous_groupes_ponderes$regroupement)))))
  att <- c(list(attendu(p, "smr", "positionnement")),
           unlist(lapply(unique(as.character(fer(x)$segments$sexe)), function(k) list(
             attendu(ages[ages$sexe == k, ], "rapport_oa", "fermeture", bornes = FALSE),
             attendu(groupes[groupes$sexe == k, ], "rapport_oa", "fermeture"))), recursive = FALSE),
           lapply(tables, function(d) {
             part <- if (is.null(d$part_attendus)) NA_real_ else d$part_attendus
             attendu(d, "rapport_oa", "validation", plafond = ifelse(is.na(part), Inf, 1 / part))
           }))
  # Appels attendus : au moins une partie d'un seul segment, à quatre bornes et à plafond fini.
  k <- !is.na(v$sous_groupes_ponderes$part_attendus)
  if (length(a) != length(att)) return(sprintf("%d appel(s), %d attendus", length(a), length(att)))
  egaux <- mapply(identical, a, att)
  tous(list(parties = any(k) && !anyNA(v$sous_groupes_ponderes[k, BORNES]),
            appels = if (all(egaux)) TRUE else paste("arguments différents à l'appel", paste(which(!egaux), collapse = ", ")),
            restauree = identical(tablexp:::controler_rapports_montants, garde)))
})

# --- statuts (critères 10 et 15) ---------------------------------------------------------------------

STF <- lapply(KS, function(k) k$sans$etapes$fermeture$parametres$statuts)
STF0 <- lapply(METHODES, function(f) sim(f, roles = RS[names(RS) != "montant"], suite = FALSE)$etapes$fermeture$parametres$statuts)
AJOUTS <- c("exposition_centrale_ponderee", "attendus_ponderes", "rapport_oa_pondere", "bornes_fay_feuer_ponderees",
            "bornes_asymptotiques_ponderees", "au_dela_fin_table_pondere", "evenements", "evenements_ponderes", "somme_carres_montants", "montant_maximal",
            "concentration_montant", "deces_effectifs")
AJOUTS_BORNES <- c("bornes_fay_feuer_ponderees", "bornes_asymptotiques_ponderees")
verifier("critère 15, trois méthodes : attendus et intervalle au texte non calculé, autres lignes, dont au_dela_fin_table, identical() à celles sans le rôle, lignes en montants ajoutées en fin, une par grandeur ; sans le rôle, jeu inchangé", {
  tous(lapply(stats::setNames(names(STF), names(STF)), function(m) {
    s <- STF[[m]]; t <- STF0[[m]]; n <- nrow(t); k <- t$grandeur %in% c("attendus", "intervalle")
    source_ <- list(denuit_goderniaux = tablexp:::STATUTS_FERMETURE, kannisto_k1 = tablexp:::STATUTS_KANNISTO_K1,
                    coale_kisker = tablexp:::STATUTS_COALE_KISKER)[[m]]
    tous(list(grandeurs = identical(s$grandeur, c(t$grandeur, AJOUTS)) && !anyDuplicated(s$grandeur),
              non_calcule = sum(k) == 2L && identical(unique(s$statut[1:n][k]), tablexp:::texte_moteur(tablexp:::NON_CALCULE)),
              autres = identical(s$statut[1:n][!k], t$statut[!k]),
              sans = identical(t, tablexp:::texte_moteur(rbind(source_, tablexp:::STATUTS_SENSIBILITE_FERMETURE)))))
  }))
})
verifier("statuts des bornes en montants (textes d'actuary du 24/12/2026) : sous coale_kisker, fenêtre de pente et aucune plage d'ajustement ; ailleurs, plage d'ajustement ; autres lignes en montants communes aux trois méthodes", {
  b <- function(m) STF[[m]]$statut[match(AJOUTS_BORNES, STF[[m]]$grandeur)]
  reste <- function(m) STF[[m]]$statut[match(setdiff(AJOUTS, AJOUTS_BORNES), STF[[m]]$grandeur)]
  tous(list(ck = all(grepl("fenêtre de pente", b("coale_kisker"), fixed = TRUE)) &&
              !any(grepl("plage d'ajustement|remplacés|extrapolés", b("coale_kisker"))),
            autres = identical(b("denuit_goderniaux"), b("kannisto_k1")) &&
              grepl("non calibré aux âges remplacés de la plage d'ajustement", b("kannisto_k1")[1L], fixed = TRUE),
            communs = identical(reste("coale_kisker"), reste("kannisto_k1")) && identical(reste("kannisto_k1"), reste("denuit_goderniaux"))))
})
verifier("critère 15 : sans id_tete, l'ajout « carrés … par contrat » suit le statut des deux intervalles, de la somme des carrés, de la concentration et des décès effectifs, et de lui seul ; trois méthodes", {
  tous(lapply(stats::setNames(names(METHODES), names(METHODES)), function(m) {
    s <- sim(METHODES[[m]], roles = RS[names(RS) != "id_tete"], suite = FALSE)$etapes$fermeture$parametres$statuts
    a <- s$statut != STF[[m]]$statut
    identical(s$grandeur, STF[[m]]$grandeur) && identical(s$grandeur[a], c(AJOUTS_BORNES, "somme_carres_montants", "concentration_montant", "deces_effectifs")) &&
      all(startsWith(s$statut[a], paste0(STF[[m]]$statut[a], " ; carrés")))
  }))
})
verifier("critères 10 et 15 : lignes en montants et non calculées sans « exact » ni pourcentage ; aucun « exact » dans les mentions pondérées des étapes fermeture et comparaison ; aucun avertissement des constructions pondérées ne cite de borne exacte", {
  t <- unlist(lapply(STF, function(s) s$statut[s$grandeur %in% c(AJOUTS, "attendus", "intervalle")]))
  m <- tablexp:::MENTIONS_RAPPORT[c("fermeture_ponderee", "comparaison_table_ponderee", "comparaison_rente_ponderee")]
  a <- unlist(lapply(KS, function(k) k$non_neutre$avertissements$message))
  length(t) == 42L && !any(grepl("exact", c(t, unlist(m)), ignore.case = TRUE)) && !any(grepl("[0-9] ?%", t)) &&
    !any(grepl("borne[^.]*exacte", a))
})
# Empreintes relevées le 25/12/2026 (#632 ; montants : #633), comme MD5_STATUTS_PONDERES
# (test_positionnement_pondere.R) : un texte visé ne change pas sans avis.
MD5_STATUTS_FERMETURE <- c(montants = "c12f4bada7beeda35561ad28ee0c9e6f", coale_kisker = "405da2c13b9b5aaee45ce9ce02974893",
                           non_calcule = "a88945838e61b5cdaf7a651d09b38de4")
verifier("textes de STATUTS_FERMETURE_MONTANTS, de STATUTS_BORNES_MONTANTS_COALE_KISKER et de NON_CALCULE au MD5 épinglé", {
  o <- function(x) tablexp:::md5_octets(charToRaw(enc2utf8(paste(c(names(x), unname(x)), collapse = "\n"))))
  m <- c(o(tablexp:::texte_moteur(tablexp:::STATUTS_FERMETURE_MONTANTS)),
         o(tablexp:::texte_moteur(tablexp:::STATUTS_BORNES_MONTANTS_COALE_KISKER)), o(tablexp:::texte_moteur(tablexp:::NON_CALCULE)))
  if (identical(m, unname(MD5_STATUTS_FERMETURE))) TRUE else paste(m, collapse = " ; ")
})

# --- mentions du rapport figé (critère 18) ------------------------------------------------------------

MR <- tablexp:::MENTIONS_RAPPORT
section <- function(x, id) {
  t <- rawToChar(ecrire_rapport(x)); Encoding(t) <- "UTF-8"
  l <- strsplit(t, "\n", fixed = TRUE)[[1L]]
  i <- match(sprintf("<section id=\"%s\">", id), l)
  l[i:(i + match("</section>", l[-seq_len(i)]))]
}
rang <- function(l, cle) match(paste0("<p>", tablexp:::echapper_html(MR[[cle]]), "</p>"), l)
autre_nature <- modifier(COMPARAISON, nature = c("deces", "deces"), durees = numeric(0))
verifier("critère 18 : comparaison_table_ponderee à la suite de comparaison_portee si la table finale est pondérée et comparée, toute nature ; comparaison_rente_ponderee, après comparaison_rente_viagere, si une comparaison est de nature rente_viagere ; ni l'une ni l'autre sans le rôle, ni sans l'étape comparaison", {
  s <- function(...) sim(METHODES$denuit_goderniaux, ...)
  a <- section(KS$denuit_goderniaux$sans, "etape_comparaison"); b <- section(s(comparaison = autre_nature), "etape_comparaison")
  mixte <- section(s(comparaison = modifier(COMPARAISON, nature = c("deces", "rente_viagere"))), "etape_comparaison")
  n <- section(s(roles = RS[names(RS) != "montant"]), "etape_comparaison"); v <- section(s(comparaison = NULL), "etape_comparaison")
  cl <- c("comparaison_portee", "comparaison_table_ponderee", "comparaison_rente_viagere", "comparaison_rente_ponderee")
  r <- function(l) vapply(cl, function(k) rang(l, k), 0L, USE.NAMES = FALSE)
  tous(list(rente = identical(r(a) - r(a)[1L], 0:3), deces = identical(r(b) - r(b)[1L], c(0L, 1L, NA, NA)),
            mixte = identical(r(mixte) - r(mixte)[1L], 0:3), sans_role = identical(r(n) - r(n)[1L], c(0L, NA, 1L, NA)),
            sans_etape = all(is.na(r(v)))))
})
verifier("section etape_fermeture (textes d'actuary et de regulatory) : fermeture_portee, puis fermeture_ponderee sous le rôle, sous les trois méthodes ; absente sans le rôle ; « aucun test statistique »", {
  r <- function(x) { l <- section(x, "etape_fermeture"); c(rang(l, "fermeture_portee"), rang(l, "fermeture_ponderee")) }
  n <- r(sim(METHODES$denuit_goderniaux, roles = RS[names(RS) != "montant"], suite = FALSE))
  tous(list(avec = all(vapply(KS, function(k) identical(diff(r(k$sans)), 1L), NA)), sans = !is.na(n[1L]) && is.na(n[2L]),
            texte = grepl("aucun test statistique de fidélité aux observations n'est calculé, ni dans la zone fermée ni en deçà.",
                          MR[["fermeture_ponderee"]], fixed = TRUE)))
})

# --- programmation -------------------------------------------------------------------------------------

verifier("calculer_fermeture() (appel direct) : colonnes pondérées sans recette, recette pondérée sans colonnes, kannisto_k2 en méthode ou en variante -> erreur de programmation ; recette NULL sans colonnes admise", {
  f <- function(x, recette, methode = "denuit_goderniaux", variante = "aucune") tryCatch(tablexp:::calculer_fermeture(
    x$etapes$positionnement$resultat$table_positionnee, c(60, 92), x$etapes$exposition$resultat$exposition, character(0), methode, 0.95,
    character(0), character(0), 92, 120, "test", 80, 92, 85, 0, "a_echoir", numeric(0), variante, NULL, NULL, NULL, NULL,
    recette = recette), error = function(e) e)
  r <- tablexp:::deduire_recette(ROLES)
  prog <- function(x) inherits(x, "error") && !inherits(x, "refus_tablexp") && grepl("incompatibles", conditionMessage(x), fixed = TRUE)
  tous(list(sans_recette = prog(f(X, NULL)), sans_colonnes = prog(f(X0, r)), methode = prog(f(X, r, "kannisto_k2")),
            variante = prog(f(X, r, variante = "kannisto_k2")), admise = identical(f(X0, NULL)$resultat, fer(X0)),
            ponderee = identical(f(X, r)$resultat, fer(X))))
})
verifier("niveau_fermeture_invalide et domaine de niveau (textes d'actuary, rédaction neutre) : « le niveau des intervalles sur les observations en zone fermée » ; domaine : exact de Poisson ; en montants, gamma de Fay-Feuer et log-normal", {
  r <- refus_de(valider_plan(plan_de(modifier(FE, niveau = 1), TRUE, c(60, 92), character(0))))
  p <- tablexp:::PARAMETRES_ETAPES$fermeture
  !is.null(r) && identical(r$motif, "niveau_fermeture_invalide") &&
    startsWith(conditionMessage(r), "Fermeture : le niveau des intervalles sur les observations en zone fermée (niveau) doit être") &&
    grepl(paste("intervalle des observations en zone fermée (exact de Poisson ; en montants, gamma de Fay-Feuer et log-normal)",
                "et, sous kannisto_k2, intervalles des paramètres"), p$domaine[p$parametre == "niveau"], fixed = TRUE)
})
