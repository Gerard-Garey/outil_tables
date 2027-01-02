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
#  Extension B59 (étape P4 ; #530, #529, #485 ; méthode d'actuary, handoff de
#  B59, § 2 ; feuille de route, § 1.62, (P) et notes pour (R) (ii) et (iii)) :
#  mode `b59`, classes de tolérance des doubles nouveaux de R25 à R27 et des
#  six clés provisoires de R21 (effet_structure_attendus(_ages)), avant la
#  création de R25 à R27. Plans : ceux de plans_reference() (plans définitifs
#  d'actuary-approfondi de l'étape (R) de B59, visés par le mainteneur le
#  12/12/2026, M941 ; R25 : R18 avec une marge sur q, k = 1 et 1,2 ; R26 :
#  R21 avec une structure déclarée et une marge sur l'intensité, k = 0,9 ;
#  R27 : R23 avec la fermeture Kannisto K1 de TH 00-02 et de la table importée
#  de R8 et une marge neutre) ; la mesure de P4 portait sur les plans
#  provisoires de l'audit structurel (A) de B59, embarqués dans ce script.
#  Objets nominaux recalculés (aucun fichier ; R21 : doubles communs avec
#  tests/reference/R21.tsv contrôlés identiques, les éléments ajoutés par
#  B59 étant des différences de structure attendues). (i) Vingt-trois
#  permutations (GRAINES_PERMUTATION, même permuter(), entrée jeu_reference())
#  de R21, R25, R26 et R27 ; (ii) perturbations à ± 1 ulp (voisin immédiat
#  du double, voisin()) de k (R25 : tous les k, puis les seuls k != 1 ; R26),
#  des effectifs déclarés de R26 (hommes, puis femmes) et des q imprimés de
#  la table importée de R27 (les tables embarquées sont contrôlées contre le
#  catalogue : aucune perturbation sans crochet). Les échos de l'entrée
#  perturbée (paramètre recopié, effectif sommé, q imprimé recopié) sont
#  exclus du maximum de la perturbation et imprimés à part ; les trois écarts
#  de la marge le sont aussi sous la perturbation de k = 1 (marge neutre :
#  écart nul par construction, k = 1 + 1 ulp change le modèle). Restitution :
#  liste des doubles nouveaux (sans classe hors des clés nouvelles), tableau
#  des marges par clé (famille, classe a priori, écart relatif maximal sous
#  permutation et sous perturbation, classe en vigueur dans TOLERANCES,
#  marge, classe proposée : la plus petite classe >= a priori de marge >= 10,
#  1e-10 ou optimisation pour les six clés de R21), position du maximum des
#  clés de classe a priori dépassée, survies en zone fermée (a priori
#  optimisation, avis d'actuary : classe de table/zone_fermee/
#  l_fin_sur_l_raccordement, imprimée en regard), règle absolue des écarts
#  éprouvée par echelle_de(), qx_comparaison (Q-A1, 1e-12) mesurée sur ses
#  lignes calculées, par lecture et par nature de ligne (recopiée : état
#  imprimee ou porteur conjonction ; calculée : les autres),
#  balayage des autres clés des quatre plans (marge < 20). Contrôles (code de
#  sortie non nul sinon) : nominaux reproductibles, doubles nouveaux couverts
#  chacun par une clé nouvelle, aucun double sans classe, aucune différence
#  de structure sous permutation, classe en vigueur = classe proposée pour
#  chaque clé mesurée, balayage sans clé hors périmètre à marge < 10, aucune
#  clé exacte hors périmètre en écart (recopies de q de R25 et R26 jugées
#  sous leurs constats hors plateforme déclarés, ceux de R18 et R21).
#  Hors plateforme de référence : constats de mesure, non bornes démontrées.
#  Étape (5) de B60 (#542) : les trois écarts de la marge sont déclarés dans
#  ECHELLES_ABSOLUES (échelle nulle admise, annotation du 13/12/2026 de l'ADR
#  0009, B3 (a)) ; la section « Écarts » éprouve ces lignes (plus d'hypothèse
#  ajoutée en mémoire) et imprime, par plan et par clé, le rapport maximal
#  |après| / |avant| du nominal (condition de remesure de la réserve
#  d'actuary : plus de 10 à un âge).
#
#  Extension B65 (étape (R) ; #588, #589 ; P3 et P4 acceptés par le
#  mainteneur le 17/12/2026, plan d'actuary-approfondi) : mode `b65`, règle
#  des dix fois (ADR 0009, annotation du 11/11/2026, (b)) sur les 23 clés
#  nouvelles des méthodes brass et glm_reference (CLES_B65) et sur les deux
#  bornes asymptotiques de la table positionnée passées de 1e-12 à 1e-10
#  (CLES_B65_ELARGIES), avant la création de R28 et R29. Plans R28 et R29 lus
#  dans plans_reference() ; objets nominaux recalculés (aucun fichier),
#  contrôlés reproductibles ; vingt-trois permutations des lignes de l'entrée
#  `reference` par graine, graines GRAINES_497 (22301201 à 22301223, déjà
#  déclarées dans tests/controles/graines_admises.csv), même permuter().
#  Restitution : par clé mesurée, classe en vigueur (TOLERANCES de l'arbre),
#  écart relatif maximal |a - b| / max(|a|, |b|) sur les permutations et les
#  deux plans, marge = classe / écart (et, pour les deux clés élargies, marge
#  à l'ancienne classe 1e-12) ; balayage des autres clés des deux plans
#  (marge < 20 ou hors classe). Contrôles (code de sortie non nul sinon) :
#  nominaux reproductibles, aucun double sans classe, chaque clé mesurée
#  portée par un chemin au moins, aucune différence de structure, chaque clé
#  mesurée dans sa classe à marge >= 10 (clé exacte : aucun écart), balayage
#  sans clé hors périmètre à marge < 10 ou hors classe, aucune clé exacte hors
#  périmètre en écart. Hors plateforme de référence : constats de mesure, non
#  bornes démontrées.
#
#  Extension B76 (étape (4d) ; #531 ; ADR 0009, annotation du 28/12/2026, (e)) :
#  mode `b76`, remesure des clés `marge/` et `table/marge/` sur le plan de R36
#  (plans_reference() : plan de R35 avec une marge par quantile), avant la
#  création de son fichier. La
#  permutation des lignes y changerait les tirages du bootstrap (ADR 0028, point
#  5.3) : la mesure perturbe donc les expositions, à tirages inchangés. Chaque
#  colonne double que rend sommer_contributions() (table d'exposition, puis table
#  resommée de chaque réplication) est multipliée, élément par élément, par
#  1 + A u, A amplitude relative (AMPLITUDE_B76 par défaut), u uniforme sur
#  [-1, 1] et indépendant d'un appel à l'autre, sauf exposition_jours, somme de
#  jours entiers, exacte en double précision ; décomptes et poids de tirage
#  inchangés. L'instrument remplace la
#  fonction dans l'espace de noms de la bibliothèque temporaire, le temps d'une
#  construction ; le bruit est tiré sous sous_graine(), sans effet sur le
#  générateur de la construction. Graine de la passe r : GRAINE_BASE_B76 + r
#  (tests/controles/graines_admises.csv). Amplitude : 2e-14, celle de la mesure
#  préalable d'actuary-approfondi (ADR 0009, annotation du 28/12/2026, (e)), soit
#  cinq fois l'écart relatif maximal de l'exposition centrale sous cinq
#  permutations de l'entrée (3,93e-15 ; GRAINES_PERMUTATION), imprimé pour calage.
#  Les marges dépendent peu de l'amplitude : à 4e-15, elles sont du même ordre
#  (2,75 au lieu de 2,29 pour ecart_esperance_vie_abregee à son ancienne échelle),
#  l'arrondi du calcul en aval dominant le bruit injecté. Exception, sans défaut des
#  classes : validation/diagnostics/exposition_hors_plage et
#  lissage/diagnostics/exposition_initiale_hors_plage (classe 1e-14), sommes que le
#  bruit atteint directement et dépasse déjà ; sous vingt-trois permutations, leur
#  écart est d'au plus 2,3e-16 (avis d'actuary-approfondi, 29/12/2026). Restitution : par clé, classe en vigueur, écart maximal,
#  marge = classe / écart, position du maximum ; pour les trois écarts, norme de la
#  règle absolue |a - b| / (2 S) et marges à abs_1e-12 et abs_1e-10 ; conditions de
#  remesure (i) à (iii) des commentaires de TOLERANCES ; balayage des autres clés ;
#  chemins de classe exacte en écart, confrontés aux lignes de R36 de
#  CONSTATS_HORS_PLATEFORME. Contrôles (code de sortie non nul sinon) : nominal
#  reproductible, amplitude nulle identique au nominal, poids de tirage et refus
#  identiques à chaque passe, aucun double sans classe, aucune différence de
#  structure, chaque clé mesurée à marge >= 10. Ce dernier contrôle échouait sur
#  ecart_esperance_vie_abregee, rapporté à esperance_vie_abregee_avant ; l'échelle
#  est esperance_vie_complete_avant depuis la décision du mainteneur du 29/12/2026
#  (M1271 ; ECHELLES_ABSOLUES). Hors plateforme de référence : constats de mesure,
#  non bornes démontrées.
#
#  Extension B78 (préparation de l'étape (R) ; #661 ; ADR 0029, seconde
#  annotation, (ae) et (ai)) : mode `b78`, règle des dix fois sur les 40 clés du
#  suivi d'expérience (clés de TOLERANCES sous `suivi/` et `fiche/plan/suivi/`),
#  plans R37 à R39. La mesure de B78, faite avant la création de R37 et R38,
#  portait sur 39 clés et sur ces deux plans ; s'y ajoutent depuis la clé
#  suivi/parametres/seuil_attendus_regroupement (#667) et le plan R39 (#663 ;
#  TGH05 et TGF05 embarquées, une table par sexe, entrée
#  suivi_generation_reference). Plans de plans_suivi_reference() ; objets
#  nominaux recalculés (aucun fichier), contrôlés reproductibles ; vingt-trois
#  permutations (GRAINES_497, même permuter()) des lignes de l'entrée du suivi et,
#  pour R38, sous la même graine, de l'entrée de R25, dont la construction suivie est
#  alors refaite : l'écart de sa table se propage au suivi. Les quatre écarts O - A
#  et leurs bornes (CLES_B78_ECARTS) s'annulent : jugés à l'échelle des attendus de
#  la même ligne, |a - b| / S, marge à abs_1e-10 (facteur 1), que leur règle absolue
#  soit déclarée dans ECHELLES_ABSOLUES (au commit de création) ou non. Contrôles
#  (code de sortie non nul sinon) : nominaux reproductibles, aucun double sans
#  classe, chaque clé portée par un chemin, aucune différence de structure, chaque
#  clé dans sa classe à marge >= 10 (les quatre écarts : à leur échelle), balayage
#  sans clé hors périmètre à marge < 10, aucune clé exacte en écart. Hors plateforme
#  de référence : constats de mesure, non bornes démontrées.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 recommandée) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/regle_absolue_permutation.R [n | 385 | 430 | 431 | 433 | 497 [m] | b59 | b65 | b76 [a b [A]] | b78]
#  n (facultatif) : nombre de graines lues dans GRAINES_PERMUTATION, dans
#  l'ordre (défaut : les vingt-trois), plans R15 et R16 ; `385` : mode de la
#  mesure (f) 3 de l'annotation du 29/11/2026 ; `430`, `431`, `433` : plan
#  R18, R19 ou R20, vingt-trois graines (extensions #430, #431, #433) ; `497` :
#  plans R21, R22, R9, R10, R11, R18 et R19, clés `table_unique/`, dix clés de #496
#  et clés de #509, vingt-trois graines (extensions #497 et #509) ; m (facultatif, mode `497` seulement) : nombre de
#  graines lues dans l'ordre, de 1 à 23 (essai ; la mesure citée est celle des
#  vingt-trois) ; `b59` : extension B59 ci-dessus, vingt-trois graines ;
#  `b65` : extension B65 ci-dessus, vingt-trois graines (GRAINES_497) ;
#  `b78` : extension B78 ci-dessus, vingt-trois graines (GRAINES_497) ;
#  `b76` : extension B76 ci-dessus, vingt-trois passes ; a et b (facultatifs) :
#  première et dernière passe, pour découper la mesure ; A (facultatif) :
#  amplitude relative du bruit, pour éprouver la linéarité.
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
# Mode b76 (#531) : graine(r) = GRAINE_BASE_B76 + r, r de 1 à 23 ; plage [22554910 ; 22554939] de
# tests/controles/graines_admises.csv. Amplitude relative du bruit des expositions.
GRAINE_BASE_B76 <- 22554910L
N_PASSES_B76 <- 23L
AMPLITUDE_B76 <- 2e-14
args <- commandArgs(trailingOnly = TRUE)
MODE_385 <- length(args) && identical(args[1L], "385")
MODE_497 <- length(args) && identical(args[1L], "497")
MODE_B59 <- length(args) && identical(args[1L], "b59")
MODE_B65 <- length(args) && identical(args[1L], "b65")
MODE_B76 <- length(args) && identical(args[1L], "b76")
MODE_B78 <- length(args) && identical(args[1L], "b78")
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
} else if (MODE_B59) {
  stopifnot(length(args) == 1L)
  graines <- GRAINES_PERMUTATION
} else if (MODE_B65 || MODE_B78) {
  stopifnot(length(args) == 1L)
  graines <- GRAINES_497
} else if (MODE_B76) {
  stopifnot(length(args) %in% c(1L, 3L, 4L), all(grepl("^[0-9]+$", args[-c(1L, 4L)])))
  if (length(args) == 4L) AMPLITUDE_B76 <- as.numeric(args[4L])
  stopifnot(is.finite(AMPLITUDE_B76), AMPLITUDE_B76 > 0, AMPLITUDE_B76 < 1e-10)
  passes <- if (length(args) > 1L) as.integer(args[2:3]) else c(1L, N_PASSES_B76)
  stopifnot(!anyNA(passes), passes[1L] >= 1L, passes[1L] <= passes[2L], passes[2L] <= N_PASSES_B76)
  graines <- GRAINE_BASE_B76 + seq.int(passes[1L], passes[2L])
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
    else if (MODE_B59) "b59 (classes de tolérance des doubles nouveaux de R25 à R27 et des six clés provisoires de R21 ; étape P4 de B59)"
    else if (MODE_B65) "b65 (règle des dix fois sur les 23 clés nouvelles de brass et glm_reference et les deux bornes asymptotiques élargies, plans R28 et R29 ; étape (R) de B65)"
    else if (MODE_B76) "b76 (clés marge/ sur le plan de R36, expositions perturbées à tirages inchangés ; étape (4d) de B76)"
    else if (MODE_B78) "b78 (règle des dix fois sur les 40 clés du suivi d'expérience, plans R37 à R39 ; extension B78, clé de #667 et plan R39 de #663)"
    else "(g) 4 de l'annotation du 26/11/2026", "\n")
if (MODE_B76) {
  cat(sprintf("Graines du bruit des expositions : %s ; amplitude relative : %g ; générateur : sous_graine(), runif()\n",
              paste(graines, collapse = ", "), AMPLITUDE_B76))
} else {
cat("Graines de permutation :", paste(graines, collapse = ", "), "\n")
cat("Générateur des permutations : set.seed(graine, \"Mersenne-Twister\", \"Inversion\", \"Rejection\"), sample.int()\n")
}
if (MODE_497 || MODE_B59 || MODE_B65 || MODE_B76 || MODE_B78) {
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

# --- permutation des lignes et neutralisation des empreintes (tous les modes) ------

# Permutation des lignes de l'entrée sous la graine `graine` (générateur fixé).
permuter <- function(entree, graine) {
  set.seed(graine, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  entree$donnees <- entree$donnees[sample.int(nrow(entree$donnees)), , drop = FALSE]
  rownames(entree$donnees) <- NULL
  entree
}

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

# --- mode b59 : classes de tolérance de R25 à R27 et des six clés de R21 (étape P4 de B59) --------

if (MODE_B59) {
  sys.source(file.path(RACINE, "tests", "mesures", "outils_restitution_permutation.R"), envir = globalenv())
  PR <- plans_reference()
  # Plans de R25 à R27 : plans définitifs de plans_reference() (plans d'actuary-approfondi de l'étape (R) de B59,
  # visés par le mainteneur le 12/12/2026, M941), à la place des plans provisoires de l'audit structurel (A) de B59
  # qu'embarquait la mesure de P4.
  p25 <- PR$R25; p26 <- PR$R26; p27 <- PR$R27
  PLANS_B59 <- list(R21 = PR$R21, R25 = p25, R26 = p26, R27 = p27)
  stopifnot(all(vapply(PLANS_B59, function(p) identical(p$entree, "reference"), NA)))
  ENTREE <- jeu_reference()

  # Classes a priori par famille d'opérations (avis d'actuary, handoff de B59, § 2) des doubles nouveaux de R25 à
  # R27 : exacte (0), 1e-14, 1e-12, optimisation (1e-3) ; survies en zone fermée de la marge : optimisation, classe de
  # table/zone_fermee/l_fin_sur_l_raccordement et de qx_apres (avis d'actuary sur la mesure de P4, C1) ; "ecart" :
  # règle absolue a priori (abs_1e-12), éprouvée ci-dessous, classe relative 1e-12 à défaut.
  A_PRIORI <- list(
    exacte = c("marge/parametres/facteur", "marge/parametres/taux_techniques",
               "marge/facteur", "marge/taux_techniques", "marge/resultat/facteurs/taux",
               paste0("table_unique/resultat/effet_structure_valeur/", c("taux", "effectif_hommes", "effectif_femmes")),
               paste0("table_unique/resultat/effet_structure_valeur_ages/", c("taux", "effectif_hommes", "effectif_femmes")),
               paste0("table_unique/", c("structure_age", "structure_effectif_hommes", "structure_effectif_femmes", "structure_taux")),
               # Échos des mêmes paramètres dans etapes/table_unique/parametres (#485, écho des paramètres effectifs).
               paste0("table_unique/parametres/", c("structure_age", "structure_effectif_hommes", "structure_effectif_femmes",
                                                    "structure_taux")),
               paste0("comparaison/parametres/fermeture_", c("age_raccordement", "age_fin_table", "age_min_ajustement", "age_max_ajustement")),
               paste0("comparaison/fermeture_", c("age_raccordement", "age_fin_table", "age_min_ajustement", "age_max_ajustement")),
               "comparaison/resultat/fermetures/force_terminale", "comparaison/resultat/fermetures/q_avant_raccordement"),
    "1e-14" = "table_unique/resultat/effet_structure_valeur_ages/part_hommes_declaree",
    "1e-12" = c(paste0("marge/resultat/valeurs_marge/", c("esperance_vie_abregee_avant", "esperance_vie_abregee_apres",
                       "esperance_vie_complete_avant", "esperance_vie_complete_apres", "survie_derniere_avant", "survie_derniere_apres")),
                paste0("marge/resultat/facteurs/", c("facteur_avant", "facteur_apres", "rapport")),
                paste0("table_unique/resultat/effet_structure_valeur/", c("valeur_unique", "valeur_par_sexe", "rapport")),
                paste0("table_unique/resultat/effet_structure_valeur_ages/", c("facteur_unique", "facteur_hommes", "facteur_femmes",
                       "survie_derniere_unique", "survie_derniere_hommes", "survie_derniere_femmes", "rapport")),
                paste0("comparaison/resultat/fermetures/", c("ln_b_estime", "c_estime", "r2_centre", "survie_loi_fin_sur_raccordement",
                       "pente_pivot", "courbure", "q_raccordement", "discontinuite"))),
    # facteur_marge : exacte jusqu'à #531, où le facteur peut être calculé (ADR 0009, annotation du 28/12/2026, (c)).
    optimisation = c("table/marge/facteur_marge", "marge/resultat/tables/facteur_marge",
                     "marge/resultat/valeurs_marge/qx_avant", "marge/resultat/valeurs_marge/qx_apres",
                     "table_unique/resultat/effet_structure_valeur_ages/part_hommes_implicite"),
    survie = paste0("marge/resultat/tables/", c("survie_zone_avant", "survie_zone_apres", "survie_porte_a_un_avant", "survie_porte_a_un_apres")),
    ecart = c("marge/resultat/valeurs_marge/ecart_esperance_vie_abregee", "marge/resultat/valeurs_marge/ecart_esperance_vie_complete",
              "marge/resultat/facteurs/ecart"))
  CLES_NOUVELLES <- unlist(A_PRIORI, use.names = FALSE)
  FAMILLE <- setNames(rep(names(A_PRIORI), lengths(A_PRIORI)), CLES_NOUVELLES)
  TOL_A_PRIORI <- setNames(ifelse(FAMILLE %in% names(CLASSES_TOLERANCE), unname(CLASSES_TOLERANCE[FAMILLE]),
                                  ifelse(FAMILLE == "ecart", 1e-12, 1e-3)), CLES_NOUVELLES)
  # Q-A1 (avis d'actuary, C2) : qx_comparaison en 1e-12 ; mesurée sur ses lignes calculées (ni d'état « imprimee », ni de
  # porteur « conjonction ») ; les lignes recopiées (état imprimee, conjonction) sont des échos sous la perturbation des q
  # imprimés, gardées exactes par garde_qx_imprimes() (tests/reference/outils_reference.R).
  CLE_QX_COMPARAISON <- "comparaison/resultat/qx/qx_comparaison"
  # Six clés provisoires de R21 (#485, 73c5ba2) : cible 1e-10 si la marge y est >= 10 (avis d'actuary), sinon optimisation.
  CLES_R21 <- paste0("table_unique/resultat/", rep(c("effet_structure_attendus", "effet_structure_attendus_ages"), each = 3L), "/",
                     c("attendus_unique", "attendus_par_sexe", "rapport_attendus"))
  # Échelles des écarts (règle absolue a priori, facteur 2 : différence de deux opérandes de l'ordre de S).
  ECHELLES_ECARTS <- c("marge/resultat/valeurs_marge/ecart_esperance_vie_abregee" = "esperance_vie_complete_avant",  # M1271 (#531)
                       "marge/resultat/valeurs_marge/ecart_esperance_vie_complete" = "esperance_vie_complete_avant",
                       "marge/resultat/facteurs/ecart" = "facteur_avant")
  stopifnot(!anyDuplicated(CLES_NOUVELLES), !any(CLES_R21 %in% CLES_NOUVELLES), all(CLES_R21 %in% names(TOLERANCES)),
            CLE_QX_COMPARAISON %in% names(TOLERANCES))
  cat(sprintf("Clés nouvelles (a priori) : %d ; familles : %s ; clés de R21 : %d\n", length(CLES_NOUVELLES),
              paste(names(A_PRIORI), lengths(A_PRIORI), collapse = ", "), length(CLES_R21)))

  aplatir_b59 <- function(p, donnees = ENTREE$donnees, tables = tables_du_plan(p))
    aplatir_construction(construire_table(donnees, ENTREE$roles, p$plan, tables_reference = tables))

  # Objets nominaux, recalculés (aucun fichier de R25 à R27) ; R21 : contrôlé contre le fichier commité.
  NOM <- lapply(PLANS_B59, aplatir_b59)
  verifier("b59 : objets nominaux reproductibles (seconde construction identique, chemins, types et valeurs)",
           all(vapply(names(PLANS_B59), function(id) identical(NOM[[id]], aplatir_b59(PLANS_B59[[id]])), NA)))
  # R21.tsv précède B59 (régénération à l'étape (R)) : les éléments ajoutés par B59 sont des différences de structure
  # attendues ; le contrôle porte sur les doubles communs, qui doivent être identiques.
  r21 <- comparer_references(lire_reference(file.path(RACINE, "tests", "reference", "R21.tsv")), NOM$R21)
  d21 <- r21$grandeurs[r21$grandeurs$type == "double", , drop = FALSE]
  cat(sprintf("Contrôle d'entrée, R21 : objet recalculé contre le fichier commité : %d différence(s) de structure (transitions de B59), %d double(s) commun(s), %d non identique(s)\n",
              length(r21$structure), nrow(d21), sum(d21$verdict != "identique")))
  verifier("b59 : R21 recalculé, doubles communs avec le fichier commité identiques (contrôle d'entrée)", nrow(d21) > 0L && all(d21$verdict == "identique"))

  # (a) Liste des doubles nouveaux : doubles de R25 à R27 sans classe sous TOLERANCES privée des clés nouvelles.
  tol_sans <- TOLERANCES[setdiff(names(TOLERANCES), CLES_NOUVELLES)]
  nouveaux <- lapply(NOM[c("R25", "R26", "R27")], doubles_sans_tolerance, tolerances = tol_sans)
  union_nouveaux <- unique(unlist(nouveaux, use.names = FALSE))
  cat(sprintf("\nDoubles nouveaux (sans classe hors des clés nouvelles) : R25 %d, R26 %d, R27 %d ; union : %d chemins\n",
              lengths(nouveaux)[1L], lengths(nouveaux)[2L], lengths(nouveaux)[3L], length(union_nouveaux)))
  cat(paste0("  ", union_nouveaux, collapse = "\n"), "\n")
  cle_nouvelle <- vapply(union_nouveaux, function(c_) tolerance_de(c_, setNames(rep(0, length(CLES_NOUVELLES)), CLES_NOUVELLES))$cle, "")
  verifier("b59 : chaque double nouveau couvert par une clé nouvelle et une seule, chaque clé nouvelle par un chemin au moins",
           !anyNA(cle_nouvelle) && setequal(unname(cle_nouvelle), CLES_NOUVELLES) &&
             !length(unlist(lapply(union_nouveaux, function(c_) tolerance_de(c_, setNames(rep(0, length(CLES_NOUVELLES)), CLES_NOUVELLES))$autres))))
  # Résolution des clés des chemins mesurés : TOLERANCES de l'arbre, complétée des clés nouvelles qui n'y sont pas
  # encore (classe NA : la colonne « en vigueur » l'imprime « AUCUNE »).
  TOL_RESOLUTION <- c(TOLERANCES, setNames(rep(NA_real_, sum(!CLES_NOUVELLES %in% names(TOLERANCES))),
                                           CLES_NOUVELLES[!CLES_NOUVELLES %in% names(TOLERANCES)]))
  sans <- lapply(NOM, doubles_sans_tolerance)
  cat(sprintf("Doubles sans classe sous TOLERANCES (arbre) : %s\n", paste(names(sans), lengths(sans), collapse = ", ")))
  verifier("b59 : aucun double sans classe de tolérance dans R21, R25, R26, R27 (TOLERANCES de l'arbre)", !length(unlist(sans)))

  # Voisin immédiat d'un double positif fini (± 1 ulp), vectorisé ; contrôlé : aucun double entre x et le voisin.
  voisin <- function(x, sens) {
    stopifnot(all(is.finite(x) & x > 0))
    e <- floor(log2(x)); e <- e - (2^e > x); e <- e + (2^(e + 1) <= x)
    u <- 2^(e - 52); u[sens < 0 & x == 2^e] <- u[sens < 0 & x == 2^e] / 2
    y <- x + sens * u
    m <- x + (y - x) / 2
    stopifnot(all(y != x), all(m == x | m == y))
    y
  }
  modifier_plan <- function(p, etape, nom, f) { p$plan$etapes[[etape]][[nom]] <- f(p$plan$etapes[[etape]][[nom]]); p }
  tables_tv <- function(sens) {
    t <- tables_du_plan(p27)
    tv <- t$tv
    t$tv <- tablexp::table_reference(data.frame(age = rep(AGES_TABLE_R8, 2L), sexe = rep(c("H", "F"), each = length(AGES_TABLE_R8)),
                                                qx = voisin(c(QX_TABLE_R8$H, QX_TABLE_R8$F), sens), stringsAsFactors = FALSE),
                                     nom = attr(tv, "nom"), statut = "importee", source = attr(tv, "source"))
    t
  }
  # Perturbations (ii) : k, effectifs déclarés, q imprimés de la table de comparaison importée (tv ; les tables embarquées
  # sont contrôlées contre le catalogue et ne se perturbent pas sans crochet). Échos : clés dont la valeur est l'entrée
  # perturbée elle-même (exactes par nature), exclues du maximum de la perturbation et imprimées à part.
  # R25 porte une marge neutre (k = 1, H) : ses écarts y sont nuls par construction (q_apres = q_avant au bit près) ;
  # k = 1 + 1 ulp en fait une marge non neutre (changement de modèle, non bruit d'arrondi) : les exécutions qui
  # perturbent k = 1 sont exclues pour les trois clés d'écart (motif imprimé), mesurées par « k != 1 ± 1 ulp ».
  ECHOS_K <- c("table/marge/facteur_marge", "marge/parametres/facteur", "marge/facteur", "marge/resultat/tables/facteur_marge")
  hors_neutre <- function(sens) function(v) ifelse(v == 1, v, voisin(v, sens))
  PERTURBATIONS <- list(
    list(plan = "R25", nom = "k + 1 ulp", p = modifier_plan(p25, "marge", "facteur", function(v) voisin(v, 1)),
         echos = c(ECHOS_K, names(ECHELLES_ECARTS))),
    list(plan = "R25", nom = "k - 1 ulp", p = modifier_plan(p25, "marge", "facteur", function(v) voisin(v, -1)),
         echos = c(ECHOS_K, names(ECHELLES_ECARTS))),
    list(plan = "R25", nom = "k != 1 + 1 ulp", p = modifier_plan(p25, "marge", "facteur", hors_neutre(1)), echos = ECHOS_K),
    list(plan = "R25", nom = "k != 1 - 1 ulp", p = modifier_plan(p25, "marge", "facteur", hors_neutre(-1)), echos = ECHOS_K),
    list(plan = "R26", nom = "k + 1 ulp", p = modifier_plan(p26, "marge", "facteur", function(v) voisin(v, 1)), echos = ECHOS_K),
    list(plan = "R26", nom = "k - 1 ulp", p = modifier_plan(p26, "marge", "facteur", function(v) voisin(v, -1)), echos = ECHOS_K))
  for (s in c("hommes", "femmes")) for (sens in c(1, -1)) {
    PERTURBATIONS[[length(PERTURBATIONS) + 1L]] <- list(plan = "R26", nom = sprintf("effectifs %s %s 1 ulp", s, if (sens > 0) "+" else "-"),
      p = modifier_plan(p26, "table_unique", paste0("structure_effectif_", s), function(v) voisin(v, sens)),
      echos = c(paste0("table_unique/structure_effectif_", s), paste0("table_unique/parametres/structure_effectif_", s),
                paste0("table_unique/resultat/effet_structure_valeur/effectif_", s),
                paste0("table_unique/resultat/effet_structure_valeur_ages/effectif_", s)))
  }
  for (sens in c(1, -1))
    PERTURBATIONS[[length(PERTURBATIONS) + 1L]] <- list(plan = "R27", nom = sprintf("q imprimés de tv %s 1 ulp", if (sens > 0) "+" else "-"),
      p = p27, tables = tables_tv(sens), echos = c("comparaison/resultat/qx/qx_comparaison", "comparaison/resultat/fermetures/q_avant_raccordement"))

  # Une exécution comparée au nominal : une ligne par chemin double commun (comparer_references(), TOLERANCES de
  # l'arbre) ; zero_signe : au moins un élément qui change de signe ou passe par zéro (aucune classe relative ne
  # l'admet, règle 3.3).
  mesurer <- function(id, g, run, type, echos = character(0)) {
    r <- comparer_references(NOM[[id]], g)
    gr <- r$grandeurs[r$grandeurs$type == "double", , drop = FALSE]
    zs <- vapply(gr$chemin, function(c_) {
      a <- NOM[[id]]$valeurs[[c_]]; b <- g$valeurs[[c_]]
      k <- is.finite(a) & is.finite(b) & a != b
      any(sign(a[k]) != sign(b[k]) | a[k] == 0 | b[k] == 0)
    }, NA)
    cle <- vapply(gr$chemin, function(c_) tolerance_de(c_, TOL_RESOLUTION)$cle, "")
    list(tab = data.frame(plan = id, run = run, type = type, chemin = gr$chemin, cle = cle, tolerance = gr$tolerance,
                          ecart = gr$ecart_relatif_max, position = gr$position, avant = gr$avant, verdict = gr$verdict, zero_signe = unname(zs),
                          echo = cle %in% echos, stringsAsFactors = FALSE),
         structure = r$structure, g = g)
  }
  rangs <- list(); n_structure_perm <- 0L; structures_pert <- character(0); qxc <- list(); ecarts_abs <- list()
  # qx_comparaison par lecture (Q-A1) et écarts rapportés à leur échelle (|a - b| / (2 S), S > 0 côté nominal).
  suivre <- function(id, g, run, type) {
    if (id == "R27") {
      ch <- "etapes/comparaison/resultat/qx/"
      a <- NOM$R27$valeurs[[paste0(ch, "qx_comparaison")]]; b <- g$valeurs[[paste0(ch, "qx_comparaison")]]
      lec <- NOM$R27$valeurs[[paste0(ch, "lecture")]]
      # Recopies (gardées exactes par garde_qx_imprimes()) : lignes d'état imprimee et lignes de conjonction (extremum recopié).
      rec <- NOM$R27$valeurs[[paste0(ch, "etat_comparaison")]] %in% tablexp:::ETATS_SUITE_FERMEE[["imprimee"]] |
        NOM$R27$valeurs[[paste0(ch, "porteur")]] %in% tablexp:::PORTEURS_COMPARAISON[["conjonction"]]
      for (l in unique(lec)) for (r_ in c(TRUE, FALSE)) {
        k <- lec == l & rec == r_ & is.finite(a) & is.finite(b) & a != b
        qxc[[length(qxc) + 1L]] <<- data.frame(run = run, type = type, lecture = l, recopiee = r_,
          ecart = if (any(k)) max(abs(a[k] - b[k]) / pmax(abs(a[k]), abs(b[k]))) else 0, stringsAsFactors = FALSE)
      }
    }
    for (cle in names(ECHELLES_ECARTS)) {
      c_ <- paste0("etapes/", cle)
      if (!c_ %in% names(NOM[[id]]$types)) next
      S <- NOM[[id]]$valeurs[[joindre(dirname_chemin(c_), ECHELLES_ECARTS[[cle]])]]
      a <- NOM[[id]]$valeurs[[c_]]; b <- g$valeurs[[c_]]
      pos <- S > 0
      ecarts_abs[[length(ecarts_abs) + 1L]] <<- data.frame(plan = id, run = run, type = type, cle = cle,
        norme = max(c(0, abs(a[pos] - b[pos]) / (2 * S[pos]))), nuls_differents = sum(!pos & a != b), stringsAsFactors = FALSE)
    }
  }
  cat(sprintf("\nPermutations : %d graines (GRAINES_PERMUTATION), plans %s\n", length(graines), paste(names(PLANS_B59), collapse = ", ")))
  for (id in names(PLANS_B59)) for (graine in graines) {
    g <- neutraliser(aplatir_b59(PLANS_B59[[id]], donnees = permuter(ENTREE, graine)$donnees), NOM[[id]])
    m <- mesurer(id, g, sprintf("graine %d", graine), "permutation")
    n_structure_perm <- n_structure_perm + length(m$structure)
    rangs[[length(rangs) + 1L]] <- m$tab
    suivre(id, g, sprintf("graine %d", graine), "permutation")
  }
  cat(sprintf("Perturbations à 1 ulp : %d exécutions\n", length(PERTURBATIONS)))
  for (pt in PERTURBATIONS) {
    g <- aplatir_b59(pt$p, tables = if (is.null(pt$tables)) tables_du_plan(pt$p) else pt$tables)
    m <- mesurer(pt$plan, g, pt$nom, "perturbation", pt$echos)
    if (length(m$structure)) structures_pert <- c(structures_pert, paste0(pt$plan, ", ", pt$nom, " : ", m$structure))
    rangs[[length(rangs) + 1L]] <- m$tab
    suivre(pt$plan, g, pt$nom, "perturbation")
    cat(sprintf("  %s, %s : %d chemin(s) double(s) différent(s) ; structure : %d\n", pt$plan, pt$nom,
                sum(m$tab$ecart > 0, na.rm = TRUE), length(m$structure)))
  }
  tab <- do.call(rbind, rangs)
  qxc <- do.call(rbind, qxc); ecarts_abs <- do.call(rbind, ecarts_abs)
  if (length(structures_pert)) cat(paste0("  structure (perturbation) : ", structures_pert, collapse = "\n"), "\n")

  # Tableau des marges : clé, famille, classe a priori, écart max sous permutation, sous perturbation (échos exclus),
  # classe en vigueur (TOLERANCES de l'arbre), marge (classe en vigueur / écart max), classe proposée (la plus petite
  # classe >= a priori de marge >= 10 ; R21 : 1e-10 si marge >= 10, sinon optimisation), motif.
  nominaux <- function(cle) {
    x <- unique(tab[tab$cle %in% cle, c("plan", "chemin")])
    Map(function(id, c_) NOM[[id]]$valeurs[[c_]], x$plan, x$chemin)
  }
  maxi <- function(v) if (length(v) && any(!is.na(v))) max(v, na.rm = TRUE) else NA_real_
  ligne_cle <- function(cle, famille, tol_ap) {
    x <- tab[tab$cle %in% cle, , drop = FALSE]
    xp <- x[x$type == "permutation", , drop = FALSE]; xt <- x[x$type == "perturbation" & !x$echo, , drop = FALSE]
    v <- nominaux(cle)
    aucun_fini <- length(v) && all(vapply(v, function(z) all(!is.finite(z)), NA))
    non_exercee <- valeurs_non_exercees(v)
    e_p <- maxi(xp$ecart); e_t <- maxi(xt$ecart); e <- maxi(c(e_p, e_t))
    zs <- any(c(xp$zero_signe, xt$zero_signe))
    tol <- if (cle %in% names(TOLERANCES)) unname(TOLERANCES[[cle]]) else NA_real_
    # Survies en zone fermée (a priori NA) : à partir de 1e-12 (M899) ; écarts : classe relative à partir de 1e-12.
    cand <- if (famille == "R21") c(1e-10, 1e-3) else CLASSES_TOLERANCE[CLASSES_TOLERANCE >= (if (is.na(tol_ap)) 1e-12 else tol_ap)]
    prop <- if (!nrow(x)) NA_real_ else if (zs) NA_real_ else if (is.na(e) || e == 0) cand[1L]
            else { ok <- cand > 0 & cand >= 10 * e; if (any(ok)) cand[which(ok)[1L]] else NA_real_ }
    motif <- if (!nrow(x)) "aucun chemin" else if (aucun_fini) "aucun élément fini" else if (zs) "changement de signe ou zéro"
             else if (non_exercee) "non exercée (valeurs nulles)" else if (is.na(e) || e == 0) "aucun écart"
             else if (isTRUE(prop == cand[1L])) "a priori confirmée (marge >= 10)" else "classe a priori dépassée"
    data.frame(cle = cle, famille = famille, a_priori = if (is.na(tol_ap)) "mesure" else nom_classe(tol_ap),
               chemins = nrow(unique(x[, c("plan", "chemin")])), ecart_perm = e_p, ecart_pert = e_t,
               en_vigueur = if (is.na(tol)) "AUCUNE" else nom_classe(tol), marge = if (!is.na(tol) && tol > 0 && !is.na(e) && e > 0) tol / e else NA_real_,
               proposee = if (is.na(prop)) "AUCUNE" else nom_classe(prop), motif = motif, stringsAsFactors = FALSE)
  }
  res <- do.call(rbind, c(lapply(CLES_NOUVELLES, function(cle) ligne_cle(cle, FAMILLE[[cle]], TOL_A_PRIORI[[cle]])),
                          lapply(CLES_R21, function(cle) ligne_cle(cle, "R21", 1e-10))))
  # qx_comparaison : écart des lignes calculées (perturbation des q imprimés de tv), au lieu de l'écho de la colonne.
  q_a1 <- ligne_cle(CLE_QX_COMPARAISON, "Q-A1", 1e-12)
  q_a1$ecart_pert <- maxi(qxc$ecart[!qxc$recopiee & qxc$type == "perturbation"])
  e_a1 <- maxi(c(q_a1$ecart_perm, q_a1$ecart_pert))
  q_a1$marge <- 1e-12 / e_a1
  q_a1$proposee <- if (1e-12 >= 10 * e_a1) "1e-12" else "AUCUNE"
  q_a1$motif <- if (q_a1$proposee == "1e-12") "a priori confirmée (marge >= 10), lignes calculées ; recopiées : garde exacte" else "classe a priori dépassée"
  res <- rbind(res, q_a1)
  cat("\nTableau des marges (écart relatif max |a - b| / max(|a|, |b|) ; perturbation : échos de l'entrée perturbée exclus) :\n")
  cat(sprintf("%-3s %-70s %-12s %-12s %-10s %-10s %-12s %-10s %-12s %s\n", "n", "clé", "famille", "a priori", "perm.", "pert.",
              "en vigueur", "marge", "proposée", "motif"))
  for (i in seq_len(nrow(res)))
    cat(sprintf("%-3d %-70s %-12s %-12s %-10.3g %-10.3g %-12s %-10s %-12s %s\n", i, res$cle[i], res$famille[i], res$a_priori[i],
                res$ecart_perm[i], res$ecart_pert[i], res$en_vigueur[i], if (is.na(res$marge[i])) "-" else sprintf("%.3g", res$marge[i]),
                res$proposee[i], res$motif[i]))

  # Position du maximum (plan, exécution, chemin, indice, valeur nominale) des clés dont la classe a priori est dépassée
  # ou qui n'en ont pas (survies) : nature de l'élément le plus sensible.
  cat("\nPosition du maximum des clés de classe a priori dépassée ou sans classe a priori :\n")
  for (cle in res$cle[res$motif == "classe a priori dépassée" | res$a_priori == "mesure"]) {
    x <- tab[tab$cle == cle & !tab$echo & !is.na(tab$ecart), , drop = FALSE]
    if (!nrow(x)) next
    j <- which.max(x$ecart)
    cat(sprintf("  %-55s %.3g : %s, %s, %s[%d] = %s\n", cle, x$ecart[j], x$plan[j], x$run[j], x$chemin[j], x$position[j], x$avant[j]))
  }
  # Survies en zone fermée (Q, M899 contre table/zone_fermee/l_fin_sur_l_raccordement) : marge à 1e-12 et à 1e-10.
  cat("\nSurvies en zone fermée de la marge : écart max et marges aux classes 1e-12, 1e-10, optimisation\n")
  for (cle in "table/zone_fermee/l_fin_sur_l_raccordement") for (id in c("R25", "R26")) {
    x <- tab[tab$cle == cle & tab$plan == id & !tab$echo, , drop = FALSE]
    cat(sprintf("  (comparaison) %s, %s : écart max permutation %.3g, perturbation %.3g ; identical() à survie_zone_avant au nominal : %s\n",
                id, cle, maxi(x$ecart[x$type == "permutation"]), maxi(x$ecart[x$type == "perturbation"]),
                identical(NOM[[id]]$valeurs[["table/zone_fermee/l_fin_sur_l_raccordement"]],
                          NOM[[id]]$valeurs[["etapes/marge/resultat/tables/survie_zone_avant"]])))
  }
  for (cle in A_PRIORI$survie) {
    z <- res[res$cle == cle, ]; e <- maxi(c(z$ecart_perm, z$ecart_pert))
    cat(sprintf("  %-55s écart %-10.3g marges : 1e-12 %-10s 1e-10 %-10s 1e-3 %-10s %s\n", cle, e,
                texte_marge_classe(e, 1e-12, FALSE), texte_marge_classe(e, 1e-10, FALSE), texte_marge_classe(e, 1e-3, FALSE), z$motif))
  }
  # Écarts : règle absolue d'ECHELLES_ABSOLUES (lignes de #542, échelle nulle admise) ; déclaration éprouvée sur le
  # nominal (echelle_de()), puis norme |a - b| / (2 S), S > 0. Éléments S = 0 : valeur nominale nulle exigée par
  # echelle_de(), comparaison exacte (colonne « éléments S = 0 différents » : 0 attendu). Réserve d'actuary : rapport
  # |après| / |avant| maximal (nominal), condition de remesure s'il dépasse 10 à un âge.
  cat("\nÉcarts : règle absolue d'ECHELLES_ABSOLUES (abs_1e-12, facteur 2, échelle soeur, échelle nulle admise) éprouvée par echelle_de() sur le nominal\n")
  APRES_AVANT <- c("marge/resultat/valeurs_marge/ecart_esperance_vie_abregee" = "esperance_vie_complete_apres",
                   "marge/resultat/valeurs_marge/ecart_esperance_vie_complete" = "esperance_vie_complete_apres",
                   "marge/resultat/facteurs/ecart" = "facteur_apres")
  for (cle in names(ECHELLES_ECARTS)) {
    l <- ECHELLES_ABSOLUES[ECHELLES_ABSOLUES$cle == cle, ]
    stopifnot(nrow(l) == 1L, identical(l$echelle, ECHELLES_ECARTS[[cle]]), l$facteur == 2, l$classe == "abs_1e-12", isTRUE(l$echelle_nulle))
    for (id in c("R25", "R26")) {
      c_ <- paste0("etapes/", cle)
      ech <- echelle_de(c_, NOM[[id]])
      z <- ecarts_abs[ecarts_abs$cle == cle & ecarts_abs$plan == id, ]
      S <- NOM[[id]]$valeurs[[joindre(dirname_chemin(c_), ECHELLES_ECARTS[[cle]])]]
      ap <- NOM[[id]]$valeurs[[joindre(dirname_chemin(c_), APRES_AVANT[[cle]])]]
      cat(sprintf("  %s, %-55s échelle %-28s déclaration : %s ; max |a - b| / (2 S) (S > 0) : %.3g, marge à 1e-12 : %s ; éléments S = 0 : %d, différents : %d ; max |après| / |avant| : %.3g\n",
                  id, cle, ECHELLES_ECARTS[[cle]], if (length(ech$invalide)) paste("INVALIDE :", paste(ech$invalide, collapse = " ; ")) else "valide",
                  maxi(z$norme), texte_marge_classe(maxi(z$norme), 1e-12, FALSE), sum(S == 0), sum(z$nuls_differents),
                  max(c(0, abs(ap[S > 0]) / abs(S[S > 0])))))
    }
  }
  # Q-A1 : qx_comparaison de R27 par lecture (perturbation : écho pour la lecture imprimee).
  cat("\nQ-A1 : comparaison/resultat/qx/qx_comparaison de R27, écart relatif max par lecture et par nature de ligne (recopiée : état imprimee ou conjonction)\n")
  for (l in unique(qxc$lecture)) for (r_ in c(TRUE, FALSE)) for (ty in c("permutation", "perturbation")) {
    e <- maxi(qxc$ecart[qxc$lecture == l & qxc$recopiee == r_ & qxc$type == ty])
    cat(sprintf("  lecture %-9s %-24s %-13s écart max %-10.3g marges : 1e-14 %-10s 1e-12 %s\n", l,
                if (r_) "recopiée (imprimee, conj.)" else "calculée", ty, e,
                texte_marge_classe(e, 1e-14, FALSE), texte_marge_classe(e, 1e-12, FALSE)))
  }
  # Échos imprimés à part : écart de l'entrée perturbée elle-même (aucune classe n'en dépend).
  ech <- tab[tab$echo & tab$ecart > 0, , drop = FALSE]
  if (nrow(ech)) {
    cat("\nÉchos de l'entrée perturbée (exclus du maximum) :\n")
    for (cle in unique(ech$cle)) cat(sprintf("  %-70s écart max %.3g\n", cle, max(ech$ecart[ech$cle == cle])))
  }
  # Balayage : toutes les clés de TOLERANCES des quatre plans, hors périmètre mesuré, permutations et perturbations
  # (échos exclus) : marge < 20 ou hors classe imprimées.
  tb <- tab[!tab$echo, , drop = FALSE]; tb$graine <- match(tb$run, unique(tb$run))
  bal <- balayage_marges(tb, 20)
  cat(sprintf("\nBalayage (toutes clés de TOLERANCES de classe non exacte des quatre plans ; marge < 20 ou hors classe) : %d\n", nrow(bal)))
  for (i in seq_len(nrow(bal)))
    cat(sprintf("  %-12s %-10.3g %-14s %-9s %-6s %-32s %s\n", nom_classe(bal$tol[i]), bal$ecart[i],
                if (bal$hors[i]) "HORS CLASSE !" else sprintf("%.3g%s", bal$marge[i], if (bal$marge[i] < 10) " <10 !" else ""),
                if (bal$cle[i] %in% c(CLES_NOUVELLES, CLES_R21)) "mesurée" else "HORS", bal$plan[i], unique(tb$run)[bal$graine[i]], bal$cle[i]))
  # Constats hors plateforme : ceux de CONSTATS_HORS_PLATEFORME, dont, pour R25 et R26, les lignes déclarées à l'étape
  # (R) de B59 (visa du mainteneur du 12/12/2026, M941) : les recopies de q de R18 et de R21 (mêmes recopies de q de
  # la table construite ; plans parents), contrôlées égales ici.
  herites <- CONSTATS_HORS_PLATEFORME[CONSTATS_HORS_PLATEFORME$plan %in% c("R25", "R26"), ]
  stopifnot(identical(herites$chemin[herites$plan == "R25"], CONSTATS_HORS_PLATEFORME$chemin[CONSTATS_HORS_PLATEFORME$plan == "R18"]),
            identical(herites$chemin[herites$plan == "R26"], CONSTATS_HORS_PLATEFORME$chemin[CONSTATS_HORS_PLATEFORME$plan == "R21"]))
  constats_b59 <- CONSTATS_HORS_PLATEFORME
  en_ecart_herites <- unique(tb$cle[paste(tb$plan, tb$chemin) %in% paste(herites$plan, herites$chemin) & !admis(tb$verdict)])
  cat(sprintf("\nConstats hors plateforme déclarés de R25 et R26 (ceux de R18 et de R21) : %d chemin(s) ; clés en écart sur ces chemins : %s\n",
              nrow(herites), if (length(en_ecart_herites)) paste(en_ecart_herites, collapse = ", ") else "aucune"))
  exactes <- cles_exactes_en_ecart(tb, c(CLES_NOUVELLES, CLES_R21), constats_b59)
  cat(sprintf("Clés de classe exacte hors périmètre mesuré en écart (échos exclus, constats hors plateforme exclus) : %d%s\n", length(exactes),
              if (length(exactes)) paste0(" (", paste(exactes, collapse = ", "), ")") else ""))
  hors_p <- bal[!(bal$cle %in% c(CLES_NOUVELLES, CLES_R21)) & (bal$hors | bal$marge < 10), , drop = FALSE]

  verifier("b59 : différences de structure sous permutation = 0", n_structure_perm == 0L)
  verifier("b59 : classe en vigueur (TOLERANCES de l'arbre) = classe proposée par la mesure, pour chaque clé mesurée",
           if (all(res$en_vigueur == res$proposee)) TRUE
           else paste(sprintf("%s : %s au lieu de %s", res$cle, res$en_vigueur, res$proposee)[res$en_vigueur != res$proposee], collapse = " ; "))
  verifier("b59 : balayage, aucune clé hors périmètre mesuré à marge < 10 ou hors classe", if (!nrow(hors_p)) TRUE else paste(hors_p$cle, collapse = ", "))
  verifier("b59 : aucune clé de classe exacte hors périmètre mesuré en écart", if (!length(exactes)) TRUE else paste(exactes, collapse = ", "))
  bilan()
  quit(save = "no", status = 0L)
}

# --- mode b65 : règle des dix fois sur les clés de brass et glm_reference (étape (R) de B65) --------

if (MODE_B65) {
  sys.source(file.path(RACINE, "tests", "mesures", "outils_restitution_permutation.R"), envir = globalenv())
  PR <- plans_reference()
  PLANS_B65 <- PR[c("R28", "R29")]
  stopifnot(all(vapply(PLANS_B65, function(p) identical(p$entree, "reference"), NA)))
  ENTREE <- jeu_reference()
  # 23 clés nouvelles (P3) et deux clés élargies de 1e-12 à 1e-10 (P4), toutes dans TOLERANCES de l'arbre.
  CLES_B65 <- paste0("positionnement/", c(
    "parametres/constantes/valeur", "parametres/depart", "parametres/depart/beta1", "parametres/depart/beta2",
    "parametres/depart/beta0", "resultat/cellules/taux_positionne", "resultat/cellules/attendus_positionnes",
    "resultat/coefficients/estimation", "resultat/covariance/correlation", "resultat/ajustement/attendus",
    "resultat/ajustement/log_vraisemblance", "resultat/ajustement/deviance", "resultat/ajustement/khi2_pearson",
    "resultat/ajustement/dispersion", "resultat/colinearite/correlation_beta1_beta2",
    "resultat/rapport_vraisemblance/log_vraisemblance_smr", "resultat/rapport_vraisemblance/log_vraisemblance_glm_reference",
    "resultat/coefficients/erreur_type", "resultat/covariance/covariance", "resultat/colinearite/conditionnement",
    "resultat/colinearite/vif_z_x", "resultat/rapport_vraisemblance/statistique", "resultat/rapport_vraisemblance/p_asymptotique"))
  CLES_B65_ELARGIES <- paste0("positionnement/resultat/table_positionnee/", c("borne_inf_asymptotique", "borne_sup_asymptotique"))
  CLES_MESUREES <- c(CLES_B65, CLES_B65_ELARGIES)
  stopifnot(length(CLES_B65) == 23L, !anyDuplicated(CLES_MESUREES), all(CLES_MESUREES %in% names(TOLERANCES)))
  cat(sprintf("Plans : %s ; clés mesurées : %d nouvelles, %d élargies\n", paste(names(PLANS_B65), collapse = ", "),
              length(CLES_B65), length(CLES_B65_ELARGIES)))

  aplatir_b65 <- function(p, donnees = ENTREE$donnees)
    aplatir_construction(construire_table(donnees, ENTREE$roles, p$plan, tables_reference = tables_du_plan(p)))
  NOM <- lapply(PLANS_B65, aplatir_b65)
  verifier("b65 : objets nominaux reproductibles (seconde construction identique, chemins, types et valeurs)",
           all(vapply(names(PLANS_B65), function(id) identical(NOM[[id]], aplatir_b65(PLANS_B65[[id]])), NA)))
  sans <- lapply(NOM, doubles_sans_tolerance)
  cat(sprintf("Doubles sans classe sous TOLERANCES (arbre) : %s\n", paste(names(sans), lengths(sans), collapse = ", ")))
  verifier("b65 : aucun double sans classe de tolérance dans R28 et R29 (TOLERANCES de l'arbre)", !length(unlist(sans)))

  rangs <- list(); n_structure <- 0L
  cat(sprintf("\nPermutations : %d graines (GRAINES_497), plans %s\n", length(graines), paste(names(PLANS_B65), collapse = ", ")))
  for (id in names(PLANS_B65)) for (graine in graines) {
    g <- neutraliser(aplatir_b65(PLANS_B65[[id]], donnees = permuter(ENTREE, graine)$donnees), NOM[[id]])
    r <- comparer_references(NOM[[id]], g)
    n_structure <- n_structure + length(r$structure)
    gr <- r$grandeurs[r$grandeurs$type == "double", , drop = FALSE]
    rangs[[length(rangs) + 1L]] <- data.frame(plan = id, graine = graine, chemin = gr$chemin,
      cle = vapply(gr$chemin, function(c_) { k <- tolerance_de(c_)$cle; if (is.null(k) || is.na(k)) NA_character_ else k }, ""),
      tolerance = gr$tolerance, ecart = gr$ecart_relatif_max, position = gr$position, avant = gr$avant,
      verdict = gr$verdict, stringsAsFactors = FALSE)
  }
  tab <- do.call(rbind, rangs); rownames(tab) <- NULL

  # Tableau par clé mesurée : chemins, classe en vigueur, écart max (permutations, deux plans), marge, position du maximum.
  cat("\nRègle des dix fois (écart relatif max |a - b| / max(|a|, |b|) sur les permutations ; marge = classe en vigueur / écart) :\n")
  cat(sprintf("%-3s %-80s %-8s %-8s %-10s %-22s %-10s %s\n", "n", "clé", "chemins", "classe", "écart", "marge", "à 1e-12", "maximum"))
  res <- do.call(rbind, lapply(seq_along(CLES_MESUREES), function(i) {
    cle <- CLES_MESUREES[i]
    x <- tab[tab$cle %in% cle, , drop = FALSE]
    tol <- unname(TOLERANCES[[cle]])
    rs <- if (nrow(x)) resumer_cle(x, tol) else NULL
    ou <- if (nrow(x) && !is.na(rs$ecart) && rs$ecart > 0)
      sprintf("%s, graine %d, %s[%d] = %s", x$plan[rs$j], x$graine[rs$j], x$chemin[rs$j], x$position[rs$j], x$avant[rs$j]) else "-"
    cat(sprintf("%-3d %-80s %-8d %-8s %-10s %-22s %-10s %s\n", i, cle, nrow(unique(x[, c("plan", "chemin")])), nom_classe(tol),
                if (is.null(rs)) "-" else rs$ecart_texte, if (is.null(rs)) "AUCUN CHEMIN !" else rs$marge_texte,
                if (cle %in% CLES_B65_ELARGIES && !is.null(rs)) texte_marge_classe(rs$ecart, 1e-12, FALSE) else "", ou))
    data.frame(cle = cle, chemins = nrow(x), tol = tol, ecart = if (is.null(rs)) NA_real_ else rs$ecart,
               hors = if (is.null(rs)) NA else rs$hors, marge = if (is.null(rs)) NA_real_ else rs$marge, stringsAsFactors = FALSE)
  }))
  # Balayage : toutes les clés de TOLERANCES des deux plans, hors périmètre mesuré (marge < 20 ou hors classe).
  bal <- balayage_marges(tab, 20)
  cat(sprintf("\nBalayage (toutes clés de TOLERANCES de classe non exacte de R28 et R29 ; marge < 20 ou hors classe) : %d\n", nrow(bal)))
  for (i in seq_len(nrow(bal)))
    cat(sprintf("  %-12s %-10.3g %-14s %-9s %-6s %-10d %s\n", nom_classe(bal$tol[i]), bal$ecart[i],
                if (bal$hors[i]) "HORS CLASSE !" else sprintf("%.3g%s", bal$marge[i], if (bal$marge[i] < 10) " <10 !" else ""),
                if (bal$cle[i] %in% CLES_MESUREES) "mesurée" else "HORS", bal$plan[i], bal$graine[i], bal$cle[i]))
  exactes <- cles_exactes_en_ecart(tab, CLES_MESUREES)
  hors_p <- bal[!(bal$cle %in% CLES_MESUREES) & (bal$hors | bal$marge < 10), , drop = FALSE]
  insuffisantes <- res$cle[is.na(res$hors) | res$hors | (res$tol > 0 & !is.na(res$marge) & res$marge < 10)]

  verifier("b65 : chaque clé mesurée portée par un chemin au moins de R28 ou R29", all(res$chemins > 0L))
  verifier("b65 : différences de structure sous permutation = 0", n_structure == 0L)
  verifier("b65 : chaque clé mesurée dans sa classe en vigueur, à marge >= 10 (clé exacte : aucun écart)",
           if (!length(insuffisantes)) TRUE else paste(insuffisantes, collapse = ", "))
  verifier("b65 : balayage, aucune clé hors périmètre mesuré à marge < 10 ou hors classe", if (!nrow(hors_p)) TRUE else paste(hors_p$cle, collapse = ", "))
  verifier("b65 : aucune clé de classe exacte hors périmètre mesuré en écart", if (!length(exactes)) TRUE else paste(exactes, collapse = ", "))
  bilan()
  quit(save = "no", status = 0L)
}

# --- mode b78 : règle des dix fois sur les clés du suivi d'expérience (préparation de l'étape (R) de B78) ---

if (MODE_B78) {
  sys.source(file.path(RACINE, "tests", "mesures", "outils_restitution_permutation.R"), envir = globalenv())
  PLANS_B78 <- plans_suivi_reference()
  ENTREES <- entrees_des_plans(tous_plans_reference()[c(unlist(lapply(PLANS_B78, function(p) p$construction_suivie)), names(PLANS_B78))])
  CLES_MESUREES <- grep("^(suivi|fiche/plan/suivi)/", names(TOLERANCES), value = TRUE)
  CLES_B78_ECARTS <- c(paste0("suivi/resultat/lignes/", c("ecart", "ecart_borne_inf", "ecart_borne_sup")), "suivi/resultat/ages/ecart")
  stopifnot(length(CLES_MESUREES) == 40L, all(CLES_B78_ECARTS %in% CLES_MESUREES))
  cat(sprintf("Plans : %s ; clés mesurées : %d\n", paste(names(PLANS_B78), collapse = ", "), length(CLES_MESUREES)))

  # Objets aplatis de tous les plans, entrées permutées sous `graine` (NULL : ordre reçu).
  aplatir_b78 <- function(graine = NULL) {
    e <- if (is.null(graine)) ENTREES else lapply(ENTREES, permuter, graine)
    suivies <- list()
    lapply(PLANS_B78, function(p) {
      k <- p$construction_suivie
      if (!is.null(k) && is.null(suivies[[k]])) {
        pc <- plans_reference()[[k]]
        suivies[[k]] <<- construire_table(e[[pc$entree]]$donnees, e[[pc$entree]]$roles, pc$plan, tables_reference = tables_du_plan(pc))
      }
      aplatir_construction(suivre_experience(e[[p$entree]]$donnees, e[[p$entree]]$roles, p$plan, tables_reference = tables_du_plan(p),
                                             construction = if (!is.null(k)) suivies[[k]]))
    })
  }
  NOM <- aplatir_b78()
  verifier("b78 : objets nominaux reproductibles (seconde exécution identique, chemins, types et valeurs)", identical(NOM, aplatir_b78()))
  sans <- lapply(NOM, doubles_sans_tolerance)
  verifier("b78 : aucun double sans classe de tolérance dans R37 à R39 (TOLERANCES de l'arbre)", !length(unlist(sans)))

  rangs <- list(); normes <- list(); n_structure <- 0L
  for (graine in graines) {
    gs <- aplatir_b78(graine)
    for (id in names(PLANS_B78)) {
      g <- neutraliser(gs[[id]], NOM[[id]])
      r <- comparer_references(NOM[[id]], g)
      n_structure <- n_structure + length(r$structure)
      gr <- r$grandeurs[r$grandeurs$type == "double", , drop = FALSE]
      rangs[[length(rangs) + 1L]] <- data.frame(plan = id, graine = graine, chemin = gr$chemin,
        cle = vapply(gr$chemin, function(c_) tolerance_de(c_)$cle, ""), tolerance = gr$tolerance, ecart = gr$ecart_relatif_max,
        position = gr$position, avant = gr$avant, verdict = gr$verdict, stringsAsFactors = FALSE)
      # Écarts O - A : |a - b| rapporté aux attendus de la même ligne ; une ligne sans
      # cellule comparée n'a pas d'écart (NA).
      for (cle in CLES_B78_ECARTS) {
        S <- NOM[[id]]$valeurs[[joindre(dirname_chemin(cle), "attendus")]]
        v <- abs(g$valeurs[[cle]] - NOM[[id]]$valeurs[[cle]]) / S
        normes[[length(normes) + 1L]] <- data.frame(plan = id, graine = graine, cle = cle, norme = max(v, na.rm = TRUE), stringsAsFactors = FALSE)
      }
    }
  }
  tab <- do.call(rbind, rangs); rownames(tab) <- NULL
  normes <- do.call(rbind, normes)

  cat("\nRègle des dix fois (écart relatif max |a - b| / max(|a|, |b|) sur les permutations et les trois plans ; marge = classe / écart) :\n")
  cat(sprintf("%-3s %-55s %-8s %-10s %-22s %s\n", "n", "clé", "classe", "écart", "marge", "maximum"))
  res <- do.call(rbind, lapply(seq_along(CLES_MESUREES), function(i) {
    cle <- CLES_MESUREES[i]
    x <- tab[tab$cle %in% cle, , drop = FALSE]
    tol <- unname(TOLERANCES[[cle]])
    rs <- if (nrow(x)) resumer_cle(x, tol) else NULL
    ou <- if (nrow(x) && !is.na(rs$ecart) && rs$ecart > 0) sprintf("%s, graine %d, position %d", x$plan[rs$j], x$graine[rs$j], x$position[rs$j]) else "-"
    cat(sprintf("%-3d %-55s %-8s %-10s %-22s %s\n", i, cle, nom_classe(tol), if (is.null(rs)) "-" else rs$ecart_texte,
                if (is.null(rs)) "AUCUN CHEMIN !" else rs$marge_texte, ou))
    data.frame(cle = cle, chemins = nrow(x), tol = tol, hors = if (is.null(rs)) NA else rs$hors,
               marge = if (is.null(rs)) NA_real_ else rs$marge, stringsAsFactors = FALSE)
  }))
  cat("\nÉcarts O - A à l'échelle des attendus de la ligne (|a - b| / S, facteur 1) :\n")
  maxima <- vapply(CLES_B78_ECARTS, function(cle) max(normes$norme[normes$cle == cle]), 0)
  cat(sprintf("  %-40s %-10.3g marge à abs_1e-10 : %.3g ; à abs_1e-12 : %.3g\n", CLES_B78_ECARTS, maxima, 1e-10 / maxima, 1e-12 / maxima), sep = "")

  bal <- balayage_marges(tab, 20)
  hors_p <- bal[!(bal$cle %in% CLES_MESUREES) & (bal$hors | bal$marge < 10), , drop = FALSE]
  exactes <- cles_exactes_en_ecart(tab, character(0))
  relatives <- res[!(res$cle %in% CLES_B78_ECARTS), , drop = FALSE]
  insuffisantes <- c(relatives$cle[is.na(relatives$hors) | relatives$hors | (relatives$tol > 0 & !is.na(relatives$marge) & relatives$marge < 10)],
                     CLES_B78_ECARTS[1e-10 / maxima < 10])
  verifier("b78 : chaque clé mesurée portée par un chemin au moins de R37, R38 ou R39", all(res$chemins > 0L))
  verifier("b78 : différences de structure sous permutation = 0", n_structure == 0L)
  verifier("b78 : chaque clé dans sa classe à marge >= 10, les quatre écarts O - A à l'échelle des attendus (clé exacte : aucun écart)",
           if (!length(insuffisantes)) TRUE else paste(insuffisantes, collapse = ", "))
  verifier("b78 : balayage, aucune clé hors périmètre mesuré à marge < 10 ou hors classe", if (!nrow(hors_p)) TRUE else paste(hors_p$cle, collapse = ", "))
  verifier("b78 : aucune clé de classe exacte en écart", if (!length(exactes)) TRUE else paste(exactes, collapse = ", "))
  bilan()
  quit(save = "no", status = 0L)
}

# --- mode b76 : clés marge/ sur le plan de R36, à tirages inchangés (étape (4d) de B76) --------

if (MODE_B76) {
  sys.source(file.path(RACINE, "tests", "mesures", "outils_restitution_permutation.R"), envir = globalenv())
  P36 <- plans_reference()$R36
  ENTREE <- entrees_des_plans(list(P36))[[P36$entree]]
  CLES_MESUREES <- grep("^(table/)?marge/", names(TOLERANCES), value = TRUE)
  # Trois écarts après - avant : échelle *_avant lue dans ECHELLES_ABSOLUES ; ancienne échelle de l'espérance abrégée
  # (avant M1271), restituée pour comparaison.
  CLES_ECARTS <- paste0("marge/resultat/", c("valeurs_marge/ecart_esperance_vie_abregee", "valeurs_marge/ecart_esperance_vie_complete",
                                             "facteurs/ecart"))
  ECARTS <- setNames(ECHELLES_ABSOLUES$echelle[match(CLES_ECARTS, ECHELLES_ABSOLUES$cle)], CLES_ECARTS)
  stopifnot(!anyNA(ECARTS), all(endsWith(ECARTS, "_avant")))
  CLE_ABREGEE <- CLES_ECARTS[1L]; ANCIENNE_ECHELLE <- "esperance_vie_abregee_avant"

  # Construction aplatie sous le bruit d'amplitude `amplitude` et de graine `graine` ; poids de tirage reçus, dans
  # l'ordre des appels.
  ESPACE <- asNamespace("tablexp")
  sommer_origine <- get("sommer_contributions", envir = ESPACE)
  poser <- function(f) {
    unlockBinding("sommer_contributions", ESPACE)
    assign("sommer_contributions", f, envir = ESPACE)
    lockBinding("sommer_contributions", ESPACE)
  }
  N_BRUIT <- 1000000L
  construire_bruite <- function(graine, amplitude) {
    u <- tablexp:::sous_graine(graine, stats::runif(N_BRUIT, -1, 1))
    lu <- 0L; poids_recus <- list(); appels <- 0L
    poser(function(contributions, poids = NULL) {
      colonnes <- sommer_origine(contributions, poids)
      appels <<- appels + 1L
      poids_recus[appels] <<- list(poids)
      for (k in setdiff(names(colonnes)[vapply(colonnes, is.double, NA)], "exposition_jours")) {
        n <- length(colonnes[[k]])
        stopifnot(lu + n <= N_BRUIT)
        colonnes[[k]] <- colonnes[[k]] * (1 + amplitude * u[lu + seq_len(n)])
        lu <<- lu + n
      }
      colonnes
    })
    on.exit(poser(sommer_origine))
    x <- construire_table(ENTREE$donnees, ENTREE$roles, P36$plan, tables_reference = tables_du_plan(P36))
    list(g = aplatir_construction(x), poids = poids_recus, refus = x$etapes$incertitude$resultat$refus,
         replications = x$etapes$incertitude$resultat$replications, facteur = x$table$marge$facteur_marge)
  }
  aplatir_nominal <- function(donnees = ENTREE$donnees)
    aplatir_construction(construire_table(donnees, ENTREE$roles, P36$plan, tables_reference = tables_du_plan(P36)))

  t0 <- proc.time()[["elapsed"]]
  NOM <- aplatir_nominal()
  cat(sprintf("Construction nominale : %.1f s ; %d chemins, dont %d doubles\n", proc.time()[["elapsed"]] - t0, length(NOM$types), sum(NOM$types == "double")))
  nul <- construire_bruite(graines[1L], 0)
  verifier("b76 : objet nominal reproductible, instrument posé à amplitude nulle (chemins, types et valeurs identiques)", identical(NOM, nul$g))
  cat(sprintf("Réplications : %d demandées, %d refusées ; facteurs %s ; appels de sommer_contributions() : %d\n", nul$replications$demandees,
              nul$replications$refusees, paste(sprintf("%.17g", nul$facteur), collapse = ", "), length(nul$poids)))
  sans <- doubles_sans_tolerance(NOM)
  verifier("b76 : aucun double sans classe de tolérance (TOLERANCES de l'arbre)", if (!length(sans)) TRUE else paste(sans, collapse = ", "))

  # Calage de l'amplitude : expositions du nominal contre celles de l'entrée permutée, étapes donnees et exposition seules.
  CHEMIN_E <- "etapes/exposition/resultat/exposition/"
  colonnes_e <- grep(paste0("^", CHEMIN_E), names(NOM$types)[NOM$types == "double"], value = TRUE)
  relatif <- function(a, b) { k <- is.finite(a) & is.finite(b) & a != b; if (any(k)) max(abs(a[k] - b[k]) / pmax(abs(a[k]), abs(b[k]))) else 0 }
  court <- P36$plan
  court$etapes <- court$etapes[c("donnees", "exposition")]; court$graine <- NULL
  permute <- vapply(GRAINES_PERMUTATION[1:5], function(gr) {
    g <- aplatir_construction(construire_table(permuter(ENTREE, gr)$donnees, ENTREE$roles, court))
    vapply(colonnes_e, function(c_) relatif(NOM$valeurs[[c_]], g$valeurs[[c_]]), 0)
  }, numeric(length(colonnes_e)))

  rangs <- list(); normes <- list(); structures <- character(0); tirages <- logical(0); bruit_e <- NULL
  for (graine in graines) {
    t0 <- proc.time()[["elapsed"]]
    b <- construire_bruite(graine, AMPLITUDE_B76)
    tirages <- c(tirages, identical(b$poids, nul$poids) && identical(b$refus, nul$refus) && identical(b$replications, nul$replications))
    bruit_e <- cbind(bruit_e, vapply(colonnes_e, function(c_) relatif(NOM$valeurs[[c_]], b$g$valeurs[[c_]]), 0))
    r <- comparer_references(NOM, b$g)
    structures <- c(structures, r$structure)
    gr <- r$grandeurs[r$grandeurs$type == "double", , drop = FALSE]
    rangs[[length(rangs) + 1L]] <- data.frame(plan = "R36", graine = graine, chemin = gr$chemin,
      cle = vapply(gr$chemin, function(c_) tolerance_de(c_)$cle, ""), tolerance = gr$tolerance, ecart = gr$ecart_relatif_max,
      position = gr$position, avant = gr$avant, verdict = gr$verdict, stringsAsFactors = FALSE)
    for (cle in names(ECARTS)) {
      c_ <- paste0("etapes/", cle)
      S <- NOM$valeurs[[joindre(dirname_chemin(c_), ECARTS[[cle]])]]
      d <- abs(NOM$valeurs[[c_]] - b$g$valeurs[[c_]])
      e <- ifelse(S > 0, d / (2 * S), 0); j <- which.max(e)
      normes[[length(normes) + 1L]] <- data.frame(cle = cle, graine = graine, norme = e[j], position = j, nuls = sum(S == 0 & d != 0),
        ancienne = if (cle == CLE_ABREGEE) {
          A <- NOM$valeurs[[joindre(dirname_chemin(c_), ANCIENNE_ECHELLE)]]
          max(ifelse(A > 0, d / (2 * A), 0))
        } else NA_real_)
    }
    cat(sprintf("Passe %d (%.1f s) : %d chemin(s) double(s) différent(s) ; facteurs, écart relatif max %.3g\n", graine - GRAINE_BASE_B76,
                proc.time()[["elapsed"]] - t0, sum(gr$ecart_relatif_max > 0, na.rm = TRUE), relatif(nul$facteur, b$facteur)))
  }
  tab <- do.call(rbind, rangs); rownames(tab) <- NULL
  normes <- do.call(rbind, normes)
  cat("\nCalage : écart relatif maximal des colonnes doubles de la table d'exposition (cinq permutations de l'entrée ; bruit)\n")
  for (i in seq_along(colonnes_e))
    cat(sprintf("  %-32s permutation %-10.3g bruit %.3g\n", basename(colonnes_e[i]), max(permute[i, ]), max(bruit_e[i, ])))

  cat(sprintf("\nRègle des dix fois, clés marge/ et table/marge/ : écart relatif max |a - b| / max(|a|, |b|) sur %d passe(s) ; marge = classe en vigueur / écart\n", length(graines)))
  cat(sprintf("%-3s %-72s %-8s %-12s %-10s %-22s %s\n", "n", "clé", "chemins", "classe", "écart", "marge", "maximum"))
  insuffisantes <- character(0)
  for (i in seq_along(CLES_MESUREES)) {
    cle <- CLES_MESUREES[i]
    x <- tab[tab$cle %in% cle, , drop = FALSE]
    tol <- unname(TOLERANCES[[cle]])
    if (!nrow(x)) {
      cat(sprintf("%-3d %-72s %-8d %-12s sans objet (aucun chemin dans ce plan)\n", i, cle, 0L, nom_classe(tol)))
      next
    }
    if (cle %in% names(ECARTS)) {
      cat(sprintf("%-3d %-72s %-8d règle absolue (ci-dessous)\n", i, cle, length(unique(x$chemin))))
      next
    }
    non_exercee <- valeurs_non_exercees(lapply(unique(x$chemin), function(c_) NOM$valeurs[[c_]]))
    rs <- resumer_cle(x, tol, exercee = !non_exercee)
    if (rs$hors || (!is.na(rs$marge) && rs$marge < 10)) insuffisantes <- c(insuffisantes, cle)
    cat(sprintf("%-3d %-72s %-8d %-12s %-10s %-22s %s\n", i, cle, length(unique(x$chemin)), nom_classe(tol), rs$ecart_texte, rs$marge_texte,
                if (!is.na(rs$ecart) && rs$ecart > 0) sprintf("passe %d, [%d] = %s", x$graine[rs$j] - GRAINE_BASE_B76, x$position[rs$j], x$avant[rs$j]) else "-"))
  }

  cat("\nÉcarts après - avant, règle absolue (facteur 2, échelle *_avant d'ECHELLES_ABSOLUES) : norme |a - b| / (2 S), S > 0 ; marge à la classe en vigueur et à sa voisine\n")
  for (cle in names(ECARTS)) {
    z <- normes[normes$cle == cle, ]; m <- z[which.max(z$norme), ]
    l <- ECHELLES_ABSOLUES[ECHELLES_ABSOLUES$cle == cle, ]
    c_ <- paste0("etapes/", cle); d_ <- dirname_chemin(c_)
    v <- function(nom) NOM$valeurs[[joindre(d_, nom)]]
    S <- v(ECARTS[[cle]]); ap <- v(sub("_avant$", "_apres", ECARTS[[cle]]))
    ech <- echelle_de(c_, NOM)
    tau <- CLASSES_ABSOLUES[[l$classe]]
    if (length(ech$invalide) || sum(z$nuls) || m$norme * 10 > tau) insuffisantes <- c(insuffisantes, cle)
    cat(sprintf("  %-56s échelle %s, classe %s, déclaration %s ; norme max %.3g (passe %d, %s, %d ans : avant %.4g, après %.4g) ; marges : abs_1e-12 %.3g, abs_1e-10 %.3g ; médiane des passes %.3g ; S = 0 différents : %d ; max |après| / |avant| : %.3g\n",
                cle, ECARTS[[cle]], l$classe, if (length(ech$invalide)) "INVALIDE" else "valide", m$norme, m$graine - GRAINE_BASE_B76, v("sexe")[m$position], v("age")[m$position],
                S[m$position], ap[m$position], 1e-12 / m$norme, 1e-10 / m$norme, stats::median(z$norme), sum(z$nuls), max(abs(ap[S > 0]) / S[S > 0])))
    if (cle == CLE_ABREGEE)
      cat(sprintf("    pour comparaison, échelle %s (avant M1271) : norme max %.3g, marge à abs_1e-12 %.3g\n", ANCIENNE_ECHELLE,
                  max(z$ancienne), 1e-12 / max(z$ancienne)))
  }
  # Conditions de remesure (commentaires des clés marge/ de TOLERANCES) : (i) facteur hors des couples mesurés ;
  # (ii) 1 - q' sous 2,9e-3 à un âge où q' != q ; (iii) rapport |après| / |avant|, ci-dessus.
  vm <- function(nom) NOM$valeurs[[paste0("etapes/marge/resultat/valeurs_marge/", nom)]]
  k <- vm("qx_apres") != vm("qx_avant") & vm("qx_apres") < 1
  j <- which(k)[which.min(1 - vm("qx_apres")[k])]
  cat(sprintf("Conditions de remesure : (i) facteurs calculés %s ; (ii) minimum de 1 - q' où q' != q : %.3g (%s, %d ans)\n",
              paste(sprintf("%.6g", nul$facteur), collapse = ", "), 1 - vm("qx_apres")[j], vm("sexe")[j], vm("age")[j]))

  bal <- balayage_marges(tab, 20)
  bal <- bal[!(bal$cle %in% CLES_MESUREES), , drop = FALSE]
  cat(sprintf("\nBalayage des autres clés de classe non exacte (marge < 20 ou hors classe) : %d\n", nrow(bal)))
  for (i in seq_len(nrow(bal)))
    cat(sprintf("  %-12s %-10.3g %-14s passe %-3d %s\n", nom_classe(bal$tol[i]), bal$ecart[i],
                if (bal$hors[i]) "HORS CLASSE !" else sprintf("%.3g%s", bal$marge[i], if (bal$marge[i] < 10) " <10 !" else ""),
                bal$graine[i] - GRAINE_BASE_B76, bal$cle[i]))
  exacts <- unique(tab$chemin[tab$tolerance %in% 0 & !admis(tab$verdict)])
  r36 <- CONSTATS_HORS_PLATEFORME$chemin[CONSTATS_HORS_PLATEFORME$plan == "R36"]
  cat(sprintf("Chemins de classe exacte en écart : %d ; lignes de R36 dans CONSTATS_HORS_PLATEFORME : %d ; mêmes chemins : %s\n", length(exacts), length(r36),
              if (setequal(exacts, r36)) "oui" else "non"))
  if (length(exacts)) cat(paste0("  ", exacts, collapse = "\n"), "\n")

  verifier("b76 : poids de tirage, réplications refusées et motifs identiques au nominal à chaque passe", all(tirages))
  verifier("b76 : aucune différence de structure", if (!length(structures)) TRUE else paste(unique(structures), collapse = " ; "))
  verifier("b76 : chaque clé marge/ et table/marge/ présente dans sa classe en vigueur, à marge >= 10 (classe exacte : aucun écart)",
           if (!length(insuffisantes)) TRUE else paste(insuffisantes, collapse = ", "))
  bilan()
  quit(save = "no", status = 0L)
}

# --- entrée, plans et objets nominaux ----------------------------------------------

PLANS <- plans_reference()[if (MODE_385) c("R8", "R9", "R10", "R15", "R16") else if (MODE_497) PLANS_497
                           else if (MODE_430) PLAN_F else c("R15", "R16")]
# Entrée de chaque plan (R9 : reference_defauts, jeu_reference() altéré ; les
# autres : reference, jeu_reference()), comme la batterie.
ENTREES <- entrees_des_plans(PLANS)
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
  # Clés de la structure déclarée (#485, étape P4 de B59 : effet_structure_valeur(_ages) et paramètres structure_*) :
  # sans chemin sous « aucune » (R21, R22), mesurées par le mode b59 sur le plan de R26 (provisoire à P4, définitif à (R)).
  CLES_497 <- c(grep("^table_unique/(resultat/effet_structure_valeur|structure_)", grep("^table_unique/", names(TOLERANCES), value = TRUE),
                     value = TRUE, invert = TRUE), CLES_496, CLES_509)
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
