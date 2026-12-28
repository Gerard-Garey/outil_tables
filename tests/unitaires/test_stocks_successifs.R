# -----------------------------------------------------------------------------
#  tests/unitaires/test_stocks_successifs.R : recette d'exposition « stocks
#  successifs » (issue #180 ; spécification d'actuary-approfondi acceptée,
#  M328 ; avis de forme (0''), G6, G7 et G14 ; ADR 0016, points 6 et 7)
#
#  Commit (4a) : champ conditionnel `inventaires` du plan (validation,
#  canonisation, présence selon la recette), p$inventaires, rôle type_ligne,
#  motifs (§ 7.2, § 7.3) et observations (§ 4) des stocks, refus
#  inventaire_sans_ligne (§ 7.4), testés en appel direct.
#  Commit (4b) : ligne `stocks_successifs` du catalogue et de la matrice,
#  paramètre conditionnel entree_entre_inventaires (ADR 0016, point 7.2),
#  preparer_donnees() sous les stocks avec l'exclusion par unité (amendement
#  A1 de la spécification, M339 : C5 amendé, C16 et son oracle), fenêtres et
#  hypothèses de la recette (§ 5, § 6), refus du § 7.1, relevés du § 7.5,
#  fiche (§ 10), oracle C1 (lignes reconstituées dans le test), C3, C6, C8,
#  C9, C14.
#  Commit (4c) : forme « stocks successifs » du simulateur (§ 11 ; C11) et
#  compléments de couverture demandés par actuary au visa de (4b) : fenêtres
#  sur une grille irrégulière avec délai, écrites à la main ; C2 en test
#  direct ; C6 contre les décomptes de l'attribut `simulation` ; C16-oracle
#  sur des jeux simulés, plusieurs graines (A1.8).
#  Deux identifiants (#190, B70) : motifs sur trois niveaux (étape (2a)) ;
#  réunion des contrats par tête (étape (2b), en fin de fichier) : cas H1 à
#  H9 et critères 1 à 11 du § 9 de la spécification de #190.
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  valeurs écrites à la main (motifs levés seuls sur une base construite à la
#  main, faits par unité et décomptes, refus, motifs et messages) ; identité
#  exacte (permutation des lignes reçues, aller-retour du plan, oracle des
#  lignes reconstituées, oracle de la base privée des unités exclues) ;
#  inégalité exacte (C3). Graines des jeux simulés de l'oracle C1 : 180L et
#  181L ; du C16-oracle sur jeux simulés : 180L, 181L et 182L ; du test
#  d'instant de la forme du simulateur : 183L (< 1000, exemptées du contrôle
#  de #176, règle A5) ; de la réunion par tête : 22500200, 22500201 et
#  22500210 (plage de B70, M1163).
# -----------------------------------------------------------------------------

D <- as.Date
VD <- list(depart = "vivant", arrivee = "deces")
rf <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(e) e)
controle <- function(r, module, motif) {
  if (is.null(r)) return("aucun refus levé")
  if (!identical(r$module, module)) return(sprintf("module « %s » au lieu de « %s »", r$module, module))
  if (!identical(r$motif, motif)) return(sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  TRUE
}

# Période 2015-2016, délai 0 : grille alignée 2014-12-31, 2015-12-31,
# 2016-12-31 (t_1 = début - 1, t_M = fin effective ; § 2.2).
PER <- list(debut = D("2015-01-01"), fin = D("2016-12-31"))
G3 <- D(c("2014-12-31", "2015-12-31", "2016-12-31"))
P3 <- tablexp:::valeurs_parametres_donnees(VD, PER, 0, G3)

# --- champ `inventaires` du plan (ADR 0016, point 7.1 ; § 2) ---------------------

plan_s <- function(inventaires = NULL, delai = 0, etapes = list(donnees = list(exclusions = character(0)))) {
  p <- list(transition = VD, periode = PER, delai_declaration = delai,
            validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)))
  if (!is.null(inventaires)) p$inventaires <- inventaires
  c(p, list(segmentation = character(0), etapes = etapes))
}
CN <- function(p) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES,
                                           tablexp:::ordres_canoniques())

verifier("inventaires : champ de CHAMPS_PLAN après delai_declaration, hors de CHAMPS_PLAN_REQUIS (valeur écrite à la main)",
         identical(tablexp:::CHAMPS_PLAN, c("transition", "periode", "delai_declaration", "inventaires",
                                            "definition_montant", "segmentation", "graine", "validite_usage", "etapes")) &&
           !("inventaires" %in% tablexp:::CHAMPS_PLAN_REQUIS))
verifier("inventaires : grille alignée admise par valider_plan() (Date double ou integer), plan rendu inchangé", {
  gi <- structure(as.integer(unclass(G3)), class = "Date")
  identical(valider_plan(plan_s(G3)), plan_s(G3)) && identical(valider_plan(plan_s(gi)), plan_s(gi))
})
# Défaut attendu (texte du message, élément et non nom de liste : un nom non
# ASCII est traduit dans le codage natif sous la locale C) et valeurs reçues.
CAS_INVALIDES <- list(
  list("classe autre que Date exacte, stockage autre que double ou integer, ou autre attribut",
       list(as.numeric(G3), as.character(G3), as.POSIXct(G3), structure(G3, names = c("a", "b", "c")),
            structure(unclass(G3), class = c("Date", "x")), list(G3))),
  list("moins de deux dates", list(G3[1L], G3[0L])),
  list("valeur manquante", list(c(G3, NA))),
  list("date non entière ou non finie", list(structure(c(unclass(G3), Inf), class = "Date"),
                                             structure(c(Inf, Inf), class = "Date"),
                                             structure(c(unclass(G3)[1L], Inf, Inf), class = "Date"),
                                             structure(c(-Inf, -Inf), class = "Date"))),
  list("date hors du domaine [0001-01-01, 9999-12-31]", list(structure(c(-800000, unclass(G3)), class = "Date"))),
  list("dates non strictement croissantes", list(rev(G3), G3[c(1L, 2L, 2L, 3L)])))
verifier("inventaires_invalides : chaque défaut de forme ou de domaine refusé (module construire_table), le défaut nommé dans le message (valeur écrite à la main)", {
  e <- character(0)
  for (cas in CAS_INVALIDES) for (x in cas[[2L]]) {
    d <- cas[[1L]]
    r <- rf(valider_plan(plan_s(x)))
    if (!isTRUE(controle(r, "construire_table", "inventaires_invalides")) ||
        !grepl(paste0("défaut(s) : ", d, "."), conditionMessage(r), fixed = TRUE)) e <- c(e, d)
  }
  if (length(e)) paste("écart :", paste(unique(e), collapse = " | ")) else TRUE
})
verifier("inventaires_invalides : plusieurs défauts cités ensemble (non entière, non croissante), details$inventaires = valeur reçue", {
  x <- structure(c(unclass(G3), 16500.5), class = "Date")
  r <- rf(valider_plan(plan_s(x)))
  isTRUE(controle(r, "construire_table", "inventaires_invalides")) && identical(r$details$inventaires, x) &&
    grepl("défaut(s) : date non entière ou non finie ; dates non strictement croissantes.", conditionMessage(r), fixed = TRUE)
})
verifier("inventaires_periode : premier inventaire autre que la veille du début, dernier autre que la fin effective (délai pris en compte) ; message exact (valeur écrite à la main)", {
  r1 <- rf(valider_plan(plan_s(G3[-1L])))
  r2 <- rf(valider_plan(plan_s(G3, delai = 31)))
  r3 <- rf(valider_plan(plan_s(D(c("2014-12-31", "2015-12-31", "2016-11-30")), delai = 31)))
  r4 <- rf(valider_plan(plan_s(D(c("2015-01-01", "2016-01-01")))))
  isTRUE(controle(r1, "construire_table", "inventaires_periode")) &&
    identical(conditionMessage(r1), paste(
      "Grille des inventaires non alignée sur la période d'observation : premier inventaire 2015-12-31 au lieu de",
      "2014-12-31 ; la première date doit être la veille du début (2014-12-31) et la dernière la fin effective",
      "(2016-12-31 : fin moins le délai de déclaration), une date d'inventaire désignant l'état en fin de journée.")) &&
    identical(r1$details$bornes, "premier") &&
    isTRUE(controle(r2, "construire_table", "inventaires_periode")) && identical(r2$details$bornes, "dernier") &&
    grepl("dernier inventaire 2016-12-31 au lieu de 2016-11-30", conditionMessage(r2), fixed = TRUE) &&
    is.null(r3) &&
    identical(r4$details$bornes, c("premier", "dernier")) &&
    identical(r4$details$attendu, D(c("2014-12-31", "2016-12-31")))
})
verifier("inventaires : forme contrôlée après les paramètres de l'étape donnees (période invalide refusée d'abord : periode_invalide)",
         isTRUE(controle(rf(valider_plan(modifyList(plan_s(G3[1L]), list(periode = list(debut = 1, fin = 2))))),
                         "donnees", "periode_invalide")))

verifier("canoniser_plan : inventaires en Date à stockage double, à sa place dans l'ordre de CHAMPS_PLAN ; idempotente ; plan sans inventaires sans champ (valeur écrite à la main)", {
  gi <- structure(as.integer(unclass(G3)), class = "Date")
  p <- plan_s(G3)
  p <- p[c("etapes", setdiff(names(p), "etapes"))]
  p$inventaires <- gi
  c1 <- CN(p)
  identical(names(c1), c("transition", "periode", "delai_declaration", "inventaires", "segmentation", "validite_usage",
                          "etapes")) &&
    identical(c1$inventaires, structure(as.double(unclass(G3)), class = "Date")) && identical(CN(c1), c1) &&
    !("inventaires" %in% names(CN(plan_s())))
})
verifier("canoniser_plan : inventaires sans classe Date -> erreur de programmation (plan non validé)",
         inherits(tryCatch(CN(c(plan_s(), list(inventaires = 1:3))), error = function(e) e), "error") &&
           !inherits(tryCatch(CN(c(plan_s(), list(inventaires = 1:3))), error = function(e) e), "refus_tablexp"))
verifier("ecrire_plan() / lire_plan() : aller-retour identical() d'un plan canonique qui porte la grille (identité exacte)", {
  c1 <- CN(plan_s(G3))
  identical(lire_plan(ecrire_plan(c1)), c1)
})

# Présence selon la recette (ADR 0016, point 7.1), propriété de la recette :
# rôle date_inventaire parmi ses rôles requis.
BL <- data.frame(n = D("1950-01-01"), e = D("2016-01-01"), s = D("2016-06-01"), c = "deces", stringsAsFactors = FALSE)
RL <- c(date_naissance = "n", date_entree = "e", date_sortie = "s", cause_sortie = "c")
REC_STOCKS <- list(recette = "stocks_successifs", roles_requis = c("type_ligne", "date_inventaire", "date_naissance",
                                                                   "date_sortie", "cause_sortie"))
verifier("inventaires_inattendus : plan en lignes qui porte la grille, refusé par construire_table() (module construire_table) ; message exact (valeur écrite à la main)", {
  r <- rf(construire_table(BL, RL, plan_s(G3)))
  isTRUE(controle(r, "construire_table", "inventaires_inattendus")) &&
    identical(conditionMessage(r), paste(
      "Le plan déclare une grille des inventaires (champ « inventaires ») alors que la recette",
      "« lignes_dates_completes » n'emploie pas de date d'inventaire ; la construction est refusée.")) &&
    identical(r$details$recette, "lignes_dates_completes") && identical(r$details$inventaires, G3)
})
verifier("inventaires_manquants : recette dont les rôles requis comptent date_inventaire, plan sans grille (appel direct, recette fabriquée) ; message exact ; grille présente admise", {
  r <- rf(tablexp:::controler_inventaires_recette(CN(plan_s()), REC_STOCKS))
  isTRUE(controle(r, "construire_table", "inventaires_manquants")) &&
    identical(conditionMessage(r), paste(
      "La recette « stocks_successifs » exige la grille des inventaires (champ « inventaires » du plan : dates",
      "des inventaires, la première la veille du début de la période, la dernière la fin effective) ; aucun",
      "défaut implicite, la construction est refusée.")) &&
    is.null(rf(tablexp:::controler_inventaires_recette(CN(plan_s(G3)), REC_STOCKS))) &&
    is.null(rf(tablexp:::controler_inventaires_recette(CN(plan_s()), list(recette = "lignes_dates_completes",
                                                                          roles_requis = RL[0L]))))
})
verifier("p$inventaires : présent (grille canonique) si valeurs_parametres_donnees() la reçoit, absent sinon ; p d'un plan en lignes sans élément inventaires (controler_plan_roles())", {
  e <- tablexp:::controler_plan_roles(BL, RL, plan_s(), NULL)
  identical(P3$inventaires, G3) &&
    identical(names(P3), c("transition", "debut", "fin", "borne", "periode", "delai_declaration", "inventaires")) &&
    !("inventaires" %in% names(tablexp:::valeurs_parametres_donnees(VD, PER, 0))) &&
    !("inventaires" %in% names(e$p)) && identical(e$p, tablexp:::valeurs_parametres_donnees(VD, PER, 0))
})
verifier("champ_inconnu : la liste des champs admis cite inventaires et definition_montant (#626) (valeur écrite à la main)", {
  r <- rf(valider_plan(c(plan_s(), list(foo = 1))))
  isTRUE(controle(r, "construire_table", "champ_inconnu")) &&
    grepl("(champs admis : « transition », « periode », « delai_declaration », « inventaires », « definition_montant », « segmentation », « graine », « validite_usage », « etapes »)",
          conditionMessage(r), fixed = TRUE)
})

# --- rôle type_ligne (§ 3) -----------------------------------------------------

verifier("type_ligne : rôle du catalogue, famille observation, type categorie, modalités inventaire et evenement ; employé par la recette stocks_successifs depuis le commit (4b) (valeur écrite à la main)", {
  cr <- catalogue_roles()
  k <- which(cr$role == "type_ligne")
  length(k) == 1L && identical(cr$famille[k], "observation") && identical(cr$type_admis[k], "character, factor") &&
    identical(cr$recettes[k], "stocks_successifs") && identical(tablexp:::MODALITES_TYPE_LIGNE, c("inventaire", "evenement")) &&
    identical(cr$role[k + 1L], "date_inventaire")
})
verifier("type_ligne déclaré sur une base en lignes : recettes_concurrentes depuis le commit (4b) (refus 5, discriminants des lignes et des stocks ; auparavant role_non_pris_en_charge) ; message exact", {
  b <- BL; b$t <- "inventaire"
  r <- rf(construire_table(b, c(RL, type_ligne = "t"), plan_s()))
  isTRUE(controle(r, "donnees", "recettes_concurrentes")) &&
    identical(conditionMessage(r), paste(
      "Les rôles déclarés relèvent de plusieurs recettes d'exposition (rôles propres à chacune :",
      "recette « lignes_dates_completes » : « date_entree » (colonnes « e ») ; recette « stocks_successifs » :",
      "« type_ligne » (colonnes « t »)) ; la recette n'est pas choisie à la place de l'utilisateur : retirer les",
      "rôles de la recette qui ne s'applique pas, la construction est refusée.")) &&
    identical(r$details, list(recette = c("lignes_dates_completes", "stocks_successifs"),
                              role = c("date_entree", "type_ligne"), colonne = c("e", "t")))
})

# --- motifs des stocks (§ 7.2, § 7.3) -----------------------------------------------

verifier("MOTIFS_LIGNES_STOCKS et MOTIFS_UNITE_STOCKS : listes fermées de la spécification de #180, § 7.2 et § 7.3, et de #190, § 2.1 (unite_tete_incoherente en fin), dans l'ordre (valeur écrite à la main)",
         identical(tablexp:::MOTIFS_LIGNES_STOCKS,
                   c("type_ligne_manquant", "type_ligne_hors_modalites", "id_contrat_manquant", "id_tete_manquant",
                     "naissance_manquante", "sexe_manquant", "sexe_hors_modalites", "segment_manquant",
                     "annee_naissance_incoherente", "age_aberrant", "inventaire_sans_date", "inventaire_hors_grille",
                     "inventaire_avec_sortie", "naissance_apres_inventaire", "inventaire_duplique", "sortie_manquante",
                     "cause_manquante", "cause_hors_modalites", "cause_en_cours", "evenement_avec_date_inventaire",
                     "naissance_apres_sortie")) &&
           identical(tablexp:::MOTIFS_UNITE_STOCKS,
                     c("unite_naissance_incoherente", "unite_sexe_incoherent", "unite_segment_incoherent",
                       "evenements_multiples", "presence_apres_evenement", "presence_interrompue",
                       "sortie_non_renseignee", "evenement_apres_absence", "unite_tete_incoherente")))
verifier("motifs des stocks : au catalogue depuis le commit (4b) (union des motifs des recettes : valider_plan() admet un code des stocks ; sous les lignes, construire_table() le refuse : exclusion_hors_recette)", {
  pl <- plan_s(etapes = list(donnees = list(exclusions = "presence_interrompue")))
  propres <- setdiff(c(tablexp:::MOTIFS_LIGNES_STOCKS, tablexp:::MOTIFS_UNITE_STOCKS),
                     c(tablexp:::MOTIFS_LIGNES, tablexp:::MOTIFS_TETE, tablexp:::MOTIFS_LIGNES_AGREGATS))
  is.null(rf(valider_plan(pl))) && length(propres) == 19L && all(propres %in% tablexp:::motifs_recettes()) &&
    isTRUE(controle(rf(construire_table(BL, RL, pl)), "donnees", "exclusion_hors_recette"))
})

# Base valide, six unités sur la grille G3 (une ligne par unité et par
# inventaire où elle est présente, une ligne par événement) :
#   A : P0, présente aux trois inventaires, en cours (fin C) ;
#   B : P0, présente à t_1 et t_2, décès le 2016-05-01 (fin S, intervalle 2) ;
#   C : vue pour la première fois à t_2 (E), présente à t_3 (fin C) ;
#   D : entrée et sortie entre deux inventaires, décès le 2015-06-01 (ES) ;
#   E : événement avant t_1, sans inventaire (HF) ;
#   F : P0, rachat le 2015-03-01 (fin S, intervalle 1).
NA_D <- D(NA)
BS <- data.frame(
  id = c("A", "A", "A", "B", "B", "B", "C", "C", "D", "E", "F", "F"),
  t = c("inventaire", "inventaire", "inventaire", "inventaire", "inventaire", "evenement", "inventaire", "inventaire",
        "evenement", "evenement", "inventaire", "evenement"),
  di = c(G3, G3[1:2], NA_D, G3[2:3], NA_D, NA_D, G3[1L], NA_D),
  sx = c("H", "H", "H", "F", "F", "F", "H", "H", "F", "H", "F", "F"),
  seg = c("a", "a", "a", "b", "b", "b", "a", "a", "b", "a", "b", "b"),
  n = D(c(rep("1950-03-01", 3), rep("1960-07-15", 3), rep("1970-01-01", 2), "1955-05-05", "1945-02-02",
          rep("1980-10-10", 2))),
  an = c(rep(1950L, 3), rep(1960L, 3), rep(1970L, 2), 1955L, 1945L, rep(1980L, 2)),
  s = D(c(NA, NA, NA, NA, NA, "2016-05-01", NA, NA, "2015-06-01", "2014-06-01", NA, "2015-03-01")),
  c = c(NA, NA, NA, NA, NA, "deces", NA, NA, "deces", "rachat", NA, "rachat"),
  stringsAsFactors = FALSE)
RS <- c(id_tete = "id", sexe = "sx", date_naissance = "n", annee_naissance = "an", type_ligne = "t",
        date_inventaire = "di", date_sortie = "s", cause_sortie = "c", segment = "seg")
motifs_s <- function(d, roles = RS, segmentation = "segment", p = P3) {
  m <- tablexp:::evaluer_motifs_stocks(d, roles, p, segmentation)$motifs
  m[lengths(m) > 0L]
}
modif <- function(col, valeur, ligne) { d <- BS; d[[col]][ligne] <- valeur; d }
ajout <- function(...) { d <- BS; l <- d[1L, ]; v <- list(...); for (k in names(v)) l[[k]] <- v[[k]]; rbind(d, l) }

verifier("motifs des stocks, base valide : aucun motif ; liste nommée dans l'ordre MOTIFS_LIGNES_STOCKS, MOTIFS_UNITE_STOCKS puis MOTIFS_TETE (#190)",
         !length(motifs_s(BS)) &&
           identical(names(tablexp:::evaluer_motifs_stocks(BS, RS, P3, "segment")$motifs),
                     c(tablexp:::MOTIFS_LIGNES_STOCKS, tablexp:::MOTIFS_UNITE_STOCKS, tablexp:::MOTIFS_TETE)))
# Chaque cas : base modifiée, lignes attendues. Motifs de toute ligne et de
# la ligne d'événement sur la ligne 9 (unité D, seule ligne : son retrait ne
# crée aucun motif d'unité) ; de la ligne d'inventaire sur la ligne 7 (C à
# t_2 : C reste vue pour la première fois à t_3). Un seul identifiant : sans
# unite_tete_incoherente ni motif de tête (CAS_T, deux identifiants).
RS_C <- c(id_contrat = "id", RS[names(RS) != "id_tete"])
CAS_S <- list(
  type_ligne_manquant = list(modif("t", NA, 9L), 9L),
  type_ligne_hors_modalites = list(modif("t", "Evenement", 9L), 9L),
  id_contrat_manquant = list(modif("id", NA, 9L), 9L, RS_C),
  id_tete_manquant = list(modif("id", NA, 9L), 9L),
  naissance_manquante = list(modif("n", NA_D, 9L), 9L),
  sexe_manquant = list(modif("sx", NA, 9L), 9L),
  sexe_hors_modalites = list(modif("sx", "X", 9L), 9L),
  segment_manquant = list(modif("seg", NA, 9L), 9L),
  annee_naissance_incoherente = list(modif("an", 1956L, 9L), 9L),
  age_aberrant = list({ d <- modif("n", D("1885-06-01"), 9L); d$an[9L] <- 1885L; d }, 9L),
  inventaire_sans_date = list(modif("di", NA_D, 7L), 7L),
  inventaire_hors_grille = list(modif("di", D("2015-06-30"), 7L), 7L),
  inventaire_avec_sortie = list(modif("c", "en_cours", 7L), 7L),
  naissance_apres_inventaire = list({ d <- modif("n", D("2016-01-01"), 7L); d$an[7L] <- 2016L; d }, 7L),
  inventaire_duplique = list(rbind(BS, BS[7L, ]), c(7L, 13L)),
  sortie_manquante = list(modif("s", NA_D, 9L), 9L),
  cause_manquante = list(modif("c", NA, 9L), 9L),
  cause_hors_modalites = list(modif("c", "Deces", 9L), 9L),
  cause_en_cours = list(modif("c", "en_cours", 9L), 9L),
  evenement_avec_date_inventaire = list(modif("di", G3[2L], 9L), 9L),
  naissance_apres_sortie = list({ d <- modif("n", D("2015-07-01"), 9L); d$an[9L] <- 2015L; d }, 9L),
  unite_naissance_incoherente = list({ d <- modif("n", D("1970-01-02"), 8L); d }, 7:8),
  unite_sexe_incoherent = list(modif("sx", "F", 8L), 7:8),
  unite_segment_incoherent = list(modif("seg", "b", 8L), 7:8),
  evenements_multiples = list(ajout(id = "B", t = "evenement", s = D("2016-06-01"), c = "deces", sx = "F", seg = "b",
                                    n = D("1960-07-15"), an = 1960L, di = NA_D), c(4:6, 13L)),
  presence_apres_evenement = list(ajout(id = "B", t = "inventaire", di = G3[3L], sx = "F", seg = "b",
                                        n = D("1960-07-15"), an = 1960L), c(4:6, 13L)),
  presence_interrompue = list(BS[-2L, ], c(1L, 2L)),
  sortie_non_renseignee = list(BS[-6L, ], 4:5),
  evenement_apres_absence = list(modif("s", D("2016-03-01"), 12L), 11:12))
verifier("motifs des stocks : chaque motif de la spécification (§ 7.2, § 7.3) levé seul sur une base construite à la main ; motifs d'unité marqués sur les lignes propres de l'unité", {
  e <- character(0)
  for (m in names(CAS_S)) {
    cas <- CAS_S[[m]]
    roles <- if (length(cas) > 2L) cas[[3L]] else RS
    o <- motifs_s(cas[[1L]], roles)
    if (!identical(o, stats::setNames(list(as.integer(cas[[2L]])), m))) e <- c(e, m)
  }
  if (identical(c(names(CAS_S), "unite_tete_incoherente"), c(tablexp:::MOTIFS_LIGNES_STOCKS, tablexp:::MOTIFS_UNITE_STOCKS)) &&
      !length(e)) TRUE
  else paste("écart :", paste(e, collapse = ", "))
})
verifier("motifs des stocks : unite_segment_incoherent seulement si le segment est employé par la segmentation",
         !length(motifs_s(CAS_S$unite_segment_incoherent[[1L]], segmentation = character(0))))
verifier("motifs des stocks (C5 amendé, amendement A1) : une unité porteuse d'un motif de ligne n'est soumise à aucun motif d'unité ; ses lignes propres sont des lignes de propagation (ligne de C à t_3 hors modalités ; valeur écrite à la main)", {
  ev <- tablexp:::evaluer_motifs_stocks(modif("sx", "X", 8L), RS, P3, "segment")
  identical(motifs_s(modif("sx", "X", 8L)), list(sexe_hors_modalites = 8L)) &&
    identical(ev$lignes_propagation, 7L) && identical(ev$unites_propagation, 1L)
})
verifier("motifs des stocks (amendement A1) : lignes de propagation vides sans motif de ligne, ou si le motif est porté par une ligne sans identifiant valide ou par l'unique ligne de l'unité (valeur écrite à la main)", {
  vide <- function(d) { ev <- tablexp:::evaluer_motifs_stocks(d, RS, P3, "segment")
                        identical(ev$lignes_propagation, integer(0)) && identical(ev$unites_propagation, 0L) }
  vide(BS) && vide(modif("id", NA, 1L)) && vide(modif("c", "Deces", 9L)) && vide(BS[-6L, ])
})
verifier("motifs des stocks : aucun motif de comparaison levé sur une valeur manquante (naissance manquante : ni age_aberrant, ni naissance_apres_inventaire ; sortie manquante : ni naissance_apres_sortie)", {
  identical(names(motifs_s(modif("n", NA_D, 7L))), "naissance_manquante") &&
    identical(names(motifs_s({ d <- modif("s", NA_D, 9L); d$n[9L] <- D("2016-01-01"); d$an[9L] <- 2016L; d })),
              "sortie_manquante")
})
verifier("motifs des stocks : ligne d'événement « en_cours » sans date de sortie -> cause_en_cours seul (sortie_manquante garde le sens des lignes) ; ligne sans type valide : aucun motif propre à un type", {
  identical(names(motifs_s({ d <- modif("c", "en_cours", 9L); d$s[9L] <- NA_D; d })), "cause_en_cours") &&
    identical(names(motifs_s({ d <- modif("t", "x", 7L); d$c[7L] <- "deces"; d })), "type_ligne_hors_modalites")
})
verifier("C7 (instant d'une date d'inventaire) : sortie le jour t_i, absente à t_i -> aucun motif ; sortie le jour t_i, présente à t_i -> presence_apres_evenement (lignes de l'unité)", {
  !length(motifs_s(modif("s", G3[2L], 12L))) &&
    identical(motifs_s(modif("s", G3[2L], 6L)), list(presence_apres_evenement = 4:6))
})
verifier("identifiant_stocks() (#190 ; valeur écrite à la main) : id_contrat s'il est déclaré, seul ou avec id_tete ; sinon id_tete ; aucun -> erreur de programmation, pas un refus", {
  f <- tablexp:::identifiant_stocks
  e <- tryCatch(f(RS[names(RS) != "id_tete"]), error = function(e) e)
  identical(f(RS), "id_tete") && identical(f(RS_C), "id_contrat") && identical(f(c(RS, id_contrat = "id")), "id_contrat") &&
    inherits(e, "error") && !inherits(e, "refus_tablexp")
})

# --- motifs sous deux identifiants (#190, § 2 ; appel direct) ------------------
#
# Base valide de quatre têtes et sept contrats, une ligne par contrat et par
# inventaire où il est présent, une ligne par événement :
#   T1 : K1 présent à t_1, t_2, t_3 (lignes 1 à 3) ; K2 vu à t_2 et t_3 (4, 5) ;
#   T2 : K3 et K4 présents à t_1 et t_2, décès le 2016-05-01 inscrit sur les
#        deux (6 à 8, 9 à 11) ;
#   T3 : K5 présent à t_1, rachat le 2015-03-01 (12, 13) ; K6 vu à t_3 (14) ;
#   T4 : K7 présent à t_1, t_2 et t_3 (15 à 17).
BT <- data.frame(
  ct = c("K1", "K1", "K1", "K2", "K2", "K3", "K3", "K3", "K4", "K4", "K4", "K5", "K5", "K6", "K7", "K7", "K7"),
  tt = c(rep("T1", 5), rep("T2", 6), rep("T3", 3), rep("T4", 3)),
  t = c(rep("inventaire", 7), "evenement", rep("inventaire", 2), "evenement", "inventaire", "evenement",
        rep("inventaire", 4)),
  di = c(G3, G3[2:3], G3[1:2], NA_D, G3[1:2], NA_D, G3[1L], NA_D, G3[3L], G3),
  sx = c(rep("H", 5), rep("F", 6), rep("H", 6)), seg = c(rep("a", 5), rep("b", 6), rep("a", 6)),
  n = D(c(rep("1950-03-01", 5), rep("1960-07-15", 6), rep("1970-01-01", 6))),
  s = D(c(rep(NA, 7), "2016-05-01", NA, NA, "2016-05-01", NA, "2015-03-01", rep(NA, 4))),
  c = c(rep(NA, 7), "deces", NA, NA, "deces", NA, "rachat", rep(NA, 4)), stringsAsFactors = FALSE)
RT <- c(id_tete = "tt", id_contrat = "ct", sexe = "sx", segment = "seg", date_naissance = "n", type_ligne = "t",
        date_inventaire = "di", date_sortie = "s", cause_sortie = "c")
P3_RA <- tablexp:::valeurs_parametres_donnees(list(depart = "en_cours", arrivee = "rachat"), PER, 0, G3)
motifs_t <- function(d, segmentation = "segment", p = P3, roles = RT) motifs_s(d, roles, segmentation, p)
propagation_t <- function(d) tablexp:::evaluer_motifs_stocks(d, RT, P3, "segment")$lignes_propagation
# poser(lignes, colonne = valeur, ...) : BT modifiée.
poser <- function(l, ..., d = BT) { v <- list(...); for (k in names(v)) d[[k]][l] <- v[[k]]; d }
verifier("#190 deux identifiants, base valide : aucun motif, aucune propagation, sous les deux transitions ; sous id_tete seul, la même base lève inventaire_duplique sur les têtes à contrats simultanés, presence_apres_evenement et presence_interrompue sur celle à contrats successifs (valeur écrite à la main)", {
  !length(motifs_t(BT)) && !length(motifs_t(BT, p = P3_RA)) && identical(propagation_t(BT), integer(0)) &&
    identical(motifs_t(BT, roles = RT[names(RT) != "id_contrat"]),
              list(inventaire_duplique = c(2:7, 9:10), presence_apres_evenement = 12:14, presence_interrompue = 12:14))
})
# Chaque cas : base, motifs attendus et leurs lignes (valeurs écrites à la
# main) ; le nom lu par un test est en ASCII (locale C, voir CAS_INVALIDES).
CAS_T <- list(
  "contrat à deux têtes" = list(poser(5L, tt = "T4"), list(unite_tete_incoherente = 4:5)),
  "naissances différentes" = list(poser(4:5, n = D("1950-03-02")), list(tete_naissance_incoherente = 1:5)),
  "sexes différents" = list(poser(4:5, sx = "F"), list(tete_sexe_incoherent = 1:5)),
  "segments distincts" = list(poser(4:5, seg = "b"), list(tete_segment_incoherent = 1:5)),
  "contrat présent après le décès porté par un autre" =
    list(rbind(BT[-11L, ], poser(10L, di = G3[3L])[10L, ]), list(tete_observee_apres_deces = c(6:10, 17L))),
  "deux dates de décès" = list(poser(11L, s = D("2016-05-02")), list(tete_observee_apres_deces = 6:11)),
  "rachat enregistré après le décès" =
    list(poser(11L, s = D("2016-05-02"), c = "rachat"), list(tete_observee_apres_deces = 6:11)),
  "décès au plus tard à t_1 (HF), autre contrat présent" =
    list(rbind(BT, poser(17L, ct = "K8", t = "evenement", di = NA_D, s = G3[1L], c = "deces")[17L, ]),
         list(tete_observee_apres_deces = 15:18)),
  "inventaire le jour du décès" =
    list(rbind(BT, poser(17L, ct = "K8", t = "evenement", di = NA_D, s = G3[3L], c = "deces")[17L, ]),
         list(tete_observee_apres_deces = 15:18)),
  "rachat le jour du décès" = list(poser(11L, c = "rachat"), list()),
  "rachat avant le décès" = list(poser(11L, s = D("2016-04-30"), c = "rachat"), list()),
  "décès et événement postérieurs à la période" =
    list(rbind(BT, poser(3L, t = "evenement", di = NA_D, s = D("2017-02-01"), c = "deces")[3L, ],
               poser(5L, t = "evenement", di = NA_D, s = D("2017-06-01"), c = "rachat")[5L, ]), list()),
  "id_tete manquant" = list(poser(4L, tt = NA), list(id_tete_manquant = 4L)),
  "id_contrat manquant" = list(poser(14L, ct = NA), list(id_contrat_manquant = 14L)),
  "contrat inscrit deux fois au même inventaire, deux têtes" =
    list(rbind(BT, poser(17L, tt = "T5")[17L, ]), list(inventaire_duplique = 17:18)))
verifier("#190 deux identifiants (valeur écrite à la main) : unite_tete_incoherente et chaque motif de tête levé seul, sur les lignes attendues ; les quatre situations de tete_observee_apres_deces (présence après le décès d'un autre contrat, deux dates de décès, rachat postérieur, décès avant la période) et l'inventaire du jour du décès ; non levé : sortie d'une autre cause au plus tard le jour du décès, décès postérieur à la période ; identifiants manquants lus chacun sur sa colonne", {
  e <- names(CAS_T)[!vapply(CAS_T, function(k) {
    o <- motifs_t(k[[1L]])
    if (length(k[[2L]])) identical(o, k[[2L]]) else !length(o)
  }, NA)]
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else TRUE
})
verifier("#190 (identité exacte) : lignes renversées -> mêmes motifs sur les mêmes lignes, même propagation", {
  e <- names(CAS_T)[!vapply(CAS_T, function(k) {
    d <- k[[1L]]; n <- nrow(d)
    a <- tablexp:::evaluer_motifs_stocks(d, RT, P3, "segment")
    b <- tablexp:::evaluer_motifs_stocks(d[n:1, ], RT, P3, "segment")
    ren <- function(l) sort(n + 1L - l)
    identical(lapply(b$motifs, ren), a$motifs) && identical(ren(b$lignes_propagation), a$lignes_propagation) &&
      identical(b$unites_propagation, a$unites_propagation)
  }, NA)]
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else TRUE
})
verifier("#190 trois niveaux (valeur écrite à la main) : un contrat porteur d'un motif de ligne ou d'unité n'est soumis à aucun motif de tête, et n'en fait lever aucun sur les autres contrats de sa tête", {
  # K2 né un autre jour que K1 ; ligne 5 au sexe hors modalités, puis née un
  # troisième jour ; K4 inventorié à t_3 après son propre décès.
  a <- poser(4:5, n = D("1950-03-02"))
  b <- rbind(BT, poser(10L, di = G3[3L])[10L, ])
  identical(motifs_t(poser(5L, sx = "X", d = a)), list(sexe_hors_modalites = 5L)) &&
    identical(motifs_t(poser(5L, n = D("1950-03-03"), d = a)), list(unite_naissance_incoherente = 4:5)) &&
    identical(motifs_t(b), list(presence_apres_evenement = c(9:11, 18L)))
})
verifier("#190 propagation par contrat (M1159 ; valeur écrite à la main) : id_tete manquant sur une ligne de K2 -> l'autre ligne de K2 seule, non celles de K1 ; id_contrat manquant sur une ligne de K2 -> aucune ligne", {
  identical(propagation_t(poser(4L, tt = NA)), 5L) && identical(propagation_t(poser(4L, ct = NA)), integer(0))
})
verifier("#190 porteur de la transition et segmentation (valeur écrite à la main) : tete_segment_incoherent ni sous le rachat, ni hors segmentation ; les autres motifs à deux identifiants inchangés sous le rachat", {
  d <- CAS_T[["segments distincts"]][[1L]]
  !length(motifs_t(d, p = P3_RA)) && !length(motifs_t(d, segmentation = character(0))) &&
    all(vapply(CAS_T[names(CAS_T) != "segments distincts"], function(k) identical(motifs_t(k[[1L]], p = P3_RA), motifs_t(k[[1L]])), NA))
})
verifier("#190 (valeur écrite à la main) : identifiants de tête comparés par égalité exacte, non par leur écriture (0.1 + 0.2 et 0.3, même chaîne) : contrat à deux têtes levé ; deux têtes distinctes non réunies", {
  d <- BT; d$tt <- c(rep(0.3, 5), rep(2, 6), rep(3, 3), rep(4, 3))
  d1 <- d; d1$tt[5L] <- 0.1 + 0.2
  d2 <- d; d2$tt[4:5] <- 0.1 + 0.2; d2$n[4:5] <- D("1950-03-02")
  identical(as.character(d1$tt[5L]), as.character(d1$tt[4L])) &&
    identical(motifs_t(d1), list(unite_tete_incoherente = 4:5)) && !length(motifs_t(d2))
})
verifier("#190 (identité exacte) : un contrat par tête, mêmes identifiants : motifs et propagation de CAS_S identiques sous les deux identifiants et sous id_contrat seul", {
  cas <- c(list(list(BS)), CAS_S[!(names(CAS_S) %in% c("id_contrat_manquant", "id_tete_manquant"))])
  all(vapply(cas, function(k) identical(tablexp:::evaluer_motifs_stocks(k[[1L]], c(RS, id_contrat = "id"), P3, "segment"),
                                        tablexp:::evaluer_motifs_stocks(k[[1L]], RS_C, P3, "segment")), NA))
})

# --- observations des stocks (§ 4) et inventaire_sans_ligne (§ 7.4) ---------------

obs_s <- function(d, roles = RS, segmentation = "segment", donnees = d)
  tablexp:::observations_stocks(d, seq_len(nrow(d)), roles, segmentation, P3, donnees)
OB <- obs_s(BS)
verifier("observations des stocks : une observation par unité, rangées par identifiant ; faits par unité (indices f, l, événement, intervalle, classe P0 / E / ES / HF, fin S / C), sans hypothèse (valeur écrite à la main)", {
  o <- OB$observations
  identical(OB$unite, "tete") &&
    identical(names(o), c("unite", "ligne", "nb_lignes", "date_naissance", "sexe", "segment", "premier_inventaire",
                          "dernier_inventaire", "date_sortie", "cause", "intervalle", "classe", "fin")) &&
    identical(o$unite, c("A", "B", "C", "D", "E", "F")) && identical(o$ligne, c(1L, 4L, 7L, 9L, 10L, 11L)) &&
    identical(o$nb_lignes, c(3L, 3L, 2L, 1L, 1L, 2L)) &&
    identical(o$date_naissance, D(c("1950-03-01", "1960-07-15", "1970-01-01", "1955-05-05", "1945-02-02", "1980-10-10"))) &&
    identical(o$sexe, c("H", "F", "H", "F", "H", "F")) && identical(o$segment, c("a", "b", "a", "b", "a", "b")) &&
    identical(o$premier_inventaire, c(1L, 1L, 2L, NA, NA, 1L)) && identical(o$dernier_inventaire, c(3L, 2L, 3L, NA, NA, 1L)) &&
    identical(o$date_sortie, D(c(NA, "2016-05-01", NA, "2015-06-01", "2014-06-01", "2015-03-01"))) &&
    identical(o$cause, c(NA, "deces", NA, "deces", "rachat", "rachat")) &&
    identical(o$intervalle, c(NA, 2L, NA, 1L, NA, 1L)) &&
    identical(o$classe, c("P0", "P0", "E", "ES", "HF", "P0")) && identical(o$fin, c("C", "S", "C", NA, NA, "S")) &&
    identical(OB$observation_des_lignes, c(1L, 1L, 1L, 2L, 2L, 2L, 3L, 3L, 4L, 5L, 6L, 6L))
})
verifier("observations des stocks : relevés (décompte des classes, ES par cause, présents par inventaire, entrants, ES et sorties par cause par intervalle ; valeur écrite à la main)", {
  r <- OB$releves
  identical(r[c("unites", "p0", "entrees", "entres_sortis", "hors_fenetre", "fin_sortie", "fin_censure")],
            list(unites = 6L, p0 = 3L, entrees = 1L, entres_sortis = 1L, hors_fenetre = 1L, fin_sortie = 2L,
                 fin_censure = 2L)) &&
    identical(r$entres_sortis_par_cause, c(deces = 1L, rachat = 0L, terme = 0L, autre = 0L)) &&
    identical(r$inventaires, data.frame(date_inventaire = G3 + 0, presents = c(3L, 3L, 2L))) &&
    identical(r$intervalles, data.frame(debut = G3[1:2] + 0, fin = G3[2:3] + 0, entrants = c(1L, 0L),
                                        entres_sortis = c(1L, 0L), sorties_deces = c(0L, 1L), sorties_rachat = c(1L, 0L),
                                        sorties_terme = c(0L, 0L), sorties_autre = c(0L, 0L)))
})
verifier("observations des stocks : unité contrat sous id_contrat ; identifiants numériques rangés par valeur (9 < 10 < 100), non par chaîne", {
  d <- BS; d$id <- c(10, 10, 10, 9, 9, 9, 100, 100, 5, 1000, 20, 20)
  o <- obs_s(d, RS_C)
  identical(o$unite, "contrat") && identical(o$observations$unite, c(5, 9, 10, 20, 100, 1000)) &&
    identical(o$observations$classe, c("ES", "P0", "P0", "P0", "E", "HF"))
})
verifier("observations des stocks (C14, partiel) : une permutation des lignes reçues donne les mêmes observations (hors premier numéro de ligne) et les mêmes relevés (identité exacte)", {
  perm <- c(12L, 3L, 9L, 1L, 6L, 10L, 2L, 8L, 5L, 11L, 4L, 7L)
  o2 <- obs_s(BS[perm, ])
  a <- OB$observations; b <- o2$observations
  identical(a[names(a) != "ligne"], b[names(b) != "ligne"]) && identical(o2$releves, OB$releves) &&
    identical(o2$observation_des_lignes, OB$observation_des_lignes[perm])
})
verifier("observations des stocks : unité incohérente (motifs d'unité non appliqués) -> erreur de programmation", {
  e <- tryCatch(obs_s(BS[-6L, ]), error = function(e) e)
  inherits(e, "error") && !inherits(e, "refus_tablexp")
})
# Grille G3, une unité présente à t_1 et t_2, décès entre t_2 et t_3 : aucune
# unité présente à t_3.
B1 <- data.frame(id = c("A", "A", "A"), t = c("inventaire", "inventaire", "evenement"), di = c(G3[1:2], NA_D),
                 sx = "H", seg = "a", n = D("1950-03-01"), an = 1950L, s = D(c(NA, NA, "2016-06-01")),
                 c = c(NA, NA, "deces"), stringsAsFactors = FALSE)
verifier("inventaire_sans_ligne : date de la grille sans unité présente, aucune ligne d'inventaire reçue (module donnees) ; message exact (valeur écrite à la main)", {
  r <- rf(obs_s(B1))
  isTRUE(controle(r, "donnees", "inventaire_sans_ligne")) &&
    identical(conditionMessage(r), paste(
      "Inventaire(s) sans aucune unité présente sur les lignes retenues : 2016-12-31 (aucune ligne reçue à",
      "cette date d'inventaire) ; la grille du plan suppose un inventaire exhaustif à chacune de ses dates (un portefeuille vide à une",
      "date d'inventaire n'est pas pris en charge), la construction est refusée.")) &&
    identical(r$details$dates, G3[3L]) && identical(r$details$lignes_recues, 0L)
})
verifier("inventaire_sans_ligne : date dont toutes les lignes d'inventaire reçues sont exclues ; message qui les décompte", {
  recues <- rbind(B1, transform(B1[1L, ], id = "Z", di = G3[3L]))
  r <- rf(obs_s(B1, donnees = recues))
  isTRUE(controle(r, "donnees", "inventaire_sans_ligne")) &&
    grepl("2016-12-31 (1 ligne(s) reçue(s) à cette date d'inventaire, toutes exclues)", conditionMessage(r), fixed = TRUE) &&
    identical(r$details$lignes_recues, 1L)
})
verifier("inventaire_sans_ligne : ligne reçue datée de la date de grille, à type_ligne manquant (exclue) : comptée parmi les lignes reçues, quel que soit son type (réserve d'actuary)", {
  # Unité B présente à t_2 et t_3, décès hors période ; la seule ligne reçue
  # à t_1 (unité A) a un type manquant et n'est pas retenue.
  retenues <- data.frame(id = "B", t = c("inventaire", "inventaire"), di = G3[2:3], sx = "H", seg = "a",
                         n = D("1950-03-01"), an = 1950L, s = NA_D, c = NA_character_, stringsAsFactors = FALSE)
  recues <- rbind(transform(retenues[1L, ], id = "A", t = NA_character_, di = G3[1L]), retenues)
  r <- rf(tablexp:::observations_stocks(retenues, 2:3, RS, "segment", P3, recues))
  isTRUE(controle(r, "donnees", "inventaire_sans_ligne")) &&
    grepl("2014-12-31 (1 ligne(s) reçue(s) à cette date d'inventaire, toutes exclues)", conditionMessage(r), fixed = TRUE) &&
    identical(r$details$lignes_recues, 1L) && identical(r$details$dates, G3[1L])
})

# =============================================================================
# Commit (4b) : recette au catalogue, paramètre conditionnel, preparer_donnees(),
# fenêtres, hypothèses, oracles.
# =============================================================================

# Plan des stocks sur la grille G3 (période 2015-2016, délai 0). `mode` NULL :
# paramètre entree_entre_inventaires absent ; `exposition` FALSE : plan réduit
# à l'étape donnees.
plan_st <- function(mode = "milieu", exclusions = character(0), sup = NULL, segmentation = "segment",
                    convention = "plus_fine", par_annee = FALSE, transition = VD, inventaires = G3,
                    exposition = TRUE, graine = NULL) {
  p <- list(transition = transition, periode = PER, delai_declaration = 0,
            validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)))
  if (!is.null(inventaires)) p$inventaires <- inventaires
  p$segmentation <- segmentation
  if (!is.null(graine)) p$graine <- graine
  ex <- list(convention = convention, par_annee = par_annee)
  if (!is.null(mode)) ex$entree_entre_inventaires <- mode
  p$etapes <- c(list(donnees = list(exclusions = exclusions)), if (exposition) list(exposition = ex), sup)
  p
}
BRUT3 <- list(brut = list(estimateurs = c("poisson", "binomial", "kaplan_meier"), niveau = 0.95))
# Avertissements hors role_non_employe (rôle sexe déclaré, segmentation
# « segment » des plans de la base BS).
avert_s <- function(x) {
  a <- x$avertissements
  a <- a[a$code != "role_non_employe", , drop = FALSE]
  rownames(a) <- NULL
  a
}
codes <- function(x, etape = NULL) {
  a <- avert_s(x)
  if (!is.null(etape)) a <- a[a$etape == etape, , drop = FALSE]
  a$code
}

# --- catalogue des recettes et matrice (ADR 0016, points 1 et 5 ; § 3, § 8) -------

CAT <- tablexp:::CATALOGUE_RECETTES
MAT <- tablexp:::MATRICE_RECETTES
verifier("catalogue des recettes, (4b) : ligne stocks_successifs (§ 3 : type_ligne, date_inventaire, naissance, date et cause de sortie requises ; un identifiant parmi id_tete, id_contrat ; annee_naissance, sexe, segment facultatifs ; discriminants type_ligne et date_inventaire ; native dernier_anniversaire, § 9 ; seam fenetres ; motifs des stocks ; valeur écrite à la main)", {
  k <- match("stocks_successifs", CAT$recette)
  identical(CAT$recette, c("lignes_dates_completes", "agregats", "stocks_successifs")) &&
    identical(CAT$requis[[k]], c("type_ligne", "date_inventaire", "date_naissance", "date_sortie", "cause_sortie")) &&
    identical(CAT$un_parmi[[k]], list(c("id_tete", "id_contrat"))) &&
    identical(CAT$facultatifs[[k]], c("annee_naissance", "sexe", "segment")) &&
    identical(CAT$discriminants[[k]], c("type_ligne", "date_inventaire")) &&
    identical(CAT$convention_native[k], "dernier_anniversaire") && identical(CAT$seam[k], "fenetres") &&
    identical(CAT$motifs_ligne[[k]], tablexp:::MOTIFS_LIGNES_STOCKS) &&
    identical(CAT$motifs_unite[[k]], c(tablexp:::MOTIFS_UNITE_STOCKS, tablexp:::MOTIFS_TETE))
})
verifier("matrice, (4b) : lignes stocks_successifs (§ 8 : tout admis, lissage compris, sauf importance_exclusions, motif importance_exclusions_stocks ; coherence_regularite admise, #144 ; fermeture admise, #430 ; table_unique admise, #450 ; incertitude admise, #643 ; marge admise, #530 ; comparaison admise, #524 ; valeur écrite à la main)", {
  m <- MAT[MAT$recette == "stocks_successifs", -1L]; rownames(m) <- NULL
  identical(m, data.frame(
    etape = c("donnees", "exposition", "brut", "brut", "brut", "brut", "lissage", "positionnement", "fermeture",
              "table_unique", "incertitude", "marge", "homogeneite", "coherence_regularite", "validation",
              "importance_exclusions", "comparaison"),
    estimateur = c(NA, NA, NA, "poisson", "binomial", "kaplan_meier", rep(NA, 11L)),
    admis = c(rep("oui", 15L), "non", "oui"), role_requis = NA_character_,
    motif = c(rep(NA_character_, 15L), "importance_exclusions_stocks", NA), stringsAsFactors = FALSE))
})
verifier("deduire_recette(), (4b) : rôles des stocks -> recette stocks_successifs, convention native dernier_anniversaire, rôles employés, seam fenetres, motifs ligne, unité puis tête (valeur écrite à la main)", {
  r <- tablexp:::deduire_recette(RS)
  identical(r$recette, "stocks_successifs") && identical(r$convention_native, "dernier_anniversaire") &&
    identical(r$roles_employes, c("type_ligne", "date_inventaire", "date_naissance", "date_sortie", "cause_sortie",
                                  "id_tete", "id_contrat", "annee_naissance", "sexe", "segment")) &&
    identical(r$seam, "fenetres") &&
    identical(r$motifs, c(tablexp:::MOTIFS_LIGNES_STOCKS, tablexp:::MOTIFS_UNITE_STOCKS, tablexp:::MOTIFS_TETE))
})
verifier("deduire_recette(), (4b) : rôles des stocks sans identifiant -> aucune_recette, seule la recette des stocks listée, « un rôle parmi » (message écrit à la main)", {
  r <- rf(tablexp:::deduire_recette(RS[names(RS) != "id_tete"]))
  isTRUE(controle(r, "donnees", "aucune_recette")) &&
    identical(conditionMessage(r), paste("Aucune recette d'exposition ne s'applique ; rôles requis absents, recette par recette :",
                                         "recette « stocks_successifs » : un rôle parmi « id_tete », « id_contrat ».")) &&
    identical(r$details$recette, "stocks_successifs")
})
verifier("catalogue_roles(), (4b) : colonne recettes des rôles des stocks (valeur écrite à la main)", {
  v <- stats::setNames(catalogue_roles()$recettes, catalogue_roles()$role)
  identical(unname(v[c("type_ligne", "date_inventaire", "id_tete", "id_contrat", "date_naissance", "annee_naissance",
                       "date_sortie", "cause_sortie", "sexe", "segment", "date_entree")]),
            c("stocks_successifs", "stocks_successifs", rep("lignes_dates_completes, stocks_successifs", 6L),
              rep("lignes_dates_completes, agregats, stocks_successifs", 2L), "lignes_dates_completes"))
})

# --- paramètre conditionnel entree_entre_inventaires (ADR 0016, point 7.2) ------

verifier("PARAMETRES_ETAPES, (4b) : six colonnes ; colonne recette (NA pour tout paramètre existant) ; exposition : entree_entre_inventaires, character, conditionnel à stocks_successifs (valeur écrite à la main)", {
  pe <- tablexp:::PARAMETRES_ETAPES
  all(vapply(pe, function(t) identical(names(t), c("parametre", "type", "domaine", "recette", "selon", "valeurs")), NA)) &&
    identical(pe$exposition$parametre, c("convention", "par_annee", "entree_entre_inventaires")) &&
    identical(pe$exposition$type, c("character", "logical", "character")) &&
    identical(pe$exposition$recette, c(NA, NA, "stocks_successifs")) &&
    all(is.na(unlist(lapply(pe[names(pe) != "exposition"], function(t) t$recette)))) &&
    identical(tablexp:::VALEURS_ENTREE_ENTRE_INVENTAIRES, c("premier_inventaire", "milieu"))
})
verifier("parametre_manquant (stocks, paramètre absent ; module construire_table, contrôlé après la recette) : message exact, details ; valider_plan() admet le plan", {
  pl <- plan_st(mode = NULL)
  r <- rf(construire_table(BS, RS, pl))
  is.null(rf(valider_plan(pl))) && isTRUE(controle(r, "construire_table", "parametre_manquant")) &&
    identical(conditionMessage(r), paste("Étape « exposition » : paramètre(s) requis absent(s) « entree_entre_inventaires »",
                                         "sous la recette « stocks_successifs » (aucun défaut implicite).")) &&
    identical(r$details, list(etape = "exposition", parametre = "entree_entre_inventaires", recette = "stocks_successifs"))
})
verifier("parametre_inattendu (lignes, paramètre présent ; module construire_table) : message visé par actuary, details ; valider_plan() admet le plan", {
  pl <- plan_s(etapes = list(donnees = list(exclusions = character(0)),
                             exposition = list(convention = "plus_fine", par_annee = FALSE,
                                               entree_entre_inventaires = "milieu")))
  r <- rf(construire_table(BL, RL, pl))
  is.null(rf(valider_plan(pl))) && isTRUE(controle(r, "construire_table", "parametre_inattendu")) &&
    identical(conditionMessage(r), paste("Étape « exposition » : paramètre(s) « entree_entre_inventaires » sans objet pour la",
                                         "recette « lignes_dates_completes » (employé(s) par la recette « stocks_successifs ») ;",
                                         "un paramètre sans effet n'est pas admis dans le plan.")) &&
    identical(r$details, list(etape = "exposition", parametre = "entree_entre_inventaires",
                              recette = "lignes_dates_completes"))
})
verifier("entree_entre_inventaires_invalide (valider_plan(), module exposition) : valeur hors des deux modes, NA, longueur 2, attribut, autre type ; message exact", {
  ko <- list("trapeze", NA_character_, c("milieu", "milieu"), c(a = "milieu"), 1, TRUE, factor("milieu"))
  rs <- lapply(ko, function(x) rf(valider_plan(plan_st(mode = x))))
  all(vapply(rs, function(r) isTRUE(controle(r, "exposition", "entree_entre_inventaires_invalide")), NA)) &&
    identical(conditionMessage(rs[[1L]]), paste("L'hypothèse d'entrée entre inventaires (entree_entre_inventaires) doit être une",
                                                "chaîne unique, sans attribut, prise dans « premier_inventaire », « milieu » (aucun",
                                                "défaut).")) &&
    is.null(rf(valider_plan(plan_st(mode = "premier_inventaire")))) && is.null(rf(valider_plan(plan_st(mode = "milieu"))))
})
verifier("entree_entre_inventaires_invalide (valider_plan()) : paramètre présent à NULL -> refus (le plan le porte), alors que l'absence du paramètre est admise (#196, point 3 ; cohérence avec les autres paramètres)", {
  p <- plan_st(); p$etapes$exposition["entree_entre_inventaires"] <- list(NULL)
  r <- rf(valider_plan(p))
  "entree_entre_inventaires" %in% names(p$etapes$exposition) && isTRUE(controle(r, "exposition", "entree_entre_inventaires_invalide")) &&
    is.null(rf(valider_plan(plan_st(mode = NULL))))
})
verifier("valider_plan() n'évalue aucune valeur du plan (#196, point 3) : objet de langage sous entree_entre_inventaires -> refus entree_entre_inventaires_invalide ; sous convention -> refus convention_invalide, sans que l'expression soit évaluée", {
  p1 <- plan_st(); p1$etapes$exposition$entree_entre_inventaires <- quote(paste0("mil", "ieu"))
  p2 <- plan_st(); p2$etapes$exposition$convention <- quote(stop("évalué"))
  r1 <- rf(valider_plan(p1))
  r2 <- tryCatch(valider_plan(p2), refus_tablexp = function(e) e, error = function(e) e)
  isTRUE(controle(r1, "exposition", "entree_entre_inventaires_invalide")) &&
    inherits(r2, "refus_tablexp") && identical(r2$motif, "convention_invalide")
})
verifier("canoniser_plan(), (4b) : paramètres d'étape dans l'ordre du catalogue restreint aux présents ; idempotente avec et sans paramètre conditionnel ; paramètre sans recette absent -> erreur de programmation ; aller-retour ecrire_plan() / lire_plan() (identité exacte)", {
  p <- plan_st()
  p$etapes$exposition <- p$etapes$exposition[c("entree_entre_inventaires", "par_annee", "convention")]
  c1 <- CN(p); c0 <- CN(plan_st(mode = NULL))
  manque <- plan_st(); manque$etapes$exposition$par_annee <- NULL
  e <- tryCatch(CN(manque), error = function(e) e)
  identical(names(c1$etapes$exposition), c("convention", "par_annee", "entree_entre_inventaires")) &&
    identical(CN(c1), c1) && identical(CN(c0), c0) && identical(names(c0$etapes$exposition), c("convention", "par_annee")) &&
    inherits(e, "error") && !inherits(e, "refus_tablexp") && identical(lire_plan(ecrire_plan(c1)), c1)
})

# --- refus du § 7.1 propres aux stocks (C4, C12) ----------------------------------

verifier("recettes_concurrentes (C12) : rôles des stocks avec date_entree -> refus 5, module donnees", {
  b <- BS; b$e <- b$n
  isTRUE(controle(rf(construire_table(b, c(RS, date_entree = "e"), plan_st())), "donnees", "recettes_concurrentes"))
})
verifier("deux identifiants (C12, QS3 ; #190, ADR 0014, annotation du 22/12/2026, (a)) : id_tete et id_contrat admis ensemble sous le décès (unité tete, sans avertissement unite_contrat) et sous le rachat (unité contrat)", {
  b <- BS; b$ct <- b$id
  x <- construire_table(b, c(RS, id_contrat = "ct"), plan_st())
  y <- construire_table(b, c(RS, id_contrat = "ct"), plan_st(transition = list(depart = "en_cours", arrivee = "rachat")))
  identical(x$fiche$unite_observation, "tete") && !("unite_contrat" %in% codes(x)) &&
    identical(y$fiche$unite_observation, "contrat")
})
RA <- list(depart = "en_cours", arrivee = "rachat")
verifier("identifiant_inadapte (C12) : rachat (transition portée par le contrat) avec id_tete seul -> refus, message exact ; avec id_contrat seul : admis, unité contrat, sans avertissement unite_contrat", {
  r <- rf(construire_table(BS, RS, plan_st(transition = RA)))
  x <- construire_table(BS, RS_C, plan_st(transition = RA))
  isTRUE(controle(r, "donnees", "identifiant_inadapte")) &&
    identical(conditionMessage(r), paste("Sous la recette « stocks_successifs », la transition « en_cours_rachete » porte sur le",
                                         "contrat : le rôle « id_tete » seul ne désigne pas l'unité de la transition (les contrats",
                                         "d'une même tête ne se distinguent pas) ; déclarer le rôle « id_contrat », la construction",
                                         "est refusée.")) &&
    identical(r$details, list(recette = "stocks_successifs", transition = "en_cours_rachete", role = "id_tete")) &&
    identical(x$fiche$unite_observation, "contrat") && !("unite_contrat" %in% codes(x))
})
verifier("unite_contrat (§ 3) : décès avec id_contrat seul -> admis, unité contrat, avertissement unite_contrat (même texte que sous les lignes), repris par fiche$avertissement_unite", {
  x <- construire_table(BS, RS_C, plan_st())
  a <- x$avertissements
  identical(x$fiche$unite_observation, "contrat") && identical(sum(a$code == "unite_contrat"), 1L) &&
    identical(a$message[a$code == "unite_contrat"], paste("Unité d'observation : contrat (aucun identifiant de tête déclaré) ;",
                                                          "une tête titulaire de plusieurs contrats est comptée plusieurs fois,",
                                                          "ce qui surestime l'exposition et peut compter plusieurs fois un même décès.")) &&
    identical(x$fiche$avertissement_unite, a$message[a$code == "unite_contrat"])
})
verifier("importance_exclusions_stocks (C12, QS4) : étape refusée par la matrice, module donnees, message exact", {
  r <- rf(construire_table(BS, RS, plan_st(sup = list(importance_exclusions = list(niveau = 0.95)))))
  isTRUE(controle(r, "donnees", "importance_exclusions_stocks")) &&
    identical(conditionMessage(r), paste("Sous la recette « stocks_successifs », l'étape « importance_exclusions » n'est pas",
                                         "admise ; la construction est refusée."))
})
verifier("inventaires_manquants (C9) : rôles des stocks, plan sans grille -> refus par construire_table() (module construire_table)",
         isTRUE(controle(rf(construire_table(BS, RS, plan_st(inventaires = NULL))), "construire_table", "inventaires_manquants")))
verifier("exclusion_hors_recette : code des lignes (contrat_duplique) exclu sous les stocks -> refus, module donnees",
         isTRUE(controle(rf(construire_table(BS, RS, plan_st(exclusions = "contrat_duplique"))), "donnees",
                         "exclusion_hors_recette")))
verifier("#190 (valeur écrite à la main) : les cinq motifs qui demandent deux identifiants, exclus sous id_tete seul : admis (auparavant exclusion_hors_recette pour les quatre tete_*), un avertissement exclusion_motif_non_evalue chacun, mêmes tables que sans exclusion", {
  m <- c("unite_tete_incoherente", "tete_naissance_incoherente", "tete_sexe_incoherent", "tete_segment_incoherent",
         "tete_observee_apres_deces")
  x <- construire_table(BS, RS, plan_st(exclusions = m)); x0 <- construire_table(BS, RS, plan_st())
  a <- x$avertissements[x$avertissements$code == "exclusion_motif_non_evalue", ]
  nrow(a) == 5L && all(grepl("id_contrat", a$message, fixed = TRUE)) &&
    identical(x$etapes$donnees$resultat$nombre_lignes_exclues, 0L) &&
    identical(x$etapes$exposition$resultat, x0$etapes$exposition$resultat) &&
    identical(x$etapes$brut$resultat, x0$etapes$brut$resultat)
})
verifier("rôles non employés par les stocks : date_evenement refusé (role_non_pris_en_charge, refus 4)", {
  b <- BS; b$de <- b$s
  isTRUE(controle(rf(construire_table(b, c(RS, date_evenement = "de"), plan_st())), "donnees", "role_non_pris_en_charge"))
})

# --- preparer_donnees() sous les stocks (C5 amendé ; amendement A1) -------------

PROP <- list(inventaire_sans_date = 8L, inventaire_hors_grille = 8L, inventaire_avec_sortie = 8L,
             naissance_apres_inventaire = 8L, inventaire_duplique = 8L)
verifier("C5 : chaque motif des § 7.2 et 7.3, levé seul, est refusé par défaut (ligne_invalide qui le nomme, décompte et premières lignes) et excluable (lignes portant le motif, lignes de propagation exclues avec elles) ; aucun autre motif levé (valeur écrite à la main)", {
  e <- character(0)
  for (m in names(CAS_S)) {
    cas <- CAS_S[[m]]
    roles <- if (length(cas) > 2L) cas[[3L]] else RS
    att <- as.integer(cas[[2L]])
    r <- rf(construire_table(cas[[1L]], roles, plan_st(exposition = FALSE)))
    ok_refus <- isTRUE(controle(r, "donnees", "ligne_invalide")) && identical(names(r$details$lignes), m) &&
      identical(r$details$lignes[[m]], att) && identical(unname(r$details$decompte), length(att)) &&
      grepl(sprintf("« %s » : %d ligne(s), premières lignes %s", m, length(att), paste(att, collapse = ", ")),
            conditionMessage(r), fixed = TRUE)
    x <- tryCatch(construire_table(cas[[1L]], roles, plan_st(exposition = FALSE, exclusions = m)), error = function(e) NULL)
    prop <- if (is.null(PROP[[m]])) integer(0) else PROP[[m]]
    rd <- x$etapes$donnees
    ok_excl <- !is.null(x) && identical(rd$resultat$lignes_exclues, stats::setNames(list(att), m)) &&
      identical(rd$resultat$numeros_conserves, setdiff(seq_len(nrow(cas[[1L]])), c(att, prop))) &&
      identical(rd$resultat$nombre_lignes_exclues, length(c(att, prop))) &&
      identical(rd$diagnostics$releves$lignes_exclues_par_propagation, length(prop)) &&
      identical(rd$diagnostics$motifs$motif[rd$diagnostics$motifs$nombre > 0L], m)
    if (!ok_refus || !ok_excl) e <- c(e, m)
  }
  if (length(e)) paste("écart :", paste(e, collapse = ", ")) else TRUE
})
verifier("diagnostics des motifs sous les stocks : un code par motif des stocks, nature ligne, unite ou tete, dans l'ordre MOTIFS_LIGNES_STOCKS, MOTIFS_UNITE_STOCKS puis MOTIFS_TETE : 34 lignes (#190 ; valeur écrite à la main)", {
  d <- construire_table(BS, RS, plan_st(exposition = FALSE))$etapes$donnees$diagnostics$motifs
  identical(d$motif, c(tablexp:::MOTIFS_LIGNES_STOCKS, tablexp:::MOTIFS_UNITE_STOCKS, tablexp:::MOTIFS_TETE)) &&
    identical(d$nature, rep(c("ligne", "unite", "tete"), c(21L, 9L, 4L))) && all(d$nombre == 0L) && !any(d$exclu)
})
dn <- function(d, exclusions, roles = RS) construire_table(d, roles, plan_st(exposition = FALSE, exclusions = exclusions))
# #628 (textes d'actuary et de regulatory, B73 ; valeurs écrites à la main) :
# unités ou têtes à plusieurs segments. B_U : segment de C changé entre ses
# deux inventaires (lignes 7 et 8 de 12) ; B_U2 : celui de B (lignes 4 à 6,
# dont l'événement, un décès) ; B_2 : base BT, contrat K2
# dans un autre segment que K1 (tête T1, lignes 1 à 5) et contrat de la tête T4
# changeant de segment (lignes 15 à 17).
AV_628 <- function(x) { a <- x$avertissements[x$avertissements$code == "exclusion_segments_multiples", ]; rownames(a) <- NULL; a }
MSS <- c("unite_segment_incoherent", "tete_segment_incoherent")
B_U <- modif("seg", "b", 8L)
B_U2 <- modif("seg", "a", 5L)
B_2 <- poser(17L, seg = "b", d = poser(4:5, seg = "b"))
RA_S <- list(depart = "en_cours", arrivee = "rachat")
FIN_628 <- list(
  tete = paste("Si le segment est une caractéristique du contrat (produit, réseau) et non de la personne, cette exclusion biaise",
               "les taux : elle écarte de préférence des personnes observées assez longtemps pour avoir plusieurs segments, effet qui",
               "surestime la mortalité ; un effet de composition, de sens inconnu, peut s'y ajouter. Ce biais n'est pas mesuré, ni par",
               "cette étape ni par l'étape importance_exclusions. Voie sans cette exclusion : former avant l'outil un identifiant de",
               "tête par couple tête et segment (documentation, section de l'unité d'observation)."),
  unite = paste("Si le segment a changé pendant l'observation, cette exclusion biaise les taux : elle écarte de préférence des",
                "personnes observées assez longtemps pour changer de segment, effet qui surestime la mortalité ; un effet de composition,",
                "de sens inconnu, peut s'y ajouter. Ce biais n'est pas mesuré, ni par cette étape ni par l'étape importance_exclusions.",
                "Voie sans cette exclusion : renoncer à cette segmentation (documentation, section de l'unité d'observation)."))
ORI_628 <- list(
  tete = paste(" Si le segment est une caractéristique du contrat (produit, réseau) et non de la personne, exclure ces lignes",
               "biaise la table : l'effet de survie surestime la mortalité, et un effet de composition, de sens inconnu, peut s'y",
               "ajouter. Former avant l'outil un identifiant de tête par couple tête et segment et consigner ce recodage dans le",
               "rapport sur le nettoyage des données, établi hors de l'outil, ou renoncer à cette segmentation (documentation,",
               "section de l'unité d'observation)."),
  unite = paste(" Si le segment a changé pendant l'observation, exclure ces lignes biaise la table : l'effet de survie surestime la",
                "mortalité, et un effet de composition, de sens inconnu, peut s'y ajouter. Renoncer à cette segmentation",
                "(documentation, section de l'unité d'observation)."))
verifier("#628 exclusion_segments_multiples, unite_segment_incoherent exclu, décès (texte d'actuary, valeur écrite à la main) : « têtes » sous id_tete seul, « contrats » sous id_contrat, quatre nombres, texte exact", {
  a <- AV_628(dn(B_U, MSS[1L])); b <- AV_628(dn(B_U, MSS[1L], roles = RS_C)); e <- AV_628(dn(B_U2, MSS[1L]))
  t <- function(sujet, k, dk) paste(sprintf("Exclusion de %s à segments différents d'un inventaire à l'autre : %d ligne(s) sur 12, dont %d porte(nt) un décès sur 2.",
                                            sujet, k, dk), FIN_628$unite)
  identical(a$message, t("têtes", 2L, 0L)) && identical(b$message, t("contrats", 2L, 0L)) &&
    identical(e$message, t("têtes", 3L, 1L)) && identical(c(a$nombre, b$nombre, e$nombre), c(2L, 2L, 3L)) &&
    identical(a$etape, "donnees")
})
verifier("#628 deux identifiants, les deux motifs exclus (valeur écrite à la main) : un avertissement par motif, dans l'ordre des avertissements exclusion, chacun sur ses lignes et avec sa voie ; un seul motif présent : un seul avertissement", {
  a <- AV_628(dn(B_2, MSS, roles = RT)); b <- AV_628(dn(poser(4:5, seg = "b"), MSS, roles = RT))
  tt <- paste("Exclusion de têtes à segments différents : 5 ligne(s) sur 17, dont 0 porte(nt) un décès sur 2.", FIN_628$tete)
  tu <- paste("Exclusion de contrats à segments différents d'un inventaire à l'autre : 3 ligne(s) sur 17, dont 0 porte(nt) un décès sur 2.",
              FIN_628$unite)
  identical(a$message, c(tt, tu)) && identical(a$nombre, c(5L, 3L)) && identical(b$message, tt)
})
verifier("#628 refus ligne_invalide (valeur écrite à la main) : orientation du motif unite_segment_incoherent ; les deux motifs présents : les deux orientations se suivent, dans l'ordre des motifs du message ; orientation existante vers id_contrat d'abord ; un seul des deux motifs exclu : l'orientation de l'autre seule", {
  m <- function(...) conditionMessage(rf(dn(...)))
  fin <- function(s, k) paste0("Total : ", k, " ligne(s) distincte(s).", s)
  multiple <- m(rbind(B_U, B_U[1L, ]), character(0))
  endsWith(m(B_U, character(0)), fin(ORI_628$unite, 2L)) &&
    endsWith(m(B_2, character(0), roles = RT), fin(paste0(ORI_628$unite, ORI_628$tete), 8L)) &&
    endsWith(m(B_2, MSS[1L], roles = RT), fin(ORI_628$tete, 5L)) &&
    endsWith(multiple, paste0("Exclure ces lignes écarterait les têtes à plusieurs contrats.", ORI_628$unite)) &&
    !grepl("section de l'unité d'observation", m(rbind(BS, BS[1L, ]), character(0)), fixed = TRUE)
})
verifier("#628 rachat (transition du contrat), unite_segment_incoherent évalué (valeur écrite à la main) : exclu, aucun avertissement exclusion_segments_multiples ; non exclu, refus sans orientation", {
  c_ <- function(ex) construire_table(B_U, RS_C, plan_st(exposition = FALSE, exclusions = ex, transition = RA_S))
  x <- c_(MSS[1L])
  identical(x$etapes$donnees$resultat$lignes_exclues, list(unite_segment_incoherent = 7:8)) && !nrow(AV_628(x)) &&
    endsWith(conditionMessage(rf(c_(character(0)))), "Total : 2 ligne(s) distincte(s).")
})
verifier("#628 voies nommées par les messages (valeur écrite à la main) : tete_segment_incoherent sous deux identifiants, identifiant par couple tête et segment : construction acceptée sans exclusion ; unite_segment_incoherent : le même couple est refusé (sortie_non_renseignee), renoncer à la segmentation est accepté", {
  d <- poser(4:5, seg = "b"); d$tt <- paste(d$tt, d$seg, sep = "|")
  u <- B_U; u$id <- paste(u$id, u$seg, sep = "|")
  r <- rf(dn(u, character(0)))
  s <- construire_table(B_U, RS, plan_st(exposition = FALSE, segmentation = character(0)))
  identical(dn(d, character(0), roles = RT)$etapes$donnees$resultat$nombre_lignes_exclues, 0L) &&
    isTRUE(controle(r, "donnees", "ligne_invalide")) && identical(names(r$details$lignes), "sortie_non_renseignee") &&
    identical(s$etapes$donnees$resultat$nombre_lignes_exclues, 0L) && !nrow(AV_628(s))
})
B_P1 <- modif("t", NA, 1L)
X_P1 <- dn(B_P1, "type_ligne_manquant")
verifier("C16, P1 : inventaire t_1 de A à type_ligne manquant, exclu -> lignes 1 à 3 exclues, A absente des observations ; relevé 1 unité, 2 lignes ; avertissements exclusion puis unites_exclues_par_propagation (texte exact) ; aucune entrée ajoutée par rapport à la base privée de A (valeur écrite à la main)", {
  rd <- X_P1$etapes$donnees
  pr <- dn(BS[-(1:3), ], character(0))$etapes$donnees
  a <- avert_s(X_P1)
  identical(rd$resultat$numeros_conserves, 4:12) && !("A" %in% rd$resultat$observations$unite) &&
    identical(rd$diagnostics$releves$unites_exclues_par_propagation, 1L) &&
    identical(rd$diagnostics$releves$lignes_exclues_par_propagation, 2L) &&
    identical(a$code[1:2], c("exclusion", "unites_exclues_par_propagation")) && identical(a$nombre[1:2], c(1L, 1L)) &&
    identical(a$message[2L], paste("Relevé : 1 unité(s) écartée(s) par propagation d'une exclusion de ligne (2 ligne(s) sans",
                                   "motif, écartée(s) avec la ligne exclue de leur unité, pour ne pas tronquer son histoire).")) &&
    identical(rd$diagnostics$releves$entrees, pr$diagnostics$releves$entrees) &&
    identical(rd$resultat$observations[names(rd$resultat$observations) != "ligne"],
              pr$resultat$observations[names(pr$resultat$observations) != "ligne"])
})
verifier("C16, P2 et P3 : inventaire t_2, puis t_3, de A à type_ligne manquant ; le plan qui ne déclare que type_ligne_manquant n'est pas refusé (ni presence_interrompue, ni sortie_non_renseignee) ; A exclue", {
  ok <- function(l) {
    x <- tryCatch(dn(modif("t", NA, l), "type_ligne_manquant"), refus_tablexp = function(e) NULL)
    !is.null(x) && identical(x$etapes$donnees$resultat$numeros_conserves, 4:12) &&
      all(x$etapes$donnees$diagnostics$motifs$nombre[x$etapes$donnees$diagnostics$motifs$nature == "unite"] == 0L)
  }
  ok(2L) && ok(3L)
})
verifier("C16, P4 : événement de B à cause « Deces », exclu -> pas de sortie_non_renseignee ; lignes 4 à 6 exclues ; relevé 1 unité, 2 lignes", {
  rd <- dn(modif("c", "Deces", 6L), "cause_hors_modalites")$etapes$donnees
  identical(rd$resultat$numeros_conserves, c(1:3, 7:12)) &&
    identical(rd$diagnostics$releves$unites_exclues_par_propagation, 1L) &&
    identical(rd$diagnostics$releves$lignes_exclues_par_propagation, 2L) &&
    identical(rd$diagnostics$motifs$nombre[rd$diagnostics$motifs$motif == "sortie_non_renseignee"], 0L)
})
verifier("C16, P5 : événement de D (unité ES, ligne unique) à cause « Deces », exclu -> ligne 9 seule exclue ; relevé 0, sans avertissement de propagation", {
  x <- dn(modif("c", "Deces", 9L), "cause_hors_modalites")
  rd <- x$etapes$donnees
  identical(rd$resultat$numeros_conserves, c(1:8, 10:12)) &&
    identical(rd$diagnostics$releves$unites_exclues_par_propagation, 0L) &&
    identical(rd$diagnostics$releves$lignes_exclues_par_propagation, 0L) &&
    !("unites_exclues_par_propagation" %in% codes(x))
})
verifier("C16, P6 : id_tete manquant sur l'inventaire t_1 de A, exclu -> ligne 1 seule exclue ; A de classe E ; relevé 0 (limite A1.7.1 encodée, pas un défaut)", {
  rd <- dn(modif("id", NA, 1L), "id_tete_manquant")$etapes$donnees
  o <- rd$resultat$observations
  identical(rd$resultat$numeros_conserves, 2:12) && identical(o$classe[o$unite == "A"], "E") &&
    identical(rd$diagnostics$releves$unites_exclues_par_propagation, 0L)
})
verifier("C16, P7 : t_1 de A à type_ligne manquant (déclaré) et t_2 de A à sexe « X » (non déclaré) -> ligne_invalide qui nomme sexe_hors_modalites seul", {
  d <- modif("t", NA, 1L); d$sx[2L] <- "X"
  r <- rf(dn(d, "type_ligne_manquant"))
  isTRUE(controle(r, "donnees", "ligne_invalide")) && identical(names(r$details$lignes), "sexe_hors_modalites") &&
    identical(r$details$lignes$sexe_hors_modalites, 2L)
})
verifier("C16, P8 : n = lignes conservées + nombre_lignes_exclues ; lignes de propagation = setdiff(1:n, conservées et lignes listées par motif) ; resultat$exclusions compte les lignes qui portent le motif", {
  rd <- X_P1$etapes$donnees$resultat
  identical(nrow(B_P1), length(rd$numeros_conserves) + rd$nombre_lignes_exclues) &&
    identical(setdiff(seq_len(nrow(B_P1)), c(rd$numeros_conserves, unlist(rd$lignes_exclues))), 2:3) &&
    identical(rd$exclusions, data.frame(motif = "type_ligne_manquant", nombre = 1L, stringsAsFactors = FALSE)) &&
    identical(rd$lignes_exclues, list(type_ligne_manquant = 1L))
})
verifier("C16, P9 : une propagation qui vide une date de grille lève inventaire_sans_ligne, variante « toutes exclues »", {
  d <- BS[-(7:8), ]; d$t[1L] <- NA
  r <- rf(dn(d, "type_ligne_manquant"))
  isTRUE(controle(r, "donnees", "inventaire_sans_ligne")) &&
    grepl("2016-12-31 (1 ligne(s) reçue(s) à cette date d'inventaire, toutes exclues)", conditionMessage(r), fixed = TRUE)
})
verifier("C14 étendu : une permutation des lignes d'une base avec propagation donne les mêmes tables, les mêmes relevés et les mêmes lignes exclues (en ensemble) (identité exacte)", {
  perm <- c(12L, 3L, 9L, 1L, 6L, 10L, 2L, 8L, 5L, 11L, 4L, 7L)
  pl <- plan_st(exclusions = "type_ligne_manquant", sup = BRUT3)
  x1 <- construire_table(B_P1, RS, pl); x2 <- construire_table(B_P1[perm, ], RS, pl)
  ex <- function(x) setdiff(seq_len(12L), x$etapes$donnees$resultat$numeros_conserves)
  identical(x1$etapes$exposition$resultat, x2$etapes$exposition$resultat) &&
    identical(x1$etapes$brut$resultat, x2$etapes$brut$resultat) &&
    identical(x1$etapes$donnees$diagnostics$releves, x2$etapes$donnees$diagnostics$releves) &&
    identical(sort(perm[ex(x2)]), ex(x1)) && identical(x1$avertissements, x2$avertissements)
})

# --- relevés (§ 7.5 ; C6 sur la base construite à la main) ------------------------

verifier("relevés des stocks, base BS : entrees_entre_inventaires et evenements_hors_fenetre (donnees), entres_sortis_entre_inventaires (exposition), décomptes et textes selon le mode ; aucun relevé de propagation (valeur écrite à la main)", {
  x1 <- construire_table(BS, RS, plan_st("premier_inventaire"))
  x2 <- construire_table(BS, RS, plan_st("milieu"))
  a1 <- avert_s(x1); a2 <- avert_s(x2)
  identical(a1$code, c("entrees_entre_inventaires", "evenements_hors_fenetre", "entres_sortis_entre_inventaires")) &&
    identical(a1$etape, c("donnees", "donnees", "exposition")) && identical(a1$nombre, c(1L, 1L, 1L)) &&
    identical(a1$message[3L], paste("Relevé : 1 unité(s) entrée(s) et sortie(s) entre deux inventaires, sans ligne",
                                    "d'inventaire : sans fenêtre sous l'hypothèse d'entrée « premier_inventaire », sorties",
                                    "écartées, non comptées (deces : 1, rachat : 0, terme : 0, autre : 0).")) &&
    identical(a2$message[3L], paste("Relevé : 1 unité(s) entrée(s) et sortie(s) entre deux inventaires, sans ligne",
                                    "d'inventaire : fenêtre imputée sous l'hypothèse d'entrée « milieu » (entrée au",
                                    "milieu de l'intervalle des instants compatibles), sorties prises en compte,",
                                    "événement de la transition ou sortie concurrente (deces : 1, rachat : 0, terme : 0,",
                                    "autre : 0).")) &&
    identical(a1$message[1L], paste("Relevé : 1 unité(s) vue(s) pour la première fois à un inventaire postérieur au premier",
                                    "(entrée entre deux inventaires, instant d'entrée inconnu : fixé par l'hypothèse",
                                    "d'entrée de l'étape exposition).")) &&
    identical(a1$message[2L], paste("Relevé : 1 unité(s) sans ligne d'inventaire dont l'événement est daté au plus tard du",
                                    "premier inventaire ou après le dernier (hors de la période d'observation, sans",
                                    "exposition ni événement compté).")) &&
    identical(x1$etapes$donnees$diagnostics$releves[c("unites_exclues_par_propagation", "lignes_exclues_par_propagation")],
              list(unites_exclues_par_propagation = 0L, lignes_exclues_par_propagation = 0L))
})
verifier("intervalle_inventaires_long : sous « milieu » seulement, un intervalle de plus de 366 jours (grille de deux dates sur deux ans) ; texte exact", {
  g2 <- G3[c(1L, 3L)]
  d <- BS[!(BS$di %in% G3[2L]) | is.na(BS$di), ]
  d <- d[d$id %in% c("A", "D", "E"), ]
  x2 <- construire_table(d, RS, plan_st("milieu", inventaires = g2))
  x1 <- construire_table(d, RS, plan_st("premier_inventaire", inventaires = g2))
  a <- avert_s(x2)
  identical(a$nombre[a$code == "intervalle_inventaires_long"], 1L) && !("intervalle_inventaires_long" %in% codes(x1)) &&
    identical(a$message[a$code == "intervalle_inventaires_long"],
              paste("Relevé : 1 intervalle(s) entre inventaires de plus de 366 jours sous l'hypothèse d'entrée « milieu »",
                    "(l'écart à l'instant d'entrée inconnu, borné par la moitié de l'intervalle, croît avec sa longueur)."))
})

# --- fenêtres (§ 5 ; C8) et hypothèses (§ 6), fiche (§ 10 ; C9, C10) ------------

verifier("C8 : milieu, t_1 = 2014-12-31, t_2 = 2015-12-31 -> début imputé 2015-07-02 pour l'unité C (vue à t_2) ; premier_inventaire -> 2015-12-31 ; exposition imputée (jours de [â, t_f) et de [â, s)) : 182 + 76 (valeur écrite à la main)", {
  x2 <- construire_table(BS, RS, plan_st("milieu", segmentation = "sexe"))
  x1 <- construire_table(BS, RS, plan_st("premier_inventaire", segmentation = "sexe"))
  e2 <- x2$etapes$exposition$resultat$exposition; e1 <- x1$etapes$exposition$resultat$exposition
  # C, né le 1970-01-01, homme : âge 45 du 2015-07-02 (ou du 2015-12-31) au 2016-01-01.
  identical(e2$exposition_jours[e2$sexe == "H" & e2$age == 45L], 183) &&
    identical(e1$exposition_jours[e1$sexe == "H" & e1$age == 45L], 1) &&
    identical(x2$etapes$exposition$diagnostics$exposition_imputee_jours, 258) &&
    identical(x1$etapes$exposition$diagnostics$exposition_imputee_jours, 0) &&
    identical(x1$etapes$exposition$diagnostics$unites_sans_fenetre, 2L) &&
    identical(x2$etapes$exposition$diagnostics$unites_sans_fenetre, 1L)
})
verifier("C8 : unité ES de sortie s = t_1 + 1 sous « milieu » -> début imputé s, fenêtre vide, décès compté, avertissement evenement_sans_exposition", {
  k <- data.frame(id = "K", t = "evenement", di = NA_D, sx = "H", seg = "a", n = D("1900-06-01"), an = 1900L,
                  s = D("2015-01-01"), c = "deces", stringsAsFactors = FALSE)
  x <- construire_table(rbind(BS, k), RS, plan_st("milieu", segmentation = "sexe"))
  e <- x$etapes$exposition$resultat$exposition
  j <- e$sexe == "H" & e$age == 114L
  identical(e$exposition_jours[j], 0) && identical(e$evenements[j], 1L) && "evenement_sans_exposition" %in% codes(x, "exposition")
})
# Ligne d'une unité ajoutée à une base de test (segment « a »).
lig <- function(id, t, di, sx, n, s = NA_D, c = NA_character_)
  data.frame(id = id, t = t, di = di, sx = sx, seg = "a", n = D(n), an = as.integer(substr(n, 1L, 4L)), s = s, c = c,
             stringsAsFactors = FALSE)
verifier("fenetres_vides (diagnostic de l'étape exposition, sans avertissement ; reprise de (4b), C-5) : P0 sortie le jour D et ES de sortie t_1 + 1 sous « milieu » -> 2 ; sous « premier_inventaire » (ES écartée) -> 1 ; base BS -> 0 (valeur écrite à la main)", {
  z <- rbind(lig("P", "inventaire", G3[1L], "H", "1950-01-01"), lig("P", "evenement", NA_D, "H", "1950-01-01", PER$debut, "rachat"),
             lig("Q", "evenement", NA_D, "F", "1960-01-01", G3[1L] + 1, "deces"))
  b <- rbind(BS, z)
  x2 <- construire_table(b, RS, plan_st("milieu"))
  x1 <- construire_table(b, RS, plan_st("premier_inventaire"))
  identical(x2$etapes$exposition$diagnostics$fenetres_vides, 2L) &&
    identical(x1$etapes$exposition$diagnostics$fenetres_vides, 1L) &&
    identical(construire_table(BS, RS, plan_st("milieu"))$etapes$exposition$diagnostics$fenetres_vides, 0L) &&
    !any(grepl("fenetres_vides", c(codes(x1), codes(x2))))
})
verifier("hypothèses de la recette (§ 6 et A1.6) : neuf lignes, codes dans l'ordre, colonnes code, enonce, nature, statut ; énoncé de l'hypothèse d'entrée selon le mode ; inscrites dans les paramètres de l'étape exposition et dans la fiche (valeur écrite à la main)", {
  x1 <- construire_table(BS, RS, plan_st("premier_inventaire"))
  x2 <- construire_table(BS, RS, plan_st("milieu"))
  h1 <- x1$fiche$hypotheses_recette; h2 <- x2$fiche$hypotheses_recette
  identical(names(h1), c("code", "enonce", "nature", "statut")) &&
    identical(h1$code, c("instant_inventaire", "grille_periode", "inventaires_exhaustifs", "evenements_exhaustifs",
                         "presence_continue", "entree_entre_inventaires", "entres_sortis", "fin_au_dernier_inventaire",
                         "exclusion_par_unite")) &&
    identical(h1$nature, c("convention", "convention", "hypothèse de données", "hypothèse de données",
                           "hypothèse de données", "hypothèse de modèle", "conséquence du mode",
                           "exact sous hypothèses", "convention")) &&
    grepl("« premier_inventaire »", h1$enonce[6L], fixed = TRUE) && grepl("« milieu »", h2$enonce[6L], fixed = TRUE) &&
    identical(h1$statut[9L], "convention ; relevé unites_exclues_par_propagation") &&
    identical(x2$etapes$exposition$parametres$hypotheses_recette, h2) &&
    identical(x2$etapes$exposition$parametres$entree_entre_inventaires, "milieu") &&
    identical(h1[-c(6L, 7L), ], h2[-c(6L, 7L), ]) &&
    identical(h1$statut[5L], paste("hypothèse de données, non vérifiable : une remise en vigueur visible est relevée par les",
                                   "motifs presence_apres_evenement et presence_interrompue (refus par défaut) ; une remise",
                                   "en vigueur entre deux inventaires ne laisse aucune trace")) &&
    identical(h1$enonce[6L], paste("entree_entre_inventaires = « premier_inventaire » : une unité vue pour la première fois à",
                                   "l'inventaire t_f (f >= 2) entre à t_f (troncature à gauche) ; une unité présente à t_1",
                                   "entre à t_1")) &&
    identical(h1$statut[6L], paste("hypothèse de modèle : troncature à gauche non informative à t_f, la même que la",
                                   "troncature au début de la période sous la recette des lignes ; exposition exacte, en",
                                   "jours entiers, pour ce schéma d'observation ; contrôle : constat de simulation")) &&
    identical(h2$statut[6L], paste("approximation de modélisation : écart à l'instant d'entrée inconnu au plus égal à la",
                                   "partie entière de L / 2 jours par unité (L : longueur de l'intervalle des instants",
                                   "compatibles ; majoration certaine, atteinte pour une unité vue pour la première fois",
                                   "à un inventaire) ; contrôle : constat de simulation (effet moyen sur les taux)")) &&
    identical(h2$enonce[7L], paste("unités entrées et sorties entre deux inventaires (sans ligne d'inventaire) : fenêtre",
                                   "imputée sous l'hypothèse « milieu », sorties prises en compte (événement de la",
                                   "transition ou sortie concurrente)"))
})
verifier("C10 : fiche sous les stocks : recette, convention native dernier_anniversaire, unité tete, grille et hypothèse d'entrée dans le plan ; hypotheses_recette absent sous les lignes", {
  x <- construire_table(BS, RS, plan_st("milieu"))
  xl <- construire_table(BL, RL, plan_s(etapes = list(donnees = list(exclusions = character(0)),
                                                      exposition = list(convention = "plus_fine", par_annee = FALSE))))
  f <- x$fiche
  identical(f$recette, "stocks_successifs") && identical(f$convention$native, "dernier_anniversaire") &&
    identical(f$convention$retenue, "dernier_anniversaire") && identical(f$unite_observation, "tete") &&
    identical(f$plan$inventaires, G3 + 0) && identical(f$plan$etapes$exposition$entree_entre_inventaires, "milieu") &&
    !("hypotheses_recette" %in% names(xl$fiche))
})
verifier("C9 : rejouer_fiche() sur une construction en stocks (deux modes, Kaplan-Meier compris) : bilan sans écart", {
  ok <- function(mode) {
    x <- construire_table(BS, RS, plan_st(mode, sup = BRUT3))
    sx <- function(y) { y$execution <- NULL; y }
    r <- rejouer_fiche(BS, lire_fiche(ecrire_fiche(x$fiche)))
    identical(sx(r$construction), sx(x)) && all(r$bilan$verdict[1:8] == "conforme") &&
      all(r$bilan$verdict[10:14] == "identique")
  }
  ok("premier_inventaire") && ok("milieu")
})
verifier("convention forcée age_atteint_annee admise sous les stocks (forçage vers une convention plus grossière, avertissement convention_forcee) ; par_annee admis", {
  x <- construire_table(BS, RS, plan_st("milieu", convention = "age_atteint_annee", par_annee = TRUE,
                                        sup = list(brut = list(estimateurs = "poisson", niveau = 0.95))))
  isTRUE(x$fiche$convention$forcee) && "convention_forcee" %in% codes(x, "exposition") &&
    "annee" %in% names(x$etapes$exposition$resultat$exposition)
})

# --- C16-oracle : base privée des unités exclues (base construite à la main) -----

# Base BO : BS augmentée de cinq unités (G : P0 en cours ; H : vue à t_3 ; I : P0,
# décès entre t_2 et t_3 ; J : vue à t_2, en cours ; K : ES, rachat entre t_2
# et t_3). Défauts injectés sur U = {A, B, G, I} : inventaire initial (A),
# intermédiaire (B), terminal (G), événement (I) ; aucune date de grille
# vidée (t_1 : F ; t_2 : C, J ; t_3 : C, H, J).
BO <- rbind(BS,
            lig("G", "inventaire", G3, "F", "1948-04-04"),
            lig("H", "inventaire", G3[3L], "H", "1975-11-30"),
            lig("I", "inventaire", G3[1:2], "H", "1940-08-08"), lig("I", "evenement", NA_D, "H", "1940-08-08", D("2016-09-09"), "deces"),
            lig("J", "inventaire", G3[2:3], "F", "1965-02-28"),
            lig("K", "evenement", NA_D, "F", "1958-12-12", D("2016-04-04"), "rachat"))
BO_D <- BO
BO_D$t[BO_D$id == "A" & BO_D$di %in% G3[1L]] <- NA                                     # inventaire initial
BO_D$sx[which(BO_D$id == "B" & BO_D$di %in% G3[2L])] <- "X"                              # intermédiaire
BO_D$di[which(BO_D$id == "G" & BO_D$di %in% G3[3L])] <- D("2016-06-30")                  # terminal (hors grille)
BO_D$c[BO_D$id == "I" & BO_D$t %in% "evenement"] <- "Deces"                                # événement
EXC_O <- c("type_ligne_manquant", "sexe_hors_modalites", "inventaire_hors_grille", "cause_hors_modalites")
PRIVEE <- BO[!(BO$id %in% c("A", "B", "G", "I")), ]
verifier("C16-oracle : défauts de ligne injectés sur U = {A, B, G, I} et exclus -> tables d'exposition et de brut identical() à celles de la base privée des lignes de U, sans exclusion ; deux modes, deux conventions, par_annee TRUE et FALSE ; relevé 4 unités (identité exacte)", {
  e <- character(0)
  for (mode in c("premier_inventaire", "milieu")) for (cv in c("plus_fine", "age_atteint_annee")) for (pa in c(FALSE, TRUE)) {
    sup <- list(brut = list(estimateurs = if (pa) "poisson" else c("poisson", "binomial", "kaplan_meier"), niveau = 0.95))
    xa <- construire_table(BO_D, RS, plan_st(mode, EXC_O, sup, convention = cv, par_annee = pa))
    xb <- construire_table(PRIVEE, RS, plan_st(mode, character(0), sup, convention = cv, par_annee = pa))
    if (!identical(xa$etapes$exposition$resultat, xb$etapes$exposition$resultat) ||
        !identical(xa$etapes$brut$resultat, xb$etapes$brut$resultat) ||
        !identical(xa$etapes$donnees$diagnostics$releves$unites_exclues_par_propagation, 4L))
      e <- c(e, paste(mode, cv, pa))
  }
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else TRUE
})

# --- oracle C1 (lignes reconstituées dans le test), C3, C6 : jeux simulés ---------

# Projection en stocks d'un jeu simulé en lignes (dans le test, indépendante du
# moteur ; § 11) : une ligne d'inventaire par (unité, t_i) avec e <= t_i < s
# (s = +Inf en cours), une ligne d'événement par sortie finie t_1 < s <= t_M.
PER_C1 <- list(debut = D("2015-01-01"), fin = D("2017-12-31"))
G_C1 <- D(c("2014-12-31", "2015-12-31", "2016-12-31", "2017-12-31"))
LOI_C1 <- local({
  gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  list(deces = list(table = gm, facteurs = c(H = 1, F = 0.6)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
})
PF_C1 <- list(mode = "uniforme", n = 3000, proportion_hommes = 0.5, age_min = 30, age_max = 80, origine = D("2010-01-01"))
projeter <- function(j, g) {
  e <- as.numeric(j$date_entree); s <- as.numeric(j$date_sortie); s[j$cause_sortie == "en_cours"] <- Inf
  gi <- as.numeric(g); M <- length(gi)
  inv <- do.call(rbind, lapply(seq_len(M), function(k) {
    i <- which(e <= gi[k] & gi[k] < s)
    data.frame(id = j$id_tete[i], t = "inventaire", di = g[k], sx = j$sexe[i], n = j$date_naissance[i], s = NA_D,
               c = NA_character_, stringsAsFactors = FALSE)
  }))
  i <- which(is.finite(s) & s > gi[1L] & s <= gi[M])
  evt <- data.frame(id = j$id_tete[i], t = "evenement", di = NA_D, sx = j$sexe[i], n = j$date_naissance[i],
                    s = j$date_sortie[i], c = j$cause_sortie[i], stringsAsFactors = FALSE)
  d <- rbind(inv, evt)
  d[order(d$id, d$t == "evenement", d$di, method = "radix"), , drop = FALSE]
}
RS_C1 <- c(id_tete = "id", sexe = "sx", date_naissance = "n", type_ligne = "t", date_inventaire = "di",
           date_sortie = "s", cause_sortie = "c")
RL_C1 <- c(id_tete = "id", sexe = "sx", date_naissance = "n", date_entree = "e", date_sortie = "s", cause_sortie = "c")
# Reconstitution des lignes depuis la forme stocks (dans le test, ADR 0014,
# option (I) écartée pour le moteur) : entrée = â selon le mode (§ 5), unités
# ES écartées (premier_inventaire) ou gardées (milieu), unités HF écartées,
# unités présentes au dernier inventaire en cours ; lignes rangées par
# identifiant (ordre des unités de la recette).
reconstituer <- function(st, g, mode) {
  gi <- as.numeric(g); M <- length(gi)
  ids <- unique(st$id); ids <- ids[order(ids, method = "radix")]
  res <- lapply(ids, function(u) {
    l <- st[st$id == u, ]
    di <- sort(as.numeric(l$di[l$t == "inventaire"]))
    ev <- l[l$t == "evenement", ]
    s <- if (nrow(ev)) as.numeric(ev$s) else NA_real_
    if (length(di)) {
      f <- match(di[1L], gi)
      a <- if (f == 1L) gi[1L] else if (mode == "milieu") gi[f - 1L] + ceiling((gi[f] - gi[f - 1L]) / 2) else gi[f]
    } else {
      if (!(s > gi[1L] && s <= gi[M]) || mode != "milieu") return(NULL)
      ii <- max(which(gi < s)); a <- gi[ii] + ceiling((s - gi[ii]) / 2)
    }
    data.frame(id = u, sx = l$sx[1L], n = l$n[1L], e = structure(a, class = "Date"),
               s = if (nrow(ev)) ev$s else NA_D, c = if (nrow(ev)) ev$c else "en_cours", stringsAsFactors = FALSE)
  })
  do.call(rbind, res)
}
plan_c1 <- function(roles_stocks, mode, cv, pa, inventaires) {
  sup <- list(brut = list(estimateurs = if (pa) "poisson" else c("poisson", "binomial", "kaplan_meier"), niveau = 0.95))
  p <- list(transition = VD, periode = PER_C1, delai_declaration = 0,
            validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)))
  if (roles_stocks) p$inventaires <- inventaires
  ex <- list(convention = cv, par_annee = pa)
  if (roles_stocks) ex$entree_entre_inventaires <- mode
  c(p, list(segmentation = "sexe", etapes = c(list(donnees = list(exclusions = character(0)), exposition = ex), sup)))
}
JEUX_C1 <- lapply(c(180L, 181L), function(gr) simuler_portefeuille(LOI_C1, PF_C1, PER_C1, gr))
ST_C1 <- lapply(JEUX_C1, projeter, g = G_C1)
verifier("oracle C1 : tables d'exposition et de brut d'une construction en stocks identical() à celles d'une construction en lignes reconstituées dans le test (deux jeux simulés, graines 180L et 181L ; deux modes ; deux conventions ; par_annee TRUE et FALSE)", {
  e <- character(0)
  for (k in seq_along(ST_C1)) for (mode in c("premier_inventaire", "milieu"))
    for (cv in c("plus_fine", "age_atteint_annee")) for (pa in c(FALSE, TRUE)) {
      xs <- construire_table(ST_C1[[k]], RS_C1, plan_c1(TRUE, mode, cv, pa, G_C1))
      xl <- construire_table(reconstituer(ST_C1[[k]], G_C1, mode), RL_C1, plan_c1(FALSE, mode, cv, pa, G_C1))
      if (!identical(xs$etapes$exposition$resultat, xl$etapes$exposition$resultat) ||
          !identical(xs$etapes$brut$resultat, xl$etapes$brut$resultat))
        e <- c(e, paste(k, mode, cv, pa))
    }
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else TRUE
})
verifier("C3 : sous premier_inventaire, dans chaque cellule, E^c et D de la construction en stocks au plus ceux de la construction en lignes du jeu propre (inégalité exacte, cellules appariées par clé)", {
  ok <- vapply(seq_along(JEUX_C1), function(k) {
    xs <- construire_table(ST_C1[[k]], RS_C1, plan_c1(TRUE, "premier_inventaire", "plus_fine", FALSE, G_C1))
    xl <- construire_table(transform(JEUX_C1[[k]], id = id_tete, sx = sexe, n = date_naissance, e = date_entree,
                                     s = date_sortie, c = cause_sortie), RL_C1,
                           plan_c1(FALSE, "premier_inventaire", "plus_fine", FALSE, G_C1))
    ts <- xs$etapes$exposition$resultat$exposition; tl <- xl$etapes$exposition$resultat$exposition
    k_l <- match(paste(ts$sexe, ts$age), paste(tl$sexe, tl$age))
    !anyNA(k_l) && all(ts$exposition_centrale <= tl$exposition_centrale[k_l]) && all(ts$evenements <= tl$evenements[k_l]) &&
      sum(ts$exposition_centrale) < sum(tl$exposition_centrale)
  }, NA)
  all(ok)
})
verifier("C6 : relevés de la recette sur la forme stocks propre égaux aux décomptes tirés du jeu en lignes (P0, E, ES par cause, présents au dernier inventaire) ; propagation 0 unité et 0 ligne, sans avertissement (valeur calculée dans le test, indépendamment du moteur)", {
  ok <- vapply(seq_along(JEUX_C1), function(k) {
    j <- JEUX_C1[[k]]; gi <- as.numeric(G_C1); M <- length(gi)
    e <- as.numeric(j$date_entree); s <- as.numeric(j$date_sortie); s[j$cause_sortie == "en_cours"] <- Inf
    present <- sapply(gi, function(t) e <= t & t < s)
    p0 <- present[, 1L]; vu <- rowSums(present) > 0
    es <- !vu & is.finite(s) & s > gi[1L] & s <= gi[M]
    x <- construire_table(ST_C1[[k]], RS_C1, plan_c1(TRUE, "milieu", "plus_fine", FALSE, G_C1))
    r <- x$etapes$donnees$diagnostics$releves
    causes <- c("deces", "rachat", "terme", "autre")
    identical(r$p0, sum(p0)) && identical(r$entrees, sum(vu & !p0)) && identical(r$entres_sortis, sum(es)) &&
      identical(unname(r$entres_sortis_par_cause), vapply(causes, function(cz) sum(es & j$cause_sortie == cz), integer(1L),
                                                          USE.NAMES = FALSE)) &&
      identical(r$inventaires$presents[M], sum(present[, M])) && identical(r$inventaires$presents, as.integer(colSums(present))) &&
      identical(r$unites_exclues_par_propagation, 0L) && identical(r$lignes_exclues_par_propagation, 0L) &&
      !("unites_exclues_par_propagation" %in% codes(x)) && r$entres_sortis > 0L && r$entrees > 0L
  }, NA)
  all(ok)
})

# =============================================================================
# Commit (4c) : forme « stocks successifs » du simulateur ; compléments de
# couverture (visa d'actuary de (4b)).
# =============================================================================

# --- forme « stocks successifs » du simulateur (§ 11 ; C11) ---------------------

FORME_C1 <- list(nom = "stocks_successifs", inventaires = G_C1)
RS_C1_SIM <- c(id_tete = "id_tete", type_ligne = "type_ligne", date_inventaire = "date_inventaire", sexe = "sexe",
               date_naissance = "date_naissance", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
sim_st <- function(forme = FORME_C1, graine = 180L, portefeuille = PF_C1, periode = PER_C1, defauts = NULL)
  simuler_portefeuille(LOI_C1, portefeuille, periode, graine, defauts = defauts, forme = forme)
SIM_C1 <- lapply(c(180L, 181L), function(gr) sim_st(graine = gr))
COLS_SIM <- c("id_contrat", "id_tete", "type_ligne", "date_inventaire", "sexe", "date_naissance", "date_sortie",
              "cause_sortie")
verifier("C11 (identité exacte) : deux appels en forme stocks identical() ; attribut simulation = celui du jeu propre (forme lignes, même graine) plus le champ forme en fin (nom, grille en Date à stockage double, décomptes)", {
  s0 <- attr(JEUX_C1[[1L]], "simulation"); s1 <- attr(SIM_C1[[1L]], "simulation")
  gi <- structure(as.integer(unclass(G_C1)), class = "Date")
  identical(sim_st(), SIM_C1[[1L]]) &&
    identical(names(s1), c(names(s0), "forme")) && identical(s1[names(s0)], s0) &&
    identical(names(s1$forme), c("nom", "inventaires", "decomptes")) && identical(s1$forme$nom, "stocks_successifs") &&
    identical(s1$forme$inventaires, G_C1 + 0) &&
    identical(sim_st(list(nom = "stocks_successifs", inventaires = gi)), SIM_C1[[1L]])
})
verifier("C11 : colonnes, types et ordre de la spécification, § 11 (id_contrat, id_tete égaux ; type_ligne ; dates manquantes en NA de classe Date à stockage double, causes manquantes en NA caractère ; ordre par id_contrat puis date de ligne ; lignes numérotées 1..n)", {
  st <- SIM_C1[[1L]]
  inv <- st$type_ligne == "inventaire"
  date_ligne <- ifelse(inv, as.numeric(st$date_inventaire), as.numeric(st$date_sortie))
  identical(names(st), COLS_SIM) && is.integer(st$id_contrat) && identical(st$id_contrat, st$id_tete) &&
    is.character(st$type_ligne) && all(st$type_ligne %in% c("inventaire", "evenement")) &&
    identical(class(st$date_inventaire), "Date") && is.double(unclass(st$date_inventaire)) &&
    identical(class(st$date_sortie), "Date") && is.double(unclass(st$date_sortie)) &&
    identical(class(st$date_naissance), "Date") && is.character(st$sexe) && is.character(st$cause_sortie) &&
    all(is.na(st$date_sortie[inv])) && all(is.na(st$cause_sortie[inv])) && !anyNA(st$date_inventaire[inv]) &&
    all(is.na(st$date_inventaire[!inv])) && !anyNA(st$date_sortie[!inv]) && !anyNA(st$cause_sortie[!inv]) &&
    identical(order(st$id_contrat, date_ligne, method = "radix"), seq_len(nrow(st))) &&
    identical(attr(st, "row.names"), seq_len(nrow(st)))
})
verifier("C11 (identité exacte) : forme stocks du simulateur identical() à la projection du jeu propre écrite dans le test (projeter(), comparaisons de dates e <= t_i < s et t_1 < s <= t_M), deux graines", {
  ok <- vapply(seq_along(SIM_C1), function(k) {
    st <- SIM_C1[[k]]
    a <- data.frame(id = st$id_tete, t = st$type_ligne, di = st$date_inventaire, sx = st$sexe, n = st$date_naissance,
                    s = st$date_sortie, c = st$cause_sortie, stringsAsFactors = FALSE)
    b <- ST_C1[[k]]; rownames(b) <- NULL
    identical(a, b)
  }, NA)
  all(ok)
})
verifier("C11 : décomptes de l'attribut simulation (lignes de chaque type, P0, E, ES par cause, présents au dernier inventaire) égaux à ceux recomptés dans le test sur le jeu propre (valeur calculée dans le test) ; aucune unité HF écrite (sortie au plus tard t_1 : non écrite)", {
  ok <- vapply(seq_along(SIM_C1), function(k) {
    j <- JEUX_C1[[k]]; st <- SIM_C1[[k]]; dc <- attr(st, "simulation")$forme$decomptes
    gi <- as.numeric(G_C1); M <- length(gi)
    e <- as.numeric(j$date_entree); s <- as.numeric(j$date_sortie); s[is.na(s)] <- Inf
    present <- sapply(gi, function(t) e <= t & t < s)
    vu <- rowSums(present) > 0
    es <- !vu & is.finite(s) & s > gi[1L] & s <= gi[M]
    ecrits <- unique(st$id_contrat)
    identical(names(dc), c("lignes", "p0", "entrees", "entres_sortis", "presents_dernier")) &&
      identical(dc$lignes, c(inventaire = sum(present), evenement = sum(st$type_ligne == "evenement"))) &&
      identical(dc$p0, sum(present[, 1L])) && identical(dc$entrees, sum(vu & !present[, 1L])) &&
      identical(dc$entres_sortis, c(deces = sum(es & j$cause_sortie == "deces"), rachat = sum(es & j$cause_sortie == "rachat"))) &&
      identical(dc$presents_dernier, sum(present[, M])) &&
      identical(sort(ecrits), j$id_contrat[vu | (is.finite(s) & s > gi[1L])]) && sum(es) > 0L
  }, NA)
  all(ok)
})
verifier("C11 : instant d'une date d'inventaire dans la forme du simulateur (§ 2.1) : unités entrées le jour t_2 présentes à t_2 si en vigueur ce soir-là, aucune présente à t_1 (mode age_exact, date_entree = t_2) ; la sortie le jour t_i est couverte par le test direct de projeter_stocks()", {
  pf <- list(mode = "age_exact", n = 400, proportion_hommes = 0.5, age = 60, date_entree = G_C1[2L])
  st <- sim_st(portefeuille = pf, graine = 183L)
  j <- simuler_portefeuille(LOI_C1, pf, PER_C1, 183L)
  inv <- st[st$type_ligne == "inventaire", ]
  # Toute unité entrée le 2015-12-31 et en vigueur ce soir-là est présente à
  # t_2 ; aucune n'est présente à t_1.
  vig <- j$id_contrat[is.na(j$date_sortie) | j$date_sortie > G_C1[2L]]
  length(vig) > 0L && identical(sort(inv$id_contrat[inv$date_inventaire == G_C1[2L]]), vig) &&
    !any(inv$date_inventaire == G_C1[1L])
})
# Jeu propre écrit à la main, grille G_C1 (t_1 = 2014-12-31 ... t_4 =
# 2017-12-31) : 1, sortie le jour t_1 (aucune ligne) ; 2, sortie le jour t_M
# (inventaires t_1 à t_3, puis l'événement) ; 3, sortie le jour t_2
# (inventaire t_1, puis l'événement) ; 4, entrée le jour t_2, en cours
# (inventaires t_2 à t_4) ; 5, entrée et sortie entre t_2 et t_3 (événement
# seul) ; 6, entrée entre t_1 et t_2, en cours (inventaires t_2 à t_4).
verifier("projeter_stocks() en appel direct (valeurs écrites à la main) : s = t_1 sans ligne, s = t_i intermédiaire, s = t_M, e = t_i présent à t_i, entrée-sortie entre deux inventaires (événement seul), unité en cours ; lignes, ordre et décomptes", {
  j <- data.frame(id_contrat = 1:6, id_tete = 1:6, sexe = "H", date_naissance = D("1960-01-01"),
                  date_entree = D(c("2010-01-01", "2010-01-01", "2010-01-01", "2015-12-31", "2016-01-01", "2015-03-03")),
                  date_sortie = D(c("2014-12-31", "2017-12-31", "2015-12-31", NA, "2016-06-01", NA)),
                  cause_sortie = c("deces", "rachat", "deces", "en_cours", "deces", "en_cours"), stringsAsFactors = FALSE)
  r <- tablexp:::projeter_stocks(j, G_C1, FALSE)
  l <- r$lignes
  identical(l$id_contrat, c(2L, 2L, 2L, 2L, 3L, 3L, 4L, 4L, 4L, 5L, 6L, 6L, 6L)) &&
    identical(l$type_ligne, c("inventaire", "inventaire", "inventaire", "evenement", "inventaire", "evenement",
                              "inventaire", "inventaire", "inventaire", "evenement", "inventaire", "inventaire", "inventaire")) &&
    identical(l$date_inventaire, D(c("2014-12-31", "2015-12-31", "2016-12-31", NA, "2014-12-31", NA,
                                     "2015-12-31", "2016-12-31", "2017-12-31", NA, "2015-12-31", "2016-12-31", "2017-12-31"))) &&
    identical(l$date_sortie, D(c(NA, NA, NA, "2017-12-31", NA, "2015-12-31", NA, NA, NA, "2016-06-01", NA, NA, NA))) &&
    identical(l$cause_sortie, c(NA, NA, NA, "rachat", NA, "deces", NA, NA, NA, "deces", NA, NA, NA)) &&
    identical(r$decomptes, list(lignes = c(inventaire = 10L, evenement = 3L), p0 = 2L, entrees = 2L,
                                entres_sortis = c(deces = 1L, rachat = 0L), presents_dernier = 2L))
})
verifier("C11 (refus écrits à la main) : unite_observation sous un mode multi-contrats (champ des agrégats, #190), grille non alignée (premier, dernier), grille mal formée (classe, une date, NA, non croissante, non entière, attribut), champ manquant ou inconnu -> forme_invalide, module simulation, avant tout tirage (aucun appel de sous_graine())", {
  pf_multi <- c(PF_C1, list(loi_contrats = c(0.5, 0.5))); pf_multi$mode <- "uniforme_multi"
  fg <- function(g) list(nom = "stocks_successifs", inventaires = g)
  ns <- asNamespace("tablexp"); cpt <- new.env(); cpt$n <- 0L
  suppressMessages(trace("sous_graine", tracer = bquote(assign("n", get("n", envir = .(cpt)) + 1L, envir = .(cpt))),
                         where = ns, print = FALSE))
  cas <- tryCatch(list(
    multi = rf(sim_st(c(FORME_C1, list(unite_observation = "tete")), portefeuille = pf_multi)),
    premier = rf(sim_st(fg(G_C1[-1L]))),
    dernier = rf(sim_st(fg(G_C1[-4L]))),
    classe = rf(sim_st(fg(as.numeric(G_C1)))),
    posixct = rf(sim_st(fg(as.POSIXct(G_C1)))),
    une_date = rf(sim_st(fg(G_C1[1L]))),
    na = rf(sim_st(fg(c(G_C1[1:2], NA, G_C1[4L])))),
    croissance = rf(sim_st(fg(G_C1[c(1L, 3L, 2L, 4L)]))),
    entiere = rf(sim_st(fg(structure(c(unclass(G_C1)[1:2], unclass(G_C1)[3L] + 0.5, unclass(G_C1)[4L]), class = "Date")))),
    attribut = rf(sim_st(fg(structure(G_C1, names = letters[1:4])))),
    champ_manquant = rf(sim_st(list(nom = "stocks_successifs"))),
    champ_inconnu = rf(sim_st(c(FORME_C1, list(par_annee = FALSE))))),
    finally = suppressMessages(untrace("sous_graine", where = ns)))
  ko <- names(cas)[!vapply(cas, function(r) isTRUE(controle(r, "simulation", "forme_invalide")), NA)]
  msg <- function(k) conditionMessage(cas[[k]])
  if (!identical(cpt$n, 0L)) sprintf("%d appel(s) de sous_graine() pendant les refus", cpt$n)
  else if (length(ko)) paste("sans le refus attendu :", paste(ko, collapse = ", "))
  else if (!grepl("unite_observation", msg("multi"), fixed = TRUE) ||
           !identical(msg("premier"), paste("Forme du jeu simulé : inventaires : grille non alignée sur la période (premier",
                                            "inventaire 2015-12-31, dernier 2017-12-31) ; la première date doit être la veille",
                                            "du début (2014-12-31) et la dernière la fin de la période (2017-12-31), le simulateur",
                                            "n'ayant pas de délai de déclaration.")) ||
           !identical(cas$dernier$details$attendu, D(c("2014-12-31", "2017-12-31"))) ||
           !grepl("strictement croissantes", msg("croissance"), fixed = TRUE)) "message ou details sans la raison nommée"
  else TRUE
})

# --- fenêtres sur une grille irrégulière, délai de 31 jours (valeurs écrites à la main)

# Grille 2014-12-31, 2015-12-31, 2016-12-31, 2018-11-30 (intervalles de 365,
# 366 et 699 jours) ; période 2015-01-01 à 2018-12-31, délai 31 jours : fin
# effective 2018-11-30 = t_4, D = 2015-01-01, B = 2018-12-01. Unités :
#   P0a : t_1 à t_4, en cours ; P0b : t_1, t_2, décès 2016-03-15 ;
#   P0c : t_1 à t_4, décès 2018-12-10 (après t_M : fin C, non compté) ;
#   P0d : t_1, décès 2015-01-01 (sortie le jour D : fenêtre vide, compté) ;
#   E1 : t_2 à t_4, en cours ; E2 : t_3, décès 2017-05-05 ; E3 : t_4 ;
#   ES1 : décès 2016-01-01 = t_2 + 1 ; ES2 : rachat 2017-02-10 ;
#   ES3 : décès 2015-06-01 ; ES4 : rachat 2018-11-30 = t_M ;
#   HF1 : décès 2014-12-31 = t_1 ; HF2 : décès 2018-12-05 > t_M.
G_IR <- D(c("2014-12-31", "2015-12-31", "2016-12-31", "2018-11-30"))
PER_IR <- list(debut = D("2015-01-01"), fin = D("2018-12-31"))
inv_ir <- function(id, k, n) data.frame(id = id, t = "inventaire", di = G_IR[k], sx = "H", n = D(n), s = NA_D,
                                        c = NA_character_, stringsAsFactors = FALSE)
evt_ir <- function(id, s, c, n) data.frame(id = id, t = "evenement", di = NA_D, sx = "H", n = D(n), s = D(s), c = c,
                                           stringsAsFactors = FALSE)
B_IR <- rbind(inv_ir("P0a", 1:4, "1950-01-01"),
              inv_ir("P0b", 1:2, "1951-02-02"), evt_ir("P0b", "2016-03-15", "deces", "1951-02-02"),
              inv_ir("P0c", 1:4, "1952-03-03"), evt_ir("P0c", "2018-12-10", "deces", "1952-03-03"),
              inv_ir("P0d", 1L, "1953-04-04"), evt_ir("P0d", "2015-01-01", "deces", "1953-04-04"),
              inv_ir("E1", 2:4, "1960-01-01"),
              inv_ir("E2", 3L, "1961-01-01"), evt_ir("E2", "2017-05-05", "deces", "1961-01-01"),
              inv_ir("E3", 4L, "1962-01-01"),
              evt_ir("ES1", "2016-01-01", "deces", "1970-01-01"), evt_ir("ES2", "2017-02-10", "rachat", "1971-01-01"),
              evt_ir("ES3", "2015-06-01", "deces", "1972-01-01"), evt_ir("ES4", "2018-11-30", "rachat", "1973-01-01"),
              evt_ir("HF1", "2014-12-31", "deces", "1980-01-01"), evt_ir("HF2", "2018-12-05", "deces", "1981-01-01"))
plan_ir <- function(mode) list(transition = VD, periode = PER_IR, delai_declaration = 31,
                               inventaires = G_IR,
                               segmentation = "sexe",
                               validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
                               etapes = c(list(donnees = list(exclusions = character(0)),
                                               exposition = list(convention = "plus_fine", par_annee = FALSE,
                                                                 entree_entre_inventaires = mode)), BRUT3))
# Fenêtres (a, b) et indicateur d'événement des observations gardées, par
# l'aiguillage de l'étape exposition (objet fenetres_exposition).
fenetres_st <- function(x, roles, plan) {
  ob <- x$etapes$donnees$resultat$observations
  pp <- tablexp:::valeurs_parametres_donnees(plan$transition, plan$periode, plan$delai_declaration, plan$inventaires)
  rc <- tablexp:::deduire_recette(roles)
  f <- tablexp:::calculer_exposition(ob, pp, plan$segmentation, rc, x$etapes$exposition$parametres$convention,
                                     plan$etapes$exposition$par_annee, plan$etapes$exposition$entree_entre_inventaires)$fenetres
  list(observations = ob, a = f$a, b = f$b, evenement = f$evenement)
}
verifier("grille irrégulière, délai 31 jours (valeurs écrites à la main) : fenêtres a = max(â, D), b = min(ŝ, B) des unités gardées, événements comptés, dans les deux modes ; E sous milieu : 2015-07-02, 2016-07-01, 2017-12-16 ; ES à s = t_M ; P0 sortie le jour D ; P0 à événement après t_M", {
  x2 <- construire_table(B_IR, RS_C1, plan_ir("milieu")); x1 <- construire_table(B_IR, RS_C1, plan_ir("premier_inventaire"))
  f2 <- fenetres_st(x2, RS_C1, plan_ir("milieu")); f1 <- fenetres_st(x1, RS_C1, plan_ir("premier_inventaire"))
  dd <- function(...) as.numeric(D(c(...)))
  # milieu : E1, E2, E3, ES1, ES2, ES3, ES4, P0a, P0b, P0c, P0d.
  a2 <- dd("2015-07-02", "2016-07-01", "2017-12-16", "2016-01-01", "2017-01-21", "2015-03-17", "2017-12-16",
           "2015-01-01", "2015-01-01", "2015-01-01", "2015-01-01")
  b2 <- dd("2018-12-01", "2017-05-05", "2018-12-01", "2016-01-01", "2017-02-10", "2015-06-01", "2018-11-30",
           "2018-12-01", "2016-03-15", "2018-12-01", "2015-01-01")
  e2 <- c(FALSE, TRUE, FALSE, TRUE, FALSE, TRUE, FALSE, FALSE, TRUE, FALSE, TRUE)
  # premier_inventaire : E1, E2, E3, P0a, P0b, P0c, P0d (ES écartées).
  a1 <- dd("2015-12-31", "2016-12-31", "2018-11-30", "2015-01-01", "2015-01-01", "2015-01-01", "2015-01-01")
  b1 <- dd("2018-12-01", "2017-05-05", "2018-12-01", "2018-12-01", "2016-03-15", "2018-12-01", "2015-01-01")
  e1 <- c(FALSE, TRUE, FALSE, FALSE, TRUE, FALSE, TRUE)
  ob <- f2$observations
  identical(ob$unite, c("E1", "E2", "E3", "ES1", "ES2", "ES3", "ES4", "HF1", "HF2", "P0a", "P0b", "P0c", "P0d")) &&
    identical(ob$classe, c("E", "E", "E", "ES", "ES", "ES", "ES", "HF", "HF", "P0", "P0", "P0", "P0")) &&
    identical(ob$fin, c("C", "S", "C", NA, NA, NA, NA, NA, NA, "C", "S", "C", "S")) &&
    identical(f2$a, a2) && identical(f2$b, b2) && identical(f2$evenement, e2) &&
    identical(f1$a, a1) && identical(f1$b, b1) && identical(f1$evenement, e1)
})
verifier("grille irrégulière, délai 31 jours (valeurs écrites à la main) : diagnostics de l'étape exposition (exposition imputée 182 + 183 + 349 + 0 + 20 + 76 + 349 = 1159 jours sous milieu ; unités sans fenêtre ; fenêtres vides ; événements) et relevés de l'étape donnees ; un intervalle de plus de 366 jours relevé sous milieu", {
  x2 <- construire_table(B_IR, RS_C1, plan_ir("milieu")); x1 <- construire_table(B_IR, RS_C1, plan_ir("premier_inventaire"))
  d2 <- x2$etapes$exposition$diagnostics; d1 <- x1$etapes$exposition$diagnostics
  r <- x2$etapes$donnees$diagnostics$releves
  identical(d2$exposition_imputee_jours, 1159) && identical(d1$exposition_imputee_jours, 0) &&
    identical(d2$unites_sans_fenetre, 2L) && identical(d1$unites_sans_fenetre, 6L) &&
    identical(d2$fenetres_vides, 2L) && identical(d1$fenetres_vides, 1L) &&
    identical(d2$evenements, 5L) && identical(d1$evenements, 3L) &&
    identical(r[c("unites", "p0", "entrees", "entres_sortis", "hors_fenetre", "fin_sortie", "fin_censure")],
              list(unites = 13L, p0 = 4L, entrees = 3L, entres_sortis = 4L, hors_fenetre = 2L, fin_sortie = 3L,
                   fin_censure = 4L)) &&
    identical(r$entres_sortis_par_cause, c(deces = 2L, rachat = 2L, terme = 0L, autre = 0L)) &&
    identical(r$inventaires$presents, c(4L, 4L, 4L, 4L)) &&
    identical(r$intervalles$entrants, c(1L, 1L, 1L)) && identical(r$intervalles$entres_sortis, c(1L, 1L, 2L)) &&
    identical(x2$avertissements$nombre[x2$avertissements$code == "intervalle_inventaires_long"], 1L) &&
    !("intervalle_inventaires_long" %in% x1$avertissements$code)
})

# --- C2 en test direct (simulateur, deux modes) ----------------------------------

verifier("C2 (identité exacte) : fenêtres (a, b) et événements des unités P0 de la forme stocks du simulateur identical() à ceux des mêmes unités dans la forme en lignes du même jeu propre, deux graines, deux modes", {
  e <- character(0)
  for (k in seq_along(SIM_C1)) {
    j <- JEUX_C1[[k]]
    dl <- data.frame(id = j$id_tete, sx = j$sexe, n = j$date_naissance, e = j$date_entree, s = j$date_sortie,
                     c = j$cause_sortie, stringsAsFactors = FALSE)
    pl_l <- plan_c1(FALSE, "milieu", "plus_fine", FALSE, G_C1)
    fl <- fenetres_st(construire_table(dl, RL_C1, pl_l), RL_C1, pl_l)
    for (mode in c("premier_inventaire", "milieu")) {
      pl_s <- plan_c1(TRUE, mode, "plus_fine", FALSE, G_C1)
      fs <- fenetres_st(construire_table(SIM_C1[[k]], RS_C1_SIM, pl_s), RS_C1_SIM, pl_s)
      ob <- fs$observations
      garde <- ob$classe %in% c("P0", "E", if (mode == "milieu") "ES")
      u_g <- ob$unite[garde]; p0 <- ob$classe[garde] == "P0"
      i_l <- match(u_g[p0], fl$observations$unite)
      if (anyNA(i_l) || sum(p0) < 100L || !identical(fs$a[p0], fl$a[i_l]) || !identical(fs$b[p0], fl$b[i_l]) ||
          !identical(fs$evenement[p0], fl$evenement[i_l]))
        e <- c(e, paste(k, mode))
    }
  }
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else TRUE
})

# --- C6 contre les décomptes de l'attribut simulation -----------------------------

verifier("C6 : relevés de la recette sur la forme stocks du simulateur égaux aux décomptes de son attribut simulation (P0, E, ES par cause, présents au dernier inventaire, lignes de chaque type) ; causes non simulées à 0 ; propagation 0 unité et 0 ligne, sans avertissement ; deux graines", {
  ok <- vapply(SIM_C1, function(st) {
    dc <- attr(st, "simulation")$forme$decomptes
    x <- construire_table(st, RS_C1_SIM, plan_c1(TRUE, "milieu", "plus_fine", FALSE, G_C1))
    r <- x$etapes$donnees$diagnostics$releves
    M <- length(G_C1)
    identical(r$p0, dc$p0) && identical(r$entrees, dc$entrees) && identical(r$entres_sortis, sum(dc$entres_sortis)) &&
      identical(r$entres_sortis_par_cause[names(dc$entres_sortis)], dc$entres_sortis) &&
      identical(unname(r$entres_sortis_par_cause[c("terme", "autre")]), c(0L, 0L)) &&
      identical(r$inventaires$presents[M], dc$presents_dernier) &&
      identical(sum(r$inventaires$presents), dc$lignes[["inventaire"]]) &&
      identical(r$fin_sortie + r$entres_sortis + r$hors_fenetre, dc$lignes[["evenement"]]) && identical(r$hors_fenetre, 0L) &&
      identical(r$unites_exclues_par_propagation, 0L) && identical(r$lignes_exclues_par_propagation, 0L) &&
      !("unites_exclues_par_propagation" %in% x$avertissements$code)
  }, NA)
  all(ok)
})

# --- C16-oracle sur jeux simulés (A1.8), trois graines -----------------------------

# Défauts de ligne injectés sur la forme stocks du simulateur, deux unités par
# type : inventaire initial (type_ligne manquant sur la ligne t_1 d'une unité
# P0 présente à t_1 et t_2), intermédiaire (sexe « X » sur la ligne t_2 d'une
# unité présente de t_1 à t_3), terminal (date d'inventaire hors grille sur la
# ligne t_M d'une unité présente à t_{M-1} et t_M), événement (cause « Deces »
# sur la ligne d'événement d'une unité P0 décédée). Unités distinctes, choisies
# dans l'ordre des identifiants ; aucune date de grille vidée (plusieurs
# centaines d'unités présentes à chaque inventaire).
injecter_c16 <- function(st, g) {
  u_inv <- function(k) unique(st$id_tete[st$type_ligne == "inventaire" & st$date_inventaire %in% g[k]])
  M <- length(g)
  pris <- integer(0)
  choisir <- function(cands) { c2 <- setdiff(cands, pris)[1:2]; pris <<- c(pris, c2); c2 }
  u1 <- choisir(intersect(u_inv(1L), u_inv(2L)))
  u2 <- choisir(intersect(intersect(u_inv(1L), u_inv(2L)), u_inv(3L)))
  u3 <- choisir(intersect(u_inv(M - 1L), u_inv(M)))
  u4 <- choisir(intersect(u_inv(1L), st$id_tete[st$type_ligne == "evenement" & st$cause_sortie == "deces"]))
  d <- st
  l_inv <- function(u, k) which(d$id_tete %in% u & d$type_ligne == "inventaire" & d$date_inventaire %in% g[k])
  d$type_ligne[l_inv(u1, 1L)] <- NA
  d$sexe[l_inv(u2, 2L)] <- "X"
  d$date_inventaire[l_inv(u3, M)] <- g[M] - 100
  d$cause_sortie[which(d$id_tete %in% u4 & d$type_ligne %in% "evenement")] <- "Deces"
  list(donnees = d, unites = c(u1, u2, u3, u4))
}
EXC_C16 <- c("type_ligne_manquant", "sexe_hors_modalites", "inventaire_hors_grille", "cause_hors_modalites")
verifier("C16-oracle sur jeux simulés (A1.8 ; identité exacte) : défauts de ligne injectés sur U (inventaire initial, intermédiaire, terminal, événement ; 8 unités) et exclus -> tables d'exposition et de brut identical() à celles de la base privée de toutes les lignes de U, sans exclusion ; trois graines, deux modes, deux conventions, par_annee TRUE et FALSE ; relevé de propagation 8 unités", {
  e <- character(0)
  for (gr in c(180L, 181L, 182L)) {
    st <- if (gr == 182L) sim_st(graine = gr) else SIM_C1[[gr - 179L]]
    inj <- injecter_c16(st, G_C1)
    privee <- st[!(st$id_tete %in% inj$unites), ]
    if (length(unique(inj$unites)) != 8L) { e <- c(e, paste(gr, ": U incomplet")); next }
    for (mode in c("premier_inventaire", "milieu")) for (cv in c("plus_fine", "age_atteint_annee")) for (pa in c(FALSE, TRUE)) {
      pl_a <- plan_c1(TRUE, mode, cv, pa, G_C1); pl_a$etapes$donnees$exclusions <- EXC_C16
      xa <- construire_table(inj$donnees, RS_C1_SIM, pl_a)
      xb <- construire_table(privee, RS_C1_SIM, plan_c1(TRUE, mode, cv, pa, G_C1))
      if (!identical(xa$etapes$exposition$resultat, xb$etapes$exposition$resultat) ||
          !identical(xa$etapes$brut$resultat, xb$etapes$brut$resultat) ||
          !identical(xa$etapes$donnees$diagnostics$releves$unites_exclues_par_propagation, 8L))
        e <- c(e, paste(gr, mode, cv, pa))
    }
  }
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else TRUE
})

# --- période sans exposition sous stocks_successifs (#210, M399, CA3) -------------

# Base minimale d'une unité par date d'inventaire (U1 à t_1, U2 à t_2, U3 à
# t_3), U1 et U2 rachetées le lendemain de leur inventaire : sous la grille
# alignée (inventaires_periode) et l'inventaire exhaustif (inventaire_sans_ligne),
# l'unité présente au dernier inventaire t_M est censurée à B = t_M + 1 jour :
# au moins un jour d'exposition, quelle que soit l'hypothèse d'entrée. Une
# construction par construire_table() ne peut donc pas atteindre le vide total
# sous cette recette (mesuré ici) ; le refus de l'étape exposition s'exerce par
# appel direct, avec une période décalée par rapport à la grille.
B_MIN <- data.frame(id = c("U1", "U1", "U2", "U2", "U3"),
                    t = c("inventaire", "evenement", "inventaire", "evenement", "inventaire"),
                    di = c(G3[1L], NA_D, G3[2L], NA_D, G3[3L]), sx = "H", seg = "a",
                    n = D("1950-03-01"), an = 1950L,
                    s = D(c(NA, "2015-01-01", NA, "2016-01-01", NA)), c = c(NA, "rachat", NA, "rachat", NA),
                    stringsAsFactors = FALSE)
verifier("stocks_successifs, base minimale (une unité par inventaire ; valeur écrite à la main) : exposition_jours strictement positive par construire_table() sous les deux hypothèses d'entrée (pas de période sans exposition)", {
  e <- vapply(c("milieu", "premier_inventaire"), function(m) {
    x <- construire_table(B_MIN, RS, plan_st(m))
    x$etapes$exposition$diagnostics$exposition_jours
  }, 0)
  if (all(e > 0)) TRUE else paste("exposition_jours :", paste(e, collapse = " et "))
})
verifier("stocks_successifs, appel direct de calculer_exposition() avec une période (1990) hors de la grille : aucune fenêtre exposée -> refus exposition / periode_sans_exposition, 3 observations, 0 cellule ; refuser_vide = FALSE : produite", {
  pl <- plan_st(exposition = FALSE)
  ob <- construire_table(B_MIN, RS, pl)$etapes$donnees$resultat$observations
  rec <- tablexp:::deduire_recette(RS)
  conv <- tablexp:::resoudre_convention("plus_fine", rec$convention_native)
  p90 <- tablexp:::valeurs_parametres_donnees(VD, list(debut = D("1990-01-01"), fin = D("1990-12-31")), 0, G3)
  r <- rf(tablexp:::calculer_exposition(ob, p90, "segment", rec, conv, FALSE, "milieu"))
  x <- tablexp:::calculer_exposition(ob, p90, "segment", rec, conv, FALSE, "milieu", refuser_vide = FALSE)
  ok <- controle(r, "exposition", "periode_sans_exposition")
  if (!isTRUE(ok)) ok
  else if (!identical(c(r$details$observations, r$details$cellules), c(3L, 0L))) "details"
  else if (!identical(x$diagnostics$cellules, 0L) || !identical(x$diagnostics$fenetres_vides, 3L)) "refuser_vide = FALSE"
  else TRUE
})

# =============================================================================
# Réunion des contrats par tête (#190, étape (2b) de B70 ; spécification
# d'actuary-approfondi, § 1 à § 5 et § 9 ; M1158 à M1160 ; ADR 0016,
# annotation du 22/12/2026, (b)) : deux identifiants déclarés.
# =============================================================================

# Natures des attendus : cas H1 à H9 et décomptes écrits à la main ; oracle
# des fenêtres réunies dans le test, sans fusionner_intervalles() ni
# causes_composantes() ; identités et inégalités exactes ; un écart relatif
# borné sur un jeu à graine fixée.
GRAINES_FUSION <- c(jeu_1 = 22500200L, jeu_2 = 22500201L, ecart = 22500210L)

# --- cas à la main H1 à H9 (§ 9) ---------------------------------------------------

# Contrats A et B d'une tête « T » née le 1960-01-01 (segment « a ») ; tête
# témoin « Z » (segment « b ») présente aux trois inventaires, qui garde
# chaque date de la grille peuplée. h_c(ct, inventaires, sortie, cause) : lignes
# d'un contrat.
h_c <- function(ct, k = integer(0), s = NULL, c = NULL, tt = "T", seg = "a")
  rbind(if (length(k)) data.frame(ct = ct, tt = tt, t = "inventaire", di = G3[k], sx = "H", seg = seg, n = D("1960-01-01"),
                                  s = NA_D, c = NA_character_, stringsAsFactors = FALSE),
        if (!is.null(s)) data.frame(ct = ct, tt = tt, t = "evenement", di = NA_D, sx = "H", seg = seg, n = D("1960-01-01"),
                                    s = D(s), c = c, stringsAsFactors = FALSE))
# Attendu d'un mode : jours à 55 ans (2015), jours à 56 ans (2016), décès,
# sorties concurrentes, fenêtres disjointes, décès de têtes non comptés.
CAS_H <- list(
  H1 = list(rbind(h_c("A", 1:3), h_c("B", 2L, "2016-03-01", "rachat")),
            milieu = c(365, 366, 0, 0, 0, 0), premier_inventaire = c(365, 366, 0, 0, 0, 0)),
  H2 = list(rbind(h_c("A", 1L, "2015-03-01", "rachat"), h_c("B", 2:3)),
            milieu = c(242, 366, 0, 1, 1, 0), premier_inventaire = c(60, 366, 0, 1, 1, 0)),
  H3 = list(rbind(h_c("A", 1L, "2015-10-01", "rachat"), h_c("B", 2:3)),
            milieu = c(365, 366, 0, 0, 0, 0), premier_inventaire = c(274, 366, 0, 1, 1, 0)),
  H4 = list(rbind(h_c("A", 1:2, "2016-05-10", "deces"), h_c("B", 2L, "2016-05-10", "deces")),
            milieu = c(365, 130, 1, 0, 0, 0), premier_inventaire = c(365, 130, 1, 0, 0, 0)),
  H5 = list(rbind(h_c("A", 1:3), h_c("B", 1:2, "2016-06-15", "rachat")),
            milieu = c(365, 366, 0, 0, 0, 0), premier_inventaire = c(365, 366, 0, 0, 0, 0)),
  H6 = list(rbind(h_c("A", 1L, "2015-04-01", "rachat"), h_c("B", 1L, "2015-09-01", "rachat")),
            milieu = c(243, 0, 0, 1, 0, 0), premier_inventaire = c(243, 0, 0, 1, 0, 0)),
  H7 = list(rbind(h_c("A", 1L, "2015-03-01", "rachat"), h_c("B", integer(0), "2015-10-01", "deces")),
            milieu = c(196, 0, 1, 1, 1, 0), premier_inventaire = c(59, 0, 0, 1, 0, 1)),
  H8 = list(rbind(h_c("A", integer(0), "2016-05-10", "deces"), h_c("B", integer(0), "2016-05-10", "deces")),
            milieu = c(0, 65, 1, 0, 0, 0), premier_inventaire = c(0, 0, 0, 0, 0, 1)),
  H9 = list(rbind(h_c("A", 1L, "2015-10-01", "rachat"), h_c("B", integer(0), "2015-10-01", "deces")),
            milieu = c(273, 0, 1, 0, 0, 0), premier_inventaire = c(273, 0, 0, 1, 0, 1)))
verifier("#190 cas H1 à H9 (§ 9 ; valeur écrite à la main) : exposition en jours à 55 et 56 ans, décès, sorties concurrentes, fenêtres disjointes et décès de têtes non comptés, sous milieu et premier_inventaire", {
  e <- character(0)
  for (h in names(CAS_H)) for (mode in c("milieu", "premier_inventaire")) {
    x <- construire_table(rbind(CAS_H[[h]][[1L]], h_c("Z", 1:3, tt = "Z", seg = "b")), RT, plan_st(mode, sup = BRUT3))
    t <- x$etapes$exposition$resultat$exposition; t <- t[t$segment == "a", ]
    dg <- x$etapes$exposition$diagnostics
    jours <- function(a) sum(t$exposition_jours[t$age == a])
    o <- c(jours(55L), jours(56L), sum(t$evenements), sum(t$sorties_concurrentes), dg$disjoints, dg$deces_tetes_sans_fenetre)
    if (!identical(o, CAS_H[[h]][[mode]]) || !all(t$age %in% 55:56))
      e <- c(e, sprintf("%s %s : %s", h, mode, paste(o, collapse = ", ")))
  }
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else TRUE
})

# --- objet observations et relevés (§ 1.1, § 3 ; ADR 0016, (b) 1) ------------------

obs_t <- function(d, roles = RT, p = P3) tablexp:::observations_stocks(d, seq_len(nrow(d)), roles, "segment", p, d)
verifier("#190 objet observations, deux identifiants et transition de la personne (valeur écrite à la main) : unité tete, une ligne par contrat, unite = tête, id_contrat après nb_lignes, ordre (id_tete, id_contrat), lignes d'une tête contiguës, observation_des_lignes = rang du contrat ; faits de chaque contrat inchangés", {
  # Tête T1 renommée T9 : ses contrats K1 et K2 passent en dernier.
  o <- obs_t(poser(1:5, tt = "T9")); b <- o$observations
  s <- obs_t(BT, RT[names(RT) != "id_tete"])$observations
  faits <- setdiff(names(s), "unite")
  i <- match(b$id_contrat, s$unite)
  identical(o$unite, "tete") &&
    identical(names(b), c("unite", "ligne", "nb_lignes", "id_contrat", "date_naissance", "sexe", "segment",
                          "premier_inventaire", "dernier_inventaire", "date_sortie", "cause", "intervalle", "classe", "fin")) &&
    identical(b$unite, c("T2", "T2", "T3", "T3", "T4", "T9", "T9")) &&
    identical(b$id_contrat, c("K3", "K4", "K5", "K6", "K7", "K1", "K2")) &&
    identical(o$observation_des_lignes, c(6L, 6L, 6L, 7L, 7L, 1L, 1L, 1L, 2L, 2L, 2L, 3L, 3L, 4L, 5L, 5L, 5L)) &&
    identical(lapply(b[faits], identity), lapply(s[faits], `[`, i))
})
verifier("#190 objet observations selon les identifiants (valeur écrite à la main) : id_contrat présent si et seulement si une réunion reste à faire ; id_tete en colonne sous le rachat ; ni l'un ni l'autre sous un seul identifiant", {
  cols <- function(...) intersect(c("id_tete", "id_contrat"), names(obs_t(...)$observations))
  un <- BT[BT$ct %in% c("K1", "K3", "K5", "K7"), ]
  r <- obs_t(BT, p = P3_RA)
  identical(cols(BT), "id_contrat") && identical(cols(BT, p = P3_RA), "id_tete") &&
    identical(cols(BT, RT[names(RT) != "id_tete"]), character(0)) &&
    identical(cols(un, RT[names(RT) != "id_contrat"]), character(0)) &&
    identical(r$unite, "contrat") && identical(names(r$observations)[4L], "id_tete") &&
    identical(r$observations$unite, paste0("K", 1:7)) &&
    identical(r$observations$id_tete, c("T1", "T1", "T2", "T2", "T3", "T3", "T4"))
})
verifier("#190 sexe d'une tête mi-renseignée (E-1, #484 ; valeur écrite à la main) : seule modalité valide des contrats de la tête, écrite sur tous ; sous le rachat, contrat par contrat", {
  d <- poser(1:3, sx = NA)
  identical(obs_t(d)$observations$sexe, c("H", "H", "F", "F", "H", "H", "H")) &&
    identical(obs_t(d, p = P3_RA)$observations$sexe, c(NA, "H", "F", "F", "H", "H", "H"))
})
verifier("#190 observations_stocks() : contrat rattaché à deux têtes -> erreur de programmation, pas un refus", {
  e <- tryCatch(obs_t(CAS_T[["contrat à deux têtes"]][[1L]]), error = function(e) e)
  inherits(e, "error") && !inherits(e, "refus_tablexp")
})
RELEVES_12 <- c("unites", "p0", "entrees", "entres_sortis", "hors_fenetre", "fin_sortie", "fin_censure",
                "entres_sortis_par_cause", "inventaires", "intervalles", "unites_exclues_par_propagation",
                "lignes_exclues_par_propagation")
DIAG_10 <- c("observations", "observations_exposees", "exposition_jours", "evenements", "sorties_concurrentes", "cellules",
             "cellules_evenement_sans_exposition", "unites_sans_fenetre", "exposition_imputee_jours", "fenetres_vides")
verifier("#190 relevés des deux étapes sur la base BT (valeur écrite à la main) : décomptes en contrats, tetes, tetes_multi_contrats et tetes_presentes en têtes ; fenêtres réunies, chevauchements, disjoints ; exposition imputée après réunion (183 jours du seul contrat K6) ; places des noms ajoutés ; sous un seul identifiant, tetes_multi_contrats NA seul (#622) ; sous le rachat, tetes_multi_contrats (3 têtes) puis observations_apres_deces_hors_periode, après intervalles, sans tetes", {
  x <- construire_table(BT, RT, plan_st()); x1 <- construire_table(BT, RT, plan_st("premier_inventaire"))
  r <- x$etapes$donnees$diagnostics$releves; g <- x$etapes$exposition$diagnostics; g1 <- x1$etapes$exposition$diagnostics
  autres <- list(construire_table(BS, RS, plan_st()), construire_table(BS, RS_C, plan_st()),
                 construire_table(BT, RT, plan_st(transition = RA)))
  attendus <- list(c(RELEVES_12[1:10], "tetes_multi_contrats", RELEVES_12[11:12]),
                   c(RELEVES_12[1:10], "tetes_multi_contrats", RELEVES_12[11:12]),
                   c(RELEVES_12[1:10], "tetes_multi_contrats", "observations_apres_deces_hors_periode", RELEVES_12[11:12]))
  multi <- lapply(autres, function(y) y$etapes$donnees$diagnostics$releves$tetes_multi_contrats)
  noms <- mapply(function(y, a)
    identical(names(y$etapes$donnees$diagnostics$releves), a) &&
      identical(names(y$etapes$donnees$diagnostics$releves$inventaires), c("date_inventaire", "presents")) &&
      identical(names(y$etapes$exposition$diagnostics), DIAG_10), autres, attendus)
  all(noms) && identical(multi, list(NA_integer_, NA_integer_, 3L)) &&
    identical(names(r), c(RELEVES_12[1:10], "tetes", "tetes_multi_contrats", "observations_apres_deces_hors_periode",
                          RELEVES_12[11:12])) &&
    identical(unname(unlist(r[c("unites", "p0", "entrees", "entres_sortis", "hors_fenetre", "fin_sortie", "fin_censure",
                                "tetes", "tetes_multi_contrats", "observations_apres_deces_hors_periode")])),
              c(7L, 5L, 2L, 0L, 0L, 3L, 4L, 4L, 3L, 0L)) &&
    identical(r$inventaires, data.frame(date_inventaire = G3 + 0, presents = c(5L, 5L, 4L), tetes_presentes = c(4L, 3L, 3L))) &&
    identical(names(g), c(DIAG_10, "fenetres", "chevauchements", "contiguites", "disjoints", "tetes_sans_fenetre",
                          "deces_tetes_sans_fenetre")) &&
    identical(g[c(1L, 8:16)], list(observations = 5L, unites_sans_fenetre = 0L, exposition_imputee_jours = 183,
                                   fenetres_vides = 0L, fenetres = 5L, chevauchements = 2L, contiguites = 0L, disjoints = 1L,
                                   tetes_sans_fenetre = 0L, deces_tetes_sans_fenetre = 0L)) &&
    identical(g1$exposition_imputee_jours, 0) && identical(g1$fenetres, 5L)
})
verifier("#190 relevés (valeur écrite à la main) : contiguïté sans tolérance d'un jour (rachat le jour, puis la veille, du début de la fenêtre suivante) ; décès au plus tôt le lendemain de la fin effective suivi d'un autre événement : observations_apres_deces_hors_periode 1, sans refus", {
  f <- function(s) {
    d <- rbind(h_c("A", 1:2, s, "rachat"), h_c("B", 3L), h_c("Z", 1:3, tt = "Z", seg = "b"))
    construire_table(d, RT, plan_st("premier_inventaire"))$etapes$exposition$diagnostics[c("contiguites", "disjoints")]
  }
  d <- CAS_T[["décès et événement postérieurs à la période"]][[1L]]
  a <- construire_table(d, RT, plan_st())$etapes$donnees$diagnostics$releves$observations_apres_deces_hors_periode
  identical(f("2016-12-31"), list(contiguites = 1L, disjoints = 0L)) &&
    identical(f("2016-12-30"), list(contiguites = 0L, disjoints = 1L)) && identical(a, 1L)
})

# Événement postérieur au premier décès de la tête, survenu à partir de B =
# 2017-01-01 (E2.4, M48 (a) ; spécification complétée d'actuary-approfondi, les
# huit cas) : list(lignes, relevé attendu, NA pour un refus). Un contrat
# présent à t_M sans événement n'est pas observé après t_M : non relevé.
apres_deces <- function(...) rbind(..., h_c("Z", 1:2, "2016-05-01", "rachat", tt = "Z", seg = "b"))
DECES_A <- h_c("A", 1:3, "2017-02-01", "deces")
CAS_AD <- list(
  "1 rachat postérieur" = list(apres_deces(DECES_A, h_c("B", 1:3, "2017-06-01", "rachat")), 1L),
  "2 rachat le même jour" = list(apres_deces(DECES_A, h_c("B", 1:3, "2017-02-01", "rachat")), 0L),
  "3 rachat antérieur" = list(apres_deces(DECES_A, h_c("B", 1:3, "2017-01-15", "rachat")), 0L),
  "4 contrat sans événement" = list(apres_deces(DECES_A, h_c("B", 1:3)), 0L),
  "5 second décès, sans inventaire" = list(apres_deces(DECES_A, h_c("B", s = "2017-03-01", c = "deces")), 1L),
  "6 décès le lendemain de la fin effective" =
    list(apres_deces(h_c("A", 1:3, "2017-01-01", "deces"), h_c("B", 1:3, "2017-06-01", "rachat")), 1L),
  "7 décès le jour de la fin effective" =
    list(apres_deces(h_c("A", 1:2, "2016-12-31", "deces"), h_c("B", 1:3, "2017-06-01", "rachat")), NA_integer_),
  "8 trois contrats, seconde tête" =
    list(apres_deces(DECES_A, h_c("B", 1:3, "2017-06-01", "rachat"), h_c("C", 1:3, "2017-07-01", "rachat"),
                     h_c("E", 1:3, "2017-02-01", "deces", tt = "U"), h_c("F", 1:3, "2017-02-02", "rachat", tt = "U")), 2L))
for (k in names(CAS_AD))
  verifier(sprintf("#190 observation après le premier décès hors période, cas %s (valeur écrite à la main) : %s, sous le décès et sous le rachat ; sous id_contrat seul, ni relevé ni avertissement", k,
                   if (is.na(CAS_AD[[k]][[2L]])) "refus tete_observee_apres_deces"
                   else sprintf("relevé %d, %s", CAS_AD[[k]][[2L]], if (CAS_AD[[k]][[2L]]) "averti en dernier" else "sans avertissement")), {
    d <- CAS_AD[[k]][[1L]]; nb <- CAS_AD[[k]][[2L]]; code <- "observations_apres_deces_hors_periode"
    ok <- vapply(list(VD, RA), function(tr) {
      if (is.na(nb)) return(identical(names(rf(construire_table(d, RT, plan_st(transition = tr)))$details$lignes),
                                      "tete_observee_apres_deces"))
      x <- construire_table(d, RT, plan_st(transition = tr)); a <- avert_s(x)[avert_s(x)$etape == "donnees", ]
      identical(x$etapes$donnees$diagnostics$releves[[code]], nb) &&
        identical(a$code, c(character(0), if (startsWith(k, "5")) "evenements_hors_fenetre", if (nb) code)) &&
        (!nb || identical(a$nombre[a$code == code], nb))
    }, NA)
    y <- construire_table(d, RT[names(RT) != "id_tete"], plan_st(transition = RA))
    all(ok) && is.null(y$etapes$donnees$diagnostics$releves[[code]]) && !(code %in% codes(y))
  })
verifier("#190 observation après le premier décès hors période : texte exact (valeur écrite à la main), le même sous les deux transitions ; sous le rachat, exposition identical() à celle d'id_contrat seul", {
  d <- CAS_AD[[1L]][[1L]]
  x <- lapply(list(VD, RA), function(tr) construire_table(d, RT, plan_st(transition = tr)))
  m <- vapply(x, function(y) { a <- avert_s(y); a$message[a$code == "observations_apres_deces_hors_periode"] }, "")
  y <- construire_table(d, RT[names(RT) != "id_tete"], plan_st(transition = RA))
  identical(m, rep(paste("Relevé : 1 tête(s) dont un contrat porte un événement daté après le premier décès de la tête,",
                         "survenu après la fin effective de la période (sans effet sur l'exposition ni sur les événements",
                         "comptés ; contrôle par identifiant de tête ; non refusé, E2.4, lecture B)."), 2L)) &&
    identical(x[[2L]]$etapes$exposition[c("resultat", "diagnostics")], y$etapes$exposition[c("resultat", "diagnostics")])
})

# Base BT augmentée : contrat K8 de T1, entré et sorti par rachat entre t_2 et
# t_3 ; têtes T5 (K9, décès entre t_1 et t_2, sans inventaire) et T6 (K10,
# décès avant t_1, sans inventaire) ; décès de T4 (K7) après t_M. Ces deux
# derniers, hors de ]t_1, t_M], ne sont pas des décès non comptés.
BTR <- rbind(BT, poser(1L, ct = "K8", t = "evenement", di = NA_D, s = D("2016-05-10"), c = "rachat")[1L, ],
             poser(12L, ct = "K9", tt = "T5", t = "evenement", di = NA_D, s = D("2015-06-01"), c = "deces")[12L, ],
             poser(12L, ct = "K10", tt = "T6", t = "evenement", di = NA_D, s = D("2014-06-01"), c = "deces")[12L, ],
             poser(17L, t = "evenement", di = NA_D, s = D("2017-03-01"), c = "deces")[17L, ])
verifier("#190 avertissements sous deux identifiants (valeur écrite à la main) : codes, ordre, décomptes et textes exacts dans les deux modes ; contrats au lieu d'unités ; décès de têtes non comptés ; pas d'unite_contrat ; têtes sans fenêtre", {
  x1 <- construire_table(BTR, RT, plan_st("premier_inventaire")); x2 <- construire_table(BTR, RT, plan_st("milieu"))
  a1 <- avert_s(x1); a2 <- avert_s(x2)
  cd <- c("entrees_entre_inventaires", "evenements_hors_fenetre", "entres_sortis_entre_inventaires", "chevauchements",
          "disjoints")
  identical(a1$code, cd) && identical(a2$code, cd) &&
    identical(a1$etape, rep(c("donnees", "exposition"), 2:3)) && identical(a2$etape, a1$etape) &&
    identical(a1$nombre, c(2L, 1L, 2L, 2L, 1L)) && identical(a2$nombre, c(2L, 1L, 2L, 3L, 1L)) &&
    identical(a1$message[1:2], a2$message[1:2]) &&
    identical(a1$message, c(
      paste("Relevé : 2 contrat(s) vu(s) pour la première fois à un inventaire postérieur au premier (entrée entre deux",
            "inventaires, instant d'entrée inconnu : fixé par l'hypothèse d'entrée de l'étape exposition)."),
      paste("Relevé : 1 contrat(s) sans ligne d'inventaire dont l'événement est daté au plus tard du premier inventaire ou",
            "après le dernier (hors de la période d'observation, sans exposition ni événement compté)."),
      paste("Relevé : 2 contrat(s) entré(s) et sorti(s) entre deux inventaires, sans ligne d'inventaire : sans fenêtre sous",
            "l'hypothèse d'entrée « premier_inventaire », sorties écartées, non comptées (deces : 1, rachat : 1, terme : 0,",
            "autre : 0) ; décès de têtes non comptés : 1."),
      paste("Relevé : 2 contrat(s) chevauchant le précédent d'une même tête (fenêtres réunies, exposition comptée une",
            "fois)."),
      paste("Relevé : 1 fenêtre(s) disjointe(s) de la précédente d'une même tête (trou non exposé, dont la fin dépend de",
            "l'hypothèse d'entrée)."))) &&
    identical(a2$message[3L], paste(
      "Relevé : 2 contrat(s) entré(s) et sorti(s) entre deux inventaires, sans ligne d'inventaire : fenêtre imputée sous",
      "l'hypothèse d'entrée « milieu » (entrée au milieu de l'intervalle des instants compatibles), sorties prises en",
      "compte, événement de la transition ou sortie concurrente (deces : 1, rachat : 1, terme : 0, autre : 0) ; décès de",
      "têtes non comptés : 0.")) &&
    identical(x1$etapes$exposition$diagnostics$tetes_sans_fenetre, 2L) &&
    identical(x2$etapes$exposition$diagnostics$tetes_sans_fenetre, 1L)
})
verifier("#190 bornes de deces_tetes_sans_fenetre (valeur écrite à la main) : tête sans inventaire décédée le jour t_1 -> non décomptée ; le jour t_M -> décomptée sous premier_inventaire, 0 sous milieu", {
  n <- function(s, mode) {
    d <- rbind(BT, poser(12L, ct = "K9", tt = "T5", t = "evenement", di = NA_D, s = s, c = "deces")[12L, ])
    construire_table(d, RT, plan_st(mode))$etapes$exposition$diagnostics$deces_tetes_sans_fenetre
  }
  identical(c(n(G3[1L], "premier_inventaire"), n(G3[3L], "premier_inventaire"), n(G3[1L], "milieu"), n(G3[3L], "milieu")),
            c(0L, 1L, 0L, 0L))
})
verifier("#190 hypothèses nommées (§ 4 ; valeur écrite à la main) : dix lignes, fusion_par_tete en dernier, énoncé et statuts exacts selon le mode ; exclusion_par_unite en contrats ; sous le rachat, neuf lignes et le même énoncé d'exclusion ; autres lignes inchangées ; noms de lignes automatiques", {
  h <- function(d, roles, ...) construire_table(d, roles, plan_st(...))$fiche$hypotheses_recette
  h2 <- h(BT, RT, "milieu"); h1 <- h(BT, RT, "premier_inventaire"); hr <- h(BT, RT, "milieu", transition = RA)
  hu <- h(BS, RS, "milieu")
  exclusion <- paste("l'exclusion déclarée d'un motif de ligne écarte toutes les lignes du contrat (même id_contrat), non les",
                     "autres contrats de la tête ; une ligne sans id_contrat valide n'écarte qu'elle-même ; l'exclusion d'un",
                     "motif de tête écarte tous les contrats de la tête ; aucune histoire de contrat identifié n'est",
                     "tronquée par une exclusion")
  fusion <- paste("une tête est observée tant que l'un de ses contrats l'est : les fenêtres sont formées contrat par contrat",
                  "sous l'hypothèse d'entrée déclarée, puis réunies par tête quand elles se chevauchent ou sont contiguës",
                  "(E2.4) ; un intervalle sans contrat en vigueur n'est pas exposé ; la tête sort par décès si l'un de ses",
                  "contrats sort par décès au dernier jour de sa fenêtre, sinon elle est censurée ; un décès n'est compté",
                  "qu'une fois ; dans les autres énoncés, « unité » désigne le contrat")
  fin <- paste("suppose qu'un id_tete désigne une seule personne et qu'une personne n'a qu'un id_tete (non vérifiable) ;",
               "contrôle : constat de simulation")
  identical(dim(h2), c(10L, 4L)) && identical(h2$code, c(hu$code, "fusion_par_tete")) && identical(h1$code, h2$code) &&
    identical(h2$nature[10L], "convention") && identical(h2$enonce[9:10], c(exclusion, fusion)) &&
    identical(h1$enonce[10L], fusion) &&
    identical(h2$statut[10L], paste("convention (E2.4) ; l'existence et la durée d'un trou entre deux contrats dépendent des",
                                    "entrées imputées (approximation de modélisation, écart par tête au plus égal à la somme",
                                    "des écarts d'entrée de ses contrats) ;", fin)) &&
    identical(h1$statut[10L], paste("convention (E2.4) ; exposition exacte, en jours entiers, pour ce schéma d'observation ;", fin)) &&
    identical(hr$code, hu$code) && identical(hr$enonce[9L], exclusion) &&
    identical(lapply(h2[1:8, ], identity), lapply(hu[1:8, ], identity)) && identical(hr[1:8, ], hu[1:8, ]) &&
    # Noms de lignes automatiques (identical() ne les distingue pas ; requis par le format des références).
    .row_names_info(h2, 1L) < 0L && .row_names_info(h1, 1L) < 0L
})
verifier("causes_composantes() (#190 ; valeur écrite à la main) : deces si une ligne de cause deces finit avec la composante, en_cours sans fin, censure sinon (dont un décès avant la fin) ; aucune ligne -> character(0)", {
  g <- c(1L, 1L, 2L, 2L, 3L, 3L, 4L, 5L); e <- c(0, 5, 0, 5, 0, 20, 0, 0); s <- c(10, 10, 10, 12, 10, Inf, 7, 7)
  ca <- c("rachat", "deces", "deces", "rachat", "terme", "en_cours", "autre", "deces")
  f <- function(i) tablexp:::causes_composantes(tablexp:::fusionner_intervalles(g[i], e[i], s[i]), s[i], ca[i])
  # Ordre des composantes : tête 1, tête 2, tête 3 (deux), tête 4, tête 5.
  attendu <- c("deces", "censure", "censure", "en_cours", "censure", "deces")
  identical(f(1:8), attendu) && identical(f(8:1), attendu) && identical(f(integer(0)), character(0))
})

# --- message d'orientation (§ 2.5 amendé) --------------------------------------------

verifier("#190 orientation vers id_contrat (§ 2.5 amendé ; valeur écrite à la main) : fin exacte du message de ligne_invalide sous id_tete seul, contrats successifs seuls, contrats simultanés, deux événements ; absente pour sortie_non_renseignee seul, id_contrat seul, deux identifiants ; aucun refus si les trois motifs sont exclus", {
  tx <- paste(" Si une tête peut avoir plusieurs contrats, simultanés ou successifs, déclarer aussi le rôle « id_contrat » :",
              "les contrats d'une même tête sont alors suivis séparément, puis réunis (E2.4). Exclure ces lignes écarterait",
              "les têtes à plusieurs contrats.")
  RT_T <- RT[names(RT) != "id_contrat"]; RT_K <- RT[names(RT) != "id_tete"]
  z <- h_c("Z", 1:3, tt = "Z", seg = "b")
  succ <- rbind(h_c("A", 1L, "2015-03-01", "rachat"), h_c("B", 2:3), z)
  simu <- rbind(h_c("A", 1:3), h_c("B", 2:3), z)
  deux <- rbind(h_c("A", 1L, "2015-03-01", "rachat"), h_c("B", integer(0), "2015-10-01", "rachat"), z)
  absent <- rbind(h_c("A", 1L), z)
  r <- function(d, roles, ex = character(0)) rf(construire_table(d, roles, plan_st(exclusions = ex)))
  present <- function(r, motifs) isTRUE(controle(r, "donnees", "ligne_invalide")) &&
    identical(names(r$details$lignes), motifs) && endsWith(conditionMessage(r), paste0("distincte(s).", tx))
  sans <- function(r) isTRUE(controle(r, "donnees", "ligne_invalide")) && endsWith(conditionMessage(r), "distincte(s).")
  trois <- c("inventaire_duplique", "evenements_multiples", "presence_apres_evenement")
  double <- rbind(simu, h_c("A", 3L))  # contrat A inscrit deux fois à t_3
  ok <- c(successifs = present(r(succ, RT_T), "presence_apres_evenement"),
          simultanes = present(r(simu, RT_T), "inventaire_duplique"),
          evenements = present(r(deux, RT_T), "evenements_multiples"),
          sortie = sans(r(absent, RT_T)), id_contrat = sans(r(double, RT_K)), deux_ids = sans(r(double, RT)),
          exclus = is.null(r(succ, RT_T, trois)) && is.null(r(simu, RT_T, trois)) && is.null(r(deux, RT_T, trois)),
          autre_motif = sans(r(rbind(simu, h_c("C", 1L, tt = "C")), RT_T, trois)))
  if (all(ok)) TRUE else paste("écart :", paste(names(ok)[!ok], collapse = ", "))
})

# --- refus, exclusions et portée (§ 2.3, critères 6 à 8) ---------------------------------

# Lignes écartées par l'exclusion du motif de chaque cas de CAS_T : le contrat
# pour un motif de ligne ou de contrat, les contrats retenus de la tête pour un
# motif de tête, la ligne seule sans id_contrat (valeurs écrites à la main) ;
# motif absent de la liste : les lignes qui le portent.
ECARTEES_T <- list(id_tete_manquant = 4:5, id_contrat_manquant = 14L, inventaire_duplique = 15:18)
verifier("#190 chaque motif de CAS_T refusé par défaut, puis exclu (portée du § 2.3 ; valeur écrite à la main) : lignes écartées ; tables d'exposition et de brut identical() à celles de la base privée de ces lignes, deux modes (identité exacte)", {
  e <- character(0)
  for (k in seq_along(CAS_T)) if (length(CAS_T[[k]][[2L]])) {
    d <- CAS_T[[k]][[1L]]; m <- names(CAS_T[[k]][[2L]]); lig_m <- CAS_T[[k]][[2L]][[1L]]
    ec <- ECARTEES_T[[m]]; if (is.null(ec)) ec <- lig_m
    r <- rf(construire_table(d, RT, plan_st(sup = BRUT3)))
    ok <- isTRUE(controle(r, "donnees", "ligne_invalide")) && identical(r$details$lignes, stats::setNames(list(lig_m), m))
    for (mode in c("milieu", "premier_inventaire")) {
      x <- construire_table(d, RT, plan_st(mode, exclusions = m, sup = BRUT3))
      y <- construire_table(d[-ec, ], RT, plan_st(mode, sup = BRUT3))
      ok <- ok && identical(x$etapes$donnees$resultat$numeros_conserves, setdiff(seq_len(nrow(d)), ec)) &&
        identical(x$etapes$exposition$resultat, y$etapes$exposition$resultat) &&
        identical(x$etapes$brut$resultat, y$etapes$brut$resultat) &&
        identical(x$etapes$exposition$diagnostics, y$etapes$exposition$diagnostics)
    }
    if (!ok) e <- c(e, m)
  }
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else TRUE
})
verifier("#190 motifs de ligne et de contrat des stocks (CAS_S, un contrat par tête) sous deux identifiants : mêmes refus et mêmes lignes conservées après exclusion que sous id_contrat seul (identité exacte)", {
  R2 <- c(RS, id_contrat = "ct")
  cas <- CAS_S[!(names(CAS_S) %in% c("id_contrat_manquant", "id_tete_manquant"))]
  ok <- vapply(names(cas), function(m) {
    d <- cas[[m]][[1L]]; d$ct <- d$id
    r <- lapply(list(R2, RS_C), function(ro) rf(construire_table(d, ro, plan_st(exposition = FALSE))))
    x <- lapply(list(R2, RS_C), function(ro) construire_table(d, ro, plan_st(exposition = FALSE, exclusions = m)))
    isTRUE(controle(r[[1L]], "donnees", "ligne_invalide")) && identical(names(r[[1L]]$details$lignes), m) &&
      identical(r[[1L]]$details$lignes, r[[2L]]$details$lignes) &&
      identical(x[[1L]]$etapes$donnees$resultat$numeros_conserves, x[[2L]]$etapes$donnees$resultat$numeros_conserves)
  }, NA)
  if (all(ok)) TRUE else paste("écart :", paste(names(ok)[!ok], collapse = " | "))
})
verifier("#622 avertissements des relevés sans réunion par tête inchangés : des unités, sous id_tete seul, id_contrat seul et le rachat à deux identifiants (entrées entre inventaires, événements hors fenêtre, propagation ; valeur écrite à la main)", {
  # Base BT, plus K10 (événement avant t_1, sans inventaire) ; inventaire t_1
  # de K7 à type_ligne manquant, exclu (propagation aux deux autres lignes).
  d <- poser(15L, t = NA)
  d <- rbind(d, poser(12L, ct = "K10", tt = "T6", t = "evenement", di = NA_D, s = D("2014-06-01"), c = "rachat")[12L, ])
  cas <- list("id_contrat seul, décès" = list(RT[names(RT) != "id_tete"], VD),
              "id_contrat seul, rachat" = list(RT[names(RT) != "id_tete"], RA),
              "deux identifiants, rachat" = list(RT, RA),
              "id_tete seul, décès" = list(c(id_tete = "ct", RT[!names(RT) %in% c("id_tete", "id_contrat")]), VD))
  att <- c("Relevé : %d unité(s) écartée(s) par propagation d'une exclusion de ligne", "Relevé : %d unité(s) vue(s)",
           "Relevé : %d unité(s) sans ligne d'inventaire")
  codes_att <- c("unites_exclues_par_propagation", "entrees_entre_inventaires", "evenements_hors_fenetre")
  ok <- vapply(cas, function(k) {
    x <- construire_table(d, k[[1L]], plan_st(exclusions = "type_ligne_manquant", transition = k[[2L]]))
    a <- avert_s(x)
    a <- a[match(codes_att, a$code), ]
    !anyNA(a$code) && all(startsWith(a$message, mapply(sprintf, att, a$nombre, USE.NAMES = FALSE)))
  }, NA)
  if (all(ok)) TRUE else paste("écart :", paste(names(cas)[!ok], collapse = " | "))
})
verifier("#190 avertissement unites_exclues_par_propagation sous deux identifiants : un contrat, une ligne, texte exact (valeur écrite à la main)", {
  a <- avert_s(construire_table(poser(4L, tt = NA), RT, plan_st(exclusions = "id_tete_manquant")))
  identical(a$message[a$code == "unites_exclues_par_propagation"],
            paste("Relevé : 1 contrat(s) écarté(s) par propagation d'une exclusion de ligne (1 ligne(s) sans motif, écartée(s)",
                  "avec la ligne exclue de leur contrat, pour ne pas tronquer son histoire)."))
})

# --- identités : un contrat par tête, permutation, rachat, rejeu (critères 1, 9 à 11) --------

verifier("#190 critère 1 (identité exacte) : un contrat par tête, deux identifiants contre id_tete seul : exposition et brut identical(), même exposition imputée, deux bases, deux modes, deux conventions, par_annee TRUE et FALSE", {
  # Identifiants de contrat en ordre inverse de ceux des têtes.
  st <- SIM_C1[[1L]]; st$id_contrat <- max(st$id_tete) + 1L - st$id_tete
  b <- BS; b$ct <- c(LETTERS[6:1])[match(b$id, LETTERS[1:6])]
  e <- character(0)
  for (mode in c("premier_inventaire", "milieu")) for (cv in c("plus_fine", "age_atteint_annee")) for (pa in c(FALSE, TRUE)) {
    sup <- list(brut = list(estimateurs = if (pa) "poisson" else c("poisson", "binomial", "kaplan_meier"), niveau = 0.95))
    pl <- list(plan_st(mode, sup = sup, convention = cv, par_annee = pa), plan_c1(TRUE, mode, cv, pa, G_C1))
    x <- list(construire_table(b, c(RS, id_contrat = "ct"), pl[[1L]]), construire_table(st, c(RS_C1_SIM, id_contrat = "id_contrat"), pl[[2L]]))
    y <- list(construire_table(b, RS, pl[[1L]]), construire_table(st, RS_C1_SIM, pl[[2L]]))
    for (k in 1:2)
      if (!identical(x[[k]]$etapes$exposition$resultat, y[[k]]$etapes$exposition$resultat) ||
          !identical(x[[k]]$etapes$brut$resultat, y[[k]]$etapes$brut$resultat) ||
          !identical(x[[k]]$etapes$exposition$diagnostics[DIAG_10], y[[k]]$etapes$exposition$diagnostics))
        e <- c(e, paste(k, mode, cv, pa))
  }
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else TRUE
})
verifier("#190 critère 10, rachat (identité exacte) : deux identifiants contre id_contrat seul : exposition, brut, diagnostics et avertissements identical(), relevés identical() hors observations_apres_deces_hors_periode (0) et tetes_multi_contrats (3 têtes : T1, T2, T3 ; NA sous id_contrat seul ; #622), observations identical() hors de la colonne id_tete ; segments différents entre contrats d'une tête admis ; naissances différentes refusées", {
  ok <- vapply(c("milieu", "premier_inventaire"), function(mode) {
    pl <- plan_st(mode, transition = RA, sup = BRUT3)
    f <- function(ro) construire_table(BTR, ro, pl)
    x <- f(RT)$etapes; y0 <- f(RT[names(RT) != "id_tete"]); y <- y0$etapes
    o <- x$donnees$resultat$observations; o$id_tete <- NULL
    r <- x$donnees$diagnostics$releves; hp <- r$observations_apres_deces_hors_periode
    r$observations_apres_deces_hors_periode <- NULL
    s <- y$donnees$diagnostics$releves
    multi <- list(r$tetes_multi_contrats, s$tetes_multi_contrats)
    r$tetes_multi_contrats <- NULL; s$tetes_multi_contrats <- NULL
    identical(x$exposition$resultat, y$exposition$resultat) && identical(x$brut$resultat, y$brut$resultat) &&
      identical(r, s) && identical(multi, list(3L, NA_integer_)) && identical(hp, 0L) &&
      identical(x$exposition$diagnostics, y$exposition$diagnostics) &&
      identical(f(RT)$avertissements, y0$avertissements) && identical(o, y$donnees$resultat$observations)
  }, NA)
  pl <- plan_st(transition = RA)
  all(ok) && is.null(rf(construire_table(CAS_T[["segments distincts"]][[1L]], RT, pl))) &&
    identical(names(rf(construire_table(CAS_T[["naissances différentes"]][[1L]], RT, pl))$details$lignes),
              "tete_naissance_incoherente")
})
verifier("#190 critère 11 : rejouer_fiche() sur deux identifiants, deux modes, Kaplan-Meier compris : bilan sans écart, construction rejouée identique", {
  sx <- function(y) { y$execution <- NULL; y }
  all(vapply(c("milieu", "premier_inventaire"), function(mode) {
    x <- construire_table(BTR, RT, plan_st(mode, sup = BRUT3))
    r <- rejouer_fiche(BTR, lire_fiche(ecrire_fiche(x$fiche)))
    identical(x$fiche$unite_observation, "tete") && identical(sx(r$construction), sx(x)) &&
      all(r$bilan$verdict[1:8] == "conforme") && all(r$bilan$verdict[10:14] == "identique")
  }, NA))
})

# --- jeux simulés à plusieurs contrats par tête (critères 2 à 5 et 9) --------------------

PF_F <- list(mode = "uniforme_multi", n = 1000, proportion_hommes = 0.5, age_min = 30, age_max = 80,
             origine = D("2010-01-01"), loi_contrats = c(0.5, 0.3, 0.2))
GRILLES_F <- list(annuelle = G_C1, deux = G_C1[c(1L, 4L)])
JEUX_F <- lapply(GRAINES_FUSION[c("jeu_1", "jeu_2")], function(gr) simuler_portefeuille(LOI_C1, PF_F, PER_C1, gr))
ST_F <- lapply(GRAINES_FUSION[c("jeu_1", "jeu_2")], function(gr) lapply(GRILLES_F, function(g)
  sim_st(list(nom = "stocks_successifs", inventaires = g), gr, PF_F)))
R2_F <- c(RS_C1_SIM, id_contrat = "id_contrat")
RL_F <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
          date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
# Oracle : fenêtres par contrat (reconstituer()), réunies tête par tête par un
# parcours dans l'ordre des débuts, sans fonction du moteur ; une ligne par
# réunion, têtes en ordre croissant, sans identifiant (la recette des lignes
# ne réunit alors rien). Cause d'une réunion : deces si une de ses fenêtres
# finit par un décès à sa fin ; en_cours sans fin ; autre sinon (censure).
reunir <- function(st, g, mode) {
  w <- reconstituer(data.frame(id = st$id_contrat, t = st$type_ligne, di = st$date_inventaire, sx = st$sexe,
                               n = st$date_naissance, s = st$date_sortie, c = st$cause_sortie, stringsAsFactors = FALSE), g, mode)
  te <- st$id_tete[match(w$id, st$id_contrat)]
  a <- as.numeric(w$e); b <- as.numeric(w$s); b[w$c == "en_cours" | b > as.numeric(g[length(g)])] <- Inf
  ligne <- integer(0); deb <- fin <- numeric(0); dc <- logical(0); n <- 0L
  for (h in sort(unique(te))) {
    i <- which(te == h); i <- i[order(a[i])]; premier <- TRUE
    for (j in i) {
      est_dc <- w$c[j] == "deces" && is.finite(b[j])
      if (premier || a[j] > fin[n]) {
        n <- n + 1L; ligne[n] <- j; deb[n] <- a[j]; fin[n] <- b[j]; dc[n] <- est_dc
      } else if (b[j] > fin[n]) { fin[n] <- b[j]; dc[n] <- est_dc }
      else if (b[j] == fin[n]) dc[n] <- dc[n] || est_dc
      premier <- FALSE
    }
  }
  data.frame(sx = w$sx[ligne], n = w$n[ligne], e = structure(deb, class = "Date"),
             s = structure(ifelse(is.finite(fin), fin, NA), class = "Date"),
             c = ifelse(is.infinite(fin), "en_cours", ifelse(dc, "deces", "autre")), stringsAsFactors = FALSE)
}
verifier("#190 critère 2, oracle (identité exacte) : tables d'exposition et de brut en stocks à deux identifiants identical() à celles de la recette des lignes sur les fenêtres réunies dans le test ; deux jeux, grille annuelle et deux inventaires, deux modes, deux conventions, par_annee TRUE et FALSE", {
  e <- character(0); fen <- 0L
  for (k in names(ST_F)) for (g in names(GRILLES_F)) for (mode in c("premier_inventaire", "milieu")) {
    o <- reunir(ST_F[[k]][[g]], GRILLES_F[[g]], mode); fen <- fen + nrow(o)
    for (cv in c("plus_fine", "age_atteint_annee")) for (pa in c(FALSE, TRUE)) {
      x <- construire_table(ST_F[[k]][[g]], R2_F, plan_c1(TRUE, mode, cv, pa, GRILLES_F[[g]]))
      y <- construire_table(o, RL_C1[names(RL_C1) != "id_tete"], plan_c1(FALSE, mode, cv, pa, GRILLES_F[[g]]))
      if (!identical(x$etapes$exposition$resultat, y$etapes$exposition$resultat) ||
          !identical(x$etapes$brut$resultat, y$etapes$brut$resultat) ||
          !identical(x$etapes$exposition$diagnostics$fenetres, nrow(o)))
        e <- c(e, paste(k, g, mode, cv, pa))
    }
  }
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else fen > 4000L
})
verifier("#190 critères 3 et 4 : contre la recette des lignes sur le même jeu propre, cellule par cellule, décès égaux sous milieu, exposition en jours et décès au plus égaux sous premier_inventaire ; tetes, tetes_multi_contrats et tetes_presentes égaux aux décomptes du simulateur ; tetes_deces = décès comptés + deces_tetes_sans_fenetre", {
  e <- character(0); perdus <- 0L
  for (k in names(ST_F)) {
    tl <- construire_table(JEUX_F[[k]], RL_F, plan_c1(FALSE, "milieu", "plus_fine", FALSE, G_C1))$etapes$exposition$resultat$exposition
    for (g in names(GRILLES_F)) for (mode in c("premier_inventaire", "milieu")) {
      x <- construire_table(ST_F[[k]][[g]], R2_F, plan_c1(TRUE, mode, "plus_fine", FALSE, GRILLES_F[[g]]))
      ts <- x$etapes$exposition$resultat$exposition; dg <- x$etapes$exposition$diagnostics
      dc <- attr(ST_F[[k]][[g]], "simulation")$forme$decomptes; r <- x$etapes$donnees$diagnostics$releves
      i <- match(paste(ts$sexe, ts$age), paste(tl$sexe, tl$age))
      j <- match(paste(tl$sexe, tl$age), paste(ts$sexe, ts$age))
      # Une entrée imputée avant l'entrée réelle peut ouvrir une cellule de
      # plus que sous les lignes, sans décès.
      deces_l <- tl$evenements[i]; deces_l[is.na(i)] <- 0L
      cellules <- if (mode == "milieu") identical(ts$evenements, deces_l) && all(tl$evenements[is.na(j)] == 0L)
                  else !anyNA(i) && all(ts$evenements <= tl$evenements[i]) && all(ts$exposition_jours <= tl$exposition_jours[i])
      if (!cellules || !identical(r$tetes, dc$tetes) || !identical(r$tetes_multi_contrats, dc$tetes_multi_contrats) ||
          !identical(r$inventaires$tetes_presentes, dc$tetes_presentes) ||
          !identical(dc$tetes_deces, dg$evenements + dg$deces_tetes_sans_fenetre) ||
          (mode == "milieu" && dg$deces_tetes_sans_fenetre != 0L))
        e <- c(e, paste(k, g, mode))
      perdus <- perdus + dg$deces_tetes_sans_fenetre
    }
  }
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else perdus > 0L
})
verifier("#190 critère 9 (identité exacte) : lignes permutées : tables, relevés, diagnostics et avertissements identiques, base écrite à la main et jeu simulé, deux modes", {
  st <- ST_F$jeu_1$annuelle
  ok <- function(d, roles, pl) {
    x <- construire_table(d, roles, pl)
    # Permutation sans tirage : lignes impaires renversées, puis paires.
    n <- nrow(d); y <- construire_table(d[c(rev(seq(1L, n, 2L)), seq(2L, n, 2L)), ], roles, pl)
    all(vapply(c("exposition", "brut"), function(s) identical(x$etapes[[s]]$resultat, y$etapes[[s]]$resultat), NA)) &&
      identical(x$etapes$donnees$diagnostics, y$etapes$donnees$diagnostics) &&
      identical(x$etapes$exposition$diagnostics, y$etapes$exposition$diagnostics) && identical(x$avertissements, y$avertissements)
  }
  all(vapply(c("milieu", "premier_inventaire"), function(m)
    ok(BTR, RT, plan_st(m, sup = BRUT3)) && ok(st, R2_F, plan_c1(TRUE, m, "plus_fine", FALSE, G_C1)), NA))
})
verifier("#190 critère 5 : exposition totale sous milieu, écart relatif à la recette des lignes d'au plus 0,2 % (20 000 têtes, grille annuelle de onze dates, graine fixée)", {
  per <- list(debut = D("2015-01-01"), fin = D("2024-12-31")); g <- seq(D("2014-12-31"), D("2024-12-31"), by = "year")
  pf <- list(mode = "uniforme_multi", n = 20000, proportion_hommes = 0.5, age_min = 20, age_max = 75,
             origine = D("2005-01-01"), loi_contrats = c(0.5, 0.3, 0.2))
  total <- function(d, roles, pl) {
    pl$periode <- per; pl$etapes$brut$estimateurs <- "poisson"
    sum(construire_table(d, roles, pl)$etapes$exposition$resultat$exposition$exposition_centrale)
  }
  gr <- GRAINES_FUSION[["ecart"]]
  s <- total(simuler_portefeuille(LOI_C1, pf, per, gr, forme = list(nom = "stocks_successifs", inventaires = g)), R2_F,
             plan_c1(TRUE, "milieu", "plus_fine", FALSE, g))
  l <- total(simuler_portefeuille(LOI_C1, pf, per, gr), RL_F, plan_c1(FALSE, "milieu", "plus_fine", FALSE, g))
  ecart <- s / l - 1
  if (abs(ecart) <= 0.002) TRUE else sprintf("écart relatif : %.5f", ecart)
})

# --- exposition_lignes() sous les stocks (#216) ------------------------------------

# Contexte formé à la main, comme calculer_importance_exclusions() le forme
# (étape refusée sous les stocks : aucun appel réel). Toutes les lignes
# conservées en une fois, aucun sous-ensemble : sous deux identifiants,
# l'exposition d'un ensemble de contrats n'est pas la somme des leurs.
relue <- function(d, roles, pl) {
  x <- construire_table(d, roles, pl)
  rec <- tablexp:::deduire_recette(roles); ex <- pl$etapes$exposition
  ctx <- list(donnees = d, roles = roles,
              p = tablexp:::valeurs_parametres_donnees(pl$transition, pl$periode, pl$delai_declaration, pl$inventaires),
              recette = rec, conv = tablexp:::resoudre_convention(ex$convention, rec$convention_native),
              par_annee = ex$par_annee, entree_entre_inventaires = ex$entree_entre_inventaires,
              unite = x$etapes$donnees$resultat$unite_observation)
  t <- tablexp:::exposition_lignes(x$etapes$donnees$resultat$numeros_conserves, pl$segmentation, ctx)
  list(identique = identical(t, x$etapes$exposition$resultat$exposition), unite = ctx$unite,
       propagees = x$etapes$donnees$diagnostics$releves$lignes_exclues_par_propagation)
}
verifier("#216 (identité exacte) : exposition_lignes() de toutes les lignes conservées identical() à l'exposition de la construction, sous id_tete seul, id_contrat seul et les deux identifiants, deux modes, unités tête et contrat, bases écrites à la main et jeux simulés", {
  # Un contrat par tête sous id_tete seul ; plusieurs sous les deux autres.
  st <- ST_F$jeu_1
  R_K <- R2_F[names(R2_F) != "id_tete"]
  e <- character(0); unites <- character(0)
  for (mode in c("milieu", "premier_inventaire")) {
    cas <- list(tete_base = list(BS, RS, plan_st(mode)),
                tete_jeu = list(SIM_C1[[1L]], RS_C1_SIM, plan_c1(TRUE, mode, "plus_fine", FALSE, G_C1)),
                contrat_base = list(BS, RS_C, plan_st(mode)),
                contrat_jeu = list(st$annuelle, R_K, plan_c1(TRUE, mode, "plus_fine", FALSE, G_C1)),
                deux_base = list(BTR, RT, plan_st(mode)),
                deux_annuelle = list(st$annuelle, R2_F, plan_c1(TRUE, mode, "age_atteint_annee", TRUE, G_C1)),
                deux_inventaires = list(st$deux, R2_F, plan_c1(TRUE, mode, "plus_fine", FALSE, GRILLES_F$deux)))
    for (k in names(cas)) {
      r <- relue(cas[[k]][[1L]], cas[[k]][[2L]], cas[[k]][[3L]])
      unites <- c(unites, r$unite)
      if (!r$identique) e <- c(e, paste(k, mode))
    }
  }
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else setequal(unites, c("tete", "contrat"))
})
verifier("#216 avec exclusion et propagation (identité exacte) : mêmes déclarations d'identifiants et mêmes modes, au moins une ligne écartée par propagation dans chaque cas", {
  x <- modif("sx", "X", 1L)
  st <- ST_F$jeu_1$annuelle
  i <- which(st$id_contrat == st$id_contrat[anyDuplicated(st$id_contrat)])[1L]
  st$sexe[i] <- "X"
  e <- character(0)
  for (mode in c("milieu", "premier_inventaire")) {
    pl <- plan_c1(TRUE, mode, "plus_fine", FALSE, G_C1)
    pl$etapes$donnees$exclusions <- "sexe_hors_modalites"
    cas <- list(tete = list(x, RS, plan_st(mode, exclusions = "sexe_hors_modalites")),
                contrat = list(x, RS_C, plan_st(mode, exclusions = "sexe_hors_modalites")),
                deux = list(poser(4L, tt = NA), RT, plan_st(mode, exclusions = "id_tete_manquant")),
                deux_jeu = list(st, R2_F, pl))
    for (k in names(cas)) {
      r <- relue(cas[[k]][[1L]], cas[[k]][[2L]], cas[[k]][[3L]])
      if (!r$identique || !(r$propagees > 0L)) e <- c(e, paste(k, mode))
    }
  }
  if (length(e)) paste("écart :", paste(e, collapse = " | ")) else TRUE
})

# --- identifiants non ASCII d'encodage `unknown` (CSV UTF-8 lu par read.csv()) ; #190 ---

# Le tri radix des unités levait « Character encoding must be UTF-8, Latin-1
# or bytes » quand le premier identifiant était non ASCII et non marqué.
# Natures des attendus : ordre des octets, écrit à la main ; identités exactes.
NATIF_ID <- c(rawToChar(as.raw(c(0xc3, 0xa9))), rawToChar(as.raw(c(0xc3, 0xb6))))   # é, ö sans marque
base_id <- function(id) rbind(h_c(id[1L], 1:3, "2017-02-01", "rachat", tt = id[1L]),
                              h_c(id[2L], 1:2, "2016-05-01", "deces", tt = id[2L], seg = "b"),
                              h_c(id[3L], 2:3, tt = id[3L]), h_c(id[4L], 1:3, tt = id[4L], seg = "b"))
octets_id <- function(x) vapply(x, function(s) paste(charToRaw(s), collapse = ""), "", USE.NAMES = FALSE)
ROLES_ID <- list("deux identifiants" = RT, "id_tete seul" = RT[names(RT) != "id_contrat"],
                 "id_contrat seul" = RT[names(RT) != "id_tete"])
PLACES_ID <- list("en premier" = c(NATIF_ID[1L], "b", "a", NATIF_ID[2L]), "en second" = c("b", NATIF_ID[1L], "a", NATIF_ID[2L]))
UTF8_ID <- local({ f <- c("C.UTF-8", "C.utf8", "en_US.UTF-8", "fr_FR.UTF-8"); a <- Sys.getlocale("LC_CTYPE")
  on.exit(Sys.setlocale("LC_CTYPE", a)); Filter(function(l) nzchar(suppressWarnings(Sys.setlocale("LC_CTYPE", l))), f)[1L] })
sous_locale_id <- function(loc, expr) {
  a <- Sys.getlocale("LC_CTYPE"); on.exit(Sys.setlocale("LC_CTYPE", a)); Sys.setlocale("LC_CTYPE", loc); force(expr)
}
for (loc in c("C", UTF8_ID)) for (r in names(ROLES_ID)) for (k in names(PLACES_ID))
  verifier(sprintf("#190 identifiant accentué non marqué %s, %s, locale %s : unités dans l'ordre des octets, le même quel que soit l'ordre des lignes ; %s", k, r,
                   if (loc == "C") "C" else "UTF-8",
                   if (loc == "C") "construction refusée (chaine_codage_indetermine)" else "exposition et taux bruts de la base aux identifiants marqués UTF-8"),
           sous_locale_id(loc, {
    d <- base_id(PLACES_ID[[k]]); ro <- ROLES_ID[[r]]
    ordre <- function(x) octets_id(obs_t(x, ro)$observations$unite)
    ok <- all(vapply(list(d, d[rev(seq_len(nrow(d))), ], d[c(5:nrow(d), 1:4), ]), function(x)
      identical(ordre(x), c("61", "62", "c3a9", "c3b6")), NA))
    pl <- plan_st(sup = BRUT3)
    if (!ok) "ordre des unités"
    else if (loc == "C") leve_refus(construire_table(d, ro, pl), "chaine_codage_indetermine")
    else {
      m <- PLACES_ID[[k]]; Encoding(m) <- "UTF-8"
      x <- construire_table(d, ro, pl)$etapes; y <- construire_table(base_id(m), ro, pl)$etapes
      identical(x$exposition, y$exposition) && identical(x$brut, y$brut)
    }
  }))
verifier("#190 identifiants mêlant latin-1 marqué et UTF-8 marqué (valeur écrite à la main) : ordre des octets reçus, sans conversion (€ e2 82 ac avant é latin-1 e9), trois déclarations d'identifiants, deux ordres de lignes", {
  l1 <- rawToChar(as.raw(0xe9)); Encoding(l1) <- "latin1"
  d <- base_id(c(l1, "\u20ac", "a", "b"))
  all(vapply(ROLES_ID, function(ro) all(vapply(list(d, d[rev(seq_len(nrow(d))), ]), function(x)
    identical(octets_id(obs_t(x, ro)$observations$unite), c("61", "62", "e282ac", "e9")), NA)), NA))
})
