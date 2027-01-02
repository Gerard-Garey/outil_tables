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
#                                   list(defauts, admises, refusees) ;
#    textes_suivi(sortie, constructions, rendre, relais = TRUE)
#                                   textes du suivi d'expérience (#668) écrits
#                                   dans `sortie`, communs aux deux contrôles
#                                   de locale ; appelée dans le sous-processus,
#                                   tablexp attaché ; rend les défauts.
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

# Textes du suivi d'expérience (#668), à comparer entre les deux installations.
# `constructions` : objets des constructions suivies, par identifiant de plan ;
# `rendre` : mise en forme d'un message pour le diagnostic du contrôle. Appelée
# après l'évaluation de tests/reference/outils_reference.R. Pour chaque plan de
# plans_suivi_reference() : suivre_experience(), <id>.fiche.txt, <id>.plan.txt,
# <id>.rapport.txt (rapport figé), aller-retour identical(), et <id>.bilan.txt
# (bilan du rejeu, puis messages des avertissements). Puis suivi.refus.txt :
# refus de suivre_experience(), du rejeu et d'ecrire_rapport() sur un suivi,
# chacun sous son motif, marqué UTF-8 s'il n'est pas ASCII, sur une ligne, sans
# octet « <xx> ».
# Les citations non ASCII sont marquées (UTF-8, latin-1) : une chaîne non
# marquée se lit selon la session.
# Session latin-1 : la garantie de marque UTF-8 des messages ne la couvre pas
# (ADR 0007 ; installé sous latin-1, le moteur rend ses littéraux en natif non
# marqué). Bilans, avertissements et refus y sont convertis par enc2utf8()
# avant écriture (le texte est comparé, non la marque), et le refus qui relaie
# le texte d'une erreur R (objet_modifie, « empreinte non recalculable ») y cite
# ce texte natif octet par octet (« <c9> » au lieu de « É »), pour une
# construction comme pour un suivi : le contrôle latin-1 passe `relais = FALSE`
# (les deux sessions écrivent alors les mêmes cas, sans ce refus). Rend les
# défauts (« <id> : … »).
textes_suivi <- function(sortie, constructions, rendre, relais = TRUE) {
  t0 <- Sys.time()
  defauts <- character(0)
  latin1 <- isTRUE(l10n_info()[["Latin-1"]]) && !isTRUE(l10n_info()[["UTF-8"]])
  # Octets écrits pour la comparaison, un message par ligne.
  lignes <- function(v) unlist(lapply(if (latin1) enc2utf8(v) else v, function(s) c(charToRaw(s), as.raw(10L))))
  non_marquees <- function(v) !latin1 & grepl("[^\001-\177]", v, useBytes = TRUE) & Encoding(v) != "UTF-8"
  plans <- plans_suivi_reference()
  entrees <- entrees_des_plans(plans)
  objets <- list()
  for (p in plans) {
    id <- p$identifiant
    d <- function(m) defauts <<- c(defauts, sprintf("%s : %s", id, rendre(m)))
    r <- tryCatch({
      jeu <- entrees[[p$entree]]
      suivie <- if (!is.null(p$construction_suivie)) constructions[[p$construction_suivie]]
      x <- suivre_experience(jeu$donnees, jeu$roles, p$plan, tables_reference = tables_du_plan(p), construction = suivie)
      objets[[id]] <- x
      f <- x$fiche
      tf <- ecrire_fiche(f); tp <- ecrire_plan(f$plan); tr <- ecrire_rapport(x)
      if (!is.raw(tf) || !is.raw(tp) || !is.raw(tr)) stop("texte non ecrit en octets (raw)")
      writeBin(tf, file.path(sortie, paste0(id, ".fiche.txt")))
      writeBin(tp, file.path(sortie, paste0(id, ".plan.txt")))
      writeBin(tr, file.path(sortie, paste0(id, ".rapport.txt")))
      if (!identical(lire_fiche(tf), f)) d("fiche : lire_fiche(ecrire_fiche(f)) n'est pas identical() a f")
      if (!identical(lire_plan(tp), f$plan)) d("plan : lire_plan(ecrire_plan(p)) n'est pas identical() au plan")
      if (!identical(ecrire_fiche(lire_fiche(tf)), tf)) d("fiche : reecriture de la fiche relue differente du texte ecrit")
      if (!identical(ecrire_plan(lire_plan(tp)), tp)) d("plan : reecriture du plan relu differente du texte ecrit")
      bilan <- rejouer_fiche(jeu$donnees, lire_fiche(tf), tables_reference = tables_du_rejeu(p), construction = suivie)$bilan
      v <- c(unlist(bilan, use.names = FALSE), x$avertissements$message)
      if (any(non_marquees(v))) d("bilan du rejeu ou avertissement : chaine non ASCII non marquee UTF-8")
      writeBin(lignes(v), file.path(sortie, paste0(id, ".bilan.txt")))
      NULL
    }, error = function(e) e)
    if (inherits(r, "error")) d(sprintf("erreur [%s] : %s", paste(class(r)[1L], collapse = "/"), conditionMessage(r)))
    cat(sprintf("  %s : %s\n", id, if (any(startsWith(defauts, paste0(id, " :")))) "ECHEC" else "ok"))
  }
  d <- function(m) defauts <<- c(defauts, sprintf("refus du suivi : %s", rendre(m)))
  r <- tryCatch({
    octets <- function(b, e) { x <- rawToChar(as.raw(b)); Encoding(x) <- e; x }
    e_acute <- octets(c(0xc3, 0xa9), "UTF-8")
    age <- list(utf8 = octets(c(0xc3, 0xa2, 0x67, 0x65), "UTF-8"), latin1 = octets(c(0xe2, 0x67, 0x65), "latin1"))
    p37 <- plans$R37; p38 <- plans$R38; p39 <- plans$R39
    j <- entrees[[p37$entree]]
    x37 <- objets$R37; x38 <- objets$R38
    x25 <- constructions[[p38$construction_suivie]]
    changer <- function(x, f) f(x)
    suivre_ <- function(plan = p37$plan, donnees = j$donnees, roles = j$roles, tables = tables_du_plan(p37), construction = NULL)
      suivre_experience(donnees, roles, plan, tables_reference = tables, construction = construction)
    agregats <- data.frame(sexe = "H", age = 60, evenements = 1, exposition_centrale = 10)
    roles_a <- c(sexe = "sexe", age = "age", evenements = "evenements", exposition_centrale = "exposition_centrale")
    rejouer_ <- function(fiche, construction = x25)
      rejouer_fiche(j$donnees, fiche, construction = construction)
    # Chaque refus : motif attendu et appel, évalué au refus (promesse).
    refus <- list()
    ajouter <- function(motif, expr) {
      cond <- tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
      nom <- sprintf("%s (cas %d)", motif, length(refus) + 1L)
      if (is.null(cond)) { d(sprintf("%s : refus attendu non leve", nom)); return(invisible(NULL)) }
      if (!identical(cond$motif, motif)) d(sprintf("%s : refus de motif « %s »", nom, cond$motif))
      refus[[nom]] <<- conditionMessage(cond)
    }
    ajouter("montant_non_suivi", suivre_(roles = c(j$roles, montant = "montant")))
    ajouter("table_suivie_absente", suivre_(tables = NULL))
    ajouter("table_suivie_inattendue", suivre_(construction = x25))
    ajouter("par_annee_sans_annee", suivre_(donnees = agregats, roles = roles_a))
    ajouter("generation_sans_date_naissance",
            suivre_(changer(p39$plan, function(q) {
                              q$etapes$donnees$exclusions <- character(0); q$etapes$exposition$par_annee <- FALSE; q }),
                    agregats, roles_a, tables_du_plan(p39)))
    ajouter("table_cle_non_segmentee",
            suivre_(changer(p37$plan, function(q) { q$segmentation <- character(0); q })))
    ajouter("graine_manquante", suivre_(changer(p37$plan, function(q) { q$graine <- NULL; q })))
    ajouter("recouvrement_contredit",
            suivre_experience(jeu_reference()$donnees, j$roles,
                              changer(p38$plan, function(q) { q$periode <- x25$fiche$plan$periode; q }), construction = x25))
    for (en in names(age)) {
      avant <- length(refus)
      ajouter("parametre_inconnu", suivre_(changer(p37$plan, function(q) { q$suivi[[age[[en]]]] <- 1; q })))
      if (length(refus) > avant && !grepl(rawToChar(as.raw(c(0xc3, 0xa2, 0x67, 0x65))),
                                          local({ m <- refus[[length(refus)]]; Encoding(m) <- "unknown"; m }),
                                          fixed = TRUE, useBytes = TRUE))
        d(sprintf("parametre_inconnu (%s) : citation absente ou alteree", en))
    }
    ajouter("construction_suivie_discordante",
            rejouer_(x38$fiche, construction = changer(x25, function(y) { y$fiche$empreintes$resultat <- e_acute; y })))
    ajouter("construction_suivie_absente", rejouer_(x38$fiche, construction = NULL))
    ajouter("fiche_non_conforme", rejouer_(x38))
    ajouter("fiche_non_conforme", rejouer_(changer(x38$fiche, function(f) { f$version_fiche <- 8L; f })))
    ajouter("version_fiche_non_admise",
            rejouer_(changer(x38$fiche, function(f) { f$version_fiche_suivi <- 99L; f })))
    ajouter("objet_modifie", ecrire_rapport(changer(x37, function(y) { y$fiche$empreintes$resultat <- e_acute; y })))
    if (relais) ajouter("objet_modifie", ecrire_rapport(changer(x37, function(y) { attr(y$etapes, "truc") <- 1; y })))
    ajouter("version_fiche_non_admise",
            ecrire_rapport(changer(x37, function(y) { y$fiche$version_fiche_suivi <- 99L; y })))
    for (nom in names(refus)) {
      m <- refus[[nom]]
      if (non_marquees(m)) d(sprintf("%s : message non ASCII non marque UTF-8", nom))
      if (grepl("<[0-9a-f]{2}>", m, useBytes = TRUE)) d(sprintf("%s : octets ecrits <xx>", nom))
      if (grepl("[\n\v\f]", m, useBytes = TRUE)) d(sprintf("%s : message sur plusieurs lignes", nom))
    }
    writeBin(lignes(unlist(refus, use.names = FALSE)), file.path(sortie, "suivi.refus.txt"))
    cat(sprintf("  refus du suivi (#668) : %d messages, %s\n", length(refus),
                if (any(startsWith(defauts, "refus du suivi"))) "ECHEC" else "ok"))
    NULL
  }, error = function(e) e)
  if (inherits(r, "error")) d(sprintf("erreur [%s] : %s", paste(class(r)[1L], collapse = "/"), conditionMessage(r)))
  cat(sprintf("  textes du suivi (#668) : %s\n", duree(t0)))
  defauts
}
