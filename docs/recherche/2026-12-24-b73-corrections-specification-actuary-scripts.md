# Scripts des corrections de la spécification de B73 (étape (0″))

> *Scripts de l'agent `actuary-approfondi` (IA), 24 décembre 2026, versés tels quels par la session.* Ils ont produit les mesures de `docs/recherche/2026-12-24-b73-corrections-specification-actuary.md` (R 4.3.3, hors plateforme de référence), avec les chemins du conteneur d'origine. Prototypes : les formules à coder sont celles du document.

## `final.R`

```r
# Forme finale (C1). b : sous-groupe, r : reste du segment.
.libPaths(c("/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/lib", .libPaths()))
tp <- tablexp:::taux_poisson_pondere
loi_gamma_montants <- function(y, v, w = NULL) {          # module brut ; vecteurs, w NULL : sans plus grand montant
  if (is.null(w)) return(list(forme = y^2 / v, echelle = v / y))
  f <- (y + w)^2 / (v + w^2); e <- (v + w^2) / (y + w)
  nul <- y == 0; f[nul] <- 1; e[nul] <- w[nul]            # sans passer par w^2
  list(forme = f, echelle = e)
}
taux2 <- function(D, Dw, Ew, V, wM, niveau) {             # taux_poisson_pondere(), lois extraites
  n <- length(D); alpha <- 1 - niveau; z <- stats::qnorm(alpha / 2, lower.tail = FALSE)
  etat <- rep("defini", n); etat[!(Ew > 0) & D == 0L] <- "exposition_nulle"; etat[!(Ew > 0) & D > 0L] <- "evenement_sans_exposition"
  d <- etat == "defini"; k <- d & D > 0L; nul <- d & D == 0L
  taux <- inf_f <- sup_f <- inf_a <- sup_a <- concentration <- effectifs <- rep(NA_real_, n)
  taux[d] <- Dw[d] / Ew[d]; inf_f[nul] <- 0; sup_f[nul] <- -log(alpha / 2) * wM[nul] / Ew[nul]
  y <- Dw[k]; v <- V[k]; g <- loi_gamma_montants(y, v); h <- loi_gamma_montants(y, v, wM[k])
  inf_f[k] <- stats::qgamma(alpha / 2, g$forme) * g$echelle / Ew[k]
  sup_f[k] <- stats::qgamma(alpha / 2, h$forme, lower.tail = FALSE) * h$echelle / Ew[k]
  inf_a[k] <- taux[k] * exp(-z * sqrt(v) / y); sup_a[k] <- taux[k] * exp(z * sqrt(v) / y)
  e <- D > 0L; concentration[e] <- wM[e]^2 / V[e]; effectifs[e] <- Dw[e]^2 / V[e]
  list(taux = taux, borne_inf_fay_feuer = inf_f, borne_sup_fay_feuer = sup_f, borne_inf_asymptotique = inf_a,
       borne_sup_asymptotique = sup_a, concentration_montant = concentration, deces_effectifs = effectifs, etat = etat)
}
bornes_sous_groupe <- function(yb, vb, wb, yr, vr, wr, pi_b, niveau) { # module validation ; bornes du rapport, yb + yr > 0
  n <- length(yb); alpha <- 1 - niveau; z <- stats::qnorm(alpha / 2, lower.tail = FALSE)
  fi <- fs <- li <- ls <- rep(NA_real_, n); kb <- yb > 0; kr <- yr > 0
  part <- function(q, qc, eb, er) eb * q / (eb * q + er * qc)
  fi[!kb] <- 0
  g <- loi_gamma_montants(yb[kb], vb[kb]); h <- loi_gamma_montants(yr[kb], vr[kb], wr[kb])
  fi[kb] <- part(stats::qbeta(alpha / 2, g$forme, h$forme), stats::qbeta(alpha / 2, h$forme, g$forme, lower.tail = FALSE), g$echelle, h$echelle)
  fs[!kr] <- 1
  h <- loi_gamma_montants(yb[kr], vb[kr], wb[kr]); g <- loi_gamma_montants(yr[kr], vr[kr])
  fs[kr] <- part(stats::qbeta(alpha / 2, h$forme, g$forme, lower.tail = FALSE), stats::qbeta(alpha / 2, g$forme, h$forme), h$echelle, g$echelle)
  k <- kb & kr
  s <- z * sqrt((sqrt(vb[k]) / yb[k])^2 + (sqrt(vr[k]) / yr[k])^2); u <- yr[k] / yb[k]
  li[k] <- 1 / (1 + exp(s) * u); ls[k] <- 1 / (1 + exp(-s) * u)
  list(fi = fi / pi_b, fs = fs / pi_b, li = li / pi_b, ls = ls / pi_b)
}
XMIN <- .Machine$double.xmin
garde_entree <- function(D, y, v, w, A) {                 # NA si admis, sinon la grandeur citée ; un groupe exposé
  if (!is.finite(A) || A < XMIN) return("attendus_ponderes")
  if (!is.finite((y + w)^2)) return("evenements_ponderes")
  if (!is.finite(((y + w) / A)^2)) return("attendus_ponderes")
  if (D > 0 && (!(v >= XMIN) || !is.finite(w^2 / v))) return("somme_carres_montants")
  NA_character_
}
garde_sortie <- function(rapport, inf, sup, plafond = Inf) { t <- 1e-12
  x <- c(rapport, inf, sup); x <- x[!is.na(x) | is.nan(x)]
  ok <- all(is.finite(x)) && all(inf >= 0 & inf <= rapport * (1 + t) & rapport <= sup * (1 + t) & sup <= plafond * (1 + t), na.rm = TRUE)
  if (ok) NA_character_ else "rapport_oa" }
```

## `c1.R`

```r
S <- "/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/"; source(paste0(S,"final.R")); source(paste0(S,"rapport.R"))
Bk <- function(D,y,v,w,A) list(D=D,y=y,v=v,w=w,A=A)
O <- Bk(3,300,30000,100,400)
cas <- list("T1 deux cellules de 12 décès de 1e153, r ordinaire"=list(Bk(24,2.4e154,2.4e307,1e153,1e154),O),
 "T2 b sans décès, w 1e-165"=list(Bk(0,0,0,1e-165,1e-163),O), "T3 r sans décès, w 1e-165"=list(O,Bk(0,0,0,1e-165,1e-163)),
 "T4 b 10 décès de 1e153, r 1 décès de 1e-153"=list(Bk(10,1e154,1e307,1e153,1e154),Bk(1,1e-153,1e-306,1e-153,1e-152)),
 "T5 attendu nul, cellule retenue"=list(Bk(0,0,0,1,0),O), "T6 attendu NaN"=list(Bk(0,0,0,1,NaN),O),
 "T7 1/pi non fini"=list(Bk(0,0,0,1e-300,1e-300),Bk(3,300,30000,100,1e10)), "T8 ligne par âge, D^w/A^w démesuré"=list(Bk(1,1e150,1e300,1e150,1e-200),NULL),
 "T9 b sans décès, w ordinaire"=list(Bk(0,0,0,50,100),O), "T10 un sinistre dominant"=list(Bk(1,1000,1e6,1000,800),O))
f <- function(x) format(x,digits=12)
for (n in names(cas)) { b <- cas[[n]][[1]]; r <- cas[[n]][[2]]; cat("\n",n,"\n")
 g <- c(garde_entree(b$D,b$y,b$v,b$w,b$A), if (!is.null(r)) garde_entree(r$D,r$y,r$v,r$w,r$A)); cat("  garde d'entrée :", g, "\n")
 if (is.null(r)) next
 old <- suppressWarnings(rapport_pondere(b$y,b$v,b$w,b$A,r$y,r$v,r$w,r$A,.95)); cat("  ancienne forme :", f(unlist(old)[2:5]), "\n")
 if (!all(is.na(g))) next
 pi_ <- b$A/(b$A+r$A); if (!is.finite(1/pi_)) { cat("  part_attendus : refus\n"); next }
 q <- bornes_sous_groupe(b$y,b$v,b$w,r$y,r$v,r$w,pi_,.95); ra <- b$y/((b$y+r$y)/(b$A+r$A)*b$A)
 cat("  pi", f(pi_), "rapport", f(ra), "FF", f(q$fi), f(q$fs), "LN", f(q$li), f(q$ls), "sortie", garde_sortie(ra,c(q$fi,q$li),c(q$fs,q$ls),1/pi_), "\n") }
# montants égaux : identité
m <- 0; for (w in c(1,100,1/3)) for (n in c(1,2,5,20,100,5000)) for (p in c(.01,.3,.9)) { o <- unique(round(seq(0,n,length.out=min(n+1,40)))); k <- length(o); q <- bornes_sous_groupe(w*o,w^2*o,rep(w,k),w*(n-o),w^2*(n-o),rep(w,k),rep(p,k),.95)
 li <- ifelse(o>0,qbeta(.025,o,n-o+1)/p,0); ls <- ifelse(o<n,qbeta(.975,o+1,n-o)/p,1/p); m <- max(m,abs(q$fi-li)/pmax(li,1e-300),abs(q$fs/ls-1)) }; cat("\nmontants égaux, écart relatif max :", m, "\n")
# aléatoires : garde + finitude + ordre
set.seed(22527001); N <- 1e5; r_ <- function(n,a,b) 10^runif(n,a,b); D1 <- rpois(N,2); D2 <- rpois(N,2); D2[D1+D2==0] <- 1
e1 <- r_(N,-160,160); e2 <- e1*r_(N,-3,3); u <- runif(N); w1 <- e1; w2 <- e2; y1 <- D1*w1*(.1+.9*u); y2 <- D2*w2*(.1+.9*u); v1 <- D1*(w1*(.1+.9*u))^2; v2 <- D2*(w2*(.1+.9*u))^2; A1 <- e1*r_(N,-3,5); A2 <- e2*r_(N,-3,5); niv <- sample(c(1e-6,.5,.95,.999999),N,TRUE)
ref <- mapply(function(...) garde_entree(...),D1,y1,v1,w1,A1); ref2 <- mapply(function(...) garde_entree(...),D2,y2,v2,w2,A2); ok <- which(is.na(ref)&is.na(ref2)); bad <- 0
for (nv in unique(niv)) { i <- ok[niv[ok]==nv]; p <- A1[i]/(A1[i]+A2[i]); q <- bornes_sous_groupe(y1[i],v1[i],w1[i],y2[i],v2[i],w2[i],p,nv); ra <- y1[i]/((y1[i]+y2[i])/(A1[i]+A2[i])*A1[i]); t <- 1e-12
 g <- is.finite(ra)&is.finite(q$fi)&is.finite(q$fs)&q$fi<=ra*(1+t)&ra<=q$fs*(1+t)&q$fs<=1/p*(1+t); k <- D1[i]>0&D2[i]>0; g <- g & (!k | (is.finite(q$li)&is.finite(q$ls)&q$li<=ra*(1+t)&ra<=q$ls*(1+t))); bad <- bad+sum(!g); if (any(!g)) print(data.frame(nv,y1=y1[i],y2=y2[i],v1=v1[i],ra,q)[which(!g)[1:3],]) }
cat("tirages admis", length(ok), "; refusés", N-length(ok), "; sorties non finies ou hors d'ordre", bad, "\n")
```

## `exact.R`

```r
source("/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/final.R")
for (l in c(30,100,1000)) for (p in c(.1,.5)) { a <- 0:qpois(1-1e-13,l*p); b <- 0:qpois(1-1e-13,l*(1-p)); G <- expand.grid(a=a,b=b); G <- G[G$a+G$b>0,]; P <- dpois(G$a,l*p)*dpois(G$b,l*(1-p)); k <- P>1e-16; G <- G[k,]; P <- P[k]; n <- nrow(G)
 q <- bornes_sous_groupe(G$a,G$a,rep(1,n),G$b,G$b,rep(1,n),rep(p,n),.95); cat(l,p,"FF",sprintf("%.3f",100*sum(P[q$fi<=1&q$fs>=1])/(1-exp(-l))),"LN",sprintf("%.3f",100*sum(P[!is.na(q$li)&q$li<=1&q$ls>=1])/(1-exp(-l))),"omis",1-exp(-l)-sum(P),"\n") }
```

## `paliers.R`

```r
source("/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/final.R"); library(parallel); RNGkind("Mersenne-Twister","Inversion","Rejection")
R <- 2000; b_ <- .1; m70 <- .02; H <- function(x) m70*exp(b_*(x-70))/b_; prof <- list(modere=c(60,70,70), eleve=c(75,90,88))
sc <- expand.grid(n=c(500,3000), pf=names(prof), m=c("ln1","un_pct"), stringsAsFactors=FALSE)
un <- function(k) { set.seed(22527100L+k); s <- sc[k,]; n <- s$n; p <- prof[[s$pf]]; x0 <- p[3]
 e <- runif(n,p[1],p[2]); nk <- sample(1:3,n,TRUE,c(.6,.3,.1)); q <- function(u) if (s$m=="ln1") qlnorm(u) else ifelse(u>.99,100,1)
 w <- matrix(q(runif(3*n)),n); w[,2] <- w[,2]*(nk>=2); w[,3] <- w[,3]*(nk>=3)
 st <- cbind(0,matrix(10*runif(2*n),n)); en <- matrix(10,n,3); f <- matrix(runif(2*n)<.3,n); en[,2:3] <- ifelse(f, st[,2:3]+(10-st[,2:3])*runif(2*n), 10)
 am <- function(t) rowSums(w*(st<=t & en>t)); inst <- list(am(0),am(st[,2]),am(st[,3]),am(pmin(pmax(x0-e,0),10))); a_ <- list(e,e+st[,2],e+st[,3],pmin(pmax(x0,e),e+10))
 wb <- max(unlist(Map(function(i,a) i[a<x0],inst,a_))); wr <- max(unlist(Map(function(i,a) i[a>=x0],inst,a_))); wc <- max(w)
 Z <- matrix(0,R,14); h0 <- H(e); hs <- H(e+st); he <- H(e+en); hx <- H(x0)
 for (r in seq_len(R)) { d <- h0+rexp(n); dd <- d<H(e+10); cap <- pmin(he,d); A1 <- sum(w*pmax(pmin(cap,hx)-hs,0)); A2 <- sum(w*pmax(cap-pmax(hs,hx),0))
  wi <- w*(hs<d & he>=d); W <- rowSums(wi); V2 <- rowSums(wi^2); g <- dd & d<hx; j <- dd & d>=hx
  Z[r,] <- c(sum(W[g]),sum(W[g]^2),A1,sum(W[j]),sum(W[j]^2),A2,sum(V2[g]),sum(V2[j]),sum(g),sum(j),0,0,0,0) }
 cv <- function(l,h) 100*mean(!is.na(l)&l<=1&h>=1); K <- function(vb,vr,wb,wr) { y <- Z[,1]+Z[,4]; t <- tp(rep(1L,R),y,Z[,3]+Z[,6],vb+vr,rep(max(wb,wr),R),.95); q <- bornes_sous_groupe(Z[,1],vb,rep(wb,R),Z[,4],vr,rep(wr,R),Z[,3]/(Z[,3]+Z[,6]),.95); c(cv(t[[2]],t[[3]]),cv(t[[4]],t[[5]]),cv(q$fi,q$fs),cv(q$li,q$ls)) }
 c(D=mean(Z[,9]+Z[,10]), tete=K(Z[,2],Z[,5],wb,wr), contrat=K(Z[,7],Z[,8],wc,wc)) }
r <- do.call(rbind, mclapply(seq_len(nrow(sc)),un,mc.cores=4)); colnames(r)[2:9] <- c("smrFF","smrLN","rFF","rLN","c_smrFF","c_smrLN","c_rFF","c_rLN"); print(cbind(sc,round(r,1)),row.names=FALSE)
# géants : b ou r porte des montants de 100 (gamma décès attendus), 50 décès ordinaires de chaque côté
R <- 20000; for (lieu in c("b","r")) for (g in c(1,4)) { set.seed(22527200L+g+10*(lieu=="r")); o1 <- rpois(R,50); o2 <- rpois(R,50); G <- rpois(R,g); u <- rep(1,R); yb <- o1+(lieu=="b")*100*G; yr <- o2+(lieu=="r")*100*G; vb <- o1+(lieu=="b")*1e4*G; vr <- o2+(lieu=="r")*1e4*G
 La <- 50+(lieu=="b")*100*g; Lr <- 50+(lieu=="r")*100*g; q <- bornes_sous_groupe(yb,vb,u*(if (lieu=="b") 100 else 1),yr,vr,u*(if (lieu=="r") 100 else 1),rep(La/(La+Lr),R),.95); cat("géants",lieu,g,"FF",100*mean(q$fi<=1&q$fs>=1),"LN",100*mean(!is.na(q$li)&q$li<=1&q$ls>=1),"\n") }
```

## `stab.R`

```r
S <- "/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/"; source(paste0(S,"final.R")); source(paste0(S,"rapport.R"))
ec <- function(a,b) max(abs(a-b)/pmax(abs(b),1e-300),na.rm=TRUE)
library(tablexp)
B <- list(a=rbind(c(0,107660,0,0,200),c(2,329350,1150,1022500,1000)), b=rbind(c(0,116860,0,0,200),c(2,338400,1200,1040000,1000)), c=rbind(c(0,107660,0,0,200),c(3,329350,1150,1012500,1000)), d=rbind(c(0,116860,0,0,200),c(4,338400,1200,1015000,1000)))
Fm <- rbind(c(1,97370,40,1600,240),c(0,25250,0,0,240)); mu <- c(.365,.73); m <- 0
for (k in names(B)) for (sg in 1:3) { x <- switch(sg,{y <- B[[k]]+Fm; y[,5] <- pmax(B[[k]][,5],Fm[,5]); y},B[[k]],Fm); A <- x[,2]/365*mu
 for (i in 1:2) { j <- 3-i; q <- bornes_sous_groupe(x[i,3],x[i,4],x[i,5],x[j,3],x[j,4],x[j,5],A[i]/sum(A),.95); o <- rapport_pondere(x[i,3],x[i,4],x[i,5],A[i],x[j,3],x[j,4],x[j,5],A[j],.95); stopifnot(identical(is.na(unlist(q)),is.na(unlist(o)[2:5]))||all(is.na(unlist(q))==is.na(unlist(o)[2:5]))); m <- max(m,ec(unlist(q),unlist(o)[2:5]))
  if (k=="d"&&sg==1) cat("d, tranche",50+i,format(unlist(q),digits=12),"\n") } }
cat("jeu : écart relatif max nouvelle / ancienne forme", m, "\n")
L <- readLines(paste0(S,"r33.R")); eval(parse(text=L[2:(grep("^P <- ",L))]))
x <- construire_table(j$donnees,j$roles,pl); e <- x$etapes$exposition$resultat$exposition; a <- list(e$evenements,e$evenements_ponderes,e$exposition_centrale_ponderee,e$somme_carres_montants,e$montant_maximal,.95)
cat("R32, taux_poisson_pondere() après extraction : identical", identical(do.call(tp,a),do.call(taux2,a)), "cellules", nrow(e), "\n")
pp <- x$etapes$brut$resultat$poisson_pondere; cat("table poisson_pondere du moteur = fonction extraite :", identical(pp$borne_sup_fay_feuer,do.call(taux2,a)$borne_sup_fay_feuer), identical(pp$borne_inf_fay_feuer,do.call(taux2,a)$borne_inf_fay_feuer), "\n")
e <- e[e$age>=20&e$age<=90,]; tv <- tab$tv; e$A <- e$exposition_centrale_ponderee*-log1p(-tv$qx[match(paste(e$sexe,e$age),paste(tv$sexe,tv$age))]); m <- 0
for (s in c("F","H")) { g <- e[e$sexe==s,]; t_ <- findInterval(g$age,c(20,50,70)); G <- function(i) list(D=sum(g$evenements[i]),y=sum(g$evenements_ponderes[i]),v=sum(g$somme_carres_montants[i]),w=max(g$montant_maximal[i]),A=sum(g$A[i]))
 for (b in 1:3) { p <- G(t_==b); r <- G(t_!=b); q <- bornes_sous_groupe(p$y,p$v,p$w,r$y,r$v,r$w,p$A/(p$A+r$A),.95); o <- rapport_pondere(p$y,p$v,p$w,p$A,r$y,r$v,r$w,r$A,.95); m <- max(m,ec(unlist(q),unlist(o)[2:5])); stopifnot(all(is.na(c(garde_entree(p$D,p$y,p$v,p$w,p$A),garde_entree(r$D,r$y,r$v,r$w,r$A))))); cat(s,b,format(unlist(q),digits=5),"\n") } }
cat("R33 : écart relatif max", m, "\n")
# stabilité de la nouvelle forme sous perturbation 2e-14
set.seed(22527002); n <- 20000; D1 <- 10^runif(n,0,4); D2 <- 10^runif(n,0,4); v1 <- D1^2/(1+(D1-1)*runif(n)); v2 <- D2^2/(1+(D2-1)*runif(n)); w <- sqrt(pmin(v1,v2)); h <- function(e) bornes_sous_groupe(D1*(1+e()),v1*(1+e()),w,D2*(1+e()),v2*(1+e()),w,rep(.4,n),.95); a <- h(function() 0); b <- h(function() runif(n,-1,1)*2e-14); print(sapply(names(a),function(k) ec(a[[k]],b[[k]])))
```
