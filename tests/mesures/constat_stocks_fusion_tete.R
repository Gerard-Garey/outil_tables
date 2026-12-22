# -----------------------------------------------------------------------------
#  tests/mesures/constat_stocks_fusion_tete.R : constat de simulation hors CI
#  (E2.19 : nombre de têtes, niveau, région, fausse alarme) de la réunion par
#  tête des contrats sous la recette `stocks_successifs` (issue #190 ;
#  spécification d'actuary-approfondi sur #190, § 8, et son avis sur l'étape
#  (C) de B70, PR #619, 22/12/2026 ; réunion F2, M1158). Fichier propre :
#  l'oracle et les identités de constat_stocks_successifs.R (#180) supposent
#  un contrat par tête.
#
#  Hors des batteries : aucun seuil statistique ne fait échouer le script ;
#  verifier() ne contrôle que l'exécution et les identités exactes
#  (ci-dessous). Statut des chiffres : constat de simulation. L'erreur de
#  Monte-Carlo (nombre R de jeux : s / sqrt(R)) ne se confond pas avec
#  l'erreur d'estimation de chaque jeu (1 / sqrt(D)), résumée à part.
#
#  Loi vraie (celle de simuler_reference(), tests/reference/outils_reference.R) :
#  décès Gompertz-Makeham (A = 2e-4, B = 2,5e-5, c = 1,1), facteurs H 1, F 0,6
#  (sur q_x) ; rachat constant 5 % par contrat ; force constante par âge
#  entier (mu = -ln(1 - q)). Période 2015-2024, délai 0, segmentation par
#  sexe, convention `dernier_anniversaire`, par_annee FALSE. Le plan s'arrête
#  à l'étape `exposition` : aucune grandeur ne vient de l'étape `brut`.
#
#  Passages (table PASSAGES ; clé `passage`) : quatre séries, jamais cumulées
#  (la suite dépend du premier résultat) :
#   premier      : jeux 1 à 400, lectures L, T, M sur T1 et T2, T3 sur les
#                  jeux 1 à 100 ; règle du § 8, |Z| <= 1,96 par test. Exécuté
#                  le 22/12/2026 sur la base 0e356f3 (EMPREINTE_CODE
#                  f8a2420035a463fb83059a5fd7b41caa) : trois rejets sur six,
#                  tous chez les hommes, témoin L compris ;
#   diagnostic   : jeux 401 à 1400, L seule ; décidé après ces rejets, sans
#                  règle préalable : descriptif, ne vaut pas confirmation ;
#   confirmation : jeux 1401 à 2600, L et T sur T1 et T2 (ni M, ni T3) ; les
#                  mêmes six tests, règle fixée avant l'exécution : p = 2
#                  Phi(-|Z|) ajustées par la méthode de Holm, rejet si p
#                  ajustée <= 0,05 ; risque global au plus 5 % sous toute
#                  dépendance (asymptotique en R). Aucun rejet : les rejets du
#                  premier passage ne sont pas confirmés, aucun biais détecté
#                  aux intervalles imprimés près (non « absence de biais »).
#                  Au moins un rejet, ou une identité en échec : arrêt et
#                  retour à actuary, aucun autre passage à nouvelles graines.
#                  Un jeu refusé ou en erreur : arrêt, aucune statistique
#                  partielle, retour à actuary.
#                  Ni arrêt anticipé, ni R modifié en cours de route ;
#   t3b          : jeux 1 à 100, T et M sur T1, scénario T3b ; descriptif.
#
#  Scénarios : mode `uniforme_multi`, n = 2e4 têtes, 1, 2 ou 3 contrats de
#  probabilités 0,5, 0,3 et 0,2, âge à la première entrée 20 à 75, origine
#  2005-01-01 :
#   T1 : grille annuelle 2014-12-31, ..., 2024-12-31 ;
#   T2 : mêmes jeux que T1 (réemploi A1 de #176 : même jeu propre, projeté
#        sur une autre grille), deux inventaires (2014-12-31 et 2024-12-31) ;
#   T3 : jeux de T1, défaut `inventaire_hors_grille` du simulateur, motif
#        exclu au plan ; nombre = round(1 % des lignes d'inventaire du jeu).
#        1 % des lignes d'inventaire (lecture confirmée par actuary). Le
#        défaut frappe le premier inventaire de contrats tirés uniformément :
#        l'exclusion ne dépend pas de la durée, et ce scénario n'illustre pas
#        la limite du § 2.3 (voir T3b). Les contrats sans ligne d'inventaire
#        ne peuvent pas être altérés, d'où un effet propre à M ;
#   T3b : jeux de T1, même nombre de lignes, tirées uniformément sans remise
#        parmi toutes les lignes d'inventaire du jeu, date avancée d'un jour,
#        même motif exclu : un contrat est écarté d'autant plus souvent qu'il
#        a de lignes (limite du § 2.3).
#  Trois lectures : L (lignes du jeu propre, id_contrat et id_tete, recette
#  `lignes_dates_completes`) ; T (stocks, deux identifiants,
#  entree_entre_inventaires = "premier_inventaire") ; M (stocks, "milieu").
#
#  Grandeurs, par jeu, sexe et lecture : D (décès comptés), E = somme des
#  E^c_x (années d'âge), A = somme des E^c_x mu_x (loi vraie), U = D - A.
#   - L et T : test de H0 E[U] = 0, Z = Ubar sqrt(R) / s_U (asymptotique en
#     R), règle du passage ; le nombre total de tests est imprimé. H0 est
#     vraie en temps continu (identité du compensateur), à un écart d'environ
#     ½ jour par sortie près, dû aux dates entières (de l'ordre de +0,02 % des
#     attendus). La lecture L de T2 est celle de T1, non recomptée ;
#   - T contre L : écart apparié U_T - U_L et son intervalle ± 1,96 s /
#     sqrt(R) ; sans test ;
#   - M : biais apparié Delta = U_M - U_L et son intervalle, en décès et
#     rapporté à E[A_M] ; sans seuil ni test ;
#   - T3 et T3b, T et M : effets appariés de l'exclusion, avec / sans (même
#     jeu, sans défaut) - 1, sur D/A, D, A et E ; écart apparié des effets
#     M - T sur D/A ; sans test.
#  Les lignes « H+F » (deux sexes réunis) sont descriptives, hors des tests.
#
#  Identités exactes, vérifiées sur chaque jeu (un échec fait échouer le
#  script ; § 9, critères 3 et 4), selon les lectures du passage :
#   - DM : décès par cellule de M égaux à ceux de L (0 pour une cellule absente
#     de l'autre lecture) ;
#   - C3 : sous T, exposition en jours et décès de chaque cellule au plus égaux
#     à ceux de L ;
#   - C4_T, C4_M : tetes, tetes_multi_contrats et tetes_presentes égaux aux
#     décomptes du simulateur ; tetes_deces = décès comptés +
#     deces_tetes_sans_fenetre ;
#   - EXCL_T, EXCL_M (T3) : lignes et contrats exclus par propagation égaux aux
#     décomptes du simulateur ; (T3b) : lignes exclues par propagation = lignes
#     des contrats touchés - lignes altérées, et contrats touchés gardant une
#     ligne non altérée ;
#   - premier jeu d'un passage qui lit les stocks : forme stocks (projeter_stocks()
#     sur le jeu propre, simulé une fois) identical() à celle de
#     simuler_portefeuille(forme =).
#
#  Graines (M1163 ; déclarées dans tests/controles/graines_admises.csv) : jeu r
#  sous GRAINE_JEU + r, r < 4000 ; défauts de T3 sous GRAINE_DEFAUTS + r,
#  r < 2000 (M1162) ; lignes altérées de T3b sous GRAINE_DEFAUTS + DECALAGE_T3B
#  + r, r < 2000. Aucune étape aléatoire dans les plans.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_stocks_fusion_tete.R [cle=valeur ...]
#  Clés : passage (premier, défaut ; diagnostic ; confirmation ; t3b) ;
#  grandeurs (fichier .rds où écrire les grandeurs de chaque jeu ; défaut :
#  aucun ; dossier existant, fichier absent) ; relire (fichier .rds écrit par
#  `grandeurs` : réimprime les tables sans simuler) ; pour les essais
#  seulement : jeux, jeux_t3, tetes, depart (r du premier jeu). Une clé d'essai qui change un défaut imprime « ESSAI :
#  passage non consignable » ; un essai refuse de lire les jeux réservés à
#  `confirmation`, et sous t3b ceux de `t3b`.
#  Durée (Xeon 2,1 GHz, un cœur, hôte partagé, 22/12/2026) : premier 42,1 min
#  mesurées (6,31 s par jeu, T3 compris) ; estimées par
#  essai sur des jeux déjà lus : confirmation 53 à 72 min (2,64 à 3,60 s par
#  jeu selon la charge), t3b 10 min (6,2 s par jeu).
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
cat(R.version.string, "\n")
# Locale requise : les libellés du script et du package sont en UTF-8.
if (!isTRUE(l10n_info()[["UTF-8"]])) {
  verifier("locale UTF-8 requise (l10n_info()[[\"UTF-8\"]])", FALSE)
  bilan()
}
installer_tablexp(RACINE)

# --- paramètres ----------------------------------------------------------------
ARGS <- commandArgs(trailingOnly = TRUE)
CLES <- c("passage", "grandeurs", "relire", "jeux", "jeux_t3", "tetes", "depart")
argument <- function(cle, defaut) {
  a <- grep(paste0("^", cle, "="), ARGS, value = TRUE)
  if (length(a)) sub("^[^=]*=", "", a[length(a)]) else defaut
}
inconnus <- ARGS[!(sub("=.*$", "", ARGS) %in% CLES & grepl("=", ARGS, fixed = TRUE))]
if (length(inconnus)) stop(sprintf("argument(s) inconnu(s) : %s", paste(inconnus, collapse = ", ")), call. = FALSE)

# Passages (en-tête) : premier jeu, nombre de jeux, nombre de jeux de T3,
# lectures (L, T, M), grilles lues, scénario T3b, règle des tests : « seuil »
# (|Z| <= Z_CRIT par test), « holm » (p ajustées par Holm au niveau
# NIVEAU_GLOBAL), « aucune » (descriptif). Règle et jeux de `confirmation`
# fixés avant son exécution : ne pas les modifier après elle.
PASSAGES <- list(
  premier      = list(depart = 1L,    jeux = 400L,  jeux_t3 = 100L, lectures = c("L", "T", "M"), grilles = c("T1", "T2"), t3b = FALSE, regle = "seuil"),
  diagnostic   = list(depart = 401L,  jeux = 1000L, jeux_t3 = 0L,   lectures = "L",              grilles = character(0),  t3b = FALSE, regle = "aucune"),
  confirmation = list(depart = 1401L, jeux = 1200L, jeux_t3 = 0L,   lectures = c("L", "T"),      grilles = c("T1", "T2"), t3b = FALSE, regle = "holm"),
  t3b          = list(depart = 1L,    jeux = 100L,  jeux_t3 = 0L,   lectures = c("T", "M"),      grilles = "T1",          t3b = TRUE,  regle = "aucune"))
N_DEFAUT <- 2e4
Z_CRIT <- 1.96
NIVEAU_GLOBAL <- 0.05
FICHIER_GRANDEURS <- argument("grandeurs", "")
FICHIER_RELU <- argument("relire", "")
RELU <- if (nzchar(FICHIER_RELU)) readRDS(FICHIER_RELU)   # NULL : passage simulé
# Un fichier écrit par la première version du script ne porte pas de
# métadonnées (champ `passage` absent) : premier passage seulement.
PASSAGE <- argument("passage", if (is.null(RELU$passage)) "premier" else RELU$passage)
if (!(PASSAGE %in% names(PASSAGES)))
  stop(sprintf("passage inconnu : %s (admis : %s)", PASSAGE, paste(names(PASSAGES), collapse = ", ")), call. = FALSE)
if (!is.null(RELU) && is.null(RELU$passage) && PASSAGE != "premier")
  stop("le fichier relu ne nomme pas son passage : premier passage seulement", call. = FALSE)
if (!is.null(RELU$passage) && RELU$passage != PASSAGE)
  stop(sprintf("le fichier relu porte le passage %s, non %s", RELU$passage, PASSAGE), call. = FALSE)
PSG <- PASSAGES[[PASSAGE]]
R_JEUX <- as.integer(argument("jeux", PSG$jeux))
R_JEUX_T3 <- as.integer(argument("jeux_t3", PSG$jeux_t3))
DEPART <- as.integer(argument("depart", PSG$depart))
N_TETES <- as.numeric(argument("tetes", N_DEFAUT))
if (!is.null(RELU)) {
  if (length(intersect(sub("=.*$", "", ARGS), c("grandeurs", "jeux", "jeux_t3", "tetes", "depart"))))
    stop("relire : les clés grandeurs, jeux, jeux_t3, tetes et depart sont sans objet", call. = FALSE)
  R_JEUX <- nrow(RELU$commun); R_JEUX_T3 <- if (is.null(RELU$T3)) 0L else nrow(RELU$T3)
  if (!is.null(RELU$passage)) { DEPART <- RELU$depart; N_TETES <- RELU$tetes }
}
JEUX <- DEPART + seq_len(R_JEUX) - 1L
ESSAI <- R_JEUX != PSG$jeux || R_JEUX_T3 != PSG$jeux_t3 || DEPART != PSG$depart || N_TETES != N_DEFAUT
GRAINE_JEU <- 22501000L
GRAINE_DEFAUTS <- 22505000L
DECALAGE_T3B <- 2000L
stopifnot(R_JEUX >= 2L, DEPART >= 1L, max(JEUX) < 4000L)   # au-delà, les jeux rejoindraient les graines de défauts
stopifnot(R_JEUX_T3 == 0L || (PSG$jeux_t3 > 0L && R_JEUX_T3 >= 2L && R_JEUX_T3 <= R_JEUX))
# Au-delà, les défauts de T3 rejoindraient les graines de T3b, ou celles de T3b
# sortiraient de la plage déclarée.
stopifnot(R_JEUX_T3 == 0L || DEPART + R_JEUX_T3 - 1L < DECALAGE_T3B, !PSG$t3b || max(JEUX) < DECALAGE_T3B)
# Un essai ne lit jamais les jeux d'un passage dont la règle ou le contenu est
# fixé avant l'exécution.
if (ESSAI && is.null(RELU)) for (nm in c("confirmation", if (PSG$t3b) "t3b")) {
  res <- PASSAGES[[nm]]
  if (any(JEUX %in% (res$depart + seq_len(res$jeux) - 1L)))
    stop(sprintf("essai refusé : les jeux %d à %d sont réservés au passage %s (clé depart)", res$depart,
                 res$depart + res$jeux - 1L, nm), call. = FALSE)
}
# Fichier de sortie contrôlé avant la simulation ; jamais écrasé.
if (nzchar(FICHIER_GRANDEURS)) {
  dossier <- dirname(FICHIER_GRANDEURS)
  if (!dir.exists(dossier) || file.access(dossier, 2L) != 0L)
    stop(sprintf("grandeurs : dossier absent ou non inscriptible : %s", dossier), call. = FALSE)
  if (file.exists(FICHIER_GRANDEURS))
    stop(sprintf("grandeurs : fichier déjà présent, non écrasé : %s", FICHIER_GRANDEURS), call. = FALSE)
}
annoncer_essai <- function() if (ESSAI) cat("ESSAI : passage non consignable\n")
PART_T3 <- 0.01
MOTIF_T3 <- "inventaire_hors_grille"
SEXES <- c("H", "F")

D <- as.Date
PER <- list(debut = D("2015-01-01"), fin = D("2024-12-31"))
GRILLES <- list(T1 = seq(D("2014-12-31"), D("2024-12-31"), by = "year"), T2 = D(c("2014-12-31", "2024-12-31")))
gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
FACTEURS <- c(H = 1, F = 0.6)
LOI <- list(deces = list(table = gm, facteurs = FACTEURS), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
# Force de décès vraie par sexe, indexée par âge + 1 (q_s = min(f_s q, 1),
# mu = -ln(1 - q) : loi_effective() du simulateur).
MU_VRAI <- lapply(FACTEURS, function(f) -log1p(-pmin(f * gm$qx[order(gm$age)], 1)))
PF <- list(mode = "uniforme_multi", n = N_TETES, proportion_hommes = 0.5, age_min = 20, age_max = 75,
           origine = D("2005-01-01"), loi_contrats = c(0.5, 0.3, 0.2))
ROLES_L <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
             date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
ROLES_S <- c(id_contrat = "id_contrat", id_tete = "id_tete", type_ligne = "type_ligne",
             date_inventaire = "date_inventaire", sexe = "sexe", date_naissance = "date_naissance",
             date_sortie = "date_sortie", cause_sortie = "cause_sortie")
MODES <- c(T = "premier_inventaire", M = "milieu")

# Plan : `mode` NULL pour la lecture L (lignes), sinon le mode d'entrée des
# stocks et la grille `grille`.
plan_lecture <- function(mode = NULL, grille = NULL, exclusions = character(0)) {
  ex <- list(convention = "dernier_anniversaire", par_annee = FALSE)
  p <- list(transition = list(depart = "vivant", arrivee = "deces"), periode = PER, delai_declaration = 0,
            validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                                  usage_declare = character(0)))
  if (!is.null(mode)) { p$inventaires <- grille; ex$entree_entre_inventaires <- mode }
  c(p, list(segmentation = "sexe", etapes = list(donnees = list(exclusions = exclusions), exposition = ex)))
}

# --- outils ------------------------------------------------------------------------
# Avertissements : codes du résultat (x$avertissements), décomptés par lecture,
# une fois par construction.
AVERTIS <- new.env(); AVERTIS$codes <- list()
construire <- function(donnees, roles, plan, lecture) {
  x <- withCallingHandlers(construire_table(donnees, roles, plan), warning = function(w) invokeRestart("muffleWarning"))
  for (cd in unique(x$avertissements$code)) {
    nm <- paste(lecture, cd, sep = " : ")
    AVERTIS$codes[[nm]] <- c(AVERTIS$codes[[nm]], 0L)[1L] + 1L
  }
  x
}

# Grandeurs d'une lecture : par sexe, D, E, A.
lire <- function(x, prefixe) {
  ex <- x$etapes$exposition$resultat$exposition
  o <- list()
  for (sx in SEXES) {
    i <- ex$sexe == sx
    o[[paste(prefixe, sx, "D", sep = "|")]] <- sum(ex$evenements[i])
    o[[paste(prefixe, sx, "E", sep = "|")]] <- sum(ex$exposition_centrale[i])
    o[[paste(prefixe, sx, "A", sep = "|")]] <- sum(ex$exposition_centrale[i] * MU_VRAI[[sx]][ex$age[i] + 1L])
  }
  o
}

# Identités exactes et relevés d'une grille : lecture T (xt) et, si elle est
# demandée, M (xm, sinon NULL) contre L ; `dc` : décomptes du simulateur.
identites <- function(xl, xt, xm, dc, sc) {
  table_ex <- function(x) x$etapes$exposition$resultat$exposition
  cle <- function(e) paste(e$sexe, e$age)
  el <- table_ex(xl); et <- table_ex(xt)
  k <- match(cle(et), cle(el))
  c4 <- function(x) {
    r <- x$etapes$donnees$diagnostics$releves; dg <- x$etapes$exposition$diagnostics
    identical(r$tetes, dc$tetes) && identical(r$tetes_multi_contrats, dc$tetes_multi_contrats) &&
      identical(r$inventaires$tetes_presentes, dc$tetes_presentes) &&
      identical(dg$evenements + dg$deces_tetes_sans_fenetre, dc$tetes_deces)
  }
  dt <- xt$etapes$exposition$diagnostics
  c3 <- !anyNA(k) && all(et$exposition_jours <= el$exposition_jours[k]) && all(et$evenements <= el$evenements[k])
  tetes <- list(tetes = dc$tetes, tetes_multi = dc$tetes_multi_contrats, tetes_deces = dc$tetes_deces,
                deces_sans_fenetre_T = dt$deces_tetes_sans_fenetre)
  if (is.null(xm)) {
    o <- c(list(`id|C3` = c3, `id|C4_T` = c4(xt)), tetes, list(disjoints_T = dt$disjoints))
  } else {
    em <- table_ex(xm); dm <- xm$etapes$exposition$diagnostics
    cles <- union(cle(el), cle(em))
    deces <- function(e) { v <- e$evenements[match(cles, cle(e))]; v[is.na(v)] <- 0L; v }
    o <- c(list(`id|DM` = identical(deces(el), deces(em)), `id|C3` = c3, `id|C4_T` = c4(xt), `id|C4_M` = c4(xm)), tetes,
           list(part_imputee_M = dm$exposition_imputee_jours / dm$exposition_jours, chevauchements_M = dm$chevauchements,
                disjoints_M = dm$disjoints, disjoints_T = dt$disjoints))
  }
  names(o) <- paste(sc, names(o), sep = "|")
  o
}

# Lectures T et M d'une base en stocks altérée (motif MOTIF_T3 exclu), sous
# le préfixe `sc` ; `propagation` : c(lignes, contrats) exclus par propagation
# attendus (entiers), identité EXCL.
lire_exclusion <- function(donnees, sc, propagation) {
  o <- list()
  for (m in names(MODES)) {
    x <- construire(donnees, ROLES_S, plan_lecture(MODES[[m]], GRILLES$T1, MOTIF_T3), paste(sc, m))
    rl <- x$etapes$donnees$diagnostics$releves
    o <- c(o, lire(x, paste(sc, m, sep = "|")))
    o[[paste0(sc, "|id|EXCL_", m)]] <-
      identical(c(rl$lignes_exclues_par_propagation, rl$unites_exclues_par_propagation), propagation)
  }
  o
}

# --- un jeu ------------------------------------------------------------------------
# Jeu r du passage : le jeu propre est simulé une fois, lu en lignes (L), puis
# projeté sur les grilles du passage ; T3 si `t3` (défauts injectés par le
# simulateur, qui retire le même jeu propre sous la même graine) ; T3b sous le
# passage du même nom. list(commun, T3, T3b) de listes plates de grandeurs.
un_jeu <- function(r, t3) {
  gj <- GRAINE_JEU + r
  j <- simuler_portefeuille(LOI, PF, PER, gj)
  xl <- if ("L" %in% PSG$lectures) construire(j, ROLES_L, plan_lecture(), "L")
  o <- if (is.null(xl)) list() else lire(xl, "L")
  for (sc in PSG$grilles) {
    g <- GRILLES[[sc]]
    p <- tablexp:::projeter_stocks(j, g, multi = TRUE)
    if (sc == "T1") { p1 <- p; nombre <- round(PART_T3 * p$decomptes$lignes[["inventaire"]]) }
    if (r == DEPART) {
      s <- simuler_portefeuille(LOI, PF, PER, gj, forme = list(nom = "stocks_successifs", inventaires = g))
      dc <- attr(s, "simulation")$forme$decomptes; attr(s, "simulation") <- NULL
      verifier(sprintf("%s, jeu %d : forme stocks et décomptes identical() à ceux de simuler_portefeuille(forme =)", sc, r),
               identical(s, p$lignes) && identical(dc, p$decomptes))
    }
    modes <- intersect(names(MODES), PSG$lectures)
    x <- lapply(stats::setNames(modes, modes), function(m)
      construire(p$lignes, ROLES_S, plan_lecture(MODES[[m]], g), paste(sc, m)))
    for (m in modes) o <- c(o, lire(x[[m]], paste(sc, m, sep = "|")))
    if (!is.null(xl)) o <- c(o, identites(xl, x$T, x$M, p$decomptes, sc))
  }
  o3 <- if (t3) {
    s <- simuler_portefeuille(LOI, PF, PER, gj, forme = list(nom = "stocks_successifs", inventaires = GRILLES$T1),
                              defauts = list(graine = GRAINE_DEFAUTS + r, declarations = list(
                                list(type = MOTIF_T3, cible = c("deces", "rachat", "en_cours"), nombre = nombre))))
    df <- attr(s, "defauts")$decomptes
    c(list(`T3|lignes_alterees` = df$lignes_alterees,
           `T3|part_lignes` = df$lignes_alterees / p1$decomptes$lignes[["inventaire"]],
           `T3|part_contrats` = df$declarations$retenues / df$declarations$eligibles,
           `T3|part_lignes_ecartees` = (df$lignes_alterees + df$lignes_propagation) / df$lignes),
      lire_exclusion(s, "T3", c(df$lignes_propagation, df$unites_propagation)))
  }
  o3b <- if (PSG$t3b) {
    s <- p1$lignes
    inv <- which(s$type_ligne == "inventaire")
    l <- inv[tablexp:::sous_graine(GRAINE_DEFAUTS + DECALAGE_T3B + r, sample.int(length(inv), nombre))]
    s$date_inventaire[l] <- s$date_inventaire[l] + 1
    stopifnot(!any(s$date_inventaire[l] %in% GRILLES$T1))
    touches <- unique(s$id_contrat[l])
    reste <- setdiff(which(s$id_contrat %in% touches), l)
    c(list(`T3b|lignes_alterees` = length(l), `T3b|part_lignes` = length(l) / length(inv),
           `T3b|part_contrats` = length(touches) / length(unique(s$id_contrat[inv])),
           `T3b|part_lignes_ecartees` = (length(l) + length(reste)) / nrow(s)),
      lire_exclusion(s, "T3b", c(length(reste), length(unique(s$id_contrat[reste])))))
  }
  list(commun = o, T3 = o3, T3b = o3b)
}

# --- présentation ------------------------------------------------------------------
imprimer <- function(df) { op <- options(width = 250); on.exit(options(op)); print(df, row.names = FALSE, right = FALSE) }
resume <- function(v) sprintf("moyenne %.5g, min %.5g, max %.5g", mean(v), min(v), max(v))
et_mc <- function(v) sd(v) / sqrt(length(v))
pct <- function(v, d = 3) sprintf(paste0("%+.", d, "f %%"), 100 * v)    # signé : écarts, bornes
pct_e <- function(v, d = 3) sprintf(paste0("%.", d, "f %%"), 100 * v)   # erreurs types, écarts-types
intervalle <- function(m, e, f = pct) sprintf("[%s ; %s]", f(m - Z_CRIT * e), f(m + Z_CRIT * e))
# Colonne d'une grandeur (D, E, A) d'une lecture ; sexe « H+F » : somme.
grandeur <- function(m, lecture, sx, quoi) {
  if (sx == "H+F") m[, paste(lecture, "H", quoi, sep = "|")] + m[, paste(lecture, "F", quoi, sep = "|")]
  else m[, paste(lecture, sx, quoi, sep = "|")]
}
ecart_u <- function(m, lecture, sx) grandeur(m, lecture, sx, "D") - grandeur(m, lecture, sx, "A")
imprimer_identites <- function(m, prefixe) {
  for (nm in grep(paste0("^", prefixe, "\\|id\\|"), colnames(m), value = TRUE)) {
    v <- as.logical(m[, nm]); id <- sub("^.*\\|id\\|", "", nm)
    cat(sprintf("  %s %-6s : tenue dans %d jeux sur %d\n", prefixe, id, sum(v), length(v)))
    verifier(sprintf("%s : identité %s sur chaque jeu", prefixe, id), all(v))
  }
}

# Rapport des grandeurs `m` du passage : seules les lectures présentes sont
# imprimées.
rapport_commun <- function(m) {
  R <- nrow(m)
  tous <- c(SEXES, "H+F")
  a <- function(lx) paste(lx, "H|D", sep = "|") %in% colnames(m)
  cat(sprintf("\n=== Passage %s, jeux sans défaut : %d jeux (r = %d à %d), n = %.0f têtes ===\n", PASSAGE, R, min(JEUX),
              max(JEUX), N_TETES))
  temoin <- if (a("L")) "L" else "T1|T"
  cat(sprintf("\nErreur d'estimation (par jeu, lecture %s) :\n", sub("|", " ", temoin, fixed = TRUE)))
  for (sx in tous) {
    dl <- grandeur(m, temoin, sx, "D")
    cat(sprintf("  %-3s : décès D %s ; exposition E (années) %s ; 1/sqrt(D) moyen %.4f\n", sx, resume(dl),
                resume(grandeur(m, temoin, sx, "E")), mean(1 / sqrt(dl))))
  }
  if (!a("L")) return(invisible())
  for (sc in PSG$grilles) {
    releve <- function(nm) if (paste(sc, nm, sep = "|") %in% colnames(m)) resume(m[, paste(sc, nm, sep = "|")]) else "non lue"
    cat(sprintf("  %s : têtes %s ; à plusieurs contrats %s ; chevauchements (M) %s ; disjoints (T) %s, (M) %s\n", sc,
                releve("tetes"), releve("tetes_multi"), releve("chevauchements_M"), releve("disjoints_T"), releve("disjoints_M")))
    cat(sprintf("  %s : décès de têtes %s, dont non comptés sous T %s ; part de l'exposition imputée sous M %s\n", sc,
                releve("tetes_deces"), releve("deces_sans_fenetre_T"), releve("part_imputee_M")))
  }

  stocks <- unlist(lapply(PSG$grilles, function(sc) paste(sc, names(MODES), sep = "|")))
  stocks <- stocks[vapply(stocks, a, NA)]
  if (length(stocks)) {
    cat("\nÉcarts d'exposition et de décès à L (constats de simulation ; moyenne, erreur type de Monte-Carlo, écart-type entre jeux) :\n")
    lg <- list()
    for (lx in stocks) for (sx in tous) {
      e <- grandeur(m, lx, sx, "E") / grandeur(m, "L", sx, "E") - 1; d <- grandeur(m, lx, sx, "D") / grandeur(m, "L", sx, "D") - 1
      lg[[length(lg) + 1L]] <- data.frame(lecture = sub("|", " ", lx, fixed = TRUE), sexe = sx, `E/E_L - 1` = pct(mean(e), 4),
        et_MC = pct_e(et_mc(e), 4), ecart_type = pct_e(sd(e), 4), `max |.|` = pct_e(max(abs(e)), 4),
        `D/D_L - 1` = pct(mean(d)), et_MC_D = pct_e(et_mc(d)), check.names = FALSE, stringsAsFactors = FALSE)
    }
    imprimer(do.call(rbind, lg))
  }

  ligne_u <- function(lx, sx) {
    U <- ecart_u(m, lx, sx); Ab <- mean(grandeur(m, lx, sx, "A")); e <- et_mc(U)
    data.frame(lecture = sub("|", " ", lx, fixed = TRUE), sexe = sx, R = R, Ubar = round(mean(U), 3), s_U = round(sd(U), 3),
               Abar = round(Ab, 2), `Ubar/Abar` = pct(mean(U) / Ab), et_MC = pct_e(e / Ab),
               IC95_MC = intervalle(mean(U) / Ab, e / Ab), check.names = FALSE, stringsAsFactors = FALSE)
  }
  lectures <- c("L", grep("|T", stocks, fixed = TRUE, value = TRUE))
  descriptives <- lapply(lectures, ligne_u, sx = "H+F")
  if (PSG$regle == "aucune") {
    descriptives <- unlist(lapply(lectures, function(lx) lapply(tous, function(sx) ligne_u(lx, sx))), recursive = FALSE)
    cat("\nU = D - A, passage descriptif : aucune règle fixée d'avance, aucun test (et_MC : erreur type de Ubar/Abar, Abar tenu pour fixe, premier ordre) :\n")
  } else {
    tests <- expand.grid(sexe = SEXES, lecture = lectures, stringsAsFactors = FALSE)
    Z <- mapply(function(lx, sx) { U <- ecart_u(m, lx, sx); mean(U) / et_mc(U) }, tests$lecture, tests$sexe)
    tt <- do.call(rbind, Map(ligne_u, tests$lecture, tests$sexe)); tt$Z <- round(Z, 3)
    if (PSG$regle == "holm") {
      p <- 2 * stats::pnorm(-abs(Z)); pa <- stats::p.adjust(p, method = "holm")
      tt$p <- signif(p, 3); tt$p_Holm <- signif(pa, 3); rejet <- pa <= NIVEAU_GLOBAL
      regle <- sprintf(paste("p = 2 Phi(-|Z|) ajustées par Holm sur les %d tests, rejet si p ajustée <= %.2f ; risque global au plus %.0f %%",
                             "sous toute dépendance (asymptotique en R) ; règle fixée avant l'exécution"), nrow(tt), NIVEAU_GLOBAL,
                       100 * NIVEAU_GLOBAL)
    } else {
      rejet <- abs(Z) > Z_CRIT
      regle <- sprintf("région de non-rejet |Z| <= %.2f, fausse alarme 5 %% par test (asymptotique en R)", Z_CRIT)
    }
    tt$verdict <- ifelse(rejet, "rejeté", "non rejeté")
    cat(sprintf("\nTests (E2.19) de H0 E[U] = 0, U = D - A, L et T : Z = Ubar sqrt(R) / s_U ; %s ; et_MC : erreur type de Ubar/Abar, Abar tenu pour fixe (premier ordre) :\n",
                regle))
    imprimer(tt)
    cat(sprintf("Nombre total de tests : %d ; %d rejet(s) observé(s)%s\n", nrow(tt), sum(rejet),
                if (PSG$regle == "seuil") sprintf(" ; %.2f fausse(s) alarme(s) attendue(s) sous H0", 0.05 * nrow(tt)) else ""))
    cat("Les lectures L et T portent sur les mêmes jeux : leurs U sont corrélés, et des rejets simultanés ne sont pas des constats indépendants.\n")
    if (PSG$regle == "holm")
      cat(if (any(rejet)) "Au moins un rejet : arrêt et retour à actuary (écart apparié U_T - U_L ci-dessous) ; aucun autre passage à nouvelles graines.\n"
          else "Aucun rejet : aucun biais détecté, aux intervalles imprimés près (ce n'est pas un constat d'absence de biais).\n")
    cat("\nMêmes grandeurs, descriptives, hors des tests (deux sexes réunis ; M) :\n")
    descriptives <- c(descriptives, unlist(lapply(grep("|M", stocks, fixed = TRUE, value = TRUE), function(lx)
      lapply(tous, function(sx) ligne_u(lx, sx))), recursive = FALSE))
  }
  imprimer(do.call(rbind, descriptives))

  # Écarts appariés d'une lecture à L : U - U_L, en décès et rapportés à E[A]
  # de la lecture.
  apparies <- function(lx, sexes) do.call(rbind, lapply(sexes, function(sx) {
    Dl <- ecart_u(m, lx, sx) - ecart_u(m, "L", sx); Ab <- mean(grandeur(m, lx, sx, "A")); e <- et_mc(Dl)
    data.frame(lecture = sub("|", " ", lx, fixed = TRUE), sexe = sx, R = R, ecart = round(mean(Dl), 4), et_MC = signif(e, 3),
      IC95_MC = intervalle(mean(Dl), e, function(v) sprintf("%+.3f", v)), `ecart/E[A]` = pct(mean(Dl) / Ab),
      et_MC_rel = pct_e(e / Ab), IC95_MC_rel = intervalle(mean(Dl) / Ab, e / Ab), check.names = FALSE, stringsAsFactors = FALSE)
  }))
  lm <- grep("|M", stocks, fixed = TRUE, value = TRUE); lt <- grep("|T", stocks, fixed = TRUE, value = TRUE)
  if (length(lm)) cat("Le biais de M se lit sur Delta (ci-dessous), non sur U_M/A_M : le second porte la fluctuation de U_L, commune aux lectures.\n")
  if (length(lt)) {
    cat("\nÉcart apparié de T, U_T - U_L (constat de simulation, sans test) :\n")
    imprimer(do.call(rbind, lapply(lt, apparies, sexes = SEXES)))
  }
  if (length(lm)) {
    cat("\nBiais apparié de M, Delta = U_M - U_L (constat de simulation, sans seuil) :\n")
    imprimer(do.call(rbind, lapply(lm, apparies, sexes = tous)))
  }
  if (length(PSG$grilles)) cat("\nIdentités exactes :\n")
  for (sc in PSG$grilles) imprimer_identites(m, sc)
}

# Rapport de T3 ou T3b (`sc`) ; `m0` : grandeurs de T1 sans défaut des mêmes
# jeux, dans le même ordre.
rapport_exclusion <- function(sc, m, m0) {
  R <- nrow(m); tous <- c(SEXES, "H+F")
  col <- function(nm) m[, paste(sc, nm, sep = "|")]
  cat(sprintf("\n=== %s : %d jeux (r = %d à %d), motif %s sur 1 %% des lignes d'inventaire (%s), exclu ===\n", sc, R, min(JEUX),
              min(JEUX) + R - 1L, MOTIF_T3,
              if (sc == "T3") "premier inventaire de contrats tirés uniformément" else "lignes tirées uniformément"))
  cat(sprintf("  lignes altérées %s ; part des lignes d'inventaire %s ; part des contrats inventoriés écartés %s ; part des lignes écartées, propagation comprise %s\n",
              resume(col("lignes_alterees")), resume(col("part_lignes")), resume(col("part_contrats")),
              resume(col("part_lignes_ecartees"))))
  cat("\nEffets appariés de l'exclusion, avec / sans (même jeu, sans défaut) - 1 (constats de simulation, sans test) :\n")
  effet <- function(x, sx, quoi) {
    v <- function(mm, lx) if (quoi == "D/A") grandeur(mm, lx, sx, "D") / grandeur(mm, lx, sx, "A") else grandeur(mm, lx, sx, quoi)
    avec <- v(m, paste(sc, x, sep = "|")); sans <- v(m0, paste("T1", x, sep = "|"))
    list(avec = avec, sans = sans, effet = avec / sans - 1)
  }
  lg <- list()
  for (quoi in c("D/A", "D", "A", "E")) for (x in names(MODES)) for (sx in tous) {
    f <- effet(x, sx, quoi); e <- f$effet
    lg[[length(lg) + 1L]] <- data.frame(grandeur = quoi, lecture = x, sexe = sx, R = R, sans = sprintf("%.6g", mean(f$sans)),
      avec = sprintf("%.6g", mean(f$avec)), `avec/sans - 1` = pct(mean(e)), et_MC = pct_e(et_mc(e)),
      IC95_MC = intervalle(mean(e), et_mc(e)), ecart_type = pct_e(sd(e)), check.names = FALSE, stringsAsFactors = FALSE)
  }
  imprimer(do.call(rbind, lg))
  cat("\nÉcart apparié des effets sur D/A, M - T (constat de simulation, sans test) :\n")
  imprimer(do.call(rbind, lapply(tous, function(sx) {
    e <- effet("M", sx, "D/A")$effet - effet("T", sx, "D/A")$effet
    data.frame(sexe = sx, R = R, `M - T` = pct(mean(e)), et_MC = pct_e(et_mc(e)), IC95_MC = intervalle(mean(e), et_mc(e)),
               check.names = FALSE, stringsAsFactors = FALSE)
  })))
  cat("\nIdentités exactes :\n")
  imprimer_identites(m, sc)
}
rapport <- function(g) {
  rapport_commun(g$commun)
  if (!is.null(g$T3)) rapport_exclusion("T3", g$T3, g$commun[seq_len(nrow(g$T3)), , drop = FALSE])
  if (!is.null(g$T3b)) rapport_exclusion("T3b", g$T3b, g$commun)
}

# --- exécution -----------------------------------------------------------------------
proc <- if (file.exists("/proc/cpuinfo")) sub("^.*:\\s*", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]) else NA
cat(sprintf("Plateforme : %s ; %s ; processeur %s ; BLAS %s ; calcul séquentiel\n",
            R.version.string, R.version$platform, proc, extSoftVersion()[["BLAS"]]))
cat(sprintf("Passage : %s ; règle des tests : %s ; EMPREINTE_CODE du moteur installé : %s\n", PASSAGE, PSG$regle,
            tablexp:::EMPREINTE_CODE))
annoncer_essai()
cat(sprintf("Paramètres : R = %d jeux (r = %d à %d)%s ; lectures %s%s ; n = %.0f têtes, loi du nombre de contrats (%s) ; graines : jeu r sous %d + r%s%s\n",
            R_JEUX, min(JEUX), max(JEUX), if (R_JEUX_T3) sprintf(", dont %d pour T3", R_JEUX_T3) else "",
            paste(PSG$lectures, collapse = ", "), if (length(PSG$grilles)) paste(" ; grilles", paste(PSG$grilles, collapse = ", ")) else "",
            N_TETES, paste(PF$loi_contrats, collapse = " ; "), GRAINE_JEU,
            if (R_JEUX_T3) sprintf(", défauts de T3 sous %d + r", GRAINE_DEFAUTS) else "",
            if (PSG$t3b) sprintf(", lignes de T3b sous %d + r", GRAINE_DEFAUTS + DECALAGE_T3B) else ""))
if (!is.null(RELU)) {
  cat(sprintf("Réimpression depuis %s, sans simuler ; EMPREINTE_CODE du passage relu : %s\n", basename(FICHIER_RELU),
              if (is.null(RELU$empreinte_code)) "non consignée dans le fichier (voir l'en-tête du script)" else RELU$empreinte_code))
  rapport(RELU)
  annoncer_essai()
  bilan()
} else {
  t0 <- proc.time()[["elapsed"]]
  ecoule <- function() proc.time()[["elapsed"]] - t0
  jeux <- vector("list", R_JEUX); erreurs <- character(0)
  # Refus du moteur ou erreur R : aucun n'est attendu sur ces jeux, échec.
  for (i in seq_len(R_JEUX)) {
    o <- tryCatch(un_jeu(JEUX[i], i <= R_JEUX_T3), error = function(e) {
      erreurs <<- c(erreurs, sprintf("jeu %d : %s", JEUX[i], conditionMessage(e))); NULL })
    if (!is.null(o)) jeux[[i]] <- o
    if (i %in% c(1L, R_JEUX_T3) || i %% 50L == 0L) cat(sprintf("  %d jeu(x) : %.1f min écoulées\n", i, ecoule() / 60))
  }
  cat(sprintf("Durée : %.1f min (%.2f s par jeu)\n", ecoule() / 60, ecoule() / R_JEUX))
  if (length(erreurs)) cat(paste("  erreur :", utils::head(erreurs, 5L)), sep = "\n")
  verifier(sprintf("aucun jeu refusé ni en erreur (%d sur %d)", length(erreurs), R_JEUX), length(erreurs) == 0L)
  if (length(erreurs)) bilan()

  # Matrice des jeux, après contrôle que chaque jeu rend les mêmes grandeurs
  # dans le même ordre ; NULL si le passage ne les calcule pas.
  assembler <- function(nom) {
    v <- lapply(lapply(jeux, `[[`, nom), unlist); v <- v[lengths(v) > 0L]
    if (!length(v)) return(NULL)
    noms <- names(v[[1L]])
    verifier(sprintf("%s : mêmes grandeurs (noms, ordre) dans chaque jeu", nom),
             all(vapply(v, function(x) identical(names(x), noms), NA)))
    do.call(rbind, v)
  }
  g <- list(commun = assembler("commun"), T3 = assembler("T3"), T3b = assembler("T3b"), passage = PASSAGE, depart = DEPART,
            tetes = N_TETES, empreinte_code = tablexp:::EMPREINTE_CODE)
  if (nzchar(FICHIER_GRANDEURS)) saveRDS(g, FICHIER_GRANDEURS)
  rapport(g)
  cat("\nAvertissements du résultat (x$avertissements : lecture, code ; nombre de constructions qui l'émettent) :\n")
  for (nm in names(AVERTIS$codes)) cat(sprintf("  %6d  %s\n", AVERTIS$codes[[nm]], nm))
  cat(sprintf("\nDurée totale : %.1f min\n", ecoule() / 60))
  annoncer_essai()
  bilan()
}
