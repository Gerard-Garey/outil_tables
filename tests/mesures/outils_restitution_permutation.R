# -----------------------------------------------------------------------------
#  tests/mesures/outils_restitution_permutation.R : restitution de
#  regle_absolue_permutation.R (issue #510, constats 2 et 3 du /code-review de
#  B55 ; etape (2) de B57, forme du paragraphe 1.60 de
#  docs/feuille-de-route.md)
#
#  Fichier en ASCII seul (commentaires compris) : il est charge par
#  sys.source(), comme outils_biais_lissage.R et outils_etat_arbre.R, par le
#  script de mesure et par tests/unitaires/test_regle_absolue_permutation.R.
#  Il ne calcule aucune grandeur du moteur, n'installe rien, ne tire aucun
#  alea, n'appelle aucun module du package ; il ne fait que lire des verdicts
#  et des ecarts deja calcules par comparer_references(). Les libelles non
#  ASCII s'y ecrivent en echappement \uXXXX.
#
#  admis(v) : verdict admis ("identique" ou "sous tolerance"). Un verdict NA
#  n'est pas admis : c'est un ecart, qui doit etre nomme (plan et chemin),
#  jamais une valeur manquante dans un test logique.
#  lignes_en_ecart(tab) : lignes de tab (colonnes plan, chemin, verdict) dont
#  le verdict n'est pas admis, NA compris (aucune ligne entierement NA).
#  chemins_en_ecart_constat(g, constat) : chemins de g (colonnes chemin,
#  verdict) ni admis ni au verdict de constat ; un verdict NA y est un ecart
#  nomme (%in%, non ==).
#  resumer_cle(x, tol) : pour une cle de classe tol (0 : classe exacte), x
#  etant les lignes de la cle (colonnes ecart, verdict) ; rend list(j, ecart,
#  hors, marge, non_fini, ecart_texte, marge_texte) : j, ligne de l'ecart
#  maximal (la premiere si aucun ecart n'est defini) ; hors, un verdict non
#  admis (NA compris ; jamais NA) ; marge = tol / ecart, NA si hors, si tol =
#  0, si l'ecart est nul ou non defini ; non_fini, verdict autre que NA non
#  admis dont l'ecart fini n'est pas au-dessus de la classe. Un verdict
#  manquant (au moins un NA) se lit "verdict manquant" et "NON EVALUE !", classe
#  exacte comprise : l'echec de la mesure reste leve par hors. Un ecart non
#  defini sur un chemin admis se lit "sans objet" : cas defensif, dans le mode
#  497 un ecart NA ne peut venir que d'un type non double, et ces chemins n'ont
#  pas de cle (comparer_references).
#  texte_ecart_max(ecart) : ecart maximal d'une classe, "sans objet" quand
#  aucune de ses cles n'a d'ecart defini (jamais -Inf).
# -----------------------------------------------------------------------------

admis <- function(v) !is.na(v) & (v == "identique" | grepl("^sous tol", v, useBytes = TRUE))

lignes_en_ecart <- function(tab) tab[!admis(tab$verdict), , drop = FALSE]

chemins_en_ecart_constat <- function(g, constat) g$chemin[!(admis(g$verdict) | g$verdict %in% constat)]

resumer_cle <- function(x, tol) {
  stopifnot(nrow(x) >= 1L)
  j <- if (all(is.na(x$ecart))) 1L else which.max(x$ecart)
  ecart <- x$ecart[j]
  hors <- any(!admis(x$verdict))
  sans_verdict <- anyNA(x$verdict)
  marge <- if (tol > 0 && !hors && !is.na(ecart) && ecart > 0) tol / ecart else NA_real_
  # "non fini" : verdict d'ecart dont l'ecart fini est sous la classe (ou non defini), un element non fini le met en ecart.
  non_fini <- hors && !sans_verdict && !isTRUE(ecart > tol)
  list(j = j, ecart = ecart, hors = hors, marge = marge, non_fini = non_fini,
       ecart_texte = if (sans_verdict) "verdict manquant" else if (non_fini) "non fini"
                     else if (is.na(ecart)) "sans objet" else sprintf("%.3g", ecart),
       marge_texte = if (sans_verdict) "NON \u00c9VALU\u00c9 !"
                     else if (tol == 0) (if (!hors) "exacte : 0 OK" else "ECART NON NUL")
                     else if (hors) "HORS CLASSE !"
                     else if (is.na(ecart)) "sans objet"
                     else if (ecart == 0) "infinie (0)"
                     else sprintf("%.3g%s", marge, if (marge < 10) " <10 !" else ""))
}

texte_ecart_max <- function(ecart) {
  e <- ecart[!is.na(ecart)]
  if (length(e)) sprintf("%.3g", max(e)) else "sans objet"
}
