# -----------------------------------------------------------------------------
#  tests/controles/table_unique_construite.R : règle A2, « table unique
#  construite par l'outil », dans les textes restitués par une construction
#  (issue #549 ; lecture intermédiaire, décisions du mainteneur M982 et M983 ;
#  CONTEXT.md, « table unique » ; ADR 0022, point 4.1)
#
#  Pourquoi : la table unique que rend une construction (étape table_unique)
#  ne se confond pas avec la Table unique 2024 annexée à l'art. A132-18-1 du
#  Code des assurances, embarquée (tables_embarquees()) et utilisable comme
#  table de comparaison. Les textes restitués (statuts, noms, mentions et
#  titres du rapport figé) qui désignent la table rendue, ou cette table avant
#  marge, la nomment « table unique construite par l'outil ». Ce contrôle
#  relève toute autre désignation (principe 7 des workflows : un contrôle
#  récurrent est un script).
#
#  Méthode : chaque *.R du dossier R/ est lu par parse(keep.source = TRUE), en
#  UTF-8 quelle que soit la locale (analyser_fichier(), #213) ; les jetons
#  STR_CONST de getParseData() sont évalués (seul le code est lu, jamais un
#  commentaire) et regroupés par appel (parent de leur expression : les
#  morceaux d'un paste() sont concaténés avec une espace, ceux d'un paste0()
#  sans séparateur), de sorte qu'un texte coupé entre deux chaînes est lu
#  entier. Dans chaque texte, les espaces insécables (U+00A0, U+202F) sont
#  d'abord lus comme des espaces (normaliser_espaces(), un caractère pour un
#  caractère : positions inchangées), puis le MOTIF (singulier, pluriel,
#  « table(s) unique(s) », espaces quelconques, casse quelconque, « TABLE
#  UNIQUE » compris) est une occurrence, sauf s'il est suivi de « construite(s) par l'outil », de
#  « 2024 » (Table unique 2024) ou de « pour tous » (lettre de l'art.
#  A132-18-1).
#  Hors champ, écartés mécaniquement (M983) : les chaînes placées sous un
#  appel à refuser(), stop() ou hors() (refus et erreurs de programmation, à
#  toute profondeur, préfixe base:: admis), ou à un relais de refuser() de
#  RELAIS_REFUSER (refus_plan(), auxiliaire local de valider_plan()), et
#  celles de l'affectation de premier niveau de PARAMETRES_ETAPES (noms
#  d'étape et de paramètre, domaines du schéma du plan). Garde des relais :
#  un relais appelé dans le dossier doit y être défini, à chacune de ses
#  définitions, comme une fonction dont le corps est un appel de refuser()
#  (corps nu ou dernière instruction d'un bloc { }) ; sinon écart (un nom de
#  RELAIS_REFUSER qui ne relaierait plus refuser() n'écarte rien en silence).
#
#  Exceptions : une occurrence admise l'est par une ligne de
#  table_unique_admises.csv (colonnes fichier, fonction, extrait, classe,
#  motif, decision) : `fonction` est le nom affecté au premier niveau qui
#  contient la chaîne, `extrait` un passage littéral du texte concaténé qui
#  contient l'occurrence en entier ; une ligne couvre toutes les occurrences
#  comprises dans un passage `extrait` de sa fonction ; une ligne sans
#  occurrence couverte est périmée, et fait échouer le contrôle ; une ligne en
#  double ou sans motif ni décision aussi.
#
#  Limites (faux négatifs, écartés avec leur raison) : un texte construit à
#  l'exécution à partir de variables (paste(a, "unique") où a vaut « table »),
#  ou réparti entre deux appels imbriqués (paste(paste("la table"),
#  "unique")) ; un message de refus formé hors de l'appel à refuser() puis
#  transmis par une variable (defaut <- formuler(...)), ou par un auxiliaire
#  absent de RELAIS_REFUSER, n'est pas écarté mécaniquement : il entre au
#  CSV (classe refus, M983) ; un relais de RELAIS_REFUSER qui n'est plus
#  appelé n'est pas signalé (il n'écarte rien) ; une exception dont
#  l'extrait contient une espace insécable ne couvre rien (l'extrait est
#  cherché dans le texte normalisé) ; les fichiers hors de R/ (tests/, app/) ; à
#  l'inverse (faux positif possible), deux chaînes voisines d'un même appel
#  sans lien (deux éléments d'une liste) sont concaténées.
#
#  Usage : Rscript tests/controles/table_unique_construite.R [dossier R/ [exceptions]]
#  Sans argument : R/ à la racine du dépôt et table_unique_admises.csv à côté
#  du script ; `exceptions` (témoins) : fichier CSV de mêmes colonnes qui le
#  remplace. Code de sortie 1 en cas d'écart, ou si aucun fichier n'est lu
#  (contrôle vide). Sourcé (tests), le fichier ne fait que définir les
#  fonctions.
# -----------------------------------------------------------------------------

MOTIF <- paste0("(?i)(?>table\\(s\\)\\s+unique\\(s\\)|tables?\\s+uniques?)(?!\\w)",
                "(?!\\s+construite(?:s|\\(s\\))?\\s+par\\s+l'outil)(?!\\s+2024)(?!\\s+pour\\s+tous)")
RELAIS_REFUSER <- "refus_plan"
APPELS_HORS_CHAMP <- c("refuser", "stop", "hors", RELAIS_REFUSER)
AFFECTATIONS_HORS_CHAMP <- "PARAMETRES_ETAPES"
COLONNES <- c("fichier", "fonction", "extrait", "classe", "motif", "decision")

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

# Textes d'une analyse syntaxique `ex` (parse(keep.source = TRUE)), regroupés
# par appel : data.frame(ligne (première ligne du groupe), fonction (nom
# affecté au premier niveau, "(premier niveau)" sinon), texte, ecartes (nombre
# de chaînes du groupe hors champ)). Seules les chaînes dans le champ sont
# concaténées (texte vide si toutes sont hors champ).
textes <- function(ex) {
  vide <- data.frame(ligne = integer(0), fonction = character(0), texte = character(0), ecartes = integer(0),
                     stringsAsFactors = FALSE)
  pd <- utils::getParseData(ex)
  if (is.null(pd) || !any(pd$token == "STR_CONST")) return(vide)
  pd <- pd[order(pd$line1, pd$col1), , drop = FALSE]
  # Indices de ligne de pd : parent de chaque noeud (NA à la racine) et
  # enfants de chaque noeud, dans l'ordre du source.
  pere <- match(pd$parent, pd$id)
  enfants <- split(seq_len(nrow(pd)), factor(pere, levels = seq_len(nrow(pd))))
  # Nom de la fonction appelée par le noeud d'appel i ("" sinon) : premier
  # enfant expr, dont un enfant est SYMBOL_FUNCTION_CALL (préfixe base:: admis).
  nom_appel <- function(i) {
    e <- enfants[[i]]
    if (!length(e) || pd$token[e[1L]] != "expr") return("")
    f <- enfants[[e[1L]]]
    t <- pd$text[f][pd$token[f] == "SYMBOL_FUNCTION_CALL"]
    if (length(t) == 1L) t else ""
  }
  # Noeuds hors champ : l'expression d'appel de refuser(), stop(), hors()
  # (SYMBOL_FUNCTION_CALL -> expr de la fonction -> expr de l'appel) ;
  # l'affectation de premier niveau de PARAMETRES_ETAPES.
  fc <- which(pd$token == "SYMBOL_FUNCTION_CALL" & pd$text %in% APPELS_HORS_CHAMP)
  hors_champ <- pere[pere[fc]]
  racines <- which(is.na(pere) & pd$token == "expr")
  nom_racine <- rep("(premier niveau)", nrow(pd))
  for (r in racines) {
    e <- enfants[[r]]
    if (length(e) >= 3L && pd$token[e[2L]] %in% c("LEFT_ASSIGN", "EQ_ASSIGN") && pd$token[e[1L]] == "expr") {
      f <- enfants[[e[1L]]]
      if (length(f) == 1L && pd$token[f] == "SYMBOL") {
        nom_racine[r] <- pd$text[f]
        if (pd$text[f] %in% AFFECTATIONS_HORS_CHAMP) hors_champ <- c(hors_champ, r)
      }
    }
  }
  s <- which(pd$token == "STR_CONST")
  ancetres <- lapply(s, function(i) { a <- integer(0); repeat { i <- pere[i]; if (is.na(i)) break; a <- c(a, i) }; a })
  ecartee <- vapply(ancetres, function(a) any(a %in% hors_champ), NA)
  racine <- vapply(ancetres, function(a) a[length(a)], 0L)
  valeur <- vapply(pd$text[s], function(t) {
    v <- tryCatch(eval(parse(text = t, keep.source = FALSE, encoding = "UTF-8")[[1L]]), error = function(e) NA_character_)
    if (is.character(v) && length(v) == 1L && !is.na(v)) enc2utf8(v) else ""
  }, "", USE.NAMES = FALSE)
  # Groupe d'une chaîne : l'appel paste() ou paste0() dont elle est un
  # argument non nommé (texte coupé entre plusieurs chaînes), elle seule
  # sinon (deux éléments d'une liste ne sont pas concaténés).
  expr_chaine <- pere[s]
  appel <- pere[expr_chaine]
  nomme <- function(e, g) { f <- enfants[[g]]; k <- match(e, f); k > 1L && pd$token[f[k - 1L]] == "EQ_SUB" }
  colle <- vapply(seq_along(s), function(j) !is.na(appel[j]) && nom_appel(appel[j]) %in% c("paste", "paste0") &&
                    !nomme(expr_chaine[j], appel[j]), NA)
  groupe <- ifelse(colle, appel, -s)
  r <- list()
  for (g in unique(groupe)) {
    k <- which(groupe == g)
    garde <- k[!ecartee[k]]
    sep <- if (g > 0L && nom_appel(g) == "paste0") "" else " "
    r[[length(r) + 1L]] <- data.frame(ligne = min(pd$line1[s[k]]), fonction = nom_racine[racine[k[1L]]],
                                      texte = if (length(garde)) paste(valeur[garde], collapse = sep) else "",
                                      ecartes = sum(ecartee[k]), stringsAsFactors = FALSE)
  }
  do.call(rbind, r)
}

# Texte en octets UTF-8, sans marque de codage (comme octets_bruts() de
# tests/controles/locale_c.R) : les messages du contrôle, dont les guillemets
# « » sont des octets lus en locale native, mêlent ces octets et des textes
# lus en UTF-8 ; sous LC_ALL=C, sprintf() d'une chaîne marquée UTF-8 traduit
# vers le natif les octets non marqués du format en « <c3><a9> » (mesuré, R 4.3.3).
octets_bruts <- function(x) { Encoding(x) <- "unknown"; x }

# Occurrences du MOTIF dans un texte : data.frame(debut, fin) (caractères).
# Relais de refuser() appelés dans une analyse syntaxique `ex` (noms de
# RELAIS_REFUSER).
relais_appeles <- function(ex) {
  pd <- utils::getParseData(ex)
  if (is.null(pd)) character(0) else unique(pd$text[pd$token == "SYMBOL_FUNCTION_CALL" & pd$text %in% RELAIS_REFUSER])
}
# Définitions du relais `r` dans `ex` (fichier `f`) : "relais" pour une
# fonction dont le corps est un appel de refuser() (corps nu, ou dernière
# instruction d'un bloc { }), "<f>:<ligne>" pour toute autre définition.
relais_definis <- function(ex, r, f) {
  pd <- utils::getParseData(ex)
  if (is.null(pd)) return(character(0))
  sym <- pd[pd$token == "SYMBOL" & pd$text == r, , drop = FALSE]
  res <- character(0)
  for (k in seq_len(nrow(sym))) {
    e <- pd$parent[pd$id == sym$parent[k]]
    if (!length(e) || e == 0L) next
    enf <- pd[pd$parent == e, , drop = FALSE]
    enf <- enf[order(enf$line1, enf$col1), , drop = FALSE]
    if (nrow(enf) < 3L || enf$id[1L] != sym$parent[k] || !enf$token[2L] %in% c("LEFT_ASSIGN", "EQ_ASSIGN")) next
    v <- tryCatch(parse(text = utils::getParseText(pd, enf$id[3L]), keep.source = FALSE)[[1L]], error = function(err) NULL)
    corps <- if (is.call(v) && identical(v[[1L]], as.name("function"))) v[[3L]] else NULL
    if (is.call(corps) && identical(corps[[1L]], as.name("{")) && length(corps) > 1L) corps <- corps[[length(corps)]]
    ok <- is.call(corps) && (identical(corps[[1L]], as.name("refuser")) ||
                               (is.call(corps[[1L]]) && identical(corps[[1L]][[3L]], as.name("refuser"))))
    res <- c(res, if (ok) "relais" else sprintf("%s:%d", f, sym$line1[k]))
  }
  res
}

# Espaces insécables (U+00A0, U+202F) lues comme des espaces.
normaliser_espaces <- function(x) gsub("[\u00a0\u202f]", " ", x)

occurrences_motif <- function(x) {
  m <- gregexpr(MOTIF, x, perl = TRUE)[[1L]]
  if (m[1L] < 0L) return(data.frame(debut = integer(0), fin = integer(0)))
  data.frame(debut = as.integer(m), fin = as.integer(m) + attr(m, "match.length") - 1L)
}

# Vrai si l'occurrence [debut, fin] de `x` est comprise dans un passage
# littéral `extrait` de `x`.
couverte_par <- function(x, debut, fin, extrait) {
  p <- gregexpr(extrait, x, fixed = TRUE)[[1L]]
  if (p[1L] < 0L) return(FALSE)
  any(p <= debut & fin <= p + nchar(extrait) - 1L)
}

# Écarts d'un dossier R/ : list(ecarts, fichiers (lus), occurrences
# (relevées), couvertes (par une exception)).
analyser <- function(dossier, exceptions) {
  if (!dir.exists(dossier)) return(list(ecarts = sprintf("dossier absent : %s", dossier), fichiers = character(0),
                                        occurrences = 0L, couvertes = 0L))
  fichiers <- sort(list.files(dossier, pattern = "\\.[Rr]$"))
  ecarts <- character(0)
  if (!length(fichiers)) ecarts <- sprintf("aucun fichier R lu dans %s (contrôle vide)", dossier)
  exceptions$employee <- rep(FALSE, nrow(exceptions))
  n_occ <- 0L; n_couvertes <- 0L
  appels_relais <- character(0)
  definitions_relais <- stats::setNames(rep(list(character(0)), length(RELAIS_REFUSER)), RELAIS_REFUSER)
  for (f in fichiers) {
    ex <- tryCatch(analyser_fichier(file.path(dossier, f), keep.source = TRUE), error = function(e) e)
    if (inherits(ex, "error")) {
      ecarts <- c(ecarts, sprintf("%s : lecture impossible : %s", f, conditionMessage(ex)))
      next
    }
    tx <- textes(ex)
    tx$texte <- normaliser_espaces(tx$texte)
    appels_relais <- union(appels_relais, relais_appeles(ex))
    for (r in names(definitions_relais)) definitions_relais[[r]] <- c(definitions_relais[[r]], relais_definis(ex, r, f))
    for (g in seq_len(nrow(tx))) {
      o <- occurrences_motif(tx$texte[g])
      for (k in seq_len(nrow(o))) {
        n_occ <- n_occ + 1L
        i <- which(exceptions$fichier == f & exceptions$fonction == tx$fonction[g] &
                     vapply(exceptions$extrait, function(e) couverte_par(tx$texte[g], o$debut[k], o$fin[k], e), NA))
        if (length(i)) { exceptions$employee[i] <- TRUE; n_couvertes <- n_couvertes + 1L; next }
        ecarts <- c(ecarts, sprintf("%s:%d : « %s » sans « construite par l'outil », dans %s : « %s » : écrire « table unique construite par l'outil » (règle A2, M982), ou, hors champ, une ligne de table_unique_admises.csv",
                                    octets_bruts(f), tx$ligne[g], octets_bruts(substr(tx$texte[g], o$debut[k], o$fin[k])),
                                    octets_bruts(tx$fonction[g]),
                                    octets_bruts(substr(tx$texte[g], max(1L, o$debut[k] - 40L), o$fin[k] + 40L))))
      }
    }
  }
  for (r in appels_relais) {
    d <- definitions_relais[[r]]
    if (!length(d) || any(d != "relais"))
      ecarts <- c(ecarts, sprintf("relais %s() appelé mais %s : ses chaînes ne peuvent être écartées comme des refus (RELAIS_REFUSER)",
                                  r, if (!length(d)) "non défini dans le dossier"
                                     else paste("défini autrement que comme un appel de refuser() :", paste(d[d != "relais"], collapse = ", "))))
  }
  for (i in which(!exceptions$employee))
    ecarts <- c(ecarts, sprintf("exception périmée (aucune occurrence couverte) : %s, %s, « %s »",
                                octets_bruts(exceptions$fichier[i]), octets_bruts(exceptions$fonction[i]),
                                octets_bruts(exceptions$extrait[i])))
  list(ecarts = ecarts, fichiers = fichiers, occurrences = n_occ, couvertes = n_couvertes)
}

lire_exceptions <- function(chemin) {
  x <- utils::read.csv(chemin, colClasses = "character", encoding = "UTF-8")
  if (!identical(names(x), COLONNES))
    stop(sprintf("%s : colonnes %s attendues", chemin, paste(COLONNES, collapse = ", ")), call. = FALSE)
  for (n in COLONNES) x[[n]] <- enc2utf8(x[[n]])
  x
}

principal <- function(args = commandArgs(trailingOnly = TRUE)) {
  script <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  racine <- dirname(dirname(dirname(normalizePath(script))))
  dossier <- if (length(args) >= 1L) args[1L] else file.path(racine, "R")
  chemin <- if (length(args) >= 2L) args[2L] else file.path(dirname(normalizePath(script)), "table_unique_admises.csv")
  exceptions <- lire_exceptions(chemin)
  cat("Table unique construite par l'outil (règle A2) :", dossier, "\n")
  if (anyDuplicated(exceptions[c("fichier", "fonction", "extrait")]) ||
      any(!nzchar(exceptions$extrait) | !nzchar(exceptions$motif) | !nzchar(exceptions$decision))) {
    cat("  ECHEC : liste d'exceptions : ligne en double, ou sans extrait, motif ou décision\n")
    quit(save = "no", status = 1L)
  }
  r <- analyser(dossier, exceptions)
  cat(sprintf("  %d fichier(s) lu(s) ; %d occurrence(s) relevée(s), dont %d couverte(s) par une exception ; %d exception(s)\n",
              length(r$fichiers), r$occurrences, r$couvertes, nrow(exceptions)))
  if (length(r$ecarts)) {
    cat(paste0("  ECHEC : ", r$ecarts, "\n"), sep = "")
    if (identical(Sys.getenv("GITHUB_ACTIONS"), "true"))
      cat("::error title=Table unique construite par l'outil::", paste(r$ecarts, collapse = " ; "), "\n", sep = "")
    quit(save = "no", status = 1L)
  }
  cat("  OK : toute table unique restituée est « construite par l'outil », hors champ et exceptions admises.\n")
  invisible(TRUE)
}

if (sys.nframe() == 0L) principal()
