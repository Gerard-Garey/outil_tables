# -----------------------------------------------------------------------------
#  tests/mesures/outils_portefeuilles_survie.R : aides communes aux constats de
#  simulation de l'étape (S) de B79, constat_niveau_attendus_faibles.R (#667) et
#  constat_ajustement_signes_suites.R (#650). Le simulateur est écrit sans le moteur ;
#  aucun test n'est fait ici.
#
#  Modèle de survie (docs/recherche/2027-01-01-tests-attendus-faibles-
#  specification-actuary.md, § 1) : têtes simulées une à une, en temps continu,
#  suivies deux ans, force constante par année d'âge ; l'hypothèse « la mortalité est
#  celle de la table » est donc exacte. Deux portefeuilles :
#    ordinaire : entrées uniformes sur treize ans, de 40 à 80 ans ; rachat de 5 % par
#                an ; le suivi porte sur les deux dernières années ;
#    rentiers  : population stationnaire de 60 ans et plus, sans rachat, toute présente
#                au début du suivi.
#  Une tête qui n'est plus là au début du suivi est retirée puis remplacée : `tetes` est
#  le nombre de têtes observées. Avant le suivi, la mortalité est celle de la table.
# -----------------------------------------------------------------------------

AGES_SURVIE <- 40:125
# Force de la table, âges 0 à 125 : moyenne sur l'année d'âge de 2e-4 + 2,5e-5 x 1,1^x.
FORCE_TABLE <- 2e-4 + 2.5e-5 * 1.1^(0:125) * 0.1 / log(1.1)
RACHAT <- -log(0.95)

# Force cumulée de 0 à un âge exact, et son inverse ; cumul : valeurs aux âges entiers.
cumuler <- function(force) c(0, cumsum(force))
force_cumulee <- function(age, cumul) {
  i <- pmin(floor(age), 125)
  cumul[i + 1] + (age - i) * (cumul[i + 2] - cumul[i + 1])
}
age_au_cumul <- function(v, cumul) {
  i <- pmin(findInterval(v, cumul), 126)
  i - 1 + (v - cumul[i]) / (cumul[i + 1] - cumul[i])
}

# Âge exact et instant (0 à 2 ans) du début d'observation de n têtes : tirages par
# rejet, recommencés jusqu'à n têtes présentes au début de leur observation.
tirer_debuts <- function(portefeuille, n) {
  cumul <- cumuler(FORCE_TABLE)
  age <- instant <- numeric(0)
  while (length(age) < n) {
    m <- 3 * (n - length(age)) + 100
    if (portefeuille == "ordinaire") {
      entree <- stats::runif(m, 0, 13)
      a <- stats::runif(m, 40, 80)
      debut <- pmax(entree, 11)
      duree <- pmin(age_au_cumul(force_cumulee(a, cumul) + stats::rexp(m), cumul) - a, stats::rexp(m, RACHAT))
      k <- entree + duree > debut
      a <- a + debut - entree
      t <- debut - 11
    } else {
      a <- stats::runif(m, 60, 120)
      k <- stats::runif(m) < exp(force_cumulee(60, cumul) - force_cumulee(a, cumul))
      t <- numeric(m)
    }
    age <- c(age, a[k])
    instant <- c(instant, t[k])
  }
  list(age = age[seq_len(n)], instant = instant[seq_len(n)])
}

# `jeux` portefeuilles de `tetes` têtes. poids : parts des segments ; multiplicateur :
# force vraie / force de la table, matrice 126 âges x segments. Rend deux tableaux
# [âge, année, segment, jeu] : deces et exposition (années d'âge).
simuler_portefeuilles <- function(portefeuille, jeux, tetes, poids = 1, multiplicateur = matrix(1, 126L, length(poids))) {
  S <- length(poids)
  n <- jeux * tetes
  d <- tirer_debuts(portefeuille, n)
  s <- if (S > 1L) sample.int(S, n, TRUE, poids) else rep(1L, n)
  deces <- numeric(n)
  for (g in seq_len(S)) {
    q <- which(s == g)
    cumul <- cumuler(FORCE_TABLE * multiplicateur[, g])
    deces[q] <- age_au_cumul(force_cumulee(d$age[q], cumul) + stats::rexp(length(q)), cumul) - d$age[q]
  }
  censure <- 2 - d$instant
  if (portefeuille == "ordinaire") censure <- pmin(censure, stats::rexp(n, RACHAT))
  fin <- pmin(deces, censure)
  N <- length(AGES_SURVIE)
  K <- N * 2L * S
  base <- K * (rep(seq_len(jeux), each = tetes) - 1) + 2 * N * (s - 1) + 1
  E <- numeric(K * jeux)
  for (annee in 0:1) {
    de <- pmax(0, annee - d$instant)
    a <- pmin(fin, annee + 1 - d$instant)
    x <- floor(d$age + de)
    for (h in 0:1) {
      duree <- pmin(d$age + a, x + h + 1) - pmax(d$age + de, x + h)
      q <- which(duree > 0)
      z <- rowsum(duree[q], base[q] + N * annee + x[q] + h - AGES_SURVIE[1L], reorder = FALSE)
      i <- as.numeric(rownames(z))
      E[i] <- E[i] + z
    }
  }
  q <- which(deces <= censure)
  O <- tabulate(base[q] + N * pmin(floor(d$instant[q] + fin[q]), 1) + floor(d$age[q] + fin[q]) - AGES_SURVIE[1L], K * jeux)
  forme <- c(N, 2L, S, jeux)
  list(deces = array(as.numeric(O), forme), exposition = array(E, forme))
}

# Lots 1 à `lots`, un fichier CSV par lot dans `dossier`, écrit d'un coup : une
# exécution interrompue se reprend par la même commande, au premier lot manquant, sans
# changer un tirage, chaque lot ayant sa graine (calcul(l), data.frame). Un fichier
# d'une autre origine (`identite`, puis le rang du lot) ou incomplet (`jeux` lignes de
# données, saut de ligne final compris) arrête le script.
executer_lots <- function(lots, jeux, calcul, dossier, prefixe, identite, cadence = 10L) {
  debut <- proc.time()[["elapsed"]]
  faits <- 0L
  sorties <- lapply(seq_len(lots), function(l) {
    fichier <- file.path(dossier, sprintf("%s_lot_%03d.csv", prefixe, l))
    tete <- sprintf("%s ; lot %d", identite, l)
    if (file.exists(fichier)) {
      if (!identical(readLines(fichier, n = 1L, encoding = "UTF-8"), tete))
        stop("lot d'une autre origine (script, code, mode, cas ou rang) : ", fichier)
      # Lot entier : une ligne par jeu après l'identité et l'en-tête.
      if (!identical(utils::tail(readBin(fichier, "raw", file.size(fichier)), 1L), as.raw(10L)) ||
          length(readLines(fichier, encoding = "UTF-8")) != jeux + 2)
        stop("lot incomplet (", jeux, " jeux attendus, saut de ligne final compris) : ", fichier)
      return(utils::read.csv(fichier, comment.char = "#"))
    }
    d <- calcul(l)
    provisoire <- paste0(fichier, ".tmp")
    con <- file(provisoire, open = "wb")
    writeLines(enc2utf8(tete), con, sep = "\n", useBytes = TRUE)
    ecrit <- d
    ecrit[] <- lapply(d, function(x) if (is.double(x)) sprintf("%.17g", x) else x)
    utils::write.csv(ecrit, con, row.names = FALSE, quote = FALSE, eol = "\n")
    close(con)
    if (!file.rename(provisoire, fichier)) stop("écriture du lot impossible : ", fichier)
    faits <<- faits + 1L
    if (l %% cadence == 0L || l == lots) {
      ecoule <- proc.time()[["elapsed"]] - debut
      cat(sprintf("lot %d sur %d ; %.1f s écoulées ; reste environ %.0f min\n", l, lots, ecoule,
                  ecoule / faits * (lots - l) / 60))
      flush(stdout())
    }
    utils::read.csv(fichier, comment.char = "#")
  })
  do.call(rbind, sorties)
}
