# -----------------------------------------------------------------------------
#  tests/mesures/duree_batteries.R : durée des fichiers de la batterie
#  unitaire et durée des étapes et des jobs R de la CI (issue
#  #478 ; étape (0')(a) de B52, § 1.55 de docs/feuille-de-route.md, forme F478
#  et décision M765 : couverture intacte d'abord ; M770 pour la consignation)
#
#  Hors des batteries et hors CI (aucun seuil, aucun verdict, aucun résultat
#  du moteur lu ni changé).
#  Statut des chiffres : chronométrage (temps écoulé), et non constat de
#  mesure au sens de CONTEXT.md : rejoué, il ne redonne pas la même sortie.
#  Il vaut pour la commande, l'arbre, la plateforme et la charge de la
#  machine du passage, sans erreur d'estimation ni erreur Monte-Carlo
#  attachée ; seuls les ordres de grandeur s'en lisent.
#
#  Partie 1 (chrono) : chronomètre chaque tests/unitaires/test_*.R exécuté
#  comme le fait tests/test_unitaires.R : une installation de l'arbre dans
#  une bibliothèque temporaire (durée relevée à part), un seul processus, un
#  environnement neuf (parent globalenv()) par fichier, quit(), q() et
#  bilan() neutralisés, cat() de la console en octets bruts (cat_octets, #170),
#  lecture par analyser_fichier() (tests/controles/lecture_utf8.R). La boucle
#  recopie celle de tests/test_unitaires.R (qui ne l'expose pas) : un écart de
#  cette boucle à la batterie est à reporter ici.
#  Rend le tableau trié par durée décroissante (fichier, assertions, durée
#  écoulée, part du total, cumul), la somme, la durée de l'installation, la
#  version de R, la plateforme, la locale et la tête git. Le code de sortie
#  de la batterie n'est pas celui de ce script (bilan(code_sortie = FALSE)) :
#  un échec de test est affiché, il ne change pas la mesure.
#
#  Partie 2 (ci) : relève par `gh api` les durées d'étape des N dernières
#  exécutions terminées (réussies ou en échec ; les exécutions annulées sont
#  écartées : leurs étapes sont tronquées) du workflow ci.yml, pour les
#  étapes « Batterie : » et les étapes de locale, et la durée de chaque job R.
#  Deux dispositions du workflow sont lues (annotation du 06/12/2026 de
#  l'ADR 0008, point 6 ; #478) :
#   - scindée : trois jobs R (« Batteries (R 4.3.3, C.UTF-8) », « Batteries
#     (R 4.3.3, locale C) », « Locales et écritures (R 4.3.3) ») sous
#     l'agrégateur « Tests (R 4.3.3) », sans étape R ; durée murale = du
#     premier démarrage d'un job R à la fin de l'agrégateur (à défaut, du
#     dernier job R) ;
#   - antérieure : un seul job « Tests (R 4.3.3) » portant toutes les étapes ;
#     durée murale = durée de ce job.
#  Les étapes sont rapportées par nom, quelle que soit la disposition ; la
#  part des étapes retenues se calcule sur la somme des durées des jobs R.
#  Sans `gh`, sans réseau, sans droit d'accès ou sur réponse inattendue, la
#  partie le dit et passe : elle n'échoue jamais.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 ou C ; la locale effective
#  est affichée) :
#      Rscript tests/mesures/duree_batteries.R [chrono=oui|non] [ci=oui|non]
#                                              [executions=5]
#                                              [depot=Gerard-Garey/outil_tables]
#  La batterie dure plusieurs minutes : de 579 à 838 s selon l'exécuteur de la
#  CI (étape « Batterie : tests unitaires », installation comprise ; 10
#  exécutions de ci.yml jusqu'à 9bd8077 ; 825 s à l'exécution 47678995751),
#  à remesurer par ce script (partie 2) : lancer en arrière-plan si besoin.
#  Pour les deux locales de la CI :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/duree_batteries.R ci=non
#      env -u LANG LC_ALL=C Rscript tests/mesures/duree_batteries.R ci=non
# -----------------------------------------------------------------------------

local({
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
ARGS <- commandArgs(trailingOnly = TRUE)

# Tout le reste dans un local() : comme la boucle de tests/test_unitaires.R, le
# script ne laisse dans globalenv(), parent des environnements de test, que
# RACINE et ARGS (et les objets du harnais) ; une variable libre d'un test ne
# doit trouver aucun objet du script (#17).
local({
  # --- paramètres ---------------------------------------------------------------
  argument <- function(cle, defaut) {
    a <- grep(paste0("^", cle, "="), ARGS, value = TRUE)
    if (length(a)) sub(paste0("^", cle, "="), "", a[1L]) else defaut
  }
  inconnus <- ARGS[!grepl("^(chrono|ci|executions|depot)=", ARGS)]
  if (length(inconnus))
    stop("argument inconnu : ", paste(inconnus, collapse = ", "), " (voir l'en-tête).", call. = FALSE)
  CHRONO <- argument("chrono", "oui")
  CI <- argument("ci", "oui")
  if (!(CHRONO %in% c("oui", "non")) || !(CI %in% c("oui", "non")))
    stop("chrono et ci valent oui ou non (voir l'en-tête).", call. = FALSE)
  EXECUTIONS <- suppressWarnings(as.integer(argument("executions", "5")))
  if (is.na(EXECUTIONS) || EXECUTIONS < 1L) stop("executions : entier >= 1 attendu.", call. = FALSE)
  DEPOT <- argument("depot", "Gerard-Garey/outil_tables")
  JOB <- "Tests (R 4.3.3)"   # agrégateur depuis la scission ; avant, job unique portant toutes les étapes
  # Octets UTF-8 non marqués, comme les lignes lues de gh : la comparaison %in% porte sur les octets, sous toute locale.
  JOBS_R <- vapply(c("Batteries (R 4.3.3, C.UTF-8)", "Batteries (R 4.3.3, locale C)", "Locales et \u00e9critures (R 4.3.3)"),
                   function(x) rawToChar(charToRaw(enc2utf8(x))), "", USE.NAMES = FALSE)
  ETAPES_RETENUES <- "^Batterie : |^Locale "

  # --- consignation (tête git ; hors dépôt dit comme tel) -----------------------------
  # etat_arbre() (tests/mesures/outils_etat_arbre.R, #481) lit les codes de sortie de git et contrôle que
  # la racine est celle du dépôt ; chargée dans l'environnement du local() : rien dans globalenv().
  sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = environment())
  etat <- etat_arbre(RACINE)
  tete <- if (etat$consigne) etat$tete else NULL
  modifs <- if (etat$consigne) etat$modifies else NULL
  proc <- if (file.exists("/proc/cpuinfo"))
    sub("^.*:\\s*", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]) else NA
  cat(sprintf("\n=== Consignation (machine locale) ===\n"))
  cat(sprintf("Plateforme : %s ; %s ; processeur %s ; %s coeur(s) ; BLAS %s ; LAPACK %s\n",
              R.version.string, R.version$platform, proc, parallel::detectCores(), extSoftVersion()[["BLAS"]],
              La_library()))
  cat(sprintf("Locale : %s ; UTF-8 : %s\n", Sys.getlocale("LC_CTYPE"), l10n_info()[["UTF-8"]]))
  cat(sprintf("Tête git : %s ; %s\n", if (length(tete)) tete[1L] else "hors dépôt (ou git indisponible)",
              if (is.null(modifs)) "état de l'arbre inconnu"
              else sprintf("fichiers modifiés ou non suivis (git status --porcelain) : %d", length(modifs))))
  cat(sprintf("Paramètres : chrono=%s ; ci=%s ; executions=%d ; depot=%s\n", CHRONO, CI, EXECUTIONS, DEPOT))

  # --- partie 1 : durée par fichier de la batterie unitaire ---------------------------
  if (identical(CHRONO, "oui")) {
    cat("\n=== Partie 1 : durée de chaque fichier de tests/unitaires/ (comme tests/test_unitaires.R) ===\n")
    t_inst <- proc.time()[["elapsed"]]
    installer_tablexp(RACINE)
    d_install <- proc.time()[["elapsed"]] - t_inst

    tableau <- local({
      sys.source(file.path(RACINE, "tests", "controles", "lecture_utf8.R"), envir = environment())
      fichiers <- sort(list.files(file.path(RACINE, "tests", "unitaires"), pattern = "^test_.*\\.R$", full.names = TRUE))
      # Sortie console en octets bruts (#170), recopiée de tests/test_unitaires.R (cat_octets) : sans elle, hors
      # UTF-8, cat() d'un littéral lu par analyser_fichier() écrit « <U+00E9> ».
      cat_octets <- function(..., file = "", sep = " ", fill = FALSE, labels = NULL, append = FALSE) {
        a <- list(...)
        if (identical(file, "")) a <- lapply(a, function(x) {
          if (is.character(x) && any(u <- Encoding(x) == "UTF-8")) Encoding(x)[u] <- "unknown"
          x
        })
        do.call(base::cat, c(a, list(file = file, sep = sep, fill = fill, labels = labels, append = append)))
      }
      res <- data.frame(fichier = basename(fichiers), assertions = NA_integer_, duree = NA_real_,
                        stringsAsFactors = FALSE)
      for (i in seq_along(fichiers)) {
        f <- fichiers[i]
        fichier_courant(basename(f))
        avant <- nrow(.harnais$lignes)
        env <- new.env(parent = globalenv())
        env$quit <- env$q <- function(...) stop("quit() interdit dans un fichier de test")
        env$bilan <- function(...) stop("bilan() interdit dans un fichier de test")
        env$cat <- cat_octets
        t0 <- proc.time()[["elapsed"]]
        r <- tryCatch({ for (e in analyser_fichier(f, getOption("keep.source"))) eval(e, env); NULL }, error = function(e) e)
        res$duree[i] <- proc.time()[["elapsed"]] - t0
        if (inherits(r, "error"))
          verifier("chargement complet du fichier", paste("erreur :", conditionMessage(r)))
        else if (nrow(.harnais$lignes) == avant)
          verifier("au moins une assertion", "fichier de test sans aucune assertion")
        res$assertions[i] <- nrow(.harnais$lignes) - avant
      }
      res
    })

    tableau <- tableau[order(-tableau$duree), ]
    total <- sum(tableau$duree)
    tableau$part <- 100 * tableau$duree / total
    tableau$cumul <- cumsum(tableau$part)
    cat("\n--- Durée écoulée par fichier, triée (chronométrage d'un passage, non reproductible) ---\n")
    cat(sprintf("%-42s %10s %10s %8s %8s\n", "fichier", "assertions", "durée (s)", "part %", "cumul %"))
    cat(sprintf("%-42s %10d %10.1f %8.1f %8.1f\n", tableau$fichier, tableau$assertions, tableau$duree, tableau$part,
                tableau$cumul), sep = "")
    cat(sprintf("%-42s %10d %10.1f %8.1f\n", sprintf("TOTAL (%d fichiers)", nrow(tableau)), sum(tableau$assertions),
                total, 100))
    cat(sprintf("Installation de tablexp (bibliothèque temporaire, hors total) : %.1f s\n", d_install))
    cat(sprintf("Fichiers sous 1 s : %d (somme %.1f s)\n", sum(tableau$duree < 1), sum(tableau$duree[tableau$duree < 1])))
  }

  # Cadrage à gauche sur `w` caractères (sprintf("%-46s") compte des octets sous la locale C, d'où un décalage
  # des noms accentués) : largeur calculée sur la chaîne marquée UTF-8, rendue en octets non marqués.
  cadrer <- function(x, w) {
    y <- x; Encoding(y) <- "UTF-8"
    y <- substr(y, 1L, w)
    rawToChar(charToRaw(paste0(y, strrep(" ", pmax(0L, w - nchar(y, type = "width"))))))
  }

  # --- partie 2 : durées d'étape du job de la CI, cinq dernières exécutions -----------
  if (identical(CI, "oui")) {
    cat(sprintf("\n=== Partie 2 : durées d'étape et de job de la CI, jobs R et « %s » (gh api, %s) ===\n", JOB, DEPOT))
    gh <- function(url, jq) {
      out <- suppressWarnings(tryCatch(system2("gh", c("api", shQuote(url), "--jq", shQuote(jq)), stdout = TRUE,
                                               stderr = FALSE, timeout = 90),
                                       error = function(e) NULL))
      st <- attr(out, "status")
      if (is.null(out) || (!is.null(st) && st != 0L)) NULL else out
    }
    passer <- function(motif) cat(sprintf("Partie ignorée : %s. Aucune durée d'étape relevée.\n", motif))
    if (!nzchar(Sys.which("gh"))) {
      passer("`gh` introuvable dans le PATH")
    } else {
      runs <- gh(sprintf("repos/%s/actions/workflows/ci.yml/runs?per_page=30&status=completed", DEPOT),
                 ".workflow_runs[] | select(.conclusion == \"success\" or .conclusion == \"failure\") | [.id, .head_sha[0:7], .event, .head_branch, .conclusion, .run_started_at] | @tsv")
      if (is.null(runs)) {
        passer("`gh api` a échoué (réseau, authentification ou droits)")
      } else if (!length(runs)) {
        passer("aucune exécution terminée de ci.yml trouvée")
      } else {
        runs <- utils::head(strsplit(runs, "\t", fixed = TRUE), EXECUTIONS)
        etapes <- list(); infos <- list()
        secondes <- function(a, b) as.numeric(difftime(as.POSIXct(b, tz = "UTC", format = "%Y-%m-%dT%H:%M:%SZ"),
                                                       as.POSIXct(a, tz = "UTC", format = "%Y-%m-%dT%H:%M:%SZ"),
                                                       units = "secs"))
        instant <- function(x) as.POSIXct(x, tz = "UTC", format = "%Y-%m-%dT%H:%M:%SZ")
        for (r in runs) {
          url <- sprintf("repos/%s/actions/runs/%s/jobs?per_page=30", DEPOT, r[1L])
          j <- gh(url, ".jobs[] | [.id, .name, .started_at, .completed_at, .conclusion, .runner_name] | @tsv")
          s <- if (length(j)) gh(url, ".jobs[] | .name as $n | .steps[] | [$n, .number, .name, .started_at, .completed_at, .conclusion] | @tsv")
          if (!length(j) || !length(s)) {
            cat(sprintf("Exécution %s (%s) : jobs ou étapes introuvables ; ignorée.\n", r[1L], r[2L]))
            next
          }
          jf <- do.call(rbind, strsplit(j, "\t", fixed = TRUE))
          sf <- do.call(rbind, strsplit(s, "\t", fixed = TRUE))
          # Disposition : scindée si l'un des jobs R nommés existe, sinon job unique ancien.
          scindee <- any(jf[, 2L] %in% JOBS_R)
          noms_r <- if (scindee) JOBS_R[JOBS_R %in% jf[, 2L]] else JOB
          if (!scindee && !(JOB %in% jf[, 2L])) {
            cat(sprintf("Exécution %s (%s) : aucun job R trouvé ; ignorée.\n", r[1L], r[2L]))
            next
          }
          kr <- jf[, 2L] %in% noms_r
          dur_jobs <- stats::setNames(secondes(jf[kr, 3L], jf[kr, 4L]), jf[kr, 2L])
          debut <- suppressWarnings(min(instant(jf[kr, 3L]), na.rm = TRUE))
          ka <- scindee && (JOB %in% jf[, 2L])
          fin <- if (ka) instant(jf[jf[, 2L] == JOB, 4L][1L]) else suppressWarnings(max(instant(jf[kr, 4L]), na.rm = TRUE))
          if (is.na(fin) || !is.finite(as.numeric(fin))) fin <- suppressWarnings(max(instant(jf[kr, 4L]), na.rm = TRUE))
          sr <- sf[sf[, 1L] %in% noms_r, , drop = FALSE]
          d <- secondes(sr[, 4L], sr[, 5L])
          d[sr[, 6L] != "success"] <- NA_real_   # étape non réussie ou sautée : durée non retenue
          k <- grepl(ETAPES_RETENUES, sr[, 3L])
          etapes[[r[1L]]] <- stats::setNames(d[k], sr[k, 3L])
          conclusions <- jf[jf[, 2L] %in% c(noms_r, if (scindee) JOB), 5L]
          infos[[r[1L]]] <- list(sha = r[2L], branche = r[4L], evenement = r[3L],
                                 conclusion = if (all(conclusions == "success")) "success" else paste(unique(conclusions[conclusions != "success"]), collapse = "/"),
                                 disposition = if (scindee) "scindée" else "job unique",
                                 mur = as.numeric(difftime(fin, debut, units = "secs")),
                                 jobs = dur_jobs, somme_jobs = sum(dur_jobs, na.rm = TRUE),
                                 runner = paste(unique(jf[kr, 6L]), collapse = ","))
        }
        if (!length(etapes)) {
          passer("aucune exécution exploitable")
        } else {
          noms <- unique(unlist(lapply(etapes, names)))
          cat(sprintf("Exécutions retenues (terminées, hors annulées ; %d demandée(s)) :\n", EXECUTIONS))
          for (id in names(infos)) {
            i <- infos[[id]]
            cat(sprintf("  %s  %s  %-17s %-36s %s (%s), durée murale %.0f s, exécuteur(s) %s\n", id, i$sha, i$evenement,
                        substr(i$branche, 1L, 36L), i$conclusion, i$disposition, i$mur, i$runner))
          }
          m <- vapply(etapes, function(e) unname(e[noms]), numeric(length(noms)))
          m <- matrix(m, nrow = length(noms), dimnames = list(noms, names(etapes)))
          cat(sprintf("\n--- Durée écoulée par étape (s ; chronométrage, médiane sur %d exécutions de la CI) ; NA : étape absente, sautée ou non réussie ---\n",
                      length(etapes)))
          cat(cadrer("étape", 46L), sprintf("%11s", names(etapes)), sprintf("%9s", "médiane"), "\n", sep = " ")
          for (n in noms)
            cat(cadrer(n, 46L), sprintf("%11s", ifelse(is.na(m[n, ]), "NA", sprintf("%.0f", m[n, ]))),
                sprintf("%9s", if (all(is.na(m[n, ]))) "NA" else sprintf("%.0f", stats::median(m[n, ], na.rm = TRUE))),
                "\n", sep = " ")
          # Durées de job : une ligne par job R (nom de la disposition scindée ou « Tests (R 4.3.3) »
          # seul), NA si le job est absent de l'exécution ; durée murale ; somme des jobs R.
          njobs <- unique(unlist(lapply(infos, function(i) names(i$jobs))))
          cat(sprintf("\n--- Durée de job (s ; started_at à completed_at ; NA : job absent de l'exécution) ---\n"))
          for (n in njobs) {
            v <- vapply(infos, function(i) if (n %in% names(i$jobs)) unname(i$jobs[n]) else NA_real_, 0)
            cat(cadrer(n, 46L), sprintf("%11s", ifelse(is.na(v), "NA", sprintf("%.0f", v))),
                sprintf("%9s", if (all(is.na(v))) "NA" else sprintf("%.0f", stats::median(v, na.rm = TRUE))), "\n", sep = " ")
          }
          tm <- vapply(infos, function(i) i$mur, 0)
          ts <- vapply(infos, function(i) i$somme_jobs, 0)
          cat(cadrer("DURÉE MURALE (1er job R à fin agrégateur)", 46L), sprintf("%11.0f", tm),
              sprintf("%9.0f", stats::median(tm)), "\n", sep = " ")
          cat(cadrer("somme des durées des jobs R", 46L), sprintf("%11.0f", ts),
              sprintf("%9.0f", stats::median(ts)), "\n", sep = " ")
          cat(sprintf("Part des étapes retenues dans la somme des jobs R (médiane) : %.0f %%\n",
                      100 * stats::median(vapply(names(etapes), function(id) sum(etapes[[id]], na.rm = TRUE), 0) / ts)))
        }
      }
    }
  }
})
cat("\nFin de la mesure (chronométrage : durées de ce passage sur cette machine, non reproductibles, sans portée hors de ces conditions).\n")
# Bilan du harnais (garde de sortie) : mode rapport, jamais de code de sortie 1 pour un échec de test.
bilan(code_sortie = FALSE)
