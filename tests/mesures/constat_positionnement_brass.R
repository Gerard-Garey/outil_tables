# -----------------------------------------------------------------------------
#  tests/mesures/constat_positionnement_brass.R : constat de simulation hors
#  CI de l'étape `positionnement`, méthode 2 (modèle relationnel de Brass,
#  maximum de vraisemblance de Poisson sur E^c ; issue #588, critère 6 ;
#  décision D12 (a), M1059 ; étape (S) de B65, PR #587 ;
#  docs/feuille-de-route.md, § 1.68) : biais des paramètres et des taux
#  ajustés, couverture des bornes de Wald à base modeste, maximum de
#  vraisemblance comparé au critère L1 de la note II1291-12 v1.7, § 3.2.
#
#  Hors des batteries : aucun seuil, verifier() ne contrôle que l'exécution.
#  Statut de chaque grandeur : constat de simulation. Son erreur de
#  Monte-Carlo (nombre R de jeux) est restituée à part : sqrt(p (1 - p) / R)
#  pour un taux, sd / sqrt(R) pour un biais, sd(e^2) / (2 RMSE sqrt(R)) pour
#  une RMSE ; pour un rapport (sd empirique / erreur type moyenne, RMSE L1 /
#  RMSE ML, apparié), écart-type des fonctions d'influence de la méthode
#  delta divisé par sqrt(R) (et_mc_rapport(), sans tirage) ; elle ne se
#  confond pas avec l'erreur
#  d'estimation de chaque jeu (exposition et décès par niveau, résumés à
#  part, et erreurs types restituées par le moteur).
#
#  Loi vraie (même loi que la référence réaliste de
#  tests/unitaires/test_positionnement_brass.R) : logit q_x = alpha + beta
#  logit q~_x, (alpha, beta) = (-0,3 ; 0,95), q~ = TD 88-90 embarquée
#  (table_embarquee()), plage d'âges 30 à 90, sans segmentation.
#
#  Jeux. Profil d'exposition E_x : exposition centrale, aux âges de la plage,
#  d'une construction (construire_table(), convention plus_fine retenue
#  dernier_anniversaire) d'un portefeuille simulé sous la loi vraie
#  (simuler_portefeuille(), graine GRAINE_PORTEFEUILLE, rachat constant 5 %).
#  Pour chaque niveau N de décès attendus, E_x est multiplié par
#  N / somme(E_x mu_x), mu_x = ln(1 + e^eta_x) la force de la loi vraie, puis
#  chaque jeu tire D_x ~ Poisson(E_x mu_x), indépendants, sous la graine
#  locale du package (tablexp:::sous_graine(), générateur
#  tablexp:::GENERATEUR) ; l'exposition est fixe d'un jeu à l'autre (modèle
#  de Poisson de la méthode, conditionnel à E^c). Chaque jeu est ajusté par
#  tablexp:::calculer_positionnement(), la fonction d'étape que
#  construire_table() appelle ; le script vérifie d'abord, sur le
#  portefeuille, que cet appel direct rend un `resultat` identical() à
#  celui de construire_table(), sur la table d'exposition entière puis sur
#  le data.frame réduit à la plage (age, evenements, exposition_centrale),
#  forme que reçoivent les jeux (sinon il sort en échec).
#
#  Critère L1 (note II1291-12 v1.7, docs/sources/II1291-12_v1.7.pdf, § 3.2,
#  p. 5/13 ; écart documenté au sens de M80, non repris par le moteur,
#  M1049) : min sur (alpha, beta) de somme_x |E_x (q^_x - expit(alpha +
#  beta logit q~_x))|. La note définit q^_x = D_x / E_x (estimateur de
#  Hoem, § 2.2, p. 2/13) et E_x = somme des temps d'observation tau_i
#  (§ 2.3, p. 3/13), que l'outil lit comme l'exposition centrale E^c
#  (lecture, M1136). Deux variantes :
#    - littérale : q^_x = D_x / E^c_x, critère de la note ;
#    - favorable : q^_x = 1 - exp(-D_x / E^c_x), même modèle mais q^ cohérent
#      avec la force constante du moteur (non tirée de la note).
#  Chacune : stats::optim (Nelder-Mead, reltol L1_RELTOL, maxit L1_MAXIT)
#  depuis deux départs, (0, 1) et le maximum de vraisemblance du jeu ;
#  retenu : le critère le plus bas ; écart entre les deux départs restitué
#  (dépendance au départ). Aucun tirage : les jeux sont ceux du passage
#  consigné (graines et ordre des tirages inchangés).
#
#  Fin de sortie : nombre de proportions testées (lignes de taux à cible),
#  nombre de sorties « hors » de l'intervalle cible ± 3 e.t., et nombre
#  attendu sous la cible nominale, somme exacte des probabilités
#  binomiales Bin(R, cible) de sortir de l'intervalle (même règle que le
#  verdict).
#
#  Graines : portefeuille GRAINE_PORTEFEUILLE ; jeu r du niveau N sous
#  GRAINE_JEUX + 10000 (k - 1) + r, k = rang de N dans NIVEAUX_DEFAUT (400,
#  4 000, 40 000 ; un niveau hors de cette liste est refusé), R < 10000 : un
#  sous-ensemble de niveaux rejoue les jeux du passage par défaut. Graines
#  réservées à ce script : 22311301 et la plage 22320000 à 22349999
#  (tests/controles/graines_admises.csv).
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_positionnement_brass.R [cle=valeur ...]
#  Clés : jeux (R, défaut 1000), niveaux (décès attendus, défaut
#  400,4000,40000), plage (défaut 30,90), ages (âges suivis, défaut
#  30,35,60,85,90).
#  Durée mesurée (17/12/2026, conteneur de la session, un cœur, R 4.3.3) :
#  environ 0,005 à 0,010 s par jeu selon la charge (critère L1 compris) ;
#  R = 1000 : environ 22 s de jeux (deux variantes du critère L1, mesure
#  de l'audit du 17/12/2026), 28 à 35 s au total avec l'installation.
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
cat(R.version.string, "\n")
if (!isTRUE(l10n_info()[["UTF-8"]])) {
  verifier("locale UTF-8 requise (l10n_info()[[\"UTF-8\"]])", FALSE)
  bilan()
}
installer_tablexp(RACINE)

# --- paramètres ----------------------------------------------------------------
ARGS <- commandArgs(trailingOnly = TRUE)
argument <- function(cle, defaut) {
  a <- grep(paste0("^", cle, "="), ARGS, value = TRUE)
  if (length(a)) sub("^[^=]*=", "", a[length(a)]) else defaut
}
nombres <- function(s) as.numeric(strsplit(s, ",", fixed = TRUE)[[1L]])
R_JEUX <- as.integer(argument("jeux", "1000"))
NIVEAUX <- nombres(argument("niveaux", "400,4000,40000"))
PLAGE <- nombres(argument("plage", "30,90"))
AGES_SUIVIS <- nombres(argument("ages", "30,35,60,85,90"))
NIVEAU <- 0.95
VRAI <- c(alpha = -0.3, beta = 0.95)
L1_RELTOL <- 1e-12
L1_MAXIT <- 5000L
ECART_DEPARTS <- 1e-4
GRAINE_PORTEFEUILLE <- 22311301L
GRAINE_JEUX <- 22320000L
NIVEAUX_DEFAUT <- c(400, 4000, 40000)
if (anyNA(match(NIVEAUX, NIVEAUX_DEFAUT)) || anyDuplicated(NIVEAUX))
  stop(sprintf("niveaux : sous-ensemble sans doublon de %s exigé (graines indexées sur cette liste).",
               paste(NIVEAUX_DEFAUT, collapse = ", ")), call. = FALSE)
stopifnot(R_JEUX >= 1L, R_JEUX < 10000L, length(PLAGE) == 2L,
          all(AGES_SUIVIS >= PLAGE[1L] & AGES_SUIVIS <= PLAGE[2L]))

D <- as.Date
PER <- list(debut = D("2015-01-01"), fin = D("2024-12-31"))
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
           date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
TD <- table_embarquee("TD 88-90")
AGES <- PLAGE[1L]:PLAGE[2L]
q_ref <- TD$qx[match(AGES, TD$age)]
eta_vrai <- VRAI[["alpha"]] + VRAI[["beta"]] * stats::qlogis(q_ref)
q_vrai <- stats::plogis(eta_vrai)
mu_vrai <- pmax(eta_vrai, 0) + log1p(exp(-abs(eta_vrai)))
LOI_VRAIE <- table_reference(data.frame(age = TD$age, sexe = TD$sexe,
                                        qx = stats::plogis(VRAI[["alpha"]] + VRAI[["beta"]] * stats::qlogis(TD$qx)),
                                        stringsAsFactors = FALSE),
                             "Brass sur TD 88-90", "importee",
                             "tests/mesures/constat_positionnement_brass.R : alpha = -0,3, beta = 0,95")

# --- profil d'exposition et concordance de l'appel direct -----------------------
plan_pf <- list(transition = list(depart = "vivant", arrivee = "deces"), periode = PER, delai_declaration = 0,
                segmentation = character(0),
                validite_usage = list(date_certification = as.Date(character(0)),
                                      echeance_validite = as.Date(character(0)), usage_declare = character(0)),
                etapes = list(donnees = list(exclusions = character(0)),
                              exposition = list(convention = "plus_fine", par_annee = FALSE),
                              positionnement = list(methode = "brass", table_reference = "td", plage_ages = PLAGE,
                                                    niveau = NIVEAU)))
ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
PF <- list(mode = "uniforme", n = 20000, proportion_hommes = 0.5, age_min = 25, age_max = 80,
           origine = D("2005-01-01"))
LOI_PF <- list(deces = list(table = LOI_VRAIE, facteurs = c(H = 1, F = 1)),
               rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
s_pf <- simuler_portefeuille(LOI_PF, PF, PER, GRAINE_PORTEFEUILLE)
x_pf <- construire_table(s_pf, ROLES, plan_pf, tables_reference = list(td = TD))
expo_pf <- x_pf$etapes$exposition$resultat$exposition
CONVENTION <- x_pf$etapes$exposition$parametres$convention$retenue
ETAT_DE <- x_pf$plan$transition$etat_de
if (is.null(ETAT_DE)) ETAT_DE <- "tete"
ajuster <- function(expo)
  tablexp:::calculer_positionnement(expo, segmentation = character(0), par_annee = FALSE, convention = CONVENTION,
                                    table = TD, table_reference = "td", methode = "brass", plage_ages = PLAGE,
                                    niveau = NIVEAU, etat_de = ETAT_DE)
CONCORDANCE <- identical(ajuster(expo_pf)$resultat, x_pf$etapes$positionnement$resultat)
verifier("appel direct de calculer_positionnement() sur l'exposition du portefeuille : resultat identical() à celui de construire_table()",
         CONCORDANCE)
if (!CONCORDANCE) bilan()
E_profil <- expo_pf$exposition_centrale[match(AGES, expo_pf$age)]
if (anyNA(E_profil) || any(E_profil <= 0)) {
  verifier("profil d'exposition positif à chaque âge de la plage", FALSE)
  bilan()
}
# Même contrôle sur la forme que reçoivent les jeux : data.frame réduit à la
# plage (age, evenements entiers, exposition_centrale).
CONCORDANCE_REDUITE <- identical(
  ajuster(data.frame(age = AGES, evenements = as.integer(expo_pf$evenements[match(AGES, expo_pf$age)]),
                     exposition_centrale = E_profil))$resultat,
  x_pf$etapes$positionnement$resultat)
verifier("appel direct sur le data.frame réduit à la plage (forme des jeux) : resultat identical() à celui de construire_table()",
         CONCORDANCE_REDUITE)
if (!CONCORDANCE_REDUITE) bilan()

# --- un jeu ----------------------------------------------------------------------
critere_l1 <- function(par, E, qh, lq) sum(abs(E * (qh - stats::plogis(par[1L] + par[2L] * lq))))
lq <- stats::qlogis(q_ref)
iA <- match(AGES_SUIVIS, AGES)
un_jeu <- function(k, r, E) {
  d <- tablexp:::sous_graine(GRAINE_JEUX + 10000L * (k - 1L) + r, stats::rpois(length(E), E * mu_vrai))
  expo <- data.frame(age = AGES, evenements = as.integer(d), exposition_centrale = E)
  res <- ajuster(expo)$resultat
  co <- res$coefficients
  tp <- res$table_positionnee
  # Variante favorable (q^ = 1 - exp(-D / E^c)) puis littérale (q^ = D / E^c).
  ajuster_l1 <- function(qh) {
    l1 <- lapply(list(c(0, 1), co$estimation), function(p0)
      stats::optim(p0, critere_l1, E = E, qh = qh, lq = lq, method = "Nelder-Mead",
                   control = list(reltol = L1_RELTOL, maxit = L1_MAXIT)))
    b <- which.min(vapply(l1, `[[`, 0, "value"))
    c(alpha = l1[[b]]$par[1L], beta = l1[[b]]$par[2L],
      setNames(stats::plogis(l1[[b]]$par[1L] + l1[[b]]$par[2L] * lq[iA]), paste0("q_", AGES_SUIVIS)),
      convergence = max(l1[[1L]]$convergence, l1[[2L]]$convergence),
      ecart_departs = max(abs(l1[[1L]]$par - l1[[2L]]$par)))
  }
  fav <- ajuster_l1(-expm1(-d / E))
  lit <- ajuster_l1(d / E)
  c(O = sum(d), alpha = co$estimation[1L], beta = co$estimation[2L], se_alpha = co$erreur_type[1L],
    se_beta = co$erreur_type[2L], iterations = res$ajustement$iterations,
    setNames(tp$qx[iA], paste0("q_", AGES_SUIVIS)),
    setNames(tp$borne_inf_asymptotique[iA], paste0("inf_", AGES_SUIVIS)),
    setNames(tp$borne_sup_asymptotique[iA], paste0("sup_", AGES_SUIVIS)),
    setNames(fav, paste0("l1_", names(fav))), setNames(lit, paste0("l1l_", names(lit))))
}

# --- présentation ------------------------------------------------------------------
# Ligne de taux ; chaque ligne à cible est comptée dans BILAN_TAUX (sortie
# « hors » ou non, probabilité exacte de sortie sous Bin(R, cible), même
# règle |x / R - cible| > 3 e.t. que le verdict).
BILAN_TAUX <- new.env(); BILAN_TAUX$n <- 0L; BILAN_TAUX$hors <- 0L; BILAN_TAUX$attendu <- 0
ligne_taux <- function(mesure, p0, succes) {
  R <- length(succes); p <- mean(succes); e0 <- sqrt(p0 * (1 - p0) / R)
  hors <- !(abs(p - p0) <= 3 * e0)
  x <- 0:R
  BILAN_TAUX$n <- BILAN_TAUX$n + 1L
  BILAN_TAUX$hors <- BILAN_TAUX$hors + hors
  BILAN_TAUX$attendu <- BILAN_TAUX$attendu + sum(stats::dbinom(x, R, p0)[!(abs(x / R - p0) <= 3 * e0)])
  data.frame(mesure = mesure, cible = p0, R = R, taux = round(p, 4), et_nominale = round(e0, 4),
             intervalle = sprintf("[%.4f ; %.4f]", p0 - 3 * e0, p0 + 3 * e0),
             verdict = if (!hors) "dans l'intervalle" else if (p > p0) "hors (au-dessus)" else "hors (au-dessous)",
             stringsAsFactors = FALSE)
}
ligne_biais <- function(grandeur, vrai, est, se = NULL) {
  R <- length(est)
  data.frame(grandeur = grandeur, vraie = signif(vrai, 6), moyenne = signif(mean(est), 6),
             biais = signif(mean(est) - vrai, 4), biais_relatif = signif(mean(est) / vrai - 1, 4),
             et_mc_biais = signif(sd(est) / sqrt(R), 3), sd_empirique = signif(sd(est), 4),
             et_moyenne_moteur = if (is.null(se)) NA else signif(mean(se), 4),
             rapport_sd_et = if (is.null(se)) NA else signif(sd(est) / mean(se), 4),
             et_mc_rapport = if (is.null(se)) NA
                             else signif(et_mc_rapport(sd(est), influence_sd(est), mean(se), se - mean(se)), 3),
             et_mc_sd = signif(sd(est) / sqrt(2 * (R - 1)), 3), stringsAsFactors = FALSE)
}
# Erreur Monte-Carlo d'un rapport u / v de deux grandeurs estimées sur les
# mêmes R jeux (appariées), par la méthode delta : fonctions d'influence iu
# et iv (une valeur par jeu), rapport r, e.t. = sd(r (iu / u - iv / v)) /
# sqrt(R). Influence d'un écart-type s de x : ((x - mean x)^2 - s^2) / (2 s) ;
# d'une moyenne m de y : y - m ; d'une RMSE A de e : (e^2 - A^2) / (2 A).
et_mc_rapport <- function(u, iu, v, iv) (u / v) * sd(iu / u - iv / v) / sqrt(length(iu))
influence_sd <- function(x) { s <- sd(x); ((x - mean(x))^2 - s^2) / (2 * s) }
influence_rmse <- function(e) { A <- sqrt(mean(e^2)); (e^2 - A^2) / (2 * A) }
rmse <- function(e) { r <- sqrt(mean(e^2)); c(rmse = r, et_mc = sd(e^2) / (2 * r * sqrt(length(e)))) }
ligne_l1 <- function(grandeur, vrai, ml, l1, relatif) {
  em <- (ml - vrai) / if (relatif) vrai else 1
  el <- (l1 - vrai) / if (relatif) vrai else 1
  a <- rmse(em); b <- rmse(el); R <- length(ml); pm <- mean(abs(em) < abs(el))
  data.frame(grandeur = grandeur, echelle = if (relatif) "relative" else "absolue",
             biais_ml = signif(mean(em), 4), biais_l1 = signif(mean(el), 4),
             et_mc_biais_l1 = signif(sd(el) / sqrt(R), 3),
             rmse_ml = signif(a[["rmse"]], 4), et_mc_ml = signif(a[["et_mc"]], 3),
             rmse_l1 = signif(b[["rmse"]], 4), et_mc_l1 = signif(b[["et_mc"]], 3),
             rapport_l1_ml = signif(b[["rmse"]] / a[["rmse"]], 4),
             et_mc_rapport = signif(et_mc_rapport(b[["rmse"]], influence_rmse(el), a[["rmse"]], influence_rmse(em)), 3),
             part_ml_plus_proche = round(pm, 4), et_mc_part = round(sqrt(pm * (1 - pm) / R), 4),
             stringsAsFactors = FALSE)
}
imprimer <- function(df) { o <- options(width = 250); on.exit(options(o)); print(df, row.names = FALSE, right = FALSE) }
resume <- function(v) sprintf("moyenne %.4g, min %.4g, max %.4g", mean(v), min(v), max(v))

# --- exécution -----------------------------------------------------------------------
proc <- if (file.exists("/proc/cpuinfo")) sub("^.*:\\s*", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]) else NA
nproc <- suppressWarnings(tryCatch(system2("nproc", stdout = TRUE), error = function(e) NA_character_))
cat(sprintf("Plateforme : %s ; %s ; processeur %s ; cœurs disponibles (nproc) %s, détectés (detectCores) %d ; BLAS %s ; calcul séquentiel\n",
            R.version.string, R.version$platform, proc, nproc[1L], parallel::detectCores(), extSoftVersion()[["BLAS"]]))
cat(sprintf("Paramètres : R = %d jeux par niveau, niveaux (décès attendus) %s, plage %d-%d, âges suivis %s, niveau %.2f, loi vraie alpha = %g, beta = %g, référence TD 88-90\n",
            R_JEUX, paste(NIVEAUX, collapse = ", "), PLAGE[1L], PLAGE[2L], paste(AGES_SUIVIS, collapse = ", "),
            NIVEAU, VRAI[["alpha"]], VRAI[["beta"]]))
cat(sprintf("Critère L1 : Nelder-Mead, reltol %g, maxit %d, départs (0, 1) et maximum de vraisemblance ; écart entre départs signalé au-delà de %g\n",
            L1_RELTOL, L1_MAXIT, ECART_DEPARTS))
cat(sprintf("Graines : portefeuille %d (%d têtes, %d décès sur la plage) ; jeu r du niveau N sous %d + 10000 (k - 1) + r, k = rang de N dans 400, 4000, 40000 ; générateur %s\n",
            GRAINE_PORTEFEUILLE, as.integer(PF$n), sum(expo_pf$evenements[expo_pf$age %in% AGES]), GRAINE_JEUX,
            paste(tablexp:::GENERATEUR, collapse = " / ")))
t_debut <- proc.time()[["elapsed"]]

for (N in NIVEAUX) {
  k <- match(N, NIVEAUX_DEFAUT)
  E <- E_profil * N / sum(E_profil * mu_vrai)
  cat(sprintf("\n=== Niveau %d : %g décès attendus sur la plage (exposition centrale totale %.6g années) ===\n",
              k, N, sum(E)))
  t0 <- proc.time()[["elapsed"]]
  jeux <- vector("list", R_JEUX); refus <- character(0); erreurs <- character(0)
  for (r in seq_len(R_JEUX)) {
    jeux[[r]] <- tryCatch(un_jeu(k, r, E),
                          refus_tablexp = function(e) { refus <<- c(refus, sprintf("jeu %d : %s", r, e$motif)); NULL },
                          error = function(e) { erreurs <<- c(erreurs, sprintf("jeu %d : %s", r, conditionMessage(e))); NULL })
    if (r == 1L) cat(sprintf("Premier jeu : %.3f s\n", proc.time()[["elapsed"]] - t0))
  }
  duree <- proc.time()[["elapsed"]] - t0
  ok <- !vapply(jeux, is.null, NA)
  cat(sprintf("Durée : %.1f s (%.4f s par jeu) ; jeux refusés par le moteur : %d ; jeux en erreur : %d\n",
              duree, duree / R_JEUX, length(refus), length(erreurs)))
  if (length(refus)) print(table(sub("^jeu [0-9]+ : ", "", refus)))
  if (length(erreurs)) cat(paste("  erreur :", utils::head(erreurs, 5L)), sep = "\n")
  if (sum(ok) < 2L) {
    verifier(sprintf("niveau %d : au moins deux jeux exécutés", k), FALSE)
    next
  }
  m <- do.call(rbind, jeux[ok])
  Rk <- nrow(m)
  cat(sprintf("Erreur d'estimation (par jeu) : décès observés O %s ; itérations du solveur %s\n",
              resume(m[, "O"]), resume(m[, "iterations"])))

  cat(sprintf("\nBiais et dispersion (maximum de vraisemblance, R = %d jeux exécutés ; et_mc_biais = sd / sqrt(R) ; rapport_sd_et = sd empirique / moyenne des erreurs types du moteur, et_mc_rapport par la méthode delta, et_mc_sd = sd / sqrt(2 (R - 1))) :\n", Rk))
  b <- list(ligne_biais("alpha", VRAI[["alpha"]], m[, "alpha"], m[, "se_alpha"]),
            ligne_biais("beta", VRAI[["beta"]], m[, "beta"], m[, "se_beta"]))
  for (j in seq_along(AGES_SUIVIS))
    b[[length(b) + 1L]] <- ligne_biais(sprintf("q_%d", AGES_SUIVIS[j]), q_vrai[iA[j]], m[, paste0("q_", AGES_SUIVIS[j])])
  imprimer(do.call(rbind, b))

  z <- stats::qnorm((1 - NIVEAU) / 2, lower.tail = FALSE)
  lignes <- list()
  for (p in c("alpha", "beta")) {
    inf <- m[, p] - z * m[, paste0("se_", p)]; sup <- m[, p] + z * m[, paste0("se_", p)]
    lignes[[length(lignes) + 1L]] <- ligne_taux(sprintf("couverture de Wald de %s", p), NIVEAU,
                                                inf <= VRAI[[p]] & VRAI[[p]] <= sup)
  }
  for (j in seq_along(AGES_SUIVIS)) {
    a <- AGES_SUIVIS[j]; qv <- q_vrai[iA[j]]
    inf <- m[, paste0("inf_", a)]; sup <- m[, paste0("sup_", a)]
    lignes[[length(lignes) + 1L]] <- ligne_taux(sprintf("couverture de Wald de q_%d (bornes de la table positionnée)", a),
                                                NIVEAU, inf <= qv & qv <= sup)
    lignes[[length(lignes) + 1L]] <- ligne_taux(sprintf("  dont q vrai sous la borne inférieure, âge %d", a),
                                                (1 - NIVEAU) / 2, qv < inf)
    lignes[[length(lignes) + 1L]] <- ligne_taux(sprintf("  dont q vrai au-dessus de la borne supérieure, âge %d", a),
                                                (1 - NIVEAU) / 2, qv > sup)
  }
  cat("\nCouvertures (constats de simulation ; e.t. nominale = sqrt(cible (1 - cible) / R), intervalle = cible ± 3 e.t.) :\n")
  imprimer(do.call(rbind, lignes))

  for (v in c("l1", "l1l")) {
    cat(sprintf("\nMaximum de vraisemblance (ML) contre critère L1 de la note, variante %s (erreur = estimation - vraie ; relative pour q ; et_mc_biais_l1 = sd / sqrt(R) ; part_ml_plus_proche = part des jeux où |erreur ML| < |erreur L1| ; et_mc_rapport : erreur Monte-Carlo de rapport_l1_ml, méthode delta appariée) ; L1 : code de convergence de optim() non nul pour au moins un des deux départs dans %d jeu(x), écart entre départs > %g dans %d jeu(x) (max %.3g) :\n",
                if (v == "l1") "favorable (q^ = 1 - exp(-D / E^c))" else "littérale (q^ = D / E^c, note § 2.2 et § 3.2)",
                sum(m[, paste0(v, "_convergence")] != 0), ECART_DEPARTS,
                sum(m[, paste0(v, "_ecart_departs")] > ECART_DEPARTS), max(m[, paste0(v, "_ecart_departs")])))
    l <- list(ligne_l1("alpha", VRAI[["alpha"]], m[, "alpha"], m[, paste0(v, "_alpha")], FALSE),
              ligne_l1("beta", VRAI[["beta"]], m[, "beta"], m[, paste0(v, "_beta")], FALSE))
    for (j in seq_along(AGES_SUIVIS)) {
      a <- AGES_SUIVIS[j]
      l[[length(l) + 1L]] <- ligne_l1(sprintf("q_%d", a), q_vrai[iA[j]], m[, paste0("q_", a)],
                                      m[, paste0(v, "_q_", a)], TRUE)
    }
    imprimer(do.call(rbind, l))
  }
  verifier(sprintf("niveau %d : %d jeux exécutés", k, Rk), Rk > 0L)
}

cat(sprintf("\nProportions testées (lignes de taux à cible, tous niveaux) : %d ; sorties « hors » de cible ± 3 e.t. : %d ; nombre attendu sous la cible nominale (somme exacte des probabilités binomiales de sortie) : %.3f\n",
            BILAN_TAUX$n, BILAN_TAUX$hors, BILAN_TAUX$attendu))
cat(sprintf("\nDurée totale des jeux : %.1f s\n", proc.time()[["elapsed"]] - t_debut))
bilan()
