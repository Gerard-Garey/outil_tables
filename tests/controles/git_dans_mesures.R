# -----------------------------------------------------------------------------
#  tests/controles/git_dans_mesures.R : aucun appel direct à git dans
#  tests/mesures/, hors de l'aide outils_etat_arbre.R (issue #486, suite de
#  #481 ; #468)
#
#  Pourquoi : #481 a remplacé sept copies de la lecture de l'état de l'arbre
#  git par une aide unique, tests/mesures/outils_etat_arbre.R (contrôle de la
#  racine, codes de sortie lus). Une copie nouvelle (system2("git", ...))
#  recréerait le défaut relevé par #468 et #481 : sortie vide d'un arbre
#  propre confondue avec l'absence de git, dépôt englobant pris pour l'arbre
#  mesuré. Ce contrôle l'interdit (principe 7 des workflows : un contrôle
#  récurrent est un script).
#
#  Méthode : chaque *.R de tests/mesures/ (sous-dossiers compris, sauf
#  l'aide, AIDE ci-dessous) est lu par parse(keep.source = TRUE), en UTF-8
#  quelle que soit la locale (analyser_fichier(), #213), et
#  utils::getParseData() : seul le code est relevé, jamais un commentaire. Deux
#  motifs, sur les chaînes littérales (STR_CONST) :
#    G1  la chaîne est le nom de la commande, « git » (ou un chemin qui s'y
#        termine, « git.exe » admis), où qu'elle soit : argument de system2()
#        ou de Sys.which(), valeur d'une variable, élément de paste() ;
#    G2  la chaîne contient la commande git, ou en est le dernier mot,
#        suivie d'une espace, d'une apostrophe, d'un guillemet, de ; | & ) ou
#        d'une apostrophe inverse, ou de la fin de la chaîne (« git status
#        --porcelain », « -c 'git status' », « cd x && git log », « cd x &&
#        git » dont l'argument suit dans un autre élément de paste(),
#        « sh -c git », « exec git »), précédée d'un début de chaîne, d'une
#        espace, d'une apostrophe, d'un guillemet, de ; | & ( ou d'une
#        apostrophe inverse (« $(git ... », « (git ... », « `git ... »), ou
#        d'un séparateur de chemin (« /usr/bin/git status » ; « git.exe »
#        admis), dans les arguments d'un appel à system(), system2(), shell()
#        ou pipe() (forme qualifiée base:: comprise). Une chaîne qui est
#        seulement « git » (ou un chemin qui s'y termine) est G1, jamais G2 :
#        system2("git", ...) n'est relevé qu'une fois.
#  Une chaîne de message qui contient « git » hors de ces appels n'est pas
#  relevée ; dans ces appels, un argument qui cite le mot « git » entre
#  espaces ou en fin de chaîne (system2("echo", "voir git status"),
#  system2("echo", "voir git")) l'est, faute de pouvoir le distinguer d'une
#  commande. Une chaîne de plus de 1000 caractères, que getParseData()
#  abrège, est lue en entier par utils::getParseText().
#
#  Limites (faux négatifs) : la commande reconstruite à l'exécution
#  (paste0("gi", "t"), commande lue d'un fichier ou de l'environnement) n'est
#  pas vue, ni une commande rangée dans une variable (cmd <- "git status";
#  system(cmd) : seule la chaîne « git » seule est relevée, où qu'elle soit) ;
#  ni un appel de processus qui n'est pas nommé system, system2, shell ou
#  pipe : fonction aliasée (f <- base::system; f("git status")),
#  processx::run(), do.call(system, list("git status")) ; la casse est celle
#  de git en minuscules : « GIT » ou « Git » n'est pas relevé, ni « git »
#  collé à d'autres caractères (« xgit status », « gitk ») ; une chaîne où git
#  suit un caractère hors de la classe de gauche (« x=git », « {git ») ou
#  précède un caractère hors de celle de droite (« git: ») ; les fichiers de
#  tests/mesures/ qui ne sont pas du R (lisezmoi.md, scripts shell) ; l'aide
#  n'est pas contrôlée (c'est la seule copie admise) ; le contrôle est limité
#  à tests/mesures/ : les deux autres usages légitimes de system2("git")
#  sont tests/controles/commits_empreinte_code.R et tests/unitaires/
#  test_controles_depot_ci.R, hors du champ.
#
#  Usage : Rscript tests/controles/git_dans_mesures.R [racine du dépôt]
#  Sans argument : la racine du dépôt. Code de sortie 1 en cas d'écart, ou si
#  aucun fichier n'est lu (contrôle vide). Sourcé (tests), le fichier ne fait
#  que définir les fonctions.
# -----------------------------------------------------------------------------

DOSSIER_MESURES <- file.path("tests", "mesures")
AIDE <- "tests/mesures/outils_etat_arbre.R"
APPELS_PROCESSUS <- c("system", "system2", "shell", "pipe")
MOTIF_G1 <- "^(.*[/\\\\])?git(\\.exe)?$"
MOTIF_G2 <- "(^|[[:space:]'\";|&(`/\\\\])git(\\.exe)?([[:space:]'\";|&)`]|$)"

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

# Valeur d'un jeton STR_CONST (NA si illisible, ou si le texte reste abrégé).
valeur_chaine <- function(texte) {
  if (grepl("^\\[[0-9]+ chars quoted", texte)) return(NA_character_)
  v <- tryCatch(eval(parse(text = texte, keep.source = FALSE)[[1L]]), error = function(e) NA_character_)
  if (is.character(v) && length(v) == 1L) v else NA_character_
}

# Défauts d'une analyse syntaxique `ex` (parse(keep.source = TRUE)) :
# data.frame(ligne, motif, texte), un par chaîne relevée.
defauts_expressions <- function(ex) {
  pd <- utils::getParseData(ex)
  vide <- data.frame(ligne = integer(0), motif = character(0), texte = character(0), stringsAsFactors = FALSE)
  if (is.null(pd) || !nrow(pd)) return(vide)
  chaines <- pd[pd$token == "STR_CONST", , drop = FALSE]
  if (!nrow(chaines)) return(vide)
  # Texte complet d'un jeton abrégé par getParseData() (plus de 1000 caractères).
  textes <- chaines$text
  abregees <- grepl("^\\[[0-9]+ chars quoted", textes)
  textes[abregees] <- vapply(chaines$id[abregees], function(i) utils::getParseText(pd, i), "", USE.NAMES = FALSE)
  valeurs <- vapply(textes, valeur_chaine, "", USE.NAMES = FALSE)
  sortie <- vide
  ajouter <- function(i, motif)
    sortie <<- rbind(sortie, data.frame(ligne = chaines$line1[i], motif = motif, texte = valeurs[i], stringsAsFactors = FALSE))
  # G1 : la chaîne est la commande.
  for (i in which(!is.na(valeurs) & grepl(MOTIF_G1, valeurs))) ajouter(i, "G1")
  # G2 : la chaîne contient la commande, dans les arguments d'un appel de processus.
  g2 <- which(!is.na(valeurs) & grepl(MOTIF_G2, valeurs) & !grepl(MOTIF_G1, valeurs))
  if (length(g2)) {
    par <- stats::setNames(pd$parent, pd$id)
    appels <- pd$id[pd$token == "SYMBOL_FUNCTION_CALL" & pd$text %in% APPELS_PROCESSUS]
    # nœud de l'appel : parent du parent du symbole (symbole -> expr du nom -> expr de l'appel)
    noeuds <- unique(unname(par[as.character(par[as.character(appels)])]))
    for (i in g2) {
      a <- chaines$id[i]
      while (a > 0L && !is.na(a)) {
        if (a %in% noeuds) { ajouter(i, "G2"); break }
        a <- unname(par[as.character(a)])
      }
    }
  }
  sortie[order(sortie$ligne, sortie$motif), , drop = FALSE]
}

# Fichiers R de tests/mesures/ (chemins relatifs à `racine`, séparateur /),
# sauf l'aide.
fichiers_mesures <- function(racine) {
  f <- list.files(file.path(racine, DOSSIER_MESURES), pattern = "\\.[Rr]$", recursive = TRUE)
  f <- if (length(f)) file.path("tests", "mesures", f) else character(0)
  sort(setdiff(gsub("\\\\", "/", f), AIDE))
}

# Défauts d'une racine : liste(defauts = vecteur de textes, fichiers = lus).
controler_racine <- function(racine) {
  fichiers <- fichiers_mesures(racine)
  defauts <- character(0)
  if (!dir.exists(file.path(racine, DOSSIER_MESURES)))
    return(list(defauts = sprintf("dossier absent : %s", DOSSIER_MESURES), fichiers = character(0)))
  if (!length(fichiers))
    defauts <- sprintf("aucun fichier R lu sous %s (contrôle vide)", DOSSIER_MESURES)
  for (f in fichiers) {
    ex <- tryCatch(analyser_fichier(file.path(racine, f), keep.source = TRUE), error = function(e) e)
    if (inherits(ex, "error")) {
      defauts <- c(defauts, sprintf("%s : lecture impossible : %s", f, conditionMessage(ex)))
      next
    }
    d <- defauts_expressions(ex)
    if (nrow(d))
      defauts <- c(defauts, sprintf("%s:%d : appel direct à git (%s, « %s ») : utiliser lire_git() ou etat_arbre() de %s",
                                    f, d$ligne, d$motif, d$texte, AIDE))
  }
  list(defauts = defauts, fichiers = fichiers)
}

principal <- function(args = commandArgs(trailingOnly = TRUE)) {
  script <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  racine <- if (length(args)) args[1L] else dirname(dirname(dirname(normalizePath(script))))
  cat("Appels à git dans tests/mesures/ :", racine, "\n")
  r <- controler_racine(racine)
  cat(sprintf("  %d fichier(s) lu(s), hors l'aide %s\n", length(r$fichiers), AIDE))
  if (!file.exists(file.path(racine, AIDE)))
    cat(sprintf("  note : l'aide %s est absente\n", AIDE))
  if (length(r$defauts)) {
    cat(paste0("  ECHEC : ", r$defauts, "\n"), sep = "")
    if (identical(Sys.getenv("GITHUB_ACTIONS"), "true"))
      cat("::error title=Appels à git dans tests/mesures::", paste(r$defauts, collapse = " ; "), "\n", sep = "")
    quit(save = "no", status = 1L)
  }
  cat("  OK : aucun appel direct à git hors de l'aide.\n")
  invisible(TRUE)
}

if (sys.nframe() == 0L) principal()
