# -----------------------------------------------------------------------------
#  tests/unitaires/test_controles.R : scripts de tests/controles/ et de la
#  concordance, sur le dépôt et sur des témoins (issue #8, critères
#  d'acceptation). Chaque script est exécuté comme en CI, dans un
#  sous-processus Rscript, et jugé sur son code de sortie.
#  Nature des attendus : valeurs exactes (codes de sortie, écarts relevés).
# -----------------------------------------------------------------------------

CONTROLES <- file.path(RACINE, "tests", "controles")
controle <- function(script, ...) executer_rscript(file.path(CONTROLES, script), c(...))
echoue <- function(r, motif = NULL) {
  if (r$statut == 0L) return("code de sortie 0")
  if (!is.null(motif) && !any(grepl(motif, r$sortie, fixed = TRUE, useBytes = TRUE)))
    return(paste("écart attendu non signalé :", motif, "| sortie :", paste(r$sortie, collapse = " | ")))
  TRUE
}
# Vrai si le code de sortie est non nul et que la sortie contient chaque motif.
echoue_tous <- function(r, motifs) {
  v <- vapply(motifs, function(m) isTRUE(echoue(r, m)), logical(1L))
  if (all(v)) TRUE else paste("motifs non signalés :", paste(motifs[!v], collapse = " | "), "| sortie :",
                              paste(r$sortie, collapse = " | "))
}
passe <- function(r) if (r$statut == 0L) TRUE else paste(r$sortie, collapse = " | ")

# --- liste blanche de DESCRIPTION (ADR 0002, point 3, A8, M44) ---------------

verifier("liste blanche : passe sur DESCRIPTION du dépôt",
         passe(controle("liste_blanche_description.R")))
description_temoin <- function(remplacements) {
  l <- readLines(file.path(RACINE, "DESCRIPTION"))
  l <- l[!grepl("^Depends:", l)]
  f <- tempfile("DESCRIPTION_")
  writeLines(c(l, remplacements), f)
  f
}
for (cas in list(
  list(lignes = c("Depends: R (>= 4.3.3)", "Imports: survival"), motif = "Imports : survival"),
  list(lignes = c("Depends: R (>= 4.3.3)", "LinkingTo: Rcpp"), motif = "LinkingTo : Rcpp"),
  list(lignes = "Depends: R (>= 4.3.1)", motif = "R (>= 4.3.1)"),
  list(lignes = c("Depends: R (>= 4.3.3)", "Suggests: openxlsx"), motif = "Suggests : openxlsx"),
  list(lignes = c("Depends: R (>= 4.3.3), Matrix"), motif = "Depends : Matrix"),
  list(lignes = "Imports: stats", motif = "0 entrée(s) R")
)) {
  f <- description_temoin(cas$lignes)
  verifier(sprintf("liste blanche : échoue sur le témoin « %s »", paste(cas$lignes, collapse = " ; ")),
           echoue(controle("liste_blanche_description.R", shQuote(f)), cas$motif))
  unlink(f)
}
f <- description_temoin(c("Depends: R (>= 4.3.3)", "Imports: stats, tools (>= 4.3.0)"))
verifier("liste blanche : passe avec des Imports de priorité base",
         passe(controle("liste_blanche_description.R", shQuote(f))))
unlink(f)

# --- absence de Java (ADR 0002, A1 ; ADR 0008, point 7 ; issue #3) ----------
# Hors réseau : dépôts locaux file:// dont PACKAGES est écrit ici ; la liste
# du dépôt est lue telle quelle, sauf témoin de liste. Le contrôle sur
# l'instantané daté est le job CI « Absence de Java ».

depot_temoin <- function(entrees) {
  d <- tempfile("depot_temoin_")
  dir.create(file.path(d, "src", "contrib"), recursive = TRUE)
  lignes <- unlist(lapply(names(entrees), function(p)
    c(sprintf("Package: %s", p), "Version: 1.0", entrees[[p]], "")))
  writeLines(lignes, file.path(d, "src", "contrib", "PACKAGES"))
  d
}
# URL de fichier absolue : « file:// » + chemin commençant par « / »
# (POSIX : file:///tmp/…) ; sous Windows, le chemin « C:/… » prend un « / »
# de tête (file:///C:/…, forme portable), faute de quoi « C: » serait lu
# comme un hôte (issue #33).
url_depot <- function(d) {
  chemin <- normalizePath(d, winslash = "/", mustWork = FALSE)
  paste0("file://", if (startsWith(chemin, "/")) "" else "/", chemin)
}
liste_temoin <- function(lignes) {
  f <- tempfile("liste_", fileext = ".csv")
  writeLines(c("ensemble,package,statut,source", lignes), f)
  f
}
# Dépôt où figurent tous les packages de la liste du dépôt, sans dépendance,
# plus ELT -> xlsx -> xlsxjars -> rJava (dépendances d'ELT 1.7 et de xlsx
# relevées sur le CRAN le 17/10/2026, réduites à la chaîne Java) et deux
# packages propres à des témoins.
noms_liste <- utils::read.csv(file.path(CONTROLES, "packages_hors_moteur.csv"),
                              colClasses = "character")$package
entrees <- stats::setNames(rep(list(character(0)), length(noms_liste)), noms_liste)
entrees <- c(entrees, list(
  ELT = "Depends: R (>= 2.10.0), locfit, lattice, xlsx",
  lattice = "Imports: grid, grDevices, graphics, stats, utils",
  xlsx = "Imports: rJava, xlsxjars, grDevices, utils",
  xlsxjars = "Depends: rJava",
  rJava = "Depends: R (>= 3.6.0), methods",
  appui = "Imports: intermediaire",
  intermediaire = "LinkingTo: xlsxjars",
  orphelin = "Imports: introuvable, stats"))
depot <- depot_temoin(entrees)
aj <- function(...) controle("absence_java.R", "--depot", shQuote(url_depot(depot)), ...)

verifier("absence de Java : URL du dépôt local file:///… (trois barres, pas quatre), lisible par available.packages",
         grepl("^file:///[^/]", url_depot(depot)) &&
           nrow(utils::available.packages(repos = url_depot(depot), type = "source")) > 0L)
verifier("absence de Java : passe sur la liste du dépôt (dépôt local)", passe(aj()))
verifier("absence de Java : échoue sur le témoin ELT, chaîne affichée",
         echoue(aj("--ajouter", "ELT"), "ELT dépend de Java (ELT -> xlsx -> rJava)"))
r <- aj("--ajouter", "ELT")
verifier("absence de Java : témoin ELT -> code de sortie 1 (verdict, pas panne)", r$statut == 1L)
verifier("absence de Java : échoue sur un package Java listé directement",
         echoue(aj("--ajouter", "rJava"), "rJava est un package Java"))
verifier("absence de Java : échoue par LinkingTo, au second niveau",
         echoue(aj("--ajouter", "appui"), "appui -> intermediaire -> xlsxjars -> rJava"))
verifier("absence de Java : échoue sur un package absent des métadonnées",
         echoue(aj("--ajouter", "inexistant"), "inexistant absent des métadonnées"))
verifier("absence de Java : échoue sur une dépendance absente des métadonnées",
         echoue(aj("--ajouter", "orphelin"), "dépendance introuvable absente"))
verifier("absence de Java : package de priorité base ajouté -> passe",
         passe(aj("--ajouter", "stats")))
f <- tempfile("DESCRIPTION_")
writeLines(c("Package: x", "Depends: R (>= 4.3.3)", "LinkingTo: xlsxjars"), f)
verifier("absence de Java : échoue sur une dépendance Java du moteur (DESCRIPTION)",
         echoue(aj("--description", shQuote(f)), "moteur : xlsxjars est un package Java"))
writeLines(c("Package: x", "Depends: R (>= 4.3.3)", "Imports: xlsx [bad]"), f)
verifier("absence de Java : échoue sur une entrée illisible de DESCRIPTION",
         echoue(aj("--description", shQuote(f)), "Imports : entrée illisible « xlsx [bad] »"))
writeLines(c("Package: x", "ligne sans deux-points"), f)
r <- aj("--description", shQuote(f))
verifier("absence de Java : DESCRIPTION mal formée -> défaut explicite, code 1",
         r$statut == 1L && any(grepl("ECHEC : DESCRIPTION illisible", r$sortie, fixed = TRUE, useBytes = TRUE)))
unlink(f)
for (cas in list(
  list(nom = "ensemble inconnu", lignes = c("application,shiny,obligatoire,x", "contre_verification,WH,obligatoire,x",
                                           "moteur,stats,obligatoire,x"), motif = "ensemble « moteur » inconnu"),
  list(nom = "statut inconnu", lignes = c("application,shiny,requis,x", "contre_verification,WH,obligatoire,x"),
       motif = "statut « requis » inconnu"),
  list(nom = "doublon", lignes = c("application,shiny,obligatoire,x", "application,shiny,facultatif,y",
                                   "contre_verification,WH,obligatoire,x"), motif = "shiny en double"),
  list(nom = "ensemble vide", lignes = "application,shiny,obligatoire,x", motif = "ensemble contre_verification vide"),
  list(nom = "nom invalide", lignes = c("application,shiny pro,obligatoire,x", "contre_verification,WH,obligatoire,x"),
       motif = "« shiny pro » invalide")
)) {
  f <- liste_temoin(cas$lignes)
  verifier(sprintf("absence de Java : échoue sur la liste témoin « %s »", cas$nom),
           echoue(aj("--liste", shQuote(f)), cas$motif))
  unlink(f)
}
f <- tempfile("liste_", fileext = ".csv")
writeLines("ensemble,package", f)
verifier("absence de Java : échoue sur une liste aux colonnes inattendues",
         echoue(aj("--liste", shQuote(f)), "colonnes"))
unlink(f)
verifier("absence de Java : échoue sur une option inconnue", echoue(aj("--inconnue"), "option inconnue"))
verifier("absence de Java : échoue sur --ajouter sans valeur", echoue(aj("--ajouter"), "option sans valeur"))
r <- controle("absence_java.R", "--depot", shQuote(url_depot(tempfile("depot_absent_"))))
verifier("absence de Java : métadonnées illisibles -> code de sortie 2, sans verdict",
         r$statut == 2L && any(grepl("métadonnées illisibles", r$sortie, fixed = TRUE, useBytes = TRUE)))
unlink(depot, recursive = TRUE)

# --- lecture de R/ indépendante de la locale native (#206) --------------------
# graphe_modules.R et recettes_invariant.R lisent R/ en UTF-8 quelle que soit
# la locale : sous LC_ALL=C, aucun avertissement « unable to translate » (avant
# #206 : un par littéral non ASCII de rapport.R), les littéraux non ASCII sont
# lus sans altération ; ce que la réécriture en \U{...} lirait autrement qu'en
# UTF-8 (caractère non ASCII dans une chaîne brute, échappement invalide devant
# un caractère non ASCII) et un nom lisible seulement en UTF-8 sont refusés.
# Limite non testée : un symbole non ASCII entre accents graves est accepté en
# UTF-8 et refusé hors UTF-8 par parse() (refus, jamais acceptation à tort).
# Les sous-processus posent LC_ALL=C eux-mêmes : le cas vaut dans toute
# session, y compris celle de la CI en UTF-8.

sous_C <- function(script, ...) executer_rscript(file.path(CONTROLES, script), c(...), env = "LC_ALL=C")
verifier("lecture hors UTF-8 : le sous-processus sous LC_ALL=C n'est pas en UTF-8 (prémisse des cas suivants)", {
  f <- tempfile(fileext = ".R")
  writeLines('cat("UTF-8:", l10n_info()[["UTF-8"]], "\n")', f)
  r <- executer_rscript(f, env = "LC_ALL=C")
  unlink(f)
  identical(r$sortie, "UTF-8: FALSE ")
})
for (script in c("graphe_modules.R", "recettes_invariant.R")) {
  r <- sous_C(script)
  verifier(sprintf("lecture hors UTF-8 : %s passe sous LC_ALL=C", script), passe(r))
  verifier(sprintf("lecture hors UTF-8 : %s n'émet aucun avertissement sous LC_ALL=C", script),
           if (any(grepl("unable to translate|Warning|Avertissement", r$sortie, useBytes = TRUE)))
             paste(r$sortie, collapse = " | ") else TRUE)
}

# Fonctions de lecture, appelées dans la session courante : littéraux non ASCII
# (accent, idéogramme, plan supplémentaire) et commentaire non ASCII.
OCTETS_TEMOIN <- list(c("c3", "a9"), c("e6", "97", "a5", "e6", "9c", "ac"), c("f0", "9f", "98", "80"))
fichier_temoin_utf8 <- function() {
  f <- tempfile(fileext = ".R")
  l <- c("x <- \"\u00e9\"", "y <- c(\"\u65e5\u672c\", \"\U0001F600\")", "# commentaire \u00fc", "z <- 1")
  writeLines(enc2utf8(l), f, useBytes = TRUE)
  f
}
for (script in c("graphe_modules.R", "recettes_invariant.R")) {
  g <- new.env()
  sys.source(file.path(CONTROLES, script), envir = g)
  f <- fichier_temoin_utf8()
  verifier(sprintf("lecture hors UTF-8 : %s, le fichier témoin contient bien des octets non ASCII", script),
           any(grepl("[^ -~]", readLines(f, warn = FALSE), useBytes = TRUE)))
  lignes <- g$source_ascii(f)
  verifier(sprintf("lecture hors UTF-8 : %s, source_ascii() rend du texte ASCII, même nombre de lignes", script),
           length(lignes) == 4L && !any(grepl("[^ -~]", lignes, useBytes = TRUE)))
  for (lecture in list(list("source_ascii + parse(text)", function(k) parse(text = g$source_ascii(f), keep.source = k)),
                       list("analyser_fichier", function(k) g$analyser_fichier(f, keep.source = k)))) {
    for (k in c(FALSE, TRUE)) {
      e <- lecture[[2L]](k)
      octets <- function(x) as.character(charToRaw(enc2utf8(x)))
      verifier(sprintf("lecture hors UTF-8 : %s, %s (keep.source = %s) lit les littéraux non ASCII sans altération",
                       script, lecture[[1L]], k),
               identical(octets(e[[1L]][[3L]]), OCTETS_TEMOIN[[1L]]) &&
                 identical(lapply(as.list(e[[2L]][[3L]])[-1L], octets), OCTETS_TEMOIN[2:3]))
    }
  }
  unlink(f)
  f <- tempfile(fileext = ".R")
  writeBin(as.raw(c(0x78, 0x20, 0x3c, 0x2d, 0x20, 0x22, 0xe9, 0x22, 0x0a)), f)  # x <- "é" en latin-1
  verifier(sprintf("lecture hors UTF-8 : %s, source_ascii() refuse un fichier qui n'est pas en UTF-8", script),
           inherits(tryCatch(g$source_ascii(f), error = function(e) e), "error"))
  unlink(f)
  # Chaînes brutes et échappements invalides devant un caractère non ASCII : refus
  # (la réécriture en \U{...} les lirait autrement qu'en UTF-8) ; chaînes
  # ordinaires et commentaires voisins : aucun faux refus.
  e_ <- "\u00e9"
  refus <- list(
    "chaîne brute r\"(...)\"" = sprintf("a <- r\"(%s)\"", e_),
    "chaîne brute R'[...]'" = sprintf("a <- R'[x%sy]'", e_),
    "chaîne brute avec tirets et accolades" = sprintf("a <- r\"--{%s}--\"", e_),
    "chaîne brute à plan supplémentaire" = "a <- r\"(\U0001F600)\"",
    "chaîne brute sur plusieurs lignes" = c("a <- r\"(x", sprintf("%s", e_), ")\"; b <- 1"),
    "chaîne brute précédée d'une ligne non ASCII" = c(sprintf("z <- \"%s\"", e_), sprintf("\tw <- r\"{%s}\"", e_)),
    "échappement invalide \\é" = sprintf("x <- \"\\%s\"", e_),
    "échappement invalide après barres paires \\\\\\é" = sprintf("x <- \"\\\\\\%s\"", e_))
  for (n in names(refus)) {
    f <- tempfile(fileext = ".R")
    writeLines(refus[[n]], f, useBytes = TRUE)
    verifier(sprintf("lecture hors UTF-8 : %s, source_ascii() refuse %s", script, n),
             inherits(tryCatch(g$source_ascii(f), error = function(e) e), "error"))
    unlink(f)
  }
  admis <- list(
    "chaîne ordinaire non ASCII" = sprintf("x <- \"%s\"", e_),
    "barres obliques paires devant un caractère non ASCII" = sprintf("x <- \"\\\\%s\"", e_),
    "barre oblique dans un commentaire" = sprintf("x <- 1 # C:\\%s", e_),
    "chaîne brute ASCII à côté d'une chaîne non ASCII" = sprintf("a <- \"%s\"; b <- r\"(abc)\"; d <- \"%s\"", e_, e_),
    "fichier vide" = character(0))
  for (n in names(admis)) {
    f <- tempfile(fileext = ".R")
    writeLines(admis[[n]], f, useBytes = TRUE)
    verifier(sprintf("lecture hors UTF-8 : %s, source_ascii() accepte %s", script, n),
             if (inherits(r_ <- tryCatch(g$source_ascii(f), error = function(e) e), "error")) conditionMessage(r_) else TRUE)
    unlink(f)
  }
}

# Refus sous LC_ALL=C, en sous-processus, sur un dossier R/ témoin. Le symbole non
# ASCII est refusé par le parseur déjà avant #206 (même motif sur le script
# d'origine) : cas de non-régression. Chaîne brute et échappement invalide
# (#206, reprise) : refus propres à la réécriture ; le nom de recette non ASCII :
# refus de prudence de recettes_invariant.R.
dossier_R_temoin <- function(fichier, lignes) {
  d <- tempfile("R_non_ascii_")
  dir.create(d)
  writeLines(lignes, file.path(d, fichier), useBytes = TRUE)
  d
}
d <- dossier_R_temoin("outils.R", "\u00e9 <- 1")
verifier("lecture hors UTF-8 (non-régression) : graphe_modules.R refuse sous LC_ALL=C un symbole non ASCII (écart « illisible »)",
         echoue(sous_C("graphe_modules.R", shQuote(d)), "outils.R : illisible"))
unlink(d, recursive = TRUE)
d <- dossier_R_temoin("outils.R", "a <- r\"(\u00e9)\"")
verifier("lecture hors UTF-8 : graphe_modules.R refuse sous LC_ALL=C un caractère non ASCII dans une chaîne brute (écart « illisible »)",
         echoue_tous(sous_C("graphe_modules.R", shQuote(d)), c("outils.R : illisible", "chaîne brute")))
unlink(d, recursive = TRUE)
d <- dossier_R_temoin("outils.R", "x <- \"\\\u00e9\"")
verifier("lecture hors UTF-8 : graphe_modules.R refuse sous LC_ALL=C un échappement invalide devant un caractère non ASCII (écart « illisible »)",
         echoue_tous(sous_C("graphe_modules.R", shQuote(d)), c("outils.R : illisible", "échappement invalide")))
unlink(d, recursive = TRUE)
cat_temoin <- 'CATALOGUE_RECETTES <- data.frame(recette = c("a", "b"), x = 1)'
d <- dossier_R_temoin("donnees.R", c(cat_temoin, "a <- r\"(\u00e9)\""))
verifier("lecture hors UTF-8 : recettes_invariant.R refuse sous LC_ALL=C un caractère non ASCII dans une chaîne brute",
         echoue_tous(sous_C("recettes_invariant.R", shQuote(d)), c("illisible", "chaîne brute")))
unlink(d, recursive = TRUE)
d <- dossier_R_temoin("donnees.R", c(cat_temoin, "x <- \"\\\u00e9\""))
verifier("lecture hors UTF-8 : recettes_invariant.R refuse sous LC_ALL=C un échappement invalide devant un caractère non ASCII",
         echoue_tous(sous_C("recettes_invariant.R", shQuote(d)), c("illisible", "échappement invalide")))
unlink(d, recursive = TRUE)
d <- dossier_R_temoin("donnees.R", 'CATALOGUE_RECETTES <- data.frame(recette = c("agr\u00e9gats", "b"), x = 1)')
verifier("lecture hors UTF-8 : recettes_invariant.R refuse sous LC_ALL=C un nom de recette non ASCII (refus de prudence)",
         echoue(sous_C("recettes_invariant.R", shQuote(d)), "nom de recette non ASCII"))
unlink(d, recursive = TRUE)

# --- messages_refus.R sous LC_ALL=C : lecture de R/ en UTF-8 (#213, suite de #206) ---
# Avant #213 (mesuré sous LC_ALL=C) : parse(encoding = "UTF-8") acceptait sans rien
# dire un fichier de R/ dont les octets ne sont pas de l'UTF-8 valide (le même
# fichier est refusé en UTF-8), et suppressWarnings() écartait tous les
# avertissements du parseur, pas seulement « unable to translate ».
octets_invalides <- function(chemin) writeBin(c(charToRaw("x <- \""), as.raw(0xff), charToRaw("\"\n")), chemin)
csv_vide_213 <- tempfile("exceptions_", fileext = ".csv")
writeLines("fichier,fonction,expression,raison", csv_vide_213)
d <- tempfile("R_octets_invalides_"); dir.create(d)
octets_invalides(file.path(d, "outils.R"))
verifier("messages de refus : refuse sous LC_ALL=C un fichier de R/ qui n'est pas de l'UTF-8 valide (écart « illisible »)",
         echoue_tous(sous_C("messages_refus.R", shQuote(d), shQuote(csv_vide_213)), c("outils.R : illisible", "octets non UTF-8")))
verifier("messages de refus : refuse de même, hors LC_ALL=C, un fichier de R/ qui n'est pas de l'UTF-8 valide",
         echoue(controle("messages_refus.R", shQuote(d), shQuote(csv_vide_213)), "outils.R : illisible"))
unlink(d, recursive = TRUE)
r <- sous_C("messages_refus.R")
verifier("messages de refus : passe sur R/ du dépôt sous LC_ALL=C, sans avertissement (noms non ASCII de rapport.R compris)",
         if (r$statut == 0L && !any(grepl("Warning|Avertissement|unable to translate", r$sortie, useBytes = TRUE))) TRUE
         else paste(r$sortie, collapse = " | "))
d <- dossier_R_temoin("outils.R", c("f <- function(x) refuser(\"m\", \"a\", formuler(\"x %s\", citer(x)))",
                                     "g <- c(\"délais\" = \"été\")"))
r <- sous_C("messages_refus.R", shQuote(d), shQuote(csv_vide_213))
verifier("messages de refus : sous LC_ALL=C, un nom et un littéral non ASCII hors d'un message passent, sans avertissement",
         if (r$statut == 0L && !any(grepl("Warning|Avertissement|unable to translate", r$sortie, useBytes = TRUE))) TRUE
         else paste(r$sortie, collapse = " | "))
unlink(d, recursive = TRUE)
d <- dossier_R_temoin("outils.R", "f <- function() refuser(\"m\", \"a\", formuler(\"x %s\", \"é\"))")
verifier("messages de refus : sous LC_ALL=C, une constante non ASCII littérale sous %s reste refusée (littéral lu sans altération)",
         echoue(sous_C("messages_refus.R", shQuote(d), shQuote(csv_vide_213)), "valeur insérée par %s sans citation ni forme admise"))
unlink(c(d, csv_vide_213), recursive = TRUE)

# --- ordre des modules (ADR 0007, points 2.1 à 2.3) --------------------------

verifier("ordre des modules : passe sur R/ du dépôt", passe(controle("graphe_modules.R")))
verifier("graines : passe sur l'arbre du dépôt (réemplois admis, héritage figé ; #176)", passe(controle("graines.R")))
modules_temoins <- function(fichiers) {
  d <- tempfile("R_temoin_")
  dir.create(d)
  for (n in names(fichiers)) writeLines(fichiers[[n]], file.path(d, paste0(n, ".R")))
  d
}
for (cas in list(
  list(nom = "exposition appelle brut",
       fichiers = list(brut = "estimer_brut <- function(x) x",
                       exposition = "calculer_exposition <- function(x) estimer_brut(x)"),
       motif = "appel interdit exposition -> brut"),
  list(nom = "donnees appelle simulation",
       fichiers = list(simulation = "simuler_portefeuille <- function(n) n",
                       donnees = "lire_donnees <- function(d) simuler_portefeuille(d)"),
       motif = "appel interdit donnees -> simulation"),
  list(nom = "lissage appelle positionnement",
       fichiers = list(positionnement = "positionner <- function(x) x",
                       lissage = "lisser <- function(x) positionner(x)"),
       motif = "appel interdit lissage -> positionnement"),
  list(nom = "construire_table appelle simulation",
       fichiers = list(simulation = "simuler_portefeuille <- function(n) n",
                       construire_table = "construire_table <- function(d) simuler_portefeuille(d)"),
       motif = "appel interdit construire_table -> simulation"),
  list(nom = "do.call par chaîne",
       fichiers = list(outils = c("f <- function(x) do.call(\"g\", list(x))", "g <- function(x) x")),
       motif = "do.call(what = \"g\", ...)"),
  list(nom = "eval(parse())",
       fichiers = list(outils = "f <- function() eval(parse(text = \"1\"))"),
       motif = "eval(parse(...))"),
  list(nom = "::: dans R/",
       fichiers = list(outils = "f <- function() tablexp:::g()"),
       motif = "tablexp:::g"),
  list(nom = "get()",
       fichiers = list(outils = "f <- function() get(\"g\")"),
       motif = "get()"),
  list(nom = "base::get() qualifié",
       fichiers = list(outils = "f <- function() base::get(\"g\")"), motif = "get()"),
  list(nom = "utils::getFromNamespace() qualifié",
       fichiers = list(outils = "f <- function() utils::getFromNamespace(\"g\", \"tablexp\")"),
       motif = "getFromNamespace()"),
  list(nom = "base::do.call() par chaîne",
       fichiers = list(outils = "f <- function() base::do.call(\"g\", list())"),
       motif = "do.call(what = \"g\", ...)"),
  list(nom = "base::eval(parse())",
       fichiers = list(outils = "f <- function() base::eval(parse(text = \"1\"))"),
       motif = "eval(parse(...))"),
  list(nom = "do.call(args = , what = chaîne)",
       fichiers = list(outils = "f <- function() do.call(args = list(1), what = \"g\")"),
       motif = "do.call(what = \"g\", ...)"),
  list(nom = "do.call(paste0(...))",
       fichiers = list(outils = "f <- function() do.call(paste0(\"g\"), list())"),
       motif = "do.call(what = paste0(\"g\"), ...)"),
  list(nom = "eval(call())",
       fichiers = list(outils = "f <- function() eval(call(\"g\"))"), motif = "eval(call(...))"),
  list(nom = "eval(as.call())",
       fichiers = list(outils = "f <- function() eval(as.call(list(as.name(\"g\"))))"),
       motif = "eval(as.call(...))"),
  list(nom = "fichier hors des modules",
       fichiers = list(affichage = "f <- function() 1"),
       motif = "affichage.R : fichier hors des modules"),
  list(nom = "get passée comme objet (R3)",
       fichiers = list(outils = "f <- function(x) lapply(x, get)"), motif = "get()"),
  list(nom = "base::get passée comme objet (R3)",
       fichiers = list(outils = "f <- function(x) vapply(x, base::get, numeric(1))"), motif = "get()"),
  list(nom = "match.fun passée comme objet (R3)",
       fichiers = list(outils = "f <- function(x) Map(match.fun, x)"), motif = "match.fun()"),
  list(nom = "asNamespace() (R3)",
       fichiers = list(outils = "f <- function() asNamespace(\"tablexp\")$g"), motif = "asNamespace()"),
  list(nom = "getNamespace() (R3)",
       fichiers = list(outils = "f <- function() getNamespace(\"tablexp\")"), motif = "getNamespace()"),
  list(nom = "methods::getFunction() (R3)",
       fichiers = list(outils = "f <- function() methods::getFunction(\"g\")"), motif = "getFunction()"),
  list(nom = "symbole défini dans deux modules",
       fichiers = list(outils = "f <- function() 1", donnees = "f <- function() 2"),
       motif = "symbole f défini plusieurs fois")
)) {
  d <- modules_temoins(cas$fichiers)
  verifier(sprintf("ordre des modules : échoue sur le témoin « %s »", cas$nom),
           echoue(controle("graphe_modules.R", shQuote(d)), cas$motif))
  unlink(d, recursive = TRUE)
}
d <- modules_temoins(list(
  outils = "f <- function(x) x",
  donnees = "lire <- function(x) f(x)",
  simulation = "simuler <- function(x) lire(f(x))",
  positionnement = "positionner <- function(x) lisser(x)",
  lissage = c("lisser <- function(x) do.call(f, list(x))",
              "lisser2 <- function(x) do.call(function(y) y, list(x))",
              "lisser3 <- function(e) eval(e)")))
verifier("ordre des modules : passe sur un graphe conforme (simulation -> donnees, positionnement -> lissage, do.call(f), do.call(function), eval(e))",
         passe(controle("graphe_modules.R", shQuote(d))))
unlink(d, recursive = TRUE)

# --- invariant des recettes (ADR 0016, point 4.4 ; #194, M380) ----------------
# Le script lit l'arbre d'analyse de R/ ; les témoins d'injection travaillent
# sur une copie de R/ dans tempfile() (R/ n'est jamais modifié) et les cas de
# règles sur un arbre fabriqué, sans lieu admis, par appel des fonctions du
# script.

verifier("invariant des recettes : passe sur R/ du dépôt", passe(controle("recettes_invariant.R")))
copie_R <- function() {
  d <- tempfile("R_copie_")
  dir.create(d)
  file.copy(list.files(file.path(RACINE, "R"), pattern = "\\.[Rr]$", full.names = TRUE), d)
  d
}
# Ajoute `lignes` à la fin du fichier de la copie ; rend le numéro de la première ligne ajoutée.
injecter <- function(d, fichier, lignes) {
  f <- file.path(d, fichier)
  n <- length(readLines(f, encoding = "UTF-8"))
  cat(c("", lignes), file = f, sep = "\n", append = TRUE)
  n + 2L
}
# Remplace `ancien` (fixe) par `nouveau` dans le fichier de la copie ; refuse si rien ne change.
remplacer <- function(d, fichier, ancien, nouveau) {
  f <- file.path(d, fichier)
  l <- readLines(f, encoding = "UTF-8")
  m <- gsub(ancien, nouveau, l, fixed = TRUE, useBytes = TRUE)
  stopifnot(!identical(l, m))
  writeLines(m, f, useBytes = TRUE)
}
recettes <- function(d) controle("recettes_invariant.R", shQuote(d))

d <- copie_R()
n <- injecter(d, "brut.R", c("fonction_injectee <- function(recette) {",
                             "  if (recette$recette == \"agregats\") 1 else 2", "}"))
r <- recettes(d)
verifier("invariant des recettes : échoue sur un `if (recette$recette == \"agregats\")` injecté dans brut.R (R3, fichier:ligne et fonction)",
         echoue(r, sprintf("brut.R:%d : fonction fonction_injectee : règle R3 : jeton recette$recette", n + 1L)))
verifier("invariant des recettes : le littéral de la comparaison injectée est relevé de même",
         echoue(r, sprintf("brut.R:%d : fonction fonction_injectee : règle R3 : jeton \"agregats\"", n + 1L)))
unlink(d, recursive = TRUE)

d <- copie_R()
n <- injecter(d, "brut.R", c("fonction_injectee <- function(recette) {",
                             "  switch(recette$recette, agregats = 1, stocks_successifs = 2, 3)", "}"))
r <- recettes(d)
verifier("invariant des recettes : échoue sur un `switch(recette$recette, ...)` injecté (R1, sujet)",
         echoue(r, sprintf("brut.R:%d : fonction fonction_injectee : règle R1 : jeton recette$recette", n + 1L)))
verifier("invariant des recettes : le même `switch` est relevé en R2 (étiquette de cas)",
         echoue(r, sprintf("brut.R:%d : fonction fonction_injectee : règle R2 : jeton stocks_successifs", n + 1L)))
unlink(d, recursive = TRUE)

# Règle non admise dans un lieu admis : R3 dans exposition_fenetres (admise en R1 et R2 seulement).
d <- copie_R()
remplacer(d, "exposition.R", "fs <- switch(recette$recette,",
          "if (recette$recette == \"agregats\") NULL\n  fs <- switch(recette$recette,")
verifier("invariant des recettes : échoue sur une règle non admise dans un lieu admis (R3 dans exposition_fenetres)",
         echoue(recettes(d), "fonction exposition_fenetres : règle R3 : jeton recette$recette"))
unlink(d, recursive = TRUE)
# Fonction voisine d'un lieu admis : l'admission est par nom de fonction exact.
d <- copie_R()
n <- injecter(d, "exposition.R", "exposition_fenetres_bis <- function(recette) switch(recette$recette, a = 1)")
verifier("invariant des recettes : échoue sur une fonction voisine d'un lieu admis (admission par nom de fonction exact)",
         echoue(recettes(d), sprintf("exposition.R:%d : fonction exposition_fenetres_bis : règle R1", n)))
unlink(d, recursive = TRUE)

# Admission devenue inutile : l'occurrence de controler_parametres_recette disparaît.
d <- copie_R()
remplacer(d, "construire_table.R", "cat_e$recette %in% recette$recette", "TRUE")
verifier("invariant des recettes : échoue sur une admission devenue inutile (retrait de l'occurrence de controler_parametres_recette)",
         echoue(recettes(d), "admission inutile : construire_table.R, fonction controler_parametres_recette"))
unlink(d, recursive = TRUE)
# Fonction renommée : occurrence hors lieu admis et admission inutile.
d <- copie_R()
remplacer(d, "construire_table.R", "controler_parametres_recette <- function(", "controler_parametres_recettes <- function(")
r <- recettes(d)
verifier("invariant des recettes : fonction admise renommée -> occurrence hors lieu admis",
         echoue(r, "fonction controler_parametres_recettes : règle R3 : jeton cat_e$recette"))
verifier("invariant des recettes : fonction admise renommée -> admission inutile",
         echoue(r, "admission inutile : construire_table.R, fonction controler_parametres_recette (règles R3)"))
unlink(d, recursive = TRUE)

# Catalogue : absent, mal placé, non littéral.
d <- copie_R()
remplacer(d, "donnees.R", "CATALOGUE_RECETTES <- data.frame(", "CATALOGUE_AUTRE <- data.frame(")
verifier("invariant des recettes : échoue si donnees.R n'a plus CATALOGUE_RECETTES",
         echoue(recettes(d), "CATALOGUE_RECETTES : affectation de premier niveau absente"))
unlink(d, recursive = TRUE)
d <- copie_R()
remplacer(d, "donnees.R", "recette = c(\"lignes_dates_completes\", \"agregats\", \"stocks_successifs\"),",
          "recette = c(\"lignes_dates_completes\", paste0(\"agre\", \"gats\"), \"stocks_successifs\"),")
verifier("invariant des recettes : échoue si l'argument recette du catalogue n'est pas un vecteur littéral",
         echoue(recettes(d), "pas un vecteur littéral de chaînes"))
unlink(d, recursive = TRUE)
d <- tempfile("R_vide_")
dir.create(d)
verifier("invariant des recettes : échoue si donnees.R est introuvable",
         echoue(recettes(d), "donnees.R introuvable"))
unlink(d, recursive = TRUE)

# Les noms sont lus dans le catalogue de la copie, jamais recopiés dans le script :
# une 4e recette du catalogue est relevée, un nom retiré ne l'est plus.
CATALOGUE_COPIE <- "recette = c(\"lignes_dates_completes\", \"agregats\", \"stocks_successifs\"),"
d <- copie_R()
remplacer(d, "donnees.R", CATALOGUE_COPIE,
          "recette = c(\"lignes_dates_completes\", \"agregats\", \"stocks_successifs\", \"recette_temoin\"),")
n <- injecter(d, "brut.R", "fonction_injectee <- function(x) x == \"recette_temoin\"")
verifier("invariant des recettes : une 4e recette ajoutée au catalogue est relevée en R3 (noms lus dans le catalogue)",
         echoue(recettes(d), sprintf("brut.R:%d : fonction fonction_injectee : règle R3 : jeton \"recette_temoin\"", n)))
unlink(d, recursive = TRUE)
d <- copie_R()
remplacer(d, "donnees.R", CATALOGUE_COPIE,
          "recette = c(\"lignes_dates_completes\", \"stocks_successifs\"),")
n <- injecter(d, "brut.R", "fonction_injectee <- function(x) x == \"agregats\"")
r <- recettes(d)
verifier("invariant des recettes : un nom retiré du catalogue n'est plus relevé (aucun écart en brut.R)",
         !any(grepl("brut.R:", r$sortie, fixed = TRUE, useBytes = TRUE)))
verifier("invariant des recettes : un nom retiré du catalogue retire aussi les occurrences admises qui le portaient (simuler_portefeuille : admission inutile)",
         echoue(r, "admission inutile : simulation.R, fonction simuler_portefeuille"))
unlink(d, recursive = TRUE)

# Littéraux isolés, lecture pour inscription et comparaisons voisines : aucun écart.
d <- copie_R()
injecter(d, "brut.R", c("fonction_isolee <- function(recette, forme) {",
                        "  famille <- \"agregats\"",
                        "  cles <- c(\"stocks_successifs\", \"autre\")",
                        "  list(recette = recette$recette, seam = recette$seam, f = forme$nom)",
                        "  if (recette$seam == \"fenetres\" && forme$nom == \"autre\") sprintf(\"%s\", recette$recette)",
                        "}"))
verifier("invariant des recettes : un littéral isolé, une inscription de recette$recette et une comparaison sur une propriété ne sont pas relevés",
         passe(recettes(d)))
unlink(d, recursive = TRUE)

# Règles sur un arbre fabriqué, sans lieu admis (appel direct des fonctions du script).
env_recettes <- new.env()
sys.source(file.path(CONTROLES, "recettes_invariant.R"), envir = env_recettes)
CAT_TEMOIN <- "CATALOGUE_RECETTES <- data.frame(recette = c(\"lignes_dates_completes\", \"agregats\", \"stocks_successifs\"), x = 1)"
arbre_recettes <- function(...) {
  d <- tempfile("arbre_recettes_")
  dir.create(d)
  writeLines(CAT_TEMOIN, file.path(d, "donnees.R"))
  writeLines(c(...), file.path(d, "autre.R"))
  d
}
releve <- function(...) {
  d <- arbre_recettes(...)
  on.exit(unlink(d, recursive = TRUE))
  o <- env_recettes$analyser_recettes(d, env_recettes$LIEUX_ADMIS[0L, ])$occurrences
  o <- o[o$fichier == "autre.R", ]
  sort(sprintf("%s %s", o$regle, o$jeton))
}
for (cas in list(
  list(code = "f <- function(x) x == \"agregats\"", attendu = "R3 \"agregats\""),
  list(code = "f <- function(x) \"agregats\" != x", attendu = "R3 \"agregats\""),
  list(code = "f <- function(x) x %in% c(\"lignes_dates_completes\", \"autre\")", attendu = "R3 \"lignes_dates_completes\""),
  list(code = "f <- function(x) identical(x, \"agregats\")", attendu = "R3 \"agregats\""),
  list(code = "f <- function(x) match(x, c(\"agregats\", \"stocks_successifs\"))",
       attendu = c("R3 \"agregats\"", "R3 \"stocks_successifs\"")),
  list(code = "f <- function(x) is.element(\"stocks_successifs\", x)", attendu = "R3 \"stocks_successifs\""),
  list(code = "f <- function(r, y) r$recette == y", attendu = "R3 r$recette"),
  list(code = "f <- function(r, y) y != r[[\"recette\"]]", attendu = "R3 r[[\"recette\"]]"),
  list(code = "f <- function(r, y) identical(r$recette, y)", attendu = "R3 r$recette"),
  list(code = "f <- function(r, y) (r$recette) == y", attendu = "R3 r$recette"),
  list(code = "f <- function(r, y) g(r)$recette %in% y", attendu = "R3 g(r)$recette"),
  list(code = "f <- function(r, y) base::match(r$recette, y)", attendu = "R3 r$recette"),
  list(code = "f <- function(r) switch(r$recette, a = 1)", attendu = "R1 r$recette"),
  list(code = "f <- function(r) switch(EXPR = r[[\"recette\"]], a = 1)", attendu = "R1 r[[\"recette\"]]"),
  list(code = "f <- function(r) base::switch(r$recette, 1)", attendu = "R1 r$recette"),
  list(code = "f <- function(r, y) r$`recette` == y", attendu = "R3 r$`recette`"),
  list(code = "f <- function(r) switch(r$recette, `agregats` = 1, 2)",
       attendu = c("R1 r$recette", "R2 agregats")),
  list(code = "f <- function(x) switch(x, agregats = 1, \"stocks_successifs\" = , 2)",
       attendu = c("R2 agregats", "R2 stocks_successifs")),
  list(code = "f <- function(x, r) switch(x, a = r$recette == \"agregats\")",
       attendu = c("R3 \"agregats\"", "R3 r$recette"))
)) verifier(sprintf("invariant des recettes : règle relevée sur « %s »", cas$code),
            if (identical(releve(cas$code), sort(cas$attendu))) TRUE
            else paste("relevé :", paste(releve(cas$code), collapse = " | ")))
for (code in c("f <- function(x) x <- \"agregats\"",
               "f <- function(x) list(famille = \"agregats\", cle = c(\"stocks_successifs\", \"autre\"))",
               "f <- function(r) r$recette",
               "f <- function(r) paste(r$recette, r$seam)",
               "f <- function(r) list(recette = r$recette)",
               "f <- function(x) switch(x, a = 1, 2)",
               "f <- function(x) switch(x, 1, 2)",
               "f <- function(x) x == \"autre\"",
               "f <- function(x, y) x == y",
               "f <- function(x) x$nom == y$nom",
               "f <- function(r) r$seam == \"fenetres\"",
               "f <- function(r) r$recettes == 1",
               "f <- function(r) r$recette[1L]",
               "f <- function(x) x %in% c(\"autre\", \"x\")",
               "f <- function(x) paste0(x, \"agregats\") == \"y\"",
               "f <- function(x) switch(x, a = \"agregats\")",
               "# if (x == \"agregats\") 1",
               "f <- function(x) \"if (x == 'agregats') 1\""))
  verifier(sprintf("invariant des recettes : non relevé sur « %s »", code),
           if (identical(releve(code), character(0))) TRUE
           else paste("relevé :", paste(releve(code), collapse = " | ")))
# Fonction englobante : définition de premier niveau, fonction locale comprise.
englobante <- function(...) {
  d <- arbre_recettes(...)
  on.exit(unlink(d, recursive = TRUE))
  o <- env_recettes$analyser_recettes(d, env_recettes$LIEUX_ADMIS[0L, ])$occurrences
  o <- o[o$fichier == "autre.R", ]
  sprintf("%d:%s", o$ligne, o$fonction)
}
verifier("invariant des recettes : fonction englobante = définition de premier niveau (fonction locale, `=`, constante, hors affectation)",
         identical(englobante("f <- function() {", "  h <- function(x) x == \"agregats\"", "  h(1)", "}",
                              "g = function(x) x == \"agregats\"",
                              "K <- list(a = (1 == \"agregats\"))",
                              "if (TRUE == \"agregats\") 1"),
                   c("2:f", "5:g", "6:K", "7:<premier niveau>")))

# --- unicité des graines (issue #176 ; B15, avis de forme G13) -----------------
# Arbres fabriqués (tests/, R/ et la liste blanche tests/controles/
# graines_admises.csv du témoin), jamais l'arbre du dépôt (hors la copie des
# *.R du dépôt, pour les témoins d'injection) ; la liste d'héritage
# est celle du script, écartée (--sans-heritage) sauf aux témoins d'héritage,
# qui appellent les fonctions du script. Chaque règle a un témoin qui la fait
# échouer.

arbre_graines <- function(fichiers, admises = character(0), csv = TRUE) {
  d <- tempfile("arbre_graines_")
  dir.create(file.path(d, "tests", "controles"), recursive = TRUE)
  for (n in names(fichiers)) {
    p <- file.path(d, n)
    dir.create(dirname(p), recursive = TRUE, showWarnings = FALSE)
    writeLines(fichiers[[n]], p)
  }
  if (csv) writeLines(c("valeur,etendue,classe,fichiers,motif,decision", admises),
                      file.path(d, "tests", "controles", "graines_admises.csv"))
  d
}
graines <- function(fichiers, admises = character(0), csv = TRUE) {
  d <- arbre_graines(fichiers, admises, csv)
  on.exit(unlink(d, recursive = TRUE))
  controle("graines.R", shQuote(d), "--sans-heritage")
}
A_ADMISE <- function(valeur, classe, fichiers, etendue = 1)
  sprintf("%s,%s,%s,\"%s\",motif du témoin,décision du témoin", valeur, etendue, classe, paste(fichiers, collapse = "|"))

verifier("graines : sortie 1 si la liste blanche est introuvable",
         echoue(graines(list("tests/a.R" = "x <- 1"), csv = FALSE), "liste blanche introuvable"))

# graines.R sous LC_ALL=C : même lecture en UTF-8 que messages_refus.R (#213) ;
# avant, un fichier de tests/, R/ ou inst/ qui n'est pas de l'UTF-8 valide
# passait sans un mot (mesuré sous LC_ALL=C : code de sortie 0).
graines_sous_C <- function(fichiers, octets = NULL) {
  d <- arbre_graines(fichiers)
  on.exit(unlink(d, recursive = TRUE))
  if (!is.null(octets)) octets_invalides(file.path(d, octets))
  sous_C("graines.R", shQuote(d), "--sans-heritage")
}
r <- graines_sous_C(list("R/a.R" = "x <- 1"), octets = "R/a.R")
verifier("graines : refuse sous LC_ALL=C un fichier qui n'est pas de l'UTF-8 valide (écart « illisible »)",
         echoue_tous(r, c("R/a.R : illisible", "octets non UTF-8")))
d <- arbre_graines(list("R/a.R" = "x <- 1")); octets_invalides(file.path(d, "R", "a.R"))
verifier("graines : refuse de même, hors LC_ALL=C, un fichier qui n'est pas de l'UTF-8 valide",
         echoue(controle("graines.R", shQuote(d), "--sans-heritage"), "R/a.R : illisible"))
unlink(d, recursive = TRUE)
d <- arbre_graines(list("tests/a.R" = "x <- 1"))
writeLines(enc2utf8(c("set.seed(20261201L)", "g <- c(\"délais\" = \"été\")  # commentaire é")),
           file.path(d, "tests", "a.R"), useBytes = TRUE)
r <- sous_C("graines.R", shQuote(d), "--sans-heritage")
verifier("graines : sous LC_ALL=C, un fichier à noms, littéraux et commentaires non ASCII est lu, sans avertissement",
         if (r$statut == 0L && !any(grepl("Warning|Avertissement|unable to translate", r$sortie, useBytes = TRUE)) &&
             any(grepl("entier(s) de graine dans 1 fichier(s)", r$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
         else paste(r$sortie, collapse = " | "))
unlink(d, recursive = TRUE)
r <- sous_C("graines.R")
verifier("graines : passe sur l'arbre du dépôt sous LC_ALL=C, sans avertissement",
         if (r$statut == 0L && !any(grepl("Warning|Avertissement|unable to translate", r$sortie, useBytes = TRUE))) TRUE
         else paste(r$sortie, collapse = " | "))
verifier("graines : passe sur des graines toutes distinctes, tous contextes relevés",
         passe(graines(list(
           "tests/a.R" = c("set.seed(20261201L)", "sous_graine(20261202L, runif(1))"),
           "tests/b.R" = c("simuler(graine = 20261203)", "p <- list(graine = 20261204L)", "p$graine <- 20261205L",
                           "p[[\"graine\"]] <- 20261206L", "GRAINE_X <- 20261207L", "GRAINES_Y <- c(A = 20261208L, 20261209L)",
                           "GRAINE <- 20261210L", "f <- function(graine = 20261211L) graine"),
           "R/c.R" = "g <- function() sous_graine(graine = 20261212L, 1)"))))
# Chaque forme relevée, rapprochée d'un set.seed() de la même valeur dans un autre fichier.
for (cas in list(
  list(nom = "sous_graine() premier argument", code = "x <- sous_graine(20261301L, runif(1))"),
  list(nom = "sous_graine(graine = )", code = "x <- sous_graine(graine = 20261301L, runif(1))"),
  list(nom = "argument nommé graine", code = "x <- simuler(a, b, graine = 20261301)"),
  list(nom = "élément nommé graine", code = "p <- list(transition = 1, graine = 20261301L)"),
  list(nom = "paramètre par défaut graine", code = "f <- function(n, graine = 20261301L) n"),
  list(nom = "affectation à x$graine", code = "p$graine <- 20261301L"),
  list(nom = "affectation à x[[\"graine\"]]", code = "p[[\"graine\"]] <- 20261301L"),
  list(nom = "constante GRAINE_*", code = "GRAINE_JEU <- 20261301L"),
  list(nom = "constante GRAINE", code = "GRAINE <- 20261301"),
  list(nom = "constante GRAINES_* en vecteur c()", code = "GRAINES_JEU <- c(A = 1L, B = 20261301L)"),
  list(nom = "constante GRAINE_* affectée par =", code = "GRAINE_JEU = 20261301L"),
  list(nom = "set.seed() avec arguments de générateur", code = "set.seed(20261301L, kind = \"Mersenne-Twister\")")
)) verifier(sprintf("graines : réemploi non admis relevé sous la forme « %s »", cas$nom),
            echoue(graines(list("tests/a.R" = "set.seed(20261301L)", "tests/b.R" = cas$code)),
                   "20261301 : réemploi non admis"))
# Non relevé : variables, expressions, autres positions, commentaires, chaînes.
verifier("graines : passe si la valeur n'est ni littérale ni en position de graine (variable, expression, 2e argument, commentaire, chaîne)",
         passe(graines(list(
           "tests/a.R" = "set.seed(20261301L)",
           "tests/b.R" = c("g <- 20261301L", "set.seed(g)", "sous_graine(g, 1)", "sous_graine(1, 20261301L)",
                           "simuler(a, 20261301L)", "p <- list(seed = 20261301L)", "graine = GRAINE + 20261301L",
                           "# set.seed(20261301L)", "x <- \"sous_graine(20261301L, 1)\"",
                           "GRAINE_Z <- as.integer(20261301)", "x <- f(graine_mc = 20261301L)")))))
verifier("graines : échoue sur deux contextes d'un même fichier (X1 : set.seed et graine = pour deux sources d'aléa)",
         echoue(graines(list("tests/a.R" = c("jeu <- sous_graine(20261301L, runif(1))", "p <- list(graine = 20261301L)"))),
                "20261301 : réemploi non admis"))
verifier("graines : passe sur plusieurs occurrences d'un même contexte d'un même fichier (même usage supposé)",
         passe(graines(list("tests/a.R" = c("a <- sous_graine(20261301L, runif(1))", "b <- sous_graine(20261301L, runif(1))")))))
verifier("graines : un réemploi non admis nomme chaque fichier, ligne et contexte",
         echoue(graines(list("tests/a.R" = c("x <- 1", "set.seed(20261301L)"), "tests/b.R" = "p <- list(graine = 20261301L)")),
                "tests/a.R:2 [set.seed] ; tests/b.R:1 [graine= (list)]"))
# Réemplois admis : ensemble de fichiers exact.
ADM2 <- A_ADMISE(20261301, "A2", c("tests/a.R", "tests/b.R"))
verifier("graines : passe sur un réemploi admis, ensemble de fichiers exact",
         passe(graines(list("tests/a.R" = "set.seed(20261301L)", "tests/b.R" = "p <- list(graine = 20261301L)"), ADM2)))
verifier("graines : échoue si l'ensemble de fichiers d'une entrée croît (X3)",
         echoue(graines(list("tests/a.R" = "set.seed(20261301L)", "tests/b.R" = "p <- list(graine = 20261301L)",
                             "tests/c.R" = "GRAINE_C <- 20261301L"), ADM2),
                "croissance, fichier(s) nouveau(x) : tests/c.R"))
verifier("graines : échoue si un fichier d'une entrée n'a plus l'occurrence (la mention se retire)",
         echoue(graines(list("tests/a.R" = c("set.seed(20261301L)", "p <- list(graine = 20261301L)"),
                             "tests/b.R" = "x <- 1"), ADM2),
                "fichier(s) sans occurrence, à retirer de l'entrée : tests/b.R"))
verifier("graines : passe sur une entrée admise en un seul fichier, deux contextes",
         passe(graines(list("tests/a.R" = c("set.seed(20261301L)", "p <- list(graine = 20261301L)")),
                       A_ADMISE(20261301, "A1", "tests/a.R"))))
verifier("graines : échoue si une valeur admise ne l'est que pour d'autres fichiers (admission non transférable)",
         echoue(graines(list("tests/a.R" = "set.seed(20261301L)", "tests/b.R" = "set.seed(20261301L)"),
                        A_ADMISE(20261301, "A2", c("tests/a.R", "tests/z.R"))),
                "ensemble de fichiers différent"))
# Graines de garde (A5).
verifier("graines : passe sur des graines < 1000 réemployées partout (A5)",
         passe(graines(list("tests/a.R" = c("set.seed(42)", "x <- f(graine = 1L)", "set.seed(1L)", "p$graine <- 7L"),
                            "tests/b.R" = c("set.seed(42)", "x <- f(graine = 1L)", "sous_graine(7L, 1)"),
                            "R/c.R" = "p <- list(graine = 7L)"))))
verifier("graines : échoue sur une constante GRAINE_* < 1000 (A5 : pas de garde sous une constante)",
         echoue(graines(list("tests/a.R" = "GRAINE_JEU <- 42L")), "tests/a.R:1 : constante GRAINE_JEU = 42"))
verifier("graines : échoue sur un élément d'une constante GRAINES_* en vecteur < 1000",
         echoue(graines(list("tests/a.R" = "GRAINES_JEU <- c(A = 20261301L, B = 5L)")), "constante GRAINES_JEU = 5"))
verifier("graines : échoue sur la constante nue GRAINE < 1000",
         echoue(graines(list("tests/a.R" = "GRAINE <- 999L")), "constante GRAINE = 999"))
verifier("graines : la valeur 1000 n'est plus une garde (réemploi non admis)",
         echoue(graines(list("tests/a.R" = "set.seed(1000L)", "tests/b.R" = "set.seed(1000L)")), "1000 : réemploi non admis"))
# Plages.
PLAGE <- A_ADMISE(20300000, "plage", "tests/m.R", etendue = 100)
verifier("graines : passe si seule la plage de son fichier déclarant contient des valeurs",
         passe(graines(list("tests/m.R" = c("GRAINES_JEU <- c(A = 20300000L, B = 20300099L)")), PLAGE)))
verifier("graines : échoue sur une valeur dans la plage déclarée par un autre fichier",
         echoue(graines(list("tests/m.R" = "x <- 1", "tests/a.R" = "set.seed(20300050L)"), PLAGE),
                "20300050 : valeur dans la plage 20300000..20300099 déclarée par tests/m.R"))
verifier("graines : la plage est de largeur etendue (valeur + etendue exclue)",
         passe(graines(list("tests/m.R" = "x <- 1", "tests/a.R" = c("set.seed(20299999L)", "set.seed(20300100L)")), PLAGE)))
verifier("graines : échoue sur deux plages qui se recouvrent",
         echoue(graines(list("tests/m.R" = "x <- 1", "tests/n.R" = "x <- 1"),
                        c(PLAGE, A_ADMISE(20300099, "plage", "tests/n.R", etendue = 10))), "plages qui se recouvrent"))
verifier("graines : échoue si le fichier déclarant d'une plage n'existe pas",
         echoue(graines(list("tests/a.R" = "x <- 1"), PLAGE), "fichier déclaré introuvable : tests/m.R"))
# Liste blanche mal formée.
for (cas in list(
  list(nom = "classe inconnue", ligne = A_ADMISE(20261301, "A9", "tests/a.R"), motif = "classe A9 inconnue"),
  list(nom = "classe A5 (la garde n'a pas d'entrée)", ligne = A_ADMISE(20261301, "A5", "tests/a.R"), motif = "classe A5 inconnue"),
  list(nom = "valeur < 1000", ligne = A_ADMISE(999, "A2", "tests/a.R"), motif = "valeur entière >= 1000"),
  list(nom = "valeur isolée d'étendue 3", ligne = A_ADMISE(20261301, "A2", "tests/a.R", etendue = 3), motif = "valeur isolée"),
  list(nom = "plage d'étendue 1", ligne = A_ADMISE(20261301, "plage", "tests/a.R"), motif = "etendue >= 2"),
  list(nom = "sans fichier", ligne = "20261301,1,A2,,m,d", motif = "aucun fichier"),
  list(nom = "sans motif", ligne = "20261301,1,A2,tests/a.R,,d", motif = "motif et decision requis"),
  list(nom = "sans décision", ligne = "20261301,1,A2,tests/a.R,m,", motif = "motif et decision requis")
)) verifier(sprintf("graines : échoue sur une liste blanche mal formée (%s)", cas$nom),
            echoue(graines(list("tests/a.R" = "x <- 1"), cas$ligne), cas$motif))
verifier("graines : échoue sur deux entrées pour la même valeur",
         echoue(graines(list("tests/a.R" = "set.seed(20261301L)", "tests/b.R" = "set.seed(20261301L)"),
                        c(ADM2, A_ADMISE(20261301, "A4", c("tests/a.R", "tests/b.R")))),
                "plusieurs entrées"))
verifier("graines : échoue sur un fichier R illisible",
         echoue(graines(list("tests/a.R" = "x <- (")), "tests/a.R : illisible"))
d <- arbre_graines(list("tests/a.R" = "x <- 1")); writeLines("a,b", file.path(d, "tests", "controles", "graines_admises.csv"))
verifier("graines : échoue sur une liste blanche aux colonnes inattendues",
         echoue(controle("graines.R", shQuote(d)), "colonnes attendues valeur,etendue,classe,fichiers,motif,decision"))
unlink(d, recursive = TRUE)
# Entrées sans aucune occurrence (M338) et note d'une entrée sans réemploi.
verifier("graines : échoue sur une entrée de liste blanche dont la valeur n'a aucune occurrence",
         echoue(graines(list("tests/a.R" = "x <- 1"), A_ADMISE(20261301, "A2", "tests/a.R")),
                "20261301 : entrée A2 (liste blanche) sans aucune occurrence"))
verifier("graines : une entrée dont la valeur n'apparaît plus que dans un contexte passe, avec une note",
         {
           r <- graines(list("tests/a.R" = "set.seed(20261301L)"), A_ADMISE(20261301, "A4", "tests/a.R"))
           if (!isTRUE(passe(r))) passe(r) else
             if (any(grepl("20261301 : entrée A4 (liste blanche) sans réemploi observé", r$sortie, fixed = TRUE, useBytes = TRUE))) TRUE else
               "note « sans réemploi observé » absente"
         })
# Littéraux positionnels qui tombent sur un formel `graine` (M337).
DEF_SIM <- c("simuler_portefeuille <- function(loi, portefeuille, periode, graine, defauts = NULL) NULL",
             "avec_points <- function(..., graine) NULL",
             "defaut <- function(a, graine = 1L) NULL")
for (cas in list(
  list(nom = "4e argument positionnel", code = "x <- simuler_portefeuille(loi, pf, per, 20261401L)"),
  list(nom = "4e argument, forme qualifiée", code = "x <- tablexp::simuler_portefeuille(loi, pf, per, 20261401L)"),
  list(nom = "nom partiel gra =", code = "x <- simuler_portefeuille(loi, pf, per, gra = 20261401L)"),
  list(nom = "positionnel avant defauts nommé", code = "x <- simuler_portefeuille(loi, pf, per, 20261401L, defauts = d)"),
  list(nom = "arguments nommés dans le désordre, graine restant positionnelle", code = "x <- simuler_portefeuille(defauts = d, loi, pf, per, 20261401L)"),
  list(nom = "formel à valeur par défaut, 2e argument", code = "x <- defaut(1, 20261401L)")
)) verifier(sprintf("graines : littéral positionnel relevé (%s)", cas$nom),
            echoue(graines(list("R/sim.R" = DEF_SIM, "tests/a.R" = "set.seed(20261401L)", "tests/b.R" = cas$code)),
                   "20261401 : réemploi non admis"))
verifier("graines : passe si le littéral positionnel ne tombe pas sur `graine` (autre formel, après `...`, argument omis, fonction inconnue, formel nommé par ailleurs)",
         passe(graines(list("R/sim.R" = DEF_SIM, "tests/a.R" = "set.seed(20261401L)",
                            "tests/b.R" = c("x <- simuler_portefeuille(loi, 20261401L, per, 1L)",
                                            "x <- simuler_portefeuille(loi, pf, 20261401L, graine = 7L)",
                                            "x <- avec_points(1, 20261401L)",
                                            "x <- avec_points(20261401L, graine = 7L)",
                                            "x <- simuler_portefeuille(loi, , per, 20261401L)",
                                            "x <- inconnue(1, 2, 20261401L)",
                                            "x <- defaut(20261401L, graine = 7L)")))))
verifier("graines : sans définition de la fonction dans les fichiers relevés, le positionnel n'est pas vu (limite documentée)",
         passe(graines(list("tests/a.R" = "set.seed(20261401L)", "tests/b.R" = "x <- simuler_portefeuille(loi, pf, per, 20261401L)"))))
# Copie des *.R du dépôt (R/, tests/) et de sa liste blanche : l'arbre réel ne
# change pas ; les formels sont ceux de R/ (simuler_portefeuille).
copie_depot <- function() {
  d <- tempfile("copie_depot_")
  fichiers <- c(paste0("R/", list.files(file.path(RACINE, "R"), pattern = "\\.[Rr]$")),
                paste0("tests/", list.files(file.path(RACINE, "tests"), pattern = "\\.[Rr]$", recursive = TRUE)),
                "tests/controles/graines_admises.csv")
  for (x in fichiers) {
    dir.create(dirname(file.path(d, x)), recursive = TRUE, showWarnings = FALSE)
    file.copy(file.path(RACINE, x), file.path(d, x))
  }
  d
}
d <- copie_depot()
verifier("graines : la copie des *.R du dépôt passe (héritage du script)", passe(controle("graines.R", shQuote(d))))
writeLines("x <- simuler_portefeuille(loi, pf, per, 20261016L)", file.path(d, "tests", "unitaires", "test_injection.R"))
verifier("graines : injection d'un positionnel simuler_portefeuille(loi, pf, per, 20261016L) dans un fichier nouveau : échec (héritage figé, X3)",
         echoue(controle("graines.R", shQuote(d)),
                "20261016 : entrée heritage (HERITAGE_176) : ensemble de fichiers différent de l'ensemble observé (X2 ou X3) ; croissance, fichier(s) nouveau(x) : tests/unitaires/test_injection.R"))
writeLines("x <- simuler_portefeuille(loi, pf, per, 20261150L)", file.path(d, "tests", "unitaires", "test_injection.R"))
verifier("graines : injection d'un positionnel à valeur propre (20261150) : passe",
         passe(controle("graines.R", shQuote(d))))
writeLines("x <- simuler_portefeuille(loi, pf, per, 20261201L)", file.path(d, "tests", "unitaires", "test_injection.R"))
verifier("graines : injection d'un positionnel dans la plage de constat_positionnement.R : échec",
         echoue(controle("graines.R", shQuote(d)),
                "20261201 : valeur dans la plage 20261200..20271199 déclarée par tests/mesures/constat_positionnement.R"))
unlink(d, recursive = TRUE)
# Plages : l'exemption vaut pour l'héritage seul, jamais pour une entrée A1 à A4.
verifier("graines : échoue sur une plage plus deux fichiers couverts par une entrée A2 (l'exemption est réservée à l'héritage)",
         echoue(graines(list("tests/m.R" = "x <- 1", "tests/a.R" = "set.seed(20300050L)",
                             "tests/b.R" = "p <- list(graine = 20300050L)"),
                        c(PLAGE, A_ADMISE(20300050, "A2", c("tests/a.R", "tests/b.R")))),
                "20300050 : valeur dans la plage 20300000..20300099 déclarée par tests/m.R"))
# Héritage figé : appels directs des fonctions du script, sur un héritage témoin
# (le script le lit dans HERITAGE_176 ; --sans-heritage l'écarte pour les
# témoins ci-dessus).
GR <- local({
  g <- new.env()
  sys.source(file.path(CONTROLES, "graines.R"), envir = g)
  g
})
defauts_graines <- function(fichiers, admises = character(0), heritage = NULL) {
  d <- arbre_graines(fichiers, admises)
  on.exit(unlink(d, recursive = TRUE))
  rel <- GR$relever_graines(d)
  lb <- GR$lire_admises(file.path(d, "tests", "controles", "graines_admises.csv"))
  r <- GR$analyser_graines(rel$occurrences, c(lb$entrees, if (!is.null(heritage)) GR$entrees_heritage(heritage)), rel$fichiers, d)
  c(rel$defauts, lb$defauts, r$defauts)
}
heritage_temoin <- function(valeur = 20261301, fichiers = "tests/a.R|tests/b.R", pour_memoire = FALSE)
  data.frame(valeur = valeur, fichiers = fichiers, motif = "motif du témoin", pour_memoire = pour_memoire,
             stringsAsFactors = FALSE)
FICH_H <- list("tests/a.R" = "set.seed(20261301L)", "tests/b.R" = "p <- list(graine = 20261301L)")
verifier("graines : héritage : une valeur dans l'ensemble exact de ses fichiers passe",
         length(defauts_graines(FICH_H, heritage = heritage_temoin())) == 0L)
verifier("graines : héritage : un fichier de plus échoue (héritage figé, aucun membre nouveau)",
         any(grepl("croissance, fichier(s) nouveau(x) : tests/c.R",
                   defauts_graines(c(FICH_H, list("tests/c.R" = "GRAINE_C <- 20261301L")), heritage = heritage_temoin()), fixed = TRUE, useBytes = TRUE)))
verifier("graines : héritage : une valeur nouvelle échoue (réemploi non admis)",
         any(grepl("20261302 : réemploi non admis",
                   defauts_graines(c(FICH_H, list("tests/c.R" = "set.seed(20261302L)", "tests/d.R" = "set.seed(20261302L)")),
                                   heritage = heritage_temoin()), fixed = TRUE, useBytes = TRUE)))
verifier("graines : héritage : une entrée sans aucune occurrence échoue (M338)",
         any(grepl("20261301 : entrée heritage (HERITAGE_176) sans aucune occurrence",
                   defauts_graines(list("tests/a.R" = "x <- 1"), heritage = heritage_temoin()), fixed = TRUE, useBytes = TRUE)))
verifier("graines : héritage : une entrée sans occurrence marquée pour mémoire passe",
         length(defauts_graines(list("tests/a.R" = "x <- 1"), heritage = heritage_temoin(pour_memoire = TRUE))) == 0L)
verifier("graines : héritage : un fichier sans occurrence se retire de l'entrée (écart, retrait autorisé d'avance)",
         any(grepl("fichier(s) sans occurrence, à retirer de l'entrée : tests/b.R",
                   defauts_graines(list("tests/a.R" = c("set.seed(20261301L)", "p <- list(graine = 20261301L)")),
                                   heritage = heritage_temoin()), fixed = TRUE, useBytes = TRUE)))
verifier("graines : héritage : une entrée d'héritage dispense de la règle des plages pour ses fichiers",
         length(defauts_graines(list("tests/m.R" = "x <- 1", "tests/a.R" = "set.seed(20300050L)",
                                     "tests/b.R" = "p <- list(graine = 20300050L)"),
                                PLAGE, heritage_temoin(valeur = 20300050))) == 0L)
verifier("graines : héritage : l'entrée d'héritage ne dispense pas un fichier qu'elle ne nomme pas",
         any(grepl("20300050 : valeur dans la plage",
                   defauts_graines(list("tests/m.R" = "x <- 1", "tests/a.R" = "set.seed(20300050L)",
                                        "tests/b.R" = "p <- list(graine = 20300050L)",
                                        "tests/c.R" = "p <- list(graine = 20300050L)"),
                                   PLAGE, heritage_temoin(valeur = 20300050)), fixed = TRUE, useBytes = TRUE)))
HER <- GR$HERITAGE_176
verifier("graines : HERITAGE_176 : motif non vide, fichiers listés et marque pour_memoire logique pour chaque entrée, valeurs distinctes, toutes >= 1000",
         nrow(HER) > 0L && all(nzchar(HER$motif)) && all(nzchar(HER$fichiers)) && !anyDuplicated(HER$valeur) &&
           all(HER$valeur >= 1000) && is.logical(HER$pour_memoire) && !anyNA(HER$pour_memoire))
verifier("graines : HERITAGE_176 : chaque entrée pour mémoire dit pourquoi elle est hors du relevé",
         all(grepl("pour mémoire", HER$motif[HER$pour_memoire], fixed = TRUE, useBytes = TRUE)))

# --- messages de refus (ADR 0007, annotation du 05/11/2026, (c) et (f) ; #127) --
# Le script lit R/ sans charger tablexp ; sur un témoin, la liste
# d'exceptions est remplacée par un fichier CSV (vide, sauf cas contraire).
# Chaque règle du script a un témoin qui la fait échouer.

verifier("messages de refus : passe sur R/ du dépôt", passe(controle("messages_refus.R")))
exceptions_temoin <- function(lignes = character(0)) {
  f <- tempfile("exceptions_", fileext = ".csv")
  writeLines(c("fichier,fonction,expression,raison", lignes), f, useBytes = TRUE)
  f
}
sans_exception <- exceptions_temoin()
for (cas in list(
  list(nom = "message par sprintf()",
       fichiers = list(outils = "f <- function(x) refuser(\"m\", \"a\", sprintf(\"x %s\", citer(x)))"),
       motif = "message de refuser() non formé par formuler()"),
  list(nom = "message par paste0() de texte_moteur()",
       fichiers = list(outils = "f <- function(x) refuser(\"m\", \"a\", paste0(texte_moteur(\"x \"), citer(x)))"),
       motif = "message de refuser() non formé par formuler()"),
  list(nom = "message littéral sans formuler()",
       fichiers = list(outils = "f <- function() refus_tablexp(\"m\", \"a\", \"x\")"),
       motif = "message de refus_tablexp() non formé par formuler()"),
  list(nom = "message suivi jusqu'à un sprintf()",
       fichiers = list(outils = c("f <- function(x) {", "  m <- sprintf(\"x %s\", citer(x))",
                                  "  refuser(\"m\", \"a\", m)", "}")),
       motif = "message de refuser() non formé par formuler() : m"),
  list(nom = "message paramètre hors relais",
       fichiers = list(outils = "f <- function(m) refuser(\"m\", \"a\", m)"),
       motif = "message de refuser() non formé par formuler() : m"),
  list(nom = "valeur %s non citée",
       fichiers = list(outils = "f <- function(x) refuser(\"m\", \"a\", formuler(\"x %s\", x))"),
       motif = "valeur insérée par %s sans citation ni forme admise : x"),
  list(nom = "constante non ASCII sous %s",
       fichiers = list(outils = "f <- function() refuser(\"m\", \"a\", formuler(\"x %s\", \"\\u00e9\"))"),
       motif = "valeur insérée par %s sans citation ni forme admise"),
  # Constante du moteur non ASCII non marquée (M1 de la revue finale de #127) :
  # insérée par %s sans texte_moteur(), sprintf() la traduirait sous la locale C.
  list(nom = "constante non ASCII du moteur sous %s sans texte_moteur()",
       fichiers = list(outils = c("TYPES <- c(date = \"enti\\u00e8res\")",
                                  "f <- function(x) refuser(\"m\", \"a\", formuler(\"x %s\", TYPES[x]))")),
       motif = "valeur insérée par %s sans citation ni forme admise : TYPES[x]"),
  list(nom = "texte_moteur() d'une valeur reçue sous %s",
       fichiers = list(outils = "f <- function(x) refuser(\"m\", \"a\", formuler(\"x %s\", texte_moteur(x)))"),
       motif = "valeur insérée par %s sans citation ni forme admise : texte_moteur(x)"),
  list(nom = "paste() d'une valeur non citée sous %s",
       fichiers = list(outils = "f <- function(x) refuser(\"m\", \"a\", formuler(\"x %s\", paste(x, collapse = \", \")))"),
       motif = "valeur insérée par %s sans citation ni forme admise : paste(x"),
  # Formes de citation du bilan du rejeu (#299) : seules celles de CITATIONS
  # sont admises, en appel direct ou comme fonction appliquée d'un vapply().
  list(nom = "vapply() d'une fonction non d\u00e9clar\u00e9e sous %s",
       fichiers = list(outils = "f <- function(x) refuser(\"m\", \"a\", formuler(\"x %s\", vapply(x, identity, \"\", USE.NAMES = FALSE)))"),
       motif = "valeur ins\u00e9r\u00e9e par %s sans citation ni forme admise : vapply(x, identity"),
  list(nom = "valeur lue non cit\u00e9e sous %s \u00e0 c\u00f4t\u00e9 d'une citation d\u00e9clar\u00e9e",
       fichiers = list(outils = "f <- function(x, y) refuser(\"m\", \"a\", formuler(\"x %s %s\", citer_valeur_lue(x, \"toujours\"), y))"),
       motif = "valeur ins\u00e9r\u00e9e par %s sans citation ni forme admise : y"),
  list(nom = "gabarit non constant",
       fichiers = list(outils = "f <- function(g, x) refuser(\"m\", \"a\", formuler(g, citer(x)))"),
       motif = "gabarit de formuler() non constant : g"),
  list(nom = "conversions et valeurs en nombres différents",
       fichiers = list(outils = "f <- function(x) refuser(\"m\", \"a\", formuler(\"x %s %d\", citer(x)))"),
       motif = "formuler() : 2 conversion(s) pour 1 valeur(s)"),
  list(nom = "aide de message qui rend un sprintf()",
       fichiers = list(donnees = "message_aucune_recette <- function(x) sprintf(\"x %s\", x)"),
       motif = "aide de message : expression rendue non formée"),
  # Paramètre formel réaffecté sur un seul chemin : la valeur reçue atteint
  # le message quand y est FALSE (mineur 1 de l'audit de #127).
  list(nom = "paramètre formel à affectation locale conditionnelle",
       fichiers = list(outils = "f <- function(x, y) { if (y) x <- \"a\"; refuser(\"m\", \"a\", formuler(\"v %s\", x)) }"),
       motif = "valeur insérée par %s sans citation ni forme admise : x"),
  # Relais local de RELAIS (refus_plan dans valider_plan) : son message est
  # contrôlé comme celui de refuser() (mineur 2 de l'audit de #127).
  list(nom = "message d'un relais local par paste()",
       fichiers = list(construire_table = c(
         "valider_plan <- function(x) {",
         "  refus_plan <- function(motif, message, details = NULL) refuser(\"plan\", motif, message, details)",
         "  refus_plan(\"a\", paste(\"R\\u00f4le\", x))",
         "}")),
       motif = "message de refus_plan() non formé par formuler() : paste(")
)) {
  d <- modules_temoins(cas$fichiers)
  verifier(sprintf("messages de refus : échoue sur le témoin « %s »", cas$nom),
           echoue(controle("messages_refus.R", shQuote(d), shQuote(sans_exception)), cas$motif))
  unlink(d, recursive = TRUE)
}
d <- modules_temoins(list(outils = "f <- function(x) refuser(\"m\", \"a\", formuler(\"x %s\", citer(x)))"))
e <- exceptions_temoin("outils.R,f,typeof(x),type R")
verifier("messages de refus : échoue sur une exception périmée (aucun site)",
         echoue(controle("messages_refus.R", shQuote(d), shQuote(e)), "exception périmée (aucun site) : outils.R, f, typeof(x)"))
unlink(c(d, e), recursive = TRUE)
# Liste d'exceptions mal formée (ligne en double) : refusée avant l'analyse.
d <- modules_temoins(list(outils = "f <- function(x) refuser(\"m\", \"a\", formuler(\"x %s\", citer(x)))"))
e <- exceptions_temoin(c("outils.R,f,typeof(x),type R", "outils.R,f,typeof(x),type R"))
verifier("messages de refus : échoue sur une liste d'exceptions mal formée (ligne en double)",
         echoue(controle("messages_refus.R", shQuote(d), shQuote(e)),
                "liste d'exceptions : ligne en double, sans raison ou expression non ASCII"))
unlink(c(d, e), recursive = TRUE)
# Exception sur une constante non ASCII non marquée : refusée ; la même
# constante marquée par texte_moteur() à l'insertion passe sans exception.
constante_non_ascii <- c("TYPES <- c(date = \"enti\\u00e8res\")",
                         "f <- function(x) refuser(\"m\", \"a\", formuler(\"x %s\", @@))")
d <- modules_temoins(list(outils = c(constante_non_ascii[1L], sub("@@", "TYPES[x]", constante_non_ascii[2L], fixed = TRUE))))
e <- exceptions_temoin("outils.R,f,TYPES[x],libelles du catalogue")
verifier("messages de refus : échoue sur une exception couvrant une constante non ASCII non marquée",
         echoue(controle("messages_refus.R", shQuote(d), shQuote(e)),
                "exception sur la constante non ASCII non marquée TYPES (texte_moteur() requis)"))
unlink(c(d, e), recursive = TRUE)
d <- modules_temoins(list(outils = c(constante_non_ascii[1L], sub("@@", "texte_moteur(TYPES[x])", constante_non_ascii[2L], fixed = TRUE))))
verifier("messages de refus : passe sur une constante non ASCII du moteur marquée par texte_moteur(), sans exception",
         passe(controle("messages_refus.R", shQuote(d), shQuote(sans_exception))))
unlink(d, recursive = TRUE)
d <- modules_temoins(list(outils = c(
  "f <- function(x, y) {",
  "  p <- if (is.null(y)) \"NULL\" else citer_fichiers_lus(y)",
  "  refuser(\"m\", \"a\", formuler(\"x %s %s %s %s\", citer_valeur_lue(x, \"toujours\"), p, citer_segment(x),",
  "                                 vapply(x, citer_valeur_lue, \"\", \"toujours\", USE.NAMES = FALSE)))",
  "}")))
verifier("messages de refus : passe sur citer_valeur_lue(), citer_fichiers_lus() et citer_segment() (appel direct, symbole suivi, vapply() par leur nom ; #299)",
         passe(controle("messages_refus.R", shQuote(d), shQuote(sans_exception))))
unlink(d, recursive = TRUE)
d <- modules_temoins(list(outils = c(
  "f <- function(x, n) {",
  "  if (n) refuser(\"m\", \"a\", formuler(\"x %s, %d, %s, %s\", citer(x), n, liste_guillemets(x), \"ascii\"))",
  "  m <- formuler(\"y %s (%s)\", if (n) neutraliser_citation(x) else \"aucun\", paste(sans_controle(x), collapse = \", \"))",
  "  if (n) refuser(\"m\", \"b\", m)",
  "  cite <- citer(x)",
  "  refuser(\"m\", \"c\", formuler(\"z %s %s %s\", cite, typeof(x), formuler(\"\\u00e9\")))",
  "}")))
e <- exceptions_temoin("outils.R,f,typeof(x),type R")
verifier("messages de refus : passe sur un témoin conforme (citations, liste_guillemets(), if, paste(collapse), symbole suivi, exception employée)",
         passe(controle("messages_refus.R", shQuote(d), shQuote(e))))
unlink(c(d, e, sans_exception), recursive = TRUE)

# --- comparaisons exactes de messages non ASCII (#405 ; suite de #375, 8eb3257) ---
# Hors UTF-8, stop() rend « é » en <U+00E9> : un test qui compare un fragment non
# ASCII du message d'une erreur de programmation passe en UTF-8 et échoue sous la
# locale C (CI, étape « Locale C : tests unitaires », 2d9fbde). Le script lit
# tests/unitaires/*.R sans charger tablexp ; sur un témoin, le dossier lu est un
# dossier de fichiers témoins et la liste d'exceptions un fichier CSV.
# Inventaire de tests/unitaires à la création du contrôle (f48b973, mesuré par la
# sortie du script) : 6 903 comparaisons exactes examinées, 474 portent un message
# de condition (conditionMessage(), x$message ou porteur), 160 avec une constante
# non ASCII, toutes sur des refus (refus_tablexp, message marqué UTF-8) : 0
# signalée, aucune exception. Un critère de message d'erreur de programmation
# (P1 à P3, en-tête du script) distingue ces refus ; ses limites y sont écrites.
verifier("comparaisons de messages non ASCII : passe sur tests/unitaires du dépôt, 0 signalée",
         { r <- controle("messages_non_ascii_comparaisons.R")
           if (r$statut == 0L && any(grepl("0 signalée(s) ; 0 exception(s)", r$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
           else paste(r$sortie, collapse = " | ") })
temoin_405 <- function(lignes) {
  d <- tempfile("unitaires_non_ascii_")
  dir.create(d)
  writeLines(lignes, file.path(d, "test_temoin.R"), useBytes = TRUE)
  d
}
exceptions_405 <- function(lignes = character(0)) {
  f <- tempfile("exceptions_405_", fileext = ".csv")
  writeLines(c("fichier,extrait,raison", lignes), f, useBytes = TRUE)
  f
}
sans_exception_405 <- exceptions_405()
# Forme du test de la garde D de attendus_cellules() avant 8eb3257 (915071a,
# tests/unitaires/test_attendus_hors_plage.R) : la fin du message, avec « é »,
# est comparée par endsWith() ; le début, ASCII, ne l'est pas (signalement unique,
# à la ligne 3).
forme_avant_8eb3257 <- c(
  r"---(  g <- function(e) if (!is.null(e) && !inherits(e, "refus_tablexp") &&)---",
  r"---(                       startsWith(conditionMessage(e), "attendus_cellules() : nombre d'") &&)---",
  r"---(                       endsWith(conditionMessage(e), "non fini, n\u00e9gatif ou non entier (erreur de programmation).")))---",
  r"---(                     TRUE else if (is.null(e)) "aucune erreur" else conditionMessage(e))---")
d <- temoin_405(forme_avant_8eb3257)
verifier("comparaisons de messages non ASCII : échoue sur la forme du test antérieure à 8eb3257 (endsWith d'une fin « négatif » d'une erreur de programmation), une seule comparaison, ligne 3",
         echoue_tous(controle("messages_non_ascii_comparaisons.R", shQuote(d), shQuote(sans_exception_405)),
                     c("test_temoin.R:3 :", "1 signalée(s)", "ECHEC")))
r <- controle("messages_non_ascii_comparaisons.R", shQuote(d), shQuote(sans_exception_405))
verifier("comparaisons de messages non ASCII : signalement -> code de sortie 1 (verdict, pas panne)", r$statut == 1L)
unlink(d, recursive = TRUE)
# Forme corrigée (8eb3257) : parties ASCII du message ; un refus avec une
# constante non ASCII ; une constante non ASCII qui n'est pas comparée à un message.
d <- temoin_405(c(
  r"---(g <- function(e) if (!is.null(e) && !inherits(e, "refus_tablexp") &&)---",
  r"---(                     startsWith(conditionMessage(e), "attendus_cellules() : nombre d'") &&)---",
  r"---(                     endsWith(conditionMessage(e), "ou non entier (erreur de programmation).")))---",
  r"---(  TRUE else conditionMessage(e))---",
  r"---(h <- function(x) inherits(x, "refus_tablexp") && identical(conditionMessage(x), "Colonne absente : \u00ab sexe \u00bb."))---",
  r"---(k <- function(x) if (!inherits(x, "refus_tablexp")) "pas un refus" else identical(conditionMessage(x), "Colonne absente : \u00ab sexe \u00bb."))---",
  r"---(m <- function(x) if (inherits(x, "refus_tablexp")) grepl("\u00ab sexe \u00bb", conditionMessage(x), fixed = TRUE) else "pas un refus")---",
  r"---(n <- function(x) identical(x, "n\u00e9gatif (erreur de programmation)."))---",
  r"---(o <- function(x) !grepl("sans \u00e9", conditionMessage(x)))---",
  r"---(p <- function(x) inherits(x, "refus_tablexp") && !identical(conditionMessage(x), "Colonne absente : \u00ab sexe \u00bb."))---",
  r"---(q <- function(x) inherits(x, "refus_tablexp") && isTRUE(grepl("\u00ab sexe \u00bb", conditionMessage(x), fixed = TRUE)))---",
  r"---(r <- function(message, x) identical(message, "n\u00e9gatif (erreur de programmation)."))---"))
verifier("comparaisons de messages non ASCII : passe sur la forme corrigée (parties ASCII), sur une comparaison de refus (&&, enveloppes !, isTRUE(), branche else d'un if, branche then d'un if inherits) et sur une constante non ASCII qui ne vise pas un message (paramètre message, non x$message)",
         passe(controle("messages_non_ascii_comparaisons.R", shQuote(d), shQuote(sans_exception_405))))
unlink(d, recursive = TRUE)
# Formes signalées : constante en caractère littéral ou en échappement, chaque
# opérateur de comparaison exacte, chaque critère de message d'erreur de
# programmation (P1 : « erreur de programmation » dans une constante ; P2 :
# conjonction avec !inherits(., "refus_tablexp") ; P3 : branche d'un if), message
# porté par une variable ou par une fonction locale.
for (cas in list(
  list(nom = "== d'un caractère littéral (P1)",
       lignes = c("f <- function(e) conditionMessage(e) == \"négatif (erreur de programmation).\"")),
  list(nom = "!= (P1)",
       lignes = c("f <- function(e) conditionMessage(e) != \"négatif (erreur de programmation).\"")),
  list(nom = "startsWith() d'un échappement \\U{...} (P1)",
       lignes = c(r"---(f <- function(e) startsWith(conditionMessage(e), "Garde \U{e9} (erreur de programmation)"))---")),
  list(nom = "grepl(fixed = TRUE) (P1)",
       lignes = c(r"---(f <- function(e) grepl("(erreur de programmation) \u00e9", conditionMessage(e), fixed = TRUE))---")),
  list(nom = "grepl(fixed = TRUE) en conjonction avec !inherits(refus_tablexp), sans « erreur de programmation » (P2)",
       lignes = c(r"---(f <- function(e) inherits(e, "error") && (!inherits(e, "refus_tablexp")) && grepl("n\u00e9gatif", conditionMessage(e), fixed = TRUE))---")),
  list(nom = "identical() dans la branche then d'un if !inherits(refus_tablexp) (P3)",
       lignes = c(r"---(f <- function(e) if (!inherits(e, "refus_tablexp")) identical(conditionMessage(e), "n\u00e9gatif") else TRUE)---")),
  list(nom = "identical() dans la branche else d'un if inherits(refus_tablexp) (P3)",
       lignes = c(r"---(f <- function(e) if (inherits(e, "refus_tablexp")) TRUE else identical(conditionMessage(e), "n\u00e9gatif"))---")),
  list(nom = "message porté par une variable (P1)",
       lignes = c("f <- function(e) {", "  m <- conditionMessage(e)", "  endsWith(m, \"négatif (erreur de programmation).\")", "}")),
  list(nom = "!identical() en conjonction avec !inherits(refus_tablexp) (P2 traverse !)",
       lignes = c(r"---(f <- function(e) !inherits(e, "refus_tablexp") && !identical(conditionMessage(e), "n\u00e9gatif"))---")),
  list(nom = "isTRUE(grepl(fixed = TRUE)) en conjonction avec !inherits(refus_tablexp) (P2 traverse isTRUE())",
       lignes = c(r"---(f <- function(e) !inherits(e, "refus_tablexp") && isTRUE(grepl("n\u00e9gatif", conditionMessage(e), fixed = TRUE)))---")),
  list(nom = "any(startsWith()) en conjonction avec !inherits(refus_tablexp) (P2 traverse any())",
       lignes = c(r"---(f <- function(e) !inherits(e, "refus_tablexp") && any(startsWith(conditionMessage(e), "n\u00e9gatif")))---")),
  list(nom = "all(grepl(fixed = TRUE)) en conjonction avec !inherits(refus_tablexp) (P2 traverse all())",
       lignes = c(r"---(f <- function(e) !inherits(e, "refus_tablexp") && all(grepl("n\u00e9gatif", conditionMessage(e), fixed = TRUE)))---")),
  list(nom = "!any() sous parenthèses en conjonction avec !inherits(refus_tablexp) (P2 traverse (, ! et any())",
       lignes = c(r"---(f <- function(e) (!inherits(e, "refus_tablexp")) && (!any(grepl("n\u00e9gatif", conditionMessage(e), fixed = TRUE))))---")),
  list(nom = "isTRUE() autour de !inherits(refus_tablexp) && identical() (P2, ! et enveloppe non traversés après &&)",
       lignes = c(r"---(f <- function(e) isTRUE(!inherits(e, "refus_tablexp") && identical(conditionMessage(e), "n\u00e9gatif")))---")),
  list(nom = "all() autour de !inherits(refus_tablexp) && grepl(fixed = TRUE) (P2, idem)",
       lignes = c(r"---(f <- function(e) all(!inherits(e, "refus_tablexp") && grepl("n\u00e9gatif", conditionMessage(e), fixed = TRUE)))---")),
  list(nom = "! autour de (!inherits(refus_tablexp) && identical()) (P2, idem)",
       lignes = c(r"---(f <- function(e) !(!inherits(e, "refus_tablexp") && identical(conditionMessage(e), "n\u00e9gatif")))---")),
  list(nom = "isTRUE(identical()) dans la branche then d'un if !inherits(refus_tablexp) (P3 sous enveloppe)",
       lignes = c(r"---(f <- function(e) if (!inherits(e, "refus_tablexp")) isTRUE(identical(conditionMessage(e), "n\u00e9gatif")) else TRUE)---")),
  list(nom = "champ e$message (P1)",
       lignes = c(r"---(f <- function(e) endsWith(e$message, "n\u00e9gatif (erreur de programmation)."))---")),
  list(nom = "champ e$message porté par une variable (P2)",
       lignes = c(r"---(f <- function(e) { m <- e$message; !inherits(e, "refus_tablexp") && identical(m, "n\u00e9gatif") })---")),
  list(nom = "message porté par une fonction locale (P1)",
       lignes = c("msg <- function(expr) tryCatch(expr, error = function(e) conditionMessage(e))",
                  "f <- function() identical(msg(stop(\"x\")), \"négatif (erreur de programmation).\")"))
)) {
  d <- temoin_405(cas$lignes)
  verifier(sprintf("comparaisons de messages non ASCII : échoue sur le témoin « %s »", cas$nom),
           echoue_tous(controle("messages_non_ascii_comparaisons.R", shQuote(d), shQuote(sans_exception_405)),
                       c("test_temoin.R:", "1 signalée(s)")))
  unlink(d, recursive = TRUE)
}
# Exceptions : liste fermée, chaque entrée sert au moins une fois.
d <- temoin_405(forme_avant_8eb3257)
e <- exceptions_405("test_temoin.R,ou non entier (erreur de programmation).,témoin : comparaison admise pour l'essai")
verifier("comparaisons de messages non ASCII : une exception couvre la comparaison, qui n'est plus signalée",
         passe(controle("messages_non_ascii_comparaisons.R", shQuote(d), shQuote(e))))
unlink(e)
e <- exceptions_405("test_temoin.R,ne figure pas dans le fichier,témoin")
verifier("comparaisons de messages non ASCII : une exception qui ne couvre aucune comparaison est périmée (échec)",
         echoue(controle("messages_non_ascii_comparaisons.R", shQuote(d), shQuote(e)),
                "exception périmée (aucune comparaison) : test_temoin.R, ne figure pas dans le fichier"))
unlink(e)
e <- exceptions_405("autre.R,ou non entier (erreur de programmation).,témoin d'un autre fichier")
verifier("comparaisons de messages non ASCII : une exception d'un autre fichier ne couvre pas la comparaison (signalée et exception périmée)",
         echoue_tous(controle("messages_non_ascii_comparaisons.R", shQuote(d), shQuote(e)),
                     c("test_temoin.R:3 :", "exception périmée (aucune comparaison) : autre.R")))
unlink(e)
for (cas in list(list(nom = "en double", lignes = rep("test_temoin.R,x,raison", 2L)),
                 list(nom = "sans raison", lignes = "test_temoin.R,x,"))) {
  e <- exceptions_405(cas$lignes)
  verifier(sprintf("comparaisons de messages non ASCII : liste d'exceptions %s -> échec", cas$nom),
           echoue(controle("messages_non_ascii_comparaisons.R", shQuote(d), shQuote(e)), "liste d'exceptions"))
  unlink(e)
}
unlink(d, recursive = TRUE)
# Sous la locale C : lecture en UTF-8 (caractère littéral non ASCII du témoin,
# nom de test non ASCII), sans avertissement ; le dépôt passe, le témoin est signalé.
r <- sous_C("messages_non_ascii_comparaisons.R")
verifier("comparaisons de messages non ASCII : passe sur tests/unitaires du dépôt sous LC_ALL=C, sans avertissement",
         if (r$statut == 0L && !any(grepl("Warning|Avertissement|unable to translate", r$sortie, useBytes = TRUE))) TRUE
         else paste(r$sortie, collapse = " | "))
d <- temoin_405(c("f <- function(e) endsWith(conditionMessage(e), \"négatif (erreur de programmation).\")",
                  "g <- c(\"délais\" = \"été\")"))
r <- sous_C("messages_non_ascii_comparaisons.R", shQuote(d), shQuote(sans_exception_405))
verifier("comparaisons de messages non ASCII : sous LC_ALL=C, un caractère littéral non ASCII comparé est signalé, un nom non ASCII ne produit aucun avertissement",
         if (r$statut == 1L && any(grepl("test_temoin.R:1 :", r$sortie, fixed = TRUE, useBytes = TRUE)) &&
             !any(grepl("Warning|Avertissement|unable to translate", r$sortie, useBytes = TRUE))) TRUE
         else paste(r$sortie, collapse = " | "))
unlink(c(d, sans_exception_405), recursive = TRUE)

# --- tablexp sous la locale C (issue #66) -------------------------------------
# Le contrôle complet (deux installations, R1 à R12 sous C et sous UTF-8) dure
# une trentaine de secondes : il est une étape de la CI, non rejouée ici. Seul
# le chemin d'échec bon marché l'est : une racine sans package sort en code 1
# et nomme l'installation en échec.

racine_sans_package <- tempfile("racine_sans_package_")
dir.create(racine_sans_package)
verifier("locale C : racine sans package -> échec, installation sous LC_ALL=C nommée",
         echoue(controle("locale_c.R", shQuote(racine_sans_package)), "installation sous LC_ALL=C en échec"))
unlink(racine_sans_package, recursive = TRUE)

# locale_c.R sourcé ne fait que définir (sa dernière ligne ne lance principal()
# que hors de toute fonction, sys.nframe() == 0L). LOCALES_UTF8 y est dupliquée
# du harnais : l'égalité est contrôlée ici. ecart_octets() (message d'écart de
# la comparaison octet à octet) n'est pas atteinte par le chemin d'échec bon
# marché ci-dessus : attendus écrits à la main.
# Chargement par parse(encoding = "UTF-8"), comme le harnais lit les tests
# (tests/test_unitaires.R) : sys.source() sans encodage laisse les littéraux
# non ASCII de locale_c.R « unknown » alors que les attendus ci-dessous sont
# marqués UTF-8, et identical() rend alors FALSE sous la locale C (issue #81).
# La garde sys.nframe() == 0L reste sans effet : eval() ouvre un cadre.
env_locale_c <- new.env()
for (expr_ in parse(file.path(CONTROLES, "locale_c.R"), encoding = "UTF-8")) eval(expr_, env_locale_c)
verifier("locale C : sourcé, locale_c.R ne définit que des fonctions et constantes ; LOCALES_UTF8 identique à celle du harnais",
         identical(env_locale_c$LOCALES_UTF8, LOCALES_UTF8) && is.function(env_locale_c$ecart_octets) &&
           is.function(env_locale_c$locale_utf8_disponible) &&
           identical(env_locale_c$locale_utf8_disponible(), locale_utf8_disponible()) &&
           identical(env_locale_c$LOCALE_INVENTEE, LOCALE_INVENTEE) &&
           identical(deparse(env_locale_c$locale_utf8_disponible), deparse(locale_utf8_disponible)))
octets_ <- function(t) charToRaw(t)
verifier("locale C : ecart_octets() — textes identiques (le premier octet « différent » est celui qui suit la fin)",
         identical(env_locale_c$ecart_octets(octets_("ab\ncd\n"), octets_("ab\ncd\n")),
                   "longueurs 6 et 6 octets ; premier octet différent : 7 (ligne 3)"))
verifier("locale C : ecart_octets() — premier octet différent à la ligne 2",
         identical(env_locale_c$ecart_octets(octets_("ab\ncd\n"), octets_("ab\nXd\n")),
                   "longueurs 6 et 6 octets ; premier octet différent : 4 (ligne 2)"))
verifier("locale C : ecart_octets() — longueurs inégales à préfixe commun (premier octet différent = premier octet manquant)",
         identical(env_locale_c$ecart_octets(octets_("ab\ncd"), octets_("ab\ncd\nef")),
                   "longueurs 5 et 8 octets ; premier octet différent : 6 (ligne 2)") &&
           identical(env_locale_c$ecart_octets(octets_("ab\ncd\nef"), octets_("ab\ncd")),
                     "longueurs 8 et 5 octets ; premier octet différent : 6 (ligne 2)"))

# --- tablexp sous une locale latin-1 (issue #115) -------------------------------
# Comme pour la locale C : le contrôle complet (deux installations, R1 à R12 et
# quatre jeux de segments sous latin-1 et sous UTF-8) est une étape de la CI,
# non rejouée ici. Chemins d'échec bon marché : racine sans package (la locale
# est générée par localedef, l'installation sous latin-1 échoue et est nommée) ;
# localedef introuvable (PATH réduit à sh, sed, uname, rm, que le script R
# lance) : échec nommé, jamais un saut silencieux du contrôle.
# Ces deux tests dépendent de l'environnement et se sautent, avec leur raison,
# quand il ne le permet pas : le premier hors POSIX ou si la locale latin-1 ne
# peut pas être générée (critère de locale_latin1.R : generer_locale_latin1()
# réussit) ; le second hors POSIX, sans sh, sed, uname ou rm, ou si un lien
# symbolique échoue (privilèges requis sous Windows).

env_latin1 <- new.env()
for (expr_ in parse(file.path(CONTROLES, "locale_latin1.R"), encoding = "UTF-8")) eval(expr_, env_latin1)

raison_saut <- if (.Platform$OS.type != "unix") "plateforme non POSIX" else
  if (!nzchar(Sys.which("localedef"))) "localedef introuvable" else
  if (!nzchar(env_latin1$locale_utf8_disponible())) "aucune locale UTF-8 disponible" else {
    dossier_ <- tempfile("locale_generee_"); dir.create(dossier_)
    g_ <- env_latin1$generer_locale_latin1(dossier_)
    unlink(dossier_, recursive = TRUE)
    if (g_$ok) "" else "locale fr_FR.ISO-8859-1 non générable par localedef (par exemple sources fr_FR ou charmap ISO-8859-1 absents)"
  }
if (!nzchar(raison_saut)) {
  racine_sans_package <- tempfile("racine_sans_package_")
  dir.create(racine_sans_package)
  verifier("locale latin-1 : racine sans package -> échec, installation sous LC_ALL=fr_FR.ISO-8859-1 nommée",
           echoue(controle("locale_latin1.R", shQuote(racine_sans_package)),
                  "installation sous LC_ALL=fr_FR.ISO-8859-1 en échec"))
  unlink(racine_sans_package, recursive = TRUE)
} else cat(sprintf("  [sauté] locale latin-1 : racine sans package : %s\n", raison_saut))

cmds_ <- c("sh", "sed", "uname", "rm")
chemin_reduit <- tempfile("chemin_reduit_")
dir.create(chemin_reduit)
liens_ <- .Platform$OS.type == "unix" && all(nzchar(Sys.which(cmds_))) &&
  all(file.symlink(Sys.which(cmds_), file.path(chemin_reduit, cmds_)))
if (liens_) {
  verifier("locale latin-1 : localedef introuvable -> échec nommé (aucun saut silencieux)",
           echoue(executer_rscript(file.path(CONTROLES, "locale_latin1.R"), shQuote(RACINE),
                                   env = paste0("PATH=", chemin_reduit)),
                  "locale latin-1 non générée par localedef"))
} else cat("  [sauté] locale latin-1 : localedef introuvable : plateforme non POSIX, sh, sed, uname ou rm absent, ou lien symbolique impossible\n")
unlink(chemin_reduit, recursive = TRUE)

# Jeux de segments du contrôle, sourcé (mêmes précautions que locale_c.R) :
# marquage des chaînes et ordre de référence, vérifiés dans la session courante
# (UTF-8 ou C) ; le jeu mêlé, qui emploie des chaînes natives de la session, ne
# l'est que sous une session UTF-8 (sous C, les octets natifs sont du latin-1).
verifier("locale latin-1 : sourcé, locale_latin1.R ne définit que des fonctions et constantes ; LOCALES_UTF8 identique à celle du harnais",
         identical(env_latin1$LOCALES_UTF8, LOCALES_UTF8) && is.function(env_latin1$valeurs_segment) &&
           identical(env_latin1$locale_utf8_disponible(), locale_utf8_disponible()) &&
           identical(env_latin1$LOCALE_INVENTEE, LOCALE_INVENTEE) &&
           identical(deparse(env_latin1$locale_utf8_disponible), deparse(locale_utf8_disponible)))
verifier("locale latin-1 : jeux de segments — marquages (latin-1, UTF-8) et octets UTF-8 de référence, ordre des octets",
         {
           l1 <- env_latin1$valeurs_segment("latin1"); u8 <- env_latin1$valeurs_segment("utf8")
           identical(Encoding(l1), c("latin1", "unknown", "latin1", "latin1")) &&
             identical(Encoding(u8), c("UTF-8", "unknown", "UTF-8", "UTF-8")) &&
             identical(env_latin1$hex_octets(enc2utf8(l1)), c("c3bf", "61", "c3a9", "c3a0")) &&
             identical(env_latin1$ordre_reference(l1), c("61", "c3a0", "c3a9", "c3bf")) &&
             identical(env_latin1$ordre_reference(u8), c("61", "c3a9", "c3bf", "e282ac")) &&
             (!isTRUE(l10n_info()[["UTF-8"]]) ||
                identical(env_latin1$ordre_reference(env_latin1$valeurs_segment("mixte")),
                          c("61", "c3a0", "c3a9", "c3bf", "e282ac")))
         })

# --- identité des batteries et de l'image (CLAUDE.md, BATTERIES, ci.yml) -----

verifier("identité des batteries : passe sur le dépôt", passe(controle("identite_batteries.R")))
copie_racine <- function() {
  d <- tempfile("racine_temoin_")
  dir.create(file.path(d, ".claude", "workflows"), recursive = TRUE)
  dir.create(file.path(d, ".github", "workflows"), recursive = TRUE)
  file.copy(file.path(RACINE, "CLAUDE.md"), d)
  file.copy(file.path(RACINE, ".claude", "workflows", "circuit-technique.js"),
            file.path(d, ".claude", "workflows"))
  file.copy(file.path(RACINE, ".github", "workflows", c("ci.yml", "references.yml")),
            file.path(d, ".github", "workflows"))
  d
}
# Remplace la première occurrence de `motif` (éventuellement sur plusieurs
# lignes, séparées par \n) dans le texte entier ; rend le nombre
# d'occurrences.
modifier <- function(chemin, motif, remplacement) {
  texte <- paste(readLines(chemin), collapse = "\n")
  n <- sum(gregexpr(motif, texte, fixed = TRUE, useBytes = TRUE)[[1L]] > 0L)
  writeLines(sub(motif, remplacement, texte, fixed = TRUE, useBytes = TRUE), chemin)
  n
}
for (cas in list(
  list(nom = "batterie retirée de BATTERIES", fichier = c(".claude", "workflows", "circuit-technique.js"),
       motif = "  'Rscript tests/test_reproductibilite.R',", remplacement = "",
       ecart = "batteries différentes"),
  list(nom = "batterie modifiée dans CLAUDE.md", fichier = "CLAUDE.md",
       motif = "Rscript tests/concordance_doc_moteur.R --strict",
       remplacement = "Rscript tests/concordance_doc_moteur.R", ecart = "batteries différentes"),
  # Deux clôtures consécutives : verdict « liste vide », non deux commandes « ``` » (#266).
  list(nom = "bloc de code vide dans CLAUDE.md (#266)", fichier = "CLAUDE.md",
       motif = "```\nRscript tests/test_unitaires.R\nRscript tests/test_reproductibilite.R\nRscript tests/concordance_doc_moteur.R --strict\n```",
       remplacement = "```\n```", ecart = "CLAUDE.md : aucune batterie lue"),
  list(nom = "étape de batterie modifiée dans ci.yml", fichier = c(".github", "workflows", "ci.yml"),
       motif = "run: Rscript tests/test_unitaires.R", remplacement = "run: Rscript tests/test_unitaires.R --x",
       ecart = "batteries différentes"),
  list(nom = "marque « À ADAPTER » dans CLAUDE.md", fichier = "CLAUDE.md",
       motif = NA, remplacement = NA, ecart = "marque"),
  list(nom = "continue-on-error sur une étape de batterie", fichier = c(".github", "workflows", "ci.yml"),
       motif = "        run: Rscript tests/test_unitaires.R",
       remplacement = "        continue-on-error: true\n        run: Rscript tests/test_unitaires.R",
       ecart = "continue-on-error interdit"),
  list(nom = "continue-on-error sur une étape hors batterie (R2)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "        run: Rscript tests/controles/plateforme.R --exiger",
       remplacement = "        continue-on-error: true\n        run: Rscript tests/controles/plateforme.R --exiger",
       plusieurs = TRUE,
       ecart = "continue-on-error interdit"),
  list(nom = "continue-on-error au niveau du job (R2)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    name: Batteries (R 4.3.3, C.UTF-8)\n",
       remplacement = "    name: Batteries (R 4.3.3, C.UTF-8)\n    continue-on-error: true\n",
       ecart = "continue-on-error interdit"),
  list(nom = "if: au niveau du job de tests (m4)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    name: Batteries (R 4.3.3, C.UTF-8)\n",
       remplacement = "    name: Batteries (R 4.3.3, C.UTF-8)\n    if: false\n",
       ecart = "condition interdite au niveau du job"),
  list(nom = "if: false sur une étape de batterie (R2)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      - name: \"Batterie : concordance documentation et moteur\"\n        if: ${{ !cancelled() }}",
       remplacement = "      - name: \"Batterie : concordance documentation et moteur\"\n        if: false",
       ecart = "condition `if: false` interdite"),
  list(nom = "if: always() sur une étape de batterie (R2)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      - name: \"Batterie : tests unitaires\"\n        if: ${{ !cancelled() }}",
       remplacement = "      - name: \"Batterie : tests unitaires\"\n        if: ${{ always() && false }}",
       ecart = "interdite sur l'étape"),
  list(nom = "job de tests sans container:", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    container:\n      # Empreinte de l'index multi-architecture",
       remplacement = "    conteneur_retire:\n      # Empreinte de l'index multi-architecture",
       ecart = "sans `container:`"),
  list(nom = "job de tests renommé (batteries hors du job tests:)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "  tests:", remplacement = "  autres:",
       ecart = "job `tests:` absent"),
  list(nom = "TABLEXP_IMAGE différente de container.image", fichier = c(".github", "workflows", "ci.yml"),
       motif = "TABLEXP_IMAGE: rocker/r-ver:4.3.3", remplacement = "TABLEXP_IMAGE: rocker/r-ver:4.3.2",
       # Une TABLEXP_IMAGE par job conteneurisé (les trois jobs R, absence_java) :
       # en modifier une seule (la première) suffit à l'écart.
       plusieurs = TRUE,
       ecart = "chaînes d'image différentes"),
  # Contrôle 5 : jobs R et agrégateur « Tests (R 4.3.3) » de ci.yml (ADR 0008,
  # point 6, annotation du 06/12/2026 ; #478). Motifs d'écart en ASCII.
  list(nom = "agrégateur : if: always() retiré (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    needs: [tests, tests_locale_c, tests_locales]\n    if: ${{ always() }}\n",
       remplacement = "    needs: [tests, tests_locale_c, tests_locales]\n",
       ecart = "condition de job `if: (absente)"),
  list(nom = "agrégateur : if: !cancelled() au lieu de always() (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    needs: [tests, tests_locale_c, tests_locales]\n    if: ${{ always() }}\n",
       remplacement = "    needs: [tests, tests_locale_c, tests_locales]\n    if: ${{ !cancelled() }}\n",
       ecart = "condition de job `if: ${{ !cancelled() }}`"),
  list(nom = "agrégateur : needs incomplet, un job R oublié (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    needs: [tests, tests_locale_c, tests_locales]\n",
       remplacement = "    needs: [tests, tests_locale_c]\n",
       ecart = "`needs:` n'inclut pas le job R `tests_locales:`"),
  list(nom = "agrégateur : needs en liste de bloc incomplète (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    needs: [tests, tests_locale_c, tests_locales]\n",
       remplacement = "    needs:\n      - tests\n      - tests_locale_c\n",
       ecart = "`needs:` n'inclut pas le job R `tests_locales:`"),
  list(nom = "agrégateur : needs absent (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    needs: [tests, tests_locale_c, tests_locales]\n", remplacement = "",
       ecart = "`needs:` absent ou r"),
  list(nom = "agrégateur : résultat d'un job R non testé (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      RESULTAT_TESTS_LOCALES: ${{ needs.tests_locales.result }}\n", remplacement = "",
       ecart = "`needs.tests_locales.result`)"),
  list(nom = "agrégateur : comparaison à success retirée (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "[ \"${!var}\" = success ] ||", remplacement = "[ \"${!var}\" = skipped ] ||",
       ecart = "du bloc attendu (RUN_AGREGATEUR)"),
  # Constat m1 de l'audit de #478 : le bloc run: de l'agrégateur est comparé en entier.
  list(nom = "agrégateur : exit 0 à la place de exit $statut (m1)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "statut=1; }\n          done\n          exit $statut\n",
       remplacement = "statut=1; }\n          done\n          exit 0\n",
       ecart = "du bloc attendu (RUN_AGREGATEUR)"),
  list(nom = "agrégateur : != success (m1)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "[ \"${!var}\" = success ] ||", remplacement = "[ \"${!var}\" != success ] ||",
       ecart = "du bloc attendu (RUN_AGREGATEUR)"),
  list(nom = "agrégateur : || [ skipped ] ajouté (m1)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "= success ] ||", remplacement = "= success ] || [ \"${!var}\" = skipped ] ||",
       ecart = "du bloc attendu (RUN_AGREGATEUR)"),
  list(nom = "agrégateur : shell: sh (m1)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "        shell: bash\n        run: |\n          set -uo pipefail", remplacement = "        shell: sh\n        run: |\n          set -uo pipefail",
       ecart = "`shell: bash` attendu"),
  list(nom = "agrégateur : variable de résultat croisée entre deux jobs (m1)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      RESULTAT_TESTS: ${{ needs.tests.result }}", remplacement = "      RESULTAT_TESTS: ${{ needs.tests_locale_c.result }}",
       ecart = "RESULTAT_TESTS: ${{ needs.tests.result }}`"),
  # Constat m3 : liste figée des étapes de chaque job R.
  list(nom = "étape de contrôle retirée du job tests (m3)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      - name: Ordre des modules\n        if: ${{ !cancelled() }}\n        run: Rscript tests/controles/graphe_modules.R\n",
       remplacement = "", ecart = "ETAPES_ATTENDUES"),
  list(nom = "agrégateur : nom du contrôle requis porté par aucun job (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "  tests_requis:\n    name: Tests (R 4.3.3)\n", remplacement = "  tests_requis:\n    name: Tests agrege\n",
       ecart = "au lieu d'un"),
  list(nom = "agrégateur : continue-on-error (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    needs: [tests, tests_locale_c, tests_locales]\n",
       remplacement = "    needs: [tests, tests_locale_c, tests_locales]\n    continue-on-error: true\n",
       ecart = "continue-on-error interdit dans l'agr"),
  list(nom = "job R sans bascule BLAS et LAPACK (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      # Même bascule que le job `tests` (voir le job `tests_locale_c`).\n      - name: BLAS et LAPACK de référence",
       remplacement = "      # Même bascule que le job `tests` (voir le job `tests_locale_c`).\n      - name: Bascule retirée",
       ecart = "lance Rscript sans l'"),
  list(nom = "job R sans plateforme en mode strict (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "        run: Rscript tests/controles/plateforme.R --exiger\n      # Issue #91 :",
       remplacement = "        run: echo plateforme\n      # Issue #91 :",
       ecart = "plateforme.R --exiger`) absente ou en double"),
  list(nom = "bascule d'un job R différente de celle du job tests (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      # s'exécutent même si l'une des deux échoue (ADR 0008, point 3).\n      - name: BLAS et LAPACK de référence\n        run: |\n          set -euo pipefail\n",
       remplacement = "      # s'exécutent même si l'une des deux échoue (ADR 0008, point 3).\n      - name: BLAS et LAPACK de référence\n        run: |\n          set -euo pipefail\n          set -x\n",
       ecart = "job `tests_locale_c:` : bloc run:"),
  list(nom = "OPENBLAS_NUM_THREADS à 2 dans le job tests (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      OPENBLAS_NUM_THREADS: \"1\"", remplacement = "      OPENBLAS_NUM_THREADS: \"2\"",
       plusieurs = TRUE,
       ecart = "OPENBLAS_NUM_THREADS : 2"),
  list(nom = "if: au niveau d'un job R autre que tests (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    name: Locales et écritures (R 4.3.3)\n",
       remplacement = "    name: Locales et écritures (R 4.3.3)\n    if: false\n",
       ecart = "condition interdite au niveau du job `tests_locales:`"),
  list(nom = "continue-on-error dans un job R autre que tests (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    name: Batteries (R 4.3.3, locale C)\n",
       remplacement = "    name: Batteries (R 4.3.3, locale C)\n    continue-on-error: true\n",
       ecart = "continue-on-error interdit dans le job `tests_locale_c:`"),
  list(nom = "étape « Batterie : » hors du job tests (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      - name: \"Locale C : tests unitaires\"", remplacement = "      - name: \"Batterie : locale C\"",
       ecart = "hors du job `tests:`"),
  # Contrôle 4 : workflow de régénération (ADR 0009, point 6.1). Motifs
  # d'écart en ASCII : la sortie du sous-processus est lue sans conversion
  # (locale C en CI comme sur le poste).
  list(nom = "bascule BLAS et LAPACK modifiée dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "          apt-get update -q\n", remplacement = "          apt-get update -qq\n",
       ecart = "de celui de ci.yml (ligne 4 du bloc"),
  list(nom = "bascule BLAS et LAPACK modifiée dans ci.yml seul", fichier = c(".github", "workflows", "ci.yml"),
       motif = "          dpkg-query -W -f='${Package} ${Version}\\n' libblas3",
       plusieurs = TRUE,
       remplacement = "          dpkg-query -l\n          dpkg-query -W -f='${Package} ${Version}\\n' libblas3",
       ecart = "de celui de ci.yml (ligne 10 du bloc"),
  list(nom = "on: push ajouté à references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "on:\n  workflow_dispatch:", remplacement = "on:\n  push:\n  workflow_dispatch:",
       ecart = "(s) push, workflow_dispatch au lieu de workflow_dispatch seul"),
  list(nom = "étape de plateforme retirée de references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "          Rscript tests/controles/plateforme.R --exiger | tee", remplacement = "          echo plateforme | tee",
       ecart = "plateforme (`Rscript tests/controles/plateforme.R --exiger`) absente"),
  list(nom = "commande de production à la place de la plateforme dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "          Rscript tests/controles/plateforme.R --exiger | tee \"$SORTIE/plateforme.txt\"\n",
       remplacement = "          Rscript tests/reference/produire_references.R --mode x\n",
       ecart = "absente ou en double"),
  list(nom = "if: always() sur la production de references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "      - name: Production et comparaison des références\n",
       remplacement = "      - name: Production et comparaison des références\n        if: always()\n",
       ecart = "condition `if:` interdite"),
  list(nom = "permissions: contents: write dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "  contents: read", remplacement = "  contents: write", ecart = "`contents: read` attendu"),
  list(nom = "permissions au niveau du job de references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "    timeout-minutes: 30\n", remplacement = "    timeout-minutes: 30\n    permissions: write-all\n",
       ecart = "`contents: read` attendu"),
  list(nom = "secret employé dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "      SORTIE: sortie_references", remplacement = "      SORTIE: sortie_references\n      JETON: ${{ secrets.JETON }}",
       ecart = "references.yml : secret employ"),
  list(nom = "continue-on-error dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "    timeout-minutes: 30\n", remplacement = "    timeout-minutes: 30\n    continue-on-error: true\n",
       ecart = "references.yml : continue-on-error interdit"),
  list(nom = "OMP_NUM_THREADS à 2 dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "      OMP_NUM_THREADS: \"1\"", remplacement = "      OMP_NUM_THREADS: \"2\"", ecart = "OMP_NUM_THREADS : 2"),
  list(nom = "SHA d'actions/checkout différent dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "actions/checkout@11d5960a326750d5838078e36cf38b85af677262",
       remplacement = "actions/checkout@0000000000000000000000000000000000000000", ecart = "SHA de actions/checkout"),
  list(nom = "action non épinglée par SHA dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02", remplacement = "actions/upload-artifact@v4",
       ecart = "par SHA : actions/upload-artifact@v4"),
  list(nom = "references.yml sans container:", fichier = c(".github", "workflows", "references.yml"),
       motif = "    container:\n", remplacement = "    conteneur_retire:\n", ecart = "sans `container:`"),
  list(nom = "inputs interpolé dans un run: de references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "--motif \"$MOTIF\"", remplacement = "--motif \"${{ inputs.motif }}\"",
       ecart = "interpolation d'entr"),
  list(nom = "github.event interpolé dans un run: de references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "            echo \"mode : $MODE\"", remplacement = "            echo \"mode : ${{ github.event.inputs.mode }}\"",
       ecart = "interpolation d'entr"),
  list(nom = "persist-credentials retiré de references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "          persist-credentials: false", remplacement = "          persist-credentials: true",
       ecart = "persist-credentials: false absent")
)) {
  d <- copie_racine()
  chemin <- do.call(file.path, as.list(c(d, cas$fichier)))
  n <- if (cas$ecart == "marque") {
    # Octets UTF-8 écrits tels quels (useBytes), quelle que soit la locale.
    con <- file(chemin, "a"); writeLines("**\u00c0 ADAPTER** : marque témoin", con, useBytes = TRUE)
    close(con); 1L
  } else modifier(chemin, cas$motif, cas$remplacement)
  verifier(sprintf("identité des batteries : témoin « %s » préparé (%d occurrence(s), 1 remplacée)", cas$nom, n),
           if (isTRUE(cas$plusieurs)) n >= 1L else n == 1L)
  verifier(sprintf("identité des batteries : échoue sur le témoin « %s »", cas$nom),
           echoue(controle("identite_batteries.R", shQuote(d)), cas$ecart))
  unlink(d, recursive = TRUE)
}

# Constat m3 : étape latin-1 (bloc de plusieurs lignes) retirée du job des locales.
d <- copie_racine()
chemin_ci <- file.path(d, ".github", "workflows", "ci.yml")
l_ci <- readLines(chemin_ci)
i_lat <- grep("^      - name: Locale latin-1", l_ci)
i_suite <- grep("^      # Issue #104", l_ci)
verifier("identité des batteries : témoin « étape latin-1 retirée (m3) » préparé (un bloc de lignes retiré)",
         length(i_lat) == 1L && length(i_suite) == 1L && i_suite > i_lat)
writeLines(l_ci[-(i_lat:(i_suite - 1L))], chemin_ci)
verifier("identité des batteries : échoue sur le témoin « étape latin-1 retirée (m3) »",
         echoue(controle("identite_batteries.R", shQuote(d)), "ETAPES_ATTENDUES"))
unlink(d, recursive = TRUE)
# Constat m2 : `needs:` en liste de bloc complète, accepté (ses lignes `      - tests` ne sont pas des étapes).
d <- copie_racine()
n_bloc <- modifier(file.path(d, ".github", "workflows", "ci.yml"), "    needs: [tests, tests_locale_c, tests_locales]\n",
                   "    needs:\n      - tests\n      - tests_locale_c\n      - tests_locales\n")
verifier("identité des batteries : témoin « needs en bloc complet (m2) » préparé", n_bloc == 1L)
verifier("identité des batteries : passe sur le témoin « needs en liste de bloc complète (m2) »",
         passe(controle("identite_batteries.R", shQuote(d))))
unlink(d, recursive = TRUE)

d <- copie_racine()
unlink(file.path(d, ".github", "workflows", "references.yml"))
verifier("identité des batteries : échoue sur le témoin « references.yml absent »",
         echoue(controle("identite_batteries.R", shQuote(d)), "references.yml absent"))
unlink(d, recursive = TRUE)
d <- copie_racine()
verifier("identité des batteries : passe sur la copie non altérée (references.yml compris)",
         passe(controle("identite_batteries.R", shQuote(d))))
unlink(d, recursive = TRUE)

# --- plateforme (ADR 0008, points 3 à 5) --------------------------------------

env_plateforme <- new.env()
sys.source(file.path(CONTROLES, "plateforme.R"), envir = env_plateforme)
conforme <- list(
  r = "R version 4.3.3 (2024-02-29)",
  bibliotheques = c("extSoftVersion()[\"BLAS\"]" = "/usr/lib/x86_64-linux-gnu/blas/libblas.so.3.10.0",
                    "sessionInfo()$BLAS" = "/usr/lib/x86_64-linux-gnu/blas/libblas.so.3.10.0",
                    "sessionInfo()$LAPACK" = "/usr/lib/x86_64-linux-gnu/lapack/liblapack.so.3.10.0",
                    "La_library()" = "/usr/lib/x86_64-linux-gnu/lapack/liblapack.so.3.10.0"),
  la_version = "3.10.0",
  fils = c(OPENBLAS_NUM_THREADS = "1", OMP_NUM_THREADS = "1"),
  image = paste0("rocker/r-ver:4.3.3@sha256:", strrep("0123456789abcdef", 4L)))
verifier("plateforme : relevé simulé conforme -> aucun écart",
         identical(env_plateforme$defauts_plateforme(conforme), character(0)))
perturber <- function(champ, valeur, nom = NULL) {
  x <- conforme
  if (is.null(nom)) x[[champ]] <- valeur else x[[champ]][[nom]] <- valeur
  x
}
for (cas in list(
  list(nom = "R 4.3.1", x = perturber("r", "R version 4.3.1 (2023-06-16)"), motif = "R :"),
  list(nom = "OpenBLAS", x = perturber("bibliotheques", "/usr/lib/x86_64-linux-gnu/openblas-pthread/libblas.so.3",
                                       "extSoftVersion()[\"BLAS\"]"), motif = "optimisée"),
  list(nom = "BLAS interne de R", x = perturber("bibliotheques", "/usr/local/lib/R/lib/libRblas.so",
                                                "sessionInfo()$BLAS"), motif = "inattendue"),
  list(nom = "LAPACK vide", x = perturber("bibliotheques", "", "La_library()"), motif = "chemin vide"),
  list(nom = "LAPACK 3.12.0", x = perturber("la_version", "3.12.0"), motif = "La_version()"),
  list(nom = "OPENBLAS_NUM_THREADS = 2", x = perturber("fils", "2", "OPENBLAS_NUM_THREADS"),
       motif = "OPENBLAS_NUM_THREADS"),
  list(nom = "OMP_NUM_THREADS non définie", x = perturber("fils", "(non définie)", "OMP_NUM_THREADS"),
       motif = "OMP_NUM_THREADS"),
  list(nom = "image sans empreinte", x = perturber("image", "rocker/r-ver:4.3.3"), motif = "TABLEXP_IMAGE")
)) {
  d <- env_plateforme$defauts_plateforme(cas$x)
  verifier(sprintf("plateforme : écart relevé sur le témoin « %s »", cas$nom),
           if (length(d) == 1L && grepl(cas$motif, d, fixed = TRUE, useBytes = TRUE)) TRUE
           else paste("écarts :", paste(d, collapse = " ; ")))
}
# Version de la glibc (issue #72) : consignée, hors identifiant contrôlé.
verifier("plateforme : analyser_glibc lit getconf, puis ldd, sinon « inconnue »",
         identical(env_plateforme$analyser_glibc("glibc 2.35"), "glibc 2.35") &&
           identical(env_plateforme$analyser_glibc("getconf: Unrecognized variable", "ldd (Ubuntu GLIBC 2.35-0ubuntu3.8) 2.35"),
                     "ldd (Ubuntu GLIBC 2.35-0ubuntu3.8) 2.35") &&
           identical(env_plateforme$analyser_glibc(character(0), "musl libc (x86_64)"), "inconnue") &&
           identical(env_plateforme$analyser_glibc(), "inconnue"))
verifier("plateforme : version_glibc() rend une chaîne unique, sans erreur ni avertissement",
         {
           avert <- character(0)
           v <- withCallingHandlers(env_plateforme$version_glibc(),
                                    warning = function(w) { avert <<- c(avert, conditionMessage(w)); invokeRestart("muffleWarning") })
           is.character(v) && length(v) == 1L && nzchar(v) && !length(avert)
         })
verifier("plateforme : la glibc figure dans consignes_plateforme(), pas dans lignes_identifiant()",
         "glibc (libm)" %in% names(env_plateforme$consignes_plateforme()) &&
           !any(grepl("glibc", env_plateforme$lignes_identifiant(conforme), ignore.case = TRUE)) &&
           any(grepl("glibc (libm)", env_plateforme$lignes_consignees(), fixed = TRUE)))
# GITHUB_STEP_SUMMARY vidée : le résumé du job CI ne reçoit que le relevé de
# l'étape « Plateforme (mode strict) », pas ceux des témoins.
r <- executer_rscript(file.path(CONTROLES, "plateforme.R"), env = "GITHUB_STEP_SUMMARY=")
verifier("plateforme : mode relevé -> code 0 et sessionInfo() au journal",
         r$statut == 0L && any(r$sortie == "sessionInfo()") &&
           any(grepl(R.version.string, r$sortie, fixed = TRUE, useBytes = TRUE)))
r <- executer_rscript(file.path(CONTROLES, "plateforme.R"), "--exiger",
                      env = c("OPENBLAS_NUM_THREADS=2", "GITHUB_STEP_SUMMARY="))
verifier("plateforme : mode strict hors plateforme de référence -> code non nul et ::error",
         r$statut != 0L && any(startsWith(r$sortie, "::error")))

# --- concordance documentation <-> moteur (E3.3) -----------------------------

CONCORDANCE <- file.path(RACINE, "tests", "concordance_doc_moteur.R")
concordance <- function(...) executer_rscript(CONCORDANCE, c(...))
# Écriture en octets (useBytes = TRUE) : sous la locale C, writeLines() sans
# useBytes convertit les chaînes marquées UTF-8 vers le codage natif et écrit
# « <U+00E9> » à la place de « é » (#70). Pas d'enc2utf8() : sous la locale C, il
# change en « <c3><a9> » une chaîne non marquée qui porte des octets UTF-8.
latex_temoin <- function(lignes) {
  d <- tempfile("latex_temoin_"); dir.create(d)
  writeLines(lignes, file.path(d, "temoin.tex"), useBytes = TRUE)
  d
}
attente_temoin <- function(lignes) {
  f <- tempfile("attente_", fileext = ".csv")
  writeLines(c("type,nom,issue,motif", lignes), f, useBytes = TRUE)
  f
}
# Témoins construits sur les sources des catalogues requis (exports,
# fonctions-<fichier>, roles, recettes ; docs/latex/CONVENTIONS.md, section
# 3.2), relues ici indépendamment du script, pour rester valables quand un
# export, une définition ou un rôle s'ajoute.
EXPORTS <- sort(getNamespaceExports("tablexp"))
SOURCES <- local({
  g <- new.env()
  sys.source(file.path(CONTROLES, "graphe_modules.R"), envir = g)
  defs <- g$analyser_modules(file.path(RACINE, "R"))$symboles
  fichiers <- sort(sub("\\.[Rr]$", "", list.files(file.path(RACINE, "R"), pattern = "\\.[Rr]$")))
  f <- lapply(fichiers, function(m) defs$symbole[defs$module == m])
  names(f) <- paste0("fonctions-", gsub("_", "-", fichiers, fixed = TRUE, useBytes = TRUE))
  c(list(exports = EXPORTS), f,
    list(roles = catalogue_roles()$role, recettes = tablexp:::CATALOGUE_RECETTES$recette))
})
echapper <- function(n) gsub("_", "\\_", n, fixed = TRUE, useBytes = TRUE)
code_latex <- function(n) sprintf("\\code{%s()}", echapper(n))
# Entrée \catalogue{k}{nom} ; `()` pour une fonction de tablexp dans exports
# et fonctions-<fichier>.
entree <- function(k, n) {
  fonction <- (k == "exports" || startsWith(k, "fonctions-")) &&
    is.function(get(n, envir = asNamespace("tablexp")))
  sprintf("\\catalogue{%s}{%s%s}", k, echapper(n), if (fonction) "()" else "")
}
CATALOGUES_COMPLETS <- unlist(lapply(names(SOURCES), function(k)
  vapply(SOURCES[[k]], function(n) entree(k, n), character(1L))), use.names = FALSE)
retirer <- function(lignes, x) lignes[lignes != x]
vide <- latex_temoin("% aucun \\code{construire\\_table()} cité : ligne commentée")
cite <- latex_temoin(paste0("Exports : ", paste(code_latex(EXPORTS), collapse = ", "),
                            ", \\code{tools::md5sum()}, \\code{set.seed()}."))
inconnu <- latex_temoin("\\code{construire\\_table()} et \\code{fonction\\_inconnue()}.")
inconnu_args <- latex_temoin("\\code{construire\\_table(donnees, roles, plan)} et \\code{autre\\_inconnue(x, y = 2)}.")
cite_args <- latex_temoin("\\code{construire\\_table(donnees, roles, plan)}.")
# Catalogues complets, exports cités par le seul catalogue `exports` ; une
# entrée commentée n'est pas lue ; la ligne de définition de la macro n'est
# pas une entrée.
complet <- latex_temoin(c("\\newcommand{\\catalogue}[2]{\\code{#2}}", CATALOGUES_COMPLETS,
                          "% \\catalogue{bidule}{commentee}"))
role_retire <- SOURCES$roles[1L]
incomplet <- latex_temoin(retirer(CATALOGUES_COMPLETS, entree("roles", role_retire)))
en_trop <- latex_temoin(c(CATALOGUES_COMPLETS, "\\catalogue{recettes}{recette\\_inventee}"))
doublon <- latex_temoin(c(CATALOGUES_COMPLETS, entree("fonctions-outils", "sous_graine")))
cat_inconnu <- latex_temoin(c(CATALOGUES_COMPLETS, "\\catalogue{bidule}{x}"))
sans_roles <- latex_temoin(CATALOGUES_COMPLETS[!startsWith(CATALOGUES_COMPLETS, "\\catalogue{roles}")])
forme <- latex_temoin(c(retirer(CATALOGUES_COMPLETS, entree("fonctions-outils", "sous_graine")),
                        "\\catalogue{fonctions-outils}{sous\\_graine}"))
lignes_catalogues <- sprintf("catalogue,%s,#11,en attente", names(SOURCES))
attente_ok <- attente_temoin(c(sprintf("export,%s,#11,en attente", EXPORTS), lignes_catalogues))
attente_cat <- attente_temoin(lignes_catalogues)
attente_vide <- attente_temoin(character(0))
attente_perimee <- attente_temoin(c(sprintf("export,%s,#11,en attente", EXPORTS), lignes_catalogues,
                                    "export,nom_disparu,#9,retiré"))
attente_sans_issue <- attente_temoin(c("export,construire_table,11,en attente", lignes_catalogues))
attente_cat_inconnu <- attente_temoin(c(lignes_catalogues, "catalogue,bidule,#11,en attente"))
attente_type <- attente_temoin(c(lignes_catalogues, "fonction,construire_table,#11,en attente"))
attente_doublon <- attente_temoin(c(lignes_catalogues, lignes_catalogues[1L]))
attente_ancienne <- tempfile("attente_", fileext = ".csv")
writeLines(c("nom,issue,motif", "construire_table,#11,en attente"), attente_ancienne)

verifier("concordance : passe sur le dépôt (--strict)", passe(concordance("--strict")))
verifier("concordance : export non cité, en attente -> code 0",
         passe(concordance("--strict", "--latex", shQuote(vide), "--attente", shQuote(attente_ok))))
verifier("concordance : export non cité, hors attente -> échec",
         echoue(concordance("--strict", "--latex", shQuote(vide), "--attente", shQuote(attente_cat)),
                "absent de la liste d'attente"))
verifier("concordance : export cité et encore en attente -> succès inattendu, échec",
         echoue(concordance("--strict", "--latex", shQuote(cite), "--attente", shQuote(attente_ok)),
                "succès inattendu"))
verifier("concordance : export cité, catalogues en attente, fonctions de base citées -> code 0",
         passe(concordance("--strict", "--latex", shQuote(cite), "--attente", shQuote(attente_cat))))
verifier("concordance : fonction citée introuvable -> échec",
         echoue(concordance("--strict", "--latex", shQuote(inconnu), "--attente", shQuote(attente_cat)),
                "fonction_inconnue() existe"))
verifier("concordance : ligne d'attente qui n'est pas un export -> échec",
         echoue(concordance("--strict", "--latex", shQuote(vide), "--attente", shQuote(attente_perimee)),
                "nom_disparu"))
verifier("concordance : ligne d'attente sans renvoi « #N » -> échec",
         echoue(concordance("--strict", "--latex", shQuote(vide), "--attente", shQuote(attente_sans_issue))))
verifier("concordance : fonction citée avec arguments introuvable -> échec",
         echoue(concordance("--strict", "--latex", shQuote(inconnu_args), "--attente", shQuote(attente_cat)),
                "autre_inconnue() existe"))
verifier("concordance : export cité avec arguments -> lu comme cité (succès inattendu en attente)",
         echoue(concordance("--strict", "--latex", shQuote(cite_args), "--attente", shQuote(attente_ok)),
                "succès inattendu"))
# Citation \code{nom(...)} répartie sur deux lignes ou plus (#90) : lue comme
# une citation sur une ligne ; un témoin de chaque issue du contrôle 1.
inconnu_2l <- latex_temoin(c("\\code{construire\\_table(donnees, roles, plan)} et",
                             "\\code{fantome\\_deux\\_lignes(x,", "  y = 2)}."))
inconnu_3l <- latex_temoin(c("\\code{fantome\\_trois\\_lignes(x,", "  y = 2,", "  z = 3)}."))
cite_2l <- latex_temoin(c("\\code{construire\\_table(donnees,", "  roles, plan)}."))
base_2l <- latex_temoin(c("\\code{tools::md5sum(files,", "  x)} et \\code{set.seed(", "1)}."))
verifier("concordance : fonction citée introuvable, \\code{nom(...)} sur deux lignes -> échec (#90)",
         echoue(concordance("--strict", "--latex", shQuote(inconnu_2l), "--attente", shQuote(attente_cat)),
                "fantome_deux_lignes() existe"))
verifier("concordance : fonction citée introuvable, \\code{nom(...)} sur trois lignes -> échec (#90)",
         echoue(concordance("--strict", "--latex", shQuote(inconnu_3l), "--attente", shQuote(attente_cat)),
                "fantome_trois_lignes() existe"))
verifier("concordance : export cité sur deux lignes -> lu comme cité (succès inattendu en attente) (#90)",
         echoue(concordance("--strict", "--latex", shQuote(cite_2l), "--attente", shQuote(attente_ok)),
                "succès inattendu"))
verifier("concordance : fonctions de base citées sur deux lignes (pkg::nom et nom) -> code 0 (#90)",
         passe(concordance("--strict", "--latex", shQuote(base_2l), "--attente", shQuote(attente_ok))))
verifier("concordance : --latex sans valeur -> échec",
         echoue(concordance("--strict", "--latex")))
verifier("concordance : --latex vers un dossier inexistant -> échec",
         echoue(concordance("--strict", "--latex", shQuote(tempfile("absent_"))), "dossier introuvable"))
verifier("concordance : sans --strict, écart -> code 0 (mode rapport)",
         passe(concordance("--latex", shQuote(inconnu), "--attente", shQuote(attente_vide))))
# Catalogues (CONVENTIONS.md, section 3.2).
verifier(sprintf("concordance : témoin des catalogues complet (%d entrées, %d catalogues)",
                 length(CATALOGUES_COMPLETS), length(SOURCES)),
         length(CATALOGUES_COMPLETS) > length(SOURCES) && all(lengths(SOURCES) > 0L))
verifier("concordance : catalogues complets, attente vide -> code 0 (exports cités par le catalogue)",
         passe(concordance("--strict", "--latex", shQuote(complet), "--attente", shQuote(attente_vide))))
verifier("concordance : catalogue incomplet -> échec",
         echoue(concordance("--strict", "--latex", shQuote(incomplet), "--attente", shQuote(attente_vide)),
                paste("absents du document :", role_retire)))
verifier("concordance : nom de catalogue en trop -> échec",
         echoue(concordance("--strict", "--latex", shQuote(en_trop), "--attente", shQuote(attente_vide)),
                "absents de la source : recette_inventee"))
verifier("concordance : nom de catalogue en double -> échec",
         echoue(concordance("--strict", "--latex", shQuote(doublon), "--attente", shQuote(attente_vide)),
                "en double : sous_graine"))
verifier("concordance : catalogue inconnu -> échec",
         echoue(concordance("--strict", "--latex", shQuote(cat_inconnu), "--attente", shQuote(attente_vide)),
                "catalogue inconnu"))
verifier("concordance : fonction de catalogue sans () -> échec",
         echoue(concordance("--strict", "--latex", shQuote(forme), "--attente", shQuote(attente_vide)),
                "forme fausse : sous_graine (fonction sans ())"))
# Entrées de catalogue en attente (type `entree`, #15).
entree_attendue <- SOURCES[["fonctions-exposition"]][1L]
sans_entree <- latex_temoin(retirer(CATALOGUES_COMPLETS, entree("fonctions-exposition", entree_attendue)))
attente_entree <- attente_temoin(sprintf("entree,fonctions-exposition:%s,#15,en attente", entree_attendue))
verifier("concordance : entrée de catalogue absente, en attente (type entree) -> code 0",
         passe(concordance("--strict", "--latex", shQuote(sans_entree), "--attente", shQuote(attente_entree))))
verifier("concordance : entrée de catalogue absente, hors attente -> échec",
         echoue(concordance("--strict", "--latex", shQuote(sans_entree), "--attente", shQuote(attente_vide)),
                paste("absents du document :", entree_attendue)))
verifier("concordance : entrée de catalogue présente et encore en attente -> succès inattendu, échec",
         echoue(concordance("--strict", "--latex", shQuote(complet), "--attente", shQuote(attente_entree)),
                "succès inattendu"))
verifier("concordance : entrée en attente absente de la source -> échec",
         echoue(concordance("--strict", "--latex", shQuote(complet), "--attente",
                            shQuote(attente_temoin("entree,fonctions-exposition:nom_disparu,#15,en attente"))),
                "absent de la source de fonctions-exposition"))
verifier("concordance : entrée en attente hors de la forme <catalogue>:<nom> -> échec",
         echoue(concordance("--strict", "--latex", shQuote(complet), "--attente",
                            shQuote(attente_temoin(sprintf("entree,%s,#15,en attente", entree_attendue)))),
                "hors de la forme"))
verifier("concordance : entrée en attente d'un catalogue lui-même en attente -> échec (ligne redondante)",
         echoue(concordance("--strict", "--latex", shQuote(vide), "--attente",
                            shQuote(attente_temoin(c(sprintf("export,%s,#11,en attente", EXPORTS), lignes_catalogues,
                                                     sprintf("entree,fonctions-exposition:%s,#15,en attente",
                                                             entree_attendue))))),
                "ligne redondante"))
# Entrées que le motif ne lit pas : signalées, jamais ignorées (constat M1).
for (cas in list(
  list(nom = "catalogue en majuscules", lignes = "\\catalogue{Roles}{x}"),
  list(nom = "espace avant l'accolade", lignes = "\\catalogue {roles}{x}"),
  list(nom = "accolade dans le nom", lignes = "\\catalogue{roles}{\\textit{x}}"),
  list(nom = "entrée coupée sur deux lignes", lignes = c("\\catalogue{roles}", "{x}")),
  list(nom = "deuxième entrée illisible sur une ligne lue",
       lignes = "\\catalogue{roles}{x} & \\catalogue{Roles}{y}")
)) {
  d <- latex_temoin(c(CATALOGUES_COMPLETS, cas$lignes))
  verifier(sprintf("concordance : entrée de catalogue illisible (%s) -> échec", cas$nom),
           echoue(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                  "entrée de catalogue illisible"))
  unlink(d, recursive = TRUE)
}
# Retrait des commentaires LaTeX : `%` précédé d'un nombre pair de barres
# obliques inverses, hors \verb et premier argument de \url et \href. Une
# citation placée après un `%` qui n'ouvre pas de commentaire est lue (et
# échoue ici, la fonction n'existant pas) ; après un vrai commentaire, elle
# ne l'est pas.
for (cas in list(
  list(nom = "après \\url{...%...}", ligne = "\\url{https://exemple.org/a%20b} \\code{inconnue\\_url()}",
       motif = "inconnue_url() existe"),
  list(nom = "après \\href{...%...}{...}", ligne = "\\href{https://exemple.org/%41}{lien} \\code{inconnue\\_href()}",
       motif = "inconnue_href() existe"),
  list(nom = "après \\verb|...%...|", ligne = "\\verb|50%| \\code{inconnue\\_verb()}",
       motif = "inconnue_verb() existe"),
  list(nom = "après \\%", ligne = "50\\% \\code{inconnue\\_pct()}", motif = "inconnue_pct() existe"),
  list(nom = "après \\\\\\% (trois barres)", ligne = "a\\\\\\% \\code{inconnue\\_trois()}",
       motif = "inconnue_trois() existe")
)) {
  d <- latex_temoin(c(CATALOGUES_COMPLETS, cas$ligne))
  verifier(sprintf("concordance : %% qui n'ouvre pas de commentaire (%s) -> citation lue, échec", cas$nom),
           echoue(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), cas$motif))
  unlink(d, recursive = TRUE)
}
d <- latex_temoin(c(CATALOGUES_COMPLETS, "fin de ligne\\\\% \\code{inconnue\\_commentee()}",
                    "\\url{https://exemple.org/a%20b} texte % \\catalogue{bidule}{commentee}",
                    "\\verb|%| texte % \\code{inconnue\\_apres\\_verb()}"))
verifier("concordance : citations après un vrai commentaire (\\\\%, % après \\url et \\verb) non lues -> code 0",
         passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide))))
unlink(d, recursive = TRUE)
verifier("concordance : catalogue requis absent, hors attente -> échec",
         echoue(concordance("--strict", "--latex", shQuote(sans_roles), "--attente", shQuote(attente_vide)),
                "catalogue requis sans entrée"))
verifier("concordance : catalogues présents et encore en attente -> succès inattendu, échec",
         echoue(concordance("--strict", "--latex", shQuote(complet), "--attente", shQuote(attente_cat)),
                "succès inattendu"))
verifier("concordance : ligne d'attente d'un catalogue inconnu -> échec",
         echoue(concordance("--strict", "--latex", shQuote(vide), "--attente", shQuote(attente_cat_inconnu)),
                "pas un catalogue requis"))
verifier("concordance : ligne d'attente de type inconnu -> échec",
         echoue(concordance("--strict", "--latex", shQuote(cite), "--attente", shQuote(attente_type)),
                "type « fonction »"))
verifier("concordance : ligne d'attente en double -> échec",
         echoue(concordance("--strict", "--latex", shQuote(cite), "--attente", shQuote(attente_doublon)),
                "ligne en double"))
verifier("concordance : liste d'attente à l'ancien format (nom, issue, motif) -> échec",
         echoue(concordance("--strict", "--latex", shQuote(complet), "--attente", shQuote(attente_ancienne)),
                "colonnes lues : nom, issue, motif"))
unlink(c(vide, cite, inconnu, inconnu_args, cite_args, inconnu_2l, inconnu_3l, cite_2l, base_2l, complet, incomplet, en_trop, doublon,
         cat_inconnu, sans_roles, forme), recursive = TRUE)
unlink(c(attente_ok, attente_cat, attente_vide, attente_perimee, attente_sans_issue,
         attente_cat_inconnu, attente_type, attente_doublon, attente_ancienne))

# --- concordance : constantes de version et fiche de construction (#70) ------
#
# Témoins construits sur les valeurs du package (constantes, ORDRE_CHAMPS_FICHE
# et BLOCS_LECTURE_FICHE ; leur égalité à names(fiche) est contrôlée par
# test_serialisation.R), pour rester valables quand la fiche évolue : la
# concordance est lancée sur un document minimal qui reprend les formes lues
# (liste d'items à partir de \textbf{identification}, paragraphe
# \emph{<bloc>}~:, citations des constantes, ligne de catalogue), dans l'état
# juste, puis avec des écarts ; les écarts de constantes, de noms fantômes et
# de blocs, qui se signalent par des messages distincts, sont groupés par
# témoin (un lancement du script coûte quelques secondes).
attente_vide <- attente_temoin(character(0))  # la précédente est supprimée plus haut
NS_TABLEXP <- asNamespace("tablexp")
V_FICHE <- NS_TABLEXP[["VERSION_FICHE"]]
CHAMPS_FICHE <- NS_TABLEXP[["ORDRE_CHAMPS_FICHE"]]
BLOCS_FICHE <- NS_TABLEXP[["BLOCS_LECTURE_FICHE"]]
numero <- function(nom) as.integer(sub("^.*[^0-9]", "", NS_TABLEXP[[nom]]))
code_champs <- function(x, sep) paste(sprintf("\\code{%s}", echapper(x)), collapse = sep)
# Lignes du document minimal ; chaque argument remplace la valeur juste.
# `ajout` : texte ajouté à la fin de la liste des champs ; `phrase` : ligne
# ajoutée après la liste.
fiche_temoin <- function(version = V_FICHE, version_catalogue = V_FICHE, champs = CHAMPS_FICHE,
                         blocs = BLOCS_FICHE, entete = numero("ENTETE_CANONIQUE"),
                         resultat = numero("REPRESENTATION_RESULTAT"),
                         plan = numero("PREMIERE_LIGNE_PLAN"), fiche = numero("PREMIERE_LIGNE_FICHE"),
                         ajout = "", phrase = character(0)) {
  c(sub("\\catalogue{fonctions-rapport}{VERSION\\_FICHE}",
        sprintf("\\catalogue{fonctions-rapport}{VERSION\\_FICHE} & constante & --- & version de la fiche (%s) \\\\", version_catalogue),
        CATALOGUES_COMPLETS, fixed = TRUE),
    "\\begin{itemize}",
    sprintf("  \\item \\textbf{identification}~: %s (\\code{VERSION\\_FICHE}, %s)~; %s%s", code_champs(champs[1L], ""),
            version, code_champs(champs[-1L], "~; "), ajout),
    "\\end{itemize}",
    phrase,
    sprintf("(\\code{ENTETE\\_CANONIQUE}, \\code{\"tablexp canonique %s\"})", entete),
    sprintf("\\code{tablexp resultat %s} (\\code{REPRESENTATION\\_RESULTAT})", resultat),
    sprintf("\\code{tablexp plan %s} (\\code{PREMIERE\\_LIGNE\\_PLAN}) et \\code{tablexp fiche %s}", plan, fiche),
    paste0(paste(sprintf("\\emph{%s}~: %s", names(blocs), vapply(blocs, code_champs, "", sep = ", ")), collapse = "~; "), "."))
}
# Témoins à écarts, chacun avec les motifs que la sortie doit tous contenir.
ecarts_fiche <- list(
  list("six écarts de constantes (VERSION_FICHE dans la liste et dans le catalogue, quatre en-têtes)",
       fiche_temoin(version = V_FICHE - 1L, version_catalogue = V_FICHE + 1L, entete = 9L, resultat = 9L, plan = 9L, fiche = 9L),
       c(sprintf("VERSION_FICHE citée avec sa valeur (%d)", V_FICHE),
         sprintf("le document cite %d, %d, le package %d", V_FICHE - 1L, V_FICHE + 1L, V_FICHE),
         "ENTETE_CANONIQUE citée avec sa valeur", "REPRESENTATION_RESULTAT citée avec sa valeur",
         "PREMIERE_LIGNE_PLAN citée avec sa valeur", "PREMIERE_LIGNE_FICHE citée avec sa valeur")),
  list("VERSION_FICHE citée en prose (« La constante \\code{VERSION\\_FICHE} vaut N. »)",
       fiche_temoin(phrase = sprintf("La constante \\code{VERSION\\_FICHE} vaut %d.", V_FICHE - 1L)),
       sprintf("le document cite %d, le package %d", V_FICHE - 1L, V_FICHE)),
  list("champ de la fiche absent du document (nombre_lignes_exclues)",
       fiche_temoin(champs = setdiff(CHAMPS_FICHE, "nombre_lignes_exclues")),
       "champs de la fiche absents du document : nombre_lignes_exclues"),
  list("ordre des champs", fiche_temoin(champs = CHAMPS_FICHE[c(2L, 1L, seq_along(CHAMPS_FICHE)[-(1:2)])]),
       "ordre du document"),
  list("trois noms fantômes (en tête de clause, après « et », après une virgule)",
       fiche_temoin(ajout = " \\code{versions} et \\code{fantome\\_et}, \\code{fantome\\_virgule}~; \\code{fantome\\_tete}"),
       "absents de la fiche, du package et de la liste blanche : fantome_et, fantome_virgule, fantome_tete"),
  list("fonction citée avec () inconnue dans la liste des champs",
       fiche_temoin(ajout = " \\code{fonction\\_fantome()}"),
       "absents de la fiche, du package et de la liste blanche : fonction_fantome"),
  list("trois écarts de blocs de lecture (champ absent, ordre d'un bloc, bloc en plus)",
       fiche_temoin(blocs = c(Map(function(champs, b) if (b == "hypothèses") setdiff(champs, "nombre_lignes_exclues")
                                                      else if (b == "calculé") rev(champs) else champs,
                                  BLOCS_FICHE, names(BLOCS_FICHE)), list(en_plus = "plan"))),
       c("bloc hypothèses : document", "bloc calculé : document", "bloc(s) dans le document")),
  list("ordre des blocs de lecture (hypothèses avant calculé)", fiche_temoin(blocs = BLOCS_FICHE[c(2L, 1L, 3L)]),
       "ordre des blocs du document : hypothèses, calculé, rejeu ; ordre du package : calculé, hypothèses, rejeu")
)
verifier("concordance fiche : témoin exact -> code 0 (constantes, champs, blocs)",
         { d <- latex_temoin(fiche_temoin()); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide))) })
for (cas in ecarts_fiche) {
  d <- latex_temoin(cas[[2L]])
  verifier(sprintf("concordance fiche : %s -> échec", cas[[1L]]),
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), cas[[3L]]))
  unlink(d, recursive = TRUE)
}
# Liste d'attente (type fiche) : écart déclaré -> échec attendu ; document juste
# et ligne encore là -> succès inattendu ; nom hors de la liste -> échec.
d_ecart <- latex_temoin(fiche_temoin(version = V_FICHE - 1L)); d_juste <- latex_temoin(fiche_temoin())
attente_fiche_v <- attente_temoin("fiche,VERSION_FICHE,#70,document en retard")
verifier("concordance fiche : écart déclaré en attente (type fiche) -> code 0",
         passe(concordance("--strict", "--latex", shQuote(d_ecart), "--attente", shQuote(attente_fiche_v))))
verifier("concordance fiche : document juste et ligne encore en attente -> succès inattendu, échec",
         echoue(concordance("--strict", "--latex", shQuote(d_juste), "--attente", shQuote(attente_fiche_v)),
                "succès inattendu"))
verifier("concordance fiche : ligne d'attente de type fiche à nom inconnu -> échec",
         echoue(concordance("--strict", "--latex", shQuote(d_juste), "--attente",
                            shQuote(attente_temoin("fiche,VERSION_INCONNUE,#70,x"))), "hors de : VERSION_FICHE"))
unlink(c(d_ecart, d_juste, attente_fiche_v, attente_vide), recursive = TRUE)

# --- concordance : aucun nom coupé par \allowbreak entre deux \code{} (#84) --
#
# Contrôle 6 : deux motifs interdits, \code{}\allowbreak\code{...( et
# \code{...(...}\allowbreak (parenthèse ouverte non fermée). Témoins sur le
# document minimal du bloc #70 (état juste) auquel on ajoute des lignes : les
# formes interdites sont groupées (même ligne, coupure de ligne après
# \allowbreak, espace après \allowbreak, \allowbreak{}, nom coupé dans ses
# arguments, `%` de fin de ligne), de même que les emplois légitimes de
# \allowbreak, qui doivent passer (dont un \allowbreak séparateur entre deux
# citations).
attente_vide <- attente_temoin(character(0))
coupes_interdites <- c(
  "Nom coupé~: \\code{kaplan\\_meier\\_}\\allowbreak\\code{ensemble()}.",
  "Coupure de ligne~: \\code{tests/}\\allowbreak",
  "\\code{fichier(x, y)}.",
  "Espace~: \\code{tablexp::}\\allowbreak \\code{construire\\_table()}.",
  "Accolades~: \\code{lire\\_}\\allowbreak{}\\code{plan()}.",
  "Arguments~: \\code{construire\\_table(}\\allowbreak\\code{donnees)}.",
  "Pour-cent~: \\code{lire\\_}%",
  "\\allowbreak\\code{plan()}.")
allowbreak_licites <- c(
  # chemins et noms sans parenthèse (usage du document), parenthèse avant ou
  # après le \code{}, \allowbreak séparateur (virgule ou texte avant, {} suivi
  # d'un blanc)
  "Chemin~: \\code{etapes/}\\allowbreak\\code{donnees/}\\allowbreak\\code{exclusions} (\\code{c(MOTIFS\\_LIGNES,} \\code{MOTIFS\\_TETE)}).",
  "Voir (\\code{docs/}\\allowbreak\\code{feuille-de-route.md}, §~2) et \\code{construire\\_table()}.",
  "Nom~: \\code{kaplan\\_meier\\_}\\allowbreak\\code{ensemble\\_a\\_risque\\_vide}~; \\code{set.seed()}.",
  "Séparateurs~: \\code{construire\\_table()}, \\allowbreak \\code{set.seed()}~; \\code{stats::sd()}~: \\allowbreak \\code{tools::md5sum()}",
  "et \\code{construire\\_table()}\\allowbreak{} \\code{set.seed()}.",
  "% \\code{commentaire\\_}\\allowbreak\\code{retire()} : ligne commentée")
verifier("concordance \\allowbreak : témoin exact (usages licites de \\allowbreak) -> code 0",
         { d <- latex_temoin(fiche_temoin(phrase = allowbreak_licites)); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide))) })
verifier("concordance \\allowbreak : six noms coupés (même ligne, fin de ligne, espace, {}, arguments, après `%`) -> échec",
         { d <- latex_temoin(fiche_temoin(phrase = coupes_interdites)); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                       c("aucun nom de fonction coupé par \\allowbreak entre deux \\code{}",
                         "6 occurrence(s)", "« \\code{kaplan\\_meier\\_}\\allowbreak\\code{ensemble( »",
                         "« \\code{tests/}\\allowbreak \\code{fichier( »",
                         "« \\code{tablexp::}\\allowbreak \\code{construire\\_table( »",
                         "« \\code{lire\\_}\\allowbreak{}\\code{plan( »",
                         "« \\code{construire\\_table(}\\allowbreak »",
                         "« \\code{lire\\_} \\allowbreak\\code{plan( »")) })
unlink(attente_vide)

# --- concordance : citations « mot pour mot » (contrôle 7 ; #130) -----------------
#
# Témoins sur le document minimal du bloc #70 (état juste) auquel on ajoute des
# marqueurs `% citation : CONSTANTE["libellé"]` suivis de la citation « »,
# construite ici, indépendamment du script, par l'inverse de la règle de
# normalisation (% -> \%, _ -> \_, espaces et retours à la ligne), sur les
# valeurs de CONVENTIONS_TEXTE et de MENTIONS_RAPPORT. Une valeur dont l'écriture
# LaTeX n'est pas l'inverse de la règle fermée (barre oblique inverse, accolade,
# ~, #, $, &, ^, « ou » qui borneraient la citation, blancs de bord ou doubles)
# ne se cite pas : elle est écartée du témoin, et l'écart est compté ci-dessous. Les témoins opèrent sur une copie
# temporaire, jamais sur docs/latex/.
attente_vide <- attente_temoin(character(0))
CITABLES <- list(CONVENTIONS_TEXTE = NS_TABLEXP[["CONVENTIONS_TEXTE"]], MENTIONS_RAPPORT = NS_TABLEXP[["MENTIONS_RAPPORT"]])
citable <- function(v) !grepl("[\\\\~{}#$&^\u00ab\u00bb]|[[:space:]]{2}|^[[:space:]]|[[:space:]]$", v)
libelles_citables <- lapply(CITABLES, function(v) names(v)[vapply(v, citable, logical(1L)) & !grepl("[^a-z0-9_]", names(v))])
latex_citation <- function(v) {
  l <- strwrap(gsub("_", "\\_", gsub("%", "\\%", v, fixed = TRUE), fixed = TRUE), width = 70)
  l[1L] <- paste0("«~", l[1L]); l[length(l)] <- paste0(l[length(l)], "~»")
  l
}
marqueur <- function(constante, libelle) sprintf("%% citation : %s[\"%s\"]", constante, libelle)
bloc_citation <- function(constante, libelle, valeur = CITABLES[[constante]][[libelle]])
  c("", marqueur(constante, libelle), latex_citation(valeur))
blocs_justes <- unlist(lapply(names(CITABLES), function(k)
  unlist(lapply(libelles_citables[[k]], function(l) bloc_citation(k, l)))), use.names = FALSE)
# Phrases « mot pour mot » marquées : citation d'une constante, exemptions (dont
# l'expression coupée par un passage à la ligne).
phrases_marquees <- c("", "Le moteur écrit, mot pour mot~:", marqueur("CONVENTIONS_TEXTE", "dates"),
                      latex_citation(CITABLES$CONVENTIONS_TEXTE[["dates"]]),
                      "", "Un test relit la mention mot pour mot,", "% citation : aucune (témoin : test, aucune constante citée)",
                      "puis la mention dite mot", "pour mot~;", "% citation : aucune (témoin : expression coupée par un retour à la ligne)",
                      "", "Un autre test relit mot\\ pour\\ mot,", "% citation : aucune (témoin : espaces de contrôle)",
                      # pas des expressions : mots non bornés
                      "", "Le calcul est motivé : mot pour motiver, mot pour moteur, automot pour mots.")
lignes_justes <- fiche_temoin(phrase = c(blocs_justes, phrases_marquees))
# Écrit en octets (writeLines(useBytes = TRUE)) : sous la locale C, cat() d'une
# chaîne marquée UTF-8 écrit « <U+00EE> ».
writeLines(enc2utf8(sprintf("Temoin des citations : %d libelle(s) citable(s) sur %d (CONVENTIONS_TEXTE : %s non citables ; MENTIONS_RAPPORT : %d non citables)",
                            sum(lengths(libelles_citables)), sum(lengths(CITABLES)),
                            paste(setdiff(names(CITABLES$CONVENTIONS_TEXTE), libelles_citables$CONVENTIONS_TEXTE), collapse = ", "),
                            length(CITABLES$MENTIONS_RAPPORT) - length(libelles_citables$MENTIONS_RAPPORT))),
           useBytes = TRUE)
verifier("concordance citations : témoin exact (tous les libellés citables, exemptions) -> code 0",
         { d <- latex_temoin(lignes_justes); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide))) })
verifier("concordance citations : le témoin cite doubles (valeur avec %) et au moins une valeur à souligné",
         all(c("doubles", "dates") %in% libelles_citables$CONVENTIONS_TEXTE) &&
           any(grepl("_", CITABLES$MENTIONS_RAPPORT[libelles_citables$MENTIONS_RAPPORT], fixed = TRUE)) &&
           any(grepl("\\%", lignes_justes, fixed = TRUE)) && any(grepl("\\_", lignes_justes, fixed = TRUE)))
# Critère 3 : un caractère altéré dans la copie de la citation de doubles ; le
# message donne le libellé, la ligne du marqueur et la première position d'écart
# (point de code du texte normalisé, de 1).
doubles <- CITABLES$CONVENTIONS_TEXTE[["doubles"]]
pos_altere <- regexpr("17 chiffres", doubles, fixed = TRUE)[[1L]] + 1L
lignes_altere <- fiche_temoin(phrase = c(bloc_citation("CONVENTIONS_TEXTE", "doubles",
                                                       sub("17 chiffres", "18 chiffres", doubles, fixed = TRUE)),
                                         bloc_citation("MENTIONS_RAPPORT", "titre_document")))
ligne_marqueur <- which(lignes_altere == marqueur("CONVENTIONS_TEXTE", "doubles"))
verifier("concordance citations : un caractère altéré (17 -> 18) -> échec, libellé, ligne et position d'écart",
         { d <- latex_temoin(lignes_altere); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                       c(sprintf("citation CONVENTIONS_TEXTE[\"doubles\"] (temoin.tex ligne %d) égale à la valeur de la constante",
                                 ligne_marqueur),
                         sprintf("première différence à la position %d du texte normalisé", pos_altere),
                         "document « lu fait foi ; 18 chiffres", "constante « lu fait foi ; 17 chiffres")) })
# Libellé inexistant, constante hors de la liste, marqueur illisible, citation
# absente (paragraphe sans « »), citation tronquée du dernier caractère (position
# n + 1), un marqueur juste en plus : chaque écart a son message.
tronquee <- substr(CITABLES$CONVENTIONS_TEXTE[["dates"]], 1L, nchar(CITABLES$CONVENTIONS_TEXTE[["dates"]]) - 1L)
lignes_ecarts <- fiche_temoin(phrase = c(
  bloc_citation("CONVENTIONS_TEXTE", "libelle_inexistant", "texte quelconque"),
  bloc_citation("CONSTANTES_INCONNUES", "doubles", "texte quelconque"),
  "", "% citation : CONVENTIONS_TEXTE[doubles]", "«~texte~»",
  "", marqueur("MENTIONS_RAPPORT", "titre_document"), "Aucune citation entre guillemets dans ce paragraphe.",
  "", "% citation : aucune ()", "",
  bloc_citation("CONVENTIONS_TEXTE", "dates", tronquee),
  bloc_citation("MENTIONS_RAPPORT", "titre_document")))
verifier("concordance citations : libellé inexistant, constante inconnue, marqueur illisible, citation absente, citation tronquée -> échec",
         { d <- latex_temoin(lignes_ecarts); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                       c("libellé « libelle_inexistant » inexistant dans CONVENTIONS_TEXTE",
                         "constante CONSTANTES_INCONNUES non citable (admises : CONVENTIONS_TEXTE, MENTIONS_RAPPORT)",
                         "marqueur illisible : temoin.tex ligne", "aucune citation « » entre le marqueur et la fin de son paragraphe",
                         sprintf("première différence à la position %d du texte normalisé", nchar(tronquee) + 1L),
                         "citation MENTIONS_RAPPORT[\"titre_document\"] (temoin.tex ligne")) })
# Critère 4 : une phrase « mot pour mot » sans marqueur sur la ligne suivante
# (marqueur deux lignes plus loin, ou absent) fait échouer la batterie ; déclarée
# en attente (type citation), elle est un échec attendu, et un document juste
# avec la ligne encore là un succès inattendu.
phrase_longue <- "Éléphants énormes écrivent à l'éditeur une très longue phrase accentuée, mot pour mot."
lignes_sans_marqueur <- fiche_temoin(phrase = c("", "Le moteur écrit la mention mot pour mot.", "",
                                                "Autre phrase, dite MOT POUR MOT,", "et sa suite.", marqueur("CONVENTIONS_TEXTE", "dates"),
                                                latex_citation(CITABLES$CONVENTIONS_TEXTE[["dates"]]),
                                                "", "Séparateur de contrôle, mot\\ pour\\ mot", "% commentaire", "", phrase_longue))
debut_longue <- intToUtf8(utf8ToInt(phrase_longue)[1:60])
attente_citation <- attente_temoin("citation,marqueurs,#130,documentation en retard")
verifier("concordance citations : deux phrases « mot pour mot » sans marqueur sur la ligne suivante -> échec",
         { d <- latex_temoin(lignes_sans_marqueur); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                       c("toute expression « mot pour mot » est suivie d'un marqueur de citation",
                         "4 expression(s) sans marqueur sur la ligne suivante",
                         "Le moteur écrit la mention mot pour mot.", "Autre phrase, dite MOT POUR MOT,",
                         "Séparateur de contrôle, mot\\ pour\\ mot",
                         # tronquée à 60 points de code, sans couper un caractère
                         sprintf("« %s »", debut_longue))) })
# m1 : même témoin sous la locale C
verifier("concordance citations : phrases sans marqueur sous LC_ALL=C -> même verdict, troncature par points de code",
         { d <- latex_temoin(lignes_sans_marqueur); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                                        env = "LC_ALL=C"),
                       c("4 expression(s) sans marqueur sur la ligne suivante", sprintf("« %s »", debut_longue))) })
verifier("concordance citations : phrases sans marqueur déclarées en attente (type citation) -> code 0",
         { d <- latex_temoin(lignes_sans_marqueur); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_citation))) })
verifier("concordance citations : document juste et ligne encore en attente -> succès inattendu, échec",
         { d <- latex_temoin(lignes_justes); on.exit(unlink(d, recursive = TRUE))
           echoue(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_citation)), "succès inattendu") })
verifier("concordance citations : ligne d'attente de type citation à nom inconnu -> échec",
         { d <- latex_temoin(lignes_justes); on.exit(unlink(d, recursive = TRUE))
           echoue(concordance("--strict", "--latex", shQuote(d), "--attente",
                              shQuote(attente_temoin("citation,inconnu,#130,x"))), "hors de : marqueurs") })
# Marqueurs mal formés : variantes de casse, de nombre de `%` et de nombre du mot,
# chacune lue comme marqueur et déclarée illisible (une ligne de commentaire qui
# ressemble à un marqueur n'est jamais ignorée en silence) ; le marqueur exact du
# même document reste lu.
variantes <- c("% Citation : CONVENTIONS_TEXTE[\"dates\"]", "%% citation : CONVENTIONS_TEXTE[\"dates\"]",
               "% citations : CONVENTIONS_TEXTE[\"dates\"]", "% CITATION: aucune (motif)")
lignes_variantes <- fiche_temoin(phrase = c(unlist(lapply(variantes, function(v) c("", v))),
                                            bloc_citation("CONVENTIONS_TEXTE", "dates")))
verifier("concordance citations : `% Citation :`, `%% citation :`, `% citations :`, `% CITATION:` -> marqueurs illisibles, échec",
         { d <- latex_temoin(lignes_variantes); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                       c(sprintf("marqueur illisible : %s",
                                 paste(sprintf("temoin.tex ligne %d", match(variantes, lignes_variantes)), collapse = " ; ")),
                         "Marqueurs de citation : 5 ;")) })
unlink(c(attente_vide, attente_citation))

# --- concordance : aucun numéro de ligne vers un fichier du dépôt (contrôle 8 ; #187) ---
#
# Décision D4 (b) du 19/11/2026 : le renvoi se fait par le symbole. Témoins sur le
# document minimal du bloc #70 (état juste) auquel on ajoute des phrases, sur une
# copie temporaire. État juste : renvoi à une source externe (chemin hors du dépôt
# ou \url dans la même phrase, y compris après une phrase qui cite un chemin du
# dépôt), « ligne~N » d'un bilan sans chemin, chemins du dépôt cités sans numéro,
# renvoi en commentaire LaTeX. Écarts : chaque forme lue (« l. », « ll. », `:N`,
# « ligne N de <chemin> »), chaque variante de blanc (`~`, espace, `\ `, `\,`),
# un chemin du dépôt cité par son seul nom, par app/ (dossier pas encore au
# dépôt), un renvoi sur la ligne suivant le chemin, un renvoi sans source nommée
# avant lui dans la phrase, et un renvoi à ligne accentuée (troncature par points
# de code). Reprise de l'audit léger : phrase ouverte par une commande LaTeX
# (frontière de phrase, deux sondes de l'audit), « Ligne~N de », « chemin~:~N »,
# « chemin, ligne~N » ; URL du dépôt (règle d'`actuary`) : ancre #L sur une branche
# et sur un SHA de 40 caractères, « l. N » rattaché à une URL du dépôt ; une URL du
# dépôt sans numéro passe.
attente_vide <- attente_temoin(character(0))
renvois_justes <- c(
  "",
  "Source externe~: \\code{src/main/platform.c} de R (\\url{https://svn.r-project.org/R/tags/R-4-3-3/src/main/platform.c},",
  "l.~3592--3610, relu le 24/10/2026).",
  "",
  "Voir \\code{R/validation.R}. Source~: \\code{src/main/platform.c}, l.~3592 à~3610.",
  "",
  "Les lignes~9 et~13 du bilan, la ligne~15 et les lignes 111 et~112 d'une table.",
  "",
  "Chemins cités sans numéro~: \\code{R/validation.R}, \\code{tests/harnais.R}, \\code{app/app.R}.",
  "",
  "URL du dépôt sans numéro~: \\url{https://github.com/Gerard-Garey/outil_tables/blob/main/R/validation.R}.",
  "% \\code{R/validation.R}, l.~118 (renvoi en commentaire LaTeX, non lu)")
renvois_refuses <- c(
  "",
  "Un~: \\code{R/validation.R}, l.~118.",
  "Deux~: (\\code{tests/reference/outils\\_reference.R},",
  "constantes l.~350 à~352, défauts l. 372 et~373).",
  "Trois~: \\code{harnais.R}, ll.\\,3 à~5.",
  "Quatre~: \\code{app/app.R}, l.\\ 7.",
  "Cinq~: \\code{R/validation.R:118}.",
  "Six~: \\code{R/validation.R}:~118.",
  "Sept~: ligne~118 de \\code{R/validation.R}.",
  "Huit~: lignes~118 à~120 du fichier \\code{R/validation.R}.",
  "Neuf~: voir l.~42.",
  "",
  "Voir \\code{R/validation.R}. \\code{set.seed()} est décrite par \\url{https://x.org/c.pdf}. \\code{sum()} l.~9.",
  "",
  "\\url{https://x.org/d.pdf}. \\code{N\\_MAX} vaut 3 (l.~118).",
  "",
  "Ligne~118 de \\code{R/validation.R}.",
  "Dix~: \\code{R/validation.R}~:~118.",
  "Onze~: \\code{R/validation.R}, ligne~118.",
  "Douze~: \\url{https://github.com/Gerard-Garey/outil_tables/blob/main/R/validation.R#L118-L120}.",
  "Treize~: \\href{https://GitHub.com/gerard-garey/Outil_Tables/blob/0123456789abcdef0123456789abcdef01234567/R/validation.R\\#L118}{ici}.",
  "Quatorze~: \\url{https://raw.githubusercontent.com/Gerard-Garey/outil_tables/main/R/validation.R}, l.~118.",
  "",
  "Éléphants énormes écrivent, \\code{R/validation.R}, l.~118 puis une très longue suite accentuée : éléphants énormes écrivent à l'éditeur.")
lignes_renvois_justes <- fiche_temoin(phrase = renvois_justes)
lignes_renvois_refuses <- fiche_temoin(phrase = renvois_refuses)
ligne_de <- function(x) match(x, lignes_renvois_refuses)
suite_accentuee <- "l.~118 puis une très longue suite accentuée : éléphants énormes écrivent à l'éditeur."
debut_accentue <- intToUtf8(utf8ToInt(suite_accentuee)[1:60])
motifs_refuses <- c(
  "aucun renvoi par numéro de ligne vers un fichier du dépôt",
  "19 renvoi(s) par numéro de ligne vers un fichier du dépôt ou sans source nommée",
  sprintf("temoin.tex ligne %d « l.~118. » vers R/validation.R", ligne_de("Un~: \\code{R/validation.R}, l.~118.")),
  sprintf("temoin.tex ligne %d « l.~350 à~352, défauts l. 372 et~373). » vers tests/reference/outils_reference.R",
          ligne_de("constantes l.~350 à~352, défauts l. 372 et~373).")),
  sprintf("temoin.tex ligne %d « l. 372 et~373). » vers tests/reference/outils_reference.R",
          ligne_de("constantes l.~350 à~352, défauts l. 372 et~373).")),
  sprintf("temoin.tex ligne %d « ll.\\,3 à~5. » vers harnais.R", ligne_de("Trois~: \\code{harnais.R}, ll.\\,3 à~5.")),
  sprintf("temoin.tex ligne %d « l.\\ 7. » vers app/app.R", ligne_de("Quatre~: \\code{app/app.R}, l.\\ 7.")),
  sprintf("temoin.tex ligne %d « R/validation.R:118}. » vers R/validation.R", ligne_de("Cinq~: \\code{R/validation.R:118}.")),
  sprintf("temoin.tex ligne %d « R/validation.R}:~118. » vers R/validation.R", ligne_de("Six~: \\code{R/validation.R}:~118.")),
  sprintf("temoin.tex ligne %d « R/validation.R}. » vers R/validation.R", ligne_de("Sept~: ligne~118 de \\code{R/validation.R}.")),
  sprintf("temoin.tex ligne %d « R/validation.R}. » vers R/validation.R", ligne_de("Huit~: lignes~118 à~120 du fichier \\code{R/validation.R}.")),
  sprintf("temoin.tex ligne %d « l.~42. » : aucune source nommée avant le renvoi dans la phrase", ligne_de("Neuf~: voir l.~42.")),
  sprintf("temoin.tex ligne %d « l.~9. » : aucune source nommée avant le renvoi dans la phrase",
          ligne_de("Voir \\code{R/validation.R}. \\code{set.seed()} est décrite par \\url{https://x.org/c.pdf}. \\code{sum()} l.~9.")),
  sprintf("temoin.tex ligne %d « l.~118). » : aucune source nommée avant le renvoi dans la phrase",
          ligne_de("\\url{https://x.org/d.pdf}. \\code{N\\_MAX} vaut 3 (l.~118).")),
  sprintf("temoin.tex ligne %d « R/validation.R}. » vers R/validation.R", ligne_de("Ligne~118 de \\code{R/validation.R}.")),
  sprintf("temoin.tex ligne %d « R/validation.R}~:~118. » vers R/validation.R", ligne_de("Dix~: \\code{R/validation.R}~:~118.")),
  sprintf("temoin.tex ligne %d « R/validation.R}, ligne~118. » vers R/validation.R", ligne_de("Onze~: \\code{R/validation.R}, ligne~118.")),
  sprintf("temoin.tex ligne %d « \\url{https://github.com/Gerard-Garey/outil_tables/blob/main/ » vers https://github.com/Gerard-Garey/outil_tables/blob/main/R/validation.R#L118-L120",
          ligne_de("Douze~: \\url{https://github.com/Gerard-Garey/outil_tables/blob/main/R/validation.R#L118-L120}.")),
  sprintf("temoin.tex ligne %d « \\href{https://GitHub.com/gerard-garey/Outil_Tables/blob/0123 » vers https://GitHub.com/gerard-garey/Outil_Tables/blob/0123456789abcdef0123456789abcdef01234567/R/validation.R#L118",
          ligne_de("Treize~: \\href{https://GitHub.com/gerard-garey/Outil_Tables/blob/0123456789abcdef0123456789abcdef01234567/R/validation.R\\#L118}{ici}.")),
  sprintf("temoin.tex ligne %d « l.~118. » vers https://raw.githubusercontent.com/Gerard-Garey/outil_tables/main/R/validation.R",
          ligne_de("Quatorze~: \\url{https://raw.githubusercontent.com/Gerard-Garey/outil_tables/main/R/validation.R}, l.~118.")),
  sprintf("« %s » vers R/validation.R", debut_accentue))
verifier("concordance renvois : témoin exact (source externe, lignes de bilan, chemins et URL du dépôt sans numéro, commentaire) -> code 0",
         { d <- latex_temoin(lignes_renvois_justes); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide))) })
verifier("concordance renvois : dix-neuf renvois (l., ll., :N, ~:~N, , ligne N, (L)ligne N de, blancs, nom seul, app/, sans source avant, phrase ouverte par une commande, URL du dépôt) -> échec, un message par renvoi",
         { d <- latex_temoin(lignes_renvois_refuses); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), motifs_refuses) })
verifier("concordance renvois : mêmes renvois sous LC_ALL=C -> même verdict, troncature par points de code",
         { d <- latex_temoin(lignes_renvois_refuses); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                                        env = "LC_ALL=C"), motifs_refuses) })
verifier("concordance renvois : témoin exact sous LC_ALL=C -> code 0",
         { d <- latex_temoin(lignes_renvois_justes); on.exit(unlink(d, recursive = TRUE))
           passe(executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                                  env = "LC_ALL=C")) })
attente_renvoi <- attente_temoin("renvoi,lignes,#187,documentation en retard")
verifier("concordance renvois : renvois déclarés en attente (type renvoi) -> code 0",
         { d <- latex_temoin(lignes_renvois_refuses); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_renvoi))) })
verifier("concordance renvois : document juste et ligne encore en attente -> succès inattendu, échec",
         { d <- latex_temoin(lignes_renvois_justes); on.exit(unlink(d, recursive = TRUE))
           echoue(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_renvoi)), "succès inattendu") })
verifier("concordance renvois : ligne d'attente de type renvoi à nom inconnu -> échec",
         { d <- latex_temoin(lignes_renvois_justes); on.exit(unlink(d, recursive = TRUE))
           echoue(concordance("--strict", "--latex", shQuote(d), "--attente",
                              shQuote(attente_temoin("renvoi,inconnu,#187,x"))), "hors de : lignes") })
unlink(c(attente_vide, attente_renvoi))

# --- commits d'une empreinte du code (ADR 0011, annotation du 27/10/2026, (e) ; #89) ---
# Mode « arbre » et refus : sans git, aussi dans le job « Tests (R 4.3.3) ». Le
# parcours de l'historique exige git, absent du conteneur de ce job, et un clone
# complet : il est testé plus bas sur des dépôts synthétiques (seulement si git
# est présent), et `Rscript tests/controles/commits_empreinte_code.R historique
# <empreinte>` ou `references` sur le dépôt réel se lance hors CI.
# Nature des attendus : égalité exacte à l'empreinte installée (EMPREINTE_CODE)
# et au recalcul en R d'un témoin ; codes de sortie et motifs du refus.

COMMITS <- "commits_empreinte_code.R"
recalcul_releve <- function(racine) {
  fichiers <- list.files(file.path(racine, "R"))
  fichiers <- fichiers[grepl("[.]R$", fichiers, useBytes = TRUE)]
  # Tri par l'hexadécimal des octets, indépendant du moteur (#131).
  hex <- vapply(fichiers, function(n) paste(sprintf("%02x", as.integer(charToRaw(n))), collapse = ""), "")
  fichiers <- fichiers[order(hex, method = "radix")]
  md5 <- unname(tools::md5sum(file.path(racine, "R", fichiers)))
  t <- tempfile(); on.exit(unlink(t))
  writeBin(charToRaw(paste0(md5, "  R/", fichiers, "\n", collapse = "")), t)
  unname(tools::md5sum(t))
}
verifier("commits_empreinte_code arbre : l'empreinte des R/*.R du dépôt est EMPREINTE_CODE (recalcul indépendant, sans tablexp)", {
  r <- controle(COMMITS, "arbre", "--racine", shQuote(RACINE))
  r$statut == 0L && identical(r$sortie, tablexp:::EMPREINTE_CODE)
})
verifier("commits_empreinte_code arbre : sans --racine, la racine du dépôt (même empreinte)", {
  r <- controle(COMMITS, "arbre")
  r$statut == 0L && identical(r$sortie, tablexp:::EMPREINTE_CODE)
})
verifier("commits_empreinte_code arbre : racine témoin (fichiers .r et cachés ignorés, dossier hors R/) = empreinte_sources() et recalcul en R", {
  d <- tempfile("racine_commits_"); dir.create(file.path(d, "R"), recursive = TRUE); on.exit(unlink(d, recursive = TRUE))
  writeLines(c("Package: tablexp", "Version: 1"), file.path(d, "DESCRIPTION"))
  writeLines("x <- 1", file.path(d, "R", "rapport.R")); writeLines("y <- 2", file.path(d, "R", "a.R"))
  writeLines("z <- 3", file.path(d, "R", "b.r")); writeLines("w <- 4", file.path(d, "R", ".c.R"))
  r <- controle(COMMITS, "arbre", "--racine", shQuote(d))
  r$statut == 0L && identical(r$sortie, recalcul_releve(d)) && identical(r$sortie, tablexp:::empreinte_sources(d))
})
# Nom de R/ qui n'est pas de l'UTF-8 valide (#131). Avant : empreinte_arbre()
# (list.files(pattern =)) écartait ce fichier en silence sous une locale UTF-8 ;
# mesuré à 5e4f92d sur ce témoin : deux empreintes différentes sous LC_ALL=C et
# sous C.UTF-8. Attendu : même empreinte sous les deux, égale au relevé construit
# ici en octets (noms posés par octets bruts, tri par l'hexadécimal des octets,
# hachage de chaque contenu par un fichier témoin), non au recalcul en R de
# recalcul_releve() (aligné sur la même règle en octets, tri par l'hexadécimal).
# Aucun nom ASCII ne précède les noms non ASCII dans l'ordre de list.files() : le
# premier nom lu n'est pas ASCII, cas où sort(method = "radix") levait « Character
# encoding must be UTF-8, Latin-1 or bytes » (mesuré sur la première version du
# correctif, 2fbe1b6c). Sautés si le système de fichiers refuse ces noms
# (temoin_131() rend NA).
octets_131 <- function(...) as.raw(c(...))
NOMS_131 <- list(rapport.R = charToRaw("rapport.R"), z.R = charToRaw("z.R"),
                 latin1 = c(charToRaw("caf"), octets_131(0xe9), charToRaw(".R")),
                 seul = c(octets_131(0xe9), charToRaw(".R")),
                 utf8 = c(charToRaw("caf"), octets_131(0xc3, 0xa9), charToRaw(".R")),
                 autre = charToRaw("b.r"))
CONTENUS_131 <- vapply(seq_along(NOMS_131), function(i) sprintf("v%d <- %d\n", i, i), "")
# Pose le témoin dans `d` ; rend l'empreinte attendue, ou NA si les noms sont refusés.
temoin_131 <- function(d) {
  dir.create(file.path(d, "R"), recursive = TRUE)
  writeLines(c("Package: tablexp", "Version: 1"), file.path(d, "DESCRIPTION"))
  for (i in seq_along(NOMS_131))
    suppressWarnings(try(writeBin(charToRaw(CONTENUS_131[i]), file.path(d, "R", rawToChar(NOMS_131[[i]]))), silent = TRUE))
  if (length(list.files(file.path(d, "R"))) != length(NOMS_131)) return(NA_character_)
  md5_contenu <- function(texte) { t <- tempfile(); on.exit(unlink(t)); writeBin(charToRaw(texte), t); unname(tools::md5sum(t)) }
  retenus <- setdiff(seq_along(NOMS_131), match("autre", names(NOMS_131)))   # tout sauf b.r
  hex <- vapply(NOMS_131[retenus], function(n) paste(sprintf("%02x", as.integer(n)), collapse = ""), "")
  ordre <- retenus[order(hex, method = "radix")]
  releve <- unlist(lapply(ordre, function(i) c(charToRaw(paste0(md5_contenu(CONTENUS_131[i]), "  R/")), NOMS_131[[i]], octets_131(10L))))
  md5_contenu(rawToChar(releve))
}
LOCALE_UTF8_131 <- locale_utf8_disponible()
arbre_sous_locale <- function(racine, locale)
  executer_rscript(file.path(CONTROLES, COMMITS), c("arbre", "--racine", shQuote(racine)), env = paste0("LC_ALL=", locale))
verifier("#131 : une locale UTF-8 est disponible pour les témoins (sinon la moitié des témoins ne porte pas)",
         if (nzchar(LOCALE_UTF8_131)) TRUE else "aucune locale de LOCALES_UTF8 acceptée par Sys.setlocale")
d_131 <- tempfile("racine_commits_131_")
ATTENDU_131 <- temoin_131(d_131)
if (!is.na(ATTENDU_131)) {
  verifier("commits_empreinte_code arbre (#131) : nom de R/ non UTF-8, sous LC_ALL=C : empreinte = relevé en octets, égale à empreinte_sources()", {
    r <- arbre_sous_locale(d_131, "C")
    r$statut == 0L && identical(r$sortie, ATTENDU_131) && identical(r$sortie, tablexp:::empreinte_sources(d_131))
  })
  if (nzchar(LOCALE_UTF8_131))
    verifier("commits_empreinte_code arbre (#131) : nom de R/ non UTF-8, sous une locale UTF-8 : même empreinte que sous LC_ALL=C (relevé en octets)", {
      r <- arbre_sous_locale(d_131, LOCALE_UTF8_131)
      r$statut == 0L && identical(r$sortie, ATTENDU_131)
    })
} else cat("  [sauté] commits_empreinte_code arbre (#131) : le système de fichiers refuse un nom de fichier qui n'est pas de l'UTF-8 valide\n")
unlink(d_131, recursive = TRUE)
verifier("commits_empreinte_code arbre : sources introuvables (sans DESCRIPTION, autre paquet, sans R/rapport.R) -> refus code 1, rien de deviné", {
  d <- tempfile("racine_commits_"); dir.create(file.path(d, "R"), recursive = TRUE); on.exit(unlink(d, recursive = TRUE))
  r1 <- controle(COMMITS, "arbre", "--racine", shQuote(d))
  writeLines("Package: autre", file.path(d, "DESCRIPTION")); writeLines("x <- 1", file.path(d, "R", "rapport.R"))
  r2 <- controle(COMMITS, "arbre", "--racine", shQuote(d))
  writeLines("Package: tablexp", file.path(d, "DESCRIPTION")); file.remove(file.path(d, "R", "rapport.R"))
  writeLines("y <- 2", file.path(d, "R", "a.R"))
  r3 <- controle(COMMITS, "arbre", "--racine", shQuote(d))
  all(vapply(list(r1, r2, r3), function(r) r$statut == 1L && grepl("sources introuvables", r$sortie[1L], fixed = TRUE), NA))
})
for (cas in list(
  list(args = character(0), motif = "mode attendu"),
  list(args = "inconnu", motif = "mode attendu"),
  list(args = "historique", motif = "32 caractères hexadécimaux minuscules"),
  list(args = c("historique", "369798534cf73b02f9aa20f1bc72e2b"), motif = "32 caractères hexadécimaux minuscules"),
  list(args = c("historique", "369798534cf73b02f9aa20f1bc72e2baa"), motif = "32 caractères hexadécimaux minuscules"),
  list(args = c("historique", "369798534CF73B02F9AA20F1BC72E2BA"), motif = "32 caractères hexadécimaux minuscules"),
  list(args = c("historique", "369798534cf73b02f9aa20f1bc72e2bg"), motif = "32 caractères hexadécimaux minuscules"),
  list(args = c("arbre", "x"), motif = "ne prend pas d'argument"),
  list(args = c("references", "x"), motif = "ne prend pas d'argument"))) {
  # Racine : dossier vide hors dépôt ; le refus de l'argument précède tout appel à git.
  d <- tempfile("racine_commits_"); dir.create(d)
  verifier(sprintf("commits_empreinte_code : refus code 1 avant tout appel à git (%s)", paste(c(cas$args, "-"), collapse = " ")),
           { r <- controle(COMMITS, shQuote(cas$args), "--racine", shQuote(d))
             r$statut == 1L && length(r$sortie) == 1L && startsWith(r$sortie, "REFUS : ") && grepl(cas$motif, r$sortie, fixed = TRUE, useBytes = TRUE) })
  unlink(d, recursive = TRUE)
}
verifier("commits_empreinte_code historique : empreinte bien formée sur une racine hors d'un dépôt (ou sans git) -> refus nommé, code 1", {
  d <- tempfile("racine_commits_"); dir.create(d); on.exit(unlink(d, recursive = TRUE))
  r <- controle(COMMITS, "historique", "369798534cf73b02f9aa20f1bc72e2ba", "--racine", shQuote(d))
  r$statut == 1L && startsWith(r$sortie[1L], "REFUS : ") &&
    grepl(if (nzchar(Sys.which("git"))) "racine hors d'un dépôt git" else "git absent", r$sortie[1L], fixed = TRUE, useBytes = TRUE)
})

# Parcours de l'historique sur dépôts synthétiques (#89). Dépôts dans
# tempfile(), toujours désignés par --racine, jamais le dépôt réel ; git appelé
# avec une identité, sans signature ni conversion de fins de ligne ; GIT_DIR,
# GIT_WORK_TREE et GIT_INDEX_FILE neutralisés pour chaque appel. Sans git
# (conteneur du job « Tests (R 4.3.3) » : ces assertions n'y tournent pas) :
# « [sauté] » affiché, aucune assertion enregistrée. Attendus : égalités
# exactes des SHA, de leur ordre et des codes de sortie ; empreintes attendues
# par le recalcul en R du relevé (recalcul_releve), non par le script.
if (nzchar(Sys.which("git"))) {
  sans_env_git <- function(f) function(...) {
    v <- Sys.getenv(c("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE"), unset = NA)
    Sys.unsetenv(names(v))
    on.exit(for (n in names(v)) if (!is.na(v[[n]])) do.call(Sys.setenv, stats::setNames(list(v[[n]]), n)))
    f(...)
  }
  git_t <- sans_env_git(function(dir, ...) {
    r <- suppressWarnings(system2("git", c("-C", shQuote(dir), "-c", "user.name=Test",
                                           "-c", "user.email=test@example.invalid", "-c", "commit.gpgsign=false",
                                           "-c", "core.autocrlf=false", "-c", "init.defaultBranch=main", c(...)),
                                  stdout = TRUE, stderr = TRUE))
    if (!is.null(attr(r, "status"))) stop("git a échoué : ", paste(c(...), collapse = " "), " | ", paste(r, collapse = " "))
    as.character(r)
  })
  controle_t <- sans_env_git(controle)
  ecrire_octets <- function(dir, rel, texte) {
    f <- file.path(dir, rel); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    writeBin(charToRaw(texte), f)
  }
  # Un commit : fichiers écrits (nom relatif = contenu), fichiers supprimés ; rend le SHA.
  etape <- function(dir, message, ecrits = list(), supprimes = character(0)) {
    for (n in names(ecrits)) ecrire_octets(dir, n, ecrits[[n]])
    for (n in supprimes) file.remove(file.path(dir, n))
    git_t(dir, "add", "-A"); git_t(dir, "commit", "-q", "-m", shQuote(message))
    git_t(dir, "rev-parse", "HEAD")
  }
  # Empreinte attendue d'un jeu de fichiers R/ (nom -> contenu), par recalcul en R.
  attendue <- function(fichiers) {
    d <- tempfile("attendue_"); on.exit(unlink(d, recursive = TRUE))
    for (n in names(fichiers)) ecrire_octets(d, file.path("R", n), fichiers[[n]])
    recalcul_releve(d)
  }
  shas_de <- function(r) regmatches(r$sortie, regexpr("^[0-9a-f]{40}", r$sortie))
  historique <- function(empreinte, racine) controle_t(COMMITS, "historique", empreinte, "--racine", shQuote(racine))
  references <- function(racine, ...) {
    d <- file.path(racine, "tests", "reference"); dir.create(d, recursive = TRUE, showWarnings = FALSE)
    on.exit(unlink(d, recursive = TRUE))
    lots <- list(...)
    for (i in seq_along(lots))
      writeLines(c(sprintf("# fiche$empreintes/code : %s", lots[[i]][1L]), sprintf("# commit : %s", lots[[i]][2L]), "colonne", "1"),
                 file.path(d, sprintf("T%d.tsv", i)))
    controle_t(COMMITS, "references", "--racine", shQuote(racine))
  }
  DESC <- "Package: tablexp\nVersion: 1\n"
  A1 <- list(rapport.R = "x <- 1\n", a.R = "a <- 1\n")
  A2 <- list(rapport.R = "x <- 1\n", a.R = "a <- 2\n")
  A3 <- list(rapport.R = "x <- 1\n", a.R = "a <- 3\n")
  court <- function(sha) substr(sha, 1L, 7L)

  depot <- tempfile("depot_commits_"); dir.create(depot)
  git_t(depot, "init", "-q")
  c1 <- etape(depot, "c1 empreinte E1", list(DESCRIPTION = DESC, `R/rapport.R` = A1$rapport.R, `R/a.R` = A1$a.R))
  c2 <- etape(depot, "c2 empreinte E2", list(`R/a.R` = A2$a.R))
  c3 <- etape(depot, "c3 hors R/, classe de c2", list(`LISEZMOI` = "texte\n"))
  c4 <- etape(depot, "c4 retour du texte de c1 : classe reformee", list(`R/a.R` = A1$a.R))
  c5 <- etape(depot, "c5 autre paquet, R/ de E1", list(DESCRIPTION = "Package: autre\n"))
  c6 <- etape(depot, "c6 tablexp sans R/rapport.R", list(DESCRIPTION = DESC), "R/rapport.R")
  c7 <- etape(depot, "c7 empreinte E3", list(`R/rapport.R` = A3$rapport.R, `R/a.R` = A3$a.R))
  E1 <- attendue(A1); E2 <- attendue(A2); E3 <- attendue(A3)
  E6 <- attendue(list(a.R = A1$a.R))   # empreinte que c6 aurait avec la formule sans la garde

  verifier("commits_empreinte_code historique (dépôt synthétique) : classe E1 = c1 puis c4 (du plus ancien au plus récent), ni c5 (autre paquet) ni c6 (sans R/rapport.R) -> code 0", {
    r <- historique(E1, depot)
    r$statut == 0L && identical(shas_de(r), c(c1, c4))
  })
  verifier("commits_empreinte_code historique (dépôt synthétique) : classe E2 = c2 puis c3 (commit hors R/ dans la classe de son parent) -> code 0", {
    r <- historique(E2, depot)
    r$statut == 0L && identical(shas_de(r), c(c2, c3))
  })
  verifier("commits_empreinte_code historique (dépôt synthétique) : E3 = c7 seul ; l'en-tête compte les commits trouvés sur les commits lus", {
    r <- historique(E3, depot)
    r$statut == 0L && identical(shas_de(r), c7) && grepl("1 commit(s) sur 7 lus", r$sortie[1L], fixed = TRUE)
  })
  verifier("commits_empreinte_code historique (dépôt synthétique) : l'empreinte que c6 aurait sans la garde n'est celle d'aucun commit -> code 2 (historique complet)", {
    r <- historique(E6, depot)
    r$statut == 2L && grepl("aucun commit", r$sortie[1L], fixed = TRUE)
  })
  verifier("commits_empreinte_code historique (dépôt synthétique) : empreinte absente d'un historique complet -> code 2", {
    historique(strrep("0", 32L), depot)$statut == 2L
  })
  verifier("commits_empreinte_code references (dépôt synthétique) : commit dans la classe de l'empreinte -> code 0 ; écart -> code 2 (commit d'une autre classe, commit absent) ; l'écart l'emporte sur le reste", {
    ok <- references(depot, c(E1, court(c4)))
    ec1 <- references(depot, c(E1, court(c2)))
    ec2 <- references(depot, c(E1, "abcdef0"))
    ok$statut == 0L && startsWith(ok$sortie[1L], "OK ") && ec1$statut == 2L && grepl("ECART", ec1$sortie[1L], fixed = TRUE) &&
      ec2$statut == 2L && grepl("absent de l'historique", ec2$sortie[1L], fixed = TRUE)
  })

  clone <- tempfile("clone_commits_")
  git_t(depot, "clone", "-q", "--depth", "1", shQuote(paste0("file://", normalizePath(depot, winslash = "/"))), shQuote(clone))
  verifier("commits_empreinte_code historique (clone --depth 1) : empreinte d'un commit tronqué -> code 3 (non déterminable), jamais 2", {
    r <- historique(E1, clone)
    r$statut == 3L && grepl("NON DÉTERMINABLE", r$sortie[1L], fixed = TRUE, useBytes = TRUE)
  })
  verifier("commits_empreinte_code historique (clone --depth 1) : empreinte du commit présent -> code 0, avec l'avertissement de liste possiblement incomplète", {
    r <- historique(E3, clone)
    r$statut == 0L && identical(shas_de(r), c7) && any(grepl("clone superficiel", r$sortie, fixed = TRUE))
  })
  verifier("commits_empreinte_code references (clone --depth 1) : commit tronqué -> code 3 (non déterminable), jamais l'écart", {
    r <- references(clone, c(E1, court(c1)))
    r$statut == 3L && grepl("NON DÉTERMINABLE ", r$sortie[1L], fixed = TRUE, useBytes = TRUE)
  })

  # Témoin : un blob de R/ identique à DESCRIPTION (même oid). Mesuré avant
  # correction : le mode arbre rend f25008aa..., le mode historique code 2.
  temoin <- tempfile("depot_commits_"); dir.create(temoin)
  git_t(temoin, "init", "-q")
  ct <- etape(temoin, "temoin : R/z.R identique a DESCRIPTION",
              list(DESCRIPTION = "Package: tablexp\n", `R/z.R` = "Package: tablexp\n", `R/rapport.R` = "x <- 1\n"))
  verifier("commits_empreinte_code historique (blob de R/ identique à DESCRIPTION) : le commit est trouvé (empreinte f25008aa..., égale au mode arbre et au recalcul)", {
    et <- attendue(list(z.R = "Package: tablexp\n", rapport.R = "x <- 1\n"))
    ra <- controle_t(COMMITS, "arbre", "--racine", shQuote(temoin))
    r <- historique(et, temoin)
    identical(et, "f25008aa31052c6a55f54e21d021da59") && identical(ra$sortie, et) && r$statut == 0L && identical(shas_de(r), ct)
  })

  # Entrée non ordinaire de R/ : lien symbolique (120000) posé par l'index, sans
  # dépendre du système de fichiers. Le commit n'a pas d'empreinte (NA) : aucun
  # commit trouvé ne vaut pas « non commité » -> code 3, commit nommé.
  lien <- tempfile("depot_commits_"); dir.create(lien)
  git_t(lien, "init", "-q")
  ecrire_octets(lien, "cible", "a.R")
  oid_lien <- git_t(lien, "hash-object", "-w", shQuote(file.path(lien, "cible")))
  file.remove(file.path(lien, "cible"))
  for (n in names(A1)) ecrire_octets(lien, file.path("R", n), A1[[n]])
  ecrire_octets(lien, "DESCRIPTION", DESC)
  git_t(lien, "add", "-A"); git_t(lien, "update-index", "--add", "--cacheinfo", shQuote(paste0("120000,", oid_lien, ",R/b.R")))
  git_t(lien, "commit", "-q", "-m", shQuote("lien symbolique dans R/"))
  cl <- git_t(lien, "rev-parse", "HEAD")
  verifier("commits_empreinte_code historique (lien symbolique dans R/) : aucun commit mais un commit non évaluable -> code 3 nommant ce commit, jamais 2", {
    r <- historique(strrep("0", 32L), lien)
    r$statut == 3L && grepl("NON DÉTERMINABLE", r$sortie[1L], fixed = TRUE, useBytes = TRUE) && grepl(cl, r$sortie[1L], fixed = TRUE)
  })
  verifier("commits_empreinte_code references (lien symbolique dans R/) : commit non évaluable -> code 3 ; un écart par ailleurs l'emporte (code 2)", {
    r3 <- references(lien, c(strrep("0", 32L), court(cl)))
    r2 <- references(lien, c(strrep("0", 32L), court(cl)), c(strrep("0", 32L), "abcdef0"))
    r3$statut == 3L && grepl("NON DÉTERMINABLE", r3$sortie[1L], fixed = TRUE, useBytes = TRUE) && r2$statut == 2L
  })

  # Code remisé (git stash) : le commit « WIP on … » est dans refs/stash, que
  # git rev-list --all lit. Mesuré avant correction : l'empreinte du code remisé
  # était « trouvée » (code 0, 1 commit sur 3 lus) ; attendu : non commité, code 2.
  remise <- tempfile("depot_commits_"); dir.create(remise)
  git_t(remise, "init", "-q")
  cr <- etape(remise, "c1 empreinte E1", list(DESCRIPTION = DESC, `R/rapport.R` = A1$rapport.R, `R/a.R` = A1$a.R))
  ecrire_octets(remise, "R/rapport.R", "x <- 2\n")
  Erem <- attendue(list(rapport.R = "x <- 2\n", a.R = A1$a.R))
  git_t(remise, "stash", "-q")
  verifier("commits_empreinte_code historique (code remisé, git stash) : l'empreinte du code remisé n'est celle d'aucun commit -> code 2 (non commité), pas le commit « WIP on … »", {
    r <- historique(Erem, remise)
    length(git_t(remise, "stash", "list")) == 1L && r$statut == 2L && !any(grepl("WIP", r$sortie, fixed = TRUE))
  })
  verifier("commits_empreinte_code historique (code remisé, git stash) : l'empreinte du commit c1 est trouvée seule, sur 1 commit lu (les commits du remisage ne sont pas lus)", {
    r <- historique(E1, remise)
    r$statut == 0L && identical(shas_de(r), cr) && grepl("1 commit(s) sur 1 lus", r$sortie[1L], fixed = TRUE)
  })

  # Noms de R/ que git cite entre guillemets (", \\, tabulation, saut de ligne) :
  # posés par l'index (--cacheinfo), sans dépendre du système de fichiers.
  # Mesuré avant correction : ces fichiers étaient écartés en silence, le commit
  # n'était pas trouvé (code 2, faux négatif) ; attendu : trouvé, code 0.
  noms_cites <- c(rapport.R = "x <- 1\n", `a"b.R` = "a <- 1\n", `a\\b.R` = "a <- 2\n",
                  `t\tb.R` = "a <- 3\n", `n\nc.R` = "a <- 4\n")
  releve_de <- function(fichiers) {   # relevé attendu sans fichier sur disque
    fichiers <- fichiers[order(names(fichiers), method = "radix")]
    md5 <- vapply(fichiers, function(x) { t <- tempfile(); on.exit(unlink(t)); writeBin(charToRaw(x), t); unname(tools::md5sum(t)) }, "")
    t <- tempfile(); on.exit(unlink(t))
    writeBin(charToRaw(paste0(md5, "  R/", names(fichiers), "\n", collapse = "")), t)
    unname(tools::md5sum(t))
  }
  cites <- tempfile("depot_commits_"); dir.create(cites)
  git_t(cites, "init", "-q")
  # Git for Windows (core.protectNTFS, vrai par défaut) refuse ces noms dans
  # l'index (« Invalid path 'R/a"b.R' ») ; ils n'existent ici que dans l'index
  # et les objets, jamais sur le disque : protection levée pour ce seul dépôt
  # synthétique (la CI sous Linux admettait déjà ces noms).
  git_t(cites, "config", "core.protectNTFS", "false")
  pose <- function(chemin, texte) {
    f <- tempfile(); on.exit(unlink(f)); writeBin(charToRaw(texte), f)
    oid <- git_t(cites, "hash-object", "-w", shQuote(f))
    git_t(cites, "update-index", "--add", "--cacheinfo", shQuote(paste0("100644,", oid, ",", chemin)))
  }
  pose("DESCRIPTION", DESC)
  for (n in names(noms_cites)) pose(paste0("R/", n), noms_cites[[n]])
  git_t(cites, "commit", "-q", "-m", shQuote("noms cites dans R/"))
  cc <- git_t(cites, "rev-parse", "HEAD")
  verifier("commits_empreinte_code historique (noms de R/ cités par git : guillemet, barre oblique inverse, tabulation, saut de ligne) : le commit est trouvé, empreinte du recalcul en R (code 0)", {
    r <- historique(releve_de(noms_cites), cites)
    r$statut == 0L && identical(shas_de(r), cc)
  })
  verifier("commits_empreinte_code historique (noms de R/ cités par git) : sans l'un des fichiers, l'empreinte n'est pas celle du commit -> code 2 (aucun fichier ignoré)", {
    historique(releve_de(noms_cites[-2L]), cites)$statut == 2L
  })
  verifier("commits_empreinte_code references (noms de R/ cités par git) : commit dans la classe de l'empreinte -> code 0", {
    references(cites, c(releve_de(noms_cites), court(cc)))$statut == 0L
  })
  # Nom de R/ non UTF-8 (#131), fichiers sur disque : l'empreinte que rend le mode
  # arbre sous locale UTF-8 doit retrouver le commit (le mode historique lit déjà
  # les noms en octets). Mesuré à 5e4f92d : arbre sous C.UTF-8 rendait une autre
  # empreinte, d'où « aucun commit » (code 2).
  non_utf8 <- tempfile("depot_commits_131_")
  attendu_131 <- temoin_131(non_utf8)
  if (!is.na(attendu_131)) {
    git_t(non_utf8, "init", "-q"); git_t(non_utf8, "add", "-A"); git_t(non_utf8, "commit", "-q", "-m", shQuote("nom non UTF-8 dans R/"))
    c131 <- git_t(non_utf8, "rev-parse", "HEAD")
    for (loc in c("C", LOCALE_UTF8_131)) if (nzchar(loc)) local({
      loc <- loc
      verifier(sprintf("commits_empreinte_code (#131) : sous LC_ALL=%s, l'empreinte du mode arbre (nom de R/ non UTF-8) retrouve le commit en mode historique (code 0)", loc), {
        ra <- sans_env_git(arbre_sous_locale)(non_utf8, loc)
        rh <- sans_env_git(executer_rscript)(file.path(CONTROLES, COMMITS), c("historique", ra$sortie[1L], "--racine", shQuote(non_utf8)),
                                             env = paste0("LC_ALL=", loc))
        ra$statut == 0L && identical(ra$sortie, attendu_131) && rh$statut == 0L && identical(shas_de(rh), c131)
      })
    })
  } else cat("  [sauté] commits_empreinte_code (#131) : le système de fichiers refuse un nom de fichier qui n'est pas de l'UTF-8 valide\n")
  unlink(non_utf8, recursive = TRUE)
  unlink(c(depot, clone, temoin, lien, remise, cites), recursive = TRUE)
} else cat("  [sauté] commits_empreinte_code : git absent : parcours de l'historique sur dépôts synthétiques non exécuté\n")
