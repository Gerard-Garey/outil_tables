# -----------------------------------------------------------------------------
#  tests/mesures/constat_couverture_ponderation.R : constat de simulation hors
#  CI de la couverture des deux intervalles du taux de Poisson pondéré par les
#  montants, Fay-Feuer et log-normal asymptotique (issue #627, critère 7 ;
#  étape (4) de B72 ; spécification d'actuary-approfondi du 24/12/2026,
#  docs/recherche/2026-12-24-taux-pondere-avis-3a.md, § 5)
#
#  Les intervalles viennent toujours de taux_poisson_pondere() : c'est le code
#  du moteur qui est mesuré. Niveau 95 % (99 % pour un cas de la partie E).
#
#  Montants, aux quantiles u = (i - 0,5) / n : egaux = 1 ; ln1 et ln2 =
#  log-normaux, sigma = 1 et 2 ; pareto = (1 - u)^(-1/1,2) ; un_pct = 100 si
#  i > 0,99 n, sinon 1. w_M est le maximum du portefeuille.
#
#  Parties :
#   E  : sommation, sans aléa (approximation numérique : somme tronquée, masse
#        omise imprimée). Montants égaux, D ~ Poisson(lambda) ; contre-exemple
#        à deux montants (0,01 et 1, w_M = 1).
#   A  : Poisson à exposition fixe (E^w = 1), taux indépendant du montant ;
#        N ~ Poisson(lambda), puis N montants tirés avec remise parmi 20 000
#        têtes ; cible lambda x moyenne(w) ; R = 40 000.
#   A' : même plan, intensité proportionnelle à w^g, g = -0,3 et +0,3 (montants
#        tirés avec les probabilités w^g / somme(w^g)) ; R = 20 000 ;
#        descriptive.
#   B  : modèle de survie, durée d'observation fixée c_i (1 si i est impair,
#        sinon partie fractionnaire de i (racine(5) - 1) / 2), T_i ~ Exp(mu_i),
#        mu_i = mu w_i^g somme(c) / somme(c w^g) ; cible, par réplication :
#        moyenne des intensités pondérée par les montants exposés ;
#        R = 10 000 ; descriptive.
#
#  Conventions : un intervalle log-normal non défini (D = 0) compte comme non
#  couvrant, leur nombre est imprimé (colonne D0) ; erreur de Monte-Carlo
#  (EMC) = 100 racine(c (1 - c) / R), en points ; largeurs : médiane de la
#  largeur divisée par la cible (log-normal : jeux où il est défini).
#
#  Règle d'arrêt (FIXÉE AVANT TOUT PASSAGE, spécification, § 5) :
#   - partie E : un écart de plus de 0,01 point (1e-4 pour la probabilité de
#     non-couverture supérieure) à la valeur attendue arrête le script ;
#   - partie A, seule partie simulée qui y soit soumise : arrêt si
#     |c - c_ref| > 3 racine(c_ref (100 - c_ref) (1/R + 1/R_ref)), en points ;
#     18 comparaisons, probabilité d'au moins un dépassement fortuit d'au plus
#     4,9 % environ. c_ref : § 10 de
#     docs/recherche/2026-12-23-ponderation-montants-complements.md, moyenne
#     des deux graines quand il y en a deux.
#   R est fixé d'avance, sans arrêt anticipé. En cas de dépassement, le tableau
#   entier est imprimé et revient à actuary ; le script ne se relance pas sous
#   une autre graine.
#   - parties A' et B : aucun arrêt.
#
#  Statut : constat de simulation (parties A, A' et B) ; jamais « couverture
#  garantie ». Une couverture de Fay-Feuer sous le niveau, en A' ou en B, est à
#  signaler sans être une erreur de code. L'EMC, due à R, se distingue de
#  l'erreur d'estimation de chaque jeu (nombre d'événements).
#
#  Graines (plage [22511000 ; 22511999], déclarée dans
#  tests/controles/graines_admises.csv) : scénario k sous GRAINE_BASE + k, par
#  sous_graine() ; k = 1 à 9 (A), 10 à 57 (A'), 58 à 83 (B). Essai court :
#  GRAINE_BASE + 500 + k. Aucune autre source d'aléa.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_couverture_ponderation.R [essai]
#  essai : R divisé par 100, autres graines, règle d'arrêt de la partie A non
#  appliquée ; vérifie que le script s'exécute, ne mesure rien. Passage
#  consigné dans la PR de la branche.
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
cat(R.version.string, "\n")
if (!isTRUE(l10n_info()[["UTF-8"]])) {
  verifier("locale UTF-8 requise (l10n_info()[[\"UTF-8\"]])", FALSE)
  bilan()
}
installer_tablexp(RACINE)
sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = globalenv())

# --- paramètres (spécification, § 5) -------------------------------------------
ARGS <- commandArgs(trailingOnly = TRUE)
ESSAI <- identical(ARGS, "essai")
if (length(ARGS) && !ESSAI) stop("argument admis : essai")
GRAINE_BASE <- 22511000L
DECALAGE <- if (ESSAI) 500L else 0L
DIVISEUR <- if (ESSAI) 100L else 1L
R_A <- 40000L %/% DIVISEUR
R_APRIME <- 20000L %/% DIVISEUR
R_B <- 10000L %/% DIVISEUR
N_TETES <- 20000L
NIVEAU <- 0.95
BLOC <- 2e6   # tirages par bloc
taux_pondere <- tablexp:::taux_poisson_pondere

montants <- function(n) {
  i <- seq_len(n); u <- (i - 0.5) / n
  list(egaux = rep(1, n), ln1 = stats::qlnorm(u, 0, 1), ln2 = stats::qlnorm(u, 0, 2),
       pareto = (1 - u)^(-1 / 1.2), un_pct = ifelse(i > 0.99 * n, 100, 1))
}
blocs <- function(R, tirages) split(seq_len(R), ceiling(seq_len(R) * tirages / BLOC))

# --- T0 : consignation ---------------------------------------------------------
proc <- if (file.exists("/proc/cpuinfo")) sub("^.*:\\s*", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]) else NA
etat <- etat_arbre(RACINE)
cat("\n=== T0 : consignation ===\n")
cat(sprintf("Plateforme : %s ; %s ; processeur %s ; BLAS %s ; LAPACK %s ; calcul séquentiel\n",
            R.version.string, R.version$platform, proc, extSoftVersion()[["BLAS"]], La_library()))
if (etat$consigne) {
  cat(sprintf("Arbre : %s ; fichiers modifiés ou non suivis (git status --porcelain) : %d\n", etat$tete, length(etat$modifies)))
} else {
  cat(sprintf("Arbre : %s ; état de l'arbre non consigné\n", etat$motif))
}
cat(sprintf("Empreintes MD5 : script %s ; R/brut.R %s ; tablexp %s\n",
            unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "constat_couverture_ponderation.R"))),
            unname(tools::md5sum(file.path(RACINE, "R", "brut.R"))), as.character(utils::packageVersion("tablexp"))))
cat(sprintf("Paramètres : R = %d (A), %d (A'), %d (B) ; niveau %.2f ; graines %d + k%s\n",
            R_A, R_APRIME, R_B, NIVEAU, GRAINE_BASE + DECALAGE, if (ESSAI) " ; ESSAI COURT, aucune mesure à retenir" else ""))
t_debut <- proc.time()[["elapsed"]]

# --- partie E : sommation, sans aléa --------------------------------------------
cat("\n=== E : sommation, sans aléa (couvertures en %) ===\n")
# Couverture de la cible mu, E^w = 1, par sommation des probabilités p des
# issues ; sup : probabilité que la borne supérieure de Fay-Feuer soit sous mu.
sommer <- function(D, y, v, wM, mu, p, niveau) {
  n <- length(D)
  r <- taux_pondere(as.integer(D), y, rep(1, n), v, rep(wM, n), niveau)
  k <- !is.na(r$borne_inf_asymptotique)
  c(ff = 100 * sum(p[r$borne_inf_fay_feuer <= mu & mu <= r$borne_sup_fay_feuer]),
    log = 100 * sum(p[k & r$borne_inf_asymptotique <= mu & mu <= r$borne_sup_asymptotique]),
    sup = sum(p[r$borne_sup_fay_feuer < mu]), omise = 1 - sum(p))
}
REF_E1 <- data.frame(lambda = c(3, 10, 30, 100, 300, 1000),
                     ff = c(98.810, 97.539, 95.602, 95.468, 95.041, 95.192),
                     log = c(91.670, 96.262, 94.582, 94.912, 94.700, 94.823))
E1 <- t(vapply(REF_E1$lambda, function(l) {
  D <- 0:(l + 20 * ceiling(sqrt(l)) + 40)
  sommer(D, D, D, 1, l, stats::dpois(D, l), NIVEAU)
}, numeric(4L)))
cat("Montants égaux, D ~ Poisson(lambda)\n")
for (i in seq_len(nrow(REF_E1)))
  cat(sprintf("  lambda %4d : Fay-Feuer %.3f (attendu %.3f) ; log-normal %.3f (attendu %.3f) ; masse omise %.1e\n",
              as.integer(REF_E1$lambda[i]), E1[i, "ff"], REF_E1$ff[i], E1[i, "log"], REF_E1$log[i], E1[i, "omise"]))
deux_montants <- function(r, petits, grands, niveau) {
  g <- expand.grid(a = stats::qpois(1e-12, petits):stats::qpois(1 - 1e-12, petits), b = 0:stats::qpois(1 - 1e-13, grands))
  sommer(g$a + g$b, r * g$a + g$b, r^2 * g$a + g$b, 1, r * petits + grands,
         stats::dpois(g$a, petits) * stats::dpois(g$b, grands), niveau)
}
E2 <- rbind(deux_montants(0.01, 300, 3.45, 0.95), deux_montants(0.01, 300, 4.35, 0.99))
cat("Deux montants, 0,01 et 1, w_M = 1\n")
cat(sprintf("  moyennes 300 et 3,45, niveau 95 %% : Fay-Feuer %.3f (attendu 96,140) ; non-couverture supérieure %.5f (attendu 0,02893) ; masse omise %.1e\n",
            E2[1L, "ff"], E2[1L, "sup"], E2[1L, "omise"]))
cat(sprintf("  moyennes 300 et 4,35, niveau 99 %% : Fay-Feuer %.3f (attendu 98,601) ; masse omise %.1e\n", E2[2L, "ff"], E2[2L, "omise"]))
OK_E <- c(verifier("partie E, montants égaux : douze couvertures à 0,01 point des valeurs attendues",
                   proche(c(E1[, "ff"], E1[, "log"]), c(REF_E1$ff, REF_E1$log), rel = 0, abs = 0.01)),
          verifier("partie E, deux montants : couvertures 96,140 et 98,601 à 0,01 point, non-couverture supérieure 0,02893 à 1e-4",
                   { a <- proche(E2[, "ff"], c(96.140, 98.601), rel = 0, abs = 0.01)
                     if (isTRUE(a)) proche(E2[1L, "sup"], 0.02893, rel = 0, abs = 1e-4) else a }))
if (!all(OK_E)) {
  cat("ARRÊT : la partie E s'écarte des valeurs attendues ; à rapporter à actuary.\n")
  bilan()
}

# --- mesures communes aux parties simulées ---------------------------------------
emc <- function(c, R) sqrt(c * (100 - c) / R)
mesurer <- function(D, y, E, v, wM, cible) {
  r <- taux_pondere(as.integer(D), y, E, v, rep(wM, length(D)), NIVEAU)
  k <- !is.na(r$borne_inf_asymptotique)
  c(ff = 100 * mean(r$borne_inf_fay_feuer <= cible & cible <= r$borne_sup_fay_feuer),
    log = 100 * mean(k & r$borne_inf_asymptotique <= cible & cible <= r$borne_sup_asymptotique), D0 = sum(!k),
    l_ff = stats::median((r$borne_sup_fay_feuer - r$borne_inf_fay_feuer) / cible),
    l_log = stats::median(((r$borne_sup_asymptotique - r$borne_inf_asymptotique) / cible)[k]))
}
# Poisson à exposition fixe, E^w = 1 ; intensité proportionnelle à w^g.
poisson_fixe <- function(w, lambda, g, R, graine) tablexp:::sous_graine(graine, {
  p <- w^g / sum(w^g); cible <- lambda * sum(p * w)
  D <- integer(R); y <- v <- numeric(R)
  for (b in blocs(R, lambda)) {
    N <- stats::rpois(length(b), lambda)
    s <- w[sample.int(length(w), sum(N), replace = TRUE, prob = if (g == 0) NULL else p)]
    k <- which(N > 0L)
    z <- rowsum(cbind(s, s^2), rep.int(seq_along(b), N))
    D[b] <- N; y[b[k]] <- z[, 1L]; v[b[k]] <- z[, 2L]
  }
  c(mesurer(D, y, rep(1, R), v, max(w), cible), conc = max(w)^2 / (lambda * sum(p * w^2)))
})
imprimer <- function(d) { o <- options(width = 250); print(d, row.names = FALSE); options(o) }
f2 <- function(x) sprintf("%.2f", x)
f3 <- function(x) sprintf("%.3f", x)

# --- partie A : exposition fixe, taux indépendant du montant ------------------------
cat("\n=== A : Poisson à exposition fixe, taux indépendant du montant ===\n")
W <- montants(N_TETES)
REF_A <- data.frame(
  montants = c("egaux", "ln1", "ln1", "ln1", "ln2", "ln2", "pareto", "pareto", "un_pct"),
  lambda = c(100, 10, 100, 1000, 100, 1000, 100, 1000, 30),
  ff = c(95.468, 99.26, 98.76, 98.10, 99.76, 99.62, 99.91, 99.925, 99.665),
  log = c(94.912, 89.77, 93.82, 94.90, 80.795, 88.50, 64.88, 70.84, 22.755),
  R_ref = c(Inf, 80000, 80000, 40000, 80000, 80000, 80000, 80000, 80000), stringsAsFactors = FALSE)
A <- t(vapply(seq_len(nrow(REF_A)), function(k)
  poisson_fixe(W[[REF_A$montants[k]]], REF_A$lambda[k], 0, R_A, GRAINE_BASE + DECALAGE + k), numeric(6L)))
seuil <- function(ref) 3 * sqrt(ref * (100 - ref) * (1 / R_A + 1 / REF_A$R_ref))
TA <- rbind(data.frame(REF_A[c("montants", "lambda")], intervalle = "Fay-Feuer", c = A[, "ff"], ref = REF_A$ff),
            data.frame(REF_A[c("montants", "lambda")], intervalle = "log-normal", c = A[, "log"], ref = REF_A$log))
TA$seuil <- seuil(TA$ref); TA$ecart <- TA$c - TA$ref; TA$depasse <- abs(TA$ecart) > TA$seuil
imprimer(data.frame(montants = TA$montants, lambda = TA$lambda, intervalle = TA$intervalle, couverture = f3(TA$c),
                    EMC = f3(emc(TA$c, R_A)), reference = f3(TA$ref), ecart = sprintf("%+.3f", TA$ecart), seuil = f3(TA$seuil),
                    ecart_en_EMC_diff = sprintf("%+.2f", 3 * TA$ecart / TA$seuil), depasse = ifelse(TA$depasse, "OUI", "non")))
imprimer(data.frame(montants = REF_A$montants, lambda = REF_A$lambda, D0 = A[, "D0"], largeur_ff = f2(A[, "l_ff"]),
                    largeur_log = f2(A[, "l_log"]), w_M2_sur_Var = f3(A[, "conc"])))
if (ESSAI) {
  cat("Essai court : règle d'arrêt non appliquée.\n")
} else if (!verifier(sprintf("partie A : aucune des %d couvertures ne dépasse le seuil de 3 erreurs de Monte-Carlo de la différence", nrow(TA)),
                     if (any(TA$depasse)) sprintf("%d dépassement(s)", sum(TA$depasse)) else TRUE)) {
  cat("ARRÊT (règle fixée d'avance) : tableau à rapporter à actuary, sans relancer sous une autre graine.\n")
  bilan()
}

# --- partie A' : taux lié au montant, descriptive -------------------------------------
cat("\n=== A' : Poisson à exposition fixe, intensité proportionnelle à w^g (descriptif) ===\n")
GA <- expand.grid(lambda = c(3, 10, 30, 100, 300, 1000), montants = c("ln1", "ln2", "pareto", "un_pct"), g = c(-0.3, 0.3),
                  stringsAsFactors = FALSE)
AP <- t(vapply(seq_len(nrow(GA)), function(k)
  poisson_fixe(W[[GA$montants[k]]], GA$lambda[k], GA$g[k], R_APRIME, GRAINE_BASE + DECALAGE + nrow(REF_A) + k), numeric(6L)))
imprimer(data.frame(g = sprintf("%+.1f", GA$g), montants = GA$montants, lambda = GA$lambda, ff = f2(AP[, "ff"]),
                    EMC_ff = f2(emc(AP[, "ff"], R_APRIME)), log = f2(AP[, "log"]), EMC_log = f2(emc(AP[, "log"], R_APRIME)),
                    D0 = AP[, "D0"], largeur_ff = f2(AP[, "l_ff"]), largeur_log = f2(AP[, "l_log"]), w_M2_sur_Var = f3(AP[, "conc"])))
cat("Minimum sur la grille, par g (pas d'EMC simple ; valeurs antérieures à titre indicatif) :\n")
ANTERIEURES <- c("-0.3" = "98,2 et 48,5", "0.3" = "95,8 à 96,0 et 3,2")
for (g in unique(GA$g)) {
  k <- which(GA$g == g); i <- k[which.min(AP[k, "ff"])]; j <- k[which.min(AP[k, "log"])]
  cat(sprintf("  g = %+.1f : Fay-Feuer %.2f (%s, lambda %g) ; log-normal %.2f (%s, lambda %g) ; antérieures : %s\n", g,
              AP[i, "ff"], GA$montants[i], GA$lambda[i], AP[j, "log"], GA$montants[j], GA$lambda[j], ANTERIEURES[[as.character(g)]]))
}

# --- partie B : modèle de survie, descriptive -------------------------------------------
cat("\n=== B : modèle de survie, durée d'observation fixée (descriptif) ===\n")
survie <- function(w, mu, g, R, graine) tablexp:::sous_graine(graine, {
  n <- length(w); i <- seq_len(n)
  duree <- ifelse(i %% 2L == 1L, 1, (i * (sqrt(5) - 1) / 2) %% 1)
  m <- mu * w^g * sum(duree) / sum(duree * w^g)
  z <- do.call(rbind, lapply(blocs(R, n), function(b) {
    t <- matrix(stats::rexp(n * length(b)), n) / m
    d <- t < duree; e <- pmin(t, duree)
    cbind(D = colSums(d), y = colSums(w * d), E = colSums(w * e), v = colSums(w^2 * d), cible = colSums(w * m * e) / colSums(w * e))
  }))
  ecart <- z[, "y"] / z[, "E"] - z[, "cible"]; cible <- mean(z[, "cible"])
  c(mesurer(z[, "D"], z[, "y"], z[, "E"], z[, "v"], max(w), z[, "cible"]), D = mean(z[, "D"]), biais = 100 * mean(ecart) / cible,
    emc_biais = 100 * stats::sd(ecart) / sqrt(R) / cible,
    variances = mean(z[, "v"]) / stats::var(z[, "y"] - z[, "cible"] * z[, "E"]), conc = max(w)^2 / mean(z[, "v"]))
})
GB <- do.call(rbind, lapply(list(c(5000, 0.02), c(500, 0.30)), function(x)
  data.frame(n = x[1L], mu = x[2L], montants = c("egaux", rep(c("ln1", "ln2", "pareto", "un_pct"), each = 3L)),
             g = c(0, rep(c(-0.3, 0, 0.3), 4L)), stringsAsFactors = FALSE)))
B <- t(vapply(seq_len(nrow(GB)), function(k)
  survie(montants(GB$n[k])[[GB$montants[k]]], GB$mu[k], GB$g[k], R_B, GRAINE_BASE + DECALAGE + nrow(REF_A) + nrow(GA) + k), numeric(10L)))
imprimer(data.frame(n = GB$n, mu = f2(GB$mu), montants = GB$montants, g = sprintf("%+.1f", GB$g), D_moyen = f2(B[, "D"]),
                    ff = f2(B[, "ff"]), EMC_ff = f2(emc(B[, "ff"], R_B)), log = f2(B[, "log"]), EMC_log = f2(emc(B[, "log"], R_B)),
                    D0 = B[, "D0"], largeur_ff = f2(B[, "l_ff"]), largeur_log = f2(B[, "l_log"]),
                    biais_pct = sprintf("%+.2f", B[, "biais"]), EMC_biais = f2(B[, "emc_biais"]),
                    var_est_sur_emp = f3(B[, "variances"]), w_M2_sur_Var = f3(B[, "conc"])))

sous <- c(sprintf("A' g = %+.1f %s lambda %g : %.2f", GA$g, GA$montants, GA$lambda, AP[, "ff"])[AP[, "ff"] < 100 * NIVEAU],
          sprintf("B n = %g %s g = %+.1f : %.2f", GB$n, GB$montants, GB$g, B[, "ff"])[B[, "ff"] < 100 * NIVEAU])
cat(sprintf("\nCouvertures simulées de Fay-Feuer sous %g %% en A' et B : %s\n", 100 * NIVEAU,
            if (length(sous)) paste(sous, collapse = " ; ") else "aucune"))
cat("Statut : constat de simulation ; erreur de Monte-Carlo due à R, distincte de l'erreur d'estimation de chaque jeu. Aucune couverture n'est garantie.\n")
cat(sprintf("Durée : %.1f s\n", proc.time()[["elapsed"]] - t_debut))
bilan()
