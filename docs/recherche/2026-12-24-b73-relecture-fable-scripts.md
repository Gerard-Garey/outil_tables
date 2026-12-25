# Scripts de la relecture de B73 (étape (0″))

> *Scripts de l'agent `actuary-approfondi` (IA, relecture M1208), 24 décembre 2026, versés tels quels par la session.* Ils ont produit les mesures de `docs/recherche/2026-12-24-b73-relecture-fable.md` (R 4.3.3, hors plateforme de référence), avec les chemins du conteneur d'origine.

## `f.R`

```r
# Relecture B73 : implémentation indépendante de la forme du § 1.3 (quotient de deux gamma).
# b = sous-groupe (1), r = reste (2). Rend part p = Lambda_b / Lambda_s bornée, puis rho = p / pi.
rap <- function(y1, v1, w1, A1, y2, v2, w2, A2, niveau = .95) {
  a <- 1 - niveau; z <- qnorm(1 - a/2); pi_ <- A1 / (A1 + A2); n <- length(y1)
  # part : G1/(G1+G2) avec G_i gamma(forme k_i, échelle s_i) ; quantile par inversion numérique de la loi de la part
  # (voie différente de celle de l'auteur : part = s1 B / (s1 B + s2 (1 - B)), B ~ Beta(k1, k2))
  qpart <- function(p, k1, s1, k2, s2, haut = FALSE) {
    b  <- qbeta(p, k1, k2, lower.tail = !haut)       # quantile de B
    cb <- qbeta(p, k2, k1, lower.tail = haut)        # quantile complémentaire, sans annulation
    s1 * b / (s1 * b + s2 * cb)
  }
  fi <- fs <- li <- ls <- rep(NA_real_, n)
  k1 <- y1 > 0; k2 <- y2 > 0
  fi[!k1] <- 0; fs[!k2] <- 1
  i <- k1
  fi[i] <- qpart(a/2, y1[i]^2 / v1[i], v1[i] / y1[i], (y2[i] + w2[i])^2 / (v2[i] + w2[i]^2), (v2[i] + w2[i]^2) / (y2[i] + w2[i]))
  i <- k2
  fs[i] <- qpart(a/2, (y1[i] + w1[i])^2 / (v1[i] + w1[i]^2), (v1[i] + w1[i]^2) / (y1[i] + w1[i]), y2[i]^2 / v2[i], v2[i] / y2[i], haut = TRUE)
  i <- k1 & k2
  s <- z * sqrt(v1 / y1^2 + v2 / y2^2); x <- y1 / y2
  li[i] <- (1 / (1 + exp(s) / x))[i]; ls[i] <- (1 / (1 + exp(-s) / x))[i]
  list(rapport = y1 / (y1 + y2) / pi_, fi = fi / pi_, fs = fs / pi_, li = li / pi_, ls = ls / pi_, pi = pi_)
}
```

## `jeu.R`

```r
.libPaths(c("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/lib", .libPaths())); library(tablexp)
source("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/s/f.R")
tp <- tablexp:::taux_poisson_pondere
JEU <- data.frame(contrat=paste0("K",1:8), tete=c("T1","T1","T2","T2","T3","T4","T5","T6"), sexe=c("H","H","H","H","F","F","H","F"),
  naissance=as.Date(rep("1970-01-01",8)),
  entree=as.Date(c("2021-01-01","2021-07-01","2021-01-01","2021-10-01","2021-01-01","2021-04-01","2022-01-01","2021-01-01")),
  sortie=as.Date(c("2022-07-01","2022-07-01","2021-10-01",NA,NA,"2021-09-01","2022-10-01","2022-04-01")),
  cause=c("deces","deces","rachat","en_cours","en_cours","deces","deces","rachat"), montant=c(100,50,200,80,10,40,1000,240), stringsAsFactors=FALSE)
REP <- JEU[c(1,2,2:8),]; rownames(REP) <- NULL
roles <- c(id_contrat="contrat", id_tete="tete", sexe="sexe", date_naissance="naissance", date_entree="entree", date_sortie="sortie", cause_sortie="cause", montant="montant")
plan <- function(seg) list(transition=list(depart="vivant",arrivee="deces"), periode=list(debut=as.Date("2021-01-01"),fin=as.Date("2022-12-31")), delai_declaration=0,
  definition_montant=list(nature="capital",date_mesure="constant",reassurance="brut"), segmentation=seg,
  validite_usage=list(date_certification=as.Date(character(0)),echeance_validite=as.Date(character(0)),usage_declare=character(0)),
  etapes=list(donnees=list(exclusions=character(0)), exposition=list(convention="plus_fine",par_annee=FALSE), brut=list(estimateurs="poisson",niveau=.95)))
cfg <- list(a=list(d=JEU, r=c("contrat","tete")), a2=list(d=JEU, r="tete"), b=list(d=REP, r="tete"), c=list(d=JEU, r="contrat"), c2=list(d=JEU, r=character(0)), d=list(d=REP, r=character(0)),
            refus1=list(d=REP, r=c("contrat","tete")), refus2=list(d=REP, r="contrat"))
f <- function(v) format(v, digits = 12)
for (n in names(cfg)) { cat("\n=====", n, "\n"); cf <- cfg[[n]]
  r <- roles[!(roles %in% setdiff(c("contrat","tete"), cf$r))]
  for (sg in list(character(0), "sexe")) {
    x <- tryCatch(withCallingHandlers(construire_table(cf$d, r, plan(sg)), warning=function(w) invokeRestart("muffleWarning")), error=function(e) e)
    if (inherits(x, "error")) { cat("REFUS :", class(x)[1], substr(conditionMessage(x),1,160), "\n"); break }
    e <- x$etapes$exposition$resultat$exposition
    cat("segmentation:", if (length(sg)) sg else "-", " avertissements:", paste(unique(x$avertissements$code), collapse=","), "\n")
    print(e[c(sg, "age","exposition_jours","evenements","exposition_jours_ponderee","exposition_centrale_ponderee","evenements_ponderes","somme_carres_montants","montant_maximal")], digits=12)
    mu <- c(.365, .73)[e$age - 50]; A <- e$exposition_centrale_ponderee * mu; An <- e$exposition_centrale * mu
    grp <- if (length(sg)) e$sexe else rep("HF", nrow(e))
    for (g in unique(grp)) { k <- grp == g; s <- e[k,]; a <- A[k]
      t <- tp(sum(s$evenements), sum(s$evenements_ponderes), sum(a), sum(s$somme_carres_montants), max(s$montant_maximal), .95)
      cat(g, ": Aw", f(sum(a)), "theta_w", f(t$taux), "FF", f(t$borne_inf_fay_feuer), f(t$borne_sup_fay_feuer), "LN", f(t$borne_inf_asymptotique), f(t$borne_sup_asymptotique),
          "conc", f(t$concentration_montant), "eff", f(t$deces_effectifs), "SMRn", f(sum(s$evenements)/sum(An[k])), "\n")
      for (b in 1:2) { o <- 3 - b
        ti <- tp(s$evenements[b], s$evenements_ponderes[b], a[b], s$somme_carres_montants[b], s$montant_maximal[b], .95)
        q <- rap(s$evenements_ponderes[b], s$somme_carres_montants[b], s$montant_maximal[b], a[b], s$evenements_ponderes[o], s$somme_carres_montants[o], s$montant_maximal[o], a[o])
        cat("  ", s$age[b], "indep:", f(ti$taux), f(ti$borne_inf_fay_feuer), f(ti$borne_sup_fay_feuer), f(ti$borne_inf_asymptotique), f(ti$borne_sup_asymptotique),
            "| posit: pi", f(q$pi), "R", f(q$rapport), "FF", f(q$fi), f(q$fs), "LN", f(q$li), f(q$ls), "\n") } } } }
```

## `fixe.R`

```r
.libPaths(c("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/lib", .libPaths()))
source("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/s/f.R")
tp <- tablexp:::taux_poisson_pondere
RNGkind("Mersenne-Twister", "Inversion", "Rejection")
R <- 20000
# groupe = liste (w, m) : montants et espérances du nombre de décès ; modèle de Poisson à exposition fixe
tire <- function(g) { N <- matrix(rpois(R * length(g$w), rep(g$m, each = R)), R); list(D = drop(N %*% rep(1, length(g$w))), y = drop(N %*% g$w), v = drop(N %*% g$w^2), wM = max(g$w), L = sum(g$w * g$m)) }
ln <- function(sig, g, lam, ech = 1, J = 400) { w <- ech * qlnorm((seq_len(J) - .5) / J, 0, sig); m <- w^g; list(w = w, m = lam * m / sum(m)) }
geant <- function(lam, W = NULL, eg = 0) list(w = c(1, W), m = c(lam, if (!is.null(W)) eg))
sc <- list(); nom <- character(0)
for (lb in c(3, 30)) for (lr in c(30, 300)) for (W in c(10, 100, 1000)) for (eg in c(.2, 1, 4)) for (ou in c("b", "r", "br")) {
  sc[[length(sc) + 1]] <- list(b = if (ou != "r") geant(lb, W, eg) else geant(lb), r = if (ou != "b") geant(lr, W, eg) else geant(lr))
  nom <- c(nom, sprintf("G lb=%g lr=%g W=%g eg=%g geants=%s", lb, lr, W, eg, ou)) }
for (lb in c(5, 30, 300)) for (lr in c(30, 300)) for (g in c(0, -.5, -1)) for (tr in c("egaux", "ln1x100")) {
  sc[[length(sc) + 1]] <- list(b = ln(2, g, lb), r = if (tr == "egaux") geant(lr) else ln(1, 0, lr, 100))
  nom <- c(nom, sprintf("H b=ln2 g=%g lb=%g ; r=%s lr=%g", g, lb, tr, lr))
  sc[[length(sc) + 1]] <- list(r = ln(2, g, lr), b = if (tr == "egaux") geant(lb) else ln(1, 0, lb, 100))
  nom <- c(nom, sprintf("H r=ln2 g=%g lr=%g ; b=%s lb=%g", g, lr, tr, lb)) }
out <- NULL
for (k in seq_along(sc)) { set.seed(22528000L + k); b <- tire(sc[[k]]$b); r <- tire(sc[[k]]$r)
  ok <- b$y + r$y > 0; part <- b$L / (b$L + r$L)
  q <- rap(b$y, b$v, rep(b$wM, R), rep(1, R), r$y, r$v, rep(r$wM, R), rep(1, R))   # pi = 1/2 : bornes de la part = borne * pi
  fi <- q$fi / 2; fs <- q$fs / 2; li <- q$li / 2; ls <- q$ls / 2
  if (any(!is.finite(fi[ok]) | !is.finite(fs[ok]))) cat("NON FINI scénario", k, "\n")
  # SMR agrégé (fonction du moteur) : b, r et segment entier ; cible E[D^w] (A = 1)
  cs <- function(g1, g2 = NULL) { D <- g1$D + if (is.null(g2)) 0 else g2$D; y <- g1$y + if (is.null(g2)) 0 else g2$y; v <- g1$v + if (is.null(g2)) 0 else g2$v
    wM <- max(g1$wM, g2$wM); L <- g1$L + if (is.null(g2)) 0 else g2$L; t <- tp(as.integer(D), y, rep(1, R), v, rep(wM, R), .95)
    c(ff = mean(t$borne_inf_fay_feuer <= L & L <= t$borne_sup_fay_feuer), bas = mean(t$borne_inf_fay_feuer > L), haut = mean(t$borne_sup_fay_feuer < L),
      ln = mean(!is.na(t$borne_inf_asymptotique) & t$borne_inf_asymptotique <= L & L <= t$borne_sup_asymptotique)) }
  sb <- cs(b); sr <- cs(r); ss <- cs(b, r)
  out <- rbind(out, data.frame(k = k, nom = nom[k], part = part, ff = 100 * mean((fi <= part & part <= fs)[ok]), ff_bas = 100 * mean((fi > part)[ok]), ff_haut = 100 * mean((fs < part)[ok]),
    ln = 100 * mean((!is.na(li) & li <= part & part <= ls)[ok]), larg = median((fs - fi)[ok]), nok = sum(ok),
    smr_b = 100 * sb[["ff"]], smr_r = 100 * sr[["ff"]], smr_s = 100 * ss[["ff"]], smr_s_bas = 100 * ss[["bas"]], smr_s_haut = 100 * ss[["haut"]], smr_s_ln = 100 * ss[["ln"]], stringsAsFactors = FALSE)) }
write.csv(out, "/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/fixe.csv", row.names = FALSE)
cat("scénarios :", nrow(out), " R =", R, " EMC à 95 % :", 100 * sqrt(.95 * .05 / R), "\n")
cat("rapport FF : min", min(out$ff), " max queue basse", max(out$ff_bas), " max queue haute", max(out$ff_haut), "\n")
cat("rapport LN : min", min(out$ln), "\n")
cat("SMR FF : min b", min(out$smr_b), " r", min(out$smr_r), " segment", min(out$smr_s), " queue basse max", max(out$smr_s_bas), " haute max", max(out$smr_s_haut), " LN min", min(out$smr_s_ln), "\n")
o <- out[order(out$ff), ]; print(head(o[c("k", "nom", "part", "ff", "ff_bas", "ff_haut", "ln", "larg")], 12), row.names = FALSE, digits = 4)
o <- out[order(-pmax(out$ff_bas, out$ff_haut)), ]; print(head(o[c("k", "nom", "ff", "ff_bas", "ff_haut")], 8), row.names = FALSE, digits = 4)
o <- out[order(pmin(out$smr_b, out$smr_r, out$smr_s)), ]; print(head(o[c("k", "nom", "smr_b", "smr_r", "smr_s", "smr_s_bas", "smr_s_haut", "smr_s_ln")], 10), row.names = FALSE, digits = 4)
```

## `survie.R`

```r
.libPaths(c("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/lib", .libPaths()))
source("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/s/f.R")
tp <- tablexp:::taux_poisson_pondere
RNGkind("Mersenne-Twister", "Inversion", "Rejection")
R <- 4000
bg <- .1; m70 <- .02; H <- function(x) m70 * exp(bg * (x - 70)) / bg; Hinv <- function(h) 70 + log(h * bg / m70) / bg
sc <- expand.grid(n = c(300, 2000), pf = c("modere", "eleve", "petit_b"), m = c("ln15", "geants"), g = c(0, -.5), stringsAsFactors = FALSE)
P <- list(modere = list(a0 = 60, a1 = 70, c = 10, x0 = 70), eleve = list(a0 = 75, a1 = 90, c = 10, x0 = 88), petit_b = list(a0 = 50, a1 = 80, c = 12, x0 = 62))
out <- NULL
for (k in seq_len(nrow(sc))) { set.seed(22528200L + k); s <- sc[k, ]; p <- P[[s$pf]]; n <- s$n
  # population fixée par scénario : têtes à 1, 2 ou 3 contrats, dates et montants différents
  e <- runif(n, p$a0, p$a1); f <- e + p$c; nc <- sample(1:3, n, TRUE, c(.5, .3, .2))
  S <- cbind(e, e + runif(n, 0, p$c / 2), e + runif(n, 0, p$c / 2)); E <- cbind(ifelse(runif(n) < .3, e + runif(n, p$c / 3, p$c), f), f, e + runif(n, p$c / 2, p$c))
  S[nc < 2, 2] <- Inf; S[nc < 3, 3] <- Inf; E[is.infinite(S)] <- Inf
  fh <- switch(s$m, ln15 = rlnorm(n, 0, 1), geants = ifelse(runif(n) < .01, 200, 1) * rlnorm(n, 0, .5))
  W <- fh * matrix(rlnorm(3 * n, 0, 1), n) * exp(.05 * (e - p$a0)); W[is.infinite(S)] <- 0
  tot <- rowSums(W); th <- tot^s$g; th <- th / mean(th)
  hS <- H(S); hE <- H(E); hS[is.infinite(S)] <- Inf; hE[is.infinite(S)] <- Inf; h0 <- H(e); hx <- H(p$x0)
  Z <- matrix(NA_real_, R, 22)
  for (r in seq_len(R)) { hT <- h0 + rexp(n) / th                       # décès en temps opérationnel
    fin <- pmin(hE, hT)                                                  # fin d'exposition de chaque contrat (n x 3)
    eb <- pmax(pmin(fin, hx) - hS, 0); er <- pmax(fin - pmax(hS, hx), 0) # force de référence cumulée exposée, b et r
    eb[W == 0] <- 0; er[W == 0] <- 0
    vig <- hS <= hT & hT < hE & W > 0                                     # contrats en vigueur au décès
    obs <- rowSums(vig) > 0; mt <- rowSums(W * vig)                       # décès observé, montant de la tête au décès
    db <- obs & hT < hx; dr <- obs & hT >= hx
    Ab <- sum(W * eb); Ar <- sum(W * er); Lb <- sum(th * W * eb); Lr <- sum(th * W * er)
    # plus grand montant exposé : par tête (somme des contrats en vigueur, évaluée aux débuts de contrat), par contrat
    wt <- function(lo, hi) { m <- 0; for (j in 1:3) { t0 <- pmax(hS[, j], lo); ok <- W[, j] > 0 & t0 < pmin(hi, fin[, j])
        if (any(ok)) { wj <- rowSums(W * (hS <= t0 & t0 < fin)); m <- max(m, wj[ok]) } }; m }
    wc <- function(x) { i <- x > 0; if (any(i)) max(W[i]) else 0 }
    Z[r, ] <- c(sum(db), sum(mt[db]), sum(mt[db]^2), wt(0, hx), Ab, Lb, sum(dr), sum(mt[dr]), sum(mt[dr]^2), wt(hx, Inf), Ar, Lr,
                sum(vig[db, , drop = FALSE]), sum((W * vig)[db, , drop = FALSE]^2), wc(eb), sum(vig[dr, , drop = FALSE]), sum((W * vig)[dr, , drop = FALSE]^2), wc(er),
                mean(obs), max(hE[is.finite(hE)] ) , sum(W*eb>0), 0) }
  ok <- Z[, 2] + Z[, 8] > 0; cible <- (Z[, 6] / Z[, 5]) / ((Z[, 6] + Z[, 12]) / (Z[, 5] + Z[, 11])); ct <- (Z[, 6] + Z[, 12]) / (Z[, 5] + Z[, 11])
  cv <- function(lo, hi, t, z = ok) 100 * mean((!is.na(lo) & lo <= t & t <= hi)[z])
  qt <- rap(Z[, 2], Z[, 3], Z[, 4], Z[, 5], Z[, 8], Z[, 9], Z[, 10], Z[, 11])          # carrés par tête
  qc <- rap(Z[, 2], Z[, 14], Z[, 15], Z[, 5], Z[, 8], Z[, 17], Z[, 18], Z[, 11])       # carrés par contrat (sans id_tete)
  st <- tp(as.integer(Z[, 1] + Z[, 7]), Z[, 2] + Z[, 8], Z[, 5] + Z[, 11], Z[, 3] + Z[, 9], pmax(Z[, 4], Z[, 10]), .95)
  s2 <- tp(as.integer(Z[, 13] + Z[, 16]), Z[, 2] + Z[, 8], Z[, 5] + Z[, 11], Z[, 14] + Z[, 17], pmax(Z[, 15], Z[, 18]), .95)
  nf <- sum(!is.finite(qt$fi[ok]) | !is.finite(qt$fs[ok]) | qt$fi[ok] > qt$rapport[ok] | qt$fs[ok] < qt$rapport[ok])
  out <- rbind(out, data.frame(s, Db = mean(Z[, 1]), Dr = mean(Z[, 7]), pi = mean(Z[, 5] / (Z[, 5] + Z[, 11])), cumH = mean(H(f) - h0),
    ffT = cv(qt$fi, qt$fs, cible), basT = 100 * mean((qt$fi > cible)[ok]), hautT = 100 * mean((qt$fs < cible)[ok]), lnT = cv(qt$li, qt$ls, cible),
    ffC = cv(qc$fi, qc$fs, cible), lnC = cv(qc$li, qc$ls, cible),
    smrT = cv(st$borne_inf_fay_feuer, st$borne_sup_fay_feuer, ct, TRUE), smrTln = cv(st$borne_inf_asymptotique, st$borne_sup_asymptotique, ct, TRUE),
    smrC = cv(s2$borne_inf_fay_feuer, s2$borne_sup_fay_feuer, ct, TRUE), biais = 100 * (mean((st$taux / ct)[ok]) - 1),
    cor = cor(Z[, 2] - Z[, 6], Z[, 8] - Z[, 12]), rvb = mean(Z[, 3]) / var(Z[, 2] - Z[, 6]), rvr = mean(Z[, 9]) / var(Z[, 8] - Z[, 12]), anomalies = nf)) }
write.csv(out, "/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/survie.csv", row.names = FALSE)
options(width = 250); print(out, digits = 3, row.names = FALSE); cat("R =", R, " EMC à 95 % :", 100 * sqrt(.95 * .05 / R), "\n")
```

## `garde.R`

```r
.libPaths(c("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/lib", .libPaths()))
source("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/s/f.R")
tp <- tablexp:::taux_poisson_pondere; cpp <- tablexp:::controler_plage_ponderation; xmin <- .Machine$double.xmin
# forme de l'auteur (rapport.R), recopiée pour l'éprouver telle que spécifiée : x puis x / ((1 + x) pi)
auteur <- function(y1, v1, w1, A1, y2, v2, w2, A2, niveau = .95) { al <- 1 - niveau; z <- qnorm(al/2, lower.tail = FALSE); pi_b <- A1/(A1+A2)
  cote <- function(q, a1, a2) qbeta(q, a1, a2) / qbeta(q, a2, a1, lower.tail = FALSE)
  h <- function(y, v, w) list(a = (y+w)^2/(v+w^2), b = (v+w^2)/(y+w)); g <- function(y, v) list(a = y^2/v, b = v/y)
  fi <- if (y1 > 0) { G <- g(y1, v1); Hh <- h(y2, v2, w2); x <- cote(al/2, G$a, Hh$a)*G$b/Hh$b; x/(1+x)/pi_b } else 0
  fs <- if (y2 > 0) { Hh <- h(y1, v1, w1); G <- g(y2, v2); x <- qbeta(al/2, Hh$a, G$a, lower.tail = FALSE)/qbeta(al/2, G$a, Hh$a)*Hh$b/G$b; x/(1+x)/pi_b } else 1/pi_b
  s <- z*sqrt(v1/y1^2 + v2/y2^2); x <- y1/y2
  c(rapport = (y1/(y1+y2))/pi_b, fi = fi, fs = fs, li = if (y1 > 0 && y2 > 0) x*exp(-s)/(1+x*exp(-s))/pi_b else NA, ls = if (y1 > 0 && y2 > 0) x*exp(s)/(1+x*exp(s))/pi_b else NA) }
# garde du § 5, mot pour mot ; TRUE = refus
garde <- function(D, Dw, Aw, V, wM, pi_ = NULL) { if (!isTRUE(Aw > 0)) return(FALSE)
  (!is.finite(Aw) || Aw < xmin) || !is.finite((Dw + wM)^2) || !is.finite(((Dw + wM)/Aw)^2) || (D >= 1 && (V < xmin || !is.finite(wM^2/V))) || (!is.null(pi_) && !is.finite(1/pi_)) }
admis <- function(cel) is.null(tryCatch(cpp(cel[c("exposition_jours_ponderee","exposition_centrale_ponderee","evenements_ponderes","somme_carres_montants","montant_maximal")], cel$jours), error = function(e) "refus"))
# cellule : n têtes de montant w exposées e années chacune, d décès (montant w), force de référence mu
cellule <- function(w, n, e, d, mu) data.frame(exposition_jours_ponderee = w*n*e*365, exposition_centrale_ponderee = w*n*e, evenements_ponderes = w*d, somme_carres_montants = w^2*d, montant_maximal = w, jours = n*e*365, D = d, mu = mu)
ag <- function(c_) list(D = sum(c_$D), Dw = sum(c_$evenements_ponderes), Aw = sum(c_$exposition_centrale_ponderee*c_$mu), V = sum(c_$somme_carres_montants), wM = max(c_$montant_maximal))
essai <- function(nom, b, r) { cel <- rbind(b, r); if (!admis(cel)) { cat(sprintf("%-46s refus par la garde de cellule (B72)\n", nom)); return(invisible()) }
  B <- ag(b); Rr <- ag(r); S <- ag(cel); pi_ <- B$Aw/S$Aw
  gs <- garde(S$D, S$Dw, S$Aw, S$V, S$wM); gb <- garde(B$D, B$Dw, B$Aw, B$V, B$wM, pi_); gr <- garde(Rr$D, Rr$Dw, Rr$Aw, Rr$V, Rr$wM, 1 - pi_)
  t <- tp(as.integer(S$D), S$Dw, S$Aw, S$V, S$wM, .95); tb <- tp(as.integer(B$D), B$Dw, B$Aw, B$V, B$wM, .95)
  a <- suppressWarnings(auteur(B$Dw, B$V, B$wM, B$Aw, Rr$Dw, Rr$V, Rr$wM, Rr$Aw)); m <- unlist(rap(B$Dw, B$V, B$wM, B$Aw, Rr$Dw, Rr$V, Rr$wM, Rr$Aw)[1:5])
  cat(sprintf("%-46s garde s/b/r %s%s%s | theta^w %.3g FF [%.3g ; %.3g] LN [%.3g ; %.3g] | b indep FF [%.3g ; %.3g] | rapport %.3g ; forme du § 1.3 : FF [%.3g ; %.3g] LN [%.3g ; %.3g] ; forme en part : FF [%.3g ; %.3g] LN [%.3g ; %.3g]\n",
    nom, c("-","R")[gs+1], c("-","R")[gb+1], c("-","R")[gr+1], t$taux, t$borne_inf_fay_feuer, t$borne_sup_fay_feuer, t$borne_inf_asymptotique, t$borne_sup_asymptotique, tb$borne_inf_fay_feuer, tb$borne_sup_fay_feuer,
    a[["rapport"]], a[["fi"]], a[["fs"]], a[["li"]], a[["ls"]], m[["fi"]], m[["fs"]], m[["li"]], m[["ls"]])) }
essai("1 cas de l'auteur : 2 cellules D^w = 1,2e154", cellule(1.2e154, 10, 1, 1, .01), cellule(1.2e154, 10, 1, 1, .01))
essai("2 b en 1e150, r en 1e-150", cellule(1e150, 10, 1, 2, .01), cellule(1e-150, 10, 1, 1, .01))
essai("3 b en 1e-150, r en 1e150", cellule(1e-150, 10, 1, 2, .01), cellule(1e150, 10, 1, 1, .01))
essai("4 b en 1e100, r en 1e-100", cellule(1e100, 10, 1, 2, .01), cellule(1e-100, 10, 1, 1, .01))
essai("5 b en 1e80, r en 1e-80, D_r = 0", cellule(1e80, 10, 1, 2, .01), cellule(1e-80, 10, 1, 0, .01))
essai("6 décès 1e-150, exposés 1e150 (theta -> 0)", rbind(cellule(1e-150, 10, 1, 3, .01), cellule(1e150, 1e3, 1, 0, .01)), cellule(1e-150, 10, 1, 1, .01))
essai("7 montants 1e-153, mu 1e-9 (A^w minuscule)", cellule(1e-153, 10, 1, 2, 1e-9), cellule(1e-153, 10, 1, 1, 1e-9))
essai("8 b : 1e6 têtes de 1e148 ; r : 1e148", cellule(1e148, 1e6, 1, 1e5, .1), cellule(1e148, 1e6, 1, 1e5, .1))
essai("9 pi minuscule : A_b 1e-300 fois A_r", cellule(1e-150, 1, .01, 1, 1e-6), cellule(1e150, 1e3, 1, 5, .5))
essai("10 euros et centimes mêlés (1e2)", cellule(1e5, 1000, 1, 12, .01), cellule(1e7, 1000, 1, 9, .01))
# ordre des bornes à niveau très bas ou très haut (forme en part), entrées aléatoires
set.seed(22528950); bad <- 0; tot <- 0
for (niv in c(1e-6, .01, .5, .95, 1 - 1e-12)) for (i in 1:4000) { d1 <- rpois(1, 3); d2 <- rpois(1, 3); if (d1 + d2 == 0) next
  a1 <- rlnorm(d1, 0, 3); a2 <- rlnorm(d2, 0, 3); w1 <- max(a1, rlnorm(1, 0, 3)); w2 <- max(a2, rlnorm(1, 0, 3))
  q <- rap(sum(a1), sum(a1^2), w1, runif(1), sum(a2), sum(a2^2), w2, runif(1), niv); tot <- tot + 1
  if (!is.finite(q$fi) || !is.finite(q$fs) || q$fi > q$rapport * (1 + 1e-12) || q$fs < q$rapport * (1 - 1e-12) || (!is.na(q$li) && (q$li > q$rapport || q$ls < q$rapport))) bad <- bad + 1 }
cat("ordre des bornes, niveaux 1e-6 à 1 - 1e-12 :", bad, "anomalies sur", tot, "\n")
```

## `garde2.R`

```r
.libPaths(c("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/lib", .libPaths()))
source("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/s/f.R")
tp <- tablexp:::taux_poisson_pondere; cpp <- tablexp:::controler_plage_ponderation; xmin <- .Machine$double.xmin
# forme de l'auteur (rapport.R), recopiée pour l'éprouver telle que spécifiée : x puis x / ((1 + x) pi)
auteur <- function(y1, v1, w1, A1, y2, v2, w2, A2, niveau = .95) { al <- 1 - niveau; z <- qnorm(al/2, lower.tail = FALSE); pi_b <- A1/(A1+A2)
  cote <- function(q, a1, a2) qbeta(q, a1, a2) / qbeta(q, a2, a1, lower.tail = FALSE)
  h <- function(y, v, w) list(a = (y+w)^2/(v+w^2), b = (v+w^2)/(y+w)); g <- function(y, v) list(a = y^2/v, b = v/y)
  fi <- if (y1 > 0) { G <- g(y1, v1); Hh <- h(y2, v2, w2); x <- cote(al/2, G$a, Hh$a)*G$b/Hh$b; x/(1+x)/pi_b } else 0
  fs <- if (y2 > 0) { Hh <- h(y1, v1, w1); G <- g(y2, v2); x <- qbeta(al/2, Hh$a, G$a, lower.tail = FALSE)/qbeta(al/2, G$a, Hh$a)*Hh$b/G$b; x/(1+x)/pi_b } else 1/pi_b
  s <- z*sqrt(v1/y1^2 + v2/y2^2); x <- y1/y2
  c(rapport = (y1/(y1+y2))/pi_b, fi = fi, fs = fs, li = if (y1 > 0 && y2 > 0) x*exp(-s)/(1+x*exp(-s))/pi_b else NA, ls = if (y1 > 0 && y2 > 0) x*exp(s)/(1+x*exp(s))/pi_b else NA) }
# garde du § 5, mot pour mot ; TRUE = refus
garde <- function(D, Dw, Aw, V, wM, pi_ = NULL) { if (!isTRUE(Aw > 0)) return(FALSE)
  (!is.finite(Aw) || Aw < xmin) || !is.finite((Dw + wM)^2) || !is.finite(((Dw + wM)/Aw)^2) || (D >= 1 && (V < xmin || !is.finite(wM^2/V))) || (!is.null(pi_) && !is.finite(1/pi_)) }
admis <- function(cel) is.null(tryCatch(cpp(cel[c("exposition_jours_ponderee","exposition_centrale_ponderee","evenements_ponderes","somme_carres_montants","montant_maximal")], cel$jours), error = function(e) "refus"))
# cellule : n têtes de montant w exposées e années chacune, d décès (montant w), force de référence mu
cellule <- function(w, n, e, d, mu) data.frame(exposition_jours_ponderee = w*n*e*365, exposition_centrale_ponderee = w*n*e, evenements_ponderes = w*d, somme_carres_montants = w^2*d, montant_maximal = w, jours = n*e*365, D = d, mu = mu)
ag <- function(c_) list(D = sum(c_$D), Dw = sum(c_$evenements_ponderes), Aw = sum(c_$exposition_centrale_ponderee*c_$mu), V = sum(c_$somme_carres_montants), wM = max(c_$montant_maximal))
essai <- function(nom, b, r) { cel <- rbind(b, r); if (!admis(cel)) { cat(sprintf("%-46s refus par la garde de cellule (B72)\n", nom)); return(invisible()) }
  B <- ag(b); Rr <- ag(r); S <- ag(cel); pi_ <- B$Aw/S$Aw
  gs <- garde(S$D, S$Dw, S$Aw, S$V, S$wM); gb <- garde(B$D, B$Dw, B$Aw, B$V, B$wM, pi_); gr <- garde(Rr$D, Rr$Dw, Rr$Aw, Rr$V, Rr$wM, 1 - pi_)
  t <- tp(as.integer(S$D), S$Dw, S$Aw, S$V, S$wM, .95); tb <- tp(as.integer(B$D), B$Dw, B$Aw, B$V, B$wM, .95)
  a <- suppressWarnings(auteur(B$Dw, B$V, B$wM, B$Aw, Rr$Dw, Rr$V, Rr$wM, Rr$Aw)); m <- unlist(rap(B$Dw, B$V, B$wM, B$Aw, Rr$Dw, Rr$V, Rr$wM, Rr$Aw)[1:5])
  cat(sprintf("%-46s garde s/b/r %s%s%s | theta^w %.3g FF [%.3g ; %.3g] LN [%.3g ; %.3g] | b indep FF [%.3g ; %.3g] | rapport %.3g ; forme du § 1.3 : FF [%.3g ; %.3g] LN [%.3g ; %.3g] ; forme en part : FF [%.3g ; %.3g] LN [%.3g ; %.3g]\n",
    nom, c("-","R")[gs+1], c("-","R")[gb+1], c("-","R")[gr+1], t$taux, t$borne_inf_fay_feuer, t$borne_sup_fay_feuer, t$borne_inf_asymptotique, t$borne_sup_asymptotique, tb$borne_inf_fay_feuer, tb$borne_sup_fay_feuer,
    a[["rapport"]], a[["fi"]], a[["fs"]], a[["li"]], a[["ls"]], m[["fi"]], m[["fs"]], m[["li"]], m[["ls"]])) }
essai("11 auteur ? 12 décès de 1e153 par cellule", cellule(1e153, 100, 1, 12, .01), cellule(1e153, 100, 1, 12, .01))
essai("12 b : 10 décès de 1e153 ; r : 1 décès de 1e-153", cellule(1e153, 100, 1, 10, .01), cellule(1e-153, 100, 1, 1, .01))
essai("13 b : 2 décès de 1e-153 ; r : 10 décès de 1e153", cellule(1e-153, 100, 1, 2, .01), cellule(1e153, 100, 1, 10, .01))
essai("14 b sans décès, montants 1e-165 ; r en 1", cellule(1e-165, 100, 1, 0, .01), cellule(1, 100, 1, 3, .01))
essai("15 b en 1, 3 décès ; r sans décès en 1e-165", cellule(1, 100, 1, 3, .01), cellule(1e-165, 100, 1, 0, .01))
essai("16 b sans décès, montants 1e-158 ; r en 1", cellule(1e-158, 100, 1, 0, .01), cellule(1, 100, 1, 3, .01))
```

## `r33.R`

```r
.libPaths(c("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/lib", .libPaths())); library(tablexp)
source("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/s/f.R"); tp <- tablexp:::taux_poisson_pondere
# (1) sans id_tete : têtes à 1, 2 ou 3 contrats de montant 1 clos ensemble, exposition fixe
RNGkind("Mersenne-Twister", "Inversion", "Rejection"); R <- 20000
for (k in 1:3) { set.seed(22528300L + k); lam <- list(c(30, 270), c(100, 100), c(5, 500))[[k]]
  tir <- function(l) { N <- matrix(rpois(3 * R, l / 3), R); list(y = drop(N %*% 1:3), vt = drop(N %*% (1:3)^2), vc = drop(N %*% 1:3)) }
  b <- tir(lam[1]); r <- tir(lam[2]); part <- lam[1] / sum(lam); ok <- b$y + r$y > 0; u <- rep(1, R)
  qt <- rap(b$y, b$vt, 3 * u, u, r$y, r$vt, 3 * u, u); qc <- rap(b$y, b$vc, u, u, r$y, r$vc, u, u)
  cv <- function(q) c(ff = 100 * mean((q$fi / 2 <= part & part <= q$fs / 2)[ok]), ln = 100 * mean((!is.na(q$li) & q$li / 2 <= part & part <= q$ls / 2)[ok]))
  cat(sprintf("décès de têtes attendus b = %g, r = %g : par tête FF %.2f LN %.2f ; par contrat FF %.2f LN %.2f (EMC %.2f)\n", lam[1], lam[2], cv(qt)[1], cv(qt)[2], cv(qc)[1], cv(qc)[2], 100 * sqrt(.95 * .05 / R))) }
# (2) valeurs attendues de R33 (spécification, § 8), recalculées par ma formule
S <- "/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/src"
for (e in parse(file.path(S, "tests/reference/outils_reference.R"), encoding = "UTF-8", keep.source = FALSE)) eval(e, globalenv())
j <- montants_reference(); tab <- tables_reference_r8(); pl <- plans_reference()$R32$plan
x <- construire_table(j$donnees, j$roles, pl); e <- x$etapes$exposition$resultat$exposition; e <- e[e$age >= 20 & e$age <= 90, ]
tv <- tab$tv; mu <- -log1p(-tv$qx[match(paste(e$sexe, e$age), paste(tv$sexe, tv$age))]); e$A <- e$exposition_centrale_ponderee * mu; e$An <- e$exposition_centrale * mu
f <- function(v) paste(format(v, digits = 5), collapse = " ; ")
for (s in c("F", "H")) { g <- e[e$sexe == s, ]; t <- tp(sum(g$evenements), sum(g$evenements_ponderes), sum(g$A), sum(g$somme_carres_montants), max(g$montant_maximal), .95)
  cat(s, ": décès", sum(g$evenements), "SMR nombres", f(sum(g$evenements) / sum(g$An)), "theta^w", f(t$taux), "FF", f(c(t$borne_inf_fay_feuer, t$borne_sup_fay_feuer)), "LN", f(c(t$borne_inf_asymptotique, t$borne_sup_asymptotique)), "conc", f(t$concentration_montant), "\n")
  tr <- findInterval(g$age, c(20, 50, 70))
  for (b in 1:3) { i <- tr == b; G <- function(i) list(y = sum(g$evenements_ponderes[i]), v = sum(g$somme_carres_montants[i]), w = max(g$montant_maximal[i]), A = sum(g$A[i]))
    B <- G(i); Rr <- G(!i); q <- rap(B$y, B$v, B$w, B$A, Rr$y, Rr$v, Rr$w, Rr$A)
    cat("   tranche", b, ": décès", sum(g$evenements[i]), "pi", f(q$pi), "rapport", f(q$rapport), "FF", f(c(q$fi, q$fs)), "LN", f(c(q$li, q$ls)), "conc b", f(B$w^2 / B$v), "conc r", f(Rr$w^2 / Rr$v), "\n") } }
```

## `cref.R`

```r
source("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/s/f.R")
RNGkind("Mersenne-Twister", "Inversion", "Rejection"); R <- 20000; k <- 0
ref <- list(egaux = c(95.64, 95.11, 95.19, 94.69), un_pct = c(77.45, 83.88, 63.47, 92.86)); i <- 0
for (m in c("egaux", "un_pct")) { i <- 0; for (lam in c(100, 1000)) for (p in c(.1, .5)) { k <- k + 1; i <- i + 1; set.seed(22528400L + k)
  # un_pct : 1 % des unités à 100, les autres à 1, même probabilité de décès : décès attendus 0,99 lam en 1 et 0,01 lam en 100
  w <- if (m == "egaux") 1 else c(1, 100); pr <- if (m == "egaux") 1 else c(.99, .01)
  tir <- function(l) { N <- matrix(rpois(R * length(w), rep(l * pr, each = R)), R); list(y = drop(N %*% w), v = drop(N %*% w^2)) }
  b <- tir(lam * p); r <- tir(lam * (1 - p)); ok <- b$y + r$y > 0; u <- rep(1, R); q <- rap(b$y, b$v, max(w) * u, u, r$y, r$v, max(w) * u, u)
  ln <- 100 * mean((!is.na(q$li) & q$li / 2 <= p & p <= q$ls / 2)[ok]); ff <- 100 * mean((q$fi / 2 <= p & p <= q$fs / 2)[ok])
  se <- sqrt(ref[[m]][i] * (100 - ref[[m]][i]) * 2 / R)
  cat(sprintf("%-7s décès %4g pi %.1f : LN %.2f (c_réf %.2f, écart %+.2f, soit %+.1f écarts-types) ; FF %.2f\n", m, lam, p, ln, ref[[m]][i], ln - ref[[m]][i], (ln - ref[[m]][i]) / se, ff)) } }
```

## `motifs.R`

```r
d <- "/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/src/tests/reference"
for (f in list.files(d, "\\.tsv$", full.names = TRUE)) { l <- readLines(f, encoding = "UTF-8"); l <- l[!startsWith(l, "#")]
  p <- strsplit(l, "\t", fixed = TRUE); ch <- vapply(p, `[`, "", 1)
  base <- "etapes/donnees/diagnostics/motifs/"; m <- p[[match(paste0(base, "motif"), ch)]][-(1:3)]
  autres <- ch[startsWith(ch, base) & !grepl("@|/motif$", ch)]
  for (a in autres) { v <- p[[match(a, ch)]][-(1:3)]; i <- grep("segment_incoherent", m)
    if (length(i) && any(!(v[i] %in% c("0", "NA", "FALSE")))) cat(basename(f), a, paste(m[i], v[i]), "\n") } }
cat("colonnes de motifs :", paste(sub(base, "", autres), collapse = ", "), "\n")
```

## `struct.R`

```r
.libPaths(c("/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/lib", .libPaths())); library(tablexp)
S <- "/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/src"
for (e in parse(file.path(S, "tests/reference/outils_reference.R"), encoding = "UTF-8", keep.source = FALSE)) eval(e, globalenv())
pr <- plans_reference()
for (n in names(pr)) { et <- names(pr[[n]]$plan$etapes); if ("validation" %in% et) cat(n, ":", pr[[n]]$plan$etapes$validation$relation_table, "|", paste(et, collapse = ","), "\n") }
options(width = 200)
# zone fermée du § 6
tp <- tablexp:::taux_poisson_pondere
for (cas in list(list(pl = 60:92, th = 1.3016418188, g = "remplacee"), list(pl = 60:91, th = 0.195093400966, g = "extrapolee"))) {
  mu <- ifelse(cas$pl <= 91, .365 * exp(.1 * (cas$pl - 91)), .73); q <- -expm1(-cas$th * mu)
  aj <- tablexp:::ajuster_denuit_goderniaux(cas$pl, q, 80, max(cas$pl), 120); z <- tablexp:::valeurs_zone_fermee("denuit_goderniaux", aj, 92:120, 120, NULL)
  A <- 354600 / 365 * (-log1p(-z[1])); t <- tp(2L, 1150, A, 1022500, 1000, .95)
  cat(cas$g, ": q92", format(z[1], digits = 12), "A^w", format(A, digits = 12), "rapport", format(t$taux, digits = 12), "FF", format(t$borne_inf_fay_feuer, digits = 12), format(t$borne_sup_fay_feuer, digits = 12),
      "LN", format(t$borne_inf_asymptotique, digits = 12), format(t$borne_sup_asymptotique, digits = 12), "\n") }
```
