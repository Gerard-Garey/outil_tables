# Suivi d'expérience : scripts de l'avis d'`actuary` sur la notice ACPR

> *Rédigé par l'agent actuary-approfondi (IA), le 30 décembre 2026, étape (0′) de B78.* Scripts cités par `2026-12-30-suivi-experience-notice-avis-actuary.md`, repris tels quels. `formulations.R` porte les 23 expressions proposées pour le contrôle des textes du rapport du suivi (#661). *Note de la session* : `formulations.R` se lance sous une locale UTF-8 (`LC_ALL=C.UTF-8`) ; sous la locale C, il s’arrête (« input string 1 is invalid UTF-8 »). Le contrôle de #661, lui, devra passer dans les deux locales de la CI.

## `calculs.R`

```r
# a1 : exemple de regulatory § 5.3
E0<-10000;E1<-9000;m<-.01;O<-95;p0<-5e4;p1<-4e4
cat("A obs",E1*m,"O-A",O-E1*m,"O/A",O/(E1*m),"O-prevu",O-E0*m,"\n")
cat("montant: expo",(E1-E0)*m*p0,"mort",(O-E1*m)*p0,"montant",O*(p1-p0),"total",O*p1-E0*m*p0,"\n")
cat("autre ordre: montant",E0*m*(p1-p0),"expo",(E1-E0)*m*p1,"mort",(O-E1*m)*p1,"\n")
cat("q=1% et mu=-ln(1-q): A",E1*-log1p(-m),"\n")
# a2 : groupe ferme, sans rachat, 5 ans, esperances
f<-function(mu,N=1e4,T=5) N*(1-exp(-mu*T))/mu
Ep<-f(.10);Eo<-f(.12);Oo<-.12*Eo
cat("a2 expo prevue",Ep,"observee",Eo,"prevus",.1*Ep,"attendus",.1*Eo,"O",Oo,"O-A",Oo-.1*Eo,"terme expo",.1*(Eo-Ep),"O-prevus",Oo-.1*Ep,"part",.1*(Eo-Ep)/(Oo-.1*Ep),"\n")
# a3 : rente : moins de deces, mais arrerages futurs annuels moindres que prevu
n<-c(100,100);r<-c(10000,1000);A<-n*.1;o<-c(15,0)
cat("a3 A",sum(A),"O",sum(o),"rente annuelle en cours attendue",sum((n-A)*r),"observee",sum((n-o)*r),"\n")
# a4 : deces : O<A mais montant observe > attendu
cat("a4 montant attendu",sum(A*r),"observe",sum(o*r),"\n")
# a5 : compensation par sous-groupes

```

## `formulations.R`

```r
ap <- "[’']"
L <- list(
 c("I01","\\btables? (?:est |sont |a été |ont été |reste |soit )?(?:bien )?validées?\\b|\\bvalid(?:e|ent) (?:la table|les tables|l'hypothèse|les hypothèses|les provisions|la meilleure estimation)","La table est validée par le suivi.","Le suivi valide l’hypothèse de mortalité."),
 c("I02","\\btables? (?:est |sont |doit être |doivent être )?(?:non )?rejetées?\\b|\\brejet(?:er|te|tent)? (?:de )?la table\\b","La table est rejetée.","Ce test conduit à rejeter la table."),
 c("I03","\\btables? (?:est |sont |reste |paraît |semble )(?:bien |donc |encore )?(?:justes?|exactes?|fausses?|confirmées?|justifiées?|adaptées?|appropriées?|adéquates?|pertinentes?)\\b","La table reste adaptée.","La table est donc confirmée."),
 c("I04","\\bprobabilité que (?:la|cette) table soit\\b","La probabilité que la table soit juste est de 0,23.","probabilité que cette table soit exacte"),
 c("I05","\\bintervalles? de confiance (?:à [0-9]+ % )?(?:de|sur) la table\\b","Intervalle de confiance de la table : 0,90 à 1,10.","intervalle de confiance à 95 % de la table"),
 c("I06","\\bcertification (?:est |reste |peut être |doit être )?(?:donc )?(?:maintenue|abandonnée|retirée|suspendue|perdue|échue|valable|valide)\\b","La certification est maintenue.","certification échue"),
 c("I07","\\b(?:tables?|hypothèses?|marges?|provisions?) (?:est |sont |reste |restent |paraît |semble )?(?:trop |peu |assez |suffisamment )?(?:prudentes?|imprudentes?|suffisantes?|insuffisantes?|réalistes?)\\b","La table est prudente.","marge insuffisante"),
 c("I08","\\b(?:suivi|résultats?|écarts?|rapport o/a) (?:est |sont )?(?:très |jugé |jugés )?(?:satisfaisants?|acceptables?|favorables?|défavorables?|rassurants?|inquiétants?)\\b","Le suivi est satisfaisant.","écarts acceptables"),
 c("I09","\\bécarts? (?:est |sont |semble |semblent |paraît |paraissent |non )?(?:non )?(?:systématiques?|durables?|passagers?|provisoires?|temporaires?|structurels?|persistants?)\\b|\\baberrations? (?:provisoires?|temporaires?)\\b","L'écart est systématique.","Il s'agit d'une aberration provisoire."),
 c("I10","\\bécarts? (?:est |sont |non )?(?:non )?(?:statistiquement )?(?:significatifs?|significativement)\\b","Écart significatif chez les femmes.","L'écart est non significatif."),
 c("I11","\\bseuils? (?:réglementaires?|officiels?|prudentiels?|(?:fixés? par |de )?l'(?:acpr|eiopa|orientation|institut))\\b","Le seuil réglementaire est dépassé.","seuil de l’ACPR"),
 c("I12","\\b(?:répond|répondent|satisfait|satisfont) (?:à|aux|au) (?:l'orientation|l'article|la notice|la directive|le règlement|l'exigence|règlement|exigences|orientations)\\b|\\bconformes? (?:à|aux|au) (?:l'orientation|l'article|la notice|la directive|la réglementation|règlement|exigences|orientations|textes)\\b|\\b(?:suivi|table|résultats?|document|calculs?) (?:est |sont )?conformes?\\b","Ce document répond à l'orientation 87.","Suivi conforme."),
 c("I13","\\bécart (?:total )?(?:qu'exige|que demande|exigé par|demandé par|requis par|prévu par|au sens de) l'orientation 87\\b","L'écart exigé par l'orientation 87 est calculé.","écart total qu'exige l'orientation 87"),
 c("I14","\\b(?:notice|orientation 87|acpr|eiopa) (?:impose|exige|fixe|requiert)\\b","La notice impose un suivi annuel.","L'orientation 87 exige cette ventilation."),
 c("I15","\\bsinistres? (?:prévus?|attendus?|effectivement observés?)\\b|\\bécart total entre (?:les )?sinistres\\b","Sinistres prévus : 90.","Écart total entre sinistres et prévisions"),
 c("I16","\\bdécès (?:prévus?|projetés?|prédits?)\\b","Décès prévus : 90.","95 décès pour 100 décès projetés"),
 c("I17","\\b(?:ventil\\w+|répart\\w+|décompos\\w+|écarts?)(?: de l'écart| total| l'écart)* (?:par|en|selon) (?:ses |les |des )?(?:principales )?sources?\\b|\\bsources? (?:principales? )?(?:de l'écart|d'écart)\\b","Ventilation de l'écart par sources principales.","Source principale de l'écart : le segment A."),
 c("I18","\\bécarts? (?:est dû|sont dus|s'explique|s'expliquent|provient|proviennent|résulte|résultent|a pour (?:cause|origine))\\b|\\b(?:causes?|raisons?|origines?) (?:principales? )?(?:de l'|de cet |des |d')écarts? ?(?:est|sont|:)","L'écart est dû au segment A.","Cause de l'écart : le segment A."),
 c("I19","\\bdonnées de marché (?:ont été |sont |a été )?(?:prises en compte|intégrées|considérées)\\b|\\b(?:tient|tenant) compte (?:des données de marché|des tendances)\\b","Les données de marché ont été prises en compte.","Le suivi tient compte des tendances."),
 c("I20","\\b(?:il convient|il est recommandé|il y a lieu|il est conseillé|nous recommandons) (?:de |d')|\\b(?:tables?|hypothèses?) (?:doit|doivent|devrait|devraient|est à|sont à) (?:être )?(?:modifi|ajust|révis|relev|abaiss|maint|remplac|revoir)\\w*","Il convient de modifier l'hypothèse.","La table doit être révisée."),
 c("I21","\\b(?:augment|diminu|rédui|accroî|accroiss|alourdi|allèg)\\w* (?:les|la|le) (?:prestations?|provisions?|engagements?|charge|meilleure estimation|coût)\\b|\\b(?:gain|perte|profit) (?:technique|de mortalité|de longévité)\\b","Moins de décès que prévu augmente les prestations.","Gain technique : 5 décès."),
 c("I22","\\brapports? (?:annuel )?de suivi\\b","Rapport de suivi 2026.","rapport annuel de suivi"),
 c("I23","\\bback-?testing\\b|\\bmonitoring\\b","Backtesting de la table.","monitoring annuel")
)
norm <- function(x){ x<-gsub("[\u00a0\u202f\u2009[:space:]]+"," ",x,perl=TRUE); x<-gsub("\u2019","'",x); tolower(x) }
hit <- function(p,x) grepl(paste0("(*UCP)",p),norm(x),perl=TRUE)
RET <- c(
portee="Ce document compare, sur les seules cellules comparées, le nombre de décès observés au nombre de décès attendus sous la table, à exposition observée. Il ne porte ni sur l'écart entre l'exposition observée et une exposition prévue, ni sur les montants de prestations, ni sur les provisions, ni sur l'évolution future de la mortalité. Il répartit l'écart entre des sous-groupes, sans en établir les causes.",
definition="Décès attendus : dans chaque cellule comparée, exposition observée pendant la période de suivi, multipliée par la force de mortalité de la table, −ln(1 − q) ; puis somme. Ce nombre n'est pas une prévision faite avant la période. Les cellules non comparées sont décomptées à part.",
be="Meilleure estimation : la comparaison avec les données tirées de l'expérience revient à l'entreprise et à sa fonction actuarielle (directive 2009/138/CE, art. 48 et 83 ; règlement délégué (UE) 2015/35, art. 264 et 272 ; orientation 87 de l'EIOPA sur la valorisation des provisions techniques, reprise par la notice de l'ACPR du 17 décembre 2015, § 161 et 162, p. 36). Ce document leur fournit des éléments de calcul. Il n'intègre ni données de marché, ni analyse des tendances, et ne formule aucune recommandation.",
effet="L'effet financier d'un écart dépend de la garantie : il peut être de sens opposé selon que la prestation est due au décès ou versée tant que l'assuré est en vie. Le nombre de décès ne suffit pas à l'établir.",
sens1="La table donne plus de décès que le nombre observé.", sens2="La table donne moins de décès que le nombre observé.",
sens3="La table surestime le nombre de décès.",
jugement="Le maintien de la certification, le caractère systématique d'un écart et l'ajustement d'une hypothèse ne relèvent pas de l'outil.",
selection="Un changement de sélection ou de segmentation commerciale ne se voit pas dans ces données. Déclaration de l'utilisateur : non déclaré.",
intervalle="L'intervalle ne mesure que l'aléa des décès du suivi. Il tient la table pour exacte et ne comprend pas l'incertitude de son estimation.",
regul61="Pour la meilleure estimation, la comparaison avec les données tirées de l'expérience revient à l'entreprise et à sa fonction actuarielle (directive 2009/138/CE, articles 48 et 83 ; règlement délégué (UE) 2015/35, articles 264 et 272 ; orientation 87 de l'EIOPA sur la valorisation des provisions techniques, reprise aux paragraphes 161 et 162, page 36, de la notice de l'ACPR du 17 décembre 2015). Ce document leur fournit des éléments de calcul : un écart en nombre de décès, à exposition observée. Il ne mesure ni l'effet d'une exposition différente de celle qui était prévue, ni l'écart en montant de prestations. Il montre où se situe l'écart, sans en donner les causes. Il ne tient compte ni des données de marché, ni des tendances, et ne formule aucune recommandation.",
regul_def="Les décès attendus sont obtenus en appliquant la table à l'exposition observée pendant la période de suivi.")
nb <- function(x) lengths(strsplit(trimws(x)," +"))
cat("motifs",length(L)," exemples refuses par leur motif :",sum(sapply(L,function(l) hit(l[2],l[3])+hit(l[2],l[4]))),"/",2*length(L),"\n")
for(l in L) for(k in 3:4) if(!hit(l[2],l[k])) cat("NON REFUSE",l[1],l[k],"\n")
n<-0; for(l in L) for(m in names(RET)) if(hit(l[2],RET[m])){n<-n+1;cat("FRAPPE",l[1],m,"\n")}
cat("mentions testees",length(RET)," frappees",n,"\n"); print(nb(RET))
# phrase facultative de regulatory
fa<-"Pour une garantie versée en cas de vie, un nombre de décès inférieur au nombre attendu augmente les prestations."
cat("facultative refusee par", Filter(nchar,sapply(L,function(l) if(hit(l[2],fa)) l[1] else "")),"\n")
# formulations de la liste § 6.2 et § 8
src<-c("L'écart exigé par l'orientation 87 est calculé","Écart total entre sinistres prévus et observés","Sinistres prévus","Ventilation par sources","Aberration provisoire","écart passager","écart durable","Répond à l'orientation 87","satisfait à l'orientation 87","conforme à la notice","Valide les provisions techniques","valide l'hypothèse","La notice impose un suivi annuel","Seuil de l'ACPR","seuil de l'EIOPA","Les données de marché ont été prises en compte","Il convient de modifier l'hypothèse","table validée","certification maintenue","suivi satisfaisant","écart systématique","table prudente","seuil réglementaire","rapport de suivi","la table est rejetée","écart significatif","probabilité que la table soit juste","intervalle de confiance de la table","suivi conforme","la cause de l'écart est")
r<-sapply(src,function(s) paste(Filter(nchar,sapply(L,function(l) if(hit(l[2],s)) l[1] else "")),collapse=","))
cat("sources sans motif :",names(r)[r==""],"\n"); print(data.frame(motif=unname(r),source=names(r)))
# textes fixes existants de R/rapport.R
a<-commandArgs(TRUE)
if(length(a)){ p<-getParseData(parse(a[1],keep.source=TRUE,encoding="UTF-8"))
 e<-new.env(); ex<-parse(a[1],encoding="UTF-8"); st<-character()
 col<-function(z){ if(is.character(z)) paste(z,collapse=" ") else if(is.call(z)&&(identical(z[[1]],quote(paste))||identical(z[[1]],quote(paste0)))) paste(unlist(lapply(as.list(z)[-1],function(y) if(is.character(y)) y else "§")),collapse=" ") else NULL}
 w<-function(z){ s<-col(z); if(!is.null(s)&&nchar(s)>30) st<<-c(st,s) else if(is.recursive(z)) for(y in as.list(z)) if(!missing(y)) w(y)}
 for(z in ex) w(z); cat("textes de R/rapport.R",length(st),"\n")
 for(l in L){ h<-hit(l[2],st); if(any(h)) for(s in st[h]) {m<-regmatches(norm(s),regexpr(paste0("(*UCP).{0,60}(?:",l[2],").{0,30}"),norm(s),perl=TRUE)); cat(l[1],"|",m,"\n")}}}

```

