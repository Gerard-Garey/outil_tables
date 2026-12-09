# -----------------------------------------------------------------------------
#  tests/mesures/tolerance_optimisation.R : mesure de la classe de tolérance
#  `optimisation` des grandeurs issues d'un calcul itératif ou d'une
#  optimisation (issue #225, commit (3) de B19 ; ADR 0017, points 8.2 et 8.3 ;
#  spécification de forme (0')(b) d'actuary-approfondi, § 6 ; décision du
#  mainteneur du 11/11/2026, option (delta), M416)
#
#  Hors des batteries et hors CI (aucun seuil ; mesure consignée dans le
#  commit). Plans : ceux prévus pour R16 (entrée `reference`, WH (b), lambda
#  choisi par la LAML sur [1, 1e12], z = 3, validation lissee, graine
#  22011202) et R17 (entrée `agregats_reference`, convention
#  dernier_anniversaire, WH (b), lambda déclaré 1e7, validation lissee,
#  graine 22011203), recopiés de la spécification (§ 5) ; ils ne sont pas
#  encore dans plans_reference() (création des références à l'étape (R)).
#
#  Perturbations, sans aucun crochet de test dans le code de production :
#   (i)   borne a de intervalle_lissage (R16) multipliée par (1 + 2^-52) et
#         par (1 - 2^-52) ;
#   (ii)  borne b de même ;
#   (iii) lambda déclaré de R17 multiplié par (1 ± 2^-52) ;
#   (iv)  lignes de `donnees` permutées (R16 et R17 ; l'agrégation de
#         l'exposition en dépend : sommes dans un autre ordre), graines de
#         permutation 22028701 (R16) et 22028702 (R17), réserve k = 7 de la
#         plage de la porteuse (tests/controles/graines_admises.csv).
#  Mesure : pour chaque grandeur double de etapes/lissage et de
#  etapes/validation (feuilles des listes, colonnes des data.frame), écart
#  relatif maximal |a - b| / max(|a|, |b|) entre l'exécution nominale et
#  chaque exécution perturbée (définition de comparer_references(),
#  tests/reference/outils_reference.R) ; changement de signe compté à part
#  (la comparaison des références l'exige). Les résidus de conservation,
#  nuls à la convergence près, sont rapportés à part : leur écart relatif
#  n'a pas de sens (valeurs de l'ordre de l'arrêt de l'algorithme).
#  Valeur proposée (spécification, § 6) : plus petite classe décimale >= 10 x
#  l'écart relatif maximal des chemins `lissage/*` (hors résidus) ; les
#  chemins de la validation gardent 1e-12 (option (delta)) : leur écart est
#  imprimé pour contrôle.
#
#  Extension à R18 (#430 ; spécification d'actuary-approfondi, commentaire
#  7324853735 de l'issue #430, § 3 « Tolérances » ; préalable à l'étape (R1)
#  de B46) : plan R18 de plans_reference() (plan de R15, Whittaker-Henderson
#  (a) à h = 1e4 déclaré, plus la fermeture de Denuit-Goderniaux), entrée
#  `reference`, objet nominal recalculé (R18 n'a pas encore de fichier de
#  référence, SANS_REFERENCE). Perturbations, même règle (aucun crochet) :
#   (v)   h déclaré de R18 multiplié par (1 ± 2^-52) ;
#   (vi)  niveau de la fermeture multiplié par (1 ± 2^-52) (bornes des
#         rapports O/A des groupes) ;
#   (vii) lignes de `donnees` permutées, graine 22028709, réserve k = 7 de la
#         plage de la porteuse B19 (22011200 à 22031199,
#         tests/controles/graines_admises.csv, qui déclare ce fichier ;
#         valeur sans autre occurrence dans le dépôt, donc sans entrée A1).
#  Grandeurs : doubles de `table/` (table finale) et de
#  `etapes/fermeture/resultat/`, avec leur clé et leur classe déclarée dans
#  TOLERANCES (tolerance_de()). Classe proposée par clé de la classe
#  `optimisation` (provisoire, spécification, § 3) : plus petite classe
#  décimale >= 10 x l'écart relatif maximal ; seuil d'arrêt de la
#  spécification : un écart > 1e-4 est signalé (classe nouvelle à créer) ;
#  contrôle que la classe de `intensite` n'est pas plus stricte que celle de
#  `qx` (déclarée et proposée).
#
#  Extension à R19 (#431 ; spécification d'actuary-approfondi, commentaire
#  7337279363 de l'issue #431, § 3 « Tolérances proposées » ; préalable à la
#  régénération (R2) de B46) : plan R19 de plans_reference() (plan de R15
#  avec la fermeture de Kannisto K2), même protocole que R18 : (v) h déclaré
#  × (1 ± 2^-52) ; (vi) niveau de la fermeture × (1 ± 2^-52) (sous K2, il
#  règle aussi les intervalles normaux des paramètres et de la méthode
#  delta, M657) ; (vii) lignes permutées, graine 22028710, réserve k = 7
#  de la plage de la
#  porteuse B19 (tests/controles/graines_admises.csv ; valeur sans autre
#  occurrence dans le dépôt, donc sans entrée A1). Mêmes grandeurs (`table/`
#  et `etapes/fermeture/resultat/`) ; contrôle supplémentaire : la classe de
#  table/intensite_analytique/valeur n'est pas plus stricte que celles de
#  segments/ln_b_estime et segments/c_estime.
#
#  Extension à R20 et à la sensibilité (#432, #433 ; préalable à la
#  régénération (R2) de B46) : plan R20 de plans_reference() (plan de R15
#  avec la procédure de type Coale-Kisker ; spécification
#  d'actuary-approfondi, commentaire 7348410036 de l'issue #433, § 9), même
#  protocole : (v), (vi) et (vii), graine 22028731, réserve k = 7 de la
#  plage de la porteuse B19 (tests/controles/graines_admises.csv ; valeur
#  sans autre occurrence dans le dépôt, donc sans entrée A1) ; sous R20
#  seulement, (viii) force terminale déclarée m_{x_T} × (1 ± 2^-52), qui
#  fixe la courbure (réserve du § 9 sur la courbure près de 0), imprimée
#  avec les autres perturbations et comptée dans les maxima. Restitution par
#  clé de TOLERANCES (écart maximal sur ses chemins) pour les clés de la
#  classe optimisation, marquées par issue : #432 (sensibilite_variantes/ et
#  sensibilite/, sous R18, R19 et R20, hors pente_pivot et courbure), #431,
#  #433 (sept clés : cinq de segments/, deux de sensibilite_variantes/) ; classe 1e-3 confirmée si
#  10 x l'écart maximal <= 1e-3, sinon signalée trop stricte (la classe n'est
#  pas modifiée ici : actuary tranche) ; clés de la classe optimisation de
#  TOLERANCES sous `table/` et `fermeture/` non rencontrées dans le plan ;
#  courbure (R20) : valeur nominale et écart relatif par segment. Contrôle
#  par propriété des séries de Kannisto non tronquées (#432,
#  serie_kannisto_non_tronquee() de R/fermeture.R) : pour chaque ligne de
#  sensibilite_variantes à age_troncature_serie non NA, age_troncature_serie
#  (integer, comparé exactement par la batterie) identique sous chaque
#  perturbation, majorant_reste_relatif <= 2^-52 (critère d'arrêt) et
#  rapport majorant / 2^-52 imprimé (distance au seuil, côté T).
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/tolerance_optimisation.R [R18 | R19 | R20]
#  Sans argument : R16, R17, R18, R19 puis R20 ; `R18`, `R19` ou `R20` : ce
#  plan seul.
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
cat(R.version.string, "\n")
installer_tablexp(RACINE)
local(for (e in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8",
                      keep.source = FALSE)) eval(e, globalenv()))

# --- plans de R16 et R17 (spécification de forme, § 5) ---------------------------

VALIDATION_LISSEE <- list(relation_table = "lissee", plage_ages = c(20, 90), tranches_age = c(20, 50, 70),
                          niveau = 0.95, replications = 999)
avec_lissage <- function(plan, lissage) {
  plan$etapes <- c(plan$etapes[c("donnees", "exposition", "brut")], list(lissage = lissage),
                   plan$etapes["validation"])
  plan
}
LISSAGE_R16 <- list(methode = "wh_poisson", plage_ages = c(20, 90), ordre_difference = 3, critere_lissage = "laml",
                    niveau = 0.95, intervalle_lissage = c(1, 1e12))
LISSAGE_R17 <- list(methode = "wh_poisson", plage_ages = c(20, 90), ordre_difference = 3,
                    critere_lissage = "declare", niveau = 0.95, parametre_lissage = 1e7)
PLAN_R16 <- avec_lissage(plan_reference(validation = VALIDATION_LISSEE, graine = 22011202L), LISSAGE_R16)
PLAN_R17 <- avec_lissage(plan_reference(convention = "dernier_anniversaire", validation = VALIDATION_LISSEE,
                                        graine = 22011203L), LISSAGE_R17)
ENTREE_R16 <- jeu_reference()
ENTREE_R17 <- agregats_reference()

# --- grandeurs doubles d'une étape -----------------------------------------------

# Feuilles doubles de `x` (liste ou data.frame), nommées par leur chemin.
feuilles <- function(x, chemin) {
  if (is.data.frame(x) || is.list(x)) {
    r <- list()
    for (n in names(x)) r <- c(r, feuilles(x[[n]], paste(chemin, n, sep = "/")))
    return(r)
  }
  if (is.double(x)) stats::setNames(list(as.vector(x)), chemin) else list()
}
grandeurs <- function(objet) c(feuilles(objet$etapes$lissage, "lissage"), feuilles(objet$etapes$validation, "validation"))

# Écart relatif maximal par chemin (comparer_references()) et changements de
# signe ; NA si les longueurs diffèrent.
ecarts <- function(a, b) {
  t(vapply(names(a), function(k) {
    u <- a[[k]]; v <- b[[k]]
    if (length(u) != length(v)) return(c(NA_real_, NA_real_))
    d <- which(!(u == v) & is.finite(u) & is.finite(v))
    rel <- if (length(d)) max(abs(u[d] - v[d]) / pmax(abs(u[d]), abs(v[d]))) else 0
    c(rel, sum(sign(u[d]) != sign(v[d])))
  }, c(0, 0)))
}

# --- exécutions -------------------------------------------------------------------

executer <- function(entree, plan) {
  t0 <- proc.time()[["elapsed"]]
  x <- construire_table(entree$donnees, entree$roles, plan)
  list(objet = x, duree = proc.time()[["elapsed"]] - t0)
}
permuter <- function(entree, graine) {
  set.seed(graine, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  entree$donnees <- entree$donnees[sample.int(nrow(entree$donnees)), , drop = FALSE]
  rownames(entree$donnees) <- NULL
  entree
}
u <- 2^-52
perturbe <- function(plan, nom, facteur, k = NULL) {
  v <- plan$etapes$lissage[[nom]]
  if (is.null(k)) v <- v * facteur else v[k] <- v[k] * facteur
  plan$etapes$lissage[[nom]] <- v
  plan
}

ARG <- commandArgs(trailingOnly = TRUE)[1L]
FERMETURES <- if (!is.na(ARG) && ARG %in% c("R18", "R19", "R20")) ARG else c("R18", "R19", "R20")
if (is.na(ARG)) {
  N16 <- executer(ENTREE_R16, PLAN_R16)
  N17 <- executer(ENTREE_R17, PLAN_R17)
  cat(sprintf("Nominal : R16 %.2f s, R17 %.2f s\n", N16$duree, N17$duree))
  s16 <- N16$objet$etapes$lissage$resultat$segments
  cat("R16, lambda choisi par segment :", paste(sprintf("%s = %.17g (%s)", s16$sexe, s16$parametre_lissage, s16$etat),
                                               collapse = " ; "), "\n")

  cas <- list(
    list(nom = "(i) a x (1 + 2^-52), R16", ref = N16, entree = ENTREE_R16,
         plan = perturbe(PLAN_R16, "intervalle_lissage", 1 + u, 1L)),
    list(nom = "(i) a x (1 - 2^-52), R16", ref = N16, entree = ENTREE_R16,
         plan = perturbe(PLAN_R16, "intervalle_lissage", 1 - u, 1L)),
    list(nom = "(ii) b x (1 + 2^-52), R16", ref = N16, entree = ENTREE_R16,
         plan = perturbe(PLAN_R16, "intervalle_lissage", 1 + u, 2L)),
    list(nom = "(ii) b x (1 - 2^-52), R16", ref = N16, entree = ENTREE_R16,
         plan = perturbe(PLAN_R16, "intervalle_lissage", 1 - u, 2L)),
    list(nom = "(iii) lambda x (1 + 2^-52), R17", ref = N17, entree = ENTREE_R17,
         plan = perturbe(PLAN_R17, "parametre_lissage", 1 + u)),
    list(nom = "(iii) lambda x (1 - 2^-52), R17", ref = N17, entree = ENTREE_R17,
         plan = perturbe(PLAN_R17, "parametre_lissage", 1 - u)),
    list(nom = "(iv) lignes permutées, R16", ref = N16, entree = permuter(ENTREE_R16, 22028701L), plan = PLAN_R16),
    list(nom = "(iv) lignes permutées, R17", ref = N17, entree = permuter(ENTREE_R17, 22028702L), plan = PLAN_R17))

  resultats <- NULL
  for (k in cas) {
    p <- executer(k$entree, k$plan)
    e <- ecarts(grandeurs(k$ref$objet), grandeurs(p$objet))
    sp <- p$objet$etapes$lissage$resultat$segments
    cat(sprintf("%s : %.2f s ; lambda %s ; itérations %s\n", k$nom, p$duree,
                paste(sprintf("%.17g", sp$parametre_lissage), collapse = ", "),
                paste(sp$iterations, collapse = ", ")))
    resultats <- rbind(resultats, data.frame(cas = k$nom, chemin = rownames(e), ecart = e[, 1L], signes = e[, 2L],
                                             stringsAsFactors = FALSE))
  }

  # --- restitution ------------------------------------------------------------------

  residu <- grepl("residu_conservation", resultats$chemin)
  lissage <- startsWith(resultats$chemin, "lissage/")
  par_chemin <- function(r) {
    a <- stats::aggregate(cbind(ecart, signes) ~ chemin, data = r, FUN = max, na.action = na.pass)
    a[order(-a$ecart), , drop = FALSE]
  }
  afficher <- function(titre, r) {
    cat("\n", titre, "\n", sep = "")
    a <- par_chemin(r)
    a <- a[a$ecart > 0 | a$signes > 0, , drop = FALSE]
    if (!nrow(a)) { cat("  (aucun écart)\n"); return(invisible(NULL)) }
    for (i in seq_len(nrow(a))) cat(sprintf("  %-70s %.3g%s\n", a$chemin[i], a$ecart[i],
                                            if (a$signes[i] > 0) sprintf(" (%d changement(s) de signe)", a$signes[i]) else ""))
  }
  afficher("Chemins lissage/* (hors résidus), écart relatif maximal sur les huit perturbations :",
           resultats[lissage & !residu, , drop = FALSE])
  afficher("Résidus de conservation (rapportés à part) :", resultats[residu, , drop = FALSE])
  afficher("Chemins validation/* (classe 1e-12 conservée, option (delta)) :", resultats[!lissage, , drop = FALSE])
  cat("\nÉcart maximal par perturbation (lissage/*, hors résidus) :\n")
  m <- tapply(resultats$ecart[lissage & !residu], resultats$cas[lissage & !residu], max, na.rm = TRUE)
  for (n in names(m)) cat(sprintf("  %-34s %.3g\n", n, m[[n]]))
  ecart_max <- max(resultats$ecart[lissage & !residu], na.rm = TRUE)
  classe <- if (ecart_max > 0) 10^ceiling(log10(10 * ecart_max)) else 0
  cat(sprintf("\nÉcart relatif maximal (lissage/*, hors résidus) : %.3g ; classe proposée (plus petite classe décimale >= 10 x l'écart) : %g\n",
              ecart_max, classe))
  cat(sprintf("Écart relatif maximal (validation/*) : %.3g\n", max(resultats$ecart[!lissage], na.rm = TRUE)))
}

# --- R18 (#430), R19 (#431) et R20 (#433) : table finale et étape fermeture -------

GRAINES_PERMUTATION <- c(R18 = 22028709L, R19 = 22028710L, R20 = 22028731L)
classe_txt <- function(v) ifelse(is.na(v), "SANS CLÉ", ifelse(v == CLASSES_TOLERANCE[["optimisation"]], "optimisation (1e-3)",
                                                               ifelse(v == 0, "exacte", sprintf("%g", v))))
perturbe_fermeture <- function(plan, nom, facteur) {
  plan$etapes$fermeture[[nom]] <- plan$etapes$fermeture[[nom]] * facteur
  plan
}
grandeurs_fermeture <- function(objet) c(feuilles(objet$table, "table"),
                                         feuilles(objet$etapes$fermeture$resultat, "fermeture/resultat"))
mesurer_fermeture <- function(id) {
  P <- plans_reference()[[id]]
  plan <- P$plan
  entree <- entrees_des_plans(stats::setNames(list(P), id))[[P$entree]]
  exec <- function(entree, plan) {
    t0 <- proc.time()[["elapsed"]]
    x <- construire_table(entree$donnees, entree$roles, plan, tables_reference = tables_du_plan(P))
    list(objet = x, duree = proc.time()[["elapsed"]] - t0)
  }
  N <- exec(entree, plan)
  cat(sprintf("\nNominal : %s %.2f s ; h déclaré %s ; niveau de la fermeture %.17g ; méthode %s\n", id, N$duree,
              paste(sprintf("%.17g", N$objet$etapes$lissage$resultat$segments$parametre_lissage), collapse = ", "),
              plan$etapes$fermeture$niveau, plan$etapes$fermeture$methode))
  cas <- list(
    list(nom = sprintf("(v) h x (1 + 2^-52), %s", id), entree = entree, plan = perturbe(plan, "parametre_lissage", 1 + u)),
    list(nom = sprintf("(v) h x (1 - 2^-52), %s", id), entree = entree, plan = perturbe(plan, "parametre_lissage", 1 - u)),
    list(nom = sprintf("(vi) niveau x (1 + 2^-52), %s", id), entree = entree, plan = perturbe_fermeture(plan, "niveau", 1 + u)),
    list(nom = sprintf("(vi) niveau x (1 - 2^-52), %s", id), entree = entree, plan = perturbe_fermeture(plan, "niveau", 1 - u)),
    list(nom = sprintf("(vii) lignes permutées, %s", id), entree = permuter(entree, GRAINES_PERMUTATION[[id]]), plan = plan))
  if (plan$etapes$fermeture$methode == "coale_kisker")
    cas <- c(cas, list(
      list(nom = sprintf("(viii) m_{x_T} x (1 + 2^-52), %s", id), entree = entree,
           plan = perturbe_fermeture(plan, "force_terminale", 1 + u)),
      list(nom = sprintf("(viii) m_{x_T} x (1 - 2^-52), %s", id), entree = entree,
           plan = perturbe_fermeture(plan, "force_terminale", 1 - u))))
  # Séries de Kannisto non tronquées (#432) : lignes à age_troncature_serie non NA.
  troncature <- function(objet) {
    v <- objet$etapes$fermeture$resultat$sensibilite_variantes
    v[!is.na(v$age_troncature_serie), intersect(c("sexe", "variante", "methode", "age_fin_table", "age_troncature_serie",
                                                  "majorant_reste_relatif", "etat"), names(v)), drop = FALSE]
  }
  tn <- troncature(N$objet)
  res <- NULL
  t_identique <- character(0)
  ecart_echelle <- list()
  for (k in cas) {
    p <- exec(k$entree, k$plan)
    e <- ecarts(grandeurs_fermeture(N$objet), grandeurs_fermeture(p$objet))
    cat(sprintf("%s : %.2f s ; écart relatif maximal %.3g\n", k$nom, p$duree, max(e[, 1L], na.rm = TRUE)))
    res <- rbind(res, data.frame(cas = k$nom, chemin = rownames(e), ecart = e[, 1L], signes = e[, 2L],
                                 stringsAsFactors = FALSE))
    if (!identical(troncature(p$objet)$age_troncature_serie, tn$age_troncature_serie)) t_identique <- c(t_identique, k$nom)
    # sensibilite/ecart (différence de deux valeurs, annulation) : écart
    # absolu rapporté à |valeur_table_finale| (échelle naturelle), à côté de
    # l'écart relatif de la classe déclarée.
    sa <- N$objet$etapes$fermeture$resultat$sensibilite; sb <- p$objet$etapes$fermeture$resultat$sensibilite
    j <- which(is.finite(sa$ecart) & is.finite(sb$ecart) & sa$valeur_table_finale != 0)
    ecart_echelle[[k$nom]] <- if (length(j)) max(abs(sa$ecart[j] - sb$ecart[j]) / abs(sa$valeur_table_finale[j])) else NA_real_
  }
  a <- stats::aggregate(cbind(ecart, signes) ~ chemin, data = res, FUN = max, na.action = na.pass)
  a <- a[match(unique(res$chemin), a$chemin), , drop = FALSE]
  a$cle <- vapply(a$chemin, function(c_) tolerance_de(c_)$cle, "")
  a$declaree <- vapply(a$chemin, function(c_) tolerance_de(c_)$tol, 0)
  a$proposee <- ifelse(a$ecart > 0, 10^ceiling(log10(10 * a$ecart)), 0)
  cat(sprintf("\n%s, écart relatif maximal par chemin sur les %d perturbations ; classe proposée (plus petite classe décimale >= 10 x l'écart) ; classe déclarée (TOLERANCES) :\n", id, length(cas)))
  for (i in seq_len(nrow(a)))
    cat(sprintf("  %-62s %-9s proposée %-6s déclarée %s%s\n", a$chemin[i], sprintf("%.3g", a$ecart[i]),
                sprintf("%g", a$proposee[i]), classe_txt(a$declaree[i]),
                if (a$signes[i] > 0) sprintf(" (%d changement(s) de signe)", a$signes[i]) else ""))
  cat(sprintf("\n%s, écart maximal par perturbation :\n", id))
  m <- tapply(res$ecart, res$cas, max, na.rm = TRUE)
  for (n in names(m)) {
    x <- res[res$cas == n, , drop = FALSE]
    cat(sprintf("  %-34s %.3g (%s)\n", n, m[[n]], x$chemin[which.max(x$ecart)]))
  }
  opt <- !is.na(a$declaree) & a$declaree == CLASSES_TOLERANCE[["optimisation"]]
  e_opt <- max(a$ecart[opt], na.rm = TRUE)
  cat(sprintf("\n%s, clés de la classe optimisation (%d chemins) : écart relatif maximal %.3g ; classe proposée commune %g\n",
              id, sum(opt), e_opt, if (e_opt > 0) 10^ceiling(log10(10 * e_opt)) else 0))
  depasse <- a$chemin[opt & a$ecart > 1e-4]
  cat("Seuil d'arrêt de la spécification (écart > 1e-4 : classe nouvelle) :",
      if (length(depasse)) paste("DÉPASSÉ :", paste(depasse, collapse = ", ")) else "non atteint", "\n")
  # (viii) change la force terminale déclarée : sa recopie
  # (segments/force_terminale, exacte) change par construction, hors du
  # contrôle.
  rh <- res[!(startsWith(res$cas, "(viii)") & grepl("/force_terminale$", res$chemin)), , drop = FALSE]
  ah <- stats::aggregate(ecart ~ chemin, data = rh, FUN = max, na.action = na.pass)
  ah$declaree <- vapply(ah$chemin, function(c_) tolerance_de(c_)$tol, 0)
  hors <- ah$chemin[!is.na(ah$declaree) & ah$declaree != CLASSES_TOLERANCE[["optimisation"]] & ah$ecart > ah$declaree]
  cat("Chemins hors optimisation au-delà de leur classe déclarée", if (any(startsWith(res$cas, "(viii)")))
      "(hors recopie de la force terminale sous (viii), qui la change par construction)", ":",
      if (length(hors)) paste(hors, collapse = ", ") else "aucun", "\n")
  sans <- a$chemin[is.na(a$declaree)]
  cat("Chemins sans clé :", if (length(sans)) paste(sans, collapse = ", ") else "aucun", "\n")
  iq <- match(c("table/valeurs/qx", "table/valeurs/intensite"), a$chemin)
  cat(sprintf("intensite pas plus stricte que qx : déclarée %s (qx %g, intensite %g) ; proposée %s (qx %g, intensite %g)\n",
              if (a$declaree[iq[2L]] >= a$declaree[iq[1L]]) "oui" else "NON", a$declaree[iq[1L]], a$declaree[iq[2L]],
              if (a$proposee[iq[2L]] >= a$proposee[iq[1L]]) "oui" else "NON", a$proposee[iq[1L]], a$proposee[iq[2L]]))
  ia <- match(c("table/intensite_analytique/valeur", "fermeture/resultat/segments/ln_b_estime",
                "fermeture/resultat/segments/c_estime"), a$chemin)
  if (!is.na(ia[1L]))
    cat(sprintf("intensite_analytique/valeur pas plus stricte que ln_b_estime et c_estime : déclarée %s ; proposée %s (%g contre %g et %g)\n",
                if (a$declaree[ia[1L]] >= max(a$declaree[ia[-1L]])) "oui" else "NON",
                if (a$proposee[ia[1L]] >= max(a$proposee[ia[-1L]])) "oui" else "NON",
                a$proposee[ia[1L]], a$proposee[ia[2L]], a$proposee[ia[3L]]))
  # Par clé de la classe optimisation (#432, #431, #433 : clés provisoires
  # jusqu'à (R2)) : écart maximal sur les chemins de la clé.
  issue_de <- function(cle) ifelse(cle %in% CLES_433, "#433", ifelse(grepl("^fermeture/resultat/sensibilite", cle), "#432",
                            ifelse(cle %in% CLES_431, "#431", "#430")))
  ko <- a[opt, , drop = FALSE]
  pk <- stats::aggregate(ecart ~ cle, data = ko, FUN = max, na.action = na.pass)
  pk$chemins <- as.integer(table(ko$cle)[pk$cle])
  pk$issue <- issue_de(pk$cle)
  pk <- pk[order(pk$issue, -pk$ecart), , drop = FALSE]
  cat(sprintf("\n%s, par clé de la classe optimisation (déclarée 1e-3) : écart relatif maximal ; classe proposée ; verdict (1e-3 confirmée si 10 x écart <= 1e-3) :\n", id))
  for (i in seq_len(nrow(pk)))
    cat(sprintf("  [%s] %-58s %2d chemin(s) %-9s proposée %-6s %s\n", pk$issue[i], pk$cle[i], pk$chemins[i], sprintf("%.3g", pk$ecart[i]),
                sprintf("%g", if (pk$ecart[i] > 0) 10^ceiling(log10(10 * pk$ecart[i])) else 0),
                if (10 * pk$ecart[i] <= CLASSES_TOLERANCE[["optimisation"]]) "1e-3 confirmée" else "1e-3 TROP STRICTE : à soumettre à actuary"))
  for (iss in c("#432", "#431", "#433")) {
    x <- pk[pk$issue == iss, , drop = FALSE]
    if (nrow(x)) cat(sprintf("%s, clés %s de la classe optimisation : %d clé(s) ; écart relatif maximal %.3g (%s) ; %s\n", id, iss, nrow(x),
                             max(x$ecart), x$cle[which.max(x$ecart)],
                             if (all(10 * x$ecart <= CLASSES_TOLERANCE[["optimisation"]])) "classe 1e-3 confirmée pour toutes" else "AU MOINS UNE CLÉ TROP STRICTE"))
  }
  cles_opt <- names(TOLERANCES)[TOLERANCES == CLASSES_TOLERANCE[["optimisation"]] & grepl("^(table|fermeture)/", names(TOLERANCES))]
  absentes <- setdiff(cles_opt, pk$cle)
  cat(sprintf("%s, clés de la classe optimisation sous table/ et fermeture/ non rencontrées (%d) : %s\n", id, length(absentes),
              if (length(absentes)) paste(absentes, collapse = ", ") else "aucune"))
  cat(sprintf("%s, sensibilite/ecart : max |a - b| / |valeur_table_finale| par perturbation : %s\n", id,
              paste(sprintf("%s %.3g", names(ecart_echelle), unlist(ecart_echelle)), collapse = " ; ")))
  # Courbure (R20 ; réserve du § 9 de la spécification de #433) : valeur
  # nominale et écart relatif par élément.
  ic <- match("fermeture/resultat/segments/courbure", names(grandeurs_fermeture(N$objet)))
  if (!is.na(ic)) {
    sg <- N$objet$etapes$fermeture$resultat$segments
    cat(sprintf("%s, courbure nominale par segment : %s ; écart relatif maximal (toutes perturbations) %.3g\n", id,
                paste(sprintf("%s = %.17g", sg$sexe, sg$courbure), collapse = " ; "),
                a$ecart[a$chemin == "fermeture/resultat/segments/courbure"]))
  }
  # Propriété des séries non tronquées (#432).
  cat(sprintf("\n%s, séries de Kannisto non tronquées (sensibilite_variantes, age_troncature_serie non NA) : %d ligne(s)\n", id, nrow(tn)))
  for (i in seq_len(nrow(tn)))
    cat(sprintf("  %s, %s (%s) : T = %d ; majorant_reste_relatif = %.6g ; majorant / 2^-52 = %.4f ; état %s ; majorant <= 2^-52 : %s\n",
                tn$sexe[i], tn$variante[i], tn$methode[i], tn$age_troncature_serie[i], tn$majorant_reste_relatif[i],
                tn$majorant_reste_relatif[i] / 2^-52, tn$etat[i], if (tn$majorant_reste_relatif[i] <= 2^-52) "oui" else "NON"))
  if (nrow(tn))
    cat(sprintf("%s, age_troncature_serie identique sous les %d perturbations : %s\n", id, length(cas),
                if (length(t_identique)) paste("NON :", paste(t_identique, collapse = ", ")) else "oui"))
  invisible(a)
}
# Clés provisoires de #431 (Kannisto K2) et de #433 (Coale-Kisker) dans la
# classe optimisation (outils_reference.R, commentaires de TOLERANCES).
CLES_431 <- c("table/intensite_analytique/valeur", paste0("fermeture/resultat/", c(
  "segments/ln_b_estime", "segments/erreur_type_ln_b", "segments/erreur_type_c", "segments/covariance_ln_b_c",
  "segments/borne_inf_ln_b", "segments/borne_sup_ln_b", "segments/borne_inf_c", "segments/borne_sup_c",
  "segments/deviance", "segments/survie_loi_fin_sur_raccordement", "ajustement_ages/force_cellule",
  "ajustement_ages/borne_inf_force_cellule", "ajustement_ages/borne_sup_force_cellule", "ajustement_ages/attendus",
  "ajustement_ages/residu_pearson", "ajustement_ages/residu_deviance")))
CLES_433 <- c(paste0("fermeture/resultat/segments/", c("force_ancrage", "force_debut_fenetre_pente",
                                                      "force_fin_fenetre_pente", "pente_pivot", "courbure")),
              paste0("fermeture/resultat/sensibilite_variantes/", c("pente_pivot", "courbure")))
for (id in FERMETURES) mesurer_fermeture(id)
bilan(code_sortie = FALSE)
