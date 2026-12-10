# -----------------------------------------------------------------------------
#  tests/mesures/regle_absolue_permutation.R : mesure hors CI de la règle de
#  comparaison absolue à une échelle déclarée et du régime de constat hors
#  plateforme de référence, sous permutation des lignes de l'entrée (issue
#  #243, étape (1) de B39 ; ADR 0009, annotation du 26/11/2026, (c) 2, (c) 4
#  et (g) 4 ; décision du mainteneur M606) ; étendue par #385 (étape (4c) de
#  B43 ; ADR 0009, annotation du 29/11/2026, (e) 3 et (f) 3)
#
#  Hors des batteries et hors CI (aucun seuil ; sortie citée au commit, puis
#  rejouée après la régénération (R), annotation du 26/11/2026, (h) 5).
#  Protocole de la remesure (0′) d'actuary-approfondi ((c) 2) : lignes de
#  l'entrée `reference` permutées, comparées à l'objet nominal ; plans R15
#  (Whittaker-Henderson (a), coherence_regularite, validation lissee) et R16
#  (Whittaker-Henderson (b), lambda par la LAML, validation lissee) de
#  plans_reference(). Constat de mesure : la permutation tient lieu de
#  changement de plateforme, elle n'en est pas un ; elle est sans effet sur
#  R17 (entrée d'agrégats), qui n'est pas permuté.
#
#  Graines de permutation (GRAINES_PERMUTATION) : 22028701 à 22028703
#  (remesure (0′), (c) 2) et 22028711 à 22028730 (vingt permutations de plus,
#  (c) 4), réserve k = 7 de la plage de la porteuse B19
#  (tests/controles/graines_admises.csv) ; tirage par sample.int() sous
#  set.seed(graine, "Mersenne-Twister", "Inversion", "Rejection"), comme
#  tests/mesures/tolerance_optimisation.R (même fonction permuter()). La
#  méthode de tirage du script hors dépôt de la remesure n'est pas connue :
#  les maxima coïncident à trois chiffres avec ceux de (c) 4 : indice fort,
#  non preuve, de l'identité des permutations.
#
#  Comparaison : objet nominal = fichier commité tests/reference/<plan>.tsv
#  (contrôlé identique à l'objet recalculé sur la même machine : premier
#  bloc de la sortie ; un contrôle d'entrée en échec arrête le script avec le
#  code 1 avant toute permutation, #444) ; objet permuté aplati par
#  aplatir_construction(). Les
#  empreintes qui dépendent de l'ordre des lignes (fiche/empreintes/donnees
#  et lignes @empreinte de etapes/donnees/resultat/) sont recopiées du
#  nominal dans l'objet permuté, et elles seules, pour que la comparaison
#  porte sur les valeurs (sinon : « entrée différente », point 3.2) ; les
#  chemins neutralisés sont imprimés. Deux comparaisons par permutation, par
#  comparer_references() de tests/reference/outils_reference.R (règle codée) :
#  régime strict (constats = character(0)) et régime de constat (chemins du
#  plan de CONSTATS_HORS_PLATEFORME). Imprimés : chemins en écart dans chaque
#  régime, verdicts et maxima de |a - b| / S des six chemins de la règle
#  absolue et écart relatif des trois clés reclassées à 1e-10, marges
#  tau x facteur / max(|a - b| / S) à confronter à celles de (c) 4 (64, 124,
#  132, 33, 598, 24 ; 104 pour les trois clés reclassées), et conformité aux
#  attendus de (g) 4.
#
#  Extension #385 (annotation du 29/11/2026) : les quatre clés des résidus de
#  la validation (residu_reponse, residu_pearson, residu_deviance,
#  fluctuation_inf_asymptotique) sont des chemins de la règle absolue comme
#  les six autres ; leur rapport |a - b| / (tau x facteur x S) est imprimé.
#  Attendus lus selon (e) 3 de cette annotation, dans les deux modes : R15
#  en écart, en régime strict, sur les quatre recopies de
#  CONSTATS_HORS_PLATEFORME et elles seules, sans écart en régime de
#  constat ; R16 en écart, en régime strict, sur ses onze chemins et eux
#  seuls, sans écart en régime de constat ; R8, R9 et R10 sans écart dans
#  les deux régimes. Les éléments couverts doivent rester sous leur borne,
#  sauf ceux d'un chemin entièrement couvert et attendu en écart (résidus de
#  R16 : bruit de lambda^ en amont, annotation du 29/11/2026, (e) 1).
#  Mode `385` (mesure (f) 3) : huit permutations, graines 22028701 à
#  22028708 (GRAINES_385 ; 22028704 à 22028708 : même réserve k = 7), plans
#  R8, R9, R10, R15 et R16 ; rapport maximal attendu des quatre clés sur R8,
#  R9, R10 et R15 de l'ordre de 0,0017 au plus (marge d'au moins 588).
#
#  Extension #430 (spécification d'actuary-approfondi, commentaire 7324853735
#  de l'issue #430, § 3 « Tolérances » ; préalable à l'étape (R1) de B46) :
#  mode `430`, plan R18 (plan de R15 plus la fermeture de Denuit-Goderniaux ;
#  coherence_regularite examine la table construite et la table finale,
#  colonne `nature`), mêmes vingt-trois graines que GRAINES_PERMUTATION
#  (même entrée `reference`, même fonction permuter()). Jusqu'à (R2), l'objet
#  nominal était l'objet recalculé et aplati (R18 sans fichier avant (R1),
#  puis sous transition #432) ; depuis (R2), c'est le fichier commité quand
#  il existe (voir le rejeu (h) 5 ci-dessous). Aucun
#  attendu n'est déclaré pour les plans à fermeture dans ATTENDUS : les
#  chemins en écart sont imprimés, sans verdict de conformité. Mesure propre au mode : lignes
#  `finale` (nature = "finale") de delta1, delta2 (ages) et ecart
#  (ordre_segments) : couverture par ECHELLES_ABSOLUES (echelle_de(), côté
#  nominal : déclaration valide et chaque élément `finale` couvert), max
#  |a - b| / S et marge tau x facteur / max(|a - b| / S), comparées aux
#  lignes `construite` ; marge sous 10 signalée (condition de réexamen,
#  annotation du 26/11/2026, (c) 5).
#
#  Extension #431 et #433 (préalable à la régénération (R2) de B46 ; Q6 de
#  #431 : R19 et R20 dans CONSTATS_HORS_PLATEFORME ?) : modes `431` (plan
#  R19, Kannisto K2) et `433` (plan R20, procédure de type Coale-Kisker),
#  même protocole que le mode `430` (mêmes vingt-trois graines, lignes
#  `finale` de coherence_regularite) ; le mode `430` le rejoue sur R18 depuis
#  #432 (sensibilité). Le régime de constat d'un plan sans ligne déclarée
#  dans CONSTATS_HORS_PLATEFORME est mesuré sous l'hypothèse des quatre
#  recopies de q de R15 (CHEMINS_RECOPIES_Q), imprimée comme telle ; aucune
#  ligne n'est écrite ici. Imprimé en plus : proposition de lignes de
#  CONSTATS_HORS_PLATEFORME (chemins en écart en régime strict sur au moins
#  une permutation, tous doubles, et condition de cause de (f) 4 vérifiée à
#  chaque permutation).
#
#  Rejeu (h) 5 après la régénération (R2) de B46 (R18 régénéré, R19 et R20
#  créés, exécutions 46939815716 et 46941375623 ; transition #432 close ;
#  lignes de R19 et R20 déclarées dans CONSTATS_HORS_PLATEFORME) : dans les
#  modes 430, 431 et 433, l'objet nominal est le fichier commité
#  tests/reference/<plan>.tsv quand il existe, contrôlé contre l'objet
#  recalculé sur la même machine (contrôle d'entrée, comme les plans R15 et
#  R16), sinon l'objet recalculé. Imprimé en plus : la ligne
#  fermeture/resultat/sensibilite/ecart d'ECHELLES_ABSOLUES (échelle
#  valeur_table_finale, facteur 2, abs_1e-12 ; avis d'actuary du 02/12/2026,
#  visa du mainteneur du 02/12/2026) : couverture côté nominal, max |a - b| /
#  S sur les permutations et marge tau x facteur / max.
#
#  Extension #497 (étape (3) de B55 ; forme F497, M817 ; ADR 0009, annotation
#  du 08/12/2026, (b) à (f) et (i)) : mode `497`, plans R21 et R22 (fichiers
#  commités tests/reference/R21.tsv et R22.tsv, contrôle d'entrée comme pour
#  R15 et R16), vingt-trois permutations des lignes de l'entrée de chaque plan
#  (R21 : reference ; R22 : reference_defauts), graines GRAINE_BASE_497 + r
#  (r de 1 à 23 : 22301201 à 22301223), plage [22301200 ; 22301299] réservée
#  dans tests/controles/graines_admises.csv (les graines 22028701 à 22028723
#  de l'avis du 08/12/2026 ont été tirées hors dépôt, par un script dont la
#  méthode de tirage n'est pas connue : aucune identité de permutations n'est
#  revendiquée). Mesure : pour chacune des 50 clés `table_unique/` de
#  TOLERANCES (annotation du 08/12/2026, (b)) et pour les dix clés de #496
#  (`exposition/resultat/exposition/exposition_centrale`, (i) ; neuf clés
#  ajoutées par décision du mainteneur du 09/12/2026, CLES_496_ETENDUES ; marge
#  affichée aussi à 1e-12, classe voisine), écart
#  relatif maximal |a - b| / max(|a|, |b|) de comparer_references() sur les
#  permutations et les deux plans, classe de la clé et marge = classe / écart
#  (règle des dix fois, ADR 0009, annotation du 11/11/2026, (b) ; marge
#  inférieure à 10 signalée) ; clés de classe exacte : verdict admis exigé (un
#  NA ou un non-fini y est un écart). Échec de la mesure : clé sans chemin,
#  chemin d'une clé mesurée en écart à sa classe, différence de structure ; une
#  marge < 10 reste un constat. Aucune
#  clé de TOLERANCES, aucune classe, aucune référence n'est modifiée ici (les
#  classes des dix clés de #496 l'ont été à l'étape (4), dans TOLERANCES). État
#  de l'arbre consigné par etat_arbre() (tests/mesures/outils_etat_arbre.R ;
#  T0, M760 et M770 : arbre non consigné = arrêt, code de sortie non nul) et
#  plateforme consignée (en tête de sortie) : la mesure hors plateforme de
#  référence est un constat, non une borne démontrée (annotation du
#  08/12/2026, (j)).
#
#  Restitution (#510, étape (2) de B57) : un verdict NA n'est pas admis, il
#  met la clé en écart (la mesure échoue) et se lit « verdict manquant » et
#  « NON ÉVALUÉ ! », plan et chemin nommés dans la liste des chemins en écart
#  ou sans verdict ; « non fini » reste réservé au verdict « écart » dont
#  l'écart fini est sous la classe. Une classe dont aucune clé n'a d'écart
#  défini affiche « sans objet », non « -Inf » ; une clé est « sans chemin » si
#  aucune ligne ne la porte (colonne `lignes`, nombre de lignes de tab497), non
#  si son écart est non défini. Extension décidée par le mainteneur : les
#  comptes de verdicts des autres modes (contrôle d'entrée, régime de constat)
#  lisent aussi un verdict NA sans valeur manquante (%in%, non ==). Fonctions
#  dans tests/mesures/outils_restitution_permutation.R, éprouvées par
#  tests/unitaires/test_regle_absolue_permutation.R. Aucun résultat mesuré
#  n'est changé : la sortie du mode 497 sur les vingt-trois permutations est
#  identique à celle d'avant, hors empreintes MD5, état de l'arbre et durées.
#
#  Extension #509 (étape (3a) de B57 ; corps de l'issue et complément
#  7547773378, M852 ; ADR 0009, annotation du 08/12/2026, (d) 5, « une copie
#  prend la classe de sa source ») : le mode `497` mesure aussi, sur les plans
#  R9, R10, R11, R18 et R19 (PLANS_497, en plus de R21 et R22 ; mêmes
#  vingt-trois graines, même fonction permuter(), même entrée par plan), les
#  clés de CLES_509 (positionnement, importance_exclusions, validation,
#  homogeneite, fermeture : sommes par cellule, recopies et dérivées dont
#  l'ordre des additions suit celui des lignes reçues ; les deux clés
#  `.../diagnostics/exposition_hors_plage` de positionnement et d'homogénéité
#  sont « à examiner », d'après le complément, nature présumée non mesurée
#  jusque-là). Marge de chacune affichée à 1e-14, 1e-12 et 1e-10 (classes
#  voisines). Les clés de #496 et table_unique/ sont mesurées sur les sept plans
#  (leur maximum peut donc dépasser celui des seuls R21 et R22 : à lire dans la
#  sortie). Onze clés s'y ajoutent sur décision du mainteneur du 09/12/2026
#  (avis d'actuary-approfondi) : exposition_centrale_retiree (retraits et deux
#  niveaux de cellules), rapport_variance, exposition_centrale_sans_exposition_
#  retenue, exposition_centrale_hors_plage, fermeture exposition_initiale,
#  p_monte_carlo, erreur_monte_carlo, validation statistiques/valeur et lissage
#  segments/fidelite (28 clés de #509 au total). Une clé dont aucune valeur
#  nominale comparée n'est non nulle s'affiche « non exercée » (aide
#  valeurs_non_exercees() : toutes les valeurs comparées valent 0 ou NA, éléments
#  couverts par la règle absolue exclus ; ce n'est pas un constat, ADR 0009,
#  seconde annotation du 09/12/2026, (b)). Balayage : toutes les clés de
#  TOLERANCES des plans mesurés de marge < 20 ou hors classe sont imprimées,
#  dans CLES_497 ou non, et le verdict « aucune clé hors périmètre déclaré à
#  marge < 10 » est un contrôle de la mesure (au vert depuis le changement de
#  classes de 43603ec ; il échoue sur toute clé hors CLES_497 de marge < 10 ou
#  hors classe). Aucune classe, aucune clé de TOLERANCES, aucune référence n'est
#  modifiée ici : le changement de classe vient après l'avis d'actuary et le
#  visa du mainteneur. Un chemin en écart à sa classe actuelle sur une
#  permutation est le constat attendu de la mesure, non un défaut du script
#  (bilan() sort alors avec un code non nul, comme pour toute clé en écart).
#
#  Usage (depuis la racine du dépôt, locale UTF-8 recommandée) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/regle_absolue_permutation.R [n | 385 | 430 | 431 | 433 | 497 [m]]
#  n (facultatif) : nombre de graines lues dans GRAINES_PERMUTATION, dans
#  l'ordre (défaut : les vingt-trois), plans R15 et R16 ; `385` : mode de la
#  mesure (f) 3 de l'annotation du 29/11/2026 ; `430`, `431`, `433` : plan
#  R18, R19 ou R20, vingt-trois graines (extensions #430, #431, #433) ; `497` :
#  plans R21, R22, R9, R10, R11, R18 et R19, clés `table_unique/`, dix clés de #496
#  et clés de #509, vingt-trois graines (extensions #497 et #509) ; m (facultatif, mode `497` seulement) : nombre de
#  graines lues dans l'ordre, de 1 à 23 (essai ; la mesure citée est celle des
#  vingt-trois).
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
installer_tablexp(RACINE)
local(for (e in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8",
                      keep.source = FALSE)) eval(e, globalenv()))

GRAINES_PERMUTATION <- c(22028701L, 22028702L, 22028703L,
                         22028711L, 22028712L, 22028713L, 22028714L, 22028715L, 22028716L, 22028717L,
                         22028718L, 22028719L, 22028720L, 22028721L, 22028722L, 22028723L, 22028724L,
                         22028725L, 22028726L, 22028727L, 22028728L, 22028729L, 22028730L)
GRAINES_385 <- 22028701L:22028708L
# Mode 497 (#497) : graine(r) = GRAINE_BASE_497 + r, r de 1 à 23 ; plage [22301200 ; 22301299]
# de tests/controles/graines_admises.csv.
GRAINE_BASE_497 <- 22301200L
N_PERMUTATIONS_497 <- 23L
GRAINES_497 <- GRAINE_BASE_497 + seq_len(N_PERMUTATIONS_497)
PLANS_497 <- c("R21", "R22", "R9", "R10", "R11", "R18", "R19")  # R21, R22 : #497 ; R9, R10, R11, R18, R19 : #509
CLE_EXPOSITION_496 <- "exposition/resultat/exposition/exposition_centrale"
# Clés ajoutées à #496 par la décision du mainteneur du 09/12/2026 (dix clés au total, avec CLE_EXPOSITION_496).
CLES_496_ETENDUES <- c("brut/resultat/poisson/taux", "brut/resultat/poisson/exposition_centrale",
                       "brut/resultat/binomial/exposition_initiale", "brut/resultat/binomial/taux",
                       "lissage/resultat/table_lissee/poids", "validation/resultat/cellules/exposition_centrale",
                       "validation/resultat/cellules/taux_brut",
                       "exposition/resultat/exposition/complement_initial_cellule",
                       "exposition/resultat/exposition/complement_initial_fenetre")
CLES_496 <- c(CLE_EXPOSITION_496, CLES_496_ETENDUES)
# Clés de #509 : corps de l'issue puis complément 7547773378 (dont les deux clés « à examiner », exposition_hors_plage de
# positionnement et d'homogénéité), de classe 1e-14 (13 clés), 1e-12 (10) ou 1e-10 (5) depuis le reclassement de 43603ec.
CLES_509 <- c("positionnement/resultat/cellules/exposition_centrale",
              paste0("importance_exclusions/resultat/", rep(c("cellules_niveau_a", "cellules_niveau_b"), each = 3L), "/",
                     rep(c("exposition_centrale_conservee", "taux_conserves", "attendus_comparateur_1"), 2L)),
              "validation/resultat/cellules/attendus", "validation/resultat/cellules/taux_table",
              "homogeneite/resultat/tests/p_exacte",
              "validation/diagnostics/exposition_hors_plage",
              paste0("homogeneite/resultat/segments/", c("exposition_centrale", "attendus", "rapport_observes_attendus")),
              "fermeture/resultat/observations_ages/exposition_centrale",
              "positionnement/diagnostics/exposition_hors_plage", "homogeneite/diagnostics/exposition_hors_plage",
              # Ajoutées sur décision du mainteneur du 09/12/2026 (avis d'actuary-approfondi) : sommes et dérivées de même nature
              # (importance_exclusions, fermeture, homogénéité) et deux clés de 1e-12 (statistiques/valeur : lignes hors
              # ECHELLES_ABSOLUES, comme la comparaison les traite ; lissage/segments/fidelite).
              "importance_exclusions/resultat/retraits/exposition_centrale_retiree",
              "importance_exclusions/resultat/cellules_niveau_a/exposition_centrale_retiree",
              "importance_exclusions/resultat/cellules_niveau_b/exposition_centrale_retiree",
              "importance_exclusions/resultat/smr_comparateur_1/rapport_variance",
              "importance_exclusions/resultat/smr_comparateur_1/exposition_centrale_sans_exposition_retenue",
              "importance_exclusions/resultat/smr_comparateur_2/exposition_centrale_hors_plage",
              "fermeture/resultat/observations_ages/exposition_initiale",
              "homogeneite/resultat/tests/p_monte_carlo", "homogeneite/resultat/tests/erreur_monte_carlo",
              "validation/resultat/statistiques/valeur", "lissage/resultat/segments/fidelite")
args <- commandArgs(trailingOnly = TRUE)
MODE_385 <- length(args) && identical(args[1L], "385")
MODE_497 <- length(args) && identical(args[1L], "497")
# Modes des plans à fermeture : issue -> plan.
MODES_FERMETURE <- c("430" = "R18", "431" = "R19", "433" = "R20")
MODE_430 <- length(args) && args[1L] %in% names(MODES_FERMETURE)
PLAN_F <- if (MODE_430) MODES_FERMETURE[[args[1L]]] else NA_character_
if (MODE_385) {
  graines <- GRAINES_385
} else if (MODE_497) {
  # Argument m : entier décimal seul (as.integer("2.5") rendrait 2), de 1 à 23.
  stopifnot(length(args) <= 2L, length(args) < 2L || grepl("^[0-9]+$", args[2L]))
  m_graines <- if (length(args) >= 2L) as.integer(args[2L]) else N_PERMUTATIONS_497
  stopifnot(!is.na(m_graines), m_graines >= 1L, m_graines <= N_PERMUTATIONS_497)
  graines <- GRAINES_497[seq_len(m_graines)]
} else if (MODE_430) {
  graines <- GRAINES_PERMUTATION
} else {
  n_graines <- if (length(args)) as.integer(args[1L]) else length(GRAINES_PERMUTATION)
  stopifnot(!is.na(n_graines), n_graines >= 1L, n_graines <= length(GRAINES_PERMUTATION))
  graines <- GRAINES_PERMUTATION[seq_len(n_graines)]
}

# --- plateforme et graines consignées ----------------------------------------------

plateforme <- identifiant_plateforme(RACINE)
cat(R.version.string, "\n")
cat("La_version() :", La_version(), "\n")
cat("La_library() :", La_library(), "\n")
cat("extSoftVersion()[\"BLAS\"] :", unname(extSoftVersion()["BLAS"]), "\n")
cat("Plateforme (lignes contrôlées) :\n"); cat(paste0("  ", plateforme$controle), sep = "\n")
cat("Écarts à la plateforme de référence :", if (length(plateforme$defauts)) paste(plateforme$defauts, collapse = " ; ") else "aucun", "\n")
cat("Mode :", if (MODE_385) "385 (annotation du 29/11/2026, (f) 3)"
    else if (MODE_497) sprintf("497 (plans %s, clés table_unique/, dix clés de #496 et clés de #509 ; annotation du 08/12/2026, (b) à (f) et (i) ; #509)", paste(PLANS_497, collapse = ", "))
    else if (MODE_430) sprintf("%s (plan %s, lignes finale de coherence_regularite)", args[1L], PLAN_F)
    else "(g) 4 de l'annotation du 26/11/2026", "\n")
cat("Graines de permutation :", paste(graines, collapse = ", "), "\n")
cat("Générateur des permutations : set.seed(graine, \"Mersenne-Twister\", \"Inversion\", \"Rejection\"), sample.int()\n")
if (MODE_497) {
  # T0 (M760, M770) : état de l'arbre par etat_arbre() (tests/mesures/outils_etat_arbre.R, #481) ;
  # arbre non consigné : arrêt avant tout calcul (bilan(), code de sortie non nul).
  sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = globalenv())
  etat <- etat_arbre(RACINE)
  cat(sprintf("RNGkind() de la session : %s\n", paste(RNGkind(), collapse = ", ")))
  if (etat$consigne) {
    cat(sprintf("Arbre : %s ; fichiers modifiés ou non suivis (git status --porcelain) : %d\n", etat$tete, length(etat$modifies)))
    if (length(etat$modifies)) cat(paste0("  ", etat$modifies, collapse = "\n"), "\n")
  } else {
    cat(sprintf("Arbre : %s ; état de l'arbre non consigné\n", etat$motif))
  }
  cat(sprintf("Empreintes MD5 : script %s ; aide outils_etat_arbre.R %s ; aide outils_restitution_permutation.R %s ; outils_reference.R %s ; version de tablexp : %s\n",
              unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "regle_absolue_permutation.R"))),
              unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"))),
              unname(tools::md5sum(file.path(RACINE, "tests", "mesures", "outils_restitution_permutation.R"))),
              unname(tools::md5sum(file.path(RACINE, "tests", "reference", "outils_reference.R"))),
              as.character(utils::packageVersion("tablexp"))))
  verifier("T0 état de l'arbre consigné (racine du dépôt, git rev-parse HEAD et git status --porcelain réussis ; M760, M770)",
           etat$consigne)
  if (!etat$consigne) bilan()
}
cat("\n")

# --- entrée, plans et objets nominaux ----------------------------------------------

PLANS <- plans_reference()[if (MODE_385) c("R8", "R9", "R10", "R15", "R16") else if (MODE_497) PLANS_497
                           else if (MODE_430) PLAN_F else c("R15", "R16")]
# Entrée de chaque plan (R9 : reference_defauts, jeu_reference() altéré ; les
# autres : reference, jeu_reference()), comme la batterie.
ENTREES <- entrees_des_plans(PLANS)
permuter <- function(entree, graine) {
  set.seed(graine, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  entree$donnees <- entree$donnees[sample.int(nrow(entree$donnees)), , drop = FALSE]
  rownames(entree$donnees) <- NULL
  entree
}
aplatir_plan <- function(entree, p)
  aplatir_construction(construire_table(entree$donnees, entree$roles, p$plan, tables_reference = tables_du_plan(p)))
if (MODE_430 && !file.exists(file.path(RACINE, "tests", "reference", paste0(PLAN_F, ".tsv")))) {
  # Plan à fermeture sans fichier commité : objet nominal recalculé (voir
  # l'en-tête).
  NOMINAUX <- lapply(PLANS, function(p) aplatir_plan(ENTREES[[p$entree]], p))
  cat(sprintf("Objet nominal de %s : objet recalculé et aplati (fichier tests/reference/%s.tsv absent)\n", PLAN_F, PLAN_F))
} else {
if (MODE_430) cat(sprintf("Objet nominal de %s : fichier commité tests/reference/%s.tsv (rejeu (h) 5)\n", PLAN_F, PLAN_F))
NOMINAUX <- lapply(PLANS, function(p) lire_reference(file.path(RACINE, "tests", "reference", paste0(p$identifiant, ".tsv"))))
ECHECS_ENTREE <- character(0)
for (id in names(PLANS)) {
  t0 <- proc.time()[["elapsed"]]
  r <- comparer_references(NOMINAUX[[id]], aplatir_plan(ENTREES[[PLANS[[id]]$entree]], PLANS[[id]]))
  cat(sprintf("Contrôle d'entrée, %s : objet recalculé contre le fichier commité : %s (%d grandeurs, %d identiques ; %.1f s)\n", id,
              if (r$ok) "OK" else "ECHEC", nrow(r$grandeurs), sum(r$grandeurs$verdict %in% "identique"),
              proc.time()[["elapsed"]] - t0))
  if (!r$ok) ECHECS_ENTREE <- c(ECHECS_ENTREE, id)
}
if (length(ECHECS_ENTREE)) {
  # Un nominal en écart au fichier commité fausserait toutes les comparaisons : arrêt avant toute permutation.
  cat(sprintf("\nECHEC : contrôle d'entrée en écart pour %s ; arrêt avant toute permutation (le nominal n'est pas le fichier commité : comparaisons sans objet)\n",
              paste(ECHECS_ENTREE, collapse = ", ")))
  quit(save = "no", status = 1L, runLast = FALSE)  # sortie délibérée : sans la garde .Last (voir tests/harnais.R)
}
}
cat("\n")

# Empreintes qui dépendent de l'ordre des lignes : recopiées du nominal.
neutraliser <- function(g, nominal) {
  ch <- c(CHEMIN_EMPREINTE_DONNEES,
          grep("^etapes/donnees/resultat/.*/@empreinte$", names(nominal$types), value = TRUE))
  ch <- intersect(ch, names(g$types))
  change <- ch[!vapply(ch, function(c_) identical(g$valeurs[[c_]], nominal$valeurs[[c_]]), NA)]
  for (c_ in change) g$valeurs[[c_]] <- nominal$valeurs[[c_]]
  attr(g, "neutralises") <- change
  g
}

# Verdicts comparés sur leur motif ASCII ou aux constantes de l'outillage (un
# littéral non ASCII de ce fichier n'est pas marqué en locale C) : admis(), et
# la restitution du mode 497 (#510), sont dans tests/mesures/outils_restitution_permutation.R
# (un verdict NA n'est pas admis : écart nommé).
sys.source(file.path(RACINE, "tests", "mesures", "outils_restitution_permutation.R"), envir = globalenv())
CLES_RESIDUS <- paste0("etapes/validation/resultat/cellules/",
                       c("residu_reponse", "residu_pearson", "residu_deviance", "fluctuation_inf_asymptotique"))
# Attendus (annotation du 26/11/2026, (g) 4, lus selon l'annotation du
# 29/11/2026, (e) 3) : chemins en écart en régime strict (S) et de constat (C).
recopies_r15 <- CONSTATS_HORS_PLATEFORME$chemin[CONSTATS_HORS_PLATEFORME$plan == "R15"]
ATTENDUS <- list(
  R8 = list(S = character(0), C = character(0)), R9 = list(S = character(0), C = character(0)),
  R10 = list(S = character(0), C = character(0)),
  R15 = list(S = recopies_r15, C = character(0)),
  R16 = list(S = CONSTATS_HORS_PLATEFORME$chemin[CONSTATS_HORS_PLATEFORME$plan == "R16"], C = character(0)))[names(PLANS)]
CLES_RECLASSEES <- paste0("etapes/coherence_regularite/resultat/regularite/", c("regularite", "r_estime", "regularite_r"))
chemins_absolus <- function(nominal) {
  d <- names(nominal$types)[nominal$types == "double"]
  d[vapply(d, function(c_) any(cle_couvre(ECHELLES_ABSOLUES$cle, c_)), NA)]
}

# --- mode 497 : clés table_unique/ et exposition_centrale (#497, #496) ----------------

if (MODE_497) {
  stopifnot(all(CLES_496 %in% names(TOLERANCES)), all(CLES_509 %in% names(TOLERANCES)), !anyDuplicated(CLES_509),
            !anyDuplicated(c(CLES_496, CLES_509)))
  CLES_497 <- c(grep("^table_unique/", names(TOLERANCES), value = TRUE), CLES_496, CLES_509)
  cat(sprintf("Clés mesurées : %d (dont %d sous table_unique/, les %d clés de #496 et les %d clés de #509) ; classes en vigueur de TOLERANCES : %s\n",
              length(CLES_497), sum(startsWith(CLES_497, "table_unique/")), length(CLES_496), length(CLES_509),
              paste(names(table(nom_classe(TOLERANCES[CLES_497]))), table(nom_classe(TOLERANCES[CLES_497])), sep = " ", collapse = ", ")))
  rangs <- list()
  n_structure <- 0L
  for (id in names(PLANS)) {
    for (graine in graines) {
      t0 <- proc.time()[["elapsed"]]
      g <- neutraliser(aplatir_plan(permuter(ENTREES[[PLANS[[id]]$entree]], graine), PLANS[[id]]), NOMINAUX[[id]])
      r <- comparer_references(NOMINAUX[[id]], g)
      n_structure <- n_structure + length(r$structure)
      gr <- r$grandeurs
      xt <- gr[!is.na(gr$cle), , drop = FALSE]  # toutes les clés de TOLERANCES des plans mesurés (balayage)
      x <- xt[xt$cle %in% CLES_497, , drop = FALSE]
      # Un écart non fini ou structurel ne passe pas par ecart_relatif_max : il est compté à part.
      cat(sprintf("%s, graine %d (%.1f s) : neutralisés : %s ; structure : %d ; entrée différente : %s ; %d chemin(s) des clés mesurées, %d en écart\n",
                  id, graine, proc.time()[["elapsed"]] - t0, paste(attr(g, "neutralises"), collapse = ", "), length(r$structure),
                  r$entree$differente, nrow(x), sum(!admis(x$verdict))))
      if (length(r$structure)) cat(paste0("  structure : ", r$structure, collapse = "\n"), "\n")
      rangs[[length(rangs) + 1L]] <- data.frame(plan = id, graine = graine, chemin = xt$chemin, cle = xt$cle, tolerance = xt$tolerance,
                                                ecart = xt$ecart_relatif_max, verdict = xt$verdict, stringsAsFactors = FALSE)
    }
  }
  tab_tous <- do.call(rbind, rangs)
  tab497 <- tab_tous[tab_tous$cle %in% CLES_497, , drop = FALSE]
  # Clé non exercée (ADR 0009, seconde annotation du 09/12/2026, (b) ; valeurs_non_exercees()) : aucune valeur nominale comparée
  # n'est non nulle (0 ou NA seulement), éléments couverts par la règle absolue exclus comme comparer_references() les exclut.
  valeurs_comparees <- function(id, chemin) {
    v <- NOMINAUX[[id]]$valeurs[[chemin]]
    ech <- echelle_de(chemin, NOMINAUX[[id]])
    if (!is.null(ech) && !length(ech$invalide)) v <- v[!ech$couvert]
    v
  }
  non_exercee_cle <- vapply(CLES_497, function(cle) {
    x <- unique(tab497[tab497$cle == cle, c("plan", "chemin"), drop = FALSE])
    nrow(x) > 0L && valeurs_non_exercees(Map(valeurs_comparees, x$plan, x$chemin))
  }, NA)
  cat(sprintf("\nÉcart relatif maximal par clé, sur %d permutation(s) par plan (plans %s) ; marge = classe / écart ; marge < 10 signalée (règle des dix fois, ADR 0009)\n",
              length(graines), paste(names(PLANS), collapse = ", ")))
  cat("Écart relatif : max |a - b| / max(|a|, |b|) des éléments qui diffèrent (comparer_references()) ; classe exacte : écart nul exigé\n")
  cat(sprintf("%-3s %-12s %-10s %-14s %s\n", "n", "classe", "écart max", "marge", "clé (plans et nombre de chemins ; plan et graine du maximum)"))
  res497 <- data.frame(cle = CLES_497, classe = nom_classe(TOLERANCES[CLES_497]), tol = unname(TOLERANCES[CLES_497]),
                       lignes = 0L, ecart = NA_real_, marge = NA_real_, hors = NA, non_exercee = FALSE, sans_verdict = FALSE,
                       non_fini = FALSE, j = NA_integer_, stringsAsFactors = FALSE)
  for (k in seq_along(CLES_497)) {
    x <- tab497[tab497$cle == CLES_497[k], , drop = FALSE]
    pl <- vapply(names(PLANS), function(id) length(unique(x$chemin[x$plan == id])), 1L)
    if (!nrow(x)) {
      cat(sprintf("%-3d %-12s %-10s %-14s %s : AUCUN CHEMIN dans les plans mesurés\n", k, res497$classe[k], "-", "-", CLES_497[k]))
      next
    }
    # Restitution (outils_restitution_permutation.R, #510) : un verdict NA est un écart nommé, un écart non défini se lit « sans objet ».
    # Verdict, non écart : ecart_relatif_max ne compte que les éléments finis (un NA injecté n'y figure pas). Chemin en écart : la
    # marge n'a pas de sens (NA, jamais comptée < 10) ; si l'écart fini est sous la classe, c'est un élément non fini (ou un verdict
    # NA) qui met le chemin en écart, et l'écart affiché est « non fini ».
    rs <- resumer_cle(x, res497$tol[k], exercee = !non_exercee_cle[[k]])
    j <- rs$j
    res497$lignes[k] <- nrow(x)
    res497$ecart[k] <- rs$ecart
    res497$hors[k] <- rs$hors
    res497$non_exercee[k] <- rs$non_exercee
    res497$sans_verdict[k] <- rs$sans_verdict
    res497$non_fini[k] <- rs$non_fini
    res497$j[k] <- j  # ligne du maximum de la table principale, reprise par les tables de marges ci-dessous (plan et graine cohérents)
    res497$marge[k] <- rs$marge
    cat(sprintf("%-3d %-12s %-10s %-14s %s (%s ; %s, graine %d)\n", k, res497$classe[k], rs$ecart_texte, rs$marge_texte, CLES_497[k],
                paste(sprintf("%s : %d", names(pl), pl), collapse = ", "), x$plan[j], x$graine[j]))
  }
  # Marge à la classe voisine (1e-12) des dix clés de #496 (décision du mainteneur du 09/12/2026) ; aucune classe n'est changée ici.
  cat(sprintf("\nClés de #496 : classe en vigueur, écart max, plan et graine du maximum, marge à 1e-14, marge à 1e-12 (classe voisine ; règle des dix fois : >= 10)\n"))
  for (cle in CLES_496) {
    k <- match(cle, CLES_497)
    x <- tab497[tab497$cle == cle, , drop = FALSE]
    j <- res497$j[k]  # la ligne de resumer_cle() (la première si aucun écart n'est défini), non which.max(x$ecart)
    e <- res497$ecart[k]
    # Verdict manquant ou élément non fini : « NON ÉVALUÉ ! » / « HORS CLASSE ! » comme la table principale (texte_marge_classe()).
    mg <- function(t) texte_marge_classe(e, t, FALSE, res497$sans_verdict[k], res497$non_fini[k])
    cat(sprintf("  %-9s écart max %-10.3g marge à 1e-14 : %-13s marge à 1e-12 : %-13s %s (plan %s, graine %s)\n", res497$classe[k], e,
                mg(1e-14), mg(1e-12), cle, if (!is.na(j)) x$plan[j] else "-", if (!is.na(j)) x$graine[j] else "-"))
  }
  # Clés de #509 : marge aux trois classes voisines (1e-14, 1e-12, 1e-10) ; aucune classe n'est changée ici.
  cat("\nClés de #509 : classe en vigueur, écart max, plan et graine du maximum, marges à 1e-14, 1e-12 et 1e-10 (règle des dix fois : >= 10)\n")
  for (cle in CLES_509) {
    k <- match(cle, CLES_497)
    x <- tab497[tab497$cle == cle, , drop = FALSE]
    j <- res497$j[k]
    e <- res497$ecart[k]
    mg <- function(t) texte_marge_classe(e, t, res497$non_exercee[k], res497$sans_verdict[k], res497$non_fini[k])
    cat(sprintf("  %-9s écart max %-10.3g marges : 1e-14 %-13s 1e-12 %-13s 1e-10 %-13s %s (plan %s, graine %s)\n", res497$classe[k], e,
                mg(1e-14), mg(1e-12), mg(1e-10), cle, if (!is.na(j)) x$plan[j] else "-", if (!is.na(j)) x$graine[j] else "-"))
  }
  cat(sprintf("Clés non exercées (aucune valeur nominale comparée non nulle ; pas un constat, ADR 0009, seconde annotation du 09/12/2026, (b)) : %d (%s)\n",
              sum(res497$non_exercee), if (any(res497$non_exercee)) paste(CLES_497[res497$non_exercee], collapse = ", ") else "aucune"))
  cat("Annotation du 08/12/2026, (i), rapportée : marge de 1,6 à 1,9 (classe 1e-14), avis d'actuary, hors plateforme de référence\n")
  cat("\nSynthèse par classe en vigueur (écart max sur les clés de la classe ; marge minimale ; clés de marge < 10) :\n")
  for (cl in unique(res497$classe)) {
    z <- res497[res497$classe == cl, , drop = FALSE]
    cat(sprintf("  %-12s %2d clé(s) ; écart max %s ; marge minimale %s ; marge < 10 : %s\n", cl, nrow(z), texte_ecart_max(z$ecart),
                if (any(!is.na(z$marge))) sprintf("%.3g", min(z$marge, na.rm = TRUE)) else "sans objet",
                if (any(!is.na(z$marge) & z$marge < 10)) paste(sub("^table_unique/resultat/", "", z$cle[!is.na(z$marge) & z$marge < 10]), collapse = ", ") else "aucune"))
  }
  nv <- lignes_en_ecart(tab497)
  cat(sprintf("\nChemins des clés mesurées en écart à leur classe ou sans verdict sur au moins une permutation : %d (%s)\n", length(unique(nv$chemin)),
              if (nrow(nv)) paste(unique(paste(nv$plan, nv$chemin)), collapse = " ; ") else "aucun"))
  cat(sprintf("Clés sans chemin dans les plans mesurés : %d ; clés de marge inférieure à 10 : %d ; clés de classe exacte en écart (verdict) : %d ; différences de structure : %d\n",
              sum(res497$lignes == 0L), sum(!is.na(res497$marge) & res497$marge < 10),
              sum(res497$tol == 0 & res497$hors %in% TRUE), n_structure))
  # Balayage mécanique (#509) : toutes les clés de TOLERANCES des plans mesurés (classe non exacte), dans CLES_497 ou non, dont la
  # marge est inférieure à 20 ou qui sont hors classe ; tri par marge croissante. Verdict : aucune clé hors périmètre déclaré
  # (hors CLES_497) à marge < 10 ou hors classe ; au vert depuis le changement de classes de 43603ec ;
  # il échoue sur toute clé hors CLES_497 de marge < 10 ou hors classe.
  bal <- balayage_marges(tab_tous, 20)
  cat(sprintf("\nBalayage : clés de TOLERANCES (classe non exacte) des plans mesurés, %d clé(s) distinctes mesurées, de marge < 20 ou hors classe : %d\n",
              length(unique(tab_tous$cle[!is.na(tab_tous$tolerance) & tab_tous$tolerance > 0])), nrow(bal)))
  if (nrow(bal)) {
    cat(sprintf("  %-9s %-10s %-14s %-9s %-10s %s\n", "classe", "écart max", "marge", "périmètre", "plan, graine", "clé"))
    for (i in seq_len(nrow(bal)))
      cat(sprintf("  %-9s %-10.3g %-14s %-9s %-10s %s\n", nom_classe(bal$tol[i]), bal$ecart[i],
                  if (bal$hors[i]) "HORS CLASSE !" else sprintf("%.3g%s", bal$marge[i], if (bal$marge[i] < 10) " <10 !" else ""),
                  if (bal$cle[i] %in% CLES_497) "déclaré" else "HORS",
                  sprintf("%s, %d", bal$plan[i], bal$graine[i]), bal$cle[i]))
  }
  hors_perimetre <- bal[!(bal$cle %in% CLES_497) & (bal$hors | bal$marge < 10), , drop = FALSE]
  cat(sprintf("Verdict du balayage : %s\n", if (!nrow(hors_perimetre)) "aucune clé hors périmètre déclaré à marge < 10 (VERT)"
              else sprintf("%d clé(s) hors périmètre déclaré à marge < 10 ou hors classe (ROUGE) : %s", nrow(hors_perimetre),
                           paste(hors_perimetre$cle, collapse = ", "))))
  # Contrôles de la mesure (marge < 10 : constat imprimé, jamais un échec) : toute clé mesurée a un chemin, toute clé
  # de classe exacte a un verdict admis (un NA ou un écart non fini y est un écart), aucun chemin n'est en écart à sa
  # classe, aucune différence de structure ; sinon bilan() sort avec un code non nul.
  verifier("mode 497 : clés sans chemin dans les plans mesurés = 0", sum(res497$lignes == 0L) == 0L)
  verifier("mode 497 : clés de classe exacte en écart (verdict) = 0", sum(res497$tol == 0 & res497$hors %in% TRUE) == 0L)
  verifier("mode 497 : différences de structure = 0", n_structure == 0L)
  # Clés de classe exacte hors périmètre déclaré (CLES_497) : aucun verdict non admis (le balayage ne retient que les classes non exactes),
  # hors les couples (plan, chemin) de CONSTATS_HORS_PLATEFORME (recopies de q des plans à table construite : régime de constat déclaré).
  exactes_en_ecart <- cles_exactes_en_ecart(tab_tous, CLES_497, CONSTATS_HORS_PLATEFORME)
  cat(sprintf("Clés de classe exacte hors périmètre déclaré en écart (verdict non admis) : %d%s\n", length(exactes_en_ecart),
              if (length(exactes_en_ecart)) paste0(" (", paste(exactes_en_ecart, collapse = ", "), ")") else ""))
  verifier("mode 497 : aucune clé de classe exacte hors périmètre déclaré en écart (verdict non admis ; #509)", !length(exactes_en_ecart))
  verifier("mode 497 : balayage, aucune clé hors périmètre déclaré à marge < 10 ou hors classe (#509)",
           !nrow(hors_perimetre))
  verifier("mode 497 : chemins des clés mesurées en écart ou sans verdict = 0", length(unique(nv$chemin)) == 0L)
  bilan()
  quit(save = "no", status = 0L)
}

# --- permutations -------------------------------------------------------------------

lignes <- list()
finale <- list()
# Ligne fermeture/resultat/sensibilite/ecart d'ECHELLES_ABSOLUES ((R2) de
# B46) : max |a - b| / S par permutation, sur les éléments couverts finis.
CHEMIN_SENSIBILITE_ECART <- "etapes/fermeture/resultat/sensibilite/ecart"
sensibilite <- numeric(0)
CHEMINS_FINALE <- paste0("etapes/coherence_regularite/resultat/", c("ages/delta1", "ages/delta2", "ordre_segments/ecart"))
# Nature de chaque élément (colonne soeur `nature`) et zone fermée de la table
# finale : ligne `finale` dont un état (colonnes soeurs etat*, non NA) n'est
# pas `estimee` (âges remplacés, extrapolés ou de fin de table).
NATURES_FINALE <- c("finale", "finale, zone fermée", "construite")
natures_finale <- function(c_, nominal) {
  d <- dirname_chemin(c_)
  nature <- nominal$valeurs[[joindre(d, "nature")]]
  etats <- grep(paste0("^", d, "/etat[^/]*$"), names(nominal$types), value = TRUE)
  autre <- Reduce(`|`, lapply(etats, function(e) { v <- nominal$valeurs[[e]]; !is.na(v) & v != "estimee" }), rep(FALSE, length(nature)))
  list(nature = nature, fermee = nature == "finale" & autre)
}
constats_hypothese <- FALSE
causes <- integer(0)
for (id in names(PLANS)) {
  constats <- CONSTATS_HORS_PLATEFORME$chemin[CONSTATS_HORS_PLATEFORME$plan == id]
  if (MODE_430 && !length(constats)) {
    # Aucune ligne déclarée (R19, R20) : hypothèse des recopies de q de R15.
    constats <- CHEMINS_RECOPIES_Q
    constats_hypothese <- TRUE
    cat(sprintf("Régime de constat de %s : aucune ligne déclarée ; hypothèse des quatre recopies de q de R15 (CHEMINS_RECOPIES_Q)\n\n", id))
  }
  abs_ch <- chemins_absolus(NOMINAUX[[id]])
  for (graine in graines) {
    t0 <- proc.time()[["elapsed"]]
    g <- neutraliser(aplatir_plan(permuter(ENTREES[[PLANS[[id]]$entree]], graine), PLANS[[id]]), NOMINAUX[[id]])
    rs <- comparer_references(NOMINAUX[[id]], g)
    rc <- comparer_references(NOMINAUX[[id]], g, constats = constats)
    gs <- rs$grandeurs; gc <- rc$grandeurs
    ecart_s <- gs$chemin[!admis(gs$verdict)]
    ecart_c <- chemins_en_ecart_constat(gc, VERDICT_CONSTAT)
    cause <- sum(gs$type == "double" & startsWith(gs$chemin, PREFIXE_CAUSE_CONSTAT) & gs$n_differents > 0L)
    causes <- c(causes, cause)
    cat(sprintf("%s, graine %d (%.1f s) : neutralisés : %s ; structure : %d ; entrée différente : %s\n", id, graine,
                proc.time()[["elapsed"]] - t0, paste(attr(g, "neutralises"), collapse = ", "), length(rs$structure),
                rs$entree$differente))
    cat(sprintf("  condition de cause : %d double(s) de %s non identique(s)\n", cause, PREFIXE_CAUSE_CONSTAT))
    cat(sprintf("  strict : %s ; %d chemin(s) en écart : %s\n", if (rs$ok) "OK" else "ECHEC", length(ecart_s), paste(ecart_s, collapse = ", ")))
    cat(sprintf("  constat : %s ; %d constat(s) ; %d chemin(s) en écart : %s\n", if (rc$ok) "OK" else "ECHEC",
                sum(gc$verdict %in% VERDICT_CONSTAT), length(ecart_c), paste(ecart_c, collapse = ", ")))
    for (c_ in c(abs_ch, intersect(CLES_RECLASSEES, gs$chemin))) {
      k <- match(c_, gs$chemin)
      absolu <- !is.na(gs$classe_absolue[k])
      # Éléments jugés : pour un chemin de la règle absolue, ses éléments
      # couverts (|a - b| <= tau x facteur x S ; le verdict du vecteur porte
      # aussi ses éléments non couverts, ainsi des 61 autres lignes de
      # statistiques/valeur de R16, chemin déclaré de (f) 2) ; pour une clé
      # reclassée, le vecteur.
      elements_ok <- if (absolu) gs$ecart_absolu_max[k] <= CLASSES_ABSOLUES[[gs$classe_absolue[k]]] else admis(gs$verdict[k])
      # Exigé, sauf pour un chemin entièrement couvert et attendu en écart
      # (résidus de R16, annotation du 29/11/2026, (e) 1).
      exige <- !absolu || !(c_ %in% ATTENDUS[[id]]$S) || !all(echelle_de(c_, NOMINAUX[[id]])$couvert)
      lignes[[length(lignes) + 1L]] <- data.frame(plan = id, graine = graine, chemin = c_, verdict = gs$verdict[k],
                                                  elements_ok = elements_ok, exige = exige,
                                                  rapport = if (absolu) gs$ecart_absolu_max[k] / CLASSES_ABSOLUES[[gs$classe_absolue[k]]] else NA_real_,
                                                  regle = if (absolu) gs$classe_absolue[k] else "1e-10 (relative)",
                                                  mesure = if (absolu) gs$ecart_absolu_max[k] * ECHELLES_ABSOLUES$facteur[cle_couvre(ECHELLES_ABSOLUES$cle, c_)]
                                                           else gs$ecart_relatif_max[k],
                                                  stringsAsFactors = FALSE)
    }
    if (MODE_430 && CHEMIN_SENSIBILITE_ECART %in% names(NOMINAUX[[id]]$types)) {
      a <- NOMINAUX[[id]]$valeurs[[CHEMIN_SENSIBILITE_ECART]]; b <- g$valeurs[[CHEMIN_SENSIBILITE_ECART]]
      ech <- echelle_de(CHEMIN_SENSIBILITE_ECART, NOMINAUX[[id]])
      i <- which(!is.null(ech) & ech$couvert & is.finite(a) & is.finite(b))
      sensibilite <- c(sensibilite, if (length(i)) max(abs(a[i] - b[i]) / ech$S[i]) else NA_real_)
    }
    if (MODE_430) for (c_ in CHEMINS_FINALE) {
      a <- NOMINAUX[[id]]$valeurs[[c_]]; b <- g$valeurs[[c_]]
      nat <- natures_finale(c_, NOMINAUX[[id]])
      S <- echelle_de(c_, NOMINAUX[[id]])$S
      for (n_ in NATURES_FINALE) {
        i <- which((if (n_ == "finale, zone fermée") nat$fermee else nat$nature == n_) & is.finite(a) & is.finite(b))
        finale[[length(finale) + 1L]] <- data.frame(graine = graine, chemin = c_, nature = n_, elements = length(i),
                                                    mesure = if (length(i)) max(abs(a[i] - b[i]) / S[i]) else NA_real_,
                                                    stringsAsFactors = FALSE)
      }
    }
    lignes[[length(lignes) + 1L]] <- data.frame(plan = id, graine = graine, chemin = "(écarts)", verdict = NA_character_,
                                                elements_ok = NA, exige = NA, rapport = NA_real_,
                                                regle = paste(c(paste("S:", paste(ecart_s, collapse = "|")),
                                                                paste("C:", paste(ecart_c, collapse = "|"))), collapse = " ## "),
                                                mesure = NA_real_, stringsAsFactors = FALSE)
  }
}
tab <- do.call(rbind, lignes)

# --- synthèse : maxima, marges et attendus de (g) 4 ------------------------------------

cat(sprintf("\nSynthèse sur %d permutation(s) par plan\n", length(graines)))
cat("Règle absolue : max |a - b| / S (échelle seule, comme (c) 2) ; marge = tau x facteur / max ; verdicts\n")
m <- tab[tab$chemin != "(écarts)", ]
for (c_ in unique(m$chemin)) for (id in unique(m$plan[m$chemin == c_])) {
  x <- m[m$chemin == c_ & m$plan == id, ]
  if (grepl("^abs_", x$regle[1L])) {
    l <- ECHELLES_ABSOLUES[cle_couvre(ECHELLES_ABSOLUES$cle, c_), ]
    tau <- CLASSES_ABSOLUES[[l$classe]]
    cat(sprintf("  %s, %s : max |a - b| / S = %.3g ; classe %s, facteur %g ; marge %s ; verdicts : %s\n", id, c_, max(x$mesure),
                l$classe, l$facteur, if (max(x$mesure) > 0) sprintf("%.0f", tau * l$facteur / max(x$mesure)) else "infinie (aucun écart)",
                paste(names(table(x$verdict)), table(x$verdict), collapse = ", ")))
    if (!all(admis(x$verdict)))
      cat(if (all(x$exige)) "    (verdict du vecteur : il porte aussi des éléments non couverts, jugés par la règle relative ; éléments couverts sous leur borne :"
          else "    (chemin entièrement couvert, attendu en écart : bruit en amont, borne non exigée ; éléments couverts sous leur borne :",
          if (all(x$elements_ok)) "oui)\n" else "NON)\n")
  } else {
    cat(sprintf("  %s, %s : écart relatif max = %.3g ; classe 1e-10 (relative) ; marge %s ; verdicts : %s\n", id, c_, max(x$mesure),
                if (max(x$mesure) > 0) sprintf("%.0f", 1e-10 / max(x$mesure)) else "infinie (aucun écart)",
                paste(names(table(x$verdict)), table(x$verdict), collapse = ", ")))
  }
}
cat("Marges de l'annotation du 26/11/2026, (c) 4 (vingt-trois permutations, rapportées) : residu_conservation_0 64, residu_conservation_1 124, smr/ecart 132, delta1 33, delta2 598, ordre_segments/ecart 24 ; clés reclassées 104\n")
# Quatre clés des résidus (#385) : rapport |a - b| / (tau x facteur x S) sur
# R8, R9, R10 et R15 (annotation du 29/11/2026, (f) 3).
r4 <- m[m$chemin %in% CLES_RESIDUS & m$plan %in% c("R8", "R9", "R10", "R15"), ]
if (nrow(r4)) {
  cat(sprintf("Quatre clés des résidus (#385), plans %s : rapport max |a - b| / (tau x facteur x S) = %.3g ; marge %s (%s ; condition de réexamen, annotation du 26/11/2026, (c) 5 : marge inférieure à 10)\n",
              paste(unique(r4$plan), collapse = ", "), max(r4$rapport),
              if (max(r4$rapport) > 0) sprintf("%.0f", 1 / max(r4$rapport)) else "infinie (aucun écart)",
              if (MODE_385) "attendu sur les huit permutations, annotation du 29/11/2026, (c) 3 et (f) 3 : rapport de l'ordre de 0,0017 au plus, marge d'au moins 588"
              else "l'attendu de 588 de l'annotation du 29/11/2026, (c) 3, porte sur les huit permutations du mode 385"))
  for (c_ in CLES_RESIDUS) for (id in unique(r4$plan)) {
    x <- r4[r4$chemin == c_ & r4$plan == id, ]
    if (nrow(x)) cat(sprintf("    %s, %s : rapport max %.3g\n", id, basename(c_), max(x$rapport)))
  }
}

# Modes 430, 431 et 433 : lignes `finale` du plan (couverture, maxima,
# marges) et chemins en écart, sans verdict de conformité (aucun attendu
# déclaré pour ces plans).
if (MODE_430) {
  nom18 <- NOMINAUX[[PLAN_F]]
  cat(sprintf("\n%s, couverture des lignes `finale` par ECHELLES_ABSOLUES (echelle_de(), côté nominal) :\n", PLAN_F))
  couverture_ok <- TRUE
  for (c_ in CHEMINS_FINALE) {
    ech <- echelle_de(c_, nom18)
    nat <- nom18$valeurs[[joindre(dirname_chemin(c_), "nature")]]
    f_ <- nat == "finale"
    ok <- !is.null(ech) && !length(ech$invalide) && all(ech$couvert[f_])
    couverture_ok <- couverture_ok && ok
    l <- ECHELLES_ABSOLUES[cle_couvre(ECHELLES_ABSOLUES$cle, c_), ]
    cat(sprintf("  %s : ligne %s (échelle %s, facteur %g, %s) ; %d élément(s) finale, %d couvert(s) ; %d construite ; déclaration %s ; S finale dans [%.3g, %.3g]\n",
                c_, l$cle, l$echelle, l$facteur, l$classe, sum(f_), if (is.null(ech)) 0L else sum(ech$couvert[f_]),
                sum(nat == "construite"), if (is.null(ech)) "AUCUNE" else if (length(ech$invalide)) paste("INVALIDE :", paste(ech$invalide, collapse = " ; ")) else "valide",
                min(ech$S[f_]), max(ech$S[f_])))
  }
  cat("Lignes finale couvertes par ECHELLES_ABSOLUES :", if (couverture_ok) "oui" else "NON", "\n")
  fin <- do.call(rbind, finale)
  cat(sprintf("\n%s, max |a - b| / S sur %d permutation(s), par nature ; marge = tau x facteur / max :\n", PLAN_F, length(graines)))
  marge_min <- Inf
  for (c_ in CHEMINS_FINALE) for (n_ in NATURES_FINALE) {
    x <- fin[fin$chemin == c_ & fin$nature == n_, ]
    l <- ECHELLES_ABSOLUES[cle_couvre(ECHELLES_ABSOLUES$cle, c_), ]
    tau <- CLASSES_ABSOLUES[[l$classe]]
    mx <- max(x$mesure, na.rm = TRUE)
    mg <- if (mx > 0) tau * l$facteur / mx else Inf
    if (n_ != "construite") marge_min <- min(marge_min, mg)
    cat(sprintf("  %s [%s] (%d éléments) : max |a - b| / S = %.3g ; classe %s, facteur %g ; marge %s%s\n", basename(c_), n_, x$elements[1L], mx,
                l$classe, l$facteur, if (is.finite(mg)) sprintf("%.0f", mg) else "infinie (aucun écart)",
                if (n_ != "construite" && mg < 10) " ; MARGE INFÉRIEURE À 10 : retour à actuary et au mainteneur" else ""))
  }
  cat(sprintf("Marge minimale des lignes finale sous la règle absolue : %s (%s)\n", if (is.finite(marge_min)) sprintf("%.0f", marge_min) else "infinie",
              if (marge_min < 10) "INFÉRIEURE À 10 : à signaler (annotation du 26/11/2026, (c) 5)" else "au moins 10"))
  # Ligne fermeture/resultat/sensibilite/ecart ((R2) de B46).
  l <- ECHELLES_ABSOLUES[cle_couvre(ECHELLES_ABSOLUES$cle, CHEMIN_SENSIBILITE_ECART), ]
  if (!nrow(l) || !CHEMIN_SENSIBILITE_ECART %in% names(nom18$types)) {
    cat(sprintf("\n%s, %s : %s\n", PLAN_F, CHEMIN_SENSIBILITE_ECART,
                if (!nrow(l)) "aucune ligne d'ECHELLES_ABSOLUES" else "chemin absent du nominal"))
  } else {
    ech <- echelle_de(CHEMIN_SENSIBILITE_ECART, nom18)
    a <- nom18$valeurs[[CHEMIN_SENSIBILITE_ECART]]
    tau <- CLASSES_ABSOLUES[[l$classe]]
    mx <- max(sensibilite, na.rm = TRUE)
    mg <- if (mx > 0) tau * l$facteur / mx else Inf
    cat(sprintf("\n%s, ligne %s d'ECHELLES_ABSOLUES (échelle %s, facteur %g, %s) : %d élément(s), %d fini(s), %d couvert(s) ; déclaration %s ; S dans [%.4g, %.4g]\n",
                PLAN_F, l$cle, l$echelle, l$facteur, l$classe, length(a), sum(is.finite(a)), sum(ech$couvert),
                if (length(ech$invalide)) paste("INVALIDE :", paste(ech$invalide, collapse = " ; ")) else "valide",
                min(ech$S[ech$couvert]), max(ech$S[ech$couvert])))
    cat(sprintf("  max |a - b| / S sur %d permutation(s) = %.3g (permutations à écart non nul : %d) ; marge %s%s\n", length(sensibilite), mx,
                sum(sensibilite > 0, na.rm = TRUE), if (is.finite(mg)) sprintf("%.0f", mg) else "infinie (aucun écart)",
                if (mg < 10) " ; MARGE INFÉRIEURE À 10 : à signaler (annotation du 26/11/2026, (c) 5)" else ""))
  }
  e <- tab[tab$chemin == "(écarts)", ]
  morceaux430 <- function(s, cle) {
    p <- sub(paste0("^", cle, ": "), "", strsplit(s, " ## ", fixed = TRUE)[[1L]][if (cle == "S") 1L else 2L])
    if (nzchar(p)) strsplit(p, "|", fixed = TRUE)[[1L]] else character(0)
  }
  s_tous <- unique(unlist(lapply(e$regle, morceaux430, "S")))
  c_tous <- unique(unlist(lapply(e$regle, morceaux430, "C")))
  s_par <- table(unlist(lapply(e$regle, morceaux430, "S")))
  cat(sprintf("\n%s, chemins en écart en régime strict sur au moins une permutation (%d) : %s\n", PLAN_F, length(s_tous), paste(s_tous, collapse = ", ")))
  if (length(s_par)) cat(sprintf("  %s : en écart sur %d permutation(s) sur %d\n", names(s_par), as.integer(s_par), length(graines)), sep = "")
  cat(sprintf("Comparaison aux recopies de R15 de CONSTATS_HORS_PLATEFORME (%s) : en plus : %s ; non en écart : %s\n",
              paste(recopies_r15, collapse = ", "), paste(setdiff(s_tous, recopies_r15), collapse = ", "),
              paste(setdiff(recopies_r15, s_tous), collapse = ", ")))
  cat(sprintf("%s, régime de constat (%s) : chemins en écart sur au moins une permutation (%d) : %s\n", PLAN_F,
              if (constats_hypothese) "hypothèse des quatre recopies de q de R15" else "lignes déclarées de CONSTATS_HORS_PLATEFORME",
              length(c_tous), if (length(c_tous)) paste(c_tous, collapse = ", ") else "aucun"))
  cat(sprintf("%s, condition de cause de (f) 4 (au moins un double de %s non identique) : %d permutation(s) sur %d (minimum %d double(s))\n",
              PLAN_F, PREFIXE_CAUSE_CONSTAT, sum(causes > 0L), length(causes), min(causes)))
  types_s <- vapply(s_tous, function(c_) nom18$types[[c_]], "")
  cat(sprintf("%s pour %s : %s\n",
              if (constats_hypothese) "Proposition de lignes de CONSTATS_HORS_PLATEFORME (à écrire au commit de référence de (R2), après avis d'actuary ; non écrites ici)"
              else "Chemins en écart en régime strict, à confronter aux lignes déclarées de CONSTATS_HORS_PLATEFORME", PLAN_F, if (!length(s_tous)) "aucune (aucun chemin en écart en régime strict)"
              else paste(sprintf("plan = \"%s\", chemin = \"%s\"%s", PLAN_F, s_tous, ifelse(types_s == "double", "", sprintf(" (type %s : NON RECEVABLE, (f) 4 porte sur des doubles)", types_s))),
                         collapse = " ; ")))
  cat(sprintf("  identiques aux recopies de q de R15 (CHEMINS_RECOPIES_Q) : %s\n",
              if (setequal(s_tous, CHEMINS_RECOPIES_Q)) "oui (même ensemble)" else "NON"))
  bilan(code_sortie = FALSE)
  quit(save = "no", status = 0L)
}

# Attendus : ATTENDUS (ci-dessus), lus selon l'annotation du 29/11/2026, (e) 3
# (remplace l'attendu de (g) 4 de l'annotation du 26/11/2026 pour les trois
# résidus de R15, désormais sous leur échelle déclarée).
e <- tab[tab$chemin == "(écarts)", ]
morceaux <- function(s, cle) {
  p <- sub(paste0("^", cle, ": "), "", strsplit(s, " ## ", fixed = TRUE)[[1L]][if (cle == "S") 1L else 2L])
  if (nzchar(p)) strsplit(p, "|", fixed = TRUE)[[1L]] else character(0)
}
attendus <- ATTENDUS
# Deux lectures, imprimées l'une et l'autre (la décision revient à actuary,
# (g) 4) : égalité exacte de l'ensemble des chemins en écart avec l'attendu
# (lecture stricte, à chaque permutation) et inclusion (aucun chemin en écart
# hors de l'attendu). Les graines de la remesure (0′), (c) 2, sont
# distinguées des vingt de (c) 4.
GRAINES_C2 <- GRAINES_PERMUTATION[1:3]
cat("\nConformité aux attendus, par permutation (égalité exacte ; inclusion) :\n")
ok_absolus <- all(m$elements_ok[m$exige])
cat(sprintf("  éléments couverts des chemins d'ECHELLES_ABSOLUES sous leur borne (hors résidus de R16, attendus en écart), trois clés de (d) identiques ou sous tolérance : %s%s\n",
            if (ok_absolus) "oui" else "NON", if (ok_absolus) "" else paste0(" (", paste(unique(m$chemin[m$exige & !m$elements_ok]), collapse = ", "), ")")))
e$egal <- NA; e$inclus <- NA
for (k in seq_len(nrow(e))) {
  a <- attendus[[e$plan[k]]]
  s <- morceaux(e$regle[k], "S"); c_ <- morceaux(e$regle[k], "C")
  e$egal[k] <- setequal(s, a$S) && setequal(c_, a$C)
  e$inclus[k] <- all(s %in% a$S) && all(c_ %in% a$C)
  ecrire <- function(x, att) if (setequal(x, att)) "égal" else sprintf("%s (en plus : %s ; non en écart : %s)",
    if (all(x %in% att)) "inclus" else "HORS ATTENDU", paste(setdiff(x, att), collapse = ", "), paste(setdiff(att, x), collapse = ", "))
  cat(sprintf("  %s, graine %d%s : strict %s ; constat %s\n", e$plan[k], e$graine[k], if (e$graine[k] %in% GRAINES_C2) " ((c) 2)" else "",
              ecrire(s, a$S), ecrire(c_, a$C)))
}
c2 <- e$graine %in% GRAINES_C2
cat(sprintf("\nGraines de (c) 2 (%s) : égalité exacte %d / %d ; inclusion %d / %d\n", paste(GRAINES_C2, collapse = ", "),
            sum(e$egal[c2]), sum(c2), sum(e$inclus[c2]), sum(c2)))
cat(sprintf("Autres graines (%s) : égalité exacte %d / %d ; inclusion %d / %d\n", if (MODE_385) "22028704 à 22028708" else "vingt de (c) 4", sum(e$egal[!c2]), sum(!c2),
            sum(e$inclus[!c2]), sum(!c2)))
# Verdict unique, lecture de (g) 4 visée par actuary le 26/11/2026 (trois
# conditions) : égalité exacte sur les graines de (c) 2, inclusion sur toutes,
# chaque chemin attendu en écart au moins une fois ; plus les éléments
# couverts sous leur borne. Les décomptes d'égalité ci-dessus sont imprimés à
# titre d'information.
couv <- vapply(names(attendus), function(id) {
  x <- e[e$plan == id, ]
  s_tous <- unique(unlist(lapply(x$regle, morceaux, "S"))); c_tous <- unique(unlist(lapply(x$regle, morceaux, "C")))
  setequal(s_tous, attendus[[id]]$S) && setequal(c_tous, attendus[[id]]$C)
}, NA)
conforme <- ok_absolus && all(e$egal[c2]) && all(e$inclus) && all(couv)
cat(sprintf("Résultat (lecture de l'attendu visée par actuary le 26/11/2026 ; attendus de l'annotation du 29/11/2026, (e) 3%s) : égalité sur les graines de (c) 2 %d / %d ; inclusion %d / %d ; chaque chemin attendu en écart au moins une fois : %s ; éléments couverts sous leur borne : %s => %s\n",
            if (MODE_385) " et (f) 3" else "", sum(e$egal[c2]), sum(c2), sum(e$inclus), nrow(e), if (all(couv)) "oui" else paste("NON (", paste(names(couv)[!couv], collapse = ", "), ")"),
            if (ok_absolus) "oui" else "NON",
            if (conforme) "conforme aux attendus" else "DIFFÉRENT des attendus : à soumettre à actuary (annotation du 29/11/2026, (f) 3)"))
bilan(code_sortie = FALSE)
