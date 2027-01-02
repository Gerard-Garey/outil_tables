# -----------------------------------------------------------------------------
#  tests/unitaires/test_validation.R : étape `validation`, statistiques de
#  validation de la table de référence prise telle quelle (issue #4 ;
#  spécification décidée M217, commentaire 6664408617 de #4 ; avis de forme
#  (0''), M242 à M248 ; six points, M253 à M258, commentaire 6682191067)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : jeux J1 à J4 de la spécification (§ 4 ;
#    valeurs recalculées par la session principale sous R 4.3.3), formule de
#    l'erreur de Monte-Carlo (M253), constantes, motifs et ordre des refus,
#    états ;
#  - recoupement indépendant par `stats` : glm() de Poisson (déviance, résidus
#    de Pearson, SMR), poisson.test(), binom.test(), wilcox.test() ; loi des
#    suites par énumération (combn()) ;
#  - identité exacte : reproductibilité au bit à graine égale, découpage des
#    réplications par blocs, rejeu identical() hors execution, égalité de
#    mu^ avec l'étape `brut` ;
#  - constat de simulation : taille des p-valeurs de Monte-Carlo sur une
#    petite base (J5), région d'acceptation binomiale déclarée.
#  Bout en bout de #73 (M247) : construction puis rejeu avec une table de
#  référence importée.
# -----------------------------------------------------------------------------

D <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
# Porteur de l'état de départ "tete" (sous le décès ; #403) : jeu de statuts
# du décès, textes antérieurs à #403. Méthode du positionnement (#588, G3 :
# argument obligatoire) : smr et p = 1 sous positionnee, NULL ailleurs.
sv <- function(D, Ec, qx, mu, A, etat, sequence, age, niveau, relation_table, ...)
  tablexp:::statistiques_validation(D, Ec, qx, mu, A, etat, sequence, age, niveau, relation_table, ..., etat_de = "tete",
                                    methode_positionnement = if (identical(relation_table, "positionnee")) "smr",
                                    parametres_estimes = if (identical(relation_table, "positionnee")) 1L)
valeur <- function(s, cle) s$valeur[match(cle, paste(s$statistique, s$grandeur, sep = "/"))]
etat_de <- function(s, cle) s$etat[match(cle, paste(s$statistique, s$grandeur, sep = "/"))]
# Refus attendu : module, motif ; TRUE ou le texte de l'écart.
controle <- function(r, module, motif) {
  if (is.null(r)) return("aucun refus levé")
  if (!identical(r$module, module)) return(sprintf("module « %s » au lieu de « %s »", r$module, module))
  if (!identical(r$motif, motif)) return(sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  TRUE
}
# Plusieurs comparaisons proche() : TRUE ou la première en écart.
tous <- function(...) {
  l <- list(...)
  for (n in names(l)) if (!isTRUE(l[[n]])) return(paste(n, ":", l[[n]]))
  TRUE
}

# --- A. Constantes et catalogue (valeur calculée à la main) -----------------------

verifier("A constantes : RELATIONS_TABLE (positionnee = NA_integer_, lu du positionnement, #588, P2 ; lissee = NA_integer_, #224), CONVENTIONS_VALIDATION, N_MAX_WILCOXON_EXACT = 1000, N_MAX_RUNS_EXACT = 10000, SEUIL_ATTENDUS_REGROUPEMENT = 10 et TOLERANCE_SEUIL_REGROUPEMENT = 1e-10 (#667), TOLERANCE_RESIDU_NUL = 1e-10, PARAMETRES_CLE_TABLE (positionnement, coherence_regularite (#144) puis validation, #167, puis comparaison, #524)",
         identical(tablexp:::RELATIONS_TABLE, c(independante = 0L, ajustee_hors_outil = NA_integer_,
                                                  positionnee = NA_integer_, lissee = NA_integer_)) &&
           identical(tablexp:::CONVENTIONS_VALIDATION, "dernier_anniversaire") &&
           identical(tablexp:::N_MAX_WILCOXON_EXACT, 1000) && identical(tablexp:::N_MAX_RUNS_EXACT, 10000) &&
           identical(tablexp:::SEUIL_ATTENDUS_REGROUPEMENT, 10) &&
           identical(tablexp:::TOLERANCE_SEUIL_REGROUPEMENT, 1e-10) &&
           identical(tablexp:::TOLERANCE_RESIDU_NUL, 1e-10) &&
           identical(tablexp:::PARAMETRES_CLE_TABLE,
                     c("etapes/positionnement/table_reference", "etapes/coherence_regularite/tables_reference",
                       "etapes/validation/table_reference", "etapes/comparaison/table")))
verifier("A ETAPES : validation après brut, lissage (#223), positionnement (#167), fermeture (#430), table_unique (#450), incertitude (#643), marge (#530), homogeneite (#168) et coherence_regularite (#144), module validation, préalables donnees et exposition, aléatoire comme incertitude et homogeneite (importance_exclusions après elle, #69 ; comparaison au dernier rang, non aléatoire, #524)", {
  e <- tablexp:::ETAPES
  k <- match("validation", e$etape)
  identical(e$etape, c("donnees", "exposition", "brut", "lissage", "positionnement", "fermeture", "table_unique",
                       "incertitude", "marge", "homogeneite", "coherence_regularite", "validation",
                       "importance_exclusions", "comparaison")) &&
    identical(e$module[k], "validation") &&
    identical(e$fonction[k], "calculer_validation") && identical(e$prealable[[k]], c("donnees", "exposition")) &&
    identical(e$aleatoire, c(FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, FALSE, TRUE, FALSE, TRUE, FALSE,
                                FALSE))
})
verifier("A PARAMETRES_ETAPES$validation : six paramètres dans l'ordre, types character et double", {
  p <- tablexp:::PARAMETRES_ETAPES$validation
  identical(p$parametre, c("table_reference", "relation_table", "plage_ages", "tranches_age", "niveau", "replications")) &&
    identical(p$type, c("character", "character", "double", "double", "double", "double"))
})
verifier("A correspondance MODALITES_SEXE -> SEXES_TABLE : identité (M253)",
         identical(tablexp:::SEXES_TABLE[match(tablexp:::MODALITES_SEXE, tablexp:::SEXES_TABLE)], tablexp:::MODALITES_SEXE))
verifier("A élément tete de STATUTS_VALIDATION_PAR_ETAT_DE : (statistique, grandeur) uniques ; sous_h0 logique ; statuts non vides", {
  s <- tablexp:::selon_etat_de(tablexp:::STATUTS_VALIDATION_PAR_ETAT_DE, "tete")
  !anyDuplicated(paste(s$statistique, s$grandeur)) && is.logical(s$sous_h0) && !anyNA(s$sous_h0) && all(nzchar(s$statut))
})
verifier("A erreur de Monte-Carlo (M253) : B = 999, K = 49 -> p = 0,05, e = 0,00688857750192302 ; sens", {
  pv <- tablexp:::pvaleur_monte_carlo
  t_rep <- c(rep(2, 49), rep(0, 950))
  a <- pv(1, t_rep, "superieure")
  b <- pv(1, t_rep, "inferieure")
  c_ <- pv(1, t_rep, "centrale")
  tous(sup = proche(a, c(0.05, 0.00688857750192302), 1e-15, 0), inf = proche(b[["p"]], 951 / 1000, 1e-15, 0),
       cen = proche(c_[["p"]], 0.1, 1e-15, 0))
})
verifier("#666 a. erreur de Monte-Carlo de la p centrale (valeur calculée à la main) : B = 999, K = 49 -> supérieure 0,00688857750192302 (p = 0,05), inférieure 0,00682293199438482 (p = 0,951), centrale 0,013777155003846 (p = 0,1), double de la supérieure", {
  pv <- tablexp:::pvaleur_monte_carlo
  t_rep <- c(rep(2, 49), rep(0, 950))
  e <- vapply(c("superieure", "inferieure", "centrale"), function(s) pv(1, t_rep, s)[["e"]], 0)
  tous(sup = proche(e[["superieure"]], 0.00688857750192302, 1e-14, 0), inf = proche(e[["inferieure"]], 0.00682293199438482, 1e-14, 0),
       cen = proche(e[["centrale"]], 0.013777155003846, 1e-14, 0), double = proche(e[["centrale"]], 2 * e[["superieure"]], 1e-14, 0))
})
verifier("#666 b. bornes de la p centrale (valeur calculée à la main), B = 999 : toutes les répliques égales à l'observé -> p = 1, e = racine(999)/1000, et 0 en sens supérieur ; aucune au-delà -> p = 0,002, e = 0,001998", {
  pv <- tablexp:::pvaleur_monte_carlo
  p1 <- pv(1, rep(1, 999), "centrale")
  tous(p1 = proche(p1, c(1, sqrt(999) / 1000), 1e-14, 0), sup = proche(pv(1, rep(1, 999), "superieure"), c(1, 0), 0, 0),
       k0 = proche(pv(1, rep(0, 999), "centrale"), c(0.002, 0.001998), 1e-14, 0))
})

# --- B. J1, J2, J3 (d) : statistiques sur des cellules (valeur calculée à la main) --

J1 <- list(E = c(128, 256, 512, 64), mu = c(1 / 256, 1 / 128, 1 / 128, 7 / 128), D = c(0L, 3L, 5L, 4L))
stat_j <- function(E, mu, D, pe = "independante", B = 99, graine = 1L)
  sv(D, E, -expm1(-mu), mu, E * mu, rep("retenue", length(D)), rep(1L, length(D)), seq_along(D), 0.95, pe, B, graine)
S1 <- stat_j(J1$E, J1$mu, J1$D)
s1 <- S1$statistiques
verifier("J1 : A = (0,5 ; 2 ; 4 ; 3,5) ; SMR 1,2 ; O - A = 2 ; IC 95 % exact ; queues de Poisson et centrale", tous(
  A = proche(S1$cellules$attendus, c(0.5, 2, 4, 3.5), 1e-15, 0),
  smr = proche(valeur(s1, "smr/smr"), 1.2, 1e-15, 0), ecart = proche(valeur(s1, "smr/ecart"), 2, 1e-15, 0),
  ic = proche(valeur(s1, c("smr/borne_inf_exacte", "smr/borne_sup_exacte")), c(0.620057510872222, 2.0961585048177), 1e-13, 0),
  sup = proche(valeur(s1, "smr/p_superieure"), 0.303223853696893, 1e-13, 0),
  inf = proche(valeur(s1, "smr/p_inferieure"), 0.791556476394874, 1e-13, 0),
  cen = proche(valeur(s1, "smr/p_centrale"), 0.606447707393787, 1e-13, 0)))
verifier("J1 : racine cubique corrigée z = 0,516546517899557 (p = 0,30274), forme imprimée -0,74739 non obtenue", tous(
  z = proche(valeur(s1, "smr/z_racine_cubique"), 0.516546517899557, 1e-13, 0),
  p = proche(valeur(s1, "smr/p_racine_cubique"), 0.30274, 0, 5e-6),
  imprimee = if (abs(valeur(s1, "smr/z_racine_cubique") + 0.74739) > 0.1) TRUE else "forme imprimée obtenue"))
verifier("J1 : X2 = 37/28, G2 = 1,73247730278726, ddl 4", tous(
  x2 = proche(valeur(s1, "khi2_pearson/statistique"), 37 / 28, 1e-14, 0),
  g2 = proche(valeur(s1, "deviance/statistique"), 1.73247730278726, 1e-13, 0),
  ddl = proche(valeur(s1, c("khi2_pearson/ddl", "deviance/ddl")), c(4, 4), 0, 0)))
verifier("J1 : signes n+ = 3, n- = 1, statistique 0,5, p = 0,617075077451974, exacte 0,625", tous(
  n = proche(valeur(s1, c("signes/positifs", "signes/negatifs", "signes/nuls", "signes/effectif")), c(3, 1, 0, 4), 0, 0),
  xi = proche(valeur(s1, "signes/statistique"), 0.5, 1e-15, 0),
  p = proche(valeur(s1, "signes/p_asymptotique"), 0.617075077451974, 1e-13, 0),
  ex = proche(valeur(s1, "signes/p_exacte"), 0.625, 1e-15, 0)))
verifier("J1 : runs (-, +, +, +) R = 2, espérance 2,5, variance 0,25, statistique -1, exacte P(R <= 2) = 0,5", tous(
  r = proche(valeur(s1, c("runs/sequences", "runs/runs", "runs/esperance", "runs/variance", "runs/statistique")),
             c(1, 2, 2.5, 0.25, -1), 1e-15, 0),
  ex = proche(valeur(s1, "runs/p_exacte"), 0.5, 1e-13, 0)))
verifier("J1 : Wilcoxon w+ = 7,5, variance 7,375, z = 0,736459694318659, p = 0,461450987833361 ; exacte : état ex_aequo", tous(
  w = proche(valeur(s1, c("wilcoxon/w_plus", "wilcoxon/variance", "wilcoxon/groupes_ex_aequo")), c(7.5, 7.375, 1), 1e-15, 0),
  z = proche(valeur(s1, "wilcoxon/statistique"), 0.736459694318659, 1e-13, 0),
  p = proche(valeur(s1, "wilcoxon/p_asymptotique"), 0.461450987833361, 1e-13, 0),
  etat = if (identical(etat_de(s1, "wilcoxon/p_exacte"), "ex_aequo") && is.na(valeur(s1, "wilcoxon/p_exacte"))) TRUE else "état"))
verifier("J1 : MAPE 21,9444444444444 (5,48611111111111 non obtenu) ; R2 = 2391/2491 ; III.2.a 0,0170708640315692 (9/512 non obtenu)", tous(
  mape = proche(valeur(s1, "mape/valeur"), 21.9444444444444, 1e-13, 0),
  r2 = proche(valeur(s1, "r2/valeur"), 2391 / 2491, 1e-13, 0),
  d = proche(valeur(s1, "distance_probabilites/valeur"), 0.0170708640315692, 1e-12, 0),
  non = if (abs(valeur(s1, "mape/valeur") - 5.48611111111111) > 1 &&
            abs(valeur(s1, "distance_probabilites/valeur") - 9 / 512) > 1e-4) TRUE else "forme écartée obtenue"))
verifier("J1 : fluctuation 95 % L = (0, 0, 1, 0), U = (2, 5, 8, 8) ; espérance hors intervalle 0,0805040178804083 ; E[#|r^P| > 2] = 0,190959384354065", tous(
  L = proche(S1$cellules$fluctuation_inf_exacte, c(0, 0, 1, 0), 0, 0),
  U = proche(S1$cellules$fluctuation_sup_exacte, c(2, 5, 8, 8), 0, 0),
  e = proche(valeur(s1, "fluctuation/esperance_hors_intervalle_exact"), 0.0805040178804083, 1e-12, 0),
  hors = proche(valeur(s1, "fluctuation/hors_intervalle_exact"), 0, 0, 0),
  r2 = proche(valeur(s1, "residus/esperance_au_dela_2"), 0.190959384354065, 1e-12, 0)))
verifier("J1 : toutes les grandeurs de l'élément tete de STATUTS_VALIDATION_PAR_ETAT_DE (hors sous_groupes) présentes, dans l'ordre ; états dans ETATS_GRANDEUR_VALIDATION", {
  sv_ <- tablexp:::selon_etat_de(tablexp:::STATUTS_VALIDATION_PAR_ETAT_DE, "tete")
  sv_ <- sv_[sv_$statistique != "sous_groupes", ]
  identical(s1$statistique, sv_$statistique) && identical(s1$grandeur, sv_$grandeur) &&
    all(s1$etat %in% tablexp:::ETATS_GRANDEUR_VALIDATION) && identical(names(s1), c("statistique", "grandeur", "valeur", "etat", "statut"))
})
verifier("J1, sous-groupe {1, 2} sous p = 0 : Poisson(2,5), P(X >= 3) = 0,45618688411667", {
  s <- tablexp:::smr_poisson(3, 2.5, 0.95)
  proche(s$p_superieure, 0.45618688411667, 1e-12, 0)
})
verifier("J2, résidu nul (cellule E = 8, mu~ = 1/4, D = 2 insérée) : n+ = 3, n- = 1, nuls 1, R = 2 ; X2, G2 inchangés ; n+ = 4 non obtenu", {
  E <- c(128, 8, 256, 512, 64); mu <- c(1 / 256, 1 / 4, 1 / 128, 1 / 128, 7 / 128); Dd <- c(0L, 2L, 3L, 5L, 4L)
  s2 <- stat_j(E, mu, Dd)$statistiques
  tous(signes = proche(valeur(s2, c("signes/positifs", "signes/negatifs", "signes/nuls")), c(3, 1, 1), 0, 0),
       runs = proche(valeur(s2, "runs/runs"), 2, 0, 0),
       x2 = proche(valeur(s2, c("khi2_pearson/statistique", "deviance/statistique")),
                   valeur(s1, c("khi2_pearson/statistique", "deviance/statistique")), 1e-14, 0),
       wilc = proche(valeur(s2, "wilcoxon/nuls"), 1, 0, 0))
})
verifier("J3 (d), D = 0 partout, somme A = 2 : SMR 0, IC [0 ; 1,84443972705697], P(X <= 0) = 0,135335283236613, z = 1,11309648301795, G2 = 4, X2 = 2, MAPE (aucun_deces) et R2 (variance_observee_nulle) NA", {
  s <- stat_j(c(1, 1), c(1, 1), c(0L, 0L))$statistiques
  tous(smr = proche(valeur(s, c("smr/smr", "smr/borne_inf_exacte", "smr/borne_sup_exacte")), c(0, 0, 1.84443972705697), 1e-13, 0),
       p = proche(valeur(s, "smr/p_inferieure"), 0.135335283236613, 1e-13, 0),
       z = proche(valeur(s, "smr/z_racine_cubique"), 1.11309648301795, 1e-13, 0),
       g = proche(valeur(s, c("deviance/statistique", "khi2_pearson/statistique")), c(4, 2), 1e-15, 0),
       na = if (identical(etat_de(s, c("mape/valeur", "r2/valeur")), c("aucun_deces", "variance_observee_nulle")) &&
                all(is.na(valeur(s, c("mape/valeur", "r2/valeur"))))) TRUE else "états MAPE / R2")
})
verifier("J1 sous ajustee_hors_outil : grandeurs sous H0 NA (ddl_non_etabli), descriptives produites, aucun tirage", {
  S <- stat_j(J1$E, J1$mu, J1$D, pe = "ajustee_hors_outil")
  s <- S$statistiques
  h0 <- tablexp:::selon_etat_de(tablexp:::STATUTS_VALIDATION_PAR_ETAT_DE, "tete")$sous_h0[tablexp:::selon_etat_de(tablexp:::STATUTS_VALIDATION_PAR_ETAT_DE, "tete")$statistique != "sous_groupes"]
  if (!all(s$etat[h0] == "ddl_non_etabli") || !all(is.na(s$valeur[h0]))) "grandeurs sous H0"
  else if (!all(s$etat[!h0] == "produite") || !identical(s$valeur[!h0], s1$valeur[!h0])) "grandeurs descriptives"
  else if (!identical(S$tirages_effectues, 0L) || !all(is.na(S$cellules$fluctuation_inf_exacte))) "tirages ou intervalles"
  else TRUE
})
verifier("aucune cellule retenue : toutes les grandeurs NA, état aucune_cellule_retenue, aucun tirage", {
  S <- sv(0L, 0, 0.1, -log1p(-0.1), 0, "sans_exposition", 1L, 1L, 0.95, "independante", 9, 1L)
  all(S$statistiques$etat == "aucune_cellule_retenue") && all(is.na(S$statistiques$valeur)) && S$tirages_effectues == 0
})

# Résidus nuls (M1 de l'audit de #4) : un seul ensemble de zéros, |D - A| <=
# TOLERANCE_RESIDU_NUL x A, pour les signes, les suites et Wilcoxon, observé et
# répliques (valeur calculée à la main ; identité exacte).
verifier("résidu nul à la tolérance : E = 49, mu~ = 1/49, D = 1 (A - 1 = -1,1e-16 en double) -> nul pour S6, S7, S8", {
  E <- c(J1$E, 49); mu <- c(J1$mu, 1 / 49); Dd <- c(J1$D, 1L)
  s <- stat_j(E, mu, Dd)$statistiques
  tous(ecart = if ((E * mu)[5L] != 1) TRUE else "A = 1 exactement : cas non construit",
       signes = proche(valeur(s, c("signes/positifs", "signes/negatifs", "signes/nuls")), c(3, 1, 1), 0, 0),
       runs = proche(valeur(s, "runs/runs"), 2, 0, 0),
       wilc = proche(valeur(s, c("wilcoxon/effectif", "wilcoxon/nuls")), c(4, 1), 0, 0))
})
verifier("résidu |D - A| = 1e-6 non nul (E = 2, mu~ = (1 - 1e-6) / 2, D = 1) : positif pour S6, S7, S8", {
  E <- c(J1$E, 2); mu <- c(J1$mu, (1 - 1e-6) / 2); Dd <- c(J1$D, 1L)
  s <- stat_j(E, mu, Dd)$statistiques
  tous(signes = proche(valeur(s, c("signes/positifs", "signes/negatifs", "signes/nuls")), c(4, 1, 0), 0, 0),
       runs = proche(valeur(s, "runs/runs"), 2, 0, 0),
       wilc = proche(valeur(s, c("wilcoxon/effectif", "wilcoxon/nuls")), c(5, 0), 0, 0))
})
verifier("statistiques_test() et le chemin observé : mêmes signes, suites et z de Wilcoxon (identical), zéros à la tolérance, deux séquences", {
  E <- c(128, 49, 256, 2, 512, 64, 49, 8); mu <- c(1 / 256, 1 / 49, 1 / 128, (1 - 1e-6) / 2, 1 / 128, 7 / 128, 1 / 49, 1 / 4)
  Dd <- c(0L, 1L, 3L, 1L, 5L, 4L, 1L, 2L); sq <- c(1L, 1L, 1L, 1L, 2L, 2L, 2L, 2L); A <- E * mu
  s <- sv(Dd, E, -expm1(-mu), mu, A, rep("retenue", 8L), sq, seq_along(Dd), 0.95, "independante", 19, 1L)$statistiques
  t <- tablexp:::statistiques_test(matrix(as.numeric(Dd), ncol = 1L), A, E, mu, match(sq, sq))
  np <- valeur(s, "signes/positifs"); nm <- valeur(s, "signes/negatifs")
  identical(t$signes, (np - nm) / sqrt(np + nm)) && identical(as.numeric(t$runs), valeur(s, "runs/runs")) &&
    identical(t$wilcoxon, valeur(s, "wilcoxon/statistique")) && identical(valeur(s, "signes/nuls"), 3)
})
verifier("Wilcoxon sur d = D / E^c - mu~ : deux cellules D = 0 de même mu~ = 0,1, E = 3 et 7, en un seul groupe d'ex aequo ; T* = T (identical)", {
  E <- c(3, 7, 10, 20); mu <- rep(0.1, 4L); Dd <- c(0L, 0L, 3L, 1L); A <- E * mu
  s <- sv(Dd, E, -expm1(-mu), mu, A, rep("retenue", 4L), rep(1L, 4L), seq_along(Dd), 0.95, "independante", 19, 1L)$statistiques
  t <- tablexp:::statistiques_test(matrix(as.numeric(Dd), ncol = 1L), A, E, mu, rep(1L, 4L))
  tous(construit = if ((0 - A[1L]) / E[1L] != (0 - A[2L]) / E[2L]) TRUE else "(D - A) / E^c égaux : cas non construit",
       groupes = proche(valeur(s, c("wilcoxon/effectif", "wilcoxon/groupes_ex_aequo")), c(4, 1), 0, 0),
       etat = if (identical(etat_de(s, "wilcoxon/p_exacte"), "ex_aequo")) TRUE else "état de p_exacte",
       t = if (identical(t$wilcoxon, valeur(s, "wilcoxon/statistique"))) TRUE else "T* différent de T")
})
verifier("aucun résidu non nul (E = 2, mu~ = 0,5, D = A = 1 partout) : p de Monte-Carlo et erreur NA (aucun_residu_non_nul) pour signes, suites, Wilcoxon ; X2 et G2 produites", {
  s <- stat_j(rep(2, 5), rep(0.5, 5), rep(1L, 5), B = 19)$statistiques
  k <- paste0(rep(c("signes", "runs", "wilcoxon"), each = 2L), "/", c("p_monte_carlo", "erreur_monte_carlo"))
  k2 <- c("khi2_pearson/p_monte_carlo", "deviance/p_monte_carlo")
  all(is.na(valeur(s, k))) && all(etat_de(s, k) == "aucun_residu_non_nul") &&
    all(etat_de(s, k2) == "produite") && identical(valeur(s, k2), c(1, 1))
})
# Plafond de la loi exacte des suites (M2 de l'audit de #4 ; valeur calculée à
# la main) : somme des n = 10 000 produite, 10 001 -> NA, effectif_au_dela_n_max,
# asymptotique et Monte-Carlo produites ; séquences de 100 cellules au plus (une
# loi par séquence sur un tel effectif, en cas de régression, bloquerait le test).
for (nr in c(10000, 10001))
  verifier(sprintf("suites : %d résidus non nuls -> p exacte %s ; asymptotique et Monte-Carlo produites", nr,
                   if (nr > 10000) "NA (effectif_au_dela_n_max)" else "produite"), {
    s <- sv(rep(c(0L, 1L), length.out = nr), rep(1, nr), rep(-expm1(-0.5), nr), rep(0.5, nr), rep(0.5, nr), rep("retenue", nr),
            rep(1:101, each = 100L, length.out = nr), seq_len(nr), 0.95, "independante", 1, 1L)$statistiques
    e <- etat_de(s, c("runs/p_exacte", "runs/p_asymptotique", "runs/p_monte_carlo"))
    if (nr > 10000) identical(e, c("effectif_au_dela_n_max", "produite", "produite")) && is.na(valeur(s, "runs/p_exacte"))
    else all(e == "produite") && !is.na(valeur(s, "runs/p_exacte"))
  })

# --- C. J4 : loi exacte des suites (énumération par combn(), indépendante) --------

runs_enum <- function(n1, n2) {
  n <- n1 + n2
  r <- apply(utils::combn(n, n1), 2L, function(pos) { s <- rep(-1, n); s[pos] <- 1; 1 + sum(diff(s) != 0) })
  tabulate(r, nbins = n) / length(r)
}
verifier("J4 : (3, 3) -> P(R = 2..6) = (0,1 ; 0,2 ; 0,4 ; 0,2 ; 0,1), égale à l'énumération", {
  l <- tablexp:::loi_runs(3, 3)
  tous(spec = proche(l[3:7], c(0.1, 0.2, 0.4, 0.2, 0.1), 1e-13, 0), enum = proche(l[-1L], runs_enum(3, 3), 1e-13, 0))
})
verifier("J4 : séquences (1, 1) et (3, 1) -> P(R = 4) = P(R = 5) = 0,5", {
  l <- tablexp:::loi_runs(c(1, 3), c(1, 1))
  proche(l, c(0, 0, 0, 0, 0.5, 0.5, 0), 1e-13, 0)
})
for (nn in list(c(5, 4), c(7, 2), c(1, 6), c(6, 6)))
  verifier(sprintf("J4 : loi des suites (%d, %d) égale à l'énumération (combn)", nn[1L], nn[2L]),
           proche(tablexp:::loi_runs(nn[1L], nn[2L])[-1L], runs_enum(nn[1L], nn[2L]), 1e-12, 0))

# --- C bis. Loi des suites après ajustement (#650 ; M1335 ; spécification du
#     01/01/2027, § 5.2 et 10) : signes indépendants de probabilité P(X_c > A_c),
#     sachant n+. Référence : énumération de toutes les suites de signes.

runs_enum_attendus <- function(A, n1) {
  n <- length(A)
  p <- stats::ppois(floor(A * (1 + 1e-10)), A, lower.tail = FALSE)
  q <- stats::ppois(ceiling(A * (1 - 1e-10)) - 1, A)
  g <- as.matrix(expand.grid(rep(list(c(FALSE, TRUE)), n)))
  w <- apply(g, 1L, function(s) prod(ifelse(s, p, q))) * (rowSums(g) == n1)
  r <- apply(g, 1L, function(s) 1 + sum(s[-1L] != s[-n]))
  vapply(seq_len(n), function(k) sum(w[r == k]), 0) / sum(w)
}
# Loi P(R = 1), P(R = 2)..., complétée à la longueur n.
loi_attendus <- function(A, n1) {
  l <- tablexp:::loi_runs_sequence(tablexp:::cotes_signes(A), n1)[-1L]
  c(l, numeric(length(A) - length(l)))
}
A_650 <- c(0.01, 0.01, 25, 25, 25, 25)
verifier("#650 loi des suites sur les attendus : A = (0,01 ; 0,01 ; 25 x 4), n+ = 2 -> P(R <= 3) = 0,496511722487881 (valeur de la spécification), 0,4 sous les ordres équiprobables ; égale à l'énumération des 64 suites de signes", {
  l <- loi_attendus(A_650, 2)
  tous(spec = proche(sum(l[1:3]), 0.496511722487881, 1e-14, 0), actuelle = proche(sum(tablexp:::loi_runs(2, 4)[1:4]), 0.4, 1e-14, 0),
       enum = proche(l, runs_enum_attendus(A_650, 2), 0, 1e-14))
})
verifier("#650 loi des suites sur les attendus, attendus de 0,003 à 60, dont des entiers, tous les n+ de 1 à n - 1 : égale à l'énumération à 1e-14 près", {
  e <- vapply(list(c(0.3, 7, 1, 60, 0.003), c(2, 0.5, 3.7, 12, 0.08, 1, 5, 30.2)), function(A)
    max(vapply(seq_len(length(A) - 1L), function(k) max(abs(loi_attendus(A, k) - runs_enum_attendus(A, k))), 0)), 0)
  if (all(e < 1e-14)) TRUE else paste("écarts :", paste(signif(e, 3), collapse = " "))
})
verifier("#650 probabilités égales : loi égale à loi_runs() à 1e-14 près, n = 2, 9, 40 et 110, cotes de -300 à 3 (résultat exact : une constante ajoutée aux cotes ne change rien)", {
  e <- unlist(lapply(c(2, 9, 40, 110), function(n) lapply(unique(c(1, n %/% 2, n - 1)), function(k) vapply(c(-300, -2, 0, 3), function(u) {
    l <- tablexp:::loi_runs_sequence(rep(u, n), k); r <- tablexp:::loi_runs(k, n - k)
    max(abs(c(l, numeric(length(r) - length(l))) - r))
  }, 0))))
  if (length(e) == 40L && all(e < 1e-14)) TRUE else paste("écart maximal :", signif(max(e), 3))
})
verifier("#650 séquence vide, n+ = 0 et n+ = n : loi certaine (R = 0, R = 1), moments exacts, variance identical() à 0 ; (1, 1) : R = 2, variance identical() à 0", {
  s <- tablexp:::loi_runs_sequence
  m <- function(l, R) tablexp:::moments_lois_runs(list(l), R)
  identical(s(numeric(0), 0), 1) && identical(s(c(-1, 2, 0), 0), c(0, 1)) && identical(s(c(-1, 2, 0), 3), c(0, 1)) &&
    identical(s(c(-3, 2), 1), c(0, 0, 1)) && identical(m(c(0, 1), 1), list(esperance = 1, variance = 0, ecart = 0)) &&
    identical(m(c(0, 0, 1), 2), list(esperance = 2, variance = 0, ecart = 0))
})
verifier("#650 cotes des signes : un attendu entier à l'arrondi près (A = 1, 3, 25, 1000, plus ou moins un et mille ulp) ne change pas de côté (écart au plus 1e-10) ; finies pour A = 1e-100 et 4,9e-324 ; attendu nul -> erreur de programmation", {
  f <- tablexp:::cotes_signes
  d <- vapply(c(1, 3, 25, 1000), function(a) max(abs(f(a * (1 + c(-1000, -1, 1, 1000) * .Machine$double.eps)) - f(a))), 0)
  e <- tryCatch({ f(c(1, 0)); "" }, error = conditionMessage)
  tous(entiers = if (all(d < 1e-10)) TRUE else paste(signif(d, 3), collapse = " "),
       infimes = proche(f(c(1e-100, 4.9406564584124654e-324)), log(c(1e-100, 4.9406564584124654e-324)), 1e-14, 0),
       nul = if (grepl("erreur de programmation", e, fixed = TRUE)) TRUE else paste("message :", e))
})
verifier("#650 R presque certain (A = 1e-100 ; 25 ; 25, signes - + +) : espérance 2, variance et écart voisins de 1e-100, statistique -1,03e-50 et non un quotient d'arrondis ; attendus infimes nombreux : loi finie, de somme 1", {
  l <- tablexp:::lois_runs_attendus(c(-1, 1, 1), c(1e-100, 25, 25), rep(1L, 3))
  m <- tablexp:::moments_lois_runs(l, 2)
  # P(R = 3 | n+ = 2) = cote de 1e-100 / cote de 25, au premier ordre ; suite + - +
  # comprise dans R = 3, + + - dans R = 2.
  p3 <- 1e-100 * stats::ppois(24, 25) / stats::ppois(25, 25, lower.tail = FALSE)
  g <- tablexp:::loi_runs_sequence(tablexp:::cotes_signes(c(rep(1e-100, 30), rep(25, 10))), 15)
  tous(esperance = if (identical(m$esperance, 2)) TRUE else "espérance", variance = proche(m$variance, p3, 1e-12, 0),
       statistique = proche(m$ecart / sqrt(m$variance), -sqrt(p3), 1e-12, 0),
       infimes = if (all(is.finite(g)) && abs(sum(g) - 1) < 1e-14) TRUE else "loi non finie ou de somme différente de 1")
})
verifier("#650 deux séquences et résidus nuls retirés : loi de R égale à la convolution des lois de chaque séquence, espérance et variance sommées (énumération)", {
  A <- c(A_650, 3, 0.2, 8, 1.5); sg <- c(-1, -1, 1, -1, 1, -1, 1, -1, 0, 1); sq <- rep(c(7L, 2L), c(6L, 4L))
  l <- tablexp:::lois_runs_attendus(sg, A, sq)
  a <- runs_enum_attendus(A_650, 2); b <- runs_enum_attendus(c(3, 0.2, 1.5), 2)
  s <- outer(1:6, 1:3, "+"); loi <- vapply(1:9, function(k) sum(outer(a, b)[s == k]), 0)
  m <- tablexp:::moments_lois_runs(l, 8); e <- sum(1:9 * loi)
  co <- tablexp:::convoluer_lois_runs(l)[-1L]
  tous(loi = proche(c(co, numeric(9L - length(co))), loi, 0, 1e-14),
       moments = proche(unlist(m), c(e, sum((1:9 - e)^2 * loi), 8 - e), 1e-13, 0))
})

# Aiguillage par relation et méthode, et attendus entiers à l'arrondi près (audit de
# #650, C1 et C2) : un segment, six cellules, signes - - - + + -, somme D = somme A.
cellules_650 <- function(A, D, relation, methode = NULL, p = NULL)
  tablexp:::statistiques_validation(D, rep(1000, length(A)), -expm1(-A / 1000), A / 1000, A, rep("retenue", length(A)),
                                    rep(1L, length(A)), seq_along(A), 0.95, relation, 9, 1L,
                                    segment = if (relation == "positionnee") rep(1L, length(A)),
                                    somme_ddl = if (relation == "lissee") 0, etat_de = "tete",
                                    methode_positionnement = methode, parametres_estimes = p)$statistiques
A_AIGUILLAGE <- c(0.2, 0.3, 12, 10, 15, 9.5)
D_AIGUILLAGE <- c(0, 0, 10, 14, 16, 7)
verifier("#650 aiguillage de la loi des suites : sous smr, comme sous independante, loi des ordres équiprobables (n+ = 2, n- = 4, R = 3 : espérance 11/3, variance 8/9, p exacte 0,4 ; valeur calculée à la main) ; après brass, glm_reference et sous lissee, loi sur les attendus (énumération), p exacte différente", {
  v <- function(s) valeur(s, paste0("runs/", c("runs", "esperance", "variance", "p_exacte")))
  l <- runs_enum_attendus(A_AIGUILLAGE, 2); e <- sum(1:6 * l)
  attendus <- c(3, e, sum((1:6 - e)^2 * l), sum(l[1:3]))
  u <- function(...) v(cellules_650(A_AIGUILLAGE, D_AIGUILLAGE, ...))
  tous(smr = proche(u("positionnee", "smr", 1L), c(3, 11 / 3, 8 / 9, 0.4), 1e-13, 0),
       independante = proche(u("independante"), c(3, 11 / 3, 8 / 9, 0.4), 1e-13, 0),
       brass = proche(u("positionnee", "brass", 2L), attendus, 1e-13, 0),
       glm_reference = proche(u("positionnee", "glm_reference", 3L), attendus, 1e-13, 0),
       lissee = proche(u("lissee"), attendus, 1e-13, 0),
       distinctes = if (abs(attendus[4L] - 0.4) > 0.01) TRUE else "les deux lois ne se distinguent pas sur ce cas")
})
verifier("#650 signes/esperance_positifs_h0 : somme des P(X_c > A_c), X_c de Poisson(A_c), après brass, glm_reference, sous lissee et independante ; X_c de Bin(O_s, A_c / A_s) sous smr ; un attendu entier à deux ulp près, par défaut ou par excès, garde la valeur de l'entier (A = 12 et 10)", {
  # Référence : sommes des probabilités de x > A, les entiers comptés comme tels.
  poisson <- sum(vapply(A_AIGUILLAGE, function(a) 1 - sum(stats::dpois(0:floor(a), a)), 0))
  binomiale <- sum(vapply(A_AIGUILLAGE, function(a) 1 - sum(stats::dbinom(0:floor(a), 47, a / 47)), 0))
  u <- function(A, ...) valeur(cellules_650(A, D_AIGUILLAGE, ...), "signes/esperance_positifs_h0")
  ecarts <- c(exact = 0, defaut = -2, exces = 2) * .Machine$double.eps
  r <- vapply(ecarts, function(d) {
    A <- A_AIGUILLAGE; A[3:4] <- A[3:4] * (1 + d)
    c(u(A, "positionnee", "brass", 2L), u(A, "positionnee", "glm_reference", 3L), u(A, "lissee"), u(A, "independante"),
      u(A, "positionnee", "smr", 1L))
  }, numeric(5L))
  tous(construit = if (floor(12 * (1 + ecarts[["defaut"]])) == 11 && floor(10 * (1 + ecarts[["defaut"]])) == 9) TRUE
                   else "attendus entiers par défaut non construits",
       valeurs = proche(as.vector(r), rep(c(rep(poisson, 4L), binomiale), 3L), 1e-12, 0),
       distinctes = if (abs(poisson - binomiale) > 0.001) TRUE else "les deux lois ne se distinguent pas sur ce cas")
})

# --- D. J5 : Monte-Carlo (identité exacte ; constat de simulation) -----------------

verifier("J5 : reproductible au bit près à graine égale ; autre graine, autres p-valeurs de Monte-Carlo", {
  a <- stat_j(J1$E, J1$mu, J1$D, B = 199, graine = 7L)
  b <- stat_j(J1$E, J1$mu, J1$D, B = 199, graine = 7L)
  E <- c(rep(64, 30)); mu <- seq(0.01, 0.1, length.out = 30); set.seed(3); Dd <- rpois(30, E * mu)
  c1 <- stat_j(E, mu, Dd, B = 199, graine = 7L); c2 <- stat_j(E, mu, Dd, B = 199, graine = 8L)
  identical(a, b) && !identical(valeur(c1$statistiques, "khi2_pearson/p_monte_carlo"),
                                valeur(c2$statistiques, "khi2_pearson/p_monte_carlo"))
})
verifier("J5 : réplications par blocs de colonnes identiques au tirage d'un seul bloc (découpage par réplications)", {
  A <- c(0.5, 2, 4, 3.5, 10)
  f <- function(Dm) list(s = colSums(Dm), m = Dm[1L, ])
  r1 <- tablexp:::replications_poisson(A, 997, 11L, f)
  r2 <- tablexp:::replications_poisson(A, 997, 11L, f, elements_bloc = 7 * length(A))
  r3 <- tablexp:::sous_graine(11L, stats::rpois(length(A) * 997, A))
  identical(r1, r2) && identical(r1$m, r3[seq(1, length(r3), by = length(A))]) && length(r1$s) == 997L
})
verifier("J5 : état de l'aléa de l'appelant restauré après l'étape (sous_graine)", {
  set.seed(42); avant <- .Random.seed
  stat_j(J1$E, J1$mu, J1$D, B = 19, graine = 3L)
  identical(.Random.seed, avant)
})
# Constat de simulation (plan de la spécification § 5 complété : profil
# d'exposition non consigné, E^c constante par âge retenue ici ; âges 20 à
# 100, mu = exp(-10,4 + 0,1 x), somme A = 497) : 400 jeux sous H0, B = 199.
# Région d'acceptation : taille de chaque p-valeur de Monte-Carlo au plus
# 0,05 + 3 sqrt(0,05 x 0,95 / 400) = 0,0827 (niveau exact P_H0(p_MC <= alpha)
# <= alpha) ; signes asymptotique : taille exacte sous H0 (i) par convolution
# de la loi de Poisson-binomiale de n+ (0,9187), à 3 écarts-types ; la taille
# des signes asymptotique n'est pas comparable aux 0,5220 de la spécification.
# Mesure hors batterie, 2 000 jeux : compte rendu du commit (3).
local({
  ages <- 20:100; mu <- exp(-10.4 + 0.1 * ages)
  E <- rep(497 / sum(mu), length(ages)); A <- E * mu
  set.seed(20261106L, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  Dall <- matrix(rpois(length(A) * 400L, A), nrow = length(A))
  cles <- c("khi2_pearson/p_monte_carlo", "deviance/p_monte_carlo", "signes/p_monte_carlo", "runs/p_monte_carlo",
            "wilcoxon/p_monte_carlo", "signes/p_asymptotique")
  P <- t(vapply(seq_len(400L), function(i)
    valeur(sv(Dall[, i], E, -expm1(-mu), mu, A, rep("retenue", length(A)), rep(1L, length(A)), ages, 0.95, "independante", 199,
              1000L + i)$statistiques, cles), numeric(length(cles))))
  taille <- colMeans(P <= 0.05)
  names(taille) <- cles
  # Taille exacte du test des signes asymptotique : n+ ~ Poisson-binomiale de
  # paramètres P(D_c - A_c > 1e-10 A_c) (aucun A_c entier : n = 81).
  pp <- stats::ppois(floor(A * (1 + 1e-10)), A, lower.tail = FALSE)
  f <- 1
  for (p in pp) f <- c(f * (1 - p), 0) + c(0, f * p)
  k <- 0:length(A)
  t_ex <- sum(f[pmin(1, 2 * stats::pnorm((abs(2 * k - length(A)) - 1) / sqrt(length(A)), lower.tail = FALSE)) <= 0.05])
  verifier(sprintf("J5 constat de simulation, petite base (400 jeux, B = 199) : tailles de Monte-Carlo <= 0,0827 (%s) ; signes asymptotique %.4f, taille exacte %.4f",
                   paste(sprintf("%.4f", taille[1:5]), collapse = ", "), taille[6L], t_ex),
           all(taille[1:5] <= 0.05 + 3 * sqrt(0.05 * 0.95 / 400)) && abs(t_ex - 0.9187) < 5e-5 &&
             abs(taille[6L] - t_ex) <= 3 * sqrt(t_ex * (1 - t_ex) / 400))
})

# Constat de simulation (#666 ; spécification du 02/01/2027, § 1.4) : sur des
# cellules fixées, 400 graines de Monte-Carlo, B = 199 ; rapport de l'erreur
# affichée moyenne à l'écart type des 400 p. Région d'acceptation 0,9 à 1,1 :
# l'écart type estimé sur 400 graines porte une erreur d'environ 3,5 %. Les deux
# jeux donnent des p éloignées de 1 et du plancher 2/(B + 1), où l'erreur est
# surestimée : ne pas les changer sans remesurer. Avant #666 : 0,53 à 0,67.
local({
  GRAINE_666 <- 22940000L  # graines 22940001 à 22940800
  cas <- list(independante = list(D = c(8, 3, 9, 5, 4, 6, 8), A = c(6, 4, 8, 9, 3, 5, 7), segment = NULL, base = GRAINE_666),
              positionnee = list(D = c(1, 2, 5, 10, 16, 12, 11, 8, 6, 5), A = c(3, 4, 6, 8, 13, 13, 12, 9, 5, 3),
                                 segment = rep(1:2, each = 5L), base = GRAINE_666 + 400L))
  rapports <- unlist(lapply(names(cas), function(relation) {
    x <- cas[[relation]]; n <- length(x$D)
    m <- vapply(seq_len(400L), function(i)
      valeur(sv(x$D, rep(100, n), -expm1(-x$A / 100), x$A / 100, x$A, rep("retenue", n), if (is.null(x$segment)) rep(1L, n) else x$segment,
                seq_len(n), 0.95, relation, 199, x$base + i, segment = x$segment)$statistiques,
             c("signes/p_monte_carlo", "wilcoxon/p_monte_carlo", "signes/erreur_monte_carlo", "wilcoxon/erreur_monte_carlo")), numeric(4L))
    c(mean(m[3L, ]) / stats::sd(m[1L, ]), mean(m[4L, ]) / stats::sd(m[2L, ]))
  }))
  verifier(sprintf("#666 c. constat de simulation, 400 graines, B = 199 : erreur affichée moyenne / écart type des p, signes et Wilcoxon, entre 0,9 et 1,1 (independante %.3f et %.3f ; positionnee %.3f et %.3f)",
                   rapports[1L], rapports[2L], rapports[3L], rapports[4L]),
           all(rapports > 0.9 & rapports < 1.1))
})

# --- E. Recoupements indépendants par `stats` --------------------------------------

recouper <- function(D, A, E, mu, s, etiquette) {
  m0 <- stats::glm(D ~ offset(log(A)) - 1, family = stats::poisson())
  m1 <- stats::glm(D ~ 1 + offset(log(A)), family = stats::poisson(), control = stats::glm.control(epsilon = 1e-14))
  O <- sum(D); At <- sum(A)
  pt <- stats::poisson.test(O, At)
  r <- D - A
  np <- sum(r > 0); nm <- sum(r < 0)
  w <- stats::wilcox.test(D / E - mu, exact = FALSE, correct = TRUE)
  verifier(sprintf("recoupement %s : glm Poisson (déviance = G2, somme des résidus de Pearson^2 = X2, exp(coef) = SMR), poisson.test (IC, queues), binom.test (signes), wilcox.test (asymptotique)", etiquette), tous(
    g2 = proche(valeur(s, "deviance/statistique"), stats::deviance(m0), 1e-10, 0),
    x2 = proche(valeur(s, "khi2_pearson/statistique"), sum(stats::residuals(m0, type = "pearson")^2), 1e-10, 0),
    smr = proche(valeur(s, "smr/smr"), exp(unname(stats::coef(m1))), 1e-10, 0),
    ic = proche(valeur(s, c("smr/borne_inf_exacte", "smr/borne_sup_exacte")), as.numeric(pt$conf.int), 1e-12, 0),
    sup = proche(valeur(s, "smr/p_superieure"), stats::poisson.test(O, At, alternative = "greater")$p.value, 1e-12, 0),
    inf = proche(valeur(s, "smr/p_inferieure"), stats::poisson.test(O, At, alternative = "less")$p.value, 1e-12, 0),
    signes = proche(valeur(s, "signes/p_exacte"), stats::binom.test(np, np + nm)$p.value, 1e-12, 0),
    wilc = proche(valeur(s, "wilcoxon/p_asymptotique"), w$p.value, 1e-12, 0)))
}
recouper(as.numeric(J1$D), J1$E * J1$mu, J1$E, J1$mu, s1, "J1")
verifier("recoupement J1 : la p-valeur bilatérale de poisson.test() n'est pas la centrale (0,5234 contre 0,6064)", tous(
  pt = proche(stats::poisson.test(12, 10)$p.value, 0.5234, 0, 1e-4),
  cen = proche(valeur(s1, "smr/p_centrale"), 0.6064, 0, 1e-4)))

# Jeu simulé (20 000 têtes, loi vraie de jeu_reference()) et table vraie.
PERIODE <- list(debut = D("2015-01-01"), fin = D("2024-12-31"))
GM <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
JEU <- local({
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  loi <- list(deces = list(table = GM, facteurs = c(H = 1, F = 0.6)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme", n = 20000, proportion_hommes = 0.5, age_min = 20, age_max = 75, origine = D("2005-01-01"))
  simuler_portefeuille(loi, pf, PERIODE, 20261106L)
})
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
           date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
T_HF <- table_reference(rbind(data.frame(age = GM$age, sexe = "H", qx = GM$qx),
                              data.frame(age = GM$age, sexe = "F", qx = 0.6 * GM$qx)),
                        "GM vraie par sexe", "importee", "loi vraie du jeu simulé (test)")
T_ENS <- table_reference(data.frame(age = GM$age, sexe = "ensemble", qx = 0.8 * GM$qx), "GM ensemble", "importee",
                         "loi moyenne (test)")
VAL <- list(table_reference = "tv", relation_table = "independante", plage_ages = c(20, 90),
            tranches_age = c(20, 50, 70), niveau = 0.95, replications = 199)
plan_v <- function(segmentation = "sexe", convention = "plus_fine", par_annee = FALSE, val = VAL, brut = TRUE,
                   graine = 20261106L) {
  p <- list(transition = list(depart = "vivant", arrivee = "deces"), periode = PERIODE, delai_declaration = 0,
            segmentation = segmentation,
            validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
            etapes = list(donnees = list(exclusions = character(0)),
                          exposition = list(convention = convention, par_annee = par_annee)))
  if (brut) p$etapes$brut <- list(estimateurs = "poisson", niveau = 0.95)
  if (!is.null(val)) p$etapes$validation <- val
  if (!is.null(graine)) p$graine <- graine
  p
}
X <- construire_table(JEU, ROLES, plan_v(), tables_reference = list(tv = T_HF))
V <- X$etapes$validation
local({
  c_ <- V$resultat$cellules
  r <- c_$etat == "retenue"
  o <- order(c_$sexe[r], c_$age[r])
  recouper(as.numeric(c_$evenements[r][o]), c_$attendus[r][o], c_$exposition_centrale[r][o], c_$taux_table[r][o],
           V$resultat$statistiques, "jeu simulé (20 000 têtes)")
  d <- (c_$evenements / c_$exposition_centrale - c_$taux_table)[r]
  verifier("recoupement jeu simulé : sans ex aequo, n <= 1000, p exacte de Wilcoxon = wilcox.test(exact = TRUE)", tous(
    groupes = proche(valeur(V$resultat$statistiques, "wilcoxon/groupes_ex_aequo"), 0, 0, 0),
    p = proche(valeur(V$resultat$statistiques, "wilcoxon/p_exacte"), stats::wilcox.test(d, exact = TRUE)$p.value, 1e-12, 0)))
})

# --- F. Étape dans construire_table() (identité exacte ; valeur calculée à la main) --

verifier("étape : mu^ (taux_brut) identique au taux de Poisson de l'étape brut, cellule par cellule", {
  b <- X$etapes$brut$resultat$poisson
  c_ <- V$resultat$cellules
  k <- match(paste(c_$sexe, c_$age), paste(b$sexe, b$age))
  identical(c_$taux_brut[!is.na(k)], b$taux[k[!is.na(k)]]) && all(is.na(c_$taux_brut[is.na(k)]))
})
verifier("étape : grille sexe x âges 20 à 90 ; identité O + sans attendu + hors plage = événements de l'exposition", {
  c_ <- V$resultat$cellules; d <- V$diagnostics
  nrow(c_) == 2L * 71L && identical(c_$age, rep(20:90, 2L)) &&
    sum(c_$evenements[c_$etat == "retenue"]) + d$evenements_sans_attendu + d$evenements_hors_plage ==
      sum(X$etapes$exposition$resultat$exposition$evenements) &&
    valeur(V$resultat$statistiques, "smr/observes") == sum(c_$evenements[c_$etat == "retenue"])
})
verifier("étape : paramètres (référence de méthode M244, p = 0, appariement par sexe), monte_carlo (B tirages, graine du plan)", {
  p <- V$parametres
  identical(p$reference_methode, tablexp:::REFERENCE_METHODE_VALIDATION) && identical(p$parametres_estimes, 0L) &&
    identical(p$appariement_sexe, "par_sexe") && identical(p$table_reference, "tv") &&
    identical(p$table_nom, "GM vraie par sexe") && identical(V$resultat$monte_carlo$tirages_effectues, 199L) &&
    identical(V$resultat$monte_carlo$graine, 20261106L) && identical(X$fiche$graine_mention, "graine du plan")
})
verifier("étape : sous-groupes segment x tranche, tranche, segment ; somme des O par regroupement = O global", {
  g <- V$resultat$sous_groupes
  O <- valeur(V$resultat$statistiques, "smr/observes")
  identical(unique(g$regroupement), c("segment_tranche", "tranche", "segment")) &&
    all(tapply(g$observes, g$regroupement, sum) == O) &&
    identical(g$tranche_fin[g$regroupement == "tranche"], c(49L, 69L, 90L))
})
verifier("étape : table « ensemble » face à une segmentation par sexe -> appariement ensemble_par_sexe, mention au rapport", {
  x <- construire_table(JEU, ROLES, plan_v(brut = FALSE), tables_reference = list(tv = T_ENS))
  h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"
  identical(x$etapes$validation$parametres$appariement_sexe, "ensemble_par_sexe") &&
    grepl("appliquée à chaque sexe de la segmentation", h, fixed = TRUE)
})
verifier("étape : par_annee = TRUE admis, séquences sexe x année, sous-groupe annee ; SMR égal au cas sans année (O, A additifs)", {
  x <- construire_table(JEU, ROLES, plan_v(par_annee = TRUE, brut = FALSE), tables_reference = list(tv = T_HF))
  v <- x$etapes$validation
  s <- v$resultat$statistiques
  tous(seq = proche(valeur(s, "runs/sequences"), 20, 0, 0),
       smr = proche(valeur(s, "smr/smr"), valeur(V$resultat$statistiques, "smr/smr"), 1e-12, 0),
       an = if ("annee" %in% v$resultat$sous_groupes$regroupement && identical(nrow(v$resultat$sequences_runs), 20L)) TRUE else "annee")
})
verifier("étape : relation ajustee_hors_outil -> aucun tirage, sous-groupes sans bornes (ddl_non_etabli), mention au rapport", {
  val <- VAL; val$relation_table <- "ajustee_hors_outil"
  x <- construire_table(JEU, ROLES, plan_v(val = val, brut = FALSE), tables_reference = list(tv = T_HF))
  v <- x$etapes$validation
  g <- v$resultat$sous_groupes
  h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"
  identical(v$resultat$monte_carlo$tirages_effectues, 0L) && identical(v$parametres$parametres_estimes, NA_integer_) &&
    all(g$etat == "ddl_non_etabli") && all(is.na(g$p_centrale)) && !anyNA(g$smr) &&
    grepl("Relation « ajustee_hors_outil »", h, fixed = TRUE) &&
    !grepl("seules les p-valeurs de Monte-Carlo ont un niveau garanti", h, fixed = TRUE) &&
    !grepl("Aucune correction de multiplicité", h, fixed = TRUE) &&
    !grepl("p-valeurs de Monte-Carlo : p_MC = (1 + K) / (B + 1)", h, fixed = TRUE)
})

# États de cellule et décomptes (calculer_validation() en appel direct ; valeur
# calculée à la main) : âge 50 sans exposition ni décès ; 51 décès sans
# exposition ; 52 q~ = 0 sans décès ; 53 q~ = 0 avec 2 décès ; 54 à 56
# retenues ; 57 absent de l'exposition (grille) ; 60 hors plage.
EXPO <- data.frame(age = c(50L, 51L, 52L, 53L, 54L, 55L, 56L, 60L), exposition_jours = 0,
                   exposition_centrale = c(0, 0, 10, 10, 100, 120, 80, 50), evenements = c(0L, 1L, 0L, 2L, 1L, 3L, 0L, 4L),
                   sorties_concurrentes = 0L)
T_ET <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = ifelse(40:70 %in% 52:53, 0, 0.01)),
                        "etats", "importee", "test")
validation_directe <- function(expo = EXPO, table = T_ET, plage = c(50, 57), segmentation = character(0), ...) {
  a <- list(exposition = expo, segmentation = segmentation, par_annee = FALSE, convention = "dernier_anniversaire",
            table = table, table_reference = "t", relation_table = "independante", plage_ages = plage,
            tranches_age = plage[1L], niveau = 0.95, replications = 19, graine = 5L, positionnement = NULL,
            etat_de = "tete")
  m <- list(...)
  a[names(m)] <- m
  do.call(tablexp:::calculer_validation, a)
}
verifier("états : retenue, sans_exposition (âges 50 et 57), taux_table_nul, evenement_sans_exposition, evenement_sous_taux_nul ; avertissement evenements_sans_attendu ; hors plage", {
  r <- validation_directe()
  c_ <- r$resultat$cellules
  d <- r$diagnostics
  identical(c_$age, 50:57) &&
    identical(c_$etat, c("sans_exposition", "evenement_sans_exposition", "taux_table_nul", "evenement_sous_taux_nul",
                         "retenue", "retenue", "retenue", "sans_exposition")) &&
    identical(d$etats$cellules, c(3L, 2L, 1L, 1L, 1L)) && identical(d$evenements_sans_attendu, 3L) &&
    identical(d$evenements_hors_plage, 4L) && identical(d$exposition_hors_plage, 50) && identical(d$cellules_hors_plage, 1L) &&
    identical(r$avertissements$code, "evenements_sans_attendu") && identical(r$avertissements$nombre, 2L) &&
    identical(valeur(r$resultat$statistiques, "smr/observes"), 4) && all(is.na(c_$residu_pearson[c_$etat != "retenue"]))
})
# Type des dénombrements (#174) : cellules_retenues des sous-groupes en integer,
# comme celui du diagnostic, quel que soit le nombre de segments ou de cellules.
verifier("dénombrements (#174) : sous_groupes$cellules_retenues et diagnostics$cellules_retenues en integer, un seul segment (segmentation vide), table vide, par_annee sans cellule, relation ajustee_hors_outil, segmentation par sexe", {
  expo_a <- EXPO; expo_a$annee <- 2020L
  cas <- list(un_segment = validation_directe(), vide = validation_directe(expo = EXPO[0L, ]),
              ajustee = validation_directe(relation_table = "ajustee_hors_outil"),
              annee_vide = validation_directe(expo = expo_a[0L, ], par_annee = TRUE),
              par_sexe = X$etapes$validation)
  types <- vapply(cas, function(r) paste(typeof(r$resultat$sous_groupes$cellules_retenues),
                                         typeof(r$diagnostics$cellules_retenues)), "")
  g <- cas$un_segment$resultat$sous_groupes
  tous(types = if (all(types == "integer integer")) TRUE else paste(names(types), types, collapse = "; "),
       valeurs = if (identical(g$cellules_retenues, 3L) && identical(cas$un_segment$diagnostics$cellules_retenues, 3L) &&
                     identical(cas$vide$resultat$sous_groupes$cellules_retenues, 0L)) TRUE else "décomptes",
       sexe = {
         sg <- cas$par_sexe$resultat$sous_groupes
         som <- vapply(c("segment", "tranche"), function(r) sum(sg$cellules_retenues[sg$regroupement == r]), 0)
         if (identical(as.integer(som), rep(cas$par_sexe$diagnostics$cellules_retenues, 2L))) TRUE else "somme par regroupement"
       })
})
# Type des dénombrements (#199 ; ADR 0009, point 9.6) : les neuf chemins de
# l'étape validation en integer dans toutes les branches (cellules retenues,
# aucune cellule retenue avec sequences_runs vide, ajustee_hors_outil sans
# tirage, par_annee sans cellule, construction par sexe) ; valeurs écrites à
# la main sur un_segment.
types_validation_199 <- function(r) {
  t <- c(sous_groupes_observes = typeof(r$resultat$sous_groupes$observes),
         positifs = typeof(r$resultat$sequences_runs$positifs), negatifs = typeof(r$resultat$sequences_runs$negatifs),
         runs = typeof(r$resultat$sequences_runs$runs),
         tirages_effectues = typeof(r$resultat$monte_carlo$tirages_effectues),
         etats_evenements = typeof(r$diagnostics$etats$evenements),
         evenements_sans_attendu = typeof(r$diagnostics$evenements_sans_attendu),
         evenements_hors_plage = typeof(r$diagnostics$evenements_hors_plage),
         evenements_total = typeof(r$diagnostics$evenements_total))
  if (all(t == "integer")) TRUE else paste(names(t)[t != "integer"], t[t != "integer"], collapse = ", ")
}
verifier("dénombrements (#199) : sous_groupes$observes, sequences_runs (positifs, negatifs, runs), tirages_effectues, diagnostics (etats$evenements, evenements_sans_attendu, evenements_hors_plage, evenements_total) en integer, cinq branches ; valeurs inchangées", {
  expo_a <- EXPO; expo_a$annee <- 2020L
  un <- validation_directe()
  vide <- validation_directe(expo = EXPO[0L, ])
  cas <- list(un_segment = un, vide = vide, ajustee = validation_directe(relation_table = "ajustee_hors_outil"),
              annee_vide = validation_directe(expo = expo_a[0L, ], par_annee = TRUE), par_sexe = X$etapes$validation)
  d <- un$diagnostics
  do.call(tous, c(lapply(cas, types_validation_199), list(
    vide_seq = if (nrow(vide$resultat$sequences_runs) == 0L && identical(vide$resultat$monte_carlo$tirages_effectues, 0L))
                 TRUE else "aucune cellule retenue : sequences_runs vide et aucun tirage attendus",
    valeurs = if (identical(d$etats$evenements, c(4L, 0L, 0L, 1L, 2L)) && identical(d$evenements_total, 11L) &&
                  identical(un$resultat$sous_groupes$observes, 4L) &&
                  identical(un$resultat$monte_carlo$tirages_effectues, 19L)) TRUE else "valeurs")))
})
verifier("états : E^c = 0 et q~ = 1 -> A = 0, état sans_exposition, pas de refus ni de NaN", {
  t1 <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = ifelse(40:70 == 50, 1, 0.01)), "u", "importee", "test")
  r <- validation_directe(table = t1)
  identical(r$resultat$cellules$attendus[1L], 0) && identical(r$resultat$cellules$etat[1L], "sans_exposition")
})

# --- G. Refus (valeur calculée à la main : module, motif, ordre) --------------------

P0 <- plan_v()
avec_val <- function(nom, v) { p <- P0; p$etapes$validation[nom] <- list(v); p }
for (cas in list(list("table_reference", 1, "cle_table_invalide"), list("table_reference", "", "cle_table_invalide"),
                 list("relation_table", "independant", "relation_table_invalide"),
                 list("relation_table", NA_character_, "relation_table_invalide"),
                 list("plage_ages", c(20L, 90L), "plage_ages_invalide"), list("plage_ages", c(90, 20), "plage_ages_invalide"),
                 list("plage_ages", c(-1, 20), "plage_ages_invalide"), list("plage_ages", 20, "plage_ages_invalide"),
                 list("plage_ages", c(20.5, 90), "plage_ages_invalide"),
                 list("tranches_age", c(20L, 50L), "tranches_age_invalides"),
                 list("tranches_age", c(30, 50), "tranches_age_invalides"),
                 list("tranches_age", c(20, 50, 50), "tranches_age_invalides"),
                 list("tranches_age", c(20, 91), "tranches_age_invalides"),
                 list("niveau", 1, "niveau_invalide"), list("niveau", c(a = 0.95), "niveau_invalide"),
                 list("replications", 999L, "replications_invalides"), list("replications", 0, "replications_invalides"),
                 list("replications", 9.5, "replications_invalides"), list("replications", c(9, 9), "replications_invalides")))
  verifier(sprintf("refus valider_plan : %s = %s -> %s (module validation)", cas[[1L]], paste(deparse(cas[[2L]]), collapse = ""),
                   cas[[3L]]),
           controle(refus_de(valider_plan(avec_val(cas[[1L]], cas[[2L]]))), "validation", cas[[3L]]))
verifier("refus valider_plan : #449 niveau = 1 - 2^-53 -> niveau_invalide (module validation, details$niveau identique) ; 1 - 2^-52, 0,95 et 0,99 admis (mutation : garde niveau >= 1 restaurée ; seuil inventé, niveau >= 1 - 2^-52 ou > 0,9999)", {
  r <- refus_de(valider_plan(avec_val("niveau", 1 - 2^-53)))
  tous(refus = controle(r, "validation", "niveau_invalide"), details = identical(r$details, list(niveau = 1 - 2^-53)),
       texte = !is.null(r) && grepl("entre cette valeur et 1", conditionMessage(r), fixed = TRUE),
       admis = all(vapply(c(1 - 2^-52, 0.95, 0.99), function(v) is.null(refus_de(valider_plan(avec_val("niveau", v)))), NA)))
})
verifier("refus : validation au plan sans graine -> graine_manquante (étape aléatoire, #61)",
         controle(refus_de(valider_plan(plan_v(graine = NULL))), "construire_table", "graine_manquante"))
verifier("refus : validation sans exposition -> etape_prealable_manquante",
         controle(refus_de(valider_plan({ p <- P0; p$etapes$exposition <- NULL; p$etapes$brut <- NULL; p })),
                  "construire_table", "etape_prealable_manquante"))
# Appels de construire_table() et preparer_donnees() pendant expr (trace(),
# même méthode que tests/unitaires/test_tables_reference.R).
ns <- asNamespace("tablexp")
compter_appels <- function(expr) {
  n <- new.env()
  n$construire_table <- 0L; n$preparer_donnees <- 0L
  for (f in c("construire_table", "preparer_donnees"))
    suppressMessages(trace(f, where = ns, print = FALSE,
                           tracer = bquote(assign(.(f), get(.(f), envir = .(n)) + 1L, envir = .(n)))))
  on.exit(for (f in c("construire_table", "preparer_donnees")) suppressMessages(untrace(f, where = ns)))
  r <- tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
  list(refus = r, n = c(construire_table = n$construire_table, preparer_donnees = n$preparer_donnees))
}
# Refus avant exécution : preparer_donnees() jamais appelée.
avant_execution <- function(expr_plan, tables, motif) {
  a <- compter_appels(construire_table(JEU, ROLES, expr_plan, tables_reference = tables))
  r <- controle(a$refus, "validation", motif)
  if (isTRUE(r) && a$n[["preparer_donnees"]]) "preparer_donnees() appelée" else r
}
verifier("refus avant exécution : convention age_atteint_annee -> convention_validation_non_admise (Q7 (a))",
         avant_execution(plan_v(convention = "age_atteint_annee"), list(tv = T_HF), "convention_validation_non_admise"))
verifier("refus avant exécution : table avec annee -> table_annee_non_admise", {
  ta <- table_reference(data.frame(age = rep(0:120, 2), sexe = "ensemble", qx = 0.01, annee = rep(2015:2016, each = 121)),
                        "prospective", "importee", "test")
  avant_execution(P0, list(tv = ta), "table_annee_non_admise")
})
verifier("refus avant exécution : table de génération -> table_generation_non_admise (ADR 0019, point 2.3), message et details", {
  tg <- table_reference(data.frame(age = rep(0:120, 2), sexe = "ensemble", qx = 0.01, generation = rep(1950:1951, each = 121)),
                        "génération", "importee", "test")
  ok <- avant_execution(P0, list(tv = tg), "table_generation_non_admise")
  r <- refus_de(construire_table(JEU, ROLES, P0, tables_reference = list(tv = tg)))
  if (!isTRUE(ok)) ok else if (!identical(r$details, list(cle = "tv"))) "details"
  else if (!identical(conditionMessage(r), paste("Validation : la table de clé « tv » est une table de génération (colonne generation) ;",
                                                 "cette version ne valide que des tables sans axe temporel (ADR 0019).")))
    conditionMessage(r) else TRUE
})
verifier("refus avant exécution : table par sexe sans sexe dans la segmentation -> table_sexe_incompatible",
         avant_execution(plan_v(segmentation = character(0)), list(tv = T_HF), "table_sexe_incompatible"))
verifier("refus avant exécution : plage d'âges non couverte -> plage_ages_hors_table",
         avant_execution(P0, list(tv = table_reference(data.frame(age = 30:120, sexe = "ensemble", qx = 0.01), "court",
                                                       "importee", "test")), "plage_ages_hors_table"))
verifier("refus (appel direct, défense) : table mêlant ensemble et H -> table_sexes_ambigus", {
  t <- data.frame(age = c(20:90, 20:90), sexe = rep(c("H", "ensemble"), each = 71), qx = 0.01, stringsAsFactors = FALSE)
  controle(refus_de(tablexp:::controler_entrees_validation(t, "t", "dernier_anniversaire", "sexe", c(20, 90), "validation")),
           "validation", "table_sexes_ambigus")
})
verifier("refus en cours d'étape : table H seule face à H et F -> cellule_sans_valeur_table", {
  th <- table_reference(data.frame(age = 0:120, sexe = "H", qx = GM$qx), "H seul", "importee", "test")
  controle(refus_de(construire_table(JEU, ROLES, P0, tables_reference = list(tv = th))), "validation", "cellule_sans_valeur_table")
})
verifier("refus en cours d'étape : q~ = 1 avec E^c > 0 -> taux_table_egal_un",
         controle(refus_de(validation_directe(table = table_reference(data.frame(age = 40:70, sexe = "ensemble",
                                                                                 qx = ifelse(40:70 == 55, 1, 0.01)),
                                                                      "u", "importee", "test"))),
                  "validation", "taux_table_egal_un"))
verifier("refus : rôle de pondération (montant) sans définition du montant -> definition_montant_manquante ; avec elle, étape validation admise, sans tirage (E2.8 ; #626, #633 ; test_validation_ponderee.R)", {
  j <- JEU; j$m <- 1
  p <- c(P0, list(definition_montant = list(nature = "capital", date_mesure = "constant", reassurance = "brut")))
  a <- controle(refus_de(construire_table(j, c(ROLES, montant = "m"), P0, tables_reference = list(tv = T_HF))),
                "construire_table", "definition_montant_manquante")
  x <- construire_table(j, c(ROLES, montant = "m"), p, tables_reference = list(tv = T_HF))
  if (!isTRUE(a)) a
  else identical(x$etapes$validation$resultat$monte_carlo$tirages_effectues, 0L) &&
    "validation_ponderee_sans_tirage" %in% x$avertissements$code
})

# --- H. Bout en bout de #73 (M247) : construction, fiche, rejeu, rapport ------------

verifier("bout en bout : fiche/tables_reference porte la clé tv (importee, empreinte de table) ; rejeu identical() hors execution", {
  f <- lire_fiche(ecrire_fiche(X$fiche))
  r <- rejouer_fiche(JEU, f, list(tv = T_HF))
  identical(names(X$fiche$tables_reference), "tv") && identical(X$fiche$tables_reference$tv$statut, "importee") &&
    identical(X$fiche$tables_reference$tv$empreinte, tablexp:::empreinte_table(T_HF)) &&
    identical(sans_execution(r$construction), sans_execution(X)) && all(r$bilan$verdict[1:8] == "conforme")
})
verifier("bout en bout : ligne 8 du bilan, table reçue : lu = empreinte de la fiche, attendu = empreinte recalculée (reçue), même sens que les details du refus (#160)", {
  f <- lire_fiche(ecrire_fiche(X$fiche))
  b <- rejouer_fiche(JEU, f, list(tv = T_HF))$bilan
  emp <- tablexp:::empreinte_table(T_HF)
  t2 <- T_HF; t2$qx[5L] <- t2$qx[5L] * (1 + .Machine$double.eps)
  t2 <- table_reference(data.frame(age = t2$age, sexe = t2$sexe, qx = t2$qx), "GM vraie par sexe", "importee",
                        "loi vraie du jeu simulé (test)")
  d <- refus_de(rejouer_fiche(JEU, f, list(tv = t2)))$details
  identical(b$controle[8L], "tables_reference") &&
    identical(b$attendu[8L], sprintf("tv : %s (reçue)", emp)) && identical(b$lu[8L], sprintf("tv : %s", f$tables_reference$tv$empreinte)) &&
    identical(f$tables_reference$tv$empreinte, emp) && identical(d$lu, emp) && identical(d$attendu, tablexp:::empreinte_table(t2))
})
verifier("bout en bout : rejeu sans la table -> table_reference_absente ; avec une table altérée d'un ulp -> empreinte_table_discordante", {
  f <- X$fiche
  t2 <- T_HF; t2$qx[5L] <- t2$qx[5L] * (1 + .Machine$double.eps)
  t2 <- table_reference(data.frame(age = t2$age, sexe = t2$sexe, qx = t2$qx), "GM vraie par sexe", "importee",
                        "loi vraie du jeu simulé (test)")
  tous(a = controle(refus_de(rejouer_fiche(JEU, f)), "construire_table", "table_reference_absente"),
       b = controle(refus_de(rejouer_fiche(JEU, f, list(tv = t2))), "construire_table", "empreinte_table_discordante"))
})
verifier("bout en bout : rejeu d'une fiche dont la plage dépasse la table -> plage_ages_hors_table, levé par l'unique appel de construire_table() avant toute étape (#82 : contrôle d'entrée fait une fois)", {
  f <- X$fiche
  f$plan$etapes$validation$plage_ages <- c(20, 130)
  a <- compter_appels(rejouer_fiche(JEU, f, list(tv = T_HF)))
  r <- controle(a$refus, "validation", "plage_ages_hors_table")
  if (isTRUE(r) && !identical(a$n, c(construire_table = 1L, preparer_donnees = 0L))) "appels" else r
})
# Refus du contrôle 1.3 et des contrôles d'entrée de la validation au rejeu
# (#82 ; avis (P) rafraîchi, critère 4) : même module, motif, message et
# details que construire_table() sur le plan, la provenance et les tables de
# la fiche (identité exacte).
for (cas in list(
  list("clé citée par le plan absente de fiche/tables_reference (1.3)", "construire_table", "table_reference_absente",
       function(f) { f$plan$etapes$validation$table_reference <- "autre"; f }),
  list("plage d'âges hors de la table (contrôle d'entrée de la validation)", "validation", "plage_ages_hors_table",
       function(f) { f$plan$etapes$validation$plage_ages <- c(20, 130); f }),
  list("segmentation sans sexe, table par sexe (contrôle d'entrée de la validation)", "validation",
       "table_sexe_incompatible", function(f) { f$plan$segmentation <- character(0); f }))) {
  f <- cas[[4L]](X$fiche)
  r <- refus_de(rejouer_fiche(JEU, f, list(tv = T_HF)))
  r_ct <- refus_de(construire_table(JEU, f$roles, f$plan, f$provenance, list(tv = T_HF)))
  verifier(sprintf("rejeu (#82), %s : %s/%s, refus identical() à celui de construire_table()", cas[[1L]], cas[[2L]],
                   cas[[3L]]),
           if (is.null(r) || is.null(r_ct)) "aucun refus" else
             if (!identical(unclass(r), unclass(r_ct))) "refus différent de celui de construire_table()" else
               controle(r, cas[[2L]], cas[[3L]]))
}
# Comptes d'exécution (#82 ; #164, point 2, M281 ; valeur calculée à la main,
# mesurée par trace() sur l'espace de noms installé) : construire_table()
# exécute chaque contrôle une fois ; rejouer_fiche() exécute la couche
# plan-rôles deux fois (contrôle 6 du rejeu, puis construire_table()), le
# contrôle 1.3 et les contrôles d'entrée de la validation une fois.
CONTROLES_82 <- c("valider_plan", "controler_roles", "deduire_recette", "resoudre_convention", "controler_provenance",
                  "controler_plan_roles", "controler_entrees", "controler_tables_reference",
                  "controler_entrees_validation", "construire_table")
compter_82 <- function(expr) {
  n <- new.env()
  for (f in CONTROLES_82) assign(f, 0L, envir = n)
  for (f in CONTROLES_82)
    suppressMessages(trace(f, where = ns, print = FALSE,
                           tracer = bquote(assign(.(f), get(.(f), envir = .(n)) + 1L, envir = .(n)))))
  on.exit(for (f in CONTROLES_82) suppressMessages(untrace(f, where = ns)))
  force(expr)
  vapply(CONTROLES_82, function(f) get(f, envir = n), 0L)
}
verifier("comptes (#82 ; #164, point 2) : construire_table() sur un plan à validation, chaque contrôle une fois", {
  # Par l'espace de noms : la copie de construire_table() de l'environnement
  # du package attaché n'est pas tracée par trace(where = ns).
  a <- compter_82(tablexp:::construire_table(JEU, ROLES, P0, tables_reference = list(tv = T_HF)))
  if (all(a == 1L)) TRUE else paste(names(a), a, sep = "=", collapse = " ")
})
verifier("comptes (#82 ; #164, point 2) : rejouer_fiche() sur un plan à validation : couche plan-rôles 2, controler_tables_reference() 1, controler_entrees_validation() 1, construire_table() 1", {
  f <- lire_fiche(ecrire_fiche(X$fiche))
  a <- compter_82(rejouer_fiche(JEU, f, list(tv = T_HF)))
  attendu <- c(valider_plan = 2L, controler_roles = 2L, deduire_recette = 2L, resoudre_convention = 2L,
               controler_provenance = 2L, controler_plan_roles = 2L, controler_entrees = 1L,
               controler_tables_reference = 1L, controler_entrees_validation = 1L, construire_table = 1L)
  if (identical(a, attendu)) TRUE else paste(names(a), a, sep = "=", collapse = " ")
})
verifier("rapport : section etape_validation avec ses mentions fixes (sans verdict, independante, H0, multiplicité, Monte-Carlo, référence) et ses tables", {
  h <- rawToChar(ecrire_rapport(X)); Encoding(h) <- "UTF-8"
  all(vapply(c("<section id=\"etape_validation\">", "Aucune table positionnée n'est produite",
               "Relation « independante »", "Hypothèse nulle : D_c ~ Poisson(A_c)", "Aucune correction de multiplicité",
               "p_MC = (1 + K) / (B + 1)", "Référence de méthode",
               "seules les p-valeurs de Monte-Carlo ont un niveau garanti",
               "<caption><code>etapes/validation/resultat/statistiques</code>",
               "<caption><code>etapes/validation/resultat/cellules</code>"),
             function(m) grepl(m, h, fixed = TRUE), NA)) &&
    !grepl("Unité d'observation contrat, sans identifiant de tête", h, fixed = TRUE)
})
verifier("rapport : plan sans validation -> « Étape « validation » : non demandée par le plan »", {
  x <- construire_table(JEU, ROLES, plan_v(val = NULL, graine = NULL))
  h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"
  grepl("<p>Étape « validation » : non demandée par le plan (chemin etapes/validation absent de l'objet).</p>", h, fixed = TRUE)
})
verifier("rapport : unité contrat (sans id_tete) -> mention validation_unite_contrat (sens de l'erreur propre à chaque grandeur, #361), en entier ; hypothèse nulle de l'objet égale à l'élément tete de HYPOTHESE_VALIDATION_PAR_ETAT_DE", {
  x <- construire_table(JEU, ROLES[names(ROLES) != "id_tete"], plan_v(brut = FALSE), tables_reference = list(tv = T_HF))
  h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"
  m <- tablexp:::echapper_html(tablexp:::MENTIONS_RAPPORT[["validation_unite_contrat"]])
  grepl(paste0("<p>", m, "</p>"), h, fixed = TRUE) &&
    identical(x$etapes$validation$parametres$hypothese_nulle, tablexp:::selon_etat_de(tablexp:::HYPOTHESE_VALIDATION_PAR_ETAT_DE, "tete"))
})
# Textes de #361 (spécification d'actuary-approfondi, commentaire 7137100694 ;
# Q-A (a) : qualification asymptotique), mot pour mot.
verifier("#361 élément tete de HYPOTHESE_VALIDATION_PAR_ETAT_DE (littéral de la spécification) : mention d'unité renvoyant au sens de l'erreur propre à chaque grandeur, sans « anti-conservateurs » ni le préfixe de C1 (#359) ; marquée UTF-8",
         identical(tablexp:::selon_etat_de(tablexp:::HYPOTHESE_VALIDATION_PAR_ETAT_DE, "tete"), paste(
           "H0 (i) : D_c ~ Poisson(A_c) indépendants, A_c = E^c_c mu~_c, mu~_c = -ln(1 - q~_c) ; exacte avec E^c tenue",
           "pour fixe, asymptotique sous le modèle de survie (E^c aléatoire) ; unités d'observation indépendantes",
           "(sous l'unité contrat, les décès sont sur-dispersés : sens de l'erreur propre à chaque grandeur, colonne",
           "statut de etapes/validation/resultat/statistiques) ; cellule [x, x+1) de la convention",
           "dernier_anniversaire.")) &&
           !grepl("anti-conservat", tablexp:::selon_etat_de(tablexp:::HYPOTHESE_VALIDATION_PAR_ETAT_DE, "tete"), fixed = TRUE) &&
           !grepl("indépendantes ; sous l'unité contrat", tablexp:::selon_etat_de(tablexp:::HYPOTHESE_VALIDATION_PAR_ETAT_DE, "tete"), fixed = TRUE) &&
           identical(Encoding(tablexp:::selon_etat_de(tablexp:::HYPOTHESE_VALIDATION_PAR_ETAT_DE, "tete")), "UTF-8"))
verifier("#361 validation_unite_contrat (littéral de la spécification) : sur-dispersion phi, grandeurs faussées dès phi > 1, anti-conservatisme à attendus grands seulement (résultat asymptotique), sens non établi à petits attendus et pour les signes, les suites et Wilcoxon",
         identical(unname(tablexp:::MENTIONS_RAPPORT[["validation_unite_contrat"]]), paste(
           "Unité d'observation contrat, sans identifiant de tête (fiche/avertissement_unite) : la variance des décès",
           "est sur-dispersée d'un facteur phi = somme k^2 E / somme k E >= 1 (k nombre de contrats d'une tête) ; dès",
           "que phi > 1, les p-valeurs, intervalles et variances calculés sous l'hypothèse d'unités d'observation",
           "indépendantes sont faussés. Le sens de l'erreur est propre à chaque grandeur (colonne statut du résultat de",
           "l'étape) : à attendus grands (résultat asymptotique), les tests fondés sur la loi de Poisson des décès sont",
           "anti-conservateurs (p-valeurs trop petites) et les intervalles trop étroits ; à petits attendus, ce sens",
           "n'est pas établi en général, ni, à tout attendu, pour les tests des signes, des suites et de Wilcoxon. phi",
           "n'est pas mesurable sans identifiant de tête.")))

# --- période sans exposition, vide partiel et sous-groupes vides (#210, M399) -------

# Portefeuille réduit (3 000 têtes) : mêmes lois et période que JEU.
JEU_P <- local({
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  loi <- list(deces = list(table = GM, facteurs = c(H = 1, F = 0.6)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme", n = 3000, proportion_hommes = 0.5, age_min = 20, age_max = 75, origine = D("2005-01-01"))
  simuler_portefeuille(loi, pf, PERIODE, 20261106L)
})
VAL_P <- modifyList(VAL, list(replications = 19))
verifier("CA1 (#210) : données de 2005-2024, période 1990 -> refus exposition / periode_sans_exposition, quelles que soient la relation (independante, ajustee_hors_outil) et la valeur de par_annee (avant : erreur « replacement has 1 row, data has 0 » sous par_annee = TRUE) ; aucune erreur R brute", {
  p0 <- list(debut = D("1990-01-01"), fin = D("1990-12-31"))
  e <- character(0)
  for (rel in c("independante", "ajustee_hors_outil")) for (pa in c(TRUE, FALSE)) {
    pl <- plan_v(par_annee = pa, val = modifyList(VAL_P, list(relation_table = rel)))
    pl$periode <- p0
    r <- tryCatch(construire_table(JEU_P, ROLES, pl, tables_reference = list(tv = T_HF)), error = function(c) c)
    ok <- if (!inherits(r, "refus_tablexp")) paste("erreur ou construction :", class(r)[1L]) else controle(r, "exposition", "periode_sans_exposition")
    if (!isTRUE(ok)) e <- c(e, paste(rel, pa, ok))
  }
  if (length(e)) paste(e, collapse = " | ") else TRUE
})
verifier("CA4 (#210) : le message cite la période, sa fin effective (fin moins délai) ; les détails donnent les nombres d'observations et de cellules (valeurs écrites à la main : début 1990-01-01, fin 1990-12-31, délai 30 j -> fin effective 1990-12-01)", {
  pl <- plan_v(par_annee = FALSE, val = NULL, graine = NULL)
  pl$periode <- list(debut = D("1990-01-01"), fin = D("1990-12-31")); pl$delai_declaration <- 30
  r <- refus_de(construire_table(JEU_P, ROLES, pl))
  m <- if (is.null(r)) "" else conditionMessage(r)
  ok <- controle(r, "exposition", "periode_sans_exposition")
  if (!isTRUE(ok)) ok
  else if (!all(vapply(c("entre 1990-01-01 et la fin effective 1990-12-01", "(fin 1990-12-31, délai 30 jour(s))",
                         "construction est refusée"), grepl, NA, x = m, fixed = TRUE))) m
  else if (!identical(r$details$debut, D("1990-01-01")) || !identical(r$details$fin_effective, D("1990-12-01")) ||
           !identical(r$details$cellules, 0L) || !is.integer(r$details$observations) || r$details$observations < 1L)
    "details"
  else TRUE
})
verifier("CA6 (#210) : vide partiel produit de bout en bout (contrats sortis avant 2018, par_annee, relations independante et ajustee_hors_outil) : toutes les étapes produites ; années 2018 à 2024 à cellules_retenues 0, observes 0, attendus 0, état aucune_cellule_retenue ; années 2015 à 2017 à cellules retenues ; annee integer", {
  j2 <- JEU_P[JEU_P$date_entree < D("2018-01-01"), ]
  fin_av <- is.na(j2$date_sortie) | j2$date_sortie >= D("2018-01-01")
  j2$date_sortie[fin_av] <- D("2017-12-31"); j2$cause_sortie[fin_av] <- "rachat"
  e <- character(0)
  for (rel in c("independante", "ajustee_hors_outil")) {
    x <- tryCatch(construire_table(j2, ROLES, plan_v(par_annee = TRUE, val = modifyList(VAL_P, list(relation_table = rel))),
                                   tables_reference = list(tv = T_HF)), error = function(c) c)
    if (inherits(x, "error")) { e <- c(e, paste(rel, ":", conditionMessage(x))); next }
    sg <- x$etapes$validation$resultat$sous_groupes
    a <- sg[sg$regroupement == "annee", ]
    vides <- a$annee >= 2018L
    if (!is.integer(sg$annee) || !identical(a$annee, 2015:2024) || !all(a$cellules_retenues[!vides] > 0L) ||
        !all(a$cellules_retenues[vides] == 0L) || !all(a$observes[vides] == 0L) || !all(a$attendus[vides] == 0) ||
        !all(a$etat[vides] == "aucune_cellule_retenue") || any(a$etat[!vides] == "aucune_cellule_retenue"))
      e <- c(e, paste(rel, ": sous-groupes par année"))
  }
  if (length(e)) paste(e, collapse = " | ") else TRUE
})
verifier("CA6 (#210) : plage de validation sans cellule exposée (âges 100 à 110) sous par_annee, par sexe : étape produite, tous les sous-groupes en état aucune_cellule_retenue, cellules_retenues 0", {
  x <- construire_table(JEU_P, ROLES, plan_v(par_annee = TRUE, val = modifyList(VAL_P, list(plage_ages = c(100, 110), tranches_age = 100))),
                        tables_reference = list(tv = T_HF))
  sg <- x$etapes$validation$resultat$sous_groupes
  if (identical(unique(sg$etat), "aucune_cellule_retenue") && all(sg$cellules_retenues == 0L) &&
      identical(x$etapes$validation$diagnostics$cellules_retenues, 0L) && is.integer(sg$annee)) TRUE else
    paste(unique(sg$etat), collapse = ", ")
})
verifier("CA7 (#210) : sous_groupes_validation() sans cellule, par_annee = TRUE, segmentation par sexe (avant : erreur « replacement has 1 row, data has 0 ») : pas d'erreur, 0 ligne pour segment_tranche, segment et annee, annee integer ; 3 lignes de tranche (annee NA), pour les relations independante et ajustee_hors_outil", {
  vide <- data.frame(sexe = character(0), stringsAsFactors = FALSE)
  e <- character(0)
  for (rel in c("independante", "ajustee_hors_outil")) {
    r <- tryCatch(tablexp:::sous_groupes_validation(data.frame(annee = integer(0)), integer(0), vide, integer(0), c(20, 50, 70),
                                                    c(20, 90), integer(0), numeric(0), logical(0), TRUE, 0.95, rel),
                  error = function(c) c)
    if (inherits(r, "error")) { e <- c(e, paste(rel, ":", conditionMessage(r))); next }
    n <- table(factor(r$regroupement, c("segment_tranche", "tranche", "segment", "annee")))
    if (!identical(as.integer(n), c(0L, 3L, 0L, 0L)) || !is.integer(r$annee) || !all(is.na(r$annee)) ||
        !is.integer(r$cellules_retenues) || !is.integer(r$observes) || !all(r$etat == "aucune_cellule_retenue"))
      e <- c(e, paste(rel, ":", paste(n, collapse = " ")))
  }
  if (length(e)) paste(e, collapse = " | ") else TRUE
})
verifier("CA7 (#210) : calculer_validation() en appel direct sur une exposition à 0 ligne, segmentation par sexe, par_annee = TRUE : produite, aucune erreur ; annee de sous_groupes integer", {
  expo <- data.frame(sexe = character(0), age = integer(0), annee = integer(0), exposition_jours = numeric(0),
                     exposition_centrale = numeric(0), evenements = integer(0), sorties_concurrentes = integer(0))
  tb <- table_reference(data.frame(age = 40:70, sexe = "H", qx = 0.01), "t", "importee", "test")
  r <- tryCatch(tablexp:::calculer_validation(expo, "sexe", TRUE, "dernier_anniversaire", tb, "t", "independante", c(50, 57), 50,
                                              0.95, 19, 5L, NULL, etat_de = "tete"), error = function(c) c)
  if (inherits(r, "error")) conditionMessage(r) else
    if (is.integer(r$resultat$sous_groupes$annee) && !any(r$resultat$sous_groupes$regroupement %in% c("segment", "annee"))) TRUE else
      "types ou regroupements"
})
# --- #217 : annees_groupe(), longueur des années d'un regroupement de sous-groupes ---
# Valeur calculée à la main (mesures du corps de #217, R 4.3.3) : rep_len(c(2015L, 2016L), 3L) donne
# 2015 2016 2015, rep_len(integer(0), 2L) donne NA NA, rep_len(2015:2017, 2L) donne 2015 2016.
# Message testé par ses fragments ASCII : sous la locale C, stop() traduit les caractères non ASCII d'un message en « <U+00E9> » (mesuré).
MSG_ANNEES <- c("annees_groupe() : longueur des ann", "es diff", "rente du nombre de groupes (erreur de programmation).")
message_annees <- function(m) startsWith(m, MSG_ANNEES[1L]) && endsWith(m, MSG_ANNEES[3L]) && grepl(MSG_ANNEES[2L], m, fixed = TRUE)
# TRUE ou le texte des écarts de la fonction f aux trois longueurs différentes de n_g : erreur de programmation préfixée.
controle_longueurs_differentes <- function(f) {
  e <- character(0)
  for (cas in list(list(c(2015L, 2016L), 3L), list(integer(0), 2L), list(2015:2017, 2L))) {
    r <- tryCatch(f(cas[[1L]], cas[[2L]]), error = function(c) c)
    if (!inherits(r, "error")) e <- c(e, sprintf("aucune erreur pour %d années et n_g = %d", length(cas[[1L]]), cas[[2L]]))
    else if (!message_annees(conditionMessage(r)) || !is.null(conditionCall(r)))
      e <- c(e, sprintf("message ou appel inattendu : %s", conditionMessage(r)))
  }
  if (length(e)) paste(e, collapse = " | ") else TRUE
}
verifier("#217 : annees_groupe(), n_g = 0 -> integer(0) (quelle que soit la longueur des années) ; longueur égale -> as.integer() (type integer, ordre conservé, NA admis)", {
  f <- tablexp:::annees_groupe
  if (identical(f(integer(0), 0L), integer(0)) && identical(f(NA_integer_, 0L), integer(0)) && identical(f(2015:2017, 0L), integer(0)) &&
      identical(f(c(2015, 2016), 2L), c(2015L, 2016L)) && identical(f(c(NA_integer_, NA_integer_, NA_integer_), 3L), rep(NA_integer_, 3L)) &&
      identical(f(2015L, 1L), 2015L)) TRUE else "valeur ou type inattendu"
})
verifier("#217 : annees_groupe(), longueur différente de n_g (c(2015L, 2016L) avec 3 ; integer(0) avec 2 ; 2015:2017 avec 2) -> erreur de programmation préfixée, sans appel", {
  controle_longueurs_differentes(tablexp:::annees_groupe)
})
verifier("#217 : annees_groupe() sous sous_groupes_validation() par année, par sexe : annee integer, NA pour les regroupements autres que annee, 2015:2024 pour annee, aucune erreur (les quatre appels de groupe() passent une longueur n_g)", {
  x <- construire_table(JEU_P, ROLES, plan_v(par_annee = TRUE), tables_reference = list(tv = T_HF))
  sg <- x$etapes$validation$resultat$sous_groupes
  a <- sg[sg$regroupement == "annee", ]
  if (is.integer(sg$annee) && all(is.na(sg$annee[sg$regroupement != "annee"])) && nrow(a) > 0L && !anyNA(a$annee) &&
      identical(a$annee, 2015:2024) && all(c("segment_tranche", "tranche", "segment", "annee") %in% sg$regroupement)) TRUE else
    paste(unique(sg$regroupement), collapse = ", ")
})
verifier("#217, mutation : annees_groupe() remplacée dans l'espace de noms par la version rep_len() -> le contrôle des longueurs différentes échoue (aucune erreur levée), le contrôle de la version du package passe ; liaison restaurée et verrouillée", {
  ns <- asNamespace("tablexp")
  ancienne <- get("annees_groupe", envir = ns)
  mutee <- function(an_g, n_g) rep_len(as.integer(an_g), n_g)
  unlockBinding("annees_groupe", ns)
  assign("annees_groupe", mutee, envir = ns)
  r_mutee <- tryCatch(controle_longueurs_differentes(get("annees_groupe", envir = ns)), finally = {
    assign("annees_groupe", ancienne, envir = ns); lockBinding("annees_groupe", ns)
  })
  r_vraie <- controle_longueurs_differentes(tablexp:::annees_groupe)
  if (!isTRUE(r_mutee) && isTRUE(r_vraie) && grepl("aucune erreur pour 2 années et n_g = 3", r_mutee, fixed = TRUE) &&
      grepl("aucune erreur pour 0 années et n_g = 2", r_mutee, fixed = TRUE) &&
      grepl("aucune erreur pour 3 années et n_g = 2", r_mutee, fixed = TRUE) &&
      identical(get("annees_groupe", envir = ns), ancienne) && bindingIsLocked("annees_groupe", ns)) TRUE else
    paste("mutée :", paste(r_mutee, collapse = ""), "| vraie :", paste(r_vraie, collapse = ""))
})

# --- X2 et G2 de Monte-Carlo sur des cellules regroupées (#667) ----------------------
# Spécification du 01/01/2027 (docs/recherche/), § 4 et 10. Natures : valeur calculée à
# la main (groupes, statistiques) ; propriétés sur des tirages ; recalcul indépendant sur
# le même flux de réplications ; valeurs relevées sur la version d'avant #667 (dcc366d)
# pour les lignes inchangées. Relation positionnee : test_validation_positionnee.R.

regr <- function(A, sequence = rep(1L, length(A)), seuil = 10) tablexp:::regrouper_cellules(A, sequence, seuil)
verifier("regrouper_cellules() (valeurs calculées à la main) : âge le plus élevé d'abord, reste joint au dernier groupe fermé ; égalité au seuil ; total égal au seuil ; séquence sous le seuil jointe au dernier groupe formé ; séquences sous le seuil réunies entières ; tout sous le seuil -> un groupe ; une cellule ; aucune ; reste gardé dans sa séquence ; seuil atteint à 1e-10 près", {
  cas <- list(
    reste = list(c(6, 4, 8, 9, 3, 5, 7), rep(1L, 7L), c(3L, 3L, 3L, 2L, 2L, 1L, 1L)),
    egalite = list(c(10, 4, 6), rep(1L, 3L), c(2L, 1L, 1L)),
    j1 = list(c(0.5, 2, 4, 3.5), rep(1L, 4L), rep(1L, 4L)),
    seconde_sous = list(c(6, 6, 12, 2, 3), c(1L, 1L, 1L, 2L, 2L), c(2L, 2L, 1L, 2L, 2L)),
    trois_sous = list(c(3, 4, 2, 3, 1, 1, 15), c(1L, 1L, 2L, 2L, 3L, 3L, 4L), c(rep(2L, 6L), 1L)),
    # Séquences 1 et 2 réunies (12), puis 3 et 4 (11) : deux groupes après celui de 5.
    deux_reunions = list(c(3, 4, 5, 6, 5, 20), c(1L, 1L, 2L, 3L, 4L, 5L), c(2L, 2L, 2L, 3L, 3L, 1L)),
    # Séquences sous le seuil après une séquence déjà groupée : réunies entre elles.
    apres_un_groupe = list(c(20, 3, 4, 5), c(1L, 2L, 2L, 3L), c(1L, 2L, 2L, 2L)),
    # Égalité au seuil sur des séquences réunies : 4 + 6 = 10 ferme, puis 3 + 8.
    egalite_reunion = list(c(4, 6, 3, 8, 20), 1:5, c(2L, 2L, 3L, 3L, 1L)),
    # Le reste d'une séquence reste dans sa séquence.
    reste_propre = list(c(4, 12, 15, 11), c(1L, 1L, 2L, 2L), c(1L, 1L, 3L, 2L)),
    # Seuil atteint à l'arrondi près, tolérance relative de 1e-10 : dans une séquence
    # (le cumul de cent fois 0,1 est inférieur à 10 en double) et sur des séquences réunies.
    arrondi_sequence = list(c(rep(0.1, 100L), 12), rep(1:2, c(100L, 1L)), rep(1:2, c(100L, 1L))),
    arrondi_reunion = list(c(8.2, 0.1, 1.7, 12), 1:4, c(2L, 2L, 2L, 1L)),
    dans_tolerance = list(c(10 * (1 - 1e-12), 12), 1:2, 1:2),
    hors_tolerance = list(c(10 * (1 - 1e-8), 12), 1:2, c(1L, 1L)),
    tout_sous = list(c(1, 1, 2, 2), c(1L, 1L, 2L, 2L), rep(1L, 4L)),
    une = list(0.3, 1L, 1L), aucune = list(numeric(0), integer(0), integer(0)))
  ko <- names(cas)[!vapply(cas, function(k) identical(regr(k[[1L]], k[[2L]]), k[[3L]]), NA)]
  if (length(ko)) paste("écart :", paste(ko, collapse = ", ")) else TRUE
})
verifier("regrouper_cellules() (propriétés, 300 tirages, attendus multiples de 1/64 : sommes exactes) : numéros 1 à G tous employés ; tout groupe au seuil au moins, sauf un groupe unique ; dans une séquence au seuil ou plus, groupes d'âges voisins numérotés du plus élevé au plus bas ; séquence sous le seuil jamais coupée ; aucun groupe ne mêle deux séquences au seuil ; ni l'étiquette des séquences ni l'échelle commune de A et du seuil ne changent rien", {
  ok <- tablexp:::sous_graine(22895001L, vapply(seq_len(300L), function(i) {
    sq <- sort(sample.int(5L, sample.int(30L, 1L), replace = TRUE))
    A <- ceiling(64 * stats::rexp(length(sq), sample(c(0.05, 0.3, 1, 5), 1L))) / 64
    g <- regr(A, sq); G <- max(g)
    total <- tapply(A, sq, sum)
    somme <- tapply(A, g, sum)
    par_sequence <- split(g, sq)
    au_seuil <- g[total[as.character(sq)] >= 10]
    sequences_du_groupe <- tapply(sq[total[as.character(sq)] >= 10], au_seuil, function(x) length(unique(x)))
    all(sequences_du_groupe == 1L) &&
      identical(sort(unique(g)), seq_len(G)) && is.integer(g) && (G == 1L || all(somme >= 10)) &&
      (sum(A) >= 10 || G == 1L) &&
      all(vapply(names(par_sequence), function(n) {
        k <- par_sequence[[n]]
        if (total[[n]] >= 10) all(diff(k) %in% c(0L, -1L)) else length(unique(k)) == 1L
      }, NA)) &&
      identical(regr(A, letters[sq]), g) && identical(regr(4 * A, sq, 40), g)
  }, NA))
  if (all(ok)) TRUE else paste("tirages en écart :", paste(which(!ok), collapse = ", "))
})
verifier("statistiques_test() : A = (6 ; 4 ; 8 ; 9 ; 3 ; 5 ; 7), D = (8 ; 3 ; 9 ; 5 ; 4 ; 6 ; 8) : X2 regroupé 4/18 + 9/12 + 4/12 = 1,30555555555556, G2 regroupé 1,35236235734423 ; D = 0 dans un groupe ; cinq statistiques inchangées avec ou sans groupes ; J1 : X2 = 0,4, G2 = 0,37571736305491, un groupe", {
  A <- c(6, 4, 8, 9, 3, 5, 7); Dm <- cbind(c(8, 3, 9, 5, 4, 6, 8), c(8, 3, 9, 0, 0, 6, 8))
  f <- function(...) tablexp:::statistiques_test(Dm, A, rep(100, 7L), A / 100, rep(1L, 7L), ...)
  t <- f(regr(A)); sans <- f()
  tous(x2 = proche(t$khi2_regroupe, c(4 / 18 + 9 / 12 + 4 / 12, 4 / 18 + 12 + 4 / 12), 1e-14, 0),
       g2 = proche(t$deviance_regroupee, c(1.35236235734423, 1.35236235734423 - 2 * (9 * log(9 / 12) + 3) + 24), 1e-13, 0),
       autres = if (identical(t[names(sans)], sans) && identical(names(sans), c("khi2", "deviance", "signes", "runs", "wilcoxon"))) TRUE
                else "statistiques par cellule",
       j1 = proche(valeur(s1, paste0(c("khi2_pearson/", "khi2_pearson/", "deviance/", "khi2_pearson/"),
                                     c("groupes", "statistique_regroupee", "statistique_regroupee", "esperance_regroupee_h0"))),
                   c(1, 0.4, 0.37571736305491, 1), 1e-13, 0))
})
verifier("independante : p et erreurs de X2 et de G2 refaites sur le même flux de Poisson, statistique regroupée pour l'observé et pour les réplications ; espérance G ; toutes les autres lignes égales à celles d'avant #667 (valeurs relevées à dcc366d)", {
  A <- c(6, 4, 8, 9, 3, 5, 7); d <- c(8L, 3L, 9L, 5L, 4L, 6L, 8L); B <- 199
  s <- sv(d, rep(100, 7L), -expm1(-A / 100), A / 100, A, rep("retenue", 7L), rep(1L, 7L), seq_along(d), 0.95, "independante", B,
          7L)$statistiques
  m <- tablexp:::sous_graine(7L, matrix(stats::rpois(7L * B, A), nrow = 7L))
  reunir <- function(x) c(x[6L] + x[7L], x[4L] + x[5L], x[1L] + x[2L] + x[3L])
  a <- c(12, 12, 18)
  x2 <- function(x) sum((reunir(x) - a)^2 / a)
  g2 <- function(x) { y <- reunir(x); 2 * sum(ifelse(y > 0, y * log(y / a), 0) - (y - a)) }
  p <- c((1 + sum(apply(m, 2L, x2) >= x2(d) - 1e-12)) / (B + 1), (1 + sum(apply(m, 2L, g2) >= g2(d) - 1e-12)) / (B + 1))
  tous(p = proche(valeur(s, c("khi2_pearson/p_monte_carlo", "deviance/p_monte_carlo")), p, 1e-15, 0),
       relevees = proche(p, c(0.73, 0.715), 1e-15, 0),
       erreurs = proche(valeur(s, c("khi2_pearson/erreur_monte_carlo", "deviance/erreur_monte_carlo")), sqrt(B * p * (1 - p)) / (B + 1),
                        1e-14, 0),
       esperance = proche(valeur(s, c("khi2_pearson/groupes", "khi2_pearson/esperance_regroupee_h0")), c(3, 3), 0, 0),
       avant = proche(valeur(s, c("khi2_pearson/statistique", "khi2_pearson/variance_h0", "khi2_pearson/p_asymptotique",
                                  "deviance/statistique", "deviance/p_asymptotique", "signes/p_monte_carlo", "runs/p_monte_carlo",
                                  "wilcoxon/p_monte_carlo")),
                      c(3.4956349206349207, 15.328968253968254, 0.83568761067006669, 3.7448662604455834, 0.80865007890935525, 0.24,
                        0.94, 0.64), 1e-13, 0))
})
verifier("regroupement : ajouter des cellules non retenues (sans exposition, taux de table nul), entre les autres et en tête, ne change aucune statistique", {
  A <- c(6, 4, 8, 9, 3, 5, 7); d <- c(8L, 3L, 9L, 5L, 4L, 6L, 8L)
  f <- function(k, A, d, E, etat) sv(d, E, -expm1(-A / 100), A / 100, A, etat, rep(1L, length(k)), k, 0.95, "independante", 99, 7L)$statistiques
  a <- f(1:7, A, d, rep(100, 7L), rep("retenue", 7L))
  b <- f(0:9, c(0, A[1:3], 0, A[4:7], 0), c(0L, d[1:3], 0L, d[4:7], 0L), c(0, rep(100, 3L), 50, rep(100, 4L), 0),
         c("sans_exposition", rep("retenue", 3L), "taux_table_nul", rep("retenue", 4L), "sans_exposition"))
  identical(a, b)
})
