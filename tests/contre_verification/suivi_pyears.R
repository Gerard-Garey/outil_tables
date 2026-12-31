# -----------------------------------------------------------------------------
#  tests/contre_verification/suivi_pyears.R : valeurs de contre-vérification du
#  suivi d'expérience, décès attendus par survival::pyears() avec une table de
#  taux, bornes du rapport par stats::poisson.test() (issue #662 ; ADR 0029 ;
#  spécification d'actuary-approfondi du 30/12/2026, § 11 ; ADR 0002, point 4)
#
#  HORS CI ET HORS BATTERIE : exécuté à la main, sur un poste muni de `survival` ;
#  jamais sourcé par une batterie (bilan() compte en échec tout espace de noms hors
#  priorité base). N'emploie pas tablexp : il lit le jeu fixé
#  tests/contre_verification/jeu_suivi_pyears.csv, et découpe lui-même les séjours.
#
#  Table suivie : force mu(x, sexe) = f (2e-4 + 2,5e-5 x 1,1^x), f = 1 pour H et 0,6
#  pour F, constante sur l'année d'âge ; 0 à 120 ans. Suivi du 01/01/2019 au
#  31/12/2023 ; 2020 est la seule année bissextile.
#  Séjour : du plus tard de l'entrée et du 01/01/2019, compris, au plus tôt de la
#  sortie et du 01/01/2024, exclu ; un décès compte s'il est daté dans la période.
#
#  Deux conventions de durée d'année, colonne `convention` :
#    anniversaires  celle du moteur (dernier_anniversaire) : une année d'âge va d'un
#      anniversaire au suivant, 365 ou 366 jours, et vaut 1. Chaque séjour est coupé
#      aux anniversaires et au 1er janvier ; la table de taux a trois facteurs, sexe,
#      âge et longueur de l'année d'âge ; son taux par jour est mu / longueur. Un
#      anniversaire du 29 février tombe le 1er mars des années communes ;
#    jours_365.25   usage courant de pyears() : âge en jours depuis la naissance,
#      taux coupés à 365,25 x, taux par jour mu / 365,25. Séjour coupé au seul 1er
#      janvier, à l'âge en jours près. Ce n'est pas la convention du moteur : l'écart
#      est mesuré, non corrigé.
#  Les deux emploient la durée en jours (scale = 1). L'exposition est la somme des
#  jours / longueur sous la première, des jours / 365,25 sous la seconde.
#
#  Bornes : stats::poisson.test(O, A, conf.level = 0,95). Elles reposent sur qgamma(),
#  comme le moteur : elles recoupent la formule, non la fonction gamma.
#
#  Écrit, par convention et par ligne (global, année, sexe, année x sexe) : exposition,
#  observés, attendus, bornes, en %.17g. En-tête (lignes « # ») : versions de R et de
#  survival, date, sessionInfo(). Versionné par commit `tests:` ; toute régénération se
#  fait sur ordre du mainteneur, avec un tableau avant / après.
#
#  Usage (depuis la racine du dépôt) :
#      Rscript tests/contre_verification/suivi_pyears.R [fichier]
#  Sans argument : tests/contre_verification/valeurs_suivi_pyears.csv.
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  dossier <- if (length(f)) dirname(normalizePath(f[1L])) else file.path("tests", "contre_verification")
  args <- commandArgs(trailingOnly = TRUE)
  sortie <- if (length(args)) args[1L] else file.path(dossier, "valeurs_suivi_pyears.csv")
  suppressPackageStartupMessages(library(survival))
  jeu <- utils::read.csv(file.path(dossier, "jeu_suivi_pyears.csv"), comment.char = "#", stringsAsFactors = FALSE)
  for (k in c("date_naissance", "date_entree", "date_sortie")) jeu[[k]] <- as.Date(jeu[[k]])
  AGES <- 0:120
  SEXES <- c("H", "F")
  ANNEES <- 2019:2023
  mu <- outer(c(H = 1, F = 0.6), AGES, function(f, x) f * (2e-4 + 2.5e-5 * 1.1^x))
  debut <- as.Date("2019-01-01"); borne <- as.Date("2024-01-01")

  bissextile <- function(a) (a %% 4 == 0 & a %% 100 != 0) | a %% 400 == 0
  # Anniversaire de l'âge x, par écriture de la date civile.
  anniversaire <- function(n, x) {
    l <- as.POSIXlt(n)
    a <- l$year + 1900 + x
    m <- l$mon + 1; j <- l$mday
    if (m == 2 && j == 29 && !bissextile(a)) { m <- 3; j <- 1 }
    as.Date(sprintf("%04d-%02d-%02d", a, m, j))
  }

  # Morceaux de séjour, tête par tête : coupes au 1er janvier, et aux anniversaires.
  morceaux <- do.call(rbind, lapply(seq_len(nrow(jeu)), function(i) {
    a <- max(jeu$date_entree[i], debut); s <- min(jeu$date_sortie[i], borne, na.rm = TRUE)
    if (a > s || a >= borne) return(NULL)
    n <- jeu$date_naissance[i]
    deces <- jeu$cause_sortie[i] == "deces" && jeu$date_sortie[i] >= debut && jeu$date_sortie[i] < borne
    anniv <- do.call(c, lapply(AGES, function(x) anniversaire(n, x)))
    bornes <- c(anniv, as.Date(sprintf("%d-01-01", ANNEES)))
    coupes <- sort(unique(c(a, s, bornes[bornes > a & bornes < s])))
    # Le décès est porté par un morceau de durée nulle, à sa date : le jour d'un
    # anniversaire ou d'un 1er janvier, il appartient à la cellule que ce jour ouvre.
    # pyears() avertit de ces durées nulles ; seules les sommes sont lues, aucun taux.
    d <- c(coupes[-length(coupes)], if (deces) s)
    fin <- c(coupes[-1L], if (deces) s)
    x <- findInterval(as.numeric(d), as.numeric(anniv)) - 1L
    data.frame(tete = i, sexe = jeu$sexe[i], debut = d, jours = as.numeric(fin - d), evenement = rep(c(0, 1), c(length(coupes) - 1L, deces)),
               annee = as.integer(format(d, "%Y")), age = x, longueur = as.numeric(anniv[x + 2L] - anniv[x + 1L]),
               age_jours = as.numeric(d - n), stringsAsFactors = FALSE)
  }))
  stopifnot(all(morceaux$longueur %in% 365:366), all(morceaux$jours >= 0))
  morceaux$sexe <- factor(morceaux$sexe, SEXES)
  morceaux$annee <- factor(morceaux$annee, ANNEES)
  morceaux$x <- factor(morceaux$age, AGES)
  morceaux$l <- factor(morceaux$longueur, 365:366)

  # Table de taux « anniversaires » : sexe x âge x longueur, trois facteurs.
  tm <- array(c(mu / 365, mu / 366), c(2L, length(AGES), 2L), list(sexe = SEXES, x = as.character(AGES), l = c("365", "366")))
  attributes(tm) <- c(attributes(tm), list(type = c(1L, 1L, 1L), cutpoints = list(NULL, NULL, NULL)))
  class(tm) <- "ratetable"
  # Table de taux « jours_365.25 » : sexe, et âge continu en jours.
  tj <- array(mu / 365.25, c(2L, length(AGES)), list(sexe = SEXES, age_jours = as.character(AGES)))
  attributes(tj) <- c(attributes(tj), list(type = c(1L, 2L), cutpoints = list(NULL, 365.25 * AGES)))
  class(tj) <- "ratetable"
  stopifnot(is.ratetable(tm), is.ratetable(tj))

  p1 <- pyears(Surv(jours, evenement) ~ annee + sexe + l, data = morceaux, ratetable = tm, rmap = list(sexe = sexe, x = x, l = l),
               scale = 1, expect = "event")
  # Sous 365,25 jours, l'âge ne coupe pas le séjour : pyears() avance seul dans la
  # table. Un morceau par tête et par année.
  cle <- paste(morceaux$tete, morceaux$annee)
  e <- morceaux[!duplicated(cle), ]
  e$jours <- as.vector(rowsum(morceaux$jours, cle, reorder = FALSE))
  e$evenement <- as.vector(rowsum(morceaux$evenement, cle, reorder = FALSE))
  p2 <- pyears(Surv(jours, evenement) ~ annee + sexe, data = e, ratetable = tj, rmap = list(sexe = sexe, age_jours = age_jours),
               scale = 1, expect = "event")
  stopifnot(p1$offtable == 0, p2$offtable == 0)

  tableaux <- list(anniversaires = list(E = p1$pyears[, , 1L] / 365 + p1$pyears[, , 2L] / 366, O = p1$event[, , 1L] + p1$event[, , 2L],
                                        A = p1$expected[, , 1L] + p1$expected[, , 2L]),
                   jours_365.25 = list(E = p2$pyears / 365.25, O = p2$event, A = p2$expected))
  res <- do.call(rbind, lapply(names(tableaux), function(v) {
    t <- tableaux[[v]]
    d <- rbind(data.frame(regroupement = "global", annee = NA, sexe = NA, t(vapply(t, sum, 0))),
               data.frame(regroupement = "annee", annee = ANNEES, sexe = NA, vapply(t, rowSums, numeric(length(ANNEES)))),
               data.frame(regroupement = "sexe", annee = NA, sexe = SEXES, vapply(t, colSums, numeric(2L))),
               data.frame(regroupement = "annee_sexe", annee = rep(ANNEES, 2L), sexe = rep(SEXES, each = length(ANNEES)), vapply(t, as.vector, numeric(10L))))
    ic <- vapply(seq_len(nrow(d)), function(i) poisson.test(d$O[i], d$A[i], conf.level = 0.95)$conf.int[1:2], numeric(2L))
    data.frame(convention = v, d[1:3], exposition_centrale = d$E, observes = d$O, attendus = d$A, borne_inf = ic[1L, ], borne_sup = ic[2L, ])
  }))
  for (k in c("exposition_centrale", "attendus", "borne_inf", "borne_sup")) res[[k]] <- sprintf("%.17g", res[[k]])
  entete <- c(sprintf("# R : %s", R.version.string),
              sprintf("# survival : %s", as.character(utils::packageVersion("survival"))),
              sprintf("# date : %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
              "# jeu : tests/contre_verification/jeu_suivi_pyears.csv ; script : tests/contre_verification/suivi_pyears.R",
              "# sessionInfo() :",
              paste("#  ", utils::capture.output(print(utils::sessionInfo()))))
  con <- file(sortie, open = "wb")
  on.exit(close(con))
  writeLines(entete, con, sep = "\n")
  utils::write.csv(res, con, row.names = FALSE, quote = FALSE, eol = "\n")
  cat(sprintf("%d ligne(s) écrites dans %s\n", nrow(res), sortie))
})
