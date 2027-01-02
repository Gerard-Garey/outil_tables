# -----------------------------------------------------------------------------
#  R/donnees.R : module `donnees` (issue #9 ; E2.2, E2.4, E2.7 ; ADR 0003,
#  points 2, 5 et 7 ; ADR 0007, points 4, 6.4, 6.5, 7 et 10 ; spécification
#  d'actuary, A.0 et A.1)
#
#  - CATALOGUE_ROLES et catalogue_roles() : catalogue fermé des rôles de la v1
#    (exporté : l'application le lit pour la déclaration des rôles) ;
#  - CATALOGUE_RECETTES, MATRICE_RECETTES : catalogue des recettes
#    d'exposition et matrice recette x étape x estimateur (ADR 0016, points 1
#    et 5), seul endroit où s'écrit la connaissance « recette » ;
#  - deduire_recette() : recette déduite des rôles (ADR 0007, point 5.3 ;
#    ADR 0016, point 2) ; controler_matrice_recette() : étapes et estimateurs
#    du plan admis sous la recette retenue (ADR 0016, point 5) ;
#  - ADMISSION_PONDERATION et controler_admission_ponderation() : porteur de
#    la transition, étapes et méthodes admis sous une pondération par les
#    montants, liste fermée (E2.8 ; ADR 0027, point 3 ; #626) ;
#    element_ponderation() : élément `ponderation` de la table finale ;
#    controler_definition_montant() : forme du champ definition_montant du
#    plan (ADR 0027, point 5) ;
#  - controler_roles() : refus au niveau des rôles (liste fermée) ;
#    controler_caracteres_segment() : modalité de segment à caractère de
#    commande (#576) ; controler_identifiants() : identifiant de tête ou de
#    contrat à caractère de commande, identifiants qui ne diffèrent que par des
#    espaces de bord (#642) ;
#  - lire_sans_vide() : colonne de segment ou d'identifiant dont une valeur
#    vide se lit comme manquante, pour les contrôles (#569, #642) ;
#    convertir_chaines() : conversion en UTF-8, sans refus ;
#  - regles_conditionnelles_recette() : règles de la matrice qui ne tiennent
#    pas dans une ligne (agrégats : par_annee_sans_annee,
#    binomial_annee_dernier_anniversaire ; ADR 0016, point 5.2) ;
#  - evaluer_motifs() : motifs de ligne et motifs de tête (liste fermée
#    MOTIFS_LIGNES, MOTIFS_TETE), évaluation exhaustive, sans court-circuit ;
#    lignes d'évaluation des motifs de tête désignables (#69) ;
#    faits_lignes_tete(), faits_lignes_stocks() et relire_deces_tetes() : décès
#    et observation postérieure lus aussi sur les lignes écartées pour un autre
#    motif, recettes des lignes et des stocks successifs (#630) ;
#  - CONDITIONS_EVALUATION_MOTIFS et motifs_non_evalues() : règle
#    d'évaluabilité des motifs, écrite une fois, lue par les trois
#    évaluateurs et par l'avertissement exclusion_motif_non_evalue (#404) ;
#  - construire_observations() : unité d'observation, observations et
#    fusion par tête sur des lignes retenues (#69) ; fusionner_intervalles()
#    et causes_composantes() : réunion des intervalles d'une même tête et
#    cause de sortie de chaque réunion, communes aux recettes des lignes et
#    des stocks (#190) ;
#  - paliers_montant() : paliers de montant des observations, sous le rôle
#    montant (E2.8 ; ADR 0027, point 6 ; #626) ; lignes_repetees() : lignes
#    identiques à une autre sur toutes les colonnes de rôle (avertissement
#    ponderation_lignes_identiques) ;
#  - former_observations() : aiguillage des observations selon la recette,
#    commun à l'étape `donnees` et aux expositions contrefactuelles du module
#    validation (#216) ;
#  - evaluer_motifs_agregats(), observations_agregats() : motifs de ligne
#    (MOTIFS_LIGNES_AGREGATS) et observations de la recette `agregats`, une
#    observation par cellule reçue, unité non déterminée (#169) ; libellé de
#    chaque code de motif : LIBELLES_MOTIFS ;
#  - empiler_stocks() : table des inventaires et table des événements
#    empilées en une table de la recette `stocks_successifs`, structure seule
#    (exportée : couche de lecture et application ; ADR 0014, point 11 ;
#    #181) ;
#  - preparer_donnees() : fonction d'étape `donnees` — refus par défaut,
#    exclusions déclarées (comptées, listées, lignes conservées inchangées),
#    unité d'observation et fusion par tête, relevés non bloquants,
#    avertissements inscrits dans le résultat ;
#  - table_reference() : représentation commune d'une table de référence et
#    son contrôle, lignes dans l'ordre canonique (exportée ; ADR 0015,
#    point 2.1), dont le nom réservé d'une table embarquée
#    (controler_nom_reserve(), ADR 0018, point 7.4) ;
#  - DECLARATIONS_TABLES_EMBARQUEES, TABLES_EMBARQUEES : déclaration des
#    tables embarquées et contenu de leurs fichiers, lu à l'installation ;
#    table_du_catalogue() et table_embarquee() : table construite à l'appel
#    (exportée ; ADR 0015, point 6 ; ADR 0018, point 1) ;
#  - decalages_age() : objet des décalages d'âge d'une table, une ligne par
#    bande d'âges, et son contrôle (ADR 0019, point 6.1 ; #273) ;
#    DECLARATIONS_DECALAGES_EMBARQUES, DECALAGES_EMBARQUES : déclaration et
#    contenu des décalages embarqués, lu à l'installation ;
#    analyser_decalages_format3() et decalages_du_catalogue() : objet
#    construit à l'appel (ADR 0019, points 6.2 et 6.3) ;
#  - USAGES_DECLARES et controler_validite_usage() : liste fermée des usages
#    déclarés et contrôle du bloc validite_usage du plan (E3.8 ; ADR 0023,
#    point 3.3 ; #523), appelé par valider_plan() ; usage_comprend_best_estimate() :
#    prédicat lu par l'étape marge (#530 ; ADR 0024, point 6.2) ;
#    usage_comprend_tarification() : prédicat lu par fiche_validite_usage()
#    (#554) ;
#  - USAGES_SUIVI, controler_declarations_suivi() et
#    canoniser_declarations_suivi() : bloc `declarations` du plan de suivi
#    (E2.18 ; ADR 0029, point 9.3 ; #658) ; usage_comprend_certification() :
#    prédicat lu par fiche_declarations_suivi() (#661) ;
#  - regle_comparaison_table() et designation_sexe_table() : propriétés
#    déclarées au catalogue des tables embarquées, lues pour l'étape
#    comparaison (ADR 0023, point 8.4 ; ADR 0018, annotation du 10/12/2026,
#    (b) ; #524) ; controler_decalages_cites() et qx_decales() : décalages
#    nommés par le plan et q_x décalés q'_x = q_{x + d(x)} (ADR 0023,
#    point 7 ; ADR 0019, point 6.6 ; #524).
#
#  Conventions de temps (A.0) : une date est un jour ; un intervalle
#  d'observation est [entrée, sortie) ; une ligne `en_cours` est ouverte à
#  droite (+Inf). Âge au dernier anniversaire : age_revolu().
#  Aucune donnée n'est modifiée : les lignes conservées sont celles de
#  l'entrée ; les quantités dérivées (observations fusionnées) sont à part.
#  Ce module n'appelle que `outils` (ADR 0007, point 2.1).
# -----------------------------------------------------------------------------

# --- catalogue fermé des rôles (A.1) ------------------------------------------

# type : code contrôlé par type_conforme(). L'emploi d'un rôle par chaque
# recette (requis, un parmi, facultatif) est porté par CATALOGUE_RECETTES ;
# un rôle qu'aucune recette n'emploie est refusé (role_non_pris_en_charge :
# son omission changerait le sens du résultat ; ADR 0016, point 3).
CATALOGUE_ROLES <- data.frame(
  role = c("id_contrat", "id_tete", "sexe", "date_naissance", "annee_naissance",
           "age_fourni", "date_age_fourni", "date_entree", "date_sortie",
           "cause_sortie", "date_evenement", "type_ligne", "date_inventaire", "age", "annee",
           "exposition_centrale", "exposition_initiale", "evenements", "montant",
           "segment", "etat_depart", "etat_arrivee", "date_changement"),
  famille = c("identification", "identification", "etat_civil", "etat_civil",
              "etat_civil", "etat_civil", "etat_civil", "observation",
              "observation", "observation", "observation", "observation", "observation",
              "agregats", "agregats", "agregats", "agregats", "agregats",
              "ponderation", "segmentation", "multi_etats", "multi_etats",
              "multi_etats"),
  type = c("identifiant", "identifiant", "categorie", "date", "entier",
           "entier_positif", "date", "date", "date", "categorie", "date", "categorie", "date",
           "numerique", "numerique", "numerique", "numerique", "numerique",
           "numerique", "categorie_ou_entier", "categorie",
           "categorie", "date"),
  stringsAsFactors = FALSE
)

# Constantes non ASCII du module restituées hors de texte_moteur() (TYPES_ADMIS,
# LIBELLES_MOTIFS ; #151 ; UNITE_AGREGAT passe par avertir(), qui marque) : les
# octets du fichier sont de l'UTF-8 ; sans marque, la chaîne est d'encodage
# « unknown » et suit la locale de la session. texte_moteur() (R/outils.R)
# n'existe pas encore quand ce fichier est évalué (ordre alphabétique à
# l'installation, ADR 0011, annotation du 20/10/2026, sans champ Collate) : le
# marquage se fait à la source, par `Encoding<-`() ; le graphe des modules
# n'admet au premier niveau que des affectations (d'où la forme fonctionnelle).

# Libellé des types R admis, par code de type (restitué par catalogue_roles()
# et details$type_attendu du refus type_incompatible ; marqué UTF-8 à la source :
# « entières » est non ASCII).
# `numerique` : classe seule (ADR 0016, point 6.5 ; #169, Q5) ; les défauts de
# domaine (manquant, non entier, négatif, non fini) sont des motifs de ligne.
TYPES_ADMIS <- `Encoding<-`(c(
  identifiant = "character, integer, double entier fini",
  categorie = "character, factor",
  categorie_ou_entier = "character, factor, integer",
  date = "Date (valeurs entières finies)",
  entier = "integer, double entier fini",
  entier_positif = "integer, double entier fini >= 0",
  numerique = "integer, double"
), "UTF-8")

# Modalités des rôles catégoriels (A.1), comparées après as.character,
# sensibles à la casse.
MODALITES_SEXE <- c("H", "F")
MODALITES_CAUSE <- c("deces", "rachat", "terme", "autre", "en_cours")
# Modalités du rôle type_ligne de la recette `stocks_successifs` (spécification
# d'actuary-approfondi de #180, § 3, M328) : ligne d'inventaire (présence de
# l'unité à la date d'inventaire) ou ligne d'événement (sortie de l'unité).
MODALITES_TYPE_LIGNE <- c("inventaire", "evenement")
ROLES_SEGMENTATION <- c("sexe", "segment")

# Âge (au dernier anniversaire) à partir duquel une ligne est aberrante
# (motif age_aberrant). Constante de catalogue, choix de conception (A.1) :
# la borne laisse passer toute durée de vie humaine connue ; ce n'est pas un
# paramètre du plan.
AGE_ABERRANT <- 130L

# Dates hors du domaine [0001-01-01, 9999-12-31] (ADR 0011, point 4) : TRUE pour
# chaque jour (depuis 1970-01-01) hors de [-719162, 2932896], infinis compris ;
# un manquant (NA, NaN) n'est pas hors domaine. Les deux bornes sont les jours
# où composantes_date() rend l'année 1 puis 9999 (0 et 10000 aux jours voisins :
# test_donnees.R). Hors de ce domaine, aucune écriture ISO 8601 à quatre chiffres
# n'existe : refus date_hors_domaine, avant toute empreinte (données et bornes
# du plan) ; l'écrivain du module `rapport` s'en sert aussi, en garde-fou.
dates_hors_domaine <- function(j) {
  j <- as.numeric(j)
  !is.na(j) & (j < -719162 | j > 2932896)
}

# Transitions prises en charge (ADR 0007, point 5.1 : deux noms d'états) et
# porteur de l'état de départ : la tête (vivant -> décédé) ou le contrat (en
# cours -> racheté, unité contrat, M46).
TRANSITIONS <- data.frame(
  depart = c("vivant", "en_cours"),
  arrivee = c("deces", "rachat"),
  code = c("vivant_decede", "en_cours_rachete"),
  etat_de = c("tete", "contrat"),
  stringsAsFactors = FALSE
)

# Motifs de ligne et motifs de tête : liste fermée (A.1), dans l'ordre de
# restitution. Les codes servent aussi de règles d'exclusion du plan. Les
# motifs du montant (MOTIFS_MONTANT ; ADR 0027, point 4), derniers motifs de
# ligne, y figurent toujours, non évalués sans le rôle montant ; seuls motifs
# de ligne à ne pas écarter la ligne de l'évaluation des motifs de tête
# (evaluer_motifs()).
MOTIFS_MONTANT <- c("montant_manquant", "montant_non_fini", "montant_non_positif")
MOTIFS_LIGNES <- c("id_contrat_manquant", "id_tete_manquant", "naissance_manquante",
                   "entree_manquante", "sortie_manquante", "cause_manquante",
                   "cause_hors_modalites", "sexe_manquant", "sexe_hors_modalites",
                   "segment_manquant", "naissance_apres_entree",
                   "sortie_avant_entree", "en_cours_avant_fin",
                   "annee_naissance_incoherente", "age_aberrant", "contrat_duplique",
                   MOTIFS_MONTANT)
MOTIFS_TETE <- c("tete_naissance_incoherente", "tete_sexe_incoherent",
                 "tete_segment_incoherent", "tete_observee_apres_deces")
# Motifs de ligne de la recette `agregats` (une ligne est une cellule ;
# spécification d'actuary de #169, § 6.2, M327, Q5), dans l'ordre de
# restitution : défauts de valeur (manquant, non entier ou non fini, négatif)
# des rôles d'âge, d'année, d'exposition (chaque rôle d'exposition déclaré)
# et d'événements, année hors de la période, segmentation, événements sans
# exposition, cellule dupliquée. Aucun motif d'unité. Les codes communs avec
# MOTIFS_LIGNES (sexe_manquant, sexe_hors_modalites, segment_manquant,
# age_aberrant) ont le même sens (LIBELLES_MOTIFS).
MOTIFS_LIGNES_AGREGATS <- c("age_manquant", "age_non_entier", "age_negatif", "age_aberrant",
                            "annee_manquante", "annee_non_entiere", "annee_hors_periode",
                            "sexe_manquant", "sexe_hors_modalites", "segment_manquant",
                            "exposition_manquante", "exposition_non_finie", "exposition_negative",
                            "evenements_manquants", "evenements_non_entiers", "evenements_negatifs",
                            "evenements_sans_exposition", "cellule_dupliquee")
# Clés de la cellule d'agrégat (rôles de clé de cellule_dupliquee, dans l'ordre
# de la clé) et motif de valeur manquante de chacune (#494) : evaluer_motifs_
# agregats() lit sur non_evalues si NA y compte comme une valeur de la clé
# (motif non évalué) ou comme une clé incomplète (motif évalué). Les codes sont
# des motifs de MOTIFS_LIGNES_AGREGATS ; celui de l'année est annee_manquante.
MOTIF_MANQUANT_CLES <- c(sexe = "sexe_manquant", segment = "segment_manquant", age = "age_manquant",
                         annee = "annee_manquante")
# Motifs de ligne et motifs d'unité de la recette `stocks_successifs`
# (spécification d'actuary-approfondi de #180, § 7.2 et § 7.3, M328), dans
# l'ordre de restitution : motifs de toute ligne, puis de la ligne
# d'inventaire, puis de la ligne d'événement ; motifs d'unité évalués sur les
# unités exemptes de motif de ligne (evaluer_motifs_stocks() ; amendement A1
# de la spécification, M339). unite_tete_incoherente (#190, M1160) n'est
# évalué que si id_tete et id_contrat sont déclarés. Troisième niveau de la
# recette, celui de la tête : MOTIFS_TETE (ADR 0016, annotation du
# 22/12/2026, (d)). Les codes communs avec MOTIFS_LIGNES et MOTIFS_TETE ont
# le même sens (LIBELLES_MOTIFS).
MOTIFS_LIGNES_STOCKS <- c("type_ligne_manquant", "type_ligne_hors_modalites", "id_contrat_manquant",
                          "id_tete_manquant", "naissance_manquante", "sexe_manquant", "sexe_hors_modalites",
                          "segment_manquant", "annee_naissance_incoherente", "age_aberrant",
                          "inventaire_sans_date", "inventaire_hors_grille", "inventaire_avec_sortie",
                          "naissance_apres_inventaire", "inventaire_duplique",
                          "sortie_manquante", "cause_manquante", "cause_hors_modalites", "cause_en_cours",
                          "evenement_avec_date_inventaire", "naissance_apres_sortie")
MOTIFS_UNITE_STOCKS <- c("unite_naissance_incoherente", "unite_sexe_incoherent", "unite_segment_incoherent",
                         "evenements_multiples", "presence_apres_evenement", "presence_interrompue",
                         "sortie_non_renseignee", "evenement_apres_absence", "unite_tete_incoherente")
# Libellé de chaque code de motif de l'union des recettes (motifs_recettes()) :
# un code a un seul sens, quelle que soit la recette qui le lève (invariant
# « un libellé unique par code », avis d'actuary du 08/11/2026 sur #169,
# point 2 ; contrôlé par tests/unitaires/test_catalogue_recettes.R).
LIBELLES_MOTIFS <- `Encoding<-`(c(
  id_contrat_manquant = "identifiant de contrat manquant ou vide",
  id_tete_manquant = "identifiant de tête manquant ou vide",
  naissance_manquante = "date de naissance manquante",
  entree_manquante = "date d'entrée manquante",
  sortie_manquante = "date de sortie manquante, cause de sortie renseignée autre que « en_cours »",
  cause_manquante = "cause de sortie manquante",
  cause_hors_modalites = "cause de sortie hors des modalités",
  sexe_manquant = "sexe manquant (rôle sexe déclaré)",
  sexe_hors_modalites = "sexe hors des modalités H, F (rôle sexe déclaré)",
  segment_manquant = "segment manquant ou vide (rôle segment déclaré)",
  naissance_apres_entree = "date de naissance postérieure à la date d'entrée",
  sortie_avant_entree = "date de sortie antérieure à la date d'entrée",
  en_cours_avant_fin = "ligne « en_cours » dont la date de sortie précède la fin de la période",
  annee_naissance_incoherente = "année de naissance différente de l'année de la date de naissance",
  age_aberrant = sprintf("âge d'au moins %d ans", AGE_ABERRANT),
  contrat_duplique = "identifiant de contrat présent sur plusieurs lignes",
  montant_manquant = "montant manquant (rôle montant déclaré)",
  montant_non_fini = "montant infini (rôle montant déclaré)",
  montant_non_positif = "montant nul ou négatif (rôle montant déclaré)",
  tete_naissance_incoherente = "dates de naissance différentes au sein d'une même tête",
  tete_sexe_incoherent = "sexes différents au sein d'une même tête",
  tete_segment_incoherent = "segments différents au sein d'une même tête (segment employé par la segmentation, transition de la personne)",
  tete_observee_apres_deces = "tête observée après son premier décès, survenu au plus tard à la fin effective de la période",
  age_manquant = "âge manquant",
  age_non_entier = "âge non entier ou non fini",
  age_negatif = "âge négatif",
  annee_manquante = "année manquante",
  annee_non_entiere = "année non entière ou non finie",
  annee_hors_periode = "année hors des années civiles de la période, du début à la fin effective",
  exposition_manquante = "exposition déclarée manquante",
  exposition_non_finie = "exposition déclarée infinie",
  exposition_negative = "exposition déclarée négative",
  evenements_manquants = "nombre d'événements manquant",
  evenements_non_entiers = "nombre d'événements non entier ou non fini",
  evenements_negatifs = "nombre d'événements négatif",
  evenements_sans_exposition = "événements sans aucune exposition déclarée strictement positive",
  cellule_dupliquee = "clé de cellule (sexe, segment, âge, année déclarés) présente sur plusieurs lignes",
  type_ligne_manquant = "type de ligne manquant",
  type_ligne_hors_modalites = "type de ligne hors des modalités inventaire, evenement",
  inventaire_sans_date = "ligne d'inventaire sans date d'inventaire",
  inventaire_hors_grille = "date d'inventaire hors de la grille des inventaires du plan",
  inventaire_avec_sortie = "ligne d'inventaire qui porte une date ou une cause de sortie",
  naissance_apres_inventaire = "date de naissance postérieure à la date d'inventaire",
  inventaire_duplique = "même unité inventoriée sur plusieurs lignes à la même date",
  cause_en_cours = "ligne d'événement de cause « en_cours »",
  evenement_avec_date_inventaire = "ligne d'événement qui porte une date d'inventaire",
  naissance_apres_sortie = "date de naissance postérieure à la date de sortie",
  unite_naissance_incoherente = "dates de naissance différentes au sein d'une même unité",
  unite_sexe_incoherent = "sexes différents au sein d'une même unité",
  unite_segment_incoherent = "segments différents au sein d'une même unité (segment employé par la segmentation)",
  evenements_multiples = "unité qui porte plusieurs lignes d'événement",
  presence_apres_evenement = "unité inventoriée à une date égale ou postérieure à une de ses dates de sortie",
  presence_interrompue = "unité absente d'un inventaire situé entre deux inventaires où elle est présente",
  sortie_non_renseignee = paste("unité absente de l'inventaire qui suit sa dernière présence, sans ligne",
                                "d'événement"),
  evenement_apres_absence = paste("date de sortie postérieure à l'inventaire qui suit la dernière présence de",
                                  "l'unité"),
  unite_tete_incoherente = "identifiants de tête différents au sein d'un même contrat"), "UTF-8")

# Nombre de numéros de ligne cités dans un message de refus (A.1) ; l'objet
# de refus porte la liste complète.
NB_LIGNES_CITEES <- 10L

# --- catalogue des recettes (ADR 0016, point 1 ; ADR 0014, point 5) -----------

# Une ligne par recette d'exposition, colonnes-listes (précédent :
# ETAPES$prealable) :
#   recette           : nom de la recette ;
#   requis            : rôles requis ;
#   un_parmi          : groupes de rôles dont au moins un est requis (liste de
#                       vecteurs ; vide si aucun) ;
#   facultatifs       : rôles employés sans être requis (dont ceux de la
#                       segmentation, requis par la règle commune
#                       ROLES_SEGMENTATION si le plan les emploie) ;
#   discriminants     : rôles propres à la recette ; ceux de deux recettes
#                       déclarés ensemble sont un refus (recettes_concurrentes),
#                       jamais un arbitrage ;
#   convention_native : convention d'âge la plus fine que les rôles
#                       permettent (ORDRE_CONVENTIONS, module exposition), ou
#                       NA si la convention ne se déduit pas des rôles ;
#   seam              : forme rendue au noyau, "fenetres" ou "cellules"
#                       (ADR 0016, point 4) ;
#   motifs_ligne, motifs_unite : motifs de ligne de la recette, et ses motifs
#                       d'unité et de tête (constantes MOTIFS_*), codes des
#                       règles d'exclusion.
# Lignes `lignes_dates_completes` (A.3), `agregats` (#169, § 1 : âge,
# événements et au moins une des deux expositions requis ; année, sexe et
# segment facultatifs ; convention déclarée, sans native, Q2) et
# `stocks_successifs` (#180, § 3 : type de ligne, date d'inventaire,
# naissance, date et cause de sortie requises, au moins un identifiant parmi
# id_tete et id_contrat, les deux admis ensemble (#190) ; id_tete seul refusé
# sous une transition du contrat : identifiant_inadapte,
# regles_conditionnelles_recette() ; année de naissance, sexe et segment
# facultatifs ; convention native dernier_anniversaire, § 9 ; seam
# « fenêtres », ADR 0016, point 4.2) ; ajouter une recette ajoute une ligne
# ici et ses lignes dans MATRICE_RECETTES. `montant` (E2.8 ; ADR 0027,
# point 1) est un rôle facultatif des seules lignes : la pondération est une
# mesure portée par cette forme d'entrée, non une recette.
CATALOGUE_RECETTES <- data.frame(
  recette = c("lignes_dates_completes", "agregats", "stocks_successifs"),
  requis = I(list(c("date_naissance", "date_entree", "date_sortie", "cause_sortie"), c("age", "evenements"),
                  c("type_ligne", "date_inventaire", "date_naissance", "date_sortie", "cause_sortie"))),
  un_parmi = I(list(list(), list(c("exposition_centrale", "exposition_initiale")), list(c("id_tete", "id_contrat")))),
  facultatifs = I(list(c("id_contrat", "id_tete", "sexe", "annee_naissance", "segment", "montant"),
                       c("annee", "sexe", "segment"), c("annee_naissance", "sexe", "segment"))),
  discriminants = I(list("date_entree",
                         c("age", "annee", "exposition_centrale", "exposition_initiale", "evenements"),
                         c("type_ligne", "date_inventaire"))),
  convention_native = c("dernier_anniversaire", NA_character_, "dernier_anniversaire"),
  seam = c("fenetres", "cellules", "fenetres"),
  motifs_ligne = I(list(MOTIFS_LIGNES, MOTIFS_LIGNES_AGREGATS, MOTIFS_LIGNES_STOCKS)),
  motifs_unite = I(list(MOTIFS_TETE, character(0), c(MOTIFS_UNITE_STOCKS, MOTIFS_TETE))),
  stringsAsFactors = FALSE
)

# Matrice recette x étape x estimateur (ADR 0016, point 5), format long et
# complet : une ligne par couple (recette, étape de ETAPES, estimateur NA) et
# par triplet (recette, "brut", estimateur de ESTIMATEURS_BRUT) ; complétude
# contrôlée par tests/unitaires/test_catalogue_recettes.R (ETAPES et
# ESTIMATEURS_BRUT ne sont pas lisibles depuis ce module, ADR 0007, point 2.2).
#   admis       : "oui", "non" ou "si_role" (admis si `role_requis` est
#                 déclaré) ;
#   role_requis : rôle qui conditionne "si_role" (NA sinon) ;
#   motif       : motif du refus quand la ligne n'admet pas (NA sinon).
# Sous `lignes_dates_completes`, tout est admis : les refus de Kaplan-Meier et
# du binomial sous par_annee ne dépendent pas de la recette et restent dans
# controler_parametres_brut() (ADR 0016, point 5.7). Sous `agregats` (#169,
# § 4 et § 7) : poisson avec exposition_centrale, binomial avec
# exposition_initiale, Kaplan-Meier refusé (non identifiable sur des
# agrégats, § 4.3) ; positionnement, homogeneite et validation avec
# exposition_centrale (elles lisent E^c) ; importance_exclusions refusée (Q6).
# Sous `stocks_successifs` (#180, § 8) : tout est admis (les trois
# estimateurs reçoivent les mêmes fenêtres), sauf importance_exclusions,
# dont le contrefactuel fusionne des lignes par tête et n'existe pas pour les
# stocks (QS4, #192). `lissage` (#223 ; ADR 0017, point 4.1) : admis sous
# les trois recettes ; l'admission d'une méthode est portée par l'estimateur
# brut qu'elle exige (binomial sous wh_quadratique), déjà réglé par les
# lignes de `brut`, et contrôlée par controler_parametres_lissage().
# `coherence_regularite` (#144 ; spécification de forme, § 1) : admise sous
# les trois recettes (elle ne lit que la table construite et les tables de
# référence désignées, aucune observation). `fermeture` (#430 ; ADR 0020,
# point 6.5) : admise sous les trois recettes ; l'exigence propre d'une
# méthode est un refus du module, non une ligne de la matrice. `table_unique`
# (#450 ; ADR 0022, point 1.4) : admise sous les trois recettes ; aucune
# exigence propre d'une voie sous une recette (réponse (g) d'actuary, M809).
# `comparaison` (#524 ; ADR 0023, point 1.5) : admise sous les trois recettes
# (elle ne lit que la table finale et les tables de comparaison, aucune
# observation). `incertitude` (#643 ; ADR 0028, point 7.1) : admise sous les
# lignes et sous les stocks, refusée sous `agregats`, qui n'ont pas de tête à
# tirer. `marge` (#530 ; ADR 0024, point 1.5) : admise sous les trois
# recettes (elle ne lit que la table finale, aucune observation). Lignes de
# chaque recette dans l'ordre d'ETAPES.
MATRICE_RECETTES <- data.frame(
  recette = rep(c("lignes_dates_completes", "agregats", "stocks_successifs"), each = 17L),
  etape = c("donnees", "exposition", "brut", "brut", "brut", "brut", "lissage", "positionnement", "fermeture",
            "table_unique", "incertitude", "marge", "homogeneite", "coherence_regularite", "validation",
            "importance_exclusions", "comparaison"),
  estimateur = c(NA, NA, NA, "poisson", "binomial", "kaplan_meier", NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA),
  admis = c(rep("oui", 17L),
            "oui", "oui", "oui", "si_role", "si_role", "non", "oui", "si_role", "oui", "oui", "non", "oui", "si_role",
            "oui", "si_role", "non", "oui",
            rep("oui", 15L), "non", "oui"),
  role_requis = c(rep(NA_character_, 17L),
                  NA, NA, NA, "exposition_centrale", "exposition_initiale", NA, NA, "exposition_centrale", NA, NA, NA, NA,
                  "exposition_centrale", NA, "exposition_centrale", NA, NA,
                  rep(NA_character_, 17L)),
  motif = c(rep(NA_character_, 17L),
            NA, NA, NA, "poisson_sans_exposition_centrale", "binomial_sans_exposition_initiale",
            "kaplan_meier_agregats", NA, "etape_exige_exposition_centrale", NA, NA, "incertitude_agregats", NA,
            "etape_exige_exposition_centrale", NA, "etape_exige_exposition_centrale", "importance_exclusions_agregats", NA,
            rep(NA_character_, 15L), "importance_exclusions_stocks", NA),
  stringsAsFactors = FALSE
)

# Raison ajoutée au message d'un refus de MATRICE_RECETTES, par motif (texte
# de la spécification de #643, § 5) ; un motif sans entrée garde le seul message commun.
RAISONS_REFUS_RECETTE <- c(incertitude_agregats = "Des agrégats ne portent aucune tête à tirer.")

# Admission sous une pondération par les montants (E2.8 ; ADR 0027, point 3),
# format long et complet, seul lieu de cette admission :
#   dimension : "porteur" (une ligne par valeur de TRANSITIONS$etat_de),
#               "etape" (une ligne par étape de ETAPES) ou "valeur" (pour
#               chaque étape admise et chacun de ses paramètres de
#               PARAMETRES_ETAPES dont le type n'est pas double : une ligne par
#               valeur du catalogue du paramètre, ou une seule ligne de
#               `valeur` NA, « toute valeur admise ») ;
#   etape, parametre, valeur : objet visé (NA si sans objet) ;
#   admis     : "oui" ou "non" ;
#   motif     : motif du refus (NA si admis ; texte : RAISONS_REFUS_PONDERATION).
# ponderation_etape_non_admise : étape dont la forme pondérée n'est pas mise en
# œuvre dans cette version du moteur (aucune ligne depuis #633) ; les autres
# motifs disent une raison de fond. Une étape, une méthode ou un paramètre non
# double ajoutés au moteur n'y sont pas admis par défaut : complétude contrôlée par
# tests/unitaires/test_ponderation_montants.R (ETAPES, PARAMETRES_ETAPES et les
# catalogues de méthodes ne sont pas lisibles depuis ce module, ADR 0007,
# point 2.2), et controler_admission_ponderation() s'arrête sur une ligne
# absente.
ADMISSION_PONDERATION <- data.frame(
  dimension = c("porteur", "porteur", rep("etape", 14L), rep("valeur", 61L)),
  etape = c(NA, NA, "donnees", "exposition", "brut", "lissage", "positionnement", "fermeture", "table_unique",
            "incertitude", "marge", "homogeneite", "coherence_regularite", "validation", "importance_exclusions",
            "comparaison",
            "donnees", "exposition", "exposition", "exposition", "brut", "brut", "brut", rep("positionnement", 4L),
            rep("fermeture", 14L), rep("marge", 8L), rep("coherence_regularite", 4L), rep("validation", 5L),
            rep("comparaison", 19L)),
  parametre = c(rep(NA_character_, 16L), "exclusions", "convention", "par_annee", "entree_entre_inventaires",
                "estimateurs", "estimateurs", "estimateurs", "methode", "methode", "methode", "table_reference",
                rep("methode", 4L), "cle_sexe", "cle_segment", "provenance_age_fin_table", "provenance_force_terminale",
                "convention_paiement", rep("variante_methode", 5L),
                "echelle", "echelle", "echelle", "cle_sexe", "cle_segment", "quantile_risque", "provenance_facteur",
                "convention_paiement",
                "tables_reference", "ordre_variable", "ordre_superieur", "ordre_inferieur",
                "table_reference", rep("relation_table", 4L),
                "comparaison", "cle_sexe", "cle_segment", "nature", "domaine", "table", "sexe_table", "decalages",
                "cellules_tarif", "cellules_provisions", "convention_paiement", rep("methode_fermeture_comparaison", 4L),
                "fermeture_table", "fermeture_sexe_table", "fermeture_provenance_age_fin_table",
                "fermeture_provenance_force_terminale"),
  valeur = c("tete", "contrat", rep(NA_character_, 18L), "poisson", "binomial", "kaplan_meier", "smr", "brass",
             "glm_reference", NA,
             "denuit_goderniaux", "kannisto_k2", "kannisto_k1", "coale_kisker", rep(NA, 5L),
             "aucune", "denuit_goderniaux", "kannisto_k2", "kannisto_k1", "coale_kisker",
             "qx", "intensite", "intensite_quantile", rep(NA, 9L),
             NA, "independante", "ajustee_hors_outil", "positionnee", "lissee", rep(NA, 11L),
             "aucune", "denuit_goderniaux", "kannisto_k1", "coale_kisker", rep(NA, 4L)),
  admis = c("oui", "non", "oui", "oui", "oui", "non", "oui", "oui", "non", "non", "oui", "non", "oui", "oui", "non",
            "oui",
            rep("oui", 5L), "non", "non", "oui", "non", "non", "oui",
            "oui", "non", rep("oui", 9L), "non", rep("oui", 4L), "non", rep("oui", 13L), "non", rep("oui", 19L)),
  motif = c(NA, "ponderation_transition_contrat", NA, NA, NA, "lissage_pondere",
            NA, NA, "table_unique_ponderee", "incertitude_ponderee", NA,
            "homogeneite_ponderee", NA, NA, "importance_exclusions_ponderee",
            NA, rep(NA, 5L), "binomial_pondere", "kaplan_meier_pondere", NA,
            rep("positionnement_modele_pondere", 2L), NA,
            NA, "kannisto_k2_pondere", rep(NA, 9L), "kannisto_k2_pondere", rep(NA, 4L), "incertitude_ponderee",
            rep(NA, 13L), "lissage_pondere",
            rep(NA, 19L)),
  stringsAsFactors = FALSE
)

# Raison de chaque motif de ADMISSION_PONDERATION (textes d'actuary, visés),
# écrite à la suite de « Rôle « montant » : », sauf celle du porteur, message
# complet ; %s : étape ou valeur refusée. Marquée UTF-8 à la source.
RAISONS_REFUS_PONDERATION <- `Encoding<-`(c(
  ponderation_transition_contrat = paste(
    "Rôle « montant » non pris en charge sous une transition du contrat (en cours -> racheté) : la variance",
    "d'un taux de rachat pondéré n'est pas spécifiée quand les contrats d'une même tête sont dépendants, et le",
    "montant y varie en général au cours du contrat."),
  ponderation_etape_non_admise = paste(
    "l'\u00e9tape \u00ab %s \u00bb n'est pas prise en charge sous ce r\u00f4le dans cette version du moteur : sa forme pond\u00e9r\u00e9e par",
    "les montants n'est pas mise en \u0153uvre ; retirer l'\u00e9tape du plan, ou construire sans le r\u00f4le \u00ab montant \u00bb."),
  binomial_pondere = paste(
    "l'estimateur « binomial » est refusé : l'intervalle d'un taux binomial pondéré par les montants n'est pas",
    "spécifié ; retenir « poisson »."),
  kaplan_meier_pondere = paste(
    "l'estimateur « kaplan_meier » est refusé : sa variance est établie sur des décomptes et ne vaut pas pour une",
    "survie pondérée par les montants ; retenir « poisson »."),
  positionnement_modele_pondere = paste(
    "la méthode « %s » est refusée : son inférence repose sur la vraisemblance de Poisson de décomptes, qui ne vaut",
    "pas pour des montants ; retenir « smr »."),
  kannisto_k2_pondere = paste(
    "la méthode « %s » est refusée, comme méthode et comme variante : elle maximise une vraisemblance de Poisson de",
    "décomptes, qui ne vaut pas pour des montants."),
  lissage_pondere = paste(
    "l'étape « lissage » est refusée : sous wh_poisson, la vraisemblance et le choix du paramètre de lissage",
    "portent sur des décomptes et dépendraient de l'unité monétaire ; wh_quadratique exige l'estimateur binomial,",
    "refusé sous ce rôle."),
  table_unique_ponderee = paste(
    "l'étape « table_unique » est refusée : la forme pondérée par les montants de la table unique et de sa",
    "structure par sexe, fondée sur des décomptes, n'est pas spécifiée."),
  incertitude_ponderee = paste(
    "l'étape « incertitude » est refusée : le bootstrap d'une table pondérée par les montants n'est pas spécifié."),
  homogeneite_ponderee = paste(
    "l'étape « homogeneite » est refusée : la loi de ses statistiques est établie sur des décomptes ; faire le",
    "test par une construction sans le rôle « montant »."),
  importance_exclusions_ponderee = paste(
    "l'étape « importance_exclusions » est refusée : la mesure en montants du poids des exclusions n'est pas",
    "spécifiée. Une construction sans le rôle « montant » admet l'étape, mais en décomptes et pour les autres",
    "exclusions seulement : les motifs du montant n'y sont pas évalués, et leurs règles n'y écartent aucune ligne.")), "UTF-8")

# Rôles employés par la recette de rang k du catalogue `catalogue` : requis,
# un parmi, facultatifs, dans cet ordre, sans doublon.
roles_recette <- function(catalogue, k)
  unique(c(catalogue$requis[[k]], unlist(catalogue$un_parmi[[k]], use.names = FALSE),
           catalogue$facultatifs[[k]]))

# Recettes du catalogue `catalogue` qui emploient chaque rôle de `r` : liste
# parallèle à `r` de noms de recettes, dans l'ordre du catalogue.
recettes_du_role <- function(r, catalogue) {
  employes <- lapply(seq_len(nrow(catalogue)), function(k) roles_recette(catalogue, k))
  lapply(r, function(x) catalogue$recette[vapply(employes, function(e) x %in% e, logical(1L))])
}

# Codes de motif de toutes les recettes (union), motifs de chaque recette dans
# l'ordre du catalogue, ligne puis unité et tête : référence de
# exclusion_inconnue (valider_plan(), qui ne connaît pas les rôles) et ordre
# canonique des exclusions (ordres_canoniques(), module construire_table ;
# ADR 0016, point 6.4). Sous la seule recette des lignes : c(MOTIFS_LIGNES, MOTIFS_TETE).
motifs_recettes <- function()
  unique(unlist(lapply(seq_len(nrow(CATALOGUE_RECETTES)), function(k)
    c(CATALOGUE_RECETTES$motifs_ligne[[k]], CATALOGUE_RECETTES$motifs_unite[[k]])), use.names = FALSE))

# Conditions d'évaluation des motifs (#404 ; spécification
# d'actuary-approfondi, commentaire 7406006123, § 2 ; périmètre (A), M698) :
# règle d'évaluabilité écrite une seule fois, indexée par code (un code a un
# seul sens dans toutes les recettes, LIBELLES_MOTIFS) ; un motif absent de
# la table est toujours évalué. Lue par les trois évaluateurs
# (evaluer_motifs(), evaluer_motifs_agregats(), evaluer_motifs_stocks()) au
# lieu de gardes propres, et par l'avertissement exclusion_motif_non_evalue
# de preparer_donnees() (motifs_non_evalues()).
#   roles        : rôles requis, tous déclarés ;
#   segmentation : variable que la segmentation du plan doit employer (NA :
#                  aucune condition) ;
#   etat_de      : porteur de la transition requis (TRANSITIONS$etat_de ;
#                  NA : aucune condition) ; tete_segment_incoherent n'est
#                  évalué que sous une transition de la personne (E2.4 ;
#                  #380, option (c1)) ; unite_segment_incoherent n'a pas de
#                  condition d'etat_de (hors de (c1), avis 7237750968,
#                  § 1 (ii)) ;
#   sexe_table_unique : TRUE si le motif n'est pas évalué quand le rôle sexe
#                  est employé par l'étape table_unique sous la population
#                  regroupée (#484 ; ADR 0022, points 6.2 et 6.4 ; E2.7) :
#                  sexe_manquant seul ; la ligne sans sexe est gardée, et
#                  restituée à part dans la structure par sexe (groupe « sexe
#                  non renseigné ») ; sexe_hors_modalites,
#                  tete_sexe_incoherent et unite_sexe_incoherent restent
#                  évalués (réponse (f) d'actuary) ;
#   recette, roles_recette : recette sous laquelle le code demande des rôles
#                  de plus, et ces rôles, tous déclarés (NA et character(0) :
#                  aucun) ; les quatre tete_* demandent id_contrat sous
#                  stocks_successifs (#190 ; ADR 0016, annotation du
#                  22/12/2026, (d) 3) : sous id_tete seul, l'unité est la
#                  tête et ils doubleraient les unite_*.
CONDITIONS_EVALUATION_MOTIFS <- data.frame(
  motif = c("id_contrat_manquant", "contrat_duplique", "id_tete_manquant", "sexe_manquant", "sexe_hors_modalites",
            "segment_manquant", "annee_naissance_incoherente", "annee_manquante", "annee_non_entiere",
            "annee_hors_periode", "tete_naissance_incoherente", "tete_observee_apres_deces", "tete_sexe_incoherent",
            "tete_segment_incoherent", "unite_sexe_incoherent", "unite_segment_incoherent", "unite_tete_incoherente",
            MOTIFS_MONTANT),
  roles = I(list("id_contrat", "id_contrat", "id_tete", "sexe", "sexe", "segment", "annee_naissance", "annee",
                 "annee", "annee", "id_tete", "id_tete", c("id_tete", "sexe"), c("id_tete", "segment"), "sexe",
                 "segment", c("id_tete", "id_contrat"), "montant", "montant", "montant")),
  segmentation = c(rep(NA_character_, 13L), "segment", NA_character_, "segment", rep(NA_character_, 4L)),
  etat_de = c(rep(NA_character_, 13L), "tete", rep(NA_character_, 6L)),
  sexe_table_unique = c(FALSE, FALSE, FALSE, TRUE, rep(FALSE, 16L)),
  recette = c(rep(NA_character_, 10L), rep("stocks_successifs", 4L), rep(NA_character_, 6L)),
  roles_recette = I(c(rep(list(character(0)), 10L), rep(list("id_contrat"), 4L), rep(list(character(0)), 6L))),
  stringsAsFactors = FALSE
)

# Motifs de `motifs` que la configuration n'évalue pas (#404), d'après
# CONDITIONS_EVALUATION_MOTIFS : vecteur nommé de causes (character), un nom
# par motif non évalué, dans l'ordre de `motifs` (character(0) nommé si
# tous sont évalués). Cause d'un motif : ses causes élémentaires jointes par
# « ; », toutes, dans cet ordre (spécification, § 3) : (1) « rôle « r » non
# déclaré », pour chaque rôle requis absent, dans l'ordre de la table (roles,
# puis roles_recette sous la recette de la ligne) ;
# (2) « « v » non employé par la segmentation du plan », seulement si le
# rôle v est déclaré ; (3) porteur de la transition autre que celui requis ;
# (4) rôle sexe employé par l'étape table_unique sous la population
# regroupée, seulement si le rôle sexe est déclaré (#484).
#   motifs       : codes de motif (character) ;
#   roles        : vecteur nommé rôle -> colonne (seuls les noms sont lus) ;
#   segmentation : sous-ensemble de c("sexe", "segment"), ou NULL ;
#   etat_de      : valeur de TRANSITIONS$etat_de, ou NULL ;
#   sexe_table_unique : TRUE ou FALSE (valeur du prédicat
#                  voie_population_regroupee() du module fermeture, passée
#                  par l'orchestration à preparer_donnees() ; #484), ou NULL ;
#   recette      : nom de la recette retenue (CATALOGUE_RECETTES$recette), ou
#                  NULL (#190).
# NULL : argument sans objet pour l'appelant (evaluer_motifs_agregats(),
# dont aucun motif ne dépend de la segmentation, de la transition ni de la
# recette) ; un motif de `motifs` dont la condition lit un argument NULL est
# une erreur de programmation, jamais une évaluation présumée.
motifs_non_evalues <- function(motifs, roles, segmentation, etat_de, sexe_table_unique, recette) {
  ce <- CONDITIONS_EVALUATION_MOTIFS
  if (!is.null(sexe_table_unique) && !isTRUE(sexe_table_unique) && !isFALSE(sexe_table_unique))
    stop("motifs_non_evalues() : sexe_table_unique doit valoir TRUE, FALSE ou NULL (erreur de programmation).",
         call. = FALSE)
  causes <- vapply(motifs, function(x) {
    k <- match(x, ce$motif)
    if (is.na(k)) return(NA_character_)
    if ((!is.na(ce$segmentation[k]) && is.null(segmentation)) || (!is.na(ce$etat_de[k]) && is.null(etat_de)) ||
        (ce$sexe_table_unique[k] && is.null(sexe_table_unique)) || (!is.na(ce$recette[k]) && is.null(recette)))
      stop(sprintf("motifs_non_evalues() : condition du motif « %s » non lisible, argument absent (erreur de programmation).",
                   x), call. = FALSE)
    absents <- setdiff(c(ce$roles[[k]], if (identical(recette, ce$recette[k])) ce$roles_recette[[k]]), names(roles))
    c_x <- c(if (length(absents)) formuler("rôle « %s » non déclaré", citer(absents)),
             if (!is.na(ce$segmentation[k]) && ce$segmentation[k] %in% names(roles) &&
                 !(ce$segmentation[k] %in% segmentation))
               formuler("« %s » non employé par la segmentation du plan", citer(ce$segmentation[k])),
             if (!is.na(ce$etat_de[k]) && !identical(etat_de, ce$etat_de[k]))
               switch(ce$etat_de[k],
                 tete = formuler(paste("transition du contrat, le segment y étant traité comme un attribut du",
                                       "contrat (E2.4)")),
                 stop(sprintf("motifs_non_evalues() : porteur requis « %s » sans cause (erreur de programmation).",
                              ce$etat_de[k]), call. = FALSE)),
             if (ce$sexe_table_unique[k] && "sexe" %in% names(roles) && isTRUE(sexe_table_unique))
               formuler(paste("rôle « sexe » employé par l'étape table_unique sous la population regroupée : les",
                              "lignes sans sexe sont gardées ; celles d'une tête ou d'une unité sans modalité valide",
                              "sont restituées à part dans la structure par sexe (sexe non renseigné), les autres",
                              "prennent la seule modalité valide de leur tête ou unité")))
    if (length(c_x)) paste(c_x, collapse = " ; ") else NA_character_
  }, character(1L), USE.NAMES = FALSE)
  stats::setNames(causes[!is.na(causes)], motifs[!is.na(causes)])
}

# Catalogue des rôles restitué (exporté) : role, famille, type_admis et
# recettes (recettes qui emploient le rôle, requis, un parmi ou facultatif,
# dans l'ordre de CATALOGUE_RECETTES, jointes par « , » ; "" si aucune ;
# ADR 0016, point 3.1, M330).
catalogue_roles <- function() {
  data.frame(role = CATALOGUE_ROLES$role, famille = CATALOGUE_ROLES$famille,
             type_admis = unname(TYPES_ADMIS[CATALOGUE_ROLES$type]),
             recettes = vapply(recettes_du_role(CATALOGUE_ROLES$role, CATALOGUE_RECETTES), paste,
                               character(1L), collapse = ", "),
             stringsAsFactors = FALSE)
}

# --- outils de dates ----------------------------------------------------------

# Composantes (année, mois 0-11, jour) de jours depuis 1970-01-01. Champs du
# POSIXlt lus par .subset2(), sans dispatch : base ne définit pas $.POSIXlt, et
# une méthode $ de la session ne change pas les composantes (#313).
composantes_date <- function(j) {
  lt <- as.POSIXlt(structure(as.numeric(j), class = "Date"))
  list(an = .subset2(lt, "year") + 1900L, mois = .subset2(lt, "mon"), jour = .subset2(lt, "mday"))
}

# Âge au dernier anniversaire (A.0, T2) :
# an(t) - an(n) - 1{(mois(t), jour(t)) < (mois(n), jour(n))}, sans cas
# particulier : une naissance au 29/02 a son anniversaire le 01/03 des années
# non bissextiles. n, t : jours depuis 1970-01-01 (ou Date) ; NA si l'un
# des deux l'est.
age_revolu <- function(n, t) {
  cn <- composantes_date(n); ct <- composantes_date(t)
  (ct$an - cn$an) - ((ct$mois * 100L + ct$jour) < (cn$mois * 100L + cn$jour))
}

# --- contrôle des types --------------------------------------------------------

entiers_finis <- function(v) {
  v <- v[!is.na(v)]
  all(is.finite(v) & v == trunc(v))
}

# TRUE si la colonne x est du type `type` du catalogue. Une colonne-liste,
# une matrice ou une classe autre que celles admises (POSIXct, difftime...)
# est refusée. Dimension lue par attr() et facteur par a_classe() (R/outils.R,
# #128) : dim() et is.factor() dispatchent sur la classe et lèvent une erreur R
# sur une classe d'encodage « bytes » (mesuré) ; une colonne dont un élément de
# la classe est d'encodage « bytes » est refusée, où qu'il se place dans la
# classe (#150) : a_classe(x, "factor") est vrai pour c(<bytes>, "factor"), et
# la suite (anyNA(), as.character()) lèverait l'erreur R. Un facteur n'est
# admis pour categorie et categorie_ou_entier que bien formé
# (facteur_bien_forme(), #342) : sinon as.character() lèverait l'erreur R
# « malformed factor » à l'extraction.
type_conforme <- function(x, type) {
  if (!is.atomic(x) || !is.null(attr(x, "dim", exact = TRUE)) || classe_bytes(x)) return(FALSE)
  nu <- !is.object(x)
  chaine <- nu && is.character(x)
  entier <- nu && is.integer(x)
  double_entier <- nu && is.double(x) && entiers_finis(x)
  switch(type,
    identifiant = chaine || entier || double_entier,
    categorie = chaine || (a_classe(x, "factor") && facteur_bien_forme(x)),
    categorie_ou_entier = chaine || (a_classe(x, "factor") && facteur_bien_forme(x)) || entier,
    date = identical(class(x), "Date") && is.numeric(unclass(x)) &&
      entiers_finis(unclass(x)),
    entier = entier || double_entier,
    entier_positif = (entier || double_entier) && all(x[!is.na(x)] >= 0),
    numerique = nu && (is.integer(x) || is.double(x)),
    stop(sprintf("type_conforme() : type de catalogue inconnu « %s »", type), call. = FALSE))
}

# Bonne forme d'un facteur (F342, #342 ; M573), seul prédicat de cette règle,
# appelé par type_conforme() pour categorie et categorie_ou_entier, et par
# controler_roles() pour la partie « reçu » du refus : niveaux de type
# character, codes de type integer, chaque code NA ou de 1 au nombre de
# niveaux. Lu sans dispatch : niveaux par attr(exact = TRUE) (levels() et
# nlevels() dispatchent sur la classe), codes par unclass() (primitive, sans
# dispatch ; `[` ou les comparaisons sur x passeraient par Ops.factor),
# nombre de niveaux par longueur_lue() (length() dispatche). Des niveaux NA,
# répétés ou nommés ne sont pas une malformation : as.character() les lit
# sans erreur. Des codes stockés en double (unserialize() d'une sérialisation
# modifiée seulement : structure() les convertit, class<- les refuse) sont
# refusés : as.character() lèverait « malformed factor ».
facteur_bien_forme <- function(x) {
  lv <- attr(x, "levels", exact = TRUE)
  u <- unclass(x)
  is.character(lv) && is.integer(u) && all(is.na(u) | (u >= 1L & u <= longueur_lue(lv)))
}

# Valeurs d'une colonne de libellés : libellé de chaque ligne pour un facteur
# (libelles_facteur() ; NA si le code ou le niveau est NA), colonne telle
# quelle sinon. x : colonne conforme (type_conforme()).
libelles_colonne <- function(x) if (is.factor(x)) libelles_facteur(x, seq_len(longueur_lue(x))) else x

# Colonne d'un rôle de libellés ou d'identifiants (segment, id_tete,
# id_contrat), lue pour les contrôles (#569 ; ADR 0016, annotation du
# 25/12/2026, (f)) : une valeur vide, chaîne sans caractère ou faite des seuls
# espaces U+0020, y vaut NA ; pour un identifiant, faite des seuls espaces de
# catégorie Zs (ESPACES_DE_BORD), insécables compris (#642 ; décision du
# mainteneur du 26/12/2026, M1238) : la case paraît vide, et deux personnes ainsi
# codées seraient confondues. Une chaîne qui ne se convertit pas en UTF-8 n'est
# pas jugée vide. Aucune autre chaîne n'est changée (" a", "NA" restent des
# valeurs), les nombres non plus. Les données ne sont pas modifiées : les
# observations se forment sur la colonne d'origine. Règle appliquée aux valeurs
# distinctes. NULL si le rôle n'est pas déclaré.
lire_sans_vide <- function(donnees, roles, role) {
  if (!(role %in% names(roles))) return(NULL)
  x <- libelles_colonne(lire_champ(donnees, roles[[role]]))
  if (is.character(x)) {
    u <- unique(x)
    if (role == "segment") {
      vides <- which(!is.na(u) & !grepl("[^ ]", u, useBytes = TRUE))
    } else {
      # Crible par octets, pour la durée seule : une chaîne qui porte un octet
      # ASCII autre que l'espace n'est pas faite d'espaces.
      e <- convertir_chaines(u, which(!is.na(u) & !grepl("[^ \\x80-\\xff]", u, perl = TRUE, useBytes = TRUE)))
      vides <- e$rangs[!grepl(sprintf("[^%s]", intToUtf8(ESPACES_DE_BORD)), e$utf8, perl = TRUE)]
    }
    # Par les rangs : x %in% u[vides] lève une erreur R en présence d'une chaîne
    # « bytes » et d'une valeur vide non ASCII.
    if (length(vides)) x[match(x, u) %in% vides] <- NA
  }
  x
}

# Conversion en UTF-8 des chaînes u[k], celles qu'etat_chaines() écarte étant
# laissées de côté (#642). Rend list(rangs, utf8) : rangs, dans u, des chaînes
# converties, et ces chaînes.
convertir_chaines <- function(u, k) {
  while (!is.na((etat <- etat_chaines(u[k]))$motif)) k <- k[-etat$lignes]
  list(rangs = k, utf8 = etat$utf8)
}

# --- refus au niveau des rôles (A.1) ------------------------------------------

# Chaînes de l'utilisateur citées dans un message (#111, #94) : règle unique
# neutraliser_citation() (R/outils.R) : chaîne « bytes » citée sous un
# repère (sprintf() lèverait « translating strings with "bytes" encoding is
# not allowed » au lieu du refus), caractères de contrôle et séparateurs de
# ligne écrits <U+XXXX>, octets qui ne sont pas de l'UTF-8 valide écrits
# <xx>, marque UTF-8. Rend le vecteur neutralisé, sans paste ; NA reste NA.
citer <- function(x) neutraliser_citation(x)

# Valeurs citées entre guillemets, jointes par « , » : texte formé, argument
# admis de formuler() sans nouvelle citation (ADR 0007, annotation du
# 05/11/2026, (c) 3 ; #127). Les guillemets sont marqués par texte_moteur()
# avant le collage : sous la locale C, paste0() traduirait des guillemets non
# marqués (paquet installé sous C) mêlés à une citation marquée UTF-8 et en
# écrirait les octets « <c2><ab> » (mesuré, même annotation, (b)).
liste_guillemets <- function(x)
  paste0(texte_moteur("« "), citer(x), texte_moteur(" »"), collapse = ", ")

# Message du refus `aucune_recette` (texte visé par actuary, #169, avis du
# 08/11/2026) : pour chaque recette listée, ses rôles requis absents puis,
# pour chaque groupe `un_parmi` non couvert, « un rôle parmi ... ».
#   recettes : noms des recettes listées ;
#   requis   : liste parallèle des rôles requis absents ;
#   groupes  : liste parallèle des groupes un_parmi non couverts.
message_aucune_recette <- function(recettes, requis, groupes) {
  manquants <- vapply(seq_along(recettes), function(k)
    paste(c(if (length(requis[[k]])) liste_guillemets(requis[[k]]) else character(0),
            vapply(groupes[[k]], function(g) formuler("un rôle parmi %s", liste_guillemets(g)), character(1L))),
          collapse = ", "), character(1L))
  formuler("Aucune recette d'exposition ne s'applique ; rôles requis absents, recette par recette : %s.",
           paste(formuler("recette « %s » : %s", citer(recettes), manquants), collapse = " ; "))
}

# Refus `recettes_concurrentes` (ADR 0016, point 2.2, refus 5) : des rôles
# discriminants de plusieurs recettes du catalogue `catalogue` sont déclarés
# ensemble ; la recette n'est pas choisie à la place de l'utilisateur. Ne lit
# que les noms des rôles. Rend NULL, invisible.
controler_recettes_concurrentes <- function(roles, catalogue) {
  r <- names(roles)
  propres <- lapply(catalogue$discriminants, function(d) r[r %in% d])
  k <- which(lengths(propres) > 0L)
  if (length(k) > 1L)
    refuser("donnees", "recettes_concurrentes",
            formuler(paste("Les rôles déclarés relèvent de plusieurs recettes d'exposition (rôles propres à chacune : %s) ;",
                           "la recette n'est pas choisie à la place de l'utilisateur : retirer les rôles de la recette qui ne",
                           "s'applique pas, la construction est refusée."),
                     paste(formuler("recette « %s » : %s (colonnes %s)", citer(catalogue$recette[k]),
                                    vapply(propres[k], liste_guillemets, character(1L)),
                                    vapply(propres[k], function(x) liste_guillemets(roles[x]), character(1L))),
                           collapse = " ; ")),
            list(recette = catalogue$recette[k], role = unlist(propres[k], use.names = FALSE),
                 colonne = unname(roles[unlist(propres[k], use.names = FALSE)])))
  invisible(NULL)
}

# Recette déduite des rôles (ADR 0007, point 5.3 ; ADR 0016, point 2.1),
# seul endroit où s'écrit la sélection : la recette du catalogue `catalogue`
# dont tous les rôles requis sont déclarés et dont chaque groupe `un_parmi` a
# au moins un rôle déclaré ; des discriminants de deux recettes déclarés
# ensemble sont un refus (recettes_concurrentes) ; aucune recette complète :
# refus aucune_recette, qui liste la recette dont des rôles propres sont
# déclarés, sinon toutes, dans l'ordre du catalogue. Arguments `catalogue` et
# `matrice` par défaut les constantes du package : injection en test (M247 ;
# #196) ; la matrice injectée doit porter les lignes de la recette d'un
# catalogue injecté, sans quoi la matrice de la recette rendue est vide. Rend
# la valeur validée que construire_table() transmet aux étapes (#82) :
# list(recette, convention_native, roles_requis, roles_employes, seam, motifs
# (ligne puis unité et tête), matrice (lignes de `matrice` de la recette,
# sans la colonne recette), ponderation_montants (TRUE si et seulement si un
# rôle déclaré est de la famille `ponderation` de CATALOGUE_ROLES ; seule règle
# par laquelle un autre module sait qu'une construction est pondérée ; ADR
# 0027, point 2), montants_par_tete (pondération avec le rôle id_tete déclaré :
# montants d'une même tête sommés, sinon pris contrat par contrat ; ADR 0027,
# point 6.6), montants_par_ligne (pondération sans le rôle id_contrat : chaque
# ligne comptée comme un contrat ; ADR 0027, point 6.6), unite_tiree (unité
# que tire le bootstrap de la table finale : « tete » si le rôle id_tete est
# déclaré, « contrat » sinon ; ADR 0028, point 4.4 ; #643)) ; les étapes lisent
# ses propriétés, non son nom (ADR 0016, point 4.4).
deduire_recette <- function(roles, catalogue = CATALOGUE_RECETTES, matrice = MATRICE_RECETTES) {
  controler_recettes_concurrentes(roles, catalogue)
  r <- names(roles)
  requis <- lapply(catalogue$requis, function(q) setdiff(q, r))
  groupes <- lapply(catalogue$un_parmi, function(u) Filter(function(g) !any(g %in% r), u))
  complete <- which(lengths(requis) == 0L & lengths(groupes) == 0L)
  if (!length(complete)) {
    propres <- which(vapply(catalogue$discriminants, function(d) any(d %in% r), logical(1L)))
    k <- if (length(propres) == 1L) propres else seq_len(nrow(catalogue))
    refuser("donnees", "aucune_recette", message_aucune_recette(catalogue$recette[k], requis[k], groupes[k]),
            list(recette = catalogue$recette[k], role = stats::setNames(requis[k], catalogue$recette[k]),
                 un_parmi = stats::setNames(groupes[k], catalogue$recette[k])))
  }
  if (length(complete) > 1L)
    stop(sprintf("deduire_recette() : recettes %s complètes sans discriminant concurrent (catalogue mal formé).",
                 paste(catalogue$recette[complete], collapse = ", ")), call. = FALSE)
  k <- complete
  ponderation <- any(r %in% CATALOGUE_ROLES$role[CATALOGUE_ROLES$famille == "ponderation"])
  m <- matrice[matrice$recette == catalogue$recette[k],
               c("etape", "estimateur", "admis", "role_requis", "motif"), drop = FALSE]
  rownames(m) <- NULL
  list(recette = catalogue$recette[k], convention_native = catalogue$convention_native[k],
       roles_requis = catalogue$requis[[k]], roles_employes = roles_recette(catalogue, k),
       seam = catalogue$seam[k], motifs = c(catalogue$motifs_ligne[[k]], catalogue$motifs_unite[[k]]),
       matrice = m, ponderation_montants = ponderation, montants_par_tete = ponderation && "id_tete" %in% r,
       montants_par_ligne = ponderation && !("id_contrat" %in% r),
       unite_tiree = if ("id_tete" %in% r) "tete" else "contrat")
}

# Assistants de décompte de lignes, partagés par controler_lignes_donnees()
# (#312) et par controler_lignes_extraites() (#319, #322), la postcondition de
# l'extraction des étapes `donnees` et `importance_exclusions`.
# decompte_colonne() rend, non converti, le nombre de lignes d'une colonne :
# dim[1] si elle porte un attribut dim (matrice, tableau) ; NROW(), avec
# dispatch, pour une liste munie d'une classe autre que « bytes » (POSIXlt,
# colonne data.frame : son nombre de lignes n'est défini que par sa méthode) ;
# sinon longueur_lue(), sans dispatch (vecteur atomique classé ou non, liste
# nue, classe « bytes » que NROW() ne lit pas : erreur R). Une telle liste est
# dite « par méthode » ; sous `par_methode = FALSE`, decompte_colonne() ne
# l'appelle pas et rend NULL (#368 : empiler_stocks() et table_reference() la
# refusent plus loin sous leur propre motif, colonne non atomique, colonne mal
# typée ou inconnue, et ne doivent lever aucune erreur R sous une méthode
# length() ou dim() qui en lève une). decompte_lisible()
# juge une valeur ainsi rendue, avant toute conversion (une méthode length() ou
# dim() de la classe peut rendre « abc », NA ou deux valeurs) : numérique
# (is.numeric(), avec dispatch, comme avant #322 : une Date, un facteur ou une
# durée ne sont pas des décomptes ; un rendu autre que TRUE ou FALSE vaut non
# numérique), puis, sur unclass() (#322, point 1 : aucune méthode is.na(),
# >= ni == de la classe, dont un rendu de deux valeurs lèverait l'erreur R de
# &&), de longueur 1, non NA, entière, entre 0 et .Machine$integer.max (au-delà,
# %d lèverait une erreur R). decomptes_colonnes(x) parcourt les colonnes de la
# liste x par position (unclass() : jamais [[, names(), ncol() ni length(x),
# qui dispatchent ; coût en O(colonnes), aucune colonne copiée) et rend les
# valeurs rendues (rendus), leur lisibilité (lisibles), les décomptes en double
# (lc, as.double(unclass()), NA si illisibles), les colonnes laissées à leur
# refus propre (ignorees : rendu NULL, colonnes par méthode sous `par_methode =
# FALSE`, toutes FALSE sinon ; l'appelant les écarte des colonnes discordantes)
# et les noms des colonnes (noms_colonnes_lus(), seule lecture des noms de
# colonnes de ces contrôles).
# Précondition : liste cohérente (colonnes_lues(), #344) ; sinon erreur de
# programmation, stop() : les appelants refusent une liste incohérente avant.
# colonnes_decompte_citees(k, dec, classes) : texte d'une ligne par colonne
# discordante de position k (au plus NB_LIGNES_CITEES, puis leur nombre
# restant), « colonne « nom » : décompte » ou, si illisible, son type et sa
# longueur ; si `classes` (liste des classes des colonnes, par position) est
# donnée : « colonne « nom » (classe c) : ... ». classes_colonnes_citees(k,
# classes) : classes distinctes de ces colonnes citées. Une erreur levée par
# une méthode se propage (R2 de #312).
decompte_lisible <- function(v) {
  if (!isTRUE(is.numeric(v))) return(FALSE)
  u <- unclass(v)
  is.numeric(u) && length(u) == 1L && !is.na(u) && u >= 0 && u <= .Machine$integer.max && u == trunc(u)
}

decompte_colonne <- function(v, par_methode = TRUE) {
  dm <- attr(v, "dim", exact = TRUE)
  if (!is.null(dm)) return(dm[1L])
  if (is.list(v) && !is.null(attr(v, "class", exact = TRUE)) && !classe_bytes(v)) return(if (par_methode) NROW(v))
  longueur_lue(v)
}

decomptes_colonnes <- function(x, par_methode = TRUE) {
  if (!colonnes_lues(x)$coherente)
    stop("decomptes_colonnes() : liste de colonnes et noms de colonnes de longueurs différentes (erreur de programmation).",
         call. = FALSE)
  rendus <- lapply(unclass(x), decompte_colonne, par_methode = par_methode)
  lisibles <- vapply(rendus, decompte_lisible, logical(1L))
  lc <- rep(NA_real_, length(rendus))
  lc[lisibles] <- vapply(rendus[lisibles], function(v) as.double(unclass(v)), numeric(1L))
  ignorees <- if (par_methode) rep(FALSE, length(rendus)) else unname(vapply(rendus, is.null, logical(1L)))
  list(rendus = rendus, lisibles = lisibles, lc = lc, ignorees = ignorees, noms = noms_colonnes_lus(x))
}

colonnes_decompte_citees <- function(k, dec, classes = NULL) {
  cites <- utils::head(k, NB_LIGNES_CITEES)
  colonnes_citees <- vapply(cites, function(i) {
    tete <- if (is.null(classes)) formuler("colonne « %s »", citer(dec$noms[i]))
            else formuler("colonne « %s » (classe %s)", citer(dec$noms[i]), paste(citer(classes[[i]]), collapse = "/"))
    if (dec$lisibles[i]) formuler("%s : %.0f", tete, dec$lc[i])
    else formuler("%s : illisible (type « %s », longueur %d)", tete,
                  citer(typeof(dec$rendus[[i]])), longueur_lue(dec$rendus[[i]]))
  }, character(1L))
  if (length(k) > NB_LIGNES_CITEES)
    colonnes_citees <- c(colonnes_citees, formuler("et %d autre(s) colonne(s)", length(k) - NB_LIGNES_CITEES))
  colonnes_citees
}

# Classes distinctes des colonnes citées (les NB_LIGNES_CITEES premières de k),
# jointes par « , » ; classes : liste des classes des colonnes, par position.
# Conseil du refus d'une extraction par un data.frame ordinaire (#319).
classes_colonnes_citees <- function(k, classes) {
  cites <- vapply(unique(classes[utils::head(k, NB_LIGNES_CITEES)]),
                  function(cl) paste(citer(cl), collapse = "/"), character(1L))
  paste(cites, collapse = ", ")
}

# Colonnes citées avec leur classe : « nom » (classe c), jointes par « , » ;
# classes : liste parallèle à `colonnes`. Cause « identité des colonnes de
# rôle » sous une entrée de classe exactement « data.frame » (#319).
colonnes_classe_citees <- function(colonnes, classes)
  paste(vapply(seq_along(colonnes), function(i)
    formuler("« %s » (classe %s)", citer(colonnes[i]), paste(citer(classes[[i]]), collapse = "/")),
    character(1L)), collapse = ", ")

# Noms de colonnes lus sans dispatch (attr(), character(n) à défaut de noms).
# La longueur de l'attribut names n'est pas toujours celle de la liste :
# `[.data.frame` sous une classe dont length() ment rend une liste d'un élément
# munie de noms à plusieurs. Cette cohérence est lue par colonnes_lues(), et
# contrôlée par les deux appelants de decomptes_colonnes() avant tout parcours :
# controler_lignes_donnees() (#344) et controler_lignes_extraites() (#322).
# Seule lecture des noms de colonnes de decomptes_colonnes(), de colonnes_lues()
# et de controler_lignes_extraites() (#322, point 4).
noms_colonnes_lus <- function(x) {
  noms <- attr(x, "names", exact = TRUE)
  if (is.null(noms)) character(length(unclass(x))) else noms
}

# Cohérence de la liste des colonnes et de ses noms (F344, #344, #345), seule
# lecture de cette règle : nombre de colonnes de la liste (length(unclass(x)),
# sans dispatch), nombre de noms (noms_colonnes_lus() : un attribut names
# absent vaut autant de noms vides que de colonnes, donc accord) et leur accord.
# Une liste incohérente n'est pas parcourue (decomptes_colonnes() : erreur de
# programmation ; ailleurs, l'erreur R « 'names' attribute [8] must be the same
# length as the vector [1] »). Précondition : x est une liste. Rend
# list(nombre_colonnes, nombre_noms, coherente), les deux nombres en integer.
colonnes_lues <- function(x) {
  nombre_colonnes <- length(unclass(x))
  nombre_noms <- length(noms_colonnes_lus(x))
  list(nombre_colonnes = nombre_colonnes, nombre_noms = nombre_noms,
       coherente = nombre_colonnes == nombre_noms)
}

# Constat d'une liste incohérente (rendu de colonnes_lues()), formé une fois et
# cité tel quel par les refus de controler_lignes_donnees() (#344), de
# controler_lignes_extraites() (#345), de table_reference() et
# d'empiler_stocks() (#355) : « liste de N colonne(s) pour M nom(s) de
# colonne ».
constat_colonnes_lues <- function(lues)
  formuler("liste de %d colonne(s) pour %d nom(s) de colonne", lues$nombre_colonnes, lues$nombre_noms)

# Première position où l'extraction s'écarte de l'entrée, cause « colonnes » de
# la postcondition de #319 sous une entrée de classe exactement « data.frame » :
# la plus petite des positions où le nom diffère, où le décompte de lignes de la
# colonne extraite (lc, NA si illisible) n'est pas `attendu` (la colonne que
# `[.data.frame` retire laisse un élément NULL, de décompte 0, à sa place, alors
# que les noms se décalent : deux noms répétés peuvent s'y confondre), et où le
# nombre de colonnes manque ou excède. Rend list(position, decalee, autres) ;
# NULL si les noms, le nombre et les décomptes concordent. Quand une autre
# position écartée la suit : `decalee` si la colonne extraite à la première
# position est un élément vide laissé par `[.data.frame` (NULL, d'après `nuls`,
# vecteur logique par position lu sans dispatch ; les colonnes suivantes sont
# alors décalées), `autres` sinon (la première colonne est elle-même fausse,
# même si elle rend 0 valeur : rien n'est décalé par elle, les écarts suivants
# ont leur propre cause).
premiere_ecart_colonnes <- function(nom_c, nom_d, lc, attendu, nuls) {
  m <- min(length(nom_c), length(nom_d))
  a <- nom_c[seq_len(m)]; b <- nom_d[seq_len(m)]
  noms <- which(is.na(a) != is.na(b) | (!is.na(a) & !is.na(b) & a != b))
  nombre <- if (length(nom_c) != length(nom_d)) seq.int(m + 1L, max(length(nom_c), length(nom_d))) else integer(0)
  ecarts <- sort(unique(c(noms, which(is.na(lc) | lc != attendu), nombre)))
  if (!length(ecarts)) return(NULL)
  p <- ecarts[1L]
  suite <- length(ecarts) > 1L
  vide <- p <= length(nuls) && nuls[p]
  list(position = p, decalee = suite && vide, autres = suite && !vide)
}

# Écart entre les noms de colonnes de l'extraction (nom_c) et ceux de
# l'entrée (nom_d), cause « colonnes » du contrôle (1 bis) de #319 : leur
# nombre s'il diffère, les colonnes absentes de l'extraction (ou renommées :
# l'ancien nom), celles en trop (le nouveau nom), au plus NB_LIGNES_CITEES de
# chaque sorte puis leur nombre restant ; les colonnes en trop sans nom (nom
# vide ou NA, ce que laisse `[.data.frame` à la place d'une colonne retirée) ne
# sont pas citées par leur nom mais comptées (« N colonne(s) sans nom ») ; à
# défaut d'écart de noms, l'ordre ou les répétitions. `premiere` (rendu de
# premiere_ecart_colonnes() complété de `classe`, la classe de la colonne de
# l'entrée à cette position ; NULL par défaut) : la colonne de l'entrée à la
# première position écartée est citée avec sa position et sa classe, seule à
# l'être, puis, si l'extraction est décalée à partir d'elle (`decalee`),
# « extraction décalée à partir de cette colonne », ou, si d'autres positions
# s'écartent sans que la première décale rien (`autres`), « autres écarts à
# partir de la position N+1 » (N : la première position ; sans classe). Rend un
# morceau de texte par élément (l'appelant les joint par « ; »).
colonnes_ecart_citees <- function(nom_c, nom_d, premiere = NULL) {
  absentes <- setdiff(nom_d, nom_c)
  ajoutees <- nom_c[!(nom_c %in% nom_d)]
  sans_nom <- is.na(ajoutees) | !nzchar(ajoutees)
  en_trop <- unique(ajoutees[!sans_nom])
  morceaux <- character(0)
  if (length(nom_c) != length(nom_d))
    morceaux <- c(morceaux, formuler("%d colonne(s) au lieu de %d", length(nom_c), length(nom_d)))
  if (length(absentes))
    morceaux <- c(morceaux, formuler("absente(s) : %s", liste_guillemets(utils::head(absentes, NB_LIGNES_CITEES))))
  if (length(absentes) > NB_LIGNES_CITEES)
    morceaux <- c(morceaux, formuler("et %d autre(s) absente(s)", length(absentes) - NB_LIGNES_CITEES))
  if (length(en_trop))
    morceaux <- c(morceaux, formuler("en trop : %s", liste_guillemets(utils::head(en_trop, NB_LIGNES_CITEES))))
  if (length(en_trop) > NB_LIGNES_CITEES)
    morceaux <- c(morceaux, formuler("et %d autre(s) en trop", length(en_trop) - NB_LIGNES_CITEES))
  if (any(sans_nom))
    morceaux <- c(morceaux, formuler("%d colonne(s) sans nom", sum(sans_nom)))
  if (!length(absentes) && !length(en_trop) && !any(sans_nom))
    morceaux <- c(morceaux, formuler("mêmes noms de colonnes, dans un autre ordre ou répétés"))
  if (!is.null(premiere)) {
    morceaux <- c(morceaux,
                  formuler("colonne « %s » (position %d, classe %s), première position où l'extraction s'écarte des données",
                           citer(nom_d[premiere$position]), premiere$position, paste(citer(premiere$classe), collapse = "/")))
    if (premiere$decalee)
      morceaux <- c(morceaux, formuler("extraction décalée à partir de cette colonne"))
    if (premiere$autres)
      morceaux <- c(morceaux, formuler("autres écarts à partir de la position %d", premiere$position + 1L))
  }
  morceaux
}

# Décomptes de lignes d'un data.frame (#312), contrôle « (1) forme » des
# données : .row_names_info(donnees, 2L) (attribut row.names, lu sans dispatch ;
# la valeur que lisent dim.data.frame, `[.data.frame` et le rapport), nrow()
# (avec dispatch : seule lecture avec dispatch du nombre de lignes de
# l'entrée qu'admette la garde de #354) et le nombre de lignes de chaque
# colonne, toutes les colonnes, doivent être égaux ; sinon
# refus donnees_mal_formees, sans rien corriger. Une méthode dim() de la
# classe qui lève une erreur la propage (R2 de #312). Colonnes parcourues par
# position, décompte de chacune lu comme le décrivent les assistants
# decomptes_colonnes() et decompte_colonne() ci-dessus : un décompte non
# lisible rend la colonne discordante, son décompte NA, et le message cite le
# type et la longueur de la valeur rendue. Une erreur levée par la méthode se
# propage (R2). Noms de lignes illisibles (NA) : aucune colonne n'est
# comparée. Message d'une ligne : décomptes divergents, au plus
# NB_LIGNES_CITEES colonnes citées puis leur nombre restant ; details :
# classe, lignes (noms de lignes, NA si illisibles), nrow (NA si illisible),
# colonne, position et lignes_colonne (toutes les colonnes discordantes, sans
# plafond ; NA pour une colonne illisible). Avant tout décompte, et avant
# nrow() qui dispatche, la liste des colonnes doit avoir autant d'éléments que
# ses noms (colonnes_lues(), #344) : sinon refus donnees_mal_formees, qui cite
# constat_colonnes_lues() ; details : classe, nombre_colonnes, nombre_noms.
# Précondition : donnees est une liste classée data.frame (controler_roles()
# refuse le reste avant). Rend TRUE si les décomptes concordent.
controler_lignes_donnees <- function(donnees) {
  lues <- colonnes_lues(donnees)
  if (!lues$coherente)
    refuser("donnees", "donnees_mal_formees",
            formuler(paste("Les données sont un data.frame mal formé : la liste de ses colonnes et ses noms de colonnes n'ont",
                           "pas la même longueur (%s ; classe %s). Le moteur ne choisit pas entre ces décomptes, et ne les",
                           "corrige pas : passer un data.frame dont la liste des colonnes et les noms de colonnes ont la même",
                           "longueur."),
                     constat_colonnes_lues(lues), paste(citer(class(donnees)), collapse = "/")),
            list(classe = class(donnees), nombre_colonnes = lues$nombre_colonnes, nombre_noms = lues$nombre_noms))
  rn <- .row_names_info(donnees, 2L)
  nr <- nrow(donnees)
  lisible_nr <- decompte_lisible(nr)
  # Décompte lisible : lu sur unclass() avant toute comparaison ou conversion (#322, C2 de l'audit : `==` et
  # as.integer() dispatcheraient sur la classe de la valeur rendue par dim()).
  if (lisible_nr) nr <- as.double(unclass(nr))
  dec <- decomptes_colonnes(donnees)
  lc <- dec$lc
  k <- if (is.na(rn)) integer(0) else which(is.na(lc) | lc != rn)
  if (!is.na(rn) && lisible_nr && nr == rn && !length(k)) return(TRUE)
  noms <- dec$noms
  colonnes_citees <- colonnes_decompte_citees(k, dec)
  refuser("donnees", "donnees_mal_formees",
          formuler(paste("Les données sont un data.frame mal formé : nrow(), les noms de lignes et les colonnes",
                         "n'y donnent pas un même nombre de lignes (%s). Le moteur ne choisit pas entre ces",
                         "décomptes, et ne les corrige pas : passer un data.frame dont nrow(), les noms de",
                         "lignes et chaque colonne comptent le même nombre de lignes."),
                   paste(c(if (is.na(rn)) "noms de lignes : illisibles" else formuler("noms de lignes : %d", rn),
                           if (!lisible_nr)
                             formuler("nrow() : illisible (type « %s », longueur %d)", citer(typeof(nr)), longueur_lue(nr))
                           else if (!is.na(rn) && nr == rn) formuler("nrow() : %d", as.integer(nr))
                           else formuler("nrow() : %d, classe %s", as.integer(nr),
                                         paste(citer(class(donnees)), collapse = "/")),
                           colonnes_citees),
                         collapse = " ; ")),
          list(classe = class(donnees), lignes = rn, nrow = if (lisible_nr) as.integer(nr) else NA_integer_,
               colonne = noms[k], position = k, lignes_colonne = lc[k]))
}

# Refus d'une modalité de segment qui porte un caractère de commande ou un
# séparateur de ligne (#576 ; ADR 0016, annotation du 25/12/2026, (g) ; M1218) :
# défaut du fichier, non d'une ligne, donc sans règle d'exclusion. Ensemble de
# caractères : citation_a_neutraliser() (R/outils.R), seule définition. Seules
# les valeurs présentes sont jugées, une fois chacune ; NA et chaîne vide
# passent (segment_manquant). Une chaîne qui ne se convertit pas en UTF-8
# (etat_chaines()) n'est pas jugée : citation_a_neutraliser() la signalerait
# aussi, et elle garde le refus du module rapport.
#   x : colonne du rôle segment, de type conforme ; colonne : son nom.
# Rend NULL, invisible.
controler_caracteres_segment <- function(x, colonne) {
  v <- libelles_colonne(x)
  if (!is.character(v)) return(invisible(NULL))
  u <- unique(v[!is.na(v)])
  k <- seq_along(u)  # rangs, dans u, des valeurs jugées
  # etat_chaines() rend un seul motif d'écart par appel (trois motifs).
  while (!is.na((etat <- etat_chaines(u[k]))$motif)) k <- k[-etat$lignes]
  k <- k[citation_a_neutraliser(etat$utf8)]
  if (!length(k)) return(invisible(NULL))
  fautives <- u[k]
  # Par les rangs : v %in% fautives lève une erreur R si v porte une chaîne
  # « bytes » et que fautives, sans elle, n'est pas ASCII (mesuré).
  lignes <- which(match(v, u) %in% k)
  refuser("donnees", "segment_caractere_de_controle",
          formuler(paste("Rôle « segment », colonne « %s » : %d modalité(s) porte(nt) un caractère invisible (tabulation,",
                         "saut de ligne ou autre caractère de commande), sur %d ligne(s), premières lignes %s%s : %s%s",
                         "(chaque caractère invisible est écrit ici <U+XXXX>). La base est refusée et aucune règle",
                         "d'exclusion ne s'applique : corriger la colonne à la source, ou la lecture du fichier",
                         "(séparateur, guillemets, fins de ligne)."),
                   citer(colonne), length(fautives), length(lignes),
                   paste(formuler("%d", utils::head(lignes, NB_LIGNES_CITEES)), collapse = ", "),
                   if (length(lignes) > NB_LIGNES_CITEES) " et suivantes" else "",
                   liste_guillemets(utils::head(fautives, NB_LIGNES_CITEES)),
                   if (length(fautives) > NB_LIGNES_CITEES) " et suivantes" else ""),
          list(role = "segment", colonne = colonne, modalites = fautives, lignes = lignes))
}

# Espaces de bord d'un identifiant (#642 ; M1234) : espaces de début et de fin
# de catégorie Unicode Zs, 17 points de code (base Unicode 15.0). Un identifiant
# fait de ces seuls espaces est manquant (lire_sans_vide()).
ESPACES_DE_BORD <- c(0x20L, 0xA0L, 0x1680L, 0x2000L:0x200AL, 0x202FL, 0x205FL, 0x3000L)

# Écritures d'un rôle d'identifiant (id_contrat, id_tete), jugées sur les
# valeurs distinctes (#642). NULL si le rôle n'est pas déclaré ou si la colonne
# est un nombre. Une chaîne qui ne se convertit pas en UTF-8 (etat_chaines())
# n'est pas jugée : elle garde le refus du module rapport. Un identifiant fait
# des seuls espaces est manquant (lire_sans_vide()), et n'est pas jugé non plus.
# Rend list :
#   valeurs   : colonne, valeurs vides lues NA ; distinctes : ses valeurs
#               distinctes, telles que reçues ; utf8 : les mêmes, converties ;
#   cles      : les mêmes sans leurs espaces de bord, pour la seule comparaison ;
#   commande, bord, ambigus : rangs, dans distinctes, des identifiants à
#               caractère de commande, à espace de bord, et de ceux qu'une autre
#               écriture ne distingue que par ses espaces de bord (écritures d'un
#               même identifiant voisines).
ecritures_identifiant <- function(donnees, roles, role) {
  v <- lire_sans_vide(donnees, roles, role)
  if (!is.character(v)) return(NULL)
  u <- unique(v[!is.na(v)])
  # Les valeurs d'ASCII imprimable, sans conversion ni caractère de commande, ne
  # vont pas à citation_a_neutraliser(), qui travaille élément par élément.
  imprimable <- !grepl("[^ -~]", u, useBytes = TRUE)
  e <- convertir_chaines(u, which(!imprimable))
  k <- e$rangs
  utf8 <- u
  utf8[k] <- e$utf8
  # Crible par octets, pour la durée seule : il retient plus que l'ensemble de
  # citation_a_neutraliser() (R/outils.R), seule juge et seule définition.
  crible <- k[grepl("[\\x01-\\x1f\\x7f\\xc2\\xe2]", e$utf8, perl = TRUE, useBytes = TRUE)]
  commande <- crible[citation_a_neutraliser(utf8[crible])]
  juges <- sort(c(which(imprimable), k))
  classe <- intToUtf8(ESPACES_DE_BORD)
  # Sans (?<!…), une longue suite d'espaces internes serait relue depuis chacun
  # de ses espaces : même résultat, durée quadratique.
  motif <- sprintf("^[%s]+|(?<![%s])[%s]+\\z", classe, classe, classe)
  bord <- juges[grepl(motif, utf8[juges], perl = TRUE)]
  cles <- utf8
  cles[bord] <- gsub(motif, "", utf8[bord], perl = TRUE)
  ambigus <- integer(0)
  if (length(bord)) {
    cj <- cles[juges]
    ambigus <- juges[duplicated(cj) | duplicated(cj, fromLast = TRUE)]
    ambigus <- ambigus[order(match(cles[ambigus], cles[ambigus]))]
  }
  list(valeurs = v, distinctes = u, utf8 = utf8, cles = cles, commande = commande, bord = bord, ambigus = ambigus)
}

# Lignes des identifiants de rangs k. Par les rangs : v %in% x lève une erreur R
# en présence d'une chaîne « bytes » (controler_caracteres_segment()).
lignes_ecritures <- function(e, k) which(match(e$valeurs, e$distinctes) %in% k)

# Identifiants x (UTF-8) dont chaque espace de bord est écrit <U+XXXX>, pour les
# messages ; les espaces internes restent tels quels.
rendre_bords_visibles <- function(x)
  vapply(x, function(s) {
    p <- utf8ToInt(s)
    espace <- p %in% ESPACES_DE_BORD
    bord <- cumsum(!espace) == 0L | rev(cumsum(rev(!espace))) == 0L
    paste(ifelse(bord, sprintf("<U+%04X>", p), intToUtf8(p, multiple = TRUE)), collapse = "")
  }, "", USE.NAMES = FALSE)

# Refus des identifiants de contrat et de tête (#642 ; M1234), dans cet ordre :
# identifiant à caractère de commande (identifiant_caractere_de_controle), puis
# identifiants du même rôle qui ne diffèrent que par des espaces de bord
# (identifiants_ambigus). C'est la correspondance entre lignes et personnes ou
# contrats qui est douteuse, et non une ligne : la base est refusée, sans règle
# d'exclusion ; toutes les lignes reçues sont jugées. Chaque refus nomme les deux
# rôles s'ils sont tous deux en cause. details : role, colonne, identifiants
# (valeurs exactes) et lignes, ces deux derniers en listes nommées par rôle. Une
# seule écriture à espace de bord n'est que signalée (avertir_espaces_de_bord()).
# Rend NULL, invisible.
controler_identifiants <- function(donnees, roles) {
  ecritures <- lapply(c(id_contrat = "id_contrat", id_tete = "id_tete"),
                      function(q) ecritures_identifiant(donnees, roles, q))
  en_cause <- function(nature) {
    e <- ecritures[vapply(ecritures, function(e) length(e[[nature]]) > 0L, NA)]
    list(ecritures = e, details = list(role = names(e), colonne = unname(roles[names(e)]),
                                       identifiants = lapply(e, function(e) e$distinctes[e[[nature]]]),
                                       lignes = lapply(e, function(e) lignes_ecritures(e, e[[nature]]))))
  }
  x <- en_cause("commande")
  if (length(x$ecritures))
    refuser("donnees", "identifiant_caractere_de_controle",
            formuler(paste("Caractère invisible (tabulation, saut de ligne ou autre caractère de commande) dans des",
                           "identifiants : %s (chaque caractère invisible est écrit ici <U+XXXX>). Une même tête ou un même",
                           "contrat pourrait être compté deux fois. La base est refusée et aucune règle d'exclusion ne",
                           "s'applique : corriger la colonne à la source, ou la lecture du fichier (séparateur, guillemets,",
                           "fins de ligne)."),
                     paste(vapply(x$details$role, function(q) {
                       fautifs <- x$details$identifiants[[q]]
                       lignes <- x$details$lignes[[q]]
                       formuler("rôle « %s », colonne « %s » : %d identifiant(s), sur %d ligne(s), premières lignes %s%s : %s%s",
                                citer(q), citer(roles[[q]]), length(fautifs), length(lignes),
                                paste(formuler("%d", utils::head(lignes, NB_LIGNES_CITEES)), collapse = ", "),
                                if (length(lignes) > NB_LIGNES_CITEES) " et suivantes" else "",
                                liste_guillemets(utils::head(fautifs, NB_LIGNES_CITEES)),
                                if (length(fautifs) > NB_LIGNES_CITEES) " et suivants" else "")
                     }, ""), collapse = " ; ")),
            x$details)
  x <- en_cause("ambigus")
  if (length(x$ecritures))
    refuser("donnees", "identifiants_ambigus",
            formuler(paste("Identifiants qui ne diffèrent que par des espaces de bord : %s (chaque espace de bord est noté",
                           "ici <U+XXXX>). Le moteur compare les identifiants tels quels et ne les rogne jamais : ces",
                           "écritures y seraient des têtes ou des contrats distincts, alors qu'elles désignent sans doute la",
                           "même personne ou le même contrat, compté alors plusieurs fois, et un décès pourrait passer",
                           "inaperçu. La base est refusée et aucune règle d'exclusion ne s'applique : écrire chaque",
                           "identifiant d'une seule façon à la source, ou corriger la lecture du fichier (champs à largeur",
                           "fixe)."),
                     paste(vapply(x$details$role, function(q) {
                       e <- x$ecritures[[q]]
                       lignes <- x$details$lignes[[q]]
                       cles <- e$cles[e$ambigus]
                       groupes <- split(e$utf8[e$ambigus], match(cles, unique(cles)))
                       formuler(paste("rôle « %s », colonne « %s » : %d identifiant(s) écrit(s) de plusieurs façons, sur %d",
                                      "ligne(s), premières lignes %s%s : %s%s"),
                                citer(q), citer(roles[[q]]), length(groupes), length(lignes),
                                paste(formuler("%d", utils::head(lignes, NB_LIGNES_CITEES)), collapse = ", "),
                                if (length(lignes) > NB_LIGNES_CITEES) " et suivantes" else "",
                                paste(vapply(utils::head(groupes, NB_LIGNES_CITEES), function(g)
                                  paste0(paste(vapply(rendre_bords_visibles(utils::head(g, NB_LIGNES_CITEES)), liste_guillemets, ""),
                                               collapse = " et "),
                                         if (length(g) > NB_LIGNES_CITEES) " et suivants" else ""), ""), collapse = " ; "),
                                if (length(groupes) > NB_LIGNES_CITEES) " et suivants" else "")
                     }, ""), collapse = " ; ")),
            x$details)
  invisible(NULL)
}

# Avertissement identifiant_espace_de_bord (#642 ; M1234), un par rôle concerné,
# id_contrat puis id_tete : identifiants à espace de bord, sur les lignes reçues.
# Précondition : controler_identifiants() n'a pas refusé ; aucun autre identifiant
# de la colonne n'en diffère donc par ces seuls espaces, ce que dit le texte. Il
# cite des numéros de ligne, jamais un identifiant : les avertissements entrent
# dans la fiche et dans le rapport figé. nombre : identifiants distincts. Rend
# `avert` augmenté.
avertir_espaces_de_bord <- function(avert, donnees, roles) {
  for (q in c("id_contrat", "id_tete")) {
    e <- ecritures_identifiant(donnees, roles, q)
    if (!length(e$bord)) next
    lignes <- lignes_ecritures(e, e$bord)
    avert <- avertir(avert, "donnees", "identifiant_espace_de_bord",
                     sprintf(paste("Relevé : rôle « %s », %d identifiant(s) commence(nt) ou finit(ssent) par un espace, sur %d",
                                   "ligne(s), premières lignes %s%s. Aucun n'est rogné. Aucun autre identifiant de la colonne",
                                   "n'en diffère par ces seuls espaces : la répartition des lignes entre têtes ou contrats est",
                                   "la même avec ou sans eux. Si la base réunit plusieurs fichiers, vérifier que tous écrivent",
                                   "les identifiants de la même façon."),
                             q, length(e$bord), length(lignes), paste(utils::head(lignes, NB_LIGNES_CITEES), collapse = ", "),
                             if (length(lignes) > NB_LIGNES_CITEES) " et suivantes" else ""),
                     length(e$bord))
  }
  avert
}

# Contrôle `roles` (vecteur de chaînes nommé rôle -> colonne, ADR 0007,
# point 4.1) contre le catalogue et `donnees`. Forme exacte (#62,
# forme_exacte()) : type character, seul attribut names (ni classe, ni dim,
# ni attribut quelconque), sans nom ni valeur manquants. Ordre des contrôles
# (ADR 0016, point 2.2) : (1) forme (classe bytes, data.frame, décomptes de
# lignes des données par controler_lignes_donnees(), #312, puis forme des
# rôles) ; (2) rôle inconnu ; (3) rôle déclaré
# deux fois ; (4) rôle qu'aucune recette du catalogue n'emploie
# (role_non_pris_en_charge) ; (5) discriminants de plusieurs recettes
# (recettes_concurrentes) ; (6) colonne absente, colonne ambiguë (nom présent
# plusieurs fois dans `donnees`), colonne déclarée deux fois, type
# incompatible, date hors du domaine (date_hors_domaine), modalité de segment
# à caractère de commande (controler_caracteres_segment()), identifiants à
# caractère de commande, puis ambigus (controler_identifiants()) ; (7) recette
# impossible (aucune_recette, deduire_recette()) ; (8) rôle que la recette
# retenue n'emploie pas (role_non_pris_en_charge) ; (9) rôle requis par la
# segmentation manquant. Les refus 4 et 5 ne lisent que les noms de rôles ;
# le refus 8 suppose la sélection. Chaque refus nomme tous les rôles en
# cause. Rend la recette retenue (deduire_recette()).
controler_roles <- function(donnees, roles, segmentation) {
  # Classe d'encodage « bytes » lue par classe_bytes() avant is.data.frame(),
  # dont inherits() lève une erreur R sur elle (#150) ; le refus est propre à
  # ce cas : « doivent être un data.frame » serait faux d'un data.frame sous-classé.
  if (classe_bytes(donnees))
    refuser("donnees", "donnees_mal_formees",
            formuler(paste("Les données portent une classe d'encodage « bytes » (classe %s), non convertible en UTF-8",
                           "sans deviner : elles ne sont pas lues. Passer un data.frame dont la classe ne porte aucune",
                           "chaîne d'encodage bytes."),
                     paste(citer(class(donnees)), collapse = "/")),
            list(classe = class(donnees)))
  # !is.list() : un vecteur ou un environnement classé « data.frame » n'a pas
  # de colonnes à lire (unclass() de controler_lignes_donnees()).
  if (!is.data.frame(donnees) || !is.list(donnees))
    refuser("donnees", "donnees_mal_formees",
            formuler("Les données doivent être un data.frame (le moteur ne lit pas de fichier)."),
            list(classe = class(donnees)))
  controler_lignes_donnees(donnees)
  if (!forme_exacte(roles, "character", "names") || !noms_complets(names(roles)) || anyNA(roles))
    refuser("donnees", "roles_mal_formes",
            formuler(paste("Les rôles doivent être un vecteur de chaînes nommé (nom du rôle -> nom",
                           "de colonne), sans autre attribut que ses noms, sans valeur",
                           "ni nom manquant (ADR 0007, point 4.1).")),
            list(classe = class(roles), attributs = names(attributes(roles))))
  r <- names(roles)
  inconnus <- setdiff(r, CATALOGUE_ROLES$role)
  if (length(inconnus))
    refuser("donnees", "role_inconnu",
            formuler("Rôle inconnu du catalogue fermé : %s (colonne %s).",
                     liste_guillemets(inconnus), liste_guillemets(roles[r %in% inconnus])),
            list(role = inconnus, colonne = unname(roles[r %in% inconnus])))
  doubles <- unique(r[duplicated(r)])
  if (length(doubles))
    refuser("donnees", "role_declare_deux_fois",
            formuler("Rôle déclaré plusieurs fois : %s (colonnes %s).",
                     liste_guillemets(doubles), liste_guillemets(roles[r %in% doubles])),
            list(role = doubles, colonne = unname(roles[r %in% doubles])))
  employeurs <- recettes_du_role(r, CATALOGUE_RECETTES)
  non_pris <- r[lengths(employeurs) == 0L]
  if (length(non_pris))
    refuser("donnees", "role_non_pris_en_charge",
            formuler(paste("Rôle déclaré qu'aucune recette d'exposition du catalogue n'emploie : %s (colonne %s) ;",
                           "l'ignorer changerait le sens du résultat, la construction est refusée."),
                     liste_guillemets(non_pris), liste_guillemets(roles[non_pris])),
            list(role = non_pris, colonne = unname(roles[non_pris])))
  controler_recettes_concurrentes(roles, CATALOGUE_RECETTES)
  absentes <- r[!(roles %in% names(donnees))]
  if (length(absentes))
    refuser("donnees", "colonne_absente",
            formuler("Colonne absente des données : %s (rôle %s).",
                     liste_guillemets(roles[absentes]), liste_guillemets(absentes)),
            list(role = absentes, colonne = unname(roles[absentes])))
  # na.rm : un nom de colonne NA (hors rôle, puisqu'un rôle ne peut valoir NA,
  # roles_mal_formes) rendrait la comparaison NA et citerait des rôles « NA »
  # (#321) ; comme un nom vide ou en double hors rôle, il est admis et jamais lu.
  ambigues <- r[vapply(roles, function(cl) sum(names(donnees) == cl, na.rm = TRUE) > 1L, logical(1L))]
  if (length(ambigues))
    refuser("donnees", "colonne_ambigue",
            formuler("Colonne présente plusieurs fois sous le même nom dans les données : %s (rôle %s).",
                     liste_guillemets(roles[ambigues]), liste_guillemets(ambigues)),
            list(role = ambigues, colonne = unname(roles[ambigues])))
  col_doubles <- unique(roles[duplicated(roles)])
  if (length(col_doubles))
    refuser("donnees", "colonne_declaree_deux_fois",
            formuler("Colonne déclarée pour plusieurs rôles : %s (rôles %s).",
                     liste_guillemets(col_doubles), liste_guillemets(r[roles %in% col_doubles])),
            list(role = r[roles %in% col_doubles], colonne = col_doubles))
  types <- CATALOGUE_ROLES$type[match(r, CATALOGUE_ROLES$role)]
  # Colonnes lues par lire_champ() (R/outils.R, #128) : donnees[[nom]] lève une
  # erreur R sur un nom de colonne d'encodage « bytes » (mesuré) ; la colonne,
  # présente (colonne_absente a refusé sinon), est jugée sur son type.
  colonne <- function(i) lire_champ(donnees, roles[[i]])
  ko <- !vapply(seq_along(r), function(i) type_conforme(colonne(i), types[i]),
                logical(1L))
  # TYPES_ADMIS (« entières », non ASCII) est marquée UTF-8 à la source (#151) ;
  # texte_moteur() reste appliquée avant l'insertion par %s, règle de formuler()
  # (sous la locale C, sprintf() écrirait les octets « <c3><a8> » d'un libellé
  # non marqué ; #127). Facteur mal formé passé pour une catégorie : partie
  # « reçu » précisée (#342, texte d'actuary) ; un facteur passé pour un autre
  # type (identifiant...) garde sa seule classe.
  if (any(ko))
    refuser("donnees", "type_incompatible",
            formuler("Type incompatible : %s.",
                     paste(formuler("rôle « %s », colonne « %s » : %s attendu, %s reçu",
                                    citer(r[ko]), citer(roles[ko]),
                                    texte_moteur(TYPES_ADMIS[types[ko]]),
                                    vapply(which(ko), function(i)
                                      if (types[i] %in% c("categorie", "categorie_ou_entier") &&
                                          a_classe(colonne(i), "factor") && !facteur_bien_forme(colonne(i)))
                                        formuler(paste("%s mal formé (niveaux absents ou non character, ou code",
                                                       "qui n'est ni NA ni un integer de 1 au nombre de niveaux)"),
                                                 paste(citer(class(colonne(i))), collapse = "/"))
                                      else paste(citer(class(colonne(i))), collapse = "/"),
                                      character(1L))),
                           collapse = " ; ")),
            list(role = r[ko], colonne = unname(roles[ko]), type_attendu = unname(TYPES_ADMIS[types[ko]])))
  # Dates hors du domaine [0001-01-01, 9999-12-31] : type conforme, mais aucune
  # écriture canonique ; refus nommé, tous les rôles en cause et leurs lignes
  # sont cités (ADR 0011, point 4) ; details$lignes : liste nommée rôle ->
  # lignes, comme ligne_invalide.
  hors <- lapply(stats::setNames(which(types == "date"), r[types == "date"]),
                 function(i) which(dates_hors_domaine(unclass(colonne(i)))))
  hors <- hors[lengths(hors) > 0L]
  if (length(hors))
    refuser("donnees", "date_hors_domaine",
            formuler(paste("Dates hors du domaine [0001-01-01, 9999-12-31] : %s ; aucune écriture canonique à",
                           "quatre chiffres n'existe."),
                     paste(formuler("rôle « %s », colonne « %s » : %d date(s) (premières lignes %s)",
                                    citer(names(hors)), citer(roles[names(hors)]), lengths(hors),
                                    vapply(hors, function(h) paste(utils::head(h, NB_LIGNES_CITEES), collapse = ", "),
                                           character(1L))),
                           collapse = " ; ")),
            list(role = names(hors), colonne = unname(roles[names(hors)]), lignes = hors))
  if ("segment" %in% r) controler_caracteres_segment(lire_champ(donnees, roles[["segment"]]), roles[["segment"]])
  controler_identifiants(donnees, roles)
  recette <- deduire_recette(roles)
  hors <- r[!(r %in% recette$roles_employes)]
  if (length(hors)) {
    autres <- unique(unlist(recettes_du_role(hors, CATALOGUE_RECETTES), use.names = FALSE))
    refuser("donnees", "role_non_pris_en_charge",
            formuler(paste("Rôle déclaré que la recette « %s » n'emploie pas : %s (colonne %s, employé par %s %s) ;",
                           "l'ignorer changerait le sens du résultat, la construction est refusée."),
                     citer(recette$recette), liste_guillemets(hors), liste_guillemets(roles[hors]),
                     if (length(autres) > 1L) "les recettes" else "la recette", liste_guillemets(autres)),
            list(role = hors, colonne = unname(roles[hors]), recette = recette$recette))
  }
  seg_manquants <- setdiff(segmentation, r)
  if (length(seg_manquants))
    refuser("donnees", "role_requis_manquant",
            formuler(paste("Rôle requis manquant : %s, employé par la segmentation du plan",
                           "(recette « %s »)."),
                     liste_guillemets(seg_manquants), citer(recette$recette)),
            list(role = seg_manquants, recette = recette$recette))
  recette
}

# Étapes et estimateurs du plan admis sous la recette retenue (ADR 0016,
# point 5.2), seul endroit où s'applique la matrice : pour chaque étape du
# plan, dans l'ordre du plan, la ligne (étape, estimateur NA), puis, pour
# l'étape `brut`, la ligne de chaque estimateur, dans l'ordre du plan ; une
# ligne `non`, ou `si_role` sans son rôle déclaré, est un refus sous le motif
# de la ligne (module donnees). Puis les règles qui ne tiennent pas dans une
# ligne (regles_conditionnelles_recette()), puis une exclusion du plan hors
# des motifs de la recette retenue (exclusion_hors_recette ; valider_plan() a
# contrôlé l'union, point 6.4).
#   recette : valeur validée (deduire_recette()), dont matrice et motifs ;
#   roles   : rôles contrôlés ; plan : plan canonique ;
#   conv    : convention validée (resoudre_convention()), NULL sans étape
#             exposition ;
#   p       : valeurs validées de la transition, de la période et du délai
#             (valeurs_parametres_donnees()) ; la règle identifiant_inadapte
#             des stocks lit le porteur de la transition (p$transition).
# Une étape ou un estimateur sans exactement une ligne est une erreur de
# programmation (matrice incomplète), jamais une admission. Appelée par
# controler_plan_roles() après resoudre_convention() (couche partagée par
# construire_table() et rejouer_fiche(), point 5.3). Rend NULL, invisible.
controler_matrice_recette <- function(recette, roles, plan, conv, p) {
  m <- recette$matrice
  etapes <- plan[["etapes"]]
  cles <- do.call(rbind, lapply(names(etapes), function(e)
    data.frame(etape = e, estimateur = c(NA_character_, if (identical(e, "brut")) etapes[[e]][["estimateurs"]]),
               stringsAsFactors = FALSE)))
  for (i in seq_len(nrow(cles))) {
    e <- cles$etape[i]; est <- cles$estimateur[i]
    k <- which(m$etape == e & (if (is.na(est)) is.na(m$estimateur) else (!is.na(m$estimateur) & m$estimateur == est)))
    if (length(k) != 1L)
      stop(sprintf("controler_matrice_recette() : %d ligne(s) de matrice pour (%s, %s, %s) (erreur de programmation).",
                   length(k), recette$recette, e, est), call. = FALSE)
    admis <- m$admis[k]
    if (identical(admis, "oui") || (identical(admis, "si_role") && m$role_requis[k] %in% names(roles))) next
    quoi <- if (is.na(est)) formuler("l'étape « %s » n'est pas admise", citer(e))
            else formuler("l'estimateur « %s » de l'étape « brut » n'est pas admis", citer(est))
    if (identical(admis, "si_role"))
      refuser("donnees", m$motif[k],
              formuler("Sous la recette « %s », %s sans le rôle %s ; la construction est refusée.",
                       citer(recette$recette), quoi, liste_guillemets(m$role_requis[k])),
              list(recette = recette$recette, etape = e, estimateur = est, role = m$role_requis[k]))
    refuser("donnees", m$motif[k],
            if (m$motif[k] %in% names(RAISONS_REFUS_RECETTE))
              formuler("Sous la recette « %s », %s ; la construction est refusée. %s",
                       citer(recette$recette), quoi, texte_moteur(RAISONS_REFUS_RECETTE[[m$motif[k]]]))
            else formuler("Sous la recette « %s », %s ; la construction est refusée.",
                          citer(recette$recette), quoi),
            list(recette = recette$recette, etape = e, estimateur = est))
  }
  regles_conditionnelles_recette(recette, roles, etapes, conv, p)
  hors <- setdiff(etapes[["donnees"]][["exclusions"]], recette$motifs)
  if (length(hors))
    refuser("donnees", "exclusion_hors_recette",
            formuler("Code d'exclusion sans objet pour la recette « %s » : %s (motifs de cette recette : %s).",
                     citer(recette$recette), liste_guillemets(hors), liste_guillemets(recette$motifs)),
            list(recette = recette$recette, exclusions = hors))
  invisible(NULL)
}

# Admission du plan sous une pondération par les montants (ADR 0027, point
# 3.3), seul endroit où s'applique ADMISSION_PONDERATION ; appelée par
# controler_plan_roles() après controler_matrice_recette(), si
# recette$ponderation_montants (couche partagée par construire_table() et
# rejouer_fiche()) : donc avant toute étape. Ordre : le porteur de l'état de
# départ de la transition ; puis chaque étape, dans l'ordre du plan : sa ligne,
# puis, pour chaque paramètre présent dont le type n'est pas double, dans
# l'ordre du plan canonique (celui du catalogue), chacune de ses valeurs,
# comparée en texte. Premier « non » : refus sous le motif de la ligne (module
# donnees), details (dimension, etape, parametre, valeur). Un objet sans
# exactement une ligne est une erreur de programmation (constante
# incomplète), jamais une admission. `recette` : recette validée ; `plan` :
# plan canonique ; `p` : valeurs validées, dont p$transition ; `admission` :
# argument, pour être testée par injection. Rend NULL, invisible.
controler_admission_ponderation <- function(recette, plan, p, admission = ADMISSION_PONDERATION) {
  if (!isTRUE(recette$ponderation_montants))
    stop("controler_admission_ponderation() : recette sans pondération (erreur de programmation).", call. = FALSE)
  controler <- function(dimension, etape, parametre, valeur, k) {
    if (length(k) != 1L || !admission$admis[k] %in% c("oui", "non"))
      stop(sprintf("controler_admission_ponderation() : %d ligne(s) d'admission pour (%s, %s, %s, %s) (erreur de programmation).",
                   length(k), dimension, etape, parametre, citer(valeur)), call. = FALSE)
    if (identical(admission$admis[k], "oui")) return(invisible(NULL))
    motif <- admission$motif[k]
    if (!motif %in% names(RAISONS_REFUS_PONDERATION))
      stop(sprintf("controler_admission_ponderation() : motif « %s » sans texte (erreur de programmation).", motif),
           call. = FALSE)
    texte <- texte_moteur(RAISONS_REFUS_PONDERATION[[motif]])
    raison <- if (grepl("%s", texte, fixed = TRUE))
      formuler(texte, citer(if (identical(dimension, "valeur")) valeur else etape))
    else formuler("%s", texte)
    refuser("donnees", motif,
            if (identical(dimension, "porteur")) formuler("%s", raison) else formuler("Rôle « montant » : %s", raison),
            list(dimension = dimension, etape = etape, parametre = parametre, valeur = valeur))
  }
  porteur <- p$transition$etat_de
  controler("porteur", NA_character_, NA_character_, porteur,
            which(admission$dimension == "porteur" & admission$valeur == porteur))
  etapes <- plan[["etapes"]]
  for (e in names(etapes)) {
    controler("etape", e, NA_character_, NA_character_, which(admission$dimension == "etape" & admission$etape == e))
    for (q in names(etapes[[e]])) {
      v <- etapes[[e]][[q]]
      if (is.double(v)) next
      k <- which(admission$dimension == "valeur" & admission$etape == e & admission$parametre == q)
      toute <- anyNA(admission$valeur[k])
      if (!length(k) || toute) controler("valeur", e, q, NA_character_, k)
      else for (x in as.character(v)) controler("valeur", e, q, x, k[admission$valeur[k] == x])
    }
  }
  invisible(NULL)
}

# Règles de la matrice qui ne tiennent pas dans une ligne (recette, étape,
# estimateur) (ADR 0016, point 5.2), par recette (aiguillage sur le nom,
# admis dans ce module, point 4.4). Sous `agregats` (#169, § 3 et § 4), dans
# cet ordre :
#   - par_annee_sans_annee : étape exposition avec par_annee = TRUE sans le
#     rôle annee (une cellule agrégée ne se redécoupe pas par année) ;
#   - binomial_annee_dernier_anniversaire : binomial avec le rôle annee sous
#     la convention retenue dernier_anniversaire (E^i n'est pas additive sur
#     la partition de Lexis d'une année d'âge ; binomial sous par_annee =
#     TRUE déjà refusé par controler_parametres_brut()).
# Sous `stocks_successifs` (#180, § 3, QS3) :
#   - identifiant_inadapte : transition portée par le contrat
#     (p$transition$etat_de) avec id_tete seul. Les deux identifiants
#     ensemble sont admis (#190 ; ADR 0014 et ADR 0016, annotations du
#     22/12/2026).
# Aucune règle sous `lignes_dates_completes`. Rend NULL, invisible.
regles_conditionnelles_recette <- function(recette, roles, etapes, conv, p) {
  switch(recette$recette,
    agregats = {
      if ("exposition" %in% names(etapes) && isTRUE(etapes[["exposition"]][["par_annee"]]) &&
          !("annee" %in% names(roles)))
        refuser("donnees", "par_annee_sans_annee",
                formuler(paste("Sous la recette « %s », le découpage par année (par_annee = TRUE) exige le rôle",
                               "« annee » : une cellule agrégée ne se redécoupe pas par année civile ; la",
                               "construction est refusée."),
                         citer(recette$recette)),
                list(recette = recette$recette, etape = "exposition", role = "annee"))
      if ("binomial" %in% etapes[["brut"]][["estimateurs"]] && "annee" %in% names(roles) &&
          identical(conv$retenue, "dernier_anniversaire"))
        refuser("donnees", "binomial_annee_dernier_anniversaire",
                formuler(paste("Sous la recette « %s », l'estimateur « binomial » n'est pas admis avec le rôle",
                               "« annee » sous la convention « dernier_anniversaire » : l'exposition initiale",
                               "d'une année d'âge n'est pas la somme de celles des carrés de Lexis (le complément",
                               "d'un événement court jusqu'à l'anniversaire suivant, à travers la fin de l'année",
                               "civile) ; retenir l'estimateur « poisson », ou fournir des cellules par âge seul",
                               "dont l'exposition initiale a été formée par le producteur sur l'année d'âge ; la",
                               "construction est refusée."),
                         citer(recette$recette)),
                list(recette = recette$recette, etape = "brut", estimateur = "binomial", role = "annee",
                     convention = conv$retenue))
    },
    stocks_successifs = {
      ids <- intersect(c("id_tete", "id_contrat"), names(roles))
      if (identical(p$transition$etat_de, "contrat") && identical(ids, "id_tete"))
        refuser("donnees", "identifiant_inadapte",
                formuler(paste("Sous la recette « %s », la transition « %s » porte sur le contrat : le rôle « id_tete »",
                               "seul ne désigne pas l'unité de la transition (les contrats d'une même tête ne se",
                               "distinguent pas) ; déclarer le rôle « id_contrat », la construction est refusée."),
                         citer(recette$recette), citer(p$transition$code)),
                list(recette = recette$recette, transition = p$transition$code, role = "id_tete"))
    },
    NULL)
  invisible(NULL)
}

# --- paramètres de l'étape ----------------------------------------------------

# Contrôle de la segmentation du plan (#59), seul endroit où s'écrivent sa
# forme et son catalogue : vecteur character sans attribut (ni names, ni dim,
# ni classe), sans NA ni doublon, dont chaque clé est prise dans
# ROLES_SEGMENTATION (vide explicite admis ; la chaîne vide n'en fait pas
# partie). Sinon refus sous le motif segmentation_invalide, module donnees
# (seul appelant depuis #82 : controler_parametres_donnees(), appelée par
# valider_plan()). Rend NULL sans rien modifier.
controler_segmentation <- function(segmentation) {
  if (!forme_exacte(segmentation, "character") || anyNA(segmentation) || anyDuplicated(segmentation) ||
      !all(segmentation %in% ROLES_SEGMENTATION))
    refuser("donnees", "segmentation_invalide",
            formuler(paste("La segmentation doit être un vecteur de chaînes sans attribut, sans doublon,",
                           "pris dans %s (vide explicite admis)."),
                     liste_guillemets(ROLES_SEGMENTATION)),
            list(segmentation = segmentation))
  invisible(NULL)
}

# Ligne de TRANSITIONS de la transition `transition` (list(depart, arrivee) de
# forme déjà contrôlée) ; zéro ligne si elle n'est pas prise en charge. Seul
# endroit où s'écrit la recherche.
ligne_transition <- function(transition)
  TRANSITIONS[TRANSITIONS$depart == transition[["depart"]] & TRANSITIONS$arrivee == transition[["arrivee"]], ,
              drop = FALSE]

# Fin effective de la période d'observation, en jours depuis 1970-01-01
# (double) : fin - délai de déclaration (A.0, T4 ; #308). Seul calcul de la fin
# effective à partir de la période et du délai : appelée par
# controler_transition_periode() (période vide), controler_inventaires_plan()
# (dernière date d'inventaire) et valeurs_parametres_donnees() (borne B = fin
# effective + 1, dont dérive p$borne des valeurs validées ; les étapes qui
# relisent la fin effective le font par p$borne - 1). Ne contrôle rien :
# `periode` et `delai_declaration` sont déjà validés par l'appelant.
fin_effective <- function(periode, delai_declaration)
  as.numeric(periode[["fin"]]) - delai_declaration

# Valeurs que les paramètres de transition, de période et de délai déjà
# contrôlés donnent (#22) : list(transition, debut, fin, borne, periode,
# delai_declaration[, inventaires]), la ligne de TRANSITIONS, les bornes de la
# période et la borne B = fin - délai + 1 (jours depuis 1970-01-01), puis la
# période et le délai tels que le plan les porte (#182 : seule source des
# champs validés ; periode et delai_declaration sont inscrits tels quels dans
# les paramètres de l'étape exposition), puis la grille des inventaires telle
# que le plan la porte (champ conditionnel `inventaires`, ADR 0016, point
# 7.1 ; #180) : l'élément n'existe que si `inventaires` n'est pas NULL (champ
# absent du plan). Ne contrôle rien : formée une seule fois, par
# controler_plan_roles() (orchestration, sur le plan canonique, avec la grille),
# qui la transmet aux fonctions d'étape après valider_plan() (#82, #186) ; les
# contrôles de valider_plan() ne la forment pas.
valeurs_parametres_donnees <- function(transition, periode, delai_declaration, inventaires = NULL,
                                       definition_montant = NULL) {
  v <- list(transition = ligne_transition(transition), debut = as.numeric(periode[["debut"]]),
            fin = as.numeric(periode[["fin"]]), borne = fin_effective(periode, delai_declaration) + 1,
            periode = periode, delai_declaration = delai_declaration)
  if (!is.null(inventaires)) v$inventaires <- inventaires
  if (!is.null(definition_montant)) v$definition_montant <- definition_montant
  v
}

# Contrôle la transition, la période d'observation et le délai de déclaration
# du plan (controler_parametres_donnees()) ; rend NULL, invisible (#186 : les
# valeurs validées se forment dans valeurs_parametres_donnees()).
# Forme exacte (#23, forme_exacte()) : chaque valeur a son type de base exact
# et ne porte aucun attribut (ni names, ni dim, ni classe), hormis les noms
# des listes `transition` et `periode` et la classe Date des bornes de la
# période ; sinon refus sous le motif du paramètre. Ordre : transition,
# période, délai, période vide.
controler_transition_periode <- function(transition, periode, delai_declaration) {
  if (!liste_aux_noms(transition, c("depart", "arrivee")) || !chaine_unique(transition[["depart"]]) ||
      !chaine_unique(transition[["arrivee"]]))
    refuser("donnees", "transition_inconnue",
            formuler(paste("La transition doit être une liste de deux noms d'états (chaînes non vides, sans attribut),",
                           "de champs exactement depart et arrivee, sans autre attribut (ADR 0007, point 5.1).")),
            list(transition = transition))
  depart <- transition[["depart"]]; arrivee <- transition[["arrivee"]]
  if (!nrow(ligne_transition(transition))) {
    # États cités par citer() : règle neutraliser_citation() (R/outils.R ; #111, #94).
    refuser("donnees", "transition_inconnue",
            formuler("Transition non prise en charge : %s -> %s (prises en charge : %s).",
                     citer(depart), citer(arrivee),
                     paste(TRANSITIONS$depart, "->", TRANSITIONS$arrivee, collapse = ", ")),
            list(transition = transition))
  }
  # Stockage double ou integer admis (inchangé), seul attribut : la classe
  # (date_unique(), outils ; #113).
  if (!liste_aux_noms(periode, c("debut", "fin")) || !date_unique(periode[["debut"]]) ||
      !date_unique(periode[["fin"]]))
    refuser("donnees", "periode_invalide",
            formuler(paste("La période d'observation doit être une liste de champs exactement debut et fin,",
                           "sans autre attribut, deux dates (classe Date, sans autre attribut) non manquantes.")),
            list(periode = periode))
  # Bornes hors du domaine des dates (ADR 0011, point 4), même domaine que les données.
  hors_p <- c(debut = dates_hors_domaine(periode[["debut"]]), fin = dates_hors_domaine(periode[["fin"]]))
  if (any(hors_p))
    refuser("donnees", "date_hors_domaine",
            formuler("Période d'observation : borne(s) %s hors du domaine des dates [0001-01-01, 9999-12-31].",
                     paste(names(hors_p)[hors_p], collapse = " et ")),
            list(bornes = names(hors_p)[hors_p]))
  if (!forme_exacte(delai_declaration, c("integer", "double")) || length(delai_declaration) != 1L ||
      is.na(delai_declaration) || !is.finite(delai_declaration) ||
      delai_declaration != trunc(delai_declaration) || delai_declaration < 0)
    refuser("donnees", "delai_invalide",
            formuler("Le délai de déclaration doit être un nombre entier unique de jours >= 0, sans attribut (A.0, T4)."),
            list(delai_declaration = delai_declaration))
  fin_eff <- fin_effective(periode, delai_declaration)
  if (as.numeric(periode[["debut"]]) > fin_eff)
    refuser("donnees", "periode_vide",
            formuler("Période d'observation vide : début %s postérieur à la fin effective %s (fin %s, délai %s jour(s)).",
                     citer(format(periode[["debut"]])), citer(format(structure(fin_eff, class = "Date"))),
                     citer(format(periode[["fin"]])), citer(format(delai_declaration))),
            list(debut = periode[["debut"]], fin_effective = structure(fin_eff, class = "Date")))
  invisible(NULL)
}

# Contrôle les paramètres que l'étape `donnees` reçoit (transition, période et
# délai : controler_transition_periode()) ; rend NULL, invisible (#186).
# Ordre : transition, période, délai, période vide, segmentation (motif
# segmentation_invalide), exclusions.
controler_parametres_donnees <- function(transition, periode, delai_declaration,
                                         segmentation, exclusions) {
  controler_transition_periode(transition, periode, delai_declaration)
  controler_segmentation(segmentation)
  if (!forme_exacte(exclusions, "character") || anyNA(exclusions) || anyDuplicated(exclusions))
    refuser("donnees", "exclusions_invalides",
            formuler(paste("Les règles d'exclusion doivent être un vecteur de codes de motif sans attribut, sans doublon",
                           "(vide explicite admis).")),
            list(exclusions = exclusions))
  inconnus <- setdiff(exclusions, motifs_recettes())
  if (length(inconnus))
    refuser("donnees", "exclusion_inconnue",
            formuler("Code d'exclusion inconnu : %s (liste fermée des motifs).", liste_guillemets(inconnus)),
            list(exclusions = inconnus))
  invisible(NULL)
}

# --- champs déclarés de validité et d'usage (E3.8 ; ADR 0023, point 3 ; #523) ---

# Usages déclarés : liste fermée, dans l'ordre canonique de
# validite_usage/usage_declare (ordres_canoniques(), module construire_table ;
# ADR 0011, annotation du 10/12/2026, (c)). La certification n'est pas un
# usage (E3.8).
USAGES_DECLARES <- c("best_estimate", "tarification", "provisions_comptes_sociaux")
# Prédicat unique de l'appartenance du best estimate à l'usage déclaré (#530 ;
# ADR 0024, point 6.2) : lu par calculer_marge() (module fermeture) pour
# l'avertissement marge_usage_best_estimate, sans qu'aucun code d'usage soit
# écrit dans R/fermeture.R. `usage` : usage_declare du plan, contrôlé
# (controler_validite_usage()). Rend TRUE ou FALSE.
usage_comprend_best_estimate <- function(usage) "best_estimate" %in% usage
# Prédicat unique de l'appartenance de la tarification à l'usage déclaré (#554 ;
# ADR 0024, point 6.2) : lu par fiche_validite_usage() (module rapport) pour
# le drapeau mention_l111_7, sans qu'aucun code d'usage soit écrit dans
# R/rapport.R (contrôle : tests/controles/codes_usage_hors_donnees.R).
# `usage` : usage_declare du plan, contrôlé (controler_validite_usage()). Rend
# TRUE ou FALSE.
usage_comprend_tarification <- function(usage) "tarification" %in% usage
# Éléments du bloc validite_usage du plan, dans l'ordre canonique (ADR 0023,
# point 3.1).
ELEMENTS_VALIDITE_USAGE <- c("date_certification", "echeance_validite", "usage_declare")

# Date déclarée du bloc validite_usage : classe Date exacte (stockage double
# ou integer, seul attribut la classe), longueur 0 (vide explicite : non
# déclarée) ou 1, valeur non manquante, en jours entiers finis (type « Date
# (valeurs entières finies) » de TYPES_ADMIS), dans le domaine des dates
# (dates_hors_domaine()). Rend TRUE ou FALSE, jamais NA.
date_declaree <- function(x) forme_exacte(x, c("double", "integer"), "class") &&
  identical(class(x), "Date") && length(x) <= 1L &&
  (!length(x) || (!is.na(x) && is.finite(unclass(x)) && unclass(x) == trunc(unclass(x)) &&
                  !dates_hors_domaine(unclass(x))))

# Date (jours depuis 1970-01-01, entiers, finis, dans le domaine) écrite en ISO
# 8601, année sur quatre chiffres : définition unique, appelée par les messages
# de refus du bloc validite_usage et, sous le nom texte_date(), par le module
# rapport (qui peut appeler donnees ; l'inverse est interdit, ADR 0007,
# point 2.1) ; format() écrirait « 999-01-02 » pour l'an 999.
date_iso <- function(j) {
  cd <- composantes_date(unclass(j))
  sprintf("%04d-%02d-%02d", cd$an, cd$mois + 1L, cd$jour)
}

# Contrôle du bloc validite_usage du plan (E3.8 ; ADR 0023, point 3.3 ; M880,
# M885, M886), appelé par valider_plan() ; rend NULL, invisible. Le bloc
# n'entre dans aucun calcul (point 3.4) : ni la date du jour, ni la période
# d'observation, ni une durée ne lui sont comparées ; aucun avertissement.
# Dans cet ordre, premier défaut :
#   - validite_usage_mal_forme : liste nue aux noms exactement
#     date_certification, echeance_validite, usage_declare (liste_aux_noms(),
#     ordre libre : canoniser_plan() le fixe) ;
#   - date_certification_invalide, echeance_validite_invalide :
#     date_declaree() faux ;
#   - usage_declare_invalide : vecteur character sans attribut, sans NA ni
#     doublon, pris dans USAGES_DECLARES ; character(0) est le vide explicite
#     (non déclaré) ; la chaîne « non déclaré » n'est pas une valeur admise
#     (spécification d'actuary-approfondi, ADR 0023, point 3.1) ;
#   - echeance_anterieure_certification : les deux dates déclarées, échéance
#     strictement antérieure à la date de certification (égalité admise ;
#     M880, réponse d'actuary à l'acceptation, M885).
controler_validite_usage <- function(validite_usage) {
  if (!liste_aux_noms(validite_usage, ELEMENTS_VALIDITE_USAGE))
    refuser("donnees", "validite_usage_mal_forme",
            formuler(paste("Le champ « validite_usage » du plan doit être une liste nommée de trois éléments",
                           "exactement, %s, sans autre attribut que ses noms (E3.8 ; vide explicite admis pour",
                           "chaque élément, aucun défaut implicite)."),
                     liste_guillemets(ELEMENTS_VALIDITE_USAGE)),
            list(validite_usage = validite_usage))
  # Même message pour les deux dates, motif propre à chacune (texte d'actuary-
  # approfondi du 10/12/2026).
  refus_date <- function(motif, champ)
    refuser("donnees", motif,
            formuler(paste("validite_usage : « %s » doit être une date unique non manquante (classe Date, sans autre",
                           "attribut, en jours entiers) dans le domaine des dates [0001-01-01, 9999-12-31], ou une",
                           "Date de longueur 0, as.Date(character(0)), pour une date non déclarée (NA n'est pas le",
                           "vide explicite) ; le moteur ne convertit pas un texte en date (E4.4)."),
                     citer(champ)),
            list(champ = champ, valeur = validite_usage[[champ]]))
  if (!date_declaree(validite_usage[["date_certification"]]))
    refus_date("date_certification_invalide", "date_certification")
  if (!date_declaree(validite_usage[["echeance_validite"]]))
    refus_date("echeance_validite_invalide", "echeance_validite")
  usage <- validite_usage[["usage_declare"]]
  if (!forme_exacte(usage, "character") || anyNA(usage) || anyDuplicated(usage) || !all(usage %in% USAGES_DECLARES))
    refuser("donnees", "usage_declare_invalide",
            formuler(paste("validite_usage : « usage_declare » doit être un vecteur de chaînes sans attribut, sans",
                           "NA ni doublon, pris dans la liste fermée %s ; character(0) pour un usage non déclaré",
                           "(la chaîne « non déclaré » n'est pas une valeur admise ; la certification n'est pas un",
                           "usage, elle est portée par date_certification et echeance_validite ; E3.8)."),
                     liste_guillemets(USAGES_DECLARES)),
            list(usage_declare = usage,
                 hors_liste = if (is.character(usage)) unique(setdiff(usage, USAGES_DECLARES)) else NULL))
  certification <- validite_usage[["date_certification"]]
  echeance <- validite_usage[["echeance_validite"]]
  if (length(certification) && length(echeance) && unclass(echeance) < unclass(certification))
    refuser("donnees", "echeance_anterieure_certification",
            formuler(paste("validite_usage : échéance de validité %s strictement antérieure à la date de",
                           "certification %s ; une échéance égale à la date de certification est admise (ADR 0023,",
                           "point 3.3 ; M880)."),
                     citer(date_iso(echeance)), citer(date_iso(certification))),
            list(date_certification = certification, echeance_validite = echeance))
  invisible(NULL)
}

# --- déclarations du plan de suivi (E2.18 ; ADR 0029, points 9.3 et 9.4 ; #658) ---

# Usages déclarés du suivi : liste fermée, dans l'ordre canonique. C'est l'usage
# du suivi, distinct de l'usage déclaré de la table (USAGES_DECLARES, E3.8).
USAGES_SUIVI <- c("suivi_certification", "best_estimate")
# Prédicat unique de l'appartenance du suivi d'une table certifiée à l'usage déclaré
# du suivi (ADR 0029, seconde annotation, (ag) ; #661), lu par
# fiche_declarations_suivi() (module rapport) pour le drapeau mention_certification ;
# celui du best estimate est usage_comprend_best_estimate(). `usage` : usage_suivi du
# plan, contrôlé (controler_declarations_suivi()). Rend TRUE ou FALSE.
usage_comprend_certification <- function(usage) "suivi_certification" %in% usage
# Champs du bloc `declarations`, dans l'ordre canonique ; periode_construction
# n'est admis (et requis) que sous l'origine « reference » de la table suivie.
ELEMENTS_DECLARATIONS_SUIVI <- c("usage_suivi", "date_extraction", "date_certification", "echeance_validite",
                                 "periode_construction", "statistiques_demandees", "changement_selection")
DATES_DECLARATIONS_SUIVI <- c("date_extraction", "date_certification", "echeance_validite")

# Contrôle du bloc `declarations` du plan de suivi, appelé par
# valider_plan_suivi() (module construire_table) ; `avec_periode` : TRUE si
# periode_construction est attendue. Dans cet ordre, premier défaut :
#   - declarations_mal_formees : liste nue aux noms exactement attendus ;
#   - usage_suivi_invalide : vecteur pris dans USAGES_SUIVI, sans doublon ;
#   - date_extraction_invalide, date_certification_invalide,
#     echeance_validite_invalide : date_declaree() faux ;
#   - echeance_anterieure_certification : même règle que
#     controler_validite_usage() ;
#   - periode_construction_invalide : liste (debut, fin) de dates déclarées, le
#     début au plus tard à la fin quand les deux le sont ;
#   - statistiques_demandees_invalides (textes non vides, 0 à n) et
#     changement_selection_invalide (0 ou 1).
# Rien n'est calculé ni comparé à la date du jour. Rend NULL, invisible.
controler_declarations_suivi <- function(declarations, avec_periode) {
  attendus <- if (avec_periode) ELEMENTS_DECLARATIONS_SUIVI else setdiff(ELEMENTS_DECLARATIONS_SUIVI, "periode_construction")
  if (!liste_aux_noms(declarations, attendus))
    refuser("donnees", "declarations_mal_formees",
            formuler(paste("Le champ « declarations » du plan de suivi doit être une liste nommée des éléments exactement",
                           "%s, sans autre attribut que ses noms (vide explicite admis pour chaque élément, aucun défaut",
                           "implicite) ; periode_construction n'est déclarée que pour une table suivie en objet",
                           "table_reference() : une construction porte la sienne."),
                     liste_guillemets(attendus)),
            list(declarations = declarations))
  usage <- declarations[["usage_suivi"]]
  if (!forme_exacte(usage, "character") || anyNA(usage) || anyDuplicated(usage) || !all(usage %in% USAGES_SUIVI))
    refuser("donnees", "usage_suivi_invalide",
            formuler(paste("declarations : « usage_suivi » doit être un vecteur de chaînes sans attribut, sans NA ni",
                           "doublon, pris dans la liste fermée %s ; character(0) pour un usage non déclaré. C'est l'usage",
                           "du suivi, distinct de l'usage déclaré de la table."),
                     liste_guillemets(USAGES_SUIVI)),
            list(usage_suivi = usage))
  for (champ in DATES_DECLARATIONS_SUIVI)
    if (!date_declaree(declarations[[champ]]))
      refuser("donnees", switch(champ, date_extraction = "date_extraction_invalide",
                                date_certification = "date_certification_invalide",
                                echeance_validite = "echeance_validite_invalide"),
              formuler(paste("declarations : « %s » doit être une date unique non manquante (classe Date, sans autre",
                             "attribut, en jours entiers) dans le domaine des dates [0001-01-01, 9999-12-31], ou une Date",
                             "de longueur 0, as.Date(character(0)), pour une date non déclarée."), citer(champ)),
              list(champ = champ, valeur = declarations[[champ]]))
  certification <- declarations[["date_certification"]]
  echeance <- declarations[["echeance_validite"]]
  if (length(certification) && length(echeance) && unclass(echeance) < unclass(certification))
    refuser("donnees", "echeance_anterieure_certification",
            formuler("declarations : échéance de validité %s strictement antérieure à la date de certification %s.",
                     citer(date_iso(echeance)), citer(date_iso(certification))),
            list(date_certification = certification, echeance_validite = echeance))
  if (avec_periode) {
    pc <- declarations[["periode_construction"]]
    if (!liste_aux_noms(pc, c("debut", "fin")) || !date_declaree(pc[["debut"]]) || !date_declaree(pc[["fin"]]) ||
        (length(pc[["debut"]]) && length(pc[["fin"]]) && unclass(pc[["debut"]]) > unclass(pc[["fin"]])))
      refuser("donnees", "periode_construction_invalide",
              formuler(paste("declarations : « periode_construction » doit être une liste de deux éléments, debut et fin,",
                             "chacun une date unique (classe Date) ou une Date de longueur 0 pour une date non déclarée,",
                             "le début au plus tard à la fin.")),
              list(periode_construction = pc))
  }
  textes <- function(x) forme_exacte(x, "character") && !anyNA(x) && all(nzchar(x))
  if (!textes(declarations[["statistiques_demandees"]]))
    refuser("donnees", "statistiques_demandees_invalides",
            formuler(paste("declarations : « statistiques_demandees » doit être un vecteur de textes non vides, sans",
                           "attribut ni NA ; character(0) si aucune n'est demandée.")),
            list(statistiques_demandees = declarations[["statistiques_demandees"]]))
  if (!textes(declarations[["changement_selection"]]) || length(declarations[["changement_selection"]]) > 1L)
    refuser("donnees", "changement_selection_invalide",
            formuler(paste("declarations : « changement_selection » doit être un texte unique non vide, sans attribut ni",
                           "NA ; character(0) si rien n'est déclaré.")),
            list(changement_selection = declarations[["changement_selection"]]))
  invisible(NULL)
}

# Bloc `declarations` canonique : éléments et usages dans l'ordre des listes
# ci-dessus, dates à stockage double. `d` : bloc contrôlé.
canoniser_declarations_suivi <- function(d) {
  date_double <- function(x) structure(as.double(unclass(x)), class = "Date")
  d <- d[intersect(ELEMENTS_DECLARATIONS_SUIVI, names(d))]
  d[["usage_suivi"]] <- USAGES_SUIVI[USAGES_SUIVI %in% d[["usage_suivi"]]]
  d[DATES_DECLARATIONS_SUIVI] <- lapply(d[DATES_DECLARATIONS_SUIVI], date_double)
  if ("periode_construction" %in% names(d))
    d[["periode_construction"]] <- lapply(d[["periode_construction"]][c("debut", "fin")], date_double)
  d
}

# --- définition du montant (E2.8 ; ADR 0027, point 5) ---------------------------

# Éléments du champ definition_montant du plan, dans l'ordre canonique, et
# modalités fermées des deux derniers (`nature` : texte libre non vide). Une
# date de mesure admise est connue au plus tard au début de l'exposition.
ELEMENTS_DEFINITION_MONTANT <- c("nature", "date_mesure", "reassurance")
MODALITES_DATE_MESURE <- c("constant", "entree_contrat", "debut_observation")
MODALITES_REASSURANCE <- c("brut", "net")

# Élément `ponderation` de la table finale (ADR 0027, annotation du 24/12/2026,
# (f) ; #632) : NULL si aucun rôle de la famille `ponderation` de
# CATALOGUE_ROLES n'est déclaré ; sinon list(role, nature, date_mesure,
# reassurance), le rôle déclaré puis les éléments de `definition` (champ
# definition_montant du plan canonique), recopiés.
element_ponderation <- function(roles, definition) {
  role <- intersect(names(roles), CATALOGUE_ROLES$role[CATALOGUE_ROLES$famille == "ponderation"])
  if (length(role)) c(list(role = role), definition[ELEMENTS_DEFINITION_MONTANT])
}

# Contrôle de la forme du champ definition_montant (ADR 0027, point 5.3),
# appelé par valider_plan() si le champ est présent ; sa présence selon le
# rôle est contrôlée par controler_definition_montant_recette() (module
# construire_table). Le moteur ne peut pas vérifier la déclaration. Dans cet
# ordre, premier défaut :
#   - definition_montant_invalide : liste nue aux noms exactement
#     ELEMENTS_DEFINITION_MONTANT (ordre libre : canoniser_plan() le fixe),
#     trois chaînes uniques ; nature faite d'espaces ; reassurance hors de
#     MODALITES_REASSURANCE ; puis, sous un texte propre, nature que
#     l'écrivain de la fiche n'admet pas (etat_chaines(), outils ; même règle
#     que table_reference(), #417) : la chaîne n'est pas citée,
#     details$motif_ecriture porte le motif de l'écrivain ;
#   - montant_mesure_apres_debut : date_mesure = « sortie_ou_extraction » ;
#   - date_mesure_inconnue : toute autre valeur hors de MODALITES_DATE_MESURE.
# Rend NULL, invisible.
controler_definition_montant <- function(definition_montant) {
  if (!liste_aux_noms(definition_montant, ELEMENTS_DEFINITION_MONTANT) ||
      !all(vapply(definition_montant, chaine_unique, NA)) ||
      grepl("^[ \t\r\n]*$", definition_montant[["nature"]], useBytes = TRUE) ||
      !(definition_montant[["reassurance"]] %in% MODALITES_REASSURANCE))
    refuser("donnees", "definition_montant_invalide",
            formuler(paste("La définition du montant (definition_montant) doit être une liste nommée de trois chaînes",
                           "uniques, sans autre attribut : nature (texte non vide), date_mesure (constant,",
                           "entree_contrat ou debut_observation) et reassurance (brut ou net).")),
            list(definition_montant = definition_montant))
  ecart_nature <- etat_chaines(definition_montant[["nature"]])$motif
  if (!is.na(ecart_nature))
    refuser("donnees", "definition_montant_invalide",
            formuler(paste("La définition du montant (definition_montant) porte une nature qui ne se convertit pas en UTF-8",
                           "valide sans deviner son encodage : elle n'est pas retenue. Vérifier l'encodage déclaré de la",
                           "chaîne (fonction Encoding() de R), ou celui du fichier dont elle vient.")),
            list(motif_ecriture = ecart_nature))
  date_mesure <- definition_montant[["date_mesure"]]
  if (identical(date_mesure, "sortie_ou_extraction"))
    refuser("donnees", "montant_mesure_apres_debut",
            formuler(paste("Montant mesur\u00e9 \u00e0 la sortie ou \u00e0 l'extraction : le montant d\u00e9pend alors de la dur\u00e9e observ\u00e9e",
                           "et le taux pond\u00e9r\u00e9 est biais\u00e9 (de l'ordre de \u221220 %% pour des montants revaloris\u00e9s de 5 %%",
                           "par an sur dix ans, +29 %% s'ils baissent de 5 %% par an, \u00e0 intensit\u00e9 0,02). D\u00e9clarer le",
                           "montant \u00e0 l'entr\u00e9e du contrat ou au d\u00e9but de l'observation ; si le montant ne varie pas,",
                           "d\u00e9clarer \u00ab constant \u00bb.")),
            list(date_mesure = date_mesure))
  if (!(date_mesure %in% MODALITES_DATE_MESURE))
    refuser("donnees", "date_mesure_inconnue",
            formuler("Date de mesure du montant inconnue : « %s » (valeurs admises : %s).", citer(date_mesure),
                     paste(MODALITES_DATE_MESURE, collapse = ", ")),
            list(date_mesure = date_mesure))
  invisible(NULL)
}

# --- motifs de ligne et de tête (A.1) -----------------------------------------

# Groupes (entiers) qui portent au moins deux valeurs valides distinctes de
# v : une valeur manquante est ignorée ((H, F, NA) hétérogène, (H, NA) non ;
# #69, décision d'actuary).
groupes_heterogenes <- function(g, v) {
  ok <- !is.na(v)
  g <- g[ok]; v <- v[ok]
  o <- order(g, v, method = "radix")
  gs <- g[o]; vs <- v[o]
  prem <- !duplicated(gs); dern <- !duplicated(gs, fromLast = TRUE)
  gs[prem][vs[prem] != vs[dern]]
}

# Minimum et maximum de x par groupe : list(groupe, min, max).
extremes_par_groupe <- function(g, x) {
  o <- order(g, x, method = "radix")
  gs <- g[o]; xs <- x[o]
  prem <- !duplicated(gs); dern <- !duplicated(gs, fromLast = TRUE)
  list(groupe = gs[prem], min = xs[prem], max = xs[dern])
}

# Premier décès s_d de chaque tête (g : entier de tête) et observation après
# ce décès : une fin d'observation (+Inf pour une ligne en cours, quelle que
# soit sa date de sortie, comme dans la fusion ; NA compté +Inf) dépasse s_d.
# Rend list(groupe, premier_deces, apres) ; premier_deces = +Inf sans décès.
deces_par_tete <- function(g, sor, cause) {
  fin_obs <- sor; fin_obs[is.na(fin_obs) | cause == "en_cours"] <- Inf
  dec <- rep(Inf, length(g))
  est_dec <- cause == "deces"
  dec[est_dec] <- sor[est_dec]
  e_dec <- extremes_par_groupe(g, dec)
  e_fin <- extremes_par_groupe(g, fin_obs)
  list(groupe = e_dec$groupe, premier_deces = e_dec$min, apres = e_fin$max > e_dec$min)
}

# Ce qu'atteste chaque ligne de la recette `lignes_dates_completes` (#630 ;
# spécification de B74, § 1.2), lu sur ses valeurs, non sur ses motifs :
#   deces       : date de sortie d'une ligne de cause « deces », si elle est
#                 présente et n'est pas antérieure à l'entrée ; +Inf sinon ;
#   observation : dernière date certaine d'observation ; -Inf si la sortie
#                 précède l'entrée ou si les deux dates sont absentes ; +Inf
#                 pour une ligne « en_cours », sauf sortie avant `fin` ; sinon la
#                 sortie, quelle que soit la cause, ou à défaut l'entrée.
# Sur une ligne sans motif de ligne, observation vaut la fin d'observation de
# deces_par_tete(). ent, sor, fin : jours depuis 1970-01-01.
faits_lignes_tete <- function(ent, sor, cause, fin) {
  inversees <- !is.na(sor) & !is.na(ent) & sor < ent
  deces <- rep(Inf, length(sor))
  k <- which(cause == "deces" & !is.na(sor) & !inversees)
  deces[k] <- sor[k]
  observation <- sor
  observation[is.na(sor)] <- ent[is.na(sor)]
  observation[which(cause == "en_cours" & (is.na(sor) | sor >= fin))] <- Inf
  observation[is.na(observation) | inversees] <- -Inf
  list(deces = deces, observation = observation)
}

# Relecture des lignes écartées pour un autre motif (#630 ; ADR 0016,
# annotation du 25/12/2026, (a) et (b) ; spécification de B74, § 1.3, § 1.4 et
# § 2.3) : tete_observee_apres_deces est levé aussi quand l'un des deux faits
# (le décès, avant `borne` ; l'observation qui le suit) est sur une ligne relue
# et l'autre sur les lignes retenues ; il ne l'est pas quand les deux sont sur
# des lignes relues (M1222). Une présence le jour du décès le contredit, un
# événement ce jour-là non.
#   relues   : liste, une valeur par ligne relue : tete (rang de la tête),
#              contrat (identifiant, NA admis ; NULL sans ce rôle), deces (+Inf
#              si aucun n'est attesté), presence et evenement (-Inf de même) ;
#   retenues : liste, une valeur par tête (indicée par le rang) : deces, premier
#              décès, presence et evenement, derniers, des lignes retenues.
# Un contrat relu qui déclare le décès (plusieurs lignes d'une même tête et d'un
# même identifiant valide) n'atteste plus rien au-delà : seules témoignent les
# lignes de son premier décès. Rend list(tetes, lignes) : rangs des têtes à
# marquer, sans doublon, et positions, dans `relues`, des lignes en cause.
relire_deces_tetes <- function(relues, retenues, borne) {
  h <- relues$tete
  deces <- relues$deces; presence <- relues$presence; evenement <- relues$evenement
  if (!is.null(relues$contrat)) {
    rang <- match(relues$contrat, unique(relues$contrat))
    rang[is.na(relues$contrat)] <- NA
    cle <- h + length(retenues$deces) * (rang - 1)
    k <- which(is.finite(deces) & !is.na(cle))
    e <- extremes_par_groupe(cle[k], deces[k])
    muettes <- which(deces != e$min[match(cle, e$groupe)])
    deces[muettes] <- Inf
    presence[muettes] <- evenement[muettes] <- -Inf
  }
  deces_relu <- deces < borne & (retenues$presence[h] >= deces | retenues$evenement[h] > deces)
  suite_relue <- retenues$deces[h] < borne & (presence >= retenues$deces[h] | evenement > retenues$deces[h])
  lignes <- which(deces_relu | suite_relue)
  list(tetes = unique(h[lignes]), lignes = lignes)
}

# Évalue tous les motifs sur toutes les lignes (aucun court-circuit ; un
# motif de comparaison n'est pas levé si l'une de ses valeurs est NA). Les
# motifs de tête sont évalués sur les lignes exemptes de motif de ligne, hors
# MOTIFS_MONTANT, et s'appliquent à ces lignes propres de la tête : une ligne
# dont le seul défaut est son montant a des dates et une cause valides, et
# l'écarter masquerait un décès (ADR 0027, point 4.4) ; une valeur manquante
# (sexe hors modalités compris) n'y rend pas une tête incohérente (#69).
# Motifs du montant (ADR 0027, point 4.1), non exclusifs : NA et NaN,
# manquant ; +Inf et -Inf, non fini ; valeur au plus nulle, -Inf compris, non
# positif. tete_observee_apres_deces, seul, lit aussi les autres lignes de la
# tête, dites relues (relire_deces_tetes() ; #630), sans les marquer.
# Rend list(motifs, lignes_relues) : motifs, liste nommée code -> numéros de
# ligne (1-based, croissants), dans l'ordre MOTIFS_LIGNES puis MOTIFS_TETE
# (integer(0) pour un motif sans objet) ; lignes_relues, numéros croissants des
# lignes relues qui portent l'un des deux faits de l'incohérence (integer(0)
# sinon), lus par le seul refus de preparer_donnees().
#   etat_de     : obligatoire, sans défaut (#380, option (c1)) : porteur de
#                 l'état de départ de la transition (TRANSITIONS$etat_de,
#                 p$transition$etat_de chez les deux appelants,
#                 preparer_donnees() et la garde de réintégration
#                 d'importance_exclusions). tete_segment_incoherent n'est
#                 évalué que pour une transition de la personne ("tete") ;
#                 pour une transition du contrat ("contrat"), le segment est
#                 traité comme un attribut du contrat (E2.4) et le motif
#                 reste au catalogue, sans objet. Valeur hors de
#                 TRANSITIONS$etat_de, vecteur à attribut (nommé compris :
#                 identical(etat_de, "tete") le sauterait en silence) ou
#                 argument omis : erreur de programmation.
#   lignes_tete : facultatif (#69) ; NULL (défaut) : motifs de tête évalués
#                 sur les lignes exemptes de motif de ligne, hors
#                 MOTIFS_MONTANT ; sinon, numéros
#                 (integer sans attribut, sans NA ni doublon, dans
#                 1..nrow(donnees)) des lignes sur lesquelles ils sont
#                 évalués et auxquelles ils s'appliquent, quels que soient
#                 leurs motifs de ligne (contrefactuel sans exclusions).
#                 Aucune ligne n'est alors relue (#630).
#                 Les motifs de ligne n'en dépendent pas. Une ligne désignée
#                 sans identifiant de tête, sans cause de sortie ou sans
#                 date de sortie hors « en_cours » (motifs non mesurables,
#                 #69, § 2) est une erreur de programmation.
#   sexe_table_unique : TRUE si le rôle sexe est employé par l'étape
#                 table_unique sous la population regroupée
#                 (motifs_non_evalues() ; #484) ; FALSE par défaut : appels
#                 directs et contrefactuel de l'étape importance_exclusions,
#                 qui ne lit que les motifs de tête, dont aucun n'en dépend.
evaluer_motifs <- function(donnees, roles, debut, fin, borne, segmentation, etat_de, lignes_tete = NULL,
                           sexe_table_unique = FALSE) {
  if (missing(etat_de))
    stop("evaluer_motifs() : etat_de absent (erreur de programmation).", call. = FALSE)
  if (!is.character(etat_de) || length(etat_de) != 1L || !is.null(attributes(etat_de)) || is.na(etat_de) ||
      !(etat_de %in% TRANSITIONS$etat_de))
    stop(paste("evaluer_motifs() : etat_de hors de la forme admise (character de longueur 1 sans attribut,",
               "valeur de TRANSITIONS$etat_de) (erreur de programmation)."), call. = FALSE)
  n <- .row_names_info(donnees, 2L)
  if (!is.null(lignes_tete) && (!is.integer(lignes_tete) || !is.null(attributes(lignes_tete)) ||
                                anyNA(lignes_tete) || anyDuplicated(lignes_tete) ||
                                any(lignes_tete < 1L | lignes_tete > n)))
    stop(paste("evaluer_motifs() : lignes_tete hors de la forme admise (integer sans attribut, sans NA ni",
               "doublon, dans 1..nrow(donnees)) (erreur de programmation)."), call. = FALSE)
  col <- function(role) if (role %in% names(roles)) lire_champ(donnees, roles[[role]]) else NULL
  jours <- function(role) as.numeric(unclass(col(role)))
  nai <- jours("date_naissance"); ent <- jours("date_entree"); sor <- jours("date_sortie")
  cause <- as.character(col("cause_sortie"))
  m <- stats::setNames(rep(list(logical(n)), length(MOTIFS_LIGNES)), MOTIFS_LIGNES)
  vrai <- function(x) !is.na(x) & x
  # Évaluabilité (#404) : CONDITIONS_EVALUATION_MOTIFS, seule règle.
  non_evalues <- names(motifs_non_evalues(c(MOTIFS_LIGNES, MOTIFS_TETE), roles, segmentation, etat_de,
                                          sexe_table_unique, "lignes_dates_completes"))
  evalue <- function(code) !(code %in% non_evalues)

  # Identifiants et segment : valeur vide lue comme manquante (#569).
  id_c <- lire_sans_vide(donnees, roles, "id_contrat")
  if (evalue("id_contrat_manquant")) m$id_contrat_manquant <- is.na(id_c)
  if (evalue("contrat_duplique"))
    m$contrat_duplique <- !is.na(id_c) &
      (duplicated(id_c, incomparables = NA) | duplicated(id_c, fromLast = TRUE, incomparables = NA))
  id_t <- lire_sans_vide(donnees, roles, "id_tete")
  if (evalue("id_tete_manquant")) m$id_tete_manquant <- is.na(id_t)
  m$naissance_manquante <- is.na(nai)
  m$entree_manquante <- is.na(ent)
  m$cause_manquante <- is.na(cause)
  m$cause_hors_modalites <- !is.na(cause) & !(cause %in% MODALITES_CAUSE)
  m$sortie_manquante <- is.na(sor) & !is.na(cause) & cause != "en_cours"
  sexe <- col("sexe")
  if (!is.null(sexe)) sexe <- as.character(sexe)
  if (evalue("sexe_manquant")) m$sexe_manquant <- is.na(sexe)
  if (evalue("sexe_hors_modalites")) m$sexe_hors_modalites <- !is.na(sexe) & !(sexe %in% MODALITES_SEXE)
  segment <- lire_sans_vide(donnees, roles, "segment")
  if (evalue("segment_manquant")) m$segment_manquant <- is.na(segment)
  m$naissance_apres_entree <- vrai(nai > ent)
  m$sortie_avant_entree <- vrai(sor < ent)
  m$en_cours_avant_fin <- vrai(cause == "en_cours" & sor < fin)
  an_nai <- col("annee_naissance")
  if (evalue("annee_naissance_incoherente"))
    m$annee_naissance_incoherente <- vrai(an_nai != composantes_date(nai)$an)
  t_age <- ifelse(is.na(sor), fin, pmin(sor, fin))
  m$age_aberrant <- vrai(age_revolu(nai, t_age) >= AGE_ABERRANT)
  montant <- col("montant")
  if (evalue("montant_manquant")) m$montant_manquant <- is.na(montant)
  if (evalue("montant_non_fini")) m$montant_non_fini <- is.infinite(montant)
  if (evalue("montant_non_positif")) m$montant_non_positif <- vrai(montant <= 0)

  t <- stats::setNames(rep(list(logical(n)), length(MOTIFS_TETE)), MOTIFS_TETE)
  relues <- integer(0)
  # Tout motif de tête requiert id_tete (CONDITIONS_EVALUATION_MOTIFS) : le
  # bloc ne s'exécute que si l'un d'eux est évalué.
  if (any(vapply(MOTIFS_TETE, evalue, logical(1L)))) {
    if (!is.null(lignes_tete) &&
        any(m$id_tete_manquant[lignes_tete] | m$cause_manquante[lignes_tete] | m$sortie_manquante[lignes_tete]))
      stop(paste("evaluer_motifs() : lignes_tete désigne une ligne sans identifiant de tête, sans cause de sortie",
                 "ou sans date de sortie hors « en_cours » (erreur de programmation)."), call. = FALSE)
    propres <- if (is.null(lignes_tete)) which(!Reduce(`|`, m[setdiff(MOTIFS_LIGNES, MOTIFS_MONTANT)]))
               else lignes_tete
    g <- match(id_t[propres], unique(id_t[propres]))
    marquer <- function(groupes) {
      x <- logical(n)
      x[propres[g %in% groupes]] <- TRUE
      x
    }
    if (evalue("tete_naissance_incoherente"))
      t$tete_naissance_incoherente <- marquer(groupes_heterogenes(g, nai[propres]))
    if (evalue("tete_sexe_incoherent")) {
      sexe_t <- sexe[propres]; sexe_t[!(sexe_t %in% MODALITES_SEXE)] <- NA
      t$tete_sexe_incoherent <- marquer(groupes_heterogenes(g, sexe_t))
    }
    # Transition de la personne seulement (E2.4 ; #380, option (c1)), segment
    # employé par la segmentation (CONDITIONS_EVALUATION_MOTIFS).
    if (evalue("tete_segment_incoherent"))
      t$tete_segment_incoherent <- marquer(groupes_heterogenes(g, as.character(segment[propres])))
    # Lecture B d'E2.4 (décision du mainteneur du 16/10/2026) : motif si le
    # premier décès s_d de la tête précède `borne` (= fin - délai + 1) et
    # qu'une fin d'observation le dépasse ; si s_d >= borne, le décès est
    # hors de la période effective : aucune ligne refusée, relevé non
    # bloquant compté par preparer_donnees() sur les lignes conservées.
    if (evalue("tete_observee_apres_deces")) {
      dt <- deces_par_tete(g, sor[propres], cause[propres])
      en_faute <- dt$groupe[dt$apres & dt$premier_deces < borne]
      # Lignes relues (#630) : les autres lignes des têtes des lignes propres.
      # dt$groupe est 1, 2, ... : dt$premier_deces s'indice par le rang de tête.
      if (is.null(lignes_tete) && length(propres) < n) {
        h <- match(id_t, unique(id_t[propres]))
        h[propres] <- NA
        a_relire <- which(!is.na(h))
        if (length(a_relire)) {
          faits <- faits_lignes_tete(ent, sor, cause, fin)
          lu <- relire_deces_tetes(
            list(tete = h[a_relire], contrat = id_c[a_relire], deces = faits$deces[a_relire],
                 presence = rep(-Inf, length(a_relire)), evenement = faits$observation[a_relire]),
            list(deces = dt$premier_deces, presence = rep(-Inf, length(dt$groupe)),
                 evenement = extremes_par_groupe(g, faits$observation[propres])$max), borne)
          en_faute <- c(en_faute, lu$tetes)
          relues <- a_relire[lu$lignes]
        }
      }
      t$tete_observee_apres_deces <- marquer(en_faute)
    }
  }
  list(motifs = lapply(c(m, t), which), lignes_relues = relues)
}

# --- motifs et observations de la recette `agregats` (#169, § 5 à § 7) -------

# Lignes d'une même clé exacte, toutes les lignes en cause (règle commune de
# cellule_dupliquee et d'inventaire_duplique) : rang de chaque valeur parmi les
# valeurs distinctes de sa colonne (match(), égalité exacte, sans écriture
# décimale), rangs collés par colonne de clé, puis doublons sur les rangs dans
# les deux sens ; une ligne `complete` est une ligne retenue pour la
# comparaison (clé renseignée, et, pour les inventaires, ligne d'inventaire) :
# le masquage des rangs des autres lignes (NA) les écarte de l'appariement avec
# une ligne complète de même clé apparente, et `complete &` les ramène à FALSE.
#   cles     : liste de vecteurs de clé, de même longueur ;
#   complete : logique, une valeur par ligne.
# Rend un logique, une valeur par ligne.
lignes_cle_dupliquee <- function(cles, complete) {
  rangs <- do.call(paste, c(lapply(cles, function(v) match(v, unique(v))), list(sep = "\r")))
  rangs[!complete] <- NA
  complete & (duplicated(rangs, incomparables = NA) | duplicated(rangs, fromLast = TRUE, incomparables = NA))
}

# Sous-indiçage [i] d'une colonne de catégorie (sexe, segment) des
# observations, type d'origine conservé. Un facteur est recopié sous forme
# normalisée (#67, M72) : classe ramenée à factor, ou ordered s'il est
# ordonné ; niveaux tels quels (ordre et niveaux inutilisés compris) ; tout
# autre attribut (contrasts, sous-classe…) retiré, que l'empreinte du résultat
# refuserait. Chaîne ou entier : sous-indiçage [i], qui retire les attributs
# de colonne (M71, Q4).
sous_indicer_categorie <- function(x, i) {
  if (is.factor(x)) structure(unclass(x)[i], levels = levels(x),
                              class = if (is.ordered(x)) c("ordered", "factor") else "factor")
  else x[i]
}

# Évalue tous les motifs de ligne de la recette `agregats` (MOTIFS_LIGNES_AGREGATS)
# sur toutes les lignes (une ligne est une cellule), sans court-circuit ; un
# motif de comparaison n'est pas levé sur une valeur manquante, comme dans
# evaluer_motifs(). Défauts de valeur (Q5) : manquant (NA ou NaN), non entier
# (une valeur infinie est non entière : evenements_non_entiers, « non finis
# compris », § 6.2 ; de même pour l'âge et l'année), négatif ; une exposition
# est manquante (NA ou NaN), infinie (exposition_non_finie) ou négative, pour
# chaque rôle d'exposition déclaré. annee_hors_periode : année antérieure à
# l'année du début ou postérieure à celle de la fin effective (borne - 1 ; le
# délai est reçu comme appliqué par le producteur, Q3, et ne sert qu'à ce
# contrôle). evenements_sans_exposition : D > 0 alors qu'aucune exposition
# déclarée n'est > 0, toutes renseignées. cellule_dupliquee : toutes les
# lignes d'une même clé (rôles de clé déclarés : sexe, segment, age, annee,
# employés ou non par la segmentation, § 5), clés non manquantes (NA compris
# comme valeur d'une clé dont le motif de valeur manquante n'est pas évalué :
# sexe sous la voie B de la table unique, #484 ; règle générale, #494),
# valeurs comparées exactement. Rend list(motifs) : liste nommée code ->
# numéros de ligne (1-based, croissants), dans l'ordre MOTIFS_LIGNES_AGREGATS.
# sexe_table_unique : comme evaluer_motifs() (#484).
evaluer_motifs_agregats <- function(donnees, roles, p, sexe_table_unique = FALSE) {
  n <- .row_names_info(donnees, 2L)
  col <- function(role) if (role %in% names(roles)) lire_champ(donnees, roles[[role]]) else NULL
  vrai <- function(x) !is.na(x) & x
  non_entier <- function(x) !is.na(x) & (!is.finite(x) | x != trunc(x))
  m <- stats::setNames(rep(list(logical(n)), length(MOTIFS_LIGNES_AGREGATS)), MOTIFS_LIGNES_AGREGATS)
  # Évaluabilité (#404) : CONDITIONS_EVALUATION_MOTIFS, seule règle ; aucun
  # motif de la recette ne dépend de la segmentation, de la transition ni de
  # la recette (arguments NULL, motifs_non_evalues()).
  non_evalues <- names(motifs_non_evalues(MOTIFS_LIGNES_AGREGATS, roles, NULL, NULL, sexe_table_unique, NULL))
  evalue <- function(code) !(code %in% non_evalues)
  age <- as.numeric(col("age"))
  m$age_manquant <- is.na(age)
  m$age_non_entier <- non_entier(age)
  m$age_negatif <- vrai(age < 0)
  m$age_aberrant <- vrai(age >= AGE_ABERRANT)
  annee <- as.numeric(col("annee"))
  if (evalue("annee_manquante")) m$annee_manquante <- is.na(annee)
  if (evalue("annee_non_entiere")) m$annee_non_entiere <- non_entier(annee)
  if (evalue("annee_hors_periode"))
    m$annee_hors_periode <- vrai(annee < composantes_date(p$debut)$an | annee > composantes_date(p$borne - 1)$an)
  sexe <- as.character(col("sexe"))
  if (evalue("sexe_manquant")) m$sexe_manquant <- is.na(sexe)
  if (evalue("sexe_hors_modalites")) m$sexe_hors_modalites <- !is.na(sexe) & !(sexe %in% MODALITES_SEXE)
  segment <- lire_sans_vide(donnees, roles, "segment")
  if (evalue("segment_manquant")) m$segment_manquant <- is.na(segment)
  expositions <- lapply(intersect(c("exposition_centrale", "exposition_initiale"), names(roles)),
                        function(r) as.numeric(col(r)))
  m$exposition_manquante <- Reduce(`|`, lapply(expositions, is.na))
  m$exposition_non_finie <- Reduce(`|`, lapply(expositions, function(e) !is.na(e) & !is.finite(e)))
  m$exposition_negative <- Reduce(`|`, lapply(expositions, function(e) vrai(e < 0)))
  ev <- as.numeric(col("evenements"))
  m$evenements_manquants <- is.na(ev)
  m$evenements_non_entiers <- non_entier(ev)
  m$evenements_negatifs <- vrai(ev < 0)
  m$evenements_sans_exposition <- vrai(ev > 0) & !m$exposition_manquante &
    !Reduce(`|`, lapply(expositions, function(e) vrai(e > 0)))
  # Clé exacte (lignes_cle_dupliquee()). Une seule règle (#494) : NA compte
  # comme une valeur d'une clé dont le motif de valeur manquante n'est pas
  # évalué (non_evalues), et comme une clé incomplète sinon (la cellule est
  # alors relevée par ce motif, refusée ou exclue). Sous la voie B de la table
  # unique (sexe_table_unique, #484 ; reprise, constat M1 de l'audit et Q6
  # d'actuary), une cellule sans sexe est gardée (sexe_manquant non évalué) :
  # NA y est une valeur de la clé sexe (« sexe non renseigné »), deux
  # cellules (NA, âge[, année, segment]) de même clé sont dupliquées, jamais
  # sommées sans motif. Le seul cas atteint aujourd'hui est celui du sexe
  # (CONDITIONS_EVALUATION_MOTIFS : le motif de chacune des trois autres clés
  # est évalué dès que le rôle est déclaré) ; la règle couvre toute condition
  # future.
  noms_cles <- names(MOTIF_MANQUANT_CLES)
  cles <- stats::setNames(lapply(noms_cles, function(r) {
    v <- if (r == "segment") segment else col(r)
    if (is.null(v)) NULL else if (is.factor(v)) as.character(v) else v
  }), noms_cles)
  cles <- Filter(Negate(is.null), cles)
  manquante <- lapply(names(cles), function(r)
    if (MOTIF_MANQUANT_CLES[[r]] %in% non_evalues) logical(length(cles[[r]])) else is.na(cles[[r]]))
  complete <- !Reduce(`|`, manquante)
  cles <- unname(cles)
  m$cellule_dupliquee <- lignes_cle_dupliquee(cles, complete)
  list(motifs = lapply(m, which))
}

# Tolérance relative des relevés de cohérence des deux expositions (E^i < E^c,
# E^i - E^c > D ; #195), approximation numérique : une cellule n'est relevée
# que si l'écart dépasse TOLERANCE_RELEVES_AGREGATS * max(|E^i|, |E^c|), sans
# plancher (E^i = E^c = 0 : tolérance nulle, rien n'est relevé). Elle couvre
# deux sources d'écart sans cause réelle : la conversion de décimaux en double
# (erreur relative <= u, u = 2^-53) et les sommations amont des expositions par
# deux chemins distincts (erreur <= (n - 1) u Σ|x| par somme, Higham,
# Accuracy and Stability of Numerical Algorithms, 2e éd., chap. 4 ; cette borne
# ne se ramène à une borne relative à max(E) que pour des termes positifs, cas
# des expositions ; deux sommes, soit 2 (n - 1) u <= 1e-10 jusqu'à n = 4,5e5
# termes). Un écart réel d'un jour (1/366 an) reste relevé tant que
# l'exposition de la cellule reste inférieure à 2,7e7 années. Les comptages ne
# peuvent que baisser par rapport à la comparaison exacte. Non portée par
# `releves` ni par la fiche, ni par TOLERANCES (ADR 0009).
TOLERANCE_RELEVES_AGREGATS <- 1e-10

# Observations de la recette `agregats` sur les lignes retenues : une
# observation par cellule reçue et conservée, sans aucune complétion (§ 5).
# Unité d'observation `non_determinee` (Q4). Colonnes : sexe s'il est
# déclaré, segment s'il est employé par la segmentation (même règle et même
# recopie que construire_observations()), age et annee (s'il est déclaré) en
# double, les expositions déclarées (exposition_centrale, exposition_initiale)
# en double, evenements en double ; les valeurs, contrôlées par les motifs,
# ne sont pas modifiées (la somme et la conversion en entier des événements
# relèvent de l'étape exposition).
#   lignes, numeros, roles, segmentation : comme construire_observations() ;
#   motifs     : motifs évalués sur toutes les lignes (evaluer_motifs_agregats()) ;
#   exclusions : codes exclus du plan ;
#   n          : nombre de lignes reçues.
# Rend list(unite, observations, observation_des_lignes, releves) : releves
# porte le nombre de cellules conservées, les relevés de cohérence des deux
# expositions quand elles sont déclarées ensemble (§ 2 ; NA sinon), comptés à
# la tolérance relative TOLERANCE_RELEVES_AGREGATS (#195), et le
# poids des cellules exclues, par motif déclaré (§ 7, Q6) : cellules exclues
# sous le motif, puis, sur celles dont D et les expositions déclarées ne
# portent aucun motif de valeur, leur nombre, Σ D et Σ E par exposition
# déclarée (NA pour une exposition non déclarée).
observations_agregats <- function(lignes, numeros, roles, segmentation, motifs, exclusions, n, donnees) {
  col <- function(role, d = lignes) if (role %in% names(roles)) lire_champ(d, roles[[role]]) else NULL
  i <- seq_along(numeros)
  observations <- data.frame(row.names = seq_along(i))
  if ("sexe" %in% names(roles)) observations$sexe <- sous_indicer_categorie(col("sexe"), i)
  if ("segment" %in% segmentation) observations$segment <- sous_indicer_categorie(col("segment"), i)
  observations$age <- as.numeric(col("age"))
  if ("annee" %in% names(roles)) observations$annee <- as.numeric(col("annee"))
  declarees <- intersect(c("exposition_centrale", "exposition_initiale"), names(roles))
  for (r in declarees) observations[[r]] <- as.numeric(col(r))
  observations$evenements <- as.numeric(col("evenements"))
  rownames(observations) <- NULL
  deux <- length(declarees) == 2L
  ec <- observations$exposition_centrale; ei <- observations$exposition_initiale
  valeur <- c("exposition_manquante", "exposition_non_finie", "exposition_negative", "evenements_manquants",
              "evenements_non_entiers", "evenements_negatifs")
  sans_defaut <- !(seq_len(n) %in% unlist(motifs[valeur], use.names = FALSE))
  somme <- function(r, k) if (r %in% declarees) sum(as.numeric(col(r, donnees))[k]) else NA_real_
  poids <- do.call(rbind, lapply(exclusions, function(x) {
    k <- motifs[[x]][sans_defaut[motifs[[x]]]]
    data.frame(motif = x, cellules = length(motifs[[x]]), cellules_sommees = length(k),
               evenements = sum(as.numeric(col("evenements", donnees))[k]),
               exposition_centrale = somme("exposition_centrale", k),
               exposition_initiale = somme("exposition_initiale", k), stringsAsFactors = FALSE)
  }))
  if (is.null(poids))
    poids <- data.frame(motif = character(0), cellules = integer(0), cellules_sommees = integer(0),
                        evenements = numeric(0), exposition_centrale = numeric(0),
                        exposition_initiale = numeric(0), stringsAsFactors = FALSE)
  # Tolérance relative par cellule ; pas de na.rm (comportement inchangé pour NA
  # et NaN ; les entrées infinies sont écartées en amont par les motifs, refus ou
  # exclusion, E2.7).
  tau <- if (deux) TOLERANCE_RELEVES_AGREGATS * pmax(abs(ei), abs(ec)) else NULL
  releves <- list(cellules = length(i),
                  exposition_initiale_inferieure_centrale = if (deux) sum(ec - ei > tau) else NA_integer_,
                  complement_superieur_aux_evenements = if (deux) sum(ei - ec - observations$evenements > tau)
                                                        else NA_integer_,
                  poids_exclusions = poids,
                  # NA : nombre de têtes à plusieurs contrats non déterminable
                  # avec les identifiants déclarés (aucun sous les agrégats ;
                  # cité par les statuts de brut, #622).
                  tetes_multi_contrats = NA_integer_)
  list(unite = "non_determinee", observations = observations, observation_des_lignes = i, releves = releves)
}

# --- motifs et observations de la recette `stocks_successifs` (#180, § 4 et § 7) --

# Fonctions de la recette `stocks_successifs` (ligne de CATALOGUE_RECETTES),
# appelées par l'aiguillage des motifs de preparer_donnees() et par
# former_observations() ; avertissements des relevés :
# avertir_releves_stocks().
# Conventions (spécification d'actuary-approfondi de #180, § 2.1 et § 4,
# M328) : une ligne d'inventaire datée d atteste la présence de l'unité à
# l'instant d au sens d'A.0 (e <= d < s : état en fin de journée) ; la grille
# t_1 < ... < t_M (p$inventaires, jours depuis 1970-01-01) est celle du plan
# canonique, alignée par valider_plan() (t_1 = début - 1, t_M = fin effective) ;
# l'unité est désignée par id_contrat s'il est déclaré, sinon par id_tete
# (identifiant_stocks()). Sous les deux identifiants, les faits s'établissent
# par contrat ; les contrats d'une même tête sont réunis par l'étape
# exposition, une fois les entrées imputées (#190 ; ADR 0016, annotation du
# 22/12/2026, (b)).

# Identifiant de l'unité suivie d'un inventaire à l'autre : "id_contrat" s'il
# est déclaré, seul ou avec id_tete, sinon "id_tete" (#190). Aucun
# identifiant est une erreur de programmation (refus en amont :
# aucune_recette).
identifiant_stocks <- function(roles) {
  id <- intersect(c("id_contrat", "id_tete"), names(roles))
  if (!length(id))
    stop("identifiant_stocks() : aucun identifiant déclaré (erreur de programmation).", call. = FALSE)
  id[1L]
}

# Faits par unité des stocks, sur des lignes de type valide : g, entier
# d'unité de chaque ligne (rang de première apparition) ; inv, evt : lignes
# d'inventaire et d'événement (logical) ; k : indice dans la grille de la date
# d'inventaire de chaque ligne (NA hors grille et pour un événement) ; s,
# cause : date de sortie (jours) et cause de chaque ligne ; G : nombre
# d'unités. Rend list(f, l, n_inventaires, n_evenements, s_min, s_max,
# cause) par unité : indices du premier et du dernier inventaire où l'unité
# est présente (NA sans inventaire), nombres de lignes d'inventaire et
# d'événement, plus petite et plus grande date de sortie de ses événements
# (NA sans événement), cause de l'événement de plus petite date (le premier
# dans l'ordre des lignes à date égale ; NA sans événement).
faits_unites_stocks <- function(g, inv, evt, k, s, cause, G) {
  f <- l <- rep(NA_integer_, G)
  ki <- k[inv]
  if (any(inv)) {
    e <- extremes_par_groupe(g[inv][!is.na(ki)], ki[!is.na(ki)])
    f[e$groupe] <- e$min; l[e$groupe] <- e$max
  }
  s_min <- s_max <- rep(NA_real_, G)
  cause_u <- rep(NA_character_, G)
  if (any(evt)) {
    ge <- g[evt]; se <- s[evt]; ce <- cause[evt]
    ok <- !is.na(se)
    e <- extremes_par_groupe(ge[ok], se[ok])
    s_min[e$groupe] <- e$min; s_max[e$groupe] <- e$max
    o <- order(ge[ok], se[ok], method = "radix")
    prem <- o[!duplicated(ge[ok][o])]
    cause_u[ge[ok][prem]] <- ce[ok][prem]
  }
  list(f = f, l = l, n_inventaires = tabulate(g[inv], nbins = G), n_evenements = tabulate(g[evt], nbins = G),
       s_min = s_min, s_max = s_max, cause = cause_u)
}

# Ce qu'atteste chaque ligne de la recette `stocks_successifs` (#630 ;
# spécification de B74, § 2.2), lu sur ses valeurs, non sur ses motifs :
#   deces     : date de sortie d'une ligne de cause « deces », quel que soit son
#               type, même manquant ; +Inf sans cette cause ou sans date ;
#   presence  : date d'inventaire d'une ligne d'inventaire sans date de sortie,
#               de cause absente ou « en_cours » ; -Inf sinon ;
#   evenement : date de sortie, quelle que soit la cause ; -Inf sans date.
# inv : lignes d'inventaire (logical, sans NA) ; dinv, sor : jours depuis
# 1970-01-01.
faits_lignes_stocks <- function(inv, dinv, sor, cause) {
  deces <- rep(Inf, length(sor)); presence <- evenement <- rep(-Inf, length(sor))
  k <- which(cause == "deces" & !is.na(sor)); deces[k] <- sor[k]
  k <- which(inv & !is.na(dinv) & is.na(sor) & (is.na(cause) | cause == "en_cours")); presence[k] <- dinv[k]
  k <- which(!is.na(sor)); evenement[k] <- sor[k]
  list(deces = deces, presence = presence, evenement = evenement)
}

# Évalue tous les motifs de la recette `stocks_successifs` (spécification de
# #180, § 7.2 et § 7.3 ; #190, § 2) sur toutes les lignes, sans court-circuit ;
# un motif de comparaison n'est pas levé sur une valeur manquante. Trois
# niveaux, ligne, unité, tête, chacun sur les seules unités exemptes de motif
# des niveaux précédents (ADR 0016, annotation du 22/12/2026, (d)), sauf
# tete_observee_apres_deces, qui lit aussi les autres lignes de la tête (#630 ;
# annotation du 25/12/2026, (a)) ; l'unité est le contrat si id_contrat est
# déclaré (identifiant_stocks()). Motifs de ligne (MOTIFS_LIGNES_STOCKS) :
#   - toute ligne : type_ligne manquant ou hors de MODALITES_TYPE_LIGNE ;
#     identifiant déclaré manquant, chacun lu sur sa colonne ; naissance
#     manquante ; sexe et segment (rôles déclarés) ; annee_naissance_incoherente (rôle déclaré) ;
#     age_aberrant, âge au dernier anniversaire >= AGE_ABERRANT à la date de
#     la ligne (date d'inventaire d'une ligne d'inventaire, date de sortie
#     d'une ligne d'événement ; non levé sans type valide ou sans date) ;
#   - ligne d'inventaire : sans date ; date hors de la grille ; date ou cause
#     de sortie renseignée (« en_cours » compris) ; naissance postérieure à la
#     date d'inventaire ; inventaire_duplique (même unité, même date,
#     valeurs non manquantes : toutes les lignes en cause) ;
#   - ligne d'événement : sortie_manquante (date de sortie manquante, cause
#     renseignée autre que « en_cours », même sens que sous les lignes) ;
#     cause manquante, hors de MODALITES_CAUSE, ou « en_cours » ; date
#     d'inventaire renseignée ; naissance postérieure à la sortie.
# Motifs d'unité (MOTIFS_UNITE_STOCKS), évalués sur les unités exemptes de
# motif de ligne — identifiants valides dont aucune ligne reçue ne porte de
# motif de ligne — et marqués sur toutes les lignes de l'unité (amendement A1
# de la spécification, § 7.3, M339) : une unité porteuse d'un motif de ligne
# n'est soumise à aucun motif d'unité, son sort est fixé par ses motifs de
# ligne ; avec f, l les indices du premier et du dernier inventaire où
# l'unité est présente, M le nombre d'inventaires :
#   - dates de naissance, sexes (modalités H, F) ou segments (segment employé
#     par la segmentation) différents au sein de l'unité ;
#   - evenements_multiples : au moins deux lignes d'événement ;
#   - presence_apres_evenement : une date d'inventaire de l'unité >= une de
#     ses dates de sortie (inventaire après le décès, remise en vigueur) ;
#   - presence_interrompue : l'unité manque à un inventaire entre f et l ;
#   - sortie_non_renseignee : l < M sans ligne d'événement ;
#   - evenement_apres_absence : l < M et une date de sortie > t_{l+1} ;
#   - unite_tete_incoherente (deux identifiants déclarés) : identifiants de
#     tête différents au sein d'un même contrat, comparés par égalité exacte
#     (match()).
# Motifs de tête (MOTIFS_TETE ; deux identifiants déclarés,
# CONDITIONS_EVALUATION_MOTIFS), évalués sur les contrats exempts de motif de
# ligne et de motif d'unité, et marqués sur toutes les lignes de ces contrats
# de la tête : ils ne dépendent pas des exclusions du plan, et les trois
# premiers ne sont jamais levés sur l'artefact d'un contrat fautif :
#   - dates de naissance, sexes ou segments (segment employé par la
#     segmentation, transition de la personne : E2.4) différents au sein de
#     la tête ;
#   - tete_observee_apres_deces : s_d, plus petite date de sortie de cause
#     « deces » de la tête, précède p$borne, et la tête a une date
#     d'inventaire >= s_d ou un événement, quelle que soit sa cause, daté
#     > s_d ; une autre sortie le jour de s_d n'est pas une incohérence. Il
#     est levé aussi quand l'un des deux faits est sur une ligne relue, ligne
#     d'un contrat porteur d'un motif de ligne ou d'unité, et l'autre sur un
#     contrat exempt (faits_lignes_stocks(), relire_deces_tetes() ; #630) ;
#     les lignes relues ne sont pas marquées.
#   donnees, roles : data.frame et vecteur nommé rôle -> colonne ;
#   p              : valeurs validées (valeurs_parametres_donnees()), dont
#                    p$inventaires (grille du plan canonique, requise),
#                    p$borne et p$transition$etat_de ;
#   segmentation   : sous-ensemble de c("sexe", "segment"), vide admis.
# Rend list(motifs, lignes_propagation, unites_propagation, lignes_relues) :
# motifs, liste nommée code -> numéros de ligne (1-based, croissants), dans
# l'ordre MOTIFS_LIGNES_STOCKS, MOTIFS_UNITE_STOCKS puis MOTIFS_TETE (integer(0) pour
# un motif sans objet) ; lignes_propagation, numéros (1-based, croissants)
# des lignes sans motif de ligne d'une unité porteuse (amendement A1, § 7.6, étape 4 :
# calculées sans le plan ; preparer_donnees() les exclut avec les lignes des
# motifs exclus, tout motif de ligne présent étant alors déclaré) ;
# unites_propagation, nombre d'identifiants distincts parmi ces lignes ;
# lignes_relues, comme evaluer_motifs().
# sexe_table_unique : comme evaluer_motifs() (#484).
evaluer_motifs_stocks <- function(donnees, roles, p, segmentation, sexe_table_unique = FALSE) {
  if (is.null(p$inventaires))
    stop("evaluer_motifs_stocks() : grille des inventaires absente de p (erreur de programmation).", call. = FALSE)
  grille <- as.numeric(unclass(p$inventaires)); M <- length(grille)
  n <- .row_names_info(donnees, 2L)
  col <- function(role) if (role %in% names(roles)) lire_champ(donnees, roles[[role]]) else NULL
  jours <- function(role) as.numeric(unclass(col(role)))
  vrai <- function(x) !is.na(x) & x
  # Identifiants et segment : valeur vide lue comme manquante (#569).
  id_c <- lire_sans_vide(donnees, roles, "id_contrat")
  id_t <- lire_sans_vide(donnees, roles, "id_tete")
  id <- if (identical(identifiant_stocks(roles), "id_contrat")) id_c else id_t
  tl <- as.character(col("type_ligne"))
  inv <- vrai(tl == "inventaire"); evt <- vrai(tl == "evenement")
  nai <- jours("date_naissance"); dinv <- jours("date_inventaire"); sor <- jours("date_sortie")
  cause <- as.character(col("cause_sortie"))
  m <- stats::setNames(rep(list(logical(n)), length(MOTIFS_LIGNES_STOCKS)), MOTIFS_LIGNES_STOCKS)
  # Évaluabilité (#404) : CONDITIONS_EVALUATION_MOTIFS, seule règle. Sous un
  # seul identifiant déclaré, seul son motif <identifiant>_manquant est évalué,
  # et ni unite_tete_incoherente ni les motifs de tête ne le sont.
  non_evalues <- names(motifs_non_evalues(c(MOTIFS_LIGNES_STOCKS, MOTIFS_UNITE_STOCKS, MOTIFS_TETE), roles,
                                          segmentation, p$transition$etat_de, sexe_table_unique,
                                          "stocks_successifs"))
  evalue <- function(code) !(code %in% non_evalues)
  m$type_ligne_manquant <- is.na(tl)
  m$type_ligne_hors_modalites <- !is.na(tl) & !(tl %in% MODALITES_TYPE_LIGNE)
  if (evalue("id_contrat_manquant")) m$id_contrat_manquant <- is.na(id_c)
  if (evalue("id_tete_manquant")) m$id_tete_manquant <- is.na(id_t)
  m$naissance_manquante <- is.na(nai)
  sexe <- as.character(col("sexe"))
  if (evalue("sexe_manquant")) m$sexe_manquant <- is.na(sexe)
  if (evalue("sexe_hors_modalites")) m$sexe_hors_modalites <- !is.na(sexe) & !(sexe %in% MODALITES_SEXE)
  segment <- lire_sans_vide(donnees, roles, "segment")
  if (evalue("segment_manquant")) m$segment_manquant <- is.na(segment)
  an_nai <- col("annee_naissance")
  if (evalue("annee_naissance_incoherente"))
    m$annee_naissance_incoherente <- vrai(an_nai != composantes_date(nai)$an)
  d_ligne <- rep(NA_real_, n); d_ligne[inv] <- dinv[inv]; d_ligne[evt] <- sor[evt]
  m$age_aberrant <- vrai(age_revolu(nai, d_ligne) >= AGE_ABERRANT)
  m$inventaire_sans_date <- inv & is.na(dinv)
  m$inventaire_hors_grille <- inv & !is.na(dinv) & !(dinv %in% grille)
  m$inventaire_avec_sortie <- inv & (!is.na(sor) | !is.na(cause))
  m$naissance_apres_inventaire <- inv & vrai(nai > dinv)
  # Clé exacte (identifiant de l'unité, date), comme cellule_dupliquee (lignes_cle_dupliquee()).
  m$inventaire_duplique <- lignes_cle_dupliquee(list(id, dinv), inv & !is.na(id) & !is.na(dinv))
  m$sortie_manquante <- evt & is.na(sor) & !is.na(cause) & cause != "en_cours"
  m$cause_manquante <- evt & is.na(cause)
  m$cause_hors_modalites <- evt & !is.na(cause) & !(cause %in% MODALITES_CAUSE)
  m$cause_en_cours <- evt & vrai(cause == "en_cours")
  m$evenement_avec_date_inventaire <- evt & !is.na(dinv)
  m$naissance_apres_sortie <- evt & vrai(nai > sor)

  u <- stats::setNames(rep(list(logical(n)), length(MOTIFS_UNITE_STOCKS)), MOTIFS_UNITE_STOCKS)
  # Amendement A1 (§ 7.6, étapes 2 à 4) : unités porteuses (identifiants
  # valides d'au moins une ligne à motif de ligne ; même identifiant :
  # égalité exacte, par match()) ; lignes propres, celles des unités non
  # porteuses ; lignes de propagation, lignes sans motif de ligne d'une unité
  # porteuse. Une ligne sans identifiant valide porte <id>_manquant : elle
  # n'est dans aucun des deux ensembles et n'écarte qu'elle-même.
  a_motif <- Reduce(`|`, m)
  porteurs <- unique(id[a_motif & !is.na(id)])
  de_porteuse <- !a_motif & id %in% porteurs
  propres <- which(!a_motif & !de_porteuse)
  propagation <- which(de_porteuse)
  g <- match(id[propres], unique(id[propres]))
  G <- max(0L, g)
  marquer <- function(groupes, lignes = propres, h = g) {
    x <- logical(n)
    x[lignes[h %in% groupes]] <- TRUE
    x
  }
  u$unite_naissance_incoherente <- marquer(groupes_heterogenes(g, nai[propres]))
  if (evalue("unite_sexe_incoherent")) {
    # Lignes propres : sexe dans MODALITES_SEXE, ou NA sous la voie B de la
    # table unique (sexe_manquant non évalué, #484) ; sexe_hors_modalites est
    # un motif de ligne ; groupes_heterogenes() ignore NA.
    u$unite_sexe_incoherent <- marquer(groupes_heterogenes(g, sexe[propres]))
  }
  if (evalue("unite_segment_incoherent"))
    u$unite_segment_incoherent <- marquer(groupes_heterogenes(g, as.character(segment[propres])))
  fu <- faits_unites_stocks(g, inv[propres], evt[propres], match(dinv[propres], grille), sor[propres],
                            cause[propres], G)
  a_inv <- fu$n_inventaires > 0L
  a_evt <- fu$n_evenements > 0L
  avant_fin <- a_inv & fu$l < M
  suivant <- rep(NA_real_, G); suivant[avant_fin] <- grille[fu$l[avant_fin] + 1L]
  u$evenements_multiples <- marquer(which(fu$n_evenements >= 2L))
  u$presence_apres_evenement <- marquer(which(a_inv & a_evt & grille[fu$l] >= fu$s_min))
  u$presence_interrompue <- marquer(which(a_inv & (fu$l - fu$f + 1L) != fu$n_inventaires))
  u$sortie_non_renseignee <- marquer(which(avant_fin & !a_evt))
  u$evenement_apres_absence <- marquer(which(avant_fin & a_evt & fu$s_max > suivant))
  if (evalue("unite_tete_incoherente"))
    u$unite_tete_incoherente <- marquer(groupes_heterogenes(g, match(id_t[propres], unique(id_t[propres]))))

  # Troisième niveau (#190) : lignes des contrats sans motif de ligne ni
  # d'unité (un motif d'unité est porté par toutes les lignes du contrat).
  # Tout motif de tête requiert les deux identifiants
  # (CONDITIONS_EVALUATION_MOTIFS) : le bloc ne s'exécute que si l'un d'eux
  # est évalué.
  t <- stats::setNames(rep(list(logical(n)), length(MOTIFS_TETE)), MOTIFS_TETE)
  relues <- integer(0)
  if (any(vapply(MOTIFS_TETE, evalue, logical(1L)))) {
    retenues <- propres[!Reduce(`|`, u)[propres]]
    h <- match(id_t[retenues], unique(id_t[retenues]))
    marquer_tetes <- function(groupes) marquer(groupes, retenues, h)
    if (evalue("tete_naissance_incoherente"))
      t$tete_naissance_incoherente <- marquer_tetes(groupes_heterogenes(h, nai[retenues]))
    if (evalue("tete_sexe_incoherent"))
      t$tete_sexe_incoherent <- marquer_tetes(groupes_heterogenes(h, sexe[retenues]))
    if (evalue("tete_segment_incoherent"))
      t$tete_segment_incoherent <- marquer_tetes(groupes_heterogenes(h, as.character(segment[retenues])))
    if (evalue("tete_observee_apres_deces")) {
      # Par tête, sur les contrats exempts (h est 1, 2, ... : indice de tete) :
      # premier décès s_d (+Inf sans décès), dernière présence et dernier
      # événement (-Inf sans aucun).
      faits <- faits_lignes_stocks(inv, dinv, sor, cause)
      extreme <- function(x, cote) extremes_par_groupe(h, x[retenues])[[cote]]
      tete <- list(deces = extreme(faits$deces, "min"), presence = extreme(faits$presence, "max"),
                   evenement = extreme(faits$evenement, "max"))
      en_faute <- which(tete$deces < p$borne & (tete$presence >= tete$deces | tete$evenement > tete$deces))
      # Lignes relues (#630) : les autres lignes des têtes de ces contrats.
      h_relue <- match(id_t, unique(id_t[retenues]))
      h_relue[retenues] <- NA
      a_relire <- which(!is.na(h_relue))
      if (length(a_relire)) {
        lu <- relire_deces_tetes(c(list(tete = h_relue[a_relire], contrat = id[a_relire]),
                                   lapply(faits, `[`, a_relire)), tete, p$borne)
        en_faute <- c(en_faute, lu$tetes)
        relues <- a_relire[lu$lignes]
      }
      t$tete_observee_apres_deces <- marquer_tetes(en_faute)
    }
  }
  list(motifs = lapply(c(m, u, t), which), lignes_propagation = propagation,
       unites_propagation = length(unique(id[propagation])), lignes_relues = relues)
}

# Observations de la recette `stocks_successifs` sur les lignes retenues
# (spécification de #180, § 4 ; #190, § 1.1) : une observation par unité
# suivie (identifiant_stocks()), faits établis sans aucune hypothèse
# (l'instant d'entrée d'une unité absente de l'inventaire précédent reste
# inconnu ; l'hypothèse qui le fixe relève de l'étape exposition, ADR 0016,
# point 4.2). Selon les identifiants déclarés et le porteur de la transition
# (p$transition$etat_de) :
#   - id_tete seul : unité d'observation `tete`, une ligne par tête ;
#   - id_contrat seul : unité `contrat`, une ligne par contrat ;
#   - les deux, transition de la personne : unité `tete`, une ligne par
#     CONTRAT ; unite porte l'identifiant de la tête (répété), id_contrat
#     celui du contrat ;
#   - les deux, transition du contrat : unité `contrat`, une ligne par
#     contrat, l'identifiant de la tête en colonne id_tete (E2.14).
# Invariants de l'objet (ADR 0016, annotation du 22/12/2026, (b)) :
#   1. la tête se lit dans l'objet : unite si l'unité d'observation est
#      `tete`, sinon id_tete ;
#   2. la colonne id_contrat est présente si et seulement si une réunion par
#      tête reste à faire : c'est la propriété que lit
#      fenetres_stocks_successifs() ;
#   3. les lignes d'une même tête sont alors contiguës ;
#   4. date_naissance, sexe et segment y ont une seule valeur par tête
#      (motifs de tête ; sexe : ligne_sexe_unites() appliquée à la tête) ;
#   5. observation_des_lignes donne le rang de l'unité suivie (du contrat).
# Lignes rangées par identifiant, (unite, id_contrat) sous une réunion à
# faire (order(method = "radix") : ordre des octets pour une chaîne, ordre
# numérique pour un nombre), indépendamment de l'ordre des lignes reçues.
# Colonnes : unite (identifiant), ligne (premier numéro de ligne de l'unité
# suivie), nb_lignes, id_contrat ou id_tete (deux identifiants, ci-dessus),
# date_naissance, sexe (déclaré), segment
# (employé par la segmentation), premier_inventaire et dernier_inventaire
# (indices f <= l dans la grille, NA sans inventaire), date_sortie et cause
# (événement, NA sans événement), intervalle (i tel que t_i < s <= t_{i+1},
# NA sans événement ou hors de ]t_1, t_M]), classe et fin :
#   - classe P0 : présente à t_1 (f = 1) ; E : vue pour la première fois à
#     t_f, f >= 2 ; ES : événement sans inventaire, t_1 < s <= t_M ; HF :
#     événement sans inventaire, s <= t_1 ou s > t_M ;
#   - fin S : événement avec t_l < s <= t_{l+1} ; C : présente à t_M, sans
#     événement ou avec un événement postérieur à t_M ; NA pour ES et HF.
# Les lignes reçues ici ne portent aucun motif (refus par défaut ou
# exclusion) : une unité incohérente (plusieurs événements, présence
# interrompue, fin introuvable) est une erreur de programmation.
# Refus inventaire_sans_ligne (§ 7.4 ; module donnees, non excluable) : une
# date de la grille sans aucune unité présente sur les lignes retenues ; le
# message distingue la date sans aucune ligne reçue (lignes dont
# date_inventaire vaut cette date, quel que soit leur type_ligne) de la date
# dont toutes les lignes reçues sont exclues.
#   lignes, numeros, roles, segmentation : comme construire_observations() ;
#   p       : valeurs validées, dont p$inventaires ;
#   donnees : lignes reçues (avant exclusions), pour le message du refus.
# Rend list(unite, observations, observation_des_lignes, releves) : releves
# porte le nombre d'unités, le décompte de chaque classe (p0, entrees,
# entres_sortis, hors_fenetre, fin_sortie, fin_censure), les unités ES par
# cause (entres_sortis_par_cause, causes de MODALITES_CAUSE hors « en_cours »),
# les unités présentes par inventaire (inventaires : date_inventaire,
# presents) et, par intervalle ]t_i, t_{i+1}] (intervalles : debut, fin,
# entrants, entres_sortis, sorties_<cause> des unités de fin S). Si une
# réunion par tête reste à faire, ces décomptes sont en contrats, et
# s'ajoutent tetes et tetes_multi_contrats (têtes d'au moins deux contrats
# conservés), et la colonne tetes_presentes en fin d'inventaires. Sinon,
# tetes_multi_contrats seul s'ajoute (sa valeur sous les deux identifiants,
# NA_integer_ sous un seul), les textes de statut qui le citent valant sous
# toute configuration (#622). Sous les deux identifiants, quelle que soit la
# transition, s'ajoute en fin de liste
# observations_apres_deces_hors_periode (têtes dont le premier décès s_d >=
# p$borne précède un autre événement ; lecture B d'E2.4, M48 (a)).
observations_stocks <- function(lignes, numeros, roles, segmentation, p, donnees) {
  if (is.null(p$inventaires))
    stop("observations_stocks() : grille des inventaires absente de p (erreur de programmation).", call. = FALSE)
  grille <- as.numeric(unclass(p$inventaires)); M <- length(grille)
  role_id <- identifiant_stocks(roles)
  deux <- all(c("id_tete", "id_contrat") %in% names(roles))
  a_reunir <- deux && identical(p$transition$etat_de, "tete")
  col <- function(role, d = lignes) if (role %in% names(roles)) lire_champ(d, roles[[role]]) else NULL
  id <- col(role_id)
  tl <- as.character(col("type_ligne"))
  inv <- !is.na(tl) & tl == "inventaire"; evt <- !is.na(tl) & tl == "evenement"
  s <- as.numeric(unclass(col("date_sortie"))); cause <- as.character(col("cause_sortie"))
  k <- match(as.numeric(unclass(col("date_inventaire"))), grille)
  uid <- unique(id)
  g <- match(id, uid)
  G <- length(uid)
  fu <- faits_unites_stocks(g, inv, evt, k, s, cause, G)
  a_inv <- fu$n_inventaires > 0L
  a_evt <- fu$n_evenements > 0L
  # Unité incohérente : erreur de programmation (motifs d'unité non appliqués).
  suivant <- rep(NA_real_, G); avant_fin <- a_inv & fu$l < M
  suivant[avant_fin] <- grille[fu$l[avant_fin] + 1L]
  incoherente <- fu$n_evenements > 1L | !(a_inv | a_evt) | (!a_inv & is.na(fu$s_min)) |
    (a_inv & (fu$l - fu$f + 1L) != fu$n_inventaires) |
    (avant_fin & !(a_evt & !is.na(fu$s_min) & fu$s_min > grille[pmax(fu$l, 1L)] & fu$s_min <= suivant)) |
    (a_inv & !avant_fin & a_evt & !(fu$s_min > grille[M]))
  if (any(incoherente, na.rm = TRUE) || anyNA(incoherente))
    stop(sprintf("observations_stocks() : %d unité(s) incohérente(s) (erreur de programmation : motifs non appliqués).",
                 sum(incoherente | is.na(incoherente))), call. = FALSE)
  # Tête de chaque ligne (entier, rang de première apparition), sous les deux
  # identifiants.
  if (deux) {
    id_t <- col("id_tete")
    h_ligne <- match(id_t, unique(id_t))
    if (length(groupes_heterogenes(g, h_ligne)))
      stop(paste("observations_stocks() : contrat rattaché à deux têtes (erreur de programmation :",
                 "unite_tete_incoherente non appliqué)."), call. = FALSE)
  }

  # Présentes par inventaire : +1 à f, -1 à l + 1.
  presents <- cumsum(tabulate(fu$f[a_inv], nbins = M + 1L) - tabulate(fu$l[a_inv] + 1L, nbins = M + 1L))[seq_len(M)]
  vides <- which(presents == 0L)
  if (length(vides)) {
    d_r <- as.numeric(unclass(col("date_inventaire", donnees)))
    recues <- vapply(grille[vides], function(t) sum(!is.na(d_r) & d_r == t),
                     integer(1L))
    dates <- citer(format(structure(grille[vides], class = "Date")))
    refuser("donnees", "inventaire_sans_ligne",
            formuler(paste("Inventaire(s) sans aucune unité présente sur les lignes retenues : %s ; la grille du plan",
                           "suppose un inventaire exhaustif à chacune de ses dates (un portefeuille vide à une date",
                           "d'inventaire n'est pas pris en charge), la construction est refusée."),
                     paste(ifelse(recues == 0L,
                                  formuler("%s (aucune ligne reçue à cette date d'inventaire)", dates),
                                  formuler("%s (%d ligne(s) reçue(s) à cette date d'inventaire, toutes exclues)", dates, recues)),
                           collapse = " ; ")),
            list(dates = structure(grille[vides], class = "Date"), lignes_recues = recues))
  }

  t1 <- grille[1L]; tM <- grille[M]
  classe <- ifelse(a_inv, ifelse(fu$f == 1L, "P0", "E"), ifelse(fu$s_min > t1 & fu$s_min <= tM, "ES", "HF"))
  fin <- rep(NA_character_, G); fin[a_inv] <- ifelse(fu$l[a_inv] == M, "C", "S")
  intervalle <- findInterval(fu$s_min, grille, left.open = TRUE)
  intervalle[is.na(fu$s_min) | intervalle == 0L | intervalle == M] <- NA_integer_

  premiere <- match(seq_len(G), g)
  # Identifiants en chaîne : copie marquée « bytes », rangée sur ses octets tels
  # quels. Sans elle, le tri radix lève « Character encoding must be UTF-8,
  # Latin-1 or bytes » sur une chaîne non ASCII d'encodage `unknown` (CSV UTF-8
  # lu par read.csv()). À la différence de segments_observations() (#106), pas
  # de vers_utf8_locale() avant le marquage : elle changerait l'ordre des
  # observations, donc l'empreinte du résultat, d'une base admise dont les
  # identifiants mêlent latin-1 et UTF-8 (mesuré ; #190).
  cle_tri <- function(x) {
    if (is.character(x)) Encoding(x) <- "bytes"
    x
  }
  o <- if (a_reunir) order(cle_tri(id_t[premiere]), cle_tri(uid), method = "radix")
       else order(cle_tri(uid), method = "radix")
  rang <- integer(G); rang[o] <- seq_len(G)
  i <- premiere[o]
  as_date <- function(j) structure(as.numeric(j), class = "Date")
  observations <- data.frame(unite = (if (a_reunir) id_t else id)[i], ligne = numeros[i],
                             nb_lignes = tabulate(g, nbins = G)[o], stringsAsFactors = FALSE, row.names = NULL)
  if (a_reunir) observations$id_contrat <- id[i] else if (deux) observations$id_tete <- id_t[i]
  observations$date_naissance <- col("date_naissance")[i]
  if (deux) h <- h_ligne[premiere]  # tête de chaque contrat
  # Sexe : seule modalité valide des lignes de l'unité, ou de la tête si une
  # réunion par tête reste à faire (ligne_sexe_unites(), (E-1), #484).
  if ("sexe" %in% names(roles)) {
    j <- if (a_reunir) ligne_sexe_unites(h_ligne, col("sexe"))[h] else ligne_sexe_unites(g, col("sexe"))
    i_sexe <- premiere; i_sexe[!is.na(j)] <- j[!is.na(j)]
    observations$sexe <- sous_indicer_categorie(col("sexe"), i_sexe[o])
  }
  if ("segment" %in% segmentation) observations$segment <- sous_indicer_categorie(col("segment"), i)
  observations$premier_inventaire <- fu$f[o]
  observations$dernier_inventaire <- fu$l[o]
  observations$date_sortie <- as_date(fu$s_min[o])
  observations$cause <- fu$cause[o]
  observations$intervalle <- intervalle[o]
  observations$classe <- classe[o]
  observations$fin <- fin[o]

  causes <- setdiff(MODALITES_CAUSE, "en_cours")
  es <- classe == "ES"; sortie <- !is.na(fin) & fin == "S"
  intervalles <- data.frame(debut = as_date(grille[-M]), fin = as_date(grille[-1L]),
                            entrants = tabulate(fu$f[classe == "E"] - 1L, nbins = M - 1L),
                            entres_sortis = tabulate(intervalle[es], nbins = M - 1L),
                            stringsAsFactors = FALSE)
  for (x in causes)
    intervalles[[paste0("sorties_", x)]] <- tabulate(intervalle[sortie & fu$cause == x], nbins = M - 1L)
  releves <- list(unites = G, p0 = sum(classe == "P0"), entrees = sum(classe == "E"), entres_sortis = sum(es),
                  hors_fenetre = sum(classe == "HF"), fin_sortie = sum(sortie), fin_censure = sum(fin %in% "C"),
                  entres_sortis_par_cause = vapply(causes, function(x) sum(es & fu$cause == x), integer(1L)),
                  inventaires = data.frame(date_inventaire = as_date(grille), presents = presents),
                  intervalles = intervalles)
  # Sans réunion par tête, le relevé cité par les statuts (#622) ; NA : nombre
  # de têtes à plusieurs contrats non déterminable avec les identifiants
  # déclarés. Pas de relevé `tetes` ici : il marque la réunion par tête
  # (avertir_releves_stocks()).
  if (!a_reunir) releves$tetes_multi_contrats <- if (deux) sum(tabulate(h) > 1L) else NA_integer_
  if (deux) {
    # Un événement par contrat ici ; un contrat sans événement ne compte pas
    # (une présence est datée au plus tard de t_M < p$borne <= s_d).
    dt <- deces_par_tete(h[a_evt], fu$s_min[a_evt], fu$cause[a_evt])
    hors_periode <- sum(dt$apres & dt$premier_deces >= p$borne)
    if (!a_reunir) releves$observations_apres_deces_hors_periode <- hors_periode
  }
  if (a_reunir) {
    # Têtes présentes : réunion, par tête, des suites d'inventaires [f, l + 1)
    # de ses contrats ; +1 au début, -1 à la fin de chaque réunion.
    ru <- fusionner_intervalles(h[a_inv], fu$f[a_inv], fu$l[a_inv] + 1L)
    releves$inventaires$tetes_presentes <-
      cumsum(tabulate(ru$debut, nbins = M + 1L) - tabulate(ru$fin, nbins = M + 1L))[seq_len(M)]
    contrats <- tabulate(h)
    releves <- c(releves, list(tetes = length(contrats), tetes_multi_contrats = sum(contrats > 1L),
                               observations_apres_deces_hors_periode = hors_periode))
  }
  list(unite = if (role_id == "id_tete" || a_reunir) "tete" else "contrat", observations = observations,
       observation_des_lignes = rang[g], releves = releves)
}

# --- empilement des tables des stocks successifs (#181 ; ADR 0014, point 11) ---

# Empile la table des inventaires et celle des événements en une seule table,
# la forme que consomme la recette `stocks_successifs` (adapter de structure,
# sans calcul ; avis de forme (0'') de B15, G10 ; ADR 0014, point 11, et son
# annotation du 08/11/2026, (d)). Exportée : appelée par la couche de lecture
# et par l'application avant construire_table(), pour que la règle
# d'empilement ne soit pas réécrite par chaque appelant.
#   inventaires  : data.frame des lignes d'inventaire ;
#   evenements   : data.frame des lignes d'événement ;
#   colonne_type : nom de la colonne écrite (chaîne unique, non vide, sans
#                  attribut, d'encodage autre que « bytes »), à déclarer au
#                  rôle type_ligne : « inventaire » pour une ligne de
#                  `inventaires`, « evenement » pour une ligne de `evenements`
#                  (MODALITES_TYPE_LIGNE ; déclaration par la table d'origine,
#                  jamais déduction), en character.
# Rend un data.frame nu (classe data.frame seule, row.names automatiques) :
# lignes de `inventaires` puis de `evenements`, chacune dans l'ordre reçu ;
# colonnes de `inventaires` dans leur ordre, puis celles des seuls
# `evenements` dans le leur, puis `colonne_type`. Une colonne commune (même
# nom) garde ses valeurs ; une colonne absente d'une table y est complétée par
# des NA de la classe de la colonne présente (sous-indiçage [NA] de cette
# colonne : complétion de structure, aucune ligne créée). Aucune conversion :
# une colonne commune doit avoir même type de stockage (typeof) et mêmes
# attributs conservés par le sous-indiçage (attributes(x[0L]), names
# retiré : classe, niveaux d'un facteur, fuseau d'un POSIXct, unité d'un
# difftime) ; ses valeurs sont posées par [<- sur la colonne des inventaires
# complétée. Les attributs de colonne que le sous-indiçage ne conserve pas
# (dont « label ») et la classe de table (tibble…) ne sont pas recopiés.
# Seules les colonnes atomiques sans dimension, hors raw, sont admises (une
# colonne raw n'a pas de NA : la complétion écrirait 00). Refus (module
# donnees), dans l'ordre :
#   empilement_table_invalide        : `inventaires` ou `evenements` a une classe
#                                      portant une chaîne d'encodage « bytes »
#                                      (#366 ; lue avant is.data.frame(), qui
#                                      lèverait une erreur R ; toutes les tables
#                                      en défaut citées), n'est pas
#                                      un data.frame (le moteur ne lit pas de
#                                      fichier), ou est un data.frame dont la
#                                      liste des colonnes et les noms n'ont
#                                      pas la même longueur (#355 ; première
#                                      table en défaut), ou dont les noms de
#                                      lignes (lus sans dispatch) et les
#                                      colonnes ne donnent pas un même nombre
#                                      de lignes (#368 ; première table en
#                                      défaut ; une colonne liste classée, dont
#                                      le décompte ne se lit que par une
#                                      méthode, n'est pas comptée : elle est
#                                      refusée plus loin, au plus tard sous
#                                      empilement_colonne_non_atomique, sauf
#                                      refus antérieur) ;
#   empilement_colonne_type_invalide : `colonne_type` hors de la forme
#                                      ci-dessus ;
#   empilement_noms_invalides        : nom de colonne NA, vide, en double ou
#                                      d'encodage « bytes » dans une table
#                                      (les colonnes communes s'apparient par
#                                      leur nom) ; première table en défaut ;
#   empilement_colonne_non_atomique  : colonne non atomique, munie d'une
#                                      dimension ou de type raw (liste,
#                                      matrice, tableau, data.frame, raw) ;
#                                      première table en défaut ;
#   empilement_colonne_type_presente : `colonne_type` est déjà le nom d'une
#                                      colonne (elle serait écrasée) ;
#   empilement_colonnes_discordantes : colonne(s) commune(s) de type de
#                                      stockage ou d'attributs conservés
#                                      différents, toutes citées.
empiler_stocks <- function(inventaires, evenements, colonne_type) {
  tables <- list(inventaires = inventaires, evenements = evenements)
  # Classe d'encodage « bytes » (#366), lue avant is.data.frame() : inherits()
  # lèverait « translating strings with "bytes" encoding is not allowed »
  # (précédents : controler_roles(), #150 ; table_reference(), #158).
  bytes <- names(tables)[vapply(tables, classe_bytes, NA)]
  if (length(bytes))
    refuser("donnees", "empilement_table_invalide",
            formuler(paste("Empilement des stocks successifs : la classe de %s porte une chaîne d'encodage « bytes »",
                           "(classe(s) reçue(s) : %s), non convertible en UTF-8 sans deviner : la table n'est pas lue.",
                           "Passer, pour chaque table, un data.frame dont la classe ne porte aucune chaîne d'encodage bytes."),
                     liste_guillemets(bytes),
                     paste(vapply(tables[bytes], function(x) paste(citer(class(x)), collapse = "/"), character(1L)),
                           collapse = " ; ")),
            list(table = bytes, classe = lapply(tables[bytes], class)))
  # is.list() : un environnement classé « data.frame » n'a pas de colonnes à
  # lire (colonnes_lues() : précondition ; précédent de controler_roles()).
  non_df <- names(tables)[!vapply(tables, function(x) is.data.frame(x) && is.list(x), logical(1L))]
  if (length(non_df))
    refuser("donnees", "empilement_table_invalide",
            formuler(paste("Empilement des stocks successifs : un data.frame est attendu pour %s (classe(s) reçue(s) : %s) ;",
                           "le moteur ne lit pas de fichier."),
                     liste_guillemets(non_df),
                     paste(vapply(tables[non_df], function(x) paste(citer(class(x)), collapse = "/"), character(1L)),
                           collapse = " ; ")),
            list(table = non_df, classe = lapply(tables[non_df], class)))
  # Cohérence de la liste des colonnes et de ses noms (#355, F344), première
  # table en défaut, avant toute lecture de colonne : sous une liste plus
  # courte que ses noms, .subset2() levait « subscript out of bounds ».
  for (nom_table in names(tables)) {
    lues <- colonnes_lues(tables[[nom_table]])
    if (!lues$coherente)
      refuser("donnees", "empilement_table_invalide",
              formuler(paste("Empilement des stocks successifs : la table « %s » est un data.frame mal formé, dont la",
                             "liste des colonnes et les noms de colonnes n'ont pas la même longueur (%s ; classe %s).",
                             "Le moteur ne choisit pas entre ces décomptes, et ne les corrige pas : passer un",
                             "data.frame dont la liste des colonnes et les noms de colonnes ont la même longueur."),
                       citer(nom_table), constat_colonnes_lues(lues), paste(citer(class(tables[[nom_table]])), collapse = "/")),
              list(table = nom_table, classe = lapply(tables[nom_table], class),
                   nombre_colonnes = lues$nombre_colonnes, nombre_noms = lues$nombre_noms))
    # Nombre de lignes de la table et longueur de chaque colonne (#368), lus sans
    # dispatch (règle de controler_lignes_donnees(), sans nrow()), avant toute
    # lecture de colonne : une colonne plus courte était complétée par des NA, une
    # plus longue tronquée, une table sans noms de lignes perdait ses lignes. Une
    # colonne liste classée n'est pas comptée (par_methode = FALSE : NROW() la
    # lirait par une méthode length() ou dim(), qui peut lever une erreur R) : elle est
    # refusée plus bas, au plus tard sous empilement_colonne_non_atomique, sauf
    # refus antérieur (colonne_type invalide, empilement_noms_invalides).
    rn <- .row_names_info(tables[[nom_table]], 2L)
    dec <- decomptes_colonnes(tables[[nom_table]], par_methode = FALSE)
    k <- if (is.na(rn)) integer(0) else which(!dec$ignorees & (is.na(dec$lc) | dec$lc != rn))
    if (is.na(rn) || length(k))
      refuser("donnees", "empilement_table_invalide",
              formuler(paste("Empilement des stocks successifs : la table « %s » est un data.frame mal formé, dont les noms",
                             "de lignes et les colonnes ne donnent pas un même nombre de lignes (%s ; classe %s). Le moteur",
                             "ne choisit pas entre ces décomptes, et ne les corrige pas (une colonne plus courte serait",
                             "complétée par des valeurs manquantes, une plus longue tronquée) : passer un data.frame dont",
                             "les noms de lignes et chaque colonne comptent le même nombre de lignes."),
                       citer(nom_table),
                       paste(c(if (is.na(rn)) "noms de lignes : illisibles" else formuler("noms de lignes : %d", rn),
                               colonnes_decompte_citees(k, dec)), collapse = " ; "),
                       paste(citer(class(tables[[nom_table]])), collapse = "/")),
              list(table = nom_table, classe = lapply(tables[nom_table], class), lignes = rn,
                   colonne = dec$noms[k], position = k, lignes_colonne = dec$lc[k]))
  }
  if (!chaine_unique(colonne_type) || Encoding(colonne_type) == "bytes")
    refuser("donnees", "empilement_colonne_type_invalide",
            formuler(paste("Empilement des stocks successifs : colonne_type, nom de la colonne du type de ligne",
                           "(rôle type_ligne), doit être une chaîne unique, non vide, sans attribut, d'encodage",
                           "autre que « bytes ».")),
            list(colonne_type = colonne_type))
  for (nom_table in names(tables)) {
    n <- attr(tables[[nom_table]], "names", exact = TRUE)
    mal <- is.na(n) | !nzchar(n) | Encoding(n) == "bytes"
    mal <- mal | n %in% n[!mal][duplicated(n[!mal])]
    if (any(mal))
      refuser("donnees", "empilement_noms_invalides",
              formuler(paste("Empilement des stocks successifs : table « %s », nom(s) de colonne NA, vide(s), en double",
                             "ou d'encodage « bytes » : %s ; les colonnes communes s'apparient par leur nom, sans",
                             "deviner."),
                       citer(nom_table), liste_guillemets(unique(n[mal]))),
              list(table = nom_table, colonne = unique(n[mal])))
  }
  for (nom_table in names(tables)) {
    tab <- tables[[nom_table]]
    n <- attr(tab, "names", exact = TRUE)
    mal <- n[!vapply(seq_along(n), function(j) {
      x <- .subset2(tab, j)
      is.atomic(x) && is.null(attr(x, "dim", exact = TRUE)) && !identical(typeof(x), "raw")
    }, logical(1L))]
    if (length(mal))
      refuser("donnees", "empilement_colonne_non_atomique",
              formuler(paste("Empilement des stocks successifs : table « %s », colonne(s) non atomique(s), munie(s)",
                             "d'une dimension ou de type raw (liste, matrice, tableau, data.frame, raw) : %s ;",
                             "l'empilement ne complète que des colonnes atomiques sans dimension, hors raw."),
                       citer(nom_table), liste_guillemets(mal)),
              list(table = nom_table, colonne = mal))
  }
  ni <- attr(inventaires, "names", exact = TRUE)
  ne <- attr(evenements, "names", exact = TRUE)
  avec_type <- names(tables)[c(colonne_type %in% ni, colonne_type %in% ne)]
  if (length(avec_type))
    refuser("donnees", "empilement_colonne_type_presente",
            formuler(paste("Empilement des stocks successifs : la colonne « %s » (colonne_type) existe déjà dans %s ;",
                           "elle serait écrasée : choisir un autre nom ou retirer cette colonne."),
                     citer(colonne_type), liste_guillemets(avec_type)),
            list(colonne = colonne_type, table = avec_type))
  communes <- ni[ni %in% ne]
  # Noms des attributs conservés par le sous-indiçage (attributes(x[0L]),
  # names retiré) qui diffèrent entre les deux colonnes de nom k.
  attributs_differents <- function(k) {
    aa <- attributes(.subset2(inventaires, match(k, ni))[0L]); aa$names <- NULL
    ab <- attributes(.subset2(evenements, match(k, ne))[0L]); ab$names <- NULL
    u <- union(names(aa), names(ab))
    u[!vapply(u, function(m) identical(aa[[m]], ab[[m]]), logical(1L))]
  }
  discordantes <- communes[vapply(communes, function(k)
    !identical(typeof(.subset2(inventaires, match(k, ni))), typeof(.subset2(evenements, match(k, ne)))) ||
      length(attributs_differents(k)) > 0L, logical(1L))]
  if (length(discordantes)) {
    desc <- vapply(discordantes, function(k) {
      a <- .subset2(inventaires, match(k, ni)); b <- .subset2(evenements, match(k, ne))
      d <- attributs_differents(k)
      formuler("« %s » (inventaires : classe %s, stockage %s ; événements : classe %s, stockage %s%s)", citer(k),
               paste(citer(class(a)), collapse = "/"), citer(typeof(a)), paste(citer(class(b)), collapse = "/"),
               citer(typeof(b)),
               if (length(d)) formuler(" ; attribut(s) différent(s) : %s", liste_guillemets(d)) else "")
    }, character(1L), USE.NAMES = FALSE)
    refuser("donnees", "empilement_colonnes_discordantes",
            formuler(paste("Empilement des stocks successifs : colonne(s) commune(s) discordante(s) : %s ; une colonne",
                           "commune doit avoir même classe, même type de stockage et mêmes attributs conservés par le",
                           "sous-indiçage (niveaux d'un facteur, fuseau d'un POSIXct, unité d'un difftime) ; aucune",
                           "conversion n'est faite."),
                     paste(desc, collapse = " ; ")),
            list(colonne = discordantes))
  }
  # Nombre de lignes lu sans dispatch (#367 ; précédent de #354, CONTEXT.md,
  # « Lecture sans dispatch ») : nrow() dispatche sur dim(), qu'une méthode de
  # classe peut fausser ; .row_names_info(x, 2L) lit les noms de lignes.
  n_i <- .row_names_info(inventaires, 2L); n_e <- .row_names_info(evenements, 2L)
  noms <- c(ni, ne[!(ne %in% ni)])
  colonnes <- lapply(noms, function(k) {
    ja <- match(k, ni); jb <- match(k, ne)
    if (is.na(jb)) return(.subset2(inventaires, ja)[c(seq_len(n_i), rep(NA_integer_, n_e))])
    b <- .subset2(evenements, jb)
    if (is.na(ja)) return(b[c(rep(NA_integer_, n_i), seq_len(n_e))])
    v <- .subset2(inventaires, ja)[c(seq_len(n_i), rep(NA_integer_, n_e))]
    v[n_i + seq_len(n_e)] <- b
    v
  })
  structure(c(colonnes, list(rep(MODALITES_TYPE_LIGNE, c(n_i, n_e)))), names = c(noms, colonne_type),
            row.names = .set_row_names(n_i + n_e), class = "data.frame")
}

# --- fusion par tête (A.1, « Unité d'observation et fusion par tête ») --------

# Fusionne les intervalles [entree, fin) des lignes d'une même tête (g :
# entier de tête ; fin = +Inf pour une ligne en cours) : deux intervalles
# sont fusionnés si e_suivant <= fin_courante (chevauchement ou contiguïté
# exacte) ; aucune tolérance d'un jour. Rend list(ordre, composante, debut,
# fin, premiere, releves) : `ordre` trie les lignes par (tête, entrée) ;
# `composante[i]` est la composante de la i-ème ligne triée.
fusionner_intervalles <- function(g, entree, fin) {
  n <- length(g)
  o <- order(g, entree, method = "radix")
  gs <- g[o]; es <- entree[o]; fs <- fin[o]
  prem <- !duplicated(gs)
  if (!n) return(list(ordre = o, composante = integer(0), debut = numeric(0), fin = numeric(0),
                      premiere = integer(0),
                      releves = list(chevauchements = 0L, contiguites = 0L, disjoints = 0L,
                                     ecarts_un_jour = 0L)))
  # Maximum cumulé des fins par tête, en un seul cummax : +Inf est remplacé
  # par `haut` (> toute date), et chaque tête est décalée d'une largeur qui
  # excède l'étendue des valeurs (têtes triées croissantes).
  finies <- c(es, fs[is.finite(fs)])
  bas <- min(finies); haut <- max(finies) + 1
  largeur <- haut - bas + 1
  # Garde : le produit (numéro de tête maximal) x (étendue des dates) doit rester
  # sous 2^52 pour que le décalage par tête soit exact. Depuis #19, les dates
  # sont dans [0001-01-01, 9999-12-31] (étendue au plus 3 652 060 jours) : la
  # garde n'est atteignable par construire_table() qu'au-delà d'environ
  # 1,23e9 têtes (2^52 / 3 652 060), sous .Machine$integer.max ; elle reste
  # atteignable par une étendue de dates plus grande si cette fonction est appelée
  # directement.
  if (max(gs) * largeur >= 2^52)
    refuser("donnees", "dates_hors_plage",
            formuler(paste("Étendue des dates d'entrée et de sortie de %.0f jours pour %d têtes : leur produit",
                           "dépasse 2^52, hors de la plage que la fusion par tête calcule exactement ;",
                           "vérifier les dates et le nombre de têtes."),
                     largeur, max(gs)),
            list(etendue_jours = largeur, tetes = max(gs)))
  fc <- fs; fc[!is.finite(fc)] <- haut
  decalage <- (gs - 1) * largeur
  cm <- cummax(decalage + (fc - bas)) - decalage + bas
  prec <- c(NA, cm[-n]); prec[prem] <- NA
  nouvelle <- prem | es > prec
  composante <- cumsum(nouvelle)
  dern <- !duplicated(composante, fromLast = TRUE)
  fin_comp <- cm[dern]; fin_comp[fin_comp == haut] <- Inf
  suite <- !prem
  list(ordre = o, composante = composante, debut = es[nouvelle], fin = fin_comp,
       premiere = o[nouvelle],
       releves = list(chevauchements = sum(suite & es < prec),
                      contiguites = sum(suite & es == prec),
                      disjoints = sum(suite & es > prec),
                      ecarts_un_jour = sum(suite & es - prec == 1)))
}

# Cause de sortie de chaque composante de `fusion` (fusionner_intervalles()
# sur les mêmes lignes ; E2.4), règle écrite une fois pour les recettes des
# lignes (construire_observations()) et des stocks
# (fenetres_stocks_successifs()) : « deces » si une ligne de cause « deces »
# finit au dernier jour de la composante, « en_cours » si la composante n'a
# pas de fin (+Inf), « censure » sinon.
#   fin, cause : fin (+Inf pour une ligne en cours) et cause de chaque ligne,
#                dans l'ordre reçu par fusionner_intervalles().
causes_composantes <- function(fusion, fin, cause) {
  o <- fusion$ordre; k <- fusion$composante
  deces <- tabulate(k[cause[o] == "deces" & fin[o] == fusion$fin[k]], nbins = length(fusion$debut)) > 0L
  r <- rep("censure", length(deces))
  r[is.infinite(fusion$fin)] <- "en_cours"
  r[deces] <- "deces"
  r
}

# --- postcondition d'une extraction de lignes -----------------------------------

# Libellés des éléments i d'un facteur v, lus sans dispatch (#322, point 2 ;
# spécification d'actuary, Q1) : codes par .subset(), niveaux par attr() ;
# aucune méthode « [ », levels() ni as.character() de la classe n'est appelée ;
# noms des niveaux retirés par unname(), comme le fait as.character.factor
# (C1 de l'audit de #322 : sans quoi un facteur aux niveaux nommés passé par
# une méthode `[` qui applique droplevels() serait refusé à tort). Pour un
# facteur nu, égal à as.character(v[i]), NA, niveaux inutilisés et niveaux
# nommés compris.
libelles_facteur <- function(v, i) unname(attr(v, "levels", exact = TRUE)[.subset(v, i)])

# Sujet du message de refus de controler_lignes_extraites(), par étape
# appelante (nom de l'étape : champ module du refus) ; texte du moteur, inséré
# par texte_moteur() ; clé importance_exclusions : texte d'actuary (#320, Q3).
SUJETS_LIGNES_EXTRAITES <- c(
  donnees = "Les lignes conservées",
  importance_exclusions = paste("Les lignes relues par l'étape « importance_exclusions » (lignes exclues et, sous",
                                "l'unité tête, lignes conservées des mêmes têtes)"))

# Postcondition d'une extraction de lignes par la méthode « [ » de la classe
# des données (#319 ; outil unique de #322, point 4, avis de forme F322) :
#   donnees  : l'entrée (data.frame, sous-classe admise, M499 (a)) ;
#   extraites: ce qu'a rendu l'extraction, faite par l'appelant (le signe des
#              indices fait partie de ce qui est contrôlé : preparer_donnees()
#              extrait par donnees[-exclues, , drop = FALSE]) ;
#   numeros  : numéros des lignes de l'entrée demandées, dans l'ordre attendu ;
#   roles    : vecteur nommé rôle -> colonne ;
#   etape    : étape appelante, module du refus et clé du sujet du message
#              (SUJETS_LIGNES_EXTRAITES).
# Préconditions (C3 de l'audit de #322) : `numeros` entiers positifs, sans NA,
# au plus le nombre de lignes de l'entrée (non contrôlé : l'appelant les forme) ;
# `etape` clé de SUJETS_LIGNES_EXTRAITES, contrôlée à l'entrée (sinon erreur de
# programmation du package, stop()).
# Rend TRUE (invisible) ou refuse donnees_mal_formees : une méthode `[` qui ne
# rend pas les lignes demandées ferait calculer, sans signal, sur d'autres
# lignes que celles de la fiche. Cinq contrôles, dans cet ordre, le premier en
# défaut donnant son refus (le message et les details disent la cause ; details,
# neuf champs : cause en premier, le contrôle en défaut, character(1) ASCII
# parmi "0", "1", "1 bis", "2", "3 a", "3 b" (#369 ; calculée une fois, le
# constat du message est choisi d'après elle), puis classe, classe_rendue,
# lignes, attendu, colonnes pour l'identité, colonne, position
# et lignes_colonne pour les décomptes de colonne ; colonne seule pour le (1
# bis) : les seules colonnes absentes de l'extraction, noms de l'entrée, les
# colonnes en trop ou sans nom ne figurant que dans le message) : (0) le
# résultat est une liste classée data.frame (a_classe(), is.list(), sans
# dispatch : une méthode qui retire ou remplace la classe est refusée) ; (1)
# son nombre de lignes (.row_names_info(, 2L), sans dispatch) est celui des
# numéros ; (1 bis) il a les mêmes colonnes que l'entrée, nombre et noms (lus
# sans dispatch par noms_colonnes_lus(), le nombre de colonnes étant lu aussi
# sur la liste, length(unclass()), qui doit être celui des noms, lu par
# colonnes_lues(), et celui de l'entrée : des noms identiques n'ont pas même
# nombre quand length() de la classe ment, `[.data.frame` rendant alors une
# liste plus courte que son attribut names, que decomptes_colonnes() ne
# parcourt pas : le constat est alors le seul constat commun de
# constat_colonnes_lues(), #345, même si les noms diffèrent aussi ; une colonne
# dont la méthode « [ » rend NULL est retirée sans signal par `[.data.frame`,
# et le contrôle (2) lirait alors les noms décalés) ; (2)
# chacune de ses colonnes, toutes, compte ce nombre de lignes (règle de
# controler_lignes_donnees() : decomptes_colonnes()), y compris hors rôle ; (3)
# chaque colonne de rôle (lue sans dispatch par lire_champ(), des deux côtés)
# reprend les valeurs des lignes demandées, jugées sans dispatch (#322, point
# 2, spécification d'actuary, Q1 ; M558) : colonne de l'entrée facteur
# (a_classe(), sous-classes comprises) : (3 a), sur toutes les colonnes de
# rôle avant le (3 b), une colonne extraite facteur est bien formée
# (facteur_bien_forme(), F342 ; #357, spécification d'actuary : un code hors
# des niveaux, lu NA par libelles_facteur(), passerait le (3 b) et ferait
# lever « malformed factor » à as.character() plus loin ; toutes les colonnes
# en défaut citées, constat propre) ; (3 b) la colonne extraite est un facteur et
# ses libellés (libelles_facteur()) sont ceux des numéros dans la colonne de
# l'entrée, les niveaux n'étant pas comparés (une méthode `[` qui retire les
# niveaux inutilisés, droplevels(), reste admise ; une méthode `[` de colonne
# qui ment de façon cohérente sous les deux signes d'indice est refusée) ;
# autre colonne : identical() à la colonne de l'entrée indicée par les numéros
# (type_conforme() n'admet alors qu'un vecteur sans classe ou la classe
# exactement Date : `[` interne ou `[.Date` de base, aucune méthode de
# l'utilisateur). Les valeurs des colonnes hors rôle ne sont pas contrôlées,
# seulement leur décompte ; les contrôles (1 bis), (2) et (3) ne se font que si
# le décompte (1) est juste, le (2) que si le (1 bis) l'est, le (3) que si le
# (2) l'est. Entrée de classe exactement « data.frame » (sans méthode « [ »
# propre), cause (1 bis), (2) ou (3) : la méthode « [ » en cause est celle
# d'une colonne, le message cite la classe de chaque colonne citée (lue sans
# dispatch) et en conseille la méthode (non celle de l'entrée). Pour le (1
# bis), `[.data.frame` laisse les valeurs des colonnes suivant celle dont la
# méthode rend NULL décalées alors que les noms le sont autrement (jusqu'à se
# confondre, noms répétés) : seule la colonne de l'entrée à la première
# position écartée (nom, nombre de colonnes ou décompte de lignes de la colonne
# extraite, premiere_ecart_colonnes()) est citée avec sa classe, les suivantes
# sont signalées sans classe ni attribution : « extraction décalée à partir de
# cette colonne » si celle-ci est un élément vide (NULL) laissé par
# `[.data.frame`, sinon « autres écarts à partir de la position N+1 » ;
# toujours cette cause « colonne » sous une entrée exactement data.frame, même
# sans colonne absente au sens des noms.
controler_lignes_extraites <- function(donnees, extraites, numeros, roles, etape = "donnees") {
  if (!is.character(etape) || length(etape) != 1L || is.na(etape) || !(etape %in% names(SUJETS_LIGNES_EXTRAITES)))
    stop("controler_lignes_extraites() : 'etape' doit être une clé de SUJETS_LIGNES_EXTRAITES.", call. = FALSE)
  attendu <- length(numeros)
  # (0) forme : liste classée data.frame, lue sans dispatch (a_classe(), is.list()).
  forme <- a_classe(extraites, "data.frame") && is.list(extraites)
  # (1) décompte des lignes (noms de lignes, sans dispatch) ; (1 bis) mêmes colonnes que l'entrée (nombre lu sur la
  # liste, noms lus sans dispatch : le nombre de la liste est celui des noms et de l'entrée) ; (2) décompte de chaque colonne, toutes, selon la règle de
  # controler_lignes_donnees() ; (3) (3 a) bonne forme du facteur extrait, (3 b) identité des colonnes de rôle.
  nc <- if (forme) .row_names_info(extraites, 2L) else NA_integer_
  ecart_compte <- forme && (is.na(nc) || nc != attendu)
  exact <- identical(class(donnees), "data.frame")
  # Rien de `extraites` n'est lu (noms, longueur) hors d'une liste : unclass() d'un environnement classé
  # « data.frame » est une erreur R, le refus est le (0).
  nom_d <- noms_colonnes_lus(donnees)
  nom_c <- if (forme) noms_colonnes_lus(extraites) else character(0)
  # Cohérence de la liste lue (colonnes_lues(), F344) : aucun lapply() sur unclass(extraites) sans elle (un attribut
  # names de 7 éléments sur une liste de 1 : « 'names' attribute [7] must be the same length as the vector [1] »).
  lues <- if (forme) colonnes_lues(extraites) else NULL
  coherente <- forme && lues$coherente
  ecart_colonnes <- forme && !ecart_compte &&
    (!coherente || lues$nombre_colonnes != length(unclass(donnees)) || !identical(nom_c, nom_d))
  dec <- NULL; k <- integer(0); colonnes <- character(0); premiere <- NULL; mal_formees <- FALSE
  # Entrée exactement « data.frame » et écart de colonnes : décomptes lus pour situer la première position écartée
  # (et les éléments NULL, que `[.data.frame` laisse à la place d'une colonne retirée).
  if (exact && ecart_colonnes && coherente) {
    dec <- decomptes_colonnes(extraites)
    premiere <- premiere_ecart_colonnes(nom_c, nom_d, dec$lc, attendu,
                                        vapply(unclass(extraites), is.null, logical(1L)))
  }
  if (forme && !ecart_compte && !ecart_colonnes) {
    dec <- decomptes_colonnes(extraites)
    k <- which(is.na(dec$lc) | dec$lc != attendu)
    if (!length(k)) {
      cr <- unique(unname(roles))
      # (3 a) bonne forme du facteur extrait (facteur_bien_forme(), F342 ; #357), sur toutes les colonnes de rôle,
      # avant (3 b) : un code hors des niveaux n'a pas de libellé interprétable (libelles_facteur() le lit NA).
      for (cc in cr) {
        a <- lire_champ(extraites, cc)
        if (a_classe(lire_champ(donnees, cc), "factor") && a_classe(a, "factor") && !facteur_bien_forme(a))
          colonnes <- c(colonnes, cc)
      }
      mal_formees <- length(colonnes) > 0L
      # (3 b) identité des colonnes de rôle.
      if (!mal_formees)
        for (cc in cr) {
          a <- lire_champ(extraites, cc); b <- lire_champ(donnees, cc)
          # Facteur : libellés lus sans dispatch, comparés, non les niveaux ; autre colonne (sans classe ou Date
          # exacte, type_conforme()) : `[` interne ou de base.
          identique <- if (a_classe(b, "factor"))
                         a_classe(a, "factor") && identical(libelles_facteur(a, seq_len(longueur_lue(a))),
                                                            libelles_facteur(b, numeros))
                       else identical(a, b[numeros])
          if (!identique) colonnes <- c(colonnes, cc)
        }
    }
  }
  if (!forme || ecart_compte || ecart_colonnes || length(k) || length(colonnes)) {
    # Classe d'entrée exactement « data.frame » (sans méthode « [ » propre) et cause « colonne » (écart de
    # colonnes, décompte de colonne faux, ou identité d'une colonne de rôle) : la méthode « [ » en cause est
    # celle d'une colonne ; classes de colonnes lues sans dispatch, rangées par `cles` (positions de k, rang
    # dans `colonnes`, ou la seule première position écartée, citée avec sa classe).
    classes <- NULL; cles <- integer(0)
    if (exact) {
      if (ecart_colonnes) {
        # Une première position au-delà des colonnes de l'entrée (extraction plus longue : `[.data.frame` n'en
        # rend pas) n'a pas de colonne à citer : message de l'entrée, sans attribution.
        if (!is.null(premiere) && premiere$position <= length(nom_d)) {
          premiere$classe <- class(unclass(donnees)[[premiere$position]])
          classes <- list(premiere$classe); cles <- 1L
        } else premiere <- NULL
      } else if (length(k)) {
        entree <- unclass(donnees)
        classes <- vector("list", length(entree))
        classes[k] <- lapply(k, function(i) class(entree[[i]]))
        cles <- k
      } else if (length(colonnes)) {
        classes <- lapply(colonnes, function(cc) class(lire_champ(donnees, cc)))
        cles <- seq_along(colonnes)
      }
    }
    # Cause du refus (#369), calculée une fois ; le constat est choisi d'après elle (une seule cascade).
    cause <- if (!forme) "0" else if (ecart_compte) "1" else if (ecart_colonnes) "1 bis"
             else if (length(k)) "2" else if (mal_formees) "3 a" else "3 b"
    constat <- if (cause == "0")
      formuler("ne sont pas un data.frame (classe rendue %s, type « %s »)",
               paste(citer(class(extraites)), collapse = "/"), citer(typeof(extraites)))
    else if (cause == "1")
      formuler("comptent %s au lieu de %d",
               if (is.na(nc)) "un nombre de lignes illisible" else formuler("%d ligne(s)", nc), attendu)
    else if (cause == "1 bis")
      # Liste incohérente (#345) : le constat commun de F344 remplace tout le constat des noms, même si les noms
      # diffèrent aussi de ceux de l'entrée (une liste incohérente n'a pas de colonnes nommées comparables).
      formuler("comptent %d ligne(s) comme demandé mais n'ont pas les colonnes des données (%s)",
               nc, if (coherente) paste(colonnes_ecart_citees(nom_c, nom_d, premiere), collapse = " ; ")
                   else constat_colonnes_lues(lues))
    else if (cause == "2")
      formuler("comptent %d ligne(s) comme demandé mais leurs colonnes ne comptent pas toutes ce nombre de lignes (%s)",
               nc, paste(colonnes_decompte_citees(k, dec, classes), collapse = " ; "))
    else if (cause == "3 a")
      formuler(paste("comptent %d ligne(s) comme demandé mais leur(s) colonne(s) de rôle %s sont des facteurs mal",
                     "formés (niveaux absents ou non character, ou code qui n'est ni NA ni un integer de 1 au nombre",
                     "de niveaux)"), nc,
               if (is.null(classes)) liste_guillemets(colonnes) else colonnes_classe_citees(colonnes, classes))
    else
      formuler(paste("comptent %d ligne(s) comme demandé mais ne reprennent pas les valeurs des lignes demandées",
                     "dans la ou les colonne(s) de rôle %s"), nc,
               if (is.null(classes)) liste_guillemets(colonnes) else colonnes_classe_citees(colonnes, classes))
    refuser(etape, "donnees_mal_formees",
            if (!is.null(classes))
              formuler(paste("%s, extraites des données par la méthode « [ » de la classe data.frame,",
                             "qui applique à chaque colonne la méthode « [ » de sa classe, %s : le moteur ne corrige",
                             "pas une extraction fausse ; passer un data.frame dont les colonnes citées (classe %s)",
                             "ont une méthode « [ » qui rend exactement les lignes demandées (ou n'ont pas de",
                             "méthode « [ » propre)."),
                       texte_moteur(SUJETS_LIGNES_EXTRAITES[[etape]]), constat, classes_colonnes_citees(cles, classes))
            else
              formuler(paste("%s, extraites des données par la méthode « [ » de la classe %s,",
                             "%s : le moteur ne corrige pas une extraction fausse ; passer un data.frame dont la",
                             "méthode « [ » rend exactement les lignes demandées (ou qui n'a pas de méthode",
                             "« [ » propre)."),
                       texte_moteur(SUJETS_LIGNES_EXTRAITES[[etape]]), paste(citer(class(donnees)), collapse = "/"),
                       constat),
            list(cause = cause, classe = class(donnees), classe_rendue = class(extraites), lignes = nc,
                 attendu = attendu, colonnes = colonnes,
                 colonne = if (ecart_colonnes) setdiff(nom_d, nom_c)
                           else if (length(k)) dec$noms[k] else character(0),
                 position = k, lignes_colonne = if (length(k)) dec$lc[k] else numeric(0)))
  }
  invisible(TRUE)
}

# --- observations selon la recette (#216) --------------------------------------

# Observations des lignes retenues selon le nom de la recette, seul aiguillage
# des observations : appelé par preparer_donnees() (toutes les lignes
# conservées) et par exposition_lignes() (module validation).
#   recette     : recette validée (deduire_recette()) ;
#   lignes, numeros, roles, segmentation, p : comme construire_observations() ;
#   donnees     : lignes reçues (avant exclusions) : message du refus
#                 inventaire_sans_ligne sous les stocks, nombre de lignes reçues
#                 sous les agrégats ;
#   motifs, exclusions : requis sous `agregats` seulement (poids des cellules
#                 exclues, observations_agregats()) ; absents : erreur de
#                 programmation.
# Rend la valeur de la fonction de la recette : list(unite, observations,
# observation_des_lignes, releves), et paliers sous les lignes
# (construire_observations()).
former_observations <- function(recette, lignes, numeros, roles, segmentation, p, donnees, motifs = NULL,
                                exclusions = NULL) {
  switch(recette$recette,
    lignes_dates_completes = construire_observations(lignes, numeros, roles, segmentation, p),
    agregats = {
      if (is.null(motifs) || is.null(exclusions))
        stop("former_observations() : motifs ou exclusions absents sous les agrégats (erreur de programmation).",
             call. = FALSE)
      observations_agregats(lignes, numeros, roles, segmentation, motifs, exclusions, .row_names_info(donnees, 2L),
                            donnees)
    },
    stocks_successifs = observations_stocks(lignes, numeros, roles, segmentation, p, donnees),
    stop(sprintf("former_observations() : recette « %s » sans observations (erreur de programmation).",
                 recette$recette), call. = FALSE))
}

# --- fonction d'étape `donnees` -----------------------------------------------

# Étape `donnees` du plan : contrôle des rôles et des lignes, refus par
# défaut (motif `ligne_invalide`), exclusions déclarées, unité
# d'observation, fusion par tête, relevés et avertissements.
#   donnees, roles     : data.frame et vecteur nommé rôle -> colonne ;
#   p                  : valeurs validées de la transition, de la période
#                        (fin incluse, A.0, T4) et du délai
#                        (valeurs_parametres_donnees()) ;
#   segmentation       : sous-ensemble de c("sexe", "segment"), vide admis ;
#   exclusions         : codes de motif exclus, vide admis ;
#   recette            : recette validée (deduire_recette()) ; deux
#                        aiguillages sur son nom (ADR 0016, point 6.2) :
#                        évaluation des motifs (evaluer_motifs(),
#                        evaluer_motifs_agregats(), evaluer_motifs_stocks())
#                        et construction des observations
#                        (former_observations()), plus les avertissements
#                        propres à la recette ; squelette commun (refus par
#                        défaut, exclusions déclarées, aucune_ligne_conservee).
# Lignes de propagation (stocks successifs, amendement A1 de la
# spécification de #180, M339) : l'évaluation des motifs peut rendre
# lignes_propagation (NULL sous les autres recettes, qui restent identiques
# au bit près) ; ces lignes, sans motif, sont exclues avec les lignes des
# motifs exclus (une exclusion de ligne ne tronque jamais l'histoire d'une
# unité identifiée), n'entrent pas dans le refus par défaut et ne sont pas
# listées par motif (resultat$exclusions et resultat$lignes_exclues comptent
# les lignes qui portent le motif ; nombre_lignes_exclues les compte) ;
# relevés unites_exclues_par_propagation (avertissement si > 0) et
# lignes_exclues_par_propagation, en fin de diagnostics$releves.
# Aucun contrôle des paramètres ni des rôles (#82 ; ADR 0007, annotation du
# 17/10/2026, (c) et (d)) : construire_table() les a validés
# (controler_entrees() : valider_plan(), controler_roles()) avant toute étape.
# Rend list(parametres, resultat, diagnostics, avertissements), noms communs
# aux recettes, contenu propre à chacune ; les lignes
# conservées (resultat$lignes_conservees) sont celles de l'entrée, inchangées
# (`donnees` lui-même s'il n'y a aucune exclusion) ; sous une exclusion, elles
# sont extraites par `[` avec dispatch sur la classe de l'entrée (la méthode
# d'une sous-classe de data.frame admise, M499 (a), est respectée : attributs,
# noms de lignes et classe qu'elle rend ne sont pas modifiés) et contrôlées
# par controler_lignes_extraites() (#319 ; outil extrait par #322, point 4),
# sinon refus donnees_mal_formees du module donnees : une méthode `[` qui ne
# rend pas les lignes demandées ferait calculer, sans signal, sur d'autres
# lignes que celles de la fiche ;
# resultat$observation_des_lignes donne, pour chaque ligne conservée, le
# numéro de son observation (composante fusionnée ou contrat ; la cellule
# elle-même sous `agregats`) ; resultat$paliers, sous le rôle montant
# seulement (élément absent sinon), les paliers de montant de chaque
# observation (paliers_montant() ; ADR 0027, point 6.1).
#   sexe_table_unique : TRUE si et seulement si l'étape table_unique est au
#   plan sous la population regroupée (valeur du prédicat
#   voie_population_regroupee() du module fermeture, passée par
#   l'orchestration ; #491, ADR 0022, point 6.4, (E-3)) : le rôle sexe, hors
#   de la segmentation, y est employé par l'étape table_unique (structure par
#   sexe), ce que dit le texte de l'avertissement role_non_employe, et le
#   motif sexe_manquant n'est pas évalué (#484 ; CONDITIONS_EVALUATION_MOTIFS,
#   transmis aux trois évaluateurs) ; FALSE pour les appels directs (tests),
#   l'orchestration le passe toujours.
preparer_donnees <- function(donnees, roles, p, segmentation, exclusions, recette, sexe_table_unique = FALSE) {
  n <- .row_names_info(donnees, 2L)
  if (!n) refuser("donnees", "base_vide", formuler("La base d'observation ne contient aucune ligne."))
  ev <- switch(recette$recette,
    lignes_dates_completes = evaluer_motifs(donnees, roles, p$debut, p$fin, p$borne, segmentation,
                                            p$transition$etat_de, sexe_table_unique = isTRUE(sexe_table_unique)),
    agregats = evaluer_motifs_agregats(donnees, roles, p, sexe_table_unique = isTRUE(sexe_table_unique)),
    stocks_successifs = evaluer_motifs_stocks(donnees, roles, p, segmentation,
                                              sexe_table_unique = isTRUE(sexe_table_unique)),
    stop(sprintf("preparer_donnees() : recette « %s » sans évaluation des motifs (erreur de programmation).",
                 recette$recette), call. = FALSE))
  motifs <- ev$motifs
  nombre <- lengths(motifs)

  # Refus par défaut : toute ligne qui porte un motif non déclaré (même si
  # elle en porte aussi un déclaré).
  non_declares <- names(motifs)[nombre > 0L & !(names(motifs) %in% exclusions)]
  if (length(non_declares)) {
    lignes <- motifs[non_declares]
    premieres <- lapply(lignes, utils::head, NB_LIGNES_CITEES)
    total <- length(unique(unlist(lignes, use.names = FALSE)))
    # Orientation vers id_contrat, en fin de message (#190, § 2.5 amendé par
    # actuary-approfondi) : stocks, id_tete seul, et au moins un des motifs que
    # lève une tête à plusieurs contrats, simultanés ou successifs.
    orientation <- if (identical(recette$recette, "stocks_successifs") && !("id_contrat" %in% names(roles)) &&
                       any(c("inventaire_duplique", "evenements_multiples", "presence_apres_evenement") %in% non_declares))
      formuler(paste(" Si une tête peut avoir plusieurs contrats, simultanés ou successifs, déclarer aussi le rôle",
                     "« id_contrat » : les contrats d'une même tête sont alors suivis séparément, puis réunis (E2.4).",
                     "Exclure ces lignes écarterait les têtes à plusieurs contrats."))
    else ""
    # Orientation des têtes ou contrats à plusieurs segments (#628), à la suite,
    # une par motif présent, transition de la personne seulement.
    if (p$transition$etat_de == "tete")
      orientation <- paste0(c(orientation, texte_moteur(
        ORIENTATION_SEGMENTS_MULTIPLES[intersect(non_declares, names(ORIENTATION_SEGMENTS_MULTIPLES))])), collapse = "")
    # Décès, ou observation qui le suit, porté aussi par des lignes relues (#630).
    relues <- if ("tete_observee_apres_deces" %in% non_declares) ev$lignes_relues else integer(0)
    if (length(relues))
      orientation <- paste0(orientation, formuler(
        paste(" Pour « tete_observee_apres_deces », le décès, ou l'observation qui le suit, est porté aussi par des lignes",
              "qui ont un autre motif, ou dont le contrat en a un : %d ligne(s), premières lignes %s%s. Les exclure pour",
              "cet autre motif ne lève pas l'incohérence : corriger les données à la source, ou exclure aussi",
              "« tete_observee_apres_deces », ce qui écarte les autres lignes de ces têtes ; si la transition",
              "étudiée est le décès, celui-ci n'est alors pas compté."),
        length(relues), paste(formuler("%d", utils::head(relues, NB_LIGNES_CITEES)), collapse = ", "),
        if (length(relues) > NB_LIGNES_CITEES) " et suivantes" else ""))
    refuser("donnees", "ligne_invalide",
            formuler(paste("Lignes invalides, sans règle d'exclusion déclarée pour leur motif",
                           "(E2.7) : %s. Total : %d ligne(s) distincte(s).%s"),
                     paste(formuler("« %s » : %d ligne(s), premières lignes %s%s", non_declares,
                                    lengths(lignes),
                                    vapply(premieres, paste, character(1L), collapse = ", "),
                                    ifelse(lengths(lignes) > NB_LIGNES_CITEES, " et suivantes", "")),
                           collapse = " ; "),
                     total, orientation),
            c(list(decompte = lengths(lignes), premieres_lignes = premieres, lignes = lignes,
                   total_lignes = total),
              if (length(relues)) list(lignes_relues = relues)))
  }

  # Lignes exclues : lignes des motifs exclus et lignes de propagation (tout
  # motif de ligne présent est ici déclaré : le refus par défaut a refusé
  # sinon).
  exclues <- sort(unique(c(unlist(motifs[exclusions], use.names = FALSE), ev$lignes_propagation)))
  if (is.null(exclues)) exclues <- integer(0)
  conservees <- if (length(exclues)) donnees[-exclues, , drop = FALSE] else donnees
  numeros <- setdiff(seq_len(n), exclues)
  # Garde (#372, erreur de programmation, inatteignable par une entrée admise :
  # controler_lignes_donnees() a imposé l'accord de nrow(), des noms de lignes et
  # des colonnes) : les numéros conservés et exclus recouvrent exactement les
  # lignes reçues, une fois chacune. Le nombre de lignes est lu sur une colonne
  # de rôle, sans dispatch, non sur `n` : une lecture de `n` faussée (état
  # d'avant #354 : numeros 1:5 pour 4 lignes) fausserait la garde avec elle.
  L <- longueur_lue(lire_champ(donnees, roles[[1L]]))
  couverts <- c(numeros, exclues)
  if (!is.integer(couverts) || anyNA(couverts) || any(couverts < 1L | couverts > L) ||
      length(couverts) != L || anyDuplicated(couverts) > 0L)
    stop(paste("preparer_donnees() : numéros de lignes conservées ou exclues hors des lignes reçues, ou conservées + exclues",
               "différentes des lignes reçues (erreur de programmation)."), call. = FALSE)
  # Postcondition de l'extraction (#319) : controler_lignes_extraites().
  if (length(exclues)) controler_lignes_extraites(donnees, conservees, numeros, roles)
  if (!length(numeros))
    refuser("donnees", "aucune_ligne_conservee",
            formuler("Toutes les lignes (%d) sont écartées par les règles d'exclusion déclarées (%s).",
                     n, liste_guillemets(exclusions[lengths(motifs[exclusions]) > 0L])),
            list(lignes_exclues = length(exclues)))

  # Unité d'observation (E2.4, M46) et observations.
  ob <- former_observations(recette, conservees, numeros, roles, segmentation, p, donnees, motifs = motifs,
                            exclusions = exclusions)
  # Palier de montant non fini (E2.8 ; avis d'actuary, #626) : chaque montant
  # conservé est fini, la somme de montants simultanés peut ne pas l'être.
  # paliers_montant() reste un calcul sans refus ; les totaux sont contrôlés par
  # l'étape exposition (controler_plage_ponderation(), même motif).
  if (recette$ponderation_montants && any(!is.finite(ob$paliers$montant))) {
    hors <- unique(ob$paliers$observation[!is.finite(ob$paliers$montant)])
    refuser("donnees", "ponderation_hors_plage",
            formuler(paste("Somme des montants de contrats simultanés hors de la plage de calcul du moteur, pour %d",
                           "observation(s) ; vérifier la colonne du rôle « montant » et son unité ; la construction est",
                           "refusée."), length(hors)),
            list(grandeur = "montant", lignes = numeros[ob$observation_des_lignes %in% hors]))
  }
  unite <- ob$unite; observations <- ob$observations; releves <- ob$releves
  if (!is.null(ev$lignes_propagation))
    releves <- c(releves, list(unites_exclues_par_propagation = as.integer(ev$unites_propagation),
                               lignes_exclues_par_propagation = length(ev$lignes_propagation)))

  # Avertissements (ADR 0007, point 6.5).
  avert <- avertissements_vides()
  # Unité contrat sous une transition qui porte sur la tête : aucun id_tete
  # déclaré (construire_observations()).
  if (p$transition$etat_de == "tete" && unite == "contrat")
    avert <- avertir(avert, "donnees", "unite_contrat",
                     paste("Unité d'observation : contrat (aucun identifiant de tête déclaré) ;",
                           "une tête titulaire de plusieurs contrats est comptée plusieurs fois,",
                           "ce qui surestime l'exposition et peut compter plusieurs fois un même décès."),
                     nrow(observations))
  avert <- avertir_espaces_de_bord(avert, donnees, roles)
  # Pondération sans identifiant de tête (ADR 0027, point 6.6).
  if (recette$ponderation_montants && unite == "contrat")
    avert <- avertir(avert, "donnees", "ponderation_unite_contrat",
                     paste("Rôle « montant » sans identifiant de tête : les carrés des montants sont sommés par contrat. Si",
                           "une tête a plusieurs contrats, la variance des événements pondérés est sous-estimée. Les",
                           "intervalles sont alors trop étroits dans le régime asymptotique (aucun montant ne domine), même",
                           "sur une grande base ; hors de ce régime, la largeur de l'intervalle de Fay-Feuer peut masquer ce",
                           "défaut sans le corriger. Le plus grand montant d'une cellule est celui d'un contrat, non d'une tête."),
                     nrow(observations))
  # Lignes identiques d'une même tête, sans identifiant de contrat (ADR 0027,
  # point 6.6 ; avis d'actuary) : signalées, jamais corrigées ni écartées. Leurs
  # montants s'ajoutent ; leurs intervalles, fusionnés, ne changent aucun
  # décompte.
  if (recette$montants_par_tete && recette$montants_par_ligne) {
    repetees <- lignes_repetees(conservees, roles)
    if (any(repetees)) {
      deces <- as.character(lire_champ(conservees, roles[["cause_sortie"]])) %in% "deces"
      avert <- avertir(avert, "donnees", "ponderation_lignes_identiques",
                       sprintf(paste("Rôle « montant » sans identifiant de contrat : %d ligne(s) répètent une autre ligne de la même",
                                     "tête, identique sur toutes les colonnes de rôle, dont %d terminée(s) par un décès. Chaque ligne",
                                     "est comptée comme un contrat et son montant s'ajoute. S'il s'agit d'un même contrat saisi",
                                     "plusieurs fois, les grandeurs et les taux pondérés sont faux ; les événements, l'exposition et",
                                     "les taux non pondérés n'en dépendent pas. Vérifier ces lignes, ou déclarer le rôle « id_contrat »."),
                               sum(repetees), sum(deces[repetees])),
                       sum(repetees))
    }
  }
  # Unité non déterminée (agrégats, Q4) : texte selon le porteur de la
  # transition (avis d'actuary du 08/11/2026 sur #169, point 3).
  if (unite == "non_determinee")
    avert <- avertir(avert, "donnees", "unite_agregat",
                     UNITE_AGREGAT[[p$transition$etat_de]], nrow(observations))
  # Texte selon la recette (aiguillage admis dans ce module, ADR 0016,
  # point 4.4) : sous `agregats`, les cellules de même clé sont sommées sur
  # les modalités du rôle (texte visé par actuary). Variante (E-3) du rôle
  # sexe sous la population regroupée (#491 ; ADR 0022, point 6.4 ; texte à
  # viser par actuary) : l'avertissement reste émis, seul son texte change.
  for (s in setdiff(intersect(ROLES_SEGMENTATION, names(roles)), segmentation)) {
    employe <- identical(s, "sexe") && isTRUE(sexe_table_unique)
    avert <- avertir(avert, "donnees", "role_non_employe",
                     switch(recette$recette,
                       agregats = sprintf(paste("Rôle « %s » déclaré, non employé par la segmentation du plan :",
                                                "contrôlé (motifs, clé des cellules), puis cellules de même clé",
                                                "sommées sur ses modalités à l'étape exposition%s."), s,
                                          if (employe) " ; employé par l'étape table_unique (structure par sexe)" else ""),
                       if (employe)
                         sprintf(paste("Rôle « %s » déclaré, non employé par la segmentation du plan : contrôlé, et",
                                       "employé par l'étape table_unique (structure par sexe)."), s)
                       else
                         sprintf("Rôle « %s » déclaré, non employé par la segmentation du plan (contrôlé seulement).", s)),
                     1)
  }
  # Règle d'exclusion sans objet (#404 ; spécification d'actuary-approfondi,
  # commentaire 7406006123, § 3) : une par règle déclarée dont le motif n'est
  # pas évalué dans la configuration (CONDITIONS_EVALUATION_MOTIFS), dans
  # l'ordre des exclusions ; le plan reste valide (aucun refus), l'absence
  # d'effet est rendue visible.
  sans_objet <- motifs_non_evalues(exclusions, roles, segmentation, p$transition$etat_de, isTRUE(sexe_table_unique),
                                   recette$recette)
  for (x in names(sans_objet))
    avert <- avertir(avert, "donnees", "exclusion_motif_non_evalue",
                     formuler(paste("Règle d'exclusion « %s » sans objet dans cette configuration, la règle",
                                    "n'écarte aucune ligne : motif non évalué, %s."),
                              citer(x), sans_objet[[x]]),
                     1)
  for (x in exclusions[lengths(motifs[exclusions]) > 0L])
    avert <- avertir(avert, "donnees", "exclusion",
                     sprintf("Exclusion déclarée « %s » : %d ligne(s) écartée(s).", x, length(motifs[[x]])),
                     length(motifs[[x]]))
  # Exclusion sur le montant (ADR 0027, point 4.5) : lignes distinctes exclues
  # sous un motif de MOTIFS_MONTANT, et parmi elles celles de cause `deces`,
  # face aux mêmes nombres sur toutes les lignes reçues.
  sur_montant <- unique(unlist(motifs[intersect(exclusions, MOTIFS_MONTANT)], use.names = FALSE))
  if (length(sur_montant)) {
    deces <- as.character(lire_champ(donnees, roles[["cause_sortie"]])) %in% "deces"
    avert <- avertir(avert, "donnees", "exclusion_montant",
                     sprintf(paste("Exclusion sur le montant : %d ligne(s) sur %d, dont %d terminée(s) par un décès sur %d. Si les",
                                   "montants invalides sont plus fréquents parmi les contrats dont l'assuré est décédé, les taux",
                                   "pondérés et non pondérés sont sous-estimés ; l'étape importance_exclusions, refusée sous le",
                                   "rôle montant, ne le mesure pas."),
                             length(sur_montant), n, sum(deces[sur_montant]), sum(deces)),
                     length(sur_montant))
  }
  # Têtes ou contrats à plusieurs segments exclus (#628), transition de la
  # personne seulement : un avertissement par motif exclu avec au moins une
  # ligne ; lignes du motif et parmi elles celles de cause `deces`, face aux
  # mêmes nombres sur toutes les lignes reçues.
  if (p$transition$etat_de == "tete")
    for (x in intersect(exclusions[lengths(motifs[exclusions]) > 0L], names(EXCLUSION_SEGMENTS_MULTIPLES))) {
      deces <- as.character(lire_champ(donnees, roles[["cause_sortie"]])) %in% "deces"
      sujet <- if (x == "unite_segment_incoherent" && "id_contrat" %in% names(roles)) "contrats" else "têtes"
      avert <- avertir(avert, "donnees", "exclusion_segments_multiples",
                       sprintf(EXCLUSION_SEGMENTS_MULTIPLES[[x]], sujet, length(motifs[[x]]), n,
                               sum(deces[motifs[[x]]]), sum(deces)),
                       length(motifs[[x]]))
    }
  # Propagation d'une exclusion de ligne (amendement A1, § 7.5), juste après
  # les avertissements `exclusion` (texte du mainteneur et d'actuary).
  if (!is.null(ev$lignes_propagation) && releves$unites_exclues_par_propagation > 0L)
    avert <- avertir(avert, "donnees", "unites_exclues_par_propagation",
                     sprintf(if (is.null(releves[["tetes"]]))
                               paste("Relevé : %d unité(s) écartée(s) par propagation d'une exclusion de ligne (%d ligne(s) sans motif,",
                                     "écartée(s) avec la ligne exclue de leur unité, pour ne pas tronquer son histoire).")
                             else
                               paste("Relevé : %d contrat(s) écarté(s) par propagation d'une exclusion de ligne (%d ligne(s) sans motif,",
                                     "écartée(s) avec la ligne exclue de leur contrat, pour ne pas tronquer son histoire)."),
                             releves$unites_exclues_par_propagation, releves$lignes_exclues_par_propagation),
                     releves$unites_exclues_par_propagation)
  # Décès exclu sans date utilisable (#630 ; M1217).
  if (recette$recette %in% c("lignes_dates_completes", "stocks_successifs"))
    avert <- avertir_deces_sans_date(avert, donnees, roles, numeros)
  avert <- switch(recette$recette,
    lignes_dates_completes = avertir_periode_apres_donnees(avertir_releves_lignes(avert, releves, unite), conservees,
                                                           roles, p),
    agregats = avertir_releves_agregats(avert, releves),
    stocks_successifs = avertir_releves_stocks(avert, releves))

  nature <- switch(recette$recette,
    lignes_dates_completes = rep(c("ligne", "tete"), c(length(MOTIFS_LIGNES), length(MOTIFS_TETE))),
    agregats = rep("ligne", length(motifs)),
    stocks_successifs = rep(c("ligne", "unite", "tete"),
                            c(length(MOTIFS_LIGNES_STOCKS), length(MOTIFS_UNITE_STOCKS), length(MOTIFS_TETE))))
  list(
    parametres = list(transition = p$transition$code, unite_observation = unite,
                      segmentation = segmentation, exclusions = exclusions,
                      fin_effective = structure(p$borne - 1, class = "Date")),
    resultat = c(list(lignes_conservees = conservees, numeros_conserves = numeros,
                      exclusions = data.frame(motif = exclusions,
                                              nombre = unname(lengths(motifs[exclusions])),
                                              stringsAsFactors = FALSE),
                      lignes_exclues = motifs[exclusions],
                      nombre_lignes_exclues = length(exclues),
                      unite_observation = unite, observations = observations,
                      observation_des_lignes = ob$observation_des_lignes),
                 if (recette$ponderation_montants) list(paliers = ob$paliers)),
    diagnostics = list(motifs = data.frame(motif = names(motifs),
                                           nature = nature,
                                           nombre = unname(nombre),
                                           exclu = names(motifs) %in% exclusions,
                                           stringsAsFactors = FALSE),
                       lignes_porteuses = length(unique(unlist(motifs, use.names = FALSE))),
                       releves = releves),
    avertissements = avert
  )
}

# Textes de l'avertissement unite_agregat (agrégats, Q4), par porteur de la
# transition (TRANSITIONS$etat_de) ; textes visés par actuary (avis du
# 08/11/2026 sur #169, point 3) ; fin révisée par #361 (décision du
# mainteneur D-b (a) du 25/11/2026, avis d'actuary-approfondi).
UNITE_AGREGAT <- c(
  tete = paste("Unité d'observation : non déterminée (agrégats : rien n'indique si les effectifs comptent des",
               "têtes ou des contrats) ; si l'agrégat compte des contrats, une tête titulaire de plusieurs",
               "contrats est comptée plusieurs fois, ce qui surestime l'exposition et peut compter plusieurs fois",
               "un même décès ; les intervalles et les tests supposent des unités indépendantes : en cas de",
               "dépendance positive, ils sont faussés, dans un sens propre à chaque grandeur (colonne statut des",
               "résultats ; à attendus grands, résultat asymptotique, intervalles de confiance trop étroits et tests",
               "fondés sur la loi de Poisson anti-conservateurs)."),
  contrat = paste("Unité d'observation : non déterminée (agrégats : rien n'indique si les effectifs comptent des",
                  "contrats ou des têtes) ; la transition porte sur le contrat, des effectifs comptés en têtes ne",
                  "lui conviennent pas ; les intervalles et les tests supposent des unités indépendantes : en cas",
                  "de dépendance positive entre contrats d'une même tête, ils sont faussés, dans un sens propre à",
                  "chaque grandeur (colonne statut des résultats ; à attendus grands, résultat asymptotique,",
                  "intervalles de confiance trop étroits et tests fondés sur la loi de Poisson anti-conservateurs)."))

# Têtes ou contrats à plusieurs segments, transition de la personne (#628 ;
# textes d'actuary et de regulatory, B73), par motif : la voie sans exclusion
# n'est pas la même (un identifiant par couple tête et segment est refusé quand
# le segment change d'un inventaire à l'autre). Avertissement
# exclusion_segments_multiples (gabarits : têtes ou contrats, lignes exclues,
# lignes reçues, puis les mêmes de cause `deces`), et complément du refus
# ligne_invalide.
EXCLUSION_SEGMENTS_MULTIPLES <- c(
  tete_segment_incoherent = paste(
    "Exclusion de %s à segments différents : %d ligne(s) sur %d, dont %d porte(nt) un décès sur %d. Si le segment",
    "est une caractéristique du contrat (produit, réseau) et non de la personne, cette exclusion biaise les taux : elle",
    "écarte de préférence des personnes observées assez longtemps pour avoir plusieurs segments, effet qui surestime la",
    "mortalité ; un effet de composition, de sens inconnu, peut s'y ajouter. Ce biais n'est pas mesuré, ni par cette étape",
    "ni par l'étape importance_exclusions. Voie sans cette exclusion : former avant l'outil un identifiant de tête par",
    "couple tête et segment (documentation, section de l'unité d'observation)."),
  unite_segment_incoherent = paste(
    "Exclusion de %s à segments différents d'un inventaire à l'autre : %d ligne(s) sur %d, dont %d porte(nt) un décès",
    "sur %d. Si le segment a changé pendant l'observation, cette exclusion biaise les taux : elle écarte de préférence des",
    "personnes observées assez longtemps pour changer de segment, effet qui surestime la mortalité ; un effet de",
    "composition, de sens inconnu, peut s'y ajouter. Ce biais n'est pas mesuré, ni par cette étape ni par l'étape",
    "importance_exclusions. Voie sans cette exclusion : renoncer à cette segmentation (documentation, section de l'unité",
    "d'observation)."))
ORIENTATION_SEGMENTS_MULTIPLES <- c(
  tete_segment_incoherent = paste(
    " Si le segment est une caractéristique du contrat (produit, réseau) et non de la personne, exclure ces lignes biaise la",
    "table : l'effet de survie surestime la mortalité, et un effet de composition, de sens inconnu, peut s'y ajouter. Former avant",
    "l'outil un identifiant de tête par couple tête et segment et consigner ce recodage dans le rapport sur le nettoyage des données,",
    "établi hors de l'outil, ou renoncer à cette segmentation (documentation, section de l'unité d'observation)."),
  unite_segment_incoherent = paste(
    " Si le segment a changé pendant l'observation, exclure ces lignes biaise la table : l'effet de survie surestime la",
    "mortalité, et un effet de composition, de sens inconnu, peut s'y ajouter. Renoncer à cette segmentation (documentation, section",
    "de l'unité d'observation)."))

# Avertissements des relevés de la recette `agregats` (§ 2 et § 6.3), sur les
# cellules conservées, quand les deux expositions sont déclarées : E^i < E^c,
# E^i - E^c > D, au-delà de la tolérance relative TOLERANCE_RELEVES_AGREGATS
# (#195). Relevés non bloquants, jamais un refus. Rend `avert` augmenté.
avertir_releves_agregats <- function(avert, releves) {
  tol <- sprintf("%g", TOLERANCE_RELEVES_AGREGATS)  # le texte suit la constante
  k <- releves$exposition_initiale_inferieure_centrale
  if (!is.na(k) && k > 0L)
    avert <- avertir(avert, "donnees", "exposition_initiale_inferieure_centrale",
                     sprintf(paste("Relevé : %d cellule(s) dont l'exposition initiale déclarée est inférieure à",
                                   "l'exposition centrale déclarée, au-delà d'une tolérance d'arrondi de %s fois la plus",
                                   "grande des deux expositions déclarées de la cellule (définition « cellule » :",
                                   "0 <= E^i - E^c <= D)."), k, tol),
                     k)
  k <- releves$complement_superieur_aux_evenements
  if (!is.na(k) && k > 0L)
    avert <- avertir(avert, "donnees", "complement_superieur_aux_evenements",
                     sprintf(paste("Relevé : %d cellule(s) dont l'écart entre exposition initiale et exposition",
                                   "centrale déclarées dépasse le nombre d'événements, au-delà d'une tolérance d'arrondi de",
                                   "%s fois la plus grande des deux expositions déclarées de la cellule (définition",
                                   "« cellule » : 0 <= E^i - E^c <= D)."), k, tol),
                     k)
  avert
}

# Avertissements des relevés de la recette `stocks_successifs` (#180, § 7.5),
# après celui de la propagation : unités vues pour la première fois à un
# inventaire postérieur au premier (classe E) ; unités dont la seule ligne
# est un événement hors de ]t_1, t_M] (classe HF) ; têtes dont un contrat
# porte un événement postérieur au premier décès de la tête, survenu après la
# fin effective (relevé présent sous deux identifiants, toute transition ;
# E2.4, M48 (a) ; #190). Le relevé des unités entrées et sorties entre deux
# inventaires (classe ES), dont le traitement dépend de l'hypothèse d'entrée,
# est averti par l'étape exposition (fenetres_stocks_successifs()). Relevés
# non bloquants. Les textes nomment des contrats si une réunion par tête reste à faire (deux identifiants,
# transition de la personne : relevé `tetes` présent, observations_stocks(),
# lu sans correspondance partielle), des unités sinon. Rend `avert` augmenté.
avertir_releves_stocks <- function(avert, releves) {
  contrats <- !is.null(releves[["tetes"]])  # [[ : `$` lirait tetes_multi_contrats
  if (releves$entrees > 0L)
    avert <- avertir(avert, "donnees", "entrees_entre_inventaires",
                     sprintf(paste("Relevé : %d", if (contrats) "contrat(s) vu(s)" else "unité(s) vue(s)",
                                   "pour la première fois à un inventaire postérieur au premier (entrée",
                                   "entre deux inventaires, instant d'entrée inconnu : fixé par l'hypothèse",
                                   "d'entrée de l'étape exposition)."), releves$entrees),
                     releves$entrees)
  if (releves$hors_fenetre > 0L)
    avert <- avertir(avert, "donnees", "evenements_hors_fenetre",
                     sprintf(paste("Relevé : %d", if (contrats) "contrat(s)" else "unité(s)",
                                   "sans ligne d'inventaire dont l'événement est daté au plus",
                                   "tard du premier inventaire ou après le dernier (hors de la période",
                                   "d'observation, sans exposition ni événement compté)."), releves$hors_fenetre),
                     releves$hors_fenetre)
  k <- releves$observations_apres_deces_hors_periode
  if (!is.null(k) && k > 0L)
    avert <- avertir(avert, "donnees", "observations_apres_deces_hors_periode",
                     sprintf(paste("Relevé : %d tête(s) dont un contrat porte un événement daté après le premier décès de la",
                                   "tête, survenu après la fin effective de la période (sans effet sur l'exposition ni sur",
                                   "les événements comptés ; contrôle par identifiant de tête ; non refusé, E2.4, lecture B)."), k),
                     k)
  avert
}

# Avertissement deces_sans_date_utilisable (#630 ; M1217 ; spécification de
# B74, § 3.3), en têtes : une ligne reçue déclare le décès sans date de sortie,
# ou avec une date antérieure à l'entrée (rôle date_entree déclaré), aucune ligne
# reçue de la tête ne porte un décès daté, et au moins une est conservée
# (`numeros`) : la tête reste observée comme si elle vivait. Sans rôle id_tete,
# sans objet. Une cause manquante ou hors modalités ne déclare pas un décès.
# Aucun relevé, aucune colonne. Rend `avert`, augmenté ou non.
avertir_deces_sans_date <- function(avert, donnees, roles, numeros) {
  id_t <- lire_sans_vide(donnees, roles, "id_tete")
  if (is.null(id_t)) return(avert)
  deces <- which(as.character(lire_champ(donnees, roles[["cause_sortie"]])) == "deces" & !is.na(id_t))
  sor <- as.numeric(unclass(lire_champ(donnees, roles[["date_sortie"]])))[deces]
  sans_date <- is.na(sor)
  if ("date_entree" %in% names(roles)) {
    ent <- as.numeric(unclass(lire_champ(donnees, roles[["date_entree"]])))[deces]
    sans_date <- sans_date | (!is.na(ent) & sor < ent)
  }
  if (!any(sans_date)) return(avert)
  tetes <- setdiff(intersect(id_t[deces[sans_date]], id_t[numeros]), id_t[deces[!sans_date]])
  if (!length(tetes)) return(avert)
  lignes <- deces[sans_date & id_t[deces] %in% tetes]
  avertir(avert, "donnees", "deces_sans_date_utilisable",
          sprintf(paste("Relevé : %d tête(s) dont une ligne écartée déclare le décès sans date utilisable (date de sortie",
                        "absente, ou antérieure à la date d'entrée), et dont d'autres lignes sont conservées ; premières",
                        "lignes en cause : %s%s. La date du décès n'étant pas connue, ces autres lignes comptent comme si",
                        "la personne vivait : l'exposition peut être trop longue et, si la transition étudiée est le",
                        "décès, celui-ci n'est pas compté. Les taux peuvent donc être sous-estimés. Rechercher la date",
                        "du décès à la source."),
                  length(tetes), paste(utils::head(lignes, NB_LIGNES_CITEES), collapse = ", "),
                  if (length(lignes) > NB_LIGNES_CITEES) " et suivantes" else ""),
          length(tetes))
}

# Avertissements des relevés de la recette `lignes_dates_completes` (fusion
# par tête, fenêtres vides, observations après décès hors période),
# extraits de preparer_donnees() à résultats identiques. Rend `avert` augmenté.
avertir_releves_lignes <- function(avert, releves, unite) {
  libelles <- c(chevauchements = "contrat(s) chevauchant le précédent d'une même tête",
                disjoints = "intervalle(s) disjoint(s) du précédent d'une même tête (trou non exposé)",
                ecarts_un_jour = paste("écart(s) d'un jour entre contrats d'une même tête (date de fin",
                                       "inclusive probable ; non comblé)"),
                fenetres_vides = "observation(s) sans intersection avec la période d'observation",
                observations_apres_deces_hors_periode = paste(
                  "tête(s) dont un contrat est observé après le premier décès de la tête, survenu",
                  "après la fin effective de la période (contrôle par identifiant de tête ;",
                  "non refusé, E2.4, lecture B)"))
  # Relevés de fusion : avertis quand l'unité est la tête (ils décrivent la
  # fusion) ; pour l'unité contrat, restitués dans les diagnostics seulement.
  # Fenêtres vides et observations après décès hors période : avertis dans
  # toutes les unités.
  for (r in names(libelles))
    if (!is.na(releves[[r]]) && releves[[r]] > 0L &&
        (unite == "tete" || r %in% c("fenetres_vides", "observations_apres_deces_hors_periode")))
      avert <- avertir(avert, "donnees", r, sprintf("Relevé : %d %s.", releves[[r]], libelles[[r]]),
                       releves[[r]])
  avert
}

# Seuil de l'avertissement periode_depasse_derniere_date (#620 ; M1174) :
# inverse de la probabilité, calculée approximativement, qu'aucune sortie ne
# soit connue entre la dernière date connue et la fin effective ; l'avertissement
# est émis au-delà, strictement (moins d'une chance sur 100). Convention
# déclarée, sans source : ni un niveau de test exact, ni un paramètre du plan.
SEUIL_ABSENCE_SORTIES <- 100

# Avertissements d'une période que les dates connues n'attestent pas, en tout
# (#212 ; M1161) ou en partie (#620 ; M1174) ; l'un ou l'autre, jamais les deux.
#
# periode_apres_derniere_date (#212), recette `lignes_dates_completes`, après
# ceux des relevés : la plus grande des dates connues des lignes conservées
# (toutes les dates d'entrée ; les dates de sortie des lignes dont la cause
# n'est pas `en_cours`) est strictement antérieure au début de la période, et
# au moins une ligne conservée est `en_cours`. Toute l'exposition vient alors
# de lignes en cours, qu'aucune de ces dates n'atteste présentes dans la
# période. La date_sortie d'une ligne `en_cours` n'est pas une date connue : le
# calcul ne la lit pas non plus (construire_observations()). Critère sur les
# lignes, non sur les observations fusionnées, qui perdent des dates internes :
# il ne dépend pas de l'unité. Sans ligne en cours, aucun avertissement :
# l'étape exposition refuse (periode_sans_exposition). Avertissement seul,
# jamais un refus ; rien n'est inscrit aux relevés.
#
# periode_depasse_derniere_date (#620), même recette, mêmes dates connues, même
# nature (avertissement seul, aucun relevé) : la dernière date connue L est dans
# la période, mais précède la fin effective F de g jours, et l'absence de toute
# sortie pendant ces g jours est improbable au rythme des sorties connues :
# (1 + e2 / e1)^n > SEUIL_ABSENCE_SORTIES, avec
#   e1 : jours exposés des lignes de W à L inclus, W étant la plus petite du
#        début de la période et de la première date de sortie connue (une base
#        extraite peu après le début garde ainsi ses sorties antérieures) ;
#   e2 : g jours pour chaque ligne en cours ;
#   n  : nombre de dates de sortie distinctes (et non de sorties : les contrats
#        d'une tête, ou une vague de résiliations, sortent le même jour).
# Sous un taux de sortie constant et à n donné, (e1 / (e1 + e2))^n est la
# probabilité que toutes les sorties tombent dans la part e1 de l'exposition ;
# calcul approché (taux constant, expositions traitées comme fixes, dates
# distinctes). Écrit sans logarithme : exact à l'égalité du cas de bord testé ;
# un débordement donne Inf, donc l'avertissement. Sans sortie connue (n = 0) ou
# sans ligne en cours (e2 = 0), le premier membre vaut 1 : silence. Une date
# connue entre F et la fin de la période atteste celle-ci : silence. Le texte
# cite la part de g jours dans l'exposition des lignes depuis le début de la
# période, avant toute fusion par tête.
#   lignes : lignes conservées (colonnes de l'entrée), au moins une ;
#   roles  : vecteur nommé rôle -> colonne ;
#   p      : valeurs_parametres_donnees() (debut, borne).
# Rend `avert`, augmenté s'il y a lieu.
avertir_periode_apres_donnees <- function(avert, lignes, roles, p) {
  en_cours <- as.character(lire_champ(lignes, roles[["cause_sortie"]])) == "en_cours"
  entree <- as.numeric(unclass(lire_champ(lignes, roles[["date_entree"]])))
  sortie <- as.numeric(unclass(lire_champ(lignes, roles[["date_sortie"]])))
  derniere <- max(entree, sortie[!en_cours])
  fin_eff <- p$borne - 1
  if (derniere >= fin_eff || !any(en_cours)) return(avert)
  if (derniere < p$debut)
    return(avertir(avert, "donnees", "periode_apres_derniere_date",
                   sprintf(paste("Période d'observation postérieure à toutes les dates connues : la dernière date d'entrée des",
                                 "lignes conservées, ou de sortie de celles qui ne sont pas en cours (%s), précède le début de la",
                                 "période (%s) ; toute l'exposition vient de %d ligne(s) en cours, censurée(s) à la fin effective",
                                 "(%s), sans qu'aucune de ces dates n'atteste une présence dans la période. Vérifier la période",
                                 "déclarée et la date d'extraction de la base."),
                           date_iso(derniere), date_iso(p$debut), sum(en_cours), date_iso(fin_eff)),
                   sum(en_cours)))
  # Jours exposés des lignes de `origine` à la dernière date connue incluse.
  sortie[en_cours] <- Inf
  jours <- function(origine) sum(pmax(pmin(sortie, derniere + 1) - pmax(entree, origine), 0))
  sorties <- unique(sortie[!en_cours])
  origine <- min(p$debut, sorties)
  n <- length(sorties)
  e1 <- jours(origine)
  e2 <- (fin_eff - derniere) * sum(en_cours)
  if (!((1 + e2 / e1)^n > SEUIL_ABSENCE_SORTIES)) return(avert)
  avertir(avert, "donnees", "periode_depasse_derniere_date",
          sprintf(paste("Période d'observation prolongée au-delà des dates connues : la dernière date d'entrée des lignes",
                        "conservées, ou de sortie de celles qui ne sont pas en cours (%s), précède de %.0f jour(s) la fin",
                        "effective (%s). Ces jours comptent %s %% de l'exposition des lignes, portée par %d ligne(s) en",
                        "cours, sans aucune sortie. Au rythme des %d date(s) de sortie distincte(s) connue(s) depuis le %s,",
                        "la probabilité d'une telle absence est inférieure à %g %% (calcul approché, sous un taux de sortie",
                        "constant ; seuil conventionnel). Si la base a été extraite avant la fin effective, l'exposition est",
                        "surestimée et les taux sont sous-estimés. Vérifier la période et le délai de déclaration déclarés,",
                        "et la date d'extraction de la base."),
                  date_iso(derniere), fin_eff - derniere, date_iso(fin_eff),
                  formatC(100 * e2 / (jours(p$debut) + e2), format = "f", digits = 1, decimal.mark = ","),
                  sum(en_cours), n, date_iso(origine), 100 / SEUIL_ABSENCE_SORTIES),
          sum(en_cours))
}

# --- observations de l'unité d'observation (E2.4, M46) ------------------------

# Ligne qui porte le sexe de chaque tête ou unité ((E-1) d'actuary, #484 ;
# ADR 0022, point 6.4 ; E2.7) : la première de ses lignes, dans l'ordre des
# lignes, dont le sexe est une modalité valide (MODALITES_SEXE) ; deux
# modalités valides distinctes dans un groupe sont une erreur de
# programmation (motifs de tête ou d'unité non appliqués) ; NA si
# aucune ne l'est, l'appelant gardant alors la ligne qu'il prenait (sexe
# reçu tel quel ; NA : sexe non renseigné). Le sexe d'une tête dont certaines
# lignes portent une modalité et d'autres aucune est donc cette modalité,
# pour chacune de ses composantes fusionnées, jamais celui de la première
# ligne ; deux modalités valides différentes ont été refusées ou exclues avant
# (tete_sexe_incoherent, unite_sexe_incoherent). Hors de la voie B de la
# table unique, une tête mi-renseignée n'atteint la fusion que dans le
# contrefactuel de l'étape importance_exclusions (lignes sans exclusions),
# où la colonne sexe n'est lue que si le sexe est une clé des cellules, les
# lignes sans sexe étant alors non calculables (CLES_MOTIFS_IMPORTANCE).
#   groupe : tête ou unité de chaque ligne (entiers 1..G, rang de première
#            apparition) ;
#   sexe   : colonne du rôle sexe (chaîne ou facteur), mêmes lignes.
# Rend un entier de longueur G : numéro de ligne, ou NA.
ligne_sexe_unites <- function(groupe, sexe) {
  k <- which(as.character(sexe) %in% MODALITES_SEXE)
  if (length(groupes_heterogenes(groupe[k], as.character(sexe)[k])))
    stop(paste("ligne_sexe_unites() : t\u00eate ou unit\u00e9 \u00e0 deux modalit\u00e9s de sexe valides distinctes (erreur de",
               "programmation : tete_sexe_incoherent ou unite_sexe_incoherent non appliqu\u00e9)."), call. = FALSE)
  k <- k[!duplicated(groupe[k])]
  r <- rep(NA_integer_, max(0L, groupe))
  r[groupe[k]] <- k
  r
}

# Paliers de montant de chaque observation (E2.8 ; ADR 0027, points 6.1 et
# 6.2) : fonction pure, une valeur par ligne conservée.
#   observation : rang de l'observation de la ligne (entiers 1..G, chacun
#                 présent) ;
#   debut, fin  : date d'entrée et fin d'observation (jours ; +Inf si ouverte),
#                 debut <= fin ;
#   montant     : montant de la ligne (integer ou double).
# Les bornes des paliers d'une observation sont les dates d'entrée et de fin
# distinctes de ses lignes ; un palier va d'une borne à la suivante ; deux
# paliers voisins de même montant ne sont pas réunis (leur nombre n'est pas un
# nombre de changements de montant). Le montant d'un palier est la somme
# directe des montants des lignes en vigueur, dans l'ordre des lignes, jamais
# une différence de sommes cumulées ; montants convertis en double avant toute
# somme (une somme d'integer déborderait). Une ligne de durée nulle n'entre
# dans aucun palier de durée positive ; une observation de durée nulle a un
# seul palier, de durée nulle, somme des montants de ses lignes. Les lignes
# d'une observation se recouvrent ou se touchent (fusionner_intervalles()) :
# ses paliers recouvrent exactement son intervalle, sinon erreur de
# programmation. Le dernier palier d'une observation close par un décès porte
# le montant au décès (point 6.5). Coût : une addition par couple (ligne,
# palier recouvert), soit au plus deux fois le carré du nombre de lignes d'une
# même observation ; couples formés par blocs de lignes d'environ `bloc`
# couples, ce qui borne la mémoire (point 11.5) : la somme partielle de chaque
# palier est reprise en tête du bloc suivant, les additions se font donc dans
# le même ordre quel que soit le découpage (sommes identiques au bit). Rend
# data.frame(observation (integer), debut, fin (Date ; fin NA si ouvert),
# montant (double)), trié par (observation, debut).
COUPLES_BLOC_PALIERS <- 4e6
paliers_montant <- function(observation, debut, fin, montant, bloc = COUPLES_BLOC_PALIERS) {
  montant <- as.double(montant)
  n <- length(montant)
  # Bornes distinctes, par observation puis par date ; rang de borne de chaque
  # début et de chaque fin de ligne.
  obs <- c(observation, observation); jour <- c(debut, fin)
  o <- order(obs, jour, method = "radix")
  obs <- obs[o]; jour <- jour[o]
  nouvelle <- if (n) c(TRUE, obs[-1L] != obs[-2L * n] | jour[-1L] != jour[-2L * n]) else logical(0)
  rang <- integer(2L * n); rang[o] <- cumsum(nouvelle)
  obs <- obs[nouvelle]; jour <- jour[nouvelle]
  de <- rang[seq_len(n)]; a <- rang[n + seq_len(n)]
  # Un palier commence à toute borne qui n'est pas la dernière de son
  # observation, ou qui en est la seule (durée nulle).
  derniere <- !duplicated(obs, fromLast = TRUE)
  seule <- derniere & !duplicated(obs)
  debute <- which(!derniere | seule)
  numero <- cumsum(!derniere | seule)
  # Couples (ligne, palier recouvert), dans l'ordre des lignes, par blocs : une
  # ligne recouvre des bornes consécutives de son observation, sans la
  # dernière, donc des débuts de palier.
  recouverts <- a - de
  recouverts[seule[de]] <- 1L
  avant <- cumsum(as.double(recouverts)) - recouverts
  somme <- numeric(length(debute)); couvert <- logical(length(debute))
  for (i in split(seq_len(n), avant %/% bloc)) {
    palier <- numero[sequence(recouverts[i], from = de[i])]
    vus <- sort(unique(palier))
    s <- rowsum(c(somme[vus], rep.int(montant[i], recouverts[i])), c(vus, palier), reorder = TRUE)
    somme[vus] <- s[, 1L]; couvert[vus] <- TRUE
  }
  if (!all(couvert))
    stop("paliers_montant() : lignes qui ne recouvrent pas leur observation (erreur de programmation).", call. = FALSE)
  as_date <- function(j) { j[!is.finite(j)] <- NA; structure(as.double(j), class = "Date") }
  data.frame(observation = as.integer(obs[debute]), debut = as_date(jour[debute]),
             fin = as_date(jour[ifelse(seule[debute], debute, debute + 1L)]), montant = unname(somme))
}

# Lignes de `lignes` identiques à une ligne antérieure sur toutes les colonnes
# des rôles déclarés `roles` (vecteur nommé rôle -> colonne) : logical, une
# valeur par ligne, la première occurrence non comptée. Même résultat que
# duplicated() sur ces colonnes, sans passage par du texte : chaque colonne est
# ramenée au rang de première apparition de ses valeurs (égalité de match() :
# au bit pour les doubles finis non nuls, NA égal à NA), puis les lignes
# voisines du tri stable de ces rangs sont comparées.
lignes_repetees <- function(lignes, roles) {
  n <- .row_names_info(lignes, 2L)
  if (n < 2L) return(logical(n))
  cles <- lapply(unname(roles), function(k) {
    x <- lire_champ(lignes, k)
    if (is.factor(x)) x <- as.character(x)
    x <- as.vector(unclass(x))
    match(x, unique(x))
  })
  o <- do.call(order, c(cles, list(method = "radix")))
  x <- logical(n)
  x[o[-1L]] <- Reduce(`&`, lapply(cles, function(k) k[o[-1L]] == k[o[-n]]))
  x
}

# Observations de l'unité d'observation sur des lignes déjà retenues : unité
# (tête si la transition porte sur la tête et que id_tete est déclaré, sinon
# contrat), fusion par tête, relevés. Extraite de preparer_donnees() à
# résultats identiques (#69) ; l'étape importance_exclusions la rappelle sur
# le contrefactuel sans exclusions (une seule implémentation de la fusion).
#   lignes        : data.frame des lignes retenues (colonnes de l'entrée) ;
#   numeros       : numéros de ces lignes dans l'entrée (1-based, croissants) ;
#   roles         : vecteur nommé rôle -> colonne ;
#   segmentation  : sous-ensemble de c("sexe", "segment"), vide admis ;
#   p             : valeurs_parametres_donnees() (transition, debut, borne).
# Rend list(unite, observations, observation_des_lignes, releves, paliers) :
# champs unite_observation, observations, observation_des_lignes et paliers du
# résultat de preparer_donnees() ; releves, ses diagnostics$releves. paliers :
# paliers_montant() sur la colonne du rôle montant, NULL sans ce rôle.
construire_observations <- function(lignes, numeros, roles, segmentation, p) {
  col <- function(role) if (role %in% names(roles)) lire_champ(lignes, roles[[role]]) else NULL
  ent <- as.numeric(unclass(col("date_entree"))); sor <- as.numeric(unclass(col("date_sortie")))
  cause <- as.character(col("cause_sortie"))
  fin <- sor; fin[cause == "en_cours"] <- Inf
  id_t <- col("id_tete")
  unite <- if (p$transition$etat_de == "tete" && !is.null(id_t)) "tete" else "contrat"
  releves <- list(tetes = NA_integer_, tetes_multi_contrats = NA_integer_,
                  chevauchements = NA_integer_, contiguites = NA_integer_,
                  disjoints = NA_integer_, ecarts_un_jour = NA_integer_)
  fusion <- NULL
  hors_periode <- NA_integer_
  if (!is.null(id_t)) {
    g <- match(id_t, unique(id_t))
    fusion <- fusionner_intervalles(g, ent, fin)
    tab <- tabulate(g, nbins = max(0L, g))  # nbins explicite : 0 tête si 0 ligne
    releves <- c(list(tetes = length(tab), tetes_multi_contrats = sum(tab > 1L)),
                 lapply(fusion$releves, as.integer))
    # Têtes observées après un premier décès s_d >= borne (lecture B d'E2.4),
    # quelle que soit l'unité (M48), sur les seules lignes reçues (dans
    # preparer_donnees(), les lignes conservées) : une tête écartée par une
    # exclusion déclarée n'est pas comptée ; une tête dont une ligne
    # seulement est exclue l'est sur ses lignes conservées.
    dt <- deces_par_tete(g, sor, cause)
    hors_periode <- sum(dt$apres & dt$premier_deces >= p$borne)
  }
  as_date <- function(j) { j[!is.finite(j)] <- NA; structure(j, class = "Date") }
  if (unite == "tete") {
    k <- fusion$composante
    dern <- !duplicated(k, fromLast = TRUE)
    o <- fusion$ordre
    cause_k <- causes_composantes(fusion, fin, cause)
    composante_ligne <- integer(length(o)); composante_ligne[o] <- k
    i <- fusion$premiere
    # row.names = NULL (ici et dans l'unité contrat) : data.frame() prendrait
    # les noms de lignes dans l'attribut names d'une colonne d'identifiant
    # (list2DF), que l'empreinte du résultat refuserait (#67).
    observations <- data.frame(unite = id_t[i], ligne = numeros[i],
                               nb_lignes = tabulate(k, nbins = length(fusion$debut)),
                               stringsAsFactors = FALSE, row.names = NULL)
    observations$date_naissance <- col("date_naissance")[i]
  } else {
    i <- seq_along(ent)
    id_c <- col("id_contrat")
    # Sous-indiçage [i], comme dans l'unité tête : les colonnes recopiées
    # perdent les attributs de colonne de l'entrée (label…), que l'empreinte du
    # résultat refuserait ; valeurs, type et classe inchangés (#67, M71).
    observations <- data.frame(unite = if (is.null(id_c)) numeros else id_c[i],
                               ligne = numeros, nb_lignes = rep(1L, length(i)),
                               stringsAsFactors = FALSE, row.names = NULL)
    if (!is.null(id_t)) observations$id_tete <- id_t[i]  # rééchantillonnage par têtes (E2.14)
    observations$date_naissance <- col("date_naissance")[i]
    composante_ligne <- seq_along(i)
  }
  # Sexe s'il est déclaré ; segment s'il est employé par la segmentation ;
  # type d'origine conservé (sous_indicer_categorie()). Sous l'unité tête, le
  # sexe d'une composante est la seule modalité valide des lignes de sa tête
  # (ligne_sexe_unites(), (E-1), #484).
  if ("sexe" %in% names(roles)) {
    i_sexe <- i
    if (unite == "tete") {
      j <- ligne_sexe_unites(g, col("sexe"))[g[i]]
      i_sexe[!is.na(j)] <- j[!is.na(j)]
    }
    observations$sexe <- sous_indicer_categorie(col("sexe"), i_sexe)
  }
  if ("segment" %in% segmentation) observations$segment <- sous_indicer_categorie(col("segment"), i)
  if (unite == "tete") {
    observations$debut <- as_date(fusion$debut); observations$fin <- as_date(fusion$fin)
    observations$cause <- cause_k
  } else {
    observations$debut <- as_date(ent); observations$fin <- as_date(fin)
    observations$cause <- cause
  }
  ofin <- as.numeric(observations$fin); ofin[is.na(ofin)] <- Inf
  releves$fenetres_vides <- sum(pmax(as.numeric(observations$debut), p$debut) >= pmin(ofin, p$borne))
  releves$observations <- nrow(observations)
  releves$observations_apres_deces_hors_periode <- hors_periode

  montant <- col("montant")
  list(unite = unite, observations = observations, observation_des_lignes = composante_ligne,
       releves = releves, paliers = if (!is.null(montant)) paliers_montant(composante_ligne, ent, fin, montant))
}

# --- table de référence (A.1 ; ADR 0007, point 7) ------------------------------

STATUTS_TABLE <- c("synthetique", "embarquee", "importee")
SEXES_TABLE <- c("H", "F", "ensemble")
FORMES_ORIGINE <- c("qx", "lx")

# Nom réservé (ADR 0018, point 7.4 ; M447, option (a)) : une table de statut
# importee ou synthetique ne porte pas, à l'identique (sans normalisation de
# casse ni d'espaces), le nom d'une table déclarée au catalogue
# (`reserves` : DECLARATIONS_TABLES_EMBARQUEES$nom par défaut, injecté par les
# tests) ; refus table_nom_reserve (module donnees). `nom` et `statut` sont
# déjà contrôlés par table_reference().
controler_nom_reserve <- function(nom, statut, reserves = DECLARATIONS_TABLES_EMBARQUEES$nom) {
  if (statut != "embarquee" && nom %in% reserves)
    refuser("donnees", "table_nom_reserve",
            formuler(paste("Table « %s » de statut « %s » : ce nom est réservé à une table embarquée dans le",
                           "package (tables embarquées : %s), lue par table_embarquee() et dont tables_embarquees()",
                           "donne l'état ; une table corrigée ou modifiée est une autre table, qui porte un autre nom",
                           "et ne se déclare pas homologuée."),
                     citer(nom), citer(statut), liste_guillemets(reserves)),
            list(nom = nom, statut = statut, lu = nom, attendu = reserves))
  invisible(NULL)
}

# Axes temporels d'une table de référence (ADR 0019, points 1 et 2) : annee
# (année calendaire, table prospective) ou generation (année de naissance,
# table de génération), au plus un par table. axe_temporel_table() est le
# prédicat unique, lu par les modules qui reçoivent une table (empreinte,
# forme de l'argument tables_reference, positionnement, validation,
# cohérence et régularité, simulateur) : l'axe de `t` d'après ses noms de
# colonnes (attr(t, "names"), qui ne lève pas sur une classe « bytes »),
# NA_character_ sans axe. Un objet qui porterait les deux colonnes, que
# table_reference() refuse, est rendu comme une table à annee (premier axe de
# la constante), jamais comme une table sans axe.
AXES_TEMPORELS_TABLE <- c("annee", "generation")
axe_temporel_table <- function(t) {
  a <- AXES_TEMPORELS_TABLE[AXES_TEMPORELS_TABLE %in% attr(t, "names", exact = TRUE)]
  if (length(a)) a[1L] else NA_character_
}

# Refus d'une table à axe temporel (ADR 0019, point 2 ; #288), seule
# définition de la paire de refus lue par les modules qui n'admettent que des
# tables sans axe (positionnement, validation, cohérence et régularité,
# simulateur) : l'axe de `t` est lu par axe_temporel_table() ; sans axe, rend
# NULL, invisible ; sinon refuse, sous `module`, avec le motif, le texte et les
# détails de l'axe lu. `textes` : vecteur nommé par axe (annee, generation),
# au libellé de l'appelant, qui n'est évalué que si la table porte un axe ;
# `details` : détails du refus ; `motifs` : motif par axe, nommé de même
# (MOTIFS_REFUS_TABLE_AVEC_AXE par défaut ; le simulateur garde loi_invalide).
# Un axe lu qui manque aux noms de `motifs` ou de `textes` (axe ajouté à
# AXES_TEMPORELS_TABLE sans son motif ou son texte chez un appelant) est refusé
# sous table_axe_non_declare, qui cite l'axe et ce qui manque, avant toute
# lecture par `[[` (#514) : un contrôle à l'appel couvre les trois sources
# (motifs par défaut, motifs du simulateur, textes de chaque appelant), qu'un
# contrôle à l'installation de la seule constante par défaut ne couvrirait pas.
MOTIFS_REFUS_TABLE_AVEC_AXE <- c(annee = "table_annee_non_admise", generation = "table_generation_non_admise")
refuser_table_avec_axe <- function(t, module, textes, details, motifs = MOTIFS_REFUS_TABLE_AVEC_AXE) {
  axe <- axe_temporel_table(t)
  if (!is.na(axe)) {
    manque <- c(!(axe %in% attr(motifs, "names", exact = TRUE)), !(axe %in% attr(textes, "names", exact = TRUE)))
    if (any(manque))
      refuser(module, "table_axe_non_declare",
              formuler("Table à axe temporel « %s » : l'appelant ne déclare, pour cet axe, %s.",
                       citer(axe),
                       if (all(manque)) formuler("ni motif ni texte du refus") else if (manque[1L]) formuler("aucun motif du refus") else formuler("aucun texte du refus")),
              details)
    refuser(module, motifs[[axe]], formuler("%s", textes[[axe]]), details)
  }
  invisible(NULL)
}

# Citations des refus de table_reference() (#270, point 1 ; #146, § 2.5) :
# une seule définition du format. groupes_cites_table() cite le groupe de
# chaque position : sexe, puis la valeur de l'axe `axe` (NA : aucun ; annee ;
# generation) prise dans `valeurs` (« H », « H, année 1950 »,
# « F, génération 1950 ») ; lignes_citees_table() cite des lignes reçues `k`,
# au plus NB_LIGNES_CITEES choisies par l'appelant, avec leur groupe et leur
# âge (« 2 (ensemble, âge 1) », « 2 (H, année 1950, âge 1) »), séparées par
# des virgules. Aides de message (tests/controles/messages_refus.R, AIDES).
groupes_cites_table <- function(sexes, axe, valeurs) {
  if (is.na(axe)) citer(sexes)
  else if (axe == "generation") formuler("%s, génération %d", citer(sexes), valeurs)
  else formuler("%s, année %d", citer(sexes), valeurs)
}
lignes_citees_table <- function(k, sexes, axe, valeurs, ages) {
  paste(formuler("%d (%s, âge %d)", k, groupes_cites_table(sexes, axe, valeurs), ages), collapse = ", ")
}

# Construit une table de référence (classe S3 `table_reference` sur un
# data.frame long : age entier, sexe, qx, et l'axe temporel, annee ou
# generation, entier, s'il est fourni ; ADR 0019, point 1) et la contrôle ;
# refuse (module donnees) au lieu de corriger. Lignes rendues dans l'ordre
# canonique (sexe, axe, age), row.names automatiques. Une table transcrite en
# l_x (forme_origine = "lx", colonne lx) est convertie ici en
# q_x = (l_x - l_{x+1}) / l_x, sans garder les l_x ; le dernier âge de chaque
# sexe (et année ou génération) ne donne aucune ligne (#146).
#   x            : data.frame (age, sexe, qx ou lx [, annee ou generation]),
#                  dont la classe ne porte aucune chaîne d'encodage « bytes »
#                  (#158), et dont les noms de lignes (lus sans dispatch) et
#                  chaque colonne donnent un même nombre de lignes (#368),
#                  sinon table_mal_formee, avant table_colonne_manquante et
#                  table_vide ; une colonne liste classée, dont le décompte ne se
#                  lit que par une méthode, n'est pas comptée (refusée plus loin,
#                  au plus tard sous table_colonne_inconnue ou
#                  table_colonne_mal_typee, sauf refus antérieur) ;
#                  et dont chaque nom de colonne est unique (#281), sinon
#                  table_colonne_double, avant table_colonne_manquante ;
#                  chaque colonne sans dimension (#398), et age, annee et
#                  generation dans la plage des integer de R (#280), sinon
#                  table_colonne_mal_typee ;
#   nom, source  : chaînes non vides, d'encodage autre que « bytes » (#158 ;
#                  source : arrêté, URL, fichier de provenance) et que
#                  l'écrivain de la fiche admet (etat_chaines(), #417) ;
#   statut       : synthetique, embarquee ou importee ;
#   parametres   : liste non vide des paramètres pour une table synthétique,
#                  dont la classe ne porte aucune chaîne d'encodage « bytes »
#                  (#392) et dont aucun nom ni aucune valeur chaîne, à toute
#                  profondeur, n'est d'encodage « bytes » (#256), puis de la
#                  forme décrite plus bas (liste nue de vecteurs atomiques
#                  nus, nommés de noms uniques, #397) et de chaînes que
#                  l'écrivain de la fiche admet (#417) ; NULL sinon ;
#   forme_origine: qx ou lx (forme de la transcription) ; une colonne lx
#                  exige « lx », une colonne qx est admise sous l'une ou
#                  l'autre.
table_reference <- function(x, nom, statut, source, parametres = NULL, forme_origine = "qx") {
  if (!chaine_unique(nom))
    refuser("donnees", "table_nom_manquant", formuler("La table de référence doit avoir un nom (chaîne non vide, sans attribut)."))
  # Chaîne d'encodage « bytes » (#158 ; règle de #128) : chaine_unique() l'admet
  # (type character, aucun attribut), et le nom ou la source serait écrit dans
  # la fiche, où octets_chaines() la refuse (chaine_codage_bytes), à l'étape (d) de
  # controler_forme_tables(), avant toute étape ; refus ici, sous le motif de
  # l'argument, sans lire les octets.
  # statut et forme_origine, valeurs d'un ensemble fermé, sont déjà refusés par
  # %in% (mesuré). Le nom et la source bytes ne se citent pas (refus sans
  # details) ; details$statut et details$classe portent, eux, la valeur reçue
  # (précédent de controler_roles(), #150).
  if (Encoding(nom) == "bytes")
    refuser("donnees", "table_nom_manquant",
            formuler(paste("Le nom de la table de référence est une chaîne d'encodage « bytes », non convertible en UTF-8",
                           "sans deviner : il n'est pas lu. Passer un nom (chaîne non vide, sans attribut) sans encodage bytes.")))
  # Autres écarts à la règle de l'écrivain de la fiche (etat_chaines(), outils ;
  # #417, M1168 ; ADR 0015, annotation du 22/12/2026), sous le motif de
  # l'argument : le nom avant toute citation, la source après son refus
  # « bytes », les paramètres après leur forme. La chaîne en cause n'est jamais
  # citée ; details$motif_ecriture porte le motif de l'écrivain.
  ecart_nom <- etat_chaines(nom)$motif
  if (identical(ecart_nom, "chaine_codage_indetermine"))
    refuser("donnees", "table_nom_manquant",
            formuler(paste("Le nom de la table de référence est une chaîne non ASCII sans encodage déclaré, dans une session",
                           "dont la locale n'est ni UTF-8 ni latin-1 : son encodage est indéterminé, et le moteur ne le",
                           "devine pas. Déclarer l'encodage de la chaîne (fonction Encoding() de R) ou passer un nom ASCII.")),
            list(motif_ecriture = ecart_nom))
  if (identical(ecart_nom, "chaine_non_utf8"))
    refuser("donnees", "table_nom_manquant",
            formuler(paste("Le nom de la table de référence n'est pas de l'UTF-8 valide, une fois lu selon son encodage : il",
                           "n'est pas retenu. Vérifier l'encodage déclaré de la chaîne, ou celui du fichier dont elle vient.")),
            list(motif_ecriture = ecart_nom))
  # Nom cité dans les messages : règle neutraliser_citation() (R/outils.R ;
  # #111, #94) ; `nom` lui-même reste celui de l'objet.
  nom_cite <- citer(nom)
  if (!chaine_unique(statut) || !(statut %in% STATUTS_TABLE))
    refuser("donnees", "table_statut_inconnu",
            formuler("Table « %s » : statut (chaîne sans attribut) à prendre dans %s.", nom_cite, liste_guillemets(STATUTS_TABLE)),
            list(statut = statut))
  controler_nom_reserve(nom, statut)
  if (!chaine_unique(source))
    refuser("donnees", "table_source_manquante",
            formuler("Table « %s » : la source (arrêté, URL, fichier de provenance ; chaîne non vide, sans attribut) est requise.", nom_cite))
  if (Encoding(source) == "bytes")
    refuser("donnees", "table_source_manquante",
            formuler(paste("Table « %s » : la source est une chaîne d'encodage « bytes », non convertible en UTF-8 sans deviner :",
                           "elle n'est pas lue. Passer une source (chaîne non vide, sans attribut) sans encodage bytes."), nom_cite))
  ecart_source <- etat_chaines(source)$motif
  if (identical(ecart_source, "chaine_codage_indetermine"))
    refuser("donnees", "table_source_manquante",
            formuler(paste("Table « %s » : la source est une chaîne non ASCII sans encodage déclaré, dans une session dont la",
                           "locale n'est ni UTF-8 ni latin-1 : son encodage est indéterminé, et le moteur ne le devine pas.",
                           "Déclarer l'encodage de la chaîne (fonction Encoding() de R) ou passer une source ASCII."), nom_cite),
            list(motif_ecriture = ecart_source))
  if (identical(ecart_source, "chaine_non_utf8"))
    refuser("donnees", "table_source_manquante",
            formuler(paste("Table « %s » : la source n'est pas de l'UTF-8 valide, une fois lue selon son encodage : elle n'est",
                           "pas retenue. Vérifier l'encodage déclaré de la chaîne, ou celui du fichier dont elle vient."), nom_cite),
            list(motif_ecriture = ecart_source))
  # Longueur de `parametres` lue sans dispatch (#392) : length() dispatche et
  # lève une erreur R sur une classe d'encodage « bytes » (« translating strings
  # with "bytes" encoding is not allowed ») ; is.list() ne lit pas la classe.
  if (statut == "synthetique" && (!is.list(parametres) || !longueur_lue(parametres)))
    refuser("donnees", "table_parametres_manquants",
            formuler("Table synthétique « %s » : ses paramètres (liste non vide) sont requis.", nom_cite))
  if (statut != "synthetique" && !is.null(parametres))
    refuser("donnees", "table_parametres_inattendus",
            formuler("Table « %s » de statut « %s » : aucun paramètre de loi attendu.", nom_cite, citer(statut)))
  # Classe d'encodage « bytes » de `parametres` lui-même (#392 ; même règle que
  # celle de x, #158, et de controler_roles(), #150) : refus ici, sous le motif de
  # l'argument, avant parametres_bytes() ; le message cite la classe par
  # citer(class(parametres)), chaque chaîne « bytes » sous le repère de
  # neutraliser_citation(), et details$classe porte la valeur reçue. Une classe qui
  # n'est pas « bytes » est refusée plus bas, sans être citée (#397).
  if (classe_bytes(parametres))
    refuser("donnees", "table_parametres_manquants",
            formuler(paste("Table synthétique « %s » : ses paramètres portent une classe d'encodage « bytes » (classe %s), non",
                           "convertible en UTF-8 sans deviner : ils ne sont pas lus. Passer des paramètres (liste non vide)",
                           "dont la classe ne porte aucune chaîne d'encodage bytes."),
                     nom_cite, paste(citer(class(parametres)), collapse = "/")),
            list(classe = class(parametres)))
  # Nom ou valeur « bytes » de `parametres` (#256 ; règle de #128, comme le nom
  # et la source, #158) : les paramètres s'écrivent dans la fiche, où
  # octets_chaines() les refuserait (chaine_codage_bytes), à l'étape (d) de
  # controler_forme_tables(), avant toute étape ; refus ici, sous le motif de
  # l'argument, sans rien citer. Le prédicat lit, à toute profondeur, les noms
  # (noms_bytes()) et les valeurs des vecteurs caractère, rien d'autre : les
  # niveaux d'un facteur, les dimnames, la classe et les autres attributs ne sont
  # pas lus ici : la classe de `parametres` lui-même est refusée avant (#392) ; les
  # classes à l'intérieur sont refusées après, avec toute autre forme que celle
  # des vecteurs atomiques nus (#397, plus bas).
  # Parcours par niveaux, sans pile d'appels (une liste très profonde ne lève
  # pas d'erreur R : elle est refusée après, comme toute liste imbriquée, #397)
  # ni copie répétée d'une pile (coût linéaire), et sans dispatch :
  # noms_bytes() lit les noms par attr(), .subset2() les éléments,
  # longueur_lue() la longueur ; Encoding() ne traduit rien (R/outils.R).
  parametres_bytes <- function(p) {
    niveau <- list(p)
    while (length(niveau)) {
      if (any(vapply(niveau, function(v) length(noms_bytes(v)) > 0L || (is.character(v) && any(Encoding(v) == "bytes")), NA)))
        return(TRUE)
      listes <- niveau[vapply(niveau, is.list, NA)]
      niveau <- unlist(lapply(listes, function(v) lapply(seq_len(longueur_lue(v)), function(i) .subset2(v, i))),
                       recursive = FALSE)
    }
    FALSE
  }
  if (parametres_bytes(parametres))
    refuser("donnees", "table_parametres_manquants",
            formuler(paste("Table synthétique « %s » : ses paramètres portent un nom ou une valeur d'encodage « bytes » (à toute",
                           "profondeur), non convertible en UTF-8 sans deviner : ils ne sont pas lus. Passer des paramètres",
                           "(liste non vide) sans encodage bytes."), nom_cite))
  # Forme des paramètres d'une table synthétique (#397 ; décision P1-d sur l'avis
  # d'actuary, étape (0') de B44 : grammaire « plate », G1 à G3), après #392 et
  # #256, dont les refus, de même motif, restent prioritaires : `parametres` est
  # une liste (typeof() « list ») sans autre attribut que ses noms ni marque S4
  # (G1), dont les noms sont non NA, non vides et uniques (G2) et dont chaque
  # élément est un vecteur atomique logical, integer, double ou character sans
  # autre attribut que ses noms ni marque S4, de longueur non nulle s'il est nommé
  # (G3) ; NA, NaN, Inf, -Inf et -0 sont admis (le sens des
  # valeurs est contrôlé par le constructeur de la loi). Tout objet admis s'écrit
  # dans la fiche et s'y relit à l'identique (étape (d) de controler_forme_tables()),
  # les chaînes que l'écrivain refuserait étant refusées après G3 (#417),
  # sans dépendre de la profondeur maximale de l'écrivain : quatre segments au plus,
  # tables_reference/<clé>/parametres/<nom>. Le premier constat est cité, par
  # position (« parametres/[i] », nom entre parenthèses : un nom peut contenir
  # « / »), jamais par la classe. Ordre : G1, type de `parametres` (une
  # pairlist est refusée), puis attribut ou marque S4 ; G2, nom absent, vide ou NA,
  # puis nom en double ; G3, élément par élément dans l'ordre, NULL, attribut autre
  # que les noms ou marque S4 (facteur, date, data.frame, dimensions, classe),
  # liste imbriquée, autre type, vecteur nommé de longueur 0 (aucun constat ne lit
  # donc la classe). Lectures sans dispatch : attributes(), isS4(), .subset2(),
  # typeof(), longueur_lue(). details : chemin (« parametres » ou
  # « parametres/[i] ») et position (entier, NA pour `parametres` lui-même).
  if (statut == "synthetique") local({
    debut <- character(0)
    chemin <- "parametres"
    position <- NA_integer_
    sans_autre_attribut <- function(v) !isS4(v) && !length(setdiff(names(attributes(v)), "names"))
    n <- longueur_lue(parametres)
    noms <- attr(parametres, "names", exact = TRUE)
    # G1 : type de `parametres` (une pairlist passe is.list() et se relit autrement
    # dans la fiche), puis attribut ou marque S4.
    if (!identical(typeof(parametres), "list"))
      debut <- formuler("les paramètres sont de type « %s » (liste nue attendue)", citer(typeof(parametres)))
    else if (!sans_autre_attribut(parametres))
      debut <- formuler("les paramètres portent un attribut autre que leurs noms ou la marque S4 (liste nue attendue)")
    # G2 : noms, avant les éléments : un élément refusé est donc toujours nommé,
    # d'un nom unique.
    if (!length(debut)) {
      sans_nom <- if (is.null(noms)) 1L else which(is.na(noms) | !nzchar(noms))
      double <- which(duplicated(noms))
      if (length(sans_nom)) {
        debut <- formuler("les paramètres ne sont pas tous nommés : nom absent, vide ou NA en position %d (« parametres/[%d] »)",
                          sans_nom[1L], sans_nom[1L])
        position <- sans_nom[1L]
      } else if (length(double)) {
        debut <- formuler("les paramètres portent deux fois le nom « %s » (« parametres/[%d] » et « parametres/[%d] »)",
                          citer(noms[double[1L]]), match(noms[double[1L]], noms), double[1L])
        position <- double[1L]
      }
      if (length(debut)) chemin <- sprintf("parametres/[%d]", position)
    }
    # G3 : éléments dans l'ordre.
    i <- 0L
    while (!length(debut) && i < n) {
      i <- i + 1L
      v <- .subset2(parametres, i)
      quoi <- if (is.null(v)) formuler("vaut NULL")
              else if (!sans_autre_attribut(v)) formuler("porte un attribut autre que ses noms ou la marque S4")
              else if (is.list(v)) formuler("est une liste (liste imbriquée)")
              else if (!(typeof(v) %in% c("logical", "integer", "double", "character")))
                formuler("est de type « %s »", citer(typeof(v)))
              else if (!is.null(attr(v, "names", exact = TRUE)) && !longueur_lue(v)) formuler("est un vecteur nommé de longueur 0")
              else character(0)
      if (length(quoi)) {
        debut <- formuler("le paramètre « parametres/[%d] » (nom « %s ») %s", i, citer(noms[i]), quoi)
        chemin <- sprintf("parametres/[%d]", i)
        position <- i
      }
    }
    if (length(debut))
      refuser("donnees", "table_parametres_manquants",
              formuler(paste("Table synth\u00e9tique \u00ab %s \u00bb : %s. Les param\u00e8tres d'une table synth\u00e9tique sont une liste nomm\u00e9e (noms non",
                             "vides, uniques) de vecteurs atomiques nus : logical, integer, double ou character, sans autre attribut",
                             "que leurs noms, de longueur non nulle s'ils sont nomm\u00e9s. Une liste imbriqu\u00e9e, un \u00e9l\u00e9ment NULL, une",
                             "classe (facteur, date\u2026) ou un autre attribut n'y sont pas admis : passer chaque param\u00e8tre sous cette",
                             "forme (une date en cha\u00eene AAAA-MM-JJ, un groupe de valeurs en vecteur nomm\u00e9)."), nom_cite, debut),
              list(chemin = chemin, position = position))
    # Encodage (#417) : la forme étant connue, les chaînes d'un paramètre sont
    # son nom, les noms de ses éléments et ses valeurs caractère ; le premier
    # paramètre en écart est cité par sa position.
    for (i in seq_len(n)) {
      v <- .subset2(parametres, i)
      ecart <- etat_chaines(c(noms[i], attr(v, "names", exact = TRUE), if (is.character(v)) unname(v)))$motif
      details <- list(motif_ecriture = ecart, chemin = sprintf("parametres/[%d]", i), position = i)
      if (identical(ecart, "chaine_codage_indetermine"))
        refuser("donnees", "table_parametres_manquants",
                formuler(paste("Table synthétique « %s » : le paramètre « parametres/[%d] » porte un nom ou une valeur non ASCII",
                               "sans encodage déclaré, dans une session dont la locale n'est ni UTF-8 ni latin-1 : son encodage",
                               "est indéterminé, et le moteur ne le devine pas. Déclarer l'encodage de la chaîne (fonction",
                               "Encoding() de R) ou passer des paramètres ASCII."), nom_cite, i),
                details)
      if (identical(ecart, "chaine_non_utf8"))
        refuser("donnees", "table_parametres_manquants",
                formuler(paste("Table synthétique « %s » : le paramètre « parametres/[%d] » porte un nom ou une valeur qui n'est",
                               "pas de l'UTF-8 valide, une fois lu selon son encodage : il n'est pas retenu. Vérifier l'encodage",
                               "déclaré de la chaîne, ou celui du fichier dont elle vient."), nom_cite, i),
                details)
    }
  })
  if (!chaine_unique(forme_origine) || !(forme_origine %in% FORMES_ORIGINE))
    refuser("donnees", "table_forme_inconnue",
            formuler("Table « %s » : forme d'origine (chaîne sans attribut) à prendre dans %s.", nom_cite, liste_guillemets(FORMES_ORIGINE)))
  # Classe d'encodage « bytes » lue par classe_bytes() avant is.data.frame(),
  # dont inherits() lève une erreur R sur elle (#158, #150) ; refus propre à ce
  # cas, comme controler_roles() (« un data.frame est attendu » serait faux
  # d'un data.frame sous-classé).
  if (classe_bytes(x))
    refuser("donnees", "table_mal_formee",
            formuler(paste("Table « %s » : la table porte une classe d'encodage « bytes » (classe %s), non convertible en UTF-8",
                           "sans deviner : elle n'est pas lue. Passer un data.frame dont la classe ne porte aucune chaîne",
                           "d'encodage bytes."),
                     nom_cite, paste(citer(class(x)), collapse = "/")),
            list(classe = class(x)))
  # !is.list() : un environnement classé « data.frame » n'a pas de colonnes à
  # lire (colonnes_lues() : précondition ; précédent de controler_roles()).
  if (!is.data.frame(x) || !is.list(x))
    refuser("donnees", "table_mal_formee", formuler("Table « %s » : un data.frame est attendu.", nom_cite))
  # Cohérence de la liste des colonnes et de ses noms (#355, F344), avant toute
  # lecture de colonne : sous une liste plus courte que ses noms, x$sexe
  # arrêtait R (segmentation fault, type_conforme(x$sexe, "categorie")).
  lues <- colonnes_lues(x)
  if (!lues$coherente)
    refuser("donnees", "table_mal_formee",
            formuler(paste("Table « %s » : la table est un data.frame mal formé, dont la liste des colonnes et les noms",
                           "de colonnes n'ont pas la même longueur (%s ; classe %s). Le moteur ne choisit pas entre ces",
                           "décomptes, et ne les corrige pas : passer un data.frame dont la liste des colonnes et les",
                           "noms de colonnes ont la même longueur."),
                     nom_cite, constat_colonnes_lues(lues), paste(citer(class(x)), collapse = "/")),
            list(classe = class(x), nombre_colonnes = lues$nombre_colonnes, nombre_noms = lues$nombre_noms))
  # Nombre de lignes et longueur de chaque colonne (#368), lus sans dispatch (règle
  # de controler_lignes_donnees(), sans nrow()), avant toute lecture de colonne
  # et avant table_vide : sous une colonne plus courte ou plus longue, x$sexe
  # arrêtait R (« argument lengths differ ») ; sans noms de lignes, une table de
  # colonnes non vides était refusée table_vide à tort. Une table vraiment vide
  # (colonnes de longueur 0) reste table_vide. Une colonne liste classée n'est
  # pas comptée (par_methode = FALSE : NROW() la lirait par une méthode length()
  # ou dim(), qui peut lever une erreur R) : elle est refusée plus bas, au plus
  # tard sous table_colonne_inconnue (nom hors des colonnes admises) ou
  # table_colonne_mal_typee (nom admis), sauf refus antérieur (table_colonne_double,
  # table_colonne_manquante, table_annee_et_generation, table_forme_incoherente,
  # table_vide).
  rn <- .row_names_info(x, 2L)
  dec <- decomptes_colonnes(x, par_methode = FALSE)
  k <- if (is.na(rn)) integer(0) else which(!dec$ignorees & (is.na(dec$lc) | dec$lc != rn))
  if (is.na(rn) || length(k))
    refuser("donnees", "table_mal_formee",
            formuler(paste("Table « %s » : la table est un data.frame mal formé, dont les noms de lignes et les colonnes ne",
                           "donnent pas un même nombre de lignes (%s ; classe %s). Le moteur ne choisit pas entre ces",
                           "décomptes, et ne les corrige pas : passer un data.frame dont les noms de lignes et chaque",
                           "colonne comptent le même nombre de lignes."),
                     nom_cite,
                     paste(c(if (is.na(rn)) "noms de lignes : illisibles" else formuler("noms de lignes : %d", rn),
                             colonnes_decompte_citees(k, dec)), collapse = " ; "),
                     paste(citer(class(x)), collapse = "/")),
            list(classe = class(x), lignes = rn, colonne = dec$noms[k], position = k, lignes_colonne = dec$lc[k]))
  # Nom de colonne en double (#281), avant toute lecture de colonne par son nom :
  # `$` et `[[` n'en liraient que la première, et l'ordre des colonnes déciderait
  # du résultat. Refusé même à valeurs égales, pour tout nom (inconnu, NA, vide
  # ou « bytes » compris). Noms lus par attr(). Les noms « bytes » et les autres
  # sont comparés séparément : mêlés, %in% lève une erreur R, et duplicated() ne
  # voit plus égaux un nom latin-1 et le même nom en UTF-8.
  noms <- as.character(attr(x, "names", exact = TRUE))
  octets <- Encoding(noms) == "bytes"
  groupes <- list(which(octets), which(!octets))
  # Première répétition de chaque nom (ordre des noms cités), puis toutes les
  # colonnes qui portent un nom répété (positions).
  repetitions <- sort(unlist(lapply(groupes, function(i) {
    j <- i[duplicated(noms[i])]
    j[!duplicated(noms[j])]
  })))
  if (length(repetitions)) {
    position <- sort(unlist(lapply(groupes, function(i) i[noms[i] %in% noms[intersect(i, repetitions)]])))
    refuser("donnees", "table_colonne_double",
            formuler(paste("Table « %s » : colonne(s) en double %s. Le moteur ne choisit pas entre deux colonnes de même",
                           "nom, même égales : passer une table dont chaque nom de colonne est unique."),
                     nom_cite, liste_guillemets(noms[repetitions])),
            list(colonne = noms[repetitions], position = position))
  }
  # Colonnes (spécification de #146, § 1.2 ; ADR 0019, point 1.2) : age, sexe,
  # au plus un axe temporel (annee ou generation), et exactement une des
  # colonnes qx ou lx ; lx ne se reçoit que sous la forme
  # d'origine « lx », qx est admise sous l'une ou l'autre (l'objet issu de l_x
  # porte qx, et controler_forme_tables() le reconstruit sous sa forme
  # d'origine, R/construire_table.R).
  a_qx <- "qx" %in% names(x)
  a_lx <- "lx" %in% names(x)
  manquantes <- c(setdiff(c("age", "sexe"), names(x)), if (!a_qx && !a_lx) "qx")
  if (length(manquantes))
    refuser("donnees", "table_colonne_manquante",
            formuler("Table « %s » : colonne(s) manquante(s) %s (une table de référence entre par « qx » ou par « lx »).",
                     nom_cite, liste_guillemets(manquantes)),
            list(colonne = manquantes))
  en_trop <- setdiff(names(x), c("age", "sexe", "qx", "lx", AXES_TEMPORELS_TABLE))
  if (length(en_trop))
    refuser("donnees", "table_colonne_inconnue",
            formuler("Table « %s » : colonne(s) inconnue(s) %s (admises : age, sexe, qx ou lx, annee ou generation).",
                     nom_cite, liste_guillemets(en_trop)),
            list(colonne = en_trop))
  # Un seul axe temporel (ADR 0019, point 1.3) : un seul groupe de conversion
  # et de contiguïté, aucune convention d'âge devinée entre les deux axes.
  if (all(AXES_TEMPORELS_TABLE %in% names(x)))
    refuser("donnees", "table_annee_et_generation",
            formuler(paste("Table « %s » : colonnes « annee » et « generation » reçues ensemble ; une table de",
                           "référence a au plus un axe temporel : « annee » (année calendaire, table prospective)",
                           "ou « generation » (année de naissance, table de génération)."), nom_cite),
            list(colonnes = c("annee", "generation")))
  # Axe de la table (prédicat unique) ; élément des details qui porte ses
  # valeurs : generations pour une table de génération, annees sinon (NULL
  # sans axe, details inchangés pour les tables sans axe et à annee).
  axe <- axe_temporel_table(x)
  nom_axe <- if (identical(axe, "generation")) "generations" else "annees"
  if (a_qx && a_lx)
    refuser("donnees", "table_forme_incoherente",
            formuler("Table « %s » : colonnes « qx » et « lx » reçues ensemble ; une table de référence entre par l'une ou l'autre.",
                     nom_cite),
            list(colonnes = c("qx", "lx"), forme_origine = forme_origine))
  if (a_lx && forme_origine == "qx")
    refuser("donnees", "table_forme_incoherente",
            formuler("Table « %s » : colonne « lx » reçue avec la forme d'origine « qx » ; déclarer forme_origine = « lx ».",
                     nom_cite),
            list(colonnes = "lx", forme_origine = forme_origine))
  # Nombre de lignes lu sans dispatch (#367 ; précédent de #354) : nrow()
  # dispatche sur dim(), qu'une méthode de classe peut fausser.
  if (!.row_names_info(x, 2L)) refuser("donnees", "table_vide", formuler("Table « %s » : aucune ligne.", nom_cite))
  # age, annee et generation sont convertis par as.integer() : un double entier
  # hors de la plage des integer de R y deviendrait NA (#280). Lu après
  # type_conforme() et anyNA().
  hors_entiers <- function(v) is.double(v) && any(abs(v) > .Machine$integer.max)
  mal_typees <- c(
    age = !type_conforme(x$age, "entier_positif") || anyNA(x$age) || hors_entiers(x$age),
    sexe = !type_conforme(x$sexe, "categorie") || anyNA(x$sexe),
    # qx : double sans classe ni dimension (#398), comme les autres colonnes
    # (type_conforme()) : d'une matrice, seule la première colonne serait gardée.
    qx = a_qx && !(type_conforme(x$qx, "numerique") && is.double(x$qx)),
    lx = a_lx && !type_conforme(x$lx, "numerique"),
    annee = "annee" %in% names(x) && (!type_conforme(x$annee, "entier") || anyNA(x$annee) || hors_entiers(x$annee)),
    # generation : entier sans NA (ADR 0019, point 1.1).
    generation = "generation" %in% names(x) && (!type_conforme(x$generation, "entier") || anyNA(x$generation) ||
                                                   hors_entiers(x$generation)))
  if (any(mal_typees))
    refuser("donnees", "table_colonne_mal_typee",
            formuler(paste("Table « %s » : colonne(s) mal typée(s), munie(s) d'une dimension, hors de la plage des entiers",
                           "ou avec valeur manquante %s (chaque colonne est un vecteur sans dimension ; age : entier >= 0 ;",
                           "annee : entier ; generation : entier ; sexe : chaîne ou facteur bien formé ; qx : double ;",
                           "lx : nombre ; un entier est au plus égal à %d en valeur absolue)."),
                     nom_cite, liste_guillemets(names(mal_typees)[mal_typees]), .Machine$integer.max),
            list(colonne = names(mal_typees)[mal_typees]))
  sexe <- as.character(x$sexe)
  hors <- which(!(sexe %in% SEXES_TABLE))
  if (length(hors))
    refuser("donnees", "table_sexe_hors_modalites",
            formuler("Table « %s » : sexe hors de %s aux lignes %s.", nom_cite, liste_guillemets(SEXES_TABLE),
                     paste(utils::head(hors, NB_LIGNES_CITEES), collapse = ", ")),
            list(lignes = hors))
  # Valeurs de l'axe (entiers), NULL sans axe.
  va <- if (is.na(axe)) NULL else as.integer(x[[axe]])
  # « ensemble » (table sans distinction de sexe) ne coexiste pas avec H ou
  # F, dans toute la table ou, si elle a un axe, au sein d'une année ou d'une
  # génération.
  annee0 <- if (is.null(va)) rep(0L, length(sexe)) else va
  melange <- unique(annee0[annee0 %in% annee0[sexe == "ensemble"] & annee0 %in% annee0[sexe != "ensemble"]])
  if (length(melange))
    refuser("donnees", "table_sexes_melanges",
            formuler("Table « %s » : la modalité « ensemble » coexiste avec H ou F%s.", nom_cite,
                     if (is.null(va)) ""
                     else if (axe == "generation")
                       formuler(" (générations %s)", paste(utils::head(melange, NB_LIGNES_CITEES), collapse = ", "))
                     else formuler(" (années %s)", paste(utils::head(melange, NB_LIGNES_CITEES), collapse = ", "))),
            stats::setNames(list(if (is.null(va)) NULL else melange), nom_axe))
  age <- as.integer(x$age)
  # Lignes reçues k citées avec leur groupe et leur âge (#146, § 2.5) par
  # lignes_citees_table(), au plus NB_LIGNES_CITEES ; details_lignes() :
  # lignes, ages, sexes, annees ou generations (NULL sans axe), dans la
  # numérotation reçue.
  details_lignes <- function(j)
    stats::setNames(list(j, age[j], sexe[j], if (is.null(va)) NULL else va[j]), c("lignes", "ages", "sexes", nom_axe))
  if (a_qx) {
    non_fini <- which(!is.finite(x$qx))
    if (length(non_fini))
      refuser("donnees", "table_qx_non_fini",
              formuler("Table « %s » : q_x manquant ou non fini aux lignes %s.", nom_cite,
                       paste(utils::head(non_fini, NB_LIGNES_CITEES), collapse = ", ")),
              list(lignes = non_fini))
    hors_bornes <- which(x$qx < 0 | x$qx > 1)
    if (length(hors_bornes)) {
      k <- utils::head(hors_bornes, NB_LIGNES_CITEES)
      refuser("donnees", "table_qx_hors_bornes",
              formuler("Table « %s » : q_x hors de [0, 1] aux lignes %s.", nom_cite,
                       lignes_citees_table(k, sexe[k], axe, va[k], age[k])),
              details_lignes(hors_bornes))
    }
  } else {
    # Table en l_x (#146, § 1.3 et 1.4) : l_x finis et positifs ou nuls,
    # contrôlés dans la numérotation reçue, avant le tri.
    l0 <- as.double(x$lx)
    non_fini <- which(!is.finite(l0))
    if (length(non_fini)) {
      k <- utils::head(non_fini, NB_LIGNES_CITEES)
      refuser("donnees", "table_lx_non_fini",
              formuler("Table « %s » : l_x manquant ou non fini aux lignes %s.", nom_cite,
                       lignes_citees_table(k, sexe[k], axe, va[k], age[k])),
              details_lignes(non_fini))
    }
    negatifs <- which(l0 < 0)
    if (length(negatifs)) {
      k <- utils::head(negatifs, NB_LIGNES_CITEES)
      refuser("donnees", "table_lx_negatif",
              formuler("Table « %s » : l_x négatif aux lignes %s.", nom_cite,
                       lignes_citees_table(k, sexe[k], axe, va[k], age[k])),
              details_lignes(negatifs))
    }
  }
  # Ordre canonique (ADR 0015, point 2.1 ; M235 ; ADR 0019, point 1.4) : rang
  # du sexe dans SEXES_TABLE (par match(), jamais par un tri de chaînes), puis
  # l'axe (annee ou generation) s'il est présent, puis age ; tri radix stable,
  # indépendant de la locale. L'objet rendu et son empreinte ne dépendent plus
  # de l'ordre reçu (aucun refus d'âges non croissants). Doublons et trous
  # s'évaluent sur l'ordre trié ; les lignes sont citées dans la numérotation
  # reçue (o[k]).
  rang <- match(sexe, SEXES_TABLE)
  o <- if (is.null(va)) order(rang, age, method = "radix") else order(rang, va, age, method = "radix")
  n <- length(o)
  # Même groupe (sexe, axe) que la ligne triée précédente ; comparaison et
  # non diff() : une différence d'années ou de générations extrêmes
  # déborderait les integer.
  meme <- c(FALSE, rang[o][-1L] == rang[o][-n])
  if (!is.null(va)) meme <- meme & c(FALSE, va[o][-1L] == va[o][-n])
  pas <- c(NA_integer_, diff(age[o]))  # âges >= 0 : aucun débordement
  # Ligne reçue la plus tardive de chaque doublon (tri stable), en
  # numérotation reçue croissante.
  doublons <- sort(o[which(meme & pas == 0L)])
  if (length(doublons))
    refuser("donnees", "table_age_double",
            formuler("Table « %s » : âge en double au sein d'un même sexe%s, lignes %s.", nom_cite,
                     if (is.null(va)) "" else if (axe == "generation") formuler(" et d'une même génération")
                     else formuler(" et d'une même année"),
                     paste(utils::head(doublons, NB_LIGNES_CITEES), collapse = ", ")),
            list(lignes = doublons))
  # Âges contigus par (sexe, axe) : un pas supérieur à 1 est un trou, cité
  # par la paire des lignes qui l'encadrent dans l'ordre canonique, avec son
  # groupe et les deux âges (ADR 0019, point 1.5 : un numéro de ligne du
  # data.frame long ne situe pas une cellule dans une grille) ;
  # au-delà de NB_LIGNES_CITEES trous, le message annonce le total (même
  # formule que table_lx_non_decroissants). details, un élément par trou :
  # lignes (ligne reçue qui suit le trou, sens historique) et ages_suivants
  # (son âge) ; lignes_precedentes (ligne reçue qui précède le trou) et ages
  # (son âge) ; sexes, annees ou generations (NULL sans axe) du groupe.
  trous <- which(meme & pas > 1L)
  if (length(trous)) {
    k <- utils::head(trous, NB_LIGNES_CITEES)
    refuser("donnees", "table_ages_non_contigus",
            formuler("Table « %s » : âges non contigus (âge manquant) au sein d'un même sexe, entre les lignes %s%s.",
                     nom_cite,
                     paste(formuler("%d et %d (%s, âges %d et %d)", o[k - 1L], o[k],
                                    groupes_cites_table(sexe[o][k], axe, va[o][k]), age[o][k - 1L], age[o][k]),
                           collapse = ", "),
                     if (length(trous) > NB_LIGNES_CITEES)
                       formuler(" \u2026 (%d paires en tout ; liste compl\u00e8te dans les d\u00e9tails du refus)", length(trous))
                     else ""),
            stats::setNames(list(o[trous], sexe[o][trous], if (is.null(va)) NULL else va[o][trous],
                                 age[o][trous - 1L], age[o][trous], o[trous - 1L]),
                            c("lignes", "sexes", nom_axe, "ages", "ages_suivants", "lignes_precedentes")))
  }
  # Colonnes construites par sous-indiçage [o], jamais x[o, ] : row.names
  # automatiques, aucun attribut de colonne reçu.
  if (a_qx) {
    t <- data.frame(age = age[o], sexe = sexe[o], qx = as.numeric(x$qx)[o], stringsAsFactors = FALSE)
    if (!is.null(va)) t[[axe]] <- va[o]
  } else {
    # Table en l_x (#146, § 1.6 à 1.10), par groupe (sexe, axe) dans l'ordre
    # canonique : s vrai si la ligne triée a une suivante dans son groupe
    # (âge x + 1, les trous étant refusés ci-dessus) ; i : lignes qui ont une
    # suivante (puis, après les refus, celles qui donnent un q_x). Aucun
    # q_x n'enchaîne deux années ou deux générations. Sexes, valeurs de l'axe et âges cités sont ceux de l'ordre trié
    # (groupes_cites_table()) ; details en portent les vecteurs complets
    # (details_groupes() : sexes, annees ou generations, ages), lignes dans la
    # numérotation reçue.
    l <- as.double(x$lx)[o]
    s <- c(meme[-1L], FALSE)
    i <- which(s)
    sx <- sexe[o]; ag <- age[o]; an <- if (is.null(va)) NULL else va[o]
    details_groupes <- function(j)
      stats::setNames(list(sx[j], if (is.null(an)) NULL else an[j], ag[j]), c("sexes", nom_axe, "ages"))
    uniques <- which(!meme & !s)
    if (length(uniques)) {
      k <- utils::head(uniques, NB_LIGNES_CITEES)
      refuser("donnees", "table_lx_age_unique",
              formuler(paste("Table \u00ab %s \u00bb : un seul \u00e2ge pour %s. Une table en l_x donne q_x = (l_x \u2212 l_{x+1}) / l_x et",
                             "demande au moins deux \u00e2ges cons\u00e9cutifs par sexe (et par ann\u00e9e ou par g\u00e9n\u00e9ration)."), nom_cite,
                       paste(formuler("%s (âge %d)", groupes_cites_table(sx[k], axe, an[k]), ag[k]), collapse = " ; ")),
              c(details_groupes(uniques), list(lignes = o[uniques])))
    }
    # Hausse stricte l_{x+1} > l_x (q_x < 0), en comparaison exacte, sans
    # tolérance ; l'égalité est admise (q_x = +0). Paires d'âges consécutifs :
    # le moteur ne sait pas laquelle des deux valeurs est fautive (#146, C7).
    hausses <- i[l[i + 1L] > l[i]]
    if (length(hausses)) {
      k <- utils::head(hausses, NB_LIGNES_CITEES)
      refuser("donnees", "table_lx_non_decroissants",
              formuler(paste("Table « %s » : l_x non décroissants (l_{x+1} > l_x, soit q_x < 0) pour %d paire(s)",
                             "d'âges consécutifs : %s%s. La table est refusée sans correction : le moteur ne corrige pas",
                             "une table de référence ; une table corrigée est une autre table, importée sous la",
                             "responsabilité de l'utilisateur (statut « importee »), qui ne se déclare pas homologuée."),
                       nom_cite, length(hausses),
                       paste(formuler("%s, âges %d et %d (l_x = %.15g puis %.15g)", groupes_cites_table(sx[k], axe, an[k]),
                                      ag[k], ag[k + 1L], l[k], l[k + 1L]),
                             collapse = " ; "),
                       if (length(hausses) > NB_LIGNES_CITEES)
                         formuler(" \u2026 (%d paires en tout ; liste compl\u00e8te dans les d\u00e9tails du refus)", length(hausses))
                       else ""),
              c(details_groupes(hausses),
                list(lx = l[hausses], lx_suivants = l[hausses + 1L], lignes = o[hausses], lignes_suivantes = o[hausses + 1L])))
    }
    # l_x nuls (ADR 0019, point 4.2 ; M465) : après table_lx_negatif et
    # table_lx_non_decroissants, un l_x nul n'est suivi que de l_x nuls ; le
    # premier l_x nul d'un groupe le clôt. Refus table_lx_nul pour le seul
    # groupe dont le premier âge porte l_x = 0 (-0 compris, -0 == 0) : aucun
    # q_x n'y existe. Les groupes ont tous au moins deux âges
    # (table_lx_age_unique ci-dessus).
    nuls <- which(!meme & l == 0)
    if (length(nuls)) {
      k <- utils::head(nuls, NB_LIGNES_CITEES)
      refuser("donnees", "table_lx_nul",
              formuler(paste("Table « %s » : l_x nul au premier âge (aucun q_x défini) : %s. Le premier l_x nul d'un",
                             "sexe (et d'une année ou d'une génération) clôt le groupe et doit suivre un l_x non nul."),
                       nom_cite,
                       paste(formuler("%s, âge %d", groupes_cites_table(sx[k], axe, an[k]), ag[k]), collapse = " ; ")),
              c(details_groupes(nuls), list(lignes = o[nuls])))
    }
    # Lignes qui donnent un q_x : celles qui ont une suivante dans leur groupe
    # et un l_x non nul. L'âge qui précède le premier l_x nul reçoit
    # (l_x - 0) / l_x = 1 par la formule commune, non posé ; les âges à l_x
    # nul ne donnent aucune ligne. Sans l_x nul, i est inchangé.
    i <- which(s & l != 0)
    # Conversion (#146, § 1.7 ; chaque bit en dépend) : soustraction puis
    # division IEC 60559, arrondi au plus près ; jamais 1 - l_{x+1} / l_x
    # (arrondi incorrect pour 41 647 des 100 001 paires mesurées, C8), ni
    # diff(), log, exp, cumprod, round(), normalisation par l_0 ou tolérance.
    # Pour des l_x entiers d'au plus 2^53, d est exacte et q est l'arrondi
    # correct du rapport (§ 5). Le dernier âge de chaque groupe ne donne aucun
    # q_x (q_omega non posé, § 1.8).
    d <- l[i] - l[i + 1L]
    q <- d / l[i]
    if (!all(is.finite(q) & q >= 0 & q <= 1))
      stop("table_reference() : q_x dérivé de l_x non fini ou hors de [0, 1] (erreur de programmation).", call. = FALSE)
    t <- data.frame(age = ag[i], sexe = sx[i], qx = q, stringsAsFactors = FALSE)
    if (!is.null(va)) t[[axe]] <- an[i]
  }
  structure(t, class = c("table_reference", "data.frame"), nom = nom, statut = statut,
            source = source, forme_origine = forme_origine, parametres = parametres)
}

# État d'un objet reçu comme table de référence (ADR 0015, point 1.3 ; #253,
# #365), seule lecture de cette règle, lue par controler_forme_tables() (module
# construire_table, étapes (a) à (c)) et par loi_effective() (module
# simulation) : l'objet est identique à sa reconstruction par table_reference()
# sur ses colonnes et ses métadonnées (contrôles (1) à (5) ci-dessous ; une
# modification qui laisse l'objet identique à sa reconstruction, par exemple un
# q_x modifié dans [0, 1], n'est pas détectée). Rend NULL s'il l'est, sinon le
# premier écart, list(constat, lu, attendu, motif_constructeur) : `constat` est
# le texte de l'écart (inséré dans le message du refus de l'appelant, qui
# refuse : cette fonction ne refuse pas), `lu` et `attendu` les valeurs
# comparées, `motif_constructeur` le motif du
# refus de table_reference() à la reconstruction, NA sinon. Ordre des
# contrôles : (1) classe exacte table_reference/data.frame, lue par attr() (une
# classe « bytes » ne lève pas) ; (2) noms des colonnes (attr() : age, sexe, qx,
# puis au plus un axe temporel, celui que rend axe_temporel_table()) ; (3) si
# l'objet est une liste : cohérence de ses colonnes avec ses noms (colonnes_lues(),
# F344), avant toute lecture de colonne (#365 : sous une liste plus courte que
# ses noms, x$sexe arrête R) ; un objet qui n'est pas une liste (vecteur
# atomique classé table_reference) va à (4), sans lecture par `$` ; (4) reconstruction par table_reference() sur le
# data.frame nu des colonnes et les métadonnées lues dans les attributs (un
# attribut absent est passé NULL, que le constructeur refuse ; une erreur R du
# data.frame nu, par exemple sur une colonne de classe « bytes », vaut objet
# non reconstructible, #253) ; (5) identical() à la reconstruction (ordre
# canonique, valeurs contrôlées, attributs).
etat_table_reference <- function(x) {
  constat <- function(texte, lu, attendu, motif = NA_character_)
    list(constat = texte, lu = lu, attendu = attendu, motif_constructeur = motif)
  modifie <- formuler("objet modifié après table_reference()")
  classe_attendue <- c("table_reference", "data.frame")
  if (!identical(attr(x, "class", exact = TRUE), classe_attendue))
    return(constat(formuler("objet de classe %s au lieu de table_reference", paste(citer(class(x)), collapse = "/")),
                   class(x), classe_attendue))
  colonnes <- attr(x, "names", exact = TRUE)
  axe <- axe_temporel_table(x)
  if (!identical(colonnes, c("age", "sexe", "qx", if (!is.na(axe)) axe)))
    return(constat(modifie, colonnes, "age, sexe, qx [, annee ou generation] (colonnes de table_reference())"))
  if (is.list(x) && !colonnes_lues(x)$coherente)
    return(constat(modifie, "data.frame nu non reconstructible", "colonnes de table_reference()"))
  r <- tryCatch({
    nu <- data.frame(lapply(stats::setNames(colonnes, colonnes), function(n) .subset2(x, n)),
                     stringsAsFactors = FALSE)
    table_reference(nu, attr(x, "nom", exact = TRUE), attr(x, "statut", exact = TRUE),
                    attr(x, "source", exact = TRUE), attr(x, "parametres", exact = TRUE),
                    attr(x, "forme_origine", exact = TRUE))
  }, refus_tablexp = function(e) e, error = function(e) NULL)
  if (is.null(r)) return(constat(modifie, "data.frame nu non reconstructible", "colonnes de table_reference()"))
  if (inherits(r, "refus_tablexp"))
    return(constat(formuler("refusé par table_reference() (motif %s)", citer(r$motif)), r$motif, "aucun refus",
                   motif = r$motif))
  if (!identical(x, r)) return(constat(modifie, texte_moteur("objet reçu"), "objet reconstruit par table_reference()"))
  NULL
}

# Métadonnées d'une table de référence comparées à celles de la table de même
# nom du catalogue (ecarts_table_catalogue()), dans l'ordre de l'élément de
# fiche (ADR 0015, point 3.1).
METADONNEES_TABLE <- c("nom", "statut", "source", "forme_origine", "parametres")

# Métadonnées METADONNEES_TABLE d'une table `t` rendue par table_reference(),
# lues dans ses attributs (nom exact) : liste nommée dans cet ordre, NULL pour
# un attribut absent. Seule lecture de l'attribut parametres pour cette
# comparaison (ecarts_table_catalogue(), que loi_effective(), module
# simulation, appelle aussi ; elle lit elle-même statut et nom) : un seul site
# de lecture, qui n'est pas une étape de la construction
# (tests/unitaires/test_invariance_parametres_table.R).
metadonnees_table <- function(t)
  stats::setNames(lapply(METADONNEES_TABLE, function(a) attr(t, a, exact = TRUE)), METADONNEES_TABLE)

# Écarts d'une table de statut embarquee à la table de même nom du catalogue
# (`table`, rendue par table_du_catalogue()) : seule règle de cette
# comparaison (#393, option O3, décision P1-a du mainteneur, 30/11/2026),
# lue par ecarts_catalogue() (module construire_table : contrôle 1.3 de la
# construction, avec `x` ; témoin « catalogue » du rejeu, étape 7 bis (d),
# sans `x`) et par loi_effective() (module simulation, avec `x`).
# `meta` : liste portant les champs METADONNEES_TABLE (élément de fiche, ou
# metadonnees_table() de l'objet reçu), comparés par identical() à ceux de
# `table` (metadonnees_table()). `x` : objet reçu, de forme contrôlée par etat_table_reference()
# (types des colonnes canoniques) ; s'il est donné, ses colonnes (age, sexe,
# l'axe temporel lu par axe_temporel_table() s'il est présent, qx, dans cet
# ordre et sous ces noms) sont comparées à celles de `table` par identical()
# par défaut, colonne par colonne, sans les attributs du data.frame : même
# relation que l'égalité des empreintes de table (empreinte_table(), module
# rapport ; 0 et -0 confondus dans les deux, mesuré), un écart de valeurs
# étant désigné par le champ « empreinte ». Sans `x`, les valeurs ne sont pas
# comparées (au rejeu, l'empreinte l'est à l'étape (c)). Rend les champs en
# écart (character(0) sans écart), dans l'ordre de METADONNEES_TABLE puis
# « empreinte ».
ecarts_table_catalogue <- function(meta, table, x = NULL) {
  catalogue <- metadonnees_table(table)
  champ <- METADONNEES_TABLE[!vapply(METADONNEES_TABLE, function(ch) identical(meta[[ch]], catalogue[[ch]]), NA)]
  if (!is.null(x)) {
    colonnes <- function(t) {
      axe <- axe_temporel_table(t)
      c("age", "sexe", if (!is.na(axe)) axe, "qx")
    }
    cx <- colonnes(x)
    egales <- identical(cx, colonnes(table)) &&
      all(vapply(cx, function(n) identical(.subset2(x, n), .subset2(table, n)), NA))
    if (!egales) champ <- c(champ, "empreinte")
  }
  champ
}

# --- tables embarquées (ADR 0018 ; ADR 0015, point 6) -----------------------------

# Déclaration des tables embarquées (ADR 0018, point 1.1) : une ligne par
# table, dans l'ordre du catalogue ; nom au catalogue, identifiant de fichier
# ([a-z0-9_-]+ ; inst/extdata/tables/<identifiant>.csv et
# <identifiant>.provenance.dcf), modalité de sexe déclarée (SEXES_TABLE ;
# le sexe n'est pas lu dans le fichier, point 2.3) et format du fichier
# (entier : 1, ADR 0018, point 2, colonne âge et l_x ; 2, ADR 0019, point 5,
# grille âge × génération), déclaré et non déduit de l'en-tête, sans valeur
# par défaut. Rien n'est embarqué sans y être déclaré : aucun parcours de
# dossier. Ajouter une table modifie ce fichier, donc l'empreinte du code.
# Deux propriétés lues par l'étape comparaison (ADR 0023, point 8.4 ; ADR
# 0018, annotation du 10/12/2026, (b) ; #524), pour qu'aucun nom de table ne
# s'écrive dans `validation` ni dans `rapport` : regle_comparaison, règle
# propre de la table dans la comparaison (NA, ou table_unique : admise sous
# la seule nature rente_viagere et le seul domaine tarif, avec la mention des
# deux lectures, M872) ; designation_sexe, acte qui désigne la table pour les
# assurés de son sexe, choisissant la mention d'une ligne dont le sexe n'est
# pas celui du segment (lecture de regulatory-approfondi du 10/12/2026 sur
# l'ADR 0023, point 8.4) : rente_viagere_2006 (arrêté du 1er août 2006,
# art. 2 : TGF05, TGH05), autres_contrats_2005 (arrêté du 20 décembre 2005,
# art. 5, qui désigne TH 00-02 et TF 00-02 dans la même phrase ; TF 00-02 est
# refusée par le moteur, ADR 0018, point 7.2 : sa valeur est sans effet
# aujourd'hui), NA (aucun acte de désignation retenu). Ni l'une ni
# l'autre n'entre dans tables_embarquees() ni dans le fichier de provenance.
DECLARATIONS_TABLES_EMBARQUEES <- data.frame(
  nom = c("TD 88-90", "TV 88-90", "TH 00-02", "TF 00-02", "TGF05", "TGH05", "Table unique 2024"),
  identifiant = c("td_88-90", "tv_88-90", "th_00-02", "tf_00-02", "tgf05", "tgh05", "table_unique_2024"),
  sexe = c("ensemble", "ensemble", "H", "F", "F", "H", "ensemble"),
  format = c(1L, 1L, 1L, 1L, 2L, 2L, 2L),
  regle_comparaison = c(NA, NA, NA, NA, NA, NA, "table_unique"),
  designation_sexe = c(NA, NA, "autres_contrats_2005", "autres_contrats_2005", "rente_viagere_2006",
                       "rente_viagere_2006", NA),
  stringsAsFactors = FALSE)

# Valeurs admises des deux propriétés (NA compris). DESIGNATION_RENTE_VIAGERE,
# valeur de propriété (non un nom de table) lue par mentions_comparaison()
# (module rapport) pour choisir les mentions des comparaisons de nature rente
# viagère (M891, M892, M897 ; #524).
REGLES_COMPARAISON <- "table_unique"
DESIGNATION_RENTE_VIAGERE <- "rente_viagere_2006"
DESIGNATIONS_SEXE <- c(DESIGNATION_RENTE_VIAGERE, "autres_contrats_2005")

# Propriété `colonne` (regle_comparaison ou designation_sexe) de la table `t`
# (objet table_reference) : lue dans `declarations` (DECLARATIONS_TABLES_EMBARQUEES
# par défaut, injectée par les tests, M247) pour une table de statut
# embarquee, par son nom ; NA_character_ pour toute autre table (importée,
# synthétique : son nom ne peut être celui d'une table du catalogue,
# controler_nom_reserve()) et pour une table embarquée absente de la
# déclaration (refusée avant par le contrôle 1.3). Prédicat unique : aucun
# module ne lit la déclaration autrement (précédent : axe_temporel_table()).
propriete_table_declaree <- function(t, colonne, declarations) {
  if (!identical(attr(t, "statut", exact = TRUE), "embarquee")) return(NA_character_)
  k <- match(attr(t, "nom", exact = TRUE), declarations$nom)
  if (is.na(k) || is.null(declarations[[colonne]])) return(NA_character_)
  as.character(declarations[[colonne]][k])
}
regle_comparaison_table <- function(t, declarations = DECLARATIONS_TABLES_EMBARQUEES)
  propriete_table_declaree(t, "regle_comparaison", declarations)
designation_sexe_table <- function(t, declarations = DECLARATIONS_TABLES_EMBARQUEES)
  propriete_table_declaree(t, "designation_sexe", declarations)

# Axe temporel d'une table embarquée d'après le format déclaré (ADR 0018,
# point 8.1 ; ADR 0019, point 5 ; #286), indexé par le format en texte : 1,
# colonne âge et l_x, table du moment, NA_character_ ; 2, grille âge ×
# génération, "generation" (codage d'AXES_TEMPORELS_TABLE). Seul passage du
# format déclaré à l'axe : le catalogue (tables_embarquees()) le lit sur la
# déclaration, non sur l'objet construit, de sorte qu'il est défini aussi pour
# une table refusée ; un format hors de cette constante est refusé avant, par
# table_du_catalogue() (table_embarquee_illisible) ; un format admis par
# table_du_catalogue() et absent de cette constante est refusé de même par le
# catalogue, avant la lecture de la constante par `[[` (#514).
AXE_TEMPOREL_FORMAT_TABLE_EMBARQUEE <- c("1" = NA_character_, "2" = "generation")

# Dossier des tables embarquées, relatif à la racine des sources ; chemins des
# deux fichiers d'une table (ADR 0018, points 2.1 et 3.1). Le chemin du
# fichier de provenance est la `source` de l'objet construit (ADR 0011,
# annotation du 05/11/2026, (c)).
DOSSIER_TABLES_EMBARQUEES <- "inst/extdata/tables"
fichier_table_embarquee <- function(identifiant) paste0(DOSSIER_TABLES_EMBARQUEES, "/", identifiant, ".csv")
provenance_table_embarquee <- function(identifiant) paste0(DOSSIER_TABLES_EMBARQUEES, "/", identifiant, ".provenance.dcf")

# Lecteur commun des fichiers embarqués déclarés (ADR 0018, point 1.2 ; #288),
# évalué par R CMD INSTALL depuis la racine des sources (répertoire courant ;
# même constat de plateforme qu'EMPREINTE_CODE, R/rapport.R), contrôlé de
# façon permanente par tests/controles/tables_embarquees.R, point (g). Fonctions
# de base seulement : ce fichier est évalué avant R/outils.R (ordre
# alphabétique, sans champ Collate). Garde sur DESCRIPTION comme
# empreinte_sources(), récrite ici (`donnees` n'appelle pas `rapport`).
# `declarations` : data.frame (nom, identifiant, champs) ; `champs` : colonnes
# de la déclaration reprises dans chaque élément, dans cet ordre (NULL si la
# déclaration n'en porte pas). Rend une liste nommée par `nom` ; chaque élément
# porte identifiant, les `champs` et lignes (lignes du fichier, sans analyse,
# ou NULL si le fichier n'a pas pu être lu). Aucune analyse, aucun contrôle,
# aucun refus : l'installation n'échoue jamais du fait d'un fichier (M70).
# Seule lecture des fichiers de tables ; lire_tables_embarquees() et
# lire_decalages_embarques() n'y ajoutent que leurs champs.
lire_fichiers_embarques <- function(racine, declarations, champs) {
  description <- file.path(racine, "DESCRIPTION")
  paquet <- if (file.exists(description))
    tryCatch(read.dcf(description, fields = "Package")[1L, 1L], error = function(e) NA_character_)
  sources <- identical(unname(paquet), "tablexp")
  catalogue <- lapply(seq_len(nrow(declarations)), function(k) {
    f <- file.path(racine, fichier_table_embarquee(declarations$identifiant[k]))
    lignes <- if (sources && file.exists(f))
      tryCatch(readLines(f, warn = FALSE), error = function(e) NULL, warning = function(w) NULL)
    declares <- lapply(champs, function(ch) declarations[[ch]][k])
    names(declares) <- champs
    c(list(identifiant = declarations$identifiant[k]), declares, list(lignes = lignes))
  })
  names(catalogue) <- declarations$nom
  catalogue
}

# Lecture du contenu des tables déclarées (ADR 0018, point 1.2) : élément
# (identifiant, sexe, format, lignes) ; format est celui de la déclaration,
# NULL si elle n'en porte pas.
lire_tables_embarquees <- function(racine, declarations)
  lire_fichiers_embarques(racine, declarations, c("sexe", "format"))

# Catalogue des tables embarquées (ADR 0018, point 1.2) : contenus lus à
# l'installation, rangés dans la base de chargement différé ; à l'exécution,
# aucun fichier n'est ouvert (E4.4). L'objet table_reference est construit à
# l'appel, par table_du_catalogue().
TABLES_EMBARQUEES <- lire_tables_embarquees(".", DECLARATIONS_TABLES_EMBARQUEES)

# Ligne de valeurs du format 1 (ADR 0018, point 2.2) : âge et l_x entiers en
# chiffres seuls (0, ou un chiffre non nul suivi de chiffres ; au plus quinze
# chiffres), séparés par une virgule, sans espace.
EN_TETE_TABLE_EMBARQUEE <- "age,lx"
MOTIF_LIGNE_TABLE_EMBARQUEE <- "^(0|[1-9][0-9]{0,14}),(0|[1-9][0-9]{0,14})$"
# Format 2 (ADR 0019, point 5.2) : entier en chiffres seuls (âge, génération,
# l_x), cellule de la grille (l_x entier, ou « - » pour une cellule imprimée
# sans valeur).
MOTIF_ENTIER_TABLE_EMBARQUEE <- "^(0|[1-9][0-9]{0,14})$"
MOTIF_CELLULE_TABLE_EMBARQUEE <- "^(0|[1-9][0-9]{0,14}|-)$"

# Analyse du contenu `l` (lignes lues à l'installation) d'une table embarquée
# au format 1 (ADR 0018, point 2.2), par découpage de chaînes, sans connexion
# ni évaluation : rend list(age, lx) (doubles), ou refuse
# (table_embarquee_illisible : fichier et première ligne en défaut cités) —
# en-tête, ligne de valeurs, âges croissants et consécutifs, âge au plus
# .Machine$integer.max. `nom`, `fichier` : cités par le refus.
analyser_table_format1 <- function(l, nom, fichier) {
  # Première ligne en défaut (0 : aucune), raison et ligne lue, dans l'ordre :
  # en-tête, présence d'une ligne de valeurs, forme de chaque ligne, suite des
  # âges.
  ligne <- 0L
  lu <- NULL
  if (!length(l)) {
    ligne <- 1L
    raison <- formuler("fichier vide, sans en-tête « age,lx »")
  } else if (!identical(l[1L], EN_TETE_TABLE_EMBARQUEE)) {
    ligne <- 1L
    raison <- formuler("en-tête « %s » au lieu de « age,lx »", citer(l[1L]))
    lu <- l[1L]
  } else if (length(l) < 2L) {
    ligne <- 2L
    raison <- formuler("aucune ligne de valeurs après l'en-tête")
  } else {
    corps <- l[-1L]
    mal_formee <- which(!grepl(MOTIF_LIGNE_TABLE_EMBARQUEE, corps, useBytes = TRUE))
    if (length(mal_formee)) {
      ligne <- mal_formee[1L] + 1L
      raison <- formuler("ligne « %s » mal formée", citer(corps[mal_formee[1L]]))
      lu <- corps[mal_formee[1L]]
    } else {
      morceaux <- strsplit(corps, ",", fixed = TRUE)
      age <- as.double(vapply(morceaux, function(m) m[1L], ""))
      lx <- as.double(vapply(morceaux, function(m) m[2L], ""))
      # Première ligne en défaut sur la suite des âges ; pour cette ligne, un
      # âge au-delà de .Machine$integer.max a sa raison propre, testée avant
      # celle de la suite.
      hors_suite <- which(age != age[1L] + seq_along(age) - 1L | age > .Machine$integer.max)
      if (length(hors_suite)) {
        j <- hors_suite[1L]
        ligne <- j + 1L
        raison <- if (age[j] > .Machine$integer.max)
          formuler("âge « %s » supérieur au plus grand entier du moteur (%d)", citer(morceaux[[j]][1L]),
                   .Machine$integer.max)
        else
          formuler("âge %s hors de la suite croissante et consécutive commencée à l'âge %s",
                   citer(morceaux[[j]][1L]), citer(morceaux[[1L]][1L]))
        lu <- corps[j]
      }
    }
  }
  if (ligne > 0L)
    refuser("donnees", "table_embarquee_illisible",
            formuler(paste("Table embarquée « %s » : fichier %s, ligne %d, %s. Le contenu lu à l'installation n'est",
                           "pas au format des tables embarquées (en-tête « age,lx », puis une ligne « <âge>,<l_x> »",
                           "par âge, entiers en chiffres seuls, âges croissants et consécutifs) ; réinstaller le",
                           "package depuis des sources intactes."),
                     citer(nom), citer(fichier), ligne, raison),
            list(nom = nom, fichier = fichier, ligne = ligne, lu = lu))
  list(age = age, lx = lx)
}

# Analyse du contenu `l` d'une table embarquée au format 2 (ADR 0019,
# point 5.2 ; grille âge × génération), par découpage de chaînes, sans
# connexion ni évaluation : rend list(age, generation, lx) (doubles), une
# entrée par cellule à valeur (une cellule « - » ne donne rien, une cellule
# « 0 » donne une entrée), ou refuse (table_embarquee_illisible ; fichier,
# première ligne en défaut et, pour une cellule ou une génération, la
# génération citée ; details$generation, NA sinon). Ordre des contrôles :
# en-tête (« age », puis les générations, entiers en chiffres seuls,
# croissantes et consécutives, au plus .Machine$integer.max) ; une ligne de
# valeurs au moins ; forme de chaque ligne (une cellule par génération, âge
# en chiffres seuls, chaque cellule l_x entier ou « - ») ; suite des âges ;
# ligne sans aucune valeur ; génération sans aucune valeur (visa d'actuary
# de la question 5 de l'ADR 0019, condition 1). Découpage par
# strsplit(paste0(s, ",."), ...) puis retrait du dernier morceau : une
# cellule vide finale (« 60,10, ») est gardée, puis refusée ; useBytes : une
# ligne non UTF-8 ne lève pas d'erreur R. Un « - » entre deux valeurs d'une
# même génération, une hausse des l_x, sont refusés par table_reference()
# (point 5.4), pas ici.
analyser_table_format2 <- function(l, nom, fichier) {
  ligne <- 0L
  lu <- NULL
  generation <- NA_integer_
  champs <- lapply(strsplit(paste0(l, ",."), ",", fixed = TRUE, useBytes = TRUE), function(v) v[-length(v)])
  if (!length(l)) {
    ligne <- 1L
    raison <- formuler("fichier vide, sans en-t\u00eate \u00ab age,<g_1>,\u2026,<g_n> \u00bb")
  } else if (!identical(champs[[1L]][1L], "age") || length(champs[[1L]]) < 2L ||
             !all(grepl(MOTIF_ENTIER_TABLE_EMBARQUEE, champs[[1L]][-1L], useBytes = TRUE))) {
    ligne <- 1L
    raison <- formuler("en-t\u00eate \u00ab %s \u00bb au lieu de \u00ab age,<g_1>,\u2026,<g_n> \u00bb (g\u00e9n\u00e9rations enti\u00e8res en chiffres seuls)",
                       citer(l[1L]))
    lu <- l[1L]
  } else {
    g_txt <- champs[[1L]][-1L]
    g <- as.double(g_txt)
    n <- length(g)
    hors_suite <- which(g != g[1L] + seq_along(g) - 1L | g > .Machine$integer.max)
    if (length(hors_suite)) {
      j <- hors_suite[1L]
      ligne <- 1L
      raison <- if (g[j] > .Machine$integer.max)
        formuler("génération « %s » supérieure au plus grand entier du moteur (%d)", citer(g_txt[j]),
                 .Machine$integer.max)
      else
        formuler("génération %s hors de la suite croissante et consécutive commencée à la génération %s",
                 citer(g_txt[j]), citer(g_txt[1L]))
      lu <- l[1L]
    } else if (length(l) < 2L) {
      ligne <- 2L
      raison <- formuler("aucune ligne de valeurs après l'en-tête")
    } else {
      corps <- champs[-1L]
      nb <- lengths(corps)
      # Lecture vectorisée (#288) : les cellules de toutes les lignes mises à
      # plat, avec la ligne et le rang de chacune, un seul grepl() par motif.
      plat <- unlist(corps, use.names = FALSE)
      de_ligne <- rep.int(seq_along(corps), nb)
      rang <- sequence(nb)
      age_forme <- logical(length(corps))
      age_forme[nb >= 1L] <- grepl(MOTIF_ENTIER_TABLE_EMBARQUEE, plat[rang == 1L], useBytes = TRUE)
      # Première cellule mal formée de chaque ligne au bon nombre de cellules
      # (0 : aucune).
      cellule <- integer(length(corps))
      mal <- which(rang >= 2L & (nb == n + 1L)[de_ligne] & !grepl(MOTIF_CELLULE_TABLE_EMBARQUEE, plat, useBytes = TRUE))
      premiere <- mal[!duplicated(de_ligne[mal])]
      cellule[de_ligne[premiere]] <- rang[premiere] - 1L
      mal_formee <- which(nb != n + 1L | !age_forme | cellule > 0L)
      if (length(mal_formee)) {
        j <- mal_formee[1L]
        ligne <- j + 1L
        lu <- l[j + 1L]
        if (nb[j] != n + 1L) {
          raison <- formuler("ligne « %s » à %d cellule(s) de valeurs au lieu de %d (une par génération)",
                             citer(l[j + 1L]), max(nb[j] - 1L, 0L), n)
        } else if (!age_forme[j]) {
          raison <- formuler("ligne « %s » mal formée (âge)", citer(l[j + 1L]))
        } else {
          generation <- as.integer(g[cellule[j]])
          raison <- formuler("ligne « %s », cellule de la génération %d mal formée (l_x entier en chiffres seuls, ou « - »)",
                             citer(l[j + 1L]), generation)
        }
      } else {
        age_txt <- plat[rang == 1L]
        age <- as.double(age_txt)
        hors_suite <- which(age != age[1L] + seq_along(age) - 1L | age > .Machine$integer.max)
        if (length(hors_suite)) {
          j <- hors_suite[1L]
          ligne <- j + 1L
          raison <- if (age[j] > .Machine$integer.max)
            formuler("âge « %s » supérieur au plus grand entier du moteur (%d)", citer(age_txt[j]), .Machine$integer.max)
          else
            formuler("âge %s hors de la suite croissante et consécutive commencée à l'âge %s",
                     citer(age_txt[j]), citer(age_txt[1L]))
          lu <- l[j + 1L]
        } else {
          grille <- matrix(plat[rang >= 2L], nrow = length(corps), byrow = TRUE)
          valeur <- grille != "-"
          sans_valeur <- which(rowSums(valeur) == 0L)
          generation_vide <- which(colSums(valeur) == 0L)
          if (length(sans_valeur)) {
            j <- sans_valeur[1L]
            ligne <- j + 1L
            raison <- formuler(paste("ligne sans valeur (âge %d : aucune génération n'y porte de l_x ; une ligne",
                                     "imprimée sans valeur n'est pas transcrite)"), as.integer(age[j]))
            lu <- l[j + 1L]
          } else if (length(generation_vide)) {
            ligne <- 1L
            generation <- as.integer(g[generation_vide[1L]])
            raison <- formuler("génération %d sans valeur (aucun âge n'y porte de l_x)", generation)
            lu <- l[1L]
          }
        }
      }
    }
  }
  if (ligne > 0L)
    refuser("donnees", "table_embarquee_illisible",
            formuler(paste("Table embarqu\u00e9e \u00ab %s \u00bb : fichier %s, ligne %d, %s. Le contenu lu \u00e0 l'installation n'est",
                           "pas au format 2 des tables embarqu\u00e9es (en-t\u00eate \u00ab age,<g_1>,\u2026,<g_n> \u00bb, g\u00e9n\u00e9rations",
                           "croissantes et cons\u00e9cutives, puis une ligne \u00ab <\u00e2ge>,<c_1>,\u2026,<c_n> \u00bb par \u00e2ge, \u00e2ges",
                           "croissants et cons\u00e9cutifs, une cellule par g\u00e9n\u00e9ration : l_x entier en chiffres seuls, ou",
                           "\u00ab - \u00bb sans valeur ; au moins une valeur par ligne et par g\u00e9n\u00e9ration) ; r\u00e9installer le",
                           "package depuis des sources intactes."),
                     citer(nom), citer(fichier), ligne, raison),
            list(nom = nom, fichier = fichier, ligne = ligne, lu = lu, generation = generation))
  k <- which(valeur)  # ordre colonne : génération, puis âge
  list(age = age[(k - 1L) %% length(age) + 1L], generation = g[(k - 1L) %/% length(age) + 1L],
       lx = as.double(grille[k]))
}

# Table embarquée de nom `nom` construite à l'appel (ADR 0018, point 1.3) à
# partir de son contenu dans `catalogue` (TABLES_EMBARQUEES par défaut,
# injecté par les tests, M247). Refuse (module donnees) : un nom absent
# (table_embarquee_absente) ; un contenu non lu, un format déclaré absent ou
# autre que 1 ou 2, ou un contenu hors de son format
# (table_embarquee_illisible, par analyser_table_format1() ou
# analyser_table_format2() ; ADR 0019, point 5.1 : le format est celui de la
# déclaration, un en-tête d'un autre format est refusé). La table est ensuite
# contrôlée et convertie par table_reference(..., forme_origine = "lx"), avec
# la colonne generation au format 2, dont un refus (par exemple
# table_lx_non_decroissants, ou table_ages_non_contigus pour un « - » entre
# deux valeurs d'une génération) remonte tel quel, sans enveloppe (ADR 0018,
# point 7.2 ; ADR 0019, point 5.4).
table_du_catalogue <- function(nom, catalogue = TABLES_EMBARQUEES) {
  noms <- attr(catalogue, "names", exact = TRUE)
  if (is.null(noms)) noms <- character(0)
  if (!chaine_unique(nom) || !(nom %in% noms))
    refuser("donnees", "table_embarquee_absente",
            formuler("Table embarquée « %s » : ce package n'embarque aucune table de ce nom (tables embarquées : %s).",
                     if (chaine_unique(nom)) citer(nom) else formuler("nom illisible"),
                     if (length(noms)) liste_guillemets(noms) else formuler("aucune")),
            list(lu = nom, attendu = noms))
  e <- catalogue[[nom]]
  fichier <- fichier_table_embarquee(e[["identifiant"]])
  l <- e[["lignes"]]
  if (is.null(l))
    refuser("donnees", "table_embarquee_illisible",
            formuler(paste("Table embarquée « %s » : fichier %s non lu à l'installation du package (fichier absent",
                           "ou illisible) ; réinstaller le package depuis ses sources."),
                     citer(nom), citer(fichier)),
            list(nom = nom, fichier = fichier, ligne = NA_integer_, lu = NULL))
  format_declare <- e[["format"]]
  d <- if (identical(format_declare, 1L)) analyser_table_format1(l, nom, fichier)
       else if (identical(format_declare, 2L)) analyser_table_format2(l, nom, fichier)
       else refuser("donnees", "table_embarquee_illisible",
                    formuler(paste("Table embarquée « %s » : format déclaré %s, au lieu de 1 ou 2 (entier) ;",
                                   "réinstaller le package depuis des sources intactes."),
                             citer(nom),
                             if (is.null(format_declare)) formuler("absent")
                             else formuler("« %s »", citer(paste(format_declare, collapse = ", ")))),
                    list(nom = nom, fichier = fichier, ligne = NA_integer_, lu = NULL))
  x <- data.frame(age = as.integer(d$age), sexe = rep(e[["sexe"]], length(d$age)), lx = d$lx, stringsAsFactors = FALSE)
  if (!is.null(d$generation)) x$generation <- as.integer(d$generation)
  table_reference(x, nom, "embarquee", provenance_table_embarquee(e[["identifiant"]]), forme_origine = "lx")
}

# Table embarquée de nom `nom` (ADR 0015, point 6.2 ; ADR 0018, point 1.3),
# objet table_reference construit à l'appel à partir du contenu lu à
# l'installation ; refuse (module donnees) un nom absent du catalogue, ou qui
# n'est pas une chaîne unique, un contenu illisible, et lève tel quel le refus
# de table_reference() d'une table refusée (TF 00-02, ADR 0018, point 7.2).
# Exportée (appelants : application, tiers qui rejoue).
table_embarquee <- function(nom) table_du_catalogue(nom)

# --- décalages d'âge (ADR 0019, point 6 ; #273) -----------------------------------

# Colonnes d'un objet decalages_age, dans l'ordre (ADR 0019, point 6.1) ;
# en-tête du format 3 du fichier (point 6.2) ; ligne d'une bande : âge
# minimal, âge maximal (vide pour la bande ouverte) et décalage, entiers en
# chiffres seuls (au plus quinze chiffres), décalage écrit 0, -n ou n (ni
# « + », ni « -0 », ni espace).
COLONNES_DECALAGES <- c("age_min", "age_max", "decalage")
EN_TETE_DECALAGES_EMBARQUES <- "age_min,age_max,decalage"
MOTIF_LIGNE_DECALAGES_EMBARQUES <- "^(0|[1-9][0-9]{0,14}),(0|[1-9][0-9]{0,14})?,(0|-?[1-9][0-9]{0,14})$"

# Bandes citées sous leur forme imprimée (spécification d'actuary de #273,
# § 1.3) : « [a ; b] », ou « a et plus » pour la bande ouverte (age_max NA).
# Rend un vecteur de chaînes, une par bande. Aide de message
# (tests/controles/messages_refus.R, AIDES).
bandes_citees <- function(age_min, age_max)
  ifelse(is.na(age_max), formuler("%d et plus", age_min), formuler("[%d ; %d]", age_min, age_max))

# Fin d'une liste de `total` bandes ou paires citées, dont au plus
# NB_LIGNES_CITEES le sont : le total au-delà (même formule que
# table_ages_non_contigus), rien sinon. Aide de message.
complement_citees <- function(total)
  if (total > NB_LIGNES_CITEES) formuler(" \u2026 (%d en tout ; liste compl\u00e8te dans les d\u00e9tails du refus)", total) else ""

# Construit l'objet des décalages d'âge d'une table (classe S3
# `decalages_age` sur un data.frame age_min, age_max, decalage, integer ;
# ADR 0019, point 6.1 ; spécification d'actuary de #273, § 1). Ce n'est pas un
# table_reference. Refuse (module donnees), dans l'ordre : nom, table ou source
# qui n'est pas une chaîne unique non vide, ou d'encodage « bytes »
# (decalages_nom_manquant) ; x qui n'est pas un data.frame, sans ligne, ou aux
# noms de colonnes en double (decalages_mal_formes) ; colonnes manquantes ou
# inconnues ; colonnes mal typées (age_min : entier >= 0 sans NA ; age_max :
# entier >= 0, NA admis ; decalage : entier relatif sans NA ; valeur absolue
# au plus .Machine$integer.max) ; bande fermée inversée ; bande ouverte
# absente, multiple ou qui n'est pas la dernière ; bandes chevauchantes (un
# doublon d'age_min compte) ; bandes non contiguës. Ne corrige rien d'autre
# que la forme : colonnes converties en integer (un double à valeur entière
# et -0 donnent le même objet), lignes triées par age_min croissant (puis
# bande ouverte en dernier : l'ordre, donc le refus et ses details, ne
# dépendent pas de l'ordre reçu), noms de lignes automatiques. Aucune
# propriété des valeurs n'est exigée (signe, monotonie) ; rien n'est supposé
# sous la première borne. Les bandes sont citées sous leur forme imprimée
# (bandes_citees()). Attributs : nom, table (nom au catalogue de la table
# visée), source (chemin du fichier de provenance), hors de l'empreinte
# (empreinte_decalages(), R/rapport.R).
decalages_age <- function(x, nom, table, source) {
  arguments <- list(nom = nom, table = table, source = source)
  for (a in names(arguments)) {
    v <- arguments[[a]]
    if (!chaine_unique(v) || Encoding(v) == "bytes")
      refuser("donnees", "decalages_nom_manquant",
              formuler(paste("Décalages d'âge : l'argument « %s » (nom des décalages, nom au catalogue de la table",
                             "visée, ou source) doit être une chaîne non vide, sans attribut, d'encodage autre que",
                             "« bytes »."), citer(a)),
              list(argument = a))
  }
  nom_cite <- citer(nom)
  if (classe_bytes(x) || !is.data.frame(x))
    refuser("donnees", "decalages_mal_formes",
            formuler("Décalages d'âge « %s » : un data.frame est attendu (colonnes age_min, age_max, decalage).",
                     nom_cite))
  noms <- attr(x, "names", exact = TRUE)
  if (anyDuplicated(noms))
    refuser("donnees", "decalages_mal_formes",
            formuler("Décalages d'âge « %s » : colonne(s) en double %s.", nom_cite,
                     liste_guillemets(unique(noms[duplicated(noms)]))),
            list(colonne = unique(noms[duplicated(noms)])))
  if (!nrow(x))
    refuser("donnees", "decalages_mal_formes", formuler("Décalages d'âge « %s » : aucune bande.", nom_cite))
  manquantes <- setdiff(COLONNES_DECALAGES, noms)
  if (length(manquantes))
    refuser("donnees", "decalages_colonne_manquante",
            formuler("Décalages d'âge « %s » : colonne(s) manquante(s) %s (colonnes : age_min, age_max, decalage).",
                     nom_cite, liste_guillemets(manquantes)),
            list(colonne = manquantes))
  en_trop <- setdiff(noms, COLONNES_DECALAGES)
  if (length(en_trop))
    refuser("donnees", "decalages_colonne_inconnue",
            formuler("Décalages d'âge « %s » : colonne(s) inconnue(s) %s (colonnes : age_min, age_max, decalage).",
                     nom_cite, liste_guillemets(en_trop)),
            list(colonne = en_trop))
  # Entier dans la plage des integer de R : un double entier au-delà
  # deviendrait NA par as.integer().
  dans_plage <- function(v) { v <- v[!is.na(v)]; !is.double(v) || all(abs(v) <= .Machine$integer.max) }
  amin <- x[["age_min"]]; amax <- x[["age_max"]]; dec <- x[["decalage"]]
  # age_max logique entièrement manquant (NA d'un data.frame écrit à la main,
  # une seule bande ouverte) : manquant admis, lu en NA_integer_ ; tout autre
  # logique reste mal typé.
  if (is.logical(amax) && !is.object(amax) && is.null(attr(amax, "dim", exact = TRUE)) && all(is.na(amax)))
    amax <- rep(NA_integer_, length(amax))
  mal_typees <- c(
    age_min = !type_conforme(amin, "entier_positif") || anyNA(amin) || !dans_plage(amin),
    age_max = !type_conforme(amax, "entier_positif") || !dans_plage(amax),
    decalage = !type_conforme(dec, "entier") || anyNA(dec) || !dans_plage(dec))
  if (any(mal_typees))
    refuser("donnees", "decalages_colonne_mal_typee",
            formuler(paste("Décalages d'âge « %s » : colonne(s) mal typée(s) ou avec valeur manquante %s (age_min :",
                           "entier >= 0 ; age_max : entier >= 0, manquant pour la bande ouverte seule ; decalage :",
                           "entier relatif ; valeurs au plus %d en valeur absolue)."),
                     nom_cite, liste_guillemets(names(mal_typees)[mal_typees]), .Machine$integer.max),
            list(colonne = names(mal_typees)[mal_typees]))
  amin <- as.integer(amin); amax <- as.integer(amax); dec <- as.integer(dec)
  # Ordre canonique : age_min croissant, bande ouverte après une bande fermée
  # de même age_min, puis age_max et decalage ; tri radix, indépendant de la
  # locale. Seules des lignes identiques restent à égalité.
  o <- order(amin, is.na(amax), amax, dec, method = "radix")
  amin <- amin[o]; amax <- amax[o]; dec <- dec[o]
  n <- length(o)
  # Bandes citées : au plus NB_LIGNES_CITEES (k), puis le total
  # (complement_citees()) ; details complets.
  inversees <- which(!is.na(amax) & amin > amax)
  if (length(inversees)) {
    k <- utils::head(inversees, NB_LIGNES_CITEES)
    refuser("donnees", "decalages_bande_inversee",
            formuler("Décalages d'âge « %s » : bande(s) dont l'âge minimal dépasse l'âge maximal : %s%s.", nom_cite,
                     paste(bandes_citees(amin[k], amax[k]), collapse = ", "), complement_citees(length(inversees))),
            list(bandes = bandes_citees(amin[inversees], amax[inversees]), age_min = amin[inversees],
                 age_max = amax[inversees]))
  }
  ouvertes <- which(is.na(amax))
  if (!identical(ouvertes, n)) {
    k <- utils::head(ouvertes, NB_LIGNES_CITEES)
    refuser("donnees", "decalages_bande_ouverte",
            formuler(paste("Décalages d'âge « %s » : %s ; une seule bande est ouverte (« n et plus », age_max",
                           "manquant), la dernière."),
                     nom_cite,
                     if (!length(ouvertes))
                       formuler("aucune bande ouverte, la dernière bande est « %s »", bandes_citees(amin[n], amax[n]))
                     else if (length(ouvertes) > 1L)
                       formuler("%d bandes ouvertes (%s%s)", length(ouvertes),
                                paste(bandes_citees(amin[k], amax[k]), collapse = ", "),
                                complement_citees(length(ouvertes)))
                     else formuler("la bande ouverte « %s » n'est pas la dernière (bande suivante : « %s »)",
                                   bandes_citees(amin[ouvertes], amax[ouvertes]),
                                   bandes_citees(amin[ouvertes + 1L], amax[ouvertes + 1L]))),
            list(bandes = if (length(ouvertes)) bandes_citees(amin[ouvertes], amax[ouvertes])
                          else bandes_citees(amin[n], amax[n])))
  }
  # Paires de bandes consécutives dans l'ordre canonique (j >= 2) ; age_max
  # de la précédente non manquant (seule la dernière est ouverte). Écart sans
  # integer + 1 : amin et amax sont >= 0, la différence ne déborde pas.
  j <- seq_len(n)[-1L]
  chevauchantes <- j[amin[j] <= amax[j - 1L]]
  if (length(chevauchantes)) {
    k <- utils::head(chevauchantes, NB_LIGNES_CITEES)
    refuser("donnees", "decalages_bandes_chevauchantes",
            formuler("Décalages d'âge « %s » : bandes chevauchantes %s%s.", nom_cite,
                     paste(formuler("« %s » et « %s »", bandes_citees(amin[k - 1L], amax[k - 1L]), bandes_citees(amin[k], amax[k])),
                           collapse = ", "),
                     complement_citees(length(chevauchantes))),
            list(bandes = bandes_citees(amin[chevauchantes - 1L], amax[chevauchantes - 1L]),
                 bandes_suivantes = bandes_citees(amin[chevauchantes], amax[chevauchantes])))
  }
  trous <- j[amin[j] - amax[j - 1L] > 1L]
  if (length(trous)) {
    k <- utils::head(trous, NB_LIGNES_CITEES)
    refuser("donnees", "decalages_bandes_non_contigues",
            formuler("Décalages d'âge « %s » : bandes non contiguës (âges sans bande) %s%s.", nom_cite,
                     paste(formuler("« %s » et « %s » (âges %d à %d)", bandes_citees(amin[k - 1L], amax[k - 1L]),
                                    bandes_citees(amin[k], amax[k]), amax[k - 1L] + 1L, amin[k] - 1L),
                           collapse = ", "),
                     complement_citees(length(trous))),
            list(bandes = bandes_citees(amin[trous - 1L], amax[trous - 1L]),
                 bandes_suivantes = bandes_citees(amin[trous], amax[trous]), ages_debut = amax[trous - 1L] + 1L,
                 ages_fin = amin[trous] - 1L))
  }
  structure(data.frame(age_min = amin, age_max = amax, decalage = dec),
            class = c("decalages_age", "data.frame"), nom = nom, table = table, source = source)
}

# Déclaration des décalages d'âge embarqués (ADR 0019, point 6.3 ; ADR 0018,
# annotation du 13/11/2026, (a)) : une ligne par objet, dans l'ordre du
# catalogue ; nom au catalogue des décalages, identifiant de fichier
# ([a-z0-9_-]+ ; inst/extdata/tables/<identifiant>.csv au format 3 et
# <identifiant>.provenance.dcf), nom au catalogue de la table visée. Constante
# distincte de DECLARATIONS_TABLES_EMBARQUEES : les décalages n'entrent ni dans
# tables_embarquees(), ni dans table_embarquee(), ni dans la réserve des noms de
# tables. Le nom s'écrit avec l'apostrophe ASCII (U+0027 ; il entre dans la
# fiche et se compare à l'identique, M468, question 6). Il n'est pas ASCII :
# écrit en clair, il prendrait l'encodage de la locale d'installation (octets
# UTF-8 non marqués sous C, puis lus en octets échappés : contrôle (g) en
# échec sous LC_ALL=C ; source réencodée en latin-1 par R CMD INSTALL sous
# une locale latin-1, où iconv(, "UTF-8", "UTF-8") rendait NA et
# decalages_embarques() s'arrêtait, #273). Il s'écrit donc en octets UTF-8
# échappés (ligne ASCII, que R CMD INSTALL ne réencode pas) marqués UTF-8 par
# Encoding<-, fonction de base (ce fichier est évalué avant R/outils.R,
# texte_moteur() n'y est pas encore défini) : nom marqué UTF-8, mêmes octets,
# après installation et lecture sous C, C.UTF-8 et fr_FR.ISO-8859-1
# (contrôle (g) de tests/controles/tables_embarquees.R pour C et C.UTF-8 ;
# tests/controles/locale_latin1.R pour latin-1).
DECLARATIONS_DECALAGES_EMBARQUES <- data.frame(
  nom = local({
    x <- c("D\xc3\xa9calages d'\xc3\xa2ge TF 00-02", "D\xc3\xa9calages d'\xc3\xa2ge TH 00-02")
    Encoding(x) <- "UTF-8"
    x
  }),
  identifiant = c("decalages_tf_00-02", "decalages_th_00-02"),
  table = c("TF 00-02", "TH 00-02"),
  stringsAsFactors = FALSE)

# Lecture du contenu des décalages déclarés, à l'installation, par le lecteur
# commun lire_fichiers_embarques() (ADR 0018, point 1.2 : lignes du fichier,
# sans analyse, NULL si le fichier n'a pas pu être lu ; garde sur DESCRIPTION ;
# aucun refus). Rend une liste nommée par `nom` ; chaque élément porte
# identifiant, table et lignes.
lire_decalages_embarques <- function(racine, declarations)
  lire_fichiers_embarques(racine, declarations, "table")

# Catalogue des décalages embarqués : contenus lus à l'installation (ADR 0019,
# point 6.3) ; l'objet decalages_age est construit à l'appel, par
# decalages_du_catalogue().
DECALAGES_EMBARQUES <- lire_decalages_embarques(".", DECLARATIONS_DECALAGES_EMBARQUES)

# Analyse du contenu `l` (lignes lues à l'installation) de décalages embarqués
# au format 3 (ADR 0019, point 6.2 ; spécification d'actuary de #273, § 2),
# par découpage de chaînes, sans connexion ni évaluation : rend
# list(age_min, age_max, decalage) (doubles ; age_max NA pour un champ vide),
# ou refuse (decalages_embarques_illisibles : fichier, première ligne en
# défaut et raison cités) — en-tête, présence d'une bande, forme de chaque
# ligne, entier au plus .Machine$integer.max en valeur absolue, age_min
# strictement croissant d'une ligne à la suivante (pour une même ligne,
# l'entier hors bornes a sa raison propre, testée d'abord). La structure des
# bandes (age_max vide ailleurs qu'en dernier, trou, chevauchement) est
# refusée par decalages_age(), pas ici. `nom`, `fichier` : cités par le refus.
analyser_decalages_format3 <- function(l, nom, fichier) {
  ligne <- 0L
  lu <- NULL
  if (!length(l)) {
    ligne <- 1L
    raison <- formuler("fichier vide, sans en-tête « age_min,age_max,decalage »")
  } else if (!identical(l[1L], EN_TETE_DECALAGES_EMBARQUES)) {
    ligne <- 1L
    raison <- formuler("en-tête « %s » au lieu de « age_min,age_max,decalage »", citer(l[1L]))
    lu <- l[1L]
  } else if (length(l) < 2L) {
    ligne <- 2L
    raison <- formuler("aucune bande après l'en-tête")
  } else {
    corps <- l[-1L]
    mal_formee <- which(!grepl(MOTIF_LIGNE_DECALAGES_EMBARQUES, corps, useBytes = TRUE))
    if (length(mal_formee)) {
      ligne <- mal_formee[1L] + 1L
      raison <- formuler("ligne « %s » mal formée", citer(corps[mal_formee[1L]]))
      lu <- corps[mal_formee[1L]]
    } else {
      morceaux <- strsplit(corps, ",", fixed = TRUE)
      champ <- function(j) as.double(vapply(morceaux, function(m) if (length(m) >= j && nzchar(m[j])) m[j] else NA_character_, ""))
      age_min <- champ(1L); age_max <- champ(2L); decalage <- champ(3L)
      grand <- abs(age_min) > .Machine$integer.max | (!is.na(age_max) & age_max > .Machine$integer.max) |
        abs(decalage) > .Machine$integer.max
      non_croissant <- c(FALSE, age_min[-1L] <= age_min[-length(age_min)])
      hors <- which(grand | non_croissant)
      if (length(hors)) {
        j <- hors[1L]
        ligne <- j + 1L
        raison <- if (grand[j])
          formuler("ligne « %s » : entier supérieur en valeur absolue au plus grand entier du moteur (%d)",
                   citer(corps[j]), .Machine$integer.max)
        else
          formuler("âge minimal %s non supérieur à celui de la ligne précédente (%s)", citer(morceaux[[j]][1L]),
                   citer(morceaux[[j - 1L]][1L]))
        lu <- corps[j]
      }
    }
  }
  if (ligne > 0L)
    refuser("donnees", "decalages_embarques_illisibles",
            formuler(paste("Décalages d'âge embarqués « %s » : fichier %s, ligne %d, %s. Le contenu lu à l'installation",
                           "n'est pas au format 3 des fichiers embarqués (en-tête « age_min,age_max,decalage », puis",
                           "une ligne « <âge minimal>,<âge maximal>,<décalage> » par bande, âges minimaux croissants,",
                           "entiers en chiffres seuls, âge maximal vide pour la bande ouverte, décalage écrit 0, -n",
                           "ou n) ; réinstaller le package depuis des sources intactes."),
                     citer(nom), citer(fichier), ligne, raison),
            list(nom = nom, fichier = fichier, ligne = ligne, lu = lu))
  list(age_min = age_min, age_max = age_max, decalage = decalage)
}

# Décalages embarqués de nom `nom`, objet decalages_age construit à l'appel
# (ADR 0019, point 6.3) à partir de son contenu dans `catalogue`
# (DECALAGES_EMBARQUES par défaut, injecté par les tests, M247). `nom` est un
# nom du catalogue (appelant : catalogue_decalages_embarques(), R/rapport.R ;
# un autre nom est une erreur de programmation). Refuse
# (decalages_embarques_illisibles) un contenu non lu ou hors du format 3
# (analyser_decalages_format3()) ; un refus de decalages_age() remonte tel
# quel, sans enveloppe. source : chemin du fichier de provenance.
decalages_du_catalogue <- function(nom, catalogue = DECALAGES_EMBARQUES) {
  if (!chaine_unique(nom) || !(nom %in% attr(catalogue, "names", exact = TRUE)))
    stop("decalages_du_catalogue() : nom absent du catalogue des décalages (erreur de programmation).", call. = FALSE)
  e <- catalogue[[nom]]
  fichier <- fichier_table_embarquee(e[["identifiant"]])
  l <- e[["lignes"]]
  if (is.null(l))
    refuser("donnees", "decalages_embarques_illisibles",
            formuler(paste("Décalages d'âge embarqués « %s » : fichier %s non lu à l'installation du package (fichier",
                           "absent ou illisible) ; réinstaller le package depuis ses sources."),
                     citer(nom), citer(fichier)),
            list(nom = nom, fichier = fichier, ligne = NA_integer_, lu = NULL))
  d <- analyser_decalages_format3(l, nom, fichier)
  decalages_age(data.frame(age_min = as.integer(d$age_min), age_max = as.integer(d$age_max),
                           decalage = as.integer(d$decalage)),
                nom, e[["table"]], provenance_table_embarquee(e[["identifiant"]]))
}

# --- décalages d'âge nommés par le plan et q_x décalés (ADR 0023, point 7 ;
# ADR 0019, point 6.6 ; #524) -------------------------------------------------

# Noms de décalages cités par le plan (paramètre decalages de l'étape
# comparaison, valeurs autres que « aucun », de forme déjà contrôlée), dans
# l'ordre reçu : chacun doit être un nom du catalogue `catalogue`
# (DECALAGES_EMBARQUES par défaut, injecté par les tests, M247) ; sinon refus
# decalages_inconnus (module donnees), tous les noms inconnus cités. Les
# décalages n'existent qu'embarqués (ADR 0023, point 2.4). Rend NULL,
# invisible.
controler_decalages_cites <- function(noms, catalogue = DECALAGES_EMBARQUES) {
  connus <- attr(catalogue, "names", exact = TRUE)
  if (is.null(connus)) connus <- character(0)
  inconnus <- unique(noms[!(noms %in% connus)])
  if (length(inconnus))
    refuser("donnees", "decalages_inconnus",
            formuler(paste("Décalages d'âge %s : absents du catalogue des décalages embarqués (décalages embarqués : %s).",
                           "Les décalages d'âge se citent par leur nom au catalogue ; « aucun » déclare qu'aucun",
                           "décalage n'est appliqué."),
                     liste_guillemets(inconnus), if (length(connus)) liste_guillemets(connus) else formuler("aucun")),
            list(decalages = inconnus, attendu = connus))
  invisible(NULL)
}

# q_x décalés d'une table de référence (ADR 0023, point 7.1 ; ADR 0019,
# point 6.6 ; règle de #273, M467, M469 ; E2.17) : q'_x = q_{x + d(x)}, d(x)
# décalage de la bande de l'objet `decalages` (decalages_age()) qui contient
# x, q lus dans `table` (objet table_reference) pour le sexe `sexe`. Ne
# construit aucune table_reference : la table décalée n'a pas d'identité
# propre (empreinte de la table prise avant la transformation, ADR 0011,
# annotation du 05/11/2026, (b) 1 ; empreinte des décalages à part). Refuse
# (module donnees), dans l'ordre :
#   - decalages_table_discordante : `table` n'est pas la table embarquée que
#     les décalages nomment (statut autre que embarquee, table importée
#     comprise, M889 ; ou nom différent de l'attribut table des décalages) ;
#   - decalages_age_hors_bande : âge demandé sous la première bande (aucun
#     décalage défini ; E6 (α), choix du projet : le texte est muet sous
#     16 ans) ;
#   - decalages_hors_domaine : âge demandé dont l'âge décalé x + d(x) est
#     sous le premier âge de la table (aucun q_x ; E7 (α)).
# Un âge dont l'âge décalé dépasse le dernier âge porteur d'un q_x de la
# table n'a pas de q'_x : sa ligne porte qx NA (au-delà du domaine de la
# table décalée, image réciproque de celui de la table ; l'appelant en déduit
# le dernier âge à valeur, ADR 0023, point 7.3). Aucun q'_x n'est extrapolé.
# `ages` : entiers (integer), dans l'ordre reçu ; table sans axe temporel
# (seule TH 00-02 reçoit des décalages, M874 ; une table à axe est refusée
# avant, decalages_table_discordante, la table nommée par les décalages étant
# une table du moment). Rend data.frame(age, qx, age_lu), age_lu = x + d(x).
qx_decales <- function(table, decalages, sexe, ages) {
  nom_d <- attr(decalages, "nom", exact = TRUE)
  table_d <- attr(decalages, "table", exact = TRUE)
  nom_t <- attr(table, "nom", exact = TRUE)
  statut_t <- attr(table, "statut", exact = TRUE)
  if (!identical(statut_t, "embarquee") || !identical(nom_t, table_d) || !is.na(axe_temporel_table(table)))
    refuser("donnees", "decalages_table_discordante",
            formuler(paste("Décalages d'âge « %s » : ils portent sur la table embarquée « %s » ; la table « %s » (statut",
                           "« %s ») n'est pas celle-ci. Les décalages ne s'appliquent qu'à la table embarquée qu'ils",
                           "nomment ; des q_x décalés hors de l'outil entrent comme table importée, sans décalages,",
                           "sous la responsabilité de l'utilisateur (E2.17)."),
                     citer(nom_d), citer(table_d), citer(nom_t), citer(statut_t)),
            list(decalages = nom_d, table = nom_t, statut = statut_t, attendu = table_d))
  premier <- decalages$age_min[1L]
  sous <- unique(ages[ages < premier])
  if (length(sous))
    refuser("donnees", "decalages_age_hors_bande",
            formuler(paste("D\u00e9calages d'\u00e2ge \u00ab %s \u00bb : \u00e2ge(s) %s sous la premi\u00e8re bande (%s) ;",
                           "aucun d\u00e9calage n'y est",
                           "d\u00e9fini et aucun n'est suppos\u00e9 (E6 (\u03b1) : le texte est muet sous cet \u00e2ge)."),
                     citer(nom_d), paste(formuler("%d", utils::head(sous, NB_LIGNES_CITEES)), collapse = ", "),
                     bandes_citees(premier, decalages$age_max[1L])),
            list(decalages = nom_d, ages = sous, age_min = premier))
  bande <- findInterval(ages, decalages$age_min)
  age_lu <- ages + decalages$decalage[bande]
  q_s <- table$qx[table$sexe == sexe]
  a_s <- table$age[table$sexe == sexe]
  dessous <- unique(ages[age_lu < min(a_s)])
  if (length(dessous))
    refuser("donnees", "decalages_hors_domaine",
            formuler(paste("D\u00e9calages d'\u00e2ge \u00ab %s \u00bb appliqu\u00e9s \u00e0 la table \u00ab %s \u00bb (sexe %s) :",
                           "\u00e2ge(s) %s dont l'\u00e2ge d\u00e9cal\u00e9 est sous le premier \u00e2ge de la table (%d) ;",
                           "aucun q_x n'y est lu et aucun n'est extrapol\u00e9",
                           "(E7 (\u03b1))."),
                     citer(nom_d), citer(nom_t), citer(sexe),
                     paste(formuler("%d", utils::head(dessous, NB_LIGNES_CITEES)), collapse = ", "), min(a_s)),
            list(decalages = nom_d, table = nom_t, sexe = sexe, ages = dessous))
  data.frame(age = ages, qx = q_s[match(age_lu, a_s)], age_lu = as.integer(age_lu))
}
