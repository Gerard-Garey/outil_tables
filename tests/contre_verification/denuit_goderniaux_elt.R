# -----------------------------------------------------------------------------
#  tests/contre_verification/denuit_goderniaux_elt.R : valeurs de
#  contre-vérification de la fermeture de Denuit-Goderniaux
#  (ajuster_denuit_goderniaux() et valeurs_denuit_goderniaux(), module
#  fermeture : ajustement de ln q_x = c (omega - x)^2 sur [x*, x_max], valeurs
#  fermées de x_r à omega) par la source d'ELT 1.7, fonction .CompletionDG2005
#  (fichier R/S07.R de l'archive CRAN) ; part de #5 ; spécification
#  d'actuary, avis préalable à (E1) de B50, § 6 ; docs/feuille-de-route.md
#  § 1.53, (E1) à (E3) ; M731 ; ADR 0002, point 4 et troisième annotation du
#  16/10/2026 (la source d'ELT s'exécute seulement hors du dépôt, sans Java, en
#  appoint, sans qu'aucun code en soit copié ; M40, M42)
#
#  HORS CI ET HORS BATTERIE : exécuté à la main, sur ordre du mainteneur ;
#  jamais sourcé par une batterie. N'emploie pas tablexp, aucun package hors
#  base, stats, utils et tools : l'archive ELT_1.7.tar.gz, tenue hors du dépôt,
#  est passée en argument ; seul son fichier ELT/R/S07.R est extrait dans un
#  répertoire temporaire et chargé par sys.source() dans un environnement
#  neuf. Jamais de chargement du package ELT (il dépend de Java par xlsx : le package n'est
#  ni installé ni chargé), rien d'ELT n'est copié dans le dépôt. Lit le jeu
#  fixé tests/contre_verification/jeu_denuit_goderniaux.csv (blocs A_R15_F,
#  B_R16_H et etalonnage, voir son en-tête). NON EXÉCUTÉ à sa création
#  (05/12/2026) : il est exécuté à (E2), par la session principale.
#
#  Paramètres par jeu, fixés ici (omega = 130 pour les trois : ELT l'impose,
#  la dimension de QxtFinal en dépend) :
#    A_R15_F    x* = 82, x_max = 90, x_r = 88
#    B_R16_H    x* = 70, x_max = 90, x_r = 91 (= x_max + 1, aucun âge estimé remplacé)
#    etalonnage x* = 70, x_max = 90, x_r = 80
#  Appel, par jeu (y = 2020 n'est qu'une étiquette de l'année) :
#    .CompletionDG2005(matrix(qx[age <= x_max]), age[age <= x_max], 2020,
#                      c(x*, x*), c(x_r, 130), jeu)
#  RangeStart = c(x*, x*) fixe l'âge de départ : le choix de x* par le R2
#  ajusté d'ELT n'est pas exercé, OptAge doit valoir x*. Grandeurs relevées :
#  OptAge, OptCt (le c d'ELT) et CompletionMat (valeurs fermées de x_r à 130).
#  Non relevés, car sans pendant dans le moteur : QxtFinal (lissage du raccord
#  par moyenne géométrique sur +/- 5 âges) et OptR2 (R2 ajusté de la
#  quadratique non contrainte, non le r2_centre du modèle contraint).
#
#  Pourquoi ELT et le moteur doivent s'accorder (spécification, § 4) : ELT
#  ajuste une quadratique AVEC constante sur ln q (valeurs ajustées y^ = H y,
#  H projecteur orthogonal sur span{1, a, a^2}), puis régresse SANS constante
#  ln exp(y^) sur z = (omega - x)^2 ; z appartient à span{1, a, a^2} (au
#  moins 3 âges dans la plage), donc z'y^ = z'y et c_ELT = z'y / z'z, le c du
#  moteur. Égalité exacte en arithmétique exacte ; l'écart numérique vient de
#  la QR de lm sur un design non centré (conditionnement relevé en en-tête) et
#  de l'aller-retour log(exp()) : 1e-12 en relatif est une tolérance de
#  mesure, non une borne garantie.
#
#  Écarts de convention connus d'ELT (consignés, non corrigés) : plage bornée
#  à 100 ans (min(max(x), 100) ; non exercée, les jeux s'arrêtent à 90) ;
#  omega imposé à 130 ; valeurs fermées de x_r inclus à 130 (le moteur pose
#  q_omega = 1 comme littéral, ELT calcule exp(c * 0) = 1) ; aucun contrôle du
#  domaine de q (NaN si q <= 0).
#
#  Garde-fous avant tout appel d'ELT, par jeu (arrêt sans rien écrire) : âges
#  contigus croissants ; x_max <= 100 ; au moins 3 âges dans [x*, x_max] ;
#  min(age) + 11 <= x_r <= x_max + 1 (le lissage du raccord d'ELT lit les
#  indices x_r - min - 10 à x_r - min + 10 de QxtFinal : un indice nul est
#  ignoré en silence sous x_r - 10 = min, et x_r > x_max + 1 sort de la
#  matrice q) ; x_r + 10 <= 130 ; q dans ]0, 1[ sur la plage.
#
#  Étalonnage d'abord (bloc etalonnage, loi vraie c0 = -1e-3 connue) ; le
#  script s'arrête, sans rien écrire, en imprimant les valeurs obtenues, si
#  OptAge != x*, si |OptCt / c0 - 1| > 1e-12 ou si CompletionMat s'écarte de
#  exp(c0 (130 - x)^2) de plus de 1e-12 en relatif : tout écart de convention
#  est consigné comme écart documenté, jamais ajusté en silence. Les
#  avertissements d'ELT (l'ajustement parfait de l'étalonnage en émet
#  vraisemblablement : « essentially perfect fit », attendu) sont capturés et
#  consignés en en-tête, jamais masqués.
#
#  Écrit, par jeu : jeu, grandeur, age, valeur (en %.17g) : opt_age (âge
#  vide), opt_ct (âge vide), q_ferme à chaque âge de x_r à 130. En-tête du
#  fichier de valeurs (lignes « # ») : R.version.string, date UTC, SHA-256 de
#  l'archive et de S07.R extrait, résultat de l'étalonnage, avertissements
#  capturés, conditionnement kappa du design [1, a, a^2] de chaque jeu
#  (kappa(cbind(1, a, a^2), exact = TRUE), a = âge - min(âge), calculé par le
#  script lui-même : diagnostic si un écart dépasse le seuil), sessionInfo().
#  Le fichier est versionné par commit `tests:` de la session principale, sur
#  ordre du mainteneur ; toute régénération est accompagnée d'un tableau avant
#  / après.
#
#  Comparaison au moteur (à (E2) ; sur une copie installée de tablexp, depuis
#  la racine du dépôt), par jeu, avec j = jeu relu par
#  utils::read.csv("tests/contre_verification/jeu_denuit_goderniaux.csv",
#  comment.char = "#", colClasses = c("character", "integer", "character"))
#  dont qx est passé par as.numeric(), et v = valeurs relues par
#  utils::read.csv(<sortie>, comment.char = "#", colClasses =
#  c("character", "character", "integer", "character")) dont valeur est passé
#  par as.numeric() :
#      r <- tablexp:::ajuster_denuit_goderniaux(j$age, j$qx, x*, 90, 130)
#      tablexp:::valeurs_denuit_goderniaux(r$c, x_r:129, 130)
#  contre opt_ct et q_ferme (x_r à 129). Critères : écart relatif <= 1e-12 sur
#  c et sur chaque valeur ; opt_age = x* ; q_ferme(130) = 1 exactement
#  (comparaison exacte, le moteur ne l'évalue pas). Au-delà de 1e-12 : arrêt,
#  question pour actuary, aucun élargissement de la tolérance.
#
#  Usage (depuis la racine du dépôt) :
#      Rscript tests/contre_verification/denuit_goderniaux_elt.R <ELT_1.7.tar.gz> [fichier]
#  Sans second argument : tests/contre_verification/valeurs_denuit_goderniaux_elt.csv.
# -----------------------------------------------------------------------------

local({
  SHA256_ARCHIVE <- "0c3127a9cac3c4ee6b79a52ec726db5b6667c8ffd734471fdf3af5f96d66f7d9"
  OMEGA <- 130L
  TOLERANCE <- 1e-12
  # Paramètres par jeu : x*, x_max, x_r.
  PARAMETRES <- list(A_R15_F = c(xs = 82L, xm = 90L, xr = 88L),
                     B_R16_H = c(xs = 70L, xm = 90L, xr = 91L),
                     etalonnage = c(xs = 70L, xm = 90L, xr = 80L))
  C0 <- -1e-3  # loi vraie du bloc etalonnage

  args_r <- commandArgs(FALSE)
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", args_r, value = TRUE)), fixed = TRUE)
  dossier <- if (length(f)) dirname(normalizePath(f[1L])) else file.path("tests", "contre_verification")
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) < 1L || length(args) > 2L)
    stop("usage : Rscript denuit_goderniaux_elt.R <ELT_1.7.tar.gz> [fichier de sortie]", call. = FALSE)
  archive <- args[1L]
  sortie <- if (length(args) >= 2L) args[2L] else file.path(dossier, "valeurs_denuit_goderniaux_elt.csv")
  if (!file.exists(archive)) stop(sprintf("archive introuvable : %s", archive), call. = FALSE)

  # SHA-256 par l'outil système (tools::sha256sum n'existe pas sous R 4.3.3).
  sha256 <- function(fichier) {
    outil <- Sys.which("sha256sum")
    if (!nzchar(outil)) stop("outil sha256sum introuvable : contrôle d'identité impossible", call. = FALSE)
    substr(system2(outil, shQuote(normalizePath(fichier)), stdout = TRUE), 1L, 64L)
  }
  sha_archive <- sha256(archive)
  if (!identical(sha_archive, SHA256_ARCHIVE))
    stop(sprintf("SHA-256 de l'archive différent de celui consigné (ELT 1.7) : obtenu %s, attendu %s ; aucune valeur écrite",
                 sha_archive, SHA256_ARCHIVE), call. = FALSE)

  # Seul ELT/R/S07.R est extrait, dans un répertoire temporaire, puis chargé
  # dans un environnement neuf : définitions de fonctions seulement, jamais
  # chargement du package ELT.
  extraction <- file.path(tempdir(), "elt_extrait")
  dir.create(extraction, showWarnings = FALSE)
  utils::untar(archive, files = "ELT/R/S07.R", exdir = extraction)
  fichier_s07 <- file.path(extraction, "ELT", "R", "S07.R")
  if (!file.exists(fichier_s07)) stop("ELT/R/S07.R absent de l'archive", call. = FALSE)
  sha_s07 <- sha256(fichier_s07)
  if (!("package:stats" %in% search())) stop("le package stats n'est pas attaché", call. = FALSE)
  env_elt <- new.env(parent = globalenv())
  sys.source(fichier_s07, envir = env_elt)
  if (!is.function(env_elt$.CompletionDG2005)) stop(".CompletionDG2005 absente de S07.R", call. = FALSE)

  # Jeu fixé.
  jeu <- utils::read.csv(file.path(dossier, "jeu_denuit_goderniaux.csv"), comment.char = "#", stringsAsFactors = FALSE,
                         colClasses = c("character", "integer", "character"))
  jeu$qx <- as.numeric(jeu$qx)
  if (!setequal(unique(jeu$jeu), names(PARAMETRES)))
    stop(sprintf("blocs du jeu (%s) différents des paramètres du script (%s)", paste(unique(jeu$jeu), collapse = ", "),
                 paste(names(PARAMETRES), collapse = ", ")), call. = FALSE)

  # Garde-fous ; arrêt avant tout appel d'ELT.
  controler <- function(nom, age, q) {
    p <- PARAMETRES[[nom]]; xs <- p[["xs"]]; xm <- p[["xm"]]; xr <- p[["xr"]]
    refus <- function(motif) stop(sprintf("jeu %s : %s ; aucune valeur écrite", nom, motif), call. = FALSE)
    if (anyNA(age) || anyNA(q) || length(age) < 2L || any(diff(age) != 1L)) refus("âges non contigus croissants ou valeurs manquantes")
    if (xm > 100L) refus(sprintf("x_max = %d > 100 (plage bornée à 100 par ELT)", xm))
    if (!(xs %in% age && xm %in% age)) refus("x* ou x_max hors des âges du jeu")
    if (sum(age >= xs & age <= xm) < 3L) refus("moins de 3 âges dans [x*, x_max] (l'égalité des deux ajustements exige un design de rang 3)")
    if (!(min(age) + 11L <= xr && xr <= xm + 1L)) refus(sprintf("x_r = %d hors de [min(âge) + 11, x_max + 1]", xr))
    if (xr + 10L > OMEGA) refus(sprintf("x_r + 10 = %d > %d", xr + 10L, OMEGA))
    qp <- q[age >= xs & age <= xm]
    if (!all(qp > 0 & qp < 1)) refus("q hors de ]0, 1[ sur la plage")
    invisible(NULL)
  }
  for (j in names(PARAMETRES)) {
    t <- jeu[jeu$jeu == j, , drop = FALSE]
    controler(j, t$age, t$qx)
  }

  # Appel d'ELT, avertissements capturés.
  avertissements <- character()
  appeler <- function(nom) {
    t <- jeu[jeu$jeu == nom, , drop = FALSE]
    p <- PARAMETRES[[nom]]
    plage <- t$age <= p[["xm"]]
    r <- withCallingHandlers(
      env_elt$.CompletionDG2005(matrix(t$qx[plage]), t$age[plage], 2020, c(p[["xs"]], p[["xs"]]), c(p[["xr"]], OMEGA), nom),
      warning = function(w) {
        avertissements <<- c(avertissements, sprintf("%s : %s", nom, conditionMessage(w)))
        invokeRestart("muffleWarning")
      })
    ages_fermes <- p[["xr"]]:OMEGA
    stopifnot(length(r$CompletionMat[, 1L]) == length(ages_fermes))
    list(opt_age = as.numeric(r$CompletionValues[1L, "OptAge"]), opt_ct = as.numeric(r$CompletionValues[1L, "OptCt"]),
         ages = ages_fermes, q_ferme = as.numeric(r$CompletionMat[, 1L]))
  }
  rel <- function(a, b) abs(a / b - 1)

  # Étalonnage : loi vraie connue, avant toute valeur.
  e <- appeler("etalonnage")
  pe <- PARAMETRES[["etalonnage"]]
  attendu <- exp(C0 * (OMEGA - e$ages)^2)
  ecart_c <- rel(e$opt_ct, C0)
  ecart_v <- max(rel(e$q_ferme, attendu))
  if (!identical(e$opt_age, as.numeric(pe[["xs"]])) || !(ecart_c <= TOLERANCE) || !(ecart_v <= TOLERANCE))
    stop(sprintf(paste("étalonnage en échec : OptAge = %s (%d attendu), OptCt = %.17g (c0 = %.17g, écart relatif %.3g),",
                       "écart relatif maximal de CompletionMat à exp(c0 (130 - x)^2) = %.3g (seuil %.0e) ; avertissements : %s ;",
                       "aucune valeur écrite"),
                 format(e$opt_age), pe[["xs"]], e$opt_ct, C0, ecart_c, ecart_v, TOLERANCE,
                 if (length(avertissements)) paste(avertissements, collapse = " | ") else "aucun"), call. = FALSE)
  etalonnage <- sprintf("etalonnage (c0 = %s) : OptAge = %s, OptCt = %.17g, ecart relatif sur c %.3g, ecart relatif maximal sur CompletionMat %.3g (seuil %.0e) : conforme",
                        format(C0), format(e$opt_age), e$opt_ct, ecart_c, ecart_v, TOLERANCE)

  # Valeurs des jeux A et B.
  resultats <- list(etalonnage = e)
  for (j in c("A_R15_F", "B_R16_H")) resultats[[j]] <- appeler(j)
  res <- do.call(rbind, lapply(names(resultats), function(j) {
    r <- resultats[[j]]
    data.frame(jeu = j, grandeur = c("opt_age", "opt_ct", rep("q_ferme", length(r$ages))),
               age = c(NA_integer_, NA_integer_, as.integer(r$ages)),
               valeur = sprintf("%.17g", c(r$opt_age, r$opt_ct, r$q_ferme)), stringsAsFactors = FALSE)
  }))

  # Conditionnement du design d'ELT, par jeu (diagnostic).
  kappas <- vapply(names(PARAMETRES), function(j) {
    p <- PARAMETRES[[j]]
    a <- (p[["xs"]] - min(jeu$age[jeu$jeu == j])):(p[["xm"]] - min(jeu$age[jeu$jeu == j]))
    kappa(cbind(1, a, a^2), exact = TRUE)
  }, numeric(1L))

  entete <- c(paste("# R :", R.version.string),
              paste("# date (UTC) :", format(Sys.time(), "%Y-%m-%d %H:%M:%S", tz = "UTC"), "UTC"),
              "# source : ELT 1.7 (CRAN), fonction .CompletionDG2005 de ELT/R/S07.R, chargee par sys.source() ; package ELT jamais charge",
              paste("# SHA-256 de l'archive ELT_1.7.tar.gz :", sha_archive),
              paste("# SHA-256 de ELT/R/S07.R extrait :", sha_s07),
              paste("# jeu :", "tests/contre_verification/jeu_denuit_goderniaux.csv"),
              sprintf("# parametres %s : x* = %d, x_max = %d, x_r = %d, omega = %d", names(PARAMETRES),
                      vapply(PARAMETRES, `[[`, 1L, "xs"), vapply(PARAMETRES, `[[`, 1L, "xm"), vapply(PARAMETRES, `[[`, 1L, "xr"), OMEGA),
              paste("#", etalonnage),
              sprintf("# kappa du design [1, a, a^2] (a = age - min(age)) : %s", paste(sprintf("%s %.3g", names(kappas), kappas), collapse = " ; ")),
              if (length(avertissements)) paste("# avertissement ELT :", avertissements) else "# avertissement ELT : aucun",
              paste("#", utils::capture.output(utils::sessionInfo())))
  con <- file(sortie, open = "w", encoding = "UTF-8")
  on.exit(close(con))
  writeLines(entete, con)
  utils::write.csv(res, con, row.names = FALSE, quote = TRUE, na = "")
  cat(sprintf("%d valeur(s) écrite(s) dans %s\n", nrow(res), sortie))
})
