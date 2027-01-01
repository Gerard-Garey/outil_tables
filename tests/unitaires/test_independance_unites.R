# -----------------------------------------------------------------------------
#  tests/unitaires/test_independance_unites.R : mention d'indépendance des
#  unités d'observation dans la colonne statut des lignes de loi (issue
#  #159, critère C3 ; spécification d'actuary-approfondi, #159, commentaire
#  7012174895 ; décisions du mainteneur du 19/11/2026 : D2 (a), P1-a (A),
#  P1-b ligne 11 incluse)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - littéral de la spécification : lignes qui portent la mention (une fois)
#    et lignes qui ne la portent pas, table par table ; textes des mentions ;
#  - identité exacte : décomptes sous LC_ALL=C (sous-processus) égaux aux
#    décomptes de la session.
#  - valeur calculée à la main : témoins d'altération sur des copies des
#    tables (marqueur ajouté, retiré ou doublé : écart signalé).
#  Marqueur : « unités d'observation indépendantes » ou « indépendance des
#  unités d'observation » (ancienne forme de la ligne 12 de STATUTS_BRUT,
#  Kaplan-Meier, remplacée par la mention brut_intervalle : avis d'actuary
#  sur #359, Q1 ; gardée au décompte, pour qu'une réintroduction à côté de la
#  mention compte comme un doublon), compté par ligne sur
#  les octets (useBytes), donc sans dépendre de la locale ni du marquage
#  (STATUTS_BRUT n'est pas marqué UTF-8, #259).
#  Cause selon le porteur de l'état de départ (#403 ; spécification
#  d'actuary-approfondi, commentaire 7405982842 ; avis de forme F403, M696) :
#  neuf constantes devenues jeux par etat_de (suffixe _PAR_ETAT_DE), lues
#  par selon_etat_de() ; chaque contrôle par table porte sur les deux jeux,
#  « tete » (textes antérieurs à #403, inchangés) et « contrat » (contrats
#  d'une même tête supposés indépendants) ; littéraux de la spécification.
# -----------------------------------------------------------------------------

MARQUEURS_159 <- c("unités d'observation indépendantes", "indépendance des unités d'observation")
# Nombre d'occurrences du marqueur (l'une ou l'autre forme) dans chaque chaîne.
compter_159 <- function(x)
  as.integer(Reduce(`+`, lapply(MARQUEURS_159, function(m)
    vapply(gregexpr(m, x, fixed = TRUE, useBytes = TRUE), function(g) sum(g > 0L), 0L))))
cle_159 <- function(d) paste(d[[1L]], d[[2L]], sep = "/")
# Écart entre les décomptes de `d` et l'attendu : 1 sur les clés `avec`, 0
# ailleurs ; TRUE ou le texte de l'écart. Clés `k` : cle_159(d) par défaut,
# d$grandeur pour STATUTS_LISSAGE_POISSON (colonnes grandeur et statut seules,
# #329 ; cle_159() y donnerait grandeur/statut).
ecart_159 <- function(d, avec, k = cle_159(d)) {
  n <- compter_159(d$statut)
  inconnues <- setdiff(avec, k)
  if (length(inconnues)) return(paste("clés absentes :", paste(inconnues, collapse = ", ")))
  att <- as.integer(k %in% avec)
  if (identical(n, att)) TRUE
  else paste(sprintf("%s : %d au lieu de %d", k[n != att], n[n != att], att[n != att]), collapse = " ; ")
}

# Nature de la conséquence de chaque ligne marquée (#330, F330 ;
# spécification d'actuary-approfondi, #330, commentaire 7102990712, § 1 et
# § 2) : préfixe commun M_PREFIXE_330 (marqueur et cause) suivi de la
# conséquence de la nature ; khi2_pearson/variance_h0 est `variance` sous
# STATUTS_VALIDATION, `valeur_h0` sous STATUTS_VALIDATION_POSITIONNEE
# (conditionnement par O_s). Textes en échappements \u (UTF-8 en toute locale).
M_PREFIXE_330 <- paste("unit\u00e9s d'observation ind\u00e9pendantes ; sous l'unit\u00e9 contrat, les d\u00e9c\u00e8s",
                       "sont sur-dispers\u00e9s et ")
# Natures tests et intervalle qualifiées par #359 (F359, Q-A (a) ;
# spécification d'actuary-approfondi, #359, commentaire 7137095929) ;
# ecart_minimal (theta_80 de l'homogénéité) ajoutée par #359 ; credibilite
# (bornes de crédibilité bayésiennes de wh_poisson) ajoutée par #359 (décision
# du mainteneur D-b (a) du 25/11/2026 ; spécification d'actuary-approfondi) ;
# contraste_segments (segments/z de l'homogénéité, sans objet) ajoutée par
# #359 (décision du mainteneur du 25/11/2026, avis d'actuary à l'étape (9)) ;
# tests_segments (p-valeurs et hypothèse nulle de l'homogénéité) ajoutée,
# ecart_minimal réécrite sur place et contraste_segments harmonisée par #374
# (voie (A), M604, D6 (a) et D7 (a) ; avis D4 d'actuary-approfondi,
# commentaire 7164404732 de #374) ; contraste_segments réécrite sur le modèle
# de tests_segments (#374, Q2, décision du mainteneur du 29/11/2026) ; sous
# des segments différents, ecart_minimal, contraste_segments et
# tests_segments nomment les deux sens d'erreur (#462, textes visés par le
# mainteneur le 06/12/2026, option (a), M748).
CONSEQUENCES_330 <- c(
  tests = paste("les tests sont anti-conservateurs \u00e0 attendus grands (r\u00e9sultat asymptotique), l'erreur de",
                "niveau \u00e9tant de sens non \u00e9tabli en g\u00e9n\u00e9ral \u00e0 petits attendus"),
  intervalle = paste("l'intervalle est trop \u00e9troit \u00e0 attendus grands (r\u00e9sultat asymptotique), l'\u00e9cart de",
                     "couverture \u00e9tant de sens non \u00e9tabli en g\u00e9n\u00e9ral \u00e0 petits attendus"),
  credibilite = paste("l'intervalle, \u00e0 ajustement donn\u00e9, est plus \u00e9troit que sous un mod\u00e8le de",
                      "quasi-Poisson (demi-largeur sur l'\u00e9chelle de theta divis\u00e9e par la racine du facteur de",
                      "sur-dispersion), sans cons\u00e9quence \u00e9tablie sur la couverture"),
  variance_x2 = "Var(X2) est sous-estim\u00e9e",
  variance_a = "Var(A^) est sous-estim\u00e9e",
  valeur_h0 = "la valeur sous H0 (i) diff\u00e8re de celle de la loi r\u00e9elle, dans un sens non \u00e9tabli en g\u00e9n\u00e9ral",
  niveau = "le niveau n'est plus garanti",
  ecart_minimal = paste("theta_80 est trop proche de 1 (\u00e9cart minimal d\u00e9tectable sous-estim\u00e9) si les",
                        "contrats d'une m\u00eame t\u00eate sont dans un m\u00eame segment, l'erreur \u00e9tant de sens non",
                        "\u00e9tabli en g\u00e9n\u00e9ral (theta_80 trop \u00e9loign\u00e9 de 1 dans certains cas, trop",
                        "proche de 1 dans d'autres) si des contrats d'une m\u00eame t\u00eate sont dans des segments",
                        "diff\u00e9rents"),
  contraste_segments = paste("V_ss sous-estime la variance de O_s - A_s \u00e0 attendus grands si les contrats d'une",
                             "m\u00eame t\u00eate sont dans un m\u00eame segment (r\u00e9sultat asymptotique), l'erreur de",
                             "V_ss \u00e9tant de sens non \u00e9tabli en g\u00e9n\u00e9ral \u00e0 petits attendus, ou si des",
                             "contrats d'une m\u00eame t\u00eate sont dans des segments diff\u00e9rents (V_ss la",
                             "surestimant alors dans certains cas, la sous-estimant dans d'autres)"),
  tests_segments = paste("les tests sont anti-conservateurs \u00e0 attendus grands si les contrats d'une m\u00eame",
                         "t\u00eate sont dans un m\u00eame segment (r\u00e9sultat asymptotique), l'erreur de niveau",
                         "\u00e9tant de sens non \u00e9tabli en g\u00e9n\u00e9ral \u00e0 petits attendus, ou si des",
                         "contrats d'une m\u00eame t\u00eate sont dans des segments diff\u00e9rents (tests alors",
                         "conservateurs dans certains cas, anti-conservateurs dans d'autres)"))
# Cause sous etat_de = "contrat" (#403, spécification, § 2) : préfixe commun,
# contrats d'une même tête supposés indépendants, puis dépendance positive
# (sept natures) ou de signe quelconque (valeur_h0, niveau).
M_CONTRAT_403 <- c(
  positive = paste0("unit\u00e9s d'observation ind\u00e9pendantes ; sous l'unit\u00e9 contrat, les contrats d'une m\u00eame ",
                    "t\u00eate sont suppos\u00e9s ind\u00e9pendants (relev\u00e9 tetes_multi_contrats de l'\u00e9tape donnees) ; ",
                    "s'ils sont positivement d\u00e9pendants, les \u00e9v\u00e9nements de la transition sont ",
                    "sur-dispers\u00e9s et "),
  signe = paste0("unit\u00e9s d'observation ind\u00e9pendantes ; sous l'unit\u00e9 contrat, les contrats d'une m\u00eame ",
                 "t\u00eate sont suppos\u00e9s ind\u00e9pendants (relev\u00e9 tetes_multi_contrats de l'\u00e9tape donnees) ; ",
                 "s'ils sont d\u00e9pendants, quel que soit le signe de la d\u00e9pendance, "))
SIGNE_403 <- c("valeur_h0", "niveau")
ETATS_403 <- c("tete", "contrat")
# Cause du décès et marqueur de la cause du contrat (#403, critère (i) et
# T2 : aucune des deux dans le jeu de l'autre valeur).
CAUSE_DECES_403 <- "les d\u00e9c\u00e8s sont sur-dispers\u00e9s"
CAUSE_CONTRAT_403 <- "(relev\u00e9 tetes_multi_contrats de l'\u00e9tape donnees) ; s'ils sont"
mention_330 <- function(n, etat_de = "tete")
  if (identical(etat_de, "tete")) paste0(M_PREFIXE_330, CONSEQUENCES_330[[n]]) else
    paste0(M_CONTRAT_403[[if (n %in% SIGNE_403) "signe" else "positive"]], CONSEQUENCES_330[[n]])
# Table de statuts `n` de l'espace de noms sous `etat_de` : jeu (suffixe
# _PAR_ETAT_DE) lu par le sélecteur du package, ou table simple.
table_403 <- function(n, etat_de) {
  ns <- asNamespace("tablexp")
  j <- paste0(n, "_PAR_ETAT_DE")
  if (exists(j, envir = ns, inherits = FALSE)) tablexp:::selon_etat_de(get(j, envir = ns), etat_de) else get(n, envir = ns)
}
# Natures brut_* (STATUTS_BRUT, #359) : préfixe des contrats d'une même tête,
# conséquence, puis renvoi au relevé tetes_multi_contrats.
M_BRUT_359 <- c(
  brut_intervalle = paste("unit\u00e9s d'observation ind\u00e9pendantes ; sous l'unit\u00e9 contrat, les contrats d'une m\u00eame",
                          "t\u00eate sont suppos\u00e9s ind\u00e9pendants (une d\u00e9pendance positive rend l'intervalle trop",
                          "\u00e9troit \u00e0 grand nombre attendu d'\u00e9v\u00e9nements (r\u00e9sultat asymptotique), l'\u00e9cart de",
                          "couverture \u00e9tant de sens non \u00e9tabli en g\u00e9n\u00e9ral \u00e0 petit nombre attendu ; relev\u00e9",
                          "tetes_multi_contrats de l'\u00e9tape donnees)"),
  brut_variance = paste("unit\u00e9s d'observation ind\u00e9pendantes ; sous l'unit\u00e9 contrat, les contrats d'une m\u00eame",
                        "t\u00eate sont suppos\u00e9s ind\u00e9pendants (une d\u00e9pendance positive rend la variance trop",
                        "faible ; relev\u00e9 tetes_multi_contrats de l'\u00e9tape donnees)"))
ESPERANCES_330 <- c("residus/esperance_au_dela_2", "residus/esperance_au_dela_3", "signes/esperance_positifs_h0",
                    "fluctuation/esperance_hors_intervalle_exact",
                    "fluctuation/esperance_hors_intervalle_asymptotique")
NIVEAU_330 <- c("signes/p_monte_carlo", "runs/p_monte_carlo", "wilcoxon/p_monte_carlo")
# STATUTS_VALIDATION : 10 + 3 + 1 + 6 + 3 = 23 lignes de loi (#667 : espérance de X2
# regroupé, nature valeur_h0).
NATURES_V_330 <- list(
  tests = c("khi2_pearson/p_asymptotique", "khi2_pearson/p_monte_carlo", "deviance/p_asymptotique",
            "deviance/p_monte_carlo", "smr/p_inferieure", "smr/p_superieure", "smr/p_centrale",
            "smr/z_racine_cubique", "smr/p_racine_cubique", "sous_groupes/p_valeurs"),
  intervalle = c("smr/borne_inf_exacte", "smr/borne_sup_exacte", "sous_groupes/bornes_exactes"),
  variance_x2 = "khi2_pearson/variance_h0",
  valeur_h0 = c(ESPERANCES_330, "khi2_pearson/esperance_regroupee_h0"),
  niveau = NIVEAU_330)
# STATUTS_VALIDATION_POSITIONNEE : 6 + 1 + 7 + 3 = 17 lignes de loi.
NATURES_P_330 <- list(
  tests = c("khi2_pearson/p_asymptotique", "khi2_pearson/p_monte_carlo", "deviance/p_asymptotique",
            "deviance/p_monte_carlo", "sous_groupes/p_valeurs", "sous_groupes/p_valeurs_asymptotiques"),
  intervalle = "sous_groupes/bornes_exactes",
  valeur_h0 = c(ESPERANCES_330, "khi2_pearson/variance_h0", "khi2_pearson/esperance_regroupee_h0"),
  niveau = NIVEAU_330)
# STATUTS_IMPORTANCE : 3 + 1 = 4 lignes de loi.
NATURES_I_330 <- list(
  intervalle = c("smr_comparateur_1/bornes_exactes", "smr_comparateur_1/bornes_asymptotiques",
                 "smr_comparateur_2/bornes"),
  variance_a = "smr_comparateur_1/rapport_variance")
LOI_V_330 <- unlist(NATURES_V_330, use.names = FALSE)
# Lignes de `d` (clés `cle_159`) dont le statut ne contient pas la mention de
# leur nature selon `natures` ; character(0) si toutes la portent.
sans_mention_330 <- function(d, natures, etat_de = "tete") {
  k <- cle_159(d); st <- enc2utf8(d$statut)
  unlist(lapply(names(natures), function(n) {
    i <- match(natures[[n]], k)
    natures[[n]][is.na(i) | !grepl(mention_330(n, etat_de), st[i], fixed = TRUE)]
  }))
}
M_TESTS_159 <- mention_330("tests")

# Écart de la table `d` (forme de STATUTS_BRUT) à l'attendu par position :
# 1 sur les lignes 2, 3, 5, 6, 8, 9, 11 et 12, et sur les intervalles pondérés
# (15, 16, 18 et 19 ; #627), 0 ailleurs ; TRUE ou le texte.
ecart_brut_159 <- function(d) {
  n <- compter_159(d$statut)
  att <- as.integer(seq_len(nrow(d)) %in% c(2L, 3L, 5L, 6L, 8L, 9L, 11L, 12L, 15L, 16L, 18L, 19L))
  if (identical(n, att)) TRUE else paste("décomptes :", paste(n, collapse = " "))
}
verifier("#159 C3 STATUTS_BRUT (littéral de la spécification) : marqueur une fois sur les lignes 2, 3, 5, 6, 8, 9, 11, 12, 15, 16, 18 et 19, jamais ailleurs (estimations ponctuelles 1, 4, 7, 10, 14 et 17 ; ligne 13 ; grandeurs descriptives 20 et 21)",
         if (nrow(tablexp:::STATUTS_BRUT) != 21L) "STATUTS_BRUT : 21 lignes attendues" else ecart_brut_159(tablexp:::STATUTS_BRUT))
verifier("#159 #359 C3 STATUTS_BRUT (littéral de la spécification) : mention en fin de statut (intervalles 2, 3, 5, 6, 8, 9 et 12 (Kaplan-Meier, avis d'actuary sur #359, Q1), nature brut_intervalle ; variance 11, nature brut_variance) ; loi_supposee sans marqueur ; ancienne forme de la ligne 12 absente", {
  s <- tablexp:::STATUTS_BRUT
  m_int <- paste(";", M_BRUT_359[["brut_intervalle"]])
  m_var <- paste(";", M_BRUT_359[["brut_variance"]])
  fin <- function(x, m) endsWith(enc2utf8(x), m)
  tous <- c(int = all(fin(s$statut[c(2L, 3L, 5L, 6L, 8L, 9L)], m_int)), var = fin(s$statut[11L], m_var),
            loi = all(compter_159(s$loi_supposee) == 0L),
            km = fin(s$statut[12L], paste("asymptotique (ensemble à risque -> infini sur toute la cellule) ; non",
                                          "défini à q = 0 et q = 1", m_int)) &&
                 !any(grepl(MARQUEURS_159[2L], enc2utf8(s$statut), fixed = TRUE)))
  if (all(tous)) TRUE else paste("échec :", paste(names(tous)[!tous], collapse = ", "))
})
for (e in ETATS_403) local({
  e <- e
  verifier(sprintf("#330 #359 #374 #403 C2 T1 mention_independance() (litt\u00e9ral de la sp\u00e9cification) : pr\u00e9fixe commun suivi de la cause et de la cons\u00e9quence exacte de chacune des onze natures (tests, intervalle, credibilite, variance, valeur_h0, niveau, ecart_minimal, brut_intervalle, brut_variance, contraste_segments, tests_segments), objet de la variance repris ; etat_de = \"%s\" (natures brut_* sans etat_de, textes inchang\u00e9s)", e), {
    f <- function(n, objet = NULL) tablexp:::mention_independance(n, objet, etat_de = e)
    obt <- enc2utf8(c(f("tests"), f("intervalle"), f("credibilite"), f("variance", "Var(X2)"), f("variance", "Var(A^)"),
                      f("valeur_h0"), f("niveau"), f("ecart_minimal"), tablexp:::mention_independance("brut_intervalle"),
                      tablexp:::mention_independance("brut_variance"), f("contraste_segments"), f("tests_segments")))
    att <- c(vapply(c("tests", "intervalle", "credibilite", "variance_x2", "variance_a", "valeur_h0", "niveau",
                      "ecart_minimal"),
                    mention_330, "", etat_de = e), M_BRUT_359, mention_330("contraste_segments", e),
             mention_330("tests_segments", e))
    if (identical(obt, unname(att))) TRUE else paste("obtenu :", paste(obt, collapse = " | "))
  })
})
# #462 (critère 2 de la spécification d'actuary-approfondi ; textes visés par
# le mainteneur le 06/12/2026, option (a), M748) : textes d'avant #462 des
# trois natures (littéraux de #374, M604, D6 (a), et Q2 du 29/11/2026) et
# insertion de chacune dans sa parenthèse.
AVANT_462 <- c(
  ecart_minimal = paste("theta_80 est trop proche de 1 (écart minimal détectable sous-estimé) si les",
                        "contrats d'une même tête sont dans un même segment, l'erreur étant de sens non",
                        "établi en général (theta_80 trop éloigné de 1 dans certains cas) si des",
                        "contrats d'une même tête sont dans des segments différents"),
  contraste_segments = paste("V_ss sous-estime la variance de O_s - A_s à attendus grands si les contrats d'une",
                             "même tête sont dans un même segment (résultat asymptotique), l'erreur de",
                             "V_ss étant de sens non établi en général à petits attendus, ou si des",
                             "contrats d'une même tête sont dans des segments différents (V_ss la",
                             "surestimant alors dans certains cas)"),
  tests_segments = paste("les tests sont anti-conservateurs à attendus grands si les contrats d'une même",
                         "tête sont dans un même segment (résultat asymptotique), l'erreur de niveau",
                         "étant de sens non établi en général à petits attendus, ou si des",
                         "contrats d'une même tête sont dans des segments différents (tests alors",
                         "conservateurs dans certains cas)"))
INSERTION_462 <- c(ecart_minimal = ", trop proche de 1 dans d'autres",
                   contraste_segments = ", la sous-estimant dans d'autres",
                   tests_segments = ", anti-conservateurs dans d'autres")
for (e in ETATS_403) local({
  e <- e
  verifier(sprintf("#462 C2 mention_independance() (identité exacte) : ecart_minimal, contraste_segments et tests_segments portent leur insertion une fois, suivie de la parenthèse fermante ; la retirer redonne le texte d'avant #462 (préfixe et cause compris) ; etat_de = \"%s\"", e), {
    pre <- if (identical(e, "tete")) M_PREFIXE_330 else M_CONTRAT_403[["positive"]]
    ko <- character(0)
    for (n in names(AVANT_462)) {
      x <- enc2utf8(tablexp:::mention_independance(n, etat_de = e)); ins <- INSERTION_462[[n]]
      ok <- lengths(regmatches(x, gregexpr(ins, x, fixed = TRUE))) == 1L &&
        grepl(paste0(ins, ")"), x, fixed = TRUE) &&
        identical(sub(ins, "", x, fixed = TRUE), paste0(pre, AVANT_462[[n]]))
      if (!ok) ko <- c(ko, n)
    }
    if (!length(ko)) TRUE else paste("nature(s) en écart :", paste(ko, collapse = ", "))
  })
})
verifier("#403 C2 T1 exemple de la sp\u00e9cification (litt\u00e9ral, § 2) : mention de nature tests sous etat_de = \"contrat\" en entier ; sous \"tete\", aucune des onze sorties ne change (identique au texte d'avant #403, M_PREFIXE_330)",
         if (identical(enc2utf8(tablexp:::mention_independance("tests", etat_de = "contrat")), paste(
           "unit\u00e9s d'observation ind\u00e9pendantes ; sous l'unit\u00e9 contrat, les contrats d'une m\u00eame t\u00eate sont",
           "suppos\u00e9s ind\u00e9pendants (relev\u00e9 tetes_multi_contrats de l'\u00e9tape donnees) ; s'ils sont positivement",
           "d\u00e9pendants, les \u00e9v\u00e9nements de la transition sont sur-dispers\u00e9s et les tests sont anti-conservateurs",
           "\u00e0 attendus grands (r\u00e9sultat asymptotique), l'erreur de niveau \u00e9tant de sens non \u00e9tabli en g\u00e9n\u00e9ral",
           "\u00e0 petits attendus"))) TRUE else "texte de l'exemple")
verifier("#330 #374 C3 mention_independance() (litt\u00e9ral de la sp\u00e9cification) : nature inconnue, variance sans objet et objet hors de la nature variance refus\u00e9s (erreur de programmation), tests_segments comprise", {
  f <- tablexp:::mention_independance
  r <- c(inconnue = inherits(try(f("esperance", etat_de = "tete"), silent = TRUE), "try-error"),
         variance_sans_objet = inherits(try(f("variance", etat_de = "tete"), silent = TRUE), "try-error"),
         objet_hors_variance = inherits(try(f("tests", "Var(X2)", etat_de = "tete"), silent = TRUE), "try-error"),
         objet_vide_hors_variance = inherits(try(f("tests", "", etat_de = "tete"), silent = TRUE), "try-error"),
         objet_na_hors_variance = inherits(try(f("niveau", NA_character_, etat_de = "tete"), silent = TRUE), "try-error"),
         objet_numerique_hors_variance = inherits(try(f("intervalle", 1, etat_de = "tete"), silent = TRUE), "try-error"),
         objet_numerique_variance = inherits(try(f("variance", 1, etat_de = "tete"), silent = TRUE), "try-error"),
         objet_ecart_minimal = inherits(try(f("ecart_minimal", "theta_80", etat_de = "tete"), silent = TRUE), "try-error"),
         objet_credibilite = inherits(try(f("credibilite", "theta", etat_de = "tete"), silent = TRUE), "try-error"),
         objet_brut_variance = inherits(try(f("brut_variance", "Var(X2)"), silent = TRUE), "try-error"),
         objet_contraste_segments = inherits(try(f("contraste_segments", "V_ss", etat_de = "tete"), silent = TRUE), "try-error"),
         objet_tests_segments = inherits(try(f("tests_segments", "p_asymptotique", etat_de = "tete"), silent = TRUE), "try-error"))
  if (all(r)) TRUE else paste("non refus\u00e9 :", paste(names(r)[!r], collapse = ", "))
})
# T6 (#403, F403 (a)) : etat_de exigé, sans défaut, pour les neuf natures
# hors brut_*, de forme character de longueur 1 sans attribut, non NA, valeur
# de ETATS_DE_MENTION ; interdit pour brut_* (erreur de programmation).
NATURES_HORS_BRUT_403 <- c("tests", "intervalle", "credibilite", "variance", "valeur_h0", "niveau", "ecart_minimal",
                           "contraste_segments", "tests_segments")
message_erreur_403 <- function(expr) tryCatch({ force(expr); NA_character_ }, error = function(e) conditionMessage(e))
HORS_FORME_403 <- list(majuscule = "Tete", inconnue = "deces", na = NA_character_, deux = c("tete", "contrat"),
                       vide = character(0), facteur = factor("tete"), nommee = c(a = "tete"),
                       classee = structure("tete", class = "etat"), nombre = 1, logique = TRUE, nul = NULL)
verifier("#403 T6 mention_independance() : etat_de absent pour chacune des neuf natures hors brut_* -> erreur de programmation « etat_de absent » ; hors forme (majuscule, valeur inconnue, NA, longueur 2 ou 0, facteur, vecteur nommé, classe, nombre, logique, NULL) -> erreur de programmation « hors de la forme admise » ; donné pour brut_intervalle et brut_variance (tete ou contrat) -> erreur de programmation « interdit »", {
  f <- tablexp:::mention_independance
  obj <- function(n) if (identical(n, "variance")) "Var(X2)"
  absent <- vapply(NATURES_HORS_BRUT_403, function(n) message_erreur_403(f(n, obj(n))), "")
  forme <- unlist(lapply(NATURES_HORS_BRUT_403, function(n)
    vapply(HORS_FORME_403, function(v) message_erreur_403(f(n, obj(n), etat_de = v)), "")))
  interdit <- unlist(lapply(c("brut_intervalle", "brut_variance"), function(n)
    vapply(ETATS_403, function(v) message_erreur_403(f(n, etat_de = v)), "")))
  prog <- function(m) !is.na(m) & grepl("(erreur de programmation)", m, fixed = TRUE)
  tous <- c(absent = all(prog(absent) & grepl("etat_de absent", absent, fixed = TRUE)),
            forme = all(prog(forme) & grepl("etat_de hors de la forme admise", forme, fixed = TRUE)),
            interdit = all(prog(interdit) & grepl("etat_de interdit pour les natures brut_*", interdit, fixed = TRUE)),
            decomptes = length(absent) == 9L && length(forme) == 99L && length(interdit) == 4L)
  if (all(tous)) TRUE else paste("échec :", paste(names(tous)[!tous], collapse = ", "))
})
# T6 étendu (#403, reprise, constat m1 de l'audit) : etat_de contrôlé à
# l'entrée des quatre fonctions d'étape et de statuts_validation(), avant
# tout autre argument (missing() puis etat_de_mention_admis(), sur le modèle
# d'evaluer_motifs()) : un appel sans autre argument suffit, aucun autre
# argument n'étant évalué ; absent ou hors forme (mêmes onze valeurs) ->
# erreur de programmation nommant la fonction, y compris là où aucun jeu
# n'est lu (wh_quadratique, relation lissee).
ENTREES_403 <- c("calculer_lissage", "calculer_positionnement", "calculer_validation", "calculer_homogeneite",
                 "statuts_validation")
verifier("#403 T6 entr\u00e9es (reprise, m1) : calculer_lissage(), calculer_positionnement(), calculer_validation(), calculer_homogeneite() et statuts_validation() : etat_de absent -> erreur de programmation \u00ab etat_de absent \u00bb ; hors forme (onze valeurs de T6) -> erreur de programmation \u00ab hors de la forme admise \u00bb ; message pr\u00e9fix\u00e9 du nom de la fonction ; statuts_validation(\"lissee\", 42) refus\u00e9", {
  ns <- asNamespace("tablexp")
  r <- unlist(lapply(ENTREES_403, function(fn) {
    f <- get(fn, envir = ns)
    pre <- paste0(fn, "() : etat_de ")
    ok <- function(m, motif) !is.na(m) && startsWith(m, pre) && grepl(motif, m, fixed = TRUE) &&
      grepl("(erreur de programmation)", m, fixed = TRUE)
    absent <- message_erreur_403(if (fn == "statuts_validation") f("lissee") else f())
    forme <- vapply(HORS_FORME_403, function(v)
      message_erreur_403(if (fn == "statuts_validation") f("lissee", etat_de = v) else f(etat_de = v)), "")
    stats::setNames(c(ok(absent, "etat_de absent"), all(vapply(forme, ok, NA, motif = "hors de la forme admise"))),
                    paste(fn, c("absent", "forme")))
  }))
  quarante_deux <- !is.na(message_erreur_403(tablexp:::statuts_validation("lissee", 42)))
  if (all(r) && quarante_deux) TRUE else paste("\u00e9chec :", paste(c(names(r)[!r], if (!quarante_deux) "42"), collapse = ", "))
})
# Neuf jeux (F403 (c)), lus par le seul sélecteur (F403 (d)).
JEUX_403 <- c("STATUTS_LISSAGE_POISSON", "STATUTS_POSITIONNEMENT", "STATUTS_VALIDATION", "STATUTS_VALIDATION_POSITIONNEE",
              "STATUTS_IMPORTANCE", "STATUTS_HOMOGENEITE", "HYPOTHESE_HOMOGENEITE", "HYPOTHESE_VALIDATION",
              "HYPOTHESE_VALIDATION_POSITIONNEE")
verifier("#403 F403 (b) concordance du domaine (identité exacte) : ETATS_DE_MENTION sans doublon, ensemble égal à celui de TRANSITIONS$etat_de ; chacun des neuf jeux est une liste de noms ETATS_DE_MENTION, dans cet ordre ; les anciens noms des neuf constantes n'existent plus dans l'espace de noms", {
  ns <- asNamespace("tablexp"); d <- tablexp:::ETATS_DE_MENTION
  jeux <- vapply(JEUX_403, function(n) {
    j <- get(paste0(n, "_PAR_ETAT_DE"), envir = ns)
    is.list(j) && !is.data.frame(j) && identical(names(j), d)
  }, NA)
  anciens <- vapply(JEUX_403, exists, NA, envir = ns, inherits = FALSE)
  tous <- c(doublon = !anyDuplicated(d), ensemble = setequal(d, tablexp:::TRANSITIONS$etat_de),
            jeux = all(jeux), anciens = !any(anciens))
  if (all(tous)) TRUE else paste("échec :", paste(names(tous)[!tous], collapse = ", "))
})
verifier("#403 F403 (d) selon_etat_de() (identité exacte) : rend l'élément de même nom de chacun des neuf jeux ; etat_de absent, hors forme (mêmes onze valeurs que T6) -> erreur de programmation ; jeu non construit par jeux_par_etat_de() (liste réduite à tete, noms permutés, data.frame, vecteur) -> erreur de programmation", {
  ns <- asNamespace("tablexp"); sel <- tablexp:::selon_etat_de
  j0 <- get("STATUTS_VALIDATION_PAR_ETAT_DE", envir = ns)
  rendus <- unlist(lapply(JEUX_403, function(n) {
    j <- get(paste0(n, "_PAR_ETAT_DE"), envir = ns)
    vapply(ETATS_403, function(e) identical(sel(j, e), j[[e]]), NA)
  }))
  prog <- function(m) !is.na(m) & grepl("selon_etat_de()", m, fixed = TRUE) &
    grepl("(erreur de programmation)", m, fixed = TRUE)
  absent <- message_erreur_403(sel(j0))
  forme <- vapply(HORS_FORME_403, function(v) message_erreur_403(sel(j0, v)), "")
  jeux <- c(message_erreur_403(sel(j0["tete"], "tete")), message_erreur_403(sel(j0[c("contrat", "tete")], "tete")),
            message_erreur_403(sel(j0$tete, "tete")), message_erreur_403(sel(c(tete = "a", contrat = "b"), "tete")))
  tous <- c(rendus = all(rendus) && length(rendus) == 18L, absent = prog(absent), forme = all(prog(forme)),
            jeux = all(prog(jeux)))
  if (all(tous)) TRUE else paste("échec :", paste(names(tous)[!tous], collapse = ", "))
})
# Garde sur le code (F403 (d), principe 7) : dans R/*.R, lus par parse(),
# toute occurrence d'un symbole de jeu (suffixe _PAR_ETAT_DE) est sa
# définition de premier niveau (NOM <- jeux_par_etat_de(...)) ou le premier
# argument d'un appel de selon_etat_de() (dérivation de
# STATUTS_VALIDATION_LISSEE_PAR_ETAT_DE comprise). Rend les occurrences fautives
# (« fichier:ligne:symbole »), character(0) sinon.
occurrences_jeux_403 <- function(dossier) {
  fautes <- character(0)
  for (f in list.files(dossier, pattern = "\\.[Rr]$", full.names = TRUE)) {
    pd <- utils::getParseData(parse(f, keep.source = TRUE, encoding = "UTF-8"), includeText = TRUE)
    pd <- pd[pd$terminal, , drop = FALSE]
    pd <- pd[order(pd$line1, pd$col1), , drop = FALSE]
    k <- which(pd$token == "SYMBOL" & grepl("_PAR_ETAT_DE$", pd$text))
    for (i in k) {
      av <- if (i > 2L) pd$text[(i - 2L):(i - 1L)] else c("", "")
      ap <- if (i + 2L <= nrow(pd)) pd$text[(i + 1L):(i + 2L)] else c("", "")
      definition <- pd$col1[i] == 1L && identical(ap, c("<-", "jeux_par_etat_de"))
      selecteur <- identical(av, c("selon_etat_de", "(")) && identical(ap[1L], ",")
      if (!definition && !selecteur) fautes <- c(fautes, sprintf("%s:%d:%s", basename(f), pd$line1[i], pd$text[i]))
    }
  }
  fautes
}
verifier("#403 F403 (d) garde sur le code : dans R/*.R, chaque symbole de jeu (suffixe _PAR_ETAT_DE) est sa définition de premier niveau par jeux_par_etat_de() ou le premier argument de selon_etat_de() ; dix-neuf définitions (neuf de #403, quatre de #460 : STATUTS_VALIDATION_LISSEE, HYPOTHESE_VALIDATION_LISSEE, STATUTS_LISSAGE, HYPOTHESE_LISSAGE_POISSON ; une de #479 : MENTIONS_RAPPORT ; trois de #588 : STATUTS_POSITIONNEMENT_BRASS, STATUTS_VALIDATION_POSITIONNEE_BRASS, HYPOTHESE_VALIDATION_POSITIONNEE_AJUSTEE ; deux de #589 : STATUTS_POSITIONNEMENT_GLM_REFERENCE, STATUTS_VALIDATION_POSITIONNEE_GLM_REFERENCE)",
  {
    o <- occurrences_jeux_403(file.path(RACINE, "R"))
    defs <- unlist(lapply(list.files(file.path(RACINE, "R"), pattern = "\\.[Rr]$", full.names = TRUE), function(f)
      grep("^[A-Z_]+_PAR_ETAT_DE <- jeux_par_etat_de\\(", readLines(f, encoding = "UTF-8", warn = FALSE), value = TRUE)))
    if (length(o)) paste("occurrences hors règle :", paste(o, collapse = ", "))
    else if (length(defs) != 19L) sprintf("%d définitions au lieu de 19", length(defs))
    else TRUE
  })
verifier("#403 F403 (d) garde sur le code, témoin (valeur calculée à la main) : copie de R/ où positionnement.R lit un jeu par [[ et validation.R le passe en second argument du sélecteur, où lissage.R le lit par [[ comme premier argument du sélecteur (la virgule suivante manque) et brut.R définit un jeu en retrait dans une fonction (hors premier niveau) -> quatre occurrences signalées, une par fichier", {
  d <- tempfile("r_403_"); dir.create(d); on.exit(unlink(d, recursive = TRUE))
  file.copy(list.files(file.path(RACINE, "R"), pattern = "\\.[Rr]$", full.names = TRUE), d)
  ajouter <- function(f, l) {
    con <- file(file.path(d, f), open = "ab"); on.exit(close(con))
    writeBin(charToRaw(enc2utf8(paste0(l, "\n"))), con)
  }
  ajouter("positionnement.R", "x_403 <- STATUTS_POSITIONNEMENT_PAR_ETAT_DE[[\"tete\"]]")
  ajouter("validation.R", "y_403 <- selon_etat_de(\"tete\", STATUTS_VALIDATION_PAR_ETAT_DE)")
  ajouter("lissage.R", "z_403 <- selon_etat_de(STATUTS_POSITIONNEMENT_PAR_ETAT_DE[[\"tete\"]], \"tete\")")
  ajouter("brut.R", "f_403 <- function() {\n  W_403_PAR_ETAT_DE <- jeux_par_etat_de(NULL)\n}")
  o <- occurrences_jeux_403(d)
  if (length(o) == 4L && all(vapply(c("positionnement.R:", "validation.R:", "lissage.R:", "brut.R:"),
                                    function(p) sum(startsWith(o, p)) == 1L, NA))) TRUE
  else paste("obtenu :", paste(o, collapse = ", "))
})
# Recensement (F403 (c)) : objets de l'espace de noms installé (hors
# fonctions) dont un texte porte la cause du décès ; attendus : l'élément
# « tete » des neuf jeux, et la fermeture (MENTION_INTERVALLE_FERMETURE et
# quatre tables de statuts, sous le décès seul : F403 (f), #461 ; la table
# des statuts de la voie B de la table unique, qui la reprend pour l'intervalle
# du diagnostic de l'informativité de l'absence du sexe, sous le décès seul :
# #484).
textes_403 <- function(x) {
  if (is.list(x)) unlist(lapply(x, textes_403), use.names = FALSE) else if (is.character(x)) enc2utf8(x) else character(0)
}
verifier("#403 F403 (c) recensement (identité exacte) : dans l'espace de noms, la cause « les décès sont sur-dispersés » n'est portée que par l'élément tete des neuf jeux, des trois jeux de la méthode brass (STATUTS_POSITIONNEMENT_BRASS, STATUTS_VALIDATION_POSITIONNEE_BRASS et HYPOTHESE_VALIDATION_POSITIONNEE_AJUSTEE, #588) et des deux jeux de la méthode glm_reference (STATUTS_POSITIONNEMENT_GLM_REFERENCE, STATUTS_VALIDATION_POSITIONNEE_GLM_REFERENCE, #589) et par les six constantes de la fermeture (MENTION_INTERVALLE_FERMETURE, STATUTS_FERMETURE, STATUTS_KANNISTO_K1, STATUTS_KANNISTO_K2, STATUTS_COALE_KISKER, STATUTS_TABLE_UNIQUE_REGROUPEE, #484) ; jamais par l'élément contrat", {
  ns <- asNamespace("tablexp")
  noms <- ls(ns, all.names = TRUE)
  porte <- vapply(noms, function(n) {
    v <- get(n, envir = ns)
    !is.function(v) && !is.environment(v) && any(grepl(CAUSE_DECES_403, textes_403(v), fixed = TRUE))
  }, NA)
  # Jeux des méthodes brass (#588) et glm_reference (#589), mêmes règles que
  # les neuf jeux de #403.
  jeux <- c(JEUX_403, "STATUTS_POSITIONNEMENT_BRASS", "STATUTS_VALIDATION_POSITIONNEE_BRASS",
            "HYPOTHESE_VALIDATION_POSITIONNEE_AJUSTEE", "STATUTS_POSITIONNEMENT_GLM_REFERENCE",
            "STATUTS_VALIDATION_POSITIONNEE_GLM_REFERENCE")
  att <- sort(c(paste0(jeux, "_PAR_ETAT_DE"), "MENTION_INTERVALLE_FERMETURE", "STATUTS_FERMETURE",
                "STATUTS_KANNISTO_K1", "STATUTS_KANNISTO_K2", "STATUTS_COALE_KISKER", "STATUTS_TABLE_UNIQUE_REGROUPEE"))
  contrat <- vapply(jeux, function(n)
    any(grepl(CAUSE_DECES_403, textes_403(get(paste0(n, "_PAR_ETAT_DE"), envir = ns)$contrat), fixed = TRUE)), NA)
  if (!identical(sort(noms[porte]), att)) paste("obtenu :", paste(sort(noms[porte]), collapse = ", "))
  else if (any(contrat)) paste("élément contrat :", paste(jeux[contrat], collapse = ", "))
  else TRUE
})
# Hypothèses nulles de la validation (#403, spécification, § 2 ; F403 (e)) :
# parenthèse d'unité écrite une fois (parenthese_unite_validation()), texte
# du décès inchangé (littéral de #361 : test_validation.R,
# test_validation_positionnee.R), texte du contrat substitué.
PARENTHESE_403 <- c(
  tete = paste("(sous l'unité contrat, les décès sont sur-dispersés : sens de l'erreur propre à chaque",
               "grandeur, colonne statut de etapes/validation/resultat/statistiques)"),
  contrat = paste("(sous l'unité contrat, les contrats d'une même tête sont supposés indépendants : sens",
                  "de l'erreur en cas de dépendance propre à chaque grandeur, colonne statut de",
                  "etapes/validation/resultat/statistiques)"))
verifier("#403 F403 (e) hypothèses nulles de la validation (littéral de la spécification, § 2) : HYPOTHESE_VALIDATION_PAR_ETAT_DE et HYPOTHESE_VALIDATION_POSITIONNEE_PAR_ETAT_DE portent la parenthèse de leur etat_de, une fois ; l'élément contrat est l'élément tete où la parenthèse du décès est remplacée par celle du contrat ; marquées UTF-8 ; sans le préfixe de C1", {
  r <- unlist(lapply(c("HYPOTHESE_VALIDATION", "HYPOTHESE_VALIDATION_POSITIONNEE"), function(n) {
    h <- vapply(ETATS_403, function(e) enc2utf8(table_403(n, e)), "")
    c(une_fois = all(vapply(ETATS_403, function(e)
        lengths(regmatches(h[[e]], gregexpr(PARENTHESE_403[[e]], h[[e]], fixed = TRUE))) == 1L, NA)),
      substitution = identical(h[["contrat"]], sub(PARENTHESE_403[["tete"]], PARENTHESE_403[["contrat"]], h[["tete"]],
                                                   fixed = TRUE)),
      cause = !grepl(CAUSE_DECES_403, h[["contrat"]], fixed = TRUE),
      utf8 = all(vapply(ETATS_403, function(e) identical(Encoding(table_403(n, e)), "UTF-8"), NA)),
      prefixe = !any(grepl("indépendantes ; sous l'unité contrat", h, fixed = TRUE)))
  }))
  if (all(r)) TRUE else paste("échec :", paste(unique(names(r)[!r]), collapse = ", "))
})
# Contrôles par table (C3) sur les deux jeux (#403, F403 (c) ; spécification,
# critère (iii) : mêmes décomptes par nature) : conséquence de la nature sous
# la cause de etat_de.
for (e in ETATS_403) local({
  e <- e
  verifier(sprintf("#159 #330 #403 C3 STATUTS_VALIDATION_PAR_ETAT_DE (littéral de la spécification) : marqueur une fois sur les 23 lignes de loi, jamais ailleurs ; conséquence de la nature de chaque ligne (10 tests, 3 intervalles, 1 variance Var(X2), 6 valeurs sous H0 (i), 3 niveaux) ; mention en fin de statut, avant la relation ajustee_hors_outil pour les deux lignes sous_groupes ; etat_de = \"%s\"", e),
    {
      s <- table_403("STATUTS_VALIDATION", e); k <- cle_159(s); st <- enc2utf8(s$statut)
      ec <- ecart_159(s, LOI_V_330)
      sg <- c("sous_groupes/p_valeurs", "sous_groupes/bornes_exactes")
      fin <- unlist(lapply(names(NATURES_V_330), function(n) {
        g <- setdiff(NATURES_V_330[[n]], sg); g[!endsWith(st[match(g, k)], mention_330(n, e))]
      }))
      if (!isTRUE(ec)) ec
      else if (length(m <- sans_mention_330(s, NATURES_V_330, e))) paste("conséquence absente :", paste(m, collapse = ", "))
      else if (length(fin)) paste("mention hors de la fin du statut :", paste(fin, collapse = ", "))
      else if (!grepl(paste(mention_330("tests", e), "; relation ajustee_hors_outil"), st[k == "sous_groupes/p_valeurs"], fixed = TRUE) ||
               !grepl(paste(mention_330("intervalle", e), "; relation ajustee_hors_outil"), st[k == "sous_groupes/bornes_exactes"], fixed = TRUE))
        "sous_groupes : mention avant la relation ajustee_hors_outil"
      else TRUE
    })
  verifier(sprintf("#159 #330 #403 C3 STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE (littéral de la spécification) : marqueur une fois sur les 17 lignes (23 lignes de loi moins les 7 lignes smr non produites, plus sous_groupes/p_valeurs_asymptotiques), jamais ailleurs (aucun doublon) ; conséquence de la nature de chaque ligne (6 tests, 1 intervalle, 7 valeurs sous H0 (i) dont khi2_pearson/variance_h0, 3 niveaux) ; etat_de = \"%s\"", e), {
    s <- table_403("STATUTS_VALIDATION_POSITIONNEE", e)
    ec <- ecart_159(s, unlist(NATURES_P_330, use.names = FALSE))
    if (!isTRUE(ec)) ec
    else if (length(m <- sans_mention_330(s, NATURES_P_330, e))) paste("conséquence absente :", paste(m, collapse = ", "))
    else TRUE
  })
})
for (e in ETATS_403) local({
  e <- e
  verifier(sprintf("#159 #329 #460 C3 STATUTS_VALIDATION_LISSEE_PAR_ETAT_DE (littéral de la spécification) : marqueur sur aucune ligne (relation lissee non retenue, #329, § 3) ; etat_de = \"%s\"", e),
           ecart_159(table_403("STATUTS_VALIDATION_LISSEE", e), character(0)))
})
verifier("#403 #460 F403 (c) STATUTS_VALIDATION_LISSEE_PAR_ETAT_DE (identité exacte) : chaque élément est dérivé de l'élément de même etat_de de STATUTS_VALIDATION_PAR_ETAT_DE ; la dérivation depuis l'autre élément (statuts_validation_lissee_depuis(), même etat_de de vocabulaire) donne la même table (aucune mention gardée) ; statuts_validation(\"lissee\", etat_de) rend l'élément de son etat_de", {
  ns <- asNamespace("tablexp"); jl <- get("STATUTS_VALIDATION_LISSEE_PAR_ETAT_DE", envir = ns)
  j <- get("STATUTS_VALIDATION_PAR_ETAT_DE", envir = ns)
  d <- unlist(lapply(ETATS_403, function(e) vapply(ETATS_403, function(source)
    identical(tablexp:::statuts_validation_lissee_depuis(tablexp:::selon_etat_de(j, source), e), jl[[e]]), NA)))
  r <- vapply(ETATS_403, function(e) identical(tablexp:::statuts_validation("lissee", e, NULL), jl[[e]]), NA)
  if (all(vapply(jl, is.data.frame, NA)) && all(d) && all(r)) TRUE
  else paste("dérivation :", paste(d, collapse = " "), "; sélection :", paste(r, collapse = " "))
})
# STATUTS_LISSAGE_POISSON (#329 ; spécification d'actuary-approfondi, #329,
# commentaire 7102999392, § 1, § 2 et § 4) : 2 lignes de loi sur 13 (12 avant la
# ligne segments/dimension_non_penalisee de #242), nature
# credibilite (#359, décision du mainteneur D-b (a) du 25/11/2026), lues par
# grandeur seule ; fragment égal à l'octet à mention_independance("credibilite").
BORNES_329 <- c("table_lissee/borne_inf_credibilite", "table_lissee/borne_sup_credibilite")
for (e in ETATS_403) local({
  e <- e
  verifier(sprintf("#329 #403 C3 STATUTS_LISSAGE_POISSON_PAR_ETAT_DE (littéral de la spécification) : 13 lignes ; marqueur une fois sur les deux bornes de crédibilité, jamais ailleurs (parametre_lissage et laml comprises) ; mention de la nature credibilite (#359, D-b (a)) en fin de statut, texte exact et identique à l'octet à mention_independance(\"credibilite\", etat_de = \"%s\")", e), {
    s <- table_403("STATUTS_LISSAGE_POISSON", e); st <- enc2utf8(s$statut[match(BORNES_329, s$grandeur)])
    ec <- ecart_159(s, BORNES_329, s$grandeur)
    m <- enc2utf8(tablexp:::mention_independance("credibilite", etat_de = e))
    if (nrow(s) != 13L || !identical(names(s), c("grandeur", "statut"))) "STATUTS_LISSAGE_POISSON : 13 lignes, colonnes grandeur et statut attendues"
    else if (!isTRUE(ec)) ec
    else if (!identical(m, mention_330("credibilite", e))) "mention_independance(\"credibilite\") diffère du littéral"
    else if (!all(endsWith(st, paste(";", mention_330("credibilite", e))))) "texte ou place de la mention (littéral)"
    else if (!all(endsWith(st, paste(";", m)))) "fragment différent de mention_independance(\"credibilite\")"
    else TRUE
  })
  verifier(sprintf("#159 #330 #403 C3 STATUTS_IMPORTANCE_PAR_ETAT_DE (littéral de la spécification) : marqueur une fois sur les 4 lignes de loi (bornes du comparateur 1, rapport_variance, bornes du comparateur 2), jamais ailleurs ; conséquence de la nature (3 intervalles, 1 variance Var(A^)) ; mention en fin de statut, avant la relation ajustee_hors_outil pour smr_comparateur_2/bornes ; etat_de = \"%s\"", e), {
    s <- table_403("STATUTS_IMPORTANCE", e); k <- cle_159(s); st <- enc2utf8(s$statut)
    ec <- ecart_159(s, unlist(NATURES_I_330, use.names = FALSE))
    if (!isTRUE(ec)) ec
    else if (length(m <- sans_mention_330(s, NATURES_I_330, e))) paste("conséquence absente :", paste(m, collapse = ", "))
    else if (!all(endsWith(st[k %in% c("smr_comparateur_1/bornes_exactes", "smr_comparateur_1/bornes_asymptotiques")],
                           paste(";", mention_330("intervalle", e)))) ||
             !endsWith(st[k == "smr_comparateur_1/rapport_variance"], paste(";", mention_330("variance_a", e))) ||
             !grepl(paste(mention_330("intervalle", e), "; relation ajustee_hors_outil"), st[k == "smr_comparateur_2/bornes"], fixed = TRUE))
      "texte ou place de la mention"
    else TRUE
  })
})
# Huit tables de statuts ; « NOM/etat_de » désigne l'élément d'un jeu (#403 ;
# STATUTS_VALIDATION_LISSEE devenue jeu par #460) : quinze tables lues.
TABLES_159 <- c("STATUTS_BRUT",
                as.vector(outer(c("STATUTS_VALIDATION", "STATUTS_VALIDATION_POSITIONNEE", "STATUTS_IMPORTANCE",
                                  "STATUTS_POSITIONNEMENT", "STATUTS_HOMOGENEITE", "STATUTS_LISSAGE_POISSON",
                                  "STATUTS_VALIDATION_LISSEE"),
                                ETATS_403, paste, sep = "/")))
statut_159 <- function(t) { p <- strsplit(t, "/", fixed = TRUE)[[1L]]; table_403(p[1L], if (length(p) == 2L) p[2L])$statut }
verifier("#159 #403 C3 garde générale (littéral de la spécification) : marqueur au plus une fois sur toute ligne des huit tables de statuts, θ_80 de l'homogénéité compris, sous les deux jeux", {
  m <- vapply(TABLES_159, function(n) max(compter_159(statut_159(n))), 0L)
  if (all(m <= 1L)) TRUE else paste(sprintf("%s : %d", names(m)[m > 1L], m[m > 1L]), collapse = " ; ")
})
verifier("#159 #403 C3 sous LC_ALL=C (identité exacte) : décomptes du marqueur par ligne des huit tables (deux jeux) égaux à ceux de la session (sous-processus)", {
  f <- tempfile(fileext = ".R"); on.exit(unlink(f))
  writeLines(c(
    'suppressMessages(library(tablexp, lib.loc = Sys.getenv("TABLEXP_BIBLIOTHEQUE")))',
    # Marqueurs écrits en échappements \u (deparse() sous la locale C les
    # écrirait en <U+00E9>, illisibles comme octets UTF-8).
    'm <- c("unit\\u00e9s d\'observation ind\\u00e9pendantes", "ind\\u00e9pendance des unit\\u00e9s d\'observation")',
    sprintf("tables <- c(%s)", paste(deparse(TABLES_159), collapse = "")),
    'ns <- asNamespace("tablexp")',
    'st <- function(t) { p <- strsplit(t, "/", fixed = TRUE)[[1L]]; v <- get(if (length(p) == 2L) paste0(p[1L], "_PAR_ETAT_DE") else p[1L], envir = ns); (if (length(p) == 2L) tablexp:::selon_etat_de(v, p[2L]) else v)$statut }',
    'n <- vapply(tables, function(t) paste(Reduce(`+`, lapply(m, function(u) vapply(gregexpr(u, st(t), fixed = TRUE, useBytes = TRUE), function(g) sum(g > 0L), 0L))), collapse = ""), "")',
    'cat("RESULTAT", Sys.getlocale("LC_CTYPE"), paste(n, collapse = "|"), "\\n")'), f)
  s <- executer_rscript(f, env = c("LC_ALL=C", "LANG=C"))
  l <- grep("^RESULTAT", s$sortie, value = TRUE)
  att <- paste(vapply(TABLES_159, function(t) paste(compter_159(statut_159(t)), collapse = ""), ""), collapse = "|")
  if (s$statut != 0L || length(l) != 1L) paste(s$sortie, collapse = " | ")
  else if (identical(l, paste("RESULTAT C", att, ""))) TRUE else paste("obtenu :", l, "; attendu :", att)
})
# #359 (F359, D3 (a) ; spécification d'actuary-approfondi, #359, commentaire
# 7137095929) : source unique de la mention, mention_independance() de
# R/brut.R.
PREFIXE_359 <- "unit\u00e9s d'observation ind\u00e9pendantes ; sous l'unit\u00e9 contrat"
# Recherche robuste aux coupures (reprise de l'audit léger de #359, C2) :
# texte joint de chaque fichier, échappements \uXXXX décodés, jonctions de
# chaînes « ", " » (paste, paste0 coupés, y compris d'une ligne à l'autre)
# retirées, puis tous les blancs retirés ; le préfixe est cherché sans ses
# blancs, sur les octets. Rend le nombre d'occurrences par fichier (fichiers
# où il est non nul), entier nommé. `litteral` : PREFIXE_359, ou la cause du
# décès CAUSE_DECES_403 (garde C1-a étendue, #403, F403 (e)).
compter_prefixe_359 <- function(dossier, litteral = PREFIXE_359) {
  cible <- gsub("[[:space:]]+", "", enc2utf8(litteral), useBytes = TRUE)
  fichiers <- list.files(dossier, pattern = "\\.[Rr]$", full.names = TRUE)
  n <- vapply(fichiers, function(f) {
    x <- paste(readLines(f, encoding = "UTF-8", warn = FALSE), collapse = "\n")
    for (e in unique(regmatches(x, gregexpr("\\\\u[0-9a-fA-F]{4}", x, useBytes = TRUE))[[1L]]))
      x <- gsub(e, enc2utf8(intToUtf8(strtoi(substr(e, 3L, 6L), 16L))), x, fixed = TRUE, useBytes = TRUE)
    x <- gsub("\"[[:space:]]*,[[:space:]]*\"", "", x, useBytes = TRUE)
    x <- gsub("[[:space:]]+", "", x, useBytes = TRUE)
    sum(gregexpr(cible, x, fixed = TRUE, useBytes = TRUE)[[1L]] > 0L)
  }, 0L)
  n <- stats::setNames(as.integer(n), basename(fichiers))
  n[n > 0L]
}
verifier("#359 C1-a source unique (garde sur le code) : la chaîne fixe « unités d'observation indépendantes ; sous l'unité contrat » une seule fois dans R/*.R, dans R/brut.R, coupures de ligne, jonctions de chaînes et échappements \\u compris ; INDEPENDANCE_HOMOGENEITE absente", {
  n <- compter_prefixe_359(file.path(RACINE, "R"))
  fichiers <- list.files(file.path(RACINE, "R"), pattern = "\\.[Rr]$", full.names = TRUE)
  constante <- any(vapply(fichiers, function(f)
    any(grepl("INDEPENDANCE_HOMOGENEITE", readLines(f, encoding = "UTF-8", warn = FALSE), fixed = TRUE)), NA))
  if (identical(n, c(brut.R = 1L)) && !constante &&
      !exists("INDEPENDANCE_HOMOGENEITE", envir = asNamespace("tablexp"), inherits = FALSE)) TRUE
  else paste("occurrences :", paste(names(n), n, sep = " ", collapse = ", "), "; INDEPENDANCE_HOMOGENEITE :", constante)
})
verifier("#359 C1-a témoin (valeur calculée à la main) : copie de R/ à laquelle on ajoute, dans positionnement.R, le littéral sur une ligne, puis, dans lissage.R, un paste() coupé entre « l'unité » et « contrat » sur deux lignes, puis, dans validation.R, un paste0() coupé en échappements \\u -> occurrence comptée dans chaque fichier", {
  d <- tempfile("r_359_"); dir.create(d); on.exit(unlink(d, recursive = TRUE))
  file.copy(list.files(file.path(RACINE, "R"), pattern = "\\.[Rr]$", full.names = TRUE), d)
  ajouter <- function(f, l) {
    con <- file(file.path(d, f), open = "ab"); on.exit(close(con))
    writeBin(charToRaw(enc2utf8(paste0(paste(l, collapse = "\n"), "\n"))), con)
  }
  ajouter("positionnement.R",
          "x_359 <- \"unités d'observation indépendantes ; sous l'unité contrat, les décès\"")
  n1 <- compter_prefixe_359(d)
  ajouter("lissage.R", c("y_359 <- paste(\"unités d'observation indépendantes ; sous l'unité\",",
                         "               \"contrat, les décès\")"))
  n2 <- compter_prefixe_359(d)
  ajouter("validation.R", c("z_359 <- paste0(\"unit\\u00e9s d'observation ind\\u00e9pendantes ; sous l'\",",
                            "                \"unit\\u00e9 contrat\")"))
  n3 <- compter_prefixe_359(d)
  if (identical(n1, c(brut.R = 1L, positionnement.R = 1L)) &&
      identical(n2, c(brut.R = 1L, lissage.R = 1L, positionnement.R = 1L)) &&
      identical(n3, c(brut.R = 1L, lissage.R = 1L, positionnement.R = 1L, validation.R = 1L))) TRUE
  else paste("obtenu :", paste(names(n3), n3, collapse = ", "), "| n1 :", paste(names(n1), n1, collapse = ", "),
             "| n2 :", paste(names(n2), n2, collapse = ", "))
})
verifier("#403 C1-a étendue (garde sur le code, F403 (e)) : le littéral « les décès sont sur-dispersés » exactement deux fois dans R/*.R, une dans R/brut.R (branche tete de mention_independance()) et une dans R/validation.R (branche tete de parenthese_unite_validation()), coupures de ligne, jonctions de chaînes et échappements \\u compris", {
  n <- compter_prefixe_359(file.path(RACINE, "R"), CAUSE_DECES_403)
  if (identical(n, c(brut.R = 1L, validation.R = 1L))) TRUE else paste("occurrences :", paste(names(n), n, collapse = ", "))
})
verifier("#403 C1-a étendue, témoin (valeur calculée à la main) : copie de R/ où lissage.R reçoit le littéral coupé sur deux lignes (paste() entre « les décès » et « sont ») -> occurrence comptée dans lissage.R", {
  d <- tempfile("r_403c_"); dir.create(d); on.exit(unlink(d, recursive = TRUE))
  file.copy(list.files(file.path(RACINE, "R"), pattern = "\\.[Rr]$", full.names = TRUE), d)
  con <- file(file.path(d, "lissage.R"), open = "ab")
  writeBin(charToRaw(enc2utf8(paste0("y_403 <- paste(\"sous l'unité contrat, les décès\",\n",
                                     "               \"sont sur-dispersés et\")\n"))), con)
  close(con)
  n <- compter_prefixe_359(d, CAUSE_DECES_403)
  if (identical(n, c(brut.R = 1L, lissage.R = 1L, validation.R = 1L))) TRUE
  else paste("obtenu :", paste(names(n), n, collapse = ", "))
})
# C1-b : chaque occurrence du préfixe dans les tables de statuts commence une
# sortie exacte de mention_independance(), suivie de la fin du statut, de
# « ; » ou de « : » (fragment cond de STATUTS_VALIDATION_POSITIONNEE, suivi
# de la formule de l'espérance) ; décomptes par nature de la spécification. Rend TRUE ou le texte de
# l'écart ; `tables` : liste nommée de vecteurs de statuts.
# Sous #403 (T2) : tables lues dans le jeu de etat_de (STATUTS_BRUT, simple,
# dans les deux), sorties et expression de la variance de ce même etat_de :
# une cause de l'autre valeur est non conforme.
TABLES_359 <- c("STATUTS_BRUT", "STATUTS_LISSAGE_POISSON", "STATUTS_POSITIONNEMENT", "STATUTS_VALIDATION",
                "STATUTS_VALIDATION_POSITIONNEE", "STATUTS_IMPORTANCE", "STATUTS_HOMOGENEITE", "HYPOTHESE_HOMOGENEITE")
statuts_359 <- function(etat_de = "tete") lapply(stats::setNames(nm = TABLES_359), function(n) {
  v <- table_403(n, etat_de)
  enc2utf8(if (is.data.frame(v)) v$statut else v)
})
# Début de la mention de nature variance (objet capturé) sous etat_de.
VARIANCE_359 <- c(tete = "^, les d\u00e9c\u00e8s sont sur-dispers\u00e9s et (\\S+) est sous-estim\u00e9e",
                  contrat = paste0("^, les contrats d'une m\u00eame t\u00eate sont suppos\u00e9s ind\u00e9pendants \\(relev\u00e9 ",
                                   "tetes_multi_contrats de l'\u00e9tape donnees\\) ; s'ils sont positivement ",
                                   "d\u00e9pendants, les \u00e9v\u00e9nements de la transition sont sur-dispers\u00e9s et ",
                                   "(\\S+) est sous-estim\u00e9e"))
natures_359 <- function(tables, etat_de = "tete") {
  f <- function(n, objet = NULL) if (startsWith(n, "brut_")) tablexp:::mention_independance(n)
                                 else tablexp:::mention_independance(n, objet, etat_de = etat_de)
  fixes <- c("tests", "intervalle", "credibilite", "valeur_h0", "niveau", "ecart_minimal", "brut_intervalle",
             "brut_variance", "contraste_segments", "tests_segments")
  sorties <- stats::setNames(enc2utf8(vapply(fixes, f, "")), fixes)
  p <- enc2utf8(PREFIXE_359)
  lapply(tables, function(st) unlist(lapply(st, function(x) {
    morceaux <- strsplit(x, p, fixed = TRUE)[[1L]]
    if (endsWith(x, p)) morceaux <- c(morceaux, "")
    vapply(morceaux[-1L], function(m) {
      occ <- paste0(p, m)
      cand <- sorties
      v <- regmatches(m, regexec(VARIANCE_359[[etat_de]], m))[[1L]]
      if (length(v) == 2L) cand <- c(cand, variance = enc2utf8(f("variance", v[2L])))
      ok <- vapply(cand, function(s) startsWith(occ, s) &&
                     (nchar(occ) == nchar(s) || substring(occ, nchar(s) + 1L, nchar(s) + 2L) %in% c(" ;", " :")), NA)
      if (sum(ok) == 1L) names(cand)[ok] else "non_conforme"
    }, "", USE.NAMES = FALSE)
  })))
}
DECOMPTES_359 <- list(
  STATUTS_BRUT = c(brut_intervalle = 7L, brut_variance = 1L),
  STATUTS_LISSAGE_POISSON = c(credibilite = 2L),
  STATUTS_POSITIONNEMENT = c(intervalle = 8L),
  STATUTS_VALIDATION = c(intervalle = 3L, niveau = 3L, tests = 10L, valeur_h0 = 6L, variance = 1L),
  STATUTS_VALIDATION_POSITIONNEE = c(intervalle = 1L, niveau = 3L, tests = 6L, valeur_h0 = 7L),
  STATUTS_IMPORTANCE = c(intervalle = 3L, variance = 1L),
  STATUTS_HOMOGENEITE = c(contraste_segments = 1L, ecart_minimal = 2L, tests_segments = 3L),
  HYPOTHESE_HOMOGENEITE = c(tests_segments = 1L))
ecart_natures_359 <- function(tables, etat_de = "tete", decomptes = DECOMPTES_359) {
  n <- natures_359(tables, etat_de)
  e <- unlist(lapply(names(n), function(t) {
    obt <- table(n[[t]]); obt <- stats::setNames(as.integer(obt), names(obt))
    if (identical(obt, decomptes[[t]])) NULL
    else sprintf("%s : %s", t, paste(names(obt), obt, sep = " ", collapse = ", "))
  }))
  if (length(e)) paste(e, collapse = " ; ") else TRUE
}
for (e in ETATS_403) local({
  e <- e
  verifier(sprintf("#359 #403 C1-b contr\u00f4le \u00e0 l'ex\u00e9cution (litt\u00e9ral de la sp\u00e9cification pour les d\u00e9comptes) : dans les huit tables (STATUTS_BRUT, STATUTS_LISSAGE_POISSON, STATUTS_POSITIONNEMENT, STATUTS_VALIDATION, STATUTS_VALIDATION_POSITIONNEE, STATUTS_IMPORTANCE, STATUTS_HOMOGENEITE, HYPOTHESE_HOMOGENEITE), toute occurrence du pr\u00e9fixe est une sortie exacte de mention_independance() ; d\u00e9comptes par nature (validation tests 10, intervalle 3 ; positionn\u00e9e tests 6, intervalle 1 ; importance intervalle 3 ; lissage credibilite 2 (#359, D-b (a)) ; positionnement 8 ; brut 7 + 1, Kaplan-Meier compris ; homog\u00e9n\u00e9it\u00e9 tests_segments 3 + l'hypoth\u00e8se (#374, M604, D6 (a)), contraste_segments 1 (segments/z ; d\u00e9cision du mainteneur du 25/11/2026), 2 ecart_minimal ; avis d'actuary sur #359, Q1 et Q2) ; #403 (T2) : m\u00eames d\u00e9comptes sous chacun des deux jeux, etat_de = \"%s\"", e),
           ecart_natures_359(statuts_359(e), e))
})
# C1-b étendue aux quatre tables de statuts de la fermeture (#452, avis de
# forme F452, requis ; spécification d'actuary-approfondi, commentaire
# 7405983167) : tables simples, non des jeux, sous le décès seul (F403 (f),
# M697 ; #461) ; contrôle sous etat_de = "tete" uniquement. Décomptes :
# nature intervalle 1, 1, 3 (intervalles_parametres, intervalle_force_cellule,
# intervalle) et 1.
TABLES_452 <- c("STATUTS_FERMETURE", "STATUTS_KANNISTO_K1", "STATUTS_KANNISTO_K2", "STATUTS_COALE_KISKER")
statuts_452 <- function() lapply(stats::setNames(nm = TABLES_452), function(n)
  enc2utf8(get(n, envir = asNamespace("tablexp"))$statut))
DECOMPTES_452 <- list(STATUTS_FERMETURE = c(intervalle = 1L), STATUTS_KANNISTO_K1 = c(intervalle = 1L),
                      STATUTS_KANNISTO_K2 = c(intervalle = 3L), STATUTS_COALE_KISKER = c(intervalle = 1L))
verifier("#452 C1-b contr\u00f4le \u00e0 l'ex\u00e9cution (litt\u00e9ral de la sp\u00e9cification pour les d\u00e9comptes) : dans les quatre tables de la fermeture (STATUTS_FERMETURE, STATUTS_KANNISTO_K1, STATUTS_KANNISTO_K2, STATUTS_COALE_KISKER), toute occurrence du pr\u00e9fixe est une sortie exacte de mention_independance(), etat_de = \"tete\" ; d\u00e9comptes par nature : intervalle 1, 1, 3, 1 (avis de forme F452)",
         ecart_natures_359(statuts_452(), "tete", DECOMPTES_452))
verifier("#452 C1-b t\u00e9moin (valeur calcul\u00e9e \u00e0 la main) : copie de STATUTS_KANNISTO_K2 dont intervalle_force_cellule reprend la mention du contrat (nature intervalle), puis copie dont intervalles_parametres perd sa mention -> \u00e9cart signal\u00e9 sur la table", {
  f <- function(e) enc2utf8(tablexp:::mention_independance("intervalle", etat_de = e))
  k2 <- tablexp:::STATUTS_KANNISTO_K2
  t1 <- statuts_452(); i <- which(k2$grandeur == "intervalle_force_cellule")
  t1$STATUTS_KANNISTO_K2[i] <- sub(f("tete"), f("contrat"), t1$STATUTS_KANNISTO_K2[i], fixed = TRUE)
  t2 <- statuts_452(); j <- which(k2$grandeur == "intervalles_parametres")
  t2$STATUTS_KANNISTO_K2[j] <- sub(paste0(" ", f("tete")), "", t2$STATUTS_KANNISTO_K2[j], fixed = TRUE)
  e1 <- ecart_natures_359(t1, "tete", DECOMPTES_452); e2 <- ecart_natures_359(t2, "tete", DECOMPTES_452)
  if (identical(e1, "STATUTS_KANNISTO_K2 : intervalle 2, non_conforme 1") &&
      identical(e2, "STATUTS_KANNISTO_K2 : intervalle 2")) TRUE
  else paste("obtenu :", format(e1), "|", format(e2))
})
verifier("#403 T2 (identit\u00e9 exacte) : aucune cause du d\u00e9c\u00e8s (\u00ab les d\u00e9c\u00e8s sont sur-dispers\u00e9s \u00bb) dans les tables du jeu contrat, aucune cause du contrat (\u00ab (relev\u00e9 tetes_multi_contrats de l'\u00e9tape donnees) ; s'ils sont \u00bb) dans celles du jeu tete", {
  n <- function(tables, motif) sum(vapply(tables, function(st) sum(grepl(motif, st, fixed = TRUE)), 0L))
  d <- n(statuts_359("contrat"), CAUSE_DECES_403); c_ <- n(statuts_359("tete"), CAUSE_CONTRAT_403)
  if (d == 0L && c_ == 0L) TRUE else sprintf("cause du d\u00e9c\u00e8s sous contrat : %d ; cause du contrat sous tete : %d", d, c_)
})
verifier("#403 T3 C1-b t\u00e9moin (valeur calcul\u00e9e \u00e0 la main) : copie des tables du jeu contrat dont une borne du positionnement reprend la mention du d\u00e9c\u00e8s (nature intervalle), puis copie dont p_asymptotique de l'homog\u00e9n\u00e9it\u00e9 la reprend (nature tests_segments) -> \u00e9cart signal\u00e9 sur la table (non conforme)", {
  f <- tablexp:::mention_independance
  t1 <- statuts_359("contrat")
  i <- which(grepl(enc2utf8(f("intervalle", etat_de = "contrat")), t1$STATUTS_POSITIONNEMENT, fixed = TRUE))[1L]
  t1$STATUTS_POSITIONNEMENT[i] <- sub(enc2utf8(f("intervalle", etat_de = "contrat")), enc2utf8(f("intervalle", etat_de = "tete")),
                                      t1$STATUTS_POSITIONNEMENT[i], fixed = TRUE)
  t2 <- statuts_359("contrat")
  s <- table_403("STATUTS_HOMOGENEITE", "contrat"); j <- which(s$table == "tests" & s$grandeur == "p_asymptotique")
  t2$STATUTS_HOMOGENEITE[j] <- sub(enc2utf8(f("tests_segments", etat_de = "contrat")),
                                   enc2utf8(f("tests_segments", etat_de = "tete")), t2$STATUTS_HOMOGENEITE[j], fixed = TRUE)
  e1 <- ecart_natures_359(t1, "contrat"); e2 <- ecart_natures_359(t2, "contrat")
  if (identical(e1, "STATUTS_POSITIONNEMENT : intervalle 7, non_conforme 1") &&
      identical(e2, "STATUTS_HOMOGENEITE : contraste_segments 1, ecart_minimal 2, non_conforme 1, tests_segments 2")) TRUE
  else paste("obtenu :", format(e1), "|", format(e2))
})
verifier("#359 C1-b t\u00e9moin (valeur calcul\u00e9e \u00e0 la main) : copie dont une borne du positionnement reprend l'ancien texte non qualifi\u00e9 (\u00ab l'intervalle est trop \u00e9troit \u00bb, suivi de la fin du statut), puis copie dont l'hypoth\u00e8se de l'homog\u00e9n\u00e9it\u00e9 reprend celui d'INDEPENDANCE_HOMOGENEITE -> \u00e9cart signal\u00e9 sur la table", {
  t1 <- statuts_359(); i <- which(grepl("trop \u00e9troit \u00e0 attendus grands", t1$STATUTS_POSITIONNEMENT, fixed = TRUE))[1L]
  t1$STATUTS_POSITIONNEMENT[i] <- sub(" \u00e0 attendus grands.*$", "", t1$STATUTS_POSITIONNEMENT[i])
  t2 <- statuts_359()
  t2$HYPOTHESE_HOMOGENEITE <- sub("les tests sont anti-conservateurs.*$",
                                  "le test est anti-conservateur (p-valeurs trop petites)", t2$HYPOTHESE_HOMOGENEITE)
  e1 <- ecart_natures_359(t1); e2 <- ecart_natures_359(t2)
  if (identical(e1, "STATUTS_POSITIONNEMENT : intervalle 7, non_conforme 1") &&
      identical(e2, "HYPOTHESE_HOMOGENEITE : non_conforme 1")) TRUE
  else paste("obtenu :", format(e1), "|", format(e2))
})
verifier("#374 C1-b témoin (valeur calculée à la main) : copie dont l'hypothèse de l'homogénéité reprend la mention de nature tests (texte antérieur à #374), puis copie dont p_asymptotique de l'homogénéité la reprend -> nature tests comptée sur la table, écart signalé", {
  f <- function(n) tablexp:::mention_independance(n, etat_de = "tete")
  t1 <- statuts_359()
  t1$HYPOTHESE_HOMOGENEITE <- sub(enc2utf8(f("tests_segments")), enc2utf8(f("tests")), t1$HYPOTHESE_HOMOGENEITE,
                                  fixed = TRUE)
  t2 <- statuts_359()
  s <- tablexp:::selon_etat_de(tablexp:::STATUTS_HOMOGENEITE_PAR_ETAT_DE, "tete"); i <- which(s$table == "tests" & s$grandeur == "p_asymptotique")
  t2$STATUTS_HOMOGENEITE[i] <- sub(enc2utf8(f("tests_segments")), enc2utf8(f("tests")), t2$STATUTS_HOMOGENEITE[i],
                                   fixed = TRUE)
  e1 <- ecart_natures_359(t1); e2 <- ecart_natures_359(t2)
  if (identical(e1, "HYPOTHESE_HOMOGENEITE : tests 1") &&
      identical(e2, "STATUTS_HOMOGENEITE : contraste_segments 1, ecart_minimal 2, tests 1, tests_segments 2")) TRUE
  else paste("obtenu :", format(e1), "|", format(e2))
})
# Témoins d'altération (audit de #159, constat mineur) : sur des COPIES des
# tables (l'espace de noms installé n'est jamais modifié), les contrôles
# ci-dessus renvoient un écart.
verifier("#159 C3 témoin (valeur calculée à la main) : copie de STATUTS_BRUT dont la ligne 1 (estimation ponctuelle) reçoit le marqueur -> écart signalé", {
  d <- tablexp:::STATUTS_BRUT
  d$statut[1L] <- paste(d$statut[1L], ";", MARQUEURS_159[1L])
  e <- ecart_brut_159(d)
  if (is.character(e) && startsWith(e, "décomptes : 1 1 1")) TRUE else paste("écart non signalé :", format(e))
})
verifier("#159 C3 témoin (valeur calculée à la main) : copie de l'élément tete de STATUTS_VALIDATION_PAR_ETAT_DE dont smr/p_centrale perd sa mention, puis copie dont deviance/ddl la reçoit -> écart signalé sur la ligne", {
  d <- tablexp:::selon_etat_de(tablexp:::STATUTS_VALIDATION_PAR_ETAT_DE, "tete"); k <- cle_159(d)
  retrait <- d; i <- which(k == "smr/p_centrale")
  retrait$statut[i] <- sub(paste(" ;", M_TESTS_159), "", enc2utf8(retrait$statut[i]), fixed = TRUE)
  ajout <- d; j <- which(k == "deviance/ddl")
  ajout$statut[j] <- paste(ajout$statut[j], ";", M_TESTS_159)
  e1 <- ecart_159(retrait, LOI_V_330); e2 <- ecart_159(ajout, LOI_V_330)
  if (identical(e1, "smr/p_centrale : 0 au lieu de 1") && identical(e2, "deviance/ddl : 1 au lieu de 0")) TRUE
  else paste("obtenu :", format(e1), "|", format(e2))
})
verifier("#159 C3 témoin (valeur calculée à la main) : copie de l'élément tete de STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE dont une ligne porte la mention deux fois -> décompte par ligne (compter_159) de 2, que la garde générale (au plus 1) refuserait", {
  d <- tablexp:::selon_etat_de(tablexp:::STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE, "tete"); i <- which(cle_159(d) == "deviance/p_monte_carlo")
  d$statut[i] <- paste(d$statut[i], ";", M_TESTS_159)
  if (identical(max(compter_159(d$statut)), 2L)) TRUE else "doublon non compté"
})
verifier("#330 C3 t\u00e9moin (valeur calcul\u00e9e \u00e0 la main) : copie de l'\u00e9l\u00e9ment tete de STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE dont sous_groupes/bornes_exactes reprend la cons\u00e9quence des tests (d\u00e9faut de #330) -> ligne signal\u00e9e par sans_mention_330(), d\u00e9compte du marqueur inchang\u00e9", {
  d <- tablexp:::selon_etat_de(tablexp:::STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE, "tete"); i <- which(cle_159(d) == "sous_groupes/bornes_exactes")
  d$statut[i] <- sub(mention_330("intervalle"), mention_330("tests"), enc2utf8(d$statut[i]), fixed = TRUE)
  m <- sans_mention_330(d, NATURES_P_330)
  if (identical(m, "sous_groupes/bornes_exactes") && isTRUE(ecart_159(d, unlist(NATURES_P_330, use.names = FALSE)))) TRUE
  else paste("obtenu :", paste(m, collapse = ", "))
})
verifier("#329 C3 t\u00e9moin (valeur calcul\u00e9e \u00e0 la main) : copie de l'\u00e9l\u00e9ment tete de STATUTS_LISSAGE_POISSON_PAR_ETAT_DE dont borne_inf_credibilite perd sa mention, puis copie dont segments/parametre_lissage la re\u00e7oit -> \u00e9cart signal\u00e9 sur la ligne (cl\u00e9 grandeur)", {
  d <- tablexp:::selon_etat_de(tablexp:::STATUTS_LISSAGE_POISSON_PAR_ETAT_DE, "tete")
  retrait <- d; i <- which(d$grandeur == BORNES_329[1L])
  retrait$statut[i] <- sub(paste(" ;", mention_330("credibilite")), "", enc2utf8(retrait$statut[i]), fixed = TRUE)
  ajout <- d; j <- which(d$grandeur == "segments/parametre_lissage")
  ajout$statut[j] <- paste(ajout$statut[j], ";", mention_330("credibilite"))
  e1 <- ecart_159(retrait, BORNES_329, retrait$grandeur); e2 <- ecart_159(ajout, BORNES_329, ajout$grandeur)
  if (identical(e1, "table_lissee/borne_inf_credibilite : 0 au lieu de 1") &&
      identical(e2, "segments/parametre_lissage : 1 au lieu de 0")) TRUE
  else paste("obtenu :", format(e1), "|", format(e2))
})

# --- relevé cité par les mentions (#622) -----------------------------------------
# Tout texte qui cite « relevé tetes_multi_contrats de l'étape donnees » le
# trouve : sous les trois recettes, les deux transitions et chaque jeu
# d'identifiants admis (valeur écrite à la main : NA si le nombre de têtes à
# plusieurs contrats n'est pas déterminable avec les identifiants déclarés).
# Base : tête T1 (contrats K1, K2), tête T2 (contrat K3) ; grille 2014-12-31,
# 2015-12-31, 2016-12-31.
G_622 <- as.Date(c("2014-12-31", "2015-12-31", "2016-12-31"))
LIG_622 <- data.frame(ct = c("K1", "K2", "K3"), tt = c("T1", "T1", "T2"), n = as.Date("1950-03-01"),
                      e = as.Date("2015-01-01"), s = as.Date(c(NA, "2016-05-01", "2016-08-01")),
                      c = c("en_cours", "rachat", "deces"), stringsAsFactors = FALSE)
STO_622 <- data.frame(ct = c(rep("K1", 3L), rep("K2", 3L), rep("K3", 3L)),
                      tt = c(rep("T1", 6L), rep("T2", 3L)), t = c(rep("inventaire", 5L), "evenement", rep("inventaire", 2L),
                                                                  "evenement"),
                      di = c(G_622, G_622[1:2], NA, G_622[1:2], NA), n = as.Date("1950-03-01"),
                      s = as.Date(c(rep(NA, 5L), "2016-05-01", NA, NA, "2016-08-01")),
                      c = c(rep(NA, 5L), "rachat", NA, NA, "deces"), stringsAsFactors = FALSE)
AGR_622 <- data.frame(age = 60:61, ec = c(1000, 900), ei = c(1002, 903), d = c(5L, 6L))
ROLES_622 <- list(
  lignes = list(donnees = LIG_622, roles = c(date_naissance = "n", date_entree = "e", date_sortie = "s", cause_sortie = "c"),
                ids = list(aucun = NULL, id_contrat = c(id_contrat = "ct"), id_tete = c(id_tete = "tt"),
                           deux = c(id_tete = "tt", id_contrat = "ct"))),
  # id_tete seul sous les stocks : la colonne des contrats est déclarée têtes
  # (une ligne par tête et par inventaire).
  stocks = list(donnees = STO_622,
                roles = c(date_naissance = "n", type_ligne = "t", date_inventaire = "di", date_sortie = "s",
                          cause_sortie = "c"),
                ids = list(id_contrat = c(id_contrat = "ct"), id_tete = c(id_tete = "ct"),
                           deux = c(id_tete = "tt", id_contrat = "ct"))),
  agregats = list(donnees = AGR_622,
                  roles = c(age = "age", exposition_centrale = "ec", exposition_initiale = "ei", evenements = "d"),
                  ids = list(aucun = NULL)))
# Attendu du relevé par recette et jeu d'identifiants ; id_tete seul sous les
# stocks et le rachat est refusé (identifiant_inadapte), sans objet ici.
ATTENDU_622 <- list(lignes = c(aucun = NA_integer_, id_contrat = NA_integer_, id_tete = 1L, deux = 1L),
                    stocks = c(id_contrat = NA_integer_, id_tete = NA_integer_, deux = 1L),
                    agregats = c(aucun = NA_integer_))
plan_622 <- function(recette, transition) {
  p <- list(transition = transition,
            periode = list(debut = as.Date("2015-01-01"), fin = as.Date("2016-12-31")), delai_declaration = 0,
            validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                                  usage_declare = character(0)))
  if (recette == "stocks") p$inventaires <- G_622
  p$segmentation <- character(0)
  ex <- list(convention = if (recette == "agregats") "dernier_anniversaire" else "plus_fine", par_annee = FALSE)
  if (recette == "stocks") ex$entree_entre_inventaires <- "milieu"
  estimateurs <- if (recette == "agregats") c("poisson", "binomial") else c("poisson", "binomial", "kaplan_meier")
  p$etapes <- list(donnees = list(exclusions = character(0)), exposition = ex,
                   brut = list(estimateurs = estimateurs, niveau = 0.95))
  p
}
for (recette in names(ROLES_622))
  for (tr in list(list(depart = "vivant", arrivee = "deces"), list(depart = "en_cours", arrivee = "rachat"))) local({
    recette <- recette; tr <- tr
    verifier(sprintf("#622 relevé tetes_multi_contrats présent dès qu'un texte de statut le cite, recette %s, transition %s -> %s, chaque jeu d'identifiants admis (valeur écrite à la main)",
                     recette, tr$depart, tr$arrivee), {
      cas <- ROLES_622[[recette]]
      e <- character(0)
      for (k in names(cas$ids)) {
        if (recette == "stocks" && tr$arrivee == "rachat" && k == "id_tete") next
        x <- construire_table(cas$donnees, c(cas$ids[[k]], cas$roles), plan_622(recette, tr))
        textes <- enc2utf8(unlist(rapply(x$etapes, function(v) v, classes = "character", how = "unlist")))
        cite <- any(grepl(enc2utf8("relevé tetes_multi_contrats de l'étape donnees"), textes, fixed = TRUE))
        r <- x$etapes$donnees$diagnostics$releves
        if (!cite) e <- c(e, paste(k, ": aucune citation"))
        else if (!("tetes_multi_contrats" %in% names(r))) e <- c(e, paste(k, ": relevé absent"))
        else if (!identical(r[["tetes_multi_contrats"]], unname(ATTENDU_622[[recette]][k])))
          e <- c(e, paste(k, ": valeur", format(r[["tetes_multi_contrats"]])))
      }
      if (length(e)) paste(e, collapse = " ; ") else TRUE
    })
  })
