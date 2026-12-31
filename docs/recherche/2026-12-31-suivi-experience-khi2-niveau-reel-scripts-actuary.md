# Niveau réel du X² sur des portefeuilles individuels : scripts de l'avis (#662)

> *Scripts de l'agent actuary-approfondi (IA), 31 décembre 2026, versés par la session avec l'avis `2026-12-31-suivi-experience-khi2-niveau-reel-actuary.md`. Hors du moteur et hors CI ; chemins du bloc-notes de la session.*

## `surv.R`

```r
# Simulation indépendante du moteur : têtes en temps continu, force constante par âge, H0 exacte.
muT <- 2e-4 + 2.5e-5 * 1.1^(0:125) * (1.1 - 1) / log(1.1)      # force de la table, âge entier x
Hc <- c(0, cumsum(muT))
H <- function(a, h = Hc) { i <- pmin(floor(a), 125); h[i + 1] + (a - i) * (h[i + 2] - h[i + 1]) }
inv <- function(v, h) { i <- findInterval(v, h); i <- pmin(i, 126); (i - 1) + (v - h[i]) / (h[i + 1] - h[i]) }
RACHAT <- -log(.95)
# Débuts d'observation dans la fenêtre [0, 2) ans : âge a0, instant t0.
debuts <- function(pf, n, seed) { set.seed(seed)
  if (pf == "A") { # portefeuille de #662 : entrées sur 13 ans, 40 à 80 ans, fenêtre = 2 dernières années
    e <- runif(n, 0, 13); a <- runif(n, 40, 80); s <- pmax(e, 11); v <- H(a) + rexp(n); d <- inv(v, Hc) - a; w <- rexp(n, RACHAT)
    k <- e + pmin(d, w) > s; list(a0 = (a + s - e)[k], t0 = (s - 11)[k], part = mean(k))
  } else { # B : rentiers, population stationnaire de 60 ans et plus, tous présents au début
    x <- runif(3 * n, 60, 120); k <- runif(3 * n) < exp(-(H(x) - H(60))); list(a0 = x[k], t0 = rep(0, sum(k)), part = 1) } }
# m : force vraie ; rend tableaux O, E par (âge, année, segment, jeu)
AG <- 40:125; NA_ <- length(AG)
un_lot <- function(P, jeux, tetes, m = muT, rachat = RACHAT) {
  n <- jeux * tetes; i <- sample.int(length(P$a0), n, TRUE); a <- P$a0[i]; t0 <- P$t0[i]; hm <- c(0, cumsum(m))
  d <- inv(H(a, hm) + rexp(n), hm) - a; w <- rexp(n, rachat); f <- pmin(d, w, 2 - t0); mort <- d <= pmin(w, 2 - t0)
  j <- rep(seq_len(jeux) - 1L, each = tetes); s <- rep_len(0:1, n); K <- NA_ * 4L
  E <- numeric(K * jeux); O <- numeric(K * jeux); fin <- a + f; an <- t0 + f
  for (y in 0:1) { u <- pmax(a, a + y - t0); v <- pmin(fin, a + y + 1 - t0); x0 <- floor(u)
    for (h in 0:1) { lo <- pmax(u, x0 + h); hi <- pmin(v, x0 + h + 1); q <- which(hi > lo)
      c_ <- (x0[q] + h - 40) + NA_ * (y + 2 * s[q]) + K * j[q] + 1; z <- rowsum(hi[q] - lo[q], c_, reorder = FALSE); k <- as.numeric(rownames(z)); E[k] <- E[k] + z } }
  q <- which(mort); c_ <- pmin(floor(fin[q]), 125) - 40 + NA_ * (pmin(floor(an[q]), 1) + 2 * s[q]) + K * j[q] + 1
  O <- tabulate(c_, K * jeux); list(O = array(O, c(NA_, 4, jeux)), E = array(E, c(NA_, 4, jeux))) }
B <- 499
pm <- function(z) (1 + sum(z[-1] >= z[1] * (1 - 1e-12))) / (B + 1)
groupe <- function(A, s) { n <- length(A); g <- integer(n); k <- 1L; c_ <- 0; for (i in n:1) { g[i] <- k; c_ <- c_ + A[i]; if (c_ >= s) { k <- k + 1L; c_ <- 0 } }; if (c_ > 0 && c_ < s && k > 1L) g[g == k] <- k - 1L; g }
x2 <- function(m, A) colSums((m - A)^2 / A)
tests <- function(D, A) { n <- length(A); m <- cbind(D, matrix(rpois(n * B, A), n)); w <- cbind(rpois(n, A), m[, -1])
  g2 <- function(m) 2 * colSums(ifelse(m > 0, m * log(m / A), 0) - (m - A)); r1 <- groupe(A, 1); r5 <- groupe(A, 5); g <- A >= .5
  s <- m > A; np <- colSums(s); ru <- 1 + colSums(s[-1, ] != s[-n, ]); a <- (1 + sum(np[-1] >= np[1])) / (B + 1); b <- (1 + sum(np[-1] <= np[1])) / (B + 1)
  mu <- cbind(D, rmultinom(B, sum(D), A)); th <- A * sum(D) / sum(A)
  c(X2 = pm(x2(m, A)), X2_poisson = pm(x2(w, A)), G2 = pm(g2(m)), X2_max1 = pm(colSums((m - A)^2 / pmax(A, 1))), X2_grp1 = pm(x2(rowsum(m, r1), rowsum(A, r1)[, 1])),
    X2_grp5 = pm(x2(rowsum(m, r5), rowsum(A, r5)[, 1])), X2_A05 = pm(x2(m[g, ], A[g])), X2_position = pm(x2(mu, th)), signes = min(1, 2 * min(a, b)), suites = (1 + sum(ru[-1] <= ru[1])) / (B + 1)) }
```

## `passe.R`

```r
source("surv.R"); a <- commandArgs(TRUE); pf <- a[1]; tetes <- as.integer(a[2]); N <- as.integer(a[3]); seed <- as.integer(a[4]); alt <- a[5]; grille <- a[6]
P <- debuts(pf, 3e6, seed); r <- if (pf == "B") 1e-12 else RACHAT
x <- 0:125; m <- muT * switch(alt, H0 = 1, niveau = 1.1, pente = exp(.02 * (x - 65)), alterne = ifelse((x %/% 5) %% 2 == 0, 1.2, 1 / 1.2), queue = ifelse(x >= 88, 1.8, 1))
lot <- max(1L, min(200L, floor(1.2e6 / tetes))); R <- NULL; extra <- NULL
set.seed(seed + 1L)
while (NROW(R) < N) { z <- un_lot(P, lot, tetes, m, r)
  R <- rbind(R, t(vapply(seq_len(lot), function(j) { E <- z$E[, , j]; O <- z$O[, , j]
    if (grille == "cumul") { E <- rowSums(E); O <- rowSums(O) }; A <- as.vector(E * muT[41:126]); O <- as.vector(O); k <- which(A > 0); D <- O[k]; A <- A[k]
    t_ <- (D - A)^2 / A; i <- which.max(t_); c(tests(D, A), n = length(A), petites = sum(A < .5), x2 = sum(t_), amax = A[i], omax = D[i], O = sum(D), A = sum(A)) }, numeric(17)))) }
p <- R[, 1:10] <= .05; cat(sprintf("%s tetes=%d alt=%s grille=%s N=%d EMC(5%%)=%.2f | A=%.0f cellules=%.1f dont A<0,5=%.1f | X2-n=%.2f | O-A=%.3f+/-%.3f | rejets par cellule max A<.5 : %.0f%%\n", pf, tetes, alt, grille, nrow(R), 100 * sqrt(.0475 / nrow(R)), mean(R[, "A"]), mean(R[, "n"]), mean(R[, "petites"]), mean(R[, "x2"] - R[, "n"]), mean(R[, "O"] - R[, "A"]), sd(R[, "O"] - R[, "A"]) / sqrt(nrow(R)), 100 * mean(R[p[, 1], "amax"] < .5)))
print(round(100 * colMeans(p), 2)); cat("rejets X2 a 1 % :", 100 * mean(R[, 1] <= .01), "; a 10 % :", 100 * mean(R[, 1] <= .10), "\n\n")
```

## `tout.sh`

```bash
for x in "A 4500 20000 71010001" "A 15000 10000 71020001" "A 30000 6000 71030001" "B 1700 20000 71050001" "B 5800 10000 71060001" "B 11600 6000 71070001" "A 150000 2000 71040001" "B 58000 3000 71080001"; do set -- $x; Rscript passe.R $1 $2 $3 $4 H0 cumul; done > h0.txt 2>&1
for x in "A 4500 4000 71110001" "B 1700 4000 71120001"; do set -- $x; Rscript passe.R $1 $2 $3 $4 H0 fine; done > fine.txt 2>&1
i=0; for pf in "A 15000" "B 5800"; do for alt in niveau pente alterne queue; do i=$((i+1)); set -- $pf; Rscript passe.R $1 $2 2000 7120000$i $alt cumul; done; done > puiss.txt 2>&1
```

## `un.R`

```r
# Probabilité qu'un au moins des trois tests (X2, signes, suites) donne p <= 5 % ; et part de la cellule la plus haute.
source("surv.R"); for (z in list(c("A",4500),c("B",1700))) { P <- debuts(z[1], 3e6, 71200001 + (z[1]=="B")*10); set.seed(71200002 + (z[1]=="B")*10); L <- un_lot(P, 4000, as.integer(z[2]), muT, if (z[1]=="B") 1e-12 else RACHAT)
 r <- t(vapply(1:4000, function(j) { A <- rowSums(L$E[,,j]) * muT[41:126]; O <- rowSums(L$O[,,j]); k <- A > 0; p <- tests(O[k], A[k]); lo <- O > qpois(.975, A) | O < qpois(.025, A); c(p["X2"]<=.05, p["signes"]<=.05, p["suites"]<=.05, hors = sum(lo[k]), n = sum(k), O = sum(O), A = sum(A)) }, numeric(7)))
 g <- r[,6]; a <- r[,7]; cat(z, ": un au moins", 100*mean(rowSums(r[,1:3])>0), "% ; ages hors bornes, moyenne", mean(r[,4]), "pour", mean(r[,5]), "ages, plafond", .05*mean(r[,5]), "; intervalle global exclut 1 :", 100*mean(ppois(g,a)<=.025 | ppois(g-1,a,lower.tail=FALSE)<=.025), "%\n") }
```

## `moteur.R`

```r
# Même constat par la brique du moteur, statistiques_validation() (code installé de f8e0eb3), rentiers, 147 décès attendus.
.libPaths(c("/tmp/claude-0/s/222830057241/scratchpad/lib", .libPaths())); library(tablexp); ns <- asNamespace("tablexp"); source("surv.R")
P <- debuts("B", 3e6, 71300001); set.seed(71300002); L <- un_lot(P, 1000, 1700L, muT, 1e-12)
f <- function(D, E, s, age, j) { k <- E > 0; q <- -expm1(-muT[age + 1]); z <- ns$statistiques_validation(D[k], E[k], q[k], muT[age + 1][k], (E * muT[age + 1])[k], rep("retenue", sum(k)), s[k], age[k], .95, "independante", 199, 71310000L + j, etat_de = "tete", methode_positionnement = NULL)$statistiques
  z$valeur[z$grandeur == "p_monte_carlo" & z$statistique %in% c("khi2_pearson", "deviance")] }
g <- expand.grid(age = 40:125, k = 1:4)
r <- t(vapply(1:1000, function(j) c(f(rowSums(L$O[,,j]), rowSums(L$E[,,j]), rep(1L, 86), 40:125, j), f(as.vector(L$O[,,j]), as.vector(L$E[,,j]), g$k, g$age, j)), numeric(4)))
colnames(r) <- c("X2 cumul", "G2 cumul", "X2 age x annee x segment", "G2 age x annee x segment"); cat("rejets a 5 %, 1 000 jeux, B = 199\n"); print(round(100 * colMeans(r <= .05), 1))
```
