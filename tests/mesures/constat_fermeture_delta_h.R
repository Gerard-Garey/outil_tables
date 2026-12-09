# -----------------------------------------------------------------------------
#  tests/mesures/constat_fermeture_delta_h.R : constat hors CI du jugement
#  d'une fermeture par ΔH_x contre la loi vraie (issue #236 ; spécification
#  de l'implémentation et des tests d'actuary-approfondi, commentaire
#  7340905597 de #236, § 6 ; ADR 0020, seconde annotation du 02/12/2026, (c) ;
#  E2.27 (4)) ; procédure de type Coale-Kisker ajoutée comme quatrième
#  méthode (issue #433 ; spécification d'actuary-approfondi, commentaire
#  7348410036 de #433, § 7 : mêmes jeux, comparaison appariée, aucune graine
#  nouvelle, budget de M661 inchangé)
#
#  Règle fixée avant de lancer (spécification, § 6) :
#  - biais de forme déterministes : lois J1, J2, J3 (aide, LOIS_JUGEMENT) ×
#    Kannisto K2 (D = E_P ΔH^v, E_P = 10000 exp(-0,1 (x - 80)), x = 80 à 95,
#    profil de T73), Kannisto K1, Denuit-Goderniaux et procédure de type
#    Coale-Kisker (#433 : x_r = x_p = 96, fenêtre (-4, 3) soit [92, 99],
#    x_T = 110, m_{x_T} = ΔH^v_110 de la loi), pour omega ∈ {120, 130} ;
#    r aux âges 96, 100, 101, 105, 110, 115, 120, 125, 129 (< omega), puis
#    (I3), (I4), (I5), C(omega) ;
#  - réplications : J1, J2, J3 à n = 1e5 têtes (k = 1, 2, 3), J1m (J1 à
#    n = 1e4, base modeste, k = 5) ; omega = 130 ; les quatre méthodes sur le
#    même jeu ; plan plan_jugement() de l'aide (lissage wh_poisson sur
#    [70, 100], P = [80, 95], x_r = 96 ; sous la procédure de type
#    Coale-Kisker, paramètres ci-dessus, plan_jugement() recevant la loi) ;
#  - par loi et méthode, aux mêmes âges : biais de forme B (sous K2,
#    conditionnel à l'exposition de chaque réplication : moyenne, minimum,
#    maximum ; sous K1, Denuit-Goderniaux et la procédure de type
#    Coale-Kisker, déterministe), moyenne de r et
#    son erreur Monte-Carlo, écart type, quantiles 0,05, 0,5, 0,95, reste
#    moyenne(r - B) ± erreur Monte-Carlo, rapport |B| / écart type ; résumés
#    (I3), (I4), (I5), C(omega) ; refus par motif ;
#    |B|/ecart_type : sans_objet si l'écart type est nul (r déterministe :
#    procédure de type Coale-Kisker aux âges ≥ x_T) ;
#  - sous K2, en plus : theta^ moyen, écart type empirique contre moyenne des
#    erreurs types, itérations au plus ; couvertures marginales des
#    intervalles normaux des paramètres (ln b, c ; z = qnorm(0,975)),
#    conjointe (W <= qchisq(0,95 ; 2)),
#    simultanée (bande de l'aide) et par âge (|z_x| <= qnorm(0,975)), avec
#    leur erreur Monte-Carlo ; âges de Z où ΔH^v >= 1 (loi vraie hors du
#    domaine de Kannisto, comptés non couverts par la bande sur Z) et
#    couverture simultanée sur Z_d = {x de Z : ΔH^v_x < 1} ; Σ W contre sa
#    région, sous J1 et J1m seulement (W n'est défini que si la loi vraie
#    est de Kannisto). L'erreur Monte-Carlo d'une couverture est
#    sqrt(p^ (1 - p^) / R), évaluée en la proportion observée p^ : elle vaut
#    0 quand p^ = 1 (ou 0), ce qui n'est pas une erreur nulle.
#  Critères d'acceptation, sous J1 et J1m seulement (K2), sur R
#  réplications (un refus compte comme non couvert ; exclu de Σ W, région
#  recalculée sur 2 x produits) :
#    (M1) couverture conjointe de la région elliptique W <= qchisq(0,95 ; 2) dans
#         [qbinom(0,002 ; R ; 0,95) ; qbinom(0,998 ; R ; 0,95)]
#         (R = 1000 : [929 ; 969], fausse alarme
#         0,0028) ;
#    (M2) couverture simultanée >= qbinom(0,003 ; R ; 0,95) (R = 1000 : 930,
#         fausse alarme 0,0023) ;
#    (M3) Σ W dans [qchisq(0,0015 ; 2R) ; qchisq(0,9985 ; 2R)] (R = 1000 :
#         [1817,50 ; 2192,91]) ;
#    fausse alarme totale <= 0,0082 par loi à R = 1000 (régions exactes sous
#    Bin(R ; 0,95), asymptotiques sous χ²_{2R} ; les fausses alarmes exactes
#    des régions binomiales sont imprimées). Tout le reste est descriptif,
#    sans tolérance (E2.27 (4)) : sous J2 et J3, un critère qui passe veut
#    dire « indiscernable à cette exposition », non « juste ».
#  Statuts (E2.20) : biais de forme : résultat exact (K2 sous J1) ou calcul
#  déterministe ; distribution de r - B : constat de simulation de l'erreur
#  d'estimation, fonction de n ; erreurs Monte-Carlo : écart type / sqrt(R)
#  pour les moyennes, sqrt(p (1 - p) / R) pour les couvertures ; couvertures
#  et Σ W : constats de simulation d'une propriété asymptotique.
#
#  Graines : graine_jugement(k, r) = 22151200 + 10000 k + r (aide), r = 1 à
#  R ; plage [22151200 ; 22211199] (tests/controles/graines_admises.csv).
#  Aucune autre source d'aléa.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_fermeture_delta_h.R [jeux=1000]
#  Clé : jeux (R par loi, de 1 à 9999, défaut 1000). Durée : de l'ordre de
#  0,8 s par réplication et par loi à n = 1e5 (quatre méthodes ; 0,63 s à
#  trois méthodes, avant #433), soit environ 47 min à R = 1000 (essai à
#  R = 2 : premier jeu 0,8 s sous J1 et J2, 0,7 s sous J3, 0,4 s sous J1m) ;
#  durée extrapolée après le premier jeu, durée
#  réelle imprimée. Sortie postée par la session en commentaire de #236.
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
installer_tablexp(RACINE)
sys.source(file.path(RACINE, "tests", "mesures", "outils_jugement_fermeture.R"), envir = globalenv())

ARGS <- commandArgs(trailingOnly = TRUE)
lire_cle <- function(nom, defaut) {
  a <- grep(paste0("^", nom, "="), ARGS, value = TRUE)
  if (length(a)) suppressWarnings(as.integer(sub(paste0("^", nom, "="), "", a[1L]))) else defaut
}
R_JEUX <- lire_cle("jeux", 1000L)
if (is.na(R_JEUX) || R_JEUX < 1L || R_JEUX > 9999L) stop("jeux : entier de 1 à 9999 (plage de graines)")

METHODES <- c("kannisto_k2", "kannisto_k1", "denuit_goderniaux", "coale_kisker")
AGES_C <- c(96, 100, 101, 105, 110, 115, 120, 125, 129)
P <- 80:95
E_FORME <- 10000 * exp(-0.1 * (P - 80))
REPLIQUES <- list(J1 = list(loi = "J1", k = 1L, n = 1e5), J2 = list(loi = "J2", k = 2L, n = 1e5),
                  J3 = list(loi = "J3", k = 3L, n = 1e5), J1m = list(loi = "J1", k = 5L, n = 1e4))
f4 <- function(v) ifelse(is.na(v), "NA", sprintf("%.4g", v))

cat(R.version.string, "\n")
cat(sprintf("Réplications par loi : R = %d ; lois et graines : %s\n", R_JEUX,
            paste(sprintf("%s (n = %g, graine_jugement(%d, r) = %d + r)", names(REPLIQUES),
                          vapply(REPLIQUES, `[[`, 0, "n"), vapply(REPLIQUES, `[[`, 0L, "k"),
                          vapply(REPLIQUES, function(l) graine_jugement(l$k, 1L) - 1L, 0L)), collapse = " ; ")))
cat("Plan : lissage wh_poisson [70, 100], ordre 2, laml ; fermeture P = [80, 95], x_r = 96, omega = 130, niveau 0,95",
    "(procédure de type Coale-Kisker : fenêtre (-4, 3), x_T = 110, m_{x_T} = ΔH^v_110 de la loi) ;",
    "portefeuille uniforme, hommes seuls, âge à l'entrée 60 à 95, période 2015-2024, facteurs 1, sans rachat\n")

# --- biais de forme déterministes ------------------------------------------------

cat("\n== Biais de forme déterministes (K2 : D = E_P ΔH^v, E_P = 10000 exp(-0,1 (x - 80)))\n")
for (om in c(120L, 130L)) for (nl in names(LOIS_JUGEMENT)) {
  loi <- LOIS_JUGEMENT[[nl]]
  Zf <- 96:(om - 1L)
  dhv <- dh_vraie(loi$table, Zf)
  etats <- c(ifelse(Zf <= 100, "remplacee", "extrapolee"), "fin_de_table")
  for (m in METHODES) {
    f <- tryCatch(appliquer_loi_vraie(m, loi$table, if (m != "coale_kisker") P, Zf, om, if (m == "kannisto_k2") E_FORME,
                                      if (m == "coale_kisker") parametres_ck_jugement(loi)), refus_tablexp = function(e) e)
    if (inherits(f, "refus_tablexp")) { cat(sprintf("omega %d %s %s : refus %s\n", om, nl, m, f$motif)); next }
    j <- juger_delta_h(c(Zf, om), c(f$dh, Inf), etats, 96L, om, dhv)
    r <- j$ages$ecart_relatif[match(AGES_C, Zf)]
    cat(sprintf("omega %d %s %s : r(%s) = %s ; (I3) %s ; (I4) %s ; (I5) %s ; C(omega) %s%s\n", om, nl, m,
                paste(AGES_C, collapse = ","), paste(f4(r), collapse = " "), f4(j$resume[["survie_vraie_omega"]]),
                f4(j$resume[["ecart_relatif_esperance"]]), f4(j$resume[["ecart_survie_max"]]), f4(j$resume[["ecart_cumule_omega"]]),
                if (m == "kannisto_k2") sprintf(" [état %s, ln b* %.6f, c* %.6f]", f$etat, f$theta[["ln_b"]], f$theta[["c"]])
                else if (m == "coale_kisker") sprintf(" [k %.6f, s %.4e]", f$theta[["pente"]], f$theta[["courbure"]]) else ""))
  }
}

# --- réplications ---------------------------------------------------------------

Z <- 96:129
iZ <- match(AGES_C, Z)
z95 <- stats::qnorm(0.975)
for (nr in names(REPLIQUES)) {
  rp <- REPLIQUES[[nr]]
  loi <- LOIS_JUGEMENT[[rp$loi]]
  t0 <- proc.time()[["elapsed"]]
  reps <- vector("list", R_JEUX)
  for (r in seq_len(R_JEUX)) {
    reps[[r]] <- une_replication(loi, rp$n, graine_jugement(rp$k, r), METHODES)
    if (r == 1L) cat(sprintf("\n%s : premier jeu %.1f s, durée extrapolée %.1f min\n", nr, proc.time()[["elapsed"]] - t0,
                             (proc.time()[["elapsed"]] - t0) * R_JEUX / 60))
  }
  cat(sprintf("\n== Loi %s (%s, n = %g, k = %d) : R = %d, durée %.1f min\n", nr, rp$loi, rp$n, rp$k, R_JEUX,
              (proc.time()[["elapsed"]] - t0) / 60))
  for (m in METHODES) {
    e <- lapply(reps, `[[`, m)
    refus <- vapply(e, function(u) if (is.null(u$refus)) NA_character_ else u$refus, "")
    ok <- e[is.na(refus)]
    np <- length(ok)
    cat(sprintf("\n-- %s : %d produit(s), refus : %s\n", m, np,
                if (any(!is.na(refus))) paste(names(table(refus)), table(refus), sep = " : ", collapse = ", ") else "aucun"))
    if (!np) next
    Mr <- sapply(ok, function(u) u$jugement$ages$ecart_relatif)
    Mb <- sapply(ok, function(u) u$biais)
    rs <- resumer_replications(Mr[iZ, , drop = FALSE])
    rr <- resumer_replications((Mr - Mb)[iZ, , drop = FALSE])
    Bm <- rowMeans(Mb[iZ, , drop = FALSE])
    cat("âge B_moyen B_min B_max moy_r erreur_MC ecart_type q05 q50 q95 reste erreur_MC_reste |B|/ecart_type\n")
    for (i in seq_along(AGES_C))
      cat(sprintf("%d %s %s %s %s %s %s %s %s %s %s %s %s\n", AGES_C[i], f4(Bm[i]), f4(min(Mb[iZ[i], ])), f4(max(Mb[iZ[i], ])),
                  f4(rs$moyenne[i]), f4(rs$erreur_mc[i]), f4(rs$ecart_type[i]), f4(rs$q05[i]), f4(rs$q50[i]), f4(rs$q95[i]),
                  f4(rr$moyenne[i]), f4(rr$erreur_mc[i]), if (isTRUE(rs$ecart_type[i] == 0)) "sans_objet" else f4(abs(Bm[i]) / rs$ecart_type[i])))
    for (g in c("survie_vraie_omega", "ecart_relatif_esperance", "ecart_survie_max", "ecart_cumule_omega")) {
      v <- vapply(ok, function(u) u$jugement$resume[[g]], 0)
      vf <- vapply(ok, function(u) u$forme$resume[[g]], 0)
      cat(sprintf("%s : moyenne %s (erreur MC %s), écart type %s ; forme (moyenne) %s\n", g, f4(mean(v)),
                  f4(if (np > 1L) stats::sd(v) / sqrt(np) else NA), f4(if (np > 1L) stats::sd(v) else NA), f4(mean(vf))))
    }
    if (m != "kannisto_k2") next
    th <- sapply(ok, `[[`, "theta"); se <- sapply(ok, `[[`, "se")
    cat(sprintf("theta^ moyen (%.6f ; %.6f) ; écart type empirique (%s ; %s) contre moyenne des erreurs types (%s ; %s) ; itérations au plus %d ; états de la forme : %s\n",
                mean(th[1L, ]), mean(th[2L, ]), f4(if (np > 1L) stats::sd(th[1L, ]) else NA), f4(if (np > 1L) stats::sd(th[2L, ]) else NA),
                f4(mean(se[1L, ])), f4(mean(se[2L, ])), max(vapply(ok, `[[`, 0L, "iterations")),
                paste(unique(vapply(ok, `[[`, "", "etat_forme")), collapse = ", ")))
    simult <- vapply(ok, function(u) isTRUE(u$bande$couvert_simultane), NA)
    par_age <- rowMeans(sapply(ok, function(u) { z <- u$bande$z[iZ]; !is.na(z) & abs(z) <= z95 }))
    cat(sprintf("couverture simultanée sur Z %d/%d = %.4f (erreur MC %.4f, évaluée en p^) ; par âge (%s) : %s\n", sum(simult), R_JEUX,
                sum(simult) / R_JEUX, proportion_mc(sum(simult) / R_JEUX, R_JEUX), paste(AGES_C, collapse = ","),
                paste(sprintf("%.4f", par_age), collapse = " ")))
    dans <- dh_vraie(loi$table, Z) < 1
    simult_d <- vapply(ok, function(u) all(abs(u$bande$z[dans]) <= u$bande$k), NA)
    cat(sprintf("âges de Z où ΔH^v >= 1 : %s ; couverture simultanée sur Z_d (%s) %d/%d = %.4f (erreur MC %.4f, évaluée en p^)\n",
                if (any(!dans)) paste(Z[!dans], collapse = ",") else "aucun",
                if (any(dans)) sprintf("%d à %d", min(Z[dans]), max(Z[dans])) else "vide", sum(simult_d), R_JEUX, sum(simult_d) / R_JEUX,
                proportion_mc(sum(simult_d) / R_JEUX, R_JEUX)))
    tv <- loi$theta_kannisto
    if (is.null(tv)) { cat("W, couvertures des intervalles des paramètres et critères : sans objet (loi vraie hors du modèle de Kannisto)\n"); next }
    cl <- sum(vapply(ok, function(u) abs(u$theta[["ln_b"]] - tv[["ln_b"]]) <= z95 * u$se[["ln_b"]], NA))
    cc <- sum(vapply(ok, function(u) abs(u$theta[["c"]] - tv[["c"]]) <= z95 * u$se[["c"]], NA))
    W <- vapply(ok, function(u) u$bande$W, 0)
    cj <- sum(W <= stats::qchisq(0.95, 2))
    cat(sprintf("couvertures des intervalles des paramètres : ln b %d/%d = %.4f, c %d/%d = %.4f, région W %d/%d = %.4f (erreur MC %.4f à 0,95) ; Σ W = %.2f (moyenne %.4f)\n",
                cl, R_JEUX, cl / R_JEUX, cc, R_JEUX, cc / R_JEUX, cj, R_JEUX, cj / R_JEUX, proportion_mc(0.95, R_JEUX), sum(W), mean(W)))
    m1 <- stats::qbinom(c(0.002, 0.998), R_JEUX, 0.95)
    fa1 <- stats::pbinom(m1[1L] - 1, R_JEUX, 0.95) + 1 - stats::pbinom(m1[2L], R_JEUX, 0.95)
    m2 <- stats::qbinom(0.003, R_JEUX, 0.95)
    fa2 <- stats::pbinom(m2 - 1, R_JEUX, 0.95)
    m3 <- stats::qchisq(c(0.0015, 0.9985), 2 * np)
    v1 <- cj >= m1[1L] && cj <= m1[2L]; v2 <- sum(simult) >= m2; v3 <- sum(W) >= m3[1L] && sum(W) <= m3[2L]
    # La borne de fausse alarme totale est arrondie vers le haut (%.4f arrondirait au plus proche : 0,00815 -> « 0,0081 », faux).
    cat(sprintf("critères : (M1) région W %d dans [%d ; %d] (fausse alarme exacte %.4f) : %s ; (M2) simultanée %d >= %d (fausse alarme exacte %.4f) : %s ; (M3) Σ W %.2f dans [%.2f ; %.2f] (fausse alarme 0,003, asymptotique) : %s ; fausse alarme totale <= %.4f\n",
                cj, m1[1L], m1[2L], fa1, if (v1) "accepté" else "REJETÉ", sum(simult), m2, fa2, if (v2) "accepté" else "REJETÉ",
                sum(W), m3[1L], m3[2L], if (v3) "accepté" else "REJETÉ", ceiling((fa1 + fa2 + 0.003) * 1e4) / 1e4))
  }
}
bilan(code_sortie = FALSE)
