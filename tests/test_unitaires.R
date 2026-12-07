# -----------------------------------------------------------------------------
#  tests/test_unitaires.R : batterie des tests unitaires (ADR 0007, point 11)
#
#  Installe l'arbre de travail dans une bibliothèque temporaire, puis exécute
#  chaque tests/unitaires/test_*.R dans son propre environnement. Les
#  fonctions non exportées s'appellent par tablexp::: (seul endroit admis,
#  ADR 0007, point 11.3).
#
#  Usage (depuis la racine du dépôt) :
#      Rscript tests/test_unitaires.R [--dossier <dossier de test_*.R>]
#  Détail de toutes les assertions :
#      Rscript -e "options(harnais.verbeux = TRUE); source('tests/test_unitaires.R')"
#  Code de sortie 1 si au moins un échec ou un succès inattendu.
#
#  Exécution parallèle (ADR 0007, annotation du 06/12/2026 ; #478) : sous un
#  système POSIX, chaque fichier est exécuté dans un processus fils
#  (parallel::mclapply, un fils par fichier, sans préaffectation, les plus gros
#  fichiers d'abord) ; le parent installe tablexp une fois, avant, puis rend
#  les sorties des fils dans l'ordre alphabétique des fichiers, en octets, et
#  un seul bilan(). Variable d'environnement TABLEXP_FILS : nombre de fils
#  (entier >= 1) ; 1 force le mode séquentiel (une seule session, fichiers l'un
#  après l'autre) ; absente ou vide : processeurs de la machine
#  (parallel::detectCores()), bornés à FILS_MAX et au nombre de fichiers.
#  Hors POSIX (Windows : mclapply n'y fork pas), séquentiel toujours.
#  Un fils qui meurt, sort par quit() ou ne rend pas ses lignes compte comme
#  un échec nommé du fichier (« chargement complet du fichier »).
#  Limite : seule la sortie de R (sink) est captée et rendue dans l'ordre ; ce
#  qu'un sous-processus (system(), system2() sans stdout =) écrit directement
#  sur la console sort aussitôt, hors de l'ordre des fichiers (mesuré, audit de
#  (2c)) ; les triplets et le bilan n'en dépendent pas.
# -----------------------------------------------------------------------------

local({
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  harnais <- if (length(f)) file.path(dirname(normalizePath(f[1L])), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
cat(R.version.string, "\n")
installer_tablexp(RACINE)

# --dossier <d> : autre dossier de fichiers test_*.R (témoins des tests du
# lanceur lui-même, tests/unitaires/test_harnais.R).
ARGS <- commandArgs(trailingOnly = TRUE)
DOSSIER <- if ("--dossier" %in% ARGS) ARGS[match("--dossier", ARGS) + 1L] else
  file.path(RACINE, "tests", "unitaires")
if (is.na(DOSSIER) || !dir.exists(DOSSIER)) {
  verifier("dossier des tests unitaires", sprintf("dossier introuvable : %s", DOSSIER))
  bilan()
}

# Boucle dans local() : f, env, avant, r, e et t0 ne restent pas dans
# globalenv(), parent des environnements de test, où un test qui lirait l'une
# d'elles comme variable libre la trouverait silencieusement (mesuré, #17).
# Les fonctions de lecture (analyser_fichier() et ses auxiliaires) sont dans le
# même local() pour la même raison, comme les fonctions du mode parallèle.
local({
  # Lecture d'un fichier de test en UTF-8 quelle que soit la locale native (#213,
  # suite de #206) : analyser_fichier() et ses auxiliaires sont dans
  # tests/controles/lecture_utf8.R (#228), chargé ici, dans ce local().
  # Règle de construction des noms de test (#229). Hors UTF-8, une chaîne non
  # ASCII en position de nom (nom d'argument : list("é" = 1), c("é" = 1) ; après
  # $ ; membre gauche : "é" <- 1) est altérée en « <U+00E9> » ; un symbole non
  # ASCII, nu ou entre accents graves, est refusé (lecture_utf8.R). Quand le nom
  # est l'objet éprouvé (champ, nom d'élément que le code compare ou cite), le
  # fichier de test ne l'écrit donc jamais ainsi : il le pose par setNames() ou
  # `names<-`, ou par x[["é"]] <- v, à partir d'une chaîne en position de
  # valeur, intacte en toute locale (setNames(list(1), "é")). Une étiquette de
  # cas altérée ne touche que le libellé et reste admise. Une chaîne d'encodage
  # « bytes » se construit par Encoding(x) <- "bytes" sur une chaîne en position
  # de valeur ("\xe9", ou "é" pour les octets UTF-8).
  sys.source(file.path(RACINE, "tests", "controles", "lecture_utf8.R"), envir = environment())

  # Sortie console d'un fichier de test en octets bruts (#170) : hors UTF-8,
  # cat() écrit une chaîne marquée UTF-8 (littéral lu par analyser_fichier())
  # « <U+00E9> » ; le marquage UTF-8 est retiré (remède d'octets_bruts(),
  # tests/controles/locale_c.R), pour la seule console (file = "") : une
  # écriture dans un fichier garde la conduite de base::cat(). En locale UTF-8,
  # octets inchangés.
  cat_octets <- function(..., file = "", sep = " ", fill = FALSE, labels = NULL, append = FALSE) {
    a <- list(...)
    if (identical(file, "")) a <- lapply(a, function(x) {
      if (is.character(x) && any(u <- Encoding(x) == "UTF-8")) Encoding(x)[u] <- "unknown"
      x
    })
    do.call(base::cat, c(a, list(file = file, sep = sep, fill = fill, labels = labels, append = append)))
  }

  executer_fichier <- function(f) {
    fichier_courant(basename(f))
    avant <- nrow(.harnais$lignes)
    env <- new.env(parent = globalenv())
    # quit() et q() neutralisés dans le fichier de test (base::quit() est
    # rattrapé par la garde de sortie du harnais) ; bilan() aussi : un bilan
    # intermédiaire marquerait la batterie comme close avant la fin.
    env$quit <- env$q <- function(...) stop("quit() interdit dans un fichier de test")
    env$bilan <- function(...) stop("bilan() interdit dans un fichier de test")
    env$cat <- cat_octets
    # Lecture en UTF-8 en toute locale (analyser_fichier(), #213) : littéraux
    # non ASCII des tests marqués UTF-8, comme ceux du moteur installé sous une
    # locale UTF-8 (M54) ; source(encoding = "UTF-8") n'exécute rien en locale
    # C (mesuré). Un fichier qui n'est pas de l'UTF-8 valide est refusé.
    r <- tryCatch({ for (e in analyser_fichier(f, getOption("keep.source"))) eval(e, env); NULL }, error = function(e) e)
    if (inherits(r, "error"))
      verifier("chargement complet du fichier", paste("erreur :", conditionMessage(r)))
    else if (nrow(.harnais$lignes) == avant)
      verifier("au moins une assertion", "fichier de test sans aucune assertion")
  }

  # Nombre de fils : TABLEXP_FILS, sinon processeurs bornés ; 1 hors POSIX.
  FILS_MAX <- 8L
  fichiers <- sort(list.files(DOSSIER, pattern = "^test_.*\\.R$", full.names = TRUE))
  demande <- Sys.getenv("TABLEXP_FILS", "")
  if (nzchar(demande) && !grepl("^[1-9][0-9]{0,3}$", demande)) {
    verifier("nombre de fils (TABLEXP_FILS)",
             sprintf("TABLEXP_FILS = « %s » : entier de 1 à 9999 attendu", demande))
    bilan()
  }
  fils <- if (nzchar(demande)) as.integer(demande) else {
    n <- parallel::detectCores()
    if (is.na(n)) 1L else min(as.integer(n), FILS_MAX)
  }
  if (.Platform$OS.type != "unix") fils <- 1L
  fils <- max(1L, min(fils, length(fichiers)))

  # Un fichier dans un processus fils : sortie (stdout et messages) captée
  # dans `sortie`, lignes d'assertion rendues au parent, avec les espaces de
  # noms hors priorité base chargés par le fils (contrôle de bilan()).
  executer_fils <- function(f, sortie) {
    con <- file(sortie, open = "w")
    sink(con); sink(con, type = "message")
    # base::quit() et base::q() remplacés dans le fils seul (fork) : quit()
    # dans un fils efface le tempdir() de la session, commun au parent (mesuré,
    # R 4.3.3) ; le fils écrit le motif de la garde de sortie et s'arrête
    # sans nettoyage (SIGKILL) : le parent compte un fils mort.
    quitter <- function(...) {
      base::cat("\nECHEC : sortie du processus avant la ligne de bilan (quit() dans un fichier de test exécuté en processus fils)\n")
      flush(con)
      tools::pskill(Sys.getpid(), tools::SIGKILL)
    }
    for (n in c("quit", "q")) {
      unlockBinding(n, baseenv()); assign(n, quitter, envir = baseenv())
    }
    .harnais$lignes <- .harnais$lignes[0L, , drop = FALSE]
    # Avertissements qui atteignent le niveau supérieur : en séquentiel, R les
    # diffère et les écrit après la ligne « Durée » ; un fils les perdrait.
    # Relevés ici sans être étouffés, puis signalés à nouveau par le parent.
    avertissements <- list()
    withCallingHandlers(executer_fichier(f), warning = function(w)
      avertissements[[length(avertissements) + 1L]] <<- w)
    hors_base <- espaces_hors_base()
    sink(type = "message"); sink(); close(con)
    list(complet = TRUE, lignes = .harnais$lignes, hors_base = hors_base,
         avertissements = avertissements)
  }

  executer_en_parallele <- function(fichiers, fils) {
    sorties <- vapply(seq_along(fichiers), function(i) tempfile(sprintf("sortie_fils_%03d_", i)), "")
    on.exit(unlink(sorties))
    # Les plus gros fichiers d'abord (taille, puis nom) : ordre fixé, sans aléa.
    ordre <- order(-file.size(fichiers), fichiers, method = "radix")
    flush(stdout())
    res <- suppressWarnings(parallel::mclapply(ordre, function(i) executer_fils(fichiers[i], sorties[i]),
                                               mc.cores = fils, mc.preschedule = FALSE,
                                               mc.set.seed = FALSE, mc.silent = FALSE))
    res <- res[order(ordre)]
    avertissements <- list()
    for (i in seq_along(fichiers)) {
      n <- if (file.exists(sorties[i])) file.size(sorties[i]) else 0
      octets <- if (n > 0) readBin(sorties[i], "raw", n) else raw(0)
      if (length(octets)) cat(rawToChar(octets[octets != as.raw(0L)]))
      else fichier_courant(basename(fichiers[i]))
      r <- res[[i]]
      if (is.list(r) && isTRUE(r$complet) && is.data.frame(r$lignes)) {
        if (nrow(r$lignes))
          .harnais$lignes[nrow(.harnais$lignes) + seq_len(nrow(r$lignes)), ] <- r$lignes
        .harnais$espaces_fils <- union(.harnais$espaces_fils, r$hors_base)
        avertissements <- c(avertissements, r$avertissements)
      } else {
        .harnais$fichier <- basename(fichiers[i])
        verifier("chargement complet du fichier",
                 paste("processus fils mort ou interrompu avant d'avoir rendu ses lignes",
                       if (inherits(r, "try-error")) paste(":", conditionMessage(attr(r, "condition")))
                       else "(aucun résultat rendu)"))
      }
    }
    avertissements
  }

  cat(if (fils > 1L) sprintf("Exécution : parallèle, %d fils (parallel::mclapply)\n", fils)
      else "Exécution : séquentielle\n")
  t0 <- Sys.time()
  avertissements <- if (fils > 1L) executer_en_parallele(fichiers, fils)
  else for (f in fichiers) executer_fichier(f)
  cat(sprintf("\nDurée : %.1f s\n", as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  # Avertissements des fils, dans l'ordre des fichiers, différés comme en
  # séquentiel (écrits par R à la fin de ce local()).
  for (w in avertissements) warning(w)
})
bilan()
