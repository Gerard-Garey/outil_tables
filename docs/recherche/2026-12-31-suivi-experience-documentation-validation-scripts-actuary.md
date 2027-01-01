# Validation de la documentation du suivi d'expérience : scripts de l'avis (B78, étape (6))

> *Rédigé par l'agent actuary-approfondi (IA).*

31/12/2026. Scripts de `2026-12-31-suivi-experience-documentation-validation-actuary.md`. Hors du moteur et hors CI. Ils s'exécutent depuis la racine du dépôt, `tablexp` étant installé (`R_LIBS` au besoin), et n'écrivent aucun fichier.

| Bloc | Objet | Avis |
|---|---|---|
| `wilcoxon.R` | niveau réel de Wilcoxon ; lit le bloc `surv.R` de `2026-12-31-suivi-experience-khi2-niveau-reel-scripts-actuary.md` | § 3 |
| `sans_exposition_moteur.R` | jours de décès qui donnent `evenement_sans_exposition` ; lit l'en-tête de `tests/unitaires/test_suivi.R` | § 4 |
| `sans_exposition_part.R` | part de ces décès | § 4 |
| `calculs.R` | calculs par formule, sans tirage | § 2, points 4, 7, 12 et 13 |

## `wilcoxon.R`

```r
# Niveau de la p de Monte-Carlo de Wilcoxon sous une table juste, par la fonction du moteur, statistiques_validation().
# Depuis la racine du dépôt, tablexp installé : Rscript wilcoxon.R (4 minutes environ).
suppressWarnings(library(tablexp)); ns <- asNamespace("tablexp")
# Simulateur : bloc surv.R de l'avis sur le X2, repris tel quel.
src <- readLines("docs/recherche/2026-12-31-suivi-experience-khi2-niveau-reel-scripts-actuary.md", encoding = "UTF-8")
i <- which(src == "## `surv.R`"); d <- which(src == "```r"); d <- d[d > i][1]; e <- which(src == "```"); e <- e[e > d][1]
eval(parse(text = src[(d + 1):(e - 1)], encoding = "UTF-8"))
f <- function(D, E, s, age, j) { k <- E > 0; q <- -expm1(-muT[age + 1])
  z <- suppressWarnings(ns$statistiques_validation(D[k], E[k], q[k], muT[age + 1][k], (E * muT[age + 1])[k], rep("retenue", sum(k)),
    s[k], age[k], .95, "independante", 199, 71320000L + j, etat_de = "tete", methode_positionnement = NULL))$statistiques
  z$valeur[z$grandeur == "p_monte_carlo" & z$statistique %in% c("khi2_pearson", "wilcoxon")] }
g <- expand.grid(age = 40:125, k = 1:4)   # k : année x segment
for (pf in c("B", "A")) {                 # B : rentiers ; A : ordinaire
  P <- debuts(pf, 3e6, 71300011); set.seed(71300012); r <- NULL
  for (b in 1:3) {
    L <- un_lot(P, 1000, if (pf == "B") 1700L else 4500L, muT, if (pf == "B") 1e-12 else RACHAT)
    a <- sum(L$E * as.vector(muT[41:126])) / 1000
    r <- rbind(r, t(vapply(1:1000, function(j) { E <- as.vector(L$E[, , j]); T <- rpois(length(E), E * muT[g$age + 1])
      c(f(as.vector(L$O[, , j]), E, g$k, g$age, j), f(rowSums(L$O[, , j]), rowSums(L$E[, , j]), rep(1L, 86), 40:125, j)[2],
        f(T, E, g$k, g$age, j)[2]) }, numeric(4)))) }
  cat(pf, "attendus", a, "(dernier lot)\n"); m <- colMeans(r <= .05); names(m) <- c("X2 fin", "W fin", "W cumul", "W fin temoin")
  print(round(100 * m, 1)); print(round(100 * sqrt(m * (1 - m) / nrow(r)), 2)) }
```

## `sans_exposition_moteur.R`

```r
# Jours de décès qui donnent evenement_sans_exposition sous une recette en lignes, par suivre_experience().
# Depuis la racine du dépôt, tablexp installé. Deux têtes ; « a », née le 15/06/1950, est seule à son âge. Suivi du 01/01/2020 au 31/12/2023.
suppressWarnings({ library(tablexp)
src <- readLines("tests/unitaires/test_suivi.R", encoding = "UTF-8"); i <- grep("^# --- A\\. ", src)   # entrées communes du test
verifier <- function(...) invisible(NULL); eval(parse(text = src[seq_len(i - 1L)], encoding = "UTF-8"))
f <- function(cas, entree, deces, par_annee) {
  j <- data.frame(id_contrat = c("a", "b"), id_tete = c("a", "b"), sexe = c("H", "H"), date_naissance = D_(c("1950-06-15", "1955-03-01")),
                  date_entree = D_(c(entree, "2019-01-01")), date_sortie = D_(c(deces, NA)), cause_sortie = c("deces", "en_cours"))
  x <- suivre_experience(j, ROLES_L, plan_suivi(par_annee = par_annee), tables_reference = list(tv = T_HF))$suivi$resultat$cellules
  x <- x[x$evenements > 0, ]; cat(sprintf("%-28s %s par_annee %-5s -> %s\n", cas, deces, par_annee, paste(x$etat, collapse = " "))) }
for (an in c(FALSE, TRUE)) { f("anniversaire", "2019-01-01", "2021-06-15", an); f("veille d'anniversaire", "2019-01-01", "2021-06-14", an)
  f("jour de l'entree", "2021-08-01", "2021-08-01", an); f("1er janvier", "2010-01-01", "2021-01-01", an)
  f("premier jour de la periode", "2010-01-01", "2020-01-01", an); f("deuxieme jour de la periode", "2010-01-01", "2020-01-02", an) } })
```

## `sans_exposition_part.R`

```r
# Part des décès classés evenement_sans_exposition, rentiers de 60 ans et plus, au jour, années de 365 jours, suivi de 3 ans,
# cellules âge x segment (2), avec ou sans année. Calcul hors du moteur.
set.seed(71330001); mu <- function(x) 2e-4 + 2.5e-5 * 1.1^x * (1.1 - 1) / log(1.1); cH <- c(0, cumsum(mu(0:129)))
for (n in c(50, 200, 1000)) { NB <- round(2e6 / n); N <- n * NB; pf <- rep(1:NB, each = n)
  u <- sample(60:105, 8 * N, TRUE); u <- u[runif(8 * N) < exp(-(cH[u + 1] - cH[61]))]; while (length(u) < N) u <- c(u, u)
  x0 <- u[1:N]; dj <- sample(0:364, N, TRUE); s <- sample(0:1, N, TRUE)          # âge, jours depuis l'anniversaire, segment
  v <- rexp(N); a0 <- x0 + dj / 365; h0 <- cH[x0 + 1] + (a0 - x0) * mu(x0); i <- findInterval(h0 + v, cH)
  dd <- floor(((i - 1) + (h0 + v - cH[i]) / mu(i - 1) - a0) * 365 + runif(N) * 0); mort <- dd < 1095; fin <- pmin(dd, 1095)
  cle <- function(ag, y, A) pf * 1e6 + s * 5e5 + ag * 10 + (if (A) y else 0)
  for (A in c(FALSE, TRUE)) { oc <- numeric(0)                                   # cellules exposées
    for (y in 0:2) for (h in 0:1) { an <- y * 365 + (365 - dj) %% 365
      deb <- if (h == 0) rep(y * 365, N) else an; fi <- if (h == 0) an else rep((y + 1) * 365, N)
      q <- pmin(fin, fi) - deb > 0; oc <- unique(c(oc, cle(x0 + (dj + deb) %/% 365, y, A)[q])) }
    cd <- cle(x0 + (dj + dd) %/% 365, dd %/% 365, A)[mort]
    cat(n, "tetes, par annee", A, ": deces/portef.", round(sum(mort) / NB, 1), ", part sans exposition %", signif(100 * mean(!(cd %in% oc)), 3),
        ", decompte", sum(!(cd %in% oc)), "sur", sum(mort), "\n") } }
```

## `calculs.R`

```r
# Calculs par formule, sans tirage : tables et phrases de sec:suivi-rapports, sec:suivi-khi2-niveau et sec:suivi-constats.
bornes <- function(a) { O <- qpois(1e-12, a):qpois(1 - 1e-12, a); list(O = O, lo = qgamma(.025, O), hi = qgamma(.975, O + 1)) }
exacte <- function(a1) { b <- bornes(a1); sum(dpois(b$O, a1) * (b$lo > a1 | b$hi < a1)) }
estimee <- function(a0, a1) { O0 <- qpois(1e-12, a0):qpois(1 - 1e-12, a0); b <- bornes(a1); p <- dpois(b$O, a1)
  sum(dpois(O0, a0) * vapply(O0 * a1 / a0, function(a) sum(p * (b$lo > a | b$hi < a)), 0)) }
cat("table exacte, table estimee, en % (a0, a1)\n")
for (x in list(c(5000, 1000), c(1000, 200), c(1000, 600), c(1000, 1000), c(180, 153))) cat(x, ":", round(100 * c(exacte(x[2]), estimee(x[1], x[2])), 1), "\n")
b <- bornes(90); cat("segment B, 75 attendus, facteur 1,2, intervalle excluant 1, % :", round(100 * sum(dpois(b$O, 90) * (b$lo > 75 | b$hi < 75)), 1), "\n")
z <- 3 * c((6.36 - 5.97) / .71, (7.22 - 6.75) / .75, (11.31 - 11.70) / .96, (7.45 - 7.65) / .80, (6.21 - 5.49) / .68)
cat("dispersion des cinq ecarts du X2, p % :", 100 * pchisq(sum(z^2), 5, lower.tail = FALSE), "; sans chevauchement", 100 * pchisq(sum(z[-5]^2), 4, lower.tail = FALSE), "\n")
cat("terme moyen du X2, une tete, au jour, force 0,1 0,3 0,6 :", vapply(c(.1, .3, .6), function(m) { k <- 1:364; a <- k * m / 365
  sum((exp(-a) - exp(-a - m / 365)) * (1 - a)^2 / a) + exp(-m) * m }, 0), "\n")
```
