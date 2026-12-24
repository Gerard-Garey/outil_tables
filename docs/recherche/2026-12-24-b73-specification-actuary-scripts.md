# Scripts de la spécification de B73 (étape (0′))

> *Scripts de l'agent `actuary-approfondi` (IA), 24 décembre 2026, versés tels quels par la session.* Ils ont produit les mesures de `docs/recherche/2026-12-24-b73-specification-actuary.md` (R 4.3.3, hors plateforme de référence). Prototypes, avec les chemins du conteneur d'origine : à relire avant tout emploi, à remplacer à l'étape (6) par un script qui appelle les fonctions du moteur.

## `rapport.R`

```r
.libPaths(c("/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/lib", .libPaths()))
tp <- tablexp:::taux_poisson_pondere
# rho = (y1/A1)/((y1+y2)/(A1+A2)) ; b = 1 (sous-groupe), 2 (reste du segment)
rapport_pondere <- function(y1, v1, w1, A1, y2, v2, w2, A2, niveau) {
  al <- 1 - niveau; z <- qnorm(al/2, lower.tail = FALSE); pi_b <- A1/(A1+A2)
  n <- length(y1); fi <- fs <- li <- ls <- rep(NA_real_, n)
  cote <- function(q, a1, a2) qbeta(q, a1, a2) / qbeta(q, a2, a1, lower.tail = FALSE)
  im <- function(x) x/(1+x)/pi_b
  h <- function(y, v, w) list(a = (y+w)^2/(v+w^2), b = (v+w^2)/(y+w))
  g <- function(y, v) list(a = y^2/v, b = v/y)
  k1 <- y1 > 0; k2 <- y2 > 0
  fi[!k1] <- 0
  if (any(k1)) { G <- g(y1[k1], v1[k1]); H <- h(y2[k1], v2[k1], w2[k1])
    x <- cote(al/2, G$a, H$a)*G$b/H$b; fi[k1] <- x/(1+x)/pi_b[k1] }
  fs[!k2] <- 1/pi_b[!k2]
  if (any(k2)) { H <- h(y1[k2], v1[k2], w1[k2]); G <- g(y2[k2], v2[k2])
    x <- qbeta(al/2, H$a, G$a, lower.tail = FALSE)/qbeta(al/2, G$a, H$a)*H$b/G$b; fs[k2] <- x/(1+x)/pi_b[k2] }
  k <- k1 & k2; s <- z*sqrt(v1/y1^2 + v2/y2^2); x <- y1/y2
  li[k] <- (x*exp(-s)/(1+x*exp(-s))/pi_b)[k]; ls[k] <- (x*exp(s)/(1+x*exp(s))/pi_b)[k]
  list(rapport = (y1/(y1+y2))/pi_b, fi = fi, fs = fs, li = li, ls = ls)
}
```

## `identite.R`

```r
source("/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/rapport.R")
m <- 0
for (w in c(1, 100, 1/3)) for (n in c(1,2,5,20,100,5000)) { ob <- unique(round(seq(0,n,length.out=min(n+1,40))))
 for (p in c(.01,.3,.9)) { A1 <- p; A2 <- 1-p; o1 <- ob; o2 <- n-ob; k <- length(ob)
 r <- rapport_pondere(w*o1, w^2*o1, rep(w,k), rep(A1,k), w*o2, w^2*o2, rep(w,k), rep(A2,k), .95)
 li <- ifelse(ob>0, qbeta(.025, ob, n-ob+1)/p, 0); ls <- ifelse(ob<n, qbeta(.975, ob+1, n-ob)/p, 1/p)
 e <- function(a,b) max(abs(a-b)/pmax(abs(b),1e-300), na.rm=TRUE)
 m <- max(m, e(r$fi,li), e(r$fs,ls)) } }
cat("écart relatif max aux bornes binomiales conditionnelles du moteur :", m, "\n")
# contre le moteur : sous_groupes_positionnee, un segment, 4 cellules
D <- c(3,0,7,12); A <- c(4.1,1.2,6.3,10.9); th <- sum(D)/sum(A)
v <- tablexp:::sous_groupes_positionnee("tranche", 1:4, 4, rep(1L,4), rep(TRUE,4), D, th*A, D, th*A, .95)
r <- rapport_pondere(D, D, rep(1,4), A, sum(D)-D, sum(D)-D, rep(1,4), sum(A)-A, .95)
print(cbind(v$smr, r$rapport, v$borne_inf_exacte, r$fi, v$borne_sup_exacte, r$fs), digits = 12)
```

## `couv_fixe.R`

```r
source("/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/rapport.R")
RNGkind("Mersenne-Twister","Inversion","Rejection")
R <- 20000; n <- 20000; i <- seq_len(n); u <- (i-.5)/n
M <- list(egaux=rep(1,n), ln1=qlnorm(u,0,1), ln2=qlnorm(u,0,2), pareto=(1-u)^(-1/1.2), un_pct=ifelse(i>.99*n,100,1))
sc <- expand.grid(part=c(.1,.5), lam=c(30,100,1000), m=names(M), g=c(0,.3,-.3), stringsAsFactors=FALSE)
sc <- sc[!(sc$m=="egaux" & sc$g!=0),]
som <- function(N, w, p) { g <- rep.int(seq_along(N), N); x <- sample(w, length(g), TRUE, p)
  f <- factor(g, levels=seq_along(N)); s <- function(v) { r <- numeric(length(N)); if (length(v)) { t <- rowsum(v, g); r[as.integer(rownames(t))] <- t }; r }
  list(y=s(x), v=s(x^2)) }
out <- NULL
for (k in seq_len(nrow(sc))) { set.seed(22529000L+k); s <- sc[k,]; w <- M[[s$m]]; p <- w^s$g/sum(w^s$g)
  a <- som(rpois(R, s$lam*s$part), w, p); b <- som(rpois(R, s$lam*(1-s$part)), w, p); wM <- rep(max(w),R)
  r <- rapport_pondere(a$y,a$v,wM,rep(s$part,R), b$y,b$v,wM,rep(1-s$part,R), .95)
  ok <- a$y+b$y>0; ff <- mean((r$fi<=1 & 1<=r$fs)[ok]); d <- !is.na(r$li); lo <- mean((d & r$li<=1 & 1<=r$ls)[ok])
  out <- rbind(out, data.frame(s, ff=100*ff, emcf=100*sqrt(ff*(1-ff)/R), log=100*lo, nd=sum(!d), lff=median(r$fs-r$fi), llog=median((r$ls-r$li)[d]))) }
print(out, digits=3, row.names=FALSE); cat("min FF", min(out$ff), "min LOG", min(out$log), "\n")
write.csv(out, file.path(dirname(dirname("/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/x")),"couv_fixe.csv"), row.names=FALSE)
```

## `couv_survie.R`

```r
source("/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/rapport.R")
RNGkind("Mersenne-Twister","Inversion","Rejection")
R <- 5000
P <- list(modere=list(a0=60,a1=70,c=10,x0=70), eleve=list(a0=75,a1=90,c=10,x0=88))
b <- .1; m70 <- .02; H <- function(x) m70*exp(b*(x-70))/b   # force de référence cumulée
sc <- expand.grid(n=c(500,3000), pf=names(P), m=c("egaux","ln1","ln2","un_pct","croissant"), g=c(0,.3), stringsAsFactors=FALSE)
sc <- sc[!(sc$m=="egaux" & sc$g!=0),]
out <- NULL
for (k in seq_len(nrow(sc))) { set.seed(22529200L+k); s <- sc[k,]; p <- P[[s$pf]]; n <- s$n; i <- seq_len(n); u <- (i-.5)/n
  uc <- (i*(sqrt(5)-1)/2) %% 1; e <- p$a0+(p$a1-p$a0)*uc
  w <- switch(s$m, egaux=rep(1,n), ln1=qlnorm(u,0,1), ln2=qlnorm(u,0,2), un_pct=ifelse(i>.99*n,100,1),
              croissant=qlnorm(u,0,.7)*exp(.08*(e-p$a0)))   # montant croissant avec l'âge
  th <- w^s$g/mean(w^s$g); f <- e+p$c; h0 <- H(e)
  bas <- H(pmin(pmax(e,p$x0),f)); He <- H(f)
  Z <- matrix(0,R,12)
  for (r in seq_len(R)) { hs <- h0 + rexp(n)/th; dc <- hs<He; h1 <- pmin(hs,He)
    A1 <- w*(pmin(h1,bas)-h0); A2 <- w*pmax(h1-bas,0)
    d1 <- dc & hs<bas; d2 <- dc & !d1; x2 <- h1>bas; x1 <- h0<bas
    Z[r,] <- c(sum(w[d1]),sum(w[d1]^2),max(w[x1]),sum(A1),sum(w[d2]),sum(w[d2]^2),max(w[x2],0),sum(A2),sum(d1),sum(d2),sum(th*A1),sum(th*A2)) }
  ok <- Z[,1]+Z[,5]>0
  g <- tp(Z[,9]+Z[,10],Z[,1]+Z[,5],Z[,4]+Z[,8],Z[,2]+Z[,6],pmax(Z[,3],Z[,7]),.95); ct <- (Z[,11]+Z[,12])/(Z[,4]+Z[,8])
  cv <- function(lo,hi,t,z=TRUE) 100*mean((!is.na(lo) & lo<=t & t<=hi)[z])
  q <- rapport_pondere(Z[,1],Z[,2],Z[,3],Z[,4],Z[,5],Z[,6],Z[,7],Z[,8],.95); cr <- (Z[,11]/Z[,4])/ct
  U <- Z[,1]-Z[,11]; # martingale du groupe 1
  V2 <- Z[,5]-Z[,12]
  out <- rbind(out, data.frame(s, D=mean(Z[,9]+Z[,10]), D1=mean(Z[,9]), cumH=mean(He-h0), smrFF=cv(g$borne_inf_fay_feuer,g$borne_sup_fay_feuer,ct), smrLOG=cv(g$borne_inf_asymptotique,g$borne_sup_asymptotique,ct),
    ssFF=cv(q$fi,q$fs,cr,ok), ssLOG=cv(q$li,q$ls,cr,ok), lFF=median((q$fs-q$fi)[ok]), lLOG=median((q$ls-q$li),na.rm=TRUE), cor12=cor(U,V2), rv1=mean(Z[,2])/var(U), biais=100*(mean(g$taux/ct)-1))) }
print(out, digits=3, row.names=FALSE); cat("EMC à 95 % :", 100*sqrt(.95*.05/R), "\n")
```

## `jeu.R`

```r
source("/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/rapport.R"); library(tablexp)
JEU <- data.frame(contrat=paste0("K",1:8), tete=c("T1","T1","T2","T2","T3","T4","T5","T6"), sexe=c("H","H","H","H","F","F","H","F"),
  naissance=as.Date(rep("1970-01-01",8)),
  entree=as.Date(c("2021-01-01","2021-07-01","2021-01-01","2021-10-01","2021-01-01","2021-04-01","2022-01-01","2021-01-01")),
  sortie=as.Date(c("2022-07-01","2022-07-01","2021-10-01",NA,NA,"2021-09-01","2022-10-01","2022-04-01")),
  cause=c("deces","deces","rachat","en_cours","en_cours","deces","deces","rachat"), montant=c(100,50,200,80,10,40,1000,240))
REP <- JEU[c(1,2,2:8),]; rownames(REP) <- NULL
roles <- c(id_contrat="contrat", id_tete="tete", sexe="sexe", date_naissance="naissance", date_entree="entree", date_sortie="sortie", cause_sortie="cause", montant="montant")
plan <- function(seg) list(transition=list(depart="vivant",arrivee="deces"), periode=list(debut=as.Date("2021-01-01"),fin=as.Date("2022-12-31")), delai_declaration=0,
  definition_montant=list(nature="capital",date_mesure="constant",reassurance="brut"), segmentation=seg,
  validite_usage=list(date_certification=as.Date(character(0)),echeance_validite=as.Date(character(0)),usage_declare=character(0)),
  etapes=list(donnees=list(exclusions=character(0)), exposition=list(convention="plus_fine",par_annee=FALSE), brut=list(estimateurs="poisson",niveau=.95)))
P0 <- plan(character(0));
# --- calcul hors moteur : jours, paliers jour par jour, unité u
J0 <- as.Date("2021-01-01"); BB <- as.Date("2023-01-01")
main <- function(d, id_tete, id_contrat) { # unités : tête si id_tete, sinon chaque ligne (id_contrat ne change que le contrôle des doublons)
  u <- if (id_tete) d$tete else seq_len(nrow(d)); jours <- seq(J0, BB-1, by="day"); an <- ifelse(jours<as.Date("2022-01-01"),1,2)
  f <- d$sortie; f[is.na(f)] <- BB
  M <- sapply(unique(u), function(k) { l <- which(u==k); Reduce(`+`, lapply(l, function(i) d$montant[i]*(jours>=d$entree[i] & jours<f[i]))) })
  sx <- d$sexe[match(unique(u),u)]
  ev <- t(sapply(unique(u), function(k) { l <- which(u==k & d$cause=="deces"); if (!length(l)) return(c(0,0)); s <- max(d$sortie[l]); a <- which(u==k & d$entree<s & f>=s); c(if (s<as.Date("2022-01-01")) 1 else 2, sum(d$montant[a])) }))
  o <- NULL; for (g in list("H","F",c("H","F"))) for (a in 1:2) { c_ <- sx %in% g; m <- M[an==a,c_,drop=FALSE]; e <- ev[c_ & ev[,1]==a,2]
    o <- rbind(o, data.frame(seg=paste(g,collapse=""), age=50+a, jours=sum(m>0), D=length(e), joursw=sum(m), Dw=sum(e), V=sum(e^2), wM=max(m,e,0))) }
  o }
cfg <- list(OO=c("contrat","tete"), ON="tete", NO="contrat", NN=character(0))
mu <- c(.365,.73)
for (n in names(cfg)) for (rep in c(FALSE,TRUE)) { d <- if (rep) REP else JEU; it <- "tete" %in% cfg[[n]]
  r <- roles[!(roles %in% setdiff(c("contrat","tete"), cfg[[n]]))]
  m <- main(d, it); cat("\n==", n, if (rep) "ligne K2 répétée" else "", "\n")
  ok <- TRUE
  for (sg in c("","sexe")) { p <- plan(if (sg=="") character(0) else "sexe"); x <- tryCatch(construire_table(d, r, p), refus_tablexp=function(e) e)
    if (inherits(x,"refus_tablexp")) { cat("REFUS", x$motif, conditionMessage(x), "\n"); ok <- FALSE; break }
    e <- x$etapes$exposition$resultat$exposition; k <- if (sg=="") "HF" else e$sexe; h <- m[match(paste(k,e$age), paste(m$seg,m$age)),]
    stopifnot(all(e$exposition_jours==h$jours), all(e$evenements==h$D), all(e$exposition_jours_ponderee==h$joursw), all(e$evenements_ponderes==h$Dw), all(e$somme_carres_montants==h$V), all(e$montant_maximal==h$wM)) }
  if (!ok) next
  cat("moteur = calcul hors moteur ; avertissements :", paste(x$avertissements$code, collapse=", "), "\n"); print(m, row.names=FALSE)
  for (g in c("HF","H","F")) { s <- m[m$seg==g,]; A <- s$joursw/365*mu; An <- s$jours/365*mu
    ag <- function(D,Dw,A,V,w) unlist(tp(D,Dw,A,V,w,.95)[1:7])
    cat(g, "nombres O", sum(s$D), "A", format(sum(An),digits=13), "SMR", format(sum(s$D)/sum(An),digits=12), "\n")
    cat("  global Dw", sum(s$Dw), "Aw", format(sum(A),digits=13), "V", sum(s$V), "w", max(s$wM), ":", format(ag(sum(s$D),sum(s$Dw),sum(A),sum(s$V),max(s$wM)),digits=12), "\n")
    for (b in 1:2) { cat("  indep", 50+b, format(ag(s$D[b],s$Dw[b],A[b],s$V[b],s$wM[b]),digits=12), "\n"); c_ <- 3-b
      q <- rapport_pondere(s$Dw[b],s$V[b],s$wM[b],A[b],s$Dw[c_],s$V[c_],s$wM[c_],A[c_],.95); cat("  posit", 50+b, "pi", format(A[b]/sum(A),digits=12), ":", format(unlist(q),digits=12), "\n") } } }
```

## `r33.R`

```r
source("/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/rapport.R"); library(tablexp)
S <- "/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/src"
for (e in parse(file.path(S,"tests/reference/outils_reference.R"), encoding="UTF-8", keep.source=FALSE)) eval(e, globalenv())
j <- montants_reference(); tab <- tables_reference_r8(); pl <- plans_reference()$R32$plan
P <- list(construite=NULL)
une <- function(d) { x <- construire_table(d, j$roles, pl); e <- x$etapes$exposition$resultat$exposition
  e <- e[e$age>=20 & e$age<=90,]; tv <- tab$tv; mu <- -log1p(-tv$qx[match(paste(e$sexe,e$age),paste(tv$sexe,tv$age))]); e$A <- e$exposition_centrale_ponderee*mu; e$An <- e$exposition_centrale*mu
  o <- list(); for (s in c("F","H")) { k <- e$sexe==s; g <- e[k,]; t_ <- findInterval(g$age,c(20,50,70)); q_ <- tv$qx[tv$sexe==s & tv$age %in% 20:90]
   G <- function(i) list(D=sum(g$evenements[i]),y=sum(g$evenements_ponderes[i]),v=sum(g$somme_carres_montants[i]),w=max(g$montant_maximal[i]),A=sum(g$A[i]))
   a <- G(rep(TRUE,nrow(g))); r <- tp(a$D,a$y,a$A,a$v,a$w,.95); q <- -expm1(r$taux*log1p(-q_)); xr <- c(F=88,H=86)[[s]]; om <- c(F=130,H=125)[[s]]
   aj <- tablexp:::ajuster_denuit_goderniaux(20:90, q, c(F=82,H=80)[[s]], 90, om); z <- tablexp:::valeurs_zone_fermee("denuit_goderniaux", aj, xr:om, om, NULL)
   o[[paste(s,"theta")]] <- unlist(r[1:7]); o[[paste(s,"n")]] <- c(D=a$D,Dw=a$y,SMR=a$D/sum(g$An)); o[[paste(s,"q")]] <- q; o[[paste(s,"z")]] <- z
   for (b in 1:3) { i <- G(t_==b); c_ <- G(t_!=b); o[[paste(s,"t",b)]] <- c(D=i$D, pi=i$A/a$A, conc=i$w^2/i$v, unlist(rapport_pondere(i$y,i$v,i$w,i$A,c_$y,c_$v,c_$w,c_$A,.95))) }
   E <- x$etapes$exposition$resultat$exposition; E <- E[E$sexe==s & E$age>=xr & E$age<om,]; m <- -log1p(-z[E$age-xr+1])
   for (h in c("remplacee","extrapolee")) { i <- if (h=="remplacee") E$age<=90 else E$age>90; if (any(i)) o[[paste(s,h)]] <- c(ages=sum(i),D=sum(E$evenements[i]),unlist(tp(sum(E$evenements[i]),sum(E$evenements_ponderes[i]),sum((E$exposition_centrale_ponderee*m)[i]),sum(E$somme_carres_montants[i]),max(E$montant_maximal[i]),.95)[1:7])) } }
  o }
r0 <- une(j$donnees); for (n in grep("q|z",names(r0),invert=TRUE,value=TRUE)) { cat(n,"\n"); print(r0[[n]],digits=5) }
m <- setNames(numeric(length(r0)),names(r0)); set.seed(22529901); for (k in 1:6) { r <- une(j$donnees[sample(nrow(j$donnees)),]); for (n in names(r0)) m[n] <- max(m[n], abs(r[[n]]-r0[[n]])/pmax(abs(r0[[n]]),1e-300), na.rm=TRUE) }
cat("écart relatif max sous 6 permutations\n"); print(m)
```

## `textes.R`

```r
# T1. Statuts de positionnement sous le rôle (table, grandeur, statut)
regime <- "asymptotique (plus grand montant au carré négligeable devant la variance de D^w)"
indep <- "unités d'observation indépendantes (les têtes ; les contrats, sans identifiant de tête)"
image <- paste("image par q = 1 - (1 - q~)^theta, fonction croissante de theta : même couverture, même régime, mêmes",
               "réserves ; sous l'hypothèse de forme (force proportionnelle à celle de la référence) ; ne couvre pas",
               "l'écart de forme")
STATUTS_POSITIONNEMENT_PONDERE <- list(
  c("smr_pondere", "evenements", "descriptif : O, nombre d'événements des cellules retenues du segment, non pondéré"),
  c("smr_pondere", "evenements_ponderes", "descriptif : D^w, somme des montants des événements des cellules retenues"),
  c("smr_pondere", "attendus_ponderes",
    "descriptif : A^w = somme sur les cellules retenues de E^w mu~, mu~ = -ln(1 - q~) (log1p)"),
  c("smr_pondere", "somme_carres_montants",
    "descriptif : V, somme des carrés des montants des événements ; estime la variance de D^w"),
  c("smr_pondere", "montant_maximal",
    "descriptif : w_M, plus grand montant des cellules retenues (maximum des cellules, jamais leur somme)"),
  c("smr_pondere", "smr",
    paste("estimateur des moments (équation d'estimation) : theta^w = D^w / A^w ; convergent pour le rapport des",
          "montants d'événements espérés à ceux qu'attend la table de référence sur les mêmes montants exposés ; ce",
          "n'est pas un maximum de vraisemblance")),
  c("smr_pondere", "bornes_fay_feuer",
    paste(regime, ": quantiles gamma de mêmes moyenne et variance estimées, borne supérieure augmentée du plus",
          "grand montant, divisés par A^w ; hors de ce régime, couverture non garantie, le plus souvent supérieure",
          "au niveau (constat de simulation), des cas de couverture inférieure étant connus ;", indep)),
  c("smr_pondere", "bornes_asymptotiques",
    paste(regime, ": theta^w exp(-+ z sqrt(V) / D^w), normal sur l'échelle de ln theta ; hors de ce régime,",
          "l'intervalle peut être beaucoup trop étroit quand les montants sont dispersés (constat de simulation) ;",
          indep)),
  c("table_positionnee", "qx",
    paste("image de theta^w (etapes/positionnement/resultat/smr_pondere) par q = 1 - (1 - q~)^theta^w ; force de la",
          "référence multipliée par un facteur estimé en montants ; vaut 1 par arrondi si theta^w mu~ >= 54 ln 2",
          "(état qx_arrondi_un)")),
  c("table_positionnee", "borne_inf_exacte / borne_sup_exacte",
    "non produites sous le rôle « montant » : ces colonnes portent un intervalle établi sur des décomptes ; NA"),
  c("table_positionnee", "borne_inf_fay_feuer / borne_sup_fay_feuer", paste("bornes de Fay-Feuer de theta^w,", image)),
  c("table_positionnee", "borne_inf_asymptotique / borne_sup_asymptotique",
    paste("bornes log-normales de theta^w,", image)))
# T2. Validation : statuts de rapport_pondere et sous_groupes_ponderes
regime2 <- paste("asymptotique (plus grand montant au carré négligeable devant la variance des montants d'événements, dans",
                 "le sous-groupe et dans le reste du segment)")
STATUTS_VALIDATION_PONDEREE <- list(
  rapport_oa = paste("descriptif : D^w / A^w, montants des événements observés sur montants attendus sous la table validée ;",
                     "relation positionnee : 1 par construction pour un segment entier"),
  bornes_independante = paste(regime, ": relation independante, table prise telle quelle ; mêmes formules que",
                              "etapes/brut/resultat/poisson_pondere, A^w à la place de E^w ; mêmes réserves hors de ce régime ;", indep),
  bornes_ajustee = "relation ajustee_hors_outil : non produites, nombre de paramètres estimés non établi (ddl_non_etabli) ; NA",
  bornes_positionnee = paste(regime2, ": relation positionnee, sous-groupe d'un seul segment ; intervalle du rapport du",
    "sous-groupe au segment entier, qui tient compte de l'estimation de theta^w sur les mêmes montants : image,",
    "par rho = x / ((1 + x) pi), de l'intervalle du quotient x des montants d'événements du sous-groupe et du reste",
    "du segment, approché par un quotient de lois gamma (Fay-Feuer) ou log-normal ; pi, part du sous-groupe dans",
    "A^w ; hors de ce régime, couverture non garantie : le plus souvent supérieure au niveau pour Fay-Feuer, parfois",
    "très inférieure pour le log-normal (constat de simulation) ; à montants par unité d'observation tous égaux,",
    "l'intervalle de Fay-Feuer coïncide avec l'intervalle binomial conditionnel des décomptes ; il porte sur l'écart de",
    "forme, non sur le niveau de la table ; aucune correction de multiplicité ;", indep),
  bornes_plusieurs_segments = "sous-groupe de plusieurs segments : non produites (état bornes_non_definies) ; NA",
  non_calcule = paste("non calculé : construction pondérée par les montants ; grandeur établie sur des décomptes, à lire",
                      "dans une construction sans le rôle « montant »"),
  sans_tete = "; carrés sommés par contrat : variance sous-estimée si une tête a plusieurs contrats")
HYPOTHESE_VALIDATION_PONDEREE <- paste(
  "Aucune hypothèse nulle n'est testée : construction pondérée par les montants. Hypothèses des intervalles pondérés :",
  "montants connus avant l'exposition qu'ils pondèrent, troncature à gauche et censure non informatives, unités",
  "d'observation indépendantes (les têtes ; les contrats, sans identifiant de tête) ; cellule [x, x+1) de la convention",
  "dernier_anniversaire.")
# T3. Fermeture
STATUTS_FERMETURE_PONDERES <- list(
  observations_ponderees = paste("A^w_x = E^w_x m_x, m_x = -ln(1 - q_x) de la table finale, tenue pour fixe ; montants des décès et",
    "montants exposés, sommés sur les années sous une table par année ; les tables en décomptes gardent décès et",
    "expositions, sans attendu ni rapport (état non_calcule_sous_ponderation)"),
  intervalle_pondere = paste(regime, ": intervalles gamma de Fay-Feuer et log-normal de D^w / A^w, à table fixée ; mêmes réserves",
    "hors de ce régime que etapes/brut/resultat/poisson_pondere ; ils portent sur D^w / A^w, non sur la loi de fermeture ;",
    "non calibrés aux âges remplacés de la plage d'ajustement, où la loi a été ajustée sur ces mêmes observations (à",
    "travers la table construite) ; aux âges extrapolés, contrôle hors échantillon, de faible puissance, qui",
    "néglige l'incertitude de la table ; aucun verdict ;", indep),
  au_dela_fin_table = paste("montants des décès et montants exposés aux âges supérieurs à \u03c9, restitués sans attendu ni verdict : un",
    "montant exposé au-delà de \u03c9 contredit q_\u03c9 = 1"))
SUFFIXE_SORTIES_PONDEREES <- paste(" ; construction pondérée par les montants (table/ponderation) : taux établis sur les montants des",
  "décès et les montants exposés, valables pour la répartition des montants du portefeuille observé")
# T4. Avertissements et refus
MESSAGES <- list(
  positionnement_sans_deces = paste("Positionnement pondéré par les montants : %d segment(s) sans %s observé sur les cellules retenues",
    "de la plage d'âges %d à %d : %s. theta^w = D^w / A^w = 0 donnerait une table à %s : le positionnement est refusé.",
    "L'étape validation (relation independante) donne, sur ces données, le rapport en montants, nul, et sa borne",
    "supérieure de Fay-Feuer, -ln(alpha/2) w_M / A^w, w_M plus grand montant exposé."),
  positionnement_modele_pondere = paste("la méthode « %s » est refusée : son inférence repose sur la vraisemblance de Poisson de",
    "décomptes, qui ne vaut pas pour des montants ; retenir « smr »."),
  ponderation_hors_plage = paste("%s : « %s », agrégé sur un groupe de cellules, hors de la plage de calcul du moteur ; vérifier la",
    "colonne du rôle « montant » et son unité ; la construction est refusée."),
  validation_ponderee_sans_tirage = paste("Étape validation sous le rôle « montant » : aucun test n'est défini sur des montants et aucun",
    "tirage n'est effectué. Les paramètres replications et graine, exigés par la forme du plan, sont sans effet sur les",
    "résultats. Les tests relèvent d'une construction sans le rôle « montant » sur les mêmes données ; ils y portent sur",
    "des décomptes et, sous la relation « positionnee », sur la table positionnée non pondérée, non sur la table pondérée."),
  exclusion_segments_multiples = paste("Exclusion de %s à segments différents : %d ligne(s) sur %d, dont %d porte(nt) un décès sur %d. Si",
    "le segment est une caractéristique du contrat (produit, réseau) et non de la personne, ou s'il a changé pendant",
    "l'observation, cette exclusion biaise les taux : elle écarte de préférence des personnes observées assez longtemps",
    "pour avoir plusieurs segments, effet qui surestime la mortalité ; un effet de composition, de sens inconnu, peut",
    "s'y ajouter.",
    "Ce biais n'est pas mesuré, ni par cette étape ni par l'étape importance_exclusions. Voie sans cette exclusion :",
    "documentation, section de l'unité d'observation."),
  orientation_refus = paste(" Si le segment est une caractéristique du contrat (produit, réseau) et non de la personne, exclure ces lignes",
    "biaise la table, en général vers une mortalité surestimée : former avant l'outil un identifiant de tête par couple tête et segment, le",
    "déclarer dans la provenance, ou renoncer à cette segmentation (documentation, section de l'unité d'observation)."))
# T5. Mentions
MENTIONS <- list(
  table_ponderee_1 = paste("Table pondérée par les montants (table/ponderation), et non par têtes : les taux rapportent les montants des",
    "décès aux montants exposés. Montant déclaré : nature "),
  table_ponderee_2 = ", date de mesure « ", table_ponderee_3 = " », montant ",
  table_ponderee_4 = paste(" de réassurance. La table dépend de la répartition des montants entre les assurés du portefeuille observé",
    ": elle ne se transpose ni à une autre définition du montant, ni à un portefeuille dont les montants sont",
    "répartis autrement, ni à un calcul en nombre de têtes. Le moteur ne vérifie pas la définition déclarée."),
  positionnement_pondere = paste("Pondération par les montants : la table positionnée emploie theta^w = D^w / A^w",
    "(etapes/positionnement/resultat/smr_pondere), D^w somme des montants des décès et A^w = somme des E^w (-ln(1 - q~)), à",
    "la place de theta. Le facteur non pondéré (etapes/positionnement/resultat/smr) est restitué à côté et n'entre pas",
    "dans la table. Les deux facteurs n'estiment pas la même grandeur si la mortalité dépend du montant ; leur écart peut",
    "aussi ne tenir qu'au hasard, et l'outil ne le teste pas. Les intervalles se lisent comme ceux des taux pondérés de",
    "l'étape brut : lire concentration_montant avant les bornes."),
  fermeture_ponderee = paste("Pondération par les montants : les observations de la zone fermée sont rapprochées de la table en montants",
    "(etapes/fermeture/resultat/observations_ages_ponderees et observations_groupes_ponderees) ; les tables en décomptes",
    "ne portent ni attendu ni rapport, la table étant pondérée."),
  validation_ponderee = paste("Pondération par les montants : cette étape restitue le rapport des montants de décès observés aux",
    "montants attendus (etapes/validation/resultat/rapport_pondere et sous_groupes_ponderes), sans aucun test. Une table",
    "pondérée n'est donc pas testée par cette construction. Les tests des décomptes se lisent dans une construction sans",
    "le rôle « montant » ; sous la relation « positionnee », ils y portent sur la table positionnée non pondérée. Aucun",
    "tirage n'est effectué : replications et graine sont sans effet. Un rapport en montants est souvent plus variable",
    "qu'un rapport en nombres ; deux intervalles sont donnés côte à côte, lire concentration_montant, et",
    "concentration_montant_reste sous la relation « positionnee », avant les bornes."),
  table_du_moment = paste("Table du moment : elle décrit la mortalité de la période d'observation déclarée (fiche/plan/periode) et ne",
    "comporte aucune évolution future de la mortalité. L'outil suppose la mortalité stable sur cette période et ne le teste",
    "pas ; les Lignes directrices mortalité de l'Institut des actuaires (2006, chap. 1, I) demandent de vérifier l'absence",
    "d'évolution sensible. Un découpage par année (paramètre par_annee de l'étape exposition) donne des taux et, à l'étape",
    "validation, un rapport observé / attendu par année, qui aident à cette vérification sans la remplacer. La prise en",
    "compte d'une évolution future, si l'usage la demande, incombe à l'utilisateur de la table."))
```
