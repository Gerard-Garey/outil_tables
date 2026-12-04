# -----------------------------------------------------------------------------
#  tests/mesures/outils_niveau_homogeneite.R : niveau asymptotique prevu du
#  test global d'homogeneite entre segments (etape `homogeneite`) quand des
#  contrats d'une meme tete se recouvrent, sous l'unite contrat sans id_tete
#  (issue #402, critere 1 ; specification d'actuary-approfondi, commentaire
#  7406006429 de #402, sections 1 et 4 ; modele de l'avis D4 sur #374,
#  terme J_c du commentaire 7257590375, etendu aux paires d'un meme segment)
#
#  Fichier en ASCII seul (commentaires compris) : il est charge par
#  sys.source() sous les locales C et latin-1. Il ne definit que des
#  fonctions et des constantes, n'installe rien et ne tire aucun alea (aucun
#  set.seed()). Le package doit etre installe et charge par l'appelant
#  (tests/unitaires/test_niveau_homogeneite.R,
#  tests/mesures/constat_segments_tete_homogeneite_e3.R) ; seule
#  matrices_homogeneite() l'appelle (construire_table()).
#
#  Modele (specification, section 1). Strates c = ages entiers de la plage
#  (test global, par_annee = FALSE) ; E_jc exposition centrale du segment j ;
#  S_c = somme_j E_jc ; pi_c = E_c / S_c ; P_c = I - pi_c 1' ; mu_c force de
#  deces vraie de la cellule (constante par age entier dans le simulateur).
#    G_c = diag(E_c) + somme sur les paires (i, i') de contrats d'une meme
#          tete de O_ii'c (e_s(i) e_s(i')' + e_s(i') e_s(i)'), O_ii'c
#          exposition du recouvrement des deux contrats dans c (paire d'un
#          meme segment : 2 O_ii'c sur la diagonale) ;
#    Var(U) = somme_c mu_c P_c G_c P_c' ;
#    E[V]   = somme_c mu_c S_c (diag(pi_c) - pi_c pi_c').
#  Loi limite de T (tetes -> infini, cellules fixees, sous H0) : somme de
#  G - 1 termes lambda_i chi2_1 independants, lambda valeurs propres de
#  E[V]_g^-1 Var(U)_g, g = segments sans le segment de reference (plus grand
#  attendu somme_c mu_c E_jc, le plus petit indice a egalite) : RESULTAT
#  ASYMPTOTIQUE. Niveau prevu P(somme lambda_i chi2_1 > qchisq(1 - alpha ;
#  G - 1)) : APPROXIMATION NUMERIQUE (forme close a un terme, convolution
#  par integrate() a deux termes, Imhof (1961, Biometrika 48(3-4), 419-426)
#  au-dela ; Imhof rendu aussi pour le recoupement). Evalue sur des
#  expositions simulees, le niveau prevu d'un jeu porte en outre l'alea du
#  jeu (erreur de Monte-Carlo de la moyenne sur n jeux : s_n / sqrt(n)).
#
#  Graines (plage [22211200 ; 22271199], declaree dans
#  tests/controles/graines_admises.csv ; specification, section 4) : jeu r
#  du scenario k sous GRAINE_SEGMENTS_E3 + 20000 (k - 1) + r ; graine du
#  plan sous GRAINE_SEGMENTS_E3 + 20000 (k - 1) + 10000 + r ; k = 1 E3a,
#  2 E3b_dom, 3 temoin ; r de 1 a 10000, la graine restant dans la plage
#  (k = 3 : r <= 9999 pour la graine du plan).
# -----------------------------------------------------------------------------

# Seul litteral de la plage dans le depot (specification, section 4).
GRAINE_SEGMENTS_E3 <- 22211200L

# Graine du jeu r (plan = FALSE) ou du plan (plan = TRUE) du scenario k ;
# stop() hors de k dans 1:3, r dans 1:10000, ou hors de la plage.
graine_segments_e3 <- function(k, r, plan = FALSE) {
  if (!(is.numeric(k) && length(k) == 1L && k %in% 1:3) || !(is.numeric(r) && length(r) == 1L && r %in% 1:10000))
    stop("graine_segments_e3() : k entier de 1 a 3 et r entier de 1 a 10000 (plage de graines de #402).", call. = FALSE)
  g <- GRAINE_SEGMENTS_E3 + 20000L * (as.integer(k) - 1L) + if (isTRUE(plan)) 10000L else 0L
  g <- g + as.integer(r)
  if (g > GRAINE_SEGMENTS_E3 + 59999L)
    stop("graine_segments_e3() : graine hors de la plage [22211200 ; 22271199].", call. = FALSE)
  g
}

# Force de deces vraie mu_c aux ages `ages`, lue dans
# attr(jeu, "simulation")$loi_vraie$effective (cause deces) ; stop() si un
# age manque ou si les sexes du jeu n'ont pas la meme force (facteurs
# differents de 1 : le modele suppose une force commune par cellule).
mu_homogeneite <- function(jeu, ages) {
  eff <- attr(jeu, "simulation")$loi_vraie$effective
  if (is.null(eff)) stop("mu_homogeneite() : loi vraie absente du jeu.", call. = FALSE)
  eff <- eff[eff$cause == "deces", , drop = FALSE]
  par_sexe <- lapply(split(eff, eff$sexe), function(e) e$mu[match(ages, e$age)])
  mu <- par_sexe[[1L]]
  if (anyNA(mu) || !all(vapply(par_sexe, identical, NA, mu)))
    stop("mu_homogeneite() : age absent ou force differente selon le sexe.", call. = FALSE)
  mu
}

# Matrices E (cellules x segments) et G (cellules x segments x segments)
# d'un jeu (specification, section 1, forme).
#   jeu : data.frame simule (colonnes des roles et id_tete) ; exposition :
#   table de l'etape `exposition` de construire_table() sur ce jeu (colonne
#   segment, age, exposition_centrale) ; ages : ages entiers des strates ;
#   roles, plan : roles et plan de cette construction (seules les etapes
#   donnees et exposition sont gardees pour les recouvrements).
# O : chaque paire (i, i') de contrats d'une meme tete donne une ligne
# synthetique de recouvrement (entree la plus tardive ; date et cause de
# sortie du contrat qui finit le premier, contrat en cours fini a +infini ;
# recouvrement vide ecarte), de segment "a|b" (segments de la paire, dans
# l'ordre de `segments`), passee par construire_table() sous le meme plan
# (etapes donnees et exposition) : O est l'exposition centrale de ces lignes
# par paire de segments et par age. Rend list(E, G, ages, segments, paires
# (nombre de lignes synthetiques gardees)).
matrices_homogeneite <- function(jeu, exposition, ages, roles, plan) {
  if (anyDuplicated(exposition[c("segment", "age")]))
    stop("matrices_homogeneite() : plusieurs lignes par (segment, age) ; segmentation = \"segment\" seule attendue.",
         call. = FALSE)
  segments <- unique(as.character(exposition$segment))
  S <- length(segments); K <- length(ages)
  E <- matrix(0, K, S, dimnames = list(as.character(ages), segments))
  dans <- exposition$age %in% ages
  E[cbind(match(exposition$age[dans], ages), match(exposition$segment[dans], segments))] <- exposition$exposition_centrale[dans]
  G <- array(0, c(K, S, S), dimnames = list(as.character(ages), segments, segments))
  for (j in seq_len(S)) G[, j, j] <- E[, j]
  col <- function(nom) jeu[[roles[[nom]]]]
  tete <- jeu$id_tete
  multi <- which(tete %in% tete[duplicated(tete)])
  paires <- 0L
  if (length(multi)) {
    ij <- do.call(rbind, lapply(split(multi, tete[multi]), function(v) t(utils::combn(v, 2L))))
    i <- ij[, 1L]; ip <- ij[, 2L]
    ent <- pmax(col("date_entree")[i], col("date_entree")[ip])
    fin_i <- col("date_sortie")[i]; fin_ip <- col("date_sortie")[ip]
    inf_i <- ifelse(is.na(fin_i), Inf, as.numeric(fin_i)); inf_ip <- ifelse(is.na(fin_ip), Inf, as.numeric(fin_ip))
    premier <- ifelse(inf_i <= inf_ip, i, ip)
    sortie <- col("date_sortie")[premier]
    garde <- is.na(sortie) | ent < sortie
    if (any(garde)) {
      i <- i[garde]; ip <- ip[garde]; premier <- premier[garde]
      sa <- match(col("segment")[i], segments); sb <- match(col("segment")[ip], segments)
      lo <- pmin(sa, sb); hi <- pmax(sa, sb)
      syn <- data.frame(id_contrat = seq_along(i), sexe = col("sexe")[i], date_naissance = col("date_naissance")[i],
                        date_entree = ent[garde], date_sortie = sortie[garde], cause_sortie = col("cause_sortie")[premier],
                        segment = paste(segments[lo], segments[hi], sep = "|"), stringsAsFactors = FALSE)
      r_syn <- c(id_contrat = "id_contrat", sexe = "sexe", date_naissance = "date_naissance", date_entree = "date_entree",
                 date_sortie = "date_sortie", cause_sortie = "cause_sortie", segment = "segment")
      p <- plan
      p$etapes <- plan$etapes[c("donnees", "exposition")]
      p$graine <- NULL
      ex <- tablexp::construire_table(syn, r_syn, p)$etapes$exposition$resultat$exposition
      ex <- ex[ex$age %in% ages, , drop = FALSE]
      ab <- do.call(rbind, strsplit(as.character(ex$segment), "|", fixed = TRUE))
      a <- match(ab[, 1L], segments); b <- match(ab[, 2L], segments); c <- match(ex$age, ages)
      for (l in seq_len(nrow(ex))) {
        G[c[l], a[l], b[l]] <- G[c[l], a[l], b[l]] + ex$exposition_centrale[l]
        G[c[l], b[l], a[l]] <- G[c[l], b[l], a[l]] + ex$exposition_centrale[l]
      }
      paires <- length(i)
    }
  }
  list(E = E, G = G, ages = ages, segments = segments, paires = paires)
}

# P(somme lambda_i chi2_1 > q), formule d'Imhof (1961), lambda > 0 (k
# termes) : 1/2 + (1/pi) integrale sur ]0, +infini[ de sin(theta(u)) / (u
# rho(u)), theta(u) = somme atan(lambda_i u) / 2 - q u / 2, rho(u) = prod
# (1 + lambda_i^2 u^2)^(1/4). L'integrale est coupee en U et sommee par
# morceaux de longueur 40 pi / q, dix periodes 4 pi / q (integrate() sur
# ]0, +infini[ d'un bloc echoue : erreur d'arrondi). Reste au-dela de U :
# equivalent asymptotique (integration par parties, terme principal),
# non borne stricte : reste ~ (2 / q) g(U) / pi en ordre de grandeur, g(u)
# = 1 / (u rho(u)) ~ 1 / (u^(1 + k/2) prod lambda_i^(1/2)) ; U choisi pour
# que cet equivalent vaille la cible (1e-10 pour k >= 2, 1e-8 pour k = 1,
# ou la decroissance en u^(-3/2) est lente). Ecart mesure le 04/12/2026 :
# ecart a la convolution <= 1e-10 en valeur absolue sur quatre couples
# (k = 2), a la forme close 1e-8 (k = 1). Approximation numerique.
queue_imhof <- function(lambda, q) {
  k <- length(lambda)
  f <- function(u) {
    L <- outer(u, lambda)
    sin(rowSums(atan(L)) / 2 - q * u / 2) / (u * exp(rowSums(log1p(L^2)) / 4))
  }
  cible <- if (k == 1L) 1e-8 else 1e-10
  U <- (2 / (pi * q * cible * prod(sqrt(lambda))))^(1 / (1 + k / 2))
  bornes <- unique(c(seq(0, U, by = 20 * 2 * pi / q), U))
  if (length(bornes) > 1e5) stop("queue_imhof() : plus de 1e5 morceaux d'integration (lambda trop petit).", call. = FALSE)
  s <- 0
  for (m in seq_len(length(bornes) - 1L))
    s <- s + stats::integrate(f, bornes[m], bornes[m + 1L], rel.tol = 1e-10, abs.tol = 1e-14, subdivisions = 1000L)$value
  0.5 + s / pi
}

# P(lambda_1 X_1 + lambda_2 X_2 > q), X_i chi2_1 independants, lambda > 0 :
# P(X_1 > q / lambda_1) + integrale de 0 a sqrt(q / lambda_1) de 2 phi(t)
# P(X_2 > (q - lambda_1 t^2) / lambda_2) dt (changement x = t^2, integrand
# regulier) ; approximation numerique (integrate()).
queue_convolution <- function(lambda, q) {
  l1 <- lambda[1L]; l2 <- lambda[2L]
  f <- function(t) 2 * stats::dnorm(t) * stats::pchisq(pmax(q - l1 * t^2, 0) / l2, 1, lower.tail = FALSE)
  stats::pchisq(q / l1, 1, lower.tail = FALSE) +
    stats::integrate(f, 0, sqrt(q / l1), rel.tol = 1e-12, abs.tol = 1e-15)$value
}

# Niveau asymptotique prevu (fonction pure ; specification, section 1).
#   E : matrice cellules x segments ; G : tableau cellules x segments x
#   segments ; mu : force par cellule ; alpha ; reference : indice du
#   segment de reference (defaut : plus grand attendu somme_c mu_c E_jc, le
#   plus petit indice a egalite).
# Cellules gardees : S_c > 0 et mu_c > 0 ; segments gardes : attendu > 0.
# Probleme propre symetrique par Cholesky de E[V]_g = R'R : valeurs propres
# de R'^-1 Var(U)_g R^-1 (decroissantes ; |lambda| < 1e-12 max lambda mis a
# 0). Refus (stop()) : moins de deux segments a attendu positif, E[V]_g
# singuliere, aucun lambda positif. Rend list(lambda, ddl (G - 1), q,
# niveau (forme close a un lambda > 0, convolution a deux, Imhof au-dela),
# niveau_imhof (Imhof sur les lambda > 0, recoupement ; NA et avertissement
# si Imhof echoue), methode, reference (nom), attendus, var_u, esp_v).
niveau_asymptotique <- function(E, G, mu, alpha, reference = NULL) {
  K <- nrow(E)
  Sc <- rowSums(E)
  cel <- which(Sc > 0 & mu > 0)
  att <- colSums(mu * E)
  seg <- which(att > 0)
  if (length(seg) < 2L) stop("niveau_asymptotique() : moins de deux segments a attendu positif.", call. = FALSE)
  n <- ncol(E)
  VU <- matrix(0, n, n); EV <- matrix(0, n, n)
  for (c in cel) {
    p <- E[c, ] / Sc[c]
    P <- diag(n) - outer(p, rep(1, n))
    VU <- VU + mu[c] * P %*% G[c, , ] %*% t(P)
    EV <- EV + mu[c] * Sc[c] * (diag(p, n) - outer(p, p))
  }
  if (is.null(reference)) reference <- seg[which.max(att[seg])]
  if (!(reference %in% seg)) stop("niveau_asymptotique() : segment de reference sans attendu.", call. = FALSE)
  g <- setdiff(seg, reference)
  R <- tryCatch(chol(EV[g, g, drop = FALSE]), error = function(e)
    stop("niveau_asymptotique() : E[V]_g singuliere (Cholesky impossible).", call. = FALSE))
  Ri <- backsolve(R, diag(length(g)))
  M <- t(Ri) %*% VU[g, g, drop = FALSE] %*% Ri
  M <- (M + t(M)) / 2
  lambda <- eigen(M, symmetric = TRUE, only.values = TRUE)$values
  lambda[abs(lambda) < 1e-12 * max(abs(lambda))] <- 0
  ddl <- length(g)
  q <- stats::qchisq(1 - alpha, ddl)
  lp <- lambda[lambda > 0]
  if (!length(lp)) stop("niveau_asymptotique() : aucune valeur propre lambda positive.", call. = FALSE)
  methode <- c("forme_close", "convolution", "imhof")[min(length(lp), 3L)]
  niveau <- switch(methode,
                   forme_close = stats::pchisq(q / lp, 1, lower.tail = FALSE),
                   convolution = queue_convolution(lp, q),
                   imhof = queue_imhof(lp, q))
  # recoupement seulement : un echec d'Imhof rend NA et un avertissement,
  # sans toucher le niveau de la methode retenue
  imhof <- tryCatch(queue_imhof(lp, q), error = function(e) {
    warning("niveau_asymptotique() : recoupement d'Imhof en echec (", conditionMessage(e), ") ; niveau_imhof = NA.",
            call. = FALSE)
    NA_real_
  })
  list(lambda = lambda, ddl = ddl, q = q, niveau = niveau, niveau_imhof = imhof, methode = methode,
       reference = colnames(E)[reference], attendus = att, var_u = VU, esp_v = EV)
}

# Part de s3 (scenarios a trois segments ; specification, section 3, mode
# prevision) : part totale somme_c E_3c / somme_c S_c et part ponderee
# somme_c w_c pi_3c / somme_c w_c, w_c = mu_c S_c pi_3c (1 - pi_3c).
part_s3 <- function(E, mu, segment = "s3") {
  if (!(segment %in% colnames(E))) return(c(totale = NA_real_, ponderee = NA_real_))
  Sc <- rowSums(E); e3 <- E[, segment]
  p3 <- ifelse(Sc > 0, e3 / Sc, 0)
  w <- mu * Sc * p3 * (1 - p3)
  c(totale = sum(e3) / sum(Sc), ponderee = sum(w * p3) / sum(w))
}
