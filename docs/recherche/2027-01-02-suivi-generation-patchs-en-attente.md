# Patchs prêts, non appliqués, de #663 (B79)

> *Versé par la session principale (IA) le 02/01/2027.* Code de `coder-approfondi`, écrit sur `eeea91c7` et **non appliqué** : chacun attend une décision du mainteneur. Ce document évite de le perdre avec le conteneur ; il se supprime une fois les patchs appliqués ou écartés.

| Patch | Objet | Attend | Contrôle |
|---|---|---|---|
| A | sous une table de génération, cellules sans exposition ni décès retirées de `suivi/resultat/cellules` ; table d'exposition en structure seule au rapport | accord du mainteneur | audit conforme |
| B | mention `table_unique_2024` ; à prendre si A n'est pas appliqué | accord du mainteneur | audit conforme |
| B sur A | le même, à prendre après A (seul diffère un nombre de textes attendu dans un test) | accord du mainteneur | audit conforme |
| C | plan de référence R39, dans `SANS_REFERENCE` | visa de R39 ; **dès qu'il est commité, chaque passage de la batterie de reproductibilité tire la graine 22 960 000** | lu, non exécuté, par `audit` |

Application : copier le bloc voulu dans un fichier, puis `git apply --check`, puis `git apply --index`. Messages de commit en fin de document ; remplacer « M13xx, à compléter » par le numéro de la décision.

## Patch `A`

````diff
diff --git a/R/rapport.R b/R/rapport.R
index 4f5fed3b..bfac04f4 100644
--- a/R/rapport.R
+++ b/R/rapport.R
@@ -4225,12 +4225,13 @@ table_colonnes <- function(v, chemin) {
 # l'objet (segments de chemin de la fiche, segments_texte() et
 # joindre_chemin()) : table de lignes chemin | type | longueur | valeurs (les
 # lignes du texte de la grammaire 1, texte_objet()), interrompue par une table
-# de colonnes à chaque data.frame ; structure seule pour CHEMINS_STRUCTURE_SEULE ;
-# racine absente : « absent de l'objet ». `m` : mentions choisies par
+# de colonnes à chaque data.frame ; structure seule pour CHEMINS_STRUCTURE_SEULE
+# et pour les chemins qui nomment `en_structure` (mention de chacun, à la place de
+# structure_seule), propres à l'appelant ; racine absente : « absent de l'objet ». `m` : mentions choisies par
 # ecrire_rapport() (élément de MENTIONS_RAPPORT_PAR_ETAT_DE). `apres` : lignes
 # HTML insérées après la table de colonnes du chemin qui les nomme. Lecture
 # sans dispatch, la même que celle de texte_objet() (#313).
-lignes_racines <- function(x, racines, m, apres = list()) {
+lignes_racines <- function(x, racines, m, apres = list(), en_structure = character(0)) {
   sortie <- character(0)
   en_cours <- character(0)
   fermer <- function() {
@@ -4254,7 +4255,7 @@ lignes_racines <- function(x, racines, m, apres = list()) {
     else vecteur(n, joindre_chemin(chemin, "@noms"))
   }
   structure_seule <- function(v, chemin) {
-    mention <- echapper_html(m[["structure_seule"]])
+    mention <- echapper_html(if (chemin %in% names(en_structure)) en_structure[[chemin]] else m[["structure_seule"]])
     if (is.data.frame(v)) {
       # Lecture sans dispatch (.row_names_info(), attr()), la même que celle du
       # contrôle 6 : une classe de l'entrée définissant dim() ou names() ne
@@ -4276,7 +4277,7 @@ lignes_racines <- function(x, racines, m, apres = list()) {
     # (type_non_canonique, chemin cité), y compris aux chemins que l'empreinte
     # du résultat exclut (fiche/versions, fiche/plateforme...).
     if (classe_bytes(v)) return(vecteur(v, chemin))
-    if (chemin %in% CHEMINS_STRUCTURE_SEULE) return(structure_seule(v, chemin))
+    if (chemin %in% c(CHEMINS_STRUCTURE_SEULE, names(en_structure))) return(structure_seule(v, chemin))
     if (is.null(v)) return(ligne(chemin, "NULL", texte_entier(0L, chemin), ""))
     if (is.data.frame(v)) {
       fermer()
@@ -5025,6 +5026,11 @@ SECTIONS_RAPPORT_SUIVI <- data.frame(
     character(0))),
   stringsAsFactors = FALSE)
 
+# Table citée en structure seule (ADR 0012, point 2.7), en plus de
+# CHEMINS_STRUCTURE_SEULE, sous une table de génération : son volume croît avec la grille
+# (segments, années de naissance, âges, années), non avec la base.
+CHEMIN_STRUCTURE_GENERATION <- "etapes/exposition/resultat/exposition"
+
 # Textes fixes du document, marqués UTF-8 ; noms ASCII. Rédigés par regulatory et
 # actuary (docs/recherche/2026-12-31-suivi-experience-rapport-textes-regulatory.md,
 # § 2) : un texte modifié repasse le contrôle des expressions proscrites
@@ -5155,6 +5161,17 @@ MENTIONS_RAPPORT_SUIVI <- texte_moteur(c(
   exposition_generation = paste(
     "Table de génération : le suivi ajoute l'année de naissance (generation) aux clés de segmentation de cette étape.",
     "Elle ne figure donc pas dans la segmentation du plan."),
+  exposition_generation_structure = paste(
+    "Table de génération : l'exposition est découpée par année de naissance, et etapes/exposition/resultat/exposition",
+    "peut porter beaucoup de lignes sans exposition ni décès, d'autant plus que la période est longue. Cette table est",
+    "donc citée en structure seule (chemin, type et dimension), quelle que soit la taille de la base ; ses valeurs,",
+    "dont les colonnes exposition_jours et sorties_concurrentes, restent dans l'objet. L'exposition centrale et les",
+    "décès de chaque cellule qui a une exposition ou un décès sont dans suivi/resultat/cellules."),
+  structure_seule_generation = "non reproduites (table de génération : voir la mention de cette section)",
+  cellules_generation = paste(
+    "Table de génération : seules figurent ici les cellules qui ont une exposition ou un décès. Les autres lignes de la",
+    "table d'exposition n'ajoutent rien à l'exposition ni aux décès de ce document ; leur nombre n'entre que dans la",
+    "dimension de cette table et dans etapes/exposition/diagnostics/cellules."),
   non_compares_generation = paste(
     "Table de génération : une cellule réunit un âge, une année de naissance et, si l'exposition est découpée par",
     "année, une année civile. generation_hors_table : la table n'a de valeur à aucun âge pour cette année de naissance",
@@ -5425,7 +5442,7 @@ cles_mentions_suivi <- function(x) {
          recouvrement_agregats_sans_annee = declare("mention_agregats_sans_annee"))),
     donnees_recues = si(unite_contrat = avertie && identical(unite, "contrat"),
                         unite_non_determinee = avertie && identical(unite, "non_determinee")),
-    etape_exposition = si(exposition_generation = generation),
+    etape_exposition = si(exposition_generation = generation, exposition_generation_structure = generation),
     comparaison = c(
       "lignes_sens", etats("lignes", "etat", "lignes_", ETATS_LIGNES_SUIVI),
       si(lignes_zone_fermee = "etat_age" %in% lire("suivi", "resultat", "lignes", "regroupement"), intervalle_table_exacte = aucun),
@@ -5439,6 +5456,7 @@ cles_mentions_suivi <- function(x) {
          tests_generation = generation && !is.na(p("hypothese_nulle"))),
       etats("ages", "etat_fluctuation", "ages_", ETATS_FLUCTUATION_SUIVI), si(ages_generation = generation)),
     structure = etats("structure", "etat_construction", "structure_", ETATS_STRUCTURE_SUIVI),
+    cellules = si(cellules_generation = generation),
     limites = c("jugement", "non_produit"))
 }
 
@@ -5463,7 +5481,8 @@ corps_section_suivi <- function(x, k, m, cles) {
   c(if (identical(id, "portee")) c(paragraphe(m[["portee"]]), paragraphe(lu("definition_attendus"))),
     if (!is.null(hypothese) && !is.na(hypothese)) paragraphe(hypothese),
     vapply(cles[[id]], mention, "", USE.NAMES = FALSE),
-    lignes_racines(x, racines, m))
+    lignes_racines(x, racines, m, en_structure = if (identical(lu("axe_table"), "generation"))
+      stats::setNames(m[["structure_seule_generation"]], CHEMIN_STRUCTURE_GENERATION)))
 }
 
 # Rapport figé de l'objet `suivi` x, appelé par ecrire_rapport() : contrôles
diff --git a/R/validation.R b/R/validation.R
index 80e7f953..14c89118 100644
--- a/R/validation.R
+++ b/R/validation.R
@@ -7665,7 +7665,8 @@ observations_generation <- function(observations) {
 # portefeuille, et non avec ses seuls âges observés. Ces lignes restent en majorité
 # sans exposition sur une longue période découpée par année : la table d'exposition
 # croise les âges de chaque génération avec toutes les années, alors qu'une génération
-# n'a que deux âges par année civile. Elles sont gardées, à l'état sans_exposition.
+# n'a que deux âges par année civile. calculer_suivi() les garde pour tous ses calculs,
+# à l'état sans_exposition, et ne les restitue pas.
 # Ordre : segment (clés de segmentation, dans l'ordre de la table d'exposition), âge,
 # année, génération. Rend les éléments `cellules` et `segment` de grille_plage(), plus
 # la colonne `generation`.
@@ -8290,6 +8291,13 @@ calculer_suivi <- function(exposition, segmentation, par_annee, convention, unit
                if (!identical(suivi$recouvrement, "aucun")) "lignes/bornes", if (!is.null(sans_test)) "ages/fluctuation")
   statuts <- STATUTS_SUIVI[!(STATUTS_SUIVI$grandeur %in% absents), ]
   rownames(statuts) <- NULL
+  # Sous une table de génération, les cellules sans exposition ni décès, hors de
+  # l'identité, ne sont pas restituées ; ôtées après tout calcul, pour qu'une année sans
+  # exposition garde ses lignes. La table de l'étape `exposition` les porte toutes.
+  if (generation) {
+    cel <- cel[cel$etat != "sans_exposition", , drop = FALSE]
+    rownames(cel) <- NULL
+  }
   definition <- DEFINITION_ATTENDUS_SUIVI
   if (generation) {
     statuts$statut[match(names(STATUTS_GENERATION_SUIVI), statuts$grandeur)] <- unname(STATUTS_GENERATION_SUIVI)
diff --git a/tests/concordance_attente.csv b/tests/concordance_attente.csv
index 53b6f81c..1f3fe5fc 100644
--- a/tests/concordance_attente.csv
+++ b/tests/concordance_attente.csv
@@ -17,6 +17,7 @@ entree,fonctions-construire-table:exposition_generation_suivi,#663,"étape expos
 entree,fonctions-validation:COMPLEMENT_ATTENDUS_GENERATION,#663,"phrase ajoutée à la définition des attendus sous une table de génération ; documentée par docwriter à l'étape (4) de B79"
 entree,fonctions-validation:STATUTS_GENERATION_SUIVI,#663,"statuts ages et tests du suivi sous une table de génération ; documentée par docwriter à l'étape (4) de B79"
 entree,fonctions-validation:HYPOTHESE_TESTS_GENERATION_SUIVI,#663,"hypothèse des tests du suivi sous une table de génération ; documentée par docwriter à l'étape (4) de B79"
+entree,fonctions-rapport:CHEMIN_STRUCTURE_GENERATION,#663,"table d'exposition citée en structure seule par le rapport d'un suivi sous une table de génération ; documentée par docwriter à l'étape (4) de B79"
 entree,fonctions-validation:forme_cle_suivi,#663,"forme d'un paramètre de clé du plan de suivi : une clé, ou une par sexe ; documentée par docwriter à l'étape (4) de B79"
 entree,fonctions-validation:ranger_cles_suivi,#663,"clés par sexe dans l'ordre de MODALITES_SEXE ; documentée par docwriter à l'étape (4) de B79"
 entree,fonctions-validation:controler_table_suivie,#663,"contrôle d'une table suivie ou avant marge : axe, modalités de sexe ; documentée par docwriter à l'étape (4) de B79"
diff --git a/tests/unitaires/test_rapport_suivi.R b/tests/unitaires/test_rapport_suivi.R
index fefe45c3..fd4c1584 100644
--- a/tests/unitaires/test_rapport_suivi.R
+++ b/tests/unitaires/test_rapport_suivi.R
@@ -304,7 +304,8 @@ verifier("mentions affichées (valeur calculée à la main), section par section
   sections("lignes", "donnees_recues", character(0))
   # Table de génération, une section par mention ; rien sous une autre table (VUES, plus bas).
   sections("generation", "table_suivie", c("table_reference", "table_embarquee", "table_generation", "table_par_sexe", "marge_sans_marge"))
-  sections("generation", "etape_exposition", "exposition_generation")
+  sections("generation", "etape_exposition", c("exposition_generation", "exposition_generation_structure"))
+  sections("generation", "cellules", "cellules_generation")
   sections("generation", "non_compares", c("non_compares_lecture", "non_compares_generation", "lignes_exclues"))
   sections("generation", "tests", c(NA, "tests_produite", "tests_generation", "ages_produite", "ages_generation"))
   sections("generation_marge", "tests", c(NA, "tests_produite", "tests_table_avant_marge", "tests_generation", "ages_produite", "ages_table_non_testee",
@@ -333,12 +334,13 @@ verifier("textes lus dans l'objet : définition des attendus sous portee ; hypot
 VUES <- lapply(stats::setNames(names(CAS), names(CAS)), function(cas) unlist(lapply(IDS, affichees, cas = cas)))
 verifier("chaque mention paraît dans un cas au moins, et une fois au plus par document", {
   vues <- unique(unlist(VUES))
-  # Hors des paragraphes du corps : titre, et fins des deux mentions en deux morceaux.
-  jamais <- setdiff(names(M_), c(vues, "titre_document", "selection_fin", "lecture_7_fin"))
-  tous(toutes = if (length(jamais)) jamais else TRUE, nombre = length(M_) == 76L, une_fois = !any(vapply(VUES, function(v) anyDuplicated(v[!is.na(v)]) > 0L, NA)))
+  # Hors des paragraphes du corps : titre, et fins des deux mentions en deux morceaux ; cellule d'un tableau.
+  jamais <- setdiff(names(M_), c(vues, "structure_seule_generation", "titre_document", "selection_fin", "lecture_7_fin"))
+  tous(toutes = if (length(jamais)) jamais else TRUE, nombre = length(M_) == 79L, une_fois = !any(vapply(VUES, function(v) anyDuplicated(v[!is.na(v)]) > 0L, NA)))
 })
 verifier("mentions d'une table de génération : toutes, et elles seules, sous axe_table = generation (tests_generation si des tests sont produits) ; table_par_sexe si deux clés ; aucune ailleurs", {
-  g <- c("table_generation", "exposition_generation", "non_compares_generation", "tests_generation", "ages_generation")
+  g <- c("table_generation", "exposition_generation", "non_compares_generation", "tests_generation", "ages_generation",
+         "exposition_generation_structure", "cellules_generation")
   e <- vapply(names(CAS), function(n) {
     p <- CAS[[n]]$suivi$parametres
     attendues <- c(if (p$axe_table == "generation") setdiff(g, if (is.na(p$hypothese_nulle)) "tests_generation"), if (length(p$cle) == 2L) "table_par_sexe")
@@ -348,6 +350,20 @@ verifier("mentions d'une table de génération : toutes, et elles seules, sous a
        autres = !any(vapply(L_[setdiff(names(CAS), c("generation", "generation_marge", "generation_inconnu", "generation_ensemble", "par_sexe_marge"))],
                             function(l) any(grepl("Table de génération", l, fixed = TRUE)), NA)))
 })
+verifier("table d'exposition : structure seule sous une table de génération, chemin, type et dimension cités, aucune valeur ; en entier sous toute autre table ; cellules rendues en entier", {
+  chemin <- "etapes/exposition/resultat/exposition"
+  titre <- paste0("<caption><code>", chemin, "</code>")
+  e <- vapply(names(CAS), function(n) {
+    s <- section(L_[[n]], "etape_exposition"); d <- CAS[[n]]$etapes$exposition$resultat$exposition
+    seule <- sum(startsWith(s, paste0("<tr><td>", chemin, "</td><td>data.frame</td><td>", nrow(d), "</td><td>non reproduites (table de génération : voir la mention de cette section) ; colonnes : "))) == 1L
+    entiere <- sum(startsWith(s, paste0(titre, " : data.frame ; lignes : ", nrow(d), " ;"))) == 1L
+    c_ <- paste0("<caption><code>suivi/resultat/cellules</code> : data.frame ; lignes : ", nrow(CAS[[n]]$suivi$resultat$cellules), " ;")
+    croit <- any(startsWith(s, paste0("<tr><td>", chemin, "</td>")) & grepl("volume croissant avec la base", s, fixed = TRUE))
+    !croit && identical(c(seule, entiere), if (CAS[[n]]$suivi$parametres$axe_table == "generation") c(TRUE, FALSE) else c(FALSE, TRUE)) &&
+      sum(startsWith(section(L_[[n]], "cellules"), c_)) == 1L
+  }, NA)
+  if (all(e)) TRUE else names(CAS)[!e]
+})
 verifier("table_par_sexe, marge sur un seul sexe : la mention renvoie à suivi_table_avec_marge, qui cite dans le rapport la seule table modifiée, et son sexe", {
   a <- section(L_$par_sexe_marge, "avertissements")
   m <- texte_code(CAS$par_sexe_marge, "suivi_table_avec_marge")
diff --git a/tests/unitaires/test_suivi.R b/tests/unitaires/test_suivi.R
index cc980821..7048e663 100644
--- a/tests/unitaires/test_suivi.R
+++ b/tests/unitaires/test_suivi.R
@@ -1583,6 +1583,28 @@ verifier("table de génération avec marge : table avant marge de mêmes génér
        axe = controle(refus_de(suivre_g(list(tv = TG, av = T_HF), p)), "avant_marge_discordante", fragment = "une seule des deux"))
 })
 
+verifier("cellules restituées sous une table de génération (#663) : celles qui ont une exposition ou un décès, comptées comme reçues ; table d'exposition entière dans l'objet ; une année sans exposition garde ses lignes ; sous une table du moment, l'état sans_exposition reste", {
+  ex <- S_G$etapes$exposition$resultat$exposition
+  vide <- ex$exposition_centrale == 0 & ex$evenements == 0
+  c_ <- S_G$suivi$resultat$cellules
+  recues <- function(x) { i <- x$suivi$diagnostics$identite; i$recus[i$grandeur == "cellules"] }
+  cle <- function(d) paste(d$sexe, d$generation, d$age, d$annee, d$exposition_centrale, d$evenements)
+  # Entrées au plus tôt le 01/01/2021 : aucune exposition en 2020. Décès un 1er janvier, seul dans sa cellule : sans exposition.
+  d <- JEU_L[JEU_L$sexe == "H" & JEU_L$date_entree >= D_("2021-01-01"), names(JEU_L) != "groupe"]
+  d <- rbind(JEU_L[JEU_L$sexe == "H" & JEU_L$date_entree < D_("2021-01-01") & is.na(JEU_L$date_sortie), names(JEU_L) != "groupe"], d)
+  d$date_entree <- pmax(d$date_entree, D_("2021-01-01"))
+  d <- rbind(d, transform(d[1L, ], id_contrat = 1e6, id_tete = 1e6, date_naissance = D_("1925-07-01"), date_sortie = D_("2022-01-01"), cause_sortie = "deces"))
+  s <- suivre_g(donnees = d)
+  annees <- lignes_de(s, "annee")
+  cs <- s$suivi$resultat$cellules
+  m <- suivre_g(list(tv = T_HF))$suivi$resultat$cellules
+  tous(exposees = !any(c_$etat == "sans_exposition") && identical(as.numeric(nrow(c_)), recues(S_G)) && setequal(cle(c_), cle(ex[!vide, ])),
+       rangs = identical(rownames(c_), as.character(seq_len(nrow(c_)))), entiere = sum(vide) > 100L && identical(nrow(ex), S_G$etapes$exposition$diagnostics$cellules),
+       annee_vide = identical(annees$annee, 2020:2023) && identical(annees$etat[1:2], c("aucune_cellule_comparee", "produite")),
+       deces_seul = identical(cs$etat[cs$exposition_centrale == 0], "evenement_sans_exposition"),
+       moment = any(m$etat == "sans_exposition"))
+})
+
 # --- J. une table par sexe, table de génération « ensemble » (#663 ; points 2.1 et 3) ----------
 
 # Plan sous une table par sexe, clés h et f ; `avant` : clés des tables avant marge.
````

## Patch `B`

````diff
diff --git a/R/rapport.R b/R/rapport.R
index 4f5fed3b..25f05bed 100644
--- a/R/rapport.R
+++ b/R/rapport.R
@@ -5111,6 +5111,16 @@ MENTIONS_RAPPORT_SUIVI <- texte_moteur(c(
     "Table de statut embarquee (fiche/tables_reference) : transcription du package, lue sans décalage d'âge. Si",
     "des décalages d'âge sont appliqués à l'emploi (Code des assurances, A132-18, huitième alinéa), les taux",
     "lus ici ne sont pas ceux qui sont employés."),
+  # Table embarquée de règle propre table_unique seulement (#663 ; texte de regulatory,
+  # 02/01/2027 ; aucun texte réglementaire n'exige ce rappel).
+  table_unique_2024 = paste(
+    "Table embarquée « Table unique 2024 » (fiche/tables_reference) : table unique pour tous les assurés, annexée à",
+    "l'article A132-18-1 du Code des assurances (arrêté du 18 novembre 2024, JO n° 276 du 22 novembre 2024, texte 17).",
+    "Selon cet article, les tarifs des contrats conclus dans les",
+    "conditions prévues à l'article L. 911-1 du code de la sécurité sociale peuvent être établis d'après cette table ;",
+    "les articles A223-8-1 du code de la mutualité et A932-3-12 du code de la sécurité sociale y renvoient pour les",
+    "tarifs des mêmes contrats. Aucun article de cet arrêté n'emploie le mot « homologation » ni ne traite du suivi",
+    "d'expérience. L'outil ne vérifie pas que le portefeuille suivi relève de ces contrats."),
   table_synthetique = paste(
     "Table de statut synthetique (fiche/tables_reference) : table simulée, non homologuée, restituée comme telle."),
   table_code_manquant = paste(
@@ -5398,6 +5408,9 @@ cles_mentions_suivi <- function(x) {
   generation <- identical(p("axe_table"), "generation")
   code <- lire("fiche", "construction_suivie", "empreintes", "code")
   statuts <- vapply(lire("fiche", "tables_reference"), function(t) lire_champ(t, "statut"), "")
+  # Règle propre lue sur le nom et le statut de chaque élément de fiche/tables_reference.
+  regles <- vapply(lire("fiche", "tables_reference"), function(t)
+    regle_comparaison_table(structure(list(), nom = lire_champ(t, "nom"), statut = lire_champ(t, "statut"))), "")
   unite <- lire("fiche", "unite_observation")
   avertie <- !is.na(lire("fiche", "avertissement_unite"))
   best_estimate <- declare("mention_best_estimate")
@@ -5409,7 +5422,7 @@ cles_mentions_suivi <- function(x) {
       cles_etats_suivi("table_", p("origine"), ORIGINES_TABLE_SUIVIE),
       # Statuts des tables de l'origine « reference » ; aucun sous « construction ».
       if (length(statuts)) cles_etats_suivi("table_", unname(statuts), rev(STATUTS_TABLE)),
-      si(table_generation = generation, table_par_sexe = length(p("cle")) == 2L,
+      si(table_unique_2024 = any(regles %in% "table_unique"), table_generation = generation, table_par_sexe = length(p("cle")) == 2L,
          table_code_manquant = construction && is.na(code)),
       cles_etats_suivi("marge_", p("marge"), MARGES_TABLE_SUIVIE),
       si(marge_avant_inconnue = avec_marge && !avant, marge_neutre = identical(p("marge"), "sans_marge") && avant,
diff --git a/tests/unitaires/test_rapport_suivi.R b/tests/unitaires/test_rapport_suivi.R
index fefe45c3..db94790b 100644
--- a/tests/unitaires/test_rapport_suivi.R
+++ b/tests/unitaires/test_rapport_suivi.R
@@ -311,7 +311,7 @@ verifier("mentions affichées (valeur calculée à la main), section par section
                                           "ages_generation"))
   sections("generation_marge", "non_compares", c("non_compares_lecture", "non_compares_generation", "non_compares_deux_tables", "lignes_exclues"))
   sections("generation_inconnu", "tests", c("tests_recouvrement_inconnu", "ages_table_non_testee", "ages_generation"))
-  sections("generation_ensemble", "table_suivie", c("table_reference", "table_embarquee", "table_generation", "marge_sans_marge", "table_sans_sexe"))
+  sections("generation_ensemble", "table_suivie", c("table_reference", "table_embarquee", "table_unique_2024", "table_generation", "marge_sans_marge", "table_sans_sexe"))
   sections("par_sexe_marge", "table_suivie", c("table_reference", "table_importee", "table_embarquee", "table_generation", "table_par_sexe", "marge_avec_marge"))
   sections("par_sexe", "table_suivie", c("table_reference", "table_importee", "table_par_sexe", "marge_sans_marge"))
   sections("neutre", "table_suivie", c("table_construction", "marge_sans_marge", "marge_neutre"))
@@ -335,7 +335,7 @@ verifier("chaque mention paraît dans un cas au moins, et une fois au plus par d
   vues <- unique(unlist(VUES))
   # Hors des paragraphes du corps : titre, et fins des deux mentions en deux morceaux.
   jamais <- setdiff(names(M_), c(vues, "titre_document", "selection_fin", "lecture_7_fin"))
-  tous(toutes = if (length(jamais)) jamais else TRUE, nombre = length(M_) == 76L, une_fois = !any(vapply(VUES, function(v) anyDuplicated(v[!is.na(v)]) > 0L, NA)))
+  tous(toutes = if (length(jamais)) jamais else TRUE, nombre = length(M_) == 77L, une_fois = !any(vapply(VUES, function(v) anyDuplicated(v[!is.na(v)]) > 0L, NA)))
 })
 verifier("mentions d'une table de génération : toutes, et elles seules, sous axe_table = generation (tests_generation si des tests sont produits) ; table_par_sexe si deux clés ; aucune ailleurs", {
   g <- c("table_generation", "exposition_generation", "non_compares_generation", "tests_generation", "ages_generation")
@@ -348,6 +348,16 @@ verifier("mentions d'une table de génération : toutes, et elles seules, sous a
        autres = !any(vapply(L_[setdiff(names(CAS), c("generation", "generation_marge", "generation_inconnu", "generation_ensemble", "par_sexe_marge"))],
                             function(l) any(grepl("Table de génération", l, fixed = TRUE)), NA)))
 })
+verifier("table_unique_2024 : sous la table embarquée de ce nom seulement ; ni sous une autre table embarquée, ni sous ses valeurs en table importée", {
+  importee <- suivre(donnees = JEU_L, roles = ROLES_L, tables = list(tv = table_reference(as.data.frame(table_embarquee("Table unique 2024")), "u", "importee", "jeu")))
+  oui <- vapply(VUES, function(v) "table_unique_2024" %in% v, NA)
+  tu <- table_embarquee("Table unique 2024"); d <- as.data.frame(tu); d$qx <- 0.9 * d$qx
+  avant <- suivre(plan_suivi(marge = "avec_marge", avant_marge = "av"), JEU_L, ROLES_L, list(tv = table_reference(d, "m", "importee", "jeu"), av = tu))
+  tous(une = identical(names(CAS)[oui], "generation_ensemble"), autres = all(c("embarquee", "generation") %in% names(CAS)),
+       avant_seule = sum(startsWith(section(lignes_html(ecrire_rapport(avant)), "table_suivie"), "<p>Table embarquée « Table unique 2024 » (fiche/tables_reference) :")) == 1L,
+       importee = !any(grepl("A132-18-1", lignes_html(ecrire_rapport(importee)), fixed = TRUE)),
+       citee = sum(grepl("A132-18-1", L_$generation_ensemble, fixed = TRUE)) == 1L)
+})
 verifier("table_par_sexe, marge sur un seul sexe : la mention renvoie à suivi_table_avec_marge, qui cite dans le rapport la seule table modifiée, et son sexe", {
   a <- section(L_$par_sexe_marge, "avertissements")
   m <- texte_code(CAS$par_sexe_marge, "suivi_table_avec_marge")
````

## Patch `B-sur-A`

````diff
diff --git a/R/rapport.R b/R/rapport.R
index bfac04f4..c5563909 100644
--- a/R/rapport.R
+++ b/R/rapport.R
@@ -5117,6 +5117,16 @@ MENTIONS_RAPPORT_SUIVI <- texte_moteur(c(
     "Table de statut embarquee (fiche/tables_reference) : transcription du package, lue sans décalage d'âge. Si",
     "des décalages d'âge sont appliqués à l'emploi (Code des assurances, A132-18, huitième alinéa), les taux",
     "lus ici ne sont pas ceux qui sont employés."),
+  # Table embarquée de règle propre table_unique seulement (#663 ; texte de regulatory,
+  # 02/01/2027 ; aucun texte réglementaire n'exige ce rappel).
+  table_unique_2024 = paste(
+    "Table embarquée « Table unique 2024 » (fiche/tables_reference) : table unique pour tous les assurés, annexée à",
+    "l'article A132-18-1 du Code des assurances (arrêté du 18 novembre 2024, JO n° 276 du 22 novembre 2024, texte 17).",
+    "Selon cet article, les tarifs des contrats conclus dans les",
+    "conditions prévues à l'article L. 911-1 du code de la sécurité sociale peuvent être établis d'après cette table ;",
+    "les articles A223-8-1 du code de la mutualité et A932-3-12 du code de la sécurité sociale y renvoient pour les",
+    "tarifs des mêmes contrats. Aucun article de cet arrêté n'emploie le mot « homologation » ni ne traite du suivi",
+    "d'expérience. L'outil ne vérifie pas que le portefeuille suivi relève de ces contrats."),
   table_synthetique = paste(
     "Table de statut synthetique (fiche/tables_reference) : table simulée, non homologuée, restituée comme telle."),
   table_code_manquant = paste(
@@ -5415,6 +5425,9 @@ cles_mentions_suivi <- function(x) {
   generation <- identical(p("axe_table"), "generation")
   code <- lire("fiche", "construction_suivie", "empreintes", "code")
   statuts <- vapply(lire("fiche", "tables_reference"), function(t) lire_champ(t, "statut"), "")
+  # Règle propre lue sur le nom et le statut de chaque élément de fiche/tables_reference.
+  regles <- vapply(lire("fiche", "tables_reference"), function(t)
+    regle_comparaison_table(structure(list(), nom = lire_champ(t, "nom"), statut = lire_champ(t, "statut"))), "")
   unite <- lire("fiche", "unite_observation")
   avertie <- !is.na(lire("fiche", "avertissement_unite"))
   best_estimate <- declare("mention_best_estimate")
@@ -5426,7 +5439,7 @@ cles_mentions_suivi <- function(x) {
       cles_etats_suivi("table_", p("origine"), ORIGINES_TABLE_SUIVIE),
       # Statuts des tables de l'origine « reference » ; aucun sous « construction ».
       if (length(statuts)) cles_etats_suivi("table_", unname(statuts), rev(STATUTS_TABLE)),
-      si(table_generation = generation, table_par_sexe = length(p("cle")) == 2L,
+      si(table_unique_2024 = any(regles %in% "table_unique"), table_generation = generation, table_par_sexe = length(p("cle")) == 2L,
          table_code_manquant = construction && is.na(code)),
       cles_etats_suivi("marge_", p("marge"), MARGES_TABLE_SUIVIE),
       si(marge_avant_inconnue = avec_marge && !avant, marge_neutre = identical(p("marge"), "sans_marge") && avant,
diff --git a/tests/unitaires/test_rapport_suivi.R b/tests/unitaires/test_rapport_suivi.R
index fd4c1584..795698ab 100644
--- a/tests/unitaires/test_rapport_suivi.R
+++ b/tests/unitaires/test_rapport_suivi.R
@@ -312,7 +312,7 @@ verifier("mentions affichées (valeur calculée à la main), section par section
                                           "ages_generation"))
   sections("generation_marge", "non_compares", c("non_compares_lecture", "non_compares_generation", "non_compares_deux_tables", "lignes_exclues"))
   sections("generation_inconnu", "tests", c("tests_recouvrement_inconnu", "ages_table_non_testee", "ages_generation"))
-  sections("generation_ensemble", "table_suivie", c("table_reference", "table_embarquee", "table_generation", "marge_sans_marge", "table_sans_sexe"))
+  sections("generation_ensemble", "table_suivie", c("table_reference", "table_embarquee", "table_unique_2024", "table_generation", "marge_sans_marge", "table_sans_sexe"))
   sections("par_sexe_marge", "table_suivie", c("table_reference", "table_importee", "table_embarquee", "table_generation", "table_par_sexe", "marge_avec_marge"))
   sections("par_sexe", "table_suivie", c("table_reference", "table_importee", "table_par_sexe", "marge_sans_marge"))
   sections("neutre", "table_suivie", c("table_construction", "marge_sans_marge", "marge_neutre"))
@@ -336,7 +336,7 @@ verifier("chaque mention paraît dans un cas au moins, et une fois au plus par d
   vues <- unique(unlist(VUES))
   # Hors des paragraphes du corps : titre, et fins des deux mentions en deux morceaux ; cellule d'un tableau.
   jamais <- setdiff(names(M_), c(vues, "structure_seule_generation", "titre_document", "selection_fin", "lecture_7_fin"))
-  tous(toutes = if (length(jamais)) jamais else TRUE, nombre = length(M_) == 79L, une_fois = !any(vapply(VUES, function(v) anyDuplicated(v[!is.na(v)]) > 0L, NA)))
+  tous(toutes = if (length(jamais)) jamais else TRUE, nombre = length(M_) == 80L, une_fois = !any(vapply(VUES, function(v) anyDuplicated(v[!is.na(v)]) > 0L, NA)))
 })
 verifier("mentions d'une table de génération : toutes, et elles seules, sous axe_table = generation (tests_generation si des tests sont produits) ; table_par_sexe si deux clés ; aucune ailleurs", {
   g <- c("table_generation", "exposition_generation", "non_compares_generation", "tests_generation", "ages_generation",
@@ -364,6 +364,16 @@ verifier("table d'exposition : structure seule sous une table de génération, c
   }, NA)
   if (all(e)) TRUE else names(CAS)[!e]
 })
+verifier("table_unique_2024 : sous la table embarquée de ce nom seulement ; ni sous une autre table embarquée, ni sous ses valeurs en table importée", {
+  importee <- suivre(donnees = JEU_L, roles = ROLES_L, tables = list(tv = table_reference(as.data.frame(table_embarquee("Table unique 2024")), "u", "importee", "jeu")))
+  oui <- vapply(VUES, function(v) "table_unique_2024" %in% v, NA)
+  tu <- table_embarquee("Table unique 2024"); d <- as.data.frame(tu); d$qx <- 0.9 * d$qx
+  avant <- suivre(plan_suivi(marge = "avec_marge", avant_marge = "av"), JEU_L, ROLES_L, list(tv = table_reference(d, "m", "importee", "jeu"), av = tu))
+  tous(une = identical(names(CAS)[oui], "generation_ensemble"), autres = all(c("embarquee", "generation") %in% names(CAS)),
+       avant_seule = sum(startsWith(section(lignes_html(ecrire_rapport(avant)), "table_suivie"), "<p>Table embarquée « Table unique 2024 » (fiche/tables_reference) :")) == 1L,
+       importee = !any(grepl("A132-18-1", lignes_html(ecrire_rapport(importee)), fixed = TRUE)),
+       citee = sum(grepl("A132-18-1", L_$generation_ensemble, fixed = TRUE)) == 1L)
+})
 verifier("table_par_sexe, marge sur un seul sexe : la mention renvoie à suivi_table_avec_marge, qui cite dans le rapport la seule table modifiée, et son sexe", {
   a <- section(L_$par_sexe_marge, "avertissements")
   m <- texte_code(CAS$par_sexe_marge, "suivi_table_avec_marge")
````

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

## Message de commit `A`

````
moteur: rapport de suivi sous une table de génération, cellules vides non restituées, table d'exposition en structure seule (#663)

Sous une table de génération seulement (décision du mainteneur : M13xx, à compléter) :
- suivi/resultat/cellules ne porte que les cellules qui ont une exposition ou un décès.
  Elles sont ôtées après tout calcul : ôtées avant, elles feraient perdre la ligne d'une
  année sans exposition. Le reste de suivi est identical() ;
- le rapport cite etapes/exposition/resultat/exposition en structure seule ; l'objet la
  garde entière ; la cellule du tableau renvoie à la mention de la section, et non au
  volume qui croît avec la base ;
- mentions exposition_generation_structure et cellules_generation.

Mesure, 3·10⁶ têtes, 10 segments, 30 ans : 1 152 180 cellules -> 74 287 ; rapport
354,7 Mo -> 16,0 Mo.

Effet sur R1 à R38 : aucun ; aucune ne suit une table de génération.

Batteries, avec ce patch et la mention table_unique_2024 : six fichiers unitaires, 756
tests, 0 échec ; reproductibilité, 1 204 tests, 0 échec, 0 attendu ; concordance --strict, 1 097 tests, 0 échec, 23
attendus.

Audit de l'étape : conforme ; fond validé par actuary,
textes visés par regulatory.

Surface d'impact documentaire : cellules du suivi (état sans_exposition), rapport figé
(tables en structure seule, deux mentions et un texte de cellule, 76 textes -> 79), constante
CHEMIN_STRUCTURE_GENERATION, argument en_structure de lignes_racines().

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01TA5STLuTxNzEmvtJPseUC8
````

## Message de commit `B`

````
moteur: rapport de suivi, mention du champ de la table unique 2024 (#663)

Mention table_unique_2024, après table_embarquee, pour la seule table embarquée de règle
propre table_unique (décision du mainteneur : M13xx, à compléter). Texte de regulatory,
visa du 02/01/2027, § 3, dont le début nomme désormais la table, qui peut être la seule
table avant marge ; aucun texte n'exige ce rappel.

Audit de l'étape : conforme, réserves mineures (reprise faite) ; fond validé par actuary,
textes visés par regulatory.

Effet sur R1 à R38 : aucun ; aucune ne suit cette table.

Surface d'impact documentaire : mentions du rapport de suivi (un texte de plus).

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01TA5STLuTxNzEmvtJPseUC8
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
