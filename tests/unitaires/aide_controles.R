# -----------------------------------------------------------------------------
#  tests/unitaires/aide_controles.R : aide commune des fichiers
#  tests/unitaires/test_controles_*.R (scission de l'ancien test_controles.R,
#  #478). Pas un fichier de test : son nom ne commence pas par « test_ », le
#  lanceur (tests/test_unitaires.R) ne l'exécute pas. Chaque fichier
#  test_controles_*.R l'évalue dans son propre environnement, au début : une
#  seule définition, et aucun état partagé entre les fichiers.
# -----------------------------------------------------------------------------

CONTROLES <- file.path(RACINE, "tests", "controles")
# Environnement des contrôles lancés par les témoins (#507) : GITHUB_ACTIONS
# n'est pas héritée du processus de la batterie. Sous GITHUB_ACTIONS=true, 11
# scripts (graphe_modules, recettes_invariant, ...) ajoutent à leurs lignes
# « ECHEC : » une ligne « ::error », et un témoin qui compte les lignes de
# sortie dépend alors de l'environnement (CI ou poste). Les témoins de cette
# annotation posent eux-mêmes GITHUB_ACTIONS=true (env =).
ENV_CONTROLES <- "GITHUB_ACTIONS=false"
controle <- function(script, ..., env = ENV_CONTROLES) executer_rscript(file.path(CONTROLES, script), c(...), env = env)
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
# Témoin de l'annotation CI d'un contrôle (#507) : le même cas d'échec lancé
# sous GITHUB_ACTIONS=false puis sous GITHUB_ACTIONS=true doit donner le même
# code de sortie non nul et les mêmes lignes « ECHEC : » ; la ligne « ::error »
# est présente (une seule) sous true, absente sous false. TRUE, ou la
# description de l'écart.
annotation_ci <- function(script, ...) {
  hors <- controle(script, ..., env = "GITHUB_ACTIONS=false")
  en_ci <- controle(script, ..., env = "GITHUB_ACTIONS=true")
  echecs <- function(r) r$sortie[startsWith(r$sortie, "  ECHEC : ")]
  erreurs <- function(r) r$sortie[startsWith(r$sortie, "::error title=")]
  ecarts <- c(
    if (hors$statut == 0L) "le cas ne fait pas échouer le contrôle (code 0 hors CI)",
    if (en_ci$statut != hors$statut) sprintf("code de sortie %d en CI, %d hors CI", en_ci$statut, hors$statut),
    if (!length(echecs(hors))) "aucune ligne « ECHEC : » hors CI",
    if (!identical(echecs(en_ci), echecs(hors)))
      sprintf("lignes « ECHEC : » différentes en CI : %d contre %d hors CI", length(echecs(en_ci)), length(echecs(hors))),
    if (length(erreurs(hors))) "ligne « ::error » hors CI",
    if (length(erreurs(en_ci)) != 1L) sprintf("%d ligne(s) « ::error » en CI (1 attendue)", length(erreurs(en_ci))))
  if (length(ecarts)) paste(c(ecarts, paste("sortie en CI :", paste(en_ci$sortie, collapse = " | "))), collapse = " ; ") else TRUE
}
