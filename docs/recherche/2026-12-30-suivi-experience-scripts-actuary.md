# Suivi d'expérience : scripts des mesures de la spécification

> Scripts de l'agent actuary-approfondi (IA), 30 décembre 2026, cités au § 12 de `2026-12-30-suivi-experience-specification-actuary.md`. Exécutés sous R 4.3.3 sur le code de `7abee2f` ; versés tels quels, chemins temporaires compris ; hors batteries. Une sortie n'est versée pour aucun d'eux.

## `s1_existant.R`

```r
# Ce que construire_table() rend deja sur de nouvelles observations et une table fixee
library(tablexp, lib.loc=file.path(dirname(dirname(normalizePath(sub("--file=","",grep("--file=",commandArgs(FALSE),value=TRUE))))),"lib"))
D<-as.Date
GM <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
ra <- tablexp:::table_constante(0.05, 0:120, "rachat")
PER<-list(debut=D("2020-01-01"),fin=D("2024-12-31"))
loi <- list(deces=list(table=GM,facteurs=c(H=1,F=0.6)),rachat=list(table=ra,facteurs=c(H=1,F=1)))
pf <- list(mode="uniforme",n=20000,proportion_hommes=0.5,age_min=20,age_max=75,origine=D("2010-01-01"))
J <- simuler_portefeuille(loi,pf,PER,22700001L)
R <- c(id_contrat="id_contrat",id_tete="id_tete",sexe="sexe",date_naissance="date_naissance",date_entree="date_entree",date_sortie="date_sortie",cause_sortie="cause_sortie")
plan<-function(pa, table="t", seg="sexe", plage=c(20,90)) list(transition=list(depart="vivant",arrivee="deces"),periode=PER,delai_declaration=0,segmentation=seg,
 validite_usage=list(date_certification=D(character(0)),echeance_validite=D(character(0)),usage_declare=character(0)),
 etapes=list(donnees=list(exclusions=character(0)),exposition=list(convention="plus_fine",par_annee=pa),
 validation=list(table_reference=table,relation_table="independante",plage_ages=plage,tranches_age=c(20,50,70),niveau=.95,replications=999)),graine=22700002L)
T_HF <- table_reference(rbind(data.frame(age=GM$age,sexe="H",qx=GM$qx),data.frame(age=GM$age,sexe="F",qx=.6*GM$qx)),"vraie","importee","loi vraie")
essai<-function(e) tryCatch(e, error=function(c) {cat("REFUS:",class(c)[1],"-",substr(conditionMessage(c),1,260),"\n");NULL})
x<-essai(construire_table(J,R,plan(FALSE),tables_reference=list(t=T_HF)))
s<-x$etapes$validation$resultat$statistiques
print(s[s$statistique%in%c("smr","signes","runs","khi2_pearson"),1:4],digits=4,row.names=FALSE)
xa<-essai(construire_table(J,R,plan(TRUE),tables_reference=list(t=T_HF)))
sg<-xa$etapes$validation$resultat$sous_groupes
print(sg[sg$regroupement%in%c("annee","segment","tranche"),c("regroupement","sexe","tranche_debut","annee","observes","attendus","smr","borne_inf_exacte","borne_sup_exacte","p_centrale")],digits=4,row.names=FALSE)
cat("exposition dans sous_groupes :", any(grepl("expo",names(sg))),"\n")
sa<-xa$etapes$validation$resultat$statistiques
cat("n positifs+negatifs, par_annee F/T:",s$valeur[s$statistique=="signes"&s$grandeur=="effectif"],sa$valeur[sa$statistique=="signes"&sa$grandeur=="effectif"],"\n")
cat("--- table de generation\n"); tg<-table_embarquee("TGH05"); print(names(tg)); essai(construire_table(J,R,plan(FALSE,seg=character(0)),tables_reference=list(t=tg)))
cat("--- catalogue\n"); print(tables_embarquees()[c("nom","sexe","axe_temporel","etat")])
cat("--- q=1 dans la plage\n"); q<-GM$qx; q[GM$age==85]<-1; T1<-table_reference(data.frame(age=GM$age[GM$age<=85],sexe="ensemble",qx=q[GM$age<=85]),"fermee","importee","x"); essai(construire_table(J,R,plan(FALSE,plage=c(20,85)),tables_reference=list(t=T1)))
essai(construire_table(J,R,plan(FALSE,plage=c(20,90)),tables_reference=list(t=T1)))

```

## `s2_niveaux.R`

```r
# Cellules de Poisson, table vraie fixee (p = 0), E^c fixe. Niveau reel des tests, seuil 5 %.
library(tablexp, lib.loc="/tmp/claude-0/s/172390494198/scratchpad/suivi/lib")
st<-tablexp:::statistiques_test; lr<-tablexp:::loi_runs
RNGkind("Mersenne-Twister","Inversion","Rejection")
pb<-function(p){f<-1;for(q in p)f<-c(f*(1-q),0)+c(0,f*q);f}
niveau<-function(nom,A,graine,R=2000,B=499){
  set.seed(graine); n<-length(A); E<-A*0+1; deb<-rep(1L,n)
  X<-matrix(rpois(n*R,A),n); o<-st(X,A,E,A,deb)
  s<-sign(X-A); np<-colSums(s>0); ns<-colSums(s!=0); nm<-ns-np
  p_demi<-pmin(1,2*pmin(pbinom(np,ns,.5),pbinom(np-1,ns,.5,lower.tail=FALSE)))
  f<-pb(ppois(floor(A),A,lower.tail=FALSE)); Fi<-cumsum(f); Fs<-rev(cumsum(rev(f)))
  p_exh0<-pmin(1,2*pmin(Fi[np+1],Fs[np+1]))
  p_runs<-vapply(seq_len(R),function(j)min(1,sum(lr(np[j],nm[j])[seq_len(o$runs[j]+1)])),0)
  p_x2<-pchisq(o$khi2,n,lower.tail=FALSE)
  # Monte-Carlo : B repliques propres a chaque jeu
  pmc<-matrix(NA,R,3)
  for(j in seq_len(R)){t<-st(matrix(rpois(n*B,A),n),A,E,A,deb)
    pmc[j,]<-c((1+sum(t$khi2>=o$khi2[j]))/(B+1),
      min(1,2*min(1+sum(t$signes>=o$signes[j]),1+sum(t$signes<=o$signes[j]))/(B+1)),
      (1+sum(t$runs<=o$runs[j]))/(B+1))}
  O<-colSums(X);At<-sum(A);p_smr<-pmin(1,2*pmin(ppois(O,At),ppois(O-1,At,lower.tail=FALSE)))
  r<-c(smr=mean(p_smr<=.05),x2_asy=mean(p_x2<=.05),x2_mc=mean(pmc[,1]<=.05),signes_demi=mean(p_demi<=.05),
    signes_loiH0=mean(p_exh0<=.05),signes_mc=mean(pmc[,2]<=.05),runs_cond=mean(p_runs<=.05),runs_mc=mean(pmc[,3]<=.05))
  cat(sprintf("%-34s A=%7.1f n=%d A<1:%d ",nom,At,n,sum(A<1)),paste(names(r),sprintf("%.3f",r)),"\n")}
x<-30:89; mu<-2e-4+2.5e-5*1.1^x
g<-c(uniforme=NA)
exp1<-dnorm(x,55,12); 
A1<-function(tot){a<-exp1*mu;a/sum(a)*tot}
niveau("cloche, 60 ages, 50 deces",A1(50),22700010L)
niveau("cloche, 60 ages, 500 deces",A1(500),22700011L)
niveau("cloche, 60 ages, 5000 deces",A1(5000),22700012L)
niveau("40 cellules a 25 + 20 infimes",c(rep(1e-3,20),rep(25,40)),22700013L)
# meme base, detail par annee (5 annees) contre cumul
a5<-rep(A1(500)/5,5); niveau("500 deces, 60 ages x 5 annees",a5,22700014L,R=1000)
cat("erreur MC sur un taux de 5 %, R=2000 :",sqrt(.05*.95/2000),"\n")

```

## `s2b.R`

```r
x<-30:89; mu<-2e-4+2.5e-5*1.1^x; a<-dnorm(x,55,12)*mu; L<-list(c50=a/sum(a)*50,c500=a/sum(a)*500,c5000=a/sum(a)*5000,inf=c(rep(1e-3,20),rep(25,40)))
RNGkind("Mersenne-Twister","Inversion","Rejection")
for(i in seq_along(L)){A<-L[[i]];At<-sum(A);p<-function(O)pmin(1,2*pmin(ppois(O,At),ppois(O-1,At,lower.tail=FALSE)))
 o<-0:(3*ceiling(At)+50); ex<-sum(dpois(o,At)[p(o)<=.05])
 v<-sapply(1:5,function(k){set.seed(22700030L+10*i+k);mean(p(colSums(matrix(rpois(60*20000,A),60)))<=.05)})
 set.seed(22700009L+i); w<-mean(p(colSums(matrix(rpois(60*2000,A),60)))<=.05)
 cat(names(L)[i],"niveau exact",round(ex,4)," 5 x 20000 jeux :",round(v,4)," 2000 jeux, graine de s2 :",w,"\n")}

```

## `s3_calculs.R`

```r
# (a) table estimee sur A0 deces attendus, suivi A1, meme structure, meme mortalite : rejet de H0(table), somme exacte tronquee
f<-function(A0,A1){o0<-qpois(1e-12,A0):qpois(1e-12,A0,lower.tail=FALSE);w<-dpois(o0,A0)
 o1<-0:qpois(1e-13,A1,lower.tail=FALSE);d1<-dpois(o1,A1)
 sum(vapply(seq_along(o0),function(i){a<-A1*o0[i]/A0;p<-pmin(1,2*pmin(ppois(o1,a),ppois(o1-1,a,lower.tail=FALSE)));w[i]*sum(d1[p<=.05])},0))}
# test conditionnel exact binomial (deux Poisson)
g<-function(A0,A1){o0<-qpois(1e-10,A0):qpois(1e-10,A0,lower.tail=FALSE);w<-dpois(o0,A0);o1<-0:qpois(1e-12,A1,lower.tail=FALSE);d1<-dpois(o1,A1);pi<-A1/(A0+A1)
 sum(vapply(seq_along(o0),function(i){n<-o0[i]+o1;p<-pmin(1,2*pmin(pbinom(o1,n,pi),pbinom(o1-1,n,pi,lower.tail=FALSE)));w[i]*sum(d1[p<=.05])},0))}
cat("(a) A0 A1 rapport_var  rejet_table_fixe  approx_normale  test_a_deux_echantillons\n")
for(v in list(c(1000,0),c(1000,200),c(1000,600),c(1000,1000),c(300,60),c(300,300),c(5000,1000))) if(v[2]>0)
 cat(v,sprintf("%.2f %.4f %.4f %.4f\n",1+v[2]/v[1],f(v[1],v[2]),2*pnorm(-qnorm(.975)/sqrt(1+v[2]/v[1])),g(v[1],v[2])))
# (b) recouvrement : A1 du suivi, dont une part r des deces a servi a la table (A0 total). Var(O1-A1^)=A1(1+A1/A0-2 r)
cat("(b) A0=1000 A1=200, s deces communs = 0, 100, 200 : var/A1 =",1+.2-2*c(0,100,200)/1000,"\n")
# (c) regards repetes : cumul annuel, K annees, table vraie, A=100 par an
RNGkind("Mersenne-Twister","Inversion","Rejection");set.seed(22700020L)
N<-200000;K<-10;X<-matrix(rpois(N*K,100),N);C<-t(apply(X,1,cumsum));A<-matrix(100*(1:K),N,K,byrow=TRUE)
p<-function(o,a)pmin(1,2*pmin(ppois(o,a),ppois(o-1,a,lower.tail=FALSE)))
pc<-matrix(p(C,A)<=.05,N);pa<-matrix(p(X,100)<=.05,N)
cat("(c) K=1,2,3,5,10 : au moins un rejet, cumul :",sprintf("%.3f",sapply(c(1,2,3,5,10),function(k)mean(rowSums(pc[,1:k,drop=FALSE])>0))),"\n    annees separees :",sprintf("%.3f",sapply(c(1,2,3,5,10),function(k)mean(rowSums(pa[,1:k,drop=FALSE])>0))),"; err MC <=",sprintf("%.4f",sqrt(.25/N)),"\n")
# (d) intervalle exact du ratio a O = A
cat("(d) O=A : bornes 95 %\n");for(o in c(5,10,25,50,100,400,1000))cat(o,sprintf("%.3f %.3f\n",qgamma(.025,o)/o,qgamma(.975,o+1)/o))
# (e) marge : facteur .9 sur q ou sur mu
q<-c(.01,.1,.3,.5);cat("(e) mu'/mu sous q'=0,9q :",sprintf("%.4f",log1p(-.9*q)/log1p(-q)),"aux q",q,"\n")

```

## `s5_survie.R`

```r
# Donnees individuelles simulees sous la table vraie : periode 2018-2022, meme portefeuille ouvert.
# Construction = 2018-2020, suivi = 2021-2022 (memes tetes, periodes disjointes).
library(tablexp, lib.loc="/tmp/claude-0/s/172390494198/scratchpad/suivi/lib"); D<-as.Date
a<-commandArgs(TRUE); r0<-as.integer(a[1]); r1<-as.integer(a[2])
GM<-tablexp:::table_gompertz_makeham(2e-4,2.5e-5,1.1,0:120); ra<-tablexp:::table_constante(.05,0:120,"rachat")
PER<-list(debut=D("2018-01-01"),fin=D("2022-12-31"))
loi<-list(deces=list(table=GM,facteurs=c(H=1,F=1)),rachat=list(table=ra,facteurs=c(H=1,F=1)))
pf<-list(mode="uniforme",n=6000,proportion_hommes=.5,age_min=40,age_max=80,origine=D("2010-01-01"))
RO<-c(id_contrat="id_contrat",id_tete="id_tete",sexe="sexe",date_naissance="date_naissance",date_entree="date_entree",date_sortie="date_sortie",cause_sortie="cause_sortie")
pl<-list(transition=list(depart="vivant",arrivee="deces"),periode=PER,delai_declaration=0,segmentation=character(0),
 validite_usage=list(date_certification=D(character(0)),echeance_validite=D(character(0)),usage_declare=character(0)),
 etapes=list(donnees=list(exclusions=character(0)),exposition=list(convention="plus_fine",par_annee=TRUE)))
mu<--log1p(-GM$qx)
for(r in r0:r1){J<-simuler_portefeuille(loi,pf,PER,22701000L+r)
 e<-construire_table(J,RO,pl)$etapes$exposition$resultat$exposition
 A<-e$exposition_centrale*mu[match(e$age,GM$age)]; s<-e$annee>=2021
 cat(r,sum(e$evenements[!s]),sum(A[!s]),sum(e$evenements[s]),sum(A[s]),"\n")}

```

## `s5_lecture.R`

```r
d<-do.call(rbind,lapply(commandArgs(TRUE),read.table));stopifnot(!anyDuplicated(d$V1));O0<-d$V2;A0<-d$V3;O<-d$V4;A<-d$V5;n<-nrow(d)
p<-function(O,A)pmin(1,2*pmin(ppois(O,A),ppois(O-1,A,lower.tail=FALSE)))
cat("jeux",n,"; A0, A1 moyens",mean(A0),mean(A),"\nmoyenne O1-A1",mean(O-A),"ec",sd(O-A)/sqrt(n),"; var/A1",var(O-A)/mean(A),"\ncorrelation",cor(O0-A0,O-A),"ec",1/sqrt(n),"\ncouverture 95 %",mean(qgamma(.025,O)<=A&qgamma(.975,O+1)>=A),"\nrejet : table vraie",mean(p(O,A)<=.05),"; table estimee, periodes disjointes",mean(p(O,A*O0/A0)<=.05),"; suivi inclus dans la construction",mean(p(O,A*(O0+O)/(A0+A))<=.05),"; ec <=",sqrt(.15*.85/n),"\n")

```

## `s6_generation.R`

```r
# Attendus sous TGH05 par age et generation : tablexp (segment = annee de naissance) contre calcul individuel jour par jour, sans code de tablexp
library(tablexp, lib.loc="/tmp/claude-0/s/172390494198/scratchpad/suivi/lib"); D<-as.Date
tg<-table_embarquee("TGH05")
r<-tapply(tg$age,tg$generation,range); cat("TGH05 : generations",range(tg$generation),"; ages a valeur, gen 1930 :",r[["1930"]]," gen 1960 :",r[["1960"]],"; q=1 :",sum(tg$qx==1),"lignes, aux ages",range(tg$age[tg$qx==1]),"\n")
for(nm in c("TH 00-02","TD 88-90","TV 88-90","Table unique 2024")){t<-table_embarquee(nm);cat(nm,": ages",range(t$age),"; q=1 aux ages",unique(t$age[t$qx==1]),"\n")}
GM<-tablexp:::table_gompertz_makeham(2e-4,2.5e-5,1.1,0:120); ra<-tablexp:::table_constante(.05,0:120,"rachat")
PER<-list(debut=D("2020-01-01"),fin=D("2024-12-31"))
J<-simuler_portefeuille(list(deces=list(table=GM,facteurs=c(H=1,F=1)),rachat=list(table=ra,facteurs=c(H=1,F=1))),
 list(mode="uniforme",n=2000,proportion_hommes=1,age_min=45,age_max=80,origine=D("2012-01-01")),PER,22700040L)
J$gen<-as.integer(format(J$date_naissance,"%Y"))
RO<-c(id_contrat="id_contrat",id_tete="id_tete",sexe="sexe",date_naissance="date_naissance",date_entree="date_entree",date_sortie="date_sortie",cause_sortie="cause_sortie",segment="gen")
pl<-list(transition=list(depart="vivant",arrivee="deces"),periode=PER,delai_declaration=0,segmentation="segment",
 validite_usage=list(date_certification=D(character(0)),echeance_validite=D(character(0)),usage_declare=character(0)),
 etapes=list(donnees=list(exclusions=character(0)),exposition=list(convention="plus_fine",par_annee=FALSE)))
e<-construire_table(J,RO,pl)$etapes$exposition$resultat$exposition
k<-match(paste(e$segment,e$age),paste(tg$generation,tg$age)); cat("cellules sans valeur :",sum(is.na(k)&e$exposition_centrale>0),"\n")
A1<-sum(e$exposition_centrale*-log1p(-tg$qx[k]),na.rm=TRUE)
# calcul independant, boucle sur les jours de presence
q<-matrix(NA,121,106); q[cbind(tg$age+1,tg$generation-1899)]<-tg$qx
anniv<-function(n,x){l<-as.POSIXlt(n);y<-l$year+1900+x;b<-(y%%4==0&y%%100!=0)|y%%400==0;m<-l$mon+1;d<-l$mday;if(m==2&&d==29&&!b){m<-3;d<-1};as.Date(sprintf("%04d-%02d-%02d",y,m,d))}
A2<-0;E2<-0;O2<-0
for(i in seq_len(nrow(J))){n<-J$date_naissance[i];deb<-max(J$date_entree[i],PER$debut);s<-J$date_sortie[i];fin<-min(if(is.na(s)||J$cause_sortie[i]=="en_cours")D("9999-01-01") else s,PER$fin+1)
 if(deb>=fin)next
 for(x in 40:100){a<-anniv(n,x);b<-anniv(n,x+1);j<-as.numeric(min(b,fin)-max(a,deb));if(j>0){f<-j/as.numeric(b-a);E2<-E2+f;A2<-A2-f*log(1-q[x+1,J$gen[i]-1899])}}}
cat(sprintf("attendus tablexp %.10f individuel %.10f ecart relatif %.1e ; exposition %.6f %.6f\n",A1,A2,A1/A2-1,sum(e$exposition_centrale),E2))

```

## `s8_brass.R`

```r
# #650 : positionnement glm (log D = b0+b1 log mu_ref + offset), 40 cellules normales + 20 infimes ; loi des signes avec attendus ajustes
RNGkind("Mersenne-Twister","Inversion","Rejection")
pb<-function(p){f<-1;for(q in p)f<-c(f*(1-q),0)+c(0,f*q);f}
go<-function(nom,mu,E,graine,R=4000){set.seed(graine);A<-E*mu;z<-log(mu);X<-cbind(1,z);r<-matrix(NA,R,3)
 for(j in 1:R){D<-rpois(length(A),A);m<-suppressWarnings(glm.fit(X,D,offset=log(E),family=poisson(),start=c(0,1)));a<-m$fitted.values;s<-sign(D-a);np<-sum(s>0);ns<-sum(s!=0)
  p1<-min(1,2*min(pbinom(np,ns,.5),pbinom(np-1,ns,.5,lower.tail=FALSE)));f<-pb(ppois(floor(a),a,lower.tail=FALSE));p2<-min(1,2*min(sum(f[1:(np+1)]),sum(f[(np+1):length(f)])));r[j,]<-c(p1,p2,m$converged)}
 cat(nom,": attendus min/max",signif(range(A),2),"rejets a 5 % : demi",mean(r[,1]<=.05)," loi H0 avec attendus ajustes",mean(r[,2]<=.05),"converge",mean(r[,3]),"\n")}
mu<-2.5e-5*1.1^(30:89)
go("60 cellules, aucun infime",mu,40/mu,22700050L); go("40 + 20 infimes aux jeunes ages",mu,c(rep(1e-3,20),rep(25,40))/mu,22700051L)
go("20 cellules a 5 + 20 infimes",mu[1:40],c(rep(1e-3,20),rep(5,20))/mu[1:40],22700052L)

```

## `s9_reemploi.R`

```r
# Reemploi de statistiques_validation() sur des cellules agregees (generations et annees reunies par age), mu effectif = A/E
library(tablexp, lib.loc="/tmp/claude-0/s/172390494198/scratchpad/suivi/lib")
RNGkind("Mersenne-Twister","Inversion","Rejection"); set.seed(22700060L)
x<-60:89; g<-1:5; mu<-outer(2e-4+2.5e-5*1.1^x,.98^g); E<-matrix(runif(150,50,150),30); D<-matrix(rpois(150,E*mu),30)
Es<-rowSums(E);As<-rowSums(E*mu);Ds<-rowSums(D);m<-As/Es
s<-tablexp:::statistiques_validation(as.integer(Ds),Es,-expm1(-m),m,As,rep("retenue",30),rep(1L,30),x,.95,"independante",999L,22700061L,etat_de="tete",methode_positionnement=NULL)
st<-s$statistiques; print(st[st$grandeur%in%c("observes","attendus","smr","borne_inf_exacte","borne_sup_exacte","p_monte_carlo"),1:4],row.names=FALSE)
cat("poisson.test :",poisson.test(sum(Ds),sum(As))$conf.int,"\n")

```

## `s10_exclusions.R`

```r
# Biais de O/A quand l'exclusion depend de l'issue ; O - A centre sur l'ensemble des lignes (table vraie)
library(tablexp, lib.loc="/tmp/claude-0/s/172390494198/scratchpad/suivi/lib"); D<-as.Date
GM<-tablexp:::table_gompertz_makeham(2e-4,2.5e-5,1.1,0:120); ra<-tablexp:::table_constante(.05,0:120,"rachat"); PER<-list(debut=D("2020-01-01"),fin=D("2022-12-31"))
RO<-c(id_contrat="id_contrat",id_tete="id_tete",sexe="sexe",date_naissance="date_naissance",date_entree="date_entree",date_sortie="date_sortie",cause_sortie="cause_sortie")
pl<-list(transition=list(depart="vivant",arrivee="deces"),periode=PER,delai_declaration=0,segmentation=character(0),validite_usage=list(date_certification=D(character(0)),echeance_validite=D(character(0)),usage_declare=character(0)),
 etapes=list(donnees=list(exclusions=c("sortie_manquante")),exposition=list(convention="plus_fine",par_annee=FALSE)))
J<-simuler_portefeuille(list(deces=list(table=GM,facteurs=c(H=1,F=1)),rachat=list(table=ra,facteurs=c(H=1,F=1))),list(mode="uniforme",n=60000,proportion_hommes=.5,age_min=40,age_max=80,origine=D("2010-01-01")),PER,22700070L)
oa<-function(J){e<-construire_table(J,RO,pl)$etapes$exposition$resultat$exposition;c(O=sum(e$evenements),A=sum(e$exposition_centrale*-log1p(-GM$qx[match(e$age,GM$age)])))}
b<-oa(J);cat("complet",b,b[1]/b[2],"\n")
i<-which(J$cause_sortie=="deces"&!is.na(J$date_sortie)); set.seed(22700071L); k<-sample(i,round(.1*length(i))); K<-J;K$date_sortie[k]<-NA; v<-oa(K);cat("10 % des dates de deces manquantes, lignes exclues",v,v[1]/v[2],"\n")

```
