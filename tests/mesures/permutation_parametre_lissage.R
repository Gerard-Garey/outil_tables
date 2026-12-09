# -----------------------------------------------------------------------------
#  tests/mesures/permutation_parametre_lissage.R : mesure hors CI de l'écart
#  relatif maximal du paramètre de lissage lambda^ de R16
#  (etapes/lissage/resultat/segments/parametre_lissage, par segment) sous
#  permutation des lignes de l'entrée (issue #388, étape (3) de B43 ; statut
#  de segments/parametre_lissage sous wh_poisson, STATUTS_LISSAGE_POISSON,
#  R/lissage.R ; plancher de bruit de la LAML, issue #249, point 3)
#
#  Hors des batteries et hors CI (aucun seuil ; sortie citée au commit).
#  Constat de mesure, sur le code de l'arbre installé dans une
#  bibliothèque temporaire : la permutation tient lieu de changement de
#  plateforme (sommes d'exposition dans un autre ordre), elle n'en est pas un.
#  Ce n'est ni une erreur d'estimation ni une erreur Monte-Carlo : un même
#  jeu, les mêmes données, des lignes dans un autre ordre.
#
#  Plan : celui de R16 de plans_reference() (Whittaker-Henderson (b), lambda
#  par la LAML, validation lissee), entrée jeu_reference(). Comme
#  tests/mesures/regle_absolue_permutation.R : même fonction permuter(),
#  mêmes graines.
#
#  Graines de permutation (GRAINES_PERMUTATION) : 22028701 à 22028703 et
#  22028711 à 22028730 (vingt-trois permutations), réserve k = 7 de la plage
#  de la porteuse B19 (tests/controles/graines_admises.csv, mêmes graines que
#  tests/mesures/regle_absolue_permutation.R : réemploi voulu, mêmes
#  permutations) ; tirage par sample.int() sous
#  set.seed(graine, "Mersenne-Twister", "Inversion", "Rejection").
#
#  Mesure : écart relatif |a - b| / max(|a|, |b|) de lambda^ par segment entre
#  l'objet permuté et l'objet nominal (définition de comparer_references(),
#  tests/reference/outils_reference.R) ; l'objet nominal est recalculé sur la
#  même machine, et son identité au fichier commité
#  tests/reference/R16.tsv est contrôlée par verifier() (valeur de lambda^
#  comparée à la tolérance de la classe optimisation, CLASSES_TOLERANCE ; un
#  échec fait échouer le script ; aucune régénération). Imprimés : écart
#  par permutation et par segment, maximum, et ce maximum arrondi par excès à
#  deux chiffres significatifs (valeur du texte du statut).
#
#  Usage (depuis la racine du dépôt, locale UTF-8 recommandée) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/permutation_parametre_lissage.R
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
installer_tablexp(RACINE)
local(for (e in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8",
                      keep.source = FALSE)) eval(e, globalenv()))

GRAINES_PERMUTATION <- c(22028701L, 22028702L, 22028703L,
                         22028711L, 22028712L, 22028713L, 22028714L, 22028715L, 22028716L, 22028717L,
                         22028718L, 22028719L, 22028720L, 22028721L, 22028722L, 22028723L, 22028724L,
                         22028725L, 22028726L, 22028727L, 22028728L, 22028729L, 22028730L)
CHEMIN_LAMBDA <- "etapes/lissage/resultat/segments/parametre_lissage"

# --- plateforme et graines consignées ----------------------------------------------

plateforme <- identifiant_plateforme(RACINE)
cat(R.version.string, "\n")
cat("La_version() :", La_version(), "\n")
cat("La_library() :", La_library(), "\n")
cat("extSoftVersion()[\"BLAS\"] :", unname(extSoftVersion()["BLAS"]), "\n")
cat("Plateforme (lignes contrôlées) :\n"); cat(paste0("  ", plateforme$controle), sep = "\n")
cat("Écarts à la plateforme de référence :", if (length(plateforme$defauts)) paste(plateforme$defauts, collapse = " ; ") else "aucun", "\n")
cat("Graines de permutation :", paste(GRAINES_PERMUTATION, collapse = ", "), "\n")
cat("Générateur des permutations : set.seed(graine, \"Mersenne-Twister\", \"Inversion\", \"Rejection\"), sample.int()\n\n")

# --- entrée, plan et objet nominal ---------------------------------------------------

ENTREE <- jeu_reference()
PLAN <- plans_reference()[["R16"]]
permuter <- function(entree, graine) {
  set.seed(graine, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  entree$donnees <- entree$donnees[sample.int(nrow(entree$donnees)), , drop = FALSE]
  rownames(entree$donnees) <- NULL
  entree
}
construire <- function(entree)
  construire_table(entree$donnees, entree$roles, PLAN$plan, tables_reference = tables_du_plan(PLAN))
lambda_de <- function(objet) aplatir_construction(objet)$valeurs[[CHEMIN_LAMBDA]]

nominal <- lambda_de(construire(ENTREE))
fichier <- lire_reference(file.path(RACINE, "tests", "reference", "R16.tsv"))$valeurs[[CHEMIN_LAMBDA]]
cat(sprintf("Objet nominal, parametre_lissage par segment : %s\n", paste(format(nominal, digits = 17), collapse = ", ")))
cat(sprintf("Fichier commité R16.tsv                       : %s\n", paste(format(fichier, digits = 17), collapse = ", ")))
ecart_nominal <- max(abs(nominal - fichier) / pmax(abs(nominal), abs(fichier)))
cat(sprintf("Écart relatif max, nominal recalculé contre fichier commité : %.3g\n\n", ecart_nominal))
verifier("nominal recalculé identique au fichier commité R16.tsv, à la tolérance de la classe optimisation (CLASSES_TOLERANCE)",
         length(nominal) == length(fichier) && ecart_nominal <= CLASSES_TOLERANCE[["optimisation"]])

# --- synthèse ------------------------------------------------------------------------

# Matrice des écarts, dimensions explicites (permutations en lignes, segments en
# colonnes), correcte à un seul segment (vapply() rend alors un vecteur, que t()
# transposerait en 1 x n au lieu de n x 1 ; #413). `liste` : un vecteur d'écarts
# par segment pour chaque permutation.
assembler_ecarts <- function(liste, n_graines, n_segments) {
  stopifnot(length(liste) == n_graines, all(lengths(liste) == n_segments))
  matrix(unlist(liste, use.names = FALSE), nrow = n_graines, ncol = n_segments, byrow = TRUE)
}
par_exces <- function(x, chiffres = 2L) {
  e <- 10^(floor(log10(x)) - chiffres + 1L)
  ceiling(x / e * (1 - 1e-12)) * e
}
# Synthèse imprimée. Maximum nul (aucune permutation ne déplace lambda^) :
# l'arrondi par excès n'existe pas (log10(0) = -Inf), message dédié.
synthetiser <- function(ecarts, graines, nominal) {
  m <- max(ecarts)
  cat(sprintf("\nSynthèse sur %d permutation(s) des lignes de l'entrée de R16\n", nrow(ecarts)))
  if (m == 0) {
    cat("Écart relatif maximal de lambda^ : 0 ; aucune permutation ne déplace λ̂\n")
  } else {
    pire <- which(ecarts == m, arr.ind = TRUE)[1L, ]
    cat(sprintf("Écart relatif maximal de lambda^ : %.4e (graine %d, segment %d)\n", m, graines[pire[1L]], pire[2L]))
  }
  cat(sprintf("Maximum par segment : %s\n", paste(sprintf("%.4e", apply(ecarts, 2L, max)), collapse = ", ")))
  cat(sprintf("Maximum arrondi par excès à deux chiffres significatifs : %s\n",
              if (m == 0) "sans objet (aucune permutation ne déplace λ̂)" else sprintf("%.1e", par_exces(m))))
  cat(sprintf("Nombre de permutations : %d ; de lambda^ nominaux : %s ; plus petit maximum par permutation : %.3e\n",
              nrow(ecarts), paste(format(nominal, digits = 6), collapse = ", "), min(apply(ecarts, 1L, max))))
}

# --- permutations -------------------------------------------------------------------

ecarts <- assembler_ecarts(lapply(GRAINES_PERMUTATION, function(graine) {
  p <- lambda_de(construire(permuter(ENTREE, graine)))
  e <- abs(p - nominal) / pmax(abs(p), abs(nominal))
  cat(sprintf("graine %d : écart relatif par segment : %s\n", graine, paste(sprintf("%.3e", e), collapse = ", ")))
  e
}), length(GRAINES_PERMUTATION), length(nominal))

synthetiser(ecarts, GRAINES_PERMUTATION, nominal)
bilan()
