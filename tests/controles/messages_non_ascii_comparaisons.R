# -----------------------------------------------------------------------------
#  tests/controles/messages_non_ascii_comparaisons.R : comparaison exacte d'un
#  fragment non ASCII du message d'une erreur de programmation (#405 ; suite de
#  #375, correction 8eb3257), en R de base, sans charger tablexp
#
#  Pourquoi : hors UTF-8, stop() rend « é » en « <U+00E9> » dans le message
#  d'une erreur de programmation (stop() simple de R/, texte natif non marqué).
#  Un test qui compare un fragment non ASCII de ce message (endsWith(
#  conditionMessage(e), "... négatif ..."), identical(), ==, grepl(fixed =
#  TRUE)) réussit en UTF-8 et échoue sous la locale C : l'étape « Locale C :
#  tests unitaires » de la CI a échoué ainsi sur 2d9fbde (garde D de
#  attendus_cellules()). Le message d'un refus (classe refus_tablexp) est
#  marqué UTF-8 (#86, #94) : sa comparaison n'a pas ce défaut. La précaution
#  (comparer les parties ASCII du message) n'était que commentée.
#
#  Méthode : chaque tests/unitaires/*.R est lu par parse(keep.source = TRUE),
#  en UTF-8 quelle que soit la locale (analyser_fichier(), #213), et analysé
#  sur l'arbre de utils::getParseData() (appels, non lignes). Est examinée
#  toute comparaison exacte : appel de startsWith(), endsWith(), identical(),
#  grepl() avec fixed = TRUE (nommé), opérateur == ou !=. Elle est signalée si
#  elle réunit trois conditions :
#    1. un de ses arguments porte un message de condition : il contient un
#       appel de conditionMessage() ou le champ x$message, ou un symbole ou un
#       appel dont le nom est affecté (<-, <<-, =) à une expression qui en
#       contient un,
#       dans la même expression de premier niveau (ou dans tout le fichier si
#       l'affectation est de premier niveau) ;
#    2. une constante chaîne de la comparaison, hors de conditionMessage(...),
#       contient un caractère non ASCII, une fois évaluée (caractère littéral
#       ou échappement \u, \U{...}, \x au-delà de 0x7F) ;
#    3. le message est celui d'une erreur de programmation, reconnu à l'un de
#       ces indices (critère fixé sur l'inventaire de tests/unitaires, voir le
#       commentaire du test dans test_controles_depot_code.R) :
#         P1 : une constante chaîne de la comparaison cite « erreur de
#              programmation » (la plupart des stop() de R/ l'écrivent) ;
#         P2 : la comparaison est un opérande d'une conjonction (&&) dont un
#              autre opérande est !inherits(., "refus_tablexp") ; la remontée
#              traverse les parenthèses, ! et les enveloppes isTRUE(), any() et
#              all() : !identical(...), isTRUE(grepl(...)), any(grepl(...)) ;
#         P3 : la comparaison est dans la branche d'un if où l'objet n'est pas
#              un refus : if (!inherits(., "refus_tablexp")) <ici>, ou
#              if (inherits(., "refus_tablexp")) ... else <ici>.
#  Une comparaison de refus (inherits(., "refus_tablexp") positif, message de
#  formuler() marqué UTF-8) n'est donc pas signalée, même avec une constante
#  non ASCII : à f48b973, 139 comparaisons réunissent les conditions 1 et 2,
#  aucune n'est de la forme P1, P2 ou P3 (le décompte est imprimé).
#  Correction attendue d'un signalement : comparer des parties ASCII du message
#  (début et fin, ou un fragment), comme dans test_attendus_hors_plage.R
#  depuis 8eb3257 ; sinon, entrée d'EXCEPTIONS (liste fermée et justifiée).
#
#  Exceptions : EXCEPTIONS (fichier, extrait, raison) ; une exception couvre
#  toute comparaison du fichier dont le texte (blancs réduits) contient
#  `extrait` ; chacune sert au moins une fois (sinon elle est périmée) ; jamais
#  de numéro de ligne.
#
#  Limites (L1 à L4), mesurées sur l'inventaire courant par le décompte imprimé :
#    L1 : le critère P est syntaxique. Un message de stop() sans « erreur de
#         programmation » (par ex. outils.R, refus_tablexp() : 'module' doit
#         être...) comparé hors d'une conjonction ou d'un if qui testent
#         refus_tablexp n'est pas reconnu comme tel et n'est pas signalé. Trois
#         formes d'un objet qui n'est pas un refus ne sont pas reconnues : la
#         partie droite de inherits(., "refus_tablexp") || <comparaison> ;
#         if (inherits(e, "simpleError")) <comparaison> ; le gestionnaire
#         error = placé après refus_tablexp = dans un tryCatch() ;
#    L2 : ne sont pas vus : la constante comparée portée par une variable
#         (grepl(s, conditionMessage(r), fixed = TRUE) avec s affecté ailleurs) ;
#         une fonction de comparaison passée en argument (vapply(fragments,
#         grepl, NA, conditionMessage(r), fixed = TRUE)) ; le pipe natif ; un
#         opérateur écrit en appel (`==`(a, b)) ; grepl() sans fixed (motif
#         regex) ; %in% ; une constante dont le jeton atteint environ 1000
#         octets (tronqué par getParseData() ; valeur_chaine() rend NA, la
#         constante est écartée) ; le message lu autrement que par conditionMessage() ou
#         x$message (x[["message"]], unlist(), format()) ;
#    L3 : la portée d'un porteur de message est l'expression de premier niveau
#         de son affectation : un symbole réemployé ailleurs sous le même nom
#         dans cette expression compte comme porteur ;
#    L4 : seuls les fichiers tests/unitaires/*.R sont lus.
#
#  Usage : Rscript tests/controles/messages_non_ascii_comparaisons.R
#          [dossier de tests unitaires [exceptions]]
#  Sans argument : tests/unitaires à la racine du dépôt et la liste EXCEPTIONS
#  ci-dessous ; `exceptions` (témoins) : fichier CSV de mêmes colonnes qui la
#  remplace. Un signalement par ligne (fichier:ligne, comparaison) ; code de
#  sortie 1 en cas d'écart, 0 sinon. Sourcé (tests), le fichier ne fait que
#  définir ses fonctions.
# -----------------------------------------------------------------------------

# Exceptions : une ligne par comparaison (ou famille de comparaisons) admise
# malgré les trois conditions, avec sa raison. Liste fermée ; vide à
# l'inventaire de #405 (mesuré : aucune comparaison de tests/unitaires ne la
# demande).
EXCEPTIONS <- data.frame(fichier = character(0), extrait = character(0), raison = character(0),
                         stringsAsFactors = FALSE)

# Fonctions de comparaison exacte examinées (grepl : seulement avec fixed = TRUE).
COMPARAISONS <- c("startsWith", "endsWith", "identical", "grepl")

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

ascii <- function(x) !grepl("[^\\001-\\177]", x, perl = TRUE, useBytes = TRUE)

# Valeur d'un jeton STR_CONST (texte de l'arbre, relu par le parseur) ; NA si
# le jeton est tronqué par getParseData() (chaîne de plus de 1000 caractères).
valeur_chaine <- function(texte) {
  if (grepl("^\\[[0-9]+ chars quoted with", texte)) return(NA_character_)
  tryCatch(eval(parse(text = texte, keep.source = FALSE)[[1L]]), error = function(e) NA_character_)
}

# Arbre d'un fichier : données d'analyse triées, enfants de chaque noeud (dans
# l'ordre du source), indice de ligne par identifiant.
lire_arbre <- function(chemin) {
  ex <- analyser_fichier(chemin, keep.source = TRUE)
  pd <- utils::getParseData(ex, includeText = NA)
  if (is.null(pd) || !nrow(pd)) return(NULL)
  pd <- pd[order(pd$line1, pd$col1, -pd$line2, -pd$col2), , drop = FALSE]
  # Accès par indice entier (une recherche par nom serait linéaire) : ix[id] =
  # ligne de pd ; fils[[i]] = lignes des enfants de la ligne i, dans l'ordre du source.
  ix <- integer(max(pd$id)); ix[pd$id] <- seq_len(nrow(pd))
  groupes <- split(seq_len(nrow(pd)), pd$parent)
  groupes <- groupes[as.integer(names(groupes)) > 0L]   # parent 0 : premier niveau
  fils <- vector("list", nrow(pd))
  fils[ix[as.integer(names(groupes))]] <- groupes
  list(pd = pd, ix = ix, fils = fils)
}

# Analyse d'un fichier : liste(examinees, avec_message, avec_non_ascii, signalements),
# où signalements est un data.frame (ligne, texte).
analyser_arbre <- function(a, exceptions_fichier) {
  pd <- a$pd; ix <- a$ix; fils <- a$fils
  enfants <- function(i) { f <- fils[[i]]; if (is.null(f)) integer(0) else f }
  # Les enfants d'un noeud sont triés par position : l'ordre du source.
  descendants <- function(i) {
    sortie <- integer(0); pile <- i
    while (length(pile)) { k <- enfants(pile[1L]); pile <- c(pile[-1L], k); sortie <- c(sortie, k) }
    sortie
  }
  parent_de <- function(i) { p <- pd$parent[i]; if (p <= 0L) NA_integer_ else ix[p] }
  haut_de <- function(i) { while (!is.na(p <- parent_de(i))) i <- p; i }  # expression de premier niveau
  texte_de <- function(i) gsub("\\s+", " ", paste(utils::getParseText(pd, pd$id[i]), collapse = " "))
  # Jeton `message` de x$message (le message d'une condition) : seul le champ
  # après `$` compte, non un symbole message (paramètre, variable).
  est_champ_message <- function(k) {
    if (pd$token[k] != "SYMBOL" || pd$text[k] != "message") return(FALSE)
    p <- parent_de(k)
    if (is.na(p)) return(FALSE)
    f <- enfants(p)
    length(f) == 3L && pd$token[f[2L]] == "'$'" && f[3L] == k
  }
  est_appel_nomme <- function(i, noms) {          # expr = appel de l'une des fonctions `noms`
    f <- enfants(i)
    if (length(f) < 3L || pd$token[f[1L]] != "expr" || pd$token[f[2L]] != "'('") return(FALSE)
    g <- enfants(f[1L]); g <- g[pd$token[g] == "SYMBOL_FUNCTION_CALL"]
    length(g) == 1L && pd$text[g] %in% noms
  }
  # Fonction appelée d'un noeud expr (dernier SYMBOL_FUNCTION_CALL du premier fils), ou NA.
  nom_appel <- function(i) {
    f <- enfants(i)
    if (length(f) < 3L || pd$token[f[1L]] != "expr" || pd$token[f[2L]] != "'('") return(NA_character_)
    g <- enfants(f[1L]); g <- g[pd$token[g] == "SYMBOL_FUNCTION_CALL"]
    if (length(g) == 1L) pd$text[g] else NA_character_
  }
  arguments <- function(i) { f <- enfants(i); f[pd$token[f] == "expr"][-1L] }  # sous-expressions, fonction exclue
  chaines <- function(ids) {                     # valeurs des constantes chaînes de sous-arbres
    ids <- ids[pd$token[ids] == "STR_CONST"]
    vapply(pd$text[ids], valeur_chaine, "", USE.NAMES = FALSE)
  }
  # Porteurs de message : affectations dont le membre droit contient
  # conditionMessage() (nom -> portées : indice de l'expression de premier
  # niveau, ou 0L pour tout le fichier), relevées en remontant depuis chaque
  # appel de conditionMessage().
  porteurs <- list()
  for (c0 in c(which(pd$token == "SYMBOL_FUNCTION_CALL" & pd$text == "conditionMessage"),
               which(vapply(seq_len(nrow(pd)), function(k) est_champ_message(k), NA)))) {
    k <- c0
    while (!is.na(i <- parent_de(k))) {
      k <- i
      f <- enfants(i)
      if (length(f) != 3L || !(pd$token[f[2L]] %in% c("LEFT_ASSIGN", "EQ_ASSIGN")) || pd$token[f[1L]] != "expr") next
      g <- enfants(f[1L])
      if (length(g) != 1L || !(pd$token[g] %in% c("SYMBOL", "STR_CONST"))) next
      nom <- if (pd$token[g] == "SYMBOL") pd$text[g] else valeur_chaine(pd$text[g])
      portee <- if (pd$parent[i] <= 0L) 0L else haut_de(i)
      porteurs[[nom]] <- unique(c(porteurs[[nom]], portee))
    }
  }
  porte_message <- function(ids, haut) {        # sous-arbres `ids` (noeuds) : conditionMessage(), $message ou porteur
    d <- ids[pd$token[ids] %in% c("SYMBOL", "SYMBOL_FUNCTION_CALL")]
    if (any(pd$token[d] == "SYMBOL_FUNCTION_CALL" & pd$text[d] == "conditionMessage")) return(TRUE)
    if (any(vapply(d, est_champ_message, NA))) return(TRUE)
    for (k in d) { p <- porteurs[[pd$text[k]]]; if (!is.null(p) && (0L %in% p || haut %in% p)) return(TRUE) }
    FALSE
  }
  # Indices : opérande !inherits(., "refus_tablexp") (negatif = TRUE) ou inherits(., "refus_tablexp").
  test_refus <- function(i, negatif) {
    i <- sans_parentheses(i)
    f <- enfants(i)
    if (negatif) {
      if (length(f) != 2L || pd$token[f[1L]] != "'!'") return(FALSE)
      i <- sans_parentheses(f[2L])
    }
    est_appel_nomme(i, "inherits") && "refus_tablexp" %in% chaines(descendants(i))
  }
  sans_parentheses <- function(i) {
    repeat { f <- enfants(i); if (length(f) == 3L && pd$token[f[1L]] == "'('" && pd$token[f[2L]] == "expr") i <- f[2L] else return(i) }
  }
  # P2 : opérandes de la conjonction (&&) la plus large qui contient i. La
  # remontée traverse les parenthèses, la négation ! et les enveloppes isTRUE(),
  # any() et all() (!identical(...), isTRUE(grepl(...)), any(grepl(...))) tant
  # qu'aucun && n'a été franchi : au-delà, ! et les enveloppes portent sur la
  # conjonction entière, dont feuilles() relève les opérandes (sinon
  # l'opérande !inherits(...) serait caché sous l'enveloppe).
  ENVELOPPES <- c("isTRUE", "any", "all")
  operandes_conjonction <- function(i) {
    racine <- i
    franchi <- FALSE
    repeat {
      p <- parent_de(racine)
      if (is.na(p)) break
      fp <- enfants(p)
      if (length(fp) == 3L && pd$token[fp[2L]] == "AND2") { racine <- p; franchi <- TRUE }
      else if (length(fp) == 3L && pd$token[fp[1L]] == "'('") racine <- p
      else if (!franchi && length(fp) == 2L && pd$token[fp[1L]] == "'!'") racine <- p
      else if (!franchi && !is.na(nom_appel(p)) && nom_appel(p) %in% ENVELOPPES && racine %in% arguments(p)) racine <- p
      else break
    }
    feuilles <- function(k) {
      f <- enfants(k)
      if (length(f) == 3L && pd$token[f[2L]] == "AND2") c(feuilles(f[1L]), feuilles(f[3L]))
      else if (length(f) == 3L && pd$token[f[1L]] == "'('" && pd$token[f[2L]] == "expr") feuilles(f[2L])
      else k
    }
    feuilles(racine)
  }
  # P3 : i est dans une branche d'if où l'objet n'est pas un refus.
  dans_branche_non_refus <- function(i) {
    k <- i
    while (!is.na(p <- parent_de(k))) {
      f <- enfants(p)
      if (length(f) >= 5L && pd$token[f[1L]] == "IF") {
        cond <- f[3L]
        oui <- f[5L]; non <- if (length(f) >= 7L) f[7L] else NA_integer_
        if (k == oui && test_refus(cond, TRUE)) return(TRUE)
        if (!is.na(non) && k == non && test_refus(cond, FALSE)) return(TRUE)
      }
      k <- p
    }
    FALSE
  }
  examinees <- 0L; avec_message <- 0L; avec_non_ascii <- 0L
  sig <- data.frame(ligne = integer(0), texte = character(0), stringsAsFactors = FALSE)
  exceptions_employees <- rep(FALSE, length(exceptions_fichier))
  for (i in which(pd$token == "expr")) {
    f <- enfants(i)
    args <- NULL
    if (length(f) == 3L && pd$token[f[1L]] == "expr" && pd$token[f[2L]] %in% c("EQ", "NE") && pd$token[f[3L]] == "expr") {
      args <- f[c(1L, 3L)]
    } else {
      n <- nom_appel(i)
      if (!is.na(n) && n %in% COMPARAISONS) {
        if (n == "grepl") {
          eq <- which(pd$token[f] == "SYMBOL_SUB" & pd$text[f] == "fixed")
          # Valeur de fixed : TRUE (NUM_CONST) ou T (SYMBOL), seul fils de l'expression.
          valeur <- if (length(eq) == 1L && eq + 2L <= length(f)) pd$text[enfants(f[eq + 2L])] else character(0)
          if (!identical(valeur, "TRUE") && !identical(valeur, "T")) next
        }
        args <- arguments(i)
      }
    }
    if (is.null(args)) next
    examinees <- examinees + 1L
    haut <- haut_de(i)
    sous <- lapply(args, function(a) c(a, descendants(a)))
    if (!any(vapply(sous, porte_message, NA, haut = haut))) next
    avec_message <- avec_message + 1L
    # Constantes de la comparaison, hors des appels de conditionMessage(...).
    dans_cm <- unlist(lapply(unlist(sous), function(k)
      if (pd$token[k] == "expr" && identical(nom_appel(k), "conditionMessage")) c(k, descendants(k))))
    constantes <- chaines(setdiff(unlist(sous), dans_cm))
    constantes <- constantes[!is.na(constantes)]
    if (!any(!ascii(constantes))) next
    avec_non_ascii <- avec_non_ascii + 1L
    programmation <- any(grepl("erreur de programmation", constantes, fixed = TRUE)) ||
      any(vapply(setdiff(operandes_conjonction(i), i), test_refus, NA, negatif = TRUE)) ||
      dans_branche_non_refus(i)
    if (!programmation) next
    texte <- texte_de(i)
    couvert <- vapply(exceptions_fichier, function(e) grepl(e, texte, fixed = TRUE), NA)
    exceptions_employees <- exceptions_employees | couvert
    if (any(couvert)) next
    sig[nrow(sig) + 1L, ] <- list(pd$line1[i], texte)
  }
  list(examinees = examinees, avec_message = avec_message, avec_non_ascii = avec_non_ascii,
       signalements = sig, exceptions_employees = exceptions_employees)
}

analyser <- function(dossier, exceptions) {
  fichiers <- sort(list.files(dossier, pattern = "\\.[Rr]$", full.names = TRUE))
  ecarts <- character(0)
  compte <- c(fichiers = length(fichiers), examinees = 0L, avec_message = 0L, avec_non_ascii = 0L, signalees = 0L)
  employee <- rep(FALSE, nrow(exceptions))
  if (!length(fichiers)) return(list(ecarts = sprintf("aucun fichier R dans %s", dossier), compte = compte,
                                     exceptions = exceptions, employee = employee))
  for (f in fichiers) {
    fichier <- basename(f)
    a <- tryCatch(lire_arbre(f), error = function(e) e)
    if (inherits(a, "error")) {
      ecarts <- c(ecarts, sprintf("%s : illisible (%s)", fichier, conditionMessage(a)))
      next
    }
    if (is.null(a)) next
    sel <- which(exceptions$fichier == fichier)
    r <- analyser_arbre(a, exceptions$extrait[sel])
    employee[sel] <- employee[sel] | r$exceptions_employees
    compte[c("examinees", "avec_message", "avec_non_ascii")] <-
      compte[c("examinees", "avec_message", "avec_non_ascii")] + c(r$examinees, r$avec_message, r$avec_non_ascii)
    compte[["signalees"]] <- compte[["signalees"]] + nrow(r$signalements)
    for (k in seq_len(nrow(r$signalements)))
      ecarts <- c(ecarts, sprintf("%s:%d : comparaison exacte d'un fragment non ASCII d'un message d'erreur de programmation (stop() simple), rendu en <U+XXXX> hors UTF-8 ; comparer des parties ASCII : %s",
                                  fichier, r$signalements$ligne[k], substr(r$signalements$texte[k], 1L, 120L)))
  }
  for (i in which(!employee))
    ecarts <- c(ecarts, sprintf("exception périmée (aucune comparaison) : %s, %s", exceptions$fichier[i], exceptions$extrait[i]))
  list(ecarts = ecarts, compte = compte, exceptions = exceptions, employee = employee)
}

lire_exceptions <- function(chemin) {
  x <- utils::read.csv(chemin, colClasses = "character", encoding = "UTF-8")
  attendues <- c("fichier", "extrait", "raison")
  if (!identical(names(x), attendues))
    stop(sprintf("%s : colonnes %s attendues", chemin, paste(attendues, collapse = ", ")), call. = FALSE)
  x
}

principal <- function(args = commandArgs(trailingOnly = TRUE)) {
  script <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  racine <- dirname(dirname(dirname(normalizePath(script))))
  dossier <- if (length(args) >= 1L) args[1L] else file.path(racine, "tests", "unitaires")
  exceptions <- if (length(args) >= 2L) lire_exceptions(args[2L]) else EXCEPTIONS
  cat("Comparaisons exactes de messages non ASCII (#405) :", dossier, "\n")
  if (anyDuplicated(exceptions[c("fichier", "extrait")]) || any(!nzchar(exceptions$raison)) || any(!nzchar(exceptions$extrait))) {
    cat("  ECHEC : liste d'exceptions : ligne en double, sans extrait ou sans raison\n")
    quit(save = "no", status = 1L)
  }
  r <- analyser(dossier, exceptions)
  cat(sprintf("  %d fichier(s) ; %d comparaison(s) exacte(s) examinée(s) ; %d portent un message de condition ; %d avec une constante non ASCII ; %d signalée(s) ; %d exception(s)\n",
              r$compte[["fichiers"]], r$compte[["examinees"]], r$compte[["avec_message"]], r$compte[["avec_non_ascii"]],
              r$compte[["signalees"]], nrow(r$exceptions)))
  if (length(r$ecarts)) {
    cat(paste0("  ECHEC : ", r$ecarts, "\n"), sep = "")
    if (identical(Sys.getenv("GITHUB_ACTIONS"), "true"))
      cat("::error title=Comparaisons de messages non ASCII::", paste(r$ecarts, collapse = " ; "), "\n", sep = "")
    quit(save = "no", status = 1L)
  }
  cat("  OK : aucune comparaison exacte d'un fragment non ASCII du message d'une erreur de programmation.\n")
  invisible(TRUE)
}

if (sys.nframe() == 0L) principal()
