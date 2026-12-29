# -----------------------------------------------------------------------------
#  tests/unitaires/test_parametres_conditionnels.R : commit préparatoire (1a)
#  de B19 (#223 ; ADR 0017, points 1.2, 1.5, 3.2, 3.3 et 10.1) — colonnes
#  `selon` et `valeurs` de PARAMETRES_ETAPES, controler_parametres_condition(),
#  canoniser_plan() « sans condition », colonne `table_construite` d'ETAPES et
#  contrat de la table construite (table_construite()), liste blanche de
#  controler_plage_ages() dans le module exposition ; témoins des conditions
#  d'actuary sur table_construite() et messages « « a » ou « b » » (#224,
#  commit (2b) de B19)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : catalogues fabriqués injectés (précédent
#    M247), motifs, modules, messages et details des refus, tables
#    construites fabriquées ;
#  - identité exacte : canoniser_plan() idempotente.
#  Les contrôles sur les plans de référence (apparier_table() identical() à
#  l'ancien corps sur R1 et R4, table_construite() sur R10 et R13) sont dans
#  tests/test_reproductibilite.R, qui construit ces plans.
# -----------------------------------------------------------------------------

refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
erreur_programmation <- function(expr) {
  e <- tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r, error = function(e) e)
  !is.null(e) && !inherits(e, "refus_tablexp") && grepl("erreur de programmation", conditionMessage(e), fixed = TRUE)
}
# Refus attendu : module, motif, message, details ; TRUE ou le texte de l'écart.
controle <- function(r, motif, message, details) {
  if (is.null(r)) return("aucun refus levé")
  if (!identical(r$module, "construire_table")) return(sprintf("module « %s »", r$module))
  if (!identical(r$motif, motif)) return(sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  if (!identical(conditionMessage(r), message)) return(sprintf("message « %s »", conditionMessage(r)))
  if (!identical(r$details, details)) return("details différents")
  TRUE
}

# Conjonction de contrôles nommés : TRUE ou les noms des contrôles en écart.
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], collapse = ", ") }

# Invariants du catalogue (ADR 0017, point 3.2) ; TRUE ou le texte de l'écart.
#  (i) jamais `recette` et `selon` non NA ensemble ;
#  (ii) `selon` non NA nomme un paramètre de la même étape, de type character,
#       dont `recette` et `selon` sont NA (profondeur 1) ;
#  (iii) is.na(selon) si et seulement si length(valeurs) == 0 ; sinon
#       `valeurs` est character, sans NA ni doublon.
invariants_catalogue <- function(cat) {
  for (e in names(cat)) {
    t <- cat[[e]]
    if (!identical(names(t), c("parametre", "type", "domaine", "recette", "selon", "valeurs")))
      return(sprintf("%s : colonnes %s", e, paste(names(t), collapse = ", ")))
    if (!is.character(t$selon) || !is.list(t$valeurs)) return(sprintf("%s : types de selon ou valeurs", e))
    if (any(!is.na(t$recette) & !is.na(t$selon))) return(sprintf("%s : (i) recette et selon ensemble", e))
    for (k in which(!is.na(t$selon))) {
      g <- match(t$selon[k], t$parametre)
      if (is.na(g) || !identical(t$type[g], "character") || !is.na(t$recette[g]) || !is.na(t$selon[g]))
        return(sprintf("%s : (ii) gouvernant de %s", e, t$parametre[k]))
    }
    vide <- lengths(t$valeurs) == 0L
    if (!identical(is.na(t$selon), vide)) return(sprintf("%s : (iii) selon NA <=> valeurs vides", e))
    for (k in which(!vide)) {
      v <- t$valeurs[[k]]
      if (!is.character(v) || anyNA(v) || anyDuplicated(v)) return(sprintf("%s : (iii) valeurs de %s", e, t$parametre[k]))
    }
  }
  TRUE
}

# Catalogue fabriqué d'une étape (noms indicatifs de l'ADR 0017, point 3.4) :
# deux gouvernants (methode, critere) ; les paramètres dépendants de critere
# sont écrits avant ceux de methode, pour vérifier que les gouvernants sont
# parcourus dans l'ordre du catalogue.
CAT_F <- data.frame(
  parametre = c("methode", "critere", "parametre_lissage", "intervalle_lissage", "ponderation", "niveau"),
  type = c("character", "character", "double", "double", "character", "double"),
  domaine = "fabriqué",
  recette = NA_character_,
  selon = c(NA, NA, "critere", "critere", "methode", "methode"),
  valeurs = I(list(character(0), character(0), "declare", "laml", c("a", "c"), "b")),
  stringsAsFactors = FALSE)
cpc <- function(pe, cat = CAT_F) tablexp:::controler_parametres_condition("lissage", pe, cat)

# --- A. Catalogue réel ----------------------------------------------------------

verifier("A PARAMETRES_ETAPES : colonnes parametre, type, domaine, recette, selon, valeurs ; invariants (i) à (iii) (ADR 0017, point 3.2 ; valeur calculée à la main)",
         invariants_catalogue(tablexp:::PARAMETRES_ETAPES))
verifier("A PARAMETRES_ETAPES : paramètres conditionnels à la valeur d'un paramètre dans les étapes lissage (ponderation, parametre_lissage, #223 ; niveau, intervalle_lissage, #225), fermeture (age_min_ajustement, age_max_ajustement, #430 ; age_terminal, force_terminale, provenance_force_terminale, decalage_debut_fenetre_pente, decalage_fin_fenetre_pente, #433 ; variante_age_raccordement, variante_age_fin_table, variante_age_min_ajustement, variante_age_max_ajustement sous le second gouvernant variante_methode, #432, et variante_age_terminal, variante_force_terminale, variante_decalage_debut_fenetre_pente, variante_decalage_fin_fenetre_pente, #433), table_unique (cle_segment, poids_hommes, provenance_poids_hommes sous combinaison_qx ou combinaison_lx, age_depart, effectif_depart, arrondi sous combinaison_lx, gouvernant voie, #450 ; niveau sous population_regroupee, #484 ; structure_cle_segment, structure_age, structure_effectif_hommes, structure_effectif_femmes, structure_provenance, structure_taux, structure_convention_paiement sous structure_declaree, second gouvernant effet_structure, #485), validation (table_reference, #224) et comparaison (ages_tarif, taux_tarif, generations_tarif, annees_effet sous le gouvernant cellules_tarif ; ages_provisions, taux_provisions, generations_provisions, annees_inventaire sous cellules_provisions, #524 ; fermeture_table, fermeture_sexe_table, fermeture_age_raccordement, fermeture_age_fin_table, fermeture_provenance_age_fin_table sous denuit_goderniaux, kannisto_k1 ou coale_kisker, fermeture_age_min_ajustement, fermeture_age_max_ajustement sous denuit_goderniaux ou kannisto_k1, fermeture_age_terminal, fermeture_force_terminale, fermeture_provenance_force_terminale, fermeture_decalage_debut_fenetre_pente, fermeture_decalage_fin_fenetre_pente sous coale_kisker, gouvernant methode_fermeture_comparaison, #529) et marge (facteur sous qx ou intensite, cinq paramètres quantile_* sous intensite_quantile, gouvernant echelle, #531 ; détail : test_marge.R, M2) seules ; selon NA et valeurs vides ailleurs",
         all(vapply(tablexp:::PARAMETRES_ETAPES[!names(tablexp:::PARAMETRES_ETAPES) %in% c("lissage", "fermeture", "table_unique",
                                                                                          "validation", "comparaison", "marge")],
                    function(t) all(is.na(t$selon)) && all(lengths(t$valeurs) == 0L), NA)) &&
           identical(tablexp:::PARAMETRES_ETAPES$lissage$parametre[!is.na(tablexp:::PARAMETRES_ETAPES$lissage$selon)],
                     c("ponderation", "niveau", "parametre_lissage", "intervalle_lissage")) &&
           identical(tablexp:::PARAMETRES_ETAPES$fermeture$parametre[!is.na(tablexp:::PARAMETRES_ETAPES$fermeture$selon)],
                     c("age_min_ajustement", "age_max_ajustement", "age_terminal", "force_terminale",
                       "provenance_force_terminale", "decalage_debut_fenetre_pente", "decalage_fin_fenetre_pente",
                       "variante_age_raccordement", "variante_age_fin_table", "variante_age_min_ajustement",
                       "variante_age_max_ajustement", "variante_age_terminal", "variante_force_terminale",
                       "variante_decalage_debut_fenetre_pente", "variante_decalage_fin_fenetre_pente")) &&
           identical(unique(tablexp:::PARAMETRES_ETAPES$fermeture$selon[!is.na(tablexp:::PARAMETRES_ETAPES$fermeture$selon)]),
                     c("methode", "variante_methode")) &&
           identical(tablexp:::PARAMETRES_ETAPES$table_unique$parametre[!is.na(tablexp:::PARAMETRES_ETAPES$table_unique$selon)],
                     c("cle_segment", "poids_hommes", "provenance_poids_hommes", "age_depart", "effectif_depart", "arrondi",
                       "niveau", "structure_cle_segment", "structure_age", "structure_effectif_hommes",
                       "structure_effectif_femmes", "structure_provenance", "structure_taux",
                       "structure_convention_paiement")) &&
           identical(unique(tablexp:::PARAMETRES_ETAPES$table_unique$selon[!is.na(tablexp:::PARAMETRES_ETAPES$table_unique$selon)]),
                     c("voie", "effet_structure")) &&
           identical(unclass(tablexp:::PARAMETRES_ETAPES$table_unique$valeurs)[-c(1L, 9L)],
                     c(rep(list(c("combinaison_qx", "combinaison_lx")), 3L), rep(list("combinaison_lx"), 3L),
                       list("population_regroupee"), rep(list("structure_declaree"), 7L))) &&
           identical(unclass(tablexp:::PARAMETRES_ETAPES$table_unique$valeurs)[c(1L, 9L)], list(character(0), character(0))) &&
           identical(tablexp:::PARAMETRES_ETAPES$validation$parametre[!is.na(tablexp:::PARAMETRES_ETAPES$validation$selon)],
                     "table_reference") &&
           identical(tablexp:::PARAMETRES_ETAPES$comparaison$parametre[!is.na(tablexp:::PARAMETRES_ETAPES$comparaison$selon)],
                     c("ages_tarif", "taux_tarif", "generations_tarif", "annees_effet", "ages_provisions",
                       "taux_provisions", "generations_provisions", "annees_inventaire", "fermeture_table",
                       "fermeture_sexe_table", "fermeture_age_raccordement", "fermeture_age_fin_table",
                       "fermeture_provenance_age_fin_table", "fermeture_age_min_ajustement", "fermeture_age_max_ajustement",
                       "fermeture_age_terminal", "fermeture_force_terminale", "fermeture_provenance_force_terminale",
                       "fermeture_decalage_debut_fenetre_pente", "fermeture_decalage_fin_fenetre_pente")) &&
           identical(unique(tablexp:::PARAMETRES_ETAPES$comparaison$selon[!is.na(tablexp:::PARAMETRES_ETAPES$comparaison$selon)]),
                     c("cellules_tarif", "cellules_provisions", "methode_fermeture_comparaison")) &&
           identical(unclass(tablexp:::PARAMETRES_ETAPES$comparaison$valeurs)[!is.na(tablexp:::PARAMETRES_ETAPES$comparaison$selon)],
                     c(rep(list(c("ages", "ages_generations", "ages_annees_effet")), 2L), list("ages_generations"),
                       list("ages_annees_effet"), rep(list(c("ages", "ages_generations", "ages_annees_inventaire")), 2L),
                       list("ages_generations"), list("ages_annees_inventaire"),
                       rep(list(c("denuit_goderniaux", "kannisto_k1", "coale_kisker")), 5L),
                       rep(list(c("denuit_goderniaux", "kannisto_k1")), 2L), rep(list("coale_kisker"), 5L))))
verifier("A invariants : le catalogue fabriqué les tient ; chaque violation fabriquée est détectée (témoins)", {
  c1 <- CAT_F; c1$recette[3L] <- "agregats"                       # (i)
  c2 <- CAT_F; c2$selon[3L] <- "inconnu"                           # (ii) gouvernant absent
  c3 <- CAT_F; c3$selon[5L] <- "niveau"                            # (ii) gouvernant double
  c4 <- CAT_F; c4$selon[6L] <- "ponderation"                       # (ii) profondeur 2
  c5 <- CAT_F; c5$valeurs[[1L]] <- "x"                             # (iii) valeurs sans selon
  c6 <- CAT_F; c6$valeurs[[3L]] <- character(0)                    # (iii) selon sans valeurs
  c7 <- CAT_F; c7$valeurs[[5L]] <- c("a", "a")                     # (iii) doublon
  c8 <- CAT_F; c8$valeurs[[5L]] <- c("a", NA)                      # (iii) NA
  isTRUE(invariants_catalogue(list(lissage = CAT_F))) &&
    all(vapply(list(c1, c2, c3, c4, c5, c6, c7, c8), function(c_) !isTRUE(invariants_catalogue(list(lissage = c_))), NA))
})
verifier("A controler_parametres_condition() : sans effet sur chaque étape du catalogue réel sans gouvernant (toutes sauf lissage, fermeture, table_unique, validation, comparaison et marge), paramètres quelconques",
         all(vapply(setdiff(names(tablexp:::PARAMETRES_ETAPES), c("lissage", "fermeture", "table_unique", "validation",
                                                                  "comparaison", "marge")), function(e)
           is.null(tablexp:::controler_parametres_condition(e, list(x = 1), tablexp:::PARAMETRES_ETAPES[[e]])), NA)))

# --- B. controler_parametres_condition() par injection (M247) -------------------

verifier("B plan complet sous methode = a, critere = declare : aucun refus", is.null(refus_de(
  cpc(list(methode = "a", critere = "declare", parametre_lissage = 1, ponderation = "exposition")))))
verifier("B plan complet sous methode = b, critere = laml : aucun refus", is.null(refus_de(
  cpc(list(methode = "b", critere = "laml", intervalle_lissage = c(1, 2), niveau = 0.95)))))
verifier("B valeur prise dans une liste de deux valeurs (methode = c, ponderation requise) : aucun refus", is.null(refus_de(
  cpc(list(methode = "c", critere = "declare", parametre_lissage = 1, ponderation = "uniforme")))))
verifier("B parametre_manquant seul (ponderation sous methode = a) : module, motif, message exact, details", controle(
  refus_de(cpc(list(methode = "a", critere = "declare", parametre_lissage = 1))), "parametre_manquant",
  "Étape « lissage » : paramètre(s) requis absent(s) « ponderation » sous methode = « a » (aucun défaut implicite).",
  list(etape = "lissage", parametre = "ponderation", gouvernant = "methode", valeur = "a")))
verifier("B parametre_inattendu seul (niveau sous methode = a) : module, motif, message exact, details", controle(
  refus_de(cpc(list(methode = "a", critere = "declare", parametre_lissage = 1, ponderation = "uniforme", niveau = 0.9))),
  "parametre_inattendu",
  paste("Étape « lissage » : paramètre(s) « niveau » sans objet sous methode = « a » (employé(s) sous methode = « b ») ;",
        "un paramètre sans effet n'est pas admis dans le plan."),
  list(etape = "lissage", parametre = "niveau", gouvernant = "methode", valeur = "a")))
verifier("B parametre_inattendu, valeurs d'emploi multiples (ponderation sous methode = b : employé sous a ou c ; « « a » ou « c » », décision du mainteneur du 11/11/2026)", controle(
  refus_de(cpc(list(methode = "b", critere = "laml", intervalle_lissage = c(1, 2), niveau = 0.9, ponderation = "uniforme"))),
  "parametre_inattendu",
  paste("Étape « lissage » : paramètre(s) « ponderation » sans objet sous methode = « b » (employé(s) sous methode =",
        "« a » ou « c ») ; un paramètre sans effet n'est pas admis dans le plan."),
  list(etape = "lissage", parametre = "ponderation", gouvernant = "methode", valeur = "b")))
verifier("B parametre_manquant sous le second gouvernant (parametre_lissage sous critere = declare)", controle(
  refus_de(cpc(list(methode = "a", critere = "declare", ponderation = "uniforme"))), "parametre_manquant",
  "Étape « lissage » : paramètre(s) requis absent(s) « parametre_lissage » sous critere = « declare » (aucun défaut implicite).",
  list(etape = "lissage", parametre = "parametre_lissage", gouvernant = "critere", valeur = "declare")))
verifier("B ordre : gouvernants dans l'ordre du catalogue (methode avant critere, quoique ses dépendants soient écrits après)", {
  r <- refus_de(cpc(list(methode = "a", critere = "declare")))
  !is.null(r) && identical(r$details$gouvernant, "methode") && identical(r$details$parametre, "ponderation")
})
verifier("B ordre : sous un gouvernant, parametre_manquant avant parametre_inattendu", {
  r <- refus_de(cpc(list(methode = "a", critere = "declare", parametre_lissage = 1, niveau = 0.9)))
  !is.null(r) && identical(r$motif, "parametre_manquant") && identical(r$details$parametre, "ponderation")
})
verifier("B parametre_inattendu, trois valeurs d'emploi : « a », « c » ou « d » (décision du mainteneur du 11/11/2026)", {
  c3 <- CAT_F; c3$valeurs[[5L]] <- c("a", "c", "d")
  r <- refus_de(cpc(list(methode = "b", critere = "laml", intervalle_lissage = c(1, 2), niveau = 0.9,
                         ponderation = "uniforme"), c3))
  !is.null(r) && grepl("(employé(s) sous methode = « a », « c » ou « d ») ;", conditionMessage(r), fixed = TRUE)
})
verifier("B gouvernant absent ou non chaîne unique : erreur de programmation (gouvernant contrôlé avant)",
         erreur_programmation(cpc(list(critere = "declare", parametre_lissage = 1))) &&
           erreur_programmation(cpc(list(methode = c("a", "b"), critere = "declare"))))

# controler_parametres_recette() par injection du catalogue (M247 ; audit m3
# de #224) : catalogue fabriqué d'une étape, un paramètre par recette (d sous
# r1, retenue ; a, b, c sous r2, r3, r4) ; le catalogue réel n'attribue
# qu'une recette d'emploi aux paramètres inattendus possibles.
CAT_R <- data.frame(parametre = c("d", "a", "b", "c"), type = "double", domaine = "fabriqué",
                    recette = c("r1", "r2", "r3", "r4"), selon = NA_character_,
                    valeurs = I(rep(list(character(0)), 4L)), stringsAsFactors = FALSE)
cpr <- function(pe) tablexp:::controler_parametres_recette(list(etapes = list(exposition = pe)), list(recette = "r1"),
                                                           list(exposition = CAT_R))
verifier("B controler_parametres_recette(), catalogue injecté : plan complet sous la recette retenue, aucun refus",
         is.null(refus_de(cpr(list(d = 1)))))
verifier("B controler_parametres_recette(), catalogue injecté, deux recettes d'emploi : « « r2 » ou « r3 » » (décision du mainteneur du 11/11/2026) ; module, motif, message exact, details", controle(
  refus_de(cpr(list(d = 1, a = 1, b = 1))), "parametre_inattendu",
  paste("Étape « exposition » : paramètre(s) « a », « b » sans objet pour la recette « r1 » (employé(s) par la",
        "recette « r2 » ou « r3 ») ; un paramètre sans effet n'est pas admis dans le plan."),
  list(etape = "exposition", parametre = c("a", "b"), recette = "r1")))
verifier("B controler_parametres_recette(), catalogue injecté, trois recettes d'emploi : « « r2 », « r3 » ou « r4 » » (décision du mainteneur du 11/11/2026)", {
  r <- refus_de(cpr(list(d = 1, a = 1, b = 1, c = 1)))
  !is.null(r) && identical(r$motif, "parametre_inattendu") &&
    grepl("(employé(s) par la recette « r2 », « r3 » ou « r4 ») ;", conditionMessage(r), fixed = TRUE)
})

# --- C. canoniser_plan() : « sans condition » (ADR 0017, point 3.2) -------------

local({
  pc <- tablexp:::PARAMETRES_ETAPES
  # Catalogue injecté : niveau de brut conditionnel à la valeur d'un
  # gouvernant fabriqué (seul le marquage `selon` importe à canoniser_plan()).
  pc$brut$selon[2L] <- "estimateurs"
  pc$brut$valeurs[[2L]] <- "binomial"
  cn <- function(p, cat = pc) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, cat, tablexp:::ordres_canoniques())
  erreur <- function(expr) inherits(tryCatch({ force(expr); NULL }, error = function(e) e), "error")
  plan <- function(brut) list(
    transition = list(depart = "vivant", arrivee = "deces"),
    periode = list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31")), delai_declaration = 0,
    segmentation = "sexe",
    validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
    etapes = list(donnees = list(exclusions = character(0)), exposition = list(convention = "plus_fine", par_annee = FALSE),
                  brut = brut))
  absent <- plan(list(estimateurs = "poisson"))
  present <- plan(list(niveau = 0.95, estimateurs = "poisson"))
  verifier("C canoniser_plan(), catalogue injecté : paramètre conditionnel absent admis, plan idempotent",
           !erreur(cn(absent)) && identical(cn(cn(absent)), cn(absent)) && identical(names(cn(absent)$etapes$brut), "estimateurs"))
  verifier("C canoniser_plan(), catalogue injecté : paramètre conditionnel présent rangé dans l'ordre du catalogue, plan idempotent",
           identical(names(cn(present)$etapes$brut), c("estimateurs", "niveau")) && identical(cn(cn(present)), cn(present)))
  verifier("C canoniser_plan() : catalogue réel, paramètre sans condition absent -> erreur de programmation (témoin)",
           erreur(cn(absent, tablexp:::PARAMETRES_ETAPES)))
})

# --- D. ETAPES$table_construite et table_construite() (ADR 0017, points 1.2 et 1.5)

verifier("D ETAPES$table_construite : character, table_lissee pour lissage (#223), table_positionnee pour positionnement, NA ailleurs (valeur calculée à la main)",
         identical(tablexp:::ETAPES$table_construite, c(NA, NA, NA, "table_lissee", "table_positionnee", NA, NA, NA, NA, NA, NA,
                                                        NA, NA, NA)) &&
           identical(names(tablexp:::ETAPES), c("etape", "module", "fonction", "prealable", "aleatoire", "table_construite")))

local({
  tp <- data.frame(sexe = rep(c("H", "F"), each = 3L), age = rep(50:52, 2L), qx_reference = 0.01,
                   qx = c(0.01, 0.02, 0.03, 0.005, 0.01, 0.015), etat = "produite", stringsAsFactors = FALSE)
  # Table d'exposition fabriquée (segments H puis F ; âges 49 à 53, hors
  # plage compris) : la grille de grille_plage() est celle de tp (condition
  # d'actuary pour #224).
  ex <- data.frame(sexe = rep(c("H", "F"), each = 5L), age = rep(49:53, 2L), exposition_centrale = 100,
                   evenements = 1L, stringsAsFactors = FALSE)
  etapes_de <- function(t, segments = NULL, plage = c(50, 52), expo = ex) {
    r <- list(table_positionnee = t)
    if (!is.null(segments)) r$segments <- segments
    list(exposition = list(resultat = list(exposition = expo)),
         positionnement = list(parametres = if (!is.null(plage)) list(plage_ages = plage) else list(), resultat = r))
  }
  tc <- function(t, segmentation = "sexe", ...) tablexp:::table_construite(etapes_de(t, ...), segmentation, "positionnement")
  # Colonne facultative levier (ADR 0017, point 5.5) : valeurs exactes en
  # double, sommes par segment 3.5 (H) et 4 (F) ; colonne ponderee avec elle
  # (point 5.8 (iii), #386), toutes les cellules pondérées.
  tl <- tp; tl$levier <- c(1, 1.5, 1, 1, 1, 2); tl$ponderee <- TRUE
  verifier("D table_construite() : table fabriquée conforme rendue telle quelle, plage_ages de l'étape, ddl_effectifs NULL", {
    r <- tc(tp)
    identical(r, list(table = tp, plage_ages = c(50, 52), ddl_effectifs = NULL))
  })
  verifier("D table_construite() : ddl_effectifs lu par propriété (table segments portant les colonnes ddl_effectifs et dimension_non_penalisee, table portant levier) : clés, ddl_effectifs et dimension_non_penalisee, table rendue telle quelle ; sans ces colonnes, NULL ; table_positionnee sans aucune des trois colonnes acceptée (ADR 0017, point 5.7 (ii), #242)", {
    sg <- data.frame(sexe = c("H", "F"), autre = 1:2, ddl_effectifs = c(3.5, 4), dimension_non_penalisee = c(2L, 3L),
                     stringsAsFactors = FALSE)
    r <- tc(tl, segments = sg)
    identical(r$ddl_effectifs, sg[c("sexe", "ddl_effectifs", "dimension_non_penalisee")]) && identical(r$table, tl) &&
      is.null(tc(tp, segments = sg[c("sexe", "autre")])$ddl_effectifs)
  })
  verifier("D table_construite() : position des colonnes non contrôlée ; sans segmentation, un seul segment", {
    t1 <- tp[c("qx", "etat", "age", "sexe", "qx_reference")]
    t0 <- tp[1:3, c("age", "qx", "etat")]
    identical(tc(t1)$table, t1) && identical(tc(t0, character(0))$table, t0)
  })
  # Témoins exigés par actuary pour #224 (conditions 1 à 3 de la PR #221) :
  # chacun lève une erreur de programmation préfixée, jamais une erreur R
  # générique.
  prefixee <- function(expr) {
    e <- tryCatch({ force(expr); NULL }, error = function(e) e)
    !is.null(e) && startsWith(conditionMessage(e), "table_construite() : ") &&
      grepl("(erreur de programmation)", conditionMessage(e), fixed = TRUE)
  }
  verifier("D table_construite(), témoins de #224 : table vide, segment manquant, segments permutés, clé de type différent (factor, integer), clé NA, plage_ages absent -> erreur de programmation préfixée par table_construite()", {
    vide <- tp[0L, ]
    manquant <- tp[1:3, ]
    perm <- tp[c(4:6, 1:3), ]; rownames(perm) <- NULL
    fac <- tp; fac$sexe <- factor(fac$sexe, levels = c("H", "F"))
    ex_int <- ex; ex_int$sexe <- rep(1:2, each = 5L)
    tp_int <- tp; tp_int$sexe <- rep(c(1, 2), each = 3L)
    cle_na <- tp; cle_na$sexe[2L] <- NA
    tous(list(vide = prefixee(tc(vide)), manquant = prefixee(tc(manquant)), permutes = prefixee(tc(perm)),
              factor = prefixee(tc(fac)), integer = prefixee(tc(tp_int, expo = ex_int)), na = prefixee(tc(cle_na)),
              plage_absente = prefixee(tc(tp, plage = NULL)), plage_integer = prefixee(tc(tp, plage = c(50L, 52L)))))
  })
  verifier("D table_construite() : segment en trop dans la table d'exposition (absent de la table construite), table d'exposition absente, table segments aux clés permutées ou ddl_effectifs integer -> erreur de programmation préfixée", {
    ex3 <- rbind(ex, data.frame(sexe = "X", age = 50L, exposition_centrale = 1, evenements = 0L, stringsAsFactors = FALSE))
    e0 <- etapes_de(tp); e0$exposition <- NULL
    sg_perm <- data.frame(sexe = c("F", "H"), ddl_effectifs = c(3.5, 4), dimension_non_penalisee = c(2L, 3L),
                          stringsAsFactors = FALSE)
    sg_int <- data.frame(sexe = c("H", "F"), ddl_effectifs = c(3L, 4L), dimension_non_penalisee = c(2L, 3L),
                         stringsAsFactors = FALSE)
    tous(list(en_trop = prefixee(tc(tp, expo = ex3)),
              sans_exposition = prefixee(tablexp:::table_construite(e0, "sexe", "positionnement")),
              segments_permutes = prefixee(tc(tl, segments = sg_perm)), ddl_integer = prefixee(tc(tl, segments = sg_int))))
  })
  verifier("D table_construite(), colonne levier (ADR 0017, point 5.5 (i)-(ii)) : levier sans ddl_effectifs, ddl_effectifs sans levier, levier integer, levier NA, levier négatif, levier infini, somme par segment différente d'un ulp -> erreur de programmation préfixée par table_construite()", {
    sg <- data.frame(sexe = c("H", "F"), ddl_effectifs = c(3.5, 4), dimension_non_penalisee = c(2L, 3L),
                     stringsAsFactors = FALSE)
    l_int <- tl; l_int$levier <- c(1L, 2L, 1L, 1L, 1L, 2L)
    l_na <- tl; l_na$levier[2L] <- NA
    l_neg <- tl; l_neg$levier[2L] <- -0.5; l_neg$levier[3L] <- 3
    l_inf <- tl; l_inf$levier[2L] <- Inf
    sg_ulp <- sg; sg_ulp$ddl_effectifs[2L] <- 4 + 4 * .Machine$double.eps
    # Erreur préfixée et cause nommée dans le message (fragment ASCII du
    # texte du contrôle : comparaison indépendante de la locale).
    cause <- function(expr, texte) {
      e <- tryCatch({ force(expr); NULL }, error = function(e) e)
      !is.null(e) && prefixee(stop(e)) && grepl(texte, conditionMessage(e), fixed = TRUE)
    }
    seul <- "sans colonne ddl_effectifs de la table segments"
    forme <- "colonne levier double finie, sans NA, >= 0 attendue"
    tous(list(levier_seul = cause(tc(tl), seul), levier_seul_segments = cause(tc(tl, segments = sg["sexe"]), seul),
              ddl_seul = cause(tc(tp, segments = sg), "sans colonne levier"),
              integer = cause(tc(l_int, segments = sg), forme), na = cause(tc(l_na, segments = sg), forme),
              negatif = cause(tc(l_neg, segments = sg), forme), infini = cause(tc(l_inf, segments = sg), forme),
              ulp = cause(tc(tl, segments = sg_ulp), "somme de la colonne levier par segment"),
              ulp_distinct = !identical(sg_ulp$ddl_effectifs[2L], 4)))
  })
  verifier("D table_construite(), colonne dimension_non_penalisee (ADR 0017, point 5.7 (ii), #242), table de 3 cellules par segment : levier et ddl_effectifs sans la colonne, colonne sans levier ni ddl_effectifs, double, NA, négative, supérieure au nombre de cellules du segment -> erreur de programmation préfixée par table_construite(), cause nommée ; bornes 0 et n_s acceptées, table rendue avec la colonne", {
    sg <- data.frame(sexe = c("H", "F"), ddl_effectifs = c(3.5, 4), dimension_non_penalisee = c(2L, 3L),
                     stringsAsFactors = FALSE)
    avec <- function(d) { x <- sg; x$dimension_non_penalisee <- d; x }
    cause <- function(expr, texte) {
      e <- tryCatch({ force(expr); NULL }, error = function(e) e)
      !is.null(e) && prefixee(stop(e)) && grepl(texte, conditionMessage(e), fixed = TRUE)
    }
    absente <- "colonne ddl_effectifs pr"
    seule <- "colonne dimension_non_penalisee de la table segments pr"
    forme <- "colonne dimension_non_penalisee de la table segments integer sans NA attendue"
    bornes <- "hors de [0, nombre de cellules du segment]"
    zero_n <- tc(tl, segments = avec(c(0L, 3L)))
    tous(list(absente = cause(tc(tl, segments = sg[c("sexe", "ddl_effectifs")]), absente),
              seule = cause(tc(tp, segments = sg[c("sexe", "dimension_non_penalisee")]), seule),
              seule_levier = cause(tc(tl, segments = sg[c("sexe", "dimension_non_penalisee")]), "sans colonne ddl_effectifs"),
              double = cause(tc(tl, segments = avec(c(2, 3))), forme),
              na = cause(tc(tl, segments = avec(c(2L, NA))), forme),
              negative = cause(tc(tl, segments = avec(c(-1L, 3L))), bornes),
              trop_grande = cause(tc(tl, segments = avec(c(2L, 4L))), bornes),
              bornes_acceptees = identical(zero_n$ddl_effectifs$dimension_non_penalisee, c(0L, 3L)) &&
                identical(names(zero_n$ddl_effectifs), c("sexe", "ddl_effectifs", "dimension_non_penalisee"))))
  })
  verifier("D table_construite(), colonne ponderee (ADR 0017, point 5.8 (iii) et (ix), #386) : levier sans ponderee, ponderee sans levier (avec ou sans ddl_effectifs), ponderee integer, double, character, logical avec attribut, avec NA, levier non nul sur une cellule non pondérée -> erreur de programmation préfixée par table_construite(), cause nommée ; cellule pondérée à levier nul acceptée (implication, non équivalence), cellule non pondérée à levier nul acceptée, table rendue avec la colonne ; table_positionnee sans aucune des quatre colonnes acceptée", {
    sg <- data.frame(sexe = c("H", "F"), ddl_effectifs = c(3.5, 4), dimension_non_penalisee = c(2L, 3L),
                     stringsAsFactors = FALSE)
    cause <- function(expr, texte) {
      e <- tryCatch({ force(expr); NULL }, error = function(e) e)
      !is.null(e) && prefixee(stop(e)) && grepl(texte, conditionMessage(e), fixed = TRUE)
    }
    forme <- "colonne ponderee logical sans NA attendue"
    p_avec <- function(v) { x <- tl; x$ponderee <- v; x }
    sans_p <- tl[setdiff(names(tl), "ponderee")]
    p_seule <- tp; p_seule$ponderee <- TRUE
    p_attr <- p_avec(TRUE); attr(p_attr$ponderee, "unite") <- "cellule"
    # Levier non nul sur une cellule non pondérée : (H, 51), levier 1,5.
    non_nul <- p_avec(c(TRUE, FALSE, TRUE, TRUE, TRUE, TRUE))
    # Implication : (H, 51) pondérée à levier nul, (H, 52) à 2,5 (somme H
    # inchangée, 3,5, exacte en double) ; même table avec (H, 51) non pondérée.
    pond_nul <- tl; pond_nul$levier <- c(1, 0, 2.5, 1, 1, 2)
    non_pond_nul <- pond_nul; non_pond_nul$ponderee <- c(TRUE, FALSE, TRUE, TRUE, TRUE, TRUE)
    r1 <- tc(pond_nul, segments = sg); r2 <- tc(non_pond_nul, segments = sg)
    tous(list(sans_ponderee = cause(tc(sans_p, segments = sg), "sans colonne ponderee"),
              seule = cause(tc(p_seule), "colonne ponderee pr"),
              seule_ddl = cause(tc(p_seule, segments = sg), "colonne ponderee pr"),
              integer = cause(tc(p_avec(1L), segments = sg), forme), double = cause(tc(p_avec(1), segments = sg), forme),
              character = cause(tc(p_avec("TRUE"), segments = sg), forme), attribut = cause(tc(p_attr, segments = sg), forme),
              na = cause(tc(p_avec(c(TRUE, NA, TRUE, TRUE, TRUE, TRUE)), segments = sg), forme),
              levier_non_nul = cause(tc(non_nul, segments = sg), "colonne levier non nulle sur une cellule o"),
              implication = identical(r1$table, pond_nul) && identical(r1$ddl_effectifs$ddl_effectifs, c(3.5, 4)),
              non_ponderee_nulle = identical(r2$table, non_pond_nul),
              positionnee = identical(tc(tp)$table, tp) && is.null(tc(tp)$ddl_effectifs)))
  })
  verifier("D table_construite(), témoins de l'audit m1 (#224) : table d'exposition sans la colonne evenements, ou avec un age NA -> erreur de programmation préfixée par table_construite(), avant grille_plage()", {
    ex_na <- ex; ex_na$age[3L] <- NA
    tous(list(sans_evenements = prefixee(tc(tp, expo = ex[c("sexe", "age", "exposition_centrale")])),
              age_na = prefixee(tc(tp, expo = ex_na))))
  })
  verifier("D table_construite() : clés hors de l'ordre du champ segmentation, segments non contigus ou en double, âges décroissants, data.frame de classe dérivée -> erreur de programmation", {
    t2 <- tp; t2$region <- "N"
    nc <- tp[c(1:3, 4:6, 1:3), ]; rownames(nc) <- NULL
    dec <- tp; dec$age <- rep(52:50, 2L)
    classe <- tp; class(classe) <- c("tbl", "data.frame")
    erreur_programmation(tc(t2, c("region", "sexe"))) &&
      erreur_programmation(tc(nc)) && erreur_programmation(tc(dec)) && erreur_programmation(tc(classe)) &&
      erreur_programmation(tc(tp, plage = c(50, 53)))
  })
  verifier("D table_construite() : étape sans table construite -> erreur de programmation",
           erreur_programmation(tablexp:::table_construite(list(brut = list(resultat = list())), "sexe", "brut")))
})

# --- E. Liste blanche de controler_plage_ages() (module exposition) ----------------

verifier("E ETAPES_PLAGE_AGES : lissage (#223), positionnement, validation, homogeneite, coherence_regularite (#144) (constante du module exposition ; ADR 0017, point 10.1)",
         identical(tablexp:::ETAPES_PLAGE_AGES, c("lissage", "positionnement", "validation", "homogeneite",
                                                  "coherence_regularite")))
verifier("E controler_plage_ages() : refus plage_ages_invalide sous le module de chaque étape admise, message inchangé", {
  m <- paste("La plage d'âges (plage_ages) doit être un vecteur double sans attribut de deux valeurs",
             "entières finies, 0 <= min <= max (un integer est refusé).")
  all(vapply(tablexp:::ETAPES_PLAGE_AGES, function(e) {
    r <- refus_de(tablexp:::controler_plage_ages(c(20L, 90L), e))
    !is.null(r) && identical(r$module, e) && identical(r$motif, "plage_ages_invalide") &&
      identical(conditionMessage(r), m) && identical(r$details, list(plage_ages = c(20L, 90L)))
  }, NA)) && erreur_programmation(tablexp:::controler_plage_ages(c(20, 90), "fermeture"))
})
