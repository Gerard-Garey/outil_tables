# -----------------------------------------------------------------------------
#  tests/mesures/constat_suivi_portefeuilles.R : constat de simulation hors CI
#  du suivi d'expérience sur des portefeuilles INDIVIDUELS : couverture des
#  intervalles et niveau des trois tests, X2, signes et suites (issue #662 ;
#  E2.18, E2.19 ; ADR 0029 ; spécification d'actuary-approfondi du 30/12/2026,
#  docs/recherche/2026-12-30-suivi-experience-specification-actuary.md, § 4 et 11)
#
#  Deuxième passage (étape (S) de B79, #667 ; M1318, M1338), mêmes graines et mêmes
#  portefeuilles que celui du 31/12/2026 : le X2 est désormais formé sur des âges
#  regroupés. Règle de lecture : § 8 de docs/recherche/
#  2027-01-01-tests-attendus-faibles-specification-actuary.md, reprise ci-dessous ;
#  premier passage : script au commit a431a9d, relevé docs/recherche/
#  2026-12-31-suivi-experience-constat-portefeuilles-releve.md.
#
#  Objet. constat_niveau_tests_suivi.R (#660) tire des décès de Poisson à
#  exposition fixée. Ici les têtes sont simulées une à une (entrée, décès, rachat),
#  l'exposition est aléatoire et dépend des décès : la propriété dite « asymptotique
#  sous le modèle de survie » est mesurée. Chaque jeu passe par
#  suivre_experience(), point d'entrée public, sans raccourci ; les tables estimées
#  viennent de construire_table().
#
#  Portefeuille d'un jeu : 6 000 têtes, entrées uniformes de 01/2010 à 12/2022,
#  40 à 80 ans à l'entrée, rachat 5 % ; mortalité de Gompertz-Makeham (2e-4 ;
#  2,5e-5 ; 1,1), notée GM ; suivi 2021-2022, par année ; tranches 40, 55, 65 et 75.
#  C'est le portefeuille de la spécification (s5). Les têtes sont indépendantes et de
#  même loi : 100 jeux sont tirés d'un coup (un lot), puis séparés.
#
#  Cas (un par exécution) :
#    vraie         table suivie GM, vraie ; segments A et B (rang impair, pair) ;
#    facteur       table suivie GM ; segment A sous GM, segment B sous 1,2 fois la
#                  force de GM ; 3 000 têtes chacun ;
#    disjointe     table estimée sur les mêmes têtes, 2018-2020 (positionnement SMR
#                  sur GM), suivie en objet `construction` : périodes disjointes ;
#    chevauchement table estimée sur 2018-2022, qui contient le suivi, et recouvrement
#                  déclaré à tort « aucun ». Sous l'origine `construction`, l'outil
#                  refuse cette déclaration ; la table passe donc en table importée,
#                  où il ne peut pas la contrôler. Bien déclaré, ce cas ne rend ni
#                  intervalle, ni test (tests/unitaires/test_suivi.R) ;
#    sexe          table suivie vraie à deux séquences : hommes GM, femmes 0,6 fois
#                  les taux de GM.
#  Hors sujet : table de génération (#663). Exactitude de l'identité comparés + non
#  comparés et égalité avec construire_table() : tests/unitaires/test_suivi.R.
#
#  RÈGLE DE LECTURE (FIXÉE AVANT TOUT PASSAGE)
#  0. Seul le X2 peut changer depuis le 31/12/2026. Les 21 lignes sans X2 doivent
#     ressortir identiques, chiffre pour chiffre, à celles du relevé (constante
#     RELEVE_2026_12_31, mesure, valeur attendue, EMC, erreur, bande et lecture) ;
#     sinon arrêt.
#  1. R = 20 000 jeux par cas, B = 499 réplications par jeu, niveau 95 %, seuil 5 %
#     (atteignable : 25/500). R est fixé d'avance, sans arrêt anticipé.
#  2. Valeur attendue de chaque grandeur : constante ATTENDUS, écrite avant le
#     passage. Source : référence de Poisson à exposition fixée (mode `reference`),
#     calculée sans les fonctions de test ni d'intervalle du moteur. Les expositions
#     de 200 portefeuilles pilotes, tirés sous d'autres graines, y sont tenues pour
#     fixes. Couvertures, exclusions et nombre d'intervalles : sommes exactes sur
#     la loi de Poisson, moyenne des pilotes. Trois tests : 1 000 tirages par
#     pilote, soit 200 000, remplacés par la règle 2 bis. `erreur` : écart type des moyennes par pilote / racine(200).
#     Moyenne de O - A sous une table vraie : 0, exact en temps continu
#     (spécification, § 4.1) ; l'arrondi des dates au jour y ajoute un biais
#     positif, calculé à 0,02 décès environ par jeu (audit du 31/12/2026).
#     Sous une table vraie, chaque valeur attendue respecte le nominal (couverture
#     au moins 95 %, rejets au plus 5 %, intervalles qui excluent 1 au plus le
#     plafond restitué), à l'erreur de la référence près ; celle de X2, à la
#     tolérance de 6 % de l'issue #667.
#  2 bis. Trois tests : un décès interrompt l'exposition, ce que des réplications à
#     exposition fixée ne voient pas. La valeur attendue de leurs rejets vient donc,
#     pour les cinq cas, d'une référence sous le modèle de survie (mode
#     `reference_survie`) : portefeuilles du même simulateur, expositions et tests
#     calculés sans le point d'entrée, 20 000 jeux, autres graines.
#     X2 : la statistique est celle de la spécification du 01/01/2027, § 4.2 et 4.3,
#     âges regroupés jusqu'à 10 attendus au moins, regroupement écrit ici (grouper())
#     et non lu dans le moteur. Valeurs refaites le 01/01/2027, AVANT le passage ;
#     mêmes graines que la référence du 31/12/2026 : les signes et les suites en
#     ressortent identiques, ce que le mode contrôle.
#     Nominal de 5 % rétabli pour X2 sous une table vraie (cas vraie et sexe), avec
#     la tolérance de 6 % de l'issue #667 ; le 31/12/2026, X2 porté par les cellules
#     n'en avait pas (6,36 % et 7,22 % de rejets mesurés).
#     Vu AVANT le premier passage : cette référence et celle à exposition fixée
#     diffèrent pour les signes du cas facteur (11,08 % contre 10,43 %, erreur 0,22
#     point) ; elles concordent, à moins d'une erreur type, pour les neuf autres taux
#     des signes et des suites.
#  3. Bande : |mesure - attendue| <= 3 x racine(EMC^2 + erreur^2). EMC =
#     racine(p (1 - p) / R) pour une proportion, p étant la valeur attendue ; écart
#     type des jeux / racine(R) pour une moyenne. Dans la bande : « conforme ». Hors
#     de la bande, dans un sens ou dans l'autre, l'une des deux lectures suivantes.
#     « ECART ADMIS », si deux conditions sont réunies :
#       (a) |mesure - attendue| <= marge (colonne `marge` d'ATTENDUS) ;
#       (b) la mesure ne passe pas le nominal (colonne `nominal`), du côté
#           défavorable, de plus de 3 EMC : couverture au-dessous de 95 %, rejets
#           des signes et des suites d'une table vraie au-dessus de 5 %, nombre moyen d'intervalles qui
#           excluent 1 au-dessus du plafond.
#     « ECART » sinon. X2 sous une table vraie : la condition (b) devient « la mesure
#     ne dépasse pas 6 % », et une mesure au-dessus de 6 % est un « ECART », même dans
#     la bande.
#     Marges, choix du projet fixé avant le passage, non un résultat : 1 point pour
#     une proportion ; 0,3 et 0,5 point pour les deux proportions attendues
#     au-dessous de 2 % (chevauchement) ; 0,05 intervalle ; 0,5 décès pour O - A, dont
#     la moyenne n'est nulle qu'à l'arrondi des dates près. Motif : la référence des
#     intervalles tient l'exposition pour fixe, le portefeuille non ; une différence réelle mais petite entre ces deux
#     modèles n'est pas un défaut du code.
#  4. 26 comparaisons : 6 vraie, 6 facteur, 4 disjointe, 4 chevauchement, 6 sexe. Cinq
#     sont nouvelles, celles du X2 ; les 21 autres rejouent les tirages du 31/12/2026 et
#     ne peuvent différer que par le code ou la plateforme. Probabilité qu'au moins une
#     des cinq sorte fortuitement de la bande, si leurs valeurs attendues sont justes :
#     au plus 5 x 0,27 % = 1,4 % (borne de la somme ; approximation normale) ; un ECART
#     demande en outre de dépasser la marge, ou 6 % sous une table vraie.
#  5. ECART ADMIS : le passage est valable et l'étape continue ; la différence et son
#     EMC sont consignées avec le constat, comme distance entre la loi de Poisson à
#     exposition fixée et le modèle de survie. ECART, ou ligne sans X2 différente
#     du relevé (règle, 0) : arrêt, le tableau revient à actuary, tel quel. Dans les deux
#     cas, le script ne se relance pas sous une autre graine ni avec un autre R ;
#     ATTENDUS, la bande, les marges et les nominaux ne se retouchent pas. Les autres
#     scripts de l'étape (S), indépendants, peuvent aller à leur terme ; aucun chiffre de
#     l'étape n'entre dans la documentation avant l'avis d'actuary.
#  6. Le plafond restitué par l'outil est imprimé à côté du nombre moyen
#     d'intervalles qui excluent 1. Les lignes « descriptif » ne se lisent pas.
#  Ne vaut comme passage qu'une exécution dont le journal imprime « fichiers modifiés ou
#  non suivis : 0 ».
#  Ce que la règle ne dit pas : sous une table estimée, l'attendu dépasse 5 %. Ce
#  n'est pas un défaut du code, mais l'effet de l'incertitude de la table, que
#  l'intervalle et les tests ne comprennent pas (spécification, § 4.3).
#
#  Statut : constat de simulation. L'EMC, due à R, se distingue de l'erreur de
#  Monte-Carlo de chaque p, due à B, et de l'erreur de la référence.
#
#  Graines (plage [22720000 ; 22844999], déclarée dans
#  tests/controles/graines_admises.csv), base du cas k = GRAINE_PORTEFEUILLES +
#  25000 (k - 1) :
#    base + r            réplications du jeu r, r = 1 à 20000 (graine du plan) ;
#    base + 20000 + l    portefeuilles du lot l, l = 1 à 200 ;
#    base + 20500 + l    seconde partie du lot l (segment B du cas facteur) ;
#    base + 21001 à 21601 les mêmes, pour l'essai (r = 1 à 100, l = 1) ;
#    base + 22001 à 22700 la référence (pilotes, segment B, tirages de Poisson) ;
#    base + 23000 + l    portefeuilles du lot l de la référence de survie, l = 1 à 200 ;
#    base + 23500 + l    seconde partie du lot l (segment B du cas facteur) ;
#    base + 24000 + l    réplications des 100 jeux du lot l de cette référence.
#  Ce sont celles du 31/12/2026, réemployées à dessein (spécification du 01/01/2027,
#  § 8) : ce passage n'est donc pas indépendant du premier.
#  Ni un essai, ni une référence ne consomment donc de jeu du passage.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_suivi_portefeuilles.R <mode> <cas> [dossier]
#  mode : passage (dossier requis, hors du dépôt), essai (100 jeux, sans lecture),
#  reference (rend les lignes d'ATTENDUS du cas), reference_survie (rend les lignes
#  des trois tests du cas). Un fichier CSV est écrit par lot dans le dossier, une ligne
#  par jeu. Une exécution interrompue se reprend par la même commande : un lot n'est
#  relu que s'il vient du même script, du même code, du même mode, du même cas et du
#  même rang ; sinon le script s'arrête.
#
#  Passage : depuis un clone propre du commit qui porte la règle, avec un dossier de
#  sortie extérieur au clone, un cas après l'autre (T0 : le script s'arrête si l'état
#  de l'arbre n'est pas consigné, et nomme les fichiers modifiés) :
#      git clone <dépôt> <clone> && git -C <clone> checkout <commit> && cd <clone>
#      for cas in vraie facteur disjointe chevauchement sexe; do
#        LC_ALL=C.UTF-8 Rscript tests/mesures/constat_suivi_portefeuilles.R \
#          passage $cas <dossier extérieur> > <dossier extérieur>/$cas.log 2>&1 || break
#      done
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
CAS <- c("vraie", "facteur", "disjointe", "chevauchement", "sexe")
ARGS <- commandArgs(trailingOnly = TRUE)
if (!(length(ARGS) %in% 2:3) || !(ARGS[1L] %in% c("passage", "essai", "reference", "reference_survie")) || !(ARGS[2L] %in% CAS) ||
    (ARGS[1L] == "passage" && length(ARGS) != 3L))
  stop("usage : <passage|essai|reference|reference_survie> <", paste(CAS, collapse = "|"), "> [dossier] ; dossier requis pour passage")
MODE <- ARGS[1L]
NOM <- ARGS[2L]
DOSSIER <- if (length(ARGS) == 3L) ARGS[3L] else tempfile("constat_suivi_")
if (!dir.exists(DOSSIER) && !dir.create(DOSSIER, recursive = TRUE)) stop("dossier de sortie impossible à créer : ", DOSSIER)

installer_tablexp(RACINE)
sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = globalenv())

GRAINE_PORTEFEUILLES <- 22720000L
BASE <- GRAINE_PORTEFEUILLES + 25000L * (match(NOM, CAS) - 1L)
TAILLE_LOT <- 100L
LOTS <- if (MODE %in% c("passage", "reference_survie")) 200L else 1L
R <- LOTS * TAILLE_LOT
B <- 499
NIVEAU <- 0.95
SEUIL <- 0.05
PILOTES <- 200L
TIRAGES <- 1000L
DECALAGE <- c(passage = 0L, essai = 21000L, reference = 22000L, reference_survie = 23000L)[[MODE]]
TETES <- 6000L

# Valeurs attendues, écrites avant tout passage par le mode `reference` (règle, 2),
# et par le mode `reference_survie` pour les trois tests (règle, 2 bis).
#   nature : proportion ou moyenne (EMC de la règle, 3) ; marge, nominal : règle, 3 ;
#   nominal NA : la grandeur n'en a pas.
ATTENDUS <- utils::read.csv(text = "cas,grandeur,nature,attendue,erreur,marge,nominal
vraie,couverture_globale,proportion,0.95456,0.00013,0.01,0.95
vraie,intervalles_excluant_1,moyenne,0.79546,0.00114,0.05,1.05
vraie,rejets_khi2,proportion,0.04660,0.00149,0.01,0.05
vraie,rejets_signes,proportion,0.03375,0.00128,0.01,0.05
vraie,rejets_suites,proportion,0.03510,0.00130,0.01,0.05
vraie,moyenne_O_moins_A,moyenne,0,0,0.5,NA
facteur,couverture_1_segment_A,proportion,0.95620,0.00018,0.01,0.95
facteur,couverture_1.2_segment_B,proportion,0.95562,0.00016,0.01,0.95
facteur,exclusion_globale_de_1,proportion,0.21128,0.00066,0.01,NA
facteur,rejets_khi2,proportion,0.14605,0.00250,0.01,NA
facteur,rejets_signes,proportion,0.11075,0.00222,0.01,NA
facteur,rejets_suites,proportion,0.03250,0.00125,0.01,NA
disjointe,exclusion_globale_de_1,proportion,0.14029,0.00008,0.01,NA
disjointe,rejets_khi2,proportion,0.07900,0.00191,0.01,NA
disjointe,rejets_signes,proportion,0.07830,0.00190,0.01,NA
disjointe,rejets_suites,proportion,0.04205,0.00142,0.01,NA
chevauchement,exclusion_globale_de_1,proportion,0.00673,0.00001,0.003,NA
chevauchement,rejets_khi2,proportion,0.03960,0.00138,0.01,NA
chevauchement,rejets_signes,proportion,0.01525,0.00087,0.005,NA
chevauchement,rejets_suites,proportion,0.02920,0.00119,0.01,NA
sexe,couverture_globale,proportion,0.95504,0.00013,0.01,0.95
sexe,intervalles_excluant_1,moyenne,0.76094,0.00107,0.05,1.05
sexe,rejets_khi2,proportion,0.05115,0.00156,0.01,0.05
sexe,rejets_signes,proportion,0.03705,0.00134,0.01,0.05
sexe,rejets_suites,proportion,0.03620,0.00132,0.01,0.05
sexe,moyenne_O_moins_A,moyenne,0,0,0.5,NA
", stringsAsFactors = FALSE)
TOLERANCE_KHI2 <- 0.06

# Lignes sans X2 du relevé du 31/12/2026 (règle, 0), blancs réduits : cas, grandeur,
# mesure, valeur attendue, EMC, erreur de la référence, bande, lecture.
RELEVE_2026_12_31 <- c(
  "vraie couverture_globale 0.9563 0.9546 0.0015 0.0001 0.0044 conforme",
  "vraie intervalles_excluant_1 0.7985 0.7955 0.0093 0.0011 0.0280 conforme",
  "vraie rejets_signes 0.0348 0.0338 0.0013 0.0013 0.0054 conforme",
  "vraie rejets_suites 0.0340 0.0351 0.0013 0.0013 0.0055 conforme",
  "vraie moyenne_O_moins_A 0.1169 0.0000 0.0871 0.0000 0.2612 conforme",
  "facteur couverture_1_segment_A 0.9567 0.9562 0.0014 0.0002 0.0044 conforme",
  "facteur couverture_1.2_segment_B 0.9536 0.9556 0.0015 0.0002 0.0044 conforme",
  "facteur exclusion_globale_de_1 0.2142 0.2113 0.0029 0.0007 0.0089 conforme",
  "facteur rejets_signes 0.1157 0.1108 0.0022 0.0022 0.0094 conforme",
  "facteur rejets_suites 0.0340 0.0325 0.0013 0.0013 0.0053 conforme",
  "disjointe exclusion_globale_de_1 0.1415 0.1403 0.0025 0.0001 0.0074 conforme",
  "disjointe rejets_signes 0.0755 0.0783 0.0019 0.0019 0.0081 conforme",
  "disjointe rejets_suites 0.0432 0.0420 0.0014 0.0014 0.0060 conforme",
  "chevauchement exclusion_globale_de_1 0.0052 0.0067 0.0006 0.0000 0.0017 conforme",
  "chevauchement rejets_signes 0.0158 0.0152 0.0009 0.0009 0.0037 conforme",
  "chevauchement rejets_suites 0.0303 0.0292 0.0012 0.0012 0.0050 conforme",
  "sexe couverture_globale 0.9564 0.9550 0.0015 0.0001 0.0044 conforme",
  "sexe intervalles_excluant_1 0.7535 0.7609 0.0091 0.0011 0.0275 conforme",
  "sexe rejets_signes 0.0362 0.0370 0.0013 0.0013 0.0057 conforme",
  "sexe rejets_suites 0.0364 0.0362 0.0013 0.0013 0.0056 conforme",
  "sexe moyenne_O_moins_A -0.0188 0.0000 0.0790 0.0000 0.2370 conforme")

etat <- etat_arbre(RACINE)
cat(if (etat$consigne) sprintf("Arbre : %s ; fichiers modifiés ou non suivis : %d\n", etat$tete, length(etat$modifies))
    else sprintf("Arbre : %s ; état de l'arbre non consigné\n", etat$motif))
if (length(etat$modifies)) cat(paste0("  ", etat$modifies, "\n"), sep = "")
# T0 (M760, M770) : en passage seul, l'état de l'arbre est consigné, sinon arrêt.
if (MODE == "passage") {
  verifier("T0 état de l'arbre consigné (racine du dépôt, git rev-parse HEAD et git status --porcelain réussis ; M760, M770)",
           etat$consigne)
  if (!etat$consigne) bilan()
}
IDENTITE <- sprintf("# script %s ; sources du package %s ; %s",
                    unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "constat_suivi_portefeuilles.R"))),
                    empreinte_source(RACINE), R.version.string)
cat(sprintf("Plateforme : %s\n%s\n", R.version$platform, IDENTITE))
# Première ligne du fichier du lot l.
identite_lot <- function(l) sprintf("%s ; mode %s ; cas %s ; lot %d", IDENTITE, MODE, NOM, l)
cat(sprintf("Mode %s ; cas %s ; %s\n\n", MODE, NOM,
            if (MODE == "reference") sprintf("%d pilotes x %d tirages ; B = %d", PILOTES, TIRAGES, B)
            else if (MODE == "reference_survie") sprintf("R = %d jeux ; B = %d", R, B)
            else sprintf("R = %d jeux ; B = %d ; dossier %s%s", R, B, DOSSIER, if (MODE == "essai") " ; ESSAI, aucune mesure à retenir" else "")))

# --- portefeuilles, tables et plans ---------------------------------------------------

D_ <- as.Date
VIDE <- D_(character(0))
JOUR <- function(debut, fin) list(debut = D_(debut), fin = D_(fin))
PERIODE <- JOUR("2018-01-01", "2022-12-31")
SUIVI <- JOUR("2021-01-01", "2022-12-31")
CONSTRUCTION <- JOUR("2018-01-01", "2020-12-31")
gm <- function(f) tablexp:::table_gompertz_makeham(2e-4 * f, 2.5e-5 * f, 1.1, 0:120)
GM <- gm(1)
importee <- function(d, nom) table_reference(d, nom, "importee", "tests/mesures/constat_suivi_portefeuilles.R")
T_HF <- importee(data.frame(age = rep(GM$age, 2L), sexe = rep(c("H", "F"), each = nrow(GM)), qx = c(GM$qx, 0.6 * GM$qx)), "GM par sexe")
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
           date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie", segment = "segment")
CLE <- if (NOM == "sexe") "sexe" else "segment"

tirer <- function(n, table, facteur_femmes, graine) {
  loi <- list(deces = list(table = table, facteurs = c(H = 1, F = facteur_femmes)),
              rachat = list(table = tablexp:::table_constante(0.05, 0:120, "rachat constant"), facteurs = c(H = 1, F = 1)))
  j <- simuler_portefeuille(loi, list(mode = "uniforme", n = n, proportion_hommes = 0.5, age_min = 40, age_max = 80,
                                      origine = D_("2010-01-01")), PERIODE, graine)
  attr(j, "simulation") <- NULL
  stopifnot(nrow(j) == n)
  j
}
# `jeux` portefeuilles du lot l, réunis : list(tetes, rang), rang du jeu de chaque
# tête ; graines : base + decalage + l, et base + second + l pour le segment B du
# cas facteur. tirer_lot() les sépare, un data.frame par jeu.
tirer_ensemble <- function(l, jeux, decalage, second) {
  if (NOM == "facteur") {
    a <- tirer(jeux * TETES / 2, GM, 1, BASE + decalage + l)
    b <- tirer(jeux * TETES / 2, gm(1.2), 1, BASE + second + l)
    a$segment <- "A"; b$segment <- "B"
    b$id_tete <- paste0("B", b$id_tete); b$id_contrat <- paste0("B", b$id_contrat)
    rang <- rep(rep(seq_len(jeux), each = TETES / 2), 2L)
    j <- rbind(a, b)
  } else {
    j <- tirer(jeux * TETES, GM, if (NOM == "sexe") 0.6 else 1, BASE + decalage + l)
    j$segment <- rep_len(c("A", "B"), nrow(j))
    rang <- rep(seq_len(jeux), each = TETES)
  }
  list(tetes = j, rang = rang)
}
tirer_lot <- function(l, jeux, decalage, second) {
  e <- tirer_ensemble(l, jeux, decalage, second)
  lapply(split(seq_len(nrow(e$tetes)), e$rang), function(i) { d <- e$tetes[i, ]; rownames(d) <- NULL; d })
}

COMMUN <- list(transition = list(depart = "vivant", arrivee = "deces"), delai_declaration = 0)
plan_construction <- function(periode) c(COMMUN, list(
  periode = periode, segmentation = character(0),
  validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = character(0)),
  etapes = list(donnees = list(exclusions = character(0)),
                exposition = list(convention = "dernier_anniversaire", par_annee = FALSE),
                positionnement = list(methode = "smr", table_reference = "tv", plage_ages = c(40, 95), niveau = NIVEAU))))
plan_suivi <- function(origine, graine) c(COMMUN, list(
  periode = SUIVI, segmentation = CLE,
  etapes = list(donnees = list(exclusions = character(0)),
                exposition = list(convention = "dernier_anniversaire", par_annee = TRUE)),
  suivi = list(table = if (origine == "construction") list(origine = origine)
                       else list(origine = origine, cle = "tv", avant_marge = character(0), marge = "sans_marge"),
               recouvrement = "aucun", tranches_age = c(40, 55, 65, 75), niveau = NIVEAU, replications = B),
  declarations = c(list(usage_suivi = character(0), date_extraction = VIDE, date_certification = VIDE, echeance_validite = VIDE),
                   if (origine == "reference") list(periode_construction = list(debut = VIDE, fin = VIDE)),
                   list(statistiques_demandees = character(0), changement_selection = character(0))),
  graine = graine))

# Suivi d'un jeu par le point d'entrée public.
suivre <- function(j, graine) {
  if (NOM %in% c("disjointe", "chevauchement")) {
    x <- construire_table(j, ROLES, plan_construction(if (NOM == "disjointe") CONSTRUCTION else PERIODE),
                          tables_reference = list(tv = GM))
    if (NOM == "disjointe") return(suivre_experience(j, ROLES, plan_suivi("construction", graine), construction = x))
    v <- x$table$valeurs
    table <- importee(data.frame(age = v$age, sexe = "ensemble", qx = v$qx), "estimée sur 2018-2022")
  } else table <- if (NOM == "sexe") T_HF else GM
  suivre_experience(j, ROLES, plan_suivi("reference", graine), tables_reference = list(tv = table))
}

# --- mesure d'un jeu -------------------------------------------------------------------

mesurer <- function(j, r, graine) {
  s <- suivre(j, graine)$suivi$resultat
  l <- s$lignes
  g <- l[l$regroupement == "global", ]
  p <- s$tests[s$tests$grandeur == "p_monte_carlo", ]
  stopifnot(nrow(g) == 1L, all(l$etat == "produite"), identical(p$statistique, c("khi2_pearson", "signes", "runs")),
            all(p$etat == "produite"), s$intervalles$etat_plafond == "produite")
  seg <- l[l$regroupement == CLE, ]
  seg <- seg[match(if (CLE == "sexe") c("H", "F") else c("A", "B"), seg[[CLE]]), ]
  data.frame(jeu = r, observes = g$observes, attendus = g$attendus, borne_inf = g$borne_inf, borne_sup = g$borne_sup,
             borne_inf_1 = seg$borne_inf[1L], borne_sup_1 = seg$borne_sup[1L],
             borne_inf_2 = seg$borne_inf[2L], borne_sup_2 = seg$borne_sup[2L],
             intervalles = s$intervalles$intervalles, excluent_un = s$intervalles$excluent_un, plafond = s$intervalles$plafond,
             p_khi2 = p$valeur[1L], p_signes = p$valeur[2L], p_suites = p$valeur[3L])
}

# --- référence de Poisson (règle, 2) : aucun appel aux tests ni aux intervalles du moteur ---------

# Bornes exactes du rapport x A pour O décès, et exclusion d'un attendu a.
exclut <- function(O, a) stats::qgamma((1 - NIVEAU) / 2, O) > a | stats::qgamma((1 + NIVEAU) / 2, O + 1) < a
etendue <- function(m) stats::qpois(1e-13, m):stats::qpois(1e-13, m, lower.tail = FALSE)
# P(l'intervalle exclut l'attendu a), O ~ Poisson(m).
p_exclut <- function(m, a) { o <- etendue(m); sum(stats::dpois(o, m)[exclut(o, a)]) }
# Table estimée : O0 ~ Poisson(A0) avant le suivi, O1 ~ Poisson(A1) pendant ;
# attendu du suivi A1 O0 / A0, ou A1 (O0 + O1) / (A0 + A1) si le suivi est inclus.
p_exclut_estimee <- function(A0, A1, inclus) {
  o0 <- etendue(A0); o1 <- etendue(A1)
  a <- if (inclus) A1 * outer(o1, o0, `+`) / (A0 + A1) else matrix(A1 * o0 / A0, length(o1), length(o0), byrow = TRUE)
  sum(outer(stats::dpois(o1, A1), stats::dpois(o0, A0))[exclut(matrix(o1, length(o1), length(o0)), a)])
}
# Groupes d'âges du X2 (règle, 2 bis), sans fonction du moteur. couper() : rang du
# groupe de chaque élément de v, dans l'ordre de lecture ; un groupe se ferme dès que
# son total atteint SEUIL_GROUPE ; NA pour le reste incomplet.
SEUIL_GROUPE <- 10 * (1 - 1e-10)
couper <- function(v) {
  g <- rep(NA_integer_, length(v))
  debut <- 1L
  k <- 0L
  while (debut <= length(v)) {
    fin <- debut - 1L + match(TRUE, cumsum(v[debut:length(v)]) >= SEUIL_GROUPE)
    if (is.na(fin)) break
    k <- k + 1L
    g[debut:fin] <- k
    debut <- fin + 1L
  }
  g
}
# a : attendus, rangés par séquence puis âge croissant. Chaque séquence est lue de l'âge
# le plus élevé au plus bas, son reste joint à son dernier groupe ; les séquences sous
# le seuil sont réunies entières, par la même règle ; leur reste rejoint le dernier
# groupe formé, ou forme le seul groupe.
grouper <- function(a, ouvre) {
  suite <- cumsum(ouvre)
  g <- integer(length(a))
  dernier <- 0L
  totaux <- numeric(0)
  for (s in unique(suite)) {
    i <- rev(which(suite == s))
    k <- couper(a[i])
    if (all(is.na(k))) totaux[as.character(s)] <- sum(a[i])
    else {
      k[is.na(k)] <- max(k, na.rm = TRUE)
      g[i] <- dernier + k
      dernier <- dernier + max(k)
    }
  }
  if (length(totaux)) {
    k <- couper(totaux) + dernier
    k[is.na(k)] <- if (all(is.na(k))) max(dernier, 1L) else max(k, na.rm = TRUE)
    p <- suite %in% as.integer(names(totaux))
    g[p] <- k[match(suite[p], as.integer(names(totaux)))]
  }
  g
}
# p de Monte-Carlo de X2 (âges regroupés), des signes et des suites (par âge) pour des
# décès D d'attendus a, cellules rangées par séquence ; ouvre : première cellule d'une
# séquence.
p_tests <- function(D, a, ouvre) {
  m <- cbind(D, matrix(stats::rpois(length(a) * B, a), ncol = B))
  g <- grouper(a, ouvre)
  ag <- as.vector(rowsum(a, g))
  x2 <- colSums((rowsum(m, g) - ag)^2 / ag)
  s <- m > a
  plus <- colSums(s)
  n <- length(a)
  suites <- colSums(s[-1L, ] != s[-n, ] | ouvre[-1L]) + 1
  rang <- function(x, plus_grand) (1 + sum(if (plus_grand) x[-1L] >= x[1L] else x[-1L] <= x[1L])) / (B + 1)
  c(rang(x2, TRUE), min(1, 2 * min(rang(plus, TRUE), rang(plus, FALSE))), rang(suites, FALSE))
}

referencer <- function() {
  debut <- proc.time()[["elapsed"]]
  jeux <- unlist(lapply(seq_len(PILOTES / TAILLE_LOT), function(l) tirer_lot(l, TAILLE_LOT, DECALAGE, DECALAGE + 100L)), recursive = FALSE)
  table <- if (NOM == "sexe") T_HF else GM
  estimee <- NOM %in% c("disjointe", "chevauchement")
  # Grandeurs calculées ici : toutes, sauf la moyenne de O - A, nulle par théorie.
  n <- length(GRANDEURS[[NOM]]) - (NOM %in% c("vraie", "sexe"))
  exposer <- function(j, periode) {
    p <- plan_suivi("reference", 1L)
    p$periode <- periode; p$graine <- NULL
    p$suivi[c("niveau", "replications")] <- NULL
    p$suivi$recouvrement <- "inconnu"
    suivre_experience(j, ROLES, p, tables_reference = list(tv = table))$suivi$resultat
  }
  mesures <- vapply(seq_len(PILOTES), function(i) {
    s <- exposer(jeux[[i]], SUIVI)
    ce <- s$cellules[s$cellules$etat == "retenue", ]
    seq_ <- if (NOM == "sexe") ce$sexe else rep("", nrow(ce))
    vrai <- ce$attendus * if (NOM == "facteur") ifelse(ce$segment == "B", 1.2, 1) else 1
    cle <- paste(match(seq_, unique(seq_)), sprintf("%03d", ce$age))
    a <- tapply(ce$attendus, cle, sum); m <- tapply(vrai, cle, sum)     # triés par séquence, puis âge
    ouvre <- !duplicated(substr(names(a), 1L, 1L))
    a <- as.vector(a); m <- as.vector(m)
    A <- sum(a)
    if (estimee) A0 <- exposer(jeux[[i]], CONSTRUCTION)$lignes$attendus[1L]
    rejets <- tablexp:::sous_graine(BASE + DECALAGE + 500L + i, rowMeans(vapply(seq_len(TIRAGES), function(k) {
      D <- stats::rpois(length(m), m)
      f <- switch(NOM, disjointe = stats::rpois(1L, A0) / A0, chevauchement = (stats::rpois(1L, A0) + sum(D)) / (A0 + A), 1)
      p_tests(D, a * f, ouvre) <= SEUIL
    }, logical(3L))))
    parties <- tapply(ce$attendus, ce[[CLE]], sum)
    lignes <- s$lignes$attendus
    exact <- switch(NOM,
      vraie = , sexe = c(1 - p_exclut(A, A), sum(vapply(lignes, function(x) p_exclut(x, x), 0))),
      facteur = c(1 - p_exclut(parties[["A"]], parties[["A"]]), 1 - p_exclut(1.2 * parties[["B"]], 1.2 * parties[["B"]]), p_exclut(sum(m), A)),
      c(p_exclut_estimee(A0, A, NOM == "chevauchement")))
    c(exact, rejets, A, if (estimee) A0, length(a))
  }, numeric(n + estimee + 2L))
  for (i in seq_len(n))
    cat(sprintf("%s,%s,%s,%.5f,%.5f\n", NOM, names(GRANDEURS[[NOM]])[i], GRANDEURS[[NOM]][[i]], mean(mesures[i, ]),
                stats::sd(mesures[i, ]) / sqrt(PILOTES)))
  if (n < length(GRANDEURS[[NOM]])) cat(sprintf("%s,%s,moyenne,0,0\n", NOM, names(GRANDEURS[[NOM]])[n + 1L]))
  cat(sprintf("\nMoyennes des pilotes : attendus du suivi %.1f%s ; cellules des tests %.1f ; durée : %.0f s\n", mean(mesures[n + 1L, ]),
              if (estimee) sprintf(" ; attendus de 2018-2020 %.1f", mean(mesures[n + 2L, ])) else "",
              mean(mesures[nrow(mesures), ]), proc.time()[["elapsed"]] - debut))
}

# --- référence sous le modèle de survie, X2 (règle, 2 bis) -----------------------------------
# Expositions, décès, table estimée et tests recalculés ici : ni suivre_experience(), ni
# construire_table(), ni une fonction de test du moteur. Restent communs au passage le
# simulateur, la table GM et sous_graine().

# Jour (depuis le 01/01/1970) de la date civile a-m-j ; un 29 février d'année commune
# donne le 1er mars, comme l'anniversaire du moteur.
jour_civil <- function(a, m, j) {
  a <- a - (m <= 2)
  k <- (153 * (m + ifelse(m > 2, -3, 9)) + 2) %/% 5 + j - 1
  365 * a + a %/% 4 - a %/% 100 + a %/% 400 + k - 719468
}
# Exposition centrale (années d'âge) et décès par cellule, âge x modalité de la table x
# jeu, sur la période [d0, d1) (jours) : matrice, une colonne par jeu.
recalculer <- function(e, d0, d1) {
  t <- e$tetes
  n <- as.POSIXlt(t$date_naissance)
  anniversaire <- function(x) jour_civil(n$year + 1900 + x, n$mon + 1, n$mday)
  age <- function(d) { x <- floor((d - as.numeric(t$date_naissance)) / 365.25); x - (anniversaire(x) > d) + (anniversaire(x + 1) <= d) }
  sortie <- as.numeric(t$date_sortie)
  sortie[is.na(sortie)] <- Inf
  debut <- pmax(as.numeric(t$date_entree), d0)
  fin <- pmin(sortie, d1)
  modalites <- if (NOM == "sexe") 2L else 1L
  cellules <- 121L * modalites
  base <- (e$rang - 1) * cellules + (if (NOM == "sexe") 121 * (t$sexe == "F") else 0) + 1
  E <- O <- matrix(0, cellules, max(e$rang))
  premier <- age(debut)
  for (h in 0:ceiling((d1 - d0) / 365)) {
    a <- anniversaire(premier + h); b <- anniversaire(premier + h + 1)
    jours <- pmin(fin, b) - pmax(debut, a)
    q <- which(jours > 0)
    z <- rowsum(jours[q] / (b - a)[q], (base + premier + h)[q])
    i <- as.integer(rownames(z))
    E[i] <- E[i] + z
  }
  q <- which(t$cause_sortie == "deces" & sortie >= d0 & sortie < d1)
  O[] <- tabulate((base + age(pmin(sortie, d1)))[q], length(O))
  list(E = E, O = O)
}
JOURS <- as.numeric(D_(c("2018-01-01", "2021-01-01", "2023-01-01")))
FORCES <- if (NOM == "sexe") c(-log1p(-GM$qx), -log1p(-0.6 * GM$qx)) else -log1p(-GM$qx)
# Cellules exposées de chaque jeu du lot : décès, attendus sous la table suivie, première
# cellule d'une séquence. Table estimée : force de GM x décès / attendus de la période
# de construction (positionnement SMR, 40 à 95 ans ; aucune tête n'en sort).
cellules_lot <- function(e) {
  s <- recalculer(e, JOURS[2L], JOURS[3L])
  f <- rep(1, ncol(s$E))
  if (NOM %in% c("disjointe", "chevauchement")) {
    k <- recalculer(e, JOURS[1L], if (NOM == "disjointe") JOURS[2L] else JOURS[3L])
    f <- colSums(k$O) / colSums(k$E * FORCES)
  }
  lapply(seq_len(ncol(s$E)), function(i) {
    q <- which(s$E[, i] > 0)
    list(D = s$O[q, i], a = f[i] * FORCES[q] * s$E[q, i], ouvre = !duplicated((q - 1L) %/% 121L))
  })
}
referencer_survie <- function() {
  debut <- proc.time()[["elapsed"]]
  rejets <- NULL
  for (l in seq_len(LOTS)) {
    jeux <- cellules_lot(tirer_ensemble(l, TAILLE_LOT, DECALAGE, DECALAGE + 500L))
    rejets <- rbind(rejets, tablexp:::sous_graine(BASE + DECALAGE + 1000L + l, t(vapply(jeux, function(x) p_tests(x$D, x$a, x$ouvre), numeric(3L))) <= SEUIL))
    if (l %% 20L == 0L) {
      cat(sprintf("# lot %d sur %d ; %.0f s\n", l, LOTS, proc.time()[["elapsed"]] - debut))
      flush(stdout())
    }
  }
  stopifnot(nrow(rejets) == R)
  p <- colMeans(rejets)
  emc <- sqrt(p * (1 - p) / R)
  cat("cas,grandeur,nature,attendue,erreur\n")
  cat(sprintf("%s,%s,proportion,%.5f,%.5f\n", NOM, names(TESTS), p, emc), sep = "")
  # Mêmes graines que le 31/12/2026 : seul X2 peut différer (règle, 2 bis).
  a <- ATTENDUS[ATTENDUS$cas == NOM & ATTENDUS$grandeur %in% c("rejets_signes", "rejets_suites"), ]
  verifier("signes et suites de la référence de survie : identiques à ATTENDUS",
           identical(sprintf("%.5f", p[-1L]), sprintf("%.5f", a$attendue)))
}

# Grandeurs lues, par cas : nom -> nature (règle, 3 et 4).
TESTS <- c(rejets_khi2 = "proportion", rejets_signes = "proportion", rejets_suites = "proportion")
GRANDEURS <- list(
  vraie = c(couverture_globale = "proportion", intervalles_excluant_1 = "moyenne", TESTS, moyenne_O_moins_A = "moyenne"),
  facteur = c(couverture_1_segment_A = "proportion", couverture_1.2_segment_B = "proportion", exclusion_globale_de_1 = "proportion", TESTS),
  disjointe = c(exclusion_globale_de_1 = "proportion", TESTS))
GRANDEURS$chevauchement <- GRANDEURS$disjointe
GRANDEURS$sexe <- GRANDEURS$vraie
stopifnot(sum(lengths(GRANDEURS)) == 26L)

if (MODE %in% c("reference", "reference_survie")) {
  if (MODE == "reference") {
    cat("cas,grandeur,nature,attendue,erreur\n")
    referencer()
  } else referencer_survie()
  verifier("référence calculée", TRUE)
  bilan()
  quit(save = "no", status = 0L, runLast = FALSE)
}

# --- passage ou essai, lot par lot ------------------------------------------------------

attendus <- ATTENDUS[ATTENDUS$cas == NOM, ]
if (!identical(attendus$grandeur, names(GRANDEURS[[NOM]])) || !identical(attendus$nature, unname(GRANDEURS[[NOM]])))
  stop("ATTENDUS incomplet pour le cas ", NOM, " : la règle de lecture précède le passage")
debut <- proc.time()[["elapsed"]]
faits <- 0L
lots <- lapply(seq_len(LOTS), function(l) {
  fichier <- file.path(DOSSIER, sprintf("%s_%s_lot_%03d.csv", MODE, NOM, l))
  if (file.exists(fichier)) {
    if (!identical(readLines(fichier, n = 1L, encoding = "UTF-8"), identite_lot(l)))
      stop("lot d'une autre origine (script, code, mode, cas ou rang) : ", fichier)
    # Lot entier : saut de ligne final, puis une ligne par jeu après l'identité et l'en-tête.
    if (!identical(utils::tail(readBin(fichier, "raw", file.size(fichier)), 1L), as.raw(10L)) ||
        length(readLines(fichier, encoding = "UTF-8")) != TAILLE_LOT + 2L)
      stop("lot incomplet (", TAILLE_LOT, " jeux attendus, saut de ligne final compris) : ", fichier)
    return(utils::read.csv(fichier, comment.char = "#"))
  }
  jeux <- if (MODE == "passage") tirer_lot(l, TAILLE_LOT, 20000L, 20500L) else tirer_lot(l, TAILLE_LOT, DECALAGE + 500L, DECALAGE + 600L)
  d <- do.call(rbind, lapply(seq_len(TAILLE_LOT), function(i) {
    r <- (l - 1L) * TAILLE_LOT + i
    mesurer(jeux[[i]], r, BASE + (if (MODE == "essai") DECALAGE else 0L) + r)
  }))
  provisoire <- paste0(fichier, ".tmp")
  con <- file(provisoire, open = "wb")
  writeLines(identite_lot(l), con, sep = "\n", useBytes = TRUE)
  ecrit <- d
  ecrit[] <- lapply(d, function(x) if (is.double(x)) sprintf("%.17g", x) else x)
  utils::write.csv(ecrit, con, row.names = FALSE, quote = FALSE, eol = "\n")
  close(con)
  if (!file.rename(provisoire, fichier)) stop("écriture du lot impossible : ", fichier)
  faits <<- faits + 1L
  if (l %% 10L == 0L) {
    ecoule <- proc.time()[["elapsed"]] - debut
    cat(sprintf("lot %d sur %d ; %.0f s écoulées ; %.3f s par jeu ; reste environ %.0f min\n", l, LOTS, ecoule,
                ecoule / (faits * TAILLE_LOT), ecoule / faits * (LOTS - l) / 60))
    flush(stdout())
  }
  d
})
duree <- proc.time()[["elapsed"]] - debut
d <- do.call(rbind, lots)
stopifnot(nrow(d) == R, identical(as.integer(d$jeu), seq_len(R)))

exclusion <- d$borne_inf > 1 | d$borne_sup < 1
couvre <- function(i, v) d[[paste0("borne_inf_", i)]] <= v & v <= d[[paste0("borne_sup_", i)]]
valeurs <- list(couverture_globale = !exclusion, intervalles_excluant_1 = d$excluent_un, exclusion_globale_de_1 = exclusion,
                rejets_khi2 = d$p_khi2 <= SEUIL, rejets_signes = d$p_signes <= SEUIL, rejets_suites = d$p_suites <= SEUIL,
                moyenne_O_moins_A = d$observes - d$attendus,
                couverture_1_segment_A = couvre(1L, 1), couverture_1.2_segment_B = couvre(2L, 1.2))
# Lecture d'une grandeur (règle, 3) ; a : sa ligne d'ATTENDUS.
lire <- function(mesure, a, emc) {
  khi2_vraie <- a$grandeur == "rejets_khi2" && !is.na(a$nominal)
  if (khi2_vraie && mesure > TOLERANCE_KHI2) return("ECART")
  distance <- abs(mesure - a$attendue)
  if (distance <= 3 * sqrt(emc^2 + a$erreur^2)) return("conforme")
  exces <- if (startsWith(a$grandeur, "couverture")) a$nominal - mesure else mesure - a$nominal
  if (distance <= a$marge && (khi2_vraie || !isTRUE(exces > 3 * emc))) "ECART ADMIS" else "ECART"
}
conforme <- TRUE
lignes <- character(0)
cat(sprintf("\n%-26s %10s %10s %10s %10s %10s  %s\n", "grandeur", "mesure", "attendue", "EMC", "erreur réf", "bande (3)", "lecture"))
for (g in names(GRANDEURS[[NOM]])) {
  x <- as.numeric(valeurs[[g]])
  a <- attendus[attendus$grandeur == g, ]
  emc <- if (GRANDEURS[[NOM]][[g]] == "moyenne") stats::sd(x) / sqrt(R) else sqrt(a$attendue * (1 - a$attendue) / R)
  bande <- 3 * sqrt(emc^2 + a$erreur^2)
  lecture <- lire(mean(x), a, emc)
  conforme <- conforme && lecture != "ECART"
  ligne <- sprintf("%-26s %10.4f %10.4f %10.4f %10.4f %10.4f  %s", g, mean(x), a$attendue, emc, a$erreur, bande,
                   if (MODE == "essai") "-" else lecture)
  cat(ligne, "\n", sep = "")
  if (g != "rejets_khi2") lignes <- c(lignes, paste(NOM, gsub(" +", " ", ligne)))
}
cat(sprintf(paste0("\ndescriptif : décès observés %.1f et attendus %.1f en moyenne ; intervalles rendus %.0f à %.0f ; excluent 1 : %.4f en",
                   " moyenne, plafond restitué %.4f ; intervalle global excluant 1 : %.4f\n"),
            mean(d$observes), mean(d$attendus), min(d$intervalles), max(d$intervalles), mean(d$excluent_un), mean(d$plafond), mean(exclusion)))
if (faits) cat(sprintf("Durée : %.0f s pour %d jeux calculés, %.3f s par jeu ; extrapolée à 20 000 jeux : %.0f min\n", duree, faits * TAILLE_LOT,
                       duree / (faits * TAILLE_LOT), duree / (faits * TAILLE_LOT) * 20000 / 60))
if (MODE == "passage") {
  releve <- RELEVE_2026_12_31[startsWith(RELEVE_2026_12_31, paste0(NOM, " "))]
  differe <- setdiff(releve, lignes)
  if (length(differe)) cat("Lignes du relevé du 31/12/2026 non retrouvées :\n", paste0("  ", differe, "\n"), sep = "")
  verifier(sprintf("cas %s : %d lignes sans X2 identiques au relevé du 31/12/2026 (règle, 0)", NOM, length(releve)),
           identical(lignes, releve))
  verifier(sprintf("cas %s : aucune grandeur en ECART (règle, 3)", NOM), conforme)
} else
  verifier("essai : tous les jeux mesurés, aucune lecture", nrow(d) == R)
bilan()
