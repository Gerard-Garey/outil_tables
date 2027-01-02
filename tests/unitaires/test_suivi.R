# -----------------------------------------------------------------------------
#  tests/unitaires/test_suivi.R : suivi d'expérience, suivre_experience()
#  (E2.18 ; issue #658 ; ADR 0029 et son annotation du 30/12/2026) : entrée de la
#  table suivie (objet table_reference ou objet construction), plan de suivi,
#  cellules non comparées, recouvrement, refus, avertissements, objet et fiche
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : états, décomptes par motif, identité, motifs et
#    modules des refus, codes d'avertissement, relevé figé des formes ;
#  - identité exacte (identical()) : étapes, attendus et états contre
#    construire_table() (étape validation, relation independante) dans le cas
#    commun, rejeu depuis le plan de la fiche, neutralité des déclarations.
#  Jeux : agrégats écrits à la main ; un jeu en lignes simulé (graine 22710300).
#  Tests du suivi (#660) : p recalculées sur le même flux, sous la graine du plan ;
#  version courte du constat de niveau (graines : GRAINE_COURTE et suivantes).
#  Contre-vérification (#662) : relevé de survival::pyears() et stats::poisson.test(),
#  tests/contre_verification/valeurs_suivi_pyears.csv, lu sans employer survival.
# -----------------------------------------------------------------------------

D_ <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
erreur_de <- function(expr) tryCatch({ force(expr); NULL }, error = function(e) e)
controle <- function(r, motif, module = "suivi", fragment = NULL) {
  if (is.null(r)) return("aucun refus levé")
  if (!identical(r$module, module)) return(sprintf("module « %s » (motif %s)", r$module, r$motif))
  if (!identical(r$motif, motif)) return(sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  if (!is.null(fragment) && !all(vapply(fragment, grepl, NA, conditionMessage(r), fixed = TRUE)))
    return(sprintf("message « %s »", conditionMessage(r)))
  TRUE
}
tous <- function(...) {
  l <- list(...)
  ko <- !vapply(l, isTRUE, NA)
  if (any(ko)) paste(names(l)[ko], vapply(l[ko], function(v) paste(format(v), collapse = " "), ""), sep = " : ", collapse = " ; ")
  else TRUE
}
# Liste `l` dont les éléments aux chemins « a/b » sont remplacés ; retirer() en
# retire un.
poser <- function(l, chemin, valeur) {
  s <- strsplit(chemin, "/", fixed = TRUE)[[1L]]
  l[s[1L]] <- list(if (length(s) == 1L) valeur else poser(l[[s[1L]]], paste(s[-1L], collapse = "/"), valeur))
  l
}
retirer <- function(l, chemin) {
  s <- strsplit(chemin, "/", fixed = TRUE)[[1L]]
  if (length(s) == 1L) l[names(l) != s] else { l[[s[1L]]] <- retirer(l[[s[1L]]], paste(s[-1L], collapse = "/")); l }
}
texte_code <- function(x, code) { a <- x$avertissements; a$message[a$code == code] }
codes <- function(x) { a <- x$avertissements; a$code[a$etape == "suivi"] }
nombre <- function(x, code) { a <- x$avertissements; a$nombre[a$code == code] }

# --- jeux, tables et plans ------------------------------------------------------------

VIDE <- D_(character(0))
# Un plan de suivi complet ; `...` : couples chemin = valeur remplacés.
plan_suivi <- function(origine = "reference", recouvrement = "aucun", debut = "2020-01-01", fin = "2023-12-31", delai = 90,
                       segmentation = "sexe", par_annee = FALSE, marge = "sans_marge", avant_marge = character(0), ...) {
  reference <- origine == "reference"
  p <- list(
    transition = list(depart = "vivant", arrivee = "deces"), periode = list(debut = D_(debut), fin = D_(fin)),
    delai_declaration = delai, segmentation = segmentation,
    etapes = list(donnees = list(exclusions = character(0)),
                  exposition = list(convention = "dernier_anniversaire", par_annee = par_annee)),
    suivi = list(table = if (reference) list(origine = origine, cle = "tv", avant_marge = avant_marge, marge = marge)
                         else list(origine = origine),
                 recouvrement = recouvrement, tranches_age = c(0, 50)),
    declarations = c(list(usage_suivi = character(0), date_extraction = VIDE, date_certification = VIDE,
                          echeance_validite = VIDE),
                     if (reference) list(periode_construction = list(debut = VIDE, fin = VIDE)),
                     list(statistiques_demandees = character(0), changement_selection = character(0))))
  if (recouvrement == "aucun") p$suivi$niveau <- 0.95
  if (recouvrement == "aucun" && (!reference || marge != "avec_marge" || length(avant_marge))) {
    p$graine <- 22710301L
    p$suivi$replications <- 99
  }
  v <- list(...)
  for (n in names(v)) p <- poser(p, n, v[[n]])
  p
}
table_ <- function(age, qx, sexe = "H", nom = "t") table_reference(data.frame(age = age, sexe = sexe, qx = qx), nom, "importee",
                                                                "valeurs écrites dans tests/unitaires/test_suivi.R")
ROLES_A <- c(sexe = "sexe", age = "age", evenements = "evenements", exposition_centrale = "exposition_centrale")
ROLES_M <- c(ROLES_A, exposition_initiale = "exposition_initiale")
# Un jeu qui prend tous les états : table de 60 à 65 ans. À 65 ans, des décès sans
# exposition centrale, admis par la recette car l'exposition initiale est positive.
JEU_M <- data.frame(sexe = "H", age = c(59, 60, 61, 62, 63, 64, 65),
                    exposition_centrale = c(10, 100, 5, 20, 20, 0, 0), evenements = c(1, 8, 2, 0, 1, 0, 3))
JEU_M$exposition_initiale <- JEU_M$exposition_centrale + JEU_M$evenements
Q_M <- c(0.1, 1, 0, 0, 0.2, 1)
T_M <- table_(60:65, Q_M)
T_AV <- table_(60:65, replace(Q_M, 2L, 0.5), nom = "avant")
suivre <- function(plan = plan_suivi(), donnees = JEU_M, roles = if ("exposition_initiale" %in% names(donnees)) ROLES_M else ROLES_A,
                   tables = list(tv = T_M), ...)
  suivre_experience(donnees, roles, plan, tables_reference = tables, ...)

# Agrégats des deux sexes et constructions (plan de forme de test_marge.R).
AGES <- 40:95
mu_vrai <- function(x, f) f * (2e-4 + 2.5e-5 * 1.1^x)
EC <- round(2000 * exp(-0.03 * (AGES - 40)), 3)
JEU_A <- data.frame(sexe = rep(c("H", "F"), each = length(AGES)), age = c(AGES, AGES), exposition_centrale = c(EC, EC * 1.1))
JEU_A$evenements <- round(JEU_A$exposition_centrale * mu_vrai(JEU_A$age, ifelse(JEU_A$sexe == "H", 1, 0.6)))
q_ref <- function(f) -expm1(-mu_vrai(0:120, f))
T_HF <- table_(rep(0:120, 2L), c(q_ref(1.2), q_ref(0.7)), rep(c("H", "F"), each = 121L), "Gompertz-Makeham")
FERMETURE <- list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = c("H", "F"), cle_segment = character(0),
                  age_raccordement = c(86, 88), age_fin_table = c(110, 115),
                  provenance_age_fin_table = c("jeu écrit à la main", "jeu écrit à la main"),
                  age_min_ajustement = c(80, 82), age_max_ajustement = c(90, 90), ages_sensibilite = c(60, 85),
                  taux_techniques = c(0, 0.02), convention_paiement = "a_echoir", variantes_age_fin_table = numeric(0),
                  variante_methode = "aucune")
UNIQUE <- list(voie = "combinaison_lx", cle_segment = character(0), poids_hommes = 0.6, provenance_poids_hommes = "jeu",
               age_depart = 40, effectif_depart = 1e5, arrondi = "aucun", effet_structure = "aucune")
marge_de <- function(facteur) list(echelle = "qx", cle_sexe = c("H", "F"), cle_segment = character(0), facteur = facteur,
                                   provenance_facteur = c("jeu", "jeu"), taux_techniques = 0, convention_paiement = "a_echoir")
construire <- function(..., donnees = JEU_A, roles = ROLES_A, debut = "2015-01-01", fin = "2019-12-31",
                       convention = "dernier_anniversaire", segmentation = "sexe", positionnement = TRUE, delai = 0,
                       exclusions = character(0)) {
  e <- c(list(donnees = list(exclusions = exclusions), exposition = list(convention = convention, par_annee = FALSE)),
         if (positionnement) list(positionnement = list(methode = "smr", table_reference = "tv", plage_ages = c(40, 90), niveau = 0.95)),
         list(...))
  construire_table(donnees, roles, list(
    transition = list(depart = "vivant", arrivee = "deces"), periode = list(debut = D_(debut), fin = D_(fin)),
    delai_declaration = delai, segmentation = segmentation,
    validite_usage = list(date_certification = D_("2020-06-30"), echeance_validite = VIDE, usage_declare = "tarification"),
    etapes = e), tables_reference = if (positionnement) list(tv = T_HF))
}
X_POS <- construire()
X_FER <- construire(fermeture = FERMETURE)
X_MAR <- construire(fermeture = FERMETURE, marge = marge_de(c(1, 1.2)))
X_NEU <- construire(fermeture = FERMETURE, marge = marge_de(c(1, 1)))
X_UNI <- construire(fermeture = FERMETURE, table_unique = UNIQUE)
# Agrégats du suivi : ceux de la construction, à un décès près (empreinte autre ;
# les mêmes agrégats sont refusés sous « aucun », M1311).
JEU_N <- transform(JEU_A, evenements = evenements + (age == 40 & sexe == "H"))
suivre_c <- function(x, plan = plan_suivi("construction"), donnees = JEU_N, roles = ROLES_A)
  suivre_experience(donnees, roles, plan, construction = x)
# Objet modifié dont l'empreinte du résultat est refaite : le contrôle
# d'intégrité passe, seul le contrôle suivant est exercé.
refaire <- function(x) { x$fiche$empreintes$resultat <- tablexp:::empreinte_resultat(x); x }

# Jeu en lignes : 1 500 têtes, segments entiers ; mêmes têtes en stocks successifs.
jeu_lignes <- function(forme = NULL) {
  loi <- list(deces = list(table = tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120), facteurs = c(H = 1, F = 0.6)),
              rachat = list(table = tablexp:::table_constante(0.05, 0:120, "rachat constant"), facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme", n = 1500, proportion_hommes = 0.5, age_min = 40, age_max = 85, origine = D_("2018-01-01"))
  j <- simuler_portefeuille(loi, pf, list(debut = D_("2020-01-01"), fin = D_("2023-12-31")), 22710300L, forme = forme)
  if (is.null(forme)) j$groupe <- rep_len(1:2, nrow(j))
  j
}
JEU_L <- jeu_lignes()
# Tables de génération embarquées, une par sexe (#663).
TG_S <- list(h = table_embarquee("TGH05"), f = table_embarquee("TGF05"))
ROLES_L <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
             date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")

# --- A. états, décomptes et identité (ADR 0029, points 6.3, 6.4 et 7) ------------------

S_M <- suivre(plan_suivi(marge = "avec_marge", avant_marge = "av"), tables = list(tv = T_M, av = T_AV))
verifier("états des cellules (valeur calculée à la main) : un âge par état, dans l'ordre du point 7.3 ; q = 1 exposé compté, non refusé ; q = 1 comparé sous la table avant marge ; attendus NA hors table et sous q = 1", {
  c_ <- S_M$suivi$resultat$cellules
  tous(ages = identical(c_$age, 59:65),
       suivie = identical(c_$etat, c("age_hors_table", "retenue", "taux_table_egal_un", "taux_table_nul", "evenement_sous_taux_nul",
                                     "sans_exposition", "evenement_sans_exposition")),
       avant = identical(c_$etat_avant_marge, c("age_hors_table", "retenue", "retenue", "taux_table_nul",
                                                "evenement_sous_taux_nul", "sans_exposition", "evenement_sans_exposition")),
       attendus = identical(c_$attendus, c(NA, 100 * -log1p(-0.1), NA, 0, 0, 0, 0)),
       attendus_avant = identical(c_$attendus_avant_marge, c(NA, 100 * -log1p(-0.1), 5 * -log1p(-0.5), 0, 0, 0, 0)),
       etat_age = identical(c_$etat_age, rep(NA_character_, 7L)),
       colonnes = identical(names(c_), c("sexe", "age", "exposition_centrale", "evenements", "qx_table", "attendus", "etat",
                                         "qx_avant_marge", "attendus_avant_marge", "etat_avant_marge", "etat_age")))
})
verifier("non comparés et identité (valeur calculée à la main) : une ligne par (table, motif), part que l'autre table compare ; reçus = comparés + non comparés par table, cellule sans exposition hors de l'identité", {
  attendu <- function(t, cellules, deces, exposition, autre) data.frame(
    table = t, motif = c("age_hors_table", "evenement_sans_exposition", "taux_table_egal_un", "evenement_sous_taux_nul", "taux_table_nul"),
    cellules = as.integer(cellules), evenements = as.integer(deces), exposition_centrale = exposition,
    cellules_autre_table = as.integer(c(0, 0, autre[1L], 0, 0)), evenements_autre_table = as.integer(c(0, 0, autre[2L], 0, 0)),
    exposition_autre_table = c(0, 0, autre[3L], 0, 0), stringsAsFactors = FALSE)
  identite <- function(t, compares, non) data.frame(table = t, grandeur = c("cellules", "evenements", "exposition_centrale"),
                                                   recus = c(6, 15, 155), compares = compares, non_compares = non, stringsAsFactors = FALSE)
  tous(non_compares = identical(S_M$suivi$resultat$non_compares,
                                rbind(attendu("suivie", c(1, 1, 1, 1, 1), c(1, 3, 2, 1, 0), c(10, 0, 5, 20, 20), c(1, 2, 5)),
                                      attendu("avant_marge", c(1, 1, 0, 1, 1), c(1, 3, 0, 1, 0), c(10, 0, 0, 20, 20), c(0, 0, 0)))),
       identite = identical(S_M$suivi$diagnostics$identite,
                            rbind(identite("suivie", c(1, 8, 100), c(5, 7, 55)), identite("avant_marge", c(2, 10, 105), c(4, 5, 50)))))
})
verifier("sans table avant marge connue : table « suivie » seule, part de l'autre table NA, aucune colonne avant marge", {
  s <- suivre()$suivi$resultat
  tous(table = identical(unique(s$non_compares$table), "suivie"), autre = all(is.na(s$non_compares$cellules_autre_table)),
       colonnes = !any(c("qx_avant_marge", "attendus_avant_marge", "etat_avant_marge") %in% names(s$cellules)))
})
verifier("cas commun (identité exacte) : étapes donnees et exposition, attendus et états des cellules de la plage identical() à ceux de construire_table() (validation, independante), par année, jeu en lignes", {
  t_l <- list(tv = T_HF)
  p <- plan_suivi(par_annee = TRUE)
  s <- suivre_experience(JEU_L, ROLES_L, p, tables_reference = t_l)
  x <- construire_table(JEU_L, ROLES_L, c(p[c("transition", "periode", "delai_declaration", "segmentation")], list(
    graine = p$graine, validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = character(0)),
    etapes = c(p$etapes, list(validation = list(table_reference = "tv", relation_table = "independante", plage_ages = c(0, 120),
                                                tranches_age = 0, niveau = 0.95, replications = 9))))), tables_reference = t_l)
  v <- x$etapes$validation$resultat$cellules
  c_ <- s$suivi$resultat$cellules
  k <- v$age >= min(c_$age) & v$age <= max(c_$age)
  tous(etapes = identical(s$etapes, x$etapes[c("donnees", "exposition")]), non_vide = sum(c_$etat == "retenue") > 100L,
       attendus = identical(c_$attendus, v$attendus[k]), etats = identical(c_$etat, v$etat[k]),
       deces = identical(c_$evenements, v$evenements[k]))
})
verifier("recette des stocks successifs : grille des inventaires du plan de suivi admise et canonique, étapes identical() à celles de la construction ; grille absente -> inventaires_manquants", {
  grille <- D_(c("2019-12-31", "2020-12-31", "2021-12-31", "2022-12-31", "2023-12-31"))
  stocks <- jeu_lignes(list(nom = "stocks_successifs", inventaires = grille))
  roles <- c(id_tete = "id_tete", type_ligne = "type_ligne", date_inventaire = "date_inventaire", sexe = "sexe",
             date_naissance = "date_naissance", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
  p <- plan_suivi(delai = 0, inventaires = grille, "etapes/exposition/entree_entre_inventaires" = "milieu")
  s <- suivre_experience(stocks, roles, p, tables_reference = list(tv = T_HF))
  x <- construire_table(stocks, roles, c(p[c("transition", "periode", "delai_declaration", "inventaires", "segmentation", "etapes")], list(
    validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = character(0)))))
  tous(etapes = identical(s$etapes, x$etapes), grille = identical(s$fiche$plan$inventaires, grille),
       absente = controle(refus_de(suivre_experience(stocks, roles, retirer(p, "inventaires"), tables_reference = list(tv = T_HF))),
                          "inventaires_manquants", "construire_table"))
})
verifier("cellules et modalités sans exposition ni décès : état sans_exposition avant tout autre, même hors de la table ; hors de l'identité ; ni refus de modalité, ni refus de tranches", {
  vide <- data.frame(sexe = "F", age = 40, exposition_centrale = 0, evenements = 0, exposition_initiale = 0)
  s <- suivre(plan_suivi("suivi/tranches_age" = 59), donnees = rbind(JEU_M, vide))
  f <- s$suivi$resultat$cellules[s$suivi$resultat$cellules$sexe == "F", ]
  initiale <- transform(JEU_M[JEU_M$age == 64, ], exposition_initiale = 5)
  avertie <- FALSE
  r <- withCallingHandlers(refus_de(suivre(donnees = initiale)), warning = function(w) { avertie <<- TRUE; invokeRestart("muffleWarning") })
  tous(etat = identical(unique(f$etat), "sans_exposition"), attendus = all(is.na(f$attendus)),
       identite = identical(s$suivi$diagnostics$identite, suivre()$suivi$diagnostics$identite),
       exposition_initiale_seule = controle(r, "aucune_cellule_comparable"), sans_avertissement_R = !avertie)
})
verifier("aucune_cellule_comparable jugée sous la table suivie seule : q = 1 après marge, 0,5 avant -> refus", {
  controle(refus_de(suivre(plan_suivi(marge = "avec_marge", avant_marge = "av"), donnees = JEU_M[3L, ], tables = list(tv = T_M, av = T_AV))),
           "aucune_cellule_comparable")
})
verifier("aucune cellule comparable -> aucune_cellule_comparable ; aucune exposition dans la période -> refus de l'étape exposition (periode_sans_exposition)", {
  hors <- JEU_M[JEU_M$age != 60, ]
  tous(sans = controle(refus_de(suivre(donnees = hors)), "aucune_cellule_comparable"),
       vide = controle(refus_de(suivre(donnees = JEU_M[JEU_M$age == 64, ])), "periode_sans_exposition", "exposition"),
       aucune_ligne = controle(refus_de(suivre_experience(JEU_L, ROLES_L, plan_suivi(debut = "1990-01-01", fin = "1991-12-31"),
                                                          tables_reference = list(tv = T_HF))),
                               "periode_sans_exposition", "exposition"))
})

# --- B. objet et fiche (points 6 et 10) -------------------------------------------------

S_C <- suivre_c(X_MAR)
verifier("signature (point 1.1) : (donnees, roles, plan, provenance = NULL, tables_reference = NULL, construction = NULL)", {
  f <- formals(suivre_experience)
  identical(names(f), c("donnees", "roles", "plan", "provenance", "tables_reference", "construction")) &&
    all(vapply(f[4:6], is.null, NA))
})
verifier("objet (valeur calculée à la main) : classe suivi, cinq champs, triplet ; fiche : champs et ordre, version_fiche_suivi 1L sans version_fiche, première ligne d'empreinte propre, empreinte recalculée égale, table suivie identifiée par une seule des deux voies", {
  f <- S_C$fiche
  tous(classe = identical(class(S_C), "suivi"),
       champs = identical(names(S_C), c("etapes", "suivi", "avertissements", "fiche", "execution")),
       etapes = identical(names(S_C$etapes), c("donnees", "exposition")),
       triplet = identical(names(S_C$suivi), c("parametres", "resultat", "diagnostics")),
       fiche = identical(names(f), c("version_fiche_suivi", "versions", "plateforme", "roles", "provenance", "provenance_mention",
                                     "empreintes", "tables_reference", "construction_suivie", "plan", "declarations", "transition_code",
                                     "fin_effective", "unite_observation", "recette", "convention", "unite_exposition", "par_annee",
                                     "exclusions", "nombre_lignes_exclues", "avertissement_unite", "hypothese_censure",
                                     "hypotheses_recette", "graine", "graine_mention", "generateur", "avertissements")),
       version = identical(f$version_fiche_suivi, 1L) && !("version_fiche" %in% names(f)),
       representation = identical(f$empreintes$representation_resultat, "tablexp suivi 1"),
       empreinte = identical(f$empreintes$resultat, tablexp:::empreinte_resultat(S_C, "suivi")),
       voie = is.null(f$tables_reference) && identical(f$construction_suivie$empreintes$resultat, X_MAR$fiche$empreintes$resultat) &&
         identical(f$construction_suivie$empreintes$donnees, X_MAR$fiche$empreintes$donnees) &&
         identical(f$construction_suivie$periode, X_MAR$fiche$plan$periode) &&
         identical(f$construction_suivie$validite_usage$date_certification, "2020-06-30"),
       voie_reference = is.null(S_M$fiche$construction_suivie) && identical(names(S_M$fiche$tables_reference), c("av", "tv")),
       graine = identical(f$graine, 22710301L) && identical(f$graine_mention, "graine du plan"))
})
verifier("paramètres (valeur calculée à la main) : sous « construction », marge et table avant marge lues dans l'objet, décès de construction, table testée avant marge ; aucune table testée hors de « aucun »", {
  p <- S_C$suivi$parametres
  r <- suivre(plan_suivi(recouvrement = "inconnu"))$suivi$parametres
  tous(origine = identical(p$origine, "construction") && identical(p$cle, character(0)),
       marge = identical(p$marge, "avec_marge") && p$avant_marge_connue && identical(p$table_testee, "avant_marge"),
       deces = identical(p$deces_construction, as.integer(sum(JEU_A$evenements))) && identical(r$deces_construction, NA_integer_),
       cles = identical(p$cles_appariement, "sexe") && identical(p$axe_table, "aucun"),
       # Seuil de regroupement (#667) : constante du module, présente avec ou sans tests.
       seuil = identical(p$seuil_attendus_regroupement, 10) && identical(r$seuil_attendus_regroupement, 10) &&
         identical(match("seuil_attendus_regroupement", names(r)), match("replications", names(r)) + 1L),
       sans_test = identical(r$table_testee, "aucune") && identical(r$replications, NA_real_) && identical(r$niveau, NA_real_),
       bornes_sans_test = identical(suivre(plan_suivi(marge = "avec_marge"))$suivi$parametres[c("table_testee", "niveau")],
                                    list(table_testee = "aucune", niveau = 0.95)),
       suivie = identical(suivre()$suivi$parametres$table_testee, "suivie") &&
         identical(suivre_c(X_NEU)$suivi$parametres[c("marge", "table_testee")], list(marge = "sans_marge", table_testee = "suivie")),
       statuts = identical(names(p$statuts), c("grandeur", "statut")) &&
         identical(p$statuts$grandeur, c("cellules/exposition_centrale", "cellules/evenements", "cellules/attendus",
                                         "cellules/attendus_avant_marge", "non_compares", "parametres/deces_construction", "lignes",
                                         "lignes/bornes", "ages", "ages/fluctuation", "intervalles", "tests", "structure", "lignes_exclues")),
       statuts_sans_avant = identical(r$statuts$grandeur, p$statuts$grandeur[-c(4L, 8L, 10L)]) &&
         identical(attr(r$statuts, "row.names"), 1:11))
})
verifier("valeurs lues dans la construction (identité exacte) : table après marge en premier, table avant marge et états des âges à côté ; construction inchangée", {
  avant <- X_MAR
  c_ <- suivre_c(X_MAR)$suivi$resultat$cellules
  v <- X_MAR$table$valeurs
  k <- match(paste(c_$sexe, c_$age), paste(v$sexe, v$age))
  tous(qx = identical(c_$qx_table, v$qx[k]), etat = identical(c_$etat_age, v$etat[k]),
       avant = identical(c_$qx_avant_marge, X_MAR$etapes$marge$resultat$valeurs_marge$qx_avant[k]),
       marge = any(c_$qx_table != c_$qx_avant_marge), objet = identical(avant, X_MAR))
})
verifier("plan canonique (identité exacte) : suivi refait depuis le plan de la fiche, éléments du plan dans le désordre, graine et dates en integer puis en double -> identical() hors execution ; générateur de la session inchangé (aucun tirage)", {
  set.seed(22710302L); etat <- .Random.seed
  p <- plan_suivi(marge = "avec_marge", avant_marge = "av")
  p$declarations$periode_construction <- list(debut = D_("2010-01-01"), fin = D_("2014-12-31"))
  p$declarations[c("date_extraction", "date_certification", "echeance_validite")] <- list(D_("2024-04-01"), D_("2015-06-30"), D_("2025-06-30"))
  p$declarations$usage_suivi <- c("best_estimate", "suivi_certification")
  t_ <- list(tv = T_M, av = T_AV)
  a <- suivre(p, tables = t_)
  desordre <- lapply(rev(p), identity)
  desordre$suivi <- rev(p$suivi); desordre$suivi$table <- rev(p$suivi$table); desordre$declarations <- rev(p$declarations)
  # Toutes les dates du plan et la graine sous l'autre stockage.
  stocker <- function(l, type) lapply(l, function(v) if (inherits(v, "Date")) structure(as.vector(unclass(v), type), class = "Date")
                                                    else if (is.list(v)) stocker(v, type) else v)
  avec <- function(type) { q <- stocker(p, type); q$graine <- as.vector(q$graine, type); q }
  tous(stockages = identical(typeof(unclass(avec("integer")$declarations$date_extraction)), "integer") &&
         identical(sans_execution(suivre(avec("integer"), tables = t_)), sans_execution(a)) &&
         identical(sans_execution(suivre(avec("double"), tables = t_)), sans_execution(a)),
       rejeu = identical(sans_execution(suivre(a$fiche$plan, tables = t_)), sans_execution(a)),
       desordre = identical(sans_execution(suivre(desordre, tables = t_)), sans_execution(a)),
       usages = identical(a$fiche$plan$declarations$usage_suivi, c("suivi_certification", "best_estimate")),
       aleatoire = identical(.Random.seed, etat))
})
verifier("déclarations (point 9.4) : neutres sur suivi/resultat ; champ vide écrit « non déclaré » ; mention_best_estimate lue sur usage_suivi seul", {
  a <- suivre()
  b <- suivre(plan_suivi("declarations/usage_suivi" = "best_estimate", "declarations/date_extraction" = D_("2024-04-01"),
                         "declarations/statistiques_demandees" = c("SMR par âge", "rapport en montants"),
                         "declarations/changement_selection" = "questionnaire médical modifié en 2021",
                         "declarations/periode_construction" = list(debut = D_("2010-01-01"), fin = D_("2014-12-31"))))
  nd <- "non d\u00e9clar\u00e9"
  tous(neutre = identical(a$suivi, b$suivi), vide = identical(a$fiche$declarations$date_extraction, nd) &&
         identical(a$fiche$declarations$usage_suivi, nd) && identical(a$fiche$declarations$periode_construction, list(debut = nd, fin = nd)),
       declare = identical(b$fiche$declarations$date_extraction, "2024-04-01") &&
         identical(b$fiche$declarations$periode_construction$fin, "2014-12-31") && length(b$fiche$declarations$statistiques_demandees) == 2L,
       mention = isFALSE(a$fiche$declarations$mention_best_estimate) && isTRUE(b$fiche$declarations$mention_best_estimate) &&
         isFALSE(suivre(plan_suivi("declarations/usage_suivi" = "suivi_certification"))$fiche$declarations$mention_best_estimate))
})
verifier("segment entier et table par sexe : la table ne distingue pas le segment, chaque cellule lit la valeur de son sexe", {
  s <- suivre_experience(JEU_L, c(ROLES_L, segment = "groupe"), plan_suivi(segmentation = c("sexe", "segment")),
                         tables_reference = list(tv = T_HF))
  c_ <- s$suivi$resultat$cellules
  k <- match(paste(c_$sexe, c_$age), paste(T_HF$sexe, T_HF$age))
  tous(cles = identical(s$suivi$parametres$cles_appariement, "sexe"), segments = length(unique(c_$segment)) == 2L,
       qx = identical(c_$qx_table, T_HF$qx[k]))
})
verifier("construction segmentée par un segment entier : même forme, même appariement (sexe, segment, âge)", {
  roles <- c(ROLES_A, segment = "segment")
  jeu <- rbind(cbind(JEU_A, segment = 1L), cbind(JEU_A, segment = 2L))
  s <- suivre_c(construire(donnees = jeu, roles = roles, segmentation = c("sexe", "segment")),
                plan_suivi("construction", segmentation = c("sexe", "segment")), rbind(cbind(JEU_N, segment = 1L), cbind(JEU_N, segment = 2L)),
                roles)
  tous(cles = identical(s$suivi$parametres$cles_appariement, c("sexe", "segment")),
       retenues = sum(s$suivi$resultat$cellules$etat == "retenue") == 4L * length(40:90))
})

# --- B2. lignes, intervalles, structure, lignes exclues (#659 ; points 3.3, 5.5, 6.3 et 8.2) ---------

# Exemple à la main : table 60 et 70 ans ; H à 59 ans hors de la table.
JEU_4 <- data.frame(sexe = c("H", "H", "H", "F", "F"), age = c(59, 60, 70, 60, 70), exposition_centrale = c(10, 100, 50, 200, 80),
                    evenements = c(1, 8, 10, 6, 0))
T_4 <- table_(rep(60:70, 2L), c(0.1, rep(0.15, 9L), 0.2, 0.05, rep(0.07, 9L), 0.1), rep(c("H", "F"), each = 11L))
S_4 <- suivre(plan_suivi("suivi/tranches_age" = c(0, 65)), JEU_4, tables = list(tv = T_4))
lignes_de <- function(s, regroupement, table = "suivie") {
  l <- s$suivi$resultat$lignes
  l <- l[l$table == table & l$regroupement == regroupement, ]
  rownames(l) <- NULL
  l
}
VALEURS <- c("observes", "attendus", "rapport", "borne_inf", "borne_sup")

verifier("lignes (valeurs calculées à la main) : ordre des regroupements, global en premier ; E, O, A, écart, rapport et cellules sur les cellules comparées seules ; tranches, la dernière ouverte ; ligne sans décès, borne inférieure nulle ; colonnes", {
  l <- S_4$suivi$resultat$lignes
  # A : 100 ln(1/0,9) ; 50 ln(1/0,8) ; 200 ln(1/0,95) ; 80 ln(1/0,9).
  a <- c(10.5360515657826, 11.1571775657105, 10.2586588775101, 8.4288412526261)
  g <- l[1L, ]
  pres <- function(x, y) isTRUE(all.equal(x, y, tolerance = 1e-12))
  tous(ordre = identical(l$regroupement, rep(c("global", "tranche", "sexe", "sexe_tranche"), c(1L, 2L, 2L, 4L))),
       colonnes = identical(names(l), c("table", "regroupement", "sexe", "annee", "tranche_debut", "tranche_fin", "etat_age",
                                        "exposition_centrale", "observes", "attendus", "ecart", "ecart_borne_inf", "ecart_borne_sup",
                                        "rapport", "borne_inf", "borne_sup", "cellules", "etat")),
       global = identical(c(g$exposition_centrale, g$observes, g$cellules), c(430, 24, 4)) && pres(g$attendus, sum(a)) &&
         pres(g$ecart, 24 - sum(a)) && pres(g$rapport, 24 / sum(a)) && pres(g$ecart_borne_inf, g$borne_inf * sum(a) - sum(a)) &&
         pres(g$ecart_borne_sup, g$borne_sup * sum(a) - sum(a)),
       tranche = identical(l$observes[2:3], c(14L, 10L)) && identical(l$exposition_centrale[2:3], c(300, 130)) &&
         identical(l$tranche_debut[2:3], c(0L, 65L)) && identical(l$tranche_fin[2:3], c(64L, NA)) && pres(l$attendus[2:3], c(a[1] + a[3], a[2] + a[4])),
       sexe = identical(l$sexe[4:5], c("F", "H")) && identical(l$observes[4:5], c(6L, 18L)) && pres(l$attendus[4:5], c(a[3] + a[4], a[1] + a[2])),
       croises = identical(l$sexe[6:9], c("F", "F", "H", "H")) && identical(l$tranche_debut[6:9], c(0L, 65L, 0L, 65L)) &&
         pres(l$attendus[6:9], a[c(3L, 4L, 1L, 2L)]),
       sans_deces = identical(l$observes[7L], 0L) && identical(l$borne_inf[7L], 0) && l$borne_sup[7L] > 0 && identical(l$rapport[7L], 0),
       etats = all(l$etat == "produite"))
})
verifier("bornes (contre-vérification, stats::poisson.test(), 1e-12) : rapport et bornes de chaque ligne, au niveau déclaré 0,9", {
  s <- suivre(plan_suivi("suivi/niveau" = 0.9), JEU_A, tables = list(tv = T_HF))
  l <- s$suivi$resultat$lignes
  l <- l[l$etat == "produite", ]
  b <- vapply(seq_len(nrow(l)), function(i) { t <- stats::poisson.test(l$observes[i], l$attendus[i], conf.level = 0.9)
                                              c(t$estimate, t$conf.int) }, numeric(3L))
  tous(lignes = nrow(l) >= 8L, rapport = isTRUE(all.equal(l$rapport, b[1L, ], tolerance = 1e-12)),
       inf = isTRUE(all.equal(l$borne_inf, b[2L, ], tolerance = 1e-12)), sup = isTRUE(all.equal(l$borne_sup, b[3L, ], tolerance = 1e-12)))
})
# Relevé produit hors CI par tests/contre_verification/suivi_pyears.R (#662), sans
# tablexp ; jeu fixé de 608 lignes, table à deux sexes de force f (2e-4 + 2,5e-5 x 1,1^x).
FICHIER_PY <- file.path(RACINE, "tests", "contre_verification", "valeurs_suivi_pyears.csv")
RELEVE_PY <- utils::read.csv(FICHIER_PY, comment.char = "#", stringsAsFactors = FALSE)
JEU_PY <- utils::read.csv(file.path(RACINE, "tests", "contre_verification", "jeu_suivi_pyears.csv"), comment.char = "#", stringsAsFactors = FALSE)
for (k in c("date_naissance", "date_entree", "date_sortie")) JEU_PY[[k]] <- D_(JEU_PY[[k]])
JEU_PY$tete <- JEU_PY$id
S_PY <- suivre_experience(JEU_PY, c(id_contrat = "id", id_tete = "tete", sexe = "sexe", date_naissance = "date_naissance",
                                    date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie"),
                          plan_suivi(debut = "2019-01-01", delai = 0, par_annee = TRUE), tables_reference = list(
                            tv = table_(rep(0:120, 2L), c(q_ref(1), q_ref(0.6)), rep(c("H", "F"), each = 121L))))
# Lignes du suivi dans l'ordre du relevé, pour une convention de durée d'année.
releve_py <- function(convention) {
  v <- RELEVE_PY[RELEVE_PY$convention == convention, ]
  l <- S_PY$suivi$resultat$lignes
  list(v = v, l = l[match(paste(v$regroupement, v$annee, v$sexe), paste(l$regroupement, l$annee, l$sexe)), ])
}
verifier("contre-vérification (relevé figé de survival::pyears() 3.5.8, R 4.3.3, et stats::poisson.test()) : exposition, attendus et bornes du global, des années, des sexes et des années x sexes, à 1e-12 en relatif ; décès égaux ; année d'âge de 365 ou 366 jours comptée 1", {
  entete <- readLines(FICHIER_PY, n = 2L, encoding = "UTF-8")
  r <- releve_py("anniversaires")
  ecart <- function(k) max(abs(r$l[[k]] / r$v[[k]] - 1))
  tous(entete = grepl("^# R : R version 4.3.3", entete[1L]) && identical(entete[2L], "# survival : 3.5.8"),
       lignes = nrow(r$v) == 18L && !anyNA(r$l$observes), deces = all(r$l$observes == r$v$observes) && r$l$observes[1L] == 59L,
       exposition = ecart("exposition_centrale") <= 1e-12, attendus = ecart("attendus") <= 1e-12,
       inf = ecart("borne_inf") <= 1e-12, sup = ecart("borne_sup") <= 1e-12)
})
verifier("convention de durée d'année (même relevé) : l'année de 365,25 jours, usage de pyears(), n'est pas celle du moteur ; attendus différents, d'au plus 1,1e-3 en relatif par ligne et 1e-5 au global", {
  r <- releve_py("jours_365.25")
  ecart <- abs(r$l$attendus / r$v$attendus - 1)
  tous(deces = all(r$l$observes == r$v$observes), distincte = min(ecart) > 1e-7, ligne = max(ecart) > 1e-3 && max(ecart) <= 1.1e-3,
       global = ecart[1L] <= 1e-5)
})
S_LS <- suivre_experience(JEU_L, c(ROLES_L, segment = "groupe"), plan_suivi(segmentation = c("sexe", "segment"), par_annee = TRUE,
                          "suivi/tranches_age" = c(0, 60, 75)), tables_reference = list(tv = T_HF))
verifier("cas commun (identité exacte, point 5.5), par année, sexe et segment : O, A, rapport et bornes du global, des années, des tranches, des segments et des segments x tranches identical() à ceux de la validation", {
  p <- S_LS$fiche$plan
  x <- construire_table(JEU_L, c(ROLES_L, segment = "groupe"), c(p[c("transition", "periode", "delai_declaration", "segmentation")], list(
    graine = p$graine, validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = character(0)),
    etapes = c(p$etapes, list(validation = list(table_reference = "tv", relation_table = "independante", plage_ages = c(0, 120),
                                                tranches_age = c(0, 60, 75), niveau = 0.95, replications = 9))))), tables_reference = list(tv = T_HF))
  v <- x$etapes$validation$resultat
  sg <- function(nom) v$sous_groupes[v$sous_groupes$regroupement == nom, c("observes", "attendus", "smr", "borne_inf_exacte", "borne_sup_exacte")]
  egal <- function(a, b) identical(unname(lapply(a[VALEURS], identity)), unname(lapply(b, identity)))
  st <- v$statistiques[v$statistiques$statistique == "smr", ]
  g <- lignes_de(S_LS, "global")
  tous(global = identical(as.numeric(unlist(g[c("observes", "attendus", "rapport", "ecart")])),
                          st$valeur[match(c("observes", "attendus", "smr", "ecart"), st$grandeur)]) &&
         identical(unname(unlist(g[c("borne_inf", "borne_sup")])), st$valeur[match(c("borne_inf_exacte", "borne_sup_exacte"), st$grandeur)]),
       annee = egal(lignes_de(S_LS, "annee"), sg("annee")), tranche = egal(lignes_de(S_LS, "tranche"), sg("tranche")),
       segment = egal(lignes_de(S_LS, "sexe_segment"), sg("segment")),
       segment_tranche = egal(lignes_de(S_LS, "sexe_segment_tranche"), sg("segment_tranche")))
})
verifier("regroupements sous sexe et segment, par année ; sommes entre lignes : exactes sur les cellules et les décès, à 1e-12 près en relatif sur l'exposition et les attendus", {
  l <- S_LS$suivi$resultat$lignes
  g <- l[1L, ]
  noms <- unique(l$regroupement)
  sommes <- vapply(noms, function(r) {
    m <- l[l$regroupement == r, ]
    sum(m$observes) == g$observes && sum(m$cellules) == g$cellules &&
      abs(sum(m$exposition_centrale) - g$exposition_centrale) <= 1e-12 * g$exposition_centrale &&
      abs(sum(m$attendus) - g$attendus) <= 1e-12 * g$attendus
  }, NA)
  as_ <- lignes_de(S_LS, "annee_segment")
  c_ <- S_LS$suivi$resultat$cellules
  main <- vapply(seq_len(nrow(as_)), function(i) sum(c_$evenements[c_$annee == as_$annee[i] & c_$segment == as_$segment[i] & c_$etat == "retenue"]), 0L)
  tous(noms = identical(noms, c("global", "annee", "tranche", "sexe", "segment", "sexe_segment", "annee_sexe", "annee_segment",
                                "sexe_tranche", "segment_tranche", "sexe_segment_tranche")),
       intervalles = identical(S_LS$suivi$resultat$intervalles$intervalles, sum(l$etat == "produite")) &&
         any(l$etat == "produite" & l$regroupement == "sexe_tranche"),
       sommes = if (all(sommes)) TRUE else noms[!sommes], annees = identical(lignes_de(S_LS, "annee")$annee, 2020:2023),
       croise = identical(as_$observes, main) && nrow(as_) == 8L,
       sans_segmentation = identical(unique(suivre(plan_suivi(segmentation = character(0)), JEU_A, tables =
         list(tv = table_(40:95, 0.01, "ensemble")))$suivi$resultat$lignes$regroupement), c("global", "tranche")))
})
if (isTRUE(capabilities("long.double")))
verifier("ordre des sommes du global (point 5.5 ; valeur calculée à la main) : segment, année, âge, et non l'ordre de la grille (segment, âge, année), sur quatre attendus dont la somme arrondie dépend de l'ordre", {
  cel <- data.frame(age = c(60L, 60L, 61L, 61L), annee = c(2020L, 2021L, 2020L, 2021L), exposition_centrale = 1, evenements = 1L,
                    etat_age = NA_character_)
  a <- c(1, 2^64, 1, 2^11)
  l <- tablexp:::lignes_suivi("suivie", cel, rep(1L, 4L), character(0), TRUE, 0, a, rep(TRUE, 4L), "inconnu", NULL)
  tous(global = identical(l$attendus[1L], 2^64 + 2^12), grille = identical(l$attendus[l$regroupement == "tranche"], 2^64))
})
verifier("états des lignes (point 8.2) : hors de « aucun », E, O, A, écart et rapport inchangés, ni bornes ni intervalle, statut des bornes absent ; groupe sans cellule comparée -> aucune_cellule_comparee, grandeurs dérivées NA", {
  s <- function(r) suivre(plan_suivi(recouvrement = r, "suivi/tranches_age" = c(0, 65, 80)), JEU_4, tables = list(tv = T_4))
  a <- s("aucun")$suivi; ch <- s("chevauchement")$suivi; inc <- s("inconnu")$suivi
  garde <- c("exposition_centrale", "observes", "attendus", "ecart", "rapport", "cellules")
  bornes <- c("borne_inf", "borne_sup", "ecart_borne_inf", "ecart_borne_sup")
  etats <- function(x, etat) identical(x$resultat$lignes$etat, ifelse(x$resultat$lignes$cellules == 0L, "aucune_cellule_comparee", etat))
  v <- a$resultat$lignes[a$resultat$lignes$cellules == 0L, ]
  tous(memes = identical(a$resultat$lignes[garde], ch$resultat$lignes[garde]) && identical(a$resultat$lignes[garde], inc$resultat$lignes[garde]),
       sans_bornes = all(is.na(ch$resultat$lignes[bornes])) && all(is.na(inc$resultat$lignes[bornes])),
       etats = etats(a, "produite") && etats(ch, "recouvrement_declare") && etats(inc, "recouvrement_inconnu"),
       intervalles = identical(ch$resultat$intervalles, data.frame(table = "suivie", intervalles = 0L, intervalles_non_comptes = 0L,
                                                                   excluent_un = 0L, plafond = NA_real_, etat_plafond = "sans_intervalle")),
       statut = !("lignes/bornes" %in% ch$parametres$statuts$grandeur) && "lignes/bornes" %in% a$parametres$statuts$grandeur,
       vides = nrow(v) == 3L && identical(v$observes, rep(0L, 3L)) && identical(v$attendus, rep(0, 3L)) &&
         all(is.na(v[c("ecart", "rapport", bornes)])))
})
verifier("lignes par table (point 3.3) : table suivie puis avant marge, chacune sur ses cellules comparées ; q = 1 après marge comparé avant ; aucune cellule comparée avant marge", {
  l <- S_M$suivi$resultat$lignes
  g <- l[l$regroupement == "global", ]
  t0 <- list(tv = table_(60:65, 0.1), av = table_(60:65, 0, nom = "avant"))
  z <- suivre(plan_suivi(marge = "avec_marge", avant_marge = "av"), tables = t0)$suivi$resultat
  tous(tables = identical(unique(l$table), c("suivie", "avant_marge")) && identical(g$observes, c(8L, 10L)) &&
         identical(g$exposition_centrale, c(100, 105)) && identical(g$cellules, 1:2),
       avant_vide = all(z$lignes$etat[z$lignes$table == "avant_marge"] == "aucune_cellule_comparee") &&
         identical(z$intervalles$etat_plafond, c("sans_objet", "sans_intervalle")))
})
verifier("zone fermée (spécification, § 5) : une ligne par état de l'âge, somme égale au global, O et A égaux aux observations de l'étape fermeture (1e-12) ; aucune ligne sans zone fermée ni sous « reference »", {
  # Mêmes agrégats, recouvrement déclaré : mêmes décès des deux côtés.
  s <- suivre_c(X_FER, plan_suivi("construction", "chevauchement"), JEU_A)
  l <- lignes_de(s, "etat_age")
  g <- X_FER$etapes$fermeture$resultat$observations_groupes
  par <- function(nom) c(sum(g$evenements[g$groupe == nom]), sum(g$attendus[g$groupe == nom]))
  tous(etats = identical(l$etat_age, c("estimee", "remplacee", "extrapolee")),
       remplacee = isTRUE(all.equal(c(l$observes[2L], l$attendus[2L]), par("remplacee"), tolerance = 1e-12)),
       extrapolee = isTRUE(all.equal(c(l$observes[3L], l$attendus[3L]), par("extrapolee"), tolerance = 1e-12)),
       somme = sum(l$observes) == lignes_de(s, "global")$observes, sans_zone = !nrow(lignes_de(suivre_c(X_POS), "etat_age")),
       jusqu_a_90 = identical(lignes_de(suivre_c(X_FER, donnees = JEU_N[JEU_N$age <= 90, ]), "etat_age")$etat,
                              c("produite", "produite", "aucune_cellule_comparee")),
       reference = !nrow(lignes_de(S_4, "etat_age")))
})
verifier("intervalles (valeurs calculées à la main) : décompte des lignes produites, exclusion de 1 des deux côtés, plafond nombre x (1 - niveau)", {
  i <- S_4$suivi$resultat$intervalles
  l <- S_4$suivi$resultat$lignes
  f <- function(inf, sup, marge = "sans_marge", ...) tablexp:::intervalles_suivi(
    data.frame(table = "suivie", etat = "produite", borne_inf = inf, borne_sup = sup, sexe = NA_character_), marge, FALSE, 0.9)
  tous(main = identical(i[c("table", "intervalles", "intervalles_non_comptes", "etat_plafond")],
                        data.frame(table = "suivie", intervalles = 9L, intervalles_non_comptes = 0L, etat_plafond = "produite")),
       plafond = isTRUE(all.equal(i$plafond, 0.45, tolerance = 1e-12)) && isTRUE(all.equal(f(1.1, 2)$plafond, 0.1, tolerance = 1e-12)),
       excluent = identical(i$excluent_un, sum(vapply(seq_len(9L), function(k) stats::poisson.test(l$observes[k], l$attendus[k])$conf.int[1L] > 1 ||
                                                        stats::poisson.test(l$observes[k], l$attendus[k])$conf.int[2L] < 1, NA))) && i$excluent_un > 0L,
       deux_cotes = identical(f(c(1.1, 0.2, 0.5, 1, 0.3), c(2, 0.9, 1.5, 2, 1))$excluent_un, 2L))
})
verifier("intervalles : plafond sans_objet pour la table suivie avec marge, non pour la table avant marge ; marge neutre dans la construction et marge non déclarée comptées ; mêmes taux déclarés avec marge : sans_objet (seconde annotation, (l))", {
  e <- function(s) s$suivi$resultat$intervalles$etat_plafond
  i <- S_C$suivi$resultat$intervalles
  memes <- suivre(plan_suivi(marge = "avec_marge", avant_marge = "av"), JEU_A, tables = list(tv = T_HF, av = T_HF))
  tous(avec = identical(i$table, c("suivie", "avant_marge")) && identical(e(S_C), c("sans_objet", "produite")) &&
         is.na(i$plafond[1L]) && isTRUE(all.equal(i$plafond[2L], i$intervalles[2L] * 0.05, tolerance = 1e-12)) && i$intervalles[1L] > 0L,
       neutre = identical(e(suivre_c(X_NEU)), c("produite", "produite")),
       non_declare = identical(e(suivre(plan_suivi(marge = "non_declare"))), "produite"),
       memes = identical(e(memes), c("sans_objet", "produite")) && identical(is.na(memes$suivi$resultat$intervalles$plafond), c(TRUE, FALSE)) &&
         memes$suivi$resultat$intervalles$intervalles[1L] == memes$suivi$resultat$intervalles$intervalles[2L])
})
verifier("intervalles sous une table qui ne distingue pas les sexes : lignes par sexe rendues avec leurs bornes, non comptées, dans les deux tables", {
  s <- suivre(plan_suivi(), JEU_A, tables = list(tv = table_(40:95, 0.01, "ensemble")))$suivi$resultat
  tous(non_comptees = identical(s$intervalles$intervalles, 3L) && identical(s$intervalles$intervalles_non_comptes, 6L - sum(s$lignes$cellules == 0L)),
       rendues = all(!is.na(s$lignes$borne_sup[!is.na(s$lignes$sexe) & s$lignes$cellules > 0L])),
       plafond = isTRUE(all.equal(s$intervalles$plafond, 0.15, tolerance = 1e-12)),
       sans_sexe = identical(unlist(suivre(plan_suivi(segmentation = character(0)), JEU_A, tables = list(tv = table_(40:95, 0.01, "ensemble")))$
                                      suivi$resultat$intervalles[c("intervalles", "intervalles_non_comptes")]),
                             c(intervalles = 3L, intervalles_non_comptes = 0L)))
})
verifier("structure sous « reference » (valeurs calculées à la main) : exposition reçue, cellule non comparée comprise ; attendus sur les cellules comparées ; parts de somme 1 par axe ; modalité de la table sans observation gardée ; comparaison non produite", {
  r <- S_4$suivi$resultat$structure
  f <- suivre(plan_suivi("suivi/tranches_age" = c(0, 65)), JEU_4[1:3, ], tables = list(tv = T_4))$suivi$resultat$structure
  l <- S_4$suivi$resultat$lignes
  tous(axes = identical(r$regroupement, c("tranche", "tranche", "sexe", "sexe")) && identical(r$modalite, c("0", "65", "F", "H")),
       tranches = identical(r$tranche_debut, c(0L, 65L, NA, NA)) && identical(r$tranche_fin, c(64L, NA, NA, NA)),
       exposition = identical(r$exposition_centrale, c(310, 130, 280, 160)) &&
         isTRUE(all.equal(r$part_exposition, c(310, 130, 280, 160) / 440, tolerance = 1e-12)),
       attendus = isTRUE(all.equal(r$attendus, l$attendus[2:5], tolerance = 1e-12)) &&
         isTRUE(all.equal(r$part_attendus, l$attendus[2:5] / l$attendus[1L], tolerance = 1e-12)),
       construction = all(r$etat_construction == "construction_inconnue") && all(is.na(r$exposition_construction)) &&
         all(is.na(r$part_exposition_construction)),
       sans_observation = identical(f$modalite[3:4], c("F", "H")) && identical(f$exposition_centrale[3:4], c(0, 160)) &&
         identical(f$part_exposition[3L], 0) && identical(f$attendus[3L], 0))
})
verifier("structure comparée à la construction (seconde annotation, (f) ; valeurs calculées à la main) : exposition reçue des deux côtés ; âges de la construction sous la première tranche, une ligne ; modalité d'un seul côté, exposition nulle de l'autre ; clé non commune ; sans exposition centrale, non produite avec son motif", {
  st <- function(x, plan = plan_suivi("construction"), ...) suivre_c(x, plan, ...)$suivi$resultat$structure
  vieux <- JEU_N[JEU_N$age >= 60 & JEU_N$sexe == "H", ]
  r <- st(X_POS, plan_suivi("construction", "suivi/tranches_age" = c(60, 80)), vieux)
  E <- function(...) sum(JEU_A$exposition_centrale[...])
  attendu <- c(E(JEU_A$age < 60), E(JEU_A$age >= 60 & JEU_A$age < 80), E(JEU_A$age >= 80), E(JEU_A$sexe == "F"), E(JEU_A$sexe == "H"))
  deux <- st(construire(donnees = JEU_A[JEU_A$sexe == "H", ]), donnees = JEU_N[JEU_N$sexe == "H", ])
  seg <- cbind(JEU_N, segment = "a")
  cle <- st(X_POS, plan_suivi("construction", segmentation = c("sexe", "segment")), seg, c(ROLES_A, segment = "segment"))
  sans <- X_POS; sans$etapes$exposition$resultat$exposition$exposition_centrale <- NULL
  nulle <- X_POS; nulle$etapes$exposition$resultat$exposition$exposition_centrale[] <- 0
  zero <- X_POS
  ex <- zero$etapes$exposition$resultat$exposition
  zero$etapes$exposition$resultat$exposition$exposition_centrale[ex$age < 60] <- 0
  absente <- function(x) { z <- st(refaire(x)); all(z$etat_construction == "exposition_centrale_absente") && all(is.na(z$exposition_construction)) &&
                                                  all(z$regroupement != "tranche" | z$modalite %in% c("0", "50")) }
  tous(modalites = identical(r$modalite, c("avant_premiere_tranche", "60", "80", "F", "H")),
       bornes = identical(r$tranche_debut[1:3], c(NA, 60L, 80L)) && identical(r$tranche_fin[1:3], c(59L, 79L, NA)),
       construction = isTRUE(all.equal(r$exposition_construction, attendu, tolerance = 1e-12)) &&
         isTRUE(all.equal(r$part_exposition_construction, attendu / E(TRUE), tolerance = 1e-12)) && all(r$etat_construction == "produite"),
       suivi = identical(r$exposition_centrale[c(1L, 4L)], c(0, 0)) && identical(r$attendus[c(1L, 4L)], c(0, 0)) &&
         isTRUE(all.equal(r$exposition_centrale[5L], sum(vieux$exposition_centrale), tolerance = 1e-12)),
       sans_ligne_avant = !("avant_premiere_tranche" %in% st(X_POS)$modalite) &&
         !("avant_premiere_tranche" %in% st(X_POS, plan_suivi("construction", "suivi/tranches_age" = 40))$modalite),
       avant_sans_exposition = !("avant_premiere_tranche" %in% st(refaire(zero), plan_suivi("construction", "suivi/tranches_age" = 60), vieux)$modalite),
       construction_seule = identical(st(X_UNI, donnees = JEU_N[JEU_N$sexe == "H", ])$modalite[3:4], c("F", "H")),
       un_sexe = identical(deux$modalite[deux$regroupement == "sexe"], "H"),
       cle_non_commune = identical(unique(cle$etat_construction[cle$regroupement == "segment"]), "cle_non_commune") &&
         all(is.na(cle$exposition_construction[cle$regroupement == "segment"])) && all(cle$etat_construction[cle$regroupement != "segment"] == "produite"),
       absente = absente(sans), nulle = absente(nulle))
})
verifier("structure, modalité de segment de la seule construction : gardée, exposition nulle dans le suivi", {
  roles <- c(ROLES_A, segment = "segment")
  x <- construire(donnees = rbind(cbind(JEU_A, segment = "a"), cbind(JEU_A, segment = "b")), roles = roles, segmentation = c("sexe", "segment"))
  r <- suivre_c(x, plan_suivi("construction", segmentation = c("sexe", "segment")), cbind(JEU_N, segment = "a"), roles)$suivi$resultat$structure
  r <- r[r$regroupement == "segment", ]
  tous(modalites = identical(r$modalite, c("a", "b")), suivi = identical(r$part_exposition, c(1, 0)),
       construction = isTRUE(all.equal(r$part_exposition_construction, c(0.5, 0.5), tolerance = 1e-12)))
})
P_EX <- list(debut = as.numeric(D_("2020-01-01")), borne = as.numeric(D_("2021-01-01")), transition = list(arrivee = "deces"))
exclues_ <- function(d, roles, exclues, seam = "fenetres", annee = FALSE) tablexp:::lignes_exclues_suivi(d, roles, exclues, P_EX, seam, annee)
verifier("lignes exclues, lignes datées (valeurs calculées à la main) : décès dans la période, bornes effectives, sans date ; issue inconnue ; une ligne à deux motifs compte sous chacun, une fois au total ; autre cause et décès hors de la période non comptés", {
  d <- data.frame(s = D_(c("2020-01-01", "2020-12-31", "2021-01-01", "2019-12-31", NA, NA, "2020-06-01", NA, "2020-06-01")),
                  c = c("deces", "deces", "deces", "deces", "deces", "rachat", NA, NA, "rachat"))
  r <- exclues_(d, c(date_sortie = "s", cause_sortie = "c"), list(m1 = c(1L, 2L, 3L, 5L), m2 = c(1L, 4L, 6L, 7L, 8L, 9L), m3 = integer(0)))
  stocks <- exclues_(cbind(d, t = c(rep("evenement", 6L), "inventaire", "inventaire", NA)), c(date_sortie = "s", cause_sortie = "c", type_ligne = "t"),
                     list(m = 5:9))
  facteur <- exclues_(cbind(d, t = factor(c(rep("evenement", 6L), "inventaire", "inventaire", NA))),
                      c(date_sortie = "s", cause_sortie = "c", type_ligne = "t"), list(m = 5:9))
  # Type hors des modalités (motif type_ligne_hors_modalites) : décès daté compté.
  autre_type <- exclues_(cbind(d, t = "autre"), c(date_sortie = "s", cause_sortie = "c", type_ligne = "t"), list(type_ligne_hors_modalites = 2L))
  tous(autre_type = identical(autre_type$deces_periode, c(1L, 1L)),
       lignes = identical(r, data.frame(motif = c("total", "m1", "m2", "m3"), lignes = c(9L, 4L, 6L, 0L), deces_periode = c(2L, 2L, 1L, 0L),
                                        deces_sans_date = c(1L, 1L, 0L, 0L), lignes_issue_inconnue = c(2L, 0L, 2L, 0L))),
       stocks = identical(stocks[1L, -1L], data.frame(lignes = 5L, deces_periode = 0L, deces_sans_date = 1L, lignes_issue_inconnue = 0L)),
       facteur = identical(facteur, stocks))
})
verifier("lignes exclues, agrégats (valeurs calculées à la main) : somme des événements ; sans année, sans date ; année hors de la période non comptée ; nombre illisible", {
  d <- data.frame(e = c(3, 4, 5, NA, 2.5, -1, 6, NA), a = c(2020L, 2019L, NA, 2020L, 2020L, NA, 2021L, 2021L))
  a <- exclues_(d, c(evenements = "e", annee = "a"), list(m = 1:8), "cellules", TRUE)
  s <- exclues_(d, c(evenements = "e"), list(m = 1:8), "cellules")
  tous(annee = identical(a[1L, -1L], data.frame(lignes = 8L, deces_periode = 3L, deces_sans_date = 5L, lignes_issue_inconnue = 3L)),
       sans_annee = identical(unlist(s[2L, -1L]), c(lignes = 8L, deces_periode = 0L, deces_sans_date = 18L, lignes_issue_inconnue = 4L)))
})
verifier("lignes exclues, agrégats (valeurs calculées à la main) : un seul nombre au-delà de la plage des entiers, issue inconnue ; 2147483647 lu ; hors de la période, non compté ; somme de deux nombres lus au-delà de la plage -> denombrement_hors_plage", {
  d <- data.frame(e = c(2^31, 2^31 - 1, 5e9, 5e9), a = c(2020L, 2020L, 2019L, NA))
  r <- exclues_(d, c(evenements = "e", annee = "a"), list(m = 1:4), "cellules", TRUE)
  s <- refus_de(exclues_(data.frame(e = c(2e9, 2e9)), c(evenements = "e"), list(m = 1:2), "cellules"))
  tous(unique = identical(r[1L, -1L], data.frame(lignes = 4L, deces_periode = .Machine$integer.max, deces_sans_date = 0L, lignes_issue_inconnue = 2L)),
       somme = controle(s, "denombrement_hors_plage", fragment = "(4000000000)"), valeur = identical(s$details$valeur, 4e9))
})
verifier("agrégat exclu de plus de 2147483647 décès, de bout en bout : construction et suivi rendus, décès non ajoutés, ligne d'issue inconnue ; la somme de deux agrégats de 2e9 décès refuse le suivi", {
  p <- plan_suivi("etapes/donnees/exclusions" = "sexe_manquant")
  avec <- function(n) rbind(JEU_A, data.frame(sexe = NA, age = 60, exposition_centrale = 10, evenements = n))
  s <- suivre(p, avec(5e9), tables = list(tv = T_HF))$suivi$resultat
  tous(construction = is.null(refus_de(construire(donnees = avec(5e9), exclusions = "sexe_manquant"))),
       exclues = identical(s$lignes_exclues, data.frame(motif = c("total", "sexe_manquant"), lignes = 1L, deces_periode = 0L, deces_sans_date = 0L,
                                                        lignes_issue_inconnue = 1L)),
       cellules = identical(s$cellules, suivre(plan_suivi(), JEU_A, tables = list(tv = T_HF))$suivi$resultat$cellules),
       somme = controle(refus_de(suivre(p, avec(c(2e9, 2e9)), tables = list(tv = T_HF))), "denombrement_hors_plage", fragment = "le suivi est refusé"))
})
verifier("lignes exclues de bout en bout : aucune règle -> total nul seul ; dates de décès effacées, exclues et comptées, hors des observés ; agrégats", {
  z <- S_4$suivi$resultat$lignes_exclues
  j <- JEU_L
  k <- which(j$cause_sortie == "deces")[1:3]
  j$date_sortie[k] <- NA
  s <- suivre_experience(j, ROLES_L, plan_suivi("etapes/donnees/exclusions" = "sortie_manquante"), tables_reference = list(tv = T_HF))
  a <- suivre(plan_suivi("etapes/donnees/exclusions" = "age_manquant"), transform(JEU_A, age = replace(age, 56L, NA)), tables = list(tv = T_HF))
  tous(aucune = identical(z, data.frame(motif = "total", lignes = 0L, deces_periode = 0L, deces_sans_date = 0L, lignes_issue_inconnue = 0L)),
       lignes = identical(s$suivi$resultat$lignes_exclues, data.frame(motif = c("total", "sortie_manquante"), lignes = 3L, deces_periode = 0L,
                                                                      deces_sans_date = 3L, lignes_issue_inconnue = 0L)),
       agregats = identical(a$suivi$resultat$lignes_exclues$deces_sans_date, rep(as.integer(JEU_A$evenements[56L]), 2L)) &&
         JEU_A$evenements[56L] > 0)
})
verifier("ordre des tables du résultat (point 6.3)", identical(names(S_4$suivi$resultat), c("cellules", "non_compares", "lignes", "ages",
                                                                                          "intervalles", "tests", "structure", "lignes_exclues")))

# --- B3. cumul par âge et tests (#660 ; points 3.3, 5.4, 6.3 et 12 ; seconde annotation, (t) à (v)) ----

t_ <- function(s, statistique, grandeur, colonne = "valeur") {
  d <- s$suivi$resultat$tests
  d[[colonne]][d$statistique == statistique & d$grandeur == grandeur]
}
GRANDEURS_T <- c("khi2_pearson cellules", "khi2_pearson groupes", "khi2_pearson statistique_regroupee",
                 "khi2_pearson esperance_regroupee_h0", "khi2_pearson p_monte_carlo",
                 "signes positifs", "signes negatifs", "signes nuls", "signes effectif", "signes esperance_positifs_h0",
                 "signes p_monte_carlo", "runs sequences", "runs runs", "runs p_monte_carlo")
pres <- function(x, y) isTRUE(all.equal(x, y, tolerance = 1e-12))

verifier("ages et tests (valeurs calculées à la main ; p recalculées par le test sur le même flux de Poisson) : lignes, E, O, A, bornes de fluctuation ; X2 sur des âges regroupés (#667 : 8,43 et 10,26 réunis, 10,54 et 11,16 seuls, soit trois groupes), signes, suites, espérances, p et erreurs de Monte-Carlo ; liste fermée des grandeurs", {
  g <- S_4$suivi$resultat$ages
  a <- c(200 * log(1 / 0.95), 80 * log(1 / 0.9), 100 * log(1 / 0.9), 50 * log(1 / 0.8))
  o <- c(6, 0, 8, 10)
  B <- 99
  RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(S_4$fiche$graine)
  m <- matrix(stats::rpois(4L * B, S_4$suivi$resultat$ages$attendus), nrow = 4L)
  reunir <- function(d) c(d[1L] + d[2L], d[3L], d[4L])
  khi2 <- function(d) sum((reunir(d) - reunir(a))^2 / reunir(a))
  x2 <- apply(m, 2L, khi2); obs <- khi2(o)
  z <- function(d) (sum(d > a) - sum(d < a)) / 2            # quatre cellules, aucun écart nul
  suites <- function(d) sum(vapply(list(1:2, 3:4), function(k) 1 + (sign(d[k[1L]] - a[k[1L]]) != sign(d[k[2L]] - a[k[2L]])), 0))
  zr <- apply(m, 2L, z); sr <- apply(m, 2L, suites)
  px <- (1 + sum(x2 >= obs)) / (B + 1)
  ps <- min(1, 2 * min((1 + sum(zr >= z(o))) / (B + 1), (1 + sum(zr <= z(o))) / (B + 1)))
  pr <- (1 + sum(sr <= suites(o))) / (B + 1)
  erreur <- function(p) sqrt(B * p * (1 - p)) / (B + 1)
  tt <- S_4$suivi$resultat$tests
  tous(colonnes = identical(names(g), c("table", "sexe", "age", "exposition_centrale", "observes", "attendus", "ecart", "rapport",
                                        "observes_fluctuation_inf", "observes_fluctuation_sup", "cellules", "etat_age", "etat_fluctuation")),
       lignes = identical(g$sexe, c("F", "F", "H", "H")) && identical(g$age, c(60L, 70L, 60L, 70L)) &&
         identical(g$observes, as.integer(o)) && identical(g$exposition_centrale, c(200, 80, 100, 50)) && pres(g$attendus, a),
       derives = pres(g$ecart, o - a) && pres(g$rapport, o / a) && identical(g$cellules, rep(1L, 4L)) && all(is.na(g$etat_age)),
       fluctuation = identical(g$observes_fluctuation_inf, stats::qpois(0.025, a)) && identical(g$observes_fluctuation_sup, stats::qpois(0.975, a)) &&
         all(g$etat_fluctuation == "produite"),
       grandeurs = identical(paste(tt$statistique, tt$grandeur), GRANDEURS_T) && all(tt$etat == "produite") &&
         identical(names(tt), c("statistique", "grandeur", "valeur", "erreur_monte_carlo", "etat", "statut")),
       khi2 = identical(t_(S_4, "khi2_pearson", "cellules"), 4) && identical(t_(S_4, "khi2_pearson", "groupes"), 3) &&
         identical(t_(S_4, "khi2_pearson", "esperance_regroupee_h0"), 3) &&
         pres(t_(S_4, "khi2_pearson", "statistique_regroupee"), obs) && pres(t_(S_4, "khi2_pearson", "p_monte_carlo"), px),
       signes = identical(tt$valeur[6:9], c(0, 4, 0, 4)) && pres(t_(S_4, "signes", "p_monte_carlo"), ps) &&
         pres(t_(S_4, "signes", "esperance_positifs_h0"), sum(stats::ppois(floor(a), a, lower.tail = FALSE))),
       suites = identical(tt$valeur[12:13], c(2, 2)) && pres(t_(S_4, "runs", "p_monte_carlo"), pr),
       erreurs = pres(tt$erreur_monte_carlo[c(5L, 11L, 14L)], c(erreur(px), sqrt(B * ps * (2 - ps)) / (B + 1), erreur(pr))) && all(is.na(tt$erreur_monte_carlo[-c(5L, 11L, 14L)])),
       tirages = identical(S_4$suivi$diagnostics$tirages, 99L))
})
verifier("mêmes tests que la validation (identité exacte) : agrégats sans année, table par sexe, même graine : groupes, X2 regroupé et son espérance, signes, suites, p et erreurs identical() ; niveau et réplications du plan", {
  p <- plan_suivi("suivi/niveau" = 0.9, "suivi/replications" = 200)
  s <- suivre(p, JEU_A, tables = list(tv = T_HF))
  x <- construire_table(JEU_A, ROLES_A, c(p[c("transition", "periode", "delai_declaration", "segmentation")], list(
    graine = p$graine, validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = character(0)),
    etapes = c(p$etapes, list(validation = list(table_reference = "tv", relation_table = "independante", plage_ages = c(0, 120),
                                                tranches_age = 0, niveau = 0.9, replications = 200))))), tables_reference = list(tv = T_HF))
  v <- x$etapes$validation$resultat$statistiques
  c_ <- x$etapes$validation$resultat$cellules
  lire <- function(noms) v$valeur[match(noms, paste(v$statistique, v$grandeur))]
  tt <- s$suivi$resultat$tests
  commun <- tt$grandeur != "cellules"
  tous(valeurs = identical(tt$valeur[commun], lire(GRANDEURS_T[commun])) && sum(commun) == 13L,
       regroupes = t_(s, "khi2_pearson", "groupes") < t_(s, "khi2_pearson", "cellules") &&
         identical(s$suivi$parametres$seuil_attendus_regroupement, 10) && identical(x$etapes$validation$parametres$seuil_attendus_regroupement, 10),
       erreurs = identical(tt$erreur_monte_carlo[c(5L, 14L)], lire(paste(c("khi2_pearson", "runs"), "erreur_monte_carlo"))),
       # Seule valeur qui diffère : la p des signes est le double d'une proportion.
       erreur_signes = identical(tt$erreur_monte_carlo[11L], sqrt(200 * tt$valeur[11L] * (2 - tt$valeur[11L])) / 201),
       fluctuation = identical(s$suivi$resultat$ages$observes_fluctuation_sup, c_$fluctuation_sup_exacte[c_$etat == "retenue"]) &&
         identical(s$suivi$resultat$ages$observes_fluctuation_inf, c_$fluctuation_inf_exacte[c_$etat == "retenue"]),
       tirages = identical(s$suivi$diagnostics$tirages, 200L))
})
verifier("erreur de Monte-Carlo de la p des signes (valeur calculée à la main) : p = 1 (un écart de chaque signe, statistique nulle), B = 99 -> racine(99)/100, et non 0 ; statut", {
  t <- tablexp:::tests_suivi(data.frame(age = 60:61, exposition_centrale = 100, observes = c(12, 8), attendus = c(10, 10)), character(0), NULL,
                             0.95, 99, plan_suivi()$graine, "tete")$tests
  tous(p = identical(t$valeur[11L], 1), erreur = pres(t$erreur_monte_carlo[11L], sqrt(99) / 100),
       statut = grepl(paste("2/(B + 1), B étant le nombre de réplications. L'erreur de Monte-Carlo est √(B p (2 − p))/(B + 1), écart type approché",
                            "d'une p qui est le double d'une proportion ; elle est surestimée quand p est voisine de 1. Le test réagit aussi au"),
                      t$statut[11L], fixed = TRUE))
})
verifier("cumul des années (seconde annotation, (t)) : cellules non comparées écartées avant de réunir (âge à décès sans exposition une année, comparé l'autre) ; sommes égales à la ligne global de la même table, O exactement, E et A à 1e-12 ; âges croissants par modalité ; tests sur le cumul", {
  d <- data.frame(sexe = "H", age = c(61, 60, 60, 61), annee = c(2020L, 2020L, 2021L, 2021L), exposition_centrale = c(50, 100, 0, 70),
                  evenements = c(4, 5, 2, 9), exposition_initiale = c(60, 110, 5, 80))
  roles <- c(ROLES_M, annee = "annee")
  s <- suivre(plan_suivi(par_annee = TRUE), d, roles, tables = list(tv = table_(60:61, c(0.05, 0.1))))
  g <- s$suivi$resultat$ages
  somme <- function(x, t) {
    a <- x$suivi$resultat$ages; a <- a[a$table == t, ]; l <- lignes_de(x, "global", t)
    sum(a$observes) == l$observes && sum(a$cellules) == l$cellules && abs(sum(a$exposition_centrale) - l$exposition_centrale) <= 1e-12 * l$exposition_centrale &&
      abs(sum(a$attendus) - l$attendus) <= 1e-12 * l$attendus
  }
  croissant <- function(a) all(tapply(a$age, paste(a$table, a$sexe), function(x) all(diff(x) > 0)))
  suite <- function(a) !anyDuplicated(rle(paste(a$table, a$sexe))$values)
  tous(main = identical(g$age, 60:61) && identical(g$observes, c(5L, 13L)) && identical(g$exposition_centrale, c(100, 120)) &&
         pres(g$attendus, c(100 * -log1p(-0.05), 120 * -log1p(-0.1))) && identical(g$cellules, 1:2),
       tests = identical(t_(s, "khi2_pearson", "cellules"), 2),
       sommes = somme(s, "suivie") && somme(S_LS, "suivie") && somme(S_C, "suivie") && somme(S_C, "avant_marge") && somme(S_M, "suivie") &&
         somme(S_M, "avant_marge"),
       ordre = croissant(S_LS$suivi$resultat$ages) && suite(S_LS$suivi$resultat$ages) && croissant(S_C$suivi$resultat$ages) && suite(S_C$suivi$resultat$ages),
       segment_reuni = identical(names(S_LS$suivi$resultat$ages)[2:3], c("sexe", "age")) &&
         t_(S_LS, "khi2_pearson", "cellules") == nrow(S_LS$suivi$resultat$ages) && t_(S_LS, "runs", "sequences") == 2)
})
verifier("table testée (point 3.3) : table suivie sans marge ou non déclarée ; sous une marge, table avant marge seule, bornes et état de fluctuation pour elle seule ; état de l'âge lu dans la construction", {
  g <- S_C$suivi$resultat$ages
  av <- g[g$table == "avant_marge", ]; su <- g[g$table == "suivie", ]
  k <- tablexp:::regrouper_cellules(av$attendus, match(av$sexe, unique(av$sexe)), 10)
  x2 <- sum((tapply(av$observes, k, sum) - tapply(av$attendus, k, sum))^2 / tapply(av$attendus, k, sum))
  v <- X_MAR$table$valeurs
  f <- suivre_c(X_FER)$suivi$resultat$ages
  # Âges de 30 à 34 ans hors de la table : premières cellules de la grille, non comparées.
  jeunes <- rbind(data.frame(sexe = rep(c("H", "F"), each = 5L), age = rep(30:34, 2L), exposition_centrale = 100, evenements = 0), JEU_N)
  j <- suivre_c(X_MAR, donnees = jeunes)$suivi$resultat$ages
  tous(jeunes = identical(j$age, g$age) && identical(j$etat_age, g$etat_age),
       avant = all(av$etat_fluctuation == "produite") && !anyNA(av$observes_fluctuation_inf) && pres(t_(S_C, "khi2_pearson", "statistique_regroupee"), x2),
       suivie = all(su$etat_fluctuation == "table_non_testee") && all(is.na(su[c("observes_fluctuation_inf", "observes_fluctuation_sup")])),
       non_declaree = all(suivre(plan_suivi(marge = "non_declare"))$suivi$resultat$ages$etat_fluctuation == "produite"),
       etat_age = identical(su$etat_age, v$etat[match(paste(su$sexe, su$age), paste(v$sexe, v$age))]) &&
         identical(sort(unique(f$etat_age)), c("estimee", "extrapolee", "remplacee")))
})
verifier("table unique (point 5.4) : tests sur l'âge seul, une séquence, cellules des deux sexes réunies ; phrase de plus dans hypothese_nulle, même sans segmentation par sexe ; aucune sous une table par sexe", {
  te <- list(tv = table_(40:95, 0.02, "ensemble"))
  s <- suivre(plan_suivi(), JEU_A, tables = te)
  n <- suivre(plan_suivi(segmentation = character(0)), JEU_A, tables = te)
  g <- s$suivi$resultat$ages
  h <- function(x) x$suivi$parametres$hypothese_nulle
  sexes <- "La table ne distingue pas les sexes : les tests portent sur l'âge, sexes réunis"
  tous(cles = !("sexe" %in% names(g)) && identical(g$age, 40:95) && all(g$cellules == 2L),
       observes = identical(g$observes, as.integer(tapply(JEU_A$evenements, JEU_A$age, sum), use.names = FALSE)),
       sequences = identical(t_(s, "runs", "sequences"), 1) && identical(t_(s, "khi2_pearson", "cellules"), 56),
       memes_tests = isTRUE(all.equal(s$suivi$resultat$tests, n$suivi$resultat$tests, tolerance = 1e-12)),
       # Femmes observées à 70 ans seulement : l'âge 60 des hommes passe quand même devant.
       tri = identical(suivre(plan_suivi(), JEU_4[c(2L, 3L, 5L), ], tables = te)$suivi$resultat$ages[c("age", "cellules")],
                       data.frame(age = c(60L, 70L), cellules = 1:2)),
       phrase = grepl(sexes, h(s), fixed = TRUE) && grepl(sexes, h(n), fixed = TRUE) && !grepl(sexes, h(S_4), fixed = TRUE) &&
         startsWith(h(S_4), "Hypothèse testée : pour chaque âge") && startsWith(h(s), h(S_4)))
})
verifier("tests non produits (seconde annotation, (u) et (v)) : état unique, dans l'ordre recouvrement, table avec marge, aucune cellule comparée ; valeurs NA, statuts gardés, aucun tirage, hypothèse NA, bornes absentes, ages rendue ; mention de la graine", {
  z <- list(tv = table_(60:65, 0.1), av = table_(60:65, 0, nom = "avant"))
  marge <- function(...) plan_suivi(marge = "avec_marge", ...)
  l <- list(declare = suivre(marge(recouvrement = "chevauchement")), inconnu = suivre(plan_suivi(recouvrement = "inconnu")), avec = suivre(marge()),
            vide = suivre(marge(avant_marge = "av"), tables = z))
  etats <- c("recouvrement_declare", "recouvrement_inconnu", "table_avec_marge", "aucune_cellule_comparee")
  aucun <- "aucun test prévu par le plan : aucun tirage"
  tests <- vapply(seq_along(l), function(i) { x <- l[[i]]; tt <- x$suivi$resultat$tests
    all(tt$etat == etats[i]) && all(is.na(tt[c("valeur", "erreur_monte_carlo")])) && identical(tt$statut, S_4$suivi$resultat$tests$statut) &&
      identical(paste(tt$statistique, tt$grandeur), GRANDEURS_T) && identical(x$suivi$diagnostics$tirages, 0L) &&
      identical(x$suivi$parametres$hypothese_nulle, NA_character_) && !("ages/fluctuation" %in% x$suivi$parametres$statuts$grandeur) &&
      nrow(x$suivi$resultat$ages) >= 1L && all(x$suivi$resultat$ages$etat_fluctuation == "table_non_testee") &&
      all(is.na(x$suivi$resultat$ages$observes_fluctuation_sup)) }, NA)
  tous(tests = if (all(tests)) TRUE else names(l)[!tests],
       mentions = identical(vapply(l, function(x) x$fiche$graine_mention, "", USE.NAMES = FALSE),
                            c(aucun, aucun, aucun, "graine du plan non employée : la table testée n'a aucune cellule comparée, aucun tirage")),
       graine = identical(l$vide$fiche$graine, 22710301L) && identical(l$vide$suivi$parametres$table_testee, "avant_marge"),
       ages_vides = !any(l$vide$suivi$resultat$ages$table == "avant_marge"))
})
verifier("aucun écart (E^c choisis pour A = D) : p des signes et des suites non produites, état aucun_residu_non_nul, X2 produit ; nuls comptés", {
  d <- transform(JEU_4[2:4, ], evenements = c(10, 5, 8))
  d$exposition_centrale <- d$evenements / -log1p(-c(0.1, 0.2, 0.05))
  s <- suivre(plan_suivi(), d, tables = list(tv = T_4))
  tt <- s$suivi$resultat$tests
  tous(etats = identical(tt$etat, replace(rep("produite", 14L), c(11L, 14L), "aucun_residu_non_nul")),
       valeurs = all(is.na(tt[c(11L, 14L), c("valeur", "erreur_monte_carlo")])) && identical(tt$valeur[6:9], c(0, 0, 3, 0)) && tt$valeur[5L] == 1)
})
verifier("aléa (point 12.2) : générateur de l'appelant intact, réglage compris, ou absent ; même graine -> identical() ; autre graine -> autres p, mêmes statistiques ; résultat indépendant de l'ordre des lignes", {
  # Table proche de la vraie : p éloignées de leur plus petite valeur.
  vraie <- list(tv = table_(rep(0:120, 2L), c(q_ref(1), q_ref(0.6)), rep(c("H", "F"), each = 121L)))
  s <- function(g = plan_suivi()$graine, d = JEU_A) suivre(plan_suivi(graine = g, "suivi/replications" = 199), d, tables = vraie)
  RNGkind("Wichmann-Hill"); set.seed(22710311L); avant <- .Random.seed
  a <- s()
  intact <- identical(avant, .Random.seed) && identical(RNGkind()[1L], "Wichmann-Hill")
  rm(list = ".Random.seed", envir = globalenv())
  b <- s(22710312L)
  absent <- !exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  p <- c(5L, 11L, 14L)
  melange <- s(d = JEU_A[order(JEU_A$evenements, -JEU_A$age), ])
  lignes <- suivre_experience(JEU_L[rev(seq_len(nrow(JEU_L))), ], S_LS$fiche$roles, S_LS$fiche$plan, tables_reference = list(tv = T_HF))
  tous(intact = intact, absent = absent, meme = identical(sans_execution(a), sans_execution(s())),
       autre = !identical(a$suivi$resultat$tests$valeur[p], b$suivi$resultat$tests$valeur[p]) &&
         identical(a$suivi$resultat$tests$valeur[-p], b$suivi$resultat$tests$valeur[-p]),
       ordre = identical(a$suivi, melange$suivi),
       # Exposition d'un jeu en lignes sommée par l'étape exposition dans leur ordre : dernier chiffre.
       ordre_lignes = isTRUE(all.equal(S_LS$suivi$resultat[c("tests", "ages")], lignes$suivi$resultat[c("tests", "ages")], tolerance = 1e-12)))
})
# Version courte du constat de niveau (version longue, hors CI, règle et graines :
# tests/mesures/constat_niveau_tests_suivi.R) : 200 jeux d'une table vraie, seuil
# 5 %, B = 99. Borne : quantile 1 - 1e-4 de la binomiale (200 ; 5 %), 23 rejets.
GRAINE_COURTE <- 22710500L
verifier("niveau des tests sous une table vraie (constat de simulation, version courte à graines fixées) : 40 cellules à 25 attendus et 20 infimes ; table unique juste au global : au plus 23 rejets sur 200 à 5 %, pour X2, signes et suites", {
  x <- 30:89
  mh <- 2e-4 + 2.5e-5 * 1.1^x
  w <- stats::dnorm(x, 55, 12) * mh
  cas <- list(infimes = list(vrai = c(rep(1e-3, 20L), rep(25, 40L))), unique = list(vrai = rbind(w, 0.6 * w) * 500 / sum(1.6 * w)))
  R <- 200L
  rejets <- vapply(seq_along(cas), function(k) {
    v <- cas[[k]]$vrai
    d <- tablexp:::sous_graine(GRAINE_COURTE + k, matrix(stats::rpois(length(v) * R, v), ncol = R))
    a <- if (is.matrix(v)) colSums(v) else v
    rowSums(vapply(seq_len(R), function(j) {
      o <- if (is.matrix(v)) colSums(matrix(d[, j], nrow = 2L)) else d[, j]
      t <- tablexp:::tests_suivi(data.frame(age = x, exposition_centrale = 1000, observes = o, attendus = a), character(0), NULL, 0.95, 99,
                                 GRAINE_COURTE + 10L + j, "tete")$tests
      t$valeur[t$grandeur == "p_monte_carlo"] <= 0.05
    }, logical(3L)))
  }, numeric(3L))
  if (stats::qbinom(1 - 1e-4, R, 0.05) == 23 && all(rejets <= 23)) TRUE else paste("rejets :", paste(rejets, collapse = " "))
})

# --- C. refus du plan (points 3.3, 7.4, 9 et 12.1) ----------------------------------------

rp <- function(..., tables = list(tv = T_M)) refus_de(suivre(plan_suivi(...), tables = tables))
verifier("forme du plan (module suivi) : plan_mal_forme, parametre_inconnu, parametre_manquant, parametre_inattendu, parametres_mal_formes, à chaque niveau", {
  p <- plan_suivi()
  r <- function(q) refus_de(suivre(q))
  tous(non_liste = controle(r(1), "plan_mal_forme"), vide = controle(r(list()), "plan_mal_forme"),
       champ = controle(r(c(p, list(validite_usage = 1))), "parametre_inconnu", fragment = "validite_usage"),
       champ_absent = controle(r(retirer(p, "declarations")), "parametre_manquant", fragment = "declarations"),
       etape = controle(r(poser(p, "etapes/brut", list())), "parametre_inconnu", fragment = "brut"),
       etape_absente = controle(r(retirer(p, "etapes/exposition")), "parametre_manquant", fragment = "exposition"),
       suivi = controle(r(poser(p, "suivi", 1)), "parametres_mal_formes"),
       suivi_inconnu = controle(r(poser(p, "suivi/plage_ages", c(60, 65))), "parametre_inconnu"),
       suivi_absent = controle(r(retirer(p, "suivi/niveau")), "parametre_manquant"),
       table = controle(r(poser(p, "suivi/table", "tv")), "parametres_mal_formes"),
       table_inconnu = controle(r(poser(p, "suivi/table/nom", "x")), "parametre_inconnu"),
       origine_absente = controle(r(retirer(p, "suivi/table/origine")), "parametre_manquant"),
       marge_absente = controle(r(retirer(p, "suivi/table/marge")), "parametre_manquant"),
       inattendu = controle(refus_de(suivre_c(X_POS, poser(plan_suivi("construction"), "suivi/table/marge", "sans_marge"))),
                            "parametre_inattendu", fragment = "marge"))
})
verifier("valeurs du bloc suivi : origine, marge, recouvrement hors liste ; clés de table, une ou une par sexe, deux formes égales ; marge incohérente ; niveau ; tranches ; réplications", {
  tous(origine = controle(rp("suivi/table/origine" = "fichier"), "origine_invalide"),
       marge = controle(rp("suivi/table/marge" = NA_character_), "marge_invalide"),
       recouvrement = controle(rp("suivi/recouvrement" = "partiel"), "recouvrement_invalide"),
       cle = controle(rp("suivi/table/cle" = character(0)), "cle_table_invalide", fragment = "cle"),
       meme_cle_encodages = controle(rp(marge = "avec_marge", "suivi/table/cle" = "\u00e9", avant_marge = iconv("\u00e9", "UTF-8", "latin1")),
                                     "marge_incoherente", fragment = "à la fois comme table suivie"),
       avant = controle(rp("suivi/table/avant_marge" = NA_character_), "cle_table_invalide", fragment = "avant_marge"),
       un_sexe = controle(rp("suivi/table/cle" = c(H = "tv")), "cle_table_invalide", fragment = "une table pour chaque sexe (H et F)"),
       sexe_double = controle(rp("suivi/table/cle" = c(H = "a", H = "b")), "cle_table_invalide", fragment = "une table pour chaque sexe (H et F)"),
       cle_vide = controle(rp("suivi/table/cle" = c(H = "a", F = "")), "cle_table_invalide"),
       cle_na = controle(rp("suivi/table/cle" = c(H = "a", F = NA)), "cle_table_invalide"),
       nombres = controle(rp("suivi/table/cle" = c(H = 1, F = 2)), "cle_table_invalide"),
       trois = controle(rp("suivi/table/cle" = c(H = "a", F = "b", F = "c")), "cle_table_invalide"),
       autres_noms = controle(rp("suivi/table/cle" = c(a = "tv")), "cle_table_invalide", fragment = "ou une clé par sexe, nommée H et F"),
       ensemble = controle(rp("suivi/table/cle" = c(H = "a", ensemble = "b")), "cle_table_invalide", fragment = "ou une clé par sexe, nommée H et F"),
       sans_noms = controle(rp("suivi/table/cle" = c("a", "b")), "cle_table_invalide", fragment = "ou une clé par sexe, nommée H et F"),
       avant_par_sexe = controle(rp(marge = "avec_marge", avant_marge = c(H = "a", F = "b")), "cle_table_invalide", fragment = "la même forme que « suivi/table/cle »"),
       avant_unique = controle(rp(marge = "avec_marge", avant_marge = "a", "suivi/table/cle" = c(H = "a", F = "b")), "cle_table_invalide",
                               fragment = "la même forme que « suivi/table/cle »"),
       meme_cle_par_sexe = controle(rp(marge = "avec_marge", avant_marge = c(F = "b", H = "a"), "suivi/table/cle" = c(H = "a", F = "b")),
                                    "marge_incoherente", fragment = "« a », « b » sont données à la fois"),
       sans_marge = controle(rp("suivi/table/avant_marge" = "av"), "marge_incoherente"),
       non_declare = controle(rp(marge = "non_declare", avant_marge = "av"), "marge_incoherente"),
       meme_cle = controle(rp(marge = "avec_marge", avant_marge = "tv"), "marge_incoherente", fragment = "à la fois comme table suivie"),
       niveau = controle(rp("suivi/niveau" = 1), "niveau_invalide"),
       niveau_absent = controle(refus_de(suivre(retirer(plan_suivi(marge = "avec_marge"), "suivi/niveau"))), "parametre_manquant",
                                fragment = "niveau"),
       niveau_chevauchement = controle(rp(recouvrement = "chevauchement", "suivi/niveau" = 0.95), "parametre_inattendu", fragment = "niveau"),
       niveau_inconnu = controle(rp(recouvrement = "inconnu", "suivi/niveau" = 0.95), "parametre_inattendu", fragment = "niveau"),
       tranches_doubles = controle(rp("suivi/tranches_age" = c(0, 0)), "tranches_age_invalides"),
       tranches_hors_plage = controle(rp("suivi/tranches_age" = c(0, 3e9)), "tranches_age_invalides"),
       tranches = controle(rp("suivi/tranches_age" = c(50, 0)), "tranches_age_invalides"),
       tranches_negatives = controle(rp("suivi/tranches_age" = c(-1, 0)), "tranches_age_invalides"),
       tranches_entieres = controle(rp("suivi/tranches_age" = 0L), "tranches_age_invalides"),
       tranches_vides = controle(rp("suivi/tranches_age" = numeric(0)), "tranches_age_invalides"),
       replications = controle(rp("suivi/replications" = 0), "replications_invalides"))
})
verifier("graine et réplications (point 12.1) : requises si et seulement si des tests sont prévus, règle lue dans le plan seul", {
  p <- plan_suivi()
  tests <- tablexp:::tests_prevus_suivi
  bloc <- function(...) tests(plan_suivi(...)$suivi)
  tous(manquante = controle(refus_de(suivre(retirer(p, "graine"))), "graine_manquante"),
       invalide = controle(rp(graine = 1.5), "graine_invalide"),
       inattendue = controle(rp(recouvrement = "inconnu", graine = 1L), "graine_inattendue"),
       marge = controle(rp(marge = "avec_marge", graine = 1L), "graine_inattendue"),
       replications_absentes = controle(refus_de(suivre(retirer(p, "suivi/replications"))), "parametre_manquant"),
       replications_inattendues = controle(rp(recouvrement = "chevauchement", "suivi/replications" = 99), "parametre_inattendu"),
       regle = identical(c(bloc(), bloc(marge = "non_declare"), bloc(marge = "avec_marge"),
                           bloc(marge = "avec_marge", avant_marge = "av"), bloc("construction"), bloc(recouvrement = "inconnu"),
                           bloc("construction", "chevauchement")), c(TRUE, TRUE, FALSE, TRUE, TRUE, FALSE, FALSE)))
})
verifier("partie « observation » : contrôles de la construction réemployés, leurs modules et motifs gardés", {
  tous(transition = controle(rp("transition/arrivee" = "x"), "transition_inconnue", "donnees"),
       periode = controle(rp("periode/debut" = D_("2030-01-01")), "periode_vide", "donnees"),
       ordre = controle(refus_de(suivre(poser(plan_suivi(), "etapes", rev(plan_suivi()$etapes)))), "etapes_hors_ordre", "construire_table"),
       etapes = controle(rp(etapes = 1), "etapes_mal_formees", "construire_table"),
       segmentation = controle(rp(segmentation = "age"), "segmentation_invalide", "donnees"),
       annee = controle(rp(par_annee = TRUE), "par_annee_sans_annee", "donnees"),
       provenance = controle(refus_de(suivre(provenance = 1)), "provenance_invalide", "rapport"),
       texte = controle(rp("declarations/changement_selection" = "\xff"), "texte_plan_non_convertible", "construire_table"),
       cle = controle(rp("suivi/table/cle" = "\xff"), "texte_plan_non_convertible", "construire_table", "suivi/table/cle"))
})
verifier("refus propres au suivi que la couche commune ne porte pas (point 9.2) : transition, montant, convention, exposition centrale absente", {
  tous(transition = controle(rp(transition = list(depart = "en_cours", arrivee = "rachat")), "transition_non_suivie"),
       montant = controle(refus_de(suivre_experience(cbind(JEU_L, m = 1), c(ROLES_L, montant = "m"), plan_suivi(),
                                                     tables_reference = list(tv = T_HF))), "montant_non_suivi"),
       convention = controle(refus_de(suivre_experience(JEU_L, ROLES_L, plan_suivi("etapes/exposition/convention" = "age_atteint_annee"),
                                                        tables_reference = list(tv = T_HF))), "convention_suivi_non_admise"),
       exposition = controle(refus_de(suivre(roles = ROLES_M[names(ROLES_M) != "exposition_centrale"])),
                             "exposition_centrale_absente"))
})
verifier("déclarations (module donnees) : bloc, usage, dates, échéance, période de construction, textes", {
  d <- function(champ, valeur) refus_de(suivre(poser(plan_suivi(), paste0("declarations/", champ), valeur)))
  m <- function(r, motif) controle(r, motif, "donnees")
  tous(bloc = m(refus_de(suivre(retirer(plan_suivi(), "declarations/usage_suivi"))), "declarations_mal_formees"),
       periode_absente = m(refus_de(suivre(retirer(plan_suivi(), "declarations/periode_construction"))), "declarations_mal_formees"),
       periode_inattendue = m(refus_de(suivre_c(X_POS, poser(plan_suivi("construction"), "declarations/periode_construction",
                                                             list(debut = VIDE, fin = VIDE)))), "declarations_mal_formees"),
       usage = m(d("usage_suivi", "tarification"), "usage_suivi_invalide"),
       usage_double = m(d("usage_suivi", c("best_estimate", "best_estimate")), "usage_suivi_invalide"),
       usage_na = m(d("usage_suivi", NA_character_), "usage_suivi_invalide"),
       extraction = m(d("date_extraction", "2024-01-01"), "date_extraction_invalide"),
       certification = m(d("date_certification", D_(NA)), "date_certification_invalide"),
       echeance = m(d("echeance_validite", 1), "echeance_validite_invalide"),
       anterieure = m(rp("declarations/date_certification" = D_("2020-01-02"), "declarations/echeance_validite" = D_("2020-01-01")),
                      "echeance_anterieure_certification"),
       periode = m(d("periode_construction", list(debut = D_("2020-01-02"), fin = D_("2020-01-01"))), "periode_construction_invalide"),
       un_jour = is.null(d("periode_construction", list(debut = D_("2015-01-01"), fin = D_("2015-01-01")))),
       echeance_egale = is.null(rp("declarations/date_certification" = D_("2020-01-01"), "declarations/echeance_validite" = D_("2020-01-01"))),
       statistiques = m(d("statistiques_demandees", ""), "statistiques_demandees_invalides"),
       statistiques_na = m(d("statistiques_demandees", NA_character_), "statistiques_demandees_invalides"),
       selection = m(d("changement_selection", c("a", "b")), "changement_selection_invalide"))
})

# --- D. refus de la table suivie (points 1.2, 2.2, 3, 4.3 et 7.4) ---------------------------

verifier("arguments : table_suivie_absente et table_suivie_inattendue sous les deux origines ; clé absente ou inattendue (contrôle 1.3, module construire_table)", {
  tous(reference = controle(refus_de(suivre(tables = NULL)), "table_suivie_absente"),
       liste_vide = controle(refus_de(suivre(tables = list())), "table_suivie_absente"),
       construction = controle(refus_de(suivre_c(NULL)), "table_suivie_absente"),
       deux = controle(refus_de(suivre(construction = X_POS)), "table_suivie_inattendue"),
       deux_c = controle(refus_de(suivre_experience(JEU_A, ROLES_A, plan_suivi("construction"), tables_reference = list(tv = T_HF),
                                                    construction = X_POS)), "table_suivie_inattendue"),
       cle = controle(refus_de(suivre(tables = list(autre = T_M))), "table_reference_absente", "construire_table", "suivi/table/cle"),
       avant = controle(rp(marge = "avec_marge", avant_marge = "av"), "table_reference_absente", "construire_table", "suivi/table/avant_marge"),
       surplus = controle(refus_de(suivre(tables = list(tv = T_M, z = T_AV))), "table_reference_inattendue", "construire_table"))
})
verifier("table de référence : axe d'année, recette agregats sans date de naissance (#663), sexes ambigus, table avant marge discordante (axe, sexe, âges)", {
  axe <- function(nom) table_reference(stats::setNames(data.frame(60:61, "H", 0.1, 1950L), c("age", "sexe", "qx", nom)),
                                                   "t", "importee", "jeu")
  avant <- function(t) rp(marge = "avec_marge", avant_marge = "av", tables = list(tv = T_M, av = t))
  tous(annee = controle(refus_de(suivre(tables = list(tv = axe("annee")))), "table_annee_non_admise"),
       agregats = controle(refus_de(suivre(tables = list(tv = axe("generation")))), "generation_sans_date_naissance",
                           fragment = c("« tv »", "« agregats »", "date_naissance")),
       agregats_par_sexe = controle(refus_de(suivre(plan_suivi("suivi/table/cle" = c(H = "h", F = "f")), tables = TG_S)), "generation_sans_date_naissance",
                                    fragment = "les tables de clés « h », « f » sont des tables de génération"),
       # table_reference() refuse déjà ce mélange : garde exercée sur un objet formé à la main.
       ambigus = controle(refus_de(tablexp:::table_suivie_reference(
         structure(data.frame(age = 60L, sexe = c("H", "ensemble"), qx = 0.1), class = c("table_reference", "data.frame")),
         "tv", NULL, character(0), "sans_marge")), "table_sexes_ambigus"),
       avant_axe = controle(avant(axe("generation")), "avant_marge_discordante", fragment = "une seule des deux"),
       avant_annee = controle(avant(axe("annee")), "table_annee_non_admise"),
       ages = controle(avant(table_(60:64, 0.1)), "avant_marge_discordante"),
       ages_decales = controle(avant(table_(61:66, 0.1)), "avant_marge_discordante"),
       sexe = controle(avant(table_(60:65, 0.1, "F")), "avant_marge_discordante"))
})
verifier("comparaison : clé non segmentée, modalité absente de la table, tranches incomplètes, attendus hors plage", {
  tous(cle = controle(rp(segmentation = character(0)), "table_cle_non_segmentee", fragment = "sexe"),
       modalite = controle(refus_de(suivre(donnees = JEU_A)), "table_modalite_absente",
                           fragment = c("F", "portefeuille. Pour appliquer une table d'un seul sexe à tous les assurés", "sous la seule modalité « ensemble ».")),
       modalite_construction = {
         r <- refus_de(suivre_c(construire(donnees = JEU_A[JEU_A$sexe == "H", ])))
         fin <- endsWith(conditionMessage(r), "le suivi ne porte alors plus sur tout le portefeuille.")
         if (fin) controle(r, "table_modalite_absente", fragment = "F") else conditionMessage(r) },
       tranches = controle(rp("suivi/tranches_age" = c(60, 65)), "tranches_age_incompletes", fragment = "59"),
       tranches_admises = is.null(rp("suivi/tranches_age" = c(59, 65))),
       plage = controle(refus_de(suivre(donnees = transform(JEU_M, exposition_centrale = replace(exposition_centrale, 2L, 1e160)))),
                        "attendus_hors_plage"))
})

# Refus d'une fonction commune : le même objet sous les deux points d'entrée, au nom
# de ce qui est refusé près. `construction` : refus de construire_table().
REFUSEE <- "la construction est refusée"
commun <- function(donnees, roles, p, motif, module, tables = list(tv = T_HF)) {
  s <- refus_de(suivre_experience(donnees, roles, p, tables_reference = tables))
  x <- refus_de(construire_table(donnees, roles, c(p[intersect(names(p), c("transition", "periode", "delai_declaration", "inventaires", "segmentation", "etapes"))],
                                                   list(validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = character(0))))))
  attendu <- x; attendu$message <- sub(REFUSEE, "le suivi est refusé", x$message, fixed = TRUE)
  tous(construction = controle(x, motif, module, REFUSEE), suivi = controle(s, motif, module, "le suivi est refusé"),
       identique = identical(s, attendu), sans_reste = !grepl(REFUSEE, conditionMessage(s), fixed = TRUE))
}
verifier("refus des fonctions communes : le message dit « le suivi est refusé » ; celui de construire_table() dit toujours « la construction est refusée » ; classe, module, motif et details identiques ; un cas par famille", {
  grille <- D_(c("2019-12-31", "2020-12-31", "2021-12-31", "2022-12-31", "2023-12-31"))
  stocks <- jeu_lignes(list(nom = "stocks_successifs", inventaires = grille))
  roles_s <- c(id_tete = "id_tete", type_ligne = "type_ligne", date_inventaire = "date_inventaire", sexe = "sexe",
               date_naissance = "date_naissance", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
  p_s <- plan_suivi(delai = 0, inventaires = grille, "etapes/exposition/entree_entre_inventaires" = "milieu")
  # Une tête présente aux deux premiers inventaires, décédée avant le troisième.
  vide <- data.frame(id_tete = "A", type_ligne = c("inventaire", "inventaire", "evenement"), date_inventaire = c(grille[1:2], D_(NA)),
                     sexe = "H", date_naissance = D_("1950-03-01"), date_sortie = D_(c(NA, NA, "2021-06-01")), cause_sortie = c(NA, NA, "deces"))
  geant <- function(colonne, v) { d <- JEU_A; d[[colonne]][1:2] <- v; d }
  tous(recettes_concurrentes = commun(cbind(JEU_L, evenements = 1, exposition_centrale = 1), c(ROLES_L, ROLES_A[3:4]), plan_suivi(), "recettes_concurrentes", "donnees"),
       role = commun(cbind(JEU_L, e = 1), c(ROLES_L, etat_depart = "e"), plan_suivi(), "role_non_pris_en_charge", "donnees"),
       role_recette = commun(cbind(JEU_A, i = "a"), c(ROLES_A, id_contrat = "i"), plan_suivi(), "role_non_pris_en_charge", "donnees"),
       annee = commun(JEU_A, ROLES_A, plan_suivi(par_annee = TRUE), "par_annee_sans_annee", "donnees"),
       inventaire = commun(vide, roles_s, plan_suivi(delai = 0, fin = "2021-12-31", inventaires = grille[1:3],
                                                    "etapes/exposition/entree_entre_inventaires" = "milieu"), "inventaire_sans_ligne", "donnees"),
       manquants = commun(stocks, roles_s, retirer(p_s, "inventaires"), "inventaires_manquants", "construire_table"),
       inattendus = commun(JEU_L, ROLES_L, plan_suivi(delai = 0, inventaires = grille), "inventaires_inattendus", "construire_table"),
       convention = commun(JEU_L, ROLES_L, plan_suivi("etapes/exposition/convention" = "age_fourni"), "convention_non_mise_en_oeuvre", "exposition"),
       periode = commun(JEU_L, ROLES_L, plan_suivi(debut = "1990-01-01", fin = "1991-12-31"), "periode_sans_exposition", "exposition"),
       evenements = commun(geant("evenements", 2^31), ROLES_A, plan_suivi(), "evenements_hors_plage", "exposition"),
       exposition = commun(geant("exposition_centrale", 1e308), ROLES_A, plan_suivi(), "exposition_hors_plage", "exposition"),
       denombrement = commun(geant("evenements", 2e9), ROLES_A, plan_suivi(), "denombrement_hors_plage", "exposition"))
})
verifier("table_reference_inattendue : la phrase finale nomme le plan de suivi, ou la construction", {
  s <- refus_de(suivre(tables = list(tv = T_M, z = T_AV)))
  x <- refus_de(construire_table(JEU_A, ROLES_A, X_UNI$fiche$plan, tables_reference = list(tv = T_HF, z = T_AV)))
  fin <- function(r, texte) if (endsWith(conditionMessage(r), texte)) TRUE else conditionMessage(r)
  tous(suivi = fin(s, " : une table de référence n'entre dans le suivi que si le plan de suivi la cite."),
       construction = fin(x, " : une table de référence n'entre dans la construction que si une étape la lit."))
})

# --- E. construction suivie : contrôle avant lecture (points 2.3 à 2.6 et 14) ----------------

verifier("construction, contrôles du module rapport, dans l'ordre : objet, version de fiche, représentation, empreinte, lignes conservées ; messages qui nomment la voie restante", {
  r <- function(x) refus_de(suivre_c(x))
  version <- X_POS; version$fiche$version_fiche <- 7L
  representation <- X_POS; representation$fiche$empreintes$representation_resultat <- "tablexp resultat 0"
  modifie <- X_POS; modifie$table$valeurs$qx[1L] <- 0.5
  lignes <- X_POS; lignes$etapes$donnees$resultat$lignes_conservees <- NULL
  m <- function(x, motif, fragment = NULL) controle(r(x), motif, "rapport", fragment)
  tous(objet = m(S_C, "rapport_objet_invalide"), liste = m(1, "rapport_objet_invalide"),
       version = m(refaire(version), "version_fiche_non_admise", c("7 (integer)", "importee")),
       representation = m(refaire(representation), "representation_resultat_non_admise", c("tablexp resultat 0", "importee")),
       modifie = m(modifie, "objet_modifie"), lignes = m(lignes, "objet_modifie", "lignes_conservees"),
       version_avant_empreinte = m(version, "version_fiche_non_admise"),
       representation_avant_empreinte = m(representation, "representation_resultat_non_admise"))
})
verifier("construction, contrôles du suivi : sans table finale, table pondérée, transition, convention", {
  r <- function(x) refus_de(suivre_c(x))
  ponderee <- X_POS
  ponderee$table$ponderation <- list(role = "montant", nature = "capital", date_mesure = "constant", reassurance = "brut")
  transition <- X_POS; transition$fiche$transition_code <- "en_cours_rachete"
  convention <- X_POS; convention$fiche$convention$retenue <- "age_atteint_annee"
  tous(sans_table = controle(r(construire(positionnement = FALSE)), "table_suivie_sans_table"),
       ponderee = controle(r(refaire(ponderee)), "table_ponderee_non_suivie", fragment = "entreprise"),
       transition = controle(r(refaire(transition)), "table_transition_incompatible"),
       convention = controle(r(refaire(convention)), "table_convention_incompatible"))
})
verifier("versions de fiche suivies (point 2.5) : VERSION_FICHE admise ; toute version de 8 à VERSION_FICHE admise ou exclue nommément ; une version admise autre que la courante est lue, son empreinte refaite", {
  ns <- asNamespace("tablexp")
  autre <- X_POS; autre$fiche$version_fiche <- 9L; autre <- refaire(autre)
  lire <- function(v) tablexp:::controler_construction_suivie(autre, "vivant_decede", "dernier_anniversaire", versions = v)
  tous(courante = ns$VERSION_FICHE %in% ns$VERSIONS_FICHE_SUIVIES,
       couverture = all(seq(8L, ns$VERSION_FICHE) %in% c(ns$VERSIONS_FICHE_SUIVIES, ns$VERSIONS_FICHE_NON_SUIVIES)),
       disjointes = !length(intersect(ns$VERSIONS_FICHE_SUIVIES, ns$VERSIONS_FICHE_NON_SUIVIES)),
       admise = identical(lire(c(8L, 9L))[["fiche/version_fiche"]], 9L),
       refusee = controle(refus_de(lire(8L)), "version_fiche_non_admise", "rapport", "9 (integer)"),
       plusieurs = controle(refus_de(lire(c(7L, 8L))), "version_fiche_non_admise", "rapport", "7, 8 (versions admises"))
})
verifier("table/ponderation absent sous la fiche 8 (04829ca) : lu « sans pondération », même résultat que présent et NULL", {
  ancien <- X_FER
  ancien$table <- ancien$table[names(ancien$table) != "ponderation"]
  tous(absent = !("ponderation" %in% names(ancien$table)),
       resultat = identical(suivre_c(refaire(ancien))$suivi, suivre_c(X_FER)$suivi))
})

# Forme lue d'un chemin, décrite par le test, sans le code du package.
forme_lue <- function(x, chemin) {
  v <- x
  for (s in strsplit(chemin, "/", fixed = TRUE)[[1L]]) {
    if (!(s %in% names(v))) return("absent")
    v <- v[[s]]
  }
  if (is.null(v)) return("NULL")
  if (is.data.frame(v)) return(paste0("data.frame ", paste(names(v), vapply(v, typeof, ""), collapse = ", ")))
  if (is.list(v)) return(paste0("list ", paste(names(v), vapply(v, function(e) class(e)[1L], ""), collapse = ", ")))
  paste0(class(v)[1L], if (class(v)[1L] == "Date") paste0(" ", typeof(v)), if (length(v) == 1L) " unique")
}
# Relevé figé (ADR 0029, point 2.5) : colonnes lues seules pour les data.frame.
# Tout écart impose une annotation de l'ADR, que VERSION_FICHE change ou non.
RELEVE_FORMES <- list(
  "table/cles" = "character", "table/axes" = "character unique",
  "table/valeurs" = "data.frame sexe character, age integer, qx double, etat character",
  "table/marge" = "data.frame sexe character, facteur_marge double",
  "table/ponderation" = "NULL",
  "etapes/marge/resultat/valeurs_marge" = "data.frame sexe character, age integer, qx_avant double",
  "fiche/plan/segmentation" = "character unique",
  "etapes/exposition/resultat/exposition" = "data.frame sexe character, age integer, exposition_centrale double, evenements integer",
  "fiche/version_fiche" = "integer unique", "fiche/versions/tablexp" = "character unique",
  "fiche/empreintes/algorithme" = "character unique", "fiche/empreintes/representation" = "character unique",
  "fiche/empreintes/donnees" = "character unique", "fiche/empreintes/representation_resultat" = "character unique",
  "fiche/empreintes/resultat" = "character unique", "fiche/empreintes/code" = "character unique",
  "fiche/plan/periode" = "list debut Date, fin Date", "fiche/fin_effective" = "Date double unique",
  "fiche/transition_code" = "character unique", "fiche/convention/retenue" = "character unique",
  "fiche/unite_observation" = "character unique", "fiche/validite_usage/date_certification" = "character unique",
  "fiche/validite_usage/echeance_validite" = "character unique", "fiche/validite_usage/usage_declare" = "character unique")
verifier("relevé figé des formes lues (point 2.5) : mêmes chemins que CHEMINS_CONSTRUCTION_SUIVIE ; formes de la construction avec fermeture et marge égales au relevé ; sans marge ni fermeture, NULL et étape absente ; fiche 8, représentation « tablexp resultat 1 »", {
  lues <- c("sexe", "age", "qx", "etat", "facteur_marge", "qx_avant", "exposition_centrale", "evenements")
  reduire <- function(f) {
    if (!startsWith(f, "data.frame ")) return(f)
    m <- strsplit(substring(f, 12L), ", ", fixed = TRUE)[[1L]]
    paste0("data.frame ", paste(m[sub(" .*", "", m) %in% lues], collapse = ", "))
  }
  formes <- lapply(stats::setNames(names(RELEVE_FORMES), names(RELEVE_FORMES)), function(k) forme_lue(X_MAR, k))
  formes <- lapply(formes, reduire)
  ecarts <- names(formes)[!mapply(identical, formes, RELEVE_FORMES)]
  tous(chemins = identical(names(tablexp:::CHEMINS_CONSTRUCTION_SUIVIE), names(RELEVE_FORMES)),
       formes = if (length(ecarts)) paste(ecarts, unlist(formes[ecarts])) else TRUE,
       sans_marge = identical(vapply(c("table/marge", "etapes/marge/resultat/valeurs_marge"),
                                     function(k) forme_lue(X_POS, k), "", USE.NAMES = FALSE), c("NULL", "absent")),
       fiche = identical(X_MAR$fiche$version_fiche, 8L) &&
         identical(X_MAR$fiche$empreintes$representation_resultat, "tablexp resultat 1"))
})
verifier("construction_forme_non_admise : chaque chemin lu, retiré ou d'un autre type (empreinte refaite), est refusé en citant le chemin ; table/ponderation absent admis ; table/zone_fermee, qui n'est pas lu, retiré ou d'un autre type admis (seconde annotation, (r))", {
  r <- function(chemin, x) {
    o <- refus_de(tablexp:::lire_construction_suivie(x))
    if (isTRUE(k <- controle(o, "construction_forme_non_admise", fragment = c(chemin, "importee")))) TRUE else paste(chemin, k)
  }
  chemins <- names(RELEVE_FORMES)
  absents <- vapply(setdiff(chemins, "table/ponderation"), function(k) isTRUE(r(k, retirer(X_MAR, k))), NA)
  types <- vapply(chemins, function(k) isTRUE(r(k, poser(X_MAR, k, TRUE))), NA)
  colonne <- function(chemin, col, valeur) r(chemin, poser(X_MAR, paste0(chemin, "/", col), valeur))
  tous(absents = if (all(absents)) TRUE else names(absents)[!absents], types = if (all(types)) TRUE else names(types)[!types],
       zone_non_lue = is.null(refus_de(suivre_c(refaire(retirer(X_MAR, "table/zone_fermee"))))) &&
         is.null(refus_de(suivre_c(refaire(poser(X_MAR, "table/zone_fermee", TRUE))))),
       colonne_type = colonne("table/valeurs", "age", as.double(X_MAR$table$valeurs$age)),
       colonne_absente = r("table/valeurs", retirer(X_MAR, "table/valeurs/etat")),
       cle = r("table/valeurs", retirer(X_MAR, "table/valeurs/sexe")),
       deces = r("etapes/exposition/resultat/exposition", retirer(X_MAR, "etapes/exposition/resultat/exposition/evenements")),
       axe = r("table/axes", poser(X_MAR, "table/axes", c("age", "generation"))),
       cles_inconnues = r("table/cles", poser(X_MAR, "table/cles", c("transition", "region"))),
       cles_doubles = r("table/cles", poser(X_MAR, "table/cles", c("transition", "sexe", "sexe"))),
       code_na = identical(suivre_c(poser(X_MAR, "fiche/empreintes/code", NA_character_))$fiche$construction_suivie$empreintes$code, NA_character_),
       code_na_logique = r("fiche/empreintes/code", poser(X_MAR, "fiche/empreintes/code", NA)),
       version_na = r("fiche/versions/tablexp", poser(X_MAR, "fiche/versions/tablexp", NA_character_)),
       donnees_na = r("fiche/empreintes/donnees", poser(X_MAR, "fiche/empreintes/donnees", NA_character_)),
       encodage = r("fiche/versions/tablexp", poser(X_MAR, "fiche/versions/tablexp", "\xff")),
       par_suivre = controle(refus_de(suivre_c(poser(X_MAR, "fiche/versions/tablexp", 1))), "construction_forme_non_admise"),
       exposition_facultative = is.null(refus_de(tablexp:::lire_construction_suivie(
         retirer(X_MAR, "etapes/exposition/resultat/exposition/exposition_centrale")))))
})

# --- F. recouvrement (point 8.3) -------------------------------------------------------------

X_LIG <- construire(donnees = JEU_L, roles = ROLES_L, debut = "2020-01-01", fin = "2021-12-31", delai = 180)
ANNEE <- "les périodes de construction et de suivi ont en commun l'année civile"
JOUR <- "la période de construction de la table chevauche celle du suivi"
# Avertissement(s) de recouvrement : texte unique contenant `fragment`, ou aucun.
recouvre <- function(x, fragment = NULL) {
  m <- texte_code(x, "suivi_recouvrement_periodes")
  if (is.null(fragment)) !length(m) else length(m) == 1L && grepl(fragment, m, fixed = TRUE)
}
pc <- function(debut, fin = "2023-12-31", r = "aucun", ...) plan_suivi("construction", r, debut, fin, ...)

verifier("recouvrement au jour, lignes des deux côtés (fin effective de la construction : 04/07/2021, délai de 180 jours) : mêmes données, dernier jour -> recouvrement_contredit, lendemain admis ; autres données, dernier jour -> avertissement, texte du jour seul, lendemain -> rien, bien que l'année soit commune ; recouvrement déclaré -> rien", {
  autres <- JEU_L[-1L, ]
  s <- function(donnees, ...) suivre_c(X_LIG, pc(...), donnees, ROLES_L)
  tous(fin_effective = identical(X_LIG$fiche$fin_effective, D_("2021-07-04")),
       contredit = controle(refus_de(s(JEU_L, "2021-07-04")), "recouvrement_contredit", fragment = c("2021-07-04", "données du suivi")),
       lendemain = recouvre(s(JEU_L, "2021-07-05")), autres = recouvre(s(autres, "2021-07-04"), JOUR),
       autres_lendemain = recouvre(s(autres, "2021-07-05")),
       declare = recouvre(s(JEU_L, "2021-01-01", r = "chevauchement")) && recouvre(s(JEU_L, "2021-01-01", r = "inconnu")))
})
verifier("recouvrement sous « construction », autres agrégats : chevauchement au jour, bornes effectives comprises -> avertissement ; périodes sans année commune -> rien", {
  s <- function(...) suivre_c(X_POS, pc(...))
  tous(dernier_jour = recouvre(s("2019-12-31"), JOUR), lendemain = recouvre(s("2020-01-01")),
       anterieure = recouvre(s("2010-01-01", "2014-12-31")), premier_jour = recouvre(s("2010-01-01", "2015-04-01"), JOUR),
       delai = recouvre(s("2010-01-01", "2015-03-31")))
})
verifier("mêmes agrégats (M1311 ; seconde annotation, (j)) : sans rôle annee, refus quelles que soient les périodes ; avec lui, refus si une année civile est commune, années disjointes admises ; recouvrement déclaré admis", {
  annuel <- rbind(cbind(JEU_A, annee = 2019L), cbind(JEU_A, annee = 2020L))
  roles <- c(ROLES_A, annee = "annee")
  hors <- "annee_hors_periode"
  s <- function(fin, debut_suivi, r = "aucun", plan_fin = "2020-12-31") suivre_c(
    construire(donnees = annuel, roles = roles, debut = "2018-07-01", fin = fin, exclusions = hors),
    pc(debut_suivi, plan_fin, r, delai = 0, "etapes/donnees/exclusions" = hors), annuel, roles)
  sans <- function(...) refus_de(suivre_c(X_POS, pc(...), JEU_A))
  tous(chevauchantes = controle(sans("2019-01-01"), "recouvrement_contredit", fragment = "(aucune année déclarée)"),
       disjointes = controle(sans("2020-01-01"), "recouvrement_contredit", fragment = "(aucune année déclarée)"),
       declare = is.null(sans("2020-01-01", r = "chevauchement")) && is.null(sans("2020-01-01", r = "inconnu")),
       annee_commune = controle(refus_de(s("2019-06-30", "2019-07-01")), "recouvrement_contredit", fragment = "année(s) commune(s) : 2019)"),
       deux_annees = controle(refus_de(s("2020-06-30", "2019-07-01")), "recouvrement_contredit", fragment = "année(s) commune(s) : 2019, 2020)"),
       annees_disjointes = recouvre(s("2019-12-31", "2020-01-01")),
       annee_declaree = recouvre(s("2019-06-30", "2019-07-01", "chevauchement")))
})
verifier("même contenu présenté autrement (M1312 ; seconde annotation, (m)) : agrégats sans année, fichier retrié, décès en integer, ou décès répartis sur un segment ajouté -> refus, avant tout autre refus du calcul ; autres décès, une ligne en moins, chevauchement ou inconnu, rôle annee, construction sans exposition centrale -> admis", {
  r <- function(donnees, plan = plan_suivi("construction"), roles = ROLES_A, x = X_POS) refus_de(suivre_c(x, plan, donnees, roles))
  message_ <- paste("ont les mêmes décès et la même exposition que ceux de la construction dans chacune des 112 cellules : les mêmes décès",
                    "seraient comptés deux fois")
  contenu <- function(...) controle(r(...), "recouvrement_contredit", fragment = message_)
  retrie <- JEU_A[rev(seq_len(nrow(JEU_A))), ]
  un <- floor(JEU_A$evenements / 2)
  segmente <- rbind(transform(JEU_A, segment = "a", evenements = un, exposition_centrale = exposition_centrale * 0.25),
                    transform(JEU_A, segment = "b", evenements = evenements - un, exposition_centrale = exposition_centrale * 0.75))
  roles_s <- c(ROLES_A, segment = "segment")
  # Construction par sexe de table sans sexe, suivi sans sexe : âge seul commun.
  par_age <- stats::aggregate(cbind(evenements, exposition_centrale) ~ age, JEU_A, sum)
  # Construction sur les agrégats mêmes que donne le suivi en lignes.
  du_suivi <- suivre_experience(JEU_L, ROLES_L, plan_suivi(), tables_reference = list(tv = T_HF))$etapes$exposition$resultat$exposition
  du_suivi <- du_suivi[c("sexe", "age", "evenements", "exposition_centrale")]
  sans <- X_POS; sans$etapes$exposition$resultat$exposition$exposition_centrale <- NULL
  roles_an <- c(ROLES_A, annee = "annee")
  tous(retrie = contenu(retrie), entiers = contenu(transform(JEU_A, evenements = as.integer(evenements))),
       segment = contenu(segmente, plan_suivi("construction", segmentation = c("sexe", "segment")), roles_s),
       premier = contenu(retrie, plan_suivi("construction", "suivi/tranches_age" = 100)),
       sans_sexe = controle(r(par_age, plan_suivi("construction", segmentation = character(0)), ROLES_A[-1L], X_UNI), "recouvrement_contredit",
                            fragment = "chacune des 56 cellules"),
       construction_lignes = is.null(r(X_LIG$etapes$exposition$resultat$exposition[c("sexe", "age", "evenements", "exposition_centrale")],
                                       pc("2022-01-01"), x = X_LIG)),
       autres_deces = is.null(r(JEU_N)), ligne_en_moins = is.null(r(retrie[-1L, ])),
       chevauchement = is.null(r(retrie, plan_suivi("construction", "chevauchement"))), inconnu = is.null(r(retrie, plan_suivi("construction", "inconnu"))),
       suivi_lignes = is.null(refus_de(suivre_c(construire(donnees = du_suivi), plan_suivi("construction"), JEU_L, ROLES_L))),
       annee = is.null(r(cbind(retrie, annee = 2021L), roles = roles_an)), sans_centrale = is.null(r(retrie, x = refaire(sans))))
})
verifier("même contenu, cellule à décès sans exposition centrale (exposition initiale déclarée) : elle est comparée ; fichier retrié -> refus ; un décès de plus dans cette seule cellule -> admis", {
  jeu <- transform(JEU_A, exposition_initiale = exposition_centrale + evenements + 1)
  k <- nrow(jeu)
  jeu$exposition_centrale[k] <- 0; jeu$evenements[k] <- 3
  roles <- c(ROLES_A, exposition_initiale = "exposition_initiale")
  x <- construire(donnees = jeu, roles = roles)
  r <- function(d) refus_de(suivre_c(x, plan_suivi("construction"), d[rev(seq_len(k)), ], roles))
  tous(retrie = controle(r(jeu), "recouvrement_contredit", fragment = "chacune des 112 cellules"),
       un_deces = is.null(r(transform(jeu, evenements = evenements + (seq_len(k) == k)))))
})
verifier("même contenu, seuil sur l'exposition : max(1e-12 ; 8 n eps) en relatif, n lignes de la plus longue des deux tables ; juste au-dessous refusé, juste au-dessus admis ; cellules vides ignorées ; somme par cellule", {
  t_ <- function(n, facteur = 1, parts = 1L) data.frame(age = rep(seq_len(n), each = parts), evenements = 1L, exposition_centrale = 3 * facteur / parts)
  refuse <- function(a, b) !is.null(refus_de(tablexp:::controler_contenu_suivi(a, character(0), b)))
  # n = 2 : seuil 1e-12 ; n = 2000 : 8 n eps = 3,55e-12.
  court <- function(e) refuse(t_(2L, 1 + e), t_(2L))
  long <- function(e) { b <- t_(1000L, parts = 2L); refuse(transform(t_(1000L, 1 + e), evenements = 2L), b) }
  inverse <- function(e) { a <- t_(1000L, 1 + e, parts = 2L); refuse(a, transform(t_(1000L), evenements = 2L)) }
  vide <- rbind(t_(2L), data.frame(age = 9L, evenements = 0L, exposition_centrale = 0))
  rang <- transform(t_(3L), evenements = 1:3, exposition_centrale = c(5, 6, 7))
  un_seul <- t_(2L); un_seul$exposition_centrale[2L] <- 3 * (1 + 1e-9)
  tous(court = court(9e-13) && !court(1.1e-12) && court(-9e-13) && !court(-1.1e-12), long = long(3.3e-12) && !long(3.8e-12),
       inverse = inverse(3.3e-12) && !inverse(3.8e-12), vide = refuse(vide, t_(2L)) && refuse(t_(2L), vide),
       ordre = refuse(rang, rang[3:1, ]) && !refuse(rang, transform(rang, evenements = rev(evenements))),
       une_cellule = !refuse(un_seul, t_(2L)), autre_age = !refuse(transform(t_(2L), age = age + 1L), t_(2L)),
       absente = is.null(tablexp:::controler_contenu_suivi(t_(2L), character(0), NULL)))
})
verifier("année civile commune sans chevauchement au jour (seconde annotation, (k)) : avertissement propre si un côté au moins est en agrégats, une fois ; ni pour des années disjointes, ni sous un recouvrement déclaré ; texte du jour seul en cas de chevauchement au jour", {
  x <- construire(fin = "2020-06-30")
  reference <- function(debut, fin, r = "aucun", ...) suivre(plan_suivi(recouvrement = r, debut = "2020-07-01",
    "declarations/periode_construction" = list(debut = debut, fin = fin)), ...)
  tous(deux_agregats = recouvre(suivre_c(x, pc("2020-07-01")), paste(ANNEE, "2020,")),
       construction_agregats = recouvre(suivre_c(x, pc("2020-07-01"), JEU_L, ROLES_L), ANNEE),
       suivi_agregats = recouvre(suivre_c(X_LIG, pc("2021-07-05")), paste(ANNEE, "2021,")),
       disjointes = recouvre(suivre_c(x, pc("2021-01-01"))), jour = recouvre(suivre_c(x, pc("2020-06-30")), JOUR),
       declare = recouvre(suivre_c(x, pc("2020-07-01", r = "chevauchement"))) && recouvre(suivre_c(x, pc("2020-07-01", r = "inconnu"))),
       reference = recouvre(reference(D_("2015-01-01"), D_("2020-06-30")), ANNEE) && recouvre(reference(VIDE, D_("2020-03-31")), ANNEE),
       reference_disjointe = recouvre(reference(D_("2015-01-01"), D_("2019-12-31"))) && recouvre(reference(D_("2019-01-01"), VIDE)),
       reference_declaree = recouvre(reference(D_("2015-01-01"), D_("2020-06-30"), "inconnu")),
       reference_lignes = recouvre(reference(D_("2015-01-01"), D_("2020-06-30"), donnees = JEU_L, roles = ROLES_L, tables = list(tv = T_HF))))
})
verifier("recouvrement sous « reference » : période de construction déclarée qui chevauche le suivi -> avertissement sous « aucun » seulement ; une seule borne compte pour un jour ; aucune valeur changée", {
  s <- function(debut, fin, r = "aucun") suivre(plan_suivi(recouvrement = r, "declarations/periode_construction" = list(debut = debut, fin = fin)))
  avertit <- function(...) "suivi_recouvrement_periodes" %in% codes(s(...))
  tous(oui = avertit(D_("2015-01-01"), D_("2020-01-01")), non = !avertit(D_("2015-01-01"), D_("2019-12-31")),
       fin_seule = avertit(VIDE, D_("2021-06-30")) && !avertit(VIDE, D_("2019-12-31")),
       debut_seul = avertit(D_("2021-06-30"), VIDE) && !avertit(D_("2015-01-01"), VIDE), vide = !avertit(VIDE, VIDE),
       inconnu = !avertit(D_("2015-01-01"), D_("2020-01-01"), "inconnu"),
       neutre = identical(s(D_("2015-01-01"), D_("2020-01-01"))$suivi, suivre()$suivi))
})

# --- G. avertissements (point 7.5) ------------------------------------------------------------

verifier("cas sans défaut : aucun avertissement du suivi", {
  p <- plan_suivi(debut = "2023-01-01", fin = "2024-03-30", delai = 90)
  identical(codes(suivre(p, donnees = JEU_M[2L, ])), character(0))
})
verifier("suivi_ages_non_compares : un par table, table et motifs cités, nombre de décès ; aucun si les cellules non comparées n'ont pas de décès", {
  a <- S_M$avertissements[S_M$avertissements$code == "suivi_ages_non_compares", ]
  tous(nombre = identical(a$nombre, c(7L, 5L)), table = all(startsWith(a$message, c("Table suivie", "Table avant marge"))),
       motif = grepl("taux_table_egal_un : 2", a$message[1L], fixed = TRUE) && !grepl("taux_table_egal_un", a$message[2L], fixed = TRUE),
       sans_deces = !("suivi_ages_non_compares" %in% codes(suivre(donnees = JEU_M[c(2L, 4L), ]))))
})
verifier("suivi_table_avec_marge : marge déclarée, ou facteur autre que 1 dans la construction, tables sous marge seules citées ; ni sous une marge neutre partout, ni sous « non_declare »", {
  a <- S_C$avertissements; m <- a$message[a$code == "suivi_table_avec_marge"]
  tous(construction = identical(nombre(S_C, "suivi_table_avec_marge"), 1L) && grepl("F", m, fixed = TRUE) && !grepl("H", m, fixed = TRUE),
       abattement = identical(nombre(suivre_c(construire(marge = marge_de(c(1, 0.9)))), "suivi_table_avec_marge"), 1L),
       neutre = !("suivi_table_avec_marge" %in% codes(suivre_c(X_NEU))),
       non_declare = !("suivi_table_avec_marge" %in% codes(suivre(plan_suivi(marge = "non_declare")))))
})
verifier("suivi_table_avec_marge sous « reference » : table avant marge inconnue, deux sexes sous marge ou table sans sexe -> table citée ; marge sur F seul -> F cité, non H ; taux identiques (identical(), sans tolérance) -> admis, texte propre ; marge et table testée inchangées", {
  s <- function(avant, tables, donnees = JEU_A) suivre(plan_suivi(marge = "avec_marge", avant_marge = avant), donnees, tables = tables)
  m <- function(x) { t <- texte_code(x, "suivi_table_avec_marge"); if (length(t) == 1L) t else "pas un seul avertissement" }
  avec <- function(f) { t <- T_HF; t$qx <- t$qx * ifelse(t$sexe == "F", f[2L], f[1L]); list(tv = T_HF, av = t) }
  table_citee <- "avec marge (table de clé « tv ») : pour les tables citées"
  a <- function(texte, fragment) grepl(fragment, texte, fixed = TRUE)
  memes <- s("av", avec(c(1, 1)))
  un <- T_HF; un$qx[1L] <- un$qx[1L] * (1 + 2^-52)
  tous(inconnue = a(m(s(character(0), list(tv = T_HF))), table_citee), deux = a(m(s("av", avec(c(0.9, 0.9)))), table_citee),
       femmes = a(m(s("av", avec(c(1, 0.9)))), "(table de clé « tv », sexe = « F »)"),
       une_modalite = a(m(s("av", list(tv = T_M, av = T_AV), JEU_M)), table_citee),
       sans_sexe = a(m(s("av", list(tv = table_(40:95, 0.01, "ensemble"), av = table_(40:95, 0.02, "ensemble")))), table_citee),
       memes = a(m(memes), "a exactement les mêmes taux") && a(m(memes), "« av »") && !a(m(memes), "pour les tables citées"),
       sans_tolerance = a(m(s("av", list(tv = T_HF, av = un))), paste0("sexe = « ", un$sexe[1L], " »")),
       parametres = identical(memes$suivi$parametres[c("marge", "table_testee")], list(marge = "avec_marge", table_testee = "avant_marge")))
})
verifier("suivi_table_unique_par_sexe : table sans la clé sexe, observations par sexe, sous les deux origines ; non sans segmentation par sexe", {
  t_e <- list(tv = table_(40:95, 0.01, "ensemble"))
  s <- suivre(donnees = JEU_A, tables = t_e)
  tous(reference = "suivi_table_unique_par_sexe" %in% codes(s) && identical(s$suivi$parametres$cles_appariement, character(0)),
       construction = "suivi_table_unique_par_sexe" %in% codes(suivre_c(X_UNI)),
       sans_sexe = !("suivi_table_unique_par_sexe" %in% codes(suivre(plan_suivi(segmentation = character(0)), donnees = JEU_A,
                                                                    tables = t_e))))
})
verifier("suivi_modalite_sans_observation et suivi_unite_differente", {
  h <- suivre(donnees = JEU_A[JEU_A$sexe == "H", ], tables = list(tv = T_HF))
  u <- suivre_c(X_POS, donnees = JEU_L, roles = ROLES_L)
  tous(modalite = identical(nombre(h, "suivi_modalite_sans_observation"), 1L),
       toutes = !("suivi_modalite_sans_observation" %in% codes(suivre_c(X_POS))),
       unite = grepl("agrégats", texte_code(u, "suivi_unite_differente"), fixed = TRUE),
       suivi_seul_en_agregats = grepl("l'une n'est pas déterminée", texte_code(suivre_c(X_LIG), "suivi_unite_differente"), fixed = TRUE),
       deux_connues = grepl("nombre de contrats par tête", texte_code(suivre_c(X_LIG, donnees = JEU_L, roles = ROLES_L[names(ROLES_L) != "id_tete"]),
                                                                    "suivi_unite_differente"), fixed = TRUE),
       meme_unite = !("suivi_unite_differente" %in% codes(suivre_c(X_POS))))
})
verifier("période effective : suivi_delai_nul, suivi_duree_non_annuelle, suivi_annee_incomplete, suivi_annees_non_produites, jugés après le délai ; début un 29 février", {
  a <- function(...) codes(suivre(plan_suivi(...), donnees = JEU_M[2L, ]))
  dates <- c("suivi_delai_nul", "suivi_duree_non_annuelle", "suivi_annee_incomplete", "suivi_annees_non_produites")
  est <- function(x, attendus) identical(intersect(dates, x), attendus)
  annuel <- transform(JEU_M[c(2L, 2L), ], annee = c(2020L, 2021L))
  b <- function(...) suivre(plan_suivi(delai = 0, par_annee = TRUE, ...), donnees = annuel, roles = c(ROLES_A, annee = "annee"))
  tous(une_annee = est(a(fin = "2020-12-31", delai = 0), dates[1L]),
       delai = est(a(fin = "2020-12-31", delai = 180), dates[2L]),
       decalee = est(a(debut = "2020-07-01", fin = "2021-06-30", delai = 0), dates[c(1L, 4L)]),
       plusieurs = est(a(fin = "2021-12-31", delai = 0), dates[c(1L, 4L)]), par_annee = est(codes(b(fin = "2021-12-31")), dates[1L]),
       dix_huit_mois = est(a(fin = "2021-06-30", delai = 0), dates[c(1L, 2L, 4L)]),
       incomplete = est(codes(b(fin = "2021-06-30")), dates[1:3]) && identical(nombre(b(fin = "2021-06-30"), "suivi_annee_incomplete"), 1L),
       bissextile = est(a(debut = "2020-02-29", fin = "2021-02-28", delai = 0), dates[c(1L, 4L)]),
       nombre = identical(nombre(b(debut = "2020-07-01", fin = "2022-06-30"), "suivi_annee_incomplete"), 2L))
})
verifier("listes fermées : codes d'avertissement et de refus du suivi", {
  u <- tablexp:::ETATS_CELLULE_SUIVI
  tous(etats = identical(u, c("sans_exposition", "age_hors_table", "generation_hors_table", "evenement_sans_exposition",
                              "taux_table_egal_un", "evenement_sous_taux_nul", "taux_table_nul", "retenue")),
       plafond = identical(tablexp:::ETATS_PLAFOND_SUIVI, c("produite", "sans_objet", "sans_intervalle")),
       structure = identical(tablexp:::ETATS_STRUCTURE_SUIVI, c("produite", "construction_inconnue", "exposition_centrale_absente", "cle_non_commune")),
       usages = identical(tablexp:::USAGES_SUIVI, c("suivi_certification", "best_estimate")),
       inconnue = !is.null(erreur_de(tablexp:::controler_replications(9, "autre"))))
})

# --- I. table de génération : axe de l'année de naissance (#663 ; point 4) ---------------------

# TGH05 et TGF05 réunies en une table à deux sexes ; plan en lignes, par année.
TG <- local({
  e <- lapply(c(TGH05 = "TGH05", TGF05 = "TGF05"), table_embarquee)
  l <- lapply(list(e[["TGH05"]], e[["TGF05"]]), function(t) data.frame(age = t$age, sexe = t$sexe, generation = t$generation, qx = t$qx))
  table_reference(do.call(rbind, l), "TGH05 et TGF05", "importee", "tables embarquées TGH05 et TGF05, réunies par le test")
})
table_gen <- function(age, generation, qx, sexe = "H", nom = "g")
  table_reference(data.frame(age = age, sexe = sexe, generation = generation, qx = qx), nom, "importee",
                  "valeurs écrites dans tests/unitaires/test_suivi.R")
suivre_g <- function(tables = list(tv = TG), plan = plan_suivi(par_annee = TRUE), donnees = JEU_L, roles = ROLES_L)
  suivre_experience(donnees, roles, plan, tables_reference = tables)
# Jeu JEU_L, plus deux têtes nées un 29 février, dont un décès, et une née un 1er janvier.
JEU_G <- rbind(JEU_L[names(JEU_L) != "groupe"], local({
  d <- JEU_L[rep(1L, 3L), names(JEU_L) != "groupe"]
  d$id_contrat <- max(JEU_L$id_contrat) + 1:3; d$id_tete <- max(JEU_L$id_tete) + 1:3
  d$sexe <- c("H", "F", "F")
  d$date_naissance <- D_(c("1948-02-29", "1952-02-29", "1950-01-01"))
  d$date_entree <- D_(c("2019-06-01", "2020-03-15", "2021-02-28"))
  d$date_sortie <- D_(c("2022-02-28", NA, NA)); d$cause_sortie <- c("deces", "en_cours", "en_cours")
  d
}))
# Attendus calculés tête par tête, en jours, sans fonction du package : pour chaque âge
# x, jours observés entre l'anniversaire x et le suivant (1er mars pour un 29 février
# hors année bissextile), rapportés à la durée de cette année d'âge, fois -ln(1 - q) lu
# à (sexe, année de naissance, x) ; découpés par année civile. Lignes : morceaux.
morceaux_individuels <- function(jeu, table, debut, fin) {
  q <- new.env()
  for (i in seq_len(nrow(table))) assign(paste(table$sexe[i], table$generation[i], table$age[i]), table$qx[i], envir = q)
  anniversaire <- function(n, x) {
    an <- as.integer(substr(n, 1L, 4L)) + x
    mj <- substr(n, 6L, 10L)
    bissextile <- (an %% 4 == 0 & an %% 100 != 0) | an %% 400 == 0
    as.numeric(as.Date(ifelse(mj == "02-29" & !bissextile, sprintf("%d-03-01", an), sprintf("%d-%s", an, mj))))
  }
  annees <- as.integer(substr(debut, 1L, 4L)):as.integer(substr(fin, 1L, 4L))
  premiers <- as.numeric(as.Date(sprintf("%d-01-01", c(annees, max(annees) + 1L))))
  do.call(rbind, lapply(seq_len(nrow(jeu)), function(i) {
    n <- format(jeu$date_naissance[i], "%Y-%m-%d")
    a <- max(as.numeric(jeu$date_entree[i]), as.numeric(as.Date(debut)))
    b <- min(as.numeric(jeu$date_sortie[i]), as.numeric(as.Date(fin)) + 1, na.rm = TRUE)
    if (a >= b) return(NULL)
    bornes <- anniversaire(n, 0:121)
    g <- expand.grid(x = which(bornes[-122L] < b & bornes[-1L] > a), k = seq_along(annees))
    jours <- pmin(b, bornes[g$x + 1L], premiers[g$k + 1L]) - pmax(a, bornes[g$x], premiers[g$k])
    g <- g[jours > 0, ]; jours <- jours[jours > 0]
    naissance <- as.integer(substr(n, 1L, 4L))
    E <- jours / (bornes[g$x + 1L] - bornes[g$x])
    qx <- vapply(paste(jeu$sexe[i], naissance, g$x - 1L), function(k) if (exists(k, envir = q, inherits = FALSE)) get(k, envir = q) else NA_real_, 0)
    data.frame(sexe = jeu$sexe[i], generation = naissance, age = g$x - 1L, annee = annees[g$k], E = E, A = E * -log(1 - qx))
  }))
}
# Plan : période du 01/01/2020 au 31/12/2023, délai de 90 jours, donc fin le 02/10/2023.
S_G <- suivre_g(donnees = JEU_G)
IND <- morceaux_individuels(JEU_G, TG, "2020-01-01", "2023-10-02")
verifier("table de génération (contre-calcul individuel en jours, sans code du package, écart relatif < 1e-12) : portefeuille mixte sous TGH05 et TGF05, exposition et attendus du global, par sexe, par année, et par âge, année de naissance, année et sexe", {
  l <- S_G$suivi$resultat$lignes
  c_ <- S_G$suivi$resultat$cellules
  r <- c_[c_$etat == "retenue", ]
  cle <- function(d) paste(d$sexe, d$generation, d$age, d$annee)
  s <- rowsum(as.matrix(IND[c("E", "A")]), cle(IND))
  s <- s[match(cle(r), rownames(s)), ]
  ecart <- function(x, y) max(abs(x / y - 1))
  par <- function(k) rowsum(IND$A, IND[[k]])[, 1L]
  sans <- suivre_g(plan = plan_suivi(), donnees = JEU_G)$suivi$resultat
  c_sans <- names(sans$cellules)[1:3]; sans <- sans$lignes[1L, ]
  tous(fin = identical(format(S_G$fiche$fin_effective), "2023-10-02"), toutes_lues = !anyNA(IND$A),
       non_vide = nrow(r) > 500L && l$observes[1L] > 40L, sexes = identical(lignes_de(S_G, "sexe")$sexe, c("F", "H")),
       global = ecart(l$attendus[1L], sum(IND$A)) < 1e-12 && ecart(l$exposition_centrale[1L], sum(IND$E)) < 1e-12,
       par_sexe = ecart(lignes_de(S_G, "sexe")$attendus, par("sexe")) < 1e-12,
       par_annee = ecart(lignes_de(S_G, "annee")$attendus, par("annee")) < 1e-12,
       sans_annee = ecart(sans$attendus, l$attendus[1L]) < 1e-12 && identical(sans$observes, l$observes[1L]) &&
         identical(c_sans, c("sexe", "age", "generation")),
       cellules = nrow(r) == length(unique(cle(IND))) && ecart(r$attendus, s[, "A"]) < 1e-12 && ecart(r$exposition_centrale, s[, "E"]) < 1e-12)
})
verifier("table de génération, objet : colonne generation (integer) après l'année ; cellules dans l'ordre segment, âge, année, génération, taux lu à la clé exacte ; axe_table ; plan, fiche et étape donnees sans la clé ; empreinte recalculée ; rejeu identical() ; rapport écrit", {
  c_ <- S_G$suivi$resultat$cellules
  k <- match(paste(c_$sexe, c_$generation, c_$age), paste(TG$sexe, TG$generation, TG$age))
  m <- suivre_g(list(tv = T_HF), donnees = JEU_G)
  rj <- rejouer_fiche(JEU_G, S_G$fiche, tables_reference = list(tv = TG))
  tous(colonnes = identical(names(c_), c("sexe", "age", "annee", "generation", "exposition_centrale", "evenements", "qx_table", "attendus",
                                         "etat", "etat_age")) && is.integer(c_$generation),
       ordre = identical(order(c_$sexe, c_$age, c_$annee, c_$generation, method = "radix"), seq_len(nrow(c_))),
       taux = !anyNA(k) && identical(c_$qx_table, TG$qx[k]),
       parametres = identical(S_G$suivi$parametres[c("cles_appariement", "axe_table")], list(cles_appariement = "sexe", axe_table = "generation")),
       plan = identical(S_G$fiche$plan, m$fiche$plan) && identical(S_G$etapes$donnees, m$etapes$donnees),
       exposition = identical(S_G$etapes$exposition$parametres$segmentation, c("sexe", "generation")),
       empreinte = identical(S_G$fiche$empreintes$resultat, tablexp:::empreinte_resultat(S_G, "suivi")),
       rejeu = identical(sans_execution(rj$suivi), sans_execution(S_G)), rapport = is.raw(ecrire_rapport(S_G)))
})
verifier("table de génération constante par génération (identité avec la table du moment) : mêmes décès, lignes et table par âge égales à 1e-12 ; exposition réunie sur les générations égale à celle du suivi ordinaire ; segments", {
  g <- 1900:2000
  cst <- table_gen(rep(T_HF$age, length(g)), rep(g, each = nrow(T_HF)), rep(T_HF$qx, length(g)), rep(T_HF$sexe, length(g)))
  roles <- c(ROLES_L, segment = "groupe")
  p <- plan_suivi(par_annee = TRUE, segmentation = c("sexe", "segment"), "suivi/tranches_age" = c(0, 60, 75))
  a <- suivre_g(list(tv = cst), p, roles = roles)
  b <- suivre_g(list(tv = T_HF), p, roles = roles)
  cles <- c("regroupement", "sexe", "segment", "annee", "tranche_debut", "observes", "etat")
  proche <- function(x, y, colonnes) isTRUE(all.equal(x[colonnes], y[colonnes], tolerance = 1e-12))
  la <- a$suivi$resultat; lb <- b$suivi$resultat
  ea <- a$etapes$exposition$resultat$exposition; eb <- b$etapes$exposition$resultat$exposition
  cle <- function(d) paste(d$sexe, d$segment, d$age, d$annee)
  s <- rowsum(as.matrix(ea[c("exposition_centrale", "evenements")]), cle(ea))[cle(eb[eb$exposition_centrale > 0, ]), ]
  eb <- eb[eb$exposition_centrale > 0, ]
  tous(lignes = identical(la$lignes[cles], lb$lignes[cles]) && proche(la$lignes, lb$lignes, c("exposition_centrale", "attendus", "rapport", "borne_inf", "borne_sup")),
       ages = identical(la$ages[c("sexe", "age", "observes")], lb$ages[c("sexe", "age", "observes")]) && proche(la$ages, lb$ages, c("exposition_centrale", "attendus")),
       tests = proche(la$tests, lb$tests, "valeur"), structure = proche(la$structure, lb$structure, c("modalite", "exposition_centrale", "attendus")),
       exposition = isTRUE(all.equal(unname(s), unname(as.matrix(eb[c("exposition_centrale", "evenements")])), tolerance = 1e-12)),
       motif_absent = !("generation_hors_table" %in% lb$non_compares$motif) && !("generation" %in% names(lb$cellules)))
})
# Table des générations 1950 (70 à 72 ans) et 1951 (70 et 71 ans, q = 1 à 71 ans) ;
# têtes observées toute l'année 2021, une par cas, par année de naissance.
T_2 <- table_gen(c(70, 71, 72, 70, 71), c(1950, 1950, 1950, 1951, 1951), c(0.1, 0.2, 0.3, 0.4, 1))
JEU_2 <- data.frame(id_contrat = 1:5, id_tete = 1:5, sexe = "H", date_naissance = D_(c("1949-01-01", "1950-01-01", "1951-01-01", "1948-01-01", "1952-01-01")),
                    date_entree = D_("2021-01-01"), date_sortie = D_(c("2021-07-01", NA, NA, NA, NA)),
                    cause_sortie = c("deces", rep("en_cours", 4L)))
plan_2 <- function(...) plan_suivi(debut = "2021-01-01", fin = "2021-12-31", delai = 0, "suivi/tranches_age" = 0, ...)
verifier("cellules sans valeur (valeur calculée à la main) : generation_hors_table si l'année de naissance manque à la table, age_hors_table si elle n'y manque qu'à cet âge ; décomptes par motif, identité, avertissement", {
  d <- JEU_2; d$date_naissance[4L] <- D_("1950-07-01"); d$date_entree[4L] <- D_("2021-07-01")
  # Tête 4, née le 01/07/1950 : 71 ans du 01/07/2021 au 31/12/2021 ; une sixième, de la même génération, à 69 ans en 2020.
  d <- rbind(d, transform(d[2L, ], id_contrat = 6L, id_tete = 6L, date_naissance = D_("1950-12-31"), date_entree = D_("2020-01-01"), date_sortie = D_("2020-12-31"), cause_sortie = "rachat"))
  s <- suivre_g(list(tv = T_2), plan_suivi(debut = "2020-01-01", fin = "2021-12-31", delai = 0, "suivi/tranches_age" = 0), d)
  c_ <- s$suivi$resultat$cellules
  c_ <- c_[c_$exposition_centrale > 0, ]
  nc <- s$suivi$resultat$non_compares
  # Jours : tête 1, 181 sur 365 ; tête 4, 184 sur 365 ; tête 6, 365 sur une année d'âge de 366.
  tous(etats = identical(paste(c_$generation, c_$age, c_$etat), c("1950 69 age_hors_table", "1952 69 generation_hors_table", "1951 70 retenue",
                                                                  "1950 71 retenue", "1949 72 generation_hors_table")),
       motifs = identical(nc$motif, c("age_hors_table", "generation_hors_table", "evenement_sans_exposition", "taux_table_egal_un",
                                      "evenement_sous_taux_nul", "taux_table_nul")),
       decomptes = identical(nc$cellules, c(1L, 2L, 0L, 0L, 0L, 0L)) && identical(nc$evenements, c(0L, 1L, 0L, 0L, 0L, 0L)) &&
         isTRUE(all.equal(nc$exposition_centrale[1:2], c(365 / 366, 1 + 181 / 365), tolerance = 1e-12)),
       attendus = isTRUE(all.equal(s$suivi$resultat$lignes$attendus[1L], -log(0.6) - (1 + 184 / 365) * log(0.8), tolerance = 1e-12)),
       identite = identical(s$suivi$diagnostics$identite$non_compares[1:2], c(3, 1)) && identical(s$suivi$diagnostics$identite$recus[1:2], c(5, 1)),
       avertissement = grepl("generation_hors_table : 1", texte_code(s, "suivi_ages_non_compares"), fixed = TRUE))
})
verifier("motif d'une cellule sans valeur (valeur calculée à la main) : année de naissance jugée d'abord, dans la modalité de sexe ; âge ensuite, dans cette année ; table de génération 1950 pour H et 1951 pour F", {
  t <- table_gen(c(70, 71, 69, 70), c(1950, 1950, 1951, 1951), c(0.1, 0.2, 0.3, 0.4), c("H", "H", "F", "F"))
  # H né en 1951, décédé à 70 ans : 1951 n'existe que pour F. F née en 1951, à 71 ans en 2022 : 71 n'existe que pour 1950.
  d <- data.frame(id_contrat = 1:3, id_tete = 1:3, sexe = c("H", "H", "F"), date_naissance = D_(c("1951-01-01", "1950-01-01", "1951-01-01")),
                  date_entree = D_("2021-01-01"), date_sortie = D_(c("2021-07-01", "2022-01-01", NA)), cause_sortie = c("deces", "rachat", "en_cours"))
  s <- suivre_g(list(tv = t), plan_suivi(debut = "2021-01-01", fin = "2022-12-31", delai = 0, "suivi/tranches_age" = 0), d)
  c_ <- s$suivi$resultat$cellules
  c_ <- c_[c_$exposition_centrale > 0, ]
  nc <- s$suivi$resultat$non_compares
  tous(etats = identical(paste(c_$sexe, c_$generation, c_$age, c_$evenements, c_$etat),
                         c("F 1951 70 0 retenue", "F 1951 71 0 age_hors_table", "H 1951 70 1 generation_hors_table", "H 1950 71 0 retenue")),
       motifs = identical(nc$motif[1:2], c("age_hors_table", "generation_hors_table")),
       decomptes = identical(nc$cellules[1:2], c(1L, 1L)) && identical(nc$evenements[1:2], c(0L, 1L)) &&
         isTRUE(all.equal(nc$exposition_centrale[1:2], c(1, 181 / 365), tolerance = 1e-12)))
})
verifier("table de génération, refus : aucune cellule comparable (sans valeur des deux motifs comptés), modalité de sexe absente, table par année calendaire, clé non segmentée ; stocks successifs admis", {
  aucune <- refus_de(suivre_g(list(tv = T_2), plan_2(), JEU_2[c(1L, 4L), ]))
  annee <- table_reference(data.frame(age = 70:72, sexe = "H", annee = 2021L, qx = 0.1), "a", "importee", "jeu")
  grille <- D_(c("2019-12-31", "2020-12-31", "2021-12-31", "2022-12-31", "2023-12-31"))
  stocks <- suivre_g(plan = plan_suivi(delai = 0, par_annee = TRUE, inventaires = grille, "etapes/exposition/entree_entre_inventaires" = "milieu"),
                     donnees = jeu_lignes(list(nom = "stocks_successifs", inventaires = grille)),
                     roles = c(id_tete = "id_tete", type_ligne = "type_ligne", date_inventaire = "date_inventaire", sexe = "sexe",
                               date_naissance = "date_naissance", date_sortie = "date_sortie", cause_sortie = "cause_sortie"))
  c_ <- stocks$suivi$resultat$cellules
  tous(aucune = controle(aucune, "aucune_cellule_comparable", fragment = "(2 cellule(s) à exposition ou à événement, dont 2 sans valeur"),
       etats_cites = identical(names(aucune$details$etats), tablexp:::ETATS_CELLULE_SUIVI) &&
         identical(names(refus_de(suivre(donnees = JEU_M[1L, ]))$details$etats), setdiff(tablexp:::ETATS_CELLULE_SUIVI, "generation_hors_table")),
       sexe = controle(refus_de(suivre_g(list(tv = T_2))), "table_modalite_absente", fragment = "F"),
       annee = controle(refus_de(suivre_g(list(tv = annee), plan_2(), JEU_2)), "table_annee_non_admise"),
       cle = controle(refus_de(suivre_g(plan = plan_suivi(segmentation = character(0)))), "table_cle_non_segmentee"),
       stocks = sum(c_$etat == "retenue") > 500L && all((c_$annee - c_$generation - c_$age)[c_$exposition_centrale > 0] %in% 0:1))
})
verifier("table de génération avec marge : table avant marge de mêmes générations, tests sur elle, marge lue par sexe ; générations décalées ou axe différent -> avant_marge_discordante", {
  avant <- TG; marge <- TG
  marge$qx <- ifelse(TG$sexe == "H", 0.9 * TG$qx, TG$qx)
  p <- plan_suivi(par_annee = TRUE, marge = "avec_marge", avant_marge = "av")
  s <- suivre_g(list(tv = marge, av = avant), p, JEU_G)
  decalee <- table_gen(TG$age, TG$generation + 1L, TG$qx, TG$sexe)
  tous(testee = identical(s$suivi$parametres$table_testee, "avant_marge"),
       avant = identical(s$suivi$resultat$cellules$attendus_avant_marge, S_G$suivi$resultat$cellules$attendus) &&
         identical(s$suivi$resultat$tests, S_G$suivi$resultat$tests),
       marge = grepl("table de clé « tv », sexe = « H »)", texte_code(s, "suivi_table_avec_marge"), fixed = TRUE),
       decalee = controle(refus_de(suivre_g(list(tv = TG, av = decalee), p)), "avant_marge_discordante", fragment = "générations"),
       # Mêmes générations et mêmes colonnes age et sexe, mais l'âge 72 passe d'une génération à l'autre.
       ages = controle(refus_de(suivre_g(list(tv = table_gen(70:73, c(1950, 1950, 1951, 1951), 0.1), av = table_gen(70:73, c(1950, 1950, 1950, 1951), 0.1)),
                                         p, JEU_2)), "avant_marge_discordante", fragment = "mêmes âges"),
       axe = controle(refus_de(suivre_g(list(tv = TG, av = T_HF), p)), "avant_marge_discordante", fragment = "une seule des deux"))
})

verifier("cellules restituées sous une table de génération (#663) : celles qui ont une exposition ou un décès, comptées comme reçues ; table d'exposition entière dans l'objet ; une année sans exposition garde ses lignes ; sous une table du moment, l'état sans_exposition reste", {
  ex <- S_G$etapes$exposition$resultat$exposition
  vide <- ex$exposition_centrale == 0 & ex$evenements == 0
  c_ <- S_G$suivi$resultat$cellules
  recues <- function(x) { i <- x$suivi$diagnostics$identite; i$recus[i$grandeur == "cellules"] }
  cle <- function(d) paste(d$sexe, d$generation, d$age, d$annee, d$exposition_centrale, d$evenements)
  # Entrées au plus tôt le 01/01/2021 : aucune exposition en 2020. Décès un 1er janvier, seul dans sa cellule : sans exposition.
  d <- JEU_L[JEU_L$sexe == "H" & JEU_L$date_entree >= D_("2021-01-01"), names(JEU_L) != "groupe"]
  d <- rbind(JEU_L[JEU_L$sexe == "H" & JEU_L$date_entree < D_("2021-01-01") & is.na(JEU_L$date_sortie), names(JEU_L) != "groupe"], d)
  d$date_entree <- pmax(d$date_entree, D_("2021-01-01"))
  d <- rbind(d, transform(d[1L, ], id_contrat = 1e6, id_tete = 1e6, date_naissance = D_("1925-07-01"), date_sortie = D_("2022-01-01"), cause_sortie = "deces"))
  s <- suivre_g(donnees = d)
  annees <- lignes_de(s, "annee")
  cs <- s$suivi$resultat$cellules
  m <- suivre_g(list(tv = T_HF))$suivi$resultat$cellules
  tous(exposees = !any(c_$etat == "sans_exposition") && identical(as.numeric(nrow(c_)), recues(S_G)) && setequal(cle(c_), cle(ex[!vide, ])),
       rangs = identical(rownames(c_), as.character(seq_len(nrow(c_)))), entiere = sum(vide) > 100L && identical(nrow(ex), S_G$etapes$exposition$diagnostics$cellules),
       annee_vide = identical(annees$annee, 2020:2023) && identical(annees$etat[1:2], c("aucune_cellule_comparee", "produite")),
       deces_seul = identical(cs$etat[cs$exposition_centrale == 0], "evenement_sans_exposition"),
       moment = any(m$etat == "sans_exposition"))
})

# --- J. une table par sexe, table de génération « ensemble » (#663 ; points 2.1 et 3) ----------

# Plan sous une table par sexe, clés h et f ; `avant` : clés des tables avant marge.
plan_s <- function(cle = c(H = "h", F = "f"), avant = NULL, ...)
  plan_suivi("suivi/table/cle" = cle, marge = if (is.null(avant)) "sans_marge" else "avec_marge",
             avant_marge = if (is.null(avant)) character(0) else avant, ...)
S_S <- suivre_g(TG_S, plan_s(par_annee = TRUE), JEU_G)
un_sexe <- function(t, s) { d <- as.data.frame(t); d <- d[d$sexe == s, ]; table_reference(d, paste("table", s), "importee", "jeu") }
verifier("une table par sexe (identité exacte avec les deux tables réunies) : suivi/resultat, diagnostics et étapes sous TGH05 et TGF05, et sous deux tables du moment d'âges différents ; ordre des clés sans effet ; plan canonique H puis F ; fiche relue et rejouée", {
  inverse <- suivre_g(TG_S, plan_s(c(F = "f", H = "h"), par_annee = TRUE), JEU_G)
  d <- as.data.frame(T_HF); d <- d[d$sexe == "H" & d$age <= 90 | d$sexe == "F" & d$age >= 45, ]
  moment <- list(h = un_sexe(d, "H"), f = un_sexe(d, "F"))
  a <- suivre_g(moment, plan_s(par_annee = TRUE)); b <- suivre_g(list(tv = table_reference(d, "t", "importee", "jeu")))
  rj <- rejouer_fiche(JEU_G, lire_fiche(ecrire_fiche(S_S$fiche)))
  tous(resultat = identical(S_S$suivi$resultat, S_G$suivi$resultat), diagnostics = identical(S_S$suivi$diagnostics, S_G$suivi$diagnostics),
       etapes = identical(S_S$etapes, S_G$etapes), avertissements = identical(S_S$avertissements, S_G$avertissements),
       parametres = identical(S_S$suivi$parametres[names(S_S$suivi$parametres) != "cle"], S_G$suivi$parametres[names(S_G$suivi$parametres) != "cle"]),
       cle = identical(S_S$suivi$parametres$cle, c(H = "h", F = "f")), plan = identical(S_S$fiche$plan$suivi$table$cle, c(H = "h", F = "f")),
       ordre = identical(sans_execution(inverse), sans_execution(S_S)), tables = setequal(names(S_S$fiche$tables_reference), c("h", "f")),
       moment = identical(a$suivi$resultat, b$suivi$resultat) && any(a$suivi$resultat$cellules$etat == "age_hors_table") &&
         identical(a$suivi$parametres$axe_table, "aucun"),
       rejeu = identical(sans_execution(rj$suivi), sans_execution(S_S)))
})
verifier("une table par sexe, refus : modalité absente (table de l'autre sexe, clés inversées, table ensemble), table à deux sexes, axes différents, année calendaire, clé absente ; segmentation sans sexe", {
  r <- function(tables, cle = c(H = "h", F = "f"), ...) refus_de(suivre_g(tables, plan_s(cle, ...)))
  deux <- table_(rep(60:70, 2L), 0.1, rep(c("H", "F"), each = 11L))
  annee <- table_reference(data.frame(age = 70:72, sexe = "F", annee = 2021L, qx = 0.1), "a", "importee", "jeu")
  absente <- r(TG_S["f"], c(H = "f", F = "f"))
  mixte <- r(list(h = TG_S$h, f = un_sexe(T_HF, "F")))
  tous(autre = controle(absente, "table_modalite_absente",
                        fragment = c("« f », donnée pour le sexe « H »", "(modalités lues : « F »)", "une limite de l'outil, et non une règle de droit",
                                     "sous la seule modalité « ensemble », et donner sa clé sans nom de sexe")),
       details = identical(absente$details, list(cle = "f", sexe = "H", sexes = "F")),
       inversees = controle(r(TG_S, c(H = "f", F = "h")), "table_modalite_absente", fragment = "ne sont pas inversées"),
       ensemble = controle(r(list(h = TG_S$h, f = table_(60:70, 0.1, "ensemble"))), "table_modalite_absente", fragment = c("« F »", "(modalités lues : « ensemble »)")),
       deux_sexes = controle(r(list(h = deux, f = TG_S$f)), "table_sexes_ambigus", fragment = c("« h », donnée pour le sexe « H », porte aussi « F »", "sans nom")),
       axes = controle(mixte, "table_generation_non_admise", fragment = "de clé « h » est une table de génération et celle de clé « f » ne l'est pas"),
       axes_inverses = controle(r(list(h = un_sexe(T_HF, "H"), f = TG_S$f)), "table_generation_non_admise", fragment = "de clé « f » est une table de génération et celle de clé « h »"),
       annee = controle(r(list(h = TG_S$h, f = annee)), "table_annee_non_admise", fragment = "« f »"),
       absente = controle(r(TG_S["h"]), "table_reference_absente", "construire_table", "« f »"),
       segmentation = controle(r(TG_S, segmentation = character(0)), "table_cle_non_segmentee", fragment = "sexe"))
})
verifier("rejeu d'un suivi sous une table de génération dont un taux a changé : empreinte_table_discordante, la génération citée parmi ce que l'empreinte couvre", {
  f <- suivre_g(list(h = TG_S$h, f = un_sexe(TG_S$f, "F")), plan_s())$fiche
  d <- as.data.frame(TG_S$f); d$qx[1L] <- d$qx[1L] * (1 + 2^-50)
  controle(refus_de(rejouer_fiche(JEU_L, f, tables_reference = list(f = table_reference(d, "table F", "importee", "jeu")))), "empreinte_table_discordante",
           "construire_table", "(âge, sexe, année ou génération si présente, q_x ; lignes dans l'ordre canonique)")
})
verifier("une table par sexe, attendus hors plage : la clé citée et le décompte sont ceux du sexe concerné", {
  r <- function(s, n) refus_de(suivre(plan_s(), transform(JEU_A, exposition_centrale = replace(exposition_centrale, which(sexe == s)[seq_len(n)], 1e160)),
                                      tables = list(h = un_sexe(T_HF, "H"), f = un_sexe(T_HF, "F"))))
  tous(femmes = controle(r("F", 2L), "attendus_hors_plage", fragment = c("2 cellule(s)", "table de clé « f »")),
       hommes = controle(r("H", 3L), "attendus_hors_plage", fragment = c("3 cellule(s)", "table de clé « h »")))
})
verifier("une table par sexe avec marge : chaque table avant marge comparée à celle du même sexe ; marge sur un seul sexe, même clé de l'autre côté, seule la table modifiée citée ; résultat identique aux tables réunies ; taux égaux ; table avant marge inconnue ; discordances", {
  hm <- TG_S$h; d <- as.data.frame(hm); d$qx <- 0.9 * d$qx; hm <- table_reference(d, "TGH05 abattue", "importee", "jeu")
  av <- c(H = "h", F = "f")
  s <- suivre_g(c(TG_S, list(hm = hm)), plan_s(c(H = "hm", F = "f"), av, par_annee = TRUE), JEU_G)
  reunie <- TG; reunie$qx <- ifelse(TG$sexe == "H", 0.9 * TG$qx, TG$qx)
  g <- suivre_g(list(tv = reunie, av = TG), plan_suivi(par_annee = TRUE, marge = "avec_marge", avant_marge = "av"), JEU_G)
  a <- function(x) texte_code(x, "suivi_table_avec_marge")
  cite <- function(x, oui, non = NULL) length(a(x)) == 1L && all(vapply(oui, grepl, NA, a(x), fixed = TRUE)) && !any(vapply(non, grepl, NA, a(x), fixed = TRUE))
  copies <- list(h2 = table_reference(as.data.frame(TG_S$h), "copie H", "importee", "jeu"), f2 = table_reference(as.data.frame(TG_S$f), "copie F", "importee", "jeu"))
  memes <- suivre_g(c(TG_S, copies), plan_s(avant = c(H = "h2", F = "f2")))
  inconnue <- suivre_g(TG_S, plan_s(avant = character(0)))
  r <- function(tables, avant) refus_de(suivre_g(c(TG_S, tables), plan_s(avant = avant)))
  court <- as.data.frame(TG_S$f); court <- court[court$generation < 2000, ]
  tous(resultat = identical(s$suivi$resultat, g$suivi$resultat), testee = identical(s$suivi$parametres$table_testee, "avant_marge"),
       avant = identical(s$suivi$parametres$avant_marge, av),
       un_sexe = cite(s, "(table de clé « hm », sexe = « H »)", "« f »") && identical(nombre(s, "suivi_table_avec_marge"), 1L),
       memes = cite(memes, c("(table de clé « h », « f »)", "(clé « h2 », « f2 »)", "exactement les mêmes taux")),
       inconnue = cite(inconnue, "(table de clé « h », sexe = « H » ; table de clé « f », sexe = « F »)") && identical(nombre(inconnue, "suivi_table_avec_marge"), 2L),
       croisees = controle(r(list(), c(H = "f", F = "h")), "avant_marge_discordante", fragment = c("avant marge de clé « f »", "suivie de clé « h »")),
       generations = controle(r(list(c = table_reference(court, "c", "importee", "jeu")), c(H = "h", F = "c")), "avant_marge_discordante",
                              fragment = c("« c »", "« f »", "générations")),
       axe = controle(r(list(m = un_sexe(T_HF, "F")), c(H = "h", F = "m")), "avant_marge_discordante", fragment = "une seule des deux"))
})

# Table unique 2024, « ensemble » ; contre-calcul individuel, sexe non lu.
TU <- table_embarquee("Table unique 2024")
verifier("table unique 2024 (contre-calcul individuel en jours, sans code du package, écart relatif < 1e-12), avec et sans sexe dans la segmentation : attendus du total, et par sexe ; clés d'appariement vides, axe de génération ; tests par âge, sexes réunis, les mêmes ; lignes par sexe non comptées au plafond ; avertissement", {
  a <- suivre_g(list(tv = TU), donnees = JEU_G)
  b <- suivre_g(list(tv = TU), plan_suivi(par_annee = TRUE, segmentation = character(0)), JEU_G)
  i <- morceaux_individuels(transform(JEU_G, sexe = "ensemble"), TU, "2020-01-01", "2023-10-02")
  h <- morceaux_individuels(transform(JEU_G[JEU_G$sexe == "H", ], sexe = "ensemble"), TU, "2020-01-01", "2023-10-02")
  la <- a$suivi$resultat; lb <- b$suivi$resultat
  ecart <- function(x, y) max(abs(x / y - 1))
  averti <- function(x) "suivi_table_unique_par_sexe" %in% codes(x)
  tous(lues = !anyNA(i$A), total = ecart(c(la$lignes$attendus[1L], lb$lignes$attendus[1L]), sum(i$A)) < 1e-12,
       hommes = ecart(lignes_de(a, "sexe")$attendus[2L], sum(h$A)) < 1e-12, ordre = identical(la$lignes$regroupement[1L], "global"),
       parametres = identical(a$suivi$parametres[c("cles_appariement", "axe_table")], list(cles_appariement = character(0), axe_table = "generation")),
       ages = !("sexe" %in% names(la$ages)) && identical(la$ages$age, lb$ages$age) && identical(la$ages$observes, lb$ages$observes) &&
         ecart(la$ages$attendus, lb$ages$attendus) < 1e-12,
       tests = isTRUE(all.equal(la$tests, lb$tests, tolerance = 1e-12)),
       plafond = la$intervalles$intervalles_non_comptes > 0L && lb$intervalles$intervalles_non_comptes == 0L,
       averti = averti(a) && !averti(b) && grepl("par sexe, 1 n'est en général pas la valeur attendue du rapport", texte_code(a, "suivi_table_unique_par_sexe"), fixed = TRUE))
})
verifier("table ensemble de génération : table importée admise, marge et table avant marge de même forme ; années de naissance différentes -> avant_marge_discordante", {
  e <- function(f = 1, g = 0L, nom = "e") { d <- as.data.frame(TU); d <- d[d$generation > 1905 & d$generation < 2000, ]; d$qx <- pmin(1, f * d$qx); d$generation <- d$generation + g
                                           table_reference(d, nom, "importee", "jeu") }
  p <- plan_suivi(marge = "avec_marge", avant_marge = "av")
  s <- suivre_g(list(tv = e(0.9), av = e(1, nom = "av")), p)
  seul <- suivre_g(list(tv = e(1)), plan_suivi())
  tous(tests = identical(s$suivi$resultat$tests, seul$suivi$resultat$tests), marge = grepl("(table de clé « tv »)", texte_code(s, "suivi_table_avec_marge"), fixed = TRUE),
       decalee = controle(refus_de(suivre_g(list(tv = e(), av = e(1, 1L)), p)), "avant_marge_discordante", fragment = "générations"))
})
verifier("textes de l'axe de génération (#663) : hypothèse, complément sous une table sans clé sexe, statuts ages et tests, définition des attendus ; textes des autres tables inchangés", {
  p <- function(x) x$suivi$parametres
  statut <- function(x, g) p(x)$statuts$statut[p(x)$statuts$grandeur == g]
  m <- suivre_g(list(tv = T_HF), donnees = JEU_G)
  unique_ <- suivre_g(list(tv = TU), donnees = JEU_G)
  sans <- suivre_g(plan = plan_suivi(recouvrement = "inconnu"))
  i <- function(n) get(n, envir = asNamespace("tablexp"))
  autres <- !(p(m)$statuts$grandeur %in% c("ages", "tests"))
  tous(hypothese = identical(p(S_G)$hypothese_nulle, i("HYPOTHESE_TESTS_GENERATION_SUIVI")) && grepl("toutes années et toutes années de naissance réunies", p(S_G)$hypothese_nulle, fixed = TRUE),
       unique = identical(p(unique_)$hypothese_nulle, paste(i("HYPOTHESE_TESTS_GENERATION_SUIVI"), i("HYPOTHESE_SEXES_REUNIS_SUIVI"))),
       sans_test = is.na(p(sans)$hypothese_nulle) && !("ages/fluctuation" %in% p(sans)$statuts$grandeur) && identical(statut(sans, "ages"), statut(S_G, "ages")),
       ages = endsWith(statut(S_G, "ages"), "toutes années et toutes années de naissance réunies"),
       tests = startsWith(statut(S_G, "tests"), "tests sur le cumul des années et des années de naissance,"),
       definition = identical(p(S_G)$definition_attendus, paste(i("DEFINITION_ATTENDUS_SUIVI"), i("COMPLEMENT_ATTENDUS_GENERATION"))),
       moment = identical(p(m)$hypothese_nulle, i("HYPOTHESE_TESTS_SUIVI")) && identical(p(m)$definition_attendus, i("DEFINITION_ATTENDUS_SUIVI")) &&
         identical(statut(m, "ages"), i("STATUTS_SUIVI")$statut[i("STATUTS_SUIVI")$grandeur == "ages"]) && !any(grepl("naissance", p(m)$statuts$statut)),
       autres = identical(p(m)$statuts[autres, ], p(S_G)$statuts[autres, ]))
})
