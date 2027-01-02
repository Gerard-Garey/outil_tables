# -----------------------------------------------------------------------------
#  tests/unitaires/test_vocabulaire_rapport.R : vocabulaire des événements de
#  la transition dans le rapport figé et dans sept messages de refus ou
#  d'avertissement (issue #479, suite de #460 ; spécification
#  d'actuary-approfondi, commentaire 7462753414 de l'issue, forme F479 ;
#  décisions du mainteneur Q1 (a), M772, et Q2 (a), M773 ; citations des
#  références de place hors périmètre, #483, M774)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - littéral de la spécification : formes de vocabulaire_transition(),
#    fragments avant (tête) et après (contrat) de chaque texte, § 2.1 et 2.2 ;
#  - valeur calculée sur la version d'avant (0bfd986, avant #479) : empreinte
#    MD5 des octets et des marques d'encodage des 99 entrées de
#    MENTIONS_RAPPORT, de leurs noms et du titre de la section
#    etape_homogeneite (mêmes valeurs que la spécification, mesurées à
#    b1ffab9 ; table_comparaisons retirée par #524 : 98 entrées, valeurs
#    remesurées) ; texte des sept messages sous la tête ;
#  - identité exacte : élément contrat égal à l'élément tête substitué,
#    textes rendus par ecrire_rapport() et messages levés par
#    construire_table() égaux aux éléments des jeux.
#  Jeu simulé : forme de celui de test_vocabulaire_transition.R (rachat
#  q = 0,05 à tout âge), graine propre 47906011 ; graines des plans 47906002
#  (lignes) et 47906003 (agrégats) ; agrégats écrits à la main pour les
#  messages.
# -----------------------------------------------------------------------------

tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], unlist(l[!k]), collapse = " ; ") }
message_erreur <- function(expr) tryCatch({ force(expr); NA_character_ }, error = function(e) conditionMessage(e))
rf <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
ETATS <- c("tete", "contrat")
utf8 <- function(x) tablexp:::texte_moteur(x)
# Motifs cherchés sur les octets UTF-8 (indépendants de la locale) ; la
# citation « Lignes directrices mortalité » (reference_methode du lissage)
# est hors périmètre (#483), de même que les citations mot pour mot de la note
# II1291-12 dans positionnement_ecart_note (#610, M1135 ; écart à la note) :
# toutes retirées avant la recherche.
MOTIF <- "décès|mortalit"
CITATION <- c("Lignes directrices mortalité", "« la table de mortalité propre d'un organisme »",
              "« aux probabilités conditionnelles de décès de la référence »", "« aux forces de mortalité de la référence »")
porte <- function(x) {
  x <- utf8(x)
  for (ci in CITATION) x <- gsub(ci, "", x, fixed = TRUE)
  grepl(MOTIF, x, useBytes = TRUE)
}
html <- function(x) { h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"; h }
# Empreinte de test_vocabulaire_transition.R : MD5 des lignes
# « encodage:octets », une par chaîne.
empreinte <- function(v) {
  v <- utf8(v)
  s <- paste(Encoding(v), vapply(v, function(c_) paste(as.character(charToRaw(c_)), collapse = ""), "", USE.NAMES = FALSE),
             sep = ":", collapse = "\n")
  f <- tempfile(); on.exit(unlink(f))
  writeBin(charToRaw(s), f)
  unname(tools::md5sum(f))
}
# Substitution des fragments (avant, après) d'une liste, chacun présent une
# fois exactement dans le texte ; NA si un fragment manque ou se répète.
substituer <- function(texte, paires) {
  for (p in paires) {
    n <- lengths(regmatches(texte, gregexpr(p[1L], texte, fixed = TRUE)))
    if (n != 1L) return(NA_character_)
    texte <- sub(p[1L], p[2L], texte, fixed = TRUE)
  }
  texte
}
ev <- "événements de la transition"

# ---- T10 : formes de vocabulaire_transition() et mot_transition() ------------
FORMES <- list(
  tete = c(pluriel = "décès", singulier = "décès", age_moyen = "l'âge moyen au décès",
           de_pluriel = "de décès", de_singulier = "de décès", force = "la force de mortalité",
           mortalite = "la mortalité", probabilites = "probabilités de décès",
           mortalite_nulle = "mortalité nulle", a_mortalite_reelle = "à la mortalité réelle"),
  contrat = c(pluriel = ev, singulier = "événement de la transition",
              age_moyen = "l'âge moyen à l'événement", de_pluriel = "d'événements de la transition",
              de_singulier = "d'événement de la transition", force = "l'intensité de transition",
              mortalite = "l'intensité de transition", probabilites = "probabilités de transition",
              mortalite_nulle = "probabilité de transition nulle", a_mortalite_reelle = "au taux réel de la transition"))
verifier("#479 T10 vocabulaire_transition() et mot_transition() (littéral de la spécification, § 3, point 3) : dix formes sous chaque etat_de ; mot_transition() rend le même mot marqué UTF-8 ; aucun mot du décès ni de la mortalité sous contrat", {
  r <- unlist(lapply(ETATS, function(e) vapply(names(FORMES[[e]]), function(fo) {
    v <- tablexp:::vocabulaire_transition(fo, etat_de = e); w <- tablexp:::mot_transition(fo, etat_de = e)
    identical(utf8(v), FORMES[[e]][[fo]]) && identical(w, FORMES[[e]][[fo]]) &&
      (!grepl("[^\001-\177]", w, useBytes = TRUE) || Encoding(w) == "UTF-8") && (e == "tete" || !porte(w))
  }, NA)))
  noms <- identical(names(tablexp:::VOCABULAIRE_TRANSITION), ETATS) &&
    identical(names(tablexp:::VOCABULAIRE_TRANSITION$tete), names(FORMES$tete)) &&
    identical(names(tablexp:::VOCABULAIRE_TRANSITION$contrat), names(FORMES$tete))
  if (all(r) && length(r) == 20L && noms) TRUE else paste("écart :", paste(names(r)[!r], collapse = ", "), if (!noms) "noms")
})
verifier("#479 T10 mot_transition() gardes (identité exacte) : forme inconnue, etat_de absent, hors forme -> erreur de programmation préfixée du nom de la fonction", {
  f <- tablexp:::mot_transition
  prog <- function(m, motif) !is.na(m) && startsWith(m, "mot_transition() : ") &&
    grepl(motif, m, fixed = TRUE) && grepl("(erreur de programmation)", m, fixed = TRUE)
  tous(list(
    forme = all(vapply(list("plurielle", NA_character_, c("pluriel", "force"), 1), function(fo)
      prog(message_erreur(f(fo, etat_de = "tete")), "forme inconnue"), NA)),
    absent = prog(message_erreur(f("force")), "etat_de absent"),
    hors_forme = all(vapply(list("Tete", "autre", NA_character_, c("tete", "contrat"), factor("tete"), 1, NULL), function(v)
      prog(message_erreur(f("force", etat_de = v)), "hors de la forme admise"), NA))))
})

# ---- T2, T3, T4, T7 : jeu des mentions ---------------------------------------
J <- tablexp:::MENTIONS_RAPPORT_PAR_ETAT_DE
MT <- tablexp:::selon_etat_de(J, "tete")
MC <- tablexp:::selon_etat_de(J, "contrat")
TITRE_SECTION <- tablexp:::SECTIONS_RAPPORT$titre[tablexp:::SECTIONS_RAPPORT$section == "etape_homogeneite"]
# Entrées ajoutées après #479 (#450 ; ADR 0022, points 4.5, 8.2 et 8.3) :
# hors du témoin d'empreinte des 98 entrées d'avant, comptées à part ;
# identiques sous les deux états de départ (aucun mot de la transition).
MENTIONS_450 <- c("zone_1_par_sexe", "hypothese_1_par_sexe", "par_sexe_fin", "table_unique_mention_a",
                  "table_unique_par_sexe", "table_unique_effectif_sans_effet",
                  # #491 (ADR 0022, point 8.2) : voie B, mêmes règles.
                  "table_unique_mention_b", "table_unique_rappel_b", "table_unique_non_mesurable",
                  # #484 (N1 (a), M810) : niveau sans effet sans rôle sexe, ou
                  # sans intervalle sous le rôle sexe (reprise).
                  "table_unique_niveau_sans_effet", "table_unique_niveau_sans_intervalle",
                  # #523 (ADR 0023, point 8.3 ; M888) : mention L111-7 d'E3.8,
                  # section validite_usage, mêmes règles.
                  "validite_usage_l111_7",
                  # #524 (ADR 0023, point 8.4) : section etape_comparaison,
                  # mêmes règles (l'étape n'est admise que sous une transition
                  # d'état d'arrivée deces : ses mentions ne sont jamais
                  # émises sous le contrat).
                  # #529 (ADR 0024, point 8.4) : entrées comparaison_fermee_*,
                  # comprises dans ce motif. #632 : comparaison_rente_ponderee
                  # aussi ; comparaison_table_ponderee, qui porte un mot de la
                  # transition, est dans MENTIONS_588_VOCABULAIRE.
                  setdiff(grep("^comparaison_", names(tablexp:::MENTIONS_RAPPORT), value = TRUE), "comparaison_table_ponderee"),
                  # #530 (ADR 0024, points 6.3 et 10) : sections etape_marge,
                  # table_finale et etape_coherence_regularite, mêmes règles
                  # (l'étape marge n'est admise que sous une transition d'état
                  # d'arrivée deces).
                  "marge_usage", "marge_echelle_qx", "marge_echelle_intensite", "marge_r1", "table_apres_marge",
                  "coherence_marge",
                  # #485 (ADR 0024, points 7.4 et 10.3) : section
                  # etape_table_unique, mêmes règles.
                  "table_unique_effet_structure", "table_unique_effet_structure_valeur",
                  "table_unique_effet_structure_troncature", "table_unique_effet_structure_qx",
                  # #541 (ADR 0020, point 11.3 ; B8 (a), M965) : section
                  # table_finale, mêmes règles (aucun mot de la transition).
                  "zone_fermee_best_estimate",
                  # #588 (avis de forme (0'') de B65, G5) : méthode brass du
                  # positionnement et validation positionnee après un
                  # positionnement ajusté, mêmes règles (aucun mot de la
                  # transition ; positionnement_brass, qui en porte un, est
                  # dans MENTIONS_588_VOCABULAIRE).
                  "positionnement_brass_forme", "positionnement_brass_ecart_note",
                  "validation_positionnee_ajustee", "validation_h0_positionnee_ajustee",
                  "validation_hypotheses_tests_positionnee_ajustee", "validation_monte_carlo_positionnee_ajustee",
                  "titre_positionnement_brass",
                  # #589 : méthode glm_reference du positionnement, mêmes
                  # règles (positionnement_glm_reference, qui porte un mot de
                  # la transition, et positionnement_glm_reference_forme, qui
                  # cite les tables de mortalité sous tete seulement, sont dans
                  # MENTIONS_588_VOCABULAIRE).
                  "positionnement_glm_reference_ecart_note",
                  "titre_positionnement_glm_reference", "validation_positionnee_glm_reference",
                  # #626 (ADR 0027, point 10.2) : pondération par les montants,
                  # sections etape_donnees et etape_exposition, mêmes règles
                  # (aucun mot de la transition).
                  "ponderation_definition_1", "ponderation_definition_2", "ponderation_definition_3",
                  "ponderation_definition_4", "ponderation_paliers", "ponderation_exposition",
                  "ponderation_hypotheses",
                  # #627 : sections etape_brut et etape_homogeneite, mêmes
                  # règles (ponderation_brut et ponderation_concentration, qui
                  # portent un mot de la transition, sont dans
                  # MENTIONS_588_VOCABULAIRE).
                  "ponderation_intervalles", "ponderation_homogeneite",
                  # #632 (ADR 0025, annotation du 24/12/2026) : section
                  # table_finale, mêmes règles (table_ponderee_1,
                  # table_ponderee_certification, positionnement_pondere et
                  # positionnement_forme_ponderee sont dans MENTIONS_588_VOCABULAIRE).
                  "table_ponderee_2", "table_ponderee_3", "table_ponderee_4",
                  # puis section etape_fermeture (section
                  # etape_comparaison : motif ci-dessus).
                  "fermeture_ponderee",
                  # #633 : section etape_validation (validation_ponderee est dans
                  # MENTIONS_588_VOCABULAIRE).
                  "validation_reference_ponderee",
                  # #644 : sections etape_incertitude, table_finale et suffisance, mêmes
                  # règles (aucun mot de la transition).
                  "incertitude_portee", "incertitude_replications", "incertitude_erreurs", "incertitude_non_produite",
                  "incertitude_sans_dispersion", "incertitude_unite_contrat", "incertitude_table_fermee",
                  "zone_fermee_best_estimate_incertitude", "table_incertitude",
                  "largeur_intervalles", "largeur_non_produite",
                  # #531 : marge par quantile, sections etape_marge et table_finale,
                  # mêmes règles.
                  "marge_usage_quantile", "titre_marge_quantile", "marge_echelle_intensite_quantile",
                  "zone_fermee_best_estimate_quantile", "table_apres_marge_quantile")
# Entrées ajoutées par #588, #589, #627, #628, #632 et #633 qui portent le vocabulaire de la
# transition (vt("force"), comme positionnement_methode ; avis
# d'actuary-approfondi, Q7) : hors du témoin d'empreinte, comptées à part,
# contrôlées par SUBST_RAPPORT (T3).
MENTIONS_588_VOCABULAIRE <- c("positionnement_brass", "positionnement_glm_reference", "positionnement_glm_reference_forme",
                              "ponderation_brut", "ponderation_concentration", "positionnement_pondere",
                              "positionnement_forme_ponderee", "table_ponderee_1",
                              "table_ponderee_certification", "comparaison_table_ponderee",
                              # #633 : section etape_validation.
                              "validation_ponderee",
                              # #628 : section table_finale.
                              "table_du_moment",
                              # #531 : même mention sous la marge par quantile.
                              "table_du_moment_quantile")
# Entrées d'avant #479 modifiées depuis, hors du témoin d'empreinte des
# entrées, épinglées à part :
#  - lecture_5 (#524 : détail des q_x de l'étape comparaison en structure
#    seule ; ADR 0023, point 8.1, M885) ; MD5 de lecture_5 avant #524 :
#    7048016f2ffda083ec36798a7d7e6279 ; MD5 des 97 autres entrées après le
#    retrait de table_comparaisons par #524 (98 avant,
#    bbfd4123029f89bd6fa279e13311ce23) : bbfdde3cf7e66f6fdd7b9dd065c63315 ;
#  - positionnement_ecart_note (#610 : écart sur la grandeur multipliée et sur
#    les attendus, citations de la note II1291-12 mot pour mot, option
#    « transpose » sous le contrat, M1134) ; MD5 avant #610 :
#    93fee151b9a2de41a66436d3475693e4 ; MD5 des 96 autres entrées (97 avant,
#    bbfdde3cf7e66f6fdd7b9dd065c63315, avec l'ancienne
#    positionnement_ecart_note) : 6aeb66862d090b0f23639a3295ddc2c5, mesuré
#    identique avant et après #610 ; reprise de #610 (décision du mainteneur
#    du 20/12/2026 : « , soit l'exposition centrale E^c » devient « , que
#    l'outil lit comme l'exposition centrale E^c ») : MD5 avant
#    ebcdb03800b5ad4a43d7b51735f595ff, après 096ed7bb24414d5f13df0243c23c7a51 ;
#  - largeur (#644 : section suffisance, texte de l'étape incertitude absente du
#    plan) ; MD5 avant #644 : a8c3efb864e4371d6f27a642ce15f191 ; MD5 des 95
#    autres entrées (96 avant, 6aeb66862d090b0f23639a3295ddc2c5, avec l'ancienne
#    largeur) : 3bf0b7ed175d8df65108d4004b6d00ec, mesuré identique avant et
#    après #644 ;
#  - validation_lissee (#241 : aucune p sous un ddl inférieur à 1) ; MD5 avant
#    #241 : 5756226192699fc36fd3f261162f198e ; MD5 des 94 autres entrées (95
#    avant, 3bf0b7ed175d8df65108d4004b6d00ec, avec l'ancienne
#    validation_lissee) : cbd3e7b7d43858f297d76867821a2406 ;
#  - validation_h0_lissee (#241, même règle) ; MD5 avant #241 :
#    9bfeb1e10e4313b71e94d9da90b7f4e7 ; MD5 des 93 autres entrées (94 avant,
#    cbd3e7b7d43858f297d76867821a2406, avec l'ancienne validation_h0_lissee) :
#    ac47cb8f9d64eefc2682ca82a0b248ae, mesuré identique avant et après #241 ;
#  - validation_hypotheses_tests, validation_monte_carlo et
#    validation_monte_carlo_positionnee (#667 : X2 et G2 de Monte-Carlo sur des
#    cellules regroupées, exposition tenue pour fixe) ; MD5 avant #667 :
#    2db9a512f99823df6697c3fad853d916, 9c7e2d4e25d55d39256c9af88210901f et
#    fc2962003fe0f3e39a8008b4eef66fd5 ; MD5 des 90 autres entrées (93 avant,
#    ac47cb8f9d64eefc2682ca82a0b248ae, avec les trois anciennes) :
#    33a99cb1795be59bf8dabd1fc853acdc, mesuré identique avant et après #667 ;
#  - validation_h0_lissee (déjà à part) et validation_hypotheses_tests_lissee (#650 :
#    signes, suites et Wilcoxon après lissage, avertissement de #408) ; MD5 avant
#    #650 : ef0af61a6e281b7b4d7ed9a66b2becf0 et f1e2c1976a2b36fa3e28df1175baf566 ;
#    MD5 des 89 autres entrées (90 avant, 33a99cb1795be59bf8dabd1fc853acdc, avec
#    l'ancienne validation_hypotheses_tests_lissee) :
#    4dcea1c8bbb569420146c487396d069c, mesuré identique avant et après #650 ;
#  - validation_monte_carlo et validation_monte_carlo_positionnee (déjà à part),
#    remesurées après #666 (erreur de Monte-Carlo des signes et de Wilcoxon) ; MD5
#    avant #666 : b0ebbc1c0fca62ca4a053190b92e5f60 et
#    e244864c1fd27784d89340aff3746901 ;
#  - tables_reference_parametres (#674 : génération citée dans ce que couvre
#    l'empreinte) ; MD5 avant #674 : 08e235b9954f2c11cc0f2819f209bf5d ; MD5 des 88
#    autres entrées (89 avant, 4dcea1c8bbb569420146c487396d069c, avec l'ancienne
#    tables_reference_parametres) : b3cf98dfdf0f40144fde53538ea1fdc9, mesuré
#    identique avant et après #674.
MODIFIEES_APRES_479 <- c("lecture_5", "positionnement_ecart_note", "largeur", "validation_lissee", "validation_h0_lissee",
                         "validation_hypotheses_tests", "validation_monte_carlo", "validation_monte_carlo_positionnee",
                         "validation_hypotheses_tests_lissee", "tables_reference_parametres")
verifier("#479 T2 élément tete identique au bit (valeur calculée sur la version d'avant, 0bfd986, et spécification ; remesurée après le retrait de table_comparaisons par #524) : MD5 des entrées d'avant hors MODIFIEES_APRES_479 (88 ; lecture_5, positionnement_ecart_note, largeur, validation_lissee, validation_h0_lissee, trois mentions de #667, validation_hypotheses_tests_lissee de #650 et tables_reference_parametres de #674, épinglées à part), des noms des 98 et du titre ; titre_homogeneite égal au titre de SECTIONS_RAPPORT ; MENTIONS_RAPPORT est l'élément tete ; les 6 entrées de #450, les 3 de #491 et les 2 de #484 (MENTIONS_450) en plus, hors du témoin, identiques sous tete et contrat", {
  k <- names(MT) != "titre_homogeneite" & !(names(MT) %in% c(MENTIONS_450, MENTIONS_588_VOCABULAIRE))
  k2 <- k & !(names(MT) %in% MODIFIEES_APRES_479)
  tous(list(
    jeu = is.list(J) && identical(names(J), tablexp:::ETATS_DE_MENTION),
    entrees = identical(empreinte(unname(MT[k2])), "b3cf98dfdf0f40144fde53538ea1fdc9") &&
      identical(empreinte(unname(MT[["tables_reference_parametres"]])), "f3b8ee3cb8775f41650a0abbdc3c1691") &&
      identical(empreinte(unname(MT[["lecture_5"]])), "2eca5ee08326ec574c9ef1b7683801f4") &&
      identical(empreinte(unname(MT[["positionnement_ecart_note"]])), "096ed7bb24414d5f13df0243c23c7a51") &&
      identical(empreinte(unname(MT[["largeur"]])), "d95013d2fa12425c33306cb384a633b4") &&
      identical(empreinte(unname(MT[["validation_lissee"]])), "9910f21aa83e6120b28ec44d558433e0") &&
      identical(empreinte(unname(MT[["validation_h0_lissee"]])), "430df6161e05c54eefa7d9dc2a20bc38") &&
      identical(empreinte(unname(MT[["validation_hypotheses_tests_lissee"]])), "2f82633852b96af1a6f71e61a7efe826") &&
      identical(empreinte(unname(MT[["validation_hypotheses_tests"]])), "58cb8d85655ade6ed5572431273a9eb2") &&
      identical(empreinte(unname(MT[["validation_monte_carlo"]])), "bdc41f759edc119ec6780a54eb1c0f0b") &&
      identical(empreinte(unname(MT[["validation_monte_carlo_positionnee"]])), "9d15cd22de5a4dfcde536057c1a49561"),
    noms = identical(empreinte(names(MT)[k]), "fc30b4c8449dc2d58392a263979866bd"),
    titre = identical(empreinte(unname(MT[["titre_homogeneite"]])), "046fe3f0b4971022e28e77c88cc93ea0") &&
      identical(unname(MT[["titre_homogeneite"]]), TITRE_SECTION) && identical(empreinte(TITRE_SECTION), "046fe3f0b4971022e28e77c88cc93ea0"),
    # 138 entrées et 40 hors du témoin : cinq entrées comparaison_* ajoutées
    # par les décisions du mainteneur du 10/12/2026 (M893, M897 ; #524),
    # table_comparaisons retirée par #524 (ADR 0023, point 8.2),
    # comparaison_ligne_sexe et comparaison_ligne_decalages ajoutées (clé
    # naturelle des mentions de ligne, constat F1 de la revue finale de #524) ;
    # 144 et 46 : six entrées de l'étape marge (#530) ; 154 et 56 : dix
    # entrées comparaison_fermee_* de la fermeture déclarée d'une table de
    # comparaison (#529, dont deux pour la table synthétique) ; 158 et 60 :
    # quatre entrées de l'effet de structure (#485, dont deux de sa reprise :
    # troncature et combinaison en q_x) ; 159 et 61 : mention de la zone
    # fermée sous un usage best estimate (#541) ; 167 et 69 : huit entrées
    # de la méthode brass (#588), dont une au vocabulaire de la transition
    # (MENTIONS_588_VOCABULAIRE) ; 172 et 74 : cinq entrées de la méthode
    # glm_reference (#589), dont deux dans MENTIONS_588_VOCABULAIRE : une
    # au vocabulaire de la transition (positionnement_glm_reference), une qui
    # cite les tables de mortalité sous tete seulement
    # (positionnement_glm_reference_forme) ; décompte remesuré (#597, point 7) ;
    # 179 et 81 : sept entrées de la pondération par les montants (#626) ;
    # 183 et 85 : quatre autres (#627), dont deux au vocabulaire de la
    # transition (MENTIONS_588_VOCABULAIRE) ; 190 et 92 : sept entrées de la
    # table pondérée (#632), dont quatre dans MENTIONS_588_VOCABULAIRE ; 193 et
    # 95 : trois entrées des étapes fermeture et comparaison (#632), dont une
    # dans MENTIONS_588_VOCABULAIRE ; 195 et 97 : validation_ponderee, dans
    # MENTIONS_588_VOCABULAIRE, et validation_reference_ponderee (#633) ;
    # 196 et 98 : table_du_moment (#628), dans MENTIONS_588_VOCABULAIRE ; 207 et
    # 109 : onze entrées de l'étape incertitude (#644) ; 213 et 115 : six entrées de
    # la marge par quantile (#531), dont table_du_moment_quantile dans
    # MENTIONS_588_VOCABULAIRE.
    nombre = length(MT) == 213L && sum(!k) == 115L && all(MENTIONS_450 %in% names(MT)) &&
      identical(MT[MENTIONS_450], MC[MENTIONS_450]),
    mentions = identical(tablexp:::MENTIONS_RAPPORT, MT)))
})
# Substitutions de la spécification, § 2.1 (fragment sous tete, fragment sous
# contrat), par entrée.
SUBST_RAPPORT <- list(
  titre_homogeneite = list(c("conditionnels aux décès de chaque strate)", paste0("conditionnels aux ", ev, " de chaque strate)"))),
  lissage_conservation = list(c("aucune conservation des décès.", paste0("aucune conservation des ", ev, "."))),
  positionnement_methode = list(
    c("O est le nombre de décès observés", "O est le nombre d'événements de la transition observés"),
    c("le nombre de décès attendus sous la table", "le nombre d'événements de la transition attendus sous la table"),
    c("multiplie par theta la force de mortalité de la référence",
      "multiplie par theta l'intensité de transition de la référence")),
  positionnement_forme = list(c("suppose que la mortalité du segment a", "suppose que l'intensité de transition du segment a")),
  # #588 (Q7) : force de la référence, comme positionnement_methode.
  positionnement_brass = list(c("soit la force de mortalité mu_x", "soit l'intensité de transition mu_x")),
  # #589 : force de la référence, comme positionnement_brass.
  positionnement_glm_reference = list(c("est la force de mortalité de la référence",
                                        "est l'intensité de transition de la référence")),
  # #589 (C3) : exemple des tables de mortalité omis sous le contrat
  # (précédent de validation_unite_non_determinee, M772).
  positionnement_glm_reference_forme = list(c(
    "(cas des tables de mortalité usuelles aux âges adultes, de forme proche de celle de Gompertz ;",
    "(cas d'une référence de forme proche de celle de Gompertz ;")),
  # #627 (textes d'actuary-approfondi, § 3.3) : grandeur estimée et légende de
  # NA de la table des taux pondérés.
  ponderation_brut = list(c("la même grandeur si la force de mortalité dépend", "la même grandeur si l'intensité de transition dépend")),
  ponderation_concentration = list(c("« non défini : aucun décès dans la cellule »",
                                     "« non défini : aucun événement de la transition dans la cellule »")),
  # #632, #633 (textes d'actuary-approfondi du 24/12/2026) ; la certification, jamais
  # rendue sous le contrat, y est remplacée par « Sans objet ».
  positionnement_pondere = list(
    c("la somme des montants des décès observés", "la somme des montants des événements de la transition observés"),
    c("par theta^w la force de mortalité de la référence", "par theta^w l'intensité de transition de la référence"),
    c("les nombres de décès observés et attendus", "les nombres d'événements de la transition observés et attendus"),
    c("la même grandeur si la mortalité dépend", "la même grandeur si l'intensité de transition dépend")),
  positionnement_forme_ponderee = list(c("suppose que la mortalité du segment, pondérée",
                                         "suppose que l'intensité de transition du segment, pondérée")),
  validation_ponderee = list(c("le rapport des montants des décès observés",
                               "le rapport des montants des événements de la transition observés")),
  table_ponderee_1 = list(c("les montants des décès aux", "les montants des événements de la transition aux")),
  comparaison_table_ponderee = list(c("à la pondération, si la mortalité dépend du montant",
                                      "à la pondération, si l'intensité de transition dépend du montant")),
  table_ponderee_certification = list(c(unname(MT[["table_ponderee_certification"]]),
                                        "Sans objet : pondération par les montants refusée sous une transition du contrat.")),
  # #628 : même règle, jamais rendue sous le contrat.
  table_du_moment = list(c(unname(MT[["table_du_moment"]]), "Sans objet : mention propre à la transition de la personne.")),
  table_du_moment_quantile = list(c(unname(MT[["table_du_moment_quantile"]]), "Sans objet : mention propre à la transition de la personne.")),
  # #610 (M1134) : force de la référence, comme positionnement_methode, et
  # transposition de la méthode de la note sous le contrat (précédent M772).
  positionnement_ecart_note = list(
    c("l'outil multiplie la force de mortalité de la référence",
      "l'outil multiplie l'intensité de transition de la référence"),
    c("que q~_x est grand.", "que q~_x est grand. L'outil transpose à la transition étudiée la méthode de la note.")),
  homogeneite_portee = list(
    c("tests du score conditionnels aux décès de chaque strate", paste0("tests du score conditionnels aux ", ev, " de chaque strate")),
    c("conditionnellement aux décès de chaque strate ;", paste0("conditionnellement aux ", ev, " de chaque strate ;"))),
  validation_positionnee = list(c("conditionnellement aux décès observés de chaque segment",
                                  paste0("conditionnellement aux ", ev, " observés de chaque segment"))),
  validation_h0_positionnee = list(c(
    "Conditionnellement aux décès observés O_s de chaque segment, les décès des cellules retenues",
    paste0("Conditionnellement aux ", ev, " observés O_s de chaque segment, les ", ev, " des cellules retenues"))),
  validation_h0_lissee = list(c("ajustée sur ces décès (nu_s", paste0("ajustée sur ces ", ev, " (nu_s"))),
  # #650 : seconde substitution, avertissement de #408.
  validation_hypotheses_tests_lissee = list(c("ajustée sur ces mêmes décès :", paste0("ajustée sur ces mêmes ", ev, " :")),
                                            c("entre deux âges à décès :", paste0("entre deux âges à ", ev, " :"))),
  validation_monte_carlo_positionnee = list(
    c("les décès D*_c", paste0("les ", ev, " D*_c")),
    c("conditionnellement aux décès observés O_s du segment", paste0("conditionnellement aux ", ev, " observés O_s du segment"))),
  validation_unite_non_determinee = list(c(
    "atteint quand les événements d'une tête sont simultanés, comme un décès compté sur chacun de ses contrats ;",
    "atteint quand les événements de la transition des contrats d'une même tête sont simultanés ;")))
verifier("#479 T3 élément contrat (identité exacte et littéral de la spécification, § 2.1) : mêmes clés dans le même ordre ; les entrées visées égales à l'élément tete substitué ; toutes les autres identiques ; marqué UTF-8 ; aucun « décès » ni « mortalit » hors validation_unite_contrat (jamais émise sous le contrat, D-460-1), les entrées comparaison_*, table_unique_effet_structure et marge_echelle_intensite_quantile (étapes refusées sous le contrat)", {
  vises <- names(SUBST_RAPPORT)
  autres <- setdiff(names(MT), vises)
  na <- grepl("[^\001-\177]", MC, useBytes = TRUE)
  tous(list(
    cles = identical(names(MC), names(MT)),
    vises = all(vapply(vises, function(k) identical(substituer(unname(MT[[k]]), SUBST_RAPPORT[[k]]), unname(MC[[k]])), NA)),
    autres = identical(MC[autres], MT[autres]),
    utf8 = all(Encoding(MC[na]) == "UTF-8"),
    # table_unique_effet_structure (#485, reprise : « plus de décès que les
    # tables par sexe », texte d'actuary) : jamais émise sous le contrat,
    # l'étape table_unique y étant refusée (table_unique_transition_contrat),
    # comme les entrées comparaison_*. marge_echelle_intensite_quantile (#531 ;
    # risque de décès) : même cas, l'étape marge étant refusée sous le contrat
    # (marge_transition_hors_deces).
    sans_deces = identical(setdiff(names(MC)[porte(MC)], c(grep("^comparaison_", names(MC), value = TRUE),
                                                           "table_unique_effet_structure", "marge_echelle_intensite_quantile")),
                           "validation_unite_contrat"),
    tete_deces = all(porte(MT[vises]))))
})
verifier("#479 T4 validation_h0_lissee de chaque élément égale à l'élément de même etat_de de HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE (identité exacte)",
         all(vapply(ETATS, function(e) identical(unname(tablexp:::selon_etat_de(J, e)[["validation_h0_lissee"]]),
                                                 tablexp:::selon_etat_de(tablexp:::HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE, e)), NA)))
verifier("#479 T7 garde sur le code : MENTIONS_RAPPORT défini une seule fois dans R/*.R (sélection de l'élément tete), MENTIONS_RAPPORT_PAR_ETAT_DE une fois par jeux_par_etat_de() ; aucun rendu de R/rapport.R ne lit MENTIONS_RAPPORT", {
  lignes <- unlist(lapply(list.files(file.path(RACINE, "R"), pattern = "\\.[Rr]$", full.names = TRUE), function(f)
    readLines(f, encoding = "UTF-8", warn = FALSE)))
  code <- sub("#.*$", "", lignes)
  tous(list(
    definition = identical(grep("^MENTIONS_RAPPORT <-", lignes, value = TRUE),
                           "MENTIONS_RAPPORT <- selon_etat_de(MENTIONS_RAPPORT_PAR_ETAT_DE, \"tete\")"),
    jeu = length(grep("^MENTIONS_RAPPORT_PAR_ETAT_DE <- jeux_par_etat_de\\(", lignes)) == 1L,
    lectures = length(grep("\\bMENTIONS_RAPPORT\\b", code)) == 1L))
})

# ---- Rapports sous chaque transition (T1, T5) ---------------------------------
GM <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
PERIODE <- list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31"))
JEU <- local({
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  loi <- list(deces = list(table = GM, facteurs = c(H = 1, F = 0.6)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme_multi", n = 1500, proportion_hommes = 0.5, age_min = 20, age_max = 75,
             origine = as.Date("2005-01-01"), loi_contrats = c(0.5, 0.5))
  j <- simuler_portefeuille(loi, pf, PERIODE, 47906011L)
  j$segment <- paste0("s", stats::ave(seq_len(nrow(j)), j$id_tete, FUN = seq_along))
  j
})
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
           date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie", segment = "segment")
TR <- table_reference(data.frame(age = 0:120, sexe = "ensemble", qx = 0.05), "table constante 5 %", "importee", "test")
TRANSITIONS_479 <- list(contrat = list(depart = "en_cours", arrivee = "rachat"),
                        tete = list(depart = "vivant", arrivee = "deces"))
sans_null <- function(l) l[!vapply(l, is.null, NA)]
plan <- function(e, etapes, segmentation = if (e == "contrat") "segment" else "sexe", graine = 47906002L)
  sans_null(list(transition = TRANSITIONS_479[[e]], periode = PERIODE, delai_declaration = 0,
                 segmentation = segmentation,
                 graine = graine,
                 validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
                 etapes = c(list(donnees = list(exclusions = character(0)),
                                                  exposition = list(convention = "plus_fine", par_annee = FALSE)), etapes)))
VAL_LISSEE <- list(relation_table = "lissee", plage_ages = c(50, 80), tranches_age = c(50, 65), niveau = 0.95, replications = 19)
PLANS <- list(
  homogeneite = list(homogeneite = list(plage_ages = c(20, 80), tranches_age = c(20, 50), replications = 19)),
  positionnee = list(
    positionnement = list(methode = "smr", table_reference = "tr", plage_ages = c(20, 80), niveau = 0.95),
    validation = list(table_reference = "tr", relation_table = "positionnee", plage_ages = c(20, 80),
                      tranches_age = c(20, 50), niveau = 0.95, replications = 19)),
  wh_quadratique = list(brut = list(estimateurs = "binomial", niveau = 0.95),
    lissage = list(methode = "wh_quadratique", plage_ages = c(50, 80), ordre_difference = 2, critere_lissage = "declare",
                   ponderation = "exposition", parametre_lissage = 100), validation = VAL_LISSEE),
  wh_poisson = list(brut = list(estimateurs = "poisson", niveau = 0.95),
    lissage = list(methode = "wh_poisson", plage_ages = c(50, 80), ordre_difference = 2, critere_lissage = "declare",
                   niveau = 0.95, parametre_lissage = 100), validation = VAL_LISSEE))
X <- lapply(stats::setNames(ETATS, ETATS), function(e) stats::setNames(lapply(names(PLANS), function(p)
  construire_table(JEU, ROLES, plan(e, PLANS[[p]]), tables_reference = if (p == "positionnee") list(tr = TR))), names(PLANS)))
# Agrégats (unité non déterminée, Q1) : positionnement, homogénéité et
# validation, sous chaque transition.
EL <- construire_table(JEU, ROLES, plan("tete", list(), graine = NULL))$etapes$exposition$resultat$exposition
AGG <- data.frame(sexe = EL$sexe, age = EL$age, ec = EL$exposition_centrale,
                  ei = EL$exposition_centrale + EL$complement_initial_cellule, d = EL$evenements, stringsAsFactors = FALSE)
R_AG <- c(sexe = "sexe", age = "age", exposition_centrale = "ec", exposition_initiale = "ei", evenements = "d")
plan_ag <- function(e, etapes, graine = NULL)
  sans_null(list(transition = TRANSITIONS_479[[e]], periode = PERIODE, delai_declaration = 0,
                 segmentation = "sexe",
                 graine = graine,
                 validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
                 etapes = c(list(donnees = list(exclusions = character(0)),
                                                  exposition = list(convention = "dernier_anniversaire", par_annee = FALSE)),
                                             etapes)))
PAG <- list(positionnement = list(methode = "smr", table_reference = "tr", plage_ages = c(20, 80), niveau = 0.95),
            homogeneite = list(plage_ages = c(20, 80), tranches_age = c(20, 50), replications = 19),
            validation = list(table_reference = "tr", relation_table = "independante", plage_ages = c(20, 80),
                              tranches_age = c(20, 50), niveau = 0.95, replications = 19))
for (e in ETATS) X[[e]]$agregats <- construire_table(AGG, R_AG, plan_ag(e, PAG, 47906003L), tables_reference = list(tr = TR))
# Avertissement lissage_bord_sans_deces (wh_poisson, z = 2, H sans événement
# aux âges 40 à 42), recopié dans le rapport.
ag <- function(age, d, sexe = "H", ec = 100, ei = ec)
  data.frame(sexe = sexe, age = age, ec = ec, ei = ei, d = d, stringsAsFactors = FALSE)
d_reg <- function(ages) round(100 * 0.01 * exp(0.08 * (ages - 40))) + 1
LP <- function(plage) list(brut = list(estimateurs = "poisson", niveau = 0.95),
  lissage = list(methode = "wh_poisson", plage_ages = plage, ordre_difference = 2, critere_lissage = "declare",
                 niveau = 0.95, parametre_lissage = 100))
LQ <- function(plage) list(brut = list(estimateurs = "binomial", niveau = 0.95),
  lissage = list(methode = "wh_quadratique", plage_ages = plage, ordre_difference = 2, critere_lissage = "declare",
                 ponderation = "exposition", parametre_lissage = 100))
for (e in ETATS) X[[e]]$bord <- construire_table(ag(40:70, c(0, 0, 0, d_reg(43:70))), R_AG, plan_ag(e, LP(c(40, 70))))
H <- lapply(X, function(l) lapply(l, html))

verifier("#479 T1 rapport figé sous une transition du contrat (identité exacte ; échoue avant #479) : six objets (homogénéité ; positionnement et validation positionnee ; wh_quadratique et validation lissee ; wh_poisson et validation lissee ; agrégats avec positionnement, homogénéité et validation ; avertissement lissage_bord_sans_deces) sans « décès » ni « mortalit » hors les citations de CITATION (#483 ; #610, M1135) ; témoin sous la tête : chaque rapport en porte", {
  lignes <- function(h) strsplit(h, "\n", fixed = TRUE)[[1L]]
  r <- vapply(H$contrat, function(h) { l <- lignes(h); paste(substr(l[porte(l)], 1L, 80L), collapse = " | ") }, "")
  t <- vapply(H$tete, function(h) any(porte(lignes(h))), NA)
  if (all(r == "") && all(t) && length(r) == 6L) TRUE
  else paste("contrat :", paste(names(r)[r != ""], r[r != ""], collapse = " ; "), "; témoin :", paste(names(t)[!t], collapse = ", "))
})
verifier("#479 T5 titre de la section etape_homogeneite (identité exacte) : dans chaque rapport, deux occurrences (navigation et <h2>) du titre de l'élément de son etat_de, aucune de l'autre", {
  n <- function(h, t) lengths(regmatches(h, gregexpr(paste0(">", tablexp:::echapper_html(t), "<"), h, fixed = TRUE)))
  r <- unlist(lapply(ETATS, function(e) {
    autre <- setdiff(ETATS, e)
    vapply(H[[e]], function(h) n(h, tablexp:::selon_etat_de(J, e)[["titre_homogeneite"]]) == 2L &&
             n(h, tablexp:::selon_etat_de(J, autre)[["titre_homogeneite"]]) == 0L, NA)
  }))
  if (all(r)) TRUE else paste("écart :", paste(names(r)[!r], collapse = ", "))
})
verifier("#479 rapport figé (identité exacte) : sous chaque etat_de, chaque mention visée de son élément présente dans le rapport qui la rend (échappée), celle de l'autre élément absente", {
  rendus <- list(homogeneite = "homogeneite_portee",
                 positionnee = c("positionnement_methode", "positionnement_forme", "positionnement_ecart_note",
                                 "validation_positionnee", "validation_h0_positionnee", "validation_monte_carlo_positionnee"),
                 wh_quadratique = c("lissage_conservation", "validation_h0_lissee", "validation_hypotheses_tests_lissee"),
                 wh_poisson = c("validation_h0_lissee", "validation_hypotheses_tests_lissee"),
                 agregats = "validation_unite_non_determinee")
  dans <- function(h, t) grepl(tablexp:::echapper_html(t), h, fixed = TRUE)
  r <- unlist(lapply(ETATS, function(e) unlist(lapply(names(rendus), function(p) vapply(rendus[[p]], function(k)
    dans(H[[e]][[p]], tablexp:::selon_etat_de(J, e)[[k]]) &&
      !dans(H[[e]][[p]], tablexp:::selon_etat_de(J, setdiff(ETATS, e))[[k]]), NA)))))
  if (all(r) && length(r) == 26L) TRUE else paste("écart :", paste(names(r)[!r], collapse = ", "))
})

# ---- T6 : etat_de_rapport() ---------------------------------------------------
verifier("#479 T6 etat_de_rapport() (identité exacte) : rend l'etat_de de fiche/transition_code pour chaque code de TRANSITIONS ; transition_code absent, NA, inconnu, de longueur 2 ou 0, numérique, fiche absente -> refus rapport_objet_invalide du module rapport ; objet construit dont transition_code et l'empreinte du résultat sont refaits -> ecrire_rapport() refuse rapport_objet_invalide ; transition_code seul modifié -> objet_modifie (contrôle 3)", {
  T <- tablexp:::TRANSITIONS
  f <- function(tc) list(fiche = list(transition_code = tc))
  bons <- vapply(seq_len(nrow(T)), function(i) identical(tablexp:::etat_de_rapport(f(T$code[i])), T$etat_de[i]), NA)
  mauvais <- list(absent = list(fiche = list()), sans_fiche = list(), na = f(NA_character_), inconnu = f("autre"),
                  deux = f(T$code), vide = f(character(0)), nombre = f(1))
  r <- vapply(mauvais, function(x) {
    e <- rf(tablexp:::etat_de_rapport(x)); !is.null(e) && identical(e$module, "rapport") && identical(e$motif, "rapport_objet_invalide")
  }, NA)
  x <- X$contrat$homogeneite
  x$fiche$transition_code <- "autre"
  seul <- rf(ecrire_rapport(x))
  x$fiche$empreintes$resultat <- tablexp:::empreinte_resultat(x)
  refait <- rf(ecrire_rapport(x))
  tous(list(bons = all(bons) && length(bons) == 2L, mauvais = all(r),
            seul = !is.null(seul) && identical(seul$motif, "objet_modifie"),
            refait = !is.null(refait) && identical(refait$motif, "rapport_objet_invalide") &&
              grepl("fiche/transition_code", conditionMessage(refait), fixed = TRUE)))
})

# ---- T8, T9 : sept messages sous chaque transition ---------------------------
# Déclencheurs (spécification, § 1.2), de bout en bout par construire_table().
TRH <- table_reference(data.frame(age = 0:120, sexe = "ensemble", qx = 0.01), "table 1 %", "importee", "test")
message_de <- function(e, code) {
  hf <- rbind(ag(40:60, d_reg(40:60)), ag(40:60, 0, sexe = "F"))
  m <- switch(code,
    lissage_interpolation_deces_nul = rf(construire_table(ag(c(40, 60), c(0, 3)), R_AG, plan_ag(e, LP(c(40, 60))))),
    lissage_maximum_inexistant = rf(construire_table(ag(40:60, c(rep(0, 20), 5)), R_AG, plan_ag(e, LP(c(40, 60))))),
    lissage_bord_sans_deces = { a <- X[[e]]$bord$avertissements
      list(module = "lissage", motif = a$code[a$code == code], message = a$message[a$code == code]) },
    lissage_evenement_sans_exposition = {
      j <- JEU
      if (e == "tete") j$segment <- "s1"
      z <- JEU[1L, ]; z$id_contrat <- "Z1"; z$id_tete <- "TZ"; z$segment <- "s9"; z$date_naissance <- as.Date("1960-03-01")
      z$date_entree <- as.Date("2020-06-01"); z$date_sortie <- as.Date("2020-06-01")
      z$cause_sortie <- if (e == "contrat") "rachat" else "deces"
      rf(construire_table(rbind(j, z), ROLES, plan(e, LP(c(50, 80)), segmentation = "segment", graine = NULL))) },
    lissage_effectif_inferieur_aux_evenements = rf(construire_table(ag(40:60, c(30, d_reg(41:60)), ec = 20, ei = 20), R_AG,
                                                                    plan_ag(e, LQ(c(40, 60))))),
    lissage_sans_deces = rf(construire_table(hf, R_AG, plan_ag(e, LP(c(40, 60))))),
    positionnement_sans_deces = rf(construire_table(hf, R_AG, plan_ag(e, list(positionnement = list(
      methode = "smr", table_reference = "tr", plage_ages = c(40, 60), niveau = 0.95))), tables_reference = list(tr = TRH))))
  if (is.null(m)) return(NULL)
  list(module = m$module, motif = m$motif, message = if (is.null(m$message)) conditionMessage(m) else m$message)
}
# Textes sous la tête : valeur calculée sur la version d'avant (0bfd986),
# inchangés par #479.
MESSAGES_TETE <- c(
  lissage_interpolation_deces_nul = paste(
    "Lissage : 1 segment(s) comptent exactement z = 2 cellule(s) exposée(s) (E^c > 0), dont au moins une sans décès,",
    "sur la plage d'âges 40 à 60 : sexe = « H » (âge(s) sans décès : 40). La vraisemblance de Poisson pénalisée y",
    "interpole les taux bruts et ln mu tend vers -infini aux cellules sans décès : aucun maximum fini, aucune table",
    "lissée n'est produite (élargir la plage d'âges ou réduire l'ordre des différences)."),
  lissage_maximum_inexistant = paste(
    "Lissage : 1 segment(s) sans maximum fini de la vraisemblance de Poisson pénalisée sur la plage d'âges 40 à 60",
    "(z = 2) : sexe = « H » (âge(s) avec décès : 60, C = 1). Le maximum existe si et seulement si C >= z, C",
    "décompte des blocs de cellules exposées consécutives avec décès (un bloc de L cellules compte L s'il contient",
    "la première ou la dernière cellule exposée, sinon L arrondi au pair supérieur) ; la condition ne dépend ni de",
    "lambda ni des effectifs. Élargir la plage d'âges, regrouper des segments ou prendre ordre_difference au plus",
    "égal au plus petit C cité."),
  lissage_bord_sans_deces = paste(
    "Lissage, sexe = « H » : aucun décès observé sur 3 cellule(s) consécutive(s) du bord inférieur (âge(s) 40,",
    "41, 42) de la plage d'âges 40 à 70 (z = 2). L'absence de décès y est compatible avec des taux arbitrairement",
    "petits : la table lissée y suit approximativement le prolongement, ajusté sur les âges voisins, de la partie non",
    "pénalisée du lissage (polynôme de degré z - 1 en ln mu), et peut y être très inférieure à la mortalité",
    "réelle sans qu'aucun refus ni la validation ne le signale (lire qx et borne_sup_credibilite de la table lissée à",
    "ces âges). Remèdes : restreindre la plage d'âges aux âges où des décès sont observés, réduire l'ordre des",
    "différences, ou raccorder ces âges à une table de référence ou les fermer. Aucune valeur n'est modifiée."),
  lissage_evenement_sans_exposition = paste(
    "Lissage : 1 cellule(s) de la plage d'âges 50 à 80 sans exposition centrale (E^c = 0) qui comptent des décès :",
    "segment = « s9 » (âge 60 : D = 1). La vraisemblance de Poisson y est nulle quel que soit mu (attendu E^c mu",
    "nul, décès observés) : le lissage est refusé."),
  lissage_effectif_inferieur_aux_evenements = paste(
    "Lissage : 1 cellule(s) de la plage d'âges 40 à 60 dont l'exposition initiale est inférieure au nombre de décès",
    "(état effectif_inferieur_aux_evenements de l'estimateur binomial : q^ = D / E^i n'est pas défini) : sexe = « H »",
    "(âge 40 : D = 30, E^i = 20). Le lissage quadratique est refusé."),
  lissage_sans_deces = paste(
    "Lissage : 1 segment(s) sans décès observé sur la plage d'âges 40 à 60 : sexe = « F ». La table lissée serait",
    "à mortalité nulle : le lissage est refusé."),
  positionnement_sans_deces = paste(
    "Positionnement : 1 segment(s) sans décès observé sur les cellules retenues de la plage d'âges 40 à 60 : sexe =",
    "« F » (A = 21.105705292353029). theta = O / A = 0 donnerait une table à mortalité nulle : le positionnement",
    "est refusé. L'étape validation (relation independante) donne, sur ces données, le SMR et sa borne supérieure",
    "exacte -ln(alpha/2) / A."))
ev1 <- "événement de la transition"
# Substitutions de la spécification, § 2.2 (fragment sous tete, fragment sous
# contrat), par message.
SUBST_MESSAGES <- list(
  lissage_interpolation_deces_nul = list(
    c("sans décès, sur", paste0("sans ", ev1, ", sur")),
    c("aux cellules sans décès :", paste0("aux cellules sans ", ev1, " :")),
    c("(âge(s) sans décès : ", paste0("(âge(s) sans ", ev1, " : "))),
  lissage_maximum_inexistant = list(
    c("consécutives avec décès (un bloc", paste0("consécutives avec ", ev1, " (un bloc")),
    c("(âge(s) avec décès : ", paste0("(âge(s) avec ", ev1, " : "))),
  lissage_bord_sans_deces = list(
    c("aucun décès observé sur", paste0("aucun ", ev1, " observé sur")),
    c("L'absence de décès y est", paste0("L'absence d'", ev1, " y est")),
    c("très inférieure à la mortalité réelle sans", "très inférieure au taux réel de la transition sans"),
    c("aux âges où des décès sont observés", paste0("aux âges où des ", ev, " sont observés")),
    c("à une table de référence ou les fermer.", "à une table de référence.")),
  lissage_evenement_sans_exposition = list(
    c("qui comptent des décès : ", paste0("qui comptent des ", ev, " : ")),
    c("(attendu E^c mu nul, décès observés)", paste0("(attendu E^c mu nul, ", ev, " observés)"))),
  lissage_effectif_inferieur_aux_evenements = list(
    c("inférieure au nombre de décès (état", "inférieure au nombre d'événements de la transition (état")),
  lissage_sans_deces = list(
    c("sans décès observé sur la plage", paste0("sans ", ev1, " observé sur la plage")),
    c("serait à mortalité nulle :", "serait à probabilité de transition nulle :")),
  positionnement_sans_deces = list(
    c("sans décès observé sur les cellules retenues", paste0("sans ", ev1, " observé sur les cellules retenues")),
    c("une table à mortalité nulle :", "une table à probabilité de transition nulle :")))
MSG <- lapply(stats::setNames(ETATS, ETATS), function(e)
  lapply(stats::setNames(names(MESSAGES_TETE), names(MESSAGES_TETE)), function(k) message_de(e, k)))
MODULES_479 <- c(lissage_interpolation_deces_nul = "lissage", lissage_maximum_inexistant = "lissage",
                 lissage_bord_sans_deces = "lissage", lissage_evenement_sans_exposition = "lissage",
                 lissage_effectif_inferieur_aux_evenements = "lissage", lissage_sans_deces = "lissage",
                 positionnement_sans_deces = "positionnement")
verifier("#479 T8 sept messages déclenchés de bout en bout par construire_table() sous chaque transition (mesure du déclenchement ; module et code attendus)", {
  r <- unlist(lapply(ETATS, function(e) vapply(names(MODULES_479), function(k) {
    m <- MSG[[e]][[k]]
    !is.null(m) && identical(m$module, MODULES_479[[k]]) && identical(m$motif, k) && length(m$message) == 1L
  }, NA)))
  if (all(r)) TRUE else paste("non déclenchés :", paste(names(r)[!r], collapse = ", "))
})
verifier("#479 T8 sept messages sous la tête identiques au bit à la version d'avant (valeur calculée à 0bfd986) ; sous le contrat, texte de la tête substitué par les fragments de la spécification, § 2.2 (littéral ; échoue avant #479), sans « décès » ni « mortalit » ; marqués UTF-8", {
  r <- vapply(names(MESSAGES_TETE), function(k) {
    t <- MSG$tete[[k]]$message; c_ <- MSG$contrat[[k]]$message
    identical(t, MESSAGES_TETE[[k]]) && identical(c_, substituer(MESSAGES_TETE[[k]], SUBST_MESSAGES[[k]])) &&
      !porte(c_) && Encoding(t) == "UTF-8" && Encoding(c_) == "UTF-8"
  }, NA)
  if (all(r)) TRUE else paste("écart :", paste(names(r)[!r], collapse = ", "))
})
verifier("#479 T9 lissage_bord_sans_deces (Q2, M773 ; littéral) : remède « ou les fermer » sous la tête seulement, absent sous le contrat (fermeture refusée sous une transition du contrat, #461)",
         grepl("table de référence ou les fermer.", MSG$tete$lissage_bord_sans_deces$message, fixed = TRUE) &&
           !grepl("fermer", MSG$contrat$lissage_bord_sans_deces$message, fixed = TRUE) &&
           grepl("table de référence. Aucune valeur", MSG$contrat$lissage_bord_sans_deces$message, fixed = TRUE))
