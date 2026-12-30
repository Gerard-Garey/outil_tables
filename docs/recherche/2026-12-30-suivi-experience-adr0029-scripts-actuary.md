# Suivi d'expérience : scripts de l'examen de fond de l'ADR 0029

> *Rédigé par l'agent actuary-approfondi (IA), le 30 décembre 2026, étape (0″) de B78.* Scripts du dossier `m/` cité par `2026-12-30-suivi-experience-adr0029-avis-actuary.md`, versés tels quels, chemins temporaires compris ; code mesuré : `0940fe9` ; hors batteries. Aucune sortie n'est versée.

## `base.R`

```r
W<-"/tmp/claude-0/s/019364825050/scratchpad/actuary_b78_adr"
library(tablexp,lib.loc=file.path(W,"lib"))
source(file.path(W,"src/tests/reference/outils_reference.R"),encoding="UTF-8")
essai<-function(e) tryCatch(e,error=function(c){cat("REFUS/ERR:",paste(class(c),collapse="/"),if(!is.null(c$motif))c$motif,"-",substr(conditionMessage(c),1,300),"\n");NULL})
D<-as.Date

```

## `m1.R`

```r
source("/tmp/claude-0/s/019364825050/scratchpad/actuary_b78_adr/m/base.R")
P<-plans_reference(); ids<-c("R21","R22","R25","R26","R33","R13","R23"); ent<-entrees_des_plans(P[ids])
X<-list()
for(i in ids){p<-P[[i]];e<-ent[[p$entree]];X[[i]]<-essai(construire_table(e$donnees,e$roles,p$plan,tables_reference=tables_du_plan(p)))
 x<-X[[i]]; cat("\n==",i,"cles",x$table$cles,"| seg",p$plan$segmentation,"| etats:"); print(table(x$table$valeurs$etat)); v<-x$table$valeurs
 cat("ages",range(v$age)," q==1:",sum(v$qx==1)," zone_fermee:",!is.null(x$table$zone_fermee),"\n")
 ex<-x$etapes$exposition$resultat$exposition; cat("deces expo total",sum(ex$evenements),"\n")
 for(s in c("lissage","positionnement")) if(!is.null(x$etapes[[s]])){pl<-x$etapes[[s]]$parametres$plage_ages;cat(s,"plage",pl,"deces dans plage",sum(ex$evenements[ex$age>=pl[1]&ex$age<=pl[2]]),"\n")}
 if(!is.null(x$table$zone_fermee)) print(x$table$zone_fermee)
 vm<-x$etapes$marge$resultat$valeurs_marge; if(!is.null(vm)) {cat("q=1 avant",sum(vm$qx_avant==1),"q=1 apres",sum(vm$qx_apres==1),"\n");print(vm[vm$qx_apres==1,])}
 print(names(x$fiche))
}
saveRDS(X,file.path(W,"m/X.rds"))

```

## `m2.R`

```r
suppressWarnings(source("/tmp/claude-0/s/019364825050/scratchpad/actuary_b78_adr/m/base.R"))
P<-plans_reference(); e<-tirer_entree("agregats_reference"); print(names(e$donnees)); print(e$roles)
p<-P$R13$plan; p$etapes<-p$etapes[c("donnees","exposition")]; p$graine<-NULL
r<-e$roles; r2<-r[names(r)!="exposition_centrale"]; cat("--- sans exposition centrale\n")
ex<-essai({pr<-tablexp:::controler_plan_roles(e$donnees,r2,p,NULL);construire_table(e$donnees,r2,p)$etapes$exposition$resultat$exposition})
print(head(ex,2))
gp<-tablexp:::grille_plage(ex,"sexe",FALSE,c(20,94)); print(names(gp$cellules)); essai(tablexp:::attendus_cellules(gp$cellules$exposition_centrale,gp$cellules$evenements,rep(.01,nrow(gp$cellules)),"t","validation")) -> a; str(a)
cat("--- avec une etape validation, message d'aujourd'hui\n")
p3<-P$R13$plan; p3$etapes<-c(p3$etapes[c("donnees","exposition")],list(validation=list(table_reference="tv",relation_table="independante",plage_ages=c(20,90),tranches_age=20,niveau=.95,replications=99))); p3$graine<-22710100L
essai(construire_table(e$donnees,r2,p3,tables_reference=tables_reference_r8())) -> z
cat("--- D>0 et E=0 en agregats par annee\n")

```

## `m3.R`

```r
suppressWarnings(source("/tmp/claude-0/s/019364825050/scratchpad/actuary_b78_adr/m/base.R"))
P<-plans_reference(); e<-tirer_entree("reference")
for(pa in c(FALSE,TRUE)) for(sg in list("sexe",character(0))){p<-P$R8$plan;p$etapes<-p$etapes[c("donnees","exposition")];p$graine<-NULL;p$etapes$exposition$par_annee<-pa;p$segmentation<-sg
 x<-construire_table(e$donnees,e$roles,p);ex<-x$etapes$exposition$resultat$exposition
 k<-ex$evenements>0&ex$exposition_centrale==0
 cat("par_annee",pa,"seg",sg,"cellules E=0,D>0:",sum(k),"deces",sum(ex$evenements[k]),"total",sum(ex$evenements),"E=0,D=0:",sum(ex$exposition_centrale==0&ex$evenements==0),"lignes",nrow(ex)," grille 20-94:",length(20:94)*max(1,length(sg)*2)*ifelse(pa,length(unique(ex$annee)),1),"\n")
 if(any(k)) print(ex[k,])
}

```

## `m4.R`

```r
# ordre des sommes : global de statistiques_validation() (sequence = segment x annee, puis age) contre ordre de la grille (segment, age, annee)
RNGkind("Mersenne-Twister","Inversion","Rejection"); set.seed(22710101L)
print(capabilities("long.double"))
g<-expand.grid(annee=1:10,age=20:94,seg=1:2); mu<-2e-4+2.5e-5*1.1^g$age; R<-20000; o<-order(g$seg,g$annee,g$age); d<-0;d2<-0;db<-0
lo<-0
for(r in 1:R){E<-runif(nrow(g),0,2000);A<-E*mu; a<-sum(A);b<-sum(A[o]); d<-d+(a!=b); lo<-max(lo,abs(a-b)/a)
 # sommes par annee : meme ordre dans les deux
 k<-g$annee==3L; d2<-d2+(sum(A[k])!=sum(ifelse(k,A,0)))}
cat("jeux ou sum() differe entre les deux ordres :",d,"/",R," ecart relatif max",lo,"\n")
cat("global = somme des annees au bit pres ? ");dd<-0;for(r in 1:2000){A<-runif(nrow(g),0,2000)*mu;dd<-dd+(sum(rowsum(A,g$annee))!=sum(A))};cat(dd,"/ 2000 differents\n")

```

## `m5.R`

```r
# cas reel R8 par annee : global de la validation contre somme dans l'ordre de la grille
suppressWarnings(source("/tmp/claude-0/s/019364825050/scratchpad/actuary_b78_adr/m/base.R"))
P<-plans_reference(); p<-P$R8$plan; p$etapes$importance_exclusions<-NULL; p$etapes$exposition$par_annee<-TRUE; e<-tirer_entree("reference")
dif<-0
for(k in 1:12){ d<-e$donnees; if(k>1){set.seed(22710110L+k); d<-d[sort(sample(nrow(d),60000)),]}
 x<-construire_table(d,e$roles,p,tables_reference=tables_du_plan(P$R8)); c1<-x$etapes$validation$resultat$cellules; s<-x$etapes$validation$resultat$statistiques
 A<-s$valeur[s$statistique=="smr"&s$grandeur=="attendus"]; r<-c1$etat=="retenue"; cat(k, sprintf("%.17g %.17g",A,sum(c1$attendus[r])), identical(A,sum(c1$attendus[r])),"\n")}

```

## `m6.R`

```r
# Table unique juste au global, portefeuille mixte de meme structure : rejets a 5 % des tests (p de Monte-Carlo) par age x sexe et par age
library(tablexp,lib.loc="/tmp/claude-0/s/019364825050/scratchpad/actuary_b78_adr/lib"); st<-tablexp:::statistiques_test
RNGkind("Mersenne-Twister","Inversion","Rejection")
x<-30:89; mH<-2e-4+2.5e-5*1.1^x; mF<-.6*mH; w<-dnorm(x,55,12); mU<-(mH+mF)/2
pmc<-function(X,A,deb,B=299){n<-length(A);o<-st(X,A,A*0+1,A,deb);R<-ncol(X);t(vapply(seq_len(R),function(j){t<-st(matrix(rpois(n*B,A),n),A,A*0+1,A,deb)
 c((1+sum(t$khi2>=o$khi2[j])),min(B+1,2*min(1+sum(t$signes>=o$signes[j]),1+sum(t$signes<=o$signes[j]))),1+sum(t$runs<=o$runs[j]))/(B+1)},numeric(3)))}
R<-1000
for(i in 1:4){tot<-c(50,200,500,5000)[i]; set.seed(22710200L+i); k<-tot/sum(w*(mH+mF)); vH<-k*w*mH; vF<-k*w*mF; aU<-k*w*mU
 DH<-matrix(rpois(60*R,vH),60);DF<-matrix(rpois(60*R,vF),60)
 s<-colMeans(pmc(rbind(DH,DF),c(aU,aU),rep(c(1L,61L),each=60))<=.05); a<-colMeans(pmc(DH+DF,2*aU,rep(1L,60))<=.05)
 cat(tot,"deces | age x sexe X2, signes, suites :",sprintf("%.3f",s)," | age seul :",sprintf("%.3f",a),"\n")}
cat("erreur MC max",sqrt(.25/R)," a 5 % :",sqrt(.05*.95/R),"\n")

```

## `m7.R`

```r
# construction en age_atteint_annee, importee puis suivie en dernier_anniversaire : memes donnees, O/A
suppressWarnings(source("/tmp/claude-0/s/019364825050/scratchpad/actuary_b78_adr/m/base.R"))
P<-plans_reference(); e<-tirer_entree("reference"); f<-function(cv){p<-P$R8$plan;p$etapes<-p$etapes[c("donnees","exposition")];p$graine<-NULL;p$etapes$exposition$convention<-cv
 construire_table(e$donnees,e$roles,p)$etapes$exposition$resultat$exposition}
a<-f("dernier_anniversaire");b<-f("age_atteint_annee"); m<-b$evenements/b$exposition_centrale; k<-match(paste(a$sexe,a$age),paste(b$sexe,b$age)); ok<-!is.na(k)&a$age<=90
A<-sum(a$exposition_centrale[ok]*m[k][ok]);O<-sum(a$evenements[ok]); cat("O",O,"A",A,"O/A",O/A,"  racine(1,1) =",sqrt(1.1),"\n")
print(poisson.test(O,A)$conf.int)

```

## `m8a.R`

```r
W<-"/tmp/claude-0/s/019364825050/scratchpad/actuary_b78_adr"; library(tablexp,lib.loc=file.path(W,"lib8"))
suppressWarnings(source(file.path(W,"src8/tests/reference/outils_reference.R"),encoding="UTF-8"))
p<-plans_reference()$R25; e<-tirer_entree(p$entree); x<-construire_table(e$donnees,e$roles,p$plan,tables_reference=tables_du_plan(p)); saveRDS(x,file.path(W,"m/x8.rds")); print(names(x$table)); print(x$fiche$version_fiche)

```

## `m8b.R`

```r
suppressWarnings(source("/tmp/claude-0/s/019364825050/scratchpad/actuary_b78_adr/m/base.R"))
x<-readRDS(file.path(W,"m/x8.rds")); cat("fiche",x$fiche$version_fiche," courante",tablexp:::VERSION_FICHE," elements de table:",names(x$table),"\n"); r<-essai(ecrire_rapport(x)); cat("ecrire_rapport : ",if(is.null(r))"refus" else paste("accepte,",length(r),"octets"),"\n")
cat("empreinte egale :",identical(tablexp:::empreinte_resultat(x),x$fiche$empreintes$resultat),"\n")

```

## `m9.R`

```r
suppressWarnings(source("/tmp/claude-0/s/019364825050/scratchpad/actuary_b78_adr/m/base.R"))
ED<-tablexp:::TRANSITIONS$etat_de[1]; cat("etat_de",ED,"\n")
# (a) ordre des sommes par statistiques_validation() elle-meme
RNGkind("Mersenne-Twister","Inversion","Rejection"); set.seed(22710101L)
g<-expand.grid(annee=1:10,age=20:94,seg=1:2); mu<-2e-4+2.5e-5*1.1^g$age; o<-order(g$seg,g$annee,g$age)
for(r in 1:20000){E<-runif(nrow(g),0,2000);A<-E*mu; if(sum(A)!=sum(A[o])) break}
s<-tablexp:::statistiques_validation(rep(0L,nrow(g)),E,-expm1(-mu),mu,A,rep("retenue",nrow(g)),(g$seg-1L)*10L+g$annee,g$age,.95,"independante",9,22710102L,etat_de=ED,methode_positionnement=NULL)$statistiques
v<-s$valeur[s$statistique=="smr"&s$grandeur=="attendus"]; cat("jeu",r,sprintf("validation %.17g grille %.17g",v,sum(A)),identical(v,sum(A)),"\n")
# (b) X² du cumul, multi-annees, mu=A/E : cellules avec annees non comparees
# (c) modalite de la table sans observation : grille
ex<-data.frame(sexe=c("H","H"),age=c(50L,51L),exposition_centrale=c(100,100),evenements=c(1L,2L)); T<-table_reference(data.frame(age=rep(50:51,2),sexe=rep(c("H","F"),each=2),qx=.01),"t","importee","x")
a<-tablexp:::apparier_table(ex,"sexe",FALSE,T,c(50,51),"t","validation"); cat("modalites de la grille :",unique(a$cellules$sexe)," de la table :",unique(T$sexe),"\n")
# (d) tranches : age sous la premiere borne
cat("findInterval(c(18,25), c(20,50)) :",findInterval(c(18,25),c(20,50)),"\n")
# (e) table avant marge plus courte que la table suivie, R25 : cellules >90
X<-readRDS(file.path(W,"m/X.rds")); ex<-X$R25$etapes$exposition$resultat$exposition; v<-X$R25$table$valeurs; b<-X$R25$etapes$lissage$resultat$table; if(is.null(b)) print(names(X$R25$etapes$lissage$resultat))
f<-function(t,q){k<-match(paste(ex$sexe,ex$age),paste(t$sexe,t$age));ok<-!is.na(k)&q[k]<1;A<-ex$exposition_centrale*-log1p(-q[k]);c(O=sum(ex$evenements[ok]),A=sum(A[ok]),n=sum(ok))}
print(f(v,v$qx)); vm<-X$R25$etapes$marge$resultat$valeurs_marge; print(f(vm,vm$qx_avant)); vb<-vm[vm$age<=90,]; print(f(vb,vb$qx_avant))
# marge par sexe
for(s in c("H","F")){i<-ex$sexe==s;k<-match(paste(ex$sexe,ex$age),paste(v$sexe,v$age));A1<-sum((ex$exposition_centrale*-log1p(-v$qx[k]))[i]);A0<-sum((ex$exposition_centrale*-log1p(-vm$qx_avant[k]))[i]);cat(s,"O/A apres",sum(ex$evenements[i])/A1,"avant",sum(ex$evenements[i])/A0,"\n")}

```

## `m10.R`

```r
suppressWarnings(source("/tmp/claude-0/s/019364825050/scratchpad/actuary_b78_adr/m/base.R"))
P<-plans_reference(); e<-tirer_entree("reference");p<-P$R8$plan;p$etapes<-p$etapes[c("donnees","exposition")];p$graine<-NULL;p$etapes$exposition$par_annee<-TRUE
x<-construire_table(e$donnees,e$roles,p);ex<-x$etapes$exposition$resultat$exposition
g<-tablexp:::grille_plage(ex,"sexe",TRUE,range(ex$age))$cellules; z<-g$exposition_centrale==0&g$evenements==0; h<-g$age>90
cat("grille",nrow(g)," sans exposition ni deces",sum(z)," | age hors table",sum(h)," dont sans exposition",sum(h&z)," | comparees",sum(!h&!z),"\n")
cat("deces avant 1 : par contrat (1 contrat q .02 ; 3 contrats q .01) :",(.02+3*.01)/4," par tete",.015," O/A",.015/((.02+3*.01)/4),"\n")

```

