---
status: accepted
date: 2026-10-19
---

# Écriture canonique des valeurs en deux formes (octets IEEE 754 pour l'empreinte, `%.17g` pour le texte), fiche canonique (plan canonisé une fois à l'entrée, `version_fiche` 2), sérialisation du plan et de la fiche en texte aplati lu sans évaluation, octets chez l'appelant

*Statut : `proposed`. Rédigé par `architect-approfondi` sur Fable le 19/10/2026 (consultation 3/3 de la branche B4, accordée par le mainteneur, décision M62, Q3 ; `docs/agents/routage.md`, § 4.1.3), d'après l'avis préalable d'`actuary-approfondi` du même jour (statut `partiel`, mesures exécutées ; scripts `m1.R` à `m11.R`, `m2.py`, `m3.py`, `m5.py`, `m8.py`) et les onze points fixés par `docs/feuille-de-route.md`, § 1.4.1 (plan M62, ajustements de la relecture Fable 1/3). La décision du mainteneur est attendue avant toute implémentation de #35, #19, #42 et #50 (§ 1.4.1, « Préalables ») ; les questions qui lui reviennent sont réunies en fin d'ADR. Le présent ADR **remplace le point 12 de l'ADR 0007** et **annote le point 6 de l'ADR 0005** (annotations datées portées par ces deux ADR). Toute mesure citée a été exécutée sous R 4.3.3 sur `tablexp` installé depuis l'arbre de `31a490d` (dont `R/` est identique à `main` à `4f2cefe` : `git diff --stat 4f2cefe HEAD -- R/`, sortie vide), hôte Intel Xeon (FMA, AVX2, AVX-512), Ubuntu 24.04.5, glibc 2.39, BLAS et LAPACK Netlib 3.12.0, **hors plateforme de référence** ; les mesures reprises de l'avis d'`actuary` sont marquées comme telles.*

## Contexte

**Ce que les ADR ont déjà fixé.** L'ADR 0005 (point 6) veut une fiche de construction écrite par le moteur, lisible par machine, qui suffit à rejouer la table, avec les empreintes des données, du résultat et du code ; son annotation du 16/10/2026 et l'ADR 0007 (point 12) reportent le **format de sérialisation** du plan et de la fiche à la première branche qui en aura un consommateur, en posant cinq contraintes : (a) texte lisible par un relecteur, (b) aller-retour `identical` nombres compris, (c) aucune évaluation de code à l'import, (d) R de base, (e) versionné. L'ADR 0007 (point 9.3) définit la **représentation textuelle canonique des données reçues** que l'empreinte MD5 identifie, avec les doubles écrits `sprintf("%.17g", x + 0)` ; le point 6.2 dit que `fiche$plan` est le plan **reçu, inchangé**, alors qu'E4.5 et l'ADR 0005, point 6, parlent de « plan effectif » (écart (iii) relevé le 19/10/2026, `docs/feuille-de-route.md`). L'ADR 0009 fixe le format des références de non-régression (`tablexp reference 1`), qui **réemploie** l'écrivain de valeurs du package (`tablexp:::colonne_canonique()`, appelé par `tests/reference/outils_reference.R:297-302`) et dont le lecteur `double_lu()` (`:401-410`) exige, hors Windows, que le texte d'un double soit `sprintf("%.17g")` de la valeur lue ; son point 2.5 laisse ouverte la convergence avec le format de la fiche.

**Ce qui est mesuré et qui rend la décision nécessaire.**

1. **#35** — l'écriture `%.17g` dépend de la bibliothèque C : sous Windows (R 4.3.3 ucrt, poste du mainteneur, commit `ddf77bd`), 36 694 textes sur 551 008 diffèrent de l'arrondi correct (exemple : `0x1.422927add0ecbp-18` s'écrit `4.8005694404694591e-06` sous glibc et `4.800569440469459e-06` sous Windows). L'empreinte des données d'une base qui porte une colonne double (montant, exposition fournie) n'est donc pas la même sur deux postes, à données identiques au bit près. L'entrée de référence n'a aucune colonne double (`integer`, `character`, `Date` ; empreinte `f3519cc1b73ab0d1fcc6ad89dc6d595c`, retrouvée sous Windows), ce qui a masqué le défaut jusqu'ici.
2. **#19** — `format.Date` n'écrit pas l'année sur quatre chiffres : `format(as.Date("0999-01-01"), "%Y-%m-%d")` rend `999-01-01` (*vérifié*, ci-dessous), hors ISO 8601, alors que l'ADR 0007 promet une représentation qu'un tiers recalcule « avec n'importe quel outil ».
3. **#42** — deux plans de même sens donnent deux fiches : borne de `periode` stockée en integer ou `delai_declaration` integer (objets non `identical`, `all.equal` vrai) ; noms de `transition`, de `periode`, du plan, de la provenance, et **paramètres d'une étape** dans un autre ordre. *Vérifié* le 19/10/2026 (script `m7.R` d'`actuary`, remesuré par `architect`, 10⁴ lignes, plan R1) : `p_perm` (noms du plan et de `periode` permutés) donne `etapes` **non** identiques (`etapes$exposition$parametres$periode` porte les noms `fin, debut`) et une fiche différente (`plan`, `periode`) ; `p_int` donne `etapes$brut` identique, objet non `identical`, écarts `fiche$plan`, `fiche$periode`, `fiche$delai_declaration`. Script `m10.R`, remesuré : rôles dans l'ordre inverse → empreinte des données identique, `etapes` identiques, `fiche$roles` différent ; paramètres de `brut` permutés → `etapes` identiques, objet non `identical`. Le second constat **contredit** l'annotation du 19/10/2026 de l'ADR 0007, (d), qui écrit qu'un plan aux noms permutés donne « les mêmes `etapes` » : c'est vrai pour `transition` et la provenance, faux pour `periode`.
4. **#22, point 6** — `transition`, `periode`, `delai_declaration` et `segmentation` figurent à la fois dans `fiche$plan` et au premier niveau de la fiche (`fiche/@noms` compte 25 noms dans R1 à R6, *vérifié*) ; la fiche ne dit pas laquelle fait foi.
5. **#50** — aucun consommateur du format n'existe encore (ni export, ni import, ni rapport figé) ; la cinquième branche (`claude/fiche-rapport`) les apporte. Fixer le contrat maintenant, dans B4, permet de n'avoir **qu'une régénération** des références pour #35, #19 et #42 (M62, M63).
6. **Réserve `libm`** — remesurée ici, hors plateforme de référence (script `m11.R`, *vérifié* par `architect`, 7,7 s) : R1 identique au bit près (234 grandeurs) ; R4 et R5 ont chacun **un** élément de `etapes/brut/resultat/poisson/probabilite_borne_sup_asymptotique` à un ulp (R4, position 1409 : `0.21344982613139146` → `0.21344982613139143`, écart relatif 1,3e-16 ; R5, position 116 : `0.054734356422945107` → `0.054734356422945114`, 1,27e-16 ; classe 1e-12, verdict OK), empreinte des données identique. La grandeur est calculée par `-expm1(-borne)` (`R/brut.R:146`, `:474`), fonction de la `libm`. Conséquence directe pour cet ADR : l'empreinte du résultat de R4 et de R5 **différerait** entre la plateforme de référence et cet hôte, à entrée et plan identiques (annotation du 19/10/2026 de l'ADR 0008).

**Vecteurs de test**, *vérifiés* le 19/10/2026 (R 4.3.3, `.Platform$endian` = `little`) :

| Valeur R | Octets IEEE 754, `writeBin(x + 0, raw(), size = 8, endian = "little")`, hexadécimal | `sprintf("%.17g", x + 0)` |
|---|---|---|
| `0.95` | `666666666666ee3f` | `0.94999999999999996` |
| `1` | `000000000000f03f` | `1` |
| `0` et `-0` | `0000000000000000` (sans `+ 0`, `-0` donne `0000000000000080`) | `0` |
| `1e-9` | `95d626e80b2e113e` | `1.0000000000000001e-09` |
| `0.1` | — | `0.10000000000000001` (`%a` : `0x1.999999999999ap-4`) |
| `5e-324` (sous-normal) | `0100000000000000` | `4.9406564584124654e-324` (`%a` : `0x0.0000000000001p-1022`) |
| `Inf`, `-Inf` | `000000000000f07f`, `000000000000f0ff` | `Inf`, `-Inf` |
| `NA_real_` | `a20700000000f07f` ; mais `NA_real_ + 1` → `a20700000000f87f` | `NA` |
| `NaN` | `000000000000f87f` ; mais `0/0` → `000000000000f8ff` | `NaN` |

`readBin(as.raw(c(0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0xee, 0x3f)), "double", size = 8, endian = "little")` redonne `0.95` (`identical`, *vérifié*). `is.na(NaN)` est vrai et `is.nan(NA_real_)` faux : le jeton `NA` se reconnaît par `is.na(x) & !is.nan(x)`. Dates : `sprintf("%04d-%02d-%02d", lt$year + 1900L, lt$mon + 1L, lt$mday)` sur `as.POSIXlt(as.Date("0999-01-01"))` rend `0999-01-01` ; `as.Date("19-05-12")` rend l'an 19 (*vérifié*). Conversions : `typeof(1L + 0)` est `double` ; `as.double(.Machine$integer.max)` vaut exactement `2147483647` (tout integer est un double sans perte, |n| < 2⁵³).

## Décision

Proposée par `architect` le 19/10/2026 ; **arrêtée par le mainteneur le … (à compléter)**. Les onze points suivent l'ordre du § 1.4.1 ; un douzième (rejeu par un tiers) reprend l'avis d'`actuary`, point 7 (a). Chaque point donne son statut au sens de `CLAUDE.md`, « Rigueur » (exact, asymptotique, approximation numérique, constat de mesure, hypothèse non mesurée) et son effet sur les résultats.

### 1. Statut de portabilité de chaque empreinte

1.1. Deux propriétés se distinguent : **(P1) l'écriture** — des bits identiques donnent un texte canonique identique sur toute plateforme — et **(P2) l'objet empreinté** — portable ou non d'une machine à l'autre. Une empreinte n'est « portable » que si (P1) et (P2) le sont.

| Empreinte (`fiche$empreintes`) | (P2) objet | (P1) écriture, état à `4f2cefe` | (P1) visée par cet ADR | Statut visé |
|---|---|---|---|---|
| `donnees` | données reçues, telles quelles : portables | exacte pour `integer`, `logical`, `character`, `factor`, `Date` d'année dans [1000, 9999] ; dépendante de la libc pour `double` (#35) ; hors ISO pour une année < 1000 (#19) | exacte par construction (points 2 et 4) | **toute plateforme** ; exact sous glibc (mesuré), hypothèse non mesurée sous Windows et macOS (M61) |
| `representation` | — (nom de la définition, point 10) | — | — | — |
| `fichier` | octets du fichier lu, calculés par la couche de lecture (ADR 0007, point 3.1) | hors moteur | inchangée | toute plateforme (MD5 d'octets) |
| `resultat` (cinquième branche) | l'objet calculé : **non portable** (E4.6 : identité « sur une même machine » ; mesure 6 du contexte) | `NA` | point 11 | **même machine seulement** : témoin d'identité, jamais critère de rejeu chez un tiers |
| `code` (cinquième branche) | le code exécuté | `NA` | définition ouverte (point 11.4) | toute plateforme, une fois défini |

Statut : constat de mesure pour les lignes mesurées ; la portabilité de l'écriture par octets sous Windows et macOS est une **hypothèse non mesurée** (tests Windows ajournés, M61, #49), fondée sur la norme que R exige (`?double` : IEC 60559) et sur `endian` fixé.

### 2. Écriture des doubles pour l'empreinte : octets IEEE 754, petit-boutiste, jetons pour les non-finis

2.1. **Règle.** Pour une valeur double `x` : `y <- x + 0` (confusion voulue de `-0` et `0`, cohérente avec la comparaison des références, ADR 0009, annotation du 18/10/2026, (e)) ; si `y` est fini, **seize caractères hexadécimaux minuscules**, les huit octets de `writeBin(y, raw(), size = 8L, endian = "little")` dans l'ordre ; sinon l'un des quatre jetons `NA` (`is.na(y) & !is.nan(y)`), `NaN`, `Inf`, `-Inf`. Vecteurs de test : table du contexte (`0.95` → `666666666666ee3f`, `5e-324` → `0100000000000000`, `1` → `000000000000f03f`, `0` et `-0` → `0000000000000000`). Un tiers la recalcule par `struct.pack('<d', x).hex()` en Python (0 écart sur 1 399 465 doubles, mesure d'`actuary`, `m2.R` et `m2.py`).

2.2. **Pourquoi des jetons** et non les octets des non-finis : les octets de `NA` et de `NaN` ne sont pas stables (`NA_real_` → `a20700000000f07f`, `NA_real_ + 1` → `a20700000000f87f` ; `NaN` → `000000000000f87f`, `0/0` → `000000000000f8ff`, *vérifié*), et `?NA` dit que la distinction `NA` / `NaN` « may depend on the R platform » à la sortie d'une opération. Dans les **données reçues**, aucune opération n'est faite : `NA` et `NaN` sont écrits tels qu'ils arrivent, et le jeton les distingue. `Inf` et `-Inf` ont des octets stables ; le jeton est retenu pour la lisibilité et pour une règle unique (« fini : octets ; sinon jeton »).

2.3. **Les autres types ne changent pas** (ADR 0007, point 9.3) : `integer` par `%d` et jamais converti en double (le type figure dans l'en-tête de colonne `#<rôle><TAB><type>`), `logical` par `TRUE` / `FALSE` / `NA`, `character` et `factor` en octets UTF-8 entre guillemets droits avec les cinq échappements, `NA` sans guillemets ; `Date` selon le point 4.

2.4. **Statut** : exact par construction sous glibc (0 écart avec `struct.pack`, 1,4·10⁶ doubles, mesure d'`actuary`) ; hypothèse non mesurée sous Windows et macOS (M61). Coût mesuré par `actuary` (`m2.R`) : 0,32 s pour 1,4·10⁶ doubles, contre 2,17 s pour `%.17g` (5,27 s avec `charToRaw`).

2.5. **Effet sur les résultats** : `fiche/empreintes/representation` passe de `tablexp canonique 1` à `tablexp canonique 2` (point 10) et `fiche/empreintes/donnees` change pour **chaque** plan R1 à R6, parce que la première ligne du texte empreinté porte la version ; les colonnes de l'entrée de référence (aucune en double) s'écrivent à l'identique. **Preuve exigée dans le commit de #35** que l'entrée de référence est inchangée : l'empreinte recalculée **hors R** sur le texte canonique de version 2 dont la première ligne est remplacée par `tablexp canonique 1<TAB>…` doit redonner `f3519cc1b73ab0d1fcc6ad89dc6d595c`. Aucune table, aucun verdict. Transition #47 : nature « valeur de chaîne » sur ces deux chemins, pour les six plans ; la garde « entrée différente » de la batterie (ADR 0009, point 3.2) doit honorer cette transition déclarée.

2.6. **Options écartées pour l'empreinte** (toutes mesurées par `actuary`, `m2.R`, `m3.py`, `m5.py`) : (i) `%.17g` — dépend de la libc (contexte, 1) ; (ii) `%a` — `?sprintf` : « the format is not uniquely defined », sous-normaux « very platform-dependent » (`5e-324` → `0x0.0000000000001p-1022` sous glibc), `-0` → `-0x0p+0` ; (iii) plus court texte à aller-retour (`%.15g` / `%.16g` / `%.17g` validé par `as.numeric`) — **faux** : 232 textes sur 1,4·10⁶ sont lus par un lecteur correctement arrondi (Python) en un autre double, l'arithmétique exacte donnant raison à Python (61 cas d'exposant ≤ 20, par exemple `0.3049423950724304`), parce que `as.numeric` de R n'est pas correctement arrondi (26, 34 et 47 écarts sur 2·10⁵ décimaux aléatoires de 15, 16 et 17 chiffres, `m8`) ; 8,77 s ; (v) arrondi correct en R pur (arithmétique en grands entiers, plus de 1 000 bits pour les sous-normaux) — lourd, lent, et ne règle pas la lecture ; (vi) `serialize()` — ADR 0007, point 9.4.

### 3. Deux usages, deux formes d'écriture, un seul écrivain

3.1. L'écriture canonique des valeurs a **deux usages** aux exigences incompatibles : l'**empreinte** (des octets identiques pour des bits identiques, sur toute plateforme ; lisibilité sans objet) et le **texte** (fiche écrite, plan exporté, références de non-régression : aller-retour exact et lisibilité par un relecteur, E3.7). Un seul écrivain, `ecrire_valeurs(x, forme)` (nom indicatif ; module `rapport`, point 9), produit les deux **formes** : `forme = "empreinte"` (point 2) et `forme = "texte"` (double par `sprintf("%.17g", x + 0)`, jetons `NA`, `NaN`, `Inf`, `-Inf` tels que R les écrit, *vérifié*). **Tout le reste est identique entre les deux formes** : `integer`, `logical`, `character`, `factor`, `Date`, échappements, `NA`.

3.2. **Statut de la forme « texte »** : sous glibc, preuve d'aller-retour pour l'écriture (arrondi correct) et, pour la relecture par `as.numeric`, constat de mesure (1 399 465 textes `%.17g` issus d'un double relus exactement, `m2.R`) appuyé sur un argument (un texte à 17 chiffres significatifs est à moins de 10⁻¹⁷ relatif de la valeur, les points milieux entre doubles à environ 1,1·10⁻¹⁶ : l'erreur du lecteur de R, qui n'est pas correctement arrondi, ne suffit pas à franchir un point milieu) — **non une preuve** ; sous Windows, constat de mesure (`ddf77bd`) : 36 694 textes faux au 17ᵉ chiffre sur 551 008, 5 relectures fausses au-delà de l'exposant 266.

3.3. **Question au mainteneur** (Q1) : une forme ou deux. Recommandation : deux.

### 4. Dates : quatre chiffres d'année reconstruits sur [0001-01-01, 9999-12-31], refus hors de cet intervalle

4.1. **Règle**, pour les deux formes : une `Date` s'écrit `%Y-%m-%d` avec l'année sur **quatre chiffres**, reconstruite par `sprintf("%04d-%02d-%02d")` à partir de `composantes_date()` (`R/donnees.R:122`, déjà la source de l'âge révolu ; aucune quatrième arithmétique des dates, #22, point 3 ; plus aucune dépendance à `strftime`) ; `NA` pour une date manquante. Domaine : **[0001-01-01, 9999-12-31]**. Une date hors de ce domaine est **refusée** avant toute empreinte, par un motif nommé (proposition : `date_hors_domaine`, module `donnees`), au contrôle de type des colonnes de date (`type_conforme()`) et au contrôle des bornes de `periode` (`date1()`, `R/donnees.R:296`) — même domaine pour les deux (`actuary`, 7 (h)). Vecteurs : `0999-01-01` → `0999-01-01` ; `0001-01-01` → `0001-01-01` ; `0019-05-12` → `0019-05-12`.

4.2. **Pourquoi (a) avec refus hors domaine, et non (b) seule.** L'option (b) de #19 (refuser hors de [0001, 9999]) porte sur un intervalle où `%04d` suffit ; le titre de l'issue vise [1000, 9999] (correction d'`actuary`). Refuser une année dans [1, 999] serait traiter une **erreur de donnée** (un `19-05-12` lu en l'an 19, *vérifié*) comme une erreur de type : l'empreinte porte sur toutes les lignes reçues, avant exclusions (ADR 0007, point 9.3) ; la ligne doit s'écrire telle quelle, être relevée par `age_aberrant` (`R/donnees.R:414`) et exclue par une règle déclarée du plan (E5.3) — rien n'est corrigé en silence. Hors de [1, 9999], aucune écriture ISO à quatre chiffres n'existe (`%04d` → `-001-12-31`, `10000-01-01`), comme pour `POSIXct` : refus.

4.3. **Statut** : exact (arithmétique entière de `as.POSIXlt`, même convention du 29/02 que l'âge). **Effet sur les résultats** : aucun octet de R1 à R6 ne change (dates de 1930 à 2024), mais la **définition** de la représentation change pour une entrée quelconque : c'est le **même incrément** de `tablexp canonique` que #35 (point 10). Un témoin d'empreinte calculé hors R sur un petit `data.frame` à année < 1000 est écrit dans les tests (#19). Un refus nouveau est un changement de comportement, non de résultat.

### 5. Fiche canonique : plan canonisé une fois à l'entrée ; « plan effectif » = plan canonique + paramètres retenus

5.1. **Canonisation du plan**, par une fonction `canoniser_plan()` (module `rapport` ou `donnees` selon le graphe, voir 9.3) appliquée **une seule fois**, à l'entrée de `construire_table()`, **après** `valider_plan()` (`R/construire_table.R:190`, seule ligne de ce fichier que B4 modifie, M63) : (a) champs de premier niveau dans l'ordre de `CHAMPS_PLAN` (`transition`, `periode`, `delai_declaration`, `segmentation`, `graine` si présente, `etapes`) ; (b) `transition` dans l'ordre `depart`, `arrivee` ; (c) `periode` dans l'ordre `debut`, `fin`, chaque borne de classe `Date` à **stockage double** ; (d) `delai_declaration` en double ; (e) `etapes` dans l'ordre reçu, que `valider_plan()` impose déjà égal à l'ordre des modules ; (f) les paramètres de chaque étape dans l'ordre de `PARAMETRES_ETAPES[[etape]]$parametre` ; (g) `graine`, quand une étape aléatoire existera, en integer (sans effet aujourd'hui : toujours refusée) ; (h) toute autre valeur inchangée (la forme exacte est acquise par #23). Les conversions sont **sans perte** (tout integer est un double exact). La canonisation est **idempotente** et laisse invariant un plan déjà canonique : *vérifié* sur le prototype `canon()` de `m7.R` (`canon(canon(p_int))` identique à `canon(p_int)` ; `canon(p)` identique à `p` pour R1) ; les plans R1 à R6 sont déjà dans l'ordre du schéma, bornes et délai en double (*vérifié* par lecture des six `.tsv` : `fiche/plan/@noms`, `…/transition/@noms`, `…/periode/@noms`, `…/etapes/*/@noms`, `delai_declaration` de type `double` ; le stockage des `Date` est invisible aux références — hypothèse qu'il est double, à confirmer par le test `identical` de #42). Tests exigés : `valider_plan(canoniser_plan(p))` passe pour tout plan valide ; `construire_table(d, r, p_int)` et `construire_table(d, r, p_perm)` sont `identical` hors `execution` à `construire_table(d, r, p)` (*vérifié* sur le prototype : `objet(canon(p_int)) == objet(p)` et `objet(canon(p_perm)) == objet(p)` vrais).

5.2. **`fiche$plan` est le plan canonique**, et c'est lui que l'on rejoue (`construire_table(donnees, fiche$roles, fiche$plan, fiche$provenance)`, `identical` hors `execution`, *vérifié* sur le prototype). Ce n'est **pas** un plan « résolu » : `convention = "plus_fine"` reste `plus_fine` dans `fiche$plan`, la convention retenue (`dernier_anniversaire`) étant dans `fiche$convention` ; réécrire la déclaration par sa résolution serait une autre déclaration (ADR 0007, point 5.1 : aucun défaut implicite). **Note de lecture d'E4.5 et de l'ADR 0005, point 6** : le « plan effectif » est la **paire** (plan canonique, paramètres retenus) — les paramètres retenus étant `etapes[[étape]]$parametres` et, dans la fiche, `transition_code`, `fin_effective`, `unite_observation`, `recette`, `convention` (demandée, native, retenue, forcée), `unite_exposition`, `par_annee`, `hypothese_censure`, `hypotheses_brut`. L'ADR 0007, point 6.2 (« plan reçu, inchangé »), est précisé : plan reçu **mis sous forme canonique**, sans autre changement. Annotation de l'ADR 0005, point 6 ; note de lecture soumise (Q6).

5.3. **Rôles et provenance** (classes d'équivalence relevées par `actuary`, 7 (b), et par le commentaire de #42). L'ordre des rôles n'a aucun effet sur `etapes` ni sur l'empreinte des données (*vérifié*, `m10.R`) ; celui des noms de la provenance n'en a aucun non plus (mesure du commentaire de #42). Décision proposée : la fiche consigne `roles` dans l'**ordre du catalogue** (`CATALOGUE_ROLES$role`, `R/donnees.R:32`) et `provenance` dans l'ordre `fichier`, `empreinte`, `algorithme`, canonisés dans `rapport` (`assembler_fiche()` / `empreintes_construction()`), **non** dans `controler_roles()` ni dans `controler_provenance()` (`R/rapport.R:151-164` est une zone de P1, M63). `ROLES_REFERENCE` est déjà dans l'ordre du catalogue (positions 1, 2, 3, 4, 8, 9, 10 ; *vérifié* par lecture) : `fiche/roles` de R1 à R6 ne change pas ; un tri `radix` le changerait (`date_entree` avant `date_naissance`), c'est pourquoi il est écarté. Cette extension du périmètre de #42 est soumise (Q4).

5.4. **Copies de premier niveau** (#22, point 6). `transition`, `periode`, `delai_declaration` et `segmentation` sont des copies internes de `fiche$plan` ; `periode` voisine `fin_effective` sans que la fiche dise laquelle est la période effective. Recommandation : les **retirer** ; garder `transition_code` et `fin_effective` (paramètres retenus, non des copies) et les copies **objet → fiche** (`convention`, `recette`, `exclusions`, `avertissements`, `hypotheses_brut`), nécessaires à une fiche autosuffisante (E3.7). Aucune information perdue, aucun consommateur dans `app/` (dossier absent) ; consommateurs à mettre à jour : `tests/unitaires/test_construire_table.R:376`, `tests/unitaires/test_brut.R:497`, `docs/latex/doc_outil_tables.tex` l. 3982 (« le plan reçu, inchangé » à corriger de toute façon), structure de R1 à R6. Contrat « objet résultat » (ADR 0007, point 6.3) : **décision du mainteneur** (Q2).

5.5. **`version_fiche` passe de 1 à 2**, une fois pour #42 et #22, point 6 ensemble (point 10). **Effet sur les résultats** : `fiche/version_fiche` (valeur, six plans) ; si Q2 est acceptée, `fiche/@noms` (25 → 21 noms) et, par plan, le retrait de huit grandeurs (`fiche/transition/@noms`, `/depart`, `/arrivee`, `fiche/periode/@noms`, `/debut`, `/fin`, `fiche/delai_declaration`, `fiche/segmentation`), nature « retrait » dans #47 — au-delà de l'« au plus » du § 1.4.1, chaque ligne expliquée par cette décision. Aucune table, aucun verdict. L'**asymétrie est voulue** (`actuary`, 7 (c)) : les données sont empreintées telles que reçues (l'empreinte identifie l'entrée), le plan est canonisé selon son sens (la fiche identifie la déclaration).

### 6. Grammaire du texte sérialisé

6.1. **Forme** : texte UTF-8, lignes terminées par LF, aucun CR, LF final, sans marque d'ordre des octets. Première ligne : `tablexp plan 1` ou `tablexp fiche 1` (version de la grammaire, point 10). Puis des lignes d'en-tête `# <clé> : <valeur>`, **hors aller-retour**, qui rappellent les conventions au relecteur (doubles en `%.17g` ; dates ISO 8601 à quatre chiffres ; `NA` sans guillemets distinct de `"NA"` ; délais en jours ; UTF-8 et LF ; version de la fiche et `representation`). Puis le **corps** : une ligne par feuille atomique, `chemin<TAB>type<TAB>longueur<TAB>valeur_1<TAB>…<TAB>valeur_n`, avec la grammaire de ligne de l'ADR 0009, point 2.3 — `chemin` par noms joints par `/`, `[i]` pour un élément sans nom ; structure explicitée par `chemin/@noms` (liste), `chemin/@colonnes` et `chemin/@lignes` (`data.frame`), `chemin<TAB>NULL<TAB>0` ; types `double`, `integer`, `logical`, `character`, `Date`, `factor`, `NULL` ; valeurs en forme « texte » (point 3) ; tabulation comme séparateur parce que les chaînes l'échappent. **Ordre** : celui du schéma (plan canonique, point 5 ; champs de la fiche dans l'ordre d'`assembler_fiche()`), jamais alphabétique. La fiche contient des `data.frame` (`exclusions`, `avertissements`, `hypotheses_brut$statuts`) et un `NULL` possible (`provenance`) : la grammaire les couvre (`actuary`, 4 (f)). Aucune valeur arrondie « à côté » : la vue arrondie appartient au rapport figé (E3.6), pas à la fiche.

6.2. **Lecteur strict, sans évaluation** : `readLines` n'est pas employé sur un fichier (point 8) ; les octets reçus sont découpés sur LF, chaque ligne sur la tabulation ; conversions par `as.numeric`, `as.integer`, `as.Date` (sur la forme ISO contrôlée), désechappement des chaînes ; **jamais** `parse()`, `eval()`, `source()`, `dget()`, ni `do.call` sur une chaîne (ADR 0007, point 2.3). Refus nommés (module `rapport`, motifs à fixer par `coder`, par exemple `texte_invalide` avec le numéro de ligne) pour : première ligne inconnue ou version inconnue (aucune migration silencieuse), octet CR, UTF-8 invalide, type inconnu, longueur incohérente avec le nombre de valeurs, chemin en double, liste sans `@noms`, `data.frame` sans `@colonnes` ou `@lignes`, échappement inconnu, jeton inconnu, date hors forme ou hors domaine (point 4). Un texte qui contient du code R est une suite de chaînes ou un refus, jamais une évaluation (témoin exigé par #50).

6.3. **Doubles à la lecture.** Un plan s'édite et s'importe (E5.4) ; un relecteur écrit `0.95`, non `0.94999999999999996`. Le lecteur accepte donc **tout texte décimal** que `as.numeric` lit en un double fini (plus les quatre jetons) ; il **n'exige pas** l'identité `sprintf("%.17g", v) == texte` de `double_lu()` (ADR 0009, annotation du 18/10/2026, (a)), dont l'objet est autre (détecter une dérive de plateforme sur un artefact de test). La valeur retenue est le double lu ; **la valeur de référence pour un tiers est le `%.17g` que l'export réécrit** (`actuary`, 7 (g)). Conséquence : une fiche écrite sous Windows s'importe sous Linux, avec le statut de constat de mesure (point 3.2) ; une alternative stricte est décrite en Q3.

6.4. **Aller-retour** (ADR 0007, point 12.2 (b), maintenu) : `lire_plan(ecrire_plan(p))` est `identical` à `p` canonique et `lire_fiche(ecrire_fiche(f))` à `f`, pour les plans et fiches de R1 à R6 et pour les cas adverses de #50 (`NA` et `"NA"`, chaînes non ASCII, doubles extrêmes et sous-normaux, dates aux bornes du domaine, listes et vecteurs vides, `NULL`). Statut : exact pour tous les types sauf `double` ; pour `double`, point 3.2.

6.5. **Lisibilité (E3.7)** : jugement d'`actuary` (avis, § 4) — toute la fiche, sans résumé ni champ ajouté, en-tête de conventions, ordre du schéma ; validée par `actuary` sur la fiche écrite de R1 à la revue de #50.

6.6. **Options écartées** : un sous-ensemble de JSON en R de base (analyseur à écrire ; JSON n'a ni `NA`, ni `NaN`, ni `Inf`, ni distinction integer / double, ni ordre des noms garanti par les lecteurs tiers) ; un format indenté « clé : valeur » (types des feuilles ambigus, règles de citation à inventer) ; `dput()` / `dget()` (évaluation, 12.2 (c)) ; **réutiliser le code de `tests/reference/`** (hors du package, dépendance inversée ; le package ne charge pas ses tests) — la **grammaire** est reprise, le **code** est celui du package, et c'est l'outillage qui appelle le package (point 7).

### 7. Rapport au format des références : découplage

7.1. Le format `tablexp reference 1` **ne change pas** : l'outillage (`octets_valeurs()`, `tests/reference/outils_reference.R:297-302`) appelle l'écrivain du package en **forme « texte »** (`%.17g`) au lieu de `colonne_canonique()` ; les octets des `.tsv` sont identiques, `double_lu()` (`:401-410`) est inchangé, les lignes `@empreinte` des tables résumées (`RESUMES_PAR_EMPREINTE`, calculées par l'outillage via `empreinte_resume()` sur la même forme) sont inchangées — ces tables n'ont pas de colonne double (`actuary`, § 2 ; hypothèse à confirmer par la régénération de B4, qui doit montrer ces lignes identiques). Le point 2.5 de l'ADR 0009 reçoit sa réponse : les **grammaires de ligne convergent**, l'écrivain de valeurs vit dans `rapport` et l'outillage l'appelle ; les **formats restent distincts** (première ligne, en-tête, périmètre, tolérances). Annotation datée de l'ADR 0009 à rédiger par `architect` au commit de #35, avec celle de #47.

7.2. Si, plus tard, la forme « empreinte » devait entrer dans les `.tsv`, ce serait un changement de format (`tablexp reference 2`, ADR 0009, point 9.2) ; rien ne l'appelle.

### 8. Entrées-sorties : texte ↔ objet dans le package, fichier chez l'appelant

8.1. Les écrivains du package rendent des **octets** (`raw`) : UTF-8, LF, LF final, aucun CR, aucune marque d'ordre des octets ; les lecteurs reçoivent des **octets**. Le package **n'ouvre aucun fichier** pour le plan ni pour la fiche (E4.4 ; le fichier temporaire de `tools::md5sum`, ADR 0007, point 9.1, reste l'exception interne, invisible). L'appelant — application, tests, couche de lecture — écrit par `writeBin(octets, fichier)` et lit par `readBin(fichier, "raw", file.size(fichier))` ; un `character` lui appartient (`charToRaw(enc2utf8(x))` avant lecture, `rawToChar()` pour l'affichage).

8.2. **Pourquoi des octets et non un `character`** : `writeLines` en mode texte produit CRLF sous Windows (hypothèse de l'ADR 0007, point 9.3, non mesurée), les marques d'encodage de R varient selon la locale, et `readLines` réencode ; les octets sont le contrat, et l'empreinte éventuelle d'un fichier de fiche est alors bien définie. Un fichier altéré (CRLF après édition dans un éditeur Windows) est **refusé** avec un message qui nomme l'altération ; le tolérer serait corriger en silence (option écartée).

### 9. Module d'accueil : `rapport`, sans module nouveau

9.1. Tout vit dans `R/rapport.R`, module `rapport`, qui porte déjà la représentation canonique, la fiche et les empreintes (ADR 0007, point 2.1 : « quantités des rapports, fiche, empreintes ») et peut appeler tous les modules : (a) l'**écrivain canonique des valeurs** (point 3), section unique et délimitée du fichier — le **module profond** de la branche, seul endroit qui décide comment un double, une date, un nom ou une chaîne s'écrit ; test de suppression : quatre consommateurs (empreinte des données, empreinte du résultat en cinquième branche, texte du plan et de la fiche, outillage des références) pour une implémentation ; (b) `canoniser_plan()` (point 5) ; (c) `ecrire_plan()`, `lire_plan()`, `ecrire_fiche()`, `lire_fiche()` (noms indicatifs, exportés ; chaque export motivé par son appelant hors package et cité dans `docs/latex/`, E3.3).

9.2. **`lire_plan()` rend une donnée non validée.** Le graphe d'appels (ADR 0007, point 2.1) interdit à un module d'appeler `R/construire_table.R`, où vit `valider_plan()` ; la validation se fait **chez l'appelant** (`valider_plan()` est exportée, `NAMESPACE`, *vérifié*) ou **à l'entrée de `construire_table()`**, qui l'appelle toujours ; un plan importé reçoit donc exactement les refus d'un plan construit en mémoire (ADR 0007, point 5.4). `lire_fiche()` rend la liste de la fiche ; son `plan` est validé au rejeu.

9.3. `canoniser_plan()` est appelée par `construire_table()` et ne dépend d'aucun contenu métier autre que `CHAMPS_PLAN` et `PARAMETRES_ETAPES` (constantes de `R/construire_table.R`) ; comme `rapport` ne peut pas lire ces constantes sans arête vers `construire_table.R`, elles lui sont **passées en arguments** par `construire_table()` (même mécanique que la transmission des champs du plan aux étapes, ADR 0007, annotation du 17/10/2026). Alternative admise si `coder` la juge plus simple : la fonction dans `R/construire_table.R` (orchestration), à condition que l'écriture des valeurs reste dans `rapport`.

9.4. **Option écartée** : un module nouveau `serialisation` après `rapport` — il modifierait la table du point 2.1 de l'ADR 0007 sans gain de localité (les mêmes valeurs servent l'empreinte et le texte) ; à rouvrir si `rapport.R` devient trop long avec le rapport figé HTML (cinquième branche).

### 10. Quatre versions, un seul incrément par branche

| Version | Porteur | Ce qu'elle numérote | B4 |
|---|---|---|---|
| `version_fiche` (`VERSION_FICHE`) | `fiche$version_fiche` (grandeur de référence) | la **structure** de la fiche en mémoire : ensemble des champs et types canoniques | 1 → 2 (#42, #22 pt 6) |
| `tablexp canonique N` (`ENTETE_CANONIQUE`) | première ligne du texte empreinté ; `fiche$empreintes$representation` | la **définition** de la représentation canonique des données (quels octets pour quelle valeur) | 1 → 2 (#35, #19) |
| `tablexp plan N`, `tablexp fiche N` | première ligne du texte sérialisé ; **jamais un champ de l'objet** (#50) | la **grammaire** du texte | créées à 1 (#50) |
| `tablexp reference N` | première ligne des `.tsv` | le format des références (ADR 0009, point 9.2) | inchangée (1) |

Règles : (a) une version numérote un **état fusionné** ; dans une branche, chaque version s'incrémente **au plus une fois**, portée par le premier commit qui change la définition, et les états intermédiaires ne sont jamais publiés (aucune référence régénérée entre deux commits de la branche ; régénération unique, étape (5), M63) ; (b) l'incrément de `tablexp canonique` change `fiche/empreintes/donnees` de tout plan, parce que l'en-tête est empreinté : c'est voulu, une empreinte nomme sa définition ; (c) `version_fiche` s'incrémente à tout changement de l'ensemble des champs ou des types canoniques de la fiche ; (d) la version de grammaire s'incrémente à tout changement de grammaire, et un lecteur **refuse** une version inconnue ; (e) `tablexp reference` suit l'ADR 0009 ; (f) la cinquième branche, en calculant `resultat` et `code`, change `fiche/empreintes/resultat`, `/code` et `/statut_resultat_code` : régénération propre ; si elle ajoute un champ, `version_fiche` 2 → 3.

### 11. Empreinte du résultat : principe et périmètre

11.1. **Principe** (cinquième branche) : MD5 (ADR 0007, point 9.1, algorithme nommé) des octets de l'**aplatissement de l'objet en forme « empreinte »** — même grammaire de ligne que le point 6, doubles selon le point 2, première ligne propre (par exemple `tablexp resultat 1`, nommée dans la fiche). **Périmètre** : l'objet `construction` **moins** `execution`, `fiche$versions`, `fiche$plateforme`, `fiche$empreintes$resultat`, `fiche$empreintes$code` et `fiche$empreintes$statut_resultat_code` — ce dernier ajouté à la liste du § 1.4.1 parce qu'il décrit les deux champs exclus et change avec eux. L'empreinte couvre donc `fiche$plan`, `fiche$roles` et `fiche$empreintes$donnees` : elle identifie conjointement l'entrée, la déclaration et le résultat.

11.2. **Statut** : **même machine seulement** (E4.6, E3.6). Démonstration : mesure 6 du contexte — R4 et R5 diffèrent d'un ulp entre la plateforme de référence et cet hôte ; leurs empreintes de résultat différeraient, à entrée et plan identiques. De plus `NA` et `NaN` sont distingués par la forme « empreinte », alors que R ne garantit pas lequel sort d'une opération sur `NA` (point 2.2 ; `actuary`, 7 (e)). L'empreinte du résultat est un **témoin d'identité** (E3.6 : « dépend de la plateforme »), jamais un critère de rejeu chez un tiers (point 12).

11.3. **Effet** : aucun dans B4 (`resultat` et `code` restent `NA`, `statut_resultat_code` inchangé).

11.4. **Empreinte du code** : non définie ici (`actuary`, 7 (f) : le package installé ne garde ni sources ni `srcref`). Options pour la cinquième branche : MD5 des fichiers de `R/` relevé à la construction du package et embarqué sous `inst/` ; ou version de `tablexp` et SHA du commit. Décision par annotation du présent ADR.

### 12. Rejeu par un tiers : critère d'E3.7

Un tiers (certificateur, relecteur) qui rejoue une construction à partir de la fiche : (1) vérifie `fiche$empreintes$donnees` (exacte, portable) et `representation`, et `version_fiche` ; (2) exécute `construire_table(donnees, fiche$roles, fiche$plan, fiche$provenance)` sur le plan relu du texte ; (3) compare les grandeurs **à tolérance par classes** (`CLASSES_TOLERANCE`, ADR 0009) sur une autre machine, **au bit près** sur la même machine (E4.6) ; (4) n'emploie `fiche$empreintes$resultat` que comme témoin sur la même machine. Ce critère manque à E3.7 (`actuary`, 7 (a)) : note de lecture soumise (Q6).

## Options écartées

- **Une seule forme d'écriture des doubles** — `%.17g` partout (statu quo : #35 non résolue, empreinte non portable dès qu'une base porte une colonne double) ; octets partout (texte illisible, E3.7) ; arrondi correct en R pur (point 2.6, (v)). Question Q1.
- **`%a`, plus court aller-retour, `serialize()`** : point 2.6.
- **Refuser les années < 1000 (option (b) de #19 seule)** : point 4.2.
- **Canoniser dans `valider_plan()`** (qui rend le plan « inchangé et invisible », ADR 0007, point 5.4) : la validation ne modifie pas son entrée ; deux fonctions, deux responsabilités, et un test `valider_plan(canoniser_plan(p))`.
- **Canoniser par un tri `radix` des noms** : changerait `fiche/plan/@noms` et `fiche/roles/@noms` de R1 à R6 et ne serait pas « l'ordre du schéma » (lisibilité).
- **Écrire dans la fiche le plan résolu** (`plus_fine` → `dernier_anniversaire`) : point 5.2.
- **JSON, format indenté, `dput`, réutilisation du code de `tests/reference/`** : point 6.6.
- **Lecteur de doubles strict (`%.17g` exact) pour le plan** : interdirait l'édition à la main (E5.4) ; variante pour la fiche en Q3.
- **Tolérer CRLF à l'import** : point 8.2.
- **Module nouveau** : point 9.4.
- **Porter la version du texte par un champ de l'objet** : une régénération de plus pour #50 (#50, relecture Fable).

## Conséquences

- **Fichiers** : `R/rapport.R` (écrivain des valeurs en deux formes, `canoniser_plan()`, ordre canonique des rôles et de la provenance dans la fiche, écriture et lecture du plan et de la fiche, `VERSION_FICHE` 2, `ENTETE_CANONIQUE` « tablexp canonique 2 ») ; `R/construire_table.R:190` (canonisation à l'entrée, seule ligne de ce fichier, M63) ; `R/donnees.R` (domaine des dates : `type_conforme()`, `date1()` à `:296` — **adjacente** à la zone P1 `:273-280` : la session vérifie l'absence de conflit à la fusion de P1) ; `tests/unitaires/` (témoins : vecteurs de la table du contexte, empreinte hors R à année < 1000, plans de même sens `identical`, aller-retour, texte contenant du code, CR, versions inconnues) ; `tests/reference/outils_reference.R:297-302` (appel de l'écrivain du package en forme « texte ») ; `NAMESPACE` (quatre exports motivés) ; `docs/latex/` par `docwriter` en fin de branche (fiche : « plan canonique » au lieu de « plan reçu, inchangé », l. 3982 ; liste des champs de la fiche ; deux formes d'écriture ; grammaire du texte ; refus nouveaux) ; `CONTEXT.md` (entrées « Empreinte » et « Représentation canonique », ce commit) ; annotations des ADR 0005 (point 6), 0007 (point 12 remplacé ; (d) « mêmes `etapes` ») et 0008 (`libm`), ce commit ; annotation de l'ADR 0009 (points 2.5 et 9.5) au commit de #35 avec #47.
- **Agents et critères d'acceptation** : inchangés par rapport au § 1.4.1, avec trois précisions — #35 : option (iv), preuve de l'entrée inchangée (point 2.5), outillage basculé sur l'écrivain du package, `.tsv` à octets identiques avant régénération ; #19 : option (a) avec refus hors domaine, motif nommé, témoin hors R ; #42 : points 5.1 à 5.5, rôles et provenance si Q4 est acceptée, retraits si Q2 est acceptée ; #50 : points 6, 8, 9.
- **Effet sur les résultats** (tableau avant / après attendu de la régénération unique, par plan R1 à R6) : `fiche/version_fiche` 1 → 2 (valeur) ; `fiche/empreintes/representation` `tablexp canonique 1` → `tablexp canonique 2` (valeur de chaîne) ; `fiche/empreintes/donnees` (valeur de chaîne, en-tête empreinté ; preuve de l'entrée inchangée, point 2.5) ; si Q2 : `fiche/@noms` 25 → 21 et huit retraits par plan (point 5.5). **Toute autre ligne est une régression.** Aucune table finale, aucun verdict : visa d'`actuary` (`CLAUDE.md`, « Visa »). Transition #47 : natures « valeur », « valeur de chaîne », « retrait », simultanées sur chaque plan.
- **Ce que l'ADR ne règle pas** : la définition de l'empreinte du code (11.4) ; le calcul des empreintes du résultat et du code, le rapport figé, le CSV à en-tête (cinquième branche) ; la portabilité mesurée sous Windows et macOS (#49, M61) ; `graine` canonique (5.1 (g)), sans effet tant qu'aucune étape ne tire ; le libellé exact des motifs de refus et des noms de fonctions (fixés par `coder`, cités dans la documentation).
- **Vocabulaire** : `CONTEXT.md`, « Empreinte », « Représentation canonique » ; « forme d'empreinte », « forme texte », « plan canonique », « plan effectif » (paire) employés dans ce sens.

## Questions au mainteneur

1. **Une ou deux formes d'écriture des doubles ?** (a) **Deux** — octets IEEE 754 pour l'empreinte, `%.17g` pour le texte (points 2 et 3) ; (b) une seule, `%.17g` partout — #35 reste ouverte, aucune régénération pour #35, mais l'empreinte des données d'une base à colonne double n'est pas retrouvée sous Windows ; (c) une seule, octets partout — fiche illisible (E3.7). **Recommandation : (a)** (`architect` et `actuary`). Conséquence de (a) : `fiche/empreintes/representation` et `/donnees` changent pour R1 à R6 ; de (b) : seules `version_fiche` et la structure changent, #35 est reclassée hors plan.
2. **Retirer les copies de premier niveau de la fiche** (`transition`, `periode`, `delai_declaration`, `segmentation` ; #22, point 6) ? (a) **Oui, dans B4** (même incrément de `version_fiche`, même régénération) ; (b) non, la fiche dit que `plan` fait foi et garde les copies ; (c) plus tard (une régénération de plus). Touche le contrat « objet résultat » (ADR 0007, point 6.3). **Recommandation : (a)**. Conséquence de (a) : huit retraits et `fiche/@noms` par plan dans le tableau avant / après (point 5.5).
3. **Import d'une fiche écrite sous Windows** (doubles faux au 17ᵉ chiffre, 6,7 % des doubles mesurés) : (a) **lecteur de forme** — tout décimal lisible par `as.numeric`, valeur retenue = double lu, référence = `%.17g` réécrit (point 6.3 ; statut constat de mesure pour l'aller-retour inter-plateformes) ; (b) lecteur strict (`%.17g` exact) pour la **fiche** seulement, le plan restant éditable : une fiche Windows est refusée sous Linux pour certains doubles, avec un message ; (c) strict partout : interdit l'édition à la main (E5.4). **Recommandation : (a)**, parce que le rejeu inter-plateformes se compare de toute façon à tolérance (point 12) et que l'empreinte du résultat le révèle sur la même machine.
4. **Canoniser aussi l'ordre des rôles (ordre du catalogue) et des noms de la provenance, dans la fiche** (point 5.3) ? (a) **Oui, dans #42** — extension du périmètre fermé de B4 (deux classes d'équivalence de plus, `rapport` seul touché, R1 à R6 inchangés sur ces lignes) ; (b) non, issue séparée (la fiche reste non canonique sur deux classes mesurées). **Recommandation : (a)**.
5. **Ordre des octets** de la forme « empreinte » : (a) **petit-boutiste** (`endian = "little"`, natif de toutes les plateformes visées, `struct.pack('<d')`) ; (b) gros-boutiste (« ordre réseau »). Sans effet sur les propriétés ; fixe la valeur des vecteurs de test. **Recommandation : (a)**.
6. **Notes de lecture** à porter dans `docs/exigences.md` (document du mainteneur) : E4.5 — « plan effectif » = paire (plan canonique, paramètres retenus) (point 5.2) ; E3.7 — critère de rejeu par un tiers (point 12). (a) **Les deux, par amendement daté** ; (b) laisser aux annotations des ADR. **Recommandation : (a)**.
7. **Refus des dates hors de [0001-01-01, 9999-12-31]** (point 4), nouveau motif de refus dans `donnees` (changement de comportement, non de résultat) : (a) **oui** ; (b) écrire avec signe et plus de quatre chiffres (hors ISO 8601 à quatre chiffres, non recalculable par un outil courant). **Recommandation : (a)** (`actuary`).

Issues : #35, #19, #42, #22 (point 6), #50 ; #47 (transition) ; #49 (portabilité Windows, ajournée) ; cinquième branche `claude/fiche-rapport` (empreintes du résultat et du code).

## Annotation du 19 octobre 2026 — ADR accepté par le mainteneur (décision M64) ; questions 1 à 7 tranchées selon la recommandation (a)

Rédigée par `architect` d'après les réponses du mainteneur du 19/10/2026, rapportées par la session principale de la branche `claude/fiche-serialisation` (B4, PR #51) ; décision M64, `docs/feuille-de-route.md`, § 4. Le texte ci-dessus n'est pas réécrit ; seul l'en-tête `status` passe de `proposed` à `accepted`. La mention « Statut : `proposed` » du premier paragraphe et le conditionnel des points soumis (« si Q2 », « si Q4 est acceptée », « note de lecture soumise ») se lisent désormais à la lumière de la présente annotation.

**(a) Statut : `accepted`.** Le mainteneur a répondu aux sept questions de la section « Questions au mainteneur », chacune selon la recommandation (a) :

1. **Q1 — deux formes d'écriture des doubles** : octets IEEE 754 pour l'empreinte (point 2), `%.17g` pour le texte (point 3). #35 suit l'option (iv) ; `fiche/empreintes/representation` et `fiche/empreintes/donnees` changent pour R1 à R6 (point 2.5).
2. **Q2 — retrait des copies de premier niveau de la fiche** (`transition`, `periode`, `delai_declaration`, `segmentation` ; #22, point 6), **dans B4**, au même incrément de `version_fiche` et dans la même régénération (points 5.4 et 5.5). Le contrat « objet résultat » (ADR 0007, point 6.3) perd ces quatre champs ; `fiche/@noms` passe de 25 à 21 noms et huit chemins sont retirés par plan.
3. **Q3 — lecteur de forme** pour l'import : tout texte décimal lisible par `as.numeric` est accepté, la valeur retenue est le double lu (point 6.3).
4. **Q4 — ordre canonique des rôles (ordre du catalogue) et des noms de la provenance** (`fichier`, `empreinte`, `algorithme`) dans la fiche, **dans #42** (point 5.3). Le mainteneur accorde l'**extension du périmètre fermé de #42** que cela demande (`CLAUDE.md`, « Git et GitHub » : ajout noté dans la PR #51). Les lignes `fiche/roles` de R1 à R6 ne changent pas (point 5.3).
5. **Q5 — petit-boutiste** pour la forme d'empreinte (`endian = "little"`) ; les vecteurs de test du contexte en sont les valeurs.
6. **Q6 — notes de lecture datées** portées dans `docs/exigences.md` : E4.5 (« plan effectif » = paire plan canonique, paramètres retenus ; point 5.2) et E3.7 (critère de rejeu par un tiers ; point 12). Elles sont écrites par le même commit `docs:` que la présente annotation ; les exigences elles-mêmes ne changent pas.
7. **Q7 — refus nommé des dates hors de [0001-01-01, 9999-12-31]** dans le module `donnees` (point 4) : changement de comportement, non de résultat (R1 à R6 : dates de 1930 à 2024).

**(b) Annotations conditionnelles levées.** Les annotations du 19/10/2026 de l'ADR 0005 (point 6) et de l'ADR 0007 (troisième, point 12 remplacé ; numérotée « seconde » à sa rédaction, M65) étaient au statut « proposé, sous réserve de l'acceptation de l'ADR 0011 » : la condition est remplie ce jour ; elles valent à compter de la présente annotation, sans être réécrites. L'extension du point 3.2 de l'ADR 0009 (troisième annotation du 19/10/2026, (f)), qui réalise le point 2.5, est actée par la même décision (annotation du même jour de l'ADR 0009).

**(c) Précision de mise en œuvre pour #42** (décision du mainteneur du même jour, M64). Le retrait de `fiche/segmentation` n'a pas la même structure sur tous les plans : `character` de longueur 0 dans R2, de longueur 1 (`"sexe"`) dans R1, R3, R4, R5 et R6 (*vérifié* : `grep -n 'fiche/segmentation' tests/reference/R*.tsv`). La nature `retrait` déclarant un type et une longueur (ADR 0009, troisième annotation, (b)), une seule transition de #42 sur R1 à R6 ne peut pas le déclarer exactement. Il se déclare par **plusieurs transitions d'une même issue, à plans disjoints** (par exemple R2 seul, et R1, R3 à R6) ; `valider_transitions()` sera modifiée en ce sens dans le commit de #42 (ADR 0009, annotation du même jour).

**(d) Ce qui reste dû, inchangé** : #35 (option (iv), preuve hors R de l'entrée inchangée, point 2.5, et complément de la garde au titre de la réserve M2 d'`audit`, ADR 0009, troisième annotation, (f) 4) ; #19 (option (a) avec refus hors domaine) ; #42 (points 5.1 à 5.5 avec Q2 et Q4) ; régénération unique ; #50 (points 6, 8, 9). La portabilité de l'écriture par octets sous Windows et macOS reste une **hypothèse non mesurée** (point 1 ; #49, M61).

**Effet sur les résultats** : aucun par cette annotation. L'effet attendu de la régénération unique est celui des « Conséquences », lu sans conditionnel : par plan R1 à R6, `fiche/version_fiche` 1 → 2, `fiche/empreintes/representation` `tablexp canonique 1` → `tablexp canonique 2`, `fiche/empreintes/donnees` (sous la garde du point 3.2 étendu), `fiche/@noms` 25 → 21 et huit retraits. Toute autre ligne est une régression. Aucune table finale, aucun verdict : visa d'`actuary`.

Issues : #35, #19, #42, #22 (point 6), #50 ; #47. Décision M64. Branche `claude/fiche-serialisation`, PR #51.

## Annotation du 19 octobre 2026 (seconde) — précision des points 2.1 et 3.1 : le jeton se lit sur la valeur reçue

Rédigée par `architect` sur avis d'`actuary` du 19/10/2026, à la suite d'un constat d'`audit` sur #35 (branche `claude/fiche-serialisation`, PR #51). Précision de rédaction, **sans nouvelle décision** : elle rend la règle du point 2.1 conforme à ce que dit déjà le point 2.2. Le mainteneur en est informé par la PR #51. Le texte ci-dessus n'est pas réécrit.

**(a) Règle précisée.** Pour une valeur double `x` reçue : le jeton (`NA` si `is.na(x) & !is.nan(x)`, `NaN`, `Inf`, `-Inf`) se lit **sur `x`** ; `y <- x + 0` ne sert **qu'aux valeurs finies**, pour ramener `-0` à `0` avant `writeBin` (point 2.1). La même règle vaut pour la forme « texte » du point 3.1 : jeton lu sur `x`, `sprintf("%.17g", x + 0)` pour les seules valeurs finies.

**(b) Motif.** Le point 2.2 pose qu'« aucune opération n'est faite » sur les données reçues ; or la règle littérale du point 2.1 classe sur `x + 0`, qui est une opération. Mesuré sous x86-64 : `NA_real_` s'écrit `a20700000000f07f` et `NA_real_ + 0` `a20700000000f87f` ; le `NA` ne reste reconnu après l'addition que parce que le matériel propage la charge utile du NaN, ce que R ne garantit pas (`?NA`, R 4.3.3 : « this is not guaranteed and future CPUs and/or compilers may behave differently »). Classer sur `x + 0` exposerait donc la propriété (P1) (point 1.1) et le statut « toute plateforme » de `fiche$empreintes$donnees` à un comportement du matériel.

**(c) Effet sur les résultats : aucun** sur la plateforme de référence. Mesure d'`actuary` : pour `c(NA, NaN, NA + 1, 0/0, -0, 0, Inf, -Inf, 1.5)`, les classements sur `x` et sur `x + 0` sont `identical`. Aucun incrément de version (point 10) ; le point 2.5 est inchangé. Le comportement d'un matériel qui ne propage pas la charge utile (par exemple RISC-V) reste une **hypothèse non mesurée**. Le point 11.2 (empreinte du résultat, même machine seulement) est inchangé.

**(d) Signalé pour #19** (relevé d'`actuary`) : la branche `Date` de l'écrivain écrit `NA` pour tout `is.na(u)`, si bien qu'une date portée par un double `NaN` s'écrit `NA` ; le traitement relève de #19 (point 4), non de la présente précision.

Issues : #35 ; #19 (point (d)). Branche `claude/fiche-serialisation`, PR #51.

## Annotation du 19 octobre 2026 (troisième) — forme de la grammaire 1 du texte (points 6.1 à 6.4 et 7.1) : listes sans noms, profondeur, sous-dépassement, `factor`, Date à stockage integer, en-tête, `version_fiche`

Rédigée par `architect` à la suite de l'audit de #50 (constats C1 à C4) et de l'avis d'`actuary` du 19/10/2026 ; décision M66 du mainteneur du même jour (`docs/feuille-de-route.md`, § 4). Branche `claude/fiche-serialisation` (B4, PR #51), tête `50837f6`, diff non commité de #50 (`R/rapport.R:382-757`). Le texte ci-dessus n'est pas réécrit. Les grammaires `tablexp plan 1` et `tablexp fiche 1` n'ont jamais été publiées (créées dans B4, aucun état fusionné : point 10 (a)) : elles changent ici **sans nouvelle version**. Mesures exécutées par `architect` sous R 4.3.3, `tablexp` installé depuis l'arbre de travail (diff de #50 compris), environnement cloud (pile C de 7 969 177 octets, `Cstack_info()`), hors plateforme de référence.

**(a) Point 6.1, types : `factor` n'est pas un type de la grammaire 1** (avis d'`actuary`, (a)). La liste des types de la grammaire 1 est `double`, `integer`, `logical`, `character`, `Date`, `NULL` ; `factor` est refusé à l'écriture (`serialisation_impossible`) et, à la lecture, une ligne de type `factor` est un type inconnu (`texte_type_inconnu`). Motif : un facteur n'a pas d'aller-retour `identical` sans ses niveaux, et aucun plan valide n'en porte (*vérifié* : `valider_plan()` refuse un facteur en `segmentation`, `etapes$brut$estimateurs` et `etapes$donnees$exclusions`, motifs `segmentation_invalide`, `estimateurs_invalides`, `exclusions_invalides`). Une ligne `chemin/@niveaux` serait une **grammaire 2** (point 10 (d)). Le format des références, qui admet `factor` (ADR 0009, point 2.3), est inchangé.

**(b) Point 6.3, doubles : refus du sous-dépassement** (décision M66, qui précise Q3 de M64). Le lecteur de forme reste la règle (tout décimal lu par `as.numeric` en un double fini, plus les quatre jetons) ; il **refuse en outre**, par le motif nommé `texte_double_sous_depassement` (numéro de ligne dans `details$ligne`), un décimal dont la **mantisse** (partie avant `e` ou `E`) porte un chiffre non nul et qui est **relu à 0** (`-0` compris). Les sous-normaux relus non nuls restent admis. Motif (`actuary`) : une erreur relative de 100 % ; un `delai_declaration` écrit `1e-400` passerait `valider_plan()` comme 0. Mesure avant la règle (*vérifiée*) : `1e-400` et `2e-324` acceptés et relus 0 ; `3e-324` et `5e-324` relus `5e-324` ; `1e400` refusé (`texte_valeur_invalide`, non fini). Après la règle : `1e-400`, `-1e-400`, `2e-324` refusés ; `0`, `0.0`, `0e-400`, `3e-324`, `5e-324` admis ; `1e400` inchangé.

**(c) Point 6.4, aller-retour : une Date à stockage integer s'écrit** (avis d'`actuary`, (b) ; constat C4). Le refus actuel (« Date à stockage integer ») est **retiré** : un plan valide doit pouvoir s'exporter (E5.4), or *vérifié* : `typeof(as.Date(19000L))` vaut `"integer"` et un plan dont `periode$debut` est une Date integer passe `valider_plan()` mais est refusé par `ecrire_plan()` (`serialisation_impossible`). La Date s'écrit en ISO (point 4) et se **relit en double** : le stockage est perdu, sans effet sur le sens. Le point 6.4 se lit donc ainsi : `lire_plan(ecrire_plan(p))` est `identical` à `p` **quand `p` est canonique** (stockage double des dates, point 5.1) ; pour un `p` quelconque, il est `identical` au plan canonique de `p` pour le stockage des dates. Les octets écrits pour une Date integer et pour la même Date en double sont identiques. Rien d'autre à régler sous C4 : sur les variantes sondées (facteurs, Date nommée, chaîne nommée, niveau nommé ou à attribut, délai integer), seule la Date integer était à la fois acceptée par `valider_plan()` et refusée par l'écrivain ; la provenance n'admet que trois chaînes (`controler_provenance()`, `R/rapport.R:257-267`).

**(d) Points 6.1 et 6.2, listes sans noms : le nombre d'éléments est déclaré** (constat C1, majeur). *Vérifié* : `list(a = 1, b = list(10, 20, 30))` s'écrit avec `b/@noms<TAB>NULL<TAB>0`, et le texte privé de la ligne `b/[3]` est relu sans refus, `length(b)` valant 2 ; le lecteur lit des `[i]` tant qu'il en trouve. **Décision** : une liste **sans attribut `names`** s'écrit `chemin/@longueur<TAB>integer<TAB>1<TAB>n`, puis ses éléments `chemin/[1]` à `chemin/[n]` ; elle n'a pas de ligne `@noms`. Une liste **nommée** (attribut `names` présent, même de longueur 0 ou fait de chaînes vides) garde `chemin/@noms<TAB>character<TAB>n<TAB>…`, qui déclare déjà son nombre d'éléments. Le lecteur lit **exactement** `n` éléments ; une ligne `@longueur` d'un autre type que `integer`, d'une longueur autre que 1, `NA` ou négative est refusée (`texte_ligne_mal_formee`) ; un élément manquant ou excédentaire est refusé (`texte_chemin_inattendu`). La règle ne vaut que pour les listes sans noms : pour une liste nommée, une ligne `@longueur` répéterait la longueur de `@noms`, ajouterait une ligne par liste à la fiche lue par le relecteur et une seconde règle de cohérence, sans rien détecter de plus. Conséquence : chaque conteneur déclare son effectif (liste nommée par `@noms`, liste sans noms par `@longueur`, `data.frame` par `@colonnes` et `@lignes`, vecteur atomique par son champ `longueur`), et la racine contient toutes les lignes. **Un texte coupé à une frontière de ligne est donc toujours refusé.** `@longueur` ne peut pas être pris pour un nom, puisqu'un nom qui commence par `@` s'écrit `[i]` (`segments_texte()`). Effet sur R1 à R6 : aucun, puisque leurs fiches ne contiennent aucune liste sans noms (*vérifié* : 0 ligne `@noms<TAB>NULL` dans le texte des six fiches).

**(e) Écart à l'ADR 0009, point 2.3 : acté** (constat C2). L'ADR 0009 écrit `@noms` de type `character` et de longueur 0 « pour une liste vide ou sans noms ». La grammaire 1 s'en écarte : `list()` s'écrit `@longueur<TAB>integer<TAB>1<TAB>0` et `setNames(list(), character(0))` s'écrit `@noms<TAB>character<TAB>0` ; les deux objets ne sont pas `identical` (*vérifié* : le second porte `names = character(0)`), et l'aller-retour `identical` (point 6.4) exige qu'on les distingue. L'écriture `@noms<TAB>NULL<TAB>0` du diff de #50 est abandonnée au profit de (d). Le format `tablexp reference 1` ne change pas : aucun `.tsv` n'est touché (*vérifié* : 0 fichier de `tests/reference/` contient une ligne `@noms<TAB>NULL`, `@noms<TAB>character<TAB>0` ou `@longueur`). L'ADR 0009 n'est pas annoté : son format est inchangé, et son point 2.5 renvoie déjà au présent ADR.

**(f) Point 7.1, « les grammaires de ligne convergent » : précisé.** Les deux grammaires **partagent** la forme de ligne `chemin<TAB>type<TAB>longueur<TAB>valeurs`, les chemins joints par `/`, `[i]` pour un élément sans nom, `@noms` avant ses éléments (liste nommée) ou avant la ligne de valeurs (vecteur atomique nommé), `@colonnes` et `@lignes` pour un `data.frame`, la ligne `NULL`, et l'**écrivain de valeurs** en forme « texte » (`ecrire_valeurs()`, point 3), échappements compris. Elles **divergent** sur sept points :
1. la liste sans noms : `@noms` `character` de longueur 0 pour les références, `@longueur` pour la grammaire 1 ((d), (e)) ;
2. les noms qui ne peuvent pas être des segments (`NA`, nom en double, nom qui contient `/`, une tabulation ou une fin de ligne, ou qui commence par `@`, `#` ou `[`) : refusés par les références (`segments()`, `tests/reference/outils_reference.R:162-172`), écrits `[i]` par la grammaire 1, le nom étant porté par `@noms` ;
3. `factor` : admis par les références (converti en chaînes), exclu de la grammaire 1 ((a)) ;
4. la lecture des doubles : stricte pour les références (`double_lu()`), lecteur de forme avec refus du sous-dépassement pour la grammaire 1 (point 6.3, (b)) ;
5. les lignes propres aux références : `@classe`, et `@lignes` avec `@empreinte` pour les tables résumées ;
6. les lignes d'en-tête `#` de la grammaire 1, hors aller-retour ((h)) ;
7. la profondeur bornée de la grammaire 1 ((g)).

Les **formats** restent distincts (point 7.1) ; ce qui converge, c'est l'écrivain de valeurs et la forme de ligne.

**(g) Profondeur bornée** (constat C3, mineur, retenu). *Vérifié* : l'écriture d'une liste imbriquée sur 1 000 niveaux et la lecture d'un texte de 1 000 niveaux échouent par `C stack usage … too close to the limit` (800 niveaux passent), erreur sans motif nommé. Or le lecteur reçoit un texte édité, éventuellement altéré, et le point 6.2 veut des refus nommés. **Décision** : la **profondeur** d'une ligne est le nombre de segments de son chemin, sans le dernier segment s'il commence par `@` (racine : 0) ; elle vaut au plus `PROFONDEUR_MAX_TEXTE` = **32** (constante de `R/rapport.R`). À l'écriture, le dépassement est refusé avant toute récursion plus profonde (`serialisation_impossible`, chemin fautif dans `details$chemin`). À la lecture, il est contrôlé sur les chemins **avant** la reconstruction (`texte_profondeur_excessive`, première ligne fautive dans `details$ligne`), de sorte qu'aucun texte ne fait déborder la pile. Pourquoi 32 et non 100 : la profondeur mesurée des fiches de R1 à R6 est 4, ce qui laisse une marge d'un facteur 8. Le débordement survient entre 800 et 1 000 niveaux sur une pile de 8 Mo, soit environ 8 à 10 Ko par niveau (estimation déduite de cette mesure, *hypothèse*). 100 niveaux demanderaient environ 1 Mo, ce qui serait trop près de la limite d'une pile plus petite ; la taille de la pile sous Windows n'est pas mesurée (#49, M61). Une fiche future plus profonde que 32 relèvera d'une grammaire 2.

**(h) En-tête `#`, hors aller-retour** (avis d'`actuary`, (d)). Le lecteur ignore toujours ces lignes. L'en-tête comprend, dans cet ordre :
- `# grammaire`, **complétée**, dans le plan et dans la fiche : chemins joints par `/` ; `[i]` pour un élément sans nom ou dont le nom ne peut pas être un segment (le nom est alors porté par `@noms`) ; liste nommée décrite par `chemin/@noms` puis ses éléments ; liste sans noms par `chemin/@longueur` puis `[1]` à `[n]` ; vecteur nommé par `chemin/@noms` puis la ligne `chemin` ; `data.frame` écrit par colonnes, après `chemin/@colonnes` et `chemin/@lignes` ; `NULL` par `chemin NULL 0` ; profondeur au plus 32 ;
- `# doubles`, **complétée**, dans le plan et dans la fiche. Elle dit que le double relu fait foi et que `%.17g` le désigne sans ambiguïté (aller-retour exact) ; qu'à l'import toute écriture décimale est admise (`0.95` comme `0.94999999999999996`) ; que sont refusés un décimal non fini et un décimal non nul relu à 0 ; que les jetons sont `NA`, `NaN`, `Inf` et `-Inf`. Rédaction : « valeur exacte du double », formule de l'avis, ne doit pas laisser croire que `%.17g` écrit le développement décimal exact du double, qu'il n'écrit pas. Le texte dit « désigne exactement » ;
- `# dates`, `# chaînes`, `# délais`, `# codage` : inchangées ;
- fiche seulement : `# version_fiche`, `# representation` (inchangées), puis deux lignes nouvelles :
  - `# lecture` : les blocs d'E3.7 (ce qui a été calculé, avec quelles hypothèses, de quoi rejouer), chacun suivi des champs de la fiche qui le portent, **générés** depuis une constante `BLOCS_LECTURE_FICHE` de `R/rapport.R`. Un test vérifie que les blocs **partitionnent** `names(fiche)` (chaque champ dans un seul bloc, aucun champ hors bloc, aucun nom hors fiche), si bien qu'un champ ajouté à la fiche sans bloc fait échouer la batterie. L'affectation des champs aux blocs est une question de fond : `coder` part de la proposition de la consigne de reprise de #50, et `actuary` la valide à la revue de lisibilité (point 6.5) ;
  - `# rejeu` : la note de lecture d'E3.7 (`docs/exigences.md`, note du 19/10/2026), en une ligne.

Le plan ne porte ni `# lecture` ni `# rejeu`, car ces lignes décrivent des champs de la fiche.

**(i) `lire_fiche()` ne contrôle pas `version_fiche`** (avis d'`actuary`, (c)). Conformément au point 10 (d), la première ligne versionne la grammaire, pas la structure ; conformément au point 12 (1), c'est le tiers qui vérifie `version_fiche` au rejeu. `lire_fiche()` rend donc une fiche de `version_fiche` quelconque, comme `lire_plan()` rend un plan non validé (point 9.2). Le contrôle appartient au **futur rejeu** de la cinquième branche (`claude/fiche-rapport`), avec un motif nommé ; il sera fixé par une annotation du présent ADR. Le point 6.2 se lit avec ce partage.

**(j) Point 6.2, liste des refus, complétée** :
- « liste sans `@noms` » se lit « liste sans `@noms` ni `@longueur` » ;
- `@longueur` mal formé, élément manquant ou excédentaire ((d)) ;
- profondeur excessive (`texte_profondeur_excessive`, (g)) ;
- sous-dépassement d'un double (`texte_double_sous_depassement`, (b)).

Les motifs sont nommés ici parce que la décision M66 et le constat C3 demandent un motif nommé ; les autres libellés restent fixés par `coder` (« Conséquences »).

**Effet sur les résultats : aucun.** R1 à R6 ne contiennent ni liste sans noms, ni facteur, ni Date integer dans leurs fiches (point (d) ; plans canoniques : dates en double, point 5.1) ; le format des références est inchangé ; les fonctions touchées n'ont jamais été publiées. Il s'agit d'un changement de comportement de fonctions nouvelles de B4, sans incrément de version (point 10 (a)) et sans visa.

Issues : #50 ; #49 (taille de pile sous Windows, non mesurée) ; #64 (ordre des champs du corps, cinquième branche). Décision M66. Branche `claude/fiche-serialisation`, PR #51.

## Annotation du 20 octobre 2026 — point 5.1 (g) : domaine de la graine canonisée

Rédigée par `architect` sur recommandation d'`actuary-approfondi` (validation de fin de branche du 20/10/2026), branche `claude/fiche-serialisation` (B4, PR #51), tête `da565c7`. Le texte ci-dessus n'est pas réécrit. Les mesures citées ont été refaites par `architect` sous R 4.3.3, `tablexp` installé depuis l'arbre de travail à `da565c7` (environnement cloud, hors plateforme de référence) ; elles concordent avec celles d'`actuary` du même jour.

**(a) Constat** (#42, commit `3b62dff`). Le point 5.1 (g) dit seulement « `graine` … en integer ». `canoniser_plan()` (`R/rapport.R:309-315`) traite la graine plus finement :
- un `integer` sans `NA` est rendu tel quel, **quelle que soit sa longueur** (*vérifié* : `integer(0)` et `1:2` rendus inchangés) ;
- un `double` de longueur 1, fini, à valeur entière et de valeur absolue au plus `.Machine$integer.max` est converti en `integer` (*vérifié* : `20261016` donne `20261016L`, `-2147483647` donne `-2147483647L`) ;
- toute autre valeur est une **erreur de programmation** (`stop()`, « stockage non canonisable pour « graine » … plan non validé »). C'est le cas d'un `double` non entier, hors étendue, `NA`, `NaN` ou infini, ou de longueur autre que 1, et d'un `integer` qui contient un `NA`. *Vérifié* sur `1.5`, `2^31`, `NA_real_`, `NaN`, `Inf`, `c(1, 2)`, `numeric(0)`, `NA_integer_` et `c(1L, NA)`. Pour les autres types (`character`, `logical`…), le constat vient de la lecture de la condition `!is.integer(g)` (`R/rapport.R:313`).

**(b) Motif.** Deux plans de même sens doivent donner la même fiche (point 5.1). Or `set.seed()` convertit son argument en entier : `set.seed(20261016)` et `set.seed(20261016L)` donnent les mêmes tirages (*vérifié* : `runif(3)` `identical`). La même équivalence vaut pour `sous_graine(7)` et `sous_graine(7L)` (mesure d'`actuary` rapportée par #61, non refaite ici).

**(c) Portée : aucun effet dans B4.** Aucune étape du catalogue ne tire d'aléa (*vérifié* : `any(ETAPES$aleatoire)` vaut `FALSE`). `valider_plan()` refuse donc toute graine (`graine_inattendue`, `R/construire_table.R:139-142`), et `canoniser_plan()` n'est appelée qu'après `valider_plan()` (`R/construire_table.R:193`). Par `construire_table()`, ni la branche `double` ni le cas d'un `integer` de longueur autre que 1 ne sont atteignables.

**(d) Contrat renvoyé à la première étape aléatoire (#61).** Le contrat de validation de la graine sera fixé par la branche qui introduira la première étape aléatoire (bootstrap, E2.14). Il couvrira les types admis, la longueur 1, l'étendue et un refus nommé dans `valider_plan()`, posé **avant** `canoniser_plan()`. Ce contrat devra rester cohérent avec la liste de (a), de l'une de deux façons :
1. ou bien `valider_plan()` admet le `double` entier, et la conversion de `canoniser_plan()` demeure ;
2. ou bien il ne l'admet pas, et la branche `double` de `canoniser_plan()` est retirée **dans le même commit**.

Dans les deux cas, `valider_plan()` imposera la longueur 1 : le cas « `integer` de longueur autre que 1 rendu tel quel » cessera alors d'être atteignable, et ce même commit pourra resserrer `canoniser_plan()` en conséquence. Un élément à verser au choix, sans le trancher ici (*raisonnement, non mesuré*) : un plan relu de son texte porte la graine dans le type écrit sur sa ligne (point 6.1). Un plan canonique l'écrit `integer`, mais un plan édité à la main peut l'écrire `double`. L'option 1 rend donc l'import (E5.4) plus tolérant ; l'option 2 en fait un refus nommé.

**Effet sur les résultats : aucun.** Rien n'est modifié ici : l'annotation consigne le comportement déjà livré par `3b62dff`, qui n'est pas atteignable dans B4.

Issues : #61 (validation de la graine), #42 ; #43 (forme exacte de `sous_graine()`, close par la PR #52). Branche `claude/fiche-serialisation`, PR #51.

## Annotation du 20 octobre 2026 (seconde) — troisième annotation, (d) : un vecteur atomique nommé de longueur 0 est refusé à l'écriture

Rédigée par `architect` d'après un constat de la revue finale complète d'`audit` (effort `high`, règle 10) sur B4 à `da565c7`, et d'après la décision de la session principale du 20/10/2026 ; mise en œuvre confiée à `coder-approfondi`, **non commitée à la rédaction** (pas de SHA). Branche `claude/fiche-serialisation`, PR #51. Le texte ci-dessus, annotations comprises, n'est pas réécrit.

**(a) Constat.** La troisième annotation du 19/10/2026, (d), conclut : « Un texte coupé à une frontière de ligne est donc toujours refusé. » L'audit montre que c'est faux quand l'objet **finit** par un vecteur atomique **nommé de longueur 0**. `architect` l'a reproduit (*vérifié*, R 4.3.3, `da565c7`) : le corps de `ecrire_plan(list(a = 1, v = setNames(numeric(0), character(0))))` se termine par les deux lignes `v/@noms<TAB>character<TAB>0` et `v<TAB>double<TAB>0`. Privé de sa dernière ligne, le texte est relu **sans refus**, et `v` revient sous la forme `setNames(list(), character(0))`, liste nommée vide.

**Cause.** Un vecteur atomique nommé déclare son effectif sur sa ligne de valeurs, et non sur sa ligne `@noms`. Pour n = 0, la ligne `chemin/@noms<TAB>character<TAB>0` seule est aussi l'écriture **complète** d'une liste nommée vide ((e) de la même annotation). Le préfixe est donc un texte valide. Pour n ≥ 1, la coupure après `@noms` est refusée (*vérifié* sur `c(p = 1)`) : seul le cas n = 0 est en défaut.

**(b) Atteignabilité : nulle par le package.** Selon la mesure d'`audit`, aucune fiche produite par le package ni aucun plan valide ne contient un vecteur atomique nommé de longueur 0. `architect` l'a recoupé sur deux champs (*vérifié*) : `valider_plan()` refuse `segmentation` et `etapes$donnees$exclusions` valant `setNames(character(0), character(0))` (vecteur « sans attribut » exigé).

**(c) Décision** (session principale, 20/10/2026). `texte_objet()` **refuse à l'écriture**, par `serialisation_impossible` avec le chemin dans `details$chemin`, tout vecteur atomique de longueur 0 qui porte un attribut `names`. Cela vaut pour tous les types écrits, `Date` comprise : `atome()` admet aujourd'hui une `Date` nommée. La **grammaire 1 est inchangée** : aucune forme de ligne nouvelle, aucune version. La promesse de (d) est tenue par la restriction de l'écrivain, et se lit désormais ainsi : tout texte écrit par `ecrire_plan()` ou `ecrire_fiche()` dont on retire au moins une ligne du corps, en le coupant à une frontière de ligne, est refusé à la lecture.

**(d) Conséquence sur le point 6.4.** Le domaine de l'aller-retour exclut le vecteur atomique nommé de longueur 0, qui ne s'écrit plus. Parmi les cas adverses de #50, « vecteurs vides » se lit « vecteurs vides sans noms ». Les listes vides, nommées ou non, restent dans le domaine ((e) de la troisième annotation).

**(e) Options écartées.**
- **Déclarer l'effectif d'un vecteur nommé sur sa ligne `@noms`, ou ajouter une ligne `@longueur`** : la forme de ligne change, et chaque vecteur nommé de chaque fiche reçoit une ligne de plus à lire, pour un cas qu'aucune fiche ni aucun plan valide n'atteint ((b)).
- **Refuser à la lecture une ligne `@noms` de longueur 0 qui n'est suivie d'aucune ligne de valeurs** : impossible, car c'est l'écriture complète et légitime d'une liste nommée vide.

**(f) Objection mineure d'`architect`, recommandation non tranchée.** Après la restriction, le lecteur continuera d'accepter un texte **édité à la main** qui porte `v/@noms<TAB>character<TAB>0` suivi de `v<TAB>double<TAB>0` (*vérifié* à `da565c7` : `lire_plan(ecrire_plan(x))` est `identical` à `x`). Il rendra alors un objet que l'écrivain refuse : la langue lue sera plus large que la langue écrite, et l'équivalence « tout texte lu se réécrit » ne tiendra plus. **Recommandation** : dans le même commit, refuser aussi ce cas à la lecture, par un motif `texte_*` (par exemple `texte_ligne_mal_formee`), avec son témoin. La promesse de (c) n'en dépend pas. La décision revient à la session principale ; si le refus n'est pas ajouté, l'écart est consigné comme limite admise dans le commit.

**Tests attendus** dans le commit de `coder-approfondi` :
- refus à l'écriture de `setNames(numeric(0), character(0))`, de `setNames(character(0), character(0))` et d'une `Date` nommée de longueur 0 ;
- un vecteur nommé non vide et un vecteur vide sans noms restent écrits ;
- le témoin des préfixes stricts est étendu à un objet qui finit par un vecteur nommé non vide.

**Surface documentaire** (correction postérieure au passage de `docwriter`, revue sur son diff, règle 10) : `docs/latex/doc_outil_tables.tex`, l. ~4701 (« coupé à une frontière de ligne est toujours refusé ») et la liste des causes de `serialisation_impossible` ; commentaire `R/rapport.R:393-395`.

**Effet sur les résultats : aucun.** Les fiches de R1 à R6 ne contiennent aucun vecteur atomique nommé de longueur 0 (mesure d'`audit`). Il s'agit d'un changement de comportement d'une fonction nouvelle de B4, jamais publiée : pas d'incrément de version (point 10 (a)), pas de visa.

Issues : #50. Prolonge la troisième annotation du 19/10/2026 (décision M66). Branche `claude/fiche-serialisation`, PR #51.

## Annotation du 20 octobre 2026 (troisième) — troisième annotation du 19/10/2026, (i) : le contrôle de `version_fiche` au rejeu passe à la branche `claude/rapport-fige`

Rédigée par `architect` d'après la décision du mainteneur du 20/10/2026 (M68, question C.3 du point d'étape qui suit la fusion de la PR #51 ; `docs/feuille-de-route.md`, § 1.5 et § 2), commit (0) de la branche `claude/fiche-rapport`, partie de `main` à `2146717`. Le texte ci-dessus, annotations comprises, n'est pas réécrit.

**(a) Ce qui change.** La troisième annotation du 19/10/2026, (i), attribue le contrôle de `version_fiche` au « futur rejeu de la cinquième branche (`claude/fiche-rapport`) », avec un motif nommé fixé par une annotation du présent ADR. La cinquième branche est désormais consacrée à **fermer la structure de la fiche** : empreintes du résultat et du code (#67, point 11), champ `nombre_lignes_exclues` (#57), ordre des champs (#64), ordre des valeurs du plan canonique (#63), contrôle sous la locale C (#66), sous un seul incrément de `version_fiche` (2 → 3, point 10 (a)). Le **rejeu**, qui consomme cette fiche comme le rapport figé et le CSV à en-tête, passe à la branche suivante qui les porte, **`claude/rapport-fige`**.

**(b) Ce qui ne change pas.**
- `lire_fiche()` ne contrôle toujours pas `version_fiche` ((i) ; point 10 (d) : la première ligne du texte versionne la grammaire, non la structure).
- Le critère de rejeu par un tiers reste celui du point 12 et de la note de lecture d'E3.7. Le tiers vérifie `version_fiche`, la représentation et l'empreinte des données, puis exécute `construire_table(donnees, fiche$roles, fiche$plan, fiche$provenance)`, et compare à tolérance par classes sur une autre machine.
- Le contrat du rejeu outillé sera fixé par une annotation du présent ADR (ou par l'ADR du rapport figé) dans `claude/rapport-fige`. Il couvre le motif de refus d'une `version_fiche` inconnue, le contrôle de `representation` et de l'empreinte des données, et la place de la fonction dans le graphe d'appels.

**(c) Conséquence pour la cinquième branche.** Une fiche de `version_fiche` 3, produite par cette branche, sera relue par `lire_fiche()` sans contrôle de version jusqu'à `claude/rapport-fige`. C'est déjà le cas des fiches de version 2 depuis B4. Aucun rejeu outillé n'existe encore, si bien qu'aucune fiche n'est rejouée sous une version inconnue sans le dire. *Vérifié* sur `2146717` par `grep -n 'construire_table(' R/*.R` : hors de `R/construire_table.R`, seules des lignes de commentaire le mentionnent. Aucune fonction du package ne rejoue donc le `plan` d'une fiche relue ; seuls les tests le font, explicitement.

**Effet sur les résultats : aucun.** Il s'agit d'un renvoi de calendrier, sans modification du code.

Issues : #67, #57, #63, #64, #66 (cinquième branche) ; contrôles de rejeu à rédiger pour `claude/rapport-fige`. Décision M68.

## Annotation du 20 octobre 2026 (quatrième) — point 5.1 (h) révisé : ordre canonique des valeurs de `estimateurs`, `exclusions` et `segmentation` (#63)

Rédigée par `architect-approfondi` d'après la décision du mainteneur du 20/10/2026 (M69, point 2 ; `docs/feuille-de-route.md`, § 4), prise sur avis d'`actuary-approfondi` (étape (1) de la branche `claude/fiche-rapport`, PR #68). Branche à `af54361`. Le texte ci-dessus, annotations comprises, n'est pas réécrit. La présente annotation **revient sur le point 5.1 (h)** (« toute autre valeur inchangée ») pour trois champs.

**(a) Décision.** `canoniser_plan()` met dans un ordre canonique les valeurs de trois champs du plan :
- `etapes$brut$estimateurs`, dans l'ordre de `ESTIMATEURS_BRUT` (`R/brut.R:44`) ;
- `etapes$donnees$exclusions`, dans l'ordre du catalogue `c(MOTIFS_LIGNES, MOTIFS_TETE)` (`R/donnees.R:109-116`), qui est déjà l'ordre de restitution documenté (`tab:motifs`) ;
- `segmentation`, dans l'ordre de `ROLES_SEGMENTATION` (`R/donnees.R:76`).

Toute autre valeur reste inchangée : le point 5.1 (h) vaut pour le reste du plan.

**(b) Motif.** Ces trois champs sont des **ensembles**. `valider_plan()` y refuse les doublons (*vérifié* par lecture : `R/brut.R:167-168`, `R/donnees.R:346` et `:353`). Deux plans qui ne diffèrent que par l'ordre de ces valeurs ont donc le même sens, et le point 5.1 veut que deux plans de même sens donnent la même fiche. Mesures d'`actuary` (étape (1)) :
- pour `estimateurs`, les `etapes` sont identiques mais `fiche$plan` diffère. Or `fiche$hypotheses_brut$estimateurs` est déjà dans l'ordre canonique (`retenus <- ESTIMATEURS_BRUT[ESTIMATEURS_BRUT %in% estimateurs]`, `R/brut.R:492`, *vérifié* par lecture) : la fiche se contredit aujourd'hui ;
- pour `exclusions` et `segmentation`, seul l'ordre de présentation change (lignes, colonnes, avertissements), aucune valeur.

**(c) Forme.**
1. **Les vecteurs d'ordre sont passés en argument** à `canoniser_plan()` par `construire_table()`, comme `CHAMPS_PLAN` et `PARAMETRES_ETAPES` (point 9.3). Proposition de signature : `canoniser_plan(plan, champs, parametres, ordres)`, où `ordres` est une liste nommée par le chemin du champ dans le plan (`segmentation`, `etapes/donnees/exclusions`, `etapes/brut/estimateurs`), chaque élément étant le vecteur d'ordre. Les noms exacts sont fixés par `coder`.
2. **Ce choix n'est pas imposé par le graphe d'appels.** Les arêtes `rapport` → `donnees` et `rapport` → `brut` sont autorisées (ADR 0007, point 2.1), et `assembler_fiche()` lit déjà `CATALOGUE_ROLES`. Il est retenu pour la **localité**. `canoniser_plan()` ne lit aucune constante. Le seul endroit qui sait quel champ suit quel catalogue est l'appel, dans `construire_table()`. La fonction se teste avec des catalogues fabriqués.
3. **La liste `ordres` se construit au moment de l'appel**, dans `construire_table()` ou dans une fonction de `R/construire_table.R`, et **pas comme constante de premier niveau** de ce fichier. Les fichiers de `R/` sont évalués par ordre alphabétique à l'installation (`DESCRIPTION` n'a pas de champ `Collate`, *vérifié*), et `construire_table.R` passe avant `donnees.R`. Une constante de premier niveau qui lit `ROLES_SEGMENTATION` ferait donc échouer l'installation. *Vérifié* sur un paquet jouet sous R 4.3.3 : une constante de `a0.R` qui lit un objet de `b.R` donne « object 'b' not found » puis « lazy loading failed ».
4. **Aucune valeur n'est retirée en silence.** Une valeur absente du vecteur d'ordre, ou un doublon, est une erreur de programmation (`non_canonique()`, comme les autres stockages non canonisables). La forme `o[o %in% x]` seule perdrait une valeur inconnue sans le dire. Le contrôle est donc `all(x %in% o) && !anyDuplicated(x)` avant de réordonner. Une étape absente du plan (plan sans `brut`) n'a rien à canoniser.

**(d) Réserve v2 (E2.9).** Si un emboîtement de segments devient un jour nécessaire (plusieurs variables de segmentation en v2), il sera porté par un **paramètre déclaré à part**, jamais par l'ordre de `segmentation`. Cet ordre n'a plus de sens après la présente annotation.

**(e) Critère d'acceptation de #63** (remplace celui de `docs/feuille-de-route.md`, § 1.5, dont la clause « `etapes` `identical` dans les deux cas » a été **mesurée fausse** par `actuary` pour `exclusions` et `segmentation`) :
- deux plans qui ne diffèrent que par l'ordre des valeurs de l'un des trois champs, ou des trois, combiné ou non avec les permutations du point 5.1, donnent des objets `identical` hors `execution`, fiche comprise ;
- `valider_plan(canoniser_plan(p))` reste valide ;
- `canoniser_plan()` reste idempotente ;
- les plans R1 à R6 sont invariants. Ils sont déjà dans l'ordre canonique (*vérifié* sur les `.tsv` : `estimateurs` vaut `poisson, binomial` dans R1, R2, R3 et R5, `poisson` dans R4, `poisson, binomial, kaplan_meier` dans R6 ; `exclusions` est de longueur 0 ; `segmentation` vaut `sexe`, ou est de longueur 0 dans R2) ;
- un témoin montre l'erreur de programmation sur une valeur inconnue passée directement à `canoniser_plan()`.

**(f) Version.** Pour l'application du point 10 (c), la forme canonique des valeurs du plan fait partie de ce que numérote `version_fiche` : une fiche de version 3 garantit cet ordre, une fiche de version 2 ne le garantit pas. #63 tombe donc sous l'incrément 2 → 3 de la branche. Selon le point 10 (a), l'incrément est porté par le premier commit qui change la définition. L'ordre des commits du § 1.5 est ajusté en conséquence : #57, qui porte l'incrément, passe avant #63 (`docs/feuille-de-route.md`, § 1.5).

**Effet sur les résultats.**
- R1 à R6 : aucun.
- Plan non canonique sur l'un des trois champs : `fiche$plan` change et, pour `exclusions` et `segmentation`, l'ordre de présentation dans `etapes` et dans les avertissements aussi. Aucune valeur numérique ne change.

Aucune table finale ni aucun verdict n'est touché : visa d'`actuary`.

Issues : #63 ; #42 (point 5.1). Décision M69. Branche `claude/fiche-rapport`, PR #68.

## Annotation du 20 octobre 2026 (cinquième) — point 11 : première ligne `tablexp resultat 1`, périmètre précisé ; point 11.4 : empreinte du code, option (iv) recommandée, à défaut (i)

Rédigée par `architect-approfondi` d'après l'avis d'`actuary-approfondi` (étape (1) de `claude/fiche-rapport`, PR #68) et la décision du mainteneur du 20/10/2026 (M69, point 3). Cette décision demande de mettre en regard les options (iv) et (i) pour l'empreinte du code, avec une recommandation. **La décision définitive du mainteneur porte sur la présente annotation** (questions en fin). Branche à `af54361`. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Mesures refaites par `architect` sous R 4.3.3, Linux (environnement cloud, hors plateforme de référence).

**(a) Première ligne de l'aplatissement empreinté : `tablexp resultat 1`** (point 11.1). Décision de forme d'`architect`.
- **Nom.** En ASCII, sans accent, sur le modèle de `tablexp plan 1`, `tablexp fiche 1`, `tablexp canonique 2` et `tablexp reference 1`. Cela fait une **cinquième version** au tableau du point 10. Elle numérote la définition du texte empreinté : grammaire de ligne, forme « empreinte », périmètre. Elle s'incrémente selon le point 10 (a) et (d).
- **Contenu du texte.** La première ligne, puis le corps, **sans ligne d'en-tête `#`**. Le corps suit les règles de ligne du point 6.1 et de la troisième annotation du 19/10/2026 : `@noms`, `@longueur`, `@colonnes`, `@lignes`, `[i]`, profondeur au plus 32. Les valeurs sont en forme « empreinte » (point 2 et seconde annotation du 19/10/2026).
- **Champ de la fiche.** Le nom de la première ligne est consigné dans un champ `fiche$empreintes$representation_resultat`, placé avant `resultat`. Il est distinct de `representation`, qui nomme la représentation des données. Ce champ entre dans l'incrément 2 → 3 de la branche et ajoute une ligne `fiche/empreintes/@noms` au tableau avant / après.

**(b) Périmètre : l'objet porte un attribut que l'écrivain refuse** (constat, *vérifié* à `af54361`, plan R1 sur `jeu_reference()`).
- **Constat.** `etapes/donnees/resultat/lignes_conservees` porte un attribut `simulation` hérité du jeu reçu. Il a huit éléments : `loi_vraie`, `portefeuille`, `periode`, `graine`, `generateur`, `ordre_tirages`, `version_r`, `decomptes`. C'est le seul attribut hors `names`, `class` et `row.names` dans tout l'objet, hors `execution`. L'écrivain de la grammaire 1, appliqué à l'objet privé de sa classe et d'`execution`, le refuse : `serialisation_impossible`, « data.frame de classe data.frame ou d'attribut(s) names, class, row.names, simulation ». La racine porte en outre la classe `construction`. Le point 11.1 ne règle aucun de ces deux cas.
- **Recommandation (question 2).**
  - L'attribut `simulation` est **exclu par son nom**, sur une liste fermée déclarée ici, comme les attributs des tables résumées des références (ADR 0009, point 1.2). C'est une copie de métadonnées de l'entrée : il n'est pas calculé, le moteur ne le lit pas, et il contient `version_r`, une donnée de plateforme. L'entrée est identifiée par `fiche$empreintes$donnees`.
  - Tout autre attribut est une **erreur de programmation**, avec un témoin : rien n'est ignoré en silence.
  - La classe de la racine est **vérifiée** (`construction`) mais **non écrite** : la première ligne en tient lieu.
- **Options écartées.**
  - Écrire les attributs : il faudrait une ligne nouvelle (`@attributs`), donc une extension de grammaire pour une métadonnée.
  - Que le moteur cesse de recopier l'attribut : c'est un changement du contrat « objet résultat » (ADR 0007, point 6.3), hors du périmètre de la branche (issue à proposer si le mainteneur le souhaite).

**(c) Empreinte du code (point 11.4) : (iv) et (i) en regard.** Deux options sont écartées par la décision M69 :
- (ii), la version seule : `Version: 0.0.0.9000` n'a pas changé depuis `1d49e17`, alors que 27 commits ont touché `R/` depuis (*vérifié* : `git log --oneline 1d49e17..HEAD -- R/ | wc -l` rend 27) ;
- (iii), le SHA du commit : il est absent à l'exécution dans les jobs R sans git (M46) et ignore les modifications non commitées.

| | **(iv) MD5 des sources relevé à l'installation** | **(i) manifeste sous `inst/`** |
|---|---|---|
| Définition | `fiche$empreintes$code` = MD5 du texte « `<md5>␣␣R/<fichier>` », une ligne par fichier de `R/*.R`, fichiers triés par octets, LF. Calculé par du code de premier niveau du package pendant `R CMD INSTALL` | même valeur, écrite dans un fichier de `inst/` par un script ; le script a un mode `--verifier`, appelé par la CI (modèle : `fiches_jumelles.sh`) |
| Recalcul hors R | `LC_ALL=C md5sum R/*.R \| md5sum` (*vérifié* à `af54361` : `fd27ed57eccd8fb75238501b0ab52e4b`, en R et dans le shell) | idem |
| Ce que la valeur identifie | le texte source **effectivement installé**, modifications non commitées comprises | le texte source **déclaré** au dernier passage du script |
| Défaut non détecté | aucun dans le périmètre (voir la garde, ci-dessous) | une installation locale d'un arbre modifié sans relancer le script : l'empreinte est périmée et rien ne le dit ; la CI ne le voit qu'au push |
| Accès fichier à l'exécution | aucun : `construire_table()` lit une chaîne déjà stockée dans la base de chargement différé | il faut lire `system.file(...)` à l'exécution, ou relire le manifeste à l'installation, ce qui revient au mécanisme de (iv) |
| Contrôle de CI | aucun spécifique : test de batterie (ci-dessous) | contrôle `--verifier` en plus du test de batterie |
| Fondement | constat de plateforme, non documenté par R (ci-dessous) | outillage du dépôt |

**Mesures de (iv).**
- *Mesure d'`actuary`* : paquet jouet, installé depuis le dossier et depuis l'archive de `R CMD build`. Le répertoire courant est la racine des sources dans les deux cas, et le MD5 est égal.
- *Remesuré par `architect`* sur un paquet jouet (R 4.3.3, Linux) :
  - installé depuis le dossier : répertoire courant = dossier des sources ;
  - installé depuis l'archive : répertoire courant = `/tmp/Rtmp…/R.INSTALL…/jouet` ;
  - dans les deux cas, MD5 `fad3e2bc1d43a85b6ab26afc68f1d6f2`, égal à `LC_ALL=C md5sum R/*.R | md5sum` ;
  - le paquet installé ne garde dans `R/` que `jouet`, `jouet.rdb` et `jouet.rdx`.

**Compatibilité de (iv) avec l'architecture** (vérifiée par lecture et par mesure).
1. **Emplacement.** Une constante de premier niveau de `R/rapport.R`, module qui porte les empreintes (ADR 0007, point 2.1), sous la forme d'une affectation (`EMPREINTE_CODE <- local({...})`, nom indicatif).
   - Le contrôle du graphe attribue les affectations de premier niveau. Un appel nu serait un écart (`tests/controles/graphe_modules.R`, méthode, point 2, et limite (ii)).
   - Elle n'emploie que des fonctions de base (`list.files`, `read.dcf`, `tools::md5sum` ; `tools` est déjà employé, `R/rapport.R:259`) et ne lit aucune constante d'un autre module. Ce point compte à cause de l'ordre alphabétique d'évaluation (quatrième annotation du 20/10/2026, (c) 3).
   - `R/outils.R` n'est pas touché : il reste sans contenu métier et n'appelle aucun module.
2. **E4.4 et point 8.1.** Le calcul a lieu **pendant l'installation**, quand `R CMD INSTALL` évalue le code de premier niveau pour construire la base de chargement différé.
   - Ce n'est pas une lecture de fichier **par le moteur à l'exécution**. `construire_table()` n'ouvre aucun fichier et lit une chaîne déjà stockée.
   - Ce n'est pas non plus une lecture de **données** : E4.4 vise les données d'entrée, qui restent un `data.frame`.
   - Le point 8.1 (« le package n'ouvre aucun fichier pour le plan ni pour la fiche ») reste vrai à l'exécution.
3. **Garde.**
   - Le code vérifie que le répertoire courant est la racine des sources de `tablexp` : `DESCRIPTION` lisible avec `Package: tablexp`, et `R/rapport.R` présent.
   - Si ce n'est pas le cas, l'empreinte vaut `NA` et `statut_resultat_code` le dit en toutes lettres (« sources introuvables à l'installation »). Rien n'est deviné.
   - Recommandation : `NA` avec ce statut plutôt qu'un refus d'installation. Une installation sur une plateforme non mesurée reste alors utilisable, et elle le dit.
   - La garde porte sur `R/*.R`. Or `R CMD INSTALL` évalue aussi les fichiers `.r`, `.S`, `.s` et `.q` de `R/`. Un test vérifie donc que `R/` ne contient que des fichiers `*.R` : sinon, l'empreinte ne couvrirait pas tout le code.
4. **`installer_tablexp()` des batteries.**
   - Elle installe par `R CMD INSTALL --no-docs -l <lib> <racine>` (`tests/harnais.R:345-347`, lu), donc depuis la racine.
   - La réutilisation d'une bibliothèque par `TABLEXP_BIBLIOTHEQUE` exige une empreinte de l'arbre source égale, et cette empreinte couvre `R/` récursivement (`tests/harnais.R:280-290`) : une bibliothèque réutilisée a donc la même empreinte du code.
   - **Test exigé** : l'empreinte installée n'est pas `NA` et elle est égale au recalcul fait par la batterie sur `R/*.R` de la racine qu'elle a installée. Ce test vérifie en même temps l'hypothèse du répertoire courant.
   - **Point à reprendre par `coder`.** La sonde UTF-8 du harnais lit le littéral `STATUT_EMPREINTES_NON_CALCULEES` (`tests/harnais.R:313-320`, M54), que #67 retire ou remplace. Elle doit viser un littéral non ASCII qui reste dans le moteur, par exemple le nouveau statut.
5. **Statut.**
   - Objet portable : c'est le texte source, en LF imposé par `.gitattributes` (`* text=auto eol=lf`).
   - Écriture exacte : MD5 d'octets.
   - Le mécanisme d'installation (répertoire courant égal à la racine des sources) est un **constat de plateforme** sous Linux et R 4.3.3, non documenté par R. Il n'est pas mesuré sous Windows ni sous macOS (#49, M61) ; la garde et le test de batterie le surveillent.
   - L'empreinte identifie le **texte source**, pas le comportement numérique : celui-ci dépend aussi de R, du BLAS et de la `libm` (`fiche$versions`, `fiche$plateforme`).
   - Elle est hors de l'empreinte du résultat (point 11.1).
   - La ligne `code` du tableau du point 1.1 se lit désormais « toute plateforme pour l'objet et l'écriture ; mécanisme d'installation constaté sous Linux seulement ».

**Recommandation : (iv), à défaut (i).** (iv) identifie ce qui est installé, sans valeur déclarée à tenir à jour, sans contrôle de CI supplémentaire et sans lecture de fichier à l'exécution. Sa faiblesse est de reposer sur un comportement non documenté de `R CMD INSTALL`. La garde (`NA` et statut nommé) et le test d'égalité au recalcul la rendent visible sans la corriger en silence. (i) reste le repli si le mainteneur refuse de dépendre d'un comportement non documenté.

**(d) `statut_resultat_code`.** Le libellé est fixé par `coder` et validé par `actuary`. Il dit :
- pour le résultat : témoin d'identité sur la même machine seulement (point 11.2 ; E3.6) ;
- pour le code : MD5 du texte source des fichiers `R/*.R` relevé à l'installation, recalculable par `LC_ALL=C md5sum R/*.R | md5sum`, qui n'identifie pas le comportement numérique ;
- le cas échéant : « sources introuvables à l'installation ».

**Effet sur les résultats** (régénération unique de la branche, par plan R1 à R6) :
- `fiche/empreintes/resultat` et `fiche/empreintes/code` passent de `NA` à une valeur, comparées par jeton selon l'annotation du 20/10/2026 (seconde) de l'ADR 0009 ;
- `fiche/empreintes/statut_resultat_code` : valeur de chaîne ;
- `fiche/empreintes/representation_resultat` : création ;
- `fiche/empreintes/@noms` change.

Tout est compris dans l'incrément `version_fiche` 2 → 3. Aucune table finale ni aucun verdict : visa d'`actuary`.

**Questions au mainteneur.**
1. **Empreinte du code** : (iv), MD5 des sources relevé à l'installation, avec `NA` et statut nommé si les sources sont introuvables ; ou (i), manifeste sous `inst/` vérifié par la CI. **Recommandation : (iv).**
2. **Attribut `simulation` de `lignes_conservees`** : (a) exclu de l'empreinte du résultat par son nom, sur une liste fermée, tout autre attribut étant une erreur de programmation ; (b) écrit dans le texte empreinté (extension de grammaire) ; (c) retiré de l'objet par le moteur (issue séparée, contrat « objet résultat »). **Recommandation : (a).**

Issues : #67 ; #22 (point 1) ; #49 (Windows et macOS non mesurés). Décision M69 (mise en regard demandée) ; décision définitive attendue. Branche `claude/fiche-rapport`, PR #68.

## Annotation du 20 octobre 2026 (sixième) — Décision du mainteneur sur la cinquième annotation (M70)

Rédigée par `architect` d'après la décision du mainteneur du 20/10/2026 (M70 ; `docs/feuille-de-route.md`, § 4), rapportée par la session principale de la branche `claude/fiche-rapport` (PR #68), branche à `df74de8`. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Les questions 1 et 2 de la cinquième annotation du 20/10/2026 sont tranchées selon leur recommandation.

1. **Question 1 — empreinte du code (point 11.4) : option (iv) retenue.** `fiche$empreintes$code` est le MD5 des sources `R/*.R`, calculé par le code de premier niveau du package pendant `R CMD INSTALL`, selon la définition, la garde et le test d'égalité au recalcul de la cinquième annotation, (c). Si les sources sont introuvables à l'installation, l'empreinte vaut `NA` et `statut_resultat_code` le dit en toutes lettres ; l'installation n'échoue pas. L'option (i), manifeste sous `inst/` vérifié par la CI, n'est plus qu'un **repli documenté**, à rouvrir par une nouvelle annotation si le mécanisme de (iv) se révèle défaillant (garde ou test en échec, plateforme non conforme, #49). Le point 11.4 se lit désormais avec cette décision.
2. **Question 2 — attribut `simulation` de `etapes/donnees/resultat/lignes_conservees` : option (a) retenue.** L'attribut est exclu de l'empreinte du résultat **par son nom**, sur une liste fermée déclarée dans le code (un seul nom aujourd'hui). Tout autre attribut inattendu est une **erreur de programmation**, avec un témoin ; rien n'est ignoré en silence. La classe `construction` de la racine est vérifiée et non écrite (cinquième annotation, (b)). Les options (b), extension de grammaire, et (c), retrait par le moteur, sont écartées pour les raisons données en (b) de la cinquième annotation.
3. **Ordre des commits** : #57, porteur de l'incrément `version_fiche` 2 → 3, précède #63 (quatrième annotation du 20/10/2026, (f) ; `docs/feuille-de-route.md`, § 1.5). Déjà écrit, acté sans changement.

**Effet sur les résultats : aucun** par la présente annotation. L'effet attendu du commit de #67 est celui de la cinquième annotation (« Effet sur les résultats »), lu sans alternative ; aucune table finale, aucun verdict : visa d'`actuary`.

Issues : #67 ; #57, #63 (ordre des commits) ; #49 (Windows et macOS non mesurés). Décision M70. Branche `claude/fiche-rapport`, PR #68.

## Annotation du 20 octobre 2026 (septième) — Décision du mainteneur sur le périmètre de l'empreinte du résultat (M71)

Rédigée par `architect` d'après la décision du mainteneur du 20/10/2026 (M71 ; `docs/feuille-de-route.md`, § 4), prise sur l'avis d'`actuary-approfondi` et rapportée par la session principale de la branche `claude/fiche-rapport` (PR #68), branche à `57ee1f3`. Le texte ci-dessus, annotations comprises, n'est pas réécrit : la présente annotation **rectifie** un constat de la cinquième annotation du 20/10/2026, (b), et **révise** la décision M70, point 2 (sixième annotation du 20/10/2026, point 2).

**Origine.** À l'implémentation de #67, `coder-approfondi` a constaté que le périmètre littéral du point 11.1 (objet entier moins `execution`, `fiche$versions`, `fiche$plateforme` et les champs d'empreinte), avec la seule exclusion de l'attribut `simulation` (M70, point 2), fait échouer `construire_table()` par une erreur de programmation de l'écrivain sur des entrées **valides, acceptées à `57ee1f3`** : toute exclusion effective (noms de lignes non automatiques de `lignes_conservees`), un sous-ensemble fait par l'utilisateur, une colonne hors rôle POSIXct, une classe `tbl_df`, un attribut quelconque. Cause : `etapes/donnees/resultat/lignes_conservees` est une copie de l'entrée (`donnees[-exclues, , drop = FALSE]`, `R/donnees.R:572`, lu à `57ee1f3`), que l'écrivain de la grammaire 1 refuse en partie (troisième annotation du 19/10/2026). Constats de `coder-approfondi` et remesure d'`actuary-approfondi`, rapportés par la session ; *non remesurés par `architect`* (la tâche parallèle modifie `R/` dans l'arbre de travail ; aucune installation du package dans cette consultation).

**(a) Rectification de la cinquième annotation du 20/10/2026, (b), « Constat ».** La phrase « C'est le seul attribut hors `names`, `class` et `row.names` dans tout l'objet, hors `execution` » n'est vraie que pour le cas mesuré : plan R1 sur `jeu_reference()`, **sans exclusion**. Elle est fausse en général : `lignes_conservees` hérite de l'entrée tous ses attributs, sa classe et, dès qu'une exclusion retire une ligne, des noms de lignes non automatiques (remesure d'`actuary-approfondi`). La recommandation (a) de la cinquième annotation, et la décision M70, point 2, qui la retient, reposaient sur ce constat trop étroit.

**(b) Point 1 de M71 (Q1, option (a)) — `lignes_conservees` hors du périmètre de l'empreinte du résultat.**
- Le chemin `etapes/donnees/resultat/lignes_conservees` sort du périmètre du point 11.1. Les chemins exclus forment une **liste fermée déclarée dans le code** (`CHEMINS_HORS_RESULTAT`, nom retenu par la décision) ; le point 11.1 se lit désormais : l'objet `construction` moins `execution`, `fiche$versions`, `fiche$plateforme`, `fiche$empreintes$resultat`, `fiche$empreintes$code`, `fiche$empreintes$statut_resultat_code` **et `etapes/donnees/resultat/lignes_conservees`**.
- **Motif.** Cette copie est entièrement déterminée par l'entrée, identifiée par `fiche$empreintes$donnees`, et par `numeros_conserves`, qui reste dans le périmètre (`R/donnees.R:573`, `:686`, lus à `57ee1f3`). Ce qu'elle porte en plus (colonnes hors rôle, noms de lignes, classe, attributs) n'est lu par aucun module : le moteur ne lit l'entrée conservée que par `col()`, colonne de rôle par colonne de rôle (`R/donnees.R:581`, lu). L'empreinte du résultat continue donc d'identifier conjointement l'entrée, la déclaration et le résultat (point 11.1, dernière phrase).
- **Mesure d'`actuary-approfondi`** (rapportée) : entrée de base ; colonne hors rôle facteur, puis POSIXct ; attribut quelconque ; classe `tbl_df` ; noms de lignes ; attribut `simulation` → même empreinte du résultat.
- **Révision de M70, point 2.** L'exclusion de l'attribut `simulation` **par son nom** devient sans objet : l'attribut ne se trouvait qu'à ce chemin. Le reste de M70, point 2, tient : liste fermée déclarée dans le code ; **tout autre attribut, à tout autre chemin, est une erreur de programmation**, avec un témoin ; rien n'est ignoré en silence ; la classe `construction` de la racine est vérifiée et non écrite.
- **Options écartées.**
  - Lecture stricte du point 11.1 : régression, `construire_table()` refuserait des entrées valides acceptées aujourd'hui.
  - (b') Copie réduite aux colonnes de rôle : change le contrat de l'objet résultat (ADR 0007, point 6.3), double une entrée déjà identifiée, et coûte environ 2,5 s de plus à 10⁶ lignes (mesure d'`actuary-approfondi`, rapportée).
  - (c') Forme « empreinte » tolérante aux classes et attributs inconnus : elle les ignorerait en silence.
  - (d) Ne plus garder la copie dans l'objet : changement de contrat, hors du périmètre de la branche.

**(c) Point 2 de M71 (Q2) — `factor` en forme « empreinte ».**
- Un facteur est admis en forme « empreinte » **par ses libellés**, sous le type `factor`, comme dans l'empreinte des données (point 2.3). La forme « texte » le refuse toujours (grammaire 1 ; troisième annotation du 19/10/2026, (a), inchangée). C'est une précision de la forme « empreinte » dans le périmètre de `tablexp resultat 1`, non une extension de la grammaire du texte.
- **Motif.** Les niveaux ne changent aucun résultat : les clés de cellule sont converties en chaînes et triées (`segments_observations()`, `R/exposition.R:291-300`, lu à `57ee1f3`).
- **Condition de validité.** Le test d'invariance aux niveaux (`tests/unitaires/test_exposition.R:318`, « segmentation : clés indépendantes des niveaux d'un facteur », lu à `57ee1f3`) et le témoin ajouté par #67 doivent rester verts ; s'ils tombent, ce choix est à rouvrir.
- `ordered` et `factor` aux mêmes libellés s'écrivent pareil.

**(d) Point 3 de M71 (Q3) — libellés de `statut_resultat_code`, et rectification de la cinquième annotation, (d).**
- Résultat : « témoin d'identité sur la même machine seulement (E3.6, E4.6), jamais critère de rejeu chez un tiers ».
- Code : « MD5 du relevé des MD5 des fichiers R/*.R, fait à l'installation (recalcul depuis la racine des sources : LC_ALL=C md5sum R/*.R | md5sum) ; identifie le texte source, non le comportement numérique, qui dépend aussi de R, du BLAS et de la libm ».
- **Rectification.** La cinquième annotation, (d), dit « MD5 du texte source des fichiers `R/*.R` ». La valeur est le **MD5 du relevé des MD5** (une ligne « `<md5>␣␣R/<fichier>` » par fichier, triés par octets, LF), comme le dit correctement le tableau de la cinquième annotation, (c), ligne « Définition » ; elle n'est pas le MD5 du texte source concaténé. La lecture de (d) se fait avec la présente précision. Le cas « sources introuvables à l'installation » est inchangé.

**(e) Point 4 de M71 (Q4) — régression de #67 dans l'unité contrat.** Dans l'unité contrat, `id_contrat`, `id_tete` et `date_naissance` sont recopiées entières dans `observations` (`R/donnees.R:625-629`, lu à `57ee1f3`) ; un attribut `label` sur l'une d'elles ferait refuser l'empreinte. Correction **dans le commit de #67**, par sous-indiçage, comme dans l'unité tête. C'est une normalisation de la quantité dérivée `observations` : l'entrée et sa copie restent intactes, ce n'est pas une correction des données (`docs/exigences.md` § 2). Témoins dans les deux unités.

**(f) Point 5 de M71 (Q5) — coût.** Surcoût mesuré à 10⁶ lignes (mesure rapportée par la session) : empreinte du résultat de 4,4 à 5,5 s, soit +35 à +60 % sur `construire_table()`, surtout pour l'écriture de `observations`. Jugé acceptable pour la branche (E1.3). L'optimisation est renvoyée à **#71** (« moteur : coût de l'empreinte du résultat (écriture de observations) à 10⁶ lignes »), créée le 20/10/2026 sur accord du mainteneur, rattachée à un lot ultérieur, circuit 3, `moteur:`.

**Effet sur les résultats : aucun** par la présente annotation. L'effet attendu du commit de #67 reste celui de la cinquième annotation (« Effet sur les résultats ») : `fiche/empreintes/resultat` et `/code` comparées par jeton, `statut_resultat_code` (valeur de chaîne, libellés du (d)), `representation_resultat` créé, `fiche/empreintes/@noms`. Le correctif (e) ne change aucune grandeur des références : R1 à R6 n'ont aucun attribut `label` (hypothèse à confirmer par le tableau avant / après du commit de #67). Aucune table finale, aucun verdict : visa d'`actuary`.

Issues : #67 ; #71 (optimisation) ; #49 (Windows et macOS non mesurés). Décision M71, qui révise M70, point 2. Branche `claude/fiche-rapport`, PR #68.

## Annotation du 20 octobre 2026 (huitième) — Extension de M71 Q4 aux facteurs de rôle (M72)

Rédigée par `architect` d'après la décision du mainteneur du 20/10/2026 (M72 ; `docs/feuille-de-route.md`, § 4), prise sur un constat majeur de l'audit léger de #67 et l'avis d'`actuary-approfondi`, rapportée par la session principale de la branche `claude/fiche-rapport` (PR #68), branche à `8a03ccc`. Le texte ci-dessus, annotations comprises, n'est pas réécrit : la présente annotation **étend** la septième annotation du 20/10/2026, (e) (M71, Q4).

**(a) Constat.** Un facteur de rôle catégorie (`sexe`, ou `segment` quand le plan est segmenté) qui porte l'attribut `contrasts`, ou qui est de sous-classe (`c("mafac", "factor")`), est admis par `type_conforme()` (`R/donnees.R`) ; à l'implémentation de #67, il était recopié tel quel dans `observations` et refusé par l'écrivain en forme « empreinte ». `construire_table()` échouait donc sur une entrée valide : régression de #67, du même type que celle de l'unité contrat (septième annotation, (e)). Constat de l'audit et mesure d'`actuary-approfondi`, rapportés par la session ; *non remesurés par `architect`*.

**(b) Décision (M72) : M71 Q4 s'étend aux facteurs `sexe` et `segment`, dans les deux unités.**
- La copie dans `observations` est normalisée par la fonction locale `categorie()` de `preparer_donnees()` (`R/donnees.R:642-647`, lu à `8a03ccc`) : `structure(unclass(x)[i], levels = levels(x), class = if (is.ordered(x)) c("ordered", "factor") else "factor")`.
- Effet : `contrasts` et tout autre attribut sont retirés (sauf `names`) ; une sous-classe est ramenée à `factor` (ou `ordered`) ; `ordered` reste distinct de `factor` ; les niveaux sont gardés tels quels, ordre et niveaux inutilisés compris. Une chaîne ou un entier est sous-indicé `[i]`, comme le veut M71, Q4.
- C'est une normalisation de la **quantité dérivée** `observations` : l'entrée et sa copie `lignes_conservees` restent intactes ; ce n'est pas une correction des données (`docs/exigences.md` § 2).
- **Option écartée** : refuser ces facteurs à la validation. Elle resserrerait le contrat d'entrée pour une métadonnée sans effet sur le résultat.
- **Témoins** dans les deux unités (tête et contrat), pour `sexe` et pour `segment`.

**(c) Complément de la sixième annotation (empreinte du code, option (iv)) : fichier illisible.** À la reprise d'audit de #67, `empreinte_sources()` (`R/rapport.R:428-440`, lu à `8a03ccc`) rend `NA` quand un fichier de `R/` est illisible (`tools::md5sum` rend `NA`), avec le statut « sources introuvables », au lieu de hacher un relevé qui contiendrait « NA ». C'est l'application de la garde de la cinquième annotation, (c) 3 (« rien n'est deviné ») ; l'installation n'échoue pas.

**Mise en œuvre** : commit `5422404` (#67), avec le reste de #67 ; `8a03ccc`, commit `docs:` minimal de concordance (règle 9, exception « écart de concordance »).

**Effet sur les résultats : aucun** pour les entrées déjà acceptées (mesuré par `actuary-approfondi` et par `audit`, rapporté). L'effet du commit de #67 reste celui des cinquième et septième annotations. Aucune table finale, aucun verdict : visa d'`actuary`.

Issues : #67. Décision M72, qui étend M71, Q4. Branche `claude/fiche-rapport`, PR #68.

## Annotation du 20 octobre 2026 (neuvième) — renvois périmés au code : `canoniser_plan()` et `tools::md5sum` (décision M77, (a))

Rédigée par `architect-approfondi` à l'ouverture de la branche `claude/forme-exacte-suite` (sixième branche), sur `main` à `a6a74df`, d'après le point d'étape du 20/10/2026 qui a suivi la fusion de la PR #68, et sur décision du mainteneur du même jour (M77, (a)). Elle suit le modèle de la troisième annotation du 20/10/2026 de l'ADR 0009. Le texte ci-dessus, annotations comprises, n'est pas réécrit. La présente annotation dit seulement où se lisent aujourd'hui les objets que deux passages désignent ; les constats de ces passages sont inchangés.

**(a) Annotation du 20/10/2026 (première), (a), point 5.1 (g)**. Cette annotation a été rédigée à `da565c7`. Elle situe `canoniser_plan()` en `R/rapport.R:309-315` et la condition `!is.integer(g)` en `R/rapport.R:313`. À `da565c7`, ces lignes étaient exactes : `canoniser_plan()` était définie en `:294`, et les lignes 309 à 315 portaient le bloc de la graine. À `a6a74df` :
- `canoniser_plan()` est définie en `R/rapport.R:476` ;
- le bloc de la graine (`if ("graine" %in% names(p))`) occupe les lignes 491 à 497, à l'identique, caractère pour caractère ;
- la condition `if (!is.integer(g) || anyNA(g)) non_canonique("graine")` est en `:495`.

Depuis #63 (`bc75978`), la signature a un quatrième argument, `ordres` (quatrième annotation du 20/10/2026). Le traitement de la graine n'a pas changé : le constat du point (a) reste exact.

**(b) Annotation du 20/10/2026 (cinquième), « Compatibilité de (iv) avec l'architecture », point 1**. Cette annotation a été rédigée à `af54361`. Elle dit que `tools` « est déjà employé, `R/rapport.R:259` ». À `af54361`, la ligne 259 était l'appel `tools::md5sum` d'`empreinte_donnees()`. À `a6a74df`, `tools::md5sum` est appelée en trois endroits de `R/rapport.R` :
- `:324`, dans `empreinte_donnees()` : c'est l'appel que désignait l'annotation ;
- `:370`, dans `md5_octets()` ;
- `:436`, dans `empreinte_sources()`, qui calcule l'empreinte du code selon l'option (iv) (M70).

`md5_octets()` et `empreinte_sources()` ont été introduites par #67 (`5422404`). La prémisse du passage, « `tools` est déjà employé par le module `rapport` », reste vraie.

**Mesures** (`architect-approfondi`, 20/10/2026, *vérifié*) :
- `grep -n 'canoniser_plan <- function\|tools::md5sum' R/*.R` à `a6a74df` rend `R/rapport.R:476` pour la définition, et `:324`, `:370`, `:436` pour les appels (plus un commentaire en `:13`) ;
- `grep -n 'if ("graine" %in% names(p))' R/rapport.R` rend `:491` ; `sed -n 491,497p R/rapport.R` reproduit les sept lignes de `git show da565c7:R/rapport.R | sed -n 309,315p` ;
- `git show da565c7:R/rapport.R | grep -n 'canoniser_plan <- function\|is.integer(g)'` rend `:294` et `:313` ;
- `git show af54361:R/rapport.R | grep -n 'tools::md5sum\|^empreinte_donnees'` rend `:259` (appel) et `:255` (définition d'`empreinte_donnees()`) ;
- `git log -S` situe l'ajout de l'argument `ordres` en `bc75978`, et la création de `md5_octets()` et d'`empreinte_sources()` en `5422404`.

**Portée.** Les autres renvois `fichier:ligne` du présent ADR ne sont pas remesurés ici. Chacun se lit au SHA de rédaction de la section qui le porte, quand elle le nomme, et le nom de l'objet fait foi. C'est la convention ajoutée le même jour au gabarit des ADR (`docs/adr/0000-gabarit.md`, M77, (b)) ; elle vaut pour les renvois à venir et sert de règle de lecture pour les renvois existants. Les numéros de ligne cités dans la présente annotation datent de `a6a74df`.

**Effet sur les résultats : aucun.** Aucun code n'est modifié par cette annotation.

Issues : #63 ; #67. Décision M77, (a). ADR 0009, troisième annotation du 20/10/2026 (modèle). Branche `claude/forme-exacte-suite`.

## Annotation du 24 octobre 2026 — troisième annotation du 20/10/2026, (b) : le contrat du rejeu outillé est fixé par l'ADR 0012 ; point 9.4 : condition de réouverture du module ; points 3.1 et 8.1 : rapport figé

Rédigée par `architect-approfondi` (Fable, consultation 1/3 de la branche `claude/rapport-fige`, B8, PR #88 ; `docs/agents/routage.md`, § 4.1.3 ; décision M97). Statut : **acceptée** — rédigée « sous réserve de l'acceptation de l'ADR 0012 », réserve levée le 24/10/2026 par l'acceptation de l'ADR 0012 (décision M107 ; noms `ecrire_rapport()`, `rejouer_fiche()` et classe `rejeu` confirmés, M110). Le texte ci-dessus, annotations comprises, n'est pas réécrit. Numéros de ligne relevés à `8e66111` ; le nom de l'objet fait foi (M77, (b)).

**(a) Troisième annotation du 20/10/2026, (b) : contrat du rejeu outillé.** Cette annotation annonçait que le contrat « sera fixé par une annotation du présent ADR (ou par l'ADR du rapport figé) ». Il est fixé par l'**ADR 0012, point 3** : fonction exportée `rejouer_fiche(donnees, fiche)` dans `R/construire_table.R` (le module `rapport` ne peut pas appeler `construire_table()`, ADR 0007, point 2.1) ; neuf étapes dans un ordre fixé, arrêt au premier refus ; versions admises limitées à la version courante (`VERSIONS_FICHE_REJEU`, constante de `R/rapport.R` à côté de `VERSION_FICHE`, point 10 (d) : aucune migration silencieuse) ; refus nommés, module `construire_table` : `fiche_non_conforme`, `version_fiche_non_admise` (message citant la version lue, les versions admises, `fiche$versions$tablexp` et `fiche$empreintes$code`), `algorithme_empreinte_inconnu`, `representation_non_admise`, `empreinte_donnees_discordante` ; contrôles d'entrée de `construire_table()` refaits avant l'empreinte des données, elle-même recalculée **avant** `construire_table()` ; écart d'empreinte du code, de R, de plateforme, de fiche et d'empreinte du résultat en **témoins** d'un bilan séparé, jamais en refus ; l'objet rendu reste `identical` hors `execution` à un original. Les points **(b) de la troisième annotation du 20/10/2026 qui ne changent pas** restent vrais : `lire_fiche()` ne contrôle toujours pas `version_fiche` ((i) de la troisième annotation du 19/10/2026) ; le **point 12** (critère de rejeu par un tiers) et la note de lecture d'E3.7 sont inchangés : `rejouer_fiche()` en outille les étapes (1), (2) et (4), l'étape (3) — comparaison à tolérance par classes sur une autre machine — restant hors du rejeu outillé.

**(b) Point 9.4 (module nouveau, « à rouvrir si `rapport.R` devient trop long avec le rapport figé HTML »).** Le rapport figé (`ecrire_rapport()`) va dans `R/rapport.R`, section délimitée ; aucun module nouveau n'est créé pour un seul rendu. La condition de réouverture est **précisée** : un module `rendu`, placé après `rapport` dans le tableau 2.1 de l'ADR 0007, sera décidé par annotation de l'ADR 0012 quand un **second rendu** existera (tables CSV et xlsx à en-tête, M93 ; rapport figé du suivi, Q26), la longueur du fichier n'étant pas, à elle seule, un motif (ADR 0012, point 1.4).

**(c) Point 3.1 (un seul écrivain) et point 8.1 (octets chez l'appelant).** Le rapport figé est le **cinquième consommateur** de l'écrivain `ecrire_valeurs()` (`R/rapport.R:241`) en forme « texte » (après l'empreinte des données, l'empreinte du résultat, le texte du plan et de la fiche, l'outillage des références) : chaque valeur affichée en vient, chaînes entre guillemets droits comprises, si bien que le rapport, la fiche écrite et les `.tsv` portent les mêmes caractères ; aucune autre mise en forme d'un double n'est admise dans le rendu (`format()`, `formatC()`, `prettyNum()`, `as.character()`, `paste()`). `ecrire_rapport()` rend des octets UTF-8, LF, sans marque d'ordre des octets, le fichier étant écrit par l'appelant : le point 8.1 s'étend au rapport (troisième livrable en octets, après le plan et la fiche).

**(d) Point 11.2 (témoin d'identité) : un consommateur de plus.** `ecrire_rapport()` recalcule `empreinte_resultat()` sur l'objet reçu et refuse (`objet_modifie`) si elle diffère de `x$fiche$empreintes$resultat`. Ce recalcul porte sur les bits de l'objet (forme « empreinte », propriété (P1) du point 1.1), non sur le calcul : il est portable, et un objet sauvegardé puis rechargé passe (*vérifié* par `architect` le 24/10/2026 sur R1 à 10⁵ lignes, `tablexp` installé depuis `8e66111`). Le statut « même machine seulement » du point 11.2 concerne la comparaison de deux **calculs**, non celle d'un objet à lui-même.

**Effet sur les résultats : aucun.** Fonctions nouvelles ; aucune version du point 10 ne change par la présente annotation (l'incrément de `version_fiche` 3 → 4 relève de #77, annotation à venir au commit (2)).

Issues : #86, #87 ; #77 (version admise au rejeu). ADR 0012. Branche `claude/rapport-fige`, PR #88.

## Annotation du 24 octobre 2026 (seconde) — point 10 (c) : `version_fiche` 3 → 4 pour le champ `fiche$plateforme$bibliotheque_c` (#77)

Rédigée par `architect` au commit (2) de la branche `claude/rapport-fige` (PR #88), selon le plan accepté (M93 ; feuille de route, § 1.8) et la réserve R3 du visa d'`actuary-approfondi` du 24/10/2026. Elle tranche le critère 4 de #77. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Numéros de ligne relevés sur l'arbre de travail du commit (2), parti de `b24c432` ; le nom de l'objet fait foi (M77, (b)).

**(a) Décision : `VERSION_FICHE` passe de 3L à 4L** (`R/rapport.R:63`). C'est l'application du point 10 (c) : l'ensemble des champs de la fiche change, puisqu'un champ s'ajoute sous `plateforme`. Sans l'incrément, une fiche de version 3, qui n'a pas le champ, ne se distinguerait pas d'une fiche de version 4 où la bibliothèque C n'a pas été relevée. Les deux cas ont un sens différent : « champ inexistant à cette version » d'un côté, « relevé tenté, sans valeur » de l'autre. Seul le numéro de version les sépare. Le point 10 (a) est respecté : c'est le seul incrément de `version_fiche` de la branche (M83 ; #70 n'ajoute aucun champ).

**(b) Le champ.** `fiche$plateforme$bibliotheque_c` est le **dernier** champ de `plateforme`, après `lapack` (`assembler_fiche()`, `R/rapport.R:607`). Sa valeur est rendue par `bibliotheque_c()` (`R/rapport.R:584`). C'est `extSoftVersion()[["iconv"]]` telle quelle, la valeur brute `unknown` de R comprise. Si la valeur est vide, absente ou n'est pas un texte, le champ vaut la mention « non relevée » (constante `MENTION_BIBLIOTHEQUE_C_NON_RELEVEE`, `R/rapport.R:583`). Rien n'est deviné : pas de seconde source, pas d'appel système. *Vérifié* par `architect` le 24/10/2026 (R 4.3.3, hôte cloud, `tablexp` installé depuis l'arbre de travail dans une bibliothèque temporaire) : `bibliotheque_c()` rend `glibc 2.39` ; `unknown` reste `unknown` ; une chaîne vide, un vecteur sans `iconv` ou une liste rendent « non relevée » ; `VERSION_FICHE` vaut 4.

**(c) Ce que dit la valeur : lecture du source de R 4.3.3.** La valeur vient de `do_eSoftVersion()`, `src/main/platform.c`, l. 3592-3610 (tag svn `R-4-3-3` ; même fichier dans l'archive CRAN `R-4.3.3.tar.gz`, SHA-256 `80851231393b85bf3877ee9e39b282e750ed864c5ec60cbd68e6e139f0520330`). Le préprocesseur retient le premier cas vrai, dans cet ordre :

1. `_LIBICONV_VERSION` : « GNU libiconv X.Y », ou « Apple or GNU libiconv X.Y » sous macOS ;
2. `_WIN32` : « win_iconv » ;
3. `__GLIBC__` : « glibc » suivi de `gnu_get_libc_version()`, fonction **appelée à l'exécution**, qui donne la glibc chargée et non celle de la compilation ;
4. sinon « unknown ».

*Vérifié* par `architect` le 24/10/2026 sur `https://svn.r-project.org/R/tags/R-4-3-3/src/main/platform.c`. Le critère 1 de #77 est rempli : la valeur n'est pas une version de compilation, et le repli de la feuille de route (§ 1.8, « Risque » : option B de M93) n'a pas lieu. **Limite de lecture** : le champ ne désigne la glibc, donc la `libm` dont viennent les écarts d'un ulp entre plateformes (ADR 0008, seconde annotation du 19/10/2026), **que si sa valeur commence par « glibc »**. Dans les autres cas, il désigne l'implémentation d'iconv (libiconv, win_iconv) ou rien (`unknown`), jamais la `libm`. Un lecteur de la fiche, et le rapport figé (#87), le présentent sous ce nom, sans en tirer davantage. Le critère 2 de #77, la valeur mesurée sous Windows (`win_iconv` attendu d'après le cas 2), sera fourni par le mainteneur. Jusque-là, cette valeur reste *non vérifiée* par mesure.

**(d) Effet sur les empreintes et les références.**

- **Le champ ne change pas l'empreinte du résultat.** `fiche/plateforme` est dans `CHEMINS_HORS_RESULTAT` (`R/rapport.R:437` ; point 11.1 et septième annotation du 20/10/2026).
- **L'incrément la change.** `fiche/version_fiche` est empreinté. L'empreinte du résultat change donc pour R1 à R6, ainsi que la grandeur de référence `fiche/version_fiche` (3 → 4 ; `tests/reference/R1.tsv:186` vaut 3 avant le commit). Ces six plans, plus le jeton de l'empreinte du code, font tout le tableau avant / après du commit (2) (M113). Toute autre ligne d'écart est une régression.
- **En-têtes des références.** Le champ n'entre pas dans les grandeurs des références, parce que l'outillage retire `fiche$plateforme` (`tests/reference/outils_reference.R:251`). Il apparaît dans leur en-tête, hors comparaison, par la ligne `fiche$plateforme/bibliotheque_c` d'`entete_reference()` (ADR 0009, points 2.2 et 7.1, inchangés).
- **Visa et régénération.** Aucune table finale, aucun verdict et aucune valeur de table homologuée ne change : le visa d'`actuary` suffit (M83). Les références sont régénérées une seule fois pour la branche, sur la CI, par la session principale, juste après le commit (2) (point 10 (a) ; M63).

**(e) Relecture des fiches de version 3.** Une fiche de version 3, sans le champ, est relue par `lire_fiche()` (`R/rapport.R:1150`) sans refus, et l'objet relu est `identical` à l'original (mesure d'`audit`, 24/10/2026). C'est le comportement prévu : `lire_fiche()` ne contrôle pas `version_fiche` ((i) de la troisième annotation du 19/10/2026 ; annotation du 24/10/2026, (a)). Le refus d'une version non admise relève du rejeu outillé, `rejouer_fiche()` (#86, commit (3)) : `VERSIONS_FICHE_REJEU` y vaudra la version finale de la branche, soit 4 (ADR 0012, point 3.5). Une fiche de version 3 y sera refusée par `version_fiche_non_admise`, sans migration (point 10 (d)).

**Effet sur les résultats.** `fiche/version_fiche` passe de 3 à 4, et l'empreinte du résultat de R1 à R6 change en conséquence. Le nouveau champ est hors empreinte et hors grandeurs de référence. Aucune autre version du point 10 ne change : `tablexp canonique 2`, `tablexp resultat 1`, `tablexp plan 1`, `tablexp fiche 1` et `tablexp reference 1` restent identiques, puisque la grammaire écrit le nouveau champ comme toute chaîne.

Issues : #77 (critères 1 et 4 ; critère 2 en attente du mainteneur) ; #86 (version admise au rejeu). ADR 0008 (réserve sur la `libm`), ADR 0009 (points 2.2 et 7.1), ADR 0012 (point 3.5). Décisions M83, M93, M113. Branche `claude/rapport-fige`, PR #88.

## Annotation du 26 octobre 2026 — point 2.6, option (v) rouverte pour la seule forme « texte » (#104, option (b)) ; points 3.1 et 3.2 ; point 11 : commande de recalcul de l'empreinte du code (#107)

Rédigée par `architect-approfondi` à l'étape (3c) de la branche `claude/ecriture-portable` (B10, PR #116), selon le plan accepté (M149 ; `docs/feuille-de-route.md`, § 1.10) et la décision du mainteneur du 26/10/2026 (M161). Le texte ci-dessus, annotations comprises, n'est pas réécrit. Numéros de ligne relevés à `3b42737` ; le nom de l'objet fait foi (M77, (b)).

Sources :
- spécification commune de #104 et #107 par `actuary-approfondi` (étape (3'), https://github.com/Gerard-Garey/outil_tables/issues/104#issuecomment-6410091378, annexe https://github.com/Gerard-Garey/outil_tables/issues/104#issuecomment-6410096535 ; partie B, https://github.com/Gerard-Garey/outil_tables/issues/107#issuecomment-6410091639) ;
- rapport de mesure de l'étape (3a) par `coder-approfondi` (https://github.com/Gerard-Garey/outil_tables/pull/116#issuecomment-6411554386) ;
- avis et visa d'`actuary` sur l'étape (3b) (https://github.com/Gerard-Garey/outil_tables/pull/116#issuecomment-6412066357) ;
- commits `53e225b` (prototype et scripts de mesure sous `tests/mesures/ecriture_17g/`) et `3b42737` (intégration), messages compris.

Les mesures de ces sources ont été faites sous R 4.3.3, glibc 2.39 et Python 3.13.17, sur un hôte cloud à un cœur, **hors plateforme de référence**. Celles qu'`architect` a refaites pour la présente annotation sont marquées « remesuré ».

**(a) Décision : la forme « texte » des doubles est calculée par `tablexp`, sans la bibliothèque C.** Le mainteneur a retenu l'option (b) de #104 le 26/10/2026 (M161), au point de décision prévu par M148, sur le rapport de (3a) : seuils S0 à S7 tenus, recommandation (b). Intégration par `3b42737`.

1. **Ce qui change.** La fermeture `doubles_texte()` d'`ecrire_valeurs()` (`R/rapport.R:561`) appelle `octets_17g()` (`R/rapport.R:474`) au lieu de `sprintf("%.17g", x + 0)`. L'algorithme est le V1 de la spécification, un développement décimal exact :
   - a = m·2^e, avec m impair, lu sur les octets IEEE 754 ;
   - Z = m·2^e, ou Z = m·5^(−e) si e < 0, en tranches de base 10⁷ (`BASE_TRANCHES`) ;
   - arrondi sur les chiffres de Z.

   Les invariants sont I1 à I5. Aucun double n'est mis en forme par `sprintf()`, `format()`, `formatC()` ni `as.character()` : les chiffres sont calculés sur des entiers exacts, inférieurs à 2⁵³. La table des puissances `PUISSANCES_TRANCHES` (`R/rapport.R:319`) est une constante d'installation (avis d'`actuary`, Q2).
2. **Ce qui ne change pas dans la définition du texte.**
   - 17 chiffres significatifs, forme `%.17g` de la norme C :
     - notation fixe si −4 ≤ X < 17, sinon exposant signé d'au moins deux chiffres ;
     - zéros de fin retirés, point retiré s'il ne reste rien après lui.
   - Arrondi au plus proche, égalité vers le chiffre pair.
   - Écriture de `x + 0` (`-0` s'écrit `0`).
   - Jetons `NA`, `NaN`, `Inf`, `-Inf` lus sur la valeur reçue, par la règle de `doubles_empreinte()`.
   - Sous glibc, les octets sont ceux d'avant : la glibc est l'oracle. Aucun double écrit ne change (point (c)).
3. **Portée de la réouverture.** L'option (v) du point 2.6 est rouverte **pour la seule forme « texte »**. Pour la forme « empreinte » (point 2), le choix des octets IEEE 754 et le rejet des options (i) à (vi) restent entiers : l'empreinte n'a pas à être lisible, et ses octets sont exacts par construction à moindre coût (point 2.4).
4. **Inchangés aussi :**
   - le lecteur (point 6.3, `as.numeric`) ;
   - l'écrivain unique (point 3.1) ;
   - les versions du point 10. *Vérifié* : le diff de `3b42737` sous `R/` ne touche aucune constante de version ni aucune première ligne `tablexp plan 1`, `tablexp fiche 1`, `tablexp canonique 2`, `tablexp resultat 1`, `tablexp reference 1` (`git show 3b42737 -- R/ | grep -n '^[-+].*VERSION'` rend une sortie vide).
   - Seul le libellé `CONVENTIONS_TEXTE["doubles"]` (`R/rapport.R:1026`) change. Il n'entre dans aucune version : c'est une valeur de chaîne de l'en-tête, visée par `actuary` (point (d)).

**(b) Réponse aux trois motifs du rejet de l'option (v), point 2.6 : « lourd, lent, et ne règle pas la lecture ».**

1. **« Lourd »**
   - **Code.** Le prototype compte 181 lignes non vides hors commentaires (S6, seuil de 250). *Remesuré* sur le diff de `3b42737` dans `R/rapport.R` : +186 et −11 lignes de code. La commande est `git show 3b42737 -- R/rapport.R`, filtrée sur les lignes ajoutées ou retirées, non vides et hors commentaires ; ce décompte comprend le libellé de `CONVENTIONS_TEXTE`.
   - **Fonctions.** R de base seulement ; la liste des fonctions employées est relevée par `getParseData` (rapport de (3a), § 7). `%%` et `%/%` ne portent que sur des entiers.
   - **Grands entiers.** Les « plus de 1 000 bits pour les sous-normaux » du point 2.6 sont réels : Z a jusqu'à 767 chiffres, soit 108 tranches. Leur coût est borné :
     - table de 2 098 × 108 tranches, 1,7 Mo, construite en 0,069 s ; installation allongée de 0,46 s (S5) ;
     - mémoire maximale de 148,4 Mo à 10⁶ doubles au pire (sous-normaux), contre 267 Mo pour `sprintf` ; c'est l'effet de blocs de 2¹⁴ valeurs et de matrices de 2¹⁸ éléments au plus (S4).
   - **Prix réel : la maintenance.**
     - une preuve d'environ une page, I1 à I5 (point (c)) ;
     - les témoins T1 à T3 dans la batterie unitaire ;
     - le contrôle hors batterie `tests/controles/ecriture_doubles_texte.R`, exécuté par une étape de CI hors des étapes « Batterie : ».
   - Le prototype et ses scripts de mesure sont conservés sous `tests/mesures/ecriture_17g/` (`53e225b`, M161).
2. **« Lent »**
   - **Coût par double (S1).** 8,97 à 11,53 µs sur les doubles de R1 à R6, contre 1,06 à 1,16 µs pour `sprintf`. Au pire cas, uniforme en exposant : 15,45 µs. Sous-normaux seuls : 25,61 µs, hors seuil.
   - **Coût par appel (S2).** 0,445 ms.
   - **Artefacts (S3).** Au plus +1,54 ms par plan, +3,08 ms par fiche et +0,078 s par rapport figé ; +0,37 s pour les six `.tsv`.
   - **Coût projeté.** Environ **+5 s** pour une construction prospective qui écrit environ 4,4·10⁵ doubles : 5,1 s à 11,5 µs par double. Les densités de doubles des étapes à venir sont des *hypothèses* de la spécification, non mesurées.
   - **Batterie (S7, seuil de +15 s).**
     - Les témoins T1 à T3 coûtent environ 2,8 s (avis d'`actuary`).
     - Mesuré par composantes, S7 vaut **environ 4,9 s** (message de `3b42737`).
   - *Remesuré* par `architect` le 26/10/2026 : `LC_ALL=C.UTF-8 Rscript tests/controles/ecriture_doubles_texte.R` écrit 2 423 344 doubles en 26,15 s, soit 10,79 µs par double.
   - **Conclusion.** Le surcoût est d'un ordre de grandeur par double. Mais il porte sur le **nombre de doubles écrits** en forme « texte », non sur le volume de calcul (base de mesure du § 1.10 de la feuille de route : 0 double écrit par `construire_table()`). Il est imperceptible sur R1 à R6. Au scénario prospectif, il reste en deçà du coût d'une construction à 10⁶ lignes, soit 9 à 16 s ; ce repère est une déduction de la spécification (A.4), tirée de #71 et non remesurée.
   - La voie V3 (double-double), plus rapide, reste en réserve dans la spécification. Elle n'est pas mesurée et n'est pas décidée.
3. **« Ne règle pas la lecture »**
   - **Le motif reste vrai pour un décimal quelconque.** Le lecteur (point 6.3, et `double_lu()` des références, ADR 0009) lit par `as.numeric`, qui n'est pas correctement arrondi (point 2.6 (iii)). L'option (b) ne change pas le lecteur.
   - **Ce qu'elle règle : l'écriture.** Celle-ci est exacte par construction et mesurée (point (c)). Elle ne dépend plus de la bibliothèque C : c'est l'objet de #104, puisque 36 694 textes sur 551 008 étaient faux au 17ᵉ chiffre sous Windows (contexte, point 1).
   - **Ce qu'elle rend possible.** Pour un texte écrit par `tablexp`, le contrôle `ecrire(as.numeric(t)) == t` décide l'aller-retour texte par texte, sur toute plateforme : 17 chiffres correctement arrondis désignent un seul double (spécification, A.3).
   - Ce contrôle n'est **pas** implanté. Aligner `double_lu()` et `formateur_glibc` sur l'écrivain du moteur est une suite possible de la spécification (A.6). Elle n'est pas décidée et sort de la présente annotation.

**(c) Statut de l'écriture « texte »** (`CLAUDE.md`, « Rigueur » : les statuts ne se confondent pas).

1. **Constat de mesure, qui fait foi.**
   - **Rapport de (3a).** 0 écart à la glibc et 0 écart à Python sur 1 177 468 doubles finis, dont 68 886 égalités exactes. Les 2 213 non-finis à charge utile variée sont identiques. Les 18 artefacts et les 6 `.tsv` de R1 à R6 sont identiques octet pour octet.
   - **Contrôle à deux juges** de `3b42737`, `tests/controles/ecriture_doubles_texte.R`. Il porte sur 2 423 344 doubles construits par leurs bits, sans lecture d'un décimal : T1, T2, T3, un échantillon de 10⁶ doubles, 1,2·10⁶ égalités exactes ou voisines et 2 007 non-finis.
   - *Remesuré* par `architect` le 26/10/2026, même commande que ci-dessus :
     - « Juge glibc (glibc 2.39) : 2423344 ligne(s), 0 écart(s) » ;
     - « Juge Python 3.13.17 : 2423344 ligne(s), 0 écart(s) » ;
     - table des puissances : « 2098 ligne(s), 0 écart(s) aux entiers exacts » ;
     - MD5 de T2 et de T3 égaux aux constantes de la batterie (`984842c3…`, `eb6320f3…`) ;
     - sortie « OK », code 0.
2. **Exactitude par construction : esquisse de preuve.**
   - I1 à I5 n'emploient que des opérations IEEE 754 exactes sur des entiers inférieurs à 2⁵³ (spécification, A.1 et A.3).
   - C'est un statut **distinct** du constat. Il ne deviendra une preuve qu'une fois **rédigée par `docwriter`** dans `docs/latex/` (étape (6), passage unique) et **validée par `actuary`**.
   - **Tant que la preuve n'est pas validée, la mesure fait foi.**
3. **Indépendance de la plateforme.**
   - Elle découle du même argument. Sous Windows, elle reste une *hypothèse* jusqu'à l'étape (5) ; sous macOS, elle n'est pas mesurée (M61).
   - Sous Windows, le contrôle saute le juge glibc. Python reste alors seul juge.
   - L'indépendance du `dtoa` de CPython vis-à-vis de la glibc est une *hypothèse* de la spécification.
4. **Condition du visa d'`actuary` : levée par la CI.** Les MD5 de T2 et de T3 avaient été mesurés sous la glibc 2.39 ; le visa exigeait leur confirmation sous la glibc 2.35 de la CI.
   - *Vérifié* par `architect` sur le journal du job « Tests (R 4.3.3) » de l'exécution 40308275084 (`3b42737`, verte sur les quatre jobs), étape « Écriture %.17g des doubles (juges glibc et Python) » :
     - MD5 de T2 `984842c362108e4bae2a28ee0b3332bc` et de T3 `eb6320f37c34702827a4b66fa6f0b5c4`, égaux aux constantes de la batterie ;
     - « Juge glibc (glibc 2.35) : 2423344 ligne(s), 0 écart(s) » ;
     - « Juge Python 3.10.12 : 2423344 ligne(s), 0 écart(s) » ;
     - table des puissances à 0 écart.
   - Le constat de mesure vaut donc sous deux versions de la glibc et deux de Python.

**(d) Points 3.1 et 3.2, lus avec la présente annotation.**

1. **Point 3.1.**
   - La parenthèse « double par `sprintf("%.17g", x + 0)`, jetons `NA`, `NaN`, `Inf`, `-Inf` tels que R les écrit » se lit désormais ainsi : « double fini de `x + 0` en 17 chiffres significatifs, forme `%.17g` de la norme C, arrondi au plus proche, égalité vers le chiffre pair, calculé par `tablexp` sans la bibliothèque C (`octets_17g()`) ; jetons `NA`, `NaN`, `Inf`, `-Inf` posés par l'écrivain, sur la règle de `doubles_empreinte()` ».
   - Les jetons sont identiques à ceux de R : 0 écart sur les non-finis de (3a) et du contrôle.
   - Le reste du point 3.1 est inchangé.
2. **Point 3.2, écriture.**
   - Avant : « sous glibc, preuve d'aller-retour pour l'écriture (arrondi correct) ».
   - Désormais : « sur toute plateforme, écriture exacte par construction (esquisse I1 à I5, à valider), mesurée sous glibc (point (c)) ».
3. **Point 3.2, relecture par `as.numeric` : inchangée.**
   - Elle **reste un constat de mesure**, appuyé sur l'argument du point 3.2, **non une preuve** :
     - 1 399 465 textes relus exactement (`m2.R`, corps de l'ADR) ;
     - 0 relecture fausse sur 1 177 468 dans le rapport de (3a).
   - Sous Windows, le constat de `ddf77bd` relevait **5 relectures fausses au-delà de l'exposant 266**. Elles portaient sur des textes mal arrondis par l'UCRT.
   - Que des textes corrects les fassent disparaître est une *hypothèse*. Elle sera **mesurée à l'étape (5)** :
     - écriture de l'échantillon sous Windows et MD5 du texte comparé à celui de la CI ;
     - relecture `identical` de l'échantillon par `as.numeric`.
   - Alerte d'`actuary` : l'échantillon de (3a) ne se régénère pas à l'identique sous Windows. Il faut transporter ses octets (`x.bin`) ou suivre la recette « bits seulement » du contrôle.
4. **Libellé.**
   - `CONVENTIONS_TEXTE["doubles"]` (`R/rapport.R:1026`) dit, mot pour mot selon le visa d'`actuary` : « 17 chiffres significatifs (forme %.17g de la norme C), arrondi au plus proche, égalité vers le chiffre pair, calculé par tablexp sans la bibliothèque C ; **relecture au bit près constatée sous glibc, non garantie ailleurs** ».
   - Si l'étape (5) donne 0 erreur de relecture sous Windows sur l'échantillon complet, la spécification (A.6) propose d'écrire « sous glibc et sous Windows ».
   - Ce serait un changement de libellé, donc de résultat, soumis au visa d'`actuary`. Il sort de la présente annotation.

**(e) Point 11 : commande de recalcul de l'empreinte du code donnée aux tiers (#107).**

1. **Constat.**
   - La cinquième annotation du 20/10/2026, (c) et (d), donne la commande `LC_ALL=C md5sum R/*.R | md5sum`. `STATUT_EMPREINTE_CODE` (`R/rapport.R:91`) la reprend, et elle est écrite dans chaque fiche.
   - Sous Windows, le `md5sum` de Rtools ou de MSYS2 lit en mode binaire et écrit `<md5> *R/…`. Le relevé, donc l'empreinte, diffère (#107 ; constat M2 de l'audit de #101, PR #105).
2. **Décision (M151 ; spécification, B.1) : la commande donnée aux tiers devient `LC_ALL=C md5sum -t R/*.R | md5sum`.** Le libellé de `STATUT_EMPREINTE_CODE` est le texte de la spécification B.1, mot pour mot :

   « code : MD5 du relevé des MD5 des fichiers R/*.R, fait à l'installation (recalcul depuis la racine des sources, avec le md5sum de GNU coreutils : LC_ALL=C md5sum -t R/*.R | md5sum) ; identifie le texte source, non le comportement numérique, qui dépend aussi de R, du BLAS et de la libm »

   Visa d'`actuary` au commit (4).
3. **Définition de l'empreinte du code : inchangée** (option (iv), M70). C'est le MD5 du relevé « `<md5>␣␣R/<fichier>` », fichiers triés par octets, LF, calculé à l'installation. Seule la commande donnée aux tiers change.
4. **Portée.**
   - **GNU/Linux** : *vérifié* par la spécification à `abda2d8` (coreutils 9.4). *Remesuré* par `architect` à `3b42737`, coreutils 9.4 :
     - sans `-t` comme avec `-t`, `840b6477efc78532d47fbcf72def762e`, égal à l'empreinte du code de `3b42737` (message du commit) ;
     - avec `-b`, `bccfafbff26a87983ecf69e6c3fbbd1d`.
   - **Windows avec Rtools ou MSYS2** (coreutils 8.32) : `-t` rend la bonne valeur.
     - C'est *rapporté*, non mesuré par la spécification : #101, `adef8e4`. Le test unitaire « empreinte du code (autre outil) » (`tests/unitaires/test_construire_table.R:852`) exécute déjà `md5sum -t`.
     - La mesure est faite à l'étape (5).
   - **macOS** : *non vérifié*. Le `md5sum` de GNU n'y est pas installé par défaut (*hypothèse*). La mention « GNU coreutils » inscrit cette portée dans la fiche elle-même.
5. **`VERSION_FICHE` : pas d'incrément** (point 10 (c) : seule une valeur de chaîne change ; M151, confirmée par la spécification, B.2).
6. **Effet attendu du commit (4)**, non de la présente annotation.
   - `fiche/empreintes/statut_resultat_code` change dans les six `.tsv`, une ligne chacun. Changent aussi la fiche écrite et le rapport figé.
   - L'empreinte du résultat est inchangée : le chemin est dans `CHEMINS_HORS_RESULTAT`, `R/rapport.R:716`.
   - Le témoin « fiche » du rejeu est inchangé : `perimetre_temoin_fiche()`, `R/construire_table.R:386`.
   - Aucune table finale ni aucun verdict : visa d'`actuary`.
   - **Une régénération**, la seule de la branche, sur la CI, par la session principale.
   - À compter du commit (4), la cinquième annotation du 20/10/2026, (c) et (d), se lit avec la commande à `-t`.

**Effet sur les résultats : aucun** par la présente annotation.
- **`3b42737`** (tableau avant / après dans son message ; visa d'`actuary`) :
  - le libellé « doubles » des plans, fiches et rapports figés de R1 à R6 change (18 lignes) ;
  - le jeton de l'empreinte du code change ;
  - six `.tsv`, empreinte du résultat et doubles écrits sont inchangés.
- **Commit (4)** : point (e) 6.

**Ce que l'annotation ne règle pas.**
- La rédaction et la validation de la preuve I1 à I5, à l'étape (6).
- Les mesures sous Windows, à l'étape (5), et sous macOS (M61, #49).
- L'alignement de `double_lu()` et de `formateur_glibc` sur l'écrivain du moteur (spécification, A.6).
- Le libellé « sous glibc et sous Windows ».
- La voie V3.

Issues : #104, #107 ; #35 (constat de l'UCRT, contexte, point 1) ; #49 (Windows, macOS) ; #101 (`md5sum -t` sous Windows). Décisions M148, M151, M161. ADR 0012 (point 2.3, annotation du 26/10/2026). Branche `claude/ecriture-portable`, PR #116.

## Annotation du 26 octobre 2026 (seconde) — annotation du matin, (c) 2, (d) 2 et (e) 4 : preuve I1 à I5 validée sous l'hypothèse H (#104) ; portée Windows de `md5sum -t` mesurée (#107)

Rédigée par `architect` à l'étape (6) de la branche `claude/ecriture-portable` (PR #116), à `73e31cb`. Le texte ci-dessus, annotations comprises, n'est pas réécrit : la présente note dit seulement comment lire trois points de l'annotation du matin.

**(a) Points (c) 2 et (d) 2 : la preuve n'est plus une « esquisse à valider ».**
- `actuary-approfondi` a validé la preuve I1 à I5, rédigée par `docwriter` dans `docs/latex/`, **sous l'hypothèse H** : les opérations +, −, ×, / de R sont celles de la norme IEC 60559, correctement arrondies. H dépasse l'aide de `double`, qui n'exige que des *valeurs* IEC 60559. La documentation porte ce texte depuis `4dc15fa`.
- Statut : **résultat exact sous H** pour les dix-sept chiffres et l'exposant. La mise en forme (`positions_17g()` : notation, zéros de fin, signe) reste un **constat de mesure**. Sous Windows, H et l'identité des octets restent une *hypothèse* jusqu'à l'étape (5) (M153) ; sous macOS, rien n'est mesuré (M61, #49).
- Le point (c) 2 (« tant que la preuve n'est pas validée, la mesure fait foi ») se lit donc ainsi : sous glibc, preuve sous H et constat de mesure concordent ; ailleurs, le statut est celui du point précédent. Le point (d) 2 se lit : « sur toute plateforme qui satisfait H, écriture exacte par construction (preuve I1 à I5, validée par `actuary`), mesurée sous glibc ». La première puce de « Ce que l'annotation ne règle pas » est réglée.

**(b) Point (e) 4 : la portée Windows de `md5sum -t` est un constat de mesure, non un rapport.**
- Constat de mesure **sur le poste du mainteneur**, à une version antérieure du code : Rtools 4.3, coreutils 8.32, relevé du 25/10/2026 à `1c48475` (#49, https://github.com/Gerard-Garey/outil_tables/issues/49#issuecomment-6396525123). Sans `-t`, `6fb4e0c8…` ; avec `-t`, `660565ff…`, égal à `EMPREINTE_CODE`. La documentation porte ce texte depuis `28dfc64`.
- Ce n'est pas une mesure à l'état final de la branche : la remesure reste prévue à l'étape (5).

**Effet sur les résultats : aucun.** Aucun code n'est modifié par la présente note.

Issues : #104, #107 ; #49. Décisions M153, M61. Branche `claude/ecriture-portable`, PR #116.

## Annotation du 27 octobre 2026 — suites de l'étape (5) de la PR #116 : point 3.2, annotations du 26/10/2026 ; nouveau libellé « doubles » (#120) ; point 11.4 : retrouver le commit d'une fiche par son empreinte du code (#89, M126)

Rédigée par `architect-approfondi` à l'étape (5) de la branche `claude/rapport-suites` (B11, PR #125), à `7dc544b`, selon le plan accepté (M164 ; `docs/feuille-de-route.md`, § 1.11) et les décisions M126, M162, M166 et M167. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Numéros de ligne du présent ADR et du code relevés à `7dc544b` ; le nom de l'objet fait foi (M77, (b)).

Sources :
- compte rendu de l'étape (5) de la PR #116, session locale du mainteneur sous Windows, tête `aa1cf0b` (https://github.com/Gerard-Garey/outil_tables/pull/116#issuecomment-6416825735). Ses mesures sont **rapportées** : `architect` n'a pas d'hôte Windows et ne les a pas refaites ;
- texte et statut du libellé « doubles » fixés par `actuary-approfondi` à l'étape (0') (https://github.com/Gerard-Garey/outil_tables/issues/120#issuecomment-6420201197), intégrés par `7dc544b` avec son visa ;
- handoff du 26/10/2026, point 4 (https://github.com/Gerard-Garey/outil_tables/pull/125#issuecomment-6421874521) ;
- issue #89 et décision M126.

Les mesures d'`architect` sont faites sous R 4.3.3, sur un hôte cloud Linux (glibc), hors plateforme de référence, avec `tablexp` installé depuis l'arbre de `7dc544b` dans une bibliothèque temporaire hors dépôt. Elles sont marquées *vérifié*.

**(a) Point 3.2 et annotation du 26/10/2026, (d) 3 : relecture sous Windows mesurée, sur un autre échantillon que celui annoncé.**

1. **Protocole annoncé** ((d) 3, l. 737-740) :
   - écrire sous Windows l'échantillon de (3a), transporté par ses octets (`x.bin`) ou reconstruit par la recette « bits seulement » ;
   - comparer le MD5 de son texte à celui de la CI ;
   - relire l'échantillon par `as.numeric`.
2. **Mesures faites** (rapportées ; R 4.3.3 ucrt ; `aa1cf0b`) :
   - **Relecture.** 10⁶ motifs de 64 bits tirés au hasard (Mersenne-Twister, graine 20261026) donnent 999 493 doubles finis. Écrits par `ecrire_valeurs(x, "texte", …)` puis relus, aucun ne trahit `identical(as.numeric(texte), x + 0)` : 0 relecture fausse. Sur les mêmes doubles, `sprintf("%.17g")` de l'UCRT donne 122 738 textes différents et 18 relectures fausses.
   - **Écriture.** Le contrôle à deux juges `tests/controles/ecriture_doubles_texte.R` porte sur 2 423 344 doubles construits par leurs bits. Les MD5 du texte de T2 et de T3 sont égaux aux constantes de la batterie, celles de la CI. Le juge Python 3.14.7 trouve 0 écart ; le juge glibc est sauté sous Windows.
3. **Écart de protocole.**
   - L'échantillon relu n'est pas celui de (3a), et aucun MD5 de son texte n'a été comparé à la CI. Les MD5 comparés sont ceux de T2 et de T3, construits par leurs bits.
   - L'hypothèse de (d) 3 (« des textes corrects font disparaître les relectures fausses ») est donc appuyée par un constat **sur un autre échantillon** : 18 fautes avec l'UCRT, 0 avec `tablexp`. Ce n'est pas le protocole annoncé.
   - Cet échantillon est uniforme sur les motifs de 64 bits. Il est donc dominé par des exposants hors des grandeurs d'un plan ou d'une fiche (lecture d'`actuary`, (0') de #120).
4. **Statut : la relecture reste un constat de mesure, garanti nulle part.**
   - `as.numeric` relit par le code C propre à R, qui rend « one of the nearest representable numbers » (`?NumericConstants`, R 4.3.3). Ce n'est pas un arrondi correct garanti.
   - Le constat porte désormais sur deux plateformes :
     - sous glibc : 1 399 465 textes (`m2.R`, corps) et 1 177 468 textes ((3a)) ;
     - sous Windows, R 4.3.3 ucrt : 999 493 doubles (point 2).
   - Avec 0 faute sur 999 493 doubles, `actuary` borne le taux de faute à 3,0·10⁻⁶ par double (95 %, Clopper-Pearson unilatérale). Cette borne ne vaut que pour cette loi d'échantillonnage.
   - Ailleurs (macOS, autres versions ou compilations de R), la relecture n'est pas mesurée (M61, #49).
5. **Corps du point 3.2 (l. 75).** Le constat de `ddf77bd` y reste : 36 694 textes faux sur 551 008 et 5 relectures fausses au-delà de l'exposant 266. Il décrit les textes de l'UCRT, donc l'ancien écrivain. Pour l'écrivain de `tablexp` (`3b42737`), il se lit avec le point 2 ci-dessus.

**(b) Annotation du 26/10/2026, (c) 3, et seconde annotation du 26/10/2026, (a) : écriture sous Windows.**
- Les deux passages disaient : « Sous Windows, elle reste une hypothèse jusqu'à l'étape (5) » et « H et l'identité des octets restent une hypothèse jusqu'à l'étape (5) ».
- Ils se lisent désormais ainsi :
  - l'identité des octets écrits sous Windows et sous glibc est un **constat de mesure** sous R 4.3.3 ucrt (point (a) 2, rapporté) ;
  - H reste une *hypothèse*, que ce constat ne contredit pas ;
  - sous macOS, rien n'est mesuré.

**(c) Annotation du 26/10/2026, (e) 4, et seconde annotation du 26/10/2026, (b) : `md5sum -t` remesuré à l'état final de B10.**
- Mesure rapportée, à `aa1cf0b`, sous Git Bash (GNU coreutils 8.32) :
  - `LC_ALL=C md5sum -t R/*.R | md5sum` rend `369798534cf73b02f9aa20f1bc72e2ba`, égal à `tablexp:::EMPREINTE_CODE` ;
  - sans `-t`, la commande rend `c70c41d274b785d0e1ec4158a87896de`.
- *Vérifié* par `architect` :
  - `git diff --stat aa1cf0b 8bd29dd -- R/` est vide ;
  - l'empreinte des `R/*.R` de `8bd29dd`, recalculée sur les blobs (méthode du point (e) 3), vaut `369798534…`.
- La remesure « prévue à l'étape (5) » est faite : la portée Windows de `-t` est un constat de mesure à l'état final de B10.

**(d) Annotation du 26/10/2026, (d) 4 (l. 741-744) : nouveau libellé « doubles ».**
1. **Texte.** Depuis `7dc544b` (#120 ; M162, M167 ; visa d'`actuary`), `CONVENTIONS_TEXTE["doubles"]` (`R/rapport.R:1039-1043`) vaut, mot pour mot :

   « le double relu fait foi ; 17 chiffres significatifs (forme %.17g de la norme C), arrondi au plus proche, égalité vers le chiffre pair, calculé par tablexp sans la bibliothèque C ; relecture au bit près constatée sous glibc et sous Windows (R 4.3.3 ucrt), non garantie ailleurs ; à l'import, toute écriture décimale est admise (0.95 comme 0.94999999999999996) ; refusés : décimal non fini, décimal non nul relu 0 ; jetons NA, NaN, Inf, -Inf »

   *Vérifié* : la valeur installée a les mêmes octets que ce texte, sous `LC_ALL=C.utf8` comme sous `LC_ALL=C`.
2. **Ce qui change.** La clause citée par (d) 4, « relecture au bit près constatée sous glibc, non garantie ailleurs », n'existe plus. Elle devient « relecture au bit près constatée sous glibc et sous Windows (R 4.3.3 ucrt), non garantie ailleurs ».
3. **Lecture de la clause** (`actuary`, (0') de #120) :
   - « (R 4.3.3 ucrt) » désigne la compilation mesurée ; aucune autre compilation de R pour Windows n'est mesurée ;
   - « constatée » porte le statut ;
   - « non garantie ailleurs » ne veut pas dire que la relecture est garantie sous glibc ou sous Windows : elle n'est garantie nulle part (point (a) 4).
4. **Condition de (d) 4.** Elle demandait « 0 erreur de relecture sous Windows sur l'échantillon complet ». Elle est remplie sur l'échantillon du point (a) 2, non sur celui de (3a) (point (a) 3). Le mainteneur a retenu le changement sur ce constat (M162, M167).
5. **Effet de `7dc544b`** (tableau avant / après de son message) :
   - 18 lignes portent le libellé : ligne 3 des plans et des fiches, ligne 39 des rapports figés, pour R1 à R6 ;
   - l'empreinte du code change aussi (M70) ;
   - aucun `.tsv` ne change, ni l'empreinte du résultat, ni `version_fiche` ; aucune régénération.
   - *Vérifié* sur R1 : la ligne 39 du rapport figé et la ligne 3 de la fiche portent le nouveau libellé ; `git diff --stat 8bd29dd 7dc544b -- tests/reference/` est vide.
6. **« Ce que l'annotation ne règle pas »** (annotation du 26/10/2026, l. 781-786) :
   - la quatrième puce (libellé « sous glibc et sous Windows ») est réglée ;
   - la deuxième puce (mesures sous Windows et sous macOS) est réglée pour Windows seulement ; macOS reste ouvert (M61, #49).

**(e) Point 11.4 : retrouver le commit d'une fiche par son empreinte du code (#89 ; M126, M166).**

1. **Décision** (M126, 25/10/2026 ; M166, 26/10/2026).
   - Le passage de la fiche au code se fait en **recalculant l'empreinte du code dans l'historique git**. Il n'y a ni registre empreinte → commit tenu par la CI, ni incrément de `Version` à chaque fusion qui touche `R/`. Ce sont les deux voies de #89 ; le recalcul les remplace.
   - `Version` de `DESCRIPTION` ne s'incrémente qu'**aux jalons de livraison** (M126). Elle ne s'incrémente pas dans B11 (M166). `fiche$versions$tablexp` reste donc `0.0.0.9000`. Le motif `version_fiche_non_admise` cite `fiche$empreintes$code` (ADR 0012, point 3.5) : c'est cette valeur que le tiers donne au script.
   - Le moteur ne change pas. L'empreinte du code garde la définition de l'option (iv) (M70) ; `STATUT_EMPREINTE_CODE` et la commande à `-t` (M151) sont inchangés.
2. **Chemin du script : `tests/controles/commits_empreinte_code.R`.** C'est le chemin annoncé par la fiche de la branche (§ 1.11, « au chemin fixé en (5) »).
   - **Hors de `R/`.** Le moteur ne dépend pas de git (ADR 0008, point 11), et le package installé n'a pas d'historique.
   - **Sous `tests/controles/`.** Ce dossier réunit les contrôles mécaniques en R de base, lancés par `Rscript` depuis la racine (principe 7 des workflows). Il accueille déjà un script hors CI, `ecriture_doubles.R`. Le domaine de commit est `tests:`, celui que fixe le § 1.11.
   - **En R de base, non en shell.** Le test de batterie doit tourner dans le conteneur de la CI, qui a R et pas git. Le script doit aussi tourner sous Windows sans Git Bash ; git n'y est appelé, par `system2()`, que dans les modes qui lisent l'historique.
   - **Options écartées** :
     - `.claude/outils/` : outillage des agents, domaine `claude:`, non destiné aux tiers ;
     - `inst/` : le script serait installé avec le package, qui n'a pas d'historique ;
     - `tests/reference/` : le script sert toute fiche, pas seulement les références ;
     - un script shell : non portable sous Windows sans Git Bash, et non exécutable par la batterie dans le conteneur.
3. **Contrat du script.** Les noms d'options sont indicatifs et fixés par `coder`.
   - **Formule.** C'est celle de `STATUT_EMPREINTE_CODE` et d'`empreinte_sources()` (`R/rapport.R:769`) :
     - fichiers de premier niveau de `R/` dont le nom finit par `.R`, triés par octets ;
     - MD5 de chaque fichier ;
     - relevé « `<md5>␣␣R/<fichier>` », une ligne par fichier, LF ;
     - MD5 du relevé.
   - **Même garde qu'`empreinte_sources()`.** Un commit sans `DESCRIPTION` de `Package: tablexp`, ou sans `R/rapport.R`, n'a pas d'empreinte.
   - **Indépendance.** Le script ne charge pas `tablexp`. Il doit fonctionner sur tout commit, et son recalcul indépendant recoupe `empreinte_sources()`.
   - **Mode « historique »**, argument : une empreinte de 32 caractères hexadécimaux minuscules, refusée sinon.
     - Le script parcourt les commits de toutes les références locales (`git rev-list --all`).
     - Pour chaque commit, il calcule l'empreinte sur les **blobs** (`git cat-file`), non sur un arbre extrait : le résultat ne dépend pas de l'arbre de travail.
     - Il rend la liste des commits de cette empreinte, du plus ancien au plus récent : SHA complet, date, sujet.
   - **Une empreinte désigne une classe de commits.** Tout commit qui ne touche pas `R/*.R` garde l'empreinte de son parent. *Vérifié* sur le clone de cette consultation :
     - 392 commits accessibles portent 73 empreintes distinctes ;
     - 19 commits ont `369798534cf73b02f9aa20f1bc72e2ba`, de `1e7565e` à `4f22b86`, fusions comprises.

     Tous les commits d'une classe portent le même texte `R/*.R`.
   - **Mode « arbre »**, sans git : empreinte des `R/*.R` de la racine courante, même formule. Le test de batterie l'appelle et exige l'égalité à `EMPREINTE_CODE` installée (critère 2 de #89 au § 1.11). Ce recalcul indépendant s'ajoute au test d'égalité de la batterie (cinquième annotation du 20/10/2026, (c) 4).
   - **Mode « références »**, hors batteries et hors CI. Pour chaque `tests/reference/*.tsv`, le script lit les lignes d'en-tête `# fiche$empreintes/code` et `# commit`, puis vérifie que ce commit figure dans la classe de cette empreinte (critère 3).
   - **Sorties distinctes, rien n'est deviné.**
     - Commits trouvés : la liste, code 0. Sur un clone superficiel, la liste est valable mais peut être incomplète, et le script le dit.
     - Aucun commit, historique complet : « aucun commit des références locales n'a cette empreinte ». Le code était non commité, ou sa branche est absente du clone.
     - Aucun commit, clone superficiel : **non déterminable**, sortie en échec distincte. Une absence n'est jamais concluante sur un historique tronqué.
     - git absent, ou racine hors d'un dépôt : refus nommé.
4. **Limite du checkout superficiel.**
   - *Vérifié* : le clone de la présente session est superficiel. `git rev-parse --is-shallow-repository` rend `true`, avec 6 bornes dans `.git/shallow` ; `1e7565e` y reste accessible.
   - **Sur la CI**, le job « Tests (R 4.3.3) » tourne dans un conteneur sans git. `.git` y est absent, l'arbre étant téléchargé par l'API REST (ADR 0008, point 11). Seul le mode « arbre » y a un sens.
   - Les autres jobs ont git, mais `actions/checkout` n'y reçoit pas de `fetch-depth` (*vérifié* : aucune occurrence dans `.github/workflows/ci.yml`). Leur profondeur par défaut est 1 (*hypothèse* : documentation d'`actions/checkout`, non relue dans cette consultation).
   - Rendre l'historique à la CI demanderait de modifier `ci.yml`, ce que M166 exclut : la clé du cache TeX en dépend. Le contrôle de l'historique se lance donc à la main, sur un clone complet (`git fetch --unshallow` au besoin). Le point 11 de l'ADR 0008 (« un contrôle qui lit l'historique reste dans “Contrôles du dépôt”, sur l'hôte ») n'est pas contredit : il dit où placer un tel contrôle s'il entre à la CI, ce qui n'est pas le cas ici.
   - **Ce qui garde un commit accessible.** La règle « commit de fusion, jamais squash ni rebase » (`CLAUDE.md`, « Git et GitHub ») laisse les commits d'une branche fusionnée accessibles depuis `main`. Un commit perdu (branche non fusionnée et supprimée, réécriture d'historique) rend sa fiche introuvable. Le script le dit, il ne le répare pas.
5. **Équivalence entre blob et fichier extrait.**
   - `.gitattributes` impose `* text=auto eol=lf` depuis le premier commit (`54af049`), et l'historique ne contient aucune ligne avec CR dans les `R/*.R` (*vérifié* : 0 ligne sur les 63 commits accessibles qui touchent `R/`).
   - Le MD5 d'un blob est donc celui du fichier que `R CMD INSTALL` lit depuis un arbre extrait sous cette règle.
   - Un arbre extrait autrement (fins de ligne converties en CRLF par un réglage local) donnerait une autre empreinte ; c'est la limite déjà connue de la commande des tiers (annotation du 26/10/2026, (e)).
6. **Ce que l'empreinte du code ne couvre pas.**
   - Elle couvre `R/*.R` seulement (point 11.4 ; cinquième annotation du 20/10/2026, (c) 5). Deux commits d'une même classe peuvent donc différer par `DESCRIPTION`, `NAMESPACE` ou `inst/`.
   - Que ces écarts ne changent aucun résultat est une *hypothèse*, non mesurée. Le script et sa documentation le disent : la classe identifie le code R, non le package entier. Le relecteur lit ces écarts par `git diff` entre deux commits de la classe.
7. **Mesure préalable.** La formule du point 3 est *vérifiée* par un prototype en shell hors dépôt (fonction de session, aucun fichier écrit dans le dépôt).
   - L'empreinte des blobs `R/*.R` de `1e7565e` et de `8bd29dd` vaut `369798534cf73b02f9aa20f1bc72e2ba`. C'est la valeur de `# fiche$empreintes/code` des six `.tsv`, dont l'en-tête `# commit` est `1e7565e…`.
   - L'empreinte des blobs de `7dc544b` vaut `fadee742f19f4aa45b8b4c6ba101266a`. C'est `tablexp:::EMPREINTE_CODE` installé et la sortie de `LC_ALL=C md5sum -t R/*.R | md5sum`.
   - Le parcours des 392 commits a pris 11 s, un processus par blob. C'est un ordre de grandeur, non un seuil.
8. **Tests.**
   - En batterie : le mode « arbre » est égal à `EMPREINTE_CODE`. Le refus d'une empreinte mal formée n'appelle pas git.
   - Hors batteries : le mode « références » retrouve le commit d'en-tête des six `.tsv`.
   - `.github/workflows/ci.yml` est inchangé (M166).
9. **Documentation**, à l'étape (7), par `docwriter`, à partir de la surface d'impact listée par `coder` :
   - la ligne « Hors CI » de `README.md` ;
   - la section du rejeu dans `docs/latex/`, qui dit comment passer de `fiche$empreintes$code` aux commits, avec les limites des points 4 à 6.

   L'entrée « Empreinte » de `CONTEXT.md` sera complétée par `architect` après le commit de #89.

**Effet sur les résultats : aucun**, ni par la présente annotation, ni par #89. Le script est hors du package. Aucune constante du moteur, aucune version du point 10 et aucune grandeur de référence ne change. Si `coder` touche `R/`, le jeton de l'empreinte du code change ; le § 1.11 ne le prévoit pas.

Issues : #89, #120 ; #104, #107 ; #49 (macOS). Décisions M61, M126, M162, M164, M166, M167. ADR 0008 (point 11) ; ADR 0012 (point 3.5 ; annotation du 27/10/2026). Branche `claude/rapport-suites`, PR #125.

## Annotation du 5 novembre 2026 — point 11 : empreinte d'une table de référence lue par le moteur (contenu numérique canonique, première ligne `tablexp table 1`, métadonnées en clair, même empreinte au fichier de provenance) ; points 1.1, 10 et 12 (#73)

Rédigée par `architect` sur la branche documentaire `claude/sources-v1` (`[D1]`, vague 1, ADR 0013 ; décision M194), qui a ce fichier dans sa partition (`docs/feuille-de-route.md`, § 1 et § 1.13, lus sur `claude/dette-regles` à `4fd0e51`). Sources :
- l'avis d'`actuary` du 05/11/2026, rendu en amont (#73 : « `actuary` en amont ») ;
- les décisions du mainteneur du 05/11/2026 sur les questions Q1, Q4 et Q5 de cet avis, rapportées par la session principale. Leurs numéros M sont **à consigner par la porteuse** B12 (ADR 0013, point 2) ; la présente annotation les cite comme « décision du mainteneur du 05/11/2026 (Q1, Q4 ou Q5) ».

Le texte ci-dessus, annotations comprises, n'est pas réécrit. Numéros de ligne relevés à `fe9fb57` (`claude/sources-v1`), dont `R/` est identique à `main` à `e007ebb` et à `aa72b7d` (*vérifié* : `git diff --stat e007ebb aa72b7d` ne touche que `.claude/outils/bilan_journal.sh`, `git diff --stat e007ebb fe9fb57` que deux fichiers de `docs/`). B12 modifie `R/donnees.R`, `R/rapport.R` et `R/construire_table.R` : les numéros changeront à sa fusion ; le nom de l'objet fait foi (M77, (b)). Mesures d'`architect` sous R 4.3.3, hôte cloud Linux (glibc), hors plateforme de référence, `tablexp` installé depuis l'arbre de `fe9fb57` dans une bibliothèque temporaire hors dépôt ; elles sont marquées *vérifié*.

**(a) Constat : ce que la fiche ne couvre pas.**
- Aucune étape de `construire_table()` ne lit aujourd'hui une table de référence : `ETAPES` (`R/construire_table.R:41-48`) compte `donnees`, `exposition` et `brut`. `inst/` est absent (*vérifié* : `ls inst`, « No such file or directory »). Seul le simulateur, hors des étapes, lit des tables, synthétiques (M120).
- La représentation commune existe : `table_reference()` (`R/donnees.R:795-900`). *Vérifié* sur une table reçue avec les colonnes `annee`, `age`, `sexe` (facteur) et `qx`, puis avec `age` en double à valeurs entières :
  - l'objet rendu a les colonnes `age`, `sexe`, `qx`, puis `annee` en dernier, quel que soit l'ordre reçu ;
  - les types sont normalisés : `age` et `annee` en integer, `sexe` en character, `qx` en double ;
  - les lignes gardent l'ordre reçu : la fonction refuse un âge non croissant au sein d'un groupe (`table_ages_non_croissants`), elle ne trie pas ;
  - les métadonnées sont des attributs : `nom`, `statut`, `source`, `forme_origine`, `parametres`.
- Quand une étape lira une table, ni l'empreinte des données (colonnes de rôle de l'entrée, ADR 0007, point 9.3) ni l'empreinte du code (`R/*.R` seuls, M70) ne la couvriront (#73). La présente annotation fixe la définition de l'empreinte qui la couvrira. Elle ne crée aucune empreinte dans le code.

**(b) Objet empreinté : le contenu numérique canonique de la table reçue par le moteur** (décision du mainteneur du 05/11/2026, Q1, option (a), sur l'avis d'`actuary`).
1. **Objet.** L'objet `table_reference` tel que le moteur le reçoit, **après** la normalisation des types par `table_reference()` et **avant** toute transformation que le plan déclare : décalage d'âge, fermeture, positionnement. Ces transformations sont des paramètres du plan ; elles sont identifiées par `fiche$plan`.
2. **Colonnes** : `age`, `sexe`, `annee` si elle est présente, `qx`, **dans cet ordre**, fixé par la définition. L'ordre des colonnes de l'objet (`age`, `sexe`, `qx`, `annee`) n'est pas repris : l'empreinte ne doit pas changer si la construction de l'objet change l'ordre de ses colonnes. C'est une décision de forme d'`architect` ; l'ordre est celui de l'avis d'`actuary` (axes, puis valeur).
3. **Lignes** : dans l'ordre de l'objet, c'est-à-dire l'ordre reçu, comme pour les données (ADR 0007, point 9.3). Ni l'avis d'`actuary` ni la décision Q1 ne traitent ce point : c'est une **proposition** d'`architect`, à confirmer par `actuary` dans la spécification de la branche qui lira la première table. L'autre option est un tri canonique (sexe, année, âge). Elle donnerait la même empreinte à deux tables de même contenu rangées autrement, mais elle demande un ordre déclaré des modalités de `sexe`.
4. **Écriture.**
   - Première ligne propre : **`tablexp table 1`**, en ASCII sur le modèle de `tablexp resultat 1` (cinquième annotation du 20/10/2026, (a)). C'est une **sixième version** au tableau du point 10 (point (g) ci-dessous).
   - Puis le corps, selon la grammaire de ligne du point 6.1 et de la troisième annotation du 19/10/2026, sans ligne d'en-tête `#`. Les valeurs sont en forme « empreinte » (point 2 et seconde annotation du 19/10/2026).
   - L'objet écrit est un `data.frame` **nu** : ni la classe `table_reference`, ni les attributs de métadonnées. *Vérifié* : `texte_objet()` (`R/rapport.R:1079`) refuse l'objet `table_reference` tel quel (« data.frame de classe table_reference/data.frame ou d'attribut(s) names, class, row.names, nom, statut, source, forme_origine, parametres ») ; il accepte le `data.frame` nu et rend un texte de première ligne `tablexp table 1` dont les `qx` s'écrivent en seize hexadécimaux.
   - Aucun écrivain nouveau. La table est un **sixième consommateur** de l'écrivain unique `ecrire_valeurs()` (`R/rapport.R:535` ; point 3.1 ; annotation du 24/10/2026, (c)).
   - La forme exacte de l'aplatissement (racine, chemins) est fixée par `coder` et validée par `actuary`, sous ces règles.
5. **Algorithme** : MD5 (`ALGORITHME_EMPREINTE`, `R/rapport.R:80`), par `md5_octets()` (`R/rapport.R:705`).
6. **Sensibilité au dernier bit** (mesure d'`actuary`, refaite par `architect`, *vérifié*). Table de Gompertz-Makeham synthétique sur les âges 20 à 110 (A = 5e-4, B = 3e-5, c = 1,1). On augmente d'un ulp le `qx` de l'âge 60, par ses bits : 0.01003324546365314 devient 0.010033245463653142, soit un écart de 1,73e-18. L'empreinte des `qx` écrits par `ecrire_valeurs(…, "empreinte", "qx")` passe de `c97fca053f9f0b2ff7fe31e3d170899e` à `c73f12b26cafd916b757bd8267fb1ce7`.

**(c) Métadonnées : en clair dans la fiche, hors de l'empreinte de la table** (décision du mainteneur du 05/11/2026, Q1 et Q4).
- La fiche consigne pour chaque table lue : `nom`, `statut`, `forme_origine`, `source`, `parametres`, la première ligne de la représentation (`tablexp table 1`) et l'empreinte.
- Ces champs sont dans le périmètre de l'**empreinte du résultat** (point 11.1 : `fiche` n'est exclue que par `fiche/versions`, `fiche/plateforme` et trois champs de `fiche/empreintes`, `CHEMINS_HORS_RESULTAT`, `R/rapport.R:729`). L'empreinte du résultat identifie donc aussi la table et ses métadonnées.
- Le nom et l'emplacement du champ dans la fiche ne sont **pas fixés** ici : ils dépendent du mode d'entrée de la table (point (h) 1).
- **`source` pour une table embarquée** (Q4) : la fiche porte le **chemin du fichier de provenance**. L'identité de la source (fac-similé du JO, empreinte du PDF) est consignée **dans le fichier de provenance seulement**.
  - Décision de forme d'`architect` : ce chemin est relatif à la racine des sources du package (forme `inst/extdata/<fichier>`), jamais absolu. Un chemin absolu, comme celui que rend `system.file()`, dépend de la machine et de la bibliothèque d'installation. Il changerait la fiche, et donc l'empreinte du résultat, d'une installation à l'autre.
  - Lecture d'`architect`, à confirmer par le mainteneur : Q4 vise les tables embarquées, seules à avoir un fichier de provenance (ADR 0006, point 2). Pour une table importée ou synthétique, `source` reste la chaîne déclarée à `table_reference()`.
  - `regulatory` est consulté sur ce que le rapport figé cite de la source **avant le premier commit `donnees:`** d'une table lue par le moteur (décision Q4).

**(d) Une même règle pour les trois statuts ; la même empreinte au fichier de provenance** (décision du mainteneur du 05/11/2026, Q1).
- La définition des points (b) et (c) vaut pour les statuts `embarquee`, `importee` et `synthetique` (`STATUTS_TABLE`, `R/donnees.R:781`).
- **Fichier de provenance** (ADR 0006, point 2) : l'« empreinte de la table transcrite » qu'il consigne **est** l'empreinte canonique du point (b), calculée par le package. Un script de contrôle mécanique, exécuté par la CI (principe 7 des workflows), recalcule l'empreinte de chaque table embarquée et vérifie l'égalité.
  - Emplacement proposé : `tests/controles/`, comme les autres contrôles mécaniques en R de base.
  - Mode d'appel (test d'une batterie existante ou étape de la CI) : fixé au plan de la branche qui embarquera la première table. La liste des batteries de `CLAUDE.md` ne change pas sans ADR.
- **Ce qui n'entre pas dans l'empreinte de la table** : ni les octets du fichier embarqué, ni le fichier de provenance. Trois motifs :
  1. les octets dépendent du format de stockage (séparateur, écriture des nombres, fins de ligne), que l'ADR 0006 laisse au plan de la première branche (« Conséquences ») ; deux fichiers de même contenu ont la même empreinte ;
  2. le fichier de provenance change sans que la table change (date de consultation, contre-vérification) ;
  3. le moteur calcule sur le contenu, et c'est le contenu que la fiche doit identifier.
- **Empreinte du code inchangée** : elle reste le MD5 du relevé des `R/*.R` (option (iv), M70), sans extension à `inst/extdata/`. L'étendre mêlerait l'identité du code et celle des données. La classe de commits de #89 changerait aussi de sens (annotation du 27/10/2026, (e) 6).
- **Table des décalages d'âge** (TH/TF 00-02, ADR 0006, point 1) : elle a **sa propre empreinte**, selon les mêmes règles (contenu canonique après normalisation, écrivain unique, métadonnées en clair). Ses colonnes et sa première ligne seront fixées avec sa représentation interne, que l'ADR 0006 laisse ouverte (« Conséquences », contrat partagé). Elle n'est pas un objet `table_reference`.

**(e) Statut de portabilité : ligne nouvelle au tableau du point 1.1.**

| Empreinte | (P2) objet | (P1) écriture | Statut |
|---|---|---|---|
| table, `qx` saisis (`forme_origine = "qx"`) | valeurs transcrites : portables | forme « empreinte », exacte par construction (point 2) | **toute plateforme**, même statut que `donnees` (exact sous glibc ; hypothèse non mesurée sous Windows et macOS, M61, #49) |
| table, `forme_origine = "lx"` | `qx` calculés à partir des `l_x` | idem | toute plateforme si le calcul n'emploie que les opérations de base de la norme IEC 60559 (addition, soustraction, multiplication, division, correctement arrondies), sans fonction de la `libm` ; *hypothèse* non mesurée hors Linux (#49). Aucun code de conversion n'existe aujourd'hui (*vérifié* : aucune occurrence de `"lx"` dans `R/` hors de `FORMES_ORIGINE`) |
| table synthétique | `qx` calculés par le package | idem | voir ci-dessous |

**Constat qui dépasse l'avis d'`actuary`** (*vérifié* par lecture). `table_gompertz_makeham()` calcule `qx <- 1 - exp(-A - B * c^ages * (c - 1) / log(c))` (`R/simulation.R:170`) : `exp`, `log` et la puissance viennent de la `libm`. Or la `libm` peut différer au dernier bit d'une plateforme à l'autre (ADR 0008, « Conséquences », réserve sur la `libm` ; seconde annotation du 19/10/2026 : un ulp sur R4 et R5 par `-expm1`). L'empreinte d'une table de Gompertz-Makeham serait alors, au mieux, « même machine seulement ». C'est une *hypothèse* fondée sur cette réserve, non mesurée sur cette fonction. `table_constante()` (`R/simulation.R:183`) ne fait aucune opération sur `q` : son empreinte est portable.

Conséquence avec le refus du point (f) : le rejeu, sur une autre plateforme, d'une construction qui lit une table de Gompertz-Makeham pourrait être refusé alors que les paramètres sont les mêmes. **Sans effet aujourd'hui**, puisque aucune étape de `construire_table()` ne lit une table synthétique (point (a)). La question n'est pas tranchée ici (point (h) 6).

**(f) Écart d'empreinte de table au rejeu : refus nommé** (décision du mainteneur du 05/11/2026, Q5).
- **Contrôle nouveau** de `rejouer_fiche()` (`R/construire_table.R:402`), placé **juste après** le contrôle 7 (empreinte des données, `R/construire_table.R:525-536`) et **avant** l'appel de `construire_table()` (contrôle 8). Pour chaque table, l'empreinte est recalculée sur la table que reçoit le rejeu et comparée à celle de la fiche.
- **Motif** : `empreinte_table_discordante` (nom indicatif, fixé par `coder`), module `construire_table`, comme les autres motifs propres au rejeu (ADR 0012, point 3.8). Le message cite l'empreinte lue dans la fiche, l'empreinte calculée, le `nom` et le `statut` de la table. Il suit la règle de rédaction des refus de l'ADR 0007, point 6.4 (annotation du 5 novembre 2026, portée par B12).
- **Origine de la table au rejeu** (avis d'`actuary`) :
  - une table **importée** est reçue de l'appelant, comme les données ;
  - une table **embarquée** est relue **par son nom** dans le package installé ; si elle est absente, refus nommé (proposition : `table_embarquee_absente`).
- **Pourquoi un refus, alors que l'écart d'empreinte du code n'est qu'un témoin** (ADR 0012, point 3.6 et « Options écartées », l. 160) :
  - la table est une **entrée** de la construction, au même titre que les données (contrôle 7) ; une autre table, c'est une autre construction ;
  - rejouer une fiche avec un code corrigé est une analyse de sensibilité légitime, et le résultat reste comparable ;
  - une table embarquée corrigée change des résultats de positionnement, de comparaison et de simulation (ADR 0006, « Conséquences », règle durable : tableau avant / après et visa) ;
  - le tiers qui veut mesurer l'effet d'une autre table construit par `construire_table()`, comme pour d'autres rôles ou un autre plan (ADR 0012, « Options écartées », l. 159).
- Le message de refus le dit, pour qu'un tiers qui rejoue avec un package plus récent, dont une table embarquée a été corrigée, sache pourquoi le rejeu est refusé et comment mesurer l'écart.

**(g) Point 10 : sixième version.**

| Version | Porteur | Ce qu'elle numérote | Création |
|---|---|---|---|
| `tablexp table N` | première ligne du texte empreinté de la table, consignée dans la fiche à côté de l'empreinte (point (c)) | la **définition** de l'empreinte d'une table : objet, colonnes et leur ordre, ordre des lignes, grammaire de ligne, forme « empreinte » | créée à 1 par la branche qui lira la première table ; incrément selon le point 10 (a) et (d) |

Un rejeu dont la première ligne lue diffère de la version courante est refusé avant tout recalcul. C'est le raisonnement du contrôle 5 de l'ADR 0012, point 3.4 : une empreinte calculée sous une autre définition n'est jamais égale, et le refus aurait un motif trompeur. Le motif est à fixer avec ce contrôle (point (h) 2).

**(h) Points non fixés par les décisions du 05/11/2026.** Ils sont écrits comme tels ; aucun n'est tranché par la présente annotation.
1. **Mode d'entrée d'une table dans `construire_table()`** : argument nouveau, ou nom de la table dans le plan.
   - C'est un **contrat partagé** (signature de `construire_table()` ou format du plan, `docs/agents/routage.md`, § 4.2 ; représentation interne commune, ADR 0006, « Conséquences »).
   - Si la table est désignée par son nom, le moteur lit une donnée du package installé au moment de l'exécution. Le point 8.1 (« le package n'ouvre aucun fichier pour le plan ni pour la fiche ») et E4.4 (le moteur reçoit un `data.frame`, jamais un fichier) devront dire si cette lecture est admise et sous quelle forme. La cinquième annotation du 20/10/2026, (c), tableau, ligne « Accès fichier à l'exécution », a déjà relevé cette question pour un manifeste.
   - Ce choix fixe aussi le nom et l'emplacement du champ de la fiche (point (c)).
2. **Signature de `rejouer_fiche()` pour une table importée.** L'ADR 0012, point 3.1, dit que les rôles, le plan et la provenance viennent de la fiche et que la fonction « n'en reçoit pas d'autres ». Recevoir une table importée de l'appelant demande une annotation de l'ADR 0012 (points 3.1, 3.4 et 3.10 ; « Options écartées », l. 159). Le contrôle de forme (contrôle 2) et le contrôle de version de la représentation (point (g)) entrent dans la même annotation.
3. **Incrément de `VERSION_FICHE`** (point 10 (c)) : le champ nouveau l'impose. Il est porté par la branche qui lira la première table (`claude/validation-smr-reference`), dans le premier commit qui change la définition de la fiche (point 10 (a)). Sa valeur dépend des incréments faits d'ici là ; seule une branche porteuse peut le faire (ADR 0013, point 2).
4. **Copie de la table dans l'objet `construction`.** Si une étape garde une copie de la table dans son résultat, l'écrivain refuse ses attributs (mesure du point (b) 4). Ce serait une erreur de programmation de l'empreinte du résultat, du type relevé par M71. La branche devra stocker le `data.frame` nu, ou exclure le chemin par une annotation (`CHEMINS_HORS_RESULTAT`), avec son motif.
5. **Ordre des lignes** : proposition du point (b) 3, à confirmer par `actuary`.
6. **Table synthétique calculée par la `libm`** (point (e)) :
   - (a) refus maintenu : le rejeu d'une telle construction se fait sur la même plateforme ;
   - (b) écart en témoin pour ce seul cas, contre la règle commune de Q1 ;
   - (c) la table synthétique entre comme table importée, ses valeurs étant fournies par l'appelant.

   Avis d'`actuary` et décision du mainteneur à prendre au plan de la première branche dont une étape de `construire_table()` lira une table synthétique, pas avant.
7. **Format et emplacement de stockage d'une table embarquée** : au plan de la première branche (ADR 0006, « Conséquences »). Ils sont sans effet sur l'empreinte (point (d)).

**(i) Point 12 : rejeu par un tiers.** L'étape (1) s'étend : le tiers vérifie aussi l'empreinte de chaque table lue (exacte ; portable selon le point (e)), et il dispose de chaque table importée, comme des données. Les étapes (2) à (4) sont inchangées. Le point 12 se lit avec le point (f) pour le rejeu outillé.

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code. La branche qui lira la première table ajoutera un champ à la fiche. Elle incrémentera donc `version_fiche`, ce qui change l'empreinte du résultat de toute construction, R1 à R6 compris (point 10 (c) ; seconde annotation du 24/10/2026, (d)). Le tableau avant / après et la régénération unique relèveront de son plan, avec le visa qu'il appelle.

Issues : #73 (sans fermeture : la mise en œuvre relève de `claude/validation-smr-reference`) ; #49 (Windows et macOS) ; #89 (classes de commits). Décisions : décision du mainteneur du 05/11/2026 (Q1, Q4, Q5 de l'avis d'`actuary`), M-n à consigner par la porteuse ; M70, M71, M120, M194. ADR 0006 (points 1 et 2, « Conséquences ») ; ADR 0007 (points 6.4 et 9.3) ; ADR 0008 (réserve sur la `libm`) ; ADR 0012 (points 3.1, 3.4, 3.6, 3.8 ; « Options écartées », l. 159-160) ; ADR 0013 (point 2). Branche `claude/sources-v1` (`[D1]`).

## Annotation du 6 novembre 2026 — annotation du 05/11/2026 : (b) 3 remplacé (ordre canonique des lignes), (c) nom et emplacement du champ de la fiche, (h) 1 à 7 tranchés ; point 10 : `version_fiche` 5, `tablexp table 1` créée (ADR 0015, M239 ; #73)

Rédigée par `architect` sur la branche porteuse `claude/validation-smr-reference` (B13, PR #155), à `b146631`, après l'acceptation de l'ADR 0015 par le mainteneur le 06/11/2026 (M239), et sur les décisions A à D du même jour (M235 à M238 ; https://github.com/Gerard-Garey/outil_tables/issues/73#issuecomment-6678999670). Le texte ci-dessus, annotations comprises, n'est pas réécrit. Aucune mesure nouvelle : les mesures citées sont celles de l'ADR 0015, « Contexte », relevées à `3259b1d` ; le nom de l'objet fait foi (M77, (b)). Aucun code n'est encore écrit : la mise en œuvre est le commit (1) de B13 (#73).

**(a) Annotation du 05/11/2026, (b) 3 : remplacé par un ordre canonique** (décision A, M235 ; ADR 0015, point 2.1). La proposition « lignes dans l'ordre reçu » est abandonnée. `table_reference()` rend l'objet trié par rang de `sexe` dans `SEXES_TABLE` (`H`, `F`, `ensemble` ; par `match()`, jamais par un tri de chaînes), puis `annee` si présente, puis `age`, par `order(…, method = "radix")`, `row.names` automatiques. Le tri fait partie de la définition `tablexp table 1` : l'empreinte ne dépend plus de l'ordre reçu. Le refus `table_ages_non_croissants` est retiré ; `table_age_double` et `table_ages_non_contigus` s'évaluent après le tri. L'autre option décrite au (b) 3 est donc retenue ; « l'ordre déclaré des modalités de `sexe` » qu'elle demandait est l'ordre de `SEXES_TABLE`. Le dernier tiret du (b) 4 (forme de l'aplatissement) reçoit aussi sa réponse : racine `table_reference`, colonnes dans l'ordre du (b) 2 (ADR 0015, point 2.2).

**(b) Annotation du 05/11/2026, (c) : nom et emplacement du champ** (Q3 de l'ADR 0015 ; points 3.1 et 3.2). Champ `fiche$tables_reference` : `NULL` quand le plan ne cite aucune table ; sinon liste nommée par clé (clés triées par octets), chaque élément portant, dans cet ordre, `nom`, `statut`, `source`, `forme_origine`, `parametres`, `representation`, `empreinte` — les champs du (c), plus la clé comme nom d'élément. Place : `ORDRE_CHAMPS_FICHE`, après `empreintes` et avant `plan`. Le champ est dans le périmètre de l'empreinte du résultat, comme le (c) le prévoyait (`CHEMINS_HORS_RESULTAT` inchangé).

**(c) Annotation du 05/11/2026, (h) 1 à 7 : tranchés** (M239, sauf mention).
1. **Mode d'entrée** : argument nommé facultatif `tables_reference` de `construire_table()`, liste nommée d'objets `table_reference` ; le plan cite une **clé**, jamais une valeur ; contrôles d'entrée avant toute étape (ADR 0015, points 1.1 à 1.3 ; Q1, Q2).
2. **Signature de `rejouer_fiche()`** : `rejouer_fiche(donnees, fiche, tables_reference = NULL)` ; tables importées et synthétiques reçues, tables embarquées relues par leur `nom` ; contrôle 7 bis (représentation, origine, empreinte de table) entre le contrôle 7 et l'appel de `construire_table()`. Le motif du (g) est `representation_table_non_admise` (nom indicatif) ; celui du (f), `empreinte_table_discordante`, est confirmé (ADR 0015, points 1.4 et 4 ; annotation du même jour de l'ADR 0012).
3. **Incrément de `VERSION_FICHE`** : 4 → 5, porté par le commit (1) de B13 (#73), seul incrément de la branche (ADR 0015, point 3.3 ; Q3).
4. **Copie dans l'objet** : aucune ; l'étape qui lit la table range les valeurs appariées par cellule ; règle durable : une table entière conservée un jour dans l'objet l'est en `data.frame` nu, jamais en objet `table_reference` (ADR 0015, points 5.1 et 5.2 ; Q4). La mesure du (h) 4 n'a plus d'objet.
5. **Ordre des lignes** : tri canonique, point (a) ci-dessus (décision A, M235).
6. **Table synthétique** : option (c), reçue en valeurs par `tables_reference`, statut `synthetique` et `parametres` gardés dans la fiche, empreinte sur les valeurs, refus commun au rejeu (décision B, M236 ; ADR 0015, point 2.3). La conséquence décrite au (e) (refus possible au rejeu sur une autre plateforme, pour un dernier bit de la `libm`) est assumée.
7. **Stockage d'une table embarquée** : principe retenu — fichier texte sous `inst/extdata/` lu à l'installation en une constante du package, accesseurs exportés `table_embarquee()` et `tables_embarquees()`, repli `system.file()` dans l'accesseur seulement, aucun fichier ouvert à l'exécution ; le format du fichier et la mesure restent à la branche de transcription (ADR 0015, point 6 ; Q5). B13 n'embarque aucune table.

**(d) Point 10 et annotation du 05/11/2026, (g).** `version_fiche` passe à **5** au commit (1) de B13 ; `tablexp table 1` est **créée** par la même branche, première à lire une table (constante `REPRESENTATION_TABLE`, `R/rapport.R`, ADR 0015, point 2.2). Chaque version ne s'incrémente qu'une fois dans la branche (point 10 (a)). Une fiche de version 4 est refusée au rejeu (`version_fiche_non_admise`), sans migration.

**Effet sur les résultats : aucun** par la présente annotation. Par le commit (1) de B13, pour R1 à R6 : `fiche/version_fiche`, `fiche/@noms`, la ligne `fiche/tables_reference`, `fiche/empreintes/resultat` et le jeton de l'empreinte du code (ADR 0015, point 3.4), avec tableau avant / après, visa d'`actuary` et régénération unique ; aucune table finale, aucun verdict.

Issues : #73 (mise en œuvre, commit (1) de B13) ; #156 (`nom` des tables synthétiques formé par `format()`, M241). Décisions M235, M236, M239. ADR 0015 (points 2.1 à 2.3, 3.1 à 3.3, 1.1 à 1.4, 4, 5, 6) ; ADR 0012 et ADR 0007 (annotations du même jour). Branche `claude/validation-smr-reference`, PR #155.

## Annotation du 6 novembre 2026 (seconde) — point 5.1 (g), annotation du 20/10/2026, (d) : contrat de la graine fixé (#61, M243)

Rédigée par `architect` sur la branche porteuse `claude/validation-smr-reference` (B13, PR #155), à `713b323`. Elle était annoncée par le message de `bd9d467` (commit (2) de B13, #61) et manquait (écart relevé par `docwriter` au passage unique (6)). Le texte ci-dessus, annotations comprises, n'est pas réécrit. Mesures refaites par `architect` sous R 4.3.3, `tablexp` installé depuis l'arbre de travail à `713b323` dans une bibliothèque temporaire (environnement cloud, hors plateforme de référence) ; numéros de ligne à `713b323`, le nom de l'objet fait foi (M77, (b)).

**(a) Branche retenue au (d) : la première.** `valider_plan()` **admet le `double` entier**, et la conversion de `canoniser_plan()` en `integer` demeure. Le contrat est porté par `bd9d467` (spécification d'`actuary`, https://github.com/Gerard-Garey/outil_tables/issues/61#issuecomment-6681823944 ; M243) :
1. **Domaine unique.** Le prédicat `forme_graine()` (`R/outils.R:121`) admet un nombre de type `double` ou `integer`, sans attribut, de longueur 1, fini, non `NA`, à valeur entière et de valeur absolue au plus `.Machine$integer.max`. *Vérifié* : admis `1L`, `7`, `-0`, `2147483647`, `-2147483647` ; rejetés `2^31`, `1.5`, `NA`, `NaN`, `Inf`, `c(1, 2)`, `1:2`, `integer(0)`, `"7"`, `TRUE`, `NULL`, `c(a = 7L)`, `matrix(7)`.
2. **Refus nommé dans `valider_plan()`, avant `canoniser_plan()`.** `controler_graine_plan()` (`R/construire_table.R:141-154`) est appelée par `valider_plan()` après le contrôle des étapes préalables (`:218`). Elle refuse dans cet ordre : `graine_invalide` (champ présent, `NULL` compris, et hors domaine ; `details$graine` porte la valeur reçue), puis `graine_inattendue`, puis `graine_manquante`. La signature exportée de `valider_plan()` est inchangée. *Vérifié* sur un plan sans étape aléatoire : `1.5` et `1:2` donnent `graine_invalide` ; `7` et `7L` donnent `graine_inattendue`.
3. **`canoniser_plan()` resserrée dans le même commit.** Son domaine est `forme_graine()`, et la sortie est `as.integer(g)` (`R/rapport.R:897-901`). Le cas « `integer` de longueur autre que 1 rendu tel quel » du (a) de l'annotation du 20/10/2026 n'existe plus : c'est désormais une erreur de programmation. *Vérifié* : la graine `7` est canonisée en `7L` (type `integer`), et `1:2` lève l'erreur de programmation. Un `double` muni d'un attribut subit le même sort (lecture du tableau avant / après de `bd9d467` ; non remesuré ici).

**(b) Motif du choix.** C'est l'argument versé au (d) : un plan édité à la main peut écrire la graine en `double`, et l'import (E5.4) l'admet. Deux plans qui ne diffèrent que par le type de la graine ont la même fiche (point 5.1), puisque `set.seed()` et `sous_graine()` donnent les mêmes tirages pour `7` et `7L`. Pour `set.seed()`, l'égalité est *vérifiée* par l'annotation du 20/10/2026, (b). Pour `sous_graine()`, elle est couverte par `tests/unitaires/test_graine_plan.R` (tirages `identical()` pour `7` et `7L`) ; le test passe dans la batterie de `bd9d467` (2 499 unitaires, 0 échec, selon le message du commit), sans être refait ici.

**(c) Portée : la règle est effective depuis `e9cbf53`.** À `bd9d467`, aucune étape ne tirait d'aléa : seuls `graine_invalide` et `graine_inattendue` étaient atteignables par `construire_table()`. L'étape `validation` (#4, commit (3), `e9cbf53`) est la première étape aléatoire du catalogue. *Vérifié* à `713b323` : `ETAPES$aleatoire` vaut `TRUE` pour `validation` seule. Le (c) de l'annotation du 20/10/2026 (« aucun effet dans B4 ») est donc dépassé : une graine `double` entière d'un plan qui demande `validation` passe `valider_plan()` et entre dans la fiche en `integer`. Ce passage de bout en bout par `construire_table()` n'est pas mesuré par la présente annotation (*non vérifiée* ici). Il relève des tests de `test_validation.R`, que la revue finale (7) confirme.

*[Mention datée du 07/11/2026, rédigée par `architect` à `13c4152` (constat m1-bis d'`audit`, revue finale (7) de B13) : le test de bout en bout désigné ci-dessus n'est pas dans `tests/unitaires/test_validation.R`, mais dans `tests/unitaires/test_graine_plan.R`, dernier groupe, ajouté par `841f90f` (#61). Ce groupe compte 4 tests : un même plan muni des étapes `validation` (`replications = 39`) et `importance_exclusions`, graine `20261106` (`double`) puis `20261106L` ; construction `identical()` hors `execution`, fiche `identical()` et octets d'`ecrire_fiche()` égaux, graines du plan et de Monte-Carlo de type `integer`, chemin exercé (39 tirages), `rejouer_fiche()` qui aboutit. Batterie unitaire à `841f90f` : 2 787 tests, 0 échec. Témoin par mutation, hors dépôt : `as.integer()` retiré de `canoniser_plan()` (`R/rapport.R:900` à `13c4152`) → 3 des 4 tests échouent (construction, fiche, rejeu). Ces mesures sont celles du message de `841f90f` et de la revue finale (7), qui les confirme ; elles ne sont pas refaites par `architect` (*vérifié* : contenu du groupe par `git show 841f90f`, emplacement de la conversion à `R/rapport.R:900`). Le passage de bout en bout de la graine `double` est donc mesuré ; la mention « *non vérifiée* ici » ci-dessus reste exacte pour la date de l'annotation.]*

**Effet sur les résultats : aucun** par la présente annotation. Pour `bd9d467`, voir son tableau avant / après : les motifs de refus changent ; R1 à R6, dont les plans sont sans graine, ne bougent pas ; seul change le jeton de l'empreinte du code.

Issues : #61 ; #4 (première étape aléatoire). Décision M243 ; M224. Annotation du 20/10/2026 (point 5.1 (g)). Branche `claude/validation-smr-reference`, PR #155.

## Annotation du 8 novembre 2026 — point 10 (c) : un champ conditionnel compte dans « l'ensemble des champs », `version_fiche` 5 → 6 porté par (3b2) ; point 5.1 : canonisation d'`inventaires`, ordre des paramètres conditionnels, règle d'inclusion à la place de `setequal()` (ADR 0016, M335 ; M331, M333, M334 ; #169, #180, #181)

Rédigée par `architect` à l'étape (0''') de la branche `claude/recette-stocks-successifs` (B15, PR #188), à `9308adc`, après l'acceptation de l'ADR 0016 par le mainteneur le 08/11/2026 (points A à E ; F accordé ; M335). Sources : l'ADR 0016, points 7 et 8 ; l'avis de forme (0'') accepté (G7, G9, G14 ; M331, M333, M334 ; https://github.com/Gerard-Garey/outil_tables/issues/169#issuecomment-6723637706) ; les spécifications (0') acceptées de #169, § 10 (M327 ; https://github.com/Gerard-Garey/outil_tables/issues/169#issuecomment-6723164336) et de #180, § 2.2 et § 10 (M328 ; https://github.com/Gerard-Garey/outil_tables/issues/180#issuecomment-6723399774). Le texte ci-dessus, annotations comprises, n'est pas réécrit ; noms indicatifs, le nom de l'objet fait foi (M77, (b)). Aucun code n'est écrit par la présente annotation. *Vérifié* à `9308adc` par `grep` : `VERSION_FICHE <- 5L` (`R/rapport.R:78`), `VERSIONS_FICHE_REJEU <- VERSION_FICHE` (`:84`), `CHAMPS_PLAN` = `transition`, `periode`, `delai_declaration`, `segmentation`, `graine`, `etapes` (`R/construire_table.R:51`).

**(a) Point 10 (c) : lecture « ensemble des champs possibles » (D5, M333 ; ADR 0016, point 8.2).** « Ensemble des champs » se lit comme l'ensemble des champs **possibles** de la fiche, champs conditionnels compris : un lecteur de la version n doit connaître tous les champs qu'il peut rencontrer. Ajouter un champ conditionnel incrémente donc `version_fiche`, même si les fiches existantes ne le portent pas. Application à B15 : le champ conditionnel `hypotheses_recette` (`data.frame` `code`, `enonce`, `nature`, `statut` ; absent sous `lignes_dates_completes` ; placé dans `ORDRE_CHAMPS_FICHE` entre `hypothese_censure` et `hypotheses_brut`) porte `VERSION_FICHE` de 5 à 6. Par la règle (a) du point 10, l'incrément est **porté par le commit qui rend le champ atteignable**, (3b2) de #169, et non par (3b1), qui écrit la fonction, ni par #181 ; c'est le seul incrément de B15, et `VERSIONS_FICHE_REJEU` suit par expression. Ne l'appellent pas : des valeurs nouvelles dans des champs existants (`convention$native` = `NA_character_`, `unite_observation` = `non_determinee`, `hypotheses_brut$exposition_initiale` = `declaree` ; ADR 0016, point 8.3), ni l'allongement de `fiche$empreintes$fichier` et `fiche$empreintes$algorithme_fichier` à k ≥ 1 éléments (#181, M332), dont la forme (vecteurs de chaînes) ne change pas. Effet sur R1 à R12 (D6, M334) : dans le **corps**, `fiche/version_fiche` seule (une ligne par plan) ; `fiche/empreintes/resultat` y est épinglé au jeton `"<md5>"` et sa valeur change dans l'**en-tête**, avec les métadonnées d'exécution ; tableau avant / après de 24 lignes (M319) plus l'empreinte du code ; transition dans `TRANSITIONS_EN_COURS` (`issue = "#169"`) de (3b2) à la régénération (R).

**(b) Point 5.1 : canonisation du plan.**
1. **(a) Champs de premier niveau** : `inventaires` entre dans `CHAMPS_PLAN` après `delai_declaration` (ADR 0016, point 7.1) ; l'ordre canonique devient `transition`, `periode`, `delai_declaration`, `inventaires` si présent, `segmentation`, `graine` si présente, `etapes`. Un plan sans `inventaires` (R1 à R12) est canonisé à l'identique.
2. **`inventaires`** (forme : ADR 0014, point 4, annotation du même jour) est mis en classe `Date` à **stockage double**, comme les bornes de `periode` (point 5.1 (c)) ; conversion sans perte. Aucune grammaire nouvelle : un vecteur `Date` s'écrit et se relit par `ecrire_plan()` / `lire_plan()` avec `identical()` (*vérifié* dans l'avis (0''), prototype `m3.R`, non remesuré ici).
3. **(f) Paramètres d'étape** : ordonnés selon `PARAMETRES_ETAPES[[etape]]$parametre` **restreint aux paramètres présents**. La règle `setequal(names(e[[n]]), parametres[[n]]$parametre)` de `canoniser_plan()` devient : noms **inclus** dans le catalogue de l'étape **et** contenant tous les paramètres sans recette (colonne `recette` = `NA` ; ADR 0007, annotation du même jour, (e)). La canonisation précède la sélection de la recette dans `controler_plan_roles()` : elle ne peut pas exiger un paramètre conditionnel (`entree_entre_inventaires`), et ne le fait pas ; sa présence ou son absence sous la recette retenue est contrôlée ensuite (`parametre_manquant`, `parametre_inattendu`).
4. **Idempotence** : `canoniser_plan()` reste idempotente sur un plan avec et sans paramètre conditionnel, et laisse invariant un plan déjà canonique (test exigé, ADR 0016, point 9).

**Effet sur les résultats : aucun** par la présente annotation. Par B15 : celui de (a) ; R1 à R12 n'ont ni `inventaires` ni paramètre conditionnel, leur `fiche/plan` est inchangé.

Issues : #169, #180, #181. Décisions M319, M331, M332, M333, M334, M335. ADR 0016 ; ADR 0007 et 0014 (annotations du même jour). Branche `claude/recette-stocks-successifs`, PR #188.

## Annotation du 12 novembre 2026 — quatrième annotation du 20/10/2026, (c) 2 : `canoniser_plan()` lit la marque `TRI_NUMERIQUE`, constante de son propre module (#144)

Rédigée par `architect` (fiche de routine) sur la porteuse `claude/lissage-whittaker` (B19, PR #221), tête `c3db116`, commit (4) de #144. L'écart a été relevé au visa d'`actuary-approfondi` sur #144 et signalé à `architect` par le message du commit `c3db116`. `actuary-approfondi` le juge sans effet sur les résultats et non bloquant ; la décision de forme revient à `architect`. Le texte ci-dessus, annotations comprises, n'est pas réécrit ; les renvois `fichier:ligne` datent de `c3db116`, le nom de l'objet fait foi (M77, (b)).

**(a) Constat** (*vérifié* à `c3db116`). La quatrième annotation du 20/10/2026, (c) 2, écrit : « `canoniser_plan()` ne lit aucune constante. » Depuis `c3db116`, elle en lit une.
- `git grep -n TRI_NUMERIQUE c3db116 -- R` rend cinq lignes :
  - la définition `TRI_NUMERIQUE <- "tri_numerique"` (`R/rapport.R:879`), dans le module de `canoniser_plan()` ;
  - deux commentaires (`R/rapport.R:896` ; `R/construire_table.R:707`) ;
  - la lecture dans `canoniser_plan()`, `if (identical(o, TRI_NUMERIQUE))` (`R/rapport.R:958`), qui trie par ordre croissant les valeurs `double` du champ marqué ;
  - l'élément `"etapes/coherence_regularite/ordres" = TRI_NUMERIQUE` d'`ordres_canoniques()` (`R/construire_table.R:720`).
- Objets de l'espace de noms lus par le corps de `canoniser_plan()` : `all.names(body(.))` filtré sur les objets de l'espace de noms de `tablexp`, installé depuis `git archive c3db116` dans une bibliothèque temporaire, sous R 4.3.3. Sortie : `"forme_graine" "TRI_NUMERIQUE"`. `forme_graine()` est une fonction de `R/outils.R:127` (#61). `TRI_NUMERIQUE` est donc la **seule constante** lue.

**(b) Lecture.** Le point (c) 2 a pour objet la **localité**. Il pose trois conditions :
1. le seul endroit qui sait quel champ suit quel catalogue est l'appel ;
2. la fonction ne dépend pas des constantes des autres modules (point 9.3) ;
3. elle se teste avec des catalogues fabriqués.

Les trois restent vraies.
1. Le choix du champ trié numériquement reste au seul lieu d'appel, `ordres_canoniques()` (`R/construire_table.R:716-720`), qui est une fonction et non une constante de premier niveau. Le point (c) 3 est donc respecté : l'installation depuis `c3db116` passe, avec le chargement différé.
2. `TRI_NUMERIQUE` n'est pas un catalogue de valeurs d'un autre module. C'est un **jeton de l'interface** de `canoniser_plan()` : une valeur admise de l'argument `ordres` qui choisit la règle « ordre croissant » au lieu de « ordre du catalogue ». Il est défini dans le même module, juste avant la fonction. Aucune arête n'est ajoutée au graphe : `construire_table.R` → `rapport` existait déjà, puisque `construire_table()` appelle `canoniser_plan()`.
3. La marque est une valeur d'argument : un test peut toujours passer à `canoniser_plan()` une liste `ordres` fabriquée, marque comprise. Les tests actuels de la règle (`tests/unitaires/test_coherence_regularite.R:405-422` : tri, idempotence, aller-retour, refus d'un `integer`, d'un `NA` et d'un doublon) passent `ordres_canoniques()` et non une liste fabriquée (lus, non exécutés ici).

La lettre de (c) 2 a été écrite quand l'argument `ordres` ne portait que des catalogues ; elle ne prévoyait pas de règle d'ordre sans catalogue.

**(c) Décision.** L'écart est **accepté sans changement de code**. Le point (c) 2 se lit désormais ainsi : `canoniser_plan()` ne lit ni constante d'un autre module, ni catalogue de valeurs. Elle peut lire les **marques de sa propre interface**, définies dans `R/rapport.R` à côté d'elle, qui désignent une règle d'ordre et non des valeurs. Toute marque future suit la même règle : définie dans `rapport`, nommée dans le commentaire d'en-tête de `canoniser_plan()`, choisie dans `ordres_canoniques()` seule.

**(d) Réserve : la marque est transmise dans la même bande que les catalogues.** Un catalogue réduit à la seule valeur `"tri_numerique"` serait lu comme la marque. Aucun catalogue actuel n'est dans ce cas. Mesure (*vérifiée*, même installation) :
- `sapply(ordres_canoniques(), identical, TRI_NUMERIQUE)` rend `FALSE` pour `segmentation`, `etapes/donnees/exclusions` (52 motifs) et `etapes/brut/estimateurs`, et `TRUE` pour `etapes/coherence_regularite/ordres` seul ;
- `any(unlist(ordres_canoniques()[1:3]) == "tri_numerique")` rend `FALSE`.

Deux tests protègent la valeur de la marque et son emploi : `tests/unitaires/test_coherence_regularite.R:119-122` et `tests/unitaires/test_construire_table.R:1696-1699`. Si une deuxième marque devient nécessaire, ou si un catalogue peut contenir cette valeur, l'option (iii) ci-dessous est rouverte.

**Options écartées.**
- (i) **Faire passer la marque par l'appelant** : `construire_table()` transmettrait le jeton à `canoniser_plan()` par un argument de plus. Le jeton change de côté du seam, mais les deux côtés doivent toujours partager la même valeur. La signature s'allonge sans gain de localité. Il faudrait aussi un commit et un audit, pour un effet nul sur les résultats.
- (ii) **Une fonction de tri comme élément d'`ordres`** : `canoniser_plan()` exécuterait du code fourni par l'appelant, ce qui élargit son interface.
- (iii) **Une marque hors bande**, objet de classe propre au lieu d'une chaîne : elle lève la réserve (d). Mais elle reste une constante partagée, et le gain est marginal tant qu'il n'y a qu'une marque. Elle est gardée en réserve (condition de réouverture : (d)).

**Effet sur les résultats : aucun.** Aucun code n'est modifié par la présente annotation.

Issues : #144 ; #63. ADR 0017, point 13.2 (`ordres`, « ordre canonique croissant, ADR 0011, point 5.1 (h) »). Branche `claude/lissage-whittaker`, PR #221.

## Annotation du 13 novembre 2026 — annotation du 05/11/2026, (d) : mode d'appel du script de contrôle des tables embarquées, deux identités au fichier de provenance, statut exact de l'empreinte d'une table embarquée en l_x entiers (ADR 0018, M447 ; #263)

Rédigée par `architect` à l'étape (0')(c) de la branche `claude/transcription-tables-homologuees` (B21, PR #262), tête `d3fcdaf`, après l'acceptation de l'ADR 0018 par le mainteneur le 13/11/2026 (M447). Le texte ci-dessus, annotations comprises, n'est pas réécrit. Aucun renvoi `fichier:ligne`. Aucun code n'est écrit par la présente annotation.

**(a) Mode d'appel fixé.** Le script de l'annotation du 05/11/2026, (d), est `tests/controles/tables_embarquees.R`, exécuté par une **étape** du job « Tests (R 4.3.3) » avec un témoin d'échec, **non** une quatrième batterie : la liste des batteries de `CLAUDE.md` et `tests/controles/identite_batteries.R` sont inchangées (ADR 0018, points 6.1 à 6.3). Il vérifie, outre l'égalité de l'empreinte de table au champ `Empreinte-table` du fichier de provenance, le refus attendu d'une table refusée par le moteur (champs `Refus-attendu`, `Refus-paires`) : une table refusée n'a pas d'empreinte de table (question Q4 (a) de #146).

**(b) « La même empreinte au fichier de provenance » : deux identités.** Le fichier de provenance porte l'empreinte de table (ce que lit le moteur : q_x dérivés, sexe déclaré) et, à part, le SHA-256 du fichier de table (les l_x tels que transcrits) et des pièces et relevés du dépôt (ADR 0018, point 3.3). Les trois motifs de (d) pour exclure les octets du fichier embarqué de l'empreinte de table restent vrais ; l'identité des octets est portée par le SHA-256, hors moteur.

**(c) Statut de portabilité.** L'empreinte de table d'une table embarquée transcrite en l_x **entiers** a le statut **exact** sur toute plateforme IEC 60559 binary64 : la conversion (soustraction exacte, puis division arrondie au plus près) donne l'arrondi correct du rapport (spécification de #146, § 5 ; ADR 0018, point 2.4). Ce statut complète celui de l'entrée « Empreinte » de `CONTEXT.md` (« toute plateforme pour des `qx` transcrits »).

**Effet sur les résultats : aucun** par la présente annotation.

Issues : #263, #146. Décisions M210, M447. ADR 0018 ; ADR 0006, 0015 (annotations du même jour). Branche `claude/transcription-tables-homologuees`, PR #262.

## Annotation du 13 novembre 2026 (seconde) — annotation du 05/11/2026, (b) 2 : colonnes de la représentation de table, axe temporel sous son nom ; (d) : représentation des décalages d'âge fixée ; (g) et point 10 : règle d'incrément de `tablexp table N` précisée, septième version `tablexp decalages 1` (ADR 0019, M468 ; #272, #273)

Rédigée par `architect` à l'étape (0')(d) de la branche `claude/transcription-tables-generation` (B22, PR #271), tête `fa980e8`, après l'acceptation de l'ADR 0019 par le mainteneur le 13/11/2026 (M468 ; question 2 (a)). Le texte ci-dessus, annotations comprises, n'est pas réécrit ; noms de fonctions et de classes indicatifs, le nom de l'objet fait foi (M77, (b)). Aucun code n'est écrit par la présente annotation : mise en œuvre par #272 (représentation de table) et #273 (décalages).

**(a) Annotation du 05/11/2026, (b) 2 : colonnes.** « `age`, `sexe`, `annee` si elle est présente, `qx`, dans cet ordre » devient : `age`, `sexe`, **l'axe temporel s'il est présent** — `annee` (année calendaire) ou `generation` (année de naissance), sous son nom, jamais les deux (ADR 0007, seconde annotation du 13/11/2026, (a)) —, `qx`, dans cet ordre (ADR 0019, point 3.1). Première ligne (`tablexp table 1`), racine `table_reference`, grammaire, forme « empreinte » et MD5 inchangés. Le texte écrit les noms de colonnes : les mêmes valeurs rangées sous `annee` et sous `generation` ont deux empreintes différentes (ADR 0019, (m5), *vérifié* par `architect-approfondi` à `4bca3da` ; non remesuré ici) ; l'empreinte **nomme l'axe**, ce qu'une métadonnée hors empreinte n'aurait pas fait. **Aucune empreinte existante ne change**, le texte d'une table sans axe ou à `annee` étant le même octet pour octet : critère de #272 ; à `fa980e8`, `tables_embarquees()` rend `7eec92c57cdd5e1e506bfff23281ac51` (TD 88-90), `c7602b376a94cca55367a75551123b42` (TV 88-90) et `d2e3d3c16212728091c85673f7ffef0e` (TH 00-02), TF 00-02 à l'état `refusee` (*vérifié*, R 4.3.3, hôte cloud Linux, hors plateforme de référence), valeurs à retrouver après #272.

**(b) Annotation du 05/11/2026, (d), dernier alinéa : table des décalages d'âge.** Ses colonnes et sa première ligne sont fixées (ADR 0019, point 6.4) : objet propre (classe indicative `decalages_age`), qui n'est pas un `table_reference` ; texte du `data.frame` nu `age_min`, `age_max`, `decalage` (entiers ; `age_max` manquant pour la bande ouverte, écrit `NA`) sous la racine `decalages_age`, première ligne **`tablexp decalages 1`**, écrivain unique en forme « empreinte » (mesure (m7) de l'ADR 0019, *vérifié* par `architect-approfondi` à `4bca3da`), MD5 ; une seule fonction du module `rapport` la calcule (indicatif `empreinte_decalages()`). Métadonnées (`nom`, `table`, `source`) en clair, hors de l'empreinte, comme en (c). « La même empreinte au fichier de provenance » vaut aussi : champs `Representation` et `Empreinte-decalages`, égalité contrôlée par le script de CI (ADR 0019, points 7.1 et 7.5). Statut de portabilité : colonnes entières seulement, même statut que les colonnes entières de l'empreinte des données (exact sous glibc ; *hypothèse* non mesurée sous Windows et macOS, #49). L'empreinte des décalages n'entre dans aucune fiche en B22 : la branche qui applique les décalages (`claude/marge-comparaison`) fixera le champ de fiche et l'incrément de `VERSION_FICHE` (ADR 0019, point 6.6).

**(c) Annotation du 05/11/2026, (g), et point 10 : règle d'incrément de `tablexp table N`** (M468, question 2 (a) ; ADR 0019, points 3.4 et 9.2). « Colonnes et leur ordre » se lit pour les formes **déjà admises** : la version s'incrémente quand le texte empreinté d'une table déjà admise change (critère des octets, celui de `tablexp canonique`, point 10 ; `CONTEXT.md`, « Représentation canonique ») ; l'admission d'une forme d'entrée nouvelle, dont le texte nomme lui-même ses colonnes, ne l'incrémente pas. Le précédent de l'annotation du 08/11/2026, (a) (M333 : un champ seulement possible incrémente `version_fiche`), **ne se transpose pas** : une fiche est **lue** par un package d'une autre version, qui doit connaître tous les champs qu'il peut rencontrer ; le texte empreinté d'une table n'est jamais lu, il est recalculé par le package qui construit l'objet, et un package qui ignore `generation` ne construit pas l'objet (`table_colonne_inconnue`) ni ne le laisse entrer (`tables_reference_mal_formees`). Deux empreintes calculées sous deux définitions ne sont donc jamais comparées. `REPRESENTATION_TABLE` reste `"tablexp table 1"` (*vérifié* à `fa980e8`, `R/rapport.R:103`).

**(d) Point 10 : septième version.**

| Version | Porteur | Ce qu'elle numérote | Création |
|---|---|---|---|
| `tablexp decalages N` | première ligne du texte empreinté des décalages d'âge ; champ `Representation` du fichier de provenance des décalages et colonne `representation` de `decalages_embarques()` ; dans la fiche, par la branche qui appliquera les décalages | la **définition** de l'empreinte des décalages : objet, colonnes et leur ordre, ordre des lignes, grammaire de ligne, forme « empreinte » | créée à 1 par #273 (B22) ; incrément selon la règle de (c) et le point 10 (a) |

**Effet sur les résultats : aucun** par la présente annotation. Par B22 : aucune empreinte de table existante ne change (critère), R1 à R17 identiques au bit près attendus (*hypothèse*, à mesurer à chaque commit), aucune régénération, `VERSION_FICHE` inchangée (6).

Issues : #272, #273 ; #49 (portabilité). Décisions M210, M333, M459 (D5, D7), M468. ADR 0019 (points 3, 6.4, 6.6, 7.1, 7.5, 9.2) ; ADR 0007 et 0015 (annotations du même jour). Branche `claude/transcription-tables-generation`, PR #271.

## Annotation du 17 novembre 2026 — point 6.2 : chemin porté par tout refus du lecteur `lire_texte()` (#306 ; M526 ; B27)

Rédigée par `architect` (routine) à l'étape (0')(b) de `claude/rejeu-citations` (B27, PR #315), tête `9532f91`, d'après la spécification Q5 d'`actuary-approfondi` (https://github.com/Gerard-Garey/outil_tables/issues/306#issuecomment-6949168622) et la décision du mainteneur du 17/11/2026 selon la recommandation (**M526**, *rapportée* par la session) ; consignation d'une décision prise, sans changement du contrat de la grammaire. Le texte ci-dessus n'est pas réécrit. Tout refus du lecteur strict (point 6.2, `lire_texte()`, pour le plan comme pour la fiche) porte `details$chemin`, chaîne unique : le premier champ, brut, de la ligne refusée du corps quand il n'est ni vide ni commencé par « # », `NA` sinon (refus antérieurs au découpage, première ligne, ligne « # » du corps — qui n'est pas un élément —, premier champ vide, fin de texte où `details$attendu` garde le chemin attendu) ; jamais un chemin déduit ; les messages et `details$ligne` sont inchangés, et `controler_forme_tables()` lit ce champ au lieu de redécouper les octets. Effet : `details` des refus de `lire_plan()` et `lire_fiche()` (un champ ajouté) et texte du refus défensif `tables_reference_mal_formees` pour une ligne « # » du corps (chemin `NA`) ; aucun résultat, R1 à R17 identiques (*hypothèse*, à mesurer à l'étape (6) de B27, visa d'`actuary`). Issue : #306 (suite de #165). ADR 0012 (annotation du même jour, distincte : citations du bilan, point 3.6).

## Annotation du 19 novembre 2026 — point 1.1 (ligne `donnees` et « Statut ») et point 2.4 : égalité des empreintes des données constatée sous Windows (#129 ; M543 (a) ; B29)

Rédigée par `architect` à la fin de `claude/rapport-libelles` (B29, PR #323), tête `84132ad`. Statut : **acceptée par le mainteneur le 19/11/2026 (M543 (a))**. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Aucun renvoi `fichier:ligne` vers un fichier du dépôt (D4 (b), M541) ; le nom de l'objet fait foi (M77, (b)). Aucun code n'est écrit par la présente annotation. Sources : message de `1ee8191` (#129 ; *vérifié*, `git show`) ; texte et statut arrêtés par `actuary-approfondi` à l'étape (0') de B29 (https://github.com/Gerard-Garey/outil_tables/issues/129#issuecomment-7001436781, Q1 et Q2 ; *rapporté*) ; comptes rendus A et B ci-dessous (relus par `architect`, *vérifié* par l'API : auteur, date et tête mesurée). Les mesures sous Windows sont **rapportées** : `architect` n'a pas d'hôte Windows.

**(a) Ce que disaient les points 1.1 et 2.4.** La ligne `donnees` du tableau du point 1.1 donne pour statut visé « **toute plateforme** ; exact sous glibc (mesuré), hypothèse non mesurée sous Windows et macOS (M61) » ; le paragraphe « Statut » qui suit le tableau et le point 2.4 tiennent la portabilité de l'écriture par octets sous Windows et macOS pour une hypothèse non mesurée.

**(b) Constats sous Windows.** Sous R 4.3.3 ucrt, les batteries ont rendu, avec 0 échec, les mêmes empreintes des données que sous glibc, lors de deux sessions locales du mainteneur (tests sous Windows ajournés par M61, #49, et autorisés pour ces deux sessions) :
- **A** — `aa1cf0b`, 26/10/2026, PR #116, session de M153, page de code 65001 (https://github.com/Gerard-Garey/outil_tables/pull/116#issuecomment-6416825735) : 2 054 tests unitaires et 295 de reproductibilité ;
- **B** — `050a6a1`, 06/11/2026, PR #157, session de M170 (https://github.com/Gerard-Garey/outil_tables/pull/157#issuecomment-6697725929) : 2 381 et 295 tests ; locale de la session parente non consignée ; à ce commit, la batterie de reproductibilité recalcule l'empreinte du jeu témoin sous la locale C et sous la locale UTF-8 que trouve sa sonde.

**(c) Portée.** Deux objets : un jeu témoin de 3 lignes à 8 rôles (double, `NA`, chaîne UTF-8 non ASCII, facteur, dates), d'empreinte `2264ac10…`, calculée hors de R par `printf` et `md5sum` ; l'entrée de R1 à R6 (100 000 lignes, sans colonne double), d'empreinte `35ca5537…` pour R1. C'est un **constat de mesure** sur ces objets, non une démonstration pour toute entrée.

**(d) Report au code actuel** (#129, `1ee8191`). Les définitions de la chaîne de l'empreinte des données, comparées entre `050a6a1` (mesure B) et la tête de B29, ne diffèrent que par `composantes_date()` (#313) ; les deux écritures rendent des valeurs `identical()` sur tous les jours de 0001-01-01 à 9999-12-31 et sur `NA` : résultat exact (sémantique de R), mesuré sous Linux (*rapporté*, message de `1ee8191`).

**(e) Hypothèses restantes.** (1) Les sources du package base sont les mêmes sous Windows (sur quoi repose le report (d)) ; (2) au-delà de ce report, le constat ne vaut que jusqu'au prochain changement de la chaîne de l'empreinte des données, Windows n'étant pas dans la CI (contrôle de péremption proposé par #326, ouverte) ; (3) l'exactitude par construction de l'écriture (points 2 et 4) reste fondée sur la norme IEC 60559 que R exige et sur l'ordre des octets fixé.

**(f) Non mesuré.** Une session Windows hors UTF-8 (page de code 1252), macOS, et toute autre compilation de R que 4.3.3 ucrt.

**(g) Lecture des points 1.1 et 2.4.** « Hypothèse non mesurée sous Windows » se lit désormais : **constat de mesure** sous Windows (R 4.3.3 ucrt, session UTF-8), aux commits et dans la portée de (b) et (c), reporté au code actuel par (d), sous les hypothèses de (e) ; macOS et Windows hors UTF-8 restent non mesurés. Le **statut visé « toute plateforme » est inchangé**. Texte correspondant de la mention du rapport figé : `MENTIONS_RAPPORT$empreinte_donnees`, `R/rapport.R` (ADR 0012, mention datée du même jour au point 2.7).

**Effet sur les résultats : aucun** par la présente annotation. Effets de `1ee8191` (*rapportés*, son tableau avant / après, visa d'`actuary`) : octets des rapports figés de R1 à R17 changés à la seule ligne de la mention et aux lignes de l'empreinte du code ; `EMPREINTE_CODE` changée ; aucune référence touchée, aucune table finale, aucun verdict de validation, aucune valeur de table homologuée.

Issues : #129, #49, #326. Décisions M61, M153, M170, M541 (D4 (b)), M543. ADR 0012 (mention datée du même jour). Branche `claude/rapport-libelles`, PR #323.

*Mention datée du 19 novembre 2026, seconde (`architect`, sur `58ba7a1`, `claude/statuts-suffisance`, B30, PR #328) — points (d), (e)(2) et (g) alignés sur `72ec5c0` (réserve m-a du corps de la PR #323 ; D6 (a), M545 ; P4 du § 1.33 de la feuille de route).* Statut : **proposée, soumise au mainteneur (P4), non encore acceptée** ; elle ne vaut qu'à compter de la mention datée de son acceptation, ajoutée à sa suite sans réécriture ; d'ici là, l'annotation ci-dessus vaut telle qu'acceptée par M543 (a). Rien de ce qui précède n'est réécrit. Aucun renvoi `fichier:ligne` (D4 (b), M541). Sources : `git show 72ec5c0` (#129, `docs:`, réserves m1 et m2 de la validation d'`actuary`, M543 (b) ; texte de la section « Empreinte des données » de `docs/latex/doc_outil_tables.tex` après ce commit, *vérifié*, lecture) ; réserve m-a, relevée par `actuary` et `audit`, non bloquante (corps de la PR #323, *vérifié*, `gh api repos/…/pulls/323`) ; boucle `for (lang in c("C", if (nzchar(LOCALE_UTF8)) LOCALE_UTF8))` de `tests/test_reproductibilite.R`, lue à `aa1cf0b` et à `050a6a1` (*vérifié*, `git show <commit>:tests/test_reproductibilite.R`) : chaque passage lance `Rscript` sous `LANG` et `LC_ALL` égaux à la locale, contrôle la locale effective, et compare `empreinte_donnees()` du jeu témoin à la valeur calculée hors de R.

1. **« Session UTF-8 » : rapportée à la mesure A seule.** Aux points (b) et (g), la session UTF-8 (page de code 65001) est celle de la mesure **A** ; pour la mesure **B**, la locale de la session parente n'est pas consignée (ce que (b) disait déjà). Dans les deux sessions, la batterie de reproductibilité recalcule l'empreinte du jeu témoin dans deux sous-processus, l'un sous la locale C, l'autre sous la locale UTF-8 que trouve sa sonde, et la compare à la valeur calculée hors de R : la mesure B porte ainsi, pour le jeu témoin, sur ces deux locales, et non sur une session UTF-8 consignée. Le point (g) se lit donc : **constat de mesure** sous Windows (R 4.3.3 ucrt ; session UTF-8 pour la mesure A ; sous-processus sous les locales C et UTF-8 pour le jeu témoin, dans les deux mesures), aux commits et dans la portée de (b) et (c), reporté au code actuel par (d), sous les hypothèses de (e) ; macOS et une session Windows hors UTF-8 (page de code 1252) restent non mesurés, comme au point (f), inchangé.
2. **« Chaîne de l'empreinte des données » : remplacée par l'ensemble comparé.** Au point (d), « les définitions de la chaîne de l'empreinte des données » se lit « les définitions des fonctions et constantes qu'appelle `empreinte_donnees()` », comparées entre `050a6a1` et le code courant ; le reste de (d) est inchangé. Au point (e)(2), le constat ne vaut, au-delà du report (d), que jusqu'au prochain changement **des fonctions et constantes qu'appelle `empreinte_donnees()`, ou de la version de R**, Windows n'étant pas dans la CI. La condition « ou de la version de R » est celle de la documentation depuis `72ec5c0` ; elle restreint la durée de validité du constat sans rien lui ajouter.
3. **Inchangé.** Le statut visé « toute plateforme » ; les constats A et B, leurs commits, dates et décomptes ; la portée (c) ; les hypothèses (e)(1) et (e)(3) ; le point (f) ; le texte de `MENTIONS_RAPPORT$empreinte_donnees`, `R/rapport.R` (« R 4.3.3 ucrt, session UTF-8 »), qui reste exact par la mesure A, et l'entrée « Empreinte » de `CONTEXT.md`, qui le reprend. Observation hors de la présente mention : le contrôle de péremption proposé par #326 compare les définitions des fonctions de la chaîne ; la condition « ou de la version de R » de (e)(2) n'y figure pas, à considérer au plan de la branche qui portera #326.
4. **Effet sur les résultats : aucun.** Aucun code, aucune référence, aucune table finale, aucun verdict de validation, aucune valeur de table homologuée.

Issues : #129, #326. Décisions M543 (b), M545 (D6 (a)).

*Mention datée du 19 novembre 2026, troisième (`architect`, sur `bc88483`) — acceptation de la mention précédente.* La mention datée du 19 novembre 2026, seconde (commit `e26f8a6`), est **acceptée telle quelle** par le mainteneur le 19/11/2026 (**M548**, P4 de B30 ; D6 (a), M545 ; *rapportée* par la session, réponse du mainteneur à sa question) ; elle vaut à compter de cette date. Rien de ce qui précède n'est réécrit, ligne de statut de la mention seconde comprise : celle-ci se lit avec la présente mention. L'annotation acceptée par M543 (a) se lit désormais avec les points 1 et 2 de la mention seconde. L'observation de son point 3 sur le contrôle de péremption de #326 reste à considérer au plan de la branche qui portera #326. **Effet sur les résultats : aucun.**

## Annotation du 1er décembre 2026 — ligne 41 (liste des statuts) : le constat de mesure complète les quatre statuts (#414, M640)

Rédigée par `architect-approfondi`, étape (2b) de la branche `claude/lissage-degeneres` (B45, PR brouillon #424, plan `docs/feuille-de-route.md`, § 1.48), à HEAD `ff000e7`. *Source* : avis d'`actuary-approfondi` sur #414 (https://github.com/Gerard-Garey/outil_tables/issues/414#issuecomment-7309098030), « Harmonisation » : **aucun reclassement** dans le présent ADR. Rien de ce qui précède n'est réécrit.

La ligne 41 (*vérifiée* par `sed -n 41p` à `ff000e7`) énumère les statuts « au sens de `CLAUDE.md`, « Rigueur » (exact, asymptotique, approximation numérique, constat de mesure, hypothèse non mesurée) ». Elle se lit désormais avec `CONTEXT.md`, « Constat de mesure » et « Constat de simulation » (termes définis le 01/12/2026) : le **constat de mesure** qualifie une affirmation empirique sur l'implémentation, établie par exécution sous des conditions consignées ; il **complète** les quatre statuts d'E2.20 (résultat exact, résultat asymptotique, approximation numérique, constat de simulation), comme l'hypothèse, et n'en remplace aucun ; E2.20 ne change pas. Le constat de simulation est absent de la liste de la ligne 41 parce qu'aucun point du présent ADR n'en relève (`grep -n -i 'constat de simulation'` ne rend aucune ligne à `ff000e7`, *vérifié*), non parce que le constat de mesure en tiendrait lieu. Les emplois de « constat de mesure » de l'ADR (relectures et écritures sous glibc, Windows, Python, `md5sum -t`) sont des constats de mesure au sens de `CONTEXT.md` et le restent.

**Effet sur les résultats : aucun.** Issues : #414. Décision : M640.

## Annotation du 1er décembre 2026 (seconde) — points 2.1, 5.1, 6.1 et 10 : étape `fermeture`, paramètres par segment en vecteurs parallèles et texte libre de provenance, sans changement de grammaire ni de version ; jeton `Inf` de la table finale (ADR 0020, M648 ; #430)

Rédigée par `architect-approfondi` à l'étape (0′) de `claude/fermeture` (B46, PR #429), tête `8d43be6`, sur Fable (consultation 1/3 de la branche ; `docs/agents/routage.md`, § 4.1), dans le même passage que l'ADR 0020, **proposé** le 01/12/2026 : **elle prend effet à l'acceptation de l'ADR 0020 par le mainteneur**. Le texte ci-dessus, annotations comprises, n'est pas réécrit ; noms indicatifs, le nom de l'objet fait foi (M77, (b)). Aucun code n'est écrit par la présente annotation : mise en œuvre par #430 et les issues suivantes de B46. Annotation de constat : aucun point du présent ADR n'est remplacé.

1. **Format du plan** (contrat partagé). L'étape `fermeture` déclare ses paramètres par segment en **vecteurs atomiques parallèles** de longueur k, alignés sur deux désignateurs `character`, `character(0)` explicite quand le rôle est hors de la segmentation, et porte un paramètre de **texte libre** (provenance de l'âge de fin de table, `character`) : ADR 0020, points 7.3 et 7.4. La grammaire `tablexp plan 1` du point 6.1 les écrit et les relit sans extension. Mesure (R 4.3.3, package installé depuis une copie `git archive` de `8d43be6`) : un plan dont l'étape `fermeture` porte deux `double` de longueur 2, un `character` de longueur 2, un `character(0)` et un `character` de longueur 2 dont un texte accentué marqué UTF-8 vérifie `identical(lire_plan(ecrire_plan(p))$etapes$fermeture, p$etapes$fermeture)` (`TRUE`), sous `LC_ALL=C.UTF-8` et sous `LC_ALL=C` ; sous la locale C, des avertissements R de conversion ont été émis par cette installation hors du harnais des batteries, non examinés : à remesurer par `coder` sous le harnais.
2. **Canonisation** (point 5.1, (f) et (h)). Les paramètres de `fermeture` sont rangés dans l'ordre du catalogue ; leurs valeurs ne sont pas modifiées, et l'ordre des segments déclarés est conservé tel que reçu. Deux plans qui ne diffèrent que par cet ordre donnent deux fiches et les mêmes tables : classe d'équivalence connue, non réduite, comme pour les triplets d'ordre de `coherence_regularite` (ADR 0017, point 13.2).
3. **Texte libre.** Il suit la règle des chaînes du point 2.3 : une chaîne non ASCII sans codage déclaré est refusée sous une locale qui n'est ni UTF-8 ni latin-1 (#417 ; mesuré : refus « chaîne non ASCII sans codage déclaré », sous `LC_ALL=C`). Un texte de provenance y est plus exposé qu'un code : rappel, sans changement de règle.
4. **Versions** (point 10). `version_fiche` reste 6 : aucun champ de fiche n'est ajouté, les paramètres vivant dans `fiche$plan` (ADR 0020, point 12.1 ; à confirmer par la mesure au commit de #430). `tablexp plan 1`, `tablexp fiche 1` et `tablexp canonique` ne changent pas.
5. **Double non fini** (points 2.1 et 2.2). La colonne d'intensité de la table finale vaut +∞ là où q vaut 1 (`identical(-log1p(-1), Inf)` : `TRUE`). `ecrire_valeurs()` rend le jeton `Inf` dans les deux formes, « texte » et « empreinte » (mesuré sur `c(0, log(2), Inf)`) ; deux références en portent déjà un (`etapes/brut/resultat/kaplan_meier_sauts/variance_log_survie_cellule` de R6 et de R14). La fiche ne porte aucun double non fini du fait de la fermeture. Restent à mesurer par `coder` : le chemin `table/valeurs/intensite` d'une référence régénérée sur la CI, l'empreinte du résultat et le rendu du rapport figé (ADR 0020, point 5.5).

**Effet sur les résultats : aucun** par la présente annotation. Issues : #430, #433 ; #417. Décisions M647 (A4), M648. ADR 0020.

*Acceptation du 01/12/2026* (étape (0′) de B46, par `architect-approfondi`, tête `3763959`) : l'ADR 0020 est **accepté** par le mainteneur (M652) ; la seconde annotation du 01/12/2026 **prend effet** à cette date, sans changement. Le point 4 est confirmé sur le fond par la réponse (g) d'`actuary-approfondi` (le plan suffit à marquer la zone fermée ; E2.27, (2), rédigée « la fiche la porte par son plan » à l'étape (0″) ; ADR 0020, point 16.6) ; la mesure au commit de #430 (`fiche/@noms` et `fiche/version_fiche` identiques dans R1 à R17) reste due. Le point 5 se lit avec R3 (ADR 0020, point 16.3) : avec une fermeture, le jeton `Inf` de la table finale n'apparaît qu'à ω. Décision M652.

## Annotation du 10 décembre 2026 — point 10 : `version_fiche` 6 → 7, un seul incrément pour deux champs (`validite_usage`, `decalages_age`) ; point 5.1 : ordre canonique de `usage_declare` ; grammaires inchangées (ADR 0023, accepté le 10/12/2026 ; #523, #524 ; M880, M885, M887)

Rédigée par `architect-approfondi` le 10/12/2026, à l'acceptation de l'ADR 0023 (M885), étape (0′)(iii) de `claude/comparaison-tables` (B58, PR brouillon #528, tête `d0db47a`), sans commit. Annotation de **constat** ; le texte ci-dessus, annotations comprises, n'est pas réécrit ; noms indicatifs, le nom de l'objet fait foi (M77, (b)). Mise en œuvre par #523 et #524.

(a) **Point 10 (c) : fiche 7.** Deux champs toujours présents s'ajoutent à la fiche : `validite_usage` (restitution des trois champs déclarés d'E3.8, « non déclaré » pour un élément vide, et drapeau `mention_l111_7`), après `plan` ; `decalages_age` (identité des décalages d'âge cités, `NULL` sans décalage), après `tables_reference` (ADR 0023, points 4.1 et 4.2). `VERSION_FICHE` passe de 6 à 7 (décidé, M880).

(b) **Point 10 (a) : un seul incrément, porté par le premier commit.** L'incrément est porté par le commit de #523 ; le champ `decalages_age`, ajouté par le commit de #524, entre dans la même version 7, qui numérote l'état fusionné de B58. Entre ces commits et l'étape de références, les transitions sont déclarées dans `TRANSITIONS_EN_COURS` ; **une seule étape de références (R)** régénère R1 à R22 (fiche seule) et crée R23 (M887) : aucune référence n'est régénérée entre deux commits de la branche.

(c) **Point 5.1 : canonisation.** `validite_usage/usage_declare` est un ensemble : `canoniser_plan()` le range dans l'ordre de la liste fermée des usages (chemin ajouté à `ordres_canoniques()`). Les deux dates ne sont pas canonisées (valeurs uniques).

(d) **Grammaires.** `tablexp plan 1` écrit et relit le bloc à l'identique, vide (`Date<TAB>0`, `character<TAB>0`), plein ou mixte (*vérifié* à `f056b5a`, ADR 0023, « Contexte ») : aucune extension. `tablexp fiche 1` : *hypothèse*, à mesurer au commit de #523 sur un aller-retour de fiche. Aucune représentation n'est créée ni incrémentée ; l'empreinte d'une table de comparaison reste prise avant les décalages (annotation du 05/11/2026, (b) 1), celle des décalages est `tablexp decalages 1`.

**Effet sur les résultats** : aucun par la présente annotation ; par B58 : `fiche/version_fiche`, `fiche/@noms`, lignes des deux champs et du bloc du plan dans R1 à R22, sans table finale ni verdict changés (ADR 0023, point 4.5).

Issues : #523, #524. Décisions M885 à M889 ; M870 à M884. ADR 0023. Branche `claude/comparaison-tables` (B58), PR #528.

## Annotation du 13 décembre 2026 — point 10 (c) : `version_fiche` 7 → 8 (#541)

*Rédigée par `architect` (fiche de base, sans Fable) le 13/12/2026, en cours de B60 (`claude/marge-suites`, PR #548, tête `380bdc5`), dans l'arbre de travail, sans commit. Rien de ce qui précède n'est réécrit. Sources : décisions du mainteneur du 13/12/2026, M958 à M966 (*rapportées*, commentaires 7679101678 et 7679273325 de la PR #548) ; commentaires cités ci-dessous (*vérifiés* par `gh api`).*

**Point 10 (c) : fiche 8.** Un élément toujours présent s'ajoute au champ `fiche$validite_usage` : `mention_best_estimate_zone_fermee` (`logical`, valeur unique ; ADR 0023, annotation du même jour, (a)). La définition de la fiche change : **`VERSION_FICHE` passe de 7 à 8** (`R/rapport.R:97`), un seul incrément dans B60, porté par le commit de #541, premier commit de la branche qui change la définition (règle (a)) ; `VERSIONS_FICHE_REJEU` (`R/rapport.R:103`) suit par expression, de sorte qu'une fiche 7 est refusée au rejeu. Aucun autre champ ne change ; l'écriture canonique est inchangée.

**Effet sur les résultats** : aucun par la présente annotation ; par #541 : `fiche/version_fiche` et lignes de `fiche/validite_usage` dans R1 à R27, empreinte du résultat, sans table finale ni verdict ; régénération à l'étape (R) de B60, étendue à R1–R27 (M965).

Issue : #541. Décision M965.

## Annotation du 16 décembre 2026 — points 3.1, 8.1, 9.4 et 10 : export de la table finale, quatrième livrable en octets, consommateur de l'écrivain en forme « texte », huitième version `tablexp export 1` (ADR 0025, accepté le 16/12/2026 ; #437 ; M1011)

*Rédigée par `architect-approfondi` (sans Fable) le 16/12/2026, à l'acceptation de l'ADR 0025 (M1011 à M1015), étape (0″) de `claude/export-table-finale` (B63, PR brouillon #567, tête `c211a8e`), dans l'arbre de travail, sans commit ; elle prend effet à cette date. Annotation de **constat** ; rien de ce qui précède n'est réécrit ; noms indicatifs, le nom de l'objet fait foi (M77, (b)) ; numéros de ligne relevés à `c5dd96e` (`R/` identique à `c211a8e`). Sources : ADR 0025 accepté ; décisions du mainteneur du 16/12/2026 (*rapportées* par la session).*

(a) **Point 8.1 : quatrième livrable en octets.** Après le plan (`ecrire_plan()`), la fiche (`ecrire_fiche()`) et le rapport figé (`ecrire_rapport()`, ADR 0012, point 2.1), l'export de la table finale est rendu en octets par `ecrire_table_finale(x)` : UTF-8, LF, LF final, aucun CR, aucune marque d'ordre des octets ; le fichier est écrit par l'appelant (ADR 0025, points 2.1, 6.1 et 10.2). Le package n'ouvre toujours aucun fichier.

(b) **Point 3.1 : un consommateur de plus de l'écrivain unique en forme « texte ».** Toute valeur de l'en-tête et tout double, entier, logique et date du corps passent par `ecrire_valeurs(·, "texte")` (doubles en `%.17g` correctement arrondi). L'en-tête est écrit par `texte_objet()`, comme la fiche. Deux conventions sont **propres au corps du CSV** et ne changent pas l'écrivain : la citation des chaînes selon la RFC 4180 (guillemet doublé, sans barre oblique d'échappement) et le champ vide pour `NA` (ADR 0025, points 6.4 et 6.5). Rang : l'annotation du 24/10/2026, (c), fait du rapport figé le cinquième consommateur en forme « texte » ; l'annotation du 05/11/2026, (b) 4, fait de la représentation des tables de référence un « sixième consommateur » (forme « empreinte »). La rédaction d'origine de l'ADR 0025 appelait l'export « sixième consommateur » : décompte corrigé à son acceptation, sans effet sur la règle.

(c) **Point 9.4 et annotation du 24/10/2026, (b) : condition de réouverture d'un module nouveau.** L'export est le second rendu attendu : il va dans `R/rapport.R`, section « Export de la table finale », sans module `rendu` ni `serialisation` ; la condition de réouverture est reformulée par l'ADR 0025, point 2.4 (un rendu qui ne partage ni le contrôle d'intégrité ni les mentions de `rapport`, ou un rendu xlsx dans le package).

(d) **Point 10 : huitième version.** `tablexp export 1`, première ligne de l'export (`# tablexp export 1`), numérote la **forme de l'export** : grammaire de l'en-tête, conventions du corps, règle des colonnes ; elle ne change ni pour un texte de mention retouché ni pour un champ de fiche de plus, lu par son nom (ADR 0025, point 5.2). C'est la huitième version du tableau (septième : `tablexp decalages 1`, annotation du 13/11/2026 (seconde), (d)) ; la rédaction d'origine de l'ADR 0025 disait « cinquième identifiant de version », décompte corrigé à son acceptation. Créée à 1, sans effet sur les sept autres ; `VERSION_FICHE` reste 8.

**Effet sur les résultats** : aucun par la présente annotation ; par #437, celui de l'ADR 0025, point 15.

Issue : #437. Décision M1011. ADR 0025 ; ADR 0007, 0012, 0020 et 0024 (annotations du même jour). Branche `claude/export-table-finale` (B63), PR #567.

## Annotation du 23 décembre 2026 — point 5.1 : champ `definition_montant` dans le plan canonique (ADR 0027, point 5.2 ; M1197)

Portée par `architect` à l'acceptation de l'ADR 0027. Ordre des champs de premier niveau : `transition`, `periode`, `delai_declaration`, `inventaires` si présent, `definition_montant` si présent, `segmentation`, `graine` si présente, `validite_usage`, `etapes`. `canoniser_plan()` range les éléments de `definition_montant` dans l'ordre (`nature`, `date_mesure`, `reassurance`), valeurs inchangées (trois chaînes). Un plan sans ce champ a la même forme canonique qu'avant. **Point 10 (c)** : aucun champ de fiche n'est ajouté, `version_fiche` reste 8 ; la définition du montant vit dans `fiche$plan` (précédents : ADR 0014, point 8 ; ADR 0016, points 7.1 et 8.2).

Effet sur les résultats : aucun.

Issues : #626. Branche `claude/ponderation-montants` (B72), PR #629.

## Annotation du 30 décembre 2026 — points 8 et 10 : fiche de suivi, version propre, même grammaire et même première ligne ; représentation du résultat d'un suivi (ADR 0029 ; #658, #661)

*Rédigée par `architect-approfondi` le 30/12/2026, étape (0″) de `claude/suivi-experience` (B78, PR brouillon #665), sur Fable (consultation 1/3), avant tout code. **Statut : acceptée le 30/12/2026 (M1304)** par le mainteneur, avec l'ADR 0029 (étape P de B78, *rapporté*), proposée le même jour. Rien de ce qui précède n'est réécrit ; noms indicatifs.*

**(a)** La fiche de suivi est une seconde nature de fiche : champ `version_fiche_suivi` (1), sans champ `version_fiche`. Elle s'écrit et se relit par `ecrire_fiche()` et `lire_fiche()`, dans la grammaire 1, sous la même première ligne `tablexp fiche 1` ; seul l'en-tête `#` diffère. Les octets d'une fiche de construction ne changent pas, et **`VERSION_FICHE` reste 8** (point 10 (c) non déclenché). **(b)** L'empreinte du résultat d'un objet `suivi` s'écrit sous une première ligne propre (indicatif `tablexp suivi 1`), par le même écrivain et hors des mêmes chemins. Changer `REPRESENTATION_RESULTAT` rendrait insuivables toutes les constructions passées : décision par annotation de l'ADR 0029 (point 2.5). **(c)** Le plan de suivi est canonisé par `canoniser_plan()`, sur son propre catalogue.

**Effet sur les résultats** : aucun.

Issues : #658 à #661. ADR 0029. Branche `claude/suivi-experience` (B78), PR #665.
