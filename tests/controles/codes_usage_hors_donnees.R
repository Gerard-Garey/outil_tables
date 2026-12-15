# -----------------------------------------------------------------------------
#  tests/controles/codes_usage_hors_donnees.R : aucun littéral de code d'usage
#  (« best_estimate », « tarification », « provisions_comptes_sociaux ») dans
#  R/, hors de R/donnees.R (issue #554 ; ADR 0024, point 6.2 ; #530, #552)
#
#  Pourquoi : R/donnees.R porte la liste fermée USAGES_DECLARES et les
#  prédicats d'appartenance à l'usage déclaré (usage_comprend_best_estimate(),
#  usage_comprend_tarification()) que les modules appellent. Un code d'usage
#  écrit ailleurs (« "tarification" %in% usage ») contourne le prédicat et
#  disperse la liste fermée. Ce contrôle l'interdit (principe 7 des workflows :
#  un contrôle récurrent est un script).
#
#  Méthode : chaque *.R du dossier R/ (hors donnees.R, PROPRIETAIRE) est lu par
#  parse(keep.source = TRUE), en UTF-8 quelle que soit la locale
#  (analyser_fichier(), #213) ; les jetons STR_CONST de getParseData() sont
#  relevés (seul le code est lu, jamais un commentaire), et l'un d'eux est un
#  écart si la valeur de la chaîne est exactement l'un des trois codes. Les
#  guillemets simples, doubles et les chaînes brutes sont reconnus.
#
#  Limites (faux négatifs, écartés avec leur raison) : un code construit à
#  l'exécution (paste0("tarif", "ication")) ; un code lu dans une variable ou
#  une constante (USAGES_DECLARES[2L]) ; un code écrit comme nom d'argument ou
#  d'élément (jeton SYMBOL_SUB, non STR_CONST : switch(u, best_estimate = 1, 2),
#  c(tarification = ...), symbole entre accents graves) ; une chaîne qui
#  contient un code parmi d'autres (« best_estimate, tarification » : message,
#  non un code, et marge_usage_best_estimate, identifiant d'un avertissement,
#  n'est pas un code d'usage) ; les fichiers hors de R/ (tests/, app/) ; R/donnees.R lui-même,
#  seul propriétaire, n'est pas contrôlé.
#
#  Usage : Rscript tests/controles/codes_usage_hors_donnees.R [dossier R/]
#  Sans argument : R/ à la racine du dépôt. Code de sortie 1 en cas d'écart,
#  ou si aucun fichier n'est lu (contrôle vide). Sourcé (tests), le fichier ne
#  fait que définir les fonctions.
# -----------------------------------------------------------------------------

PROPRIETAIRE <- "donnees.R"
CODES_USAGE <- c("best_estimate", "tarification", "provisions_comptes_sociaux")

# Lecture d'un fichier R en UTF-8 quelle que soit la locale (#206, #213) :
# analyser_fichier() et ses auxiliaires sont dans tests/controles/
# lecture_utf8.R, chargé ici dans l'environnement du script (#228).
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

# Littéraux de code d'usage d'une analyse syntaxique `ex` (parse(keep.source =
# TRUE)) : data.frame(ligne, code).
occurrences <- function(ex) {
  pd <- utils::getParseData(ex)
  s <- if (is.null(pd)) pd else pd[pd$token == "STR_CONST", , drop = FALSE]
  if (is.null(s) || !nrow(s)) return(data.frame(ligne = integer(0), code = character(0), stringsAsFactors = FALSE))
  valeur <- vapply(s$text, function(t) {
    v <- tryCatch(eval(parse(text = t, keep.source = FALSE)[[1L]]), error = function(e) NA_character_)
    if (is.character(v) && length(v) == 1L) v else NA_character_
  }, "", USE.NAMES = FALSE)
  k <- !is.na(valeur) & valeur %in% CODES_USAGE
  data.frame(ligne = s$line1[k], code = valeur[k], stringsAsFactors = FALSE)
}

# Écarts d'un dossier R/ : list(ecarts, fichiers (lus), occurrences (relevées)).
analyser <- function(dossier) {
  if (!dir.exists(dossier)) return(list(ecarts = sprintf("dossier absent : %s", dossier), fichiers = character(0),
                                        occurrences = 0L))
  fichiers <- sort(setdiff(list.files(dossier, pattern = "\\.[Rr]$"), PROPRIETAIRE))
  ecarts <- character(0)
  if (!length(fichiers)) ecarts <- sprintf("aucun fichier R lu dans %s hors %s (contrôle vide)", dossier, PROPRIETAIRE)
  n_occ <- 0L
  for (f in fichiers) {
    ex <- tryCatch(analyser_fichier(file.path(dossier, f), keep.source = TRUE), error = function(e) e)
    if (inherits(ex, "error")) {
      ecarts <- c(ecarts, sprintf("%s : lecture impossible : %s", f, conditionMessage(ex)))
      next
    }
    o <- occurrences(ex)
    n_occ <- n_occ + nrow(o)
    for (k in seq_len(nrow(o)))
      ecarts <- c(ecarts, sprintf("%s:%d : littéral de code d'usage « %s » hors de %s : lire l'usage déclaré par un prédicat de %s (usage_comprend_*())",
                                  f, o$ligne[k], o$code[k], PROPRIETAIRE, PROPRIETAIRE))
  }
  list(ecarts = ecarts, fichiers = fichiers, occurrences = n_occ)
}

principal <- function(args = commandArgs(trailingOnly = TRUE)) {
  script <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  racine <- dirname(dirname(dirname(normalizePath(script))))
  dossier <- if (length(args) >= 1L) args[1L] else file.path(racine, "R")
  cat("Codes d'usage hors de", PROPRIETAIRE, ":", dossier, "\n")
  r <- analyser(dossier)
  cat(sprintf("  %d fichier(s) lu(s), hors %s ; %d occurrence(s) relevée(s)\n",
              length(r$fichiers), PROPRIETAIRE, r$occurrences))
  if (length(r$ecarts)) {
    cat(paste0("  ECHEC : ", r$ecarts, "\n"), sep = "")
    if (identical(Sys.getenv("GITHUB_ACTIONS"), "true"))
      cat("::error title=Codes d'usage hors de donnees.R::", paste(r$ecarts, collapse = " ; "), "\n", sep = "")
    quit(save = "no", status = 1L)
  }
  cat("  OK : aucun littéral de code d'usage hors de donnees.R.\n")
  invisible(TRUE)
}

if (sys.nframe() == 0L) principal()
