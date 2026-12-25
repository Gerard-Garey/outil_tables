# -----------------------------------------------------------------------------
#  R/brut.R : module `brut`, taux bruts par cellule (issues #14 et #15 ;
#  E2.12, E2.14, E2.20 ; ADR 0007, points 2.1, 5.2, 6.1 et 6.5 ;
#  spécifications d'actuary du 17/10/2026, A.1 à A.5 de #14 et A.1 à A.12
#  de #15 ; décisions du mainteneur du 17/10/2026 sur les questions A.8 de
#  #14 et A.14 de #15)
#
#  - controler_parametres_brut() : paramètres de l'étape (estimateurs,
#    niveau) et refus du binomial et de Kaplan-Meier sous découpage par
#    année ; appelée par valider_plan() seule (#82) ;
#  - taux_poisson(), taux_binomial() : estimateur, intervalles exacts et
#    asymptotiques et état de chaque cellule ;
#  - taux_poisson_pondere(), statuts_ponderes() : taux pondéré par les montants,
#    deux intervalles asymptotiques et statuts, sous le rôle montant (E2.8 ;
#    ADR 0027, point 8 ; #627) ; loi_gamma_montants() : forme et échelle de ses
#    lois gamma ; REGIME_MONTANTS, INDEP_MONTANTS, HORS_REGIME_FF,
#    HORS_REGIME_LN, SANS_TETE, NON_CALCULE, statuts_sommes_montants() : textes
#    de statut communs aux étapes qui agrègent des montants (#632) ;
#  - taux_kaplan_meier() : estimateur de Kaplan-Meier sur l'âge (#15),
#    tables par cellule et par instant d'événement ;
#  - calculer_taux_bruts() : fonction d'étape `brut`.
#
#  Notations (A.1) : D = evenements ; E^c = exposition_centrale ; E^i = E^c +
#  complement_initial_cellule (exposition initiale « cellule », sans
#  paramètre : décision du mainteneur, A.8 question 1 ; la colonne
#  complement_initial_fenetre reste un relevé de l'étape `exposition`) ;
#  alpha = 1 - niveau ; intervalles à queues égales alpha / 2. Les quantiles
#  supérieurs sont calculés par lower.tail = FALSE (A.3 : à niveau =
#  1 - 2^-53, 1 - alpha / 2 vaut 1 en double et qgamma(1 - alpha / 2, .)
#  vaut Inf).
#  Une cellule où l'estimateur n'est pas défini reçoit NA, un état et, si
#  elle compte un événement, un avertissement ; jamais de refus (A.8,
#  question 3).
#  Kaplan-Meier (#15) : âge en années d'âge de la convention retenue (A.1),
#  tau = x + j / L, comparé exactement par la clé entière K = x 133 590 +
#  j (133 590 / L) ; ensemble à risque fermé r(t) = #{i : tau(a_i) <= t <=
#  tau(b_i)} : à un même instant, entrées, puis événements, puis censures
#  (A.2, décision du mainteneur, A.14 question 1) ; q_x = 1 - prod (1 -
#  d / r) sur les instants de [x, x+1) (A.3) ; cellule définie si [x, t0)
#  est couvert, t0 premier instant où d = r (A.6) ; aucun intervalle exact,
#  variance et bornes NA à q = 0 et q = 1 (A.7) ; pas de survie cumulée par
#  segment (A.14 question 2).
#  Ce module n'appelle que `donnees` (liste_guillemets()), `exposition`
#  (fenetres_observations(), segments_observations(), extraire_composantes(),
#  position_dans_cellule(), somme_par_cellule()) et `outils` (ADR 0007,
#  point 2.1).
# -----------------------------------------------------------------------------

# Estimateurs disponibles, dans l'ordre canonique des résultats (A.4).
ESTIMATEURS_BRUT <- c("poisson", "binomial", "kaplan_meier")
# Définition de l'exposition initiale du binomial, fixée sans paramètre (A.2),
# sous le seam « fenêtres » ; sous le seam « cellules », l'exposition initiale
# est reçue (déclarée de définition « cellule », #169, § 2 ; ADR 0016,
# point 4.5).
EXPOSITION_INITIALE_BRUT <- "cellule"
EXPOSITION_INITIALE_DECLAREE <- "declaree"
# Tolérance absolue sur |E^i - D| (A.3), approximation numérique : en deçà,
# le calcul prend E^i := D (la colonne exposition_initiale garde la somme
# calculée). Plus petit écart rationnel non nul entre E^i et un entier, avec
# L dans {365, 366} : 1/133 590, environ 7,5e-6.
TOLERANCE_EFFECTIF <- 1e-9
# Colonnes pondérées de la table d'exposition, requises sous une pondération par
# les montants et recopiées dans la table poisson_pondere (ADR 0027, point 8.2).
COLONNES_PONDEREES_BRUT <- c("evenements_ponderes", "exposition_centrale_ponderee", "somme_carres_montants",
                             "montant_maximal")
# États d'une cellule par estimateur (A.5) ; taux et bornes NA hors `defini`.
# poisson_pondere : table de l'estimateur poisson sous une pondération par les
# montants (ADR 0027, point 8), non un estimateur déclarable au plan.
ETATS_BRUT <- list(
  poisson = c("defini", "exposition_nulle", "evenement_sans_exposition"),
  binomial = c("defini", "exposition_nulle", "effectif_inferieur_aux_evenements"),
  kaplan_meier = c("defini", "exposition_nulle", "ensemble_a_risque_vide"),
  poisson_pondere = c("defini", "exposition_nulle", "evenement_sans_exposition"))
# Kaplan-Meier (#15, A.1 et A.9) : dénominateur commun des instants, 365 x
# 366 (deux instants distincts diffèrent d'au moins 1 / 133 590 an ; clés
# entières exactes en double) ; convention d'ensemble à risque.
DENOMINATEUR_INSTANTS <- 133590L
ENSEMBLE_A_RISQUE_KM <- "ferme"

# Hypothèses inscrites dans les paramètres de l'étape et dans la fiche (A.1),
# nommées par leur formule, sans attribution (M50 Q4, repli (b) ; #31) ; seule
# appellation gardée : « Kaplan-Meier », nom d'estimateur fixé par E2.12.
HYPOTHESES_BRUT <- list(
  poisson = paste("force de la transition constante dans la cellule ; sorties concurrentes non",
                  "informatives (hypothese_censure) ; troncature à gauche traitée par la fenêtre",
                  "d'observation. Log-vraisemblance D log(mu) - mu E^c, maximum mu = D / E^c :",
                  "estimateur du maximum de vraisemblance, résultat exact (valeur en arithmétique",
                  "flottante)."),
  binomial = paste("exposition initiale « cellule » : E^i = E^c + somme, sur les événements, du",
                   "complément jusqu'à la fin de la cellule ; hypothèse de répartition dans la",
                   "cellule _(1-t)q_(x+t) = (1 - t) q_x pour 0 <= t <= 1 (1/S linéaire dans la",
                   "cellule). Estimateur des moments q = D / E^i : E[D] = q E[E^i] exactement sous",
                   "cette hypothèse, pour toute troncature à gauche et toute censure indépendante",
                   "dans la cellule ; convergent ; non sans biais à effectif fini."),
  kaplan_meier = paste("ensemble à risque fermé {tau(a) <= t <= tau(b)} : à un même instant, entrées,",
                       "puis événements, puis censures. Risques discrets h_j aux instants d'événement ;",
                       "vraisemblance prod_j h_j^d_j (1 - h_j)^(r_j - d_j), maximum h_j = d_j / r_j :",
                       "q_x = 1 - prod_j (1 - d_j / r_j) sur les instants de [x, x+1), estimateur du",
                       "maximum de vraisemblance, résultat exact (valeur en arithmétique flottante) ;",
                       "aucune hypothèse de répartition dans la cellule ; non sans biais à effectif fini.",
                       "Hypothèses : troncature à gauche non informative (aucun effet de sélection à l'entrée) ;",
                       "censure non informative (hypothese_censure : sorties concurrentes, délai de",
                       "déclaration et fin de période censurés à leur instant) ; unités d'observation",
                       "indépendantes. Âge en années d'âge de la convention retenue, x + j / L. q_x n'est",
                       "pas identifié là où personne n'est à risque : cellule à couverture incomplète",
                       "non définie (NA, état ensemble_a_risque_vide)."),
  probabilite = paste("probabilite = 1 - exp(-taux), bornes transformées par la même fonction",
                      "croissante (couverture conservée exactement) : force constante sur la",
                      "cellule entière, égale au taux de la cellule."))
# Hypothèses de Poisson et du binomial sous le seam « cellules » (agrégats,
# #169 ; textes visés par actuary) : dans celle de Poisson, la clause sur la
# troncature à gauche est remplacée ; à celle du binomial, une phrase est
# ajoutée. Lues sur recette$seam (ADR 0016, point 4.4) ; sans effet sous le
# seam « fenêtres ».
CLAUSE_TRONCATURE_FENETRES <- "troncature à gauche traitée par la fenêtre d'observation"
CLAUSE_TRONCATURE_CELLULES <- paste("E^c et D reçus du producteur de l'agrégat ; troncature à gauche, censure et",
                                    "sorties concurrentes traitées par lui (hypothese_censure, hypotheses_recette)")
AJOUT_BINOMIAL_CELLULES <- paste("E^i reçue, déclarée de cette définition (exposition_initiale = « declaree »,",
                                 "hypotheses_recette), non vérifiée par le moteur.")
hypothese_brut <- function(estimateur, seam) {
  h <- HYPOTHESES_BRUT[[estimateur]]
  if (!identical(seam, "cellules")) return(h)
  switch(estimateur,
    poisson = {
      if (!grepl(CLAUSE_TRONCATURE_FENETRES, h, fixed = TRUE))
        stop("hypothese_brut() : clause de troncature absente (erreur de programmation).", call. = FALSE)
      sub(CLAUSE_TRONCATURE_FENETRES, CLAUSE_TRONCATURE_CELLULES, h, fixed = TRUE)
    },
    binomial = paste(h, AJOUT_BINOMIAL_CELLULES),
    h)
}

# Portée de la probabilité selon le découpage (A.1), ajoutée à son hypothèse.
PORTEE_PROBABILITE <- c(
  dernier_anniversaire = "Unité l'année d'âge : q_x exact sous force constante par âge entier.",
  age_atteint_annee = "Unité l'année civile : probabilité sur l'année civile de la cellule.",
  par_annee = "Cellule âge x année : q_x de l'année t à force mu_(x,t).")

# Mention d'indépendance des unités d'observation (#159), source unique de
# la conséquence par nature de grandeur (#330, F330 ; #359, F359, D3 (a) ;
# spécifications d'actuary-approfondi, commentaire 7102990712 de #330 et
# commentaire 7137095929 de #359) : préfixe commun (marqueur et cause), puis
# la conséquence de la nature. Natures brut_* (STATUTS_BRUT) : contrats d'une
# même tête supposés indépendants, relevé tetes_multi_contrats ; autres
# natures : décès sur-dispersés sous etat_de = "tete", cause propre à
# etat_de = "contrat" (#403, ci-dessous). tests : p-valeur ou statistique de test ;
# intervalle ; tests, intervalle et brut_intervalle : sens de l'erreur établi
# à attendus grands seulement (résultat asymptotique, Q-A (a)) ; credibilite :
# intervalle bayésien de Laplace (bornes de wh_poisson), plus étroit à
# ajustement donné que sous quasi-Poisson, sans conséquence établie sur la
# couverture (#359, décision du mainteneur D-b (a) du 25/11/2026) ; variance :
# variance sous-évaluée, objet exigé (ex. « Var(X2) »), seule nature qui en
# prend un ; valeur_h0 : espérance ou variance sous H0 (i) dont le sens de
# l'écart n'est pas établi ; niveau : test dont le sens de l'erreur n'est pas
# établi ; ecart_minimal : theta_80 de l'homogénéité, sens de l'erreur selon
# que les contrats d'une même tête sont ou non dans un même segment (#374,
# M604, D6 (a)) ; brut_variance : variance de Kaplan-Meier ;
# contraste_segments : z de l'homogénéité par segment, sans objet, sens de
# l'erreur sur V_ss selon que les contrats d'une même tête sont ou non dans un
# même segment (#359, décision du mainteneur du 25/11/2026, avis d'actuary à
# l'étape (9) ; #374, M604, D7 (a)), texte construit comme celui de
# tests_segments, V_ss pouvant être surestimée pour des segments différents
# (#374, Q2, décision du mainteneur du 29/11/2026) ou sous-estimée (#462) ;
# tests_segments : p-valeurs et hypothèse nulle de l'homogénéité, sens de
# l'erreur selon la même condition (#374, M604, D6 (a) ; avis D4
# d'actuary-approfondi, commentaire 7164404732 de #374).
# Sous des segments différents, les trois textes ecart_minimal,
# contraste_segments et tests_segments nomment les deux sens d'erreur (#462,
# option (a), textes visés par le mainteneur le 06/12/2026, M748).
# Fondements, par nature : tests_segments, niveau conservateur ou
# anti-conservateur (résultat asymptotique), tiré de l'identité exacte de
# l'avis D4 (deux premiers moments, Poisson par tête à exposition fixée,
# cas (E2) et (E3)) ; sens anti-conservateur constaté en simulation par #402
# (tests/mesures/constat_segments_tete_homogeneite_e3.R, test global
# seulement) ; contraste_segments, V_ss surestimant ou sous-estimant la
# variance de O_s - A_s : résultat exact (mêmes moments, avis D4, (E2) et
# (E3)), sans constat de simulation ; ecart_minimal, theta_80 trop éloigné ou
# trop proche de 1 : résultat asymptotique (loi limite de T sous des
# alternatives locales ; spécification d'actuary-approfondi du 06/12/2026,
# étape (0′) de B51), avec un constat de simulation propre à cette
# spécification, hors #402 ; sous etat_de = "contrat", même structure de
# signes, en supposant des covariances positives ou nulles entre contrats
# d'une même tête et des marges de Poisson par contrat (même spécification) ;
# tests reste celle de la validation contre une table, dont les statistiques
# ne sont pas des contrastes entre segments. Définie dans le module brut, premier de ses
# appelants (ORDRE_MODULES), appelée à l'installation par les tables de
# statuts de brut, lissage, positionnement, validation et fermeture (une fois,
# par MENTION_INTERVALLE_FERMETURE, qui marque la chaîne UTF-8 avant paste() :
# R/fermeture.R, #443) ; chaîne non marquée, comme les littéraux auxquels elle
# est collée (le texte_moteur() de chaque table la marque).
# Cause selon le porteur de l'état de départ de la transition (#403 ;
# spécification d'actuary-approfondi, commentaire 7405982842 de #403 ; avis
# de forme F403, M696) : etat_de exigé, sans défaut, passé par son nom, pour
# les neuf natures hors brut_* ; interdit pour brut_* (textes valant sous les
# deux valeurs). Sous "tete", textes inchangés (décès partagé par les contrats
# d'une tête) ; sous "contrat" (transition du contrat, rachat), contrats
# d'une même tête supposés indépendants, conséquence de la nature sous une
# dépendance positive (tests, intervalle, credibilite, variance,
# ecart_minimal, contraste_segments, tests_segments), ou sous une dépendance
# de signe quelconque (valeur_h0, niveau). Domaine : ETATS_DE_MENTION, écrit
# ici sans lire TRANSITIONS (R/donnees.R) : sans champ Collate, les fichiers
# de R/ s'évaluent dans l'ordre alphabétique, brut.R avant donnees.R, et une
# lecture de TRANSITIONS lierait la validité de la fonction à la position du
# fichier appelant (couplage d'ordre caché, écarté par F403 (b)) ; la
# concordance avec TRANSITIONS$etat_de est un test unitaire.
mention_independance <- function(nature, objet = NULL, etat_de) {
  natures <- c("tests", "intervalle", "credibilite", "variance", "valeur_h0", "niveau", "ecart_minimal",
               "brut_intervalle", "brut_variance", "contraste_segments", "tests_segments")
  if (!is.character(nature) || length(nature) != 1L || !nature %in% natures)
    stop("mention_independance() : nature inconnue (erreur de programmation).", call. = FALSE)
  if (if (identical(nature, "variance")) !(is.character(objet) && length(objet) == 1L && !is.na(objet) && nzchar(objet))
      else !is.null(objet))
    stop("mention_independance() : objet exigé pour la nature variance, et pour elle seule (erreur de programmation).",
         call. = FALSE)
  brut <- startsWith(nature, "brut_")
  if (brut && !missing(etat_de))
    stop("mention_independance() : etat_de interdit pour les natures brut_* (erreur de programmation).", call. = FALSE)
  if (!brut && missing(etat_de))
    stop("mention_independance() : etat_de absent (erreur de programmation).", call. = FALSE)
  if (!brut && !etat_de_mention_admis(etat_de))
    stop(paste("mention_independance() : etat_de hors de la forme admise (character de longueur 1 sans attribut,",
               "valeur de ETATS_DE_MENTION) (erreur de programmation)."), call. = FALSE)
  consequence <- switch(nature,
    tests = paste("les tests sont anti-conservateurs à attendus grands (résultat asymptotique), l'erreur de niveau",
                  "étant de sens non établi en général à petits attendus"),
    intervalle = paste("l'intervalle est trop étroit à attendus grands (résultat asymptotique), l'écart de",
                       "couverture étant de sens non établi en général à petits attendus"),
    credibilite = paste("l'intervalle, à ajustement donné, est plus étroit que sous un modèle de quasi-Poisson",
                        "(demi-largeur sur l'échelle de theta divisée par la racine du facteur de sur-dispersion), sans",
                        "conséquence établie sur la couverture"),
    variance = paste(objet, "est sous-estimée"),
    valeur_h0 = "la valeur sous H0 (i) diffère de celle de la loi réelle, dans un sens non établi en général",
    niveau = "le niveau n'est plus garanti",
    ecart_minimal = paste("theta_80 est trop proche de 1 (écart minimal détectable sous-estimé) si les contrats d'une",
                          "même tête sont dans un même segment, l'erreur étant de sens non établi en général (theta_80",
                          "trop éloigné de 1 dans certains cas, trop proche de 1 dans d'autres) si des contrats d'une",
                          "même tête sont dans des segments différents"),
    brut_intervalle = paste("l'intervalle trop étroit à grand nombre attendu d'événements (résultat asymptotique),",
                            "l'écart de couverture étant de sens non établi en général à petit nombre attendu"),
    brut_variance = "la variance trop faible",
    contraste_segments = paste("V_ss sous-estime la variance de O_s - A_s à attendus grands si les contrats d'une",
                               "même tête sont dans un même segment (résultat asymptotique), l'erreur de V_ss",
                               "étant de sens non établi en général à petits attendus, ou si des contrats d'une",
                               "même tête sont dans des segments différents (V_ss la surestimant alors dans",
                               "certains cas, la sous-estimant dans d'autres)"),
    tests_segments = paste("les tests sont anti-conservateurs à attendus grands si les contrats d'une même tête sont",
                           "dans un même segment (résultat asymptotique), l'erreur de niveau étant de sens non établi en",
                           "général à petits attendus, ou si des contrats d'une même tête sont dans des segments",
                           "différents (tests alors conservateurs dans certains cas, anti-conservateurs dans",
                           "d'autres)"))
  prefixe <- "unités d'observation indépendantes ; sous l'unité contrat,"
  if (brut)
    paste(prefixe, "les contrats d'une même tête sont supposés indépendants (une dépendance positive rend",
          consequence, "; relevé tetes_multi_contrats de l'étape donnees)")
  else if (identical(etat_de, "tete")) paste(prefixe, "les décès sont sur-dispersés et", consequence)
  else if (nature %in% c("valeur_h0", "niveau"))
    paste(prefixe, "les contrats d'une même tête sont supposés indépendants (relevé tetes_multi_contrats de l'étape",
          "donnees) ; s'ils sont dépendants, quel que soit le signe de la dépendance,", consequence)
  else paste(prefixe, "les contrats d'une même tête sont supposés indépendants (relevé tetes_multi_contrats de l'étape",
             "donnees) ; s'ils sont positivement dépendants, les événements de la transition sont sur-dispersés et",
             consequence)
}

# Jeux de textes par porteur de l'état de départ (#403, F403 (b) à (d)) :
# domaine ETATS_DE_MENTION (valeurs de TRANSITIONS$etat_de, concordance
# contrôlée par test) ; etat_de_mention_admis() : forme d'etat_de (character
# de longueur 1, sans attribut, non NA, valeur du domaine ; garde de
# evaluer_motifs(), R/donnees.R, hors l'appartenance à TRANSITIONS) ;
# jeux_par_etat_de() : constructeur unique d'un jeu (liste nommée par le
# domaine), qui appelle construire(etat_de) une fois par valeur, à
# l'installation ; selon_etat_de() : sélecteur unique, seule fonction du
# package qui indexe un jeu (un [[ sur une valeur fautive rendrait NULL en
# silence), même garde plus l'appartenance aux noms du jeu. etat_de entre une
# fois par étape, depuis p$transition$etat_de (construire_table()).
ETATS_DE_MENTION <- c("tete", "contrat")
etat_de_mention_admis <- function(etat_de)
  is.character(etat_de) && length(etat_de) == 1L && is.null(attributes(etat_de)) && !is.na(etat_de) &&
    etat_de %in% ETATS_DE_MENTION
jeux_par_etat_de <- function(construire)
  stats::setNames(lapply(ETATS_DE_MENTION, construire), ETATS_DE_MENTION)
selon_etat_de <- function(jeu, etat_de) {
  if (missing(etat_de))
    stop("selon_etat_de() : etat_de absent (erreur de programmation).", call. = FALSE)
  if (!etat_de_mention_admis(etat_de))
    stop(paste("selon_etat_de() : etat_de hors de la forme admise (character de longueur 1 sans attribut,",
               "valeur de ETATS_DE_MENTION) (erreur de programmation)."), call. = FALSE)
  if (!is.list(jeu) || !identical(names(jeu), ETATS_DE_MENTION))
    stop("selon_etat_de() : jeu non construit par jeux_par_etat_de() (erreur de programmation).", call. = FALSE)
  jeu[[etat_de]]
}

# Vocabulaire des événements de la transition dans les textes de statut et
# les hypothèses (#460 ; spécification d'actuary-approfondi du 06/12/2026,
# visa d'actuary, M749), étendu au rapport figé et aux messages (#479 ;
# spécification d'actuary-approfondi, commentaire 7462753414 de l'issue) :
# source unique, indexée par le porteur de l'état de départ, lue à
# l'installation par les jeux (jeux_par_etat_de()) de l'homogénéité, de la
# validation (positionnee, lissee), du lissage (wh_quadratique, wh_poisson)
# et des mentions du rapport figé (MENTIONS_RAPPORT_PAR_ETAT_DE), et à
# l'exécution par les messages du lissage et du positionnement
# (mot_transition()). Formes : pluriel (« des décès »), singulier (« un
# décès », « sans décès », « 0,2 décès attendu »), age_moyen, de_pluriel
# (« le nombre de décès »), de_singulier (« l'absence de décès »), force
# (« la force de mortalité »), mortalite (« la mortalité du segment »),
# probabilites (« les probabilités de décès »), mortalite_nulle (« une table à
# mortalité nulle ») et a_mortalite_reelle (« inférieure à la mortalité
# réelle ») ; l'élision (« d'événements ») et l'article (« l'intensité de
# transition ») sont dans la forme. Sous "tete", mots inchangés (textes du
# décès identiques au bit) ; sous "contrat", événements de la transition et
# intensité de transition (CONTEXT.md), jamais « force de mortalité ».
VOCABULAIRE_TRANSITION <- list(
  tete = c(pluriel = "décès", singulier = "décès", age_moyen = "l'âge moyen au décès", de_pluriel = "de décès",
           de_singulier = "de décès", force = "la force de mortalité", mortalite = "la mortalité",
           probabilites = "probabilités de décès", mortalite_nulle = "mortalité nulle",
           a_mortalite_reelle = "à la mortalité réelle"),
  contrat = c(pluriel = "événements de la transition", singulier = "événement de la transition",
              age_moyen = "l'âge moyen à l'événement", de_pluriel = "d'événements de la transition",
              de_singulier = "d'événement de la transition", force = "l'intensité de transition",
              mortalite = "l'intensité de transition", probabilites = "probabilités de transition",
              mortalite_nulle = "probabilité de transition nulle", a_mortalite_reelle = "au taux réel de la transition"))
# Gardes communes de vocabulaire_transition() et mot_transition(), dans cet
# ordre : forme (nom de VOCABULAIRE_TRANSITION), etat_de présent, etat_de de
# forme admise (même garde que selon_etat_de(), domaine ETATS_DE_MENTION,
# concordance avec TRANSITIONS$etat_de contrôlée par test) ; `fonction`
# préfixe l'erreur de programmation.
garder_vocabulaire <- function(forme, etat_de, fonction) {
  if (!is.character(forme) || length(forme) != 1L || is.na(forme) ||
      !forme %in% names(VOCABULAIRE_TRANSITION[["tete"]]))
    stop(paste0(fonction, "() : forme inconnue (erreur de programmation)."), call. = FALSE)
  if (missing(etat_de))
    stop(paste0(fonction, "() : etat_de absent (erreur de programmation)."), call. = FALSE)
  if (!etat_de_mention_admis(etat_de))
    stop(paste0(fonction, "() : etat_de hors de la forme admise (character de longueur 1 sans attribut, valeur de ",
                "ETATS_DE_MENTION) (erreur de programmation)."), call. = FALSE)
  if (!etat_de %in% names(VOCABULAIRE_TRANSITION))
    stop(paste0(fonction, "() : etat_de sans vocabulaire (erreur de programmation)."), call. = FALSE)
  invisible(TRUE)
}
# Mot de la forme `forme` sous etat_de, pour les textes construits à
# l'installation. Chaîne non marquée, comme les littéraux auxquels elle est
# collée (le texte_moteur() de chaque table ou de chaque lecture la marque).
vocabulaire_transition <- function(forme, etat_de) {
  garder_vocabulaire(forme, etat_de, "vocabulaire_transition")
  VOCABULAIRE_TRANSITION[[etat_de]][[forme]]
}
# Même mot, marqué UTF-8, pour les messages de refus et d'avertissement :
# aide de message (tests/controles/messages_refus.R, AIDES), insérée par %s
# dans un gabarit constant de formuler() (#479, spécification, § 3, point 4).
mot_transition <- function(forme, etat_de) {
  garder_vocabulaire(forme, etat_de, "mot_transition")
  texte_moteur(VOCABULAIRE_TRANSITION[[etat_de]][[forme]])
}

# Régime et indépendance des intervalles en montants, communs aux statuts de la
# table poisson_pondere et des étapes qui agrègent des montants (ADR 0027,
# annotation du 24/12/2026, (b) ; #632 ; textes d'actuary).
REGIME_MONTANTS <- "asymptotique (plus grand montant au carré négligeable devant la variance de D^w)"
INDEP_MONTANTS <- "unités d'observation indépendantes (les têtes ; les contrats, sans identifiant de tête)"

# Statut de chaque grandeur restituée (A.1, A.3 ; E2.14, E2.20), une ligne par
# (estimateur, grandeur, intervalle) ; « E^c fixe » et « E^i fixe » réservés
# aux intervalles exacts (avis d'actuary sur la reprise de #14). Mention
# d'indépendance des unités (#159) en fin de statut des seules lignes qui
# affirment une loi (intervalles, variance ; marqueur commun « unités
# d'observation indépendantes »), jamais sur une estimation ponctuelle ; la
# ligne d'intervalle de Kaplan-Meier porte la même mention (nature
# brut_intervalle ; avis d'actuary sur #359, Q1) ; loi_supposee n'en porte pas.
# Lignes poisson_pondere (#627) après les treize autres ; textes d'actuary.
STATUTS_BRUT <- local({
  indep_int <- mention_independance("brut_intervalle")
  indep_var <- mention_independance("brut_variance")
  # Taux pondérés par les montants (E2.8 ; ADR 0027, point 8.4) : jamais le
  # vocabulaire des intervalles de l'estimateur poisson. Marqueur
  # d'indépendance sans la suite de mention_independance("brut_intervalle"),
  # établie à grand nombre d'événements, non sous le régime des montants.
  regime_pond <- REGIME_MONTANTS
  indep_pond <- INDEP_MONTANTS
  loi_pond <- c(
    paste("D^w somme des montants d'événements de Poisson indépendants, de loi approchée par une loi gamma de",
          "mêmes moyenne et variance estimées"),
    paste("D^w somme des montants d'événements de Poisson indépendants, ln(D^w / E^w) de loi approchée par une",
          "loi normale"))
  pondere <- data.frame(
    estimateur = rep("poisson_pondere", 8L),
    grandeur = c(rep("taux", 3L), rep("probabilite", 3L), "concentration_montant", "deces_effectifs"),
    intervalle = c(rep(c("sans objet (estimation ponctuelle)", "gamma de Fay-Feuer", "asymptotique"), 2L),
                   rep("sans objet (grandeur descriptive)", 2L)),
    statut = c(
      paste("estimateur des moments (équation d'estimation) : D^w / E^w ; convergent pour la moyenne des",
            "intensités pondérée par les montants exposés ; ce n'est pas un maximum de vraisemblance"),
      paste(regime_pond, ": quantiles gamma de mêmes moyenne et variance estimées, borne supérieure augmentée",
            "du plus grand montant ; à montants par unité d'observation tous égaux, coïncide avec l'intervalle",
            "par quantiles gamma de l'estimateur poisson ; hors de ce régime, couverture non garantie, le plus souvent",
            "supérieure au niveau (constat de simulation), des cas de couverture inférieure étant connus ;",
            indep_pond),
      paste(regime_pond, "; non défini à D = 0 ; hors de ce régime, l'intervalle peut être beaucoup trop",
            "étroit quand les montants sont dispersés (constat de simulation) ;", indep_pond),
      paste("estimateur des moments : image du taux pondéré par q = 1 - exp(-mu), force constante sur la",
            "cellule entière ; probabilité associée à la moyenne pondérée des intensités, supérieure ou égale",
            "à la moyenne, de mêmes poids, des probabilités individuelles (égalité si les intensités sont",
            "égales) ; ce n'est pas un maximum de vraisemblance"),
      paste("asymptotique (transformation croissante des bornes de Fay-Feuer du taux : même couverture, même",
            "régime, mêmes réserves) ;", indep_pond),
      paste("asymptotique (transformation croissante des bornes log-normales du taux : même couverture, même",
            "régime, mêmes réserves) ; non défini à D = 0 ;", indep_pond),
      paste("descriptif : carré du plus grand montant de la cellule rapporté à la variance estimée de D^w ;",
            "d'autant plus petit que le régime asymptotique des deux intervalles est proche ; peut dépasser 1",
            "(plus grand montant exposé sans événement) ; aucun seuil ; non défini à D = 0"),
      paste("descriptif : nombre d'événements de même montant qui donnerait à D^w le même coefficient de",
            "variation estimé ; trompeur tant qu'aucun des plus grands montants exposés n'est celui d'un",
            "événement (lire concentration_montant) ; aucun seuil ; non défini à D = 0")),
    loi_supposee = c(
      paste("aucune loi ; montants connus avant l'exposition qu'ils pondèrent, troncature à gauche et censure",
            "non informatives ; intensités pouvant différer d'une tête à l'autre"),
      loi_pond,
      paste("aucune loi ; hypothèses du taux pondéré, et force de chaque tête constante dans la cellule"),
      loi_pond,
      rep("sans objet", 2L)),
    calcul = c(
      "D^w / E^w",
      paste("[G^-1(alpha/2 ; y^2/v, v/y), G^-1(1 - alpha/2 ; (y + w)^2/(v + w^2), (v + w^2)/(y + w))] / E^w,",
            "G^-1(p ; a, b) quantile d'ordre p de la loi gamma de forme a et d'échelle b, y = D^w,",
            "v = somme_carres_montants, w = montant_maximal ; borne inférieure 0 si D = 0, la borne supérieure",
            "valant alors -ln(alpha/2) w / E^w ; approximation numérique (qgamma)"),
      paste("taux exp(-+ z sqrt(v) / y), y = D^w, v = somme_carres_montants : normal sur l'échelle de log mu ;",
            "z = qnorm(alpha/2, lower.tail = FALSE)"),
      "-expm1(-taux)",
      "1 - exp(-borne), par -expm1(-borne)",
      "1 - exp(-borne), par -expm1(-borne)",
      "w^2 / v, w = montant_maximal, v = somme_carres_montants",
      "(D^w)^2 / v, v = somme_carres_montants"),
    stringsAsFactors = FALSE)
  decomptes <- data.frame(
    estimateur = c(rep("poisson", 6L), rep("binomial", 3L), rep("kaplan_meier", 4L)),
    grandeur = c(rep("taux", 3L), rep("probabilite", 3L), rep("taux", 3L), "taux", "variance", "taux", "taux"),
    intervalle = c(rep(c("sans objet (estimation ponctuelle)", "exact", "asymptotique"), 3L),
                   "sans objet (estimation ponctuelle)", "sans objet (estimation ponctuelle)", "asymptotique",
                   "exact"),
    statut = c(
      "résultat exact : maximum de vraisemblance du modèle à force constante dans la cellule",
      paste("exact sous la loi supposée : couverture >= niveau pour tout mu, E^c tenue pour fixe ;",
            "sous le modèle de survie (E^c aléatoire), couverture seulement asymptotique", ";",
            indep_int),
      paste("asymptotique (mu E^c -> infini) ; non défini à D = 0 ;", indep_int),
      paste("résultat exact : image du maximum de vraisemblance par q = 1 - exp(-mu) (invariance du",
            "maximum de vraisemblance), force constante sur la cellule entière"),
      paste("exact sous la loi supposée (transformation croissante des bornes exactes du taux :",
            "couverture identique) ;", indep_int),
      paste("asymptotique (transformation croissante des bornes asymptotiques du taux : même",
            "régime) ; non défini à D = 0 ;", indep_int),
      paste("estimateur des moments : E[D] = q E[E^i] exactement sous l'hypothèse de répartition ;",
            "convergent ; non sans biais à effectif fini"),
      paste("exact sous la loi supposée pour une cellule observée entière (sans entrée ni censure, E^i",
            "entier) ; avec une entrée ou une censure dans la cellule, couverture non établie, même si",
            "E^i est entier (prolongement continu de la formule exacte si E^i n'est pas entier) ;",
            indep_int),
      paste("asymptotique (E^i q(1-q) -> infini) pour une cellule observée entière ; avec une entrée ou",
            "une censure dans la cellule, couverture non établie ; non défini à D = 0 et à D = E^i ;",
            indep_int),
      paste("résultat exact : maximum de vraisemblance non paramétrique (risques discrets aux instants",
            "d'événement) ; non sans biais à effectif fini"),
      paste("asymptotique (méthode delta sur log P, ensemble à risque -> infini sur toute la cellule) ;",
            "non définie à q = 0 et q = 1 ;", indep_var),
      paste("asymptotique (ensemble à risque -> infini sur toute la cellule) ; non défini à q = 0 et q = 1 ;", indep_int),
      paste("aucun : non restitué (sous troncature et censure, D ne suit aucune loi binomiale)")),
    loi_supposee = c(
      rep(c("force constante dans la cellule (vraisemblance de survie, proportionnelle à celle de Poisson)",
            "D ~ Poisson(mu E^c), E^c fixe", "D ~ Poisson(mu E^c)"), 2L),
      "répartition _(1-t)q_(x+t) = (1 - t) q_x dans la cellule, censure indépendante",
      "D ~ Bin(E^i, q), E^i fixe", "D ~ Bin(E^i, q)",
      rep(paste("troncature à gauche et censure non informatives, unités indépendantes ; aucune",
                "hypothèse de répartition dans la cellule"), 3L),
      "sans objet"),
    calcul = c(
      "D / E^c",
      paste("[G_D^-1(alpha/2), G_(D+1)^-1(1 - alpha/2)] / E^c, G_k loi gamma de forme k et",
            "d'échelle 1 ; borne inférieure 0 si D = 0 ; approximation numérique (qgamma)"),
      "taux exp(-+ z / sqrt(D)) : normal sur l'échelle de log mu ; z = qnorm(alpha/2, lower.tail = FALSE)",
      "-expm1(-taux)",
      "1 - exp(-borne), par -expm1(-borne)",
      "1 - exp(-borne), par -expm1(-borne)",
      "D / E^i",
      paste("[B^-1_(D, E^i - D + 1)(alpha/2), B^-1_(D+1, E^i - D)(1 - alpha/2)], B loi bêta ;",
            "0 si D = 0, 1 si D = E^i ; approximation numérique (qbeta)"),
      paste("plogis(qlogis(q) -+ z sqrt(1/D + 1/(E^i - D))) : normal sur l'échelle de logit q ;",
            "z = qnorm(alpha/2, lower.tail = FALSE)"),
      "-expm1(sum(log1p(-d/r))) sur les instants d'événement de la cellule",
      "P^2 Sigma, P = exp(sum(log1p(-d/r))) = 1 - q, Sigma = sum d / (r (r - d)) en double",
      paste("plogis(qlogis(q) -+ z sqrt(Sigma) / q) : normal sur l'échelle de logit q, Var(logit q) ~ Sigma / q^2 ;",
            "z = qnorm(alpha/2, lower.tail = FALSE)"),
      "sans objet"),
    stringsAsFactors = FALSE)
  rbind(decomptes, pondere)
})

# Ajouts au statut des lignes poisson_pondere sans identifiant de tête (ADR
# 0027, point 6.6 ; textes d'actuary), collés à l'exécution par
# statuts_ponderes() : aux quatre lignes d'intervalle, et aux deux grandeurs
# descriptives ; aucun aux estimations ponctuelles, où les carrés n'entrent pas.
AJOUT_PONDERE_SANS_TETE <- c(
  intervalle = "; carrés sommés par contrat : variance sous-estimée si une tête a plusieurs contrats",
  concentration_montant = paste("; carrés et plus grand montant pris par contrat : si une tête a plusieurs contrats,",
                                "valeur différente de celle par tête, dans un sens non établi en général"),
  deces_effectifs = "; carrés sommés par contrat : valeur surestimée si une tête a plusieurs contrats")

# Lignes poisson_pondere de STATUTS_BRUT, retenues sous une pondération par les
# montants seulement (ADR 0027, point 8.4). par_tete : montants d'une même tête
# sommés (recette$montants_par_tete) ; sinon, ajouts de AJOUT_PONDERE_SANS_TETE.
statuts_ponderes <- function(par_tete) {
  s <- STATUTS_BRUT[STATUTS_BRUT$estimateur == "poisson_pondere", , drop = FALSE]
  if (par_tete) return(s)
  cle <- ifelse(startsWith(s$intervalle, "sans objet"), s$grandeur, "intervalle")
  k <- which(cle %in% names(AJOUT_PONDERE_SANS_TETE))
  s$statut[k] <- paste0(s$statut[k], " ", AJOUT_PONDERE_SANS_TETE[cle[k]])
  s
}

# Autres textes de statut communs aux étapes qui agrègent des montants (#632 ;
# textes d'actuary du 24/12/2026, sans chiffre de simulation) : réserves hors du
# régime de chaque intervalle ; SANS_TETE, ajouts sans identifiant de tête, par
# grandeur (`bornes` : toute borne en montants produite) ; NON_CALCULE, statut
# d'une grandeur en décomptes non calculée sous pondération ;
# statuts_sommes_montants() : sommes et descriptifs d'un groupe, `ou` disant ses
# cellules.
HORS_REGIME_FF <- paste("hors de ce régime, couverture non garantie, le plus souvent supérieure au niveau (constat de",
                        "simulation), des cas de couverture inférieure étant connus ;")
HORS_REGIME_LN <- paste("hors de ce régime, l'intervalle peut être beaucoup trop étroit quand les montants sont dispersés",
                        "(constat de simulation) ; non défini à D = 0 ;")
SANS_TETE <- c(
  bornes = paste("; carrés sommés par contrat : variance sous-estimée si une tête a plusieurs contrats ; la couverture de",
                 "l'intervalle peut alors être nettement inférieure au niveau (constat de simulation), d'autant plus que",
                 "les contrats d'une même tête sont nombreux"),
  somme_carres_montants = "; carrés sommés par contrat : variance sous-estimée si une tête a plusieurs contrats",
  AJOUT_PONDERE_SANS_TETE[c("concentration_montant", "deces_effectifs")])
NON_CALCULE <- paste("non calculé : construction pondérée par les montants ; grandeur établie sur des décomptes, à lire dans",
                     "une construction sans le rôle « montant »")
statuts_sommes_montants <- function(ou) c(
  evenements = paste0("descriptif : D, nombre d'événements ", ou, ", non pondéré"),
  evenements_ponderes = paste("descriptif : D^w, somme des montants des événements", ou),
  somme_carres_montants = paste("descriptif : V, somme des carrés des montants des événements", ou,
                                "; estime la variance de D^w"),
  montant_maximal = paste("descriptif : w_M, plus grand montant", ou, "(maximum des cellules, jamais leur somme)"),
  concentration_montant = paste("descriptif : w_M^2 / V ; d'autant plus petit que le régime asymptotique est proche ;",
                                "peut dépasser 1 (plus grand montant exposé sans événement) ; aucun seuil ; NA à D = 0"),
  deces_effectifs = paste("descriptif : (D^w)^2 / V, nombre d'événements de même montant qui donnerait à D^w le même",
                          "coefficient de variation estimé ; trompeur tant qu'aucun des plus grands montants exposés",
                          "n'est celui d'un événement ; aucun seuil ; NA à D = 0"))

# Contrôle les paramètres propres à l'étape `brut` (valeurs ; les noms sont
# contrôlés par valider_plan()). par_annee : paramètre de l'étape
# `exposition`, déjà contrôlé par controler_parametres_exposition(). Forme
# exacte (#23, forme_exacte()) : type de base exact, aucun attribut (ni
# names, ni dim, ni classe), sinon refus sous le motif du paramètre. Rend
# TRUE, invisible.
controler_parametres_brut <- function(estimateurs, niveau, par_annee) {
  if (!forme_exacte(estimateurs, "character") || !length(estimateurs) || anyNA(estimateurs) ||
      anyDuplicated(estimateurs))
    refuser("brut", "estimateurs_invalides",
            formuler(paste("Les estimateurs doivent être un vecteur de chaînes non vide, sans attribut,",
                           "sans doublon ni NA, pris dans %s."),
                     liste_guillemets(ESTIMATEURS_BRUT)),
            list(estimateurs = estimateurs))
  inconnus <- setdiff(estimateurs, ESTIMATEURS_BRUT)
  if (length(inconnus))
    refuser("brut", "estimateur_inconnu",
            formuler("Estimateur(s) inconnu(s) %s (estimateurs disponibles : %s).",
                     liste_guillemets(inconnus), liste_guillemets(ESTIMATEURS_BRUT)),
            list(estimateur = inconnus))
  # Double nu, sans attribut (ni dim, ni names, ni classe).
  if (!niveau_admis(niveau))
    refuser("brut", "niveau_invalide",
            formuler(paste("Le niveau de confiance doit \u00eatre un nombre (double) unique, sans attribut, fini,",
                           "strictement sup\u00e9rieur \u00e0 0 et au plus \u00e9gal \u00e0 1 \u2212 2\u207b\u2075\u00b2",
                           "(0,9999999999999998) : entre cette valeur et 1, (1 + niveau)/2 s'arrondit \u00e0 1 en double pr\u00e9cision",
                           "et, dans certaines \u00e9tapes, une borne d'intervalle ne serait plus celle du niveau d\u00e9clar\u00e9.")),
            list(niveau = niveau))
  if ("binomial" %in% estimateurs && isTRUE(par_annee))
    refuser("brut", "binomial_par_annee",
            formuler(paste("Estimateur binomial refusé sous découpage par année (par_annee = TRUE) : l'exposition",
                           "initiale n'est pas produite sous par_annee, et une cellule âge x année ne couvre pas",
                           "une année d'âge entière, si bien que q_x n'y est pas défini.")),
            list(estimateur = "binomial", par_annee = par_annee))
  if ("kaplan_meier" %in% estimateurs && isTRUE(par_annee))
    refuser("brut", "kaplan_meier_par_annee",
            formuler(paste("Estimateur de Kaplan-Meier refusé sous découpage par année (par_annee = TRUE) : une",
                           "cellule âge x année ne couvre pas une année d'âge entière ; q_x n'y est pas défini.")),
            list(estimateur = "kaplan_meier", par_annee = par_annee))
  invisible(TRUE)
}

# Estimateur de Poisson (A.1, A.3) : D entiers, E expositions centrales,
# 0 < niveau <= 1 - 2^-52 (niveau_admis()). Rend une liste de vecteurs de
# même longueur : taux, quatre bornes, etat. Exposition nulle : NA, état
# exposition_nulle (D = 0) ou evenement_sans_exposition (D > 0, maximum de
# vraisemblance infini).
taux_poisson <- function(D, E, niveau) {
  n <- length(D)
  alpha <- 1 - niveau
  z <- stats::qnorm(alpha / 2, lower.tail = FALSE)
  etat <- rep("defini", n)
  etat[!(E > 0) & D == 0L] <- "exposition_nulle"
  etat[!(E > 0) & D > 0L] <- "evenement_sans_exposition"
  d <- etat == "defini"
  k <- d & D > 0L
  taux <- inf_e <- sup_e <- inf_a <- sup_a <- rep(NA_real_, n)
  taux[d] <- D[d] / E[d]
  inf_e[d] <- 0
  inf_e[k] <- stats::qgamma(alpha / 2, D[k]) / E[k]
  sup_e[d] <- stats::qgamma(alpha / 2, D[d] + 1, lower.tail = FALSE) / E[d]
  # Normal sur l'échelle de log mu, Var(log mu) ~ 1/D : non défini à D = 0.
  inf_a[k] <- taux[k] * exp(-z / sqrt(D[k]))
  sup_a[k] <- taux[k] * exp(z / sqrt(D[k]))
  list(taux = taux, borne_inf_exacte = inf_e, borne_sup_exacte = sup_e,
       borne_inf_asymptotique = inf_a, borne_sup_asymptotique = sup_a, etat = etat)
}

# Loi gamma de mêmes moyenne et variance estimées qu'une somme de montants
# d'événements y = D^w, v = somme de leurs carrés ; avec w = w_M, loi augmentée du
# plus grand montant (borne supérieure de Fay-Feuer), de forme 1 et d'échelle w à
# y = 0, sans passer par w^2. Vecteurs ; rend list(forme, echelle). Extraite de
# taux_poisson_pondere() (ADR 0027, annotation du 24/12/2026, (b) ; #632), à
# valeurs inchangées.
loi_gamma_montants <- function(y, v, w = NULL) {
  if (is.null(w)) return(list(forme = y^2 / v, echelle = v / y))
  forme <- (y + w)^2 / (v + w^2)
  echelle <- (v + w^2) / (y + w)
  nul <- y == 0
  forme[nul] <- 1
  echelle[nul] <- w[nul]
  list(forme = forme, echelle = echelle)
}

# Taux pondéré par les montants (E2.8 ; ADR 0027, point 8.3 ; avis d'actuary du
# 23/12/2026, § 5), par cellule : D événements (entiers), Dw = D^w somme de leurs
# montants, Ew = E^w exposition centrale pondérée, V somme des carrés des
# montants des événements, wM plus grand montant de la cellule ; niveau comme
# taux_poisson(). Valeurs supposées dans la plage de
# controler_plage_ponderation() ou, pour un groupe de cellules et A^w à la place
# de E^w (rapport D^w / A^w ; #632), de controler_sommes_montants() (module
# exposition). Rend une liste de vecteurs
# de même longueur : taux D^w / E^w ; bornes de Fay-Feuer (quantiles gamma de
# mêmes moyenne et variance estimées, plus grand montant ajouté à la borne
# supérieure) ; bornes asymptotiques (log-normales, NA à D = 0) ;
# concentration_montant (wM^2 / V) et deces_effectifs (D^w^2 / V), NA à D = 0,
# définies même sans exposition ; etat, sur E^w. Les deux intervalles sont
# asymptotiques (STATUTS_BRUT).
# À D = 0, borne inférieure 0 et borne supérieure -ln(alpha/2) wM / E^w, valeur
# de la formule générale (forme 1, échelle wM), sans passer par wM^2, nul en
# double pour un montant infime.
taux_poisson_pondere <- function(D, Dw, Ew, V, wM, niveau) {
  n <- length(D)
  alpha <- 1 - niveau
  z <- stats::qnorm(alpha / 2, lower.tail = FALSE)
  etat <- rep("defini", n)
  etat[!(Ew > 0) & D == 0L] <- "exposition_nulle"
  etat[!(Ew > 0) & D > 0L] <- "evenement_sans_exposition"
  d <- etat == "defini"
  k <- d & D > 0L
  nul <- d & D == 0L
  taux <- inf_f <- sup_f <- inf_a <- sup_a <- concentration <- effectifs <- rep(NA_real_, n)
  taux[d] <- Dw[d] / Ew[d]
  inf_f[nul] <- 0
  sup_f[nul] <- -log(alpha / 2) * wM[nul] / Ew[nul]
  y <- Dw[k]; v <- V[k]; w <- wM[k]
  g <- loi_gamma_montants(y, v)
  h <- loi_gamma_montants(y, v, w)
  inf_f[k] <- stats::qgamma(alpha / 2, g$forme) * g$echelle / Ew[k]
  sup_f[k] <- stats::qgamma(alpha / 2, h$forme, lower.tail = FALSE) * h$echelle / Ew[k]
  # Normal sur l'échelle de log mu, Var(log mu) ~ V / D^w^2.
  inf_a[k] <- taux[k] * exp(-z * sqrt(v) / y)
  sup_a[k] <- taux[k] * exp(z * sqrt(v) / y)
  e <- D > 0L
  concentration[e] <- wM[e]^2 / V[e]
  effectifs[e] <- Dw[e]^2 / V[e]
  list(taux = taux, borne_inf_fay_feuer = inf_f, borne_sup_fay_feuer = sup_f,
       borne_inf_asymptotique = inf_a, borne_sup_asymptotique = sup_a,
       concentration_montant = concentration, deces_effectifs = effectifs, etat = etat)
}

# Estimateur binomial (A.1, A.3) : D entiers, Ei expositions initiales,
# 0 < niveau <= 1 - 2^-52 (niveau_admis()), tolerance (|Ei - D| <= tolerance :
# le calcul prend Ei := D). Rend la même liste que taux_poisson(), plus
# effectif_egal : cellules définies où D = E^i > 0 (q = 1), celles-là mêmes
# où les bornes asymptotiques sont NA faute de D < E^i. Ei = 0 (D = 0) : état
# exposition_nulle ; Ei < D : état effectif_inferieur_aux_evenements (le
# modèle binomial ne s'applique pas). Les deux intervalles supposent D ~
# Bin(E^i, q), ce qui ne vaut que pour une cellule observée entière (sans
# entrée ni censure, E^i entier) ; avec une entrée ou une censure dans la
# cellule, couverture non établie, même si E^i est entier ; Ei non entier :
# prolongement continu de la formule exacte (STATUTS_BRUT, #31).
taux_binomial <- function(D, Ei, niveau, tolerance) {
  n <- length(D)
  alpha <- 1 - niveau
  z <- stats::qnorm(alpha / 2, lower.tail = FALSE)
  N <- Ei
  egal <- abs(Ei - D) <= tolerance
  N[egal] <- D[egal]
  etat <- rep("defini", n)
  etat[N < D] <- "effectif_inferieur_aux_evenements"
  etat[!(N > 0) & D == 0L] <- "exposition_nulle"
  d <- etat == "defini"
  k <- d & D > 0L
  m <- d & D < N
  a <- k & m
  taux <- inf_e <- sup_e <- inf_a <- sup_a <- rep(NA_real_, n)
  taux[d] <- D[d] / N[d]
  inf_e[d] <- 0
  inf_e[k] <- stats::qbeta(alpha / 2, D[k], N[k] - D[k] + 1)
  sup_e[d] <- 1
  sup_e[m] <- stats::qbeta(alpha / 2, D[m] + 1, N[m] - D[m], lower.tail = FALSE)
  # Normal sur l'échelle de logit q, Var(logit q) ~ 1/D + 1/(E^i - D) : non
  # défini à D = 0 et à D = E^i.
  l <- stats::qlogis(taux[a])
  s <- z * sqrt(1 / D[a] + 1 / (N[a] - D[a]))
  inf_a[a] <- stats::plogis(l - s)
  sup_a[a] <- stats::plogis(l + s)
  list(taux = taux, borne_inf_exacte = inf_e, borne_sup_exacte = sup_e,
       borne_inf_asymptotique = inf_a, borne_sup_asymptotique = sup_a, etat = etat,
       effectif_egal = k & !m)
}

# Estimateur de Kaplan-Meier sur l'âge (#15, A.1 à A.7), par cellule de la
# table d'exposition.
#   observations : fenêtres transmises par l'étape `exposition` (objet
#                  fenetres_exposition, construire_table(), #38) ou, en
#                  appel direct, observations de l'étape `donnees`
#                  (data.frame) ;
#   exposition   : table de l'étape `exposition`, appariée par clé (segment,
#                  âge), quel que soit l'ordre de ses lignes ;
#   segmentation : champ du plan, validé par valider_plan() (#82) ;
#   p            : valeurs validées de la transition, de la période et du
#                  délai (valeurs_parametres_donnees(), transmises par
#                  construire_table(), #82) ;
#   convention   : convention d'âge retenue par l'étape `exposition` ;
#   niveau       : niveau de confiance de l'intervalle asymptotique ;
#   parametres_exposition : paramètres de l'étape `exposition`
#                  (fin_effective, transition), contrôlés à l'égalité exacte
#                  contre la période et la transition de p.
# Rend list(table, sauts, diagnostics) : table aux lignes et dans l'ordre de
# la table d'exposition (clés, age, evenements, instants_evenement, taux,
# variance, borne_inf_asymptotique, borne_sup_asymptotique, etat) ; sauts,
# une ligne par (segment, instant d'événement), triée par segment puis par
# instant.
# Fenêtres et événements : ceux de calculer_exposition() lorsqu'ils sont
# transmis ; recalculés par fenetres_observations() (T5) et
# segments_observations(), à l'identique de calculer_exposition(),
# seulement en appel direct sur un data.frame ;
# observation retenue : a < b, ou un
# événement (a <= s = b). Calcul en O(n log n) : r(t) = #{K_a <= t} -
# #{K_b < t} par findInterval() ; couverture, union des [K_a, K_b) non
# vides, par cummax().
taux_kaplan_meier <- function(observations, exposition, segmentation, p, convention, niveau,
                              parametres_exposition) {
  # Garde (#22, #82) : la segmentation est contrôlée en amont (valider_plan()
  # sous construire_table()) ; ce garde protège l'appel direct de cette
  # fonction et de calculer_taux_bruts() sur son chemin Kaplan-Meier ; les
  # autres estimateurs ne sont pas gardés. Un doublon donnerait une table à
  # colonne parasite (sexe.1), non un refus.
  if (anyDuplicated(segmentation))
    stop("taux_kaplan_meier() : segmentation avec doublon (erreur de programmation).", call. = FALSE)
  if (!identical(p$borne - 1, as.numeric(parametres_exposition$fin_effective)) ||
      !identical(p$transition$code, parametres_exposition$transition))
    stop(paste("taux_kaplan_meier() : période ou transition différente de celle de l'étape exposition",
               "(erreur de programmation)."), call. = FALSE)
  # observations (#38) : soit les fenêtres transmises par l'étape
  # `exposition` (objet fenetres_exposition de calculer_exposition(), passé
  # par construire_table()), reprises telles quelles après contrôle à
  # l'égalité exacte de leurs paramètres : début et borne de la période,
  # transition, segmentation (dont dépendent fenetres_observations() et
  # segments_observations()), et convention (qu'elles ne prennent pas : ce
  # contrôle vérifie la cohérence avec la convention de l'étape `exposition`
  # qui a produit la table) ; soit, en appel direct, les observations de
  # l'étape `donnees`, dont les fenêtres et segments sont recalculés à
  # l'identique.
  # La table d'exposition est appariée par clé (segment, âge), dans tout
  # ordre de ses lignes.
  if (inherits(observations, "fenetres_exposition")) {
    fe <- observations
    if (!identical(fe$debut, p$debut) || !identical(fe$borne, p$borne) ||
        !identical(fe$transition, p$transition$code) || !identical(fe$convention, convention) ||
        !identical(fe$segmentation, segmentation))
      stop(paste("taux_kaplan_meier() : fenêtres transmises calculées sous une autre période, transition,",
                 "convention ou segmentation (erreur de programmation)."), call. = FALSE)
  } else {
    manquantes <- setdiff(c("date_naissance", "debut", "fin", "cause", segmentation), names(observations))
    if (length(manquantes))
      stop(sprintf("taux_kaplan_meier() : colonne(s) %s absente(s) des observations (erreur de programmation).",
                   paste(manquantes, collapse = ", ")), call. = FALSE)
    fe <- c(fenetres_observations(observations, p$debut, p$borne, p$transition$arrivee),
            segments_observations(observations, segmentation))
  }
  M <- as.numeric(DENOMINATEUR_INSTANTS)
  z <- stats::qnorm((1 - niveau) / 2, lower.tail = FALSE)
  retenue <- which(fe$a < fe$b | fe$evenement)
  cn <- extraire_composantes(fe$composantes, retenue)
  pa <- position_dans_cellule(fe$calendrier, cn, fe$a[retenue], convention)
  pb <- position_dans_cellule(fe$calendrier, cn, fe$b[retenue], convention)
  # Clé entière de l'instant (A.1) : K = x M + j (M / L), M / L = 366 ou
  # 365 ; segments séparés par le décalage g * etendue, etendue > toute clé
  # (valeurs entières exactes en double).
  n <- nrow(exposition)
  etendue <- (max(c(0, pb$x, exposition$age)) + 2) * M
  g <- fe$g[retenue]
  ka <- g * etendue + pa$x * M + pa$j * (M / pa$longueur)
  kb <- g * etendue + pb$x * M + pb$j * (M / pb$longueur)
  if (length(kb) && max(kb) >= 2^53)
    stop("taux_kaplan_meier() : clé d'instant hors des entiers exacts (erreur de programmation).", call. = FALSE)
  e <- fe$evenement[retenue]

  # Instants d'événement, d et r (ensemble à risque fermé, A.2).
  te <- sort(kb[e])
  tj <- unique(te)
  d <- tabulate(match(te, tj), nbins = length(tj))
  r <- findInterval(tj, sort(ka)) - findInterval(tj, sort(kb), left.open = TRUE)
  gj <- tj %/% etendue
  kj <- tj - gj * etendue
  xj <- kj %/% M
  numerateur <- kj - xj * M

  # Lignes de la table : segment de chaque ligne (clés), début de cellule
  # lo et fin hi sur l'échelle des clés.
  gt <- if (length(segmentation))
    match(do.call(paste, c(unname(as.list(exposition[segmentation])), list(sep = "\r"))),
          do.call(paste, c(unname(as.list(fe$segments)), list(sep = "\r"))))
  else rep(1, n)
  lo <- gt * etendue + exposition$age * M
  hi <- lo + M
  # Appariement par clé (#38) : ligne de la table d'exposition de chaque
  # instant, par le début de sa cellule ; aucune hypothèse sur l'ordre des
  # lignes. Une clé (segment, âge) par ligne (par_annee est refusé).
  kr <- match(gj * etendue + xj * M, lo)
  if (anyDuplicated(lo))
    stop("taux_kaplan_meier() : clé (segment, âge) en double dans la table d'exposition (erreur de programmation).",
         call. = FALSE)
  if (anyNA(kr) || anyNA(gt))
    stop("taux_kaplan_meier() : instant d'événement hors des cellules de la table d'exposition (erreur de programmation).",
         call. = FALSE)

  # Sommes cumulées dans la cellule. Les instants tj sont triés et les
  # cellules sont des intervalles disjoints [lo, hi) de l'échelle des clés :
  # les instants d'une cellule forment une plage contiguë de tj, numérotée
  # par plage, quel que soit l'ordre des lignes (kr n'est pas supposé
  # croissant). Sigma en double (A.7 : r (r - d) déborde en entiers).
  rd <- as.numeric(r); dd <- as.numeric(d)
  plage <- cumsum(c(TRUE, kr[-1L] != kr[-length(kr)]))
  if (anyDuplicated(kr[!duplicated(plage)]))
    stop("taux_kaplan_meier() : instants d'une cellule non contigus (erreur de programmation).", call. = FALSE)
  cumul <- function(v) if (!length(v)) numeric(0) else unlist(lapply(split(v, plage), cumsum), use.names = FALSE)
  log_survie <- cumul(log1p(-dd / rd))
  sigma <- cumul(dd / (rd * (rd - dd)))
  dernier <- !duplicated(kr, fromLast = TRUE)
  L <- S2 <- numeric(n)
  L[kr[dernier]] <- log_survie[dernier]
  S2[kr[dernier]] <- sigma[dernier]
  evenements <- as.integer(somme_par_cellule(kr, d, n))
  instants <- tabulate(kr, nbins = n)

  # Couverture (A.6) : blocs disjoints de l'union des [K_a, K_b) non vides ;
  # t0 premier instant de la cellule où d = r, hi sinon ; cellule définie
  # si t0 = lo ou si un bloc couvre [lo, t0).
  nv <- ka < kb
  o <- order(ka[nv])
  A <- ka[nv][o]; B <- cummax(kb[nv][o])
  nouveau <- c(TRUE, A[-1L] > B[-length(B)])
  debuts <- A[nouveau]
  fins <- B[!duplicated(cumsum(nouveau), fromLast = TRUE)]
  nul <- which(d == r)
  t0 <- hi
  premier_nul <- nul[!duplicated(kr[nul])]
  t0[kr[premier_nul]] <- tj[premier_nul]
  k1 <- findInterval(lo, debuts)
  couvert <- t0 == lo | (k1 > 0L & fins[pmax(k1, 1L)] >= t0)
  k2 <- findInterval(hi, debuts, left.open = TRUE)
  touche <- k2 > 0L & fins[pmax(k2, 1L)] > lo
  etat <- ifelse(couvert, "defini", ifelse(!touche & evenements == 0L, "exposition_nulle",
                                           "ensemble_a_risque_vide"))
  if (!n) etat <- character(0)

  # Taux, variance (méthode delta) et intervalle normal sur l'échelle de
  # logit q (A.3, A.7) ; 0 - x rend +0 pour une cellule sans événement.
  def <- etat == "defini"
  taux <- variance <- inf_a <- sup_a <- rep(NA_real_, n)
  taux[def] <- 0 - expm1(L[def])
  k <- def & taux > 0 & taux < 1
  variance[k] <- exp(L[k])^2 * S2[k]
  l <- stats::qlogis(taux[k])
  w <- z * sqrt(S2[k]) / taux[k]
  inf_a[k] <- stats::plogis(l - w)
  sup_a[k] <- stats::plogis(l + w)

  table <- exposition[c(segmentation, "age")]
  table$evenements <- evenements
  table$instants_evenement <- instants
  table$taux <- taux
  table$variance <- variance
  table$borne_inf_asymptotique <- inf_a
  table$borne_sup_asymptotique <- sup_a
  table$etat <- etat

  sauts <- fe$segments[gj, , drop = FALSE]
  rownames(sauts) <- NULL
  sauts$age <- as.integer(xj)
  sauts$numerateur <- as.integer(numerateur)
  # Quotient correctement arrondi du rationnel K / M = x + j / L.
  sauts$age_exact <- kj / M
  sauts$ensemble_a_risque <- r
  sauts$evenements <- d
  # Survie et Sigma cumulées restituées dans les cellules définies seulement
  # (avis d'actuary sur la reprise de #15, point 2) ; NA ailleurs.
  saut_defini <- def[kr]
  survie <- variance_log <- rep(NA_real_, length(kr))
  survie[saut_defini] <- exp(log_survie[saut_defini])
  variance_log[saut_defini] <- sigma[saut_defini]
  sauts$survie_cellule <- survie
  sauts$variance_log_survie_cellule <- variance_log

  list(table = table, sauts = sauts,
       diagnostics = list(instants = length(tj), evenements = as.integer(sum(d)),
                          # Événements dont l'instant coïncide avec le début
                          # d'observation retenu de l'unité, max(entrée,
                          # début de la période d'observation) ; ceux
                          # qu'exclurait l'ensemble à risque prévisible
                          # {a < t <= b}.
                          evenements_a_l_instant_d_entree = sum(e & ka == kb),
                          # Cellules définies où q = 1 est publié (au moins
                          # un saut d = r).
                          cellules_survie_nulle = length(unique(kr[nul][def[kr[nul]]])),
                          # Maximum de r aux instants d'événement (0 sans
                          # événement).
                          ensemble_a_risque_maximal = if (length(r)) max(r) else 0L))
}

# Exposition initiale E^i du binomial, seule source (ADR 0016, point 4.5),
# selon la propriété `seam` de la recette (jamais son nom, point 4.4) :
# seam « fenêtres », E^c + complement_initial_cellule (définition
# EXPOSITION_INITIALE_BRUT) ; seam « cellules », colonne exposition_initiale
# lue telle quelle (EXPOSITION_INITIALE_DECLAREE). Rend list(valeurs,
# definition) ; valeurs NULL si `exposition` est NULL (définition seule).
exposition_initiale_brut <- function(exposition, seam) {
  switch(seam,
    fenetres = list(valeurs = if (!is.null(exposition))
                      exposition$exposition_centrale + exposition$complement_initial_cellule,
                    definition = EXPOSITION_INITIALE_BRUT),
    cellules = list(valeurs = exposition$exposition_initiale, definition = EXPOSITION_INITIALE_DECLAREE),
    stop(sprintf("exposition_initiale_brut() : seam « %s » inconnu (erreur de programmation).", seam),
         call. = FALSE))
}

# Étape `brut` du plan.
#   exposition       : table de l'étape `exposition`
#                      (etapes$exposition$resultat$exposition) ;
#   segmentation     : clés de segmentation (champ du plan) ;
#   par_annee        : découpage par année de l'étape `exposition` ;
#   convention       : convention d'âge retenue par l'étape `exposition` ;
#   unite_exposition : unité de l'exposition centrale (étape `exposition`) ;
#   estimateurs      : sous-ensemble de ESTIMATEURS_BRUT ;
#   niveau           : niveau de confiance des intervalles ;
#   recette          : recette validée (deduire_recette(), module donnees) ;
#                      sa propriété `seam` fixe la source de E^i
#                      (exposition_initiale_brut()) et les colonnes requises
#                      (seam « cellules » : exposition_centrale seulement si
#                      poisson est retenu, exposition_initiale si binomial) ;
#                      ponderation_montants et montants_par_tete : table
#                      poisson_pondere et ses statuts (ADR 0027, point 8) ;
#   observations     : fenêtres transmises par l'étape `exposition`
#                      (construire_table(), #38) ou observations de l'étape
#                      `donnees` (appel direct), et p : valeurs validées de
#                      la transition, de la période et du délai
#                      (valeurs_parametres_donnees()), et
#                      parametres_exposition : paramètres de l'étape
#                      `exposition` ; requis par Kaplan-Meier seulement
#                      (NULL sinon admis).
# Aucun contrôle (#82 ; ADR 0007, annotation du 17/10/2026, (c) et (d)) :
# construire_table() a validé la segmentation et les paramètres
# (valider_plan()) avant toute étape ; le garde de doublon de
# taux_kaplan_meier() garde le chemin Kaplan-Meier ; les autres estimateurs
# ne sont pas gardés.
# Rend list(parametres, resultat, diagnostics, avertissements) ;
# resultat : une table par estimateur retenu, dans l'ordre canonique, aux
# mêmes lignes et dans le même ordre que la table d'exposition (zéro ligne
# si elle n'en a aucune) ; Kaplan-Meier ajoute la table kaplan_meier_sauts
# (une ligne par instant d'événement) ; sous une pondération par les montants,
# poisson ajoute la table poisson_pondere.
calculer_taux_bruts <- function(exposition, segmentation, par_annee, convention, unite_exposition,
                                estimateurs, niveau, recette, observations = NULL, p = NULL,
                                parametres_exposition = NULL) {
  retenus <- ESTIMATEURS_BRUT[ESTIMATEURS_BRUT %in% estimateurs]
  cles <- c(segmentation, "age", if (isTRUE(par_annee)) "annee")
  fenetres <- identical(recette$seam, "fenetres")
  requises <- c(cles, "evenements", if (fenetres || "poisson" %in% retenus) "exposition_centrale",
                if ("binomial" %in% retenus) (if (fenetres) "complement_initial_cellule" else "exposition_initiale"),
                if (recette$ponderation_montants) COLONNES_PONDEREES_BRUT)
  manquantes <- setdiff(requises, names(exposition))
  if (length(manquantes))
    stop(sprintf("calculer_taux_bruts() : colonne(s) %s absente(s) de la table d'exposition (erreur de programmation).",
                 paste(manquantes, collapse = ", ")), call. = FALSE)
  D <- exposition$evenements
  Ec <- exposition$exposition_centrale
  ajouter <- function(t, colonnes) {
    for (nom in names(colonnes)) t[[nom]] <- colonnes[[nom]]
    t
  }

  resultat <- list()
  effectif_egal <- NA_integer_
  avert <- avertissements_vides()
  hypotheses <- list()
  if ("poisson" %in% retenus) {
    po <- taux_poisson(D, Ec, niveau)
    tp <- ajouter(exposition[cles], list(evenements = D, exposition_centrale = Ec))
    tp <- ajouter(tp, po[c("taux", "borne_inf_exacte", "borne_sup_exacte",
                           "borne_inf_asymptotique", "borne_sup_asymptotique")])
    tp <- ajouter(tp, list(probabilite = -expm1(-po$taux),
                           probabilite_borne_inf_exacte = -expm1(-po$borne_inf_exacte),
                           probabilite_borne_sup_exacte = -expm1(-po$borne_sup_exacte),
                           probabilite_borne_inf_asymptotique = -expm1(-po$borne_inf_asymptotique),
                           probabilite_borne_sup_asymptotique = -expm1(-po$borne_sup_asymptotique),
                           etat = po$etat))
    resultat$poisson <- tp
    hypotheses$poisson <- hypothese_brut("poisson", recette$seam)
    sans_expo <- po$etat == "evenement_sans_exposition"
    if (any(sans_expo))
      avert <- avertir(avert, "brut", "poisson_evenement_sans_exposition",
                       sprintf(paste("Poisson : %d cellule(s) à exposition centrale nulle qui comptent %d",
                                     "événement(s) : taux et bornes non définis (NA, état",
                                     "evenement_sans_exposition)."),
                               sum(sans_expo), sum(D[sans_expo])),
                       sum(sans_expo))
    # Taux pondérés par les montants, à côté des précédents, inchangés (ADR
    # 0027, points 8.1, 8.2 et 8.5).
    if (recette$ponderation_montants) {
      pp <- taux_poisson_pondere(D, exposition$evenements_ponderes, exposition$exposition_centrale_ponderee,
                                 exposition$somme_carres_montants, exposition$montant_maximal, niveau)
      bornes <- c("borne_inf_fay_feuer", "borne_sup_fay_feuer", "borne_inf_asymptotique", "borne_sup_asymptotique")
      tw <- ajouter(exposition[cles], c(list(evenements = D), as.list(exposition[COLONNES_PONDEREES_BRUT])))
      tw <- ajouter(tw, c(pp[c("taux", bornes)], list(probabilite = -expm1(-pp$taux))))
      tw <- ajouter(tw, stats::setNames(lapply(pp[bornes], function(b) -expm1(-b)), paste0("probabilite_", bornes)))
      resultat$poisson_pondere <- ajouter(tw, pp[c("concentration_montant", "deces_effectifs", "etat")])
      sans_expo <- pp$etat == "evenement_sans_exposition"
      if (any(sans_expo))
        avert <- avertir(avert, "brut", "poisson_pondere_evenement_sans_exposition",
                         sprintf(paste("Poisson pondéré par les montants : %d cellule(s) à exposition pondérée nulle qui",
                                       "comptent %d événement(s) : taux et bornes non définis (NA, état",
                                       "evenement_sans_exposition)."),
                                 sum(sans_expo), sum(D[sans_expo])),
                         sum(sans_expo))
    }
  }
  if ("binomial" %in% retenus) {
    Ei <- exposition_initiale_brut(exposition, recette$seam)$valeurs
    b <- taux_binomial(D, Ei, niveau, TOLERANCE_EFFECTIF)
    tb <- ajouter(exposition[cles], list(evenements = D, exposition_initiale = Ei))
    tb <- ajouter(tb, b[c("taux", "borne_inf_exacte", "borne_sup_exacte",
                          "borne_inf_asymptotique", "borne_sup_asymptotique", "etat")])
    resultat$binomial <- tb
    effectif_egal <- sum(b$effectif_egal)
    hypotheses$binomial <- hypothese_brut("binomial", recette$seam)
    inferieur <- b$etat == "effectif_inferieur_aux_evenements"
    if (any(inferieur))
      avert <- avertir(avert, "brut", "binomial_effectif_inferieur_aux_evenements",
                       sprintf(paste("Binomial : %d cellule(s) dont l'exposition initiale est inférieure au",
                                     "nombre d'événements : modèle binomial inapplicable, taux et bornes",
                                     "non définis (NA, état effectif_inferieur_aux_evenements)."),
                               sum(inferieur)),
                       sum(inferieur))
  }
  diag_km <- NULL
  if ("kaplan_meier" %in% retenus) {
    if (is.null(observations))
      stop("calculer_taux_bruts() : observations requises par Kaplan-Meier (erreur de programmation).",
           call. = FALSE)
    km <- taux_kaplan_meier(observations, exposition, segmentation, p, convention, niveau, parametres_exposition)
    if (!identical(km$table$evenements, exposition$evenements))
      stop("calculer_taux_bruts() : somme de d par cellule différente des événements de l'exposition (erreur de programmation).",
           call. = FALSE)
    resultat$kaplan_meier <- km$table
    resultat$kaplan_meier_sauts <- km$sauts
    diag_km <- km$diagnostics
    hypotheses$kaplan_meier <- HYPOTHESES_BRUT$kaplan_meier
    # Avertissement réservé aux cellules à couverture incomplète qui portent
    # au moins un événement (décision du mainteneur du 17/10/2026) ; toutes
    # les cellules de cet état sont relevées par diagnostics$etats.
    perdus <- km$table$etat == "ensemble_a_risque_vide" & km$table$evenements > 0L
    if (any(perdus))
      avert <- avertir(avert, "brut", "kaplan_meier_ensemble_a_risque_vide",
                       sprintf(paste("Kaplan-Meier : %d cellule(s) à couverture incomplète de l'ensemble à",
                                     "risque qui comptent %d événement(s) : taux, variance et bornes non",
                                     "définis (NA, état ensemble_a_risque_vide) ; relevé de toutes les",
                                     "cellules de cet état : diagnostics$etats."),
                               sum(perdus), sum(km$table$evenements[perdus])),
                       sum(perdus))
  }
  if ("poisson" %in% retenus)
    hypotheses$probabilite <- paste(HYPOTHESES_BRUT$probabilite,
                                    PORTEE_PROBABILITE[[if (isTRUE(par_annee)) "par_annee" else convention]])
  statuts <- STATUTS_BRUT[STATUTS_BRUT$estimateur %in% retenus, , drop = FALSE]
  ponderee <- !is.null(resultat$poisson_pondere)
  if (ponderee) statuts <- rbind(statuts, statuts_ponderes(recette$montants_par_tete))
  rownames(statuts) <- NULL

  etats <- do.call(rbind, lapply(c(retenus, if (ponderee) "poisson_pondere"), function(e)
    data.frame(estimateur = e, etat = ETATS_BRUT[[e]],
               cellules = vapply(ETATS_BRUT[[e]], function(s) sum(resultat[[e]]$etat == s), integer(1L),
                                 USE.NAMES = FALSE),
               stringsAsFactors = FALSE)))
  rownames(etats) <- NULL

  parametres <- list(estimateurs = retenus, niveau = niveau,
                     exposition_initiale = exposition_initiale_brut(NULL, recette$seam)$definition,
                     tolerance_effectif = TOLERANCE_EFFECTIF, convention = convention,
                     unite_exposition = unite_exposition,
                     # Texte du moteur marqué UTF-8 en toute locale (#50).
                     hypotheses = texte_moteur(hypotheses), statuts = texte_moteur(statuts))
  diagnostics <- list(cellules = nrow(exposition), evenements = sum(D),
                      cellules_sans_evenement = sum(D == 0L),
                      # D = E^i > 0 à la tolérance près (q = 1) : masque de
                      # taux_binomial() ; NA si le binomial n'est pas retenu.
                      cellules_effectif_egal_aux_evenements = effectif_egal,
                      etats = etats)
  # Champs de Kaplan-Meier ajoutés seulement si l'estimateur est retenu : un
  # plan sans kaplan_meier garde l'objet antérieur à #15.
  if (!is.null(diag_km)) {
    parametres$ensemble_a_risque <- ENSEMBLE_A_RISQUE_KM
    parametres$denominateur_instants <- DENOMINATEUR_INSTANTS
    diagnostics$kaplan_meier <- diag_km
  }
  list(parametres = parametres, resultat = resultat, diagnostics = diagnostics, avertissements = avert)
}
