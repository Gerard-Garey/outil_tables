# -----------------------------------------------------------------------------
#  tests/unitaires/test_construire_table.R : point d'entrée, plan, objet
#  résultat, fiche en mémoire et empreinte (issue #11 ; ADR 0005, points 3
#  et 6 ; ADR 0007, points 3.1, 3.4, 5, 6 et 9, annotation du 17/10/2026 ;
#  spécification d'actuary, A.3)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : codes de refus, structure de l'objet et de
#    la fiche, empreinte MD5 d'un petit data.frame dont le texte canonique a
#    été écrit par un autre outil (printf et md5sum de GNU coreutils, hors R) ;
#  - identité exacte : sur un portefeuille simulé (#10), exposition totale =
#    somme des durées dans la période, décès et rachats comptés = événements
#    simulés dans la période réduite du délai ;
#  - recoupement : somme des années d'âge recalculée ligne par ligne, les
#    anniversaires par as.Date() et les âges extrêmes de chaque ligne par
#    age_revolu() du module donnees (comparaison, pas recoupement), dont
#    l'exposition ne se sert pas.
# -----------------------------------------------------------------------------

D <- as.Date
PER <- list(debut = D("2015-01-01"), fin = D("2024-12-31"))
VD <- list(depart = "vivant", arrivee = "deces")
RA <- list(depart = "en_cours", arrivee = "rachat")

BASE <- data.frame(
  contrat = c("C1", "C2", "C3", "C4"), tete = c("T1", "T2", "T3", "T3"), sexe = c("H", "F", "H", "H"),
  naissance = D(c("1950-03-15", "1960-07-01", "1945-06-06", "1945-06-06")),
  entree = D(c("2016-01-01", "2020-03-01", "2016-01-01", "2019-01-01")),
  sortie = D(c("2019-12-31", NA, "2022-03-01", "2022-03-01")),
  cause = c("rachat", "en_cours", "deces", "deces"), stringsAsFactors = FALSE)
ROLES <- c(id_contrat = "contrat", id_tete = "tete", sexe = "sexe", date_naissance = "naissance",
           date_entree = "entree", date_sortie = "sortie", cause_sortie = "cause")
plan_type <- function() list(
  transition = VD, periode = PER, delai_declaration = 0,
  segmentation = "sexe",
  validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
  etapes = list(donnees = list(exclusions = character(0)),
                exposition = list(convention = "plus_fine", par_annee = FALSE)))
modifier <- function(plan, ...) { m <- list(...); for (n in names(m)) plan[n] <- list(m[[n]]); plan }
refus <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)

# --- exports et signature -------------------------------------------------------

verifier(paste("NAMESPACE : exports = catalogue_roles, construire_table, decalages_embarques, ecrire_fiche, ecrire_plan,",
               "ecrire_rapport, ecrire_table_finale, empiler_stocks, lire_fiche, lire_plan, rejouer_fiche, simuler_portefeuille,",
               "suivre_experience, table_embarquee, table_reference, tables_embarquees, valider_plan (ADR 0007, point 3.4 ; ADR 0015, point 6.2 ;",
               "ADR 0018, point 8.4 ; ADR 0019, point 6.5 ; ADR 0025, point 12.4 ; #9, #10, #11, #50, #73, #86, #87, #181, #263,",
               "#273, #437 ; ADR 0029, point 1.4, #658)"),
         identical(sort(getNamespaceExports("tablexp"), method = "radix"),
                   c("catalogue_roles", "construire_table", "decalages_embarques", "ecrire_fiche", "ecrire_plan", "ecrire_rapport",
                     "ecrire_table_finale",
                     "empiler_stocks", "lire_fiche", "lire_plan", "rejouer_fiche", "simuler_portefeuille", "suivre_experience",
                     "table_embarquee", "table_reference", "tables_embarquees", "valider_plan")))
verifier("construire_table : signature (donnees, roles, plan, provenance = NULL, tables_reference = NULL) (ADR 0015, point 1.1 ; #73)",
         identical(names(formals(construire_table)), c("donnees", "roles", "plan", "provenance", "tables_reference")) &&
           is.null(formals(construire_table)$provenance) && is.null(formals(construire_table)$tables_reference))
verifier("valider_plan : signature (plan) ; plan valide rendu inchangé",
         identical(names(formals(valider_plan)), "plan") && identical(valider_plan(plan_type()), plan_type()))

# --- refus de valider_plan (valeur calculée à la main : codes) ----------------

# Noms incomplets (#60) : liste_noms_complets() (noms_complets() de outils.R) est
# le prédicat commun de liste_nommee() (plan, paramètres : doublons refusés) et
# du contrôle de `etapes` (doublons admis à ce stade, signalés ensuite par
# etape_en_double).
avec_noms <- function(x, noms) { names(x) <- noms; x }
etapes_deux <- function(noms)
  avec_noms(list(list(exclusions = character(0)), list(convention = "plus_fine", par_annee = FALSE)), noms)

# Chaîne au codage bytes dans le plan (#111) : sprintf() lèverait une erreur R dans le
# message ; le refus nomme le motif, sans citer la chaîne.
OCTETS_PLAN <- "\xe9t\xe9"; Encoding(OCTETS_PLAN) <- "bytes"
cas_refus <- list(
  list("transition : départ au codage bytes", "transition_inconnue",
       modifier(plan_type(), transition = list(depart = OCTETS_PLAN, arrivee = "deces"))),
  list("transition : arrivée au codage bytes", "transition_inconnue",
       modifier(plan_type(), transition = list(depart = "vivant", arrivee = OCTETS_PLAN))),
  list("convention au codage bytes", "convention_invalide",
       modifier(plan_type(), etapes = list(donnees = list(exclusions = character(0)),
                                           exposition = list(convention = OCTETS_PLAN, par_annee = FALSE)))),
  list("champ du plan au nom bytes", "champ_inconnu",
       { p <- plan_type(); p <- c(p, list(1)); names(p)[length(p)] <- OCTETS_PLAN; p }),
  list("plan non liste", "plan_mal_forme", "a"),
  list("plan sans noms", "plan_mal_forme", list(1, 2)),
  list("plan vide", "plan_mal_forme", list()),
  list("champ inconnu (unite_observation, M48)", "champ_inconnu",
       modifier(plan_type(), unite_observation = "tete")),
  list("période absente", "champ_manquant", plan_type()[setdiff(names(plan_type()), "periode")]),
  list("segmentation absente (requise, M49)", "champ_manquant",
       plan_type()[setdiff(names(plan_type()), "segmentation")]),
  list("délai absent (zéro explicite requis)", "champ_manquant",
       plan_type()[setdiff(names(plan_type()), "delai_declaration")]),
  list("graine déclarée sans étape aléatoire", "graine_inattendue", modifier(plan_type(), graine = 1L)),
  list("etapes non nommée", "etapes_mal_formees", modifier(plan_type(), etapes = list(list()))),
  list("aucune étape", "aucune_etape", modifier(plan_type(), etapes = list())),
  list("étape inconnue", "etape_inconnue",
       modifier(plan_type(), etapes = c(plan_type()$etapes, list(table = list())))),
  list("étape en double", "etape_en_double",
       modifier(plan_type(), etapes = list(donnees = list(exclusions = character(0)),
                                           donnees = list(exclusions = character(0))))),
  list("etapes : un nom vide", "etapes_mal_formees",
       modifier(plan_type(), etapes = etapes_deux(c("donnees", "")))),
  list("etapes : un nom NA", "etapes_mal_formees",
       modifier(plan_type(), etapes = etapes_deux(c("donnees", NA)))),
  list("etapes : deux noms vides (incomplets avant doublons)", "etapes_mal_formees",
       modifier(plan_type(), etapes = etapes_deux(c("", "")))),
  list("etapes : deux noms identiques (doublons admis par le contrôle de forme)", "etape_en_double",
       modifier(plan_type(), etapes = etapes_deux(c("donnees", "donnees")))),
  list("plan : un nom vide", "plan_mal_forme", avec_noms(plan_type(), c("", names(plan_type())[-1L]))),
  list("plan : un nom NA", "plan_mal_forme", avec_noms(plan_type(), c(NA, names(plan_type())[-1L]))),
  list("plan : deux noms identiques", "plan_mal_forme",
       avec_noms(plan_type(), c(names(plan_type())[1L], names(plan_type())[1L], names(plan_type())[-(1:2)]))),
  list("paramètres d'une étape : deux noms identiques", "parametres_mal_formes",
       modifier(plan_type(), etapes = list(donnees = avec_noms(list(character(0), character(0)),
                                                               c("exclusions", "exclusions"))))),
  list("étapes hors ordre", "etapes_hors_ordre",
       modifier(plan_type(), etapes = rev(plan_type()$etapes))),
  list("exposition sans donnees", "etape_prealable_manquante",
       modifier(plan_type(), etapes = plan_type()$etapes["exposition"])),
  list("paramètres non liste", "parametres_mal_formes",
       modifier(plan_type(), etapes = list(donnees = "aucune"))),
  list("paramètre inconnu (segmentation dans exposition, M49)", "parametre_inconnu",
       modifier(plan_type(), etapes = list(donnees = list(exclusions = character(0)),
                                           exposition = list(convention = "plus_fine", par_annee = FALSE,
                                                             segmentation = "sexe")))),
  list("paramètre manquant (par_annee)", "parametre_manquant",
       modifier(plan_type(), etapes = list(donnees = list(exclusions = character(0)),
                                           exposition = list(convention = "plus_fine")))),
  list("paramètre manquant (exclusions)", "parametre_manquant",
       modifier(plan_type(), etapes = list(donnees = list()))),
  list("période vide (début > fin - délai)", "periode_vide", modifier(plan_type(), delai_declaration = 4000)),
  list("délai négatif", "delai_invalide", modifier(plan_type(), delai_declaration = -1)),
  list("délai non entier", "delai_invalide", modifier(plan_type(), delai_declaration = 1.5)),
  list("période mal formée", "periode_invalide", modifier(plan_type(), periode = list(debut = "2015-01-01", fin = PER$fin))),
  list("période : nom partiel debut_obs (aucun appariement partiel)", "periode_invalide",
       modifier(plan_type(), periode = list(debut_obs = PER$debut, fin = PER$fin))),
  list("période : champ en trop", "periode_invalide",
       modifier(plan_type(), periode = list(debut = PER$debut, fin = PER$fin, origine = PER$debut))),
  list("transition : nom partiel departement (aucun appariement partiel)", "transition_inconnue",
       modifier(plan_type(), transition = list(departement = "vivant", arrivee = "deces"))),
  list("transition : champ en trop", "transition_inconnue",
       modifier(plan_type(), transition = list(depart = "vivant", arrivee = "deces", etat = "x"))),
  list("transition inconnue", "transition_inconnue",
       modifier(plan_type(), transition = list(depart = "vivant", arrivee = "rachat"))),
  list("segmentation hors catalogue", "segmentation_invalide", modifier(plan_type(), segmentation = "region")),
  list("code d'exclusion inconnu", "exclusion_inconnue",
       modifier(plan_type(), etapes = list(donnees = list(exclusions = "motif_imaginaire"),
                                           exposition = list(convention = "plus_fine", par_annee = FALSE)))),
  list("forçage vers age_fourni", "convention_non_mise_en_oeuvre",
       modifier(plan_type(), etapes = list(donnees = list(exclusions = character(0)),
                                           exposition = list(convention = "age_fourni", par_annee = FALSE)))),
  list("convention inconnue", "convention_invalide",
       modifier(plan_type(), etapes = list(donnees = list(exclusions = character(0)),
                                           exposition = list(convention = "deduite", par_annee = FALSE)))),
  list("par_annee non logique", "par_annee_invalide",
       modifier(plan_type(), etapes = list(donnees = list(exclusions = character(0)),
                                           exposition = list(convention = "plus_fine", par_annee = 1))))
)
for (k in cas_refus)
  verifier(sprintf("valider_plan : %s -> refus %s", k[[1]], k[[2]]), leve_refus(valider_plan(k[[3]]), k[[2]]))

verifier("valider_plan : refus structurels portés par le module construire_table, valeurs par le module qui les contrôle (donnees, exposition)", {
  r1 <- refus(valider_plan(modifier(plan_type(), etapes = list(donnees = list()))))
  r2 <- refus(valider_plan(modifier(plan_type(), delai_declaration = -1)))
  r3 <- refus(valider_plan(modifier(plan_type(), etapes = list(donnees = list(exclusions = character(0)),
                                                            exposition = list(convention = "age_fourni", par_annee = FALSE)))))
  identical(c(r1$module, r2$module, r3$module), c("construire_table", "donnees", "exposition"))
})
verifier("valider_plan : le refus de paramètre manquant nomme l'étape et le paramètre", {
  r <- refus(valider_plan(modifier(plan_type(), etapes = list(donnees = list(exclusions = character(0)),
                                                           exposition = list(convention = "plus_fine")))))
  identical(r$details, list(etape = "exposition", parametre = "par_annee")) &&
    grepl("par_annee", conditionMessage(r), fixed = TRUE) && grepl("exposition", conditionMessage(r), fixed = TRUE)
})
verifier("valider_plan : plan réduit à l'étape donnees admis",
         identical(valider_plan(modifier(plan_type(), etapes = plan_type()$etapes["donnees"])),
                   modifier(plan_type(), etapes = plan_type()$etapes["donnees"])))

# --- forme exacte des valeurs du plan (#23 ; valeur calculée à la main : codes)
#
# Chaque paramètre d'étape (donnees, exposition, brut) et chaque champ de
# premier niveau, valeur valide munie de noms, d'une dimension ou d'un
# attribut quelconque, est refusé par valider_plan() sous le motif du
# paramètre, porté par le module qui le contrôle ; les fonctions de contrôle
# appelées par les fonctions d'étape refusent de même.

plan_complet <- function() modifier(plan_type(), etapes = c(plan_type()$etapes,
  list(brut = list(estimateurs = c("poisson", "binomial"), niveau = 0.95))))
temoins_forme <- function(v) list(
  "nommé" = { x <- v; names(x) <- rep("a", length(x)); x },
  "matrix" = matrix(v),
  "structure(foo)" = structure(v, foo = "x"))
# chemin dans le plan, valeur valide, motif, module.
VALEURS_PLAN <- list(
  list(c("delai_declaration"), 0, "delai_invalide", "donnees"),
  list(c("delai_declaration"), 90L, "delai_invalide", "donnees"),
  list(c("segmentation"), "sexe", "segmentation_invalide", "donnees"),
  list(c("segmentation"), character(0), "segmentation_invalide", "donnees"),
  list(c("transition", "depart"), "vivant", "transition_inconnue", "donnees"),
  list(c("transition", "arrivee"), "deces", "transition_inconnue", "donnees"),
  list(c("periode", "debut"), PER$debut, "periode_invalide", "donnees"),
  list(c("periode", "fin"), PER$fin, "periode_invalide", "donnees"),
  list(c("etapes", "donnees", "exclusions"), character(0), "exclusions_invalides", "donnees"),
  list(c("etapes", "donnees", "exclusions"), "id_tete_manquant", "exclusions_invalides", "donnees"),
  list(c("etapes", "exposition", "convention"), "plus_fine", "convention_invalide", "exposition"),
  list(c("etapes", "exposition", "par_annee"), FALSE, "par_annee_invalide", "exposition"),
  list(c("etapes", "brut", "estimateurs"), c("poisson", "binomial"), "estimateurs_invalides", "brut"),
  list(c("etapes", "brut", "estimateurs"), "poisson", "estimateurs_invalides", "brut"),
  list(c("etapes", "brut", "niveau"), 0.95, "niveau_invalide", "brut"))
poser <- function(plan, chemin, v) { plan[[chemin]] <- v; plan }
verifier("forme exacte : plan complet de référence admis, et chaque valeur valide nue admise", {
  ok <- vapply(VALEURS_PLAN, function(k) isTRUE(tryCatch({ valider_plan(poser(plan_complet(), k[[1]], k[[2]])); TRUE },
                                                         refus_tablexp = function(r) FALSE)), logical(1L))
  if (all(ok)) TRUE else paste("refusé :", vapply(VALEURS_PLAN[!ok], function(k) paste(k[[1]], collapse = "$"), ""))
})
for (k in VALEURS_PLAN) for (t in names(temoins_forme(k[[2]]))) {
  verifier(sprintf("forme exacte : %s = %s %s -> refus %s (module %s)", paste(k[[1]], collapse = "$"),
                   paste(deparse(k[[2]]), collapse = ""), t, k[[3]], k[[4]]), {
    r <- tryCatch({ valider_plan(poser(plan_complet(), k[[1]], temoins_forme(k[[2]])[[t]])); NULL },
                  refus_tablexp = function(r) r, error = function(e) e)
    if (is.null(r)) "aucun refus levé"
    else if (!inherits(r, "refus_tablexp")) paste("erreur qui n'est pas un refus_tablexp :", conditionMessage(r))
    else if (!identical(r$motif, k[[3]]) || !identical(r$module, k[[4]]))
      sprintf("refus %s du module %s", r$motif, r$module)
    else TRUE
  })
}
# Listes du plan : seul l'attribut names est admis.
LISTES_PLAN <- list(
  list("transition à attribut quelconque", function(p) { attr(p$transition, "foo") <- "x"; p }, "transition_inconnue"),
  list("transition en data.frame", function(p) { p$transition <- data.frame(depart = "vivant", arrivee = "deces"); p },
       "transition_inconnue"),
  list("transition à classe", function(p) { class(p$transition) <- "x"; p }, "transition_inconnue"),
  list("periode à attribut quelconque", function(p) { attr(p$periode, "foo") <- "x"; p }, "periode_invalide"),
  list("periode en data.frame", function(p) { p$periode <- data.frame(debut = PER$debut, fin = PER$fin); p },
       "periode_invalide"),
  list("etapes à attribut quelconque", function(p) { attr(p$etapes, "foo") <- "x"; p }, "etapes_mal_formees"),
  list("etapes à classe", function(p) { class(p$etapes) <- "x"; p }, "etapes_mal_formees"),
  list("paramètres de brut à attribut quelconque", function(p) { attr(p$etapes$brut, "foo") <- "x"; p },
       "parametres_mal_formes"),
  list("paramètres de donnees à classe", function(p) { class(p$etapes$donnees) <- "x"; p }, "parametres_mal_formes"),
  list("plan à attribut quelconque", function(p) { attr(p, "foo") <- "x"; p }, "plan_mal_forme"),
  list("plan à classe", function(p) { class(p) <- "x"; p }, "plan_mal_forme"))
for (k in LISTES_PLAN)
  verifier(sprintf("forme exacte : %s -> refus %s", k[[1]], k[[3]]), leve_refus(valider_plan(k[[2]](plan_complet())), k[[3]]))
# Élément en plus nommé NA (#23) : sort() retire un nom NA, la longueur de la
# liste est donc contrôlée à part (liste_aux_noms()).
LISTES_PLAN_NOM_NA <- list(
  list("transition avec un élément de plus nommé NA", function(p) { p$transition <- c(p$transition, list("x"))
                                                                    names(p$transition)[3L] <- NA; p },
       "transition_inconnue"),
  list("periode avec un élément de plus nommé NA", function(p) { p$periode <- c(p$periode, list("x"))
                                                                 names(p$periode)[3L] <- NA; p },
       "periode_invalide"))
for (k in LISTES_PLAN_NOM_NA)
  verifier(sprintf("forme exacte : %s -> refus %s", k[[1]], k[[3]]), leve_refus(valider_plan(k[[2]](plan_complet())), k[[3]]))
verifier("forme exacte : date de stockage integer admise (inchangé ; classe Date seule)",
         isTRUE(tryCatch({ valider_plan(poser(plan_complet(), c("periode", "debut"), structure(16436L, class = "Date")))
                           TRUE }, refus_tablexp = function(r) FALSE)))
verifier("forme exacte : transition$depart en matrix -> refus, et non plus erreur R « dims do not match »",
         leve_refus(valider_plan(poser(plan_complet(), c("transition", "depart"), matrix("vivant"))),
                    "transition_inconnue"))
# Les contrôles appelés par les fonctions d'étape (preparer_donnees,
# calculer_exposition, calculer_taux_bruts) refusent sous les mêmes motifs.
verifier("forme exacte : contrôles des fonctions d'étape, mêmes motifs (nommé)", {
  cpd <- tablexp:::controler_parametres_donnees
  cpe <- tablexp:::controler_parametres_exposition
  cpb <- tablexp:::controler_parametres_brut
  n <- function(v) { names(v) <- rep("a", length(v)); v }
  r <- list(leve_refus(cpd(VD, PER, n(0), "sexe", character(0)), "delai_invalide"),
            leve_refus(cpd(VD, PER, 0, n("sexe"), character(0)), "segmentation_invalide"),
            leve_refus(cpd(VD, PER, 0, "sexe", n("id_tete_manquant")), "exclusions_invalides"),
            leve_refus(cpd(list(depart = n("vivant"), arrivee = "deces"), PER, 0, "sexe", character(0)),
                       "transition_inconnue"),
            leve_refus(cpd(VD, list(debut = n(PER$debut), fin = PER$fin), 0, "sexe", character(0)),
                       "periode_invalide"),
            leve_refus(cpe(n("plus_fine"), FALSE), "convention_invalide"),
            leve_refus(cpe("plus_fine", n(FALSE)), "par_annee_invalide"),
            leve_refus(cpb(n("poisson"), 0.95, FALSE), "estimateurs_invalides"),
            leve_refus(cpb("poisson", n(0.95), FALSE), "niveau_invalide"))
  ok <- vapply(r, isTRUE, logical(1L))
  if (all(ok)) TRUE else paste(unlist(r[!ok]), collapse = " | ")
})
# Priorité de la forme sur la valeur (paramètres à liste fermée) : une valeur
# inconnue et nommée est refusée sous le motif de forme, avant le contrôle de
# la liste fermée.
PRIORITE_FORME <- list(
  list(c("etapes", "donnees", "exclusions"), c(a = "zzz"), "exclusions_invalides", "exclusion_inconnue"),
  list(c("etapes", "brut", "estimateurs"), c(a = "zzz"), "estimateurs_invalides", "estimateur_inconnu"),
  list(c("etapes", "exposition", "convention"), c(a = "age_fourni"), "convention_invalide",
       "convention_non_mise_en_oeuvre"))
for (k in PRIORITE_FORME)
  verifier(sprintf("forme exacte avant la valeur : %s = %s -> refus %s, et non %s", paste(k[[1]], collapse = "$"),
                   paste(deparse(k[[2]]), collapse = ""), k[[3]], k[[4]]),
           leve_refus(valider_plan(poser(plan_complet(), k[[1]], k[[2]])), k[[3]]))
# Colonne `type` de PARAMETRES_ETAPES confrontée aux contrôles : pour chaque
# paramètre, une valeur valide du type déclaré, sans attribut, est admise ;
# une valeur de tout autre type de base est refusée sous le motif du
# paramètre.
VALEUR_TYPE <- list(donnees.exclusions = list(character(0), "exclusions_invalides"),
                    exposition.convention = list("plus_fine", "convention_invalide"),
                    exposition.par_annee = list(FALSE, "par_annee_invalide"),
                    exposition.entree_entre_inventaires = list("milieu", "entree_entre_inventaires_invalide"),
                    brut.estimateurs = list("poisson", "estimateurs_invalides"),
                    brut.niveau = list(0.95, "niveau_invalide"),
                    lissage.methode = list("wh_quadratique", "methode_lissage_invalide"),
                    lissage.plage_ages = list(c(20, 90), "plage_ages_invalide"),
                    lissage.ordre_difference = list(2, "ordre_difference_invalide"),
                    lissage.critere_lissage = list("declare", "critere_lissage_invalide"),
                    lissage.ponderation = list("uniforme", "ponderation_invalide"),
                    lissage.niveau = list(0.95, "niveau_invalide"),
                    lissage.parametre_lissage = list(100, "parametre_lissage_invalide"),
                    lissage.intervalle_lissage = list(c(1, 1e8), "intervalle_lissage_invalide"),
                    positionnement.methode = list("smr", "methode_invalide"),
                    positionnement.table_reference = list("t", "cle_table_invalide"),
                    positionnement.plage_ages = list(c(20, 90), "plage_ages_invalide"),
                    positionnement.niveau = list(0.95, "niveau_invalide"),
                    fermeture.methode = list("denuit_goderniaux", "methode_fermeture_invalide"),
                    fermeture.niveau = list(0.95, "niveau_fermeture_invalide"),
                    fermeture.cle_sexe = list("H", "designateurs_fermeture_invalides"),
                    fermeture.cle_segment = list(character(0), "designateurs_fermeture_invalides"),
                    fermeture.age_raccordement = list(86, "age_raccordement_invalide"),
                    fermeture.age_fin_table = list(110, "age_fin_table_invalide"),
                    fermeture.provenance_age_fin_table = list("choix de l'entreprise", "provenance_age_fin_table_invalide"),
                    fermeture.age_min_ajustement = list(80, "plage_ajustement_invalide"),
                    fermeture.age_max_ajustement = list(90, "plage_ajustement_invalide"),
                    fermeture.ages_sensibilite = list(60, "ages_sensibilite_invalides"),
                    fermeture.taux_techniques = list(0.025, "taux_techniques_invalides"),
                    fermeture.convention_paiement = list("a_echoir", "convention_paiement_invalide"),
                    fermeture.variantes_age_fin_table = list(numeric(0), "variantes_age_fin_table_invalides"),
                    fermeture.variante_methode = list("aucune", "variante_methode_invalide"),
                    fermeture.variante_age_raccordement = list(86, "age_raccordement_invalide"),
                    fermeture.variante_age_fin_table = list(110, "age_fin_table_invalide"),
                    fermeture.variante_age_min_ajustement = list(80, "plage_ajustement_invalide"),
                    fermeture.variante_age_max_ajustement = list(90, "plage_ajustement_invalide"),
                    # Procédure de type Coale-Kisker (#433) : témoins sur
                    # plan_fermeture_ck() et plan_fermeture_variante_ck().
                    fermeture.age_terminal = list(105, "coale_kisker_age_terminal_invalide"),
                    fermeture.force_terminale = list(0.9, "coale_kisker_force_terminale_invalide"),
                    fermeture.provenance_force_terminale = list("choix de l'entreprise",
                                                                "coale_kisker_provenance_force_terminale_invalide"),
                    fermeture.decalage_debut_fenetre_pente = list(-4, "coale_kisker_fenetre_pente_invalide"),
                    fermeture.decalage_fin_fenetre_pente = list(3, "coale_kisker_fenetre_pente_invalide"),
                    fermeture.variante_age_terminal = list(105, "coale_kisker_age_terminal_invalide"),
                    fermeture.variante_force_terminale = list(0.9, "coale_kisker_force_terminale_invalide"),
                    fermeture.variante_decalage_debut_fenetre_pente = list(-4, "coale_kisker_fenetre_pente_invalide"),
                    fermeture.variante_decalage_fin_fenetre_pente = list(3, "coale_kisker_fenetre_pente_invalide"),
                    # Table unique (#450) : témoins sur plan_table_unique()
                    # (combinaison_lx, gouvernant voie).
                    table_unique.voie = list("combinaison_lx", "voie_table_unique_invalide"),
                    table_unique.cle_segment = list(character(0), "cle_segment_table_unique_invalide"),
                    table_unique.poids_hommes = list(0.6, "poids_hommes_invalide"),
                    table_unique.provenance_poids_hommes = list("choix de l'entreprise", "provenance_poids_hommes_invalide"),
                    table_unique.age_depart = list(20, "age_depart_invalide"),
                    table_unique.effectif_depart = list(1e5, "effectif_depart_invalide"),
                    table_unique.arrondi = list("aucun", "arrondi_invalide"),
                    table_unique.niveau = list(0.95, "niveau_table_unique_invalide"),
                    # Effet de structure (#485) : gouvernant sur
                    # plan_table_unique(), structure déclarée sur
                    # plan_table_unique_structure().
                    table_unique.effet_structure = list("aucune", "effet_structure_invalide"),
                    table_unique.structure_cle_segment = list(character(0), "structure_declaree_invalide"),
                    table_unique.structure_age = list(60, "structure_declaree_invalide"),
                    table_unique.structure_effectif_hommes = list(600, "structure_declaree_invalide"),
                    table_unique.structure_effectif_femmes = list(400, "structure_declaree_invalide"),
                    table_unique.structure_provenance = list("choix de l'entreprise", "structure_declaree_invalide"),
                    table_unique.structure_taux = list(0.02, "structure_declaree_invalide"),
                    table_unique.structure_convention_paiement = list("a_echoir", "structure_declaree_invalide"),
                    homogeneite.plage_ages = list(c(20, 90), "plage_ages_invalide"),
                    homogeneite.tranches_age = list(c(20, 50), "tranches_age_invalides"),
                    homogeneite.replications = list(99, "replications_invalides"),
                    coherence_regularite.tables_reference = list(character(0), "cles_tables_invalides"),
                    coherence_regularite.plage_ages = list(c(20, 90), "plage_ages_invalide"),
                    coherence_regularite.ordres = list(2, "ordres_invalides"),
                    coherence_regularite.ordre_variable = list(character(0), "ordre_segments_invalide"),
                    coherence_regularite.ordre_superieur = list(character(0), "ordre_segments_invalide"),
                    coherence_regularite.ordre_inferieur = list(character(0), "ordre_segments_invalide"),
                    validation.table_reference = list("t", "cle_table_invalide"),
                    validation.relation_table = list("independante", "relation_table_invalide"),
                    validation.plage_ages = list(c(20, 90), "plage_ages_invalide"),
                    validation.tranches_age = list(c(20, 50), "tranches_age_invalides"),
                    validation.niveau = list(0.95, "niveau_invalide"),
                    validation.replications = list(99, "replications_invalides"),
                    importance_exclusions.niveau = list(0.95, "niveau_invalide"),
                    # Comparaison (#524) : témoins sur plan_comparaison() et
                    # ses variantes (generations_*, annees_*, domaine
                    # provisions).
                    comparaison.comparaison = list("c1", "comparaison_lignes_invalides"),
                    comparaison.cle_sexe = list("H", "comparaison_lignes_invalides"),
                    comparaison.cle_segment = list(character(0), "comparaison_lignes_invalides"),
                    comparaison.nature = list("rente_viagere", "comparaison_lignes_invalides"),
                    comparaison.domaine = list("tarif", "comparaison_lignes_invalides"),
                    comparaison.table = list("t", "comparaison_lignes_invalides"),
                    comparaison.sexe_table = list("H", "comparaison_lignes_invalides"),
                    comparaison.decalages = list("aucun", "comparaison_lignes_invalides"),
                    comparaison.cellules_tarif = list("ages", "comparaison_cellules_invalides"),
                    comparaison.ages_tarif = list(60, "comparaison_grille_invalide"),
                    comparaison.taux_tarif = list(0.02, "comparaison_grille_invalide"),
                    comparaison.generations_tarif = list(1960, "comparaison_grille_invalide"),
                    comparaison.annees_effet = list(2025, "comparaison_grille_invalide"),
                    comparaison.cellules_provisions = list("aucune", "comparaison_cellules_invalides"),
                    comparaison.ages_provisions = list(70, "comparaison_grille_invalide"),
                    comparaison.taux_provisions = list(0.01, "comparaison_grille_invalide"),
                    comparaison.generations_provisions = list(1950, "comparaison_grille_invalide"),
                    comparaison.annees_inventaire = list(2025, "comparaison_grille_invalide"),
                    comparaison.convention_paiement = list("a_echoir", "comparaison_convention_invalide"),
                    comparaison.durees = list(numeric(0), "comparaison_duree_invalide"),
                    # Fermeture déclarée d'une table de comparaison (#529) :
                    # gouvernant sur plan_comparaison(), couples fermés sur
                    # plan_comparaison_fermee() (kannisto_k1, ou coale_kisker
                    # pour ses cinq paramètres).
                    comparaison.methode_fermeture_comparaison = list("aucune", "comparaison_fermeture_methode_non_admise"),
                    comparaison.fermeture_table = list("t", "comparaison_fermeture_lignes_invalides"),
                    comparaison.fermeture_sexe_table = list("H", "comparaison_fermeture_lignes_invalides"),
                    comparaison.fermeture_age_raccordement = list(100, "comparaison_fermeture_lignes_invalides"),
                    comparaison.fermeture_age_fin_table = list(115, "comparaison_fermeture_lignes_invalides"),
                    comparaison.fermeture_provenance_age_fin_table = list("choix de l'entreprise",
                                                                    "comparaison_fermeture_lignes_invalides"),
                    comparaison.fermeture_age_min_ajustement = list(85, "comparaison_fermeture_lignes_invalides"),
                    comparaison.fermeture_age_max_ajustement = list(99, "comparaison_fermeture_lignes_invalides"),
                    comparaison.fermeture_age_terminal = list(110, "comparaison_fermeture_lignes_invalides"),
                    comparaison.fermeture_force_terminale = list(0.9, "comparaison_fermeture_lignes_invalides"),
                    comparaison.fermeture_provenance_force_terminale = list("choix de l'entreprise",
                                                                            "comparaison_fermeture_lignes_invalides"),
                    comparaison.fermeture_decalage_debut_fenetre_pente = list(-10, "comparaison_fermeture_lignes_invalides"),
                    comparaison.fermeture_decalage_fin_fenetre_pente = list(-1, "comparaison_fermeture_lignes_invalides"),
                    # Incertitude (#643) : témoins sur plan_incertitude().
                    incertitude.replications = list(400, "incertitude_replications_invalides"),
                    incertitude.niveau = list(0.95, "incertitude_niveau_invalide"),
                    # Marge (#530) : témoins sur plan_marge().
                    marge.echelle = list("qx", "marge_echelle_invalide"),
                    marge.cle_sexe = list(c("H", "F"), "marge_tables_invalides"),
                    marge.cle_segment = list(character(0), "marge_tables_invalides"),
                    marge.facteur = list(c(1, 1.1), "marge_facteur_invalide"),
                    marge.provenance_facteur = list(c("aucune marge", "choix de l'entreprise"), "marge_provenance_absente"),
                    marge.taux_techniques = list(c(0, 0.02), "marge_taux_invalides"),
                    marge.convention_paiement = list("a_echoir", "marge_convention_invalide"),
                    # Marge par quantile (#531) : témoins sur plan_marge_quantile().
                    marge.quantile_niveau = list(c(0.9, 0.95), "marge_quantile_niveau_invalide"),
                    marge.quantile_risque = list("longevite", "marge_quantile_risque_invalide"),
                    marge.quantile_age = list(65, "marge_quantile_grandeur_invalide"),
                    marge.quantile_duree = list(numeric(0), "marge_quantile_grandeur_invalide"),
                    marge.quantile_taux = list(0.02, "marge_quantile_grandeur_invalide"))
# Plan complet muni de l'étape validation (aléatoire : graine requise, #4),
# pour les témoins de type de ses paramètres.
plan_validation <- function() modifier(plan_complet(), graine = 1L, etapes = c(plan_complet()$etapes, list(
  validation = list(table_reference = "t", relation_table = "independante", plage_ages = c(20, 90),
                    tranches_age = c(20, 50), niveau = 0.95, replications = 99))))
# Plan complet muni de l'étape positionnement (#167, non aléatoire).
plan_positionnement <- function() modifier(plan_complet(), etapes = c(plan_complet()$etapes, list(
  positionnement = list(methode = "smr", table_reference = "t", plage_ages = c(20, 90), niveau = 0.95))))
# Plan complet muni de l'étape homogeneite (#168, aléatoire : graine requise ;
# segmentation sexe du plan type).
plan_homogeneite <- function() modifier(plan_complet(), graine = 1L, etapes = c(plan_complet()$etapes, list(
  homogeneite = list(plage_ages = c(20, 90), tranches_age = c(20, 50), replications = 99))))
# Plan complet muni de l'étape lissage (#223, non aléatoire ; binomial dans
# l'étape brut du plan complet).
plan_lissage <- function() modifier(plan_complet(), etapes = c(plan_complet()$etapes, list(
  lissage = list(methode = "wh_quadratique", plage_ages = c(20, 90), ordre_difference = 2, critere_lissage = "declare",
                 ponderation = "uniforme", parametre_lissage = 100))))
# Plan complet muni de l'étape lissage sous wh_poisson et laml (#225 ; poisson
# dans l'étape brut du plan complet), témoin de niveau et d'intervalle_lissage.
plan_lissage_poisson <- function() modifier(plan_complet(), etapes = c(plan_complet()$etapes, list(
  lissage = list(methode = "wh_poisson", plage_ages = c(20, 90), ordre_difference = 2, critere_lissage = "laml",
                 niveau = 0.95, intervalle_lissage = c(1, 1e8)))))
# Plan muni des étapes lissage et coherence_regularite (#144, non aléatoire ;
# l'étape productrice lissage est exigée).
plan_coherence <- function() modifier(plan_lissage(), etapes = c(plan_lissage()$etapes, list(
  coherence_regularite = list(tables_reference = character(0), plage_ages = c(20, 90), ordres = 2,
                              ordre_variable = character(0), ordre_superieur = character(0),
                              ordre_inferieur = character(0)))))
# Plan muni des étapes lissage et fermeture (#430, non aléatoire ; l'étape
# productrice lissage est exigée ; un segment déclaré, k = 1, pour que les
# témoins de type des paramètres par segment, de longueur 1, ne lèvent pas le
# refus de longueur).
# Sensibilité (#432) : un âge, un taux, sans variante (variante_methode =
# aucune) ; plan_fermeture_variante() : variante de méthode
# denuit_goderniaux, pour les témoins de type des paramètres variante_age_*,
# interdits sous aucune.
plan_fermeture <- function() modifier(plan_lissage(), etapes = c(plan_lissage()$etapes, list(
  fermeture = list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = "H", cle_segment = character(0),
                   age_raccordement = 86, age_fin_table = 110, provenance_age_fin_table = "choix de l'entreprise",
                   age_min_ajustement = 80, age_max_ajustement = 90, ages_sensibilite = 60, taux_techniques = 0.025,
                   convention_paiement = "a_echoir", variantes_age_fin_table = numeric(0), variante_methode = "aucune"))))
plan_fermeture_variante <- function() {
  p <- plan_fermeture()
  p$etapes$fermeture <- c(modifier(p$etapes$fermeture, variante_methode = "denuit_goderniaux"),
                          list(variante_age_raccordement = 86, variante_age_fin_table = 110,
                               variante_age_min_ajustement = 80, variante_age_max_ajustement = 90))
  p
}
# Procédure de type Coale-Kisker (#433) : plan_fermeture_ck(), méthode
# principale coale_kisker (x_r 86, fenêtre (-4, 3), x_T 105, m 0,9) ;
# plan_fermeture_variante_ck() : variante de méthode coale_kisker aux mêmes
# valeurs, sous Denuit-Goderniaux.
CK_TYPE <- list(age_terminal = 105, force_terminale = 0.9, provenance_force_terminale = "choix de l'entreprise",
                decalage_debut_fenetre_pente = -4, decalage_fin_fenetre_pente = 3)
plan_fermeture_ck <- function() {
  p <- plan_fermeture()
  f <- modifier(p$etapes$fermeture, methode = "coale_kisker")
  f[c("age_min_ajustement", "age_max_ajustement")] <- NULL
  p$etapes$fermeture <- c(f[1:7], CK_TYPE, f[8:length(f)])
  p
}
plan_fermeture_variante_ck <- function() {
  p <- plan_fermeture()
  p$etapes$fermeture <- c(modifier(p$etapes$fermeture, variante_methode = "coale_kisker"),
                          list(variante_age_raccordement = 86, variante_age_fin_table = 110, variante_age_terminal = 105,
                               variante_force_terminale = 0.9, variante_decalage_debut_fenetre_pente = -4,
                               variante_decalage_fin_fenetre_pente = 3))
  p
}
# Plan muni des étapes lissage et table_unique (#450, non aléatoire ;
# l'étape productrice lissage est exigée, segmentation sexe du plan type ;
# voie combinaison_lx, sans fermeture).
plan_table_unique <- function() modifier(plan_lissage(), etapes = c(plan_lissage()$etapes, list(
  table_unique = list(voie = "combinaison_lx", cle_segment = character(0), poids_hommes = 0.6,
                      provenance_poids_hommes = "choix de l'entreprise", age_depart = 20, effectif_depart = 1e5,
                      arrondi = "aucun", effet_structure = "aucune"))))
# Plan de table unique à structure par sexe déclarée (#485) : une ligne (âge
# 60), taux 2 %, à échoir.
plan_table_unique_structure <- function() {
  p <- plan_table_unique()
  p$etapes$table_unique <- c(p$etapes$table_unique[names(p$etapes$table_unique) != "effet_structure"],
                             list(effet_structure = "structure_declaree", structure_cle_segment = character(0),
                                  structure_age = 60, structure_effectif_hommes = 600, structure_effectif_femmes = 400,
                                  structure_provenance = "choix de l'entreprise", structure_taux = 0.02,
                                  structure_convention_paiement = "a_echoir"))
  p
}
# Plan de lissage muni de l'étape table_unique sous la population regroupée
# (#484 : niveau, requis sous cette voie ; segmentation sans sexe).
plan_table_unique_b <- function() modifier(plan_lissage(), segmentation = character(0), etapes = c(plan_lissage()$etapes,
  list(table_unique = list(voie = "population_regroupee", niveau = 0.95, effet_structure = "aucune"))))
# Plan de lissage muni de l'étape comparaison (#524, non aléatoire ; l'étape
# productrice lissage est exigée, segmentation sexe, transition décès) : une
# comparaison d'une ligne, domaine tarif (cellules « ages ») ;
# plan_comparaison_variante() : cellules du domaine `domaine` sous `cellules`,
# avec le paramètre de génération ou d'années qu'elles exigent.
plan_comparaison <- function() modifier(plan_lissage(), etapes = c(plan_lissage()$etapes, list(
  comparaison = list(comparaison = "c1", cle_sexe = "H", cle_segment = character(0), nature = "rente_viagere",
                     domaine = "tarif", table = "t", sexe_table = "H", decalages = "aucun", cellules_tarif = "ages",
                     ages_tarif = 60, taux_tarif = 0.02, cellules_provisions = "aucune",
                     convention_paiement = "a_echoir", durees = numeric(0),
                     methode_fermeture_comparaison = "aucune"))))
plan_comparaison_variante <- function(domaine, cellules) {
  p <- plan_comparaison()
  k <- p$etapes$comparaison
  if (domaine == "provisions") {
    k$domaine <- "provisions"; k$cellules_tarif <- "aucune"; k$ages_tarif <- NULL; k$taux_tarif <- NULL
    k$cellules_provisions <- cellules; k$ages_provisions <- 70; k$taux_provisions <- 0.01
    if (cellules == "ages_generations") k$generations_provisions <- 1950
    if (cellules == "ages_annees_inventaire") k$annees_inventaire <- 2025
  } else {
    k$cellules_tarif <- cellules
    if (cellules == "ages_generations") k$generations_tarif <- 1960
    if (cellules == "ages_annees_effet") k$annees_effet <- 2025
  }
  p$etapes$comparaison <- k[intersect(tablexp:::PARAMETRES_ETAPES$comparaison$parametre, names(k))]
  p
}
# Plan de comparaison à fermeture déclarée (#529) : couple (t, H) fermé sous
# `methode` (kannisto_k1 : plage d'ajustement ; coale_kisker : ses cinq
# paramètres).
plan_comparaison_fermee <- function(methode) {
  p <- plan_comparaison()
  k <- c(p$etapes$comparaison[names(p$etapes$comparaison) != "methode_fermeture_comparaison"],
         list(methode_fermeture_comparaison = methode, fermeture_table = "t", fermeture_sexe_table = "H",
              fermeture_age_raccordement = 100, fermeture_age_fin_table = 115,
              fermeture_provenance_age_fin_table = "choix de l'entreprise"),
         if (methode == "coale_kisker")
           list(fermeture_age_terminal = 110, fermeture_force_terminale = 0.9,
                fermeture_provenance_force_terminale = "choix de l'entreprise",
                fermeture_decalage_debut_fenetre_pente = -10, fermeture_decalage_fin_fenetre_pente = -1)
         else list(fermeture_age_min_ajustement = 85, fermeture_age_max_ajustement = 99))
  p$etapes$comparaison <- k
  p
}
# Plan de lissage muni de l'étape incertitude (#643, aléatoire : graine
# requise).
plan_incertitude <- function() modifier(plan_lissage(), graine = 1L, etapes = c(plan_lissage()$etapes, list(
  incertitude = list(replications = 400, niveau = 0.95))))
# Plan de lissage muni de l'étape marge (#530, non aléatoire ; l'étape
# productrice lissage est exigée, segmentation sexe, transition décès) : deux
# tables (H, F), échelle qx.
plan_marge <- function() modifier(plan_lissage(), etapes = c(plan_lissage()$etapes, list(
  marge = list(echelle = "qx", cle_sexe = c("H", "F"), cle_segment = character(0), facteur = c(1, 1.1),
               provenance_facteur = c("aucune marge", "choix de l'entreprise"), taux_techniques = c(0, 0.02),
               convention_paiement = "a_echoir"))))
# Plan muni des étapes incertitude et marge, celle-ci par quantile (#531).
plan_marge_quantile <- function() modifier(plan_incertitude(), etapes = c(plan_incertitude()$etapes, list(
  marge = c(plan_marge()$etapes$marge[c("cle_sexe", "cle_segment", "provenance_facteur", "taux_techniques",
                                        "convention_paiement")],
            list(echelle = "intensite_quantile", quantile_niveau = c(0.9, 0.95), quantile_risque = "longevite",
                 quantile_age = 65, quantile_duree = numeric(0), quantile_taux = 0.02)))))
# Plan complet muni de l'étape importance_exclusions (#69, non aléatoire).
plan_importance <- function() modifier(plan_complet(), etapes = c(plan_complet()$etapes, list(
  importance_exclusions = list(niveau = 0.95))))
plan_de <- function(cle) {
  if (startsWith(cle, "validation.")) plan_validation()
  else if (startsWith(cle, "positionnement.")) plan_positionnement()
  else if (cle %in% c("lissage.niveau", "lissage.intervalle_lissage")) plan_lissage_poisson()
  else if (startsWith(cle, "lissage.")) plan_lissage()
  else if (cle %in% paste0("fermeture.variante_", c("age_terminal", "force_terminale", "decalage_debut_fenetre_pente",
                                                     "decalage_fin_fenetre_pente"))) plan_fermeture_variante_ck()
  else if (cle %in% paste0("fermeture.", names(CK_TYPE))) plan_fermeture_ck()
  else if (startsWith(cle, "fermeture.variante_age_")) plan_fermeture_variante()
  else if (startsWith(cle, "fermeture.")) plan_fermeture()
  else if (cle == "table_unique.niveau") plan_table_unique_b()
  else if (startsWith(cle, "table_unique.structure_")) plan_table_unique_structure()
  else if (startsWith(cle, "table_unique.")) plan_table_unique()
  else if (startsWith(cle, "incertitude.")) plan_incertitude()
  else if (startsWith(cle, "marge.quantile_")) plan_marge_quantile()
  else if (startsWith(cle, "marge.")) plan_marge()
  else if (startsWith(cle, "homogeneite.")) plan_homogeneite()
  else if (startsWith(cle, "coherence_regularite.")) plan_coherence()
  else if (startsWith(cle, "importance_exclusions.")) plan_importance()
  else if (cle == "comparaison.generations_tarif") plan_comparaison_variante("tarif", "ages_generations")
  else if (cle == "comparaison.annees_effet") plan_comparaison_variante("tarif", "ages_annees_effet")
  else if (cle == "comparaison.generations_provisions") plan_comparaison_variante("provisions", "ages_generations")
  else if (cle == "comparaison.annees_inventaire") plan_comparaison_variante("provisions", "ages_annees_inventaire")
  else if (cle %in% c("comparaison.ages_provisions", "comparaison.taux_provisions"))
    plan_comparaison_variante("provisions", "ages")
  else if (cle %in% paste0("comparaison.fermeture_", c("age_terminal", "force_terminale", "provenance_force_terminale",
                                                        "decalage_debut_fenetre_pente", "decalage_fin_fenetre_pente")))
    plan_comparaison_fermee("coale_kisker")
  else if (startsWith(cle, "comparaison.fermeture_")) plan_comparaison_fermee("kannisto_k1")
  else if (startsWith(cle, "comparaison.")) plan_comparaison() else plan_complet()
}
AUTRES_TYPES <- list(logical = TRUE, integer = 1L, double = 0.5, complex = 0.5 + 0i, character = "poisson",
                     list = list("poisson"), raw = as.raw(1L))
pe_cat <- tablexp:::PARAMETRES_ETAPES
cles_cat <- unlist(lapply(names(pe_cat), function(e) paste(e, pe_cat[[e]]$parametre, sep = ".")))
types_cat <- unlist(lapply(pe_cat, function(t) t$type), use.names = FALSE)
verifier("PARAMETRES_ETAPES : chaque paramètre a un témoin de type (liste VALEUR_TYPE à compléter sinon)",
         if (setequal(cles_cat, names(VALEUR_TYPE))) TRUE
         else sprintf("catalogue %s ; témoins %s", paste(cles_cat, collapse = ", "),
                      paste(names(VALEUR_TYPE), collapse = ", ")))
for (i in seq_along(cles_cat)) {
  cle <- cles_cat[i]; ty <- types_cat[i]; k <- VALEUR_TYPE[[cle]]
  if (is.null(k)) next
  chemin <- c("etapes", strsplit(cle, ".", fixed = TRUE)[[1L]])
  verifier(sprintf("PARAMETRES_ETAPES : %s de type %s, valeur nue du type déclaré admise", cle, ty),
           identical(typeof(k[[1]]), ty) &&
             isTRUE(tryCatch({ valider_plan(poser(plan_de(cle), chemin, k[[1]])); TRUE },
                             refus_tablexp = function(r) FALSE)))
  for (t in setdiff(names(AUTRES_TYPES), ty))
    verifier(sprintf("PARAMETRES_ETAPES : %s de type %s, valeur de type %s -> refus %s", cle, ty, t, k[[2]]),
             leve_refus(valider_plan(poser(plan_de(cle), chemin, AUTRES_TYPES[[t]])), k[[2]]))
  # #641 : tout le catalogue, au-delà des paramètres des plans de référence.
  verifier(sprintf("PARAMETRES_ETAPES : %s, valeur valide à attribut étranger -> refus %s (#641)", cle, k[[2]]),
           leve_refus(valider_plan(poser(plan_de(cle), chemin, structure(k[[1]], etranger = "x"))), k[[2]]))
}

# --- construire_table : refus et validation avant exécution ------------------

verifier("construire_table : plan validé avant toute exécution (données invalides et plan invalide : refus du plan)", {
  d <- BASE; d$naissance[1] <- NA
  leve_refus(construire_table(d, ROLES, modifier(plan_type(), delai_declaration = -1)), "delai_invalide")
})
verifier("construire_table : rôle requis absent (date_sortie) -> refus aucune_recette, message qui nomme le rôle et la recette", {
  r <- refus(construire_table(BASE, ROLES[names(ROLES) != "date_sortie"], plan_type()))
  !is.null(r) && identical(r$motif, "aucune_recette") &&
    identical(r$details$role, list(lignes_dates_completes = "date_sortie")) &&
    grepl("date_sortie", conditionMessage(r), fixed = TRUE) &&
    grepl("lignes_dates_completes", conditionMessage(r), fixed = TRUE)
})
verifier("construire_table : rôle employé par la segmentation absent -> refus role_requis_manquant",
         leve_refus(construire_table(BASE, ROLES[names(ROLES) != "sexe"], plan_type()), "role_requis_manquant"))
# Forme exacte des rôles (#62) par le point d'entrée : un attribut, une
# classe ou un dim est refusé sous roles_mal_formes avant toute exécution
# (construire_table() appelle controler_roles() avant preparer_donnees()).
ROLES_FORME <- list(
  attribut = structure(ROLES, foo = 1), classe = noquote(ROLES),
  dim = array(unname(ROLES), dim = length(ROLES), dimnames = list(names(ROLES))))
for (k in names(ROLES_FORME))
  verifier(sprintf("construire_table : rôles avec %s -> refus roles_mal_formes", k),
           leve_refus(construire_table(BASE, ROLES_FORME[[k]], plan_type()),
                      "roles_mal_formes"))
verifier("construire_table : provenance mal formée -> refus provenance_invalide",
         leve_refus(construire_table(BASE, ROLES, plan_type(), provenance = list(fichier = "a.csv")),
                    "provenance_invalide"))
# Forme exacte de la provenance (#21, forme_exacte()) : liste nue à trois chaînes
# nommées de longueur 1, sans attribut (seul names sur la liste). Chaque cas de
# refus a son témoin, sous le motif existant provenance_invalide (clés de la liste
# en ASCII : une clé accentuée émet un avertissement de parse() sous LC_ALL=C).
PROV <- list(fichier = "base.csv", empreinte = "0123456789abcdef0123456789abcdef", algorithme = "md5")
cp <- tablexp:::controler_provenance
verifier("provenance : liste nue valide admise, quel que soit l'ordre des noms, et NULL admis",
         isTRUE(cp(PROV)) && isTRUE(cp(PROV[c("algorithme", "fichier", "empreinte")])) && isTRUE(cp(NULL)))
PROV_REFUSEES <- list(
  "data.frame (trois colonnes, une ligne)" = as.data.frame(PROV, stringsAsFactors = FALSE),
  "objet de classe (liste de classe prov)" = structure(PROV, class = "prov"),
  "liste a attribut autre que names" = structure(PROV, source = "a"),
  "nom en trop (quatre elements)" = c(PROV, extra = "x"),
  "nom manquant (deux elements)" = PROV[c("fichier", "empreinte")],
  "nom manquant remplace par un doublon (trois elements)" = list(fichier = "a", fichier = "b", empreinte = "c"),
  "nom inconnu a la place d'un nom attendu" = setNames(PROV, c("fichier", "empreinte", "hash")),
  "nom NA en plus des trois noms" = setNames(c(PROV, "x"), c(names(PROV), NA)),
  "liste sans noms" = unname(PROV),
  "longueurs inegales (fichier de longueur 2, empreinte et algorithme de longueur 1)" = modifyList(PROV, list(fichier = c("a.csv", "b.csv"))),
  "chaine de longueur 0" = modifyList(PROV, list(fichier = character(0))),
  "chaine a attribut names" = modifyList(PROV, list(fichier = c(a = "base.csv"))),
  "chaine a attribut class" = modifyList(PROV, list(algorithme = structure("md5", class = "algo"))),
  "chaine a attribut dim" = modifyList(PROV, list(empreinte = matrix("0123"))),
  "chaine NA" = modifyList(PROV, list(fichier = NA_character_)),
  "chaine vide" = modifyList(PROV, list(fichier = "")))
for (k in names(PROV_REFUSEES))
  verifier(sprintf("provenance : %s -> refus provenance_invalide", k),
           leve_refus(cp(PROV_REFUSEES[[k]]), "provenance_invalide"))
verifier("provenance : data.frame refusé aussi par construire_table, avant tout calcul",
         leve_refus(construire_table(BASE, ROLES, plan_type(), provenance = PROV_REFUSEES[[1L]]),
                    "provenance_invalide"))
verifier("construire_table : ligne invalide sans exclusion déclarée -> refus ligne_invalide (étape donnees)", {
  d <- BASE; d$naissance[2] <- NA
  leve_refus(construire_table(d, ROLES, plan_type()), "ligne_invalide")
})

verifier("construire_table : base sans ligne -> refus base_vide (empreinte calculée sans erreur avant l'étape donnees)",
         leve_refus(construire_table(BASE[0, ], ROLES, plan_type()), "base_vide"))
verifier("ETAPES et executer_etape() concordent : une branche du switch par étape, appelant la fonction d'étape déclarée ; aucun autre switch dans construire_table() (#643 ; valeur calculée à la main)", {
  corps <- call("{", body(tablexp:::executer_etape), body(construire_table))
  appels <- list()
  chercher <- function(e) {
    if (is.call(e)) {
      if (identical(e[[1L]], as.name("switch"))) appels[[length(appels) + 1L]] <<- e
      for (k in as.list(e)[-1L]) if (!missing(k)) chercher(k)
    }
  }
  chercher(corps)
  if (length(appels) != 1L) return("un seul switch attendu dans executer_etape() et construire_table()")
  br <- as.list(appels[[1L]])[-(1:2)]
  nommees <- br[nzchar(names(br))]
  fonctions <- vapply(nommees, function(b) as.character(b[[1L]]), character(1L))
  et <- tablexp:::ETAPES
  if (!identical(names(nommees), et$etape)) sprintf("branches %s", paste(names(nommees), collapse = ", "))
  else if (!identical(unname(fonctions), et$fonction)) sprintf("fonctions %s", paste(fonctions, collapse = ", "))
  else if (!identical(names(tablexp:::PARAMETRES_ETAPES), et$etape)) "PARAMETRES_ETAPES"
  else TRUE
})

# --- objet résultat et fiche --------------------------------------------------

x <- construire_table(BASE, ROLES, plan_type())
verifier("objet : classe construction, champs table, etapes, avertissements, fiche, execution (ADR 0007, point 6.1)",
         inherits(x, "construction") &&
           identical(names(x), c("table", "etapes", "avertissements", "fiche", "execution")) &&
           is.null(x$table) && identical(names(x$etapes), c("donnees", "exposition")) &&
           all(vapply(x$etapes, function(e) identical(names(e), c("parametres", "resultat", "diagnostics")),
                      logical(1L))))
verifier("objet : avertissements data.frame (etape, code, message, nombre)",
         is.data.frame(x$avertissements) &&
           identical(names(x$avertissements), c("etape", "code", "message", "nombre")))
verifier("objet : exposition par (sexe, âge), colonnes de la spécification (A.3)",
         identical(names(x$etapes$exposition$resultat$exposition),
                   c("sexe", "age", "exposition_jours", "exposition_centrale", "complement_initial_cellule",
                     "complement_initial_fenetre", "evenements", "sorties_concurrentes")))
CHAMPS_FICHE <- c("version_fiche", "versions", "plateforme", "roles", "provenance", "provenance_mention",
                  "empreintes", "tables_reference", "decalages_age", "plan", "validite_usage", "transition_code", "fin_effective",
                  "unite_observation", "recette", "convention", "unite_exposition", "par_annee", "exclusions",
                  "nombre_lignes_exclues", "avertissement_unite", "hypothese_censure", "graine", "graine_mention",
                  "generateur", "avertissements")  # ordre de lecture (#64) ; tables_reference : fiche 5 (#73) ; validite_usage : fiche 7 (#523)
f <- x$fiche
verifier("fiche : champs de l'ADR 0007 (point 6.2) et de la spécification (A.3)", identical(names(f), CHAMPS_FICHE))
verifier("fiche : plan canonique (plan reçu, déjà canonique, inchangé), rôles, recette, convention retenue non forcée, unité tête",
         identical(f$plan, plan_type()) && identical(f$roles, ROLES) &&
           identical(f$recette, "lignes_dates_completes") &&
           identical(f$convention, list(demandee = "plus_fine", native = "dernier_anniversaire",
                                        retenue = "dernier_anniversaire", forcee = FALSE)) &&
           identical(f$unite_observation, "tete") && is.na(f$avertissement_unite) &&
           identical(f$transition_code, "vivant_decede") && identical(f$fin_effective, D("2024-12-31")))
verifier("fiche : graine absente (NA, « aucune étape aléatoire »), générateur consigné, version 8 (#57, #77, #73, #169, #523, #541)",
         identical(f$graine, NA_integer_) && identical(f$graine_mention, "aucune étape aléatoire") &&
           identical(f$generateur, tablexp:::GENERATEUR) && identical(f$version_fiche, 8L))
verifier("fiche : provenance NULL, mention « aucun fichier », empreinte du fichier NA",
         "provenance" %in% names(f) && is.null(f$provenance) && startsWith(f$provenance_mention, "aucun fichier") &&
           is.na(f$empreintes$fichier))
verifier(paste("fiche : empreintes (algorithme md5 nommé ; données, résultat et code en 32 chiffres hexadécimaux ;",
               "representation_resultat avant resultat ; statut des deux empreintes, code calculé) (#67)"),
         identical(names(f$empreintes), c("algorithme", "representation", "donnees", "fichier", "algorithme_fichier",
                                          "representation_resultat", "resultat", "code", "statut_resultat_code")) &&
           identical(f$empreintes$algorithme, "md5") && grepl("^[0-9a-f]{32}$", f$empreintes$donnees) &&
           identical(f$empreintes$representation_resultat, "tablexp resultat 1") &&
           grepl("^[0-9a-f]{32}$", f$empreintes$resultat) && grepl("^[0-9a-f]{32}$", f$empreintes$code) &&
           identical(f$empreintes$statut_resultat_code, paste(
             "résultat : témoin d'identité sur la même machine seulement (E3.6, E4.6), jamais critère de rejeu chez un",
             "tiers ; code : MD5 du relevé des MD5 des fichiers R/*.R, fait à l'installation (recalcul depuis la racine",
             "des sources, avec le md5sum de GNU coreutils : LC_ALL=C md5sum -t R/*.R | md5sum) ; identifie le texte source,",
             "non le comportement numérique, qui dépend aussi de R, du BLAS et de la libm")) &&
           identical(Encoding(f$empreintes$statut_resultat_code), "UTF-8"))
verifier("fiche : versions (tablexp, R) et plateforme (sysname, release, machine, blas, lapack, bibliotheque_c) (#77)",
         identical(names(f$versions), c("tablexp", "R")) && identical(f$versions$R, R.version.string) &&
           identical(names(f$plateforme), c("sysname", "release", "machine", "blas", "lapack", "bibliotheque_c")))
# Bibliothèque C (#77) : source lue dans src/main/platform.c de R 4.3.3
# (do_eSoftVersion(), l. 3592-3610, quatre formes dans cet ordre : « GNU
# libiconv X.Y » ou « Apple or GNU libiconv X.Y » (macOS) si R est lié à GNU
# libiconv, « win_iconv » sous Windows, « glibc X.Y » sous glibc sans
# libiconv, « unknown » sinon).
verifier("fiche : plateforme$bibliotheque_c, un texte unique non vide, égal à extSoftVersion()[[\"iconv\"]] quand elle est renseignée",
         is.character(f$plateforme$bibliotheque_c) && length(f$plateforme$bibliotheque_c) == 1L &&
           !is.na(f$plateforme$bibliotheque_c) && nzchar(f$plateforme$bibliotheque_c) &&
           is.null(attributes(f$plateforme$bibliotheque_c)) &&
           identical(f$plateforme$bibliotheque_c,
                     if (nzchar(extSoftVersion()[["iconv"]])) extSoftVersion()[["iconv"]]
                     else tablexp:::MENTION_BIBLIOTHEQUE_C_NON_RELEVEE))
verifier("bibliotheque_c() : valeur d'iconv rendue telle quelle (glibc, win_iconv, libiconv, unknown) ; vide, blanche, NA, absente ou non texte : « non relevée », UTF-8",
         identical(tablexp:::bibliotheque_c(c(zlib = "1.3", iconv = "glibc 2.35")), "glibc 2.35") &&
           identical(tablexp:::bibliotheque_c(c(iconv = "win_iconv")), "win_iconv") &&
           identical(tablexp:::bibliotheque_c(c(iconv = "GNU libiconv 1.16")), "GNU libiconv 1.16") &&
           identical(tablexp:::bibliotheque_c(c(iconv = "unknown")), "unknown") &&
           all(vapply(list(c(iconv = ""), c(iconv = "  "), c(iconv = NA_character_), c(zlib = "1.3"), character(0), NULL,
                           c(iconv = 1L), c("glibc 2.35")),
                      function(v) identical(tablexp:::bibliotheque_c(v), "non relevée") &&
                        identical(Encoding(tablexp:::bibliotheque_c(v)), "UTF-8"), logical(1L))) &&
           identical(tablexp:::MENTION_BIBLIOTHEQUE_C_NON_RELEVEE, "non relevée"))
verifier("fiche : aucun horodatage (aucun POSIXct ni POSIXlt dans la fiche)", {
  classes <- unlist(rapply(f, function(v) class(v)[1L], how = "unlist"))
  !any(classes %in% c("POSIXct", "POSIXlt"))
})
verifier("execution : horodatage, durée, session abrégée",
         inherits(x$execution$debut, "POSIXct") && is.numeric(x$execution$duree_secondes) &&
           identical(x$execution$session$R, R.version.string))
xp <- construire_table(BASE, ROLES, plan_type(),
                       provenance = list(fichier = "base.csv", empreinte = "0123456789abcdef0123456789abcdef",
                                         algorithme = "md5"))
verifier("fiche : provenance reçue consignée (fichier, empreinte, algorithme)",
         identical(xp$fiche$provenance$fichier, "base.csv") &&
           identical(xp$fiche$empreintes$fichier, "0123456789abcdef0123456789abcdef") &&
           identical(xp$fiche$empreintes$algorithme_fichier, "md5"))
# nombre_lignes_exclues (#57) : lignes distinctes exclues, à côté du décompte
# par motif. Valeurs calculées à la main : C5 porte deux motifs déclarés
# (cause « Rachat » hors modalités, sortie avant l'entrée), C6 un seul (sortie
# avant l'entrée) ; décompte par motif 1 et 2 (somme 3), lignes distinctes 2.
local({
  BASE_X <- rbind(BASE, data.frame(
    contrat = c("C5", "C6"), tete = c("T5", "T6"), sexe = c("H", "F"),
    naissance = D(c("1950-01-01", "1950-01-01")), entree = D(c("2018-01-01", "2018-01-01")),
    sortie = D(c("2017-01-01", "2017-06-01")), cause = c("Rachat", "deces"), stringsAsFactors = FALSE))
  motifs <- c("cause_hors_modalites", "sortie_avant_entree")
  plan_x <- modifier(plan_type(), etapes = list(donnees = list(exclusions = motifs),
                                                 exposition = list(convention = "plus_fine", par_annee = FALSE)))
  y <- construire_table(BASE_X, ROLES, plan_x)
  fx <- y$fiche
  verifier("#57 : deux motifs sur une ligne, un sur l'autre -> exclusions$nombre c(1, 2) (somme 3), nombre_lignes_exclues 2L",
           identical(fx$exclusions$motif, motifs) && identical(fx$exclusions$nombre, c(1L, 2L)) &&
             identical(fx$nombre_lignes_exclues, 2L) && sum(fx$exclusions$nombre) != fx$nombre_lignes_exclues)
  verifier("#57 : identité exacte lignes reçues = lignes conservées + nombre_lignes_exclues (6 = 4 + 2)",
           nrow(BASE_X) == 6L &&
             nrow(y$etapes$donnees$resultat$lignes_conservees) + fx$nombre_lignes_exclues == nrow(BASE_X) &&
             identical(fx$nombre_lignes_exclues, y$etapes$donnees$resultat$nombre_lignes_exclues))
  verifier("#57 : nombre_lignes_exclues = lignes distinctes de lignes_exclues (union des numéros), integer de longueur 1",
           identical(fx$nombre_lignes_exclues,
                     length(unique(unlist(y$etapes$donnees$resultat$lignes_exclues, use.names = FALSE)))) &&
             is.integer(fx$nombre_lignes_exclues) && length(fx$nombre_lignes_exclues) == 1L)
  verifier("#57 : aller-retour lire_fiche(ecrire_fiche(fiche)) identical(), champ écrit en integer de longueur 1",
           identical(lire_fiche(ecrire_fiche(fx)), fx) &&
             any(grepl("^nombre_lignes_exclues\tinteger\t1\t2$",
                       strsplit(rawToChar(ecrire_fiche(fx)), "\n", fixed = TRUE)[[1L]])))
  z <- construire_table(BASE, ROLES, plan_x)$fiche
  verifier("#57 : exclusions déclarées sans ligne porteuse -> 0L et décomptes nuls c(0, 0) ; plan sans exclusion -> 0L, aucun décompte",
           identical(z$nombre_lignes_exclues, 0L) && identical(z$exclusions$nombre, c(0L, 0L)) &&
             identical(f$nombre_lignes_exclues, 0L) && identical(f$exclusions$nombre, integer(0)))
})
verifier("unité contrat sans id_tete : avertissement inscrit dans l'objet et dans la fiche", {
  y <- construire_table(BASE, ROLES[names(ROLES) != "id_tete"], plan_type())
  identical(y$fiche$unite_observation, "contrat") && !is.na(y$fiche$avertissement_unite) &&
    "unite_contrat" %in% y$fiche$avertissements$code
})
verifier("avertissements$nombre en integer dans l'objet et dans la fiche, avec avertissements (unité contrat) et sans aucun (BASE[1:3, ]) (#24)", {
  y <- construire_table(BASE, ROLES[names(ROLES) != "id_tete"], plan_type())
  z <- construire_table(BASE[1:3, ], ROLES, plan_type())
  nrow(y$avertissements) > 0L && identical(typeof(y$avertissements$nombre), "integer") &&
    identical(typeof(y$fiche$avertissements$nombre), "integer") &&
    nrow(z$avertissements) == 0L && nrow(z$fiche$avertissements) == 0L &&
    identical(typeof(z$avertissements$nombre), "integer") &&
    identical(typeof(z$fiche$avertissements$nombre), "integer")
})
verifier("fiche : fin effective lue dans les paramètres effectifs de l'étape donnees",
         identical(x$etapes$donnees$parametres$fin_effective, D("2024-12-31")) &&
           identical(x$fiche$fin_effective, x$etapes$donnees$parametres$fin_effective))
verifier("plan réduit à l'étape donnees : une seule étape exécutée, fiche sans convention", {
  y <- construire_table(BASE, ROLES, modifier(plan_type(), etapes = plan_type()$etapes["donnees"]))
  identical(names(y$etapes), "donnees") && is.null(y$fiche$convention) && is.na(y$fiche$unite_exposition)
})
verifier("construire_table ne touche pas .Random.seed de l'appelant (absent : reste absent ; présent : inchangé)", {
  env <- globalenv()
  avait <- exists(".Random.seed", envir = env, inherits = FALSE)
  sauve <- if (avait) env[[".Random.seed"]] else NULL
  if (avait) rm(".Random.seed", envir = env)
  invisible(construire_table(BASE, ROLES, plan_type()))
  absent <- !exists(".Random.seed", envir = env, inherits = FALSE)
  set.seed(5L); avant <- env[[".Random.seed"]]
  invisible(construire_table(BASE, ROLES, plan_type()))
  inchange <- identical(env[[".Random.seed"]], avant)
  if (avait) assign(".Random.seed", sauve, envir = env) else rm(".Random.seed", envir = env)
  absent && inchange
})

# --- empreinte (valeur calculée à la main, autre outil) ----------------------

# Texte canonique attendu (ADR 0007, point 9.3 ; ADR 0011, point 2), écrit par
# printf et haché par md5sum (GNU coreutils), hors de R ; octets des doubles de
# struct.pack('<d', v).hex() (Python 3.13) :
#   tablexp canonique 2<TAB>3<TAB>8
#   #cause_sortie<TAB>character / "deces" / "en_cours" / NA
#   #date_entree<TAB>Date / 2020-03-01 / 2016-05-20 / 2024-02-29
#   #date_naissance<TAB>Date / 1960-07-01 / 1945-10-15 / 1964-02-29
#   #date_sortie<TAB>Date / NA / 2019-02-10 / 2024-12-31
#   #id_contrat<TAB>double / 000000000000f03f / 0000000000000040 / 000000b08ef01b42
#   #id_tete<TAB>integer / 1 / NA / 3
#   #segment<TAB>character / "a\"b" / "c\\d\te" / "été" (UTF-8)
#   #sexe<TAB>factor / "H" / "F" / "H"
# (381 octets, LF, md5 2264ac10aa5504caec70eb1f97b2fb76 ; avant #35, doubles
# en %.17g « 1 / 2 / 30000000000 » : 346 octets, md5
# 80e1ed7c22b2c1b6086260ce4490d64c).
EMP <- data.frame(c = c("deces", "en_cours", NA), e = D(c("2020-03-01", "2016-05-20", "2024-02-29")),
                  n = D(c("1960-07-01", "1945-10-15", "1964-02-29")), s = D(c(NA, "2019-02-10", "2024-12-31")),
                  ic = c(1, 2, 3e10), it = c(1L, NA, 3L), sg = c("a\"b", "c\\d\te", "été"),
                  sx = factor(c("H", "F", "H")), autre = 1:3, stringsAsFactors = FALSE)
Encoding(EMP$sg) <- "UTF-8"
ROLES_EMP <- c(sexe = "sx", segment = "sg", id_tete = "it", id_contrat = "ic", date_sortie = "s",
               date_naissance = "n", date_entree = "e", cause_sortie = "c")
empreinte_donnees <- tablexp:::empreinte_donnees
verifier("empreinte (valeur calculée à la main par printf et md5sum, hors R) : 2264ac10aa5504caec70eb1f97b2fb76",
         identical(empreinte_donnees(EMP, ROLES_EMP), "2264ac10aa5504caec70eb1f97b2fb76"))
verifier("empreinte : texte canonique de 381 octets, sans CR", {
  fch <- tempfile()
  tablexp:::texte_canonique(EMP, ROLES_EMP, fch)
  o <- readBin(fch, "raw", 1000L)
  unlink(fch)
  length(o) == 381L && !any(o == as.raw(0x0d))
})
verifier("empreinte : indépendante du nom des colonnes et des colonnes non déclarées, sensible à l'ordre des lignes et aux valeurs", {
  e2 <- EMP; names(e2)[names(e2) == "ic"] <- "contrat"; r2 <- ROLES_EMP; r2[["id_contrat"]] <- "contrat"
  e2$autre <- 7:9
  e3 <- EMP[3:1, ]; e4 <- EMP; e4$ic[1] <- 1 + 2^-40
  identical(empreinte_donnees(e2, r2), "2264ac10aa5504caec70eb1f97b2fb76") &&
    !identical(empreinte_donnees(e3, ROLES_EMP), "2264ac10aa5504caec70eb1f97b2fb76") &&
    !identical(empreinte_donnees(e4, ROLES_EMP), "2264ac10aa5504caec70eb1f97b2fb76")
})
verifier("empreinte : zéro négatif normalisé (-0 et 0 donnent la même empreinte)", {
  a <- data.frame(x = c(0, 1)); b <- data.frame(x = c(-0, 1))
  identical(empreinte_donnees(a, c(id_contrat = "x")), empreinte_donnees(b, c(id_contrat = "x")))
})
verifier("empreinte : chaîne au codage bytes -> refus chaine_codage_bytes", {
  z <- "é"; Encoding(z) <- "bytes"
  leve_refus(empreinte_donnees(data.frame(x = c("a", z), stringsAsFactors = FALSE), c(segment = "x")),
             "chaine_codage_bytes")
})
verifier("empreinte : chaîne marquée UTF-8 invalide -> refus chaine_non_utf8", {
  z <- rawToChar(as.raw(c(0x61, 0xff))); Encoding(z) <- "UTF-8"
  leve_refus(empreinte_donnees(data.frame(x = c("a", z), stringsAsFactors = FALSE), c(segment = "x")),
             "chaine_non_utf8")
})
verifier("empreinte de la fiche = empreinte_donnees des données reçues (avant exclusions)",
         identical(x$fiche$empreintes$donnees, empreinte_donnees(BASE, ROLES)))

# --- empreinte du résultat (ADR 0011, point 11 ; cinquième annotation du 20/10/2026 ; #67) ---
#
# Natures : identité exacte (deux constructions, rejeu) ; valeur calculée à la
# main par un autre outil (texte du petit objet XT écrit et haché en Python,
# hashlib.md5, struct.pack('<d', x).hex() pour les doubles, hors R : 1057
# octets, md5 62ba547dde2bde7096af769a0af2a372) ; témoins de sensibilité et
# d'insensibilité sur des copies.
empreinte_resultat <- tablexp:::empreinte_resultat
# Double suivant d'un ulp (mot de poids faible des octets IEEE 754 + 1 ; v
# fini, non nul, de mot faible inférieur à .Machine$integer.max).
ulp_suivant <- function(v) {
  i <- readBin(writeBin(v, raw(), size = 8L, endian = "little"), "integer", n = 2L, size = 4L, endian = "little")
  i[1L] <- i[1L] + 1L
  readBin(writeBin(i, raw(), size = 4L, endian = "little"), "double", size = 8L, endian = "little")
}
verifier("empreinte du résultat (identité exacte) : égale sur deux constructions et au rejeu de la fiche, recalculée égale sur l'objet",
         identical(construire_table(BASE, ROLES, plan_type())$fiche$empreintes$resultat, x$fiche$empreintes$resultat) &&
           identical(construire_table(BASE, f$roles, f$plan, f$provenance)$fiche$empreintes$resultat,
                     x$fiche$empreintes$resultat) &&
           identical(empreinte_resultat(x), x$fiche$empreintes$resultat))
verifier("empreinte du résultat : inchangée quand execution, fiche$versions, fiche$plateforme, resultat, code ou statut_resultat_code changent", {
  y <- x
  y$execution <- list(debut = Sys.time() + 3600, duree_secondes = 1e9)
  y$fiche$versions <- list(tablexp = "9.9.9", R = "R version 0")
  y$fiche$plateforme$machine <- "autre"; y$fiche$plateforme$blas <- "autre BLAS"
  y$fiche$plateforme$bibliotheque_c <- "autre bibliothèque C"
  y$fiche$empreintes$resultat <- "0"; y$fiche$empreintes$code <- NA_character_
  y$fiche$empreintes$statut_resultat_code <- "autre"
  identical(empreinte_resultat(y), x$fiche$empreintes$resultat)
})
verifier("empreinte du résultat : fiche$plateforme$bibliotheque_c ajouté, changé ou retiré ne la change pas ; version_fiche incrémentée la change (#77)", {
  p <- x$fiche$plateforme
  sans <- x; sans$fiche$plateforme$bibliotheque_c <- NULL
  autre <- x; autre$fiche$plateforme$bibliotheque_c <- tablexp:::MENTION_BIBLIOTHEQUE_C_NON_RELEVEE
  v3 <- x; v3$fiche$version_fiche <- 3L
  identical(names(p), c("sysname", "release", "machine", "blas", "lapack", "bibliotheque_c")) &&
    identical(empreinte_resultat(sans), x$fiche$empreintes$resultat) &&
    identical(empreinte_resultat(autre), x$fiche$empreintes$resultat) &&
    identical(x$fiche$version_fiche, tablexp:::VERSION_FICHE) && identical(tablexp:::VERSION_FICHE, 8L) &&
    !identical(empreinte_resultat(v3), x$fiche$empreintes$resultat)
})
verifier("empreinte du résultat (témoin) : changée par un ulp d'un double du périmètre (exposition_jours[1]), et par la représentation", {
  y <- x
  v <- y$etapes$exposition$resultat$exposition$exposition_jours[1L]
  w <- ulp_suivant(v)
  y$etapes$exposition$resultat$exposition$exposition_jours[1L] <- w
  z <- x; z$fiche$empreintes$representation_resultat <- "tablexp resultat 0"
  w != v && abs(w - v) <= abs(v) * 2^-52 && !identical(empreinte_resultat(y), x$fiche$empreintes$resultat) &&
    !identical(empreinte_resultat(z), x$fiche$empreintes$resultat)
})
verifier("empreinte du résultat (témoin) : changée par l'empreinte des données, le plan et les rôles (dans le périmètre)", {
  a <- x; a$fiche$empreintes$donnees <- "0"
  b <- x; b$fiche$plan$delai_declaration <- 1
  r <- x; names(r$fiche$roles)[1L] <- "autre"
  length(unique(c(x$fiche$empreintes$resultat, empreinte_resultat(a), empreinte_resultat(b), empreinte_resultat(r)))) == 4L
})
XT <- structure(list(
  table = NULL,
  etapes = list(donnees = list(resultat = list(
                  lignes_conservees = structure(data.frame(t = as.POSIXct(0, origin = "1970-01-01", tz = "UTC"),
                                                           f = factor("a")), simulation = list(graine = 1L)),
                  numeros_conserves = 1L)),
                e = list(v = c(0.95, -0, NA, NaN, Inf, -Inf), n = c(a = 1L, b = NA), d = D(c("2024-02-29", NA)),
                         f = factor(c("y", "x")))),
  avertissements = data.frame(code = tablexp:::texte_moteur(c("é", NA)), nombre = c(2L, 0L), stringsAsFactors = FALSE),
  fiche = list(versions = list(R = "x"), plateforme = list(s = "y"),
               empreintes = list(algorithme = "md5", representation_resultat = "tablexp resultat 1",
                                 resultat = "z", code = NA_character_, statut_resultat_code = "s"),
               ok = TRUE, l = list(1.5, "a\tb\"c")),
  execution = list(debut = 1)), class = "construction")
verifier(paste("empreinte du résultat (valeur calculée à la main, hors R, Python) : 62ba547dde2bde7096af769a0af2a372",
               "(doubles en octets, jetons, -0, Date, facteur, chaînes échappées, data.frame, liste sans noms ;",
               "lignes_conservees, versions, plateforme, trois champs d'empreinte et execution hors du texte)"),
         identical(empreinte_resultat(XT), "62ba547dde2bde7096af769a0af2a372"))
# Valeur sous la classe suivi : texte de XT ci-dessus, première ligne remplacée
# par « tablexp suivi 1 », haché en Python (hashlib.md5), hors de R.
verifier("empreinte du résultat d'un objet suivi (#658 ; ADR 0029, point 6.5) : première ligne propre (valeur calculée hors R : 1aadab072a7b60527da2a97a99605e83), même périmètre ; classe reçue autre que la classe attendue, ou classe attendue inconnue -> erreur de programmation", {
  msg <- function(expr) tryCatch({ force(expr); "" }, refus_tablexp = function(e) "refus", error = function(e) conditionMessage(e))
  s <- XT; class(s) <- "suivi"
  h <- s; h$execution <- NULL; h$fiche$versions <- list(R = "z"); h$etapes$donnees$resultat$lignes_conservees <- NULL
  identical(empreinte_resultat(s, "suivi"), "1aadab072a7b60527da2a97a99605e83") &&
    identical(empreinte_resultat(h, "suivi"), "1aadab072a7b60527da2a97a99605e83") &&
    identical(empreinte_resultat(XT, "construction"), empreinte_resultat(XT)) &&
    identical(msg(empreinte_resultat(s)), "empreinte_resultat() : objet de classe suivi au lieu de construction (erreur de programmation).") &&
    identical(msg(empreinte_resultat(XT, "suivi")), "empreinte_resultat() : objet de classe construction au lieu de suivi (erreur de programmation).") &&
    grepl("erreur de programmation", msg(empreinte_resultat(structure(unclass(XT), class = "autre"), "autre")), fixed = TRUE)
})
verifier("empreinte du résultat : lignes_conservees hors du périmètre (colonne, classe, attribut ou noms de lignes de l'entrée sans effet ; M71, Q1, #67)", {
  y <- x
  lc <- y$etapes$donnees$resultat$lignes_conservees
  lc$autre <- as.POSIXct(0, origin = "1970-01-01", tz = "UTC"); attr(lc, "simulation") <- list(a = 1); attr(lc, "foo") <- 1
  y$etapes$donnees$resultat$lignes_conservees <- lc
  identical(empreinte_resultat(y), x$fiche$empreintes$resultat)
})
# retirer() de empreinte_resultat() ignore un chemin absent : un champ renommé
# rentrerait en silence dans le périmètre (son contenu, la version de R par
# exemple, ferait varier l'empreinte). Chaque chemin de CHEMINS_HORS_RESULTAT
# existe donc dans une construction sans brut et dans une avec brut (poisson,
# binomial ; kaplan_meier) ; execution, ajouté après le calcul de l'empreinte,
# est le seul absent de l'objet que reçoit empreinte_resultat().
verifier("empreinte du résultat : chaque chemin de CHEMINS_HORS_RESULTAT, sauf execution, existe dans une construction sans brut, avec brut, avec kaplan_meier", {
  existe <- function(v, segments) {
    for (sg in segments) { if (!is.list(v) || !sg %in% names(v)) return(FALSE); v <- v[[sg]] }
    TRUE
  }
  chemins <- setdiff(tablexp:::CHEMINS_HORS_RESULTAT, "execution")
  etapes_brut <- function(est) {
    e <- plan_type()$etapes; e$brut <- list(estimateurs = est, niveau = 0.95); modifier(plan_type(), etapes = e)
  }
  plans <- list(plan_type(), etapes_brut(c("poisson", "binomial")), etapes_brut("kaplan_meier"))
  length(chemins) == length(tablexp:::CHEMINS_HORS_RESULTAT) - 1L && "execution" %in% tablexp:::CHEMINS_HORS_RESULTAT &&
    all(vapply(plans, function(pl) {
      z <- construire_table(BASE, ROLES, pl)
      all(vapply(strsplit(chemins, "/", fixed = TRUE), function(sg) existe(z, sg), logical(1L))) && "execution" %in% names(z)
    }, logical(1L)))
})
verifier("empreinte du résultat : attribut inattendu (dont simulation hors de lignes_conservees), classe autre que construction ou valeur sans écriture -> erreur de programmation", {
  msg <- function(expr) tryCatch({ force(expr); "" }, refus_tablexp = function(e) "refus", error = function(e) conditionMessage(e))
  prog <- function(m) grepl("erreur de programmation", m, fixed = TRUE)
  a <- x; attr(a$etapes$exposition$resultat$exposition, "foo") <- 1
  b <- x; attr(b$etapes$donnees$resultat$observations, "simulation") <- list(a = 1)
  c_ <- x; class(c_) <- c("construction", "autre")
  d <- x; d$etapes$exposition$resultat$exposition$age <- as.POSIXct(0, origin = "1970-01-01", tz = "UTC")
  e <- x; attr(e$fiche$roles, "foo") <- "x"
  all(vapply(list(msg(empreinte_resultat(a)), msg(empreinte_resultat(b)), msg(empreinte_resultat(c_)),
                  msg(empreinte_resultat(unclass(x))), msg(empreinte_resultat(d)), msg(empreinte_resultat(e))), prog, NA))
})
verifier("empreinte du résultat : colonne de rôle catégorie en facteur admise (type factor, libellés), niveaux permutés sans effet", {
  b1 <- BASE; b1$sexe <- factor(b1$sexe, levels = c("H", "F"))
  b2 <- BASE; b2$sexe <- factor(b2$sexe, levels = c("F", "H"))
  e1 <- construire_table(b1, ROLES, plan_type())$fiche$empreintes$resultat
  grepl("^[0-9a-f]{32}$", e1) && identical(e1, construire_table(b2, ROLES, plan_type())$fiche$empreintes$resultat)
})
# Attributs de colonne de l'entrée (label) sur chaque colonne de rôle, dans
# les deux unités (#67, M71, Q4) : la construction est acceptée et son
# empreinte égale celle de la même entrée sans attribut (observations recopie
# les colonnes par sous-indiçage, qui retire ces attributs).
for (u in c("tete", "contrat")) {
  r_u <- if (u == "tete") ROLES else ROLES[names(ROLES) != "id_tete"]
  verifier(sprintf("empreinte du résultat, unité %s : attribut label sur chaque colonne de rôle -> construction acceptée, empreinte égale à celle sans attribut", u), {
    ref_u <- construire_table(BASE, r_u, plan_type())
    ok <- identical(ref_u$fiche$unite_observation, u)
    for (col in unname(r_u)) {
      b <- BASE; attr(b[[col]], "label") <- "Libellé"
      e <- tryCatch(construire_table(b, r_u, plan_type())$fiche$empreintes$resultat, error = function(err) conditionMessage(err))
      ok <- ok && identical(e, ref_u$fiche$empreintes$resultat)
    }
    ok
  })
}
# Unité contrat avec id_tete déclaré (transition en_cours -> rachat, rôles
# complets) : la copie id_t[i] d'observations est exercée (audit de #67).
PLAN_RACHAT <- modifier(plan_type(), transition = RA)
verifier("empreinte du résultat, unité contrat avec id_tete déclaré : attribut label sur la colonne de tête -> construction acceptée, empreinte égale à celle sans attribut", {
  x0 <- construire_table(BASE, ROLES, PLAN_RACHAT)
  b <- BASE; attr(b$tete, "label") <- "Libellé"
  e <- tryCatch(construire_table(b, ROLES, PLAN_RACHAT)$fiche$empreintes$resultat, error = function(err) conditionMessage(err))
  identical(x0$fiche$unite_observation, "contrat") && "id_tete" %in% names(x0$etapes$donnees$resultat$observations) &&
    identical(e, x0$fiche$empreintes$resultat)
})
# Colonne d'identifiant portant l'attribut names (data.frame construit par
# list2DF) : data.frame() en tirait les noms de lignes d'observations, que
# l'empreinte du résultat refuse (régression de #67, revue finale). La
# construction aboutit, observations porte des noms de lignes automatiques,
# l'entrée est intacte et l'empreinte égale celle de l'entrée sans noms.
# Les deux premiers cas échouaient avant la correction ; le troisième
# (id_tete recopiée par `$<-` en unité contrat) aboutissait déjà et protège
# ce chemin.
for (cas_ in list(list("tete", "tete", plan_type(), ROLES),
                  list("contrat", "contrat", PLAN_RACHAT, ROLES),
                  list("contrat", "tete", PLAN_RACHAT, ROLES))) {
  verifier(sprintf("empreinte du résultat, unité %s, colonne %s portant names (list2DF) -> construction acceptée, noms de lignes d'observations automatiques, entrée intacte, empreinte égale à celle sans names",
                   cas_[[1L]], cas_[[2L]]), {
    l <- as.list(BASE); l[[cas_[[2L]]]] <- setNames(l[[cas_[[2L]]]], paste0("n", seq_len(nrow(BASE))))
    b <- list2DF(l); b0 <- b
    x0 <- construire_table(BASE, cas_[[4L]], cas_[[3L]])
    x <- tryCatch(construire_table(b, cas_[[4L]], cas_[[3L]]), error = function(err) conditionMessage(err))
    !is.null(names(b[[cas_[[2L]]]])) && is.list(x) && identical(x$fiche$unite_observation, cas_[[1L]]) &&
      identical(attr(x$etapes$donnees$resultat$observations, "row.names"), seq_len(nrow(x$etapes$donnees$resultat$observations))) &&
      identical(b, b0) && identical(x$fiche$empreintes$resultat, x0$fiche$empreintes$resultat)
  })
}
# Facteurs de rôle catégorie (sexe ; segment segmenté) recopiés normalisés
# dans observations (#67, M72), dans les deux unités : contrasts, sous-classe
# ou sous-classe d'ordered -> construction acceptée, empreinte égale à celle du
# facteur simple (de l'ordered) aux mêmes libellés.
BASE_SEG <- BASE; BASE_SEG$seg <- c("A", "B", "A", "A")
ROLES_SEG <- c(ROLES, segment = "seg")
for (u_ in list(list("tête", plan_type()), list("contrat", PLAN_RACHAT))) {
  for (r_ in list(list("sexe", "sexe"), list("segment", "seg"))) {
    verifier(sprintf("empreinte du résultat, unité %s, %s en facteur avec contrasts, de sous-classe mafac/factor ou x/ordered/factor -> construction acceptée, empreinte égale à celle du facteur simple (de l'ordered)",
                     u_[[1L]], r_[[1L]]), {
      pl <- u_[[2L]]
      if (r_[[1L]] == "segment") pl$segmentation <- "segment"
      col <- r_[[2L]]
      emp <- function(v) {
        b <- BASE_SEG; b[[col]] <- v
        tryCatch(construire_table(b, ROLES_SEG, pl)$fiche$empreintes$resultat, error = function(err) conditionMessage(err))
      }
      fs <- factor(BASE_SEG[[col]]); fo <- factor(BASE_SEG[[col]], ordered = TRUE)
      ct <- fs; contrasts(ct) <- contr.sum(2)
      sc <- fs; class(sc) <- c("mafac", "factor")
      so <- fo; class(so) <- c("x", "ordered", "factor")
      ef <- emp(fs); eo <- emp(fo)
      grepl("^[0-9a-f]{32}$", ef) && grepl("^[0-9a-f]{32}$", eo) &&
        identical(emp(ct), ef) && identical(emp(sc), ef) && identical(emp(so), eo)
    })
  }
}
verifier("texte de la fiche : facteur toujours refusé en forme texte (grammaire 1), admis en forme empreinte", {
  o <- list(f = factor("a"))
  leve_refus(tablexp:::texte_objet(o, "t", character(0)), "serialisation_impossible") &&
    is.raw(tablexp:::texte_objet(o, "t", character(0), "empreinte"))
})
verifier("texte empreinté : facteur admis seulement de classe exactement factor ou c(ordered, factor) ; c(factor, x) et c(ordered, factor, x) refusés", {
  sous <- function(cl) { f <- factor(c("a", "b")); class(f) <- cl; list(f = f) }
  leve_refus(tablexp:::texte_objet(sous(c("factor", "x")), "t", character(0), "empreinte"), "serialisation_impossible") &&
    leve_refus(tablexp:::texte_objet(sous(c("ordered", "factor", "x")), "t", character(0), "empreinte"), "serialisation_impossible") &&
    is.raw(tablexp:::texte_objet(sous("factor"), "t", character(0), "empreinte")) &&
    is.raw(tablexp:::texte_objet(sous(c("ordered", "factor")), "t", character(0), "empreinte"))
})

# --- empreinte du code (option (iv), M70 ; cinquième annotation du 20/10/2026, (c) ; #67) ---
#
# Nature : valeur recalculée par un autre outil (md5sum de GNU coreutils, sur
# R/*.R de la racine installée par la batterie), ou à défaut recalculée en R
# sans empreinte_sources().
recalcul_code <- function(racine) {
  fichiers <- list.files(file.path(racine, "R"))
  fichiers <- fichiers[grepl("[.]R$", fichiers, useBytes = TRUE)]
  # Tri par l'hexadécimal des octets, indépendant du moteur (#131).
  hex <- vapply(fichiers, function(n) paste(sprintf("%02x", as.integer(charToRaw(n))), collapse = ""), "")
  fichiers <- fichiers[order(hex, method = "radix")]
  md5 <- unname(tools::md5sum(file.path(racine, "R", fichiers)))
  t <- tempfile(); on.exit(unlink(t))
  writeBin(charToRaw(paste0(md5, "  R/", fichiers, "\n", collapse = "")), t)
  unname(tools::md5sum(t))
}
CODE <- tablexp:::EMPREINTE_CODE
verifier("empreinte du code : non NA, égale au recalcul en R sur R/*.R de la racine installée, et à fiche$empreintes$code",
         is.character(CODE) && length(CODE) == 1L && !is.na(CODE) && identical(CODE, recalcul_code(RACINE)) &&
           identical(f$empreintes$code, CODE))
# -t : mode texte explicite ; le md5sum de Rtools (MSYS2) écrit par défaut en mode binaire
# et préfixe les noms par « * » (#101). Le second md5sum lit l'entrée standard, dont seul le
# premier champ importe : son mode ne change pas le condensé.
if (nzchar(Sys.which("md5sum")) && nzchar(Sys.which("sh"))) {
  verifier("empreinte du code (autre outil) : égale à `LC_ALL=C md5sum -t R/*.R | md5sum` à la racine installée", {
    s <- system2("sh", c("-c", shQuote(sprintf("cd %s && LC_ALL=C md5sum -t R/*.R | md5sum", shQuote(RACINE)))), stdout = TRUE)
    identical(sub(" .*$", "", s), CODE)
  })
} else cat("  (md5sum ou sh absent : comparaison à l'autre outil non faite ; recalcul en R seulement)\n")
verifier("empreinte du code : R/ ne contient que des fichiers *.R (R CMD INSTALL évalue aussi .r, .S, .s, .q)",
         all(grepl("[.]R$", list.files(file.path(RACINE, "R"), all.files = TRUE, no.. = TRUE))))
verifier("empreinte du code : sources introuvables -> NA (sans DESCRIPTION, autre paquet, sans R/rapport.R, fichier illisible), statut nommé ; racine conforme -> recalcul", {
  es <- tablexp:::empreinte_sources
  r <- tempfile("racine_"); dir.create(file.path(r, "R"), recursive = TRUE)
  sans_description <- es(r)
  writeLines(c("Package: autre", "Version: 1"), file.path(r, "DESCRIPTION"))
  autre <- es(r)
  writeLines(c("Package: tablexp", "Version: 1"), file.path(r, "DESCRIPTION"))
  sans_rapport <- es(r)
  writeLines("x <- 1", file.path(r, "R", "rapport.R")); writeLines("y <- 2", file.path(r, "R", "a.R"))
  writeLines("z <- 3", file.path(r, "R", "b.r"))
  st <- tablexp:::statut_empreintes(NA_character_)
  conforme <- es(r); attendu <- recalcul_code(r)
  # Fichier illisible (lien cassé) : md5sum rend NA -> NA (audit de #67).
  casse <- if (isTRUE(file.symlink(file.path(r, "absent.R"), file.path(r, "R", "z.R")))) es(r) else NA_character_
  unlink(r, recursive = TRUE)
  is.na(sans_description) && is.na(autre) && is.na(sans_rapport) && identical(conforme, attendu) && is.na(casse) &&
    grepl("code : non calculée, sources introuvables à l'installation", st, fixed = TRUE) &&
    startsWith(st, "résultat : témoin d'identité sur la même machine seulement (E3.6, E4.6)") &&
    identical(Encoding(st), "UTF-8") && !grepl("introuvables", tablexp:::statut_empreintes("0"), fixed = TRUE)
})

# Nom de R/ qui n'est pas de l'UTF-8 valide (#131). Avant : list.files(pattern =)
# écartait ce fichier en silence sous une locale UTF-8 (mesuré à 5e4f92d : deux
# empreintes différentes sous C et sous C.UTF-8) ; puis sort(method = "radix")
# levait « Character encoding must be UTF-8, Latin-1 or bytes » dès que le
# premier nom n'était pas ASCII (mesuré sur la première version du correctif,
# 2fbe1b6c). Attendu : une seule empreinte, sous toute locale, égale au relevé
# construit ici en octets (noms posés par octets bruts, relevé trié par
# l'hexadécimal des octets, hachage de chaque contenu par un fichier témoin) et à
# `LC_ALL=C md5sum -t R/*.R | md5sum`. Aucun nom ASCII ne précède les noms non
# ASCII parmi les *.R dans l'ordre de list.files() (« rapport.R » et « z.R » viennent
# après « caf... ») : le premier nom lu n'est pas ASCII. Les noms vont de l'octet
# latin-1 isolé à l'UTF-8 valide : l'ordre des octets place « caf\xc3\xa9.R » avant
# « caf\xe9.R ». Une locale par sous-processus (LC_ALL), comme locale_c.R. Sautés
# si le système de fichiers refuse ces noms.
octets_131 <- function(...) as.raw(c(...))
NOMS_131 <- list(rapport.R = charToRaw("rapport.R"), z.R = charToRaw("z.R"),
                 latin1 = c(charToRaw("caf"), octets_131(0xe9), charToRaw(".R")),
                 seul = c(octets_131(0xe9), charToRaw(".R")),
                 utf8 = c(charToRaw("caf"), octets_131(0xc3, 0xa9), charToRaw(".R")),
                 autre = charToRaw("b.r"))
LOCALE_UTF8_131 <- locale_utf8_disponible()
verifier("#131 : une locale UTF-8 est disponible pour les témoins (sinon la moitié des témoins ne porte pas)",
         if (nzchar(LOCALE_UTF8_131)) TRUE else "aucune locale de LOCALES_UTF8 acceptée par Sys.setlocale")
racine_131 <- tempfile("racine_131_"); dir.create(file.path(racine_131, "R"), recursive = TRUE)
writeLines(c("Package: tablexp", "Version: 1"), file.path(racine_131, "DESCRIPTION"))
CONTENUS_131 <- vapply(seq_along(NOMS_131), function(i) sprintf("v%d <- %d\n", i, i), "")
for (i in seq_along(NOMS_131))
  suppressWarnings(try(writeBin(charToRaw(CONTENUS_131[i]), file.path(racine_131, "R", rawToChar(NOMS_131[[i]]))), silent = TRUE))
if (length(list.files(file.path(racine_131, "R"))) == length(NOMS_131)) {
  md5_contenu <- function(texte) { t <- tempfile(); on.exit(unlink(t)); writeBin(charToRaw(texte), t); unname(tools::md5sum(t)) }
  retenus <- setdiff(seq_along(NOMS_131), match("autre", names(NOMS_131)))   # tout sauf b.r
  hex <- vapply(NOMS_131[retenus], function(n) paste(sprintf("%02x", as.integer(n)), collapse = ""), "")
  ordre <- retenus[order(hex, method = "radix")]
  releve <- unlist(lapply(ordre, function(i) c(charToRaw(paste0(md5_contenu(CONTENUS_131[i]), "  R/")), NOMS_131[[i]], octets_131(10L))))
  ATTENDU_131 <- md5_contenu(rawToChar(releve))
  script_131 <- tempfile(fileext = ".R")
  writeLines(c(sprintf("library(tablexp, lib.loc = %s)", deparse(.harnais$bibliotheque)),
               "cat('LOCALE', Sys.getlocale('LC_CTYPE'), '\\n')",
               "cat('EMPREINTE', tablexp:::empreinte_sources(commandArgs(TRUE)[1L]), '\\n')"), script_131)
  sous_locale_131 <- function(locale) {
    r <- executer_rscript(script_131, shQuote(racine_131), env = paste0("LC_ALL=", locale))
    list(statut = r$statut, locale = trimws(sub("^LOCALE ", "", grep("^LOCALE ", r$sortie, value = TRUE))),
         empreinte = trimws(sub("^EMPREINTE ", "", grep("^EMPREINTE ", r$sortie, value = TRUE))))
  }
  verifier("#131 : prémisse du témoin : le premier nom *.R que rend list.files() n'est pas ASCII (le nom en .r, ASCII, est écarté du filtre)", {
    l <- list.files(file.path(racine_131, "R")); l <- l[grepl("[.]R$", l, useBytes = TRUE)]
    grepl("[^ -~]", l[1L], useBytes = TRUE)
  })
  verifier("#131 : le relevé attendu compte 5 fichiers *.R (le nom en .r en est écarté), nom latin-1 isolé compris",
           length(ordre) == 5L && any(vapply(NOMS_131[ordre], identical, NA, NOMS_131$latin1)))
  verifier("#131 : empreinte_sources() sous LC_ALL=C (sous-processus) = relevé en octets, nom non UTF-8 compris", {
    r <- sous_locale_131("C")
    r$statut == 0L && identical(r$locale, "C") && identical(r$empreinte, ATTENDU_131)
  })
  if (nzchar(LOCALE_UTF8_131))
    verifier("#131 : empreinte_sources() sous une locale UTF-8 (sous-processus) = relevé en octets, nom non UTF-8 compris", {
      r <- sous_locale_131(LOCALE_UTF8_131)
      r$statut == 0L && grepl("UTF-?8", r$locale, ignore.case = TRUE) && identical(r$empreinte, ATTENDU_131)
    })
  if (nzchar(Sys.which("md5sum")) && nzchar(Sys.which("sh")) && .Platform$OS.type != "windows")
    verifier("#131 : empreinte_sources() = `LC_ALL=C md5sum -t R/*.R | md5sum` (autre outil), nom non UTF-8 compris",
             { s <- system2("sh", c("-c", shQuote(sprintf("cd %s && LC_ALL=C md5sum -t R/*.R | md5sum", shQuote(racine_131)))), stdout = TRUE)
               identical(sub(" .*$", "", s), ATTENDU_131) })
  unlink(script_131)
} else cat("  [sauté] #131 : le système de fichiers refuse un nom de fichier qui n'est pas de l'UTF-8 valide\n")
unlink(racine_131, recursive = TRUE)

# --- portefeuille simulé (#10) : identités exactes et recoupement -----------

gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
LOI <- list(deces = list(table = gm, facteurs = c(H = 1, F = 0.6)),
            rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
PF <- list(mode = "uniforme", n = 1e5, proportion_hommes = 0.5, age_min = 20, age_max = 75,
           origine = D("2005-01-01"))
SIM <- simuler_portefeuille(LOI, PF, PER, 20261016L)
ROLES_SIM <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
               date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
DELAI <- 90
plan_sim <- function(transition, par_annee = FALSE)
  list(transition = transition, periode = PER, delai_declaration = DELAI,
       segmentation = "sexe",
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
       etapes = list(donnees = list(exclusions = character(0)),
                     exposition = list(convention = "plus_fine", par_annee = par_annee)))
t0 <- Sys.time()
XD <- construire_table(SIM, ROLES_SIM, plan_sim(VD))
duree <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
cat(sprintf("  construire_table, %d têtes simulées, vivant -> décédé : %.1f s\n", nrow(SIM), duree))
XR <- construire_table(SIM, ROLES_SIM, plan_sim(RA))
XA <- construire_table(SIM, ROLES_SIM, plan_sim(VD, par_annee = TRUE))
TD <- XD$etapes$exposition$resultat$exposition
TR <- XR$etapes$exposition$resultat$exposition
TA <- XA$etapes$exposition$resultat$exposition

borne <- as.numeric(PER$fin) - DELAI + 1
deb <- as.numeric(PER$debut)
ent <- as.numeric(SIM$date_entree); sor <- as.numeric(SIM$date_sortie); sor[is.na(sor)] <- Inf
a <- pmax(ent, deb); b <- pmin(sor, borne)
verifier("portefeuille simulé (identité exacte) : exposition totale en jours = somme des max(0, b - a), égalité entière",
         identical(sum(TD$exposition_jours), sum(pmax(0, b - a))) &&
           identical(sum(TR$exposition_jours), sum(pmax(0, b - a))))
verifier("portefeuille simulé (identité exacte) : décès comptés = décès simulés avec debut <= s <= fin - délai",
         identical(sum(TD$evenements),
                   sum(SIM$cause_sortie == "deces" & !is.na(sor) & sor >= deb & sor < borne)))
verifier("portefeuille simulé (identité exacte) : rachats comptés = rachats simulés avec debut <= s <= fin - délai, décès censurés",
         identical(sum(TR$evenements),
                   sum(SIM$cause_sortie == "rachat" & !is.na(sor) & sor >= deb & sor < borne)) &&
           identical(sum(TR$sorties_concurrentes),
                     sum(SIM$cause_sortie == "deces" & !is.na(sor) & sor >= deb & sor < borne)))
verifier("portefeuille simulé (identité exacte) : décès par sexe et par âge = décès simulés par âge au dernier anniversaire (age_revolu)", {
  k <- SIM$cause_sortie == "deces" & !is.na(sor) & sor >= deb & sor < borne
  att <- table(SIM$sexe[k], tablexp:::age_revolu(as.numeric(SIM$date_naissance[k]), sor[k]))
  obs <- TD[TD$evenements > 0, ]
  identical(as.integer(att[cbind(obs$sexe, as.character(obs$age))]), obs$evenements) &&
    sum(att) == sum(obs$evenements)
})
verifier("portefeuille simulé (recoupement : anniversaires par as.Date, âges extrêmes comparés à age_revolu() du module donnees, ligne par ligne) : somme des années d'âge à 1e-12 relatif", {
  i <- which(a < b)
  nai <- as.numeric(SIM$date_naissance)[i]
  xa <- tablexp:::age_revolu(nai, a[i]); xb <- tablexp:::age_revolu(nai, b[i] - 1)
  k <- xb - xa + 1
  r <- rep(seq_along(i), k)
  x <- xa[r] + sequence(k) - 1
  nd <- structure(nai, class = "Date")
  an_n <- as.integer(format(nd, "%Y"))[r]; md <- format(nd, "%m-%d")[r]
  anniv <- function(y) {
    v <- as.Date(sprintf("%04d-%s", y, md), optional = TRUE)
    v[is.na(v)] <- as.Date(sprintf("%04d-03-01", y[is.na(v)]))
    as.numeric(v)
  }
  bas <- anniv(an_n + x); haut <- anniv(an_n + x + 1)
  j <- pmin(b[i][r], haut) - pmax(a[i][r], bas)
  if (!identical(sum(j), sum(TD$exposition_jours))) "jours ligne par ligne différents"
  else proche(sum(TD$exposition_centrale), sum(j / (haut - bas)), rel = 1e-12, abs = 0)
})
verifier("portefeuille simulé (identité exacte) : par_annee, somme sur les années = exposition par âge seul, en jours", {
  s <- aggregate(exposition_jours ~ sexe + age, data = TA, FUN = sum)
  m <- merge(s, TD[c("sexe", "age", "exposition_jours")], by = c("sexe", "age"), all = TRUE)
  !anyNA(m) && identical(m$exposition_jours.x, m$exposition_jours.y) &&
    identical(sum(TA$evenements), sum(TD$evenements))
})
verifier("portefeuille simulé : unité tête, aucune exclusion, aucune cellule d'âge hors de la plage contiguë",
         identical(XD$fiche$unite_observation, "tete") && XD$etapes$donnees$resultat$nombre_lignes_exclues == 0L &&
           all(tapply(TD$age, TD$sexe, function(v) identical(v, seq(min(v), max(v))))))

# --- refus etape_prealable_manquante : préalable absent par étape (#27) ---------
# Attendus écrits à la main (ETAPES$prealable : exposition <- donnees ;
# brut <- donnees, exposition), vecteurs aplatis `etape` et `prealable`
# inchangés.
plan_prealable <- function(...) {
  e <- list(donnees = list(exclusions = character(0)),
            exposition = list(convention = "plus_fine", par_annee = FALSE),
            brut = list(estimateurs = c("poisson", "binomial"), niveau = 0.95))
  modifier(plan_type(), etapes = e[c(...)])
}
verifier("etape_prealable_manquante : exposition et brut sans donnees, préalable absent de chaque étape fautive, message inchangé", {
  r <- refus(valider_plan(plan_prealable("exposition", "brut")))
  identical(r$motif, "etape_prealable_manquante") &&
    identical(conditionMessage(r), "Étape(s) « exposition », « brut » sans son étape préalable « donnees ».") &&
    identical(r$details, list(etape = c("exposition", "brut"), prealable = "donnees",
                              prealables_par_etape = list(exposition = "donnees", brut = "donnees")))
})
verifier("etape_prealable_manquante : brut sans exposition (donnees présente), puis brut seul : préalables absents selon le plan", {
  r <- refus(valider_plan(plan_prealable("donnees", "brut")))
  r2 <- refus(valider_plan(plan_prealable("brut")))
  identical(r$motif, "etape_prealable_manquante") &&
    identical(r$details, list(etape = "brut", prealable = "exposition",
                              prealables_par_etape = list(brut = "exposition"))) &&
    identical(conditionMessage(r2), "Étape(s) « brut » sans ses étapes préalables « donnees », « exposition ».") &&
    identical(r2$details, list(etape = "brut", prealable = c("donnees", "exposition"),
                               prealables_par_etape = list(brut = c("donnees", "exposition"))))
})
verifier("etape_prealable_manquante : seule l'étape fautive figure dans prealables_par_etape (exposition seule fautive, brut non)", {
  r <- refus(valider_plan(plan_prealable("exposition")))
  identical(r$details, list(etape = "exposition", prealable = "donnees",
                            prealables_par_etape = list(exposition = "donnees")))
})
verifier("etape_prealable_manquante : plans à préalables présents toujours admis", {
  p1 <- plan_prealable("donnees", "exposition"); p2 <- plan_prealable("donnees", "exposition", "brut")
  identical(valider_plan(p1), p1) && identical(valider_plan(p2), p2)
})

# --- écriture canonique des valeurs en deux formes (#35 ; ADR 0011, points 2 et 3) ---
#
# Natures des attendus : valeur calculée hors R (octets de struct.pack('<d')
# de Python 3.13 sur les vecteurs de la table de l'ADR 0011), identité exacte
# (aller-retour readBin des seize hexadécimaux), recoupement (MD5 du texte
# attendu d'un échantillon de 10^5 doubles, produit hors R par le juge Python
# de tests/controles/ecriture_doubles.R, qui recoupe 10^6 doubles ligne à
# ligne ; ce contrôle n'est pas une assertion de la batterie).
local({
  ev <- tablexp:::ecrire_valeurs
  texte <- function(x, forme = "empreinte") rawToChar(ev(x, forme, "x")$octets)
  lignes <- function(x, forme = "empreinte") { t <- texte(x, forme); if (nzchar(t)) strsplit(t, "\n", fixed = TRUE)[[1L]] else character(0) }
  octets8 <- function(...) readBin(as.raw(c(...)), "double", n = 1L, size = 8L, endian = "little")

  verifier("écriture des valeurs, forme empreinte : vecteurs de test de l'ADR 0011 (0.95, 1, 0, -0, 1e-9, 5e-324, Inf, -Inf), type double",
           identical(lignes(c(0.95, 1, 0, -0, 1e-9, 5e-324, Inf, -Inf)),
                     c("666666666666ee3f", "000000000000f03f", "0000000000000000", "0000000000000000",
                       "95d626e80b2e113e", "0100000000000000", "Inf", "-Inf")) &&
             identical(ev(1, "empreinte", "x")$type, "double"))
  verifier("écriture des valeurs, forme empreinte : un double s'écrit en seize hexadécimaux minuscules, petit-boutiste, LF final, sans CR",
           identical(texte(0.95), "666666666666ee3f\n") && !grepl("\r", texte(c(1, 2, 3))))
  verifier("écriture des valeurs, forme texte : %.17g, jetons NA, NaN, Inf, -Inf (ADR 0011, point 3.1)",
           identical(lignes(c(0.95, 1, 0, -0, 1e-9, NA, NaN, Inf, -Inf), "texte"),
                     c("0.94999999999999996", "1", "0", "0", "1.0000000000000001e-09", "NA", "NaN", "Inf", "-Inf")))
  verifier("écriture des valeurs, forme empreinte : -0 et 0 donnent les mêmes octets (x + 0)",
           identical(lignes(-0), "0000000000000000") && identical(texte(-0), texte(0)))
  verifier("écriture des valeurs, forme empreinte : signe négatif, sous-normaux, plus petit normal, maximum (octets construits, valeurs calculées hors R)",
           identical(lignes(c(-1, -5e-324, octets8(0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x0f, 0x00), octets8(0, 0, 0, 0, 0, 0, 0x10, 0),
                              .Machine$double.xmax, -.Machine$double.xmax, .Machine$double.xmin)),
                     c("000000000000f0bf", "0100000000000080", "ffffffffffff0f00", "0000000000001000",
                       "ffffffffffffef7f", "ffffffffffffefff", "0000000000001000")))
  verifier("écriture des valeurs, forme empreinte : NA, NA + 1, NaN et 0/0 s'écrivent par jeton, quels que soient leurs octets",
           identical(lignes(c(NA_real_, NA_real_ + 1, NaN, 0 / 0)), c("NA", "NA", "NaN", "NaN")))
  verifier("écriture des valeurs : les octets de NA_real_ et de NA_real_ + 1 diffèrent sous x86-64 (constat de plateforme qui motive les jetons, ADR 0011, point 2.2) ; le jeton est le même",
           {
             o <- function(v) writeBin(v, raw(), size = 8L, endian = "little")
             (Sys.info()[["machine"]] != "x86_64" || (!identical(o(NA_real_), o(NA_real_ + 1)) && !identical(o(NaN), o(0 / 0)))) &&
               identical(texte(NA_real_), texte(NA_real_ + 1)) && identical(texte(NaN), texte(0 / 0))
           })
  verifier("écriture des valeurs : le classement des jetons se lit sur la valeur reçue, non sur x + 0 (décision d'actuary, #35) ; mêmes lignes pour x et x + 0, dans les deux formes", {
    x <- c(NA, NaN, NA + 1, 0 / 0, -0, 0, Inf, -Inf, 1.5)
    cl <- function(v) c(is.na(v) & !is.nan(v), is.nan(v), is.finite(v), v == Inf, v == -Inf)
    identical(cl(x), cl(x + 0)) &&
      identical(lignes(x), c("NA", "NaN", "NA", "NaN", "0000000000000000", "0000000000000000", "Inf", "-Inf", "000000000000f83f")) &&
      identical(lignes(x), lignes(x + 0)) &&
      identical(lignes(x, "texte"), c("NA", "NaN", "NA", "NaN", "0", "0", "Inf", "-Inf", "1.5")) &&
      identical(lignes(x, "texte"), lignes(x + 0, "texte"))
  })
  verifier("écriture des valeurs : un double portant un attribut dim ou names s'écrit comme le vecteur nu, dans les deux formes, avec ou sans non fini (writeBin refuse dim)", {
    v <- c(1, 2.5, 0.95); w <- c(1, NA, 0.95, Inf)
    mat <- function(u) matrix(u, ncol = 1L)
    identical(texte(mat(v)), texte(v)) && identical(texte(mat(w)), texte(w)) && identical(texte(c(a = 1, b = NA)), texte(c(1, NA))) &&
      identical(texte(mat(v), "texte"), texte(v, "texte")) && identical(texte(mat(w), "texte"), texte(w, "texte")) &&
      identical(ev(mat(v), "empreinte", "x")$type, "double")
  })
  verifier("empreinte des données : une colonne double portant un attribut dim a l'empreinte de la colonne nue (finie ou avec NA)", {
    emp <- function(v) { d <- data.frame(i = seq_along(v)); d$x <- v; tablexp:::empreinte_donnees(d, c(id_contrat = "x")) }
    identical(emp(matrix(c(1, 2), 2L)), emp(c(1, 2))) && identical(emp(matrix(c(1, NA), 2L)), emp(c(1, NA)))
  })
  verifier("écriture des valeurs, forme empreinte : mélange de finis et de jetons, positions et ordre conservés (début, milieu, fin, consécutifs)", {
    x <- c(NA, 1, NaN, Inf, 0.95, -Inf, NA, NA, 5e-324, NaN)
    attendu <- c("NA", "000000000000f03f", "NaN", "Inf", "666666666666ee3f", "-Inf", "NA", "NA", "0100000000000000", "NaN")
    identical(lignes(x), attendu) &&
      identical(lignes(c(1, NA)), c("000000000000f03f", "NA")) && identical(lignes(c(NA, 1)), c("NA", "000000000000f03f"))
  })
  verifier("écriture des valeurs, forme empreinte : longueurs limites (vecteur vide, une valeur, uniquement des jetons)",
           identical(ev(numeric(0), "empreinte", "x")$octets, raw(0)) && identical(lignes(NA_real_), "NA") &&
             identical(lignes(c(NA_real_, -Inf)), c("NA", "-Inf")) && identical(lignes(2^-1074), "0100000000000000"))
  verifier("écriture des valeurs : les types autres que double s'écrivent de même dans les deux formes (integer, logical, character, factor, Date)", {
    d <- as.Date(c("2020-03-01", NA))
    cas <- list(c(1L, NA), c(TRUE, NA, FALSE), c("a\"b", NA, "été"), factor(c("H", "F", NA)), d)
    types <- c("integer", "logical", "character", "factor", "Date")
    all(vapply(cas, function(v) identical(ev(v, "empreinte", "x"), ev(v, "texte", "x")), NA)) &&
      identical(vapply(cas, function(v) ev(v, "texte", "x")$type, ""), types)
  })
  verifier("écriture des valeurs : forme inconnue ou mal formée -> refus forme_ecriture_inconnue",
           leve_refus(ev(1, "hexa", "x"), "forme_ecriture_inconnue") && leve_refus(ev(1, NA_character_, "x"), "forme_ecriture_inconnue") &&
             leve_refus(ev(1, c("texte", "empreinte"), "x"), "forme_ecriture_inconnue"))
  verifier("écriture des valeurs : type sans représentation -> refus type_non_canonique dans les deux formes",
           leve_refus(ev(list(1), "empreinte", "x"), "type_non_canonique") && leve_refus(ev(Sys.time(), "texte", "x"), "type_non_canonique"))

  # Échantillon de 10^5 doubles sous graine locale (recette de
  # tests/controles/ecriture_doubles.R) : motifs de 64 bits tirés au hasard et
  # valeurs de runif() transformées par des opérations IEEE exactes.
  echantillon <- function(n, graine) tablexp:::sous_graine(graine, {
    m <- n %/% 2L
    octets <- as.raw(sample.int(256L, 8L * m, replace = TRUE) - 1L)
    brut <- readBin(octets, "double", n = m, size = 8L, endian = "little")
    brut[!is.finite(brut)] <- 0.5
    u <- runif(n - m)
    c(brut, u[seq_len((n - m) %/% 2L)] * 1e6 - 5e5, 1 / u[-seq_len((n - m) %/% 2L)])
  })
  ech <- echantillon(1e5L, 20261019L)
  o <- ev(ech, "empreinte", "x")$octets
  verifier("écriture des valeurs, forme empreinte : échantillon de 10^5 doubles (graine 20261019), MD5 du texte égal à celui du juge Python (struct.pack('<d'), hors R)", {
    f <- tempfile(); writeBin(o, f); m <- unname(tools::md5sum(f)); unlink(f)
    if (length(ech) == 1e5L && identical(m, "b0a409caef68f9219d6b70501c190a4e")) TRUE
    else sprintf("%d doubles, MD5 %s au lieu de b0a409caef68f9219d6b70501c190a4e", length(ech), m)
  })
  verifier("écriture des valeurs, forme empreinte : l'échantillon de 10^5 doubles avec des jetons insérés (début, milieu, fin) s'écrit comme l'échantillon seul, aux jetons près", {
    x <- c(NA, ech[1:50000], NaN, Inf, ech[50001:1e5], -Inf, NA_real_ + 1)
    l <- lignes(x); k <- c(1L, 50002L, 50003L, 100004L, 100005L)
    identical(l[k], c("NA", "NaN", "Inf", "-Inf", "NA")) && identical(l[-k], lignes(ech))
  })
  verifier("écriture des valeurs, forme empreinte : échantillon de 10^5 doubles, aller-retour readBin des hexadécimaux identical() (x + 0)", {
    d <- match(as.integer(o[o != as.raw(0x0a)]), c(48:57, 97:102)) - 1L
    b <- as.raw(d[c(TRUE, FALSE)] * 16L + d[c(FALSE, TRUE)])
    length(o) == 17L * length(ech) && identical(readBin(b, "double", n = length(ech), size = 8L, endian = "little"), ech + 0)
  })

  # Forme « texte » : %.17g correctement arrondi, calculé par tablexp
  # (octets_17g(), #104 ; M148 ; avis d'actuary sur (3b)). Le test n'appelle
  # jamais sprintf() comme juge. Entrées construites par readBin() d'octets ou
  # par des opérations IEEE exactes (divisions par 2, produits d'entiers
  # < 2^53), sans as.numeric() d'un décimal ni libm ; générateur sous
  # sous_graine(). Natures des attendus : valeurs calculées hors de tablexp
  # par deux juges, la glibc (sprintf("%.17g", x + 0) de R 4.3.3, glibc 2.39)
  # et Python 3.13 (format(x + 0.0, '.17g') sur les octets relus par
  # struct.unpack('<d')), identiques entre eux et au moteur (T1 : textes
  # écrits en dur ; T2, T3 : MD5 du texte attendu, produits par les scripts
  # de l'avis d'actuary, q3/temoins.R et q3/t3.R, sur le prototype de
  # tests/mesures/ecriture_17g/ecriture_17g.R) ; recoupement hors batterie
  # sur plus de 10^6 doubles par tests/controles/ecriture_doubles_texte.R, qui
  # recalcule ces MD5 et les compare à ceux-ci (non une assertion de la
  # batterie).
  de_hex <- function(h) readBin(as.raw(strtoi(substring(h, seq(15L, 1L, -2L), seq(16L, 2L, -2L)), 16L)),
                                "double", n = 1L, size = 8L, endian = "little")
  md5_texte <- function(o) { f <- tempfile(); writeBin(o, f); m <- unname(tools::md5sum(f)); unlink(f); m }
  verifier("écriture %.17g, T1 : 29 doubles construits par leurs octets (sous-normaux, bornes, frontières de notation, égalités exactes, voisins), texte des deux juges glibc et Python", {
    cas <- c("0000000000000001", "4.9406564584124654e-324", "8000000000000001", "-4.9406564584124654e-324",
             "000fffffffffffff", "2.2250738585072009e-308", "0010000000000000", "2.2250738585072014e-308",
             "7fefffffffffffff", "1.7976931348623157e+308", "ffefffffffffffff", "-1.7976931348623157e+308",
             "4341c37937e07fff", "9999999999999998", "4341c37937e08000", "10000000000000000",
             "4376345785d89fff", "99999999999999984", "4376345785d8a000", "1e+17",
             "4376345785d8a001", "1.0000000000000002e+17", "3f1a36e2eb1c432d", "0.0001",
             "3f1a36e2eb1c432c", "9.9999999999999991e-05", "3ee4f8b588e368f1", "1.0000000000000001e-05",
             "54b249ad2594c37d", "1e+100", "2b2bff2ee48e0530", "1e-100",
             "4340000000000000", "9007199254740992", "4340000000000001", "9007199254740994",
             "43e0000000000000", "9.2233720368547758e+18", "3ed422927add0ecb", "4.8005694404694591e-06",
             "3ed422927add0ecc", "4.8005694404694599e-06", "3e60000000000000", "2.9802322387695312e-08",
             "4310000000000001", "1125899906842624.2", "3d06849b86a12b9b", "1e-14",
             "5fb317e5ef3ab327", "1e+153", "009c16c5c5253575", "1e-305",
             "0000000000000000", "0", "8000000000000000", "0")
    cas <- matrix(cas, 2L)
    x <- vapply(cas[1L, ], de_hex, 0)
    deux_m25 <- 1; for (i in 1:25) deux_m25 <- deux_m25 / 2
    x <- c(x, 3 * deux_m25)
    attendu <- c(cas[2L, ], "8.9406967163085938e-08")
    l <- lignes(unname(x), "texte")
    if (identical(l, attendu)) TRUE
    else paste(sprintf("%s -> %s", attendu, l)[l != attendu], collapse = " ; ")
  })
  verifier("écriture %.17g, non finis : NA, NA + 1, NaN, -NaN (octets), Inf, -Inf -> NA, NA, NaN, NaN, Inf, -Inf ; longueurs 0 et 1 ; mélange de finis et de non finis, positions conservées", {
    moins_nan <- de_hex("fff8000000000000")
    nf <- c(NA_real_, NA_real_ + 1, NaN, moins_nan, Inf, -Inf)
    un_demi <- de_hex("3fe0000000000000")
    is.nan(moins_nan) &&
      identical(lignes(nf, "texte"), c("NA", "NA", "NaN", "NaN", "Inf", "-Inf")) &&
      identical(ev(numeric(0), "texte", "x")$octets, raw(0)) && identical(tablexp:::octets_17g(numeric(0)), raw(0)) &&
      identical(texte(un_demi, "texte"), "0.5\n") && identical(texte(NA_real_, "texte"), "NA\n") &&
      identical(lignes(c(nf[1:3], un_demi, -0, nf[4:6], -un_demi, de_hex("0000000000000001")), "texte"),
                c("NA", "NA", "NaN", "0.5", "0", "NaN", "Inf", "-Inf", "-0.5", "4.9406564584124654e-324"))
  })
  # Règle unique des jetons des non finis (#118, ADR 0011, point 2.2) : les
  # formes « empreinte » et « texte » écrivent le même jeton pour chaque non
  # fini, y compris les NA et NaN à charge utile (octets construits par
  # readBin(), sans opération qui les altère). Jeton attendu, écrit en dur d'après
  # is.nan() / is.na() de R 4.3.3 (mesuré) : un NaN de mot bas 1954 (0x7a2) est un
  # NA ; les autres motifs sont des NaN. Ce classement est celui de R (R_IsNA,
  # « True for R's NA only », R_ext/Arith.h), non une règle de l'ADR 0011 : le
  # test est le témoin d'un changement de R (avis d'actuary du 05/11/2026).
  verifier("jetons des non finis : formes « empreinte » et « texte » identiques sur NA, NaN, Inf, -Inf et 8 motifs de NaN à charge utile, seuls ou mêlés à des finis", {
    motifs <- c("7ff8000000000000" = "NaN", "fff8000000000000" = "NaN", "7ff8000000000001" = "NaN",
                "7ff80000000007a2" = "NA", "fff80000000007a2" = "NA", "7ff00000000007a2" = "NA",
                "7ff0000000000001" = "NaN", "fff0000000000001" = "NaN")
    pl <- vapply(names(motifs), de_hex, 0, USE.NAMES = FALSE)
    nf <- c(NA_real_, NA_real_ + 1, NaN, pl, Inf, -Inf)
    attendu <- c("NA", "NA", "NaN", unname(motifs), "Inf", "-Inf")
    melange <- c(0.5, nf, -2, nf[1L], 3)
    nfm <- !is.finite(melange)
    lm <- lignes(melange, "empreinte"); lt <- lignes(melange, "texte")
    identical(lignes(nf, "empreinte"), attendu) && identical(lignes(nf, "texte"), attendu) &&
      length(lm) == length(melange) && length(lt) == length(melange) &&
      identical(lm[nfm], lt[nfm]) && identical(lt[nfm], c(attendu, "NA"))
  })
  verifier("écriture %.17g : .Random.seed inchangé après l'écriture (aucun tirage)", {
    graine <- function() if (exists(".Random.seed", globalenv())) get(".Random.seed", globalenv())
    avant <- graine()
    ev(c(ech[1:1000], NA, NaN, Inf), "texte", "x")
    identical(graine(), avant)
  })
  verifier("écriture %.17g, table des puissances : constante d'installation égale à son recalcul (identical), 2 098 lignes, 108 tranches au plus, tranches entières dans [0, 10^7), ligne 1075 égale à 1", {
    tp <- tablexp:::PUISSANCES_TRANCHES
    tr <- tp$tranches
    identical(tp, tablexp:::table_puissances_tranches()) && nrow(tr) == 2098L && length(tp$longueur) == 2098L &&
      max(tp$longueur) == 108L && ncol(tr) == 108L && all(tr >= 0 & tr < 1e7 & tr == floor(tr)) &&
      tp$longueur[1075L] == 1L && identical(tr[1075L, ], c(1, rep(0, 107L)))
  })
  verifier("écriture %.17g, T2 : égalités exactes énumérées sans générateur (m impair, m·5^n dans [10^17, 10^18), n de 2 à 25, x = m·2^-n), voisins à ±1 ulp et opposés : 121 308 doubles, MD5 du texte des juges", {
    # Construction de q3/temoins.R (témoin A de l'avis d'actuary), recopiée.
    puissance <- function(b, n) { p <- 1; for (i in seq_len(n)) p <- p * b; p }
    dix17 <- puissance(10, 17); dix18 <- puissance(10, 18); deux53 <- puissance(2, 53); deux32 <- puissance(2, 32)
    egalites <- unlist(lapply(2:25, function(n) {
      p5 <- puissance(5, n)
      d2 <- 1; for (i in seq_len(n)) d2 <- d2 / 2
      lo <- ceiling(dix17 / p5); hi <- min(floor(dix18 / p5), deux53 - 1)
      while (lo * p5 < dix17) lo <- lo + 1
      while (hi * p5 >= dix18) hi <- hi - 1
      if (lo %% 2 == 0) lo <- lo + 1
      if (hi %% 2 == 0) hi <- hi - 1
      nb <- (hi - lo) / 2 + 1
      m <- if (nb <= 1000) seq(lo, hi, by = 2) else unique(c(lo + 2 * floor((0:999) * ((nb - 1) / 999)), lo + 2, hi - 2))
      m * d2
    }))
    # Voisins à ±1 ulp par les bits : mots de 32 bits (hi, lo) des octets
    # petit-boutistes, lo ± 1 avec report sur hi.
    mots <- function(v) {
      o <- matrix(as.integer(writeBin(v, raw(), size = 8L, endian = "little")), 8L)
      list(hi = ((o[8L, ] * 256 + o[7L, ]) * 256 + o[6L, ]) * 256 + o[5L, ],
           lo = ((o[4L, ] * 256 + o[3L, ]) * 256 + o[2L, ]) * 256 + o[1L, ])
    }
    de_mots <- function(hi, lo) {
      o <- matrix(as.raw(0), 8L, length(hi))
      for (k in 1:4) { o[k, ] <- as.raw(lo %% 256); lo <- lo %/% 256 }
      for (k in 5:8) { o[k, ] <- as.raw(hi %% 256); hi <- hi %/% 256 }
      readBin(as.vector(o), "double", n = length(hi), size = 8L, endian = "little")
    }
    voisin <- function(v, k) {
      w <- mots(v); lo <- w$lo + k; hi <- w$hi
      b <- lo < 0; lo[b] <- lo[b] + deux32; hi[b] <- hi[b] - 1
      b <- lo >= deux32; lo[b] <- lo[b] - deux32; hi[b] <- hi[b] + 1
      de_mots(hi, lo)
    }
    a <- c(egalites, voisin(egalites, -1), voisin(egalites, 1))
    a <- c(a, -a)
    m <- md5_texte(ev(a, "texte", "x")$octets)
    if (length(a) == 121308L && identical(m, "984842c362108e4bae2a28ee0b3332bc")) TRUE
    else sprintf("%d doubles, MD5 %s au lieu de 984842c362108e4bae2a28ee0b3332bc", length(a), m)
  })
  verifier("écriture %.17g, T3 : échantillon de 10^5 doubles « bits seulement » (graine 20261019, recette de la forme empreinte), MD5 du texte des juges", {
    m <- md5_texte(ev(ech, "texte", "x")$octets)
    if (identical(m, "eb6320f37c34702827a4b66fa6f0b5c4")) TRUE
    else sprintf("MD5 %s au lieu de eb6320f37c34702827a4b66fa6f0b5c4", m)
  })

  # Empreinte des données : NA et NaN se distinguent ; les variantes d'octets
  # de NA et de NaN ne changent pas l'empreinte.
  verifier("empreinte des données, colonne double : NA et NaN donnent des empreintes différentes ; NA, NA + 1 et NaN, 0/0 donnent la même", {
    emp <- function(v) tablexp:::empreinte_donnees(data.frame(x = v), c(id_contrat = "x"))
    !identical(emp(c(1, NA)), emp(c(1, NaN))) && identical(emp(c(1, NA)), emp(c(1, NA_real_ + 1))) &&
      identical(emp(c(1, NaN)), emp(c(1, 0 / 0))) && !identical(emp(c(1, 2)), emp(c(1, 2 + 2^-51)))
  })
})

# --- écriture des chaînes sans liste d'un vecteur raw par ligne (#22, point 1 ; #67) ---

# Oracle : assemblage d'octets_chaines() avant #22, point 1 (R/rapport.R à
# df74de8, une liste de 3n vecteurs raw puis unlist()), recopié ici et non dans
# le package ; partie de refus omise (inchangée), appliquée à des entrées
# admises. Les cas sont du code texte, évalué ici et dans un sous-processus
# LC_ALL=C : chaînes non ASCII construites depuis leurs octets.
local({
  oracle <- function(x) {
    y <- enc2utf8(x)
    if (!length(y)) return(raw(0))
    valeurs <- unique(y)
    na <- is.na(valeurs)
    esc <- valeurs[!na]
    for (r in list(c("\\", "\\\\"), c("\n", "\\n"), c("\r", "\\r"), c("\t", "\\t"), c("\"", "\\\"")))
      esc <- gsub(r[1L], r[2L], esc, fixed = TRUE, useBytes = TRUE)
    corps <- vector("list", length(valeurs))
    corps[!na] <- lapply(esc, charToRaw)
    corps[na] <- list(charToRaw("NA"))
    i <- match(y, valeurs)
    na_i <- na[i]
    morceaux <- vector("list", 3L * length(y))
    morceaux[seq.int(1L, by = 3L, length.out = length(y))] <-
      ifelse(na_i, list(raw(0)), list(as.raw(0x22)))
    morceaux[seq.int(2L, by = 3L, length.out = length(y))] <- corps[i]
    morceaux[seq.int(3L, by = 3L, length.out = length(y))] <-
      ifelse(na_i, list(as.raw(0x0a)), list(as.raw(c(0x22, 0x0a))))
    unlist(morceaux, use.names = FALSE)
  }
  code_cas <- c(
    "u8 <- function(o) { x <- rawToChar(as.raw(o)); Encoding(x) <- 'UTF-8'; x }",
    "l1 <- rawToChar(as.raw(c(0x63, 0xe9))); Encoding(l1) <- 'latin1'",
    "e <- u8(c(0xc3, 0xa9)); euro <- u8(c(0xe2, 0x82, 0xac))",
    "CAS <- list(character(0), 'a', NA_character_, '', c(NA_character_, NA), c('', '', NA, ''), 'NA',",
    "  c('NA', NA, '\"NA\"', '\"\"', '\"', '\"\"\"'), c('\\\\', '\\n', '\\r', '\\t', '\"', '\\\\\\\\n\"\\r\\t', 'a\"\"\"b', '\\\\\"'),",
    "  c(e, 'x', euro, NA, e, paste0(euro, '\\t', e, '\"')), l1, c(l1, 'a', e, NA), rep(c('ab', NA, 'ab', ''), 50),",
    "  sprintf('C%09d', c(1:500, 500:1)), c(NA, sprintf('T%05d', 1:300), NA), paste0(strrep('z', 5000), '\\t'),",
    "  c(rawToChar(as.raw(c(0x01, 0x7f))), 'fin'))",
    "LIMITES <- c(2^30, 1, 3, 4, 5, 7, 10, 64)",
    "ecarts <- function(nouvelle, oracle) {",
    "  r <- character(0)",
    "  for (k in seq_along(CAS)) for (lim in LIMITES)",
    "    if (!identical(nouvelle(CAS[[k]], 'r', limite = lim), oracle(CAS[[k]]))) r <- c(r, sprintf('cas %d, limite %g', k, lim))",
    "  r",
    "}")
  eval(parse(text = code_cas))
  oc <- tablexp:::octets_chaines
  verifier(sprintf("octets_chaines() : octets identiques à l'oracle avant #22 (liste de 3n raw), %d cas adverses (NA, chaîne vide, non ASCII UTF-8 et latin-1, cinq échappements, triples guillemets, répétitions, longueurs 0 et 1) x %d limites de bloc, session %s",
                   length(CAS), length(LIMITES), Sys.getlocale("LC_CTYPE")), {
    r <- ecarts(oc, oracle)
    if (!length(r)) TRUE else paste("écarts :", paste(r, collapse = " ; "))
  })
  verifier("octets_chaines() : sortie à la main (NA sans guillemets, \"NA\" entre guillemets, chaîne vide, échappements, non ASCII)",
           identical(oc(c(NA, "NA", "", "a\"\\\n", u8(c(0xc3, 0xa9))), "r"),
                     c(charToRaw("NA\n\"NA\"\n\"\"\n\"a\\\"\\\\\\n\"\n\""), as.raw(c(0xc3, 0xa9)), charToRaw("\"\n"))))
  verifier("octets_chaines() : découpage en blocs (limite de 64 octets) sur 2 000 lignes avec NA, octets identiques à l'unique bloc", {
    x <- sprintf("V%06d", 1:2000); x[c(1L, 17L, 1000L, 2000L)] <- NA
    identical(oc(x, "r", limite = 64), oc(x, "r")) && identical(oc(x, "r"), oracle(x))
  })
  # Bornes des blocs (bornes_blocs()), tailles mesurées ici, indépendamment de
  # la fonction : taille d'une ligne = octets de guillemet, corps, guillemet,
  # LF ; taille d'un bloc = nchar() du texte collé comme dans octets_chaines()
  # (avant le gsub() des NA, dont le corps guillemet compte 4 octets).
  verifier("bornes_blocs() : partition de 1..n dans l'ordre ; bloc de plusieurs lignes <= limite et maximal (la ligne suivante ne tiendrait pas) ; ligne plus longue que limite seule dans son bloc, et elle seule marquée ; 45 limites x 3 jeux de corps", {
    e <- u8(c(0xc3, 0xa9))
    jeux <- list(strrep("x", (seq_len(300L) * 7L) %% 13L),
                 c("\"", "", "ab", paste0(e, e), "\"", strrep("y", 9L), "\\\"", "\"", strrep(e, 4L), "z"),
                 "seule")
    jeux <- lapply(jeux, function(v) { Encoding(v) <- "bytes"; v })
    taille_bloc <- function(v) nchar(paste0("\"", paste(v, collapse = "\"\n\""), "\"\n"), type = "bytes")
    ecarts <- character(0)
    for (j in seq_along(jeux)) for (lim in c(1:40, 64, 100, 1000, 2^20, 2^30)) {
      corps <- jeux[[j]]
      n <- length(corps)
      ligne <- nchar(corps, type = "bytes") + 3
      b <- tablexp:::bornes_blocs(corps, lim)
      k <- length(b$debut)
      partition <- k >= 1L && b$debut[1L] == 1L && b$fin[k] == n && all(b$debut <= b$fin) &&
        all(b$debut[-1L] == b$fin[-k] + 1L)
      ok <- partition && length(b$fin) == k && length(b$seule) == k
      if (ok) for (q in seq_len(k)) {
        s <- b$debut[q]; f <- b$fin[q]
        t <- taille_bloc(corps[s:f])
        ok <- ok && identical(b$seule[q], s == f && ligne[s] > lim) &&
          (if (s < f) t <= lim else TRUE) && (if (s == f && ligne[s] > lim) TRUE else t <= lim) &&
          (if (q < k && !b$seule[q] && !b$seule[q + 1L]) t + ligne[f + 1L] > lim else TRUE)
      }
      if (!ok) ecarts <- c(ecarts, sprintf("jeu %d, limite %g", j, lim))
    }
    if (!length(ecarts)) TRUE else paste("écarts :", paste(ecarts, collapse = " ; "))
  })
  script <- tempfile(fileext = ".R")
  writeLines(c(sprintf("library(tablexp, lib.loc = %s)", deparse(.harnais$bibliotheque)),
               paste("oracle <-", paste(deparse(oracle), collapse = "\n")), code_cas,
               "r <- ecarts(tablexp:::octets_chaines, oracle)",
               "cat('LOCALE', Sys.getlocale('LC_CTYPE'), '\\n')",
               "cat('ECARTS', length(r), paste(r, collapse = ' ; '), '\\n')"), script)
  r <- executer_rscript(script, env = "LC_ALL=C")
  unlink(script)
  verifier("octets_chaines() : sous-processus LC_ALL=C, octets identiques à l'oracle sur les mêmes cas et limites", {
    loc <- trimws(sub("^LOCALE ", "", grep("^LOCALE ", r$sortie, value = TRUE)))
    ec <- trimws(sub("^ECARTS ", "", grep("^ECARTS ", r$sortie, value = TRUE)))
    if (r$statut == 0L && identical(loc, "C") && identical(ec, "0")) TRUE
    else paste("statut", r$statut, ":", paste(r$sortie, collapse = " | "))
  })
})

# --- écriture des entiers et des dates sans chaîne par ligne (#71) ---
#
# Oracle : écrivains d'avant #71 (R/rapport.R à 5a95f9c), recopiés ici :
# entier par octets_lignes(sprintf("%d", x)), date par
# octets_lignes(txt[match(j, u)]), soit octets_lignes(textes[i]) pour
# octets_lignes_indices(textes, i). Identité exacte des octets, dans les deux
# formes. Valeurs pseudo-aléatoires sans générateur : (k * 2654435761) mod
# (2^32 - 1) - (2^31 - 1), exact en double (produit < 2^53), dans
# [-(2^31 - 1), 2^31 - 1].
local({
  ol <- tablexp:::octets_lignes
  oe <- tablexp:::octets_entiers
  oli <- tablexp:::octets_lignes_indices
  ev <- tablexp:::ecrire_valeurs
  oracle <- function(x) ol(sprintf("%d", x))
  im <- .Machine$integer.max
  k <- seq_len(1e5)
  CAS <- list(integer(0), NA_integer_, 0L, 7L, -1L, c(NA_integer_, NA), c(a = 1L, b = -2L, c = NA), matrix(c(1:5, NA), 2L),
              c(0L, 1L, -1L, 9L, 10L, -10L, 99L, 100L, -100L, im, -im, 999999999L, 1000000000L, -1000000000L, NA),
              rep(7L, 50L), -(1:2000), 1:1e5, rep(c(NA, 3L), 1000L),
              as.integer((k * 2654435761) %% (2^32 - 1) - (2^31 - 1)))
  verifier(sprintf("octets_entiers() et ecrire_valeurs(integer), deux formes : octets identiques à octets_lignes(sprintf(\"%%d\", x)), %d cas (vide, NA, 0, signes, 1 à 10 chiffres, ±(2^31 - 1), noms, dim, constante, 10^5 valeurs)",
                   length(CAS)), {
    ko <- which(!vapply(CAS, function(x) identical(oe(x), oracle(x)) && identical(ev(x, "empreinte", "x")$octets, oracle(x)) &&
                                         identical(ev(x, "texte", "x")$octets, oracle(x)) &&
                                         identical(ev(x, "texte", "x")$type, "integer"), NA))
    if (!length(ko)) TRUE else paste("cas en écart :", paste(ko, collapse = ", "))
  })
  # Traitement par blocs (#83) : tailles de bloc de 1 à plus que la colonne, blocs de
  # largeurs différentes (nc propre à chaque bloc), NA et signes à cheval sur deux blocs.
  verifier(sprintf("octets_entiers(x, bloc) : octets identiques à l'oracle pour les blocs 1, 2, 3, 7, 1000 et 10^6 sur %d cas ; une colonne de 2^20 + 3 valeurs (bloc par défaut), largeurs mêlées, découpée en deux blocs", length(CAS)), {
    ko <- which(!vapply(CAS, function(x) all(vapply(c(1, 2, 3, 7, 1000, 1e6), function(b) identical(oe(x, bloc = b), oracle(x)), NA)), NA))
    grand <- c(rep(5L, 2^20), 1234567890L, NA, -7L)
    if (length(ko)) paste("cas en écart :", paste(ko, collapse = ", ")) else identical(oe(grand), oracle(grand))
  })
  verifier("octets_entiers() : sortie à la main (NA, 0, -1, 2147483647, -2147483647, 10)",
           identical(rawToChar(oe(c(NA, 0L, -1L, im, -im, 10L))), "NA\n0\n-1\n2147483647\n-2147483647\n10\n"))
  TXT <- c("1970-01-01", "NA", "NaN", "", "0001-01-01", "x")
  INDICES <- list(integer(0), 1L, 4L, c(4L, 4L), 6:1, rep(2:3, 100L), c(1L, 1L, 5L, 4L, 1L), (k %% 6L) + 1L)
  verifier(sprintf("octets_lignes_indices() : octets identiques à octets_lignes(textes[i]), %d suites d'indices (vide, texte vide, répétitions, ordre inverse, 10^5 indices)",
                   length(INDICES)), {
    ko <- which(!vapply(INDICES, function(i) identical(oli(TXT, i), ol(TXT[i])), NA))
    if (!length(ko)) TRUE else paste("suites en écart :", paste(ko, collapse = ", "))
  })
  verifier("ecrire_valeurs(Date), deux formes : octets identiques à l'écriture d'avant #71 (texte des valeurs distinctes, une chaîne par ligne), NA, NaN, stockage integer, valeurs répétées, 10^5 jours du domaine", {
    J <- function(j) structure(j, class = "Date")
    avant <- function(x) {
      j <- as.vector(unclass(x)); u <- unique(j)
      txt <- ifelse(is.nan(u), "NaN", "NA"); a <- !is.na(u)
      if (any(a)) txt[a] <- tablexp:::texte_date(u[a])
      ol(txt[match(j, u)])
    }
    dates <- list(J(numeric(0)), J(NA), J(NaN), J(c(0, NA, NaN, 0, -719162, 2932896, NA)), J(c(3L, NA, 3L, 0L)),
                  J(-719162 + (k * 2654435761) %% 3652059))
    all(vapply(dates, function(x) identical(ev(x, "empreinte", "d")$octets, avant(x)) &&
                                    identical(ev(x, "texte", "d")$octets, avant(x)), NA))
  })
})

# --- dates : année sur quatre chiffres, refus hors du domaine (#19 ; ADR 0011, point 4) ---

# Nature des attendus : textes écrits à la main ; jours depuis 1970-01-01 des
# quatre dates calculés hors R (Python 3.13, date(a, m, j).toordinal() -
# date(1970,1,1).toordinal()) : 0001-01-01 -> -719162, 0019-05-12 -> -712457,
# 0999-01-01 -> -354650, 9999-12-31 -> 2932896 ; isoformat() de Python écrit
# ces quatre dates comme attendu ci-dessous. Témoin d'empreinte : texte écrit
# par printf et haché par md5sum (GNU coreutils 9.4), hors de R :
#   tablexp canonique 2<TAB>3<TAB>3
#   #date_entree<TAB>Date / 0999-01-01 / 1000-01-01 / 2020-03-01
#   #date_naissance<TAB>Date / 0019-05-12 / 0950-03-01 / 1960-07-01
#   #date_sortie<TAB>Date / NA / 9999-12-31 / 0001-01-01
# (172 octets, md5 a96cb8dddf746b5aef7d4014096e6fad) ; avec NaN à la place du
# premier NA de date_sortie : 173 octets, md5 9253374d78befa9073e8f1b2e0f69181.
# Avant #19, l'écriture par format.Date donnait 999-01-01, 19-05-12 et 950-03-01
# (années sans zéros), et NA et NaN s'écrivaient NA.
local({
  ev <- tablexp:::ecrire_valeurs
  J <- function(j) structure(j, class = "Date")
  lignes <- function(x, forme = "empreinte") strsplit(rawToChar(ev(x, forme, "d")$octets), "\n", fixed = TRUE)[[1L]]

  verifier("écriture des dates, deux formes : 0999-01-01, 0019-05-12, 0001-01-01, 9999-12-31 sur quatre chiffres, type Date",
           all(vapply(c("empreinte", "texte"), function(f)
             identical(lignes(J(c(-354650, -712457, -719162, 2932896)), f),
                       c("0999-01-01", "0019-05-12", "0001-01-01", "9999-12-31")), NA)) &&
             identical(ev(J(0), "texte", "d")$type, "Date"))
  verifier("écriture des dates : 1970-01-01, 1000-01-01 (-354285) et un 29 février bissextile (2024-02-29, 19782) inchangés",
           identical(lignes(J(c(0, -354285, 19782))), c("1970-01-01", "1000-01-01", "2024-02-29")))
  verifier("écriture des dates : tous les jours de 1930-01-01 à 2024-12-31 identiques à format.Date (R1 à R6 inchangés)", {
    j <- as.numeric(as.Date("1930-01-01")):as.numeric(as.Date("2024-12-31"))
    identical(lignes(J(j)), format(J(j), "%Y-%m-%d"))
  })
  verifier("écriture des dates : stockage integer, valeurs répétées, ordre conservé, attribut names sans effet",
           identical(lignes(J(c(1L, 0L, 1L))), c("1970-01-02", "1970-01-01", "1970-01-02")) &&
             identical(lignes(J(c(a = 0, b = 31))), c("1970-01-01", "1970-02-01")))
  verifier("écriture des dates : vecteur vide -> aucun octet",
           identical(ev(J(numeric(0)), "empreinte", "d")$octets, raw(0)))
  verifier("écriture des dates : NA s'écrit NA, NaN s'écrit NaN, quel que soit le calcul qui les a produits, dans les deux formes",
           all(vapply(c("empreinte", "texte"), function(f)
             identical(lignes(J(c(NA, NaN, 0, NA_real_ + 1, 0 / 0, NA_integer_)), f),
                       c("NA", "NaN", "1970-01-01", "NA", "NaN", "NA")), NA)))
  verifier("écriture des dates : hors de [0001-01-01, 9999-12-31] (-719163, 2932897, infinis) -> refus date_hors_domaine, dans les deux formes",
           all(vapply(c("empreinte", "texte"), function(f)
             leve_refus(ev(J(c(0, -719163)), f, "d"), "date_hors_domaine") &&
               leve_refus(ev(J(c(0, 2932897)), f, "d"), "date_hors_domaine") &&
               leve_refus(ev(J(Inf), f, "d"), "date_hors_domaine") &&
               leve_refus(ev(J(-Inf), f, "d"), "date_hors_domaine"), NA)))

  # Témoin d'empreinte calculée hors R (années < 1000).
  TEM <- data.frame(n = J(c(-712457, -372488, as.numeric(as.Date("1960-07-01")))),
                    e = J(c(-354650, -354285, as.numeric(as.Date("2020-03-01")))),
                    s = J(c(NA, 2932896, -719162)))
  ROLES_TEM <- c(date_naissance = "n", date_entree = "e", date_sortie = "s")
  emp <- tablexp:::empreinte_donnees
  verifier("empreinte (valeur calculée à la main par printf et md5sum, hors R), années 19, 950, 999, 1 : a96cb8dddf746b5aef7d4014096e6fad",
           identical(emp(TEM, ROLES_TEM), "a96cb8dddf746b5aef7d4014096e6fad"))
  verifier("empreinte : texte canonique des dates à année < 1000 de 172 octets, sans CR", {
    fch <- tempfile(); tablexp:::texte_canonique(TEM, ROLES_TEM, fch)
    o <- readBin(fch, "raw", 1000L); unlink(fch)
    length(o) == 172L && !any(o == as.raw(0x0d))
  })
  TEM_NAN <- TEM; TEM_NAN$s[1L] <- J(NaN)
  verifier("empreinte (valeur calculée à la main, hors R), même jeu avec une date NaN à la place du NA : 9253374d78befa9073e8f1b2e0f69181, distincte de celle du NA",
           identical(emp(TEM_NAN, ROLES_TEM), "9253374d78befa9073e8f1b2e0f69181") &&
             !identical(emp(TEM_NAN, ROLES_TEM), emp(TEM, ROLES_TEM)))

  # Refus avant l'empreinte : la colonne cause_sortie porte une chaîne au codage
  # bytes, que le calcul de l'empreinte refuserait (chaine_codage_bytes) ; le
  # refus de la date hors domaine est levé le premier.
  z <- "é"; Encoding(z) <- "bytes"
  octets_ko <- BASE; octets_ko$cause <- c(z, BASE$cause[-1L])
  date_ko <- BASE; date_ko$sortie[1L] <- J(2932897)
  verifier("construire_table : sans date hors domaine, la chaîne bytes est refusée par l'empreinte (chaine_codage_bytes)",
           leve_refus(construire_table(octets_ko, ROLES, plan_type()), "chaine_codage_bytes"))
  verifier("construire_table : date hors domaine dans les données -> refus date_hors_domaine, avant le calcul de l'empreinte",
           { d <- date_ko; d$cause <- octets_ko$cause
             leve_refus(construire_table(d, ROLES, plan_type()), "date_hors_domaine") })
  verifier("construire_table : date hors domaine (10000-01-01) seule -> refus date_hors_domaine",
           leve_refus(construire_table(date_ko, ROLES, plan_type()), "date_hors_domaine"))
  verifier("construire_table : naissance à 0000-12-31 -> refus date_hors_domaine",
           { d <- BASE; d$naissance[2L] <- J(-719163)
             leve_refus(construire_table(d, ROLES, plan_type()), "date_hors_domaine") })
  verifier("construire_table : borne du plan hors domaine (début 0000-12-31, fin 10000-01-01) -> refus date_hors_domaine, avant le calcul de l'empreinte",
           leve_refus(construire_table(octets_ko, ROLES, modifier(plan_type(), periode = list(debut = J(-719163), fin = PER$fin))),
                      "date_hors_domaine") &&
             leve_refus(construire_table(octets_ko, ROLES, modifier(plan_type(), periode = list(debut = PER$debut, fin = J(2932897)))),
                        "date_hors_domaine"))

  # Une date stockée NaN atteint l'écrivain par construire_table() (mesuré :
  # type_conforme() la laisse passer comme un manquant) ; elle est traitée comme
  # une date manquante par les étapes, et se distingue de NA dans l'empreinte.
  nan_ <- BASE; nan_$sortie[2L] <- J(NaN)
  na_ <- BASE; na_$sortie[2L] <- J(NA)
  x_nan <- construire_table(nan_, ROLES, plan_type()); x_na <- construire_table(na_, ROLES, plan_type())
  # Les lignes conservées gardent la valeur reçue (NaN, non corrigée en NA) :
  # c'est le seul élément des étapes qui diffère, par identical() (mesuré).
  verifier("construire_table : une date NaN est acceptée et traitée comme un manquant (exposition, observations et avertissements identiques à ceux d'un NA ; lignes conservées : la valeur reçue), mais l'empreinte des données la distingue",
           identical(x_nan$etapes$exposition, x_na$etapes$exposition) &&
             identical(x_nan$etapes$donnees$resultat$observations, x_na$etapes$donnees$resultat$observations) &&
             isTRUE(all.equal(x_nan$etapes, x_na$etapes)) &&
             is.nan(unclass(x_nan$etapes$donnees$resultat$lignes_conservees$sortie[2L])) &&
             identical(x_nan$avertissements, x_na$avertissements) &&
             !identical(x_nan$fiche$empreintes$donnees, x_na$fiche$empreintes$donnees) &&
             identical(x_na$fiche$empreintes$donnees, emp(na_, ROLES)) && identical(x_nan$fiche$empreintes$donnees, emp(nan_, ROLES)))
})

# Date non entière (#19, reprise) : 100 et 100,5 s'écriraient de même ; refus nommé.
local({
  ev <- tablexp:::ecrire_valeurs
  J <- function(j) structure(j, class = "Date")
  for (f in c("empreinte", "texte")) {
    verifier(sprintf("écriture des dates, forme %s : 100.5 et -0.5 refusés (date_non_entiere), 100 accepté", f),
             leve_refus(ev(J(100.5), f, "d"), "date_non_entiere") && leve_refus(ev(J(c(0, -0.5)), f, "d"), "date_non_entiere") &&
               leve_refus(ev(J(c(NA, 3, 1e-9)), f, "d"), "date_non_entiere") &&
               identical(rawToChar(ev(J(100), f, "d")$octets), "1970-04-11\n"))
  }
  verifier("écriture des dates : un NaN ou un NA n'est pas une date non entière ; un infini reste date_hors_domaine ; ligne citée",
           identical(rawToChar(ev(J(c(NaN, NA)), "texte", "d")$octets), "NaN\nNA\n") &&
             leve_refus(ev(J(Inf), "texte", "d"), "date_hors_domaine") &&
             identical(tryCatch(ev(J(c(1, 2.5, 3, 2.5)), "texte", "d"), refus_tablexp = function(r) r$details$lignes), c(2L, 4L)))
  # Garde dates_hors_plage de fusionner_intervalles : étendue maximale du domaine
  # (3 652 060 jours) ; seuil 2^52 / 3 652 060 = 1,2332e9 têtes (mesuré).
  fu <- tablexp:::fusionner_intervalles
  verifier("fusionner_intervalles : étendue maximale du domaine, numéro de tête 1 232 000 000 admis, 1 234 000 000 refusé (dates_hors_plage), message citant étendue et têtes",
           is.list(fu(c(1L, 1232000000L), c(-719162, 0), c(2932896, 1))) &&
             leve_refus(fu(c(1L, 1234000000L), c(-719162, 0), c(2932896, 1)), "dates_hors_plage") &&
             grepl("3652060 jours pour 1234000000 têtes",
                   conditionMessage(tryCatch(fu(c(1L, 1234000000L), c(-719162, 0), c(2932896, 1)), refus_tablexp = function(r) r)),
                   fixed = TRUE))
})

# Plan canonique et fiche canonique (#42 ; ADR 0011, points 5.1 à 5.5 ; #22,
# point 6). Valeur calculée à la main : formes et ordres attendus ; identité
# exacte : deux plans de même sens donnent des objets identical() hors
# execution (le stockage d'une Date est invisible aux références).
local({
  cn <- function(p) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES, tablexp:::ordres_canoniques())
  erreur <- function(expr) inherits(tryCatch({ force(expr); NULL }, error = function(e) e), "error")
  J <- function(j) structure(j, class = "Date")
  pb <- modifier(plan_type(), etapes = c(plan_type()$etapes,
                                         list(brut = list(estimateurs = c("poisson", "binomial"), niveau = 0.95))))
  # Liste fermée des stockages admis, un témoin chacun.
  verifier("canoniser_plan : borne Date à stockage double inchangée, à stockage integer convertie en Date double",
           identical(cn(pb)$periode, PER) && typeof(PER$debut) == "double" &&
             identical(cn(modifier(pb, periode = list(debut = J(16436L), fin = J(20088L))))$periode, PER))
  verifier("canoniser_plan : délai double inchangé, délai integer converti en double",
           identical(cn(pb)$delai_declaration, 0) && identical(cn(modifier(pb, delai_declaration = 90L))$delai_declaration, 90))
  verifier("canoniser_plan : graine integer inchangée, graine double entière convertie en integer",
           identical(cn(modifier(pb, graine = 7L))$graine, 7L) && identical(cn(modifier(pb, graine = 7))$graine, 7L) &&
             # Champs conditionnels inventaires (#180, commit (4a)) et
             # definition_montant (#626) absents du plan.
             identical(names(cn(modifier(pb, graine = 7L))),
                       setdiff(tablexp:::CHAMPS_PLAN, c("inventaires", "definition_montant"))))
  verifier("canoniser_plan : stockage hors de la liste fermée -> erreur (délai character, borne non Date, graine 1,5 ou hors étendue des integer)",
           erreur(cn(modifier(pb, delai_declaration = "0"))) &&
             erreur(cn(modifier(pb, periode = list(debut = 16436, fin = PER$fin)))) &&
             erreur(cn(modifier(pb, graine = 1.5))) && erreur(cn(modifier(pb, graine = 3e9))))
  verifier("canoniser_plan : garde-fous de la liste fermée -> erreur (graine NA integer ou double, étape absente du catalogue, paramètre en trop ou manquant)",
           erreur(cn(modifier(pb, graine = NA_integer_))) && erreur(cn(modifier(pb, graine = NA_real_))) &&
             erreur(cn(modifier(pb, etapes = c(pb$etapes, list(lissage = list()))))) &&
             erreur(cn(modifier(pb, etapes = { et <- pb$etapes; et$brut <- list(estimateurs = "poisson", niveau = 0.95, x = 1); et }))) &&
             erreur(cn(modifier(pb, etapes = { et <- pb$etapes; et$brut <- list(niveau = 0.95); et }))))
  verifier("canoniser_plan : nom en double -> erreur, jamais réduit en silence à sa première occurrence (paramètre d'étape, étape)",
           erreur(cn(modifier(pb, etapes = { et <- pb$etapes; et$brut <- c(et$brut, list(niveau = 0.5)); et }))) &&
             erreur(cn(modifier(pb, etapes = c(pb$etapes, pb$etapes["brut"])))) &&
             erreur(cn(modifier(pb, etapes = c(pb$etapes["donnees"], pb$etapes)))))
  # Plans de même sens que pb.
  variantes <- list(
    "début de période en integer" = modifier(pb, periode = list(debut = J(16436L), fin = PER$fin)),
    "délai de déclaration 0L" = modifier(pb, delai_declaration = 0L),
    "noms du plan, de transition et de periode permutés" =
      list(etapes = pb$etapes, segmentation = "sexe", periode = list(fin = PER$fin, debut = PER$debut),
           delai_declaration = 0,
           validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
           transition = list(arrivee = "deces", depart = "vivant")),
    "paramètres de brut et d'exposition permutés" =
      modifier(pb, etapes = list(donnees = pb$etapes$donnees, exposition = list(par_annee = FALSE, convention = "plus_fine"),
                                 brut = list(niveau = 0.95, estimateurs = c("poisson", "binomial")))))
  verifier("canoniser_plan : plan déjà canonique rendu identical() ; champs dans l'ordre de CHAMPS_PLAN",
           identical(cn(pb), pb) && identical(cn(plan_type()), plan_type()))
  for (n in names(variantes)) {
    q <- variantes[[n]]
    verifier(sprintf("canoniser_plan (%s) : canon = plan canonique, idempotente, valider_plan(canon) le rend inchangé", n),
             !identical(q, pb) && identical(cn(q), pb) && identical(cn(cn(q)), cn(q)) && identical(valider_plan(cn(q)), cn(q)))
  }
  prov <- list(fichier = "base.csv", empreinte = "d41d8cd98f00b204e9800998ecf8427e", algorithme = "md5")
  x0 <- sans_execution(construire_table(BASE, ROLES, pb, prov))
  for (n in names(variantes))
    verifier(sprintf("construire_table (%s) : objet identical() hors execution à celui du plan canonique", n),
             identical(sans_execution(construire_table(BASE, ROLES, variantes[[n]], prov)), x0))
  verifier("construire_table (rôles dans l'ordre inverse) : objet identical() hors execution ; fiche$roles dans l'ordre du catalogue",
           identical(sans_execution(construire_table(BASE, rev(ROLES), pb, prov)), x0) &&
             identical(x0$fiche$roles, ROLES) &&
             !is.unsorted(match(names(x0$fiche$roles), catalogue_roles()$role)))
  verifier("construire_table (provenance permutée) : objet identical() hors execution ; fiche$provenance dans l'ordre (fichier, empreinte, algorithme)",
           identical(sans_execution(construire_table(BASE, ROLES, pb, prov[c("algorithme", "fichier", "empreinte")])), x0) &&
             identical(x0$fiche$provenance, prov))
  verifier("construire_table : etapes$exposition$parametres$periode dans l'ordre (debut, fin), plan aux noms permutés",
           identical(names(sans_execution(construire_table(BASE, ROLES, variantes[[3L]], prov))$etapes$exposition$parametres$periode),
                     c("debut", "fin")))
  y <- construire_table(BASE, rev(ROLES), variantes[[3L]], prov[3:1])
  verifier("construire_table : rejeu de la fiche (rôles, plan canonique, provenance) identical() hors execution",
           identical(sans_execution(construire_table(BASE, y$fiche$roles, y$fiche$plan, y$fiche$provenance)), x0) &&
             identical(y$fiche$plan, pb))
  verifier("fiche : version 8, aucune copie du plan au premier niveau (transition, periode, delai_declaration, segmentation)",
           identical(x0$fiche$version_fiche, 8L) &&
             !any(c("transition", "periode", "delai_declaration", "segmentation") %in% names(x0$fiche)))

  # Ordre canonique des valeurs de segmentation, exclusions et estimateurs (#63 ;
  # ADR 0011, quatrième annotation du 20/10/2026). Valeur calculée à la main :
  # ordres des catalogues ; identité exacte : objets identical() hors execution,
  # fiche comprise, sur un portefeuille simulé (n = 5 000, graine 7) auquel est
  # ajouté un rôle segment constant par tête (trois segments).
  ord <- tablexp:::ordres_canoniques()
  verifier("ordres_canoniques : segmentation = sexe, segment ; exclusions = motifs de ligne puis de tête, puis motifs propres aux agrégats, puis aux stocks successifs (union des recettes, #169, #180) ; estimateurs = poisson, binomial, kaplan_meier ; ordres de coherence_regularite marqués TRI_NUMERIQUE (#144) ; usages déclarés dans l'ordre de USAGES_DECLARES (#523)",
           identical(names(ord), c("segmentation", "validite_usage/usage_declare", "etapes/donnees/exclusions",
                                   "etapes/brut/estimateurs", "etapes/coherence_regularite/ordres")) &&
             identical(ord[["validite_usage/usage_declare"]], c("best_estimate", "tarification", "provisions_comptes_sociaux")) &&
             identical(ord[["etapes/coherence_regularite/ordres"]], tablexp:::TRI_NUMERIQUE) &&
             identical(ord$segmentation, c("sexe", "segment")) &&
             identical(ord[["etapes/brut/estimateurs"]], c("poisson", "binomial", "kaplan_meier")) &&
             identical(ord[["etapes/donnees/exclusions"]],
                       unique(c(tablexp:::MOTIFS_LIGNES, tablexp:::MOTIFS_TETE, tablexp:::MOTIFS_LIGNES_AGREGATS,
                                tablexp:::MOTIFS_LIGNES_STOCKS, tablexp:::MOTIFS_UNITE_STOCKS))))
  SIM63 <- simuler_portefeuille(LOI, modifier(PF, n = 5000), PER, 7L)
  SIM63$segment <- paste0("s", SIM63$id_tete %% 3L)
  ROLES63 <- c(ROLES_SIM, segment = "segment")
  EXC <- c("sortie_avant_entree", "age_aberrant", "tete_sexe_incoherent")
  EST <- c("poisson", "binomial", "kaplan_meier")
  SEG <- c("sexe", "segment")
  plan63 <- function(seg, exc, est)
    list(transition = VD, periode = PER, delai_declaration = 0,
         segmentation = seg,
         validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
         etapes = list(donnees = list(exclusions = exc),
                       exposition = list(convention = "plus_fine", par_annee = FALSE),
                       brut = list(estimateurs = est, niveau = 0.95)))
  canon63 <- plan63(SEG, EXC, EST)
  verifier("canoniser_plan (ordre des valeurs) : plan déjà canonique rendu identical(), idempotente, valide ; exclusions vides et segmentation vide inchangées",
           identical(cn(canon63), canon63) && identical(valider_plan(canon63), canon63) &&
             identical(cn(plan63(character(0), character(0), "poisson")), plan63(character(0), character(0), "poisson")))
  permutations <- list(
    "segmentation seule" = plan63(rev(SEG), EXC, EST),
    "exclusions seules" = plan63(SEG, EXC[c(3, 1, 2)], EST),
    "estimateurs seuls" = plan63(SEG, EXC, EST[c(3, 1, 2)]),
    "les trois champs" = plan63(rev(SEG), rev(EXC), rev(EST)),
    "les trois champs et les permutations du point 5.1" = {
      q <- plan63(rev(SEG), EXC[c(2, 3, 1)], EST[c(2, 3, 1)])
      list(etapes = list(donnees = q$etapes$donnees,
                         exposition = list(par_annee = FALSE, convention = "plus_fine"),
                         brut = list(niveau = 0.95, estimateurs = q$etapes$brut$estimateurs)),
           segmentation = q$segmentation, periode = list(fin = PER$fin, debut = PER$debut),
           delai_declaration = 0L,
           validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
           transition = list(arrivee = "deces", depart = "vivant"))
    })
  x63 <- sans_execution(construire_table(SIM63, ROLES63, canon63))
  for (n in names(permutations)) {
    q <- permutations[[n]]
    verifier(sprintf("canoniser_plan (ordre des valeurs, %s) : canon = plan canonique, idempotente, valider_plan(canon) le rend inchangé", n),
             !identical(q, canon63) && identical(cn(q), canon63) && identical(cn(cn(q)), cn(q)) &&
               identical(valider_plan(cn(q)), cn(q)))
    verifier(sprintf("construire_table (ordre des valeurs, %s) : objet identical() hors execution à celui du plan canonique, fiche comprise", n),
             identical(sans_execution(construire_table(SIM63, ROLES63, q)), x63))
  }
  verifier("construire_table (ordre des valeurs) : fiche$plan et fiche$hypotheses_brut$estimateurs dans l'ordre des catalogues",
           identical(x63$fiche$plan$segmentation, SEG) && identical(x63$fiche$plan$etapes$donnees$exclusions, EXC) &&
             identical(x63$fiche$plan$etapes$brut$estimateurs, EST) &&
             identical(x63$fiche$hypotheses_brut$estimateurs, EST))
  verifier("construire_table (ordre des valeurs) : rejeu de la fiche d'un plan permuté identical() hors execution",
           identical(sans_execution(construire_table(SIM63, ROLES63, construire_table(SIM63, ROLES63, permutations[[4L]])$fiche$plan)), x63))
  # Erreur de programmation sur une valeur hors du vecteur d'ordre, un doublon ou
  # un attribut, passés directement à canoniser_plan() (jamais retirés en silence).
  verifier("canoniser_plan (ordre des valeurs) : valeur inconnue, doublon ou attribut -> erreur de programmation pour chacun des trois champs",
           erreur(cn(plan63(c("sexe", "inconnu"), EXC, EST))) && erreur(cn(plan63(c("sexe", "sexe"), EXC, EST))) &&
             erreur(cn(plan63(SEG, c(EXC, "inconnu"), EST))) && erreur(cn(plan63(SEG, c(EXC, EXC[1L]), EST))) &&
             erreur(cn(plan63(SEG, EXC, c("poisson", "inconnu")))) && erreur(cn(plan63(SEG, EXC, c("poisson", "poisson")))) &&
             erreur(cn(plan63(SEG, EXC, c(a = "poisson")))) && erreur(cn(plan63(SEG, EXC, NA_character_))) &&
             erreur(cn(plan63(1L, EXC, EST))) &&
             grepl("erreur de programmation", conditionMessage(tryCatch(cn(plan63(SEG, EXC, c("poisson", "inconnu"))),
                                                                       error = function(e) e)), fixed = TRUE))
  verifier("canoniser_plan (ordre des valeurs) : catalogues fabriqués ; étape absente du plan -> rien à canoniser ; liste ordres vide -> valeurs inchangées",
           identical(tablexp:::canoniser_plan(plan63(c("a", "b"), EXC, EST), tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES,
                                              list(segmentation = c("b", "a")))$segmentation, c("b", "a")) &&
             identical(cn(plan_type()), plan_type()) &&
             identical(tablexp:::canoniser_plan(plan63(rev(SEG), rev(EXC), rev(EST)), tablexp:::CHAMPS_PLAN,
                                                tablexp:::PARAMETRES_ETAPES, list())$etapes$brut$estimateurs, rev(EST)))
})

# --- contrôles non répétés (#22, point 2 et notes de B6 ; #82, forme (P)) ------
#
# Nature des attendus : valeurs calculées à la main (compte d'exécutions de
# chaque contrôle, mesuré par trace() sur l'espace de noms installé) et
# identité exacte (une fonction d'étape appelée directement avec les valeurs
# validées rend les mêmes objets que construire_table() ; chaque valeur
# dérivée égale la valeur rendue par son contrôle).
# construire_table() contrôle chaque entrée une seule fois, avant toute
# exécution (controler_entrees()) ; les fonctions d'étape reçoivent les
# valeurs validées (p, recette, convention) et ne contrôlent rien (#82, M216 ;
# fin des refus en appel direct).
CONTROLES_22 <- c("controler_roles", "controler_parametres_donnees", "controler_transition_periode",
                  "controler_segmentation", "controler_parametres_exposition", "controler_parametres_brut",
                  "deduire_recette", "resoudre_convention")
COMPTEUR_22 <- new.env()
compter_controles <- function(expr) {
  ns <- asNamespace("tablexp")
  for (nom in CONTROLES_22) assign(nom, 0L, envir = COMPTEUR_22)
  for (nom in CONTROLES_22)
    suppressMessages(trace(nom, where = ns, print = FALSE,
                           tracer = bquote(assign(.(nom), get(.(nom), envir = .(COMPTEUR_22)) + 1L, envir = .(COMPTEUR_22)))))
  on.exit(for (nom in CONTROLES_22) suppressMessages(untrace(nom, where = ns)))
  force(expr)
  vapply(CONTROLES_22, function(nom) get(nom, envir = COMPTEUR_22), integer(1L))
}
attendu_22 <- function(...) {
  x <- stats::setNames(integer(length(CONTROLES_22)), CONTROLES_22)
  m <- c(...); x[names(m)] <- as.integer(m)
  x
}
ecart_22 <- function(obtenu, attendu) {
  if (identical(obtenu, attendu)) return(TRUE)
  sprintf("obtenu %s ; attendu %s", paste(names(obtenu), obtenu, sep = "=", collapse = " "),
          paste(names(attendu), attendu, sep = "=", collapse = " "))
}
plan_km_22 <- modifier(plan_type(), etapes = c(plan_type()$etapes,
  list(brut = list(estimateurs = c("poisson", "binomial", "kaplan_meier"), niveau = 0.95))))
plan_pb_22 <- modifier(plan_type(), etapes = c(plan_type()$etapes,
  list(brut = list(estimateurs = c("poisson", "binomial"), niveau = 0.95))))
plan_donnees_22 <- modifier(plan_type(), etapes = plan_type()$etapes["donnees"])

verifier("contrôles : construire_table() avec donnees, exposition et brut (Kaplan-Meier compris), chaque contrôle exécuté une fois (valeur calculée à la main)",
         ecart_22(compter_controles(construire_table(BASE, ROLES, plan_km_22)),
                  attendu_22(controler_roles = 1, controler_parametres_donnees = 1, controler_transition_periode = 1,
                             controler_segmentation = 1, controler_parametres_exposition = 1,
                             controler_parametres_brut = 1, deduire_recette = 1, resoudre_convention = 1)))
verifier("contrôles : construire_table() sans Kaplan-Meier, mêmes comptes (aucun contrôle du chemin Kaplan-Meier)",
         ecart_22(compter_controles(construire_table(BASE, ROLES, plan_pb_22)),
                  attendu_22(controler_roles = 1, controler_parametres_donnees = 1, controler_transition_periode = 1,
                             controler_segmentation = 1, controler_parametres_exposition = 1,
                             controler_parametres_brut = 1, deduire_recette = 1, resoudre_convention = 1)))
verifier("contrôles : construire_table() avec l'étape donnees seule, chaque contrôle de ses entrées exécuté une fois, aucun contrôle d'exposition ni de brut",
         ecart_22(compter_controles(construire_table(BASE, ROLES, plan_donnees_22)),
                  attendu_22(controler_roles = 1, controler_parametres_donnees = 1, controler_transition_periode = 1,
                             controler_segmentation = 1, deduire_recette = 1)))
verifier("contrôles : construire_table() avec plan refusé par valider_plan(), aucun contrôle au-delà du refus",
         ecart_22(compter_controles(refus(construire_table(BASE, ROLES, modifier(plan_km_22, delai_declaration = -1)))),
                  attendu_22(controler_parametres_donnees = 1, controler_transition_periode = 1)))

# Formation de p (#186) : valeurs_parametres_donnees() n'est pas un contrôle,
# elle n'entre donc pas dans CONTROLES_22 (dont les comptes restent ceux de
# #22 et #82) ; son nombre d'appels se compte à part, par le même mécanisme
# (trace() sur l'espace de noms installé). Valeurs calculées à la main : p est
# formé une fois par controler_plan_roles() (sur le plan canonique), donc une
# fois par construire_table(), zéro fois par valider_plan() (les contrôles du
# plan reçu ne forment pas p) et par un plan refusé par valider_plan(), deux
# fois par rejouer_fiche() (contrôle 6, puis construire_table() : la couche
# plan-rôles passe deux fois au rejeu, M281). Contre-épreuve : le code
# antérieur à #186 donne 2, 2, 0, 1, 4 (mesuré à 7ebca1b).
compter_formations_p <- function(expr) {
  ns <- asNamespace("tablexp"); n <- new.env(); assign("n", 0L, envir = n)
  suppressMessages(trace("valeurs_parametres_donnees", where = ns, print = FALSE,
                         tracer = bquote(assign("n", get("n", envir = .(n)) + 1L, envir = .(n)))))
  on.exit(suppressMessages(untrace("valeurs_parametres_donnees", where = ns)))
  force(expr)
  get("n", envir = n)
}
verifier("formation de p (#186) : valeurs_parametres_donnees() appelée une fois par construire_table() (deux plans), zéro fois par un plan refusé et par valider_plan(), deux fois par rejouer_fiche()", {
  fiche_22 <- lire_fiche(ecrire_fiche(construire_table(BASE, ROLES, plan_km_22)$fiche))
  obtenu <- c(construire_table = compter_formations_p(construire_table(BASE, ROLES, plan_km_22)),
              donnees_seule = compter_formations_p(construire_table(BASE, ROLES, plan_donnees_22)),
              plan_refuse = compter_formations_p(refus(construire_table(BASE, ROLES, modifier(plan_km_22, delai_declaration = -1)))),
              valider_plan = compter_formations_p(tablexp:::valider_plan(plan_km_22)),
              rejouer_fiche = compter_formations_p(rejouer_fiche(BASE, fiche_22)))
  attendu <- c(construire_table = 1L, donnees_seule = 1L, plan_refuse = 0L, valider_plan = 0L, rejouer_fiche = 2L)
  if (identical(obtenu, attendu)) TRUE else
    sprintf("obtenu %s ; attendu %s", paste(names(obtenu), obtenu, sep = "=", collapse = " "),
            paste(names(attendu), attendu, sep = "=", collapse = " "))
})

# Valeurs validées (#82) : celles que controler_entrees() transmet aux étapes.
P_22 <- tablexp:::valeurs_parametres_donnees(VD, PER, 0)
REC_22 <- tablexp:::deduire_recette(ROLES)
CONV_22 <- tablexp:::resoudre_convention("plus_fine", REC_22$convention_native)
X_22 <- construire_table(BASE, ROLES, plan_km_22)
OBS_22 <- tablexp:::preparer_donnees(BASE, ROLES, P_22, "sexe", character(0), REC_22)$resultat$observations
EXPO_22 <- tablexp:::calculer_exposition(OBS_22, P_22, "sexe", REC_22, CONV_22, FALSE)
appel_brut_22 <- function(estimateurs, observations = EXPO_22$fenetres)
  tablexp:::calculer_taux_bruts(EXPO_22$resultat$exposition, "sexe", FALSE, EXPO_22$parametres$convention$retenue,
                                EXPO_22$parametres$unite_exposition, estimateurs, 0.95, REC_22, observations = observations,
                                p = P_22, parametres_exposition = EXPO_22$parametres)
verifier("contrôles (#82) : fonctions d'étape en appel direct, aucun contrôle exécuté (preparer_donnees(), calculer_exposition(), calculer_taux_bruts() avec et sans Kaplan-Meier, taux_kaplan_meier())", {
  ok <- list(
    donnees = ecart_22(compter_controles(tablexp:::preparer_donnees(BASE, ROLES, P_22, "sexe", character(0), REC_22)),
                       attendu_22()),
    exposition = ecart_22(compter_controles(tablexp:::calculer_exposition(OBS_22, P_22, "sexe", REC_22, CONV_22,
                                                                          FALSE)), attendu_22()),
    brut_km = ecart_22(compter_controles(appel_brut_22(c("poisson", "kaplan_meier"))), attendu_22()),
    brut = ecart_22(compter_controles(appel_brut_22(c("poisson", "binomial"))), attendu_22()),
    km = ecart_22(compter_controles(tablexp:::taux_kaplan_meier(EXPO_22$fenetres, EXPO_22$resultat$exposition, "sexe", P_22,
                                                               EXPO_22$parametres$convention$retenue, 0.95,
                                                               EXPO_22$parametres)), attendu_22()))
  if (all(vapply(ok, isTRUE, NA))) TRUE else paste(names(ok)[!vapply(ok, isTRUE, NA)], collapse = ", ")
})
verifier("contrôles (#82) : aucune fonction d'étape (ETAPES$fonction) ni taux_kaplan_meier() ne porte d'argument controler",
         !any(vapply(c(tablexp:::ETAPES$fonction, "taux_kaplan_meier"), function(f)
           "controler" %in% names(formals(get(f, asNamespace("tablexp")))), NA)))

verifier("contrôles : taux_kaplan_meier() en appel direct sur un data.frame avec une segmentation dupliquée -> erreur de programmation (garde), non un refus ni une table à colonne parasite",
         {
           e <- tryCatch(tablexp:::taux_kaplan_meier(OBS_22, EXPO_22$resultat$exposition, c("sexe", "sexe"), P_22,
                                                     EXPO_22$parametres$convention$retenue, 0.95, EXPO_22$parametres),
                         error = function(e) e)
           inherits(e, "error") && !inherits(e, "refus_tablexp") &&
             grepl("segmentation avec doublon (erreur de programmation)", conditionMessage(e), fixed = TRUE)
         })

# Appel direct avec les valeurs validées : mêmes objets que construire_table().
verifier("contrôles (#82) : preparer_donnees(), calculer_exposition() et calculer_taux_bruts() (Kaplan-Meier compris) appelées avec les valeurs validées rendent les étapes de construire_table() (identité exacte)", {
  d <- tablexp:::preparer_donnees(BASE, ROLES, P_22, "sexe", character(0), REC_22)
  identical(d[c("parametres", "resultat", "diagnostics")], X_22$etapes$donnees) &&
    identical(EXPO_22[c("parametres", "resultat", "diagnostics")], X_22$etapes$exposition) &&
    identical(appel_brut_22(c("poisson", "binomial", "kaplan_meier"))[c("parametres", "resultat", "diagnostics")],
              X_22$etapes$brut)
})
verifier("contrôles (#82) : calculer_exposition() avec les valeurs validées, convention native et forcée, sans et avec découpage par année, égale l'étape de construire_table() (identité exacte)", {
  ok <- vapply(list(c("plus_fine", FALSE), c("age_atteint_annee", FALSE), c("dernier_anniversaire", TRUE),
                    c("age_atteint_annee", TRUE)), function(a) {
    pl <- modifier(plan_type(), etapes = list(donnees = list(exclusions = character(0)),
                                              exposition = list(convention = a[1L], par_annee = as.logical(a[2L]))))
    cv <- tablexp:::resoudre_convention(a[1L], REC_22$convention_native)
    identical(tablexp:::calculer_exposition(OBS_22, P_22, "sexe", REC_22, cv,
                                            as.logical(a[2L]))[c("parametres", "resultat", "diagnostics")],
              construire_table(BASE, ROLES, pl)$etapes$exposition)
  }, logical(1L))
  if (all(ok)) TRUE else paste("cas", paste(which(!ok), collapse = ", "))
})

# Les contrôles de paramètres ne rendent aucune valeur (#186) : p se forme
# ailleurs (valeurs_parametres_donnees()), une seule fois (test « formation de
# p » ci-dessus).
verifier("contrôles (#186) : controler_parametres_donnees() et controler_transition_periode() rendent NULL, invisible, pour chaque transition prise en charge et les délais 0, 1 et 90", {
  tr <- tablexp:::TRANSITIONS
  ok <- unlist(lapply(seq_len(nrow(tr)), function(i) lapply(c(0, 1, 90), function(d) {
    t <- list(depart = tr$depart[i], arrivee = tr$arrivee[i])
    vide <- list(value = NULL, visible = FALSE)
    identical(withVisible(tablexp:::controler_parametres_donnees(t, PER, d, "sexe", character(0))), vide) &&
      identical(withVisible(tablexp:::controler_transition_periode(t, PER, d)), vide)
  })))
  if (all(ok)) TRUE else "un contrôle rend une valeur ou une valeur visible"
})
# Fin effective en un seul assistant (#308) : valeur calculée à la main
# (2024-12-31 = 20088 jours depuis 1970-01-01 ; moins 90 jours : 19998).
verifier("fin effective (#308) : fin_effective() rend un double, fin - délai (20088 - 90 = 19998), pour un délai double ou integer et des dates de stockage double ou integer ; p$borne = fin effective + 1 ; période vide et inventaires lus sur la même valeur", {
  fe <- tablexp:::fin_effective
  vp <- tablexp:::valeurs_parametres_donnees
  per_int <- PER; per_int$fin <- structure(20088L, class = "Date"); per_int$debut <- structure(16436L, class = "Date")
  ok_val <- identical(fe(PER, 90), 19998) && identical(fe(PER, 90L), 19998) && identical(fe(per_int, 90L), 19998) &&
    identical(fe(per_int, 0), 20088) && identical(as.numeric(PER$fin), 20088)
  ok_borne <- identical(vp(VD, PER, 90)$borne, 19999) && identical(vp(VD, PER, 90L)$borne, 19999) &&
    identical(vp(VD, per_int, 0L)$borne, 20089)
  # début = fin effective : admis (une journée) ; début = fin effective + 1 : période_vide, fin effective citée = celle de fin_effective()
  per_une <- list(debut = structure(19998, class = "Date"), fin = PER$fin)
  per_vide <- list(debut = structure(19999, class = "Date"), fin = PER$fin)
  ok_une <- is.null(tablexp:::controler_transition_periode(VD, per_une, 90))
  r <- tryCatch(tablexp:::controler_transition_periode(VD, per_vide, 90), refus_tablexp = function(r) r)
  ok_vide <- inherits(r, "refus_tablexp") && identical(r$motif, "periode_vide") &&
    identical(as.numeric(r$details$fin_effective), fe(per_vide, 90))
  # inventaires : dernière date = fin effective admise, fin effective + 1 refusée (inventaires_periode)
  inv <- function(dernier) structure(c(as.numeric(PER$debut) - 1, dernier), class = "Date")
  ok_inv <- is.null(tablexp:::controler_inventaires_plan(inv(19998), PER, 90)) &&
    identical((tryCatch(tablexp:::controler_inventaires_plan(inv(19999), PER, 90), refus_tablexp = function(r) r))$motif,
              "inventaires_periode")
  if (all(ok_val, ok_borne, ok_une, ok_vide, ok_inv)) TRUE
  else paste("écarts :", paste(c("valeurs", "borne", "une journée", "période vide", "inventaires")[!c(ok_val, ok_borne, ok_une, ok_vide, ok_inv)], collapse = ", "))
})
verifier("contrôles (#82) : recette_branche() et convention_retenue() n'existent plus (intégrées à deduire_recette() et resoudre_convention()) ; resoudre_convention() : plus_fine, native, forcée (valeur calculée à la main)", {
  ns <- asNamespace("tablexp")
  rc <- tablexp:::resoudre_convention
  !exists("recette_branche", envir = ns, inherits = FALSE) && !exists("convention_retenue", envir = ns, inherits = FALSE) &&
    identical(REC_22[c("recette", "convention_native", "roles_requis")],
              list(recette = "lignes_dates_completes", convention_native = "dernier_anniversaire",
                   roles_requis = c("date_naissance", "date_entree", "date_sortie", "cause_sortie"))) &&
    identical(rc("plus_fine", "dernier_anniversaire"),
              list(demandee = "plus_fine", native = "dernier_anniversaire", retenue = "dernier_anniversaire", forcee = FALSE)) &&
    identical(rc("dernier_anniversaire", "dernier_anniversaire")$forcee, FALSE) &&
    identical(rc("age_atteint_annee", "dernier_anniversaire"),
              list(demandee = "age_atteint_annee", native = "dernier_anniversaire", retenue = "age_atteint_annee",
                   forcee = TRUE))
})

# Deuxième recette fictive (#82, critère du corps ; avis (P) rafraîchi,
# critère 2) : deduire_recette() remplacée dans l'espace de noms par une
# recette de convention native age_atteint_annee (les rôles requis
# inchangés), puis restaurée. Depuis l'aiguillage sur le nom de la recette
# (ADR 0016, points 4.1 et 6.2 ; #169), un nom hors du catalogue est une
# erreur de programmation : la recette fictive garde le nom
# lignes_dates_completes et ne diffère que par sa convention native, que le
# catalogue ne lui donne pas. Sous plus_fine, l'étape exposition
# retient la convention native de la recette transmise (age_atteint_annee),
# et non celle de la recette de la branche (dernier_anniversaire) : la
# recette et la convention de l'étape égalent celles de la fiche.
recette_fictive_22 <- function(expr) {
  ns <- asNamespace("tablexp")
  ancienne <- get("deduire_recette", envir = ns)
  fictive <- function(roles) {
    r <- ancienne(roles)
    r$convention_native <- "age_atteint_annee"
    r
  }
  unlockBinding("deduire_recette", ns)
  assign("deduire_recette", fictive, envir = ns)
  on.exit({ assign("deduire_recette", ancienne, envir = ns); lockBinding("deduire_recette", ns) })
  force(expr)
}
verifier("contrôles (#82) : deuxième recette fictive (convention native age_atteint_annee) : recette et convention de l'étape exposition égales à celles de la fiche, convention retenue age_atteint_annee non forcée ; deduire_recette() restaurée", {
  x <- recette_fictive_22(construire_table(BASE, ROLES, plan_type()))
  pe <- x$etapes$exposition$parametres
  ok <- identical(x$fiche$recette, "lignes_dates_completes") && identical(pe$recette, x$fiche$recette) &&
    identical(pe$convention, x$fiche$convention) &&
    identical(pe$convention, list(demandee = "plus_fine", native = "age_atteint_annee", retenue = "age_atteint_annee",
                                  forcee = FALSE)) &&
    identical(x$etapes$exposition$resultat, construire_table(BASE, ROLES, modifier(plan_type(), etapes = list(
      donnees = list(exclusions = character(0)),
      exposition = list(convention = "age_atteint_annee", par_annee = FALSE))))$etapes$exposition$resultat)
  ok && identical(tablexp:::deduire_recette(ROLES)$recette, "lignes_dates_completes") &&
    bindingIsLocked("deduire_recette", asNamespace("tablexp"))
})

# Règle des noms complets (outils.R), écrite une seule fois.
verifier("noms_complets : présents, sans NA, non vides (valeur calculée à la main)",
         identical(vapply(list(c("a", "b"), "a", character(0), NULL, c("a", ""), "", c("a", NA), NA_character_),
                          tablexp:::noms_complets, logical(1L)),
                   c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE)))

# --- étape d'un état à l'état suivant (executer_etape() ; #643, ADR 0028, point 2.1) ---

# Nature : identité exacte. État initial écrit comme dans construire_table(),
# puis étapes exécutées une à une ; suite[[1]] : état initial.
suite_etats <- function(plan) {
  entrees <- tablexp:::controler_entrees(BASE, ROLES, plan, NULL, NULL)
  etat <- list(donnees = BASE, roles = ROLES, plan = entrees$plan, entrees = entrees, ponderation_x = NULL,
               etapes = list(), avertissements = tablexp:::avertissements_vides(), construite = NULL, finale = NULL,
               table_x = NULL, unique_x = NULL, combinaison_x = NULL, avant_x = NULL, fenetres = NULL,
               contributions = NULL, repliques = NULL)
  Reduce(function(e, nom) tablexp:::executer_etape(nom, e), names(entrees$plan$etapes), etat, accumulate = TRUE)
}
plan_km <- function() {
  plan <- plan_complet()
  plan$etapes$brut$estimateurs <- c("poisson", "binomial", "kaplan_meier")
  plan
}
verifier("executer_etape() (#643) : étapes exécutées une à une, triplets identical() à ceux de construire_table() ; mêmes éléments de l'état à chaque étape, NULL compris ; entrées inchangées", {
  suite <- suite_etats(plan_km())
  fixes <- c("donnees", "roles", "plan", "entrees", "ponderation_x")
  identical(suite[[4L]]$etapes, construire_table(BASE, ROLES, plan_km())$etapes) &&
    all(vapply(suite, function(e) identical(names(e), names(suite[[1L]])) && identical(e[fixes], suite[[1L]][fixes]), NA)) &&
    identical(lapply(suite, function(e) names(e$etapes)),
              list(NULL, "donnees", c("donnees", "exposition"), c("donnees", "exposition", "brut")))
})
verifier("executer_etape() (#643, #38) : fenêtres portées par l'état entre exposition et brut seulement, et sous Kaplan-Meier seulement ; jamais dans les triplets", {
  presentes <- function(plan) vapply(suite_etats(plan), function(e) inherits(e$fenetres, "fenetres_exposition"), NA)
  identical(presentes(plan_km()), c(FALSE, FALSE, TRUE, FALSE)) && !any(presentes(plan_complet())) &&
    all(vapply(suite_etats(plan_km())[[4L]]$etapes, function(t) identical(names(t), c("parametres", "resultat", "diagnostics")), NA))
})
verifier("executer_etape() (#643) : étape reprise du même état : même état rendu, état reçu inchangé ; table d'exposition ou plan remplacés dans l'état : lus par l'étape brut, plan de l'état et non celui d'entrees", {
  recu <- suite_etats(plan_complet())[[3L]]
  copie <- unserialize(serialize(recu, NULL))
  un <- tablexp:::executer_etape("brut", recu)
  double <- recu
  double$etapes$exposition$resultat$exposition$evenements <- 2L * recu$etapes$exposition$resultat$exposition$evenements
  deux <- tablexp:::executer_etape("brut", double)
  identical(un, tablexp:::executer_etape("brut", recu)) && identical(recu, copie) &&
    identical(deux$etapes$brut$resultat$poisson$evenements, 2L * un$etapes$brut$resultat$poisson$evenements) &&
    sum(un$etapes$brut$resultat$poisson$evenements) == 1L && {
      # Plan de l'état (un estimateur) différent d'entrees$plan (deux).
      reduit <- recu
      reduit$plan$etapes$brut$estimateurs <- "poisson"
      identical(reduit$entrees$plan$etapes$brut$estimateurs, c("poisson", "binomial")) &&
        identical(names(un$etapes$brut$resultat), c("poisson", "binomial")) &&
        identical(names(tablexp:::executer_etape("brut", reduit)$etapes$brut$resultat), "poisson")
    }
})
