# -----------------------------------------------------------------------------
#  tests/mesures/constat_biais_lissage_quadratique.R : constat de simulation
#  hors CI du biais de lissage de wh_quadratique aux bords (issue #426,
#  M710 ; spécification d'actuary-approfondi, commentaire 7425776614 de
#  #426, étape (3′)(a) de B49 ; décisions du mainteneur : 5 000 jeux, loi
#  PERKS stylisée acceptée ; étape (3′)(b) de B49).
#
#  Origine : le corps de #426 signale qu'aux bords de la plage la table
#  lissée par wh_quadratique s'écarte de la loi vraie, sans signal du
#  moteur. La spécification 7424997175 de #426 en donne la forme exacte :
#  g = H q̂, H = (W + h K'K)^-1 W reproduit tout polynôme de degré au plus
#  z - 1 ; conditionnellement aux poids, E[g] - q = (H - I) q (« biais de
#  lissage », CONTEXT.md). Le présent constat mesure, sur huit scénarios, la
#  fréquence des refus de la table, le signe de l'erreur moyenne de g/q aux
#  âges 20 et 90, la conformité aux hypothèses du biais de lissage, l'effet
#  de sélection par le refus et l'effondrement parmi les tables acceptées.
#
#  Plan commun (spécification, § 1.1) : portefeuille et construction de
#  R15 (uniforme, n = 1e5, moitié d'hommes, entrée 20 à 75 ans, origine
#  2005-01-01, période 2015-2024 ; décès : table de la loi k, facteurs H =
#  1, F = 0,6 ; rachat constant 5 %, facteurs 1 ; rôles de R15 ; plan
#  vivant -> décès, segmentation sexe, délai 0, exposition
#  dernier_anniversaire sans année, brut poisson et binomial à 0,95) ;
#  aucune graine dans le plan. Lois (§ 1.2) : GM (loi de R15), PERKS
#  (décélération marquée, ψ = 0,1 ; loi stylisée, non calibrée, aucune
#  référence invoquée pour ses paramètres), QUAD (témoin, degré 2).
#  Scénarios (§ 1.3 ; wh_quadratique, plage 20 à 90, critère déclaré) :
#      S1  GM     z = 3  h = 1e4  exposition  (R15)
#      S2  GM     z = 4  h = 1e4  exposition
#      S3  GM     z = 3  h = 1e6  exposition
#      S4  GM     z = 2  h = 1e4  exposition
#      S5  GM     z = 3  h = 1e4  uniforme
#      S6  PERKS  z = 3  h = 1e4  exposition
#      S7  QUAD   z = 3  h = 1e4  exposition  (témoin)
#      S8  QUAD   z = 3  h = 1e4  uniforme    (témoin)
#  Jeux : 2 000 (GM), 2 000 (PERKS), 1 000 (QUAD), soit 5 000 ; un même
#  jeu sert à tous les plans de sa loi (nombres aléatoires communs ; chaque
#  scénario est estimé marginalement). Âges restitués 20, 21, 22, 55, 88,
#  89, 90 ; lecture aux seuls âges 20 et 90.
#
#  Passage par le moteur (§ 1.4 ; tests/mesures/outils_biais_lissage.R) :
#  construire_table() sans lissage donne l'exposition et l'étape brut ;
#  chaque plan passe par calculer_lissage() avec les arguments de
#  construire_table() (table ou refus, motif) ; le chemin direct
#  (lisser_quadratique() par sexe, sur q̂, E^i et les poids du moteur) donne
#  l'ajustement d'une réplique refusée comme d'une acceptée, et (H_r q)/q
#  sur la loi vraie. Décomposition exacte : g_r - q = (H_r - I) q + H_r (q̂_r
#  - q). Précondition par jeu : 71 cellules par sexe à l'état defini, E^i >
#  0 ; sinon le jeu compte en grille_incomplete et est exclu de tous les
#  plans.
#
#  Statuts et erreurs, jamais confondus (spécification, § 6) :
#   - (H_r q)/q : identité exacte évaluée par approximation numérique (QR
#     dqrdc2) ; (H - I) q = 0 sous S7 et S8 : résultat exact ;
#   - hq_prevision, hq_moyen : constat de simulation (aléa des poids seul),
#     erreur de Monte-Carlo hq_sd / sqrt(n) ;
#   - sd_asym : calcul exact sous le modèle binomial à exposition initiale
#     donnée et à poids traités comme fixés ; l'approximation tient à ces
#     hypothèses (E^i non entières, poids dépendant de E^i), et sd_all la
#     mesure ;
#   - fréquences de refus et d'effondrement : constats de simulation,
#     intervalle de Clopper-Pearson à 95 % (couverture >= 95 %) ;
#   - m_all, m_acc, m_ref, residu : constats de simulation, intervalle
#     asymptotique (TCL), niveau simultané par Bonferroni (borne) ;
#     médianes : intervalle par statistiques d'ordre ; L4 (Welch) :
#     asymptotique ;
#   - sd_all (erreur d'estimation d'une table à cette exposition) est
#     distincte de emc_all = sd_all / sqrt(n) (erreur de Monte-Carlo, due
#     au nombre de jeux).
#  Aucune conclusion « établie ».
#
#  Règle de lecture (FIXÉE ET COMMITÉE AVANT TOUT PASSAGE ; spécification,
#  § 4 ; tout changement après un essai se déclare et revient à actuary et
#  au mainteneur ; libellés exacts et code : lire_biais_lissage() de
#  outils_biais_lissage.R, testée branche par branche par
#  tests/unitaires/test_biais_lissage_quadratique.R, U5) :
#   (L0) contrôle T1 à T4 en échec : code de sortie non nul, chaque ligne
#        « lecture suspendue (contrôle <Tk> en échec) » ; grille_incomplete
#        > 0, ajustement de rang déficient ou motif autre que les deux
#        attendus : lecture sur les ajustements calculés, suffixe « ; à
#        remonter à actuary (<décompte>) » à chaque verdict du scénario ;
#        le décompte s'écrit en codes ASCII, termes nuls omis : «
#        grille_incomplete = n, rang_deficient = n, autres_motifs = n »
#        (rang_deficient : nombre de tables dont un sexe est de rang < 71) ;
#        plusieurs contrôles en échec sont joints par « , » (« contrôle T2,
#        T4 en échec ») ; un motif autre que les deux attendus fait aussi
#        échouer T4 (« table produite <=> ni l'un ni l'autre »), de sorte que
#        la suspension l'emporte alors sur le suffixe ;
#   (L1) refus de la table, Clopper-Pearson à 95 %, sans correction de
#        multiplicité : « aucun refus constaté (borne supérieure de
#        Clopper-Pearson …) », « refus constaté, minoritaire » (ic_sup <
#        0,5), « refus constaté, majoritaire » (ic_inf > 0,5), « refus
#        constaté, proportion non située par rapport à 1/2 » ; aucun jeu à
#        grille complète -> « non lisible (aucun jeu à grille complète) » ;
#   (L2) residu ± z_B emc_residu, z_B = qnorm(1 - 0,05 / 64) : 0 dedans ->
#        « compatible avec le biais de lissage attendu » ; sinon « écart au
#        biais de lissage attendu constaté (résidu positif | négatif) : à
#        remonter à actuary avant docwriter » ; moins de 2 ajustements
#        calculés -> « non lisible (moins de 2 ajustements calculés) » (L2 et
#        L3, sans complément) ;
#   (L3) m_all ± z_B emc_all : > 1 « surestimation moyenne constatée », < 1
#        « sous-estimation moyenne constatée », sinon « signe non résolu par
#        la simulation (erreur Monte-Carlo) » ; complément selon le signe de
#        hq_prevision - 1 : « , de même signe que le biais attendu » ou « ,
#        de signe contraire au biais attendu : à remonter à actuary avant
#        docwriter » ; prévision absente ou égale à 1 -> « , biais attendu
#        non situé (prévision absente ou égale à 1) : à remonter à actuary
#        avant docwriter » ; S7 et S8 (témoins) : « ; biais attendu nul (résultat
#        exact) », plus « : à remonter à actuary avant docwriter » si un
#        signe est constaté ;
#   (L4) n_acc < 2 ou n_ref < 2 : « effet de sélection non mesurable (moins
#        de 2 tables acceptées ou refusées) » ; sinon intervalle de Welch de
#        m_acc - m_ref à z = qnorm(1 - 0,05 / (2 m4)), m4 lignes
#        mesurables : « effet de sélection constaté : moyenne des tables
#        acceptées supérieure | inférieure à celle des refusées » ou « effet
#        de sélection non constaté » ; m_acc - m_all, med_acc et med_all
#        restitués avec le verdict ;
#   (L5) « sans objet (aucune table acceptée) », « aucune table acceptée à
#        g < q/100 constatée (borne supérieure de Clopper-Pearson …) », «
#        tables acceptées à g < q/100 constatées : k sur n_acc [ic_inf ;
#        ic_sup] ».
#  Jamais « établi » ; aucune généralisation hors des huit scénarios ;
#  médianes et âges 21, 22, 55, 88, 89 descriptifs, sans verdict ;
#  prédiction préenregistrée pour S2 : « signe non résolu » aux deux âges.
#
#  Prévision (mode `prevision`, spécification, § 5) : jeux 1 à 100 de
#  chaque loi, poids et loi vraie seuls (aucun g, aucun refus lu) ;
#  hq_moyen, hq_sd et sd_asym aux âges 20 et 90, reportés à 17 chiffres dans
#  PREVISION ci-dessous et commités avec la règle avant tout passage ; le
#  mode `passage` les recalcule sur les mêmes jeux (mêmes graines, même
#  usage : pas un réemploi) et contrôle leur égalité à 1e-9 près (T3).
#
#  Graines (plage [22271200 ; 22301199], déclarée dans
#  tests/controles/graines_admises.csv ; graine_biais_lissage() de l'aide) :
#  jeu r de la loi k sous 22271200 + 10000 (k - 1) + (r - 1), k = 1 GM, 2
#  PERKS, 3 QUAD, r de 1 à 10000 ; aucune graine de plan. Générateur du
#  simulateur : Mersenne-Twister, Inversion, Rejection, sous graine locale
#  (consigné en T0). Le script n'appelle jamais set.seed().
#
#  Essais antérieurs, déclarés et datés (aucun ne restitue de taux, de g/q
#  ni de décompte de refus d'une réplique de la plage) :
#   - essais d'actuary-approfondi pour la spécification (04/12/2026, copie
#     git archive 3e30499) : jeu d'essai sous la graine 7 (hors plage ;
#     identités identical() de calculer_lissage() et du chemin direct,
#     coûts, essais de structure des lois) ; jeu de référence de R15 (graine
#     20261016, hors plage ; prévisions déterministes (Hq)/q de la
#     spécification, § 1.3, et écarts-types binomiaux à poids fixés du § 2.1) ;
#   - essais de coder-approfondi (04/12/2026, arbres e77bc22 puis 0cf3a13
#     (le second ne change que tests/reference/ et
#     tests/test_reproductibilite.R), plus les
#     fichiers du présent constat, avant le commit de la règle) : jeu sous
#     la graine 7 (hors plage ; forme de la sortie du simulateur et de
#     l'étape brut ; le plan de S4 sous construire_table() y lève un refus,
#     seule la classe de la condition a été affichée) ; réplique (1, 1)
#     (GM, jeu 1 de la plage) : durée, dimensions, booléens de concordance
#     T4 et T2 (S1) seuls ; réplique (3, 1) en mode prévision (QUAD, jeu
#     1) : écart maximal |(H q)/q - 1| (résultat exact du témoin) seul ;
#     batterie unitaire (U3 et U4 sur la réplique (1, 1) : booléens seuls) ;
#     mode `essai` 2 (jeux 1 et 2 de chaque loi : durées et booléens seuls) ;
#     mode `prevision` (jeux 1 à 100 de chaque loi : poids et loi vraie
#     seuls) ;
#   - vérification d'actuary-approfondi (05/12/2026, étape (3′)(c), copie
#     git archive 0cf3a13 plus les fichiers du présent constat ; MD5 du
#     script 2b4f5dfe8161cb0d7bc4274f065db787 avant cet ajout, de l'aide
#     de4f67f60266cee9e9646650af1df865) : mode `prevision` (jeux 1 à 100 de
#     chaque loi, poids et loi vraie seuls ; valeurs identiques à PREVISION
#     aux 17 chiffres) ; test unitaire du constat sous les locales C.UTF-8
#     et C (booléens seuls) ; (H q)/q recalculé par résolution directe des
#     équations normales sur les jeux de la graine 20261016 (hors plage)
#     sous les trois lois ;
#   - audit léger du 05/12/2026 (copie audit426) : mode `essai 2` (durées et
#     booléens, plus le décompte de grilles complètes, depuis remplacé en
#     mode essai par un booléen) ; mode `prevision` (PREVISION identique) ;
#     test unitaire du constat sous les locales C.UTF-8 et C ;
#   - reprise de coder-approfondi (05/12/2026, corrections de l'audit léger
#     et d'actuary-approfondi, avant le commit de la règle) : test unitaire
#     du constat sous les locales C.UTF-8 et C (booléens seuls) ; mode
#     `essai 2` (durées et booléens seuls).
#  Les jeux de ces essais restent dans le passage (non choisis sur leur
#  résultat).
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_biais_lissage_quadratique.R prevision
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_biais_lissage_quadratique.R passage
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_biais_lissage_quadratique.R essai [R]
#  prevision : jeux 1 à 100 de chaque loi, sans lecture ; passage : passage
#  complet (2 000, 2 000, 1 000 jeux), séquentiel, contrôles T0 à T6,
#  consigné en commentaire de la PR (plateforme, MD5 du script et de l'aide,
#  SHA du commit de la règle) ; essai : R jeux par loi (défaut 20, au plus
#  20), ESSAI SANS LECTURE : n'en sortent que les durées et les booléens des
#  contrôles (aucun décompte de refus, aucun g/q, aucune fréquence).
# -----------------------------------------------------------------------------

local({
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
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
sys.source(file.path(RACINE, "tests", "mesures", "outils_biais_lissage.R"), envir = globalenv())

# --- paramètres (spécification, § 2 et 5) -----------------------------------------
ARGS <- commandArgs(trailingOnly = TRUE)
MODE <- if (length(ARGS)) ARGS[1L] else ""
if (!(MODE %in% c("prevision", "passage", "essai")))
  stop("mode attendu : prevision, passage ou essai [R] (voir l'en-tête).", call. = FALSE)
R_ESSAI <- if (identical(MODE, "essai") && length(ARGS) >= 2L) as.integer(ARGS[2L]) else 20L
stopifnot(!is.na(R_ESSAI), R_ESSAI >= 1L, R_ESSAI <= 20L)
JEUX_PREVISION <- 1:100
JEUX_T2 <- 1:3
TOLERANCE_PREVISION <- 1e-9
R_PAR_LOI <- switch(MODE, prevision = setNames(rep(max(JEUX_PREVISION), 3L), NOMS_LOIS_BIAIS_LISSAGE),
                    passage = R_LOIS_BIAIS_LISSAGE,
                    essai = setNames(rep(R_ESSAI, 3L), NOMS_LOIS_BIAIS_LISSAGE))
LECTURE <- identical(MODE, "passage")

# Prévision commitée avant tout passage : par scénario, sexe et âge lu,
# nombre de jeux, moyenne et écart-type de (H_r q)/q et moyenne de
# l'écart-type binomial à poids fixés de g/q sur les jeux 1 à 100 de la loi, relevés
# par le mode prevision du 04/12/2026 (arbre 0cf3a13 plus les fichiers du
# présent constat, MD5 du script 9ce5a86e34466a1d641c6d25106c934f avant ce
# report, de l'aide de4f67f60266cee9e9646650af1df865 ; R 4.3.3,
# x86_64-pc-linux-gnu, BLAS et LAPACK de référence 3.12.0 ; 300 jeux à
# grille complète sur 300). Constat de simulation (aléa des poids seul) ; sd_asym :
# calcul exact sous le modèle binomial à exposition initiale donnée et à poids
# traités comme fixés (l'approximation tient à ces hypothèses : E^i non
# entières, poids dépendant de E^i ; sd_all la mesure). Pour S7 et S8, (H q)/q = 1 est un résultat
# exact ; les valeurs reportées en sont l'évaluation numérique (|écart| <=
# 3,2e-13), sans lecture (L3, branche temoin).
PREVISION <- data.frame(
  scenario = rep(SCENARIOS_BIAIS_LISSAGE$scenario, each = 4L),
  sexe = rep(rep(SEXES_BIAIS_LISSAGE, each = 2L), 8L),
  age = rep(AGES_LUS_BIAIS_LISSAGE, 16L),
  n = c(100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L,
        100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L, 100L),
  hq_moyen = c(
    1.2715624592418624, 0.91430148657439625, 1.268483825611316, 0.90441305450745391,
    0.97713616535126102, 0.99230954986462072, 0.97749953984040694, 0.99090615569723495,
    12.984840599272962, 0.70464171377678742, 12.687137724906501, 0.68679428508008478,
    -2.9706396078587143, 0.52692336760957215, -2.9963942358415725, 0.50721791856488874,
    1.0911677086200222, 0.97610820925249675, 1.0911677086200335, 0.97610820925249764,
    1.2002240930409318, 1.0272645398399494, 1.1983767293663425, 1.0285902112833676,
    0.99999999999987144, 1.0000000000000033, 1.0000000000000695, 0.99999999999999656,
    0.99999999999992906, 1.0000000000000062, 1.000000000000314, 1.0000000000000071),
  hq_sd = c(
    0.0035890140114438088, 0.001770099808142397, 0.0035494891683018064, 0.0020934223344984495,
    0.00041444239351976327, 0.0002810811395617978, 0.00035898945734713671, 0.00038256115326511334,
    0.11440379240186362, 0.0026624692531588409, 0.12075981669199175, 0.0029589186436350078,
    0.046706670457469908, 0.0026477428202936379, 0.048600180321671738, 0.0030121890971211134,
    0, 0, 0, 0,
    0.0031207857676488642, 0.00047006797354204517, 0.0025125322068695584, 0.00049462938001553934,
    5.7892180875148712e-13, 4.0838130795092113e-14, 5.3379588507204765e-13, 5.2020537179946878e-14,
    0, 0, 0, 0),
  sd_asym = c(
    1.1635388346717233, 0.068731283730628187, 0.90260892372570067, 0.056252491934505579,
    1.8753115619489324, 0.13553160771460684, 1.453583377688767, 0.11637000940932922,
    0.94812039223850586, 0.028874809002962663, 0.73928092069210338, 0.022676087664298579,
    0.58477625751883067, 0.018065338467659845, 0.45276000129337157, 0.013933643664521454,
    1.8375952604040742, 0.14968235029467139, 1.423820786105888, 0.13869847244923655,
    1.1606736874585903, 0.10915952025264075, 0.90060098997931981, 0.088796650228666132,
    1.7810125484934667, 0.10156924026818727, 1.3790999701453652, 0.085819794501455701,
    2.1132187874050601, 0.19648158695367146, 1.634924445683855, 0.18183022064976812),
  stringsAsFactors = FALSE)

# --- T0 : consignation -------------------------------------------------------------
proc <- if (file.exists("/proc/cpuinfo")) sub("^.*:\\s*", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]) else NA
# Lecture git : statut = NA si `git` est absent (system2 échoue), code de sortie sinon
# (0 = réussite ; 128 hors dépôt git) ; la sortie standard seule ne le distingue pas.
lire_git <- function(...) {
  sortie <- suppressWarnings(tryCatch(system2("git", c("-C", RACINE, ...), stdout = TRUE, stderr = FALSE),
                                      error = function(e) NULL))
  if (is.null(sortie)) return(list(statut = NA_integer_, sortie = character(0)))
  statut <- attr(sortie, "status")
  list(statut = if (is.null(statut)) 0L else as.integer(statut), sortie = as.character(sortie))
}
git_tete <- lire_git("rev-parse", "HEAD")
git_etat <- lire_git("status", "--porcelain")
arbre_consigne <- identical(git_tete$statut, 0L) && identical(git_etat$statut, 0L) && length(git_tete$sortie) > 0L
arbre <- if (arbre_consigne) git_tete$sortie[1L] else NA_character_
modifs <- if (arbre_consigne) git_etat$sortie else character(0)
cat(sprintf("\n=== T0 : consignation (mode %s%s) ===\n", MODE, if (identical(MODE, "essai")) ", ESSAI SANS LECTURE" else ""))
cat(sprintf("Plateforme : %s ; %s ; processeur %s ; BLAS %s ; LAPACK %s ; calcul séquentiel\n",
            R.version.string, R.version$platform, proc, extSoftVersion()[["BLAS"]], La_library()))
if (arbre_consigne) {
  cat(sprintf("Arbre : %s ; fichiers modifiés ou non suivis (git status --porcelain) : %d\n", arbre, length(modifs)))
} else if (is.na(git_tete$statut) || is.na(git_etat$statut)) {
  cat("Arbre : git indisponible ; état de l'arbre non consigné\n")
} else {
  cat(sprintf("Arbre : hors dépôt git (git rev-parse HEAD, code %s ; git status --porcelain, code %s) ; état de l'arbre non consigné\n",
              git_tete$statut, git_etat$statut))
}
if (length(modifs)) cat(paste0("  ", modifs, collapse = "\n"), "\n")
# Passage seul (#468, décision du mainteneur du 06/12/2026) : l'état de l'arbre doit être consigné ;
# en essai et en prevision, affichage seul.
if (identical(MODE, "passage"))
  verifier("T0 état de l'arbre consigné (git rev-parse HEAD et git status --porcelain réussis ; #468, décision du mainteneur du 06/12/2026)",
           arbre_consigne)
cat(sprintf("Empreintes MD5 : script %s ; aide outils_biais_lissage.R %s ; tablexp %s\n",
            unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "constat_biais_lissage_quadratique.R"))),
            unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "outils_biais_lissage.R"))),
            as.character(utils::packageVersion("tablexp"))))
cat(sprintf("Paramètres : jeux par loi %s ; prévision sur les jeux %d à %d ; z_B = %.4f\n",
            paste(names(R_PAR_LOI), R_PAR_LOI, sep = " ", collapse = ", "), min(JEUX_PREVISION), max(JEUX_PREVISION),
            Z_B_BIAIS_LISSAGE))
cat(sprintf("Graines : jeu %d + 10000 (k - 1) + (r - 1) (k = 1 GM, 2 PERKS, 3 QUAD) ; aucune graine de plan ; RNGkind() de la session : %s\n",
            GRAINE_BIAIS_LISSAGE, paste(RNGkind(), collapse = ", ")))

# --- T1 : identités (jeu 1 de chaque loi) ; générateurs consignés (T0) ------------------
cat("\n=== T1 : identités (jeu 1 de chaque loi) ===\n")
controles <- c(T1 = TRUE, T2 = TRUE, T3 = TRUE, T4 = TRUE)
lois <- lois_biais_lissage()
for (k in 1:3) {
  j1 <- simuler_portefeuille(loi_biais_lissage(k), PF_BIAIS_LISSAGE, PERIODE_BIAIS_LISSAGE, graine_biais_lissage(k, 1L))
  sim <- attr(j1, "simulation")
  cat(sprintf("  Générateur consigné (T0), %s : %s (graine %d)\n", NOMS_LOIS_BIAIS_LISSAGE[k],
              paste(sim$generateur, collapse = ", "), sim$graine))
  eff <- sim$loi_vraie$effective
  ident <- vapply(SEXES_BIAIS_LISSAGE, function(s) {
    e <- eff[eff$cause == "deces" & eff$sexe == s, , drop = FALSE]
    attendu <- pmin(FACTEURS_BIAIS_LISSAGE[[s]] * lois[[k]]$qx[match(e$age, lois[[k]]$age)], 1)
    isTRUE(all.equal(e$qx, attendu, tolerance = 0)) && setequal(e$age, 0:120)
  }, NA)
  controles[["T1"]] <- verifier(sprintf("T1 %s : loi vraie effective = min(f_s q_x, 1) de la table (all.equal, tolerance = 0, F et H) ; graine consignée = graine_biais_lissage(%d, 1)",
                                        NOMS_LOIS_BIAIS_LISSAGE[k], k),
                                all(ident) && identical(sim$graine, graine_biais_lissage(k, 1L))) && controles[["T1"]]
}

# --- T2 : de bout en bout (jeux 1 à 3 de chaque loi ; essai et passage) -----------------
if (!identical(MODE, "prevision")) {
  cat("\n=== T2 : construire_table() avec l'étape lissage contre calculer_lissage() ===\n")
  t2 <- proc.time()[["elapsed"]]
  for (k in 1:3) {
    jt <- JEUX_T2[JEUX_T2 <= R_PAR_LOI[[k]]]
    ok <- vapply(jt, function(r) all(bout_en_bout_biais_lissage(k, r)), NA)
    controles[["T2"]] <- verifier(sprintf("T2 %s : jeux %s, chaque plan de la loi : étape identical() (parametres, resultat) ou même motif et même message",
                                          NOMS_LOIS_BIAIS_LISSAGE[k], paste(jt, collapse = ", ")), all(ok)) &&
      controles[["T2"]]
  }
  DUREE_T2 <- proc.time()[["elapsed"]] - t2
  cat(sprintf("  Durée de T2 : %.1f s\n", DUREE_T2))
}

# --- répliques ---------------------------------------------------------------------------
cat(sprintf("\n=== Répliques (mode %s) ===\n", MODE))
t_debut <- proc.time()[["elapsed"]]
repliques <- list(); duree_par_jeu <- numeric(0)
for (k in 1:3) {
  R <- R_PAR_LOI[[k]]
  t_k <- proc.time()[["elapsed"]]
  for (r in seq_len(R)) {
    repliques[[length(repliques) + 1L]] <- replique_biais_lissage(k, r, lire_taux = !identical(MODE, "prevision"))
    if (LECTURE && r %% 250L == 0L)
      cat(sprintf("  %s : %d jeux, %.1f s\n", NOMS_LOIS_BIAIS_LISSAGE[k], r, proc.time()[["elapsed"]] - t_k))
  }
  duree_par_jeu[NOMS_LOIS_BIAIS_LISSAGE[k]] <- (proc.time()[["elapsed"]] - t_k) / R
  cat(sprintf("  %s : %d jeux, %.1f s, %.3f s par jeu\n", NOMS_LOIS_BIAIS_LISSAGE[k], R, proc.time()[["elapsed"]] - t_k,
              duree_par_jeu[[NOMS_LOIS_BIAIS_LISSAGE[k]]]))
}
pile <- empiler_biais_lissage(repliques)
grilles <- vapply(repliques, `[[`, NA, "grille_complete")
if (identical(MODE, "essai")) {
  cat(sprintf("Jeux à grille complète, tous : %s\n", all(grilles)))
} else {
  cat(sprintf("Jeux à grille complète : %d sur %d\n", sum(grilles), length(grilles)))
}

# --- T3 : prévision ------------------------------------------------------------------------
if (!identical(MODE, "essai")) {
  cat("\n=== T3 : prévision, jeux 1 à 100 de chaque loi (constat de simulation ; sd_asym : exact par jeu sous le modèle binomial à poids fixés) ===\n")
  prev <- resumer_prevision_biais_lissage(pile$cellules, JEUX_PREVISION)
  o <- options(width = 200); print(format(prev, digits = 6), row.names = FALSE); options(o)
  cat("Colonnes : n (ajustements de rang plein), hq_moyen et hq_sd (moyenne et écart-type de (H_r q)/q ; erreur de Monte-Carlo",
      "hq_sd / sqrt(n)), sd_asym (moyenne de l'écart-type de g/q, exact par jeu sous le modèle binomial à exposition initiale donnée et à poids traités comme fixés).\n")
  cat("Prévision à reporter dans PREVISION (17 chiffres) :\n")
  vec <- function(v, fmt) paste(vapply(split(sprintf(fmt, v), ceiling(seq_along(v) / 4L)), paste, "", collapse = ", "),
                               collapse = ",\n    ")
  cat("PREVISION <- data.frame(\n")
  cat(sprintf("  scenario = rep(SCENARIOS_BIAIS_LISSAGE$scenario, each = 4L),\n  sexe = rep(rep(SEXES_BIAIS_LISSAGE, each = 2L), 8L),\n  age = rep(AGES_LUS_BIAIS_LISSAGE, 16L),\n"))
  cat(sprintf("  n = c(%s),\n", paste(sprintf("%dL", prev$n), collapse = ", ")))
  cat(sprintf("  hq_moyen = c(\n    %s),\n", vec(prev$hq_moyen, "%.17g")))
  cat(sprintf("  hq_sd = c(\n    %s),\n", vec(prev$hq_sd, "%.17g")))
  cat(sprintf("  sd_asym = c(\n    %s),\n", vec(prev$sd_asym, "%.17g")))
  cat("  stringsAsFactors = FALSE)\n")
  ordre <- identical(prev[c("scenario", "sexe", "age")], PREVISION[c("scenario", "sexe", "age")])
  verifier("T3 lignes de la prévision dans l'ordre de PREVISION (scénario, sexe, âge)", ordre)
  if (LECTURE) {
    fixee <- !anyNA(PREVISION[c("n", "hq_moyen", "hq_sd", "sd_asym")])
    controles[["T3"]] <- verifier("T3 prévision commitée avant le passage (PREVISION sans NA)", fixee)
    if (fixee)
      controles[["T3"]] <- verifier(sprintf("T3 prévision recalculée sur les jeux 1 à 100 égale à PREVISION à %.0e près (absolu) ; n identiques",
                                            TOLERANCE_PREVISION),
                                    ordre && identical(as.integer(prev$n), as.integer(PREVISION$n)) &&
                                      isTRUE(proche(unlist(prev[c("hq_moyen", "hq_sd", "sd_asym")]),
                                                    unlist(PREVISION[c("hq_moyen", "hq_sd", "sd_asym")]), rel = 0,
                                                    abs = TOLERANCE_PREVISION))) && controles[["T3"]]
  }
}

# --- T4 : concordance sur tous les jeux (essai et passage) -----------------------------------
if (!identical(MODE, "prevision")) {
  cat("\n=== T4 : concordance (zéro discordance exigée) ===\n")
  tb <- pile$tables
  for (cc in c("c_identique", "c_rang", "c_hors", "c_acceptee")) {
    libelle <- switch(cc,
      c_identique = "table produite => identical(g du chemin direct, qx) et identical(w, poids), chaque sexe",
      c_rang = "motif rang_deficient <=> un rang < 71",
      c_hors = "motif taux_hors_domaine <=> aucun rang déficient et un g hors de ]0, 1[",
      c_acceptee = "table produite <=> ni l'un ni l'autre")
    controles[["T4"]] <- verifier(sprintf("T4 %s, %d tables de tous les jeux", libelle, nrow(tb)), all(tb[[cc]])) &&
      controles[["T4"]]
  }
}

# --- T5 : tables ; T6 : lecture (passage seul) -------------------------------------------------
if (LECTURE) {
  res <- resumer_biais_lissage(pile$tables, pile$cellules, PREVISION)
  o <- options(width = 250)
  cat("\n=== T5a : refus de la table, par scénario (constat de simulation ; Clopper-Pearson à 95 %) ===\n")
  print(format(res$t5a, digits = 4), row.names = FALSE)
  cat("\n=== T5b : g/q, par scénario, sexe et âge restitué (constat de simulation) ===\n")
  print(format(res$t5b, digits = 4), row.names = FALSE)
  options(o)
  cat("Colonnes : sd_all, erreur d'estimation d'une table à cette exposition ; emc_all = sd_all / sqrt(n), erreur de",
      "Monte-Carlo de m_all (nombre de jeux) ; sd_asym, moyenne de l'écart-type binomial à poids fixés, exact par jeu sous ces hypothèses, que sd_all mesure (sans verdict) ; residu = moyenne de",
      "(g_r - H_r q)/q ; hq_prevision : PREVISION (âges 20 et 90).\n")
  cat("\n=== T6 : lecture (règle fixée et commitée avant tout passage) ===\n")
  lec <- lire_biais_lissage(res$t5a, res$t5b, PREVISION, controles)
  for (i in seq_len(nrow(lec))) {
    l <- lec[i, ]
    ou <- if (is.na(l$sexe)) l$scenario else sprintf("%s %s %d", l$scenario, l$sexe, l$age)
    det <- if (identical(l$regle, "L4"))
      sprintf(" [m_acc - m_all = %.4f ; med_acc %.4f [%.4f ; %.4f] ; med_all %.4f [%.4f ; %.4f]]", l$ecart_acc_all,
              l$med_acc, l$med_acc_inf, l$med_acc_sup, l$med_all, l$med_inf, l$med_sup) else ""
    cat(sprintf("  (%s) %s : intervalle [%.4f ; %.4f] -> %s%s\n", l$regle, ou, l$inf, l$sup, l$verdict, det))
  }
  cat("Statut : constat de simulation ; intervalles de Clopper-Pearson (refus, effondrement), asymptotiques à niveau",
      "simultané par Bonferroni (L2, L3 : z_B sur 32 intervalles ; L4 : Welch, sur les lignes mesurables) ; erreur",
      "d'estimation (sd_all) distincte de l'erreur de Monte-Carlo (emc_all) ; médianes et âges 21, 22, 55, 88, 89",
      "descriptifs ; aucune généralisation hors des huit scénarios. Aucune conclusion « établie ».\n")
}

duree <- proc.time()[["elapsed"]] - t_debut
cat(sprintf("\nDurée totale des répliques : %.1f s\n", duree))
if (identical(MODE, "essai")) {
  passage <- sum(duree_par_jeu * R_LOIS_BIAIS_LISSAGE[names(duree_par_jeu)]) + DUREE_T2 * 3 / length(JEUX_T2[JEUX_T2 <= R_ESSAI])
  cat(sprintf("Extrapolation du passage (%s jeux, séquentiel, T2 compris) : %.0f s, soit %.2f h\n",
              paste(R_LOIS_BIAIS_LISSAGE, collapse = " + "), passage, passage / 3600))
}
bilan()
