# -----------------------------------------------------------------------------
#  tests/controles/decodage_chemin_script.R : tout chemin de script lu dans
#  l'argument « --file= » de Rscript est décodé de « ~+~ » (issue #515, suite
#  de #290)
#
#  Pourquoi : le lanceur de R remplace chaque espace des arguments par « ~+~ »
#  dans « --file= » (mesuré, R 4.3.3 : Rscript "a b/s.R" affiche
#  --file=a~+~b/s.R). Un script qui retrouve son dossier sans décoder ce
#  marqueur cherche ses fichiers voisins dans un dossier qui n'existe pas dès
#  que le chemin de l'arbre de travail contient une espace : les batteries
#  échouent. L'idiome de tests/contre_verification/tables/ (#290) est repris à
#  chaque site ; ce contrôle interdit un site nouveau qui l'oublierait (principe
#  7 des workflows : un contrôle récurrent est un script).
#
#  Méthode : chaque *.R de tests/ (sous-dossiers compris, ce script compris) est
#  lu par parse(keep.source = TRUE), en UTF-8 quelle que soit la locale
#  (analyser_fichier(), #213), puis l'arbre syntaxique est parcouru (jamais un
#  commentaire). Un site est un appel sub("^--file=", ...), forme qualifiée
#  base:: comprise ; il est décodé si son parent immédiat est
#    gsub("~+~", " ", <le sub>, fixed = TRUE)
#  (le sub en troisième argument, en position, les autres arguments dans cet
#  ordre ; un [1L] ou normalizePath() autour de l'ensemble ou à l'intérieur du
#  sub est sans effet sur le contrôle). Deux écarts :
#    D1  un site non décodé ;
#    D2  une chaîne qui contient « --file= » sans être l'un des deux membres de
#        l'idiome (premier argument du sub, premier argument d'un grep placé
#        dans ce sub : ce que ce grep lit, commandArgs() ou autre chose, n'est
#        pas vérifié) ni un texte de code qui s'analyse et contient lui-même un
#        site : toute lecture de « --file= » d'une autre forme est refusée,
#        faute de pouvoir dire si elle décode.
#  Un texte de code, chaîne qui s'analyse par parse(text =) et contient un site
#  (tests/unitaires/test_controles_portables.R : lanceur écrit par un test), est
#  contrôlé comme du code, sa ligne étant celle de l'instruction qui le contient.
#  La ligne d'un site est celle de l'instruction (élément d'un bloc { }) qui le
#  contient.
#
#  Limites (faux négatifs) : un décodage fait en deux temps (f <- sub(...), puis
#  gsub() sur f) est refusé (D1), pas admis ; le contrôle est limité aux *.R de
#  tests/ : ni R/, app/ et .claude/, ni les scripts shell ; un texte de code
#  construit à l'exécution (paste0, sprintf à plusieurs morceaux) n'est vu que
#  par ses chaînes constantes, et ce script lui-même construit son marqueur
#  (MARQUE) pour ne pas se relever ; de même, un site de code ordinaire dont le
#  motif du sub() est construit (sub(paste0("^--", "file="), ...)) ou qui lit
#  l'argument sans la chaîne --file= (startsWith(), substr()) n'est pas relevé
#  (audit léger de #515, M1) ; le contrôle n'exécute rien : il ne dit pas
#  qu'un site décodé retrouve ses fichiers (c'est le lancement des batteries
#  depuis un chemin à espace).
#  Limite de l'idiome (non du contrôle, revue de B57) : « ~+~ » écrit dans le nom
#  d'un dossier ne se distingue pas d'une espace codée, et le gsub() des sites le
#  décode aussi, sans l'échapper. Mesuré (R 4.3.3, Rscript "a~+~b/s.R" avec un
#  dossier réellement nommé « a~+~b ») : « Fatal error: cannot open file 'a b/s.R' »,
#  le lanceur de R lui-même lit le nom comme « a b » avant que le script ne
#  démarre ; un tel dossier est inutilisable avec Rscript, et le décodage des
#  sites n'ajoute pas d'échec à celui-là. Aucun changement de comportement des
#  sites.
#
#  Usage : Rscript tests/controles/decodage_chemin_script.R [racine du dépôt]
#  Sans argument : la racine du dépôt. Code de sortie 1 en cas d'écart, ou si
#  aucun fichier ou aucun site n'est lu (contrôle vide). Sourcé (tests), le
#  fichier ne fait que définir les fonctions.
# -----------------------------------------------------------------------------

DOSSIER_TESTS <- "tests"
# Marqueur construit (et non écrit) : ce script ne se relève pas lui-même.
MARQUE <- paste0("--", "file=")
MOTIF_LECTURE <- paste0("^", MARQUE)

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

chaine_seule <- function(x) is.character(x) && length(x) == 1L && !is.na(x)

# Nom d'un appel, sans qualification (base::sub -> "sub") ; "" si l'appelé n'est
# ni un symbole ni pkg::nom.
nom_appel <- function(e) {
  f <- e[[1L]]
  if (is.name(f)) return(as.character(f))
  if (is.call(f) && length(f) == 3L && is.name(f[[1L]]) && as.character(f[[1L]]) %in% c("::", ":::") && is.name(f[[3L]]))
    return(as.character(f[[3L]]))
  ""
}

# Le sub `e` est-il le troisième argument de gsub("~+~", " ", e, fixed = TRUE) ?
decode <- function(e, parent) {
  is.call(parent) && identical(nom_appel(parent), "gsub") && length(parent) == 5L &&
    identical(parent[[2L]], "~+~") && identical(parent[[3L]], " ") && identical(parent[[4L]], e) &&
    identical(parent[["fixed"]], TRUE)
}

# Le i-ème élément de `e` est-il l'argument vide (x[1, ]) ? Il ne s'évalue pas :
# jamais le lier à une variable.
vide <- function(e, i) is.name(e[[i]]) && !nzchar(as.character(e[[i]]))

# Parcours d'une expression ; `acc` est un environnement qui cumule les
# relevés : sites (data.frame ligne, decode), inconnus (data.frame ligne,
# texte). `ligne` : ligne de l'instruction englobante ; `parent` : l'appel
# dont `e` est un argument ; `dans_sub` : `e` est dans un sub("^--file=", ...).
parcourir <- function(e, ligne, parent, dans_sub, acc) {
  if (is.call(e)) {
    nom <- nom_appel(e)
    site <- identical(nom, "sub") && length(e) >= 2L && identical(e[[2L]], MOTIF_LECTURE)
    if (site)
      acc$sites <- rbind(acc$sites, data.frame(ligne = ligne, decode = decode(e, parent), stringsAsFactors = FALSE))
    srcs <- if (identical(nom, "{")) attr(e, "srcref")
    for (i in seq_along(e)[-1L]) {
      if (vide(e, i)) next  # argument vide : x[1, ]
      l <- if (!is.null(srcs) && length(srcs) >= i) srcs[[i]][1L] else ligne
      parcourir(e[[i]], l, e, dans_sub || site, acc)
    }
    # L'appelé peut être lui-même un appel (f(x)(y), pkg::nom) : parcouru sans parent d'idiome.
    if (is.call(e[[1L]])) parcourir(e[[1L]], ligne, NULL, FALSE, acc)
  } else if (is.pairlist(e)) {  # paramètres d'une fonction
    for (i in seq_along(e)) {
      if (vide(e, i)) next
      parcourir(e[[i]], ligne, NULL, FALSE, acc)
    }
  } else if (chaine_seule(e) && grepl(MARQUE, e, fixed = TRUE, useBytes = TRUE)) {
    # Membres de l'idiome : premier argument du sub (relevé comme site), premier
    # argument d'un grep placé dans ce sub (sa source n'est pas vérifiée).
    if (is.call(parent) && identical(parent[[2L]], e) &&
        (identical(e, MOTIF_LECTURE) && (identical(nom_appel(parent), "sub") ||
                                         (dans_sub && identical(nom_appel(parent), "grep")))))
      return(invisible())
    # Texte de code (lanceur écrit par un test) : contrôlé comme du code s'il
    # s'analyse et contient un site.
    ex <- tryCatch(parse(text = e, keep.source = FALSE), error = function(err) NULL)
    avant <- nrow(acc$sites)
    if (length(ex)) for (x in ex) parcourir(x, ligne, NULL, FALSE, acc)
    if (!length(ex) || nrow(acc$sites) == avant)
      acc$inconnus <- rbind(acc$inconnus, data.frame(ligne = ligne, texte = e, stringsAsFactors = FALSE))
  }
  invisible()
}

# Relevés d'une analyse syntaxique `ex` (parse(keep.source = TRUE)) :
# liste(sites = data.frame(ligne, decode), inconnus = data.frame(ligne, texte)).
releves_expressions <- function(ex) {
  acc <- new.env()
  acc$sites <- data.frame(ligne = integer(0), decode = logical(0), stringsAsFactors = FALSE)
  acc$inconnus <- data.frame(ligne = integer(0), texte = character(0), stringsAsFactors = FALSE)
  srcs <- attr(ex, "srcref")
  for (i in seq_along(ex))
    parcourir(ex[[i]], if (!is.null(srcs)) srcs[[i]][1L] else 1L, NULL, FALSE, acc)
  list(sites = acc$sites, inconnus = acc$inconnus)
}

# Début (60 caractères) d'un texte relevé, pour l'affichage. Une chaîne invalide
# dans la locale (échappement d'octet \xe9 en locale UTF-8) fait échouer substr()
# (« invalid multibyte string ») : ses octets invalides sont rendus « <e9> ».
extrait <- function(texte) {
  invalide <- !validEnc(texte)
  texte[invalide] <- iconv(texte[invalide], "", "UTF-8", sub = "byte")
  substr(texte, 1L, 60L)
}

# Fichiers R de tests/ (chemins relatifs à `racine`, séparateur /).
fichiers_tests <- function(racine) {
  f <- list.files(file.path(racine, DOSSIER_TESTS), pattern = "\\.[Rr]$", recursive = TRUE)
  f <- if (length(f)) file.path(DOSSIER_TESTS, f) else character(0)
  sort(gsub("\\\\", "/", f))
}

# Défauts d'une racine : liste(defauts = vecteur de textes, fichiers = lus,
# sites = nombre de sites relevés).
controler_racine <- function(racine) {
  if (!dir.exists(file.path(racine, DOSSIER_TESTS)))
    return(list(defauts = sprintf("dossier absent : %s", DOSSIER_TESTS), fichiers = character(0), sites = 0L))
  fichiers <- fichiers_tests(racine)
  defauts <- character(0)
  n_sites <- 0L
  if (!length(fichiers))
    defauts <- sprintf("aucun fichier R lu sous %s (contrôle vide)", DOSSIER_TESTS)
  for (f in fichiers) {
    ex <- tryCatch(analyser_fichier(file.path(racine, f), keep.source = TRUE), error = function(e) e)
    if (inherits(ex, "error")) {
      defauts <- c(defauts, sprintf("%s : lecture impossible : %s", f, conditionMessage(ex)))
      next
    }
    r <- releves_expressions(ex)
    n_sites <- n_sites + nrow(r$sites)
    nd <- r$sites[!r$sites$decode, , drop = FALSE]
    if (nrow(nd))
      defauts <- c(defauts, sprintf("%s:%d : chemin du script lu dans « %s » sans décoder « ~+~ » (D1) : envelopper en gsub(\"~+~\", \" \", sub(...), fixed = TRUE)",
                                    f, nd$ligne, MARQUE))
    if (nrow(r$inconnus))
      defauts <- c(defauts, sprintf("%s:%d : lecture de « %s » d'une forme non reconnue (D2) : « %s »",
                                    f, r$inconnus$ligne, MARQUE, extrait(r$inconnus$texte)))
  }
  if (!length(defauts) && n_sites == 0L)
    defauts <- sprintf("aucun site de lecture de « %s » relevé sous %s (contrôle vide)", MARQUE, DOSSIER_TESTS)
  list(defauts = defauts, fichiers = fichiers, sites = n_sites)
}

principal <- function(args = commandArgs(trailingOnly = TRUE)) {
  script <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  racine <- if (length(args)) args[1L] else dirname(dirname(dirname(normalizePath(script))))
  cat("Décodage de ~+~ dans les chemins de script de tests/ :", racine, "\n")
  r <- controler_racine(racine)
  cat(sprintf("  %d fichier(s) lu(s), %d site(s) de lecture de %s\n", length(r$fichiers), r$sites, MARQUE))
  if (length(r$defauts)) {
    cat(paste0("  ECHEC : ", r$defauts, "\n"), sep = "")
    if (identical(Sys.getenv("GITHUB_ACTIONS"), "true"))
      cat("::error title=Décodage de ~+~ dans les chemins de script::", paste(r$defauts, collapse = " ; "), "\n", sep = "")
    quit(save = "no", status = 1L)
  }
  cat("  OK : chaque site décode « ~+~ ».\n")
  invisible(TRUE)
}

if (sys.nframe() == 0L) principal()
