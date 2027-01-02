# -----------------------------------------------------------------------------
#  tests/unitaires/test_vocabulaire_transition.R : vocabulaire des événements
#  de la transition dans les textes de statut et les hypothèses, hors mention
#  d'indépendance (issue #460, suite de #403 ; spécification
#  d'actuary-approfondi du 06/12/2026, visa d'actuary, M749 ; décisions du
#  mainteneur D-460-1 : mention validation_unite_contrat inchangée et test de
#  garde ; D-460-2 : rapport figé et messages hors périmètre, #479)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - littéral de la spécification : mots de vocabulaire_transition(),
#    fragments avant et après de chaque ligne changée, lignes changées table
#    par table, texte de la mention validation_unite_contrat ;
#  - valeur calculée sur la version d'avant (b48d566, avant #460) : empreinte
#    MD5 des octets et des marques d'encodage de chaque élément (tete,
#    contrat) des six tables, égale sous les installations C.UTF-8 et C ;
#  - identité exacte : élément contrat d'avant retrouvé en défaisant les
#    substitutions sur les seules lignes visées, concordance du domaine avec TRANSITIONS$etat_de, textes restitués par
#    construire_table() égaux aux éléments des jeux.
#  Aucun nom de transition n'est testé : le vocabulaire est indexé par le
#  porteur de l'état de départ (etat_de). Jeu simulé : portefeuille à deux
#  contrats par tête au plus (graine 46006001), rachat q = 0,05 à tout âge ;
#  graine des plans 46006002.
# -----------------------------------------------------------------------------

tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], unlist(l[!k]), collapse = " ; ") }
message_erreur <- function(expr) tryCatch({ force(expr); NA_character_ }, error = function(e) conditionMessage(e))
ETATS <- c("tete", "contrat")
# Motif [dD][ée]c[èe]s de la spécification, cherché sur les octets UTF-8
# (indépendant de la locale).
MOTIF_DECES <- "[dD](\u00e9|e)c(\u00e8|e)s"
# Chaînes en UTF-8 marqué, sans traduire les octets UTF-8 non marqués
# (texte_moteur() ; enc2utf8() les traduirait depuis le codage natif sous la
# locale C : les littéraux non ASCII des tables du lissage ne sont marqués
# qu'à la lecture par l'étape).
utf8 <- function(x) tablexp:::texte_moteur(x)
porte_deces <- function(x) grepl(MOTIF_DECES, utf8(x), useBytes = TRUE)
# Chaînes d'une table : colonne statut d'un data.frame, ou la chaîne.
chaines <- function(x) if (is.data.frame(x)) x$statut else x
jeu <- function(n) get(paste0(n, "_PAR_ETAT_DE"), envir = asNamespace("tablexp"))

# ---- vocabulaire_transition() ------------------------------------------------
VOCABULAIRE <- list(
  tete = c(pluriel = "d\u00e9c\u00e8s", singulier = "d\u00e9c\u00e8s", age_moyen = "l'\u00e2ge moyen au d\u00e9c\u00e8s"),
  contrat = c(pluriel = "\u00e9v\u00e9nements de la transition", singulier = "\u00e9v\u00e9nement de la transition",
              age_moyen = "l'\u00e2ge moyen \u00e0 l'\u00e9v\u00e9nement"))
verifier("#460 vocabulaire_transition() (litt\u00e9ral de la sp\u00e9cification) : trois formes sous chaque etat_de ; d\u00e9c\u00e8s inchang\u00e9 sous tete, \u00e9v\u00e9nements de la transition sous contrat", {
  f <- tablexp:::vocabulaire_transition
  r <- unlist(lapply(ETATS, function(e) vapply(names(VOCABULAIRE[[e]]), function(fo)
    identical(utf8(f(fo, etat_de = e)), VOCABULAIRE[[e]][[fo]]), NA)))
  if (all(r) && length(r) == 6L) TRUE else paste("\u00e9cart :", paste(names(r)[!r], collapse = ", "))
})
verifier("#460 vocabulaire_transition() concordance du domaine (identit\u00e9 exacte) : une cha\u00eene non vide pour chaque forme et chaque valeur de TRANSITIONS$etat_de, ensemble \u00e9gal \u00e0 ETATS_DE_MENTION ; aucun mot du d\u00e9c\u00e8s sous une valeur autre que tete", {
  f <- tablexp:::vocabulaire_transition
  d <- unique(tablexp:::TRANSITIONS$etat_de)
  ok <- vapply(d, function(e) all(vapply(c("pluriel", "singulier", "age_moyen"), function(fo) {
    v <- f(fo, etat_de = e)
    is.character(v) && length(v) == 1L && !is.na(v) && nzchar(v) && (identical(e, "tete") || !porte_deces(v))
  }, NA)), NA)
  if (setequal(d, tablexp:::ETATS_DE_MENTION) && all(ok)) TRUE else paste("\u00e9chec :", paste(d[!ok], collapse = ", "))
})
verifier("#460 vocabulaire_transition() gardes (identit\u00e9 exacte) : forme inconnue, etat_de absent, hors forme (majuscule, valeur inconnue, NA, longueur 2 ou 0, facteur, vecteur nomm\u00e9, nombre, NULL) -> erreur de programmation pr\u00e9fix\u00e9e du nom de la fonction", {
  f <- tablexp:::vocabulaire_transition
  prog <- function(m, motif) !is.na(m) && startsWith(m, "vocabulaire_transition() : ") &&
    grepl(motif, m, fixed = TRUE) && grepl("(erreur de programmation)", m, fixed = TRUE)
  hors <- list("Tete", "autre", NA_character_, c("tete", "contrat"), character(0), factor("tete"), c(a = "tete"), 1, NULL)
  tous(list(
    forme = all(vapply(list("plurielle", NA_character_, c("pluriel", "singulier"), 1), function(fo)
      prog(message_erreur(f(fo, etat_de = "tete")), "forme inconnue"), NA)),
    absent = prog(message_erreur(f("pluriel")), "etat_de absent"),
    hors_forme = all(vapply(hors, function(v) prog(message_erreur(f("pluriel", etat_de = v)), "hors de la forme admise"),
                            NA))))
})

# ---- Six jeux : élément tete inchangé, élément contrat substitué -------------
# Empreinte MD5 des octets et des marques d'encodage d'un élément (colonnes
# character dans l'ordre, une ligne « encodage:octets » par chaîne), après
# texte_moteur() : les tables du lissage, non marquées à la définition, ont
# une marque qui dépend des locales d'installation et de chargement (marquage
# à la lecture par l'étape) ; les quatre autres sont marquées à la
# définition. Mesurée sur b48d566 (avant #460), installations C.UTF-8 et C,
# chargement sous C.UTF-8 et C (valeurs égales) ; sous contrat, les deux
# tables à mention d'indépendance diffèrent déjà de tete (#403).
empreinte <- function(x) {
  x <- utf8(x)
  v <- if (is.data.frame(x)) unlist(x[vapply(x, is.character, NA)], use.names = FALSE) else x
  s <- paste(Encoding(v), vapply(v, function(c_) paste(as.character(charToRaw(c_)), collapse = ""), "", USE.NAMES = FALSE),
             sep = ":", collapse = "\n")
  f <- tempfile(); on.exit(unlink(f))
  writeBin(charToRaw(s), f)
  unname(tools::md5sum(f))
}
# HYPOTHESE_LISSAGE_POISSON : empreinte remesurée après #591 (règle
# d'acceptation des pas de lisser_poisson() alignée sur le socle du
# positionnement, texte de l'hypothèse changé ; B66, étape (4a)), sous les
# installations C.UTF-8 et C, chargement sous C.UTF-8 et C (valeurs égales) ;
# la même mesure sur f54686a redonne 4fd595f2b41a684fa1787c9a823d60b4, la
# valeur de b48d566. Remesurée après #603 (arrêt après un pas complet comme
# après un pas raccourci soumis au décrément de Newton, texte de l'hypothèse
# changé ; B67, étape (1)), mêmes quatre combinaisons, valeurs égales ; la
# même mesure sur 7243574 redonne 3c6baad1e1a090a2a32b032eba53b556.
# STATUTS_VALIDATION_LISSEE : empreinte remesurée après #241 (aucune p sous
# un ddl total < 1, quatorze statuts changés), mêmes quatre combinaisons,
# valeurs égales ; la même mesure sur 5e223d2 redonne
# 20bf1a86a747799401fa24c1f1a4c1e4, la valeur de b48d566. De même pour
# HYPOTHESE_VALIDATION_LISSEE (#241, réserve sur le ddl ajoutée) ; la mesure
# sur 5e223d2 redonne 9bfeb1e10e4313b71e94d9da90b7f4e7.
# STATUTS_VALIDATION_POSITIONNEE et STATUTS_VALIDATION_LISSEE : empreintes remesurées
# après #667 (quatre lignes de plus, textes de X2, de G2 et limites de Wilcoxon et des
# signes), installations C.UTF-8 et C, chargement sous C.UTF-8 et C, valeurs égales ; la
# même mesure sur dcc366d redonne cc3502a368e085cd5918f9c012d67a71 et
# d391a93b8d73283f74205bee4c00a85a. STATUTS_VALIDATION_LISSEE et
# HYPOTHESE_VALIDATION_LISSEE remesurées après #650 (signes, suites et Wilcoxon
# après ajustement), mêmes quatre combinaisons, valeurs égales ; la même mesure sur
# 6743b24 redonne 8b9c893a5ff83eaf6d875d6b45a084c6 et
# ef0af61a6e281b7b4d7ed9a66b2becf0. STATUTS_VALIDATION_POSITIONNEE remesurée après
# #666 (erreur de Monte-Carlo des signes et de Wilcoxon), élément tete et contrat
# d'avant, mêmes quatre combinaisons, valeurs égales ; la même mesure sur 407e9ab1
# redonne 44c37ec99c395bca85bb975d3facec6d et bea228715cf6aab78b016a3740eb7a94. De
# même après #673 (23 statuts qui nomment l'état contraint_par_positionnement) ; la
# mesure avant #673 redonne 8417a7bc1c36fa2d8a004003a10c0c03 et
# f5c836d4db2704406cbdf0f7f0d70cd3.
EMPREINTES_TETE <- c(STATUTS_HOMOGENEITE = "be64e0e502d5a4a9b5192628e6f82166",
                     STATUTS_VALIDATION_POSITIONNEE = "e54e30b6e8d5db04b8c9fa7596b05ade",
                     STATUTS_VALIDATION_LISSEE = "da2aad3ebb75417952c7fd1e1671bc51",
                     HYPOTHESE_VALIDATION_LISSEE = "430df6161e05c54eefa7d9dc2a20bc38",
                     STATUTS_LISSAGE = "1987e0768a4acdd19764864a027ac35b",
                     HYPOTHESE_LISSAGE_POISSON = "b8c66c352a4513853deef58b38da5f49")
EMPREINTES_CONTRAT_AVANT <- c(EMPREINTES_TETE[c("STATUTS_VALIDATION_LISSEE", "HYPOTHESE_VALIDATION_LISSEE", "STATUTS_LISSAGE",
                                                "HYPOTHESE_LISSAGE_POISSON")],
                              STATUTS_HOMOGENEITE = "aacea32f60f77af12cf2df254ed79089",
                              STATUTS_VALIDATION_POSITIONNEE = "d9620c72d9e97ce6fd947c30ea2889b2")
# Substitutions par table (littéral de la spécification) : fragment avant
# (texte sous tete), fragment après (texte sous contrat), lignes portant le
# fragment (clé des deux premières colonnes ; "" pour une hypothèse).
sbt <- function(avant, apres, lignes) list(avant = avant, apres = apres, lignes = lignes)
CND <- c("residus/esperance_au_dela_2", "residus/esperance_au_dela_3", "signes/esperance_positifs_h0",
         "fluctuation/esperance_hors_intervalle_exact", "fluctuation/esperance_hors_intervalle_asymptotique")
NE <- c("residus/esperance_au_dela_2", "residus/esperance_au_dela_3", "khi2_pearson/variance_h0",
        "fluctuation/hors_intervalle_exact",
        "fluctuation/esperance_hors_intervalle_exact", "fluctuation/hors_intervalle_asymptotique",
        "fluctuation/esperance_hors_intervalle_asymptotique")
SMR_NON <- paste0("smr/", c("borne_inf_exacte", "borne_sup_exacte", "p_inferieure", "p_superieure", "p_centrale",
                            "z_racine_cubique", "p_racine_cubique"))
SUBSTITUTIONS <- list(
  STATUTS_HOMOGENEITE = list(
    sbt("O_s, somme des d\u00e9c\u00e8s du segment", "O_s, somme des \u00e9v\u00e9nements de la transition du segment",
        "segments/observes"),
    sbt("D_.c pi_sc, d\u00e9c\u00e8s attendus si", "D_.c pi_sc, \u00e9v\u00e9nements de la transition attendus si",
        "segments/attendus"),
    sbt("(moins de 0,2 d\u00e9c\u00e8s attendu dans le segment en theta_80)",
        "(moins de 0,2 \u00e9v\u00e9nement de la transition attendu dans le segment en theta_80)",
        "ecart_minimal/theta_80_superieur")),
  STATUTS_VALIDATION_POSITIONNEE = list(
    sbt("conditionnellement aux d\u00e9c\u00e8s observ\u00e9s O_s de chaque segment",
        "conditionnellement aux \u00e9v\u00e9nements de la transition observ\u00e9s O_s de chaque segment", CND),
    sbt("qu'un d\u00e9c\u00e8s du segment tombe", "qu'un \u00e9v\u00e9nement de la transition du segment tombe",
        "sous_groupes/bornes_exactes")),
  STATUTS_VALIDATION_LISSEE = list(
    sbt("A_c d\u00e9pend des d\u00e9c\u00e8s observ\u00e9s", "A_c d\u00e9pend des \u00e9v\u00e9nements de la transition observ\u00e9s",
        NE),
    sbt("la table est ajust\u00e9e sur ces d\u00e9c\u00e8s :",
        "la table est ajust\u00e9e sur ces \u00e9v\u00e9nements de la transition :",
        c("khi2_pearson/p_asymptotique", "deviance/p_asymptotique")),
    sbt("table liss\u00e9e ajust\u00e9e sur ces d\u00e9c\u00e8s ;",
        "table liss\u00e9e ajust\u00e9e sur ces \u00e9v\u00e9nements de la transition ;", SMR_NON),
    sbt("table liss\u00e9e ajust\u00e9e sur ces d\u00e9c\u00e8s,",
        "table liss\u00e9e ajust\u00e9e sur ces \u00e9v\u00e9nements de la transition,",
        paste0("sous_groupes/", c("bornes_exactes", "p_valeurs", "p_valeurs_asymptotiques")))),
  HYPOTHESE_VALIDATION_LISSEE = list(
    sbt("ajust\u00e9e sur ces d\u00e9c\u00e8s (nu_s", "ajust\u00e9e sur ces \u00e9v\u00e9nements de la transition (nu_s", "")),
  STATUTS_LISSAGE = list(
    sbt("conservation des d\u00e9c\u00e8s et de l'\u00e2ge moyen au d\u00e9c\u00e8s",
        "conservation des \u00e9v\u00e9nements de la transition et de l'\u00e2ge moyen \u00e0 l'\u00e9v\u00e9nement",
        c("segments/residu_conservation_0", "segments/residu_conservation_1"))),
  HYPOTHESE_LISSAGE_POISSON = list(
    sbt("D et E^c : d\u00e9c\u00e8s et exposition centrale", "D et E^c : \u00e9v\u00e9nements de la transition et exposition centrale",
        ""),
    sbt("qui comptent toutes des d\u00e9c\u00e8s)", "qui comptent toutes des \u00e9v\u00e9nements de la transition)", ""),
    sbt("aux cellules expos\u00e9es sans d\u00e9c\u00e8s (D / m", "aux cellules expos\u00e9es sans \u00e9v\u00e9nement de la transition (D / m",
        "")))
# Chaînes changées par table (spécification, recensement) : 3, 6, 20, 1, 2, 1 ; 19 pour
# STATUTS_VALIDATION_LISSEE depuis #650 (signes/esperance_positifs_h0 sans mot de la
# transition).
CHANGEES <- c(STATUTS_HOMOGENEITE = 3L, STATUTS_VALIDATION_POSITIONNEE = 6L, STATUTS_VALIDATION_LISSEE = 19L,
              HYPOTHESE_VALIDATION_LISSEE = 1L, STATUTS_LISSAGE = 2L, HYPOTHESE_LISSAGE_POISSON = 1L)
# Clé d'une ligne : (table ou statistique)/grandeur ; grandeur seule pour une
# table à deux colonnes (grandeur, statut) ; "" pour une hypothèse.
cle <- function(x) if (!is.data.frame(x)) "" else if (ncol(x) == 2L) x[[1L]] else paste(x[[1L]], x[[2L]], sep = "/")
for (n in names(SUBSTITUTIONS)) local({
  n <- n
  verifier(sprintf("#460 %s_PAR_ETAT_DE : \u00e9l\u00e9ment tete identique \u00e0 la version d'avant (empreinte des octets et des marques d'encodage, valeur calcul\u00e9e sur b48d566) ; \u00e9l\u00e9ment contrat : chaque fragment apr\u00e8s une fois sur chaque ligne vis\u00e9e par la sp\u00e9cification ; remplac\u00e9 par son fragment avant sur ces seules lignes, l'\u00e9l\u00e9ment redonne l'\u00e9l\u00e9ment contrat d'avant \u00e0 l'octet et \u00e0 la marque d'encodage pr\u00e8s (empreinte), donc seules ces lignes (%d cha\u00eene(s)) ont chang\u00e9 ; aucun \u00ab d\u00e9c\u00e8s \u00bb sous contrat ; textes non ASCII du contrat marqu\u00e9s UTF-8 apr\u00e8s texte_moteur() (litt\u00e9ral de la sp\u00e9cification, identit\u00e9 exacte)", n, CHANGEES[[n]]), {
    j <- jeu(n); te <- tablexp:::selon_etat_de(j, "tete"); co <- tablexp:::selon_etat_de(j, "contrat")
    k <- cle(co); av <- co
    st <- utf8(chaines(co)); une_fois <- TRUE; absentes <- character(0); visees <- integer(0)
    for (s in SUBSTITUTIONS[[n]]) {
      i <- match(s$lignes, k)
      absentes <- c(absentes, s$lignes[is.na(i)]); i <- i[!is.na(i)]; visees <- c(visees, i)
      nb <- vapply(st[i], function(x) sum(gregexpr(s$apres, x, fixed = TRUE)[[1L]] > 0L), 1L, USE.NAMES = FALSE)
      une_fois <- une_fois && all(nb == 1L)
      st[i] <- sub(s$apres, s$avant, st[i], fixed = TRUE)
    }
    visees <- unique(visees)
    if (is.data.frame(av)) av$statut <- st else av <- st
    u <- chaines(tablexp:::texte_moteur(co)); nonascii <- grepl("[^\001-\177]", u, useBytes = TRUE)
    tous(list(
      lignes = if (length(absentes)) paste("absentes :", paste(absentes, collapse = ", ")) else TRUE,
      tete = identical(empreinte(te), EMPREINTES_TETE[[n]]),
      une_fois = une_fois,
      contrat_avant = identical(empreinte(av), EMPREINTES_CONTRAT_AVANT[[n]]),
      changees = length(visees) == CHANGEES[[n]] && sum(utf8(chaines(co)) != st) == CHANGEES[[n]],
      sans_deces = !any(porte_deces(chaines(co))),
      utf8 = all(Encoding(u[nonascii]) == "UTF-8") && all(validUTF8(u))))
  })
})
verifier("#460 jeux (identit\u00e9 exacte) : les six tables sont des jeux de jeux_par_etat_de() (liste nomm\u00e9e ETATS_DE_MENTION) ; les quatre anciens noms de constante (STATUTS_VALIDATION_LISSEE, HYPOTHESE_VALIDATION_LISSEE, STATUTS_LISSAGE, HYPOTHESE_LISSAGE_POISSON) n'existent plus dans l'espace de noms", {
  ns <- asNamespace("tablexp")
  jeux <- vapply(names(SUBSTITUTIONS), function(n) {
    j <- jeu(n); is.list(j) && !is.data.frame(j) && identical(names(j), tablexp:::ETATS_DE_MENTION)
  }, NA)
  anciens <- vapply(c("STATUTS_VALIDATION_LISSEE", "HYPOTHESE_VALIDATION_LISSEE", "STATUTS_LISSAGE",
                      "HYPOTHESE_LISSAGE_POISSON"), exists, NA, envir = ns, inherits = FALSE)
  if (all(jeux) && !any(anciens)) TRUE else paste("jeux :", paste(names(jeux)[!jeux], collapse = ", "), "; anciens :",
                                                  paste(names(anciens)[anciens], collapse = ", "))
})

# ---- Bout en bout : quatre plans sous chaque transition ----------------------
GM <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
PERIODE <- list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31"))
JEU <- local({
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  loi <- list(deces = list(table = GM, facteurs = c(H = 1, F = 0.6)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme_multi", n = 1500, proportion_hommes = 0.5, age_min = 20, age_max = 75,
             origine = as.Date("2005-01-01"), loi_contrats = c(0.5, 0.5))
  j <- simuler_portefeuille(loi, pf, PERIODE, 46006001L)
  j$segment <- paste0("s", stats::ave(seq_len(nrow(j)), j$id_tete, FUN = seq_along))
  j
})
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
           date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie", segment = "segment")
TR <- table_reference(data.frame(age = 0:120, sexe = "ensemble", qx = 0.05), "table constante 5 %", "importee", "test")
TRANSITIONS_460 <- list(contrat = list(depart = "en_cours", arrivee = "rachat"),
                        tete = list(depart = "vivant", arrivee = "deces"))
# Segmentation : segment (contrats d'une même tête dans des segments
# différents) sous la transition du contrat ; sexe sous la transition de la
# tête (segment porté par la tête exigé, tete_segment_incoherent sinon).
plan <- function(etat_de, etapes)
  list(transition = TRANSITIONS_460[[etat_de]], periode = PERIODE, delai_declaration = 0,
       segmentation = if (etat_de == "contrat") "segment" else "sexe", graine = 46006002L,
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
       etapes = c(list(donnees = list(exclusions = character(0)),
                       exposition = list(convention = "plus_fine", par_annee = FALSE)), etapes))
VAL_LISSEE <- list(relation_table = "lissee", plage_ages = c(50, 80), tranches_age = c(50, 65), niveau = 0.95,
                   replications = 19)
PLANS <- list(
  homogeneite = list(homogeneite = list(plage_ages = c(20, 80), tranches_age = c(20, 50), replications = 19)),
  positionnee = list(
    positionnement = list(methode = "smr", table_reference = "tr", plage_ages = c(20, 80), niveau = 0.95),
    validation = list(table_reference = "tr", relation_table = "positionnee", plage_ages = c(20, 80),
                      tranches_age = c(20, 50), niveau = 0.95, replications = 19)),
  wh_quadratique = list(
    brut = list(estimateurs = "binomial", niveau = 0.95),
    lissage = list(methode = "wh_quadratique", plage_ages = c(50, 80), ordre_difference = 2, critere_lissage = "declare",
                   ponderation = "exposition", parametre_lissage = 100),
    validation = VAL_LISSEE),
  wh_poisson = list(
    brut = list(estimateurs = "poisson", niveau = 0.95),
    lissage = list(methode = "wh_poisson", plage_ages = c(50, 80), ordre_difference = 2, critere_lissage = "declare",
                   niveau = 0.95, parametre_lissage = 100),
    validation = VAL_LISSEE))
X <- lapply(stats::setNames(ETATS, ETATS), function(e) lapply(names(PLANS), function(p)
  construire_table(JEU, ROLES, plan(e, PLANS[[p]]), tables_reference = if (p == "positionnee") list(tr = TR))))
X <- lapply(X, stats::setNames, names(PLANS))
# Textes visés par la spécification (critère 4) : parametres/statuts,
# hypothese, hypothese_nulle, statuts_sous_groupes et
# resultat/statistiques/statut de chaque étape ; hors coherence_regularite et
# reference_methode (citations).
textes_etapes <- function(x) {
  et <- x$etapes[setdiff(names(x$etapes), "coherence_regularite")]
  unlist(lapply(et, function(s) {
    p <- s$parametres
    c(if (is.data.frame(p$statuts)) p$statuts$statut, if (is.character(p$hypothese)) p$hypothese,
      if (is.character(p$hypothese_nulle)) p$hypothese_nulle,
      if (is.data.frame(p$statuts_sous_groupes)) p$statuts_sous_groupes$statut,
      if (is.data.frame(s$resultat$statistiques)) s$resultat$statistiques$statut)
  }), use.names = FALSE)
}
verifier("#460 bout en bout sous une transition du contrat (identit\u00e9 exacte) : quatre plans (homog\u00e9n\u00e9it\u00e9 ; positionnement et validation positionnee ; wh_quadratique et validation lissee ; wh_poisson et validation lissee) construits ; aucun \u00ab d\u00e9c\u00e8s \u00bb dans les statuts, hypoth\u00e8ses, hypoth\u00e8ses nulles, statuts des sous-groupes et statuts des statistiques ; textes non ASCII marqu\u00e9s UTF-8", {
  r <- vapply(X$contrat, function(x) { t <- textes_etapes(x); length(t) > 0L && !any(porte_deces(t)) }, NA)
  u <- unlist(lapply(X$contrat, textes_etapes), use.names = FALSE); na <- grepl("[^\001-\177]", u, useBytes = TRUE)
  if (all(r) && all(Encoding(u[na]) == "UTF-8")) TRUE else paste("plans :", paste(names(r)[!r], collapse = ", "))
})
# Textes attendus d'un plan sous etat_de, lus dans les éléments des jeux.
attendus <- function(e) {
  sel <- function(n) tablexp:::texte_moteur(tablexp:::selon_etat_de(jeu(n), e))
  sg <- function(s) { s <- s[s$statistique == "sous_groupes", c("grandeur", "statut")]; rownames(s) <- NULL; s }
  ns <- function(s) s$statut[s$statistique != "sous_groupes"]
  list(homogeneite = list(statuts = sel("STATUTS_HOMOGENEITE")),
       positionnee = list(statistiques = ns(sel("STATUTS_VALIDATION_POSITIONNEE")),
                          sous_groupes = sg(sel("STATUTS_VALIDATION_POSITIONNEE"))),
       wh_quadratique = list(lissage = sel("STATUTS_LISSAGE"), hypothese_nulle = sel("HYPOTHESE_VALIDATION_LISSEE"),
                             statistiques = ns(sel("STATUTS_VALIDATION_LISSEE")),
                             sous_groupes = sg(sel("STATUTS_VALIDATION_LISSEE"))),
       wh_poisson = list(hypothese = sel("HYPOTHESE_LISSAGE_POISSON"), hypothese_nulle = sel("HYPOTHESE_VALIDATION_LISSEE"),
                         statistiques = ns(sel("STATUTS_VALIDATION_LISSEE")),
                         sous_groupes = sg(sel("STATUTS_VALIDATION_LISSEE"))))
}
obtenus <- function(e) {
  x <- X[[e]]; v <- function(p) p$etapes$validation
  list(homogeneite = list(statuts = x$homogeneite$etapes$homogeneite$parametres$statuts),
       positionnee = list(statistiques = v(x$positionnee)$resultat$statistiques$statut,
                          sous_groupes = v(x$positionnee)$parametres$statuts_sous_groupes),
       wh_quadratique = list(lissage = x$wh_quadratique$etapes$lissage$parametres$statuts,
                             hypothese_nulle = v(x$wh_quadratique)$parametres$hypothese_nulle,
                             statistiques = v(x$wh_quadratique)$resultat$statistiques$statut,
                             sous_groupes = v(x$wh_quadratique)$parametres$statuts_sous_groupes),
       wh_poisson = list(hypothese = x$wh_poisson$etapes$lissage$parametres$hypothese,
                         hypothese_nulle = v(x$wh_poisson)$parametres$hypothese_nulle,
                         statistiques = v(x$wh_poisson)$resultat$statistiques$statut,
                         sous_groupes = v(x$wh_poisson)$parametres$statuts_sous_groupes))
}
for (e in ETATS) local({
  e <- e
  verifier(sprintf("#460 bout en bout (identit\u00e9 exacte) : sous etat_de = \"%s\", textes restitu\u00e9s (statuts de l'homog\u00e9n\u00e9it\u00e9, du lissage wh_quadratique, hypoth\u00e8se de wh_poisson, hypoth\u00e8se nulle, statuts des statistiques et des sous-groupes des validations positionnee et lissee) \u00e9gaux \u00e0 l'\u00e9l\u00e9ment %s des jeux", e, e), {
    a <- attendus(e); o <- obtenus(e)
    r <- unlist(lapply(names(a), function(p) vapply(names(a[[p]]), function(g) identical(o[[p]][[g]], a[[p]][[g]]), NA)))
    if (all(r)) TRUE else paste("\u00e9cart :", paste(names(r)[!r], collapse = ", "))
  })
})

# ---- Garde validation_unite_contrat (D-460-1) --------------------------------
# Texte de la mention (littéral, inchangé par #460) ; jamais émise sous une
# transition du contrat : l'avertissement unite_contrat exige un état porté
# par la tête (R/donnees.R), et mention_unite() (R/rapport.R) lit
# fiche/avertissement_unite.
UNITE_CONTRAT <- paste(
  "Unit\u00e9 d'observation contrat, sans identifiant de t\u00eate (fiche/avertissement_unite) : la variance des d\u00e9c\u00e8s",
  "est sur-dispers\u00e9e d'un facteur phi = somme k^2 E / somme k E >= 1 (k nombre de contrats d'une t\u00eate) ; d\u00e8s",
  "que phi > 1, les p-valeurs, intervalles et variances calcul\u00e9s sous l'hypoth\u00e8se d'unit\u00e9s d'observation",
  "ind\u00e9pendantes sont fauss\u00e9s. Le sens de l'erreur est propre \u00e0 chaque grandeur (colonne statut du r\u00e9sultat de",
  "l'\u00e9tape) : \u00e0 attendus grands (r\u00e9sultat asymptotique), les tests fond\u00e9s sur la loi de Poisson des d\u00e9c\u00e8s sont",
  "anti-conservateurs (p-valeurs trop petites) et les intervalles trop \u00e9troits ; \u00e0 petits attendus, ce sens n'est",
  "pas \u00e9tabli en g\u00e9n\u00e9ral, ni, \u00e0 tout attendu, pour les tests des signes, des suites et de Wilcoxon. phi n'est pas",
  "mesurable sans identifiant de t\u00eate.")
FRAGMENT_UNITE <- "sans identifiant de t\u00eate (fiche/avertissement_unite) : la variance des d\u00e9c\u00e8s"
dans_rapport <- function(x) {
  h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"
  grepl(FRAGMENT_UNITE, h, fixed = TRUE, useBytes = TRUE)
}
SANS_TETE <- ROLES[names(ROLES) != "id_tete"]
X_CONTRAT_SANS_TETE <- construire_table(JEU, SANS_TETE, plan("contrat", PLANS$homogeneite))
X_TETE_SANS_TETE <- construire_table(JEU, SANS_TETE, plan("tete", PLANS$homogeneite))
verifier("#460 D-460-1 garde validation_unite_contrat (identit\u00e9 exacte et litt\u00e9ral) : sous une transition du contrat, avec et sans id_tete, fiche/avertissement_unite NA et mention absente du rapport fig\u00e9 ; t\u00e9moin sous une transition de la t\u00eate sans id_tete : avertissement pr\u00e9sent et mention dans le rapport ; texte de la mention inchang\u00e9", {
  tous(list(
    texte = identical(utf8(unname(tablexp:::MENTIONS_RAPPORT[["validation_unite_contrat"]])), UNITE_CONTRAT),
    fragment = grepl(FRAGMENT_UNITE, UNITE_CONTRAT, fixed = TRUE),
    avec_tete = identical(X$contrat$homogeneite$fiche$avertissement_unite, NA_character_) &&
      !dans_rapport(X$contrat$homogeneite),
    sans_tete = identical(X_CONTRAT_SANS_TETE$fiche$avertissement_unite, NA_character_) &&
      !dans_rapport(X_CONTRAT_SANS_TETE),
    temoin = is.character(X_TETE_SANS_TETE$fiche$avertissement_unite) &&
      !is.na(X_TETE_SANS_TETE$fiche$avertissement_unite) && dans_rapport(X_TETE_SANS_TETE)))
})
