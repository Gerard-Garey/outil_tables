# -----------------------------------------------------------------------------
#  tests/unitaires/test_biais_lissage_quadratique.R : outils du constat de
#  simulation du biais de lissage de wh_quadratique aux bords (issue #426,
#  M710 ; spécification d'actuary-approfondi, commentaire 7425776614 de
#  #426, § 5, tests U1 à U6)
#
#  Aides : tests/mesures/outils_biais_lissage.R (ASCII seul), chargées par
#  sys.source(). Aucun taux, aucun g/q, aucune fréquence n'est affiché ; les
#  libellés de verifier() sont neutres. Littéraux non ASCII en échappements
#  \uXXXX (fichier lu aussi sous la locale C).
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - identité exacte (identical()) : graines, table GM, reproductibilité de
#    la réplique, concordance de bout en bout ;
#  - approximation numérique à tolérance déclarée : formule close de PERKS
#    contre integrate() (1e-10 en relatif) ;
#  - résultat exact à tolérance d'arithmétique : reproduction d'un polynôme
#    de degré 2 par le lissage d'ordre 3 (1e-12 en relatif) ;
#  - règle de lecture et résumés sur des entrées écrites à la main, contre
#    des valeurs calculées à la main (formules closes de Clopper-Pearson par
#    qbeta(), écart-type par somme des carrés, statistiques d'ordre, Welch).
#  Aléa : U3 et U4 tirent le jeu 1 de la loi GM sous sa graine de la plage
#  de #426 (même jeu, même usage que le passage : pas un réemploi).
# -----------------------------------------------------------------------------

sys.source(file.path(RACINE, "tests", "mesures", "outils_biais_lissage.R"), envir = environment())

tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], collapse = " ; ") }
erreur <- function(expr) tryCatch({ force(expr); FALSE }, error = function(e) TRUE)

verifier("U1 graine_biais_lissage() : (1, 1) identique \u00e0 GRAINE_BIAIS_LISSAGE, (3, 10000) fin de plage GRAINE_BIAIS_LISSAGE + 29999, (2, 1) = + 10000 (identit\u00e9 exacte) ; stop() hors des bornes (k = 0, 4, r = 0, 10001, k non entier, longueur 2)", {
  tous(list(debut = identical(graine_biais_lissage(1, 1), GRAINE_BIAIS_LISSAGE),
            fin = identical(graine_biais_lissage(3, 10000), GRAINE_BIAIS_LISSAGE + 29999L),
            loi2 = identical(graine_biais_lissage(2, 1), GRAINE_BIAIS_LISSAGE + 10000L),
            k0 = erreur(graine_biais_lissage(0, 1)), k4 = erreur(graine_biais_lissage(4, 1)),
            r0 = erreur(graine_biais_lissage(1, 0)), r10001 = erreur(graine_biais_lissage(1, 10001)),
            k_frac = erreur(graine_biais_lissage(1.5, 1)), long = erreur(graine_biais_lissage(1:2, 1))))
})

verifier("U2 lois : GM identical() \u00e0 table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120) ; PERKS, formule close contre integrate() de mu \u00e0 1e-10 en relatif (approximation num\u00e9rique), et limite psi -> infini sans objet ; QUAD, polyn\u00f4me exact (identical()) ; lisser_quadratique(q_QUAD, w, 1e4, 3, x)$g \u00e9gal \u00e0 q \u00e0 1e-12 en relatif (r\u00e9sultat exact, tol\u00e9rance d'arithm\u00e9tique)", {
  L <- lois_biais_lissage()
  x <- 0:120
  A <- 2e-4; B <- 2.5e-5; cc <- 1.1; psi <- 0.1
  mu <- function(t) A + B * cc^t / (1 + B * cc^t / psi)
  q_int <- vapply(x, function(a) -expm1(-stats::integrate(mu, a, a + 1, rel.tol = 1e-13, abs.tol = 0)$value), 0)
  xp <- AGES_PLAGE_BIAIS_LISSAGE
  q_quad <- L$QUAD$qx[match(xp, L$QUAD$age)]
  w <- (1 + (xp %% 7)) / mean(1 + (xp %% 7))
  g <- tablexp:::lisser_quadratique(q_quad, w, 1e4, 3, xp)$g
  tous(list(gm = identical(L$GM, tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)),
            perks_ages = identical(L$PERKS$age, x),
            perks = isTRUE(proche(L$PERKS$qx, q_int, rel = 1e-10, abs = 0)),
            quad = identical(L$QUAD$qx, 3e-4 + 1.6e-5 * (x - 20)^2),
            reproduction = isTRUE(proche(g, q_quad, rel = 1e-12, abs = 0)),
            classes = all(vapply(L, inherits, NA, "table_reference"))))
})

# Réplique (1, 1) calculée deux fois (U3) ; son contenu numérique n'est ni
# affiché ni comparé à une valeur.
REP_A <- replique_biais_lissage(1, 1)
REP_B <- replique_biais_lissage(1, 1)

verifier("U3 replique_biais_lissage(1, 1) : deux appels identical() (reproductibilit\u00e9) ; structure (5 plans de la loi GM, sur les 8 sc\u00e9narios des trois lois ; 2 sexes x 7 \u00e2ges par plan ; noms des champs) ; bool\u00e9ens de concordance tous TRUE", {
  t <- REP_A$tables; ce <- REP_A$cellules
  tous(list(reproductible = identical(REP_A, REP_B),
            scenarios = identical(nrow(SCENARIOS_BIAIS_LISSAGE), 8L) &&
              identical(t$scenario, SCENARIOS_BIAIS_LISSAGE$scenario[SCENARIOS_BIAIS_LISSAGE$loi == 1L]),
            champs = identical(names(REP_A), c("k", "r", "graine", "grille_complete", "tables", "cellules")),
            tables = identical(names(t), c("scenario", "r", "statut", "rang_F", "rang_H", "hors_F", "hors_H", "min_gq",
                                          "c_identique", "c_rang", "c_hors", "c_acceptee")),
            cellules = identical(names(ce), c("scenario", "r", "sexe", "age", "gq", "hq", "sd_asym")) &&
              identical(nrow(ce), 5L * 2L * 7L) &&
              identical(ce$age, rep(AGES_RESTITUES_BIAIS_LISSAGE, 10L)) &&
              identical(ce$sexe, rep(rep(SEXES_BIAIS_LISSAGE, each = 7L), 5L)),
            graine = identical(REP_A$graine, GRAINE_BIAIS_LISSAGE),
            grille = isTRUE(REP_A$grille_complete),
            concordance = all(unlist(t[c("c_identique", "c_rang", "c_hors", "c_acceptee")]))))
})

verifier("U4 T2 sur le jeu (1, 1) pour S1 : construire_table() avec l'\u00e9tape lissage et calculer_lissage() concordent (identical() des parametres et du resultat, ou m\u00eame motif et m\u00eame message)", {
  identical(unname(bout_en_bout_biais_lissage(1, 1, 1L)), TRUE)
})

# --- U5 : règle de lecture sur des résumés synthétiques ------------------------------
# Une ligne de T5a et une ligne de T5b (scénario sn, F, âge 20), valeurs par
# défaut sans signal, remplacées par `a` et `b`.
t5a_synth <- function(sn = "S1", a = list()) {
  d <- data.frame(scenario = sn, grille_incomplete = 0L, rang_deficient = 0L, n_autres = 0L, n = 100L, refus = 0L,
                  ic_inf = 0, ic_sup = 0.0362, n_acc = 100L, effondrement = 0L, eff_ic_inf = 0, eff_ic_sup = 0.0362,
                  stringsAsFactors = FALSE)
  for (nm in names(a)) d[[nm]] <- a[[nm]]
  d
}
t5b_synth <- function(sn = "S1", b = list()) {
  d <- data.frame(scenario = sn, sexe = "F", age = 20L, n = 100L, residu = 0, emc_residu = 0.01, m_all = 1, emc_all = 0.01,
                  n_acc = 60L, n_ref = 40L, m_acc = 1, med_acc = 1, med_acc_inf = 0.9, med_acc_sup = 1.1, med_all = 1,
                  med_inf = 0.9, med_sup = 1.1, ecart_acc_ref = 0, se_welch = 0.01, stringsAsFactors = FALSE)
  for (nm in names(b)) d[[nm]] <- b[[nm]]
  d
}
PREV_SYNTH <- data.frame(scenario = c("S1", "S7"), sexe = "F", age = 20L, hq_moyen = c(1.2, 1),
                         stringsAsFactors = FALSE)
CTRL_OK <- c(T1 = TRUE, T2 = TRUE, T3 = TRUE, T4 = TRUE)
lire1 <- function(regle, sn = "S1", a = list(), b = list(), controles = CTRL_OK) {
  l <- lire_biais_lissage(t5a_synth(sn, a), t5b_synth(sn, b), PREV_SYNTH, controles)
  l$verdict[l$regle == regle]
}
ZB <- stats::qnorm(1 - 0.05 / 64)
REMONTER <- " : \u00e0 remonter \u00e0 actuary avant docwriter"

verifier("U5 (L1) les quatre branches et leurs libell\u00e9s exacts : aucun refus (borne sup\u00e9rieure %.4f), minoritaire, majoritaire, non situ\u00e9e", {
  tous(list(aucun = identical(lire1("L1"), "aucun refus constat\u00e9 (borne sup\u00e9rieure de Clopper-Pearson 0.0362)"),
            minoritaire = identical(lire1("L1", a = list(refus = 10L, ic_inf = 0.05, ic_sup = 0.18)),
                                    "refus constat\u00e9, minoritaire"),
            majoritaire = identical(lire1("L1", a = list(refus = 90L, ic_inf = 0.82, ic_sup = 0.95)),
                                    "refus constat\u00e9, majoritaire"),
            non_situe = identical(lire1("L1", a = list(refus = 50L, ic_inf = 0.4, ic_sup = 0.6)),
                                  "refus constat\u00e9, proportion non situ\u00e9e par rapport \u00e0 1/2")))
})

verifier("U5 (L2) les trois branches \u00e0 z_B = qnorm(1 - 0,05 / 64) : 0 dans l'intervalle, intervalle > 0, intervalle < 0 ; borne juste au-dessus de 0 (residu = 1,01 z_B emc)", {
  tous(list(compatible = identical(lire1("L2", b = list(residu = ZB * 0.01 * 0.99)),
                                   "compatible avec le biais de lissage attendu"),
            positif = identical(lire1("L2", b = list(residu = ZB * 0.01 * 1.01)),
                                paste0("\u00e9cart au biais de lissage attendu constat\u00e9 (r\u00e9sidu positif)", REMONTER)),
            negatif = identical(lire1("L2", b = list(residu = -0.5)),
                                paste0("\u00e9cart au biais de lissage attendu constat\u00e9 (r\u00e9sidu n\u00e9gatif)", REMONTER))))
})

verifier("U5 (L3) signe et compl\u00e9ment : surestimation de m\u00eame signe que le biais attendu (hq_prevision 1,2), sous-estimation de signe contraire, signe non r\u00e9solu sans compl\u00e9ment ; t\u00e9moin S7 : biais attendu nul, sans signe puis avec signe constat\u00e9", {
  tous(list(meme = identical(lire1("L3", b = list(m_all = 1.5)),
                             "surestimation moyenne constat\u00e9e, de m\u00eame signe que le biais attendu"),
            contraire = identical(lire1("L3", b = list(m_all = 0.5)),
                                  paste0("sous-estimation moyenne constat\u00e9e, de signe contraire au biais attendu", REMONTER)),
            non_resolu = identical(lire1("L3", b = list(m_all = 1 + ZB * 0.01 * 0.99)),
                                   "signe non r\u00e9solu par la simulation (erreur Monte-Carlo)"),
            temoin = identical(lire1("L3", sn = "S7"),
                               "signe non r\u00e9solu par la simulation (erreur Monte-Carlo) ; biais attendu nul (r\u00e9sultat exact)"),
            temoin_signe = identical(lire1("L3", sn = "S7", b = list(m_all = 0.5)),
                                     paste0("sous-estimation moyenne constat\u00e9e ; biais attendu nul (r\u00e9sultat exact)",
                                            REMONTER))))
})

verifier("U5 (L4) non mesurable (n_acc < 2, n_ref < 2), sup\u00e9rieure, inf\u00e9rieure, non constat\u00e9 (une ligne mesurable : z = qnorm(0,975)) ; m_acc - m_all restitu\u00e9", {
  l <- lire_biais_lissage(t5a_synth(), t5b_synth(b = list(m_acc = 1.3, m_all = 1.1)), PREV_SYNTH, CTRL_OK)
  tous(list(acc = identical(lire1("L4", b = list(n_acc = 1L)),
                            "effet de s\u00e9lection non mesurable (moins de 2 tables accept\u00e9es ou refus\u00e9es)"),
            ref = identical(lire1("L4", b = list(n_ref = 1L)),
                            "effet de s\u00e9lection non mesurable (moins de 2 tables accept\u00e9es ou refus\u00e9es)"),
            superieure = identical(lire1("L4", b = list(ecart_acc_ref = 1.96 * 0.01 * 1.01)),
                                   "effet de s\u00e9lection constat\u00e9 : moyenne des tables accept\u00e9es sup\u00e9rieure \u00e0 celle des refus\u00e9es"),
            inferieure = identical(lire1("L4", b = list(ecart_acc_ref = -0.2)),
                                   "effet de s\u00e9lection constat\u00e9 : moyenne des tables accept\u00e9es inf\u00e9rieure \u00e0 celle des refus\u00e9es"),
            non_constate = identical(lire1("L4", b = list(ecart_acc_ref = 1.96 * 0.01 * 0.98)),
                                     "effet de s\u00e9lection non constat\u00e9"),
            ecart = isTRUE(proche(l$ecart_acc_all[l$regle == "L4"], 0.2, rel = 0, abs = 1e-12))))
})

verifier("U5 (L4) Bonferroni sur les m4 lignes mesurables : deux lignes mesurables, \u00e9cart \u00e0 2,1 se_welch, constat\u00e9 \u00e0 z = 1,96 et non constat\u00e9 \u00e0 z = qnorm(1 - 0,05 / 4)", {
  b2 <- rbind(t5b_synth(b = list(ecart_acc_ref = 0.021)), t5b_synth(b = list(age = 90L)))
  l <- lire_biais_lissage(t5a_synth(), b2, PREV_SYNTH, CTRL_OK)
  identical(l$verdict[l$regle == "L4" & l$age == 20L], "effet de s\u00e9lection non constat\u00e9") &&
    identical(lire1("L4", b = list(ecart_acc_ref = 0.021)),
              "effet de s\u00e9lection constat\u00e9 : moyenne des tables accept\u00e9es sup\u00e9rieure \u00e0 celle des refus\u00e9es")
})

verifier("U5 (L5) sans objet, aucune table effondr\u00e9e (borne sup\u00e9rieure %.4f), tables effondr\u00e9es (k sur n_acc [ic_inf ; ic_sup])", {
  tous(list(sans_objet = identical(lire1("L5", a = list(n_acc = 0L)), "sans objet (aucune table accept\u00e9e)"),
            aucune = identical(lire1("L5"),
                               "aucune table accept\u00e9e \u00e0 g < q/100 constat\u00e9e (borne sup\u00e9rieure de Clopper-Pearson 0.0362)"),
            constatees = identical(lire1("L5", a = list(effondrement = 3L, n_acc = 80L, eff_ic_inf = 0.0078, eff_ic_sup = 0.1057)),
                                   "tables accept\u00e9es \u00e0 g < q/100 constat\u00e9es : 3 sur 80 [0.0078 ; 0.1057]")))
})

verifier("U5 (L2, L3) moins de 2 ajustements calcul\u00e9s (n = 1, emc_residu et emc_all NA) : les deux verdicts non lisibles, sans intervalle ni compl\u00e9ment", {
  l <- lire_biais_lissage(t5a_synth(), t5b_synth(b = list(n = 1L, emc_residu = NA_real_, emc_all = NA_real_)), PREV_SYNTH,
                          CTRL_OK)
  v <- l[l$regle %in% c("L2", "L3"), ]
  tous(list(verdicts = identical(v$verdict, rep("non lisible (moins de 2 ajustements calcul\u00e9s)", 2L)),
            bornes = all(is.na(c(v$inf, v$sup)))))
})

verifier("U5 (L1) aucun jeu \u00e0 grille compl\u00e8te (n = 0) : non lisible, avant la branche k = 0", {
  identical(lire1("L1", a = list(n = 0L)), "non lisible (aucun jeu \u00e0 grille compl\u00e8te)")
})

verifier("U5 (L3) sc\u00e9nario non t\u00e9moin absent de la pr\u00e9vision (S2), signe constat\u00e9 : biais attendu non situ\u00e9", {
  identical(lire1("L3", sn = "S2", b = list(m_all = 1.5)),
            paste0("surestimation moyenne constat\u00e9e, biais attendu non situ\u00e9 (pr\u00e9vision absente ou \u00e9gale \u00e0 1)",
                   REMONTER))
})

verifier("U5 (L0) contr\u00f4le T2 en \u00e9chec : chaque ligne suspendue ; grille_incomplete, rang d\u00e9ficient et autres motifs : suffixe de d\u00e9compte sur chaque verdict du sc\u00e9nario", {
  l <- lire_biais_lissage(t5a_synth(), t5b_synth(), PREV_SYNTH, replace(CTRL_OK, "T2", FALSE))
  m <- lire_biais_lissage(t5a_synth(a = list(grille_incomplete = 2L, rang_deficient = 1L, n_autres = 3L)), t5b_synth(),
                          PREV_SYNTH, CTRL_OK)
  suffixe <- " ; \u00e0 remonter \u00e0 actuary (grille_incomplete = 2, rang_deficient = 1, autres_motifs = 3)"
  g <- lire_biais_lissage(t5a_synth(a = list(grille_incomplete = 1L)), t5b_synth(), PREV_SYNTH, CTRL_OK)
  tous(list(suspendue = identical(nrow(l), 5L) &&
              all(l$verdict == "lecture suspendue (contr\u00f4le T2 en \u00e9chec)"),
            suffixe = identical(nrow(m), 5L) && all(endsWith(m$verdict, suffixe)) &&
              identical(m$verdict[m$regle == "L2"], paste0("compatible avec le biais de lissage attendu", suffixe)),
            grille = identical(g$verdict[g$regle == "L1"],
                               paste0("aucun refus constat\u00e9 (borne sup\u00e9rieure de Clopper-Pearson 0.0362)",
                                      " ; \u00e0 remonter \u00e0 actuary (grille_incomplete = 1)")),
            ordre = identical(m$regle, c("L1", "L2", "L3", "L4", "L5"))))
})

# --- U6 : résumés sur une petite entrée écrite à la main ------------------------------
# Scénario S1, dix répliques : 1 à 6 produites, 7 et 8 refusées
# (taux_hors_domaine), 9 refusée (autre motif), 10 à grille incomplète ;
# cellules S1, F, âge 20 pour les répliques 1 à 9.
U6_TABLES <- data.frame(
  scenario = "S1", r = 1:10,
  statut = c(rep("acceptee", 6L), rep("lissage_taux_hors_domaine", 2L), "lissage_autre", "grille_incomplete"),
  rang_F = c(rep(71L, 9L), NA), rang_H = c(rep(71L, 8L), 70L, NA),
  hors_F = c(rep(FALSE, 6L), TRUE, TRUE, FALSE, NA), hors_H = c(rep(FALSE, 7L), TRUE, NA, NA),
  min_gq = c(0.5, 0.005, 0.8, 0.9, 0.7, 0.6, 0.4, 0.3, NA, NA), stringsAsFactors = FALSE)
U6_GQ <- c(1.2, 0.9, 1.5, 1.1, 0.8, 1.3, 2.0, -0.5, 1.7)
U6_HQ <- c(1.1, 1.0, 1.2, 1.1, 1.0, 1.15, 1.3, 1.05, 1.2)
U6_CELLULES <- data.frame(scenario = "S1", r = 1:9, sexe = "F", age = 20L, gq = U6_GQ, hq = U6_HQ,
                          sd_asym = rep(0.4, 9L), stringsAsFactors = FALSE)
U6 <- resumer_biais_lissage(U6_TABLES, U6_CELLULES, data.frame(scenario = "S1", sexe = "F", age = 20L, hq_moyen = 1.12))
# Clopper-Pearson par ses formules closes (bêta) ; écart-type par la somme des carrés.
cp_main <- function(k, n) c(if (k == 0) 0 else stats::qbeta(0.025, k, n - k + 1), if (k == n) 1 else stats::qbeta(0.975, k + 1, n - k))
et_main <- function(x) sqrt(sum((x - sum(x) / length(x))^2) / (length(x) - 1))

verifier("U6 T5a : R = 10, grille_incomplete = 1, n = 9, refus = 3 (2 taux_hors_domaine, 1 autre motif nomm\u00e9), rang d\u00e9ficient 1, segments hors domaine F 2/9, H 1/8, deux 1/8, n_acc = 6, effondrement 1/6 ; Clopper-Pearson \u00e9gal \u00e0 la formule close par qbeta() \u00e0 1e-10", {
  a <- U6$t5a
  tous(list(decomptes = identical(c(a$R, a$grille_incomplete, a$n, a$refus, a$n_hors_domaine, a$n_rang_deficient, a$n_autres,
                                    a$rang_deficient, a$hors_F, a$n_F, a$hors_H, a$n_H, a$hors_FH, a$n_FH, a$n_acc,
                                    a$effondrement),
                                  c(10L, 1L, 9L, 3L, 2L, 0L, 1L, 1L, 2L, 9L, 1L, 8L, 1L, 8L, 6L, 1L)),
            autres = identical(a$autres_motifs, "lissage_autre = 1"),
            frequence = isTRUE(proche(a$freq_refus, 3 / 9, rel = 0, abs = 1e-15)),
            cp_refus = isTRUE(proche(c(a$ic_inf, a$ic_sup), cp_main(3, 9), rel = 0, abs = 1e-10)),
            cp_F = isTRUE(proche(c(a$hors_F_inf, a$hors_F_sup), cp_main(2, 9), rel = 0, abs = 1e-10)),
            cp_eff = isTRUE(proche(c(a$eff_ic_inf, a$eff_ic_sup), cp_main(1, 6), rel = 0, abs = 1e-10))))
})

verifier("U6 T5b : moyennes, sd / sqrt(n) (somme des carr\u00e9s), m\u00e9diane et intervalle par statistiques d'ordre (n = 9 : l = 2, [x(2) ; x(8)] = [0,8 ; 1,7] ; accept\u00e9es n = 6 : l = 1, [0,8 ; 1,5], m\u00e9diane 1,15), r\u00e9sidu, Welch sqrt(s_a^2 / 6 + s_r^2 / 3) ; hq_prevision lu dans la pr\u00e9vision", {
  b <- U6$t5b
  acc <- U6_GQ[1:6]; ref <- U6_GQ[7:9]
  tous(list(n = identical(c(b$n, b$n_acc, b$n_ref), c(9L, 6L, 3L)),
            m_all = isTRUE(proche(b$m_all, sum(U6_GQ) / 9, rel = 0, abs = 1e-14)),
            emc_all = isTRUE(proche(b$emc_all, et_main(U6_GQ) / 3, rel = 0, abs = 1e-14)),
            mediane = isTRUE(proche(c(b$med_all, b$med_inf, b$med_sup), c(1.2, 0.8, 1.7), rel = 0, abs = 1e-15)),
            mediane_acc = isTRUE(proche(c(b$med_acc, b$med_acc_inf, b$med_acc_sup), c(1.15, 0.8, 1.5), rel = 0, abs = 1e-15)),
            residu = isTRUE(proche(c(b$residu, b$emc_residu), c(sum(U6_GQ - U6_HQ) / 9, et_main(U6_GQ - U6_HQ) / 3), rel = 0,
                                   abs = 1e-14)),
            acc_ref = isTRUE(proche(c(b$m_acc, b$emc_acc, b$m_ref, b$emc_ref),
                                    c(sum(acc) / 6, et_main(acc) / sqrt(6), sum(ref) / 3, et_main(ref) / sqrt(3)), rel = 0,
                                    abs = 1e-14)),
            welch = isTRUE(proche(c(b$ecart_acc_ref, b$se_welch),
                                  c(sum(acc) / 6 - sum(ref) / 3, sqrt(et_main(acc)^2 / 6 + et_main(ref)^2 / 3)), rel = 0,
                                  abs = 1e-14)),
            hq = isTRUE(proche(c(b$hq_moyen, b$hq_sd, b$sd_asym, b$hq_prevision), c(sum(U6_HQ) / 9, et_main(U6_HQ), 0.4, 1.12),
                               rel = 0, abs = 1e-14))))
})
