# -----------------------------------------------------------------------------
#  tests/unitaires/test_controles_depot_code.R : scripts de tests/controles/
#  qui lisent le code du dépôt (R/, tests/), sur le dépôt et sur des témoins
#  (issue #8, critères d'acceptation) : liste blanche de DESCRIPTION, absence de
#  Java, lecture de R/ en UTF-8, ordre des modules, unicité des graines,
#  messages de refus, comparaisons de messages non ASCII, appels à git dans
#  tests/mesures/ (#486), décodage de ~+~ dans les chemins de script (#515), axe
#  temporel hors de donnees.R (#282), codes d'usage hors de donnees.R (#554),
#  littéraux non ASCII écrits et échappés mêlés (#572), littéraux à caractère
#  hors latin-1 (#594). Première part de
#  l'ancien test_controles.R (#478) ; chaque script est exécuté comme en CI,
#  dans un sous-processus Rscript, et jugé sur son code de sortie.
#  Nature des attendus : valeurs exactes (codes de sortie, écarts relevés).
# -----------------------------------------------------------------------------

# Aide commune (tests/unitaires/aide_controles.R : CONTROLES, controle(), echoue(),
# echoue_tous(), passe()), lue en UTF-8 quelle que soit la locale (#213), comme
# les fichiers de test : analyser_fichier() est celle de tests/controles/
# lecture_utf8.R, chargée dans un local() (hors de l'environnement du fichier).
aide_cible_ <- environment()
local({
  sys.source(file.path(RACINE, "tests", "controles", "lecture_utf8.R"), envir = environment())
  for (e in analyser_fichier(file.path(RACINE, "tests", "unitaires", "aide_controles.R"), FALSE)) eval(e, aide_cible_)
})
rm(aide_cible_)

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
f <- description_temoin(c("Depends: R (>= 4.3.3)", "Imports: survival"))
verifier("liste blanche : témoin « Imports : survival » sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("liste_blanche_description.R", shQuote(f)))
unlink(f)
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
verifier("absence de Java : témoin ELT sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("absence_java.R", "--depot", shQuote(url_depot(depot)), "--ajouter", "ELT"))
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

sous_C <- function(script, ...) executer_rscript(file.path(CONTROLES, script), c(...), env = c("LC_ALL=C", ENV_CONTROLES))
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
# Fichiers écrits en octets UTF-8 : en locale C, writeLines() d'une chaîne
# marquée UTF-8 (les littéraux des tests le sont, analyser_fichier()) écrit le
# texte « <U+00A0> » à la place du caractère (mesuré sous LC_ALL=C, R 4.3.3).
modules_temoins <- function(fichiers) {
  d <- tempfile("R_temoin_")
  dir.create(d)
  for (n in names(fichiers)) writeLines(enc2utf8(fichiers[[n]]), file.path(d, paste0(n, ".R")), useBytes = TRUE)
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
d <- modules_temoins(list(outils = "f <- function() 1", donnees = "f <- function() 2"))
verifier("ordre des modules : témoin « symbole défini dans deux modules » sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("graphe_modules.R", shQuote(d)))
unlink(d, recursive = TRUE)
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
    writeLines(enc2utf8(fichiers[[n]]), p, useBytes = TRUE)
  }
  if (csv) writeLines(enc2utf8(c("valeur,etendue,classe,fichiers,motif,decision", admises)),
                      file.path(d, "tests", "controles", "graines_admises.csv"), useBytes = TRUE)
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
d <- arbre_graines(list("tests/a.R" = "x <- 1"), csv = FALSE)
verifier("graines : témoin « liste blanche introuvable » sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("graines.R", shQuote(d), "--sans-heritage"))
unlink(d, recursive = TRUE)

# arbre_graines() sous LC_ALL=C (#559) : fichiers et CSV écrits en octets
# UTF-8, comme modules_temoins() (4a239ce). Le sous-processus redéfinit
# arbre_graines() par son texte (script ASCII), construit des chaînes marquées
# UTF-8 par intToUtf8(), le script restant entièrement ASCII, et
# compare les octets écrits à des octets attendus écrits en dur ;
# avant, writeLines() écrivait « <U+00E9> » à la place de l'accent (mesuré,
# R 4.3.3).
verifier("graines : arbre_graines() écrit, sous LC_ALL=C, les fichiers et le CSV non ASCII en octets UTF-8 (#559)", {
  f <- tempfile(fileext = ".R")
  writeLines(c("arbre_graines <-", deparse(arbre_graines),
               'e_ <- intToUtf8(0xe9)',
               'l_ <- c(paste0("x <- \\"", e_, "\\""), paste0("# ", intToUtf8(c(0x65e5, 0x672c))))',
               'h_ <- "valeur,etendue,classe,fichiers,motif,decision"',
               'a_ <- paste0("1,1,a,\\"tests/a.R\\",motif du t", e_, "moin,d", e_, "cision")',
               'd_ <- arbre_graines(list("tests/a.R" = l_), admises = a_)',
               'oct_ <- function(p) readBin(p, "raw", 1e4)',
               'e2_ <- as.raw(c(0xc3, 0xa9))',
               'cat("UTF8", l10n_info()[["UTF-8"]], Encoding(e_), "\\n")',
               'cat("FICHIER", identical(oct_(file.path(d_, "tests", "a.R")),',
               '  c(charToRaw("x <- \\""), e2_, charToRaw("\\"\\n# "), as.raw(c(0xe6, 0x97, 0xa5, 0xe6, 0x9c, 0xac, 0x0a)))), "\\n")',
               'cat("CSV", identical(oct_(file.path(d_, "tests", "controles", "graines_admises.csv")),',
               '  c(charToRaw(paste0(h_, "\\n1,1,a,\\"tests/a.R\\",motif du t")), e2_, charToRaw("moin,d"), e2_, charToRaw("cision\\n"))), "\\n")'), f)
  r <- executer_rscript(f, env = "LC_ALL=C")
  unlink(f)
  if (identical(r$sortie, c("UTF8 FALSE UTF-8 ", "FICHIER TRUE ", "CSV TRUE "))) TRUE else paste(r$sortie, collapse = " | ")
})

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
       motif = "message de refus_plan() non formé par formuler() : paste("),
  # Aide de refus à textes par axe (REFUS_TEXTES ; #288) : les textes qu'un
  # appelant lui passe sont contrôlés à l'appel, en tout fichier de R/.
  list(nom = "texte « annee » de refuser_table_avec_axe() par paste()",
       fichiers = list(validation = c(
         "f <- function(t, cle)",
         "  refuser_table_avec_axe(t, \"m\", c(annee = paste(\"cle\", cle, \"porte une colonne annee\"),",
         "                                     generation = formuler(\"y %s\", citer(cle))), list(cle = cle))")),
       motif = "message de refuser_table_avec_axe() (annee) non formé par formuler() : paste("),
  list(nom = "texte « generation » de refuser_table_avec_axe() par sprintf()",
       fichiers = list(simulation = c(
         "f <- function(t, cause)",
         "  refuser_table_avec_axe(t, \"m\", c(annee = formuler(\"y %s\", citer(cause)),",
         "                                     generation = sprintf(\"Loi %s\", cause)), list(cause = cause))")),
       motif = "message de refuser_table_avec_axe() (generation) non formé par formuler() : sprintf("),
  list(nom = "textes de refuser_table_avec_axe() passés par un symbole",
       fichiers = list(positionnement = "f <- function(t, tx) refuser_table_avec_axe(t, \"m\", tx, list())"),
       motif = "refuser_table_avec_axe() : textes n'est pas c(annee = <message>, generation = <message>) : tx"),
  list(nom = "textes de refuser_table_avec_axe() sans l'axe generation",
       fichiers = list(positionnement = "f <- function(t) refuser_table_avec_axe(t, \"m\", c(annee = formuler(\"y\")), list())"),
       motif = "refuser_table_avec_axe() : textes n'est pas c(annee = <message>, generation = <message>)")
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
verifier("messages de refus : témoin « exception périmée » sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("messages_refus.R", shQuote(d), shQuote(e)))
unlink(c(d, e), recursive = TRUE)
# Même témoins sous GITHUB_ACTIONS=true (annotation ::error en plus, mêmes lignes
# ECHEC ; M832) ; témoin positif : deux textes formés par formuler() passent,
# en appel direct et sous if (...) A else B comme aux sites de R/.
d <- modules_temoins(list(validation = c(
  "f <- function(t, cle)",
  "  refuser_table_avec_axe(t, \"m\", c(annee = paste(\"cle\", cle, \"porte une colonne annee\"),",
  "                                     generation = formuler(\"y %s\", citer(cle))), list(cle = cle))")))
r <- executer_rscript(file.path(CONTROLES, "messages_refus.R"), c(shQuote(d), shQuote(sans_exception)), env = "GITHUB_ACTIONS=true")
verifier("messages de refus : témoin des textes de refuser_table_avec_axe() par paste() sous GITHUB_ACTIONS=true : échec, motif cité, ligne ::error présente",
         echoue(r, "message de refuser_table_avec_axe() (annee) non formé par formuler() : paste(") &&
           any(grepl("::error title=Messages de refus::", r$sortie, fixed = TRUE)))
unlink(d, recursive = TRUE)
d <- modules_temoins(list(positionnement = c(
  "f <- function(t, cle, v) {",
  "  if (v)",
  "    refuser_table_avec_axe(t, \"m\", c(annee = formuler(\"a %s\", citer(cle)), generation = formuler(\"b %s\", citer(cle))),",
  "                           list(cle = cle))",
  "  else",
  "    refuser_table_avec_axe(t, \"m\", c(annee = formuler(\"c %s\", citer(cle)), generation = formuler(\"d %s\", citer(cle))),",
  "                           list(cle = cle))",
  "}")))
verifier("messages de refus : passe sur deux appels de refuser_table_avec_axe() aux textes formés par formuler() (sous if / else)",
         passe(controle("messages_refus.R", shQuote(d), shQuote(sans_exception))))
unlink(d, recursive = TRUE)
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
verifier("comparaisons de messages non ASCII : témoin 8eb3257 sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("messages_non_ascii_comparaisons.R", shQuote(d), shQuote(sans_exception_405)))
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

# --- appels à git dans tests/mesures/ (#486, suite de #481) --------------------
# Témoins : arbre minimal dont tests/mesures/ contient les fichiers donnés
# (nom -> lignes, sous-dossiers admis) ; le contrôle est lancé sur sa racine.
arbre_git_ <- function(fichiers) {
  d <- tempfile("git_mesures_")
  for (n in names(fichiers)) {
    f <- file.path(d, "tests", "mesures", n)
    dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    writeLines(fichiers[[n]], f, useBytes = TRUE)  # octets UTF-8 tels quels, en toute locale
  }
  d
}
verifier("appels à git : passe sur tests/mesures/ du dépôt (aide outils_etat_arbre.R seule à lancer git)",
         passe(controle("git_dans_mesures.R")))
for (cas_ in list(
  list(nom = "system2(\"git\", ...)", motif = "mesure.R:2 : appel direct à git (G1",
       lignes = c("x <- 1", "r <- system2(\"git\", c(\"status\"), stdout = TRUE)")),
  list(nom = "forme qualifiée base::system2", motif = "mesure.R:1 : appel direct à git (G1",
       lignes = "r <- base::system2('git', 'status')"),
  list(nom = "chemin de l'exécutable", motif = "mesure.R:1 : appel direct à git (G1",
       lignes = "r <- system2(\"/usr/bin/git\", \"status\")"),
  list(nom = "commande dans une variable", motif = "mesure.R:1 : appel direct à git (G1",
       lignes = c("g <- \"git\"", "r <- system2(g, \"status\")")),
  list(nom = "Sys.which(\"git\")", motif = "mesure.R:1 : appel direct à git (G1",
       lignes = "if (!nzchar(Sys.which(\"git\"))) quit()"),
  list(nom = "system(\"git status\")", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"git status --porcelain\", intern = TRUE)"),
  list(nom = "system() sur une commande composée", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- base::system(paste(\"git -C\", shQuote(racine), \"rev-parse HEAD\"), intern = TRUE)"),
  list(nom = "chaîne brute", motif = "mesure.R:1 : appel direct à git (G1",
       lignes = "r <- system2(r\"(git)\", \"status\")"),
  list(nom = "system2(\"bash\", \"-c 'git status'\")", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system2(\"bash\", \"-c 'git status'\", stdout = TRUE)"),
  list(nom = "commande git enchaînée (&&)", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"cd x && git log\", intern = TRUE)"),
  # Témoins qui rendent chaque élément de MOTIF_G2 discriminant (mutation : le retrait
  # de l'élément fait échouer le témoin nommé).
  list(nom = "chemin absolu (séparateur / à gauche)", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"/usr/bin/git status\", intern = TRUE)"),
  list(nom = "chemin Windows (séparateur \\ à gauche)", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"C:\\\\outils\\\\git status\")"),
  list(nom = "git suivi d'une apostrophe (system2(\"sh\", \"-c 'cd x; git'\"))", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system2(\"sh\", \"-c 'cd x; git'\")"),
  list(nom = "git.exe (system2(\"cmd\", \"/c git.exe status\"))", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system2(\"cmd\", \"/c git.exe status\")"),
  list(nom = "git en fin de chaîne (system(\"sh -c git\"))", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"sh -c git\")"),
  list(nom = "git en fin de chaîne d'un paste() (argument dans un autre élément)", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(paste(\"cd /repo && git\", \"status\"), intern = TRUE)"),
  list(nom = "substitution $(git status) (( à gauche)", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"echo $(git status)\", intern = TRUE)"),
  list(nom = "substitution $(git) () à droite)", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"echo $(git)\", intern = TRUE)"),
  list(nom = "apostrophes inverses (`git status`, ` à gauche)", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"echo `git status`\", intern = TRUE)"),
  list(nom = "apostrophes inverses (`git`, ` à droite)", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"echo `git`\", intern = TRUE)"),
  list(nom = "séparateur \" à gauche (system2(\"sh\", \"-c \\\"git status\\\"\"))", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system2(\"sh\", \"-c \\\"git status\\\"\")"),
  list(nom = "séparateur ; à gauche (system(\"x;git status\"))", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"x;git status\")"),
  list(nom = "séparateur | à gauche (system(\"x|git log\"))", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"x|git log\")"),
  list(nom = "séparateur & à gauche (system(\"a&&git log\"))", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"a&&git log\")"),
  list(nom = "git suivi d'un guillemet (system2(\"sh\", \"-c \\\"cd x; git\\\"\"))", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system2(\"sh\", \"-c \\\"cd x; git\\\"\")"),
  list(nom = "git suivi d'un point-virgule (system(\"git;ls\"))", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"git;ls\")"),
  list(nom = "git suivi d'une barre verticale (system(\"git|cat\"))", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"git|cat\")"),
  list(nom = "git suivi d'une esperluette (system(\"git&\"))", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = "r <- system(\"git&\")"),
  list(nom = "chaîne de plus de 1000 caractères (lue en entier)", motif = "mesure.R:1 : appel direct à git (G2",
       lignes = sprintf("r <- system(\"%s git\")", strrep("a", 1100L)))
)) {
  d_ <- arbre_git_(list(outils_etat_arbre.R = "r <- system2(\"git\", \"status\")", mesure.R = cas_$lignes))
  verifier(sprintf("appels à git : échoue sur le témoin « %s » (l'aide du même arbre n'est pas relevée)", cas_$nom),
           echoue(controle("git_dans_mesures.R", shQuote(d_)), cas_$motif))
  unlink(d_, recursive = TRUE)
}
# system2("git", ...) : la chaîne « git » seule est G1 ; G2 ne la relève pas une seconde fois.
d_ <- arbre_git_(list(mesure.R = "r <- system2(\"git\", \"status\")"))
r_ <- controle("git_dans_mesures.R", shQuote(d_))
# On ne compte que les lignes « ECHEC : » : sous GITHUB_ACTIONS=true, le contrôle ajoute une ligne
# « ::error … » qui répète les mêmes défauts, et le décompte dépendrait alors de l'environnement.
echecs_ <- r_$sortie[startsWith(r_$sortie, "  ECHEC : ")]
verifier("appels à git : system2(\"git\", ...) n'est relevé qu'une fois (G1, pas G2)",
         if (r_$statut == 1L && length(echecs_) == 1L && grepl("(G1,", echecs_, fixed = TRUE, useBytes = TRUE) &&
             !any(grepl("(G2,", echecs_, fixed = TRUE, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
verifier("appels à git : témoin system2(\"git\", ...) sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("git_dans_mesures.R", shQuote(d_)))
unlink(d_, recursive = TRUE)
d_ <- arbre_git_(list(`ecriture/sous.R` = "r <- system2(\"git\", \"log\")"))
verifier("appels à git : un sous-dossier de tests/mesures/ est lu (écart nommé avec son chemin)",
         echoue(controle("git_dans_mesures.R", shQuote(d_)), "tests/mesures/ecriture/sous.R:1 :"))
unlink(d_, recursive = TRUE)
d_ <- arbre_git_(list(
  outils_etat_arbre.R = "r <- system2(\"git\", \"status\")",
  `a.R` = c("# system2(\"git\", \"status\") : commentaire", "cat(\"git indisponible\\n\")",
            "cat(sprintf(\"Tete git : %s\", \"x\"))", "source('outils_etat_arbre.R'); e <- etat_arbre(\".\")",
            "r <- system2(\"nproc\", stdout = TRUE)", "s <- system2(\"gh\", c(\"api\", \"x\"))",
            "t <- system2(\"echo\", \"git\\u00e9\")", "u <- system2(\"echo\", \"xgit status\")",
            "v <- system2(\"echo\", \"GIT status\")"),
  `lisezmoi.md` = "system2(\"git\")"))
verifier("appels à git : commentaire, message mentionnant git hors d'un appel de processus (cat(\"git indisponible\")), autres commandes, aide appelée par son nom et fichier non R : aucun écart",
         passe(controle("git_dans_mesures.R", shQuote(d_))))
unlink(d_, recursive = TRUE)
# Contrôle vide, dossier absent, fichier illisible : échecs nommés.
d_ <- arbre_git_(list(`lisezmoi.md` = "x"))
verifier("appels à git : tests/mesures/ sans fichier R : contrôle vide, échec",
         echoue(controle("git_dans_mesures.R", shQuote(d_)), "aucun fichier R lu sous tests/mesures"))
unlink(d_, recursive = TRUE)
d_ <- tempfile("git_mesures_"); dir.create(d_)
verifier("appels à git : racine sans tests/mesures/ : échec",
         echoue(controle("git_dans_mesures.R", shQuote(d_)), "dossier absent : tests/mesures"))
unlink(d_, recursive = TRUE)
d_ <- arbre_git_(list(`casse.R` = "x <- (1"))
verifier("appels à git : fichier qui ne s'analyse pas : échec nommé (lecture impossible)",
         echoue(controle("git_dans_mesures.R", shQuote(d_)), "lecture impossible"))
unlink(d_, recursive = TRUE)
# Sous la locale C : lecture en UTF-8, fichier à nom et chaîne non ASCII, écart relevé.
d_ <- arbre_git_(list(`eprouve.R` = c("m <- \"Tête consignée : état\"", "r <- system2(\"git\", \"status\")")))
r_ <- sous_C("git_dans_mesures.R", shQuote(d_))
verifier("appels à git : sous LC_ALL=C, un fichier à chaîne non ASCII est lu et l'écart est relevé, sans avertissement",
         if (r_$statut == 1L && any(grepl("1 fichier(s) lu(s)", r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
             any(grepl(":2 : appel direct à git (G1", r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
             !any(grepl("Warning|Avertissement|unable to translate", r_$sortie, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
rm(arbre_git_)

# --- décodage de ~+~ dans les chemins de script (#515, suite de #290) ----------
# Témoins : arbre minimal dont tests/ contient les fichiers donnés (nom -> lignes,
# sous-dossiers admis). Le marqueur est construit (M_) : ce fichier est lui-même
# contrôlé par decodage_chemin_script.R, et n'en contient aucune lecture écrite.
M_ <- paste0("--", "file=")
arbre_decodage_ <- function(fichiers) {
  d <- tempfile("decodage_")
  for (n in names(fichiers)) {
    f <- file.path(d, "tests", n)
    dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    writeLines(fichiers[[n]], f, useBytes = TRUE)  # octets UTF-8 tels quels, en toute locale
  }
  d
}
# Lecture du chemin du script, non décodée (site_nu_) et décodée (site_dec_).
lecture_ <- function(args = "commandArgs(FALSE)") sprintf('grep("^%s", %s, value = TRUE)', M_, args)
site_nu_ <- function(args = "commandArgs(FALSE)") sprintf('sub("^%s", "", %s)', M_, lecture_(args))
site_dec_ <- function(args = "commandArgs(FALSE)") sprintf('gsub("~+~", " ", %s, fixed = TRUE)', site_nu_(args))
verifier("décodage de ~+~ : passe sur tests/ du dépôt (aucun site non décodé, aucune lecture d'une autre forme)", {
  r_ <- controle("decodage_chemin_script.R")
  if (r_$statut == 0L && any(grepl("OK : chaque site décode", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
  else paste(r_$sortie, collapse = " | ")
})
for (cas_ in list(
  list(nom = "site nu", motif = "tests/a.R:2 : chemin du script lu dans",
       lignes = c("x <- 1", paste0("f <- ", site_nu_()))),
  list(nom = "site nu, premier élément ([1L] après le sub)", motif = "tests/a.R:1 : chemin du script lu dans",
       lignes = paste0("f <- ", site_nu_(), "[1L]")),
  list(nom = "site nu dans normalizePath() ([1L] dans le sub)", motif = "tests/a.R:1 : chemin du script lu dans",
       lignes = sprintf('script <- normalizePath(sub("^%s", "", %s[1L]))', M_, lecture_())),
  list(nom = "site nu, arguments dans une variable (args_r)", motif = "tests/a.R:2 : chemin du script lu dans",
       lignes = c("args_r <- commandArgs(FALSE)", paste0("f <- ", site_nu_("args_r")))),
  list(nom = "forme qualifiée base::sub", motif = "tests/a.R:1 : chemin du script lu dans",
       lignes = sprintf('f <- base::sub("^%s", "", %s)', M_, lecture_())),
  list(nom = "site nu dans un local({ })", motif = "tests/a.R:3 : chemin du script lu dans",
       lignes = c("local({", "  y <- 1", paste0("  f <- ", site_nu_()), "})")),
  list(nom = "gsub sans fixed = TRUE", motif = "tests/a.R:1 : chemin du script lu dans",
       lignes = paste0("f <- ", sprintf('gsub("~+~", " ", %s)', site_nu_()))),
  list(nom = "gsub dont le remplacement n'est pas l'espace", motif = "tests/a.R:1 : chemin du script lu dans",
       lignes = paste0("f <- ", sprintf('gsub("~+~", "", %s, fixed = TRUE)', site_nu_()))),
  list(nom = "gsub d'un autre motif", motif = "tests/a.R:1 : chemin du script lu dans",
       lignes = paste0("f <- ", sprintf('gsub("~", " ", %s, fixed = TRUE)', site_nu_()))),
  list(nom = "décodage en deux temps (refusé : l'idiome est en un temps)", motif = "tests/a.R:1 : chemin du script lu dans",
       lignes = c(paste0("f <- ", site_nu_()), 'f <- gsub("~+~", " ", f, fixed = TRUE)')),
  list(nom = "sub dont le résultat est le quatrième argument d'un gsub", motif = "tests/a.R:1 : chemin du script lu dans",
       lignes = paste0("f <- ", sprintf('gsub("~+~", " ", "x", %s, fixed = TRUE)', site_nu_()))),
  list(nom = "lanceur écrit par un test (texte de code) non décodé", motif = "tests/a.R:1 : chemin du script lu dans",
       lignes = sprintf("writeLines(sprintf('e <- 1; d <- dirname(%s)', 1), tempfile())", gsub("'", "\\\\'", site_nu_(), fixed = TRUE))),
  list(nom = "lecture d'une autre forme (grep seul)", motif = "tests/a.R:1 : lecture de",
       lignes = paste0("f <- ", lecture_())),
  list(nom = "lecture d'une autre forme (chaîne seule)", motif = "tests/a.R:1 : lecture de",
       lignes = sprintf('f <- "%sx"', M_)),
  list(nom = "lecture d'une autre forme (substring)", motif = "tests/a.R:1 : lecture de",
       lignes = sprintf('f <- substring(grep("%s", commandArgs(FALSE), value = TRUE), 8L)', M_))
)) {
  d_ <- arbre_decodage_(list(a.R = cas_$lignes))
  verifier(sprintf("décodage de ~+~ : échoue sur le témoin « %s »", cas_$nom),
           echoue(controle("decodage_chemin_script.R", shQuote(d_)), cas_$motif))
  unlink(d_, recursive = TRUE)
}
# Les deux écarts, dans un même fichier : chacun est nommé, avec sa ligne.
d_ <- arbre_decodage_(list(a.R = c(paste0("f <- ", site_nu_()), sprintf('g <- "%sx"', M_))))
verifier("décodage de ~+~ : un site non décodé (D1) et une lecture d'une autre forme (D2) sont relevés à leur ligne",
         echoue_tous(controle("decodage_chemin_script.R", shQuote(d_)),
                     c("tests/a.R:1 : chemin du script lu dans", "(D1)", "tests/a.R:2 : lecture de", "(D2)")))
verifier("décodage de ~+~ : témoin non décodé sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("decodage_chemin_script.R", shQuote(d_)))
unlink(d_, recursive = TRUE)
d_ <- arbre_decodage_(list(`mesures/sous/b.R` = paste0("f <- ", site_nu_())))
verifier("décodage de ~+~ : un sous-dossier de tests/ est lu (écart nommé avec son chemin)",
         echoue(controle("decodage_chemin_script.R", shQuote(d_)), "tests/mesures/sous/b.R:1 :"))
unlink(d_, recursive = TRUE)
# Formes admises : l'idiome de #290, ses variantes de position, un lanceur écrit
# par un test (texte de code) décodé, un argument vide (x[1, ]), un commentaire.
d_ <- arbre_decodage_(list(
  `a.R` = c(paste0("f <- ", site_dec_()),
            paste0("f <- ", site_dec_(), "[1L]"),
            paste0("script <- normalizePath(", site_dec_(), "[1L])"),
            sprintf('script <- normalizePath(gsub("~+~", " ", sub("^%s", "", %s[1L]), fixed = TRUE))', M_, lecture_()),
            "args_r <- commandArgs(FALSE)",
            paste0("f <- ", site_dec_("args_r")),
            sprintf('f <- base::gsub("~+~", " ", base::sub("^%s", "", %s), fixed = TRUE)', M_, lecture_()),
            paste0("local({ y <- matrix(1:4, 2L)[1, ]; f <- ", site_dec_(), " })"),
            sprintf("# f <- %s : commentaire (jamais relevé)", site_nu_()),
            sprintf("writeLines(sprintf('e <- 1; d <- dirname(%s)', 1), tempfile())", gsub("'", "\\\\'", site_dec_(), fixed = TRUE)))))
verifier("décodage de ~+~ : l'idiome décodé (positions, qualifications, texte de code, argument vide) passe ; un commentaire n'est pas relevé",
         {
           r_ <- controle("decodage_chemin_script.R", shQuote(d_))
           if (r_$statut == 0L && any(grepl("1 fichier(s) lu(s), 8 site(s)", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
           else paste(r_$sortie, collapse = " | ")
         })
unlink(d_, recursive = TRUE)
# Contrôle vide, dossier absent, fichier illisible : échecs nommés.
d_ <- arbre_decodage_(list(`lisezmoi.md` = "x"))
verifier("décodage de ~+~ : tests/ sans fichier R : contrôle vide, échec",
         echoue(controle("decodage_chemin_script.R", shQuote(d_)), "aucun fichier R lu sous tests"))
unlink(d_, recursive = TRUE)
d_ <- arbre_decodage_(list(`a.R` = "x <- 1"))
verifier("décodage de ~+~ : fichiers R sans aucun site : contrôle vide, échec",
         echoue(controle("decodage_chemin_script.R", shQuote(d_)), "aucun site de lecture de"))
unlink(d_, recursive = TRUE)
d_ <- tempfile("decodage_"); dir.create(d_)
verifier("décodage de ~+~ : racine sans tests/ : échec",
         echoue(controle("decodage_chemin_script.R", shQuote(d_)), "dossier absent : tests"))
unlink(d_, recursive = TRUE)
d_ <- arbre_decodage_(list(`casse.R` = "x <- (1"))
verifier("décodage de ~+~ : fichier qui ne s'analyse pas : échec nommé (lecture impossible)",
         echoue(controle("decodage_chemin_script.R", shQuote(d_)), "lecture impossible"))
unlink(d_, recursive = TRUE)
# Sous la locale C : lecture en UTF-8, fichier à chaîne non ASCII, écart relevé.
d_ <- arbre_decodage_(list(`eprouve.R` = c("m <- \"Tête consignée : état\"", paste0("f <- ", site_nu_()))))
r_ <- sous_C("decodage_chemin_script.R", shQuote(d_))
verifier("décodage de ~+~ : sous LC_ALL=C, un fichier à chaîne non ASCII est lu et l'écart est relevé, sans avertissement",
         if (r_$statut == 1L && any(grepl("1 fichier(s) lu(s)", r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
             any(grepl("tests/eprouve.R:2 : chemin du script lu dans", r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
             !any(grepl("Warning|Avertissement|unable to translate", r_$sortie, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
# Chaîne invalide dans la locale (échappement d'octet \xe9 : lue sans erreur, non
# UTF-8) qui contient le marqueur : sous C.UTF-8, elle est relevée en D2, sans
# avertissement (grepl() sans useBytes l'écartait avec « input string 1 is
# invalid in this locale », #515).
d_ <- arbre_decodage_(list(`octet.R` = sprintf('f <- "echo %s\\xe9"', M_)))
r_ <- executer_rscript(file.path(CONTROLES, "decodage_chemin_script.R"), shQuote(d_), env = c("LC_ALL=C.UTF-8", ENV_CONTROLES))
verifier("décodage de ~+~ : sous C.UTF-8, une chaîne invalide dans la locale qui contient le marqueur est relevée (D2), sans avertissement",
         if (isTRUE(echoue(r_, "tests/octet.R:1 : lecture de")) && any(grepl("(D2)", r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
             !any(grepl("Warning|Avertissement|invalid in this locale", r_$sortie, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
# Le contrôle lui-même, copié avec son lecteur dans un arbre dont le chemin contient
# une espace, lancé sans argument : il retrouve son dossier (« ~+~ » décodé), lit
# lecture_utf8.R à côté de lui et contrôle cet arbre.
d_ <- tempfile("decodage avec espace ")
dir.create(file.path(d_, "tests", "controles"), recursive = TRUE)
file.copy(file.path(CONTROLES, c("decodage_chemin_script.R", "lecture_utf8.R")), file.path(d_, "tests", "controles"))
r_ <- executer_rscript(file.path(d_, "tests", "controles", "decodage_chemin_script.R"), env = ENV_CONTROLES)
verifier("décodage de ~+~ : lancé depuis un chemin à espace, le contrôle retrouve lecture_utf8.R et son arbre, et passe",
         if (r_$statut == 0L && any(grepl("2 fichier(s) lu(s), 2 site(s)", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
rm(arbre_decodage_, lecture_, site_nu_, site_dec_, M_)

# --- axe temporel hors de donnees.R (#282, garde du prédicat de l'ADR 0019) ---
# Témoins : dossier R/ forgé (modules_temoins()), liste d'exceptions vide propre
# à la section (axe_vide_). Chaque témoin est éprouvé avec et sans
# GITHUB_ACTIONS=true, posé explicitement dans le sous-processus (« true » /
# « false »), jamais hérité du parent (M832) : les assertions ne comptent aucune
# ligne « ::error ». Elles lisent le code de sortie et les motifs cités ; la
# ligne « ::error » est exigée sous « true » pour un échec, absente sous
# « false » pour un échec, absente sous les deux pour le témoin positif.
axe_vide_ <- exceptions_temoin()
axe_lancer_ <- function(d, ga, exceptions = axe_vide_)
  executer_rscript(file.path(CONTROLES, "axe_temporel_hors_donnees.R"), c(shQuote(d), shQuote(exceptions)),
                   env = paste0("GITHUB_ACTIONS=", ga))
axe_annotation_ <- function(r, ga) {
  a <- any(grepl("::error title=Axe temporel hors de donnees.R::", r$sortie, fixed = TRUE, useBytes = TRUE))
  if (identical(ga, "true")) a else !a
}
verifier("axe temporel hors de donnees : passe sur R/ du dépôt (cinq occurrences, toutes couvertes par une exception nommée)", {
  r_ <- controle("axe_temporel_hors_donnees.R")
  if (r_$statut == 0L && any(grepl("5 occurrence(s) relevée(s), dont 5 couverte(s) par une exception nommée ; 4 exception(s)",
                                   r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
  else paste(r_$sortie, collapse = " | ")
})
for (ga_ in c("false", "true")) {
  # Occurrence injectée : le motif cité donne fichier, ligne, forme et expression.
  d_ <- modules_temoins(list(
    outils = "refus <- function(m) m",
    exposition = c("f <- function(t) {", "  x <- 1", "  if (\"annee\" %in% names(t)) x else 0", "}")))
  r_ <- axe_lancer_(d_, ga_)
  verifier(sprintf("axe temporel hors de donnees : occurrence injectée « \"annee\" %%in%% names(t) » : échec, motif cité (GITHUB_ACTIONS=%s)", ga_),
           if (isTRUE(echoue(r_, "exposition.R:3 : test de présence")) && isTRUE(echoue(r_, "(P1 %in%)")) &&
               isTRUE(echoue(r_, "dans f() : \"annee\" %in% names(t) :")) && axe_annotation_(r_, ga_)) TRUE
           else paste(r_$sortie, collapse = " | "))
  unlink(d_, recursive = TRUE)
  # Témoin positif : rien de relevé (commentaire, message, colonne sans axe, lecture
  # sans test, roles sans axe, donnees.R lui-même, constante hors de R/).
  d_ <- modules_temoins(list(
    donnees = c("f <- function(t) \"annee\" %in% names(t)", "g <- function(t) is.null(t$generation)"),
    exposition = c("# \"annee\" %in% names(t) : commentaire",
                   "f <- function(t, par_annee) {",
                   "  m <- \"ligne : annee %in% names(t)\"",
                   "  if (\"age\" %in% names(t) && !is.null(t$age)) t$annee else t[[\"generation\"]]",
                   "  setdiff(c(\"age\", if (par_annee) \"annee\"), names(t))",
                   "  axe_temporel_table(t)",
                   "}")))
  r_ <- axe_lancer_(d_, ga_)
  verifier(sprintf("axe temporel hors de donnees : témoin positif (commentaire, message, colonne age, lecture sans test, donnees.R) : aucun écart (GITHUB_ACTIONS=%s)", ga_),
           if (r_$statut == 0L && any(grepl("0 occurrence(s) relevée(s)", r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
               !any(grepl("::error", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
           else paste(r_$sortie, collapse = " | "))
  unlink(d_, recursive = TRUE)
  # Formes équivalentes relevées : une par ligne, motif = code de forme + axe.
  for (cas_ in list(
    list(nom = "is.element", code = "is.element(\"generation\", colnames(t))", motif = "(P1 is.element)"),
    list(nom = "match, arguments nommés", code = "match(table = names(t), x = \"annee\")", motif = "(P1 match)"),
    list(nom = "base::match et base::names", code = "base::match(\"annee\", base::names(t))", motif = "(P1 match)"),
    list(nom = "ordre inversé", code = "names(t) %in% \"annee\"", motif = "(P1 %in%)"),
    list(nom = "attr(t, \"names\")", code = "\"annee\" %in% attr(t, \"names\")", motif = "(P1 %in%)"),
    list(nom = "axe generation", code = "\"generation\" %in% names(t)", motif = "l'axe « generation » sur une colonne (P1 %in%)"),
    list(nom = "noms indexés, comparaison", code = "any(names(t)[-1L] == \"annee\")", motif = "(P3 ==)"),
    list(nom = "noms indexés, %in%", code = "\"annee\" %in% names(t)[-1L]", motif = "(P1 %in%)"),
    list(nom = "[[ avec exact =", code = "is.null(t[[\"annee\", exact = TRUE]])", motif = "(P5 is.null)"),
    list(nom = "intersect", code = "length(intersect(names(t), c(\"annee\", \"generation\")))", motif = "(P2 intersect)"),
    list(nom = "setdiff et AXES_TEMPORELS_TABLE", code = "setdiff(AXES_TEMPORELS_TABLE, names(t))", motif = "(P2 setdiff)"),
    list(nom = "comparaison ==", code = "any(names(t) == \"generation\")", motif = "(P3 ==)"),
    list(nom = "comparaison !=", code = "all(\"annee\" != names(t))", motif = "(P3 !=)"),
    list(nom = "utils::hasName", code = "utils::hasName(t, \"annee\")", motif = "(P4 hasName)"),
    list(nom = "is.null(t$annee)", code = "is.null(t$annee)", motif = "(P5 is.null)"),
    list(nom = "!is.null(t[[\"generation\"]])", code = "!is.null(t[[\"generation\"]])", motif = "(P5 is.null)"),
    list(nom = "fonction anonyme, sans accolades", code = "vapply(list(t), function(u) \"annee\" %in% names(u), NA)", motif = "dans f() :")
  )) {
    d_ <- modules_temoins(list(positionnement = c("f <- function(t) {", paste0("  ", cas_$code), "}")))
    r_ <- axe_lancer_(d_, ga_)
    verifier(sprintf("axe temporel hors de donnees : échoue sur la forme « %s » (GITHUB_ACTIONS=%s)", cas_$nom, ga_),
             if (isTRUE(echoue(r_, "positionnement.R:2 :")) && isTRUE(echoue(r_, cas_$motif)) && axe_annotation_(r_, ga_)) TRUE
             else paste(r_$sortie, collapse = " | "))
    unlink(d_, recursive = TRUE)
  }
}
# Exceptions nommées : couverture, exception périmée, ligne en double, sans raison.
d_ <- modules_temoins(list(exposition = c("f <- function(t) {", "  if (\"annee\" %in% names(t)) 1", "  if (\"annee\" %in% names(t)) 2", "}")))
e_ <- exceptions_temoin("exposition.R,f,\"\"\"annee\"\" %in% names(t)\",table du moteur")
verifier("axe temporel hors de donnees : une exception nommée couvre toutes les occurrences de son expression dans sa fonction",
         passe(executer_rscript(file.path(CONTROLES, "axe_temporel_hors_donnees.R"), c(shQuote(d_), shQuote(e_)))))
e2_ <- exceptions_temoin("exposition.R,g,\"\"\"annee\"\" %in% names(t)\",mauvaise fonction")
verifier("axe temporel hors de donnees : une exception d'une autre fonction ne couvre pas, et elle est périmée",
         echoue_tous(executer_rscript(file.path(CONTROLES, "axe_temporel_hors_donnees.R"), c(shQuote(d_), shQuote(e2_))),
                     c("exposition.R:2 :", "exception périmée (aucun site) : exposition.R, g,")))
e3_ <- exceptions_temoin(c("exposition.R,f,\"\"\"annee\"\" %in% names(t)\",raison", "exposition.R,f,\"\"\"annee\"\" %in% names(t)\",doublon"))
verifier("axe temporel hors de donnees : ligne d'exception en double : échec",
         echoue(executer_rscript(file.path(CONTROLES, "axe_temporel_hors_donnees.R"), c(shQuote(d_), shQuote(e3_))), "ligne en double ou sans raison"))
e4_ <- exceptions_temoin("exposition.R,f,\"\"\"annee\"\" %in% names(t)\",")
verifier("axe temporel hors de donnees : ligne d'exception sans raison : échec",
         echoue(executer_rscript(file.path(CONTROLES, "axe_temporel_hors_donnees.R"), c(shQuote(d_), shQuote(e4_))), "ligne en double ou sans raison"))
unlink(c(d_, e_, e2_, e3_, e4_), recursive = TRUE)
# Contrôle vide (donnees.R seul), dossier absent, fichier qui ne s'analyse pas, locale C.
d_ <- modules_temoins(list(donnees = "f <- function(t) \"annee\" %in% names(t)"))
verifier("axe temporel hors de donnees : dossier réduit à donnees.R : contrôle vide, échec",
         echoue(axe_lancer_(d_, "false"), "aucun fichier R lu"))
unlink(d_, recursive = TRUE)
d_ <- tempfile("R_absent_")
verifier("axe temporel hors de donnees : dossier absent : échec",
         echoue(axe_lancer_(d_, "false"), "dossier absent"))
d_ <- modules_temoins(list(casse = "x <- (1"))
verifier("axe temporel hors de donnees : fichier qui ne s'analyse pas : échec nommé (lecture impossible)",
         echoue(axe_lancer_(d_, "false"), "casse.R : lecture impossible"))
unlink(d_, recursive = TRUE)
d_ <- modules_temoins(list(exposition = c("m <- \"Tête consignée : état\"", "if (\"annee\" %in% names(m)) 1")))
r_ <- executer_rscript(file.path(CONTROLES, "axe_temporel_hors_donnees.R"), c(shQuote(d_), shQuote(axe_vide_)), env = "LC_ALL=C")
verifier("axe temporel hors de donnees : sous LC_ALL=C, un fichier à chaîne non ASCII est lu et l'occurrence relevée, sans avertissement",
         if (r_$statut == 1L && any(grepl("exposition.R:2 :", r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
             !any(grepl("Warning|Avertissement|unable to translate", r_$sortie, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
unlink(axe_vide_)
rm(axe_lancer_, axe_annotation_, axe_vide_)

# --- codes d'usage hors de donnees.R (#554, garde du point 6.2 de l'ADR 0024 ; A7 de B61) ---
# Témoins : dossier R/ forgé (modules_temoins()), avec un donnees.R qui porte la
# liste fermée USAGES_DECLARES, lue par le contrôle (#558 ; usage_temoins_(),
# sauf donnees.R fourni). Chaque témoin est éprouvé avec et sans
# GITHUB_ACTIONS=true, posé explicitement dans le sous-processus (M832).
usage_donnees_ <- "USAGES_DECLARES <- c(\"best_estimate\", \"tarification\", \"provisions_comptes_sociaux\")"
usage_temoins_ <- function(fichiers)
  modules_temoins(c(fichiers, if (is.null(fichiers$donnees)) list(donnees = usage_donnees_)))
usage_lancer_ <- function(d, ga, env = NULL)
  executer_rscript(file.path(CONTROLES, "codes_usage_hors_donnees.R"), shQuote(d), env = c(paste0("GITHUB_ACTIONS=", ga), env))
usage_annotation_ <- function(r, ga) {
  a <- any(grepl("::error title=Codes d'usage hors de donnees.R::", r$sortie, fixed = TRUE, useBytes = TRUE))
  if (identical(ga, "true")) a else !a
}
verifier("codes d'usage hors de donnees : passe sur R/ du dépôt (trois codes lus dans USAGES_DECLARES, aucune occurrence hors donnees.R)", {
  r_ <- controle("codes_usage_hors_donnees.R")
  if (r_$statut == 0L && any(grepl("3 code(s) d'usage lu(s) dans USAGES_DECLARES ; 0 occurrence(s) relevée(s)",
                                   r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
  else paste(r_$sortie, collapse = " | ")
})
# Sortie sur R/ du dépôt identique sous LC_ALL=C et LC_ALL=C.UTF-8 (#558).
verifier("codes d'usage hors de donnees : sortie sur R/ du dépôt identique sous LC_ALL=C et LC_ALL=C.UTF-8 (#558)", {
  r1_ <- controle("codes_usage_hors_donnees.R", env = c(ENV_CONTROLES, "LC_ALL=C"))
  r2_ <- controle("codes_usage_hors_donnees.R", env = c(ENV_CONTROLES, "LC_ALL=C.UTF-8"))
  if (r1_$statut == 0L && identical(r1_, r2_)) TRUE else paste(c(r1_$sortie, "||", r2_$sortie), collapse = " | ")
})
for (ga_ in c("false", "true")) {
  # Témoin muté : un littéral exact de chacun des trois codes, en guillemets
  # doubles, simples et en chaîne brute : échec, fichier, ligne et code cités.
  for (cas_ in list(
    list(nom = "tarification, guillemets doubles", code = "\"tarification\" %in% usage", motif = "« tarification »"),
    list(nom = "best_estimate, guillemets doubles", code = "usage == \"best_estimate\"", motif = "« best_estimate »"),
    list(nom = "provisions_comptes_sociaux, argument d'appel", code = "match.arg(u, c(\"x\", \"provisions_comptes_sociaux\"))", motif = "« provisions_comptes_sociaux »"),
    list(nom = "guillemets simples", code = "'tarification' %in% usage", motif = "« tarification »"),
    list(nom = "chaîne brute", code = "r\"(best_estimate)\" %in% usage", motif = "« best_estimate »")
  )) {
    d_ <- usage_temoins_(list(rapport = c("f <- function(usage) {", paste0("  ", cas_$code), "}")))
    r_ <- usage_lancer_(d_, ga_)
    verifier(sprintf("codes d'usage hors de donnees : témoin muté (%s) : échec, motif cité (GITHUB_ACTIONS=%s)", cas_$nom, ga_),
             if (isTRUE(echoue(r_, "rapport.R:2 : littéral de code d'usage")) && isTRUE(echoue(r_, cas_$motif)) &&
                 isTRUE(echoue(r_, "1 occurrence(s) relevée(s)")) && usage_annotation_(r_, ga_)) TRUE
             else paste(r_$sortie, collapse = " | "))
    unlink(d_, recursive = TRUE)
  }
  # Témoin positif : rien de relevé (commentaire, identifiant marge_usage_best_estimate,
  # chaîne qui contient un code parmi d'autres, appel du prédicat, donnees.R lui-même).
  d_ <- modules_temoins(list(
    donnees = c("USAGES_DECLARES <- c(\"best_estimate\", \"tarification\", \"provisions_comptes_sociaux\")",
                "usage_comprend_tarification <- function(usage) \"tarification\" %in% usage"),
    fermeture = c("# \"best_estimate\" : commentaire",
                  "f <- function(usage) {",
                  "  a <- \"marge_usage_best_estimate\"",
                  "  m <- \"usage best_estimate, tarification\"",
                  "  usage_comprend_best_estimate(usage)",
                  "}")))
  r_ <- usage_lancer_(d_, ga_)
  verifier(sprintf("codes d'usage hors de donnees : témoin positif (commentaire, marge_usage_best_estimate, chaîne composée, prédicat, donnees.R) : aucun écart (GITHUB_ACTIONS=%s)", ga_),
           if (r_$statut == 0L && any(grepl("0 occurrence(s) relevée(s)", r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
               !any(grepl("::error", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
           else paste(r_$sortie, collapse = " | "))
  unlink(d_, recursive = TRUE)
}
# Contrôle vide (donnees.R seul), dossier absent, fichier qui ne s'analyse pas, locale C.
d_ <- modules_temoins(list(donnees = "f <- function(u) \"tarification\" %in% u"))
verifier("codes d'usage hors de donnees : dossier réduit à donnees.R : contrôle vide, échec",
         echoue(usage_lancer_(d_, "false"), "aucun fichier R lu"))
unlink(d_, recursive = TRUE)
verifier("codes d'usage hors de donnees : dossier absent : échec",
         echoue(usage_lancer_(tempfile("R_absent_"), "false"), "dossier absent"))
d_ <- usage_temoins_(list(casse = "x <- (1"))
verifier("codes d'usage hors de donnees : fichier qui ne s'analyse pas : échec nommé (lecture impossible)",
         echoue(usage_lancer_(d_, "false"), "casse.R : lecture impossible"))
unlink(d_, recursive = TRUE)
d_ <- usage_temoins_(list(rapport = c("m <- \"Tête consignée : état\"", "if (\"tarification\" %in% m) 1")))
r_ <- usage_lancer_(d_, "false", env = "LC_ALL=C")
verifier("codes d'usage hors de donnees : sous LC_ALL=C, un fichier à chaîne non ASCII est lu et l'occurrence relevée, sans avertissement",
         if (r_$statut == 1L && any(grepl("rapport.R:2 :", r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
             !any(grepl("Warning|Avertissement|unable to translate", r_$sortie, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
# Liste fermée lue dans donnees.R, jamais recopiée (#558, constat 7) : un code
# ajouté à USAGES_DECLARES est contrôlé (avant : liste recopiée dans le
# script, code ajouté non relevé, code de sortie 0, mesuré) ; affectation en
# = admise ; liste introuvable, en double ou non littérale : échec nommé.
d_ <- usage_temoins_(list(donnees = "USAGES_DECLARES <- c(\"best_estimate\", \"tarification\", \"provisions_comptes_sociaux\", \"usage_ajoute\")",
                          rapport = c("f <- function(usage) {", "  \"usage_ajoute\" %in% usage", "}")))
verifier("codes d'usage hors de donnees : témoin muté (code ajouté à USAGES_DECLARES, écrit dans rapport.R) : échec, code cité (#558)",
         echoue_tous(usage_lancer_(d_, "false"), c("rapport.R:2 : littéral de code d'usage « usage_ajoute »",
                                                    "4 code(s) d'usage lu(s) dans USAGES_DECLARES ; 1 occurrence(s) relevée(s)")))
unlink(d_, recursive = TRUE)
d_ <- usage_temoins_(list(donnees = "USAGES_DECLARES = c(\"best_estimate\", \"tarification\")",
                          rapport = c("f <- function(usage) {", "  \"provisions_comptes_sociaux\" %in% usage", "}")))
verifier("codes d'usage hors de donnees : USAGES_DECLARES affectée en = est lue (deux codes ; un code absent de la liste n'est pas relevé) (#558)", {
  r_ <- usage_lancer_(d_, "false")
  if (r_$statut == 0L && any(grepl("2 code(s) d'usage lu(s) dans USAGES_DECLARES ; 0 occurrence(s) relevée(s)",
                                   r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
  else paste(r_$sortie, collapse = " | ")
})
unlink(d_, recursive = TRUE)
for (cas_ in list(
  list(nom = "donnees.R absent", donnees = NULL, motif = "donnees.R : USAGES_DECLARES : liste fermée introuvable (fichier absent)"),
  list(nom = "sans affectation de premier niveau", donnees = "f <- function() USAGES_DECLARES <- c(\"a\")",
       motif = "liste fermée introuvable (aucune affectation de premier niveau)"),
  list(nom = "en double", donnees = c("USAGES_DECLARES <- c(\"a\")", "USAGES_DECLARES <- c(\"b\")"),
       motif = "2 affectations de premier niveau (une attendue)"),
  list(nom = "non littérale", donnees = c("A <- \"tarification\"", "USAGES_DECLARES <- c(\"best_estimate\", A)"),
       motif = "valeur autre qu'un appel de c() à chaînes constantes non vides")
)) {
  d_ <- if (is.null(cas_$donnees)) modules_temoins(list(rapport = "x <- 1"))
        else usage_temoins_(list(donnees = cas_$donnees, rapport = "x <- 1"))
  verifier(sprintf("codes d'usage hors de donnees : liste fermée %s : échec nommé (#558)", cas_$nom),
           echoue(usage_lancer_(d_, "false"), cas_$motif))
  unlink(d_, recursive = TRUE)
}
rm(usage_donnees_, usage_temoins_, usage_lancer_, usage_annotation_)

# --- table unique construite par l'outil (#549, règle A2, lecture intermédiaire M982 ; M983) ---
# Témoins : dossier R/ forgé (modules_temoins()), liste d'exceptions propre à la
# section (en-tête de table_unique_admises.csv, vide sauf cas contraire). Chaque
# témoin est éprouvé avec et sans GITHUB_ACTIONS=true, posé explicitement dans
# le sous-processus (M832).
tu_exceptions_ <- function(lignes = character(0)) {
  f <- tempfile("table_unique_", fileext = ".csv")
  writeLines(enc2utf8(c("fichier,fonction,extrait,classe,motif,decision", lignes)), f, useBytes = TRUE)
  f
}
tu_vide_ <- tu_exceptions_()
tu_lancer_ <- function(d, ga, exceptions = tu_vide_, env = NULL)
  executer_rscript(file.path(CONTROLES, "table_unique_construite.R"), c(shQuote(d), shQuote(exceptions)),
                   env = c(paste0("GITHUB_ACTIONS=", ga), env))
tu_annotation_ <- function(r, ga) {
  a <- any(grepl("::error title=Table unique construite par l'outil::", r$sortie, fixed = TRUE, useBytes = TRUE))
  if (identical(ga, "true")) a else !a
}
verifier("table unique construite par l'outil : passe sur R/ du dépôt (sept occurrences hors champ ou admises, toutes couvertes par table_unique_admises.csv)", {
  r_ <- controle("table_unique_construite.R")
  if (r_$statut == 0L && any(grepl("7 occurrence(s) relevée(s), dont 7 couverte(s) par une exception ; 7 exception(s)",
                                   r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
  else paste(r_$sortie, collapse = " | ")
})
# Sortie sur R/ du dépôt identique sous LC_ALL=C et LC_ALL=C.UTF-8 (#558).
verifier("table unique construite par l'outil : sortie sur R/ du dépôt identique sous LC_ALL=C et LC_ALL=C.UTF-8 (#558)", {
  r1_ <- controle("table_unique_construite.R", env = c(ENV_CONTROLES, "LC_ALL=C"))
  r2_ <- controle("table_unique_construite.R", env = c(ENV_CONTROLES, "LC_ALL=C.UTF-8"))
  if (r1_$statut == 0L && identical(r1_, r2_)) TRUE else paste(c(r1_$sortie, "||", r2_$sortie), collapse = " | ")
})
for (ga_ in c("false", "true")) {
  # Témoin muté : désignation sans « construite par l'outil », au singulier, au
  # pluriel, en « table(s) unique(s) », avec majuscule, tout en majuscules, avec
  # une espace insécable (U+00A0, U+202F, citée en espace ordinaire), coupée
  # entre deux chaînes d'un paste() ou d'un paste0() : échec, fichier, ligne et
  # forme cités.
  for (cas_ in list(
    list(nom = "singulier", code = "m <- \"Table finale d'un sexe, source de la table unique (\"", motif = "« table unique »"),
    list(nom = "pluriel", code = "m <- \"aux âges des tables uniques rendues\"", motif = "« tables uniques »"),
    list(nom = "table(s) unique(s)", code = "m <- \"nombre de table(s) unique(s) rendue(s)\"", motif = "« table(s) unique(s) »"),
    list(nom = "majuscule", code = "m <- \"Table unique de cette construction\"", motif = "« Table unique »"),
    list(nom = "tout en majuscules", code = "m <- \"TABLE UNIQUE DE CETTE CONSTRUCTION\"", motif = "« TABLE UNIQUE »"),
    list(nom = "espace insécable U+00A0", code = "m <- \"\u00e9tat de la table\u00a0unique rendue\"", motif = "« table unique »"),
    list(nom = "espace fine insécable U+202F", code = "m <- \"\u00e9tat de la table\u202funique rendue\"", motif = "« table unique »"),
    list(nom = "coupure dans paste()", code = "m <- paste(\"état de chaque âge de la table\", \"unique : fin_de_table\")", motif = "« table unique »"),
    list(nom = "coupure dans paste0()", code = "m <- paste0(\"x$table est la table uni\", \"que rendue\")", motif = "« table unique »"),
    list(nom = "suivie d'autre chose que « construite par l'outil »", code = "m <- \"la table unique construite par combinaison\"", motif = "« table unique »")
  )) {
    d_ <- modules_temoins(list(rapport = c("MENTIONS <- list(", paste0("  a = ", sub("^m <- ", "", cas_$code)), ")")))
    r_ <- tu_lancer_(d_, ga_)
    verifier(sprintf("table unique construite par l'outil : témoin muté (%s) : échec, motif cité (GITHUB_ACTIONS=%s)", cas_$nom, ga_),
             if (isTRUE(echoue(r_, "rapport.R:2 :")) && isTRUE(echoue(r_, cas_$motif)) && isTRUE(echoue(r_, "dans MENTIONS")) &&
                 isTRUE(echoue(r_, "1 occurrence(s) relevée(s)")) && tu_annotation_(r_, ga_)) TRUE
             else paste(r_$sortie, collapse = " | "))
    unlink(d_, recursive = TRUE)
  }
  # Témoin positif : rien de relevé (commentaire ; refuser(), stop(), base::stop(),
  # hors() à toute profondeur ; PARAMETRES_ETAPES ; formes admises ; deux
  # éléments voisins d'une liste, non concaténés ; argument nommé de paste()).
  d_ <- modules_temoins(list(
    construire_table = c("PARAMETRES_ETAPES <- list(table_unique = list(poids = \"un double par table unique\"))",
                         "valider_plan <- function(plan) {",
                         "  refus_plan <- function(motif, message, details = list())",
                         "    refuser(\"construire_table\", motif, message, details)",
                         "  refus_plan(\"m\", formuler(paste(\"Table unique sous la\", \"transition : la table unique est refus\u00e9e\")))",
                         "}",
                         "f <- function(x) {",
                         "  # la table unique : commentaire",
                         "  hors <- function(q) stop(sprintf(\"invariant : %s de la table unique\", q), call. = FALSE)",
                         "  if (x) refuser(\"fermeture\", \"m\", formuler(paste(\"Table unique : la table\", \"unique est refusée\")))",
                         "  if (!x) base::stop(\"tables uniques en double\")",
                         "  hors(\"ii\")",
                         "}"),
    rapport = c("MENTIONS <- list(",
                "  a = \"table unique construite par l'outil\",",
                "  b = paste(\"les tables uniques construites par l'outil et la Table unique 2024,\", \"table unique pour tous les assurés\"),",
                "  c = \"âge de fin de table\", d = \"unique (sans segmentation)\",",
                "  e = paste(\"la table\", collapse = \"unique\"))")))
  r_ <- tu_lancer_(d_, ga_)
  verifier(sprintf("table unique construite par l'outil : témoin positif (hors champ, formes admises, liste non concaténée) : aucun écart (GITHUB_ACTIONS=%s)", ga_),
           if (r_$statut == 0L && any(grepl("0 occurrence(s) relevée(s)", r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
               !any(grepl("::error", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
           else paste(r_$sortie, collapse = " | "))
  unlink(d_, recursive = TRUE)
}
# Garde des relais de refuser() (RELAIS_REFUSER) : relais appelé mais non
# défini, ou défini autrement que comme un seul appel de refuser() : échec
# nommé (ses chaînes ne sont pas écartées en silence). Bloc { } qui fait autre
# chose avant refuser() (#558, constat 1 ; avant : admis, seule la dernière
# instruction était lue, mesuré) ; fonction appelée qui n'est pas un symbole,
# (g)(m) ou f()(m) (#558, constat 2 ; avant : arrêt du script sur « Error in
# corps[[1L]][[3L]] : subscript out of bounds », mesuré) : échec nommé, sans
# erreur R.
for (cas_ in list(
  list(nom = "appelé, non défini", code = c("f <- function() refus_plan(\"m\", \"x\")"), motif = "relais refus_plan() appelé mais non défini dans le dossier"),
  list(nom = "défini autrement", code = c("refus_plan <- function(motif, message) stop(message)", "f <- function() refus_plan(\"m\", \"x\")"),
       motif = "relais refus_plan() appelé mais défini autrement que comme un appel de refuser() : construire_table.R:1"),
  list(nom = "bloc { } qui fait autre chose avant refuser(), #558",
       code = c("refus_plan <- function(motif, message) {", "  message(message)", "  refuser(\"construire_table\", motif, message)", "}",
                "f <- function() refus_plan(\"m\", \"la table unique\")"),
       motif = "relais refus_plan() appelé mais défini autrement que comme un appel de refuser() : construire_table.R:1"),
  list(nom = "corps (g)(m), #558", code = c("refus_plan <- function(motif, message) (g)(message)", "f <- function() refus_plan(\"m\", \"x\")"),
       motif = "relais refus_plan() appelé mais défini autrement que comme un appel de refuser() : construire_table.R:1"),
  list(nom = "corps f()(m), #558", code = c("refus_plan <- function(motif, message) f()(message)", "g <- function() refus_plan(\"m\", \"x\")"),
       motif = "relais refus_plan() appelé mais défini autrement que comme un appel de refuser() : construire_table.R:1")
)) {
  d_ <- modules_temoins(list(construire_table = cas_$code))
  r_ <- tu_lancer_(d_, "false")
  verifier(sprintf("table unique construite par l'outil : garde des relais (%s) : échec nommé, sans erreur R", cas_$nom),
           if (isTRUE(echoue(r_, cas_$motif)) && !any(grepl("^Error|Execution halted", r_$sortie, useBytes = TRUE))) TRUE
           else paste(r_$sortie, collapse = " | "))
  unlink(d_, recursive = TRUE)
}
d_ <- modules_temoins(list(construire_table = c("refus_plan <- function(motif, message) {", "  refuser(\"construire_table\", motif, message)", "}",
                                                "f <- function() refus_plan(\"m\", \"la table unique\")")))
verifier("table unique construite par l'outil : garde des relais : relais défini en bloc { } d'un seul appel de refuser() : chaîne écartée, succès",
         passe(tu_lancer_(d_, "false")))
unlink(d_, recursive = TRUE)
# Fonction appelée qui n'est pas un symbole, hors d'un relais (#558, constat
# 2) : (g)(...) et f()(...) lus comme tout appel, chaîne relevée, sans erreur R.
d_ <- modules_temoins(list(rapport = c("f <- function(m) {", "  (g)(m)", "  f()(m)", "  x <- (g)(\"la table unique\")", "  y <- h()(\"tables uniques\")", "}")))
r_ <- tu_lancer_(d_, "false")
verifier("table unique construite par l'outil : appels (g)(...) et f()(...) : chaînes relevées, sans erreur R (#558)",
         if (isTRUE(echoue_tous(r_, c("rapport.R:4 : « table unique »", "rapport.R:5 : « tables uniques »", "2 occurrence(s) relevée(s)"))) &&
             !any(grepl("^Error|Execution halted", r_$sortie, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
# Garde de hors() (#558, constat 3) : un appel de hors() n'écarte ses chaînes
# que s'il se résout (fonction englobante la plus proche qui définit hors,
# sinon premier niveau du dossier) sur des définitions qui sont toutes un seul
# appel de stop() ou de refuser(). Avant : chaînes écartées sur le seul nom
# (témoins mutés : code de sortie 0, mesuré).
for (cas_ in list(
  list(nom = "hors local, fonction de probabilité (comme R/validation.R)",
       fichiers = list(validation = c("f <- function(x) {", "  hors <- function(l, u) l + u", "  hors(\"la table unique\", 1)", "}")),
       motif = "validation.R:3 : « table unique »"),
  list(nom = "hors local en bloc { } qui fait autre chose avant stop()",
       fichiers = list(validation = c("f <- function(x) {", "  hors <- function(q) {", "    message(q)", "    stop(q)", "  }",
                                      "  hors(\"la table unique\")", "}")),
       motif = "validation.R:6 : « table unique »"),
  list(nom = "hors local qui appelle (g)(q)",
       fichiers = list(validation = c("f <- function(x) {", "  hors <- function(q) (g)(q)", "  hors(\"la table unique\")", "}")),
       motif = "validation.R:3 : « table unique »"),
  list(nom = "hors appelé sans définition",
       fichiers = list(validation = c("f <- function(x) hors(\"la table unique\")")),
       motif = "validation.R:1 : « table unique »"),
  list(nom = "hors de premier niveau, non garde, dans un autre fichier",
       fichiers = list(outils = "hors <- function(q) q",
                       validation = c("f <- function(x) hors(\"la table unique\")")),
       motif = "validation.R:1 : « table unique »"),
  list(nom = "hors local non garde, sous une fonction qui définit un hors garde (portée la plus proche)",
       fichiers = list(validation = c("f <- function(x) {", "  hors <- function(q) stop(q)",
                                      "  g <- function() {", "    hors <- function(q) q", "    hors(\"la table unique\")", "  }", "}")),
       motif = "validation.R:5 : « table unique »")
)) {
  d_ <- modules_temoins(cas_$fichiers)
  verifier(sprintf("table unique construite par l'outil : garde de hors() (%s) : chaîne relevée, échec (#558)", cas_$nom),
           echoue_tous(tu_lancer_(d_, "false"), c(cas_$motif, "1 occurrence(s) relevée(s)")))
  unlink(d_, recursive = TRUE)
}
# Positif : hors garde de premier niveau dans un autre fichier, en lambda,
# en bloc { } d'un seul stop(), préfixe base::, ou définie en = ; un hors non
# garde d'une autre fonction ne retire rien au hors garde de sa propre portée.
d_ <- modules_temoins(list(
  outils = "hors <- function(q) base::stop(q, call. = FALSE)",
  construire_table = c("f <- function(x) hors(\"la table unique\")",
                       "g <- function(x) {", "  hors <- \\(q) { stop(q) }", "  hors(\"tables uniques\")", "}",
                       "h <- function(x) {", "  hors = function(q) refuser(\"m\", \"m\", q)", "  hors(\"la table unique\")", "}"),
  validation = c("p <- function(x) {", "  hors <- function(l, u) l + u", "  hors(1, 2)", "}")))
r_ <- tu_lancer_(d_, "false")
verifier("table unique construite par l'outil : garde de hors() : définitions gardes (premier niveau d'un autre fichier, lambda, bloc d'un seul stop(), base::, =) : chaînes écartées, succès (#558)",
         if (r_$statut == 0L && any(grepl("0 occurrence(s) relevée(s)", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
# Séparateur de paste() (#558, constat 4) : morceaux joints par la valeur de
# sep (avant : par une espace, « la table uni que rendue », code de sortie 0,
# mesuré) ; argument nommé sep d'un paste0() : un morceau, comme dans R
# (avant : écarté du texte, code de sortie 0, mesuré).
for (cas_ in list(
  list(nom = "paste(..., sep = \"\") coupé au milieu d'un mot", code = "paste(\"la table uni\", \"que rendue\", sep = \"\")"),
  list(nom = "paste(..., sep = \" unique \")", code = "paste(\"la table\", \"rendue\", sep = \" unique \")"),
  list(nom = "paste0(..., sep = \" unique\") : sep est un morceau", code = "paste0(\"la table\", sep = \" unique\")")
)) {
  d_ <- modules_temoins(list(rapport = c("MENTIONS <- list(", paste0("  a = ", cas_$code), ")")))
  verifier(sprintf("table unique construite par l'outil : séparateur (%s) : chaîne relevée, échec (#558)", cas_$nom),
           echoue_tous(tu_lancer_(d_, "false"), c("rapport.R:2 : « table unique »", "1 occurrence(s) relevée(s)")))
  unlink(d_, recursive = TRUE)
}
d_ <- modules_temoins(list(rapport = c("MENTIONS <- list(a = paste(\"la table\", \"unique\", sep = \"_\"),",
                                       "                 b = paste(\"la table\", \"unique\", collapse = \"\", sep = \"\"))")))
verifier("table unique construite par l'outil : séparateur : paste(sep = \"_\") et paste(sep = \"\") : textes « la table_unique » et « la tableunique », aucune occurrence (#558)",
         passe(tu_lancer_(d_, "false")))
unlink(d_, recursive = TRUE)
# Affectation de premier niveau en = (#558, constat 5) : nom de la fonction
# des exceptions et exclusion de PARAMETRES_ETAPES (avant : fonction lue
# « (premier niveau) », PARAMETRES_ETAPES non écartée, mesuré).
d_ <- modules_temoins(list(rapport = "MENTIONS = list(a = \"la table unique\")"))
verifier("table unique construite par l'outil : affectation de premier niveau en = : fonction citée (MENTIONS) (#558)",
         echoue(tu_lancer_(d_, "false"), "rapport.R:1 : « table unique » sans « construite par l'outil », dans MENTIONS :"))
e_ <- tu_exceptions_("rapport.R,MENTIONS,la table unique,configuration,témoin,décision")
verifier("table unique construite par l'outil : affectation de premier niveau en = : l'exception de la fonction MENTIONS couvre l'occurrence (#558)",
         passe(tu_lancer_(d_, "false", e_)))
unlink(c(d_, e_), recursive = TRUE)
d_ <- modules_temoins(list(construire_table = "PARAMETRES_ETAPES = list(table_unique = list(poids = \"un double par table unique\"))"))
verifier("table unique construite par l'outil : PARAMETRES_ETAPES affectée en = : écartée, succès (#558)",
         passe(tu_lancer_(d_, "false")))
unlink(d_, recursive = TRUE)
# Frontière de mot à gauche (#558, constat 6) : « portable unique »,
# « étable unique » (lettre accentuée, sous LC_ALL=C comme sous C.UTF-8),
# « 1table unique » ne sont pas des occurrences (avant : relevées, mesuré) ;
# une ponctuation (« (table unique », « x$table unique ») reste une frontière.
for (loc_ in c("C", "C.UTF-8")) {
  d_ <- modules_temoins(list(rapport = c("MENTIONS <- list(a = \"un portable unique\", b = \"une étable unique\", c = \"1table unique\",",
                                         "                 d = \"PORTABLE UNIQUE\")")))
  r_ <- tu_lancer_(d_, "false", env = paste0("LC_ALL=", loc_))
  verifier(sprintf("table unique construite par l'outil : frontière de mot à gauche (portable, étable, 1table) : aucune occurrence, LC_ALL=%s (#558)", loc_),
           if (r_$statut == 0L && any(grepl("0 occurrence(s) relevée(s)", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
           else paste(r_$sortie, collapse = " | "))
  unlink(d_, recursive = TRUE)
}
d_ <- modules_temoins(list(rapport = "MENTIONS <- list(a = \"(table unique)\", b = \"x$table unique\")"))
verifier("table unique construite par l'outil : frontière de mot : ponctuation avant « table unique » : occurrences relevées (#558)",
         echoue(tu_lancer_(d_, "false"), "2 occurrence(s) relevée(s)"))
unlink(d_, recursive = TRUE)
# Exemptions suivies d'une frontière de mot, et « pour tous » restreinte à la
# lettre de l'art. A132-18-1, « pour tous les assurés » (#558 : avis de
# regulatory, option (b) ; ajout au périmètre, accord du mainteneur du
# 15/12/2026), forme accentuée seule : « assures » sans accent relevé
# (option (a) du constat 1 du contrôle de conformité de regulatory, décision
# du mainteneur du 15/12/2026). Avant : « pour tous » seul, « l'outillage »,
# « 20245 », « assures », « ASSURES » exemptés (mesuré). Sous LC_ALL=C comme
# sous C.UTF-8 (MOTIF écrit par échappements PCRE \x{e9}, \x{c9}).
for (loc_ in c("C", "C.UTF-8")) {
  for (cas_ in list(
    list(nom = "« pour tous les assurés annexée »", texte = "la table unique pour tous les assurés annexée", n = 0L),
    list(nom = "« TABLE UNIQUE POUR TOUS LES ASSURÉS »", texte = "TABLE UNIQUE POUR TOUS LES ASSURÉS", n = 0L),
    list(nom = "« 2024-bis » (tiret : frontière)", texte = "la table unique 2024-bis", n = 0L),
    list(nom = "« pour tous les assurées »", texte = "la table unique pour tous les assurées", n = 1L),
    list(nom = "« pour tous les assures » (sans accent)", texte = "la table unique pour tous les assures", n = 1L),
    list(nom = "« TABLE UNIQUE POUR TOUS LES ASSURES » (sans accent)", texte = "TABLE UNIQUE POUR TOUS LES ASSURES", n = 1L),
    list(nom = "« pour tous les contrats »", texte = "la table unique pour tous les contrats", n = 1L),
    list(nom = "« pour tous »", texte = "la table unique pour tous", n = 1L),
    list(nom = "« construite par l'outillage »", texte = "la table unique construite par l'outillage", n = 1L),
    list(nom = "« table unique 20245 »", texte = "la table unique 20245", n = 1L)
  )) {
    d_ <- modules_temoins(list(rapport = paste0("MENTIONS <- list(a = \"", cas_$texte, "\")")))
    r_ <- tu_lancer_(d_, "false", env = paste0("LC_ALL=", loc_))
    attendu_ <- sprintf("%d occurrence(s) relevée(s)", cas_$n)
    verifier(sprintf("table unique construite par l'outil : exemption %s : %s, LC_ALL=%s (#558)", cas_$nom,
                     if (cas_$n) "relevée, échec" else "admise, succès", loc_),
             if (r_$statut == as.integer(cas_$n > 0L) && any(grepl(attendu_, r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
                 !any(grepl("^Error|Execution halted|Warning", r_$sortie, useBytes = TRUE))) TRUE
             else paste(r_$sortie, collapse = " | "))
    unlink(d_, recursive = TRUE)
  }
}
# Masquage de hors (audit, C1, #558) : une liaison locale de hors qui n'est
# pas une expression de fonction, ou un argument formel hors, masque le hors
# garde de premier niveau ; la chaîne est lue (avant : écartée, 0
# occurrence, mesuré par audit).
for (cas_ in list(
  list(nom = "hors <- identity dans la fonction",
       fichiers = list(outils = "hors <- function(q) stop(q)",
                       validation = c("f <- function(x) {", "  hors <- identity", "  hors(\"la table unique\")", "}")),
       motif = "validation.R:3 : « table unique »"),
  list(nom = "argument formel hors",
       fichiers = list(outils = "hors <- function(q) stop(q)",
                       validation = "f <- function(hors) hors(\"la table unique\")"),
       motif = "validation.R:1 : « table unique »")
)) {
  d_ <- modules_temoins(cas_$fichiers)
  verifier(sprintf("table unique construite par l'outil : garde de hors() (%s) : chaîne relevée, échec (#558, C1)", cas_$nom),
           echoue_tous(tu_lancer_(d_, "false"), c(cas_$motif, "1 occurrence(s) relevée(s)")))
  unlink(d_, recursive = TRUE)
}
# Affectation en <<- (revue finale de B62, /code-review, constat 1) : R lexe
# <<- en LEFT_ASSIGN ; le contrôle ne lit que <- et = (limite documentée). Une
# définition en <<- de hors, d'un relais ou de PARAMETRES_ETAPES n'est pas lue
# comme telle : chaîne relevée, ou relais non défini (avant : lue comme une
# définition, chaînes écartées, code de sortie 0, mesuré).
for (cas_ in list(
  list(nom = "hors <<- function(q) stop(q) dans une fonction",
       fichiers = list(validation = c("f <- function(x) {", "  hors <<- function(q) stop(q)", "  hors(\"la table unique\")", "}")),
       motif = "validation.R:3 : « table unique »"),
  list(nom = "PARAMETRES_ETAPES <<- list(...)",
       fichiers = list(construire_table = "PARAMETRES_ETAPES <<- list(table_unique = list(poids = \"un double par table unique\"))"),
       motif = "construire_table.R:1 : « table unique » sans « construite par l'outil », dans (premier niveau) :"),
  list(nom = "refus_plan <<- function(...) refuser(...) (relais)",
       fichiers = list(construire_table = c("refus_plan <<- function(motif, message) refuser(\"construire_table\", motif, message)",
                                            "f <- function() refus_plan(\"m\", \"la table unique\")")),
       motif = "relais refus_plan() appelé mais non défini dans le dossier")
)) {
  d_ <- modules_temoins(cas_$fichiers)
  r_ <- tu_lancer_(d_, "false")
  verifier(sprintf("table unique construite par l'outil : affectation en <<- (%s) : non lue comme définition, échec (revue de B62, constat 1)", cas_$nom),
           if (isTRUE(echoue(r_, cas_$motif)) && !any(grepl("^Error|Execution halted", r_$sortie, useBytes = TRUE))) TRUE
           else paste(r_$sortie, collapse = " | "))
  unlink(d_, recursive = TRUE)
}
# Ordre du source dans la portée de hors() (revue finale de B62, /code-review,
# constat 2) : seules les liaisons qui précèdent l'appel comptent. Une liaison
# de hors écrite après l'appel, dans la fonction englobante, ne le résout pas :
# l'appel se résout sur le premier niveau du dossier (ici non garde) ; avant :
# la liaison postérieure comptait, chaîne écartée, code de sortie 0 (mesuré).
for (cas_ in list(
  list(nom = "liaison garde après l'appel, lignes différentes",
       fichiers = list(outils = "hors <- function(q) q",
                       validation = c("f <- function() {", "  x <- hors(\"la table unique\")", "  hors <- function(q) stop(q)", "  x", "}")),
       motif = "validation.R:2 : « table unique »"),
  list(nom = "liaison garde après l'appel, même ligne",
       fichiers = list(outils = "hors <- function(q) q",
                       validation = c("f <- function() {", "  x <- hors(\"la table unique\"); hors <- function(q) stop(q)", "  x", "}")),
       motif = "validation.R:2 : « table unique »"),
  # Reprise (audit, M1) : le filtre d'ordre ne vaut que dans la portée immédiate
  # de l'appel, hors boucle ; avant la reprise : chaînes écartées, code 0 (mesuré).
  list(nom = "fonction imbriquée qui appelle hors(), liaison non garde après dans la fonction englobante (cas A)",
       fichiers = list(outils = "hors <- function(q) stop(q)",
                       validation = c("f <- function() {", "  g <- function() hors(\"la table unique\")", "  hors <- identity", "  g()", "}")),
       motif = "validation.R:2 : « table unique »"),
  list(nom = "appel dans une boucle for, liaison non garde après (cas B)",
       fichiers = list(outils = "hors <- function(q) stop(q)",
                       validation = c("f <- function() {", "  for (i in 1:2) {", "    x <- hors(\"la table unique\")", "    hors <- identity", "  }", "}")),
       motif = "validation.R:3 : « table unique »"),
  list(nom = "appel dans une boucle while, liaison non garde après",
       fichiers = list(outils = "hors <- function(q) stop(q)",
                       validation = c("f <- function() {", "  while (TRUE) {", "    x <- hors(\"la table unique\")", "    hors <- identity", "  }", "}")),
       motif = "validation.R:3 : « table unique »"),
  list(nom = "appel dans la valeur par défaut d'un argument formel hors déclaré après",
       fichiers = list(outils = "hors <- function(q) stop(q)",
                       validation = c("f <- function(x = hors(\"la table unique\"), hors) x")),
       motif = "validation.R:1 : « table unique »")
)) {
  d_ <- modules_temoins(cas_$fichiers)
  verifier(sprintf("table unique construite par l'outil : garde de hors() (%s) : chaîne relevée, échec (revue de B62, constat 2)", cas_$nom),
           echoue_tous(tu_lancer_(d_, "false"), c(cas_$motif, "1 occurrence(s) relevée(s)")))
  unlink(d_, recursive = TRUE)
}
# Positif : liaison garde qui précède l'appel sur la même ligne (colonne), ou
# dans la fonction englobante avant une fonction imbriquée qui appelle hors().
d_ <- modules_temoins(list(
  outils = "hors <- function(q) q",
  validation = c("f <- function() {", "  hors <- function(q) stop(q); hors(\"la table unique\")", "}",
                 "g <- function() {", "  hors <- function(q) stop(q)", "  h <- function() hors(\"tables uniques\")", "}",
                 "k <- function() {", "  for (i in 1:2) {", "    hors <- function(q) stop(q)", "    hors(\"la table unique\")", "  }", "}")))
r_ <- tu_lancer_(d_, "false")
verifier("table unique construite par l'outil : garde de hors() : liaison garde qui précède l'appel (même ligne, ou fonction englobante) : chaînes écartées, succès (revue de B62, constat 2)",
         if (r_$statut == 0L && any(grepl("0 occurrence(s) relevée(s)", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
# Remontée au-delà d'une portée sans liaison antérieure à l'appel (#563 ;
# revue finale de B62, N1) : dans une boucle, ou depuis une fonction
# imbriquée, quand aucune liaison de la portée ne précède l'appel dans le
# source, ses liaisons s'ajoutent à celles des portées suivantes, jusqu'au
# premier niveau ; avant : la remontée s'arrêtait à cette portée, chaînes
# écartées, code de sortie 0 (mesuré par mutation).
for (cas_ in list(
  list(nom = "boucle for, liaison garde après l'appel, premier niveau non garde (L3)",
       fichiers = list(outils = "hors <- function(q) q",
                       validation = c("f <- function(n = 1) {", "  for (i in seq_len(n)) {", "    x <- hors(\"la table unique\")",
                                      "    hors <- function(q) stop(q)", "  }", "  x", "}")),
       motif = "validation.R:3 : « table unique »"),
  list(nom = "fonction imbriquée appelée avant la liaison garde de la fonction englobante, premier niveau non garde (N1)",
       fichiers = list(outils = "hors <- function(q) q",
                       validation = c("f <- function() {", "  g <- function() hors(\"la table unique\")", "  x <- g()",
                                      "  hors <- function(q) stop(q)", "  x", "}")),
       motif = "validation.R:2 : « table unique »"),
  list(nom = "boucle dans une fonction imbriquée, liaisons gardes après dans les deux portées, premier niveau non garde",
       fichiers = list(outils = "hors <- function(q) q",
                       validation = c("f <- function() {", "  g <- function() {", "    for (i in 1:2) {", "      x <- hors(\"la table unique\")",
                                      "      hors <- function(q) stop(q)", "    }", "  }", "  g()", "  hors <- function(q) stop(q)", "}")),
       motif = "validation.R:4 : « table unique »")
)) {
  d_ <- modules_temoins(cas_$fichiers)
  verifier(sprintf("table unique construite par l'outil : garde de hors() (%s) : chaîne relevée, échec (#563)", cas_$nom),
           echoue_tous(tu_lancer_(d_, "false"), c(cas_$motif, "1 occurrence(s) relevée(s)")))
  unlink(d_, recursive = TRUE)
}
# Positif : liaison garde écrite avant l'appel dans la boucle, ou dans la
# fonction englobante avant la fonction imbriquée (la remontée s'arrête là,
# premier niveau non garde) ; liaisons gardes après l'appel dans la boucle
# et au premier niveau (toutes gardes).
d_ <- modules_temoins(list(
  outils = "hors <- function(q) q",
  validation = c("f <- function(n = 1) {", "  for (i in seq_len(n)) {", "    hors <- function(q) stop(q)",
                 "    x <- hors(\"la table unique\")", "  }", "  x", "}",
                 "g <- function() {", "  hors <- function(q) stop(q)", "  h <- function() hors(\"tables uniques\")",
                 "  x <- h()", "  hors <- function(q) refuser(\"m\", \"m\", q)", "  x", "}")))
r_ <- tu_lancer_(d_, "false")
verifier("table unique construite par l'outil : garde de hors() : liaison garde avant l'appel dans la boucle, ou dans la fonction englobante avant la fonction imbriquée : chaînes écartées, succès (#563)",
         if (r_$statut == 0L && any(grepl("0 occurrence(s) relevée(s)", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
d_ <- modules_temoins(list(
  outils = "hors <- function(q) stop(q)",
  validation = c("f <- function() {", "  for (i in 1:2) {", "    x <- hors(\"la table unique\")",
                 "    hors <- function(q) stop(q)", "  }", "}",
                 "g <- function() {", "  h <- function() hors(\"tables uniques\")", "  h()", "  hors <- function(q) stop(q)", "}")))
r_ <- tu_lancer_(d_, "false")
verifier("table unique construite par l'outil : garde de hors() : liaisons gardes après l'appel (boucle, fonction englobante) et au premier niveau : chaînes écartées, succès (#563)",
         if (r_$statut == 0L && any(grepl("0 occurrence(s) relevée(s)", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
# Espaces Unicode (#565, point 1) : séparateurs \p{Z} autres que U+00A0 et
# U+202F (U+2002, U+2007, U+2009, U+3000) et caractères de format \p{Cf}
# (U+200B, U+00AD) entre « table » et « unique » : lus comme des espaces,
# occurrence relevée (avant : 0 occurrence, code de sortie 0, mesuré sous
# LC_ALL=C et C.UTF-8) ; l'exemption « construite par l'outil » reste lue à
# travers ces caractères.
for (loc_ in c("C", "C.UTF-8")) {
  for (cas_ in list(list(nom = "U+2002", code = " "), list(nom = "U+2007", code = " "),
                    list(nom = "U+2009", code = " "), list(nom = "U+3000", code = "　"),
                    list(nom = "U+200B", code = "​"), list(nom = "U+00AD", code = "­"))) {
    d_ <- modules_temoins(list(rapport = paste0("MENTIONS <- list(a = \"la table", cas_$code, "unique rendue\")")))
    verifier(sprintf("table unique construite par l'outil : espace Unicode %s entre les mots : relevée, échec, LC_ALL=%s (#565)", cas_$nom, loc_),
             echoue_tous(tu_lancer_(d_, "false", env = paste0("LC_ALL=", loc_)),
                         c("rapport.R:1 : « table unique »", "1 occurrence(s) relevée(s)")))
    unlink(d_, recursive = TRUE)
  }
  d_ <- modules_temoins(list(rapport = "MENTIONS <- list(a = \"la table unique　construite par l'outil\")"))
  verifier(sprintf("table unique construite par l'outil : exemption « construite par l'outil » à travers U+2009 et U+3000 : aucune occurrence, LC_ALL=%s (#565)", loc_),
           passe(tu_lancer_(d_, "false", env = paste0("LC_ALL=", loc_))))
  unlink(d_, recursive = TRUE)
}
# Préfixe des appels hors champ (#565, point 2) : seuls stop(), refuser(),
# hors() et les relais appelés sans préfixe, et stop() sous base:: ou base:::,
# écartent leurs chaînes ; pkg::stop(), x$stop(), pkg::refuser(), x$hors(),
# x$refus_plan(), et une définition de hors dont le corps appelle pkg::stop()
# n'écartent rien (avant : 0 occurrence, code de sortie 0, mesuré).
for (cas_ in list(
  list(nom = "x$stop()", fichiers = list(validation = "f <- function(obj) obj$stop(\"la table unique\")")),
  list(nom = "pkg::stop()", fichiers = list(validation = "f <- function() foo::stop(\"la table unique\")")),
  list(nom = "pkg::refuser()", fichiers = list(validation = "f <- function() foo::refuser(\"m\", \"m\", \"la table unique\")")),
  list(nom = "x$hors() sous un hors garde", fichiers = list(outils = "hors <- function(m) stop(m)",
                                                            validation = "f <- function(obj) obj$hors(\"la table unique\")")),
  list(nom = "hors défini par pkg::stop()", fichiers = list(outils = "hors <- function(m) foo::stop(m)",
                                                            validation = "f <- function() hors(\"la table unique\")")),
  list(nom = "x$refus_plan()", fichiers = list(validation = c("v <- function(obj) {", "  refus_plan <- function(motif, message) refuser(\"c\", motif, message)",
                                                              "  obj$refus_plan(\"m\", \"la table unique\")", "}")))
)) {
  d_ <- modules_temoins(cas_$fichiers)
  verifier(sprintf("table unique construite par l'outil : préfixe (%s) : chaîne relevée, échec (#565)", cas_$nom),
           echoue_tous(tu_lancer_(d_, "false"), c("« table unique »", "1 occurrence(s) relevée(s)")))
  unlink(d_, recursive = TRUE)
}
# Liaison de stop ou de refuser (#565, point 2) : affectation locale ou de
# premier niveau de stop, argument formel stop, affectation locale de refuser :
# écart nommé (fichier, ligne, nom), sans erreur R (avant : chaînes écartées,
# code de sortie 0, mesuré).
for (cas_ in list(
  list(nom = "stop local", code = c("f <- function() {", "  stop <- function(m) m", "  stop(\"la table unique\")", "}"), motif = "validation.R:2 (stop) : liaison de stop ou de refuser"),
  list(nom = "stop = au premier niveau", code = c("stop = function(m) m", "f <- function() stop(\"la table unique\")"), motif = "validation.R:1 (stop) : liaison de stop ou de refuser"),
  list(nom = "argument formel stop", code = "f <- function(stop) stop(\"la table unique\")", motif = "validation.R:1 (stop) : liaison de stop ou de refuser"),
  list(nom = "refuser local", code = c("f <- function() {", "  refuser <- function(...) ..3", "  refuser(\"m\", \"m\", \"la table unique\")", "}"),
       motif = "validation.R:2 (refuser) : liaison de stop ou de refuser")
)) {
  d_ <- modules_temoins(list(validation = cas_$code))
  r_ <- tu_lancer_(d_, "false")
  verifier(sprintf("table unique construite par l'outil : liaison de stop ou de refuser (%s) : échec nommé, sans erreur R (#565)", cas_$nom),
           if (isTRUE(echoue(r_, cas_$motif)) && !any(grepl("^Error|Execution halted", r_$sortie, useBytes = TRUE))) TRUE
           else paste(r_$sortie, collapse = " | "))
  unlink(d_, recursive = TRUE)
}
# Nom écrit en chaîne en membre gauche (#573) : "stop" <- ..., 'refuser' = ...,
# "\x73top" <- ... (échappement), `stop` <- ... (accents graves, constat 3
# de l'audit) lient le nom comme le symbole : écart nommé
# (avant : « 0 occurrence(s) relevée(s) … OK », code de sortie 0, mesuré) ;
# "hors" <- identity et `hors` <- identity masquent le hors garde de premier
# niveau : chaîne relevée
# (avant : écartée, 0 occurrence, code de sortie 0, mesuré) ; "refus_plan" <-
# function(...) stop(...) est une définition du relais, autre qu'un appel de
# refuser() : écart nommé, avec sa ligne (avant : « appelé mais non défini »,
# mesuré).
for (cas_ in list(
  list(nom = "\"stop\" <- local", fichiers = list(validation = c("f <- function() {", "  \"stop\" <- function(...) 1", "  stop(\"la table unique\")", "}")),
       motif = "validation.R:2 (stop) : liaison de stop ou de refuser"),
  list(nom = "'refuser' = au premier niveau", fichiers = list(validation = c("'refuser' = function(...) ..3", "f <- function() refuser(\"m\", \"m\", \"la table unique\")")),
       motif = "validation.R:1 (refuser) : liaison de stop ou de refuser"),
  list(nom = "\"\\x73top\" <- local", fichiers = list(validation = c("f <- function() {", "  \"\\x73top\" <- function(...) 1", "  stop(\"la table unique\")", "}")),
       motif = "validation.R:2 (stop) : liaison de stop ou de refuser"),
  list(nom = "\"hors\" <- identity dans la fonction",
       fichiers = list(outils = "hors <- function(q) stop(q)",
                       validation = c("f <- function(x) {", "  \"hors\" <- identity", "  hors(\"la table unique\")", "}")),
       motif = "validation.R:3 : « table unique »"),
  list(nom = "`stop` <- local", fichiers = list(validation = c("f <- function() {", "  `stop` <- function(...) 1", "  stop(\"la table unique\")", "}")),
       motif = "validation.R:2 (stop) : liaison de stop ou de refuser"),
  list(nom = "`hors` <- identity dans la fonction",
       fichiers = list(outils = "hors <- function(q) stop(q)",
                       validation = c("f <- function(x) {", "  `hors` <- identity", "  hors(\"la table unique\")", "}")),
       motif = "validation.R:3 : « table unique »"),
  list(nom = "\"refus_plan\" <- défini autrement",
       fichiers = list(construire_table = c("\"refus_plan\" <- function(motif, message) stop(message)", "f <- function() refus_plan(\"m\", \"x\")")),
       motif = "relais refus_plan() appelé mais défini autrement que comme un appel de refuser() : construire_table.R:1")
)) {
  d_ <- modules_temoins(cas_$fichiers)
  r_ <- tu_lancer_(d_, "false")
  verifier(sprintf("table unique construite par l'outil : nom écrit en chaîne ou entre accents graves (%s) : échec nommé, sans erreur R (#573)", cas_$nom),
           if (isTRUE(echoue(r_, cas_$motif)) && !any(grepl("^Error|Execution halted", r_$sortie, useBytes = TRUE))) TRUE
           else paste(r_$sortie, collapse = " | "))
  unlink(d_, recursive = TRUE)
}
# Négatifs (#573, audit de la reprise, constat 1) : une chaîne d'une autre
# valeur en membre gauche ne lie pas le nom suivi. "autre" <- ... : aucune
# liaison relevée, succès ; "autre" <- function(motif, message) refuser(...)
# ne définit pas refus_plan : « appelé mais non défini ». Sans la comparaison
# de la valeur au nom, les deux témoins échouent (mutation tuée, mesuré).
d_ <- modules_temoins(list(validation = c("f <- function() {", "  \"autre\" <- function(...) 1",
                                          "  refuser(\"m\", \"m\", \"la table unique construite par l'outil\")", "}")))
r_ <- tu_lancer_(d_, "false")
verifier("table unique construite par l'outil : chaîne d'une autre valeur en membre gauche (\"autre\" <- ...) : aucune liaison relevée, succès (#573)",
         if (isTRUE(passe(r_)) && !any(grepl("liaison de stop ou de refuser", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
d_ <- modules_temoins(list(construire_table = c("\"autre\" <- function(motif, message) refuser(motif, message)",
                                                "f <- function() refus_plan(\"m\", \"x\")")))
r_ <- tu_lancer_(d_, "false")
verifier("table unique construite par l'outil : \"autre\" <- function(...) refuser(...) ne définit pas refus_plan : « appelé mais non défini », sans erreur R (#573)",
         if (isTRUE(echoue(r_, "relais refus_plan() appelé mais non défini dans le dossier")) &&
             !any(grepl("^Error|Execution halted", r_$sortie, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
# Définition de refuser (#565, reprise après l'audit, constat 1) : une seule
# affectation de premier niveau, dans outils.R ; une affectation de premier
# niveau dans un autre fichier, ou une seconde dans outils.R : écart nommé
# (avant la reprise : chaînes écartées, code de sortie 0, mesuré).
for (cas_ in list(
  list(nom = "premier niveau d'un autre fichier",
       fichiers = list(outils = "refuser <- function(module, motif, message) stop(message)",
                       rapport = c("refuser <- function(...) ..3", "M <- refuser(\"m\", \"m\", \"la table unique\")")),
       motif = "rapport.R:1 (refuser) : liaison de stop ou de refuser"),
  list(nom = "seconde définition dans outils.R",
       fichiers = list(outils = c("refuser <- function(module, motif, message) stop(message)", "refuser <- function(...) ..3",
                                  "M <- refuser(\"m\", \"m\", \"la table unique\")")),
       motif = "outils.R:2 (refuser) : liaison de stop ou de refuser")
)) {
  d_ <- modules_temoins(cas_$fichiers)
  r_ <- tu_lancer_(d_, "false")
  verifier(sprintf("table unique construite par l'outil : définition de refuser (%s) : échec nommé, sans erreur R (#565)", cas_$nom),
           if (isTRUE(echoue(r_, cas_$motif)) && !any(grepl("^Error|Execution halted", r_$sortie, useBytes = TRUE))) TRUE
           else paste(r_$sortie, collapse = " | "))
  unlink(d_, recursive = TRUE)
}
# Positif : o$stop <- ..., o@stop <- ... et o$refuser = ... ne lient ni stop
# ni refuser (avant la reprise : o$stop <- 1 relevé, mesuré par l'audit).
d_ <- modules_temoins(list(validation = c("f <- function(o) {", "  o$stop <- 1", "  o@stop <- 2", "  o$refuser = 3", "  o", "}")))
verifier("table unique construite par l'outil : o$stop <-, o@stop <-, o$refuser = : aucune liaison relevée, succès (#565)",
         passe(tu_lancer_(d_, "false")))
unlink(d_, recursive = TRUE)
# Positif : base::stop(), base:::stop(), hors défini par base::stop(),
# refuser() défini au premier niveau et appelé sans préfixe : chaînes écartées,
# aucune liaison relevée.
d_ <- modules_temoins(list(
  outils = "refuser <- function(module, motif, message) base::stop(message)",
  validation = c("f <- function() {", "  base::stop(\"la table unique\")", "  base:::stop(\"tables uniques\")",
                 "  refuser(\"m\", \"m\", \"la table unique\")", "  hors <- function(q) base::stop(q)", "  hors(\"table unique\")", "}")))
r_ <- tu_lancer_(d_, "false")
verifier("table unique construite par l'outil : préfixe base:: et base::: de stop(), refuser() de premier niveau : chaînes écartées, succès (#565)",
         if (r_$statut == 0L && any(grepl("0 occurrence(s) relevée(s)", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
# Composition des textes de statut de #557 (contrainte de l'étape (3) de B62) :
# texte_moteur(sprintf(paste(...), c("superieure", "inferieure"))), le groupe
# « table unique construite par l'outil » jamais coupé entre deux chaînes :
# admis ; la même composition avec « table unique » seul : relevée.
statut_ <- function(designation)
  c("STATUTS_UNIQUE_COHERENCE <- list(",
    "  U0 = texte_moteur(sprintf(paste(\"Âge où la table est %s à la table de comparaison,\",",
    paste0("                                   \"dans la ", designation, " (x$table), pour le segment\"),"),
    "                             c(\"superieure\", \"inferieure\"))))")
d_ <- modules_temoins(list(validation = statut_("table unique construite par l'outil")))
verifier("table unique construite par l'outil : composition texte_moteur(sprintf(paste(...), c(...))) avec « table unique construite par l'outil » : aucune occurrence (#557, #558)", {
  r_ <- tu_lancer_(d_, "false")
  if (r_$statut == 0L && any(grepl("0 occurrence(s) relevée(s)", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
  else paste(r_$sortie, collapse = " | ")
})
unlink(d_, recursive = TRUE)
d_ <- modules_temoins(list(validation = statut_("table unique")))
verifier("table unique construite par l'outil : même composition avec « table unique » seul : relevée, échec (#557, #558)",
         echoue_tous(tu_lancer_(d_, "false"), c("validation.R:2 : « table unique » sans « construite par l'outil », dans STATUTS_UNIQUE_COHERENCE",
                                                 "1 occurrence(s) relevée(s)")))
unlink(d_, recursive = TRUE)
# Même composition, « table unique » et « construite par l'outil » coupés
# entre deux morceaux joints par l'espace de paste() : admise (suggestion
# d'audit, #558).
d_ <- modules_temoins(list(validation = c(
  "STATUTS_UNIQUE_COHERENCE <- list(",
  "  U0 = texte_moteur(sprintf(paste(\"Âge où la table est %s à la table de comparaison, dans la table unique\",",
  "                                   \"construite par l'outil (x$table), pour le segment\"),",
  "                             c(\"superieure\", \"inferieure\"))))")))
verifier("table unique construite par l'outil : composition coupée entre « table unique » et « construite par l'outil » (espace de paste()) : aucune occurrence (#557, #558)", {
  r_ <- tu_lancer_(d_, "false")
  if (r_$statut == 0L && any(grepl("0 occurrence(s) relevée(s)", r_$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
  else paste(r_$sortie, collapse = " | ")
})
unlink(d_, recursive = TRUE)
rm(statut_)
# Exceptions : couverture par extrait, extrait qui ne contient pas l'occurrence,
# autre fonction (périmée), ligne en double, ligne sans décision.
d_ <- modules_temoins(list(rapport = c("MENTIONS <- list(a = paste(\"Sous une table unique par\", \"combinaison, la table unique\"))")))
e_ <- tu_exceptions_("rapport.R,MENTIONS,Sous une table unique par,configuration,voie A,décision")
verifier("table unique construite par l'outil : une exception couvre l'occurrence comprise dans son extrait, pas l'autre occurrence du texte",
         echoue_tous(tu_lancer_(d_, "false", e_), c("2 occurrence(s) relevée(s), dont 1 couverte(s)", "rapport.R:1 : « table unique »")))
e2_ <- tu_exceptions_(c("rapport.R,MENTIONS,Sous une table unique par,configuration,voie A,décision",
                        "rapport.R,MENTIONS,\"combinaison, la table unique\",configuration,voie A,décision"))
verifier("table unique construite par l'outil : deux exceptions couvrent les deux occurrences : succès",
         passe(tu_lancer_(d_, "false", e2_)))
e3_ <- tu_exceptions_("rapport.R,AUTRE,Sous une table unique par,configuration,voie A,décision")
verifier("table unique construite par l'outil : une exception d'une autre fonction ne couvre pas, et elle est périmée",
         echoue_tous(tu_lancer_(d_, "false", e3_), c("rapport.R:1 :", "exception périmée (aucune occurrence couverte) : rapport.R, AUTRE,")))
e4_ <- tu_exceptions_(c("rapport.R,MENTIONS,Sous une table unique par,configuration,voie A,décision",
                        "rapport.R,MENTIONS,Sous une table unique par,configuration,doublon,décision"))
verifier("table unique construite par l'outil : ligne d'exception en double : échec",
         echoue(tu_lancer_(d_, "false", e4_), "ligne en double, ou sans extrait, motif ou décision"))
e5_ <- tu_exceptions_("rapport.R,MENTIONS,Sous une table unique par,configuration,voie A,")
verifier("table unique construite par l'outil : ligne d'exception sans décision : échec",
         echoue(tu_lancer_(d_, "false", e5_), "ligne en double, ou sans extrait, motif ou décision"))
unlink(c(d_, e_, e2_, e3_, e4_, e5_), recursive = TRUE)
# Contrôle vide, dossier absent, fichier qui ne s'analyse pas, locale C.
d_ <- tempfile("R_vide_"); dir.create(d_)
verifier("table unique construite par l'outil : dossier sans fichier R : contrôle vide, échec",
         echoue(tu_lancer_(d_, "false"), "aucun fichier R lu"))
unlink(d_, recursive = TRUE)
verifier("table unique construite par l'outil : dossier absent : échec",
         echoue(tu_lancer_(tempfile("R_absent_"), "false"), "dossier absent"))
d_ <- modules_temoins(list(casse = "x <- (1"))
verifier("table unique construite par l'outil : fichier qui ne s'analyse pas : échec nommé (lecture impossible)",
         echoue(tu_lancer_(d_, "false"), "casse.R : lecture impossible"))
unlink(d_, recursive = TRUE)
d_ <- modules_temoins(list(rapport = c("t <- \"Tête consignée : état\"", "m <- \"état de la table unique\"")))
r_ <- tu_lancer_(d_, "false", env = "LC_ALL=C")
verifier("table unique construite par l'outil : sous LC_ALL=C, un fichier à chaîne non ASCII est lu et l'occurrence relevée, sans avertissement",
         if (r_$statut == 1L && any(grepl("rapport.R:2 :", r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
             !any(grepl("Warning|Avertissement|unable to translate", r_$sortie, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(d_, recursive = TRUE)
# Message d'une exception périmée sous LC_ALL=C : la fonction non ASCII (CSV lu en
# UTF-8, marqué) est écrite en clair (octets UTF-8), non traduite en « <U+00E9> »
# par sprintf() ; comparaison en octets.
d_ <- modules_temoins(list(rapport = "x <- 1"))
e_ <- tu_exceptions_("rapport.R,générer,un extrait,configuration,voie A,décision")
r_ <- tu_lancer_(d_, "false", e_, env = "LC_ALL=C")
verifier("table unique construite par l'outil : sous LC_ALL=C, le message d'une exception périmée à fonction non ASCII est écrit en clair (octets UTF-8), sans avertissement",
         if (r_$statut == 1L &&
             any(grepl(enc2utf8("exception périmée (aucune occurrence couverte) : rapport.R, générer, "),
                       r_$sortie, fixed = TRUE, useBytes = TRUE)) &&
             !any(grepl("<U+|<c3>|Warning|Avertissement|unable to translate", r_$sortie, useBytes = TRUE))) TRUE
         else paste(r_$sortie, collapse = " | "))
unlink(c(d_, e_, tu_vide_), recursive = TRUE)
rm(tu_exceptions_, tu_vide_, tu_lancer_, tu_annotation_)

# --- littéraux non ASCII écrits et échappés mêlés (#572 ; #533, point (a)) -----
# Témoins écrits en ASCII : « @ » devient « é » écrit (octets UTF-8) à
# l'écriture du fichier, « \\u00e8 » est l'échappement \u00e8 du source.
lm_temoins_ <- function(fichiers) modules_temoins(lapply(fichiers, function(l) gsub("@", "\u00e9", l, fixed = TRUE)))
verifier("littéraux mêlés : passe sur R/ du dépôt",
         passe(controle("litteraux_mixtes.R")))
r_ <- controle("litteraux_mixtes.R", env = c(ENV_CONTROLES, "LC_ALL=C"))
verifier("littéraux mêlés : passe sur R/ du dépôt sous LC_ALL=C, sans avertissement, mêmes décomptes qu'en UTF-8",
         if (r_$statut == 0L && !any(grepl("Warning|Avertissement|unable to translate", r_$sortie, useBytes = TRUE)) &&
             identical(r_$sortie[2L], controle("litteraux_mixtes.R")$sortie[2L])) TRUE
         else paste(r_$sortie, collapse = " | "))
lm_ecarts_ <- list(
  a_chaine = c("x <- 1", "m <- \"@\\u00e8\""),
  b_paste = c("m <- paste(\"%s : objet modifi\\u00e9\",", "           \"l'empreinte du r@sultat\")"),
  b_paste0_if = "m <- paste0(\"\\u00e8\", if (k) \"@\" else \"\")",
  b_c = "m <- paste(c(\"@\", (\"\\u00e8\")), collapse = \" \")",
  b_sprintf = "m <- sprintf(\"@ %s\", \"\\u00e8\")",
  b_formuler = "m <- formuler(\"\\u00e8 %s\", \"@\")",
  b_stop = "f <- function() stop(\"@\", \"\\u00e8\", call. = FALSE)",
  b_paragraphe = "p <- paragraphe(\"@\", \"\\u00e8\")",
  b_gettextf = "m <- gettextf(\"@ %s\", \"\\u00e8\")",
  b_warning = "f <- function() warning(\"@\", \"\\u00e8\", call. = FALSE)",
  b_message = "f <- function() message(\"@\", \"\\u00e8\")",
  b_element_liste = "e <- element_liste(\"@\", \"\\u00e8\")",
  a_dans_paste = "m <- paste(\"a\", \"@\\u00e8\")",
  b_formuler_paste = "m <- formuler(paste(\"\\u00e8 %s\"), \"@\")",
  b_stop_paste = "f <- function() stop(paste(\"@\"), \"\\u00e8\", call. = FALSE)",
  b_sprintf_paste0 = "m <- sprintf(paste0(\"\\u00e8 %s\"), \"@\")",
  b_paste_une_fois = "m <- formuler(paste(\"\\u00e8 %s\", \"@\"), \"@\")",
  ab_paste_a = "m <- formuler(paste(\"@\\u00e8\", \"\\u00e8 %s\"), \"@\")")
lm_lignes_ <- c(a_chaine = "a_chaine.R:2 : (a)", b_paste = "b_paste.R:2 : (b)", b_paste0_if = "b_paste0_if.R:1 : (b)",
                b_c = "b_c.R:1 : (b)", b_sprintf = "b_sprintf.R:1 : (b) appel qui joint une cha\u00eene non ASCII \u00e9crite et une cha\u00eene \u00e9chapp\u00e9e, sprintf()",
                b_formuler = "b_formuler.R:1 : (b)", b_stop = "b_stop.R:1 : (b)", b_paragraphe = "b_paragraphe.R:1 : (b)",
                b_gettextf = "b_gettextf.R:1 : (b)", b_warning = "b_warning.R:1 : (b)", b_message = "b_message.R:1 : (b)",
                b_element_liste = "b_element_liste.R:1 : (b)", a_dans_paste = "a_dans_paste.R:1 : (a)",
                b_formuler_paste = "b_formuler_paste.R:1 : (b) appel qui joint une cha\u00eene non ASCII \u00e9crite et une cha\u00eene \u00e9chapp\u00e9e, formuler()",
                b_stop_paste = "b_stop_paste.R:1 : (b) appel qui joint une cha\u00eene non ASCII \u00e9crite et une cha\u00eene \u00e9chapp\u00e9e, stop()",
                b_sprintf_paste0 = "b_sprintf_paste0.R:1 : (b) appel qui joint une cha\u00eene non ASCII \u00e9crite et une cha\u00eene \u00e9chapp\u00e9e, sprintf()",
                b_paste_une_fois = "b_paste_une_fois.R:1 : (b) appel qui joint une cha\u00eene non ASCII \u00e9crite et une cha\u00eene \u00e9chapp\u00e9e, paste()",
                ab_paste_a_a = "ab_paste_a.R:1 : (a)",
                ab_paste_a_b = "ab_paste_a.R:1 : (b) appel qui joint une cha\u00eene non ASCII \u00e9crite et une cha\u00eene \u00e9chapp\u00e9e, formuler()")
# Une ligne attendue par écart : ab_paste_a en produit deux, (a) et (b).
d_ <- lm_temoins_(lm_ecarts_)
for (env_ in list(ENV_CONTROLES, c(ENV_CONTROLES, "LC_ALL=C")))
  verifier(sprintf("littéraux mêlés : chaque motif témoin relevé à sa ligne, %d écarts (chaîne unique, seule ou dans paste() et relevée une fois ; paste(), paste0() à travers if, c() à travers ( ), sprintf(), gettextf(), formuler(), stop(), warning(), message(), paragraphe(), element_liste() ; paste() ou paste0() intérieur comparé aux autres arguments de formuler(), stop(), sprintf(), et relevé une fois s'il est mêlé à lui seul, sa chaîne relevée en (a) écartée avant)%s",
                   length(lm_lignes_), if (length(env_) > length(ENV_CONTROLES)) ", sous LC_ALL=C" else ""),
           { r_ <- controle("litteraux_mixtes.R", shQuote(d_), env = env_)
             e_ <- echoue_tous(r_, enc2utf8(unname(lm_lignes_)))
             if (!isTRUE(e_)) e_ else if (sum(startsWith(r_$sortie, "  ECHEC : ")) != length(lm_lignes_))
               paste("nombre d'écarts :", paste(r_$sortie, collapse = " | ")) else TRUE })
verifier("littéraux mêlés : témoin sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("litteraux_mixtes.R", shQuote(d_)))
unlink(d_, recursive = TRUE)
d_ <- lm_temoins_(list(
  ecrits = "m <- paste(\"@ %s\", \"@\")",
  echappes = "m <- paste(\"\\u00e9\", \"\\u00e8\")",
  imbrique = "m <- formuler(paste(\"@ %s\"), formuler(\"\\u00e8\"))",
  barre_doublee = "m <- paste(\"@\", \"\\\\u00e8\")",
  brute = "m <- paste(\"@\", r\"(\\u00e8)\")",
  commentaire = c("# @ \\u00e8", "m <- paste(\"@\") # \\u00e8"),
  hors_jointes = "m <- list(\"@\", \"\\u00e8\")"))
verifier("littéraux mêlés : passe sur les cas propres (tout écrit, tout échappé, formuler() imbriqué, barre oblique doublée, chaîne brute, commentaire, list())",
         passe(controle("litteraux_mixtes.R", shQuote(d_))))
unlink(d_, recursive = TRUE)
d_ <- tempfile("R_vide_"); dir.create(d_)
verifier("littéraux mêlés : dossier sans fichier R : contrôle vide, échec",
         echoue(controle("litteraux_mixtes.R", shQuote(d_)), "contrôle vide"))
unlink(d_, recursive = TRUE)
rm(lm_temoins_, lm_ecarts_, lm_lignes_, r_)

# --- littéraux à caractère hors latin-1 écrit (#594) ---------------------------
# Témoins écrits en ASCII : « @ » devient « … » (U+2026) écrit, en octets UTF-8, à
# l'écriture du fichier ; « % » devient le point de code nommé par le cas.
verifier("littéraux hors latin-1 : passe sur R/ du dépôt",
         passe(controle("litteraux_hors_latin1.R")))
r_ <- controle("litteraux_hors_latin1.R", env = c(ENV_CONTROLES, "LC_ALL=C"))
verifier("littéraux hors latin-1 : passe sur R/ du dépôt sous LC_ALL=C, sans avertissement, mêmes décomptes qu'en UTF-8",
         if (r_$statut == 0L && !any(grepl("Warning|Avertissement|unable to translate", r_$sortie, useBytes = TRUE)) &&
             identical(r_$sortie[2L], controle("litteraux_hors_latin1.R")$sortie[2L])) TRUE
         else paste(r_$sortie, collapse = " | "))
lh_temoins_ <- function(fichiers) modules_temoins(lapply(fichiers, function(l) gsub("@", "\u2026", l, fixed = TRUE)))
lh_ecarts_ <- list(
  simple = c("x <- 1", "m <- \"@\""),
  suite = c("m <- \"une", "deux @", "trois\""),
  apostrophes = "m <- 'a @ b'",
  brute = "m <- r\"(@)\"",
  nom = "m <- c(\"a@\" = 1)",
  seuil = "m <- \"\u0100\"",
  hors_plan = "m <- \"\U0001d6fc\"",
  deux_caracteres = "m <- paste(\"\u221a @ @\", \"b\")",
  deux_litteraux = "m <- paste(\"@\", \"@\")",
  melange = "m <- \"\u00e9 @\"",
  melange_suite = c("m <- \"\u00e9", "@\""))
lh_ligne_ <- function(fichier, ligne, ...) {
  cp <- c(...)
  paste0(fichier, ".R:", ligne, " : litt\u00e9ral \u00e0 caract\u00e8re hors latin-1 \u00e9crit, ",
         paste(vapply(cp, function(k) sprintf("U+%04X \u00ab %s \u00bb", k, intToUtf8(k)), ""), collapse = ", "))
}
lh_attendus_ <- c(lh_ligne_("simple", 2L, 0x2026L), lh_ligne_("suite", 2L, 0x2026L), lh_ligne_("apostrophes", 1L, 0x2026L),
                  lh_ligne_("brute", 1L, 0x2026L), lh_ligne_("nom", 1L, 0x2026L), lh_ligne_("seuil", 1L, 0x100L),
                  lh_ligne_("hors_plan", 1L, 0x1d6fcL), lh_ligne_("deux_caracteres", 1L, 0x221aL, 0x2026L),
                  lh_ligne_("deux_litteraux", 1L, 0x2026L), lh_ligne_("melange", 1L, 0x2026L),
                  lh_ligne_("melange_suite", 2L, 0x2026L))
d_ <- lh_temoins_(lh_ecarts_)
# Lignes « ECHEC : » comparées en entier et en octets (toute session) ; le témoin
# à deux littéraux sur une ligne en donne deux identiques.
lh_octets_ <- function(x) sort(vapply(x, function(s) paste(charToRaw(s), collapse = ""), "", USE.NAMES = FALSE),
                               method = "radix")
lh_lignes_ <- lh_octets_(enc2utf8(paste0("  ECHEC : ", c(lh_attendus_, lh_ligne_("deux_litteraux", 1L, 0x2026L)))))
for (env_ in list(ENV_CONTROLES, c(ENV_CONTROLES, "LC_ALL=C")))
  verifier(sprintf("littéraux hors latin-1 : chaque témoin relevé à sa ligne avec ses caractères, une ligne par littéral (chaîne sur plusieurs lignes, apostrophes, chaîne brute, nom d'argument, U+0100, plan supplémentaire, latin-1 et hors latin-1 mêlés)%s",
                   if (length(env_) > length(ENV_CONTROLES)) ", sous LC_ALL=C" else ""),
           { r_ <- controle("litteraux_hors_latin1.R", shQuote(d_), env = env_)
             if (r_$statut != 0L && identical(lh_octets_(r_$sortie[startsWith(r_$sortie, "  ECHEC : ")]), lh_lignes_)) TRUE
             else paste("code", r_$statut, "|", paste(r_$sortie, collapse = " | ")) })
verifier("littéraux hors latin-1 : témoin sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("litteraux_hors_latin1.R", shQuote(d_)))
unlink(d_, recursive = TRUE)
d_ <- lh_temoins_(list(
  echappes = "m <- paste(\"\\u2026\", \"\\u{2212}\", \"\\U0001d6fc\")",
  latin1 = "m <- c(\"\u00e9\", \"\u00ab \u00b2 \u00bb\", \"\u00ff\")",
  commentaire = c("# \"@\"", "m <- \"a\" # @")))
verifier("littéraux hors latin-1 : passe sur les cas admis (échappements \\u et \\U, caractères de latin-1 jusqu'à U+00FF, commentaire)",
         passe(controle("litteraux_hors_latin1.R", shQuote(d_))))
unlink(d_, recursive = TRUE)
# Fichiers illisibles : octet latin-1 (non UTF-8), marqueur interne du script, syntaxe.
d_ <- modules_temoins(list(syntaxe = "x <- (1", marqueur = paste0("m <- \"", "QNONASCII", "Q_8230_\"")))
writeBin(c(charToRaw("m <- \""), as.raw(0xe9), charToRaw("\"\n")), file.path(d_, "octets.R"))
verifier("littéraux hors latin-1 : fichier non UTF-8, marqueur interne ou syntaxe : échec nommé (illisible)",
         echoue_tous(controle("litteraux_hors_latin1.R", shQuote(d_)),
                     enc2utf8(c("octets.R : illisible (octets non UTF-8)", "marqueur.R : illisible (le texte contient le marqueur",
                                "syntaxe.R : illisible"))))
unlink(d_, recursive = TRUE)
d_ <- tempfile("R_vide_"); dir.create(d_)
verifier("littéraux hors latin-1 : dossier sans fichier R : contrôle vide, échec",
         echoue(controle("litteraux_hors_latin1.R", shQuote(d_)), "contrôle vide"))
unlink(d_, recursive = TRUE)
rm(lh_temoins_, lh_ecarts_, lh_ligne_, lh_attendus_, lh_octets_, lh_lignes_, r_)
