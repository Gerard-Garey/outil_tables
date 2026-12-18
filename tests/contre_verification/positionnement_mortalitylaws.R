# -----------------------------------------------------------------------------
#  tests/contre_verification/positionnement_mortalitylaws.R : valeurs de
#  contre-vérification de l'étape `positionnement`, méthodes 2 (brass :
#  mu = ln(1 + e^eta), eta = alpha + beta logit q~ ; #588, critère 5) et 3
#  (glm_reference : ln mu = beta0 + beta1 ln mu~ + beta2 x ; #589, critère
#  5), par MortalityLaws::MortalityLaw() (custom.law, opt.method =
#  "poissonL") ; ADR 0002, sixième annotation du 17/12/2026, A18 ; décision
#  D12 (a), M1059 ; étape (C) de B65, PR #587 ; docs/feuille-de-route.md,
#  § 1.68.
#
#  HORS CI ET HORS BATTERIE : jamais sourcé par une batterie. Deux modes.
#   - « jeu » : écrit le jeu fixé tests/contre_verification/
#     jeu_positionnement.csv (deux jeux simulés, voir plus bas) ; emploie
#     tablexp (installé depuis l'arbre de travail par le harnais, pour lire
#     TD 88-90 embarquée) ; exécutable sous R 4.3.3.
#       LC_ALL=C.UTF-8 Rscript tests/contre_verification/positionnement_mortalitylaws.R jeu [fichier]
#     (locale UTF-8 requise, sinon sortie en échec par bilan()).
#   - défaut : ajuste les deux méthodes par MortalityLaws sur ce jeu et écrit
#     le relevé figé tests/contre_verification/
#     valeurs_positionnement_mortalitylaws.csv (ou [fichier]). N'emploie pas
#     tablexp : il ne lit que le jeu. Exécuté à la main, sur ordre du
#     mainteneur, sur un poste muni de MortalityLaws >= 3.0.0 (installé hors
#     du dépôt, dans une bibliothèque propre ; aucune dépendance à Java ;
#     MortalityLaws 3.0.0 exige R >= 4.5.0, A12, rapporté).
#       Rscript tests/contre_verification/positionnement_mortalitylaws.R [fichier]
#  NON EXÉCUTÉ dans ce mode à sa création (17/12/2026) : le conteneur de la
#  session (R 4.3.3) n'a pas MortalityLaws. L'API employée (MortalityLaw(x,
#  Dx, Ex, law, opt.method, parS, custom.law), loi sur mesure function(x,
#  par) rendant une liste qui contient hx ; composants coefficients et
#  fitted.values du résultat) l'est d'après sa documentation, NON VÉRIFIÉE
#  ici ; l'optimisation sur ln(par) (par = exp(theta)) est rapportée
#  (rapport d'actuary-approfondi ad98a7e), non vérifiée. Le contrôle
#  préalable qui suit vérifie le tout avant toute valeur.
#
#  Paramétrisation des lois sur mesure : par = (e^theta_1, ..., e^theta_p),
#  theta les paramètres de la méthode (alpha, beta ; beta0, beta1, beta2) ;
#  la loi calcule theta = ln |par|, de sorte que l'ajustement vaut que
#  MortalityLaws optimise sur ln(par) (rapporté) ou sur par (|.| : tout theta
#  réel atteint) ; theta^ = ln |par^|. Comportement de MortalityLaws envers
#  l'âge x (A18 : non vérifié) : la loi n'emploie pas les valeurs de x
#  qu'elle reçoit, seulement leur nombre et leur ordre (covariables logit
#  q~, ln mu~ et âge prises du jeu, par position) ; elle refuse un x d'une
#  autre longueur que le jeu, et le premier x reçu (min, max) est consigné
#  en en-tête du relevé.
#
#  Contrôle préalable (A18 : loi à paramètres connus), avant toute valeur ;
#  le script s'arrête sans rien écrire si l'un des points échoue, en
#  imprimant les valeurs obtenues :
#    K1 : loi intégrée "gompertz" de MortalityLaws, hx = A e^(B x), A = 5e-5,
#         B = 0,09, âges 30 à 90, Ex = 1e4, Dx = Ex hx (sans aléa) : valeurs
#         ajustées à TOLERANCE_HX près en relatif ; coefficients
#         consignés (écart à (A, B) imprimé, sans arrêt : une mise à
#         l'échelle de x par le package les changerait, non les valeurs
#         ajustées) ;
#    K2, K3 : lois sur mesure brass et glm_reference sur l'exposition et le
#         q~ de chaque jeu, Dx = Ex mu(theta) sans aléa, theta du jeu :
#         valeurs ajustées à TOLERANCE_HX près en relatif et theta^ à
#         TOLERANCE_THETA près en absolu.
#  Tolérances (non tirées d'une source ; à revoir sur la mesure, sans
#  changer le jeu) : TOLERANCE_HX = 1e-6 ; TOLERANCE_THETA = 1e-4, plus
#  large parce que la méthode 3 est quasi colinéaire (ln mu~ et x : VIF
#  d'environ 200 sur TD 88-90, tests/mesures/
#  constat_positionnement_glm_reference.R) et que l'optimiseur de
#  MortalityLaws n'est pas celui du moteur : sur une maquette (optim,
#  BFGS puis Nelder-Mead), theta^ de K3 s'écarte de 1,9e-6 de la loi
#  connue, les valeurs ajustées beaucoup moins (mesure du 17/12/2026, hors
#  MortalityLaws).
#  Ajustement : deux passes par méthode, la seconde partant de la première
#  (départs de la première : brass (0, 1), glm_reference (0, 1, 0), la
#  référence elle-même) ; relevé : seconde passe ; écart entre passes
#  consigné. Un écart entre passes supérieur à TOLERANCE_THETA, au contrôle
#  préalable comme à l'ajustement, arrête le script sans rien écrire
#  (optimum non atteint). Le diagnostic de convergence propre à
#  MortalityLaws (composant opt.diagnosis, rapporté, non vérifié) n'est pas
#  lu : il est à lire, et à ajouter à ce critère, une fois son API vérifiée
#  sur le poste d'exécution.
#
#  Écrit (une ligne par grandeur ; valeur en %.17g) : jeu, cas (controle_K1,
#  controle_K2, controle_K3, ajustement), grandeur (paramètres theta ;
#  hx par âge ; log_vraisemblance = somme de Dx ln(Ex hx^) - Ex hx^ -
#  ln Gamma(Dx + 1), calculée ici (égale à la somme des ln dpois(Dx, Ex hx^)
#  pour Dx entier, constante comprise ; définie aussi pour les Dx non
#  entiers des contrôles) ; ecart_passes = max |theta^ passe 2 - passe 1|),
#  age (NA hors hx), valeur. Le fichier porte en en-tête (lignes « # »)
#  R.version.string, packageVersion("MortalityLaws"), la date, l'empreinte
#  MD5 du jeu lu (tools::md5sum()), le x reçu par les lois sur mesure, les
#  tolérances et sessionInfo(). Il est versionné par commit
#  `tests:` de la session principale, sur ordre du mainteneur ; toute
#  régénération est accompagnée d'un tableau avant / après. Lecture par les
#  tests du positionnement (tests/unitaires/test_positionnement_brass.R et
#  test_positionnement_glm_reference.R) : après l'exécution, selon la règle
#  de M682 (iii) ; tolérances fixées alors, sur la mesure.
#
#  Jeu (mode « jeu ») : deux jeux sur les âges 30 à 90, sans segmentation,
#  q~ = TD 88-90 embarquée (table_embarquee(), qx en %.17g, contrôle
#  aller-retour), exposition centrale E_x = 3000 exp(-((x - 60) / 30)^2)
#  arrondie au dixième (formule, sans aléa), décès D_x ~ Poisson(E_x mu_x)
#  sous RNGkind("Mersenne-Twister", "Inversion", "Rejection") (générateur du
#  package, GENERATEUR) :
#    brass         : (alpha, beta) = (-0,3 ; 0,95), graine 22311303 ;
#    glm_reference : (beta0, beta1, beta2) = (-1 ; 0,8 ; 0,008), graine
#                    22311304.
#  Lois vraies des références réalistes de test_positionnement_brass.R et
#  test_positionnement_glm_reference.R.
# -----------------------------------------------------------------------------

ARGS_PV <- commandArgs(trailingOnly = TRUE)
DOSSIER_PV <- local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  if (length(f)) dirname(normalizePath(f[1L])) else file.path("tests", "contre_verification")
})
JEU_PV <- file.path(DOSSIER_PV, "jeu_positionnement.csv")
AGES_PV <- 30:90
VRAI_PV <- list(brass = c(alpha = -0.3, beta = 0.95), glm_reference = c(beta0 = -1, beta1 = 0.8, beta2 = 0.008))
GRAINES_PV <- c(brass = 22311303L, glm_reference = 22311304L)
# Force de chaque méthode : theta, puis covariables du jeu (q~, âge).
force_pv <- function(methode, theta, q, age) {
  if (identical(methode, "brass")) {
    eta <- theta[[1L]] + theta[[2L]] * stats::qlogis(q)
    pmax(eta, 0) + log1p(exp(-abs(eta)))
  } else exp(theta[[1L]] + theta[[2L]] * log(-log1p(-q)) + theta[[3L]] * age)
}

if (length(ARGS_PV) && identical(ARGS_PV[1L], "jeu")) {
  # --- mode « jeu » : écrit le jeu fixé (tablexp requis) ------------------------
  source(file.path(dirname(DOSSIER_PV), "harnais.R"), local = globalenv())
  # Locale UTF-8 requise : l'en-tête du jeu est en UTF-8.
  if (!isTRUE(l10n_info()[["UTF-8"]])) {
    verifier("locale UTF-8 requise (l10n_info()[[\"UTF-8\"]])", FALSE)
    bilan()
  }
  installer_tablexp(racine_depot())
  sortie <- if (length(ARGS_PV) >= 2L) ARGS_PV[2L] else JEU_PV
  TD <- table_embarquee("TD 88-90")
  q <- TD$qx[match(AGES_PV, TD$age)]
  verifier("TD 88-90 : un q dans ]0, 1[ à chaque âge de 30 à 90", !anyNA(q) && all(q > 0 & q < 1))
  verifier("aller-retour %.17g des q de TD 88-90", identical(as.numeric(sprintf("%.17g", q)), q))
  E <- round(3000 * exp(-((AGES_PV - 60) / 30)^2), 1)
  jeu <- NULL
  for (m in names(VRAI_PV)) {
    mu <- force_pv(m, VRAI_PV[[m]], q, AGES_PV)
    RNGkind("Mersenne-Twister", "Inversion", "Rejection")
    set.seed(GRAINES_PV[[m]])
    d <- stats::rpois(length(E), E * mu)
    cat(sprintf("Jeu %s : graine %d, décès attendus %.6g, observés %d, exposition centrale %.6g années\n",
                m, GRAINES_PV[[m]], sum(E * mu), sum(d), sum(E)))
    jeu <- rbind(jeu, data.frame(jeu = m, age = AGES_PV, qx_reference = sprintf("%.17g", q),
                                 exposition_centrale = sprintf("%.1f", E), evenements = as.integer(d),
                                 stringsAsFactors = FALSE))
  }
  verifier("générateur du jeu égal à celui du package (tablexp:::GENERATEUR)",
           identical(unname(RNGkind()), unname(tablexp:::GENERATEUR)))
  entete <- c(
    "# tests/contre_verification/jeu_positionnement.csv : jeux fixés de la contre-vérification hors CI des méthodes brass (#588)",
    "# et glm_reference (#589) du positionnement par MortalityLaws (tests/contre_verification/positionnement_mortalitylaws.R, mode « jeu » ;",
    "# ADR 0002, sixième annotation, A18). Âges 30 à 90, sans segmentation ; qx_reference = TD 88-90 embarquée (table_embarquee()), en %.17g ;",
    "# exposition_centrale = round(3000 exp(-((x - 60) / 30)^2), 1) (formule, sans aléa) ; evenements ~ Poisson(E mu) sous",
    "# RNGkind(\"Mersenne-Twister\", \"Inversion\", \"Rejection\") : brass, mu = ln(1 + e^eta), eta = -0,3 + 0,95 logit q~, graine 22311303 ;",
    "# glm_reference, ln mu = -1 + 0,8 ln mu~ + 0,008 x, mu~ = -ln(1 - q~), graine 22311304.",
    sprintf("# Écrit sous %s.", R.version.string))
  con <- file(sortie, open = "w", encoding = "UTF-8")
  writeLines(entete, con)
  utils::write.csv(jeu, con, row.names = FALSE, quote = TRUE)
  close(con)
  relu <- utils::read.csv(sortie, comment.char = "#", stringsAsFactors = FALSE, colClasses = c(qx_reference = "character"))
  verifier("jeu relu : q, exposition et décès identiques à l'écriture",
           identical(as.numeric(relu$qx_reference), rep(q, 2L)) && identical(as.numeric(relu$exposition_centrale), rep(E, 2L)) &&
             identical(as.integer(relu$evenements), as.integer(jeu$evenements)))
  cat(sprintf("%d ligne(s) écrite(s) dans %s\n", nrow(jeu), sortie))
  bilan()
} else local({
  # --- mode par défaut : ajustement par MortalityLaws -----------------------------
  sortie <- if (length(ARGS_PV)) ARGS_PV[1L] else file.path(DOSSIER_PV, "valeurs_positionnement_mortalitylaws.csv")
  TOLERANCE_HX <- 1e-6
  TOLERANCE_THETA <- 1e-4
  jeu <- utils::read.csv(JEU_PV, comment.char = "#", stringsAsFactors = FALSE,
                         colClasses = c(qx_reference = "character"))
  jeu$qx_reference <- as.numeric(jeu$qx_reference)
  suppressPackageStartupMessages(library(MortalityLaws))
  if (utils::packageVersion("MortalityLaws") < "3.0.0")
    stop(sprintf("MortalityLaws %s : version 3.0.0 au moins requise (ADR 0002, A18 ; critère 5 de #588).",
                 as.character(utils::packageVersion("MortalityLaws"))), call. = FALSE)
  x_recu <- NULL
  # Loi sur mesure de la méthode `methode` sur les covariables (q, age) d'un
  # jeu, par position ; par de départ par défaut : exp(depart).
  loi_sur_mesure <- function(methode, q, age, depart) {
    n <- length(q)
    par0 <- stats::setNames(exp(depart), paste0("e_", names(depart)))
    function(x, par = par0) {
      if (length(x) != n) stop(sprintf("loi sur mesure : x de longueur %d au lieu de %d.", length(x), n), call. = FALSE)
      if (is.null(x_recu)) x_recu <<- range(x)
      hx <- force_pv(methode, log(abs(unname(par))), q, age)
      list(hx = hx, par = par)
    }
  }
  ajuster <- function(methode, t, d, depart) {
    loi <- loi_sur_mesure(methode, t$qx_reference, t$age, depart)
    p1 <- MortalityLaw(x = t$age, Dx = d, Ex = t$exposition_centrale, custom.law = loi, opt.method = "poissonL",
                       parS = stats::setNames(exp(depart), paste0("e_", names(depart))))
    th1 <- stats::setNames(log(abs(unname(p1$coefficients))), names(depart))
    p2 <- MortalityLaw(x = t$age, Dx = d, Ex = t$exposition_centrale, custom.law = loi, opt.method = "poissonL",
                       parS = stats::setNames(exp(th1), paste0("e_", names(depart))))
    th2 <- stats::setNames(log(abs(unname(p2$coefficients))), names(depart))
    hx <- as.numeric(p2$fitted.values)
    m_ <- t$exposition_centrale * hx
    list(theta = th2, ecart_passes = max(abs(th2 - th1)), hx = hx,
         log_vraisemblance = sum(ifelse(d > 0, d * log(m_), 0) - m_ - lgamma(d + 1)))
  }
  lignes <- function(j, cas, a)
    rbind(data.frame(jeu = j, cas = cas, grandeur = names(a$theta), age = NA_integer_,
                     valeur = sprintf("%.17g", unname(a$theta)), stringsAsFactors = FALSE),
          data.frame(jeu = j, cas = cas, grandeur = "hx", age = a$age, valeur = sprintf("%.17g", a$hx),
                     stringsAsFactors = FALSE),
          data.frame(jeu = j, cas = cas, grandeur = c("log_vraisemblance", "ecart_passes"), age = NA_integer_,
                     valeur = sprintf("%.17g", c(a$log_vraisemblance, a$ecart_passes)), stringsAsFactors = FALSE))
  echecs <- character(0)
  # Écart entre passes au-delà de TOLERANCE_THETA : optimum non atteint.
  controle_passes <- function(etiquette, a)
    if (!(a$ecart_passes <= TOLERANCE_THETA))
      echecs <<- c(echecs, sprintf("%s : écart entre passes %.3g", etiquette, a$ecart_passes))
  res <- NULL

  # K1 : loi intégrée gompertz, paramètres connus, données sans aléa.
  A <- 5e-5; B <- 0.09; Ex <- rep(1e4, length(AGES_PV)); hv <- A * exp(B * AGES_PV)
  g <- MortalityLaw(x = AGES_PV, Dx = Ex * hv, Ex = Ex, law = "gompertz", opt.method = "poissonL")
  ec_h <- max(abs(as.numeric(g$fitted.values) / hv - 1))
  cat(sprintf("K1 gompertz : écart relatif max des valeurs ajustées %.3g ; coefficients %s (connus A = %g, B = %g)\n",
              ec_h, paste(names(g$coefficients), sprintf("%.17g", g$coefficients), collapse = ", "), A, B))
  if (!(ec_h <= TOLERANCE_HX)) echecs <- c(echecs, sprintf("K1 : écart relatif %.3g", ec_h))
  res <- rbind(res, data.frame(jeu = "gompertz", cas = "controle_K1",
                               grandeur = c(names(g$coefficients), "ecart_relatif_hx"), age = NA_integer_,
                               valeur = sprintf("%.17g", c(unname(g$coefficients), ec_h)), stringsAsFactors = FALSE))

  # K2, K3 : lois sur mesure, paramètres connus, données sans aléa.
  depart <- list(brass = c(alpha = 0, beta = 1), glm_reference = c(beta0 = 0, beta1 = 1, beta2 = 0))
  for (m in names(VRAI_PV)) {
    t <- jeu[jeu$jeu == m, , drop = FALSE]
    t <- t[order(t$age), , drop = FALSE]
    dx <- t$exposition_centrale * force_pv(m, VRAI_PV[[m]], t$qx_reference, t$age)
    a <- ajuster(m, t, dx, depart[[m]])
    ec <- max(abs(a$theta - VRAI_PV[[m]]))
    ec_h <- max(abs(a$hx / force_pv(m, VRAI_PV[[m]], t$qx_reference, t$age) - 1))
    cas <- if (m == "brass") "controle_K2" else "controle_K3"
    cat(sprintf("%s %s : theta^ %s (connus %s), écart absolu max %.3g ; valeurs ajustées, écart relatif max %.3g ; écart entre passes %.3g\n",
                cas, m, paste(sprintf("%.17g", a$theta), collapse = ", "), paste(VRAI_PV[[m]], collapse = ", "), ec,
                ec_h, a$ecart_passes))
    if (!(ec <= TOLERANCE_THETA)) echecs <- c(echecs, sprintf("%s : theta^, écart absolu %.3g", cas, ec))
    if (!(ec_h <= TOLERANCE_HX)) echecs <- c(echecs, sprintf("%s : valeurs ajustées, écart relatif %.3g", cas, ec_h))
    controle_passes(cas, a)
    a$age <- t$age
    res <- rbind(res, lignes(m, cas, a))
  }
  if (length(echecs))
    stop(paste("contrôle préalable en échec, aucun relevé écrit :", paste(echecs, collapse = " ; ")), call. = FALSE)

  # Ajustements sur le jeu simulé.
  for (m in names(VRAI_PV)) {
    t <- jeu[jeu$jeu == m, , drop = FALSE]
    t <- t[order(t$age), , drop = FALSE]
    a <- ajuster(m, t, t$evenements, depart[[m]])
    cat(sprintf("Ajustement %s : theta^ %s ; log-vraisemblance %.17g ; écart entre passes %.3g\n", m,
                paste(names(a$theta), sprintf("%.17g", a$theta), collapse = ", "), a$log_vraisemblance,
                a$ecart_passes))
    a$age <- t$age
    res <- rbind(res, lignes(m, "ajustement", a))
    controle_passes(paste("ajustement", m), a)
  }
  if (length(echecs))
    stop(paste("ajustement en échec, aucun relevé écrit :", paste(echecs, collapse = " ; ")), call. = FALSE)

  entete <- c(paste("# R :", R.version.string),
              paste("# MortalityLaws :", as.character(utils::packageVersion("MortalityLaws"))),
              paste("# date :", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
              # En-tête en ASCII (lisible sous toute locale, comme les relevés voisins).
              paste("# jeu lu : tests/contre_verification/jeu_positionnement.csv, md5",
                    unname(tools::md5sum(JEU_PV))),
              sprintf("# x recu par les lois sur mesure (premier appel) : de %.17g a %.17g", x_recu[1L], x_recu[2L]),
              sprintf("# tolerances du controle prealable : valeurs ajustees %g (relative), parametres %g (absolue)",
                      TOLERANCE_HX, TOLERANCE_THETA),
              paste("#", utils::capture.output(utils::sessionInfo())))
  con <- file(sortie, open = "w", encoding = "UTF-8")
  on.exit(close(con))
  writeLines(entete, con)
  utils::write.csv(res, con, row.names = FALSE, quote = TRUE)
  cat(sprintf("%d valeur(s) écrite(s) dans %s\n", nrow(res), sortie))
})
