# -----------------------------------------------------------------------------
#  tests/mesures/outils_etat_arbre.R : lecture de l'etat de l'arbre git pour la
#  consignation (T0) des scripts de tests/mesures/ (issue #481, suite de #468 ;
#  forme F481, regle T0 selon M760 et M770, de docs/feuille-de-route.md,
#  paragraphe 1.55)
#
#  Fichier en ASCII seul (commentaires compris) : il est charge par
#  sys.source(), comme outils_biais_lissage.R. Il ne definit que deux
#  fonctions, n'installe rien, ne tire aucun alea, n'appelle aucun module du
#  package. Les libelles non ASCII s'y ecrivent en echappement \uXXXX : ils
#  s'affichent sous une locale UTF-8, que les scripts de mesure exigent ou
#  qu'ils n'affichent pas (duree_batteries.R lit seulement consigne, tete et
#  modifies).
#
#  lire_git(racine, ...) : lance `git -C racine ...` et rend list(statut,
#  sortie). statut est le code de sortie (0 = reussite ; 128 hors depot git),
#  ou NA si git est absent du PATH (GIT_DIR, GIT_WORK_TREE et GIT_INDEX_FILE sont
#  retires le temps de l'appel, puis restaures) ; la sortie standard seule ne distingue pas
#  ces cas (git status --porcelain rend une sortie vide pour un arbre propre
#  comme, en l'absence de git, un vecteur sans statut).
#
#  etat_arbre(racine) : rend list(consigne, tete, modifies, motif).
#    consigne  TRUE si git rev-parse --show-toplevel, git rev-parse HEAD et
#              git status --porcelain reussissent (code 0), si HEAD rend une
#              tete, et si la racine du depot qui contient `racine` est
#              `racine` elle-meme (comparaison de normalizePath()). Un arbre
#              consigne n'est pas un arbre propre : modifies liste ce qui
#              change.
#    tete      git rev-parse HEAD, ou NA_character_ si non consigne.
#    modifies  lignes de git status --porcelain (fichiers modifies ou non
#              suivis), character(0) si propre ou si non consigne.
#    motif     NA_character_ si consigne ; sinon le libelle de la cause :
#              git indisponible ; hors depot git (codes de HEAD et de status) ;
#              racine contenue dans un autre depot git (qui consignerait la
#              tete et l'etat de ce depot comme ceux de l'arbre mesure).
#  Elle n'affiche rien et n'echoue pas : l'affichage et la regle T0 (echec en
#  mode `passage`, affichage seul ailleurs) restent dans chaque script.
# -----------------------------------------------------------------------------

lire_git <- function(racine, ...) {
  # GIT_DIR, GIT_WORK_TREE et GIT_INDEX_FILE exportes designeraient un autre depot que `racine` : retires
  # le temps de l'appel, restaures en sortie (ils ne sont jamais definis par le script lui-meme).
  vars <- c("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE")
  avant <- Sys.getenv(vars, unset = NA_character_)
  on.exit({
    definies <- !is.na(avant)
    if (any(definies)) do.call(Sys.setenv, as.list(avant[definies]))
  }, add = TRUE)
  Sys.unsetenv(vars)
  sortie <- suppressWarnings(tryCatch(system2("git", c("-C", shQuote(racine), ...), stdout = TRUE, stderr = FALSE),
                                      error = function(e) NULL))
  if (is.null(sortie)) return(list(statut = NA_integer_, sortie = character(0)))
  statut <- attr(sortie, "status")
  statut <- if (is.null(statut)) 0L else as.integer(statut)
  # 126 et 127 : l'interpreteur de commandes n'a pas trouve ou pu lancer git
  if (statut %in% c(126L, 127L)) return(list(statut = NA_integer_, sortie = character(0)))
  list(statut = statut, sortie = as.character(sortie))
}

etat_arbre <- function(racine) {
  haut <- lire_git(racine, "rev-parse", "--show-toplevel")
  tete <- lire_git(racine, "rev-parse", "HEAD")
  etat <- lire_git(racine, "status", "--porcelain")
  non_consigne <- function(motif) list(consigne = FALSE, tete = NA_character_, modifies = character(0), motif = motif)
  if (is.na(haut$statut) || is.na(tete$statut) || is.na(etat$statut))
    return(non_consigne("git indisponible"))
  if (!identical(haut$statut, 0L) || !identical(tete$statut, 0L) || !identical(etat$statut, 0L) ||
      length(haut$sortie) != 1L || length(tete$sortie) == 0L)
    return(non_consigne(sprintf("hors d\u00e9p\u00f4t git (git rev-parse HEAD, code %s ; git status --porcelain, code %s)",
                                tete$statut, etat$statut)))
  if (!identical(normalizePath(haut$sortie, winslash = "/"), normalizePath(racine, winslash = "/")))
    return(non_consigne(sprintf("racine contenue dans un autre d\u00e9p\u00f4t git (racine de ce d\u00e9p\u00f4t : %s)",
                                haut$sortie)))
  list(consigne = TRUE, tete = tete$sortie[1L], modifies = etat$sortie, motif = NA_character_)
}
