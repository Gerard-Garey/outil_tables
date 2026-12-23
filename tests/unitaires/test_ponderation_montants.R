# -----------------------------------------------------------------------------
#  tests/unitaires/test_ponderation_montants.R : tables pondérées par les
#  montants (E2.8 ; issue #626 ; ADR 0027), module `donnees`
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
#    avertissements ponderation_unite_contrat et exclusion_montant, rendu au
#    rapport figé (point 10.2) ;
#  - étape exposition (points 7 et 9) : cinq colonnes pondérées, refus
#    ponderation_hors_plage, diagnostics, hypothèses déclarées ;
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
    nrow(tablexp:::MATRICE_RECETTES) == 48L && identical(tablexp:::VERSION_FICHE, 8L)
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
verifier("ADMISSION_PONDERATION (valeur écrite à la main, ADR 0027, point 3.2) : porteur tete admis, contrat refusé ; étapes donnees et exposition seules admises à ce stade, sous toute valeur de leurs paramètres ; motif de chaque étape", {
  et <- ADM[ADM$dimension == "etape", ]
  propres <- c(lissage = "lissage_pondere", table_unique = "table_unique_ponderee", homogeneite = "homogeneite_ponderee",
               importance_exclusions = "importance_exclusions_ponderee")
  attendu <- ifelse(et$etape %in% names(propres), unname(propres[et$etape]), "ponderation_etape_non_admise")
  attendu[et$etape %in% c("donnees", "exposition")] <- NA
  identical(ADM$admis, c("oui", "non", "oui", "oui", rep("non", 11L), rep("oui", 4L))) &&
    identical(paste(ADM$etape, ADM$parametre, ADM$valeur)[ADM$dimension == "valeur"],
              c("donnees exclusions NA", "exposition convention NA", "exposition par_annee NA",
                "exposition entree_entre_inventaires NA")) && identical(ADM$valeur[1:2], c("tete", "contrat")) &&
    identical(ADM$motif[1:2], c(NA, "ponderation_transition_contrat")) && identical(et$motif, attendu)
})
ligne <- function(etape, parametre, valeur, admis = "oui", motif = NA_character_)
  data.frame(dimension = "valeur", etape = etape, parametre = parametre, valeur = valeur, admis = admis, motif = motif,
             stringsAsFactors = FALSE)
admettre <- function(a, etapes) { k <- a$etape %in% etapes; a$admis[k] <- "oui"; a$motif[k] <- NA; a }
ADM_E <- rbind(admettre(ADM, "brut"),
               ligne("brut", "estimateurs", c("poisson", "binomial", "kaplan_meier"), c("oui", "non", "non"),
                     c(NA, "ponderation_etape_non_admise", "lissage_pondere")))
verifier("complétude, témoins : table injectée complète acceptée ; étape, paramètre logique ou estimateur sans ligne, porteur en double, motif sans texte rejetés", {
  sans <- function(k) ADM_E[!k %in% TRUE, ]
  inconnu <- ADM; inconnu$motif[5L] <- "motif_inconnu"
  isTRUE(completude(ADM_E)) && !any(vapply(list(
    sans(ADM_E$dimension == "etape" & ADM_E$etape == "marge"), sans(ADM_E$parametre == "par_annee"),
    sans(ADM_E$valeur == "kaplan_meier"), rbind(ADM, ADM[1L, ]), inconnu, admettre(ADM, "brut")),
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
  homogeneite = paste("Rôle « montant » : l'étape « homogeneite » est refusée : la loi de ses statistiques est établie sur",
                      "des décomptes ; faire le test par une construction sans le rôle « montant »."),
  importance_exclusions = paste("Rôle « montant » : l'étape « importance_exclusions » est refusée : la mesure en montants",
                                "du poids des exclusions n'est pas spécifiée ; la faire par une construction sans le rôle",
                                "« montant »."))
verifier("plan complet et défini sous le rôle (texte d'actuary) : première étape non admise refusée, ponderation_etape_non_admise, étape brut refusée en entier ; construction et rejeu",
         est(refus_double(plan_de(DM, etapes = list(brut = list(estimateurs = "poisson", niveau = 0.95)))), "donnees",
             "ponderation_etape_non_admise", sprintf(MSG_ETAPE, "brut"), de("etape", "brut")))
verifier("transition du contrat sous le rôle (texte d'actuary, avis (0'), § 1) : ponderation_transition_contrat, avant les étapes ; construction et rejeu",
         est(refus_double(plan_de(DM, transition = list(depart = "en_cours", arrivee = "rachat"))), "donnees",
             "ponderation_transition_contrat",
             paste("Rôle « montant » non pris en charge sous une transition du contrat (en cours -> racheté) : la variance",
                   "d'un taux de rachat pondéré n'est pas spécifiée quand les contrats d'une même tête sont dépendants, et",
                   "le montant y varie en général au cours du contrat."), de("porteur", valeur = "contrat")))
REC_M <- tablexp:::deduire_recette(ROLES_M)
admission <- function(etapes, a = ADM) tryCatch(
  tablexp:::controler_admission_ponderation(REC_M, list(etapes = etapes), P, a), error = function(e) e)
# Étapes qu'un plan valide peut porter sans l'étape brut : refus obtenu par
# construire_table() et par rejouer_fiche().
SANS_BRUT <- list(
  positionnement = list(methode = "smr", table_reference = "tr", plage_ages = c(50, 60), niveau = 0.95),
  homogeneite = list(plage_ages = c(50, 60), tranches_age = 50, replications = 999),
  validation = list(table_reference = "tr", relation_table = "independante", plage_ages = c(50, 60), tranches_age = 50,
                    replications = 999, niveau = 0.95),
  importance_exclusions = list(niveau = 0.95))
for (e in names(SANS_BRUT))
  verifier(sprintf("étape %s sous le rôle, après donnees et exposition (texte d'actuary) : refusée sous son motif ; construction et rejeu", e), {
    p <- plan_de(DM); p$etapes[[e]] <- SANS_BRUT[[e]]
    if (e %in% c("homogeneite", "validation")) p$graine <- 1L
    est(refus_double(p), "donnees", ADM$motif[ADM$etape %in% e],
        if (is.null(MSG_PROPRES[[e]])) sprintf(MSG_ETAPE, e) else MSG_PROPRES[[e]], de("etape", e))
  })
# Appel direct pour les six autres : `lissage` exige `brut`, refusée avant
# elle ; `fermeture`, `table_unique`, `marge`, `coherence_regularite` et
# `comparaison` exigent une étape productrice d'une table (`lissage` ou
# `positionnement`), refusée avant elles. Leur ligne d'admission n'est donc pas
# atteinte par un plan valide.
for (e in setdiff(tablexp:::ETAPES$etape, c("donnees", "exposition", "brut", names(SANS_BRUT))))
  verifier(sprintf("étape %s seule sous le rôle (texte d'actuary) : refusée sous son motif", e),
           est(admission(stats::setNames(list(list()), e)), "donnees", ADM$motif[ADM$etape %in% e],
               if (is.null(MSG_PROPRES[[e]])) sprintf(MSG_ETAPE, e) else MSG_PROPRES[[e]], de("etape", e)))
verifier("admission des valeurs, table injectée (valeur écrite à la main) : toute valeur admise par une ligne NA, paramètre double ignoré, premier estimateur refusé dans l'ordre du plan, details", {
  ex <- list(donnees = list(exclusions = character(0)), exposition = list(convention = "plus_fine", par_annee = TRUE))
  br <- function(e) c(ex, list(brut = list(estimateurs = e, niveau = 0.95)))
  is.null(admission(br("poisson"), ADM_E)) &&
    isTRUE(est(admission(br(c("poisson", "kaplan_meier", "binomial")), ADM_E), "donnees", "lissage_pondere",
               MSG_PROPRES$lissage, de("valeur", "brut", "estimateurs", "kaplan_meier"))) &&
    isTRUE(est(admission(br("binomial"), ADM_E), "donnees", "ponderation_etape_non_admise", sprintf(MSG_ETAPE, "binomial"),
               de("valeur", "brut", "estimateurs", "binomial")))
})
verifier("admission, objet sans exactement une ligne ou motif sans texte : erreur de programmation, jamais une admission ni un refus", {
  prog <- function(x) inherits(x, "error") && !inherits(x, "refus_tablexp") &&
    grepl("erreur de programmation", conditionMessage(x), fixed = TRUE)
  br <- list(brut = list(estimateurs = "poisson", niveau = 0.95))
  inconnu <- ADM; inconnu$motif[5L] <- "motif_inconnu"
  prog(admission(list(etape_nouvelle = list()))) && prog(admission(br, rbind(ADM_E, ADM_E[ADM_E$etape %in% "brut", ]))) &&
    prog(admission(br, ADM_E[!ADM_E$parametre %in% "estimateurs", ])) &&
    prog(admission(list(brut = list(estimateurs = "nouveau")), ADM_E)) &&
    prog(admission(list(exposition = list(par_annee = TRUE)), ADM_E[!ADM_E$parametre %in% "par_annee", ])) &&
    prog(admission(list(brut = list()), inconnu)) &&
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
                               "Si une tête a plusieurs contrats, la variance des événements pondérés est sous-estimée et les",
                               "intervalles sont trop étroits ; le plus grand montant d'une cellule est celui d'un contrat, non",
                               "d'une tête.")) && identical(a$nombre, 8L) &&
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
  cp <- tablexp:::controler_plage_ponderation; L <- tablexp:::LIMITE_SOMMES_DOUBLE
  col <- function(...) modifyList(as.list(stats::setNames(rep(0, 5L), COLS)), list(...))
  identical(rf(cp(col(exposition_centrale_ponderee = 2 * L)))$details, list(colonne = "exposition_centrale_ponderee", valeur = 2 * L)) &&
    identical(rf(cp(col(exposition_jours_ponderee = NaN)))$details$colonne, "exposition_jours_ponderee") &&
    is.null(rf(cp(col(exposition_jours_ponderee = L)))) && is.null(rf(te(rbind(un_jour(1e-150), temoin(1e100)))))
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
verifier("calculer_exposition() : dernier argument paliers, NULL par défaut ; recette pondérée sans paliers, ou paliers d'autres observations : erreur de programmation", {
  f <- formals(tablexp:::calculer_exposition); r <- res(XJ)
  rec <- tablexp:::deduire_recette(RJ); P2 <- tablexp:::valeurs_parametres_donnees(list(depart = "vivant", arrivee = "deces"),
    list(debut = D("2021-01-01"), fin = D("2022-12-31")), 0, definition_montant = DM)
  ap <- function(paliers) tryCatch(tablexp:::calculer_exposition(r$observations, P2, character(0), rec,
    tablexp:::resoudre_convention("plus_fine", rec$convention_native), FALSE, NULL, paliers = paliers), error = function(e) e)
  prog <- function(e) inherits(e, "error") && grepl("erreur de programmation", conditionMessage(e), fixed = TRUE)
  identical(names(f)[length(f)], "paliers") && is.null(f$paliers) && prog(ap(NULL)) && prog(ap(r$paliers[-8L, ])) &&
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
