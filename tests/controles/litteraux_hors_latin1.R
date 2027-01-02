# -----------------------------------------------------------------------------
#  tests/controles/litteraux_hors_latin1.R : aucun caractère hors latin-1 écrit
#  dans un littéral de chaîne de R/ (issue #594 ; #533, point (b), fondue dans
#  #594, décision du mainteneur du 18/12/2026)
#
#  Pourquoi : DESCRIPTION déclare « Encoding: UTF-8 » ; installé sous une locale
#  latin-1, chaque fichier de R/ est réencodé en latin-1 avant d'être lu, et un
#  caractère sans équivalent (« … » U+2026, « − » U+2212, « α », « √ », « œ »)
#  devient le texte « <e2><80><a6> » (rapport figé de R29, corrigé par df6a6e6 ;
#  rapports de suivi de R37 à R39, #594). Les batteries, qui installent sous
#  UTF-8, ne le voient pas, et tests/controles/locale_latin1.R ne le voit que si
#  un plan de référence produit le texte. Correction attendue : écrire le
#  littéral en échappements \u (et tous les littéraux qui lui sont joints :
#  tests/controles/litteraux_mixtes.R).
#
#  Méthode : chaque *.R du dossier est lu en octets UTF-8 (validUTF8(), sinon
#  écart) ; chaque caractère non ASCII y est remplacé par un marqueur ASCII qui
#  porte son point de code (MARQUEUR_NON_ASCII de
#  tests/controles/lecture_utf8.R), puis le texte est analysé par
#  parse(keep.source = TRUE) : l'analyse ne dépend pas de la locale. Seul le
#  texte source des jetons STR_CONST est examiné (getParseText(), entier ;
#  jamais un commentaire ; une chaîne brute comprise). Un écart par littéral :
#  fichier:ligne (ligne du premier caractère fautif) et les caractères de point
#  de code supérieur à U+00FF. Un échappement \u est de l'ASCII : il n'est pas
#  concerné (ADR 0007, point 9.3).
#
#  Limites :
#    L1 : un nom entre accents graves, un symbole nu ou un opérateur (%…%) ne
#         sont pas des littéraux de chaîne et ne sont pas lus ;
#    L2 : une chaîne formée d'octets (échappement \x ou octal,
#         rawToChar(as.raw())) ou de points de code (intToUtf8()) n'écrit aucun
#         caractère non ASCII : elle n'est pas vue ;
#    L3 : un caractère de latin-1 (é, «, ²) est admis : sa lecture sous
#         latin-1 est l'affaire de tests/controles/locale_latin1.R, qui n'éprouve
#         aucun refus de construction et reste vert alors que TYPES_ADMIS,
#         LIBELLES_MOTIFS et RAISONS_REFUS_PONDERATION (Encoding<- sur des
#         octets latin-1) y sont altérées (mesuré) ;
#    L4 : app/ et tests/ ne sont pas lus (#594, hors périmètre).
#
#  Usage : Rscript tests/controles/litteraux_hors_latin1.R [dossier R/]
#  Sans argument : R/ à la racine du dépôt. Un écart par ligne ; code de
#  sortie 1 en cas d'écart, ou si aucun fichier n'est lu (contrôle vide), 0
#  sinon. Sourcé (tests), le fichier ne fait que définir ses fonctions.
# -----------------------------------------------------------------------------

# Lecture d'un fichier R en UTF-8 quelle que soit la locale (#206, #213) :
# analyser_fichier() et ses auxiliaires (source_ascii(), controler_non_ascii()...)
# sont dans tests/controles/lecture_utf8.R, chargé ici dans l'environnement du
# script (#228), où la description complète de la lecture se lit.
local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  d <- c(if (length(f)) c(dirname(f[1L]), file.path(dirname(f[1L]), "controles")),
         if (exists("RACINE")) file.path(RACINE, "tests", "controles"),
         file.path("tests", "controles"))
  p <- file.path(d, "lecture_utf8.R")
  p <- p[file.exists(p)]
  if (!length(p)) stop("lecture_utf8.R introuvable (à côté du script, ou tests/controles du répertoire courant)", call. = FALSE)
  sys.source(p[1L], envir = parent.env(environment()))
})

# Caractère de point de code cp, en octets UTF-8 sans marque : joint aux
# littéraux du script, il s'écrit tel quel même sous la locale C.
caractere <- function(cp) {
  x <- intToUtf8(cp)
  Encoding(x) <- "unknown"
  x
}

# Écarts d'un fichier : data.frame (ligne, caracteres), un par littéral fautif,
# et le nombre de littéraux lus.
analyser_litteraux <- function(chemin) {
  l <- readLines(chemin, encoding = "UTF-8", warn = FALSE)
  if (!all(validUTF8(l))) stop("octets non UTF-8", call. = FALSE)
  if (any(grepl(MARQUEUR_NON_ASCII, l, fixed = TRUE, useBytes = TRUE)))
    stop("le texte contient le marqueur interne ", MARQUEUR_NON_ASCII, call. = FALSE)
  ex <- parse(text = remplacer_non_ascii(l, function(cp) paste0(MARQUEUR_NON_ASCII, "_", cp, "_")), keep.source = TRUE)
  ecarts <- data.frame(ligne = integer(0), caracteres = character(0), stringsAsFactors = FALSE)
  pd <- utils::getParseData(ex, includeText = NA)
  s <- if (is.null(pd)) NULL else pd[pd$token == "STR_CONST", , drop = FALSE]
  if (is.null(s) || !nrow(s)) return(list(chaines = 0L, ecarts = ecarts))
  s <- s[order(s$line1, s$col1), , drop = FALSE]
  texte <- utils::getParseText(pd, s$id)
  motif <- paste0(MARQUEUR_NON_ASCII, "_[0-9]+_")
  for (i in seq_along(texte)) {
    pos <- gregexpr(motif, texte[i])[[1L]]
    if (pos[1L] < 0L) next
    m <- regmatches(texte[i], list(pos))[[1L]]
    cp <- as.integer(sub("_$", "", sub(paste0("^", MARQUEUR_NON_ASCII, "_"), "", m)))
    hors <- cp > 255L
    if (!any(hors)) next
    avant <- substr(texte[i], 1L, pos[hors][1L])
    ligne <- s$line1[i] + sum(charToRaw(avant) == as.raw(10L))
    noms <- vapply(unique(cp[hors]), function(k) sprintf("U+%04X « %s »", k, caractere(k)), "")
    ecarts[nrow(ecarts) + 1L, ] <- list(ligne, paste(noms, collapse = ", "))
  }
  list(chaines = length(texte), ecarts = ecarts)
}

analyser <- function(dossier) {
  fichiers <- sort(list.files(dossier, pattern = "\\.[Rr]$", full.names = TRUE))
  compte <- c(fichiers = length(fichiers), chaines = 0L)
  ecarts <- character(0)
  if (!length(fichiers)) return(list(ecarts = sprintf("aucun fichier R dans %s (contrôle vide)", dossier), compte = compte))
  for (f in fichiers) {
    fichier <- basename(f)
    a <- tryCatch(analyser_litteraux(f), error = function(e) e)
    if (inherits(a, "error")) { ecarts <- c(ecarts, sprintf("%s : illisible (%s)", fichier, conditionMessage(a))); next }
    compte[["chaines"]] <- compte[["chaines"]] + a$chaines
    ecarts <- c(ecarts, sprintf("%s:%d : littéral à caractère hors latin-1 écrit, %s",
                                rep(fichier, nrow(a$ecarts)), a$ecarts$ligne, a$ecarts$caracteres))
  }
  list(ecarts = ecarts, compte = compte)
}

principal <- function(args = commandArgs(trailingOnly = TRUE)) {
  script <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  racine <- dirname(dirname(dirname(normalizePath(script))))
  dossier <- if (length(args) >= 1L) args[1L] else file.path(racine, "R")
  cat("Littéraux à caractère hors latin-1 écrit (#594) :", dossier, "\n")
  r <- analyser(dossier)
  cat(sprintf("  %d fichier(s) ; %d chaîne(s) examinée(s) ; %d écart(s)\n",
              r$compte[["fichiers"]], r$compte[["chaines"]], length(r$ecarts)))
  if (length(r$ecarts)) {
    cat(paste0("  ECHEC : ", r$ecarts, "\n"), sep = "")
    if (identical(Sys.getenv("GITHUB_ACTIONS"), "true"))
      cat("::error title=Littéraux hors latin-1::", paste(r$ecarts, collapse = " ; "), "\n", sep = "")
    quit(save = "no", status = 1L)
  }
  cat("  OK : tout caractère non ASCII écrit dans un littéral a un équivalent en latin-1.\n")
  invisible(TRUE)
}

if (sys.nframe() == 0L) principal()
