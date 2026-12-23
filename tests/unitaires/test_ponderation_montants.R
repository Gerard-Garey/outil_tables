# -----------------------------------------------------------------------------
#  tests/unitaires/test_ponderation_montants.R : tables pondérées par les
#  montants (E2.8 ; issue #626 ; ADR 0027), module `donnees`
#
#  Objets éprouvés : motifs de ligne du montant (ADR 0027, point 4) :
#  MOTIFS_MONTANT, LIBELLES_MOTIFS, evaluer_motifs(), preparer_donnees().
#  L'évaluation est éprouvée par les fonctions internes. La table des
#  conditions et la grille des configurations sont dans
#  test_motifs_non_evalues.R.
#  Nature des attendus : valeurs écrites à la main (codes, libellés visés par
#  actuary, numéros de ligne des petits jeux écrits ici) ; identités exactes
#  entre deux appels quand le nom du test le dit.
# -----------------------------------------------------------------------------

D <- as.Date
MM <- c("montant_manquant", "montant_non_fini", "montant_non_positif")
MOTIFS_TETE <- tablexp:::MOTIFS_TETE
P <- tablexp:::valeurs_parametres_donnees(list(depart = "vivant", arrivee = "deces"),
                                          list(debut = D("2015-01-01"), fin = D("2024-12-31")), 0)
# Huit contrats en cours, huit têtes, aucun autre défaut.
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
