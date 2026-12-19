# -----------------------------------------------------------------------------
#  tests/unitaires/test_lissage_poisson.R : étape `lissage`, méthode
#  wh_poisson (#225, commit (3) de B19 ; corps de #225, décisions D1 à D13 du
#  mainteneur du 11/11/2026, M413 ; spécification de forme (0')(b)
#  d'actuary-approfondi, commentaire 6799616343, M416 ; ADR 0017, points 2,
#  3, 5.5, 8 et 9)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - identité mathématique : critères A1 à A5 du corps de #225 sur vecteurs
#    fixés (sans aléa), tolérances de la spécification ;
#  - recoupement : B1 (stats::glm, lambda = 1e12) ;
#  - contre-vérification : C1 et C2 (WH 2.0.0, hors CI, valeurs écrites en dur) ;
#  - valeur calculée à la main : catalogue, motifs, modules, messages et
#    details des refus, structure de etapes$lissage ;
#  - identité exacte : table lissée recalculée par lisser_poisson() sur les
#    entrées de l'étape, somme des leviers = ddl effectifs, aller-retour du
#    plan, rejeu de la fiche.
#  A2 porte sur lambda <= 1e6 : le résidu formé d - m^ - lambda K'K theta^
#  porte l'arrondi de theta^ multiplié par lambda K'K, borné par
#  eps lambda ||K'K||_inf ||theta^||_inf (eps = .Machine$double.eps ;
#  ||K'K||_inf = 2^(2z), 256 pour z = 4) ; rapportée à max(d) sur le jeu
#  plein, z = 4, cette borne vaut 1,4e-8 à lambda = 1e6, sous la tolérance
#  1e-6, et 1,4e-5 à lambda = 1e9 (résidu mesuré 2,3e-6), au-dessus : la
#  limite lambda <= 1e6 tient à l'arithmétique, non à l'algorithme. A3 :
#  z = 1 à 4, lambda = 1 et 1e3, contre une référence QR indépendante
#  (qr(LAPACK = TRUE), pivotage de colonnes de LAPACK) ; la référence par
#  solve(), gardée pour z = 1 et 2, perd sa précision quand le
#  conditionnement croît (mesuré à lambda = 1e3 : 5,0e-12 pour z = 3,
#  1,5e-11 pour z = 4). C1 : WH
#  appelé avec tol_dev = 1e-12 (tests/contre_verification/wh_lissage_poisson.R).
#  Jeux sans aléa : vecteurs et agrégats écrits à la main (aucun tirage) ;
#  graine du plan des cas de validation 22011206 (étape aléatoire, aucun
#  tirage sous lissee ; plage de la porteuse B19, k = 0, M416).
# -----------------------------------------------------------------------------

lp <- function(...) tablexp:::lisser_poisson(...)
ldp <- function(...) tablexp:::log_det_penalite(...)
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
# Refus attendu : module, motif, message (NULL : non comparé), details
# (NULL : non comparés) ; TRUE ou le texte de l'écart.
controle <- function(r, module, motif, message = NULL, details = NULL) {
  if (is.null(r)) return("aucun refus levé")
  if (!identical(r$module, module)) return(sprintf("module « %s »", r$module))
  if (!identical(r$motif, motif)) return(sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  if (!is.null(message) && !identical(conditionMessage(r), message)) return(sprintf("message « %s »", conditionMessage(r)))
  if (!is.null(details) && !identical(r$details, details)) return("details différents")
  TRUE
}
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(unlist(l[!k]), collapse = " ; ") }

# --- vecteurs fixés (sans aléa) -------------------------------------------------

X <- 30:70
N <- length(X)
E <- round(1500 * exp(-0.015 * (X - 30)), 2)
D <- round(E * 0.001 * exp(0.085 * (X - 30)) * (1 + 0.15 * sin(X)))
TROUS <- X %in% c(45, 52)               # deux cellules intérieures sans exposition
E0 <- ifelse(TROUS, 0, E); D0 <- ifelse(TROUS, 0, D)
DS <- round(E * 0.0002 * exp(0.085 * (X - 30)))   # 8 cellules exposées sans décès
L_GRILLE <- c(1e-6, 1, 1e3, 1e6, 1e9, 1e12)
JEUX <- list(plein = list(E = E, D = D), trous = list(E = E0, D = D0))
K_ <- function(z) diff(diag(N), differences = z)

# --- A. Identités sur vecteurs fixés (corps de #225, critères A1 à A6) -----------

verifier("A1 conservation : |somme m^ - somme d| <= 1e-8 somme d (z = 1 à 4) et |somme x (m^ - d)| <= 1e-8 somme x d (z = 2 à 4), lambda = 1e-6, 1, 1e3, 1e6, 1e9, 1e12, avec et sans cellules sans exposition (identité mathématique)", {
  e <- unlist(lapply(JEUX, function(j) unlist(lapply(1:4, function(z) vapply(L_GRILLE, function(l) {
    r <- lp(j$D, j$E, l, z, X, ldp(N, z))
    if (!identical(r$statut, "produite")) return(Inf)
    m <- exp(r$theta) * j$E
    max(abs(sum(m) - sum(j$D)) / sum(j$D), if (z >= 2) abs(sum(X * (m - j$D))) / sum(X * j$D) else 0)
  }, 0)))))
  if (all(e <= 1e-8)) TRUE else sprintf("écart relatif max %.3g", max(e))
})
verifier("A1 résidus rendus : residu_conservation_0 = somme (m^ - d), residu_conservation_1 = somme x (m^ - d) (identité exacte)", {
  r <- lp(D0, E0, 1e3, 3, X, ldp(N, 3))
  m <- numeric(N); m[E0 > 0] <- exp(r$theta[E0 > 0]) * E0[E0 > 0]
  identical(r$residu_conservation_0, sum(m - D0)) && identical(r$residu_conservation_1, sum(X * (m - D0)))
})
verifier("A2 score : ||d - m^ - lambda K'K theta^||_inf <= 1e-6 max(d), lambda = 1e-6, 1, 1e3, 1e6, z = 1 à 4, avec et sans cellules sans exposition (identité mathématique)", {
  e <- unlist(lapply(JEUX, function(j) unlist(lapply(1:4, function(z) vapply(L_GRILLE[1:4], function(l) {
    r <- lp(j$D, j$E, l, z, X, ldp(N, z))
    m <- exp(r$theta) * j$E
    max(abs(j$D - m - l * crossprod(K_(z), K_(z) %*% r$theta))) / max(j$D)
  }, 0)))))
  if (all(e <= 1e-6)) TRUE else sprintf("écart rapporté à max(d) %.3g", max(e))
})
verifier("A3 première itération de Newton depuis theta_0 = ln(d / e_c) (d > 0 partout) = WH original de Biessy (y = ln(d / e_c), w = d), référence qr(rbind(diag(sqrt(d)), sqrt(lambda) K), LAPACK = TRUE) pour z = 1 à 4 et solve() pour z = 1 et 2 : écart <= 1e-12, lambda = 1 et 1e3 (identité mathématique)", {
  e <- unlist(lapply(1:4, function(z) vapply(c(1, 1e3), function(l) {
    t0 <- log(D / E)
    it <- tablexp:::iteration_pirls(t0, D, E, rep(TRUE, N), sqrt(l) * K_(z))
    ref_qr <- qr.coef(qr(rbind(diag(sqrt(D)), sqrt(l) * K_(z)), LAPACK = TRUE), c(sqrt(D) * t0, numeric(N - z)))
    max(abs(it$theta - ref_qr),
        if (z <= 2L) abs(it$theta - solve(diag(D) + l * crossprod(K_(z)), D * t0)) else 0)
  }, 0)))
  if (all(e <= 1e-12)) TRUE else sprintf("écart max %.3g", max(e))
})
verifier("A4 theta^ identique à 1e-8 près en relatif pour epsilon = 1e-8 et 1e-4 (8 cellules exposées sans décès), z = 1 à 4, lambda = 1, 1e3, 1e6 (identité mathématique)", {
  e <- unlist(lapply(1:4, function(z) vapply(c(1, 1e3, 1e6), function(l) {
    a <- lp(DS, E, l, z, X, ldp(N, z), 1e-8); b <- lp(DS, E, l, z, X, ldp(N, z), 1e-4)
    max(abs(a$theta - b$theta) / abs(a$theta))
  }, 0)))
  if (sum(DS == 0) == 8L && all(e <= 1e-8)) TRUE else sprintf("écart relatif max %.3g", max(e))
})
verifier("A5 LAML de lisser_poisson() = formule de Biessy, p. 19, recalculée en clair (determinant(), eigen(), pénalité somme (Delta^z theta)^2) : écart relatif <= 1e-9, z = 1 à 4, lambda = 1, 1e3, 1e6, 1e9, cellules sans exposition comprises (identité mathématique)", {
  e <- unlist(lapply(1:4, function(z) vapply(c(1, 1e3, 1e6, 1e9), function(l) {
    r <- lp(D0, E0, l, z, X, ldp(N, z))
    m <- exp(r$theta) * E0
    ld <- as.numeric(determinant(diag(m) + l * crossprod(K_(z)), logarithm = TRUE)$modulus)
    ev <- eigen(l * crossprod(K_(z)), symmetric = TRUE, only.values = TRUE)$values[seq_len(N - z)]
    f <- sum(D0 * r$theta - m) - (l * sum(diff(r$theta, differences = z)^2) + ld - sum(log(ev)) - z * log(2 * pi)) / 2
    abs(r$laml - f) / abs(f)
  }, 0)))
  if (all(e <= 1e-9)) TRUE else sprintf("écart relatif max %.3g", max(e))
})
# ln |K'K|+ par forme close (#249, point 1 ; ADR 0017, annotation du
# 26/11/2026, point 9.5) : valeurs exactes de la remesure (0') d'actuary-
# approfondi (det(K K') entier par Bareiss) ; balayage contre un déterminant
# entier exact recalculé ici : élimination de Bareiss en arithmétique modulaire
# (deux nombres premiers p < 2^26 : tout produit < 2^52, exact en double ; la
# division exacte de Bareiss devient le produit par l'inverse modulaire),
# reconstruction par les restes chinois (det < p1 p2, borne lue sur
# determinant() en flottant), contrôle par un troisième nombre premier.
PREMIERS_249 <- c(67108859, 67108837, 67108819)
mulmod <- function(a, b, p) (a * b) %% p
invmod <- function(a, p) {
  r <- 1; b <- a %% p; e <- p - 2
  while (e > 0) { if (e %% 2 == 1) r <- mulmod(r, b, p); b <- mulmod(b, b, p); e <- e %/% 2 }
  r
}
det_bareiss_mod <- function(M, p) {
  M <- M %% p; m <- nrow(M); prec <- 1
  for (k in seq_len(m - 1L)) {
    if (M[k, k] == 0) stop(sprintf("pivot nul modulo %d (choisir un autre nombre premier)", p))
    i <- (k + 1L):m
    M[i, i] <- mulmod((mulmod(M[i, i], M[k, k], p) - outer(M[i, k], M[k, i]) %% p) %% p, invmod(prec, p), p)
    prec <- M[k, k]
  }
  M[m, m]
}
det_entier_exact <- function(n, z) {
  K <- diff(diag(n), differences = z)
  M <- tcrossprod(K)
  approx <- as.numeric(determinant(M, logarithm = FALSE)$modulus)
  if (approx >= prod(PREMIERS_249[1:2]) / 2) stop("déterminant hors de la portée des restes chinois")
  r <- vapply(PREMIERS_249, function(p) det_bareiss_mod(M, p), 0)
  p1 <- PREMIERS_249[1]; p2 <- PREMIERS_249[2]
  x <- r[1] + p1 * mulmod((r[2] - r[1]) %% p2, invmod(p1 %% p2, p2), p2)
  if (x %% PREMIERS_249[3] != r[3]) stop("restes chinois incohérents avec le troisième nombre premier")
  x
}
verifier("log_det_penalite() (#249, point 1) : forme close aux quatre couples de la remesure (0') d'actuary-approfondi, (71, 3), (71, 4), (101, 4), (121, 4) : écart relatif <= 1e-14 aux valeurs exactes (ln det(K K') entier par Bareiss) (résultat exact ; valeur calculée par lgamma et log)", {
  v <- c(ldp(71, 3), ldp(71, 4), ldp(101, 4), ldp(121, 4))
  ref <- c(29.298770437202322, 47.613856784815574, 53.254915623305017, 56.146230935553966)
  e <- abs(v - ref) / ref
  if (all(e <= 1e-14)) TRUE else sprintf("écart relatif max %.3g", max(e))
})
verifier("log_det_penalite() (#249, point 1) : balayage n de z + 1 à 20, z = 1 à 4 (70 couples) contre det(K K') entier exact (Bareiss modulaire, restes chinois) : round(exp(forme close)) identique au déterminant entier et écart relatif à log(det) <= 1e-14 ; nombres premiers contrôlés (résultat exact)", {
  premiers <- all(vapply(PREMIERS_249, function(p) all(p %% 2:floor(sqrt(p)) != 0), NA))
  cas <- do.call(rbind, lapply(1:4, function(z) cbind(n = (z + 1):20, z = z)))
  ko <- character(0)
  for (i in seq_len(nrow(cas))) {
    n <- cas[i, "n"]; z <- cas[i, "z"]
    d <- det_entier_exact(n, z); f <- ldp(n, z)
    if (!identical(round(exp(f)), d) || abs(f - log(d)) > 1e-14 * abs(log(d)))
      ko <- c(ko, sprintf("(%d, %d) : det %.17g, exp(forme close) %.17g", n, z, d, exp(f)))
  }
  if (premiers && nrow(cas) == 70L && !length(ko)) TRUE
  else paste(c(if (!premiers) "nombre non premier", sprintf("%d couples", nrow(cas)), ko), collapse = " ; ")
})
# Règle d'arrêt des itérations de wh_poisson (#249, point 2 ; #603, règle
# V2 de la spécification (0'') de B67, M1109, M1110 ; F1 (a), M1116) : arrêt
# si et seulement si dev_n >= (1 - EPSILON_DEVIANCE_LISSAGE) dev (première
# condition propre au lissage) et decrement_sous_seuil() du décrément du pas
# complet depuis l'itéré, quel que soit le nombre j de divisions du pas (la
# table de vérité du prédicat est dans test_outils.R). Témoin de #603 :
# 20 cellules, E^c = 500, z = 2, deux valeurs de lambda (mesuré : hausse
# relative du premier pas complet 2,89e-9 et -6,37e-9, pas complet accepté,
# première condition remplie, décrément d'(W + P)d 100,2 pour un seuil de
# 1,01e-6) ;
# avant #603, arrêt après 1 itération, dev_P = 100,7068601804 (statut
# produite). Optimum de référence indépendant (spécification d'actuary-
# approfondi, BFGS puis Newton, rapporté ; remesuré par coder : BFGS
# (stats::optim, reltol 1e-16) puis 50 pas de Newton, 4,349638106516 et
# 4,349638131161 selon lambda).
T603_D <- c(0, 0, 3, 1, 0, 6, 2, 9, 4, 11, 0, 15, 9, 22, 14, 30, 25, 18, 44, 40)
T603_LAMBDA <- c(0.01741930440301314, 0.017419304552432416)
T603_OPTIMUM <- c(4.349638106516, 4.349638131161)
t603 <- function(f = tablexp:::lisser_poisson)
  lapply(T603_LAMBDA, function(l) f(T603_D, rep(500, 20L), l, 2L, 1:20, ldp(20L, 2L)))
verifier("#603 témoin du lissage (20 cellules, E^c = 500, z = 2, deux lambda) : statut produite, dev_P à 1e-8 près en relatif de l'optimum de référence (4,349638106516 ; 4,349638131161), plus d'une itération (avant #603 : 1 itération, dev_P = 100,7068601804) (valeur calculée à la main)", {
  r <- t603()
  tous(lapply(seq_along(r), function(i) {
    a <- r[[i]]
    if (identical(a$statut, "produite") && a$iterations > 1L &&
        abs(a$deviance_penalisee - T603_OPTIMUM[i]) <= 1e-8 * T603_OPTIMUM[i]) TRUE
    else sprintf("lambda %.17g : %s, %d itération(s), dev_P %.13g", T603_LAMBDA[i], a$statut, a$iterations,
                 if (is.null(a$deviance_penalisee)) NA_real_ else a$deviance_penalisee)
  }))
})
# Expression d'arrêt d'un corps de solveur : membre droit de l'unique
# affectation « arret <- ... » (parcours de l'arbre syntaxique, fonctions
# locales comprises).
expressions_arret <- function(b) {
  trouve <- list()
  aller <- function(x) {
    if (is.call(x)) {
      if (identical(x[[1L]], as.name("<-")) && identical(x[[2L]], as.name("arret"))) trouve[[length(trouve) + 1L]] <<- x[[3L]]
      for (i in seq_along(x)) if (!is.null(x[[i]])) aller(x[[i]])
    }
  }
  aller(b)
  trouve
}
# Mutation « pas complet dispensé de contrôle » (#603, critère 2) :
# decrement_sous_seuil(...) de l'expression d'arrêt remplacé par
# (j == 0L || decrement_sous_seuil(...)), règle d'avant #603 ; exactement
# une substitution exigée.
mutant_603 <- function(f) {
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
  if (n != 1L) stop(sprintf("mutant_603() : %d substitution(s)", n))
  f
}
verifier("#603 structure de l'arrêt de lisser_poisson() : une seule expression d'arrêt, sans symbole j, qui lit decrement_sous_seuil() une fois ; decrement_sous_seuil() lu exactement deux fois dans le corps (épuisement des demi-pas, arrêt) ; arret_pirls() n'existe plus dans l'espace de noms (identité exacte)", {
  b <- body(tablexp:::lisser_poisson)
  a <- expressions_arret(b)
  nb <- function(e, s) sum(all.names(e) == s)
  ok <- c(une = length(a) == 1L,
          sans_j = length(a) == 1L && !("j" %in% all.names(a[[1L]])),
          predicat = length(a) == 1L && nb(a[[1L]], "decrement_sous_seuil") == 1L,
          deux_sites = nb(b, "decrement_sous_seuil") == 2L,
          supprimee = !exists("arret_pirls", envir = asNamespace("tablexp"), inherits = FALSE))
  if (all(ok)) TRUE else paste("faux :", paste(names(ok)[!ok], collapse = ", "))
})
verifier("#603 témoin de mutation : sous la règle d'avant #603 (pas complet dispensé du contrôle du décrément, j == 0L || réintroduit dans l'expression d'arrêt d'une copie de lisser_poisson()), le témoin du lissage s'arrête après 1 itération loin de l'optimum (dev_P > 100) (valeur calculée à la main)", {
  r <- t603(mutant_603(tablexp:::lisser_poisson))
  tous(lapply(seq_along(r), function(i) {
    a <- r[[i]]
    if (identical(a$statut, "produite") && identical(a$iterations, 1L) && a$deviance_penalisee > 100) TRUE
    else sprintf("lambda %.17g : %s, %d itération(s) : la mutation n'est pas attrapée", T603_LAMBDA[i], a$statut, a$iterations)
  }))
})
verifier("A leviers m^_i V_ii : 0 exactement aux cellules sans exposition, > 0 ailleurs ; ddl_effectifs identical() à leur somme ; ddl dans ]z, n+] et décroissants en lambda (identité mathématique)", {
  r <- lp(D0, E0, 1e3, 2, X, ldp(N, 2))
  nu <- vapply(c(1, 1e2, 1e4, 1e6), function(l) lp(D0, E0, l, 2, X, ldp(N, 2))$ddl_effectifs, 0)
  all(r$levier[TROUS] == 0) && all(r$levier[!TROUS] > 0) && identical(r$ddl_effectifs, sum(r$levier)) &&
    all(diff(nu) < 0) && all(nu > 2 & nu <= sum(!TROUS))
})
verifier("A régularité, déviance pénalisée : regularite = somme_differences_carrees(theta^, z) ; deviance_penalisee = deviance_penalisee(theta^) (identité exacte)", {
  r <- lp(D0, E0, 1e3, 3, X, ldp(N, 3))
  identical(r$regularite, tablexp:::somme_differences_carrees(r$theta, 3)) &&
    identical(r$deviance_penalisee, tablexp:::deviance_penalisee(r$theta, D0, E0, E0 > 0, 1e3, 3))
})
verifier("A6 non convergence : décès à un seul âge extrême (70), z = 2 : lisser_poisson() rend statut non_convergent (aucun maximum fini)", {
  d <- numeric(N); d[N] <- 10
  identical(lp(d, E, 1e3, 2, X, ldp(N, 2))$statut, "non_convergent")
})
verifier("A décès à un seul âge intérieur (49), z = 2 : maximum fini, statut produite (constat de la forme de la non-existence)", {
  d <- numeric(N); d[20] <- 10
  identical(lp(d, E, 1e3, 2, X, ldp(N, 2))$statut, "produite")
})
# Condition d'existence du maximum (#247 ; ADR 0017, annotation du
# 26/11/2026, point 15.1) : decompte_maximum() contre un test direct du cône
# des directions de récession. Le maximum n'existe pas si et seulement s'il
# existe un polynôme p non nul de degré au plus z - 1, <= 0 sur les cellules
# exposées et nul sur les cellules avec décès. Test : p = q w, w produit des
# (x - x_d) sur les âges avec décès (m âges ; q de degré au plus k - 1,
# k = z - m ; aucune direction si k <= 0) ; contraintes A a <= 0 sur les
# cellules exposées sans décès (lignes normées) ; A de rang < k : direction
# (noyau) ; sinon le cône {A a <= 0} est saillant et n'est pas réduit à 0 si
# et seulement s'il a un rayon extrême, annulé par k - 1 lignes de A
# linéairement indépendantes (énumérées ; tolérance 1e-9 sur des lignes et un
# a normés, données entières). Domaine : n = 1 à 8 cellules (âges 1 à n),
# chacune sans exposition, exposée sans décès ou exposée avec décès, première
# et dernière exposées, au moins z cellules exposées, n > z, z = 1 à 4 :
# 17 236 configurations (décompte de la remesure (0'), § 4 ; environ 2 s).
direction_recession <- function(x, d, z) {
  xd <- x[d]; xn <- x[!d]; k <- z - length(xd)
  if (k <= 0L) return(FALSE)
  if (length(xn) < k) return(TRUE)
  w <- vapply(xn, function(t) prod(t - xd), 0)
  A <- outer(xn - mean(x), 0:(k - 1L), `^`) * w
  A <- A / sqrt(rowSums(A^2))
  if (qr(A)$rank < k) return(TRUE)
  if (k == 1L) return(all(A >= 0) || all(A <= 0))
  for (S in utils::combn(nrow(A), k - 1L, simplify = FALSE)) {
    M <- A[S, , drop = FALSE]
    if (qr(M)$rank < k - 1L) next
    v <- drop(A %*% svd(M, nv = k)$v[, k])
    if (all(v <= 1e-9) || all(v >= -1e-9)) return(TRUE)
  }
  FALSE
}
verifier("A decompte_maximum() (#247) = test direct du cône des directions de récession : n <= 8, z = 1 à 4, 17 236 configurations, aucun désaccord ; valeur integer (identité mathématique)", {
  n_conf <- 0L; desaccords <- character(0); types <- TRUE
  for (n in 1:8) {
    g <- as.matrix(expand.grid(rep(list(0:2), n)))
    g <- g[g[, 1L] > 0 & g[, n] > 0, , drop = FALSE]
    for (r in seq_len(nrow(g))) {
      e <- g[r, ] > 0; d <- g[r, ] == 2
      C <- tablexp:::decompte_maximum(e, d)
      types <- types && is.integer(C) && length(C) == 1L
      for (z in 1:4) {
        if (sum(e) < z || n <= z) next
        n_conf <- n_conf + 1L
        if ((C >= z) == direction_recession(seq_len(n)[e], d[e], z))
          desaccords <- c(desaccords, sprintf("%s z = %d", paste(g[r, ], collapse = ""), z))
      }
    }
  }
  tous(list(if (identical(n_conf, 17236L)) TRUE else sprintf("%d configurations", n_conf),
            if (!length(desaccords)) TRUE else paste(utils::head(desaccords, 5L), collapse = ", "),
            if (types) TRUE else "valeur non integer"))
})
verifier("A decompte_maximum() (#247) sur exemples écrits à la main : bloc de bord L, bloc intérieur L ou L + 1 (pair supérieur), cellule sans exposition ignorée sans séparer, aucune cellule exposée 0L (valeur calculée à la main)", {
  dm <- tablexp:::decompte_maximum
  tous(list(
    if (identical(dm(rep(TRUE, 5), c(TRUE, TRUE, FALSE, FALSE, FALSE)), 2L)) TRUE else "bord, L = 2",
    if (identical(dm(rep(TRUE, 5), c(FALSE, TRUE, FALSE, FALSE, FALSE)), 2L)) TRUE else "intérieur, L = 1",
    if (identical(dm(rep(TRUE, 6), c(FALSE, TRUE, TRUE, FALSE, FALSE, FALSE)), 2L)) TRUE else "intérieur, L = 2",
    if (identical(dm(rep(TRUE, 7), c(FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, TRUE)), 5L)) TRUE else "intérieur L = 3 + bord",
    if (identical(dm(c(TRUE, TRUE, FALSE, TRUE, TRUE), c(FALSE, TRUE, FALSE, TRUE, FALSE)), 2L)) TRUE
    else "cellule sans exposition entre deux cellules avec décès : un seul bloc intérieur de 2",
    if (identical(dm(rep(FALSE, 3), rep(FALSE, 3)), 0L)) TRUE else "aucune cellule exposée"))
})
verifier("A réponse de travail theta - 1 aux cellules exposées sans décès (réserve R-a d'actuary-approfondi) : jeu DS (8 cellules sans décès), z = 4, lambda = 1e-6 : statut produite (non_convergent avant la règle : m arrondi à 0, D / m = 0 / 0) ; LAML sur [1e-6, 1e8] : lambda^ intérieur (borne NA), 371 297,92 à 1e-4 près en relatif (valeur d'actuary-approfondi ; tolérance au-dessus du plancher de bruit de lambda^, #249) ; un seul âge intérieur avec décès, z = 3 (C = 2 < z, aucun maximum fini) : lisser_poisson() en appel direct reste non_convergent (construire_table() refuse ce cas par lissage_maximum_inexistant, #247) (valeur calculée à la main)", {
  # Tolérance 1e-4 (#249, point 1) : le profil de la LAML est plat ; un
  # décalage constant de la LAML (sans effet en arithmétique exacte) de 1e-9 à
  # 1e-6 déplace lambda^ de 2,0e-6 à 5,5e-6 en relatif (mesuré le 26/11/2026,
  # R 4.3.3), et la forme close de ln |K'K|+ le déplace de 2,0e-6
  # (371 297,919 -> 371 297,170) : plancher de bruit de l'ordre de 1e-5 ; 1e-4
  # le dépasse d'un facteur 10 et reste sous la classe optimisation (1e-3).
  r <- lp(DS, E, 1e-6, 4, X, ldp(N, 4))
  ch <- tablexp:::choisir_lambda_poisson(DS, E, 4, X, c(1e-6, 1e8), ldp(N, 4))
  d <- numeric(N); d[20] <- 10
  tous(list(if (identical(r$statut, "produite")) TRUE else sprintf("statut %s", r$statut),
            if (is.null(ch$echec) && is.na(ch$borne)) TRUE else "lambda^ non intérieur ou échec",
            if (isTRUE(proche(ch$ajustement$lambda, 371297.92, rel = 1e-4, abs = 0))) TRUE
            else sprintf("lambda^ = %.17g", ch$ajustement$lambda),
            if (identical(lp(d, E, 1e3, 3, X, ldp(N, 3))$statut, "non_convergent")) TRUE else "z = 3 : statut produit"))
})
verifier("A lambda_a_la_borne (règle Q1 d'actuary) : lambda retenu = la borne déclarée elle-même, identical(), sans recherche de Brent ; borne inférieure : z = 1, [1e3, 1e12] ; borne supérieure : z = 2, [1e-6, 1e12] (point de Brent 969 106 641 493,46 retenu avant la règle) (identité exacte sur la règle)", {
  bas <- tablexp:::choisir_lambda_poisson(D, E, 1, X, c(1e3, 1e12), ldp(N, 1))
  haut <- tablexp:::choisir_lambda_poisson(D, E, 2, X, c(1e-6, 1e12), ldp(N, 2))
  tous(list(if (identical(bas$borne, "inferieure")) TRUE else sprintf("borne %s", bas$borne),
            if (identical(bas$ajustement$lambda, 1e3)) TRUE else sprintf("lambda = %.17g", bas$ajustement$lambda),
            if (identical(haut$borne, "superieure")) TRUE else sprintf("borne %s", haut$borne),
            if (identical(haut$ajustement$lambda, 1e12)) TRUE else sprintf("lambda = %.17g", haut$ajustement$lambda)))
})
verifier("A exactement z cellules exposées, toutes à décès > 0 : statut produite, interpolation (leviers des cellules exposées à 1 à 1e-10 près), z = 1 à 4", {
  ok <- vapply(1:4, function(z) {
    idx <- round(seq(1, N, length.out = max(z, 2L)))[seq_len(z)]
    if (z == 1L) idx <- 1L
    e <- numeric(N); d <- numeric(N); e[idx] <- E[idx]; d[idx] <- pmax(D[idx], 1)
    r <- lp(d, e, 1e3, z, X, ldp(N, z))
    identical(r$statut, "produite") && isTRUE(proche(r$levier[idx], rep(1, z), rel = 0, abs = 1e-10))
  }, NA)
  all(ok)
})

# --- B. Recoupement (stats) -------------------------------------------------------

verifier("B1 lambda = 1e12 : m^ contre stats::glm(d ~ poly(x, z - 1, raw = TRUE), offset = log(e_c), family = poisson) (epsilon 1e-14), écart relatif <= 1e-6 sur les valeurs ajustées, z = 1 à 4 (limite polynomiale, Biessy, p. 14 ; recoupement)", {
  ctl <- stats::glm.control(epsilon = 1e-14, maxit = 100)
  e <- vapply(1:4, function(z) {
    f <- if (z == 1) stats::fitted(stats::glm(D ~ 1, offset = log(E), family = stats::poisson, control = ctl))
         else stats::fitted(stats::glm(D ~ poly(X, z - 1, raw = TRUE), offset = log(E), family = stats::poisson,
                                       control = ctl))
    max(abs(exp(lp(D, E, 1e12, z, X, ldp(N, z))$theta) * E - unname(f)) / unname(f))
  }, 0)
  if (all(e <= 1e-6)) TRUE else sprintf("écart relatif max %.3g", max(e))
})

# --- C. Catalogues (ADR 0017, point 3.4 ; spécification de forme, § 1) ------------

verifier("C METHODES_LISSAGE, critères admis, estimateur et échelle : wh_poisson lit poisson, pénalité sur ln_mu, declare et laml admis", {
  identical(tablexp:::METHODES_LISSAGE, c("wh_quadratique", "wh_poisson")) &&
    identical(tablexp:::CRITERES_ADMIS_LISSAGE, list(wh_quadratique = "declare", wh_poisson = c("declare", "laml"))) &&
    identical(tablexp:::ESTIMATEUR_LISSAGE[["wh_poisson"]], "poisson") &&
    identical(tablexp:::ECHELLE_PENALITE[["wh_poisson"]], "ln_mu")
})
verifier("C PARAMETRES_ETAPES$lissage : niveau (selon methode = wh_poisson) après ponderation, intervalle_lissage (selon critere_lissage = laml) après parametre_lissage", {
  t <- tablexp:::PARAMETRES_ETAPES$lissage
  identical(t$parametre, c("methode", "plage_ages", "ordre_difference", "critere_lissage", "ponderation", "niveau",
                           "parametre_lissage", "intervalle_lissage")) &&
    identical(t$type, c("character", "double", "double", "character", "character", "double", "double", "double")) &&
    identical(t$selon, c(NA, NA, NA, NA, "methode", "methode", "critere_lissage", "critere_lissage")) &&
    identical(unclass(t$valeurs), list(character(0), character(0), character(0), character(0), "wh_quadratique",
                                       "wh_poisson", "declare", "laml"))
})
verifier("C constantes de wh_poisson (spécification de forme, § 2 ; D12) : valeurs, origines tirées / non tirées de la source", {
  k <- tablexp:::CONSTANTES_LISSAGE_POISSON
  identical(k$constante, c("EPSILON_DEPART_LISSAGE", "EPSILON_DEVIANCE_LISSAGE", "ITERATIONS_MAX_LISSAGE",
                           "DEMI_PAS_MAX_LISSAGE", "POINTS_GRILLE_LISSAGE", "TOLERANCE_BRENT_LISSAGE")) &&
    identical(k$valeur, c(1e-8, 1e-8, 100, 30, 31, 1e-6)) &&
    identical(startsWith(k$origine, "tirée de la source"), c(FALSE, TRUE, FALSE, FALSE, FALSE, FALSE))
})

# --- jeu agrégats écrit à la main et plan ----------------------------------------

AGES <- 40:60
EH <- round(1000 * exp(-0.01 * (AGES - 40)), 3)
DH <- round(EH * 0.002 * exp(0.08 * (AGES - 40)))
jeu <- function(ages = AGES, eh = EH, dh = DH, ef = eh * 1.1, df = round(dh * 0.6))
  data.frame(sexe = rep(c("H", "F"), c(length(ages), length(ages))), age = as.double(c(ages, ages)),
             evenements = as.double(c(dh, df)), exposition_centrale = c(eh, ef), stringsAsFactors = FALSE)
ROLES <- c(sexe = "sexe", age = "age", evenements = "evenements", exposition_centrale = "exposition_centrale")
LISSAGE <- list(methode = "wh_poisson", plage_ages = c(40, 60), ordre_difference = 2, critere_lissage = "declare",
                niveau = 0.95, parametre_lissage = 100)
LAML <- list(methode = "wh_poisson", plage_ages = c(40, 60), ordre_difference = 2, critere_lissage = "laml",
             niveau = 0.95, intervalle_lissage = c(1e-2, 1e4))
VAL <- list(relation_table = "lissee", plage_ages = c(40, 60), tranches_age = c(40, 50), niveau = 0.95,
            replications = 99)
plan_l <- function(lissage = LISSAGE, par_annee = FALSE, estimateurs = "poisson", segmentation = "sexe",
                   validation = NULL) {
  etapes <- list(donnees = list(exclusions = character(0)),
                 exposition = list(convention = "dernier_anniversaire", par_annee = par_annee),
                 brut = list(estimateurs = estimateurs, niveau = 0.95), lissage = lissage)
  p <- list(transition = list(depart = "vivant", arrivee = "deces"),
            periode = list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31")), delai_declaration = 0,
            segmentation = segmentation,
            validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
            etapes = etapes)
  if (!is.null(validation)) {
    p$etapes$validation <- validation
    p$graine <- 22011206L
  }
  p
}
avec <- function(base = LISSAGE, ...) { l <- base; v <- list(...); for (n in names(v)) l[n] <- list(v[[n]]); l }
sans <- function(nom, base = LISSAGE) base[setdiff(names(base), nom)]
rv <- function(...) refus_de(valider_plan(plan_l(...)))
rc <- function(d = jeu(), ...) refus_de(construire_table(d, ROLES, plan_l(...)))

# --- D. Refus de valider_plan(), chacun levé seul (spécification de forme, § 1) ----

verifier("D wh_poisson + declare et wh_poisson + laml admis par valider_plan()", is.null(rv()) && is.null(rv(lissage = LAML)))
verifier("D niveau absent sous wh_poisson : parametre_manquant (gouvernant methode)", controle(
  rv(lissage = sans("niveau")), "construire_table", "parametre_manquant",
  "Étape « lissage » : paramètre(s) requis absent(s) « niveau » sous methode = « wh_poisson » (aucun défaut implicite).",
  list(etape = "lissage", parametre = "niveau", gouvernant = "methode", valeur = "wh_poisson")))
verifier("D ponderation présente sous wh_poisson : parametre_inattendu (gouvernant methode)", controle(
  rv(lissage = avec(ponderation = "exposition")), "construire_table", "parametre_inattendu", NULL,
  list(etape = "lissage", parametre = "ponderation", gouvernant = "methode", valeur = "wh_poisson")))
verifier("D intervalle_lissage absent sous laml : parametre_manquant (gouvernant critere_lissage)", controle(
  rv(lissage = sans("intervalle_lissage", LAML)), "construire_table", "parametre_manquant",
  "Étape « lissage » : paramètre(s) requis absent(s) « intervalle_lissage » sous critere_lissage = « laml » (aucun défaut implicite).",
  list(etape = "lissage", parametre = "intervalle_lissage", gouvernant = "critere_lissage", valeur = "laml")))
verifier("D parametre_lissage sous laml, intervalle_lissage sous declare : parametre_inattendu", tous(list(
  controle(rv(lissage = avec(LAML, parametre_lissage = 100)), "construire_table", "parametre_inattendu", NULL,
           list(etape = "lissage", parametre = "parametre_lissage", gouvernant = "critere_lissage", valeur = "laml")),
  controle(rv(lissage = avec(intervalle_lissage = c(1, 10))), "construire_table", "parametre_inattendu", NULL,
           list(etape = "lissage", parametre = "intervalle_lissage", gouvernant = "critere_lissage",
                valeur = "declare")))))
verifier("D niveau_invalide (module lissage) : 0, 1, NA_real_, 1L, c(0.9, 0.95), nommé, message des intervalles de crédibilité", {
  m <- paste("Le niveau des intervalles de crédibilité (niveau) doit être un nombre (double) unique, sans attribut, fini,",
             "strictement sup\u00e9rieur \u00e0 0 et au plus \u00e9gal \u00e0 1 \u2212 2\u207b\u2075\u00b2 (0,9999999999999998) : entre cette valeur et 1,",
             "(1 + niveau)/2 s'arrondit \u00e0 1 en double pr\u00e9cision et, dans certaines \u00e9tapes, une borne d'intervalle ne serait plus celle du niveau d\u00e9clar\u00e9.")
  tous(lapply(list(0, 1, NA_real_, 1L, c(0.9, 0.95), c(n = 0.95)), function(v)
    controle(rv(lissage = avec(niveau = v)), "lissage", "niveau_invalide", m, list(niveau = v))))
})
verifier("#449 niveau : 1 - 2^-53 refusé (module lissage, niveau_invalide, details$niveau identique à la valeur reçue) ; 1 - 2^-52, 0,95 et 0,99 admis (mutation : garde niveau >= 1 restaurée ; seuil inventé, niveau >= 1 - 2^-52 ou > 0,9999)", {
  r <- rv(lissage = avec(niveau = 1 - 2^-53))
  tous(list(refus = controle(r, "lissage", "niveau_invalide", NULL, list(niveau = 1 - 2^-53)),
            identique = identical(r$details$niveau, 1 - 2^-53),
            admis = all(vapply(c(1 - 2^-52, 0.95, 0.99), function(v) is.null(rv(lissage = avec(niveau = v))), NA))))
})
verifier("D intervalle_lissage_invalide : c(0, 1), c(10, 1), c(1, 1), c(1, Inf), 1, c(1L, 10L), nommé ; message exact, details", {
  m <- paste("L'intervalle du paramètre de lissage (intervalle_lissage) doit être un vecteur double sans attribut de",
             "deux valeurs finies 0 < a < b (bornes de lambda ; recherche de ln lambda dans [ln a, ln b]), sans défaut.")
  tous(lapply(list(c(0, 1), c(10, 1), c(1, 1), c(1, Inf), 1, c(1L, 10L), c(a = 1, b = 10), c(-1, 1)), function(v)
    controle(rv(lissage = avec(LAML, intervalle_lissage = v)), "lissage", "intervalle_lissage_invalide", m,
             list(intervalle_lissage = v))))
})
verifier("D parametre_lissage_invalide sous wh_poisson (lambda = 0)", controle(
  rv(lissage = avec(parametre_lissage = 0)), "lissage", "parametre_lissage_invalide"))
verifier("D estimateur_lissage_absent : wh_poisson sans poisson dans brut ; message exact, details", controle(
  rv(estimateurs = "binomial"), "lissage", "estimateur_lissage_absent",
  "Lissage : la méthode « wh_poisson » lit l'estimateur brut « poisson », absent de l'étape brut (estimateurs : « binomial ») ; l'ajouter à ses estimateurs.",
  list(methode = "wh_poisson", estimateur = "poisson", estimateurs = "binomial")))
verifier("D lissage_par_annee sous wh_poisson (brut poisson admis sous par_annee) : levé par valider_plan(), message exact", controle(
  rv(par_annee = TRUE), "lissage", "lissage_par_annee",
  "Lissage : découpage par année (par_annee = TRUE) non admis : le lissage porte sur l'âge seul.",
  list(par_annee = TRUE)))
verifier("D methode_lissage_invalide : message liste les deux méthodes", controle(
  rv(lissage = avec(methode = "wh_autre")), "lissage", "methode_lissage_invalide",
  "La méthode de lissage (methode) doit être une chaîne unique, sans attribut, prise dans « wh_quadratique », « wh_poisson », sans défaut."))
verifier("D ordre des refus de valeurs : niveau avant parametre_lissage, intervalle avant estimateur", tous(list(
  controle(rv(lissage = avec(niveau = 2, parametre_lissage = 0)), "lissage", "niveau_invalide"),
  controle(rv(lissage = avec(LAML, intervalle_lissage = c(2, 1)), estimateurs = "binomial"), "lissage",
           "intervalle_lissage_invalide"))))
verifier("D controler_parametres_lissage() : arguments formels hors contexte = paramètres du catalogue, dans l'ordre (ADR 0017, point 3.5)",
         identical(names(formals(tablexp:::controler_parametres_lissage)),
                   c(tablexp:::PARAMETRES_ETAPES$lissage$parametre, "brut", "par_annee")))

# --- F. Refus en cours d'étape (spécification de forme, § 1 ; Q4 de #239) ----------

verifier("F lissage_evenement_sans_exposition (appel direct : la recette agrégats refuse la ligne, ligne_invalide de donnees) : H, âge 50, E^c = 0 et D = 4 ; message exact", {
  ex <- construire_table(jeu(), ROLES, plan_l())$etapes$exposition$resultat$exposition
  i <- which(ex$sexe == "H" & ex$age == 50L)
  ex$exposition_centrale[i] <- 0; ex$evenements[i] <- 4L
  controle(refus_de(tablexp:::calculer_lissage(ex, NULL, "sexe", "dernier_anniversaire", "wh_poisson", c(40, 60), 2,
                                               "declare", NULL, 0.95, 100, NULL, etat_de = "tete")),
           "lissage", "lissage_evenement_sans_exposition",
           paste("Lissage : 1 cellule(s) de la plage d'âges 40 à 60 sans exposition centrale (E^c = 0) qui comptent des",
                 "décès : sexe = « H » (âge 50 : D = 4). La vraisemblance de Poisson y est nulle quel que soit mu",
                 "(attendu E^c mu nul, décès observés) : le lissage est refusé."))
})
verifier("F pas de refus D > E^i sous wh_poisson : H, âge 50, D = 30 > E^c = 20 admis (ADR 0017, point 15)", {
  eh <- EH; eh[11L] <- 20; dh <- DH; dh[11L] <- 30
  x <- construire_table(jeu(eh = eh, dh = dh, ef = EH * 1.1), ROLES, plan_l())
  t <- x$etapes$lissage$resultat$table_lissee
  is.null(refus_de(x)) && all(t$qx > 0 & t$qx < 1)
})
verifier("F lissage_plage_bornee_sans_exposition (D11) sous wh_poisson : plage 39 à 60", controle(
  rc(lissage = avec(plage_ages = c(39, 60))), "lissage", "lissage_plage_bornee_sans_exposition"))
verifier("F lissage_cellules_insuffisantes sous wh_poisson : âges 40 et 60 seuls observés, z = 3 ; message de la vraisemblance de Poisson", {
  d <- jeu(ages = c(40, 60), eh = EH[c(1L, 21L)], dh = DH[c(1L, 21L)])
  controle(rc(d, lissage = avec(ordre_difference = 3)), "lissage", "lissage_cellules_insuffisantes",
           paste("Lissage : 2 segment(s) comptent moins de z = 3 cellule(s) de poids non nul sur la plage d'âges 40 à 60 :",
                 "sexe = « F » (2 cellule(s) de poids non nul) ; sexe = « H » (2 cellule(s) de poids non nul). La",
                 "vraisemblance de Poisson pénalisée n'a pas de maximum unique (au moins z cellules exposées requises :",
                 "la pénalité ne contraint pas les polynômes de degré z - 1)."))
})
verifier("F lissage_sans_deces sous wh_poisson : segment F sans décès", controle(
  rc(jeu(df = rep(0, length(AGES)))), "lissage", "lissage_sans_deces"))
verifier("F lissage_interpolation_deces_nul (Q4 de #239) : âges 40 et 60 seuls observés, z = 2, H sans décès à 40 ; message exact, details", {
  d <- jeu(ages = c(40, 60), eh = EH[c(1L, 21L)], dh = c(0, DH[21L]), df = c(2, 3))
  controle(rc(d), "lissage", "lissage_interpolation_deces_nul",
           paste("Lissage : 1 segment(s) comptent exactement z = 2 cellule(s) exposée(s) (E^c > 0), dont au moins une sans",
                 "décès, sur la plage d'âges 40 à 60 : sexe = « H » (âge(s) sans décès : 40). La vraisemblance de",
                 "Poisson pénalisée y interpole les taux bruts et ln mu tend vers -infini aux cellules sans décès :",
                 "aucun maximum fini, aucune table lissée n'est produite (élargir la plage d'âges ou réduire l'ordre",
                 "des différences)."))
})
verifier("F témoin : sans la règle, exactement z cellules exposées dont une sans décès ne convergent pas (lisser_poisson() : non_convergent ou rang_deficient)", {
  e <- numeric(21); d <- numeric(21); e[c(1, 21)] <- EH[c(1, 21)]; d[21] <- DH[21]
  lp(d, e, 100, 2, AGES, ldp(21, 2))$statut %in% c("non_convergent", "rang_deficient")
})
# Message de lissage_maximum_inexistant (#247 ; ADR 0017, annotation du
# 26/11/2026, point 15.3) pour le seul segment H, z et détail donnés.
MESSAGE_247 <- function(z, detail)
  paste(sprintf(paste("Lissage : 1 segment(s) sans maximum fini de la vraisemblance de Poisson pénalisée sur la plage",
                      "d'âges 40 à 60 (z = %d) : sexe = « H » (%s)."), z, detail),
        "Le maximum existe si et seulement si C >= z, C décompte des blocs de cellules exposées consécutives avec",
        "décès (un bloc de L cellules compte L s'il contient la première ou la dernière cellule exposée, sinon L",
        "arrondi au pair supérieur) ; la condition ne dépend ni de lambda ni des effectifs. Élargir la plage d'âges,",
        "regrouper des segments ou prendre ordre_difference au plus égal au plus petit C cité.")
# Décès du segment H aux seuls âges `ages` (10 chacun) ; F : décès de DH * 0,6.
jeu_247 <- function(ages) { dh <- numeric(length(AGES)); dh[ages - 39L] <- 10; jeu(dh = dh, df = round(DH * 0.6)) }
verifier("F lissage_maximum_inexistant (A6, #247) : décès d'un segment au seul âge 60, z = 2 (C = 1) ; message exact, sans lambda (valeur calculée à la main)", controle(
  rc(jeu_247(60L)), "lissage", "lissage_maximum_inexistant", MESSAGE_247(2L, "âge(s) avec décès : 60, C = 1")))
verifier("F details de lissage_interpolation_deces_nul et de lissage_maximum_inexistant : plage, ordre, segments cités (clés), decompte (integer), aucun parametre_lissage", {
  d <- jeu(ages = c(40, 60), eh = EH[c(1L, 21L)], dh = c(0, DH[21L]), df = c(2, 3))
  r1 <- rc(d)
  r2 <- rc(jeu_247(60L))
  identical(names(r1$details), c("plage_ages", "ordre_difference", "segments")) &&
    identical(r1$details$segments$sexe, "H") && identical(r1$details$ordre_difference, 2) &&
    identical(names(r2$details), c("plage_ages", "ordre_difference", "segments", "decompte")) &&
    identical(r2$details$segments$sexe, "H") && identical(r2$details$decompte, 1L) &&
    identical(r2$details$plage_ages, c(40, 60)) && identical(r2$details$ordre_difference, 2)
})
verifier("F lissage_maximum_inexistant sous laml (A6, #247) : refus avant tout lambda de la grille, details sans parametre_lissage", {
  r <- rc(jeu_247(60L), lissage = LAML)
  ok <- controle(r, "lissage", "lissage_maximum_inexistant", MESSAGE_247(2L, "âge(s) avec décès : 60, C = 1"))
  if (!isTRUE(ok)) return(ok)
  identical(names(r$details), c("plage_ages", "ordre_difference", "segments", "decompte"))
})
# Cas obligatoires de #247 (ADR 0017, annotation du 26/11/2026, point 15.7 ;
# remesure (0'), § 4) : sous declare (lambda = 100) et sous laml, refus
# lissage_maximum_inexistant sans aucun appel de lisser_poisson() (trace() à
# l'entrée, dans l'espace de noms installé : un appel lève une erreur qui
# n'est pas un refus, rendue en texte ; comparée par son début ASCII, le
# message « appelée » n'étant pas marqué UTF-8 sous la locale C) ; témoin de
# la trace : un cas produit l'appelle.
sans_lisser_poisson <- function(expr) {
  ns <- asNamespace("tablexp")
  suppressMessages(trace("lisser_poisson", quote(stop("appelée")), where = ns, print = FALSE))
  on.exit(suppressMessages(untrace("lisser_poisson", where = ns)))
  tryCatch(expr, refus_tablexp = function(r) r, error = function(e) conditionMessage(e))
}
CAS_247 <- list(
  list(nom = "décès au seul âge extrême 60, z = 2", ages = 60L, z = 2, detail = "âge(s) avec décès : 60, C = 1"),
  list(nom = "un âge intérieur (50), z = 3", ages = 50L, z = 3, detail = "âge(s) avec décès : 50, C = 2"),
  list(nom = "deux âges intérieurs consécutifs (50, 51), z = 3", ages = c(50L, 51L), z = 3,
       detail = "âge(s) avec décès : 50, 51, C = 2"),
  list(nom = "les deux âges extrêmes (40, 60), z = 3", ages = c(40L, 60L), z = 3,
       detail = "âge(s) avec décès : 40, 60, C = 2"))
for (cas in CAS_247) for (b in list(LISSAGE, LAML))
  verifier(sprintf("F lissage_maximum_inexistant (#247), %s, sous %s : message exact, decompte, aucun appel de lisser_poisson() (valeur calculée à la main)",
                   cas$nom, b$critere_lissage), {
    r <- sans_lisser_poisson(construire_table(jeu_247(cas$ages), ROLES, plan_l(avec(b, ordre_difference = cas$z))))
    if (is.character(r)) return(sprintf("erreur : %s", r))
    ok <- controle(r, "lissage", "lissage_maximum_inexistant", MESSAGE_247(as.integer(cas$z), cas$detail))
    if (!isTRUE(ok)) return(ok)
    identical(r$details$decompte, as.integer(sub(".*C = ", "", cas$detail)))
  })
verifier("F témoins positifs de #247, sous declare et laml : un âge intérieur (50), z = 2 (C = 2) ; âges 40 et 50, z = 3 (C = 3) : table produite ; la trace de lisser_poisson() y lève l'erreur (témoin de la trace)", tous(unlist(lapply(list(
  list(ages = 50L, z = 2), list(ages = c(40L, 50L), z = 3)), function(cas) lapply(list(LISSAGE, LAML), function(b) {
    p <- plan_l(avec(b, ordre_difference = cas$z))
    x <- refus_de(construire_table(jeu_247(cas$ages), ROLES, p))
    t <- sans_lisser_poisson(construire_table(jeu_247(cas$ages), ROLES, p))
    if (!is.null(x)) sprintf("refus %s", x$motif)
    else if (!(is.character(t) && startsWith(t, "appel"))) "trace de lisser_poisson() sans effet"
    else TRUE
  })), recursive = FALSE)))
# Segment F seul, puis les deux segments (#247 ; constat M2 de l'audit) :
# décès au seul âge 60, z = 2 (C = 1) ; segments cités dans l'ordre de la
# table des segments (F, H).
TEXTE_247 <- paste("Le maximum existe si et seulement si C >= z, C décompte des blocs de cellules exposées consécutives",
                   "avec décès (un bloc de L cellules compte L s'il contient la première ou la dernière cellule exposée,",
                   "sinon L arrondi au pair supérieur) ; la condition ne dépend ni de lambda ni des effectifs. Élargir la",
                   "plage d'âges, regrouper des segments ou prendre ordre_difference au plus égal au plus petit C cité.")
verifier("F lissage_maximum_inexistant (#247) sur le segment F seul (décès au seul âge 60, z = 2, C = 1 ; H complet) : message exact, segments F, decompte 1L (valeur calculée à la main)", {
  d60 <- numeric(length(AGES)); d60[21L] <- 6
  r <- rc(jeu(df = d60))
  ok <- controle(r, "lissage", "lissage_maximum_inexistant",
                 paste("Lissage : 1 segment(s) sans maximum fini de la vraisemblance de Poisson pénalisée sur la plage",
                       "d'âges 40 à 60 (z = 2) : sexe = « F » (âge(s) avec décès : 60, C = 1).", TEXTE_247))
  if (!isTRUE(ok)) return(ok)
  if (identical(r$details$segments$sexe, "F") && identical(r$details$decompte, 1L)) TRUE else "details différents"
})
verifier("F lissage_maximum_inexistant (#247) sur les deux segments (décès au seul âge 60, z = 2) : message au pluriel exact, segments F et H, decompte c(1L, 1L) (valeur calculée à la main)", {
  d60 <- numeric(length(AGES)); d60[21L] <- 10
  r <- rc(jeu(dh = d60, df = d60))
  ok <- controle(r, "lissage", "lissage_maximum_inexistant",
                 paste("Lissage : 2 segment(s) sans maximum fini de la vraisemblance de Poisson pénalisée sur la plage",
                       "d'âges 40 à 60 (z = 2) : sexe = « F » (âge(s) avec décès : 60, C = 1) ; sexe = « H » (âge(s)",
                       "avec décès : 60, C = 1).", TEXTE_247))
  if (!isTRUE(ok)) return(ok)
  if (identical(r$details$segments$sexe, c("F", "H")) && identical(r$details$decompte, c(1L, 1L))) TRUE
  else "details différents"
})
verifier("F ordre des refus (#247) : âges 40 et 60 seuls observés, z = 2, H sans décès à 40 (C = 1 < z) : lissage_interpolation_deces_nul, premier dans l'ordre", {
  d <- jeu(ages = c(40, 60), eh = EH[c(1L, 21L)], dh = c(0, DH[21L]), df = c(2, 3))
  ok <- controle(rc(d), "lissage", "lissage_interpolation_deces_nul")
  if (!isTRUE(ok)) return(ok)
  if (identical(tablexp:::decompte_maximum(c(TRUE, TRUE), c(FALSE, TRUE)), 1L)) TRUE else "C différent de 1"
})
# Comportement spécifié, non défaut connu : le plafond ITERATIONS_MAX_LISSAGE
# (100) est une constante déclarée et le refus lissage_non_convergent est
# prescrit (#247). Mesure d'actuary (26/11/2026, R 4.3.3, plafond relevé hors
# dépôt) : PIRLS converge sur ce jeu en 107 itérations, vers un optimum où
# theta descend à -88 606,7 et où m s'annule en flottant sur 54 des 71 âges
# (C = z, cas limite : maximum fini mais dégénéré). Relever le plafond ne
# produirait pas de table : le refus deviendrait
# lissage_maximum_non_representable (#389 ; motif dépendant du plafond,
# sous-question acceptée par le mainteneur le 29/11/2026) ; témoin du refus de
# principe : le même jeu à lambda = 1e3, plus bas.
verifier("F lissage_non_convergent à maximum existant (#247 ; cas de la remesure (0'), § 4) : âges 20 à 90, H décès 10 aux âges 21 et 24 (C = 4), F décès à tous les âges, z = 4, lambda = 1 déclaré : segment H, plafond de 100 itérations (lisser_poisson() : 100 itérations) ; message exact (constat de mesure, R 4.3.3)", {
  a <- 20:90
  eh <- round(1000 * exp(-0.01 * (a - 20)), 3)
  dh <- numeric(length(a)); dh[a %in% c(21, 24)] <- 10
  r <- rc(jeu(ages = a, eh = eh, dh = dh, df = rep(10, length(a))),
          lissage = avec(plage_ages = c(20, 90), ordre_difference = 4, parametre_lissage = 1))
  direct <- lp(dh, eh, 1, 4, a, ldp(length(a), 4))
  tous(list(
    controle(r, "lissage", "lissage_non_convergent",
             paste("Lissage : l'algorithme de la vraisemblance de Poisson pénalisée ne converge pas pour sexe = « H »,",
                   "lambda = 1 (plafond de 100 itérations atteint, déviance pénalisée non décroissante ou non finie après",
                   "30 divisions du pas sans convergence numérique, ou rang numérique du système perdu en cours",
                   "d'itération) ; le maximum existe pour ces données (condition C >= z vérifiée avant les itérations)",
                   "mais n'est pas atteint numériquement ; aucune table lissée n'est produite."),
             NULL),
    if (identical(names(r$details), c("plage_ages", "ordre_difference", "segments", "parametre_lissage")) &&
        identical(r$details$segments$sexe, "H") && identical(r$details$parametre_lissage, 1)) TRUE
    else "details différents",
    if (identical(tablexp:::decompte_maximum(eh > 0, dh > 0), 4L)) TRUE else "C différent de 4",
    if (identical(direct$statut, "non_convergent") && identical(direct$iterations, 100L)) TRUE
    else sprintf("lisser_poisson() : %s, %d itération(s)", direct$statut, direct$iterations)))
})
verifier("F lissage_non_convergent à maximum existant sous laml (#247 ; constat M1 de l'audit) : même jeu (C = 4, z = 4), intervalle_lissage = c(1, 1e4) : segment H cité au lambda de la grille où l'algorithme échoue, la borne inférieure 1 (constat de mesure, R 4.3.3)", {
  a <- 20:90
  eh <- round(1000 * exp(-0.01 * (a - 20)), 3)
  dh <- numeric(length(a)); dh[a %in% c(21, 24)] <- 10
  r <- rc(jeu(ages = a, eh = eh, dh = dh, df = rep(10, length(a))),
          lissage = avec(LAML, plage_ages = c(20, 90), ordre_difference = 4, intervalle_lissage = c(1, 1e4)))
  ok <- controle(r, "lissage", "lissage_non_convergent")
  if (!isTRUE(ok)) return(ok)
  if (identical(r$details$segments$sexe, "H") && identical(r$details$parametre_lissage, 1)) TRUE
  else sprintf("segments %s, parametre_lissage %.17g", paste(r$details$segments$sexe, collapse = ", "),
               r$details$parametre_lissage)
})
# Maximum fini (C >= z) non représentable en double (#389 ; option (a) du
# mainteneur, 29/11/2026 ; avis d'actuary-approfondi, commentaire 7257965273,
# § 5) : sur l'ajustement retenu du segment, une cellule exposée où
# m^ = E^c exp(theta^) ou le levier vaut 0 en double refuse le segment ;
# lisser_poisson() reste produite (le critère n'en est pas un statut). Jeu du
# cas lissage_non_convergent ci-dessus (âges 20 à 90, segment H), décès de 10
# aux âges donnés ; F décès à tous les âges.
A_389 <- 20:90
EH_389 <- round(1000 * exp(-0.01 * (A_389 - 20)), 3)
deces_389 <- function(ages) { d <- numeric(length(A_389)); d[A_389 %in% ages] <- 10; d }
jeu_389 <- function(ages) jeu(ages = A_389, eh = EH_389, dh = deces_389(ages), df = rep(10, length(A_389)))
lissage_389 <- function(...) avec(plage_ages = c(20, 90), ordre_difference = 4, ...)
# Message attendu ; segments : sexe, lambda (texte %.17g) et âges des
# cellules nulles, un élément par segment refusé, dans l'ordre.
MESSAGE_389 <- function(sexe, lambda, nulles) {
  if (!is.list(nulles)) nulles <- list(nulles)
  cites <- vapply(seq_along(sexe), function(k)
    paste0("sexe = « ", sexe[k], " », lambda = ", lambda[k], ", ", length(nulles[[k]]),
           " cellule(s) exposée(s) (âge(s) ", paste(nulles[[k]], collapse = ", "), ")"), "")
  paste0("Lissage : le maximum de la vraisemblance de Poisson pénalisée existe (C >= z) mais n'est pas ",
         "représentable en double précision pour ", length(sexe), " segment(s) : ", paste(cites, collapse = " ; "),
         ". Sur ces cellules exposées, m^ = E^c exp(theta^) ou le levier vaut 0 en arithmétique flottante : la ",
         "table lissée y vaudrait q = 0 ou un taux à la limite de la double précision, et les leviers, les ",
         "variances et la LAML porteraient sur un autre problème ; aucune table lissée n'est produite. Le ",
         "paramètre de lissage ne contraint pas la partie non pénalisée du lissage (polynôme de degré z - 1 en ln ",
         "mu) : l'augmenter ne suffit pas en général ; réduire l'ordre des différences, regrouper des segments ou ",
         "restreindre la plage d'âges.")
}
# details du refus : plage, ordre, segment H, lambda retenu, nombre et âges
# des cellules nulles.
details_389 <- function(r, lambda, nulles) {
  if (is.null(r)) return("aucun refus levé")
  dt <- r$details
  if (identical(names(dt), c("plage_ages", "ordre_difference", "segments", "parametre_lissage", "cellules", "ages")) &&
      identical(dt$plage_ages, c(20, 90)) && identical(dt$ordre_difference, 4) &&
      identical(dt$segments$sexe, "H") && identical(dt$parametre_lissage, lambda) &&
      identical(dt$cellules, length(nulles)) && identical(dt$ages, list(nulles))) TRUE
  else "details différents"
}
# Ajustement direct de lisser_poisson() sur le segment H : statut, itérations,
# cellules exposées où m^ ou le levier vaut 0.
direct_389 <- function(ages, lambda) {
  r <- lp(deces_389(ages), EH_389, lambda, 4, A_389, ldp(length(A_389), 4))
  m <- exp(r$theta) * EH_389
  list(statut = r$statut, iterations = r$iterations, nulles = A_389[m == 0 | r$levier == 0])
}
verifier("F lissage_maximum_non_representable (#389, refus de principe ; cas lissage_non_convergent ci-dessus) : H décès aux âges 21 et 24 (C = 4 = z), z = 4, lambda = 1e3 déclaré : lisser_poisson() produite en 28 itérations, m^ = 0 aux 43 âges 48 à 90 ; construire_table() refuse le segment H ; message exact, details (constat de mesure, R 4.3.3)", {
  r <- rc(jeu_389(c(21, 24)), lissage = lissage_389(parametre_lissage = 1e3))
  dr <- direct_389(c(21, 24), 1e3)
  tous(list(
    controle(r, "lissage", "lissage_maximum_non_representable", MESSAGE_389("H", "1000", 48:90)),
    details_389(r, 1e3, 48:90),
    if (identical(tablexp:::decompte_maximum(EH_389 > 0, deces_389(c(21, 24)) > 0), 4L)) TRUE else "C différent de 4",
    if (identical(dr$statut, "produite") && identical(dr$iterations, 28L) && identical(dr$nulles, 48:90)) TRUE
    else sprintf("lisser_poisson() : %s, %d itération(s), %d cellule(s) nulle(s)", dr$statut, dr$iterations,
                 length(dr$nulles))))
})
verifier("F lissage_maximum_non_representable (#389) sous laml : même jeu (C = 4, z = 4), intervalle_lissage = c(10, 1e4) : lambda retenu la borne inférieure 10, m^ = 0 aux 47 âges 44 à 90 ; message exact, details (constat de mesure, R 4.3.3)", {
  r <- rc(jeu_389(c(21, 24)), lissage = avec(LAML, plage_ages = c(20, 90), ordre_difference = 4,
                                             intervalle_lissage = c(10, 1e4)))
  tous(list(controle(r, "lissage", "lissage_maximum_non_representable", MESSAGE_389("H", "10", 44:90)),
            details_389(r, 10, 44:90)))
})
verifier("F lissage_maximum_non_representable (#389) à C > z, bout en bout : H décès aux âges 21, 24 et 27 (C = 6), z = 4, lambda = 1e4 déclaré : lisser_poisson() produite, m^ = 0 aux 30 âges 61 à 90 ; construire_table() refuse (avant #389 : table produite, qx = 0 et levier = 0 sur ces 30 cellules exposées, d'état qx_arrondi_un par la borne supérieure de crédibilité) ; message exact (constat de mesure, R 4.3.3)", {
  r <- rc(jeu_389(c(21, 24, 27)), lissage = lissage_389(parametre_lissage = 1e4))
  dr <- direct_389(c(21, 24, 27), 1e4)
  tous(list(
    controle(r, "lissage", "lissage_maximum_non_representable", MESSAGE_389("H", "10000", 61:90)),
    if (identical(tablexp:::decompte_maximum(EH_389 > 0, deces_389(c(21, 24, 27)) > 0), 6L)) TRUE else "C différent de 6",
    if (identical(dr$statut, "produite") && identical(dr$nulles, 61:90)) TRUE
    else sprintf("lisser_poisson() : %s, %d cellule(s) nulle(s)", dr$statut, length(dr$nulles))))
})
# Table produite du segment H (lambda déclaré, z = 4) : table lissée et
# motifs des avertissements de l'étape, ou le motif du refus.
produite_389 <- function(ages, lambda) {
  x <- tryCatch(construire_table(jeu_389(ages), ROLES, plan_l(lissage = lissage_389(parametre_lissage = lambda))),
                refus_tablexp = function(r) r)
  if (inherits(x, "refus_tablexp")) return(sprintf("refus %s", x$motif))
  t <- x$etapes$lissage$resultat$table_lissee
  list(h = t[t$sexe == "H", , drop = FALSE], avertissements = x$avertissements$code[x$avertissements$etape == "lissage"])
}
verifier("F témoin non dégénéré à C = z (#389) : H décès aux âges 20, 55 et 90 (C = 4 = z), z = 4, lambda = 1e6 déclaré : table produite, 71 âges H tous d'état observee, qx > 0 et levier > 0, aucun avertissement qx_arrondi_un (constat de mesure, R 4.3.3)", {
  p <- produite_389(c(20, 55, 90), 1e6)
  if (is.character(p)) return(p)
  h <- p$h
  tous(list(
    if (identical(tablexp:::decompte_maximum(EH_389 > 0, deces_389(c(20, 55, 90)) > 0), 4L)) TRUE else "C différent de 4",
    if (identical(nrow(h), 71L) && all(h$etat == "observee") && all(h$qx > 0) && all(h$levier > 0)) TRUE
    else sprintf("%d ligne(s) H, non observee : %d, qx nul : %d, levier nul : %d", nrow(h), sum(h$etat != "observee"),
                 sum(h$qx == 0), sum(h$levier == 0)),
    if (!("qx_arrondi_un" %in% p$avertissements)) TRUE else "avertissement qx_arrondi_un"))
})
verifier("F limite assumée de l'option (a) (#389) : table produite malgré q^ ≈ 1e-144, critère exact sans seuil : H décès aux âges 55 et 58 (C = 4 = z), z = 4, lambda = 1e3 déclaré : qx > 0 et levier > 0 sur les 71 âges H, aucun d'état interpolee (borne supérieure de crédibilité arrondie à 1 sur 57 âges : état qx_arrondi_un) (constat de mesure, R 4.3.3)", {
  p <- produite_389(c(55, 58), 1e3)
  if (is.character(p)) return(p)
  h <- p$h
  tous(list(
    if (identical(tablexp:::decompte_maximum(EH_389 > 0, deces_389(c(55, 58)) > 0), 4L)) TRUE else "C différent de 4",
    if (identical(nrow(h), 71L) && all(h$qx > 0) && all(h$levier > 0) && !any(h$etat == "interpolee")) TRUE
    else sprintf("%d ligne(s) H, qx nul : %d, levier nul : %d", nrow(h), sum(h$qx == 0), sum(h$levier == 0)),
    if (min(h$qx) < 1e-140) TRUE else sprintf("q^ minimal %.3g", min(h$qx))))
})
verifier("F lissage_maximum_non_representable (#389) sur deux segments : F décès aux âges 21, 24 et 27, H aux âges 21 et 24, E^c égales, z = 4, lambda = 1e3 déclaré : segments F (31 cellules, âges 60 à 90) puis H (43 cellules, âges 48 à 90) ; message au pluriel exact, details (constat de mesure, R 4.3.3)", {
  d <- jeu(A_389, EH_389, deces_389(c(21, 24)), ef = EH_389, df = deces_389(c(21, 24, 27)))
  r <- rc(d, lissage = lissage_389(parametre_lissage = 1e3))
  ok <- controle(r, "lissage", "lissage_maximum_non_representable",
                 MESSAGE_389(c("F", "H"), c("1000", "1000"), list(60:90, 48:90)))
  if (!isTRUE(ok)) return(ok)
  dt <- r$details
  if (identical(dt$segments$sexe, c("F", "H")) && identical(dt$cellules, c(31L, 43L)) &&
      identical(dt$parametre_lissage, c(1000, 1000)) && identical(dt$ages, list(60:90, 48:90))) TRUE
  else "details différents"
})
# Branche « levier == 0 » du critère (m == 0 | levier == 0, R/lissage.R, #389),
# témoin de #412 : aucun ajustement connu ne l'atteint à m^ > 0 (432 ajustements
# balayés, chiffre rapporté par #412), la branche est donc exercée sur un ajustement fabriqué. lisser_poisson()
# est remplacée dans l'espace de noms par un enrobage qui rend l'ajustement réel
# avec le levier de la cellule d'âge 50 forcé à 0 (m^ > 0 : ajustement réel de
# lambda = 100) ; le binding est restauré puis reverrouillé quoi qu'il arrive.
avec_levier_nul <- function(expr, indice) {
  ns <- asNamespace("tablexp")
  orig <- get("lisser_poisson", envir = ns)
  unlockBinding("lisser_poisson", ns)
  on.exit({ assign("lisser_poisson", orig, envir = ns); lockBinding("lisser_poisson", ns) })
  assign("lisser_poisson", function(D, Ec, lambda, z, x, log_det_p, ...) {
    r <- orig(D, Ec, lambda, z, x, log_det_p, ...)
    r$levier[indice] <- 0
    r
  }, envir = ns)
  force(expr)
}
verifier("F lissage_maximum_non_representable (#412), branche levier == 0 à m^ > 0 : lisser_poisson() enrobée (levier forcé à 0 à l'âge 50, indice 11, aux deux segments), jeu(), z = 2, lambda = 100 déclaré : refus ; segments F, H, une cellule (âge 50) chacun, lambda 100 (ajustement fabriqué) ; sans l'enrobage, table produite ; binding restauré et verrouillé", {
  temoin <- rc()
  r <- refus_de(avec_levier_nul(construire_table(jeu(), ROLES, plan_l()), 11L))
  ok <- controle(r, "lissage", "lissage_maximum_non_representable")
  if (!isTRUE(ok)) return(ok)
  dt <- r$details
  tous(list(
    if (is.null(temoin)) TRUE else "refus sans l'enrobage",
    if (identical(dt$segments$sexe, c("F", "H")) && identical(dt$cellules, c(1L, 1L)) &&
        identical(dt$parametre_lissage, c(100, 100)) && identical(dt$ages, list(50L, 50L))) TRUE else "details différents",
    if (grepl("1 cellule(s) exposée(s) (âge(s) 50)", conditionMessage(r), fixed = TRUE)) TRUE else "message sans la cellule d'âge 50",
    if (bindingIsLocked("lisser_poisson", asNamespace("tablexp"))) TRUE else "binding non reverrouillé",
    if (is.null(rc())) TRUE else "enrobage non retiré"))
})
verifier("F lissage_systeme_rang_deficient sous wh_poisson : lambda = 1e20, z = 3 ; message de la variante (b), details", {
  r <- rc(lissage = avec(parametre_lissage = 1e20, ordre_difference = 3))
  ok <- controle(r, "lissage", "lissage_systeme_rang_deficient")
  if (!isTRUE(ok)) return(ok)
  tous(list(startsWith(conditionMessage(r), paste("Lissage : système des moindres carrés augmentés de l'algorithme de la",
                                                  "vraisemblance de Poisson pénalisée numériquement de rang déficient")),
            identical(r$details$parametre_lissage, rep(1e20, nrow(r$details$segments)))))
})

# --- G. Résultat : structure, contrat, recalcul ------------------------------------

X1 <- construire_table(jeu(), ROLES, plan_l())
L1 <- X1$etapes$lissage
verifier("G etapes$lissage$parametres sous declare : paramètres du plan dans l'ordre du catalogue, puis convention, estimateur_brut (poisson), echelle_penalite (ln_mu), regle_force, hypothese, reference_methode, constantes (4 lignes), statuts (sans segments/parametre_lissage ; bornes de crédibilité sans constat de couverture versé, #246, suivi de la mention d'indépendance, #329, nature credibilite, #359, D-b (a))", {
  p <- L1$parametres
  identical(names(p), c("methode", "plage_ages", "ordre_difference", "critere_lissage", "niveau", "parametre_lissage",
                        "convention", "estimateur_brut", "echelle_penalite", "regle_force", "hypothese",
                        "reference_methode", "constantes", "statuts")) &&
    identical(p[1:6], LISSAGE) && identical(p$estimateur_brut, "poisson") && identical(p$echelle_penalite, "ln_mu") &&
    identical(p$constantes$constante, tablexp:::CONSTANTES_LISSAGE_POISSON$constante[1:4]) &&
    identical(rownames(p$constantes), as.character(1:4)) &&
    !("segments/parametre_lissage" %in% p$statuts$grandeur) &&
    identical(p$reference_methode, tablexp:::texte_moteur(tablexp:::REFERENCE_METHODE_LISSAGE_POISSON)) &&
    grepl("theta_0 = 0 aux cellules sans exposition", p$hypothese, fixed = TRUE) &&
    all(endsWith(p$statuts$statut[p$statuts$grandeur %in% c("table_lissee/borne_inf_credibilite",
                                                             "table_lissee/borne_sup_credibilite")],
                 paste("couverture fréquentiste non établie (aucun constat de simulation versé) ; unités d'observation",
                       "indépendantes ; sous l'unité contrat, les décès sont sur-dispersés et l'intervalle, à",
                       "ajustement donné, est plus étroit que sous un modèle de quasi-Poisson (demi-largeur sur",
                       "l'échelle de theta divisée par la racine du facteur de sur-dispersion), sans conséquence",
                       "établie sur la couverture"))) &&
    !any(grepl("documenté", p$statuts$statut, fixed = TRUE))
})
XL <- construire_table(jeu(), ROLES, plan_l(lissage = LAML))
verifier("G sous laml : intervalle_lissage dans les paramètres, constantes (6 lignes), statut de segments/parametre_lissage", {
  p <- XL$etapes$lissage$parametres
  identical(names(p)[1:6], names(LAML)) && identical(p$intervalle_lissage, c(1e-2, 1e4)) &&
    identical(nrow(p$constantes), 6L) && "segments/parametre_lissage" %in% p$statuts$grandeur
})
verifier("G noms de lignes automatiques (.row_names_info(x, type = 1L) < 0, condition de l'aplatissement des références, #225) pour chaque data.frame de etapes$lissage, sous declare et sous laml ; au moins constantes, statuts, table_lissee, segments comptés (valeur calculée à la main)", {
  vus <- function(v, chemin) {
    if (is.data.frame(v)) return(setNames(.row_names_info(v, type = 1L) < 0L, chemin))
    if (is.list(v)) return(unlist(lapply(names(v), function(n) vus(v[[n]], paste0(chemin, "/", n)))))
    NULL
  }
  r <- list(declare = vus(X1$etapes$lissage, "lissage"), laml = vus(XL$etapes$lissage, "lissage"))
  attendus <- paste0("lissage/", c("parametres/constantes", "parametres/statuts", "resultat/table_lissee",
                                   "resultat/segments"))
  if (!all(vapply(r, function(x) all(attendus %in% names(x)), NA))) return("data.frame attendus non parcourus")
  mauvais <- unlist(lapply(names(r), function(k) { m <- names(r[[k]])[!r[[k]]]; if (length(m)) paste(k, m) }))
  if (length(mauvais)) sprintf("noms de lignes non automatiques : %s", paste(mauvais, collapse = " ; ")) else TRUE
})
verifier("G table_lissee : data.frame nu, colonnes sexe, age, qx, etat, levier, ponderee (logical, ADR 0017, point 5.8 (ii), #386), borne_inf_credibilite, borne_sup_credibilite ; bornes encadrant qx", {
  t <- L1$resultat$table_lissee
  identical(class(t), "data.frame") &&
    identical(names(t), c("sexe", "age", "qx", "etat", "levier", "ponderee", "borne_inf_credibilite",
                          "borne_sup_credibilite")) && is.logical(t$ponderee) &&
    is.integer(t$age) && all(t$qx > 0 & t$qx < 1) && all(t$etat == "observee") &&
    all(t$borne_inf_credibilite < t$qx & t$qx < t$borne_sup_credibilite)
})
verifier("G segments : colonnes et types (iterations integer ; dimension_non_penalisee integer après ddl_effectifs, valeur z par segment, ADR 0017, point 5.7, #242) ; etat produite sous declare", {
  s <- L1$resultat$segments
  identical(names(s), c("sexe", "cellules", "cellules_ponderees", "cellules_interpolees", "evenements",
                        "parametre_lissage", "ddl_effectifs", "dimension_non_penalisee", "regularite", "laml",
                        "deviance_penalisee", "iterations", "residu_conservation_0", "residu_conservation_1", "etat")) &&
    identical(s$dimension_non_penalisee, rep(as.integer(L1$parametres$ordre_difference), 2L)) &&
    all(vapply(s[c("cellules", "cellules_ponderees", "cellules_interpolees", "evenements", "iterations")], is.integer, NA)) &&
    all(vapply(s[c("parametre_lissage", "ddl_effectifs", "regularite", "laml", "deviance_penalisee",
                   "residu_conservation_0", "residu_conservation_1")], is.double, NA)) &&
    identical(s$parametre_lissage, c(100, 100)) && identical(s$etat, c("produite", "produite"))
})
verifier("G diagnostics : exposition_centrale_hors_plage (au lieu de exposition_initiale_hors_plage), identité plage + hors plage = total", {
  d <- L1$diagnostics
  identical(names(d), c("cellules", "cellules_interpolees", "evenements_plage", "cellules_hors_plage",
                        "evenements_hors_plage", "exposition_centrale_hors_plage", "evenements_total")) &&
    identical(d$evenements_plage + d$evenements_hors_plage, d$evenements_total)
})
verifier("G table_lissee recalculée par lisser_poisson() sur D et E^c de l'étape : qx = -expm1(-exp(theta^)), levier, bornes, ddl, LAML, itérations : identité exacte, segment H", {
  ex <- X1$etapes$exposition$resultat$exposition
  k <- ex$sexe == "H"
  r <- lp(ex$evenements[k], ex$exposition_centrale[k], 100, 2, ex$age[k], ldp(sum(k), 2))
  t <- L1$resultat$table_lissee; s <- L1$resultat$segments
  za <- stats::qnorm((1 - 0.95) / 2, lower.tail = FALSE)
  identical(t$qx[t$sexe == "H"], -expm1(-exp(r$theta))) && identical(t$levier[t$sexe == "H"], r$levier) &&
    identical(t$borne_inf_credibilite[t$sexe == "H"], -expm1(-exp(r$theta - za * sqrt(r$variance)))) &&
    identical(s$ddl_effectifs[s$sexe == "H"], r$ddl_effectifs) && identical(s$laml[s$sexe == "H"], r$laml) &&
    identical(s$iterations[s$sexe == "H"], r$iterations)
})
verifier("G contrat de la table construite (ADR 0017, points 1.5, 5.5 et 5.7) : table_construite() accepte table_lissee de wh_poisson, somme des leviers identical() à ddl_effectifs, ddl_effectifs rendu avec dimension_non_penalisee", {
  r <- tablexp:::table_construite(X1$etapes, "sexe", "lissage")
  identical(r$table, L1$resultat$table_lissee) && identical(r$ddl_effectifs, L1$resultat$segments[c("sexe", "ddl_effectifs", "dimension_non_penalisee")])
})
verifier("G cellule intérieure sans ligne (H, âge 50) : état interpolee, levier 0, bornes produites ; cellules_interpolees", {
  d <- jeu(); d <- d[!(d$sexe == "H" & d$age == 50), ]
  x <- construire_table(d, ROLES, plan_l())
  t <- x$etapes$lissage$resultat$table_lissee; s <- x$etapes$lissage$resultat$segments
  i <- which(t$sexe == "H" & t$age == 50L)
  identical(t$etat[i], "interpolee") && identical(t$levier[i], 0) && t$qx[i] > 0 && t$qx[i] < 1 &&
    t$borne_inf_credibilite[i] < t$qx[i] && identical(s$cellules_interpolees, c(0L, 1L)) &&
    identical(x$etapes$lissage$diagnostics$cellules_interpolees, 1L)
})
verifier("G colonne ponderee (ADR 0017, point 5.8 (i), (ii) et (ix), #386) : cellule pondérée si et seulement si E^c > 0 ; égale à etat != interpolee, fausse sur (H, 50) seule ; somme par segment égale à segments$cellules_ponderees ; contrat de table_construite() tenu (table rendue avec la colonne)", {
  d <- jeu(); d <- d[!(d$sexe == "H" & d$age == 50), ]
  x <- construire_table(d, ROLES, plan_l())
  t <- x$etapes$lissage$resultat$table_lissee; s <- x$etapes$lissage$resultat$segments
  ex <- x$etapes$exposition$resultat$exposition
  ec <- ex$exposition_centrale[match(paste(t$sexe, t$age), paste(ex$sexe, ex$age))]
  ec[is.na(ec)] <- 0
  tous(list(type = is.logical(t$ponderee) && !anyNA(t$ponderee),
            etat = identical(t$ponderee, t$etat != "interpolee"),
            ec = identical(t$ponderee, ec > 0),
            unique = identical(which(!t$ponderee), which(t$sexe == "H" & t$age == 50L)),
            somme = identical(vapply(s$sexe, function(v) sum(t$ponderee[t$sexe == v]), 0L, USE.NAMES = FALSE),
                              s$cellules_ponderees),
            contrat = identical(tablexp:::table_construite(x$etapes, "sexe", "lissage")$table, t)))
})
verifier("G conservation sur l'objet : somme E^c (-ln(1 - qx)) = somme D par segment à 1e-10 près en relatif", {
  ex <- X1$etapes$exposition$resultat$exposition; t <- L1$resultat$table_lissee
  e <- vapply(c("H", "F"), function(s) abs(sum(ex$exposition_centrale[ex$sexe == s] * -log1p(-t$qx[t$sexe == s])) -
                                           sum(ex$evenements[ex$sexe == s])) / sum(ex$evenements[ex$sexe == s]), 0)
  all(e <= 1e-10)
})
verifier("G lambda_a_la_borne : jeu quasi gompertzien, z = 2, intervalle [1e-2, 1e4] : état des deux segments, un avertissement lambda_a_la_borne (module lissage) par segment, message exact (segment H)", {
  s <- XL$etapes$lissage$resultat$segments
  a <- XL$avertissements[XL$avertissements$code == "lambda_a_la_borne", , drop = FALSE]
  lh <- s$parametre_lissage[s$sexe == "H"]
  identical(s$etat, c("lambda_a_la_borne", "lambda_a_la_borne")) && identical(a$etape, c("lissage", "lissage")) &&
    identical(a$nombre, c(1L, 1L)) &&
    identical(a$message[2L], sprintf(paste("Lissage, sexe = « H » : le meilleur point de la grille de la LAML est la",
                                           "borne supérieure de l'intervalle déclaré (lambda = %.17g) ; lambda retenu :",
                                           "%.17g. Un maximum intérieur peut ne pas exister (la LAML peut croître",
                                           "jusqu'à la limite polynomiale, polynôme de degré z - 1 en ln mu, quand",
                                           "lambda tend vers l'infini) ; élargir l'intervalle ou déclarer lambda."),
                                     1e4, lh))
})
verifier("G laml : lambda^ = point de grille G[k*] ou point de Brent, celui de plus grande LAML ; LAML au lambda^ >= LAML en chaque point de la grille, extrémités aux bornes déclarées ; sur [1e-2, 1e12], meilleur point à la borne supérieure : lambda^ = 1e12 exactement pour F et H (règle Q1 d'actuary) (identité exacte sur la règle)", {
  ex <- X1$etapes$exposition$resultat$exposition; k <- ex$sexe == "F"
  x <- construire_table(jeu(), ROLES, plan_l(lissage = avec(LAML, intervalle_lissage = c(1e-2, 1e12))))
  s <- x$etapes$lissage$resultat$segments
  G <- seq(log(1e-2), log(1e12), length.out = 31L)
  lambdas <- exp(G); lambdas[c(1L, 31L)] <- c(1e-2, 1e12)
  lg <- vapply(lambdas, function(l) lp(ex$evenements[k], ex$exposition_centrale[k], l, 2, ex$age[k], ldp(sum(k), 2))$laml, 0)
  s$laml[s$sexe == "F"] >= max(lg) && identical(s$parametre_lissage, c(1e12, 1e12))
})
verifier("G avertissements : aucun sous declare sur ce jeu (aucune ligne d'étape lissage)", !any(X1$avertissements$etape == "lissage"))
verifier("G qx_arrondi_un : H, âge 60, E^c = 0,2 et D = 10 (mu^ voisin de 50 >= 54 ln 2), lambda = 1e-6 : qx = 1 par arrondi, état qx_arrondi_un, avertissement qx_arrondi_un (module lissage) qui cite la ligne ; table construite admise (qx dans [0, 1])", {
  eh <- EH; eh[21L] <- 0.2; dh <- DH; dh[21L] <- 10
  x <- construire_table(jeu(eh = eh, dh = dh, ef = EH * 1.1), ROLES, plan_l(lissage = avec(parametre_lissage = 1e-6)))
  t <- x$etapes$lissage$resultat$table_lissee
  a <- x$avertissements[x$avertissements$code == "qx_arrondi_un", , drop = FALSE]
  i <- which(t$sexe == "H" & t$age == 60L)
  identical(t$qx[i], 1) && identical(t$etat[i], "qx_arrondi_un") && identical(sum(t$etat == "qx_arrondi_un"), 1L) &&
    identical(a$etape, "lissage") && identical(a$nombre, 1L) &&
    startsWith(a$message, paste("Lissage : 1 ligne(s) de la table lissée où q ou une borne de crédibilité vaut 1 par",
                                "arrondi : sexe = « H », âge 60, valeur(s) égale(s) à 1 : « qx »")) &&
    is.list(tablexp:::table_construite(x$etapes, "sexe", "lissage"))
})

# --- W. Avertissement lissage_bord_sans_deces (#408) ------------------------------
# Spécification d'actuary-approfondi, commentaire 7309097630 de #408 (décisions
# du mainteneur du 01/12/2026 : Q1 (a) wh_poisson seul, z >= 2 ; Q2 (a)
# message sans flottant), témoins T1 à T10. Suite de bord : de la première
# (dernière) cellule de la plage à celle qui précède (suit) la première
# (dernière) cellule avec D > 0, signalée si elle compte une cellule exposée ;
# un avertissement par segment, les deux bords réunis, nombre = cellules des
# suites. Jeu jeu() (âges 40 à 60, décès F de DF, sans suite de bord), décès H
# annulés aux âges indiqués ; lambda = 100 déclaré, z = 2, sauf mention.
DF <- round(DH * 0.6)
dh_408 <- function(ages_nuls) { d <- DH; d[AGES %in% ages_nuls] <- 0; d }
jeu_408 <- function(ages_nuls) jeu(dh = dh_408(ages_nuls), df = DF)
# Message attendu (valeur calculée à la main) : sexe, bords (liste nommée
# inferieur / superieur des âges de chaque suite signalée), plage, z.
MESSAGE_408 <- function(sexe, bords, p1 = 40L, p2 = 60L, z = 2L) {
  libelle <- c(inferieur = "inférieur", superieur = "supérieur")
  sur <- paste(vapply(names(bords), function(b)
    paste0(length(bords[[b]]), " cellule(s) consécutive(s) du bord ", libelle[[b]], " (âge(s) ",
           paste(bords[[b]], collapse = ", "), ")"), ""), collapse = " et ")
  paste0("Lissage, sexe = « ", sexe, " » : aucun décès observé sur ", sur, " de la plage d'âges ", p1, " à ", p2,
         " (z = ", z, "). L'absence de décès y est compatible avec des taux arbitrairement petits : la table lissée y ",
         "suit approximativement le prolongement, ajusté sur les âges voisins, de la partie non pénalisée du lissage ",
         "(polynôme de degré z - 1 en ln mu), et peut y être très inférieure à la mortalité réelle sans qu'aucun refus ",
         "ni la validation ne le signale (lire qx et borne_sup_credibilite de la table lissée à ces âges). Remèdes : ",
         "restreindre la plage d'âges aux âges où des décès sont observés, réduire l'ordre des différences, ou ",
         "raccorder ces âges à une table de référence ou les fermer. Aucune valeur n'est modifiée.")
}
# Avertissements lissage_bord_sans_deces d'une construction (ou le motif du
# refus) ; codes de l'étape lissage dans l'ordre d'émission.
bord_408 <- function(d, lissage = LISSAGE) {
  x <- tryCatch(construire_table(d, ROLES, plan_l(lissage = lissage)), refus_tablexp = function(r) r)
  if (inherits(x, "refus_tablexp")) return(sprintf("refus %s", x$motif))
  a <- x$avertissements
  list(bord = a[a$code == "lissage_bord_sans_deces", , drop = FALSE], codes = a$code[a$etape == "lissage"], x = x)
}
# Une ligne attendue : étape lissage, message exact, nombre ; TRUE ou l'écart.
une_ligne_408 <- function(b, sexe, bords, nombre) {
  if (is.character(b)) return(b)
  a <- b$bord
  if (!identical(nrow(a), 1L)) return(sprintf("%d ligne(s) lissage_bord_sans_deces", nrow(a)))
  tous(list(if (identical(a$etape, "lissage")) TRUE else sprintf("étape %s", a$etape),
            if (identical(a$nombre, nombre)) TRUE else sprintf("nombre %d", a$nombre),
            if (identical(a$message, MESSAGE_408(sexe, bords))) TRUE else sprintf("message « %s »", a$message)))
}
verifier("W T1 lissage_bord_sans_deces (#408), bord inférieur seul : H sans décès aux âges 40 à 42 : une ligne (étape lissage), segment H, âges 40, 41, 42, nombre 3, message exact (valeur calculée à la main)",
         une_ligne_408(bord_408(jeu_408(40:42)), "H", list(inferieur = 40:42), 3L))
verifier("W T2 lissage_bord_sans_deces (#408), bord supérieur seul : H sans décès aux âges 59 et 60 : une ligne, âges 59, 60, nombre 2, message exact (valeur calculée à la main)",
         une_ligne_408(bord_408(jeu_408(59:60)), "H", list(superieur = 59:60), 2L))
verifier("W T3 lissage_bord_sans_deces (#408), deux bords : H sans décès à 40 et de 58 à 60 : une seule ligne, les deux bords joints par « et », nombre 4 = 1 + 3, message exact (valeur calculée à la main)",
         une_ligne_408(bord_408(jeu_408(c(40, 58:60))), "H", list(inferieur = 40L, superieur = 58:60), 4L))
verifier("W T4 lissage_bord_sans_deces (#408), aucun bord : jeu() (décès aux âges 40 et 60 des deux segments) et H sans décès aux seuls âges intérieurs 45 à 50 : aucune ligne", {
  b <- list(bord_408(jeu()), bord_408(jeu_408(45:50)))
  tous(lapply(b, function(x) if (is.character(x)) x else if (!nrow(x$bord)) TRUE else "avertissement émis"))
})
verifier("W T5 lissage_bord_sans_deces (#408), cellule non exposée intérieure à une suite : H sans décès de 40 à 42, sans ligne à 41 (interpolee) : âges 40, 41, 42 cités, nombre 3 (valeur calculée à la main)", {
  d <- jeu_408(40:42); d <- d[!(d$sexe == "H" & d$age == 41), ]
  b <- bord_408(d)
  if (is.character(b)) return(b)
  t <- b$x$etapes$lissage$resultat$table_lissee
  tous(list(une_ligne_408(b, "H", list(inferieur = 40:42), 3L),
            if (identical(t$etat[t$sexe == "H" & t$age == 41L], "interpolee")) TRUE else "âge 41 non interpolé"))
})
verifier("W T6 lissage_bord_sans_deces (#408), cellule de bord non exposée : par construire_table(), H sans décès de 40 à 42, sans ligne à 40 : refus lissage_plage_bornee_sans_exposition ; par appel direct de suites_bord_sans_deces(), suites de cellules toutes non pondérées : aucune suite ; suites pondérées rendues (valeur calculée à la main)", {
  d <- jeu_408(40:42); d <- d[!(d$sexe == "H" & d$age == 40), ]
  sb <- function(...) tablexp:::suites_bord_sans_deces(...)
  vide <- list(inferieur = integer(0), superieur = integer(0))
  tous(list(
    controle(rc(d), "lissage", "lissage_plage_bornee_sans_exposition"),
    if (identical(sb(c(0, 0, 3, 1, 0), c(FALSE, FALSE, TRUE, TRUE, FALSE)), vide)) TRUE else "suite non pondérée rendue",
    if (identical(sb(c(0, 0, 3, 1, 0, 0), c(TRUE, FALSE, TRUE, TRUE, FALSE, TRUE)),
                  list(inferieur = 1:2, superieur = 5:6))) TRUE else "suites pondérées mal rendues",
    if (identical(sb(c(2, 0, 1), c(TRUE, TRUE, TRUE)), vide)) TRUE else "suite rendue sans bord sans décès"))
})
verifier("W T6 bis suites_bord_sans_deces() (#436), garde de précondition par appel direct : sans aucun D > 0, longueurs différentes, pondere non logique ou avec NA, D non numérique, avec NA ou négatif (#467) -> erreur de programmation (stop(), pas un refus), message attendu ; entrées valides inchangées (valeur calculée à la main)", {
  sb <- function(...) tablexp:::suites_bord_sans_deces(...)
  # Messages comparés sur leurs parties ASCII (stop() rend, hors UTF-8, le
  # caractère accentué du moteur en <U+00E9> ; même précaution que G2).
  g <- function(e, milieu) {
    if (is.null(e)) return("aucune erreur")
    if (inherits(e, "refus_tablexp") || !inherits(e, "error")) return("condition de type inattendu")
    m <- conditionMessage(e)
    if (startsWith(m, "suites_bord_sans_deces() : ") && grepl(milieu, m, fixed = TRUE) &&
        endsWith(m, "(erreur de programmation).")) TRUE else m
  }
  err <- function(expr) tryCatch({ expr; NULL }, error = function(e) e)
  tous(list(
    g(err(sb(c(0, 0, 0), c(TRUE, TRUE, TRUE))), "aucun d"),
    g(err(sb(c(0, 0), c(TRUE, TRUE))), "aucun d"),
    g(err(sb(numeric(0), logical(0))), "aucun d"),
    g(err(sb(c(0, 1, 0), c(TRUE, TRUE))), "de longueurs "),
    g(err(sb(c(0, 1), c(TRUE, TRUE, TRUE))), "de longueurs "),
    g(err(sb(c(0, 1, 0), c(TRUE, NA, TRUE))), "pondere non logique ou avec NA"),
    g(err(sb(c(0, 1, 0), c(1, 1, 1))), "pondere non logique ou avec NA"),
    g(err(sb(c(0, NA, 1), c(TRUE, TRUE, TRUE))), "D non num"),
    g(err(sb(c("0", "1", "0"), c(TRUE, TRUE, TRUE))), "D non num"),
    g(err(sb(c(-1, 0, 2, 0), c(TRUE, TRUE, TRUE, TRUE))), "D non num"),
    g(err(sb(c(-1, 0, 2, 0), c(TRUE, TRUE, TRUE, TRUE))), "avec NA ou n"),
    g(err(sb(c(-1, 0, 2, 0), c(TRUE, TRUE, TRUE, TRUE))), "gatif (erreur"),
    g(err(sb(c(0, -3, 0), c(TRUE, TRUE, TRUE))), "D non num"),
    g(err(sb(c(0, -3, 0), c(TRUE, TRUE, TRUE))), "avec NA ou n"),
    g(err(sb(c(0, -3, 0), c(TRUE, TRUE, TRUE))), "gatif (erreur"),
    if (identical(sb(c(0, 1, 0), c(TRUE, TRUE, TRUE)), list(inferieur = 1L, superieur = 3L))) TRUE
    else "entr\u00e9e valide : suites diff\u00e9rentes",
    if (identical(sb(c(0L, 0L, 2L), c(TRUE, FALSE, TRUE)), list(inferieur = 1:2, superieur = integer(0)))) TRUE
    else "entr\u00e9e valide en integer : suites diff\u00e9rentes"))
})
verifier("W T7 lissage_bord_sans_deces (#408), ordre d'émission : deux segments (H sans décès à 40 et 41, F à 60) : F puis H, ordre de segs ; laml sur [1e-2, 1e-1], F sans décès à 40 et 41, H à l'âge 60 E^c = 0,2 et D = 10 : lambda_a_la_borne (F, H), lissage_bord_sans_deces (F), qx_arrondi_un, dans cet ordre", {
  df <- DF; df[21L] <- 0
  b <- bord_408(jeu(dh = dh_408(40:41), df = df))
  eh <- EH; eh[21L] <- 0.2; dh <- DH; dh[21L] <- 10; df <- DF; df[1:2] <- 0
  b2 <- bord_408(jeu(eh = eh, dh = dh, ef = EH * 1.1, df = df), avec(LAML, intervalle_lissage = c(1e-2, 1e-1)))
  if (is.character(b)) return(b)
  if (is.character(b2)) return(b2)
  tous(list(
    if (identical(b$bord$message, c(MESSAGE_408("F", list(superieur = 60L)), MESSAGE_408("H", list(inferieur = 40:41)))) &&
        identical(b$bord$nombre, c(1L, 2L))) TRUE else "deux segments : lignes ou ordre différents",
    if (identical(b2$codes, c("lambda_a_la_borne", "lambda_a_la_borne", "lissage_bord_sans_deces", "qx_arrondi_un")))
      TRUE else sprintf("codes %s", paste(b2$codes, collapse = ", ")),
    if (identical(b2$bord$message, MESSAGE_408("F", list(inferieur = 40:41)))) TRUE else "message F différent"))
})
verifier("W T8 lissage_bord_sans_deces (#408), indépendance de lambda et du critère : H sans décès de 40 à 42, lambda déclaré 1e2 et 1e6, critère laml [1e-2, 1e4] : lignes identical() (message, nombre)", {
  b <- lapply(list(LISSAGE, avec(parametre_lissage = 1e6), LAML), function(l) bord_408(jeu_408(40:42), l))
  k <- vapply(b, is.character, NA)
  if (any(k)) return(paste(unlist(b[k]), collapse = " ; "))
  a <- lapply(b, function(x) { r <- x$bord; rownames(r) <- NULL; r })
  if (identical(a[[1L]], a[[2L]]) && identical(a[[1L]], a[[3L]]) && identical(nrow(a[[1L]]), 1L)) TRUE
  else "lignes différentes selon lambda ou le critère"
})
verifier("W T9 lissage_bord_sans_deces (#408), z = 1 (Q1 (a)) : H sans décès de 40 à 42, z = 1 : table produite, aucune ligne", {
  b <- bord_408(jeu_408(40:42), avec(ordre_difference = 1))
  if (is.character(b)) b else if (!nrow(b$bord)) TRUE else "avertissement émis à z = 1"
})
# T10 : seuil numérique 1e-60, sans âge de l'argmin. Constat de mesure sur une
# plateforme (R 4.3.3, BLAS et LAPACK 3.12.0) : minimum 7,804e-77 à 31 ans,
# second 1,261e-76 à 79 ans (rapport 1,6) : trop serré pour exiger l'âge de
# l'argmin ou un seuil à 1e-76 d'une autre BLAS (non mesuré ailleurs).
# L'objet du témoin est la table produite, l'absence de ligne
# lissage_bord_sans_deces et l'effondrement intérieur très profond.
verifier("W T10 lissage_bord_sans_deces (#408), limite documentée (cas de P-1, § 1, commentaire 7304047114 ; Q4 (a)) : âges 20 à 90, E^c = round(1000 exp(-0,01 (a - 20)), 3), H 1 décès aux âges 20, 55 et 90, z = 4, lambda = 100 déclaré : table produite, q^ minimal < 1e-60, aucune ligne lissage_bord_sans_deces (constat de mesure, R 4.3.3)", {
  dh <- numeric(length(A_389)); dh[A_389 %in% c(20, 55, 90)] <- 1
  b <- bord_408(jeu(ages = A_389, eh = EH_389, dh = dh, df = rep(10, length(A_389))),
                lissage_389(parametre_lissage = 100))
  if (is.character(b)) return(b)
  t <- b$x$etapes$lissage$resultat$table_lissee; h <- t[t$sexe == "H", , drop = FALSE]
  tous(list(if (!nrow(b$bord)) TRUE else "avertissement émis",
            if (min(h$qx) < 1e-60) TRUE
            else sprintf("q^ minimal %.3g à %d ans", min(h$qx), h$age[which.min(h$qx)])))
})

# --- V. Validation lissee sous wh_poisson (#224 C1 ; Q4 de #239) ------------------

verifier("V relation lissee sous wh_poisson : SMR = O / A = 1 à 1e-10 près par segment (conservation, #224, critère C1 sous (b))", {
  x <- construire_table(jeu(), ROLES, plan_l(validation = VAL))
  ce <- x$etapes$validation$resultat$cellules
  e <- vapply(c("H", "F"), function(s) {
    k <- ce$sexe == s & ce$etat == "retenue"
    abs(sum(ce$evenements[k]) / sum(ce$attendus[k]) - 1)
  }, 0)
  all(e <= 1e-10)
})
verifier("V interpolation exacte sous wh_poisson (Q4 de #239) : z = 2 cellules exposées par segment, toutes à D > 0 : leviers > 0, interpolation_exacte vrai, ddl du khi-deux 0 exactement", {
  d <- jeu(ages = c(40, 60), eh = EH[c(1L, 21L)], dh = c(2, DH[21L]), df = c(1, 3))
  x <- construire_table(d, ROLES, plan_l(validation = VAL))
  t <- x$etapes$lissage$resultat$table_lissee
  st <- x$etapes$validation$resultat$statistiques
  ddl <- st$valeur[st$statistique == "khi2_pearson" & st$grandeur == "ddl"]
  pd <- x$etapes$validation$parametres$ddl_effectifs
  sum(t$levier > 0) == 4L && all(pd$interpolation_exacte) && identical(pd$ddl_effectifs_retenus, c(2, 2)) &&
    identical(ddl, 0)
})

# --- H. Plan : aller-retour et canonisation ; rejeu ; rapport figé ----------------

verifier("H canoniser_plan() idempotente sur un plan wh_poisson + laml ; aller-retour ecrire_plan() / lire_plan() identique (identité exacte)", {
  cn <- function(p) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES,
                                             tablexp:::ordres_canoniques())
  p <- plan_l(lissage = LAML[c(6L, 5L, 4L, 3L, 2L, 1L)])
  c1 <- cn(p)
  identical(names(c1$etapes$lissage), names(LAML)) && identical(cn(c1), c1) &&
    identical(lire_plan(ecrire_plan(c1)), c1) && identical(XL$fiche$plan, c1)
})
verifier("H rejeu de la fiche d'une construction wh_poisson + laml : objet identique hors execution (déterministe, sans graine)", {
  r <- rejouer_fiche(jeu(), XL$fiche)
  identical(sans_execution(r$construction), sans_execution(XL))
})
verifier("H rapport figé : section etape_lissage sous wh_poisson (mentions lissage_poisson, lissage_conservation_poisson, lissage_echelle, table lissée)", {
  h <- rawToChar(ecrire_rapport(XL)); Encoding(h) <- "UTF-8"
  m <- tablexp:::MENTIONS_RAPPORT
  echapper <- tablexp:::echapper_html
  tous(list(all(vapply(c("lissage_poisson", "lissage_conservation_poisson", "lissage_echelle"), function(k)
              grepl(echapper(m[[k]]), h, fixed = TRUE), NA)),
            !grepl(echapper(m[["lissage_quadratique"]]), h, fixed = TRUE),
            grepl("etapes/lissage/resultat/table_lissee", h, fixed = TRUE)))
})

# --- J. Règle d'acceptation des pas (#591 ; B66, étape (4b)) ---------------------
#
# lisser_poisson() divise le pas tant que la déviance pénalisée du candidat
# n'est pas finie ou que sa hausse relative signée sur celle de l'itéré
# (hausse_relative(), R/outils.R) est au moins EPSILON_DEVIANCE_LISSAGE,
# règle du socle du positionnement (M1088). Copie de lisser_poisson() au
# corps du package, dont seuls deviance_penalisee() et iteration_pirls()
# sont enveloppés (environnement de la copie, parent l'espace de noms) :
# décompte des demi-pas = appels de deviance_penalisee() - 1 (départ) -
# appels d'iteration_pirls() (aucun échec d'itération sur ces jeux) ; près
# de la convergence (valeur vraie au-dessus de (1 - 1e-6) fois la valeur
# rendue au précédent appel), la valeur rendue est la précédente
# multipliée par (1 + delta) : hausse imposée, de l'ordre de l'arrondi
# (delta = 4 epsilon machine) ou réelle (delta >= 2e-8). `regle_stricte` :
# condition « dev_n > dev » d'avant #591 substituée dans le corps (mutation
# témoin, aucune autre modification ; la substitution doit porter sur une
# occurrence exactement).
copie_lisser_poisson <- function(regle_stricte = FALSE) {
  ns <- asNamespace("tablexp")
  f <- ns$lisser_poisson
  if (regle_stricte) {
    n <- 0L
    aller <- function(x) {
      if (identical(x, quote(hausse_relative(dev_n, dev) >= EPSILON_DEVIANCE_LISSAGE))) { n <<- n + 1L; return(quote(dev_n > dev)) }
      if (is.call(x)) for (i in seq_along(x)) if (!is.null(x[[i]])) x[[i]] <- aller(x[[i]])
      x
    }
    body(f) <- aller(body(f))
    if (n != 1L) stop(sprintf("copie_lisser_poisson() : %d occurrence(s) de la condition des demi-pas", n))
  }
  f
}
lp_hausse <- function(delta, z = 3, lambda = 1e3, regle_stricte = FALSE) {
  ns <- asNamespace("tablexp")
  n <- new.env(); n$dev <- 0L; n$it <- 0L; n$imposees <- 0L; n$derniere <- NA_real_
  env <- new.env(parent = ns)
  env$deviance_penalisee <- function(...) {
    v <- ns$deviance_penalisee(...)
    n$dev <- n$dev + 1L
    if (!is.na(delta) && n$dev > 1L && v > (1 - 1e-6) * n$derniere) {
      v <- n$derniere * (1 + delta)
      n$imposees <- n$imposees + 1L
    }
    n$derniere <- v
    v
  }
  env$iteration_pirls <- function(...) { n$it <- n$it + 1L; ns$iteration_pirls(...) }
  f <- copie_lisser_poisson(regle_stricte)
  environment(f) <- env
  r <- f(D, E, lambda, z, X, ldp(N, z))
  list(statut = r$statut, theta = r$theta, demi_pas = n$dev - 1L - n$it, imposees = n$imposees)
}
verifier("J #591 copie enveloppée sans hausse imposée : theta identical() à lisser_poisson() du package, aucun demi-pas (jeu plein, z = 3, lambda = 1e3) (identité exacte)", {
  r <- lp_hausse(NA)
  identical(r$theta, lp(D, E, 1e3, 3, X, ldp(N, 3))$theta) && r$demi_pas == 0L && r$imposees == 0L
})
verifier("J #591 hausse de l'ordre de l'arrondi (delta = 4 epsilon machine) et hausse sous EPSILON_DEVIANCE_LISSAGE (delta = 5e-9) imposées près de la convergence : aucun demi-pas, statut produite, z = 1 à 4, lambda = 1, 1e3, 1e6, 1e9 (valeur calculée à la main)", {
  res <- list()
  for (d in c(4 * .Machine$double.eps, 5e-9)) for (z in 1:4) for (l in c(1, 1e3, 1e6, 1e9)) {
    r <- lp_hausse(d, z, l)
    res[[length(res) + 1L]] <- if (r$imposees >= 1L && r$demi_pas == 0L && identical(r$statut, "produite")) TRUE
      else sprintf("delta %g, z %d, lambda %g : %s, %d demi-pas, %d hausse(s) imposée(s)", d, z, l, r$statut, r$demi_pas,
                   r$imposees)
  }
  tous(res)
})
verifier("J #591 hausse réelle (delta = 2e-8 et 1e-7, au-dessus d'EPSILON_DEVIANCE_LISSAGE) imposée près de la convergence : candidat rejeté, au moins un demi-pas, z = 1 à 4, lambda = 1, 1e3, 1e6, 1e9 (valeur calculée à la main)", {
  res <- list()
  for (d in c(2e-8, 1e-7)) for (z in 1:4) for (l in c(1, 1e3, 1e6, 1e9)) {
    r <- lp_hausse(d, z, l)
    res[[length(res) + 1L]] <- if (r$demi_pas >= 1L) TRUE else sprintf("delta %g, z %d, lambda %g : aucun demi-pas", d, z, l)
  }
  tous(res)
})
verifier("J #591 témoin de mutation : sous la condition stricte d'avant #591 (dev_n > dev), la même hausse de l'ordre de l'arrondi (delta = 4 epsilon machine) déclenche des demi-pas (jeu plein, z = 3, lambda = 1e3) (valeur calculée à la main)", {
  r <- lp_hausse(4 * .Machine$double.eps, regle_stricte = TRUE)
  if (r$demi_pas >= 1L) TRUE else "aucun demi-pas sous la condition stricte : la hausse imposée n'atteint pas la règle"
})

# Seuil du décrément de Newton (#591 ; constat C1 de l'audit léger de (4a)) :
# seuil_decrement(EPSILON_DEVIANCE_LISSAGE, dev, sum(D)) =
# EPSILON_DEVIANCE_LISSAGE (|dev| + 0,1) + epsilon machine x somme des D, aux
# deux sites (épuisement des demi-pas, arrêt ; #603), au lieu
# de EPSILON_DEVIANCE_LISSAGE |dev| + epsilon machine x somme des D d'avant
# #591. Les deux seuils ne diffèrent que de EPSILON_DEVIANCE_LISSAGE x 0,1 :
# cas construit où le décrément tombe entre eux. Copie de lisser_poisson() au
# corps du package (ou mutant : seuil d'avant #591 substitué aux deux sites),
# deviance_penalisee() et iteration_pirls() enveloppées : déviance pénalisée
# rendue DEV0 = 0,05 au départ ; à chaque itération, le pas complet rendu
# HAUT = 1 (hausse relative 0,86, rejeté), puis, selon `cas`, chaque demi-pas
# HAUT (« epuisement » : demi-pas épuisés à la première itération, règle
# d'épuisement) ou le premier demi-pas DEV0 (« raccourci » : pas raccourci
# accepté, j = 1, arrêt selon la règle d'arrêt, #603) ; pas de Newton de
# iteration_pirls() remis à l'échelle pour que le décrément d'(W + P)d vaille
# le milieu des deux seuils (EPSILON_DEVIANCE_LISSAGE (DEV0 + 0,05) + epsilon
# machine x somme des D). Seuil de #591 : décrément au plus le seuil
# (convergence numérique : produite, 0 itération ; arrêt : produite,
# 1 itération) ; seuil d'avant #591 : décrément au-dessus (non_convergent ;
# poursuite jusqu'au plafond : non_convergent).
copie_seuil <- function(seuil_ancien) {
  f <- asNamespace("tablexp")$lisser_poisson
  if (seuil_ancien) {
    n <- 0L
    aller <- function(x) {
      if (identical(x, quote(seuil_decrement(EPSILON_DEVIANCE_LISSAGE, dev, sum(D))))) {
        n <<- n + 1L
        return(quote(EPSILON_DEVIANCE_LISSAGE * abs(dev) + .Machine$double.eps * sum(D)))
      }
      if (is.call(x)) for (i in seq_along(x)) if (!is.null(x[[i]])) x[[i]] <- aller(x[[i]])
      x
    }
    body(f) <- aller(body(f))
    if (n != 2L) stop(sprintf("copie_seuil() : %d occurrence(s) du seuil du décrément", n))
  }
  f
}
lp_seuil <- function(cas, seuil_ancien = FALSE, z = 3, lambda = 1e3) {
  ns <- asNamespace("tablexp")
  DEV0 <- 0.05; HAUT <- 1
  cible <- tablexp:::EPSILON_DEVIANCE_LISSAGE * (DEV0 + 0.05) + .Machine$double.eps * sum(D)
  n <- new.env(); n$appel <- 0L; n$decrements <- numeric(0)
  env <- new.env(parent = ns)
  env$deviance_penalisee <- function(...) {
    n$appel <- n$appel + 1L
    if (n$appel == 1L) DEV0 else if (n$appel == 2L || identical(cas, "epuisement")) HAUT else DEV0
  }
  env$iteration_pirls <- function(theta, D, Ec, pond, A) {
    n$appel <- 0L + (n$appel > 0L)  # 1 : prochain appel de deviance_penalisee() = pas complet
    it <- ns$iteration_pirls(theta, D, Ec, pond, A)
    pas <- it$theta - theta
    d0 <- sum((it$racine_m * pas)^2) + lambda * ns$somme_differences_carrees(pas, z)
    it$theta <- theta + sqrt(cible / d0) * pas
    pas <- it$theta - theta
    n$decrements <- c(n$decrements, sum((it$racine_m * pas)^2) + lambda * ns$somme_differences_carrees(pas, z))
    it
  }
  f <- copie_seuil(seuil_ancien)
  environment(f) <- env
  r <- f(D, E, lambda, z, X, ldp(N, z))
  list(statut = r$statut, iterations = r$iterations, decrement = n$decrements[1L], dev = DEV0, total = sum(D))
}
verifier("J #591 seuil du décrément : le corps de lisser_poisson() porte exactement deux appels seuil_decrement(EPSILON_DEVIANCE_LISSAGE, dev, sum(D)) et aucune occurrence de EPSILON_DEVIANCE_LISSAGE * abs(dev) (identité exacte)", {
  b <- paste(deparse(body(tablexp:::lisser_poisson), width.cutoff = 500L), collapse = "\n")
  nb <- function(s) lengths(regmatches(b, gregexpr(s, b, fixed = TRUE)))
  tous(list(seuil_decrement = nb("seuil_decrement(EPSILON_DEVIANCE_LISSAGE, dev, sum(D))") == 2L,
            ancien = nb("EPSILON_DEVIANCE_LISSAGE * abs(dev)") == 0L))
})
verifier("J #591 seuil du décrément, cas construit (déviance pénalisée 0,05, décrément au milieu des seuils d'avant et d'après #591) : décrément strictement entre EPSILON_DEVIANCE_LISSAGE |dev| + eps somme D et EPSILON_DEVIANCE_LISSAGE (|dev| + 0,1) + eps somme D ; épuisement des demi-pas : produite, 0 itération (convergence numérique) ; pas raccourci : produite, 1 itération (arrêt) (valeur calculée à la main)", {
  e <- lp_seuil("epuisement"); r <- lp_seuil("raccourci")
  eps <- tablexp:::EPSILON_DEVIANCE_LISSAGE
  tous(list(entre = e$decrement > eps * e$dev + .Machine$double.eps * e$total &&
                    e$decrement <= tablexp:::seuil_decrement(eps, e$dev, e$total),
            epuisement = identical(e$statut, "produite") && identical(e$iterations, 0L),
            raccourci = identical(r$statut, "produite") && identical(r$iterations, 1L)))
})
verifier("J #591 témoin de mutation du seuil du décrément : sous le seuil d'avant #591 (EPSILON_DEVIANCE_LISSAGE |dev| + eps somme D) substitué aux deux sites, le même cas construit ne converge pas (épuisement : non_convergent ; pas raccourci : poursuite jusqu'au plafond, non_convergent) (valeur calculée à la main)", {
  e <- lp_seuil("epuisement", TRUE); r <- lp_seuil("raccourci", TRUE)
  tous(list(epuisement = identical(e$statut, "non_convergent"), raccourci = identical(r$statut, "non_convergent")))
})

# Entrée de référence sous le plan de R16 (seul plan de référence, avec R17 à
# lambda déclaré, qui appelle lisser_poisson() ; mesure de
# tests/mesures/demi_pas_lissage_permutation.R) : nominal et deux
# permutations déterministes des lignes (inverse, pairs puis impairs). Sous
# la règle stricte (f54686a, même hôte, même décompte par trace()) : 43, 13
# et 7 demi-pas, dus à des hausses de la déviance pénalisée de l'ordre de
# l'arrondi ; sous la règle alignée : aucun. Décompte par trace() dans
# l'espace de noms installé (lisser_poisson(), deviance_penalisee(),
# iteration_pirls()) : demi-pas = appels de deviance_penalisee() - appels
# de lisser_poisson() - appels d'iteration_pirls().
REF_591 <- new.env()
for (e_ in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8", keep.source = FALSE))
  eval(e_, REF_591)
rm(e_)
compter_demi_pas <- function(expr) {
  ns <- asNamespace("tablexp")
  n <- new.env(); n$lp <- 0L; n$dev <- 0L; n$it <- 0L
  fonctions <- c(lp = "lisser_poisson", dev = "deviance_penalisee", it = "iteration_pirls")
  for (k in names(fonctions))
    suppressMessages(trace(fonctions[[k]], bquote(assign(.(k), get(.(k), envir = .(n)) + 1L, envir = .(n))), where = ns,
                           print = FALSE))
  on.exit(for (f in fonctions) suppressMessages(untrace(f, where = ns)))
  x <- expr
  list(x = x, appels = n$lp, demi_pas = n$dev - n$lp - n$it)
}
verifier("J #591 entrée de référence sous le plan de R16, nominal et deux permutations des lignes (inverse ; pairs puis impairs) : aucun demi-pas ; les permutations déplacent lambda^ (sommes dans un autre ordre), le nombre d'appels de lisser_poisson() est au moins 2 x 31 (constat de mesure, R 4.3.3)", {
  p <- REF_591$plans_reference()[["R16"]]
  j <- REF_591$jeu_reference()
  n <- nrow(j$donnees)
  ordres <- list(nominal = seq_len(n), inverse = rev(seq_len(n)), alterne = c(seq(2L, n, 2L), seq(1L, n, 2L)))
  r <- lapply(ordres, function(o) {
    d <- j$donnees[o, , drop = FALSE]
    rownames(d) <- NULL
    compter_demi_pas(construire_table(d, j$roles, p$plan))
  })
  lambda <- lapply(r, function(x) x$x$etapes$lissage$resultat$segments$parametre_lissage)
  dp <- vapply(r, `[[`, 0L, "demi_pas")
  tous(list(demi_pas = if (all(dp == 0L)) TRUE else paste(names(dp), dp, collapse = ", "),
            appels = all(vapply(r, `[[`, 0L, "appels") >= 62L),
            permutation = !identical(lambda$inverse, lambda$nominal) && !identical(lambda$alterne, lambda$nominal)))
})
verifier("J #591 texte restitué etapes$lissage$parametres$hypothese (wh_poisson) : règle d'acceptation des pas par la hausse relative signée, écart au code de WH 2.0.0 nommé, seuil du décrément EPSILON_DEVIANCE_LISSAGE (|dev_P| + 0,1) + epsilon machine x somme des D (deux fois) ; l'ancienne règle « tant que la déviance pénalisée croît » n'est plus parmi les règles reprises de WH 2.0.0 (littéral de la spécification)", {
  h <- XL$etapes$lissage$parametres$hypothese
  nb <- function(s) lengths(regmatches(h, gregexpr(s, h, fixed = TRUE)))
  tous(list(
    hausse = nb(paste("R\u00e8gles de l'outil, non tir\u00e9es de la source : divisions du pas par deux tant que la",
                      "d\u00e9viance p\u00e9nalis\u00e9e n'est pas finie ou que sa hausse relative sign\u00e9e",
                      "(dev_P nouvelle - dev_P ancienne) / (|dev_P nouvelle| + 0,1) est au moins EPSILON_DEVIANCE_LISSAGE")) == 1L,
    ecart_wh = nb(paste("\u00e9cart au code de WH 2.0.0, qui divise le pas d\u00e8s que la d\u00e9viance p\u00e9nalis\u00e9e",
                        "cro\u00eet : une hausse de l'ordre de l'arrondi ne divise plus le pas")) == 1L,
    seuil = nb("EPSILON_DEVIANCE_LISSAGE (|dev_P| + 0,1) + epsilon machine x somme des D") == 2L,
    ancien_seuil = nb("EPSILON_DEVIANCE_LISSAGE |dev_P|") == 0L,
    ancienne_regle = nb("tant que la d\u00e9viance p\u00e9nalis\u00e9e cro\u00eet ou n'est pas finie") == 0L,
    reprises_wh = nb(paste("reprises du code de WH 2.0.0 : valeur epsilon = EPSILON_DEPART_LISSAGE et theta_0 = 0 aux",
                           "cellules sans exposition ; r\u00e9ponse de travail z = theta aux cellules sans exposition.")) == 1L))
})

# --- I. Contre-vérification C1 et C2 (WH::WH() de WH 2.0.0, hors CI) ----------------
#
# Valeurs écrites par tests/contre_verification/wh_lissage_poisson.R (hors
# CI, ADR 0002, troisième annotation du 16/10/2026) dans
# tests/contre_verification/valeurs_wh_lissage_poisson.csv, sur le jeu fixé
# jeu_wh_lissage_poisson.csv (trois jeux : sans segmentation ; par sexe ; par
# sexe avec une cellule intérieure sans exposition, absente des données du
# moteur). C1 (lambda déclaré, WH à tol_dev = 1e-12) : écart relatif <= 1e-8
# sur theta^ contre y_hat, <= 1e-6 sur ddl_effectifs contre la somme de edf,
# <= 1e-8 sur LAML - l_sat contre -REML. C2 (lambda choisi, intervalle
# [1e-6, 1e12]) : |ln lambda^ - ln lambda_WH| <= 1e-3, LAML(lambda^) >=
# LAML(lambda_WH) - 1e-6 (corps de #225, C1 et C2 ; contre-vérification).

DOSSIER_CV <- file.path(RACINE, "tests", "contre_verification")
FICHIER_WH <- file.path(DOSSIER_CV, "valeurs_wh_lissage_poisson.csv")
verifier("I C1 et C2 fichier de valeurs : présent, en-tête « # WH : 2.0.0 » et version de R consignées", {
  if (!file.exists(FICHIER_WH)) return("fichier de valeurs absent (à produire par wh_lissage_poisson.R)")
  e <- readLines(FICHIER_WH, warn = FALSE, encoding = "UTF-8")
  e <- e[startsWith(e, "#")]
  "# WH : 2.0.0" %in% e && any(startsWith(e, "# R : R version "))
})
CV <- local({
  if (!file.exists(FICHIER_WH)) return(NULL)
  jeu_cv <- utils::read.csv(file.path(DOSSIER_CV, "jeu_wh_lissage_poisson.csv"), comment.char = "#",
                            stringsAsFactors = FALSE)
  l <- readLines(FICHIER_WH, warn = FALSE, encoding = "UTF-8")
  val <- utils::read.csv(text = l[!startsWith(l, "#")], stringsAsFactors = FALSE, colClasses = "character")
  val$age <- as.integer(val$age)
  for (k in c("y_hat", "ddl", "reml", "lambda_laml", "reml_laml")) val[[k]] <- as.numeric(val[[k]])
  lignes <- list()
  for (j in unique(jeu_cv$jeu)) {
    t <- jeu_cv[jeu_cv$jeu == j, , drop = FALSE]
    seg <- if (all(t$segment == "ensemble")) character(0) else "sexe"
    plage <- as.double(range(t$age)); z <- as.double(unique(t$ordre_difference))
    t2 <- t[t$exposition_centrale > 0, , drop = FALSE]
    d <- data.frame(age = as.double(t2$age), evenements = as.double(t2$evenements),
                    exposition_centrale = t2$exposition_centrale, stringsAsFactors = FALSE)
    roles <- c(age = "age", evenements = "evenements", exposition_centrale = "exposition_centrale")
    if (length(seg)) { d$sexe <- t2$segment; roles <- c(roles, sexe = "sexe") }
    x1 <- construire_table(d, roles, plan_l(segmentation = seg, lissage = list(
      methode = "wh_poisson", plage_ages = plage, ordre_difference = z, critere_lissage = "declare", niveau = 0.95,
      parametre_lissage = as.double(unique(t$parametre_lissage)))))
    x2 <- construire_table(d, roles, plan_l(segmentation = seg, lissage = list(
      methode = "wh_poisson", plage_ages = plage, ordre_difference = z, critere_lissage = "laml", niveau = 0.95,
      intervalle_lissage = c(1e-6, 1e12))))
    tl <- x1$etapes$lissage$resultat$table_lissee
    s1 <- x1$etapes$lissage$resultat$segments; s2 <- x2$etapes$lissage$resultat$segments
    for (s in unique(t$segment)) {
      k <- if (length(seg)) tl$sexe == s else rep(TRUE, nrow(tl))
      ks <- if (length(seg)) which(s1$sexe == s) else 1L
      v <- val[val$jeu == j & val$segment == s, , drop = FALSE]
      ts <- t[t$segment == s, , drop = FALSE]
      if (nrow(v) != sum(k) || !identical(v$age, tl$age[k])) return(sprintf("%s %s : cellules différentes", j, s))
      a <- ts$exposition_centrale > 0 & ts$evenements > 0
      l_sat <- sum(ts$evenements[a] * log(ts$evenements[a] / ts$exposition_centrale[a]) - ts$evenements[a])
      r_wh <- lp(ts$evenements, ts$exposition_centrale, v$lambda_laml[1L], z, ts$age, ldp(nrow(ts), z))
      lignes[[length(lignes) + 1L]] <- c(
        theta = max(abs(log(-log1p(-tl$qx[k])) - v$y_hat) / abs(v$y_hat)),
        ddl = abs(s1$ddl_effectifs[ks] - v$ddl[1L]) / v$ddl[1L],
        laml = abs((s1$laml[ks] - l_sat) + v$reml[1L]) / abs(v$reml[1L]),
        ln_lambda = abs(log(s2$parametre_lissage[ks]) - log(v$lambda_laml[1L])),
        laml_c2 = r_wh$laml - s2$laml[ks])
    }
  }
  do.call(rbind, lignes)
})
verifier("I C1 moteur contre WH::WH(d, ec, lambda, q = z, reg = FALSE) : theta^ contre y_hat <= 1e-8, ddl_effectifs contre somme de edf <= 1e-6, LAML - l_sat contre -REML <= 1e-8 (écarts relatifs), trois jeux", {
  if (is.null(CV)) return("fichier de valeurs absent")
  if (is.character(CV)) return(CV)
  e <- c(max(CV[, "theta"]) / 1e-8, max(CV[, "ddl"]) / 1e-6, max(CV[, "laml"]) / 1e-8)
  if (all(e <= 1)) TRUE else sprintf("écarts rapportés aux tolérances : %s", paste(signif(e, 3), collapse = ", "))
})
verifier("I C2 lambda choisi par la LAML contre WH::WH(d, ec, q = z, reg = FALSE) : |ln lambda^ - ln lambda_WH| <= 1e-3 et LAML(lambda^) >= LAML(lambda_WH) - 1e-6, trois jeux", {
  if (is.null(CV)) return("fichier de valeurs absent")
  if (is.character(CV)) return(CV)
  if (all(CV[, "ln_lambda"] <= 1e-3) && all(CV[, "laml_c2"] <= 1e-6)) TRUE
  else sprintf("|écart ln lambda| max %.3g ; LAML(lambda_WH) - LAML(lambda^) max %.3g", max(CV[, "ln_lambda"]),
               max(CV[, "laml_c2"]))
})
