# -----------------------------------------------------------------------------
#  tests/mesures/constat_positionnement_glm_reference.R : constat de
#  simulation hors CI de l'étape `positionnement`, méthode 3 (GLM de Poisson
#  avec référence, lien log, décalage ln E^c, ln mu = beta0 + beta1 z +
#  beta2 x, z = ln mu~ ; issue #589, critère 6 ; décision D12 (a), M1059 ;
#  étape (S) de B65, PR #587 ; docs/feuille-de-route.md, § 1.68).
#  Spécification d'actuary-approfondi rapportée au corps de la PR #587 :
#  construction de référence TD 88-90 ; trois niveaux d'environ 400, 4 000
#  et 40 000 décès ; lois H0 (sous-modèle de la méthode 1) et H1 (mu / mu~
#  variant d'au moins 30 % sur la plage) ; R >= 1 000 ; biais, écart-type
#  empirique contre erreurs types, couverture de Wald aux âges 35, 60, 85 et
#  aux bornes de la plage, niveau et puissance du rapport de vraisemblance 1
#  contre 3, CV de q^ ; stabilité des valeurs ajustées dans la plage
#  (statut « coefficients instables, valeurs ajustées stables dans la
#  plage », constat de simulation).
#
#  Hors des batteries : aucun seuil, verifier() ne contrôle que l'exécution.
#  Fin de sortie : nombre de proportions testées (lignes de taux à cible),
#  nombre de sorties « hors » de l'intervalle cible ± 3 e.t., et nombre
#  attendu sous la cible nominale, somme exacte des probabilités
#  binomiales Bin(R, cible) de sortir de l'intervalle (même règle que le
#  verdict).
#  Statut de chaque grandeur : constat de simulation. Son erreur de
#  Monte-Carlo (nombre R de jeux) est restituée à part : sqrt(p (1 - p) / R)
#  pour un taux, sd / sqrt(R) pour un biais ou une moyenne, sd / sqrt(2 (R -
#  1)) pour un écart-type (et CV / sqrt(2 (R - 1)) pour un CV, approximation
#  normale) ; pour le rapport sd empirique / erreur type moyenne,
#  écart-type des fonctions d'influence de la méthode delta divisé par
#  sqrt(R) (et_mc_rapport(), sans tirage) ; pour la variance de la
#  statistique du rapport de vraisemblance, sd((x - moyenne)^2 - s^2) /
#  sqrt(R) (fonction d'influence de la variance) ; elle ne se confond pas avec
#  l'erreur d'estimation de chaque
#  jeu (exposition et décès par niveau, résumés à part, et erreurs types
#  restituées par le moteur).
#
#  Lois vraies (q~ = TD 88-90 embarquée, table_embarquee() ; plage 30 à 90,
#  sans segmentation) :
#   H0 : mu = 0,8 mu~ (beta0 = ln 0,8, beta1 = 1, beta2 = 0), sous-modèle
#        exact de la méthode 1 ;
#   H1 : (beta0, beta1, beta2) = (-1 ; 0,8 ; 0,008), loi de la référence
#        réaliste de tests/unitaires/test_positionnement_glm_reference.R ;
#        max(mu / mu~) / min(mu / mu~) sur la plage imprimé et contrôlé (>=
#        1,3).
#
#  Jeux. Profil d'exposition E_x : exposition centrale, aux âges de la plage,
#  d'une construction (construire_table(), convention plus_fine retenue
#  dernier_anniversaire) d'un portefeuille simulé sous H1
#  (simuler_portefeuille(), graine GRAINE_PORTEFEUILLE, rachat constant 5 %).
#  Pour chaque loi et chaque niveau N de décès attendus, E_x est multiplié
#  par N / somme(E_x mu_x), puis chaque jeu tire D_x ~ Poisson(E_x mu_x),
#  indépendants, sous la graine locale du package (tablexp:::sous_graine(),
#  générateur tablexp:::GENERATEUR) ; l'exposition est fixe d'un jeu à
#  l'autre (modèle de Poisson de la méthode, conditionnel à E^c). Chaque jeu
#  est ajusté par tablexp:::calculer_positionnement(), la fonction d'étape
#  que construire_table() appelle ; le script vérifie d'abord, sur le
#  portefeuille, que cet appel direct rend un `resultat` identical() à
#  celui de construire_table(), sur la table d'exposition entière puis sur
#  le data.frame réduit à la plage (age, evenements, exposition_centrale),
#  forme que reçoivent les jeux (sinon il sort en échec).
#
#  Graines : portefeuille GRAINE_PORTEFEUILLE ; jeu r du cas c sous
#  GRAINE_JEUX + 10000 (c - 1) + r (R < 10000), c = 3 (l - 1) + k, l rang de
#  la loi dans (H0, H1), k rang du niveau N dans NIVEAUX_DEFAUT (400, 4 000,
#  40 000 ; un niveau hors de cette liste est refusé) : un sous-ensemble de
#  lois ou de niveaux rejoue les jeux du passage par défaut. Graines
#  réservées à ce script : 22311302 et la plage 22400000 à 22459999
#  (tests/controles/graines_admises.csv).
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_positionnement_glm_reference.R [cle=valeur ...]
#  Clés : jeux (R, défaut 1000), niveaux (décès attendus, défaut
#  400,4000,40000), lois (sous-ensemble de H0,H1, défaut H0,H1), plage
#  (défaut 30,90), ages (âges suivis, défaut 30,35,60,85,90).
#  Durée mesurée (17/12/2026, conteneur de la session, un cœur, R 4.3.3) :
#  environ 0,003 à 0,004 s par jeu ; R = 1000 : 20 s de jeux pour les six
#  cas, 31 s au total avec l'installation de tablexp.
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
LOIS <- strsplit(argument("lois", "H0,H1"), ",", fixed = TRUE)[[1L]]
PLAGE <- nombres(argument("plage", "30,90"))
AGES_SUIVIS <- nombres(argument("ages", "30,35,60,85,90"))
NIVEAU <- 0.95
ALPHA <- 0.05
VRAI <- list(H0 = c(beta0 = log(0.8), beta1 = 1, beta2 = 0), H1 = c(beta0 = -1, beta1 = 0.8, beta2 = 0.008))
LIBELLE <- c(H0 = "H0 : mu = 0,8 mu~ (sous-modèle de la méthode 1)",
             H1 = "H1 : ln mu = -1 + 0,8 ln mu~ + 0,008 x (hors du sous-modèle)")
GRAINE_PORTEFEUILLE <- 22311302L
GRAINE_JEUX <- 22400000L
NIVEAUX_DEFAUT <- c(400, 4000, 40000)
if (anyNA(match(NIVEAUX, NIVEAUX_DEFAUT)) || anyDuplicated(NIVEAUX))
  stop(sprintf("niveaux : sous-ensemble sans doublon de %s exigé (graines indexées sur cette liste).",
               paste(NIVEAUX_DEFAUT, collapse = ", ")), call. = FALSE)
stopifnot(R_JEUX >= 1L, R_JEUX < 10000L, all(LOIS %in% names(VRAI)), !anyDuplicated(LOIS), length(PLAGE) == 2L,
          all(AGES_SUIVIS >= PLAGE[1L] & AGES_SUIVIS <= PLAGE[2L]))

D <- as.Date
PER <- list(debut = D("2015-01-01"), fin = D("2024-12-31"))
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
           date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
TD <- table_embarquee("TD 88-90")
AGES <- PLAGE[1L]:PLAGE[2L]
q_ref <- TD$qx[match(AGES, TD$age)]
z_ref <- log(-log1p(-q_ref))
mu_de <- function(b, z, x) exp(b[["beta0"]] + b[["beta1"]] * z + b[["beta2"]] * x)
MU <- lapply(VRAI, function(b) mu_de(b, z_ref, AGES))
Q <- lapply(MU, function(m) -expm1(-m))
rapport_h1 <- range(MU$H1 / exp(z_ref))
cat(sprintf("Loi H1 : mu / mu~ sur la plage de %.4f à %.4f, rapport max / min %.4f\n",
            rapport_h1[1L], rapport_h1[2L], rapport_h1[2L] / rapport_h1[1L]))
verifier("loi H1 hors du sous-modèle de la méthode 1 : max(mu / mu~) / min(mu / mu~) >= 1,3 sur la plage",
         rapport_h1[2L] / rapport_h1[1L] >= 1.3)
LOI_H1 <- table_reference(data.frame(age = TD$age, sexe = TD$sexe,
                                     qx = -expm1(-mu_de(VRAI$H1, log(-log1p(-TD$qx)), TD$age)),
                                     stringsAsFactors = FALSE),
                          "GLM avec référence sur TD 88-90", "importee",
                          "tests/mesures/constat_positionnement_glm_reference.R : loi H1")

# --- profil d'exposition et concordance de l'appel direct -----------------------
plan_pf <- list(transition = list(depart = "vivant", arrivee = "deces"), periode = PER, delai_declaration = 0,
                segmentation = character(0),
                validite_usage = list(date_certification = as.Date(character(0)),
                                      echeance_validite = as.Date(character(0)), usage_declare = character(0)),
                etapes = list(donnees = list(exclusions = character(0)),
                              exposition = list(convention = "plus_fine", par_annee = FALSE),
                              positionnement = list(methode = "glm_reference", table_reference = "td",
                                                    plage_ages = PLAGE, niveau = NIVEAU)))
ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
PF <- list(mode = "uniforme", n = 20000, proportion_hommes = 0.5, age_min = 25, age_max = 80,
           origine = D("2005-01-01"))
LOI_PF <- list(deces = list(table = LOI_H1, facteurs = c(H = 1, F = 1)),
               rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
s_pf <- simuler_portefeuille(LOI_PF, PF, PER, GRAINE_PORTEFEUILLE)
x_pf <- construire_table(s_pf, ROLES, plan_pf, tables_reference = list(td = TD))
expo_pf <- x_pf$etapes$exposition$resultat$exposition
CONVENTION <- x_pf$etapes$exposition$parametres$convention$retenue
ETAT_DE <- x_pf$plan$transition$etat_de
if (is.null(ETAT_DE)) ETAT_DE <- "tete"
ajuster <- function(expo)
  tablexp:::calculer_positionnement(expo, segmentation = character(0), par_annee = FALSE, convention = CONVENTION,
                                    table = TD, table_reference = "td", methode = "glm_reference",
                                    plage_ages = PLAGE, niveau = NIVEAU, etat_de = ETAT_DE)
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
NOMS_B <- c("beta0", "beta1", "beta2")
iA <- match(AGES_SUIVIS, AGES)
un_jeu <- function(graine, E, mu) {
  d <- tablexp:::sous_graine(graine, stats::rpois(length(E), E * mu))
  expo <- data.frame(age = AGES, evenements = as.integer(d), exposition_centrale = E)
  res <- ajuster(expo)$resultat
  co <- res$coefficients
  tp <- res$table_positionnee
  c(O = sum(d), setNames(co$estimation, NOMS_B), setNames(co$erreur_type, paste0("se_", NOMS_B)),
    corr_moteur = res$covariance$correlation[res$covariance$parametre_1 == "beta1" &
                                               res$covariance$parametre_2 == "beta2"],
    iterations = res$ajustement$iterations, conditionnement = res$colinearite$conditionnement,
    vif = res$colinearite$vif_z_x, rv = res$rapport_vraisemblance$statistique,
    p_rv = res$rapport_vraisemblance$p_asymptotique,
    setNames(tp$qx, paste0("q_", AGES)),
    setNames(tp$borne_inf_asymptotique[iA], paste0("inf_", AGES_SUIVIS)),
    setNames(tp$borne_sup_asymptotique[iA], paste0("sup_", AGES_SUIVIS)))
}

# --- présentation ------------------------------------------------------------------
# Ligne de taux ; cible p0 NA (puissance) : ni e.t. nominale, ni intervalle,
# verdict « sans cible ».
# Chaque ligne à cible est comptée dans BILAN_TAUX (sortie « hors » ou non,
# probabilité exacte de sortie sous Bin(R, cible), même règle |x / R -
# cible| > 3 e.t. que le verdict) ; une ligne sans cible n'est pas comptée.
BILAN_TAUX <- new.env(); BILAN_TAUX$n <- 0L; BILAN_TAUX$hors <- 0L; BILAN_TAUX$attendu <- 0
ligne_taux <- function(mesure, p0, succes) {
  R <- length(succes); p <- mean(succes); e0 <- sqrt(p0 * (1 - p0) / R)
  if (!is.na(p0)) {
    x <- 0:R
    BILAN_TAUX$n <- BILAN_TAUX$n + 1L
    BILAN_TAUX$hors <- BILAN_TAUX$hors + !(abs(p - p0) <= 3 * e0)
    BILAN_TAUX$attendu <- BILAN_TAUX$attendu + sum(stats::dbinom(x, R, p0)[!(abs(x / R - p0) <= 3 * e0)])
  }
  data.frame(mesure = mesure, cible = p0, R = R, taux = round(p, 4), et_nominale = round(e0, 4),
             intervalle = if (is.na(p0)) "" else sprintf("[%.4f ; %.4f]", p0 - 3 * e0, p0 + 3 * e0),
             verdict = if (is.na(p0)) "sans cible" else if (abs(p - p0) <= 3 * e0) "dans l'intervalle"
                       else if (p > p0) "hors (au-dessus)" else "hors (au-dessous)",
             et_observee = round(sqrt(p * (1 - p) / R), 4), stringsAsFactors = FALSE)
}
# Erreur Monte-Carlo d'un rapport u / v de deux grandeurs estimées sur les
# mêmes R jeux, par la méthode delta : fonctions d'influence iu et iv (une
# valeur par jeu), e.t. = sd((u / v) (iu / u - iv / v)) / sqrt(R) ; influence
# d'un écart-type s de x : ((x - mean x)^2 - s^2) / (2 s), d'une moyenne m de
# y : y - m.
et_mc_rapport <- function(u, iu, v, iv) (u / v) * sd(iu / u - iv / v) / sqrt(length(iu))
influence_sd <- function(x) { s <- sd(x); ((x - mean(x))^2 - s^2) / (2 * s) }
ligne_biais <- function(grandeur, vrai, est, se = NULL) {
  R <- length(est)
  data.frame(grandeur = grandeur, vraie = signif(vrai, 6), moyenne = signif(mean(est), 6),
             biais = signif(mean(est) - vrai, 4),
             biais_relatif = if (vrai != 0) signif(mean(est) / vrai - 1, 4) else NA,
             et_mc_biais = signif(sd(est) / sqrt(R), 3), sd_empirique = signif(sd(est), 4),
             et_mc_sd = signif(sd(est) / sqrt(2 * (R - 1)), 3),
             et_moyenne_moteur = if (is.null(se)) NA else signif(mean(se), 4),
             rapport_sd_et = if (is.null(se)) NA else signif(sd(est) / mean(se), 4),
             et_mc_rapport = if (is.null(se)) NA
                             else signif(et_mc_rapport(sd(est), influence_sd(est), mean(se), se - mean(se)), 3),
             cv = if (vrai != 0) signif(sd(est) / abs(vrai), 4) else NA,
             et_mc_cv = if (vrai != 0) signif(sd(est) / abs(vrai) / sqrt(2 * (R - 1)), 3) else NA,
             stringsAsFactors = FALSE)
}
imprimer <- function(df) { o <- options(width = 250); on.exit(options(o)); print(df, row.names = FALSE, right = FALSE) }
resume <- function(v) sprintf("moyenne %.4g, min %.4g, max %.4g", mean(v), min(v), max(v))

# --- exécution -----------------------------------------------------------------------
proc <- if (file.exists("/proc/cpuinfo")) sub("^.*:\\s*", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]) else NA
nproc <- suppressWarnings(tryCatch(system2("nproc", stdout = TRUE), error = function(e) NA_character_))
cat(sprintf("Plateforme : %s ; %s ; processeur %s ; cœurs disponibles (nproc) %s, détectés (detectCores) %d ; BLAS %s ; calcul séquentiel\n",
            R.version.string, R.version$platform, proc, nproc[1L], parallel::detectCores(), extSoftVersion()[["BLAS"]]))
cat(sprintf("Paramètres : R = %d jeux par cas, niveaux (décès attendus) %s, lois %s, plage %d-%d, âges suivis %s, niveau %.2f, alpha %.2f, référence TD 88-90\n",
            R_JEUX, paste(NIVEAUX, collapse = ", "), paste(LOIS, collapse = ", "), PLAGE[1L], PLAGE[2L],
            paste(AGES_SUIVIS, collapse = ", "), NIVEAU, ALPHA))
cat(sprintf("Graines : portefeuille %d (%d têtes, %d décès sur la plage) ; jeu r du cas c = 3 (l - 1) + k sous %d + 10000 (c - 1) + r (l : rang de la loi dans H0, H1 ; k : rang du niveau dans 400, 4000, 40000) ; générateur %s\n",
            GRAINE_PORTEFEUILLE, as.integer(PF$n), sum(expo_pf$evenements[expo_pf$age %in% AGES]), GRAINE_JEUX,
            paste(tablexp:::GENERATEUR, collapse = " / ")))
t_debut <- proc.time()[["elapsed"]]
z <- stats::qnorm((1 - NIVEAU) / 2, lower.tail = FALSE)

for (h in LOIS) for (N in NIVEAUX) {
  k <- match(N, NIVEAUX_DEFAUT)
  cas <- (match(h, names(VRAI)) - 1L) * 3L + k
  b_v <- VRAI[[h]]
  E <- E_profil * N / sum(E_profil * MU[[h]])
  cat(sprintf("\n=== Cas %d : %s ; %g décès attendus sur la plage (exposition centrale totale %.6g années) ===\n",
              cas, LIBELLE[[h]], N, sum(E)))
  t0 <- proc.time()[["elapsed"]]
  jeux <- vector("list", R_JEUX); refus <- character(0); erreurs <- character(0)
  for (r in seq_len(R_JEUX)) {
    jeux[[r]] <- tryCatch(un_jeu(GRAINE_JEUX + 10000L * (cas - 1L) + r, E, MU[[h]]),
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
    verifier(sprintf("cas %d : au moins deux jeux exécutés", cas), FALSE)
    next
  }
  m <- do.call(rbind, jeux[ok])
  Rk <- nrow(m)
  cat(sprintf("Erreur d'estimation (par jeu) : décès observés O %s ; itérations du solveur %s\n",
              resume(m[, "O"]), resume(m[, "iterations"])))

  cat(sprintf("\nBiais et dispersion (R = %d jeux exécutés ; et_mc_biais = sd / sqrt(R), et_mc_sd = sd / sqrt(2 (R - 1)) ; rapport_sd_et = sd empirique / moyenne des erreurs types du moteur, et_mc_rapport par la méthode delta ; cv = sd / |vraie|) :\n", Rk))
  b <- lapply(NOMS_B, function(p) ligne_biais(p, b_v[[p]], m[, p], m[, paste0("se_", p)]))
  for (j in seq_along(AGES_SUIVIS)) {
    a <- AGES_SUIVIS[j]
    b[[length(b) + 1L]] <- ligne_biais(sprintf("q_%d", a), Q[[h]][iA[j]], m[, paste0("q_", a)])
  }
  imprimer(do.call(rbind, b))

  lignes <- list()
  for (p in NOMS_B) {
    inf <- m[, p] - z * m[, paste0("se_", p)]; sup <- m[, p] + z * m[, paste0("se_", p)]
    lignes[[length(lignes) + 1L]] <- ligne_taux(sprintf("couverture de Wald de %s", p), NIVEAU,
                                                inf <= b_v[[p]] & b_v[[p]] <= sup)
  }
  for (j in seq_along(AGES_SUIVIS)) {
    a <- AGES_SUIVIS[j]; qv <- Q[[h]][iA[j]]
    inf <- m[, paste0("inf_", a)]; sup <- m[, paste0("sup_", a)]
    lignes[[length(lignes) + 1L]] <- ligne_taux(sprintf("couverture de Wald de q_%d (bornes de la table positionnée)", a),
                                                NIVEAU, inf <= qv & qv <= sup)
    lignes[[length(lignes) + 1L]] <- ligne_taux(sprintf("  dont q vrai sous la borne inférieure, âge %d", a),
                                                (1 - NIVEAU) / 2, qv < inf)
    lignes[[length(lignes) + 1L]] <- ligne_taux(sprintf("  dont q vrai au-dessus de la borne supérieure, âge %d", a),
                                                (1 - NIVEAU) / 2, qv > sup)
  }
  rejet <- m[, "p_rv"] <= ALPHA
  lignes[[length(lignes) + 1L]] <- if (h == "H0")
    ligne_taux("niveau du rapport de vraisemblance méthode 1 contre 3 (p asymptotique <= 0,05, H0 vraie)", ALPHA, rejet)
  else
    ligne_taux("puissance du rapport de vraisemblance méthode 1 contre 3 (p asymptotique <= 0,05, H1 vraie)", NA_real_, rejet)
  cat("\nTaux (constats de simulation ; e.t. nominale = sqrt(cible (1 - cible) / R), intervalle = cible ± 3 e.t. ; et_observee = sqrt(taux (1 - taux) / R)) :\n")
  imprimer(do.call(rbind, lignes))
  # e.t. MC de la variance : sd des influences (x - mean x)^2 - s^2 sur sqrt(R).
  cat(sprintf("Statistique du rapport de vraisemblance 2 (l3 - l1) : moyenne %.4f (e.t. MC %.4f ; 2 sous la loi khi-deux à 2 ddl), variance %.4f (e.t. MC %.4f ; 4 sous la même loi)\n",
              mean(m[, "rv"]), sd(m[, "rv"]) / sqrt(Rk), stats::var(m[, "rv"]),
              sd((m[, "rv"] - mean(m[, "rv"]))^2 - stats::var(m[, "rv"])) / sqrt(Rk)))

  # Stabilité : coefficients contre valeurs ajustées sur toute la plage.
  qm <- m[, paste0("q_", AGES), drop = FALSE]
  cv_q <- apply(qm, 2L, sd) / Q[[h]]
  biais_q <- colMeans(qm) / Q[[h]] - 1
  cat(sprintf("\nStabilité (constat de simulation) : corrélation empirique de (beta1^, beta2^) %.4f, moyenne de la corrélation restituée par le moteur %.4f ; VIF de z sur x %s ; conditionnement %s\n",
              stats::cor(m[, "beta1"], m[, "beta2"]), mean(m[, "corr_moteur"]), resume(m[, "vif"]),
              resume(m[, "conditionnement"])))
  cat(sprintf("  écarts-types empiriques : beta0 %.4g, beta1 %.4g, beta2 %.4g ; CV de q^_x sur les %d âges de la plage : min %.4g (âge %d), médiane %.4g, max %.4g (âge %d) ; |biais relatif| de q^_x : max %.4g (âge %d) ; e.t. MC d'un CV ≈ CV / sqrt(2 (R - 1)) = CV x %.4f\n",
              sd(m[, "beta0"]), sd(m[, "beta1"]), sd(m[, "beta2"]), length(AGES), min(cv_q), AGES[which.min(cv_q)],
              stats::median(cv_q), max(cv_q), AGES[which.max(cv_q)], max(abs(biais_q)),
              AGES[which.max(abs(biais_q))], 1 / sqrt(2 * (Rk - 1))))
  verifier(sprintf("cas %d : %d jeux exécutés", cas, Rk), Rk > 0L)
}

cat(sprintf("\nProportions testées (lignes de taux à cible, tous cas) : %d ; sorties « hors » de cible ± 3 e.t. : %d ; nombre attendu sous la cible nominale (somme exacte des probabilités binomiales de sortie) : %.3f\n",
            BILAN_TAUX$n, BILAN_TAUX$hors, BILAN_TAUX$attendu))
cat(sprintf("\nDurée totale des jeux : %.1f s\n", proc.time()[["elapsed"]] - t_debut))
bilan()
