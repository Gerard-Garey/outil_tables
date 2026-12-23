# -----------------------------------------------------------------------------
#  tests/unitaires/test_motifs_non_evalues.R : règle d'exclusion d'un motif
#  non évalué dans la configuration (issue #404 ; spécification
#  d'actuary-approfondi, commentaire 7406006123 ; périmètre (A), M698)
#
#  Objets éprouvés : CONDITIONS_EVALUATION_MOTIFS, motifs_non_evalues()
#  (R/donnees.R), gardes des trois évaluateurs (evaluer_motifs(),
#  evaluer_motifs_agregats(), evaluer_motifs_stocks()) et avertissement
#  exclusion_motif_non_evalue de preparer_donnees().
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur écrite à la main : textes des avertissements (spécification,
#    § 3), décomptes des petits jeux écrits ici ;
#  - concordance : décompte > 0 si et seulement si le motif est absent de
#    motifs_non_evalues(), sur la grille des rôles facultatifs, des
#    segmentations et des transitions admises de chaque recette (§ 4, 3).
# -----------------------------------------------------------------------------

D <- as.Date
mne <- tablexp:::motifs_non_evalues
preparer <- tablexp:::preparer_donnees
valeurs <- tablexp:::valeurs_parametres_donnees
recette_de <- tablexp:::deduire_recette
CEM <- tablexp:::CONDITIONS_EVALUATION_MOTIFS
VD <- list(depart = "vivant", arrivee = "deces")
RA <- list(depart = "en_cours", arrivee = "rachat")
PER <- list(debut = D("2015-01-01"), fin = D("2024-12-31"))
TRANS <- list(deces = VD, rachat = RA)
LIG <- "lignes_dates_completes"
STO <- "stocks_successifs"
# Parties d'un ensemble (liste de vecteurs, vide compris).
parties <- function(x) unlist(lapply(0:length(x), function(k) combn(x, k, simplify = FALSE)), recursive = FALSE)
avert_de <- function(r, code) r$avertissements[r$avertissements$code == code, , drop = FALSE]
CAUSE_CONTRAT <- "transition du contrat, le segment y étant traité comme un attribut du contrat (E2.4)"
texte_avert <- function(motif, cause)
  sprintf(paste("Règle d'exclusion « %s » sans objet dans cette configuration, la règle n'écarte aucune ligne :",
                "motif non évalué, %s."), motif, cause)

# --- table des conditions --------------------------------------------------------

verifier("CONDITIONS_EVALUATION_MOTIFS (valeur écrite à la main) : codes sans doublon, tous motifs d'au moins une recette ; rôles requis du catalogue ; segmentation et etat_de dans leurs domaines", {
  roles_cat <- tablexp:::CATALOGUE_ROLES$role
  !anyDuplicated(CEM$motif) && all(CEM$motif %in% tablexp:::motifs_recettes()) &&
    all(unlist(CEM$roles) %in% roles_cat) &&
    all(is.na(CEM$segmentation) | CEM$segmentation %in% c("sexe", "segment")) &&
    all(is.na(CEM$etat_de) | CEM$etat_de %in% tablexp:::TRANSITIONS$etat_de)
})
# Contenu de la table, recopié à la main de la spécification
# (commentaire 7406006123, § 2), non dérivé du code : 16 motifs, rôles
# requis, variable de segmentation exigée, porteur de la transition requis ;
# #190 (avis de forme de B70, § 1.3) : 17e motif, unite_tete_incoherente, et
# rôles demandés en plus sous une recette (id_contrat pour les quatre tete_*
# sous les stocks) ; #626 (ADR 0027, point 4.1) : 18e à 20e motifs, ceux du
# montant, rôle montant seul requis.
CEM_SPECIFICATION <- data.frame(
  motif = c("id_contrat_manquant", "contrat_duplique", "id_tete_manquant", "sexe_manquant", "sexe_hors_modalites",
            "segment_manquant", "annee_naissance_incoherente", "annee_manquante", "annee_non_entiere",
            "annee_hors_periode", "tete_naissance_incoherente", "tete_observee_apres_deces", "tete_sexe_incoherent",
            "tete_segment_incoherent", "unite_sexe_incoherent", "unite_segment_incoherent", "unite_tete_incoherente",
            "montant_manquant", "montant_non_fini", "montant_non_positif"),
  roles = I(list("id_contrat", "id_contrat", "id_tete", "sexe", "sexe", "segment", "annee_naissance", "annee",
                 "annee", "annee", "id_tete", "id_tete", c("id_tete", "sexe"), c("id_tete", "segment"), "sexe",
                 "segment", c("id_tete", "id_contrat"), "montant", "montant", "montant")),
  segmentation = c(NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, "segment", NA, "segment", NA, NA, NA, NA),
  etat_de = c(NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, "tete", NA, NA, NA, NA, NA, NA),
  # #484 (ADR 0022, points 6.2 et 6.4 ; E2.7) : sexe_manquant seul n'est pas
  # évalué sous la voie B de la table unique, rôle sexe déclaré.
  sexe_table_unique = c(FALSE, FALSE, FALSE, TRUE, rep(FALSE, 16L)),
  recette = c(NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, "stocks_successifs", "stocks_successifs", "stocks_successifs",
              "stocks_successifs", NA, NA, NA, NA, NA, NA),
  roles_recette = I(list(character(0), character(0), character(0), character(0), character(0), character(0),
                         character(0), character(0), character(0), character(0), "id_contrat", "id_contrat",
                         "id_contrat", "id_contrat", character(0), character(0), character(0), character(0),
                         character(0), character(0))),
  stringsAsFactors = FALSE)
verifier("CONDITIONS_EVALUATION_MOTIFS = table de la spécification, § 2 (valeur écrite à la main, identical()) : motifs, rôles, segmentation, etat_de, sexe_table_unique (#484), recette et roles_recette (#190)",
         identical(CEM, CEM_SPECIFICATION))
verifier("motifs_non_evalues (valeur écrite à la main) : motif absent de la table toujours évalué ; tous évalués : character(0) nommé", {
  r <- mne(c("entree_manquante", "age_manquant"), c(date_entree = "e"), character(0), "tete", FALSE, LIG)
  identical(r, stats::setNames(character(0), character(0)))
})
verifier("motifs_non_evalues : condition qui lit un argument NULL (segmentation, etat_de, sexe_table_unique (#484) ou recette (#190)) : erreur de programmation, pas un refus ni une évaluation présumée", {
  e1 <- tryCatch({ mne("tete_segment_incoherent", c(id_tete = "t", segment = "g"), NULL, "tete", FALSE, LIG); NULL },
                 error = function(e) e)
  e2 <- tryCatch({ mne("tete_segment_incoherent", c(id_tete = "t", segment = "g"), "segment", NULL, FALSE, LIG); NULL },
                 error = function(e) e)
  e3 <- tryCatch({ mne("sexe_manquant", c(sexe = "s"), character(0), "tete", NULL, LIG); NULL },
                 error = function(e) e)
  e4 <- tryCatch({ mne("tete_sexe_incoherent", c(id_tete = "t", sexe = "s"), character(0), "tete", FALSE, NULL); NULL },
                 error = function(e) e)
  ok <- mne("sexe_manquant", c(sexe = "s"), NULL, NULL, FALSE, NULL)
  ok3 <- mne("sexe_hors_modalites", c(sexe = "s"), NULL, NULL, NULL, NULL)
  !is.null(e1) && !is.null(e2) && !is.null(e3) && !is.null(e4) && !inherits(e4, "refus_tablexp") && !inherits(e1, "refus_tablexp") && !inherits(e2, "refus_tablexp") &&
    !inherits(e3, "refus_tablexp") &&
    grepl("erreur de programmation", conditionMessage(e1), fixed = TRUE) &&
    grepl("erreur de programmation", conditionMessage(e2), fixed = TRUE) &&
    grepl("erreur de programmation", conditionMessage(e3), fixed = TRUE) &&
    grepl("erreur de programmation", conditionMessage(e4), fixed = TRUE) && !length(ok) && !length(ok3)
})
# Cause (4) (#484 ; ADR 0022, point 6.4 ; texte à viser par actuary).
CAUSE_REGROUPEE <- paste("rôle « sexe » employé par l'étape table_unique sous la population regroupée : les lignes sans",
                         "sexe sont gardées ; celles d'une tête ou d'une unité sans modalité valide sont restituées à part",
                         "dans la structure par sexe (sexe non renseigné), les autres prennent la seule modalité valide de",
                         "leur tête ou unité")
verifier("motifs_non_evalues, voie B (#484 ; valeur écrite à la main) : sexe_table_unique = TRUE, rôle sexe déclaré -> sexe_manquant seul non évalué, cause (4) ; sexe_hors_modalites, tete_sexe_incoherent et unite_sexe_incoherent évalués (réponse (f)) ; rôle sexe non déclaré -> cause (1) seule ; FALSE -> sexe_manquant évalué (mutation : cause (4) sans le rôle, ou motif hors de la condition)", {
  m <- c("sexe_manquant", "sexe_hors_modalites", "tete_sexe_incoherent", "unite_sexe_incoherent")
  r <- mne(m, c(sexe = "s", id_tete = "t"), character(0), "tete", TRUE, LIG)
  r0 <- mne(m, c(id_tete = "t"), character(0), "tete", TRUE, LIG)
  identical(r, c(sexe_manquant = CAUSE_REGROUPEE)) &&
    identical(unname(r0[["sexe_manquant"]]), "rôle « sexe » non déclaré") &&
    !length(mne(m, c(sexe = "s", id_tete = "t"), character(0), "tete", FALSE, LIG))
})

# --- jeu de lignes : une défaillance par motif conditionné ----------------------
#
# Lignes 1 et 18 propres ; 2 à 9 : un motif de ligne chacune (contrats et
# têtes distincts) ; 10 à 17 : quatre têtes de deux contrats, un motif de
# tête chacune (naissance, sexe, segment, observation après décès), sans
# motif de ligne ; 19 à 21 : un motif de montant chacune (#626). Sexe H,
# segment a, naissance 1950-03-15, année 1950 et montant 100 sauf défaut.
JL <- data.frame(
  ctr = c("C1", NA, "C3", "C3", "C5", "C6", "C7", "C8", "C9", "C10", "C11", "C12", "C13", "C14", "C15", "C16",
          "C17", "C18", "C19", "C20", "C21"),
  tete = c("T1", "T2", "T3", "T4", NA, "T6", "T7", "T8", "T9", "T10", "T10", "T12", "T12", "T14", "T14", "T16",
           "T16", "T18", "T19", "T20", "T21"),
  sx = c("H", "H", "H", "H", "H", NA, "X", "H", "H", "H", "H", "H", "F", "H", "H", "H", "H", "F", "H", "H", "H"),
  seg = c("a", "a", "a", "a", "a", "a", "a", NA, "a", "a", "a", "a", "a", "a", "b", "a", "a", "b", "a",
          "a", "a"),
  an = c(rep(1950L, 8), 1951L, rep(1950L, 12)),
  nai = D(c(rep("1950-03-15", 10), "1950-03-16", rep("1950-03-15", 10))),
  ent = D(rep("2016-01-01", 21)),
  sor = D(c(rep("2019-06-30", 15), "2018-01-01", "2020-01-01", rep("2019-06-30", 4))),
  cause = c(rep("rachat", 15), "deces", rep("rachat", 5)),
  mon = c(rep(100, 18), NA, Inf, 0),
  stringsAsFactors = FALSE)
RL_FAC <- c(id_contrat = "ctr", id_tete = "tete", sexe = "sx", annee_naissance = "an", segment = "seg", montant = "mon")
RL_REQ <- c(date_naissance = "nai", date_entree = "ent", date_sortie = "sor", cause_sortie = "cause")
MOTIFS_L <- c(tablexp:::MOTIFS_LIGNES, tablexp:::MOTIFS_TETE)
LIGNES_ATTENDUES <- list(id_contrat_manquant = 2L, contrat_duplique = 3:4, id_tete_manquant = 5L,
                         sexe_manquant = 6L, sexe_hors_modalites = 7L, segment_manquant = 8L,
                         annee_naissance_incoherente = 9L, tete_naissance_incoherente = 10:11,
                         tete_sexe_incoherent = 12:13, tete_segment_incoherent = 14:15,
                         tete_observee_apres_deces = 16:17,
                         montant_manquant = 19L, montant_non_fini = 20L, montant_non_positif = 21L)
roles_l <- function(fac) c(RL_FAC[fac], RL_REQ)

verifier("jeu de lignes (valeur écrite à la main) : tous rôles, décès, segmentation (sexe, segment), toutes exclusions : chaque motif conditionné sur ses lignes, aucun autre motif", {
  r <- preparer(JL, roles_l(names(RL_FAC)), valeurs(VD, PER, 0), c("sexe", "segment"), MOTIFS_L,
                recette_de(roles_l(names(RL_FAC))))
  m <- r$resultat$lignes_exclues
  identical(m[names(LIGNES_ATTENDUES)], LIGNES_ATTENDUES) &&
    all(lengths(m[setdiff(MOTIFS_L, names(LIGNES_ATTENDUES))]) == 0L) &&
    !nrow(avert_de(r, "exclusion_motif_non_evalue"))
})

# Concordance (§ 4, 3), recette des lignes : 64 sous-ensembles de rôles
# facultatifs x segmentations admises (parties des rôles de segmentation
# déclarés) x deux transitions ; toutes les exclusions déclarées.
concordance <- function(r, motifs, non_ev, exclus) {
  dec <- stats::setNames(r$diagnostics$motifs$nombre, r$diagnostics$motifs$motif)
  conditionnes <- intersect(motifs, CEM$motif)
  a <- avert_de(r, "exclusion_motif_non_evalue")
  identical(dec[conditionnes] > 0L, stats::setNames(!(conditionnes %in% names(non_ev)), conditionnes)) &&
    identical(a$message, texte_avert(names(non_ev), unname(non_ev))) && all(a$nombre == 1L) &&
    identical(names(non_ev), intersect(exclus, names(non_ev))) &&
    !any(names(non_ev) %in% avert_de(r, "exclusion")$message)
}
nb_l <- 0L; ecarts_l <- character(0)
for (fac in parties(names(RL_FAC))) for (seg in parties(intersect(c("sexe", "segment"), fac)))
  for (tr in names(TRANS)) {
    ro <- roles_l(fac); p <- valeurs(TRANS[[tr]], PER, 0)
    r <- preparer(JL, ro, p, seg, MOTIFS_L, recette_de(ro))
    non_ev <- mne(MOTIFS_L, ro, seg, p$transition$etat_de, FALSE, LIG)
    nb_l <- nb_l + 1L
    if (!concordance(r, MOTIFS_L, non_ev, MOTIFS_L))
      ecarts_l <- c(ecarts_l, sprintf("{%s} / {%s} / %s", paste(fac, collapse = ","), paste(seg, collapse = ","), tr))
  }
verifier(sprintf("concordance table <-> evaluer_motifs() et avertissements, recette des lignes (%d configurations) : décompte > 0 si et seulement si motif évalué ; un avertissement par motif non évalué, texte de motifs_non_evalues(), nombre 1", nb_l),
         if (!length(ecarts_l) && nb_l == 2L * sum(vapply(parties(names(RL_FAC)), function(f)
           2^length(intersect(c("sexe", "segment"), f)), numeric(1L)))) TRUE
         else paste("écarts :", paste(ecarts_l, collapse = " ; ")))

# --- critère 1 : les quatre configurations de l'issue ------------------------------

# Jeu sans défaut (lignes propres 1 et 18, plus la tête T14 multi-segments) :
# la règle tete_segment_incoherent est déclarée seule.
JL4 <- JL[c(1L, 14L, 15L, 18L), ]
cas_issue <- list(
  list("rachat avec id_tete", RA, c("id_contrat", "id_tete", "sexe", "segment"), "segment", CAUSE_CONTRAT),
  list("rachat sans id_tete", RA, c("id_contrat", "sexe", "segment"), "segment",
       paste("rôle « id_tete » non déclaré ;", CAUSE_CONTRAT)),
  list("décès sans id_tete", VD, c("id_contrat", "sexe", "segment"), "segment", "rôle « id_tete » non déclaré"),
  list("décès avec id_tete, segment hors segmentation", VD, c("id_contrat", "id_tete", "sexe", "segment"), "sexe",
       "« segment » non employé par la segmentation du plan"))
for (k in cas_issue)
  verifier(sprintf("critère 1, %s (valeur écrite à la main) : un avertissement exclusion_motif_non_evalue, texte exact, nombre 1 ; décompte 0 ; aucun avertissement exclusion ; aucune ligne écartée", k[[1]]), {
    ro <- roles_l(k[[3]])
    r <- preparer(JL4, ro, valeurs(k[[2]], PER, 0), k[[4]], "tete_segment_incoherent", recette_de(ro))
    a <- avert_de(r, "exclusion_motif_non_evalue")
    nrow(a) == 1L && identical(a$etape, "donnees") && identical(a$nombre, 1L) &&
      identical(a$message, texte_avert("tete_segment_incoherent", k[[5]])) &&
      identical(r$resultat$exclusions$nombre, 0L) && !nrow(avert_de(r, "exclusion")) &&
      identical(r$resultat$nombre_lignes_exclues, 0L)
  })
verifier("critère 1, exemple de la spécification (valeur écrite à la main, texte intégral) : rachat sans id_tete", {
  ro <- roles_l(c("id_contrat", "sexe", "segment"))
  r <- preparer(JL4, ro, valeurs(RA, PER, 0), "segment", "tete_segment_incoherent", recette_de(ro))
  identical(avert_de(r, "exclusion_motif_non_evalue")$message,
            paste("Règle d'exclusion « tete_segment_incoherent » sans objet dans cette configuration, la règle",
                  "n'écarte aucune ligne : motif non évalué, rôle « id_tete » non déclaré ; transition du contrat,",
                  "le segment y étant traité comme un attribut du contrat (E2.4)."))
})

# --- critère 2 : motif évalué sans ligne touchée ------------------------------------

verifier("critère 2 (valeur écrite à la main) : décès, id_tete, segmentation segment, tete_segment_incoherent évalué sans ligne touchée : aucun avertissement exclusion_motif_non_evalue ni exclusion ; décompte 0", {
  ro <- roles_l(c("id_contrat", "id_tete", "sexe", "segment"))
  r <- preparer(JL[c(1L, 18L), ], ro, valeurs(VD, PER, 0), "segment", "tete_segment_incoherent", recette_de(ro))
  !nrow(avert_de(r, "exclusion_motif_non_evalue")) && !nrow(avert_de(r, "exclusion")) &&
    identical(r$resultat$exclusions$nombre, 0L)
})

# --- critère 4 : causes multiples, ordre fixé ---------------------------------------

verifier("critère 4 (valeur écrite à la main) : tete_segment_incoherent sous le rachat sans id_tete ni segment : trois causes, rôles dans l'ordre de la table, puis transition", {
  ro <- roles_l(c("id_contrat", "sexe"))
  r <- preparer(JL4, ro, valeurs(RA, PER, 0), "sexe", "tete_segment_incoherent", recette_de(ro))
  identical(avert_de(r, "exclusion_motif_non_evalue")$message,
            texte_avert("tete_segment_incoherent",
                        paste("rôle « id_tete » non déclaré ; rôle « segment » non déclaré ;", CAUSE_CONTRAT)))
})
verifier("critère 4 (valeur écrite à la main) : tete_segment_incoherent sous le rachat, id_tete et segment déclarés, segment hors segmentation : segmentation, puis transition", {
  ro <- roles_l(c("id_contrat", "id_tete", "sexe", "segment"))
  r <- preparer(JL4, ro, valeurs(RA, PER, 0), "sexe", "tete_segment_incoherent", recette_de(ro))
  identical(avert_de(r, "exclusion_motif_non_evalue")$message,
            texte_avert("tete_segment_incoherent",
                        paste("« segment » non employé par la segmentation du plan ;", CAUSE_CONTRAT)))
})
verifier("ordre des avertissements (valeur écrite à la main) : un par règle non évaluée, dans l'ordre des exclusions, après role_non_employe et avant exclusion", {
  ro <- roles_l(c("sexe", "segment"))
  r <- preparer(JL[c(1L, 6L, 18L), ], ro, valeurs(VD, PER, 0), "sexe",
                c("id_contrat_manquant", "sexe_manquant", "tete_naissance_incoherente"), recette_de(ro))
  a <- r$avertissements$code
  i <- which(a == "exclusion_motif_non_evalue")
  identical(avert_de(r, "exclusion_motif_non_evalue")$message,
            c(texte_avert("id_contrat_manquant", "rôle « id_contrat » non déclaré"),
              texte_avert("tete_naissance_incoherente", "rôle « id_tete » non déclaré"))) &&
    all(i > max(which(a == "role_non_employe"))) && all(i < min(which(a == "exclusion")))
})

# --- recette agrégats -----------------------------------------------------------------

# Cellules 1 et 8 propres ; 2 à 7 : un défaut de rôle facultatif chacune.
JA <- data.frame(sexe = c("H", "H", "H", "H", NA, "X", "H", "F"),
                 seg = c("a", "a", "a", "a", "a", "a", NA, "b"),
                 age = c(60, 61, 62, 63, 64, 65, 66, 60),
                 annee = c(2016, NA, 2016.5, 2030, 2016, 2016, 2016, 2016),
                 ec = rep(10, 8), d = rep(1, 8), stringsAsFactors = FALSE)
RA_FAC <- c(annee = "annee", sexe = "sexe", segment = "seg")
RA_REQ <- c(age = "age", exposition_centrale = "ec", evenements = "d")
MOTIFS_A <- tablexp:::MOTIFS_LIGNES_AGREGATS
nb_a <- 0L; ecarts_a <- character(0)
for (fac in parties(names(RA_FAC))) for (seg in parties(intersect(c("sexe", "segment"), fac)))
  for (tr in names(TRANS)) {
    ro <- c(RA_FAC[fac], RA_REQ); p <- valeurs(TRANS[[tr]], PER, 0)
    r <- preparer(JA, ro, p, seg, MOTIFS_A, recette_de(ro))
    non_ev <- mne(MOTIFS_A, ro, seg, p$transition$etat_de, FALSE, "agregats")
    nb_a <- nb_a + 1L
    if (!concordance(r, MOTIFS_A, non_ev, MOTIFS_A))
      ecarts_a <- c(ecarts_a, sprintf("{%s} / {%s} / %s", paste(fac, collapse = ","), paste(seg, collapse = ","), tr))
  }
verifier(sprintf("concordance table <-> evaluer_motifs_agregats() et avertissements, recette agrégats (%d configurations) : décompte > 0 si et seulement si motif évalué", nb_a),
         if (!length(ecarts_a) && nb_a == 2L * sum(vapply(parties(names(RA_FAC)), function(f)
           2^length(intersect(c("sexe", "segment"), f)), numeric(1L)))) TRUE
         else paste("écarts :", paste(ecarts_a, collapse = " ; ")))
verifier("critère 5, agrégats (valeur écrite à la main) : annee_manquante sans le rôle annee : avertissement, cause « rôle « annee » non déclaré »", {
  ro <- c(RA_FAC[c("sexe", "segment")], RA_REQ)
  r <- preparer(JA[c(1L, 8L), ], ro, valeurs(VD, PER, 0), character(0), "annee_manquante", recette_de(ro))
  a <- avert_de(r, "exclusion_motif_non_evalue")
  identical(a$message, texte_avert("annee_manquante", "rôle « annee » non déclaré")) && identical(a$nombre, 1L)
})

# --- recette stocks successifs --------------------------------------------------------

# Période 2015-2016, délai 0, grille 2014-12-31, 2015-12-31, 2016-12-31.
# Unité A : présente aux trois inventaires, propre ; B à F : une ligne à t_3
# (vue pour la première fois au dernier inventaire : aucun motif d'unité),
# un défaut de ligne chacune (sexe manquant, hors modalités, segment
# manquant, année de naissance, identifiant manquant) ; U et V : deux
# inventaires (t_2, t_3), sexes puis segments différents.
PER_S <- list(debut = D("2015-01-01"), fin = D("2016-12-31"))
G3 <- D(c("2014-12-31", "2015-12-31", "2016-12-31"))
JS <- data.frame(id = c("A", "A", "A", "B", "C", "D", "E", NA, "U", "U", "V", "V"),
                 t = rep("inventaire", 12),
                 di = G3[c(1, 2, 3, 3, 3, 3, 3, 3, 2, 3, 2, 3)],
                 sx = c("H", "H", "H", NA, "X", "H", "H", "H", "H", "F", "H", "H"),
                 seg = c("a", "a", "a", "a", "a", NA, "a", "a", "a", "a", "a", "b"),
                 n = D(rep("1950-03-01", 12)), an = c(rep(1950L, 6), 1951L, rep(1950L, 5)),
                 s = D(rep(NA, 12)), c = rep(NA_character_, 12), stringsAsFactors = FALSE)
RS_FAC <- c(annee_naissance = "an", sexe = "sx", segment = "seg")
RS_REQ <- c(type_ligne = "t", date_inventaire = "di", date_naissance = "n", date_sortie = "s", cause_sortie = "c")
MOTIFS_S <- c(tablexp:::MOTIFS_LIGNES_STOCKS, tablexp:::MOTIFS_UNITE_STOCKS, tablexp:::MOTIFS_TETE)
# Transitions admises : id_tete seul sous le décès (identifiant_inadapte).
ADMIS_S <- list(list("id_tete", "deces"), list("id_contrat", "deces"), list("id_contrat", "rachat"))
nb_s <- 0L; ecarts_s <- character(0)
for (ad in ADMIS_S) for (fac in parties(names(RS_FAC))) for (seg in parties(intersect(c("sexe", "segment"), fac))) {
  ro <- c(stats::setNames("id", ad[[1]]), RS_FAC[fac], RS_REQ); p <- valeurs(TRANS[[ad[[2]]]], PER_S, 0, G3)
  r <- preparer(JS, ro, p, seg, MOTIFS_S, recette_de(ro))
  non_ev <- mne(MOTIFS_S, ro, seg, p$transition$etat_de, FALSE, STO)
  nb_s <- nb_s + 1L
  if (!concordance(r, MOTIFS_S, non_ev, MOTIFS_S))
    ecarts_s <- c(ecarts_s, sprintf("%s / {%s} / {%s} / %s", ad[[1]], paste(fac, collapse = ","),
                                    paste(seg, collapse = ","), ad[[2]]))
}
verifier(sprintf("concordance table <-> evaluer_motifs_stocks() et avertissements, recette stocks successifs (%d configurations) : décompte > 0 si et seulement si motif évalué", nb_s),
         if (!length(ecarts_s) && nb_s == 3L * sum(vapply(parties(names(RS_FAC)), function(f)
           2^length(intersect(c("sexe", "segment"), f)), numeric(1L)))) TRUE
         else paste("écarts :", paste(ecarts_s, collapse = " ; ")))
verifier("jeu des stocks (valeur écrite à la main) : tous rôles, id_tete, segmentation (sexe, segment) : chaque motif conditionné sur ses lignes", {
  ro <- c(id_tete = "id", RS_FAC, RS_REQ)
  r <- preparer(JS, ro, valeurs(VD, PER_S, 0, G3), c("sexe", "segment"), MOTIFS_S, recette_de(ro))
  m <- r$resultat$lignes_exclues
  identical(m[c("id_tete_manquant", "sexe_manquant", "sexe_hors_modalites", "segment_manquant",
                "annee_naissance_incoherente", "unite_sexe_incoherent", "unite_segment_incoherent")],
            list(id_tete_manquant = 8L, sexe_manquant = 4L, sexe_hors_modalites = 5L, segment_manquant = 6L,
                 annee_naissance_incoherente = 7L, unite_sexe_incoherent = 9:10, unite_segment_incoherent = 11:12))
})
cas_stocks <- list(
  list("unite_segment_incoherent, segment hors segmentation", c("sexe", "segment"), "sexe",
       "unite_segment_incoherent", "« segment » non employé par la segmentation du plan"),
  list("unite_sexe_incoherent sans le rôle sexe", "segment", "segment", "unite_sexe_incoherent",
       "rôle « sexe » non déclaré"),
  list("id_contrat_manquant, identifiant id_tete", c("sexe", "segment"), "sexe", "id_contrat_manquant",
       "rôle « id_contrat » non déclaré"),
  # #190 : sous id_tete seul, les motifs qui demandent les deux identifiants.
  list("unite_tete_incoherente, identifiant id_tete", c("sexe", "segment"), "sexe", "unite_tete_incoherente",
       "rôle « id_contrat » non déclaré"),
  list("tete_naissance_incoherente, identifiant id_tete", c("sexe", "segment"), "sexe", "tete_naissance_incoherente",
       "rôle « id_contrat » non déclaré"),
  list("tete_sexe_incoherent sans le rôle sexe, identifiant id_tete", "segment", "segment", "tete_sexe_incoherent",
       "rôle « sexe » non déclaré ; rôle « id_contrat » non déclaré"),
  list("tete_segment_incoherent, segment hors segmentation, identifiant id_tete", c("sexe", "segment"), "sexe",
       "tete_segment_incoherent",
       "rôle « id_contrat » non déclaré ; « segment » non employé par la segmentation du plan"),
  list("tete_observee_apres_deces, identifiant id_tete", c("sexe", "segment"), "sexe", "tete_observee_apres_deces",
       "rôle « id_contrat » non déclaré"))
for (k in cas_stocks)
  verifier(sprintf("critère 5, stocks, %s (valeur écrite à la main) : avertissement, texte exact, nombre 1 ; décompte 0", k[[1]]), {
    ro <- c(id_tete = "id", RS_FAC[k[[2]]], RS_REQ)
    r <- preparer(JS[1:3, ], ro, valeurs(VD, PER_S, 0, G3), k[[3]], k[[4]], recette_de(ro))
    a <- avert_de(r, "exclusion_motif_non_evalue")
    identical(a$message, texte_avert(k[[4]], k[[5]])) && identical(a$nombre, 1L) &&
      identical(r$resultat$exclusions$nombre, 0L)
  })

# Deux identifiants (#190) : évaluer_motifs_stocks() en appel direct. Jeu
# JS, contrats « id » ; têtes : une par contrat, sauf ligne 1 (tête
# manquante), le contrat W à deux têtes (13, 14) et quatre têtes de deux
# contrats vus au seul t_3 ou sortis, une par motif de tête (15 à 22) :
# naissance, sexe, segment, inventaire après le décès de l'autre contrat.
JD <- JS[c(1:12, 9L, 9L, rep(1L, 8)), ]
rownames(JD) <- NULL
JD$id[13:22] <- c("W", "W", "N1", "N2", "X1", "X2", "G1", "G2", "Z1", "Z2")
JD$tete <- c(NA, "TA", "TA", "TB", "TC", "TD", "TE", "TF", "TU", "TU", "TV", "TV", "TW", "TW2", "TN", "TN", "TX",
             "TX", "TG", "TG", "TZ", "TZ")
JD$di[13:14] <- G3[2:3]; JD$di[15:22] <- G3[3L]
JD$n[16L] <- D("1950-03-02"); JD$sx[18L] <- "F"; JD$seg[20L] <- "b"
JD$t[21L] <- "evenement"; JD$di[21L] <- NA; JD$s[21L] <- D("2016-05-01"); JD$c[21L] <- "deces"
# Lignes attendues quand le motif est évalué ; valeurs écrites à la main.
LIGNES_DEUX <- list(id_contrat_manquant = 8L, id_tete_manquant = 1L, unite_tete_incoherente = 13:14,
                    tete_naissance_incoherente = 15:16, tete_sexe_incoherent = 17:18,
                    tete_segment_incoherent = 19:20, tete_observee_apres_deces = 21:22)
IDS <- list(id_tete = c(id_tete = "tete"), id_contrat = c(id_contrat = "id"),
            deux = c(id_tete = "tete", id_contrat = "id"))
nb_d <- 0L; ecarts_d <- character(0)
for (i in names(IDS)) for (tr in names(TRANS)) for (fac in parties(names(RS_FAC)))
  for (seg in parties(intersect(c("sexe", "segment"), fac))) {
    p <- valeurs(TRANS[[tr]], PER_S, 0, G3)
    m <- tablexp:::evaluer_motifs_stocks(JD, c(IDS[[i]], RS_FAC[fac], RS_REQ), p, seg)$motifs
    evalues <- switch(i, id_tete = "id_tete_manquant", id_contrat = "id_contrat_manquant",
                      c("id_contrat_manquant", "id_tete_manquant", "unite_tete_incoherente",
                        "tete_naissance_incoherente", if ("sexe" %in% fac) "tete_sexe_incoherent",
                        if ("segment" %in% seg && tr == "deces") "tete_segment_incoherent",
                        "tete_observee_apres_deces"))
    ok <- all(lengths(m[setdiff(names(LIGNES_DEUX), evalues)]) == 0L) && identical(m[evalues], LIGNES_DEUX[evalues])
    nb_d <- nb_d + 1L
    if (!ok) ecarts_d <- c(ecarts_d, sprintf("%s / {%s} / {%s} / %s", i, paste(fac, collapse = ","),
                                             paste(seg, collapse = ","), tr))
  }
verifier(sprintf("#190 stocks, un ou deux identifiants (%d configurations ; valeur écrite à la main) : sous un seul identifiant, ni unite_tete_incoherente ni motif de tête ; sous les deux, chacun sur ses lignes, tete_segment_incoherent sous la seule transition de la personne, segment employé ; id_tete_manquant et id_contrat_manquant lus chacun sur sa colonne", nb_d),
         if (!length(ecarts_d) && nb_d == 6L * sum(vapply(parties(names(RS_FAC)), function(f)
           2^length(intersect(c("sexe", "segment"), f)), numeric(1L)))) TRUE
         else paste("écarts :", paste(ecarts_d, collapse = " ; ")))

# --- voie B de la table unique (#484 ; ADR 0022, points 6.2 et 6.4 ; E2.7) ----------
#
# Concordance (§ 4, 3) sous sexe_table_unique = TRUE, sur les trois recettes,
# segmentation sans sexe (refus regroupee_avec_sexe sinon), transitions de la
# tête (domaine de l'étape table_unique) : décompte > 0 si et seulement si le
# motif est évalué ; sexe_manquant non évalué dès que le rôle sexe est
# déclaré, avertissement de la règle sans objet, cause (4).
nb_b <- 0L; ecarts_b <- character(0)
cas_b <- c(
  lapply(parties(names(RL_FAC)), function(f) list("lignes", JL, roles_l(f), f, MOTIFS_L, valeurs(VD, PER, 0))),
  lapply(parties(names(RA_FAC)), function(f) list("agregats", JA, c(RA_FAC[f], RA_REQ), f, MOTIFS_A, valeurs(VD, PER, 0))),
  lapply(parties(names(RS_FAC)), function(f) list("stocks", JS, c(id_tete = "id", RS_FAC[f], RS_REQ), f, MOTIFS_S,
                                                  valeurs(VD, PER_S, 0, G3))))
for (k in cas_b) for (seg in parties(intersect("segment", k[[4]]))) {
  r <- preparer(k[[2]], k[[3]], k[[6]], seg, k[[5]], recette_de(k[[3]]), sexe_table_unique = TRUE)
  non_ev <- mne(k[[5]], k[[3]], seg, "tete", TRUE, recette_de(k[[3]])$recette)
  nb_b <- nb_b + 1L
  ok <- concordance(r, k[[5]], non_ev, k[[5]]) &&
    identical("sexe_manquant" %in% names(non_ev), TRUE) &&
    identical(unname(non_ev["sexe_manquant"]) == CAUSE_REGROUPEE, "sexe" %in% k[[4]])
  if (!ok) ecarts_b <- c(ecarts_b, sprintf("%s / {%s} / {%s}", k[[1]], paste(k[[4]], collapse = ","), paste(seg, collapse = ",")))
}
verifier(sprintf("#484 concordance sous la voie B (sexe_table_unique = TRUE ; %d configurations, trois recettes) : décompte > 0 si et seulement si motif évalué ; sexe_manquant jamais évalué, cause (4) si le rôle sexe est déclaré, cause (1) sinon ; sexe_hors_modalites, tete_sexe_incoherent, unite_sexe_incoherent évalués (mutation : un évaluateur qui ne transmet pas sexe_table_unique à motifs_non_evalues())", nb_b),
         if (!length(ecarts_b) && nb_b == sum(vapply(cas_b, function(k) 2^("segment" %in% k[[4]]), numeric(1L)))) TRUE
         else paste("écarts :", paste(ecarts_b, collapse = " ; ")))
