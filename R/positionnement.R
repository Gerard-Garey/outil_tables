# -----------------------------------------------------------------------------
#  R/positionnement.R : module `positionnement`, briques d'appariement à une
#  table de référence et de SMR partagées par les étapes `positionnement` et
#  `validation` (issue #167 ; avis de forme (0'') d'architect-approfondi, F1 :
#  déplacement depuis R/validation.R ; ADR 0007, point 2.1 : `positionnement`
#  précède `validation`), et étape `positionnement`, méthode 1 (SMR ; #167,
#  spécification d'actuary-approfondi décidée, M288, M289, M293 ; avis F2,
#  F4, F7)
#
#  - controler_cle_table() : forme de la clé de table, sous le module de
#    l'étape appelante (F2) ; CONVENTIONS_VALIDATION, valeurs_entieres_double()
#    et controler_plage_ages() sont dans les modules `exposition` et `outils`
#    (ADR 0017, point 10.1) ;
#  - controler_entrees_validation() : convention d'âge retenue, table sans
#    année, appariement par sexe, couverture de la plage ; appelée avant
#    exécution par controler_entrees() (construire_table(), #82), une fois,
#    rejeu compris, pour chaque étape qui lit une table ;
#  - apparier_table(), attendus_cellules() : grille des cellules de la plage
#    (grille_plage(), module exposition ; ADR 0017, point 10.1), q~ apparié
#    par clé exacte (sexe, âge), A = E^c mu~, mu~ = -log1p(-q~), état de
#    chaque cellule ; PLAGE_ATTENDUS, plage de calcul des attendus, et
#    hors_plage_attendus(), cellules qui en sortent (#360) ;
#  - smr_poisson() : SMR et inférence de Poisson exacte et asymptotique ;
#  - controler_parametres_positionnement() : paramètres de l'étape ; appelée
#    par valider_plan() seule (#82) ;
#  - ajuster_poisson_lien() : socle d'ajustement de Poisson à lien donné
#    (#588 ; avis de forme (0'') de B65, G1, G4), second passage de
#    Newton-Raphson sur l'information observée sous un lien non canonique
#    (#597, P9), adapters de lien LIENS_POSITIONNEMENT,
#    constantes du solveur ;
#  - rang_plan_positionnement() : rang de la matrice du plan, colonnes
#    centrées et normées (identifiabilité et existence ; #597, P10) ;
#  - ajuster_glm_reference(), plan_glm_reference(), depart_glm_reference() :
#    ajustement de la méthode 3 sur le socle (plan centré et réduit,
#    coefficients ramenés à la paramétrisation de la note), plan aux
#    valeurs (z, x), départ restitué (#589) ;
#  - calculer_positionnement() : fonction d'étape `positionnement`, méthodes
#    smr (méthode 1), brass (méthode 2, #588) et glm_reference (méthode 3,
#    #589) ; étendue des âges retenus par segment (resultat$etendue_ages,
#    avertissement positionnement_ages_sans_cellule_retenue ; #592) ; sous une
#    pondération par les montants (smr seule ; ADR 0027 ; #632), SMR pondéré
#    theta^w = D^w / A^w, dont la table positionnée est l'image, à côté du SMR en
#    nombres, inchangé ; statuts_positionnement_ponderes() : ses statuts ;
#    former_cellules_montants() : table cellules_montants, partagée avec l'étape
#    `validation` (#633).
#
#  Notations : celles de R/validation.R (M217) ; theta = O / A par segment
#  (smr) ; eta = alpha + beta logit q~, mu = ln(1 + e^eta) (brass) ; eta =
#  beta0 + beta1 z + beta2 x, z = ln mu~, x âge, mu = e^eta, q = 1 - e^-mu
#  (glm_reference).
#  Les refus des briques partagées prennent le module de l'étape appelante
#  (`etape`, positionnement ou validation) et le préfixe de son message ; les
#  refus de `validation` sont inchangés en motif, module, details et message
#  (F2). Aucun verdict, aucun seuil ; formules sans attribution d'auteur
#  (M200).
#  Aucun appel aux ajustements de modèles linéaires généralisés de stats (F7 :
#  le recoupement des tests par ces fonctions reste indépendant).
#  Ce module n'appelle que `outils` (refuser(), formuler(), chaine_unique(),
#  niveau_admis(), denombrement_entier(), avertissements_vides(), avertir(),
#  texte_moteur(), hausse_relative(), seuil_decrement(),
#  decrement_sous_seuil()), `donnees` (citer(), liste_guillemets(),
#  refuser_table_avec_axe(), SEXES_TABLE), `exposition` (CONVENTIONS_VALIDATION,
#  controler_plage_ages(), grille_plage(), agreger_montants(),
#  controler_sommes_montants(), controler_rapports_montants(),
#  identite_montants()) et `brut` (jeux_par_etat_de(),
#  selon_etat_de(), mention_independance(), etat_de_mention_admis(),
#  mot_transition(), taux_poisson_pondere() et les textes de statut des
#  montants) (ADR 0007, point 2.1). Les arêtes
#  vers donnees::table_reference éventuellement relevées par graphe_modules.R
#  sont des homonymies de l'argument `table_reference` (clé de la table).
# -----------------------------------------------------------------------------

# Étapes qui lisent une table de référence par les briques de ce module
# (F2) : chacune donne aux refus son module et le préfixe de leur message.
ETAPES_TABLE <- c("positionnement", "validation")
# Étapes admises par attendus_cellules() : celles d'ETAPES_TABLE et le suivi
# d'expérience, qui n'appelle que cette brique du module (ADR 0029, annotation
# du 30/12/2026, (b)).
ETAPES_ATTENDUS <- c(ETAPES_TABLE, "suivi")

# Forme de la clé de table (cle_table_invalide), sous le module de l'étape
# `etape` (F2 ; extraite de controler_parametres_validation(), messages de
# `validation` inchangés ; la forme de la plage d'âges est contrôlée par
# controler_plage_ages(), module exposition). Rend TRUE, invisible.
controler_cle_table <- function(table_reference, etape) {
  if (!(etape %in% ETAPES_TABLE)) stop("controler_cle_table() : étape inconnue (erreur de programmation).", call. = FALSE)
  if (!chaine_unique(table_reference))
    refuser(etape, "cle_table_invalide",
            if (identical(etape, "validation"))
              formuler(paste("La clé de la table de référence (table_reference) doit être une chaîne unique, non vide,",
                             "sans attribut : le nom, dans l'argument « tables_reference », de la table à valider."))
            else
              formuler(paste("La clé de la table de référence (table_reference) doit être une chaîne unique, non vide,",
                             "sans attribut : le nom, dans l'argument « tables_reference », de la table sur laquelle",
                             "positionner.")),
            list(table_reference = table_reference))
  invisible(TRUE)
}

# Contrôles d'entrée avant exécution (avis (0''), M253 ; ADR 0015, point 7.3),
# dans l'ordre : convention d'âge retenue (convention_validation_non_admise,
# ou convention_positionnement_non_admise) ; table sans axe temporel, refusée
# par refuser_table_avec_axe() (module donnees ; ADR 0019, point 2) : ni annee
# (table_annee_non_admise), ni generation (table_generation_non_admise) ;
# modalités de sexe de la table M(T) mêlant ensemble et H ou F
# (table_sexes_ambigus) ; table par sexe sans sexe dans la
# segmentation (table_sexe_incompatible) ; chaque sexe de la table couvre
# plage_ages (plage_ages_hors_table ; les âges d'un sexe sont contigus,
# contrôlé par table_reference()). `table` : objet table_reference contrôlé
# (controler_tables_reference()) ; `convention` : convention retenue ;
# `cle` : clé citée par le plan ; `etape` : étape qui lit la table (module
# et préfixe des refus, F2). Rend TRUE, invisible.
controler_entrees_validation <- function(table, cle, convention, segmentation, plage_ages, etape) {
  if (!(etape %in% ETAPES_TABLE))
    stop("controler_entrees_validation() : étape inconnue (erreur de programmation).", call. = FALSE)
  prefixe <- if (identical(etape, "validation")) "Validation" else "Positionnement"
  if (!(convention %in% CONVENTIONS_VALIDATION)) {
    if (identical(etape, "validation"))
      refuser("validation", "convention_validation_non_admise",
              formuler(paste("Validation : convention d'âge retenue « %s » non admise (admise : %s). Sous",
                             "age_atteint_annee, l'appariement d'une cellule d'année civile à la table n'est pas",
                             "spécifié : la validation est refusée (décision Q7 (a) de #4)."),
                       citer(convention), liste_guillemets(CONVENTIONS_VALIDATION)),
              list(convention = convention, attendu = CONVENTIONS_VALIDATION))
    refuser("positionnement", "convention_positionnement_non_admise",
            formuler(paste("Positionnement : convention d'âge retenue « %s » non admise (admise : %s). Sous",
                           "age_atteint_annee, l'appariement d'une cellule d'année civile à la table n'est pas",
                           "spécifié : le positionnement est refusé (même motif que la décision Q7 (a) de #4)."),
                     citer(convention), liste_guillemets(CONVENTIONS_VALIDATION)),
            list(convention = convention, attendu = CONVENTIONS_VALIDATION))
  }
  if (identical(etape, "validation"))
    refuser_table_avec_axe(table, etape,
      c(annee = formuler(paste("Validation : la table de clé « %s » porte une colonne annee ; cette version ne valide que",
                               "des tables sans année (ADR 0015, point 7.4)."), citer(cle)),
        generation = formuler(paste("Validation : la table de clé « %s » est une table de génération (colonne generation) ;",
                                    "cette version ne valide que des tables sans axe temporel (ADR 0019)."), citer(cle))),
      list(cle = cle))
  else
    refuser_table_avec_axe(table, etape,
      c(annee = formuler(paste("Positionnement : la table de clé « %s » porte une colonne annee ; cette version ne",
                               "positionne que sur des tables sans année (ADR 0015, point 7.4)."), citer(cle)),
        generation = formuler(paste("Positionnement : la table de clé « %s » est une table de génération (colonne",
                                    "generation) ; cette version ne positionne que sur des tables sans axe temporel",
                                    "(ADR 0019)."), citer(cle))),
      list(cle = cle))
  sexes <- unique(table$sexe)
  if ("ensemble" %in% sexes && length(sexes) > 1L)
    refuser(etape, "table_sexes_ambigus",
            formuler(paste("%s : la table de clé « %s » mêle la modalité « ensemble » et %s : l'appariement",
                           "par sexe serait ambigu, il est refusé."),
                     prefixe, citer(cle), liste_guillemets(setdiff(sexes, "ensemble"))),
            list(cle = cle, sexes = sexes))
  if (!("sexe" %in% segmentation) && !("ensemble" %in% sexes))
    refuser(etape, "table_sexe_incompatible",
            formuler(paste("%s : la table de clé « %s » est par sexe (%s) et la construction n'est pas",
                           "segmentée par sexe : aucune valeur de la table ne s'applique sans déduction ; segmenter",
                           "par sexe, ou fournir une table « ensemble »."),
                     prefixe, citer(cle), liste_guillemets(sexes)),
            list(cle = cle, sexes = sexes))
  for (s in SEXES_TABLE[SEXES_TABLE %in% sexes]) {
    a <- table$age[table$sexe == s]
    if (min(a) > plage_ages[1L] || max(a) < plage_ages[2L])
      refuser(etape, "plage_ages_hors_table",
              formuler(paste("%s : la table de clé « %s » (sexe %s) couvre les âges %d à %d, qui ne",
                             "contiennent pas la plage d'âges %d à %d."),
                       prefixe, citer(cle), citer(s), min(a), max(a), as.integer(plage_ages[1L]),
                       as.integer(plage_ages[2L])),
              list(cle = cle, sexe = s, ages_table = range(a), plage_ages = plage_ages))
  }
  invisible(TRUE)
}

# Grille des cellules de la plage et q~ apparié (M253, points 2 et 5).
#   exposition : table de l'étape `exposition` ; segmentation, par_annee ;
#   table : table_reference contrôlée par controler_entrees_validation() ;
#   plage_ages ; cle : clé citée (messages) ; etape : étape appelante (module
#   et préfixe du refus, F2).
# Grille : grille_plage() (module exposition ; ADR 0017, point 10.1) :
# segments présents dans la table d'exposition (dans son ordre) x âges de la
# plage (x années de la table d'exposition si par_annee), E^c = 0 et D = 0
# pour une cellule sans ligne d'exposition ; aucun segment absent n'est créé.
# Appariement sur la clé exacte (sexe, âge), sans déduction : la
# modalité ensemble s'applique à chaque cellule ; sinon le sexe de la cellule.
# Refus en cours d'étape : cellule_sans_valeur_table (sexe absent de la
# table) ; avec refuser_sans_valeur = FALSE (comparateur 2 de l'étape
# importance_exclusions, #69, sans refus, appelée sous l'étape validation),
# q~ NA pour ces cellules. Rend
# list(cellules (clés, age [, annee], exposition_centrale, evenements,
# qx_table), segment (indice), hors_plage (cellules, evenements,
# exposition), appariement_sexe).
apparier_table <- function(exposition, segmentation, par_annee, table, plage_ages, cle, etape,
                           refuser_sans_valeur = TRUE) {
  if (!(etape %in% ETAPES_TABLE)) stop("apparier_table() : étape inconnue (erreur de programmation).", call. = FALSE)
  gr <- grille_plage(exposition, segmentation, par_annee, plage_ages)
  cellules <- gr$cellules
  n <- nrow(cellules)
  sexes <- unique(table$sexe)
  ensemble <- identical(sexes, "ensemble")
  sexe_cle <- if (ensemble || !("sexe" %in% segmentation)) rep("ensemble", n) else as.character(cellules$sexe)
  k <- match(paste(sexe_cle, cellules$age, sep = "\r"), paste(table$sexe, table$age, sep = "\r"))
  if (anyNA(k) && refuser_sans_valeur) {
    manquants <- unique(sexe_cle[is.na(k)])
    refuser(etape, "cellule_sans_valeur_table",
            formuler(paste("%s : %d cellule(s) de la plage sans valeur dans la table de clé « %s » (sexe(s) %s",
                           "de la construction absent(s) de la table) ; l'appariement se fait sur la clé exacte, sans",
                           "déduction."),
                     if (identical(etape, "validation")) "Validation" else "Positionnement", sum(is.na(k)), citer(cle),
                     liste_guillemets(manquants)),
            list(cle = cle, sexes = manquants, cellules = sum(is.na(k))))
  }
  cellules$qx_table <- table$qx[k]
  list(cellules = cellules, segment = gr$segment, hors_plage = gr$hors_plage,
       appariement_sexe = if (!("sexe" %in% segmentation)) "sans_sexe"
                          else if (ensemble) "ensemble_par_sexe" else "par_sexe")
}

# Plage de calcul des attendus d'une cellule exposée à q~ > 0 (#360 ;
# spécification d'actuary-approfondi, décision du mainteneur P1 (a) du
# 24/11/2026) : [1e-100, 1e100]. Convention de plateforme, sans source
# chiffrée, justifiée par majoration en double précision, pour D <= 2^31
# (dénombrements rangés en integer) : (D - A)^2 < 1e201 ; D^2 / A < 5e118 ;
# sous la relation positionnee et la méthode smr, Ar = theta^ A > 4e-210,
# nombre normal (sous brass et glm_reference, l'attendu positionné peut
# valoir 0 en double par sous-dépassement, #597, A1) ;
# sommes finies sur moins de 2^31 cellules. Hors de la plage : refus
# attendus_hors_plage (attendus_cellules()).
PLAGE_ATTENDUS <- c(1e-100, 1e100)

# Cellules exposées (E^c > 0) à q_x > 0 dont l'attendu A = E^c (-ln(1 - q_x))
# sort de PLAGE_ATTENDUS (#360) ; même calcul, au bit près, que
# attendus_cellules(), qui l'emploie. q_x = 1 avec E^c > 0 rend TRUE (A
# infini) : l'appelant écarte ces cellules avant (taux_table_egal_un).
hors_plage_attendus <- function(Ec, qx) {
  A <- numeric(length(Ec))
  e <- Ec > 0
  A[e] <- Ec[e] * -log1p(-qx[e])
  e & qx > 0 & !(A >= PLAGE_ATTENDUS[1L] & A <= PLAGE_ATTENDUS[2L])
}

# Attendus et états (M253, point 1) : mu~ = -log1p(-q~) ; A = E^c mu~, A = 0
# si E^c = 0 (pas de 0 x Inf) ; refus taux_table_egal_un si q~ = 1 et E^c > 0,
# puis attendus_hors_plage si une cellule à E^c > 0 et q~ > 0 a un attendu
# hors de PLAGE_ATTENDUS (#360 ; produit infini ou nul en double compris),
# sous le module de l'étape appelante `etape` (F2). Après ces refus, A = 0
# avec E^c > 0 n'a lieu qu'à q~ = 0 (taux_table_nul,
# evenement_sous_taux_nul). Clé `cle` NULL (relation lissee : table
# construite, aucune table lue) : le message nomme la table construite.
# Gardes (#375), erreurs de programmation (stop(), jamais un refus) : E^c et
# q~ finis ; E^c >= 0 et q~ dans [0, 1], dans cet ordre, deux messages ; puis
# D fini, positif ou nul et entier (en double admis), troisième message
# (#375, Q7, décision du mainteneur du 29/11/2026). Aucun des trois
# appelants ne reçoit de valeur hors de ce domaine. E^c : étape
# exposition (motifs de valeur de la recette agregats, dont
# exposition_negative, exposition_hors_plage, dates bornées sous les recettes
# en lignes) et, au comparateur 2, garde G2 de retrait_contrefactuel(). q~ :
# table_reference() (refus table_qx_non_fini, table_lx_non_fini,
# table_qx_hors_bornes), appariement (cellule_sans_valeur_table ; comparateur 2 :
# cellules sans valeur écartées avant l'appel) et, sous lissee, contrat de la
# table construite (table_construite()).
# Sous l'étape `suivi` (ADR 0029, point 7.1), l'appelant écarte les cellules à
# q~ = 1 et E^c > 0 avant l'appel : en recevoir une est une erreur de
# programmation, non le refus taux_table_egal_un ; attendus_hors_plage y a ses
# propres textes (clé NULL : table de la construction suivie).
# Rend list(taux_table, attendus, etat).
attendus_cellules <- function(Ec, D, qx, cle, etape) {
  if (!(etape %in% ETAPES_ATTENDUS)) stop("attendus_cellules() : étape inconnue (erreur de programmation).", call. = FALSE)
  if (!all(is.finite(Ec)) || !all(is.finite(qx)))
    stop("attendus_cellules() : exposition centrale ou taux de la table non fini (erreur de programmation).", call. = FALSE)
  if (any(Ec < 0) || any(qx < 0 | qx > 1))
    stop("attendus_cellules() : exposition centrale négative ou taux de la table hors de [0, 1] (erreur de programmation).",
         call. = FALSE)
  if (!all(is.finite(D)) || any(D < 0) || any(D != round(D)))
    stop("attendus_cellules() : nombre d'événements non fini, négatif ou non entier (erreur de programmation).", call. = FALSE)
  un <- qx == 1 & Ec > 0
  if (any(un) && identical(etape, "suivi"))
    stop(paste("attendus_cellules() : taux de la table égal à 1 sur une cellule exposée sous l'étape suivi,",
               "à écarter avant l'appel (erreur de programmation)."), call. = FALSE)
  if (any(un))
    refuser(etape, "taux_table_egal_un",
            formuler(paste("%s : %d cellule(s) exposée(s) où la table de clé « %s » donne q_x = 1 : l'attendu",
                           "A = E^c (-ln(1 - q_x)) est infini, le modèle de Poisson ne s'applique pas."),
                     if (identical(etape, "validation")) "Validation" else "Positionnement", sum(un), citer(cle)),
            list(cle = cle, cellules = sum(un)))
  mu <- -log1p(-qx)
  A <- numeric(length(Ec))
  e <- Ec > 0
  A[e] <- Ec[e] * mu[e]
  hors <- hors_plage_attendus(Ec, qx)
  if (any(hors))
    refuser(etape, "attendus_hors_plage",
            if (identical(etape, "suivi") && is.null(cle))
              formuler(paste("%s : %d cellule(s) exposée(s) dont l'attendu A = E^c (-ln(1 - q_x)) (table de la",
                             "construction suivie) sort de la plage de calcul du moteur [%g, %g] ; vérifier",
                             "l'exposition centrale et la table ; le suivi est refusé."),
                       formuler("Suivi d'expérience"), sum(hors), PLAGE_ATTENDUS[1L], PLAGE_ATTENDUS[2L])
            else if (identical(etape, "suivi"))
              formuler(paste("%s : %d cellule(s) exposée(s) dont l'attendu A = E^c (-ln(1 - q_x)) (table de clé",
                             "« %s ») sort de la plage de calcul du moteur [%g, %g] ; vérifier l'exposition",
                             "centrale et la table ; le suivi est refusé."),
                       formuler("Suivi d'expérience"), sum(hors), citer(cle), PLAGE_ATTENDUS[1L], PLAGE_ATTENDUS[2L])
            else if (is.null(cle))
              formuler(paste("%s : %d cellule(s) exposée(s) dont l'attendu A = E^c (-ln(1 - q_x)) (table construite)",
                             "sort de la plage de calcul du moteur [%g, %g] ; vérifier la colonne de l'exposition",
                             "centrale et la table ; la construction est refusée."),
                       if (identical(etape, "validation")) "Validation" else "Positionnement", sum(hors),
                       PLAGE_ATTENDUS[1L], PLAGE_ATTENDUS[2L])
            else
              formuler(paste("%s : %d cellule(s) exposée(s) dont l'attendu A = E^c (-ln(1 - q_x)) (table de clé",
                             "« %s ») sort de la plage de calcul du moteur [%g, %g] ; vérifier la colonne de",
                             "l'exposition centrale et la table ; la construction est refusée."),
                       if (identical(etape, "validation")) "Validation" else "Positionnement", sum(hors), citer(cle),
                       PLAGE_ATTENDUS[1L], PLAGE_ATTENDUS[2L]),
            list(cle = cle, cellules = sum(hors), limite_inferieure = PLAGE_ATTENDUS[1L],
                 limite_superieure = PLAGE_ATTENDUS[2L]))
  etat <- rep("retenue", length(Ec))
  etat[!e & D == 0L] <- "sans_exposition"
  etat[!e & D > 0L] <- "evenement_sans_exposition"
  etat[e & !(A > 0) & D == 0L] <- "taux_table_nul"
  etat[e & !(A > 0) & D > 0L] <- "evenement_sous_taux_nul"
  list(taux_table = mu, attendus = A, etat = etat)
}

# SMR et inférence de Poisson exacte (S4, S5), vectorisé sur (O, A), A > 0 :
# smr, bornes exactes, p inférieure P(X <= O), supérieure P(X >= O),
# centrale, z et p de la racine cubique corrigée (O >= A : queue supérieure ;
# O < A : queue inférieure, O* = O + 1).
smr_poisson <- function(O, A, niveau) {
  alpha <- 1 - niveau
  inf <- rep(0, length(O))
  k <- O > 0
  inf[k] <- stats::qgamma(alpha / 2, O[k]) / A[k]
  sup <- stats::qgamma(alpha / 2, O + 1, lower.tail = FALSE) / A
  p_inf <- stats::ppois(O, A)
  p_sup <- stats::ppois(O - 1, A, lower.tail = FALSE)
  haut <- O >= A
  z <- numeric(length(O))
  z[haut] <- 3 * sqrt(O[haut]) * (1 - 1 / (9 * O[haut]) - (A[haut] / O[haut])^(1 / 3))
  Os <- O[!haut] + 1
  z[!haut] <- 3 * sqrt(Os) * ((A[!haut] / Os)^(1 / 3) + 1 / (9 * Os) - 1)
  list(smr = O / A, borne_inf = inf, borne_sup = sup, p_inferieure = p_inf, p_superieure = p_sup,
       p_centrale = pmin(1, 2 * pmin(p_inf, p_sup)), z = z, p_z = stats::pnorm(z, lower.tail = FALSE))
}

# --- étape `positionnement` (#167) ----------------------------------------------
#
# Spécification d'actuary-approfondi décidée (#167, commentaire 6705863583 ;
# M288 : échelle de la force ; M289 : Q2 à Q7 ; M293 : paramètre methode) ;
# avis de forme (0'') (commentaire 6706003047 ; M292 : F2, F4, F7, F8, F9).
# Modèle, par segment s : D_c ~ Poisson(theta_s A_c) indépendants sur les
# cellules retenues C+_s de la plage, A_c = E^c_c mu~_c (attendus_cellules(),
# comme `validation`, M217). theta_s = O_s / A_s ; table positionnée
# q_x = 1 - (1 - q~_x)^theta_s (force de la référence multipliée par theta_s,
# M288), aux seuls âges de la plage (M289, Q3) ; q < 1 pour tout q~ < 1 et
# theta fini en arithmétique exacte ; en double précision, arrondi à 1 si
# theta mu~ >= 54 ln 2, état qx_arrondi_un. Aucun verdict, aucun seuil, aucune p-valeur (le test theta = 1
# est rendu par l'étape validation).

# Méthodes de positionnement admises, dans l'ordre d'E2.12 (M293 : paramètre
# requis sans défaut ; #588, avis de forme (0'') de B65, G1 : brass, méthode
# 2 ; #589 : glm_reference, méthode 3).
METHODES_POSITIONNEMENT <- c("smr", "brass", "glm_reference")
# Nombre de paramètres estimés par segment positionné, par méthode (F5, F7 ;
# G1), lu par [[methode]] : 1L sans nom sous smr.
PARAMETRES_ESTIMES_POSITIONNEMENT <- c(smr = 1L, brass = 2L, glm_reference = 3L)
# États d'une ligne de la table positionnée (§ 4 de la spécification) :
# produite ; taux_table_nul (q~ = 0, image exacte q = 0) ; taux_table_egal_un
# (q~ = 1 sur une cellule sans exposition, image exacte q = 1 ; avec
# exposition, refus taux_table_egal_un) ; qx_arrondi_un (q~ < 1 et au moins
# une des cinq valeurs, qx ou une borne, vaut 1 par arrondi en double
# précision : theta mu~ >= 54 ln 2, environ 37,43 ; ni refus ni plafonnement,
# avis d'actuary du 07/11/2026). taux_table_nul et taux_table_egal_un
# l'emportent. « produite » est aussi la seule valeur de smr$etat sous M289
# (O = 0 et A = 0 refusés). qx_arrondi_zero (sous brass et glm_reference,
# #588, #589 ; décision d'actuary-approfondi sur le constat m1 de l'audit) :
# q~ dans ]0, 1[ et qx ou une borne asymptotique vaut 0 en double précision,
# de valeur exacte positive inférieure à 1e-308 (brass : -expm1(-ln(1 +
# e^eta)) = 0 dès eta < ln(2^-1075), environ -745,13, e^eta arrondi à 0 par
# sous-dépassement ; glm_reference : exp(eta) = 0 dès le même seuil ; la
# force valant 0 elle aussi si qx vaut 0 ; si seule une borne vaut 0, qx et
# la force restent positifs, sous-normaux ; #593) ; ni
# refus ni plancher ; qx_arrondi_un l'emporte sur lui (l'avertissement
# qx_arrondi_un cite alors aussi les colonnes égales à 0).
ETATS_TABLE_POSITIONNEE <- c("produite", "taux_table_nul", "taux_table_egal_un", "qx_arrondi_un", "qx_arrondi_zero")
# États d'une cellule, rendus par attendus_cellules() (M253, point 1 ; mêmes
# valeurs, dans le même ordre, que ETATS_CELLULE_VALIDATION, module
# validation, que ce module ne lit pas : graphe d'appels) ; taux_table_nul et
# evenement_sous_taux_nul : q~ = 0 avec E^c > 0 seulement (un produit E^c mu~
# nul en double à q~ > 0 est refusé, attendus_hors_plage, #360).
ETATS_CELLULE_POSITIONNEMENT <- c("retenue", "sans_exposition", "taux_table_nul", "evenement_sans_exposition",
                                  "evenement_sous_taux_nul")
# Identité de la note de méthode (M244 ; spécification, § 7), dans
# etapes/positionnement/parametres/reference_methode.
REFERENCE_METHODE_POSITIONNEMENT <- texte_moteur(paste(
  "note II1291-12 v1.7, « Méthodes de positionnement : aspects méthodologiques », fichier II1291-12_v1.7.pdf",
  "(jeu ISFA), SHA-256 93537ddb13bf3c989f186b3d7676976e8759d5b6ca106910c8ab66cd0e4e6dce, § 3.1, p. 3/13 ;",
  "référence de place, écarts documentés"))
# Identité de la note pour la méthode 2 (#588 ; G1, P8 : constante distincte,
# REFERENCE_METHODE_POSITIONNEMENT inchangée, #483 non touchée ; paragraphe et
# page relus sur le PDF, docs/sources/II1291-12_v1.7.pdf : en-tête du § 3.2
# en page 5/13 ; validation de 7774c91 ; #597, point 8).
REFERENCE_METHODE_POSITIONNEMENT_BRASS <- texte_moteur(paste(
  "note II1291-12 v1.7, « Méthodes de positionnement : aspects méthodologiques », fichier II1291-12_v1.7.pdf",
  "(jeu ISFA), SHA-256 93537ddb13bf3c989f186b3d7676976e8759d5b6ca106910c8ab66cd0e4e6dce, § 3.2, p. 5/13 ;",
  "référence de place, écarts documentés"))
# Identité de la note pour la méthode 3 (#589 ; G1, P8 : constante
# distincte ; paragraphe et pages relus sur le PDF,
# docs/sources/II1291-12_v1.7.pdf : § 3.3 en pages 6/13 et 7/13 ;
# validation de 7774c91 ; #597, point 8).
REFERENCE_METHODE_POSITIONNEMENT_GLM_REFERENCE <- texte_moteur(paste(
  "note II1291-12 v1.7, « Méthodes de positionnement : aspects méthodologiques », fichier II1291-12_v1.7.pdf",
  "(jeu ISFA), SHA-256 93537ddb13bf3c989f186b3d7676976e8759d5b6ca106910c8ab66cd0e4e6dce, § 3.3, p. 6-7/13 ;",
  "référence de place, écarts documentés"))

# Constantes du solveur des méthodes 2 et 3 (#588 ; avis de forme (0'') de
# B65, G4, P5 ; choix de l'outil, non tirés de la source) : seuil relatif
# d'arrêt |dev - dev_prec| / (|dev| + 0,1) < EPSILON_DEVIANCE_POSITIONNEMENT
# (forme du critère de glm.control de stats), condition (1) de la règle d'arrêt
# du socle, qui exige en outre (2) un décrément de Newton d' H d du pas complet
# fini et au plus seuil_decrement(), et (3) la même mesure lambda^2 = U' H^-1 U
# au point rendu (#607, M1124 ; décrit en entier dans origine, ci-dessous, et
# dans la variable solveur des statuts) ; plafond d'itérations par
# passage du socle (algorithme de Fisher, puis second passage de
# Newton-Raphson s'il a lieu, chacun compté depuis 0) ; plafond de
# divisions du pas par deux par itération (comme le lissage wh_poisson) ;
# tolérance de rang de qr() (valeur par défaut de qr()), seul critère
# d'identifiabilité et d'existence, qui sert aussi au test de colonne
# centrée nulle de rang_plan_positionnement(). Restituées dans
# etapes/positionnement/parametres/constantes sous brass et glm_reference.
EPSILON_DEVIANCE_POSITIONNEMENT <- 1e-10
ITERATIONS_MAX_POSITIONNEMENT <- 100L
DEMI_PAS_MAX_POSITIONNEMENT <- 30L
TOLERANCE_RANG_POSITIONNEMENT <- 1e-7
CONSTANTES_POSITIONNEMENT <- data.frame(
  constante = c("EPSILON_DEVIANCE_POSITIONNEMENT", "ITERATIONS_MAX_POSITIONNEMENT", "DEMI_PAS_MAX_POSITIONNEMENT",
                "TOLERANCE_RANG_POSITIONNEMENT"),
  valeur = c(EPSILON_DEVIANCE_POSITIONNEMENT, ITERATIONS_MAX_POSITIONNEMENT, DEMI_PAS_MAX_POSITIONNEMENT,
             TOLERANCE_RANG_POSITIONNEMENT),
  origine = c(paste("non tirée de la source ; seuil de la règle d'arrêt du socle (brass, glm_reference), qui exige à la",
                    "fois : (1) |dev_(k+1) - dev_k| / (|dev_(k+1)| + 0,1) < EPSILON_DEVIANCE_POSITIONNEMENT (forme du",
                    "critère d'arrêt de glm.control, stats) ; (2) décrément de Newton d' H d, d pas complet depuis",
                    "l'itéré k, fini et au plus seuil_decrement() = EPSILON_DEVIANCE_POSITIONNEMENT (|dev_k| + 0,1) +",
                    ".Machine$double.eps somme D (H matrice qui a donné le pas : information de Fisher I sous",
                    "l'algorithme de Fisher, information observée J au second passage, où seul un pas de",
                    "Newton-Raphson peut arrêter) ; (3) convergence confirmée au point rendu beta^ : lambda^2 = U' H^-1",
                    "U (U score) fini et au plus seuil_decrement() de dev(beta^), H = J sous brass, H = I (égale à J)",
                    "sous glm_reference ; à l'épuisement des demi-pas, arrêt au dernier itéré sous (2) puis (3)",
                    "(convergence numérique) ; un pas dont la déviance n'est pas finie ou dont la hausse relative est",
                    "au moins EPSILON_DEVIANCE_POSITIONNEMENT est divisé par deux"),
              "non tirée de la source", "non tirée de la source (comme DEMI_PAS_MAX_LISSAGE)",
              "non tirée de la source (tolérance par défaut de qr(), base)"),
  stringsAsFactors = FALSE)

# Adapters de lien du socle (G1, F2) : inverse (force mu de eta), derivee
# (dmu/deta), derivee_seconde (d2mu/deta2), probabilite (q = 1 - exp(-mu) de
# eta, forme exacte propre au lien), canonique (lien canonique de la loi de
# Poisson : information observée et attendue égales ; sinon, second passage
# de Newton-Raphson sur l'information observée, ajuster_poisson_lien() ;
# #597, P9). brass : mu = ln(1 + e^eta), forme stable max(eta, 0) + ln(1 +
# e^-|eta|) (aucun débordement de exp), dmu/deta = expit(eta), calculée
# e^eta sous eta < -709 (plogis() y rend 0 alors que la valeur exacte,
# e^eta / (1 + e^eta), est sous-normale positive ou nulle en double ; #597,
# P8, Q8), d2mu/deta2 = expit(eta) expit(-eta), q = -expm1(-mu) calculé
# sur la force inverse_brass(eta) elle-même (égal à expit(eta) en
# arithmétique exacte ; cohérence numérique avec inverse, #593, P3 :
# q = 1 par arrondi dès eta >= 54 ln 2, environ 37,43, q = 0 dès
# eta < ln(2^-1075), environ -745,13), non canonique ; glm_reference (lien log,
# méthode 3, #589) : mu = e^eta, dmu/deta = d2mu/deta2 = e^eta, q =
# -expm1(-e^eta), canonique.
LIENS_POSITIONNEMENT <- local({
  # Force du lien de Brass, nommée une fois (#593, P3), lue par inverse et
  # probabilite.
  inverse_brass <- function(eta) pmax(eta, 0) + log1p(exp(-abs(eta)))
  derivee_brass <- function(eta) {
    d <- stats::plogis(eta)
    bas <- eta < -709
    d[bas] <- exp(eta[bas])
    d
  }
  list(
    brass = list(inverse = inverse_brass,
                 derivee = derivee_brass,
                 derivee_seconde = function(eta) derivee_brass(eta) * stats::plogis(-eta),
                 probabilite = function(eta) -expm1(-inverse_brass(eta)),
                 canonique = FALSE),
    glm_reference = list(inverse = function(eta) exp(eta),
                         derivee = function(eta) exp(eta),
                         derivee_seconde = function(eta) exp(eta),
                         probabilite = function(eta) -expm1(-exp(eta)),
                         canonique = TRUE))
})

# Lignes de statut de resultat$etendue_ages (#592 ; avis de forme (0'') de
# B66, H1 ; M1090), communes aux trois méthodes, en fin de chaque jeu de
# statuts (dernier composant de resultat), et clause ajoutée au statut de
# table_positionnee/qx.
STATUTS_ETENDUE_AGES_POSITIONNEMENT <- list(
  c("etendue_ages", "age_min_retenu",
    paste("descriptif : plus petit âge de la plage qui compte au moins une cellule retenue du segment (D = 0",
          "compris)")),
  c("etendue_ages", "age_max_retenu",
    paste("descriptif : plus grand âge de la plage qui compte au moins une cellule retenue du segment (D = 0",
          "compris)")),
  c("etendue_ages", "ages_plage", "descriptif : nombre d'âges de la plage, lignes du segment dans table_positionnee"),
  c("etendue_ages", "ages_sans_cellule_retenue",
    paste("descriptif : nombre d'âges de la plage sans cellule retenue du segment, hors âges aux états taux_table_nul",
          "et taux_table_egal_un de table_positionnee (q = q~ exactement, sans dépendre de l'ajustement)",
          "(avertissement positionnement_ages_sans_cellule_retenue), hors de l'étendue [age_min_retenu,",
          "age_max_retenu] ou intérieurs à elle")),
  c("etendue_ages", "ages_extrapoles",
    paste("descriptif : nombre d'âges de la plage hors de l'étendue [age_min_retenu, age_max_retenu], hors âges aux",
          "états taux_table_nul et taux_table_egal_un, où la table positionnée extrapole la relation ajustée ;",
          "ages_sans_cellule_retenue - ages_extrapoles âges intérieurs sans cellule retenue, où elle l'interpole")))
CLAUSE_ETENDUE_QX_POSITIONNEMENT <- paste(
  "; aux âges hors de l'étendue des âges retenus (etendue_ages), sauf aux états taux_table_nul et",
  "taux_table_egal_un (q = q~ exactement), extrapolation de la relation ajustée : le statut ne vaut que sous",
  "l'hypothèse de forme de la méthode (avertissement positionnement_ages_sans_cellule_retenue), non vérifiable sur",
  "ces âges")

# Statuts (E2.20) des grandeurs de resultat$smr, resultat$table_positionnee
# et resultat$etendue_ages (spécification, § 5 ; #592), une ligne par (table, grandeur), dans l'ordre des
# colonnes ; chaque statut qui porte sur une loi se termine par la mention
# d'indépendance des unités (M278, #159). Formules sans attribution (M200).
# Un jeu par porteur de l'état de départ (jeux_par_etat_de(), R/brut.R ;
# #403, F403 (c)), lu par selon_etat_de() dans calculer_positionnement().
STATUTS_POSITIONNEMENT_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) {
  indep <- mention_independance("intervalle", etat_de = etat_de)
  exact <- paste("exact sous la loi supposée (O ~ Poisson(theta A), A fixe), couverture >= niveau (intervalle exact",
                 "conservatif) ; asymptotique sous le modèle de survie ; qgamma, approximation numérique ;")
  asym <- paste("asymptotique (O -> infini) : ln theta^ de loi normale, de variance 1/O (inverse de l'information de",
                "Fisher de ln theta, évaluée en theta^), z = Phi^-1(1 - alpha/2) ; exp, approximation numérique ;")
  image <- paste("par q = 1 - (1 - q~)^theta, fonction croissante de theta (transformation exacte) ; en double",
                 "précision, l'image vaut 1 dès que theta mu~ >= 54 ln 2 (environ 37,43) : état qx_arrondi_un, ordre des",
                 "bornes alors large ; même statut que l'intervalle de theta dont elle est l'image ; couverture simultanée de la table positionnée vraie (force theta mu~) à tous les âges",
                 "de la plage, sous l'hypothèse de forme ; ne couvre pas l'écart de forme ; log1p, expm1, approximation",
                 "numérique ;")
  l <- list(
    c("smr", "observes", "descriptif : O = somme de D sur les cellules retenues du segment (C+_s)"),
    c("smr", "attendus",
      "descriptif : A = somme sur C+_s de E^c mu~, mu~ = -ln(1 - q~) (arithmétique flottante ; log1p)"),
    c("smr", "smr",
      paste("résultat exact : theta^ = O / A en forme close (aucune optimisation numérique), maximum de",
            "vraisemblance de theta dans le modèle D_c ~ Poisson(theta A_c) indépendants ; vraisemblance de même",
            "forme sous le modèle de survie à force constante par cellule ; estimation de theta : son erreur",
            "d'estimation est décrite par les bornes, non par ce statut")),
    c("smr", "borne_inf_exacte", paste(exact, "G_O^-1(alpha/2) / A, G_k loi gamma de forme k ;", indep)),
    c("smr", "borne_sup_exacte", paste(exact, "G_(O+1)^-1(1 - alpha/2) / A ;", indep)),
    c("smr", "borne_inf_asymptotique", paste(asym, "theta^ exp(-z / sqrt(O)) ;", indep)),
    c("smr", "borne_sup_asymptotique", paste(asym, "theta^ exp(z / sqrt(O)) ;", indep)),
    c("table_positionnee", "qx_reference", "recopie de q~, valeur de la table de référence à l'âge x"),
    c("table_positionnee", "qx",
      paste("résultat exact : image de theta^ par q = 1 - (1 - q~)^theta, fonction croissante de theta",
            "(invariance du maximum de vraisemblance : maximum de vraisemblance de q dans le modèle de forme",
            "imposée, force theta mu~ constante sur [x, x+1)) ; estimation de q_x, erreur d'estimation décrite",
            "par les bornes ; -expm1(theta^ log1p(-q~)), approximation numérique ; vaut 1 par arrondi si theta^",
            "mu~ >= 54 ln 2 (état qx_arrondi_un)", CLAUSE_ETENDUE_QX_POSITIONNEMENT)),
    c("table_positionnee", "borne_inf_exacte", paste("image de la borne inférieure exacte de theta", image, indep)),
    c("table_positionnee", "borne_sup_exacte", paste("image de la borne supérieure exacte de theta", image, indep)),
    c("table_positionnee", "borne_inf_asymptotique",
      paste("image de la borne inférieure asymptotique de theta", image, indep)),
    c("table_positionnee", "borne_sup_asymptotique",
      paste("image de la borne supérieure asymptotique de theta", image, indep)))
  l <- c(l, STATUTS_ETENDUE_AGES_POSITIONNEMENT)
  texte_moteur(data.frame(table = vapply(l, `[`, "", 1L), grandeur = vapply(l, `[`, "", 2L),
                          statut = vapply(l, `[`, "", 3L), stringsAsFactors = FALSE))
})

# Statuts propres à une pondération par les montants (#632 ; textes d'actuary du
# 24/12/2026 ; ADR 0027, annotation du même jour, (d)), par grandeur ; bornes_* :
# texte commun aux deux bornes. Aucun mot de la transition, aucun chiffre de
# simulation.
STATUTS_SMR_PONDERE <- texte_moteur(c(
  statuts_sommes_montants("des cellules retenues du segment"),
  attendus_ponderes = "descriptif : A^w = somme sur les cellules retenues de E^w mu~, mu~ = -ln(1 - q~) (log1p)",
  smr = paste("estimateur des moments (équation d'estimation) : theta^w = D^w / A^w ; convergent pour le rapport des",
              "montants d'événements espérés à ceux qu'attend la table de référence sur les mêmes montants exposés ; ce",
              "n'est pas un maximum de vraisemblance"),
  bornes_fay_feuer = paste(REGIME_MONTANTS, ": quantiles gamma de mêmes moyenne et variance estimées, borne supérieure",
                           "augmentée du plus grand montant, divisés par A^w ;", HORS_REGIME_FF, INDEP_MONTANTS),
  bornes_asymptotiques = paste(REGIME_MONTANTS, ": theta^w exp(-+ z sqrt(V) / D^w), normal sur l'échelle de ln theta ;",
                               HORS_REGIME_LN, INDEP_MONTANTS)))
STATUTS_TABLE_POSITIONNEE_PONDEREE <- local({
  image <- paste("image par q = 1 - (1 - q~)^theta, fonction croissante de theta : même couverture, même régime, mêmes",
                 "réserves ; sous l'hypothèse de forme (force proportionnelle à celle de la référence) ; ne couvre pas",
                 "l'écart de forme ;")
  texte_moteur(c(
    qx = paste("image de theta^w (etapes/positionnement/resultat/smr_pondere) par q = 1 - (1 - q~)^theta^w ; force de la",
               "référence multipliée par un facteur estimé en montants ; vaut 1 par arrondi si theta^w mu~ >= 54 ln 2",
               "(état qx_arrondi_un)", CLAUSE_ETENDUE_QX_POSITIONNEMENT),
    bornes_exactes = paste("non produites sous le rôle « montant » : ces colonnes portent un intervalle établi sur des",
                           "décomptes ; NA"),
    bornes_asymptotiques = paste("bornes log-normales de theta^w,", image, INDEP_MONTANTS),
    bornes_fay_feuer = paste("bornes de Fay-Feuer de theta^w,", image, INDEP_MONTANTS)))
})

# Table des statuts sous une pondération par les montants (#632) : lignes de
# `statuts` (jeu de la méthode smr), celles de smr_pondere après celles de smr,
# celles de table_positionnee remplacées, sauf qx_reference ; une ligne par
# colonne, dans l'ordre des colonnes. `par_tete` : montants d'une même tête
# sommés ; sinon, ajout de SANS_TETE aux bornes en montants des deux tables et
# aux trois grandeurs que la somme des carrés détermine.
statuts_positionnement_ponderes <- function(statuts, par_tete) {
  lignes <- function(table, grandeurs, textes, cles) {
    s <- unname(textes[cles])
    ajout <- ifelse(cles %in% c("bornes_fay_feuer", "bornes_asymptotiques"), "bornes", cles)
    k <- ajout %in% names(SANS_TETE)
    if (!par_tete) s[k] <- paste(s[k], texte_moteur(SANS_TETE)[ajout[k]])
    data.frame(table = table, grandeur = grandeurs, statut = s, stringsAsFactors = FALSE)
  }
  g_smr <- c("evenements", "evenements_ponderes", "attendus_ponderes", "somme_carres_montants", "montant_maximal", "smr",
             "borne_inf_fay_feuer", "borne_sup_fay_feuer", "borne_inf_asymptotique", "borne_sup_asymptotique",
             "concentration_montant", "deces_effectifs")
  g_table <- c("qx", "borne_inf_exacte", "borne_sup_exacte", "borne_inf_asymptotique", "borne_sup_asymptotique",
               "borne_inf_fay_feuer", "borne_sup_fay_feuer")
  cle <- function(g) sub("^borne_(inf|sup)_(asymptotique|exacte)$", "bornes_\\2s", sub("^borne_(inf|sup)_fay_feuer$",
                                                                                  "bornes_fay_feuer", g))
  reference <- statuts$table == "table_positionnee" & statuts$grandeur == "qx_reference"
  r <- rbind(statuts[statuts$table == "smr", ],
             lignes("smr_pondere", g_smr, STATUTS_SMR_PONDERE, cle(g_smr)),
             statuts[reference, ],
             lignes("table_positionnee", g_table, STATUTS_TABLE_POSITIONNEE_PONDEREE, cle(g_table)),
             statuts[!statuts$table %in% c("smr", "table_positionnee"), ])
  rownames(r) <- NULL
  r
}

# Statuts communs aux méthodes brass et glm_reference, posés une fois : X2 de
# resultat$ajustement et attendus positionnés de resultat$cellules ; cellule
# retenue d'attendu nul en double (#605 ; M1257, M1258 ; terme 0/0 posé à 0
# dans ajuster_poisson_lien(), #597, A1).
STATUT_KHI2_POSITIONNEMENT_AJUSTE <- paste(
  "descriptif : somme sur C+_s de (D - m^)^2 / m^ ; terme posé à 0 où D = 0 et m^ est nul en double",
  "(sous-dépassement)")
STATUT_ATTENDUS_POSITIONNES <- paste(
  "descriptif : E^c_c mu^_c, attendus de la table positionnée (0 si E^c = 0), lus par l'étape validation ; peut être",
  "nul en double à E^c > 0 et D = 0 (sous-dépassement), la cellule restant retenue")

# Statuts (E2.20) sous la méthode brass (#588 ; avis de forme (0'') de B65,
# G4), une ligne par (table, grandeur) restituée, dans l'ordre des colonnes
# de resultat$coefficients, resultat$covariance, resultat$ajustement,
# resultat$table_positionnee, des colonnes propres de resultat$cellules et
# de resultat$etendue_ages (#592) ; chaque statut qui porte sur une loi se
# termine par la mention d'indépendance des unités (M278). Formules sans
# attribution (M200). Un jeu par porteur de l'état de départ
# (jeux_par_etat_de(), R/brut.R).
STATUTS_POSITIONNEMENT_BRASS_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) {
  modele <- paste("modèle D_c ~ Poisson(E^c_c mu_c) indépendants sur les cellules retenues C+_s du segment, mu_c =",
                  "ln(1 + exp(alpha_s + beta_s logit q~_c))")
  solveur <- paste("algorithme de Fisher (scores) à demi-pas, puis, s'il échoue, second passage depuis le même",
                   "départ par l'algorithme de Newton-Raphson sur l'information observée (repli sur le pas de Fisher",
                   "là où le pas de Newton-Raphson n'est pas défini : information observée non finie ou non définie",
                   "positive, ou pas non fini ; colonne algorithme de ajustement) ; arrêt après une itération si (1)",
                   "|dev_(k+1) - dev_k| / (|dev_(k+1)| + 0,1) < EPSILON_DEVIANCE_POSITIONNEMENT (forme du critère",
                   "d'arrêt de glm.control) et (2) le décrément de Newton d' H d du pas complet d depuis l'itéré",
                   "précédent est fini et au plus seuil_decrement() (H = I, information de Fisher, sous l'algorithme",
                   "de Fisher ; H = J, information observée, au second passage, où seul un pas de Newton-Raphson peut",
                   "arrêter) ; à l'épuisement des demi-pas, arrêt au dernier itéré si (2) est rempli (convergence",
                   "numérique) ; toute convergence n'est retenue que si elle est confirmée au point rendu :",
                   "lambda^2 = U' J^-1 U (U score, J information observée en ce point) fini et au plus",
                   "seuil_decrement(), prédiction locale du second ordre de la baisse de déviance restante, non une",
                   "borne ; sinon l'algorithme poursuit sous les mêmes plafonds (arrêt candidat) ou le passage échoue,",
                   "motif demi_pas (convergence numérique) ; seuils et plafonds dans",
                   "etapes/positionnement/parametres/constantes, approximation numérique")
  asym <- paste("asymptotique (attendus -> infini) : inverse de l'information de Fisher attendue X'WX, W = E^c",
                "(dmu/deta)^2 / mu, évaluée en l'estimation (lien non canonique : information attendue, non",
                "observée, asymptotiquement équivalente à l'information observée ; choix de l'outil, celui des",
                "erreurs types de stats::glm) ; non gonflée par la dispersion phi^ ; chol2inv, approximation",
                "numérique ;")
  wald <- paste("asymptotique (attendus -> infini) : intervalle de Wald ponctuel de eta_x = alpha_s + beta_s logit",
                "q~_x, eta^_x -+ z se(eta^_x), se^2 = x' V x, x = (1, logit q~_x), V covariance asymptotique de",
                "(alpha^_s, beta^_s), z = Phi^-1(1 - alpha/2), image par q = expit(eta), fonction croissante",
                "(transformation exacte) ; à chaque âge séparément, sans couverture simultanée ; non gonflé par",
                "phi^ ; ne couvre pas l'écart de forme ; log1p, expm1, approximation numérique ; vaut 1 par arrondi au-delà",
                "de 54 ln 2 (environ 37,43), 0 en double précision en deçà de -745,13 environ, de valeur exacte",
                "positive inférieure à 1e-308 (états qx_arrondi_un, qx_arrondi_zero) ;")
  indep <- mention_independance("intervalle", etat_de = etat_de)
  l <- list(
    c("coefficients", "estimation",
      paste("maximum de vraisemblance de (alpha_s, beta_s) dans le", modele, "; existence : rang 2 du plan (1, logit",
            "q~) sur les cellules de C+_s à D > 0, condition suffisante, contrôlée ; unicité : concavité stricte de",
            "la log-vraisemblance, rang 2 du plan sur C+_s, contrôlé ; résultats exacts ;", solveur, "; estimation,",
            "son erreur d'estimation est décrite par l'erreur type")),
    c("coefficients", "erreur_type",
      paste(asym, "racine de l'élément diagonal ;",
            mention_independance("variance", "la variance de l'estimation", etat_de = etat_de))),
    c("covariance", "covariance",
      paste(asym, "élément hors diagonale ;",
            mention_independance("variance", "la covariance de l'estimation", etat_de = etat_de))),
    c("covariance", "correlation",
      paste("asymptotique : covariance divisée par le produit des erreurs types ; descriptif de la colinéarité",
            "de alpha^ et beta^, sans seuil ;", mention_independance("variance", "la covariance dont elle dérive",
                                                                    etat_de = etat_de),
            "; effet sur la corrélation nul sous un facteur de sur-dispersion commun aux cellules, de sens non",
            "établi en général")),
    c("ajustement", "observes", "descriptif : O = somme de D sur C+_s"),
    c("ajustement", "attendus",
      paste("descriptif : somme sur C+_s de m^_c = E^c_c mu^_c ; en général différente de O (lien non",
            "canonique : aucune équation du score n'impose somme m^ = somme D)")),
    c("ajustement", "log_vraisemblance",
      paste("descriptif : somme sur C+_s de ln P(D_c) sous la loi de Poisson d'espérance m^_c, constante",
            "comprise (dpois) ; comparable entre méthodes sur les mêmes cellules")),
    c("ajustement", "deviance",
      "descriptif : 2 somme sur C+_s de [D ln(D / m^) - (D - m^)], terme D ln(D / m^) nul si D = 0"),
    c("ajustement", "khi2_pearson", STATUT_KHI2_POSITIONNEMENT_AJUSTE),
    c("ajustement", "ddl", "descriptif : n_s - 2, n_s cellules retenues du segment, 2 paramètres estimés"),
    c("ajustement", "dispersion",
      paste("descriptif : phi^ = X2 / (n_s - 2), restituée sans gonfler les erreurs types ni les bornes ; NA si",
            "n_s = 2 (état dispersion_non_definie)")),
    c("ajustement", "iterations",
      "descriptif : nombre d'itérations du passage qui a convergé (colonne algorithme)"),
    c("ajustement", "demi_pas", "descriptif : nombre total de divisions du pas par deux du passage qui a convergé"),
    c("ajustement", "algorithme",
      paste("descriptif : passage qui a convergé, fisher (algorithme de Fisher) ou newton_observee (second passage,",
            "algorithme de Newton-Raphson sur l'information observée, après un échec de l'algorithme de Fisher) ;",
            "erreurs types et covariance tirées de l'information de Fisher attendue dans les deux cas ; dépend des",
            "arrondis (ordre des sommes, plateforme) quand l'algorithme de Fisher est à la limite de l'échec ;",
            "l'estimation n'en dépend qu'à la précision de convergence près")),
    c("table_positionnee", "qx_reference", "recopie de q~, valeur de la table de référence à l'âge x"),
    c("table_positionnee", "qx",
      paste("image de (alpha^_s, beta^_s) par q = expit(alpha + beta logit q~) (invariance du maximum de",
            "vraisemblance : maximum de vraisemblance de q dans le modèle de forme imposée, force mu constante",
            "sur [x, x+1)) ; estimation de q_x, erreur d'estimation décrite par les bornes asymptotiques ;", solveur,
            "; log1p, expm1 ; vaut 1 par arrondi si eta^ >= 54 ln 2, environ 37,43 (état qx_arrondi_un), 0 en double",
            "précision si eta^ < ln(2^-1075), environ -745,13, de valeur exacte positive inférieure",
            "à 1e-308 (état qx_arrondi_zero)", CLAUSE_ETENDUE_QX_POSITIONNEMENT)),
    c("table_positionnee", "borne_inf_exacte", "sans objet : aucune borne exacte sous la méthode brass ; NA"),
    c("table_positionnee", "borne_sup_exacte", "sans objet : aucune borne exacte sous la méthode brass ; NA"),
    c("table_positionnee", "borne_inf_asymptotique", paste("borne inférieure :", wald, indep)),
    c("table_positionnee", "borne_sup_asymptotique", paste("borne supérieure :", wald, indep)),
    c("cellules", "taux_positionne",
      paste("force de la table positionnée dans la cellule, mu^_c = ln(1 + exp(eta^_c)), image de l'estimation ;",
            "définie sur toute la grille de la plage ; log1p, exp, approximation numérique")),
    c("cellules", "attendus_positionnes",
      STATUT_ATTENDUS_POSITIONNES))
  l <- c(l, STATUTS_ETENDUE_AGES_POSITIONNEMENT)
  texte_moteur(data.frame(table = vapply(l, `[`, "", 1L), grandeur = vapply(l, `[`, "", 2L),
                          statut = vapply(l, `[`, "", 3L), stringsAsFactors = FALSE))
})

# Statuts (E2.20) sous la méthode glm_reference (#589 ; avis de forme (0'')
# de B65, G2, G4), une ligne par (table, grandeur) restituée, dans l'ordre
# des colonnes de resultat$coefficients, resultat$covariance,
# resultat$ajustement, resultat$colinearite, resultat$rapport_vraisemblance,
# resultat$table_positionnee, des colonnes propres de resultat$cellules et
# de resultat$etendue_ages (#592) ; chaque statut qui porte sur une loi se
# termine par la mention d'indépendance des unités (M278). Formules sans
# attribution (M200). Un jeu par porteur de l'état de départ
# (jeux_par_etat_de(), R/brut.R).
STATUTS_POSITIONNEMENT_GLM_REFERENCE_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) {
  modele <- paste("modèle D_c ~ Poisson(E^c_c mu_c) indépendants sur les cellules retenues C+_s du segment, ln mu_c =",
                  "beta0_s + beta1_s z_c + beta2_s x_c, z_c = ln mu~_c, x_c âge de la cellule (lien log, décalage ln",
                  "E^c)")
  solveur <- paste("algorithme de Fisher (scores) à demi-pas ; arrêt après une itération si (1)",
                   "|dev_(k+1) - dev_k| / (|dev_(k+1)| + 0,1) < EPSILON_DEVIANCE_POSITIONNEMENT (forme du critère",
                   "d'arrêt de glm.control) et (2) le décrément de Newton d' I d du pas complet d depuis l'itéré",
                   "précédent (I information de Fisher, égale à l'information observée J sous le lien log, canonique)",
                   "est fini et au plus seuil_decrement() ; à l'épuisement des demi-pas, arrêt au dernier itéré si (2)",
                   "est rempli (convergence numérique) ; toute convergence n'est retenue que si elle est confirmée au",
                   "point rendu : lambda^2 = U' I^-1 U (U score, I en ce point) fini et au plus seuil_decrement(),",
                   "prédiction locale du second ordre de la baisse de déviance restante, non une borne ; sinon",
                   "l'algorithme poursuit sous les mêmes plafonds (arrêt candidat) ou échoue, motif demi_pas",
                   "(convergence numérique) ; seuils et plafonds dans etapes/positionnement/parametres/constantes,",
                   "approximation numérique")
  asym <- paste("asymptotique (attendus -> infini) : inverse de l'information de Fisher X'WX, W = E^c mu (lien",
                "canonique : information attendue et observée égales), évaluée en l'estimation, calculée sur les",
                "colonnes z et x centrées et réduites sur C+_s puis ramenée à la paramétrisation (1, z, x) par le",
                "changement de variables linéaire ; non gonflée par la dispersion phi^ ; chol2inv, approximation",
                "numérique ;")
  wald <- paste("asymptotique (attendus -> infini) : intervalle de Wald ponctuel de eta_x = beta0_s + beta1_s z_x +",
                "beta2_s x, eta^_x -+ u se(eta^_x), se^2 = x' V x, x = (1, z_x, x), V covariance asymptotique de",
                "(beta0^_s, beta1^_s, beta2^_s), u = Phi^-1(1 - alpha/2), calculé sur les colonnes centrées et",
                "réduites ; image par q = 1 - exp(-e^eta), fonction croissante (transformation exacte) ; à chaque âge",
                "séparément, sans couverture simultanée ; non gonflé par phi^ ; ne couvre pas l'écart de forme ; exp,",
                "expm1, approximation numérique ; vaut 1 par arrondi dès e^eta >= 54 ln 2 (environ 37,43 ; eta >=",
                "3,6225 environ), 0 en double précision en deçà de eta = ln(2^-1075), environ -745,13 (e^eta arrondi",
                "à 0), de valeur exacte positive inférieure à 1e-308 (états qx_arrondi_un, qx_arrondi_zero) ;")
  indep <- mention_independance("intervalle", etat_de = etat_de)
  l <- list(
    c("coefficients", "estimation",
      paste("maximum de vraisemblance de (beta0_s, beta1_s, beta2_s) dans le", modele, "; existence : rang 3 du plan",
            "(1, z, x) sur les cellules de C+_s à D > 0, condition suffisante, contrôlée ; unicité : concavité",
            "stricte de la log-vraisemblance (lien canonique), rang 3 du plan sur C+_s, contrôlé ; résultats exacts ;",
            solveur, "; départ (ln theta^_s, 1, 0), solution de la méthode smr sur les mêmes cellules ; colonnes z",
            "et x centrées et réduites en interne, coefficients restitués dans la paramétrisation (1, z, x) ;",
            "estimation, son erreur d'estimation est décrite par l'erreur type ; colinéarité de z et x décrite par",
            "resultat/colinearite, sans seuil")),
    c("coefficients", "erreur_type",
      paste(asym, "racine de l'élément diagonal ;",
            mention_independance("variance", "la variance de l'estimation", etat_de = etat_de))),
    c("covariance", "covariance",
      paste(asym, "élément hors diagonale ;",
            mention_independance("variance", "la covariance de l'estimation", etat_de = etat_de))),
    c("covariance", "correlation",
      paste("asymptotique : covariance divisée par le produit des erreurs types ; descriptif de la colinéarité",
            "des estimations, sans seuil ;", mention_independance("variance", "la covariance dont elle dérive",
                                                                  etat_de = etat_de),
            "; effet sur la corrélation nul sous un facteur de sur-dispersion commun aux cellules, de sens non",
            "établi en général")),
    c("ajustement", "observes", "descriptif : O = somme de D sur C+_s"),
    c("ajustement", "attendus",
      paste("somme sur C+_s de m^_c = E^c_c mu^_c ; égale à O par l'équation du score de beta0 (lien canonique,",
            "constante dans le plan) : résultat exact au maximum de vraisemblance, à la convergence de",
            "l'algorithme près (arithmétique flottante)")),
    c("ajustement", "log_vraisemblance",
      paste("descriptif : somme sur C+_s de ln P(D_c) sous la loi de Poisson d'espérance m^_c, constante",
            "comprise (dpois) ; comparable entre méthodes sur les mêmes cellules")),
    c("ajustement", "deviance",
      "descriptif : 2 somme sur C+_s de [D ln(D / m^) - (D - m^)], terme D ln(D / m^) nul si D = 0"),
    c("ajustement", "khi2_pearson", STATUT_KHI2_POSITIONNEMENT_AJUSTE),
    c("ajustement", "ddl", "descriptif : n_s - 3, n_s cellules retenues du segment, 3 paramètres estimés"),
    c("ajustement", "dispersion",
      paste("descriptif : phi^ = X2 / (n_s - 3), restituée sans gonfler les erreurs types ni les bornes ; NA si",
            "n_s = 3 (état dispersion_non_definie)")),
    c("ajustement", "iterations", "descriptif : nombre d'itérations de l'algorithme de Fisher"),
    c("ajustement", "demi_pas", "descriptif : nombre total de divisions du pas par deux"),
    c("ajustement", "algorithme",
      paste("descriptif : fisher (algorithme de Fisher ; lien canonique : information observée et attendue",
            "égales, aucun second passage)")),
    c("colinearite", "conditionnement",
      paste("descriptif, sans seuil ni verdict : rapport de la plus grande à la plus petite valeur singulière de",
            "la matrice W^1/2 X, X = (1, z, x) sur C+_s, W = m^ (poids de Fisher en l'estimation), chaque colonne",
            "ramenée à la norme euclidienne 1, colonnes non centrées : il décrit la quasi-dépendance des trois",
            "colonnes, constante comprise, dans la paramétrisation (1, z, x) des coefficients restitués, et dépend",
            "de l'origine de l'âge et du niveau de la référence (z + c sous mu~ multiplié par e^c) ; la colinéarité de",
            "z et x seule est décrite par vif_z_x ; svd, approximation numérique")),
    c("colinearite", "vif_z_x",
      paste("descriptif, sans seuil ni verdict : facteur d'inflation de la variance 1 / (1 - r^2), r corrélation",
            "de z et x pondérée par W = m^ sur C+_s (coefficient de détermination de la régression pondérée de z",
            "sur (1, x)) ; égal à 1 / (1 - rho^2), rho = correlation_beta1_beta2 = -r (identité exacte, même W) :",
            "inflation des variances asymptotiques de beta1^ et beta2^ due à la colinéarité ; invariant par",
            "translation et changement d'échelle de z et x")),
    c("colinearite", "correlation_beta1_beta2",
      paste("asymptotique : corrélation de beta1^ et beta2^, même valeur que dans resultat/covariance ; sans seuil",
            "ni verdict ;", mention_independance("variance", "la covariance dont elle dérive", etat_de = etat_de))),
    c("rapport_vraisemblance", "log_vraisemblance_smr",
      paste("descriptif : l^_1, somme sur C+_s de ln P(D_c) sous la loi de Poisson d'espérance theta^_s A_c,",
            "theta^_s = O_s / A_s, A_c = E^c_c mu~_c (méthode smr sur les mêmes cellules : sous-modèle exact beta1 =",
            "1, beta2 = 0), constante comprise (dpois)")),
    c("rapport_vraisemblance", "log_vraisemblance_glm_reference",
      "descriptif : l^_3, recopie de la colonne log_vraisemblance de resultat/ajustement"),
    c("rapport_vraisemblance", "statistique",
      paste("descriptif : 2 (l^_3 - l^_1) ; positive ou nulle en arithmétique exacte (sous-modèle exact, solveur",
            "parti de sa solution, déviance non croissante), à l'arithmétique flottante près")),
    c("rapport_vraisemblance", "ddl", "descriptif : 2, différence des nombres de paramètres estimés (3 - 1)"),
    c("rapport_vraisemblance", "p_asymptotique",
      paste("asymptotique (attendus -> infini) : queue supérieure de la loi du khi-deux à 2 degrés de liberté,",
            "sous l'hypothèse que le sous-modèle de la méthode smr (beta1 = 1, beta2 = 0) est vrai ; sans verdict",
            "ni seuil ; niveau réel à exposition finie non établi ;", mention_independance("tests", etat_de = etat_de))),
    c("table_positionnee", "qx_reference", "recopie de q~, valeur de la table de référence à l'âge x"),
    c("table_positionnee", "qx",
      paste("image de (beta0^_s, beta1^_s, beta2^_s) par q = 1 - exp(-exp(beta0 + beta1 z_x + beta2 x)) (invariance",
            "du maximum de vraisemblance : maximum de vraisemblance de q dans le modèle de forme imposée, force mu",
            "constante sur [x, x+1)) ; estimation de q_x, erreur d'estimation décrite par les bornes asymptotiques ;",
            solveur, "; exp, expm1 ; vaut 1 par arrondi si e^eta^ >= 54 ln 2, environ 37,43 (état qx_arrondi_un),",
            "0 en double précision si eta^ < ln(2^-1075), environ -745,13, de valeur exacte positive inférieure à",
            "1e-308 (état qx_arrondi_zero)", CLAUSE_ETENDUE_QX_POSITIONNEMENT)),
    c("table_positionnee", "borne_inf_exacte", "sans objet : aucune borne exacte sous la méthode glm_reference ; NA"),
    c("table_positionnee", "borne_sup_exacte", "sans objet : aucune borne exacte sous la méthode glm_reference ; NA"),
    c("table_positionnee", "borne_inf_asymptotique", paste("borne inférieure :", wald, indep)),
    c("table_positionnee", "borne_sup_asymptotique", paste("borne supérieure :", wald, indep)),
    c("cellules", "taux_positionne",
      paste("force de la table positionnée dans la cellule, mu^_c = exp(eta^_c), image de l'estimation ; définie",
            "sur toute la grille de la plage ; exp, approximation numérique")),
    c("cellules", "attendus_positionnes",
      STATUT_ATTENDUS_POSITIONNES))
  l <- c(l, STATUTS_ETENDUE_AGES_POSITIONNEMENT)
  texte_moteur(data.frame(table = vapply(l, `[`, "", 1L), grandeur = vapply(l, `[`, "", 2L),
                          statut = vapply(l, `[`, "", 3L), stringsAsFactors = FALSE))
})

# Contrôle les paramètres propres à l'étape `positionnement` (valeurs ; les
# noms sont contrôlés par valider_plan()), dans l'ordre du catalogue : methode
# (methode_invalide), table_reference (cle_table_invalide), plage_ages
# (plage_ages_invalide), niveau (niveau_invalide, même code que `brut`).
# Forme exacte (#23) ; un integer reçu pour plage_ages est refusé (M257).
# Appelée par valider_plan() seule (#82). Rend TRUE, invisible.
controler_parametres_positionnement <- function(methode, table_reference, plage_ages, niveau) {
  if (!chaine_unique(methode) || !(methode %in% METHODES_POSITIONNEMENT))
    refuser("positionnement", "methode_invalide",
            formuler(paste("La méthode de positionnement (methode) doit être une chaîne unique, sans attribut, prise",
                           "dans %s, sans défaut (E2.12)."),
                     liste_guillemets(METHODES_POSITIONNEMENT)),
            list(methode = methode))
  controler_cle_table(table_reference, "positionnement")
  controler_plage_ages(plage_ages, "positionnement")
  if (!niveau_admis(niveau))
    refuser("positionnement", "niveau_invalide",
            formuler(paste("Le niveau de confiance doit \u00eatre un nombre (double) unique, sans attribut, fini,",
                           "strictement sup\u00e9rieur \u00e0 0 et au plus \u00e9gal \u00e0 1 \u2212 2\u207b\u2075\u00b2",
                           "(0,9999999999999998) : entre cette valeur et 1, (1 + niveau)/2 s'arrondit \u00e0 1 en double pr\u00e9cision",
                           "et, dans certaines \u00e9tapes, une borne d'intervalle ne serait plus celle du niveau d\u00e9clar\u00e9.")),
            list(niveau = niveau))
  invisible(TRUE)
}

# Socle d'ajustement de Poisson à lien donné (#588 ; avis de forme (0'') de
# B65, G1, G4 ; F2) : maximum de vraisemblance de beta dans le modèle D_i ~
# Poisson(E_i mu_i) indépendants, mu_i = lien$inverse(eta_i), eta = X beta.
#   X : matrice du plan (double, n x p, n >= p) ; exposition : E_i > 0 ;
#   evenements : D_i entiers >= 0 ; lien : élément de LIENS_POSITIONNEMENT
#   (inverse, derivee, canonique ; derivee_seconde sous un lien non
#   canonique) ; depart : beta de départ (longueur p).
# Algorithme de Fisher (scores), sous forme de moindres carrés pondérés
# itérés : W = E (dmu/deta)^2 / mu, réponse de travail z = eta + (D / E -
# mu) / (dmu/deta), pas beta' = coefficients QR de (sqrt(W) X, sqrt(W) z)
# (qr() à TOLERANCE_RANG_POSITIONNEMENT, puis qr.coef() : calcul de
# qr.solve()) ; déviance dev = 2 somme [D ln(D / m) - (D - m)], m = E mu
# (terme D ln(D / m) nul si D = 0). Cellules neutralisées (#597, P8 ;
# spécification d'actuary-approfondi de B66, témoin n4) : une cellule à D =
# 0 dont le poids W, en double, est nul ou non défini (dmu/deta nulle ou
# sous-normale au carré, mu nulle : eta très négatif) reçoit le poids 0, la
# réponse de travail eta et un score nul, dans chaque itération,
# l'information et le score finaux (limites exactes de ses termes quand
# eta tend vers -infini) ; une cellule à D > 0 n'est jamais neutralisée.
# Demi-pas : tant que la déviance du pas n'est pas finie ou que sa hausse
# relative signée, hausse_relative() (R/outils.R ; (dev_n - dev) / (|dev_n|
# + 0,1), même mesure que le critère d'arrêt), est au moins
# EPSILON_DEVIANCE_POSITIONNEMENT, le pas est divisé par deux, au plus
# DEMI_PAS_MAX_POSITIONNEMENT fois (P0 de B65, décision du mainteneur du
# 17/12/2026 ; règle commune au lissage wh_poisson, #597, P1, M1087).
# Tout pas accepté a une hausse relative < EPSILON ; un pas accepté, complet
# comme raccourci, n'arrête l'algorithme que si sa variation est < EPSILON
# et si, en plus, le décrément de Newton du pas complet depuis l'itéré passe
# le seuil de la règle d'épuisement ci-dessous (decrement_sous_seuil(),
# R/outils.R), sinon l'algorithme poursuit (règle du lissage wh_poisson,
# lisser_poisson(), R/lissage.R ; #249, point 2 ; ADR 0017, point 9.5 ;
# #588, règle R2a d'actuary-approfondi ; #603 : contrôle étendu au pas
# complet, qui peut dépasser l'optimum et retomber sur une déviance voisine). Une hausse d'arrondi de la déviance près de
# l'optimum ne coupe donc plus le pas (stats::glm.fit, lui, ne coupe jamais
# sur une hausse) ; limite : ce bruit peut dépasser le seuil sur de très
# grandes bases, selon le jeu (constat de mesure d'actuary-approfondi sur un
# jeu de 60 cellules, rapporté : vers somme D ~ 1e9 par segment ; non
# reproduit par audit sur 20 cellules jusqu'à somme D ~ 2e9 ; #597, point
# 9) ; constat de mesure, non garantie générale (témoin T2 de
# tests/unitaires/test_positionnement_brass.R, bloc B, et grandes bases
# mesurées hors dépôt par actuary-approfondi ; plateforme de ces mesures,
# non consignée dans les commits, rapportée par la réserve
# d'actuary-approfondi sur 118c906 (#597, point 10) : R 4.3.3, hôte de la
# session, hors plateforme de référence) : les coupes dues à ce bruit près
# de l'optimum s'y sont terminées en convergence, le décrément de Newton y
# étant voisin de l'excès de déviance, très inférieur au seuil ; la règle
# d'épuisement s'applique sinon. À l'épuisement des demi-pas (règle de
# l'outil, celle du lissage wh_poisson ; avis d'actuary-approfondi, Q4),
# arrêt au dernier itéré, pas refusé, si le décrément de Newton delta = d' H
# d (d pas complet depuis le dernier itéré, H matrice qui l'a donné au
# dernier itéré : I = X' W X, ou J ci-dessous) est fini et au plus
# seuil_decrement() (R/outils.R), EPSILON_DEVIANCE_POSITIONNEMENT (|dev| +
# 0,1) + .Machine$double.eps somme D (diminution non résoluble :
# convergence numérique ; #597, P1), sinon non-convergence, motif demi_pas.
# Le motif demi_pas couvre aussi un pas non défini (rang de sqrt(W) X
# inférieur à p, poids ou réponse de travail non finis hors des cellules
# neutralisées), une déviance de départ non finie et une information finale
# non finie ou non définie positive (chol() en échec ; garde défensive,
# #597, point 5). Arrêt : |dev - dev_prec| / (|dev| + 0,1) <
# EPSILON_DEVIANCE_POSITIONNEMENT après une itération (première condition
# propre au socle, forme de glm.fit ; M1110), et, que le pas de l'itération
# ait été raccourci ou non, décrément de Newton du pas complet depuis
# l'itéré précédent fini et au plus le seuil d'épuisement (#603) ; plafond
# ITERATIONS_MAX_POSITIONNEMENT itérations, motif plafond.
# Confirmation au point rendu (#600 ; spécification (0'') de B67, (beta),
# M1109, M1111 à M1113 ; avis de forme, F2) : à toute convergence d'un
# passage (arrêt, point beta_{k+1} ; convergence numérique, dernier itéré),
# lambda^2 = U' H^-1 U au point rendu (U score, H = J information observée
# sous lien non canonique, H = I sous lien canonique, où J = I) doit être
# fini et au plus seuil_decrement() de la déviance du point
# (decrement_sous_seuil()) ; J ou I non finie ou non définie positive :
# non confirmée. Prédiction locale du second ordre du gain de déviance
# restant, sans garantie d'optimum global sous brass. Arrêt non confirmé :
# l'algorithme poursuit sous les mêmes plafonds et motifs ; convergence
# numérique non confirmée (le pas suivant serait le même) : échec, motif
# demi_pas (puis, sous brass, second passage).
# Second passage (#597, P9 ; avis de forme (0'') de B66, H2, Q4 ; précédent
# K2, ADR 0020) : sous un lien non canonique (lien$canonique FALSE, brass),
# si l'algorithme de Fisher échoue (plafond ou demi_pas), l'ajustement est
# repris depuis le même départ par l'algorithme de Newton-Raphson sur
# l'information observée J = X' diag(D (dmu/deta)^2 / mu^2 - (D / mu - E)
# d2mu/deta2) X (score X' (D - E mu) (dmu/deta) / mu ; cellules neutralisées
# : termes nuls), pas beta + J^-1 score par chol() ; à chaque itération où
# J n'est pas définie positive (chol() en échec) ou n'est pas finie, ou dont
# le pas n'est pas fini, le pas de Fisher est employé (repli). Mêmes
# constantes, mêmes demi-pas, même arrêt, mêmes motifs d'échec, à une
# condition près : l'arrêt (critère d'arrêt ou règle d'épuisement) n'est
# admis qu'à une itération dont le pas est un pas de Newton-Raphson (J
# définie positive à l'itéré ; précédent K2) ; après un pas de repli,
# l'algorithme poursuit, ou échoue (motif demi_pas) à l'épuisement des
# demi-pas (sans cette condition, sur le jeu pathologique à 14 âges, D =
# 1e7 pour E^c = 1,61, des pas de Fisher de repli à variation relative sous
# le seuil s'arrêtaient loin de l'optimum, sqrt(U' I^-1 U) = 19,8 ; mesure
# de la session de codage de (1c), 18/12/2026, avant l'écriture D (d1 /
# mu)^2 de J qui supprime ces replis sur ce jeu). Sous un
# lien canonique (glm_reference), J = I : aucun second passage. À la
# convergence (quel que soit le passage) : information de Fisher attendue I
# = X' W X en beta^, covariance asymptotique chol2inv(chol(I)), score X' (D
# - m) (dmu/deta) / mu, log-vraisemblance somme de ln dpois(D, m) (constante
# comprise), déviance, X2 de Pearson somme (D - m)^2 / m (terme posé à 0 où
# D = 0 et m = 0 en double, approximation numérique, #597, A1). Aucun refus :
# l'appelant refuse (positionnement_non_convergence). Rend list(convergence
# (logique), motif (NA, plafond ou demi_pas ; en cas d'échec, celui du
# dernier passage), iterations, demi_pas (nombre total de divisions du pas)
# du passage rendu, et, dès que l'algorithme de Fisher a échoué,
# motif_fisher (son motif ; égal à motif sans second passage) ; à la
# convergence, algorithme (fisher ou newton_observee), coefficients, eta,
# mu, attendus (m), information, covariance, score, log_vraisemblance,
# deviance, khi2_pearson).
ajuster_poisson_lien <- function(X, exposition, evenements, lien, depart) {
  if (!is.matrix(X) || !is.double(X) || nrow(X) != length(exposition) || length(evenements) != nrow(X) ||
      length(depart) != ncol(X) || nrow(X) < ncol(X) || !all(is.finite(X)) || !all(exposition > 0) ||
      !all(is.finite(exposition)) || !all(is.finite(evenements)) || any(evenements < 0) ||
      any(evenements != round(evenements)) || !all(is.finite(depart)) ||
      !is.list(lien) || !all(c("inverse", "derivee", "canonique") %in% names(lien)) ||
      !(isTRUE(lien$canonique) || (isFALSE(lien$canonique) && is.function(lien$derivee_seconde))))
    stop("ajuster_poisson_lien() : entrées hors du domaine du socle (erreur de programmation).", call. = FALSE)
  E <- as.numeric(exposition)
  D <- as.numeric(evenements)
  p <- ncol(X)
  deviance_de <- function(m) {
    t_ <- D * log(D / m)
    t_[D == 0] <- 0
    2 * sum(t_ - (D - m))
  }
  echec <- function(motif, k, j) list(convergence = FALSE, motif = motif, iterations = k, demi_pas = j)
  # Décrément de Newton du pas complet, matrice H à l'itéré beta ; seuil de
  # la règle d'épuisement (aussi celui de la règle d'arrêt, #603, et de la
  # confirmation au point rendu, #600).
  decrement_de <- function(complet, beta, H) {
    d_ <- complet - beta
    sum(d_ * drop(H %*% d_))
  }
  seuil_de <- function(dev) seuil_decrement(EPSILON_DEVIANCE_POSITIONNEMENT, dev, sum(D))
  # Dérivée, poids de Fisher et cellules neutralisées (D = 0, poids nul ou
  # non défini) au point eta.
  poids_de <- function(eta, mu) {
    d1 <- lien$derivee(eta)
    w <- E * d1^2 / mu
    nul <- (w == 0 | is.nan(w)) & D == 0
    w[nul] <- 0
    list(d1 = d1, w = w, nul = nul)
  }
  # Score par cellule (D - E mu) (dmu/deta) / mu (cellules neutralisées :
  # 0) et information observée J = X' diag(D (dmu/deta / mu)^2 - (D / mu -
  # E) d2mu/deta2) X (lien non canonique ; cellules neutralisées : termes
  # nuls) au point eta, écrits une seule fois : pas de Newton-Raphson du
  # second passage et confirmation au point rendu (#600 ; avis de forme
  # (0'') de B67, F2). D (d1 / mu)^2 et non D d1^2 / mu^2 : fini quand d1 et
  # mu sont tous deux sous-normaux ou nuls à D > 0 (eta très négatif ; d1^2
  # et mu^2 nuls donneraient 0 / 0 ; avis d'actuary-approfondi sur Q1 de
  # l'audit de (1c), témoin à 14 âges). Le poids de Fisher w garde sa forme
  # (références inchangées au bit près).
  score_de <- function(mu, pw) {
    u <- (D - E * mu) * pw$d1 / mu
    u[pw$nul] <- 0
    u
  }
  observee_de <- function(eta, mu, pw) {
    jo <- D * (pw$d1 / mu)^2 - (D / mu - E) * lien$derivee_seconde(eta)
    jo[pw$nul] <- 0
    crossprod(X, jo * X)
  }
  # Point rendu (#600 ; F2), évalué une fois : poids pw (ceux de l'itération
  # quand ils sont déjà calculés en eta), information de Fisher I = X' W X,
  # son facteur chol() (NULL si I n'est pas finie ou pas définie positive),
  # score U = X' u, et lambda^2 = U' H^-1 U = |R^-T U|^2, R = chol(H), H = J
  # sous lien non canonique, H = I sous lien canonique (J = I ; facteur
  # réutilisé) ; lambda^2 NA si H n'est pas finie, pas définie positive
  # (chol() en échec) ou si U n'est pas fini (convergence non confirmée,
  # M1111).
  point_de <- function(eta, mu, pw = poids_de(eta, mu)) {
    info <- crossprod(X, pw$w * X)
    facteur <- if (all(is.finite(info))) tryCatch(chol(info), error = function(e) NULL)
    U <- drop(crossprod(X, score_de(mu, pw)))
    R <- if (isTRUE(lien$canonique)) facteur else {
      H <- observee_de(eta, mu, pw)
      if (all(is.finite(H))) tryCatch(chol(H), error = function(e) NULL)
    }
    lambda2 <- if (!is.null(R) && all(is.finite(U))) sum(forwardsolve(t(R), U)^2) else NA_real_
    list(pw = pw, information = info, facteur = facteur, score = U, lambda2 = lambda2)
  }
  # Convergence confirmée au point pt de déviance dev (M1109) : lambda^2 fini
  # et au plus le seuil de la règle d'épuisement.
  confirmee <- function(pt, dev) decrement_sous_seuil(pt$lambda2, seuil_de(dev))
  # Un passage depuis depart : algorithme de Fisher (newton FALSE) ou de
  # Newton-Raphson sur l'information observée, repli sur le pas de Fisher
  # (newton TRUE).
  passe <- function(newton) {
    beta <- as.numeric(depart)
    eta <- drop(X %*% beta)
    mu <- lien$inverse(eta)
    dev <- deviance_de(E * mu)
    k <- 0L
    demi <- 0L
    if (!is.finite(dev)) return(echec("demi_pas", k, demi))
    repeat {
      if (k >= ITERATIONS_MAX_POSITIONNEMENT) return(echec("plafond", k, demi))
      pw <- poids_de(eta, mu)
      d1 <- pw$d1
      w <- pw$w
      z <- eta + (D / E - mu) / d1
      z[pw$nul] <- eta[pw$nul]
      rw <- sqrt(w)
      if (!all(is.finite(rw)) || !all(is.finite(z))) return(echec("demi_pas", k, demi))
      complet <- NULL
      # Pas de Newton-Raphson (J définie positive) : seul admis à l'arrêt du
      # second passage (précédent K2, ajuster_kannisto_k2(), R/fermeture.R).
      pas_newton <- FALSE
      if (newton) {
        u <- score_de(mu, pw)
        H <- observee_de(eta, mu, pw)
        R <- if (all(is.finite(H)) && all(is.finite(u))) tryCatch(chol(H), error = function(e) NULL)
        if (!is.null(R)) {
          pas <- backsolve(R, forwardsolve(t(R), drop(crossprod(X, u))))
          if (all(is.finite(pas))) {
            complet <- beta + pas
            pas_newton <- TRUE
          }
        }
      }
      if (is.null(complet)) {
        q <- qr(rw * X, tol = TOLERANCE_RANG_POSITIONNEMENT)
        if (q$rank < p) return(echec("demi_pas", k, demi))
        complet <- as.numeric(qr.coef(q, rw * z))
        H <- crossprod(X, w * X)
      }
      nouveau <- complet
      dev_n <- deviance_de(E * lien$inverse(drop(X %*% nouveau)))
      j <- 0L
      numerique <- FALSE
      while (!is.finite(dev_n) || hausse_relative(dev_n, dev) >= EPSILON_DEVIANCE_POSITIONNEMENT) {
        if (j >= DEMI_PAS_MAX_POSITIONNEMENT) {
          # Décrément de Newton du pas complet, matrice H au dernier itéré.
          if ((!newton || pas_newton) && decrement_sous_seuil(decrement_de(complet, beta, H), seuil_de(dev))) {
            numerique <- TRUE
            break
          }
          return(echec("demi_pas", k, demi + j))
        }
        nouveau <- (beta + nouveau) / 2
        dev_n <- deviance_de(E * lien$inverse(drop(X %*% nouveau)))
        j <- j + 1L
      }
      demi <- demi + j
      # Convergence numérique : arrêt au dernier itéré (pas refusé), si elle
      # est confirmée au point rendu (poids de l'itération réutilisés ; #600) ;
      # sinon, le pas suivant étant le même, échec, motif demi_pas.
      if (numerique) {
        pt <- point_de(eta, mu, pw)
        if (confirmee(pt, dev)) break
        return(echec("demi_pas", k, demi))
      }
      k <- k + 1L
      # L'arrêt demande aussi, après un pas complet comme après un pas
      # raccourci, un décrément de Newton du pas complet (depuis l'itéré
      # précédent) sous le seuil d'épuisement (#603).
      arret <- (!newton || pas_newton) && abs(hausse_relative(dev_n, dev)) < EPSILON_DEVIANCE_POSITIONNEMENT &&
        decrement_sous_seuil(decrement_de(complet, beta, H), seuil_de(dev))
      beta <- nouveau
      eta <- drop(X %*% beta)
      mu <- lien$inverse(eta)
      dev <- dev_n
      # Arrêt candidat : convergence confirmée au point rendu (#600), sinon
      # l'algorithme poursuit sous les plafonds (M1112, M1113).
      if (arret) {
        pt <- point_de(eta, mu)
        if (confirmee(pt, dev)) break
      }
    }
    # Grandeurs finales lues sur l'évaluation du point rendu (F2).
    m <- E * mu
    info <- pt$information
    # Garde défensive (#597, point 5) : information finale non finie ou non
    # définie positive (chol() en échec), non atteinte par le moteur (rang
    # contrôlé à chaque itération), atteinte par le socle appelé directement ;
    # sous lien canonique, la confirmation exige déjà chol(I) réussi (garde
    # conservée : sous brass, I peut échouer quand J réussit ; F2).
    facteur <- pt$facteur
    if (is.null(facteur)) return(echec("demi_pas", k, demi))
    # X2 : cellule où m = 0 (eta < ln(2^-1075), sous-dépassement) et D = 0,
    # terme 0/0 posé à 0 : approximation numérique, le terme exact valant m
    # exact, positif, inférieur à E^c 2^-1075 ; 0 est le produit en double de
    # E^c par mu arrondi à 0, à au plus de l'ordre du plus petit sous-normal
    # du terme exact (#597, A1) ; les autres termes inchangés.
    t_ <- (D - m)^2 / m
    t_[D == 0 & m == 0] <- 0
    list(convergence = TRUE, motif = NA_character_, iterations = k, demi_pas = demi,
         algorithme = if (newton) "newton_observee" else "fisher", coefficients = beta, eta = eta, mu = mu,
         attendus = m, information = info, covariance = chol2inv(facteur), score = pt$score,
         log_vraisemblance = sum(stats::dpois(D, m, log = TRUE)), deviance = dev,
         khi2_pearson = sum(t_))
  }
  f <- passe(FALSE)
  if (isTRUE(f$convergence)) return(f)
  if (isTRUE(lien$canonique)) return(c(f, list(motif_fisher = f$motif)))
  c(passe(TRUE), list(motif_fisher = f$motif))
}

# Rang de la matrice du plan M (n x p, première colonne : constante 1) des
# méthodes brass et glm_reference (#597, P10 ; spécification
# d'actuary-approfondi de B66 ; avis de forme (0'') de B66, H4), en deux
# temps : (i) une colonne hors constante est nulle si la norme euclidienne
# de la colonne centrée (moyenne sur les n lignes) est au plus
# TOLERANCE_RANG_POSITIONNEMENT fois sa norme brute (colonne constante,
# donc colinéaire à la constante, aux arrondis près) ; (ii) qr() à
# TOLERANCE_RANG_POSITIONNEMENT sur la constante et les colonnes centrées et
# normées (colonnes nulles mises à 0). Rang invariant par changement
# d'échelle de chaque colonne (unité de ln mu~) ; invariance par translation
# (origine de l'âge) tant que la norme centrée de chaque colonne dépasse
# TOLERANCE_RANG_POSITIONNEMENT fois sa norme brute (âges 60 à 90 : rang 3
# mesuré jusqu'à un décalage de 1e6, 2 à 1e8), alors que le rang de M brute
# dépend de l'origine dès les translations usuelles.
# Rend un integer ; 0 si n = 0.
rang_plan_positionnement <- function(M) {
  if (!nrow(M)) return(0L)
  B <- M[, -1L, drop = FALSE]
  C <- sweep(B, 2L, colMeans(B))
  norme_c <- sqrt(colSums(C^2))
  nulle <- norme_c <= TOLERANCE_RANG_POSITIONNEMENT * sqrt(colSums(B^2))
  C[, nulle] <- 0
  C <- sweep(C, 2L, ifelse(nulle, 1, norme_c), "/")
  qr(cbind(1, C), tol = TOLERANCE_RANG_POSITIONNEMENT)$rank
}

# Départ du solveur sous brass (G4) : (alpha, beta) = (0, 1), la référence
# elle-même (eta = logit q~, mu = mu~). Restitué dans
# etapes/positionnement/parametres/depart.
DEPART_BRASS_POSITIONNEMENT <- c(alpha = 0, beta = 1)

# Ajustement de la méthode glm_reference sur les cellules retenues d'un
# segment (#589 ; avis de forme (0'') de B65, G4) : plan (1, z, x), z = ln
# mu~, x âge ; pour le socle, colonnes z et x centrées et réduites (moyenne
# c et écart type s, stats::sd, sur ces cellules ; s > 0 sous le rang 3
# contrôlé par l'appelant), départ (ln theta, 1, 0) de la paramétrisation de
# la note (theta = O_s / A_s, solution de la méthode smr), soit (ln theta +
# c_z, s_z, 0) dans ces coordonnées ; à la convergence, coefficients et
# covariance ramenés à la paramétrisation (1, z, x) : beta = T b, V = T V* T',
# T = [1, -c_z / s_z, -c_x / s_x ; 0, 1 / s_z, 0 ; 0, 0, 1 / s_x]. Rend
# l'ajustement du socle (eta, mu, attendus, vraisemblance, déviance, X2,
# inchangés par le changement de variables ; information et score restent
# dans les coordonnées internes), coefficients et covariance ainsi ramenés,
# plus coefficients_internes, covariance_interne, centre (c_z, c_x) et
# echelle (s_z, s_x) ; un échec du socle est rendu tel quel.
ajuster_glm_reference <- function(z, x, exposition, evenements, theta) {
  x <- as.numeric(x)
  centre <- c(mean(z), mean(x))
  echelle <- c(stats::sd(z), stats::sd(x))
  X <- cbind(1, (z - centre[1L]) / echelle[1L], (x - centre[2L]) / echelle[2L])
  f <- ajuster_poisson_lien(X, exposition, evenements, LIENS_POSITIONNEMENT$glm_reference,
                            c(log(theta) + centre[1L], echelle[1L], 0))
  if (!isTRUE(f$convergence)) return(f)
  T_ <- rbind(c(1, -centre[1L] / echelle[1L], -centre[2L] / echelle[2L]), c(0, 1 / echelle[1L], 0),
              c(0, 0, 1 / echelle[2L]))
  f$coefficients_internes <- f$coefficients
  f$covariance_interne <- f$covariance
  f$coefficients <- drop(T_ %*% f$coefficients)
  f$covariance <- T_ %*% f$covariance %*% t(T_)
  f$centre <- centre
  f$echelle <- echelle
  f
}

# Départ du solveur sous glm_reference (G4), restitué dans
# etapes/positionnement/parametres/depart : clés des segments, beta0 = ln(O_s
# / A_s) (theta^_s de la méthode smr), beta1 = 1, beta2 = 0.
depart_glm_reference <- function(segs, O, A) {
  d <- segs
  d$beta0 <- log(O / A)
  d$beta1 <- rep(1, length(O))
  d$beta2 <- rep(0, length(O))
  d
}

# Plan centré et réduit de la méthode glm_reference aux valeurs (z, x), sur
# les centre et échelle d'un ajustement f (ajuster_glm_reference()).
plan_glm_reference <- function(z, x, f)
  cbind(1, (z - f$centre[1L]) / f$echelle[1L], (as.numeric(x) - f$centre[2L]) / f$echelle[2L])

# Tables de resultat des méthodes ajustées (G2) à partir des ajustements
# convergés `fits` (ajuster_poisson_lien(), un par segment, dans l'ordre de
# `segs`, clés des segments) ; noms : noms des p paramètres ; retenues :
# nombre de cellules retenues par segment ; O : décès observés par segment
# (double). Rend list(coefficients (clés, parametre, estimation,
# erreur_type ; p lignes par segment), covariance (clés, parametre_1,
# parametre_2, covariance, correlation ; une ligne par couple de paramètres
# distincts, dans l'ordre de la matrice), ajustement (clés,
# cellules_retenues, observes (integer), attendus, log_vraisemblance,
# deviance, khi2_pearson, ddl (integer, n_s - p), dispersion (X2 / ddl, NA si
# ddl = 0), iterations, demi_pas, algorithme (fisher ou newton_observee ;
# #597, P9), etat (produite ou dispersion_non_definie))).
tables_ajustement <- function(fits, segs, noms, retenues, O) {
  n_seg <- length(fits)
  p <- length(noms)
  idx <- rep(seq_len(n_seg), each = p)
  co <- segs[idx, , drop = FALSE]
  rownames(co) <- NULL
  co$parametre <- rep(noms, times = n_seg)
  co$estimation <- unlist(lapply(fits, `[[`, "coefficients"), use.names = FALSE)
  co$erreur_type <- unlist(lapply(fits, function(f) sqrt(diag(f$covariance))), use.names = FALSE)
  couples <- which(upper.tri(diag(p)), arr.ind = TRUE)
  couples <- couples[order(couples[, 1L], couples[, 2L]), , drop = FALSE]
  cv <- segs[rep(seq_len(n_seg), each = nrow(couples)), , drop = FALSE]
  rownames(cv) <- NULL
  cv$parametre_1 <- rep(noms[couples[, 1L]], times = n_seg)
  cv$parametre_2 <- rep(noms[couples[, 2L]], times = n_seg)
  cv$covariance <- unlist(lapply(fits, function(f) f$covariance[couples]), use.names = FALSE)
  cv$correlation <- unlist(lapply(fits, function(f)
    f$covariance[couples] / sqrt(diag(f$covariance)[couples[, 1L]] * diag(f$covariance)[couples[, 2L]])),
    use.names = FALSE)
  aj <- segs
  aj$cellules_retenues <- as.integer(retenues)
  aj$observes <- denombrement_entier(O, "positionnement", "observes")  # integer (#199)
  aj$attendus <- vapply(fits, function(f) sum(f$attendus), 0, USE.NAMES = FALSE)
  aj$log_vraisemblance <- vapply(fits, `[[`, 0, "log_vraisemblance", USE.NAMES = FALSE)
  aj$deviance <- vapply(fits, `[[`, 0, "deviance", USE.NAMES = FALSE)
  aj$khi2_pearson <- vapply(fits, `[[`, 0, "khi2_pearson", USE.NAMES = FALSE)
  aj$ddl <- as.integer(retenues) - as.integer(p)
  aj$dispersion <- ifelse(aj$ddl > 0L, aj$khi2_pearson / pmax(aj$ddl, 1L), NA_real_)
  aj$iterations <- vapply(fits, `[[`, 0L, "iterations", USE.NAMES = FALSE)
  aj$demi_pas <- vapply(fits, `[[`, 0L, "demi_pas", USE.NAMES = FALSE)
  aj$algorithme <- vapply(fits, `[[`, "", "algorithme", USE.NAMES = FALSE)
  aj$etat <- ifelse(aj$ddl > 0L, "produite", "dispersion_non_definie")
  list(coefficients = co, covariance = cv, ajustement = aj)
}

# Grandeurs pondérées par les montants de chaque cellule de la grille des étapes
# `positionnement` et `validation` (table cellules_montants ; #632, #633).
#   exposition, segmentation, par_annee, plage_ages : comme grille_plage() ;
#   cellules          : grille appariée (apparier_table()$cellules), mêmes
#                       lignes, même ordre ; taux_table, etat : mu~ et état de
#                       chaque cellule (attendus_cellules()).
# Colonnes de l'exposition recopiées, 0 pour une cellule sans ligne ;
# attendus_ponderes : E^w mu~, 0 si E^w = 0. Rend list(cellules,
# evenements_ponderes_hors_plage (D^w des lignes hors de la plage d'âges)).
former_cellules_montants <- function(exposition, segmentation, par_annee, plage_ages, cellules, taux_table, etat) {
  ligne <- grille_plage(exposition, segmentation, par_annee, plage_ages)$ligne
  lire <- function(colonne) {
    v <- numeric(nrow(cellules))
    v[!is.na(ligne)] <- exposition[[colonne]][ligne[!is.na(ligne)]]
    v
  }
  cm <- cellules[c(segmentation, "age", if (isTRUE(par_annee)) "annee", "evenements")]
  cm$evenements_ponderes <- lire("evenements_ponderes")
  cm$exposition_centrale_ponderee <- lire("exposition_centrale_ponderee")
  cm$attendus_ponderes <- numeric(nrow(cellules))
  e_w <- cm$exposition_centrale_ponderee > 0
  cm$attendus_ponderes[e_w] <- cm$exposition_centrale_ponderee[e_w] * taux_table[e_w]
  cm$somme_carres_montants <- lire("somme_carres_montants")
  cm$montant_maximal <- lire("montant_maximal")
  cm$etat <- etat
  list(cellules = cm,
       evenements_ponderes_hors_plage =
         sum(exposition$evenements_ponderes[!(seq_len(nrow(exposition)) %in% ligne)]))
}

# Fonction d'étape `positionnement` (#167), méthodes `smr`, `brass` (#588)
# et `glm_reference` (#589) (avis de forme (0'') de B65, G1 à G4).
#   exposition       : table de l'étape `exposition` (cellules) ; segments
#                      dans l'ordre de l'exposition reçue, ordonnée par
#                      l'étape exposition (précondition ; #592, Q3) ;
#   segmentation, par_annee, convention : segmentation du plan, par_annee et
#                      convention retenue de l'étape `exposition` ;
#   table            : objet table_reference de la clé citée (argument
#                      tables_reference de construire_table()) ;
#   methode, table_reference, plage_ages, niveau : paramètres de l'étape ;
#   etat_de          : obligatoire, sans défaut, contrôlé à l'entrée : porteur de l'état de départ
#                      (p$transition$etat_de, passé par construire_table() ;
#                      #403, F403 (d)), qui choisit le jeu de statuts ;
#   recette          : recette validée (deduire_recette()), dont sont lues les
#                      propriétés ponderation_montants et montants_par_tete
#                      (ADR 0027, point 2.2 ; #632) ; NULL (appel direct) : sans
#                      pondération. Son désaccord avec la présence des colonnes
#                      pondérées de `exposition` est une erreur de
#                      programmation.
# Sous une pondération par les montants (méthode smr seule, les autres étant
# refusées avant toute étape, ADMISSION_PONDERATION) : resultat porte en plus,
# après smr, inchangé, smr_pondere (theta^w = D^w / A^w par segment, deux
# intervalles asymptotiques) et cellules_montants (grandeurs pondérées de chaque
# cellule de la grille) ; table_positionnee est l'image de theta^w, bornes
# exactes NA, bornes de Fay-Feuer avant etat ; diagnostics porte trois totaux de
# montants. Le refus positionnement_sans_deces est alors en montants, et le
# refus ponderation_hors_plage (controler_sommes_montants(),
# controler_rapports_montants()) suit les deux refus de segment.
# Aucun contrôle de paramètre (#82) : construire_table() a validé le plan
# (valider_plan()), la table (contrôle 1.3) et les entrées
# (controler_entrees_validation(), étape positionnement) une fois, dans
# controler_entrees(). Refus en cours d'étape, dans l'ordre :
# cellule_sans_valeur_table, taux_table_egal_un, attendus_hors_plage (#360)
# (apparier_table(), attendus_cellules()) ; sous brass et glm_reference
# seulement, taux_table_hors_domaine (q~ = 0 ou 1 sur une cellule de la
# grille de la plage, exposée ou non : logit q~ ou ln mu~ non fini) ;
# positionnement_sans_attendu (A_s = 0 : aucune cellule retenue), puis
# positionnement_sans_deces (O_s = 0 : theta = 0 donnerait une table à
# mortalité nulle ; sous brass et glm_reference, maximum de vraisemblance
# inexistant) (M289, Q2) ; sous brass et glm_reference seulement,
# positionnement_non_identifiable (rang QR de la matrice du plan, (1, logit
# q~) sous brass, (1, ln mu~, x) sous glm_reference, sur C+_s, colonnes
# centrées et normées (rang_plan_positionnement()), inférieur à p =
# parametres_estimes),
# positionnement_existence_non_etablie (même rang sur les cellules de C+_s
# à D > 0), positionnement_non_convergence (ajuster_poisson_lien() ;
# details$motif, plafond ou demi_pas, un par segment cité, celui du second
# passage sous brass ; details$motif_fisher, celui de l'algorithme de
# Fisher, égal à details$motif sous glm_reference ; #597, P9) ; chacun citant
# tous les segments en défaut. Rend list(parametres, resultat, diagnostics,
# avertissements) ; resultat : (cellules, smr, table_positionnee) sous smr,
# (cellules, coefficients, covariance, ajustement, table_positionnee) sous
# brass, (cellules, coefficients, covariance, ajustement, colinearite,
# rapport_vraisemblance, table_positionnee) sous glm_reference, suivis de
# etendue_ages sous les trois méthodes (#592), cellules
# portant sous ces deux méthodes taux_positionne (mu^_c, toute la grille)
# et attendus_positionnes (E^c mu^_c), lues par l'étape validation (G3).
# Aucune copie de la table de référence (ADR 0015, point 5) :
# table_positionnee est un data.frame nu (ADR 0015, point 5.2 ; F7), une
# ligne par segment x âge de la plage, même sous par_annee (q~ ne dépend pas
# de l'année), mêmes colonnes sous les trois méthodes (bornes exactes NA
# sous brass et glm_reference, F4).
calculer_positionnement <- function(exposition, segmentation, par_annee, convention, table, table_reference, methode,
                                    plage_ages, niveau, etat_de, recette = NULL) {
  if (missing(etat_de))
    stop("calculer_positionnement() : etat_de absent (erreur de programmation).", call. = FALSE)
  if (!etat_de_mention_admis(etat_de))
    stop(paste("calculer_positionnement() : etat_de hors de la forme admise (character de longueur 1 sans attribut,",
               "valeur de ETATS_DE_MENTION) (erreur de programmation)."), call. = FALSE)
  manquantes <- setdiff(c(segmentation, "age", if (isTRUE(par_annee)) "annee", "evenements", "exposition_centrale"),
                        names(exposition))
  if (length(manquantes))
    stop(sprintf("calculer_positionnement() : colonne(s) %s absente(s) de la table d'exposition (erreur de programmation).",
                 paste(manquantes, collapse = ", ")), call. = FALSE)
  smr_m <- switch(if (is.character(methode) && length(methode) == 1L && !is.na(methode)) methode else "",
                  smr = TRUE, brass = FALSE, glm_reference = FALSE,
                  stop("calculer_positionnement() : méthode non mise en oeuvre (erreur de programmation).", call. = FALSE))
  glm_m <- identical(methode, "glm_reference")
  ponderee <- isTRUE(recette$ponderation_montants)
  if (ponderee != ("evenements_ponderes" %in% names(exposition)) || (ponderee && !smr_m))
    stop(paste("calculer_positionnement() : recette, méthode et colonnes pondérées de la table d'exposition",
               "incompatibles (erreur de programmation)."), call. = FALSE)
  ap <- apparier_table(exposition, segmentation, par_annee, table, plage_ages, table_reference, "positionnement")
  cel <- ap$cellules
  at <- attendus_cellules(cel$exposition_centrale, cel$evenements, cel$qx_table, table_reference, "positionnement")
  cel$taux_table <- at$taux_table
  cel$attendus <- at$attendus
  cel$etat <- at$etat
  # Sous brass, logit q~ doit être fini sur toute la grille de la plage
  # (cellules exposées ou non : la table positionnée est produite à chaque
  # âge de la plage) ; sous glm_reference, z = ln mu~ = ln(-ln(1 - q~)),
  # fini pour les mêmes q~ (#589).
  if (!smr_m) {
    hors_dom <- cel$qx_table == 0 | cel$qx_table == 1
    if (any(hors_dom))
      refuser("positionnement", "taux_table_hors_domaine",
              if (glm_m)
                formuler(paste("Positionnement (méthode glm_reference) : %d cellule(s) de la plage où la table de clé",
                               "« %s » donne q_x = 0 ou q_x = 1 (âge(s) %s) : ln mu~ = ln(-ln(1 - q~)) n'est pas fini,",
                               "le modèle de Poisson avec référence ne s'applique pas ; le positionnement est refusé."),
                         sum(hors_dom), citer(table_reference),
                         liste_guillemets(as.character(sort(unique(cel$age[hors_dom])))))
              else
                formuler(paste("Positionnement (méthode brass) : %d cellule(s) de la plage où la table de clé « %s »",
                               "donne q_x = 0 ou q_x = 1 (âge(s) %s) : logit q~ n'est pas fini, le modèle relationnel",
                               "de Brass ne s'applique pas ; le positionnement est refusé."),
                         sum(hors_dom), citer(table_reference),
                         liste_guillemets(as.character(sort(unique(cel$age[hors_dom]))))),
              list(cle = table_reference, cellules = sum(hors_dom), ages = sort(unique(cel$age[hors_dom]))))
  }
  ret <- at$etat == "retenue"
  g <- ap$segment
  n_seg <- if (length(g)) max(g) else 0L
  # O_s et A_s : sommes sur C+_s, dans l'ordre de la grille (âge, année).
  par_segment <- split(which(ret), factor(g[ret], levels = seq_len(n_seg)))
  O <- vapply(par_segment, function(i) sum(as.numeric(cel$evenements[i])), 0, USE.NAMES = FALSE)
  A <- vapply(par_segment, function(i) sum(at$attendus[i]), 0, USE.NAMES = FALSE)
  segs <- cel[!duplicated(g), segmentation, drop = FALSE]
  rownames(segs) <- NULL
  # Grandeurs pondérées de chaque cellule de la grille, 0 sans ligne
  # d'exposition, puis de chaque segment, sur les mêmes cellules retenues (#632).
  if (ponderee) {
    fm <- former_cellules_montants(exposition, segmentation, par_annee, plage_ages, cel, at$taux_table, at$etat)
    cm <- fm$cellules
    ag <- agreger_montants(cm, ifelse(ret, g, NA_integer_), n_seg)
  }
  sans_a <- which(!(A > 0))
  sans_o <- which(O == 0)
  # Segments cités dans un refus : clés et attendus, « ; » entre segments
  # (texte formé : aide de message, règles 2 et 4 de
  # tests/controles/messages_refus.R), commun aux refus qui suivent ;
  # attendus en nombres, ou en montants (A^w).
  segments_cites <- function(idx, en_montants = FALSE)
    paste(vapply(idx, function(i)
      formuler("%s (%s = %.17g)",
               if (length(segmentation)) paste(vapply(segmentation, function(v)
                 formuler("%s = « %s »", citer(v), citer(as.character(segs[[v]][i]))), ""),
                 collapse = ", ")
               else formuler("sans segmentation"), if (en_montants) "A^w" else "A",
               if (en_montants) ag$attendus_ponderes[i] else A[i]), ""), collapse = " ; ")
  # Aucune cellule dans la table d'exposition (période sans observation) :
  # aucun segment (avis d'actuary du 07/11/2026).
  if (!n_seg)
    refuser("positionnement", "positionnement_sans_attendu",
            if (smr_m)
              formuler(paste("Positionnement : la table d'exposition ne compte aucune cellule (aucune exposition sur la",
                             "période d'observation) : aucun segment à positionner sur la plage d'âges %d à %d. Le",
                             "facteur theta = O / A n'est pas défini : aucune table positionnée n'est produite."),
                       as.integer(plage_ages[1L]), as.integer(plage_ages[2L]))
            else if (glm_m)
              formuler(paste("Positionnement (méthode glm_reference) : la table d'exposition ne compte aucune cellule",
                             "(aucune exposition sur la période d'observation) : aucun segment à positionner sur la",
                             "plage d'âges %d à %d. beta0, beta1 et beta2 ne sont pas estimables : aucune table",
                             "positionnée n'est produite."),
                       as.integer(plage_ages[1L]), as.integer(plage_ages[2L]))
            else
              formuler(paste("Positionnement (méthode brass) : la table d'exposition ne compte aucune cellule (aucune",
                             "exposition sur la période d'observation) : aucun segment à positionner sur la plage",
                             "d'âges %d à %d. alpha et beta ne sont pas estimables : aucune table positionnée n'est",
                             "produite."),
                       as.integer(plage_ages[1L]), as.integer(plage_ages[2L])),
            list(cle = table_reference, plage_ages = plage_ages, segments = segs, attendus = numeric(0)))
  if (length(sans_a))
    refuser("positionnement", "positionnement_sans_attendu",
            if (smr_m)
              formuler(paste("Positionnement : %d segment(s) sans cellule retenue sur la plage d'âges %d à %d (aucune",
                             "cellule exposée où la table de clé « %s » donne q_x > 0 : attendus A = 0) : %s. Le facteur",
                             "theta = O / A n'est pas défini : aucune table positionnée n'est produite."),
                       length(sans_a), as.integer(plage_ages[1L]), as.integer(plage_ages[2L]), citer(table_reference),
                       segments_cites(sans_a))
            else if (glm_m)
              formuler(paste("Positionnement (méthode glm_reference) : %d segment(s) sans cellule retenue sur la plage",
                             "d'âges %d à %d (aucune cellule exposée, table de clé « %s » : attendus A = 0) : %s. beta0,",
                             "beta1 et beta2 ne sont pas estimables : aucune table positionnée n'est produite."),
                       length(sans_a), as.integer(plage_ages[1L]), as.integer(plage_ages[2L]), citer(table_reference),
                       segments_cites(sans_a))
            else
              formuler(paste("Positionnement (méthode brass) : %d segment(s) sans cellule retenue sur la plage d'âges",
                             "%d à %d (aucune cellule exposée, table de clé « %s » : attendus A = 0) : %s. alpha et",
                             "beta ne sont pas estimables : aucune table positionnée n'est produite."),
                       length(sans_a), as.integer(plage_ages[1L]), as.integer(plage_ages[2L]), citer(table_reference),
                       segments_cites(sans_a)),
            list(cle = table_reference, plage_ages = plage_ages, segments = segs[sans_a, , drop = FALSE],
                 attendus = A[sans_a]))
  if (length(sans_o))
    refuser("positionnement", "positionnement_sans_deces",
            if (ponderee)
              formuler(paste("Positionnement pondéré par les montants : %d segment(s) sans %s observé sur les cellules",
                             "retenues de la plage d'âges %d à %d : %s. theta^w = D^w / A^w = 0 donnerait une table à %s :",
                             "le positionnement est refusé. L'étape validation (relation independante) donne, sur ces",
                             "données, le rapport en montants, nul, et sa borne supérieure de Fay-Feuer, -ln(alpha/2)",
                             "w_M / A^w, w_M plus grand montant exposé."),
                       length(sans_o), mot_transition("singulier", etat_de), as.integer(plage_ages[1L]),
                       as.integer(plage_ages[2L]), segments_cites(sans_o, en_montants = TRUE),
                       mot_transition("mortalite_nulle", etat_de))
            else if (smr_m)
              formuler(paste("Positionnement : %d segment(s) sans %s observé sur les cellules retenues de la plage",
                             "d'âges %d à %d : %s. theta = O / A = 0 donnerait une table à %s : le",
                             "positionnement est refusé. L'étape validation (relation independante) donne, sur ces",
                             "données, le SMR et sa borne supérieure exacte -ln(alpha/2) / A."),
                       length(sans_o), mot_transition("singulier", etat_de), as.integer(plage_ages[1L]),
                       as.integer(plage_ages[2L]), segments_cites(sans_o), mot_transition("mortalite_nulle", etat_de))
            else if (glm_m)
              formuler(paste("Positionnement (méthode glm_reference) : %d segment(s) sans %s observé sur les cellules",
                             "retenues de la plage d'âges %d à %d : %s. Le maximum de vraisemblance de (beta0, beta1,",
                             "beta2) n'existe pas (la vraisemblance croît quand beta0 tend vers -infini, vers une table",
                             "à %s) : le positionnement est refusé. L'étape validation (relation independante) donne,",
                             "sur ces données, le SMR et sa borne supérieure exacte -ln(alpha/2) / A."),
                       length(sans_o), mot_transition("singulier", etat_de), as.integer(plage_ages[1L]),
                       as.integer(plage_ages[2L]), segments_cites(sans_o), mot_transition("mortalite_nulle", etat_de))
            else
              formuler(paste("Positionnement (méthode brass) : %d segment(s) sans %s observé sur les cellules retenues",
                             "de la plage d'âges %d à %d : %s. Le maximum de vraisemblance de (alpha, beta) n'existe",
                             "pas (la vraisemblance croît quand alpha tend vers -infini, vers une table à %s) : le",
                             "positionnement est refusé. L'étape validation (relation independante) donne, sur ces",
                             "données, le SMR et sa borne supérieure exacte -ln(alpha/2) / A."),
                       length(sans_o), mot_transition("singulier", etat_de), as.integer(plage_ages[1L]),
                       as.integer(plage_ages[2L]), segments_cites(sans_o), mot_transition("mortalite_nulle", etat_de)),
            list(cle = table_reference, plage_ages = plage_ages, segments = segs[sans_o, , drop = FALSE],
                 attendus = if (ponderee) ag$attendus_ponderes[sans_o] else A[sans_o]))
  # SMR pondéré, entre ses deux gardes (#632).
  if (ponderee) {
    controler_sommes_montants(ag, "positionnement")
    tw <- taux_poisson_pondere(ag$evenements, ag$evenements_ponderes, ag$attendus_ponderes, ag$somme_carres_montants,
                               ag$montant_maximal, niveau)
    controler_rapports_montants(tw$taux, list(tw[c("borne_inf_fay_feuer", "borne_sup_fay_feuer")],
                                              tw[c("borne_inf_asymptotique", "borne_sup_asymptotique")]),
                                "positionnement", "smr")
  }

  # Table positionnée : une ligne par segment x âge (première année de la
  # grille sous par_annee : q~ ne dépend pas de l'année).
  k <- !duplicated(cbind(g, cel$age))
  q <- cel$qx_table[k]
  gk <- g[k]
  tp <- cel[k, segmentation, drop = FALSE]
  rownames(tp) <- NULL
  tp$age <- cel$age[k]
  tp$qx_reference <- q
  colonnes_q <- c("qx", "borne_inf_exacte", "borne_sup_exacte", "borne_inf_asymptotique", "borne_sup_asymptotique")
  if (smr_m) {
    # theta^, bornes exactes (smr_poisson()) et asymptotiques (log theta^
    # normal de variance 1/O ; O > 0 ici, même forme que taux_poisson()).
    sm <- smr_poisson(O, A, niveau)
    z <- stats::qnorm((1 - niveau) / 2, lower.tail = FALSE)
    inf_a <- sm$smr * exp(-z / sqrt(O))
    sup_a <- sm$smr * exp(z / sqrt(O))
    smr <- segs
    smr$cellules_retenues <- lengths(par_segment, use.names = FALSE)
    smr$observes <- denombrement_entier(O, "positionnement", "observes")  # integer (#199)
    smr$attendus <- A
    smr$smr <- sm$smr
    smr$borne_inf_exacte <- sm$borne_inf
    smr$borne_sup_exacte <- sm$borne_sup
    smr$borne_inf_asymptotique <- inf_a
    smr$borne_sup_asymptotique <- sup_a
    smr$etat <- rep("produite", n_seg)
    lq <- log1p(-q)
    image <- function(theta) -expm1(theta[gk] * lq)
    if (ponderee) {
      # Table positionnée : image de theta^w ; aucune borne exacte.
      sw <- segs
      sw$evenements <- smr$observes
      for (k_ in c("evenements_ponderes", "attendus_ponderes", "somme_carres_montants", "montant_maximal"))
        sw[[k_]] <- ag[[k_]]
      sw$smr <- tw$taux
      for (k_ in c("borne_inf_fay_feuer", "borne_sup_fay_feuer", "borne_inf_asymptotique", "borne_sup_asymptotique",
                   "concentration_montant", "deces_effectifs"))
        sw[[k_]] <- tw[[k_]]
      sw$etat <- rep("produite", n_seg)
      tp$qx <- image(tw$taux)
      tp$borne_inf_exacte <- NA_real_
      tp$borne_sup_exacte <- NA_real_
      tp$borne_inf_asymptotique <- image(tw$borne_inf_asymptotique)
      tp$borne_sup_asymptotique <- image(tw$borne_sup_asymptotique)
      tp$borne_inf_fay_feuer <- image(tw$borne_inf_fay_feuer)
      tp$borne_sup_fay_feuer <- image(tw$borne_sup_fay_feuer)
      colonnes_q <- c(colonnes_q, "borne_inf_fay_feuer", "borne_sup_fay_feuer")
      valeur_ligne <- tw$taux[gk]
      resultat <- list(cellules = cel, smr = smr, smr_pondere = sw, cellules_montants = cm, table_positionnee = tp)
    } else {
      tp$qx <- image(sm$smr)
      tp$borne_inf_exacte <- image(sm$borne_inf)
      tp$borne_sup_exacte <- image(sm$borne_sup)
      tp$borne_inf_asymptotique <- image(inf_a)
      tp$borne_sup_asymptotique <- image(sup_a)
      # Valeur citée par ligne dans l'avertissement qx_arrondi_un.
      valeur_ligne <- sm$smr[gk]
      resultat <- list(cellules = cel, smr = smr, table_positionnee = tp)
    }
  } else {
    # Méthodes brass (#588) et glm_reference (#589) : rang de la matrice du
    # plan, (1, logit q~) sous brass, (1, z, x), z = ln mu~, x âge, sous
    # glm_reference, sur C+_s (identifiabilité), puis sur les cellules de
    # C+_s à D > 0 (existence, condition suffisante), colonnes centrées et
    # normées (rang_plan_positionnement() ; #597, P10), rang exigé p =
    # parametres_estimes.
    lien <- LIENS_POSITIONNEMENT[[methode]]
    p_ <- PARAMETRES_ESTIMES_POSITIONNEMENT[[methode]]
    lc <- if (glm_m) log(at$taux_table) else stats::qlogis(cel$qx_table)
    plan <- if (glm_m) function(i) cbind(1, lc[i], as.numeric(cel$age[i])) else function(i) cbind(1, lc[i])
    rang <- function(i) if (length(i)) rang_plan_positionnement(plan(i)) else 0L
    non_id <- which(vapply(par_segment, rang, 0L, USE.NAMES = FALSE) < p_)
    if (length(non_id))
      refuser("positionnement", "positionnement_non_identifiable",
              if (glm_m)
                formuler(paste("Positionnement (méthode glm_reference) : %d segment(s) où la matrice du plan (1, ln",
                               "mu~, x) des cellules retenues de la plage d'âges %d à %d est de rang (colonnes centrées et normées)",
                               "inférieur à 3",
                               "(moins de trois âges, ou ln mu~ fonction affine de l'âge sur ces cellules, comme sous",
                               "une loi de Gompertz ; table de clé « %s ») : %s. beta0, beta1 et beta2 ne sont pas",
                               "identifiables : le positionnement est refusé."),
                         length(non_id), as.integer(plage_ages[1L]), as.integer(plage_ages[2L]),
                         citer(table_reference), segments_cites(non_id))
              else
                formuler(paste("Positionnement (méthode brass) : %d segment(s) où la matrice du plan (1, logit q~) des",
                               "cellules retenues de la plage d'âges %d à %d est de rang (colonnes centrées et normées)",
                               "inférieur à 2 (q~ constant sur",
                               "ces cellules, table de clé « %s ») : %s. alpha et beta ne sont pas identifiables : le",
                               "positionnement est refusé."),
                         length(non_id), as.integer(plage_ages[1L]), as.integer(plage_ages[2L]),
                         citer(table_reference), segments_cites(non_id)),
              list(cle = table_reference, plage_ages = plage_ages, segments = segs[non_id, , drop = FALSE],
                   attendus = A[non_id]))
    non_ex <- which(vapply(par_segment, function(i) rang(i[cel$evenements[i] > 0]), 0L, USE.NAMES = FALSE) < p_)
    if (length(non_ex))
      refuser("positionnement", "positionnement_existence_non_etablie",
              if (glm_m)
                formuler(paste("Positionnement (méthode glm_reference) : %d segment(s) où la matrice du plan (1, ln",
                               "mu~, x) des cellules retenues à %s observé de la plage d'âges %d à %d est de rang",
                               "(colonnes centrées et normées) inférieur à 3 (table de clé « %s ») : %s. L'existence du maximum de vraisemblance de",
                               "(beta0, beta1, beta2) n'est pas établie : le positionnement est refusé."),
                         length(non_ex), mot_transition("singulier", etat_de), as.integer(plage_ages[1L]),
                         as.integer(plage_ages[2L]), citer(table_reference), segments_cites(non_ex))
              else
                formuler(paste("Positionnement (méthode brass) : %d segment(s) où les cellules retenues à %s observé",
                               "de la plage d'âges %d à %d ne portent pas deux valeurs distinctes de q~ (matrice du plan",
                               "(1, logit q~) de rang (colonnes centrées et normées) inférieur à 2, table de clé « %s ») : %s. L'existence du maximum",
                               "de vraisemblance de (alpha, beta) n'est pas établie : le positionnement est refusé."),
                         length(non_ex), mot_transition("singulier", etat_de), as.integer(plage_ages[1L]),
                         as.integer(plage_ages[2L]), citer(table_reference), segments_cites(non_ex)),
              list(cle = table_reference, plage_ages = plage_ages, segments = segs[non_ex, , drop = FALSE],
                   attendus = A[non_ex]))
    fits <- if (glm_m)
              # Départ (ln theta^_s, 1, 0), theta^_s = O_s / A_s (méthode smr).
              Map(function(i, s_) ajuster_glm_reference(lc[i], cel$age[i], cel$exposition_centrale[i],
                                                        cel$evenements[i], O[s_] / A[s_]),
                  par_segment, seq_len(n_seg))
            else
              lapply(par_segment, function(i)
                ajuster_poisson_lien(cbind(1, lc[i]), cel$exposition_centrale[i], cel$evenements[i], lien,
                                     DEPART_BRASS_POSITIONNEMENT))
    non_conv <- which(!vapply(fits, `[[`, NA, "convergence"))
    if (length(non_conv)) {
      motifs <- vapply(fits[non_conv], `[[`, "", "motif")
      motifs_fisher <- vapply(fits[non_conv], `[[`, "", "motif_fisher")
      # Motifs (#597, P9) : plafond ; demi_pas, qui couvre aussi un pas non
      # défini et une information finale non définie positive.
      refuser("positionnement", "positionnement_non_convergence",
              if (glm_m)
                formuler(paste("Positionnement (méthode glm_reference) : %d segment(s) où l'algorithme de Fisher n'a",
                               "pas convergé sur la plage d'âges %d à %d (motif plafond : ITERATIONS_MAX_POSITIONNEMENT",
                               "itérations atteintes ; motif demi_pas : DEMI_PAS_MAX_POSITIONNEMENT divisions du pas",
                               "par deux sans décroissance de la déviance, pas non défini, ou information finale non",
                               "définie positive) : %s ; motif(s) %s. Aucune table positionnée n'est produite."),
                         length(non_conv), as.integer(plage_ages[1L]), as.integer(plage_ages[2L]),
                         segments_cites(non_conv), liste_guillemets(motifs))
              else
                formuler(paste("Positionnement (méthode brass) : %d segment(s) où ni l'algorithme de Fisher, ni, en",
                               "second passage depuis le même départ, l'algorithme de Newton-Raphson sur l'information",
                               "observée n'ont convergé sur la plage d'âges %d à %d (motif plafond :",
                               "ITERATIONS_MAX_POSITIONNEMENT itérations atteintes ; motif demi_pas :",
                               "DEMI_PAS_MAX_POSITIONNEMENT divisions du pas par deux sans décroissance de la",
                               "déviance, pas non défini, ou information finale non définie positive) : %s ; motif(s)",
                               "%s du second passage ; motif(s) %s de l'algorithme de Fisher. Aucune table",
                               "positionnée n'est produite."),
                         length(non_conv), as.integer(plage_ages[1L]), as.integer(plage_ages[2L]),
                         segments_cites(non_conv), liste_guillemets(motifs), liste_guillemets(motifs_fisher)),
              list(cle = table_reference, plage_ages = plage_ages, segments = segs[non_conv, , drop = FALSE],
                   attendus = A[non_conv], motif = unname(motifs), motif_fisher = unname(motifs_fisher)))
    }
    aj <- tables_ajustement(fits, segs, if (glm_m) c("beta0", "beta1", "beta2") else c("alpha", "beta"),
                            lengths(par_segment, use.names = FALSE), O)
    # Force et attendus de la table positionnée sur toute la grille : ceux de
    # l'ajustement sur C+_s (mêmes valeurs, même calcul), lien appliqué à
    # eta = (1, logit q~) beta^ ailleurs (cellules sans exposition) ; sous
    # glm_reference, eta par le plan centré et réduit de l'ajustement.
    taux <- numeric(nrow(cel))
    for (s_ in seq_len(n_seg)) {
      i <- which(g == s_)
      taux[i] <- if (glm_m) lien$inverse(drop(plan_glm_reference(lc[i], cel$age[i], fits[[s_]]) %*%
                                                fits[[s_]]$coefficients_internes))
                 else lien$inverse(drop(cbind(1, lc[i]) %*% fits[[s_]]$coefficients))
      taux[par_segment[[s_]]] <- fits[[s_]]$mu
    }
    attendus_p <- numeric(nrow(cel))
    for (s_ in seq_len(n_seg)) attendus_p[par_segment[[s_]]] <- fits[[s_]]$attendus
    cel$taux_positionne <- taux
    cel$attendus_positionnes <- attendus_p
    # Table positionnée : eta^_x = (1, logit q~_x) beta^ (brass), (1, z_x, x)
    # beta^ (glm_reference, calculé sur le plan centré et réduit), bornes de
    # Wald ponctuelles eta^ -+ z se, se^2 = x' V x, images par le lien.
    xk <- if (glm_m) NULL else cbind(1, stats::qlogis(q))
    eta <- numeric(length(q))
    v <- numeric(length(q))
    for (s_ in seq_len(n_seg)) {
      i <- which(gk == s_)
      if (glm_m) {
        xs <- plan_glm_reference(lc[k][i], cel$age[k][i], fits[[s_]])
        eta[i] <- drop(xs %*% fits[[s_]]$coefficients_internes)
        v[i] <- rowSums((xs %*% fits[[s_]]$covariance_interne) * xs)
      } else {
        xs <- xk[i, , drop = FALSE]
        eta[i] <- drop(xs %*% fits[[s_]]$coefficients)
        v[i] <- rowSums((xs %*% fits[[s_]]$covariance) * xs)
      }
    }
    se <- sqrt(v)
    z <- stats::qnorm((1 - niveau) / 2, lower.tail = FALSE)
    tp$qx <- lien$probabilite(eta)
    tp$borne_inf_exacte <- NA_real_
    tp$borne_sup_exacte <- NA_real_
    tp$borne_inf_asymptotique <- lien$probabilite(eta - z * se)
    tp$borne_sup_asymptotique <- lien$probabilite(eta + z * se)
    valeur_ligne <- eta
    resultat <- list(cellules = cel, coefficients = aj$coefficients, covariance = aj$covariance,
                     ajustement = aj$ajustement, table_positionnee = tp)
    if (glm_m) {
      # Diagnostics de colinéarité (sans seuil ni verdict) et rapport de
      # vraisemblance de la méthode smr (sous-modèle exact beta1 = 1, beta2 =
      # 0) contre glm_reference, par segment, sur les cellules retenues (G2).
      co <- segs
      rv <- segs
      cond <- vif <- cor12 <- l1 <- numeric(n_seg)
      for (s_ in seq_len(n_seg)) {
        i <- par_segment[[s_]]
        f <- fits[[s_]]
        w <- f$attendus
        m_ <- sqrt(w) * plan(i)
        m_ <- m_ / rep(sqrt(colSums(m_^2)), each = nrow(m_))
        dv <- svd(m_, 0L, 0L)$d
        cond[s_] <- max(dv) / min(dv)
        zc <- lc[i] - sum(w * lc[i]) / sum(w)
        xc <- as.numeric(cel$age[i]) - sum(w * cel$age[i]) / sum(w)
        vif[s_] <- 1 / (1 - sum(w * zc * xc)^2 / (sum(w * zc^2) * sum(w * xc^2)))
        cor12[s_] <- f$covariance[2L, 3L] / sqrt(diag(f$covariance)[2L] * diag(f$covariance)[3L])
        l1[s_] <- sum(stats::dpois(as.numeric(cel$evenements[i]), (O[s_] / A[s_]) * at$attendus[i], log = TRUE))
      }
      co$conditionnement <- cond
      co$vif_z_x <- vif
      co$correlation_beta1_beta2 <- cor12
      l3 <- aj$ajustement$log_vraisemblance
      rv$log_vraisemblance_smr <- l1
      rv$log_vraisemblance_glm_reference <- l3
      rv$statistique <- 2 * (l3 - l1)
      rv$ddl <- rep(2L, n_seg)
      rv$p_asymptotique <- stats::pchisq(2 * (l3 - l1), 2, lower.tail = FALSE)
      resultat <- list(cellules = cel, coefficients = aj$coefficients, covariance = aj$covariance,
                       ajustement = aj$ajustement, colinearite = co, rapport_vraisemblance = rv, table_positionnee = tp)
    }
  }
  # Valeurs arrondies à 1 (smr : theta mu~ >= 54 ln 2 ; brass : eta^ >= 54
  # ln 2 ; glm_reference : e^eta^ >= 54 ln 2) : état qx_arrondi_un, si q~ <
  # 1 (q~ = 0 donne 0 ; q~ = 1, état taux_table_egal_un). Bornes exactes NA
  # sous brass et glm_reference : na.rm (identique sans NA ; avis (0'') de
  # B65, G2).
  un <- as.matrix(tp[colonnes_q]) == 1
  arrondi <- q > 0 & q < 1 & rowSums(un, na.rm = TRUE) > 0
  # Sous brass et glm_reference : valeurs égales à 0 en double précision
  # (brass et glm_reference : eta < ln(2^-1075), environ -745,13), état qx_arrondi_zero si q~ dans ]0, 1[ et pas
  # qx_arrondi_un.
  nul <- as.matrix(tp[colonnes_q]) == 0
  zero <- !smr_m & q > 0 & q < 1 & !arrondi & rowSums(nul, na.rm = TRUE) > 0
  tp$etat <- ETATS_TABLE_POSITIONNEE[ifelse(q == 0, 2L, ifelse(q == 1, 3L, ifelse(arrondi, 4L,
                                                                                 ifelse(zero, 5L, 1L))))]
  resultat$table_positionnee <- tp
  # Étendue des âges retenus par segment (#592 ; spécification
  # d'actuary-approfondi de B66, P6, P7 ; avis de forme (0'') de B66, H1 ;
  # M1090), sous les trois méthodes, dernier composant de resultat : un âge
  # est retenu s'il a au moins une cellule retenue (D = 0 compris).
  # ages_sans_cellule_retenue compte les âges de la plage sans cellule
  # retenue, ages_extrapoles ceux d'entre eux hors de [age_min_retenu,
  # age_max_retenu] (extrapolation de la relation ajustée) ; les autres sont
  # intérieurs (interpolation). Les âges aux états taux_table_nul et
  # taux_table_egal_un de table_positionnee (q = q~ exactement, sans
  # dépendre de l'ajustement ; smr seulement, q~ dans {0, 1} étant refusé
  # sous brass et glm_reference) n'entrent dans aucun des deux décomptes ni
  # dans l'avertissement ; l'étendue n'en dépend pas (avis
  # d'actuary-approfondi et m1 de l'audit sur (3a) de B66, Q1). Tout segment
  # a au moins une cellule retenue
  # (A > 0, refus positionnement_sans_attendu plus haut). table_positionnee
  # est inchangée : le signal est porté par ce composant, l'avertissement
  # positionnement_ages_sans_cellule_retenue et le statut de qx.
  a0 <- min(cel$age)
  largeur <- max(cel$age) - a0 + 1
  cle_age <- function(s, a) (s - 1) * largeur + (a - a0)
  tp_retenu <- cle_age(gk, tp$age) %in% cle_age(g[ret], cel$age[ret])
  f_tp <- factor(gk, levels = seq_len(n_seg))
  ages_tp <- split(as.integer(tp$age), f_tp)
  ages_ret <- split(as.integer(tp$age[tp_retenu]), factor(gk[tp_retenu], levels = seq_len(n_seg)))
  et <- segs
  et$age_min_retenu <- vapply(ages_ret, min, 0L, USE.NAMES = FALSE)
  et$age_max_retenu <- vapply(ages_ret, max, 0L, USE.NAMES = FALSE)
  tp_exacte <- tp$etat %in% c("taux_table_nul", "taux_table_egal_un")
  tp_sans <- !tp_retenu & !tp_exacte
  tp_extrapole <- (tp$age < et$age_min_retenu[gk] | tp$age > et$age_max_retenu[gk]) & !tp_exacte
  tp_interieur <- tp_sans & !tp_extrapole
  et$ages_plage <- lengths(ages_tp, use.names = FALSE)
  et$ages_sans_cellule_retenue <- vapply(split(tp_sans, f_tp), sum, 0L, USE.NAMES = FALSE)
  et$ages_extrapoles <- vapply(split(tp_extrapole, f_tp), sum, 0L, USE.NAMES = FALSE)
  resultat$etendue_ages <- et

  # Décomptes et identité des événements (comme `validation`, M253, point 5).
  sans_attendu <- at$etat %in% c("evenement_sans_exposition", "evenement_sous_taux_nul")
  ev_sans <- sum(as.numeric(cel$evenements[sans_attendu]))
  total <- sum(as.numeric(exposition$evenements))
  if (!identical(sum(O) + ev_sans + ap$hors_plage$evenements, total))
    stop("calculer_positionnement() : décomptes d'événements incohérents (erreur de programmation).", call. = FALSE)
  dm <- if (ponderee)
    identite_montants(sum(ag$evenements_ponderes), sum(cm$evenements_ponderes[sans_attendu]),
                      fm$evenements_ponderes_hors_plage,
                      sum(exposition$evenements_ponderes), nrow(exposition), "positionnement")
  # Rangement en integer après l'identité, vérifiée en double (#199 ; ADR 0009,
  # point 9.6, (iii)) : garde défensive, le total de l'étape exposition étant
  # déjà gardé (M397) ; l'avertissement qui suit cite la valeur rangée.
  ev_sans <- denombrement_entier(ev_sans, "positionnement", "evenements_sans_attendu")
  ev_hors <- denombrement_entier(ap$hors_plage$evenements, "positionnement", "evenements_hors_plage")
  total <- denombrement_entier(total, "positionnement", "evenements_total")
  avert <- avertissements_vides()
  # Facteur cité par les avertissements : celui de la table positionnée.
  nom_theta <- if (ponderee) "theta^w" else "theta^"
  if (any(sans_attendu))
    avert <- avertir(avert, "positionnement", "evenements_sans_attendu",
                     sprintf(paste("Positionnement : %d cellule(s) qui comptent %d événement(s) sans attendu",
                                   "(exposition nulle, ou q_x de la table nul) : hors de O et de A (états",
                                   "evenement_sans_exposition, evenement_sous_taux_nul) ; événements restitués à part."),
                             sum(sans_attendu), ev_sans),
                     sum(sans_attendu))
  if (any(arrondi)) {
    # Détail par ligne (clés, âge, theta^ ou eta^, colonnes égales à 1).
    detail <- paste(vapply(which(arrondi), function(i) {
      cles <- paste(vapply(segmentation, function(v)
        formuler("%s = « %s », ", citer(v), citer(as.character(tp[[v]][i]))), ""), collapse = "")
      if (smr_m)
        formuler("%sâge %d, %s = %.17g, valeur(s) égale(s) à 1 : %s", cles, tp$age[i], nom_theta, valeur_ligne[i],
                 liste_guillemets(colonnes_q[which(un[i, ])]))
      else
        formuler("%sâge %d, eta^ = %.17g, valeur(s) égale(s) à 1 : %s%s", cles, tp$age[i], valeur_ligne[i],
                 liste_guillemets(colonnes_q[which(un[i, ])]),
                 # Colonnes égales à 0 sur la même ligne (qx_arrondi_un
                 # l'emporte : un qx publié à 0 reste signalé ; n1 de l'audit).
                 if (any(nul[i, ], na.rm = TRUE))
                   formuler(" ; valeur(s) égale(s) à 0 : %s", liste_guillemets(colonnes_q[which(nul[i, ])]))
                 else "")
    }, ""), collapse = " ; ")
    avert <- avertir(avert, "positionnement", "qx_arrondi_un",
                     if (smr_m)
                       formuler(paste("Positionnement : %d ligne(s) de la table positionnée où q~ < 1 et une valeur vaut",
                                      "1 par arrondi : %s. theta (-ln(1 - q~)) >= 54 ln 2 (environ 37,43) : la survie",
                                      "(1 - q~)^theta, inférieure à 2^-54, est arrondie à 1 en double précision (état",
                                      "qx_arrondi_un ; ni refus, ni plafonnement)."),
                                sum(arrondi), detail)
                     else if (glm_m)
                       formuler(paste("Positionnement (méthode glm_reference) : %d ligne(s) de la table positionnée où",
                                      "une valeur vaut 1 par arrondi : %s. e^eta >= 54 ln 2 (environ 37,43 ; eta >= 3,6225",
                                      "environ) : la survie exp(-e^eta), au plus 2^-54, est négligée devant 1 en double",
                                      "précision (état qx_arrondi_un ; ni refus, ni plafonnement). Les valeurs égales à 0",
                                      "citées sur ces lignes le sont par sous-dépassement (eta < ln(2^-1075), environ",
                                      "-745,13) ; état qx_arrondi_zero non attribué : qx_arrondi_un l'emporte."),
                                sum(arrondi), detail)
                     else
                       formuler(paste("Positionnement (méthode brass) : %d ligne(s) de la table positionnée où une",
                                      "valeur vaut 1 par arrondi : %s.",
                                      "Chaque valeur égale à 1 citée est calculée en un eta (eta^ pour qx, borne de l'intervalle asymptotique de eta pour",
                                      "une borne asymptotique) au moins égal à 54 ln 2 (environ 37,43) : la survie",
                                      "1 / (1 + e^eta) = exp(-ln(1 + e^eta)), au plus 2^-54, est négligée devant 1 en",
                                      "double précision (état qx_arrondi_un ; ni refus, ni plafonnement). Les valeurs",
                                      "égales à 0 citées sur ces lignes le sont par sous-dépassement (eta < ln(2^-1075),",
                                      "environ -745,13) ; état qx_arrondi_zero non attribué : qx_arrondi_un l'emporte."),
                                sum(arrondi), detail),
                     sum(arrondi))
  }
  if (any(zero)) {
    # Détail par ligne (clés, âge, eta^, colonnes égales à 0) ; brass et
    # glm_reference.
    detail_zero <- paste(vapply(which(zero), function(i) {
      cles <- paste(vapply(segmentation, function(v)
        formuler("%s = « %s », ", citer(v), citer(as.character(tp[[v]][i]))), ""), collapse = "")
      formuler("%sâge %d, eta^ = %.17g, valeur(s) égale(s) à 0 : %s", cles, tp$age[i], valeur_ligne[i],
               liste_guillemets(colonnes_q[which(nul[i, ])]))
    }, ""), collapse = " ; ")
    avert <- avertir(avert, "positionnement", "qx_arrondi_zero",
                     if (glm_m)
                       formuler(paste("Positionnement (méthode glm_reference) : %d ligne(s) de la table positionnée où",
                                      "0 < q~ < 1 et une valeur vaut 0 en double précision : %s.",
                                      "Chaque valeur citée est calculée en un eta (eta^ pour qx, borne de l'intervalle asymptotique de eta pour",
                                      "une borne asymptotique) inférieur à ln(2^-1075) (environ -745,13) : e^eta,",
                                      "inférieur à la moitié du plus petit double positif, vaut 0 en double précision",
                                      "(valeur exacte positive inférieure à 1e-308) ; quand seule une borne vaut 0, qx",
                                      "peut rester positif, sous-normal ; la force de la cellule (taux_positionne) vaut",
                                      "0 si qx vaut 0 (état qx_arrondi_zero ; ni refus, ni plancher)."),
                                sum(zero), detail_zero)
                     else
                       formuler(paste("Positionnement (méthode brass) : %d ligne(s) de la table positionnée où 0 < q~ < 1",
                                      "et une valeur vaut 0 en double précision : %s.",
                                      "Chaque valeur citée est calculée en un eta (eta^ pour qx, borne de l'intervalle asymptotique de eta pour",
                                      "une borne asymptotique) inférieur à ln(2^-1075) (environ -745,13) : e^eta,",
                                      "inférieur à la moitié du plus petit double positif, vaut 0 en double précision, et",
                                      "avec lui q = -expm1(-ln(1 + e^eta)) (valeur exacte positive inférieure à 1e-308) ;",
                                      "quand seule une borne vaut 0, qx peut rester positif, sous-normal ; la force de la",
                                      "cellule (taux_positionne) vaut 0 si qx vaut 0 (état qx_arrondi_zero ; ni refus, ni",
                                      "plancher)."),
                                sum(zero), detail_zero),
                     sum(zero))
  }
  if (any(tp_sans)) {
    # Âges de la plage sans cellule retenue (#592) : détail par segment
    # (clés, étendue des âges retenus, âges extrapolés, âges intérieurs) ;
    # nombre : lignes segment x âge sans cellule retenue, hors états
    # taux_table_nul et taux_table_egal_un.
    detail_etendue <- paste(vapply(which(et$ages_sans_cellule_retenue > 0L), function(s_) {
      cles <- if (length(segmentation))
                paste(vapply(segmentation, function(v)
                  formuler("%s = « %s », ", citer(v), citer(as.character(segs[[v]][s_]))), ""), collapse = "")
              else formuler("sans segmentation, ")
      i <- which(gk == s_)
      ext <- sort(as.integer(tp$age[i][tp_extrapole[i]]))
      int <- sort(as.integer(tp$age[i][tp_interieur[i]]))
      formuler("%sâges retenus de %d à %d, %d âge(s) extrapolé(s) : %s, %d âge(s) intérieur(s) sans cellule retenue : %s",
               cles, et$age_min_retenu[s_], et$age_max_retenu[s_], et$ages_extrapoles[s_],
               if (length(ext)) liste_guillemets(as.character(ext)) else formuler("aucun"),
               et$ages_sans_cellule_retenue[s_] - et$ages_extrapoles[s_],
               if (length(int)) liste_guillemets(as.character(int)) else formuler("aucun"))
    }, ""), collapse = " ; ")
    avert <- avertir(avert, "positionnement", "positionnement_ages_sans_cellule_retenue",
                     formuler(paste("Positionnement%s : %d âge(s) de la table positionnée, comptés par segment,",
                                    "sans cellule retenue (aucune cellule de l'âge à l'état retenue ; âges aux états",
                                    "taux_table_nul et taux_table_egal_un non comptés, q y valant q~ exactement) : %s.",
                                    "À ces âges, la table positionnée est produite, sans cellule retenue, par la",
                                    "relation ajustée sur les âges retenus (%s) : hors de l'étendue des âges retenus du",
                                    "segment (age_min_retenu à age_max_retenu, etapes/positionnement/resultat/etendue_ages),",
                                    "par extrapolation ; à l'intérieur de cette étendue, par interpolation. Sa valeur n'y",
                                    "vaut que sous cette hypothèse de forme, que ces âges ne permettent pas de vérifier",
                                    "(état de la table positionnée inchangé ; ni refus, ni retrait de ces âges)."),
                              if (smr_m) "" else if (glm_m) formuler(" (méthode glm_reference)")
                              else formuler(" (méthode brass)"),
                              sum(tp_sans), detail_etendue,
                              if (smr_m)
                                formuler(paste("forces proportionnelles à celles de la table de référence, de facteur",
                                               "%s constant sur la plage"), nom_theta)
                              else if (glm_m)
                                formuler(paste("ln mu fonction affine de ln mu~ et de l'âge, ln mu = beta0^ + beta1^",
                                               "ln mu~ + beta2^ x"))
                              else formuler("logit q fonction affine de logit q~, q = expit(alpha^ + beta^ logit q~)")),
                     sum(tp_sans))
  }
  etats <- ETATS_CELLULE_POSITIONNEMENT
  etats <- data.frame(etat = etats,
                      cellules = vapply(etats, function(e) sum(at$etat == e), 0L, USE.NAMES = FALSE),
                      evenements = denombrement_entier(vapply(etats, function(e)
                        sum(as.numeric(cel$evenements[at$etat == e])), 0, USE.NAMES = FALSE),
                        "positionnement", "etats/evenements"),
                      stringsAsFactors = FALSE)
  parametres <- c(list(methode = methode, table_reference = table_reference,
                       table_nom = attr(table, "nom", exact = TRUE), plage_ages = plage_ages, niveau = niveau,
                       convention = convention, appariement_sexe = ap$appariement_sexe,
                       parametres_estimes = PARAMETRES_ESTIMES_POSITIONNEMENT[[methode]],
                       statuts = if (ponderee)
                                   statuts_positionnement_ponderes(selon_etat_de(STATUTS_POSITIONNEMENT_PAR_ETAT_DE, etat_de),
                                                                   recette$montants_par_tete)
                                 else if (smr_m) selon_etat_de(STATUTS_POSITIONNEMENT_PAR_ETAT_DE, etat_de)
                                 else if (glm_m) selon_etat_de(STATUTS_POSITIONNEMENT_GLM_REFERENCE_PAR_ETAT_DE, etat_de)
                                 else selon_etat_de(STATUTS_POSITIONNEMENT_BRASS_PAR_ETAT_DE, etat_de),
                       reference_methode = if (smr_m) REFERENCE_METHODE_POSITIONNEMENT
                                           else if (glm_m) REFERENCE_METHODE_POSITIONNEMENT_GLM_REFERENCE
                                           else REFERENCE_METHODE_POSITIONNEMENT_BRASS),
                  # Départ du solveur : (0, 1) sous brass ; par segment, (ln
                  # theta^_s, 1, 0) dans la paramétrisation de la note sous
                  # glm_reference (G4).
                  if (!smr_m) list(constantes = texte_moteur(CONSTANTES_POSITIONNEMENT),
                                   depart = if (glm_m) depart_glm_reference(segs, O, A)
                                            else DEPART_BRASS_POSITIONNEMENT))
  list(parametres = parametres,
       resultat = resultat,
       diagnostics = c(list(cellules = nrow(cel), cellules_retenues = sum(ret), etats = etats,
                            evenements_sans_attendu = ev_sans, cellules_hors_plage = ap$hors_plage$cellules,
                            evenements_hors_plage = ev_hors,
                            exposition_hors_plage = ap$hors_plage$exposition, evenements_total = total), dm),
       avertissements = avert)
}
