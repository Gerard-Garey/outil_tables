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
#  chaque refus est obtenu par construire_table() et par rejouer_fiche().
#  Nature des attendus : valeurs écrites à la main (codes, libellés visés par
#  actuary, numéros de ligne des petits jeux écrits ici) ; identités exactes
#  entre deux appels quand le nom du test le dit.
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
RECETTE <- tablexp:::deduire_recette(ROLES)
mot <- function(d, roles = ROLES_M)
  tablexp:::evaluer_motifs(d, roles, P$debut, P$fin, P$borne, "sexe", P$transition$etat_de)$motifs
prep <- function(d, exclusions, roles = ROLES_M) tryCatch(
  tablexp:::preparer_donnees(d, roles, P, "sexe", exclusions, RECETTE), refus_tablexp = function(e) e)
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
verifier("ponderation_montants (valeur écrite à la main) : FALSE sans le rôle, TRUE avec lui, autres propriétés de la recette identical()", {
  a <- tablexp:::deduire_recette(ROLES); b <- tablexp:::deduire_recette(ROLES_M)
  n <- setdiff(names(a), "ponderation_montants")
  identical(a$ponderation_montants, FALSE) && identical(b$ponderation_montants, TRUE) && identical(a[n], b[n])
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
refus_double <- function(plan, roles = ROLES_M, d = D_OK) {
  f <- FICHE; f$plan <- plan; f$roles <- roles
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

verifier("rôle montant sous les agrégats et sous les stocks (valeur écrite à la main) : refus existant role_non_pris_en_charge, qui nomme la recette qui l'emploie (point 1.3)", {
  ag <- data.frame(a = 60, ev = 1, x = 2, mon = 1)
  st <- data.frame(id = "C1", t = "inventaire", di = D("2015-12-31"), n = D("1950-01-01"), s = D(NA),
                   c = NA_character_, mon = 1, stringsAsFactors = FALSE)
  a <- rf(tablexp:::controler_roles(ag, c(age = "a", evenements = "ev", exposition_centrale = "x", montant = "mon"),
                                    character(0)))
  b <- rf(tablexp:::controler_roles(st, c(id_contrat = "id", type_ligne = "t", date_inventaire = "di",
                                          date_naissance = "n", date_sortie = "s", cause_sortie = "c",
                                          montant = "mon"), character(0)))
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
verifier("ADMISSION_PONDERATION (valeur écrite à la main, ADR 0027, point 3.2) : porteur tete admis, contrat refusé ; aucune étape admise à ce stade ; motif de chaque étape", {
  et <- ADM[ADM$dimension == "etape", ]
  propres <- c(lissage = "lissage_pondere", table_unique = "table_unique_ponderee", homogeneite = "homogeneite_ponderee",
               importance_exclusions = "importance_exclusions_ponderee")
  attendu <- ifelse(et$etape %in% names(propres), unname(propres[et$etape]), "ponderation_etape_non_admise")
  identical(ADM$admis, c("oui", rep("non", 14L))) && identical(ADM$valeur[1:2], c("tete", "contrat")) &&
    identical(ADM$motif[1:2], c(NA, "ponderation_transition_contrat")) && identical(et$motif, attendu)
})
ligne <- function(etape, parametre, valeur, admis = "oui", motif = NA_character_)
  data.frame(dimension = "valeur", etape = etape, parametre = parametre, valeur = valeur, admis = admis, motif = motif,
             stringsAsFactors = FALSE)
admettre <- function(a, etapes) { k <- a$etape %in% etapes; a$admis[k] <- "oui"; a$motif[k] <- NA; a }
ADM_E <- rbind(admettre(ADM, c("donnees", "exposition", "brut")), ligne("donnees", "exclusions", NA_character_),
               ligne("exposition", c("convention", "par_annee", "entree_entre_inventaires"), NA_character_),
               ligne("brut", "estimateurs", c("poisson", "binomial", "kaplan_meier"), c("oui", "non", "non"),
                     c(NA, "ponderation_etape_non_admise", "lissage_pondere")))
verifier("complétude, témoins : table injectée complète acceptée ; étape, paramètre logique ou estimateur sans ligne, porteur en double, motif sans texte rejetés", {
  sans <- function(k) ADM_E[!k %in% TRUE, ]
  inconnu <- ADM; inconnu$motif[3L] <- "motif_inconnu"
  isTRUE(completude(ADM_E)) && !any(vapply(list(
    sans(ADM_E$dimension == "etape" & ADM_E$etape == "marge"), sans(ADM_E$parametre == "par_annee"),
    sans(ADM_E$valeur == "kaplan_meier"), rbind(ADM, ADM[1L, ]), inconnu, admettre(ADM, "donnees")),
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
verifier("plan complet et défini sous le rôle (texte d'actuary) : première étape refusée, ponderation_etape_non_admise, étape donnees ; construction et rejeu",
         est(refus_double(plan_de(DM)), "donnees", "ponderation_etape_non_admise", sprintf(MSG_ETAPE, "donnees"),
             de("etape", "donnees")))
verifier("transition du contrat sous le rôle (texte d'actuary, avis (0'), § 1) : ponderation_transition_contrat, avant les étapes ; construction et rejeu",
         est(refus_double(plan_de(DM, transition = list(depart = "en_cours", arrivee = "rachat"))), "donnees",
             "ponderation_transition_contrat",
             paste("Rôle « montant » non pris en charge sous une transition du contrat (en cours -> racheté) : la variance",
                   "d'un taux de rachat pondéré n'est pas spécifiée quand les contrats d'une même tête sont dépendants, et",
                   "le montant y varie en général au cours du contrat."), de("porteur", valeur = "contrat")))
REC_M <- tablexp:::deduire_recette(ROLES_M)
admission <- function(etapes, a = ADM) tryCatch(
  tablexp:::controler_admission_ponderation(REC_M, list(etapes = etapes), P, a), error = function(e) e)
for (e in tablexp:::ETAPES$etape)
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
  inconnu <- ADM; inconnu$motif[3L] <- "motif_inconnu"
  prog(admission(list(etape_nouvelle = list()))) && prog(admission(br, rbind(ADM_E, ADM_E[ADM_E$etape %in% "brut", ]))) &&
    prog(admission(br, ADM_E[!ADM_E$parametre %in% "estimateurs", ])) &&
    prog(admission(list(brut = list(estimateurs = "nouveau")), ADM_E)) &&
    prog(admission(list(exposition = list(par_annee = TRUE)), ADM_E[!ADM_E$parametre %in% "par_annee", ])) &&
    prog(admission(list(donnees = list()), inconnu)) &&
    prog(tryCatch(tablexp:::controler_admission_ponderation(RECETTE, list(etapes = list()), P), error = function(e) e))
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
