# Patch prêt, non appliqué, de #663 (B79)

> *Versé par la session principale (IA) le 02/01/2027, réduit le même jour au patch C.* Les patchs A et B, acceptés par le mainteneur (M1346, M1348), sont commités : `9deec22c` et `93c0cef6`. Ce document se supprime une fois R39 créée ou écartée.

| Patch | Objet | Attend | Contrôle |
|---|---|---|---|
| C | plan de référence R39, dans `SANS_REFERENCE` | visa de R39 ; **dès qu'il est commité, chaque passage de la batterie de reproductibilité tire la graine 22 960 000** | lu, non exécuté, par `audit` |

Application : copier le bloc voulu dans un fichier, puis `git apply --check`, puis `git apply --index`. Message de commit en fin de document.

## Patch `C`

````diff
diff --git a/tests/reference/outils_reference.R b/tests/reference/outils_reference.R
index e19bc751..f02f1128 100644
--- a/tests/reference/outils_reference.R
+++ b/tests/reference/outils_reference.R
@@ -51,7 +51,8 @@
 #    bootstrap, sous un usage déclaré ; plans de méthode,
 #    point 5.2) ;
 #  - plans_suivi_reference(), jeu_suivi_reference() : plans de suivi
-#    d'expérience R37 et R38 et leur entrée commune (ADR 0029, seconde
+#    d'expérience R37 et R38 (R39 : son entrée est jeu_suivi_generation_reference(),
+#    #663) et leur entrée commune (ADR 0029, seconde
 #    annotation, (ae) ; #661), hors de plans_reference(), dont les lecteurs
 #    appellent construire_table() ; tous_plans_reference() réunit les deux ;
 #  - tirer_entree(nom), entrees_des_plans(plans) : tirage de l'entrée d'un
@@ -1560,12 +1561,13 @@ NOMBRE_PAR_MOTIF_R9 <- 500L
 # même période, mêmes bornes d'âge et même origine, mode uniforme_multi,
 # 50 000 têtes, 1, 2 ou 3 contrats de probabilités 0,6, 0,3 et 0,1, sous
 # GRAINE_REFERENCE_MULTI. `periode`, `graine` : ceux du jeu, autres pour les
-# observations d'un suivi (jeu_suivi_reference() ; #661).
+# observations d'un suivi (jeu_suivi_reference() ; #661). `deces` : loi vraie des
+# décès, NULL pour celle qui précède (autre : jeu_suivi_generation_reference(), #663).
 simuler_reference <- function(defauts = NULL, forme = NULL, multi = FALSE, periode = PERIODE_REFERENCE,
-                              graine = if (multi) GRAINE_REFERENCE_MULTI else GRAINE_REFERENCE) {
+                              graine = if (multi) GRAINE_REFERENCE_MULTI else GRAINE_REFERENCE, deces = NULL) {
   gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
   ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
-  loi <- list(deces = list(table = gm, facteurs = c(H = 1, F = 0.6)),
+  loi <- list(deces = if (is.null(deces)) list(table = gm, facteurs = c(H = 1, F = 0.6)) else deces,
               rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
   pf <- list(mode = "uniforme", n = 1e5, proportion_hommes = 0.5, age_min = 20, age_max = 75,
              origine = as.Date("2005-01-01"))
@@ -1591,6 +1593,33 @@ GRAINE_TESTS_R38 <- 22710802L
 jeu_suivi_reference <- function()
   list(donnees = simuler_reference(periode = PERIODE_SUIVI_REFERENCE, graine = GRAINE_SUIVI_REFERENCE), roles = ROLES_REFERENCE)
 
+# Observations de R39 (#663 ; spécification d'actuary-approfondi du 02/01/2027, § 5) :
+# portefeuille, rachat, rôles et période de jeu_suivi_reference(), sous une graine propre.
+# Loi vraie des décès : coupe de l'année 2026 de TGH05 et de TGF05, lue dans les tables
+# embarquées (q à l'âge x pris à la génération min(2026 - x, 2005)) ; la dernière valeur
+# est répétée jusqu'à 120 ans, et les facteurs valent 1. Le simulateur n'admet pas de
+# table de génération. Seconde graine : tests de R39.
+GRAINE_SUIVI_GENERATION_REFERENCE <- 22960000L
+GRAINE_TESTS_R39 <- 22960001L
+ANNEE_COUPE_R39 <- 2026L
+tables_reference_r39 <- function()
+  list(tgh = tablexp::table_embarquee("TGH05"), tgf = tablexp::table_embarquee("TGF05"))
+loi_deces_r39 <- function() {
+  coupe <- function(t) {
+    k <- which(t$generation == pmin(ANNEE_COUPE_R39 - t$age, 2005L))
+    k <- k[order(t$age[k])]
+    if (!identical(t$age[k], seq_along(k) - 1L)) stop("coupe de R39 : âges non consécutifs depuis 0", call. = FALSE)
+    data.frame(age = 0:120, sexe = t$sexe[1L], qx = t$qx[k][pmin(0:120 + 1L, length(k))], stringsAsFactors = FALSE)
+  }
+  t <- tables_reference_r39()
+  list(table = tablexp::table_reference(rbind(coupe(t$tgh), coupe(t$tgf)), nom = "coupe 2026 de TGH05 et de TGF05",
+                                        statut = "importee", source = "calculée par loi_deces_r39(), tests/reference/outils_reference.R"),
+       facteurs = c(H = 1, F = 1))
+}
+jeu_suivi_generation_reference <- function()
+  list(donnees = simuler_reference(periode = PERIODE_SUIVI_REFERENCE, graine = GRAINE_SUIVI_GENERATION_REFERENCE,
+                                   deces = loi_deces_r39()), roles = ROLES_REFERENCE)
+
 jeu_reference_defauts <- function() {
   declarations <- lapply(MOTIFS_DEFAUTS_R9, function(m)
     list(type = m, cible = c("deces", "rachat", "en_cours"), nombre = NOMBRE_PAR_MOTIF_R9))
@@ -1665,13 +1694,15 @@ GRAINE_INCERTITUDE_R34 <- 22540015L
 # R14), `stocks_multi_reference` (stocks_multi_reference(), R30, R34),
 # `multi_reference` (multi_reference(), R31) ou `montants_reference`
 # (montants_reference(), R32, R33) ; `suivi_reference` (jeu_suivi_reference()) pour
-# les plans de suivi R37 et R38. Un nom plutôt qu'une fonction, pour que l'outillage tire chaque entrée distincte une seule fois
+# les plans de suivi R37 et R38, `suivi_generation_reference`
+# (jeu_suivi_generation_reference()) pour R39. Un nom plutôt qu'une fonction, pour que l'outillage tire chaque entrée distincte une seule fois
 # (entrees_des_plans()).
 tirer_entree <- function(nom)
   switch(nom, reference = jeu_reference(), reference_defauts = jeu_reference_defauts(),
          agregats_reference = agregats_reference(), stocks_reference = stocks_reference(),
          stocks_multi_reference = stocks_multi_reference(), multi_reference = multi_reference(),
          montants_reference = montants_reference(), suivi_reference = jeu_suivi_reference(),
+         suivi_generation_reference = jeu_suivi_generation_reference(),
          stop("entrée de référence inconnue : ", nom, call. = FALSE))
 
 # Entrées des plans `plans` : liste nommée (nom de l'entrée -> list(donnees,
@@ -2304,9 +2335,13 @@ plans_reference <- function() {
 # plan, aux déclarations, à la table et à la graine près. R37 : table de R8, reçue
 # en objet table_reference, sans marge, déclarations vides ; âges hors table, tests
 # sur la table suivie. R38 : construction de R25 (marge, zone fermée), deux usages
-# déclarés ; tests sur la table avant marge, structure comparée.
+# déclarés ; tests sur la table avant marge, structure comparée. R39 (#663) : TGH05 et
+# TGF05 embarquées, une table par sexe, axe de génération ; déclarations vides.
 plans_suivi_reference <- function() {
   vide <- as.Date(character(0))
+  sans_declaration <- list(usage_suivi = character(0), date_extraction = vide, date_certification = vide, echeance_validite = vide,
+                           periode_construction = list(debut = vide, fin = vide), statistiques_demandees = character(0),
+                           changement_selection = character(0))
   plan <- function(table, graine, declarations)
     list(transition = list(depart = "vivant", arrivee = "deces"), periode = PERIODE_SUIVI_REFERENCE, delai_declaration = 0,
          segmentation = "sexe",
@@ -2318,16 +2353,18 @@ plans_suivi_reference <- function() {
   list(
     R37 = list(identifiant = "R37", description = "suivi d'expérience de la table importée de R8 (table du moment reçue en table_reference, sans marge, clé tv), observations de 2025 à 2027 sous la loi de l'entrée de référence, sans recouvrement déclaré, déclarations vides",
                plan = plan(list(origine = "reference", cle = "tv", avant_marge = character(0), marge = "sans_marge"), GRAINE_TESTS_R37,
-                           list(usage_suivi = character(0), date_extraction = vide, date_certification = vide, echeance_validite = vide,
-                                periode_construction = list(debut = vide, fin = vide), statistiques_demandees = character(0),
-                                changement_selection = character(0))),
+                           sans_declaration),
                tables_reference = tables_reference_r8, entree = "suivi_reference", nature = "suivi", construction_suivie = NULL),
     R38 = list(identifiant = "R38", description = "suivi d'expérience de la table finale de R25 (objet construction, marge et zone fermée), mêmes observations que R37, deux usages, dates et une statistique demandée déclarés",
                plan = plan(list(origine = "construction"), GRAINE_TESTS_R38,
                            list(usage_suivi = c("suivi_certification", "best_estimate"), date_extraction = as.Date("2028-01-31"),
                                 date_certification = as.Date("2025-03-31"), echeance_validite = as.Date("2030-03-31"),
                                 statistiques_demandees = "rapport par sexe et par tranche", changement_selection = character(0))),
-               tables_reference = NULL, entree = "suivi_reference", nature = "suivi", construction_suivie = "R25"))
+               tables_reference = NULL, entree = "suivi_reference", nature = "suivi", construction_suivie = "R25"),
+    R39 = list(identifiant = "R39", description = "suivi d'expérience sous TGH05 et TGF05 embarquées, une table par sexe (axe de génération, sans marge), observations de 2025 à 2027 sous la coupe 2026 de ces tables, sans recouvrement déclaré, déclarations vides",
+               plan = plan(list(origine = "reference", cle = c(H = "tgh", F = "tgf"), avant_marge = character(0), marge = "sans_marge"),
+                           GRAINE_TESTS_R39, sans_declaration),
+               tables_reference = tables_reference_r39, entree = "suivi_generation_reference", nature = "suivi", construction_suivie = NULL))
 }
 # Tous les plans de référence, constructions puis suivis : lus par la production et
 # par le contrôle des références orphelines.
diff --git a/tests/test_reproductibilite.R b/tests/test_reproductibilite.R
index 23960ed8..0bc2d07a 100644
--- a/tests/test_reproductibilite.R
+++ b/tests/test_reproductibilite.R
@@ -20,11 +20,13 @@
 #  jeu_reference_defauts() pour R9 et R22, agregats_reference() pour R13 et R17,
 #  stocks_reference() pour R14, stocks_multi_reference() pour R30 et R34,
 #  multi_reference() pour R31, montants_reference() pour R32 et R33) et plans
-#  de suivi R37 et R38 sur la leur (suivi_reference, #661), aplatis,
+#  de suivi R37 et R38 sur la leur (suivi_reference, #661), R39 sur la sienne
+#  (suivi_generation_reference, #663), aplatis,
 #  aller-retour exact du format,
 #  comparés à leur fichier de tests/reference/ (échec attendu renvoyant à
 #  l'issue de création tant que le fichier n'existe pas, liste
-#  SANS_REFERENCE : vide depuis la création de R37 et R38 (#661) à l'étape (R) de
+#  SANS_REFERENCE : R39, #663, à créer sur visa ; vide auparavant, depuis la
+#  création de R37 et R38 (#661) à l'étape (R) de
 #  B78, sur la CI, exécution 53001681600 sur e99c22f ; vide aussi
 #  auparavant, depuis la création de R36 (#531) à l'étape (R2) de
 #  B76, sur la CI, exécution 52594071559 sur 31342f3 ; vide aussi auparavant,
@@ -399,7 +401,7 @@ unlink(c(script, sortie))
 # Non-régression (#17 ; ADR 0009, points 3.6 à 3.8) : chaque plan de
 # référence sur son entrée (champ `entree`, point 4.1), aplati et comparé à son fichier ;
 # témoins sur des copies temporaires.
-fichier_courant("références de non-régression (ADR 0009) : plans R1 à R36, plans de suivi R37 et R38 (entrée suivi_reference), aller-retour, comparaison aux fichiers")
+fichier_courant("références de non-régression (ADR 0009) : plans R1 à R36, plans de suivi R37 et R38 (entrée suivi_reference) et R39 (entrée suivi_generation_reference), aller-retour, comparaison aux fichiers")
 
 # Chargement par parse(encoding = "UTF-8") : littéraux marqués UTF-8 en
 # toute locale (charger_utf8() d'outils_reference.R, recopié ici).
@@ -499,7 +501,9 @@ DOSSIER_REFERENCES <- file.path(RACINE, "tests", "reference")
 # annotation, (ae)) : suivi d'expérience ; créées à l'étape (R) de B78, sur la CI
 # (exécution 53001681600, sur e99c22f), après deux productions comparées et
 # le visa du mainteneur ; leur boucle suit celle des constructions.
-SANS_REFERENCE <- character(0)
+# R39 (#663, B79, claude/suivi-experience-suites) : suivi sous une table de génération par
+# sexe ; à créer sur la CI, après le visa du mainteneur.
+SANS_REFERENCE <- c(R39 = "#663")
 # Transitions en cours (ADR 0009, point 9.5 et troisième annotation du
 # 19/10/2026 ; #47) : liste unique des changements de résultat annoncés dont
 # les références ne sont pas encore régénérées. Vide hors transition ; le
@@ -2473,7 +2477,7 @@ for (p in plans_reference()) {
   juger_plan(p, g, entree_p)
 }
 # Plans de suivi R37 et R38 (#661 ; ADR 0029, seconde annotation, (ae)), sur leur
-# entrée commune, tirée une fois ; R38 suit l'objet de R25 construit par la boucle
+# entrée commune, et R39 (#663) sur la sienne, chacune tirée une fois ; R38 suit l'objet de R25 construit par la boucle
 # précédente. Contrôles : rejeu depuis la fiche écrite, rapport figé, aplatissement et
 # jetons, aller-retour du format, complétude et invariants de TOLERANCES, puis
 # comparaison au fichier par juger_plan(), comme une construction. Invariant (f) : tout
@@ -2481,14 +2485,15 @@ for (p in plans_reference()) {
 # Ne sont pas repris ici les contrôles propres à une construction (oracle de
 # l'empreinte, chemins lus par le suivi, contenu détaillé du rapport), éprouvés pour un
 # suivi, s'il y a lieu, par les tests unitaires.
-entree_suivi <- entrees_des_plans(plans_suivi_reference())[["suivi_reference"]]
+entrees_suivi <- entrees_des_plans(plans_suivi_reference())
 aplatis_suivi <- list()
 for (p in plans_suivi_reference()) {
   id <- p$identifiant
+  entree_suivi <- entrees_suivi[[p$entree]]
   suivie <- if (!is.null(p$construction_suivie)) objets_b59[[p$construction_suivie]]
   x_s <- suivre_experience(entree_suivi$donnees, entree_suivi$roles, p$plan, tables_reference = tables_du_plan(p), construction = suivie)
   verifier(sprintf("%s : rejouer_fiche() sur la fiche écrite puis relue, identical() hors execution, témoins 10 à 14 et 16 « identique »", id), {
-    r <- rejouer_fiche(entree_suivi$donnees, lire_fiche(ecrire_fiche(x_s$fiche)), tables_reference = tables_du_plan(p), construction = suivie)
+    r <- rejouer_fiche(entree_suivi$donnees, lire_fiche(ecrire_fiche(x_s$fiche)), tables_reference = tables_du_rejeu(p), construction = suivie)
     identical(sans_execution(r$suivi), sans_execution(x_s)) &&
       identical(r$bilan$verdict[10:16], c(rep("identique", 5L), "non v\u00e9rifi\u00e9e", "identique"))
   })
@@ -2525,11 +2530,11 @@ for (p in plans_suivi_reference()) {
   })
   juger_plan(p, g, entree_suivi)
 }
-verifier("plans de suivi : R37 et R38, hors de plans_reference(), nature suivi ; construction suivie prise dans plans_reference(), avant eux dans tous_plans_reference() ; une référence R37.tsv ou R38.tsv n'est pas orpheline", {
+verifier("plans de suivi : R37, R38 et R39, hors de plans_reference(), nature suivi ; construction suivie prise dans plans_reference(), avant eux dans tous_plans_reference() ; une référence R37.tsv ou R38.tsv n'est pas orpheline", {
   s <- plans_suivi_reference(); t <- names(tous_plans_reference())
   d <- tempfile("references_"); dir.create(d); on.exit(unlink(d, recursive = TRUE))
   file.create(file.path(d, c("R37.tsv", "R38.tsv", "R99.tsv")))
-  identical(names(s), c("R37", "R38")) && identical(unname(vapply(s, function(p) p$identifiant, "")), names(s)) &&
+  identical(names(s), c("R37", "R38", "R39")) && identical(unname(vapply(s, function(p) p$identifiant, "")), names(s)) &&
     !any(names(s) %in% names(plans_reference())) && all(vapply(s, function(p) identical(p$nature, "suivi"), NA)) &&
     is.null(s$R37$construction_suivie) && match(s$R38$construction_suivie, t) < match("R38", t) && identical(references_orphelines(d), "R99.tsv")
 })
````

## Message de commit `C`

````
tests: plan de référence R39, suivi sous TGH05 et TGF05, une table par sexe (#663)

Entrée suivi_generation_reference et plan R39 (spécification du 02/01/2027, § 5) ; loi vraie :
coupe 2026 des deux tables embarquées. R39 est dans SANS_REFERENCE : sa comparaison est un
échec attendu tant que tests/reference/R39.tsv n'existe pas ; fichier à créer sur la CI,
après visa.
Dès ce commit, chaque passage de la batterie tire la graine 22 960 000.

Surface d'impact documentaire : liste des références de non-régression (R39).

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01TA5STLuTxNzEmvtJPseUC8
````
