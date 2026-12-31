# -----------------------------------------------------------------------------
#  tests/mesures/constat_suivi_portefeuilles.R : constat de simulation hors CI
#  du suivi d'expérience sur des portefeuilles INDIVIDUELS : couverture des
#  intervalles et niveau des trois tests, X2, signes et suites (issue #662 ;
#  E2.18, E2.19 ; ADR 0029 ; spécification d'actuary-approfondi du 30/12/2026,
#  docs/recherche/2026-12-30-suivi-experience-specification-actuary.md, § 4 et 11)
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
#  1. R = 20 000 jeux par cas, B = 499 réplications par jeu, niveau 95 %, seuil 5 %
#     (atteignable : 25/500). R est fixé d'avance, sans arrêt anticipé.
#  2. Valeur attendue de chaque grandeur : constante ATTENDUS, écrite avant le
#     passage. Source : référence de Poisson à exposition fixée (mode `reference`),
#     calculée sans les fonctions de test ni d'intervalle du moteur. Les expositions
#     de 200 portefeuilles pilotes, tirés sous d'autres graines, y sont tenues pour
#     fixes. Couvertures, exclusions et nombre d'intervalles : sommes exactes sur
#     la loi de Poisson, moyenne des pilotes. Trois tests : 1 000 tirages par
#     pilote, soit 200 000. `erreur` : écart type des moyennes par pilote / racine(200).
#     Moyenne de O - A sous une table vraie : 0, exact (spécification, § 4.1).
#     Sous une table vraie, chaque valeur attendue respecte le nominal (couverture
#     au moins 95 %, rejets au plus 5 %, intervalles qui excluent 1 au plus le
#     plafond restitué), à l'erreur de la référence près.
#  3. Bande : |mesure - attendue| <= 3 x racine(EMC^2 + erreur^2). EMC =
#     racine(p (1 - p) / R) pour une proportion, p étant la valeur attendue ; écart
#     type des jeux / racine(R) pour une moyenne. Lecture : « conforme » dans la
#     bande, « ECART » sinon, dans un sens comme dans l'autre.
#  4. 26 comparaisons : 6 vraie, 6 facteur, 4 disjointe, 4 chevauchement, 6 sexe.
#     Probabilité d'au moins un dépassement fortuit, si toutes les valeurs attendues
#     sont justes : au plus 26 x 0,27 % = 7,0 % (borne de la somme ; approximation
#     normale ; les comparaisons d'un même cas ne sont pas indépendantes).
#  5. En cas d'ECART : le tableau revient à actuary, tel quel. Le script ne se
#     relance pas sous une autre graine ni avec un autre R ; ATTENDUS et la
#     bande ne se retouchent pas.
#  6. Le plafond restitué par l'outil est imprimé à côté du nombre moyen
#     d'intervalles qui excluent 1. Les lignes « descriptif » ne se lisent pas.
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
#    base + 22001 à 22700 la référence (pilotes, segment B, tirages de Poisson).
#  Un essai ne consomme donc aucun jeu du passage.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_suivi_portefeuilles.R <mode> <cas> [dossier]
#  mode : passage (dossier requis, hors du dépôt), essai (100 jeux, sans lecture),
#  reference (rend les lignes d'ATTENDUS du cas). Un fichier CSV est écrit par
#  lot dans le dossier, une ligne par jeu. Une exécution interrompue se reprend
#  par la même commande : les lots écrits par le même script et le même code sont
#  relus, un lot d'une autre origine arrête le script.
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
if (!(length(ARGS) %in% 2:3) || !(ARGS[1L] %in% c("passage", "essai", "reference")) || !(ARGS[2L] %in% CAS) ||
    (ARGS[1L] == "passage" && length(ARGS) != 3L))
  stop("usage : <passage|essai|reference> <", paste(CAS, collapse = "|"), "> [dossier] ; dossier requis pour passage")
MODE <- ARGS[1L]
NOM <- ARGS[2L]
DOSSIER <- if (length(ARGS) == 3L) ARGS[3L] else tempfile("constat_suivi_")
if (!dir.exists(DOSSIER) && !dir.create(DOSSIER, recursive = TRUE)) stop("dossier de sortie impossible à créer : ", DOSSIER)

installer_tablexp(RACINE)
sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = globalenv())

GRAINE_PORTEFEUILLES <- 22720000L
BASE <- GRAINE_PORTEFEUILLES + 25000L * (match(NOM, CAS) - 1L)
TAILLE_LOT <- 100L
LOTS <- if (MODE == "passage") 200L else 1L
R <- LOTS * TAILLE_LOT
B <- 499
NIVEAU <- 0.95
SEUIL <- 0.05
PILOTES <- 200L
TIRAGES <- 1000L
DECALAGE <- c(passage = 0L, essai = 21000L, reference = 22000L)[[MODE]]
TETES <- 6000L

# Valeurs attendues, écrites par le mode `reference` avant tout passage (règle, 2).
#   nature : proportion ou moyenne (EMC de la règle, 3).
ATTENDUS <- utils::read.csv(text = "cas,grandeur,nature,attendue,erreur
vraie,couverture_globale,proportion,0.95456,0.00013
vraie,intervalles_excluant_1,moyenne,0.79546,0.00114
vraie,rejets_khi2,proportion,0.04995,0.00049
vraie,rejets_signes,proportion,0.03393,0.00040
vraie,rejets_suites,proportion,0.03399,0.00050
vraie,moyenne_O_moins_A,moyenne,0,0
facteur,couverture_1_segment_A,proportion,0.95620,0.00018
facteur,couverture_1.2_segment_B,proportion,0.95562,0.00016
facteur,exclusion_globale_de_1,proportion,0.21128,0.00066
facteur,rejets_khi2,proportion,0.09922,0.00082
facteur,rejets_signes,proportion,0.10429,0.00070
facteur,rejets_suites,proportion,0.03284,0.00051
disjointe,exclusion_globale_de_1,proportion,0.14029,0.00008
disjointe,rejets_khi2,proportion,0.06076,0.00054
disjointe,rejets_signes,proportion,0.07756,0.00060
disjointe,rejets_suites,proportion,0.04283,0.00057
chevauchement,exclusion_globale_de_1,proportion,0.00673,0.00001
chevauchement,rejets_khi2,proportion,0.04594,0.00049
chevauchement,rejets_signes,proportion,0.01464,0.00028
chevauchement,rejets_suites,proportion,0.02967,0.00043
sexe,couverture_globale,proportion,0.95504,0.00013
sexe,intervalles_excluant_1,moyenne,0.76094,0.00107
sexe,rejets_khi2,proportion,0.04899,0.00048
sexe,rejets_signes,proportion,0.03658,0.00044
sexe,rejets_suites,proportion,0.03677,0.00045
sexe,moyenne_O_moins_A,moyenne,0,0
", stringsAsFactors = FALSE)

etat <- etat_arbre(RACINE)
cat(if (etat$consigne) sprintf("Arbre : %s ; fichiers modifiés ou non suivis : %d\n", etat$tete, length(etat$modifies))
    else sprintf("Arbre : %s ; état de l'arbre non consigné\n", etat$motif))
IDENTITE <- sprintf("# script %s ; sources du package %s ; %s",
                    unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "constat_suivi_portefeuilles.R"))),
                    empreinte_source(RACINE), R.version.string)
cat(sprintf("Plateforme : %s\n%s\n", R.version$platform, IDENTITE))
cat(sprintf("Mode %s ; cas %s ; %s\n\n", MODE, NOM,
            if (MODE == "reference") sprintf("%d pilotes x %d tirages ; B = %d", PILOTES, TIRAGES, B)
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
# `jeux` portefeuilles du lot l, en liste ; graines : decalage + l, et + 500 + l
# (+ 100 en essai et en référence) pour le segment B du cas facteur.
tirer_lot <- function(l, jeux, decalage, second) {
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
  lapply(split(seq_len(nrow(j)), rang), function(i) { d <- j[i, ]; rownames(d) <- NULL; d })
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
# p de Monte-Carlo de X2, des signes et des suites pour des décès D d'attendus a,
# cellules rangées par séquence ; ouvre : première cellule d'une séquence.
p_tests <- function(D, a, ouvre) {
  m <- cbind(D, matrix(stats::rpois(length(a) * B, a), ncol = B))
  x2 <- colSums((m - a)^2 / a)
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

# Grandeurs lues, par cas : nom -> nature (règle, 3 et 4).
TESTS <- c(rejets_khi2 = "proportion", rejets_signes = "proportion", rejets_suites = "proportion")
GRANDEURS <- list(
  vraie = c(couverture_globale = "proportion", intervalles_excluant_1 = "moyenne", TESTS, moyenne_O_moins_A = "moyenne"),
  facteur = c(couverture_1_segment_A = "proportion", couverture_1.2_segment_B = "proportion", exclusion_globale_de_1 = "proportion", TESTS),
  disjointe = c(exclusion_globale_de_1 = "proportion", TESTS))
GRANDEURS$chevauchement <- GRANDEURS$disjointe
GRANDEURS$sexe <- GRANDEURS$vraie
stopifnot(sum(lengths(GRANDEURS)) == 26L)

if (MODE == "reference") {
  cat("cas,grandeur,nature,attendue,erreur\n")
  referencer()
  verifier("référence de Poisson calculée", TRUE)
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
    if (!identical(readLines(fichier, n = 1L, encoding = "UTF-8"), IDENTITE))
      stop("lot écrit par un autre script ou un autre code : ", fichier)
    return(utils::read.csv(fichier, comment.char = "#"))
  }
  jeux <- if (MODE == "passage") tirer_lot(l, TAILLE_LOT, 20000L, 20500L) else tirer_lot(l, TAILLE_LOT, DECALAGE + 500L, DECALAGE + 600L)
  d <- do.call(rbind, lapply(seq_len(TAILLE_LOT), function(i) {
    r <- (l - 1L) * TAILLE_LOT + i
    mesurer(jeux[[i]], r, BASE + (if (MODE == "essai") DECALAGE else 0L) + r)
  }))
  provisoire <- paste0(fichier, ".tmp")
  con <- file(provisoire, open = "wb")
  writeLines(IDENTITE, con, sep = "\n", useBytes = TRUE)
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
conforme <- TRUE
cat(sprintf("\n%-26s %10s %10s %10s %10s %10s  %s\n", "grandeur", "mesure", "attendue", "EMC", "erreur réf", "bande (3)", "lecture"))
for (g in names(GRANDEURS[[NOM]])) {
  x <- as.numeric(valeurs[[g]])
  a <- attendus[attendus$grandeur == g, ]
  emc <- if (GRANDEURS[[NOM]][[g]] == "moyenne") stats::sd(x) / sqrt(R) else sqrt(a$attendue * (1 - a$attendue) / R)
  bande <- 3 * sqrt(emc^2 + a$erreur^2)
  ok <- abs(mean(x) - a$attendue) <= bande
  conforme <- conforme && isTRUE(ok)
  cat(sprintf("%-26s %10.4f %10.4f %10.4f %10.4f %10.4f  %s\n", g, mean(x), a$attendue, emc, a$erreur, bande,
              if (MODE == "essai") "-" else if (ok) "conforme" else "ECART"))
}
cat(sprintf(paste0("\ndescriptif : décès observés %.1f et attendus %.1f en moyenne ; intervalles rendus %.0f à %.0f ; excluent 1 : %.4f en",
                   " moyenne, plafond restitué %.4f ; intervalle global excluant 1 : %.4f\n"),
            mean(d$observes), mean(d$attendus), min(d$intervalles), max(d$intervalles), mean(d$excluent_un), mean(d$plafond), mean(exclusion)))
if (faits) cat(sprintf("Durée : %.0f s pour %d jeux calculés, %.3f s par jeu ; extrapolée à 20 000 jeux : %.0f min\n", duree, faits * TAILLE_LOT,
                       duree / (faits * TAILLE_LOT), duree / (faits * TAILLE_LOT) * 20000 / 60))
if (MODE == "passage") verifier(sprintf("cas %s : toutes les grandeurs dans la bande de 3 erreurs de Monte-Carlo", NOM), conforme) else
  verifier("essai : tous les jeux mesurés, aucune lecture", nrow(d) == R)
bilan()
