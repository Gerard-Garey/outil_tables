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
#
#  -----------------------------------------------------------------------------
#  Constat de B76 (issue #648 ; M1266) : fermetures, wh_poisson à paramètre
#  déclaré, marge par quantile (#531). Spécification d'actuary-approfondi du
#  28/12/2026, docs/recherche/2026-12-28-b76-specification-531-648-actuary.md,
#  § 9, complété avant le passage par le § 9.7 (note du 29/12/2026), qui prévaut.
#  Modes séparés, suffixe _b76 ; rien ne change aux modes ci-dessus.
#
#  Scénarios (§ 9.1), nombres de portefeuilles FIXÉS D'AVANCE ; même générateur,
#  400 réplications, niveau 0,95 :
#   F1 à F4 : lissage de C2, puis Denuit-Goderniaux, Kannisto K1, Kannisto K2,
#        Coale-Kisker ; loi vraie de Gompertz-Makeham (GM) ; 300, les mêmes
#        portefeuilles et les mêmes tirages de têtes pour les quatre ;
#   F5 à F8 : idem ; loi vraie GM jusqu'à 80 ans, puis Kannisto raccordée en
#        niveau et en pente ; 300, les mêmes pour les quatre ;
#   P1, P2 : wh_poisson, 20 à 90 ans, z = 3, lambda déclaré 1e6 puis 1e10, 12 000
#        têtes ; loi vraie TH 00-02, q = 1 à partir de 110 ans ; 300 chacun ;
#   P3 : idem, lambda = 1e6, loi vraie GM ; 300 ;
#   M1 : SMR de C1, 2 100 têtes, loi vraie GM ; 1 000.
#  Marge dans tous les scénarios, sans construction de plus : calculer_marge(),
#  fonction du moteur, sur la table et les réplications utiles relevées ; niveaux
#  0,75 et 0,95, deux risques, trois rentes à échoir à 2 % (viagères à 65 et à 85
#  ans, temporaire de 45 à 64 ans).
#
#  Restitué (§ 9.2), avec l'EMC : couverture de l'intervalle par tranche d'âge et
#  part des portefeuilles dont la rente après marge atteint la cible (au moins en
#  longévité, au plus en décès), pour deux cibles : la loi vraie et la moyenne de
#  la méthode (moyenne des tables, ou des rentes avant marge, des portefeuilles
#  acceptés, y compris sans intervalle). Rentes de la loi vraie : mêmes âges et
#  même fin que la table (q = 1 à 120 ans en F ; en P et M1, arrêt à 90 ans des
#  deux côtés, à citer ainsi). Âges à l'état sans_dispersion : hors des tranches,
#  comptés à part, ni couverture ni lecture ; une tranche est nommée par ses âges
#  qui ont un intervalle. Constructions refusées, tables sans intervalle et marges
#  refusées : comptées par motif, jamais comme « non atteint » ; les parts portent
#  sur les autres, dont le nombre est imprimé.
#
#  EMC affichée : écart type entre portefeuilles / racine de n (n : portefeuilles
#  mesurés). EMC au niveau N, en points : racine(N (100 - N) / n).
#
#  Règle d'arrêt (FIXÉE AVANT TOUT PASSAGE ; § 9.3 et 9.7) :
#   R-a : M1, loi vraie, 4 comparaisons (rente viagère à 65 ans) : arrêt si
#        |c - c_ref| > 3 racine(EMC^2 + EMC_ref^2), EMC affichée, ou si une part
#        porte sur moins de 1 000 portefeuilles (les références ne comptent aucun
#        refus) ;
#   R-b : F1 à F8, moyenne de la méthode : arrêt si c + 3 EMC_regle < 90, où
#        EMC_regle est la plus petite de l'EMC affichée et de l'EMC au niveau 95,
#        ou si la grandeur est mesurée sur moins de 240 portefeuilles (convention) ;
#        pour chaque tranche au-delà de 85 ans et pour la marge à 0,95 (rente
#        viagère à 65 ans, deux risques), soit 48 comparaisons ; à moins de 48,
#        application partielle, jamais une règle passée.
#  Une grandeur non mesurable est un arrêt. Un arrêt renvoie le tableau entier à
#  actuary. Comparaisons à la loi vraie en F et en P : descriptives. Aucun arrêt
#  anticipé, aucune relance : l'agrégation n'imprime rien d'un scénario
#  incomplet, hors son décompte. Une seule agrégation, après tous les scénarios.
#  Lecture (§ 9.4 et 9.7) : colonnes `lecture`, à citer « ..., dans ce scénario » ;
#  « sous le niveau » si c + 3 EMC < niveau, EMC affichée ; « au-dessus » si
#  c - 3 EMC > niveau, avec la plus grande de l'EMC affichée et de l'EMC au niveau
#  (l'affichée s'annule à 100 %).
#  Interdit : classer les fermetures entre elles ; étendre à un autre
#  portefeuille, une autre loi, un autre lambda ou un autre niveau de marge.
#
#  Graines (plage [22562000 ; 22569999]), même construction que ci-dessus :
#  portefeuille r sous BASES_JEU + r (22562001 à 22564500), tirage des têtes 3000
#  plus loin (22565001 à 22567500) ; essais BASES_ESSAI + r, puis 300 plus loin
#  (22568001 à 22568600).
#
#  Usage : calcul_b76 | essai_b76 <scénario> <premier> <dernier> <dossier>, puis
#  agregation_b76 | agregation_essai_b76 <dossier>. Passage complet, depuis un
#  clone figé au commit retenu (une modification de R/ ou de ce script en cours de
#  route l'arrêterait), à relancer tel quel après une interruption :
#      { for d in 1 101 201; do for s in F1 F2 F3 F4 F5 F6 F7 F8 P1 P2 P3; do
#          echo $s $d $((d + 99)); done; done
#        for d in $(seq 1 100 901); do echo M1 $d $((d + 99)); done; } |
#      LC_ALL=C.UTF-8 xargs -P 3 -I{} sh -c \
#        'Rscript tests/mesures/constat_couverture_bootstrap.R calcul_b76 {} <dossier>'
#  Trois processus (-P 3) ; le résultat ne dépend ni de leur nombre, ni des blocs.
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
               "ou agregation | agregation_essai <dossier> ; suffixe _b76 pour F1 à F8, P1 à P3 et M1")
ARGS <- commandArgs(trailingOnly = TRUE)
MODE <- if (length(ARGS)) ARGS[1L] else ""
B76 <- grepl("_b76$", MODE)
MODE <- sub("_b76$", "", MODE)
FERMETURES <- c("denuit_goderniaux", "kannisto_k1", "kannisto_k2", "coale_kisker")
SCENARIOS_F <- paste0("F", 1:8)
JEUX <- if (B76) c(stats::setNames(rep(300L, 11L), c(SCENARIOS_F, "P1", "P2", "P3")), M1 = 1000L) else
  c(C1 = 1000L, C2 = 500L, C3 = 500L, C4 = 500L, C5 = 100L)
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
if (B76) {
  # Quatre fermetures d'une même loi vraie : mêmes graines, donc mêmes
  # portefeuilles et mêmes réplications.
  par_scenario <- function(f_gm, f_kannisto, p1, p2, p3, m1)
    stats::setNames(c(rep(f_gm, 4L), rep(f_kannisto, 4L), p1, p2, p3, m1), names(JEUX))
  BASES_JEU <- par_scenario(22562000L, 22562300L, 22562600L, 22562900L, 22563200L, 22563500L)
  BASES_ESSAI <- par_scenario(22568000L, 22568050L, 22568100L, 22568150L, 22568200L, 22568250L)
}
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

# --- paramètres de B76 (spécification, § 9) ------------------------------------------
if (B76) {
  TETES <- c(stats::setNames(rep(12000, 11L), names(JEUX)[1:11]), M1 = 2100)
  synthetique <- function(qx, nom)
    table_reference(data.frame(age = 0:120, sexe = "ensemble", qx = qx, stringsAsFactors = FALSE), nom = nom, statut = "synthetique",
                    source = "loi vraie du constat de couverture (#648)", parametres = list(loi = nom))
  # Kannisto au-delà de 80 ans : logit(m) = logit(m_80) + pente (x - 80) ; la pente
  # reproduit la croissance de ln m de GM de 80 à 81 ans.
  m <- -log1p(-LOI_VRAIE$qx)
  pente <- log(m[82L] / m[81L]) / (1 - m[81L])
  kannisto <- synthetique(ifelse(0:120 <= 80, LOI_VRAIE$qx, -expm1(-stats::plogis(stats::qlogis(m[81L]) + pente * (0:120 - 80)))),
                          "Gompertz-Makeham puis Kannisto")
  th <- table_embarquee("TH 00-02")
  if (!identical(as.integer(th$age), 0:109)) stop("TH 00-02 : âges autres que 0 à 109")
  th <- synthetique(c(th$qx, rep(1, 11L)), "TH 00-02 prolongée par 1")
  LOIS_VRAIES <- stats::setNames(c(rep(list(LOI_VRAIE), 4L), rep(list(kannisto), 4L), list(th, th, LOI_VRAIE, LOI_VRAIE)), names(JEUX))
  fermer <- function(methode) {
    propres <- if (methode == "coale_kisker")
      list(age_terminal = 110, force_terminale = 0.9, provenance_force_terminale = "constat", decalage_debut_fenetre_pente = -4,
           decalage_fin_fenetre_pente = 3)
    else list(age_min_ajustement = 75, age_max_ajustement = 90)
    c(quadratique(40), list(fermeture = c(
      list(methode = methode, niveau = 0.95, cle_sexe = character(0), cle_segment = character(0), age_raccordement = 86,
           age_fin_table = 120, provenance_age_fin_table = "constat"), propres,
      list(ages_sensibilite = 65, taux_techniques = 0, convention_paiement = "a_echoir", variantes_age_fin_table = numeric(0),
           variante_methode = "aucune"))))
  }
  poisson_declare <- function(lambda)
    list(brut = laml$brut, lissage = list(methode = "wh_poisson", plage_ages = c(20, 90), ordre_difference = 3,
                                          critere_lissage = "declare", niveau = 0.95, parametre_lissage = lambda))
  ETAPES_SCENARIO <- c(stats::setNames(rep(lapply(FERMETURES, fermer), 2L), SCENARIOS_F),
                       list(P1 = poisson_declare(1e6), P2 = poisson_declare(1e10), P3 = poisson_declare(1e6), M1 = smr))
  TRANCHES <- c(stats::setNames(rep(list(c(40, 86, 91, 96, 106, 119)), 8L), SCENARIOS_F),
                stats::setNames(rep(TRANCHES["C5"], 3L), c("P1", "P2", "P3")), list(M1 = c(20, 90)))
  RENTES <- data.frame(rente = c("viagère à 65 ans", "viagère à 85 ans", "temporaire de 45 à 64 ans"), age = c(65, 85, 45),
                       duree = c(NA, NA, 20), stringsAsFactors = FALSE)
  TAUX_RENTE <- 0.02
  # Une ligne par marge : rente, risque, niveau.
  MARGES <- expand.grid(p = c(0.75, 0.95), risque = c("longevite", "deces"), k = seq_len(nrow(RENTES)), stringsAsFactors = FALSE)
  # Règle R-a (§ 9.3) : références hors du moteur, en points.
  REFERENCES_RA <- data.frame(p = c(0.75, 0.75, 0.95, 0.95), risque = rep(c("longevite", "deces"), 2L),
                              ref = c(77.0, 75.0, 95.7, 94.6), emc_ref = c(0.7, 0.7, 0.3, 0.4), stringsAsFactors = FALSE)
  EFFECTIF_RA <- 1000
  # Règle R-b (§ 9.3 et 9.7) : plancher en points, effectif minimal, comparaisons.
  PLANCHER_RB <- 90
  EFFECTIF_RB <- 240
  COMPARAISONS_RB <- 48L
  # Loi vraie et méthode de chaque scénario, pour l'en-tête des tableaux.
  libelle_f <- paste("lissage quadratique,", c("Denuit-Goderniaux", "Kannisto K1", "Kannisto K2", "Coale-Kisker"))
  LIBELLES <- stats::setNames(c(paste("Gompertz-Makeham ;", libelle_f), paste("Gompertz-Makeham puis Kannisto ;", libelle_f),
                                "TH 00-02 ; wh_poisson, lambda = 1e6", "TH 00-02 ; wh_poisson, lambda = 1e10",
                                "Gompertz-Makeham ; wh_poisson, lambda = 1e6", "Gompertz-Makeham ; SMR sur la loi vraie"), names(JEUX))
}

plan_de <- function(scenario, r)
  list(transition = list(depart = "vivant", arrivee = "deces"), periode = PERIODE, delai_declaration = 0,
       segmentation = character(0), graine = BASES[[scenario]] + DECALAGE_PLAN + r,
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                             usage_declare = character(0)),
       etapes = c(list(donnees = list(exclusions = character(0)),
                       exposition = list(convention = "dernier_anniversaire", par_annee = FALSE)),
                  ETAPES_SCENARIO[[scenario]], list(incertitude = list(replications = REPLICATIONS, niveau = NIVEAU))))
jeu_de <- function(scenario, r) {
  if (B76) LOI$deces$table <- LOIS_VRAIES[[scenario]]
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

# Rente k de RENTES sur une suite de q_x à partir de l'âge a0, par la fonction du moteur.
rente <- function(qx, a0, k)
  tablexp:::facteur_rente(qx, a0, RENTES$age[k], TAUX_RENTE, "a_echoir", if (!is.na(RENTES$duree[k])) RENTES$duree[k])$valeur[1L]
# Étape marge du moteur (calculer_marge()) sur la table de la construction et ses
# réplications utiles, une ligne par marge : motif du refus, ou rente après marge
# et facteur.
mesurer_marges <- function(table, repliques, bilan) {
  if ((if (is.null(repliques)) 0L else ncol(repliques)) != bilan$utiles) stop("relevé des réplications incomplet")
  if (!tablexp:::intervalle_produit(bilan)) repliques <- NULL
  l <- lapply(seq_len(nrow(MARGES)), function(j) {
    k <- MARGES$k[j]
    m <- tryCatch(
      tablexp:::calculer_marge(table, echelle = "intensite_quantile", cle_sexe = character(0), cle_segment = character(0), facteur = NULL,
                               provenance_facteur = "constat", taux_techniques = TAUX_RENTE, convention_paiement = "a_echoir",
                               usage_declare = character(0), quantile_niveau = MARGES$p[j], quantile_risque = MARGES$risque[j],
                               quantile_age = RENTES$age[k], quantile_duree = if (is.na(RENTES$duree[k])) numeric(0) else RENTES$duree[k],
                               quantile_taux = TAUX_RENTE, repliques = repliques, bilan = bilan)$resultat$quantile,
      refus_tablexp = function(e) e)
    if (inherits(m, "refus_tablexp"))
      return(data.frame(refus = paste(m$module, m$motif, sep = "/"), apres = NA_real_, facteur = NA_real_, stringsAsFactors = FALSE))
    data.frame(refus = NA_character_, apres = m$grandeur_apres, facteur = m$facteur_marge, stringsAsFactors = FALSE)
  })
  do.call(rbind, l)
}

# Résultat d'une construction : motif du refus, ou décomptes et, par âge, q_x,
# bornes du moteur (NA si aucun intervalle n'est rendu) et, sous C3, bornes sur
# toutes les réplications utiles.
mesurer <- function(scenario, r, d, roles) {
  RELEVE$q <- NULL
  x <- tryCatch(construire_table(d, roles, plan_de(scenario, r),
                                 tables_reference = if (scenario %in% c("C1", "C4", "M1")) list(vraie = LOI_VRAIE)),
                refus_tablexp = function(e) e)
  if (inherits(x, "refus_tablexp")) return(list(refus = paste(x$module, x$motif, sep = "/")))
  i <- x$etapes$incertitude
  v <- i$resultat$valeurs
  ex <- x$etapes$exposition$resultat$exposition
  p <- range(v$age)
  s <- list(refus = NA_character_, evenements = sum(ex$evenements[ex$age >= p[1L] & ex$age <= p[2L]]),
            unite = i$parametres$unite_tiree, unites = i$diagnostics$unites_tirees, replications = i$resultat$replications,
            motifs = i$resultat$refus, age = v$age, qx = v$qx, borne_inf = v$borne_inf, borne_sup = v$borne_sup)
  if (B76) {
    s$etat <- v$etat
    s$etat_incertitude <- v$etat_incertitude
    s$rentes_avant <- vapply(seq_len(nrow(RENTES)), function(k) rente(v$qx, v$age[1L], k), 0)
    s$marges <- mesurer_marges(x$table, do.call(cbind, RELEVE$q), i$resultat$replications)
  }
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
# Empreinte des données simulées : portefeuilles communs à F1 à F4, et à F5 à F8.
empreinte_jeu <- function(d) {
  f <- tempfile()
  on.exit(unlink(f))
  saveRDS(d, f, compress = FALSE)
  unname(tools::md5sum(f))
}
# Tous les jeux du dossier, quels que soient le scénario et la plage demandés.
controler_dossier <- function() {
  f <- list.files(DOSSIER, sprintf("^(essai_)?(%s)_[0-9]{4}[.]rds$", paste(names(JEUX), collapse = "|")), full.names = TRUE)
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
    empreinte <- if (B76) empreinte_jeu(d)
    variantes <- lapply(stats::setNames(nm = VARIANTES(SCENARIO)), function(v)
      mesurer(SCENARIO, r, d, if (v == "contrats") ROLES[names(ROLES) != "id_tete"] else ROLES))
    provisoire <- paste0(f, ".", Sys.getpid())
    saveRDS(c(list(scenario = SCENARIO, r = r, version = VERSION, variantes = variantes), if (B76) list(empreinte = empreinte)), provisoire)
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
imprimer <- function(d) { o <- options(width = 250); print(d, row.names = FALSE); options(o) }
f1 <- function(x) ifelse(is.na(x), "", sprintf("%.1f", x))
moyenne_emc <- function(x) c(mean(x), if (length(x) > 1L) stats::sd(x) / sqrt(length(x)) else NA_real_)
if (!CALCUL && !B76) {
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

# --- agrégation de B76 -----------------------------------------------------------------
if (!CALCUL && B76) {
# Lecture fixée d'avance (§ 9.4 et 9.7), c, emc et niveau en points, n portefeuilles
# mesurés ; « au-dessus » : la plus grande de l'EMC affichée et de l'EMC au niveau.
lire <- function(c, emc, n, niveau) {
  emc0 <- sqrt(niveau * (100 - niveau) / n)
  ifelse(is.na(c) | is.na(emc), "non mesurable",
         ifelse(c + 3 * emc < niveau, "sous le niveau",
                ifelse(c - 3 * pmax(emc, emc0) > niveau, "au-dessus du niveau", "compatible avec le niveau")))
}
# Lignes où la loi vraie est manquée et la moyenne de la méthode couverte (§ 9.7,
# point 9) ; fermee : la grandeur lit un âge d'au moins 86 ans d'une table fermée.
# Aucune phrase en M1.
signaler <- function(sc, noms, vraie, moyenne, fermee) {
  if (sc == "M1") return(invisible())
  k <- vraie == "sous le niveau" & moyenne %in% c("compatible avec le niveau", "au-dessus du niveau")
  for (f in c(TRUE, FALSE)) if (any(k & fermee == f))
    cat("   Loi vraie manquée, moyenne de la méthode couverte (", paste(noms[k & fermee == f], collapse = " ; "), ") : l'écart vient de la méthode ",
        if (f) "ou de la loi de fermeture" else "de lissage", ", non du tirage.\n", sep = "")
}
mesure <- function(x) { x <- x[!is.na(x)]; if (length(x)) c(moyenne_emc(x), length(x)) else c(NA, NA, 0) }
compter <- function(x) { t <- table(x); paste(names(t), t, collapse = " ; ") }
RA <- RB <- NULL
EMPREINTES <- list()
for (sc in names(JEUX)) {
  rangs <- if (ESSAI) 1:50 else seq_len(JEUX[[sc]])
  rangs <- rangs[file.exists(fichier_jeu(sc, rangs))]
  complet <- !ESSAI && length(rangs) == JEUX[[sc]]
  cat(sprintf("\n=== %s (%s) : %d portefeuilles sur %d%s ===\n", sc, LIBELLES[[sc]], length(rangs), JEUX[[sc]],
              if (complet) "" else if (ESSAI) " : ESSAI, règle d'arrêt non appliquée" else " : INCOMPLET, aucun résultat imprimé"))
  if (!length(rangs) || !(complet || ESSAI)) next
  jeux <- lapply(rangs, function(r) lire_jeu(sc, r))
  EMPREINTES[[sc]] <- stats::setNames(vapply(jeux, `[[`, "", "empreinte"), rangs)
  l <- lapply(jeux, function(j) j$variantes$tetes)
  refus <- vapply(l, `[[`, "", "refus")
  ok <- l[is.na(refus)]
  cat(sprintf("   Construction d'origine refusée : %d portefeuilles sur %d%s\n", sum(!is.na(refus)), length(l),
              if (all(is.na(refus))) "" else paste(" :", compter(refus[!is.na(refus)]))))
  if (!length(ok)) {
    b <- TRANCHES[[sc]]
    if (complet && sc %in% SCENARIOS_F)
      RB <- rbind(RB, data.frame(scenario = sc, grandeur = c(sprintf("%.0f-%.0f ans", b[2:5], c(b[3:5] - 1, b[6L])), paste("marge 0,95, 65 ans,", c("longevite", "deces"))),
                                 c = NA_real_, emc = NA_real_, n = 0))
    if (complet && sc == "M1") RA <- cbind(REFERENCES_RA, c = NA_real_, emc = NA_real_, n = 0)
    next
  }
  if (!all(vapply(ok, `[[`, "", "unite") == "tete")) stop("unité tirée inattendue")
  age <- ok[[1L]]$age
  if (!all(vapply(ok, function(j) identical(j$age, age), NA))) stop("âges différents d'un portefeuille à l'autre")
  colonne <- function(nom) do.call(cbind, lapply(ok, `[[`, nom))
  part <- vapply(ok, function(j) j$replications$part_refusee, 0)
  ev <- vapply(ok, `[[`, 0L, "evenements")
  INF <- colonne("borne_inf"); SUP <- colonne("borne_sup"); ETAT <- colonne("etat_incertitude")
  rendus <- colSums(is.na(INF)) == 0L
  cat(sprintf(paste("   Événements : %.0f en moyenne (%d à %d) ; part de réplications refusées : moyenne %.1f %%, maximum %.1f %% ;",
                    "sans intervalle : %d portefeuilles sur %d\n"),
              mean(ev), min(ev), max(ev), 100 * mean(part), 100 * max(part), sum(!rendus), length(ok)))
  motifs <- do.call(rbind, lapply(ok, `[[`, "motifs"))
  if (nrow(motifs)) {
    m <- tapply(motifs$nombre, paste(motifs$module, motifs$motif, sep = "/"), sum)
    cat("   Réplications refusées par motif : ", paste(names(m), m, collapse = " ; "), "\n", sep = "")
  }

  # Loi vraie sur les âges de la table ; q = 1 au dernier âge d'une table fermée.
  vrai <- LOIS_VRAIES[[sc]]$qx[match(age, LOIS_VRAIES[[sc]]$age)]
  if (ok[[1L]]$etat[length(age)] == "fin_de_table") vrai[length(age)] <- 1
  moyen <- rowMeans(colonne("qx"))

  # Intervalles, par tranche ; âges sans dispersion à part.
  fixes <- ETAT == "sans_dispersion"
  utiles <- !fixes & !is.na(INF)
  bornes <- TRANCHES[[sc]]
  g <- findInterval(age, bornes, rightmost.closed = TRUE)
  g[age > max(bornes)] <- 0L
  t <- do.call(rbind, lapply(seq_len(length(bornes) - 1L), function(b) {
    k <- g == b
    par_jeu <- function(cible) { couvert <- INF <= cible & cible <= SUP; couvert[!utiles] <- NA; 100 * colMeans(couvert[k, , drop = FALSE], na.rm = TRUE) }
    v <- mesure(par_jeu(vrai)); m <- mesure(par_jeu(moyen))
    # Tranche nommée par ses âges qui ont un intervalle dans au moins un portefeuille.
    nommes <- age[k & rowSums(utiles) > 0]
    if (!length(nommes)) nommes <- age[k]
    data.frame(ages = paste0(min(nommes), "-", max(nommes)), fermee = sc %in% SCENARIOS_F && max(nommes) >= 86, jeux = v[3L],
               vraie = v[1L], emc_vraie = v[2L], moyenne = m[1L], emc_moyenne = m[2L])
  }))
  lv <- lire(t$vraie, t$emc_vraie, t$jeux, 100 * NIVEAU); lm <- lire(t$moyenne, t$emc_moyenne, t$jeux, 100 * NIVEAU)
  cat("   Couverture des intervalles à 95 % (%)\n")
  imprimer(data.frame(ages = t$ages, jeux = t$jeux, loi_vraie = f1(t$vraie), EMC = f1(t$emc_vraie), lecture = lv,
                      moyenne_methode = f1(t$moyenne), EMC_moy = f1(t$emc_moyenne), lecture_moy = lm))
  signaler(sc, paste(t$ages, "ans"), lv, lm, t$fermee)
  nf <- rowSums(fixes)
  if (any(nf > 0)) {
    suites <- rle(nf); fin <- cumsum(suites$lengths); debut <- fin - suites$lengths + 1L
    for (u in which(suites$values > 0)) {
      k <- debut[u]:fin[u]
      cat(sprintf(paste("   Sans dispersion, hors des tranches : %d-%d ans, %d portefeuilles sur %d ; valeur fixée par un paramètre déclaré",
                        "ou par la fin de la table : ni intervalle, ni couverture.\n"),
                  age[k[1L]], age[k[length(k)]], suites$values[u], length(ok)))
    }
  }

  # Marge par quantile.
  # Table non fermée (P, M1) : une rente viagère s'arrête au dernier âge de la table.
  rentes <- RENTES$rente
  if (!(sc %in% SCENARIOS_F)) {
    viageres <- is.na(RENTES$duree)
    rentes[viageres] <- sprintf("%s, arrêtée à %d ans (fin de la table)", rentes[viageres], max(age))
  }
  AVANT <- do.call(rbind, lapply(ok, `[[`, "rentes_avant"))
  rentes_vraies <- vapply(seq_len(nrow(RENTES)), function(k) rente(vrai, age[1L], k), 0)
  rentes_moyennes <- colMeans(AVANT)
  marges <- do.call(rbind, lapply(seq_len(nrow(MARGES)), function(j) {
    x <- do.call(rbind, lapply(ok, function(o) o$marges[j, ]))
    k <- MARGES$k[j]; longevite <- MARGES$risque[j] == "longevite"
    atteint <- function(cible) 100 * (if (longevite) x$apres >= cible else x$apres <= cible)
    v <- mesure(atteint(rentes_vraies[k])); m <- mesure(atteint(rentes_moyennes[k])); f <- mesure(x$facteur)
    contraire <- mean(if (longevite) x$facteur > 1 else x$facteur < 1, na.rm = TRUE)
    data.frame(k = k, rente = rentes[k], risque = MARGES$risque[j], p = MARGES$p[j], jeux = v[3L], refus = sum(!is.na(x$refus)),
               vraie = v[1L], emc_vraie = v[2L], moyenne = m[1L], emc_moyenne = m[2L], facteur = f[1L], emc_facteur = f[2L],
               contraire = 100 * contraire, stringsAsFactors = FALSE)
  }))
  lv <- lire(marges$vraie, marges$emc_vraie, marges$jeux, 100 * marges$p)
  lm <- lire(marges$moyenne, marges$emc_moyenne, marges$jeux, 100 * marges$p)
  cat("   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)\n")
  imprimer(data.frame(marges[c("rente", "risque", "p", "jeux", "refus")], loi_vraie = f1(marges$vraie), EMC = f1(marges$emc_vraie),
                      lecture = lv, moyenne_methode = f1(marges$moyenne), EMC_moy = f1(marges$emc_moyenne), lecture_moy = lm,
                      facteur_moyen = sprintf("%.4f", marges$facteur), EMC_facteur = sprintf("%.4f", marges$emc_facteur),
                      sens_contraire = f1(marges$contraire)))
  cat(sprintf("   Rentes, loi vraie / moyenne de la méthode : %s\n",
              paste(sprintf("%s %.3f / %.3f", rentes, rentes_vraies, rentes_moyennes), collapse = " ; ")))
  signaler(sc, sprintf("%s, %s, %.2f", marges$rente, marges$risque, marges$p), lv, lm, sc %in% SCENARIOS_F & marges$k != 3L)
  refusees <- do.call(rbind, lapply(ok, `[[`, "marges"))$refus
  if (any(!is.na(refusees)))
    cat(sprintf("   Marges refusées par motif (%d par portefeuille) : %s\n", nrow(MARGES), compter(refusees[!is.na(refusees)])))

  if (complet && sc == "M1") {
    k <- match(paste(REFERENCES_RA$p, REFERENCES_RA$risque), ifelse(marges$k == 1L, paste(marges$p, marges$risque), NA))
    RA <- cbind(REFERENCES_RA, c = marges$vraie[k], emc = marges$emc_vraie[k], n = marges$jeux[k])
  }
  if (complet && sc %in% SCENARIOS_F) {
    k <- marges$k == 1L & marges$p == 0.95
    RB <- rbind(RB, data.frame(scenario = sc, grandeur = c(paste(t$ages[-1L], "ans"), paste("marge 0,95, 65 ans,", marges$risque[k])),
                               c = c(t$moyenne[-1L], marges$moyenne[k]), emc = c(t$emc_moyenne[-1L], marges$emc_moyenne[k]),
                               n = c(t$jeux[-1L], marges$jeux[k])))
  }
}

cat("\n=== Contrôle : portefeuilles communs ===\n")
for (groupe in list(SCENARIOS_F[1:4], SCENARIOS_F[5:8])) {
  e <- EMPREINTES[intersect(groupe, names(EMPREINTES))]
  if (length(e) < 2L) next
  communs <- Reduce(intersect, lapply(e, names))
  verifier(sprintf("%s : mêmes données simulées (%d portefeuilles communs)", paste(names(e), collapse = ", "), length(communs)),
           all(vapply(e, function(x) identical(x[communs], e[[1L]][communs]), NA)))
}

cat("\n=== Règle d'arrêt (fixée d'avance) ===\n")
if (is.null(RA)) cat("R-a : M1 incomplet, règle non appliquée.\n") else {
  RA$seuil <- 3 * sqrt(RA$emc^2 + RA$emc_ref^2)
  arret <- !(abs(RA$c - RA$ref) <= RA$seuil)
  arret[is.na(arret)] <- TRUE
  arret <- arret | RA$n < EFFECTIF_RA
  imprimer(data.frame(p = RA$p, risque = RA$risque, jeux = RA$n, couverture = sprintf("%.2f", RA$c), EMC = sprintf("%.2f", RA$emc), reference = RA$ref,
                      EMC_ref = RA$emc_ref, ecart = sprintf("%+.2f", RA$c - RA$ref), seuil = sprintf("%.2f", RA$seuil), arret = ifelse(arret, "OUI", "non")))
  if (!verifier("R-a, M1, loi vraie, 4 comparaisons : écart à la référence d'au plus 3 erreurs de Monte-Carlo, sur 1 000 portefeuilles",
                if (any(arret)) sprintf("%d arrêt(s)", sum(arret)) else TRUE))
    cat("ARRÊT (R-a) : tableaux entiers à rapporter à actuary, sans relancer sous une autre graine.\n")
}
if (is.null(RB)) cat("R-b : aucun scénario complet parmi F1 à F8, règle non appliquée.\n") else {
  emc_regle <- pmin(RB$emc, sqrt(95 * 5 / RB$n))
  arret <- is.na(RB$c) | is.na(RB$emc) | RB$n < EFFECTIF_RB | RB$c + 3 * emc_regle < PLANCHER_RB
  imprimer(data.frame(scenario = RB$scenario, grandeur = RB$grandeur, jeux = RB$n, couverture = sprintf("%.2f", RB$c), EMC = sprintf("%.2f", RB$emc),
                      EMC_regle = sprintf("%.2f", emc_regle), c_plus_3_EMC_regle = sprintf("%.2f", RB$c + 3 * emc_regle),
                      plancher = PLANCHER_RB, arret = ifelse(arret, "OUI", "non")))
  partielle <- nrow(RB) < COMPARAISONS_RB
  if (partielle)
    cat(sprintf("R-b : APPLICATION PARTIELLE, %d comparaisons sur %d ; la règle n'est pas passée.\n", nrow(RB), COMPARAISONS_RB))
  if (!any(arret) && partielle) {
    cat("Aucun arrêt parmi les comparaisons faites.\n")
  } else if (!verifier(sprintf("R-b, F1 à F8, moyenne de la méthode, %d comparaisons sur %d : c + 3 EMC_regle >= 90, sur 240 portefeuilles au moins",
                               nrow(RB), COMPARAISONS_RB), if (any(arret)) sprintf("%d arrêt(s)", sum(arret)) else TRUE))
    cat("ARRÊT (R-b) : tableaux entiers à rapporter à actuary, sans relancer sous une autre graine.\n")
}
cat("Lectures à citer « ..., dans ce scénario ». Ni classement des fermetures, ni extension à un autre portefeuille, une autre loi,\n",
    "un autre paramètre de lissage ou un autre niveau de marge.\n",
    "Statut : constat de simulation ; EMC due au nombre de portefeuilles. Aucune couverture n'est garantie.\n", sep = "")
bilan()
}
