# -----------------------------------------------------------------------------
#  tests/unitaires/test_ponderation_montants.R : tables pondérées par les
#  montants (E2.8 ; issues #626 et #627 ; ADR 0027), modules `donnees`,
#  `exposition` et `brut`
#
#  Objets éprouvés :
#  - motifs de ligne du montant (ADR 0027, point 4) : MOTIFS_MONTANT,
#    LIBELLES_MOTIFS, evaluer_motifs(), preparer_donnees() ; l'évaluation est
#    éprouvée par les fonctions internes ; la table des conditions et la
#    grille des configurations sont dans test_motifs_non_evalues.R ;
#  - rôle facultatif et propriété ponderation_montants (points 1 et 2) ;
#  - ADMISSION_PONDERATION, controler_admission_ponderation() (point 3) ;
#  - champ definition_montant du plan (point 5) : forme, présence, forme
#    canonique, écriture et relecture ;
#  - paliers_montant() et resultat$paliers de l'étape donnees (point 6),
#    avertissements ponderation_unite_contrat, ponderation_lignes_identiques
#    (lignes_repetees()) et exclusion_montant, rendu au rapport figé (point
#    10.2) ;
#  - étape exposition (points 7 et 9) : cinq colonnes pondérées, refus
#    ponderation_hors_plage, diagnostics, hypothèses déclarées ;
#  - étape brut (point 8) : taux_poisson_pondere(), table poisson_pondere,
#    états, statuts, avertissement, mentions du rapport figé, loi vraie
#    retrouvée sur un jeu simulé (constat) ;
#  chaque refus est obtenu par construire_table() et par rejouer_fiche().
#  Nature des attendus : valeurs écrites à la main (codes, libellés visés par
#  actuary, numéros de ligne des petits jeux écrits ici) ; identités exactes
#  entre deux appels quand le nom du test le dit ; oracle écrit dans le test,
#  sans le moteur, sur un tirage à graine fixée.
# -----------------------------------------------------------------------------

D <- as.Date
MM <- c("montant_manquant", "montant_non_fini", "montant_non_positif")
MOTIFS_TETE <- tablexp:::MOTIFS_TETE
P <- tablexp:::valeurs_parametres_donnees(list(depart = "vivant", arrivee = "deces"),
                                          list(debut = D("2015-01-01"), fin = D("2024-12-31")), 0)
# Un contrat en cours par montant, une tête par contrat, aucun autre défaut.
base <- function(montant) {
  n <- length(montant)
  data.frame(ctr = paste0("C", seq_len(n)), tete = paste0("T", seq_len(n)), sx = "H", nai = D("1950-03-15"),
             ent = D("2016-01-01"), sor = D(NA), cause = "en_cours", mon = montant, stringsAsFactors = FALSE)
}
ROLES <- c(id_contrat = "ctr", id_tete = "tete", sexe = "sx", date_naissance = "nai", date_entree = "ent",
           date_sortie = "sor", cause_sortie = "cause")
ROLES_M <- c(ROLES, montant = "mon")
mot <- function(d, roles = ROLES_M)
  tablexp:::evaluer_motifs(d, roles, P$debut, P$fin, P$borne, "sexe", P$transition$etat_de)$motifs
prep <- function(d, exclusions, roles = ROLES_M) tryCatch(
  tablexp:::preparer_donnees(d, roles, P, "sexe", exclusions, tablexp:::deduire_recette(roles)),
  refus_tablexp = function(e) e)
leves <- function(m) m[lengths(m) > 0L]

# --- codes, ordre et libellés (points 4.1 et 4.2) -------------------------------

verifier("motifs du montant (valeur écrite à la main) : trois codes, derniers de MOTIFS_LIGNES, dont les seize premiers sont inchangés", {
  identical(tablexp:::MOTIFS_MONTANT, MM) &&
    identical(tablexp:::MOTIFS_LIGNES,
              c("id_contrat_manquant", "id_tete_manquant", "naissance_manquante", "entree_manquante",
                "sortie_manquante", "cause_manquante", "cause_hors_modalites", "sexe_manquant",
                "sexe_hors_modalites", "segment_manquant", "naissance_apres_entree", "sortie_avant_entree",
                "en_cours_avant_fin", "annee_naissance_incoherente", "age_aberrant", "contrat_duplique", MM))
})
verifier("motifs du montant (valeur écrite à la main) : libellés visés par actuary", {
  identical(unname(tablexp:::LIBELLES_MOTIFS[MM]),
            c("montant manquant (rôle montant déclaré)", "montant infini (rôle montant déclaré)",
              "montant nul ou négatif (rôle montant déclaré)"))
})

# --- partage des trois motifs (point 4.1) ----------------------------------------

verifier("partage des motifs (valeur écrite à la main) : NA et NaN manquants ; +Inf et -Inf non finis ; -Inf, 0 et négatif non positifs (-Inf lève deux motifs) ; plus petit double positif sans motif ; aucun autre motif", {
  m <- mot(base(c(100, NA, NaN, Inf, -Inf, 0, -5, 4.94065645841247e-324)))
  identical(leves(m), list(montant_manquant = 2:3, montant_non_fini = 4:5, montant_non_positif = 5:7))
})
verifier("partage des motifs, colonne integer (valeur écrite à la main) : NA manquant, 0 et négatif non positifs, aucun non fini",
         identical(leves(mot(base(c(100L, NA, 0L, -5L)))), list(montant_manquant = 2L, montant_non_positif = 3:4)))
verifier("montants tous valides (identité exacte) : motifs identical() à ceux de l'appel sans le rôle, aucun levé", {
  d <- base(c(100, 0.5, 1e300))
  identical(mot(d), mot(d, ROLES)) && !length(leves(mot(d)))
})

# --- sans le rôle : au tableau, non évalués, à zéro (point 4.1) ----------------------

D_DEFAUTS <- base(c(100, NA, Inf, 0))
verifier("sans le rôle (valeur écrite à la main) : colonne à défauts non lue, aucune ligne refusée ; tableau de 23 motifs, ceux du montant en lignes 17 à 19, de nature ligne, à zéro, non exclus ; motifs de tête en lignes 20 à 23", {
  r <- prep(D_DEFAUTS, character(0), ROLES)
  t <- r$diagnostics$motifs
  !inherits(r, "refus_tablexp") && nrow(t) == 23L && identical(t$motif[17:19], MM) &&
    identical(t$nature, rep(c("ligne", "tete"), c(19L, 4L))) && identical(t$motif[20:23], MOTIFS_TETE) &&
    all(t$nombre == 0L) && !any(t$exclu)
})
verifier("sans le rôle, règle d'exclusion sur chaque motif du montant (valeur écrite à la main) : aucune ligne écartée, avertissement exclusion_motif_non_evalue par règle, cause « rôle « montant » non déclaré »", {
  r <- prep(D_DEFAUTS, MM, ROLES)
  a <- r$avertissements[r$avertissements$code == "exclusion_motif_non_evalue", ]
  identical(r$resultat$nombre_lignes_exclues, 0L) &&
    identical(a$message, sprintf(paste("Règle d'exclusion « %s » sans objet dans cette configuration, la règle n'écarte",
                                       "aucune ligne : motif non évalué, rôle « montant » non déclaré."), MM))
})

# --- refus par défaut et règle d'exclusion --------------------------------------------

for (k in list(list("montant_manquant", NA_real_), list("montant_non_fini", Inf), list("montant_non_positif", 0)))
  verifier(sprintf("%s (valeur écrite à la main) : refus ligne_invalide sans règle ; sous la règle, la ligne seule est écartée, l'autre contrat de la tête reste", k[[1]]), {
    d <- base(c(100, k[[2]], 100)); d$tete[1:2] <- "T1"
    x <- prep(d, character(0)); r <- prep(d, k[[1]])
    inherits(x, "refus_tablexp") && identical(x$motif, "ligne_invalide") &&
      identical(x$details$lignes, stats::setNames(list(2L), k[[1]])) &&
      identical(r$resultat$numeros_conserves, c(1L, 3L)) &&
      identical(r$resultat$lignes_exclues, stats::setNames(list(2L), k[[1]]))
  })

# --- motifs de tête (point 4.4) ----------------------------------------------------

# T1 : contrat clos par le décès (ligne 1), contrat en cours (ligne 2) ; T2 seule.
deces <- function(montant) {
  d <- base(c(montant, 100, 100))
  d$tete[2L] <- "T1"; d$sor[1L] <- D("2018-06-30"); d$cause[1L] <- "deces"
  d
}
for (v in c(NA, Inf, -Inf, 0))
  verifier(sprintf("montant %s sur la ligne du décès (valeur écrite à la main) : la ligne reste évaluée, tete_observee_apres_deces sur les lignes 1 et 2 ; les règles du montant seules ne suffisent pas, refus ; avec la règle de tête, T1 entière écartée", v), {
    d <- deces(v)
    x <- prep(d, MM); r <- prep(d, c(MM, "tete_observee_apres_deces"))
    identical(mot(d)$tete_observee_apres_deces, 1:2) && inherits(x, "refus_tablexp") &&
      identical(x$details$lignes, list(tete_observee_apres_deces = 1:2)) &&
      identical(r$resultat$numeros_conserves, 3L)
  })
verifier("incohérences de naissance, de sexe et de segment portées par une ligne à montant nul (valeur écrite à la main) : chaque motif de tête sur les lignes 1 et 2", {
  d <- base(c(0, 100, 100)); d$tete[2L] <- "T1"
  d$nai[1L] <- D("1950-03-16"); d$sx[1L] <- "F"; d$seg <- c("a", "b", "b")
  m <- tablexp:::evaluer_motifs(d, c(ROLES_M, segment = "seg"), P$debut, P$fin, P$borne, c("sexe", "segment"),
                                "tete")$motifs
  identical(leves(m), list(montant_non_positif = 1L, tete_naissance_incoherente = 1:2, tete_sexe_incoherent = 1:2,
                           tete_segment_incoherent = 1:2))
})
verifier("ligne à montant nul et à sexe manquant (valeur écrite à la main) : un motif de ligne hors du montant l'écarte de l'évaluation des motifs de tête", {
  d <- base(c(0, 100, 100)); d$tete[2L] <- "T1"; d$nai[1L] <- D("1950-03-16"); d$sx[1L] <- NA
  identical(leves(mot(d)), list(sexe_manquant = 1L, montant_non_positif = 1L))
})

# --- rôle facultatif et propriété de la recette (points 1 et 2) ----------------------

LIGNES <- "lignes_dates_completes"
verifier("rôle montant (valeur écrite à la main) : facultatif de la seule recette des lignes, type numerique (integer, double) ; trois recettes ; le type « double fini > 0 » n'existe plus", {
  f <- tablexp:::CATALOGUE_RECETTES
  cr <- catalogue_roles()
  identical(vapply(f$facultatifs, function(x) "montant" %in% x, NA), c(TRUE, FALSE, FALSE)) && nrow(f) == 3L &&
    identical(cr$type_admis[cr$role == "montant"], "integer, double") &&
    identical(cr$recettes[cr$role == "montant"], LIGNES) &&
    !("reel_strictement_positif" %in% names(tablexp:::TYPES_ADMIS)) &&
    nrow(tablexp:::MATRICE_RECETTES) == 51L && identical(tablexp:::VERSION_FICHE, 8L)
})
verifier("montants_par_ligne (valeur écrite à la main) : FALSE sans le rôle, avec ou sans id_contrat ; FALSE avec id_contrat, TRUE sinon, avec ou sans id_tete", {
  m <- function(r, ...) tablexp:::deduire_recette(r[!(names(r) %in% c(...))])$montants_par_ligne
  identical(c(m(ROLES), m(ROLES, "id_contrat"), m(ROLES_M), m(ROLES_M, "id_tete"), m(ROLES_M, "id_contrat"),
              m(ROLES_M, "id_contrat", "id_tete")), c(FALSE, FALSE, FALSE, FALSE, TRUE, TRUE))
})
verifier("ponderation_montants et montants_par_tete (valeur écrite à la main) : FALSE sans le rôle, TRUE avec lui, montants_par_tete FALSE sans id_tete ; autres propriétés de la recette identical()", {
  a <- tablexp:::deduire_recette(ROLES); b <- tablexp:::deduire_recette(ROLES_M)
  n <- setdiff(names(a), c("ponderation_montants", "montants_par_tete"))
  sans_tete <- tablexp:::deduire_recette(ROLES_M[names(ROLES_M) != "id_tete"])
  identical(c(a$montants_par_tete, b$montants_par_tete, sans_tete$montants_par_tete), c(FALSE, TRUE, FALSE)) &&
    isTRUE(sans_tete$ponderation_montants) && identical(a$ponderation_montants, FALSE) && identical(b$ponderation_montants, TRUE) && identical(a[n], b[n])
})
verifier("rôle montant, type : integer, double, NA, infinis et négatifs admis par controler_roles()", {
  cr <- function(v) { d <- base(rep(1, length(v))); d$mon <- v
    tryCatch(tablexp:::controler_roles(d, ROLES_M, "sexe"), refus_tablexp = function(e) e) }
  all(vapply(list(1:2, c(1.5, NA), c(-Inf, 0)), function(v) isTRUE(cr(v)$ponderation_montants), NA))
})

# --- construction et rejeu : mêmes refus ------------------------------------------------

VU <- list(date_certification = D(character(0)), echeance_validite = D(character(0)), usage_declare = character(0))
DM <- list(nature = "capital décès", date_mesure = "constant", reassurance = "brut")
plan_de <- function(definition = NULL, exclusions = character(0), ...) {
  p <- list(transition = list(depart = "vivant", arrivee = "deces"),
            periode = list(debut = D("2015-01-01"), fin = D("2024-12-31")), delai_declaration = 0)
  if (!is.null(definition)) p$definition_montant <- definition
  modifyList(c(p, list(segmentation = "sexe", validite_usage = VU,
                       etapes = list(donnees = list(exclusions = exclusions),
                                     exposition = list(convention = "plus_fine", par_annee = FALSE)))), list(...))
}
D_OK <- base(c(100, 200, 300))
FICHE <- construire_table(D_OK, ROLES, plan_de())$fiche
rf <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(e) e)
# Refus de construire_table() si rejouer_fiche(), sur une fiche aux mêmes rôles
# et plan, lève le même (module, motif, message, details) ; sinon NULL.
# `empreinte` : la fiche porte aussi l'empreinte des données `d` (refus levé
# par une étape, après le contrôle de l'empreinte par le rejeu).
refus_double <- function(plan, roles = ROLES_M, d = D_OK, empreinte = FALSE) {
  f <- FICHE; f$plan <- plan; f$roles <- roles
  if (empreinte) f$empreintes$donnees <- tablexp:::empreinte_donnees(d, roles)
  champs <- function(r) list(r$module, r$motif, conditionMessage(r), r$details)
  a <- rf(construire_table(d, roles, plan)); b <- rf(rejouer_fiche(d, f))
  if (is.null(a) || is.null(b) || !identical(champs(a), champs(b))) NULL else a
}
est <- function(r, module, motif, message, details) {
  if (is.null(r)) "aucun refus, ou refus différent par rejouer_fiche()"
  else if (!identical(c(r$module, r$motif), c(module, motif))) paste(r$module, r$motif)
  else if (!identical(conditionMessage(r), message)) conditionMessage(r)
  else if (!identical(r$details, details)) "details" else TRUE
}
de <- function(dimension, etape = NA_character_, parametre = NA_character_, valeur = NA_character_)
  list(dimension = dimension, etape = etape, parametre = parametre, valeur = valeur)

verifier("rôle montant sous les agrégats et sous les stocks (valeur écrite à la main) : refus existant role_non_pris_en_charge, qui nomme la recette qui l'emploie (point 1.3) ; construction et rejeu", {
  ag <- data.frame(a = 60, ev = 1, x = 2, mon = 1)
  st <- data.frame(id = "C1", t = "inventaire", di = D("2015-12-31"), n = D("1950-01-01"), s = D(NA),
                   c = NA_character_, mon = 1, stringsAsFactors = FALSE)
  p <- plan_de(DM); p$segmentation <- character(0)
  a <- refus_double(p, c(age = "a", evenements = "ev", exposition_centrale = "x", montant = "mon"), ag)
  b <- refus_double(p, c(id_contrat = "id", type_ligne = "t", date_inventaire = "di", date_naissance = "n",
                         date_sortie = "s", cause_sortie = "c", montant = "mon"), st)
  if (is.null(a) || is.null(b)) return("aucun refus, ou refus différent par rejouer_fiche()")
  texte <- function(recette) sprintf(paste("Rôle déclaré que la recette « %s » n'emploie pas : « montant » (colonne",
                                           "« mon », employé par la recette « lignes_dates_completes ») ; l'ignorer",
                                           "changerait le sens du résultat, la construction est refusée."), recette)
  identical(c(a$motif, b$motif), rep("role_non_pris_en_charge", 2L)) &&
    identical(conditionMessage(a), texte("agregats")) && identical(conditionMessage(b), texte("stocks_successifs"))
})

# Le type est jugé par controler_roles(), avant toute étape : evaluer_motifs()
# comparerait des textes (« a » n'y lève aucun motif).
for (k in list(list("character", c("100", "a", "0")), list("factor", factor(c("100", "a", "0"))),
               list("logical", c(TRUE, FALSE, NA))))
  verifier(sprintf("rôle montant, colonne %s (valeur écrite à la main) : refus type_incompatible, avant toute étape ; construction et rejeu", k[[1]]), {
    d <- D_OK; d$mon <- k[[2]]
    est(refus_double(plan_de(DM), d = d), "donnees", "type_incompatible",
        sprintf("Type incompatible : rôle « montant », colonne « mon » : integer, double attendu, %s reçu.", k[[1]]),
        list(role = "montant", colonne = "mon", type_attendu = "integer, double"))
  })

# --- définition du montant : présence et forme (point 5) ------------------------------------

verifier("definition_montant_manquante (texte d'actuary) : rôle déclaré, champ absent ; construction et rejeu",
         est(refus_double(plan_de()), "construire_table", "definition_montant_manquante",
             paste("Le rôle « montant » est déclaré : le plan doit porter le champ definition_montant (nature,",
                   "date_mesure, reassurance) ; aucune valeur par défaut."), list(champ = "definition_montant")))
verifier("definition_montant_inattendue (texte d'actuary) : champ présent sans le rôle ; construction et rejeu",
         est(refus_double(plan_de(DM), ROLES), "construire_table", "definition_montant_inattendue",
             paste("Le plan porte le champ definition_montant alors que le rôle « montant » n'est pas déclaré : la",
                   "construction ne serait pas pondérée."), list(definition_montant = DM)))
MSG_DM <- paste("La définition du montant (definition_montant) doit être une liste nommée de trois chaînes uniques, sans",
                "autre attribut : nature (texte non vide), date_mesure (constant, entree_contrat ou debut_observation)",
                "et reassurance (brut ou net).")
avec_dm <- function(...) modifyList(DM, list(...))
for (k in list(list("vecteur de chaînes", unlist(DM)), list("élément absent", DM[-3L]),
               list("élément de trop", c(DM, list(autre = "x"))), list("sans noms", unname(DM)),
               list("data.frame", as.data.frame(DM)), list("nature vide", avec_dm(nature = "")),
               list("nature d'espaces", avec_dm(nature = " \t\n")), list("nature NA", avec_dm(nature = NA_character_)),
               list("nature de longueur 2", avec_dm(nature = c("a", "b"))),
               list("nature à attribut", avec_dm(nature = c(x = "a"))), list("nature non texte", avec_dm(nature = 1)),
               list("date_mesure NA", avec_dm(date_mesure = NA_character_)),
               list("date_mesure en Date", avec_dm(date_mesure = D("2020-01-01"))),
               list("reassurance hors modalités", avec_dm(reassurance = "Brut"))))
  verifier(sprintf("definition_montant_invalide (texte d'actuary), %s ; construction et rejeu", k[[1]]),
           est(refus_double(plan_de(k[[2]])), "donnees", "definition_montant_invalide", MSG_DM,
               list(definition_montant = k[[2]])))
# Nature que l'écrivain de la fiche n'admet pas (etat_chaines(), #417) : refus
# dès valider_plan(), non plus à l'empreinte du résultat, étapes exécutées.
# Une chaîne non marquée se lit dans la locale de la session : indéterminée
# sous la locale C.
MSG_NATURE <- paste("La définition du montant (definition_montant) porte une nature qui ne se convertit pas en UTF-8",
                    "valide sans deviner son encodage : elle n'est pas retenue. Vérifier l'encodage déclaré de la chaîne",
                    "(fonction Encoding() de R), ou celui du fichier dont elle vient.")
NATURE_L1 <- "rente \xe9"; Encoding(NATURE_L1) <- "latin1"
NATURE_OCTETS <- "rente \xe9"; Encoding(NATURE_OCTETS) <- "bytes"
NATURE_FAUSSE <- "rente \xe9"; Encoding(NATURE_FAUSSE) <- "UTF-8"
NATURE_NUE <- "rente \xe9"; Encoding(NATURE_NUE) <- "unknown"
if (!isTRUE(l10n_info()[["Latin-1"]]))
  verifier("definition_montant_invalide, nature non marquée hors UTF-8 : motif de l'écrivain chaine_non_utf8 sous UTF-8, chaine_codage_indetermine sous C ; valider_plan(), construction et rejeu", {
    d <- list(motif_ecriture = if (isTRUE(l10n_info()[["UTF-8"]])) "chaine_non_utf8" else "chaine_codage_indetermine")
    p <- plan_de(avec_dm(nature = NATURE_NUE)); r <- rf(valider_plan(p))
    if (is.null(r) || !identical(r$details, d)) "valider_plan()"
    else est(refus_double(p), "donnees", "definition_montant_invalide", MSG_NATURE, d)
  })
for (k in list(list("d'encodage « bytes »", NATURE_OCTETS, "chaine_codage_bytes"),
               list("marquée UTF-8 sans l'être", NATURE_FAUSSE, "chaine_non_utf8")))
  verifier(sprintf("definition_montant_invalide, nature %s : motif de l'écrivain %s ; valider_plan(), construction et rejeu", k[[1]], k[[3]]), {
    p <- plan_de(avec_dm(nature = k[[2]])); r <- rf(valider_plan(p)); d <- list(motif_ecriture = k[[3]])
    if (is.null(r) || !identical(r$details, d)) "valider_plan()"
    else est(refus_double(p), "donnees", "definition_montant_invalide", MSG_NATURE, d)
  })
verifier("nature latin-1 marquée (identité exacte) : admise ; même empreinte du résultat et même fiche écrite que la nature UTF-8 ; rejeu de la fiche relue, objet identical() hors execution", {
  sans <- function(o) { o$execution <- NULL; o }
  a <- construire_table(D_OK, ROLES_M, plan_de(avec_dm(nature = NATURE_L1)))
  b <- construire_table(D_OK, ROLES_M, plan_de(avec_dm(nature = "rente \u00e9")))
  r <- rejouer_fiche(D_OK, lire_fiche(ecrire_fiche(a$fiche)))
  objet <- Filter(function(o) is.list(o) && "etapes" %in% names(o), c(list(r), r))[[1L]]
  identical(a$fiche$empreintes, b$fiche$empreintes) && identical(ecrire_fiche(a$fiche), ecrire_fiche(b$fiche)) &&
    identical(sans(objet), sans(a))
})
verifier("definition_montant présent à NULL : definition_montant_invalide, non un champ absent", {
  p <- plan_de(DM); p["definition_montant"] <- list(NULL)
  identical(rf(valider_plan(p))$motif, "definition_montant_invalide")
})
verifier("montant_mesure_apres_debut (texte d'actuary) : date_mesure = sortie_ou_extraction ; construction et rejeu",
         est(refus_double(plan_de(avec_dm(date_mesure = "sortie_ou_extraction"))), "donnees", "montant_mesure_apres_debut",
             paste("Montant mesuré à la sortie ou à l'extraction : le montant dépend alors de la durée observée et le taux",
                   "pondéré est biaisé (de l'ordre de −20 % pour des montants revalorisés de 5 % par an sur dix ans, +29 %",
                   "s'ils baissent de 5 % par an, à intensité 0,02). Déclarer le montant à l'entrée du contrat ou au début",
                   "de l'observation ; si le montant ne varie pas, déclarer « constant »."),
             list(date_mesure = "sortie_ou_extraction")))
verifier("date_mesure_inconnue (texte d'actuary) : autre valeur ; construction et rejeu",
         est(refus_double(plan_de(avec_dm(date_mesure = "Constant"))), "donnees", "date_mesure_inconnue",
             paste("Date de mesure du montant inconnue : « Constant » (valeurs admises : constant, entree_contrat,",
                   "debut_observation)."), list(date_mesure = "Constant")))
verifier("definition_montant : trois dates de mesure et deux modalités de réassurance admises par valider_plan() ; champ de CHAMPS_PLAN après inventaires, hors de CHAMPS_PLAN_REQUIS", {
  ok <- vapply(c("constant", "entree_contrat", "debut_observation"), function(j) vapply(c("brut", "net"), function(r)
    is.null(rf(valider_plan(plan_de(avec_dm(date_mesure = j, reassurance = r))))), NA), logical(2L))
  k <- match(c("inventaires", "definition_montant"), tablexp:::CHAMPS_PLAN)
  all(ok) && identical(diff(k), 1L) && !("definition_montant" %in% tablexp:::CHAMPS_PLAN_REQUIS)
})
cn <- function(p) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES,
                                           tablexp:::ordres_canoniques())
verifier("canoniser_plan : definition_montant après delai_declaration, éléments dans l'ordre nature, date_mesure, reassurance, valeurs inchangées ; idempotente ; champ absent d'un plan sans définition", {
  p <- cn(plan_de(DM[c(3L, 1L, 2L)]))
  identical(p$definition_montant, DM) && identical(names(p)[3:5], c("delai_declaration", "definition_montant", "segmentation")) &&
    identical(cn(p), p) && !("definition_montant" %in% names(cn(plan_de())))
})
verifier("ecrire_plan() puis lire_plan() : plan à definition_montant identical(), nature à accents, guillemets, tabulation et saut de ligne comprise", {
  p <- cn(plan_de(avec_dm(nature = "rente « nette »\t\"x\"\nligne 2")))
  identical(lire_plan(ecrire_plan(p)), p)
})

# --- admission (point 3) ------------------------------------------------------------------

ADM <- tablexp:::ADMISSION_PONDERATION
RAISONS <- tablexp:::RAISONS_REFUS_PONDERATION
# Catalogues des paramètres à valeurs énumérées, lus dans les modules ; tout
# autre paramètre non double a une seule ligne, de valeur NA.
CATALOGUES <- list(
  "brut/estimateurs" = tablexp:::ESTIMATEURS_BRUT, "lissage/methode" = tablexp:::METHODES_LISSAGE,
  "positionnement/methode" = tablexp:::METHODES_POSITIONNEMENT, "fermeture/methode" = tablexp:::METHODES_FERMETURE,
  "fermeture/variante_methode" = c(tablexp:::VARIANTE_METHODE_AUCUNE, tablexp:::METHODES_FERMETURE),
  "table_unique/voie" = tablexp:::VOIES_TABLE_UNIQUE, "marge/echelle" = tablexp:::ECHELLES_MARGE,
  "validation/relation_table" = names(tablexp:::RELATIONS_TABLE),
  "comparaison/methode_fermeture_comparaison" = c(tablexp:::METHODE_FERMETURE_COMPARAISON_AUCUNE,
                                                  tablexp:::METHODES_FERMETURE_SUITE))
# Complétude (point 3.4) : TRUE ou les écarts.
completude <- function(a) {
  e <- character(0)
  dire <- function(...) e <<- c(e, paste(...))
  egal <- function(x, y) !anyDuplicated(x) && setequal(x, y)
  po <- a[a$dimension == "porteur", ]; et <- a[a$dimension == "etape", ]; va <- a[a$dimension == "valeur", ]
  if (nrow(po) + nrow(et) + nrow(va) != nrow(a)) dire("dimension inconnue")
  if (!egal(po$valeur, tablexp:::TRANSITIONS$etat_de)) dire("porteurs")
  if (!egal(et$etape, tablexp:::ETAPES$etape)) dire("étapes")
  if (!all(a$admis %in% c("oui", "non")) || !identical(is.na(a$motif), a$admis == "oui")) dire("admis et motif")
  if (!all(a$motif[a$admis == "non"] %in% names(RAISONS))) dire("motif sans texte")
  attendus <- unlist(lapply(et$etape[et$admis == "oui"], function(x) {
    q <- tablexp:::PARAMETRES_ETAPES[[x]]
    paste(rep(x, sum(q$type != "double")), q$parametre[q$type != "double"], sep = "/")
  }))
  cles <- paste(va$etape, va$parametre, sep = "/")
  if (!setequal(cles, as.character(attendus))) dire("paramètres :", setdiff(union(cles, attendus), intersect(cles, attendus)))
  for (k in unique(cles)) {
    v <- va$valeur[cles == k]
    if (if (is.null(CATALOGUES[[k]])) !identical(v, NA_character_) else !egal(v, CATALOGUES[[k]])) dire("valeurs :", k)
  }
  if (length(e)) e else TRUE
}
verifier("ADMISSION_PONDERATION, complétude contre TRANSITIONS, ETAPES, PARAMETRES_ETAPES (tout paramètre non double des étapes admises) et les catalogues de méthodes ; aucun motif sans texte", completude(ADM))
verifier("ADMISSION_PONDERATION (valeur écrite à la main, ADR 0027, point 3.2) : porteur tete admis, contrat refusé ; étapes donnees, exposition, brut, positionnement, fermeture, marge, coherence_regularite, validation et comparaison admises ; refus par valeur : binomial, kaplan_meier, brass, glm_reference, comme méthode et comme variante de fermeture, kannisto_k2, la marge par quantile, qui exige l'étape incertitude (#531), et la relation lissee ; motif de chaque étape", {
  et <- ADM[ADM$dimension == "etape", ]
  propres <- c(lissage = "lissage_pondere", table_unique = "table_unique_ponderee",
               incertitude = "incertitude_ponderee", homogeneite = "homogeneite_ponderee",
               importance_exclusions = "importance_exclusions_ponderee")
  attendu <- ifelse(et$etape %in% names(propres), unname(propres[et$etape]), "ponderation_etape_non_admise")
  attendu[et$etape %in% c("donnees", "exposition", "brut", "positionnement", "fermeture", "marge", "coherence_regularite",
                          "validation", "comparaison")] <- NA
  va <- ADM[ADM$dimension == "valeur", ]; non <- va[va$admis == "non", ]
  identical(paste(non$etape, non$parametre, non$valeur, non$motif),
            c("brut estimateurs binomial binomial_pondere", "brut estimateurs kaplan_meier kaplan_meier_pondere",
              "positionnement methode brass positionnement_modele_pondere",
              "positionnement methode glm_reference positionnement_modele_pondere",
              "fermeture methode kannisto_k2 kannisto_k2_pondere",
              "fermeture variante_methode kannisto_k2 kannisto_k2_pondere", "marge echelle intensite_quantile incertitude_ponderee", "validation relation_table lissee lissage_pondere")) &&
    identical(paste(va$etape, va$parametre, va$valeur)[!is.na(va$valeur) & va$admis == "oui"],
              c("brut estimateurs poisson", "positionnement methode smr",
                paste("fermeture methode", c("denuit_goderniaux", "kannisto_k1", "coale_kisker")),
                paste("fermeture variante_methode", c("aucune", "denuit_goderniaux", "kannisto_k1", "coale_kisker")),
                paste("marge echelle", c("qx", "intensite")),
                paste("validation relation_table", c("independante", "ajustee_hors_outil", "positionnee")),
                paste("comparaison methode_fermeture_comparaison", c("aucune", "denuit_goderniaux", "kannisto_k1", "coale_kisker")))) &&
    identical(ADM$valeur[1:2], c("tete", "contrat")) && identical(ADM$admis[1:2], c("oui", "non")) &&
    identical(ADM$motif[1:2], c(NA, "ponderation_transition_contrat")) && identical(et$motif, attendu)
})
ligne <- function(etape, parametre, valeur, admis = "oui", motif = NA_character_)
  data.frame(dimension = "valeur", etape = etape, parametre = parametre, valeur = valeur, admis = admis, motif = motif,
             stringsAsFactors = FALSE)
admettre <- function(a, etapes) { k <- a$etape %in% etapes; a$admis[k] <- "oui"; a$motif[k] <- NA; a }
Q_TU <- tablexp:::PARAMETRES_ETAPES$table_unique
Q_TU <- setdiff(Q_TU$parametre[Q_TU$type != "double"], "voie")
ADM_E <- rbind(admettre(ADM, "table_unique"), ligne("table_unique", "voie", tablexp:::VOIES_TABLE_UNIQUE),
               ligne("table_unique", Q_TU, NA_character_))
verifier("complétude, témoins : table injectée complète acceptée ; étape, paramètre logique ou estimateur sans ligne, porteur en double, motif sans texte rejetés", {
  sans <- function(k) ADM_E[!k %in% TRUE, ]
  inconnu <- ADM; inconnu$motif[6L] <- "motif_inconnu"
  isTRUE(completude(ADM_E)) && !any(vapply(list(
    sans(ADM_E$dimension == "etape" & ADM_E$etape == "comparaison"), sans(ADM_E$parametre == "par_annee"),
    sans(ADM_E$valeur == "kaplan_meier"), rbind(ADM, ADM[1L, ]), inconnu, admettre(ADM, "table_unique")),
    function(a) isTRUE(completude(a)), NA))
})

MSG_ETAPE <- paste("Rôle « montant » : l'étape « %s » n'est pas prise en charge sous ce rôle dans cette version du moteur :",
                   "sa forme pondérée par les montants n'est pas mise en œuvre ; retirer l'étape du plan, ou construire",
                   "sans le rôle « montant ».")
MSG_PROPRES <- list(
  lissage = paste("Rôle « montant » : l'étape « lissage » est refusée : sous wh_poisson, la vraisemblance et le choix du",
                  "paramètre de lissage portent sur des décomptes et dépendraient de l'unité monétaire ;",
                  "wh_quadratique exige l'estimateur binomial, refusé sous ce rôle."),
  table_unique = paste("Rôle « montant » : l'étape « table_unique » est refusée : la forme pondérée par les montants de la",
                       "table unique et de sa structure par sexe, fondée sur des décomptes, n'est pas spécifiée."),
  incertitude = paste("Rôle « montant » : l'étape « incertitude » est refusée : le bootstrap d'une table pondérée par les",
                      "montants n'est pas spécifié."),
  homogeneite = paste("Rôle « montant » : l'étape « homogeneite » est refusée : la loi de ses statistiques est établie sur",
                      "des décomptes ; faire le test par une construction sans le rôle « montant »."),
  importance_exclusions = paste("Rôle « montant » : l'étape « importance_exclusions » est refusée : la mesure en montants",
                                "du poids des exclusions n'est pas spécifiée. Une construction sans le rôle « montant »",
                                "admet l'étape, mais en décomptes et pour les autres exclusions seulement : les motifs du",
                                "montant n'y sont pas évalués, et leurs règles n'y écartent aucune ligne."))
MSG_ESTIMATEURS <- c(
  binomial = paste("Rôle « montant » : l'estimateur « binomial » est refusé : l'intervalle d'un taux binomial pondéré par les",
                   "montants n'est pas spécifié ; retenir « poisson »."),
  kaplan_meier = paste("Rôle « montant » : l'estimateur « kaplan_meier » est refusé : sa variance est établie sur des décomptes",
                       "et ne vaut pas pour une survie pondérée par les montants ; retenir « poisson »."))
for (e in names(MSG_ESTIMATEURS))
  verifier(sprintf("estimateur %s sous le rôle, seul ou avec poisson (texte d'actuary) : refusé sous son motif ; construction et rejeu", e), {
    r <- lapply(list(e, c("poisson", e)), function(q)
      est(refus_double(plan_de(DM, etapes = list(brut = list(estimateurs = q, niveau = 0.95)))), "donnees",
          paste0(e, "_pondere"), MSG_ESTIMATEURS[[e]], de("valeur", "brut", "estimateurs", e)))
    if (isTRUE(r[[1L]])) r[[2L]] else r[[1L]]
  })
verifier("transition du contrat sous le rôle (texte d'actuary, avis (0'), § 1) : ponderation_transition_contrat, avant les étapes ; construction et rejeu",
         est(refus_double(plan_de(DM, transition = list(depart = "en_cours", arrivee = "rachat"))), "donnees",
             "ponderation_transition_contrat",
             paste("Rôle « montant » non pris en charge sous une transition du contrat (en cours -> racheté) : la variance",
                   "d'un taux de rachat pondéré n'est pas spécifiée quand les contrats d'une même tête sont dépendants, et",
                   "le montant y varie en général au cours du contrat."), de("porteur", valeur = "contrat")))
REC_M <- tablexp:::deduire_recette(ROLES_M)
admission <- function(etapes, a = ADM) tryCatch(
  tablexp:::controler_admission_ponderation(REC_M, list(etapes = etapes), P, a), error = function(e) e)
# Étapes qu'un plan valide peut porter sans autre étape refusée avant elle :
# refus obtenu par construire_table() et par rejouer_fiche() ; `lissage` exige
# `brut`, admise sous l'estimateur poisson.
ATTEINTES <- list(
  lissage = list(methode = "wh_poisson", plage_ages = c(50, 60), ordre_difference = 2, critere_lissage = "declare",
                 niveau = 0.95, parametre_lissage = 100),
  homogeneite = list(plage_ages = c(50, 60), tranches_age = 50, replications = 999),
  importance_exclusions = list(niveau = 0.95))
for (e in names(ATTEINTES))
  verifier(sprintf("étape %s sous le rôle, après les étapes admises (texte d'actuary) : refusée sous son motif ; construction et rejeu", e), {
    p <- plan_de(DM)
    if (e == "lissage") p$etapes$brut <- list(estimateurs = "poisson", niveau = 0.95)
    p$etapes[[e]] <- ATTEINTES[[e]]
    if (e == "homogeneite") p$graine <- 1L
    est(refus_double(p), "donnees", ADM$motif[ADM$etape %in% e],
        if (is.null(MSG_PROPRES[[e]])) sprintf(MSG_ETAPE, e) else MSG_PROPRES[[e]], de("etape", e))
  })
# Étapes qui exigent une étape productrice d'une table : après
# `positionnement`, admise sous la méthode smr (#632, critère 7). L'admission est
# contrôlée avant les tables de référence : aucune n'est fournie.
POS_M <- list(methode = "smr", table_reference = "tr", plage_ages = c(40, 90), niveau = 0.95)
FERM_M <- list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = c("H", "F"), cle_segment = character(0),
               age_raccordement = c(86, 88), age_fin_table = c(110, 115), provenance_age_fin_table = c("a", "b"),
               age_min_ajustement = c(80, 82), age_max_ajustement = c(90, 90), ages_sensibilite = c(60, 85),
               taux_techniques = c(0, 0.02), convention_paiement = "a_echoir", variantes_age_fin_table = numeric(0),
               variante_methode = "aucune")
APRES_POSITIONNEMENT <- list(
  table_unique = list(voie = "combinaison_qx", cle_segment = character(0), poids_hommes = 0.6,
                      provenance_poids_hommes = "test", effet_structure = "aucune"),
  incertitude = list(replications = 200, niveau = 0.9))
for (e in names(APRES_POSITIONNEMENT))
  verifier(sprintf("étape %s sous le rôle, après le positionnement par SMR (texte d'actuary) : refusée sous son motif, avec et sans fermeture ; construction et rejeu", e), {
    p <- plan_de(DM)
    p$etapes$positionnement <- POS_M
    # Âges communs aux deux sexes : exigés par la combinaison en q_x.
    q <- p; q$etapes$fermeture <- modifyList(FERM_M, list(age_raccordement = c(86, 86), age_fin_table = c(110, 110)))
    p$etapes[[e]] <- APRES_POSITIONNEMENT[[e]]; q$etapes[[e]] <- APRES_POSITIONNEMENT[[e]]
    if (e == "incertitude") p$graine <- q$graine <- 1L
    r <- lapply(list(p, q), function(k)
      est(refus_double(k), "donnees", ADM$motif[ADM$etape %in% e & ADM$dimension == "etape"],
          if (is.null(MSG_PROPRES[[e]])) sprintf(MSG_ETAPE, e) else MSG_PROPRES[[e]], de("etape", e)))
    if (isTRUE(r[[1L]])) r[[2L]] else r[[1L]]
  })
# Relation lissee de `validation` (#633, critère 9) : valider_plan() exige l'étape
# lissage au plan, refusée avant elle, sous le même motif ; la ligne de la relation
# est éprouvée en appel direct.
verifier("relation lissee de l'étape validation sous le rôle (texte d'actuary) : lissage_pondere, par l'étape lissage qu'elle exige ; construction et rejeu ; en appel direct, par la valeur ; les trois autres relations admises", {
  v <- list(relation_table = "lissee", plage_ages = c(50, 60), tranches_age = 50, niveau = 0.95, replications = 999)
  p <- plan_de(DM); p$graine <- 1L
  p$etapes$brut <- list(estimateurs = "poisson", niveau = 0.95); p$etapes$lissage <- ATTEINTES$lissage; p$etapes$validation <- v
  a <- est(refus_double(p), "donnees", "lissage_pondere", MSG_PROPRES$lissage, de("etape", "lissage"))
  if (!isTRUE(a)) return(a)
  b <- est(admission(list(validation = v)), "donnees", "lissage_pondere", MSG_PROPRES$lissage,
           de("valeur", "validation", "relation_table", "lissee"))
  if (!isTRUE(b)) return(b)
  all(vapply(c("independante", "ajustee_hors_outil", "positionnee"), function(r)
    is.null(admission(list(validation = c(list(table_reference = "tr"), modifyList(v, list(relation_table = r)))))), NA))
})
verifier("ponderation_etape_non_admise (appel direct, constante injectée ; aucune étape sous ce motif depuis #633) : texte réservé à une étape dont la forme pondérée n'est pas mise en œuvre", {
  a <- ADM; k <- a$dimension == "etape" & a$etape %in% "validation"
  a$admis[k] <- "non"; a$motif[k] <- "ponderation_etape_non_admise"
  !any(ADM$motif %in% "ponderation_etape_non_admise") &&
    est(admission(list(validation = list()), a), "donnees", "ponderation_etape_non_admise", sprintf(MSG_ETAPE, "validation"),
        de("etape", "validation"))
})
verifier("kannisto_k2 sous le rôle, comme méthode puis comme variante de la fermeture (texte d'actuary) : kannisto_k2_pondere, même texte, paramètre en cause dans les détails ; construction et rejeu", {
  p <- plan_de(DM); p$etapes$positionnement <- POS_M
  m <- p; m$etapes$fermeture <- modifyList(FERM_M, list(methode = "kannisto_k2"))
  v <- p; v$etapes$fermeture <- c(modifyList(FERM_M, list(variante_methode = "kannisto_k2")),
                                  list(variante_age_raccordement = c(86, 88), variante_age_fin_table = c(110, 115),
                                       variante_age_min_ajustement = c(80, 82), variante_age_max_ajustement = c(90, 90)))
  texte <- paste("Rôle « montant » : la méthode « kannisto_k2 » est refusée, comme méthode et comme variante : elle maximise",
                 "une vraisemblance de Poisson de décomptes, qui ne vaut pas pour des montants.")
  r <- lapply(list(list(m, "methode"), list(v, "variante_methode")), function(k)
    est(refus_double(k[[1L]]), "donnees", "kannisto_k2_pondere", texte, de("valeur", "fermeture", k[[2L]], "kannisto_k2")))
  if (isTRUE(r[[1L]])) r[[2L]] else r[[1L]]
})
for (q in c("brass", "glm_reference"))
  verifier(sprintf("méthode %s du positionnement sous le rôle (texte d'actuary) : positionnement_modele_pondere ; construction et rejeu", q), {
    p <- plan_de(DM); p$etapes$positionnement <- modifyList(POS_M, list(methode = q))
    est(refus_double(p), "donnees", "positionnement_modele_pondere",
        sprintf(paste("Rôle « montant » : la méthode « %s » est refusée : son inférence repose sur la vraisemblance de Poisson",
                      "de décomptes, qui ne vaut pas pour des montants ; retenir « smr »."), q),
        de("valeur", "positionnement", "methode", q))
  })
# Appel direct, chaque étape refusée seule.
for (e in setdiff(tablexp:::ETAPES$etape, c(ADM$etape[ADM$dimension == "etape" & ADM$admis == "oui"], names(ATTEINTES))))
  verifier(sprintf("étape %s seule sous le rôle (texte d'actuary) : refusée sous son motif", e),
           est(admission(stats::setNames(list(list()), e)), "donnees", ADM$motif[ADM$etape %in% e],
               if (is.null(MSG_PROPRES[[e]])) sprintf(MSG_ETAPE, e) else MSG_PROPRES[[e]], de("etape", e)))
verifier("admission des valeurs (valeur écrite à la main) : toute valeur admise par une ligne NA, paramètre double ignoré, premier estimateur refusé dans l'ordre du plan", {
  ex <- list(donnees = list(exclusions = character(0)), exposition = list(convention = "plus_fine", par_annee = TRUE))
  br <- function(e) c(ex, list(brut = list(estimateurs = e, niveau = 0.95)))
  is.null(admission(br("poisson"))) &&
    identical(admission(br(c("poisson", "kaplan_meier", "binomial")))$motif, "kaplan_meier_pondere") &&
    identical(admission(br(c("poisson", "binomial", "kaplan_meier")))$motif, "binomial_pondere")
})
verifier("admission, objet sans exactement une ligne ou motif sans texte : erreur de programmation, jamais une admission ni un refus", {
  prog <- function(x) inherits(x, "error") && !inherits(x, "refus_tablexp") &&
    grepl("erreur de programmation", conditionMessage(x), fixed = TRUE)
  br <- list(brut = list(estimateurs = "poisson", niveau = 0.95))
  inconnu <- ADM; inconnu$motif[6L] <- "motif_inconnu"
  prog(admission(list(etape_nouvelle = list()))) && prog(admission(br, rbind(ADM, ADM[ADM$etape %in% "brut", ]))) &&
    prog(admission(br, ADM[!ADM$parametre %in% "estimateurs", ])) &&
    prog(admission(list(brut = list(estimateurs = "nouveau")))) &&
    prog(admission(list(exposition = list(par_annee = TRUE)), ADM[!ADM$parametre %in% "par_annee", ])) &&
    prog(admission(list(lissage = list()), inconnu)) &&
    prog(tryCatch(tablexp:::controler_admission_ponderation(tablexp:::deduire_recette(ROLES), list(etapes = list()), P), error = function(e) e))
})

# --- règle d'exclusion sur le montant sans le rôle, par construire_table() ----------------------

verifier("exclusions des trois motifs du montant sans le rôle (valeur écrite à la main) : admises par valider_plan(), aucune ligne écartée, trois avertissements exclusion_motif_non_evalue ; colonne à défauts non lue", {
  p <- plan_de(exclusions = MM)
  x <- construire_table(D_DEFAUTS, ROLES, p)
  is.null(rf(valider_plan(p))) && identical(x$etapes$donnees$resultat$nombre_lignes_exclues, 0L) &&
    sum(x$avertissements$code == "exclusion_motif_non_evalue") == 3L
})
verifier("exclusion d'un motif du montant sous les agrégats : exclusion_hors_recette, non exclusion_inconnue ; code voisin inconnu : exclusion_inconnue", {
  ag <- data.frame(a = 60, ev = 1, x = 2)
  p <- plan_de(exclusions = "montant_manquant"); p$segmentation <- character(0)
  p$etapes$exposition$convention <- "dernier_anniversaire"
  identical(rf(construire_table(ag, c(age = "a", evenements = "ev", exposition_centrale = "x"), p))$motif,
            "exclusion_hors_recette") &&
    identical(rf(valider_plan(plan_de(exclusions = "montant_infini")))$motif, "exclusion_inconnue")
})

# --- paliers de montant (point 6) ------------------------------------------------------------

pal <- tablexp:::paliers_montant
j <- function(x) as.numeric(D(x))
paliers <- function(observation, debut, fin, montant)
  data.frame(observation = as.integer(observation), debut = D(debut), fin = D(fin), montant = montant)
verifier("paliers_montant (valeur écrite à la main) : contrats superposés, contigus, ligne de durée nulle à une date intérieure (coupe un palier sans en changer le montant), observation ouverte (fin NA), observation de durée nulle à deux lignes (un palier, somme)", {
  r <- pal(c(1L, 1L, 1L, 1L, 2L, 3L, 3L),
           j(c("2020-01-01", "2020-03-01", "2020-06-01", "2020-04-01", "2021-01-01", "2021-05-05", "2021-05-05")),
           c(j(c("2020-06-01", "2020-05-01", "2020-07-01", "2020-04-01")), Inf, j(c("2021-05-05", "2021-05-05"))),
           c(10, 5, 7, 100, 3, 1, 2))
  identical(r, paliers(c(1, 1, 1, 1, 1, 2, 3),
                       c("2020-01-01", "2020-03-01", "2020-04-01", "2020-05-01", "2020-06-01", "2021-01-01", "2021-05-05"),
                       c("2020-03-01", "2020-04-01", "2020-05-01", "2020-06-01", "2020-07-01", NA, "2021-05-05"),
                       c(10, 15, 15, 10, 7, 3, 3)))
})
verifier("paliers_montant : montants integer convertis en double avant la somme (2e9 + 2e9 = 4e9, au-delà de .Machine$integer.max) ; aucune ligne -> aucun palier, mêmes colonnes", {
  r <- pal(c(1L, 1L), c(0, 0), c(10, 10), c(2000000000L, 2000000000L))
  v <- pal(integer(0), numeric(0), numeric(0), numeric(0))
  identical(r$montant, 4e9) && identical(v, r[0L, ]) && nrow(v) == 0L
})
verifier("paliers_montant : somme directe, non une différence de sommes cumulées : contrat de 1e16 clos avant celui de 1, dernier palier à 1 (une différence rendrait 0)",
         identical(pal(c(1L, 1L), c(0, 0), c(5, 9), c(1e16, 1))$montant, c(1e16 + 1, 1)))
verifier("paliers_montant, découpage par blocs (identité au bit, montants non entiers ; graine 22510103) : même résultat en un bloc, par blocs de 1, 7 ou 100 couples ; une observation de 60 contrats parmi 40", {
  tablexp:::sous_graine(22510103L, {
    g <- c(rep(1L, 60L), 1L + seq_len(40L)); d0 <- c(sample.int(50L, 60L, TRUE), sample.int(50L, 40L, TRUE))
    f0 <- c(50 + sample.int(50L, 60L, TRUE), d0[61:100] + sample.int(9L, 40L, TRUE)); m0 <- rlnorm(100L, 0, 3)
  })
  un <- pal(g, d0, f0, m0)
  all(vapply(c(1, 7, 100), function(b) identical(pal(g, d0, f0, m0, bloc = b), un), NA)) && any(un$montant != trunc(un$montant))
})
verifier("paliers_montant : lignes qui ne recouvrent pas leur observation : erreur de programmation", {
  e <- tryCatch(pal(c(1L, 1L), c(0, 10), c(5, 20), c(1, 1)), error = function(e) e)
  inherits(e, "error") && grepl("erreur de programmation", conditionMessage(e), fixed = TRUE)
})

# Jeu de l'avis d'actuary (docs/recherche/2026-12-23-ponderation-montants-complements.md, § 6).
JEU <- data.frame(
  contrat = c("K1", "K2", "K3", "K4", "K5", "K6", "K7", "K8"),
  tete = c("T1", "T1", "T2", "T2", "T3", "T4", "T5", "T6"), naissance = D(rep("1970-01-01", 8)),
  entree = D(c("2021-01-01", "2021-07-01", "2021-01-01", "2021-10-01", "2021-01-01", "2021-04-01", "2022-01-01",
               "2021-01-01")),
  sortie = D(c("2022-07-01", "2022-07-01", "2021-10-01", NA, NA, "2021-09-01", "2022-10-01", "2022-04-01")),
  cause = c("deces", "deces", "rachat", "en_cours", "en_cours", "deces", "deces", "rachat"),
  montant = c(100, 50, 200, 80, 10, 40, 1000, 240), stringsAsFactors = FALSE)
K9 <- data.frame(contrat = "K9", tete = "T1", naissance = D("1970-01-01"), entree = D("2022-07-01"),
                 sortie = D("2022-07-01"), cause = "deces", montant = 70)
RJ <- c(id_contrat = "contrat", id_tete = "tete", date_naissance = "naissance", date_entree = "entree",
        date_sortie = "sortie", cause_sortie = "cause", montant = "montant")
sans_montant <- function(r) r[names(r) != "montant"]
# Construction réduite à l'étape donnees, plus les étapes `etapes`.
construction <- function(d, roles = RJ, periode = c("2021-01-01", "2022-12-31"), exclusions = character(0), etapes = NULL) {
  p <- plan_de(if ("montant" %in% names(roles)) DM, exclusions)
  p$periode <- list(debut = D(periode[1L]), fin = D(periode[2L])); p$segmentation <- character(0)
  if (!is.null(etapes)) p$etapes <- c(p$etapes["donnees"], etapes) else p$etapes <- p$etapes["donnees"]
  construire_table(d, roles, p)
}
res <- function(x) x$etapes$donnees$resultat
# Montant au décès de chaque observation close par un décès (point 6.5) :
# dernier palier, lu avant tout bornage à la période.
au_deces <- function(r) {
  dernier <- r$paliers[!duplicated(r$paliers$observation, fromLast = TRUE), ]
  k <- r$observations$cause == "deces"
  stats::setNames(dernier$montant[k], as.character(r$observations$unite[k]))
}
XJ <- construction(JEU)
verifier("jeu du § 6 (valeur écrite à la main) : paliers de chaque tête ; montant au décès 150 (T1), 40 (T4), 1 000 (T5) ; somme des jours pondérés sur la période 205 030 + 354 600", {
  r <- res(XJ); p <- r$paliers
  jours <- pmin(ifelse(is.na(p$fin), Inf, as.numeric(p$fin)), j("2023-01-01")) - as.numeric(p$debut)
  identical(as.character(r$observations$unite), paste0("T", 1:6)) &&
    identical(p, paliers(c(1, 1, 2, 2, 3, 4, 5, 6),
                         c("2021-01-01", "2021-07-01", "2021-01-01", "2021-10-01", "2021-01-01", "2021-04-01", "2022-01-01",
                           "2021-01-01"),
                         c("2021-07-01", "2022-07-01", "2021-10-01", NA, NA, "2021-09-01", "2022-10-01", "2022-04-01"),
                         c(100, 150, 200, 80, 10, 40, 1000, 240))) &&
    identical(au_deces(r), c(T1 = 150, T4 = 40, T5 = 1000)) && sum(p$montant * jours) == 205030 + 354600
})
verifier("jeu du § 6, variante K9 (contrat entré et sorti le jour du décès) : paliers identical()",
         identical(res(construction(rbind(JEU, K9)))$paliers, res(XJ)$paliers))
verifier("jeu du § 6, montants 1 et montants x 2^10 (identités exactes) : montant du palier = nombre de contrats en vigueur ; paliers multipliés par 2^10", {
  un <- JEU; un$montant <- 1L; gros <- JEU; gros$montant <- JEU$montant * 1024
  a <- res(construction(un))$paliers; b <- res(construction(gros))$paliers
  identical(a$montant, c(1, 2, 1, 1, 1, 1, 1, 1)) && identical(b$montant, res(XJ)$paliers$montant * 1024) &&
    identical(b[1:3], res(XJ)$paliers[1:3])
})

# Cas du tableau du § 2 de l'avis, plus deux dates de décès remarquables.
cas_tete <- function(entree, sortie, montant, cause = "deces", naissance = "1970-01-01") {
  n <- length(entree)
  data.frame(contrat = paste0("C", seq_len(n)), tete = "T", naissance = D(naissance), entree = D(entree),
             sortie = D(sortie), cause = rep_len(cause, n), montant = montant, stringsAsFactors = FALSE)
}
for (k in list(
  list("contrat remplacé le jour du décès, montants 1", 1,
       cas_tete(c("2021-02-01", "2022-07-01"), c("2022-07-01", "2022-07-01"), c(1, 1), c("rachat", "deces"))),
  list("contrat de 70 souscrit le jour du décès d'une tête de 150", 150,
       cas_tete(c("2021-01-01", "2021-07-01", "2022-07-01"), rep("2022-07-01", 3L), c(100, 50, 70))),
  list("seul contrat, entrée = décès, montant 1", 1, cas_tete("2022-07-01", "2022-07-01", 1)),
  list("second contrat (5) clos le jour du décès, premier de 1", 6,
       cas_tete(c("2021-01-01", "2021-01-01"), rep("2022-07-01", 2L), c(1, 5), c("deces", "rachat"))),
  list("second contrat (5) clos la veille", 1,
       cas_tete(c("2021-01-01", "2021-01-01"), c("2022-07-01", "2022-06-30"), c(1, 5), c("deces", "rachat"))),
  list("décès le jour de l'anniversaire", 30, cas_tete("2021-01-01", "2022-07-01", 30, naissance = "1970-07-01")),
  list("décès le premier jour de la période, contrats antérieurs", 12,
       cas_tete(c("2019-01-01", "2020-01-01"), rep("2021-01-01", 2L), c(5, 7))),
  list("entrée et décès le premier jour de la période, deux contrats", 12,
       cas_tete(rep("2021-01-01", 2L), rep("2021-01-01", 2L), c(5, 7)))))
  verifier(sprintf("montant au décès, %s (valeur écrite à la main) : %g, une observation close par le décès", k[[1]], k[[2]]),
           identical(au_deces(res(construction(k[[3]]))), c(T = k[[2]])))

# Oracle de la règle W_h (avis, § 2) sur un tirage : contrats en vigueur juste
# avant le décès, { entrée < s <= sortie }, sinon contrats entrés ce jour.
# Graines de la plage 22510000 à 22519999 réservée à B72.
GRAINES_PALIERS <- c(tirage_1 = 22510101L, tirage_2 = 22510102L)
tirage <- function(graine, n = 1500L) tablexp:::sous_graine(graine, {
  k <- sample.int(5L, n, replace = TRUE); t <- rep(seq_len(n), k); m <- length(t)
  origine <- j("2020-06-01")
  entree <- origine + sample.int(900L, m, replace = TRUE)
  sortie <- entree + sample(c(0L, 0:400), m, replace = TRUE)
  cause <- sample(c("rachat", "en_cours", "autre"), m, replace = TRUE)
  # Décès d'une tête sur deux, au plus tôt à sa dernière entrée ou avant
  # (tête alors écartée par règle) ; contrats arrêtés au décès, sauf un sur vingt.
  mort <- rep(runif(n) < 0.6, k)
  s <- (stats::ave(entree, t, FUN = max) + rep(sample(c(rep(0L, 25L), 0:60, -3L), n, replace = TRUE), k))
  coupe <- mort & runif(m) > 0.05 & (sortie >= s | cause == "en_cours") & entree <= s
  sortie[coupe] <- s[coupe]; cause[coupe] <- sample(c("deces", "deces", "rachat"), sum(coupe), replace = TRUE)
  sortie[cause == "en_cours"] <- NA
  data.frame(contrat = seq_len(m), tete = t, naissance = D("1970-01-01"), entree = structure(entree, class = "Date"),
             sortie = structure(sortie, class = "Date"), cause = cause,
             montant = as.double(sample.int(1000L, m, replace = TRUE)), stringsAsFactors = FALSE)
})
for (g in names(GRAINES_PALIERS)) {
  d <- tirage(GRAINES_PALIERS[[g]])
  x <- construction(d, exclusions = "tete_observee_apres_deces")
  r <- res(x); l <- r$lignes_conservees
  e <- as.numeric(l$entree); f <- ifelse(l$cause == "en_cours", Inf, as.numeric(l$sortie))
  morts <- unique(l$tete[l$cause == "deces" & f < j("2023-01-01")])
  repli <- 0L
  W <- vapply(morts, function(h) {
    i <- l$tete == h; s <- min(f[i & l$cause == "deces"])
    a <- i & e < s & s <= f
    if (!any(a)) { repli <<- repli + 1L; a <- i & e == s }
    sum(l$montant[a])
  }, 0)
  verifier(sprintf("montant au décès, oracle de la règle directe, %s (constat sur un tirage) : %d décès, %d par repli (aucun contrat juste avant), %d ligne(s) écartée(s) ; mêmes têtes, mêmes montants au bit", g, length(morts), repli, r$nombre_lignes_exclues), {
    a <- au_deces(r)
    length(morts) > 300L && repli > 20L && r$nombre_lignes_exclues > 0L && !anyDuplicated(names(a)) &&
      identical(a[as.character(morts)], stats::setNames(W, morts))
  })
  verifier(sprintf("paliers, oracle jour par jour, %s : montant de chaque palier = somme des montants des contrats en vigueur son premier jour ; paliers contigus, du début à la fin de chaque observation ; aucun palier de durée nulle dans une observation de durée positive", g), {
    p <- r$paliers; o <- r$observations
    pd <- as.numeric(p$debut); pf <- ifelse(is.na(p$fin), Inf, as.numeric(p$fin))
    od <- as.numeric(o$debut); of <- ifelse(is.na(o$fin), Inf, as.numeric(o$fin))
    nulle <- (of == od)[p$observation]
    par_tete <- split(seq_len(nrow(l)), l$tete)
    direct <- vapply(seq_len(nrow(p)), function(q) {
      i <- par_tete[[as.character(o$unite[p$observation[q]])]]
      sum(l$montant[i][if (nulle[q]) e[i] == pd[q] & f[i] == pd[q] else e[i] <= pd[q] & f[i] > pd[q]])
    }, 0)
    premier <- !duplicated(p$observation); dernier <- !duplicated(p$observation, fromLast = TRUE)
    identical(direct, p$montant) && identical(p$observation[premier], seq_len(nrow(o))) &&
      identical(pd[premier], od) && identical(pf[dernier], of) &&
      identical(pd[!premier], pf[which(!premier) - 1L]) && all((pf > pd) != nulle)
  })
}
verifier("paliers et exposition (identité exacte), tirage_2 : à lignes égales, somme des jours des paliers bornés à la période = exposition_jours de la construction sans le rôle ; champs existants de l'étape donnees identical() avec et sans le rôle, noms de resultat inchangés sans lui", {
  y <- construction(d, sans_montant(RJ), exclusions = "tete_observee_apres_deces",
                    etapes = list(exposition = list(convention = "plus_fine", par_annee = FALSE)))
  p <- r$paliers
  jours <- pmin(ifelse(is.na(p$fin), Inf, as.numeric(p$fin)), j("2023-01-01")) - pmax(as.numeric(p$debut), j("2021-01-01"))
  identical(names(res(y)), setdiff(names(r), "paliers")) && identical(names(r)[length(r)], "paliers") &&
    identical(r[names(res(y))], res(y)) && identical(x$etapes$donnees$diagnostics, y$etapes$donnees$diagnostics) &&
    sum(pmax(jours, 0)) == sum(y$etapes$exposition$resultat$exposition$exposition_jours)
})

# --- sans identifiant de tête (point 6.6) ---------------------------------------------------------

verifier("sans id_tete (texte d'actuary) : un palier par contrat, à son montant ; avertissements unite_contrat puis ponderation_unite_contrat ; aucun avec id_tete", {
  x <- construction(JEU, RJ[names(RJ) != "id_tete"]); r <- res(x)
  a <- x$avertissements[x$avertissements$code == "ponderation_unite_contrat", ]
  identical(r$paliers, data.frame(observation = 1:8, debut = JEU$entree, fin = JEU$sortie, montant = JEU$montant)) &&
    identical(x$avertissements$code[1:2], c("unite_contrat", "ponderation_unite_contrat")) &&
    identical(a$message, paste("Rôle « montant » sans identifiant de tête : les carrés des montants sont sommés par contrat.",
                               "Si une tête a plusieurs contrats, la variance des événements pondérés est sous-estimée. Les",
                               "intervalles sont alors trop étroits dans le régime asymptotique (aucun montant ne domine), même",
                               "sur une grande base ; hors de ce régime, la largeur de l'intervalle de Fay-Feuer peut masquer ce",
                               "défaut sans le corriger. Le plus grand montant d'une cellule est celui d'un contrat, non d'une",
                               "tête.")) && identical(a$nombre, 8L) &&
    !("ponderation_unite_contrat" %in% XJ$avertissements$code) &&
    !("ponderation_unite_contrat" %in% construction(JEU, sans_montant(RJ[names(RJ) != "id_tete"]))$avertissements$code)
})

# --- avertissement exclusion_montant (point 4.5) ----------------------------------------------------

verifier("exclusion_montant (texte d'actuary, valeur écrite à la main) : lignes distinctes (-Inf, deux motifs, comptée une fois), dont terminées par un décès, face aux mêmes nombres sur toutes les lignes ; ligne seule écartée, l'autre contrat de T1 reste", {
  d <- JEU; d$montant[c(1L, 4L, 6L)] <- c(-Inf, NA, 0); d$cause[2L] <- "deces"
  x <- construction(d, exclusions = MM)
  a <- x$avertissements[x$avertissements$code == "exclusion_montant", ]
  identical(a$message, paste("Exclusion sur le montant : 3 ligne(s) sur 8, dont 2 terminée(s) par un décès sur 4. Si les",
                             "montants invalides sont plus fréquents parmi les contrats dont l'assuré est décédé, les taux",
                             "pondérés et non pondérés sont sous-estimés ; l'étape importance_exclusions, refusée sous le",
                             "rôle montant, ne le mesure pas.")) && identical(a$nombre, 3L) &&
    identical(res(x)$numeros_conserves, c(2L, 3L, 5L, 7L, 8L)) &&
    identical(sum(x$avertissements$code == "exclusion"), 3L) && identical(au_deces(res(x)), c(T1 = 50, T5 = 1000))
})
verifier("exclusion_montant, cause de sortie manquante exclue par sa règle (valeur écrite à la main) : une cause NA n'est pas un décès, les quatre nombres restent définis", {
  d <- JEU; d$montant[6:7] <- 0; d$cause[c(3L, 7L)] <- NA
  a <- construction(d, exclusions = c("cause_manquante", MM))$avertissements
  startsWith(a$message[a$code == "exclusion_montant"],
             "Exclusion sur le montant : 2 ligne(s) sur 8, dont 1 terminée(s) par un décès sur 3. Si les")
})
verifier("exclusion_montant absent sans ligne exclue sur le montant : règles du montant sans effet, exclusion d'un autre motif", {
  d <- JEU; d$naissance[3L] <- NA
  !("exclusion_montant" %in% construction(JEU, exclusions = MM)$avertissements$code) &&
    !("exclusion_montant" %in% construction(d, exclusions = c("naissance_manquante", MM))$avertissements$code)
})

# --- rejeu et rapport figé (points 10.2 et 10.3) --------------------------------------------------------

verifier("rejeu d'une construction pondérée depuis le texte de sa fiche : objet identical() hors execution ; fiche/plan/definition_montant et fiche/roles portent la pondération", {
  f <- lire_fiche(ecrire_fiche(XJ$fiche)); r <- rejouer_fiche(JEU, f)
  objet <- Filter(function(o) inherits(o, "construction") || (is.list(o) && "etapes" %in% names(o)), c(list(r), r))[[1L]]
  sans <- function(o) { o$execution <- NULL; o }
  identical(sans(objet), sans(XJ)) && identical(f$plan$definition_montant, DM) && identical(f$roles[["montant"]], "montant") &&
    identical(f$version_fiche, 8L)
})
html <- function(x) { s <- rawToChar(ecrire_rapport(x)); Encoding(s) <- "UTF-8"; s }
dedans <- function(texte, h) grepl(texte, h, fixed = TRUE)
HJ <- html(XJ)
verifier("rapport figé (textes d'actuary) : définition déclarée et lecture des paliers, section etape_donnees ; paliers en structure seule (chemin et dimension, aucune valeur)", {
  dedans(paste0("<p>Construction pondérée par les montants (E2.8). Définition du montant déclarée au plan ",
                "(fiche/plan/definition_montant) : nature &quot;capital décès&quot;, date de mesure « constant », montant ",
                "brut de réassurance. Le moteur ne peut pas vérifier cette définition ; les résultats pondérés ne valent que ",
                "pour elle. Les décomptes de cette étape (lignes, exclusions, relevés) ne sont pas pondérés.</p>"), HJ) &&
    dedans(paste0("<p>etapes/donnees/resultat/paliers : montant en vigueur de chaque observation, palier par palier. Un palier ",
                  "va d'une date d'entrée ou de fin de contrat à la suivante ; son montant est la somme des montants des ",
                  "contrats de l'observation alors en vigueur. Deux paliers voisins peuvent avoir le même montant : leur ",
                  "nombre n'est pas un nombre de changements de montant.</p>"), HJ) &&
    dedans("<tr><td>etapes/donnees/resultat/paliers</td><td>data.frame</td><td>8</td>", HJ) &&
    !dedans("etapes/donnees/resultat/paliers/", HJ) && !dedans("<caption><code>etapes/donnees/resultat/paliers", HJ) &&
    "etapes/donnees/resultat/paliers" %in% tablexp:::CHEMINS_STRUCTURE_SEULE
})
verifier("rapport figé : aucune mention de la pondération sans le rôle ; nature à balises et saut de ligne échappée", {
  y <- html(construction(JEU, sans_montant(RJ)))
  p <- plan_de(avec_dm(nature = "a <b>\n & c")); p$etapes <- p$etapes["donnees"]
  z <- html(construire_table(D_OK, ROLES_M, p))
  !dedans("pondérée par les montants", y) && !dedans("palier", y) && dedans("nature &quot;a &lt;b&gt;\\n &amp; c&quot;, date de mesure", z)
})

# --- étape exposition : colonnes pondérées (point 7) ------------------------------------------------------

EXPO <- list(exposition = list(convention = "plus_fine", par_annee = FALSE))
COLS <- c("exposition_jours_ponderee", "exposition_centrale_ponderee", "evenements_ponderes", "somme_carres_montants",
          "montant_maximal")
expo <- function(d, roles = RJ, ..., etapes = EXPO) construction(d, roles, ..., etapes = etapes)$etapes$exposition
te <- function(...) expo(...)$resultat$exposition
XE <- expo(JEU); TE <- XE$resultat$exposition
verifier("jeu du § 6 (valeur écrite à la main) : cellules 51 et 52 ; D 1 et 2 ; jours pondérés 205 030 et 354 600 ; E^w = jours / 365 ; D^w 40 et 1 150 ; somme des carrés par tête 1 600 et 1 022 500 ; plus grand montant instantané 240 et 1 000 ; cinq colonnes double en fin de table", {
  identical(names(TE)[length(TE) - 4:0], COLS) && all(vapply(TE[COLS], is.double, NA)) &&
    identical(TE$age, 51:52) && identical(TE$evenements, 1:2) && identical(TE$exposition_jours, c(1613, 1274)) &&
    identical(TE$exposition_jours_ponderee, c(205030, 354600)) &&
    all(abs(TE$exposition_centrale_ponderee * 365 / c(205030, 354600) - 1) < 1e-12) &&
    identical(TE$evenements_ponderes, c(40, 1150)) && identical(TE$somme_carres_montants, c(1600, 1022500)) &&
    identical(TE$montant_maximal, c(240, 1000))
})
verifier("jeu du § 6, montants 1 (integer ; valeur écrite à la main) : 1 797 et 1 455 jours, D^w 1 et 3, somme des carrés 1 et 5, plus grand montant 2 ; variante K9 : table identical()", {
  un <- JEU; un$montant <- 1L; t <- te(un)
  identical(t$exposition_jours_ponderee, c(1797, 1455)) && identical(t$evenements_ponderes, c(1, 3)) &&
    identical(t$somme_carres_montants, c(1, 5)) && identical(t$montant_maximal, c(2, 2)) &&
    identical(te(rbind(JEU, K9)), TE)
})
verifier("jeu du § 6, montants x 2^10 (identité au bit) : jours, E^w, D^w et plus grand montant x 2^10, somme des carrés x 2^20 ; autres colonnes identical()", {
  gros <- JEU; gros$montant <- JEU$montant * 1024; t <- te(gros)
  k <- setdiff(COLS, "somme_carres_montants")
  identical(as.list(t[k]), lapply(TE[k], `*`, 1024)) && identical(t$somme_carres_montants, TE$somme_carres_montants * 2^20) &&
    identical(t[setdiff(names(t), COLS)], TE[setdiff(names(TE), COLS)])
})
verifier("jeu du § 6 sans id_tete (valeur écrite à la main) : carrés sommés par contrat, 1 600 et 1 012 500 ; jours pondérés et D^w inchangés ; plus grand montant d'un contrat", {
  t <- te(JEU, RJ[names(RJ) != "id_tete"])
  identical(t$somme_carres_montants, c(1600, 1012500)) && identical(t$exposition_jours_ponderee, c(205030, 354600)) &&
    identical(t$evenements_ponderes, c(40, 1150)) && identical(t$montant_maximal, c(240, 1000))
})
verifier("un contrat par tête à la fois, contrats successifs compris, montant 1 : jours pondérés, D^w, somme des carrés et plus grand montant égaux à exposition_jours, D, D et 1 ; E^w à 1e-12 en relatif", {
  d <- cas_tete(c("2019-05-05", "2021-03-10", "2021-11-20"), c("2021-03-10", "2021-11-20", "2022-08-01"), 1,
                c("rachat", "rachat", "deces"), naissance = "1970-06-15")
  d2 <- cas_tete("2020-01-01", "2022-10-10", 1, "rachat", naissance = "1970-02-03"); d2$tete <- "U"; d2$contrat <- "Z"
  t <- te(rbind(d, d2)); k <- t$exposition_jours > 0
  all(k) && identical(t$exposition_jours_ponderee, t$exposition_jours) &&
    identical(t$evenements_ponderes, as.double(t$evenements)) && identical(t$somme_carres_montants, as.double(t$evenements)) &&
    all(t$montant_maximal == 1) && all(abs(t$exposition_centrale_ponderee / t$exposition_centrale - 1) < 1e-12) &&
    sum(t$evenements) == 1L
})
verifier("décès le jour de l'anniversaire (valeur écrite à la main) : cellule 52 sans exposition, D = 1, D^w = 30, somme des carrés 900, plus grand montant 30 (au moins celui de la tête décédée)", {
  t <- te(cas_tete("2021-01-01", "2022-07-01", 30, naissance = "1970-07-01")); k <- t[t$age == 52L, ]
  identical(k$exposition_jours, 0) && identical(k$evenements, 1L) &&
    identical(unname(unlist(k[COLS])), c(0, 0, 30, 900, 30))
})
verifier("décès le premier jour de la période (valeur écrite à la main) : D = 1 et D^w = montant de la tête (12), contrats antérieurs ou entrés ce jour", {
  a <- te(cas_tete(c("2019-01-01", "2020-01-01"), rep("2021-01-01", 2L), c(5, 7)))
  b <- te(cas_tete(rep("2021-01-01", 2L), rep("2021-01-01", 2L), c(5, 7)))
  v <- c(1, 0, 0, 12, 144, 12)
  identical(unname(unlist(a[c("evenements", COLS)])), v) && identical(unname(unlist(b[c("evenements", COLS)])), v)
})

# Oracle jour par jour, écrit sans le moteur : montant de chaque tête chaque
# jour de la période (lignes d'entrée <= jour < sortie), rangé dans la cellule
# de son âge ce jour [, de l'année] ; montant au décès par la règle directe.
oracle <- function(l, par_annee) {
  B <- j("2023-01-01"); D0 <- j("2021-01-01")
  e <- as.numeric(l$entree); f <- ifelse(l$cause == "en_cours", Inf, as.numeric(l$sortie))
  a <- pmax(e, D0); n <- pmax(pmin(f, B) - a, 0)
  i <- rep.int(seq_len(nrow(l)), n); jour <- a[i] + sequence(n) - 1
  cle <- paste(l$tete[i], jour); u <- !duplicated(cle)
  W <- rowsum(l$montant[i], cle, reorder = FALSE)[, 1L]
  h <- match(unique(l$tete), l$tete)
  mort <- vapply(unique(l$tete), function(t) {
    q <- l$tete == t & l$cause == "deces" & f >= D0 & f < B
    if (!any(q)) return(c(NA, NA))
    s <- min(f[q]); v <- l$tete == t & e < s & s <= f
    if (!any(v)) v <- l$tete == t & e == s
    c(s, sum(l$montant[v]))
  }, c(0, 0))
  # Âge au jour t et longueur en jours de la cellule d'âge.
  cel <- function(k, t) {
    n <- as.POSIXlt(l$naissance[k]); q <- as.POSIXlt(structure(t, class = "Date"))
    x <- q$year - n$year - (q$mon * 100 + q$mday < n$mon * 100 + n$mday)
    anniv <- function(x) j(sprintf("%04d-%02d-%02d", n$year + 1900L + x, n$mon + 1L, n$mday))
    data.frame(segment = l$segment[k], age = x, annee = if (par_annee) q$year + 1900 else 0, L = anniv(x + 1) - anniv(x))
  }
  je <- cel(i[u], jour[u]); jm <- which(!is.na(mort[1L, ])); me <- cel(h[jm], mort[1L, jm]); w <- mort[2L, jm]
  k <- function(d) paste(d$segment, d$age, d$annee)
  list(cle = unique(c(k(je), k(me))), somme = function(cles) {
    s <- function(x, g) { r <- tapply(x, factor(g, levels = cles), sum); r[is.na(r)] <- 0; as.double(r) }
    m <- tapply(c(W, w), factor(c(k(je), k(me)), levels = cles), max); m[is.na(m)] <- 0
    data.frame(exposition_jours_ponderee = s(W, k(je)), exposition_centrale_ponderee = s(W / je$L, k(je)),
               evenements_ponderes = s(w, k(me)), somme_carres_montants = s(w^2, k(me)), montant_maximal = as.double(m),
               evenements = s(rep(1, length(w)), k(me)))
  })
}
D_OR <- tirage(22510104L, 700L)
D_OR$naissance <- structure(j("1955-01-01") + (D_OR$tete * 97) %% 5000, class = "Date")
D_OR$naissance[format(D_OR$naissance, "%m-%d") == "02-29"] <- D("1960-03-01")
D_OR$segment <- c("a", "b", "c")[1L + D_OR$tete %% 3L]
RS <- c(RJ, segment = "segment")
cons_seg <- function(roles, par_annee, convention = "plus_fine") {
  p <- plan_de(if ("montant" %in% names(roles)) DM, "tete_observee_apres_deces"); p$segmentation <- "segment"
  p$periode <- list(debut = D("2021-01-01"), fin = D("2022-12-31"))
  p$etapes$exposition <- list(convention = convention, par_annee = par_annee)
  construire_table(D_OR, roles, p)
}
for (pa in c(FALSE, TRUE)) {
  x <- cons_seg(RS, pa); t <- x$etapes$exposition$resultat$exposition
  o <- oracle(res(x)$lignes_conservees, pa)
  cles <- paste(t$segment, t$age, if (pa) t$annee else 0)
  s <- o$somme(cles)
  verifier(sprintf("colonnes pondérées, oracle jour par jour, par_annee = %s (constat sur un tirage, graine 22510104, trois segments) : %d cellules, %d événements ; jours, D^w, somme des carrés et plus grand montant égaux au bit, E^w à 1e-12 en relatif", pa, nrow(t), sum(t$evenements)), {
    exact <- setdiff(COLS, "exposition_centrale_ponderee"); a <- s$exposition_centrale_ponderee; b <- t$exposition_centrale_ponderee
    all(o$cle %in% cles) && sum(t$evenements) > 100L && identical(as.double(t$evenements), s$evenements) &&
      identical(unclass(as.list(t[exact])), as.list(s[exact])) && all(abs(b - a) <= 1e-12 * a)
  })
  verifier(sprintf("colonnes pondérées, invariants, par_annee = %s : à lignes égales, table sans les cinq colonnes identical() à celle de la construction sans le rôle ; plus grand montant nul si et seulement si ni jour ni événement ; avec événement, 1 <= (D^w)^2 / V <= D, w^2 / V >= 1 / D, produit >= 1 (1e-12)", pa), {
    y <- cons_seg(RS[names(RS) != "montant"], pa)$etapes$exposition
    q <- t[t$evenements > 0L, ]; V <- q$somme_carres_montants; n <- q$evenements_ponderes^2 / V; r <- q$montant_maximal^2 / V
    tol <- 1 - 1e-12
    identical(t[setdiff(names(t), COLS)], y$resultat$exposition) && identical(names(t)[seq_len(length(t) - 5L)], names(y$resultat$exposition)) &&
      identical(t$montant_maximal == 0, t$exposition_jours == 0 & t$evenements == 0L) &&
      all(n >= tol & n <= q$evenements / tol & r >= tol / q$evenements & r * n >= tol)
  })
}
verifier("convention forcée age_atteint_annee (identités exactes) : colonnes existantes identical() à celles de la construction sans le rôle ; totaux des jours et des événements pondérés égaux à ceux de la convention native", {
  a <- cons_seg(RS, FALSE, "age_atteint_annee")$etapes$exposition$resultat$exposition
  b <- cons_seg(RS[names(RS) != "montant"], FALSE, "age_atteint_annee")$etapes$exposition$resultat$exposition
  n <- cons_seg(RS, FALSE)$etapes$exposition$resultat$exposition
  identical(a[names(b)], b) && all(vapply(COLS[c(1L, 3L, 4L)], function(k) sum(a[[k]]) == sum(n[[k]]), NA))
})

# --- refus ponderation_hors_plage (point 7.2) ------------------------------------------------------------

msg_plage <- function(colonne) sprintf(paste("Total de « %s » hors de la plage de calcul du moteur ; vérifier la colonne du",
                                             "rôle « montant » et son unité ; la construction est refusée."), colonne)
un_jour <- function(montant) cas_tete("2022-07-01", "2022-07-01", montant)
temoin <- function(montant) { d <- cas_tete("2021-01-01", "2022-12-31", montant, "rachat"); d$tete <- "U"; d$contrat <- "Z"; d }
for (k in list(
  list("total des jours pondérés au-delà de la limite", "exposition_jours_ponderee", temoin(1e306)),
  list("total de D^w au-delà de la limite (décès sans exposition)", "evenements_ponderes", un_jour(1e308)),
  list("total des carrés infini", "somme_carres_montants", un_jour(1e200)),
  list("cellule à événement, somme des carrés sous .Machine$double.xmin", "somme_carres_montants",
       rbind(un_jour(1e-160), temoin(1))),
  list("carré de D^w + plus grand montant non fini, somme des carrés finie", "evenements_ponderes",
       rbind(un_jour(1e10), temoin(1e155)))))
  verifier(sprintf("ponderation_hors_plage (texte d'actuary), %s : colonne %s citée, module exposition", k[[1]], k[[2]]), {
    r <- rf(te(k[[3]]))
    if (is.null(r)) "aucun refus" else identical(c(r$module, r$motif), c("exposition", "ponderation_hors_plage")) &&
      identical(conditionMessage(r), msg_plage(k[[2]])) && identical(names(r$details), c("colonne", "valeur")) &&
      identical(r$details$colonne, k[[2]])
  })
verifier("ponderation_hors_plage de l'étape exposition, par construction et par rejeu (texte d'actuary) : même refus", {
  d <- D_OK; d$mon <- 1e306
  est(refus_double(plan_de(DM), d = d, empreinte = TRUE), "exposition", "ponderation_hors_plage",
      msg_plage("exposition_jours_ponderee"),
      list(colonne = "exposition_jours_ponderee", valeur = sum(3 * 1e306 * (j("2025-01-01") - j("2016-01-01")))))
})
verifier("ponderation_hors_plage, E^w seule en cause (appel direct : par une construction, les jours pondérés dépassent avant) ; NaN refusé ; limite exacte admise ; valeurs juste dans la plage admises par construction", {
  cp <- function(colonnes) tablexp:::controler_plage_ponderation(colonnes, 0); L <- tablexp:::LIMITE_SOMMES_DOUBLE
  col <- function(...) modifyList(as.list(stats::setNames(rep(0, 5L), COLS)), list(...))
  identical(rf(cp(col(exposition_centrale_ponderee = 2 * L)))$details, list(colonne = "exposition_centrale_ponderee", valeur = 2 * L)) &&
    identical(rf(cp(col(exposition_jours_ponderee = NaN)))$details$colonne, "exposition_jours_ponderee") &&
    is.null(rf(cp(col(exposition_jours_ponderee = L)))) && is.null(rf(te(rbind(un_jour(1e-150), temoin(1)))))
})

# Cellule exposée d'exposition pondérée nulle ou infime (avis d'actuary, #627).
for (k in list(list("5e-324 (E^w nulle)", 5e-324, 0), list("1e-306 (E^w sous-normale, non nulle)", 1e-306, 1e-306 * (1 / 365))))
  verifier(sprintf("ponderation_hors_plage (texte d'actuary), un contrat exposé un jour, montant %s : colonne exposition_centrale_ponderee, valeur %g", k[[1]], k[[3]]), {
    est(rf(te(cas_tete("2022-07-01", "2022-07-02", k[[2]], "rachat"))), "exposition", "ponderation_hors_plage",
        msg_plage("exposition_centrale_ponderee"), list(colonne = "exposition_centrale_ponderee", valeur = k[[3]]))
  })
verifier("ponderation_hors_plage, cellules exposées (appel direct, valeur écrite à la main) : D^w = w_M = 1e150 et E^w = 1e-200 refusés ; valeur citée, plus petite E^w des seules cellules en cause ; .Machine$double.xmin admise, en deçà refusée ; sans exposition, E^w nulle admise avec ou sans événement", {
  cp <- function(E, jours, Dw = 0, V = 0, wM = 0) rf(tablexp:::controler_plage_ponderation(
    list(exposition_jours_ponderee = 0, exposition_centrale_ponderee = E, evenements_ponderes = Dw,
         somme_carres_montants = V, montant_maximal = wM), jours))
  refuse <- function(r, valeur) est(r, "exposition", "ponderation_hors_plage", msg_plage("exposition_centrale_ponderee"),
                                    list(colonne = "exposition_centrale_ponderee", valeur = valeur))
  x <- .Machine$double.xmin
  isTRUE(refuse(cp(1e-200, 1, 1e150, 1e300, 1e150), 1e-200)) &&
    isTRUE(refuse(cp(c(1e-200, 1e-250, 0), c(1, 1, 0), c(1e150, 0, 0), c(1e300, 0, 0), c(1e150, 1e-250, 0)), 1e-200)) &&
    is.null(cp(x, 1, wM = x)) && isTRUE(refuse(cp(x / 2, 1, wM = x), x / 2)) &&
    is.null(cp(0, 0)) && is.null(cp(0, 0, 30, 900, 30)) && is.null(rf(te(un_jour(30))))
})
verifier("ponderation_hors_plage, carré de (D^w + w_M) / E^w (appel direct, valeur écrite à la main) : rapport fini, carré infini, refusé (D^w = w_M = 1e100, E^w = 1e-100) ; de part et d'autre de la limite, 1,49e-54 refusée et 1,5e-54 admise", {
  cp <- function(E) rf(tablexp:::controler_plage_ponderation(
    list(exposition_jours_ponderee = 0, exposition_centrale_ponderee = E, evenements_ponderes = 1e100,
         somme_carres_montants = 1e200, montant_maximal = 1e100), 1))
  refuse <- function(E) isTRUE(est(cp(E), "exposition", "ponderation_hors_plage", msg_plage("exposition_centrale_ponderee"),
                                   list(colonne = "exposition_centrale_ponderee", valeur = E)))
  refuse(1e-100) && refuse(1.49e-54) && is.null(cp(1.5e-54))
})

# Concentration non finie (avis d'actuary sur (3a) de #627, C2).
verifier("ponderation_hors_plage, w_M^2 / somme des carrés non fini (texte d'actuary, valeur écrite à la main) : appel direct, w_M = 1e150 admis et 1e151 refusé, plus petite somme des carrés des seules cellules à événement en cause ; par construction, refus à 1e-306 et 1e-300 ; montants 1e-150 et 1 admis, concentration 1e300", {
  cp <- function(Dw, V, E, wM) rf(tablexp:::controler_plage_ponderation(
    list(exposition_jours_ponderee = E, exposition_centrale_ponderee = E, evenements_ponderes = Dw,
         somme_carres_montants = V, montant_maximal = wM), rep(1, length(E))))
  refuse <- function(r, valeur) isTRUE(est(r, "exposition", "ponderation_hors_plage", msg_plage("somme_carres_montants"),
                                           list(colonne = "somme_carres_montants", valeur = valeur)))
  admis <- construction(rbind(un_jour(1e-150), temoin(1)),
                        etapes = c(EXPO, list(brut = list(estimateurs = "poisson", niveau = 0.95))))$etapes$brut$resultat$poisson_pondere
  is.null(cp(1e-4, 1e-8, 1e150, 1e150)) && refuse(cp(1e-4, 1e-8, 1e150, 1e151), 1e-8) &&
    refuse(cp(c(1e-4, 0, 1e-5), c(1e-8, 0, 1e-10), c(1e150, 1e153, 1), c(1e151, 1e153, 1e-5)), 1e-8) &&
    refuse(rf(te(rbind(un_jour(1e-153), temoin(1e153)))), 1e-153^2) &&
    refuse(rf(te(rbind(un_jour(1e-150), temoin(1e100)))), 1e-150^2) &&
    all(is.finite(admis$concentration_montant[admis$evenements > 0L])) &&
    abs(max(admis$concentration_montant, na.rm = TRUE) / 1e300 - 1) < 1e-12
})
verifier("ponderation_hors_plage, E^w infime et concentration non finie, par construction et par rejeu (texte d'actuary) : mêmes refus", {
  d <- D_OK; d$mon <- 5e-324
  b <- D_OK; b$mon <- c(1e-153, 1e153, 1); b$sor[1L] <- D("2018-06-30"); b$cause[1L] <- "deces"
  r <- est(refus_double(plan_de(DM), d = d, empreinte = TRUE), "exposition", "ponderation_hors_plage",
           msg_plage("exposition_centrale_ponderee"), list(colonne = "exposition_centrale_ponderee", valeur = 0))
  if (!isTRUE(r)) r else est(refus_double(plan_de(DM), d = b, empreinte = TRUE), "exposition", "ponderation_hors_plage",
                             msg_plage("somme_carres_montants"), list(colonne = "somme_carres_montants", valeur = 1e-153^2))
})

# Palier non fini (avis d'actuary) : refus du module donnees, avant toute
# exposition, dans la période ou non.
MSG_PALIER <- paste("Somme des montants de contrats simultanés hors de la plage de calcul du moteur, pour %d observation(s) ;",
                    "vérifier la colonne du rôle « montant » et son unité ; la construction est refusée.")
for (k in list(
  list("deux contrats simultanés", rep("2021-01-01", 2L), "2022-07-01"),
  list("deux contrats simultanés avant le début de la période seulement", c("2019-01-01", "2019-06-01"),
       c("2020-01-01", "2022-07-01")),
  list("deux contrats de durée nulle le même jour", rep("2022-07-01", 2L), "2022-07-01")))
  verifier(sprintf("ponderation_hors_plage à l'étape donnees (texte d'actuary), %s de 1,5e308 : une observation, ses deux lignes citées", k[[1]]), {
    d <- rbind(temoin(1), cas_tete(k[[2]], rep_len(k[[3]], 2L), 1.5e308, "rachat"))
    est(rf(construction(d)), "donnees", "ponderation_hors_plage", sprintf(MSG_PALIER, 1L),
        list(grandeur = "montant", lignes = 2:3))
  })
verifier("ponderation_hors_plage à l'étape donnees : deux observations comptées une fois chacune, numéros des lignes d'entrée malgré une exclusion ; un seul contrat à 1,5e308 admis par donnees, refusé par exposition", {
  h <- cas_tete(c("2021-01-01", "2021-02-01", "2021-03-01"), rep("2022-07-01", 3L), 1.5e308, "rachat")
  g <- h[1:2, ]; g$tete <- "V"; g$contrat <- c("V1", "V2"); z <- temoin(0)
  r <- rf(construction(rbind(z, h, g), exclusions = MM)); seul <- cas_tete("2021-01-01", "2022-07-01", 1.5e308, "rachat")
  e <- rf(te(seul))
  isTRUE(est(r, "donnees", "ponderation_hors_plage", sprintf(MSG_PALIER, 2L), list(grandeur = "montant", lignes = 2:6))) &&
    identical(res(construction(seul))$paliers$montant, 1.5e308) &&
    identical(c(e$module, e$motif, e$details$colonne), c("exposition", "ponderation_hors_plage", "exposition_jours_ponderee"))
})

# --- paramètres, hypothèses et diagnostics (points 7.3 et 9) -----------------------------------------------

HYP <- c("montant déclaré : « capital décès », brut de réassurance ; la table ne vaut que pour cette définition",
         paste("montant mesuré : constant ; donc connu au plus tard au début de l'exposition, condition sans laquelle le taux",
               "pondéré est biaisé"),
         paste("un montant par contrat, tenu constant dans le calcul sur toute la durée du contrat, même si le montant réel varie",
               "ensuite"),
         "montants des contrats en vigueur d'une même tête sommés ; au décès, contrats en vigueur juste avant")
verifier("hypothèse montants_par_tete (texte d'actuary) : quatre énoncés, avec ou sans id_tete, avec ou sans id_contrat ; ceux avec id_contrat inchangés, complément sans lui ; les trois autres hypothèses identiques", {
  h <- lapply(list(character(0), "id_tete", "id_contrat", c("id_contrat", "id_tete")), function(q)
    expo(JEU, RJ[!(names(RJ) %in% q)])$parametres$hypotheses_recette$enonce)
  bases <- c(HYP[4L], "montants pris contrat par contrat, non sommés par tête")
  ligne <- paste(" ; sans identifiant de contrat, chaque ligne est comptée comme un contrat distinct, et un contrat saisi",
                 "sur plusieurs lignes en vigueur ensemble compte plusieurs fois son montant")
  identical(vapply(h, `[`, "", 4L), c(bases, paste0(bases, ligne))) &&
    all(vapply(h, function(e) identical(e[1:3], HYP[1:3]), NA))
})
verifier("hypotheses_recette (texte d'actuary) : quatre hypothèses déclarées, recopiées dans la fiche ; dernière ligne propre sans id_tete ; absentes sans le rôle, comme definition_montant", {
  h <- XE$parametres$hypotheses_recette
  c0 <- construction(JEU, etapes = EXPO); y <- expo(JEU, sans_montant(RJ))$parametres
  s <- expo(JEU, RJ[names(RJ) != "id_tete"])$parametres$hypotheses_recette
  identical(h, data.frame(code = c("definition_montant", "date_mesure_montant", "montant_tenu_constant", "montants_par_tete"),
                          enonce = HYP, nature = rep(c("hypothèse de données", "convention"), each = 2L),
                          statut = "hypothèse déclarée, non vérifiable par le moteur", stringsAsFactors = FALSE)) &&
    identical(s$enonce, c(HYP[1:3], "montants pris contrat par contrat, non sommés par tête")) &&
    identical(c0$fiche$hypotheses_recette, h) && identical(c0$fiche$version_fiche, 8L) &&
    identical(XE$parametres$definition_montant, DM) &&
    identical(y, XE$parametres[setdiff(names(XE$parametres), c("definition_montant", "hypotheses_recette"))])
})
verifier("diagnostics (valeur écrite à la main) : totaux 559 630 et 1 190, huit paliers dont huit exposés ; sur une période d'un an, paliers exposés seuls ; autres diagnostics et avertissements identical() à ceux sans le rôle", {
  g <- c("exposition_jours_ponderee", "evenements_ponderes", "paliers", "paliers_exposes")
  y <- expo(JEU, sans_montant(RJ)); a <- expo(JEU, periode = c("2022-01-01", "2022-12-31"))$diagnostics
  identical(XE$diagnostics[g], list(exposition_jours_ponderee = 559630, evenements_ponderes = 1190, paliers = 8L,
                                    paliers_exposes = 8L)) && identical(a[g[3:4]], list(paliers = 8L, paliers_exposes = 5L)) &&
    identical(XE$diagnostics[setdiff(names(XE$diagnostics), g)], y$diagnostics) && identical(XE$avertissements, y$avertissements)
})
verifier("calculer_exposition() : derniers arguments paliers, NULL par défaut, et contributions (#643), FALSE par défaut ; recette pondérée sans paliers, ou paliers d'autres observations : erreur de programmation", {
  f <- formals(tablexp:::calculer_exposition); r <- res(XJ)
  rec <- tablexp:::deduire_recette(RJ); P2 <- tablexp:::valeurs_parametres_donnees(list(depart = "vivant", arrivee = "deces"),
    list(debut = D("2021-01-01"), fin = D("2022-12-31")), 0, definition_montant = DM)
  ap <- function(paliers) tryCatch(tablexp:::calculer_exposition(r$observations, P2, character(0), rec,
    tablexp:::resoudre_convention("plus_fine", rec$convention_native), FALSE, NULL, paliers = paliers), error = function(e) e)
  prog <- function(e) inherits(e, "error") && grepl("erreur de programmation", conditionMessage(e), fixed = TRUE)
  identical(utils::tail(names(f), 2L), c("paliers", "contributions")) && is.null(f$paliers) &&
    isFALSE(f$contributions) && prog(ap(NULL)) && prog(ap(r$paliers[-8L, ])) &&
    identical(ap(r$paliers)$resultat$exposition, TE)
})
verifier("étape exposition, rejeu et rapport figé (textes d'actuary) : objet identical() hors execution ; mentions ponderation_exposition et ponderation_hypotheses avant les tables, absentes sans le rôle ; colonnes pondérées écrites", {
  c0 <- construction(JEU, etapes = EXPO); r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(c0$fiche)))
  objet <- Filter(function(o) is.list(o) && "etapes" %in% names(o), c(list(r), r))[[1L]]
  sans <- function(o) { o$execution <- NULL; o }
  h <- html(c0); y <- html(construction(JEU, sans_montant(RJ), etapes = EXPO)); m <- tablexp:::MENTIONS_RAPPORT
  p <- paste0("<p>", tablexp:::echapper_html(unname(m[c("ponderation_exposition", "ponderation_hypotheses")])), "</p>")
  identical(sans(objet), sans(c0)) && all(vapply(p, dedans, NA, h = h)) && !any(vapply(p, dedans, NA, h = y)) &&
    dedans("E^w) : somme des montants en vigueur, chacun multiplié par sa durée d'exposition dans la cellule.", h) &&
    dedans("<th>somme_carres_montants<br>double</th>", h) &&
    regexpr(p[2L], h, fixed = TRUE) < regexpr("<caption><code>etapes/exposition/resultat/exposition</code>", h, fixed = TRUE)
})

# --- étape brut : taux pondérés (point 8) -----------------------------------------------------------------

BRUT <- function(niveau = 0.95) c(EXPO, list(brut = list(estimateurs = "poisson", niveau = niveau)))
brut <- function(d, roles = RJ, ...) construction(d, roles, ..., etapes = BRUT())$etapes$brut
pond <- function(...) brut(...)$resultat$poisson_pondere
BORNES_P <- c("borne_inf_fay_feuer", "borne_sup_fay_feuer", "borne_inf_asymptotique", "borne_sup_asymptotique")
VALEURS_P <- c("taux", BORNES_P, "probabilite", paste0("probabilite_", BORNES_P), "concentration_montant", "deces_effectifs")
# Écart relatif d'au plus tol, NA aux mêmes places.
proche <- function(a, b, tol = 1e-12) identical(is.na(a), is.na(b)) && all(abs(a - b) <= tol * abs(b), na.rm = TRUE)
# Construction du tirage D_OR (graine 22510104) segmentée jusqu'à l'étape brut.
brut_seg <- function(d, roles = RS, par_annee = FALSE) {
  p <- plan_de(if ("montant" %in% names(roles)) DM, "tete_observee_apres_deces", segmentation = "segment",
               periode = list(debut = D("2021-01-01"), fin = D("2022-12-31")))
  p$etapes <- c(p$etapes["donnees"], BRUT()); p$etapes$exposition$par_annee <- par_annee
  construire_table(d, roles, p)$etapes$brut
}
XB <- construction(JEU, etapes = BRUT()); BJ <- XB$etapes$brut; PJ <- BJ$resultat$poisson_pondere

# --- lignes répétées sans identifiant de contrat (point 6.6 ; avis d'actuary) -----------------------------

# Trois têtes à un contrat de 100, T1 décédée ; rôles sans id_contrat.
JL <- data.frame(contrat = paste0("K", 1:3), tete = paste0("T", 1:3), naissance = D("1970-01-01"),
                 entree = D("2021-01-01"), sortie = D(c("2021-12-01", NA, NA)), cause = c("deces", "en_cours", "en_cours"),
                 montant = 100, stringsAsFactors = FALSE)
RL <- RJ[names(RJ) != "id_contrat"]
an <- function(d, roles = RL, ...) construction(d, roles, c("2021-01-01", "2021-12-31"), ..., etapes = BRUT())
LI <- "ponderation_lignes_identiques"
identiques <- function(x) x$avertissements[x$avertissements$code == LI, ]
msg_li <- function(n, dec)
  paste("Rôle « montant » sans identifiant de contrat :", n, "ligne(s) répètent une autre ligne de la même tête, identique",
        "sur toutes les colonnes de rôle, dont", dec, "terminée(s) par un décès. Chaque ligne est comptée comme un contrat et",
        "son montant s'ajoute. S'il s'agit d'un même contrat saisi plusieurs fois, les grandeurs et les taux pondérés sont",
        "faux ; les événements, l'exposition et les taux non pondérés n'en dépendent pas. Vérifier ces lignes, ou déclarer le",
        "rôle « id_contrat ».")
li_est <- function(x, n, dec) {
  a <- identiques(x)
  nrow(a) == 1L && identical(a$etape, "donnees") && identical(a$nombre, n) && identical(a$message, msg_li(n, dec))
}
XL <- an(JL); XR <- an(JL[c(1L, 1:3), ])
verifier("ligne du décès répétée, id_tete seul (texte d'actuary ; valeur écrite à la main) : une répétition, dont un décès ; D^w = 200 au lieu de 100 ; table poisson identical() à celle de la base saine", {
  dw <- function(x) sum(x$etapes$brut$resultat$poisson_pondere$evenements_ponderes)
  li_est(XR, 1L, 1L) && identical(c(dw(XL), dw(XR)), c(100, 200)) &&
    identical(XR$etapes$brut$resultat$poisson, XL$etapes$brut$resultat$poisson)
})
verifier("ligne en cours (date de sortie NA) saisie trois fois (valeur écrite à la main) : deux répétitions, aucun décès",
         li_est(an(JL[c(1L, 2L, 3L, 2L, 2L), ]), 2L, 0L))
verifier("aucun avertissement ponderation_lignes_identiques : base saine ; ligne répétée au montant 50 ; lignes identiques à id_contrat distincts ; sans id_tete ; sans le rôle montant ; répétition écartée par une règle d'exclusion", {
  d <- JL[c(1L, 1:3), ]; m <- d; m$montant[2L] <- 50; k <- d; k$contrat <- paste0("K", 1:4)
  e <- JL[c(1:3, 3L), ]; e$montant[3:4] <- 0
  x <- list(XL, an(m), an(k, RJ), an(d, RL[names(RL) != "id_tete"]), an(d, sans_montant(RL)),
            an(e, exclusions = "montant_non_positif"))
  identical(res(x[[6L]])$nombre_lignes_exclues, 2L) && !any(vapply(x, function(y) LI %in% y$avertissements$code, NA))
})
verifier("lignes_repetees() (identité avec duplicated() ; graine 22510120) : 3 000 lignes, montants distants d'un ulp, NA, facteur, rôles seuls lus ; valeur écrite à la main : première occurrence non comptée ; zéro et une ligne", {
  g <- tablexp:::sous_graine(22510120L, data.frame(
    tete = sample(300L, 3000L, TRUE), entree = D("2020-01-01") + sample(2L, 3000L, TRUE),
    sortie = D(c(NA, "2022-01-01"))[sample(2L, 3000L, TRUE)], cause = factor(c("deces", "rachat"))[sample(2L, 3000L, TRUE)],
    montant = c(1, 1 + 2^-52, 2)[sample(3L, 3000L, TRUE)]))
  r <- c(id_tete = "tete", date_entree = "entree", date_sortie = "sortie", cause_sortie = "cause", montant = "montant")
  cle <- g; cle$montant <- match(g$montant, c(1, 1 + 2^-52, 2)); g$hors_role <- seq_len(3000L)
  lr <- tablexp:::lignes_repetees; o <- lr(g, r)
  identical(o, duplicated(cle)) && any(o) && !all(o) && identical(lr(JL[c(1L, 2L, 1L, 1L), ], RL), c(FALSE, FALSE, TRUE, TRUE)) &&
    identical(lr(JL[0L, ], RL), logical(0)) && identical(lr(JL[1L, ], RL), FALSE)
})
verifier("ligne répétée, rejeu et rapport figé : objet identical() hors execution ; code de l'avertissement écrit au rapport", {
  sans <- function(o) { o$execution <- NULL; o }
  r <- rejouer_fiche(JL[c(1L, 1:3), ], lire_fiche(ecrire_fiche(XR$fiche)))
  objet <- Filter(function(o) is.list(o) && "etapes" %in% names(o), c(list(r), r))[[1L]]
  identical(sans(objet), sans(XR)) && dedans(LI, html(XR)) && !dedans(LI, html(XL))
})

verifier("jeu du § 6 (valeur écrite à la main) : tables poisson puis poisson_pondere ; colonnes dans l'ordre de l'ADR 0027, point 8.2, aucune « exacte » ; décomptes et colonnes recopiées de l'exposition ; somme des carrés par tête 1 600 et 1 022 500, non 1 012 500", {
  t <- XB$etapes$exposition$resultat$exposition
  identical(names(BJ$resultat), c("poisson", "poisson_pondere")) &&
    identical(names(PJ), c("age", "evenements", "evenements_ponderes", "exposition_centrale_ponderee", "somme_carres_montants",
                           "montant_maximal", VALEURS_P, "etat")) && !any(grepl("exact", names(PJ))) &&
    all(vapply(PJ[VALEURS_P], is.double, NA)) && identical(as.list(PJ[1:6]), as.list(t[names(PJ)[1:6]])) &&
    identical(PJ$somme_carres_montants, c(1600, 1022500)) && identical(PJ$etat, rep("defini", 2L))
})
# Valeurs du § 6 de l'avis (0'), douze chiffres significatifs.
ATTENDU_6 <- list(
  taux = c(0.0712090913525, 1.18372814439), probabilite = c(0.0687328481393, 0.693864708112),
  borne_inf_fay_feuer = c(0.0018028581016, 0.06108092825), borne_sup_fay_feuer = c(1.63386770051, 5.86699558391),
  borne_inf_asymptotique = c(0.0100307614191, 0.211249683294), borne_sup_asymptotique = c(0.505518422718, 6.63296767109),
  concentration_montant = c(36, 0.977995110024), deces_effectifs = c(1, 1.293398533007))
verifier("jeu du § 6 (valeurs de l'avis d'actuary, douze chiffres) : taux, probabilité, quatre bornes, concentration et nombre effectif, à 1e-11 en relatif ; variante K9 : table identical()", {
  k <- vapply(names(ATTENDU_6), function(n) proche(PJ[[n]], ATTENDU_6[[n]], 1e-11), NA)
  if (!all(k)) paste(names(k)[!k], collapse = ", ") else identical(pond(rbind(JEU, K9)), PJ)
})
# Calcul indépendant : fonction de répartition de la loi gamma de forme a par
# sa série, inversée par bissection, sans qgamma() ni pgamma().
repartition_gamma <- function(x, a) {
  t <- 1; s <- 1; i <- 0
  while (t > s * 1e-18) { i <- i + 1; t <- t * x / (a + i); s <- s + t }
  exp(a * log(x) - x - lgamma(a + 1)) * s
}
quantile_gamma <- function(p, a) {
  b <- c(0, 100)
  for (i in 1:200) { m <- mean(b); if (repartition_gamma(m, a) < p) b[1L] <- m else b[2L] <- m }
  mean(b)
}
verifier("jeu du § 6, calcul indépendant depuis les sommes faites à la main (D^w, somme des carrés, plus grand montant, jours pondérés / 365 ; loi gamma par sa série et bissection ; 1,959963984540054) : taux, quatre bornes et leurs images à 1e-12 en relatif", {
  o <- mapply(function(y, v, w, E) c(
    y / E, quantile_gamma(0.025, y * y / v) * v / y / E,
    quantile_gamma(0.975, (y + w)^2 / (v + w * w)) * (v + w * w) / (y + w) / E,
    y / E / exp(1.959963984540054 * sqrt(v) / y), y / E * exp(1.959963984540054 * sqrt(v) / y)),
    c(40, 1150), c(1600, 1022500), c(240, 1000), c(205030, 354600) / 365)
  k <- c("taux", BORNES_P)
  all(vapply(seq_along(k), function(i) proche(PJ[[k[i]]], o[i, ]), NA)) &&
    proche(PJ$probabilite, 1 - exp(-o[1L, ])) &&
    all(vapply(seq_along(BORNES_P), function(i) proche(PJ[[paste0("probabilite_", BORNES_P[i])]], 1 - exp(-o[i + 1L, ])), NA))
})

verifier("montant 1, un contrat par tête (constat sur un tirage, graine 22510104) : taux et probabilité égaux à ceux de l'estimateur poisson, bornes de Fay-Feuer à ses bornes par quantiles gamma, bornes asymptotiques entre elles, à 1e-12 en relatif ; mêmes états", {
  d <- D_OR[!duplicated(D_OR$tete), ]; d$montant <- 1
  r <- brut_seg(d)$resultat; a <- r$poisson_pondere; b <- r$poisson
  n <- c("taux", BORNES_P); m <- c("taux", "borne_inf_exacte", "borne_sup_exacte", BORNES_P[3:4])
  sum(b$evenements) > 50L && any(b$evenements == 0L) && identical(a$etat, b$etat) &&
    all(mapply(function(x, y) proche(a[[x]], b[[y]]), n, m)) && proche(a$probabilite, b$probabilite) &&
    all(mapply(function(x, y) proche(a[[paste0("probabilite_", x)]], b[[paste0("probabilite_", y)]]), n[-1L], m[-1L]))
})
# Unité d'observation (avis d'actuary sur (3a) de #627, C1).
verifier("bornes de Fay-Feuer et montants égaux par unité d'observation (texte de statut d'actuary) : montants égaux par tête, deux contrats de 50 ou un de 100, égales à 1e-12 aux bornes par quantiles gamma de poisson avec id_tete, différentes sans lui ; montants de 100 par contrat, égales sans id_tete", {
  d <- data.frame(contrat = paste0("C", 1:4), tete = c("T1", "T1", "T4", "T5"), naissance = D("1970-01-01"),
                  entree = D(c("2021-01-01", "2021-01-01", "2021-04-01", "2021-01-01")),
                  sortie = D(c("2022-07-01", "2022-07-01", "2021-09-01", NA)),
                  cause = c("deces", "deces", "deces", "en_cours"), montant = c(50, 50, 100, 100), stringsAsFactors = FALSE)
  egales <- function(d, roles) {
    r <- brut(d, roles)$resultat
    c(proche(r$poisson_pondere$borne_inf_fay_feuer, r$poisson$borne_inf_exacte),
      proche(r$poisson_pondere$borne_sup_fay_feuer, r$poisson$borne_sup_exacte))
  }
  cent <- d; cent$montant <- 100; sans_tete <- RJ[names(RJ) != "id_tete"]
  s <- tablexp:::STATUTS_BRUT
  all(egales(d, RJ)) && !any(egales(d, sans_tete)) && all(egales(cent, sans_tete)) &&
    grepl(paste("à montants par unité d'observation tous égaux, coïncide avec l'intervalle par quantiles gamma de",
                "l'estimateur poisson ;"),
          enc2utf8(s$statut[s$estimateur == "poisson_pondere" & s$grandeur == "taux" & s$intervalle == "gamma de Fay-Feuer"]),
          fixed = TRUE)
})
RP <- brut_seg(D_OR); TP <- RP$resultat$poisson_pondere
verifier("changement d'unité (tirage, graine 22510104) : montants x 100, taux, probabilités, bornes, concentration et nombre effectif à 1e-12 en relatif ; montants x 2^10, identiques au bit", {
  d <- D_OR; d$montant <- D_OR$montant * 100; a <- brut_seg(d)$resultat$poisson_pondere
  d$montant <- D_OR$montant * 1024; b <- brut_seg(d)$resultat$poisson_pondere
  all(vapply(VALEURS_P, function(k) proche(a[[k]], TP[[k]]), NA)) && identical(a$etat, TP$etat) &&
    identical(b[c(VALEURS_P, "etat")], TP[c(VALEURS_P, "etat")])
})
for (pa in c(FALSE, TRUE))
  verifier(sprintf("tirage (graine 22510104), par_annee = %s : table poisson identical() à celle de la construction sans le rôle ; mêmes cellules ; avec événement, 1 <= deces_effectifs <= D, concentration_montant >= 1 / D, produit >= 1 (1e-12) ; sans événement, les deux NA, non NaN ; bornes asymptotiques NA, bornes de Fay-Feuer 0 et -ln(alpha/2) w_M / E^w", pa), {
    x <- brut_seg(D_OR, par_annee = pa); y <- brut_seg(D_OR, sans_montant(RS), pa); t <- x$resultat$poisson_pondere
    cles <- c("segment", "age", if (pa) "annee", "evenements"); tol <- 1 - 1e-12
    q <- t[t$evenements > 0L, ]; z <- t[t$evenements == 0L & t$etat == "defini", ]
    n <- q$deces_effectifs; r <- q$concentration_montant; u <- t[t$evenements == 0L, VALEURS_P[11:12]]
    identical(x$resultat$poisson, y$resultat$poisson) && identical(names(y$resultat), "poisson") &&
      identical(t[cles], x$resultat$poisson[cles]) && identical(names(t)[seq_along(cles)], cles) &&
      nrow(q) > 20L && nrow(z) >= 3L &&
      all(n >= tol & n <= q$evenements / tol & r >= tol / q$evenements & r * n >= tol) &&
      all(is.na(u)) && !any(vapply(u, function(v) any(is.nan(v)), NA)) && all(z$taux == 0 & z$borne_inf_fay_feuer == 0) &&
      all(is.na(z$borne_inf_asymptotique) & is.na(z$borne_sup_asymptotique)) &&
      proche(z$borne_sup_fay_feuer, 3.68887945411394 * z$montant_maximal / z$exposition_centrale_ponderee)
  })

verifier("taux_poisson_pondere, appel direct (valeur écrite à la main) : sans exposition ni événement, exposition_nulle, tout NA ; événements sans exposition, taux et bornes NA, concentration 1,25 et nombre effectif 1,8 définis ; sans événement, montant 1e-200 (carré nul en double), borne supérieure finie ; niveau maximal admis, bornes finies ; aucune cellule, vecteurs vides", {
  f <- tablexp:::taux_poisson_pondere
  r <- f(c(0L, 2L, 0L), c(0, 3, 0), c(0, 0, 1e-201), c(0, 5, 0), c(0, 2.5, 1e-200), 0.95)
  h <- f(c(1L, 0L, 3L), c(40, 0, 1150), c(500, 2, 900), c(1600, 0, 1022500), c(240, 7, 1000), 1 - 2^-52)
  v <- f(integer(0), numeric(0), numeric(0), numeric(0), numeric(0), 0.95)
  num <- function(x) x[setdiff(names(x), "etat")]
  identical(r$etat, c("exposition_nulle", "evenement_sans_exposition", "defini")) &&
    all(vapply(num(r)[c("taux", BORNES_P)], function(x) all(is.na(x[1:2]) & !is.nan(x[1:2])), NA)) &&
    proche(r$concentration_montant, c(NA, 1.25, NA)) && proche(r$deces_effectifs, c(NA, 1.8, NA)) &&
    proche(r$borne_sup_fay_feuer[3L], 36.8887945411394) && identical(r$borne_inf_fay_feuer[3L], 0) &&
    all(is.finite(unlist(h[BORNES_P[1:2]]))) && all(is.finite(unlist(lapply(h[BORNES_P[3:4]], `[`, c(1L, 3L))))) &&
    all(lengths(v) == 0L)
})
verifier("décès le jour de l'anniversaire (texte d'actuary) : avertissement poisson_pondere_evenement_sans_exposition après son symétrique ; état evenement_sans_exposition, concentration et nombre effectif 1 ; relevé des états des deux tables", {
  x <- construction(cas_tete("2021-01-01", "2022-07-01", 30, naissance = "1970-07-01"), etapes = BRUT())
  b <- x$etapes$brut; a <- x$avertissements[x$avertissements$etape == "brut", ]
  k <- b$resultat$poisson_pondere; k <- k[k$age == 52L, ]; e <- b$diagnostics$etats
  identical(a$code, c("poisson_evenement_sans_exposition", "poisson_pondere_evenement_sans_exposition")) &&
    identical(a$message[2L],
              paste("Poisson pondéré par les montants : 1 cellule(s) à exposition pondérée nulle qui comptent 1 événement(s) : taux",
                    "et bornes non définis (NA, état evenement_sans_exposition).")) &&
    identical(k$etat, "evenement_sans_exposition") && is.na(k$taux) && identical(c(k$concentration_montant, k$deces_effectifs), c(1, 1)) &&
    identical(e$estimateur, rep(c("poisson", "poisson_pondere"), each = 3L)) && identical(e$etat[1:3], e$etat[4:6]) &&
    identical(e$cellules[1:3], e$cellules[4:6])
})
verifier("paramètres et fiche : estimateurs reste poisson, hypothèses de l'estimateur poisson inchangées ; statuts, les six lignes poisson puis les huit lignes poisson_pondere ; sans le rôle, étape brut sans trace de la pondération", {
  y <- brut(JEU, sans_montant(RJ)); s <- BJ$parametres$statuts; n <- c("estimateurs", "hypotheses", "niveau")
  identical(BJ$parametres$estimateurs, "poisson") && identical(XB$fiche$hypotheses_brut$estimateurs, "poisson") &&
    identical(BJ$parametres[n], y$parametres[n]) && identical(names(BJ$parametres), names(y$parametres)) &&
    identical(s[1:6, ], y$parametres$statuts) && identical(XB$fiche$hypotheses_brut$statuts, s) &&
    identical(s$estimateur, rep(c("poisson", "poisson_pondere"), c(6L, 8L))) &&
    identical(unique(y$diagnostics$etats$estimateur), "poisson") && identical(XB$fiche$version_fiche, 8L)
})
verifier("statuts poisson_pondere sans id_tete (texte d'actuary) : ajout aux quatre lignes d'intervalle et aux deux grandeurs descriptives, aucun aux estimations ponctuelles ni aux autres colonnes ; somme des carrés par contrat 1 012 500", {
  b <- brut(JEU, RJ[names(RJ) != "id_tete"]); s <- b$parametres$statuts[7:14, ]; a <- BJ$parametres$statuts[7:14, ]
  i <- " ; carrés sommés par contrat : variance sous-estimée si une tête a plusieurs contrats"
  ajout <- c("", i, i, "", i, i,
             paste(" ; carrés et plus grand montant pris par contrat : si une tête a plusieurs contrats, valeur différente de",
                   "celle par tête, dans un sens non établi en général"),
             " ; carrés sommés par contrat : valeur surestimée si une tête a plusieurs contrats")
  identical(enc2utf8(s$statut), enc2utf8(paste0(a$statut, ajout))) && identical(s[names(s) != "statut"], a[names(a) != "statut"]) &&
    identical(b$resultat$poisson_pondere$somme_carres_montants, c(1600, 1012500))
})
verifier("rejeu et rapport figé d'une construction pondérée jusqu'à brut : objet identical() hors execution ; rapport écrit, tables poisson et poisson_pondere", {
  r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(XB$fiche))); h <- html(XB)
  objet <- Filter(function(o) is.list(o) && "etapes" %in% names(o), c(list(r), r))[[1L]]
  sans <- function(o) { o$execution <- NULL; o }
  identical(sans(objet), sans(XB)) && dedans("<caption><code>etapes/brut/resultat/poisson_pondere</code>", h) &&
    dedans("<caption><code>etapes/brut/resultat/poisson</code>", h) && dedans("<th>borne_sup_fay_feuer<br>double</th>", h)
})

# --- rapport figé de l'étape brut (point 10.2) et textes pondérés (#627, critère 6) --------------------------

verifier("rapport figé (textes d'actuary) : ponderation_brut après brut_note et avant les tables ; ponderation_intervalles après brut_legende, sous le tableau des statuts ; ponderation_concentration sous la table poisson_pondere ; une fois chacune, aucune sans le rôle ni sans l'étape brut ; NA écrit tel quel dans les cellules", {
  m <- tablexp:::MENTIONS_RAPPORT; k <- c("ponderation_brut", "ponderation_intervalles", "ponderation_concentration")
  p <- function(n) paste0("<p>", tablexp:::echapper_html(unname(m[[n]])), "</p>")
  h <- strsplit(html(construction(cas_tete("2021-01-01", "2022-07-01", 30, "rachat"), etapes = BRUT())), "\n", fixed = TRUE)[[1L]]
  ou <- function(l) which(h == l)
  titre <- function(chemin) which(startsWith(h, paste0("<caption><code>etapes/brut/", chemin, "</code>")))
  fin <- function(i) i + which(h[-seq_len(i)] == "</table>")[1L]
  sans <- c(html(construction(JEU, sans_montant(RJ), etapes = BRUT())), html(construction(JEU, etapes = EXPO)))
  i <- titre("resultat/poisson_pondere"); corps <- h[i:fin(i)]
  all(vapply(k, function(n) length(ou(p(n))), 1L) == 1L) && ou(p(k[1L])) == ou(p("brut_note")) + 1L &&
    ou(p("brut_legende")) == fin(titre("parametres/statuts")) + 1L && ou(p(k[2L])) == ou(p("brut_legende")) + 1L &&
    ou(p(k[3L])) == fin(i) + 1L && any(grepl("<td>NA</td>", corps, fixed = TRUE)) && !any(grepl("non défini", corps, fixed = TRUE)) &&
    !any(vapply(k, function(n) any(vapply(sans, function(s) dedans(p(n), s), NA)), NA)) &&
    dedans("« non défini : aucun décès dans la cellule »", p(k[3L]))
})
verifier("rapport figé (texte d'actuary) : ponderation_homogeneite sous la phrase de l'étape homogeneite absente, si et seulement si la construction est pondérée et la segmentation du plan non vide", {
  p <- paste0("<p>", tablexp:::echapper_html(unname(tablexp:::MENTIONS_RAPPORT[["ponderation_homogeneite"]])), "</p>")
  lignes <- function(x) strsplit(html(x), "\n", fixed = TRUE)[[1L]]
  a <- lignes(construire_table(D_OK, ROLES_M, plan_de(DM))); i <- which(a == p)
  length(i) == 1L && startsWith(a[i - 1L], "<p>Étape « homogeneite » : non demandée par le plan") &&
    !any(lignes(construire_table(D_OK, ROLES, plan_de())) == p) && !any(lignes(XB) == p)
})
# Portée (avis d'actuary, § 2.4) : statuts, mentions, colonnes et messages des
# seuls taux pondérés ; la table poisson garde ses intervalles dits exacts.
INTERDITS <- "exact|couverture[^;.]*(au moins|supérieure ou égale|>=)|au moins égale"
interdits <- function(x) { x <- enc2utf8(x); x[grepl(INTERDITS, x, ignore.case = TRUE)] }
verifier("aucun texte restitué n'emploie « exact » ni « couverture au moins égale au niveau » pour un taux pondéré : statuts avec et sans id_tete, mentions du rapport sous les deux porteurs, noms de colonnes, hypothèses déclarées, avertissement ; huit lignes de statut asymptotiques ou ponctuelles ; témoins relevés", {
  s <- rbind(tablexp:::statuts_ponderes(TRUE), tablexp:::statuts_ponderes(FALSE))
  mentions <- unlist(lapply(c("tete", "contrat"), function(e) {
    m <- tablexp:::selon_etat_de(tablexp:::MENTIONS_RAPPORT_PAR_ETAT_DE, e); m[startsWith(names(m), "ponderation_")]
  }))
  a <- construction(cas_tete("2021-01-01", "2022-07-01", 30, naissance = "1970-07-01"), etapes = BRUT())$avertissements
  textes <- c(unlist(s), mentions, names(PJ), XE$parametres$hypotheses_recette$enonce,
              a$message[a$code == "poisson_pondere_evenement_sans_exposition"])
  bornes <- !startsWith(s$intervalle, "sans objet")
  e <- interdits(textes)
  if (length(e)) return(paste("textes en cause :", paste(e, collapse = " | ")))
  nrow(s) == 16L && length(mentions) == 22L && sum(bornes) == 8L && all(startsWith(s$statut[bornes], "asymptotique (")) &&
    !any(grepl("asymptotique (", s$statut[!bornes], fixed = TRUE)) &&
    length(interdits(tablexp:::STATUTS_BRUT$statut[tablexp:::STATUTS_BRUT$estimateur == "poisson"])) == 4L &&
    length(interdits(c("couverture >= niveau", "couverture au moins égale au niveau", "Exacte", "couverture non garantie"))) == 3L
})

# --- loi vraie retrouvée (#627, critère 8 ; E2.19 ; spécification d'actuary) -----------------------------------

# Constat de simulation (E2.19), une réplication ; ni résultat exact ni mesure
# de couverture. Montants tirés par contrat sans lire le jeu, donc indépendants
# de la mortalité : D^w - somme(W mu) est une martingale, dont la somme des
# carrés par tête estime la variance. Règle fixée avant le tirage, fausse
# alarme nominale (asymptotique) de 1e-4 par test.
GRAINES_LOI_VRAIE <- c(jeu = 22510201L, montants = 22510202L)
LOI_VRAIE <- local({
  gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120); facteurs <- c(H = 1, F = 0.6)
  periode <- list(debut = D("2015-01-01"), fin = D("2024-12-31"))
  j <- simuler_portefeuille(
    list(deces = list(table = gm, facteurs = facteurs),
         rachat = list(table = tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %"), facteurs = c(H = 1, F = 1))),
    list(mode = "uniforme_multi", n = 6e4, proportion_hommes = 0.5, age_min = 40, age_max = 85,
         origine = D("2005-01-01"), loi_contrats = c(0.5, 0.3, 0.2)), periode, GRAINES_LOI_VRAIE[["jeu"]])
  j$montant <- tablexp:::sous_graine(GRAINES_LOI_VRAIE[["montants"]],
                                     sample(c(50, 100, 200, 400), nrow(j), TRUE, c(0.3, 0.3, 0.25, 0.15)))
  p <- plan_de(DM, periode = periode); p$etapes <- c(p$etapes["donnees"], BRUT())
  noms <- c("id_contrat", "id_tete", "sexe", "date_naissance", "date_entree", "date_sortie", "cause_sortie", "montant")
  r <- construire_table(j, stats::setNames(noms, noms), p)$etapes$brut$resultat
  w <- r$poisson_pondere
  mu <- -log1p(-facteurs[w$sexe] * gm$qx[match(w$age, gm$age)])
  z <- function(k) sum(w$evenements_ponderes - k * mu * w$exposition_centrale_ponderee) / sqrt(sum(w$somme_carres_montants))
  # Sélection sur l'exposition seule, non sur les événements.
  s <- w$etat == "defini" & mu * r$poisson$exposition_centrale >= 30
  hors <- function(bornes) sum(!(mu[s] >= w[[bornes[1L]]][s] & mu[s] <= w[[bornes[2L]]][s]))
  list(z = z(1), temoins = c(z(1.1), z(0.9)), deces = sum(w$evenements), cellules = sum(s),
       hors_fay_feuer = hors(BORNES_P[1:2]), hors_log_normal = hors(BORNES_P[3:4]),
       rapport = sum(w$evenements_ponderes) / sum(mu * w$exposition_centrale_ponderee),
       effectif = sum(w$evenements_ponderes)^2 / sum(w$somme_carres_montants))
})
cat(sprintf(paste0("  -- loi vraie, montants indépendants (constat de simulation, une réplication) : %d décès, nombre effectif %.0f ; ",
                   "D^w observé / attendu %.4f ; Z = %.3f, témoins %.2f et %.2f ; %d cellules, %d hors de Fay-Feuer, %d hors du ",
                   "log-normal (sans seuil)\n"),
            LOI_VRAIE$deces, LOI_VRAIE$effectif, LOI_VRAIE$rapport, LOI_VRAIE$z, LOI_VRAIE$temoins[1L], LOI_VRAIE$temoins[2L],
            LOI_VRAIE$cellules, LOI_VRAIE$hors_fay_feuer, LOI_VRAIE$hors_log_normal))
Z_ADMIS <- stats::qnorm(1 - 5e-5)
verifier("loi vraie, montants indépendants de la mortalité (constat de simulation, E2.19, une réplication ; ni résultat exact ni mesure de couverture ; fausse alarme nominale 1e-4) : total des événements pondérés, |Z| <= 3,8906",
         if (abs(LOI_VRAIE$z) <= Z_ADMIS) TRUE else sprintf("Z = %.3f", LOI_VRAIE$z))
verifier("loi vraie, montants indépendants de la mortalité (constat de simulation, E2.19, une réplication ; fausse alarme nominale 1e-4) : 74 cellules d'au moins 30 événements attendus, au plus qbinom(1 - 1e-4, K, 0,05) hors de l'intervalle de Fay-Feuer", {
  l <- LOI_VRAIE; limite <- stats::qbinom(1 - 1e-4, l$cellules, 0.05)
  if (l$cellules == 74L && l$hors_fay_feuer <= limite) TRUE
  else sprintf("%d cellules, %d hors de l'intervalle, limite %d", l$cellules, l$hors_fay_feuer, as.integer(limite))
})
verifier("loi vraie, témoin de puissance (constat de simulation) : Z sous 1,1 mu puis sous 0,9 mu hors de la région admise",
         if (all(abs(LOI_VRAIE$temoins) > Z_ADMIS)) TRUE else paste(LOI_VRAIE$temoins, collapse = " ; "))
