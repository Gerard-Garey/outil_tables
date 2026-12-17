# -----------------------------------------------------------------------------
#  tests/controles/litteraux_mixtes.R : littéraux de R/ qui mêlent un
#  caractère non ASCII écrit et un échappement \u (issue #572 ; #533, point
#  (a), décision du mainteneur D3 (a), M1029)
#
#  Pourquoi : les batteries installent tablexp sous une locale UTF-8
#  (installer_tablexp(), tests/harnais.R). Sous une installation C, un
#  littéral non ASCII écrit est lu en codage natif, non marqué, et un
#  littéral échappé (\u00e9) est marqué UTF-8 : une chaîne unique qui mêle
#  les deux est altérée à l'analyse (MENTIONS_RAPPORT[
#  "comparaison_conjonction"], 977a21a, B58, #533 ; mesuré sur un paquet
#  d'essai, R 4.3.3 : "é\u00e8" donne deux U+FFFD puis « è »), et un
#  paste(), un sprintf() ou un gabarit formuler() qui joint un littéral de
#  chaque sorte traduit le natif en « <c3><a9> » (mesuré : paste("é",
#  "\u00e8") et sprintf("\u00e8 %s", "é") ; C1 du visa de #437 ; littéral
#  de controler_lignes_conservees(), R/rapport.R:1105 à la reprise de #437,
#  corrigé par c50343b ; B63, #572). Aucun test de la batterie ne le voit.
#  Correction attendue : écrire tous les littéraux joints en échappements
#  (ou tous en clair).
#
#  Méthode : chaque *.R du dossier est lu en octets UTF-8 (validUTF8(), sinon
#  écart) ; chaque caractère non ASCII y est remplacé par le marqueur ASCII
#  MARQUEUR_NON_ASCII de tests/controles/lecture_utf8.R (controler_non_ascii()
#  refuse d'abord une chaîne brute non ASCII et un échappement devant un
#  caractère non ASCII), puis le texte est analysé par parse(keep.source =
#  TRUE) : l'analyse et le texte source des jetons ne dépendent pas de la
#  locale. Texte source de chaque jeton STR_CONST (getParseText(), entier,
#  jamais tronqué ; jamais un commentaire) :
#    - écrit non ASCII : il contient le marqueur ;
#    - échappé : hors chaîne brute (r"(...)"), il contient un échappement \u ou
#      \U (forme \uXXXX ou \u{XXXX}, quelle que soit sa valeur), une barre
#      oblique inverse doublée (\\u) n'en étant pas un.
#  Deux écarts, fichier:ligne :
#    (a) une chaîne écrite non ASCII et échappée à la fois (#533, point (a)) ;
#    (b) un appel de l'une des fonctions JOINTES dont les arguments directs
#        (nommés ou non) comptent au moins une chaîne écrite non ASCII et une
#        chaîne échappée, hors chaînes déjà relevées en (a) (une chaîne mêlée
#        unique passée à paste() n'est relevée qu'une fois). Un argument direct est lu à travers les
#        parenthèses, les deux branches d'un if et les arguments de c(),
#        paste() et paste0() (formuler(paste("\u00e8 %s"), "é") est relevé) ;
#        un paste() ou paste0() intérieur déjà mêlé à lui seul est relevé
#        pour lui-même et ne l'est pas une seconde fois par l'appel extérieur :
#        un mélange qui ne passe que par l'appel extérieur
#        (formuler(paste("\u00e8 %s", "é"), "à") : « à » et le gabarit)
#        n'apparaît qu'après correction du paste() intérieur.
#        Tout autre appel l'arrête (son résultat n'est pas un littéral :
#        formuler() imbriqué, constante, variable).
#  JOINTES : fonctions de R qui joignent leurs arguments en une chaîne
#  (paste(), paste0(), sprintf(), gettextf(), et stop(), warning(),
#  message(), qui les collent par .makeMessage()) et fonctions de gabarit du
#  moteur, relevées dans R/ : formuler() (R/outils.R : sprintf() du gabarit
#  marqué et de ses arguments ; un argument écrit natif inséré dans un gabarit
#  échappé est traduit), paragraphe() et element_liste() (R/rapport.R :
#  paste0(...) de leurs arguments). Un gabarit formuler(paste(...)) est lu
#  deux fois : par le paste() intérieur (ses littéraux sont ses arguments
#  directs) et par formuler(), qui compare ces littéraux à ses autres
#  arguments.
#
#  Limites :
#    L1 : un littéral joint par une variable, une constante (MENTIONS_*) ou le
#         résultat d'un autre appel que c(), paste() ou paste0() n'est pas vu
#         (paste("é", m[["x"]]), paste0("é", formuler("\u00e9")),
#         paste("é", toupper("\u00e9"))) : c'est l'affaire de
#         tests/controles/locale_c.R, qui compare les textes écrits sous les
#         deux installations ;
#    L2 : une autre fonction qui joint des chaînes (cat(), file.path(),
#         Reduce()...) ou un opérateur défini dans R/ n'est pas lu ; une
#         fonction de gabarit nouvelle du moteur s'ajoute à JOINTES ;
#    L3 : un échappement \x ou octal n'est compté ni comme écrit non ASCII
#         ni comme échappé ;
#    L4 : un appel nommé par une chaîne ("paste"(...)), par do.call(),
#         préfixé (base::paste) ou par le pipe (« "é" |> paste("è") ») n'est
#         pas lu (R/ ne compte aucun |> ; mesuré, #572).
#  Un caractère non ASCII d'une chaîne d'un stop() simple, écrit ou échappé
#  sans mélange, n'est pas un écart : mesuré (#572), le message d'un stop()
#  écrit est identique octet à octet sous une installation et une session C
#  et sous UTF-8, celui d'un stop() échappé s'écrit « <U+00E9> » sous C
#  (#405) ; ni l'un ni l'autre n'est un mélange.
#
#  Usage : Rscript tests/controles/litteraux_mixtes.R [dossier R/]
#  Sans argument : R/ à la racine du dépôt. Un écart par ligne ; code de
#  sortie 1 en cas d'écart, ou si aucun fichier n'est lu (contrôle vide), 0
#  sinon. Sourcé (tests), le fichier ne fait que définir ses fonctions.
# -----------------------------------------------------------------------------

JOINTES <- c("paste", "paste0", "sprintf", "gettextf", "stop", "warning", "message",
             "formuler", "paragraphe", "element_liste")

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

# Échappement \u ou \U dans le texte source d'une chaîne (non brute) : les
# paires « \\ » sont retirées d'abord (« \\u » est une barre oblique et un u).
echappee <- function(texte) {
  s <- gsub("\\\\", "", texte, fixed = TRUE)
  !grepl("^[rR]", texte) & grepl("\\\\[uU]", s)
}

# Arbre d'un fichier, lu en texte ASCII (non ASCII remplacé par le marqueur) :
# données d'analyse triées, enfants de chaque noeud, indice de ligne par
# identifiant ; NULL si le fichier ne contient aucun jeton.
lire_arbre <- function(chemin) {
  l <- readLines(chemin, encoding = "UTF-8", warn = FALSE)
  if (!all(validUTF8(l))) stop("octets non UTF-8", call. = FALSE)
  if (any(grepl("[^\\001-\\177]", l, perl = TRUE, useBytes = TRUE))) controler_non_ascii(l)
  ex <- parse(text = remplacer_non_ascii(l, function(cp) MARQUEUR_NON_ASCII), keep.source = TRUE)
  pd <- utils::getParseData(ex, includeText = NA)
  if (is.null(pd) || !nrow(pd)) return(NULL)
  pd <- pd[order(pd$line1, pd$col1, -pd$line2, -pd$col2), , drop = FALSE]
  ix <- integer(max(pd$id)); ix[pd$id] <- seq_len(nrow(pd))
  groupes <- split(seq_len(nrow(pd)), pd$parent)
  groupes <- groupes[as.integer(names(groupes)) > 0L]
  fils <- vector("list", nrow(pd))
  fils[ix[as.integer(names(groupes))]] <- groupes
  texte <- rep(NA_character_, nrow(pd))
  s <- which(pd$token == "STR_CONST")
  if (length(s)) texte[s] <- utils::getParseText(pd, pd$id[s])
  list(pd = pd, fils = fils, texte = texte)
}

# Analyse d'un arbre : décomptes et écarts (ligne, nature, extrait).
analyser_arbre <- function(a) {
  pd <- a$pd; fils <- a$fils
  enfants <- function(i) { f <- fils[[i]]; if (is.null(f)) integer(0) else f }
  s <- which(pd$token == "STR_CONST")
  non_ascii <- rep(FALSE, nrow(pd)); echap <- rep(FALSE, nrow(pd))
  non_ascii[s] <- grepl(MARQUEUR_NON_ASCII, a$texte[s], fixed = TRUE)
  echap[s] <- echappee(a$texte[s])
  extrait <- function(i) {
    t <- gsub(MARQUEUR_NON_ASCII, "?", a$texte[i], fixed = TRUE)
    if (nchar(t) > 60L) paste0(substr(t, 1L, 57L), "...") else t
  }
  sig <- data.frame(ligne = integer(0), nature = character(0), texte = character(0), stringsAsFactors = FALSE)
  for (i in s[non_ascii[s] & echap[s]])
    sig[nrow(sig) + 1L, ] <- list(pd$line1[i], "a", extrait(i))
  # Fonction appelée d'un noeud expr (SYMBOL_FUNCTION_CALL seul fils de son premier fils), ou NA.
  nom_appel <- function(i) {
    f <- enfants(i)
    if (length(f) < 3L || pd$token[f[1L]] != "expr" || pd$token[f[2L]] != "'('") return(NA_character_)
    g <- enfants(f[1L])
    if (length(g) == 1L && pd$token[g] == "SYMBOL_FUNCTION_CALL") pd$text[g] else NA_character_
  }
  arguments <- function(i) { f <- enfants(i); f[pd$token[f] == "expr"][-1L] }
  # Chaînes d'arguments directs, hors chaînes relevées en (a) ; mêlées ou non.
  hors_a <- function(m) m[!(non_ascii[m] & echap[m])]
  mele <- function(m) any(non_ascii[m]) && any(echap[m])
  # Jetons STR_CONST d'un argument direct, à travers ( ), if / else, c(),
  # paste() et paste0(). Un paste() ou paste0() intérieur dont les arguments
  # sont déjà mêlés est relevé seul (il est dans JOINTES) : il ne rend aucune
  # chaîne à l'appel extérieur, qui n'est pas relevé une seconde fois pour lui.
  morceaux <- function(i) {
    f <- enfants(i)
    if (length(f) == 1L && pd$token[f] == "STR_CONST") return(f)
    if (length(f) == 3L && pd$token[f[1L]] == "'('" && pd$token[f[2L]] == "expr") return(morceaux(f[2L]))
    if (length(f) >= 5L && pd$token[f[1L]] == "IF") {
      b <- f[pd$token[f] == "expr"][-1L]       # branches, condition exclue
      return(unlist(lapply(b, morceaux)))
    }
    n <- nom_appel(i)
    if (identical(n, "c")) return(unlist(lapply(arguments(i), morceaux)))
    if (n %in% c("paste", "paste0")) {
      m <- hors_a(unlist(lapply(arguments(i), morceaux)))
      return(if (mele(m)) integer(0) else m)
    }
    integer(0)
  }
  appels <- 0L
  for (i in which(pd$token == "expr")) {
    n <- nom_appel(i)
    if (is.na(n) || !(n %in% JOINTES)) next
    appels <- appels + 1L
    m <- hors_a(unlist(lapply(arguments(i), morceaux)))  # (a) déjà relevées
    if (mele(m)) {
      k <- m[non_ascii[m]][1L]; e <- m[echap[m]][1L]
      sig[nrow(sig) + 1L, ] <- list(pd$line1[k], "b", sprintf("%s() : %s ; %s", n, extrait(k), extrait(e)))
    }
  }
  list(chaines = length(s), non_ascii = sum(non_ascii), echappees = sum(echap), appels = appels, signalements = sig)
}

analyser <- function(dossier) {
  fichiers <- sort(list.files(dossier, pattern = "\\.[Rr]$", full.names = TRUE))
  compte <- c(fichiers = length(fichiers), chaines = 0L, non_ascii = 0L, echappees = 0L, appels = 0L)
  ecarts <- character(0)
  if (!length(fichiers)) return(list(ecarts = sprintf("aucun fichier R dans %s (contrôle vide)", dossier), compte = compte))
  for (f in fichiers) {
    fichier <- basename(f)
    a <- tryCatch(lire_arbre(f), error = function(e) e)
    if (inherits(a, "error")) { ecarts <- c(ecarts, sprintf("%s : illisible (%s)", fichier, conditionMessage(a))); next }
    if (is.null(a)) next
    r <- analyser_arbre(a)
    compte[c("chaines", "non_ascii", "echappees", "appels")] <-
      compte[c("chaines", "non_ascii", "echappees", "appels")] + c(r$chaines, r$non_ascii, r$echappees, r$appels)
    for (k in seq_len(nrow(r$signalements))) {
      g <- r$signalements[k, ]
      ecarts <- c(ecarts, if (g$nature == "a")
        sprintf("%s:%d : (a) chaîne qui mêle un caractère non ASCII écrit et un échappement \\u : %s", fichier, g$ligne, g$texte)
      else
        sprintf("%s:%d : (b) appel qui joint une chaîne non ASCII écrite et une chaîne échappée, %s", fichier, g$ligne, g$texte))
    }
  }
  list(ecarts = ecarts, compte = compte)
}

principal <- function(args = commandArgs(trailingOnly = TRUE)) {
  script <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  racine <- dirname(dirname(dirname(normalizePath(script))))
  dossier <- if (length(args) >= 1L) args[1L] else file.path(racine, "R")
  cat("Littéraux non ASCII écrits et échappés mêlés (#572, #533 (a)) :", dossier, "\n")
  r <- analyser(dossier)
  cat(sprintf("  %d fichier(s) ; %d chaîne(s), dont %d non ASCII écrite(s) et %d échappée(s) ; %d appel(s) de %s examiné(s)\n",
              r$compte[["fichiers"]], r$compte[["chaines"]], r$compte[["non_ascii"]], r$compte[["echappees"]],
              r$compte[["appels"]], paste0(JOINTES, "()", collapse = ", ")))
  if (length(r$ecarts)) {
    cat(paste0("  ECHEC : ", r$ecarts, "\n"), sep = "")
    if (identical(Sys.getenv("GITHUB_ACTIONS"), "true"))
      cat("::error title=Littéraux mêlés::", paste(r$ecarts, collapse = " ; "), "\n", sep = "")
    quit(save = "no", status = 1L)
  }
  cat("  OK : aucune chaîne ni aucun appel ne mêle un caractère non ASCII écrit et un échappement \\u.\n")
  invisible(TRUE)
}

if (sys.nframe() == 0L) principal()
