# -----------------------------------------------------------------------------
#  tests/mesures/constat_refus_evitables_positionnement.R : constat de mesure
#  hors CI des refus évitables du socle d'ajustement des méthodes brass et
#  glm_reference de l'étape `positionnement` (issue #597, points 1 et 2 ;
#  spécification d'actuary-approfondi de B66, P8 et P9, scripts c1.R, c2.R et
#  d4.R du commentaire 7841846629 de la PR #596 ; décision du mainteneur du
#  18/12/2026, M1091 ; critères amendés de #597, H9).
#
#  Hors des batteries : aucun seuil, verifier() ne contrôle que l'exécution.
#  Statut : constat de mesure (corpus déterministe), non garantie générale.
#
#  1. Corpus C1 (générateur de c1.R, repris à l'identique) : 3 000 jeux
#     brass tirés sous set.seed(42) (Mersenne-Twister, Inversion,
#     Rejection) ; par jeu, n cellules (3, 5, 10, 30 ou 60), logit q~
#     uniforme sur [-10 ; 0] (trié), E^c = 10^U(0, 7), q vrai selon un de
#     quatre types (Brass aléatoire extrême, non monotone, relation
#     inversée, bruit multiplicatif), borné à [1e-12 ; 1 - 1e-12], D ~
#     Poisson(E^c (-ln(1 - q))), deux cellules à D > 0 à valeurs distinctes
#     de logit q~ garanties. Chaque jeu est ajusté par
#     tablexp:::ajuster_poisson_lien() (lien brass, départ (0, 1)). Sortie :
#     nombre d'échecs de l'algorithme de Fisher (motif_fisher), nombre levés
#     par le second passage de Newton-Raphson sur l'information observée
#     (algorithme newton_observee), par motif ; pour chaque jeu levé,
#     -log-vraisemblance (sans la constante ln D!) comparée au meilleur
#     minimum de stats::optim(method = "BFGS", reltol 1e-15) depuis quatre
#     départs ; pour chaque jeu encore refusé, motifs et minimum BFGS ;
#     jeux où l'algorithme de Fisher converge avec une cellule neutralisée
#     (P8 : levés dès le premier passage).
#     Mesure de la spécification (sur 28c29a7, prototype c2_100_30.R) : 41
#     échecs (27 demi_pas, 14 plafond), 40 levés. Issues propres à l'hôte :
#     l'échec de l'algorithme de Fisher et le refus de certains jeux (234,
#     2381) changent sous une perturbation de l'exposition de 1 ou 2 ulp
#     (audit léger de (1c)) ; le décompte est un constat de mesure de
#     l'hôte, non un invariant.
#  2. Jeu n4 (d4.R) : deux cellules à D = 0 où le poids de Fisher s'annule
#     en double (eta < -709), sous brass et sous glm_reference ; optimum
#     confirmé par BFGS.
#
#  Usage (depuis la racine du dépôt) :
#      Rscript tests/mesures/constat_refus_evitables_positionnement.R
#  Durée mesurée (18/12/2026, conteneur de la session, R 4.3.3) : corpus
#  environ 3 s, 12 s au total avec l'installation.
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
cat(R.version.string, "\n")
installer_tablexp(RACINE)

ajuster <- tablexp:::ajuster_poisson_lien
LIENS <- tablexp:::LIENS_POSITIONNEMENT

# Corpus C1 (générateur de c1.R).
corpus_c1 <- function(N = 3000L) {
  set.seed(42, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  jeux <- vector("list", N)
  for (s in seq_len(N)) {
    n <- sample(c(3, 5, 10, 30, 60), 1)
    ty <- sample(1:4, 1)
    lq <- sort(runif(n, -10, 0))
    E <- 10^runif(n, 0, 7)
    qv <- switch(ty,
                 plogis(rnorm(1, 0, 3) + rnorm(1, 1, 2) * lq),
                 plogis(-8 + 4 * sin(lq * runif(1, 0.5, 3))),
                 rev(plogis(lq)),
                 plogis(lq) * runif(n, 0.01, 100))
    qv <- pmin(pmax(qv, 1e-12), 1 - 1e-12)
    D <- rpois(n, E * -log1p(-qv))
    if (sum(D > 0) < 2 || length(unique(lq[D > 0])) < 2) D[c(1, n)] <- D[c(1, n)] + 1
    jeux[[s]] <- list(type = ty, lq = lq, E = E, D = D)
  }
  jeux
}

# -log-vraisemblance de Poisson sans la constante ln D!.
nll <- function(b, X, E, D, lien) {
  m <- E * lien$inverse(drop(X %*% b))
  -sum(ifelse(D > 0, D * log(m), 0) - m)
}
meilleur_bfgs <- function(X, E, D, lien, departs) {
  best <- NULL
  for (st in departs) {
    o <- stats::optim(st, nll, X = X, E = E, D = D, lien = lien, method = "BFGS",
                      control = list(reltol = 1e-15, maxit = 1e4))
    if (is.null(best) || o$value < best$value) best <- o
  }
  best
}
DEPARTS <- list(c(0, 1), c(-5, 0.2), c(5, 3), c(0, -1))

verifier("corpus C1 : 3 000 jeux ajustés, échecs de Fisher, levés par le second passage, optimum confirmé par BFGS", {
  t0 <- proc.time()[["elapsed"]]
  NEUTRALISES <<- integer(0)
  jeux <- corpus_c1()
  lignes <- list()
  for (s in seq_along(jeux)) {
    j <- jeux[[s]]
    X <- cbind(1, j$lq)
    f <- ajuster(X, j$E, j$D, LIENS$brass, c(0, 1))
    if (is.null(f$motif_fisher)) {
      # Convergence de l'algorithme de Fisher : cellules neutralisées en
      # beta^ (D = 0, poids de Fisher nul ou non défini en double ; #597, P8).
      if (isTRUE(f$convergence)) {
        w <- j$E * LIENS$brass$derivee(f$eta)^2 / f$mu
        if (any((w == 0 | is.nan(w)) & j$D == 0)) NEUTRALISES <<- c(NEUTRALISES, s)
      }
      next
    }
    best <- meilleur_bfgs(X, j$E, j$D, LIENS$brass, DEPARTS)
    leve <- isTRUE(f$convergence)
    v <- if (leve) nll(f$coefficients, X, j$E, j$D, LIENS$brass) else NA_real_
    lignes[[length(lignes) + 1L]] <- data.frame(
      jeu = s, type = j$type, cellules = length(j$D), somme_D = sum(j$D), motif_fisher = f$motif_fisher,
      leve = leve, algorithme = if (leve) f$algorithme else NA_character_,
      motif = if (leve) NA_character_ else f$motif, iterations = f$iterations, demi_pas = f$demi_pas,
      nll_socle = v, nll_bfgs = best$value,
      optimum_confirme = leve && v <= best$value + 1e-10 * abs(best$value),
      stringsAsFactors = FALSE)
  }
  S <- do.call(rbind, lignes)
  cat(sprintf("\nCorpus C1 : %d jeux ; échecs de l'algorithme de Fisher : %d (%s)\n", length(jeux), nrow(S),
              paste(sprintf("%s %d", names(table(S$motif_fisher)), as.integer(table(S$motif_fisher))),
                    collapse = ", ")))
  cat(sprintf("Levés par le second passage (newton_observee) : %d sur %d ; optimum confirmé par BFGS : %d\n",
              sum(S$leve), nrow(S), sum(S$optimum_confirme)))
  print(table(motif_fisher = S$motif_fisher, leve = S$leve))
  cat("\nJeux encore refusés :\n")
  print(S[!S$leve, c("jeu", "type", "cellules", "somme_D", "motif_fisher", "motif", "iterations", "demi_pas",
                     "nll_bfgs")], row.names = FALSE)
  cat("\nJeux levés dont l'optimum n'est pas confirmé par BFGS :\n")
  print(S[S$leve & !S$optimum_confirme, c("jeu", "motif_fisher", "nll_socle", "nll_bfgs")], row.names = FALSE)
  cat("\nDétail des jeux levés (écart relatif au minimum BFGS ; négatif : socle meilleur) :\n")
  L_ <- S[S$leve, ]
  print(data.frame(jeu = L_$jeu, motif_fisher = L_$motif_fisher, iterations = L_$iterations, demi_pas = L_$demi_pas,
                   ecart = signif((L_$nll_socle - L_$nll_bfgs) / abs(L_$nll_bfgs), 3)), row.names = FALSE)
  cat(sprintf(paste("\nJeux où l'algorithme de Fisher converge avec au moins une cellule neutralisée en beta^",
                    "(D = 0, poids nul ou non défini en double ; P8) : %d (%s)\n"),
              length(NEUTRALISES), paste(NEUTRALISES, collapse = ", ")))
  cat(sprintf("\nDurée du corpus : %.1f s\n", proc.time()[["elapsed"]] - t0))
  TRUE
})

verifier("jeu n4 : cellules à D = 0 à poids nul en double, brass et glm_reference, optimum confirmé par BFGS", {
  E <- rep(1e4, 5)
  D <- c(0, 0, 1, 30, 900)
  for (cas in list(list(nom = "brass", X = cbind(1, c(-12, -11.8, -1, -0.95, -0.9)), lien = LIENS$brass),
                   list(nom = "glm_reference", X = cbind(1, c(-30, -29, -2, -1.9, -1.8)),
                        lien = LIENS$glm_reference))) {
    f <- ajuster(cas$X, E, D, cas$lien, c(0, 1))
    if (!isTRUE(f$convergence)) {
      cat(sprintf("n4 %s : non-convergence, motif %s\n", cas$nom, f$motif))
      next
    }
    o <- stats::optim(f$coefficients + c(0.3, 0.3), nll, X = cas$X, E = E, D = D, lien = cas$lien,
                      method = "BFGS", control = list(reltol = 1e-16, maxit = 1e5))
    cat(sprintf(paste("n4 %s : convergence (%s, %d itérations, %d demi-pas), coefficients %s, eta min %.6g ;",
                      "BFGS %s, -l socle %.15g, BFGS %.15g\n"),
                cas$nom, f$algorithme, f$iterations, f$demi_pas, paste(format(f$coefficients, digits = 10), collapse = " "),
                min(f$eta), paste(format(o$par, digits = 10), collapse = " "),
                nll(f$coefficients, cas$X, E, D, cas$lien), o$value))
  }
  TRUE
})

bilan()
