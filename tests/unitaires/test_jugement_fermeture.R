# -----------------------------------------------------------------------------
#  tests/unitaires/test_jugement_fermeture.R : jugement d'une fermeture par
#  ΔH_x contre la loi vraie d'un jeu simulé (issue #236 ; spécification de
#  l'implémentation et des tests d'actuary-approfondi, commentaire 7340905597
#  de #236, § 5, tests T72 à T77 ; ADR 0020, seconde annotation du
#  02/12/2026, (c) ; E2.19, E2.20, E2.27 (4)) ; procédure de type
#  Coale-Kisker (issue #433 ; spécification d'actuary-approfondi, commentaire
#  7348410036 de #433, § 7 et 8, test T78 = CK13) ; biais de forme
#  déterministes cités par la section du jugement (issue #448 ;
#  spécification d'actuary-approfondi, commentaire 7439072602 de #448 ;
#  tests T80 à T82, M742)
#
#  Aides : tests/mesures/outils_jugement_fermeture.R (ASCII seul), chargées
#  par sys.source() ; aucune fonction du package (sur données réelles, aucune
#  loi vraie n'existe).
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - identité exacte (identical()) : ΔH^f et la colonne intensite ; z et W
#    nuls à θ^ = θ_v ;
#  - approximation numérique à tolérance déclarée : identités (I2), (I2′),
#    (I4) de l'aide (1e-12) ; erreur type de la bande contre différences
#    centrées (1e-6) ;
#  - résultat exact : biais de forme de K2 sous J1 (Fisher-cohérence, T73) ;
#  - calcul déterministe, valeurs relevées par constat de mesure : biais de
#    forme de K1 sous J1 (T74), de la procédure de type Coale-Kisker sous
#    J1 et J3 (T78, hors ses deux identités exactes), de Denuit-Goderniaux
#    sous J1 (T80) et J3 (T82) et de K2 sous J3 (T81) ; T80 et T82 ont en
#    outre un attendu « valeur calculée à la main » (la formule fermée de
#    Denuit-Goderniaux, réécrite dans le test), T81 un recoupement de θ*
#    par stats::optim (Nelder-Mead), fonction que le moteur n'emploie pas ;
#  - constat de simulation (E2.19, E2.20) : T76 et T77, n, R, niveau,
#    régions et fausse alarme écrits ; régions des couvertures exactes sous
#    Bin(R ; 0,95), de Σ W asymptotiques sous χ²_{2R} ; erreur Monte-Carlo
#    (R) distincte de l'erreur d'estimation (exposition, n).
#  Jeux : simulés par l'aide, un seul sexe (H), facteurs 1, sans rachat,
#  graines graine_jugement(k, r) de la plage [22151200 ; 22211199]
#  (tests/controles/graines_admises.csv), fixées avant toute exécution ;
#  changer de graine après un échec est interdit. Témoins de mutation :
#  chaque test (N) nomme la mutation qui le fait échouer, chaque test (P)
#  échoue sur l'état antérieur (règle des témoins, C7 du § 1.49).
# -----------------------------------------------------------------------------

sys.source(file.path(RACINE, "tests", "mesures", "outils_jugement_fermeture.R"), envir = environment())

erreur_de <- function(expr) tryCatch({ force(expr); NULL }, error = function(e) e)
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], unlist(l[!k]), collapse = " ; ") }

J1 <- LOIS_JUGEMENT$J1
J3 <- LOIS_JUGEMENT$J3
OMEGA <- 130L
Z <- 96:129
P <- 80:95
ETATS_Z <- c(ifelse(Z <= 100, "remplacee", "extrapolee"), "fin_de_table")
DHV1 <- dh_vraie(J1$table, Z)
juger_forme <- function(dh, table = J1$table) juger_delta_h(c(Z, OMEGA), c(dh, Inf), ETATS_Z, 96L, OMEGA, dh_vraie(table, Z))

# Construction K2 de graine_jugement(0, 1) (première réplication de T76).
X1 <- construire_table(simuler_jeu_jugement(J1$table, 3e4, graine_jugement(0, 1)), ROLES_JUGEMENT,
                       plan_jugement("kannisto_k2"))
V1 <- X1$table$valeurs
ZF1 <- X1$table$zone_fermee
S1 <- X1$etapes$fermeture$resultat$segments
JG1 <- juger_delta_h(V1$age, V1$intensite, V1$etat, ZF1$age_raccordement, ZF1$age_fin_table, DHV1)

verifier("T72 (N) identités de l'aide sur la construction K2 de graine_jugement(0, 1) : dh_fermee identical() à intensite ; p^f_omega / l_fin_sur_l_raccordement - 1, max |ecart_cumule - ln(p^v/p^f)| et |somme d - (e^f - e^v)| <= 1e-12 (approximation numérique) ; resumer_replications() et proportion_mc() (sqrt(0,95 x 0,05 / 60) = 0,0281365716935569 à 1e-14 en relatif) sur des valeurs écrites à la main ; stop() sur omega absent, état modifié, dh_vraie de longueur fausse (mutation : cumul décalé, somme sur j < x)", {
  a <- JG1$ages; n <- nrow(a)
  M <- rbind(c(1, 2, 3, 4), c(2, 2, 2, 2))
  rs <- resumer_replications(M)
  e_omega <- erreur_de(juger_delta_h(V1$age[V1$age != OMEGA], V1$intensite[V1$age != OMEGA], V1$etat[V1$age != OMEGA], 96L, OMEGA, DHV1))
  etat_m <- V1$etat; etat_m[V1$age == 110] <- "estimee"
  e_etat <- erreur_de(juger_delta_h(V1$age, V1$intensite, etat_m, 96L, OMEGA, DHV1))
  e_long <- erreur_de(juger_delta_h(V1$age, V1$intensite, V1$etat, 96L, OMEGA, DHV1[-1L]))
  tous(list(
    intensite = identical(a$dh_fermee, V1$intensite[match(Z, V1$age)]),
    l_fin = abs(a$survie_fermee[n] / ZF1$l_fin_sur_l_raccordement - 1) <= 1e-12,
    cumule = max(abs(a$ecart_cumule - log(a$survie_vraie / a$survie_fermee))) <= 1e-12,
    esperance = abs(sum(a$ecart_survie) - (JG1$resume[["esperance_fermee"]] - JG1$resume[["esperance_vraie"]])) <= 1e-12,
    resume = isTRUE(all.equal(rs$moyenne, c(2.5, 2), tolerance = 0)) &&
      abs(rs$erreur_mc[1L] - sqrt(5 / 3) / 2) <= 1e-15 && identical(rs$erreur_mc[2L], 0) &&
      isTRUE(all.equal(rs$q50, c(2.5, 2), tolerance = 0)),
    proportion = abs(proportion_mc(0.95, 60) / 0.0281365716935569 - 1) <= 1e-14,
    stop_omega = !is.null(e_omega) && grepl("manque", conditionMessage(e_omega), fixed = TRUE),
    stop_etat = !is.null(e_etat) && grepl("ni remplacee ni extrapolee", conditionMessage(e_etat), fixed = TRUE),
    stop_longueur = !is.null(e_long) && grepl("longueur", conditionMessage(e_long), fixed = TRUE)))
})

verifier("T73 (N) biais de forme de K2 sous J1, résultat exact (Fisher-cohérence) : E_P = 10000 exp(-0,1 (x - 80)), x = 80 à 95, D = E_P ΔH^v ; état convergee, |ln b* + 10| <= 1e-10, |c* - 0,1| <= 1e-12, max_Z |r| <= 1e-10, |(I4)| <= 1e-10, (I5) <= 1e-12 ; e^v(omega) = 1,750720867259 et (I3) = 9,730839034543e-12 à 1e-9 en relatif (mutation : valeurs évaluées en mu(x + 1/2), max |r| = 5,2e-5)", {
  f <- appliquer_loi_vraie("kannisto_k2", J1$table, P, Z, OMEGA, 10000 * exp(-0.1 * (P - 80)))
  j <- juger_forme(f$dh)
  tous(list(etat = identical(f$etat, "convergee"),
            ln_b = abs(f$theta[["ln_b"]] + 10) <= 1e-10, c = abs(f$theta[["c"]] - 0.1) <= 1e-12,
            r = max(abs(j$ages$ecart_relatif)) <= 1e-10,
            i4 = abs(j$resume[["ecart_relatif_esperance"]]) <= 1e-10,
            i5 = j$resume[["ecart_survie_max"]] <= 1e-12,
            e_v = abs(j$resume[["esperance_vraie"]] / 1.750720867259 - 1) <= 1e-9,
            i3 = abs(j$resume[["survie_vraie_omega"]] / 9.730839034543e-12 - 1) <= 1e-9))
})

verifier("T74 (N) biais de forme de K1 sous J1, calcul déterministe, valeurs relevées par constat de mesure : max_Z |r| <= 1e-4 ; r_96 = 5,288978e-5 et (I4) = -4,274067e-5 à 1e-3 en relatif ; theta = (-9,998486531866 ; 0,099985251129) à 1e-10 (mutation : régression sur x au lieu de x + 1/2 dans ajuster_kannisto_k1(), max |r| = 2,95e-2)", {
  f <- appliquer_loi_vraie("kannisto_k1", J1$table, P, Z, OMEGA)
  j <- juger_forme(f$dh)
  r <- j$ages$ecart_relatif
  tous(list(r = max(abs(r)) <= 1e-4,
            r96 = abs(r[1L] / 5.288978e-5 - 1) <= 1e-3,
            i4 = abs(j$resume[["ecart_relatif_esperance"]] / -4.274067e-5 - 1) <= 1e-3,
            theta = abs(f$theta[["ln_b"]] + 9.998486531866) <= 1e-10 && abs(f$theta[["c"]] - 0.099985251129) <= 1e-10))
})

verifier("T75 (N) bande et W sur la construction de T72 : se_x contre le gradient numérique de logit ΔH (différences centrées, h = 1e-6) à 1e-6 en relatif ; dh_fermee contre force_cellule_kannisto(theta^) à 1e-14 en relatif ; avec theta^ := theta_v et ΔH^f = ΔH^v := force_cellule_kannisto(theta_v) : z identiquement nul et W = 0 exactement ; un âge à ΔH^v >= 1 rend couvert_simultane FALSE (mutation : facteur 1/(ΔH (1 - ΔH)) retiré)", {
  th <- c(S1$ln_b_estime, S1$c_estime)
  V <- matrix(c(S1$erreur_type_ln_b^2, S1$covariance_ln_b_c, S1$covariance_ln_b_c, S1$erreur_type_c^2), 2L)
  b <- bande_kannisto(S1, JG1$ages$dh_fermee, DHV1, Z, 0.95, J1$theta_kannisto)
  h <- 1e-6
  lf <- function(t) stats::qlogis(tablexp:::force_cellule_kannisto(t[1L], t[2L], Z))
  G <- cbind((lf(th + c(h, 0)) - lf(th - c(h, 0))) / (2 * h), (lf(th + c(0, h)) - lf(th - c(0, h))) / (2 * h))
  se_num <- sqrt(rowSums((G %*% V) * G))
  s0 <- S1; s0$ln_b_estime <- -10; s0$c_estime <- 0.1
  fv <- tablexp:::force_cellule_kannisto(-10, 0.1, Z)
  b0 <- bande_kannisto(s0, fv, fv, Z, 0.95, J1$theta_kannisto)
  dv <- DHV1; dv[length(dv)] <- 1.2
  tous(list(se = max(abs(b$se / se_num - 1)) <= 1e-6,
            force = max(abs(JG1$ages$dh_fermee / tablexp:::force_cellule_kannisto(th[1L], th[2L], Z) - 1)) <= 1e-14,
            zero = identical(b0$z, rep(0, length(Z))) && identical(b0$W, 0) && isTRUE(b0$couvert_simultane),
            hors_domaine = identical(bande_kannisto(S1, JG1$ages$dh_fermee, dv, Z, 0.95)$couvert_simultane, FALSE)))
})

# Constat de simulation T76 : K2 sous J1, n = 3e4, R = 60, graine_jugement(0, r).
R76 <- 60L
REP76 <- lapply(seq_len(R76), function(r) une_replication(J1, 3e4, graine_jugement(0, r), "kannisto_k2")$kannisto_k2)
verifier("T76 (P) constat de simulation, Kannisto K2 sous J1 (bien spécifiée), n = 3e4 têtes, R = 60 réplications sous graine_jugement(0, r), niveau 0,95 : (A) couverture simultanée de la bande sur Z dans au moins 52 réplications (région unilatérale ; fausse alarme P(Bin(60 ; 0,95) <= 51) = 0,00285, asymptotique et conservatrice) ; (B) Σ W dans [81,07 ; 168,08] (quantiles 0,0025 et 0,9975 du χ² à 120 degrés de liberté ; fausse alarme 0,005, asymptotique) ; fausse alarme totale <= 0,0079 ; un refus compte comme non couvert, est exclu de Σ W (région recalculée sur 2 x produits) et cité par son motif (mutations : erreurs types de K2 divisées par 2, multipliées par 2)", {
  refus <- vapply(REP76, function(e) if (is.null(e$refus)) NA_character_ else e$refus, "")
  ok <- REP76[is.na(refus)]
  couverts <- sum(vapply(ok, function(e) isTRUE(e$bande$couvert_simultane), NA))
  W <- vapply(ok, function(e) e$bande$W, 0)
  region <- stats::qchisq(c(0.0025, 0.9975), 2 * length(ok))
  cat(sprintf("  T76 mesuré : %d/%d réplications couvertes, Σ W = %.2f (région [%.2f ; %.2f]), %d refus%s\n", couverts, R76,
              sum(W), region[1L], region[2L], sum(!is.na(refus)),
              if (any(!is.na(refus))) paste0(" (", paste(refus[!is.na(refus)], collapse = ", "), ")") else ""))
  tous(list(couverture = if (couverts >= 52L) TRUE else sprintf("%d réplications couvertes sur %d", couverts, R76),
            somme_W = if (length(ok) > 0L && sum(W) >= region[1L] && sum(W) <= region[2L]) TRUE
                      else sprintf("Σ W = %.2f hors de [%.2f ; %.2f]", sum(W), region[1L], region[2L])))
})

# Témoin négatif T77 : K2 sous J3 (Gompertz-Makeham, hors du modèle de
# Kannisto), n = 3e4, R = 5, graine_jugement(4, r). La bande est jugée contre
# ΔH^v de J3 sur Z_d = {x de Z : ΔH^v_x(J3) < 1} (hors de Z_d, la loi vraie
# sort du domaine de Kannisto et compterait d'office comme non couverte) ;
# aucune statistique W (non définie contre une loi vraie hors du modèle).
verifier("T77 (N) témoin négatif du critère, Kannisto K2 sous J3 (Gompertz-Makeham, sans décélération), n = 3e4, R = 5 sous graine_jugement(4, r) : bande jugée sur Z_d = {x de Z : ΔH^v_x(J3) < 1} = 96 à 110 ; 5 constructions produites, couverture simultanée sur Z_d dans 0 réplication sur 5 : le critère n'est pas vide (mutation : test |z_x| <= k retiré de couvert_simultane)", {
  dv3 <- dh_vraie(J3$table, Z)
  Zd <- Z[dv3 < 1]
  res <- lapply(1:5, function(r) {
    x <- tryCatch(construire_table(simuler_jeu_jugement(J3$table, 3e4, graine_jugement(4, r)), ROLES_JUGEMENT,
                                   plan_jugement("kannisto_k2")), refus_tablexp = function(e) e)
    if (inherits(x, "refus_tablexp")) return(list(refus = x$motif))
    v <- x$table$valeurs
    bande_kannisto(x$etapes$fermeture$resultat$segments, v$intensite[match(Zd, v$age)], dv3[match(Zd, Z)], Zd, 0.95)
  })
  refus <- vapply(res, function(e) if (is.null(e$refus)) NA_character_ else e$refus, "")
  ok <- res[is.na(refus)]
  couverts <- sum(vapply(ok, function(e) isTRUE(e$couvert_simultane), NA))
  cat(sprintf("  T77 mesuré : Z_d = %d à %d ; %d/5 réplications couvertes ; âges où |z| > k par réplication : %s (sur %d) ; max |z| : %s ; %d refus\n",
              min(Zd), max(Zd), couverts, paste(vapply(ok, function(e) sum(abs(e$z) > e$k), 0L), collapse = ", "), length(Zd),
              paste(sprintf("%.1f", vapply(ok, function(e) max(abs(e$z)), 0)), collapse = ", "), sum(!is.na(refus))))
  tous(list(domaine = identical(Zd, 96:110),
            produits = if (length(ok) == 5L) TRUE else paste("refus :", paste(refus[!is.na(refus)], collapse = ", ")),
            couverture = if (couverts == 0L) TRUE else sprintf("%d réplications couvertes sur 5", couverts)))
})

# T78 = CK13 (#433) : biais de forme de la procédure de type Coale-Kisker,
# mal spécifiée sous J1 à J3 (aucune n'a ln m quadratique puis m constant) :
# deux identités exactes, puis des constats de calcul déterministes relevés
# sur le prototype de la spécification (m3.R), sans critère d'adéquation.
verifier("T78 (N) = CK13, biais de forme de la procédure de type Coale-Kisker sous J1 et J3 (x_r = x_p = 96, fenêtre (-4, 3), x_T = 110, m_{x_T} = ΔH^v_110, omega = 130) : identités exactes |r_110| <= 1e-15 et, sur [110, 129], r_x = m_{x_T}/ΔH^v_x - 1 à 1e-15 ; constats de calcul à 1e-3 en relatif : J1, max |r| sur 96 à 109 = 1,617e-3 (âge 107), (I4) = 1,0728e-4, r sur [110, 129] de -0,2205 à 0 ; J3, max |r| = 3,745e-5 (âge 105), (I4) = 2,9167e-5, r de -0,8365 à 0 (mutation : queue à m_{x_T - 1} au lieu de m_{x_T})", {
  attendu <- list(J1 = list(r = 1.617e-3, age = 107L, i4 = 1.0728e-4, queue = -0.2205),
                  J3 = list(r = 3.745e-5, age = 105L, i4 = 2.9167e-5, queue = -0.8365))
  ok <- character(0)
  for (nl in c("J1", "J3")) {
    loi <- LOIS_JUGEMENT[[nl]]
    ck <- parametres_ck_jugement(loi)
    f <- appliquer_loi_vraie("coale_kisker", loi$table, NULL, Z, OMEGA, ck = ck)
    j <- juger_forme(f$dh, loi$table)
    r <- j$ages$ecart_relatif
    dv <- dh_vraie(loi$table, Z)
    queue <- Z >= 110
    av <- Z < 110
    a <- attendu[[nl]]
    cat(sprintf("  T78 mesuré %s : max |r| 96-109 = %.4e (âge %d) ; (I4) = %.5e ; r queue [%.4f ; %.3g] ; |r_110| = %.1e ; écart à m_T/ΔH^v - 1 = %.1e\n",
                nl, max(abs(r[av])), Z[av][which.max(abs(r[av]))], j$resume[["ecart_relatif_esperance"]], min(r[queue]),
                max(r[queue]), abs(r[Z == 110]), max(abs(r[queue] - (ck$m_T / dv[queue] - 1)))))
    if (!(abs(r[Z == 110]) <= 1e-15)) ok <- c(ok, paste(nl, "r_110"))
    if (!(max(abs(r[queue] - (ck$m_T / dv[queue] - 1))) <= 1e-15)) ok <- c(ok, paste(nl, "queue"))
    if (!(abs(max(abs(r[av])) / a$r - 1) <= 1e-3 && identical(Z[av][which.max(abs(r[av]))], a$age)))
      ok <- c(ok, paste(nl, "max |r|"))
    if (!(abs(j$resume[["ecart_relatif_esperance"]] / a$i4 - 1) <= 1e-3)) ok <- c(ok, paste(nl, "(I4)"))
    if (!(abs(min(r[queue]) / a$queue - 1) <= 1e-3 && max(r[queue]) <= 1e-15)) ok <- c(ok, paste(nl, "r queue"))
  }
  if (length(ok)) paste(ok, collapse = ", ") else TRUE
})

# T80 à T82 (#448) : biais de forme déterministes cités par la section du
# jugement (partie déterministe du constat hors CI, commentaire 7345612608 de
# #236), recalculés sans simulation (spécification d'actuary-approfondi,
# commentaire 7439072602 de #448 ; trois tests, une assertion nommée par
# valeur, M742).
verifier("T80 (N) biais de forme de Denuit-Goderniaux sous J1 (P = [80, 95], omega = 130), calcul fermé (approximation numérique) : c* = somme z ln q^v / somme z^2, z = (omega - x)^2, recalculé à la main dans le test, et r_x contre la formule fermée à 1e-12 en relatif sur Z ; valeurs relevées par constat de mesure à 1e-9 en relatif : c* = -8,720511685307e-4, r_96 = 0,09820109603321, r_110 = 0,6504433853027, r_129 = 6,413975199352, (I4) = -0,1283335958443 (commentaire 7345612608 : 0,0982 ; 0,6504 ; 6,414 ; -0,1283) (mutation : plage P lue sur x > age_min, r_96 = 0,0953)", {
  f <- appliquer_loi_vraie("denuit_goderniaux", J1$table, P, Z, OMEGA)
  j <- juger_forme(f$dh)
  r <- j$ages$ecart_relatif
  qv <- J1$table$qx[match(P, J1$table$age)]
  c_main <- sum((OMEGA - P)^2 * log(qv)) / sum((OMEGA - P)^4)
  r_main <- -log1p(-exp(c_main * (OMEGA - Z)^2)) / DHV1 - 1
  tous(list(c_main = abs(f$theta[["c"]] / c_main - 1) <= 1e-12,
            r_main = max(abs((1 + r) / (1 + r_main) - 1)) <= 1e-12,
            c = abs(f$theta[["c"]] / -8.720511685307e-4 - 1) <= 1e-9,
            r96 = abs(r[Z == 96] / 0.09820109603321 - 1) <= 1e-9,
            r110 = abs(r[Z == 110] / 0.6504433853027 - 1) <= 1e-9,
            r129 = abs(r[Z == 129] / 6.413975199352 - 1) <= 1e-9,
            i4 = abs(j$resume[["ecart_relatif_esperance"]] / -0.1283335958443 - 1) <= 1e-9))
})

verifier("T81 (N) biais de forme de Kannisto K2 sous J3 (Gompertz-Makeham, hors du modèle), E_P = 10000 exp(-0,1 (x - 80)) sur P = [80, 95], D = E_P ΔH^v, omega = 130 : pseudo-valeur du critère de Poisson pondéré par E_P, conditionnelle à ce profil, résolue par Newton (approximation numérique) ; état convergee ; recoupement de theta* par stats::optim (Nelder-Mead) sur le critère écrit à la main, à 1e-6 en relatif ; valeurs relevées par constat de mesure : theta* = (-11,54008102287 ; 0,1075335264578) à 1e-8 et 1e-10 en absolu, r_96 = -0,03616597774358, r_110 = -0,3764383393142, r_129 = -0,8403114582448, (I4) = 0,08001505249781 à 1e-8 en absolu (bornes du critère d'arrêt lambda^2 <= 1e-16) (commentaire 7345612608 : -0,03617 ; -0,3764 ; -0,8403 ; 0,08002) (mutation : Newton désactivé, départ K1 rendu, r_96 = -0,0333)", {
  E <- 10000 * exp(-0.1 * (P - 80))
  dv3 <- dh_vraie(J3$table, Z)
  f <- appliquer_loi_vraie("kannisto_k2", J3$table, P, Z, OMEGA, E)
  j <- juger_delta_h(c(Z, OMEGA), c(f$dh, Inf), ETATS_Z, 96L, OMEGA, dv3)
  r <- j$ages$ecart_relatif
  D <- E * dh_vraie(J3$table, P)
  dh_main <- function(t) (log1p(exp(t[1L] + t[2L] * (P + 1))) - log1p(exp(t[1L] + t[2L] * P))) / t[2L]
  o <- stats::optim(c(-11, 0.1), function(t) sum(E * dh_main(t)) - sum(D * log(dh_main(t))), method = "Nelder-Mead",
                    control = list(reltol = 1e-16, maxit = 5000L))
  tous(list(etat = identical(f$etat, "convergee"),
            optim = o$convergence == 0L && max(abs(o$par / unname(f$theta) - 1)) <= 1e-6,
            ln_b = abs(f$theta[["ln_b"]] + 11.54008102287) <= 1e-8,
            c = abs(f$theta[["c"]] - 0.1075335264578) <= 1e-10,
            r96 = abs(r[Z == 96] + 0.03616597774358) <= 1e-8,
            r110 = abs(r[Z == 110] + 0.3764383393142) <= 1e-8,
            r129 = abs(r[Z == 129] + 0.8403114582448) <= 1e-8,
            i4 = abs(j$resume[["ecart_relatif_esperance"]] - 0.08001505249781) <= 1e-8))
})

verifier("T82 (N) biais de forme de Denuit-Goderniaux sous J3 (P = [80, 95], omega = 130), calcul fermé (approximation numérique) : r_x contre la formule fermée à 1e-12 en relatif ; (I4) = -0,09348116824401 à 1e-9 en relatif, relevé par constat de mesure (commentaire 7345612608 : -0,09348) ; r change de signe sur Z (r_96 > 0, min r < 0 à l'âge 122, r_129 > 0) et |r_110| = 0,006546 < 0,01 (mutation : (I4) sur p_x au lieu de p_{x+1}, -0,0684)", {
  dv3 <- dh_vraie(J3$table, Z)
  f <- appliquer_loi_vraie("denuit_goderniaux", J3$table, P, Z, OMEGA)
  j <- juger_delta_h(c(Z, OMEGA), c(f$dh, Inf), ETATS_Z, 96L, OMEGA, dv3)
  r <- j$ages$ecart_relatif
  qv <- J3$table$qx[match(P, J3$table$age)]
  c_main <- sum((OMEGA - P)^2 * log(qv)) / sum((OMEGA - P)^4)
  r_main <- -log1p(-exp(c_main * (OMEGA - Z)^2)) / dv3 - 1
  tous(list(r_main = max(abs((1 + r) / (1 + r_main) - 1)) <= 1e-12,
            i4 = abs(j$resume[["ecart_relatif_esperance"]] / -0.09348116824401 - 1) <= 1e-9,
            signe = r[Z == 96] > 0 && min(r) < 0 && identical(Z[which.min(r)], 122L) && r[Z == 129] > 0,
            r110 = abs(r[Z == 110]) < 0.01))
})
