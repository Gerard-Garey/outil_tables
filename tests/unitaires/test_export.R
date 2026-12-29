# -----------------------------------------------------------------------------
#  tests/unitaires/test_export.R : export de la table finale,
#  ecrire_table_finale() (issue #437 ; E3.5 ; ADR 0025, accepté le 16/12/2026,
#  M1011 à M1015, tests T1 à T12 du point 14 ; #577 : mention de la voie A,
#  troisième annotation du 16/12/2026, (b) ; #581 : lignes sans_date et
#  validite_usage, export d'une construction à transition contrat)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : forme des octets (première ligne, préfixes,
#    LF, ni CR ni BOM), motifs, modules et messages des refus, partition des
#    champs de la fiche, mentions attendues par construction de référence,
#    liste déclarée des mentions qui citent une source (T11), ordre des
#    lignes de texte, liste des noms interdits du contrôle statique ;
#  - identité exacte (identical()) : aller-retour du corps par le lecteur de
#    référence (utils::read.csv() paramétré, ADR 0025, point 8.1) et de
#    l'en-tête par lire_texte(), sous LC_ALL=C et sous LC_ALL=C.UTF-8 (sous-
#    processus) ; octets de deux rendus, sous d'autres options, sous une autre
#    locale, de deux constructions identiques hors `execution` ; mentions
#    reprises égales à l'élément de leur constante.
#
#  Jeux : constructions de référence de tests/reference/outils_reference.R dont
#  le plan porte une étape productrice (lissage ou positionnement), donc une
#  table finale (ADR 0020, point 1) ; une construction sur l'entrée de R15 à
#  clé de segmentation de modalités adverses (guillemet, virgule, point-virgule,
#  #, apostrophe, espaces de bord, "NA", non ASCII), avec une marge
#  par table pour que les modalités figurent aussi dans l'en-tête
#  (table/marge) ; une
#  construction sans étape productrice ; une construction de voie A en q_x à la
#  pondération 0,5 (plan de R21 modifié, #577) ; une construction à transition
#  contrat (en_cours -> rachat, unité contrat), plan de R5 avec l'étape lissage
#  de R15 (#581 : aucun plan de référence à table finale n'a un état de départ
#  contrat, R5 et R12 n'ont pas d'étape productrice).
# -----------------------------------------------------------------------------

refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
controle <- function(r, motif, module = "rapport") {
  if (is.null(r)) return("aucun refus lev\u00e9")
  if (!identical(r$module, module)) return(sprintf("module \u00ab %s \u00bb (motif %s)", r$module, r$motif))
  if (!identical(r$motif, motif)) return(sprintf("motif \u00ab %s \u00bb au lieu de \u00ab %s \u00bb", r$motif, motif))
  TRUE
}
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], unlist(l[!k]), collapse = " ; ") }
ecarts_ou_vrai <- function(e) if (length(e)) paste(e, collapse = " ; ") else TRUE
html <- function(s) {
  for (r in list(c("&", "&amp;"), c("<", "&lt;"), c(">", "&gt;"), c("\"", "&quot;"))) s <- gsub(r[1L], r[2L], s, fixed = TRUE)
  s
}
texte_de <- function(o) { s <- rawToChar(o); Encoding(s) <- "UTF-8"; s }

# Lecture d'un export écrit dans le fichier f, sans tablexp hors lire_texte()
# (AR3) : lignes en octets ; en-tête = lignes qui commencent par « # » ; lignes
# de la grammaire 1 = celles qui portent une tabulation ; corps relu par le
# lecteur de référence (ADR 0025, point 8.1), types tirés d'export/types.
# Recopiée dans le script des sous-processus (T1).
LECTEUR <- '
lire_export <- function(f) {
  o <- readBin(f, "raw", file.size(f))
  lf <- which(o == as.raw(10L))
  debut <- c(1L, lf[-length(lf)] + 1L)
  lignes <- lapply(seq_along(lf), function(i) if (debut[i] < lf[i]) o[debut[i]:(lf[i] - 1L)] else raw(0))
  diese <- vapply(lignes, function(r) length(r) >= 2L && r[1L] == as.raw(0x23) && r[2L] == as.raw(0x20), NA)
  tab <- vapply(lignes, function(r) any(r == as.raw(9L)), NA)
  gram <- which(diese & tab)
  sans_prefixe <- function(r) c(r[-(1:2)], as.raw(10L))
  h <- c(sans_prefixe(lignes[[1L]]), unlist(lapply(lignes[gram], sans_prefixe), use.names = FALSE))
  objet <- tablexp:::lire_texte(h, "tablexp export 1", "export")
  classes <- c(double = "numeric", integer = "integer", logical = "logical", character = "character",
               Date = "Date", factor = "character")[objet$export$types]
  valeurs <- utils::read.csv(f, comment.char = "#", quote = "\\"", na.strings = "", colClasses = unname(classes),
                             check.names = FALSE, encoding = "UTF-8", strip.white = FALSE, fill = FALSE)
  textes <- vapply(lignes[setdiff(which(diese & !tab), 1L)], function(r) { s <- rawToChar(r[-(1:2)]); Encoding(s) <- "UTF-8"; s }, "")
  list(octets = o, objet = objet, valeurs = valeurs, textes = textes, entete = sum(diese),
       premiere = rawToChar(lignes[[1L]]), diese = diese)
}
# Objet de l en-tete attendu pour la construction x (point 5.4).
objet_attendu <- function(x) {
  f <- x$fiche
  v <- x$table$valeurs
  list(fiche = f[intersect(intersect(tablexp:::ORDRE_CHAMPS_FICHE, tablexp:::CHAMPS_FICHE_EXPORT), names(f))],
       table = x$table[names(x$table) != "valeurs"],
       export = list(colonnes = names(v), types = unname(vapply(v, function(k) tablexp:::ecrire_valeurs(k, "texte", "t")$type, "")),
                     lignes = nrow(v)))
}
# Écarts d aller-retour (AR1 à AR3) d un export f de la construction x.
ecarts_aller_retour <- function(id, x, f) {
  e <- character(0)
  r <- lire_export(f)
  if (!identical(r$premiere, "# tablexp export 1")) e <- c(e, paste(id, ": premiere ligne"))
  if (!identical(r$objet, objet_attendu(x))) e <- c(e, paste(id, ": en-tete relu par lire_texte() non identical (AR3)"))
  v <- x$table$valeurs
  if (!identical(nrow(r$valeurs), r$objet$export$lignes)) e <- c(e, paste(id, ": nombre de lignes relues different de export/lignes"))
  for (k in c("qx", "intensite")) if (!identical(r$valeurs[[k]], v[[k]])) e <- c(e, paste(id, ": colonne", k, "non identical (AR1)"))
  if (!identical(sum(r$valeurs$intensite == Inf), sum(v$qx == 1))) e <- c(e, paste(id, ": nombre de Inf relus"))
  if (!identical(r$valeurs, v)) e <- c(e, paste(id, ": data.frame relu non identical a x$table$valeurs (AR2)"))
  e
}
'
eval(parse(text = LECTEUR, keep.source = FALSE))

# --- constructions ------------------------------------------------------------

REF <- new.env()
for (e_ in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8", keep.source = FALSE))
  eval(e_, REF)
rm(e_)
PLANS <- REF$plans_reference()
# Plans à étape productrice : table finale non NULL (ADR 0020, point 1), sans
# pondération par les montants (R33 exclue ; la table pondérée est éprouvée par
# les constructions XP et XF, ci-dessous, #632, #633).
PLANS_TABLE <- PLANS[vapply(PLANS, function(p) any(c("lissage", "positionnement") %in% names(p$plan$etapes)) &&
                                               is.null(p$plan$definition_montant), NA)]
ENTREES <- REF$entrees_des_plans(PLANS_TABLE)
construire <- function(p, donnees = NULL, roles = NULL, plan = p$plan, tables = REF$tables_du_plan(p)) {
  e <- ENTREES[[p$entree]]
  suppressWarnings(construire_table(if (is.null(donnees)) e$donnees else donnees,
                                    if (is.null(roles)) e$roles else roles, plan, tables_reference = tables))
}
X <- lapply(PLANS_TABLE, construire)
O <- lapply(X, ecrire_table_finale)
RAPPORTS <- lapply(X, function(x) texte_de(ecrire_rapport(x)))
MENTIONS <- lapply(X, function(x) tablexp:::selon_etat_de(tablexp:::MENTIONS_RAPPORT_PAR_ETAT_DE, tablexp:::etat_de_rapport(x)))
DOSSIER <- tempfile("export_")
dir.create(DOSSIER)
FICHIERS <- vapply(names(O), function(id) { f <- file.path(DOSSIER, paste0(id, ".csv")); writeBin(O[[id]], f); f }, "")
LUS <- lapply(FICHIERS, lire_export)

verifier(sprintf("jeu : %d plans de r\u00e9f\u00e9rence \u00e0 \u00e9tape productrice (%s), table finale non NULL pour chacun ; R15 et R18 \u00e0 R29 en font partie",
                 length(X), paste(names(X), collapse = ", ")),
         all(!vapply(X, function(x) is.null(x$table), NA)) && all(c("R15", sprintf("R%d", 18:29)) %in% names(X)))

# Construction à modalités adverses (entrée de R15, clé segment ; marge par
# table, sans fermeture, pour que la clé figure dans table/marge).
P15 <- PLANS_TABLE$R15
ADVERSES <- c("a\"b", "c,d;e", "#f", "g'h", " k ", "NA", "\u00e9t\u00e9 \u00ab x \u00bb")
avec_segment <- function(mods, marge = FALSE) {
  d <- ENTREES[[P15$entree]]$donnees
  d$segment <- mods[match(d$id_tete, unique(d$id_tete)) %% length(mods) + 1L]
  plan <- P15$plan
  plan$segmentation <- c("sexe", "segment")
  plan$etapes$lissage$plage_ages <- c(55, 90)
  plan$etapes <- plan$etapes[c("donnees", "exposition", "brut", "lissage")]
  plan$graine <- NULL
  if (marge) plan$etapes$marge <- list(echelle = "qx", cle_sexe = rep(c("H", "F"), each = length(mods)),
                                       cle_segment = rep(mods, 2L), facteur = rep(c(1, 1.2), each = length(mods)),
                                       provenance_facteur = rep("facteur du test", 2L * length(mods)),
                                       taux_techniques = c(0, 0.02), convention_paiement = "a_echoir")
  construire(P15, donnees = d, roles = c(ENTREES[[P15$entree]]$roles, segment = "segment"), plan = plan, tables = NULL)
}
XA <- avec_segment(ADVERSES, marge = TRUE)
OA <- ecrire_table_finale(XA)
FA <- file.path(DOSSIER, "adverses.csv")
writeBin(OA, FA)

# Construction à transition contrat (#581) : plan de R5 (en_cours -> rachat,
# unité contrat, aucune étape productrice parmi les références) avec l'étape
# lissage de R15 (Whittaker-Henderson quadratique, 20-90) : fixture, non
# référence. Fichier nommé contrat.csv : repris par le sous-processus de T1.
P5 <- PLANS$R5
plan_contrat <- P5$plan
plan_contrat$etapes$lissage <- P15$plan$etapes$lissage
XR <- construire(P5, plan = plan_contrat, tables = NULL)
OR <- ecrire_table_finale(XR)
FR <- file.path(DOSSIER, "contrat.csv")
writeBin(OR, FR)

# --- T1 : aller-retour (AR1 à AR4), sous les deux locales ---------------------

verifier("T1 AR1-AR3 (identit\u00e9 exacte), session des tests : chaque export relu par le lecteur de r\u00e9f\u00e9rence redonne x$table$valeurs (identical(), attributs compris ; qx et intensite, jeton Inf compris ; autant de Inf que de qx \u00e9gaux \u00e0 1) et son nombre de lignes \u00e9gal \u00e0 export/lignes ; l'en-t\u00eate relu par lire_texte() redonne l'objet list(fiche, table, export)",
         ecarts_ou_vrai(c(unlist(lapply(names(X), function(id) ecarts_aller_retour(id, X[[id]], FICHIERS[[id]]))),
                          ecarts_aller_retour("adverses", XA, FA), ecarts_aller_retour("contrat", XR, FR))))

verifier("T1 AR4 (valeur calcul\u00e9e \u00e0 la main) : octets bruts, UTF-8 valide, ni BOM ni CR, LF final, premi\u00e8re ligne \u00ab # tablexp export 1 \u00bb", {
  e <- character(0)
  for (id in c(names(O), "adverses")) {
    o <- if (identical(id, "adverses")) OA else O[[id]]
    if (!is.raw(o)) e <- c(e, paste(id, ": pas raw"))
    if (any(o == as.raw(0x0d))) e <- c(e, paste(id, ": CR"))
    if (identical(o[1:3], as.raw(c(0xef, 0xbb, 0xbf)))) e <- c(e, paste(id, ": BOM"))
    if (!identical(o[length(o)], as.raw(0x0a))) e <- c(e, paste(id, ": pas de LF final"))
    if (!validUTF8(rawToChar(o))) e <- c(e, paste(id, ": UTF-8 invalide"))
    if (!identical(o[1:19], charToRaw("# tablexp export 1\n"))) e <- c(e, paste(id, ": premi\u00e8re ligne"))
  }
  ecarts_ou_vrai(e)
})

verifier("T1 AR4 (identit\u00e9 exacte) : deux rendus du m\u00eame objet, et un rendu sous options(OutDec = \",\", scipen = 100, digits = 3) : m\u00eames octets ; deux constructions de R15 identiques hors execution : m\u00eames octets", {
  a <- ecrire_table_finale(X$R15)
  ancien <- options(OutDec = ",", scipen = 100, digits = 3)
  b <- tryCatch(ecrire_table_finale(X$R15), finally = options(ancien))
  c2 <- ecrire_table_finale(construire(P15))
  tous(list(rendus = identical(a, O$R15), options = identical(b, O$R15), constructions = identical(c2, O$R15)))
})

# Sous-processus sous LC_ALL=C et LC_ALL=C.UTF-8 : relecture (AR1 à AR3) et
# octets réécrits depuis les objets (AR4, locale).
saveRDS(c(X, list(adverses = XA, contrat = XR)), file.path(DOSSIER, "objets.rds"))
SCRIPT <- tempfile(fileext = ".R")
writeLines(c("library(tablexp, lib.loc = Sys.getenv(\"TABLEXP_BIBLIOTHEQUE\"))", LECTEUR,
             "dossier <- commandArgs(TRUE)[1L]",
             "X <- readRDS(file.path(dossier, 'objets.rds'))",
             "e <- character(0)",
             "for (id in names(X)) {",
             "  f <- file.path(dossier, paste0(id, '.csv'))",
             "  e <- c(e, ecarts_aller_retour(id, X[[id]], f))",
             "  if (!identical(ecrire_table_finale(X[[id]]), readBin(f, 'raw', file.size(f)))) e <- c(e, paste(id, ': octets differents (AR4)'))",
             "}",
             "cat('LOCALE', Sys.getlocale('LC_CTYPE'), '\\n')",
             "cat('ECARTS', length(e), paste(e, collapse = ' ; '), '\\n')"), SCRIPT)
for (loc in c("C", "C.UTF-8")) {
  r <- executer_rscript(SCRIPT, shQuote(DOSSIER), env = paste0("LC_ALL=", loc))
  verifier(sprintf("T1 AR1-AR4 (identit\u00e9 exacte), sous-processus LC_ALL=%s : relecture identical() du corps et de l'en-t\u00eate, octets r\u00e9\u00e9crits identiques, pour %d constructions, celle \u00e0 modalit\u00e9s adverses et celle \u00e0 transition contrat", loc, length(X)), {
    l <- trimws(sub("^LOCALE ", "", grep("^LOCALE ", r$sortie, value = TRUE)))
    ec <- trimws(sub("^ECARTS ", "", grep("^ECARTS ", r$sortie, value = TRUE)))
    if (r$statut == 0L && identical(l, loc) && identical(ec, "0")) TRUE
    else paste("statut", r$statut, ":", paste(r$sortie, collapse = " | "))
  })
}
unlink(SCRIPT)

verifier("T1 (valeur calcul\u00e9e \u00e0 la main) : lecteur de r\u00e9f\u00e9rence (fill = FALSE) : une ligne tronqu\u00e9e est refus\u00e9e ; un fichier coup\u00e9 \u00e0 une fin de ligne est relu avec une ligne de moins que export/lignes", {
  s <- strsplit(texte_de(O$R15), "\n", fixed = TRUE)[[1L]]
  n <- length(s)
  tronque <- tempfile(fileext = ".csv")
  writeLines(c(s[-n], sub(",[^,]*$", "", s[n])), tronque, useBytes = TRUE)
  coupe <- tempfile(fileext = ".csv")
  writeLines(s[-n], coupe, useBytes = TRUE)
  a <- tryCatch({ lire_export(tronque); "relu sans erreur" }, error = function(e) TRUE)
  b <- lire_export(coupe)
  unlink(c(tronque, coupe))
  tous(list(tronquee = a, coupe = identical(nrow(b$valeurs) + 1L, b$objet$export$lignes)))
})

# --- T2 : construction fermée et non fermée (critère de #437) -----------------

verifier("T2 (valeur calcul\u00e9e \u00e0 la main) : R15 (non ferm\u00e9e) et R18 (ferm\u00e9e) : colonnes etat, etat_construite, qx, intensite dans le corps ; textes de table/sorties dans l'en-t\u00eate ; R18 : table/zone_fermee avec provenance_age_fin_table et l_fin_sur_l_raccordement ; R15 : table/zone_fermee \u00e9crite NULL et mention table_non_fermee ; R18 : sans elle", {
  l15 <- strsplit(texte_de(O$R15), "\n", fixed = TRUE)[[1L]]
  l18 <- strsplit(texte_de(O$R18), "\n", fixed = TRUE)[[1L]]
  colonnes <- function(r) all(c("etat", "etat_construite", "qx", "intensite") %in% names(r$valeurs))
  tous(list(
    colonnes = colonnes(LUS$R15) && colonnes(LUS$R18),
    sorties = any(startsWith(l15, "# table/sorties/statut\tcharacter\t")) &&
              any(startsWith(l18, "# table/sorties/regle\tcharacter\t")),
    zone_r18 = any(startsWith(l18, "# table/zone_fermee/provenance_age_fin_table\tcharacter\t2\t")) &&
               any(startsWith(l18, "# table/zone_fermee/l_fin_sur_l_raccordement\tdouble\t2\t")),
    null_r15 = "# table/zone_fermee\tNULL\t0" %in% l15 && "# table/marge\tNULL\t0" %in% l15,
    mention_r15 = identical(LUS$R15$textes[startsWith(LUS$R15$textes, "table_non_fermee : ")],
                            paste0("table_non_fermee : ", MENTIONS$R15[["table_non_fermee"]])),
    sans_mention_r18 = !any(startsWith(LUS$R18$textes, "table_non_fermee : "))))
})

# Élément `ponderation` (#632 ; ADR 0025, annotation du 24/12/2026, (a) et
# (c)). Construction pondérée XP : entrée et plan de R32, positionnement par SMR
# sur la table de R8 ; nature à tabulation, guillemet et fin de ligne.
NATURE_XP <- "capital\tdit \"restant d\u00fb\"\nau 1er janvier"
XP <- local({
  e <- REF$tirer_entree("montants_reference")
  p <- PLANS$R32$plan
  p$definition_montant$nature <- NATURE_XP
  p$etapes$positionnement <- list(methode = "smr", table_reference = "tv", plage_ages = c(20, 90), niveau = 0.95)
  suppressWarnings(construire_table(e$donnees, e$roles, p, tables_reference = REF$tables_reference_r8()))
})
OP <- ecrire_table_finale(XP)
MP <- tablexp:::MENTIONS_RAPPORT
verifier("T2 (valeur calcul\u00e9e \u00e0 la main ; #632, crit\u00e8re 1) : sans pond\u00e9ration, x$table a huit \u00e9l\u00e9ments, le dernier, ponderation, NULL, dans les 19 plans \u00e0 table finale ; ligne table/ponderation NULL, une fois, dans l'export et dans le rapport fig\u00e9", {
  noms <- c("axes", "cles", "valeurs", "sorties", "intensite_analytique", "zone_fermee", "marge", "ponderation")
  e <- character(0)
  for (id in names(X)) {
    t <- X[[id]]$table
    if (!identical(names(t), noms) || !is.null(t$ponderation)) e <- c(e, paste(id, ": x$table"))
    if (sum(strsplit(texte_de(O[[id]]), "\n", fixed = TRUE)[[1L]] == "# table/ponderation\tNULL\t0") != 1L) e <- c(e, paste(id, ": export"))
    if (sum(gregexpr("table/ponderation", RAPPORTS[[id]], fixed = TRUE)[[1L]] > 0L) != 1L) e <- c(e, paste(id, ": rapport"))
  }
  if (length(X) != 19L) e <- c(e, paste(length(X), "plans"))
  ecarts_ou_vrai(e)
})
verifier("T2 (identit\u00e9 exacte et valeur calcul\u00e9e \u00e0 la main ; #632, crit\u00e8re 11 ; ADR 0025, annotation du 24/12/2026, (a) \u00e0 (c)) : table pond\u00e9r\u00e9e XP, nature \u00e0 tabulation, guillemet et fin de ligne : quatre lignes table/ponderation/, aller-retour identical() ; table_ponderee, qui nomme la d\u00e9finition \u00e9chapp\u00e9e, puis table_ponderee_certification, puis table_du_moment (#628), une ligne chacune, apr\u00e8s table_non_fermee, \u00e0 l'export et au rapport fig\u00e9 ; section etape_positionnement du rapport : positionnement_pondere, positionnement_forme_ponderee, positionnement_ecart_note, dans cet ordre, ni positionnement_methode ni positionnement_forme ; sans pond\u00e9ration, l'inverse ; aucune \u00e0 l'export", {
  f <- tempfile(fileext = ".csv")
  writeBin(OP, f)
  l <- strsplit(texte_de(OP), "\n", fixed = TRUE)[[1L]]
  lu <- lire_export(f)
  aller <- ecarts_aller_retour("pondere", XP, f)
  unlink(f)
  r <- strsplit(texte_de(ecrire_rapport(XP)), "\n", fixed = TRUE)[[1L]]
  chemins <- paste0("table/ponderation/", c("role", "nature", "date_mesure", "reassurance"))
  k <- sub(" : .*$", "", lu$textes)
  attendue <- paste0(MP[["table_ponderee_1"]], "\"capital\\tdit \\\"restant d\u00fb\\\"\\nau 1er janvier\"", MP[["table_ponderee_2"]],
                     "constant", MP[["table_ponderee_3"]], "brut", MP[["table_ponderee_4"]])
  tp <- lu$textes[k == "table_ponderee"]
  d <- match("<section id=\"table_finale\">", r)
  po <- match("<section id=\"etape_positionnement\">", r)
  par <- function(cles) paste0("<p>", html(unname(MP[cles])), "</p>")
  r10 <- strsplit(RAPPORTS$R10, "\n", fixed = TRUE)[[1L]]
  tous(list(lignes = all(vapply(chemins, function(q) sum(startsWith(l, paste0("# ", q, "\tcharacter\t1\t"))) == 1L, NA)),
            aller = ecarts_ou_vrai(aller), element = identical(lu$objet$table$ponderation$nature, NATURE_XP),
            ordre = identical(k[match("table_non_fermee", k) + 0:3],
                              c("table_non_fermee", "table_ponderee", "table_ponderee_certification", "table_du_moment")) &&
              sum(k %in% c("table_ponderee", "table_ponderee_certification")) == 2L,
            texte = if (identical(tp, paste0("table_ponderee : ", attendue))) TRUE else tp,
            certification = identical(lu$textes[k == "table_ponderee_certification"],
                                      paste0("table_ponderee_certification : ", MP[["table_ponderee_certification"]])),
            rapport = identical(r[d + 3:5], paste0("<p>", html(c(attendue, MP[["table_ponderee_certification"]], MP[["table_du_moment"]])), "</p>")),
            etape = identical(r[po + 2:4], par(c("positionnement_pondere", "positionnement_forme_ponderee", "positionnement_ecart_note"))) &&
              !any(r %in% par(c("positionnement_methode", "positionnement_forme"))) &&
              !any(MP[c("positionnement_pondere", "positionnement_forme_ponderee")] %in% sub("^[^:]* : ", "", lu$textes)),
            sans_ponderation = identical(r10[match("<section id=\"etape_positionnement\">", r10) + 2:4],
                                         par(c("positionnement_methode", "positionnement_forme", "positionnement_ecart_note"))),
            absentes = !any(grepl("table_ponderee", unlist(lapply(LUS, `[[`, "textes")), fixed = TRUE)) &&
              !any(vapply(html(unname(MP[c("positionnement_pondere", "positionnement_forme_ponderee")])), function(t)
                any(grepl(t, unlist(RAPPORTS), fixed = TRUE)), NA))))
})

# Table à la fois fermée et pondérée (#633) : construction XF, plan de R33 sur
# l'entrée de XP.
XF <- local({
  e <- REF$tirer_entree(PLANS$R33$entree)
  suppressWarnings(construire_table(e$donnees, e$roles, PLANS$R33$plan, tables_reference = REF$tables_du_plan(PLANS$R33)))
})
FXF <- file.path(DOSSIER, "fermee_ponderee.csv")
writeBin(ecrire_table_finale(XF), FXF)
LU_XF <- lire_export(FXF)
verifier("T2 (identit\u00e9 exacte et valeur calcul\u00e9e \u00e0 la main ; #633) : table finale ferm\u00e9e et pond\u00e9r\u00e9e XF (plan de R33) : aller-retour identical() ; une ligne zone_fermee et une ligne hypothese_zone_fermee par sexe (F, puis H), puis table_ponderee, table_ponderee_certification et table_du_moment, dans cet ordre et une fois chacune ; table_non_fermee absente ; intensite infinie \u00e0 125 ans (H) et 130 ans (F) seulement", {
  k <- sub(" : .*$", "", LU_XF$textes)
  zones <- rep(c("zone_fermee", "hypothese_zone_fermee"), 2L)
  attendues <- c(zones, "table_ponderee", "table_ponderee_certification", "table_du_moment")
  sexes <- regmatches(LU_XF$textes[k %in% zones], regexpr("sexe = \"[FH]\"", LU_XF$textes[k %in% zones]))
  inf <- LU_XF$valeurs[LU_XF$valeurs$intensite == Inf, ]
  tous(list(aller = ecarts_ou_vrai(ecarts_aller_retour("XF", XF, FXF)),
            ordre = if (identical(k[k %in% c(attendues, "table_non_fermee")], attendues)) TRUE
                    else paste(k[k %in% c(attendues, "table_non_fermee")], collapse = ", "),
            sexes = identical(sexes, sprintf("sexe = \"%s\"", c("F", "F", "H", "H"))),
            ponderation = identical(LU_XF$objet$table$ponderation, c(list(role = "montant"), PLANS$R33$plan$definition_montant)),
            fin = identical(inf$age[match(c("H", "F"), inf$sexe)], c(125L, 130L)) && nrow(inf) == 2L))
})

# Table finale dont l'étape incertitude rend les intervalles, sous un usage best
# estimate (#644) : construction XI, plan de R25 (table fermée, marge) avec l'étape.
XI <- local({
  plan <- PLANS$R25$plan
  k <- match("fermeture", names(plan$etapes))
  plan$etapes <- append(plan$etapes, list(incertitude = list(replications = 200, niveau = 0.9)), k)
  construire(PLANS$R25, plan = plan)
})
FI <- file.path(DOSSIER, "incertitude.csv")
writeBin(ecrire_table_finale(XI), FI)
LU_XI <- lire_export(FI)

# Marge par quantile sous un usage best estimate (#531) : construction XM, plan de
# R35 (table fermée, étape incertitude) avec la marge.
XM <- local({
  plan <- PLANS$R35$plan
  plan$validite_usage$usage_declare <- "best_estimate"
  plan$etapes <- append(plan$etapes, list(marge = list(
    echelle = "intensite_quantile", cle_sexe = c("H", "F"), cle_segment = character(0), quantile_niveau = c(0.95, 0.95),
    quantile_risque = "longevite", quantile_age = 65, quantile_duree = numeric(0), quantile_taux = 0.02,
    provenance_facteur = c("test", "test"), taux_techniques = 0, convention_paiement = "a_echoir")),
    match("incertitude", names(plan$etapes)))
  construire(PLANS$R35, plan = plan)
})
FM <- file.path(DOSSIER, "marge_quantile.csv")
writeBin(ecrire_table_finale(XM), FM)
LU_XM <- lire_export(FM)
verifier("T2 (identit\u00e9 exacte ; #644) : table finale ferm\u00e9e, avec marge, dont l'\u00e9tape incertitude rend les intervalles (XI, plan de R25) : aller-retour identical() ; mentions de R25, dont zone_fermee_best_estimate au texte de l'intervalle rendu, plus la seule ligne table_incertitude, apr\u00e8s table_apres_marge ; corps identical() \u00e0 celui de R25", {
  t <- LU_XI$textes; k <- sub(" : .*$", "", t); r <- LUS$R25$textes; kr <- sub(" : .*$", "", r); m <- MENTIONS$R25
  be <- k == "zone_fermee_best_estimate"
  tous(list(aller = ecarts_ou_vrai(ecarts_aller_retour("XI", XI, FI)),
            cles = identical(k, append(kr, "table_incertitude", match("table_apres_marge", kr))),
            best_estimate = identical(t[be], paste0("zone_fermee_best_estimate : ", m[["zone_fermee_best_estimate_incertitude"]])),
            autres = identical(t[!be & k != "table_incertitude"], r[kr != "zone_fermee_best_estimate"]),
            corps = identical(LU_XI$valeurs, LUS$R25$valeurs)))
})

verifier("T2 (identit\u00e9 exacte ; #531 ; ADR 0025, annotation du 28/12/2026) : export sous la marge par quantile (XM) : aller-retour identical() ; m\u00eames cl\u00e9s, dans le m\u00eame ordre, que l'export de XI, zone ferm\u00e9e comprise ; quatre mentions au texte de la marge par quantile, les textes du facteur d\u00e9clar\u00e9 absents ; niveau, risque et rente dans fiche/plan/etapes/marge ; \u00e9l\u00e9ment quantile de l'\u00e9tape non export\u00e9", {
  cle <- function(r) sub(" : .*$", "", r$textes)
  hors <- "validite_usage_l111_7"
  mentions <- c("zone_fermee_best_estimate", "table_apres_marge", "table_du_moment", "marge_usage")
  t <- LU_XM$textes; pm <- LU_XM$objet$fiche$plan$etapes$marge
  tous(list(aller = ecarts_ou_vrai(ecarts_aller_retour("XM", XM, FM)), cles = identical(setdiff(cle(LU_XM), hors), setdiff(cle(LU_XI), hors)),
            textes = identical(t[match(mentions, cle(LU_XM))], paste0(mentions, " : ", unname(MP[paste0(mentions, "_quantile")]))),
            absents = !any(vapply(c(mentions, "zone_fermee_best_estimate_incertitude"), function(k) any(endsWith(t, paste0(" : ", MP[[k]]))), NA)),
            plan = identical(pm$quantile_niveau, c(0.95, 0.95)) && identical(pm$quantile_risque, "longevite") && identical(pm$quantile_age, 65),
            quantile = !any(grepl("grandeur_quantile", readLines(FM, encoding = "UTF-8", warn = FALSE), fixed = TRUE))))
})

# --- T3 : mentions attendues par construction --------------------------------

cles_textes <- function(r) sub(" : .*$", "", r$textes)
ATTENDUES <- list(
  table_non_fermee = c("R10", "R13", "R15", "R16", "R17", "R22", "R24", "R28", "R29", "R34"),
  zone_fermee = c("R18", "R19", "R20", "R21", "R23", "R25", "R26", "R27", "R35"),
  zone_fermee_best_estimate = c("R25", "R27"),
  table_apres_marge = c("R25", "R26", "R27"),
  # #644 : plans dont l'étape incertitude rend ses intervalles.
  table_incertitude = c("R34", "R35"),
  marge_usage = c("R25", "R26", "R27"),
  validite_usage_l111_7 = c("R23", "R24", "R25", "R27"),
  table_unique_mention_a = c("R21", "R26"),
  table_unique_mention_b = "R22",
  table_unique_rappel_b = "R22",
  # #628 : toute table finale d'une transition d'arrivée deces.
  table_du_moment = names(X))
verifier("T3 (valeur calcul\u00e9e \u00e0 la main) : mentions pr\u00e9sentes dans les constructions attendues, absentes des autres (non ferm\u00e9e, zone ferm\u00e9e, best estimate, marge, L111-7, voie A, voie B, table du moment), dans les plans R10 \u00e0 R35 \u00e0 table finale, hors pond\u00e9ration", {
  e <- character(0)
  for (k in names(ATTENDUES)) for (id in names(X)) {
    present <- k %in% cles_textes(LUS[[id]])
    if (!identical(present, id %in% ATTENDUES[[k]])) e <- c(e, sprintf("%s : %s %s", id, k, if (present) "inattendue" else "absente"))
  }
  ecarts_ou_vrai(e)
})

verifier("T3 (valeur calcul\u00e9e \u00e0 la main) : une ligne zone_fermee et une ligne hypothese_zone_fermee par ligne de table/zone_fermee ; R21 (voie A) : libell\u00e9 \u00ab table finale d'un sexe \u00bb ; R25 : 12 jetons Inf dans intensite, chacun \u00e0 un qx \u00e9gal \u00e0 1 ; R19 et R27 : table/intensite_analytique \u00e9crite ; R21, R25, R26 : \u00e9crite NULL ; R20 : param\u00e8tres de Coale-Kisker sous fiche/plan/etapes/fermeture", {
  e <- character(0)
  for (id in names(X)) {
    z <- X[[id]]$table$zone_fermee
    n <- if (is.null(z)) 0L else nrow(z)
    k <- cles_textes(LUS[[id]])
    if (sum(k == "zone_fermee") != n || sum(k == "hypothese_zone_fermee") != n) e <- c(e, paste(id, ": lignes de zone ferm\u00e9e"))
  }
  t21 <- LUS$R21$textes[cles_textes(LUS$R21) == "zone_fermee"]
  if (!all(startsWith(t21, paste0("zone_fermee : ", MENTIONS$R21[["zone_1_par_sexe"]])))) e <- c(e, "R21 : libell\u00e9 par sexe")
  v25 <- LUS$R25$valeurs
  if (sum(v25$intensite == Inf) != 12L || !all(v25$qx[v25$intensite == Inf] == 1)) e <- c(e, "R25 : jetons Inf")
  l <- function(id) strsplit(texte_de(O[[id]]), "\n", fixed = TRUE)[[1L]]
  for (id in c("R19", "R27")) if (!any(startsWith(l(id), "# table/intensite_analytique/@colonnes\t"))) e <- c(e, paste(id, ": intensite_analytique"))
  for (id in c("R21", "R25", "R26")) if (!("# table/intensite_analytique\tNULL\t0" %in% l(id))) e <- c(e, paste(id, ": intensite_analytique NULL"))
  if (!any(startsWith(l("R20"), "# fiche/plan/etapes/fermeture/"))) e <- c(e, "R20 : fiche/plan/etapes/fermeture")
  ecarts_ou_vrai(e)
})

# --- T4 : intégrité, refus ----------------------------------------------------

verifier("T4 (valeur calcul\u00e9e \u00e0 la main) : refus de l'export, module rapport, messages \u00ab Export de la table finale : \u00bb : objet alt\u00e9r\u00e9 d'un ulp (objet_modifie), classe (rapport_objet_invalide), version de fiche (version_fiche_non_admise), table finale absente (export_table_absente) ; ecrire_rapport() refuse le m\u00eame objet alt\u00e9r\u00e9 avec son message d'avant #437", {
  x <- X$R15
  x1 <- x; x1$table$valeurs$qx[1L] <- x1$table$valeurs$qx[1L] * (1 + 2^-52)
  x3 <- x; x3$fiche$version_fiche <- 7L
  p0 <- P15$plan
  p0$etapes <- p0$etapes[c("donnees", "exposition", "brut")]
  p0$graine <- NULL
  x0 <- construire(P15, plan = p0, tables = NULL)
  r1 <- refus_de(ecrire_table_finale(x1))
  r1r <- refus_de(ecrire_rapport(x1))
  r2 <- refus_de(ecrire_table_finale(structure(list(), class = "autre")))
  r3 <- refus_de(ecrire_table_finale(x3))
  r0 <- refus_de(ecrire_table_finale(x0))
  debut <- function(r) !is.null(r) && startsWith(conditionMessage(r), "Export de la table finale : ")
  tous(list(
    ulp = controle(r1, "objet_modifie"), ulp_message = debut(r1) &&
      endsWith(conditionMessage(r1), "L'export n'\u00e9crit un objet que tel que construire_table() l'a rendu."),
    rapport = controle(r1r, "objet_modifie"),
    rapport_message = !is.null(r1r) && startsWith(conditionMessage(r1r), "Rapport fig\u00e9 : objet modifi\u00e9 apr\u00e8s sa construction : ") &&
      endsWith(conditionMessage(r1r), "Le rapport ne restitue un objet que tel que construire_table() l'a rendu."),
    classe = controle(r2, "rapport_objet_invalide"), classe_message = debut(r2),
    version = controle(r3, "version_fiche_non_admise"), version_message = debut(r3) &&
      endsWith(conditionMessage(r3), "l'export d'un objet d'une autre version s'\u00e9crit avec le code qui l'a construit."),
    table_absente = controle(r0, "export_table_absente"), table_absente_message = debut(r0) && is.null(x0$table),
    rapport_sans_table = is.raw(ecrire_rapport(x0))))
})

verifier("T4 (valeur calcul\u00e9e \u00e0 la main) : etat_de_rapport(x, \"export\") nomme l'export ; etat_de_rapport(x) garde le message d'avant #437", {
  x <- X$R15; x$fiche$transition_code <- "inconnu"
  a <- refus_de(tablexp:::etat_de_rapport(x, "export"))
  b <- refus_de(tablexp:::etat_de_rapport(x))
  tous(list(export = controle(a, "rapport_objet_invalide"),
            export_message = grepl("^Export de la table finale : .*l'\u00e9tat de d\u00e9part, qui choisit les mentions de l'export, n'est pas d\u00e9termin\u00e9\\.$", conditionMessage(a)),
            rapport_message = grepl("^Rapport fig\u00e9 : .*l'\u00e9tat de d\u00e9part, qui choisit les mentions du rapport, n'est pas d\u00e9termin\u00e9\\.$", conditionMessage(b))))
})

verifier("T4 (identit\u00e9 exacte) : message objet_modifie des lignes conserv\u00e9es remplac\u00e9es par une liste (lignes_conservees <- list(1), R15) : texte attendu, \u00e0 l'octet, pour ecrire_rapport() et pour ecrire_table_finale() (package install\u00e9 sous UTF-8 par la batterie ; une installation sous C n'est pas \u00e9prouv\u00e9e ici)", {
  x <- X$R15
  x$etapes$donnees$resultat$lignes_conservees <- list(1)
  milieu <- paste("objet modifi\u00e9 apr\u00e8s sa construction : etapes/donnees/resultat/lignes_conservees (copie de",
                  "l'entr\u00e9e, hors de l'empreinte du r\u00e9sultat) n'est pas un data.frame (liste de classe",
                  "data.frame) ; valeur lue : objet de type list, de classe list.")
  a <- refus_de(ecrire_rapport(x))
  b <- refus_de(ecrire_table_finale(x))
  attendu_a <- paste("Rapport fig\u00e9 :", milieu, "Le rapport ne restitue un objet que tel que construire_table() l'a rendu.")
  attendu_b <- paste("Export de la table finale :", milieu,
                     "L'export n'\u00e9crit un objet que tel que construire_table() l'a rendu.")
  tous(list(rapport = controle(a, "objet_modifie"), export = controle(b, "objet_modifie"),
            rapport_texte = identical(charToRaw(conditionMessage(a)), charToRaw(enc2utf8(attendu_a))),
            export_texte = identical(charToRaw(conditionMessage(b)), charToRaw(enc2utf8(attendu_b)))))
})

# --- T5 : partition des champs de la fiche -----------------------------------

verifier("T5 (valeur calcul\u00e9e \u00e0 la main) : CHAMPS_FICHE_EXPORT et CHAMPS_FICHE_HORS_EXPORT partitionnent ORDRE_CHAMPS_FICHE (25 et 3, sans doublon ni recouvrement) ; roles et avertissement_unite retenus ; hypotheses_brut, hypotheses_recette, generateur renvoy\u00e9s ; chaque \u00e9l\u00e9ment de x$table hors valeurs est dans l'en-t\u00eate", {
  a <- tablexp:::CHAMPS_FICHE_EXPORT
  b <- tablexp:::CHAMPS_FICHE_HORS_EXPORT
  o <- tablexp:::ORDRE_CHAMPS_FICHE
  e <- character(0)
  for (id in names(X)) {
    l <- strsplit(texte_de(O[[id]]), "\n", fixed = TRUE)[[1L]]
    for (k in setdiff(names(X[[id]]$table), "valeurs"))
      if (!any(startsWith(l, paste0("# table/", k, "\t")) | startsWith(l, paste0("# table/", k, "/")))) e <- c(e, paste(id, k))
  }
  tous(list(
    partition = setequal(c(a, b), o) && !length(intersect(a, b)) && !anyDuplicated(a) && !anyDuplicated(b) &&
      length(a) == 25L && length(b) == 3L,
    ordre = identical(a, o[o %in% a]),
    retenus = all(c("roles", "avertissement_unite") %in% a),
    renvoyes = setequal(b, c("hypotheses_brut", "hypotheses_recette", "generateur")),
    table = ecarts_ou_vrai(e)))
})

# --- T6 : mentions reprises par référence (règle 7.1) -------------------------

verifier("T6 (identit\u00e9 exacte) : chaque ligne de texte dont la cl\u00e9 est une mention de MENTIONS_RAPPORT_PAR_ETAT_DE (jeu de l'\u00e9tat de d\u00e9part) est identical() \u00e0 l'\u00e9l\u00e9ment de la constante, et figure, \u00e9chapp\u00e9e, dans ecrire_rapport() du m\u00eame objet ; lignes zone_fermee et hypothese_zone_fermee : en paragraphe du rapport ; conventions : \u00e9gales aux lignes de CONVENTIONS_TEXTE (sauf doubles) ; ligne code : compos\u00e9e de lecture_7_fin et de l'empreinte du code", {
  e <- character(0)
  conv <- tablexp:::CONVENTIONS_TEXTE
  me <- tablexp:::MENTIONS_EXPORT
  for (id in c(names(X))) {
    m <- MENTIONS[[id]]
    t <- LUS[[id]]$textes
    k <- sub(" : .*$", "", t)
    v <- substring(t, nchar(k) + 4L)
    for (i in seq_along(t)) {
      if (k[i] %in% names(m)) {
        if (!identical(v[i], m[[k[i]]])) e <- c(e, paste(id, k[i], ": texte diff\u00e9rent de la constante"))
        if (!grepl(html(v[i]), RAPPORTS[[id]], fixed = TRUE)) e <- c(e, paste(id, k[i], ": absent du rapport"))
      }
      if (k[i] %in% c("zone_fermee", "hypothese_zone_fermee") &&
          !grepl(paste0("<p>", html(v[i]), "</p>"), RAPPORTS[[id]], fixed = TRUE))
        e <- c(e, paste(id, k[i], ": paragraphe absent du rapport"))
    }
    n_conv <- setdiff(names(conv), "doubles")
    libelles <- ifelse(n_conv == "cha\u00eenes", me[["chaines_entete"]], n_conv)
    if (!identical(unname(v[match(libelles, k)]), unname(conv[n_conv]))) e <- c(e, paste(id, ": conventions"))
    code <- paste0(me[["code"]], "\"", tablexp:::EMPREINTE_CODE, "\"", m[["lecture_7_fin"]])
    if (!identical(v[k == "code"], code)) e <- c(e, paste(id, ": ligne code"))
    if ("doubles" %in% k && identical(v[k == "doubles"], conv[["doubles"]])) e <- c(e, paste(id, ": ligne doubles de CONVENTIONS_TEXTE reprise"))
  }
  ecarts_ou_vrai(e)
})

verifier("T6 (valeur calcul\u00e9e \u00e0 la main) : le contr\u00f4le de la r\u00e8gle A2 (tests/controles/table_unique_construite.R) passe sur l'arbre", {
  r <- executer_rscript(file.path(RACINE, "tests", "controles", "table_unique_construite.R"))
  if (r$statut == 0L) TRUE else paste(r$sortie, collapse = " | ")
})

# --- T7 : sélecteurs de la voie B et de la voie A (#577) ----------------------

verifier("T7 (identit\u00e9 exacte) : sur chaque construction, voie_population_regroupee(fiche/plan/etapes/table_unique) vaut TRUE si et seulement si etapes/table_unique/parametres/voie vaut population_regroupee ; table_unique_mention_b est dans l'export si et seulement si elle est dans le rapport fig\u00e9 du m\u00eame objet", {
  e <- character(0)
  for (id in names(X)) {
    x <- X[[id]]
    a <- tablexp:::voie_population_regroupee(x$fiche$plan$etapes$table_unique)
    b <- identical(x$etapes$table_unique$parametres$voie, "population_regroupee")
    if (!identical(a, b)) e <- c(e, paste(id, ": s\u00e9lecteurs en d\u00e9saccord"))
    m <- MENTIONS[[id]]
    dans_export <- "table_unique_mention_b" %in% cles_textes(LUS[[id]])
    dans_rapport <- grepl(paste0("<p>", html(m[["table_unique_mention_b"]]), "</p>"), RAPPORTS[[id]], fixed = TRUE)
    if (!identical(dans_export, dans_rapport)) e <- c(e, paste(id, ": M8 export", dans_export, "rapport", dans_rapport))
  }
  if (!any(vapply(X, function(x) identical(x$etapes$table_unique$parametres$voie, "population_regroupee"), NA))) e <- c(e, "aucune voie B")
  ecarts_ou_vrai(e)
})

verifier("T7 (identit\u00e9 exacte ; #577) : sur chaque construction, voie_combinaison(fiche/plan/etapes/table_unique) vaut TRUE si et seulement si etapes/table_unique/parametres/voie vaut combinaison (s\u00e9lecteur du rapport fig\u00e9) ; table_unique_mention_a est dans l'export si et seulement si elle est dans le rapport fig\u00e9 du m\u00eame objet ; au moins une voie A", {
  e <- character(0)
  for (id in names(X)) {
    x <- X[[id]]
    a <- tablexp:::voie_combinaison(x$fiche$plan$etapes$table_unique)
    b <- identical(x$etapes$table_unique$parametres$voie, "combinaison")
    if (!identical(a, b)) e <- c(e, paste(id, ": s\u00e9lecteurs en d\u00e9saccord"))
    m <- MENTIONS[[id]]
    dans_export <- "table_unique_mention_a" %in% cles_textes(LUS[[id]])
    dans_rapport <- grepl(paste0("<p>", html(m[["table_unique_mention_a"]]), "</p>"), RAPPORTS[[id]], fixed = TRUE)
    if (!identical(dans_export, dans_rapport)) e <- c(e, paste(id, ": mention A export", dans_export, "rapport", dans_rapport))
  }
  if (!any(vapply(X, function(x) identical(x$etapes$table_unique$parametres$voie, "combinaison"), NA))) e <- c(e, "aucune voie A")
  ecarts_ou_vrai(e)
})

verifier("T7 (valeur calcul\u00e9e \u00e0 la main ; #577) : voie_combinaison() vaut TRUE sous combinaison_qx et combinaison_lx, FALSE sous population_regroupee, sans \u00e9tape (NULL) et pour toute valeur non canonique (combinaison, majuscule, deux voies, NA, cha\u00eene vide, voie nomm\u00e9e, voie absente, facteur, vecteur hors liste) ; jumeau de voie_population_regroupee() : sur chaque voie de VOIES_TABLE_UNIQUE, exactement un des deux pr\u00e9dicats vaut TRUE", {
  vc <- tablexp:::voie_combinaison
  vb <- tablexp:::voie_population_regroupee
  et <- function(v) list(voie = v, cle_segment = character(0))
  cas <- list(qx = list(et("combinaison_qx"), TRUE), lx = list(et("combinaison_lx"), TRUE),
              b = list(et("population_regroupee"), FALSE), null = list(NULL, FALSE),
              combinaison = list(et("combinaison"), FALSE), majuscule = list(et("Combinaison_qx"), FALSE),
              deux = list(et(c("combinaison_qx", "combinaison_lx")), FALSE), na = list(et(NA_character_), FALSE),
              vide = list(et(""), FALSE), nommee = list(et(c(v = "combinaison_qx")), FALSE),
              absente = list(list(cle_segment = character(0)), FALSE), facteur = list(et(factor("combinaison_qx")), FALSE),
              hors_liste = list(c(voie = "combinaison_qx"), FALSE))
  r <- lapply(cas, function(k) { v <- vc(k[[1L]]); if (identical(v, k[[2L]])) TRUE else paste("vaut", format(v)) })
  voies <- tablexp:::VOIES_TABLE_UNIQUE
  jumeau <- vapply(voies, function(v) vc(et(v)) + vb(et(v)) == 1L, NA)
  tous(c(r, list(jumeau = if (all(jumeau)) TRUE else paste(voies[!jumeau], collapse = ", "))))
})

verifier("T7 (valeur calcul\u00e9e \u00e0 la main ; #577 ; ADR 0025, point 1.2.1) : textes_export() n'\u00e9crit aucun nom de voie (aucune cha\u00eene de son corps dans VOIES_TABLE_UNIQUE ni VOIE_RESTITUEE_TABLE_UNIQUE) et appelle les deux pr\u00e9dicats voie_population_regroupee() et voie_combinaison()", {
  b <- body(tablexp:::textes_export)
  chaines <- character(0)
  visiter <- function(z) {
    if (is.character(z)) chaines <<- c(chaines, z)
    else if (is.call(z) || is.pairlist(z)) for (i in seq_along(z)) if (!identical(z[[i]], quote(expr = ))) visiter(z[[i]])
  }
  visiter(b)
  voies <- unique(c(tablexp:::VOIES_TABLE_UNIQUE, unname(tablexp:::VOIE_RESTITUEE_TABLE_UNIQUE)))
  tous(list(litteraux = if (length(k <- intersect(chaines, voies))) paste("noms de voie :", paste(k, collapse = ", ")) else TRUE,
            predicats = all(c("voie_population_regroupee", "voie_combinaison") %in% all.names(b))))
})

# Écarts de la ligne table_unique_mention_a dans les lignes de texte `t` d'un
# export (clé, texte) : sous la voie A (`voie_a`), une seule ligne, en dernière
# ligne de texte, texte identical() à `mention` ; hors voie A, aucune. Aucune
# autre mention de la voie A (par sa clé ou par son texte), sous aucune voie.
ecarts_mention_a <- function(t, m, voie_a) {
  k <- sub(" : .*$", "", t)
  v <- substring(t, nchar(k) + 4L)
  n <- sum(k == "table_unique_mention_a")
  e <- character(0)
  if (voie_a) {
    if (n != 1L) e <- c(e, sprintf("ligne pr\u00e9sente %d fois", n))
    else {
      if (!identical(k[length(k)], "table_unique_mention_a")) e <- c(e, "pas en fin d'en-t\u00eate")
      if (!identical(v[k == "table_unique_mention_a"], unname(m[["table_unique_mention_a"]]))) e <- c(e, "texte diff\u00e9rent de la constante")
    }
  } else if (n) e <- c(e, "ligne hors voie A")
  autres <- grep("^table_unique_(par_sexe|effectif_sans_effet|effet_structure)", names(m), value = TRUE)
  if (length(autres) != 6L) e <- c(e, sprintf("%d mentions de la voie A hors export dans la constante au lieu de 6", length(autres)))
  for (a in autres) if (a %in% k || any(grepl(m[[a]], t, fixed = TRUE))) e <- c(e, paste(a, "dans l'export"))
  e
}

# Construction de voie A en q_x, à la pondération 0,5 (fixture, non
# référence) : plan de R21, voie combinaison_qx (âges de fin de table rendus
# communs, la combinaison en q_x l'exigeant).
P21 <- PLANS_TABLE$R21
plan_qx <- P21$plan
plan_qx$etapes$table_unique <- list(voie = "combinaison_qx", cle_segment = character(0), poids_hommes = 0.5,
                                    provenance_poids_hommes = "pond\u00e9ration de la fixture du test, non calibr\u00e9e",
                                    effet_structure = "aucune")
plan_qx$etapes$fermeture$age_fin_table <- rep(max(plan_qx$etapes$fermeture$age_fin_table), 2L)
XQ <- construire(P21, plan = plan_qx)
FQ <- file.path(DOSSIER, "voie_a_qx.csv")
writeBin(ecrire_table_finale(XQ), FQ)

verifier("T7 (identit\u00e9 exacte ; #577) : table_unique_mention_a une seule fois, en derni\u00e8re ligne de texte de l'en-t\u00eate, texte identical() \u00e0 l'\u00e9l\u00e9ment de MENTIONS_RAPPORT_PAR_ETAT_DE, sous la voie A (R21, R26 en combinaison_lx \u00e0 0,6 ; fixture en combinaison_qx \u00e0 0,5) ; absente ailleurs ; table_unique_par_sexe, table_unique_effectif_sans_effet et les mentions de l'effet de structure absentes de tout export", {
  e <- character(0)
  for (id in names(X)) {
    r <- ecarts_mention_a(LUS[[id]]$textes, MENTIONS[[id]], tablexp:::voie_combinaison(X[[id]]$fiche$plan$etapes$table_unique))
    if (length(r)) e <- c(e, paste(id, ":", r))
  }
  mq <- tablexp:::selon_etat_de(tablexp:::MENTIONS_RAPPORT_PAR_ETAT_DE, tablexp:::etat_de_rapport(XQ))
  rq <- ecarts_mention_a(lire_export(FQ)$textes, mq, TRUE)
  if (!identical(XQ$fiche$plan$etapes$table_unique$poids_hommes, 0.5) ||
      !identical(XQ$etapes$table_unique$parametres$voie, "combinaison")) rq <- c(rq, "fixture hors de sa voie ou de sa pond\u00e9ration")
  ecarts_ou_vrai(c(e, if (length(rq)) paste("fixture q_x :", rq)))
})

verifier("T7 (valeur calcul\u00e9e \u00e0 la main ; #577) : t\u00e9moins en \u00e9chec du contr\u00f4le de la ligne table_unique_mention_a sur l'en-t\u00eate de R21 mut\u00e9 : ligne retir\u00e9e, dupliqu\u00e9e, d\u00e9plac\u00e9e avant la ligne pr\u00e9c\u00e9dente, texte alt\u00e9r\u00e9 (un caract\u00e8re de moins) ; ligne pr\u00e9sente hors voie A ; mention table_unique_par_sexe ajout\u00e9e", {
  t <- LUS$R21$textes
  m <- MENTIONS$R21
  k <- which(startsWith(t, "table_unique_mention_a : "))
  if (length(k) != 1L || !identical(ecarts_mention_a(t, m, TRUE), character(0))) return("\u00e9tat de r\u00e9f\u00e9rence non conforme")
  n <- length(t)
  mutations <- list(retiree = t[-k], dupliquee = c(t, t[k]), deplacee = c(t[seq_len(k - 2L)], t[k], t[k - 1L], t[-seq_len(k)]),
                    alteree = replace(t, k, substr(t[k], 1L, nchar(t[k]) - 1L)),
                    par_sexe = c(t, paste0("table_unique_par_sexe : ", m[["table_unique_par_sexe"]])))
  r <- lapply(mutations, function(u) if (length(ecarts_mention_a(u, m, TRUE))) TRUE else "mutation non d\u00e9tect\u00e9e")
  r$hors_voie_a <- if (length(ecarts_mention_a(t, m, FALSE))) TRUE else "mutation non d\u00e9tect\u00e9e"
  r$position <- if (identical(k, n)) TRUE else "R21 : mention pas en derni\u00e8re ligne de texte"
  tous(r)
})

# --- T8 : cas adverses du corps -----------------------------------------------

verifier("T8 (identit\u00e9 exacte) : modalit\u00e9s de segment \u00e0 guillemet, virgule, point-virgule, #, apostrophe, espaces de bord, \"NA\" et non ASCII : relues \u00e0 l'identique dans le corps (lecteur de r\u00e9f\u00e9rence) et dans l'en-t\u00eate (table/marge/segment, lire_texte()) ; \"NA\" reste une cha\u00eene", {
  r <- lire_export(FA)
  tous(list(corps = identical(r$valeurs, XA$table$valeurs),
            modalites = setequal(unique(r$valeurs$segment), ADVERSES) && !anyNA(r$valeurs$segment),
            entete = identical(r$objet$table$marge$segment, XA$table$marge$segment) &&
              setequal(r$objet$table$marge$segment, ADVERSES)))
})

# Seconde barrière (ADR 0025, annotation du 25/12/2026, (b)) : une modalité vide,
# ou à LF ou CR, est refusée en amont (segment_manquant, #569 ;
# segment_caractere_de_controle, #576) ; appel direct.
refus_champs <- function(v, motif, lignes) {
  r <- refus_de(tablexp:::champs_csv(v, "table/valeurs/segment"))
  c1 <- controle(r, motif)
  if (!isTRUE(c1)) return(c1)
  if (!identical(r$details, list(chemin = "table/valeurs/segment", lignes = lignes))) return("details")
  startsWith(conditionMessage(r), "Export de la table finale : ") &&
    grepl(sprintf("table/valeurs/segment (ligne %d de", lignes[1L]), conditionMessage(r), fixed = TRUE) &&
    endsWith(conditionMessage(r), "L'export ne r\u00e9\u00e9crit aucune valeur de l'objet.")
}
verifier("T8 (valeur calcul\u00e9e \u00e0 la main ; #569) : champs_csv(), appel direct : cha\u00eene vide, character et facteur : export_chaine_vide, colonne et lignes cit\u00e9es", {
  v <- c("b", "", NA, "")
  tous(list(character = refus_champs(v, "export_chaine_vide", c(2L, 4L)), facteur = refus_champs(factor(v), "export_chaine_vide", c(2L, 4L))))
})
verifier("T8 (valeur calcul\u00e9e \u00e0 la main ; #576) : champs_csv(), appel direct : LF, CR, character et facteur : export_caractere_de_controle, colonne et lignes cit\u00e9es ; tabulation \u00e9crite telle quelle", {
  l <- lapply(c(lf = "a\nb", cr = "a\rb"), function(s) {
    v <- c("b", s, NA, s)
    tous(list(character = refus_champs(v, "export_caractere_de_controle", c(2L, 4L)),
              facteur = refus_champs(factor(v), "export_caractere_de_controle", c(2L, 4L))))
  })
  tous(c(l, tabulation = identical(tablexp:::champs_csv("i\tj", "c"), list(type = "character", champs = "\"i\tj\""))))
})
# Objet construit avant #576 : modalité à LF ou CR posée dans la table finale,
# empreinte recalculée (procédé de test_rapport.R, reconsigne()).
verifier("T8 (valeur calcul\u00e9e \u00e0 la main ; #576) : objet ant\u00e9rieur \u00e0 modalit\u00e9 \u00e0 LF ou \u00e0 CR : ecrire_table_finale() refuse, chemin table/valeurs/segment et lignes cit\u00e9s ; ecrire_rapport() rend des octets", {
  tous(lapply(c(lf = "a\nb", cr = "a\rb"), function(s) {
    x <- XA
    l <- which(x$table$valeurs$segment == "NA")
    x$table$valeurs$segment[l] <- s
    x$fiche$empreintes$resultat <- tablexp:::empreinte_resultat(x)
    r <- refus_de(ecrire_table_finale(x))
    c1 <- controle(r, "export_caractere_de_controle")
    if (!isTRUE(c1)) return(c1)
    if (!identical(r$details, list(chemin = "table/valeurs/segment", lignes = l))) return("details")
    is.raw(ecrire_rapport(x))
  }))
})
verifier("T8 (valeur calcul\u00e9e \u00e0 la main ; #576) : m\u00eame plan, modalit\u00e9 vide, \u00e0 LF, \u00e0 CR ou \u00e0 tabulation : construire_table() refuse la base, aucune table n'atteint l'export", {
  f <- function(s) refus_de(avec_segment(c(s, "b")))
  sc <- "segment_caractere_de_controle"
  r <- f("")
  tous(list(vide = if (identical(names(r$details$lignes), "segment_manquant")) controle(r, "ligne_invalide", "donnees") else "motif de ligne",
            lf = controle(f("a\nb"), sc, "donnees"), cr = controle(f("a\rb"), sc, "donnees"), tab = controle(f("i\tj"), sc, "donnees")))
})

verifier("T8 (identit\u00e9 exacte) : champs_csv() sur des colonnes Date, logical et factor : relues par le lecteur de r\u00e9f\u00e9rence (Date, logical ; factor relu en character \u00e9gal \u00e0 ses libell\u00e9s), NA en champ vide, NaN distinct de NA", {
  d <- data.frame(a = as.Date(c("2020-01-31", NA, "1999-12-31")), b = c(TRUE, NA, FALSE),
                  f = factor(c("x\"y", NA, "\u00e9")), n = c(NaN, NA, 1.5), stringsAsFactors = FALSE)
  k <- lapply(names(d), function(n) tablexp:::champs_csv(d[[n]], n))
  types <- vapply(k, function(c) c$type, "")
  f <- tempfile(fileext = ".csv")
  writeBin(charToRaw(enc2utf8(paste0(c(paste0("\"", names(d), "\"", collapse = ","),
                                       do.call(paste, c(lapply(k, function(c) c$champs), sep = ","))), "\n", collapse = ""))), f)
  cl <- c(double = "numeric", integer = "integer", logical = "logical", character = "character", Date = "Date",
          factor = "character")[types]
  v <- utils::read.csv(f, comment.char = "#", quote = "\"", na.strings = "", colClasses = unname(cl),
                       check.names = FALSE, encoding = "UTF-8", strip.white = FALSE, fill = FALSE)
  unlink(f)
  attendu <- d
  attendu$f <- levels(d$f)[unclass(d$f)]
  tous(list(types = identical(types, c("Date", "logical", "factor", "double")), relu = identical(v, attendu),
            nan = is.nan(v$n[1L]) && is.na(v$n[2L]) && !is.nan(v$n[2L])))
})

# --- T9 : rapport figé inchangé (mesuré au commit, voir le tableau avant / après) ---
# Les octets du rapport figé des constructions de référence sont comparés
# avant et après #437 hors du dépôt (deux bibliothèques ; seule la ligne
# lecture_7 diffère, par l'empreinte du code) ; ici, la composition des
# mentions de la section table_finale par mentions_table_finale() :

verifier("T9 (identit\u00e9 exacte) : la section table_finale du rapport fig\u00e9 porte, en t\u00eate, un paragraphe par mention de mentions_table_finale(), dans l'ordre", {
  e <- character(0)
  for (id in names(X)) {
    l <- strsplit(RAPPORTS[[id]], "\n", fixed = TRUE)[[1L]]
    d <- match("<section id=\"table_finale\">", l)
    t <- tablexp:::mentions_table_finale(X[[id]], MENTIONS[[id]])
    if (!identical(l[d + 1L + seq_along(t)], paste0("<p>", html(unname(t)), "</p>"))) e <- c(e, id)
  }
  ecarts_ou_vrai(e)
})

verifier("#628 (valeur calcul\u00e9e \u00e0 la main ; ADR 0025, annotation du 24/12/2026, (b)) : table_du_moment, derni\u00e8re mention de mentions_table_finale(), une fois \u00e0 l'export et une fois au rapport fig\u00e9 pour chaque table finale d'arriv\u00e9e deces ; absente de la construction \u00e0 transition contrat (texte des deux jeux) et du rapport d'une construction sans table finale", {
  p <- function(jeu) paste0("<p>", html(unname(tablexp:::MENTIONS_RAPPORT_PAR_ETAT_DE[[jeu]][["table_du_moment"]])), "</p>")
  fois <- function(h, l) sum(strsplit(h, "\n", fixed = TRUE)[[1L]] == l)
  p0 <- P15$plan
  p0$etapes <- p0$etapes[c("donnees", "exposition", "brut")]
  p0$graine <- NULL
  sans <- texte_de(ecrire_rapport(construire(P15, plan = p0, tables = NULL)))
  rx <- texte_de(ecrire_rapport(XR))
  e <- character(0)
  for (id in names(X)) {
    n <- names(tablexp:::mentions_table_finale(X[[id]], MENTIONS[[id]]))
    if (!identical(n[length(n)], "table_du_moment") || sum(n == "table_du_moment") != 1L) e <- c(e, paste(id, ": ordre"))
    if (sum(LUS[[id]]$textes == paste0("table_du_moment : ", MP[["table_du_moment"]])) != 1L) e <- c(e, paste(id, ": export"))
    if (fois(RAPPORTS[[id]], p("tete")) != 1L) e <- c(e, paste(id, ": rapport"))
  }
  if (any(startsWith(lire_export(FR)$textes, "table_du_moment"))) e <- c(e, "contrat : export")
  if (fois(rx, p("tete")) + fois(rx, p("contrat")) + fois(sans, p("tete")) != 0L) e <- c(e, "contrat ou sans table finale : rapport")
  ecarts_ou_vrai(e)
})

verifier("#628 (identit\u00e9 exacte ; ADR 0025, annotation du 24/12/2026, (d)) : avertissement exclusion_segments_multiples port\u00e9 par le rapport fig\u00e9 et par l'export (fiche/avertissements) ; exclure la t\u00eate \u00e0 deux segments (lignes 1 et 100001) donne la m\u00eame table finale que retirer ces deux lignes de la base, sans avertissement", {
  d <- ENTREES[[P15$entree]]$donnees
  d$segment <- c("a", "b")[d$id_tete %% 2L + 1L]
  n <- nrow(d)
  d <- rbind(d, d[1L, ])
  d$id_contrat[n + 1L] <- max(d$id_contrat) + 1L
  d$segment[n + 1L] <- setdiff(c("a", "b"), d$segment[1L])
  rs <- c(ENTREES[[P15$entree]]$roles, segment = "segment")
  plan <- P15$plan
  plan$segmentation <- "segment"
  plan$graine <- NULL
  plan$etapes <- plan$etapes[c("donnees", "exposition", "brut", "lissage")]
  y0 <- construire(P15, donnees = d[-c(1L, n + 1L), ], roles = rs, plan = plan, tables = NULL)
  plan$etapes$donnees$exclusions <- "tete_segment_incoherent"
  y <- construire(P15, donnees = d, roles = rs, plan = plan, tables = NULL)
  a <- y$avertissements[y$avertissements$code == "exclusion_segments_multiples", ]
  porte <- function(o, t) grepl(t, texte_de(o), fixed = TRUE)
  tous(list(avertissement = identical(a$nombre, 2L) && startsWith(a$message, "Exclusion de t\u00eates \u00e0 segments diff\u00e9rents : 2 ligne(s) sur 100001, "),
            rapport = porte(ecrire_rapport(y), html(a$message)), export = porte(ecrire_table_finale(y), a$message),
            table = identical(y$table, y0$table),
            temoin = !porte(ecrire_rapport(y0), "exclusion_segments_multiples") && !porte(ecrire_table_finale(y0), "exclusion_segments_multiples")))
})

# --- T10 : contrôle statique de la section de l'export ------------------------

MARQUEUR_EXPORT <- "# --- Export de la table finale (ADR 0025 ; #437) ---"
INTERDITS_EXPORT <- c("format", "formatC", "prettyNum", "format.Date", "format.POSIXct", "strftime", "as.character",
                      "as.vector", "toString", "sprintf", "gettextf", "cat", "print", "message", "deparse", "dput",
                      "encodeString", "writeLines", "writeBin", "file", "Sys.time", "Sys.Date", "date", "Sys.getenv",
                      "Sys.info", "sessionInfo", "round", "signif", "sum", "cumsum", "mean")
verifier("T10 (valeur calcul\u00e9e \u00e0 la main) : R/rapport.R : marqueur de la section de l'export une seule fois, en dernier ; apr\u00e8s lui, des d\u00e9finitions de premier niveau seulement, aucun nom interdit (format, sprintf, as.character, round, sum...) ; ecrire_valeurs() appel\u00e9e par champs_csv()", {
  l <- readLines(file.path(RACINE, "R", "rapport.R"), encoding = "UTF-8", warn = FALSE)
  k <- which(l == MARQUEUR_EXPORT)
  if (length(k) != 1L) return(sprintf("marqueur trouv\u00e9 %d fois", length(k)))
  ex <- parse(text = l[(k + 1L):length(l)], keep.source = FALSE, encoding = "UTF-8")
  definitions <- vapply(ex, function(e) is.call(e) && identical(e[[1L]], as.name("<-")) && is.symbol(e[[2L]]), NA)
  n <- intersect(unique(unlist(lapply(ex, all.names))), INTERDITS_EXPORT)
  noms <- vapply(ex[definitions], function(e) as.character(e[[2L]]), "")
  champs <- ex[definitions][[match("champs_csv", noms)]]
  e <- c(if (!all(definitions)) "expression de premier niveau qui n'est pas une d\u00e9finition",
         if (length(n)) paste("noms interdits :", paste(n, collapse = ", ")),
         if (!all(c("ecrire_table_finale", "champs_csv", "textes_export", "MENTIONS_EXPORT") %in% noms)) "d\u00e9finitions hors de la section",
         if (!("ecrire_valeurs" %in% all.names(champs))) "champs_csv() n'appelle pas ecrire_valeurs()")
  if (length(e)) e else TRUE
})

# --- T11 : inventaire des mentions qui citent une source ----------------------

# Liste déclarée (ADR 0025, point 7.5.4), lue par regulatory : clés des
# mentions reprises par l'export qui citent une source, dans
# MENTIONS_RAPPORT_PAR_ETAT_DE (M2, M3, M7, M8 ; table_unique_mention_a, #577,
# qui cite l'article A132-18-1 et l'arrêté du 18 novembre 2024 ;
# table_ponderee_certification, #632, lue sur l'export pondéré XP ;
# table_du_moment, #628 ; zone_fermee_best_estimate_incertitude, #644, même clé
# dans l'export que zone_fermee_best_estimate, lue sur XI ;
# zone_fermee_best_estimate_quantile et table_du_moment_quantile, #531, sous les
# clés sans suffixe, lues sur XM) ; aucun texte de
# MENTIONS_EXPORT ni de CONVENTIONS_TEXTE n'en cite. Motifs d'inv.R de
# regulatory-approfondi.
SOURCES_DECLAREES <- c("zone_fin_2", "zone_fermee_best_estimate", "validite_usage_l111_7", "table_unique_mention_a",
                       "table_unique_mention_b", "table_ponderee_certification", "table_du_moment",
                       "zone_fermee_best_estimate_incertitude", "zone_fermee_best_estimate_quantile", "table_du_moment_quantile")
MOTIF_SOURCE <- "article|A1[0-9][0-9]-|L111|r\u00e8glement|directive|Commission d'agr|Lignes directrices|ANC|arr\u00eat\u00e9 du|II1291"
verifier("T11 (valeur calcul\u00e9e \u00e0 la main) : cl\u00e9s de mention qui citent une source (motifs d'inv.R) et figurent dans les lignes de texte d'au moins un export = liste d\u00e9clar\u00e9e (zone_fin_2, zone_fermee_best_estimate, validite_usage_l111_7, table_unique_mention_a, table_unique_mention_b, table_ponderee_certification, table_du_moment, zone_fermee_best_estimate_incertitude, zone_fermee_best_estimate_quantile, table_du_moment_quantile) ; aucun texte de MENTIONS_EXPORT ni de CONVENTIONS_TEXTE ne r\u00e9pond aux motifs", {
  trouvees <- character(0)
  for (id in names(X)) {
    m <- MENTIONS[[id]]
    cite <- names(m)[grepl(enc2utf8(MOTIF_SOURCE), enc2utf8(unname(m)), useBytes = TRUE)]
    t <- paste(LUS[[id]]$textes, collapse = "\n")
    trouvees <- c(trouvees, cite[vapply(cite, function(k) grepl(m[[k]], t, fixed = TRUE), NA)])
  }
  cite <- names(MP)[grepl(enc2utf8(MOTIF_SOURCE), enc2utf8(unname(MP)), useBytes = TRUE)]
  trouvees <- c(trouvees, cite[vapply(cite, function(k) grepl(MP[[k]], texte_de(OP), fixed = TRUE), NA)])
  trouvees <- c(trouvees, cite[vapply(cite, function(k) any(endsWith(LU_XI$textes, paste0(" : ", MP[[k]]))), NA)])
  trouvees <- c(trouvees, cite[vapply(cite, function(k) any(endsWith(LU_XM$textes, paste0(" : ", MP[[k]]))), NA)])
  autres <- c(tablexp:::MENTIONS_EXPORT, tablexp:::CONVENTIONS_TEXTE)
  tous(list(liste = if (setequal(unique(trouvees), SOURCES_DECLAREES)) TRUE else paste("trouv\u00e9es :", paste(sort(unique(trouvees)), collapse = ", ")),
            propres = !any(grepl(enc2utf8(MOTIF_SOURCE), enc2utf8(unname(autres)), useBytes = TRUE))))
})

# --- T12 : textes de l'export, composition et ordre ---------------------------

verifier("T12 (valeur calcul\u00e9e \u00e0 la main) : premi\u00e8re ligne de texte N1 (lecture), suivie de N2, N4, N3 ; N3 cite chaque chemin de CHEMINS_HORS_EXPORT (CHEMINS_HORS_RESULTAT hors fiche/empreintes/resultat) ; N6 (validite_usage) avant toute mention de la table finale, M3 et M7 ; aucune mention tronqu\u00e9e (longueur \u00e9gale \u00e0 celle de l'\u00e9l\u00e9ment de la constante) ; M3 et M7 dans l'export si et seulement si dans le rapport fig\u00e9 du m\u00eame objet", {
  e <- character(0)
  me <- tablexp:::MENTIONS_EXPORT
  chemins <- tablexp:::CHEMINS_HORS_EXPORT
  for (id in names(X)) {
    t <- LUS[[id]]$textes
    k <- sub(" : .*$", "", t)
    v <- substring(t, nchar(k) + 4L)
    m <- MENTIONS[[id]]
    if (!identical(k[1:4], c("lecture", "sans_date", "code", "controle_integrite"))) e <- c(e, paste(id, ": ordre N1, N2, N4, N3"))
    if (!identical(v[1L], me[["lecture"]])) e <- c(e, paste(id, ": N1"))
    if (!identical(v[k == "controle_integrite"], paste0(me[["integrite_1"]], paste(chemins, collapse = ", "), me[["integrite_2"]])))
      e <- c(e, paste(id, ": N3"))
    n6 <- match("validite_usage", k)
    mentions <- which(k %in% c("table_non_fermee", "zone_fermee", "hypothese_zone_fermee", "zone_fermee_best_estimate",
                               "table_apres_marge", "table_incertitude", "marge_usage", "validite_usage_l111_7", "table_unique_mention_b",
                               "table_unique_rappel_b", "table_unique_mention_a", "table_du_moment"))
    if (is.na(n6) || !length(mentions) || any(mentions < n6)) e <- c(e, paste(id, ": N6 apr\u00e8s une mention"))
    for (i in which(k %in% names(m))) if (nchar(v[i]) != nchar(m[[k[i]]])) e <- c(e, paste(id, k[i], ": tronqu\u00e9e"))
    for (cle in c("zone_fermee_best_estimate", "validite_usage_l111_7")) {
      a <- cle %in% k
      b <- grepl(paste0("<p>", html(m[[cle]]), "</p>"), RAPPORTS[[id]], fixed = TRUE)
      if (!identical(a, b)) e <- c(e, paste(id, cle, ": export", a, "rapport", b))
    }
  }
  ecarts_ou_vrai(e)
})

verifier("T12 (valeur calcul\u00e9e \u00e0 la main) : CHEMINS_HORS_EXPORT, chemins cit\u00e9s par N3 (visa d'actuary-approfondi, C2) : six chemins, execution en t\u00eate, fiche/empreintes/resultat exclu",
         identical(tablexp:::CHEMINS_HORS_EXPORT,
                   c("execution", "fiche/versions", "fiche/plateforme", "fiche/empreintes/code",
                     "fiche/empreintes/statut_resultat_code", "etapes/donnees/resultat/lignes_conservees")))

verifier("T12 (valeur calcul\u00e9e \u00e0 la main) : chaque export porte la ligne \u00ab cha\u00eenes (lignes d'en-t\u00eate) : \u00bb suivie du texte de la ligne cha\u00eenes de CONVENTIONS_TEXTE, et aucune ligne \u00ab cha\u00eenes : \u00bb (libell\u00e9 appliqu\u00e9 sous toute locale ; visa, C1)", {
  conv <- tablexp:::CONVENTIONS_TEXTE
  attendu <- paste0("cha\u00eenes (lignes d'en-t\u00eate) : ", conv[[match("cha\u00eenes", names(conv))]])
  e <- character(0)
  for (id in c(names(X), "adverses")) {
    t <- if (identical(id, "adverses")) lire_export(FA)$textes else LUS[[id]]$textes
    if (sum(t == attendu) != 1L || any(startsWith(t, "cha\u00eenes : "))) e <- c(e, id)
  }
  ecarts_ou_vrai(e)
})

verifier("T12 (identit\u00e9 exacte) : les lignes de texte doubles, corps, export et etats figurent chacune une seule fois dans l'en-t\u00eate de chaque export (constructions de r\u00e9f\u00e9rence \u00e0 table finale et construction \u00e0 modalit\u00e9s adverses), leur texte identical() \u00e0 l'\u00e9l\u00e9ment de MENTIONS_EXPORT (doubles, corps, chemins_export, etats), dans l'ordre doubles, corps, export, puis etats (C1 d'audit ; visa d'actuary-approfondi, Q2)", {
  me <- tablexp:::MENTIONS_EXPORT
  # clé de la ligne de texte -> élément de MENTIONS_EXPORT
  lignes <- c(doubles = "doubles", corps = "corps", export = "chemins_export", etats = "etats")
  e <- character(0)
  for (id in c(names(X), "adverses")) {
    t <- if (identical(id, "adverses")) lire_export(FA)$textes else LUS[[id]]$textes
    k <- sub(" : .*$", "", t)
    v <- substring(t, nchar(k) + 4L)
    for (cle in names(lignes)) {
      if (sum(k == cle) != 1L) e <- c(e, sprintf("%s : ligne %s pr\u00e9sente %d fois", id, cle, sum(k == cle)))
      else if (!identical(v[k == cle], me[[lignes[[cle]]]])) e <- c(e, sprintf("%s : ligne %s diff\u00e9rente de MENTIONS_EXPORT[[%s]]", id, cle, lignes[[cle]]))
    }
    if (!identical(match(names(lignes), k), sort(match(names(lignes), k)))) e <- c(e, paste(id, ": ordre doubles, corps, export, etats"))
  }
  ecarts_ou_vrai(e)
})

verifier("T12 (valeur calcul\u00e9e \u00e0 la main) : chaque \u00e9tat de ETATS_TABLE_LISSEE et de ETATS_TABLE_POSITIONNEE figure dans le texte N5 (etats ; visa, R-a)", {
  n5 <- tablexp:::MENTIONS_EXPORT[["etats"]]
  manquants <- c(tablexp:::ETATS_TABLE_LISSEE, tablexp:::ETATS_TABLE_POSITIONNEE)
  manquants <- manquants[!vapply(manquants, function(k) grepl(k, n5, fixed = TRUE), NA)]
  if (length(manquants)) paste("absents :", paste(manquants, collapse = ", ")) else TRUE
})

# --- #581 : lignes sans_date et validite_usage ; construction à transition contrat ---

# Écarts d'une ligne de texte de clé `cle` dans les lignes de texte `t` d'un
# export : présente une seule fois, de texte identical() à `attendu` (élément
# de MENTIONS_EXPORT dont elle provient).
ecarts_ligne_constante <- function(t, cle, attendu) {
  k <- sub(" : .*$", "", t)
  v <- substring(t, nchar(k) + 4L)
  n <- sum(k == cle)
  if (n != 1L) return(sprintf("ligne %s pr\u00e9sente %d fois", cle, n))
  if (!identical(v[k == cle], unname(attendu))) return(sprintf("ligne %s diff\u00e9rente de sa constante", cle))
  character(0)
}
# Lignes de texte de l'export de `o` (octets d'un export) dont
# les lignes de texte de clé `cle` (« # <cle> : … ») sont remplacées par
# f(ligne) : relues par lire_export() sur un fichier écrit à cet effet.
muter_export <- function(o, cle, f) {
  l <- strsplit(texte_de(o), "\n", fixed = TRUE)[[1L]]
  i <- which(startsWith(l, paste0("# ", cle, " : ")))
  u <- if (length(i) == 1L) c(l[seq_len(i - 1L)], f(l[i]), l[-seq_len(i)]) else l
  fichier <- tempfile(fileext = ".csv")
  writeBin(charToRaw(enc2utf8(paste0(paste(u, collapse = "\n"), "\n"))), fichier)
  r <- lire_export(fichier)$textes
  unlink(fichier)
  r
}

LIGNES_581 <- c("sans_date", "validite_usage")
verifier("T12 (identit\u00e9 exacte ; #581) : les lignes de texte sans_date et validite_usage figurent chacune une seule fois dans l'en-t\u00eate de chaque export (constructions de r\u00e9f\u00e9rence \u00e0 table finale, modalit\u00e9s adverses, voie A en q_x, transition contrat), leur texte identical() \u00e0 l'\u00e9l\u00e9ment de MENTIONS_EXPORT de m\u00eame nom ; sans_date est la deuxi\u00e8me ligne de texte", {
  me <- tablexp:::MENTIONS_EXPORT
  e <- character(0)
  lus <- c(LUS, list(adverses = lire_export(FA), voie_a_qx = lire_export(FQ), contrat = lire_export(FR)))
  for (id in names(lus)) {
    t <- lus[[id]]$textes
    for (cle in LIGNES_581) {
      r <- ecarts_ligne_constante(t, cle, me[[cle]])
      if (length(r)) e <- c(e, paste(id, ":", r))
    }
    if (!identical(sub(" : .*$", "", t[2L]), "sans_date")) e <- c(e, paste(id, ": sans_date pas en deuxi\u00e8me ligne de texte"))
  }
  ecarts_ou_vrai(e)
})

verifier("T12 (valeur calcul\u00e9e \u00e0 la main ; #581) : t\u00e9moins en \u00e9chec du contr\u00f4le des lignes sans_date et validite_usage, sur l'export de R15 r\u00e9\u00e9crit puis relu par lire_export() : pour chacune, ligne retir\u00e9e, dupliqu\u00e9e, texte alt\u00e9r\u00e9 (un caract\u00e8re de moins), texte de l'autre ligne sous sa cl\u00e9 ; \u00e9tat de r\u00e9f\u00e9rence conforme", {
  me <- tablexp:::MENTIONS_EXPORT
  r <- list()
  for (cle in LIGNES_581) {
    attendu <- me[[cle]]
    autre <- me[[setdiff(LIGNES_581, cle)]]
    if (length(ecarts_ligne_constante(muter_export(O$R15, cle, identity), cle, attendu))) { r[[cle]] <- "\u00e9tat de r\u00e9f\u00e9rence non conforme"; next }
    mutations <- list(retiree = function(l) character(0), dupliquee = function(l) c(l, l),
                      alteree = function(l) substr(l, 1L, nchar(l) - 1L),
                      croisee = function(l) paste0("# ", cle, " : ", autre))
    for (m in names(mutations))
      r[[paste(cle, m)]] <- if (length(ecarts_ligne_constante(muter_export(O$R15, cle, mutations[[m]]), cle, attendu))) TRUE
                            else "mutation non d\u00e9tect\u00e9e"
  }
  tous(r)
})

# Constat (non testé) : aucune des constructions de référence à table finale
# n'a l'état de départ contrat (relevé au codage de #581) ; si une référence
# contrat est ajoutée, la fixture XR devient redondante.
# Mentions choisies pour la construction à transition contrat (état de départ
# de fiche/transition_code, etat_de_rapport()), sans réécrire le choix.
ETAT_R <- tablexp:::etat_de_rapport(XR)
MENTIONS_R <- tablexp:::selon_etat_de(tablexp:::MENTIONS_RAPPORT_PAR_ETAT_DE, ETAT_R)
LU_R <- lire_export(FR)

verifier("T12 (valeur calcul\u00e9e \u00e0 la main ; #581) : la construction de la fixture est \u00e0 transition contrat : fiche/transition_code vaut en_cours_rachete, etat_de_rapport() vaut contrat, table finale non NULL de transition en_cours_rachete, plan sans \u00e9tape de fermeture ni de marge",
         tous(list(code = identical(XR$fiche$transition_code, "en_cours_rachete"), etat = identical(ETAT_R, "contrat"),
                   table = !is.null(XR$table) && identical(unique(XR$table$valeurs$transition), "en_cours_rachete"),
                   etapes = identical(names(XR$fiche$plan$etapes), c("donnees", "exposition", "brut", "lissage")))))

verifier("T12 (identit\u00e9 exacte ; #581) : export de la construction \u00e0 transition contrat : toute ligne de texte dont la cl\u00e9 est une mention du jeu de l'\u00e9tat contrat (MENTIONS_RAPPORT_PAR_ETAT_DE) est identical() \u00e0 l'\u00e9l\u00e9ment de ce jeu et figure, \u00e9chapp\u00e9e, dans ecrire_rapport() du m\u00eame objet ; ligne code compos\u00e9e de lecture_7_fin ; conventions \u00e9gales \u00e0 CONVENTIONS_TEXTE (sauf doubles) ; lignes doubles, corps, export et etats \u00e9gales \u00e0 MENTIONS_EXPORT, dans l'ordre", {
  e <- character(0)
  me <- tablexp:::MENTIONS_EXPORT
  conv <- tablexp:::CONVENTIONS_TEXTE
  t <- LU_R$textes
  k <- sub(" : .*$", "", t)
  v <- substring(t, nchar(k) + 4L)
  rapport <- texte_de(ecrire_rapport(XR))
  for (i in seq_along(t)) if (k[i] %in% names(MENTIONS_R)) {
    if (!identical(v[i], MENTIONS_R[[k[i]]])) e <- c(e, paste(k[i], ": texte diff\u00e9rent de la constante"))
    if (!grepl(html(v[i]), rapport, fixed = TRUE)) e <- c(e, paste(k[i], ": absent du rapport"))
  }
  n_conv <- setdiff(names(conv), "doubles")
  libelles <- ifelse(n_conv == "cha\u00eenes", me[["chaines_entete"]], n_conv)
  if (!identical(unname(v[match(libelles, k)]), unname(conv[n_conv]))) e <- c(e, "conventions")
  if (!identical(v[k == "code"], paste0(me[["code"]], "\"", tablexp:::EMPREINTE_CODE, "\"", MENTIONS_R[["lecture_7_fin"]]))) e <- c(e, "ligne code")
  lignes <- c(doubles = "doubles", corps = "corps", export = "chemins_export", etats = "etats")
  for (cle in names(lignes)) e <- c(e, ecarts_ligne_constante(t, cle, me[[lignes[[cle]]]]))
  if (!identical(match(names(lignes), k), sort(match(names(lignes), k)))) e <- c(e, "ordre doubles, corps, export, etats")
  ecarts_ou_vrai(e)
})

verifier("T12 (valeur calcul\u00e9e \u00e0 la main ; #581) : export de la construction \u00e0 transition contrat : mentions attendues (table_non_fermee ; ni zone_fermee, ni marge, ni L111-7, ni voie de table unique), aucune ligne de texte ne parle du d\u00e9c\u00e8s ni de la mortalit\u00e9 ; corps : colonnes transition, sexe, age, qx, intensite, etat, etat_construite, transition \u00e9gale \u00e0 en_cours_rachete sur toutes les lignes, aucun qx \u00e9gal \u00e0 1 ; une mention alt\u00e9r\u00e9e (table_non_fermee, un caract\u00e8re de moins) est d\u00e9tect\u00e9e par la comparaison \u00e0 la constante", {
  t <- LU_R$textes
  k <- sub(" : .*$", "", t)
  v <- LU_R$valeurs
  interdits <- enc2utf8(c("d\u00e9c\u00e8s", "mortalit\u00e9"))
  parle_du_deces <- vapply(interdits, function(w) any(grepl(w, enc2utf8(t), fixed = TRUE, useBytes = TRUE, ignore.case = FALSE)), NA)
  alteree <- muter_export(OR, "table_non_fermee", function(l) substr(l, 1L, nchar(l) - 1L))
  tous(list(
    mentions = identical(sort(intersect(k, names(ATTENDUES))), "table_non_fermee"),
    sans_deces = if (any(parle_du_deces)) paste("lignes de texte avec :", paste(interdits[parle_du_deces], collapse = ", ")) else TRUE,
    colonnes = identical(names(v), c("transition", "sexe", "age", "qx", "intensite", "etat", "etat_construite")),
    transition = all(v$transition == "en_cours_rachete") && !any(v$qx == 1),
    temoin = if (length(ecarts_ligne_constante(alteree, "table_non_fermee", MENTIONS_R[["table_non_fermee"]]))) TRUE else "mutation non d\u00e9tect\u00e9e"))
})

# Sélection du jeu de mentions par l'état de départ (#581 ; avis d'actuary) :
# l'export garde la sélection (ecrire_table_finale() lit
# selon_etat_de(MENTIONS_RAPPORT_PAR_ETAT_DE, etat_de_rapport(x, "export"))).
# Trois textes de l'export dépendent de l'état de départ : table_du_moment
# (#628), écrite pour toute table finale d'arrivée deces, et, sous le rôle
# « montant », table_ponderee (composée) et table_ponderee_certification (#632 ;
# construction XF). Les tests (a) et (b) exigent qu'ils soient les seuls, et (b)
# discrimine les jeux : forcer le jeu
# contrat dans ecrire_table_finale() est détecté. Forcer le jeu tete reste un
# mutant équivalent : sous une transition du contrat, aucune ligne écrite ne
# diffère entre les jeux. Un échec de (a) sur « clés divergentes écrites » ou
# de (b) signale un autre texte dépendant de l'état de départ : compléter (a)
# et (b), non mettre une référence à jour. Un échec de (a) sur « clé inconnue »
# signale une ligne nouvelle de l'export : l'ajouter à HORS_JEU_581 si elle
# n'est la clé d'aucun jeu de mentions.
J581 <- tablexp:::MENTIONS_RAPPORT_PAR_ETAT_DE
JEU_TETE <- tablexp:::selon_etat_de(J581, "tete")
JEU_CONTRAT <- tablexp:::selon_etat_de(J581, "contrat")
CONSTRUCTIONS_581 <- c(X, list(fermee_ponderee = XF, adverses = XA, voie_a_qx = XQ, contrat = XR))
LUS_581 <- c(LUS, list(fermee_ponderee = LU_XF, adverses = lire_export(FA), voie_a_qx = lire_export(FQ), contrat = LU_R))
# Clés des lignes qui diffèrent entre les deux jeux, attendues par construction.
DIVERGENTES_581 <- function(id)
  switch(id, contrat = character(0), fermee_ponderee = c("table_ponderee", "table_ponderee_certification", "table_du_moment"),
         "table_du_moment")
# Lignes de l'en-tête dont la clé n'est pas une clé d'un jeu de mentions : N1 à
# N4, conventions (libellé de la ligne chaînes compris), doubles, corps, export,
# etats, validite_usage, et les lignes composées de mentions_table_finale().
HORS_JEU_581 <- local({
  conv <- setdiff(names(tablexp:::CONVENTIONS_TEXTE), "doubles")
  c("lecture", "sans_date", "code", "controle_integrite",
    ifelse(conv == "cha\u00eenes", tablexp:::MENTIONS_EXPORT[["chaines_entete"]], conv),
    "doubles", "corps", "export", "etats", "validite_usage", "zone_fermee", "hypothese_zone_fermee",
    "table_ponderee")
})

verifier("T12 (identit\u00e9 exacte ; #581, #628 ; a) : chaque ligne de texte porte le nom de sa cl\u00e9 de mention et son texte est identical() \u00e0 l'\u00e9l\u00e9ment du jeu de son \u00e9tat de d\u00e9part, ou sa cl\u00e9 est celle d'une ligne propre \u00e0 l'export ou compos\u00e9e par mentions_table_finale() (zone_fermee, hypothese_zone_fermee, table_ponderee ; leur composition est couverte par (b)) ; parmi les cl\u00e9s qui diff\u00e8rent entre les jeux tete et contrat de MENTIONS_RAPPORT_PAR_ETAT_DE (calcul\u00e9es \u00e0 l'ex\u00e9cution), seule table_du_moment est \u00e9crite, sous chaque transition d'arriv\u00e9e deces, avec table_ponderee_certification sous une table pond\u00e9r\u00e9e, et aucune sous la transition contrat (r\u00e9f\u00e9rences \u00e0 table finale, table ferm\u00e9e et pond\u00e9r\u00e9e, modalit\u00e9s adverses, voie A en q_x, transition contrat)", {
  differentes <- names(JEU_TETE)[!mapply(identical, JEU_TETE, JEU_CONTRAT[names(JEU_TETE)])]
  e <- character(0)
  if (!identical(names(JEU_TETE), names(JEU_CONTRAT))) e <- c(e, "les deux jeux n'ont pas les m\u00eames cl\u00e9s")
  for (id in names(CONSTRUCTIONS_581)) {
    t <- LUS_581[[id]]$textes
    k <- sub(" : .*$", "", t)
    v <- substring(t, nchar(k) + 4L)
    m <- tablexp:::selon_etat_de(J581, tablexp:::etat_de_rapport(CONSTRUCTIONS_581[[id]]))
    for (i in seq_along(t)) {
      if (k[i] %in% names(m)) {
        if (!identical(v[i], m[[k[i]]])) e <- c(e, sprintf("%s : ligne %s diff\u00e9rente de l'\u00e9l\u00e9ment de m\u00eame cl\u00e9", id, k[i]))
      } else if (!(k[i] %in% HORS_JEU_581)) e <- c(e, sprintf("%s : ligne %s de cl\u00e9 inconnue", id, k[i]))
    }
    # table_ponderee, composée, n'est la clé d'aucun jeu : (b) la contrôle.
    if (!setequal(c_ <- intersect(differentes, k), setdiff(DIVERGENTES_581(id), "table_ponderee")))
      e <- c(e, sprintf("%s : cl\u00e9s divergentes \u00e9crites : %s", id, paste(c_, collapse = ", ")))
  }
  if (length(c_ <- intersect(differentes, HORS_JEU_581))) e <- c(e, paste("cl\u00e9s divergentes parmi les lignes propres :", paste(c_, collapse = ", ")))
  ecarts_ou_vrai(e)
})

verifier("T12 (identit\u00e9 exacte ; #581, #628 ; b) : textes_export() sous le jeu tete et sous le jeu contrat de MENTIONS_RAPPORT_PAR_ETAT_DE : m\u00eames lignes pour la construction \u00e0 transition contrat ; pour chaque autre construction du fichier (compos\u00e9es de la zone ferm\u00e9e comprises), seule la ligne table_du_moment diff\u00e8re, avec table_ponderee et table_ponderee_certification sous une table pond\u00e9r\u00e9e ; ecrire_table_finale() \u00e9crit celles du jeu de l'\u00e9tat de d\u00e9part", {
  e <- character(0)
  for (id in names(CONSTRUCTIONS_581)) {
    a <- tablexp:::textes_export(CONSTRUCTIONS_581[[id]], JEU_TETE)
    b <- tablexp:::textes_export(CONSTRUCTIONS_581[[id]], JEU_CONTRAT)
    if (!identical(names(a), names(b)) || !identical(names(a)[a != b], DIVERGENTES_581(id)))
      e <- c(e, paste(id, ": lignes diff\u00e9rentes entre les jeux tete et contrat"))
    d <- DIVERGENTES_581(id)
    if (length(d) && !all(paste0(d, " : ", a[d]) %in% LUS_581[[id]]$textes))
      e <- c(e, paste(id, ": jeu tete non \u00e9crit"))
  }
  ecarts_ou_vrai(e)
})

verifier("Q8 (ii) (valeur calcul\u00e9e \u00e0 la main) : ecrire_rapport() r\u00e9ussit sur chaque objet dont l'export r\u00e9ussit (constructions de r\u00e9f\u00e9rence \u00e0 table finale et construction \u00e0 modalit\u00e9s adverses)",
         all(vapply(RAPPORTS, nzchar, NA)) && length(RAPPORTS) == length(O) && is.raw(ecrire_rapport(XA)))

unlink(DOSSIER, recursive = TRUE)
