# -----------------------------------------------------------------------------
#  tests/mesures/robustesse_recoupement_positionnement.R : constat de mesure
#  hors CI de la robustesse du recoupement externe de la convergence au
#  point rendu du socle de Poisson sous le lien de Brass (juger_recoupement()
#  et fins_externes() de tests/unitaires/test_positionnement_brass.R, bloc G ;
#  issue #608, constat C1 de l'audit léger de la seconde reprise de #600 ;
#  spécification (0'') de B68, partie (gamma), commentaire 7887586605 de la
#  PR #611 ; décision du mainteneur M1133, commentaire 7887602145).
#
#  Hors des batteries : aucun seuil, verifier() ne contrôle que l'exécution.
#  Statut : constat de mesure (jeux et permutations déterministes, sur
#  l'hôte), non garantie générale ; la norme J est l'approximation du second
#  ordre de la distance à l'optimum, non une borne exacte.
#
#  Les fonctions mesurées ne sont pas recopiées : le script lit les
#  définitions de premier niveau du fichier de test (nll_lien, corpus_c1,
#  score_J, lambda2_J, fins_externes, juger_recoupement, LIEN, ajuster, C1) et
#  les évalue ; une définition absente arrête le script.
#
#  Mesures, par jeu de C1 (corpus de tests/unitaires/test_positionnement_
#  brass.R, graine 42) parmi 467, 649, 2084 et 2273 (les quatre dont la
#  convergence était rendue avec lambda^2_J au-dessus du seuil avant #600) :
#  1. point rendu nominal : lambda^2_J(point rendu), (fin - b0)' J(b0)
#     (fin - b0) (norme J), lambda^2_J(fin), gain 2 (-l(b0) + l(fin)) (branche
#     `optimum` retirée, restituée pour information) et écart relatif
#     maximal à b0 de la boîte par coefficient (branche `socle` retirée),
#     tous en unités de seuil_decrement() de la déviance rendue ; fin = fin
#     polie de plus petit -l des quatre départs externes ; les fins de BFGS
#     seules (30 pas de Newton retirés) : 2 (-l(brute) + l(b0)) / seuil ;
#     coin anti-corrélé b0 + (0,99 ; -0,99) sqrt(seuil (J^-1)_ii) : sa norme
#     J, son lambda^2_J et sa position dans la boîte ;
#  2. robustesse à l'arrondi : 40 tirages par jeu où chaque exposition E_i
#     est décalée de k ulp, k uniforme sur {-2, ..., 2}, ulp(x) = 2^(floor
#     (log2 |x|) - 52) ; graine GRAINE_JEUX + jeu, sous sous_graine() ; pour
#     chaque grandeur du point 1, le maximum (et l'intervalle du gain) sur
#     les 40 tirages, le nombre de tirages convergés, le nombre de verdicts
#     TRUE de juger_recoupement() (le juge du test) ;
#  3. jeu 437 de C1 (somme D = 42 290 238), 20 permutations des lignes
#     tirées par sample.int(n) sous la graine GRAINE_PERMUTATIONS_437 (celle
#     du test) : mêmes grandeurs, et (b_perm - b0)' J(b0) (b_perm - b0) /
#     seuil, J et seuil à l'ordre naturel (borne de second ordre 4 du test,
#     M1133).
#
#  Graines : 42 (corpus C1, graine de garde, règle A5 de
#  tests/controles/graines.R) ; jeu s des tirages d'ulp sous GRAINE_JEUX + s,
#  s parmi 467, 649, 2084, 2273 ; permutations du jeu 437 sous
#  GRAINE_PERMUTATIONS_437, celle de tests/unitaires/test_positionnement_
#  brass.R (600437 : mêmes permutations que le test, réemploi voulu, A1 de
#  tests/controles/graines_admises.csv ; plage 608000 à 610273 déclarée pour
#  les tirages d'ulp) ; tirages sous sous_graine() (Mersenne-Twister,
#  Inversion, Rejection).
#
#  Usage (depuis la racine du dépôt, locale UTF-8 recommandée) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/robustesse_recoupement_positionnement.R
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
installer_tablexp(RACINE)
local(for (e in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8",
                      keep.source = FALSE)) eval(e, globalenv()))

GRAINE_JEUX <- 608000L
# Graine du test : réemploi voulu des mêmes permutations (A1 de tests/controles/graines_admises.csv).
GRAINE_PERMUTATIONS_437 <- 600437L
JEUX <- c(467L, 649L, 2084L, 2273L)
TIRAGES <- 40L
PERMUTATIONS <- 20L

# --- plateforme, arbre et graines consignés ---------------------------------------------

plateforme <- identifiant_plateforme(RACINE)
cat(R.version.string, "\n")
cat("La_version() :", La_version(), "\n")
cat("La_library() :", La_library(), "\n")
cat("extSoftVersion()[\"BLAS\"] :", unname(extSoftVersion()["BLAS"]), "\n")
cat("Plateforme (lignes contrôlées) :\n"); cat(paste0("  ", plateforme$controle), sep = "\n")
cat("Écarts à la plateforme de référence :", if (length(plateforme$defauts)) paste(plateforme$defauts, collapse = " ; ") else "aucun", "\n")
cat("Graines : tirages d'ulp", GRAINE_JEUX, "+ jeu ; permutations du jeu 437", GRAINE_PERMUTATIONS_437, "\n")
cat("Loi de perturbation : E_i + k ulp(E_i), k uniforme sur {-2, ..., 2} (sample(-2:2, replace = TRUE)), ulp(x) = 2^(floor(log2|x|) - 52) ;",
    TIRAGES, "tirages par jeu\n")
cat("Générateur : sous_graine() (Mersenne-Twister, Inversion, Rejection) ; permutations : sample.int(n) répété,", PERMUTATIONS, "\n")
sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = globalenv())
etat <- etat_arbre(RACINE)
if (etat$consigne) {
  cat(sprintf("Arbre : %s ; fichiers modifiés ou non suivis (git status --porcelain) : %d\n", etat$tete, length(etat$modifies)))
  if (length(etat$modifies)) cat(paste0("  ", etat$modifies, collapse = "\n"), "\n")
} else {
  cat(sprintf("Arbre : %s ; état de l'arbre non consigné\n", etat$motif))
}
cat(sprintf("Empreintes MD5 : script %s ; fichier de test %s ; version de tablexp : %s\n",
            unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "robustesse_recoupement_positionnement.R"))),
            unname(tools::md5sum(file.path(RACINE, "tests", "unitaires", "test_positionnement_brass.R"))),
            as.character(utils::packageVersion("tablexp"))))
verifier("T0 état de l'arbre consigné (racine du dépôt, git rev-parse HEAD et git status --porcelain réussis ; M760, M770)",
         etat$consigne)
if (!etat$consigne) bilan()
cat("\n")

# --- définitions du fichier de test --------------------------------------------------------

DEFINITIONS <- c("tous", "LIEN", "ajuster", "nll_lien", "corpus_c1", "C1", "score_J", "lambda2_J",
                 "fins_externes", "juger_recoupement")
local({
  lu <- character(0)
  for (e in parse(file.path(RACINE, "tests", "unitaires", "test_positionnement_brass.R"), encoding = "UTF-8", keep.source = FALSE))
    if (is.call(e) && identical(e[[1L]], as.name("<-")) && is.name(e[[2L]]) && as.character(e[[2L]]) %in% DEFINITIONS) {
      eval(e, globalenv())
      lu <- c(lu, as.character(e[[2L]]))
    }
  manquantes <- setdiff(DEFINITIONS, lu)
  if (length(manquantes)) stop("définition(s) absente(s) du fichier de test : ", paste(manquantes, collapse = ", "), call. = FALSE)
})

seuil_de <- function(dev, D) tablexp:::seuil_decrement(tablexp:::EPSILON_DEVIANCE_POSITIONNEMENT, dev, sum(D))
ulp <- function(x) 2^(floor(log2(abs(x))) - 52)

# Grandeurs d'un ajustement convergé `f` : fins externes (30 pas, et 0 pas
# pour les fins de BFGS seules), en unités de seuil.
grandeurs <- function(f, X, E, D) {
  if (!isTRUE(f$convergence)) return(c(conv = 0, refus = NA_real_))
  b0 <- f$coefficients
  s <- seuil_de(f$deviance, D)
  J0 <- score_J(b0, X, E, D)$J
  fins <- fins_externes(X, E, D)
  brutes <- fins_externes(X, E, D, 0L)
  if (is.character(fins) || is.character(brutes)) return(c(conv = 1, refus = 1))
  p <- length(b0)
  fin <- fins[which.min(fins[, p + 1L]), seq_len(p)]
  d <- fin - b0
  V <- solve(J0)
  g <- score_J(fin, X, E, D)
  ecart_fins <- max(apply(fins[, seq_len(p), drop = FALSE], 2L, function(c) (max(c) - min(c)) / abs(mean(c))))
  c(conv = 1, refus = 0,
    verdict = as.numeric(isTRUE(juger_recoupement(f, X, E, D, fins))),
    lambda2_b0 = lambda2_J(f, X, E, D)[["lambda2"]] / s,
    normeJ = sum(d * drop(J0 %*% d)) / s,
    lambda2_fin = sum(g$U * solve(g$J, g$U)) / s,
    gain = 2 * (nll_lien(b0, X, E, D, LIEN) - nll_lien(fin, X, E, D, LIEN)) / s,
    boite = max(abs(fin / b0 - 1) / (sqrt(s * diag(V)) / abs(b0))),
    ecart_fins = ecart_fins,
    brute_meilleure = 2 * (min(brutes[, p + 1L]) - nll_lien(b0, X, E, D, LIEN)) / s,
    rho = V[1L, 2L] / sqrt(V[1L, 1L] * V[2L, 2L]))
}
resume <- function(nom, m) {
  c_ <- m[, "conv"] == 1
  m <- m[c_ & m[, "refus"] %in% 0, , drop = FALSE]
  cat(sprintf("%-18s convergés %d/%d | verdicts TRUE %d | lambda2_b0 max %.3g | normeJ max %.3g | lambda2_fin max %.3g | gain [%.3g ; %.3g] | boite max %.3g | ecart_fins max %.2g | fins de BFGS seules, meilleur départ, max %.4g | rho %.5f\n",
              nom, nrow(m), length(c_), sum(m[, "verdict"]), max(m[, "lambda2_b0"]), max(m[, "normeJ"]),
              max(m[, "lambda2_fin"]), min(m[, "gain"]), max(m[, "gain"]), max(m[, "boite"]), max(m[, "ecart_fins"]),
              max(m[, "brute_meilleure"]), m[1L, "rho"]))
}
empiler <- function(l) {
  n <- unique(unlist(lapply(l, names)))
  do.call(rbind, lapply(l, function(x) { y <- x[n]; names(y) <- n; y }))
}

# --- 1. point rendu nominal et coin anti-corrélé ------------------------------------------

verifier("1. point rendu nominal des jeux 467, 649, 2084 et 2273 : grandeurs en unités de seuil, coin anti-corrélé", {
  for (s_ in JEUX) {
    j <- C1[[s_]]
    X <- cbind(1, j$lq)
    f <- ajuster(X, j$E, j$D, LIEN, c(0, 1))
    g <- grandeurs(f, X, j$E, j$D)
    b0 <- f$coefficients
    s <- seuil_de(f$deviance, j$D)
    J0 <- score_J(b0, X, j$E, j$D)$J
    cn <- b0 + c(0.99, -0.99) * sqrt(s * diag(solve(J0)))
    dc <- cn - b0
    gc <- score_J(cn, X, j$E, j$D)
    cat(sprintf("jeu %d (n %d, somme D %.4g, seuil %.3g, rho %.5f, algorithme %s)\n", s_, length(j$D), sum(j$D), s, g[["rho"]], f$algorithme))
    cat(sprintf("   fin   : lambda2_b0 %.3g | normeJ %.3g | lambda2_fin %.3g | gain %.3g | boite %.3g | fins de BFGS seules : %.4g | verdict %s\n",
                g[["lambda2_b0"]], g[["normeJ"]], g[["lambda2_fin"]], g[["gain"]], g[["boite"]], g[["brute_meilleure"]],
                if (g[["verdict"]] == 1) "TRUE" else "non TRUE"))
    cat(sprintf("   coin  : normeJ %.4g | lambda2_fin %.4g | boite %.3g\n",
                sum(dc * drop(J0 %*% dc)) / s, sum(gc$U * solve(gc$J, gc$U)) / s, max(abs(dc / b0) / (sqrt(s * diag(solve(J0))) / abs(b0)))))
  }
  TRUE
})

# --- 2. robustesse à l'arrondi (40 tirages d'ulp par jeu) -----------------------------------

verifier("2. 40 tirages par jeu, E_i decale de k ulp, k dans {-2, ..., 2}", {
  for (s_ in JEUX) {
    j <- C1[[s_]]
    X <- cbind(1, j$lq)
    E_tires <- tablexp:::sous_graine(GRAINE_JEUX + s_, lapply(seq_len(TIRAGES), function(t)
      j$E + sample(-2:2, length(j$E), replace = TRUE) * ulp(j$E)))
    m <- empiler(lapply(E_tires, function(E) grandeurs(ajuster(X, E, j$D, LIEN, c(0, 1)), X, E, j$D)))
    resume(sprintf("jeu %d, %d tirages", s_, TIRAGES), m)
    cat(sprintf("   tirages à gain > 1 : %d ; normeJ > 1 : %d ; lambda2_b0 > 1 : %d ; max |normeJ - lambda2_b0| %.3g\n",
                sum(m[, "gain"] > 1), sum(m[, "normeJ"] > 1), sum(m[, "lambda2_b0"] > 1),
                max(abs(m[, "normeJ"] - m[, "lambda2_b0"]))))
  }
  TRUE
})

# --- 3. jeu 437 sous 20 permutations ---------------------------------------------------------

verifier("3. jeu 437 de C1, 20 permutations des lignes : grandeurs et norme J de l'ecart a l'ordre naturel", {
  j <- C1[[437L]]
  n <- length(j$D)
  X <- cbind(1, j$lq)
  f0 <- ajuster(X, j$E, j$D, LIEN, c(0, 1))
  s0 <- seuil_de(f0$deviance, j$D)
  J0 <- score_J(f0$coefficients, X, j$E, j$D)$J
  ordres <- tablexp:::sous_graine(GRAINE_PERMUTATIONS_437, lapply(seq_len(PERMUTATIONS), function(i) sample.int(n)))
  m <- empiler(lapply(ordres, function(o) {
    f <- ajuster(X[o, ], j$E[o], j$D[o], LIEN, c(0, 1))
    d <- f$coefficients - f0$coefficients
    c(grandeurs(f, X[o, ], j$E[o], j$D[o]), perm_norme_J = sum(d * drop(J0 %*% d)) / s0)
  }))
  resume(sprintf("jeu 437, %d permutations", PERMUTATIONS), m)
  cat(sprintf("   (b_perm - b0)' J(b0) (b_perm - b0) / seuil : max %.3g (borne de second ordre du test : 4)\n", max(m[, "perm_norme_J"])))
  TRUE
})

bilan()
