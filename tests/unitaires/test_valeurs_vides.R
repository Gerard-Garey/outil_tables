# -----------------------------------------------------------------------------
#  tests/unitaires/test_valeurs_vides.R : segment, identifiant de tête et
#  identifiant de contrat vides, lus comme manquants (issue #569 ;
#  spécification d'actuary-approfondi,
#  docs/recherche/2026-12-25-b74-specification-actuary.md, § 4.1, § 5.3 et
#  § 9 ; ADR 0016, annotation du 25/12/2026, (f) ; M1218, M1219, M1223, M1225)
#
#  Une valeur vide est une chaîne sans caractère, ou faite des seuls espaces
#  U+0020 ; un facteur se lit par ses libellés, niveau NA compris. Objets
#  éprouvés, par construire_table() sous les trois recettes : motifs refusés,
#  jours et événements après exclusion, étape importance_exclusions.
#  Attendus : valeurs calculées à la main (événements, jours, numéros de
#  ligne) ; identité exacte avec la base dont les valeurs vides sont NA.
# -----------------------------------------------------------------------------

D <- as.Date
SEG <- "segment_manquant"
TET <- "id_tete_manquant"
CON <- "id_contrat_manquant"
TOD <- "tete_observee_apres_deces"
RACHAT <- c("en_cours", "rachat")
VIDE <- D(character(0))
attrape <- function(expr) tryCatch(expr, refus_tablexp = function(r) r)
plan <- function(exclusions = character(0), segmentation = "segment", transition = c("vivant", "deces"), importance = FALSE) {
  p <- list(transition = list(depart = transition[1L], arrivee = transition[2L]),
            periode = list(debut = D("2020-01-01"), fin = D("2022-12-31")), delai_declaration = 0, segmentation = segmentation,
            validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = character(0)),
            etapes = list(donnees = list(exclusions = exclusions), exposition = list(convention = "plus_fine", par_annee = FALSE)))
  if (importance) p$etapes$importance_exclusions <- list(niveau = 0.95)
  p
}

# --- jeux ------------------------------------------------------------------------

# Lignes : A, décès de T1 le 01/03/2021 ; B, second contrat de T1 ; C, T2.
ROLES <- c(id_contrat = "contrat", id_tete = "tete", date_naissance = "naissance", date_entree = "entree",
           date_sortie = "sortie", cause_sortie = "cause", segment = "segment")
L3 <- data.frame(contrat = c("A", "B", "C"), tete = c("T1", "T1", "T2"),
                 naissance = D(c("1950-05-05", "1950-05-05", "1960-01-01")), entree = D("2019-01-01"),
                 sortie = D(c("2021-03-01", NA, NA)), cause = c("deces", "en_cours", "en_cours"), segment = "a",
                 stringsAsFactors = FALSE)
# Trois contrats de trois têtes, en cours sur toute la période (1 096 jours chacun).
L0 <- transform(L3, tete = c("T1", "T2", "T3"), sortie = D(NA), cause = "en_cours")
# Agrégats : trois cellules de 10 années, d'âges 60, 60 et 61.
ROLES_AG <- c(age = "age", segment = "segment", exposition_centrale = "ec", evenements = "d")
AG <- data.frame(age = c(60, 60, 61), segment = c("a", "b", "a"), ec = 10, d = c(1, 0, 2), stringsAsFactors = FALSE)
# Stocks : contrats A (1 à 3) et B (4 à 7) de T1, C (8 à 11) de T2.
GI <- D(c("2019-12-31", "2020-12-31", "2021-12-31", "2022-12-31"))
ROLES_ST <- c(ROLES[names(ROLES) != "date_entree"], type_ligne = "type", date_inventaire = "inv")
ST <- data.frame(contrat = rep(c("A", "B", "C"), c(3L, 4L, 4L)), tete = rep(c("T1", "T2"), c(7L, 4L)),
                 type = c("inventaire", "inventaire", "evenement", rep("inventaire", 8L)), inv = c(GI[1:2], D(NA), GI, GI),
                 naissance = D(rep(c("1950-05-05", "1960-01-01"), c(7L, 4L))),
                 sortie = D(replace(rep(NA_character_, 11L), 3L, "2021-03-01")),
                 cause = replace(rep(NA_character_, 11L), 3L, "deces"), segment = "a", stringsAsFactors = FALSE)
JEUX <- list(lignes = list(d = L0, roles = ROLES, plan = plan),
             agregats = list(d = AG, roles = ROLES_AG, plan = function(...) {
               p <- plan(...); p$etapes$exposition$convention <- "dernier_anniversaire"; p }),
             stocks = list(d = ST[8:11, ], roles = ROLES_ST, plan = function(...) {
               p <- plan(...); p$inventaires <- GI; p$etapes$exposition$entree_entre_inventaires <- "milieu"; p }))
construire <- function(jeu, d, ...) attrape(construire_table(d, JEUX[[jeu]]$roles, JEUX[[jeu]]$plan(...)))
avec <- function(d, col, i, valeur) { d[[col]][i] <- valeur; d }
# « refus <motif> (<lignes>), … » ou « <événements>, <jours> ».
issue <- function(x) {
  if (inherits(x, "refus_tablexp")) {
    l <- x$details$lignes
    return(paste("refus", if (is.list(l)) paste0(names(l), " (", vapply(l, paste, "", collapse = ", "), ")", collapse = " ; ") else x$motif))
  }
  e <- x$etapes$exposition$resultat$exposition
  paste0(sum(e$evenements), ", ", sum(e$exposition_jours))
}
egal <- function(lu, attendu) if (identical(lu, attendu)) TRUE else paste(lu, collapse = " | ")
segments <- function(x) sort(unique(as.character(x$etapes$exposition$resultat$exposition$segment)))
# Même construction, ou même refus, avec la valeur vide et avec NA.
comme_na <- function(a, b) {
  if (inherits(a, "refus_tablexp") || inherits(b, "refus_tablexp"))
    return(identical(unclass(a)[c("message", "details")], unclass(b)[c("message", "details")]))
  identical(a$etapes, b$etapes) && identical(a$avertissements, b$avertissements)
}

# --- segment (V1 à V4, M1225, facteur à niveau NA) -----------------------------------

# Ligne 2 sans segment : chaîne vide, espaces, facteur à niveau vide, facteur
# dont NA est un niveau (code non NA).
SANS <- list("chaîne vide" = function(s) replace(s, 2L, ""), "trois espaces" = function(s) replace(s, 2L, "   "),
             "facteur, niveau vide" = function(s) factor(replace(s, 2L, "")),
             "facteur, niveau de trois espaces" = function(s) factor(replace(s, 2L, "   ")),
             "facteur, niveau NA" = function(s) addNA(factor(replace(s, 2L, NA))))
for (j in names(JEUX)) for (s in names(SANS))
  verifier(sprintf("#569 V1, recette %s, segment %s (valeur écrite à la main) : refus segment_manquant, ligne 2, que la segmentation l'emploie ou non", j, s), {
    d <- JEUX[[j]]$d; d$segment <- SANS[[s]](d$segment)
    lu <- c(issue(construire(j, d)), issue(construire(j, d, segmentation = character(0))))
    if (identical(s, "facteur, niveau NA") && anyNA(unclass(d$segment))) "le code est NA" else egal(lu, rep("refus segment_manquant (2)", 2L))
  })
verifier("#569 V2 (valeur calculée à la main) : segments a, b et sans valeur, segment_manquant exclu : 2 192 jours sur 3 288, segments a et b, données et niveaux du facteur non modifiés ; hors de la segmentation, même exclusion", {
  e <- character(0)
  for (s in list(factor(c("a", "b", "")), c("a", "b", ""), c("a", "b", "  "), addNA(factor(c("a", "b", NA))))) {
    d <- L0; d$segment <- s
    x <- construire("lignes", d, SEG)
    ok <- identical(issue(x), "0, 2192") && identical(segments(x), c("a", "b")) &&
      identical(x$etapes$donnees$resultat$lignes_conservees$segment, s[1:2]) &&
      identical(x$etapes$donnees$resultat$lignes_exclues, list(segment_manquant = 3L)) &&
      identical(issue(construire("lignes", d, SEG, character(0))), "0, 2192")
    if (!ok) e <- c(e, deparse(s))
  }
  if (length(e)) paste(e, collapse = " ; ") else TRUE
})
verifier("#569 V3, agrégats (valeur écrite à la main) : deux cellules de même âge, au segment vide, d'espaces ou à niveau NA : refus segment_manquant seul ; exclues, sans cellule_dupliquee", {
  e <- character(0)
  for (s in list(c("", "", "a"), c("", "  ", "a"), factor(c("", "", "a")), addNA(factor(c(NA, NA, "a"))))) {
    d <- AG; d$segment <- s
    x <- construire("agregats", d, SEG)
    if (!identical(issue(construire("agregats", d)), "refus segment_manquant (1, 2)") || inherits(x, "refus_tablexp") ||
        !identical(sum(x$etapes$exposition$resultat$exposition$evenements), 2L)) e <- c(e, deparse(s))
  }
  if (length(e)) paste(e, collapse = " ; ") else TRUE
})
verifier("#569 V4 (valeur écrite à la main) : \" a\", \"a \", \"NA\", espace insécable, U+FEFF en tête, entier : admis, aucune chaîne rognée ni réécrite", {
  e <- character(0)
  for (s in list(c(" a", "a ", "a"), c("NA", "a", "b"), c("\u00a0", "a", "b"), c("\ufeffa", "a", "b"), 1:3)) {
    d <- L0; d$segment <- s
    x <- construire("lignes", d)
    v <- unique(x$etapes$exposition$resultat$exposition$segment)
    if (!identical(issue(x), "0, 3288") || !setequal(v, s) || length(v) != 3L) e <- c(e, deparse(s))
  }
  if (length(e)) paste(e, collapse = " ; ") else TRUE
})
verifier("#569 facteur, niveaux inutilisés \"\" et NA (valeur calculée à la main) : non jugés, sous les trois recettes ; observations : facteur et niveaux d'origine", {
  lu <- vapply(names(JEUX), function(j) {
    d <- JEUX[[j]]$d; d$segment <- factor(d$segment, levels = c("a", "b", "", NA), exclude = NULL)
    x <- construire(j, d); y <- construire(j, JEUX[[j]]$d)
    if (inherits(x, "refus_tablexp")) x$motif
    else as.character(identical(segments(x), segments(y)) &&
                      identical(attributes(x$etapes$donnees$resultat$observations$segment), attributes(d$segment)) &&
                      identical(x$etapes$exposition$resultat$exposition$evenements, y$etapes$exposition$resultat$exposition$evenements))
  }, "")
  egal(unname(lu), rep("TRUE", 3L))
})
verifier("#569 facteur à niveau NA exclu (identité exacte) : fiche rejouée, même table d'exposition", {
  d <- L0; d$segment <- addNA(factor(c("a", "b", NA)))
  x <- construire("lignes", d, SEG)
  y <- rejouer_fiche(d, x$fiche)
  inherits(y, "rejeu") && identical(y$construction$etapes$exposition$resultat, x$etapes$exposition$resultat)
})
verifier("#569 segment vide d'une autre ligne de la tête (valeur calculée à la main) : une modalité et une valeur vide ne font ni tete_segment_incoherent, ni unite_segment_incoherent", {
  l <- transform(L0, tete = c("T1", "T1", "T2"), naissance = L3$naissance)
  egal(c(issue(construire("lignes", avec(l, "segment", 2L, ""))), issue(construire("lignes", avec(l, "segment", 2L, ""), SEG)),
         issue(construire("stocks", avec(ST[8:11, ], "segment", 2L, "")))),
       c("refus segment_manquant (2)", "0, 2192", "refus segment_manquant (2)"))
})

# --- identifiants (I1 à I3) -------------------------------------------------------------

CAS <- list(
  list("I1", "lignes", avec(L3, "tete", 1:2, ""), character(0), "refus id_tete_manquant (1, 2)"),
  list("I1, exclu", "lignes", avec(L3, "tete", 1:2, ""), TET, "0, 1096"),
  list("I1, vide et espaces", "lignes", avec(L3, "tete", 1:2, c("", " ")), TET, "0, 1096"),
  list("I1, une ligne sans tête, l'autre relue", "lignes", avec(L3, "tete", 1L, ""), TET, "0, 2192"),
  list("I2", "lignes", avec(L0, "contrat", 1:2, ""), character(0), "refus id_contrat_manquant (1, 2)"),
  list("I2, exclu", "lignes", avec(L0, "contrat", 1:2, ""), CON, "0, 1096"),
  # Décès conservé (A) ; deux lignes relues à contrat vide, un décès puis une
  # présence postérieure : elles ne forment pas un contrat, le décès de l'une ne
  # fait pas taire l'autre (relire_deces_tetes()). De même sous les stocks.
  list("I2, contrats vides relus", "lignes", avec(L3[c(1L, 1L, 2L), ], "contrat", 2:3, ""), CON,
       "refus tete_observee_apres_deces (1)"),
  list("stocks, contrats vides relus", "stocks", avec(ST[c(1:3, 3L, 6L, 8:11), ], "contrat", 4:5, ""), CON,
       "refus tete_observee_apres_deces (1, 2, 3)"),
  list("I3", "stocks", avec(ST, "contrat", 3L, ""), character(0),
       "refus id_contrat_manquant (3) ; sortie_non_renseignee (1, 2) ; tete_observee_apres_deces (4, 5, 6, 7)"),
  list("I3, contrats A et B vides, exclus", "stocks", avec(ST, "contrat", 1:7, ""), CON, "0, 1096"),
  list("I3, tête vide", "stocks", avec(ST, "tete", 1:7, ""), character(0), "refus id_tete_manquant (1, 2, 3, 4, 5, 6, 7)"),
  # Aucune propagation d'un identifiant vide à un autre : la ligne 1 porte un autre motif.
  list("stocks, deux inventaires du même jour à contrat vide", "stocks", avec(ST[c(8:11, 8L, 8L), ], "contrat", 5:6, " "),
       character(0), "refus id_contrat_manquant (5, 6)"))
for (k in CAS)
  verifier(sprintf("#569 %s, exclusion %s (valeur calculée à la main ; identité exacte avec NA) : %s", k[[1L]], paste(k[[4L]], collapse = ", "), k[[5L]]), {
    na <- k[[3L]]
    for (r in c("tete", "contrat")) na[[r]][!grepl("[^ ]", na[[r]])] <- NA
    x <- construire(k[[2L]], k[[3L]], k[[4L]])
    if (!identical(issue(x), k[[5L]])) issue(x) else if (comme_na(x, construire(k[[2L]], na, k[[4L]]))) TRUE else "différent de NA"
  })
# Fiche de L0, sans valeur vide ; seule l'empreinte des données y est remplacée
# par celle de la base rejouée, sans quoi le rejeu s'arrête à cette empreinte.
for (k in list(c("segment", SEG), c("tete", TET), c("contrat", CON)))
  verifier(sprintf("#569 rejouer_fiche(), colonne %s vide ou d'espaces, ligne 2 (valeur écrite à la main) : refus %s ; même refus que construire_table()", k[1L], k[2L]), {
    f <- construire("lignes", L0)$fiche
    sain <- inherits(attrape(rejouer_fiche(L0, f)), "rejeu")
    lu <- vapply(c("", "  "), function(v) {
      d <- avec(L0, k[1L], 2L, v)
      g <- f; g$empreintes$donnees <- tablexp:::empreinte_donnees(d, ROLES)
      x <- attrape(rejouer_fiche(d, g))
      if (!inherits(x, "refus_tablexp")) "aucun refus"
      else if (!comme_na(x, construire("lignes", d))) "différent de construire_table()" else issue(x)
    }, "", USE.NAMES = FALSE)
    if (!sain) "fiche saine non rejouée" else egal(lu, rep(sprintf("refus %s (2)", k[2L]), 2L))
  })
JEUX$stocks_tete <- list(roles = ROLES_ST[names(ROLES_ST) != "id_contrat"], plan = JEUX$stocks$plan)
verifier("#569 stocks à id_tete seul (valeur calculée à la main) : tête vide, refus id_tete_manquant seul ; exclue, 1 096 jours ; deux inventaires du même jour sans tête, aucun inventaire_duplique", {
  d <- avec(ST[-(4:7), ], "tete", 1:3, "")
  egal(c(issue(construire("stocks_tete", d)), issue(construire("stocks_tete", d, TET)),
         issue(construire("stocks_tete", avec(ST[c(8:11, 8L, 8L), ], "tete", 5:6, "")))),
       c("refus id_tete_manquant (1, 2, 3)", "0, 1096", "refus id_tete_manquant (5, 6)"))
})

# --- lectures après exclusion ---------------------------------------------------------------

# Lignes 1 et 2 : rachats sans identifiant de tête ; 3 : rachat de T9, dont le
# contrat est vide ; 4 : T9 conservée ; 5 : segment vide de T9, conservée par 4.
IMP <- data.frame(contrat = c("A", "B", "", "D", "E", "F"), tete = c("", " ", "T9", "T9", "T9", "T8"),
                  naissance = D("1950-05-05"), entree = D(c(rep("2019-01-01", 3L), "2020-07-01", "2019-01-01", "2019-01-01")),
                  sortie = D(c("2021-03-01", "2021-04-01", "2020-07-01", NA, NA, NA)),
                  cause = c("rachat", "rachat", "rachat", "en_cours", "en_cours", "en_cours"),
                  segment = c("a", "a", "a", "a", "", "a"), stringsAsFactors = FALSE)
IMP_NA <- within(IMP, { contrat[3L] <- NA; tete[1:2] <- NA; segment[5L] <- NA })
imp <- function(d, transition) construire("lignes", d, c(CON, TET, SEG), character(0), transition, TRUE)
verifier("#569 importance_exclusions, unité contrat (valeur écrite à la main ; identité exacte avec NA) : lignes 1 et 2 sans identifiant de tête, aucune tête formée d'une valeur vide", {
  x <- imp(IMP, RACHAT); e <- x$etapes$importance_exclusions$resultat$evenements_declares
  egal(c(unlist(e[e$ensemble == "total", c("evenement_dans_fenetre", "tetes_evenement_dans_fenetre", "lignes_evenement_sans_identifiant_tete")],
                use.names = FALSE), comme_na(x, imp(IMP_NA, RACHAT))), c(3L, 1L, 2L, 1L))
})
verifier("#569 importance_exclusions, unité tête (identité exacte avec NA ; valeur écrite à la main) : la ligne au segment vide de T9, réintégrée, ne rend pas la tête incohérente, segment employé par la segmentation", {
  f <- function(d) construire("lignes", d, c(CON, TET, SEG), "segment", c("vivant", "deces"), TRUE)
  x <- f(IMP); r <- x$etapes$importance_exclusions$resultat$retraits
  r <- r[r$ensemble == SEG & r$niveau == "A", ]
  egal(c(r$tetes_touchees, r$tetes_indeterminees, comme_na(x, f(IMP_NA))), c(1L, 0L, 1L))
})
verifier("#569 avertir_deces_sans_date(), appel direct (valeur écrite à la main) : lignes sans identifiant de tête, vide ou d'espaces, données pour conservées : aucune tête formée", {
  d <- avec(avec(L3, "sortie", 1L, D(NA)), "tete", 1:2, "")
  a <- function(d) nrow(tablexp:::avertir_deces_sans_date(tablexp:::avertissements_vides(), d, ROLES, 2:3))
  egal(c(a(d), a(avec(d, "tete", 1:2, " ")), a(avec(d, "tete", 1:2, "T1"))), c(0L, 0L, 1L))
})
verifier("#569 lire_sans_vide() (valeur écrite à la main) : codages mêlés sans erreur, seules les valeurs vides changées ; nombre inchangé ; rôle non déclaré, NULL", {
  b <- "\xe9"; Encoding(b) <- "bytes"; l <- "\xe9"; Encoding(l) <- "latin1"
  v <- c(b, l, "\u00e9", "z\xff", "", "  ", NA, "\t", "a b")
  f <- function(x) tablexp:::lire_sans_vide(list(k = x), c(segment = "k"), "segment")
  r <- f(v)
  identical(which(is.na(r)), 5:7) && identical(Encoding(r)[-(5:7)], Encoding(v)[-(5:7)]) &&
    identical(lapply(r[-(5:7)], charToRaw), lapply(v[-(5:7)], charToRaw)) &&
    identical(f(c(1, NA)), c(1, NA)) && is.null(tablexp:::lire_sans_vide(list(k = v), c(segment = "k"), "id_tete"))
})
verifier("#569 chaîne « bytes », « é », valeur vide et espaces dans une même colonne (valeur écrite à la main) : segment, id_tete, id_contrat, character et facteur, refus nommé chaine_codage_bytes, aucune erreur R", {
  b <- "z\xe9"; Encoding(b) <- "bytes"; l <- "\xe9\xe9"; Encoding(l) <- "latin1"
  f <- function(col, v) { d <- L0[rep(1:3, length.out = length(v)), ]; d$contrat <- LETTERS[seq_along(v)]; d[[col]] <- v
                          motif_lu <- construire("lignes", d, c(SEG, TET, CON)); paste(motif_lu$module, motif_lu$motif) }
  v <- c("", b, "\u00e9", "  ", l, "a")
  egal(c(f("segment", v), f("segment", factor(1:6, labels = v)), f("tete", v), f("contrat", v)), rep("rapport chaine_codage_bytes", 4L))
})
verifier("#569 libellés des trois motifs (texte de la spécification, § 4.1)", {
  identical(unname(tablexp:::LIBELLES_MOTIFS[c(CON, TET, SEG)]),
            c("identifiant de contrat manquant ou vide", "identifiant de tête manquant ou vide",
              "segment manquant ou vide (rôle segment déclaré)"))
})
