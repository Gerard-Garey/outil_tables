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
#  Méthode : la liste des codes d'usage est lue dans R/donnees.R
#  (PROPRIETAIRE), jamais recopiée (#558) : affectation de premier niveau de
#  USAGES_DECLARES (<- ou =), unique, dont la valeur est un appel de c() à
#  chaînes constantes ; sinon écart (liste introuvable, en double ou non
#  littérale). Chaque *.R du dossier R/ (hors donnees.R) est lu par
#  parse(keep.source = TRUE), en UTF-8 quelle que soit la locale
#  (analyser_fichier(), #213) ; les jetons STR_CONST de getParseData() sont
#  relevés (seul le code est lu, jamais un commentaire), et l'un d'eux est un
#  écart si la valeur de la chaîne est exactement l'un des codes. Les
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
#  seul propriétaire, n'est pas contrôlé ; USAGES_DECLARES affectée en ->,
#  en <<- ou par assign() n'est pas lue (écart : liste introuvable).
#
#  Usage : Rscript tests/controles/codes_usage_hors_donnees.R [dossier R/]
#  Sans argument : R/ à la racine du dépôt. Code de sortie 1 en cas d'écart,
#  ou si aucun fichier n'est lu (contrôle vide). Sourcé (tests), le fichier ne
#  fait que définir les fonctions.
# -----------------------------------------------------------------------------

PROPRIETAIRE <- "donnees.R"
LISTE_FERMEE <- "USAGES_DECLARES"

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

# Codes d'usage de la liste fermée, lus dans le fichier `chemin` (#558) :
# list(codes, ecart ("" si la liste est lue)).
lire_codes <- function(chemin) {
  rate <- function(m) list(codes = character(0), ecart = sprintf("%s : %s : %s", basename(chemin), LISTE_FERMEE, m))
  if (!file.exists(chemin)) return(rate("liste fermée introuvable (fichier absent)"))
  ex <- tryCatch(analyser_fichier(chemin, keep.source = FALSE), error = function(e) e)
  if (inherits(ex, "error")) return(rate(paste("lecture impossible :", conditionMessage(ex))))
  v <- list()
  for (e in ex)
    if (is.call(e) && length(e) == 3L && (identical(e[[1L]], as.name("<-")) || identical(e[[1L]], as.name("="))) &&
        identical(e[[2L]], as.name(LISTE_FERMEE))) v[[length(v) + 1L]] <- e[[3L]]
  if (!length(v)) return(rate("liste fermée introuvable (aucune affectation de premier niveau)"))
  if (length(v) > 1L) return(rate(sprintf("%d affectations de premier niveau (une attendue)", length(v))))
  x <- v[[1L]]
  litterale <- is.call(x) && identical(x[[1L]], as.name("c")) && length(x) > 1L &&
    all(vapply(as.list(x)[-1L], function(a) is.character(a) && length(a) == 1L && !is.na(a) && nzchar(a), NA))
  if (!litterale) return(rate("valeur autre qu'un appel de c() à chaînes constantes non vides"))
  list(codes = enc2utf8(vapply(as.list(x)[-1L], identity, "")), ecart = "")
}

# Littéraux de code d'usage `codes` d'une analyse syntaxique `ex`
# (parse(keep.source = TRUE)) : data.frame(ligne, code).
occurrences <- function(ex, codes) {
  pd <- utils::getParseData(ex)
  s <- if (is.null(pd)) pd else pd[pd$token == "STR_CONST", , drop = FALSE]
  if (is.null(s) || !nrow(s)) return(data.frame(ligne = integer(0), code = character(0), stringsAsFactors = FALSE))
  valeur <- vapply(s$text, function(t) {
    v <- tryCatch(eval(parse(text = t, keep.source = FALSE)[[1L]]), error = function(e) NA_character_)
    if (is.character(v) && length(v) == 1L) v else NA_character_
  }, "", USE.NAMES = FALSE)
  k <- !is.na(valeur) & valeur %in% codes
  data.frame(ligne = s$line1[k], code = valeur[k], stringsAsFactors = FALSE)
}

# Écarts d'un dossier R/ : list(ecarts, fichiers (lus), codes (lus dans
# PROPRIETAIRE), occurrences (relevées)).
analyser <- function(dossier) {
  if (!dir.exists(dossier)) return(list(ecarts = sprintf("dossier absent : %s", dossier), fichiers = character(0),
                                        codes = character(0), occurrences = 0L))
  fichiers <- sort(setdiff(list.files(dossier, pattern = "\\.[Rr]$"), PROPRIETAIRE))
  ecarts <- character(0)
  if (!length(fichiers)) ecarts <- sprintf("aucun fichier R lu dans %s hors %s (contrôle vide)", dossier, PROPRIETAIRE)
  lc <- lire_codes(file.path(dossier, PROPRIETAIRE))
  if (nzchar(lc$ecart)) ecarts <- c(ecarts, lc$ecart)
  n_occ <- 0L
  for (f in fichiers) {
    ex <- tryCatch(analyser_fichier(file.path(dossier, f), keep.source = TRUE), error = function(e) e)
    if (inherits(ex, "error")) {
      ecarts <- c(ecarts, sprintf("%s : lecture impossible : %s", f, conditionMessage(ex)))
      next
    }
    o <- occurrences(ex, lc$codes)
    n_occ <- n_occ + nrow(o)
    for (k in seq_len(nrow(o)))
      ecarts <- c(ecarts, sprintf("%s:%d : littéral de code d'usage « %s » hors de %s : lire l'usage déclaré par un prédicat de %s (usage_comprend_*())",
                                  f, o$ligne[k], o$code[k], PROPRIETAIRE, PROPRIETAIRE))
  }
  list(ecarts = ecarts, fichiers = fichiers, codes = lc$codes, occurrences = n_occ)
}

principal <- function(args = commandArgs(trailingOnly = TRUE)) {
  script <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  racine <- dirname(dirname(dirname(normalizePath(script))))
  dossier <- if (length(args) >= 1L) args[1L] else file.path(racine, "R")
  cat("Codes d'usage hors de", PROPRIETAIRE, ":", dossier, "\n")
  r <- analyser(dossier)
  cat(sprintf("  %d fichier(s) lu(s), hors %s ; %d code(s) d'usage lu(s) dans %s ; %d occurrence(s) relevée(s)\n",
              length(r$fichiers), PROPRIETAIRE, length(r$codes), LISTE_FERMEE, r$occurrences))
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
