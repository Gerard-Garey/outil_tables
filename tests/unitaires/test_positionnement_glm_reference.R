# -----------------------------------------------------------------------------
#  tests/unitaires/test_positionnement_glm_reference.R : étape
#  `positionnement`, méthode 3 (GLM de Poisson avec référence, lien log,
#  décalage ln E^c, covariable z = ln mu~, sans terme en t ; issue #589 ;
#  décisions M1050 à M1055 ; avis de forme (0'') de B65, G1 à G9, accepté
#  par le mainteneur le 17/12/2026, P1 à P8 ; docs/feuille-de-route.md,
#  § 1.68), et validation de la table positionnée sous la relation
#  `positionnee` après un positionnement glm_reference (G3)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : constantes, catalogue, motifs et ordre des
#    refus, états, forme de l'objet, mentions du rapport ;
#  - identité exacte : force et attendus de la table positionnée lus tels
#    quels par la validation, reproductibilité de deux exécutions, rejeu ;
#  - témoin exact (critère 2 de #589) : score nul à l'optimum, somme D =
#    somme m^ par segment (équation du score de beta0, lien canonique),
#    l^_3 >= l^_1, départ à la solution de la méthode 1, second départ,
#    demi-pas, Gompertz non identifiable, par_annee empilé égal à l'agrégé ;
#  - recoupement indépendant par `stats` (priorité base, en CI ; critère 4
#    de #589) : stats::glm(family = poisson, offset = log(E^c)) ; l^_1 par
#    stats::glm à décalage ln A_c ; diagnostics de colinéarité par stats::lm
#    pondéré et kappa(exact = TRUE) (critère 3) ;
#  - référence réaliste (critère 3 de #589) : TD 88-90 (ensemble) et TH
#    00-02 (segment H) embarquées, portefeuilles simulés sous la loi vraie
#    ln mu = beta0 + beta1 ln mu~ + beta2 x, graines 22311219 et 22311220
#    (TD 88-90), 22311221 et 22311222 (TH 00-02) ; constat sur un jeu
#    (statistique de Wald jointe des trois coefficients contre la loi vraie
#    inférieure à qchisq(0,999 ; 3)), sans référence de non-régression
#    (étape (R) de B65).
# -----------------------------------------------------------------------------

D <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
erreur_de <- function(expr) tryCatch({ force(expr); NULL }, error = function(e) e)
controle <- function(r, module, motif) {
  if (is.null(r)) return("aucun refus levé")
  if (!identical(r$module, module)) return(sprintf("module « %s » au lieu de « %s »", r$module, module))
  if (!identical(r$motif, motif)) return(sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  TRUE
}
tous <- function(...) {
  l <- list(...)
  for (n in names(l)) if (!isTRUE(l[[n]])) return(paste(n, ":", l[[n]]))
  TRUE
}
programmation <- function(e) {
  if (!is.null(e) && !inherits(e, "refus_tablexp") && grepl("erreur de programmation", conditionMessage(e), fixed = TRUE))
    TRUE
  else "pas d'erreur de programmation"
}
# Recoupement (critère 4 de #589) : stats::glm de Poisson, lien log,
# décalage ln E^c, plan (1, z, x) ; erreurs types de summary() (dispersion 1
# sous poisson).
recoupement_glm <- function(D, E, z, x) {
  g <- stats::glm(D ~ z + x, family = stats::poisson(), offset = log(E),
                  control = stats::glm.control(epsilon = 1e-14, maxit = 100))
  list(coefficients = unname(stats::coef(g)), erreur_type = unname(sqrt(diag(stats::vcov(g)))),
       covariance = unname(stats::vcov(g)), deviance = stats::deviance(g), attendus = unname(stats::fitted(g)),
       log_vraisemblance = as.numeric(stats::logLik(g)))
}
z_de <- function(q) log(-log1p(-q))
PG <- tablexp:::PARAMETRES_ESTIMES_POSITIONNEMENT

# --- A. Constantes, catalogue, statuts (valeur calculée à la main) ----------------

verifier("A METHODES_POSITIONNEMENT = smr, brass, glm_reference (G1, dans cet ordre) ; PARAMETRES_ESTIMES_POSITIONNEMENT = (1, 2, 3) nommés ; [[glm_reference]] = 3L", {
  identical(tablexp:::METHODES_POSITIONNEMENT, c("smr", "brass", "glm_reference")) &&
    identical(PG, c(smr = 1L, brass = 2L, glm_reference = 3L)) && identical(PG[["glm_reference"]], 3L)
})
verifier("A REFERENCE_METHODE_POSITIONNEMENT_GLM_REFERENCE : note II1291-12 v1.7, SHA-256, § 3.3, p. 6-7/13, référence de place, marquée UTF-8 ; constantes des méthodes 1 et 2 inchangées (P8)", {
  r <- tablexp:::REFERENCE_METHODE_POSITIONNEMENT_GLM_REFERENCE
  grepl("II1291-12 v1.7", r, fixed = TRUE) &&
    grepl("93537ddb13bf3c989f186b3d7676976e8759d5b6ca106910c8ab66cd0e4e6dce", r, fixed = TRUE) &&
    grepl("§ 3.3, p. 6-7/13", r, fixed = TRUE) && grepl("référence de place", r, fixed = TRUE) &&
    identical(Encoding(r), "UTF-8") && grepl("§ 3.1, p. 3/13", tablexp:::REFERENCE_METHODE_POSITIONNEMENT, fixed = TRUE) &&
    grepl("§ 3.2, p. 5/13", tablexp:::REFERENCE_METHODE_POSITIONNEMENT_BRASS, fixed = TRUE)
})
verifier("A PARAMETRES_ETAPES$positionnement : domaine de methode « smr (méthode 1), brass (méthode 2), glm_reference (méthode 3) » ; controler_parametres_positionnement() admet glm_reference ; message de methode_invalide (G1) citant les trois valeurs", {
  p <- tablexp:::PARAMETRES_ETAPES$positionnement
  r <- refus_de(tablexp:::controler_parametres_positionnement("glm_poisson", "t", c(50, 60), 0.95))
  tous(domaine = if (identical(p$domaine[p$parametre == "methode"],
                               "smr (méthode 1), brass (méthode 2), glm_reference (méthode 3)")) TRUE else "domaine",
       admis = if (is.null(refus_de(tablexp:::controler_parametres_positionnement("glm_reference", "t", c(50, 60), 0.95))))
                 TRUE else "glm_reference refusé",
       refus = controle(r, "positionnement", "methode_invalide"),
       message = if (!is.null(r) && identical(conditionMessage(r), paste(
         "La méthode de positionnement (methode) doit être une chaîne unique, sans attribut, prise dans « smr »,",
         "« brass », « glm_reference », sans défaut (E2.12)."))) TRUE else "message")
})
SG <- tablexp:::selon_etat_de(tablexp:::STATUTS_POSITIONNEMENT_GLM_REFERENCE_PAR_ETAT_DE, "tete")
verifier("A élément tete de STATUTS_POSITIONNEMENT_GLM_REFERENCE_PAR_ETAT_DE : (table, grandeur) uniques ; mention d'indépendance (intervalle) sur les deux bornes asymptotiques (M278), (tests) sur la p du rapport de vraisemblance ; bornes exactes « sans objet » ; estimation : maximum de vraisemblance, approximation numérique ; somme m^ = O exacte au maximum de vraisemblance (statut de ajustement/attendus) ; aucune attribution d'auteur (M200) ; élément contrat sans « décès »", {
  st <- function(t, g) SG$statut[SG$table == t & SG$grandeur == g]
  mention <- paste("unités d'observation indépendantes ; sous l'unité contrat, les décès sont sur-dispersés et",
                   "l'intervalle est trop étroit à attendus grands (résultat asymptotique), l'écart de couverture étant",
                   "de sens non établi en général à petits attendus")
  sc <- tablexp:::selon_etat_de(tablexp:::STATUTS_POSITIONNEMENT_GLM_REFERENCE_PAR_ETAT_DE, "contrat")
  tous(uniques = if (!anyDuplicated(paste(SG$table, SG$grandeur)) && all(nzchar(SG$statut))) TRUE else "doublons",
       bornes = if (all(endsWith(c(st("table_positionnee", "borne_inf_asymptotique"),
                                   st("table_positionnee", "borne_sup_asymptotique")), mention))) TRUE else "mention",
       rapport = if (endsWith(st("rapport_vraisemblance", "p_asymptotique"),
                              tablexp:::mention_independance("tests", etat_de = "tete"))) TRUE else "mention tests",
       sans_objet = if (all(startsWith(c(st("table_positionnee", "borne_inf_exacte"),
                                         st("table_positionnee", "borne_sup_exacte")), "sans objet"))) TRUE
                    else "sans objet",
       estimation = if (startsWith(st("coefficients", "estimation"), "maximum de vraisemblance") &&
                        grepl("approximation numérique", st("coefficients", "estimation"), fixed = TRUE)) TRUE
                    else "estimation",
       somme = if (grepl("égale à O par l'équation du score de beta0", st("ajustement", "attendus"), fixed = TRUE) &&
                   grepl("résultat exact au maximum de vraisemblance", st("ajustement", "attendus"), fixed = TRUE)) TRUE
               else "somme m^",
       auteur = if (!any(grepl("Liddell|Garwood|Byar|Wilson|Hilferty|Brass|Belsley|Haberman|Gompertz", SG$statut))) TRUE
                else "attribution",
       contrat = if (!any(grepl("décès", sc$statut, fixed = TRUE)) && identical(sc[1:2], SG[1:2])) TRUE else "contrat")
})
verifier("A statuts de validation sous glm_reference : mêmes (statistique, grandeur, sous_h0) que la relation independante ; p asymptotiques de X2 et G2 à n - p S (3 sous glm_reference) ; SMR : O - A = 0 à la convergence près, grandeurs sous H0 contraint_par_positionnement ; sous-groupes : règle C1 (segments entiers ou saturés) ; jeu brass inchangé", {
  sv <- tablexp:::statuts_validation
  g <- sv("positionnee", "tete", "glm_reference")
  b <- sv("positionnee", "tete", "brass")
  a <- sv("independante", "tete", NULL)
  st <- function(s_, gr) g$statut[g$statistique == s_ & g$grandeur == gr]
  tous(jeu = if (identical(g, tablexp:::selon_etat_de(tablexp:::STATUTS_VALIDATION_POSITIONNEE_GLM_REFERENCE_PAR_ETAT_DE,
                                                      "tete"))) TRUE else "jeu",
       lignes = if (identical(a[c("statistique", "grandeur", "sous_h0")], g[c("statistique", "grandeur", "sous_h0")]))
                  TRUE else "lignes",
       ddl = if (grepl("3 sous glm_reference", st("khi2_pearson", "ddl"), fixed = TRUE)) TRUE else "ddl",
       p = if (identical(st("khi2_pearson", "p_asymptotique"), b$statut[b$statistique == "khi2_pearson" &
                                                                       b$grandeur == "p_asymptotique"])) TRUE else "p",
       smr = if (grepl("O - A = 0 à la convergence près", st("smr", "ecart"), fixed = TRUE) &&
                 grepl("état contraint_par_positionnement", st("smr", "p_centrale"), fixed = TRUE) &&
                 !grepl("non_etabli", st("smr", "p_centrale"), fixed = TRUE)) TRUE else "smr",
       sous_groupes = if (grepl("toutes les cellules retenues de ce segment ou dont ce segment est saturé",
                                st("sous_groupes", "smr"), fixed = TRUE)) TRUE else "sous-groupes",
       brass = if (identical(b, tablexp:::selon_etat_de(tablexp:::STATUTS_VALIDATION_POSITIONNEE_BRASS_PAR_ETAT_DE, "tete")) &&
                   !any(grepl("glm_reference", b$statut, fixed = TRUE))) TRUE else "brass")
})

# --- B. Ajustement (témoins exacts et recoupement, critères 2 à 4) -------------------
# Jeu S, écrit à la main : âges 50 à 59, E^c, D ; référence
# q~ = 1 - exp(-exp(-9 + 0,08 x + 0,0015 (x - 55)^2)) (ln mu~ non affine en x).

S <- data.frame(age = 50:59, E = c(800, 900, 1000, 1100, 1200, 1150, 1050, 950, 850, 750),
                D = c(5, 7, 6, 10, 12, 14, 13, 16, 15, 17))
qs <- function(a) 1 - exp(-exp(-9 + 0.08 * a + 0.0015 * (a - 55)^2))
S$q <- qs(S$age)
S$z <- z_de(S$q)
S$A <- S$E * -log1p(-S$q)
TH_S <- sum(S$D) / sum(S$A)
XB <- cbind(1, S$z, S$age)
FS <- tablexp:::ajuster_glm_reference(S$z, S$age, S$E, S$D, TH_S)
G_S <- recoupement_glm(S$D, S$E, S$z, S$age)
verifier("B ajustement, jeu S : convergence, aucun motif, itérations au plus 100 (integer), demi-pas restitués ; centre et échelle = moyenne et écart type de (z, x)", {
  identical(FS$convergence, TRUE) && is.na(FS$motif) && is.integer(FS$iterations) && FS$iterations <= 100L &&
    is.integer(FS$demi_pas) && identical(FS$centre, c(mean(S$z), mean(as.numeric(S$age)))) &&
    identical(FS$echelle, c(stats::sd(S$z), stats::sd(as.numeric(S$age))))
})
verifier("B témoin exact : score nul à l'optimum dans la paramétrisation de la note, |X'(D - m^)| <= 1e-8 |X|'D colonne par colonne (X = (1, z, x)) ; score du socle (coordonnées internes, (D - m^) (dmu/deta) / mu, dmu/deta = mu) recalculé par X*'(D - m^) à 1e-12 somme D près en absolu", {
  s <- drop(crossprod(XB, S$D - FS$attendus))
  ech <- drop(crossprod(abs(XB), S$D))
  si <- drop(crossprod(tablexp:::plan_glm_reference(S$z, S$age, FS), S$D - FS$attendus))
  tous(score = if (all(abs(s) <= 1e-8 * ech)) TRUE else paste("score", paste(signif(s / ech, 3), collapse = " ")),
       interne = proche(FS$score, si, 0, 1e-12 * sum(S$D)))
})
verifier("B témoin exact : somme D = somme m^ (équation du score de beta0, lien canonique avec constante) à 1e-10 près en relatif (critère d'arrêt 1e-10 en déviance relative)", {
  proche(sum(FS$attendus), sum(S$D), 1e-10, 0)
})
verifier("B témoin exact : l^_3 >= l^_1 (méthode smr sous-modèle exact beta1 = 1, beta2 = 0 ; départ à sa solution, déviance non croissante)", {
  l1 <- sum(stats::dpois(S$D, TH_S * S$A, log = TRUE))
  if (FS$log_vraisemblance >= l1) TRUE else paste("l3 - l1 =", FS$log_vraisemblance - l1)
})
verifier("B témoin exact du départ (G4) : données exactement proportionnelles à la référence (E^c = D / (theta mu~), theta = 1,3) -> l'ajustement de la méthode smr est l'optimum : convergence en une itération, coefficients (ln 1,3 ; 1 ; 0) à 1e-10 près en absolu, déviance nulle à 1e-12 près", {
  d <- c(5, 7, 6, 10, 12, 14, 13, 16, 15, 17)
  mu <- -log1p(-S$q)
  e <- d / (1.3 * mu)
  f <- tablexp:::ajuster_glm_reference(S$z, S$age, e, d, sum(d) / sum(e * mu))
  tous(conv = if (isTRUE(f$convergence) && identical(f$iterations, 1L)) TRUE else paste("itérations", f$iterations),
       coef = proche(f$coefficients, c(log(1.3), 1, 0), 0, 1e-10),
       deviance = proche(f$deviance, 0, 0, 1e-12))
})
verifier("B témoin exact : second départ dans les coordonnées internes (0 ; 0 ; 0) -> mêmes estimations internes à 1e-8 près en relatif", {
  f2 <- tablexp:::ajuster_poisson_lien(tablexp:::plan_glm_reference(S$z, S$age, FS), S$E, S$D,
                                       tablexp:::LIENS_POSITIONNEMENT$glm_reference, c(0, 0, 0))
  isTRUE(f2$convergence) && isTRUE(proche(f2$coefficients, FS$coefficients_internes, 1e-8, 0))
})
verifier("B témoin des demi-pas : départ interne (-5 ; 2 ; 2) -> demi-pas effectués (demi_pas > 0 ; mesuré : 10 itérations, 2 demi-pas), convergence, mêmes estimations internes à 1e-10 près en relatif", {
  f <- tablexp:::ajuster_poisson_lien(tablexp:::plan_glm_reference(S$z, S$age, FS), S$E, S$D,
                                      tablexp:::LIENS_POSITIONNEMENT$glm_reference, c(-5, 2, 2))
  tous(conv = if (isTRUE(f$convergence)) TRUE else paste("motif", f$motif),
       demi = if (isTRUE(f$demi_pas > 0L)) TRUE else paste("demi_pas", f$demi_pas),
       coef = proche(f$coefficients, FS$coefficients_internes, 1e-10, 0))
})
# Témoin du socle de #603 (règle V2 de la spécification (0'') de B67,
# M1109, M1110 ; F1 (a), M1116) : jeu S, plan (1, âge centré-réduit), lien
# glm_reference, départ forcé (-5,1201529068348464 ; 0) ; avant #603, le
# premier pas complet est accepté, sa variation relative de déviance est
# sous EPSILON_DEVIANCE_POSITIONNEMENT et la convergence est déclarée après
# 1 itération, déviance 61,310494163311 (lambda^2_I = 47,5 au point rendu,
# seuil 6,1e-9). Optimum de référence indépendant : stats::optim(BFGS,
# reltol 1e-16) de -somme ln P(D ; m), m = E^c exp(X b). Critère : -l^ au
# plus nll_BFGS + seuil / 2 et lambda^2_I = U' I^-1 U au plus le seuil au
# point rendu, seuil = seuil_decrement(EPSILON_DEVIANCE_POSITIONNEMENT,
# déviance rendue, somme D).
X603 <- cbind(1, (S$age - mean(S$age)) / stats::sd(S$age))
verifier("#603 témoin du socle (jeu S, plan (1, âge centré-réduit), glm_reference, départ (-5,1201529068348464 ; 0)) : convergence, plus d'une itération, -l^ au plus nll_BFGS + seuil / 2, lambda^2_I au plus le seuil au point rendu (avant #603 : 1 itération, déviance 61,310494163311) (recoupement par stats::optim)", {
  f <- tablexp:::ajuster_poisson_lien(X603, S$E, S$D, tablexp:::LIENS_POSITIONNEMENT$glm_reference,
                                      c(-5.1201529068348464, 0))
  if (!isTRUE(f$convergence)) return(paste("motif", f$motif))
  nll <- function(b) -sum(stats::dpois(S$D, S$E * exp(drop(X603 %*% b)), log = TRUE))
  o <- stats::optim(c(-4.5, 0.1), nll, method = "BFGS", control = list(reltol = 1e-16, maxit = 1e5))
  seuil <- tablexp:::seuil_decrement(tablexp:::EPSILON_DEVIANCE_POSITIONNEMENT, f$deviance, sum(S$D))
  l2 <- drop(crossprod(f$score, f$covariance %*% f$score))
  tous(convergence = o$convergence == 0L,
       iterations = if (f$iterations > 1L) TRUE else paste("itérations", f$iterations),
       optimum = if (-f$log_vraisemblance <= o$value + seuil / 2) TRUE
                 else sprintf("-l^ - nll_BFGS = %.3g, seuil %.3g", -f$log_vraisemblance - o$value, seuil),
       decrement = if (is.finite(l2) && l2 <= seuil) TRUE else sprintf("lambda^2_I %.3g, seuil %.3g", l2, seuil))
})
# Pouvoir du témoin du socle (#603 ; réserve R-3 d'actuary-approfondi, Q-b
# (a)) : copie d'ajuster_poisson_lien() où decrement_sous_seuil(...) de
# l'expression d'arrêt devient (j == 0L || decrement_sous_seuil(...)), règle
# d'avant #603 ; exactement une substitution exigée, sinon le test échoue.
# Depuis #600 (confirmation de la convergence au point rendu ; M1113,
# glm_reference : poursuite), ce mutant est équivalent sur ce témoin : son
# arrêt après 1 itération (lambda^2_I / seuil = 7,74e9 au point rendu,
# mesuré avant #600) n'est pas confirmé, l'algorithme poursuit et rend
# l'objet du code natif (identical(), mesuré : 6 itérations, déviance
# 0,910778457946319). Le contrôle du pas complet au site du socle reste une
# défense en profondeur ; sur le socle, une régression `j == 0L ||` n'est
# attrapée que par le test de structure « #603 structure de l'arrêt du
# socle » (`sans_j`). Le témoin du lissage
# (tests/unitaires/test_lissage_poisson.R ; spécification (alpha),
# commentaire 7868814274 de la PR #606) n'attrape la mutation qu'au site du
# lissage : il exerce lisser_poisson(), jamais la copie mutée du socle ;
# l'équivalence ci-dessus vaut sur ce témoin.
mutant_603_socle <- function(f) {
  n <- 0L
  aller <- function(x, dans_arret) {
    if (is.call(x)) {
      if (identical(x[[1L]], as.name("<-")) && identical(x[[2L]], as.name("arret"))) dans_arret <- TRUE
      if (dans_arret && identical(x[[1L]], as.name("decrement_sous_seuil"))) {
        n <<- n + 1L
        return(call("(", call("||", quote(j == 0L), x)))
      }
      for (i in seq_along(x)) if (!is.null(x[[i]])) x[[i]] <- aller(x[[i]], dans_arret)
    }
    x
  }
  body(f) <- aller(body(f), FALSE)
  if (n != 1L) stop(sprintf("mutant_603_socle() : %d substitution(s)", n))
  f
}
verifier("#603 témoin de mutation du socle, mutant équivalent depuis #600 (défense en profondeur) : sous la règle d'avant #603 (j == 0L || réintroduit dans l'expression d'arrêt d'une copie d'ajuster_poisson_lien()), le témoin du socle rend un objet identical() à celui du code natif (arrêt après 1 itération non confirmé au point rendu, lambda^2_I / seuil = 7,74e9 mesuré avant #600, poursuite)", {
  g <- tryCatch(mutant_603_socle(tablexp:::ajuster_poisson_lien), error = function(e) conditionMessage(e))
  if (is.character(g)) return(g)
  a <- tablexp:::ajuster_poisson_lien(X603, S$E, S$D, tablexp:::LIENS_POSITIONNEMENT$glm_reference,
                                      c(-5.1201529068348464, 0))
  f <- g(X603, S$E, S$D, tablexp:::LIENS_POSITIONNEMENT$glm_reference, c(-5.1201529068348464, 0))
  if (identical(f, a)) TRUE
  else sprintf("mutant différent du natif (itérations %d et %d) : la confirmation n'est plus atteinte", f$iterations, a$iterations)
})
verifier("#603 structure de l'arrêt du socle (ajuster_poisson_lien()) : une seule expression d'arrêt, sans symbole j, qui garde la condition (!newton || pas_newton) et lit decrement_sous_seuil() une fois ; decrement_sous_seuil() lu exactement trois fois dans le corps (épuisement des demi-pas, arrêt, confirmation au point rendu de #600, confirmee()) (identité exacte)", {
  b <- body(tablexp:::ajuster_poisson_lien)
  a <- list()
  aller <- function(x) if (is.call(x)) {
    if (identical(x[[1L]], as.name("<-")) && identical(x[[2L]], as.name("arret"))) a[[length(a) + 1L]] <<- x[[3L]]
    for (i in seq_along(x)) if (!is.null(x[[i]])) aller(x[[i]])
  }
  aller(b)
  nb <- function(e, s) sum(all.names(e) == s)
  tous(une = length(a) == 1L,
       sans_j = length(a) == 1L && !("j" %in% all.names(a[[1L]])),
       newton = length(a) == 1L && all(c("newton", "pas_newton") %in% all.names(a[[1L]])),
       predicat = length(a) == 1L && nb(a[[1L]], "decrement_sous_seuil") == 1L,
       trois_sites = nb(b, "decrement_sous_seuil") == 3L)
})
verifier("B changement de variables (G4) : coefficients = T b*, covariance = T V* T' recalculés à la main depuis les grandeurs internes (identité à 1e-14 près en relatif) ; information interne = X*'WX*", {
  cz <- FS$centre[1L]; cx <- FS$centre[2L]; sz <- FS$echelle[1L]; sx <- FS$echelle[2L]
  b <- FS$coefficients_internes
  beta <- c(b[1L] - cz * b[2L] / sz - cx * b[3L] / sx, b[2L] / sz, b[3L] / sx)
  Ti <- rbind(c(1, -cz / sz, -cx / sx), c(0, 1 / sz, 0), c(0, 0, 1 / sx))
  xs <- tablexp:::plan_glm_reference(S$z, S$age, FS)
  tous(coef = proche(FS$coefficients, beta, 1e-14, 0),
       cov = proche(FS$covariance, Ti %*% FS$covariance_interne %*% t(Ti), 1e-14, 0),
       info = proche(FS$information, crossprod(xs, FS$attendus * xs), 1e-12, 0))
})
verifier("B recoupement par stats::glm(family = poisson, offset = log(E^c)) (critère 4) : estimations à 1e-8, erreurs types et covariance à 1e-6, déviance à 1e-10, attendus à 1e-8, log-vraisemblance à 1e-10 près en relatif", {
  g <- G_S
  tous(coef = proche(FS$coefficients, g$coefficients, 1e-8, 0),
       se = proche(sqrt(diag(FS$covariance)), g$erreur_type, 1e-6, 0),
       cov = proche(FS$covariance, g$covariance, 1e-6, 0),
       dev = proche(FS$deviance, g$deviance, 1e-10, 0),
       m = proche(FS$attendus, g$attendus, 1e-8, 0),
       l = proche(FS$log_vraisemblance, g$log_vraisemblance, 1e-10, 0))
})

# --- C. Étape positionnement, méthode glm_reference (appel direct) ------------------

EXPO_S <- data.frame(age = S$age, exposition_jours = 0, exposition_centrale = S$E, evenements = as.integer(S$D),
                     sorties_concurrentes = 0L)
T_S <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = qs(40:70)), "S", "importee", "test")
pg <- function(expo = EXPO_S, table = T_S, plage = c(50, 59), segmentation = character(0), par_annee = FALSE, ...) {
  a <- list(exposition = expo, segmentation = segmentation, par_annee = par_annee, convention = "dernier_anniversaire",
            table = table, table_reference = "t", methode = "glm_reference", plage_ages = plage, niveau = 0.95,
            etat_de = "tete")
  m <- list(...)
  a[names(m)] <- m
  do.call(tablexp:::calculer_positionnement, a)
}
RG <- pg()
# Avertissements hors positionnement_ages_sans_cellule_retenue (#592), émis
# une fois, de nombre `nombre` (âges de la plage sans cellule retenue) ; sinon
# tous les avertissements, que le test compare alors à ses attendus et rejette.
hors_etendue <- function(r, nombre) {
  av <- r$avertissements
  i <- av$code == "positionnement_ages_sans_cellule_retenue"
  if (sum(i) != 1L || !identical(av$nombre[i], as.integer(nombre))) return(av)
  av[!i, , drop = FALSE]
}
verifier("C forme de l'objet (G2) : resultat (cellules, coefficients, covariance, ajustement, colinearite, rapport_vraisemblance, table_positionnee, etendue_ages (#592)), sans smr ; parametres (… , parametres_estimes 3L, statuts, reference_methode, constantes, depart)", {
  p <- RG$parametres
  tous(resultat = if (identical(names(RG$resultat), c("cellules", "coefficients", "covariance", "ajustement", "colinearite",
                                                    "rapport_vraisemblance", "table_positionnee", "etendue_ages"))) TRUE
                  else paste(names(RG$resultat), collapse = " "),
       parametres = if (identical(names(p), c("methode", "table_reference", "table_nom", "plage_ages", "niveau",
                                              "convention", "appariement_sexe", "parametres_estimes", "statuts",
                                              "reference_methode", "constantes", "depart"))) TRUE else "noms",
       valeurs = if (identical(p$methode, "glm_reference") && identical(p$parametres_estimes, 3L) && identical(p$statuts, SG) &&
                     identical(p$reference_methode, tablexp:::REFERENCE_METHODE_POSITIONNEMENT_GLM_REFERENCE) &&
                     identical(p$constantes, tablexp:::texte_moteur(tablexp:::CONSTANTES_POSITIONNEMENT))) TRUE
                 else "valeurs",
       depart = if (identical(p$depart, data.frame(beta0 = log(TH_S), beta1 = 1, beta2 = 0))) TRUE
                else paste(capture.output(print(p$depart)), collapse = " "))
})
verifier("C coefficients, covariance, ajustement égaux à ajuster_glm_reference() sur les cellules retenues (identité exacte) ; paramètres beta0, beta1, beta2 ; trois couples de covariance ; ddl = n - 3 integer, dispersion X2 / ddl, état produite", {
  co <- RG$resultat$coefficients; cv <- RG$resultat$covariance; aj <- RG$resultat$ajustement
  tous(coef = if (identical(co$parametre, c("beta0", "beta1", "beta2")) && identical(co$estimation, FS$coefficients) &&
                  identical(co$erreur_type, sqrt(diag(FS$covariance)))) TRUE else "coefficients",
       cov = if (identical(cv$parametre_1, c("beta0", "beta0", "beta1")) && identical(cv$parametre_2, c("beta1", "beta2", "beta2")) &&
                 identical(cv$covariance, FS$covariance[cbind(c(1L, 1L, 2L), c(2L, 3L, 3L))])) TRUE else "covariance",
       aj = if (identical(aj$cellules_retenues, 10L) && identical(aj$observes, as.integer(sum(S$D))) &&
                identical(aj$attendus, sum(FS$attendus)) && identical(aj$deviance, FS$deviance) &&
                identical(aj$log_vraisemblance, FS$log_vraisemblance) && identical(aj$ddl, 7L) &&
                identical(aj$dispersion, FS$khi2_pearson / 7) && identical(aj$etat, "produite")) TRUE else "ajustement")
})
verifier("C diagnostics de colinéarité (G2), recoupés par stats (critère 3) : conditionnement = kappa(exact = TRUE) de W^1/2 X aux colonnes de norme 1 (W = m^), VIF = 1 / (1 - R2) de stats::lm(z ~ x, weights = m^), corr(beta1^, beta2^) = celle de resultat$covariance (identité) ; à 1e-10 près en relatif", {
  co <- RG$resultat$colinearite
  w <- FS$attendus
  m <- sqrt(w) * XB
  m <- sweep(m, 2L, sqrt(colSums(m^2)), "/")
  r2 <- summary(stats::lm(S$z ~ S$age, weights = w))$r.squared
  tous(colonnes = if (identical(names(co), c("conditionnement", "vif_z_x", "correlation_beta1_beta2"))) TRUE else "colonnes",
       kappa = proche(co$conditionnement, kappa(m, exact = TRUE), 1e-10, 0),
       vif = proche(co$vif_z_x, 1 / (1 - r2), 1e-10, 0),
       cor = if (identical(co$correlation_beta1_beta2, RG$resultat$covariance$correlation[3L])) TRUE else "corrélation")
})
verifier("C rapport de vraisemblance (G2), recoupé par stats::glm : l^_1 = logLik de glm(D ~ 1, poisson, offset = ln A_c) à 1e-10 près, l^_3 recopié de l'ajustement, statistique 2 (l^_3 - l^_1) >= 0, ddl 2L, p = pchisq(., 2, lower.tail = FALSE)", {
  rv <- RG$resultat$rapport_vraisemblance
  g1 <- stats::glm(S$D ~ 1, family = stats::poisson(), offset = log(S$A), control = stats::glm.control(epsilon = 1e-14))
  tous(colonnes = if (identical(names(rv), c("log_vraisemblance_smr", "log_vraisemblance_glm_reference", "statistique",
                                             "ddl", "p_asymptotique"))) TRUE else "colonnes",
       l1 = proche(rv$log_vraisemblance_smr, as.numeric(stats::logLik(g1)), 1e-10, 0),
       l3 = if (identical(rv$log_vraisemblance_glm_reference, RG$resultat$ajustement$log_vraisemblance)) TRUE else "l3",
       stat = if (identical(rv$statistique, 2 * (rv$log_vraisemblance_glm_reference - rv$log_vraisemblance_smr)) &&
                  rv$statistique >= 0) TRUE else "statistique",
       recoupe = proche(rv$statistique, 2 * (G_S$log_vraisemblance - as.numeric(stats::logLik(g1))), 1e-8, 0),
       ddl = if (identical(rv$ddl, 2L)) TRUE else "ddl",
       p = if (identical(rv$p_asymptotique, stats::pchisq(rv$statistique, 2, lower.tail = FALSE))) TRUE else "p")
})
verifier("C table positionnée (F4) : mêmes colonnes que sous smr et brass ; qx = 1 - exp(-exp(beta0^ + beta1^ z + beta2^ x)) à 1e-12 près ; bornes exactes NA_real_ ; bornes asymptotiques = images de eta^ -+ z se, se^2 = x'Vx (paramétrisation de la note), à 1e-9 près ; ordre borne_inf < qx < borne_sup ; état produite", {
  tp <- RG$resultat$table_positionnee
  b <- FS$coefficients
  zz <- z_de(tp$qx_reference)
  x <- cbind(1, zz, tp$age)
  eta <- drop(x %*% b)
  se <- sqrt(rowSums((x %*% FS$covariance) * x))
  u <- stats::qnorm(0.975)
  tous(colonnes = if (identical(names(tp), c("age", "qx_reference", "qx", "borne_inf_exacte", "borne_sup_exacte",
                                             "borne_inf_asymptotique", "borne_sup_asymptotique", "etat"))) TRUE
                  else "colonnes",
       qx = proche(tp$qx, -expm1(-exp(eta)), 1e-12, 0),
       exactes = if (identical(tp$borne_inf_exacte, rep(NA_real_, 10L)) && identical(tp$borne_sup_exacte, rep(NA_real_, 10L)))
                   TRUE else "bornes exactes",
       inf = proche(tp$borne_inf_asymptotique, -expm1(-exp(eta - u * se)), 1e-9, 0),
       sup = proche(tp$borne_sup_asymptotique, -expm1(-exp(eta + u * se)), 1e-9, 0),
       ordre = if (all(tp$borne_inf_asymptotique < tp$qx & tp$qx < tp$borne_sup_asymptotique)) TRUE else "ordre",
       etat = if (identical(tp$etat, rep("produite", 10L))) TRUE else paste(tp$etat, collapse = " "))
})
verifier("C cellules (G3) : taux_positionne = exp(eta^) et attendus_positionnes = E^c taux_positionne sur les cellules retenues (identité avec l'ajustement) ; somme des attendus positionnés = ajustement$attendus", {
  ce <- RG$resultat$cellules
  tous(taux = if (identical(ce$taux_positionne, FS$mu)) TRUE else "taux",
       attendus = if (identical(ce$attendus_positionnes, FS$attendus)) TRUE else "attendus",
       somme = if (identical(sum(ce$attendus_positionnes), RG$resultat$ajustement$attendus)) TRUE else "somme")
})
verifier("C statuts : une ligne par colonne de coefficients, covariance, colinearite, rapport_vraisemblance et table_positionnee hors clés et etat, par colonne d'ajustement hors cellules_retenues et etat, pour taux_positionne et attendus_positionnes de cellules, et par colonne de etendue_ages hors clés (#592), dans l'ordre", {
  g <- function(t) SG$grandeur[SG$table == t]
  r <- RG$resultat
  sans <- function(t, hors) setdiff(names(r[[t]]), hors)
  tous(coefficients = if (identical(g("coefficients"), c("estimation", "erreur_type"))) TRUE else "coefficients",
       covariance = if (identical(g("covariance"), c("covariance", "correlation"))) TRUE else "covariance",
       ajustement = if (identical(g("ajustement"), sans("ajustement", c("cellules_retenues", "etat")))) TRUE else "ajustement",
       colinearite = if (identical(g("colinearite"), names(r$colinearite))) TRUE else "colinearite",
       rapport = if (identical(g("rapport_vraisemblance"), names(r$rapport_vraisemblance))) TRUE else "rapport",
       table = if (identical(g("table_positionnee"), sans("table_positionnee", c("age", "etat")))) TRUE else "table",
       cellules = if (identical(g("cellules"), c("taux_positionne", "attendus_positionnes"))) TRUE else "cellules",
       etendue = if (identical(g("etendue_ages"), names(r$etendue_ages))) TRUE else "etendue_ages",
       ordre = if (identical(unique(SG$table), c("coefficients", "covariance", "ajustement", "colinearite",
                                                 "rapport_vraisemblance", "table_positionnee", "cellules",
                                                 "etendue_ages"))) TRUE else "ordre")
})
verifier("C témoin exact : par_annee empilé ≡ agrégé (exposition et décès répartis sur deux années) -> mêmes estimations, mêmes qx, à 1e-7 près en relatif ; déviance de l'empilé au moins celle de l'agrégé", {
  e2 <- rbind(transform(EXPO_S, annee = 2020L, exposition_centrale = 0.4 * S$E, evenements = as.integer(S$D %/% 2)),
              transform(EXPO_S, annee = 2021L, exposition_centrale = 0.6 * S$E,
                        evenements = as.integer(S$D - S$D %/% 2)))
  r2 <- pg(expo = e2, par_annee = TRUE)
  tous(coef = proche(r2$resultat$coefficients$estimation, RG$resultat$coefficients$estimation, 1e-7, 0),
       qx = proche(r2$resultat$table_positionnee$qx, RG$resultat$table_positionnee$qx, 1e-7, 0),
       lignes = if (nrow(r2$resultat$table_positionnee) == 10L && nrow(r2$resultat$cellules) == 20L) TRUE else "lignes",
       deviance = if (r2$resultat$ajustement$deviance >= RG$resultat$ajustement$deviance) TRUE else "déviance")
})
verifier("C reproductibilité : deux exécutions identical()", identical(pg(), RG))
verifier("C segmentation par sexe, table ensemble : un ajustement par segment, égal à l'ajustement du segment seul (identité exacte), y compris diagnostics et rapport de vraisemblance ; départ par segment", {
  e <- rbind(transform(EXPO_S, sexe = "F"), transform(EXPO_S, sexe = "H", evenements = EXPO_S$evenements + 2L))
  r <- pg(expo = e, segmentation = "sexe")
  rh <- pg(expo = transform(EXPO_S, evenements = EXPO_S$evenements + 2L))
  tous(segments = if (identical(r$resultat$ajustement$sexe, c("F", "H")) &&
                      identical(r$resultat$coefficients$sexe, rep(c("F", "H"), each = 3L)) &&
                      identical(r$resultat$colinearite$sexe, c("F", "H")) &&
                      identical(r$parametres$depart$sexe, c("F", "H"))) TRUE else "segments",
       f = if (identical(r$resultat$coefficients$estimation[1:3], RG$resultat$coefficients$estimation)) TRUE else "F",
       h = if (identical(r$resultat$coefficients$estimation[4:6], rh$resultat$coefficients$estimation) &&
               identical(unlist(r$resultat$colinearite[2L, -1L]), unlist(rh$resultat$colinearite[1L, ])) &&
               identical(unlist(r$resultat$rapport_vraisemblance[2L, -1L]), unlist(rh$resultat$rapport_vraisemblance[1L, ])))
             TRUE else "H")
})
verifier("C état qx_arrondi_un : q~ = 1 - 1e-15 à un âge non exposé de la plage -> qx et borne supérieure asymptotique arrondies à 1 (e^eta^ >= 54 ln 2), état qx_arrondi_un, avertissement propre à la méthode citant eta^", {
  t_ <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = replace(qs(40:70), 21L, 1 - 1e-15)), "U",
                        "importee", "test")
  r <- pg(table = t_, plage = c(50, 60))
  tp <- r$resultat$table_positionnee
  a <- hors_etendue(r, 1L)  # âge 60 extrapolé (#592)
  tous(etat = if (identical(tp$etat, c(rep("produite", 10L), "qx_arrondi_un"))) TRUE else paste(tp$etat, collapse = " "),
       un = if (identical(c(tp$qx[11L], tp$borne_sup_asymptotique[11L]), c(1, 1))) TRUE else "valeurs",
       avert = if (identical(a$code, "qx_arrondi_un") &&
                   startsWith(a$message, "Positionnement (méthode glm_reference) : 1 ligne(s) de la table positionnée où") &&
                   grepl("âge 60, eta^ = ", a$message, fixed = TRUE) && grepl("e^eta >= 54 ln 2", a$message, fixed = TRUE))
                 TRUE else "avertissement",
       # Phrase des zéros (#597, point 6 ; avis d'actuary-approfondi).
       phrase = if (grepl("qx_arrondi_un l'emporte", a$message, fixed = TRUE)) TRUE else "phrase des zéros absente")
})
verifier("C état qx_arrondi_zero : décès et expositions du jeu S multipliés par 100, q~ = 1e-300 à un âge non exposé -> eta^ < ln(2^-1075) (environ -745,13) : qx et les deux bornes asymptotiques valent 0 en double précision, état qx_arrondi_zero, force taux_positionne nulle, avertissement de même code citant eta^", {
  t_ <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = replace(qs(40:70), 21L, 1e-300)), "Z",
                        "importee", "test")
  e <- transform(EXPO_S, exposition_centrale = 100 * exposition_centrale, evenements = 100L * evenements)
  r <- pg(expo = e, table = t_, plage = c(50, 60))
  tp <- r$resultat$table_positionnee
  a <- hors_etendue(r, 1L)  # âge 60 extrapolé (#592)
  eta <- sum(c(1, z_de(1e-300), 60) * r$resultat$coefficients$estimation)
  tous(eta = if (eta < log(2^-1074) - log(2)) TRUE else paste("eta", eta),
       etat = if (identical(tp$etat, c(rep("produite", 10L), "qx_arrondi_zero"))) TRUE else paste(tp$etat, collapse = " "),
       zero = if (identical(c(tp$qx[11L], tp$borne_inf_asymptotique[11L], tp$borne_sup_asymptotique[11L]), c(0, 0, 0))) TRUE
              else "valeurs",
       force = if (identical(r$resultat$cellules$taux_positionne[11L], 0)) TRUE else "force",
       avert = if (identical(a$code, "qx_arrondi_zero") &&
                   startsWith(a$message,
                              "Positionnement (méthode glm_reference) : 1 ligne(s) de la table positionnée où 0 < q~ < 1") &&
                   grepl("âge 60, eta^ = -", a$message, fixed = TRUE) &&
                   grepl("« qx », « borne_inf_asymptotique », « borne_sup_asymptotique »", a$message, fixed = TRUE))
                 TRUE else paste(a$code, collapse = " "))
})

# --- D. Refus de l'étape sous glm_reference (valeur calculée à la main) -------------

verifier("D référence de Gompertz (mu~ = exp(-10 + 0,1 x), ln mu~ affine en x) -> positionnement_non_identifiable (rang 2 à TOLERANCE_RANG_POSITIONNEMENT), segment cité ; stats::glm rend alors un coefficient NA (recoupement)", {
  qg <- function(a) -expm1(-exp(-10 + 0.1 * a))
  t_ <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = qg(40:70)), "G", "importee", "test")
  r <- refus_de(pg(table = t_))
  g <- suppressWarnings(stats::glm(S$D ~ z_de(qg(S$age)) + S$age, family = stats::poisson(), offset = log(S$E)))
  tous(refus = controle(r, "positionnement", "positionnement_non_identifiable"),
       message = if (!is.null(r) && grepl("sans segmentation (A = ", conditionMessage(r), fixed = TRUE) &&
                     startsWith(conditionMessage(r), "Positionnement (méthode glm_reference)") &&
                     grepl("comme sous une loi de Gompertz", conditionMessage(r), fixed = TRUE)) TRUE else "message",
       rang = if (identical(qr(cbind(1, z_de(qg(S$age)), S$age), tol = tablexp:::TOLERANCE_RANG_POSITIONNEMENT)$rank, 2L))
                TRUE else "rang",
       glm = if (anyNA(stats::coef(g))) TRUE else "glm sans NA")
})
verifier("D deux âges exposés seulement -> positionnement_non_identifiable (moins de trois âges)", {
  controle(refus_de(pg(expo = EXPO_S[1:2, ])), "positionnement", "positionnement_non_identifiable")
})
verifier("D décès dans deux âges seulement -> positionnement_existence_non_etablie, message propre à la méthode", {
  e <- EXPO_S; e$evenements <- c(rep(0L, 8L), 15L, 17L)
  r <- refus_de(pg(expo = e))
  ok <- controle(r, "positionnement", "positionnement_existence_non_etablie")
  if (!isTRUE(ok)) ok
  else if (!startsWith(conditionMessage(r), "Positionnement (méthode glm_reference)") ||
           !grepl("(beta0, beta1, beta2)", conditionMessage(r), fixed = TRUE)) conditionMessage(r)
  else TRUE
})
verifier("D q~ = 0 à un âge de la plage -> taux_table_hors_domaine (ln mu~ non fini), âge cité ; q~ = 1 à un âge non exposé -> taux_table_hors_domaine ; q~ = 1 à un âge exposé -> taux_table_egal_un (ordre inchangé)", {
  q0 <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = replace(T_S$qx, 13L, 0)), "Z", "importee", "test")
  q1 <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = replace(T_S$qx, 21L, 1)), "U", "importee", "test")
  q1e <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = replace(T_S$qx, 20L, 1)), "V", "importee", "test")
  r0 <- refus_de(pg(table = q0))
  tous(zero = controle(r0, "positionnement", "taux_table_hors_domaine"),
       message = if (!is.null(r0) && grepl("(âge(s) « 52 »)", conditionMessage(r0), fixed = TRUE) &&
                     grepl("ln mu~ = ln(-ln(1 - q~)) n'est pas fini", conditionMessage(r0), fixed = TRUE) &&
                     identical(r0$details$ages, 52L)) TRUE else "message",
       un = controle(refus_de(pg(table = q1, plage = c(50, 60))), "positionnement", "taux_table_hors_domaine"),
       expose = controle(refus_de(pg(table = q1e)), "positionnement", "taux_table_egal_un"))
})
verifier("D aucun décès -> positionnement_sans_deces, message propre à glm_reference (sans « theta = O / A ») ; segment sans cellule exposée -> positionnement_sans_attendu, message propre", {
  e <- EXPO_S; e$evenements <- 0L
  r <- refus_de(pg(expo = e))
  e2 <- rbind(transform(EXPO_S, sexe = "F"), transform(EXPO_S, sexe = "H", exposition_centrale = 0, evenements = 0L))
  r2 <- refus_de(pg(expo = e2, segmentation = "sexe"))
  tous(deces = controle(r, "positionnement", "positionnement_sans_deces"),
       message = if (!is.null(r) && !grepl("theta = O / A", conditionMessage(r), fixed = TRUE) &&
                     startsWith(conditionMessage(r), "Positionnement (méthode glm_reference)")) TRUE else "message",
       attendu = controle(r2, "positionnement", "positionnement_sans_attendu"),
       message2 = if (!is.null(r2) && startsWith(conditionMessage(r2), "Positionnement (méthode glm_reference)") &&
                      grepl("sexe = « H » (A = 0)", conditionMessage(r2), fixed = TRUE)) TRUE else "message")
})
verifier("D non-convergence (socle substitué dans une copie de calculer_positionnement() et de ajuster_glm_reference(), motifs plafond et demi_pas) -> positionnement_non_convergence, message « (méthode glm_reference) », segments et motifs cités, details$motif et details$motif_fisher (égaux, lien canonique : un seul passage ; #597, P9) par segment, aucun second passage cité", {
  env <- new.env(parent = asNamespace("tablexp"))
  motifs <- c("plafond", "demi_pas")
  k <- 0L
  env$ajuster_poisson_lien <- function(...) {
    k <<- k + 1L
    list(convergence = FALSE, motif = motifs[k], iterations = 100L, demi_pas = 0L, motif_fisher = motifs[k])
  }
  f <- tablexp:::calculer_positionnement
  a <- tablexp:::ajuster_glm_reference
  environment(f) <- env
  environment(a) <- env
  env$ajuster_glm_reference <- a
  e <- rbind(transform(EXPO_S, sexe = "F"), transform(EXPO_S, sexe = "H"))
  r <- refus_de(f(e, "sexe", FALSE, "dernier_anniversaire", T_S, "t", "glm_reference", c(50, 59), 0.95, "tete"))
  ok <- controle(r, "positionnement", "positionnement_non_convergence")
  if (!isTRUE(ok)) ok
  else if (!identical(r$details$motif, c("plafond", "demi_pas")) ||
           !identical(r$details$motif_fisher, c("plafond", "demi_pas")) ||
           !startsWith(conditionMessage(r), "Positionnement (méthode glm_reference) : 2 segment(s)") ||
           !grepl("motif(s) « plafond », « demi_pas ». Aucune", conditionMessage(r), fixed = TRUE) ||
           !grepl("information finale non définie positive", conditionMessage(r), fixed = TRUE) ||
           grepl("second passage", conditionMessage(r), fixed = TRUE)) conditionMessage(r)
  else TRUE
})

# --- F. Validation positionnee après glm_reference : SMR et sous-groupes (G3) ---------
# Segment F : jeu S (10 cellules retenues) ; segment H : trois cellules
# retenues (âges 50 à 52), n_s = p = 3 : D_c = A_c à la convergence près.

EXPO_SAT <- rbind(transform(EXPO_S, sexe = "F"),
                  transform(EXPO_S, sexe = "H", exposition_centrale = c(1000, 1000, 1000, rep(0, 7)),
                            evenements = c(8L, 20L, 15L, rep(0L, 7))))
cv_g <- function(expo, segmentation, tranches = c(50, 52)) {
  p <- pg(expo = expo, segmentation = segmentation)
  list(p = p, v = tablexp:::calculer_validation(expo, segmentation, FALSE, "dernier_anniversaire", T_S, "t", "positionnee",
                                                c(50, 59), tranches, 0.95, 99, 7L, p, NULL, NULL, "tete"))
}
R_SAT <- cv_g(EXPO_SAT, "sexe")
verifier("F segment saturé (n_s = p = 3) : ajustement H interpolant (attendus = D à 1e-8 près, ddl 0, état dispersion_non_definie, aucun demi-pas dans les deux segments : règle des demi-pas de #588, 8 demi-pas sur H avant) ; SMR global : O = A à 1e-10 près, grandeurs sous H0 contraint_par_positionnement ; p = 3 lu du positionnement, ddl = n - 3 S", {
  aj <- R_SAT$p$resultat$ajustement
  ce <- R_SAT$p$resultat$cellules
  st <- R_SAT$v$resultat$statistiques
  et <- function(k) st$etat[match(k, paste(st$statistique, st$grandeur, sep = "/"))]
  val <- function(k) st$valeur[match(k, paste(st$statistique, st$grandeur, sep = "/"))]
  h <- ce$sexe == "H" & ce$etat == "retenue"
  k <- c("smr/borne_inf_exacte", "smr/borne_sup_exacte", "smr/p_inferieure", "smr/p_superieure", "smr/p_centrale",
         "smr/z_racine_cubique", "smr/p_racine_cubique")
  tous(interpole = proche(ce$attendus_positionnes[h], as.numeric(ce$evenements[h]), 1e-8, 0),
       demi = if (identical(aj$demi_pas, c(0L, 0L))) TRUE else paste("demi_pas", paste(aj$demi_pas, collapse = " ")),
       ajustement = if (identical(aj$ddl, c(7L, 0L)) && identical(aj$etat, c("produite", "dispersion_non_definie")))
                      TRUE else "ajustement",
       somme = proche(val("smr/attendus"), val("smr/observes"), 1e-10, 0),
       smr = if (all(et(k) == "contraint_par_positionnement")) TRUE else paste(et(k), collapse = " "),
       p = if (identical(R_SAT$v$parametres$parametres_estimes, 3L) && identical(val("khi2_pearson/ddl"), 13 - 6)) TRUE
           else "ddl")
})
verifier("F sous-groupes (règle C1 sous glm_reference) : segments F et H contraint_par_positionnement (segments entiers) ; segment_tranche H (saturé) contraint_par_positionnement ; segment_tranche F et tranches mêlant une partie de F non_etabli_sous_positionnement ; une tranche couvrant toute la plage : contraint_par_positionnement ; O = A à 1e-10 près sur les groupes contraints", {
  sg <- R_SAT$v$resultat$sous_groupes
  e_ <- function(d, reg, sexe, debut) d$etat[d$regroupement == reg & (is.na(sexe) | d$sexe %in% sexe) &
                                               (is.na(debut) | d$tranche_debut %in% debut)]
  r1 <- cv_g(EXPO_SAT, "sexe", tranches = 50)
  sg1 <- r1$v$resultat$sous_groupes
  ct <- sg$etat == "contraint_par_positionnement"
  tous(seg = if (identical(e_(sg, "segment", c("F", "H"), NA), rep("contraint_par_positionnement", 2L))) TRUE
             else paste(e_(sg, "segment", c("F", "H"), NA), collapse = " "),
       st_h = if (all(e_(sg, "segment_tranche", "H", c(50, 52)) == "contraint_par_positionnement")) TRUE else "segment_tranche H",
       st_f = if (all(e_(sg, "segment_tranche", "F", c(50, 52)) == "non_etabli_sous_positionnement")) TRUE else "segment_tranche F",
       tranche = if (all(e_(sg, "tranche", NA, c(50, 52)) == "non_etabli_sous_positionnement")) TRUE else "tranche",
       entiere = if (identical(e_(sg1, "tranche", NA, 50), "contraint_par_positionnement")) TRUE else e_(sg1, "tranche", NA, 50),
       egalite = proche(sg$attendus[ct], as.numeric(sg$observes[ct]), 1e-10, 0),
       na = if (all(is.na(sg$p_centrale)) && all(is.na(sg$borne_inf_exacte))) TRUE else "colonnes NA")
})
verifier("F tous les segments saturés (ddl = n - p S = 0) : p asymptotiques de X2 et G2, signes, suites et Wilcoxon contraint_par_positionnement, état que nomme le statut de ces lignes (#650) ; signes/esperance_positifs_h0 produite ; aucun tirage", {
  e <- EXPO_SAT[EXPO_SAT$sexe == "H", setdiff(names(EXPO_SAT), "sexe")]
  r <- cv_g(e, character(0))
  st <- r$v$resultat$statistiques
  et <- function(k) st$etat[match(k, paste(st$statistique, st$grandeur, sep = "/"))]
  k <- c("smr/p_centrale", "khi2_pearson/p_asymptotique", "deviance/p_asymptotique")
  t_ <- st$statistique %in% c("signes", "runs", "wilcoxon") & is.na(st$valeur) &
    !(st$grandeur %in% c("p_monte_carlo", "erreur_monte_carlo"))
  tous(tests = if (sum(t_) == 12L && all(st$etat[t_] == "contraint_par_positionnement") &&
                   all(grepl("contraint_par_positionnement", st$statut[t_], fixed = TRUE))) TRUE else "signes, suites, Wilcoxon",
       esperance = if (identical(et("signes/esperance_positifs_h0"), "produite")) TRUE else "esperance_positifs_h0",
       etats = if (all(et(k) == "contraint_par_positionnement")) TRUE else paste(et(k), collapse = " "),
       tirages = if (identical(r$v$resultat$monte_carlo$tirages_effectues, 0L)) TRUE else "tirages")
})
# Cellule retenue à m^ = 0 (#597, A1 ; cas d'étape d'actuary-approfondi,
# script a1c.R) : jeu S des expositions, q~(50) = 1e-97, D tirés sous beta1
# = 4 (arrondis de E^c exp(beta0 + 4 z), D(50) = 0) ; eta^(50) <
# ln(2^-1075), attendus_positionnes(50) = 0, cellule retenue. Avant
# (1affe33) : X2 et dispersion NaN au positionnement, résidu de Pearson,
# statistique et p asymptotique de X2 NaN à la validation, sans
# avertissement.
verifier("F cellule retenue à m^ = 0 (#597, A1) : âge 50 (q~ = 1e-97, D = 0) -> X2 et dispersion du positionnement finis ; validation positionnee : X2 et p asymptotique finies, résidu de Pearson nul à l'âge 50, aucun NaN dans les statistiques ni les résidus", {
  q <- qs(40:70); q[11L] <- 1e-97
  t_ <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = q), "S", "importee", "test")
  e <- transform(EXPO_S, evenements = c(0L, 3L, 5L, 7L, 10L, 13L, 16L, 21L, 26L, 33L))
  p <- pg(expo = e, table = t_)
  v <- tablexp:::calculer_validation(e, character(0), FALSE, "dernier_anniversaire", t_, "t", "positionnee",
                                     c(50, 59), 50, 0.95, 99, 5L, p, NULL, NULL, "tete")
  aj <- p$resultat$ajustement
  ce <- p$resultat$cellules
  st <- v$resultat$statistiques
  cl <- v$resultat$cellules
  k <- match(c("khi2_pearson/statistique", "khi2_pearson/p_asymptotique"), paste(st$statistique, st$grandeur, sep = "/"))
  tous(cellule = if (identical(ce$etat[1L], "retenue") && identical(ce$attendus_positionnes[1L], 0)) TRUE
                 else paste(ce$etat[1L], ce$attendus_positionnes[1L]),
       ajustement = if (is.finite(aj$khi2_pearson) && is.finite(aj$dispersion)) TRUE
                    else paste("X2", aj$khi2_pearson, "dispersion", aj$dispersion),
       khi2 = if (all(is.finite(st$valeur[k]))) TRUE else paste(st$valeur[k], collapse = " "),
       residu = if (identical(cl$residu_pearson[1L], 0)) TRUE else paste("résidu", cl$residu_pearson[1L]),
       nan = if (!any(is.nan(st$valeur)) && !any(is.nan(cl$residu_pearson))) TRUE else "NaN")
})
# Règles gardées (#605 ; M1257, M1258), comme sous brass (n4 à l'étape,
# test_positionnement_brass.R) : la cellule compte dans n et son résidu est
# nul ; q~(50) = 1e-60 au lieu de 1e-97 donne un attendu infime mais
# positif, le même ddl et un résidu négatif.
verifier("F cellule retenue à m^ = 0 (#605) : glm_reference, q~(50) = 1e-97 -> ddl de X2 et de G2 = 7 = n - p S, p = pchisq(X2 ou G2, 7) au bit, un résidu nul (signes, Wilcoxon), effectifs 9 ; q~(50) = 1e-60, attendu infime mais positif : même ddl (aucun saut), aucun résidu nul, un signe négatif de plus", {
  un <- function(q50, nul) {
    q <- qs(40:70); q[11L] <- q50
    t_ <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = q), "S", "importee", "test")
    e <- transform(EXPO_S, evenements = c(0L, 3L, 5L, 7L, 10L, 13L, 16L, 21L, 26L, 33L))
    p <- pg(expo = e, table = t_)
    v <- tablexp:::calculer_validation(e, character(0), FALSE, "dernier_anniversaire", t_, "t", "positionnee",
                                       c(50, 59), 50, 0.95, 99, 5L, p, NULL, NULL, "tete")
    st <- v$resultat$statistiques
    A <- v$resultat$cellules$attendus
    val <- function(k) st$valeur[match(k, paste(st$statistique, st$grandeur, sep = "/"))]
    sg <- sum(e$evenements[-1L] < A[-1L])
    tous(attendus = if (if (nul) A[1L] == 0 else A[1L] > 0 && A[1L] < 1e-100) TRUE else paste("attendu", A[1L]),
         ddl = if (identical(val(c("khi2_pearson/ddl", "deviance/ddl")), c(7, 7))) TRUE else "ddl",
         p = if (identical(val("khi2_pearson/p_asymptotique"),
                           stats::pchisq(val("khi2_pearson/statistique"), 7, lower.tail = FALSE)) &&
                 identical(val("deviance/p_asymptotique"),
                           stats::pchisq(val("deviance/statistique"), 7, lower.tail = FALSE))) TRUE else "p",
         nuls = if (identical(val(c("signes/nuls", "wilcoxon/nuls")), if (nul) c(1, 1) else c(0, 0))) TRUE else "nuls",
         effectifs = if (identical(val(c("signes/effectif", "wilcoxon/effectif")), if (nul) c(9, 9) else c(10, 10))) TRUE
                     else "effectifs",
         negatifs = if (identical(val("signes/negatifs"), sg + if (nul) 0 else 1)) TRUE else "négatifs",
         suites = if (all(is.finite(val(c("runs/esperance", "runs/variance", "runs/p_exacte", "signes/esperance_positifs_h0")))) &&
                      !any(is.nan(st$valeur))) TRUE else "suites")
  }
  tous(nul = un(1e-97, TRUE), infime = un(1e-60, FALSE))
})
# Niveau des suites après ajustement (#650 ; M1335 ; spécification du 01/01/2027,
# § 10) : 40 âges à attendus ordinaires et 30 âges à 5 années-têtes, où l'attendu
# est infime. Les suites y rejetaient une table juste dans plus d'un cas sur deux
# sous la loi des ordres équiprobables, recalculée ici pour témoin.
GRAINE_NIVEAU_SUITES <- 22930000L
verifier("F niveau des suites après glm_reference sous une table vraie (constat de simulation, version courte à graine fixée), 30 cellules infimes sur 70, 200 jeux : au plus 23 rejets à 5 % ; plus de 100 sous la loi des ordres équiprobables ; signes et Wilcoxon non produits, espérance des signes positifs voisine de leur nombre moyen", {
  x <- 20:89
  mr <- 2e-4 + 2.5e-5 * 1.1^x
  mu <- exp(-0.2 + 0.95 * log(mr) + 0.002 * x)
  E <- ifelse(x < 50, 5, 1500 * exp(-((x - 50) / 24)^2))
  t_ <- table_reference(data.frame(age = x, sexe = "ensemble", qx = -expm1(-mr)), "V", "importee", "test")
  R <- 200L
  d <- tablexp:::sous_graine(GRAINE_NIVEAU_SUITES, matrix(stats::rpois(length(x) * R, E * mu), ncol = R))
  r <- vapply(seq_len(R), function(j) {
    e <- data.frame(age = x, exposition_jours = 0, exposition_centrale = E, evenements = d[, j], sorties_concurrentes = 0L)
    p <- pg(expo = e, table = t_, plage = c(20, 89))
    s <- tablexp:::calculer_validation(e, character(0), FALSE, "dernier_anniversaire", t_, "t", "positionnee", c(20, 89), 20,
                                       0.95, 99, 1L, p, NULL, NULL, "tete")$resultat$statistiques
    v <- function(k) s$valeur[match(k, paste(s$statistique, s$grandeur, sep = "/"))]
    n <- v(c("signes/positifs", "signes/negatifs"))
    c(v("runs/p_exacte"), sum(tablexp:::loi_runs(n[1L], n[2L])[seq_len(v("runs/runs") + 1)]), n[1L], v("signes/esperance_positifs_h0"),
      all(is.na(v(c("signes/p_exacte", "signes/p_asymptotique", "wilcoxon/p_exacte", "wilcoxon/p_asymptotique")))))
  }, numeric(5L))
  rejets <- rowSums(r[1:2, ] <= 0.05)
  tous(niveau = if (stats::qbinom(1 - 1e-4, R, 0.05) == 23 && rejets[1L] <= 23) TRUE else paste("rejets :", rejets[1L]),
       temoin = if (rejets[2L] > 100) TRUE else paste("rejets, ordres équiprobables :", rejets[2L]),
       non_produites = if (all(r[5L, ] == 1)) TRUE else "p des signes ou de Wilcoxon",
       esperance = if (abs(mean(r[3L, ]) - mean(r[4L, ])) < 1) TRUE else paste(signif(rowMeans(r[3:4, ]), 4), collapse = " "))
})

# --- E. Constructions : TD 88-90 (ensemble) et TH 00-02 (segment H), portefeuilles simulés ---
# Loi vraie : ln mu = beta0 + beta1 ln mu~ + beta2 x, (beta0, beta1, beta2) =
# (-1 ; 0,8 ; 0,008) (statut importee : table calculée ici, non
# embarquée), hors du sous-modèle de la méthode 1 : mu / mu~ varie de plus de
# 30 % sur la plage (avis d'actuary-approfondi, C7 ; mesuré : facteur 1,56
# sur TD 88-90, 1,60 sur TH 00-02).

B_V <- c(-1, 0.8, 0.008)
vraie <- function(t) table_reference(data.frame(age = t$age, sexe = t$sexe,
                                                qx = -expm1(-exp(B_V[1L] + B_V[2L] * z_de(t$qx) + B_V[3L] * t$age))),
                                     "GLM avec référence", "importee", "loi vraie du test de #589")
PERIODE <- list(debut = D("2015-01-01"), fin = D("2024-12-31"))
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
           date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
TD <- table_embarquee("TD 88-90")
TH <- table_embarquee("TH 00-02")
JEU_TD <- local({
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  t_v <- vraie(TD)
  loi <- list(deces = list(table = t_v, facteurs = c(H = 1, F = 1)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme", n = 20000, proportion_hommes = 0.5, age_min = 30, age_max = 75, origine = D("2005-01-01"))
  simuler_portefeuille(loi, pf, PERIODE, 22311219L)
})
JEU_TH <- local({
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  t_v <- vraie(TH)
  loi <- list(deces = list(table = t_v, facteurs = c(H = 1, F = 1)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme", n = 20000, proportion_hommes = 1, age_min = 30, age_max = 75, origine = D("2005-01-01"))
  simuler_portefeuille(loi, pf, PERIODE, 22311221L)
})
plan_e <- function(cle, segmentation, graine)
  list(transition = list(depart = "vivant", arrivee = "deces"), periode = PERIODE, delai_declaration = 0,
       segmentation = segmentation, graine = graine,
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                             usage_declare = character(0)),
       etapes = list(donnees = list(exclusions = character(0)),
                     exposition = list(convention = "plus_fine", par_annee = FALSE),
                     positionnement = list(methode = "glm_reference", table_reference = cle, plage_ages = c(35, 85),
                                           niveau = 0.95),
                     validation = list(table_reference = cle, relation_table = "positionnee", plage_ages = c(35, 85),
                                       tranches_age = c(35, 55, 70), niveau = 0.95, replications = 99)))
PLAN_TD <- plan_e("td", character(0), 22311220L)
PLAN_TH <- plan_e("th", "sexe", 22311222L)
X_TD <- construire_table(JEU_TD, ROLES, PLAN_TD, tables_reference = list(td = TD))
X_TH <- construire_table(JEU_TH, ROLES, PLAN_TH, tables_reference = list(th = TH))
verifier("E loi vraie hors du sous-modèle de la méthode 1 (C7, valeur calculée à la main) : sur 35 à 85, max(mu / mu~) / min(mu / mu~) >= 1,3 pour TD 88-90 et TH 00-02", {
  r <- vapply(list(TD, TH), function(t) {
    i <- t$age >= 35 & t$age <= 85
    v <- exp(B_V[1L] + (B_V[2L] - 1) * z_de(t$qx[i]) + B_V[3L] * t$age[i])
    max(v) / min(v)
  }, 0)
  if (all(r >= 1.3)) TRUE else paste("facteurs", paste(signif(r, 4), collapse = " "))
})
wald <- function(P) {
  co <- P$resultat$coefficients
  cv <- P$resultat$covariance
  V <- diag(co$erreur_type^2)
  V[cbind(c(1L, 1L, 2L), c(2L, 3L, 3L))] <- cv$covariance
  V[cbind(c(2L, 3L, 3L), c(1L, 1L, 2L))] <- cv$covariance
  d <- co$estimation - B_V
  drop(t(d) %*% solve(V, d))
}
for (cas in list(list(nom = "TD 88-90 (ensemble, graines 22311219 et 22311220)", x = X_TD, seg = NULL),
                 list(nom = "TH 00-02 (segment H, graines 22311221 et 22311222)", x = X_TH, seg = "H"))) local({
  P <- cas$x$etapes$positionnement
  V <- cas$x$etapes$validation
  verifier(paste("E", cas$nom, ": valider_plan() admet methode = glm_reference ; table positionnée sur 35 à 85, états produite ; segment attendu"), {
    tp <- P$resultat$table_positionnee
    identical(tp$age, 35:85) && all(tp$etat == "produite") && identical(P$parametres$methode, "glm_reference") &&
      (is.null(cas$seg) || identical(P$resultat$ajustement$sexe, cas$seg))
  })
  verifier(paste("E", cas$nom, ": référence réaliste (constat sur un jeu) : statistique de Wald jointe des trois coefficients contre la loi vraie (-1 ; 0,8 ; 0,008), covariance asymptotique restituée, inférieure à qchisq(0,999 ; 3)"), {
    w <- wald(P)
    if (w < stats::qchisq(0.999, 3)) TRUE else paste("Wald :", signif(w, 4))
  })
  verifier(paste("E", cas$nom, ": recoupement par stats::glm sur les cellules retenues (critère 4) : estimations à 1e-8, erreurs types à 1e-6, déviance à 1e-10 près ; somme D = somme m^ à 1e-10 près"), {
    ce <- P$resultat$cellules
    r <- ce$etat == "retenue"
    g <- recoupement_glm(ce$evenements[r], ce$exposition_centrale[r], log(ce$taux_table[r]), ce$age[r])
    tous(coef = proche(P$resultat$coefficients$estimation, g$coefficients, 1e-8, 0),
         se = proche(P$resultat$coefficients$erreur_type, g$erreur_type, 1e-6, 0),
         dev = proche(P$resultat$ajustement$deviance, g$deviance, 1e-10, 0),
         somme = proche(P$resultat$ajustement$attendus, as.numeric(P$resultat$ajustement$observes), 1e-10, 0))
  })
  verifier(paste("E", cas$nom, ": diagnostics de colinéarité recoupés par stats::lm pondéré et kappa(exact = TRUE) à 1e-10 près ; quasi-colinéarité de ln mu~ et de l'âge restituée (VIF > 10, |corr(beta1^, beta2^)| > 0,9 ; constat sur la table réelle, sans seuil dans le moteur)"), {
    ce <- P$resultat$cellules
    r <- ce$etat == "retenue"
    w <- ce$attendus_positionnes[r]
    z <- log(ce$taux_table[r]); x <- ce$age[r]
    m <- sqrt(w) * cbind(1, z, x)
    m <- sweep(m, 2L, sqrt(colSums(m^2)), "/")
    co <- P$resultat$colinearite
    tous(kappa = proche(co$conditionnement, kappa(m, exact = TRUE), 1e-10, 0),
         vif = proche(co$vif_z_x, 1 / (1 - summary(stats::lm(z ~ x, weights = w))$r.squared), 1e-10, 0),
         constat = if (co$vif_z_x > 10 && abs(co$correlation_beta1_beta2) > 0.9) TRUE
                   else paste("VIF", signif(co$vif_z_x, 4), "corr", signif(co$correlation_beta1_beta2, 4)))
  })
  verifier(paste("E", cas$nom, ": validation positionnee (G3) : p = 3 lu du positionnement, ddl = n - 3 ; attendus et taux lus tels quels ; p asymptotiques de X2 et G2 = pchisq(., n - 3) ; SMR = 1 à 1e-10 près, grandeurs sous H0 contraint_par_positionnement ; aucun tirage ; hypothèse nulle commune aux méthodes 2 et 3 ; statuts de la méthode"), {
    st <- V$resultat$statistiques
    val <- function(k) st$valeur[match(k, paste(st$statistique, st$grandeur, sep = "/"))]
    et <- function(k) st$etat[match(k, paste(st$statistique, st$grandeur, sep = "/"))]
    cv <- V$resultat$cellules
    pc <- P$resultat$cellules
    n <- sum(cv$etat == "retenue")
    sv <- tablexp:::statuts_validation("positionnee", "tete", "glm_reference")
    tous(p = if (identical(V$parametres$parametres_estimes, 3L)) TRUE else "parametres_estimes",
         ddl = if (identical(val("khi2_pearson/ddl"), n - 3) && identical(val("deviance/ddl"), n - 3)) TRUE else "ddl",
         taux = if (identical(cv$taux_positionne, pc$taux_positionne)) TRUE else "taux",
         attendus = if (identical(cv$attendus, pc$attendus_positionnes)) TRUE else "attendus",
         p_x2 = proche(val("khi2_pearson/p_asymptotique"),
                       stats::pchisq(val("khi2_pearson/statistique"), n - 3, lower.tail = FALSE), 0, 0),
         smr = proche(val("smr/smr"), 1, 1e-10, 0),
         etat_smr = if (identical(et("smr/p_centrale"), "contraint_par_positionnement") &&
                        identical(et("khi2_pearson/p_monte_carlo"), "non_etabli_sous_positionnement")) TRUE else "états",
         tirages = if (identical(V$resultat$monte_carlo$tirages_effectues, 0L)) TRUE else "tirages",
         h0 = if (identical(V$parametres$hypothese_nulle,
                            tablexp:::selon_etat_de(tablexp:::HYPOTHESE_VALIDATION_POSITIONNEE_AJUSTEE_PAR_ETAT_DE, "tete")))
                TRUE else "hypothèse nulle",
         statuts = if (identical(st$statut, sv$statut[sv$statistique != "sous_groupes"])) TRUE else "statuts")
  })
})
verifier("E rapport figé (G5) : titre titre_positionnement_glm_reference, mentions positionnement_glm_reference, _forme, _ecart_note ; validation : déclinaisons _ajustee communes aux méthodes 2 et 3, suivies de validation_positionnee_glm_reference (C6) ; aucune mention de smr ni de brass dans la section du positionnement", {
  h <- rawToChar(ecrire_rapport(X_TD)); Encoding(h) <- "UTF-8"
  m <- tablexp:::MENTIONS_RAPPORT
  e <- tablexp:::echapper_html
  present <- c("titre_positionnement_glm_reference", "positionnement_glm_reference", "positionnement_glm_reference_forme",
               "positionnement_glm_reference_ecart_note", "validation_positionnee_ajustee",
               "validation_h0_positionnee_ajustee", "validation_hypotheses_tests_positionnee_ajustee",
               "validation_monte_carlo_positionnee_ajustee", "validation_positionnee_glm_reference")
  absent <- c("titre_positionnement_brass", "positionnement_brass", "positionnement_brass_forme",
              "positionnement_brass_ecart_note", "positionnement_methode", "positionnement_forme",
              "positionnement_ecart_note", "validation_positionnee", "validation_h0_positionnee",
              "validation_monte_carlo_positionnee")
  p <- vapply(present, function(k) grepl(e(m[[k]]), h, fixed = TRUE), NA)
  a <- vapply(absent, function(k) grepl(e(m[[k]]), h, fixed = TRUE), NA)
  ordre <- regexpr(e(m[["validation_positionnee_glm_reference"]]), h, fixed = TRUE) >
    regexpr(e(m[["validation_positionnee_ajustee"]]), h, fixed = TRUE)
  tous(presentes = if (all(p)) TRUE else paste(present[!p], collapse = " "),
       absentes = if (!any(a)) TRUE else paste(absent[a], collapse = " "),
       ordre = if (isTRUE(ordre)) TRUE else "ordre",
       titre_smr = if (!grepl("positionnement par SMR sur une table", h, fixed = TRUE)) TRUE else "titre smr")
})
verifier("E reproductibilité et rejeu : deux constructions identical() hors execution ; rejouer_fiche() sur la fiche écrite puis relue (TD 88-90 relue par son nom dans le package) rend la même construction hors execution, huit premières lignes du bilan conformes", {
  x2 <- construire_table(JEU_TD, ROLES, PLAN_TD, tables_reference = list(td = TD))
  r <- rejouer_fiche(JEU_TD, lire_fiche(ecrire_fiche(X_TD$fiche)))
  sans <- function(x) { x$execution <- NULL; x }
  tous(deux = if (identical(sans(x2), sans(X_TD))) TRUE else "deux exécutions",
       rejeu = if (identical(sans(r$construction), sans(X_TD)) && all(r$bilan$verdict[1:8] == "conforme")) TRUE
               else "rejeu")
})
