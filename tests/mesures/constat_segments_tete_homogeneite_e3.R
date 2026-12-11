# -----------------------------------------------------------------------------
#  tests/mesures/constat_segments_tete_homogeneite_e3.R : constat de
#  simulation hors CI du niveau du test global d'homogénéité entre segments
#  (étape `homogeneite`) quand des contrats d'une même tête sont dans des
#  segments différents, contre-exemples (E3)(a) et (E3)(b) à exposition de s3
#  dominante, avec niveau asymptotique prévu (issue #402 ; spécification
#  d'actuary-approfondi, commentaire 7406006429 de #402 ; B48, étape (4) ;
#  choix de la session du 04/12/2026 au § 1.51 de docs/feuille-de-route.md :
#  scénario témoin retenu, E3b_dom à 10 000 jeux).
#
#  Origine : le constat du 28/11/2026 (constat_segments_tete_homogeneite.R,
#  #374) mesure E3b conservateur (3,80 % [3,29 ; 4,37]) ; la loi limite du
#  modèle de l'avis D4 (λ₁ χ²₁ + λ₂ χ²₁) y prévoit environ 3,6 %. Aucun cas
#  anti-conservateur n'a encore été constaté sous « segments différents » :
#  le présent constat en cherche un là où la loi limite le prévoit.
#
#  Plan commun (spécification, § 2). Loi : décès Gompertz-Makeham (A = 2e-4,
#  B = 2,5e-5, c = 1,1), facteurs H = F = 1, rachat nul ; portefeuille
#  `uniforme_multi`, n = 6 000 têtes, entrée 50 à 85 ans, origine
#  2005-01-01, période 2015-2024 ; rôles sans id_tete (unité contrat) ; plan
#  décès, segmentation = "segment", exposition `plus_fine` sans année,
#  étape `homogeneite` âges 50 à 95, tranches 50, 70, 85, replications = B =
#  99 ; alpha = 0,05, rejet si p <= alpha. Rang d'un contrat dans sa tête :
#  order(id_tete, date_entree, id_contrat), dont l'égalité à l'ordre des
#  lignes est contrôlée sur chaque jeu (T1 l'affiche sur le jeu 1). H0
#  exacte : le segment est une fonction du rang ou de l'identifiant de tête
#  ; un contrat de rang >= 2 n'est écrit que si la tête vit à son entrée
#  (troncature à gauche, sans sélection sur la mortalité). Scénarios (k = 1
#  à 3, dans cet ordre) :
#    E3a     : loi_contrats (0,9 ; 0 ; 0,1) ; rang 1 en s2, rangs 2 et 3 en
#              s1 (têtes (2, 1) et (0, 1) ; critère 2) ; 5 000 jeux ;
#    E3b_dom : loi_contrats (0, 1) ; têtes d'id_tete multiple de 10 : rang r
#              en s_r (têtes (1, 1, 0)) ; autres têtes : rang 1 seul, en s3,
#              la ligne de rang 2 retirée (critère 3, pi_3 prévu >= 0,75) ;
#              10 000 jeux ;
#    temoin  : loi_contrats (0, 1), rang 1 seul (ligne de rang 2 retirée) ;
#              s1 si id_tete %% 10 == 0, s2 si == 5, s3 sinon (une tête = un
#              contrat : lambda identiquement 1, niveau prévu alpha) ;
#              5 000 jeux. Il calibre l'écart à distance finie (petits
#              attendus de s1 et s2) entre la loi limite et le taux observé.
#
#  Niveau prévu (critère 1 ; tests/mesures/outils_niveau_homogeneite.R,
#  testé par tests/unitaires/test_niveau_homogeneite.R) : valeurs propres
#  lambda de E[V]_g^-1 Var(U)_g calculées sur les expositions du jeu (aucun
#  décès lu), niveau P(somme lambda_i chi2_1 > qchisq(0,95 ; G - 1)).
#
#  Statuts et erreurs, jamais confondus (spécification, § 5) :
#   - niveau prévu : résultat asymptotique évalué par approximation
#     numérique sur des expositions simulées ; sa moyenne sur les jeux 1 à
#     100 porte une erreur de Monte-Carlo propre s_n / 10 ;
#   - taux de rejet observé : constat de simulation ; erreur de Monte-Carlo
#     sqrt(p (1 - p) / R) due au nombre R de jeux, intervalle de
#     Clopper-Pearson à 95 % (binom.test) ;
#   - erreur de Monte-Carlo de chaque p_monte_carlo, due à B = 99, et erreur
#     d'estimation de chaque jeu (exposition, décès) : distinctes des deux
#     précédentes ;
#   - écart à distance finie entre loi limite et taux observé : quantifié
#     par le seul témoin.
#
#  Règle de lecture (FIXÉE ET COMMITÉE AVANT TOUT PASSAGE ; spécification,
#  § 3 ; tout changement après essai se déclare et revient à actuary et au
#  mainteneur) :
#   (L4) E3a et E3b_dom, taux de rejet par p_asymptotique et intervalle de
#        Clopper-Pearson à 95 % : borne inférieure > alpha -> «
#        anti-conservateur constaté (sens prévu par la loi limite) » ; borne
#        supérieure < alpha -> « conservateur constaté (contraire au sens
#        prévu) » ; sinon « sens non confirmé » ;
#   (L5) temoin : alpha dans l'intervalle -> « compatible avec alpha » ;
#        sinon « écart de taille détecté » ;
#   (L6) les trois : n̄ moyenne des niveaux prévus sur les jeux 1 à 100, s_n
#        leur écart-type ; n̄ dans [ic_inf - 1,96 s_n / 10 ; ic_sup + 1,96
#        s_n / 10] -> « compatible avec le niveau prévu » ; sinon « écart au
#        niveau prévu », remonté à actuary avant docwriter.
#  Le taux par p_monte_carlo est descriptif, sans verdict ; aucune
#  correction de multiplicité (déclarée) ; jamais « établi » : un constat ne
#  démontre pas le sens de l'erreur, il en mesure un cas. Un jeu dont
#  p_asymptotique est manquant est exclu du dénominateur et compté (colonne
#  p_na) ; si p_na > 0, la lecture est remontée à actuary avec son
#  décompte. (L6) n'est pas lue si le recontrôle de la prévision (T3)
#  échoue.
#
#  Essai court du 04/12/2026 (mode essai, jeux 1 à 10 de chaque scénario),
#  exécuté avant le commit de la présente règle : taux de rejet par
#  p_asymptotique affichés 0/10 (E3a), 0/10 (E3b_dom), 1/10 (temoin), sans
#  lecture. La règle est celle du commentaire 7406006429 de #402
#  (04/12/2026, 08:29 UTC), inchangée. Les jeux 1 à 10 restent dans le
#  passage (non choisis sur leur résultat). Un essai antérieur du même jour
#  sur les jeux 1 à 3 avait affiché 0/3 pour chaque scénario (mêmes jeux,
#  compris dans les précédents). Depuis, le mode essai n'affiche plus les
#  taux.
#
#  Prévision (mode `prevision`, spécification, § 3) : lambda, n̄, minimum,
#  maximum, s_n, pi_3 prévu (part totale et part pondérée w_c) sur les jeux
#  1 à 100 de chaque scénario, à partir des expositions seules ; résultats
#  reportés dans PREVISION ci-dessous et commités avant le passage ; le mode
#  `passage` les recalcule sur les mêmes jeux (mêmes graines, même usage :
#  pas un réemploi) et contrôle leur égalité à TOLERANCE_PREVISION près.
#
#  Graines (plage [22211200 ; 22271199], déclarée dans
#  tests/controles/graines_admises.csv ; graine_segments_e3() de l'aide) :
#  jeu r du scénario k sous 22211200 + 20000 (k - 1) + r ; graine du plan
#  (réplications de Monte-Carlo du moteur) sous 22211200 + 20000 (k - 1) +
#  10000 + r. Générateur du simulateur : Mersenne-Twister, Inversion,
#  Rejection, sous graine locale (consigné en T0). Aucune autre source
#  d'aléa.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_segments_tete_homogeneite_e3.R prevision
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_segments_tete_homogeneite_e3.R passage
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_segments_tete_homogeneite_e3.R essai [R]
#  prevision : jeux 1 à 100, expositions seules, sans lecture ; passage :
#  passage complet (5 000, 10 000, 5 000 jeux), lecture (L4) à (L6),
#  consigné en commentaire de la PR (plateforme, MD5 du script) ; essai :
#  R jeux par scénario (défaut 20, au plus 100), ESSAI SANS LECTURE, taux
#  de rejet masqués (mesure de durée et contrôle de bout en bout seulement).
#  T0 (état de l'arbre consigné : racine du dépôt, tête et état lus ; M760,
#  M770, décision du 06/12/2026) : en mode passage, s'il échoue, le script
#  s'arrête aussitôt (bilan(), code de sortie non nul), sans lancer le
#  calcul ; en essai et en prevision, il s'affiche seulement.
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
sys.source(file.path(RACINE, "tests", "mesures", "outils_niveau_homogeneite.R"), envir = globalenv())
sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = globalenv())

# --- paramètres (spécification, § 2 et 3) ---------------------------------------
ARGS <- commandArgs(trailingOnly = TRUE)
MODE <- if (length(ARGS)) ARGS[1L] else ""
if (!(MODE %in% c("prevision", "passage", "essai")))
  stop("mode attendu : prevision, passage ou essai [R] (voir l'en-tête).", call. = FALSE)
R_ESSAI <- if (identical(MODE, "essai") && length(ARGS) >= 2L) as.integer(ARGS[2L]) else 20L
stopifnot(!is.na(R_ESSAI), R_ESSAI >= 1L, R_ESSAI <= 100L)
ALPHA <- 0.05
B_REPLICATIONS <- 99
AGES <- 50:95
JEUX_PREVISION <- 1:100
TOLERANCE_PREVISION <- 1e-9
PERIODE <- list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31"))
GM <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
LOI <- list(deces = list(table = GM, facteurs = c(H = 1, F = 1)),
            rachat = list(table = tablexp:::table_constante(0, 0:120, "rachat nul"), facteurs = c(H = 1, F = 1)))
PF <- list(n = 6000, proportion_hommes = 0.5, age_min = 50, age_max = 85, origine = as.Date("2005-01-01"),
           mode = "uniforme_multi")
ROLES <- c(id_contrat = "id_contrat", sexe = "sexe", date_naissance = "date_naissance", date_entree = "date_entree",
           date_sortie = "date_sortie", cause_sortie = "cause_sortie", segment = "segment")
HOM <- list(plage_ages = c(50, 95), tranches_age = c(50, 70, 85), replications = B_REPLICATIONS)
SCENARIOS <- list(
  E3a = list(loi_contrats = c(0.9, 0, 0.1), R = 5000L, lecture = "L4",
             segment = function(j, r) ifelse(r == 1L, "s2", "s1"), garder = function(j, r) rep(TRUE, nrow(j))),
  E3b_dom = list(loi_contrats = c(0, 1), R = 10000L, lecture = "L4",
                 segment = function(j, r) ifelse(j$id_tete %% 10L == 0L, paste0("s", r), "s3"),
                 garder = function(j, r) j$id_tete %% 10L == 0L | r == 1L),
  temoin = list(loi_contrats = c(0, 1), R = 5000L, lecture = "L5",
                segment = function(j, r) ifelse(j$id_tete %% 10L == 0L, "s1", ifelse(j$id_tete %% 10L == 5L, "s2", "s3")),
                garder = function(j, r) r == 1L))
R_PAR_SCENARIO <- switch(MODE, prevision = c(E3a = 0L, E3b_dom = 0L, temoin = 0L),
                         passage = vapply(SCENARIOS, `[[`, 0L, "R"),
                         essai = c(E3a = R_ESSAI, E3b_dom = R_ESSAI, temoin = R_ESSAI))
# Plan de la construction ; sans étape homogeneite (mode prevision), ni
# étape aléatoire ni graine.
plan <- function(graine, homogeneite = TRUE) {
  e <- list(donnees = list(exclusions = character(0)), exposition = list(convention = "plus_fine", par_annee = FALSE))
  p <- list(transition = list(depart = "vivant", arrivee = "deces"), periode = PERIODE, delai_declaration = 0,
            segmentation = "segment",
            validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
            etapes = e)
  # graine seulement si une étape tire de l'aléa (refus du moteur sinon)
  if (homogeneite) { p$graine <- graine; p$etapes$homogeneite <- HOM }
  p
}

# Prévision commitée avant tout passage : par scénario, moyenne n̄,
# écart-type s_n, minimum et maximum des niveaux prévus sur les jeux 1 à
# 100, relevés par le mode prevision du 04/12/2026 (arbre 6dc6bde plus
# l'arbre de travail de #402, R 4.3.3, x86_64-pc-linux-gnu, BLAS et LAPACK
# de référence 3.12.0). Résultat asymptotique évalué par approximation
# numérique sur expositions simulées ; lambda moyens relevés au même
# passage : E3a 1,315 (1,236 à 1,373) ; E3b_dom (1,675 ; 0,2022), pi_3
# 0,849 (totale), 0,844 (pondérée) ; temoin (1 ; 1).
PREVISION <- list(
  E3a = c(n_moyen = 0.087362874058787357, s_n = 0.0030868000020907644, n_min = 0.077965575848170224,
          n_max = 0.094373698739009068),
  E3b_dom = c(n_moyen = 0.063418539339444108, s_n = 0.00060067673089123021, n_min = 0.06174617742752072,
              n_max = 0.064737825069476992),
  temoin = c(n_moyen = 0.050000000000000058, s_n = 3.4384691268611383e-17, n_min = 0.050000000000000017,
             n_max = 0.050000000000000183))

# --- T0 : consignation -----------------------------------------------------------
proc <- if (file.exists("/proc/cpuinfo")) sub("^.*:\\s*", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]) else NA
# État de l'arbre : etat_arbre() (tests/mesures/outils_etat_arbre.R) lit les codes de sortie de git et
# contrôle que la racine est celle du dépôt (#481 ; suite de #468).
etat <- etat_arbre(RACINE)
cat(sprintf("\n=== T0 : consignation (mode %s%s) ===\n", MODE, if (identical(MODE, "essai")) ", ESSAI SANS LECTURE" else ""))
cat(sprintf("Plateforme : %s ; %s ; processeur %s ; BLAS %s ; LAPACK %s ; calcul séquentiel\n",
            R.version.string, R.version$platform, proc, extSoftVersion()[["BLAS"]], La_library()))
if (etat$consigne) {
  cat(sprintf("Arbre : %s ; fichiers modifiés ou non suivis (git status --porcelain) : %d\n", etat$tete, length(etat$modifies)))
} else {
  cat(sprintf("Arbre : %s ; état de l'arbre non consigné\n", etat$motif))
}
# Passage seul (M760, M770, décision du 06/12/2026) : l'état de l'arbre doit être consigné, sinon le
# script s'arrête aussitôt (bilan(), code de sortie non nul), sans lancer le calcul ; en essai et en
# prevision, affichage seul.
if (identical(MODE, "passage")) {
  verifier("T0 état de l'arbre consigné (racine du dépôt, git rev-parse HEAD et git status --porcelain réussis ; M760, M770)",
           etat$consigne)
  if (!etat$consigne) bilan()
}
cat(sprintf("Empreintes MD5 : script %s ; aide outils_niveau_homogeneite.R %s ; aide outils_etat_arbre.R %s ; tablexp %s\n",
            unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "constat_segments_tete_homogeneite_e3.R"))),
            unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "outils_niveau_homogeneite.R"))),
            unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"))),
            as.character(utils::packageVersion("tablexp"))))
cat(sprintf("Paramètres : R = %s jeux ; prévision sur les jeux %d à %d ; B = %d ; alpha = %.2f ; n = %d têtes\n",
            paste(names(R_PAR_SCENARIO), R_PAR_SCENARIO, sep = " ", collapse = ", "), min(JEUX_PREVISION),
            max(JEUX_PREVISION), B_REPLICATIONS, ALPHA, PF$n))
cat(sprintf("Graines : jeu %d + 20000 (k - 1) + r, plan + 10000 (k = 1 E3a, 2 E3b_dom, 3 temoin) ; RNGkind() de la session : %s\n",
            GRAINE_SEGMENTS_E3, paste(RNGkind(), collapse = ", ")))

# --- jeux --------------------------------------------------------------------------
# Jeu r du scénario k ; stop() si l'ordre (id_tete, date_entree, id_contrat)
# n'est pas celui des lignes (rang par ordre d'entrée, spécification, § 2).
jeu <- function(k, r) {
  s <- SCENARIOS[[k]]
  j <- simuler_portefeuille(LOI, c(PF, list(loi_contrats = s$loi_contrats)), PERIODE, graine_segments_e3(k, r))
  if (!identical(order(j$id_tete, j$date_entree, j$id_contrat), seq_len(nrow(j))))
    stop(sprintf("jeu(%d, %d) : ordre (id_tete, date_entree, id_contrat) différent de l'ordre des lignes.", k, r), call. = FALSE)
  rg <- stats::ave(seq_len(nrow(j)), j$id_tete, FUN = seq_along)
  j$segment <- as.character(s$segment(j, rg))
  g <- s$garder(j, rg)
  j[g, , drop = FALSE]
}

# Prévision d'un jeu à partir de l'exposition de sa construction.
prevoir <- function(j, x) {
  m <- matrices_homogeneite(j, x$etapes$exposition$resultat$exposition, AGES, ROLES, plan(NULL, FALSE))
  mu <- mu_homogeneite(j, AGES)
  n <- niveau_asymptotique(m$E, m$G, mu, ALPHA)
  att <- n$attendus[c("s1", "s2", "s3")]
  c(niveau = n$niveau, lambda_1 = n$lambda[1L], lambda_2 = if (length(n$lambda) >= 2L) n$lambda[2L] else NA_real_,
    pi3_totale = part_s3(m$E, mu)[["totale"]], pi3_ponderee = part_s3(m$E, mu)[["ponderee"]],
    attendus_s1 = unname(att[1L]), attendus_s2 = unname(att[2L]), attendus_s3 = unname(att[3L]),
    ecart_imhof = n$niveau_imhof - n$niveau)
}

resumer_prevision <- function(P) {
  n <- P[, "niveau"]
  c(n_moyen = mean(n), s_n = stats::sd(n), n_min = min(n), n_max = max(n))
}

# --- T0 (suite) : générateurs consignés (jeu 1 de chaque scénario) ------------------
cat("Générateurs consignés (jeu 1) :\n")
for (k in seq_along(SCENARIOS)) {
  j1 <- jeu(k, 1L)
  ligne <- sprintf("  %s : simulateur %s (graine %d)", names(SCENARIOS)[k],
                   paste(attr(j1, "simulation")$generateur, collapse = ", "), attr(j1, "simulation")$graine)
  if (!identical(MODE, "prevision")) {
    f1 <- construire_table(j1, ROLES, plan(graine_segments_e3(k, 1L, plan = TRUE)))$fiche
    ligne <- sprintf("%s ; construction (fiche, étape homogeneite) %s (graine du plan %s)", ligne,
                     paste(f1$generateur, collapse = ", "), format(f1$graine))
  }
  cat(ligne, "\n")
}

# --- T1 : identités (jeu 1 de chaque scénario) --------------------------------------
cat("\n=== T1 : identités ===\n")
for (k in seq_along(SCENARIOS)) {
  nom <- names(SCENARIOS)[k]
  j0 <- simuler_portefeuille(LOI, c(PF, list(loi_contrats = SCENARIOS[[k]]$loi_contrats)), PERIODE, graine_segments_e3(k, 1L))
  ordre <- identical(order(j0$id_tete, j0$date_entree, j0$id_contrat), seq_len(nrow(j0)))
  j <- jeu(k, 1L)
  rg <- stats::ave(seq_len(nrow(j)), j$id_tete, FUN = seq_along)
  nb <- table(j$id_tete)
  dix <- j$id_tete %% 10L == 0L
  attendu <- switch(nom,
    E3a = all(j$segment[rg == 1L] == "s2") && all(j$segment[rg >= 2L] == "s1") && any(nb == 3L),
    E3b_dom = all(j$segment[dix] == paste0("s", rg[dix])) && all(j$segment[!dix] == "s3") && !any(rg[!dix] > 1L) &&
      any(rg[dix] == 2L),
    temoin = !any(nb > 1L) && all(j$segment == ifelse(dix, "s1", ifelse(j$id_tete %% 10L == 5L, "s2", "s3"))))
  verifier(sprintf("T1 %s : ordre des lignes = order(id_tete, date_entree, id_contrat) ; segments conformes au scénario (%d contrats, têtes à 1/2/3 contrats : %s)",
                   nom, nrow(j), paste(tabulate(nb, 3L), collapse = "/")), ordre && isTRUE(attendu))
}

# --- T2 : prévision (mode prevision) ou tirages (passage, essai) ----------------------
t_debut <- proc.time()[["elapsed"]]
previsions <- list(); lignes <- list()
for (k in seq_along(SCENARIOS)) {
  nom <- names(SCENARIOS)[k]
  R <- R_PAR_SCENARIO[[nom]]
  jp <- if (identical(MODE, "prevision")) JEUX_PREVISION else JEUX_PREVISION[JEUX_PREVISION <= R]
  P <- matrix(NA_real_, length(jp), 9L)
  pa <- pm <- rep(NA_real_, R); deces <- matrix(NA_real_, R, 3L, dimnames = list(NULL, c("s1", "s2", "s3")))
  t_k <- proc.time()[["elapsed"]]; t_construire <- t_simuler <- t_prevoir <- 0
  for (r in seq_len(max(R, if (identical(MODE, "prevision")) max(jp) else 0L))) {
    t0 <- proc.time()[["elapsed"]]
    j <- jeu(k, r)
    t_simuler <- t_simuler + proc.time()[["elapsed"]] - t0
    t0 <- proc.time()[["elapsed"]]
    x <- construire_table(j, ROLES, plan(graine_segments_e3(k, r, plan = TRUE), homogeneite = !identical(MODE, "prevision")))
    t_construire <- t_construire + proc.time()[["elapsed"]] - t0
    if (r %in% jp) {
      t0 <- proc.time()[["elapsed"]]
      v <- prevoir(j, x)
      t_prevoir <- t_prevoir + proc.time()[["elapsed"]] - t0
      if (is.null(colnames(P))) colnames(P) <- names(v)
      P[match(r, jp), ] <- v
    }
    if (r <= R) {
      h <- x$etapes$homogeneite$resultat
      g <- h$tests[h$tests$test == "global", ]
      pa[r] <- g$p_asymptotique; pm[r] <- g$p_monte_carlo
      s <- h$segments[h$segments$portee == "global", ]
      deces[r, ] <- s$observes[match(colnames(deces), s$segment)]
    }
  }
  previsions[[nom]] <- P
  n_jeux <- max(R, length(jp))
  cat(sprintf("  %s : %d jeux, %.1f s ; par jeu : simulation %.3f s, construire_table() %.3f s ; par jeu prévu : prévision %.3f s\n",
              nom, n_jeux, proc.time()[["elapsed"]] - t_k, t_simuler / n_jeux, t_construire / n_jeux,
              t_prevoir / max(length(jp), 1L)))
  if (R > 0L) {
    ka <- sum(pa <= ALPHA, na.rm = TRUE); na <- sum(!is.na(pa)); km <- sum(pm <= ALPHA, na.rm = TRUE)
    ci <- stats::binom.test(ka, na)$conf.int
    lignes[[nom]] <- data.frame(scenario = nom, R = na, p_na = sum(is.na(pa)), rejet_p_asymptotique = ka / na,
                                ic_inf = ci[1L], ic_sup = ci[2L], erreur_mc = sqrt(ka / na * (1 - ka / na) / na),
                                rejet_p_mc = km / sum(!is.na(pm)), deces_s1 = mean(deces[, "s1"]),
                                deces_s2 = mean(deces[, "s2"]), deces_s3 = mean(deces[, "s3"]))
  }
}

recontrole_ok <- TRUE
# --- T3 : prévision (jeux de JEUX_PREVISION disponibles) --------------------------------
cat("\n=== T3 : niveau asymptotique prévu (résultat asymptotique, approximation numérique sur expositions simulées) ===\n")
o <- options(width = 250)
res_prev <- do.call(rbind, lapply(names(previsions), function(nom) {
  P <- previsions[[nom]]
  if (!nrow(P)) return(NULL)
  r <- resumer_prevision(P)
  data.frame(scenario = nom, jeux = nrow(P), n_moyen = r[["n_moyen"]], s_n = r[["s_n"]],
             erreur_mc_n = r[["s_n"]] / sqrt(nrow(P)), n_min = r[["n_min"]], n_max = r[["n_max"]],
             lambda_1 = mean(P[, "lambda_1"]), lambda_1_min = min(P[, "lambda_1"]), lambda_1_max = max(P[, "lambda_1"]),
             lambda_2 = mean(P[, "lambda_2"]), lambda_2_min = min(P[, "lambda_2"]), lambda_2_max = max(P[, "lambda_2"]),
             pi3_totale = mean(P[, "pi3_totale"]), pi3_ponderee = mean(P[, "pi3_ponderee"]),
             attendus_s1 = mean(P[, "attendus_s1"]), attendus_s2 = mean(P[, "attendus_s2"]),
             attendus_s3 = mean(P[, "attendus_s3"]), ecart_imhof_max = max(abs(P[, "ecart_imhof"])))
}))
if (!is.null(res_prev)) print(format(res_prev, digits = 4), row.names = FALSE)
options(o)
cat("Colonnes : n_moyen (n̄), s_n, erreur_mc_n = s_n / sqrt(jeux) (erreur de Monte-Carlo propre de n̄) ; lambda moyens et extrêmes ;",
    "pi3 : part de s3 (totale, pondérée w_c) ; attendus = somme_c mu_c E_jc ; ecart_imhof_max : |Imhof - méthode retenue|.\n")
if (identical(MODE, "prevision") || identical(MODE, "passage")) {
  cat("Prévision à reporter dans PREVISION (17 chiffres) :\n")
  for (nom in names(previsions)) {
    r <- resumer_prevision(previsions[[nom]])
    cat(sprintf("  %s = c(n_moyen = %.17g, s_n = %.17g, n_min = %.17g, n_max = %.17g),\n", nom, r[["n_moyen"]], r[["s_n"]],
                r[["n_min"]], r[["n_max"]]))
  }
  fixee <- !anyNA(unlist(PREVISION))
  if (identical(MODE, "passage")) verifier("T3 prévision commitée avant le passage (PREVISION sans NA)", fixee)
  if (fixee) for (nom in names(previsions))
    recontrole_ok <- verifier(sprintf("T3 %s : prévision recalculée sur les jeux 1 à 100 égale à PREVISION à %.0e près", nom,
                                      TOLERANCE_PREVISION),
                              proche(resumer_prevision(previsions[[nom]]), PREVISION[[nom]], rel = 0,
                                     abs = TOLERANCE_PREVISION)) && recontrole_ok
  recontrole_ok <- recontrole_ok && fixee
}

# --- T4 : taux de rejet et lecture --------------------------------------------------------
if (length(lignes)) {
  res <- do.call(rbind, lignes)
  cat(sprintf("\n=== T4 : taux de rejet (constat de simulation)%s ===\n",
              if (identical(MODE, "essai")) " : ESSAI COURT, SANS LECTURE NI CONCLUSION" else ""))
  # mode essai : taux masqués (décomptes et décès seulement)
  vus <- if (identical(MODE, "essai")) c("scenario", "R", "p_na", "deces_s1", "deces_s2", "deces_s3") else names(res)
  o <- options(width = 250); print(format(res[vus], digits = 4), row.names = FALSE); options(o)
  if (identical(MODE, "passage")) {
    cat("\n=== T5 : lecture (règle fixée et commitée avant tout passage) ===\n")
    for (nom in names(SCENARIOS)) {
      l <- res[res$scenario == nom, ]
      lecture <- switch(SCENARIOS[[nom]]$lecture,
        L4 = if (l$ic_inf > ALPHA) "anti-conservateur constaté (sens prévu par la loi limite)"
             else if (l$ic_sup < ALPHA) "conservateur constaté (contraire au sens prévu)" else "sens non confirmé",
        L5 = if (l$ic_inf <= ALPHA && ALPHA <= l$ic_sup) "compatible avec alpha" else "écart de taille détecté")
      pr <- PREVISION[[nom]]
      demi <- 1.96 * pr[["s_n"]] / sqrt(length(JEUX_PREVISION))
      l6 <- if (!recontrole_ok) "non lue (recontrôle de la prévision T3 en échec)"
            else if (pr[["n_moyen"]] >= l$ic_inf - demi && pr[["n_moyen"]] <= l$ic_sup + demi) "compatible avec le niveau prévu"
            else "écart au niveau prévu (à remonter à actuary avant docwriter)"
      if (l$p_na > 0) lecture <- sprintf("%s ; %d jeu(x) à p_asymptotique manquant exclus du dénominateur : lecture à remonter à actuary",
                                         lecture, l$p_na)
      cat(sprintf("  %s : rejet %.4f [%.4f ; %.4f], erreur de Monte-Carlo %.4f -> (%s) %s ; n̄ = %.4f, intervalle (L6) [%.4f ; %.4f] -> (L6) %s\n",
                  nom, l$rejet_p_asymptotique, l$ic_inf, l$ic_sup, l$erreur_mc, SCENARIOS[[nom]]$lecture, lecture,
                  pr[["n_moyen"]], l$ic_inf - demi, l$ic_sup + demi, l6))
    }
    cat("Statut : constat de simulation ; erreur de Monte-Carlo due à R (erreur_mc), distincte de celle de n̄ (s_n / 10),",
        "de l'erreur de chaque p de Monte-Carlo (B) et de l'erreur d'estimation de chaque jeu ; taux par p_monte_carlo descriptif ;",
        "aucune correction de multiplicité. Aucune conclusion « établie ».\n")
  }
}
cat(sprintf("Durée totale des tirages : %.1f s\n", proc.time()[["elapsed"]] - t_debut))
bilan()
