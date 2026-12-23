# -----------------------------------------------------------------------------
#  tests/controles/orchestration_locale.R : utilitaire commun des scripts de
#  tests/controles/ (issue #117 ; suite de #66 et de #115 ; issue #123)
#
#  Deux familles de code que se partageaient, copiées, plusieurs contrôles :
#  l'orchestration « installer puis exécuter sous un environnement donné »
#  (locale_c.R, locale_latin1.R) et la recherche et l'appel de l'interpréteur
#  Python du juge indépendant (ecriture_doubles.R, ecriture_doubles_texte.R).
#  Sourcé par chaque contrôle ; ne lance rien, ne fait que définir des
#  fonctions. Un utilitaire de plus d'un contrôle s'ajoute ici plutôt que
#  d'être recopié ; n'ajouter ici que du code sans contenu propre à un
#  contrôle (les jeux, les comparaisons, l'environnement de locale et le script
#  du juge restent dans le contrôle).
#
#    avec_environnement(env, expr)  variables « NOM=valeur » posées le temps de
#                                   l'appel, restaurées ensuite ;
#    duree(depuis)                  durée écoulée, en texte ;
#    installer(racine, lib, env)    R CMD INSTALL de `racine` dans `lib` sous
#                                   l'environnement `env` (vecteur nommé
#                                   complet) ; list(ok, sortie, duree) ;
#    executer(script, racine, lib, env, attendu, sortie)
#                                   `script` relancé en sous-processus
#                                   (--travailleur) sous `env` ; list(ok,
#                                   sortie, duree) ;
#    ecart_octets(a, b)             premier octet différent, avec sa ligne ;
#    trouver_python(candidats, chercher, version_min, delai)
#                                   premier interpréteur Python >= 3.8 parmi
#                                   python3, python, « py -3 » (alias du
#                                   Microsoft Store, chemin contenant
#                                   WindowsApps, écarté ; chaque candidat est
#                                   exécuté pour vérifier sa version) ;
#                                   list(commande, prefixe) ou NULL ;
#    appeler_python(python, args, capturer)
#                                   appel d'un descripteur de trouver_python() ;
#                                   list(statut, sortie), la sortie (standard
#                                   et erreur, capturées si `capturer`) lue
#                                   en UTF-8 ;
#    message_python_absent()        message d'échec commun des contrôles à
#                                   juge Python ;
#    propriete_chaines_table()      propriété « admis implique écrit et relu
#                                   dans la même session » des chaînes de
#                                   table_reference() (#417), commune aux deux
#                                   contrôles de locale ; appelée dans le
#                                   sous-processus, tablexp attaché ;
#                                   list(defauts, admises, refusees).
#
#  Chargement par le contrôle : parse(encoding = "UTF-8") puis eval() dans son
#  environnement (le fichier est lu sous la locale du sous-processus, latin-1
#  comprise). Le contrôle le cherche dans le dossier du script lancé, puis dans
#  son sous-dossier controles/ (tests/unitaires/test_controles_depot_ci.R le source
#  depuis tests/test_unitaires.R), puis dans tests/controles/ sous le
#  répertoire courant, et ne retient que le dossier qui contient aussi le
#  contrôle : jamais un homonyme placé à côté du script lanceur.
# -----------------------------------------------------------------------------

# Variables « NOM=valeur » posées dans ce processus le temps de l'appel (le
# sous-processus en hérite) ; restaurées ensuite.
avec_environnement <- function(env, expr) {
  noms <- names(env)
  anciens <- Sys.getenv(noms, unset = NA, names = TRUE)
  do.call(Sys.setenv, as.list(env))
  on.exit(for (n in noms) if (is.na(anciens[[n]])) Sys.unsetenv(n) else
    do.call(Sys.setenv, stats::setNames(list(anciens[[n]]), n)))
  force(expr)
}

duree <- function(depuis) sprintf("%.1f s", as.numeric(difftime(Sys.time(), depuis, units = "secs")))

installer <- function(racine, lib, env) {
  t0 <- Sys.time()
  r <- avec_environnement(env,
    suppressWarnings(system2(file.path(R.home("bin"), "R"),
                             c("CMD", "INSTALL", "--no-docs", "-l", shQuote(lib), shQuote(racine)),
                             stdout = TRUE, stderr = TRUE)))
  statut <- attr(r, "status")
  list(ok = is.null(statut) || statut == 0L, sortie = r, duree = duree(t0))
}

executer <- function(script, racine, lib, env, attendu, sortie) {
  t0 <- Sys.time()
  r <- avec_environnement(env,
    suppressWarnings(system2(file.path(R.home("bin"), "Rscript"),
                             c(shQuote(script), "--travailleur", shQuote(lib), attendu, shQuote(sortie), shQuote(racine)),
                             stdout = TRUE, stderr = TRUE)))
  statut <- attr(r, "status")
  list(ok = is.null(statut) || statut == 0L, sortie = r, duree = duree(t0))
}

# Premier octet différent, avec le numéro de ligne (LF) : message d'écart.
ecart_octets <- function(a, b) {
  n <- min(length(a), length(b))
  k <- which(a[seq_len(n)] != b[seq_len(n)])[1L]
  if (is.na(k)) k <- n + 1L
  ligne <- 1L + sum(a[seq_len(k - 1L)] == as.raw(10L))
  sprintf("longueurs %d et %d octets ; premier octet différent : %d (ligne %d)", length(a), length(b), k, ligne)
}

# Interpréteur Python du juge indépendant (#123). Candidats essayés dans
# l'ordre : python3, python (l'installeur python.org pour Windows ne fournit
# que python.exe), puis le lanceur « py -3 ». Un chemin qui contient WindowsApps
# (alias du Microsoft Store, qui n'est pas un interpréteur ; un vrai Python du
# Store est écarté de même) est écarté sans être exécuté. Le test porte aussi
# sur la forme longue du chemin (normalizePath) : Sys.which() rend sous Windows
# des chemins courts 8.3 (…\MICROS~1\WINDOW~1\python3.exe) où « WindowsApps »
# n'apparaît pas. Il porte aussi sur la forme longue du dossier du chemin : le
# fichier d'un alias est un point d'analyse (IO_REPARSE_TAG_APPEXECLINK) dont la
# résolution peut échouer, auquel cas normalizePath(mustWork = FALSE) rend la
# forme courte inchangée ; le dossier, ordinaire, se résout toujours. Tout
# autre candidat est exécuté (-I) et n'est retenu que si
# sys.version_info >= version_min, un échec d'exécution l'écartant sans erreur ;
# l'exécution est bornée à `delai` secondes (30 par défaut, arrondies à
# l'entier supérieur : system2 ignore une fraction de seconde) ; un candidat qui
# ne rend pas la main (statut 124) est écarté.
# `candidats` : liste de list(nom, prefixe) ; `chercher` : nom -> chemin ou ""
# (Sys.which ; injectable pour les tests). Rend list(commande, prefixe) à passer
# à appeler_python(), ou NULL si aucun candidat ne convient.
trouver_python <- function(candidats = list(list(nom = "python3", prefixe = character(0)),
                                            list(nom = "python", prefixe = character(0)),
                                            list(nom = "py", prefixe = "-3")),
                           chercher = Sys.which, version_min = c(3L, 8L), delai = 30) {
  code <- sprintf("import sys; sys.exit(0 if sys.version_info >= (%d, %d) else 1)", version_min[1L], version_min[2L])
  for (cand in candidats) {
    chemin <- unname(chercher(cand$nom))[1L]
    if (is.na(chemin) || !nzchar(chemin)) next
    # Forme donnée, forme longue du fichier, puis forme longue de son dossier
    # (chemin inexistant : rendu tel quel, sans avertissement).
    if (grepl("WindowsApps", chemin, ignore.case = TRUE) ||
        grepl("WindowsApps", normalizePath(chemin, winslash = "/", mustWork = FALSE), ignore.case = TRUE) ||
        grepl("WindowsApps", normalizePath(dirname(chemin), winslash = "/", mustWork = FALSE), ignore.case = TRUE)) next
    statut <- tryCatch(suppressWarnings(system2(chemin, c(cand$prefixe, "-I", "-c", shQuote(code)),
                                                stdout = FALSE, stderr = FALSE, timeout = ceiling(delai))),
                       error = function(e) 1L)
    if (identical(as.integer(statut), 0L)) return(list(commande = chemin, prefixe = cand$prefixe))
  }
  NULL
}

# Appel de l'interpréteur décrit par trouver_python() avec les arguments `args`
# (déjà protégés par shQuote si besoin). Sans `capturer`, les sorties sont
# héritées du processus. Avec `capturer`, les sorties standard et d'erreur sont
# rendues dans `sortie`, marquées UTF-8 (le juge s'impose cet encodage : -I écarte
# PYTHONIOENCODING, et Python écrirait sinon dans la page de code ANSI de
# Windows), fins de ligne CRLF ramenées à LF ; octets tels quels sous la locale C.
appeler_python <- function(python, args, capturer = FALSE) {
  r <- suppressWarnings(system2(python$commande, c(python$prefixe, args),
                                stdout = if (capturer) TRUE else "", stderr = if (capturer) TRUE else ""))
  statut <- if (capturer) attr(r, "status") else r
  sortie <- character(0)
  if (capturer) {
    sortie <- sub("\r$", "", as.character(r), useBytes = TRUE)
    if (!all(validUTF8(sortie))) sortie <- iconv(sortie, "UTF-8", "UTF-8", sub = "byte")
    # Sous la locale C d'un poste non Windows, R n'a pas de page où convertir
    # (cat() écrirait « <U+00E9> ») : octets tels quels, comme le texte des
    # contrôles ; ailleurs, marque UTF-8 et R convertit vers la console.
    if (.Platform$OS.type == "windows" || !Sys.getlocale("LC_CTYPE") %in% c("C", "POSIX"))
      Encoding(sortie) <- "UTF-8"
  }
  list(statut = if (is.null(statut)) 0L else as.integer(statut), sortie = sortie)
}

# Message commun des contrôles lorsque trouver_python() rend NULL (octets tels
# quels sous la locale C d'un poste non Windows, comme la sortie du juge).
message_python_absent <- function() {
  m <- "ECHEC : aucun interpréteur Python >= 3.8 (python3, python, py -3 essayés ; alias WindowsApps écarté), le juge indépendant n'est pas disponible.\n"
  if (.Platform$OS.type != "windows" && Sys.getlocale("LC_CTYPE") %in% c("C", "POSIX")) Encoding(m) <- "unknown"
  m
}

# Propriété de #417 (ADR 0015, annotation du 22/12/2026) : douze chaînes, six
# emplacements (nom, source, valeur, valeur parmi d'autres, nom de paramètre,
# nom d'élément). Toute table admise par table_reference() passe
# controler_forme_tables() (écriture et relecture de l'élément de fiche) ; les
# chaînes refusées sont celles de la liste écrite ici pour la session (et non
# déduites du code testé), sous le motif de l'argument. Chaînes construites par
# leurs octets, marquage explicite. Le constat vaut pour ces douze chaînes, il
# ne prouve pas la propriété.
propriete_chaines_table <- function() {
  m <- function(b, e = "unknown") { x <- rawToChar(as.raw(b)); Encoding(x) <- e; x }
  S <- list(ascii = "abc",
            utf8_marque = m(c(0x64, 0xc3, 0xa9), "UTF-8"), utf8_unknown = m(c(0x64, 0xc3, 0xa9)),
            latin1_marque = m(c(0x64, 0xe9), "latin1"), latin1_unknown = m(c(0x64, 0xe9)),
            utf8_invalide = m(c(0xff, 0xfe), "UTF-8"), surrogat = m(c(0xed, 0xa0, 0x80), "UTF-8"),
            cp1252_80 = m(0x80, "latin1"), controle = m(c(0x61, 0x01, 0x0d, 0x0a, 0x09, 0x22, 0x5c)),
            bom = m(c(0xef, 0xbb, 0xbf, 0x61), "UTF-8"), noncaractere = m(c(0xef, 0xbf, 0xbe), "UTF-8"),
            nel = m(c(0xc2, 0x85), "UTF-8"))
  b <- data.frame(age = 60:62, sexe = "H", qx = c(0.01, 0.02, 0.03), stringsAsFactors = FALSE)
  P <- function(p) table_reference(b, "T", "synthetique", "s", parametres = p)
  emplacements <- list(
    nom = function(s) table_reference(b, s, "importee", "s"),
    source = function(s) table_reference(b, "T", "importee", s),
    valeur = function(s) P(list(a = s)),
    valeur_melee = function(s) P(list(b = 1, a = c("x", NA, s))),
    nom_parametre = function(s) P(stats::setNames(list(1), s)),
    nom_element = function(s) P(list(a = stats::setNames(1:2, c("x", s)))))
  motifs <- c(nom = "table_nom_manquant", source = "table_source_manquante", valeur = "table_parametres_manquants",
              valeur_melee = "table_parametres_manquants", nom_parametre = "table_parametres_manquants",
              nom_element = "table_parametres_manquants")
  l <- l10n_info()
  refusees_attendues <- c("utf8_invalide", "surrogat",
                          if (isTRUE(l[["UTF-8"]])) "latin1_unknown"
                          else if (!isTRUE(l[["Latin-1"]])) c("utf8_unknown", "latin1_unknown"))
  defauts <- character(0)
  admises <- refusees <- 0L
  for (e in names(emplacements)) for (s in names(S)) {
    cas <- sprintf("#417 %s, %s", e, s)
    t <- tryCatch(emplacements[[e]](S[[s]]), error = function(err) err)
    refus_attendu <- s %in% refusees_attendues
    if (inherits(t, "error")) {
      if (!refus_attendu || !inherits(t, "refus_tablexp") || !identical(t$motif, motifs[[e]]))
        defauts <- c(defauts, sprintf("%s : refus non attendu (motif %s)", cas,
                                      if (is.null(t$motif)) "erreur R" else t$motif))
      else refusees <- refusees + 1L
    } else if (refus_attendu) {
      defauts <- c(defauts, sprintf("%s : admise alors qu'un refus est attendu", cas))
    } else {
      r <- tryCatch({ tablexp:::controler_forme_tables(list(k = t)); NULL }, error = function(err) err)
      if (!is.null(r))
        defauts <- c(defauts, sprintf("%s : admise puis refusee (%s)", cas,
                                      if (is.null(r$details$lu)) "erreur R" else paste(r$details$lu, collapse = " ")))
      else admises <- admises + 1L
    }
  }
  list(defauts = defauts, admises = admises, refusees = refusees)
}
