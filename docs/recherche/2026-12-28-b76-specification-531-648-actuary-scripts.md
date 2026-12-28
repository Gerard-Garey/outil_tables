# Scripts de la spécification de #531 et de #648 (B76, étape (0′) B)

> *Scripts de l'agent `actuary-approfondi` (IA), 28 décembre 2026, versés tels quels par la session.* Ils ont produit les mesures de `docs/recherche/2026-12-28-b76-specification-531-648-actuary.md` (R 4.3.3, hors plateforme de référence, code de `af4faee`). Prototypes, avec les chemins du conteneur d'origine : à relire avant tout emploi.

## `commun.R`

````r
.libPaths(c("/tmp/claude-0/s/219263343702/scratchpad/actuary_b76_spec_B/lib", .libPaths()))
library(tablexp)
VRAIE <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:130)
LOI <- list(deces = list(table = VRAIE, facteurs = c(H = 1, F = 1)),
            rachat = list(table = tablexp:::table_constante(0.05, 0:120, "rachat"), facteurs = c(H = 1, F = 1)))
PERIODE <- list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31"))
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", date_naissance = "date_naissance", date_entree = "date_entree",
           date_sortie = "date_sortie", cause_sortie = "cause_sortie")
portefeuille <- function(n, g) simuler_portefeuille(LOI, list(mode = "uniforme", n = n, proportion_hommes = 0.5, age_min = 20,
                                      age_max = 75, origine = as.Date("2005-01-01")), PERIODE, g)
smr <- list(positionnement = list(methode = "smr", table_reference = "vraie", plage_ages = c(20, 90), niveau = 0.95))
quad <- list(brut = list(estimateurs = "binomial", niveau = 0.95),
  lissage = list(methode = "wh_quadratique", plage_ages = c(40, 90), ordre_difference = 3, critere_lissage = "declare",
                 ponderation = "exposition", parametre_lissage = 1e4))
poisson_d <- function(l, a = 40) list(brut = list(estimateurs = "poisson", niveau = 0.95),
  lissage = list(methode = "wh_poisson", plage_ages = c(a, 90), ordre_difference = 3, critere_lissage = "declare",
                 niveau = 0.95, parametre_lissage = l))
ferm <- function(m) {
  b <- list(methode = m, niveau = 0.95, cle_sexe = character(0), cle_segment = character(0), age_raccordement = 86,
            age_fin_table = 120, provenance_age_fin_table = "essai")
  b <- c(b, if (m == "coale_kisker") list(age_terminal = 110, force_terminale = 0.9, provenance_force_terminale = "essai",
        decalage_debut_fenetre_pente = -4, decalage_fin_fenetre_pente = 3) else
        list(age_min_ajustement = 75, age_max_ajustement = 90))
  list(fermeture = c(b, list(ages_sensibilite = 65, taux_techniques = 0, convention_paiement = "a_echoir",
        variantes_age_fin_table = numeric(0), variante_methode = "aucune")))
}
plan <- function(et, B, g, niveau = 0.95) list(transition = list(depart = "vivant", arrivee = "deces"), periode = PERIODE, delai_declaration = 0,
  segmentation = character(0), graine = g, validite_usage = list(date_certification = as.Date(character(0)),
  echeance_validite = as.Date(character(0)), usage_declare = character(0)),
  etapes = c(list(donnees = list(exclusions = character(0)), exposition = list(convention = "dernier_anniversaire", par_annee = FALSE)),
             et, list(incertitude = list(replications = B, niveau = niveau))))
RELEVE <- new.env()
local({ ns <- asNamespace("tablexp"); chaine <- get("chaine_replication", ns); unlockBinding("chaine_replication", ns)
  assign("chaine_replication", function(etat) { r <- chaine(etat); RELEVE$q <- list(); function(p) { t <- r(p); RELEVE$q[[length(RELEVE$q)+1L]] <- t$valeurs$qx; t } }, envir = ns) })
constr <- function(d, et, B, g) { RELEVE$q <- NULL
  x <- tryCatch(construire_table(d, ROLES, plan(et, B, g), tables_reference = if ("positionnement" %in% names(et)) list(vraie = VRAIE)), refus_tablexp = identity)
  if (inherits(x, "refus_tablexp")) return(list(refus = paste(x$module, x$motif, sep="/")))
  list(refus = NA, age = x$table$valeurs$age, q = x$table$valeurs$qx, etat = x$table$valeurs$etat, Q = do.call(cbind, RELEVE$q),
       bilan = x$etapes$incertitude$resultat$replications, v = x$etapes$incertitude$resultat$valeurs, motifs = x$etapes$incertitude$resultat$refus, x = x) }
# Rente viagère a_echoir, vectorisée sur colonnes ; convention R1
rente <- function(Q, a0, x, i, n = Inf) { Q <- as.matrix(Q); m <- -log1p(-Q[(x-a0+1):nrow(Q), , drop = FALSE])
  H <- rbind(0, apply(m, 2, cumsum)); k <- 0:(nrow(H)-1); u <- k < n; colSums(exp(-(H + k*log1p(i)))[u, , drop = FALSE]) }
q7 <- function(x, p) stats::quantile(x, p, type = 7, names = FALSE)
fact <- function(q, a0, x, i, cible, n = Inf) { m <- -log1p(-q)
  g <- function(l) rente(-expm1(-exp(l)*ifelse(is.finite(m), m, Inf)), a0, x, i, n) - cible
  exp(stats::uniroot(g, c(-5, 5), tol = 1e-13)$root) }
marge <- function(q, k) ifelse(q == 1, 1, -expm1(k*log1p(-q)))
````

## `t1.R`

````r
source("commun.R")
t0 <- function(e) system.time(e)[["elapsed"]]
d <- portefeuille(12000, 22555001)
cat("deces", sum(d$cause_sortie == "deces", na.rm=TRUE), "\n")
sc <- list(smr = smr, quad = quad, quadDG = c(quad, ferm("denuit_goderniaux")), quadK1 = c(quad, ferm("kannisto_k1")),
  quadK2 = c(quad, ferm("kannisto_k2")), quadCK = c(quad, ferm("coale_kisker")), poiD = poisson_d(1e4), poiD_DG = c(poisson_d(1e4), ferm("denuit_goderniaux")))
for (n in names(sc)) { tt <- t0(r <- constr(d, sc[[n]], 400, 22555101)); cat(sprintf("%-8s %6.1f s  refus=%s  utiles=%s  q90=%.4f vraie=%.4f\n", n, tt, r$refus, if (is.na(r$refus)) r$bilan$utiles else NA, if (is.na(r$refus)) r$q[r$age==90] else NA, VRAIE$qx[VRAIE$age==90])); if (is.na(r$refus)) print(r$motifs) }
print(system.time(NULL)); system("uptime")
````

## `t2.R`

````r
# 100 jeux, quadratique 40-90 + trois fermetures par le moteur ; B = 400 ; matrices gardées
source("commun.R")
a <- commandArgs(TRUE); sc <- a[1]; R <- as.integer(a[2]):as.integer(a[3])
E <- list(DG = c(quad, ferm("denuit_goderniaux")), K1 = c(quad, ferm("kannisto_k1")), SMR = smr)[[sc]]
base <- c(DG = 22555200L, K1 = 22555200L, SMR = 22555400L)[[sc]]
for (r in R) { d <- portefeuille(if (sc == "SMR") 2100 else 12000, base + r)
  x <- constr(d, E, 400, base + 1000L + r); x$x <- NULL; saveRDS(x, sprintf("jeux/%s_%03d.rds", sc, r)) }
````

## `t3.R`

````r
# Recoupement sous SMR : force proportionnelle, k_p contre quantile de theta*/theta^
`%||%` <- function(a,b) if (is.null(a)) b else a
source("commun.R")
d <- portefeuille(2100, 22555002); r <- constr(d, smr, 401, 22555102)
a <- r$age; q <- r$q; Q <- r$Q; mref <- -log1p(-VRAIE$qx[match(a, VRAIE$age)])
th <- r$x$etapes$positionnement$resultat; 
theta <- -log1p(-q)/mref; TH <- sweep(-log1p(-Q), 1, mref, "/")
cat("etendue relative theta par age :", diff(range(theta))/mean(theta), " max sur repl :", max(apply(TH,2,function(x) diff(range(x))/mean(x))), "\n")
that <- theta[30]; tb <- TH[30,]
cat("U =", ncol(Q), " theta^ =", that, "\n")
for (p in c(.9,.95,.975)) for (sens in c("longevite","deces")) for (x in c(30,65)) {
  G <- rente(Q, a[1], x, .02); pp <- if (sens=="longevite") p else 1-p
  cible <- q7(G, pp); k <- fact(q, a[1], x, .02, cible)
  h <- (ncol(Q)-1)*pp + 1
  s <- sort(tb, decreasing = TRUE); att <- s[round(h)]/that
  cat(sprintf("%s p=%.3f x=%d h=%.6f k=%.12f ; theta*(h)/theta^=%.12f ecart rel %.1e ; q7(theta*)/theta^=%.12f ecart %.1e\n", sens, p, x, h, k, att, k/att-1, q7(tb, 1-pp)/that, k/(q7(tb,1-pp)/that)-1)) }
cat("asymptotique : 1/sqrt(D) ; D =", r$x$etapes$positionnement$diagnostics$evenements %||% NA, "\n")
str(r$x$etapes$positionnement$resultat, max.level=2)
````

## `t4.R`

````r
# Comparaison des lectures A (réplication), B (facteur uniforme), C (âge par âge), D (moyenne conditionnelle)
source("commun.R")
sc <- commandArgs(TRUE)[1]
F <- list.files("jeux", paste0("^", sc, "_"), full.names = TRUE)
p <- .95; x0 <- 65; i0 <- .02
fonct <- list(a45 = c(45,.02,Inf), a65 = c(65,.02,Inf), a75 = c(75,.02,Inf), a85 = c(85,.02,Inf), e65 = c(65,0,Inf), t45_20 = c(45,.02,20))
tables <- function(q, Q, a, sens) {
  s <- if (sens == "longevite") 1 else -1; pp <- if (s == 1) p else 1 - p
  G <- rente(Q, a[1], x0, i0); U <- length(G); cible <- q7(G, pp)
  o <- order(G); j <- if (s==1) ceiling(U*p) else U + 1 - ceiling(U*p)
  k <- fact(q, a[1], x0, i0, cible)
  C <- apply(Q, 1, q7, p = 1 - pp)
  M <- log(pmax(-log1p(-Q),1e-300)); fin <- a < max(a)
  w <- o[max(1,j-10):min(U,j+10)]
  D <- q; D[fin] <- -expm1(-exp(rowMeans(M[fin, w, drop=FALSE])))
  list(k = k, A = Q[, o[j]], B = marge(q, k), C = C, D = D) }
res <- list(); K <- list()
for (f in F) { r <- readRDS(f); if (!is.na(r$refus) || r$bilan$part_refusee > .25) next
  a <- r$age; vr <- VRAIE$qx[match(a, VRAIE$age)]; vr[a == 120 & sc != "SMR"] <- 1
  for (sens in c("longevite","deces")) { T <- tables(r$q, r$Q, a, sens); s <- if (sens=="longevite") 1 else -1
    for (l in c("A","B","C","D")) { t <- T[[l]]; est <- a < max(a) & a <= 90
      v <- c(vapply(fonct, function(z) { G <- rente(r$Q, a[1], z[1], z[2], z[3]); g <- rente(t, a[1], z[1], z[2], z[3])
               100*mean(s*G <= s*g) }, 0),
             setNames(vapply(fonct, function(z) 100*(s*rente(vr, a[1], z[1], z[2], z[3]) <= s*rente(t, a[1], z[1], z[2], z[3])), 0), paste0("cv_", names(fonct))),
             contraire = 100*mean(s*t[est] > s*r$q[est]), rug = sd(diff(log(t[est]), differences = 3))/sd(diff(log(r$q[est]), differences = 3)))
      res[[length(res)+1]] <- data.frame(jeu = f, sens = sens, lecture = l, t(v)) }
    K[[length(K)+1]] <- data.frame(sens=sens, k=T$k, t(vapply(fonct, function(z){ G <- rente(r$Q,a[1],z[1],z[2],z[3]); fact(r$q,a[1],z[1],z[2],q7(G, if (s==1) p else 1-p), z[3])},0))) } }
R <- do.call(rbind, res); K <- do.call(rbind, K); n <- length(unique(R$jeu)); options(width=220)
cat(sc, ":", n, "jeux ; EMC max", round(50/sqrt(n),1), "\n")
print(aggregate(. ~ lecture + sens, R[-1], function(x) round(mean(x),1)), row.names = FALSE)
cat("facteur k selon la fonctionnelle de calage : moyenne et écart type entre jeux\n")
print(aggregate(. ~ sens, K, function(x) sprintf("%.3f (%.3f)", mean(x), sd(x))), row.names=FALSE)
cat("ecart absolu moyen relatif entre k(a45) et k(a85) :", mean(abs(K$a45/K$a85-1)), " max ", max(abs(K$a45/K$a85-1)), "\n")
cat("k>1 en longevite :", mean(K$k[K$sens=="longevite"]>1), " k<1 en deces :", mean(K$k[K$sens=="deces"]<1), "\n")
````

## `t5.R`

````r
source("commun.R")
if (!file.exists("grand.rds")) { d <- portefeuille(12000, 22555002+1); t0 <- proc.time()[[3]]
r <- constr(d, c(quad, ferm("denuit_goderniaux")), 20000, 22555103); r$x <- NULL; saveRDS(r, "grand.rds"); cat("duree", proc.time()[[3]]-t0, "\n") }
r <- readRDS("grand.rds"); a <- r$age; q <- r$q; Q <- r$Q; print(r$bilan)
x0 <- 65; i0 <- .02; p <- .95
un <- function(Qb) { G <- rente(Qb, a[1], x0, i0); U <- length(G); o <- order(G); c7 <- q7(G,p); k <- fact(q,a[1],x0,i0,c7)
  dl <- sqrt(p*(1-p)/U); eG <- (q7(G,p+dl)-q7(G,p-dl))/2; ek <- (fact(q,a[1],x0,i0,q7(G,p-dl)) - fact(q,a[1],x0,i0,q7(G,p+dl)))/2
  j <- ceiling(U*p); M <- log(pmax(-log1p(-Qb),1e-300)); fin <- a<max(a)
  D <- q; D[fin] <- -expm1(-exp(rowMeans(M[fin, o[(j-10):(j+10)]])))
  list(k=k,G=c7,eG=eG,ek=ek,A=Qb[,o[j]],B=marge(q,k),C=apply(Qb,1,q7,p=1-p),D=D) }
for (L in c(400,1000)) { nb <- floor(ncol(Q)/L); X <- lapply(seq_len(nb), function(b) un(Q[, ((b-1)*L+1):(b*L)]))
  g <- function(n) vapply(X, `[[`, 0, n)
  cat(sprintf("B=%d, %d blocs : k moyen %.4f, ecart type vrai %.5f, EMC restituee moyenne (rms) %.5f ; G %.4f, vrai %.5f, EMC %.5f\n", L, nb, mean(g("k")), sd(g("k")), sqrt(mean(g("ek")^2)), mean(g("G")), sd(g("G")), sqrt(mean(g("eG")^2))))
  for (l in c("A","B","C","D")) { M <- vapply(X, `[[`, q, l); s <- apply(log(M),1,sd); cat(l, "sd de ln q entre graines, ages 40,50,60,70,80,90,100 :", round(s[match(c(40,50,60,70,80,90,100),a)],4), "\n") } }
t <- un(Q); est <- a %in% c(40,45,50,55,60,65,70,75,80,85,90,95,100,105,110)
cat("k", t$k, "\n"); print(round(rbind(age=a, A=t$A/q, B=t$B/q, C=t$C/q, D=t$D/q)[,est],3))
G <- rente(Q,a[1],x0,i0); cat("biais bootstrap : moyenne G*, mediane G*, G chapeau, sd", mean(G), median(G), rente(q,a[1],x0,i0), sd(G), "\n")
````

## `t6.R`

````r
source("commun.R")
r <- readRDS("grand.rds"); a <- r$age; G <- rente(r$Q, a[1], 65, .02)
set.seed(22555900); for (L in c(400,1000)) { s <- replicate(40, { o <- sample(length(G)); nb <- length(G)%/%L; sd(vapply(seq_len(nb), function(b) q7(G[o[((b-1)*L+1):(b*L)]], .95), 0)) }); cat(L, "sd entre blocs, 40 permutations :", sqrt(mean(s^2)), "\n") }
# lois vraies de rechange
print(tablexp::catalogue_tables_embarquees <- NULL); print(getNamespaceExports("tablexp"))
TH <- tablexp::table_embarquee("TH 00-02"); str(TH)
g <- VRAIE; m80 <- -log1p(-g$qx[g$age==80]); m <- -log1p(-g$qx)
c0 <- log(m[g$age==81]/m[g$age==80])/(1-m80)
mk <- plogis(qlogis(m80) + c0*(g$age-80)); q <- ifelse(g$age<=80, g$qx, 1-exp(-mk)); print(round(rbind(age=g$age, gm=g$qx, kan=q)[, g$age %in% c(75,80,85,90,95,100,110,119)],4)); cat("c", c0, "\n")
````

## `t6b.R`

````r
source("commun.R")
str(VRAIE); TH <- table_embarquee("TH 00-02"); THr <- TH; TH <- table_reference(data.frame(age=0:120, sexe="ensemble", qx=c(TH$qx, rep(1, 121-nrow(TH)))), nom="th", statut="synthetique", source="essai", parametres=list(loi="essai")); print(THr$qx[THr$age>=105])
g <- VRAIE; m <- -log1p(-g$qx); m80 <- m[g$age==80]; c0 <- log(m[g$age==81]/m[g$age==80])/(1-m80)
mk <- plogis(qlogis(m80) + c0*(g$age-80)); K <- table_reference(data.frame(age=g$age, sexe="ensemble", qx=ifelse(g$age<=80, g$qx, -expm1(-mk))), nom="ka", statut="synthetique", source="essai", parametres=list(loi="essai"))
print(round(rbind(age=g$age, gm=g$qx, kan=K$qx)[, g$age %in% c(75,80,85,90,95,100,110,119)],4)); cat("c", c0, "\n")
lois <- list(GM=VRAIE, KA=K, TH=TH)
et <- function(l) list(brut = list(estimateurs = "poisson", niveau = 0.95), lissage = list(methode = "wh_poisson", plage_ages = c(20, 90), ordre_difference = 3, critere_lissage = "laml", niveau = 0.95, intervalle_lissage = c(1, 1e12)))
LG <- LOI
for (n in names(lois)) { LG$deces$table <- lois[[n]]; 
 lam <- NULL; for (r in 1:8) { d <- tryCatch(simuler_portefeuille(LG, list(mode="uniforme", n=12000, proportion_hommes=.5, age_min=20, age_max=75, origine=as.Date("2005-01-01")), PERIODE, 22555600L+r), error=function(e) {cat(n, conditionMessage(e), "\n"); NULL}); if (is.null(d)) break
  pl <- plan(et(), 400, 1); pl$etapes$incertitude <- NULL; pl$graine <- NULL
  x <- tryCatch(construire_table(d, ROLES, pl), refus_tablexp=function(e) conditionMessage(e)); if (is.character(x)) {cat(x,"\n"); next}
  s <- x$etapes$lissage$resultat$segments; lam <- rbind(lam, c(s$evenements, s[[grep("parametre", names(s))[1]]])) }
 cat(n, "\n"); if (!is.null(lam)) print(signif(lam,3)); if (n=="GM") print(names(s)) }
````

## `t7.R`

````r
# Référence de couverture unilatérale du SMR, hors moteur : theta* = somme N_h d_h / somme N_h a_h
source("commun.R")
m <- -log1p(-VRAIE$qx[VRAIE$age <= 91]); Hc <- c(0, cumsum(m)); H <- approxfun(0:(length(Hc)-1), Hc, rule = 2)
tete <- function(d) { s <- pmax(d$date_entree, PERIODE$debut); f <- d$date_sortie; f[is.na(f)] <- PERIODE$fin; f <- pmin(f, PERIODE$fin)
  as_ <- as.numeric(s - d$date_naissance)/365.25; af <- as.numeric(f - d$date_naissance + 1)/365.25
  ok <- af > as_; cl <- function(x) pmin(pmax(x, 20), 91)
  a <- ifelse(ok, H(cl(af)) - H(cl(as_)), 0); e <- !is.na(d$date_sortie) & d$date_sortie <= PERIODE$fin & d$date_sortie >= PERIODE$debut & d$cause_sortie %in% "deces" & af >= 20 & af < 91
  k <- a > 0 | e; cbind(d = as.numeric(e[k]), a = a[k]) }
d <- portefeuille(2100, 22555002); print(head(d,3)); t <- tete(d); cat("controle : theta hors moteur", sum(t[,1])/sum(t[,2]), " moteur 0.9277727 ; D", sum(t[,1]), "\n")
N <- as.integer(commandArgs(TRUE)[1]); P <- c(.75,.9,.95,.975); res <- matrix(NA, N, 2*length(P)); bi <- numeric(N); set.seed(22556000)
t0 <- proc.time()[[3]]
for (r in seq_len(N)) { t <- tete(portefeuille(2100, 22556000L + r)); n <- nrow(t)
  ii <- matrix(sample.int(n, n*400L, TRUE), n); th <- colSums(matrix(t[ii,1], n))/colSums(matrix(t[ii,2], n))
  # longevite : quantile p de la rente = quantile 1-p de theta, type 7 sur la rente ~ type 7 sur theta (ecart d'interpolation negligeable)
  res[r,] <- c(1 >= q7(th, 1-P), 1 <= q7(th, P)); b <- q7(th, c(.025,.975)); bi[r] <- b[1] <= 1 & 1 <= b[2] }
cat(N, "jeux,", proc.time()[[3]]-t0, "s\n"); o <- colMeans(res); print(round(rbind(p=rep(P,2), couv=o, emc=sqrt(o*(1-o)/N)),4)); cat("bilateral 95 :", mean(bi), "\n")
````

## `t8.R`

````r
# Durée par jeu des scénarios du constat, lois de rechange, B = 400
source("commun.R")
g <- VRAIE; m <- -log1p(-g$qx); m80 <- m[g$age==80]; c0 <- log(m[g$age==81]/m[g$age==80])/(1-m80)
tr <- function(q, n) table_reference(data.frame(age=0:120, sexe="ensemble", qx=q), nom=n, statut="synthetique", source="essai", parametres=list(loi="essai"))
TH <- table_embarquee("TH 00-02")
KA <- tr(ifelse(0:120<=80, g$qx[1:121], -expm1(-plogis(qlogis(m80)+c0*((0:120)-80)))), "ka")
THx <- tr(c(TH$qx, rep(1, 121-nrow(TH))), "th")
D <- function(loi, n, s) { L <- LOI; L$deces$table <- loi; simuler_portefeuille(L, list(mode="uniforme", n=n, proportion_hommes=.5, age_min=20, age_max=75, origine=as.Date("2005-01-01")), PERIODE, s) }
S <- list(F_DG=list(KA,12000,c(quad,ferm("denuit_goderniaux"))), F_K1=list(KA,12000,c(quad,ferm("kannisto_k1"))), F_K2=list(KA,12000,c(quad,ferm("kannisto_k2"))), F_CK=list(KA,12000,c(quad,ferm("coale_kisker"))),
  P_1e6=list(THx,12000,poisson_d(1e6,20)), P_1e10=list(THx,12000,poisson_d(1e10,20)), M_SMR=list(VRAIE,2100,smr))
for (n in names(S)) { s <- S[[n]]; t <- ref <- pr <- NULL
  for (j in 1:4) { t[j] <- system.time(x <- constr(D(s[[1]], s[[2]], 22557000L+j), s[[3]], 400, 22557100L+j))[[3]]; ref[j] <- x$refus; pr[j] <- if (is.na(x$refus)) x$bilan$part_refusee else NA }
  cat(sprintf("%-7s %.1f s par jeu (%.1f a %.1f) ; refus %s ; parts refusees %s\n", n, mean(t), min(t), max(t), paste(na.omit(ref), collapse=","), paste(round(pr,3), collapse=" "))) }
system("uptime")
````

## `t9.R`

````r
# Couverture unilatérale de la borne Q_p(G), même grandeur au calage et au contrôle, contre loi vraie et moyenne de la méthode
source("commun.R")
fonct <- list(a45 = c(45,.02,Inf), a65 = c(65,.02,Inf), a85 = c(85,.02,Inf), e65 = c(65,0,Inf), t45_20 = c(45,.02,20), t70_15 = c(70,.02,15))
for (sc in commandArgs(TRUE)) { L <- lapply(list.files("jeux", paste0("^", sc, "_"), full.names = TRUE), readRDS)
  L <- Filter(function(r) is.na(r$refus) && r$bilan$part_refusee <= .25, L); n <- length(L); a <- L[[1]]$age
  vr <- VRAIE$qx[match(a, VRAIE$age)]; if (sc != "SMR") vr[length(vr)] <- 1
  moy <- rowMeans(vapply(L, `[[`, vr, "q")); cat("\n", sc, n, "jeux ; EMC a 95 % :", round(100*sqrt(.05*.95/n),1), "\n")
  for (z in names(fonct)) { f <- fonct[[z]]; if (f[1] < a[1]) next
    G <- lapply(L, function(r) rente(r$Q, a[1], f[1], f[2], f[3])); gv <- rente(vr,a[1],f[1],f[2],f[3]); gm <- mean(vapply(L, function(r) rente(r$q,a[1],f[1],f[2],f[3]),0))
    o <- NULL; for (p in c(.75,.95)) { h <- vapply(G, q7, 0, p); b <- vapply(G, q7, 0, 1-p); o <- c(o, 100*mean(gv<=h), 100*mean(gm<=h), 100*mean(gv>=b), 100*mean(gm>=b)) }
    cat(sprintf("%-7s G vraie %.3f, moyenne methode %.3f, ecart type %.3f | p=75 longevite : vraie %3.0f moy %3.0f ; deces : vraie %3.0f moy %3.0f | p=95 longevite : vraie %3.0f moy %3.0f ; deces : vraie %3.0f moy %3.0f\n", z, gv, gm, mean(vapply(G, sd, 0)), o[1],o[2],o[3],o[4],o[5],o[6],o[7],o[8])) } }
````

## `t10.R`

````r
source("commun.R")
# (a) SMR sans fermeture : table apres marge p = 0,975 contre bornes a 0,95 du moteur
d <- portefeuille(2100, 22555002); r <- constr(d, smr, 401, 22555102); a <- r$age; G <- rente(r$Q,a[1],65,.02)
kl <- fact(r$q,a[1],65,.02,q7(G,.975)); kd <- fact(r$q,a[1],65,.02,q7(G,.025))
cat("ecart relatif max a borne_inf, borne_sup :", max(abs(marge(r$q,kl)/r$v$borne_inf-1)), max(abs(marge(r$q,kd)/r$v$borne_sup-1)), "\n")
r4 <- constr(d, smr, 400, 22555102); G <- rente(r4$Q,a[1],65,.02); kl <- fact(r4$q,a[1],65,.02,q7(G,.975)); cat("B = 400, h non entier : ", max(abs(marge(r4$q,kl)/r4$v$borne_inf-1)), "\n")
# (b) invariances : a_echoir et echu au taux 0, meme facteur ; monotonie en p
Q <- r$Q; e <- rente(Q,a[1],65,0); k1 <- fact(r$q,a[1],65,0,q7(e,.95)); g <- function(l) rente(marge(r$q,exp(l)),a[1],65,0)-1-q7(e-1,.95); cat("k a_echoir / echu au taux 0 :", k1/exp(uniroot(g,c(-5,5),tol=1e-13)$root)-1, "\n")
G <- rente(Q,a[1],65,.02); ks <- vapply(seq(.55,.97,.02), function(p) fact(r$q,a[1],65,.02,q7(G,p)), 0); cat("k decroissant en p :", all(diff(ks) < 0), "\n")
# (c) recoupement asymptotique, D >= 1000
for (z in parse("t7.R")) if (is.call(z) && identical(z[[1]], as.name("<-")) && as.character(z[[2]])[1] %in% c("m","Hc","H","tete")) eval(z)
d <- portefeuille(30000, 22555004); t <- tete(d); s <- system.time(r <- constr(d, smr, 2000, 22555104)); D <- sum(t[,1]); th <- D/sum(t[,2]); sig <- sqrt(sum((t[,1]-th*t[,2])^2))/D
G <- rente(r$Q,a[1],65,.02); for (p in c(.95,.05)) { k <- fact(r$q,a[1],65,.02,q7(G,p)); dl <- sqrt(p*(1-p)/2000); ek <- abs(fact(r$q,a[1],65,.02,q7(G,p+dl))-fact(r$q,a[1],65,.02,q7(G,p-dl)))/2
 cat("D", D, "p", p, "ln k", log(k), " -z sigma", -qnorm(p)*sig, " ecart relatif", log(k)/(-qnorm(p)*sig)-1, " EMC relative", ek/k/(1.645*sig), "\n") }
# (d) cas sans dispersion : grandeur calee sur des ages tous fixes ou duree 1 a echoir
cat("duree 1 a echoir, etendue :", diff(range(rente(r$Q,a[1],65,.02,1))), "\n")
# (e) CPU utilisateur par jeu
for (n in c("quad","denuit_goderniaux","kannisto_k1","kannisto_k2","coale_kisker","poi","smr")) { E <- if (n=="quad") quad else if (n=="poi") poisson_d(1e6,20) else if (n=="smr") smr else c(quad, ferm(n))
 u <- system.time({ dd <- portefeuille(if (n=="smr") 2100 else 12000, 22555003); x <- constr(dd, E, 400, 22555105) }); cat(sprintf("%-18s CPU %.1f s, ecoule %.1f s\n", n, u[[1]]+u[[2]], u[[3]])) }
system("uptime")
````

## `t11.R`

````r
# Lecture B, calage par le moteur : facteur_rente() et dichotomie sur ln k ; temps, residu ; bornes d'existence
source("commun.R"); FR <- tablexp:::facteur_rente; AM <- tablexp:::appliquer_marge
r <- readRDS("jeux/DG_001.rds"); a0 <- r$age[1]
G <- function(q) FR(q, a0, 65, .02, "a_echoir")$valeur[1]
calage <- function(q, cible) { g <- function(s) G(AM(q, exp(s), "intensite")$qx) - cible; b <- 1; while ((g(-b) < 0 || g(b) > 0) && b < 32) b <- 2*b
  if (g(-b) < 0 || g(b) > 0) return(NA); lo <- -b; hi <- b; n <- 0; while (hi-lo > 1e-14 && n < 200) { m <- (lo+hi)/2; if (m<=lo||m>=hi) break; if (g(m) > 0) lo <- m else hi <- m; n <- n+1 }; c(k=exp((lo+hi)/2), iter=n) }
u <- system.time(Gb <- apply(r$Q, 2, G)); cat("ms par replication pour G :", 1000*u[[3]]/ncol(r$Q), "\n")
u <- system.time(for (i in 1:20) z <- calage(r$q, q7(Gb,.95))); cat("calage : ", 1000*u[[3]]/20, "ms ; ", z, " ; uniroot ", fact(r$q,a0,65,.02,q7(Gb,.95)), " residu relatif", G(marge(r$q,z[1]))/q7(Gb,.95)-1, "\n")
cat("sur G chapeau : ln k =", log(calage(r$q, G(r$q))[1]), "\n")
cat("G aux extremes k = e-32, e32 :", G(AM(r$q,exp(-32),"intensite")$qx), G(AM(r$q,exp(32),"intensite")$qx), "\n")
# q = 1 estime avant la fin : cible hors d'atteinte
q <- r$q; q[r$age==80] <- 1; cat("table a q = 1 a 80 ans, cible de la table d'origine :", calage(q, G(r$q)), "\n")
# sensibilite : perturbation relative 1e-11 des Q et de q
set.seed(22555950); e <- max(replicate(20, { Q <- r$Q*(1+1e-11*runif(length(r$Q),-1,1)); qq <- r$q*(1+1e-11*runif(length(r$q),-1,1)); Q[r$Q==1] <- 1; qq[r$q==1] <- 1; abs(calage(qq, q7(apply(Q,2,G),.95))[1]/z[1]-1) })); cat("perturbation 1e-11 -> ecart relatif de k :", e, "\n")
````
