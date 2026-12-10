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
#  valeurs_non_exercees(valeurs) (#509, ADR 0009, seconde annotation du
#  09/12/2026, (b)) : valeurs, liste de vecteurs (valeurs nominales comparees,
#  un vecteur par chemin et par plan de la cle, elements couverts par la regle
#  absolue exclus) ; TRUE si aucune valeur comparee n'est non nulle, c'est-a-dire
#  si toutes valent 0 ou NA (NaN compris) ou s'il n'y en a aucune : l'ecart
#  nul n'y prouve rien, la cle n'est pas exercee. Un Inf ou une valeur non
#  nulle, un seul suffit, rend la cle exercee. Ce n'est pas un constat.
#  resumer_cle(x, tol, exercee) : exercee = FALSE (cle non exercee) et ecart nul
#  sur un chemin admis : marge_texte "non exercee" (libelle avec accent en
#  echappement), a la place de "infinie (0)" ; en classe exacte, "exacte : 0 OK,
#  non exercee". Sans effet si l'ecart n'est pas nul ou si le chemin est en
#  ecart ; champ non_exercee rendu.
#  texte_marge_classe(ecart, t, non_exercee, sans_verdict, non_fini) : marge
#  t / ecart d'une cle a la classe t (classe voisine de celle en vigueur dans
#  les tables de marges de #496 et #509), en %.3g ("Inf" si l'ecart est nul, NA
#  si non defini) ; "non exercee" (accent en echappement) seulement si
#  non_exercee (champ de resumer_cle(), deja garde : chemin admis et ecart nul)
#  et ecart nul : une cle dont les nominaux sont nuls mais dont l'ecart n'est pas
#  nul s'affiche en ecart. Comme resumer_cle() : sans_verdict (champ de
#  resumer_cle(), au moins un verdict NA) se lit "NON EVALUE !" et non_fini (champ
#  de resumer_cle() : verdict non admis dont l'ecart fini n'est pas au-dessus de
#  la classe en vigueur) "HORS CLASSE !" ; une marge chiffree n'y aurait aucun
#  sens (ecart nul ou NA, ou element non fini qui reste en ecart a toute classe).
#  Une cle hors classe dont l'ecart fini depasse la classe en vigueur garde sa
#  marge chiffree a la classe voisine (elle peut y etre admise). Les deux
#  arguments valent FALSE par defaut.
#  cles_exactes_en_ecart(tab, perimetre, constats) : cles de classe exacte
#  (tolerance 0) de tab (colonnes plan, chemin, cle, tolerance, verdict) hors
#  perimetre (vecteur de cles) dont un verdict n'est pas admis (NA compris), sans
#  doublon ; les couples (plan, chemin) de constats (data.frame plan, chemin :
#  CONSTATS_HORS_PLATEFORME, regime de constat declare) sont exclus.
#  balayage_marges(tab, seuil) : cles de tab (colonnes plan, graine, cle,
#  tolerance, ecart, verdict ; toutes les cles de TOLERANCES des plans mesures)
#  de classe non exacte dont l'ecart est hors classe (verdict non admis) ou dont
#  la marge tol / ecart est inferieure a seuil ; une ligne par cle (cle, tol,
#  ecart, marge, hors, plan, graine du maximum), triee par marge croissante
#  (hors classe d'abord) ; data.frame vide aux memes colonnes si aucune.
# -----------------------------------------------------------------------------

admis <- function(v) !is.na(v) & (v == "identique" | grepl("^sous tol", v, useBytes = TRUE))

lignes_en_ecart <- function(tab) tab[!admis(tab$verdict), , drop = FALSE]

chemins_en_ecart_constat <- function(g, constat) g$chemin[!(admis(g$verdict) | g$verdict %in% constat)]

resumer_cle <- function(x, tol, exercee = TRUE) {
  stopifnot(nrow(x) >= 1L)
  j <- if (all(is.na(x$ecart))) 1L else which.max(x$ecart)
  ecart <- x$ecart[j]
  hors <- any(!admis(x$verdict))
  sans_verdict <- anyNA(x$verdict)
  marge <- if (tol > 0 && !hors && !is.na(ecart) && ecart > 0) tol / ecart else NA_real_
  # "non fini" : verdict d'ecart dont l'ecart fini est sous la classe (ou non defini), un element non fini le met en ecart.
  non_fini <- hors && !sans_verdict && !isTRUE(ecart > tol)
  non_exercee <- !exercee && !hors && !is.na(ecart) && ecart == 0
  list(j = j, ecart = ecart, hors = hors, marge = marge, non_fini = non_fini, non_exercee = non_exercee,
       sans_verdict = sans_verdict,
       ecart_texte = if (sans_verdict) "verdict manquant" else if (non_fini) "non fini"
                     else if (is.na(ecart)) "sans objet" else sprintf("%.3g", ecart),
       marge_texte = if (sans_verdict) "NON \u00c9VALU\u00c9 !"
                     else if (tol == 0) (if (!hors) (if (non_exercee) "exacte : 0 OK, non exerc\u00e9e" else "exacte : 0 OK") else "ECART NON NUL")
                     else if (hors) "HORS CLASSE !"
                     else if (is.na(ecart)) "sans objet"
                     else if (non_exercee) "non exerc\u00e9e"
                     else if (ecart == 0) "infinie (0)"
                     else sprintf("%.3g%s", marge, if (marge < 10) " <10 !" else ""))
}

texte_ecart_max <- function(ecart) {
  e <- ecart[!is.na(ecart)]
  if (length(e)) sprintf("%.3g", max(e)) else "sans objet"
}

valeurs_non_exercees <- function(valeurs) {
  all(vapply(valeurs, function(v) all(is.na(v) | v == 0), NA))
}

balayage_marges <- function(tab, seuil) {
  vide <- data.frame(cle = character(0), tol = numeric(0), ecart = numeric(0), marge = numeric(0), hors = logical(0),
                     plan = character(0), graine = integer(0), stringsAsFactors = FALSE)
  tab <- tab[!is.na(tab$tolerance) & tab$tolerance > 0, , drop = FALSE]
  if (!nrow(tab)) return(vide)
  lignes <- lapply(split(tab, tab$cle), function(x) {
    rs <- resumer_cle(x, x$tolerance[1L])
    if (!(rs$hors || (!is.na(rs$marge) && rs$marge < seuil))) return(NULL)
    data.frame(cle = x$cle[1L], tol = x$tolerance[1L], ecart = rs$ecart, marge = rs$marge, hors = rs$hors,
               plan = x$plan[rs$j], graine = x$graine[rs$j], stringsAsFactors = FALSE)
  })
  r <- do.call(rbind, lignes)
  if (is.null(r)) return(vide)
  rownames(r) <- NULL
  r[order(!r$hors, r$marge, r$cle), , drop = FALSE]
}

texte_marge_classe <- function(ecart, t, non_exercee, sans_verdict = FALSE, non_fini = FALSE) {
  if (sans_verdict) return("NON \u00c9VALU\u00c9 !")
  if (non_fini) return("HORS CLASSE !")
  if (non_exercee && !is.na(ecart) && ecart == 0) return("non exerc\u00e9e")
  sprintf("%.3g", if (is.na(ecart)) NA_real_ else if (ecart > 0) t / ecart else Inf)
}

cles_exactes_en_ecart <- function(tab, perimetre, constats = data.frame(plan = character(0), chemin = character(0))) {
  declare <- paste(tab$plan, tab$chemin, sep = "\001") %in% paste(constats$plan, constats$chemin, sep = "\001")
  k <- !is.na(tab$tolerance) & tab$tolerance == 0 & !(tab$cle %in% perimetre) & !admis(tab$verdict) & !declare
  unique(tab$cle[k])
}
