# -----------------------------------------------------------------------------
#  tests/mesures/outils_jugement_fermeture.R : aides du jugement d'une
#  fermeture par Delta H_x contre la loi vraie d'un jeu simule (issue #236 ;
#  specification de l'implementation et des tests d'actuary-approfondi,
#  commentaire 7340905597 de #236, sections 1 a 4 ; ADR 0020 ; E2.27 (4))
#
#  Fichier en ASCII seul (commentaires compris) : il est charge par
#  sys.source() sous les locales C et latin-1. Il ne definit que des
#  fonctions et des constantes, n'installe rien et ne tire aucun alea (aucun
#  set.seed() : l'alea du simulateur passe par sa graine locale). Les
#  fonctions non exportees de tablexp s'appellent par tablexp:::. Le
#  package doit etre installe et charge par l'appelant
#  (tests/unitaires/test_jugement_fermeture.R,
#  tests/mesures/constat_fermeture_delta_h.R).
#
#  Le jugement vit dans tests/ seulement, aucune fonction du package (ADR
#  0020, seconde annotation du 02/12/2026, (c)) : sur donnees reelles, aucune
#  loi vraie n'existe.
#
#  Grandeurs, sur un segment et sur Z = {x_r, ..., omega - 1} (zone fermee
#  hors omega) ; Delta H^f_x = colonne intensite de x$table$valeurs
#  (-log1p(-q^f_x)), Delta H^v_x = -log1p(-q^v_x) de la table vraie
#  (facteur 1) :
#    (I1)  ecart_relatif r_x = Delta H^f_x / Delta H^v_x - 1 ;
#    (I2)  ecart_cumule, a la ligne x : somme_{j = x_r}^{x} (Delta H^f_j -
#          Delta H^v_j) = ln(p^v_{x+1} / p^f_{x+1}) ;
#    (I2') survie_fermee, survie_vraie : p_{x+1} = exp(-somme_{j = x_r}^{x}
#          Delta H_j) ; ecart_survie d = p^f - p^v ;
#    (I3)  survie_vraie_omega : p^v_omega = S^v(omega) / S^v(x_r) ;
#    (I4)  ecart_relatif_esperance : somme p^f / somme p^v - 1 (esperance
#          abregee, les deux tronquees a omega) ;
#    (I5)  ecart_survie_max : max |d|.
#  Statuts (E2.20) : identites exactes sur les valeurs calculees,
#  evaluation par approximation numerique. Bande simultanee et statistique W
#  (Kannisto K2 seulement) : asymptotiques ; outil de test, jamais restitue
#  par l'outil (Q14 maintenue).
#
#  Graines (tests/controles/graines_admises.csv, plage [22151200 ;
#  22211199]) : graine_jugement(k, r) = GRAINE_JUGEMENT_FERMETURE + 10000 k +
#  r ; k = 0 : constat CI de K2 sous J1, n = 3e4 ; k = 1, 2, 3 : constat hors
#  CI, lois J1, J2, J3, n = 1e5 ; k = 4 : temoin negatif CI sous J3, n = 3e4 ;
#  k = 5 : constat hors CI, loi J1, n = 1e4.
# -----------------------------------------------------------------------------

# Seul litteral de la plage dans le depot (specification, section 4).
GRAINE_JUGEMENT_FERMETURE <- 22151200L

# Graine du jeu r de la famille k ; stop() hors de k dans 0:5, r dans 1:9999.
graine_jugement <- function(k, r) {
  if (!(is.numeric(k) && length(k) == 1L && k %in% 0:5) || !(is.numeric(r) && length(r) == 1L && r %in% 1:9999))
    stop("graine_jugement() : k entier de 0 a 5 et r entier de 1 a 9999 (plage de graines de #236).", call. = FALSE)
  GRAINE_JUGEMENT_FERMETURE + 10000L * as.integer(k) + as.integer(r)
}

AGES_JUGEMENT <- 0:130

# Lois vraies : J1 Kannisto (ln b = -10, c = 0,1 ; bien specifiee pour K2) ;
# J2 Kannisto plus une constante de Makeham (legerement mal specifiee) ; J3
# Gompertz-Makeham, loi de jeu_reference() (sans deceleration). Le
# simulateur multiplie q, non mu : avec un facteur different de 1, la loi
# d'un segment n'est plus de Kannisto ; les jeux n'ont donc qu'un sexe et
# des facteurs 1 (specification, constat C2).
LOIS_JUGEMENT <- list(
  J1 = list(table = tablexp:::table_logistique(0, exp(-10), 0.1, AGES_JUGEMENT), theta_kannisto = c(ln_b = -10, c = 0.1)),
  J2 = list(table = tablexp:::table_logistique(2e-4, 2.5e-5, log(1.1), AGES_JUGEMENT), theta_kannisto = NULL),
  J3 = list(table = tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, AGES_JUGEMENT), theta_kannisto = NULL))

PERIODE_JUGEMENT <- list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31"))
FORME_JUGEMENT <- list(nom = "agregats", transition = list(depart = "vivant", arrivee = "deces"),
                       convention = "dernier_anniversaire", par_annee = FALSE)
ROLES_JUGEMENT <- c(sexe = "sexe", age = "age", evenements = "evenements", exposition_initiale = "exposition_initiale",
                    exposition_centrale = "exposition_centrale")

# Jeu agrege d'un seul sexe (H), facteurs 1, sans rachat.
simuler_jeu_jugement <- function(table, n, graine) {
  tablexp::simuler_portefeuille(
    list(deces = list(table = table, facteurs = c(H = 1, F = 1)),
         rachat = list(table = tablexp:::table_constante(0, AGES_JUGEMENT, "sans rachat"), facteurs = c(H = 1, F = 1))),
    list(mode = "uniforme", n = n, proportion_hommes = 1, age_min = 60, age_max = 95, origine = as.Date("2005-01-01")),
    PERIODE_JUGEMENT, graine, forme = FORME_JUGEMENT)
}

# Parametres de la procedure de type Coale-Kisker sous la loi `loi` (#433 ;
# specification d'actuary-approfondi, commentaire 7348410036 de #433,
# section 7) : x_p = x_r = 96, fenetre (-4, +3) soit [92, 99] dans [70, 100],
# x_T = 110, m_{x_T} = Delta H^v_110 de la loi vraie.
parametres_ck_jugement <- function(loi)
  list(x_p = 96L, d_l = -4L, d_u = 3L, x_T = 110L, m_T = dh_vraie(loi$table, 110))

# Plan : lissage wh_poisson sur [70, 100], fermeture `methode` sur
# P = [80, 95], x_r = 96, omega = 130 ; sensibilite minimale (#432, requise
# des que l'etape est au plan, M663) : un age (96), un taux (0), aucune
# variante declaree (la variante non tronquee est automatique sous Kannisto),
# sans effet sur la table finale. Sous coale_kisker (#433), sans plage
# d'ajustement : parametres_ck_jugement(loi) (loi exigee).
plan_jugement <- function(methode, loi = NULL) {
  f <- list(methode = methode, niveau = 0.95, cle_sexe = "H", cle_segment = character(0),
            age_raccordement = 96, age_fin_table = 130, provenance_age_fin_table = "valeur de place, jeu simule")
  if (identical(methode, "coale_kisker")) {
    if (is.null(loi)) stop("plan_jugement() : loi exigee sous coale_kisker.", call. = FALSE)
    ck <- parametres_ck_jugement(loi)
    f <- c(f, list(age_terminal = as.double(ck$x_T), force_terminale = ck$m_T,
                   provenance_force_terminale = "Delta H vrai a 110 ans de la loi du jeu simule",
                   decalage_debut_fenetre_pente = as.double(ck$d_l), decalage_fin_fenetre_pente = as.double(ck$d_u)))
  } else f <- c(f, list(age_min_ajustement = 80, age_max_ajustement = 95))
  f <- c(f, list(ages_sensibilite = 96, taux_techniques = 0, convention_paiement = "a_echoir",
                 variantes_age_fin_table = numeric(0), variante_methode = "aucune"))
  list(transition = list(depart = "vivant", arrivee = "deces"), periode = PERIODE_JUGEMENT, delai_declaration = 0,
       segmentation = "sexe",
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
       etapes = list(donnees = list(exclusions = character(0)),
                     exposition = list(convention = "dernier_anniversaire", par_annee = FALSE),
                     brut = list(estimateurs = "poisson", niveau = 0.95),
                     lissage = list(methode = "wh_poisson", plage_ages = c(70, 100), ordre_difference = 2,
                                    critere_lissage = "laml", niveau = 0.95, intervalle_lissage = c(1, 1e12)),
                     fermeture = f))
}

# Delta H^v = -log1p(-q^v) aux ages donnes ; stop() si un age manque ou si
# q hors de [0, 1[.
dh_vraie <- function(table, ages) {
  i <- match(ages, table$age)
  if (anyNA(i)) stop("dh_vraie() : age absent de la table vraie.", call. = FALSE)
  q <- table$qx[i]
  if (anyNA(q) || any(!(q >= 0 & q < 1))) stop("dh_vraie() : q vrai hors de [0, 1[.", call. = FALSE)
  -log1p(-q)
}

# Jugement d'une table fermee contre la loi vraie (grandeurs I1 a I5).
#   age, intensite, etat : colonnes de x$table$valeurs d'un segment ; x_r,
#   omega : zone fermee ; dh_vraie : Delta H^v sur Z, parallele a Z.
juger_delta_h <- function(age, intensite, etat, x_r, omega, dh_vraie) {
  Z <- seq(x_r, omega - 1)
  i <- match(Z, age)
  io <- match(omega, age)
  if (anyNA(i) || is.na(io)) stop("juger_delta_h() : un age de x_r a omega manque.", call. = FALSE)
  if (!identical(etat[io], "fin_de_table") || !identical(intensite[io], Inf))
    stop("juger_delta_h() : l'age omega n'est pas a l'etat fin_de_table d'intensite Inf.", call. = FALSE)
  if (!all(etat[i] %in% c("remplacee", "extrapolee")))
    stop("juger_delta_h() : un etat sur Z n'est ni remplacee ni extrapolee.", call. = FALSE)
  if (length(dh_vraie) != length(Z) || !all(is.finite(dh_vraie) & dh_vraie > 0))
    stop("juger_delta_h() : dh_vraie doit etre fini, strictement positif, de longueur |Z|.", call. = FALSE)
  dhf <- intensite[i]
  pf <- exp(-cumsum(dhf))
  pv <- exp(-cumsum(dh_vraie))
  ages <- data.frame(age = Z, etat = etat[i], dh_fermee = dhf, dh_vraie = dh_vraie, ecart_relatif = dhf / dh_vraie - 1,
                     ecart_cumule = cumsum(dhf - dh_vraie), survie_fermee = pf, survie_vraie = pv, ecart_survie = pf - pv,
                     stringsAsFactors = FALSE)
  list(ages = ages,
       resume = c(esperance_fermee = sum(pf), esperance_vraie = sum(pv), ecart_relatif_esperance = sum(pf) / sum(pv) - 1,
                  ecart_survie_max = max(abs(pf - pv)), survie_vraie_omega = pv[length(pv)],
                  ecart_cumule_omega = sum(dhf - dh_vraie)))
}

# Biais de forme : la fermeture appliquee a la loi vraie elle-meme, Delta H*
# sur Z.
#   methode : kannisto_k2, kannisto_k1, denuit_goderniaux ou coale_kisker ;
#   table : table vraie ; ages_P : ages de la plage d'ajustement (NULL sous
#   coale_kisker) ; Z ; omega ; E_P (K2 seulement) : exposition centrale sur
#   ages_P, D = E_P Delta H^v (reels), t0 = (x* + x_max + 1) / 2 (comme
#   calculer_fermeture()) ; ck (coale_kisker seulement) : list(x_p, d_l, d_u,
#   x_T, m_T) (parametres_ck_jugement()), Z = x_p .. omega - 1.
# Rend list(dh : Delta H* sur Z, theta : c(ln_b, c) sous Kannisto, c(c) sous
# Denuit-Goderniaux, c(pente, courbure) sous coale_kisker, etat : etat de
# ajuster_kannisto_k2() sous K2, NA sinon).
appliquer_loi_vraie <- function(methode, table, ages_P, Z, omega, E_P = NULL, ck = NULL) {
  if (identical(methode, "kannisto_k2")) {
    if (is.null(E_P) || length(E_P) != length(ages_P)) stop("appliquer_loi_vraie() : E_P sur ages_P exige sous K2.", call. = FALSE)
    D <- E_P * dh_vraie(table, ages_P)
    t0 <- (min(ages_P) + max(ages_P) + 1) / 2
    dep <- tablexp:::depart_kannisto_k2(ages_P, D, E_P, t0)
    r <- tablexp:::ajuster_kannisto_k2(ages_P, D, E_P, t0, dep)
    ln_b <- r$a - r$c * t0
    q <- tablexp:::valeurs_kannisto(ln_b, r$c, Z, methode = "kannisto_k2")
    return(list(dh = -log1p(-q), theta = c(ln_b = ln_b, c = r$c), etat = r$etat))
  }
  if (identical(methode, "kannisto_k1")) {
    a <- tablexp:::ajuster_kannisto_k1(table$age, table$qx, min(ages_P), max(ages_P))
    q <- tablexp:::valeurs_kannisto(a$ln_b, a$c, Z, methode = "kannisto_k1")
    return(list(dh = -log1p(-q), theta = c(ln_b = a$ln_b, c = a$c), etat = NA_character_))
  }
  if (identical(methode, "denuit_goderniaux")) {
    a <- tablexp:::ajuster_denuit_goderniaux(table$age, table$qx, min(ages_P), max(ages_P), omega)
    q <- tablexp:::valeurs_denuit_goderniaux(a$c, Z, omega)
    return(list(dh = -log1p(-q), theta = c(c = a$c), etat = NA_character_))
  }
  if (identical(methode, "coale_kisker")) {
    if (is.null(ck) || !identical(as.integer(Z), seq(as.integer(ck$x_p), as.integer(omega) - 1L)))
      stop("appliquer_loi_vraie() : ck et Z = x_p .. omega - 1 exiges sous coale_kisker.", call. = FALSE)
    a <- tablexp:::parametres_coale_kisker(table$age, table$qx, as.integer(ck$x_p), as.integer(ck$d_l),
                                           as.integer(ck$d_u), as.integer(ck$x_T), ck$m_T)
    q <- tablexp:::valeurs_coale_kisker(a, as.integer(omega))
    return(list(dh = -log1p(-q), theta = c(pente = a$pente, courbure = a$courbure), etat = NA_character_))
  }
  stop("appliquer_loi_vraie() : methode inconnue.", call. = FALSE)
}

# Bande simultanee et statistique W de Kannisto K2 (specification, section 2).
#   segments : ligne du segment de x$etapes$fermeture$resultat$segments
#   (ln_b_estime, c_estime, erreur_type_ln_b, erreur_type_c,
#   covariance_ln_b_c) ; dh_fermee, dh_vraie : sur Z ; niveau ; theta_vrai :
#   c(ln_b, c) de la loi vraie si elle est de Kannisto, NULL sinon.
# z_x = (logit Delta H^f_x - logit Delta H^v_x) / se_x, se_x = sqrt(g' V g) /
# (Delta H^f_x (1 - Delta H^f_x)), g = (da, dc) de
# derivees_force_cellule_kannisto(ln b, c, s = x) (centre 0) ; couverture
# simultanee : pour tout x de Z, 0 < Delta H^v_x < 1 et |z_x| <= k, k =
# sqrt(qchisq(niveau, 2)) (un Delta H^v >= 1 compte comme non couvert) ; W =
# (theta^ - theta_v)' V^-1 (theta^ - theta_v), NA sans theta_vrai.
# Rend list(z (NA aux ages hors domaine), couvert_simultane, W, se, k).
bande_kannisto <- function(segments, dh_fermee, dh_vraie, Z, niveau, theta_vrai = NULL) {
  if (nrow(segments) != 1L || length(dh_fermee) != length(Z) || length(dh_vraie) != length(Z))
    stop("bande_kannisto() : un segment, dh_fermee et dh_vraie paralleles a Z.", call. = FALSE)
  th <- c(segments$ln_b_estime, segments$c_estime)
  V <- matrix(c(segments$erreur_type_ln_b^2, segments$covariance_ln_b_c, segments$covariance_ln_b_c,
                segments$erreur_type_c^2), 2L)
  g <- tablexp:::derivees_force_cellule_kannisto(th[1L], th[2L], as.double(Z))
  se <- sqrt(g$da^2 * V[1L, 1L] + 2 * g$da * g$dc * V[1L, 2L] + g$dc^2 * V[2L, 2L]) / (dh_fermee * (1 - dh_fermee))
  dans <- dh_vraie > 0 & dh_vraie < 1
  z <- rep(NA_real_, length(Z))
  z[dans] <- (stats::qlogis(dh_fermee[dans]) - stats::qlogis(dh_vraie[dans])) / se[dans]
  k <- sqrt(stats::qchisq(niveau, 2))
  W <- if (is.null(theta_vrai)) NA_real_ else {
    d <- th - unname(theta_vrai)
    drop(crossprod(d, solve(V, d)))
  }
  list(z = z, couvert_simultane = all(dans) && all(abs(z) <= k), W = W, se = se, k = k)
}

# Resume d'une matrice ages x R : moyenne, ecart type, erreur de Monte-Carlo
# de la moyenne (ecart type / sqrt(R)), quantiles 0,05, 0,5, 0,95 (type 7).
resumer_replications <- function(M) {
  M <- as.matrix(M)
  R <- ncol(M)
  q <- apply(M, 1L, stats::quantile, probs = c(0.05, 0.5, 0.95), names = FALSE)
  if (is.null(dim(q))) q <- matrix(q, ncol = nrow(M))
  et <- apply(M, 1L, stats::sd)
  data.frame(moyenne = rowMeans(M), ecart_type = et, erreur_mc = et / sqrt(R), q05 = q[1L, ], q50 = q[2L, ],
             q95 = q[3L, ])
}

# Erreur de Monte-Carlo d'une proportion p sur R replications.
proportion_mc <- function(p, R) sqrt(p * (1 - p) / R)

# Une replication : un jeu sous `graine`, une construction par methode.
#   loi : element de LOIS_JUGEMENT ; n : tetes ; methodes : vecteur de
#   methodes de fermeture.
# Rend, par methode, list(refus = motif) ou list(jugement : juger_delta_h(),
# forme : juger_delta_h() de Delta H*, biais : B sur Z (ecart relatif de
# Delta H*), et sous K2 : bande : bande_kannisto() au niveau 0,95 contre
# theta_kannisto de la loi, theta, se, iterations, etat_forme).
une_replication <- function(loi, n, graine, methodes) {
  d <- simuler_jeu_jugement(loi$table, n, graine)
  sortie <- list()
  for (m in methodes) {
    x <- tryCatch(construire_table(d, ROLES_JUGEMENT, plan_jugement(m, loi)), refus_tablexp = function(e) e)
    if (inherits(x, "refus_tablexp")) { sortie[[m]] <- list(refus = x$motif); next }
    v <- x$table$valeurs
    zf <- x$table$zone_fermee
    xr <- zf$age_raccordement[1L]; om <- zf$age_fin_table[1L]
    Z <- seq(xr, om - 1)
    dhv <- dh_vraie(loi$table, Z)
    j <- juger_delta_h(v$age, v$intensite, v$etat, xr, om, dhv)
    sg <- x$etapes$fermeture$resultat$segments
    ck <- if (identical(m, "coale_kisker")) parametres_ck_jugement(loi)
    P <- if (is.null(ck)) seq(sg$age_min_ajustement[1L], sg$age_max_ajustement[1L])
    E_P <- NULL
    if (identical(m, "kannisto_k2")) {
      aj <- x$etapes$fermeture$resultat$ajustement_ages
      E_P <- aj$exposition_centrale[match(P, aj$age)]
    }
    f <- appliquer_loi_vraie(m, loi$table, P, Z, om, E_P, ck)
    jf <- juger_delta_h(c(Z, om), c(f$dh, Inf), c(j$ages$etat, "fin_de_table"), xr, om, dhv)
    e <- list(jugement = j, forme = jf, biais = jf$ages$ecart_relatif)
    if (identical(m, "kannisto_k2")) {
      e$bande <- bande_kannisto(sg, j$ages$dh_fermee, dhv, Z, 0.95, loi$theta_kannisto)
      e$theta <- c(ln_b = sg$ln_b_estime, c = sg$c_estime)
      e$se <- c(ln_b = sg$erreur_type_ln_b, c = sg$erreur_type_c)
      e$iterations <- sg$iterations
      e$etat_forme <- f$etat
    }
    sortie[[m]] <- e
  }
  sortie
}
