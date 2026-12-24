# -----------------------------------------------------------------------------
#  tests/mesures/cout_ponderation_montants.R : temps et mémoire d'une
#  construction pondérée par les montants (issue #626, critère 8 ; ADR 0027,
#  point 11.5)
#
#  Hors des batteries (aucun seuil), hors CI. Deux mesures :
#   1. construction (étapes donnees et exposition, dernier_anniversaire, sans
#      par_annee) sans puis avec le rôle montant, sur une base synthétique de n
#      lignes, environ 1,3 contrat par tête, montants log-normaux (sigma = 2) :
#      durée de construire_table(), mémoire maximale de R pendant l'appel
#      (gc(reset = TRUE), somme des « max used », jeu et package compris) ;
#   2. paliers_montant() sur une seule tête dont tous les contrats sont en
#      vigueur ensemble (cas le plus coûteux : le nombre d'additions croît comme
#      le carré du nombre de contrats).
#
#  Chaque cas s'exécute dans son propre processus R : la mémoire d'un cas ne
#  dépend pas du précédent.
#
#  Usage (depuis la racine du dépôt) :
#      Rscript tests/mesures/cout_ponderation_montants.R [n1,n2,...]
#  Sans argument : 1e6 et 5e6 lignes (quelques minutes ; environ 8 Go).
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

ARGS <- commandArgs(trailingOnly = TRUE)
# Graine de la plage 22510000 à 22519999 réservée à B72.
GRAINE_COUT <- 22510200L

base_cout <- function(n) tablexp:::sous_graine(GRAINE_COUT, {
  tete <- sort(sample.int(ceiling(n / 1.3), n, replace = TRUE))
  naissance <- sample.int(18000L, ceiling(n / 1.3), replace = TRUE)[tete] - 14000L
  entree <- 14610L + sample.int(5000L, n, replace = TRUE)
  sortie <- entree + sample.int(5000L, n, replace = TRUE)
  # Un contrat sur trois en cours ; un décès par tête au plus, à sa dernière fin.
  cause <- ifelse(runif(n) < 1 / 3, "en_cours", "rachat")
  derniere <- order(tete, sortie)[!duplicated(sort(tete), fromLast = TRUE)]
  ouverte <- unique(tete[cause == "en_cours"])
  k <- derniere[!(tete[derniere] %in% ouverte) & runif(length(derniere)) < 0.2]
  cause[k] <- "deces"
  sortie[cause == "en_cours"] <- NA
  en_date <- function(x) structure(as.double(x), class = "Date")
  data.frame(contrat = seq_len(n), tete = tete, naissance = en_date(naissance), entree = en_date(entree),
             sortie = en_date(sortie), cause = cause, montant = rlnorm(n, 10, 2), stringsAsFactors = FALSE)
})
mesurer <- function(expr) {
  invisible(gc(reset = TRUE))
  t <- system.time(v <- force(expr))[["elapsed"]]
  list(valeur = v, secondes = t, mo = sum(gc()[, 6L]))
}

if (length(ARGS) && identical(ARGS[1L], "--cas")) {
  # Processus d'un cas, bibliothèque du parent (TABLEXP_BIBLIOTHEQUE).
  installer_tablexp(racine_depot())
  n <- as.numeric(ARGS[3L])
  if (identical(ARGS[2L], "une_tete")) {
    m <- tablexp:::sous_graine(GRAINE_COUT, runif(n))
    r <- mesurer(tablexp:::paliers_montant(rep(1L, n), as.numeric(seq_len(n)), n + as.numeric(seq_len(n)), m))
    cat(sprintf("CAS une tête, %d contrats : %.1f s ; %.0f Mo ; %d paliers\n", as.integer(n), r$secondes, r$mo, nrow(r$valeur)))
  } else {
    d <- base_cout(n)
    roles <- c(id_contrat = "contrat", id_tete = "tete", date_naissance = "naissance", date_entree = "entree",
               date_sortie = "sortie", cause_sortie = "cause")
    vide <- as.Date(character(0))
    plan <- list(transition = list(depart = "vivant", arrivee = "deces"),
                 periode = list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31")), delai_declaration = 0,
                 segmentation = character(0),
                 validite_usage = list(date_certification = vide, echeance_validite = vide, usage_declare = character(0)),
                 etapes = list(donnees = list(exclusions = character(0)),
                               exposition = list(convention = "plus_fine", par_annee = FALSE)))
    if (identical(ARGS[2L], "avec")) {
      roles <- c(roles, montant = "montant")
      plan$definition_montant <- list(nature = "montant simulé", date_mesure = "constant", reassurance = "brut")
    }
    r <- mesurer(construire_table(d, roles, plan))
    g <- r$valeur$etapes$exposition$diagnostics
    cat(sprintf("CAS %s le rôle montant, %.0f lignes : %.1f s ; %.0f Mo ; %d observations ; %d événements ; %s paliers\n",
                ARGS[2L], n, r$secondes, r$mo, g$observations, g$evenements,
                if (is.null(g$paliers)) "sans" else sprintf("%d", g$paliers)))
  }
  verifier("cas exécuté", TRUE)
} else {
  cat(R.version.string, "\n")
  installer_tablexp(racine_depot())
  tailles <- if (length(ARGS)) as.numeric(strsplit(ARGS[1L], ",", fixed = TRUE)[[1L]]) else c(1e6, 5e6)
  cas <- c(as.vector(vapply(tailles, function(n) sprintf(c("sans %.0f", "avec %.0f"), n), c("", ""))),
           sprintf("une_tete %d", c(1000L, 5000L, 10000L)))
  script <- file.path(racine_depot(), "tests", "mesures", "cout_ponderation_montants.R")
  for (k in cas) {
    r <- executer_rscript(script, c("--cas", strsplit(k, " ", fixed = TRUE)[[1L]]))
    l <- grep("^CAS ", r$sortie, value = TRUE, useBytes = TRUE)
    cat(if (length(l)) sub("^CAS ", "", l, useBytes = TRUE) else r$sortie, sep = "\n")
    verifier(sprintf("cas « %s » exécuté", k), length(l) == 1L)
  }
}
bilan()
