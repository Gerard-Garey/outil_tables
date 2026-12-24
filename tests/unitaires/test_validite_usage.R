# -----------------------------------------------------------------------------
#  tests/unitaires/test_validite_usage.R : champs déclarés de validité et
#  d'usage (issue #523 ; E3.8 ; ADR 0023, points 3, 4, 8.3, 9 et 12 ; M880,
#  M885, M886, M888)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : motifs, modules et ordre des refus, liste
#    fermée des usages, forme canonique du bloc, champ fiche$validite_usage
#    (« non déclaré », dates ISO 8601, drapeaux mention_l111_7 et
#    mention_best_estimate_zone_fermee, #541), version de la fiche, place du
#    champ et de la section ;
#  - identité exacte (identical()) : aller-retour lire_plan(ecrire_plan()) et
#    lire_fiche(ecrire_fiche()), rejeu hors `execution`, table finale et
#    étapes inchangées par le bloc ; mention du rapport comparée au mot près
#    au texte d'E3.8 lu dans docs/exigences.md.
#  Jeu : agrégats écrits à la main (loi de Gompertz-Makeham, comme
#  tests/unitaires/test_fermeture.R), sans graine ; aucune étape aléatoire.
# -----------------------------------------------------------------------------

D_ <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
controle <- function(r, motif, module = "donnees") {
  if (is.null(r)) return("aucun refus levé")
  if (!identical(r$module, module)) return(sprintf("module « %s » (motif %s)", r$module, r$motif))
  if (!identical(r$motif, motif)) return(sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  TRUE
}
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], unlist(l[!k]), collapse = " ; ") }

# --- jeu agrégats écrit à la main, plans --------------------------------------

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
# Jeu d'un seul sexe, sans rôle sexe : table finale sans la clé sexe.
JEU_H <- JEU[JEU$sexe == "H", c("age", "exposition_centrale", "evenements", "exposition_initiale")]
ROLES_H <- ROLES[names(ROLES) != "sexe"]
LIS <- list(methode = "wh_quadratique", plage_ages = c(40, 90), ordre_difference = 2, critere_lissage = "declare",
            ponderation = "exposition", parametre_lissage = 100)

VU0 <- list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
            usage_declare = character(0))
vu <- function(certification = as.Date(character(0)), echeance = as.Date(character(0)), usage = character(0))
  list(date_certification = certification, echeance_validite = echeance, usage_declare = usage)
plan_v <- function(validite_usage = VU0, lissage = TRUE, segmentation = "sexe") {
  e <- list(donnees = list(exclusions = character(0)),
            exposition = list(convention = "dernier_anniversaire", par_annee = FALSE),
            brut = list(estimateurs = c("poisson", "binomial"), niveau = 0.95))
  if (lissage) e$lissage <- LIS
  list(transition = list(depart = "vivant", arrivee = "deces"),
       periode = list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), delai_declaration = 0,
       validite_usage = validite_usage, segmentation = segmentation, etapes = e)
}
rv <- function(validite_usage) refus_de(valider_plan(plan_v(validite_usage)))

# --- A. Refus du bloc (ADR 0023, point 9.1 ; un témoin par motif) --------------

verifier("A1 (valeur calculée à la main) bloc absent : refus champ_manquant (module construire_table), aucun défaut implicite (M886)", {
  p <- plan_v(); p$validite_usage <- NULL
  r <- refus_de(valider_plan(p))
  ok <- controle(r, "champ_manquant", "construire_table")
  if (isTRUE(ok) && !identical(r$details$champ, "validite_usage")) sprintf("champ cité : %s", paste(r$details$champ, collapse = ", ")) else ok
})
verifier("A2 (valeur calculée à la main) validite_usage_mal_forme : NULL, liste sans un élément, élément en trop, vecteur, liste à attribut", tous(list(
  "NULL" = controle(rv(NULL), "validite_usage_mal_forme"),
  "sans usage_declare" = controle(rv(VU0[1:2]), "validite_usage_mal_forme"),
  "élément en trop" = controle(rv(c(VU0, list(duree = 5))), "validite_usage_mal_forme"),
  "vecteur" = controle(rv(c(date_certification = "", echeance_validite = "", usage_declare = "")), "validite_usage_mal_forme"),
  "classe" = controle(rv(structure(VU0, class = "foo")), "validite_usage_mal_forme"),
  "data.frame" = controle(rv(data.frame(a = 1)), "validite_usage_mal_forme"))))
verifier("A3 (valeur calculée à la main) date_certification_invalide : texte, longueur 2, NA, non entière, infinie, hors domaine, POSIXct, nommée", tous(list(
  "texte" = controle(rv(vu(certification = "2025-06-30")), "date_certification_invalide"),
  "longueur 2" = controle(rv(vu(certification = D_(c("2025-06-30", "2025-07-01")))), "date_certification_invalide"),
  "NA" = controle(rv(vu(certification = D_(NA))), "date_certification_invalide"),
  "non entière" = controle(rv(vu(certification = structure(20000.5, class = "Date"))), "date_certification_invalide"),
  "infinie" = controle(rv(vu(certification = structure(Inf, class = "Date"))), "date_certification_invalide"),
  "hors domaine" = controle(rv(vu(certification = structure(2932897, class = "Date"))), "date_certification_invalide"),
  "POSIXct" = controle(rv(vu(certification = as.POSIXct("2025-06-30", tz = "UTC"))), "date_certification_invalide"),
  "nommée" = controle(rv(vu(certification = c(a = D_("2025-06-30")))), "date_certification_invalide"),
  "nombre" = controle(rv(vu(certification = 20269)), "date_certification_invalide"))))
verifier("A4 (valeur calculée à la main) echeance_validite_invalide : texte, longueur 2, NA, hors domaine (la date de certification étant valide)", tous(list(
  "texte" = controle(rv(vu(D_("2025-06-30"), "2030-06-30")), "echeance_validite_invalide"),
  "longueur 2" = controle(rv(vu(echeance = D_(c("2030-06-30", "2031-01-01")))), "echeance_validite_invalide"),
  "NA" = controle(rv(vu(echeance = D_(NA))), "echeance_validite_invalide"),
  "hors domaine" = controle(rv(vu(echeance = structure(-719163, class = "Date"))), "echeance_validite_invalide"))))
verifier("A5 (valeur calculée à la main) usage_declare_invalide : hors liste (certification), « non déclaré », doublon, NA, facteur, nommé, NULL", tous(list(
  "certification" = controle(rv(vu(usage = "certification")), "usage_declare_invalide"),
  "non déclaré" = controle(rv(vu(usage = "non déclaré")), "usage_declare_invalide"),
  "doublon" = controle(rv(vu(usage = c("tarification", "tarification"))), "usage_declare_invalide"),
  "NA" = controle(rv(vu(usage = NA_character_)), "usage_declare_invalide"),
  "facteur" = controle(rv(vu(usage = factor("tarification"))), "usage_declare_invalide"),
  "nommé" = controle(rv(vu(usage = c(a = "tarification"))), "usage_declare_invalide"),
  "NULL" = controle(rv(list(date_certification = D_(character(0)), echeance_validite = D_(character(0)),
                            usage_declare = NULL)), "usage_declare_invalide"))))
verifier("A6 (valeur calculée à la main) echeance_anterieure_certification : échéance strictement antérieure refusée ; égalité admise (M885) ; une seule date déclarée admise", tous(list(
  "antérieure d'un jour" = controle(rv(vu(D_("2025-06-30"), D_("2025-06-29"))), "echeance_anterieure_certification"),
  "égales" = if (is.null(rv(vu(D_("2025-06-30"), D_("2025-06-30"))))) TRUE else "refus levé",
  "certification seule" = if (is.null(rv(vu(certification = D_("2025-06-30"))))) TRUE else "refus levé",
  "échéance seule" = if (is.null(rv(vu(echeance = D_("2001-01-01"))))) TRUE else "refus levé")))
verifier("A7 (valeur calculée à la main) ordre des refus : forme, date de certification, échéance, usage, antériorité", tous(list(
  "certification puis échéance" = controle(rv(vu("x", "y")), "date_certification_invalide"),
  "échéance puis usage" = controle(rv(vu(echeance = "y", usage = "z")), "echeance_validite_invalide"),
  "usage puis antériorité" = controle(rv(vu(D_("2025-06-30"), D_("2025-06-29"), "z")), "usage_declare_invalide"))))
verifier("A8 (valeur calculée à la main) aucune comparaison à la date du jour ni à la période : dates passées et lointaines admises", tous(list(
  "1900 et 9999" = if (is.null(rv(vu(D_("1900-01-01"), D_("9999-12-31"))))) TRUE else "refus levé",
  "bornes du domaine" = if (is.null(rv(vu(D_("0001-01-01"), D_("0001-01-01"))))) TRUE else "refus levé")))
# Textes des messages (actuary-approfondi, 10/12/2026, (d)), mot pour mot.
MSG_DATE <- function(champ) paste0(
  "validite_usage : \u00ab ", champ, " \u00bb doit \u00eatre une date unique non manquante (classe Date, sans autre ",
  "attribut, en jours entiers) dans le domaine des dates [0001-01-01, 9999-12-31], ou une Date de longueur 0, ",
  "as.Date(character(0)), pour une date non d\u00e9clar\u00e9e (NA n'est pas le vide explicite) ; le moteur ne ",
  "convertit pas un texte en date (E4.4).")
MSG_USAGE <- paste0(
  "validite_usage : \u00ab usage_declare \u00bb doit \u00eatre un vecteur de cha\u00eenes sans attribut, sans NA ni ",
  "doublon, pris dans la liste ferm\u00e9e \u00ab best_estimate \u00bb, \u00ab tarification \u00bb, ",
  "\u00ab provisions_comptes_sociaux \u00bb ; character(0) pour un usage non d\u00e9clar\u00e9 (la cha\u00eene ",
  "\u00ab non d\u00e9clar\u00e9 \u00bb n'est pas une valeur admise ; la certification n'est pas un usage, elle est ",
  "port\u00e9e par date_certification et echeance_validite ; E3.8).")
msg_ech <- function(e, c) paste0(
  "validite_usage : \u00e9ch\u00e9ance de validit\u00e9 ", e, " strictement ant\u00e9rieure \u00e0 la date de ",
  "certification ", c, " ; une \u00e9ch\u00e9ance \u00e9gale \u00e0 la date de certification est admise (ADR 0023, ",
  "point 3.3 ; M880).")
meme_message <- function(r, attendu) {
  if (is.null(r)) return("aucun refus levé")
  m <- conditionMessage(r)
  if (identical(enc2utf8(m), enc2utf8(attendu))) TRUE else sprintf("message « %s »", m)
}
verifier("A10 (valeur calculée à la main) messages des refus mot pour mot (date de certification, échéance, usage, antériorité) ; dates du message en ISO 8601 à quatre chiffres, année < 1000 comprise", tous(list(
  certification = meme_message(rv(vu(certification = "2025-06-30")), MSG_DATE("date_certification")),
  echeance = meme_message(rv(vu(echeance = D_(NA))), MSG_DATE("echeance_validite")),
  usage = meme_message(rv(vu(usage = "certification")), MSG_USAGE),
  anteriorite = meme_message(rv(vu(D_("2025-06-30"), D_("2025-06-29"))), msg_ech("2025-06-29", "2025-06-30")),
  annee_999 = meme_message(rv(vu(D_("0999-03-01"), D_("0999-01-02"))), msg_ech("0999-01-02", "0999-03-01")))))
verifier("A9 (valeur calculée à la main) bloc refusé par construire_table() avant toute étape (même motif)",
         controle(refus_de(construire_table(JEU, ROLES, plan_v(vu(usage = "certification")))), "usage_declare_invalide"))

# --- B. Liste fermée et forme canonique ------------------------------------------

verifier("B1 (valeur calculée à la main) liste fermée USAGES_DECLARES et place du champ dans CHAMPS_PLAN (avant etapes) et CHAMPS_PLAN_REQUIS", tous(list(
  usages = identical(tablexp:::USAGES_DECLARES, c("best_estimate", "tarification", "provisions_comptes_sociaux")),
  champs = identical(tablexp:::CHAMPS_PLAN, c("transition", "periode", "delai_declaration", "inventaires",
                                              "definition_montant", "segmentation", "graine", "validite_usage", "etapes")),
  requis = "validite_usage" %in% tablexp:::CHAMPS_PLAN_REQUIS)))
verifier("B1b (valeur calculée à la main) prédicats usage_comprend_tarification() (#554) et usage_comprend_best_estimate() : TRUE si et seulement si le code est dans l'usage déclaré, FALSE pour l'usage vide, un autre code ou un code voisin, jamais NA (mutation : test sur le dernier code ou sur le seul premier)", tous(list(
  vide = identical(tablexp:::usage_comprend_tarification(character(0)), FALSE),
  tarification = identical(tablexp:::usage_comprend_tarification("tarification"), TRUE),
  deux_codes = identical(tablexp:::usage_comprend_tarification(c("best_estimate", "tarification")), TRUE) &&
    identical(tablexp:::usage_comprend_tarification(c("tarification", "provisions_comptes_sociaux")), TRUE),
  autres_codes = identical(tablexp:::usage_comprend_tarification(c("best_estimate", "provisions_comptes_sociaux")), FALSE),
  code_voisin = identical(tablexp:::usage_comprend_tarification("Tarification"), FALSE) &&
    identical(tablexp:::usage_comprend_tarification("tarification "), FALSE),
  best_estimate = identical(tablexp:::usage_comprend_best_estimate(c("tarification", "best_estimate")), TRUE) &&
    identical(tablexp:::usage_comprend_best_estimate(c("tarification", "provisions_comptes_sociaux")), FALSE) &&
    identical(tablexp:::usage_comprend_best_estimate(character(0)), FALSE))))
cn <- function(p) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES,
                                           tablexp:::ordres_canoniques())
verifier("B2 (valeur calculée à la main) canonisation : éléments dans l'ordre (date_certification, echeance_validite, usage_declare), usages dans l'ordre de la liste fermée, Date integer -> double", {
  p <- plan_v(list(usage_declare = c("provisions_comptes_sociaux", "best_estimate", "tarification"),
                   echeance_validite = structure(21000L, class = "Date"),
                   date_certification = structure(20000L, class = "Date")))
  v <- cn(valider_plan(p))$validite_usage
  attendu <- list(date_certification = structure(20000, class = "Date"), echeance_validite = structure(21000, class = "Date"),
                  usage_declare = c("best_estimate", "tarification", "provisions_comptes_sociaux"))
  if (identical(v, attendu)) TRUE else paste(deparse(v), collapse = " ")
})
verifier("B3 (valeur calculée à la main) canonisation du bloc vide : Date double de longueur 0, character(0) ; idempotente", {
  p <- plan_v(list(usage_declare = character(0), date_certification = structure(integer(0), class = "Date"),
                   echeance_validite = D_(character(0))))
  v <- cn(valider_plan(p))
  identical(v$validite_usage, VU0) && identical(cn(v), v) && identical(names(v)[length(v) - 1L], "validite_usage")
})
verifier("B4 (identité exacte) aller-retour lire_plan(ecrire_plan()) du bloc vide, plein et mixte", {
  ok <- vapply(list(vide = VU0, plein = vu(D_("2025-06-30"), D_("2030-06-30"), c("best_estimate", "tarification")),
                    mixte = vu(echeance = D_("2030-06-30"), usage = "provisions_comptes_sociaux")), function(b) {
    p <- cn(valider_plan(plan_v(b)))
    identical(lire_plan(ecrire_plan(p)), p)
  }, NA)
  if (all(ok)) TRUE else paste(names(ok)[!ok], collapse = ", ")
})

# --- C. Fiche (version 8, champ validite_usage, drapeaux ; #523, #541) --------------

X_VIDE <- construire_table(JEU, ROLES, plan_v())
X_PLEIN <- construire_table(JEU, ROLES, plan_v(vu(D_("2025-06-30"), D_("2030-06-30"),
                                                  c("tarification", "best_estimate"))))
X_SANS_SEXE <- construire_table(JEU_H, ROLES_H, plan_v(vu(usage = "tarification"), segmentation = character(0)))
X_SANS_TABLE <- construire_table(JEU, ROLES, plan_v(vu(usage = "tarification"), lissage = FALSE))
X_SANS_TARIF <- construire_table(JEU, ROLES, plan_v(vu(usage = c("best_estimate", "provisions_comptes_sociaux"))))
X_SANS_TARIF_SANS_SEXE <- construire_table(JEU_H, ROLES_H, plan_v(vu(usage = "best_estimate"), segmentation = character(0)))
ND <- "non déclaré"

verifier("C1 (valeur calculée à la main) VERSION_FICHE = 8 (#541), fiche$version_fiche = 8L ; validite_usage après plan dans ORDRE_CHAMPS_FICHE, dans names(fiche) et dans le bloc de lecture « calculé »", tous(list(
  version = identical(tablexp:::VERSION_FICHE, 8L) && identical(X_VIDE$fiche$version_fiche, 8L),
  admises = identical(tablexp:::VERSIONS_FICHE_REJEU, 8L),
  ordre = identical(match("validite_usage", tablexp:::ORDRE_CHAMPS_FICHE), match("plan", tablexp:::ORDRE_CHAMPS_FICHE) + 1L),
  fiche = identical(match("validite_usage", names(X_VIDE$fiche)), match("plan", names(X_VIDE$fiche)) + 1L),
  bloc = identical(tablexp:::BLOCS_LECTURE_FICHE[[1L]][1:2], c("plan", "validite_usage")))))
verifier("C2 (valeur calculée à la main) bloc vide : chaque élément écrit « non déclaré », drapeaux FALSE ; fiche$plan porte le vide explicite", {
  attendu <- list(date_certification = ND, echeance_validite = ND, usage_declare = ND, mention_l111_7 = FALSE,
                  mention_best_estimate_zone_fermee = FALSE)
  identical(X_VIDE$fiche$validite_usage, attendu) && identical(X_VIDE$fiche$plan$validite_usage, VU0) &&
    identical(Encoding(X_VIDE$fiche$validite_usage$usage_declare), "UTF-8")
})
verifier("C3 (valeur calculée à la main) bloc plein, valeurs multiples : dates ISO 8601 telles que déclarées, usages dans l'ordre canonique, drapeau mention_l111_7 TRUE (tarification, clés avec sexe) ; drapeau mention_best_estimate_zone_fermee FALSE (best estimate déclaré, table non fermée)", {
  attendu <- list(date_certification = "2025-06-30", echeance_validite = "2030-06-30",
                  usage_declare = c("best_estimate", "tarification"), mention_l111_7 = TRUE,
                  mention_best_estimate_zone_fermee = FALSE)
  identical(X_PLEIN$fiche$validite_usage, attendu) && "sexe" %in% X_PLEIN$table$cles
})
verifier("C4 (valeur calculée à la main) mixte : seule l'échéance déclarée, date de certification « non déclaré » (rien n'est déduit)", {
  x <- construire_table(JEU, ROLES, plan_v(vu(echeance = D_("0999-01-02"))))
  identical(x$fiche$validite_usage, list(date_certification = ND, echeance_validite = "0999-01-02", usage_declare = ND,
                                         mention_l111_7 = FALSE, mention_best_estimate_zone_fermee = FALSE))
})
verifier("C5 (valeur calculée à la main) drapeau mention_l111_7 dans ses quatre cas et sans table finale", tous(list(
  "tarification, clés avec sexe" = isTRUE(X_PLEIN$fiche$validite_usage$mention_l111_7),
  "tarification, clés sans sexe" = identical(X_SANS_SEXE$fiche$validite_usage$mention_l111_7, FALSE) &&
    !"sexe" %in% X_SANS_SEXE$table$cles && !is.null(X_SANS_SEXE$table),
  "sans tarification, clés avec sexe" = identical(X_SANS_TARIF$fiche$validite_usage$mention_l111_7, FALSE) &&
    "sexe" %in% X_SANS_TARIF$table$cles,
  "sans tarification, clés sans sexe" = identical(X_SANS_TARIF_SANS_SEXE$fiche$validite_usage$mention_l111_7, FALSE),
  "sans table finale" = identical(X_SANS_TABLE$fiche$validite_usage$mention_l111_7, FALSE) && is.null(X_SANS_TABLE$table))))
verifier("C6 (identité exacte) le bloc est sans effet sur le calcul : table finale, étapes et avertissements identical() ; empreintes du résultat différentes", tous(list(
  table = identical(X_VIDE$table, X_PLEIN$table),
  etapes = identical(X_VIDE$etapes, X_PLEIN$etapes),
  avertissements = identical(X_VIDE$avertissements, X_PLEIN$avertissements),
  empreinte = !identical(X_VIDE$fiche$empreintes$resultat, X_PLEIN$fiche$empreintes$resultat))))
verifier("C7 (identité exacte) aller-retour lire_fiche(ecrire_fiche()) du bloc vide et plein", {
  identical(lire_fiche(ecrire_fiche(X_VIDE$fiche)), X_VIDE$fiche) && identical(lire_fiche(ecrire_fiche(X_PLEIN$fiche)), X_PLEIN$fiche)
})

# --- D. Rejeu -----------------------------------------------------------------------

verifier("D1 (identité exacte) rejeu d'une fiche 8 au bloc déclaré : construction identical() hors execution", {
  r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(X_PLEIN$fiche)))
  identical(sans_execution(r$construction), sans_execution(X_PLEIN))
})
verifier("D2 (valeur calculée à la main) fiches de version 6 et 7 refusées au rejeu, version_fiche_non_admise (module construire_table), sans migration ; la fiche 7, sans le drapeau mention_best_estimate_zone_fermee (#541), est refusée sur sa version avant toute lecture du bloc", {
  f6 <- lire_fiche(ecrire_fiche(X_VIDE$fiche)); f6$version_fiche <- 6L
  f7 <- lire_fiche(ecrire_fiche(X_VIDE$fiche)); f7$version_fiche <- 7L
  f7$validite_usage$mention_best_estimate_zone_fermee <- NULL
  tous(list("6" = controle(refus_de(rejouer_fiche(JEU, f6)), "version_fiche_non_admise", "construire_table"),
            "7" = controle(refus_de(rejouer_fiche(JEU, f7)), "version_fiche_non_admise", "construire_table")))
})

# --- E. Rapport figé : section validite_usage et mention L111-7 -----------------------

# Texte de la mention d'E3.8 (docs/exigences.md), entre « porte la mention
# informative suivante, et aucune autre : « » et « » ; aucune mention pour ».
MENTION_E38 <- local({
  l <- readLines(file.path(RACINE, "docs", "exigences.md"), encoding = "UTF-8", warn = FALSE)
  e <- l[startsWith(l, "- **E3.8**")]
  debut <- "porte la mention informative suivante, et aucune autre : « "
  fin <- " » ; aucune mention pour les autres usages"
  if (length(e) != 1L) NA_character_ else {
    i <- regexpr(debut, e, fixed = TRUE); j <- regexpr(fin, e, fixed = TRUE)
    if (i < 0L || j < 0L) NA_character_ else substr(e, i + nchar(debut), j - 1L)
  }
})
html_de <- function(x) { h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"; h }
section_de <- function(h, id) {
  i <- regexpr(sprintf("<section id=\"%s\">", id), h, fixed = TRUE)
  if (i < 0L) return(NA_character_)
  r <- substring(h, i); substr(r, 1L, regexpr("</section>", r, fixed = TRUE))
}
compter <- function(motif, h) { m <- gregexpr(motif, h, fixed = TRUE)[[1L]]; sum(m > 0L) }
H_PLEIN <- html_de(X_PLEIN)

verifier("E1 (valeur calculée à la main) section validite_usage : nature objet, racine fiche/validite_usage, titre, juste après la section plan", {
  s <- tablexp:::SECTIONS_RAPPORT; k <- match("validite_usage", s$section)
  tous(list(place = identical(k, match("plan", s$section) + 1L), nature = identical(s$nature[k], "objet"),
            racines = identical(s$racines[[k]], "fiche/validite_usage"),
            titre = identical(s$titre[k], "Validité et usage déclarés"),
            document = regexpr("<section id=\"plan\">", H_PLEIN, fixed = TRUE) <
              regexpr("<section id=\"validite_usage\">", H_PLEIN, fixed = TRUE)))
})
verifier("E2 (identité exacte) mention L111-7 du rapport égale au mot près au texte d'E3.8 (docs/exigences.md) et à MENTIONS_RAPPORT", tous(list(
  lue = !is.na(MENTION_E38),
  constante = identical(unname(tablexp:::MENTIONS_RAPPORT[["validite_usage_l111_7"]]), MENTION_E38),
  rapport = compter(paste0("<p>", MENTION_E38, "</p>"), section_de(H_PLEIN, "validite_usage")) == 1L,
  une_seule = compter("Mention informative", H_PLEIN) == 1L)))
verifier("E3 (valeur calculée à la main) aucune mention L111-7 hors du cas prévu (clés sans sexe, usage sans tarification, sans table finale, bloc vide)", {
  absents <- vapply(list(sans_sexe = X_SANS_SEXE, sans_tarif = X_SANS_TARIF, sans_table = X_SANS_TABLE, vide = X_VIDE),
                    function(x) !grepl("L111-7", html_de(x), fixed = TRUE), NA)
  if (all(absents)) TRUE else paste(names(absents)[!absents], collapse = ", ")
})
verifier("E4 (valeur calculée à la main) la section restitue les quatre éléments, « non déclaré » compris", {
  s <- section_de(html_de(X_VIDE), "validite_usage")
  all(vapply(c("fiche/validite_usage/date_certification", "fiche/validite_usage/echeance_validite",
               "fiche/validite_usage/usage_declare", "fiche/validite_usage/mention_l111_7", ND),
             function(m) grepl(m, s, fixed = TRUE), NA))
})
