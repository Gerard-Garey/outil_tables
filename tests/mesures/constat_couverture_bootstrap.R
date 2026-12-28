# -----------------------------------------------------------------------------
#  tests/mesures/constat_couverture_bootstrap.R : constat de simulation hors CI
#  de la couverture des intervalles de l'étape incertitude, bootstrap par têtes
#  de la table finale avant marge (issue #644, critère 3 ; E2.14 ; ADR 0028 ;
#  étape (4) de B75 ; spécification d'actuary-approfondi du 26/12/2026,
#  docs/recherche/2026-12-26-b75-specification-643-644-actuary.md, § 3.1 et 10)
#
#  Les intervalles viennent de construire_table() : c'est le code du moteur qui
#  est mesuré. Seule exception, la comparaison « sans seuil » : ses bornes sont
#  calculées par intervalle_replications(), fonction du moteur, sur les
#  réplications relevées. 400 réplications, niveau 0,95.
#
#  Loi vraie (§ 3.1) : décès de Gompertz-Makeham (2e-4 ; 2,5e-5 ; 1,1), une
#  table, rachat constant de 5 % ; mode uniforme, âge à l'entrée de 20 à 75 ans,
#  entrées depuis le 01/01/2005, observation 2015-2024 ; ni sexe, ni segment.
#
#  Scénarios (§ 10), nombres de jeux FIXÉS D'AVANCE :
#   C1 : SMR sur la loi vraie, 20 à 90 ans, 2 100 têtes ; 1 000 jeux ;
#   C2 : wh_quadratique, 40 à 90 ans, 12 000 têtes ; 500 jeux ;
#   C3 : wh_quadratique, 20 à 90 ans, 12 000 têtes, à réplications refusées ;
#        500 jeux ; couverture avec et sans le seuil d'un quart ;
#   C4 : SMR de C1, 2 100 têtes, plusieurs contrats par tête de mêmes dates (décès
#        commun), avec puis sans le rôle id_tete ; 500 jeux ;
#   C5 : wh_poisson, paramètre choisi par la LAML, 20 à 90 ans, 12 000 têtes ;
#        100 jeux.
#  Choix que la spécification ne donne pas, confirmés par actuary (27/12/2026) :
#  lissage de R15 pour C2 et C3 (z = 3, h = 1e4, pondération exposition) et de
#  R16 pour C5 (z = 3, lambda dans [1 ; 1e12]) ; C4 : nombre de têtes de C1.
#  Loi du nombre de contrats de C4 (1, 2 et 3 contrats) : 0,4, 0,3 et 0,3, choix
#  de plan. Références de C4 calculées avant tout passage, hors du moteur, sur ce
#  plan (forme fermée du SMR, 5 000 jeux, 400 réplications ; actuary,
#  27/12/2026) ; elles remplacent celles du § 3.2, dont la loi des contrats n'est
#  pas consignée. C4 par têtes éprouve la réunion des contrats de mêmes dates,
#  non le tirage d'un bloc de plusieurs observations, que couvre le test sur le
#  rachat (#643, critère 4).
#
#  Restitué par scénario : jeux dont la construction d'origine est refusée, par
#  motif (exclus des couvertures) ; parts de réplications refusées ; couverture
#  par tranche d'âge et son erreur de Monte-Carlo (EMC), pour deux cibles : la
#  loi vraie, et la moyenne des tables des jeux acceptés (cible moyenne, que
#  l'intervalle vise ; elle ne contient ni le biais de lissage ni l'effet de la
#  sélection) ; part de la loi vraie sous la borne basse et au-dessus de la borne
#  haute. Couverture d'un jeu : part des âges de la tranche couverts ;
#  couverture : moyenne entre jeux ; EMC : écart type entre jeux / racine du
#  nombre de jeux (les âges d'un même jeu ne sont pas indépendants).
#  Lecture descriptive : C3 par classe de part refusée. Le seuil de 600
#  événements est une convention d'avertissement, lue sur un seul scénario de
#  prototype sous LAML ; le présent constat ne le confirme ni ne l'infirme.
#
#  Règle d'arrêt (FIXÉE AVANT TOUT PASSAGE ; § 10) : sur C1, C2 et C4, 7
#  comparaisons à la loi vraie, arrêt si |c - c_ref| > 3 racine(EMC^2 +
#  EMC_ref^2). Fausse alarme d'au plus 2 % environ. c_ref et EMC_ref : § 3.2 pour
#  C1 et C2, calcul d'actuary ci-dessus pour C4 ; l'EMC des quatre tranches de C2
#  n'est donnée au § 3.2 que par son étendue, 0,3 à 0,8 point : sa borne haute est
#  retenue ; avec 0,8, la règle ne détecte pas un écart inférieur à 2,4 points
#  sur C2. Nombres de jeux fixés, aucun arrêt anticipé, aucune relance sous une
#  autre graine. En cas de dépassement, le tableau entier est imprimé et revient à
#  actuary. C3 et C5 : descriptifs. La règle ne s'applique qu'à un scénario
#  complet.
#
#  Statut : constat de simulation ; jamais « couverture garantie ». L'EMC, due au
#  nombre de jeux, se distingue de l'erreur Monte-Carlo des bornes, due aux 400
#  réplications, et de l'erreur d'estimation de chaque jeu.
#
#  Graines (plage [22541000 ; 22548999], déclarée dans
#  tests/controles/graines_admises.csv), une par jeu et par usage, fixées
#  d'avance, donc sans effet de l'ordre ni du découpage : jeu r du scénario sous
#  BASES_JEU + r ; tirage des têtes (graine du plan) 3000 plus loin ; nombres de
#  contrats de C4 4000 plus loin. Essais : BASES_ESSAI + r (r <= 50), puis 300 et
#  600 plus loin. Aucune autre source d'aléa.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_couverture_bootstrap.R \
#          calcul C1 1 250 <dossier>        jeux 1 à 250 de C1
#      ... agregation <dossier>             tableaux et règle d'arrêt
#      ... essai C1 1 5 <dossier>           autres graines, autre dossier
#      ... agregation_essai <dossier>       aucune mesure à retenir
#  Un fichier par jeu dans <dossier>, écrit d'un bloc : un jeu déjà écrit n'est ni
#  refait ni réécrit ; un passage interrompu se reprend par la même commande. Un
#  jeu porte sa version : empreintes du code du moteur et de ce script, version de
#  R, plateforme, BLAS et LAPACK. Tous les jeux du dossier sont contrôlés au
#  départ : un jeu d'une autre version arrête le calcul comme l'agrégation.
#  `calcul` refuse aussi un arbre dont R/ ou ce script sont modifiés. Passage
#  consigné dans la PR de la branche.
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

# --- arguments -------------------------------------------------------------------
USAGE <- paste("arguments : calcul | essai <C1 à C5> <premier jeu> <dernier jeu> <dossier>,",
               "ou agregation | agregation_essai <dossier>")
JEUX <- c(C1 = 1000L, C2 = 500L, C3 = 500L, C4 = 500L, C5 = 100L)
ARGS <- commandArgs(trailingOnly = TRUE)
MODE <- if (length(ARGS)) ARGS[1L] else ""
CALCUL <- MODE %in% c("calcul", "essai")
ESSAI <- MODE %in% c("essai", "agregation_essai")
if (!(CALCUL && length(ARGS) == 5L) && !(MODE %in% c("agregation", "agregation_essai") && length(ARGS) == 2L)) stop(USAGE)
DOSSIER <- ARGS[length(ARGS)]
if (CALCUL) {
  SCENARIO <- ARGS[2L]
  if (!(SCENARIO %in% names(JEUX)) || !all(grepl("^[1-9][0-9]{0,3}$", ARGS[3:4]))) stop(USAGE)
  RANGS <- as.integer(ARGS[3L]):as.integer(ARGS[4L])
  if (is.unsorted(RANGS) || max(RANGS) > (if (ESSAI) 50L else JEUX[[SCENARIO]]))
    stop(sprintf("jeux de %s : de 1 à %d, dans l'ordre", SCENARIO, if (ESSAI) 50L else JEUX[[SCENARIO]]))
}

installer_tablexp(RACINE)
sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = globalenv())

# --- paramètres (spécification, § 3.1 et 10) ---------------------------------------
BASES_JEU <- c(C1 = 22541000L, C2 = 22542000L, C3 = 22542500L, C4 = 22543000L, C5 = 22543500L)
BASES_ESSAI <- c(C1 = 22548000L, C2 = 22548050L, C3 = 22548100L, C4 = 22548150L, C5 = 22548200L)
BASES <- if (ESSAI) BASES_ESSAI else BASES_JEU
DECALAGE_PLAN <- if (ESSAI) 300L else 3000L
DECALAGE_CONTRATS <- if (ESSAI) 600L else 4000L
TETES <- c(C1 = 2100, C2 = 12000, C3 = 12000, C4 = 2100, C5 = 12000)
LOI_CONTRATS <- c(0.4, 0.3, 0.3)
REPLICATIONS <- 400
NIVEAU <- 0.95
LOI_VRAIE <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
LOI <- list(deces = list(table = LOI_VRAIE, facteurs = c(H = 1, F = 1)),
            rachat = list(table = tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %"), facteurs = c(H = 1, F = 1)))
PERIODE <- list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31"))
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", date_naissance = "date_naissance", date_entree = "date_entree",
           date_sortie = "date_sortie", cause_sortie = "cause_sortie")
smr <- list(positionnement = list(methode = "smr", table_reference = "vraie", plage_ages = c(20, 90), niveau = 0.95))
quadratique <- function(age_min)
  list(brut = list(estimateurs = "binomial", niveau = 0.95),
       lissage = list(methode = "wh_quadratique", plage_ages = c(age_min, 90), ordre_difference = 3, critere_lissage = "declare",
                      ponderation = "exposition", parametre_lissage = 1e4))
laml <- list(brut = list(estimateurs = "poisson", niveau = 0.95),
             lissage = list(methode = "wh_poisson", plage_ages = c(20, 90), ordre_difference = 3, critere_lissage = "laml",
                            niveau = 0.95, intervalle_lissage = c(1, 1e12)))
ETAPES_SCENARIO <- list(C1 = smr, C2 = quadratique(40), C3 = quadratique(20), C4 = smr, C5 = laml)
# Variantes de C4 : tirage par têtes, puis par contrats.
VARIANTES <- function(scenario) if (scenario == "C4") c("tetes", "contrats") else "tetes"
TRANCHES <- list(C1 = c(20, 90), C2 = c(40, 50, 65, 85, 90), C3 = c(20, 25, 30, 40, 65, 85, 90), C4 = c(20, 90),
                 C5 = c(20, 25, 30, 40, 65, 85, 90))
# Références de la règle d'arrêt (percentile, loi vraie), en points : § 3.2 pour
# C1 et C2, calcul d'actuary du 27/12/2026 pour C4 (en-tête).
REFERENCES <- data.frame(scenario = c("C1", rep("C2", 4L), "C4", "C4"), variante = c(rep("tetes", 6L), "contrats"),
                         tranche = c(1L, 1:4, 1L, 1L), ref = c(94.3, 94.2, 94.2, 93.6, 91.0, 94.2, 78.9),
                         emc_ref = c(0.5, rep(0.8, 4L), 0.3, 0.6), stringsAsFactors = FALSE)

plan_de <- function(scenario, r)
  list(transition = list(depart = "vivant", arrivee = "deces"), periode = PERIODE, delai_declaration = 0,
       segmentation = character(0), graine = BASES[[scenario]] + DECALAGE_PLAN + r,
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                             usage_declare = character(0)),
       etapes = c(list(donnees = list(exclusions = character(0)),
                       exposition = list(convention = "dernier_anniversaire", par_annee = FALSE)),
                  ETAPES_SCENARIO[[scenario]], list(incertitude = list(replications = REPLICATIONS, niveau = NIVEAU))))
jeu_de <- function(scenario, r) {
  d <- simuler_portefeuille(LOI, list(mode = "uniforme", n = TETES[[scenario]], proportion_hommes = 0.5, age_min = 20, age_max = 75,
                                      origine = as.Date("2005-01-01")), PERIODE, BASES[[scenario]] + r)
  if (scenario == "C4") {
    k <- tablexp:::sous_graine(BASES[[scenario]] + DECALAGE_CONTRATS + r,
                               sample.int(length(LOI_CONTRATS), nrow(d), replace = TRUE, prob = LOI_CONTRATS))
    d <- d[rep(seq_len(nrow(d)), k), ]
    d$id_contrat <- seq_len(nrow(d))
    rownames(d) <- NULL
  }
  d
}

# --- calcul ------------------------------------------------------------------------

# Réplications utiles de la construction en cours : la chaîne du moteur est
# enveloppée d'un relevé de ses q_x, sans autre effet. Elles donnent les bornes
# que le moteur ne rend pas au-delà d'un quart de refus (C3, « sans seuil »).
RELEVE <- new.env()
relever_replications <- function() {
  ns <- asNamespace("tablexp")
  chaine <- get("chaine_replication", ns)
  unlockBinding("chaine_replication", ns)
  assign("chaine_replication", function(etat) {
    rejouer <- chaine(etat)
    RELEVE$q <- list()
    function(poids) {
      t <- rejouer(poids)
      RELEVE$q[[length(RELEVE$q) + 1L]] <- t$valeurs$qx
      t
    }
  }, envir = ns)
  lockBinding("chaine_replication", ns)
}

# Résultat d'une construction : motif du refus, ou décomptes et, par âge, q_x,
# bornes du moteur (NA si aucun intervalle n'est rendu) et, sous C3, bornes sur
# toutes les réplications utiles.
mesurer <- function(scenario, r, d, roles) {
  RELEVE$q <- NULL
  x <- tryCatch(construire_table(d, roles, plan_de(scenario, r),
                                 tables_reference = if (scenario %in% c("C1", "C4")) list(vraie = LOI_VRAIE)),
                refus_tablexp = function(e) e)
  if (inherits(x, "refus_tablexp")) return(list(refus = paste(x$module, x$motif, sep = "/")))
  i <- x$etapes$incertitude
  v <- i$resultat$valeurs
  ex <- x$etapes$exposition$resultat$exposition
  p <- range(v$age)
  s <- list(refus = NA_character_, evenements = sum(ex$evenements[ex$age >= p[1L] & ex$age <= p[2L]]),
            unite = i$parametres$unite_tiree, unites = i$diagnostics$unites_tirees, replications = i$resultat$replications,
            motifs = i$resultat$refus, age = v$age, qx = v$qx, borne_inf = v$borne_inf, borne_sup = v$borne_sup)
  if (scenario == "C3") {
    q <- do.call(cbind, RELEVE$q)
    if (is.null(q) || ncol(q) != i$resultat$replications$utiles) stop("relevé des réplications incomplet")
    b <- vapply(seq_len(nrow(v)), function(k) tablexp:::intervalle_replications(q[k, ], NIVEAU)$valeurs[1:2], numeric(2L))
    if (!anyNA(v$borne_inf) && !identical(b, rbind(v$borne_inf, v$borne_sup))) stop("bornes relevées différentes de celles du moteur")
    s$libre_inf <- b[1L, ]
    s$libre_sup <- b[2L, ]
  }
  s
}

VERSION <- c(moteur = tablexp:::EMPREINTE_CODE,
             script = unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "constat_couverture_bootstrap.R"))),
             R = R.version.string, plateforme = R.version$platform, BLAS = extSoftVersion()[["BLAS"]],
             LAPACK = paste(La_library(), La_version()))
fichier_jeu <- function(scenario, r) file.path(DOSSIER, sprintf("%s%s_%04d.rds", if (ESSAI) "essai_" else "", scenario, r))
# Jeu lu dans son fichier ; arrêt s'il vient d'une autre version, ou s'il n'est
# pas celui que dit son nom.
lire_fichier <- function(f) {
  j <- readRDS(f)
  if (!identical(j$version, VERSION)) {
    k <- names(VERSION)[!vapply(names(VERSION), function(n) identical(j$version[n], VERSION[n]), NA)]
    stop(sprintf("%s : jeu d'une autre version (%s) ; prendre un dossier vide", basename(f), paste(k, collapse = ", ")))
  }
  if (!identical(sub("^essai_", "", basename(f)), sprintf("%s_%04d.rds", j$scenario, j$r)))
    stop(sprintf("%s : le fichier porte le jeu %d de %s", basename(f), j$r, j$scenario))
  j
}
lire_jeu <- function(scenario, r) lire_fichier(fichier_jeu(scenario, r))
# Tous les jeux du dossier, quels que soient le scénario et la plage demandés.
controler_dossier <- function() {
  f <- list.files(DOSSIER, "^(essai_)?C[1-5]_[0-9]{4}[.]rds$", full.names = TRUE)
  for (x in f) lire_fichier(x)
  cat(sprintf("Dossier : %d jeux déjà écrits, tous de cette version\n", length(f)))
}

etat <- etat_arbre(RACINE)
cat("\n=== T0 : consignation ===\n")
cat(sprintf("Plateforme : %s ; %s ; BLAS %s ; LAPACK %s ; calcul séquentiel\n", R.version.string, R.version$platform,
            extSoftVersion()[["BLAS"]], La_library()))
if (etat$consigne) {
  cat(sprintf("Arbre : %s ; fichiers modifiés ou non suivis (git status --porcelain) : %d\n", etat$tete, length(etat$modifies)))
} else {
  cat(sprintf("Arbre : %s ; état de l'arbre non consigné\n", etat$motif))
}
cat(sprintf("Empreintes : code de tablexp %s ; script %s\n", VERSION[["moteur"]], VERSION[["script"]]))
cat(sprintf("Paramètres : %s jeux (%s) ; %g réplications ; niveau %.2f%s\n", paste(JEUX, collapse = ", "),
            paste(names(JEUX), collapse = ", "), REPLICATIONS, NIVEAU, if (ESSAI) " ; ESSAI, aucune mesure à retenir" else ""))
controler_dossier()

if (CALCUL) {
  touches <- grepl("^(R/|DESCRIPTION|NAMESPACE|tests/mesures/constat_couverture_bootstrap)", substring(etat$modifies, 4L))
  if (MODE == "calcul" && (!etat$consigne || any(touches)))
    stop("calcul : arbre non consigné, ou moteur ou script modifiés ; le constat se calcule sur un commit")
  dir.create(DOSSIER, showWarnings = FALSE, recursive = TRUE)
  relever_replications()
  t0 <- proc.time()[["elapsed"]]
  faits <- 0L
  for (r in RANGS) {
    f <- fichier_jeu(SCENARIO, r)
    if (file.exists(f)) { lire_jeu(SCENARIO, r); next }
    d <- jeu_de(SCENARIO, r)
    variantes <- lapply(stats::setNames(nm = VARIANTES(SCENARIO)), function(v)
      mesurer(SCENARIO, r, d, if (v == "contrats") ROLES[names(ROLES) != "id_tete"] else ROLES))
    provisoire <- paste0(f, ".", Sys.getpid())
    saveRDS(list(scenario = SCENARIO, r = r, version = VERSION, variantes = variantes), provisoire)
    if (!file.rename(provisoire, f)) stop("écriture de ", f)
    faits <- faits + 1L
    if (faits %% 25L == 0L) {
      cat(sprintf("  %s, jeu %d : %d calculés, %.2f s par jeu\n", SCENARIO, r, faits, (proc.time()[["elapsed"]] - t0) / faits))
      flush(stdout())
    }
  }
  duree <- proc.time()[["elapsed"]] - t0
  cat(sprintf("%s, jeux %d à %d : %d calculés, %d déjà écrits ; %.1f s%s\n", SCENARIO, min(RANGS), max(RANGS), faits,
              length(RANGS) - faits, duree, if (faits) sprintf(", %.2f s par jeu", duree / faits) else ""))
  verifier(sprintf("%s : chaque jeu demandé a son fichier", SCENARIO), all(file.exists(fichier_jeu(SCENARIO, RANGS))))
  bilan()
}

# --- agrégation ----------------------------------------------------------------------
if (!CALCUL) {
imprimer <- function(d) { o <- options(width = 250); print(d, row.names = FALSE); options(o) }
f1 <- function(x) ifelse(is.na(x), "", sprintf("%.1f", x))
moyenne_emc <- function(x) c(mean(x), if (length(x) > 1L) stats::sd(x) / sqrt(length(x)) else NA_real_)
# Couverture par tranche, en points, sur les jeux dont `inf` et `sup` (âges en
# lignes, jeux en colonnes) sont finis.
couverture <- function(inf, sup, age, bornes, vrai, moyen) {
  rendus <- colSums(is.na(inf)) == 0L
  g <- findInterval(age, bornes, rightmost.closed = TRUE)
  do.call(rbind, lapply(seq_len(length(bornes) - 1L), function(t) {
    k <- g == t
    part <- function(m) 100 * colMeans(m[k, rendus, drop = FALSE])
    v <- moyenne_emc(part(inf <= vrai & vrai <= sup)); m <- moyenne_emc(part(inf <= moyen & moyen <= sup))
    data.frame(tranche = t, ages = paste0(min(age[k]), "-", max(age[k])), jeux = sum(rendus), vraie = v[1L], emc_vraie = v[2L],
               moyenne = m[1L], emc_moyenne = m[2L], vraie_sous = mean(part(vrai < inf)), vraie_au_dessus = mean(part(vrai > sup)))
  }))
}
afficher <- function(titre, t) {
  cat(titre, "\n", sep = "")
  if (!t$jeux[1L]) return(cat("  aucun jeu\n"))
  imprimer(data.frame(ages = t$ages, jeux = t$jeux, loi_vraie = f1(t$vraie), EMC = f1(t$emc_vraie), cible_moyenne = f1(t$moyenne),
                      EMC_moy = f1(t$emc_moyenne), vraie_sous_borne = f1(t$vraie_sous), vraie_au_dessus = f1(t$vraie_au_dessus)))
}
COMPARAISONS <- NULL
for (sc in names(JEUX)) {
  rangs <- if (ESSAI) 1:50 else seq_len(JEUX[[sc]])
  rangs <- rangs[file.exists(fichier_jeu(sc, rangs))]
  complet <- !ESSAI && length(rangs) == JEUX[[sc]]
  cat(sprintf("\n=== %s : %d jeux sur %d%s ===\n", sc, length(rangs), JEUX[[sc]], if (complet) "" else " : INCOMPLET, règle d'arrêt non appliquée"))
  if (!length(rangs)) next
  jeux <- lapply(rangs, function(r) lire_jeu(sc, r))
  for (va in VARIANTES(sc)) {
    l <- lapply(jeux, function(j) j$variantes[[va]])
    refus <- vapply(l, `[[`, "", "refus")
    ok <- l[is.na(refus)]
    cat(sprintf("-- tirage par %s : construction d'origine refusée pour %d jeux sur %d (%.1f %%)%s\n", va, sum(!is.na(refus)), length(l),
                100 * mean(!is.na(refus)), if (all(is.na(refus))) "" else paste0(" : ", paste(names(table(refus)), table(refus), collapse = " ; "))))
    if (!length(ok)) next
    if (!all(vapply(ok, `[[`, "", "unite") == if (va == "tetes") "tete" else "contrat")) stop("unité tirée inattendue")
    colonne <- function(nom) do.call(cbind, lapply(ok, `[[`, nom))
    age <- ok[[1L]]$age
    if (!all(vapply(ok, function(j) identical(j$age, age), NA))) stop("âges différents d'un jeu à l'autre")
    vrai <- LOI_VRAIE$qx[match(age, LOI_VRAIE$age)]
    Q <- colonne("qx"); moyen <- rowMeans(Q)
    part <- vapply(ok, function(j) j$replications$part_refusee, 0)
    ev <- vapply(ok, `[[`, 0L, "evenements")
    rendus <- vapply(ok, function(j) !anyNA(j$borne_inf), NA)
    cat(sprintf("   événements : %.0f en moyenne (%d à %d) ; part refusée : moyenne %.1f %%, médiane %.1f %%, maximum %.1f %% ; intervalles rendus : %d jeux sur %d\n",
                mean(ev), min(ev), max(ev), 100 * mean(part), 100 * stats::median(part), 100 * max(part), sum(rendus), length(ok)))
    motifs <- do.call(rbind, lapply(ok, `[[`, "motifs"))
    if (nrow(motifs)) {
      m <- tapply(motifs$nombre, paste(motifs$module, motifs$motif, sep = "/"), sum)
      cat("   réplications refusées par motif : ", paste(names(m), m, collapse = " ; "), "\n", sep = "")
    }
    INF <- colonne("borne_inf"); SUP <- colonne("borne_sup")
    cv <- function(inf, sup, j = rep(TRUE, length(ok)))
      couverture(inf[, j, drop = FALSE], sup[, j, drop = FALSE], age, TRANCHES[[sc]], vrai, moyen)
    t <- cv(INF, SUP)
    afficher("   Couverture (%), intervalles rendus par le moteur", t)
    k <- REFERENCES$scenario == sc & REFERENCES$variante == va
    if (complet && any(k)) COMPARAISONS <- rbind(COMPARAISONS, cbind(REFERENCES[k, ], t[match(REFERENCES$tranche[k], t$tranche), c("ages", "vraie", "emc_vraie")]))
    if (sc == "C3") {
      L1 <- colonne("libre_inf"); L2 <- colonne("libre_sup")
      afficher("   Couverture (%), sans seuil : bornes sur les réplications utiles, quelle que soit la part refusée", cv(L1, L2))
      classe <- cut(100 * part, c(0, 5, 10, 25, 40, 100), include.lowest = TRUE)
      for (cl in levels(classe)) if (any(classe == cl))
        afficher(sprintf("   Sans seuil, part refusée dans %s %% (descriptif)", cl), cv(L1, L2, classe == cl))
    }
  }
}

cat("\n=== Règle d'arrêt (fixée d'avance) ===\n")
if (is.null(COMPARAISONS)) {
  cat("Aucun scénario complet parmi C1, C2 et C4 : règle non appliquée.\n")
} else {
  co <- COMPARAISONS
  co$ecart <- co$vraie - co$ref
  co$seuil <- 3 * sqrt(co$emc_vraie^2 + co$emc_ref^2)
  co$depasse <- !(abs(co$ecart) <= co$seuil)
  imprimer(data.frame(scenario = co$scenario, tirage = co$variante, ages = co$ages, couverture = sprintf("%.2f", co$vraie),
                      EMC = sprintf("%.2f", co$emc_vraie), reference = co$ref, EMC_ref = co$emc_ref, ecart = sprintf("%+.2f", co$ecart),
                      seuil = sprintf("%.2f", co$seuil), depasse = ifelse(co$depasse, "OUI", "non")))
  if (!verifier(sprintf("%d comparaison(s) sur 7 : aucun écart à la référence au-delà de 3 erreurs de Monte-Carlo", nrow(co)),
                if (any(co$depasse)) sprintf("%d dépassement(s)", sum(co$depasse)) else TRUE))
    cat("ARRÊT : tableaux à rapporter à actuary, sans relancer sous une autre graine.\n")
}
cat("Statut : constat de simulation ; EMC due au nombre de jeux. Aucune couverture n'est garantie.\n")
bilan()
}
