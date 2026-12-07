# -----------------------------------------------------------------------------
#  tests/unitaires/aide_controles.R : aide commune des fichiers
#  tests/unitaires/test_controles_*.R (scission de l'ancien test_controles.R,
#  #478). Pas un fichier de test : son nom ne commence pas par « test_ », le
#  lanceur (tests/test_unitaires.R) ne l'exécute pas. Chaque fichier
#  test_controles_*.R l'évalue dans son propre environnement, au début : une
#  seule définition, et aucun état partagé entre les fichiers.
# -----------------------------------------------------------------------------

CONTROLES <- file.path(RACINE, "tests", "controles")
controle <- function(script, ...) executer_rscript(file.path(CONTROLES, script), c(...))
echoue <- function(r, motif = NULL) {
  if (r$statut == 0L) return("code de sortie 0")
  if (!is.null(motif) && !any(grepl(motif, r$sortie, fixed = TRUE, useBytes = TRUE)))
    return(paste("écart attendu non signalé :", motif, "| sortie :", paste(r$sortie, collapse = " | ")))
  TRUE
}
# Vrai si le code de sortie est non nul et que la sortie contient chaque motif.
echoue_tous <- function(r, motifs) {
  v <- vapply(motifs, function(m) isTRUE(echoue(r, m)), logical(1L))
  if (all(v)) TRUE else paste("motifs non signalés :", paste(motifs[!v], collapse = " | "), "| sortie :",
                              paste(r$sortie, collapse = " | "))
}
passe <- function(r) if (r$statut == 0L) TRUE else paste(r$sortie, collapse = " | ")
