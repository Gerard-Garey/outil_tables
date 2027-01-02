# -----------------------------------------------------------------------------
#  tests/mesures/constat_niveau_tests_suivi.R : constat de simulation hors CI
#  du niveau des trois tests du suivi d'expérience, X2, signes et suites, par
#  leurs p de Monte-Carlo (issue #660 ; ADR 0029, point 5.4 ; spécification
#  d'actuary-approfondi du 30/12/2026,
#  docs/recherche/2026-12-30-suivi-experience-specification-actuary.md, § 4.2)
#
#  Deuxième passage (étape (S) de B79, #667 ; M1318, M1338), mêmes graines : le X2
#  est désormais formé sur des âges regroupés.
#
#  Les p viennent de tests_suivi() : c'est le code du moteur qui est mesuré.
#  Chaque jeu est tiré sous une table vraie : D_c ~ Poisson(A_c), indépendants.
#
#  Cas (60 âges, 30 à 89) :
#    infimes : 20 cellules à 0,001 décès attendu, puis 40 à 25 ;
#    unique  : table unique juste au global. Hommes et femmes en effectifs
#              égaux à chaque âge (poids normal, moyenne 55, écart-type 12),
#              force des femmes 0,6 fois celle des hommes (Gompertz-Makeham,
#              2e-4 + 2,5e-5 x 1,1^x), 500 décès attendus ; les sexes sont tirés
#              à part, puis réunis par âge, comme dans ages_suivi().
#
#  Règle de lecture (FIXÉE AVANT TOUT PASSAGE) : R = 4 000 jeux par cas, B = 499
#  réplications, seuil 5 % (atteignable : 25/500). Un test est « conforme » si
#  sa proportion de rejets (p <= 0,05) est au plus 5 % + 3 x EMC, EMC =
#  racine(0,05 x 0,95 / R) = 0,34 point, soit 6,03 % ; six comparaisons,
#  probabilité d'au moins un dépassement fortuit d'environ 0,8 % si chaque
#  niveau vaut 5 %. Un niveau sous 5 % n'est pas un défaut (test conservateur).
#  Le niveau exact est au plus 25/500 = 5 % sous H0, à exposition fixe : le rang
#  de la statistique observée parmi les 500 valeurs (elle et les 499
#  réplications) est uniforme, aux égalités près, qui rendent le test
#  conservateur. Le constat contrôle le code, non cette propriété.
#  R est fixé d'avance, sans arrêt anticipé ; en cas de dépassement, le tableau
#  revient à actuary et le script ne se relance pas sous une autre graine.
#  Ajout du 01/01/2027 (spécification de #667, § 8, docs/recherche/2027-01-01-tests-
#  attendus-faibles-specification-actuary.md), avant le deuxième passage : seul le X2
#  peut changer ; les taux des signes et des suites doivent ressortir identiques,
#  chiffre pour chiffre, à ceux du premier passage (constante RELEVE) ; sinon arrêt. La
#  sortie du premier passage (commit bcffe2b) n'avait pas été versée : RELEVE vient de
#  son rejeu, même script, mêmes graines, sur 0f5accc, dernier commit avant #667. Deux
#  comparaisons sont donc nouvelles, celles du X2 : probabilité d'au moins un dépassement
#  fortuit, 0,3 % au plus si son niveau vaut 5 %. La borne de 6,03 % est gardée, plus
#  stricte que celle du § 8 pour moins de 10 000 jeux (6,75 %) : l'exposition est fixe
#  ici, le niveau est au plus de 5 % par construction. Un dépassement, ou des signes ou
#  des suites différents du relevé : arrêt, le tableau revient à actuary. Ne vaut comme
#  passage qu'une exécution dont le journal imprime « fichiers modifiés ou non
#  suivis : 0 ».
#
#  Statut : constat de simulation. L'EMC imprimée, due à R, se distingue de
#  l'erreur de Monte-Carlo de chaque p, due à B.
#
#  Graines (plage [22711000 ; 22719999], déclarée dans
#  tests/controles/graines_admises.csv) : jeux du cas k sous GRAINE_BASE + k ;
#  réplications du jeu r du cas k sous GRAINE_BASE + 4000 (k - 1) + 100 + r.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_niveau_tests_suivi.R [essai] [infimes|unique]
#  essai : R = 40, sans lecture ; vérifie que le script s'exécute. Un cas nommé est
#  exécuté seul, sous les mêmes graines ; sans cas, les deux.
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

ARGS <- commandArgs(trailingOnly = TRUE)
ESSAI <- "essai" %in% ARGS
NOMS <- c("infimes", "unique")
DEMANDES <- setdiff(ARGS, "essai")
if (anyDuplicated(ARGS) || length(DEMANDES) > 1L || !all(DEMANDES %in% NOMS)) stop("arguments admis : [essai] [infimes|unique]")
if (!length(DEMANDES)) DEMANDES <- NOMS
GRAINE_BASE <- 22711000L
R <- if (ESSAI) 40L else 4000L
B <- 499
SEUIL <- 0.05

etat <- etat_arbre(RACINE)
cat(if (etat$consigne) sprintf("Arbre : %s ; fichiers modifiés ou non suivis : %d\n", etat$tete, length(etat$modifies))
    else sprintf("Arbre : %s ; état de l'arbre non consigné\n", etat$motif))
cat(sprintf("Plateforme : %s ; empreintes MD5 : script %s ; R/validation.R %s\n", R.version$platform,
            unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "constat_niveau_tests_suivi.R"))),
            unname(tools::md5sum(file.path(RACINE, "R", "validation.R")))))
cat(sprintf("R = %d jeux par cas ; B = %d ; seuil %.2f%s\n\n", R, B, SEUIL, if (ESSAI) " ; ESSAI, aucune mesure à retenir" else ""))

AGES <- 30:89
force <- 2e-4 + 2.5e-5 * 1.1^AGES
poids <- stats::dnorm(AGES, 55, 12) * force
CAS <- list(infimes = rbind(c(rep(1e-3, 20L), rep(25, 40L))), unique = rbind(poids, 0.6 * poids) * 500 / sum(1.6 * poids))
# Signes et suites du premier passage, en % (en-tête, ajout du 01/01/2027).
RELEVE <- list(infimes = c(signes = "4.55", runs = "3.33"), unique = c(signes = "3.50", runs = "3.17"))
stopifnot(identical(names(CAS), NOMS), identical(names(RELEVE), NOMS))

debut <- proc.time()[["elapsed"]]
emc <- sqrt(SEUIL * (1 - SEUIL) / R)
borne <- SEUIL + 3 * emc
conforme <- TRUE
cat(sprintf("%-9s %-13s %8s %8s %8s\n", "cas", "test", "rejets", "EMC", "lecture"))
identiques <- TRUE
for (k in match(DEMANDES, NOMS)) {
  v <- CAS[[k]]
  jeux <- tablexp:::sous_graine(GRAINE_BASE + k, matrix(stats::rpois(length(v) * R, v), ncol = R))
  p <- vapply(seq_len(R), function(r) {
    a <- data.frame(age = AGES, exposition_centrale = 1000, observes = colSums(matrix(jeux[, r], nrow = nrow(v))), attendus = colSums(v))
    t <- tablexp:::tests_suivi(a, character(0), NULL, 0.95, B, GRAINE_BASE + 4000L * (k - 1L) + 100L + r, "tete")$tests
    t$valeur[t$grandeur == "p_monte_carlo"]
  }, numeric(3L))
  for (i in 1:3) {
    x <- mean(p[i, ] <= SEUIL)
    ok <- x <= borne
    conforme <- conforme && ok
    cat(sprintf("%-9s %-13s %7.2f%% %7.2f%% %8s\n", names(CAS)[k], c("khi2_pearson", "signes", "runs")[i], 100 * x,
                100 * sqrt(x * (1 - x) / R), if (ESSAI) "-" else if (ok) "conforme" else "ECART"))
    if (i > 1L) identiques <- identiques && identical(sprintf("%.2f", 100 * x), RELEVE[[k]][[i - 1L]])
  }
  flush(stdout())
}
cat(sprintf("\nBorne de lecture : %.2f %% ; durée : %.0f s\n", 100 * borne, proc.time()[["elapsed"]] - debut))
if (!ESSAI) {
  verifier(sprintf("niveau des trois tests, cas %s : au plus 5 %% + 3 EMC", paste(DEMANDES, collapse = " et ")), conforme)
  verifier("signes et suites identiques au premier passage", identiques)
}
bilan()
