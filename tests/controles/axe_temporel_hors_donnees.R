# -----------------------------------------------------------------------------
#  tests/controles/axe_temporel_hors_donnees.R : aucun test de présence d'une
#  colonne d'axe temporel (annee, generation) sur une table, dans R/, hors de
#  R/donnees.R (issue #282 ; garde du prédicat unique de l'ADR 0019, point 2 ;
#  #272, #288)
#
#  Pourquoi : R/donnees.R porte le prédicat unique de l'axe temporel d'une
#  table, axe_temporel_table(), et le refus factorisé refuser_table_avec_axe()
#  que les modules appellent. Un test direct (« "annee" %in% names(t) »)
#  écrit ailleurs ne verrait pas la colonne generation et traiterait une table
#  de génération comme une table du moment. Ce contrôle l'interdit (principe 7
#  des workflows : un contrôle récurrent est un script).
#
#  Méthode : chaque *.R du dossier R/ (hors donnees.R, PROPRIETAIRE) est lu par
#  parse(keep.source = TRUE), en UTF-8 quelle que soit la locale
#  (analyser_fichier(), #213), et parcouru sur l'arbre syntaxique : seul le
#  code est relevé, jamais un commentaire ni une chaîne de message. Le nom
#  d'un axe est reconnu comme chaîne constante (« "annee" », ou un c() de
#  chaînes constantes dont l'un est un axe) ou comme la constante
#  AXES_TEMPORELS_TABLE ; un « ensemble de noms » est un appel à names() ou
#  colnames(), ou attr(x, "names"), avec ou sans préfixe base::, éventuellement
#  indexé par [ ] (names(t)[-1L]). Formes
#  relevées (toutes ont le même sens : la table porte-t-elle la colonne ?) :
#    P1  axe %in% noms, is.element(axe, noms), match(axe, noms) ;
#    P2  intersect(noms, axe), setdiff(axe, noms), et leurs arguments inversés ;
#    P3  noms == axe, noms != axe ;
#    P4  hasName(x, axe) (utils::hasName) ;
#    P5  is.null(x$annee), is.null(x[["annee"]]) (et generation),
#  avec ou sans argument nommé après le nom (x[["annee", exact = TRUE]]).
#  P1 à P3 sont relevées dans les deux ordres d'arguments (« names(t) %in%
#  "annee" » compte), avec arguments nommés (match(table = names(t), x =
#  "annee")), en forme qualifiée (base::match).
#
#  Exceptions : une occurrence qui ne porte pas sur une table de référence
#  (table produite par le moteur, observations préparées) est admise par une
#  ligne nommée de la liste fermée EXCEPTIONS (fichier, fonction de premier
#  niveau, expression déparsée, raison) ; une ligne couvre toutes les
#  occurrences de son expression dans sa fonction ; une exception sans site
#  est périmée, et fait échouer le contrôle.
#
#  Limites (faux négatifs, écartés avec leur raison) : un ensemble de noms
#  rangé dans une variable (nm <- names(t); "annee" %in% nm) ou un axe
#  construit à l'exécution (paste0("ann", "ee"), un c() qui contient un
#  if (par_annee) "annee") ne sont pas suivis : ils exigent un suivi de
#  valeurs que ce contrôle, syntaxique, ne fait pas, et c(segmentation, age,
#  if (par_annee) "annee", ...) est le contrat de colonnes des tables
#  d'exposition du moteur, non un test d'axe d'une table de référence
#  (exposition.R, positionnement.R, validation.R : quatre sites au dépôt, mesurés par grep) ;
#  les motifs de grepl() ou de regexpr() sur names() (un motif est une
#  expression régulière, dont l'objet n'est pas décidable sans l'interpréter) ;
#  la lecture d'une colonne sans test (t$annee, t[["annee"]] hors is.null()),
#  qui n'est pas un test de présence ; exists() et les attributs lus par
#  attributes(x)$names ; la casse (« Annee » n'est pas relevé) et toute
#  transformation des noms avant le test (tolower(names(t)), toupper(), sub()),
#  hors de l'ensemble de noms reconnu ; les fichiers
#  hors de R/ (tests/, app/) ; R/donnees.R lui-même, seul propriétaire du
#  prédicat, n'est pas contrôlé.
#
#  Usage : Rscript tests/controles/axe_temporel_hors_donnees.R [dossier R/ [exceptions]]
#  Sans argument : R/ à la racine du dépôt et la liste EXCEPTIONS ci-dessous ;
#  `exceptions` (témoins) : fichier CSV de mêmes colonnes qui la remplace.
#  Code de sortie 1 en cas d'écart, ou si aucun fichier n'est lu (contrôle
#  vide). Sourcé (tests), le fichier ne fait que définir les fonctions.
# -----------------------------------------------------------------------------

PROPRIETAIRE <- "donnees.R"
AXES <- c("annee", "generation")
CONSTANTE_AXES <- "AXES_TEMPORELS_TABLE"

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

exception_lignes <- function(...) {
  l <- list(...)
  data.frame(fichier = vapply(l, `[`, "", 1L), fonction = vapply(l, `[`, "", 2L),
             expression = vapply(l, `[`, "", 3L), raison = vapply(l, `[`, "", 4L), stringsAsFactors = FALSE)
}
# Les trois tables ci-dessous sont produites par le moteur lui-même : aucune
# n'est une table de référence, et aucune n'est lue pour y choisir un axe.
EXCEPTIONS <- exception_lignes(
  c("construire_table.R", "table_construite", "\"annee\" %in% names(tab)",
    "table construite par le moteur (résultat d'une étape), non une table de référence : le contrat de la table construite refuse toute colonne annee"),
  c("construire_table.R", "suivre_experience", "\"annee\" %in% names(roles)",
    "rôle annee déclaré par l'appelant pour ses observations, non une colonne de table (ADR 0029, seconde annotation du 30/12/2026, (j))"),
  c("exposition.R", "exposition_cellules", "\"annee\" %in% names(observations)",
    "observations préparées par le moteur (colonne annee posée si le rôle annee est déclaré, observations_agregats()), non une table de référence"),
  c("fermeture.R", "structure_par_sexe", "\"annee\" %in% names(exposition)",
    "table d'exposition du moteur (grain par année si par_annee), non une table de référence")
)

element <- function(l, i) if (identical(l[[i]], quote(expr = ))) NULL else l[[i]]
texte_expr <- function(e) paste(deparse(e, width.cutoff = 500L), collapse = " ")
nom_appel <- function(e) {
  if (!is.call(e)) return("")
  t <- e[[1L]]
  if (is.symbol(t)) return(as.character(t))
  if (is.call(t) && is.symbol(t[[1L]]) && as.character(t[[1L]]) %in% c("::", ":::")) return(as.character(t[[3L]]))
  ""
}

# Axes nommés par une expression : chaîne constante, c() de chaînes
# constantes (imbriqué admis), ou la constante AXES_TEMPORELS_TABLE.
axes_de <- function(e) {
  if (is.character(e)) return(intersect(AXES, e))
  if (is.symbol(e)) return(if (identical(as.character(e), CONSTANTE_AXES)) AXES else character(0))
  if (is.call(e) && nom_appel(e) == "c") {
    r <- character(0)
    for (i in seq_along(e)[-1L]) { v <- element(e, i); if (!is.null(v)) r <- union(r, axes_de(v)) }
    return(intersect(AXES, r))
  }
  character(0)
}
# Ensemble de noms de colonnes : names(x), colnames(x), attr(x, "names").
est_noms <- function(e) {
  n <- nom_appel(e)
  if (n %in% c("names", "colnames")) return(TRUE)
  if (n == "[" && length(e) >= 3L) return(est_noms(element(e, 2L)))
  if (n == "attr") {
    m <- tryCatch(as.list(match.call(function(x, which, exact) NULL, e))[-1L], error = function(err) NULL)
    return(!is.null(m) && is.character(m$which) && identical(m$which, "names"))
  }
  FALSE
}

# Modèles d'appariement des arguments (noms de paramètres de base R).
MODELES <- list(
  `%in%` = function(x, table) NULL, is.element = function(el, table) NULL,
  match = function(x, table, nomatch, incomparables) NULL,
  intersect = function(x, y) NULL, setdiff = function(x, y) NULL,
  hasName = function(x, name) NULL)
arguments <- function(e, nom) {
  m <- tryCatch(as.list(match.call(MODELES[[nom]], e))[-1L], error = function(err) NULL)
  if (is.null(m) || length(m) < 2L) return(NULL)
  unname(m[1:2])
}

# Forme relevée par l'appel `e` : list(forme, axes), ou NULL.
presence <- function(e) {
  n <- nom_appel(e)
  vers <- function(forme, a, b) {
    for (p in list(list(a, b), list(b, a)))
      if (est_noms(p[[2L]]) && length(axes_de(p[[1L]]))) return(list(forme = forme, axes = axes_de(p[[1L]])))
    NULL
  }
  if (n %in% c("%in%", "is.element", "match")) {
    a <- arguments(e, n)
    return(if (!is.null(a)) vers(if (n == "match") "P1 match" else if (n == "is.element") "P1 is.element" else "P1 %in%",
                                 a[[1L]], a[[2L]]))
  }
  if (n %in% c("intersect", "setdiff")) {
    a <- arguments(e, n)
    return(if (!is.null(a)) vers(paste("P2", n), a[[1L]], a[[2L]]))
  }
  if (n %in% c("==", "!=") && length(e) == 3L) return(vers(paste("P3", n), e[[2L]], e[[3L]]))
  if (n == "hasName") {
    a <- arguments(e, n)
    return(if (!is.null(a) && length(axes_de(a[[2L]]))) list(forme = "P4 hasName", axes = axes_de(a[[2L]])))
  }
  if (n == "is.null" && length(e) == 2L) {
    x <- e[[2L]]
    if (is.call(x) && length(x) >= 3L && (nom_appel(x) == "[[" || (nom_appel(x) == "$" && length(x) == 3L))) {
      v <- x[[3L]]
      ax <- if (is.symbol(v)) intersect(AXES, as.character(v)) else if (is.character(v)) intersect(AXES, v) else character(0)
      if (length(ax)) return(list(forme = "P5 is.null", axes = ax))
    }
  }
  NULL
}

# Occurrences d'une analyse syntaxique `ex` (parse(keep.source = TRUE)) :
# data.frame(ligne, fonction, forme, axes, expression), ligne = première ligne de
# l'instruction (srcref du fichier ou d'un bloc { }) qui contient l'occurrence.
occurrences <- function(ex) {
  r <- list()
  visiter <- function(x, haut, ligne) {
    if (!is.call(x)) {
      if (is.pairlist(x)) for (i in seq_along(x)) { v <- element(x, i); if (!is.null(v)) visiter(v, haut, ligne) }
      return(invisible())
    }
    n <- nom_appel(x)
    if (n == "function") {
      for (i in 2:3) { v <- element(x, i); if (!is.null(v)) visiter(v, haut, ligne) }
      return(invisible())
    }
    if (n == "{") {
      sr <- attr(x, "srcref")
      for (i in seq_along(x)[-1L]) {
        l <- if (!is.null(sr) && length(sr) >= i && !is.null(sr[[i]])) sr[[i]][1L] else ligne
        v <- element(x, i)
        if (!is.null(v)) visiter(v, haut, l)
      }
      return(invisible())
    }
    p <- presence(x)
    if (!is.null(p))
      r[[length(r) + 1L]] <<- data.frame(ligne = ligne, fonction = haut, forme = p$forme,
                                         axes = paste(p$axes, collapse = ", "), expression = texte_expr(x),
                                         stringsAsFactors = FALSE)
    for (i in seq_along(x)) { v <- element(x, i); if (!is.null(v)) visiter(v, haut, ligne) }
  }
  sr <- attr(ex, "srcref")
  for (k in seq_along(ex)) {
    e <- ex[[k]]
    haut <- if (is.call(e) && nom_appel(e) %in% c("<-", "=") && length(e) == 3L && is.symbol(e[[2L]]))
      as.character(e[[2L]]) else "(premier niveau)"
    visiter(e, haut, if (!is.null(sr) && length(sr) >= k) sr[[k]][1L] else NA_integer_)
  }
  if (length(r)) do.call(rbind, r)
  else data.frame(ligne = integer(0), fonction = character(0), forme = character(0), axes = character(0),
                  expression = character(0), stringsAsFactors = FALSE)
}

# Écarts d'un dossier R/ : list(ecarts, fichiers (lus), occurrences (relevées),
# couvertes (par une exception)).
analyser <- function(dossier, exceptions) {
  if (!dir.exists(dossier)) return(list(ecarts = sprintf("dossier absent : %s", dossier), fichiers = character(0),
                                        occurrences = 0L, couvertes = 0L))
  fichiers <- sort(setdiff(list.files(dossier, pattern = "\\.[Rr]$"), PROPRIETAIRE))
  ecarts <- character(0)
  if (!length(fichiers)) ecarts <- sprintf("aucun fichier R lu dans %s hors %s (contrôle vide)", dossier, PROPRIETAIRE)
  exceptions$employee <- rep(FALSE, nrow(exceptions))
  n_occ <- 0L; n_couvertes <- 0L
  for (f in fichiers) {
    ex <- tryCatch(analyser_fichier(file.path(dossier, f), keep.source = TRUE), error = function(e) e)
    if (inherits(ex, "error")) {
      ecarts <- c(ecarts, sprintf("%s : lecture impossible : %s", f, conditionMessage(ex)))
      next
    }
    o <- occurrences(ex)
    for (k in seq_len(nrow(o))) {
      n_occ <- n_occ + 1L
      i <- which(exceptions$fichier == f & exceptions$fonction == o$fonction[k] & exceptions$expression == o$expression[k])
      if (length(i)) { exceptions$employee[i] <- TRUE; n_couvertes <- n_couvertes + 1L; next }
      ecarts <- c(ecarts, sprintf("%s:%d : test de présence de l'axe « %s » sur une colonne (%s) hors de %s, dans %s() : %s : utiliser axe_temporel_table() ou refuser_table_avec_axe() de %s, ou, si la table n'est pas une table de référence, une exception nommée de la liste EXCEPTIONS",
                                  f, o$ligne[k], o$axes[k], o$forme[k], PROPRIETAIRE, o$fonction[k], o$expression[k], PROPRIETAIRE))
    }
  }
  for (i in which(!exceptions$employee))
    ecarts <- c(ecarts, sprintf("exception périmée (aucun site) : %s, %s, %s", exceptions$fichier[i], exceptions$fonction[i],
                                exceptions$expression[i]))
  list(ecarts = ecarts, fichiers = fichiers, occurrences = n_occ, couvertes = n_couvertes)
}

lire_exceptions <- function(chemin) {
  x <- utils::read.csv(chemin, colClasses = "character", encoding = "UTF-8")
  attendues <- c("fichier", "fonction", "expression", "raison")
  if (!identical(names(x), attendues))
    stop(sprintf("%s : colonnes %s attendues", chemin, paste(attendues, collapse = ", ")), call. = FALSE)
  x
}

principal <- function(args = commandArgs(trailingOnly = TRUE)) {
  script <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  racine <- dirname(dirname(dirname(normalizePath(script))))
  dossier <- if (length(args) >= 1L) args[1L] else file.path(racine, "R")
  exceptions <- if (length(args) >= 2L) lire_exceptions(args[2L]) else EXCEPTIONS
  cat("Axe temporel hors de", PROPRIETAIRE, ":", dossier, "\n")
  if (anyDuplicated(exceptions[c("fichier", "fonction", "expression")]) || any(!nzchar(exceptions$raison))) {
    cat("  ECHEC : liste d'exceptions : ligne en double ou sans raison\n")
    quit(save = "no", status = 1L)
  }
  r <- analyser(dossier, exceptions)
  cat(sprintf("  %d fichier(s) lu(s), hors %s ; %d occurrence(s) relevée(s), dont %d couverte(s) par une exception nommée ; %d exception(s)\n",
              length(r$fichiers), PROPRIETAIRE, r$occurrences, r$couvertes, nrow(exceptions)))
  if (length(r$ecarts)) {
    cat(paste0("  ECHEC : ", r$ecarts, "\n"), sep = "")
    if (identical(Sys.getenv("GITHUB_ACTIONS"), "true"))
      cat("::error title=Axe temporel hors de donnees.R::", paste(r$ecarts, collapse = " ; "), "\n", sep = "")
    quit(save = "no", status = 1L)
  }
  cat("  OK : aucun test de présence d'une colonne d'axe temporel hors de donnees.R, hors exceptions nommées.\n")
  invisible(TRUE)
}

if (sys.nframe() == 0L) principal()
