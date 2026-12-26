# -----------------------------------------------------------------------------
#  tests/unitaires/test_deces_masque.R : décès, ou observation qui le suit,
#  portés par une ligne écartée pour un autre motif (issue #630 ;
#  spécification d'actuary-approfondi,
#  docs/recherche/2026-12-25-b74-specification-actuary.md, § 1, § 2, § 3.3 et
#  § 5 ; ADR 0016, annotation du 25/12/2026 ; M1215 à M1217, M1222)
#
#  Recette des lignes, puis recette des stocks successifs. Objets éprouvés, par construire_table() et
#  rejouer_fiche() : tete_observee_apres_deces sur les lignes relues, phrase
#  du refus et details$lignes_relues, avertissement deces_sans_date_utilisable.
#  Garde de réintégration : test_importance_exclusions.R, T5 (unité tête) ; ici,
#  son absence en unité contrat.
#  Attendus : valeurs calculées à la main (décès, jours, numéros de ligne).
# -----------------------------------------------------------------------------

D <- as.Date
TOD <- "tete_observee_apres_deces"
ROLES <- c(id_contrat = "contrat", id_tete = "tete", date_naissance = "naissance", date_entree = "entree",
           date_sortie = "sortie", cause_sortie = "cause", segment = "segment", annee_naissance = "an", sexe = "sexe")
# A : décès de T1 le 01/03/2021 ; B : second contrat de T1 ; C : T2 en cours.
BASE <- data.frame(contrat = c("A", "B", "C"), tete = c("T1", "T1", "T2"),
                   naissance = D(c("1950-05-05", "1950-05-05", "1960-01-01")), entree = D("2019-01-01"),
                   sortie = D(c("2021-03-01", NA, NA)), cause = c("deces", "en_cours", "en_cours"), segment = "a",
                   an = c(1950L, 1950L, 1960L), sexe = "H", stringsAsFactors = FALSE)
# BASE dont la ligne i reçoit les valeurs nommées de `...`.
modif <- function(i, ..., d = BASE) { l <- list(...); for (n in names(l)) d[[n]][i] <- l[[n]]; d }
l1 <- function(...) modif(1L, ...)
l2 <- function(...) modif(2L, ...)
plus <- function(d, ...) rbind(d, modif(1L, ...)[1L, ])   # ligne de plus, modèle : ligne 1
plan <- function(exclusions, transition = c("vivant", "deces"))
  list(transition = list(depart = transition[1L], arrivee = transition[2L]),
       periode = list(debut = D("2020-01-01"), fin = D("2022-12-31")), delai_declaration = 0, segmentation = "segment",
       validite_usage = list(date_certification = D(character(0)), echeance_validite = D(character(0)),
                             usage_declare = character(0)),
       etapes = list(donnees = list(exclusions = exclusions), exposition = list(convention = "plus_fine", par_annee = FALSE)))
attrape <- function(expr) tryCatch(expr, refus_tablexp = function(r) r)
# « refus <lignes marquées> (<lignes relues>) » si le seul motif refusé est
# tete_observee_apres_deces ; sinon « <événements>, <jours> », puis
# « ; D3 = n » si deces_sans_date_utilisable est émis.
issue <- function(x) {
  cite <- function(v) paste(v, collapse = ", ")
  if (inherits(x, "refus_tablexp"))
    return(if (identical(names(x$details$lignes), TOD))
             sprintf("refus %s (%s)", cite(x$details$lignes[[TOD]]), cite(x$details$lignes_relues))
           else paste("refus", x$motif, cite(names(x$details$lignes))))
  e <- x$etapes$exposition$resultat$exposition
  a <- x$avertissements[x$avertissements$code == "deces_sans_date_utilisable", ]
  paste0(sum(e$evenements), ", ", sum(e$exposition_jours), if (nrow(a)) paste(" ; D3 =", a$nombre))
}
RACHAT <- c("en_cours", "rachat")
SEG <- "segment_manquant"
SEG_L1 <- l1(segment = NA)
E_RACHAT <- list(contrat = "E", sortie = D("2020-07-01"), cause = "rachat")
# Jours : 1 096 (période), 425 (jusqu'au 01/03/2021), 182 (jusqu'au
# 01/07/2020). Cas : nom, données, exclusions, attendu, transition (décès).
CAS <- list(
  list("L1", l1(contrat = NA), "id_contrat_manquant", "refus 2 (1)"),
  list("L2", l1(naissance = D(NA)), "naissance_manquante", "refus 2 (1)"),
  list("L3", l1(entree = D(NA)), "entree_manquante", "refus 2 (1)"),
  list("L4", l1(sexe = NA), "sexe_manquant", "refus 2 (1)"),
  list("L5", l1(sexe = "Z"), "sexe_hors_modalites", "refus 2 (1)"),
  list("L6", SEG_L1, SEG, "refus 2 (1)"),
  list("L7", l1(an = 1951L), "annee_naissance_incoherente", "refus 2 (1)"),
  list("L8", l1(naissance = D("1850-01-01"), an = 1850L), "age_aberrant", "refus 2 (1)"),
  list("L9", l1(naissance = D("2020-05-05"), an = 2020L), "naissance_apres_entree", "refus 2 (1)"),
  list("L10", BASE[c(1L, 1:3), ], "contrat_duplique", "refus 3 (1, 2)"),
  list("L11", l1(segment = NA, an = 1951L), c(SEG, "annee_naissance_incoherente"), "refus 2 (1)"),
  list("L12", l1(segment = NA, sortie = D(NA)), c(SEG, "sortie_manquante"), "0, 2192 ; D3 = 1"),
  list("L13", l1(sortie = D(NA)), "sortie_manquante", "0, 2192 ; D3 = 1"),
  list("L14", l1(entree = D("2021-06-01")), "sortie_avant_entree", "0, 2192 ; D3 = 1"),
  list("L15, cause absente", l1(cause = NA), "cause_manquante", "0, 2192"),
  list("L15, cause DECES", l1(cause = "DECES"), "cause_hors_modalites", "0, 2192"),
  list("L15, tête absente", l1(tete = NA), "id_tete_manquant", "0, 2192"),
  list("L16", SEG_L1, c(SEG, TOD), "0, 1096"),
  list("D1-1, segment", l2(segment = NA), SEG, "refus 1 (2)"),
  list("D1-1, contrat", l2(contrat = NA), "id_contrat_manquant", "refus 1 (2)"),
  list("D1-1, entrée", l2(entree = D(NA)), "entree_manquante", "refus 1 (2)"),
  list("D1-2, cause absente", l2(cause = NA, sortie = D("2022-06-30")), "cause_manquante", "refus 1 (2)"),
  list("D1-2, cause RACHAT", l2(cause = "RACHAT", sortie = D("2022-06-30")), "cause_hors_modalites", "refus 1 (2)"),
  list("D1-3", l2(cause = NA, sortie = D("2021-02-01")), "cause_manquante", "1, 1521"),
  list("D1-4", l2(sortie = D("2022-06-30")), "en_cours_avant_fin", "refus 1 (2)"),
  list("D1-5", l2(sortie = D("2021-02-01")), "en_cours_avant_fin", "1, 1521"),
  list("D1-6", l2(cause = "rachat"), "sortie_manquante", "1, 1521"),
  list("D1-7", l2(cause = "rachat", entree = D("2021-06-01")), "sortie_manquante", "refus 1 (2)"),
  list("D1-8", l2(cause = "rachat", sortie = D("2018-06-30")), "sortie_avant_entree", "1, 1521"),
  list("D1-9, sortie avant l'entrée, après le décès",
       l2(cause = "rachat", entree = D("2022-12-01"), sortie = D("2022-06-30")), "sortie_avant_entree", "1, 1521"),
  list("B1", l1(segment = NA, sortie = D("2022-12-31")), SEG, "refus 2 (1)"),
  list("B2", l1(segment = NA, sortie = D("2023-01-01")), SEG, "0, 2192"),
  list("B3", modif(2L, cause = "rachat", sortie = D("2021-03-01"), d = SEG_L1), SEG, "0, 1521"),
  list("B4", modif(2L, cause = "rachat", sortie = D("2021-03-02"), d = SEG_L1), SEG, "refus 2 (1)"),
  list("B5, décès conservé à la borne", do.call(plus, c(list(modif(2L, segment = NA, d = l1(sortie = D("2023-01-01")))), E_RACHAT)),
       SEG, "0, 2192"),
  list("B6, en cours, sortie et décès le dernier jour",
       modif(2L, segment = NA, sortie = D("2022-12-31"), d = l1(sortie = D("2022-12-31"))), SEG, "refus 1 (2)"),
  list("M1", do.call(plus, c(list(modif(2L, segment = NA, d = SEG_L1)), E_RACHAT)), SEG, "0, 1278"),
  list("M2", plus(BASE, contrat = "B"), "contrat_duplique", "1, 1521"),
  list("M3, contrat A sur deux têtes",
       modif(2L, tete = "T2", naissance = D("1960-01-01"), an = 1960L, sortie = D("2020-05-01"), d = BASE[c(1L, 1:3), ]),
       "contrat_duplique", "refus 3, 4 (1, 2)"),
  list("M4, deux lignes sans contrat", modif(2:3, contrat = NA, d = BASE[c(1L, 1:3), ]), "id_contrat_manquant", "refus 1 (3)"),
  list("R1r", SEG_L1, SEG, "refus 2 (1)", RACHAT),
  list("R1r, tête exclue", SEG_L1, c(SEG, TOD), "0, 1096", RACHAT),
  list("R2r", l1(sortie = D(NA)), "sortie_manquante", "0, 2192 ; D3 = 1", RACHAT),
  list("W1", plus(l1(sortie = D(NA)), contrat = "E")[-2L, ], "sortie_manquante", "1, 1521"),
  list("W2", l1(sortie = D(NA))[-2L, ], "sortie_manquante", "0, 1096"),
  # Décès daté du jour de l'entrée : date utilisable (§ 1.2 ; M1217), refus ;
  # dans les trois cas suivants, E, conservée, finit avant le décès daté :
  # ni refus, ni avertissement (§ 3.3, conditions 1 et 2).
  list("L6, décès le jour de l'entrée", l1(segment = NA, entree = D("2021-03-01")), SEG, "refus 2 (1)"),
  list("W3, décès le jour de l'entrée",
       do.call(plus, c(list(l1(segment = NA, entree = D("2021-03-01"))[-2L, ]), E_RACHAT)), SEG, "0, 1278"),
  list("W4, décès daté, entrée absente", do.call(plus, c(list(l1(entree = D(NA))[-2L, ]), E_RACHAT)),
       "entree_manquante", "0, 1278"),
  list("W5, décès daté sur une ligne exclue, décès sans date sur une autre",
       do.call(plus, c(list(modif(2L, cause = "deces", d = SEG_L1)), E_RACHAT)), c(SEG, "sortie_manquante"), "0, 1278"))
for (k in CAS)
  verifier(sprintf("#630 %s, exclusion %s (valeur calculée à la main) : %s", k[[1L]], paste(k[[3L]], collapse = ", "), k[[4L]]), {
    lu <- issue(attrape(construire_table(k[[2L]], ROLES, plan(k[[3L]], if (length(k) > 4L) k[[5L]] else c("vivant", "deces")))))
    if (identical(lu, k[[4L]])) TRUE else lu
  })

# --- refus : phrase, détails, rejeu ----------------------------------------------

X6 <- attrape(construire_table(SEG_L1, ROLES, plan(SEG)))
PHRASE <- paste(" Pour « tete_observee_apres_deces », le décès, ou l'observation qui le suit, est porté aussi par des lignes qui",
                "ont un autre motif, ou dont le contrat en a un : %s. Les exclure pour cet autre motif ne lève pas",
                "l'incohérence : corriger les données à la source, ou exclure aussi « tete_observee_apres_deces », ce qui",
                "écarte les autres lignes de ces têtes ; si la transition étudiée est le décès, celui-ci n'est alors pas compté.")
verifier("#630 refus (texte de la spécification, § 1.7, fin amendée par actuary) : message complet ; details, lignes_relues en integer", {
  identical(conditionMessage(X6), paste0(
    "Lignes invalides, sans règle d'exclusion déclarée pour leur motif (E2.7) : « tete_observee_apres_deces » : 1 ligne(s), ",
    "premières lignes 2. Total : 1 ligne(s) distincte(s).", sprintf(PHRASE, "1 ligne(s), premières lignes 1"))) &&
    identical(X6$module, "donnees") && identical(X6$motif, "ligne_invalide") &&
    identical(X6$details, list(decompte = c(tete_observee_apres_deces = 1L), premieres_lignes = list(tete_observee_apres_deces = 2L),
                               lignes = list(tete_observee_apres_deces = 2L), total_lignes = 1L, lignes_relues = 1L))
})
verifier("#630 refus, 12 lignes relues (valeur écrite à la main) : dix numéros cités, « et suivantes », tous dans details", {
  x <- attrape(construire_table(BASE[c(rep(1L, 12L), 2:3), ], ROLES, plan("contrat_duplique")))
  endsWith(conditionMessage(x), sprintf(PHRASE, "12 ligne(s), premières lignes 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 et suivantes")) &&
    identical(x$details$lignes_relues, 1:12)
})
# T1 : ligne 1, décès sans segment ; lignes 2 et 4, en cours, segments b et a.
verifier("#630 refus (spécification, § 1.7) : la phrase des lignes relues suit l'orientation des têtes à plusieurs segments et termine le message", {
  x <- attrape(construire_table(plus(modif(2L, segment = "b", d = SEG_L1), contrat = "E", sortie = D(NA), cause = "en_cours"),
                                ROLES, plan(SEG)))
  orientation <- tablexp:::texte_moteur(tablexp:::ORIENTATION_SEGMENTS_MULTIPLES[["tete_segment_incoherent"]])
  identical(x$details$lignes, list(tete_segment_incoherent = c(2L, 4L), tete_observee_apres_deces = c(2L, 4L))) &&
    endsWith(conditionMessage(x), paste0("Total : 2 ligne(s) distincte(s).", orientation,
                                         sprintf(PHRASE, "1 ligne(s), premières lignes 1")))
})
verifier("#630 lignes_relues absent, message sans la phrase (valeur écrite à la main) : incohérence entre lignes propres ; motif de tête déclaré, autre motif non déclaré", {
  sans <- function(x) inherits(x, "refus_tablexp") && !("lignes_relues" %in% names(x$details)) &&
    !grepl("Pour « tete", conditionMessage(x), fixed = TRUE)
  sans(attrape(construire_table(BASE, ROLES, plan(character(0))))) && sans(attrape(construire_table(SEG_L1, ROLES, plan(TOD))))
})
verifier("#630 rejouer_fiche(), fiche au plan sans la règle de tête (identité exacte) : même refus que construire_table()", {
  f <- construire_table(SEG_L1, ROLES, plan(c(SEG, TOD)))$fiche
  f$plan$etapes$donnees$exclusions <- SEG
  x <- attrape(rejouer_fiche(SEG_L1, f))
  inherits(x, "refus_tablexp") && identical(unclass(x)[c("message", "module", "motif", "details")],
                                            unclass(X6)[c("message", "module", "motif", "details")])
})

# --- lignes écartées, avertissement -------------------------------------------------

verifier("#630 L16 (valeur calculée à la main) : une ligne par règle, la ligne relue sous son seul motif ; lignes_relues hors du résultat et des diagnostics", {
  e <- construire_table(SEG_L1, ROLES, plan(c(SEG, TOD)))$etapes$donnees
  identical(e$resultat$lignes_exclues, list(segment_manquant = 1L, tete_observee_apres_deces = 2L)) &&
    !any(grepl("relues", c(names(e$resultat), names(e$diagnostics))))
})
verifier("#630 deces_sans_date_utilisable (texte d'actuary) : message complet, le même sous le décès et sous le rachat, une tête, douze lignes en cause ; sans rôle id_tete, aucun avertissement", {
  d <- rbind(l1(sortie = D(NA))[rep(1L, 12L), ], BASE[2:3, ])
  d$contrat <- LETTERS[1:14]
  a <- function(r, ...) { v <- construire_table(d, r, plan("sortie_manquante", ...))$avertissements
                          v[v$code == "deces_sans_date_utilisable", c("message", "nombre")] }
  attendu <- paste(
    "Relevé : 1 tête(s) dont une ligne écartée déclare le décès sans date utilisable (date de sortie absente, ou",
    "antérieure à la date d'entrée), et dont d'autres lignes sont conservées ; premières lignes en cause : 1, 2, 3, 4,",
    "5, 6, 7, 8, 9, 10 et suivantes. La date du décès n'étant pas connue, ces autres lignes comptent comme si la",
    "personne vivait : l'exposition peut être trop longue et, si la transition étudiée est le décès, celui-ci n'est pas",
    "compté. Les taux peuvent donc être sous-estimés. Rechercher la date du décès à la source.")
  !nrow(a(ROLES[names(ROLES) != "id_tete"])) &&
    all(vapply(list(a(ROLES), a(ROLES, RACHAT)), function(x) identical(x$nombre, 1L) && identical(x$message, attendu), NA))
})

# Unité contrat : aucune garde de réintégration. Ligne 2 (T1, en cours, sans
# segment) prise seule : 1 096 jours retirés, dont ceux qui suivent le décès
# déclaré par la ligne 1 ; conservée : T2, 1 096 jours.
verifier("#630 importance_exclusions sous le rachat, id_tete déclaré (valeur calculée à la main) : aucune garde, 1 096 jours conservés et 1 096 retirés, 0 événement, décomptes de têtes NA ; statuts non complétés", {
  p <- plan(c(SEG, TOD), RACHAT); p$etapes$importance_exclusions <- list(niveau = 0.95)
  x <- construire_table(l2(segment = NA), ROLES, p); i <- x$etapes$importance_exclusions
  r <- i$resultat$retraits
  s <- r[r$ensemble == SEG & r$niveau == "A", ]
  identical(issue(x), "0, 1096") &&
    identical(x$etapes$donnees$resultat$lignes_exclues, list(segment_manquant = 2L, tete_observee_apres_deces = 1L)) &&
    identical(s$etat, "produite") && identical(s$evenements_retires, 0L) && s$exposition_jours_retiree == 1096 &&
    all(is.na(r[c("tetes_touchees", "tetes_indeterminees", "lignes_indeterminees")])) &&
    identical(i$parametres$statuts, tablexp:::selon_etat_de(tablexp:::STATUTS_IMPORTANCE_PAR_ETAT_DE, "contrat"))
})

# --- sans ligne porteuse d'un motif de ligne --------------------------------------------

verifier("#630 sans motif de ligne (identité exacte) : motifs identical() à ceux de l'évaluation qui ne relit rien (lignes_tete = toutes les lignes), lignes_relues vide", {
  p <- tablexp:::valeurs_parametres_donnees(plan(SEG)$transition, plan(SEG)$periode, 0)
  ev <- function(d, ...) tablexp:::evaluer_motifs(d, ROLES, p$debut, p$fin, p$borne, "segment", "tete", ...)
  all(vapply(list(BASE, BASE[-2L, ], l2(cause = "rachat", sortie = D("2021-03-01")), l1(sortie = D("2023-01-01"))), function(d)
    identical(ev(d), ev(d, lignes_tete = seq_len(nrow(d)))) && identical(ev(d)$lignes_relues, integer(0)), NA)) &&
    identical(ev(BASE)$motifs[[TOD]], 1:2)
})

# --- stocks successifs à deux identifiants (spécification, § 2 et § 5.2) -----------------

GI <- D(c("2019-12-31", "2020-12-31", "2021-12-31", "2022-12-31"))
ROLES_ST <- c(ROLES[c("id_contrat", "id_tete", "date_naissance", "date_sortie", "cause_sortie", "segment",
                      "annee_naissance", "sexe")], type_ligne = "type", date_inventaire = "inv")
# Lignes d'inventaire (dates `inv`) puis, si `sortie` est donnée, une ligne d'événement.
bloc <- function(contrat, tete, inv = D(character(0)), sortie = NULL, cause = "deces") {
  k <- length(inv); e <- length(sortie); t1 <- tete == "T1"
  data.frame(contrat = contrat, tete = tete, type = rep(c("inventaire", "evenement"), c(k, e)), inv = c(inv, D(rep(NA, e))),
             naissance = D(if (t1) "1950-05-05" else "1960-01-01"), sortie = D(c(rep(NA, k), sortie)),
             cause = c(rep(NA, k), rep(cause, e)), segment = "a", an = if (t1) 1950L else 1960L, sexe = "H",
             stringsAsFactors = FALSE)
}
# Lignes 1 à 3 : contrat A de T1, décès le 01/03/2021 ; 4 à 7 : contrat B de T1 ; 8 à 11 : contrat C de T2.
ST <- rbind(bloc("A", "T1", GI[1:2], "2021-03-01"), bloc("B", "T1", GI), bloc("C", "T2", GI))
m <- function(i, ..., d = ST) modif(i, ..., d = d)
plan_st <- function(exclusions, transition = c("vivant", "deces")) {
  p <- plan(exclusions, transition)
  p$inventaires <- GI
  p$etapes$exposition$entree_entre_inventaires <- "milieu"
  p
}
# B vu à deux inventaires, puis ligne 6 modifiée (sans ligne 7 ; C : lignes 7 à 10).
b6 <- function(...) m(6L, ...)[-7L, ]
evt6 <- function(sortie, cause, ...) b6(type = "evenement", inv = D(NA), sortie = D(sortie), cause = cause, ...)
IAS <- "inventaire_avec_sortie"
SNR <- "sortie_non_renseignee"
PAE <- "presence_apres_evenement"
MASQUE <- "refus 4, 5, 6, 7 (3)"
B_CLOS <- bloc("B", "T1", GI[1:3], "2021-03-01")   # décès, puis inventaire du 31/12/2021
# A inventorié après son décès (lignes 1 à 5), dont la ligne de décès (5) porte la tête `tete` ; B (6 à 8) retenu.
a5 <- function(tete) modif(5L, tete = tete, d = rbind(bloc("A", "T1", GI, "2021-03-01"), bloc("B", "T1", GI[1:2], "2021-03-01"), ST[8:11, ]))
UTI <- "unite_tete_incoherente"
# Jours : comme plus haut (1 096, 425, 182).
CAS_ST <- list(
  list("S0", ST, character(0), "refus 1, 2, 3, 4, 5, 6, 7 ()"),
  list("S1, segment", m(3L, segment = NA), SEG, MASQUE),
  list("S1, naissance", m(3L, naissance = D(NA)), "naissance_manquante", MASQUE),
  list("S1, date d'inventaire", m(3L, inv = GI[3L]), "evenement_avec_date_inventaire", MASQUE),
  list("S1, naissance après la sortie", m(3L, naissance = D("2021-06-01"), an = 2021L), "naissance_apres_sortie", MASQUE),
  list("S1, type absent", m(3L, type = NA), "type_ligne_manquant", MASQUE),
  list("S1, type evt", m(3L, type = "evt"), "type_ligne_hors_modalites", MASQUE),
  list("S2, décès sur une ligne de propagation", m(1L, segment = NA), SEG, MASQUE),
  list("S3", m(3L, type = "inventaire", inv = GI[3L]), IAS, MASQUE),
  list("S4", m(3L, contrat = NA), c("id_contrat_manquant", SNR), MASQUE),
  list("S5, segment", m(2L, segment = "b"), "unite_segment_incoherent", MASQUE),
  list("S5, naissance", m(2L, naissance = D("1951-05-05"), an = 1951L), "unite_naissance_incoherente", MASQUE),
  list("S6, rachat en plus", rbind(ST, bloc("A", "T1", sortie = "2021-06-01", cause = "rachat")), "evenements_multiples", MASQUE),
  list("S6, second décès, plus tardif", rbind(ST, bloc("A", "T1", sortie = "2021-06-01")), "evenements_multiples", MASQUE),
  list("S6, inventaire en plus", rbind(ST, bloc("A", "T1", GI[3L])), PAE, MASQUE),
  list("S7", m(1:2, tete = "T9"), "unite_tete_incoherente", MASQUE),
  list("S8", m(3L, sortie = D(NA)), "sortie_manquante", "0, 2192 ; D3 = 1"),
  list("S8, rachat", m(3L, sortie = D(NA)), "sortie_manquante", "0, 2192 ; D3 = 1", RACHAT),
  list("S8, ligne d'inventaire", m(3L, type = "inventaire", inv = GI[3L], sortie = D(NA)), IAS, "0, 2192 ; D3 = 1"),
  list("S8, décès daté sur un autre contrat", rbind(m(3L, sortie = D(NA))[-(4:7), ], bloc("E", "T1", GI[1:2], "2021-03-01")),
       "sortie_manquante", "1, 1521"),
  list("S8, aucun autre contrat", m(3L, sortie = D(NA))[-(4:7), ], "sortie_manquante", "0, 1096"),
  list("S9, cause absente", m(3L, cause = NA), "cause_manquante", "0, 2192"),
  list("S9, cause en_cours", m(3L, cause = "en_cours"), "cause_en_cours", "0, 2192"),
  list("S9, tête absente", m(3L, tete = NA), "id_tete_manquant", "0, 2192"),
  list("S10", m(3L, segment = NA), c(SEG, TOD), "0, 1096"),
  list("S11", m(4L, segment = NA), SEG, "refus 1, 2, 3 (6, 7)"),
  list("S12", m(7L, inv = D("2023-06-30")), "inventaire_hors_grille", "refus 1, 2, 3 (6, 7)"),
  list("S13", ST[-(6:7), ], SNR, "1, 1521"),
  list("S14", rbind(ST[1:3, ], B_CLOS, ST[8:11, ]), PAE, "1, 1521"),
  list("S15", rbind(bloc("A", "T1", GI[1L], "2020-07-01", "rachat"), B_CLOS, ST[8:11, ]), PAE, "0, 1278"),
  # Groupe par (tête, contrat) : le décès d'une autre tête, ou sans tête, ne fait pas taire le contrat.
  list("S19, décès sans tête", a5(NA), "id_tete_manquant", "refus 6, 7, 8 (3, 4)"),
  list("S19, tête exclue", a5(NA), c("id_tete_manquant", TOD), "0, 1096"),
  list("S20, décès sous T9", a5("T9"), c(PAE, UTI), "refus 6, 7, 8 (3, 4)"),
  list("S20, tête exclue", a5("T9"), c(PAE, UTI, TOD), "0, 1096"),
  list("S16", m(3L, segment = NA), SEG, MASQUE, RACHAT),
  list("S17, id_tete seul", m(3L, segment = NA)[-(4:7), ], SEG, "0, 1096", NULL, "id_contrat"),
  list("S17, id_contrat seul", m(3L, segment = NA), SEG, "0, 2192", NULL, "id_tete"),
  # Motifs marqués « hypothèse » au § 2.4 et motifs mesurés sans cas S.
  list("sexe absent", m(3L, sexe = NA), "sexe_manquant", MASQUE),
  list("sexe Z", m(3L, sexe = "Z"), "sexe_hors_modalites", MASQUE),
  list("année de naissance", m(3L, an = 1951L), "annee_naissance_incoherente", MASQUE),
  list("âge aberrant", m(3L, naissance = D("1850-01-01"), an = 1850L), "age_aberrant", MASQUE),
  list("naissance après l'inventaire", m(2L, naissance = D("2021-01-01"), an = 2021L), "naissance_apres_inventaire", MASQUE),
  list("inventaire sans date, contrat du décès", m(2L, inv = D(NA)), "inventaire_sans_date", MASQUE),
  list("inventaire sans date, autre contrat", b6(inv = D(NA)), "inventaire_sans_date", "1, 1521"),
  list("cause DECES", m(3L, cause = "DECES"), "cause_hors_modalites", "0, 2192"),
  list("deux sexes", m(2L, sexe = "F"), "unite_sexe_incoherent", MASQUE),
  list("décès après une absence", ST[-2L, ], "evenement_apres_absence", "refus 3, 4, 5, 6 (2)"),
  list("présence interrompue", rbind(bloc("A", "T1", GI[c(1L, 3L)], "2022-02-01"), ST[-(1:3), ]), "presence_interrompue", MASQUE),
  list("inventaire dupliqué, contrat du décès", rbind(ST, ST[2L, ]), "inventaire_duplique", MASQUE),
  list("inventaire dupliqué, autre contrat", rbind(ST, ST[7L, ]), "inventaire_duplique", "refus 1, 2, 3 (6, 7, 12)"),
  # Lecture d'une ligne relue (§ 2.2) : présence, puis événement.
  list("présence, type absent", b6(type = NA), "type_ligne_manquant", "1, 1521"),
  list("présence, sortie antérieure au décès", b6(sortie = D("2021-02-01")), IAS, "1, 1521"),
  list("présence, cause rachat sans date", b6(cause = "rachat"), IAS, "1, 1521"),
  list("présence, cause en_cours", b6(cause = "en_cours"), IAS, "refus 1, 2, 3 (6)"),
  list("événement, sur une ligne d'inventaire", b6(sortie = D("2021-06-01"), cause = "rachat"), IAS, "refus 1, 2, 3 (6)"),
  list("événement, cause absente", evt6("2021-06-01", NA), "cause_manquante", "refus 1, 2, 3 (6)"),
  list("événement, cause RACHAT", evt6("2021-06-01", "RACHAT"), "cause_hors_modalites", "refus 1, 2, 3 (6)"),
  list("événement, cause en_cours", evt6("2021-06-01", "en_cours"), "cause_en_cours", "refus 1, 2, 3 (6)"),
  # Comparaisons : jour du décès, lendemain, borne (01/01/2023) ; deux faits relus (M1222).
  list("rachat relu le jour du décès", evt6("2021-03-01", "rachat", segment = NA), SEG, "1, 1521"),
  list("rachat relu le lendemain", evt6("2021-03-02", "rachat", segment = NA), SEG, "refus 1, 2, 3 (6)"),
  list("rachat retenu le jour du décès relu", modif(3L, segment = NA, d = evt6("2021-03-01", "rachat")), SEG, "0, 1521"),
  list("rachat retenu le lendemain", modif(3L, segment = NA, d = evt6("2021-03-02", "rachat")), SEG, "refus 4, 5, 6 (3)"),
  list("présence retenue le jour du décès relu", m(3L, sortie = GI[4L], segment = NA), SEG, MASQUE),
  list("présence relue le jour du décès", rbind(bloc("A", "T1", GI[1:3], "2022-12-31"), modif(4L, segment = NA, d = ST[4:7, ]), ST[8:11, ]),
       SEG, "refus 1, 2, 3, 4 (8)"),
  list("décès relu à la borne", rbind(m(3L, sortie = D("2023-01-01"), segment = NA), bloc("B", "T1", sortie = "2023-06-01", cause = "rachat")),
       SEG, "0, 2192"),
  list("décès retenu à la borne", rbind(bloc("A", "T1", GI, "2023-01-01"), m(7L, segment = NA)[4:11, ],
                                        bloc("B", "T1", sortie = "2023-06-01", cause = "rachat")), SEG, "0, 2192"),
  list("deux faits relus", rbind(m(c(3L, 7L), segment = NA), bloc("E", "T1", GI[1L], "2020-07-01", "rachat")), SEG, "0, 1278"),
  # Sans motif de ligne ni de contrat : rien n'est relu.
  list("base propre, un contrat", ST[-(4:7), ], character(0), "1, 1521"),
  list("base propre, rachat le jour du décès", evt6("2021-03-01", "rachat"), character(0), "1, 1521"))
for (k in CAS_ST)
  verifier(sprintf("#630 stocks, %s, exclusion %s (valeur calculée à la main) : %s", k[[1L]], paste(k[[3L]], collapse = ", "), k[[4L]]), {
    roles <- if (length(k) > 5L) ROLES_ST[names(ROLES_ST) != k[[6L]]] else ROLES_ST
    lu <- issue(attrape(construire_table(k[[2L]], roles, plan_st(k[[3L]], if (length(k) > 4L && length(k[[5L]])) k[[5L]] else c("vivant", "deces")))))
    if (identical(lu, k[[4L]])) TRUE else lu
  })

verifier("#630 stocks, faits_lignes_stocks() (valeur écrite à la main) : décès lu sous tout type ; présence d'une ligne d'inventaire datée, sans sortie, de cause absente ou en_cours ; événement sous toute cause", {
  f <- tablexp:::faits_lignes_stocks(
    inv = c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE), dinv = c(1, 1, 1, 1, NA, 1, NA, NA, NA),
    sor = c(NA, NA, NA, 5, NA, 5, 5, NA, 5), cause = c(NA, "en_cours", "deces", NA, NA, "deces", NA, "deces", "rachat"))
  identical(f, list(deces = c(Inf, Inf, Inf, Inf, Inf, 5, Inf, Inf, Inf),
                    presence = c(1, 1, -Inf, -Inf, -Inf, -Inf, -Inf, -Inf, -Inf),
                    evenement = c(-Inf, -Inf, -Inf, 5, -Inf, 5, 5, -Inf, 5)))
})
verifier("#630 stocks, refus (valeur écrite à la main) : même phrase, lignes_relues en integer ; même refus par rejouer_fiche() ; sans ligne relue, ni phrase ni élément", {
  d <- m(3L, segment = NA)
  x <- attrape(construire_table(d, ROLES_ST, plan_st(SEG)))
  f <- construire_table(d, ROLES_ST, plan_st(c(SEG, TOD)))$fiche
  f$plan$etapes$donnees$exclusions <- SEG
  y <- attrape(rejouer_fiche(d, f)); z <- attrape(construire_table(ST, ROLES_ST, plan_st(character(0))))
  champs <- c("message", "module", "motif", "details")
  identical(conditionMessage(x), paste0(
    "Lignes invalides, sans règle d'exclusion déclarée pour leur motif (E2.7) : « tete_observee_apres_deces » : 4 ligne(s), ",
    "premières lignes 4, 5, 6, 7. Total : 4 ligne(s) distincte(s).", sprintf(PHRASE, "1 ligne(s), premières lignes 3"))) &&
    identical(x$details$lignes_relues, 3L) && inherits(y, "refus_tablexp") && identical(unclass(y)[champs], unclass(x)[champs]) &&
    !("lignes_relues" %in% names(z$details)) && !grepl("Pour « tete", conditionMessage(z), fixed = TRUE)
})
verifier("#630 stocks, S10 (valeur calculée à la main ; identité exacte) : une ligne par règle de ligne, quatre par règle de tête ; exposition identical() à celle de la base privée de T1 ; lignes_relues hors du résultat et des diagnostics", {
  x <- construire_table(m(3L, segment = NA), ROLES_ST, plan_st(c(SEG, TOD)))
  e <- x$etapes$donnees
  identical(e$resultat$lignes_exclues, list(segment_manquant = 3L, tete_observee_apres_deces = 4:7)) &&
    identical(x$etapes$exposition$resultat, construire_table(ST[8:11, ], ROLES_ST, plan_st(character(0)))$etapes$exposition$resultat) &&
    !any(grepl("relues", c(names(e$resultat), names(e$diagnostics), names(e$diagnostics$releves))))
})
verifier("#630 stocks, avertissement (texte d'actuary) : lignes en cause et message, une tête, deux contrats sans date", {
  d <- rbind(m(3L, sortie = D(NA)), bloc("E", "T1", GI[1L], NA))
  v <- construire_table(d, ROLES_ST, plan_st("sortie_manquante"))$avertissements
  v <- v[v$code == "deces_sans_date_utilisable", ]
  identical(v$nombre, 1L) && grepl("premières lignes en cause : 3, 13. La date du décès n'étant pas connue", v$message, fixed = TRUE)
})
# Lignes : T1, décès sans date (A), en cours (B, E : un chevauchement) ; T3, à
# deux segments ; T4, sortie avant la période. Stocks : A, décès sans date,
# écarté avec ses inventaires ; T3, présente depuis le deuxième inventaire.
verifier("#630 place de deces_sans_date_utilisable (valeur écrite à la main ; spécification, § 3.3) : après les avertissements d'exclusion et de propagation, avant les relevés, sous les deux recettes", {
  codes <- function(x) {
    a <- x$avertissements$code[x$avertissements$etape == "donnees"]
    a[!startsWith(a, "periode_")]
  }
  autre <- function(contrat, tete, ...) modif(1L, contrat = contrat, tete = tete, ..., d = BASE[3L, ])
  l <- rbind(l1(sortie = D(NA)), modif(1L, contrat = "E", d = BASE[2L, ]), autre("F", "T3"), autre("G", "T3", segment = "b"),
             autre("H", "T4", sortie = D("2019-06-30"), cause = "rachat"))
  s <- rbind(m(3L, sortie = D(NA)), bloc("E", "T3", GI[2:4]))
  a <- codes(construire_table(l, ROLES, plan(c("sortie_manquante", "tete_segment_incoherent"))))
  b <- codes(construire_table(s, ROLES_ST, plan_st("sortie_manquante")))
  if (identical(a, c("role_non_employe", "exclusion", "exclusion", "exclusion_segments_multiples", "deces_sans_date_utilisable",
                     "chevauchements", "fenetres_vides")) &&
      identical(b, c("role_non_employe", "exclusion", "unites_exclues_par_propagation", "deces_sans_date_utilisable",
                     "entrees_entre_inventaires"))) TRUE
  else paste(paste(a, collapse = ", "), "|", paste(b, collapse = ", "))
})
