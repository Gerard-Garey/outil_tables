# -----------------------------------------------------------------------------
#  tests/mesures/constat_segments_tete_homogeneite.R : constat de simulation
#  hors CI du niveau du test d'homogénéité entre segments (étape
#  `homogeneite`) et de la variance de z quand les contrats d'une même tête
#  sont dans un même segment ou dans des segments différents, sous l'unité
#  contrat sans id_tete (issue #374, critère 5 de l'avis D4
#  d'actuary-approfondi, commentaire 7164404732 ; voie (A), M604 ; B42,
#  étape (3)).
#
#  Question (#374) : la mention d'indépendance des p-valeurs de l'homogénéité
#  (nature tests_segments) dit les tests anti-conservateurs à attendus grands
#  si les contrats d'une même tête sont dans un même segment, et de sens non
#  établi en général (conservateurs dans certains cas) s'ils sont dans des
#  segments différents. L'avis D4 établit, par les deux premiers moments
#  (résultat exact, Poisson par tête à exposition fixée) : (E1) même segment
#  -> Var(U) >= E[V] ; (E2) deux segments, aucune tête à deux contrats dans
#  un même segment -> Var(U_1) <= E[V_11] ; (E3) hors de (E1) et (E2), sens
#  non établi, contre-exemple (b) à trois segments, anti-conservateur en
#  niveau seulement si pi_3 > 0,560 (résultat asymptotique, recouvrement
#  complet ; avis d'actuary du 29/11/2026, #402). Le
#  sens de l'erreur de niveau qui en découle est asymptotique ; le constat
#  le mesure sur le simulateur du package.
#
#  Plan (avis D4, tableau du constat, critère 5). Loi : décès
#  Gompertz-Makeham (A = 2e-4, B = 2,5e-5, c = 1,1), facteurs H = F = 1 (le
#  sexe sans effet), rachat nul ; portefeuille `uniforme_multi`, 3 000 têtes,
#  entrée 50 à 85 ans, origine 2005-01-01, période 2015-2024 ; colonne
#  `segment` ajoutée après simulation, fonction déterministe du rang du
#  contrat dans sa tête ou de la tête (H0 exacte : le segment est
#  indépendant de la mortalité) ; rôles sans id_tete (unité contrat) ; plan
#  décès, segmentation = "segment", étape `homogeneite` âges 50 à 95,
#  tranches 50, 70, 85, replications = B = 99 ; alpha = 0,05, rejet si
#  p <= alpha. Scénarios, dans cet ordre (k = 1 à 5) :
#    E2_deux : K = 2 contrats par tête (loi_contrats (0, 1)), contrat de
#              rang 1 en s1, de rang 2 en s2 (E2) ;
#    E2_mel  : K dans {1, 2} (loi_contrats (0,5 ; 0,5)), même règle (E2) ;
#    E1_deux : K = 2, les deux contrats d'une tête dans le segment de la
#              tête (s1 si id_tete impair, s2 sinon) (E1) ;
#    ref     : K = 1 (mode `uniforme`), segment de la tête (s1 si id_tete
#              impair, s2 sinon) : référence, une tête = un contrat ;
#    E3b     : K = 2 ; têtes d'id_tete impair : contrat de rang 1 en s1, de
#              rang 2 en s2 (têtes réparties (1, 1, 0)) ; têtes d'id_tete
#              pair : contrat de rang 1 seul, en s3, la ligne de rang 2
#              retirée (têtes seules (0, 0, 1)) : contre-exemple (E3)(b),
#              trois segments ; au plan de ce constat, niveau prévu par la
#              loi limite d'environ 3,6 % (approximation numérique ; avis
#              d'actuary du 29/11/2026, #402).
#  Rang : ordre d'entrée des contrats dans la tête (ordre des lignes du
#  simulateur) ; le contrat de rang 1 est toujours écrit, celui de rang 2
#  seulement si la tête vit à son entrée (contrat non souscrit sinon,
#  R/simulation.R) : son absence ne retire que de l'exposition future, sans
#  sélection sur la mortalité. Le classement par le nombre de contrats écrits
#  de la tête, lui, sélectionne sur la mortalité (une tête morte avant sa
#  seconde entrée n'a qu'un contrat écrit) et viole H0 : essai court du
#  28/11/2026 (R = 10, 25 jeux pour E3b), rejet de 25 jeux sur 25 sous ce
#  classement, écarté avant tout passage.
#  R = 2 000 jeux pour les quatre premiers scénarios, 5 000 pour E3b
#  (erreur de Monte-Carlo d'un taux de 5 % : 0,0049 et 0,0031).
#
#  Grandeurs (par scénario) : taux de rejet du test global à alpha par
#  p_asymptotique et par p_monte_carlo, intervalle de Clopper-Pearson à 95 %
#  (binom.test) et erreur de Monte-Carlo sqrt(p (1 - p) / R) ; variance
#  empirique de z de chaque segment (portée globale) ; décès et contrats
#  moyens par jeu. Trois erreurs nommées, jamais confondues : (1) erreur de
#  Monte-Carlo du constat, due au nombre R de jeux ; (2) erreur de
#  Monte-Carlo de chaque p de Monte-Carlo, due au nombre B de réplications ;
#  (3) erreur d'estimation de chaque jeu (exposition, décès).
#
#  Règle de lecture (FIXÉE AVANT TOUT PASSAGE ; tout changement après essai
#  se déclare et revient à actuary et au mainteneur) : pour le taux de rejet
#  par p_asymptotique, intervalle de Clopper-Pearson à 95 % comparé à alpha :
#   (L1) E2_deux et E2_mel : « conservateur (sens de (E2) confirmé) » si la
#        borne supérieure est sous alpha ; sinon « sens non confirmé » ;
#   (L2) E1_deux et E3b : « anti-conservateur (sens de (E1), de (E3)(b),
#        confirmé) » si la borne inférieure dépasse alpha ; sinon « sens non
#        confirmé » ;
#   (L3) ref : « compatible avec alpha » si l'intervalle contient alpha ;
#        sinon « écart de taille détecté ».
#  Le taux par p_monte_carlo et les variances de z sont descriptifs, sans
#  verdict. Jamais « établi » : un constat ne démontre pas le sens de
#  l'erreur, il en mesure un cas. Le libellé de (L2) pour E3b est cité tel
#  quel : c'est la règle propre au passage du 28/11/2026, fixée avant l'avis
#  du 29/11/2026 (#402), selon lequel la loi limite ne prévoit pas ce sens au
#  plan de ce constat (ligne E3b ci-dessus). Suite : contre-exemples (E3)(a)
#  et (E3)(b) à exposition de s3 dominante dans
#  tests/mesures/constat_segments_tete_homogeneite_e3.R (#402).
#
#  Statut : constat de simulation sur le simulateur du package (un décès par
#  tête, partagé par ses contrats) ; il ne couvre ni les petits attendus en
#  général, ni d'autres répartitions que les cinq scénarios.
#
#  Graines (plage [22041200 ; 22141199], déclarée dans
#  tests/controles/graines_admises.csv) : jeu r (r = 1 à R) du scénario k
#  sous GRAINE_BASE + 20000 (k - 1) + r ; graine du plan (réplications de
#  Monte-Carlo du moteur) sous GRAINE_BASE + 20000 (k - 1) + 10000 + r ;
#  GRAINE_BASE = 22041200. Aucune autre source d'aléa.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_segments_tete_homogeneite.R [R]
#  R facultatif : nombre de jeux par scénario (essai court ; E3b en reçoit
#  2,5 R) ; défaut 2 000 (E3b : 5 000). Passage consigné en commentaire de
#  la PR.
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
sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = globalenv())

# --- paramètres (critère 5 de l'avis D4) -------------------------------------
ARGS <- commandArgs(trailingOnly = TRUE)
R_JEUX <- if (length(ARGS)) as.integer(ARGS[1L]) else 2000L
stopifnot(!is.na(R_JEUX), R_JEUX >= 10L, R_JEUX <= 3999L)
ALPHA <- 0.05
B_REPLICATIONS <- 99
GRAINE_BASE <- 22041200L
PERIODE <- list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31"))
GM <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
LOI <- list(deces = list(table = GM, facteurs = c(H = 1, F = 1)),
            rachat = list(table = tablexp:::table_constante(0, 0:120, "rachat nul"), facteurs = c(H = 1, F = 1)))
PF <- list(n = 3000, proportion_hommes = 0.5, age_min = 50, age_max = 85, origine = as.Date("2005-01-01"))
ROLES <- c(id_contrat = "id_contrat", sexe = "sexe", date_naissance = "date_naissance", date_entree = "date_entree",
           date_sortie = "date_sortie", cause_sortie = "cause_sortie", segment = "segment")
HOM <- list(plage_ages = c(50, 95), tranches_age = c(50, 70, 85), replications = B_REPLICATIONS)
rang <- function(j) stats::ave(seq_len(nrow(j)), j$id_tete, FUN = seq_along)
par_tete <- function(j) ifelse(j$id_tete %% 2L == 1L, "s1", "s2")
SCENARIOS <- list(
  E2_deux = list(pf = c(PF, list(mode = "uniforme_multi", loi_contrats = c(0, 1))), segment = function(j) paste0("s", rang(j)),
                 sens = "conservateur"),
  E2_mel = list(pf = c(PF, list(mode = "uniforme_multi", loi_contrats = c(0.5, 0.5))), segment = function(j) paste0("s", rang(j)),
                sens = "conservateur"),
  E1_deux = list(pf = c(PF, list(mode = "uniforme_multi", loi_contrats = c(0, 1))), segment = par_tete,
                 sens = "anti-conservateur"),
  ref = list(pf = c(PF, list(mode = "uniforme")), segment = par_tete, sens = "compatible"),
  E3b = list(pf = c(PF, list(mode = "uniforme_multi", loi_contrats = c(0, 1))),
             segment = function(j) ifelse(j$id_tete %% 2L == 1L, paste0("s", rang(j)), "s3"),
             garder = function(j) j$id_tete %% 2L == 1L | rang(j) == 1L,
             sens = "anti-conservateur"))
R_PAR_SCENARIO <- c(E2_deux = R_JEUX, E2_mel = R_JEUX, E1_deux = R_JEUX, ref = R_JEUX, E3b = as.integer(2.5 * R_JEUX))
plan <- function(graine) list(transition = list(depart = "vivant", arrivee = "deces"), periode = PERIODE,
                              delai_declaration = 0,
                              segmentation = "segment", graine = graine,
                              validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
                              etapes = list(donnees = list(exclusions = character(0)),
                                            exposition = list(convention = "plus_fine", par_annee = FALSE),
                                            homogeneite = HOM))

# --- T0 : consignation ---------------------------------------------------------
proc <- if (file.exists("/proc/cpuinfo")) sub("^.*:\\s*", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]) else NA
# État de l'arbre : etat_arbre() (tests/mesures/outils_etat_arbre.R) lit les codes de sortie de git et
# contrôle que la racine est celle du dépôt (#481 ; suite de #468) ; affichage seul (M760, M770).
etat <- etat_arbre(RACINE)
cat("\n=== T0 : consignation ===\n")
cat(sprintf("Plateforme : %s ; %s ; processeur %s ; BLAS %s ; LAPACK %s ; calcul séquentiel\n",
            R.version.string, R.version$platform, proc, extSoftVersion()[["BLAS"]], La_library()))
if (etat$consigne) {
  cat(sprintf("Arbre : %s ; fichiers modifiés ou non suivis (git status --porcelain) : %d\n", etat$tete, length(etat$modifies)))
} else {
  cat(sprintf("Arbre : %s ; état de l'arbre non consigné\n", etat$motif))
}
cat(sprintf("Empreinte MD5 du script : %s ; tablexp %s\n",
            unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "constat_segments_tete_homogeneite.R"))),
            as.character(utils::packageVersion("tablexp"))))
cat(sprintf("Paramètres : R = %s jeux ; B = %d ; alpha = %.2f ; graines %d + 20000 (k - 1) + r (jeux), + 10000 (plans)\n",
            paste(names(R_PAR_SCENARIO), R_PAR_SCENARIO, sep = " ", collapse = ", "), B_REPLICATIONS, ALPHA, GRAINE_BASE))

# --- T1 : identités (un jeu par scénario) --------------------------------------
cat("\n=== T1 : identités ===\n")
jeu <- function(k, r) {
  s <- SCENARIOS[[k]]
  j <- simuler_portefeuille(LOI, s$pf, PERIODE, GRAINE_BASE + 20000L * (k - 1L) + r)
  j$segment <- as.character(s$segment(j))
  if (!is.null(s$garder)) j <- j[s$garder(j), , drop = FALSE]
  j
}
for (k in seq_along(SCENARIOS)) {
  j <- jeu(k, 1L); n <- table(j$id_tete)
  multi <- j$id_tete %in% as.integer(names(n)[n == 2L])
  meme <- tapply(j$segment[multi], j$id_tete[multi], function(s) length(unique(s)) == 1L)
  attendu <- switch(names(SCENARIOS)[k], E1_deux = all(meme), ref = !any(multi),
                    E3b = !any(meme) && !anyDuplicated(paste(j$id_tete, j$segment)) &&
                      all(j$segment[j$id_tete %% 2L == 0L] == "s3") && !any(multi & j$id_tete %% 2L == 0L) &&
                      all(j$segment[j$id_tete %% 2L == 1L] %in% c("s1", "s2")),
                    !any(meme) && !anyDuplicated(paste(j$id_tete, j$segment)))
  verifier(sprintf("T1 %s : répartition des contrats des têtes à deux contrats conforme au scénario (%d têtes à deux contrats)",
                   names(SCENARIOS)[k], sum(n == 2L)), isTRUE(attendu))
}

# --- T2 : tirages ----------------------------------------------------------------
cat("\n=== T2 : taux de rejet et variance de z ===\n")
t_debut <- proc.time()[["elapsed"]]
lignes <- list(); vz <- list()
for (k in seq_along(SCENARIOS)) {
  nom <- names(SCENARIOS)[k]; R <- R_PAR_SCENARIO[[nom]]
  pa <- pm <- rep(NA_real_, R); deces <- contrats <- rep(NA_real_, R); z <- NULL
  for (r in seq_len(R)) {
    j <- jeu(k, r)
    x <- construire_table(j, ROLES, plan(GRAINE_BASE + 20000L * (k - 1L) + 10000L + r))
    h <- x$etapes$homogeneite$resultat
    g <- h$tests[h$tests$test == "global", ]
    pa[r] <- g$p_asymptotique; pm[r] <- g$p_monte_carlo
    s <- h$segments[h$segments$portee == "global", ]
    z <- rbind(z, stats::setNames(s$z[match(sort(unique(j$segment)), s$segment)], sort(unique(j$segment))))
    deces[r] <- sum(s$observes); contrats[r] <- nrow(j)
  }
  ka <- sum(pa <= ALPHA, na.rm = TRUE); km <- sum(pm <= ALPHA, na.rm = TRUE); na <- sum(!is.na(pa))
  ci <- stats::binom.test(ka, na)$conf.int
  lignes[[k]] <- data.frame(scenario = nom, R = na, rejet_p_asymptotique = ka / na,
                            ic_inf = ci[1L], ic_sup = ci[2L], erreur_mc = sqrt(ka / na * (1 - ka / na) / na),
                            rejet_p_mc = km / sum(!is.na(pm)), deces_moyens = mean(deces), contrats_moyens = mean(contrats))
  vz[[k]] <- data.frame(scenario = nom, segment = colnames(z), variance_z = apply(z, 2L, stats::var, na.rm = TRUE))
  cat(sprintf("  %s : %d jeux, %.1f s\n", nom, R, proc.time()[["elapsed"]] - t_debut))
}
res <- do.call(rbind, lignes)
o <- options(width = 250); print(format(res, digits = 4), row.names = FALSE); print(format(do.call(rbind, vz), digits = 4), row.names = FALSE)
options(o)

# --- T3 : lecture ----------------------------------------------------------------
cat("\n=== T3 : lecture (règle fixée avant tout passage) ===\n")
for (k in seq_along(SCENARIOS)) {
  l <- res[k, ]; sens <- SCENARIOS[[k]]$sens
  lecture <- switch(sens,
    conservateur = if (l$ic_sup < ALPHA) "conservateur (sens de (E2) confirmé)" else "sens non confirmé",
    "anti-conservateur" = if (l$ic_inf > ALPHA) "anti-conservateur (sens de (E1), de (E3)(b), confirmé)" else "sens non confirmé",
    compatible = if (l$ic_inf <= ALPHA && ALPHA <= l$ic_sup) "compatible avec alpha" else "écart de taille détecté")
  cat(sprintf("  %s : rejet %.4f [%.4f ; %.4f], erreur de Monte-Carlo %.4f -> %s\n", l$scenario, l$rejet_p_asymptotique,
              l$ic_inf, l$ic_sup, l$erreur_mc, lecture))
}
cat("Statut : constat de simulation ; erreur de Monte-Carlo due à R (colonne erreur_mc), distincte de l'erreur de chaque p de Monte-Carlo (B) et de l'erreur d'estimation de chaque jeu. Aucune conclusion « établie ».\n")
cat(sprintf("Durée des tirages : %.1f s\n", proc.time()[["elapsed"]] - t_debut))
bilan()
