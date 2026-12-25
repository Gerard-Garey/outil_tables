# -----------------------------------------------------------------------------
#  tests/mesures/constat_couverture_rapport_pondere.R : constat de simulation
#  hors CI de la couverture des deux intervalles, Fay-Feuer et log-normal
#  asymptotique, du rapport d'un sous-groupe à son segment sous la relation
#  positionnee et du SMR agrégé en montants (issue #633, critère 17 ; étape (6)
#  de B73 ; plan définitif d'actuary-approfondi du 24/12/2026,
#  docs/recherche/2026-12-24-b73-corrections-specification-actuary.md, § 4,
#  complété par 2026-12-24-b73-specification-actuary.md, § 1 et 3 ; variante
#  (a), M1209)
#
#  Les intervalles viennent toujours de bornes_sous_groupe() et de
#  taux_poisson_pondere() : c'est le code du moteur qui est mesuré, sous ses
#  gardes d'entrée et de sortie (un jeu refusé arrête le script). Niveau 95 %.
#
#  Notations : sous-groupe b, reste du segment r ; D^w, V, w_M, A^w ; pi, part de
#  b dans A^w. Cible du rapport : rho = (Lambda_b / A_b) / (Lambda_s / A_s), par
#  réplication, 1 à g = 0 ; cible du SMR : Lambda_s / A_s ; Lambda, montants
#  d'événements espérés sous la loi vraie, sur l'exposition de la réplication.
#
#  Montants, aux quantiles u = (i - 0,5) / n : egaux = 1 ; ln1 et ln2 =
#  log-normaux, sigma = 1 et 2 ; pareto = (1 - u)^(-1/1,2) ; un_pct = 100 si
#  i > 0,99 n, sinon 1 ; croissant (partie B) = log-normal de sigma 0,7 multiplié
#  par exp(0,08 (âge d'entrée - plus petit âge d'entrée)). Intensité
#  proportionnelle à w^g.
#
#  Parties (numéro k du scénario, graine GRAINE_BASE + k) :
#   I  : sans aléa. Montants égaux (1, 100, 1/3) : bornes de Fay-Feuer contre
#        bornes binomiales de sous_groupes_positionnee() ; quatre couvertures
#        exactes par sommation (approximation numérique : masse omise imprimée).
#   A  : exposition fixe ; k = 1 à 78 ; pi = 0,1 et 0,5, 30, 100 et 1 000 décès
#        espérés, g = 0, 0,3 et -0,3 ; montants tirés avec remise parmi 20 000
#        têtes, probabilités proportionnelles à w^g ; w_M = max(w) ; R = 20 000.
#   A+ : montants géants rares ; k = 101 à 104 ; 50 décès espérés de montant 1
#        de chaque côté, plus un nombre de Poisson (1 ou 4) de décès de montant
#        100, dans b ou dans r ; w_M = 100 du côté qui les porte, 1 de l'autre ;
#        pi = part vraie ; R = 20 000.
#   B  : survie, une tête, un montant constant ; k = 201 à 236 ; 500 et 3 000
#        têtes, deux profils d'âge, g = 0 et 0,3 ; force 0,02 e^(0,1 (x - 70)),
#        dix ans d'observation ; w_M : plus grand montant exposé du groupe dans
#        la réplication, comme le moteur ; R = 10 000.
#   B+ : survie, têtes à 1, 2 ou 3 contrats (0,6 ; 0,3 ; 0,1) et paliers ;
#        k = 301 à 308 ; montants ln1 ou un_pct tirés par contrat, portefeuille
#        tiré une fois sous la graine du scénario ; montant au décès et carrés
#        par tête ; w_M : plus grand palier exposé du groupe dans la réplication,
#        comme le moteur (SMR agrégé : le plus grand des deux) ; R = 10 000.
#        Précision d'actuary du 25/12/2026, arrêtée avant tout passage sous les
#        graines définitives
#        (docs/recherche/2026-12-25-b73-plan-couverture-precision-actuary.md) : le
#        « plus grand palier du portefeuille » du plan était une erreur de
#        rédaction. Hors règle d'arrêt, mêmes jeux : w_M plus grand palier du
#        portefeuille, commun à b et à r ; carrés par contrat, w_M plus grand
#        montant de contrat exposé du groupe.
#
#  Conventions : dénominateur, réplications où D^w du segment > 0 ; un intervalle
#  log-normal non défini compte comme non couvrant, leur nombre est imprimé (nd) ;
#  queues de Fay-Feuer : cible sous la borne inférieure, cible au-dessus de la
#  borne supérieure ; largeur : médiane, jeux où l'intervalle est défini ; erreur
#  de Monte-Carlo (EMC) = racine(c (100 - c) / R), en points.
#
#  Règles d'arrêt (FIXÉES AVANT TOUT PASSAGE, plan, § 4) :
#   - R0, partie I : écart relatif > 1e-12, ou couverture exacte à plus de 0,002
#     point de la valeur attendue : erreur de code, arrêt avant toute simulation ;
#   - R1, partie A, log-normal, 20 scénarios à g = 0 : |c - c_ref| >
#     3 racine(c_ref (100 - c_ref) (1/R + 1/R_ref)), 1/R_ref = 0 pour les quatre
#     valeurs exactes : tableau entier à actuary ; au moins une fausse alarme :
#     5,4 % au plus environ ;
#   - R2, Fay-Feuer du rapport de sous-groupe (A, A+, B, B+ par tête) :
#     c + 3 EMC < 94,5 : variante (b) proposée au mainteneur ;
#   - R3, Fay-Feuer du SMR agrégé (B, B+ par tête) : c + 3 EMC < 94,5 : arrêt de
#     la branche, retour au mainteneur (M1183).
#   94,5 n'est pas révisable ; R est fixé d'avance ; aucune relance sous une
#   autre graine. Toutes les règles sont évaluées avant la sortie ; code de sortie
#   non nul si l'une est déclenchée.
#
#  Statut : constat de simulation (approximation numérique pour la partie I).
#  L'EMC, due à R, se distingue de l'erreur d'estimation de chaque jeu.
#
#  Graines (plage [22521000 ; 22521999], déclarée dans
#  tests/controles/graines_admises.csv) : GRAINE_BASE + k, par sous_graine() ;
#  essai court : GRAINE_BASE + 500 + k. Aucune autre source d'aléa : la
#  répartition des scénarios entre processus ne change aucun résultat (empreintes
#  MD5 imprimées par partie, hors durées).
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_couverture_rapport_pondere.R \
#        [essai] [parties=I,A,A+,B,B+] [scenarios=1-20,201] [processus=2]
#  essai : R divisé par 100, autres graines, règles R1 à R3 non appliquées (R0,
#  sans aléa, l'est) ; vérifie que le script s'exécute, ne mesure rien.
#  parties, scenarios (numéros k, parmi les parties choisies ; exclut la partie
#  I) : passage partiel, sans phrase de conclusion. processus : nombre de
#  processus (duplication du processus : 1 seul sous Windows). Passage consigné
#  dans la PR de la branche.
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

# --- arguments -----------------------------------------------------------------
PARTIES <- c("I", "A", "A+", "B", "B+")
ARGS <- commandArgs(trailingOnly = TRUE)
ESSAI <- "essai" %in% ARGS
option <- function(nom) {
  v <- sub("^[^=]*=", "", ARGS[startsWith(ARGS, paste0(nom, "="))])
  if (length(v) > 1L) stop("argument répété : ", nom)
  if (length(v)) strsplit(v, ",", fixed = TRUE)[[1L]] else NULL
}
if (!all(grepl("^(essai|parties=.+|scenarios=[0-9,-]+|processus=[1-9][0-9]*)$", ARGS)))
  stop("arguments admis : essai, parties=I,A,A+,B,B+, scenarios=1-20,201, processus=n")
parties <- option("parties")
if (!all(parties %in% PARTIES)) stop("parties admises : ", paste(PARTIES, collapse = ", "))
if (is.null(parties)) parties <- PARTIES
demandes <- option("scenarios")
if (!all(grepl("^[0-9]+(-[0-9]+)?$", demandes))) stop("scenarios : numéros ou intervalles, 1-20,201")
demandes <- unlist(lapply(demandes, function(x) { x <- as.integer(strsplit(x, "-", fixed = TRUE)[[1L]]); x[1L]:x[length(x)] }))
PROCESSUS <- if (is.null(option("processus"))) 1L else as.integer(option("processus"))
if (PROCESSUS > 1L && identical(.Platform$OS.type, "windows")) stop("processus : 1 seul sous Windows")

installer_tablexp(RACINE)
sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = globalenv())

# --- paramètres (plan, § 4) ------------------------------------------------------
GRAINE_BASE <- 22521000L
DECALAGE <- if (ESSAI) 500L else 0L
DIVISEUR <- if (ESSAI) 100L else 1L
R_A <- 20000L %/% DIVISEUR
R_B <- 10000L %/% DIVISEUR
N_TETES <- 20000L
NIVEAU <- 0.95
PLANCHER <- 94.5       # règles R2 et R3
R_REF <- 20000         # règle R1, références simulées
BLOC <- 2e6            # tirages par bloc : fixe, l'ordre des tirages en dépend
N_CONTROLE <- 5L       # réplications par scénario refaites par rapports_montants()
taux_pondere <- tablexp:::taux_poisson_pondere
bornes_sous_groupe <- tablexp:::bornes_sous_groupe
FF <- c("borne_inf_fay_feuer", "borne_sup_fay_feuer")
LN <- c("borne_inf_asymptotique", "borne_sup_asymptotique")

SCENARIOS <- local({
  a <- expand.grid(part = c(0.1, 0.5), deces = c(30, 100, 1000), montants = c("egaux", "ln1", "ln2", "pareto", "un_pct"),
                   g = c(0, 0.3, -0.3), stringsAsFactors = FALSE)
  a <- a[!(a$montants == "egaux" & a$g != 0), ]
  ap <- expand.grid(geants = c(1, 4), cote = c("b", "r"), stringsAsFactors = FALSE)
  b <- expand.grid(n = c(500, 3000), profil = c("60-70", "75-90"), montants = c("egaux", "ln1", "ln2", "un_pct", "croissant"),
                   g = c(0, 0.3), stringsAsFactors = FALSE)
  b <- b[!(b$montants == "egaux" & b$g != 0), ]
  bp <- expand.grid(n = c(500, 3000), profil = c("60-70", "75-90"), montants = c("ln1", "un_pct"), stringsAsFactors = FALSE)
  l <- list(A = a, "A+" = ap, B = b, "B+" = bp)
  Map(function(d, debut) { rownames(d) <- NULL; cbind(k = debut + seq_len(nrow(d)), d) }, l, c(0L, 100L, 200L, 300L))
})
stopifnot(identical(vapply(SCENARIOS, nrow, 0L), c(A = 78L, "A+" = 4L, B = 36L, "B+" = 8L)))
if (length(demandes) && !all(demandes %in% unlist(lapply(SCENARIOS[intersect(parties, names(SCENARIOS))], `[[`, "k"))))
  stop("scenarios : numéro hors des parties choisies")
if (length(demandes)) parties <- setdiff(parties, "I")
RETENUS <- lapply(stats::setNames(names(SCENARIOS), names(SCENARIOS)), function(p) {
  k <- SCENARIOS[[p]]$k
  if (!(p %in% parties)) integer(0) else if (length(demandes)) k[k %in% demandes] else k
})
COMPLET <- !ESSAI && setequal(parties, PARTIES)

# --- T0 : consignation -------------------------------------------------------------
proc <- if (file.exists("/proc/cpuinfo")) sub("^.*:\\s*", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]) else NA
etat <- etat_arbre(RACINE)
md5 <- function(...) unname(tools::md5sum(file.path(RACINE, ...)))
cat("\n=== T0 : consignation ===\n")
cat(sprintf("Plateforme : %s ; %s ; processeur %s ; BLAS %s ; LAPACK %s (%s) ; %d processus\n",
            R.version.string, R.version$platform, proc, extSoftVersion()[["BLAS"]], La_library(), La_version(), PROCESSUS))
if (etat$consigne) {
  cat(sprintf("Arbre : %s ; fichiers modifiés ou non suivis (git status --porcelain) : %d\n", etat$tete, length(etat$modifies)))
} else {
  cat(sprintf("Arbre : %s ; état de l'arbre non consigné\n", etat$motif))
}
cat(sprintf("Dépendances : tablexp %s ; %s (priorité base)\n", as.character(utils::packageVersion("tablexp")),
            paste(sprintf("%s %s", c("parallel", "stats", "tools"),
                          vapply(c("parallel", "stats", "tools"), function(p) as.character(utils::packageVersion(p)), "")), collapse = ", ")))
cat(sprintf("Empreintes MD5 : script %s ; R/brut.R %s ; R/exposition.R %s ; R/validation.R %s\n",
            md5("tests", "mesures", "constat_couverture_rapport_pondere.R"), md5("R", "brut.R"), md5("R", "exposition.R"),
            md5("R", "validation.R")))
cat(sprintf("Paramètres : R = %d (A, A+), %d (B, B+) ; niveau %.2f ; graines %d + k ; parties %s ; %d scénario(s) simulé(s)%s\n",
            R_A, R_B, NIVEAU, GRAINE_BASE + DECALAGE, paste(intersect(PARTIES, parties), collapse = ", "), sum(lengths(RETENUS)),
            if (ESSAI) " ; ESSAI COURT, aucune mesure à retenir" else if (!COMPLET) " ; PASSAGE PARTIEL" else ""))
t_debut <- proc.time()[["elapsed"]]

# --- intervalles : appels vectorisés du moteur ----------------------------------------
# Un groupe : list(D, y, v, w, A), vecteurs d'une valeur par jeu ; w, plus grand
# montant.
groupe <- function(D, y, v, w, A) {
  n <- length(D)
  list(D = as.numeric(D), y = as.numeric(y), v = as.numeric(v), w = rep_len(as.numeric(w), n), A = rep_len(as.numeric(A), n))
}
reunir <- function(b, r) list(D = b$D + r$D, y = b$y + r$y, v = b$v + r$v, w = pmax(b$w, r$w), A = b$A + r$A)
admettre <- function(x) tablexp:::controler_sommes_montants(
  list(evenements = x$D, evenements_ponderes = x$y, attendus_ponderes = x$A, somme_carres_montants = x$v, montant_maximal = x$w),
  "validation")
intervalles_smr <- function(s) {
  admettre(s)
  t <- taux_pondere(s$D, s$y, s$A, s$v, s$w, NIVEAU)
  tablexp:::controler_rapports_montants(t$taux, list(t[FF], t[LN]), "validation", "rapport_oa")
  t[c(FF, LN)]
}
# Jeux où D^w du segment > 0 seulement.
intervalles_rapport <- function(b, r) {
  admettre(b); admettre(r)
  s <- reunir(b, r)
  part <- b$A / s$A
  v <- stats::setNames(bornes_sous_groupe(b$y, b$v, b$w, r$y, r$v, r$w, part, NIVEAU), c(FF, LN))
  tablexp:::controler_rapports_montants(b$y / s$y / part, list(v[FF], v[LN]), "validation", "rapport_oa", 1 / part)
  v
}
choisir <- function(x, i) lapply(x, `[`, i)
ecart_relatif <- function(a, b) {
  a <- unlist(a, use.names = FALSE); b <- unlist(b, use.names = FALSE)
  if (length(a) != length(b) || !identical(is.na(a), is.na(b))) return(Inf)
  max(0, ifelse(a == b, 0, abs(a - b) / abs(b)), na.rm = TRUE)
}
# Écart relatif le plus grand entre les intervalles vectorisés et ceux de
# rapports_montants(), appelée jeu par jeu sur les cellules b et r d'un seul segment ;
# sous positionnee, attendus multipliés par theta^w, comme dans calculer_validation().
controle_jeu_par_jeu <- function(b, r, i) max(0, vapply(i, function(j) {
  x <- choisir(b, j); y <- choisir(r, j); s <- reunir(x, y)
  cel <- data.frame(evenements = c(x$D, y$D), evenements_ponderes = c(x$y, y$y), exposition_centrale_ponderee = c(x$A, y$A),
                    attendus_ponderes = c(x$A, y$A), somme_carres_montants = c(x$v, y$v), montant_maximal = c(x$w, y$w))
  appel <- function(g, n, relation, theta) {
    cel$attendus_ponderes <- theta * cel$attendus_ponderes
    tablexp:::rapports_montants(cel, g, n, c(1L, 1L), c(TRUE, TRUE), relation, NIVEAU)[1L, c(FF, LN)]
  }
  max(ecart_relatif(intervalles_rapport(x, y), appel(1:2, 2L, "positionnee", s$y / s$A)),
      ecart_relatif(intervalles_smr(s), appel(c(1L, 1L), 1L, "independante", 1)))
}, 0))

# --- V : appels vectorisés contre construire_table(), sans aléa -------------------------
# Portefeuille écrit sans tirage (suites de parties fractionnaires) : 400 têtes,
# une à trois lignes, trois répartitions des montants. Sommes par sous-groupe
# refaites ici depuis cellules_montants, puis un appel vectorisé pour tous les cas.
cat("\n=== V : appels vectorisés contre construire_table() (sans aléa) ===\n")
montants <- function(n) {
  i <- seq_len(n); u <- (i - 0.5) / n
  list(egaux = rep(1, n), ln1 = stats::qlnorm(u, 0, 1), ln2 = stats::qlnorm(u, 0, 2),
       pareto = (1 - u)^(-1 / 1.2), un_pct = ifelse(i > 0.99 * n, 100, 1))
}
V <- local({
  frac <- function(i, a) (i * a) %% 1
  t <- 1:400
  nb <- c(1L, 1L, 1L, 2L, 3L)[1L + t %% 5L]
  l <- rep(t, nb); rang <- sequence(nb); n <- length(l)
  debut <- as.Date("2015-01-01"); fin <- as.Date("2019-12-31")
  dc <- frac(t, sqrt(2)) < 0.4
  mort <- as.Date("2016-06-01") + floor(1200 * frac(t, sqrt(3)))
  entree <- debut + floor(ifelse(rang == 1L, 30, 480) * frac(seq_len(n), sqrt(5)))
  sortie <- mort[l]; sortie[!dc[l]] <- NA
  d <- data.frame(contrat = paste0("K", seq_len(n)), tete = paste0("T", l), sexe = c("H", "F")[1L + l %% 2L],
                  naissance = as.Date("1935-01-01") + floor(9000 * frac(l, sqrt(7))), entree = entree, sortie = sortie,
                  cause = ifelse(dc[l], "deces", "en_cours"), stringsAsFactors = FALSE)
  table <- table_reference(data.frame(age = 0:120, sexe = "ensemble", qx = -expm1(-0.02 * exp(0.1 * (0:120 - 70)))),
                           "force 0,02 exp(0,1 (x - 70)) aux âges entiers", "importee", "constat_couverture_rapport_pondere.R")
  roles <- c(id_contrat = "contrat", id_tete = "tete", sexe = "sexe", date_naissance = "naissance", date_entree = "entree",
             date_sortie = "sortie", cause_sortie = "cause", montant = "montant")
  vide <- as.Date(character(0))
  construire <- function(w, relation) {
    d$montant <- w[order(frac(seq_len(n), (sqrt(5) - 1) / 2))]
    plan <- list(transition = list(depart = "vivant", arrivee = "deces"), periode = list(debut = debut, fin = fin), delai_declaration = 0,
                 definition_montant = list(nature = "capital décès", date_mesure = "constant", reassurance = "brut"),
                 segmentation = "sexe",
                 validite_usage = list(date_certification = vide, echeance_validite = vide, usage_declare = character(0)),
                 etapes = c(list(donnees = list(exclusions = character(0)), exposition = list(convention = "plus_fine", par_annee = FALSE)),
                            if (relation == "positionnee")
                              list(positionnement = list(methode = "smr", table_reference = "t", plage_ages = c(55, 85), niveau = NIVEAU)),
                            list(validation = list(table_reference = "t", relation_table = relation, plage_ages = c(55, 85),
                                                   tranches_age = c(55, 65, 75), niveau = NIVEAU, replications = 99))),
                 graine = 1L)
    construire_table(d, roles, plan, tables_reference = list(t = table))$etapes$validation$resultat
  }
  sommes <- function(cel, g) {
    z <- rowsum(as.matrix(cel[c("evenements", "evenements_ponderes", "somme_carres_montants", "attendus_ponderes")]), g)
    groupe(z[, 1L], z[, 2L], z[, 3L], as.vector(tapply(cel$montant_maximal, g, max)), z[, 4L])
  }
  empiler <- function(l) do.call(Map, c(list(f = function(...) c(...)), l))
  cas <- lapply(montants(n)[c("egaux", "ln1", "un_pct")], function(w) {
    x <- construire(w, "positionnee"); y <- construire(w, "independante")
    cel <- x$cellules_montants[x$cellules_montants$etat == "retenue", ]
    s <- x$sous_groupes_ponderes; s <- s[s$regroupement == "segment_tranche" & s$etat == "produite", ]
    l <- lapply(seq_len(nrow(s)), function(i) {
      q <- cel[cel$sexe == s$sexe[i], ]
      z <- sommes(q, ifelse(q$age >= s$tranche_debut[i] & q$age <= s$tranche_fin[i], 1L, 2L))
      list(b = choisir(z, 1L), r = choisir(z, 2L))
    })
    ci <- y$cellules_montants[y$cellules_montants$etat == "retenue", ]
    list(b = empiler(lapply(l, `[[`, "b")), r = empiler(lapply(l, `[[`, "r")), rapport = s[c(FF, LN)],
         ensemble = sommes(ci, rep(1L, nrow(ci))), smr = y$rapport_oa_pondere[c(FF, LN)])
  })
  prendre <- function(e) lapply(cas, `[[`, e)
  b <- empiler(prendre("b")); r <- empiler(prendre("r")); e <- empiler(prendre("ensemble"))
  list(rapports = length(b$D), smr = length(e$D), evenements = range(b$D),
       ecart_rapport = ecart_relatif(intervalles_rapport(b, r), do.call(rbind, prendre("rapport"))),
       ecart_smr = ecart_relatif(intervalles_smr(e), do.call(rbind, prendre("smr"))))
})
cat(sprintf("%d rapports de sous-groupe (%g à %g événements), écart relatif maximal %.1e ; %d SMR agrégés, écart relatif maximal %.1e\n",
            V$rapports, V$evenements[1L], V$evenements[2L], V$ecart_rapport, V$smr, V$ecart_smr))
if (!verifier("appels vectorisés égaux aux bornes de construire_table(), relations positionnee et independante, à 1e-12 en relatif",
              V$rapports == 18L && V$smr == 3L && V$ecart_rapport <= 1e-12 && V$ecart_smr <= 1e-12)) bilan()

# --- partie I : sans aléa -------------------------------------------------------------------
if ("I" %in% parties) {
  cat("\n=== I : montants égaux, sans aléa ===\n")
  cas <- expand.grid(w = c(1, 100, 1 / 3), n = c(1, 2, 5, 20, 100, 5000), part = c(0.01, 0.3, 0.9))
  I1 <- vapply(seq_len(nrow(cas)), function(i) {
    w <- cas$w[i]; n <- cas$n[i]; p <- cas$part[i]
    o <- unique(round(seq(0, n, length.out = min(n + 1, 40))))
    a <- intervalles_rapport(groupe(o, w * o, w^2 * o, w, p), groupe(n - o, w * (n - o), w^2 * (n - o), w, 1 - p))[FF]
    m <- vapply(o, function(k) {
      D <- c(k, n - k); A <- n * c(p, 1 - p)
      x <- tablexp:::sous_groupes_positionnee("tranche", 1:2, 2L, c(1L, 1L), c(TRUE, TRUE), D, A, D, A, NIVEAU)
      c(x$borne_inf_exacte[1L], x$borne_sup_exacte[1L])
    }, numeric(2L))
    ecart_relatif(a, list(m[1L, ], m[2L, ]))
  }, 0)
  cat(sprintf("Fay-Feuer contre bornes binomiales du moteur, %d cas : écart relatif maximal %.1e\n", nrow(cas), max(I1)))
  EXACT <- data.frame(deces = c(100, 100, 1000, 1000), part = c(0.1, 0.5, 0.1, 0.5), ff = c(96.677, 96.055, 95.572, 95.353),
                      ln = c(95.677, 95.174, 95.042, 95.017))
  I2 <- t(vapply(seq_len(nrow(EXACT)), function(i) {
    l <- EXACT$deces[i]; p <- EXACT$part[i]
    x <- expand.grid(a = 0:stats::qpois(1 - 1e-13, l * p), b = 0:stats::qpois(1 - 1e-13, l * (1 - p)))
    pr <- stats::dpois(x$a, l * p) * stats::dpois(x$b, l * (1 - p))
    k <- pr > 1e-16 & x$a + x$b > 0
    x <- x[k, ]; pr <- pr[k]; positif <- -expm1(-l)
    v <- intervalles_rapport(groupe(x$a, x$a, x$a, 1, p), groupe(x$b, x$b, x$b, 1, 1 - p))
    couvert <- function(q) 100 * sum(pr[!is.na(v[[q[1L]]]) & v[[q[1L]]] <= 1 & v[[q[2L]]] >= 1]) / positif
    c(ff = couvert(FF), ln = couvert(LN), omise = positif - sum(pr))
  }, numeric(3L)))
  for (i in seq_len(nrow(EXACT)))
    cat(sprintf("  %4d décès, pi = %.1f : Fay-Feuer %.3f (attendu %.3f) ; log-normal %.3f (attendu %.3f) ; masse omise %.1e\n",
                as.integer(EXACT$deces[i]), EXACT$part[i], I2[i, "ff"], EXACT$ff[i], I2[i, "ln"], EXACT$ln[i], I2[i, "omise"]))
  OK_I <- c(verifier("R0, montants égaux : bornes de Fay-Feuer égales aux bornes binomiales, à 1e-12 en relatif", max(I1) <= 1e-12),
            verifier("R0, huit couvertures exactes à 0,002 point des valeurs attendues ; masse omise sous 5e-13",
                     if (max(abs(I2[, "omise"])) >= 5e-13) "masse omise"
                     else proche(c(I2[, "ff"], I2[, "ln"]), c(EXACT$ff, EXACT$ln), rel = 0, abs = 0.002)))
  if (!all(OK_I)) {
    cat("ARRÊT (R0) : erreur de code, à rapporter à coder ; aucune simulation lancée.\n")
    bilan()
  }
}

# --- mesures communes -------------------------------------------------------------------------
emc <- function(c, R) sqrt(c * (100 - c) / R)
couvrir <- function(v, cible, prefixe) {
  m <- function(q) {
    d <- !is.na(v[[q[1L]]]) & !is.na(v[[q[2L]]])
    c(100 * mean(d & v[[q[1L]]] <= cible & cible <= v[[q[2L]]]), 100 * mean(d & cible < v[[q[1L]]]),
      100 * mean(d & cible > v[[q[2L]]]), stats::median((v[[q[2L]]] - v[[q[1L]]])[d]), sum(!d))
  }
  f <- m(FF); l <- m(LN)
  stats::setNames(c(f, l[c(1L, 4L, 5L)]), paste0(prefixe, c("ff", "sous", "sur", "l_ff", "nd_ff", "ln", "l_ln", "nd")))
}
# Empreinte des jeux eux-mêmes, en octets : dit aussi que les tirages sont les mêmes.
empreinte_jeux <- function(...) {
  f <- tempfile(); on.exit(unlink(f))
  writeBin(unlist(list(...), use.names = FALSE), f, endian = "little")
  unname(tools::md5sum(f))
}
# Couvertures d'un scénario ; smr : mesurer aussi le SMR agrégé.
mesurer <- function(b, r, cible = 1, cible_smr = 1, smr = TRUE, prefixe = "") {
  n <- length(b$D)
  ok <- which(b$y + r$y > 0)
  b <- choisir(b, ok); r <- choisir(r, ok)
  cible <- rep_len(cible, n)[ok]; cible_smr <- rep_len(cible_smr, n)[ok]
  c(stats::setNames(length(ok), paste0(prefixe, "R")), couvrir(intervalles_rapport(b, r), cible, paste0(prefixe, "r_")),
    if (smr) couvrir(intervalles_smr(reunir(b, r)), cible_smr, paste0(prefixe, "s_")),
    stats::setNames(controle_jeu_par_jeu(b, r, seq_len(min(N_CONTROLE, length(ok)))), paste0(prefixe, "controle")))
}
decouper <- function(R, tirages) split(seq_len(R), ceiling(seq_len(R) * tirages / BLOC))
# Plus grand montant exposé, par colonne : m montants des lignes de `expose`,
# matrice logique rendue par lignes(i), appelée du plus grand montant au plus petit.
maximum_expose <- function(m, lignes, n_col) {
  r <- numeric(n_col); reste <- rep(TRUE, n_col)
  for (i in order(m, decreasing = TRUE)) {
    if (!any(reste) || m[i] <= 0) break
    k <- reste & lignes(i)
    r[k] <- m[i]; reste[k] <- FALSE
  }
  r
}

# --- parties A et A+ : exposition fixe -----------------------------------------------------------
W <- montants(N_TETES)
simuler_A <- function(s) {
  w <- W[[s$montants]]
  p <- if (s$g != 0) w^s$g / sum(w^s$g)
  tirer <- function(m, esperance) {
    N <- stats::rpois(m, esperance)
    x <- w[sample.int(length(w), sum(N), replace = TRUE, prob = p)]
    y <- v <- numeric(m); k <- which(N > 0L)
    if (length(k)) { z <- rowsum(cbind(x, x^2), rep.int(seq_len(m), N)); y[k] <- z[, 1L]; v[k] <- z[, 2L] }
    cbind(N, y, v)
  }
  z <- do.call(rbind, lapply(decouper(R_A, s$deces), function(i)
    cbind(tirer(length(i), s$deces * s$part), tirer(length(i), s$deces * (1 - s$part)))))
  b <- groupe(z[, 1L], z[, 2L], z[, 3L], max(w), s$part); r <- groupe(z[, 4L], z[, 5L], z[, 6L], max(w), 1 - s$part)
  list(v = c(D = mean(z[, 1L] + z[, 4L]), mesurer(b, r, smr = FALSE)), jeux = empreinte_jeux(b, r))
}
simuler_A_plus <- function(s) {
  o <- stats::rpois(R_A, 50); q <- stats::rpois(R_A, 50); G <- stats::rpois(R_A, s$geants)
  en_b <- s$cote == "b"
  cote <- function(o, porte) groupe(o + porte * G, o + porte * 100 * G, o + porte * 1e4 * G, if (porte) 100 else 1,
                                    50 + porte * 100 * s$geants)
  b <- cote(o, en_b); r <- cote(q, !en_b)
  list(v = c(D = mean(b$D + r$D), part = b$A[1L] / (b$A[1L] + r$A[1L]), mesurer(b, r, smr = FALSE)), jeux = empreinte_jeux(b, r))
}

# --- parties B et B+ : survie ----------------------------------------------------------------------
# Force de référence cumulée depuis -Inf ; une force cumulée exponentielle donne
# l'instant de décès dans la même échelle (hs, h0 : force cumulée au décès, à l'entrée).
H <- function(x) 0.02 * exp(0.1 * (x - 70)) / 0.1
DUREE <- 10
PROFILS <- list("60-70" = c(entree_min = 60, entree_max = 70, coupure = 70), "75-90" = c(entree_min = 75, entree_max = 90, coupure = 88))
simuler_B <- function(s) {
  p <- PROFILS[[s$profil]]; n <- s$n; i <- seq_len(n)
  e <- p[["entree_min"]] + (p[["entree_max"]] - p[["entree_min"]]) * ((i * (sqrt(5) - 1) / 2) %% 1)
  w <- if (s$montants == "croissant") stats::qlnorm((i - 0.5) / n, 0, 0.7) * exp(0.08 * (e - p[["entree_min"]]))
       else montants(n)[[s$montants]]
  theta <- w^s$g / mean(w^s$g)
  h0 <- H(e); fin <- H(e + DUREE); bas <- H(pmin(pmax(e, p[["coupure"]]), e + DUREE))
  z <- do.call(rbind, lapply(decouper(R_B, n), function(j) {
    hs <- h0 + matrix(stats::rexp(n * length(j)), n) / theta
    h1 <- pmin(hs, fin)
    db <- hs < bas; dr <- hs < fin & !db
    eb <- w * (pmin(h1, bas) - h0); er <- w * pmax(h1 - bas, 0)
    cbind(colSums(db), colSums(w * db), colSums(w^2 * db), max(w[bas > h0]), colSums(eb),
          colSums(dr), colSums(w * dr), colSums(w^2 * dr), maximum_expose(w, function(l) h1[l, ] > bas[l], length(j)), colSums(er),
          colSums(theta * eb), colSums(theta * er))
  }))
  b <- groupe(z[, 1L], z[, 2L], z[, 3L], z[, 4L], z[, 5L]); r <- groupe(z[, 6L], z[, 7L], z[, 8L], z[, 9L], z[, 10L])
  cs <- (z[, 11L] + z[, 12L]) / (b$A + r$A)
  list(v = c(D = mean(b$D + r$D), force = mean(fin - h0), mesurer(b, r, z[, 11L] / b$A / cs, cs)), jeux = empreinte_jeux(b, r, z[, 11:12]))
}
simuler_B_plus <- function(s) {
  p <- PROFILS[[s$profil]]; n <- s$n; x0 <- p[["coupure"]]
  # Portefeuille : contrats en colonnes, [debut, fin) en années depuis l'entrée.
  e <- stats::runif(n, p[["entree_min"]], p[["entree_max"]])
  contrats <- sample.int(3L, n, TRUE, c(0.6, 0.3, 0.1))
  u <- matrix(stats::runif(3L * n), n)
  w <- if (s$montants == "ln1") stats::qlnorm(u) else ifelse(u > 0.99, 100, 1)
  w <- w * (col(w) <= contrats)
  debut <- cbind(0, matrix(DUREE * stats::runif(2L * n), n))
  avant_terme <- matrix(stats::runif(2L * n) < 0.3, n)
  terme <- debut[, 2:3] + (DUREE - debut[, 2:3]) * stats::runif(2L * n)
  fin <- cbind(DUREE, ifelse(avant_terme, terme, DUREE))
  # Paliers : montant en vigueur à chaque début de contrat et au passage de la coupure.
  passage <- pmin(pmax(x0 - e, 0), DUREE)
  instants <- cbind(debut, passage)
  palier <- vapply(1:4, function(j) rowSums(w * (debut <= instants[, j] & fin > instants[, j])), numeric(n))
  h_palier <- H(e + instants); en_b <- e + instants < x0
  en_b[, 4L] <- FALSE   # au passage de la coupure (ou à l'entrée, au-delà) : reste du segment
  tete <- rep(seq_len(n), 4L)
  # Contrats exposés avant la coupure, et depuis elle, dès l'instant debut_r.
  debut_r <- pmax(debut, passage)
  contrat_b <- e + debut < x0; contrat_r <- debut_r < fin; h_r <- H(e + debut_r)
  h0 <- H(e); hd <- H(e + debut); hf <- H(e + fin); hx <- H(x0)
  z <- do.call(rbind, lapply(decouper(R_B, n), function(k) {
    d <- h0 + matrix(stats::rexp(n * length(k)), n)
    eb <- er <- m <- m2 <- 0
    for (j in 1:3) {
      cap <- pmin(d, hf[, j])
      eb <- eb + colSums(w[, j] * pmax(pmin(cap, hx) - hd[, j], 0))
      er <- er + colSums(w[, j] * pmax(cap - pmax(hd[, j], hx), 0))
      a <- w[, j] * (hd[, j] < d & hf[, j] >= d)
      m <- m + a; m2 <- m2 + a^2
    }
    dc <- d < hf[, 1L]; db <- dc & d < hx; dr <- dc & !db
    expose <- function(m, dans, seuil) maximum_expose(ifelse(dans, m, 0), function(l) d[tete[l], ] > seuil[l], length(k))
    cbind(colSums(db), colSums(m * db), colSums(m^2 * db), eb, colSums(dr), colSums(m * dr), colSums(m^2 * dr), er,
          colSums(m2 * db), colSums(m2 * dr), expose(palier, en_b, h_palier), expose(palier, !en_b, h_palier),
          expose(w, contrat_b, hd), expose(w, contrat_r, h_r))
  }))
  groupes <- function(wb, wr, vb = z[, 3L], vr = z[, 7L])
    list(b = groupe(z[, 1L], z[, 2L], vb, wb, z[, 4L]), r = groupe(z[, 5L], z[, 6L], vr, wr, z[, 8L]))
  x <- groupes(z[, 11L], z[, 12L])
  y <- groupes(max(palier), max(palier))
  c_ <- groupes(z[, 13L], z[, 14L], z[, 9L], z[, 10L])
  list(v = c(D = mean(z[, 1L] + z[, 5L]), mesurer(x$b, x$r), mesurer(y$b, y$r, prefixe = "portefeuille_"), mesurer(c_$b, c_$r, prefixe = "contrat_")),
       jeux = empreinte_jeux(z))
}

# --- exécution : un scénario, une graine -----------------------------------------------------------------
SIMULER <- list(A = simuler_A, "A+" = simuler_A_plus, B = simuler_B, "B+" = simuler_B_plus)
un_scenario <- function(p, k) {
  t0 <- proc.time()[["elapsed"]]
  s <- SCENARIOS[[p]][SCENARIOS[[p]]$k == k, ]
  r <- tablexp:::sous_graine(GRAINE_BASE + DECALAGE + k, SIMULER[[p]](s))
  c(r, list(duree = proc.time()[["elapsed"]] - t0))
}
TACHES <- data.frame(p = rep(names(RETENUS), lengths(RETENUS)), k = unlist(RETENUS, use.names = FALSE), stringsAsFactors = FALSE)
# Les plus longs d'abord, un processus par scénario : sans effet sur les résultats.
poids <- unlist(lapply(names(RETENUS), function(p) { d <- SCENARIOS[[p]]; d <- d[d$k %in% RETENUS[[p]], ]
  switch(p, A = R_A * d$deces, "A+" = rep(1, nrow(d)), B = 2 * R_B * d$n, "B+" = 6 * R_B * d$n) }))
ordre <- order(poids, decreasing = TRUE)
lancer <- function(i) tryCatch(un_scenario(TACHES$p[i], TACHES$k[i]), error = function(e) conditionMessage(e))
RES <- vector("list", nrow(TACHES))
if (nrow(TACHES)) RES[ordre] <- if (PROCESSUS == 1L) lapply(ordre, lancer) else
  parallel::mclapply(ordre, lancer, mc.cores = PROCESSUS, mc.preschedule = FALSE)
manques <- which(!vapply(RES, is.list, NA))
if (length(manques)) {
  motifs <- vapply(RES[manques], function(x) paste(format(x), collapse = " "), "")
  verifier("tous les scénarios s'exécutent, sans refus du moteur",
           paste(sprintf("k = %s : %s", tapply(TACHES$k[manques], motifs, paste, collapse = ", "), levels(factor(motifs))), collapse = " ; "))
  bilan()
}
resultat <- function(p) { i <- which(TACHES$p == p); do.call(rbind, lapply(RES[i], `[[`, "v")) }
imprimer <- function(d) { o <- options(width = 250); print(d, row.names = FALSE); options(o) }
f2 <- function(x) sprintf("%.2f", x)
f3 <- function(x) sprintf("%.3f", x)
colonnes <- function(z, q, prefixe = "") {
  v <- function(n) z[, paste0(prefixe, q, n)]; R <- z[, paste0(prefixe, "R")]
  if (any(v("nd_ff") > 0)) stop("borne de Fay-Feuer NA (erreur de programmation)")
  data.frame(FF = f2(v("ff")), EMC = f2(emc(v("ff"), R)), q_inf = f2(v("sous")), q_sup = f2(v("sur")), larg_FF = f3(v("l_ff")),
             LN = f2(v("ln")), EMC_LN = f2(emc(v("ln"), R)), larg_LN = f3(v("l_ln")), nd = v("nd"))
}
afficher <- function(p, titre, q, prefixe = "") {
  z <- resultat(p); d <- SCENARIOS[[p]][SCENARIOS[[p]]$k %in% RETENUS[[p]], ]
  cat(sprintf("%s\n", titre))
  d$D_moyen <- f2(z[, "D"])
  if (p == "A+") d$part <- f3(z[, "part"])
  if (p == "B") d$force <- f2(z[, "force"])
  d$R <- z[, paste0(prefixe, "R")]
  imprimer(cbind(d, colonnes(z, q, prefixe)))
}
cat("\nColonnes : FF, LN, couvertures (%) ; EMC, EMC_LN, erreurs de Monte-Carlo (points) ; q_inf, q_sup, queues de Fay-Feuer (%),",
    "cible sous la borne inférieure, au-dessus de la borne supérieure ; larg_FF, larg_LN, largeurs médianes ; nd, intervalles",
    "log-normaux non définis, comptés non couvrants ; R, réplications où D^w du segment > 0.\n")
if (length(RETENUS$A)) {
  cat("\n=== A : exposition fixe ===\n"); afficher("A", "Rapport du sous-groupe au segment", "r_")
}
if (length(RETENUS[["A+"]])) {
  cat("\n=== A+ : montants géants rares ===\n"); afficher("A+", "Rapport du sous-groupe au segment", "r_")
}
if (length(RETENUS$B)) {
  cat("\n=== B : survie, une tête, un montant constant ===\n")
  afficher("B", "Rapport du sous-groupe au segment", "r_"); afficher("B", "SMR agrégé", "s_")
}
if (length(RETENUS[["B+"]])) {
  cat("\n=== B+ : survie, têtes à plusieurs contrats et paliers ===\n")
  for (x in list(c("", "carrés par tête, w_M plus grand palier exposé du groupe, comme le moteur (règles R2 et R3)"),
                 c("portefeuille_", "carrés par tête, w_M plus grand palier du portefeuille (hors règle)"),
                 c("contrat_", "carrés par contrat, w_M plus grand montant de contrat exposé du groupe (hors règle)"))) {
    afficher("B+", paste("Rapport du sous-groupe au segment,", x[2L]), "r_", x[1L])
    afficher("B+", paste("SMR agrégé,", x[2L]), "s_", x[1L])
  }
}

# --- contrôle des appels vectorisés, scénario par scénario ------------------------------------------------------
OK_CONTROLE <- FALSE
if (nrow(TACHES)) {
  controle <- max(vapply(RES, function(x) max(x$v[grepl("controle$", names(x$v))]), 0))
  cat(sprintf("\nAppels vectorisés contre rapports_montants(), jeu par jeu, %d premiers jeux de chaque scénario : écart relatif maximal %.1e\n",
              N_CONTROLE, controle))
  OK_CONTROLE <- verifier("appels vectorisés égaux à rapports_montants(), relations positionnee et independante, à 1e-12 en relatif", controle <= 1e-12)
}

# --- règles d'arrêt ------------------------------------------------------------------------------------------------
cat("\n=== Règles d'arrêt ===\n")
LN_REF <- rbind(
  data.frame(montants = "egaux", deces = c(100, 100, 1000, 1000), part = c(0.1, 0.5, 0.1, 0.5), ref = c(95.677, 95.174, 95.042, 95.017), R_ref = Inf),
  data.frame(montants = rep(c("ln1", "ln2", "pareto", "un_pct"), each = 4L), deces = c(100, 100, 1000, 1000), part = c(0.1, 0.5, 0.1, 0.5),
             ref = c(90.17, 93.53, 94.17, 94.65, 73.75, 84.85, 85.70, 91.62, 80.50, 86.09, 82.35, 90.78, 77.45, 83.88, 63.47, 92.86), R_ref = R_REF))
regle <- function(nom, depasse, detail, suite) {
  if (ESSAI) return(invisible(NA))
  if (!length(depasse)) { cat(sprintf("%s : sans objet, aucun scénario concerné dans ce passage\n", nom)); return(invisible(NA)) }
  cat(sprintf("%s : %d comparaison(s), %d dépassement(s)\n", nom, length(depasse), sum(depasse)))
  ok <- verifier(nom, if (any(depasse)) paste(detail[depasse], collapse = " ; ") else TRUE)
  if (!ok) cat(sprintf("ARRÊT (règle fixée d'avance) : %s ; ne pas relancer sous une autre graine.\n", suite))
  invisible(ok)
}
R1 <- local({
  if (!length(RETENUS$A)) return(NULL)
  d <- cbind(SCENARIOS$A[SCENARIOS$A$k %in% RETENUS$A, ], c = resultat("A")[, "r_ln"])
  d <- merge(d[d$g == 0, ], LN_REF, by = c("montants", "deces", "part"))
  if (!nrow(d)) return(NULL)
  d <- d[order(d$k), ]
  d$seuil <- 3 * sqrt(d$ref * (100 - d$ref) * (1 / R_A + 1 / d$R_ref))
  d$ecart <- d$c - d$ref; d$depasse <- abs(d$ecart) > d$seuil
  d
})
if (!is.null(R1)) {
  cat("R1, log-normal, partie A, g = 0 : couvertures et références\n")
  imprimer(data.frame(k = R1$k, montants = R1$montants, deces = R1$deces, part = R1$part, LN = f3(R1$c), reference = f3(R1$ref),
                      ecart = sprintf("%+.3f", R1$ecart), seuil = f3(R1$seuil), depasse = ifelse(R1$depasse, "OUI", "non")))
}
plancher <- function(parties_, q, prefixe = "") do.call(rbind, lapply(parties_[lengths(RETENUS[parties_]) > 0L], function(p) {
  z <- resultat(p); c_ <- z[, paste0(prefixe, q, "ff")]
  data.frame(p = p, k = RETENUS[[p]], c = c_, haut = c_ + 3 * emc(c_, z[, paste0(prefixe, "R")]))
}))
R2 <- plancher(names(SCENARIOS), "r_"); R3 <- plancher(c("B", "B+"), "s_")
detail <- function(d) sprintf("%s k = %d : %.2f (c + 3 EMC = %.2f)", d$p, d$k, d$c, d$haut)
minimum <- function(nom, d) if (!is.null(d)) { i <- which.min(d$c); cat(sprintf("%s, plus petite couverture de Fay-Feuer : %s\n", nom, detail(d[i, ]))) }
minimum("Rapport de sous-groupe", R2); minimum("SMR agrégé", R3)
if (length(RETENUS[["B+"]])) for (x in list(c("portefeuille_", "w_M du portefeuille"), c("contrat_", "carrés par contrat"))) for (q in c("r_", "s_")) {
  d <- plancher("B+", q, x[1L])
  minimum(sprintf("Hors règle, B+, %s, %s", x[2L], if (q == "r_") "rapport" else "SMR agrégé"), d)
  cat(sprintf("  scénarios à c + 3 EMC < %.1f : %d (information, sans effet sur le code de sortie)\n", PLANCHER, sum(d$haut < PLANCHER)))
}
OK_R <- c(regle("R1, log-normal, partie A, g = 0 : écart à la référence d'au plus 3 erreurs de Monte-Carlo de la différence", R1$depasse,
                if (!is.null(R1)) sprintf("k = %d : %+.3f (seuil %.3f)", R1$k, R1$ecart, R1$seuil), "tableau entier à actuary"),
          regle("R2, Fay-Feuer du rapport de sous-groupe : c + 3 EMC au moins égal à 94,5", R2$haut < PLANCHER, if (!is.null(R2)) detail(R2),
                "variante (b) à proposer au mainteneur ; SMR agrégé et table finale non touchés"),
          regle("R3, Fay-Feuer du SMR agrégé : c + 3 EMC au moins égal à 94,5", R3$haut < PLANCHER, if (!is.null(R3)) detail(R3),
                "arrêt de la branche, retour au mainteneur (M1183) ; R33 n'est pas créée"))
# Phrase de conclusion : passage complet, trois règles et contrôles réussis (V et R0
# en échec ont déjà arrêté le script).
cat(if (ESSAI) "Essai court : règles R1 à R3 non appliquées.\n"
    else if (!all(OK_R %in% c(TRUE, NA)) || (nrow(TACHES) && !OK_CONTROLE)) "Règle déclenchée ou contrôle en échec : aucune conclusion.\n"
    else if (!COMPLET) "Passage partiel : aucune conclusion.\n"
    else if (all(OK_R %in% TRUE)) "Conclusion : aucune couverture de Fay-Feuer inférieure à 94,5 % n'est établie dans ces scénarios.\n"
    else stop("règle non évaluée sur un passage complet (erreur de programmation)"))

# --- empreintes et durées -------------------------------------------------------------------------------------------
if (nrow(TACHES)) {
  cat("\n=== Empreintes des résultats (jeux et mesures, hors durées) ===\n")
  for (p in unique(TACHES$p)) {
    i <- which(TACHES$p == p)
    e <- vapply(i, function(j) paste(c(TACHES$k[j], RES[[j]]$jeux, sprintf("%.17g", RES[[j]]$v)), collapse = " "), "")
    cat(sprintf("%-2s : %d scénario(s), MD5 %s\n", p, length(i), tablexp:::md5_octets(charToRaw(paste(e, collapse = "\n")))))
  }
  d <- vapply(RES, `[[`, 0, "duree")
  cat("Durées des scénarios, somme par partie : ", paste(sprintf("%s %.1f s", unique(TACHES$p), rowsum(d, TACHES$p, reorder = FALSE)[, 1L]),
                                                     collapse = " ; "), "\n", sep = "")
}
cat("Statut : constat de simulation ; erreur de Monte-Carlo due à R, distincte de l'erreur d'estimation de chaque jeu. Aucune couverture n'est garantie.\n")
cat(sprintf("Durée : %.1f s, %d processus\n", proc.time()[["elapsed"]] - t_debut, PROCESSUS))
bilan()
