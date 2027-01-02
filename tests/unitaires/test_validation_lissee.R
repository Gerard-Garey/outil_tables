# -----------------------------------------------------------------------------
#  tests/unitaires/test_validation_lissee.R : relation `lissee` de l'étape
#  `validation`, validation de la table lissée de la construction (issue
#  #224, commit (2b) de B19 ; corps de #224, option L-b, décisions D1 à D13
#  du mainteneur du 11/11/2026, M413 ; spécification de forme (0')(b)
#  d'actuary-approfondi, commentaire 6799594124 ; ADR 0017, points 1.5, 3.4,
#  5, 10.2, 12 et 15)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : constantes, catalogue, motifs, modules,
#    messages et details des refus, états, structure des paramètres, mentions
#    du rapport ;
#  - identité mathématique : ddl = n - somme des nu_s quand toute cellule
#    pondérée par le lissage est retenue, n - (somme des nu_s - h_ii) quand
#    la cellule (H, 50) pondérée n'est pas retenue (E^c = 0 ; ADR 0017,
#    point 5.5, M417) (critère C1, 1e-12 en relatif), SMR sous pondération exposition (identité de conservation
#    somme E^i g = somme D, critère C1) ;
#  - identité exacte : attendus A = E^c (-ln(1 - g)) recalculés sur la table
#    lissée, p asymptotiques par pchisq(), ddl effectifs recopiés de l'étape
#    lissage, appel sous independante indépendant des arguments de la
#    relation lissee.
#  Jeux : agrégats écrits à la main (aucune graine) ; jeu en lignes simulé
#  pour importance_exclusions (graine 22011204, plage de la porteuse B19,
#  k = 0, M416). Graine du plan 22011205 (étape aléatoire, aucun tirage sous
#  lissee). Le critère C1 sous (b) (SMR = 1 à 1e-10) est dans
#  tests/unitaires/test_lissage_poisson.R (#225).
# -----------------------------------------------------------------------------

D_ <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
erreur_programmation <- function(expr) {
  e <- tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r, error = function(e) e)
  !is.null(e) && !inherits(e, "refus_tablexp") && grepl("erreur de programmation", conditionMessage(e), fixed = TRUE)
}
# Refus attendu : module, motif, message (NULL : non comparé), details
# (NULL : non comparés) ; TRUE ou le texte de l'écart.
controle <- function(r, module, motif, message = NULL, details = NULL) {
  if (is.null(r)) return("aucun refus levé")
  if (!identical(r$module, module)) return(sprintf("module « %s »", r$module))
  if (!identical(r$motif, motif)) return(sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  if (!is.null(message) && !identical(conditionMessage(r), message)) return(sprintf("message « %s »", conditionMessage(r)))
  if (!is.null(details) && !identical(r$details, details)) return("details différents")
  TRUE
}
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], unlist(l[!k]), collapse = " ; ") }
valeur <- function(s, cle) s$valeur[match(cle, paste(s$statistique, s$grandeur, sep = "/"))]
etat_de <- function(s, cle) s$etat[match(cle, paste(s$statistique, s$grandeur, sep = "/"))]
# Ddl total < 1 sous lissee (#241 ; ADR 0017, annotation du 28/12/2026, (b)) :
# les 14 grandeurs non produites (littéral de la spécification, § 2.3) et
# celles qui restent produites.
NP_241 <- c("khi2_pearson/p_asymptotique", "deviance/p_asymptotique",
            paste0("signes/", c("statistique", "p_asymptotique", "p_exacte")),
            paste0("runs/", c("esperance", "variance", "statistique", "p_asymptotique", "p_exacte")),
            paste0("wilcoxon/", c("variance", "statistique", "p_asymptotique", "p_exacte")))
PRODUITES_241 <- c("khi2_pearson/statistique", "khi2_pearson/ddl", "deviance/statistique", "deviance/ddl",
                   paste0("signes/", c("positifs", "negatifs", "nuls", "effectif")), "runs/sequences", "runs/runs",
                   paste0("wilcoxon/", c("effectif", "nuls", "groupes_ex_aequo", "w_plus")))
MC_241 <- as.vector(outer(c("khi2_pearson", "deviance", "signes", "runs", "wilcoxon"),
                          c("p_monte_carlo", "erreur_monte_carlo"), paste, sep = "/"))
# Signes et Wilcoxon : aucune p après ajustement, quel que soit le ddl (#650) ;
# l'état contraint_par_lissage l'emporte sous un ddl < 1.
NE_650 <- grep("^(signes|wilcoxon)/", NP_241, value = TRUE)
# Le statut de chaque ligne `cles` contient l'état qu'elle porte (#650, T9).
statut_dit_etat <- function(s, cles) {
  k <- match(cles, paste(s$statistique, s$grandeur, sep = "/"))
  all(mapply(grepl, s$etat[k], s$statut[k], MoreArgs = list(fixed = TRUE)))
}
# TRUE si aucune p des cinq tests n'est produite, et elles seules.
sans_p_241 <- function(s) {
  length(NP_241) == 14L && all(is.na(valeur(s, NP_241))) && all(etat_de(s, NP_241) == "contraint_par_lissage") &&
    identical(etat_de(s, "signes/esperance_positifs_h0"), "produite") && !is.na(valeur(s, "signes/esperance_positifs_h0")) &&
    statut_dit_etat(s, NP_241[-(1:2)]) && !anyNA(valeur(s, PRODUITES_241)) && all(etat_de(s, PRODUITES_241) == "produite") &&
    all(etat_de(s, MC_241) == "non_etabli_sous_lissage")
}

# --- jeu agrégats écrit à la main et plans ----------------------------------------

AGES <- 40:60
EH <- round(1000 * exp(-0.01 * (AGES - 40)), 3)
DH <- round(EH * 0.002 * exp(0.08 * (AGES - 40)))
# Exposition centrale voisine de E^i - D / 2 (forme usuelle), décès des
# femmes à 60 % de ceux des hommes.
JEU <- local({
  dh <- c(DH, round(DH * 0.6)); ei <- c(EH, EH * 1.1)
  data.frame(sexe = rep(c("H", "F"), each = length(AGES)), age = as.double(c(AGES, AGES)), evenements = as.double(dh),
             exposition_initiale = ei, exposition_centrale = ei - dh / 2, stringsAsFactors = FALSE)
})
ROLES <- c(sexe = "sexe", age = "age", evenements = "evenements", exposition_initiale = "exposition_initiale",
           exposition_centrale = "exposition_centrale")
LISSAGE <- list(methode = "wh_quadratique", plage_ages = c(40, 60), ordre_difference = 2, critere_lissage = "declare",
                ponderation = "exposition", parametre_lissage = 100)
VAL <- list(relation_table = "lissee", plage_ages = c(40, 60), tranches_age = c(40, 50), niveau = 0.95,
            replications = 99)
plan_l <- function(lissage = LISSAGE, val = VAL, positionnement = NULL) {
  etapes <- list(donnees = list(exclusions = character(0)),
                 exposition = list(convention = "dernier_anniversaire", par_annee = FALSE),
                 brut = list(estimateurs = "binomial", niveau = 0.95))
  if (!is.null(lissage)) etapes$lissage <- lissage
  if (!is.null(positionnement)) etapes$positionnement <- positionnement
  etapes$validation <- val
  list(transition = list(depart = "vivant", arrivee = "deces"),
       periode = list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), delai_declaration = 0,
       segmentation = "sexe", graine = 22011205L,
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
       etapes = etapes)
}
avec <- function(...) { l <- VAL; v <- list(...); for (n in names(v)) l[n] <- list(v[[n]]); l }
rv <- function(...) refus_de(valider_plan(plan_l(...)))
X <- construire_table(JEU, ROLES, plan_l())
V <- X$etapes$validation
L <- X$etapes$lissage
ST <- V$resultat$statistiques
CV <- V$resultat$cellules

# --- A. Constantes, statuts et catalogue (valeur calculée à la main) -----------------

verifier("A RELATIONS_TABLE : lissee = NA_integer_, après les trois relations existantes, vecteur integer (ADR 0017, point 5.1 ; positionnee = NA_integer_, lu du positionnement, #588, P2)",
         identical(tablexp:::RELATIONS_TABLE,
                   c(independante = 0L, ajustee_hors_outil = NA_integer_, positionnee = NA_integer_, lissee = NA_integer_)))
verifier("A états nouveaux à la fin : contraint_par_lissage puis non_etabli_sous_lissage (ETATS_GRANDEUR_VALIDATION, ETATS_SOUS_GROUPES_VALIDATION), suivis de non_etabli_sous_positionnement (#588, G3), puis des états d'une construction pondérée (#633)", {
  g <- tablexp:::ETATS_GRANDEUR_VALIDATION; s <- tablexp:::ETATS_SOUS_GROUPES_VALIDATION
  identical(utils::tail(g, 5L), c("contraint_par_positionnement", "contraint_par_lissage", "non_etabli_sous_lissage",
                                  "non_etabli_sous_positionnement", "non_calcule_sous_ponderation")) &&
    identical(utils::tail(s, 6L), c("convolution_au_dela_n_max", "contraint_par_lissage", "non_etabli_sous_lissage",
                                    "non_etabli_sous_positionnement", "non_calcule_sous_ponderation",
                                    "tests_non_calcules_sous_ponderation"))
})
# Éléments tete des jeux de la relation lissee (#460 : un jeu par porteur de
# l'état de départ, élément tete inchangé ; élément contrat contrôlé dans
# tests/unitaires/test_vocabulaire_transition.R).
SVL_TETE <- tablexp:::selon_etat_de(tablexp:::STATUTS_VALIDATION_LISSEE_PAR_ETAT_DE, "tete")
HVL_TETE <- tablexp:::selon_etat_de(tablexp:::HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE, "tete")
verifier("A élément tete de STATUTS_VALIDATION_LISSEE_PAR_ETAT_DE : mêmes (statistique, grandeur, sous_h0) que l'élément tete de STATUTS_VALIDATION_PAR_ETAT_DE ; textes de la spécification (ddl n - somme des leviers retenus, M417 ; p asymptotiques, Monte-Carlo, SMR, signes, suites et Wilcoxon après ajustement (#650), sous-groupes S5) ; statuts_validation(\"lissee\")", {
  a <- tablexp:::selon_etat_de(tablexp:::STATUTS_VALIDATION_PAR_ETAT_DE, "tete"); b <- SVL_TETE
  k <- function(s, g) b$statut[b$statistique == s & b$grandeur == g]
  insuffisant <- " ; si n - somme des leviers retenus < 1 : non produit (état contraint_par_lissage)"
  ne <- paste("non produit : A_c dépend des décès observés par le lissage, aucune loi de D_c sous une hypothèse nulle",
              "n'est établie ; état non_etabli_sous_lissage")
  limite <- c(khi2_pearson = paste(" ; constats de simulation du projet : quand des attendus A_c sont très faibles, cette p est souvent",
                                   "trop petite pour une table juste, et le test voit mal une table fausse"),
              deviance = paste(" ; constats de simulation du projet : quand beaucoup d'attendus A_c sont très faibles, cette p est trop",
                               "grande et le test ne signale presque plus rien, que la table soit juste ou fausse ; quand les cellules",
                               "les plus âgées ne comptent que quelques unités d'observation, elle est un peu trop souvent petite pour",
                               "une table juste"))
  corps <- function(s) sub(limite[[s]], "", k(s, "p_asymptotique"), fixed = TRUE)
  tous(list(
    lignes = identical(a[c("statistique", "grandeur", "sous_h0")], b[c("statistique", "grandeur", "sous_h0")]),
    statuts = identical(tablexp:::statuts_validation("lissee", etat_de = "tete", methode_positionnement = NULL), b),
    ddl = all(vapply(c("khi2_pearson", "deviance"), function(s) startsWith(k(s, "ddl"), paste(
      "n - somme sur les cellules retenues des éléments diagonaux de la matrice de lissage (leviers, colonne levier de",
      "la table lissée ; = n - somme des nu_s quand toute cellule pondérée par le lissage est retenue, en arithmétique",
      "exacte seulement : dans un segment qui interpole, ddl_effectifs reste la trace calculée en flottant,",
      "ddl_effectifs_retenus est posé exactement) : n cellules")),
      NA)),
    # Corps commun à X2 et G2, une fois retirée la limite propre à chacun
    # (#667, spécification, § 16.4).
    p_asym_limites = k("khi2_pearson", "p_asymptotique") != k("deviance", "p_asymptotique") &&
      identical(k("khi2_pearson", "p_asymptotique"), paste0(corps("khi2_pearson"), limite[["khi2_pearson"]])) &&
      identical(k("deviance", "p_asymptotique"), paste0(corps("deviance"), limite[["deviance"]])),
    p_asym = identical(corps("khi2_pearson"), corps("deviance")) &&
      startsWith(corps("deviance"), paste("approximation non établie : loi du khi-deux à n - somme des",
                                                        "leviers des cellules retenues degrés de liberté")) &&
      endsWith(corps("deviance"), paste("contraint_par_lissage), en particulier quand chaque segment",
                                                      "interpole avec toutes ses cellules retenues pondérées (ddl = 0",
                                                      "exactement) ; sous ce seuil, la table laisse aux données moins",
                                                      "d'un degré de liberté, et cette p tend vers 0 avec le ddl, même",
                                                      "quand la table est juste")) &&
      grepl(paste("le niveau réel du test fondé sur cette p n'est pas établi en général ; approximation non garantie",
                  "quand des attendus A_c sont petits ; si ce ddl < 1 : non produite (état contraint_par_lissage),"),
            corps("deviance"), fixed = TRUE),
    sans_constat = !any(grepl("documenté", b$statut, fixed = TRUE)),
    ddl_interpolation = all(vapply(c("khi2_pearson", "deviance"), function(s) grepl(paste(
      "contribution d'un segment (qui compte exactement d_s cellules pondérées (colonne ponderee de la table",
      "construite), d_s dimension de l'espace non pénalisé du lissage (etapes/lissage/resultat/segments/dimension_non_penalisee, égale à l'ordre des différences z",
      "sous Whittaker-Henderson, cas normal comme Poisson), d_s >= 1 ; le lissage y interpole, chaque levier",
      "pondéré vaut 1 en arithmétique exacte) posée au nombre exact de ses cellules retenues de poids nul, 0 quand",
      "toutes sont pondérées ; ddl_effectifs_retenus = nombre de ses cellules retenues pondérées, interpolation_exacte",
      "vrai ;"), k(s, "ddl"), fixed = TRUE), NA)),
    mc = all(grepl("aucune réplication sous la relation lissee", b$statut[b$grandeur %in% c("p_monte_carlo",
                                                                                            "erreur_monte_carlo")],
                   fixed = TRUE)) && sum(b$grandeur %in% c("p_monte_carlo", "erreur_monte_carlo")) == 10L,
    ne = identical(c(k("residus", "esperance_au_dela_2"), k("residus", "esperance_au_dela_3"),
                     k("khi2_pearson", "variance_h0"), b$statut[b$statistique == "fluctuation"]), rep(ne, 7L)),
    smr = identical(k("smr", "p_centrale"), "non produit : table lissée ajustée sur ces décès ; état contraint_par_lissage") &&
      startsWith(k("smr", "smr"), "descriptif : O / A ; égal à 1 par construction sous wh_poisson"),
    # Textes de la spécification du 01/01/2027, § 9.4 (#650).
    signes = all(vapply(c("statistique", "p_asymptotique", "p_exacte"), function(g) identical(k("signes", g), paste(
      "non produite : la table est ajustée sur ces observations ; la loi « une chance sur deux » rejette une table juste",
      "quand des attendus sont très faibles, et la loi calculée sur les attendus ne rejette presque jamais, que la table",
      "soit juste ou non (constats de simulation du projet) ; lire positifs et esperance_positifs_h0, et le test des",
      "suites ; état non_etabli_sous_lissage ; si n - somme des leviers retenus < 1 : état contraint_par_lissage")), NA)),
    esperance_positifs = identical(k("signes", "esperance_positifs_h0"), paste(
      "descriptif : somme sur C+ de P(X_c - A_c > 1e-10 A_c), X_c de loi de Poisson de moyenne A_c, attendus tenus pour",
      "connus ; à comparer à positifs ; très inférieure à la moitié des cellules quand beaucoup d'attendus sont faibles")),
    wilcoxon = all(vapply(c("variance", "statistique", "p_asymptotique", "p_exacte"), function(g) identical(k("wilcoxon", g), paste(
      "non produite : la table est ajustée sur ces observations ; l'hypothèse de différences symétriques rejette une table",
      "juste quand des attendus sont très faibles, et le test ne rejette presque jamais sinon (constats de simulation du",
      "projet) ; état non_etabli_sous_lissage ; si n - somme des leviers retenus < 1 : état contraint_par_lissage")), NA)),
    runs_moments = all(vapply(c("esperance", "variance"), function(g) identical(k("runs", g), paste0(
      "moments de la loi de runs/p_exacte, somme sur les séquences : résultat exact pour des attendus connus d'avance, ",
      "approximation ici, la table étant ajustée sur ces observations", insuffisant)), NA)),
    runs_asymptotique = all(vapply(c("statistique", "p_asymptotique"), function(g) identical(k("runs", g), paste0(
      "asymptotique pour des attendus connus d'avance : (R - esperance) / sqrt(variance), loi normale centrée réduite, ",
      "queue inférieure ; approximation ici, la table étant ajustée sur ces observations ; état variance_nulle (NA) ",
      "quand R est certain", insuffisant)), NA)),
    runs_exacte = identical(k("runs", "p_exacte"), paste0(
      "P(R <= r), conditionnellement à (n+, n-) par séquence, signes indépendants de probabilité P(X_c > A_c), X_c de loi ",
      "de Poisson de moyenne A_c : loi exacte pour des attendus connus d'avance (récurrence sur les cellules, convolution ",
      "par séquence, arithmétique flottante) ; elle redonne la loi des ordres équiprobables quand ces probabilités sont ",
      "égales ; approximation ici, la table étant ajustée sur ces observations : niveau non établi, inférieur à alpha ",
      "dans les constats de simulation du projet ; peu puissante, et presque sans puissance quand l'ajustement est ",
      "souple ; produite si la somme des n est au plus N_MAX_RUNS_EXACT", insuffisant)),
    mu_lis = grepl("mu_lis = -ln(1 - g)", k("r2", "valeur"), fixed = TRUE) &&
      grepl("q_lis = g", k("distance_probabilites", "valeur"), fixed = TRUE),
    s5 = all(vapply(c("bornes_exactes", "p_valeurs", "p_valeurs_asymptotiques"), function(g)
      startsWith(k("sous_groupes", g), "relation lissee : non produites,") && !grepl(" p ", k("sous_groupes", g), fixed = TRUE),
      NA)),
    attribution = !any(grepl("Liddell|Garwood|Byar|Wilson|Hilferty|Clopper|Biessy", b$statut))))
})
verifier("A STATUTS_VALIDATION_LISSEE_PAR_ETAT_DE et HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE (deux éléments, #460) : tout texte non ASCII marqué UTF-8 (texte_moteur()), quelle que soit la locale d'installation", {
  s <- unlist(lapply(tablexp:::STATUTS_VALIDATION_LISSEE_PAR_ETAT_DE, `[[`, "statut"), use.names = FALSE)
  s <- c(s[grepl("[^\001-\177]", s, useBytes = TRUE)], unlist(tablexp:::HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE,
                                                             use.names = FALSE))
  length(s) > 1L && all(Encoding(s) == "UTF-8") && all(validUTF8(s))
})
verifier("A HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE : sous tete et contrat, suites jugées sur les attendus, aucune p des signes ni de Wilcoxon (#650), aucune p sous un ddl < 1 (#241 ; littéral de la spécification du 01/01/2027, § 16.3)",
         all(vapply(tablexp:::HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE, endsWith, NA, paste(
           "et les p des suites, attendus tenus pour connus d'avance, au statut d'approximation non établie ; aucune p des",
           "signes ni de Wilcoxon ; aucune p n'est produite si n - somme des leviers des cellules retenues < 1 (état contraint_par_lissage) ; unités d'observation",
           "indépendantes ; cellule [x, x+1) de la convention dernier_anniversaire."))))
verifier("A chaque élément de HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE égal à la mention validation_h0_lissee de l'élément de même etat_de de MENTIONS_RAPPORT_PAR_ETAT_DE (copie de R/rapport.R ; élément contrat, #479) ; élément tete égal à MENTIONS_RAPPORT",
         identical(HVL_TETE, unname(tablexp:::MENTIONS_RAPPORT[["validation_h0_lissee"]])) &&
           all(vapply(tablexp:::ETATS_DE_MENTION, function(e)
             identical(tablexp:::selon_etat_de(tablexp:::HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE, e),
                       unname(tablexp:::selon_etat_de(tablexp:::MENTIONS_RAPPORT_PAR_ETAT_DE, e)[["validation_h0_lissee"]])), NA)))
verifier("A PARAMETRES_ETAPES$validation : table_reference conditionnel à relation_table (independante, ajustee_hors_outil, positionnee) ; autres paramètres sans condition ; domaine de relation_table cite lissee (ADR 0017, point 3.4)", {
  t <- tablexp:::PARAMETRES_ETAPES$validation
  identical(t$selon, c("relation_table", NA, NA, NA, NA, NA)) &&
    identical(t$valeurs[[1L]], c("independante", "ajustee_hors_outil", "positionnee")) &&
    all(lengths(t$valeurs[-1L]) == 0L) && grepl("lissee", t$domaine[t$parametre == "relation_table"], fixed = TRUE)
})

# --- B. Refus de valider_plan(), chacun levé seul -----------------------------------

verifier("B table_reference sous lissee : parametre_inattendu (module construire_table), message exact (« a », « b » ou « c »), details", controle(
  rv(val = c(list(table_reference = "tv"), VAL)), "construire_table", "parametre_inattendu",
  paste("Étape « validation » : paramètre(s) « table_reference » sans objet sous relation_table = « lissee » (employé(s)",
        "sous relation_table = « independante », « ajustee_hors_outil » ou « positionnee ») ; un paramètre sans effet",
        "n'est pas admis dans le plan."),
  list(etape = "validation", parametre = "table_reference", gouvernant = "relation_table", valeur = "lissee")))
verifier("B table_reference absent sous independante : parametre_manquant conditionnel, message exact, details", controle(
  rv(lissage = NULL, val = avec(relation_table = "independante")), "construire_table", "parametre_manquant",
  paste("Étape « validation » : paramètre(s) requis absent(s) « table_reference » sous relation_table = « independante »",
        "(aucun défaut implicite)."),
  list(etape = "validation", parametre = "table_reference", gouvernant = "relation_table", valeur = "independante")))
verifier("B relation_table invalide : relation_table_invalide avant la présence et la forme de table_reference ; message cite les quatre relations", {
  m <- paste("La relation entre la table et les observations (relation_table) doit être une chaîne unique, sans",
             "attribut, prise dans « independante », « ajustee_hors_outil », « positionnee », « lissee », sans défaut",
             "(ADR 0015, point 7.1).")
  tous(list(sans = controle(rv(val = avec(relation_table = "lisse")), "validation", "relation_table_invalide", m,
                            list(relation_table = "lisse")),
            cle = controle(rv(val = c(list(table_reference = 1), avec(relation_table = "lisse"))), "validation",
                           "relation_table_invalide")))
})
verifier("B lissage_absent (module validation) : relation lissee sans étape lissage, message exact, details", controle(
  rv(lissage = NULL), "validation", "lissage_absent",
  paste("La relation « lissee » valide la table lissée de cette construction : l'étape lissage doit figurer au plan",
        "(avant l'étape validation)."),
  list(relation_table = "lissee")))
verifier("B plage_ages_differente_lissage (module validation) : message exact, details", controle(
  rv(val = avec(plage_ages = c(45, 60), tranches_age = 45)), "validation", "plage_ages_differente_lissage",
  paste("Relation « lissee » : la plage d'âges de la validation (45 à 60) doit être celle du lissage (40 à 60) : les",
        "degrés de liberté effectifs sont ceux du lissage sur ses cellules (les tranches d'âge restent libres)."),
  list(plage_ages = c(45, 60), plage_ages_lissage = c(40, 60))))
verifier("B controler_parametres_validation() en appel direct : table_reference absent admis (missing()), forme contrôlée s'il est passé", {
  cpv <- tablexp:::controler_parametres_validation
  is.null(refus_de(cpv(relation_table = "lissee", plage_ages = c(40, 60), tranches_age = 40, niveau = 0.95,
                       replications = 9, positionnement = NULL, lissage = LISSAGE))) &&
    isTRUE(controle(refus_de(cpv(1, "independante", c(40, 60), 40, 0.95, 9, NULL)), "validation", "cle_table_invalide"))
})
verifier("B controler_parametres_validation() en appel direct (C-1 d'actuary, m2 de l'audit) : lissage omis (défaut NULL) admis hors lissee, refus lissage_absent sous lissee ; table_reference omis sous positionnee : erreur de programmation préfixée, jamais une erreur R générique", {
  cpv <- tablexp:::controler_parametres_validation
  pos <- list(methode = "smr", table_reference = "tv", plage_ages = c(40, 60), niveau = 0.95)
  e <- tryCatch({ cpv(relation_table = "positionnee", plage_ages = c(40, 60), tranches_age = 40, niveau = 0.95,
                      replications = 9, positionnement = pos); NULL }, error = function(e) e)
  tous(list(
    independante = isTRUE(cpv("tv", "independante", c(40, 60), 40, 0.95, 9, NULL)),
    lissee = controle(refus_de(cpv(relation_table = "lissee", plage_ages = c(40, 60), tranches_age = 40, niveau = 0.95,
                                   replications = 9, positionnement = NULL)), "validation", "lissage_absent"),
    positionnee = !is.null(e) && !inherits(e, "refus_tablexp") &&
      startsWith(conditionMessage(e), "controler_parametres_validation() : ") &&
      grepl("erreur de programmation", conditionMessage(e), fixed = TRUE),
    positionnee_avec = isTRUE(cpv("tv", "positionnee", c(40, 60), 40, 0.95, 9, pos))))
})

verifier("B controler_parametres_validation() en appel direct (#240) : positionnement omis (défaut NULL) sous positionnee : refus positionnement_absent (message exact, details), jamais une erreur R générique ; omis sous independante : TRUE", {
  cpv <- tablexp:::controler_parametres_validation
  r <- tryCatch({ cpv("tv", "positionnee", c(40, 60), 40, 0.95, 9); NULL }, error = function(e) e)
  tous(list(
    classe = inherits(r, "refus_tablexp"),
    refus = controle(r, "validation", "positionnement_absent",
                     paste("La relation « positionnee » valide la table positionnée de cette construction : l'étape",
                           "positionnement doit figurer au plan (avant l'étape validation)."),
                     list(relation_table = "positionnee")),
    independante = isTRUE(cpv("tv", "independante", c(40, 60), 40, 0.95, 9))))
})

# --- C. Étape validation sous lissee ------------------------------------------------

verifier("C parametres : table_reference et table_nom absents ; parametres_estimes NA_integer_ ; ddl_effectifs (clés, ddl_effectifs double recopiés de l'étape lissage, ddl_effectifs_retenus double, identical() à ddl_effectifs, toute cellule étant retenue, interpolation_exacte FALSE par segment, #239) ; appariement_sexe par_segment ; hypothèse nulle propre (valeur calculée à la main, identité exacte)", {
  p <- V$parametres
  seg <- L$resultat$segments
  tous(list(
    noms = identical(names(p), c("relation_table", "parametres_estimes", "ddl_effectifs", "plage_ages", "tranches_age",
                                 "niveau", "replications", "convention", "appariement_sexe", "n_max_wilcoxon_exact",
                                 "n_max_runs_exact", "seuil_attendus_regroupement", "hypothese_nulle", "reference_methode", "statuts_sous_groupes")),
    pe = identical(p$parametres_estimes, NA_integer_),
    ddl = identical(p$ddl_effectifs, data.frame(sexe = seg$sexe, ddl_effectifs = seg$ddl_effectifs,
                                                ddl_effectifs_retenus = seg$ddl_effectifs,
                                                interpolation_exacte = c(FALSE, FALSE), stringsAsFactors = FALSE)) &&
      is.double(p$ddl_effectifs$ddl_effectifs) && all(CV$etat == "retenue"),
    sexe = identical(p$appariement_sexe, "par_segment"),
    h0 = identical(p$hypothese_nulle, HVL_TETE),
    sg = identical(p$statuts_sous_groupes$statut,
                   SVL_TETE$statut[SVL_TETE$statistique == "sous_groupes"])))
})
verifier("C1 ddl = n - somme des nu_s, à 1e-12 près en relatif, en double, contre la somme des ddl effectifs du résultat de lissage, toute cellule pondérée étant retenue (identité mathématique) ; ddl_effectifs_retenus == ddl_effectifs", {
  n <- sum(CV$etat == "retenue")
  att <- n - sum(L$resultat$segments$ddl_effectifs)
  tous(list(x2 = proche(valeur(ST, "khi2_pearson/ddl"), att, rel = 1e-12, abs = 0),
            g2 = proche(valeur(ST, "deviance/ddl"), att, rel = 1e-12, abs = 0),
            non_entier = valeur(ST, "deviance/ddl") != round(valeur(ST, "deviance/ddl")),
            retenus = all(V$parametres$ddl_effectifs$ddl_effectifs_retenus == V$parametres$ddl_effectifs$ddl_effectifs)))
})
# Cas limite de la recette agregats (ADR 0017, point 5.5, M417) : (H, 50)
# pondérée par le lissage (E^i > 0, D = 0) mais non retenue par la
# validation (E^c = 0, état sans_exposition).
local({
  j <- JEU; k <- j$sexe == "H" & j$age == 50
  j$evenements[k] <- 0; j$exposition_centrale[k] <- 0
  x <- construire_table(j, ROLES, plan_l())
  st <- x$etapes$validation$resultat$statistiques
  cv <- x$etapes$validation$resultat$cellules
  tl <- x$etapes$lissage$resultat$table_lissee
  sg <- x$etapes$lissage$resultat$segments
  de <- x$etapes$validation$parametres$ddl_effectifs
  i <- which(tl$sexe == "H" & tl$age == 50L)
  h <- tl$levier[i]
  verifier("C1 cas limite agregats, (H, 50) à E^c = 0, E^i > 0, D = 0 : cellule pondérée (observee, levier > 0) non retenue (sans_exposition) ; ddl = n - (somme des nu_s - h_ii) à 1e-12 près en relatif ; ddl_effectifs_retenus < ddl_effectifs pour H, égaux pour F (identité mathématique ; ADR 0017, point 5.5, M417)", {
    n <- sum(cv$etat == "retenue")
    att <- n - (sum(sg$ddl_effectifs) - h)
    tous(list(
      cellule = identical(tl$etat[i], "observee") && h > 0 && identical(cv$etat[i], "sans_exposition") && n == 41L,
      x2 = proche(valeur(st, "khi2_pearson/ddl"), att, rel = 1e-12, abs = 0),
      g2 = proche(valeur(st, "deviance/ddl"), att, rel = 1e-12, abs = 0),
      ancien = abs(valeur(st, "deviance/ddl") - (n - sum(sg$ddl_effectifs))) > 0.1,
      h = de$ddl_effectifs_retenus[de$sexe == "H"] < de$ddl_effectifs[de$sexe == "H"] &&
        proche(de$ddl_effectifs_retenus[de$sexe == "H"], de$ddl_effectifs[de$sexe == "H"] - h, rel = 1e-12, abs = 0),
      f = identical(de$ddl_effectifs_retenus[de$sexe == "F"], de$ddl_effectifs[de$sexe == "F"]),
      somme = identical(valeur(st, "deviance/ddl"), n - sum(de$ddl_effectifs_retenus))))
  })
})
# Interpolation exacte (#239) : exposition gardée aux seuls âges 40, x et 60
# (E^i = E^c = D = 0 ailleurs), z = 3 : chaque segment compte exactement z
# cellules pondérées, toutes retenues ; le lissage interpole, chaque levier
# vaut 1 en arithmétique exacte et ddl = 0 (avant #239 : ddl calculé entre
# -3,7e-12 et 4e-12, p publiée jusqu'à 4,25e-11, état produite, pour 12 des
# 25 configurations). Détection par la structure, sans tolérance.
local({
  L3 <- modifyList(LISSAGE, list(ordre_difference = 3))
  garder <- function(j, g) { j$evenements[!g] <- 0; j$exposition_initiale[!g] <- 0; j$exposition_centrale[!g] <- 0; j }
  ddl_p <- function(x) {
    st <- x$etapes$validation$resultat$statistiques
    cles <- c("khi2_pearson/ddl", "deviance/ddl", "khi2_pearson/p_asymptotique", "deviance/p_asymptotique")
    list(valeur = valeur(st, cles), etat = etat_de(st, cles[3:4]), sans_p = sans_p_241(st), de = x$etapes$validation$parametres$ddl_effectifs)
  }
  verifier("C interpolation exacte (#239), 25 configurations (âge milieu 45, 48, 50, 53, 55 x h = 1, 10, 1e3, 1e5, 1e6 ; z = 3 ; trois cellules pondérées, toutes retenues, par segment) : ddl de X2 et G2 identical() à 0, p asymptotiques NA, état contraint_par_lissage, de même que les p des signes, des suites et de Wilcoxon (#241), interpolation_exacte TRUE et ddl_effectifs_retenus identical() à 3 par segment (identité exacte)", {
    r <- unlist(lapply(c(45, 48, 50, 53, 55), function(mid) vapply(c(1, 10, 1e3, 1e5, 1e6), function(h) {
      x <- construire_table(garder(JEU, JEU$age %in% c(40, mid, 60)), ROLES,
                            plan_l(lissage = modifyList(L3, list(parametre_lissage = h))))
      d <- ddl_p(x)
      identical(d$valeur[1:2], c(0, 0)) && all(is.na(d$valeur[3:4])) &&
        identical(d$etat, c("contraint_par_lissage", "contraint_par_lissage")) && d$sans_p &&
        identical(d$de$interpolation_exacte, c(TRUE, TRUE)) && identical(d$de$ddl_effectifs_retenus, c(3, 3))
    }, NA)))
    length(r) == 25L && all(r)
  })
  verifier("C interpolation exacte (#239), z = 2 (âges 40 et 60 ; h = 1, 1e3, 1e6) et z = 4 (âges 40, 45, 52, 60 ; h = 1e3) : ddl de X2 et G2 identical() à 0, p NA, état contraint_par_lissage, interpolation_exacte TRUE, ddl_effectifs_retenus identical() à z par segment (z transmis par construire_table() ; m3 de l'audit) (identité exacte)", {
    cas <- c(lapply(c(1, 1e3, 1e6), function(h) list(z = 2, ages = c(40, 60), h = h)),
             list(list(z = 4, ages = c(40, 45, 52, 60), h = 1e3)))
    r <- vapply(cas, function(cc) {
      x <- construire_table(garder(JEU, JEU$age %in% cc$ages), ROLES,
                            plan_l(lissage = modifyList(LISSAGE, list(ordre_difference = cc$z, parametre_lissage = cc$h))))
      d <- ddl_p(x)
      identical(d$valeur[1:2], c(0, 0)) && all(is.na(d$valeur[3:4])) &&
        identical(d$etat, c("contraint_par_lissage", "contraint_par_lissage")) && d$sans_p &&
        identical(d$de$interpolation_exacte, c(TRUE, TRUE)) && identical(d$de$ddl_effectifs_retenus, c(cc$z, cc$z))
    }, NA)
    all(r)
  })
  verifier("C interpolation exacte (#239), mélange : segment H dégénéré (âges 40, 48, 60 ; h = 1e6), segment F complet : interpolation_exacte (F, H) = (FALSE, TRUE), ddl_effectifs_retenus de H identical() à 3, de F identical() à la somme des leviers retenus ; ddl identical() à n - somme des ddl_effectifs_retenus, > 0 ; p produites (identité exacte)", {
    x <- construire_table(garder(JEU, JEU$sexe == "F" | JEU$age %in% c(40, 48, 60)), ROLES,
                          plan_l(lissage = modifyList(L3, list(parametre_lissage = 1e6))))
    d <- ddl_p(x)
    tl <- x$etapes$lissage$resultat$table_lissee
    ret <- x$etapes$validation$resultat$cellules$etat == "retenue"
    n <- sum(ret)
    tous(list(
      interp = identical(d$de$sexe, c("F", "H")) && identical(d$de$interpolation_exacte, c(FALSE, TRUE)),
      h = identical(d$de$ddl_effectifs_retenus[2L], 3),
      f = identical(d$de$ddl_effectifs_retenus[1L], sum(tl$levier[ret & tl$sexe == "F"])),
      ddl = identical(d$valeur[1:2], rep(n - sum(d$de$ddl_effectifs_retenus), 2L)) && d$valeur[1L] > 0,
      p = identical(d$etat, c("produite", "produite")) && !anyNA(d$valeur[3:4])))
  })
  verifier("C interpolation exacte (#239) : z cellules pondérées et une cellule retenue de poids nul ((H, 50) : E^i = 0, E^c = 500, D = 0) ; interpolation_exacte TRUE pour F et H, ddl_effectifs_retenus identical() à (3, 3), contribution de H identical() à 1, ddl identical() à 1 (entier), p produites (identité exacte)", {
    j <- garder(JEU, JEU$age %in% c(40, 48, 60))
    k <- j$sexe == "H" & j$age == 50
    j$exposition_centrale[k] <- 500
    x <- construire_table(j, ROLES, plan_l(lissage = modifyList(L3, list(parametre_lissage = 1e6))))
    d <- ddl_p(x)
    cv <- x$etapes$validation$resultat$cellules
    tl <- x$etapes$lissage$resultat$table_lissee
    h <- cv$sexe == "H"
    tous(list(
      cellule = identical(cv$etat[h & cv$age == 50L], "retenue") && identical(tl$levier[h & tl$age == 50L], 0),
      interp = identical(d$de$sexe, c("F", "H")) && identical(d$de$interpolation_exacte, c(TRUE, TRUE)) &&
        identical(d$de$ddl_effectifs_retenus, c(3, 3)),
      contribution = identical(sum(cv$etat[h] == "retenue") - d$de$ddl_effectifs_retenus[2L], 1),
      ddl = identical(d$valeur[1:2], c(1, 1)),
      p = identical(d$etat, c("produite", "produite")) && !anyNA(d$valeur[3:4])))
  })
  verifier("C interpolation exacte (#239) : z cellules pondérées dont une non retenue ((H, 48) : E^c = 0, D > 0, état evenement_sans_exposition) ; interpolation_exacte TRUE pour H et F, ddl_effectifs_retenus identical() à (3, 2), ddl identical() à 0, p NA, état contraint_par_lissage (identité exacte)", {
    j <- garder(JEU, JEU$age %in% c(40, 48, 60))
    j$exposition_centrale[j$sexe == "H" & j$age == 48] <- 0
    x <- construire_table(j, ROLES, plan_l(lissage = modifyList(L3, list(parametre_lissage = 1e6))))
    d <- ddl_p(x)
    cv <- x$etapes$validation$resultat$cellules
    identical(cv$etat[cv$sexe == "H" & cv$age == 48L], "evenement_sans_exposition") &&
      identical(d$de$interpolation_exacte, c(TRUE, TRUE)) && identical(d$de$ddl_effectifs_retenus, c(3, 2)) &&
      identical(d$valeur[1:2], c(0, 0)) && all(is.na(d$valeur[3:4])) &&
      identical(d$etat, c("contraint_par_lissage", "contraint_par_lissage"))
  })
  verifier("C non-régression (#239), jeu de base et cas limite M417 (z = 2, plus de z cellules pondérées par segment) : interpolation_exacte FALSE, ddl_effectifs_retenus identical() à la somme des leviers des cellules retenues par segment, ddl identical() à n - leur somme (formule antérieure à #239, au bit près)", {
    j <- JEU; k <- j$sexe == "H" & j$age == 50
    j$evenements[k] <- 0; j$exposition_centrale[k] <- 0
    all(vapply(list(X, construire_table(j, ROLES, plan_l())), function(x) {
      d <- ddl_p(x)
      tl <- x$etapes$lissage$resultat$table_lissee
      ret <- x$etapes$validation$resultat$cellules$etat == "retenue"
      identical(d$de$interpolation_exacte, c(FALSE, FALSE)) &&
        identical(d$de$ddl_effectifs_retenus, vapply(d$de$sexe, function(s) sum(tl$levier[ret & tl$sexe == s]), 0,
                                                      USE.NAMES = FALSE)) &&
        identical(d$valeur[1:2], rep(sum(ret) - sum(d$de$ddl_effectifs_retenus), 2L))
    }, NA))
  })
  # Ddl voisin de 0 hors interpolation exacte (#241 ; M1259).
  j4 <- garder(JEU, JEU$age %in% c(40, 45, 52, 60))
  p4 <- plan_l(lissage = modifyList(L3, list(parametre_lissage = 1e-8)))
  x4 <- construire_table(j4, ROLES, p4)
  verifier("C ddl total < 1 (#241), cas de l'issue (âges 40, 45, 52, 60 ; z = 3 ; h = 1e-8) : aucun segment n'interpole, ddl dans (0, 1) ; les 14 grandeurs de la spécification NA, état contraint_par_lissage ; statistiques de X2 et G2, ddl, décomptes et w+ produits ; Monte-Carlo non_etabli_sous_lissage (littéral de la spécification, § 2.3)", {
    d <- ddl_p(x4)
    tous(list(ddl = d$valeur[1L] > 0 && d$valeur[1L] < 1 && identical(d$valeur[1L], d$valeur[2L]),
              interp = identical(d$de$interpolation_exacte, c(FALSE, FALSE)), sans_p = d$sans_p))
  })
  verifier("C ddl total < 1 (#241), cas de l'issue : le rejeu de la fiche redonne la table et les statistiques de la validation identical() (identité exacte)", {
    r <- rejouer_fiche(j4, x4$fiche)
    identical(r$construction$etapes$validation, x4$etapes$validation) && identical(r$construction$table, x4$table)
  })
  verifier("C ddl total autour de 1 (#241), 42 cellules, z = 3 : h = 1e-8 et 1e-3 (ddl < 1, aucun segment n'interpole) non produites ; h = 1e-2 (ddl > 1) produites : p de X2 et G2 identical() à pchisq(statistique, ddl), suites identical() à la loi sur les attendus des mêmes cellules (lois_runs_attendus()), signes et Wilcoxon non_etabli_sous_lissage (#650), esperance_positifs_h0 identical() à celle des mêmes cellules sous independante (identité exacte)", {
    x <- lapply(c(1e-8, 1e-3, 1e-2), function(h)
      construire_table(JEU, ROLES, plan_l(lissage = modifyList(L3, list(parametre_lissage = h)))))
    d <- lapply(x, ddl_p)
    s <- x[[3L]]$etapes$validation$resultat$statistiques
    v <- x[[3L]]$etapes$validation$resultat$cellules
    i <- tablexp:::statistiques_validation(v$evenements, v$exposition_centrale, v$qx_table, v$taux_table, v$attendus,
                                           v$etat, match(v$sexe, c("F", "H")), v$age, 0.95, "independante", 9, 1L,
                                           etat_de = "tete", methode_positionnement = NULL)$statistiques
    tous(list(ddl = d[[1L]]$valeur[1L] > 0 && d[[2L]]$valeur[1L] > 0.5 && d[[2L]]$valeur[1L] < 1 && d[[3L]]$valeur[1L] > 1,
              interp = !any(vapply(d, function(y) any(y$de$interpolation_exacte), NA)),
              sans_p = d[[1L]]$sans_p && d[[2L]]$sans_p,
              produites = all(etat_de(s, setdiff(NP_241, NE_650)) == "produite") && !anyNA(valeur(s, setdiff(NP_241, NE_650))),
              non_etablies = length(NE_650) == 7L && all(etat_de(s, NE_650) == "non_etabli_sous_lissage") && all(is.na(valeur(s, NE_650))),
              khi2 = identical(valeur(s, NP_241[1:2]),
                               stats::pchisq(valeur(s, c("khi2_pearson/statistique", "deviance/statistique")),
                                             d[[3L]]$valeur[1L], lower.tail = FALSE)),
              esperance = identical(valeur(s, "signes/esperance_positifs_h0"), valeur(i, "signes/esperance_positifs_h0")),
              suites = {
                l <- tablexp:::lois_runs_attendus(tablexp:::signe_residu(v$evenements - v$attendus, v$attendus), v$attendus,
                                                  match(v$sexe, c("F", "H")))
                m <- tablexp:::moments_lois_runs(l, valeur(s, "runs/runs")); z <- m$ecart / sqrt(m$variance)
                identical(valeur(s, paste0("runs/", c("esperance", "variance", "statistique", "p_asymptotique", "p_exacte"))),
                          c(m$esperance, m$variance, z, stats::pnorm(z),
                            sum(tablexp:::convoluer_lois_runs(l)[seq_len(valeur(s, "runs/runs") + 1)])))
              }))
  })
})
verifier("C p asymptotiques de X2 et G2 produites (état produite) bien que parametres_estimes soit NA : pchisq(statistique, n - somme des nu_s, queue supérieure) (identité exacte ; ADR 0017, point 5.1)", {
  ddl <- valeur(ST, "khi2_pearson/ddl")
  identical(V$parametres$parametres_estimes, NA_integer_) &&
    identical(etat_de(ST, c("khi2_pearson/p_asymptotique", "deviance/p_asymptotique")), c("produite", "produite")) &&
    identical(valeur(ST, "khi2_pearson/p_asymptotique"),
              stats::pchisq(valeur(ST, "khi2_pearson/statistique"), ddl, lower.tail = FALSE)) &&
    identical(valeur(ST, "deviance/p_asymptotique"),
              stats::pchisq(valeur(ST, "deviance/statistique"), ddl, lower.tail = FALSE))
})
verifier("C attendus : qx_table = g de la table lissée, taux_table = -log1p(-g), A = E^c (-log1p(-g)) (identité exacte ; règle unique, ADR 0017, point 1.3)", {
  tl <- L$resultat$table_lissee
  identical(CV$qx_table, tl$qx) && identical(CV$taux_table, -log1p(-tl$qx)) &&
    identical(CV$attendus, CV$exposition_centrale * -log1p(-tl$qx)) && identical(CV[c("sexe", "age")], tl[c("sexe", "age")])
})
verifier("C états : bornes, p et racine cubique du SMR contraint_par_lissage ; espérances, variance_h0, fluctuation, p et erreurs de Monte-Carlo, signes et Wilcoxon (#650) non_etabli_sous_lissage ; signes/esperance_positifs_h0 produite, somme des P(X_c > A_c) ; colonnes fluctuation_* NA ; aucun tirage", {
  smr_h0 <- paste0("smr/", c("borne_inf_exacte", "borne_sup_exacte", "p_inferieure", "p_superieure", "p_centrale",
                             "z_racine_cubique", "p_racine_cubique"))
  mc <- c("p_monte_carlo", "erreur_monte_carlo")
  ne <- c("residus/esperance_au_dela_2", "residus/esperance_au_dela_3", "khi2_pearson/variance_h0",
          paste0("khi2_pearson/", c("groupes", "statistique_regroupee", "esperance_regroupee_h0")), "deviance/statistique_regroupee",
          NE_650, paste0("fluctuation/", c("hors_intervalle_exact", "esperance_hors_intervalle_exact",
                                           "hors_intervalle_asymptotique", "esperance_hors_intervalle_asymptotique")),
          as.vector(outer(c("khi2_pearson", "deviance", "signes", "runs", "wilcoxon"), mc, paste, sep = "/")))
  cles <- paste(ST$statistique, ST$grandeur, sep = "/")
  autres <- setdiff(cles, c(smr_h0, ne))
  tous(list(
    smr = all(etat_de(ST, smr_h0) == "contraint_par_lissage") && all(is.na(valeur(ST, smr_h0))),
    ne = all(etat_de(ST, ne) == "non_etabli_sous_lissage") && all(is.na(valeur(ST, ne))),
    autres = all(etat_de(ST, autres) == "produite") && !anyNA(valeur(ST, autres)),
    fluctuation = all(vapply(CV[grep("^fluctuation_", names(CV))], function(v) all(is.na(v)), NA)) &&
      length(grep("^fluctuation_", names(CV))) == 4L,
    esperance = proche(valeur(ST, "signes/esperance_positifs_h0"),
                       sum(1 - stats::ppois(CV$attendus[CV$etat == "retenue"], CV$attendus[CV$etat == "retenue"])), 1e-12, 0),
    tirages = identical(V$resultat$monte_carlo$tirages_effectues, 0L),
    statuts = identical(ST$statut, SVL_TETE$statut[
      SVL_TETE$statistique != "sous_groupes"])))
})
verifier("C sous-groupes : SMR descriptif O / A ; bornes et p-valeurs NA ; segment contraint_par_lissage ; segment x tranche et tranche (deux tranches) non_etabli_sous_lissage ; une seule tranche : tranche contraint_par_lissage (valeur calculée à la main)", {
  sg <- V$resultat$sous_groupes
  x1 <- construire_table(JEU, ROLES, plan_l(val = avec(tranches_age = 40)))
  sg1 <- x1$etapes$validation$resultat$sous_groupes
  colonnes <- c("borne_inf_exacte", "borne_sup_exacte", "p_inferieure", "p_superieure", "p_centrale",
                "p_inferieure_asymptotique", "p_superieure_asymptotique", "p_centrale_asymptotique")
  tous(list(
    smr = identical(sg$smr, sg$observes / sg$attendus),
    na = all(vapply(sg[colonnes], function(v) all(is.na(v)) && is.double(v), NA)),
    etats = identical(sg$etat[sg$regroupement == "segment"], c("contraint_par_lissage", "contraint_par_lissage")) &&
      all(sg$etat[sg$regroupement %in% c("segment_tranche", "tranche")] == "non_etabli_sous_lissage"),
    une_tranche = identical(sg1$etat[sg1$regroupement == "tranche"], "contraint_par_lissage") &&
      all(sg1$etat[sg1$regroupement == "segment_tranche"] == "contraint_par_lissage")))
})
verifier("C1 SMR sous pondération exposition (type B) : O - A égal à l'écart somme E^i g - somme E^c (-ln(1 - g)) calculé, à 1e-8 somme D près (conservation somme E^i g = somme D, LD p. 32-33) ; |SMR - 1| égal à |écart| / A (identité mathématique)", {
  tl <- L$resultat$table_lissee
  b <- X$etapes$brut$resultat$binomial
  ex <- X$etapes$exposition$resultat$exposition
  ei <- b$exposition_initiale[match(paste(tl$sexe, tl$age), paste(ex$sexe, ex$age))]
  ecart <- sum(ei * tl$qx) - sum(CV$exposition_centrale * -log1p(-tl$qx))
  O <- valeur(ST, "smr/observes"); A <- valeur(ST, "smr/attendus")
  tous(list(retenues = all(CV$etat == "retenue"),
            ecart = proche(O - A, ecart, rel = 0, abs = 1e-8 * sum(JEU$evenements)),
            smr = proche(abs(valeur(ST, "smr/smr") - 1), abs(ecart) / A, rel = 0, abs = 1e-8 * sum(JEU$evenements) / A),
            voisin = abs(valeur(ST, "smr/smr") - 1) < 0.01))
})
verifier("C borne du ddl total (#241 ; statistiques_validation(), trois cellules fabriquées) : somme_ddl = n - 1 (ddl identical() à 1) -> p de X2, de G2 et des suites produites, signes et Wilcoxon non_etabli_sous_lissage (#650) ; juste au-dessus, ddl nul et ddl négatif -> aucune, sans avertissement de R ; résidus tous nuls sous le seuil : contraint_par_lissage l'emporte sur aucun_residu_non_nul", {
  A <- 100 * rep(-log1p(-0.03), 3)
  sv <- function(somme, D = c(3, 5, 2)) tryCatch(
    tablexp:::statistiques_validation(D, c(100, 100, 100), rep(0.03, 3), A / 100, A, rep("retenue", 3), rep(1L, 3),
                                      40:42, 0.95, "lissee", 9, 1L, NULL, somme, etat_de = "tete",
                                      methode_positionnement = NULL)$statistiques,
    warning = function(w) NULL)
  un <- sv(2); dessous <- sv(2 + 4 * .Machine$double.eps); nul <- sv(3); negatif <- sv(3.5)
  tous(list(
    un = identical(valeur(un, "khi2_pearson/ddl"), 1) && all(etat_de(un, setdiff(NP_241, NE_650)) == "produite") &&
      !anyNA(valeur(un, setdiff(NP_241, NE_650))) && all(etat_de(un, NE_650) == "non_etabli_sous_lissage") &&
      all(is.na(valeur(un, NE_650))),
    dessous = valeur(dessous, "khi2_pearson/ddl") < 1 && valeur(dessous, "khi2_pearson/ddl") > 1 - 1e-15 &&
      sans_p_241(dessous),
    nul = identical(valeur(nul, "khi2_pearson/ddl"), 0) && sans_p_241(nul),
    negatif = !is.null(negatif) && identical(valeur(negatif, "deviance/ddl"), -0.5) && sans_p_241(negatif),
    residus_nuls = sans_p_241(sv(3, D = A))))
})
verifier("C ddl total < 1 (#241) : contraint_par_lissage l'emporte sur ex_aequo (JEU, segment F recopié de H, z = 3, h = 1e-8) et sur effectif_au_dela_n_max (10 001 cellules fabriquées en 101 séquences, ddl nul), états que les mêmes cellules portent sous independante (identité exacte)", {
  j <- JEU
  for (n in c("evenements", "exposition_initiale", "exposition_centrale")) j[[n]][j$sexe == "F"] <- j[[n]][j$sexe == "H"]
  v <- construire_table(j, ROLES, plan_l(lissage = modifyList(LISSAGE, list(ordre_difference = 3, parametre_lissage = 1e-8))))$
    etapes$validation$resultat
  cv <- v$cellules
  sv <- function(rel, D, Ec, q, A, seq, age, somme = NULL)
    tablexp:::statistiques_validation(D, Ec, q, -log1p(-q), A, rep("retenue", length(D)), seq, age, 0.95, rel, 9, 1L, NULL,
                                      somme, etat_de = "tete", methode_positionnement = NULL)$statistiques
  aequo <- sv("independante", cv$evenements, cv$exposition_centrale, cv$qx_table, cv$attendus,
              match(cv$sexe, c("F", "H")), cv$age)
  n <- tablexp:::N_MAX_RUNS_EXACT + 1
  q <- rep(0.03, n); Ec <- 100 + seq_len(n) / n; A <- Ec * -log1p(-q); D <- rep_len(c(3, 5, 2), n)
  grand <- lapply(list(independante = NULL, lissee = n), function(s)
    sv(if (is.null(s)) "independante" else "lissee", D, Ec, q, A, rep(1:101, each = 100L, length.out = n), seq_len(n), s))
  px <- c("runs/p_exacte", "wilcoxon/p_exacte")
  tous(list(
    ddl = valeur(v$statistiques, "khi2_pearson/ddl") > 0 && valeur(v$statistiques, "khi2_pearson/ddl") < 1,
    groupes = valeur(v$statistiques, "wilcoxon/groupes_ex_aequo") == 21,
    ex_aequo_ailleurs = identical(etat_de(aequo, px[2L]), "ex_aequo"),
    ex_aequo = sans_p_241(v$statistiques),
    effectif_ailleurs = identical(etat_de(grand$independante, px), rep("effectif_au_dela_n_max", 2L)),
    effectif = sans_p_241(grand$lissee)))
})
verifier("C suites sous lissee (#650) : valeur de la spécification (A = 0,01 x 2 et 25 x 4, D = 0, 0, 30, 20, 30, 20 : R = 5, n+ = 2, p exacte 1 ; D = 0, 0, 20, 30, 30, 20 : R = 3, p exacte 0,496511722487881) ; n+ = 0 ou (1, 1) : p exacte 1, variance_nulle ; résidus tous nuls : aucun_residu_non_nul ; 10 001 résidus en 101 séquences : effectif_au_dela_n_max, moments et p asymptotique produits", {
  sv <- function(D, A, sequence = rep(1L, length(A))) tablexp:::statistiques_validation(
    D, rep(1e4, length(A)), -expm1(-A / 1e4), A / 1e4, A, rep("retenue", length(A)), sequence, seq_along(A), 0.95, "lissee", 9,
    1L, NULL, 0, etat_de = "tete", methode_positionnement = NULL)$statistiques
  A <- c(0.01, 0.01, 25, 25, 25, 25)
  p <- paste0("runs/", c("statistique", "p_asymptotique", "p_exacte"))
  nulle <- function(s) identical(etat_de(s, p), c("variance_nulle", "variance_nulle", "produite")) && identical(valeur(s, p), c(NA, NA, 1)) &&
    identical(valeur(s, "runs/variance"), 0)
  cinq <- sv(c(0, 0, 30, 20, 30, 20), A); trois <- sv(c(0, 0, 20, 30, 30, 20), A)
  grand <- sv(rep_len(c(0, 30, 20, 26), 10001), rep_len(c(0.01, 25, 25, 25), 10001), rep(1:101, each = 100L, length.out = 10001))
  tous(list(
    cinq = identical(valeur(cinq, c("signes/positifs", "runs/runs")), c(2, 5)) && proche(valeur(cinq, "runs/p_exacte"), 1, 1e-14, 0),
    trois = identical(valeur(trois, "runs/runs"), 3) && proche(valeur(trois, "runs/p_exacte"), 0.496511722487881, 1e-14, 0),
    un_signe = nulle(sv(c(0, 0, 20), A[c(1, 2, 3)])), un_de_chaque = nulle(sv(c(0, 30), A[2:3])),
    nuls = identical(etat_de(sv(c(25, 25), A[3:4]), p), rep("aucun_residu_non_nul", 3L)) &&
      identical(etat_de(sv(c(25, 25), A[3:4]), NE_650), rep("non_etabli_sous_lissage", 7L)),
    grand = identical(etat_de(grand, c("runs/p_exacte", "runs/p_asymptotique", "runs/variance")),
                      c("effectif_au_dela_n_max", "produite", "produite")) && is.na(valeur(grand, "runs/p_exacte"))))
})
verifier("C statistiques_validation() : somme_ddl requise sous la seule relation lissee (erreur de programmation)", {
  sv <- function(rel, somme) tablexp:::statistiques_validation(c(3, 5), c(100, 100), rep(0.03, 2), rep(-log1p(-0.03), 2),
                                                               100 * rep(-log1p(-0.03), 2), rep("retenue", 2), rep(1L, 2),
                                                               40:41, 0.95, rel, 9, 1L, NULL, somme, etat_de = "tete",
                                                               methode_positionnement = NULL)
  erreur_programmation(sv("lissee", NULL)) && erreur_programmation(sv("independante", 1))
})

# Appel direct de calculer_validation() sous lissee, table construite
# fabriquée à partir de celle de X.
# ddl : élément ddl_effectifs de la valeur de table_construite() (clés,
# ddl_effectifs, dimension_non_penalisee ; ADR 0017, point 5.7, #242), non la
# table de etapes/validation/parametres/ddl_effectifs.
DDL_C <- tablexp:::table_construite(X$etapes, "sexe", "lissage")$ddl_effectifs
cv_l <- function(construite = L$resultat$table_lissee, ddl = DDL_C, relation = "lissee",
                 table = NULL, cle = NULL)
  tablexp:::calculer_validation(X$etapes$exposition$resultat$exposition, "sexe", FALSE, "dernier_anniversaire", table, cle,
                                relation, c(40, 60), c(40, 50), 0.95, 99, V$resultat$monte_carlo$graine, NULL,
                                construite, ddl, etat_de = "tete")
verifier("C calculer_validation() appelé directement sur la table construite de X : identical() à l'étape de X (identité exacte)",
         identical(cv_l()[c("parametres", "resultat", "diagnostics")], V[c("parametres", "resultat", "diagnostics")]))
verifier("C taux_table_egal_un (module validation) : q = 1 dans une cellule exposée de la table construite, message propre, details", {
  t1 <- L$resultat$table_lissee; t1$qx[3L] <- 1
  controle(refus_de(cv_l(construite = t1)), "validation", "taux_table_egal_un",
           paste("Validation : 1 cellule(s) exposée(s) où la table construite donne q_x = 1 (arrondi) : l'attendu",
                 "A = E^c (-ln(1 - q_x)) est infini, le modèle de Poisson ne s'applique pas."),
           list(cellules = 1L))
})
verifier("C calculer_validation() sous lissee : table construite ou ddl effectifs NULL, table construite sans colonne levier (ADR 0017, point 5.5), grille différente (âges permutés, segments permutés), ddl effectifs integer, colonne dimension_non_penalisee absente, double, avec NA (ADR 0017, point 5.7, #242) -> erreur de programmation", {
  t1 <- L$resultat$table_lissee
  perm <- t1[c(22:42, 1:21), ]; rownames(perm) <- NULL
  ages <- t1; ages$age <- rev(ages$age)
  d_int <- DDL_C; d_int$ddl_effectifs <- c(3L, 4L)
  sans_lev <- t1[setdiff(names(t1), "levier")]
  d_sans <- DDL_C[setdiff(names(DDL_C), "dimension_non_penalisee")]
  d_dbl <- DDL_C; d_dbl$dimension_non_penalisee <- as.double(d_dbl$dimension_non_penalisee)
  d_na <- DDL_C; d_na$dimension_non_penalisee[2L] <- NA_integer_
  tous(list(nul_t = erreur_programmation(cv_l(construite = NULL)), nul_d = erreur_programmation(cv_l(ddl = NULL)),
            sans_levier = erreur_programmation(cv_l(construite = sans_lev)),
            perm = erreur_programmation(cv_l(construite = perm)), ages = erreur_programmation(cv_l(construite = ages)),
            d_int = erreur_programmation(cv_l(ddl = d_int)),
            dim_absente = erreur_programmation(cv_l(ddl = d_sans)), dim_double = erreur_programmation(cv_l(ddl = d_dbl)),
            dim_na = erreur_programmation(cv_l(ddl = d_na))))
})
verifier("C calculer_validation() sous lissee : dimension_non_penalisee négative ou supérieure au nombre de cellules du segment (21), 0 et 21 admis (ADR 0017, point 5.7 (ii), #242) -> erreur de programmation en appel direct", {
  ddl_dim <- function(d) { x <- DDL_C; x$dimension_non_penalisee <- d; x }
  tous(list(negative = erreur_programmation(cv_l(ddl = ddl_dim(c(-1L, 3L)))),
            trop_grande = erreur_programmation(cv_l(ddl = ddl_dim(c(3L, 22L)))),
            n_s_admis = !erreur_programmation(cv_l(ddl = ddl_dim(c(21L, 3L)))),
            zero_admis = !erreur_programmation(cv_l(ddl = ddl_dim(c(0L, 3L))))))
})
verifier("C calculer_validation() sous lissee : table construite sans colonne ponderee, ponderee integer, avec NA (ADR 0017, point 5.8 (v), #386) -> erreur de programmation en appel direct", {
  t1 <- L$resultat$table_lissee
  sans_p <- t1[setdiff(names(t1), "ponderee")]
  p_int <- t1; p_int$ponderee <- as.integer(p_int$ponderee)
  p_na <- t1; p_na$ponderee[5L] <- NA
  tous(list(sans_ponderee = erreur_programmation(cv_l(construite = sans_p)),
            integer = erreur_programmation(cv_l(construite = p_int)),
            na = erreur_programmation(cv_l(construite = p_na))))
})
# Interpolation lue sur la colonne ponderee (ADR 0017, point 5.8 (v), (vi) et
# (ix), #386) : mélange de la ligne D (H observé aux seuls âges 40, 48 et 60,
# z = 3, h = 1e6 : H interpole) ; appel direct de calculer_validation() sur sa
# table construite, éventuellement forgée.
local({
  j <- JEU; g <- j$sexe == "F" | j$age %in% c(40, 48, 60)
  j$evenements[!g] <- 0; j$exposition_initiale[!g] <- 0; j$exposition_centrale[!g] <- 0
  xm <- construire_table(j, ROLES, plan_l(lissage = modifyList(LISSAGE, list(ordre_difference = 3,
                                                                             parametre_lissage = 1e6))))
  tm <- xm$etapes$lissage$resultat$table_lissee
  dm <- tablexp:::table_construite(xm$etapes, "sexe", "lissage")$ddl_effectifs
  cv_m <- function(construite = tm, ddl = dm)
    tablexp:::calculer_validation(xm$etapes$exposition$resultat$exposition, "sexe", FALSE, "dernier_anniversaire",
                                  NULL, NULL, "lissee", c(40, 60), c(40, 50), 0.95, 99,
                                  xm$etapes$validation$resultat$monte_carlo$graine, NULL, construite, ddl, etat_de = "tete")$parametres$ddl_effectifs
  h <- which(tm$sexe == "H" & tm$ponderee)
  verifier("C interpolation lue sur la colonne ponderee (#386) : une cellule pondérée de H (3 cellules pondérées = d_s) porte un levier nul en double dans la table construite forgée : interpolation_exacte (FALSE, TRUE) et ddl_effectifs_retenus de H = 3 exactement, comme sans forgeage (sous l'ancienne règle levier > 0, 2 cellules comptées : FALSE) (valeur calculée à la main)", {
    t0 <- tm; t0$levier[h[2L]] <- 0
    d0 <- cv_m(); d1 <- cv_m(construite = t0)
    tous(list(temoin = identical(length(h), 3L) && identical(dm$dimension_non_penalisee[dm$sexe == "H"], 3L),
              sans_forgeage = identical(d0$interpolation_exacte, d1$interpolation_exacte) &&
                identical(d0$ddl_effectifs_retenus[d0$sexe == "H"], 3),
              interpolation = identical(d1$interpolation_exacte[match(c("F", "H"), d1$sexe)], c(FALSE, TRUE)),
              retenus = identical(d1$ddl_effectifs_retenus[d1$sexe == "H"], 3)))
  })
  verifier("C d_s = 0 (ADR 0017, point 5.8 (vi), #386) : segment H forgé sans aucune cellule pondérée (ponderee faux, levier 0) et dimension_non_penalisee 0 : interpolation_exacte faux, ddl_effectifs_retenus 0 (sous l'ancienne règle, 0 cellule = d_s = 0 : vrai) (valeur calculée à la main)", {
    t0 <- tm; hh <- t0$sexe == "H"; t0$ponderee[hh] <- FALSE; t0$levier[hh] <- 0
    d0 <- dm; d0$dimension_non_penalisee[d0$sexe == "H"] <- 0L
    r <- cv_m(construite = t0, ddl = d0)
    tous(list(interpolation = identical(r$interpolation_exacte[match(c("F", "H"), r$sexe)], c(FALSE, FALSE)),
              retenus = identical(r$ddl_effectifs_retenus[r$sexe == "H"], 0)))
  })
})
verifier("C relation independante : table construite et ddl effectifs passés ignorés (identical() à l'appel sans eux) (critère C2)", {
  gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
  t_ref <- table_reference(data.frame(age = gm$age, sexe = "ensemble", qx = gm$qx), "GM", "importee", "test")
  identical(cv_l(relation = "independante", table = t_ref, cle = "tv"),
            cv_l(construite = NULL, ddl = NULL, relation = "independante", table = t_ref, cle = "tv"))
})

# --- D. Rapport figé, plan, importance_exclusions -----------------------------------

verifier("D rapport figé : titre propre à la relation lissee, mentions validation_lissee (dont la phrase de l'interpolation exacte, #239), validation_h0_lissee, validation_hypotheses_tests_lissee (à la place de validation_hypotheses_tests, #245) et validation_monte_carlo_lissee, sans la phrase de la table de référence prise telle quelle (valeur calculée à la main)", {
  h <- rawToChar(ecrire_rapport(X)); Encoding(h) <- "UTF-8"
  m <- tablexp:::MENTIONS_RAPPORT
  e <- tablexp:::echapper_html
  tous(list(
    titre = grepl("<h2>Étape validation : statistiques de validation de la table lissée de cette construction</h2>", h,
                  fixed = TRUE),
    relation = grepl(e(m[["validation_lissee"]]), h, fixed = TRUE),
    interpolation = endsWith(m[["validation_lissee"]], paste(
      "Dans un segment qui compte exactement d_s cellules pondérées (colonne ponderee de la table lissée), d_s dimension",
      "de l'espace non pénalisé du lissage (égale à l'ordre des différences z sous Whittaker-Henderson), d_s >= 1, le",
      "lissage interpole : la somme de ses leviers",
      "retenus est posée au nombre de ses cellules retenues pondérées, et sa contribution au ddl est le nombre exact",
      "de ses cellules retenues non pondérées (0 si toutes sont pondérées) ; colonne interpolation_exacte. Si le ddl",
      "est inférieur à 1, aucune p n'est produite (contraint_par_lissage).")),
    h0 = grepl(e(m[["validation_h0_lissee"]]), h, fixed = TRUE),
    mc = grepl(e(m[["validation_monte_carlo_lissee"]]), h, fixed = TRUE),
    hypotheses = grepl(e(paste(
      "Sous la relation « lissee », aucune p-valeur n'a de niveau établi, la table étant ajustée sur ces mêmes",
      "décès : ni les p-valeurs asymptotiques de X² et G², ni celles des suites, calculées comme si les attendus",
      "étaient connus d'avance (colonne statut). Aucune p-valeur n'est produite pour les signes ni pour Wilcoxon ; le",
      "nombre de signes positifs se lit à côté de son espérance. Aucune p-valeur de Monte-Carlo n'est produite. Ces",
      "tests peuvent ne rien signaler quand le lissage donne des taux presque nuls entre deux âges à décès : lire aussi",
      "la colonne qx de la table lissée et, sous la méthode wh_poisson, sa colonne borne_sup_credibilite.")), h, fixed = TRUE) &&
      !grepl(e(m[["validation_hypotheses_tests"]]), h, fixed = TRUE),
    sans_table = !grepl(e(m[["validation_sans_verdict_table"]]), h, fixed = TRUE)))
})
verifier("D rapport figé : colonne levier de la table lissée rendue (table etapes/lissage/resultat/table_lissee, en-tête levier double, puis ponderee logical (#386), première valeur à 17 chiffres), colonnes ddl_effectifs_retenus et interpolation_exacte (logical, #239) de etapes/validation/parametres/ddl_effectifs, valeurs FALSE rendues pour X, (FALSE, TRUE) et ddl_effectifs_retenus 3 pour H dans le mélange (H dégénéré, z = 3, h = 1e6) (valeur calculée à la main)", {
  h <- rawToChar(ecrire_rapport(X)); Encoding(h) <- "UTF-8"
  tl <- L$resultat$table_lissee
  de <- V$parametres$ddl_effectifs
  tous(list(
    levier = grepl(paste0("<caption><code>etapes/lissage/resultat/table_lissee</code> : data.frame ; lignes : 42 ;",
                          " colonnes : 7</caption>\n<thead>\n<tr><th>sexe<br>character</th><th>age<br>integer</th>",
                          "<th>qx<br>double</th><th>etat<br>character</th><th>levier<br>double</th><th>ponderee<br>",
                          "logical</th><th>poids<br>double</th></tr>\n</thead>\n<tbody>\n<tr><td>&quot;", tl$sexe[1L], "&quot;</td><td>", tl$age[1L],
                          "</td><td>", sprintf("%.17g", tl$qx[1L]), "</td><td>&quot;observee&quot;</td><td>",
                          sprintf("%.17g", tl$levier[1L]), "</td>"), h, fixed = TRUE),
    retenus = grepl(paste0("<caption><code>etapes/validation/parametres/ddl_effectifs</code> : data.frame ; lignes : 2 ;",
                           " colonnes : 4</caption>\n<thead>\n<tr><th>sexe<br>character</th><th>ddl_effectifs<br>",
                           "double</th><th>ddl_effectifs_retenus<br>double</th><th>interpolation_exacte<br>logical",
                           "</th></tr>\n</thead>\n<tbody>\n<tr><td>&quot;",
                           de$sexe[1L], "&quot;</td><td>", sprintf("%.17g", de$ddl_effectifs[1L]), "</td><td>",
                           sprintf("%.17g", de$ddl_effectifs_retenus[1L]), "</td><td>FALSE</td></tr>\n<tr><td>&quot;",
                           de$sexe[2L], "&quot;</td><td>", sprintf("%.17g", de$ddl_effectifs[2L]), "</td><td>",
                           sprintf("%.17g", de$ddl_effectifs_retenus[2L]), "</td><td>FALSE</td></tr>\n</tbody>"), h,
                    fixed = TRUE),
    vrai = local({
      j <- JEU; g <- j$sexe == "F" | j$age %in% c(40, 48, 60)
      j$evenements[!g] <- 0; j$exposition_initiale[!g] <- 0; j$exposition_centrale[!g] <- 0
      xm <- construire_table(j, ROLES, plan_l(lissage = modifyList(LISSAGE, list(ordre_difference = 3,
                                                                                 parametre_lissage = 1e6))))
      dm <- xm$etapes$validation$parametres$ddl_effectifs
      hm <- rawToChar(ecrire_rapport(xm)); Encoding(hm) <- "UTF-8"
      grepl(paste0("<tr><td>&quot;F&quot;</td><td>", sprintf("%.17g", dm$ddl_effectifs[1L]), "</td><td>",
                   sprintf("%.17g", dm$ddl_effectifs_retenus[1L]), "</td><td>FALSE</td></tr>\n<tr><td>&quot;H&quot;",
                   "</td><td>", sprintf("%.17g", dm$ddl_effectifs[2L]), "</td><td>3</td><td>TRUE</td></tr>"), hm,
            fixed = TRUE)
    })))
})
verifier("D plan sous lissee : canoniser_plan() idempotente, aller-retour ecrire_plan() / lire_plan() identique, fiche$plan canonique sans table_reference (identité exacte)", {
  cn <- function(p) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES,
                                             tablexp:::ordres_canoniques())
  c1 <- cn(plan_l(val = VAL[c(5L, 4L, 3L, 2L, 1L)]))
  identical(names(c1$etapes$validation), names(VAL)) && identical(cn(c1), c1) &&
    identical(lire_plan(ecrire_plan(c1)), c1) && identical(X$fiche$plan, c1) && is.null(X$fiche$tables_reference)
})

local({
  GM <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  loi <- list(deces = list(table = GM, facteurs = c(H = 1, F = 0.6)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme", n = 20000, proportion_hommes = 0.5, age_min = 20, age_max = 75, origine = D_("2005-01-01"))
  jeu <- simuler_portefeuille(loi, pf, list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), 22011204L)
  roles <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
             date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
  p <- plan_l(lissage = modifyList(LISSAGE, list(plage_ages = c(40, 80), parametre_lissage = 1e3)),
              val = avec(plage_ages = c(40, 80), tranches_age = c(40, 60)))
  p$etapes$importance_exclusions <- list(niveau = 0.95)
  x <- construire_table(jeu, roles, p)
  ie <- x$etapes$importance_exclusions
  verifier("D importance_exclusions sous lissee : comparateur 2 non produit (non_produite_par_cette_version, M415, point H), smr_comparateur_2 NULL ; aucune table de référence (jeu en lignes simulé, graine 22011204)",
           identical(ie$parametres$comparateurs$etat,
                     c("produite", "non_produite_par_cette_version", "non_produite_par_cette_version")) &&
             is.null(ie$resultat$smr_comparateur_2) && "smr_comparateur_2" %in% names(ie$resultat) &&
             identical(x$etapes$validation$parametres$relation_table, "lissee"))
  verifier("D calculer_importance_exclusions() : sous lissee, une table reçue est incohérente (erreur de programmation)", {
    t_ref <- table_reference(data.frame(age = GM$age, sexe = "ensemble", qx = GM$qx), "GM", "importee", "test")
    erreur_programmation(tablexp:::calculer_importance_exclusions(jeu, roles, x$etapes$donnees, x$etapes$exposition,
                                                                  x$etapes$validation, t_ref, NULL, NULL, NULL, "sexe",
                                                                  0.95))
  })
})
