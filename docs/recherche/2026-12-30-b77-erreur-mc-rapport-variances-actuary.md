# Erreur Monte-Carlo du rapport de variances de B72 (constat C5 de la validation de B77)

> Script et sortie de l'agent actuary-approfondi (IA), 30 décembre 2026, versés tels quels, chemins temporaires compris ; hors batteries. Rejeu des 26 scénarios de la partie B de `tests/mesures/constat_couverture_ponderation.R`, mêmes graines, 10 000 réplications ; erreur par la méthode delta.

## Script

```r
.libPaths(c("/tmp/claude-0/s/172390494198/scratchpad/lib", .libPaths()))
sg <- tablexp:::sous_graine
montants <- function(n){i<-seq_len(n);u<-(i-0.5)/n
 list(egaux=rep(1,n),ln1=qlnorm(u,0,1),ln2=qlnorm(u,0,2),pareto=(1-u)^(-1/1.2),un_pct=ifelse(i>0.99*n,100,1))}
BLOC<-2e6; blocs<-function(R,t) split(seq_len(R),ceiling(seq_len(R)*t/BLOC))
GB <- do.call(rbind, lapply(list(c(5000,0.02),c(500,0.30)),function(x) data.frame(n=x[1],mu=x[2],montants=c("egaux",rep(c("ln1","ln2","pareto","un_pct"),each=3)),g=c(0,rep(c(-0.3,0,0.3),4)),stringsAsFactors=FALSE)))
R<-10000L
for(k in seq_len(nrow(GB))){ w<-montants(GB$n[k])[[GB$montants[k]]];mu<-GB$mu[k];g<-GB$g[k]
 r<-sg(22511000L+9L+48L+k,{n<-length(w);i<-seq_len(n)
  duree<-ifelse(i%%2L==1L,1,(i*(sqrt(5)-1)/2)%%1); m<-mu*w^g*sum(duree)/sum(duree*w^g)
  z<-do.call(rbind,lapply(blocs(R,n),function(b){t<-matrix(rexp(n*length(b)),n)/m;d<-t<duree;e<-pmin(t,duree)
   cbind(D=colSums(d),y=colSums(w*d),E=colSums(w*e),v=colSums(w^2*d),cible=colSums(w*m*e)/colSums(w*e))}))
  e<-z[,"y"]-z[,"cible"]*z[,"E"]; v<-z[,"v"]; ra<-mean(v)/var(e)
  # variance exacte : somme w^2 (1-exp(-m c))
  vx<-sum(w^2*(1-exp(-m*duree)))
  inf<-v/mean(v)-(e-mean(e))^2/var(e)
  c(ratio=ra,emc=ra*sd(inf)/sqrt(R),EV=mean(v)/vx,varemp=var(e)/vx,kurt=mean((e-mean(e))^4)/var(e)^2)})
 cat(sprintf("%2d n=%g %s g=%+.1f ratio=%.3f EMC=%.4f z=%+.2f moyV/Vexacte=%.4f varemp/Vexacte=%.4f kurt=%.2f\n",k,GB$n[k],GB$montants[k],g,r[1],r[2],(r[1]-1)/r[2],r[3],r[4],r[5]))}

```

## Sortie

```
 1 n=5000 egaux g=+0.0 ratio=1.017 EMC=0.0145 z=+1.14 moyV/Vexacte=0.9980 varemp/Vexacte=0.9818 kurt=3.05
 2 n=5000 ln1 g=-0.3 ratio=0.984 EMC=0.0141 z=-1.13 moyV/Vexacte=1.0000 varemp/Vexacte=1.0162 kurt=3.51
 3 n=5000 ln1 g=+0.0 ratio=1.006 EMC=0.0142 z=+0.40 moyV/Vexacte=0.9989 varemp/Vexacte=0.9932 kurt=3.28
 4 n=5000 ln1 g=+0.3 ratio=1.026 EMC=0.0144 z=+1.78 moyV/Vexacte=1.0109 varemp/Vexacte=0.9856 kurt=3.23
 5 n=5000 ln2 g=-0.3 ratio=1.003 EMC=0.0131 z=+0.22 moyV/Vexacte=1.0775 varemp/Vexacte=1.0744 kurt=33.68
 6 n=5000 ln2 g=+0.0 ratio=1.001 EMC=0.0125 z=+0.08 moyV/Vexacte=0.9904 varemp/Vexacte=0.9895 kurt=8.99
 7 n=5000 ln2 g=+0.3 ratio=1.012 EMC=0.0135 z=+0.86 moyV/Vexacte=0.9589 varemp/Vexacte=0.9479 kurt=4.13
 8 n=5000 pareto g=-0.3 ratio=0.991 EMC=0.0123 z=-0.73 moyV/Vexacte=0.9289 varemp/Vexacte=0.9373 kurt=93.44
 9 n=5000 pareto g=+0.0 ratio=1.001 EMC=0.0119 z=+0.06 moyV/Vexacte=0.9863 varemp/Vexacte=0.9855 kurt=31.82
10 n=5000 pareto g=+0.3 ratio=0.990 EMC=0.0120 z=-0.84 moyV/Vexacte=0.9899 varemp/Vexacte=0.9999 kurt=9.49
11 n=5000 un_pct g=-0.3 ratio=1.005 EMC=0.0140 z=+0.35 moyV/Vexacte=0.9954 varemp/Vexacte=0.9905 kurt=7.67
12 n=5000 un_pct g=+0.0 ratio=0.983 EMC=0.0139 z=-1.24 moyV/Vexacte=0.9874 varemp/Vexacte=1.0048 kurt=4.32
13 n=5000 un_pct g=+0.3 ratio=1.009 EMC=0.0140 z=+0.62 moyV/Vexacte=1.0001 varemp/Vexacte=0.9914 kurt=3.21
14 n=500 egaux g=+0.0 ratio=1.009 EMC=0.0140 z=+0.63 moyV/Vexacte=1.0000 varemp/Vexacte=0.9912 kurt=2.94
15 n=500 ln1 g=-0.3 ratio=1.007 EMC=0.0146 z=+0.51 moyV/Vexacte=1.0037 varemp/Vexacte=0.9962 kurt=3.21
16 n=500 ln1 g=+0.0 ratio=0.971 EMC=0.0135 z=-2.16 moyV/Vexacte=0.9969 varemp/Vexacte=1.0267 kurt=2.97
17 n=500 ln1 g=+0.3 ratio=1.014 EMC=0.0145 z=+0.98 moyV/Vexacte=0.9971 varemp/Vexacte=0.9832 kurt=3.03
18 n=500 ln2 g=-0.3 ratio=1.032 EMC=0.0140 z=+2.31 moyV/Vexacte=0.9764 varemp/Vexacte=0.9457 kurt=5.40
19 n=500 ln2 g=+0.0 ratio=1.010 EMC=0.0133 z=+0.78 moyV/Vexacte=1.0089 varemp/Vexacte=0.9985 kurt=3.05
20 n=500 ln2 g=+0.3 ratio=1.001 EMC=0.0145 z=+0.08 moyV/Vexacte=0.9991 varemp/Vexacte=0.9979 kurt=3.00
21 n=500 pareto g=-0.3 ratio=1.005 EMC=0.0127 z=+0.39 moyV/Vexacte=0.9938 varemp/Vexacte=0.9889 kurt=4.23
22 n=500 pareto g=+0.0 ratio=1.019 EMC=0.0134 z=+1.45 moyV/Vexacte=1.0034 varemp/Vexacte=0.9843 kurt=3.28
23 n=500 pareto g=+0.3 ratio=1.000 EMC=0.0137 z=-0.00 moyV/Vexacte=1.0078 varemp/Vexacte=1.0078 kurt=3.01
24 n=500 un_pct g=-0.3 ratio=1.005 EMC=0.0123 z=+0.42 moyV/Vexacte=0.9929 varemp/Vexacte=0.9878 kurt=5.52
25 n=500 un_pct g=+0.0 ratio=0.981 EMC=0.0122 z=-1.52 moyV/Vexacte=1.0021 varemp/Vexacte=1.0211 kurt=2.91
26 n=500 un_pct g=+0.3 ratio=1.012 EMC=0.0141 z=+0.82 moyV/Vexacte=0.9995 varemp/Vexacte=0.9881 kurt=2.63

real	1m4.060s
user	1m2.344s
sys	0m0.474s
```
