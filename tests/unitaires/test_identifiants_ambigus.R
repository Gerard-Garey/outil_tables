# -----------------------------------------------------------------------------
#  tests/unitaires/test_identifiants_ambigus.R : identifiants de tête et de
#  contrat à caractère de commande, ou qui ne diffèrent que par des espaces de
#  bord (issue #642 ; spécification d'actuary-approfondi,
#  docs/recherche/2026-12-26-b75-specification-642-actuary.md, § 7, cas K1 à
#  K33, et § 9, Q1, option (a), décision du mainteneur du 26/12/2026 ; M1234,
#  M1238)
#
#  Les deux refus sont posés par controler_roles() : base entière, sans règle
#  d'exclusion, pour construire_table() et rejouer_fiche(). Un espace de bord
#  sans ambiguïté n'est que signalé ; aucun identifiant n'est réécrit. Un
#  identifiant fait des seuls espaces, insécables compris, est manquant. Attendus :
#  valeurs calculées à la main (événements, jours, numéros de ligne) et textes
#  de la spécification.
# -----------------------------------------------------------------------------

D <- as.Date
SEG <- "segment_manquant"
TET <- "id_tete_manquant"
CON <- "id_contrat_manquant"
TOD <- "tete_observee_apres_deces"
CMD <- "identifiant_caractere_de_controle"
AMB <- "identifiants_ambigus"
AVERT <- "identifiant_espace_de_bord"
VIDE <- D(character(0))
attrape <- function(expr) tryCatch(expr, refus_tablexp = function(r) r)
egal <- function(lu, attendu) if (identical(lu, attendu)) TRUE else paste(lu, collapse = " | ")
avec <- function(d, col, i, valeur) { d[[col]][i] <- valeur; d }
latin1 <- function(x) { Encoding(x) <- "latin1"; x }
octets <- function(x) { Encoding(x) <- "bytes"; x }
plan <- function(exclusions = character(0), convention = "plus_fine")
  list(transition = list(depart = "vivant", arrivee = "deces"),
       periode = list(debut = D("2020-01-01"), fin = D("2022-12-31")), delai_declaration = 0, segmentation = "segment",
       validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = character(0)),
       etapes = list(donnees = list(exclusions = exclusions), exposition = list(convention = convention, par_annee = FALSE)))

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
# Contrat A, clos par le décès de T1, saisi deux fois ; C, T2.
LD <- L3[c(1L, 1L, 3L), ]
# Stocks : contrats A (1 à 3) et B (4 à 7) de T1, C (8 à 11) de T2 ; ST_A : sans B.
GI <- D(c("2019-12-31", "2020-12-31", "2021-12-31", "2022-12-31"))
ROLES_ST <- c(ROLES[names(ROLES) != "date_entree"], type_ligne = "type", date_inventaire = "inv")
ST <- data.frame(contrat = rep(c("A", "B", "C"), c(3L, 4L, 4L)), tete = rep(c("T1", "T2"), c(7L, 4L)),
                 type = c("inventaire", "inventaire", "evenement", rep("inventaire", 8L)), inv = c(GI[1:2], D(NA), GI, GI),
                 naissance = D(rep(c("1950-05-05", "1960-01-01"), c(7L, 4L))),
                 sortie = D(replace(rep(NA_character_, 11L), 3L, "2021-03-01")),
                 cause = replace(rep(NA_character_, 11L), 3L, "deces"), segment = "a", stringsAsFactors = FALSE)
ST_A <- ST[-(4:7), ]
plan_stocks <- function(...) {
  p <- plan(...); p$inventaires <- GI; p$etapes$exposition$entree_entre_inventaires <- "milieu"; p
}
JEUX <- list(lignes = list(roles = ROLES, plan = plan), stocks = list(roles = ROLES_ST, plan = plan_stocks),
             stocks_tete = list(roles = ROLES_ST[names(ROLES_ST) != "id_contrat"], plan = plan_stocks))
construire <- function(jeu, d, ...) attrape(construire_table(d, JEUX[[jeu]]$roles, JEUX[[jeu]]$plan(...)))
lignes <- function(d, ...) construire("lignes", d, ...)
exposition <- function(x) {
  e <- x$etapes$exposition$resultat$exposition
  paste0(sum(e$evenements), ", ", sum(e$exposition_jours))
}
# « <motif> <rôle, ou motif de ligne> (<lignes>) ; … », ou « <événements>, <jours> »,
# suivi des nombres de l'avertissement ; motif seul pour un refus d'un autre objet.
issue <- function(x) {
  if (inherits(x, "refus_tablexp")) {
    l <- x$details$lignes
    if (!is.list(l)) return(x$motif)
    return(paste(x$motif, paste0(names(l), " (", vapply(l, paste, "", collapse = ", "), ")", collapse = " ; ")))
  }
  a <- x$avertissements[x$avertissements$code == AVERT, ]
  paste0(exposition(x), if (nrow(a)) paste0(" ; avertissement ", paste(a$nombre, collapse = " puis ")))
}
textes <- function(x) x$avertissements$message[x$avertissements$code == AVERT]

# --- cas K1 à K33 -------------------------------------------------------------------

AMB12 <- paste(AMB, "id_tete (1, 2)")
CMD2 <- paste(CMD, "id_tete (2)")
UTF8 <- isTRUE(l10n_info()[["UTF-8"]])
CAS <- list(
  list("K1, tabulation finale", "lignes", avec(L3, "tete", 2L, "T1\t"), character(0), CMD2),
  list("K2, saut de ligne, contrat", "lignes", avec(L0, "contrat", 3L, "C\n"), character(0), paste(CMD, "id_contrat (3)")),
  list("K3, exclusions sans effet", "lignes", avec(L3, "tete", 2L, "T1\t"), c(TET, TOD), CMD2),
  list("K4, deux rôles, CR et U+2028", "lignes", avec(avec(L0, "contrat", 3L, "C\r"), "tete", 1L, "T1\u2028"), character(0),
       paste(CMD, "id_contrat (3) ; id_tete (1)")),
  list("K5, espace final", "lignes", avec(L3, "tete", 2L, "T1 "), character(0), AMB12),
  list("K6, espace initial", "lignes", avec(L3, "tete", 2L, " T1"), character(0), AMB12),
  list("K7, U+00A0 final", "lignes", avec(L3, "tete", 2L, "T1\u00a0"), character(0), AMB12),
  list("K8, exclusions sans effet", "lignes", avec(L3, "tete", 2L, "T1 "), c(TET, TOD), AMB12),
  list("K9, décès sur une ligne exclue", "lignes", avec(avec(L3, "tete", 2L, "T1 "), "segment", 1L, NA), SEG, AMB12),
  list("K10, contrat en double", "lignes", avec(LD, "contrat", 2L, "A "), character(0), paste(AMB, "id_contrat (1, 2)")),
  list("K11, largeur fixe", "lignes", avec(L0, "tete", 1:3, c("T1 ", "T2 ", "T33")), character(0), "0, 3288 ; avertissement 2"),
  list("K12, espace interne et casse", "lignes", avec(L0, "tete", 1:3, c("T1", "T 1", "t1")), character(0), "0, 3288"),
  list("K13, valeurs vides exclues", "lignes", avec(L0, "tete", 1:3, c("", " ", "T3")), TET, "0, 1096"),
  list("K14, latin-1 à espace et UTF-8", "lignes", avec(L3, "tete", 1:2, c(latin1("\xe9 "), "\u00e9")), character(0), AMB12),
  list("K15, octet latin-1 0x85, imprimable", "lignes", avec(L0, "tete", 1L, latin1("\x85")), character(0), "0, 3288"),
  list("K16, chaîne « bytes » et espace", "lignes", avec(L3, "tete", 1:2, c(octets("z\xe9"), "a ")), character(0),
       "chaine_codage_bytes"),
  list("K17, chaîne « bytes » et tabulation", "lignes", avec(L3, "tete", 1:2, c(octets("z\xe9"), "a\t")), character(0), CMD2),
  list("K18, caractère de commande avant ambiguïté", "lignes", avec(avec(L3, "tete", 2L, "T1 "), "contrat", 3L, "C\t"),
       character(0), paste(CMD, "id_contrat (3)")),
  list("K19, segment avant identifiants", "lignes", avec(avec(L3, "tete", 2L, "T1\t"), "segment", 1L, "a\t"), character(0),
       "segment_caractere_de_controle"),
  list("K20, stocks, second contrat", "stocks", avec(ST, "tete", 4:7, "T1 "), character(0), paste(AMB, "id_tete (1, 2, 3, 4, 5, 6, 7)")),
  list("K21, stocks, contrat de l'événement", "stocks", avec(ST_A, "contrat", 3L, "A "), "sortie_non_renseignee",
       paste(AMB, "id_contrat (1, 2, 3)")),
  list("K22, stocks à id_tete seul", "stocks_tete", avec(ST_A, "tete", 3L, "T1 "), character(0), paste(AMB, "id_tete (1, 2, 3)")),
  list("K23, avertissement sur les lignes reçues", "lignes", avec(avec(L0, "tete", 1:2, c("T1 ", "T2 ")), "segment", 1L, NA), SEG,
       "0, 2192 ; avertissement 2"),
  list("K24, U+200B", "lignes", avec(L0, "tete", 1L, "T1\u200b"), character(0), "0, 3288"),
  list("K25, têtes entières", "lignes", transform(L0, tete = 1:3), character(0), "0, 3288"),
  list("K26, deux rôles", "lignes", avec(avec(L0, "tete", 1L, "T1 "), "contrat", 1:2, c(" A", " B")), character(0),
       "0, 3288 ; avertissement 2 puis 1"),
  list("K29, espace interne et espace final", "lignes", avec(L0, "tete", 1:2, c("T 1 ", "T1")), character(0),
       "0, 3288 ; avertissement 1"),
  list("K30, chaîne « bytes » et ambiguïté non ASCII", "lignes", avec(L3, "tete", 1:3, c(octets("z\xe9"), "\u00e9 ", "\u00e9")),
       character(0), paste(AMB, "id_tete (2, 3)")),
  list("K31, octets invalides", "lignes", avec(L0, "tete", 1:2, c("z\xff ", "z\xff")), character(0),
       if (UTF8) "chaine_non_utf8" else "chaine_codage_indetermine"),
  list("K32, latin-1 à 0xA0 et UTF-8", "lignes", avec(L3, "tete", 1:2, c(latin1("\xe9\xa0"), "\u00e9")), character(0), AMB12),
  list("K33, chaîne « bytes » et espace non ASCII", "lignes", avec(L0, "tete", 1:2, c(octets("z\xe9 "), "\u00e9 ")), character(0),
       "chaine_codage_bytes"),
  list("trois écritures", "lignes", avec(L0, "contrat", 1:3, c("A", "A ", " A")), character(0), paste(AMB, "id_contrat (1, 2, 3)")),
  list("deux rôles ambigus", "lignes", avec(avec(L3, "tete", 2L, "T1 "), "contrat", 2:3, c("B", " B")), character(0),
       paste(AMB, "id_contrat (2, 3) ; id_tete (1, 2)")),
  # Une tête, deux contrats en cours : un identifiant sur deux lignes.
  list("un identifiant à espace sur deux lignes", "lignes", avec(L0, "tete", 1:2, "T1 "), character(0), "0, 2192 ; avertissement 1"),
  list("facteur", "lignes", transform(L3, tete = factor(c("T1", "T1 ", "T2"))), character(0), "type_incompatible"),
  # Voisins de Q1 : un autre caractère que l'espace suffit à faire un identifiant ;
  # le segment garde sa règle (U+0020 seul).
  list("U+00A0 et U+200B", "lignes", avec(L0, "tete", 1L, "\u00a0\u200b"), character(0), "0, 3288 ; avertissement 1"),
  list("U+00A0 et tabulation", "lignes", avec(L0, "tete", 1L, "\u00a0\t"), character(0), paste(CMD, "id_tete (1)")),
  list("segment à U+00A0 seul", "lignes", avec(L0, "segment", 1L, "\u00a0"), character(0), "0, 3288"))
# Avertissement que R émet en chargeant sous la locale C une fonction d'un paquet
# installé en UTF-8, au premier emploi : étranger au cas éprouvé.
CHARGEMENT <- "^strings not representable in native encoding"
for (k in CAS)
  verifier(sprintf("#642 %s, exclusions « %s » (valeur calculée à la main) : %s ; aucun warning() de R", k[[1L]], paste(k[[4L]], collapse = ", "), k[[5L]]), {
    w <- character(0)
    lu <- withCallingHandlers(issue(construire(k[[2L]], k[[3L]], k[[4L]])),
                              warning = function(e) {
                                if (!grepl(CHARGEMENT, conditionMessage(e))) w <<- c(w, conditionMessage(e))
                                invokeRestart("muffleWarning")
                              })
    egal(c(lu, w), k[[5L]])
  })
# Identifiant fait des seuls espaces (§ 9, Q1, option (a)) : même issue que NA.
NBSP <- "\u00a0"
SANS <- list(
  list("deux têtes", "lignes", avec(L0, "tete", 1:2, NBSP), character(0), "ligne_invalide id_tete_manquant (1, 2)"),
  list("deux têtes, exclues", "lignes", avec(L0, "tete", 1:2, NBSP), TET, "0, 1096"),
  list("mélange d'espaces et chaîne vide", "lignes", avec(L0, "tete", 1:3, c(" \u00a0", "\u00a0 \u3000", "")), character(0),
       "ligne_invalide id_tete_manquant (1, 2, 3)"),
  list("latin-1 0xA0 et UTF-8", "lignes", avec(L0, "tete", 1:2, c(latin1("\xa0"), NBSP)), character(0), "ligne_invalide id_tete_manquant (1, 2)"),
  list("deux contrats", "lignes", avec(L0, "contrat", 1:2, NBSP), character(0), "ligne_invalide id_contrat_manquant (1, 2)"),
  list("deux contrats, exclus", "lignes", avec(L0, "contrat", 1:2, NBSP), CON, "0, 1096"),
  list("stocks, contrat de l'événement", "stocks", avec(ST, "contrat", 3L, NBSP), character(0),
       "ligne_invalide id_contrat_manquant (3) ; sortie_non_renseignee (1, 2) ; tete_observee_apres_deces (4, 5, 6, 7)"),
  list("stocks, contrats A et B, exclus", "stocks", avec(ST, "contrat", 1:7, NBSP), CON, "0, 1096"),
  list("stocks, tête", "stocks", avec(ST, "tete", 1:7, NBSP), character(0), "ligne_invalide id_tete_manquant (1, 2, 3, 4, 5, 6, 7)"),
  list("stocks à id_tete seul, événement", "stocks_tete", avec(ST_A, "tete", 3L, NBSP), character(0),
       "ligne_invalide id_tete_manquant (3) ; sortie_non_renseignee (1, 2)"),
  list("stocks à id_tete seul, deux inventaires du même jour", "stocks_tete", avec(ST[c(8:11, 8L, 8L), ], "tete", 5:6, NBSP),
       character(0), "ligne_invalide id_tete_manquant (5, 6)"))
for (k in SANS)
  verifier(sprintf("#642 identifiant fait des seuls espaces, %s, exclusions « %s » (valeur calculée à la main ; identité exacte avec NA) : %s", k[[1L]], paste(k[[4L]], collapse = ", "), k[[5L]]), {
    na <- k[[3L]]
    for (q in c("tete", "contrat")) na[[q]][!grepl("[A-Z]", na[[q]], useBytes = TRUE)] <- NA
    x <- construire(k[[2L]], k[[3L]], k[[4L]]); y <- construire(k[[2L]], na, k[[4L]])
    meme <- if (inherits(x, "refus_tablexp")) identical(unclass(x)[c("message", "details")], unclass(y)[c("message", "details")])
            else identical(x$etapes, y$etapes) && identical(x$avertissements, y$avertissements)
    egal(c(issue(x), meme), c(k[[5L]], TRUE))
  })
verifier("#642 identifiant fait des seuls espaces, rejouer_fiche() (valeur écrite à la main) : exclu, la fiche se rejoue ; valeur non réécrite, la base à NA n'a pas la même empreinte ; survenu après la fiche, refus de ligne", {
  d <- avec(L0, "tete", 2L, NBSP); f <- lignes(d, TET)$fiche
  g <- lignes(L0)$fiche; g$empreintes$donnees <- tablexp:::empreinte_donnees(d, ROLES)
  r <- attrape(rejouer_fiche(d, f))
  egal(c(class(r)[1L], if (inherits(r, "rejeu")) issue(r$construction),
         identical(tablexp:::empreinte_donnees(d, ROLES), tablexp:::empreinte_donnees(avec(L0, "tete", 2L, NA), ROLES)),
         issue(attrape(rejouer_fiche(d, g)))),
       c("rejeu", "0, 2192", "FALSE", "ligne_invalide id_tete_manquant (2)"))
})
verifier("#642 K27 (valeur écrite à la main) : « T1 » entre deux espaces, admis ; lignes conservées et unité d'observation non rognées, données non modifiées", {
  d <- avec(L0, "tete", 1L, " T1 "); avant <- d
  r <- lignes(d)$etapes$donnees$resultat
  identical(r$lignes_conservees$tete, c(" T1 ", "T2", "T3")) && identical(r$observations$unite, c(" T1 ", "T2", "T3")) &&
    identical(d, avant)
})
verifier("#642 K28, rejouer_fiche() d'une base saine, identifiant changé après la fiche (valeur écrite à la main) : mêmes refus, avant l'empreinte des données ; une base à avertissement se rejoue", {
  f <- lignes(L0)$fiche
  lu <- vapply(c("T1 ", "T1\t"), function(v) issue(attrape(rejouer_fiche(avec(L0, "tete", 2L, v), f))), "", USE.NAMES = FALSE)
  d <- avec(L0, "tete", 2L, "T2 "); x <- lignes(d)
  r <- attrape(rejouer_fiche(d, x$fiche))
  egal(c(lu, class(r)[1L], if (inherits(r, "rejeu")) textes(r$construction)), c(AMB12, CMD2, "rejeu", textes(x)))
})
verifier("#642 agrégats (valeur calculée à la main) : aucun identifiant, aucun refus ni avertissement", {
  d <- data.frame(age = c(60, 61), segment = "a", ec = 10, d = c(1, 2), stringsAsFactors = FALSE)
  x <- attrape(construire_table(d, c(age = "age", segment = "segment", exposition_centrale = "ec", evenements = "d"),
                                plan(convention = "dernier_anniversaire")))
  if (inherits(x, "refus_tablexp")) x$motif else egal(c(sum(x$etapes$exposition$resultat$exposition$evenements), length(textes(x))), c(3L, 0L))
})
verifier("#642 place des refus (valeur écrite à la main) : après date_hors_domaine, avant aucune_recette et avant le refus des lignes", {
  f <- function(d, roles = ROLES) attrape(construire_table(d, roles, plan()))$motif
  sans <- ROLES[names(ROLES) != "date_naissance"]
  un <- function(v) {
    d <- avec(L3, "tete", 2L, v)
    c(f(avec(d, "naissance", 1L, D(-1e6))), f(d, sans), f(avec(d, "naissance", 1L, D(NA))))
  }
  egal(c(f(L3, sans), un("T1\t"), un("T1 ")), c("aucune_recette", "date_hors_domaine", CMD, CMD, "date_hors_domaine", AMB, AMB))
})

verifier("#642 place de l'avertissement (valeur écrite à la main) : id_contrat et montant sans id_tete, juste après unite_contrat et avant ponderation_unite_contrat", {
  d <- transform(avec(L0, "contrat", 1L, "A "), montant = 100)
  p <- plan(); p$definition_montant <- list(nature = "capital", date_mesure = "constant", reassurance = "brut")
  x <- attrape(construire_table(d, c(ROLES[names(ROLES) != "id_tete"], montant = "montant"), p))
  if (inherits(x, "refus_tablexp")) x$motif
  else egal(x$avertissements$code[x$avertissements$etape == "donnees"],
            c("unite_contrat", AVERT, "ponderation_unite_contrat", "periode_apres_derniere_date"))
})

# --- ensembles de caractères ------------------------------------------------------------

controler <- function(v) {
  x <- attrape(tablexp:::controler_identifiants(data.frame(t = v, stringsAsFactors = FALSE), c(id_tete = "t")))
  if (is.null(x)) "admis" else x$motif
}
verifier("#642 caractères de commande (liste écrite à la main) : les 66 points de code U+0001 à U+001F, U+007F à U+009F, U+2028 et U+2029, en tête, au milieu ou en fin d'identifiant, refusés un par un", {
  p <- c(0x01:0x1F, 0x7F:0x9F, 0x2028L, 0x2029L)
  lu <- vapply(intToUtf8(p, multiple = TRUE), function(s) all(vapply(paste0(c("", "a", "ab"), s, c("ab", "b", "")), controler, "") == CMD), NA)
  if (length(p) == 66L && all(lu)) TRUE else paste(sprintf("U+%04X", p[!lu]), collapse = ", ")
})
# Le crible par octets d'ecritures_identifiant() ne doit rien retenir de moins
# que citation_a_neutraliser().
verifier("#642 crible (identité exacte) : du point U+0001 au point U+FFFF, demi-codets exclus, un identifiant est relevé si et seulement si citation_a_neutraliser() relève son caractère", {
  s <- intToUtf8(setdiff(0x0001:0xFFFF, 0xD800:0xDFFF), multiple = TRUE)
  e <- tablexp:::ecritures_identifiant(data.frame(t = paste0("a", s, "b"), stringsAsFactors = FALSE), c(id_tete = "t"), "id_tete")
  k <- which(tablexp:::citation_a_neutraliser(s))
  if (length(k) == 66L && identical(e$commande, k)) TRUE else sprintf("%d relevé(s), %d attendu(s)", length(e$commande), length(k))
})
verifier("#642 espaces de bord (liste écrite à la main) : les 17 points de code de la catégorie Zs, en tête ou en fin, seuls ou répétés, rendent deux identifiants ambigus ; les autres points, de U+0021 à U+3100, non", {
  p <- c(0x20L, 0xA0L, 0x1680L, 0x2000L, 0x2001L, 0x2002L, 0x2003L, 0x2004L, 0x2005L, 0x2006L, 0x2007L, 0x2008L, 0x2009L, 0x200AL,
         0x202FL, 0x205FL, 0x3000L)
  s <- intToUtf8(p, multiple = TRUE)
  zs <- vapply(s, function(z) all(vapply(c(paste0("T1", z), paste0(z, "T1"), paste0("T1", z, " "), paste0(z, z, "T1", z)),
                                         function(v) controler(c("T1", v)), "") == AMB), NA)
  autres <- intToUtf8(setdiff(0x21:0x3100, c(p, 0x7F:0x9F, 0x2028L, 0x2029L)), multiple = TRUE)
  e <- tablexp:::ecritures_identifiant(data.frame(t = c("T1", paste0("T1", autres), paste0(autres, "T1")), stringsAsFactors = FALSE),
                                       c(id_tete = "t"), "id_tete")
  if (length(p) == 17L && all(zs) && !length(e$bord) && !length(e$ambigus)) TRUE
  else paste(sprintf("U+%04X", p[!zs]), collapse = ", ")
})
verifier("#642 espaces seuls (liste écrite à la main) : les 17 points de code de la catégorie Zs, un par ligne, pour id_tete et id_contrat, sont manquants ; seul U+0020 l'est pour le segment ; aucun autre point, de U+0001 à U+FFFF", {
  p <- c(0x20L, 0xA0L, 0x1680L, 0x2000L, 0x2001L, 0x2002L, 0x2003L, 0x2004L, 0x2005L, 0x2006L, 0x2007L, 0x2008L, 0x2009L, 0x200AL,
         0x202FL, 0x205FL, 0x3000L)
  d <- L0[rep(3L, 17L), ]; d$contrat <- LETTERS[1:17]; d$tete <- letters[1:17]
  refus <- vapply(c("tete", "contrat"), function(q) issue(lignes(avec(d, q, 1:17, intToUtf8(p, multiple = TRUE)))), "", USE.NAMES = FALSE)
  tous <- setdiff(0x0001:0xFFFF, 0xD800:0xDFFF)
  lu <- function(q) tous[is.na(tablexp:::lire_sans_vide(list(k = intToUtf8(tous, multiple = TRUE)), stats::setNames("k", q), q))]
  egal(c(refus, identical(lu("id_tete"), p), identical(lu("id_contrat"), p), identical(lu("segment"), 0x20L)),
       c(paste0("ligne_invalide ", c(TET, CON), " (", paste(1:17, collapse = ", "), ")"), rep("TRUE", 3L)))
})
verifier("#642 lire_sans_vide(), identifiant (valeur écrite à la main) : codages mêlés sans erreur ; chaîne « bytes » ou non convertible non jugée ; seules les valeurs vides changées, octets et codages des autres conservés", {
  v <- c(octets("\xa0"), octets("z\xe9"), "\xa0", latin1("\xe9"), "\u00a0T1", "\u00e9", NBSP, latin1("\xa0"), "", " ", NA)
  r <- tablexp:::lire_sans_vide(list(k = v), c(id_tete = "k"), "id_tete")
  egal(c(which(is.na(r)), identical(Encoding(r)[1:6], Encoding(v)[1:6]), identical(lapply(r[1:6], charToRaw), lapply(v[1:6], charToRaw))),
       c(7:11, 1L, 1L))
})

# --- textes et details --------------------------------------------------------------------

verifier("#642 identifiant_caractere_de_controle, message complet et details (texte de la spécification, § 4)", {
  x <- lignes(avec(L3, "tete", 2L, "T1\t"))
  identical(x$module, "donnees") &&
    identical(x$details, list(role = "id_tete", colonne = "tete", identifiants = list(id_tete = "T1\t"), lignes = list(id_tete = 2L))) &&
    egal(conditionMessage(x), paste(
      "Caractère invisible (tabulation, saut de ligne ou autre caractère de commande) dans des identifiants : rôle « id_tete »,",
      "colonne « tete » : 1 identifiant(s), sur 1 ligne(s), premières lignes 2 : « T1<U+0009> » (chaque caractère invisible est",
      "écrit ici <U+XXXX>). Une même tête ou un même contrat pourrait être compté deux fois. La base est refusée et aucune règle",
      "d'exclusion ne s'applique : corriger la colonne à la source, ou la lecture du fichier (séparateur, guillemets, fins de",
      "ligne)."))
})
verifier("#642 identifiants_ambigus, message complet et details (texte de la spécification, § 4)", {
  x <- lignes(avec(L3, "tete", 2L, "T1 "))
  identical(x$module, "donnees") &&
    identical(x$details, list(role = "id_tete", colonne = "tete", identifiants = list(id_tete = c("T1", "T1 ")),
                              lignes = list(id_tete = 1:2))) &&
    egal(conditionMessage(x), paste(
      "Identifiants qui ne diffèrent que par des espaces de bord : rôle « id_tete », colonne « tete » : 1 identifiant(s) écrit(s)",
      "de plusieurs façons, sur 2 ligne(s), premières lignes 1, 2 : « T1 » et « T1<U+0020> » (chaque espace de bord est noté ici",
      "<U+XXXX>). Le moteur compare les identifiants tels quels et ne les rogne jamais : ces écritures y seraient des têtes ou",
      "des contrats distincts, alors qu'elles désignent sans doute la même personne ou le même contrat, compté alors plusieurs",
      "fois, et un décès pourrait passer inaperçu. La base est refusée et aucune règle d'exclusion ne s'applique : écrire chaque",
      "identifiant d'une seule façon à la source, ou corriger la lecture du fichier (champs à largeur fixe)."))
})
verifier("#642 identifiant_espace_de_bord, message complet (texte de la spécification, § 4), étape donnees", {
  x <- lignes(avec(L0, "tete", 2L, "T2 "))
  a <- x$avertissements[x$avertissements$code == AVERT, ]
  egal(c(a$etape, a$message), c("donnees", paste(
    "Relevé : rôle « id_tete », 1 identifiant(s) commence(nt) ou finit(ssent) par un espace, sur 1 ligne(s), premières lignes 2.",
    "Aucun n'est rogné. Aucun autre identifiant de la colonne n'en diffère par ces seuls espaces : la répartition des lignes entre",
    "têtes ou contrats est la même avec ou sans eux. Si la base réunit plusieurs fichiers, vérifier que tous écrivent les",
    "identifiants de la même façon.")))
})
verifier("#642 deux rôles en cause (texte écrit à la main) : blocs joints par « ; », id_contrat d'abord ; colonne à caractère de commande neutralisée ; seuls les espaces de bord rendus visibles", {
  d <- avec(avec(L3, "tete", 1:2, c("T 1", "\u3000T 1\u00a0")), "contrat", 1:2, c("A", " A"))
  names(d)[names(d) == "tete"] <- "te\tte"
  x <- attrape(construire_table(d, replace(ROLES, "id_tete", "te\tte"), plan()))
  m <- conditionMessage(x)
  identical(x$details, list(role = c("id_contrat", "id_tete"), colonne = c("contrat", "te\tte"),
                            identifiants = list(id_contrat = c("A", " A"), id_tete = c("T 1", "\u3000T 1\u00a0")),
                            lignes = list(id_contrat = 1:2, id_tete = 1:2))) &&
    egal(substr(m, regexpr("rôle", m), regexpr(" (chaque", m, fixed = TRUE) - 1L), paste(
      "rôle « id_contrat », colonne « contrat » : 1 identifiant(s) écrit(s) de plusieurs façons, sur 2 ligne(s), premières lignes",
      "1, 2 : « A » et « <U+0020>A » ; rôle « id_tete », colonne « te<U+0009>te » : 1 identifiant(s) écrit(s) de plusieurs",
      "façons, sur 2 ligne(s), premières lignes 1, 2 : « T 1 » et « <U+3000>T 1<U+00A0> »"))
})
verifier("#642 identifiant latin-1 ambigu avec un identifiant UTF-8 (valeur écrite à la main) : cité en UTF-8, espace de bord visible ; valeur d'origine dans details", {
  v <- c(latin1("\xe9\xa0"), "\u00e9")
  x <- lignes(avec(L3, "tete", 1:2, v))
  lu <- x$details$identifiants$id_tete
  identical(Encoding(lu), c("latin1", "UTF-8")) && identical(lapply(lu, charToRaw), lapply(v, charToRaw)) &&
    grepl("premières lignes 1, 2 : « é<U+00A0> » et « é » (chaque", conditionMessage(x), fixed = TRUE)
})
# Douze têtes, chacune sous deux écritures éloignées dans la colonne.
L24 <- L0[rep(1L, 24L), ]
L24$contrat <- LETTERS[1:24]
verifier("#642 douze identifiants ambigus sur 24 lignes (valeur écrite à la main) : dix lignes et dix groupes cités ; tous dans details, écritures d'un même identifiant voisines", {
  d <- L24; d$tete <- paste0(rep(letters[1:12], 2L), rep(c("", " "), each = 12L))
  x <- lignes(d)
  identical(x$details$identifiants$id_tete, paste0(rep(letters[1:12], each = 2L), c("", " "))) &&
    identical(x$details$lignes$id_tete, 1:24) &&
    grepl(paste0(" : 12 identifiant(s) écrit(s) de plusieurs façons, sur 24 ligne(s), premières lignes 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 et suivantes : ",
                 paste0("« ", letters[1:10], " » et « ", letters[1:10], "<U+0020> »", collapse = " ; "), " et suivants (chaque"),
          conditionMessage(x), fixed = TRUE)
})
verifier("#642 un identifiant sous douze écritures (valeur écrite à la main) : dix citées, « et suivants » ; toutes dans details", {
  d <- L24[1:12, ]; d$tete <- paste0("a", strrep(" ", 0:11))
  x <- lignes(d)
  identical(x$details$identifiants$id_tete, d$tete) &&
    grepl(paste0(" : ", paste0("« a", strrep("<U+0020>", 0:9), " »", collapse = " et "), " et suivants (chaque"), conditionMessage(x), fixed = TRUE)
})
verifier("#642 douze identifiants à caractère de commande, puis douze à espace de bord (valeur écrite à la main) : dix cités ; avertissement : dix lignes citées, aucun identifiant", {
  d <- L24[1:12, ]
  x <- lignes(transform(d, tete = paste0(letters[1:12], "\n")))
  y <- textes(lignes(transform(d, tete = paste0(letters[1:12], " "))))
  l <- "premières lignes 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 et suivantes"
  identical(x$details$identifiants$id_tete, paste0(letters[1:12], "\n")) && identical(x$details$lignes$id_tete, 1:12) &&
    grepl(paste0(" : 12 identifiant(s), sur 12 ligne(s), ", l, " : ", paste0("« ", letters[1:10], "<U+000A> »", collapse = ", "),
                 " et suivants (chaque"), conditionMessage(x), fixed = TRUE) &&
    grepl(paste0("12 identifiant(s) commence(nt) ou finit(ssent) par un espace, sur 12 ligne(s), ", l, ". Aucun n'est rogné."), y, fixed = TRUE)
})
# Bornes de « et suivants » (NB_LIGNES_CITEES = 10) : dix éléments sont tous
# cités, sans la mention ; le onzième l'appelle.
for (n in 10:11)
  verifier(sprintf("#642 bornes des citations, %d élément(s) (valeur écrite à la main) : lignes, identifiants, écritures et groupes ; « et suivants » à partir de onze", n), {
    k <- seq_len(n); d <- L24[k, ]
    l <- paste0("premières lignes 1, 2, 3, 4, 5, 6, 7, 8, 9, 10", if (n > 10L) " et suivantes")
    s <- paste0(if (n > 10L) " et suivants", " (chaque")
    cite <- function(x, texte) grepl(texte, conditionMessage(x), fixed = TRUE)
    commande <- lignes(transform(d, tete = paste0(letters[k], "\n")))
    ecritures <- lignes(transform(d, tete = paste0("a", strrep(" ", k - 1L))))
    groupes <- lignes(transform(L24[seq_len(2L * n), ], tete = paste0(rep(letters[k], each = 2L), c("", " "))))
    bord <- textes(lignes(transform(d, tete = paste0(letters[k], " "))))
    egal(c(cite(commande, paste0(n, " identifiant(s), sur ", n, " ligne(s), ", l, " : ",
                                 paste0("« ", letters[1:10], "<U+000A> »", collapse = ", "), s)),
           cite(ecritures, paste0("sur ", n, " ligne(s), ", l, " : ", paste0("« a", strrep("<U+0020>", 0:9), " »", collapse = " et "), s)),
           cite(groupes, paste0(" et suivantes : ", paste0("« ", letters[1:10], " » et « ", letters[1:10], "<U+0020> »", collapse = " ; "), s)),
           grepl(paste0("sur ", n, " ligne(s), ", l, ". Aucun n'est rogné."), bord, fixed = TRUE)), rep(TRUE, 4L))
  })
verifier("#642 identifiants ASCII et non ASCII mêlés (valeur écrite à la main) : cités dans l'ordre de leur première ligne, quel que soit leur codage", {
  d <- L24[1:4, ]; d$tete <- c("\u00e9", "a", "\u00e9 ", "a ")
  x <- lignes(d)
  identical(x$details$identifiants$id_tete, c("\u00e9", "\u00e9 ", "a", "a ")) &&
    grepl("lignes 1, 2, 3, 4 : « é » et « é<U+0020> » ; « a » et « a<U+0020> » (chaque", conditionMessage(x), fixed = TRUE)
})
