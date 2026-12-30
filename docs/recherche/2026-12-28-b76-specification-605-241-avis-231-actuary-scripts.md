# Scripts de la spécification de #605 et #241 et de l'avis sur #231 (B76, étape (0′) A)

> *Scripts de l'agent `actuary-approfondi` (IA), 28 décembre 2026, versés tels quels par la session.* Ils ont produit les mesures de `docs/recherche/2026-12-28-b76-specification-605-241-avis-231-actuary.md` (R 4.3.3, hors plateforme de référence, code de `af4faee`). Prototypes, avec les chemins du conteneur d'origine : à relire avant tout emploi.

## `plan_605.md`

````text
# Plan du constat #605, écrit avant tout passage
Loi vraie : D_c ~ Poisson(E_c mu_c) indépendants, un segment, année unique.
- brass : logit q_c = a + b lq_c, b = 100 ; glm_reference : ln mu_c = a + b z_c + 0 x_c, b = 100.
- n1 cellules ordinaires, âges (90 - n1 + 1):90, mu_c = exp(-10 + 0,1 age) ; lq_c (z_c) déduit de la loi.
- k0 cellules poussées, âges juste en dessous : lq (z) tel que eta vrai = -1000 (type N, nulles en double),
  -745,13 (type F, frontière) ou -40 (type T, attendu ~1e-15, non nul en double).
- régime G : A_c = 100 dans chaque cellule ordinaire ; régime M : E_c constante, somme des A_c = 5 n1.
Scénarios : méthode (2) x n1 (10, 40) x régime (G, M) x [k0 = 0 ; N : 1, 5, 20 ; T : 5, 20] = 48 ; plus F, k0 = 5, régime G, n1 = 10 et 40, 2 méthodes = 4. Total 52.
R = 10 000 jeux par scénario, FIXE : aucune prolongation, aucun ajout ni retrait de scénario après lecture.
Graine du scénario s : 22550000 + s. Grandeurs : taux de rejet de X2 et G2 (p asymptotique < 5 % et < 1 %)
sous (a) ddl = n - p, (b) ddl = n - p - k0_obs ; idem sous T où k0_obs = 0 ;
signes (p_exacte), suites (p_exacte), Wilcoxon (p_asymptotique) au seuil de 5 %, cellules nulles classées
« zéro » (actuel) ou « négatif ». EMC = sqrt(p(1-p)/R) : 0,22 point à 5 %, 0,10 à 1 %.
Lecture fixée d'avance : conservateur si taux + 3 EMC < nominal ; compatible si |taux - nominal| <= 3 EMC ; libéral si taux - 3 EMC > nominal.
Jeux refusés (non-convergence, moins de p cellules à D > 0 de rang p) : écartés et comptés.

# Amendement, après un essai à 100 jeux (essai605.csv, graines 22550001 à 22550052), avant le passage
- glm_reference : z et x étaient colinéaires (loi de Gompertz), tous les jeux refusés. Loi des cellules ordinaires :
  mu = exp(-10 + 0,1 age + 0,5 sin(age)), pour les deux méthodes.
- type N : eta vrai = -3000 (au lieu de -1000), pour que les cellules restent nulles dans presque tous les jeux.
- graine du scénario s : 22550100 + s. Le reste du plan est inchangé (R = 10 000, fixe).
````

## `sim605.R`

````r
.libPaths(c("/tmp/claude-0/s/219263343702/scratchpad/actuary_b76_spec_A/lib", .libPaths()))
T_ <- asNamespace("tablexp"); a_ <- commandArgs(TRUE); R <- as.integer(a_[1]); out <- a_[2]
g <- expand.grid(cel=c("0/0","N/1","N/5","N/20","T/5","T/20"), regime=c("G","M"), n1=c(10,40), met=c("brass","glm_reference"), stringsAsFactors=FALSE)
g <- rbind(g, expand.grid(cel="F/5", regime="G", n1=c(10,40), met=c("brass","glm_reference"), stringsAsFactors=FALSE))
if (length(a_)>2) g <- g[eval(parse(text=a_[3])),]
B <- 100
construire <- function(s) {
  k0 <- as.integer(sub(".*/","",s$cel)); ty <- sub("/.*","",s$cel); n1 <- s$n1
  ages <- (90-n1-k0+1):90; reg <- ages > 90-n1; mu <- numeric(length(ages))
  mu[reg] <- exp(-10+0.1*ages[reg]+0.5*sin(ages[reg]))
  brass <- s$met=="brass"
  f <- if (brass) function(m) log(expm1(m)) else log
  ec <- f(mu[reg]); a <- mean(ec) + 100*1    # lq moyen des cellules ordinaires = -1
  lq <- numeric(length(ages)); lq[reg] <- (ec-a)/B
  eta0 <- c(N=-3000,F=-745.13,T=-40)[ty]
  if (k0) { e0 <- eta0 - if (ty=="F") 0 else 0.01*seq_len(k0); lq[!reg] <- (e0-a)/B; mu[!reg] <- if(brass) log1p(exp(e0)) else exp(e0) }
  E <- numeric(length(ages)); if (s$regime=="G") E[reg] <- 100/mu[reg] else E[reg] <- 5*n1/sum(mu[reg])
  E[!reg] <- if (s$regime=="G") max(E) else E[reg][1]
  list(ages=ages, reg=reg, mu=mu, lq=lq, E=E, k0=k0, brass=brass)
}
ajuster <- function(j, D) {
  if (j$brass) { X <- cbind(1, j$lq); p <- 2L } else { X <- cbind(1,j$lq,j$ages); p <- 3L }
  if (T_$rang_plan_positionnement(X[D>0,,drop=FALSE]) < p) return(NULL)
  f <- if (j$brass) T_$ajuster_poisson_lien(X, j$E, D, T_$LIENS_POSITIONNEMENT$brass, c(0,1))
       else { mt <- exp(j$lq); T_$ajuster_glm_reference(j$lq, j$ages, j$E, D, sum(D)/sum(j$E*mt)) }
  if (!isTRUE(f$convergence)) return(NULL); f$p <- p; f }
tests <- function(sg, d) {
  np <- sum(sg>0); nm <- sum(sg<0); n <- np+nm
  ps <- min(1, 2*min(pbinom(np,n,.5), pbinom(np-1,n,.5,lower.tail=FALSE)))
  s <- sg[sg!=0]; r <- 1+sum(s[-1]!=s[-n]); pr <- min(1,sum(T_$loi_runs(np,nm)[seq_len(r+1)]))
  w <- T_$wilcoxon_rangs(d); pw <- min(1,2*min(pnorm(w$z),pnorm(w$z,lower.tail=FALSE)))
  c(ps,pr,pw) }
un <- function(j, D) {
  f <- ajuster(j, D); if (is.null(f)) return(rep(NA_real_, 12))
  A <- f$attendus; n <- length(D); nul <- A==0 & D==0
  st <- T_$statistiques_test(matrix(D,ncol=1), A, j$E, f$mu, rep(1L,n))
  k <- sum(nul); da <- n-f$p; db <- da-k
  sg <- T_$signe_residu(D-A, A); d <- D/j$E-f$mu; d[sg==0] <- 0
  z <- tests(sg,d); sg2 <- sg; sg2[nul] <- -1; d2 <- d; if(k) d2[nul] <- -1e-300*(1+seq_len(k)/100)
  z2 <- if (k) tests(sg2,d2) else z
  c(pchisq(st$khi2,da,lower.tail=FALSE), pchisq(st$deviance,da,lower.tail=FALSE),
    if(db>0) pchisq(st$khi2,db,lower.tail=FALSE) else NA, if(db>0) pchisq(st$deviance,db,lower.tail=FALSE) else NA, k, st$khi2, z, z2) }
if (sys.nframe()==0) { res <- list()
for (i in seq_len(nrow(g))) { s <- g[i,]; id <- as.integer(rownames(g)[i]); j <- construire(s)
  t0 <- proc.time()[3]
  m <- T_$sous_graine(22550100L+id, vapply(seq_len(R), function(r) un(j, as.numeric(rpois(length(j$E), j$E*j$mu))), numeric(12)))
  ok <- !is.na(m[1,]); m <- m[,ok,drop=FALSE]; tx <- function(l,a) mean(m[l,]<a)
  res[[i]] <- data.frame(id, s, jeux=sum(ok), k0_moy=mean(m[5,]), k0_min=min(m[5,]), k0_max=max(m[5,]), X2_moy=mean(m[6,]),
    X2a_5=tx(1,.05),G2a_5=tx(2,.05),X2b_5=tx(3,.05),G2b_5=tx(4,.05),X2a_1=tx(1,.01),G2a_1=tx(2,.01),X2b_1=tx(3,.01),G2b_1=tx(4,.01),
    sig_z=tx(7,.05),run_z=tx(8,.05),wil_z=tx(9,.05),sig_n=tx(10,.05),run_n=tx(11,.05),wil_n=tx(12,.05), Amin=min((j$E*j$mu)[j$reg]), sec=proc.time()[3]-t0)
  write.csv(do.call(rbind,res), out, row.names=FALSE) } }
````

## `controle605.R`

````r
source("sim605.R"); n <- 0; mx <- 0
for (id in c(1,3,10,17,27,34,41,49)) { s <- g[id,]; j <- construire(s); set.seed(22553000+id, kind="Mersenne-Twister", normal.kind="Inversion", sample.kind="Rejection")
 for (r in 1:15) { D <- as.numeric(rpois(length(j$E), j$E*j$mu)); u <- un(j,D); if (is.na(u[1])) next
  q <- if (j$brass) plogis(j$lq) else -expm1(-exp(j$lq))
  t_ <- tablexp::table_reference(data.frame(age=j$ages, sexe="ensemble", qx=q), "N","importee","test")
  e <- data.frame(age=j$ages, exposition_jours=0, exposition_centrale=j$E, evenements=as.integer(D), sorties_concurrentes=0L)
  pl <- range(j$ages)
  p <- tryCatch(T_$calculer_positionnement(exposition=e, segmentation=character(0), par_annee=FALSE, convention="dernier_anniversaire", table=t_, table_reference="t", methode=s$met, plage_ages=pl, niveau=.95, etat_de="tete"), refus_tablexp=function(e) {message(e$motif); NULL}); if (is.null(p)) next
  v <- T_$calculer_validation(e, character(0), FALSE, "dernier_anniversaire", t_, "t", "positionnee", pl, pl[1], .95, 99, 7L, p, NULL, NULL, "tete")
  st <- v$resultat$statistiques; w <- st$valeur[match(c("khi2_pearson/p_asymptotique","deviance/p_asymptotique","signes/p_exacte","runs/p_exacte","wilcoxon/p_asymptotique"), paste(st$statistique,st$grandeur,sep="/"))]
  n <- n+1; mx <- max(mx, abs(w - u[c(1,2,7,8,9)])) } }
cat("jeux comparés", n, "écart absolu maximal des cinq p", mx, "\n")
````

## `res605.csv`

````text
"id","cel","regime","n1","met","jeux","k0_moy","k0_min","k0_max","X2_moy","X2a_5","G2a_5","X2b_5","G2b_5","X2a_1","G2a_1","X2b_1","G2b_1","sig_z","run_z","wil_z","sig_n","run_n","wil_n","Amin","sec"
1,"0/0","G",10,"brass",10000,0,0,0,7.93495545282155,0.0494,0.0497,0.0494,0.0497,0.0089,0.0093,0.0089,0.0093,1e-04,0.0433,0,1e-04,0.0433,0,100,11.207
2,"N/1","G",10,"brass",10000,1,1,1,7.97960430978686,0.0313,0.0322,0.0507,0.0522,0.0053,0.0056,0.0092,0.0088,0,0.0458,0,0,0.0271,0,100,22.813
3,"N/5","G",10,"brass",10000,5,5,5,8.05159547609536,0.005,0.0053,0.0493,0.0493,8e-04,9e-04,0.011,0.011,0,0.0442,0,0.0541,0.0697,3e-04,100,12.445
4,"N/20","G",10,"brass",10000,20,20,20,8.00439190618494,0,0,0.0504,0.0509,0,0,0.0112,0.0119,0,0.0415,0,1,0.4528,0.7258,100,11.339
5,"T/5","G",10,"brass",10000,0,0,0,7.91269613803348,0.0032,0.0035,0.0032,0.0035,6e-04,4e-04,6e-04,4e-04,0.0541,0.0713,1e-04,0.0541,0.0713,1e-04,100,14.239
6,"T/20","G",10,"brass",10000,0,0,0,7.94885798043623,0,0,0,0,0,0,0,0,1,0.4554,0.7234,1,0.4554,0.7234,100,16.528
7,"0/0","M",10,"brass",10000,0,0,0,8.03645225091053,0.0461,0.0737,0.0461,0.0737,0.01,0.0159,0.01,0.0159,0,0.0322,0,0,0.0322,0,1.93257516059639,9.38000000000001
8,"N/1","M",10,"brass",10000,0.9938,0,1,8.00439043242282,0.0308,0.0485,0.0513,0.0752,0.0045,0.0094,0.0089,0.0166,0,0.0305,0,0,0.0161,0,1.93257516059639,10.8
9,"N/5","M",10,"brass",10000,4.977,0,5,8.05023576574732,0.0042,0.0064,0.046,0.0715,9e-04,8e-04,0.009,0.0171,4e-04,0.0326,0,0.0801,0.058,3e-04,1.93257516059639,12.998
10,"N/20","M",10,"brass",10000,19.898,0,20,7.95832991520102,0,0,0.0442,0.0701,0,0,0.0088,0.0152,0.0051,0.0359,0.0037,1,0.4177,0.7893,1.93257516059639,13.092
11,"T/5","M",10,"brass",10000,0,0,0,8.03202151542143,0.0045,0.0066,0.0045,0.0066,4e-04,6e-04,4e-04,6e-04,0.0807,0.055,1e-04,0.0807,0.055,1e-04,1.93257516059639,16.398
12,"T/20","M",10,"brass",10000,0,0,0,7.99816429583347,0,0,0,0,0,0,0,0,1,0.4056,0.7906,1,0.4056,0.7906,1.93257516059639,20.781
13,"0/0","G",40,"brass",10000,0,0,0,38.0036783102602,0.0505,0.0516,0.0505,0.0516,0.0092,0.0088,0.0092,0.0088,6e-04,0.0317,0,6e-04,0.0317,0,100,21.087
14,"N/1","G",40,"brass",10000,1,1,1,38.0514613531643,0.0374,0.0383,0.0475,0.0495,0.0088,0.0087,0.0102,0.0107,5e-04,0.0321,0,2e-04,0.0246,0,100,18.017
15,"N/5","G",40,"brass",10000,5,5,5,37.9167979398186,0.0127,0.0136,0.0452,0.0452,0.0025,0.0027,0.0088,0.0088,6e-04,0.0325,0,0.0132,0.0797,0,100,16.267
16,"N/20","G",40,"brass",10000,20,20,20,38.0889194294802,0,0,0.0493,0.0508,0,0,0.0106,0.0114,5e-04,0.0313,0,0.8281,0.4556,0.0085,100,16.208
17,"T/5","G",40,"brass",10000,0,0,0,38.0117875149701,0.0166,0.0163,0.0166,0.0163,0.0027,0.0024,0.0027,0.0024,0.0135,0.0809,0,0.0135,0.0809,0,100,20.836
18,"T/20","G",40,"brass",10000,0,0,0,38.2535991606618,2e-04,3e-04,2e-04,3e-04,0,0,0,0,0.8179,0.4617,0.0111,0.8179,0.4617,0.0111,100,26.485
19,"0/0","M",40,"brass",10000,0,0,0,37.798523047485,0.0545,0.0712,0.0545,0.0712,0.0141,0.0121,0.0141,0.0121,0.0111,0.0357,1e-04,0.0111,0.0357,1e-04,0.318360084828838,13.859
20,"N/1","M",40,"brass",10000,1,1,1,37.8172639775587,0.0432,0.05,0.0533,0.0637,0.0103,0.0075,0.013,0.0115,0.0088,0.0327,0,0.0088,0.0266,0,0.318360084828838,21.204
21,"N/5","M",40,"brass",10000,5,5,5,37.9741241270421,0.0222,0.0197,0.0578,0.0708,0.0063,0.0024,0.0149,0.0121,0.0123,0.0353,0,0.1064,0.0734,1e-04,0.318360084828838,26.575
22,"N/20","M",40,"brass",10000,20,20,20,37.9290748934002,7e-04,3e-04,0.0573,0.0682,3e-04,1e-04,0.0131,0.0125,0.0103,0.0347,0,0.9703,0.3693,0.0472,0.318360084828838,23.049
23,"T/5","M",40,"brass",10000,0,0,0,37.8048662045466,0.019,0.0181,0.019,0.0181,0.0046,0.0021,0.0046,0.0021,0.1026,0.0706,0,0.1026,0.0706,0,0.318360084828838,21.33
24,"T/20","M",40,"brass",10000,0,0,0,37.9576303641731,0.0011,2e-04,0.0011,2e-04,3e-04,0,3e-04,0,0.9671,0.364,0.049,0.9671,0.364,0.049,0.318360084828838,19.236
25,"0/0","G",10,"glm_reference",10000,0,0,0,6.94771357366719,0.0457,0.0462,0.0457,0.0462,0.0093,0.0096,0.0093,0.0096,0,0.0164,0,0,0.0164,0,100,10.6559999999999
26,"N/1","G",10,"glm_reference",10000,1,1,1,7.02910783843474,0.0312,0.0314,0.0509,0.052,0.0058,0.0064,0.0098,0.0108,0,0.0139,0,0,0.0076,0,100,17.831
27,"N/5","G",10,"glm_reference",10000,5,5,5,6.99708109096435,0.0029,0.0031,0.0492,0.0491,4e-04,4e-04,0.0086,0.0088,0,0.0151,0,0.0482,0.0281,2e-04,100,16.12
28,"N/20","G",10,"glm_reference",10000,20,20,20,6.98094307146306,0,0,0.0501,0.0498,0,0,0.0108,0.0106,0,0.0143,0,1,0.3479,0.7183,100,20.975
29,"T/5","G",10,"glm_reference",10000,0,0,0,6.97614776918518,0.0034,0.0034,0.0034,0.0034,3e-04,3e-04,3e-04,3e-04,0.0524,0.0286,0,0.0524,0.0286,0,100,22.54
30,"T/20","G",10,"glm_reference",10000,0,0,0,7.02683037645412,0,0,0,0,0,0,0,0,1,0.3491,0.7212,1,0.3491,0.7212,100,25.176
31,"0/0","M",10,"glm_reference",10000,0,0,0,7.04962768360011,0.0455,0.0726,0.0455,0.0726,0.0093,0.015,0.0093,0.015,0,0.0067,0,0,0.0067,0,1.93257516059639,16.164
32,"N/1","M",10,"glm_reference",10000,0.9555,0,1,7.08777544805906,0.0293,0.0491,0.0491,0.0768,0.006,0.0109,0.0108,0.0195,0,0.0075,0,0,0.0033,0,1.93257516059639,14.8920000000001
33,"N/5","M",10,"glm_reference",10000,4.7561,0,5,7.00584754493363,0.0033,0.0058,0.0444,0.0702,3e-04,6e-04,0.0081,0.0159,0.0036,0.0079,0,0.0646,0.0168,0,1.93257516059639,18.1709999999999
34,"N/20","M",10,"glm_reference",10000,19.0383,0,20,7.02823487770412,0,0,0.0432,0.0723,0,0,0.0076,0.0161,0.0482,0.022,0.0382,1,0.3108,0.7766,1.93257516059639,19.84
35,"T/5","M",10,"glm_reference",10000,0,0,0,6.96229448752969,0.0044,0.0079,0.0044,0.0079,9e-04,0.0015,9e-04,0.0015,0.0658,0.0174,1e-04,0.0658,0.0174,1e-04,1.93257516059639,25.999
36,"T/20","M",10,"glm_reference",10000,0,0,0,7.08923075840285,0,0,0,0,0,0,0,0,1,0.3102,0.7781,1,0.3102,0.7781,1.93257516059639,28.928
37,"0/0","G",40,"glm_reference",10000,0,0,0,36.8785691357377,0.0491,0.0496,0.0491,0.0496,0.0084,0.0095,0.0084,0.0095,4e-04,0.0276,0,4e-04,0.0276,0,100,30.62
38,"N/1","G",40,"glm_reference",10000,1,1,1,37.0268251306691,0.0383,0.0389,0.0494,0.0508,0.0079,0.0082,0.0109,0.011,7e-04,0.0266,0,4e-04,0.0202,0,100,29.975
39,"N/5","G",40,"glm_reference",10000,5,5,5,37.0873387800982,0.0159,0.0157,0.0508,0.0522,0.0023,0.0022,0.0107,0.0105,4e-04,0.0304,0,0.0126,0.0735,0,100,24.8439999999999
40,"N/20","G",40,"glm_reference",10000,20,20,20,37.1050345886668,4e-04,4e-04,0.0496,0.0511,0,0,0.0098,0.01,5e-04,0.0272,0,0.8161,0.4398,0.0099,100,33.672
41,"T/5","G",40,"glm_reference",10000,0,0,0,37.0921971426293,0.0159,0.0161,0.0159,0.0161,0.003,0.003,0.003,0.003,0.0129,0.0727,0,0.0129,0.0727,0,100,37.2
42,"T/20","G",40,"glm_reference",10000,0,0,0,36.986396583736,4e-04,4e-04,4e-04,4e-04,1e-04,1e-04,1e-04,1e-04,0.8275,0.4321,0.0092,0.8275,0.4321,0.0092,100,34.234
43,"0/0","M",40,"glm_reference",10000,0,0,0,36.9769170776294,0.0557,0.07,0.0557,0.07,0.0169,0.0134,0.0169,0.0134,0.008,0.0325,0,0.008,0.0325,0,0.318360084828838,23.706
44,"N/1","M",40,"glm_reference",10000,0.9999,0,1,36.9245099892621,0.0439,0.0526,0.0552,0.067,0.0109,0.0103,0.0134,0.0143,0.008,0.0336,0,0.008,0.0293,0,0.318360084828838,24.264
45,"N/5","M",40,"glm_reference",10000,5,5,5,36.9086925342414,0.0184,0.0191,0.0528,0.0664,0.004,0.0025,0.0127,0.0124,0.0078,0.0289,1e-04,0.0882,0.0657,1e-04,0.318360084828838,25.0939999999999
46,"N/20","M",40,"glm_reference",10000,19.998,0,20,36.8502937844994,3e-04,1e-04,0.0522,0.0665,0,0,0.0115,0.0122,0.009,0.0309,0,0.9648,0.3424,0.0422,0.318360084828838,27.961
47,"T/5","M",40,"glm_reference",10000,0,0,0,37.0829026499999,0.0212,0.0215,0.0212,0.0215,0.0063,0.0035,0.0063,0.0035,0.0935,0.0644,0,0.0935,0.0644,0,0.318360084828838,25.0170000000001
48,"T/20","M",40,"glm_reference",10000,0,0,0,36.9706966443817,0.0012,5e-04,0.0012,5e-04,3e-04,0,3e-04,0,0.9634,0.3497,0.042,0.9634,0.3497,0.042,0.318360084828838,26.255
49,"F/5","G",10,"brass",10000,2.446,0,5,7.99608847959262,0.0041,0.0038,0.0251,0.025,1e-04,2e-04,0.0045,0.0048,0.0289,0.0563,2e-04,0.0575,0.0698,3e-04,100,26.264
50,"F/5","G",40,"brass",10000,2.4555,0,5,37.8277247357111,0.0139,0.0146,0.0317,0.0323,0.0018,0.0018,0.0054,0.0059,0.0078,0.0572,0,0.0136,0.082,0,100,29.9680000000001
51,"F/5","G",10,"glm_reference",10000,2.5073,0,5,7.01706586859712,0.0037,0.0037,0.0268,0.027,7e-04,8e-04,0.0039,0.0041,0.0265,0.0213,0,0.0541,0.027,0,100,21.9480000000001
52,"F/5","G",40,"glm_reference",10000,2.4774,0,5,36.9716247178153,0.0163,0.0161,0.0345,0.0348,0.0023,0.0021,0.0076,0.0073,0.0062,0.0499,0,0.0114,0.0714,0,100,30.3419999999999
````

## `plan_241.md`

````text
# Plan du constat #241, écrit avant le passage
Loi vraie : mu_x = 0,002 exp(0,08 (x - 40)), H et F (F : 60 %), âges 40 à 60 ; E^c = exposition du jeu de tests (environ 1000 par cellule) x 10,
tenue pour fixe ; D ~ Poisson(E^c mu) ; E^i = E^c + D/2. Construction entière par construire_table(), relation lissee.
Configurations : wh_quadratique z = 3, 4 âges exposés (40, 45, 52, 60) ; wh_quadratique z = 2, 21 âges ; wh_poisson z = 2, 21 âges, lambda déclaré.
h (ou lambda) : 1e-8 (1e-6 sous poisson), puis grille ; voir le script. R = 1000 jeux par point, FIXE, aucune prolongation ni ajout.
Graines : 22551000 + indice du point. Grandeurs : ddl moyen, min, max ; part de jeux à ddl < 1 ; taux de rejet à 5 % et 1 % de X2, G2, signes (p_exacte), suites (p_exacte).
EMC : 0,7 point à 5 %, 0,3 à 1 %. Lecture : libéral si taux - 3 EMC > nominal ; conservateur si taux + 3 EMC < nominal.
Un refus du moteur est compté et écarté.
Amendement avant le passage (essai à 2 jeux) : R = 500 au lieu de 1000 (coût 0,1 s par construction ; EMC 1,0 point à 5 %, 0,45 à 1 %) ; estimateur brut poisson ajouté sous wh_poisson.
````

## `base241.R`

````r
.libPaths(c("/tmp/claude-0/s/219263343702/scratchpad/actuary_b76_spec_A/lib", .libPaths())); library(tablexp)
l <- readLines("src/tests/unitaires/test_validation_lissee.R"); i0 <- grep("^D_ <- as.Date", l); i1 <- grep("^avec <- function", l)
eval(parse(text=l[i0:(i1-1)]))
L3 <- modifyList(LISSAGE, list(ordre_difference = 3))
garder <- function(j, g) { j$evenements[!g] <- 0; j$exposition_initiale[!g] <- 0; j$exposition_centrale[!g] <- 0; j }
````

## `sim241.R`

````r
source("base241.R"); a_ <- commandArgs(TRUE); R <- as.integer(a_[1])
G <- rbind(data.frame(m="wh_quadratique", z=3, ag="4", h=c(1e-8,1e-2,1,10,100,1e3,1e5)),
           data.frame(m="wh_quadratique", z=2, ag="21", h=c(1e-8,1e-4,1e-2,1,100,1e4,1e6)),
           data.frame(m="wh_poisson", z=2, ag="21", h=c(1e-6,1e-2,1,100,1e4)))
mu <- rep(c(1,.6), each=21)*0.002*exp(.08*(rep(AGES,2)-40)); Ec <- 10*JEU$exposition_centrale
res <- list()
for (i in seq_len(nrow(G))) { g <- G[i,]; t0 <- proc.time()[3]
 g_ <- if (g$ag=="4") JEU$age %in% c(40,45,52,60) else rep(TRUE,42)
 li <- if (g$m=="wh_quadratique") modifyList(LISSAGE, list(ordre_difference=g$z, parametre_lissage=g$h)) else
   list(methode="wh_poisson", plage_ages=c(40,60), ordre_difference=g$z, critere_lissage="declare", niveau=0.95, parametre_lissage=g$h)
 pl <- plan_l(lissage=li); if (g$m=="wh_poisson") pl$etapes$brut$estimateurs <- "poisson"
 Ds <- tablexp:::sous_graine(22551000L+i, matrix(rpois(42*R, Ec*mu), 42))
 v <- vapply(seq_len(R), function(r) { j <- JEU; j$evenements <- as.double(Ds[,r]); j$exposition_centrale <- Ec; j$exposition_initiale <- Ec+Ds[,r]/2
   x <- tryCatch(construire_table(garder(j,g_), ROLES, pl), refus_tablexp=function(e) {if(r==1) message(conditionMessage(e)); NULL}); if (is.null(x)) return(rep(NA_real_,6))
   valeur(x$etapes$validation$resultat$statistiques, c("khi2_pearson/ddl","khi2_pearson/statistique","khi2_pearson/p_asymptotique","deviance/p_asymptotique","signes/p_exacte","runs/p_exacte")) }, numeric(6))
 ok <- !is.na(v[1,]); v <- v[,ok,drop=FALSE]; tx <- function(l,a) mean(v[l,]<a, na.rm=TRUE)
 res[[i]] <- data.frame(g, jeux=sum(ok), ddl=mean(v[1,]), ddl_min=min(v[1,]), ddl_max=max(v[1,]), sous1=mean(v[1,]<1), X2=mean(v[2,]), X2_5=tx(3,.05), G2_5=tx(4,.05), X2_1=tx(3,.01), G2_1=tx(4,.01), sig=tx(5,.05), run=tx(6,.05), sec=proc.time()[3]-t0)
 write.csv(do.call(rbind,res), a_[2], row.names=FALSE) }
````

## `signes241.R`

````r
source("base241.R")
f <- function(j, z, h, nom) { x <- construire_table(j, ROLES, plan_l(lissage=modifyList(L3, list(ordre_difference=z, parametre_lissage=h)))); st <- x$etapes$validation$resultat$statistiques; k <- paste(st$statistique, st$grandeur, sep="/")
 i <- match(c("khi2_pearson/ddl","khi2_pearson/p_asymptotique","signes/positifs","signes/negatifs","signes/p_exacte","runs/p_exacte","wilcoxon/p_asymptotique"),k)
 cat(nom, "|", sprintf("%.3g", st$valeur[i]), "|", st$etat[i[5]], "\n") }
f(garder(JEU, JEU$age %in% c(40,48,60)),3,1e3,"interpolation exacte, 3 cellules x 2")
f(garder(JEU, JEU$age %in% c(40,45,52,60)),4,1e3,"interpolation exacte, 4 cellules x 2")
f(garder(JEU, JEU$age %in% c(40,45,52,60)),3,1e-8,"cas de l'issue")
f(JEU,3,1e-8,"42 cellules, h 1e-8"); f(JEU,3,1e-6,"42 cellules, h 1e-6"); f(JEU,3,1e-5,"42 cellules, h 1e-5"); f(JEU,3,1e-4,"42 cellules, h 1e-4"); f(JEU,3,1e-3,"42 cellules, h 1e-3")
````

## `exact241.R`

````r
# Cas gaussien linéaire : X2 = somme eps_j^2 Z_j^2, ddl nu = somme eps_j, eps_j valeurs propres de I - H
niv1 <- function(nu, al) 2*pnorm(-sqrt(qchisq(al, nu, lower.tail=FALSE))/nu)
nivm <- function(nu, al, m) pchisq(qchisq(al, nu, lower.tail=FALSE)/(nu/m)^2, m, lower.tail=FALSE)
cat("niveau réel, une valeur propre eps = nu\n"); for (nu in c(1,.5,.2,.1,.05,.03,.02,.015,.01,.005,.002,.001,1e-4,1e-6)) cat(sprintf("%-7g", nu), sprintf("%9.3g", sapply(c(.1,.05,.01,.001), function(a) niv1(nu,a))), "| m=2", sprintf("%9.3g", sapply(c(.05,.01), function(a) nivm(nu,a,2))), "\n")
cat("nu* : niveau réel = niveau nominal (nu < 1)\n"); for (a in c(.2,.1,.05,.01,.005,.001)) cat(a, sprintf("%.5g", uniroot(function(n) niv1(n,a)-a, c(a/200,.6), tol=1e-10)$root), " m=2:", sprintf("%.5g", uniroot(function(n) nivm(n,a,2)-a, c(a/200,.6), tol=1e-10)$root), "\n")
# sup sur les configurations pour nu >= 1 et < 1 : Imhof
imh <- function(q, l) { q <- q/max(l); l <- l/max(l); l <- l[l>1e-8]; f <- function(u) sin(.5*rowSums(atan(outer(u,l)))-.5*q*u)/(u*exp(.25*rowSums(log1p(outer(u^2,l^2))))); .5+integrate(f,0,Inf,subdivisions=500,rel.tol=1e-6,stop.on.error=FALSE)$value/pi }
stopifnot(abs(imh(3.841459,c(1,1e-9))-.05)<1e-3, abs(imh(5.99,c(1,1))-exp(-2.995))<1e-4)
set.seed(22554000, kind="Mersenne-Twister", normal.kind="Inversion", sample.kind="Rejection")
cat("max du niveau réel sur 150 configurations tirées (5 pour cent et 1 pour cent), eps_j <= 1\n")
for (nu in c(.02,.05,.1,.5,1,1.05,1.2,1.5,2,3,5)) { mx <- c(0,0)
 for (i in 1:150) { m <- sample(max(2,ceiling(nu)+1):(ceiling(nu)+8),1); w <- rgamma(m, 10^runif(1,-1.5,1)); e <- nu*w/sum(w); for(z in 1:200){ if(max(e)<=1) break; ex <- sum(pmax(e-1,0)); e <- pmin(e,1); r <- e<1; e[r] <- e[r]+ex*(1-e[r])/sum(1-e[r])}
  mx <- pmax(mx, sapply(c(.05,.01), function(a) tryCatch(imh(qchisq(a,nu,lower.tail=FALSE), e^2), error=function(x) 0))) }
 base <- c(rep(1,floor(nu)), nu-floor(nu)); b <- sapply(c(.05,.01), function(a) imh(qchisq(a,nu,lower.tail=FALSE), if (sum(base>1e-12)>1) base^2 else c(base[base>1e-12]^2,1e-9)))
 cat(sprintf("%-5g tirées %.4f %.4f ; extrême (uns + reste) %.4f %.4f\n", nu, mx[1],mx[2],b[1],b[2])) }
````

## `conf241.R`

````r
set.seed(22554001, kind="Mersenne-Twister", normal.kind="Inversion", sample.kind="Rejection")
N <- 4e5; Z2 <- matrix(rnorm(N*12)^2, N)
cfg <- function(nu) { m <- sample(max(2,ceiling(nu)+1):12,1); w <- rgamma(m,10^runif(1,-1.5,1)); e <- nu*w/sum(w); for(z in 1:300){ if(max(e)<=1) break; ex <- sum(pmax(e-1,0)); e <- pmin(e,1); r <- e<1; e[r] <- e[r]+ex*(1-e[r])/sum(1-e[r])}; e }
al <- c(.1,.05,.01)
for (nu in c(.05,.1,.2,.5,1,1.05,1.2,1.5,2,3,5)) { q <- qchisq(al,nu,lower.tail=FALSE)
 L <- replicate(60, { e <- cfg(nu); s <- drop(Z2[,seq_along(e)]%*%e^2); colMeans(outer(s,q,">")) })
 cat(sprintf("%-5g max sur 60 configurations : 10%% %.4f ; 5%% %.4f ; 1%% %.4f\n", nu, max(L[1,]),max(L[2,]),max(L[3,]))) }
````

## `res241.csv`

````text
"m","z","ag","h","jeux","ddl","ddl_min","ddl_max","sous1","X2","X2_5","G2_5","X2_1","G2_1","sig","run","sec"
"wh_quadratique",3,"4",1e-08,500,5.74612002424146e-11,5.74411629372662e-11,5.74784664308936e-11,1,7.23415440656569e-09,1,1,1,1,1,0,42.147
"wh_quadratique",3,"4",0.01,500,5.74601687541367e-05,5.74457329882705e-05,5.74790586416185e-05,1,8.81009141027714e-09,1,1,1,1,0.008,0,46.769
"wh_quadratique",3,"4",1,500,0.00572971998840687,0.00572838792957242,0.00573109342651712,1,1.82765809426218e-05,1,1,0,0,0,0,34.24
"wh_quadratique",3,"4",10,500,0.0558572827934368,0.0558434456915249,0.0558694766693231,1,0.00186698599565597,0,0,0,0,0,0,43.502
"wh_quadratique",3,"4",100,500,0.446373486751188,0.44627635903522,0.446460537039412,1,0.113571714823068,0,0,0,0,0,0,47.906
"wh_quadratique",3,"4",1000,500,1.48361455550713,1.48349780674896,1.48371025674542,0,1.32049432081355,0.024,0.024,0,0,0,0,48.256
"wh_quadratique",3,"4",1e+05,500,1.99306300902826,1.99306092219675,1.9930647796482,0,2.48812752156296,0.09,0.092,0.02,0.02,0,0,51.563
"wh_quadratique",2,"21",1e-08,500,2.28765882616244e-06,2.28754905151618e-06,2.28776472965819e-06,1,2.08385429865086e-08,1,1,1,1,1,0,58.798
"wh_quadratique",2,"21",1e-04,500,0.0228505258773268,0.0228492371504174,0.0228516063470039,1,2.81019098470819e-05,0,0,0,0,0,0,64.182
"wh_quadratique",2,"21",0.01,500,2.05633483051963,2.05625967700924,2.05642166378718,0,0.216537733210752,0,0,0,0,0,0,67.185
"wh_quadratique",2,"21",1,500,24.0043533042878,24.0043065306564,24.0044074882826,0,19.5547543696521,0.01,0.01,0,0,0,0,61.415
"wh_quadratique",2,"21",100,500,35.27189374666,35.2717516475467,35.2719922959617,0,34.7158129031894,0.036,0.04,0.008,0.01,0.002,0.004,53.351
"wh_quadratique",2,"21",10000,500,37.9102872059371,37.910274504065,37.9103003297768,0,61.2011773490896,0.668,0.614,0.462,0.39,0,0.198,52.0640000000001
"wh_quadratique",2,"21",1e+06,500,37.9990737813559,37.9990736526404,37.9990739075739,0,63.3622972538424,0.722,0.68,0.518,0.458,0,0.274,55.4449999999999
"wh_poisson",2,"21",1e-06,500,8.05128338170391e-06,7.19994613262998e-06,9.587779800313e-06,1,4.57550044880998e-12,1,1,1,1,0,0,61.398
"wh_poisson",2,"21",0.01,500,0.0794494567749325,0.0689025623854036,0.094449596992348,1,0.000404331315355618,0,0,0,0,0,0,58.201
"wh_poisson",2,"21",1,500,5.52927418937175,5.1827596041752,6.11398901079222,0,1.5904608986786,0,0,0,0,0,0,42.288
"wh_poisson",2,"21",100,500,28.1499405420501,27.8978150353109,28.4251323273853,0,25.0992659015358,0.016,0.016,0,0,0.002,0,33.5409999999999
"wh_poisson",2,"21",10000,500,36.4229459598069,36.3419694324432,36.5056068739587,0,35.3149239621417,0.026,0.036,0,0,0,0.014,30.4349999999999
````

## `plan_231.md`

````text
# Prototype #231, plan écrit avant le passage (prototype, hors package ; aucun chiffre destiné à un texte de statut)
Un segment (H du constat #241), 21 âges, wh_quadratique z = 2, pondération exposition, h déclaré : 1e-8, 1e-4, 1e-2, 1, 100, 1e4.
Lisseur : tablexp:::lisser_quadratique (contrôle) et sa forme matricielle ; D ~ Poisson(E^c mu) ; E^i = E^c + D/2 dans chaque tirage.
p_boot : B = 199 tirages D* ~ Poisson(E^c mu_lissé), relissés au même h ; p = (1 + #{X2* >= X2}) / 200. p_khi2 : khi-deux à n - trace.
R = 1000 jeux par h, FIXE. Graines : 22552000 + indice. EMC 0,7 point à 5 %. Rejets à 5 % et 1 %.
Passage complémentaire (décidé après lecture du premier, exploratoire) : h = 1e5, 1e6, 1e8 sous la même loi, et h = 1e4, 1e6, 1e8 sous une loi à q linéaire en âge (dans le noyau de la pénalité). Mêmes R, B ; graines 22552010 + indice.
````

## `sim231.R`

````r
source("base241.R"); K <- diff(diag(21), differences=2); P <- crossprod(K)
mu <- 0.002*exp(.08*(AGES-40)); Ec <- 10*JEU$exposition_centrale[JEU$sexe=="H"]
liss <- function(D, h) { Ei <- Ec + D/2; M <- h*P; diag(M) <- diag(M)+Ei; g <- drop(solve(M, D, tol=0)); list(g=g, M=M, Ei=Ei) }
x2 <- function(D, g) { A <- Ec*-log1p(-g); sum((D-A)^2/A) }
f0 <- liss(DH*10, 1); t0 <- tablexp:::lisser_quadratique(DH*10/f0$Ei, f0$Ei, 1, 2, AGES); cat("écart prototype / moteur :", max(abs(f0$g/t0$g-1)), "\n")
R <- 1000; B <- 199
for (i in 1:6) { h <- c(1e-8,1e-4,1e-2,1,100,1e4)[i]
 v <- tablexp:::sous_graine(22552000L+i, vapply(1:R, function(r) { D <- as.numeric(rpois(21,Ec*mu)); f <- liss(D,h); X <- x2(D,f$g)
   nu <- 21-sum(f$Ei*diag(solve(f$M,tol=0))); if (any(f$g<=0)) return(c(NA,NA,NA)); m <- Ec*-log1p(-f$g); Ds <- matrix(as.numeric(rpois(21*B,m)),21)
   Xs <- apply(Ds,2,function(d){g <- liss(d,h)$g; if(any(g<=0)) Inf else x2(d,g)}); c(nu, pchisq(X,nu,lower.tail=FALSE), (1+sum(Xs>=X))/(B+1)) }, numeric(3)))
 ok <- !is.na(v[1,]); v <- v[,ok]
 cat(sprintf("h %-6g jeux %d ddl %.3g | khi2 5%% %.3f 1%% %.3f | bootstrap 5%% %.3f 1%% %.3f\n", h, sum(ok), mean(v[1,]), mean(v[2,]<=.05), mean(v[2,]<=.01), mean(v[3,]<=.05), mean(v[3,]<=.01))) }
````

## `res231.txt`

````text
écart prototype / moteur : 6.661338e-16 
h 1e-08  jeux 1000 ddl 1.26e-10 | khi2 5% 1.000 1% 1.000 | bootstrap 5% 0.000 1% 0.000
h 0.0001 jeux 1000 ddl 1.26e-06 | khi2 5% 1.000 1% 1.000 | bootstrap 5% 0.000 1% 0.000
h 0.01   jeux 1000 ddl 0.000126 | khi2 5% 1.000 1% 1.000 | bootstrap 5% 0.000 1% 0.000
h 1      jeux 1000 ddl 0.0126 | khi2 5% 0.000 1% 0.000 | bootstrap 5% 0.000 1% 0.000
h 100    jeux 1000 ddl 1.12 | khi2 5% 0.000 1% 0.000 | bootstrap 5% 0.000 1% 0.000
h 10000  jeux 1000 ddl 12.2 | khi2 5% 0.014 1% 0.001 | bootstrap 5% 0.048 1% 0.010
````

## `sim231b.R`

````r
source("base241.R"); K <- diff(diag(21), differences=2); P <- crossprod(K)
mu <- 0.002*exp(.08*(AGES-40)); Ec <- 10*JEU$exposition_centrale[JEU$sexe=="H"]
liss <- function(D, h) { Ei <- Ec + D/2; M <- h*P; diag(M) <- diag(M)+Ei; g <- drop(solve(M, D, tol=0)); list(g=g, M=M, Ei=Ei) }
x2 <- function(D, g) { A <- Ec*-log1p(-g); sum((D-A)^2/A) }
f0 <- liss(DH*10, 1); t0 <- tablexp:::lisser_quadratique(DH*10/f0$Ei, f0$Ei, 1, 2, AGES); cat("écart prototype / moteur :", max(abs(f0$g/t0$g-1)), "\n")
R <- 1000; B <- 199
mu0 <- mu; for (i in 1:6) { h <- c(1e5,1e6,1e8,1e4,1e6,1e8)[i]; mu <- if (i<=3) mu0 else -log1p(-(0.002+0.0004*(AGES-40)))
 v <- tablexp:::sous_graine(22552010L+i, vapply(1:R, function(r) { D <- as.numeric(rpois(21,Ec*mu)); f <- liss(D,h); X <- x2(D,f$g)
   nu <- 21-sum(f$Ei*diag(solve(f$M,tol=0))); if (any(f$g<=0)) return(c(NA,NA,NA)); m <- Ec*-log1p(-f$g); Ds <- matrix(as.numeric(rpois(21*B,m)),21)
   Xs <- apply(Ds,2,function(d){g <- liss(d,h)$g; if(any(g<=0)) Inf else x2(d,g)}); c(nu, pchisq(X,nu,lower.tail=FALSE), (1+sum(Xs>=X))/(B+1)) }, numeric(3)))
 ok <- !is.na(v[1,]); v <- v[,ok]
 cat(if(i<=3)"gompertz" else "q lineaire", sprintf("h %-6g jeux %d ddl %.3g | khi2 5%% %.3f 1%% %.3f | bootstrap 5%% %.3f 1%% %.3f\n", h, sum(ok), mean(v[1,]), mean(v[2,]<=.05), mean(v[2,]<=.01), mean(v[3,]<=.05), mean(v[3,]<=.01))) }
````

## `res231b.txt`

````text
écart prototype / moteur : 6.661338e-16 
gompertz h 100000 jeux 1000 ddl 15.8 | khi2 5% 0.031 1% 0.003 | bootstrap 5% 0.049 1% 0.009
gompertz h 1e+06  jeux 1000 ddl 17.7 | khi2 5% 0.053 1% 0.011 | bootstrap 5% 0.061 1% 0.012
gompertz h 1e+08  jeux 1000 ddl 19 | khi2 5% 0.531 1% 0.352 | bootstrap 5% 0.501 1% 0.275
q lineaire h 10000  jeux 1000 ddl 12.2 | khi2 5% 0.015 1% 0.000 | bootstrap 5% 0.043 1% 0.010
q lineaire h 1e+06  jeux 1000 ddl 17.7 | khi2 5% 0.032 1% 0.006 | bootstrap 5% 0.035 1% 0.009
q lineaire h 1e+08  jeux 1000 ddl 19 | khi2 5% 0.065 1% 0.015 | bootstrap 5% 0.058 1% 0.011
````
