# -----------------------------------------------------------------------------
#  R/rapport.R : module `rapport`, fiche de construction en mémoire et
#  empreintes (issue #11 ; ADR 0005, point 6 ; ADR 0007, points 6.2, 9 et
#  12 ; spécification d'actuary, A.3, « Fiche »)
#
#  - BASE_TRANCHES, diviser_tranche(), reporter_retenues(),
#    table_puissances_tranches(), PUISSANCES_TRANCHES (constante
#    d'installation), chiffres_17(), positions_17g(), octets_17g() : écriture
#    %.17g correctement arrondie des doubles, calculée par tablexp sur des
#    entiers exacts, sans la bibliothèque C (#104 ; M148) ;
#  - ecrire_valeurs() : écrivain unique des valeurs d'une colonne, en octets,
#    en deux formes, « empreinte » (doubles en octets IEEE 754) et « texte »
#    (doubles en %.17g, par octets_17g()) (ADR 0011, points 2 et 3 ; #35 ;
#    #104) ; texte_date() : écriture ISO d'une date, partagée avec le lecteur
#    (#19, #50) ;
#  - texte_canonique() : représentation textuelle canonique des données
#    reçues (ADR 0007, point 9.3 ; ADR 0011, point 2), en octets ;
#  - empreinte_donnees(), empreintes_construction() : MD5 par
#    tools::md5sum() sur un fichier temporaire écrit en binaire ; algorithme
#    nommé ; jamais serialize(), dont l'en-tête porte la version de R
#    (point 9.4) ;
#  - empreinte_table(), element_table_fiche() : empreinte d'une table de
#    référence (première ligne « tablexp table 1 ») et élément de
#    fiche$tables_reference qui l'identifie (ADR 0015, points 2.2 et 3 ; #73) ;
#  - catalogue_tables_embarquees(), tables_embarquees() : catalogue des
#    tables embarquées, état et empreinte de chacune (exportée ; ADR 0018,
#    point 8 ; #263) ;
#  - empreinte_decalages(), catalogue_decalages_embarques(),
#    decalages_embarques() : empreinte des décalages d'âge (première ligne
#    « tablexp decalages 1 ») et catalogue des décalages embarqués, une ligne
#    par bande (exportée ; ADR 0019, points 6.4 et 6.5 ; #273) ;
#  - empreinte_resultat() : empreinte du résultat, MD5 du texte de l'objet en
#    forme « empreinte », première ligne « tablexp resultat 1 » (ADR 0011,
#    point 11 ; cinquième et sixième annotations du 20/10/2026 ; septième,
#    M71 : périmètre CHEMINS_HORS_RESULTAT ; #67) ;
#  - empreinte_sources(), EMPREINTE_CODE : empreinte du code, MD5 des sources
#    R/*.R calculé à l'installation par le code de premier niveau (option
#    (iv), M70 ; #67) ;
#  - controler_provenance() : argument `provenance` de construire_table()
#    (point 3.1) ;
#  - canoniser_plan() : plan canonique (ADR 0011, point 5.1 ; #42), appelé
#    une fois par construire_table(), après valider_plan() ; valeurs des
#    champs ensembles (estimateurs, exclusions, segmentation) dans l'ordre de
#    l'argument `ordres` (quatrième annotation du 20/10/2026 ; #63) ;
#  - assembler_fiche() : fiche en mémoire (point 6.2), sans horodatage ;
#    plan canonique, rôles dans l'ordre du catalogue, provenance dans l'ordre
#    (fichier, empreinte, algorithme) (ADR 0011, points 5.2 à 5.4) ;
#    champ hypotheses_recette, présent seulement si l'étape `exposition` en
#    porte (recette autre que `lignes_dates_completes`, ou celle-ci sous le
#    rôle montant ; ADR 0016, point 8.1 ; ADR 0027, point 9) ;
#    champ hypotheses_brut, présent seulement si l'étape `brut` est exécutée,
#    à sa place dans ORDRE_CHAMPS_FICHE (#64 ; #14, spécification d'actuary,
#    A.5), avec la convention d'ensemble à risque et le dénominateur des
#    instants si Kaplan-Meier est retenu (#15, A.9) ;
#  - bibliotheque_c() : bibliothèque C de fiche$plateforme$bibliotheque_c,
#    lue par extSoftVersion(), sinon mention « non relevée » (#77) ;
#  - ordonner_fiche() : réordonnancement pur de la fiche selon un ordre de
#    champs, erreur de programmation si un champ présent n'y figure pas (#64) ;
#  - informations_execution() : horodatage, durée, session abrégée, hors de
#    toute comparaison (point 6.1) ;
#  - ecrire_plan(), lire_plan(), ecrire_fiche(), lire_fiche() : sérialisation
#    du plan et de la fiche, texte en octets UTF-8 <-> objet, lecture sans
#    évaluation, fichier chez l'appelant (ADR 0011, points 6, 8 et 9 ; #50) ;
#    exportées (E5.4, E3.7) ; lire_plan() ne valide pas le plan (point 9.2) ;
#  - ecrire_rapport() : rapport figé HTML en octets, sans calcul, après
#    contrôle d'intégrité de l'objet (ADR 0012, point 2 ; #87) ; exportée ;
#    section « Rapport figé » ; document d'un suivi d'expérience, rapport_suivi() :
#    section « Rapport figé du suivi » (ADR 0029, point 11 ; #661) ;
#  - controler_classe_version(), controler_integrite() : contrôles d'un objet
#    rendu par le moteur, communs au rapport figé, à l'export et au suivi
#    d'expérience (ADR 0029, annotation du 30/12/2026 ; #658) ;
#    controler_construction_suivie(), lire_construction_suivie(),
#    CHEMINS_CONSTRUCTION_SUIVIE : contrôle et lecture de la construction dont
#    la table est suivie (ADR 0029, points 2.3 à 2.5) ; assembler_fiche_suivi() :
#    fiche de suivi (point 10) ;
#  - ecrire_table_finale() : export de la table finale, octets d'un fichier
#    CSV unique (en-tête de métadonnées en lignes « # », corps
#    x$table$valeurs), sans calcul, après le contrôle d'intégrité du rapport
#    figé (ADR 0025 ; #437) ; exportée ; section « Export de la table
#    finale », en fin de fichier.
#
#  Ce module n'appelle que les modules qui le précèdent (ADR 0007, point 2.1).
# -----------------------------------------------------------------------------

# Version de la fiche (ADR 0007, point 6.2) et de la représentation
# canonique (point 9.3) : tout changement de l'une ou de l'autre est un
# changement de résultat (visa, incrément). « tablexp canonique 2 » : doubles
# de l'empreinte écrits en octets IEEE 754 (ADR 0011, points 2 et 10 ; #35).
# Fiche 2 : plan canonique, rôles et provenance dans l'ordre canonique, copies
# de premier niveau du plan retirées (ADR 0011, points 5.1 à 5.5 ; #42, #22).
# Fiche 3 : champ nombre_lignes_exclues (#57) ; premier commit de la cinquième
# branche qui change la définition de la fiche (point 10 (a)).
# Fiche 4 : champ bibliotheque_c sous plateforme (#77) ; sans l'incrément, son
# absence dans une fiche 3 se confondrait avec la mention « non relevée »
# (point 10 (c)). Le champ est hors empreinte du résultat (fiche/plateforme est
# dans CHEMINS_HORS_RESULTAT), l'incrément la change (fiche/version_fiche
# n'y est pas).
# Fiche 5 : champ tables_reference, identité des tables de référence lues
# (ADR 0015, point 3 ; #73), NULL sans table ; premier commit de B13 qui
# change la définition de la fiche (point 10 (a)).
# Fiche 6 : champ conditionnel hypotheses_recette (ADR 0016, point 8 ; #169),
# absent sous `lignes_dates_completes`, sauf sous le rôle montant (ADR 0027,
# point 9, sans incrément) ; ADR 0011, point 10 (c), lu « ensemble
# des champs possibles » : l'incrément est porté par le commit qui rend le
# champ atteignable (M333).
# Fiche 7 : champ validite_usage, restitution des champs déclarés de validité
# et d'usage (E3.8) et drapeau mention_l111_7, toujours présent (ADR 0023,
# point 4 ; #523) ; sans l'incrément, l'absence du bloc dans une fiche 6 se
# confondrait avec « non déclaré » (point 4.4). Le champ decalages_age (#524)
# entre dans la même version 7, qui numérote l'état fusionné de B58 (ADR
# 0011, annotation du 10/12/2026, (b) ; M880).
# Fiche 8 : drapeau mention_best_estimate_zone_fermee de validite_usage,
# toujours présent (ADR 0020, point 11.3 ; décision B8 (a) du mainteneur du
# 13/12/2026, M965 ; #541) ; une fiche 7 est refusée au rejeu.
VERSION_FICHE <- 8L
# Versions de fiche admises au rejeu outillé (rejouer_fiche(), ADR 0012,
# point 3.5 ; #86) : la version courante seule ; ici, et non dans
# R/construire_table.R, évalué avant ce fichier. Élargir demande, version par
# version, une annotation qui montre que les champs lus par le rejeu ont la
# même structure et le même sens.
VERSIONS_FICHE_REJEU <- VERSION_FICHE
# Versions de la fiche d'une construction admises pour une table suivie
# (suivre_experience(), ADR 0029, point 2.5 ; #658). À chaque incrément de
# VERSION_FICHE, les versions déjà admises restent, sauf si un chemin de
# CHEMINS_CONSTRUCTION_SUIVIE a changé de structure ou de sens : une annotation
# de l'ADR 0029 décide alors, et une version qui sort entre dans
# VERSIONS_FICHE_NON_SUIVIES. Toute version de 8 à VERSION_FICHE est dans l'une
# des deux listes (tests/unitaires/test_suivi.R).
VERSIONS_FICHE_SUIVIES <- 8L
VERSIONS_FICHE_NON_SUIVIES <- integer(0)
# Version de la fiche de suivi (ADR 0029, point 10.1 ; #658), champ
# version_fiche_suivi ; une fiche de suivi n'a pas de champ version_fiche.
VERSION_FICHE_SUIVI <- 1L
# Versions de la fiche de suivi admises au rejeu (rejouer_fiche(), ADR 0029, seconde
# annotation, (z) ; #661) : la version courante seule, règle de VERSIONS_FICHE_REJEU.
VERSIONS_FICHE_SUIVI_REJEU <- VERSION_FICHE_SUIVI
ENTETE_CANONIQUE <- "tablexp canonique 2"
ALGORITHME_EMPREINTE <- "md5"
# Première ligne du texte empreinté du résultat, consignée dans
# fiche$empreintes$representation_resultat : cinquième version du point 10
# (ADR 0011, cinquième annotation du 20/10/2026, (a) ; #67).
REPRESENTATION_RESULTAT <- "tablexp resultat 1"
# Même rôle pour un objet de classe `suivi` (suivi d'expérience, ADR 0029,
# point 6.5) : une construction et un suivi n'ont jamais la même empreinte.
REPRESENTATION_RESULTAT_SUIVI <- "tablexp suivi 1"
# Première ligne du texte empreinté d'une table de référence, consignée dans
# fiche$tables_reference/<clé>/representation (ADR 0011, annotation du
# 05/11/2026, (b) ; ADR 0015, point 2.2 ; #73).
REPRESENTATION_TABLE <- "tablexp table 1"
# Première ligne du texte empreinté des décalages d'âge (ADR 0019, point 6.4 :
# septième version au sens du point 10 de l'ADR 0011 ; #273).
REPRESENTATION_DECALAGES <- "tablexp decalages 1"
# Statut des empreintes du résultat et du code (cinquième annotation du
# 20/10/2026, (d)), réunis dans fiche$empreintes$statut_resultat_code par
# « ; ». Littéraux laissés tels quels, marqués UTF-8 à l'emploi (#50) ;
# STATUT_EMPREINTE_RESULTAT est la sonde de l'installation en UTF-8 des
# batteries (tests/harnais.R, sonde_utf8(), M54).
STATUT_EMPREINTE_RESULTAT <- "résultat : témoin d'identité sur la même machine seulement (E3.6, E4.6), jamais critère de rejeu chez un tiers"
STATUT_EMPREINTE_CODE <- paste("code : MD5 du relevé des MD5 des fichiers R/*.R, fait à l'installation (recalcul depuis",
                               "la racine des sources, avec le md5sum de GNU coreutils : LC_ALL=C md5sum -t R/*.R | md5sum) ;",
                               "identifie le texte source, non le comportement numérique, qui dépend aussi de R, du BLAS et de la libm")
STATUT_CODE_INTROUVABLE <- "code : non calculée, sources introuvables à l'installation"

# Bornes des blocs de collage d'octets_chaines() (#22, point 1) : une ligne
# occupe, dans le texte passé à paste(), guillemet, corps, guillemet et LF,
# soit nchar(corps, "bytes") + 3 octets (une ligne NA, de corps guillemet,
# y compte 4 octets pour les 3 écrits après le gsub() : la borne porte sur
# le texte avant ce gsub(), la plus grande chaîne construite). Découpage
# glouton dans l'ordre : chaque bloc de plusieurs lignes fait au plus
# `limite` octets (une chaîne R plafonne à 2^31 - 1 octets) et la ligne
# suivante ne tiendrait pas ; une ligne plus longue que `limite` forme seule
# son bloc (seule = TRUE). Rend debut, fin (indices de lignes) et seule.
bornes_blocs <- function(corps, limite) {
  fin_ligne <- cumsum(as.numeric(nchar(corps, type = "bytes")) + 3)
  debut <- fin <- integer(0)
  seule <- logical(0)
  s <- 1L
  base <- 0
  while (s <= length(corps)) {
    e <- findInterval(base + limite, fin_ligne)
    debut <- c(debut, s)
    seule <- c(seule, e < s)
    if (e < s) e <- s
    fin <- c(fin, e)
    base <- fin_ligne[e]
    s <- e + 1L
  }
  list(debut = debut, fin = fin, seule = seule)
}

# Octets UTF-8 des chaînes x (character), entre guillemets droits, avec les
# cinq échappements \\, \n, \r, \t, \" ; NA sans guillemets ; une valeur
# par ligne, LF final. Refuse (module rapport) une chaîne au codage
# `bytes`, non UTF-8 valide, ou non ASCII non marquée dans une session dont
# la locale n'est ni UTF-8 ni latin-1 (ADR 0007, point 9.3) ; la règle est
# lue dans etat_chaines() (outils, #417).
octets_chaines <- function(x, role, limite = 2^30) {
  etat <- etat_chaines(x)
  if (identical(etat$motif, "chaine_codage_bytes"))
    refuser("rapport", "chaine_codage_bytes",
            formuler("Rôle « %s » : chaîne au codage « bytes », non convertible en UTF-8 sans deviner.",
                     neutraliser_citation(role)),
            list(role = role, lignes = etat$lignes))
  if (identical(etat$motif, "chaine_codage_indetermine"))
    refuser("rapport", "chaine_codage_indetermine",
            formuler(paste("Rôle « %s » : chaîne non ASCII sans codage déclaré dans une session dont la",
                           "locale n'est ni UTF-8 ni latin-1 : son codage est indéterminé."),
                     neutraliser_citation(role)),
            list(role = role, lignes = etat$lignes))
  if (identical(etat$motif, "chaine_non_utf8"))
    refuser("rapport", "chaine_non_utf8",
            formuler("Rôle « %s » : chaîne qui n'est pas de l'UTF-8 valide.", neutraliser_citation(role)),
            list(role = role, lignes = etat$lignes))
  # Chaînes converties en UTF-8 par la règle unique (outils, #113).
  y <- etat$utf8
  # Échappements sur les valeurs distinctes, vectorisés (cinq gsub). Les
  # corps, marqués `bytes` pour que paste() les copie sans traduction en toute
  # locale, sont collés avec le séparateur guillemet, LF, guillemet, entre un
  # guillemet ouvrant et un guillemet fermant et LF, puis un seul charToRaw()
  # par bloc, sans liste d'un vecteur raw par ligne (#22, point 1). NA prend
  # le corps guillemet : sa ligne s'écrit trois guillemets et LF, puis devient
  # NA et LF par un gsub(). Trois guillemets de suite n'apparaissent dans
  # aucune autre ligne : un corps échappé ne contient de guillemet que précédé
  # d'une barre oblique inverse, donc jamais en tête, et deux au plus de suite
  # avec le guillemet fermant. Collage par blocs (bornes_blocs()) ; une
  # ligne plus longue que `limite` forme son bloc à elle seule et s'écrit en
  # raw, sans paste(). `limite` n'est un argument que pour les tests du
  # découpage.
  if (!length(y)) return(raw(0))
  valeurs <- unique(y)
  na <- is.na(valeurs)
  esc <- valeurs
  for (r in list(c("\\", "\\\\"), c("\n", "\\n"), c("\r", "\\r"), c("\t", "\\t"), c("\"", "\\\"")))
    esc <- gsub(r[1L], r[2L], esc, fixed = TRUE, useBytes = TRUE)
  esc[na] <- "\""
  Encoding(esc) <- "bytes"
  i <- match(y, valeurs)
  corps <- esc[i]
  b <- bornes_blocs(corps, limite)
  blocs <- vector("list", length(b$debut))
  for (k in seq_along(blocs)) {
    s <- b$debut[k]
    e <- b$fin[k]
    blocs[[k]] <- if (b$seule[k]) {
      if (na[i[s]]) charToRaw("NA\n") else c(as.raw(0x22), charToRaw(corps[s]), as.raw(c(0x22, 0x0a)))
    } else {
      texte <- paste0("\"", paste(if (s == 1L && e == length(corps)) corps else corps[s:e],
                                  collapse = "\"\n\""), "\"\n")
      if (any(na)) texte <- gsub("\"\"\"\n", "NA\n", texte, fixed = TRUE, useBytes = TRUE)
      charToRaw(texte)
    }
  }
  if (length(blocs) == 1L) blocs[[1L]] else unlist(blocs, use.names = FALSE)
}

# Octets ASCII d'un vecteur de textes (une valeur par ligne, LF final).
octets_lignes <- function(textes) {
  if (!length(textes)) return(raw(0))
  charToRaw(paste0(textes, "\n", collapse = ""))
}

# Octets des lignes textes[i] (une valeur par ligne, LF final), égaux à
# octets_lignes(textes[i]) : chaque valeur de `textes` est écrite une fois,
# puis ses octets sont recopiés par indice (sequence()), sans une chaîne par
# ligne (#71). `textes` : ASCII (dates) ; `i` : indices dans `textes`, sans NA.
octets_lignes_indices <- function(textes, i) {
  if (!length(i)) return(raw(0))
  octets <- octets_lignes(textes)
  longueur <- nchar(textes, type = "bytes") + 1L
  debut <- cumsum(longueur) - longueur + 1L
  octets[sequence(longueur[i], from = debut[i])]
}

# Octets de sprintf("%d", x) (integer), une valeur par ligne, LF final, écrits
# en raw sans chaîne intermédiaire (#71), par blocs de `bloc` valeurs
# consécutives concaténés à la fin (#83) : le masque transitoire d'un bloc
# pèse 4·(nc + 2) octets par valeur, et 2^20 valeurs en bornent le pic quelle
# que soit la longueur de la colonne. `bloc` n'est un argument que pour les
# tests du découpage. Chaque valeur s'écrit sans remplissage et sans dépendre
# de ses voisines : le découpage ne change aucun octet.
#
# Écriture d'un bloc : une colonne d'octets par valeur (signe, nc chiffres,
# LF ; nc chiffres de max(|x|) du bloc, deux au moins pour « NA »), les places
# inoccupées à 0x00, retirées à la fin (aucun octet 0x00 dans l'écriture).
# Chiffre de rang k > 0 écrit si le quotient par 10^k est non nul (aucun zéro
# de tête) ; NA s'écrit « NA ».
octets_entiers <- function(x, bloc = 2^20) {
  if (!length(x)) return(raw(0))
  x <- as.vector(x)
  ecrire_bloc <- function(x) {
    na <- is.na(x)
    q <- abs(x)
    q[na] <- 0L
    nc <- max(2L, nchar(sprintf("%d", max(q))))
    rangs <- vector("list", nc + 2L)
    rangs[[nc + 2L]] <- rep.int(as.raw(0x0a), length(x))
    unite <- q %% 10L + 48L
    unite[na] <- 0x41L
    rangs[[nc + 1L]] <- as.raw(unite)
    for (r in nc:2) {
      q <- q %/% 10L
      rangs[[r]] <- as.raw((q %% 10L + 48L) * (q > 0L))
    }
    rangs[[nc]][na] <- as.raw(0x4e)
    rangs[[1L]] <- as.raw(0x2dL * (!na & x < 0L))
    m <- do.call(rbind, rangs)
    m[m != as.raw(0L)]
  }
  n <- length(x)
  if (n <= bloc) return(ecrire_bloc(x))
  debuts <- seq(1, n, by = bloc)
  unlist(lapply(debuts, function(s) ecrire_bloc(x[s:min(s + bloc - 1, n)])), use.names = FALSE)
}

# Écriture ISO 8601 AAAA-MM-JJ, année sur quatre chiffres (ADR 0011, point 4 ;
# #19), de jours `u` depuis 1970-01-01 entiers, finis et dans le domaine
# (contrôlés par l'appelant) ; partagée par l'écrivain (ecrire_valeurs()) et
# par le contrôle de canonicité du lecteur (valeurs_texte()) (#19, #50).
# L'écriture est définie une seule fois, dans le module donnees (date_iso(),
# aussi appelée par les messages de refus du bloc validite_usage, #523) :
# rapport peut appeler donnees, l'inverse est interdit (ADR 0007, point 2.1).
texte_date <- function(u) date_iso(u)

# --- Écriture %.17g des doubles, calculée par tablexp (#104 ; M148) ---------
#
# Forme « texte » des doubles finis : 17 chiffres significatifs (conversion g
# de la norme C, précision 17), arrondi au plus proche, égalité vers le chiffre
# pair, calculés sans la bibliothèque C (ADR 0011, point 2.6, option (v) ;
# spécification d'actuary-approfondi sur #104, algorithme V1, invariants I1 à
# I5). Aucun double n'est mis en forme par sprintf(), format(), formatC() ni
# as.character() : les chiffres sont calculés sur des entiers exacts (< 2^53),
# puis écrits en octets ASCII ; %% et %/% portent sur des entiers seulement.
# Dérivé du prototype de l'étape (3a), tests/mesures/ecriture_17g/
# ecriture_17g.R. Témoins : batterie unitaire (T1 à T3) et contrôle hors
# batterie tests/controles/ecriture_doubles_texte.R (juges glibc et Python).

# Base des tranches des grands entiers (poids faible en colonne 1) : 10^7. Un
# produit de deux tranches est < 10^14, une somme de trois produits alignés
# < 3·10^14, un produit par 5 ou 2 < 5·10^7 : tout reste entier < 2^53, donc
# exact en double (I3).
BASE_TRANCHES <- 1e7

# Quotient et reste de v (entiers >= 0 < 2^53, vecteur ou matrice) par la base
# : q = floor(v / B), corrigé d'une unité si l'arrondi de v / B l'a décalé
# (r < 0 : q - 1 ; r >= B : q + 1), ce qui rend q et r exacts quel que soit cet
# arrondi (I4). Ni %% ni %/% sur des doubles.
diviser_tranche <- function(v) {
  q <- floor(v / BASE_TRANCHES)
  r <- v - q * BASE_TRANCHES
  k <- r < 0
  q <- q - k
  r <- r + k * BASE_TRANCHES
  k <- r >= BASE_TRANCHES
  list(q = q + k, r = r - k * BASE_TRANCHES)
}

# Report des retenues d'une matrice de grands entiers (une ligne par entier,
# tranches de poids croissant en colonnes), jusqu'à ce qu'aucune retenue ne
# reste. L'appelant donne assez de colonnes pour la valeur (Z < B^ncol) : la
# dernière colonne ne produit alors aucune retenue (garde-fou).
reporter_retenues <- function(v) {
  w <- ncol(v)
  repeat {
    d <- diviser_tranche(v)
    if (!any(d$q != 0)) return(d$r)
    if (any(d$q[, w] != 0))
      stop("reporter_retenues() : dépassement de la dernière tranche (erreur de programmation).", call. = FALSE)
    v <- d$r
    v[, -1L] <- v[, -1L] + d$q[, -w]
  }
}

# Table des puissances en tranches, constante d'installation : ligne e + 1075,
# e de -1074 à 1023, porte 5^-e si e < 0 et 2^e si e >= 0 (assez pour tout
# double fini non nul, I1), par multiplications successives par 5 et par 2 ;
# `longueur` : nombre de tranches de chaque ligne (108 au plus, 5^1074).
table_puissances_tranches <- function() {
  lignes <- vector("list", 2098L)
  suivante <- function(t, facteur) {
    t <- reporter_retenues(matrix(c(t * facteur, 0), nrow = 1L))[1L, ]
    if (t[length(t)] == 0) t[-length(t)] else t
  }
  t <- 1
  lignes[[1075L]] <- t
  for (n in 1:1074) {
    t <- suivante(t, 5)
    lignes[[1075L - n]] <- t
  }
  t <- 1
  for (e in 1:1023) {
    t <- suivante(t, 2)
    lignes[[1075L + e]] <- t
  }
  longueur <- lengths(lignes)
  tranches <- matrix(0, length(lignes), max(longueur))
  for (k in seq_along(lignes)) tranches[k, seq_len(longueur[k])] <- lignes[[k]]
  list(tranches = tranches, longueur = longueur)
}
PUISSANCES_TRANCHES <- table_puissances_tranches()

# Dix-sept chiffres de a (doubles finis > 0), arrondis au plus proche, égalité
# au pair, et exposant décimal X : a ~ d1,d2...d17 · 10^X (I5). Étapes :
#  - I1 : a = m·2^e exactement, m impair < 2^53, lus sur les octets IEEE 754
#    (champ d'exposant et fraction recomposés en entiers exacts) ;
#  - I2 : a = Z·10^-s exactement, Z = m·2^e et s = 0 si e >= 0, Z = m·5^-e et
#    s = -e sinon ; Z en tranches, produit de m (trois tranches r0, r1, q2) par
#    la ligne e de PUISSANCES_TRANCHES ;
#  - arrondi sur les quatre tranches hautes de Z (au moins 22 chiffres, dont
#    les 18 premiers) ; les chiffres au-delà du 18e et les tranches plus basses
#    disent seulement si un reste non nul existe.
# Les valeurs sont groupées par classe de longueur de la ligne de la table
# (huit tranches par classe), et chaque groupe découpé pour qu'une matrice de
# tranches compte au plus 2^18 éléments (mémoire bornée, #83).
chiffres_17 <- function(a) {
  n <- length(a)
  o <- matrix(as.integer(writeBin(a, raw(), size = 8L, endian = "little")), nrow = 8L)
  champ <- (o[8L, ] %% 128L) * 16L + o[7L, ] %/% 16L
  f <- o[7L, ] %% 16L
  for (j in 6:1) f <- f * 256 + o[j, ]
  normal <- champ > 0L
  m <- f + normal * 2^52
  e <- ifelse(normal, champ - 1075L, -1074L)
  # m impair (I1) : divisions par 2 exactes, tant que m est pair.
  k <- seq_len(n)
  repeat {
    k <- k[floor(m[k] / 2) * 2 == m[k]]
    if (!length(k)) break
    m[k] <- m[k] / 2
    e[k] <- e[k] + 1L
  }
  d1 <- diviser_tranche(m)
  d2 <- diviser_tranche(d1$q)
  r0 <- d1$r
  r1 <- d2$r
  q2 <- d2$q
  ligne <- e + 1075L
  longueur <- PUISSANCES_TRANCHES$longueur[ligne]
  classe <- (longueur + 7L) %/% 8L
  # Quatre tranches hautes de Z (de la plus haute à la plus basse), rang de la
  # plus haute, reste non nul sous elles.
  hautes <- matrix(0, n, 4L)
  rang <- integer(n)
  reste <- logical(n)
  for (cl in sort(unique(classe))) {
    i_classe <- which(classe == cl)
    lg <- max(longueur[i_classe])
    # Trois colonnes de zéros sous Z (colonnes 1 à 3), Z en colonnes 4 à lg + 6.
    largeur <- lg + 6L
    taille <- max(1L, 262144L %/% largeur)
    for (debut in seq(1L, length(i_classe), by = taille)) {
      i <- i_classe[debut:min(length(i_classe), debut + taille - 1L)]
      t <- PUISSANCES_TRANCHES$tranches[ligne[i], seq_len(lg), drop = FALSE]
      z <- matrix(0, length(i), largeur)
      z[, 3L + seq_len(lg)] <- r0[i] * t
      z[, 4L + seq_len(lg)] <- z[, 4L + seq_len(lg)] + r1[i] * t
      z[, 5L + seq_len(lg)] <- z[, 5L + seq_len(lg)] + q2[i] * t
      z <- reporter_retenues(z)
      non_nul <- (z != 0) + 0
      haut <- max.col(non_nul, ties.method = "last")
      bas <- max.col(non_nul, ties.method = "first")
      lignes_i <- seq_along(i)
      for (j in 1:4) hautes[i, j] <- z[cbind(lignes_i, haut - j + 1L)]
      rang[i] <- haut - 3L
      reste[i] <- bas < haut - 3L
    }
  }
  # Vingt-huit chiffres des quatre tranches hautes (sept par tranche, rang 6 à
  # 0), en entiers.
  p10 <- c(1000000L, 100000L, 10000L, 1000L, 100L, 10L, 1L)
  ch <- matrix(as.integer(hautes)[rep(seq_len(n), 28L) + n * rep(rep(0:3, each = 7L), each = n)], n)
  ch <- ch %/% rep(rep(p10, 4L), each = n) %% 10L
  # Premier chiffre non nul dans la tranche haute (non nulle : a > 0), N
  # chiffres de Z, puis d1...d18 et reste au-delà du 18e chiffre.
  decalage <- max.col((ch[, 1:7, drop = FALSE] != 0) + 0, ties.method = "first") - 1L
  nb_chiffres <- 7L * (rang - 1L) + 7L - decalage
  exposant <- nb_chiffres - 1L - pmax(0L, -e)
  d <- matrix(ch[cbind(rep(seq_len(n), 18L), rep(decalage, 18L) + rep(1:18, each = n))], n)
  reste <- reste | rowSums(ch * (col(ch) > decalage + 18L)) > 0
  # Arrondi au plus proche, égalité au pair : vers le haut si d18 > 5, ou
  # d18 = 5 et (reste non nul ou d17 impair) ; retenue sur les 17 chiffres ;
  # 10^17 devient 1 suivi de seize zéros, exposant + 1.
  plus <- d[, 18L] > 5L | (d[, 18L] == 5L & (reste | d[, 17L] %% 2L == 1L))
  d <- d[, 1:17, drop = FALSE]
  for (j in 17:1) {
    if (!any(plus)) break
    d[plus, j] <- d[plus, j] + 1L
    plus <- plus & d[, j] == 10L
    d[plus, j] <- 0L
  }
  d[plus, 1L] <- 1L
  exposant[plus] <- exposant[plus] + 1L
  list(chiffres = d, exposant = exposant)
}

# Octets ASCII de %.17g (conversion g de la norme C, précision 17, sans #)
# pour des doubles finis non nuls y, une colonne par valeur, une ligne par
# position, 0 aux places inoccupées : notation fixe si -4 <= X < 17 (16 - X
# décimales), sinon d.ddd...e±XX (exposant sur deux chiffres au moins) ; zéros
# de fin retirés, point retiré s'il ne reste rien après lui ; « - » en tête si
# y < 0.
positions_17g <- function(y) {
  c17 <- chiffres_17(abs(y))
  d <- c17$chiffres
  x <- c17$exposant
  n <- length(y)
  signe <- (y < 0) + 0L
  significatifs <- max.col((d != 0) + 0, ties.method = "last")
  fixe <- x >= -4L & x < 17L
  entier <- fixe & x >= 0L
  # Mantisse : `zeros` zéros puis les chiffres 1 à `nd` de d, point après la
  # position `pp` s'il reste des chiffres après lui ; puis l'exposant (« e »,
  # signe, `ne` chiffres).
  zeros <- ifelse(fixe & x < 0L, -x, 0L)
  nd <- ifelse(entier, pmax(significatifs, x + 1L), significatifs)
  pp <- ifelse(entier, x + 1L, 1L)
  point <- zeros + nd > pp
  lm <- zeros + nd + point
  ax <- abs(x)
  ne <- ifelse(fixe, 0L, ifelse(ax >= 100L, 3L, 2L))
  le <- ifelse(fixe, 0L, 2L + ne)
  largeur <- max(signe + lm + le)
  par_valeur <- function(v) rep(v, each = largeur)
  colonne <- rep(seq_len(n), each = largeur)
  j <- rep(seq_len(largeur), n) - par_valeur(signe)
  sortie <- integer(largeur * n)
  sortie[j == 0L] <- 45L
  lm_j <- par_valeur(lm)
  k <- j >= 1L & j <= lm_j
  pp_j <- par_valeur(pp) + 1L
  est_point <- k & par_valeur(point) & j == pp_j
  sortie[est_point] <- 46L
  k <- k & !est_point
  rang <- j[k] - (par_valeur(point)[k] & j[k] > pp_j[k]) - par_valeur(zeros)[k]
  sortie[k] <- 48L + ifelse(rang >= 1L, d[cbind(colonne[k], pmax(rang, 1L))], 0L)
  u <- j - lm_j
  le_j <- par_valeur(le)
  sortie[u == 1L & le_j > 0L] <- 101L
  k <- u == 2L & le_j > 0L
  sortie[k] <- ifelse(x[colonne[k]] < 0L, 45L, 43L)
  k <- u >= 3L & u <= le_j
  q <- par_valeur(ne)[k] - (u[k] - 2L)
  sortie[k] <- 48L + ax[colonne[k]] %/% c(1L, 10L, 100L)[q + 1L] %% 10L
  matrix(sortie, largeur)
}

# Règle unique des jetons des doubles non finis (ADR 0011, point 2.2), appelée
# par les deux formes de l'écrivain, « empreinte » (doubles_empreinte()) et
# « texte » (octets_17g()) : JETONS_NON_FINIS donne les quatre jetons, dans
# l'ordre de leur rang ; jeton_non_fini(z) rend le rang du jeton de chaque
# valeur de z (non finie : NA, NaN, Inf ou -Inf), lu sur la valeur reçue :
# 1 NA (is.na & !is.nan), 2 NaN, 3 Inf, 4 -Inf. Aucune opération sur la valeur
# avant la lecture (?NA : une opération n'en garantit pas les octets).
JETONS_NON_FINIS <- c("NA", "NaN", "Inf", "-Inf")
jeton_non_fini <- function(z) ifelse(is.nan(z), 2L, ifelse(is.na(z), 1L, ifelse(z > 0, 3L, 4L)))

# Octets de l'écriture « texte » d'un vecteur de doubles (une valeur par
# ligne, LF final), appelée par ecrire_valeurs() (doubles_texte()) ; égaux à
# ceux de sprintf("%.17g") de la glibc et de format(x, '.17g') de Python sur
# les témoins (constat de mesure, tests/controles/ecriture_doubles_texte.R) :
# un fini s'écrit depuis x + 0 (-0 devient 0, « 0 ») ; un non fini par son
# jeton, lu sur la valeur reçue par la règle commune jeton_non_fini(), comme
# doubles_empreinte(). Par blocs de 2^14 valeurs (mémoire bornée, mesurée à
# l'étape (3a)).
octets_17g <- function(x) {
  n <- length(x)
  if (!n) return(raw(0))
  bloc <- 16384L
  if (n > bloc) {
    debuts <- seq(1L, n, by = bloc)
    return(unlist(lapply(debuts, function(i) octets_17g(x[i:min(n, i + bloc - 1L)])), use.names = FALSE))
  }
  fini <- is.finite(x)
  y <- x[fini] + 0
  nul <- y == 0
  p <- if (any(!nul)) positions_17g(y[!nul]) else matrix(0L, 0L, 0L)
  largeur <- max(4L, nrow(p))
  m <- matrix(0L, largeur + 1L, n)
  m[largeur + 1L, ] <- 10L
  colonnes <- which(fini)
  if (any(!nul)) m[seq_len(nrow(p)), colonnes[!nul]] <- p
  m[1L, colonnes[nul]] <- 48L
  jeton <- jeton_non_fini(x[!fini])
  for (k in seq_along(JETONS_NON_FINIS)) {
    i <- which(!fini)[jeton == k]
    t <- as.integer(charToRaw(JETONS_NON_FINIS[k]))
    if (length(i)) m[seq_along(t), i] <- t
  }
  as.raw(m[m != 0L])
}

# Écrivain unique des valeurs d'une colonne (ADR 0011, point 3.1) : type
# canonique et octets, selon la forme, « empreinte » (texte empreinté : doubles
# en octets IEEE 754) ou « texte » (fiche, références de non-régression :
# doubles en %.17g). Les doubles seuls diffèrent d'une forme à l'autre ;
# integer, logical, character, factor et Date s'écrivent de même (ADR 0007,
# point 9.3 ; dates : ADR 0011, point 4, #19).
#
# Double : ramené d'abord à un vecteur nu (as.vector() ; writeBin refuse un
# attribut dim, dim et names n'entrent pas dans l'écriture) ; un fini est écrit
# depuis x + 0 (-0 devient 0) ; un non fini n'est jamais passé par une
# opération, qui n'en garantit pas les octets (?NA ; NA_real_ + 0 change les
# octets de NA_real_) : son jeton NA (is.na & !is.nan), NaN, Inf ou -Inf se lit
# sur la valeur reçue (ADR 0011, point 2.2 ; décision d'actuary, #35).
# Forme « empreinte » (point 2.1), une valeur par ligne, LF final : un fini
# s'écrit en 16 hexadécimaux minuscules des 8 octets de
# writeBin(x + 0, raw(), size = 8, endian = "little"), un non fini par son
# jeton. Vectorisé sur raw : aucune boucle R par élément (la seule boucle
# porte sur les quatre jetons). Forme « texte » : %.17g correctement arrondi,
# calculé par tablexp (octets_17g(), #104), un non fini par son jeton (NA, NaN,
# Inf, -Inf), lu sur la valeur reçue comme en forme « empreinte ».
ecrire_valeurs <- function(x, forme, role) {
  formes <- c("empreinte", "texte")
  if (!is.character(forme) || length(forme) != 1L || !forme %in% formes)
    refuser("rapport", "forme_ecriture_inconnue",
            formuler("Forme d'écriture « %s » inconnue (attendu : %s).",
                     paste(neutraliser_citation(forme), collapse = "/"), paste(formes, collapse = ", ")),
            list(forme = forme))
  # Seize hexadécimaux minuscules et LF par double fini : un octet = deux
  # caractères, quartet fort puis quartet faible.
  hexadecimaux <- function(y) {
    o <- as.integer(writeBin(y, raw(), size = 8L, endian = "little"))
    h <- charToRaw("0123456789abcdef")[as.vector(rbind(o %/% 16L, o %% 16L)) + 1L]
    as.vector(rbind(matrix(h, nrow = 16L), as.raw(0x0a)))
  }
  doubles_empreinte <- function(x) {
    fini <- is.finite(x)
    if (all(fini)) return(hexadecimaux(x + 0))
    # Jeton des non finis, lu sur x par la règle commune jeton_non_fini() (rang
    # dans JETONS_NON_FINIS). Les jetons sont posés par leur position, les
    # lignes finies, dans l'ordre, ensuite.
    jetons <- JETONS_NON_FINIS
    jeton <- jeton_non_fini(x[!fini])
    longueur <- rep.int(17, length(x))
    longueur[!fini] <- nchar(jetons, type = "bytes")[jeton] + 1
    debut <- cumsum(longueur) - longueur
    sortie <- raw(sum(longueur))
    pos <- debut[!fini]
    pris <- vector("list", length(jetons))
    for (k in seq_along(jetons)) {
      i <- which(jeton == k)
      if (length(i)) {
        t <- charToRaw(paste0(jetons[k], "\n"))
        pris[[k]] <- rep(pos[i], each = length(t)) + seq_along(t)
        sortie[pris[[k]]] <- t
      }
    }
    if (any(fini)) sortie[-unlist(pris, use.names = FALSE)] <- hexadecimaux(x[fini] + 0)
    sortie
  }
  doubles_texte <- function(x) octets_17g(x)
  # Classe lue par a_classe() (R/outils.R, #128) : is.factor() lève une erreur
  # R sur une classe d'encodage « bytes » ; une telle classe, facteur ou non,
  # est refusée plus bas (type_non_canonique), comme toute classe sans
  # représentation canonique.
  if (!classe_bytes(x) && a_classe(x, "factor")) return(list(type = "factor", octets = octets_chaines(as.character(x), role)))
  if (identical(class(x), "Date")) {
    # Date : sprintf("%04d-%02d-%02d") sur composantes_date() (année sur quatre
    # chiffres, ADR 0011, point 4), sur les valeurs distinctes seulement ; jeton
    # lu sur la valeur reçue : NA, ou NaN (une Date stockée NaN est admise par
    # les données et ne se confond pas avec NA, comme pour un double, point 2.2).
    # Garde-fou : une date hors du domaine n'a aucune écriture à quatre chiffres
    # (refusée en amont par `donnees`, motif commun).
    j <- as.vector(unclass(x))
    u <- unique(j)
    # Une valeur finie non entière n'a pas d'écriture : 100 et 100,5 s'écriraient
    # de même et l'aller-retour perdrait la fraction (aucune correction silencieuse).
    # Les infinis relèvent du refus de domaine ci-dessous.
    ni <- is.finite(u) & u != trunc(u)
    if (any(ni))
      refuser("rapport", "date_non_entiere",
              formuler("Rôle « %s » : date non entière (%s), sans écriture canonique.", neutraliser_citation(role),
                       paste(format(utils::head(u[ni], 3L), digits = 15L), collapse = ", ")),
              list(role = role, lignes = which(is.finite(j) & j != trunc(j))))
    hors <- dates_hors_domaine(u)
    if (any(hors))
      refuser("rapport", "date_hors_domaine",
              formuler("Rôle « %s » : date hors du domaine [0001-01-01, 9999-12-31], sans écriture canonique.",
                       neutraliser_citation(role)),
              list(role = role, lignes = which(dates_hors_domaine(j))))
    txt <- ifelse(is.nan(u), "NaN", "NA")
    k <- !is.na(u)
    if (any(k)) txt[k] <- texte_date(u[k])
    return(list(type = "Date", octets = octets_lignes_indices(txt, match(j, u))))
  }
  if (is.object(x))
    refuser("rapport", "type_non_canonique",
            formuler("Rôle « %s » : classe « %s » sans représentation canonique.", neutraliser_citation(role),
                     paste(neutraliser_citation(class(x)), collapse = "/")),
            list(role = role))
  if (is.character(x)) return(list(type = "character", octets = octets_chaines(x, role)))
  if (is.integer(x)) return(list(type = "integer", octets = octets_entiers(x)))
  if (is.double(x)) {
    x <- as.vector(x)
    return(list(type = "double", octets = if (!length(x)) raw(0) else if (forme == "empreinte") doubles_empreinte(x)
                                          else doubles_texte(x)))
  }
  if (is.logical(x)) {
    txt <- ifelse(is.na(x), "NA", ifelse(x, "TRUE", "FALSE"))
    return(list(type = "logical", octets = octets_lignes(txt)))
  }
  refuser("rapport", "type_non_canonique",
          formuler("Rôle « %s » : type « %s » sans représentation canonique.", neutraliser_citation(role), typeof(x)),
          list(role = role))
}

# Représentation canonique des données reçues (ADR 0007, point 9.3 ; ADR
# 0011, point 2) : colonnes à rôle déclaré, toutes les lignes reçues dans
# l'ordre reçu, colonnes par nom de rôle en ordre d'octets ; première ligne
# « tablexp canonique 2<TAB><lignes><TAB><colonnes> », puis par colonne
# « #<rôle><TAB><type> » et une valeur par ligne, écrite en forme
# « empreinte » ; LF, aucun CR. Écrit les octets dans `fichier` (binaire,
# writeBin) ; rend `fichier`, invisible.
texte_canonique <- function(donnees, roles, fichier) {
  r <- sort(names(roles), method = "radix")
  con <- file(fichier, open = "wb")
  on.exit(close(con))
  writeBin(charToRaw(sprintf("%s\t%d\t%d\n", ENTETE_CANONIQUE, .row_names_info(donnees, 2L), length(r))), con)
  for (role in r) {
    # Colonne lue par lire_champ() (R/outils.R, #128) : donnees[[nom]] lève une
    # erreur R sur un nom de colonne d'encodage « bytes ».
    cc <- ecrire_valeurs(lire_champ(donnees, roles[[role]]), "empreinte", role)
    writeBin(charToRaw(sprintf("#%s\t%s\n", role, cc$type)), con)
    writeBin(cc$octets, con)
  }
  invisible(fichier)
}

# Empreinte MD5 de la représentation canonique (fichier temporaire supprimé
# à la sortie ; tempfile() ne touche pas .Random.seed, ADR 0007, point 8.2).
empreinte_donnees <- function(donnees, roles) {
  f <- tempfile("tablexp_canonique_")
  on.exit(unlink(f))
  texte_canonique(donnees, roles, f)
  unname(tools::md5sum(f))
}

# Contrôle l'argument `provenance` : NULL, ou list(fichier, empreinte,
# algorithme) de k >= 1 fichiers en trois vecteurs parallèles (#181 ; M332 ;
# ADR 0016, point 8.5 ; ADR 0007, annotation du 08/11/2026, (a)). Forme exacte
# (#21, forme_exacte()) : liste nue (seul l'attribut names ; ni data.frame, ni
# classe), exactement ces trois noms ; chaque valeur un vecteur character sans
# attribut (ni noms), de longueur k >= 1, sans NA ni chaîne vide ; les trois
# de même longueur k, dans l'ordre de la couche de lecture (inventaires puis
# événements pour les stocks successifs), qui n'est ni trié ni contrôlé ici.
# k = 1 : la forme « trois chaînes uniques » de #21, inchangée.
controler_provenance <- function(provenance) {
  if (is.null(provenance)) return(invisible(TRUE))
  if (!liste_aux_noms(provenance, c("fichier", "empreinte", "algorithme")) ||
      !all(vapply(provenance, function(v) forme_exacte(v, "character") && length(v) >= 1L && !anyNA(v) &&
                                            all(nzchar(v)), logical(1L))) ||
      length(unique(lengths(provenance))) != 1L)
    refuser("rapport", "provenance_invalide",
            formuler(paste("La provenance doit être NULL (données construites en mémoire) ou une liste nue",
                           "(ni data.frame, ni classe) aux trois éléments fichier, empreinte et algorithme :",
                           "trois vecteurs de chaînes non vides, sans NA ni attribut (ni noms), de même longueur",
                           "k >= 1, un élément par fichier lu (ADR 0007, point 3.1 ; ADR 0016, point 8.5).")),
            list(provenance = provenance))
  invisible(TRUE)
}

# Empreintes de la fiche (ADR 0007, point 9.2). Précondition : roles et
# provenance ont passé controler_roles() et controler_provenance().
# Les chaînes de l'appelant que la fiche écrit (valeurs des rôles, c'est-à-dire
# noms de colonnes, et provenance) ne passent pas par empreinte_donnees(), qui
# n'écrit que les valeurs des colonnes : une chaîne non ASCII de codage
# indéterminé (nom de colonne ou chemin natif sous la locale C) n'était
# refusée qu'à l'écriture de la fiche, par empreinte_resultat(), en erreur de
# programmation après tous les calculs (#106). Elles sont contrôlées ici, avant
# tout calcul, par octets_chaines(), mêmes refus et mêmes chemins
# (« fiche/roles », « fiche/provenance/<champ> »). `fichier` et
# `algorithme_fichier` recopient les vecteurs `empreinte` et `algorithme` de
# la provenance, de longueur k (un élément par fichier, #181), NA sans
# provenance.
# `representation_resultat` : première ligne du texte empreinté du résultat
# (REPRESENTATION_RESULTAT_SUIVI pour un suivi, ADR 0029, point 6.5).
empreintes_construction <- function(donnees, roles, provenance, representation_resultat = REPRESENTATION_RESULTAT) {
  octets_chaines(unname(roles), "fiche/roles")
  for (champ in names(provenance))
    octets_chaines(provenance[[champ]], joindre_chemin("fiche/provenance", champ))
  list(algorithme = ALGORITHME_EMPREINTE, representation = ENTETE_CANONIQUE,
       donnees = empreinte_donnees(donnees, roles),
       fichier = if (is.null(provenance)) NA_character_ else provenance$empreinte,
       algorithme_fichier = if (is.null(provenance)) NA_character_ else provenance$algorithme,
       representation_resultat = representation_resultat,
       # Posée par construire_table() sur l'objet assemblé (empreinte_resultat()).
       resultat = NA_character_,
       code = EMPREINTE_CODE,
       statut_resultat_code = statut_empreintes(EMPREINTE_CODE))
}

# Statut des empreintes du résultat et du code (cinquième annotation du
# 20/10/2026, (d)), selon l'empreinte du code `code` (NA : sources
# introuvables à l'installation) ; texte du moteur marqué UTF-8 (#50).
statut_empreintes <- function(code) {
  texte_moteur(paste(STATUT_EMPREINTE_RESULTAT, if (is.na(code)) STATUT_CODE_INTROUVABLE else STATUT_EMPREINTE_CODE,
                     sep = " ; "))
}

# MD5 (ALGORITHME_EMPREINTE) d'un vecteur d'octets, par un fichier temporaire
# écrit en binaire et supprimé à la sortie (ADR 0007, point 9.1).
md5_octets <- function(octets) {
  f <- tempfile("tablexp_empreinte_")
  on.exit(unlink(f))
  writeBin(octets, f)
  unname(tools::md5sum(f))
}

# Empreinte d'une table de référence (ADR 0011, annotation du 05/11/2026, (b) ;
# ADR 0015, point 2.2 ; #73) : MD5 du texte, en forme « empreinte », du
# data.frame nu (age, sexe, l'axe temporel s'il est présent, annee ou
# generation sous son nom, lu par axe_temporel_table(), ADR 0019, point 3 ;
# qx ; seuls attributs names, class et row.names automatiques) sous la racine
# `table_reference`, première ligne REPRESENTATION_TABLE. Aucun tri : `t` est
# l'objet rendu par table_reference(), dont les lignes sont dans l'ordre
# canonique. Les métadonnées (nom, statut, source, forme_origine, parametres)
# n'y entrent pas.
# Seule fonction qui calcule cette empreinte.
empreinte_table <- function(t) {
  d <- data.frame(age = t$age, sexe = t$sexe, stringsAsFactors = FALSE)
  axe <- axe_temporel_table(t)
  if (!is.na(axe)) d[[axe]] <- t[[axe]]
  d$qx <- t$qx
  md5_octets(texte_objet(list(table_reference = d), REPRESENTATION_TABLE, character(0), "empreinte"))
}

# Élément de fiche$tables_reference d'une table `t` rendue par
# table_reference() (ADR 0015, point 3.1) : nom, statut, source,
# forme_origine, parametres (NULL hors du statut synthetique),
# representation, empreinte, dans cet ordre. Seul constructeur de l'élément.
element_table_fiche <- function(t) {
  list(nom = attr(t, "nom", exact = TRUE), statut = attr(t, "statut", exact = TRUE),
       source = attr(t, "source", exact = TRUE), forme_origine = attr(t, "forme_origine", exact = TRUE),
       parametres = attr(t, "parametres", exact = TRUE), representation = REPRESENTATION_TABLE,
       empreinte = empreinte_table(t))
}

# Catalogue des tables embarquées (ADR 0018, point 8), à partir des contenus
# `catalogue` (TABLES_EMBARQUEES par défaut, injecté par les tests, M247) :
# data.frame nu, une ligne par table déclarée, dans l'ordre de la
# déclaration ; colonnes nom, sexe (modalité déclarée), axe_temporel (NA pour
# une table du moment, generation pour une grille de génération ; annee n'est
# produit par aucun format déclaré aujourd'hui, ADR 0018, annotation du
# 09/12/2026, point 8.1 ; lu sur le format déclaré par
# AXE_TEMPOREL_FORMAT_TABLE_EMBARQUEE, donc défini aussi pour une table
# refusée ; un format déclaré absent de cette constante est refusé, #514 ;
# #286), forme_origine,
# source (chemin du fichier de provenance), etat (admise ou refusee),
# motif_refus (NA si admise), representation (REPRESENTATION_TABLE),
# empreinte (empreinte de table, NA si refusée). L'état se calcule en
# construisant la table par table_du_catalogue() : refusee quand
# table_reference() refuse les valeurs transcrites (point 8.3) ; un nom
# absent ou un contenu illisible n'est pas un état : le refus remonte.
catalogue_tables_embarquees <- function(catalogue = TABLES_EMBARQUEES) {
  noms <- attr(catalogue, "names", exact = TRUE)
  if (is.null(noms)) noms <- character(0)
  lignes <- lapply(noms, function(nom) {
    t <- tryCatch(table_du_catalogue(nom, catalogue), refus_tablexp = function(r) r)
    refusee <- inherits(t, "refus_tablexp")
    if (refusee && t$motif %in% c("table_embarquee_absente", "table_embarquee_illisible")) stop(t)
    format_declare <- as.character(catalogue[[nom]][["format"]])
    if (!(format_declare %in% attr(AXE_TEMPOREL_FORMAT_TABLE_EMBARQUEE, "names", exact = TRUE)))
      refuser("donnees", "table_embarquee_illisible",
              formuler("Table embarquée « %s » : format déclaré « %s » sans axe temporel connu (formats connus : %s) ; réinstaller le package depuis des sources intactes.",
                       citer(nom), citer(format_declare),
                       liste_guillemets(attr(AXE_TEMPOREL_FORMAT_TABLE_EMBARQUEE, "names", exact = TRUE))),
              list(nom = nom, fichier = fichier_table_embarquee(catalogue[[nom]][["identifiant"]]), ligne = NA_integer_, lu = NULL))
    list(sexe = catalogue[[nom]][["sexe"]],
         axe_temporel = AXE_TEMPOREL_FORMAT_TABLE_EMBARQUEE[[format_declare]],
         source = provenance_table_embarquee(catalogue[[nom]][["identifiant"]]),
         etat = if (refusee) "refusee" else "admise",
         motif_refus = if (refusee) t$motif else NA_character_,
         empreinte = if (refusee) NA_character_ else empreinte_table(t))
  })
  champ <- function(k) vapply(lignes, function(l) l[[k]], "")
  data.frame(nom = noms, sexe = champ("sexe"), axe_temporel = champ("axe_temporel"), forme_origine = rep("lx", length(noms)), source = champ("source"),
             etat = champ("etat"), motif_refus = champ("motif_refus"),
             representation = rep(REPRESENTATION_TABLE, length(noms)), empreinte = champ("empreinte"),
             stringsAsFactors = FALSE)
}

# Tables embarquées du package installé (ADR 0018, point 8 ; ADR 0015,
# point 6.2), sans argument : catalogue_tables_embarquees() sur
# TABLES_EMBARQUEES. Exportée (appelants : application, liste de choix ; tiers
# qui compare l'empreinte au fichier de provenance ;
# tests/controles/tables_embarquees.R).
tables_embarquees <- function() catalogue_tables_embarquees()

# Empreinte des décalages d'âge (ADR 0019, point 6.4 ; ADR 0011, annotation
# du 05/11/2026, (d)) : MD5 du texte, en forme « empreinte », du data.frame nu
# (age_min, age_max, decalage, integer) sous la racine `decalages_age`,
# première ligne REPRESENTATION_DECALAGES. Aucun tri : `d` est l'objet rendu
# par decalages_age(), dont les lignes sont dans l'ordre canonique. Les
# métadonnées (nom, table, source) n'y entrent pas. Seule fonction qui calcule
# cette empreinte.
empreinte_decalages <- function(d) {
  x <- data.frame(age_min = d$age_min, age_max = d$age_max, decalage = d$decalage)
  md5_octets(texte_objet(list(decalages_age = x), REPRESENTATION_DECALAGES, character(0), "empreinte"))
}

# Catalogue des décalages d'âge embarqués (ADR 0019, point 6.5 ; ADR 0018,
# annotation du 13/11/2026, (g)), à partir des contenus `catalogue`
# (DECALAGES_EMBARQUES par défaut, injecté par les tests, M247) : data.frame
# nu, une ligne par bande, dans l'ordre de la déclaration puis des bandes ;
# colonnes nom, table (nom au catalogue de la table visée), age_min, age_max
# (NA pour la bande ouverte), decalage (integer), source (chemin du fichier de
# provenance), representation (REPRESENTATION_DECALAGES), empreinte
# (empreinte_decalages(), la même sur toutes les bandes d'un objet). Catalogue
# vide : zéro ligne, mêmes colonnes et types. Un contenu illisible ou un refus
# de decalages_age() remonte tel quel (aucun état refusee).
catalogue_decalages_embarques <- function(catalogue = DECALAGES_EMBARQUES) {
  noms <- attr(catalogue, "names", exact = TRUE)
  if (is.null(noms)) noms <- character(0)
  objets <- lapply(noms, function(nom) decalages_du_catalogue(nom, catalogue))
  n <- vapply(objets, nrow, 0L)
  par_bande <- function(f) rep(vapply(objets, f, ""), n)
  colonne <- function(k) unlist(lapply(objets, function(d) d[[k]]), use.names = FALSE)
  data.frame(nom = rep(noms, n), table = par_bande(function(d) attr(d, "table", exact = TRUE)),
             age_min = c(integer(0), colonne("age_min")), age_max = c(integer(0), colonne("age_max")),
             decalage = c(integer(0), colonne("decalage")),
             source = par_bande(function(d) attr(d, "source", exact = TRUE)),
             representation = rep(REPRESENTATION_DECALAGES, sum(n)), empreinte = par_bande(empreinte_decalages),
             stringsAsFactors = FALSE)
}

# Décalages d'âge embarqués du package installé (ADR 0019, point 6.5),
# sans argument : catalogue_decalages_embarques() sur DECALAGES_EMBARQUES.
# Exportée (appelants : tests/controles/tables_embarquees.R ; tiers qui
# compare l'empreinte au fichier de provenance et lit les bandes ;
# application).
decalages_embarques <- function() catalogue_decalages_embarques()

# Périmètre de l'empreinte du résultat (ADR 0011, point 11.1 ; #67) : l'objet
# `construction` entier moins ces chemins, liste fermée. execution,
# fiche$versions, fiche$plateforme et les trois derniers champs de
# fiche$empreintes : point 11.1 (les deux empreintes qui ne portent pas sur le
# résultat et le statut qui les décrit). etapes/donnees/resultat/
# lignes_conservees (décision du mainteneur M71, Q1, option (a)) : ce sont
# les lignes de l'entrée telles que reçues (l'entrée elle-même sans
# exclusion), toutes colonnes, classe, attributs et noms de lignes de
# l'utilisateur compris ; la grammaire 1 en
# refuse une partie admise par le moteur (facteur, POSIXct, noms de lignes non
# automatiques dès qu'une exclusion retire une ligne, classe tbl_df, attribut
# quelconque, dont `simulation`, sixième annotation du 20/10/2026, point 2),
# mesuré. Copie de l'entrée, non calculée : l'entrée est identifiée, dans ses
# colonnes de rôle, par l'empreinte des données (M71, point 1 ; les colonnes
# hors rôle ne sont pas couvertes, ADR 0007, point 9.3) et les lignes
# retenues par numeros_conserves, dans le périmètre. L'attribut `simulation`
# sort avec elle (son exclusion par son nom, M70 point 2, devient sans objet).
CHEMINS_HORS_RESULTAT <- c("execution", "fiche/versions", "fiche/plateforme", "fiche/empreintes/resultat",
                           "fiche/empreintes/code", "fiche/empreintes/statut_resultat_code",
                           "etapes/donnees/resultat/lignes_conservees")

# Empreinte du résultat (ADR 0011, point 11.1 ; cinquième annotation du
# 20/10/2026, (a) et (b) ; #67) : MD5 du texte de l'objet `construction` x
# (texte_objet(), grammaire de ligne du point 6.1, valeurs en forme
# « empreinte », première ligne REPRESENTATION_RESULTAT, sans ligne d'en-tête
# #), privé des chemins CHEMINS_HORS_RESULTAT. La classe `construction` de la
# racine est vérifiée, non écrite (la première ligne en tient lieu). Tout
# attribut hors de ceux de la grammaire, et toute valeur sans écriture dans le
# texte, est une erreur de programmation : rien n'est ignoré en silence.
# Statut : même machine seulement (point 11.2), témoin d'identité.
# `classe` : classe attendue de x, qui choisit la première ligne ; `suivi`
# (ADR 0029, point 6.5) : REPRESENTATION_RESULTAT_SUIVI, même périmètre.
empreinte_resultat <- function(x, classe = "construction") {
  # stop(simpleError()) et non stop(<chaîne>) : stop() traduit une chaîne
  # marquée UTF-8 vers la locale native (« <U+00C9> » sous C), et le message
  # d'un refus de texte_objet(), formé par formuler(), est marqué UTF-8 (#127,
  # mesuré sous C) ; la condition garde ses octets, cités par
  # controler_rapport() (objet_modifie).
  programmation <- function(message)
    stop(simpleError(sprintf("empreinte_resultat() : %s (erreur de programmation).", message)))
  representation <- switch(classe, construction = REPRESENTATION_RESULTAT, suivi = REPRESENTATION_RESULTAT_SUIVI,
                           programmation("classe attendue inconnue"))
  if (!is.list(x) || !identical(class(x), classe))
    programmation(sprintf("objet de classe %s au lieu de %s", paste(class(x), collapse = "/"), classe))
  # Une liste de classe ou de nom « bytes » est laissée telle quelle (#128) :
  # names() et [[ ]] lèveraient une erreur R ; texte_objet() la refuse ensuite
  # (serialisation_impossible), au lieu d'une erreur R brute.
  retirer <- function(v, segments) {
    if (!is.list(v) || classe_bytes(v) || length(noms_bytes(v)) ||
        !segments[1L] %in% attr(v, "names", exact = TRUE)) return(v)
    if (length(segments) == 1L) v[[segments]] <- NULL
    else v[[segments[1L]]] <- retirer(v[[segments[1L]]], segments[-1L])
    v
  }
  x <- unclass(x)
  for (chemin in CHEMINS_HORS_RESULTAT) x <- retirer(x, strsplit(chemin, "/", fixed = TRUE)[[1L]])
  octets <- tryCatch(texte_objet(x, representation, character(0), "empreinte"),
                     refus_tablexp = function(e) programmation(conditionMessage(e)))
  md5_octets(octets)
}

# Chemins de CHEMINS_HORS_RESULTAT dont la forme est canonique : tous sauf
# etapes/donnees/resultat/lignes_conservees, copie de l'entrée telle que reçue
# (classe, attributs et colonnes de l'utilisateur compris, M71, Q1 ; rendue en
# structure seule), qui n'a pas de forme canonique.
CHEMINS_FORME_HORS_RESULTAT <- setdiff(CHEMINS_HORS_RESULTAT, "etapes/donnees/resultat/lignes_conservees")

# Forme canonique des sous-arbres que l'empreinte du résultat n'écrit pas (#141 ;
# M230 étendue par M493) : l'empreinte ne voit ni une classe, ni un attribut,
# ni un data.frame posé sur fiche/versions, fiche/plateforme, execution ou les
# trois derniers champs de fiche/empreintes, et le rapport les rendrait sans
# rien dire. Chaque sous-arbre présent de CHEMINS_FORME_HORS_RESULTAT est
# soumis à l'écrivain unique, texte_objet(x, canonique = TRUE), sous son chemin
# dans l'objet (chemins cités tels quels) : liste de classe ou d'attribut autre
# que names (dont data.frame), vecteur de classe, d'attribut autre que names ou
# de type sans écriture : refus type_non_canonique, rôle cité. Une Date nue est
# admise, comme par l'écrivain de la fiche (rendue avec son type) ; un facteur
# est refusé (forme « texte »). fiche/* : valeurs écrites dans le tampon de
# l'écrivain et jetées, codage des chaînes contrôlé (ces valeurs sont rendues).
# execution : forme seule (valeurs = FALSE), aucun contrôle de codage, car
# aucune de ses valeurs n'est rendue. Seule valeur de classe que l'écrivain ne
# sait pas écrire et que ce contrôle admet : le champ de premier niveau
# d'execution que FORME_EXECUTION déclare en POSIXct (debut ; #301, N1), POSIXct
# nu (classe seule, type double), contrôlé sur sa valeur nue ; il est trouvé
# par match() sur les noms lus par attr(), qui ne lève pas sur un nom
# d'encodage « bytes », et un tel nom ailleurs dans execution ne retire pas
# l'exception (aucune valeur d'execution n'est rendue, nom compris).
# Chemins parcourus par lire_chemin() (R/outils.R ; #301, N3) : tout ancêtre
# qui est une liste est traversé, quelle que soit sa classe, « bytes » comprise
# (ADR 0012, seconde annotation du 16/11/2026, (c) ; M520, variante (A)) ; le
# contrôle juge les sous-arbres, jamais leurs ancêtres (racine, fiche,
# fiche/empreintes), dont la forme relève du contrôle 3 (objet_modifie). Un
# sous-arbre absent, ou présent de valeur NULL, n'est pas contrôlé. Rend TRUE.
controler_forme_hors_resultat <- function(x) {
  posixct <- .subset2(FORME_EXECUTION, "champ")[.subset2(FORME_EXECUTION, "classe") == "POSIXct/POSIXt"]
  for (chemin in CHEMINS_FORME_HORS_RESULTAT) {
    segments <- strsplit(chemin, "/", fixed = TRUE)[[1L]]
    v <- lire_chemin(x, segments)$valeur
    if (is.null(v)) next
    if (identical(chemin, "execution") && is.list(v) && is.null(attr(v, "class", exact = TRUE))) {
      for (champ in posixct) {
        k <- match(champ, attr(v, "names", exact = TRUE))
        if (!is.na(k) && is.double(v[[k]]) && identical(attributes(v[[k]]), list(class = c("POSIXct", "POSIXt"))))
          v[[k]] <- unclass(v[[k]])
      }
    }
    for (s in rev(segments)) { v <- list(v); attr(v, "names") <- s }
    texte_objet(v, PREMIERE_LIGNE_FICHE, character(0), "texte", canonique = TRUE, valeurs = !identical(chemin, "execution"))
  }
  invisible(TRUE)
}

# Textes des messages des contrôles d'intégrité (controler_rapport(),
# controler_lignes_conservees(), etat_de_rapport()), par livrable qui les
# appelle (ADR 0025, point 3.2 ; #437) : rapport (ecrire_rapport() ; textes
# d'avant #437, à l'octet), export (ecrire_table_finale()), table_suivie
# (suivre_experience()) et rapport_suivi (ecrire_rapport() d'un suivi). nom : début
# de chaque message ; restitue : phrase finale d'un objet modifié ; version :
# fin du refus de version de fiche ; sections : fin du refus d'un élément
# hors des sections du rapport figé ; sections_absent (rapport_suivi seul) : fin du
# refus d'une racine absente ; mentions : incise du refus de l'état de
# départ ; modifie : constat d'un objet modifié ; produit : version de tablexp de
# l'objet, début. Textes du moteur marqués UTF-8, caractères non ASCII en
# échappement (incident de 977a21a) ; textes de l'export à viser par actuary.
#
# VOIE_TABLE_IMPORTEE : voie restante quand la construction suivie n'est pas lue
# (ADR 0029, point 2.6), fin des refus de version, de représentation et de forme.
VOIE_TABLE_IMPORTEE <- texte_moteur(paste(
  "la table se suit alors en objet table_reference() de statut \u00ab importee \u00bb, sous l'origine",
  "\u00ab reference \u00bb, en d\u00e9clarant la marge et la p\u00e9riode de construction. Sont alors perdus : les",
  "segments autres que le sexe, les \u00e9tats des \u00e2ges, la table avant marge, la structure de la construction,",
  "le nombre de d\u00e9c\u00e8s observ\u00e9s pendant la construction et",
  "le contr\u00f4le du recouvrement par l'empreinte des donn\u00e9es ; ne sont plus contr\u00f4l\u00e9es : la convention",
  "d'\u00e2ge, l'unit\u00e9 d'observation, la pond\u00e9ration, la transition et l'int\u00e9grit\u00e9."))
LIVRABLES_CONTROLE <- texte_moteur(list(
  rapport = c(
    nom = "Rapport fig\u00e9",
    restitue = "Le rapport ne restitue un objet que tel que construire_table() l'a rendu.",
    version = "le rapport d'un objet d'une autre version s'\u00e9crit avec le code qui l'a construit.",
    sections = paste(
      "non pr\u00e9vu par les sections de ce rapport ; un objet de cette version de fiche n'en porte pas, et le",
      "rapport n'omet aucun \u00e9l\u00e9ment en silence."),
    mentions = "qui choisit les mentions du rapport",
    modifie = "objet modifi\u00e9 apr\u00e8s sa construction",
    produit = "objet construit par"),
  export = c(
    nom = "Export de la table finale",
    restitue = "L'export n'\u00e9crit un objet que tel que construire_table() l'a rendu.",
    version = "l'export d'un objet d'une autre version s'\u00e9crit avec le code qui l'a construit.",
    sections = paste(
      "non pr\u00e9vu par les sections du rapport fig\u00e9, dont cet export partage le contr\u00f4le",
      "d'int\u00e9grit\u00e9 ; un objet de cette version de fiche n'en porte pas."),
    mentions = "qui choisit les mentions de l'export",
    modifie = "objet modifi\u00e9 apr\u00e8s sa construction",
    produit = "objet construit par"),
  # Table suivie (suivre_experience() ; ADR 0029, points 2.4 et 2.6 ; #658) :
  # ni sections, ni mentions, contrôles que le suivi n'appelle pas.
  table_suivie = c(
    nom = "Suivi d'exp\u00e9rience, table suivie",
    restitue = "Le suivi ne lit un objet que tel que construire_table() l'a rendu.",
    version = VOIE_TABLE_IMPORTEE,
    modifie = "objet modifi\u00e9 apr\u00e8s sa construction",
    produit = "objet construit par"),
  # Rapport figé du suivi (ecrire_rapport() d'un objet `suivi` ; ADR 0029, seconde
  # annotation, (aa) et (ag) ; #661) : textes de regulatory et d'actuary.
  rapport_suivi = c(
    nom = "Rapport fig\u00e9 du suivi d'exp\u00e9rience",
    restitue = "Le rapport ne restitue un objet que tel que suivre_experience() l'a rendu.",
    version = "le rapport d'un objet d'une autre version s'\u00e9crit avec le code qui l'a produit.",
    sections = paste(
      "non pr\u00e9vu par les sections de ce rapport ; un objet de cette version de fiche de suivi n'en porte",
      "pas, et le rapport n'omet aucun \u00e9l\u00e9ment en silence."),
    sections_absent = paste(
      "absent de l'objet ; un objet de cette version de fiche de suivi le porte, et le rapport ne passe",
      "aucune absence sous silence."),
    mentions = "qui choisit les mentions du rapport",
    modifie = "objet modifi\u00e9 apr\u00e8s sa production",
    produit = "objet produit par")))

# Classes d'objet contrôlées (controler_classe_version() ; ADR 0029, seconde
# annotation, (aa) ; #661), table fermée : champ_version, champ de la fiche qui
# porte sa version ; origine, incise qui dit d'où vient un tel objet.
CLASSES_CONTROLEES <- texte_moteur(list(
  construction = c(
    champ_version = "version_fiche",
    origine = " (objet rendu par construire_table(), ou \u00e9l\u00e9ment construction du r\u00e9sultat de rejouer_fiche())."),
  suivi = c(
    champ_version = "version_fiche_suivi",
    origine = " (objet rendu par suivre_experience(), ou \u00e9l\u00e9ment suivi du r\u00e9sultat de rejouer_fiche()).")))

# Lignes conservées rapprochées du périmètre de l'empreinte (#294 ; ADR 0012,
# seconde annotation du 16/11/2026, (b), « exception ancrée » ; décision du
# mainteneur du 17/11/2026, M522) : lignes_conservees est hors de l'empreinte du
# résultat (M71) et hors de la forme canonique (M499 (a) : classe tbl_df et
# attributs quelconques admis) ; le rapport en restitue pourtant le type, les
# dimensions et les noms de colonnes. Quatre écarts à ce que le périmètre de
# l'empreinte établit sont refusés objet_modifie, chemin cité, dans l'ordre (4)
# d'abord, puis (1), (2), (3) :
# (1) la valeur n'est pas un data.frame (liste portant la classe) ; (2) son
# nombre de lignes diffère de la longueur de numeros_conserves, ou n'est pas
# lisible (row.names compacts de la forme c(NA, NA) : NA) ; (3) une colonne
# déclarée par fiche/roles manque à ses noms ; (4) elle est absente de l'objet
# alors que numeros_conserves, qui est dans le périmètre, établit des lignes
# conservées (M522 : une absence que l'empreinte ne peut pas établir est un
# objet modifié, non une mention « absent de l'objet »). Un segment absent
# (refus 4) se distingue d'un élément présent de valeur NULL (refus 1).
# numeros_conserves et fiche/roles sont dans le périmètre : le contrôle 3 les a
# vérifiés, ce contrôle se place après lui (après le contrôle 5, pour ne pas
# renuméroter les contrôles 4 et 5 cités par l'ADR 0012, les tests et la
# documentation). Rien d'autre n'est exigé de la valeur (ni classe, ni
# attribut, ni type des colonnes, ni valeurs : copie de l'entrée, hors d'une
# authenticité que l'empreinte ne peut pas établir). Une lecture sans dispatch
# (lire_chemin(), a_classe(), attr(), .row_names_info()), la même que celle du
# rendu (structure_seule() de lignes_racines()) : une classe de l'entrée, avec
# ou sans méthode dim(), names() ou length(), ne change ni le contrôle ni le
# rendu et ne lève pas d'erreur R. Une classe d'encodage « bytes » passe le
# contrôle 6 mais est refusée au rendu, type_non_canonique (#128), comme à tout
# chemin (comportement inchangé). Une entrée dont nrow(), les noms de lignes ou
# une colonne comptent un autre nombre de lignes est refusée avant toute étape
# (donnees_mal_formees, controler_lignes_donnees(), #312) : construire_table()
# ne produit plus un objet de cette forme (ni, depuis #319, par une méthode `[`
# de la classe qui ne rend pas les lignes demandées : preparer_donnees() la
# refuse, donnees_mal_formees), et ce contrôle ne lit pas la longueur des
# colonnes. Un chemin numeros_conserves absent ou NULL ou un fiche/roles
# qui n'est pas un vecteur de chaînes n'est pas contrôlé (même règle que le
# contrôle 5). `livrable` : clé de LIVRABLES_CONTROLE, livrable qui appelle le
# contrôle (messages). Rend TRUE.
controler_lignes_conservees <- function(x, livrable = "rapport") {
  nom <- texte_moteur(LIVRABLES_CONTROLE[[livrable]][["nom"]])
  restitue <- texte_moteur(LIVRABLES_CONTROLE[[livrable]][["restitue"]])
  modifie <- texte_moteur(LIVRABLES_CONTROLE[[livrable]][["modifie"]])
  # Copie de l'entrée (hors empreinte) et les deux chemins du périmètre de
  # l'empreinte qui l'ancrent : lignes conservées et colonnes de rôle.
  chemin_lignes <- "etapes/donnees/resultat/lignes_conservees"
  chemin_numeros <- "etapes/donnees/resultat/numeros_conserves"
  chemin_roles <- "fiche/roles"
  lire <- function(chemin) lire_chemin(x, strsplit(chemin, "/", fixed = TRUE)[[1L]])
  n <- lire(chemin_numeros)$valeur
  l <- lire(chemin_lignes)
  if (!l$present) {
    # Absence : refusée si numeros_conserves est présent (M522).
    if (!is.null(n))
      refuser("rapport", "objet_modifie",
              formuler(paste("%s : %s : %s (copie de l'entr\u00e9e, hors de",
                             "l'empreinte du r\u00e9sultat) est absente, alors que %s \u00e9tablit %d ligne(s) conserv\u00e9e(s). %s"),
                       nom, modifie, chemin_lignes, chemin_numeros, longueur_lue(n), restitue),
              list(chemin = chemin_lignes, lu = "absente", attendu = "data.frame"))
    return(invisible(TRUE))
  }
  v <- l$valeur
  if (!a_classe(v, "data.frame") || !is.list(v)) {
    d <- decrire_valeur(v)
    refuser("rapport", "objet_modifie",
            formuler(paste("%s : %s : %s (copie de l'entr\u00e9e, hors de",
                           "l'empreinte du r\u00e9sultat) n'est pas un data.frame (liste de classe data.frame) ; valeur",
                           "lue : %s. %s"),
                     nom, modifie, chemin_lignes, if (is.null(d)) "NULL" else d, restitue),
            list(chemin = chemin_lignes, lu = class(v), attendu = "data.frame"))
  }
  if (!is.null(n)) {
    attendu <- longueur_lue(n)
    lu <- .row_names_info(v, 2L)
    if (is.na(lu) || lu != attendu)
      refuser("rapport", "objet_modifie",
              formuler(paste("%s : %s : %s (copie de l'entr\u00e9e, hors de",
                             "l'empreinte du r\u00e9sultat) compte %d ligne(s) au lieu de %d, longueur de %s. %s"),
                       nom, modifie, chemin_lignes, lu, attendu, chemin_numeros, restitue),
              list(chemin = chemin_lignes, lu = lu, attendu = attendu))
  }
  r <- lire(chemin_roles)$valeur
  if (is.character(r)) {
    colonnes <- unique(as.character(unclass(r)))
    manquantes <- colonnes[!(colonnes %in% attr(v, "names", exact = TRUE))]
    if (length(manquantes))
      refuser("rapport", "objet_modifie",
              formuler(paste("%s : %s : %s (copie de l'entr\u00e9e, hors de",
                             "l'empreinte du r\u00e9sultat) ne porte pas la ou les colonne(s) %s, d\u00e9clar\u00e9e(s) par %s. %s"),
                       nom, modifie, chemin_lignes, liste_guillemets(manquantes), chemin_roles, restitue),
              list(chemin = chemin_lignes, colonnes = manquantes))
  }
  invisible(TRUE)
}

# Empreinte des sources du package (option (iv), M70 ; cinquième annotation
# du 20/10/2026, (c)) : MD5 du texte « <md5><2 espaces>R/<fichier> », une
# ligne par fichier R/*.R, LF ; noms filtrés (`grepl(useBytes = TRUE)`) et
# triés en octets (#131), donc même valeur sous toute locale ; égale à
# `LC_ALL=C md5sum -t R/*.R | md5sum` pour des noms sans `\` ni saut de ligne
# (restriction, M532 (c) : md5sum échappe le nom qui en contient, la commande
# rend alors une autre valeur ; -t : mode texte, sans lui le md5sum de Rtools
# écrit « * » devant les noms, rapporté en #107). `racine` doit être la racine des sources
# de tablexp (DESCRIPTION lisible, Package: tablexp, R/rapport.R présent) ;
# sinon, ou si un fichier de R/ est illisible, NA : rien n'est deviné.
# Fonctions de base seulement, aucune constante d'un autre module (ordre
# alphabétique d'évaluation des fichiers de R/).
empreinte_sources <- function(racine) {
  description <- file.path(racine, "DESCRIPTION")
  paquet <- if (file.exists(description))
    tryCatch(read.dcf(description, fields = "Package")[1L, 1L], error = function(e) NA_character_)
  if (!identical(unname(paquet), "tablexp") || !file.exists(file.path(racine, "R", "rapport.R")))
    return(NA_character_)
  # Filtre et tri en octets (#131) : sous une locale UTF-8, `list.files(pattern =)`
  # écarte en silence un nom qui n'est pas de l'UTF-8 valide ; `useBytes = TRUE`
  # donne sous toute locale la liste que voit `md5sum` sous LC_ALL=C. Le tri
  # radix d'une chaîne native non ASCII lève « Character encoding must be UTF-8,
  # Latin-1 or bytes » dès que le premier élément n'est pas ASCII (fr_FR.UTF-8
  # met un nom accentué en tête) : les noms sont triés marqués « bytes ».
  fichiers <- list.files(file.path(racine, "R"))
  fichiers <- fichiers[grepl("[.]R$", fichiers, useBytes = TRUE)]
  en_octets <- fichiers; Encoding(en_octets) <- "bytes"
  fichiers <- fichiers[order(en_octets, method = "radix")]
  md5 <- unname(tools::md5sum(file.path(racine, "R", fichiers)))
  # Fichier illisible (md5sum rend NA) : sources introuvables, jamais un
  # relevé haché avec « NA » (#67, audit).
  if (anyNA(md5)) return(NA_character_)
  md5_octets(charToRaw(paste0(md5, "  R/", fichiers, "\n", collapse = "")))
}

# Empreinte du code (option (iv), M70) : évaluée une seule fois, par R CMD
# INSTALL, qui exécute le code de premier niveau depuis la racine des sources
# (répertoire courant ; constat de plateforme sous Linux et R 4.3.3, non
# documenté par R, surveillé par le test d'égalité au recalcul de la batterie)
# et range la valeur dans la base de chargement différé : à l'exécution, le
# moteur lit cette chaîne et n'ouvre aucun fichier (E4.4 ; ADR 0011, point
# 8.1). NA si les sources sont introuvables : l'installation n'échoue pas, le
# statut le dit (STATUT_CODE_INTROUVABLE).
EMPREINTE_CODE <- empreinte_sources(".")

# Marque d'un champ ensemble d'entiers en double dans la liste `ordres` de
# canoniser_plan() (paramètre `ordres` de l'étape coherence_regularite, #144 ;
# ADR 0017, point 13.2) : valeurs triées par ordre croissant, au lieu de
# l'ordre d'un catalogue (aucun catalogue de valeurs ne la contient).
TRI_NUMERIQUE <- "tri_numerique"

# Plan canonique (ADR 0011, point 5.1 ; #42 ; quatrième annotation du
# 20/10/2026, #63), à partir d'un plan validé par valider_plan() ; `champs`,
# `parametres` et `ordres` sont CHAMPS_PLAN, PARAMETRES_ETAPES et les vecteurs
# d'ordre des quatre champs ensembles, passés par construire_table() (point 9.3 :
# le module ne lit pas les constantes des autres modules). Champs dans l'ordre
# de `champs` ; transition (depart, arrivee) ; periode (debut, fin) ; étapes
# dans l'ordre reçu (imposé par valider_plan()), paramètres de chaque étape
# dans l'ordre de parametres[[étape]]$parametre restreint aux paramètres
# présents (un paramètre conditionnel, à la recette, colonne `recette` non
# NA, ou à la valeur d'un gouvernant, colonne `selon` non NA, peut manquer :
# sa présence selon la recette est contrôlée après la canonisation, selon la
# valeur d'un gouvernant par valider_plan() ; ADR 0011, annotation du
# 08/11/2026, (b) 3 ; ADR 0017, point 3.2) ; valeurs des champs ensembles
# dans l'ordre de `ordres`, liste nommée par le chemin du champ dans le plan
# (« segmentation », « validite_usage/usage_declare »,
# « etapes/donnees/exclusions », « etapes/brut/estimateurs ») ;
# un élément égal à TRI_NUMERIQUE (« etapes/coherence_regularite/ordres »,
# #144) : valeurs double triées par ordre croissant (un autre type, un NA, une
# valeur non finie, un doublon ou un attribut sont une erreur de
# programmation) ;
# un chemin dont l'étape est absente du plan n'a rien à canoniser ; une valeur
# hors du vecteur d'ordre, un doublon ou un attribut sont une erreur de
# programmation, jamais une valeur retirée en silence ; toute autre valeur
# inchangée. Stockages admis, liste fermée, conversions sans perte : borne de
# période Date à stockage double ou integer -> Date double ; grille des
# inventaires (champ conditionnel `inventaires`, ADR 0016, point 7.1 ; #180),
# Date à stockage double ou integer -> Date double, dates dans l'ordre reçu
# (strictement croissant, imposé par valider_plan()) ; champ conditionnel
# definition_montant (ADR 0027, point 5.2) : éléments dans l'ordre (nature,
# date_mesure, reassurance), valeurs inchangées ; bloc validite_usage
# (E3.8 ; ADR 0023, point 3.3 ; #523) : éléments dans l'ordre
# (date_certification, echeance_validite, usage_declare), dates Date à
# stockage double ou integer, de longueur 0 ou 1 -> Date double ; délai integer ou
# double -> double ; graine admise par forme_graine() (integer ou double
# entier, unique, fini, sans attribut, de valeur absolue au plus
# .Machine$integer.max ; domaine de graine_invalide, #61) -> integer. Un
# autre stockage, une étape absente de `parametres` ou en double, aux noms
# de paramètres en double, hors du catalogue de l'étape ou sans l'un de ses
# paramètres sans condition (ADR 0017, point 3.2), sont une erreur de
# programmation (le plan n'a pas été validé ; un nom en double serait sinon
# réduit en silence à sa première occurrence, #42). Idempotente : un plan
# canonique est rendu identical(). Ce n'est pas un plan résolu (point 5.2 :
# convention demandée inchangée).
canoniser_plan <- function(plan, champs, parametres, ordres) {
  non_canonique <- function(champ)
    stop(sprintf("canoniser_plan() : valeur ou stockage non canonisable pour « %s » (erreur de programmation : plan non validé).",
                 champ), call. = FALSE)
  borne <- function(x, champ) {
    if (!identical(class(x), "Date") || !typeof(x) %in% c("double", "integer")) non_canonique(champ)
    structure(as.double(unclass(x)), class = "Date")
  }
  p <- plan[intersect(champs, names(plan))]
  p[["transition"]] <- p[["transition"]][c("depart", "arrivee")]
  per <- p[["periode"]]
  p[["periode"]] <- list(debut = borne(per[["debut"]], "periode$debut"), fin = borne(per[["fin"]], "periode$fin"))
  delai <- p[["delai_declaration"]]
  if (!typeof(delai) %in% c("double", "integer")) non_canonique("delai_declaration")
  p[["delai_declaration"]] <- as.double(delai)
  if ("inventaires" %in% names(p)) p[["inventaires"]] <- borne(p[["inventaires"]], "inventaires")
  if ("definition_montant" %in% names(p)) {
    dm <- p[["definition_montant"]]
    noms_dm <- c("nature", "date_mesure", "reassurance")
    if (!is.list(dm) || !setequal(names(dm), noms_dm) || length(dm) != 3L) non_canonique("definition_montant")
    p[["definition_montant"]] <- dm[noms_dm]
  }
  if ("validite_usage" %in% names(p)) {
    vu <- p[["validite_usage"]]
    noms_vu <- c("date_certification", "echeance_validite", "usage_declare")
    if (!is.list(vu) || !setequal(names(vu), noms_vu) || length(vu) != 3L) non_canonique("validite_usage")
    vu <- vu[noms_vu]
    for (d in noms_vu[1:2]) {
      if (length(vu[[d]]) > 1L) non_canonique(sprintf("validite_usage$%s", d))
      vu[[d]] <- borne(vu[[d]], sprintf("validite_usage$%s", d))
    }
    p[["validite_usage"]] <- vu
  }
  if ("graine" %in% names(p)) {
    g <- p[["graine"]]
    if (!forme_graine(g)) non_canonique("graine")
    p[["graine"]] <- as.integer(g)
  }
  e <- p[["etapes"]]
  if (anyDuplicated(names(e))) non_canonique("etapes")
  for (n in names(e))
    if (is.null(parametres[[n]]) || anyDuplicated(names(e[[n]])) ||
        !all(names(e[[n]]) %in% parametres[[n]]$parametre) ||
        !all(parametres[[n]]$parametre[is.na(parametres[[n]]$recette) & is.na(parametres[[n]]$selon)] %in%
               names(e[[n]])))
      non_canonique(sprintf("etapes$%s", n))
  p[["etapes"]] <- stats::setNames(lapply(names(e), function(n)
    e[[n]][parametres[[n]]$parametre[parametres[[n]]$parametre %in% names(e[[n]])]]), names(e))
  # Champs ensembles : valeurs dans l'ordre du vecteur d'ordre (contrôle avant
  # de réordonner : o[o %in% x] seul perdrait une valeur inconnue sans le dire).
  ordonner <- function(q, cle, o, chemin) {
    if (!cle[1L] %in% names(q)) return(q)
    if (length(cle) > 1L) {
      q[[cle[1L]]] <- ordonner(q[[cle[1L]]], cle[-1L], o, chemin)
      return(q)
    }
    x <- q[[cle]]
    if (identical(o, TRI_NUMERIQUE)) {
      if (!is.double(x) || !is.null(attributes(x)) || anyNA(x) || !all(is.finite(x)) || anyDuplicated(x))
        non_canonique(chemin)
      q[[cle]] <- x[order(x, method = "radix")]
      return(q)
    }
    if (!is.character(x) || !is.null(attributes(x)) || anyNA(x) || anyDuplicated(x) || !all(x %in% o))
      non_canonique(chemin)
    q[[cle]] <- o[o %in% x]
    q
  }
  for (chemin in names(ordres))
    p <- ordonner(p, strsplit(chemin, "/", fixed = TRUE)[[1L]], ordres[[chemin]], chemin)
  p
}

# Bibliothèque C consignée dans fiche$plateforme$bibliotheque_c (#77) : valeur
# de extSoftVersion()[["iconv"]], que R 4.3.3 construit dans do_eSoftVersion()
# (src/main/platform.c, l. 3592-3610) selon quatre formes, testées dans cet
# ordre : « GNU libiconv X.Y » (ou « Apple or GNU libiconv X.Y » sous macOS)
# si R est lié à GNU libiconv, même sur un système glibc ; « win_iconv »
# sous Windows ; « glibc X.Y » (gnu_get_libc_version(), version de la glibc
# chargée à l'exécution) sous glibc sans libiconv ; « unknown » sinon. Le
# champ n'identifie donc la glibc, d'où vient la libm, que si sa valeur
# commence par « glibc » ; autrement il désigne l'implémentation d'iconv.
# « unknown » est la valeur brute de R, distincte de la mention « non
# relevée » (MENTION_BIBLIOTHEQUE_C_NON_RELEVEE), rendue quand la valeur est
# vide, absente ou non texte : rien n'est deviné.
# `versions` : extSoftVersion(), paramètre pour les tests.
MENTION_BIBLIOTHEQUE_C_NON_RELEVEE <- "non relevée"
bibliotheque_c <- function(versions = extSoftVersion()) {
  v <- if (is.character(versions) && "iconv" %in% names(versions)) versions[["iconv"]] else NA_character_
  texte_moteur(if (length(v) == 1L && !is.na(v) && nzchar(trimws(v))) v else MENTION_BIBLIOTHEQUE_C_NON_RELEVEE)
}

# Fiche de construction en mémoire (ADR 0007, point 6.2 ; A.3) : aucun
# horodatage. `plan` est le plan canonique (canoniser_plan(), ADR 0011,
# point 5.2), qui fait foi : la fiche n'en porte pas de copie au premier
# niveau (point 5.4 ; #22, point 6). Rôles dans l'ordre du catalogue
# (CATALOGUE_ROLES$role), provenance dans l'ordre (fichier, empreinte,
# algorithme) (point 5.3). Rejeu : construire_table(donnees, fiche$roles,
# fiche$plan, fiche$provenance, tables_reference). Le champ hypotheses_brut
# n'existe que si l'étape `brut` est exécutée : un plan sans cette étape garde
# les autres champs. `tables_reference` : valeur du champ de même nom, NULL ou
# liste par clé triée d'éléments formés par element_table_fiche(), rendue par
# controler_tables_reference() (ADR 0015, point 3.1). `cles_table` : clés de la
# table finale (x$table$cles), NULL sans table finale ; lues pour le seul
# drapeau mention_l111_7 de validite_usage (fiche_validite_usage()).
# `zone_fermee` : TRUE si et seulement si la table finale porte une zone
# fermée (x$table$zone_fermee non NULL), évalué par l'orchestration ; lu pour
# le seul drapeau mention_best_estimate_zone_fermee de validite_usage (#541).
# `decalages_age` : valeur du champ de même nom (ADR 0023, point 4.2 ; #524),
# NULL ou liste par nom triée formée par fiche_decalages() (module
# construire_table), toujours présent.
assembler_fiche <- function(roles, plan, recette, etapes, avertissements, empreintes, provenance,
                            tables_reference = NULL, cles_table = NULL, decalages_age = NULL,
                            zone_fermee = FALSE) {
  pd <- etapes[["donnees"]][["parametres"]]
  pe <- etapes[["exposition"]][["parametres"]]
  unite <- pd$unite_observation
  fiche <- list(
    version_fiche = VERSION_FICHE,
    versions = list(tablexp = as.character(utils::packageVersion("tablexp")), R = R.version.string),
    plateforme = list(sysname = Sys.info()[["sysname"]], release = Sys.info()[["release"]],
                      machine = Sys.info()[["machine"]], blas = extSoftVersion()[["BLAS"]],
                      lapack = La_library(), bibliotheque_c = bibliotheque_c()),
    roles = roles[order(match(names(roles), CATALOGUE_ROLES$role))],
    plan = plan,
    validite_usage = fiche_validite_usage(plan[["validite_usage"]], cles_table, zone_fermee),
    transition_code = pd$transition,
    fin_effective = pd$fin_effective,
    unite_observation = unite,
    # Avertissement d'unité : unite_contrat (lignes sans identifiant de tête)
    # ou unite_agregat (agrégats, unité non déterminée ; avis d'actuary du
    # 08/11/2026 sur #169, point 3).
    avertissement_unite = if (any(avertissements$code %in% c("unite_contrat", "unite_agregat")))
      avertissements$message[avertissements$code %in% c("unite_contrat", "unite_agregat")][1L] else NA_character_,
    recette = recette$recette,
    convention = if (is.null(pe)) NULL else pe$convention,
    unite_exposition = if (is.null(pe)) NA_character_ else pe$unite_exposition,
    par_annee = if (is.null(pe)) NA else pe$par_annee,
    exclusions = etapes[["donnees"]][["resultat"]][["exclusions"]],
    # Lignes distinctes exclues (une ligne à deux motifs déclarés n'y compte
    # qu'une fois, `exclusions` la compte sous chaque motif ; #57).
    nombre_lignes_exclues = etapes[["donnees"]][["resultat"]][["nombre_lignes_exclues"]],
    hypothese_censure = if (is.null(pe)) NA_character_ else pe$hypothese_censure,
    graine = if ("graine" %in% names(plan)) plan[["graine"]] else NA_integer_,
    graine_mention = texte_moteur(if ("graine" %in% names(plan)) "graine du plan" else "aucune étape aléatoire"),
    generateur = GENERATEUR,
    provenance = if (is.null(provenance)) NULL else provenance[c("fichier", "empreinte", "algorithme")],
    # k = 1 : mention inchangée ; k >= 2 fichiers (#181, M332) : leur nombre
    # et l'ordre de la couche de lecture, celui des vecteurs de la provenance.
    provenance_mention = if (is.null(provenance)) texte_moteur("aucun fichier (données construites en mémoire)")
                         else if (length(provenance[["fichier"]]) == 1L) texte_moteur("fichier lu par la couche de lecture")
                         else formuler(paste("%d fichiers lus par la couche de lecture, un élément par fichier",
                                             "dans fiche/provenance, dans l'ordre de la lecture"),
                                       length(provenance[["fichier"]])),
    empreintes = empreintes,
    # NULL gardé comme élément de la liste (champ présent, ADR 0015, point 3.1).
    tables_reference = tables_reference,
    decalages_age = decalages_age,
    avertissements = avertissements
  )
  # Hypothèses de la recette (ADR 0016, point 8.1) : recopiées si l'étape
  # exposition en porte, absentes sinon (champ conditionnel).
  if (!is.null(pe[["hypotheses_recette"]])) fiche$hypotheses_recette <- pe[["hypotheses_recette"]]
  pb <- etapes[["brut"]][["parametres"]]
  if (!is.null(pb))
    fiche$hypotheses_brut <- pb[c("estimateurs", "niveau", "exposition_initiale", "tolerance_effectif",
                                  "hypotheses", "statuts",
                                  # Kaplan-Meier retenu seulement (#15, A.9).
                                  intersect(c("ensemble_a_risque", "denominateur_instants"), names(pb)))]
  # Ordre de lecture (#64) : la fiche est construite, puis réordonnée selon la
  # constante unique ORDRE_CHAMPS_FICHE.
  ordonner_fiche(fiche, ORDRE_CHAMPS_FICHE)
}

# Texte du moteur écrit dans fiche$validite_usage pour un champ déclaré vide
# (E3.8 : « un champ vide s'y écrit « non déclaré » »).
MENTION_NON_DECLARE <- "non déclaré"

# Champ fiche$validite_usage (E3.8 ; ADR 0023, point 4.1 ; M885 ; #523) :
# restitution du bloc validite_usage du plan canonique (`vu`, contrôlé par
# valider_plan()), toujours présente, liste de cinq éléments dans cet
# ordre : date_certification et echeance_validite (chaîne unique : la date en
# ISO 8601 par texte_date(), ou MENTION_NON_DECLARE), usage_declare (codes
# déclarés dans l'ordre canonique, ou MENTION_NON_DECLARE), mention_l111_7 et
# mention_best_estimate_zone_fermee (logical unique chacun). Le drapeau
# mention_l111_7 vaut TRUE si et seulement si l'usage déclaré comprend
# la tarification (prédicat usage_comprend_tarification() du module donnees,
# #554) et les clés de la table finale (`cles`, NULL sans table
# finale : FALSE) contiennent « sexe » (E3.8 amendée) ; le drapeau
# mention_best_estimate_zone_fermee (#541 ; ADR 0020, point 11.3 ; B8 (a),
# M965) vaut TRUE si et seulement si l'usage déclaré comprend le best
# estimate (prédicat usage_comprend_best_estimate() du module donnees, seul
# lecteur du code best_estimate) et la table finale porte une zone fermée
# (`zone_fermee`, logical unique évalué par l'orchestration ; FALSE sans table
# finale). Les deux drapeaux sont évalués ici, une fois : le rapport figé et
# l'application les lisent, sans rien évaluer (ADR 0012, annotation du
# 10/12/2026, (d)). Rien n'est calculé ni déduit des dates (ni échéance tirée
# d'une durée, ni comparaison à la date du jour).
fiche_validite_usage <- function(vu, cles, zone_fermee = FALSE) {
  non_declare <- texte_moteur(MENTION_NON_DECLARE)
  date_fiche <- function(d) if (length(d)) texte_date(unclass(d)) else non_declare
  usage <- vu[["usage_declare"]]
  list(date_certification = date_fiche(vu[["date_certification"]]),
       echeance_validite = date_fiche(vu[["echeance_validite"]]),
       usage_declare = if (length(usage)) usage else non_declare,
       # Point unique d'évaluation du drapeau (E3.8 ; ADR 0023, point 4.1) : il
       # ne lit que la présence du nom « sexe » parmi les clés de x$table
       # (`cles`), jamais les valeurs de la table ni les segments ; une table
       # unique, dont « sexe » n'est pas une clé, donne FALSE.
       mention_l111_7 = usage_comprend_tarification(usage) && "sexe" %in% cles,
       mention_best_estimate_zone_fermee = usage_comprend_best_estimate(usage) && isTRUE(zone_fermee))
}

# Réordonne `fiche` selon `ordre`, intersecté avec les champs présents
# (hypotheses_brut reste absent sans l'étape `brut`). Un champ présent hors de
# `ordre` est une erreur de programmation, jamais retiré en silence (#64).
ordonner_fiche <- function(fiche, ordre) {
  hors_ordre <- setdiff(names(fiche), ordre)
  if (length(hors_ordre))
    stop(sprintf("ordonner_fiche() : champ(s) de la fiche absent(s) de l'ordre des champs : %s",
                 paste(hors_ordre, collapse = ", ")), call. = FALSE)
  fiche[intersect(ordre, names(fiche))]
}

# Ordre des champs de la fiche (#64 ; avis d'actuary du 20/10/2026, étape
# (1)), en huit blocs :
# identification ; données (rôles, provenance, empreintes) ; plan ; paramètres
# retenus, dans l'ordre du calcul ; exclusions ; hypothèses ; aléa ;
# avertissements en dernier. Source unique de l'ordre du corps de la fiche
# écrite (ecrire_fiche()) ; BLOCS_LECTURE_FICHE en est une partition, comme
# le couple CHAMPS_FICHE_EXPORT, CHAMPS_FICHE_HORS_EXPORT (export de la table
# finale, ADR 0025, point 5.6 ; #437).
ORDRE_CHAMPS_FICHE <- c(
  "version_fiche", "versions", "plateforme",
  "roles", "provenance", "provenance_mention", "empreintes", "tables_reference", "decalages_age",
  "plan", "validite_usage",
  "transition_code", "fin_effective", "unite_observation", "recette", "convention", "unite_exposition", "par_annee",
  "exclusions", "nombre_lignes_exclues",
  "avertissement_unite", "hypothese_censure", "hypotheses_recette", "hypotheses_brut",
  "graine", "graine_mention", "generateur",
  "avertissements")

# Informations d'exécution, hors de toute comparaison (ADR 0007, point 6.1).
informations_execution <- function(debut) {
  list(debut = debut, duree_secondes = as.numeric(difftime(Sys.time(), debut, units = "secs")),
       session = list(R = R.version.string, plateforme = R.version$platform,
                      systeme = utils::osVersion, locale = Sys.getlocale(),
                      paquets_attaches = .packages()))
}

# Forme produite d'execution par informations_execution() (#301, N1 ; ADR 0012,
# seconde annotation du 16/11/2026, (e) ; M520) : une ligne par champ feuille,
# dans l'ordre de production, chemin sous execution (segments joints par /) et
# classe (class(), éléments joints par /) ; un champ de plusieurs classes
# possibles a une ligne par classe. Elle décrit, elle n'exige pas : elle
# n'ouvre aucun refus, et un execution d'une autre forme reste admis s'il est
# canonique. Le contrôle 5 n'en lit que l'exception de classe : le champ
# déclaré POSIXct/POSIXt (debut), admis en POSIXct nu
# (controler_forme_hors_resultat()). L'exception est unique (execution/debut ;
# ADR 0012, seconde annotation, (a) 3) : une ligne POSIXct ajoutée ici
# l'élargirait de fait, ce que l'ADR n'admet pas sans annotation ; admettre un
# autre champ en POSIXct (ou un POSIXct imbriqué) demande une annotation de
# l'ADR 0012 ((a) 3) et la reprise du test N1 (#301), comme toute exigence de
# forme sur execution le demanderait ((b)).
# session/systeme : utils::osVersion, « a
# character string (or possibly NULL on bizarre platforms) » (aide de R 4.3.3,
# ?sessionInfo). Liée à informations_execution(Sys.time()) par un test.
FORME_EXECUTION <- data.frame(
  champ = c("debut", "duree_secondes", "session/R", "session/plateforme", "session/systeme", "session/systeme",
            "session/locale", "session/paquets_attaches"),
  classe = c("POSIXct/POSIXt", "numeric", "character", "character", "character", "NULL", "character", "character"),
  stringsAsFactors = FALSE)

# --- Sérialisation du plan et de la fiche (ADR 0011, points 6, 8, 9 et 10, troisième annotation ; #50) ---
#
# Texte ↔ objet, sans fichier (E4.4) : les écrivains rendent des octets (raw)
# UTF-8, LF, LF final, sans CR ni marque d'ordre des octets ; les lecteurs
# reçoivent des octets ; l'appelant écrit et lit le fichier (writeBin,
# readBin ; point 8). Première ligne « tablexp plan 1 » ou « tablexp fiche
# 1 » (version de la grammaire, portée par le texte seul, jamais par un champ
# de l'objet : point 10) ; puis des lignes d'en-tête « # <clé> : <valeur> »,
# hors aller-retour (le lecteur les ignore) ; puis le corps, une ligne par
# feuille, chemin<TAB>type<TAB>longueur<TAB>valeur_1<TAB>…<TAB>valeur_n
# (forme de ligne de l'ADR 0009, point 2.3), dans l'ordre de l'objet
# (parcours en profondeur), jamais trié. Chaque conteneur déclare son effectif
# (troisième annotation, (d)), si bien qu'un texte coupé à une frontière de
# ligne est toujours refusé :
#   - liste nommée (attribut names présent, même de longueur 0) : ligne
#     chemin/@noms (character, les noms dans l'ordre), puis ses éléments ;
#   - liste sans attribut names : ligne chemin/@longueur (integer, 1 valeur,
#     n), puis exactement ses éléments chemin/[1] à chemin/[n] ;
#   - data.frame : chemin/@colonnes (character), chemin/@lignes (integer),
#     puis ses colonnes ; noms de lignes automatiques seulement ;
#   - vecteur atomique nommé : chemin/@noms, puis la ligne chemin ; de
#     longueur 0, refusé à l'écriture (texte coupé après @noms relu sinon comme
#     une liste nommée vide) ;
#   - NULL : chemin<TAB>NULL<TAB>0.
# Segment de chemin d'un élément : son nom, ou [i] (rang) si le nom est
# absent, vide, NA, en double, ou s'il contient / , une tabulation ou une fin
# de ligne, ou commence par @, # ou [ ; les noms eux-mêmes sont portés par la
# ligne @noms, si bien que tout nom fait l'aller-retour. Profondeur d'une
# ligne : nombre de segments de son chemin, sans le dernier s'il commence par
# @ (racine : 0) ; au plus PROFONDEUR_MAX_TEXTE, contrôlée à l'écriture avant
# toute récursion plus profonde et à la lecture avant la reconstruction
# (troisième annotation, (g)). Types : double, integer, logical, character,
# Date, NULL ; valeurs écrites par ecrire_valeurs() en forme « texte »
# (doubles en %.17g ; point 3). Une Date à stockage integer s'écrit comme la
# même Date en double (mêmes octets) et se relit en double (troisième
# annotation, (c)). Facteur : refusé à l'écriture, type inconnu à la lecture
# (le texte de la grammaire 1 n'en porte pas les niveaux ; (a)).
#
# Lecture stricte, sans évaluation (point 6.2) : ni parse(), ni eval(), ni
# source(), ni dget() ; découpage sur LF puis sur la tabulation, conversions
# par as.numeric(), as.integer(), as.Date() sur la forme ISO contrôlée,
# désechappement des chaînes. Un double est tout décimal que as.numeric() lit
# en un double fini, ou l'un des jetons NA, NaN, Inf, -Inf ; la valeur retenue
# est le double lu (point 6.3, Q3 « lecteur de forme ») ; un décimal dont la
# mantisse porte un chiffre non nul et relu 0 est refusé (sous-dépassement,
# M66, troisième annotation, (b)) ; les autres types exigent leur écriture
# canonique. Refus nommés (module rapport), avec le numéro de la ligne fautive
# dans details$ligne et le chemin écrit sur cette ligne dans details$chemin
# (#306 ; NA pour un refus antérieur au découpage en champs, une ligne « # »
# ou à premier champ vide, et en fin de texte : voir lire_texte()).
# lire_plan() ne valide pas le plan (point 9.2) : valider_plan() par
# l'appelant, ou construire_table() ; lire_fiche() ne contrôle pas
# version_fiche (troisième annotation, (i)).

PREMIERE_LIGNE_PLAN <- "tablexp plan 1"
PREMIERE_LIGNE_FICHE <- "tablexp fiche 1"
TYPES_TEXTE <- c("double", "integer", "logical", "character", "Date", "NULL")
PROFONDEUR_MAX_TEXTE <- 32L

# Conventions rappelées au relecteur, en tête du texte (hors aller-retour ;
# troisième annotation, (h)) ; texte du moteur marqué UTF-8 (#50). Doubles :
# la relecture au bit près est un constat de mesure sous glibc (ADR 0011,
# point 3.2) et sous Windows (R 4.3.3 ucrt ; #120), garantie nulle part.
CONVENTIONS_TEXTE <- texte_moteur(c(
  grammaire = paste(
    "une ligne par feuille : chemin<TAB>type<TAB>longueur<TAB>valeurs ; chemins joints par / ; [i] pour un élément",
    "sans nom ou dont le nom ne peut être un segment (nom porté par @noms) ; liste nommée : chemin/@noms puis ses",
    "éléments ; liste sans noms : chemin/@longueur puis [1] à [n] ; vecteur nommé : chemin/@noms puis la ligne",
    "chemin ; data.frame : chemin/@colonnes et chemin/@lignes puis ses colonnes ; NULL : chemin NULL 0 ;",
    sprintf("profondeur au plus %d", PROFONDEUR_MAX_TEXTE)),
  doubles = paste(
    "le double relu fait foi ; 17 chiffres significatifs (forme %.17g de la norme C), arrondi au plus proche,",
    "égalité vers le chiffre pair, calculé par tablexp sans la bibliothèque C ; relecture au bit près constatée",
    "sous glibc et sous Windows (R 4.3.3 ucrt), non garantie ailleurs ; à l'import, toute écriture décimale est",
    "admise (0.95 comme 0.94999999999999996) ; refusés : décimal non fini, décimal non nul relu 0 ; jetons NA, NaN, Inf, -Inf"),
  dates = "ISO 8601, AAAA-MM-JJ, année sur quatre chiffres, domaine [0001-01-01, 9999-12-31]",
  "chaînes" = "UTF-8 entre guillemets droits, échappements \\\\ \\n \\r \\t \\\" ; NA sans guillemets, distinct de \"NA\"",
  "délais" = "en jours",
  codage = "UTF-8, fins de ligne LF"))

# Blocs de lecture de la fiche (E3.7 ; troisième annotation, (h)) : ce qui a
# été calculé, avec quelles hypothèses, de quoi rejouer ; chaque champ de la
# fiche dans un seul bloc (partition contrôlée par les tests), dans l'ordre
# des champs de chaque bloc, qui suit ORDRE_CHAMPS_FICHE (#64). Affectation validée par actuary le 20/10/2026
# (ADR 0011, point 6.5) ; nombre_lignes_exclues à côté d'exclusions, dans les
# hypothèses (avis d'actuary, M69 ; #57). Noms des blocs marqués UTF-8 (#50).
BLOCS_LECTURE_FICHE <- texte_moteur(list(
  "calculé" = c("plan", "validite_usage", "transition_code", "fin_effective", "unite_observation", "recette", "convention",
               "unite_exposition", "par_annee"),
  "hypothèses" = c("exclusions", "nombre_lignes_exclues", "avertissement_unite", "hypothese_censure",
                  "hypotheses_recette", "hypotheses_brut", "avertissements"),
  rejeu = c("version_fiche", "versions", "plateforme", "roles", "provenance", "provenance_mention", "empreintes",
            "tables_reference", "decalages_age", "graine", "graine_mention", "generateur")))
# Même rôle pour une fiche de suivi (ADR 0029, seconde annotation, (y) et (ag) ;
# #661) : partition d'ORDRE_CHAMPS_FICHE_SUIVI, affectation d'actuary ; la table
# suivie y est l'objet du calcul (tables_reference, construction_suivie).
BLOCS_LECTURE_FICHE_SUIVI <- texte_moteur(list(
  "calculé" = c("plan", "declarations", "tables_reference", "construction_suivie", "transition_code", "fin_effective",
               "unite_observation", "recette", "convention", "unite_exposition", "par_annee"),
  "hypothèses" = c("exclusions", "nombre_lignes_exclues", "avertissement_unite", "hypothese_censure",
                  "hypotheses_recette", "avertissements"),
  rejeu = c("version_fiche_suivi", "versions", "plateforme", "roles", "provenance", "provenance_mention", "empreintes",
            "graine", "graine_mention", "generateur")))

joindre_chemin <- function(chemin, segment) if (nzchar(chemin)) paste0(chemin, "/", segment) else segment

# Segments de chemin des éléments de noms `noms` (NULL : aucun nom), de
# longueur `n` (règle ci-dessus ; même règle à l'écriture et à la lecture).
segments_texte <- function(noms, n) {
  if (is.null(noms)) return(sprintf("[%d]", seq_len(n)))
  ok <- !is.na(noms) & nzchar(noms) & validUTF8(noms) &
    !grepl("[/\t\n\r]", noms, useBytes = TRUE) & !grepl("^[@#[]", noms, useBytes = TRUE)
  ok <- ok & !noms %in% noms[ok][duplicated(noms[ok])]
  ifelse(ok, noms, sprintf("[%d]", seq_along(noms)))
}

# Octets du texte de l'objet `x` (liste), de première ligne `premiere`, avec
# les lignes d'en-tête `entete` (vecteur de chaînes nommé clé -> valeur) ;
# valeurs écrites en forme `forme` : « texte » (plan, fiche), « empreinte »
# (empreinte du résultat, empreinte_resultat()). `canonique` (FALSE : écriture
# du plan et de la fiche) : contrôle de la forme canonique d'un sous-arbre que
# l'empreinte du résultat n'écrit pas (controler_forme_hors_resultat(), #141,
# M493) ; mêmes règles, un seul écrivain, mais le refus est de motif
# type_non_canonique (rôle : le chemin, details$role) et un data.frame n'est pas
# admis (liste classée : refusé par la branche des listes, comme toute classe).
# `valeurs` (TRUE : écriture ordinaire) : FALSE, forme seule, pour un sous-arbre
# dont aucune valeur n'est rendue (execution ; M499 (b)) : le parcours est le
# même et noeud() et atome() refusent les mêmes formes (profondeur, classe,
# attribut, type, facteur, Date à stockage ou attribut non admis, vecteur nommé
# de longueur 0, forme du data.frame, objet non atomique, racine qui n'est pas
# une liste) ; en revanche aucune valeur ni aucun nom n'est écrit (ajouter()
# sort avant d'évaluer les octets, noms_ligne() est sauté), donc ne sont
# contrôlés ni le codage des chaînes et des noms (bytes, non UTF-8, non ASCII
# sans codage déclaré), ni le domaine des valeurs de ecrire_valeurs() : une
# Date hors domaine, infinie ou non entière est admise (motifs
# date_hors_domaine et date_non_entiere), refusée sous fiche/* ; rien n'est
# ajouté au texte. Lecture sans dispatch (#313 ; R/outils.R) : noms par
# attr(v, "names", exact = TRUE), éléments par .subset2(), longueur par
# longueur_lue(), lignes d'un data.frame par .row_names_info(v, 2L) ; une
# méthode de la session (names, length, dim, [[) sur une classe d'une valeur
# (data.frame, Date, facteur) ne change pas le texte.
texte_objet <- function(x, premiere, entete, forme = "texte", canonique = FALSE, valeurs = TRUE) {
  tab <- as.raw(0x09); lf <- as.raw(0x0a)
  impossible <- function(chemin, message)
    if (canonique)
      refuser("rapport", "type_non_canonique",
              formuler("Rôle « %s » : %s.", if (nzchar(chemin)) neutraliser_citation(chemin) else "(racine)", message),
              list(role = chemin))
    else
      refuser("rapport", "serialisation_impossible",
              formuler("Écriture du texte, « %s » : %s.", if (nzchar(chemin)) neutraliser_citation(chemin) else "(racine)",
                       message),
              list(chemin = chemin))
  morceaux <- list()
  ajouter <- function(chemin, type, n, octets) {
    if (!valeurs) return(invisible())
    tete <- c(charToRaw(enc2utf8(chemin)), tab, charToRaw(type), tab, charToRaw(sprintf("%d", n)))
    if (length(octets)) {
      octets[octets == lf] <- tab
      octets[length(octets)] <- lf
      morceaux[[length(morceaux) + 1L]] <<- c(tete, tab, octets)
    } else morceaux[[length(morceaux) + 1L]] <<- c(tete, lf)
  }
  # Ligne @noms (attribut names présent) ; liste sans noms : ligne @longueur.
  noms_ligne <- function(v, chemin) {
    if (!valeurs) return(invisible())
    n <- attr(v, "names", exact = TRUE)
    if (is.null(n)) ajouter(joindre_chemin(chemin, "@longueur"), "integer", 1L, octets_lignes(sprintf("%d", longueur_lue(v))))
    else ajouter(joindre_chemin(chemin, "@noms"), "character", length(n),
                 octets_chaines(n, joindre_chemin(chemin, "@noms")))
  }
  profonde <- function(chemin, profondeur)
    if (profondeur > PROFONDEUR_MAX_TEXTE)
      impossible(chemin, formuler("profondeur %d au-delà de %d", profondeur, PROFONDEUR_MAX_TEXTE))
  atome <- function(v, chemin, profondeur) {
    profonde(chemin, profondeur)
    a <- names(attributes(v))
    # Classes lues par a_classe() (R/outils.R, #128) : is.factor() et
    # is.data.frame() lèvent une erreur R sur une classe d'encodage « bytes » ;
    # la valeur est alors refusée comme toute classe sans écriture
    # (serialisation_impossible), la classe citée sous le repère.
    if (a_classe(v, "factor")) {
      # Facteur : refusé dans le texte (grammaire 1, niveaux non écrits ;
      # troisième annotation, (a)) ; admis dans le texte empreinté (aucune
      # relecture), type factor et libellés en chaînes, comme dans l'empreinte
      # des données (point 2.3) : le moteur recopie dans l'objet le type d'une
      # colonne de rôle catégorie reçue en facteur (#67, M71, Q2 : niveaux sans
      # effet, condition de validité testée).
      if (forme != "empreinte") impossible(chemin, formuler("facteur, sans écriture de ses niveaux dans le texte de la grammaire 1"))
      if (!(identical(class(v), "factor") || identical(class(v), c("ordered", "factor"))) ||
          !all(a %in% c("names", "levels", "class")))
        impossible(chemin, formuler("facteur de classe %s ou d'attribut(s) %s",
                                    paste(neutraliser_citation(class(v)), collapse = "/"),
                                    paste(neutraliser_citation(a), collapse = ", ")))
    } else if (identical(class(v), "Date")) {
      # Date à stockage double ou integer seulement (sinon : erreur R brute, ou
      # écriture relue d'un autre type ; #50).
      if (!typeof(v) %in% c("double", "integer"))
        impossible(chemin, formuler("Date à stockage %s (double ou integer attendu)", typeof(v)))
      if (!all(a %in% c("names", "class")))
        impossible(chemin, formuler("attribut(s) %s", paste(neutraliser_citation(a), collapse = ", ")))
    } else if (is.object(v) || !typeof(v) %in% c("double", "integer", "logical", "character") ||
               !all(a %in% "names")) {
      impossible(chemin, formuler("valeur de type %s, de classe %s ou d'attribut(s) %s, sans écriture dans le texte",
                                  typeof(v), paste(neutraliser_citation(class(v)), collapse = "/"),
                                  paste(neutraliser_citation(a), collapse = ", ")))
    }
    # Vecteur atomique nommé de longueur 0 : refusé (décision de la session
    # principale, revue finale de #50) ; écrit chemin/@noms character 0 puis
    # chemin, son texte coupé après la ligne @noms se relirait comme une liste
    # nommée vide (préfixe accepté, contraire à la troisième annotation, (d)).
    nommee <- !is.null(attr(v, "names", exact = TRUE))
    if (nommee && !longueur_lue(v))
      impossible(chemin, formuler("vecteur atomique nommé de longueur 0, sans écriture distincte d'une liste nommée vide"))
    if (nommee) noms_ligne(v, chemin)
    if (!valeurs) return(invisible())
    cc <- ecrire_valeurs(v, forme, chemin)
    ajouter(chemin, cc$type, longueur_lue(v), cc$octets)
  }
  noeud <- function(v, chemin, profondeur) {
    profonde(chemin, profondeur)
    if (is.null(v)) return(ajouter(chemin, "NULL", 0L, raw(0)))
    if (!canonique && a_classe(v, "data.frame")) {
      a <- names(attributes(v))
      if (!identical(class(v), "data.frame") || !all(a %in% c("names", "class", "row.names")))
        impossible(chemin, formuler("data.frame de classe %s ou d'attribut(s) %s",
                                    paste(neutraliser_citation(class(v)), collapse = "/"),
                                    paste(neutraliser_citation(a), collapse = ", ")))
      nl <- .row_names_info(v, 2L)
      if (!identical(attr(v, "row.names"), seq_len(nl)))
        impossible(chemin, formuler("data.frame aux noms de lignes non automatiques"))
      nc <- longueur_lue(v)
      ajouter(joindre_chemin(chemin, "@colonnes"), "character", nc,
              octets_chaines(attr(v, "names", exact = TRUE), joindre_chemin(chemin, "@colonnes")))
      ajouter(joindre_chemin(chemin, "@lignes"), "integer", 1L, octets_lignes(sprintf("%d", nl)))
      s <- segments_texte(enc2utf8(attr(v, "names", exact = TRUE)), nc)
      for (i in seq_len(nc)) {
        colonne <- .subset2(v, i)
        if (is.null(colonne) || !is.atomic(colonne)) impossible(joindre_chemin(chemin, s[i]), formuler("colonne non atomique"))
        atome(colonne, joindre_chemin(chemin, s[i]), profondeur + 1L)
      }
      return(invisible())
    }
    if (is.list(v)) {
      a <- names(attributes(v))
      if (is.object(v) || !all(a %in% "names"))
        impossible(chemin, formuler("liste de classe %s ou d'attribut(s) %s",
                                    paste(neutraliser_citation(class(v)), collapse = "/"),
                                    paste(neutraliser_citation(a), collapse = ", ")))
      noms_ligne(v, chemin)
      n <- attr(v, "names", exact = TRUE)
      s <- segments_texte(if (is.null(n)) NULL else enc2utf8(n), longueur_lue(v))
      for (i in seq_len(longueur_lue(v))) noeud(.subset2(v, i), joindre_chemin(chemin, s[i]), profondeur + 1L)
      return(invisible())
    }
    if (!is.atomic(v)) impossible(chemin, formuler("objet de type %s, sans écriture dans le texte", typeof(v)))
    atome(v, chemin, profondeur)
  }
  if (!is.list(x) || a_classe(x, "data.frame")) impossible("", formuler("l'objet écrit doit être une liste"))
  noeud(x, "", 0L)
  propre <- function(t) gsub("[\001-\037\177]", " ", enc2utf8(t), useBytes = TRUE)
  tete <- c(premiere, if (length(entete)) sprintf("# %s : %s", propre(names(entete)), propre(entete)))
  c(unlist(lapply(tete, function(l) c(charToRaw(l), lf)), use.names = FALSE),
    unlist(morceaux, use.names = FALSE))
}

# Valeurs d'une ligne lue, de type `type`, textes `s` (UTF-8) ; `refus(motif,
# message)` lève le refus de la ligne. Rend le vecteur, sans noms.
valeurs_texte <- function(type, s, refus) {
  invalide <- function(quoi, i, motif = "texte_valeur_invalide")
    refus(motif, formuler("%s (valeur %d : %s)", quoi, i[1L], neutraliser_citation(s[i[1L]])))
  switch(type,
    character = {
      na <- s == "NA"
      bien <- grepl('^"(?:[^"\\\\]|\\\\[\\\\nrt"])*+"$', s, perl = TRUE, useBytes = TRUE)
      if (any(!na & !bien))
        invalide(formuler("chaîne sans guillemets droits, guillemet nu ou échappement inconnu"), which(!na & !bien))
      y <- sub('^"(.*)"$', "\\1", s[!na], perl = TRUE, useBytes = TRUE)
      # Désechappement : les paires \\ d'abord, vers l'octet 0xFF (absent de
      # tout texte UTF-8 valide), puis \n, \r, \t, \", puis 0xFF vers \.
      ff <- rawToChar(as.raw(0xff))
      y <- gsub("\\\\", ff, y, fixed = TRUE, useBytes = TRUE)
      for (r in list(c("\\n", "\n"), c("\\r", "\r"), c("\\t", "\t"), c("\\\"", "\"")))
        y <- gsub(r[1L], r[2L], y, fixed = TRUE, useBytes = TRUE)
      y <- gsub(ff, "\\", y, fixed = TRUE, useBytes = TRUE)
      Encoding(y) <- "UTF-8"
      v <- rep(NA_character_, length(s))
      v[!na] <- y
      v
    },
    double = {
      jeton <- s %in% c("NA", "NaN", "Inf", "-Inf")
      decimal <- grepl("^[-+]?([0-9]+[.]?[0-9]*|[.][0-9]+)([eE][-+]?[0-9]+)?$", s)
      v <- suppressWarnings(as.numeric(ifelse(jeton | decimal, s, NA_character_)))
      v[s == "NA"] <- NA_real_
      faux <- !jeton & (!decimal | !is.finite(v))
      if (any(faux)) invalide(formuler("double illisible (ni décimal lu en un double fini, ni NA, NaN, Inf, -Inf)"), which(faux))
      # Sous-dépassement (M66) : mantisse non nulle relue 0 (-0 compris).
      sous <- decimal & grepl("[1-9]", sub("[eE].*$", "", s)) & v == 0
      if (any(sous))
        invalide(formuler("décimal non nul relu 0 (sous-dépassement des doubles)"), which(sous), "texte_double_sous_depassement")
      v
    },
    integer = {
      v <- suppressWarnings(as.integer(ifelse(grepl("^(0|-?[1-9][0-9]*)$", s), s, NA_character_)))
      faux <- s != "NA" & is.na(v)
      if (any(faux)) invalide(formuler("entier non canonique ou hors de l'étendue des integer"), which(faux))
      v
    },
    logical = {
      v <- c("TRUE" = TRUE, "FALSE" = FALSE, "NA" = NA)[s]
      if (anyNA(names(v))) invalide(formuler("logique autre que TRUE, FALSE ou NA"), which(is.na(names(v))))
      unname(v)
    },
    Date = {
      jeton <- s %in% c("NA", "NaN")
      forme <- grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", s)
      u <- as.double(unclass(as.Date(ifelse(forme, s, NA_character_), format = "%Y-%m-%d")))
      faux <- !jeton & (!forme | is.na(u) | dates_hors_domaine(u))
      if (!any(faux) && any(!jeton)) faux[!jeton] <- texte_date(u[!jeton]) != s[!jeton]
      if (any(faux)) invalide(formuler("date hors de la forme AAAA-MM-JJ, inexistante ou hors du domaine [0001-01-01, 9999-12-31]"),
                              which(faux))
      u[s == "NaN"] <- NaN
      structure(u, class = "Date")
    },
    stop(sprintf("valeurs_texte() : type « %s » non prévu (erreur de programmation).", type), call. = FALSE))
}

# Objet (liste) relu des octets `octets` de première ligne attendue
# `premiere` ; `nature` (« plan », « fiche ») pour les messages.
lire_texte <- function(octets, premiere, nature) {
  # Message marqué UTF-8 sous toute locale (#94), formé par formuler() (#127).
  # Toute valeur reçue citée dans un message (classe, première ligne, type,
  # longueur, chemin, colonne, valeur) passe par neutraliser_citation()
  # (R/outils.R, #94) ; la classe, le chemin ou la colonne bruts sont dans
  # `details`. Tout refus porte `details$chemin` (character(1), #306) : le
  # premier champ brut de la ligne refusée ; NA quand le refus précède le
  # découpage, quand la ligne commence par « # » ou a un premier champ vide, et
  # en fin de texte (`details$attendu` y porte le chemin attendu).
  refus <- function(motif, message, ligne = NA_integer_, details = list(), chemin = NA_character_)
    refuser("rapport", motif,
            formuler("Lecture du texte de %s%s : %s.", nature,
                     if (is.na(ligne)) "" else formuler(", ligne %d", ligne), message),
            c(list(ligne = ligne, chemin = chemin), details))
  if (!is.raw(octets))
    refus("texte_non_octets", formuler(paste("le texte doit être reçu en octets (raw), pas en %s ; lire un",
                                             "fichier par readBin(fichier, \"raw\", file.size(fichier))"),
                                       paste(neutraliser_citation(class(octets)), collapse = "/")),
          details = list(classe = class(octets)))
  if (!length(octets)) refus("texte_version_inconnue", formuler("texte vide (première ligne « %s » attendue)", premiere))
  lf <- as.raw(0x0a)
  ligne_de <- function(i) 1L + sum(octets[seq_len(i - 1L)] == lf)
  if (length(octets) >= 3L && identical(octets[1:3], as.raw(c(0xef, 0xbb, 0xbf))))
    refus("texte_marque_ordre_octets", formuler("marque d'ordre des octets (BOM) en tête du texte, non admise"), 1L)
  cr <- which(octets == as.raw(0x0d))
  if (length(cr))
    refus("texte_retour_chariot", formuler("retour chariot (CR) : fins de ligne CRLF ou CR non admises (LF seul)"), ligne_de(cr[1L]))
  nul <- which(octets == as.raw(0x00))
  if (length(nul)) refus("texte_octet_nul", formuler("octet nul"), ligne_de(nul[1L]))
  if (octets[length(octets)] != lf) refus("texte_sans_lf_final", formuler("dernière ligne sans LF final"), ligne_de(length(octets)))
  l <- strsplit(rawToChar(octets), "\n", fixed = TRUE, useBytes = TRUE)[[1L]]
  Encoding(l) <- "UTF-8"
  faux <- which(!validUTF8(l))
  if (length(faux)) refus("texte_utf8_invalide", formuler("octets qui ne sont pas de l'UTF-8 valide"), faux[1L])
  if (!identical(l[1L], premiere))
    refus("texte_version_inconnue",
          formuler("première ligne « %s » au lieu de « %s » (nature ou version de grammaire inconnue, aucune migration)",
                   neutraliser_citation(l[1L]), premiere), 1L)
  k <- 2L
  while (k <= length(l) && startsWith(l[k], "#")) k <- k + 1L
  numeros <- seq.int(k, length.out = length(l) - k + 1L)
  corps <- l[numeros]
  if (!length(corps)) refus("texte_ligne_mal_formee", formuler("texte sans corps"), length(l))
  champs <- strsplit(paste0(corps, "\t"), "\t", fixed = TRUE, useBytes = TRUE)
  # Chemin de la ligne i du corps pour `details$chemin` : son premier champ brut,
  # NA s'il est vide ou commence par « # » (ce n'est pas un chemin).
  chemin_de <- function(i) {
    ch <- champs[[i]][1L]
    Encoding(ch) <- "UTF-8"
    if (!nzchar(ch) || startsWith(ch, "#")) NA_character_ else ch
  }
  for (i in seq_along(champs)) {
    f <- champs[[i]]
    if (length(f) < 3L || any(!nzchar(f)) || startsWith(f[1L], "#") || !grepl("^(0|[1-9][0-9]{0,9})$", f[3L]))
      refus("texte_ligne_mal_formee",
            formuler("ligne hors de la forme chemin<TAB>type<TAB>longueur<TAB>valeurs (champ vide, longueur illisible, ligne d'en-tête dans le corps)"),
            numeros[i], chemin = chemin_de(i))
    if (!f[2L] %in% TYPES_TEXTE)
      refus("texte_type_inconnu", formuler("type « %s » inconnu (types admis : %s)", neutraliser_citation(f[2L]),
                                           paste(TYPES_TEXTE, collapse = ", ")),
            numeros[i], chemin = chemin_de(i))
    if (f[2L] == "NULL" && f[3L] != "0")
      refus("texte_longueur_incoherente", formuler("NULL : longueur 0 attendue, longueur %s déclarée", neutraliser_citation(f[3L])),
            numeros[i], chemin = chemin_de(i))
    if (length(f) - 3L != as.numeric(f[3L]))
      refus("texte_longueur_incoherente", formuler("longueur déclarée %s, %d valeur(s) lue(s)", neutraliser_citation(f[3L]), length(f) - 3L),
            numeros[i], chemin = chemin_de(i))
  }
  chemins <- vapply(champs, `[`, "", 1L)
  Encoding(chemins) <- "UTF-8"
  double_ <- which(duplicated(chemins))
  if (length(double_))
    refus("texte_chemin_en_double",
          formuler("chemin « %s » en double", neutraliser_citation(chemins[double_[1L]])),
          numeros[double_[1L]], chemin = chemin_de(double_[1L]))
  # Profondeur, avant toute reconstruction (troisième annotation, (g)) :
  # segments du chemin, sans le dernier s'il commence par @.
  segs <- strsplit(chemins, "/", fixed = TRUE, useBytes = TRUE)
  profondeur <- lengths(segs) - vapply(segs, function(x) startsWith(x[length(x)], "@"), NA)
  trop <- which(profondeur > PROFONDEUR_MAX_TEXTE)
  if (length(trop))
    refus("texte_profondeur_excessive", formuler("profondeur %d au-delà de %d", profondeur[trop[1L]], PROFONDEUR_MAX_TEXTE),
          numeros[trop[1L]], chemin = chemin_de(trop[1L]))
  n <- length(champs)
  k <- 1L
  inattendu <- function(attendu)
    refus("texte_chemin_inattendu",
          if (k > n) formuler("fin du texte, « %s » attendu", neutraliser_citation(attendu))
          else formuler("chemin « %s » au lieu de « %s » (structure incohérente)",
                        neutraliser_citation(chemins[k]), neutraliser_citation(attendu)),
          if (k > n) length(l) else numeros[k],
          list(attendu = attendu), if (k > n) NA_character_ else chemins[k])
  lue <- function(i) {
    f <- champs[[i]]
    if (f[2L] == "NULL") return(NULL)
    s <- f[-(1:3)]
    Encoding(s) <- "UTF-8"
    valeurs_texte(f[2L], s, function(motif, message) refus(motif, message, numeros[i], chemin = chemin_de(i)))
  }
  type_de <- function(i) champs[[i]][2L]
  noeud <- function(chemin) {
    if (k > n) inattendu(chemin)
    if (identical(chemins[k], chemin)) { k <<- k + 1L; return(lue(k - 1L)) }
    if (identical(chemins[k], joindre_chemin(chemin, "@longueur"))) {
      # Liste sans noms : exactement n éléments [1] à [n].
      nb <- if (type_de(k) == "integer" && champs[[k]][3L] == "1") lue(k)
      if (length(nb) != 1L || is.na(nb) || nb < 0L)
        refus("texte_ligne_mal_formee", formuler("ligne @longueur autre qu'un integer unique positif ou nul"),
              numeros[k], chemin = chemin_de(k))
      # Borne de l'effectif avant toute allocation : chaque élément occupe au
      # moins une ligne, il ne peut y en avoir plus que de lignes restantes.
      if (nb > n - k)
        refus("texte_longueur_incoherente",
              formuler("@longueur %d au-delà des %d ligne(s) restantes (une ligne au moins par élément)", nb, n - k),
              numeros[k], chemin = chemin_de(k))
      k <<- k + 1L
      v <- vector("list", nb)
      for (i in seq_len(nb)) v[i] <- list(noeud(joindre_chemin(chemin, sprintf("[%d]", i))))
      return(v)
    }
    if (identical(chemins[k], joindre_chemin(chemin, "@noms"))) {
      if (type_de(k) != "character")
        refus("texte_ligne_mal_formee", formuler("ligne @noms de type %s (character attendu)", neutraliser_citation(type_de(k))),
              numeros[k], chemin = chemin_de(k))
      noms <- lue(k)
      k <<- k + 1L
      if (k <= n && identical(chemins[k], chemin)) {
        # Vecteur atomique nommé.
        if (type_de(k) == "NULL") refus("texte_ligne_mal_formee", formuler("NULL nommé"), numeros[k], chemin = chemin_de(k))
        v <- lue(k)
        if (length(v) != length(noms))
          refus("texte_longueur_incoherente", formuler("%d nom(s) pour %d valeur(s)", length(noms), length(v)),
              numeros[k], chemin = chemin_de(k))
        k <<- k + 1L
        names(v) <- noms
        return(v)
      }
      s <- segments_texte(noms, length(noms))
      v <- vector("list", length(noms))
      for (i in seq_along(noms)) v[i] <- list(noeud(joindre_chemin(chemin, s[i])))
      names(v) <- noms
      return(v)
    }
    if (identical(chemins[k], joindre_chemin(chemin, "@colonnes")) && nzchar(chemin)) {
      if (type_de(k) != "character")
        refus("texte_ligne_mal_formee", formuler("ligne @colonnes de type %s (character attendu)", neutraliser_citation(type_de(k))),
              numeros[k], chemin = chemin_de(k))
      colonnes <- lue(k)
      k <<- k + 1L
      if (k > n || !identical(chemins[k], joindre_chemin(chemin, "@lignes"))) inattendu(joindre_chemin(chemin, "@lignes"))
      nl <- if (type_de(k) == "integer") lue(k)
      if (length(nl) != 1L || is.na(nl) || nl < 0L)
        refus("texte_ligne_mal_formee", formuler("ligne @lignes autre qu'un entier positif ou nul"),
              numeros[k], chemin = chemin_de(k))
      k <<- k + 1L
      s <- segments_texte(colonnes, length(colonnes))
      v <- vector("list", length(colonnes))
      for (i in seq_along(colonnes)) {
        cc <- joindre_chemin(chemin, s[i])
        if (k > n || !chemins[k] %in% c(cc, joindre_chemin(cc, "@noms"))) inattendu(cc)
        ligne <- numeros[k]
        ligne_k <- k
        x <- noeud(cc)
        if (!is.atomic(x) || is.null(x))
          refus("texte_ligne_mal_formee", formuler("colonne « %s » non atomique", neutraliser_citation(cc)),
                ligne, list(colonne = cc), chemin_de(ligne_k))
        if (length(x) != nl)
          refus("texte_longueur_incoherente",
                formuler("colonne « %s » de %d valeur(s) pour %d ligne(s)", neutraliser_citation(cc),
                         length(x), nl),
                ligne, list(colonne = cc), chemin_de(ligne_k))
        v[i] <- list(x)
      }
      names(v) <- colonnes
      attr(v, "row.names") <- .set_row_names(nl)
      class(v) <- "data.frame"
      return(v)
    }
    inattendu(chemin)
  }
  if (!chemins[1L] %in% c("@noms", "@longueur")) inattendu("@noms ou @longueur")
  x <- noeud("")
  if (k <= n)
    refus("texte_chemin_inattendu", formuler("chemin « %s » après la fin de l'objet",
                                             neutraliser_citation(chemins[k])),
          numeros[k], chemin = chemins[k])
  x
}

# Texte du plan (ADR 0011, points 6 et 8) : octets UTF-8 du plan `plan`, écrit
# tel qu'il est reçu (ordre des noms conservé ; aucune validation ni
# canonisation : le plan de la fiche est déjà canonique, point 5.2 ; une Date
# integer s'écrit comme en double, troisième annotation, (c)).
ecrire_plan <- function(plan) {
  texte_objet(plan, PREMIERE_LIGNE_PLAN, CONVENTIONS_TEXTE)
}

# Plan relu des octets `octets` (raw), non validé (point 9.2) : le passer à
# valider_plan(), ou à construire_table() qui le valide.
lire_plan <- function(octets) {
  lire_texte(octets, PREMIERE_LIGNE_PLAN, "plan")
}

# Nature d'une fiche (ADR 0029, seconde annotation, (y) ; #661), seul point de
# jugement, lu par ecrire_fiche() et rejouer_fiche() : « double » si elle porte les
# deux champs de version, « suivi » si elle porte version_fiche_suivi seul,
# « construction » sinon (aucun des deux compris : le refus est alors celui d'une
# fiche de construction). Noms lus par attr(), sans dispatch.
nature_fiche <- function(fiche) {
  presents <- c("version_fiche", "version_fiche_suivi") %in% attr(fiche, "names", exact = TRUE)
  if (all(presents)) "double" else if (presents[2L]) "suivi" else "construction"
}

# Texte de la fiche `fiche` (x$fiche d'un objet `construction` ou `suivi`), en
# octets ; l'en-tête rappelle aussi la version de la fiche (version_fiche ou
# version_fiche_suivi), la représentation canonique de l'empreinte des données, les
# blocs de lecture (BLOCS_LECTURE_FICHE ou BLOCS_LECTURE_FICHE_SUIVI, champs présents
# dans la fiche) et le rejeu (E3.7).
ecrire_fiche <- function(fiche) {
  # Classe lue par a_classe(), non par inherits() (R/outils.R, #128) :
  # inherits() lève une erreur R sur une classe d'encodage « bytes ». Une
  # fiche de cette classe est refusée par texte_objet() plus bas
  # (serialisation_impossible, racine) ; les lectures par nom ci-dessous se
  # font par lire_champ() et attr(), qui ne dispatchent pas.
  if (a_classe(fiche, "construction"))
    refuser("rapport", "serialisation_impossible",
            formuler("Écriture du texte de fiche : objet `construction` reçu ; écrire sa fiche, x$fiche."),
            list(chemin = ""))
  if (a_classe(fiche, "suivi"))
    refuser("rapport", "serialisation_impossible",
            formuler("Écriture du texte de fiche : objet `suivi` reçu ; écrire sa fiche, x$fiche."), list(chemin = ""))
  if (a_classe(fiche, "rejeu") && "suivi" %in% attr(fiche, "names", exact = TRUE))
    refuser("rapport", "serialisation_impossible",
            formuler("Écriture du texte de fiche : objet `rejeu` reçu ; écrire la fiche de son suivi, r$suivi$fiche."),
            list(chemin = ""))
  # Un nom du premier niveau d'encodage « bytes » : les lectures par nom
  # ci-dessous lèveraient une erreur R (#114) ; refus sous le motif que
  # l'écrivain donne à toute chaîne de ce codage (octets_chaines()), pour une
  # position quelconque du nom ; le nom est cité par neutraliser_citation(),
  # sa valeur brute est dans les details. Noms lus par attr(), non par names()
  # (dispatche sur la classe, lève sur une classe bytes ; voir noms_bytes()).
  nf <- attr(fiche, "names", exact = TRUE)
  b <- if (is.list(fiche)) noms_bytes(fiche)
  if (length(b))
    refuser("rapport", "chaine_codage_bytes",
            formuler(paste("Rôle « @noms » : chaîne au codage « bytes », non convertible en UTF-8 sans deviner.",
                           "Nom de champ n° %d de la fiche : %s."),
                     b[1L], neutraliser_citation(nf[b[1L]])),
            list(role = "@noms", lignes = b, lu = nf[b]))
  # rappel() : une valeur de classe « bytes » est « absente » (length() lève) ;
  # elle est refusée par texte_objet() (serialisation_impossible). Un nom
  # « bytes » de `empreintes` est refusé de même (chaine_codage_bytes,
  # empreintes/@noms) : sa représentation est lue par lire_champ().
  rappel <- function(v) if (!classe_bytes(v) && is.atomic(v) && length(v) == 1L && !is.na(v)) as.character(v) else "absente"
  em <- if (is.list(fiche)) lire_champ(fiche, "empreintes")
  rep_ <- if (is.list(em)) lire_champ(em, "representation")
  presents <- if (is.list(fiche)) attr(fiche, "names", exact = TRUE)
  suivi <- identical(nature_fiche(fiche), "suivi")
  lecture <- if (suivi) BLOCS_LECTURE_FICHE_SUIVI else BLOCS_LECTURE_FICHE
  blocs <- vapply(names(lecture), function(b)
    sprintf("%s : %s", b, paste(intersect(lecture[[b]], presents), collapse = ", ")), "")
  champ <- if (suivi) "version_fiche_suivi" else "version_fiche"
  texte_objet(fiche, PREMIERE_LIGNE_FICHE,
              c(CONVENTIONS_TEXTE,
                stats::setNames(rappel(if (is.list(fiche)) lire_champ(fiche, champ)), champ),
                representation = rappel(rep_),
                lecture = paste(blocs, collapse = " | "),
                # Note de lecture d'E3.7 (docs/exigences.md), en une ligne.
                rejeu = if (suivi) TEXTE_REJEU_FICHE_SUIVI else TEXTE_REJEU_FICHE))
}

# Note de lecture d'E3.7 (docs/exigences.md), en une ligne : ligne « # rejeu »
# de l'en-tête de la fiche écrite (ecrire_fiche()), reprise telle quelle par la
# section « Rejeu » du rapport figé (ADR 0012, seconde annotation du 24/10/2026,
# (b) 7 ; #87) ; texte du moteur marqué UTF-8 (#50). Extraite du littéral
# d'ecrire_fiche() sans changer un octet de la fiche ; alignée sur la note de
# lecture d'E3.7 du 06/11/2026 (tables de référence, ADR 0015 ; décision Q3
# du mainteneur, #73).
TEXTE_REJEU_FICHE <- texte_moteur(paste(
  "vérifier version_fiche, empreintes/representation et empreintes/donnees, et l'empreinte de",
  "chaque table de tables_reference (table importée ou synthétique reçue comme les données, table",
  "embarquée relue dans le package) ; exécuter construire_table(donnees, fiche$roles, fiche$plan,",
  "fiche$provenance, tables_reference) sur le plan relu de ce texte ; comparer à tolérance par",
  "classes (ADR 0009) sur une autre machine, au bit près sur la même (E4.6)"))

# Même ligne pour une fiche de suivi (ADR 0029, seconde annotation, (y) ; #661),
# texte de regulatory ; reprise par la section « Rejeu » du rapport du suivi.
TEXTE_REJEU_FICHE_SUIVI <- texte_moteur(paste(
  "vérifier version_fiche_suivi, empreintes/representation et empreintes/donnees ; selon l'origine de la table",
  "suivie, l'empreinte de chaque table de tables_reference, ou celle de l'objet construction",
  "(construction_suivie/empreintes/resultat) ; exécuter suivre_experience(donnees, fiche$roles, fiche$plan,",
  "fiche$provenance, tables_reference, construction) sur le plan relu de ce texte ; comparer à tolérance par",
  "classes (ADR 0009) sur une autre machine, au bit près sur la même (E4.6)"))

# Fiche relue des octets `octets` (raw). Ne contrôle pas version_fiche :
# c'est l'affaire du rejeu (troisième annotation, (i) ; point 12 (1)). Rejeu
# (E3.7) : construire_table(donnees, f$roles, f$plan, f$provenance).
lire_fiche <- function(octets) {
  lire_texte(octets, PREMIERE_LIGNE_FICHE, "fiche")
}

# --- Rapport figé (ADR 0012, point 2 ; #87) ---
#
# ecrire_rapport(x) : octets UTF-8 d'un document HTML qui restitue, sans
# recalcul, l'objet `construction` x rendu par construire_table() (E3.5, E3.6 ;
# ADR 0012, point 2, et seconde annotation du 24/10/2026, (b) ; spécification
# d'actuary du 24/10/2026). Le package rend des octets, l'appelant écrit le
# fichier (writeBin ; ADR 0011, point 8.1) ; LF seul, LF final, sans BOM.
#
# Règles de la section, contrôlées par les tests (tests/unitaires/test_rapport.R) :
#  - aucun calcul : chaque valeur est lue dans l'objet, dans l'ordre de l'objet,
#    et écrite par l'écrivain unique ecrire_valeurs(·, "texte", ·) (doubles en
#    %.17g), puis échappée par echapper_html() ; nrow(), length() et names() ne
#    sont que des lectures de structure ;
#  - aucune lecture de `execution`, d'une horloge, de la session ni d'une
#    option : deux constructions identiques hors `execution` donnent les mêmes
#    octets ;
#  - codage (locale C comprise, contrôle tests/controles/locale_c.R) : tout
#    texte non ASCII assemblé est marqué UTF-8 avant paste() (texte_moteur()
#    pour les textes du moteur, Encoding<- pour la sortie de l'écrivain,
#    enc2utf8() pour les noms), échappement par gsub(fixed = TRUE) sans
#    useBytes (qui retirerait la marque), aucun accès à CONVENTIONS_TEXTE par
#    un nom non ASCII ;
#  - aucun appel à format, formatC, sprintf, as.character, cat ni à une
#    fonction d'horloge ou d'environnement dans cette section (contrôle
#    statique du test) ; paste() et paste0() n'y reçoivent que des
#    littéraux, des sorties d'echapper_html() ou de l'écrivain, et des textes
#    du moteur.

# Sections du rapport, dans l'ordre du document (ADR 0012, point 2.6) :
# identifiant (ancre), titre, nature (texte, objet, etape, renvoi,
# non_produite), étape du catalogue (nature etape), racines (chemins dans
# l'objet, ordre d'affichage) et renvois (chemins cités, nature renvoi).
# Chaque élément de names(x) hors execution, chaque etapes/<e> et chaque
# fiche/<f> est couvert par une racine ; les racines fiche/* des sections 2 à 7
# sont ORDRE_CHAMPS_FICHE. Le module ne lit pas ETAPES (graphe d'appels) : la
# concordance des sections `etape` avec ETAPES$etape est un test.
SECTIONS_RAPPORT <- data.frame(
  section = c("lecture", "identification", "alea", "donnees_recues", "plan", "validite_usage", "fiche_hypotheses",
              "etape_donnees", "etape_exposition", "etape_brut", "suffisance", "avertissements", "etape_lissage",
              "etape_positionnement", "etape_fermeture", "etape_table_unique", "etape_incertitude", "etape_marge",
              "etape_homogeneite", "etape_coherence_regularite", "etape_validation", "etape_importance_exclusions", "table_finale",
              "etape_comparaison", "rejeu"),
  titre = texte_moteur(c(
    "Lecture du rapport",
    "Identification : empreintes, versions et plateforme",
    "Graine et générateur",
    "Rôles, provenance, recette et unité d'observation",
    "Plan de construction (plan canonique), transition et fin effective de la période",
    "Validité et usage déclarés",
    "Paramètres retenus et hypothèses consignés dans la fiche",
    "Étape donnees : exclusions, unité d'observation et relevés",
    "Étape exposition : convention d'âge, exposition et événements par cellule",
    "Étape brut : taux bruts et intervalles",
    "Indicateurs de suffisance",
    "Avertissements",
    "Étape lissage : lissage de Whittaker-Henderson et table lissée",
    "Étape positionnement : positionnement par SMR sur une table de référence et table positionnée",
    paste("Étape fermeture : âge de raccordement, âge de fin de table, zone fermée, observations en zone fermée et",
          "sensibilité des espérances de vie et des facteurs de rente (variantes de fermeture)"),
    paste("Étape table_unique : table unique construite par l'outil (combinaison des tables finales par sexe ou",
          "estimation sur la population regroupée), part implicite des hommes, part observée et structure par sexe"),
    "Étape incertitude : intervalles par âge de la table finale avant marge (bootstrap par têtes, E2.14)",
    # Section etape_marge (#530 ; ADR 0024, point 10.1) : texte en échappements.
    paste("\u00c9tape marge : abattement ou majoration d\u00e9clar\u00e9s des taux de la table finale, effet sur les q_x,",
          "les esp\u00e9rances de vie r\u00e9siduelles et les facteurs de rente (E2.16)"),
    "Étape homogeneite : test d'homogénéité entre segments (tests du score conditionnels aux décès de chaque strate)",
    paste("Étape coherence_regularite : cohérence des taux et régularité de la table construite et des tables de",
          "référence déclarées, cohérence des taux de la table finale sous une fermeture et de la table unique",
          "construite par l'outil sous une combinaison (avant marge sous une marge), ordre entre segments de la table",
          "après marge (Lignes directrices, chap. 4, II et III.1)"),
    "Étape validation : statistiques de validation de la table de référence prise telle quelle",
    "Étape importance_exclusions : importance des exclusions (volumes, événements, exposition et SMR des lignes exclues)",
    "Table finale",
    paste("Étape comparaison : comparaison de la table finale à des tables de comparaison (q_x, espérances de vie",
          "résiduelles et facteurs de rente purs ; E2.17)"),
    "Rejeu")),
  nature = c("texte", "objet", "objet", "objet", "objet", "objet", "objet", "etape", "etape", "etape", "renvoi",
             "objet", "etape", "etape", "etape", "etape", "etape", "etape", "etape", "etape", "etape", "etape", "objet",
             "etape", "texte"),
  etape = c(NA, NA, NA, NA, NA, NA, NA, "donnees", "exposition", "brut", NA, NA, "lissage", "positionnement",
            "fermeture", "table_unique", "incertitude", "marge", "homogeneite", "coherence_regularite", "validation",
            "importance_exclusions", NA, "comparaison", NA),
  racines = I(list(
    character(0),
    c("fiche/version_fiche", "fiche/empreintes", "fiche/versions", "fiche/plateforme"),
    c("fiche/graine", "fiche/graine_mention", "fiche/generateur"),
    c("fiche/roles", "fiche/provenance", "fiche/provenance_mention", "fiche/tables_reference", "fiche/decalages_age",
      "fiche/recette", "fiche/unite_observation", "fiche/avertissement_unite"),
    c("fiche/plan", "fiche/transition_code", "fiche/fin_effective"),
    "fiche/validite_usage",
    c("fiche/convention", "fiche/unite_exposition", "fiche/par_annee", "fiche/exclusions",
      "fiche/nombre_lignes_exclues", "fiche/hypothese_censure", "fiche/hypotheses_recette", "fiche/hypotheses_brut",
      "fiche/avertissements"),
    "etapes/donnees",
    "etapes/exposition",
    "etapes/brut",
    character(0),
    "avertissements",
    "etapes/lissage",
    "etapes/positionnement",
    "etapes/fermeture",
    "etapes/table_unique",
    "etapes/incertitude",
    "etapes/marge",
    "etapes/homogeneite",
    "etapes/coherence_regularite",
    "etapes/validation",
    "etapes/importance_exclusions",
    "table",
    "etapes/comparaison",
    character(0))),
  renvois = I(list(
    character(0), character(0), character(0), character(0), character(0), character(0), character(0), character(0),
    character(0), character(0), c("etapes/exposition/resultat/exposition", "etapes/brut/resultat"),
    character(0), character(0), character(0), character(0), character(0), character(0), character(0), character(0),
    character(0), character(0), character(0), character(0), character(0), character(0))),
  stringsAsFactors = FALSE)

# Tables dont le volume croît avec la base : chemin, type et dimension (lus
# dans la structure de l'objet), valeurs non reproduites (ADR 0012, point 2.7 ;
# seconde annotation du 24/10/2026, (b) 1 et 2) ; et détail âge par âge des
# q_x de l'étape comparaison (ADR 0023, point 8.1, M885).
CHEMINS_STRUCTURE_SEULE <- c("etapes/donnees/resultat/lignes_conservees", "etapes/donnees/resultat/numeros_conserves",
                             "etapes/donnees/resultat/lignes_exclues", "etapes/donnees/resultat/observations",
                             "etapes/donnees/resultat/observation_des_lignes", "etapes/donnees/resultat/paliers",
                             "etapes/brut/resultat/kaplan_meier_sauts", "etapes/comparaison/resultat/qx")

# Textes fixes du rapport (spécification d'actuary, § 2), marqués UTF-8 ; noms
# ASCII. Les morceaux qui encadrent une valeur se terminent ou commencent par
# l'espace qui les en sépare. Un jeu par porteur de l'état de départ
# (jeux_par_etat_de(), R/brut.R ; #479, spécification d'actuary-approfondi,
# commentaire 7462753414, forme F479) : sous "tete", textes du décès
# (identiques au bit à ceux d'avant #479) ; sous "contrat", vocabulaire des
# événements de la transition (vocabulaire_transition(), R/brut.R). Seuls les
# textes qui parlent du décès ou de la mortalité diffèrent d'un élément à
# l'autre ; ecrire_rapport() choisit l'élément par l'état de départ de la
# transition de l'objet (etat_de_rapport()), sans rien calculer (ADR 0012).
# titre_homogeneite : titre de la section etape_homogeneite, égal sous
# "tete" au titre de SECTIONS_RAPPORT (égalité gardée par test).
MENTIONS_RAPPORT_PAR_ETAT_DE <- jeux_par_etat_de(function(etat_de) {
  vt <- function(forme) vocabulaire_transition(forme, etat_de = etat_de)
  # Mention de la zone fermée sous un usage best estimate (#541, #644) : seule la
  # phrase sur les intervalles, `intervalles`, dépend de l'étape incertitude ; sous
  # la marge par quantile (#531), le fragment `marge` dit le facteur calculé.
  zone_best_estimate <- function(intervalles, marge = paste(
    "sous une marge non neutre, elles portent en plus le facteur de marge d\u00e9clar\u00e9, appliqu\u00e9 selon",
    "l'\u00e9chelle d\u00e9clar\u00e9e (table/marge)")) paste(
    "Zone ferm\u00e9e et usage d\u00e9clar\u00e9 comprenant le best estimate (fiche/validite_usage/usage_declare).",
    "Les valeurs de la zone ferm\u00e9e reposent sur des hypoth\u00e8ses de construction et ne sont pas des",
    "estimations directes de l'observation : m\u00e9thode de fermeture, plage d'ajustement, \u00e2ge de fin de",
    "table \u03c9 et sa provenance (table/zone_fermee) ; sous la proc\u00e9dure de type Coale-Kisker, sans plage",
    "d'ajustement, \u00e2ge terminal, force terminale et sa provenance, fen\u00eatre de la pente",
    "(etapes/fermeture) ;", paste0(marge, "."), "R\u00e8glement d\u00e9l\u00e9gu\u00e9",
    "(UE) 2015/35, article 22, paragraphe 1 : \u00ab Des hypoth\u00e8ses ne sont consid\u00e9r\u00e9es comme",
    "r\u00e9alistes, aux fins de l'article 77, paragraphe 2, de la directive 2009/138/CE, que lorsqu'elles",
    "remplissent l'ensemble des conditions suivantes \u00bb, dont, au point a), \u00ab l'entreprise d'assurance ou",
    "de r\u00e9assurance est en mesure d'expliquer et de justifier chacune des hypoth\u00e8ses utilis\u00e9es,",
    "compte tenu de l'importance de l'hypoth\u00e8se consid\u00e9r\u00e9e, de l'incertitude qui lui est li\u00e9e",
    "et des autres hypoth\u00e8ses pertinentes existantes \u00bb et, au point b), \u00ab les circonstances dans",
    "lesquelles les hypoth\u00e8ses retenues seraient consid\u00e9r\u00e9es comme fausses peuvent \u00eatre",
    "clairement identifi\u00e9es \u00bb ; les points c) \u00e0 e) du m\u00eame paragraphe compl\u00e8tent ces",
    "conditions. L'article 21 du m\u00eame r\u00e8glement encadre l'utilisation d'approximations pour le calcul de",
    "la meilleure estimation. L'outil restitue des \u00e9l\u00e9ments utiles \u00e0 cette justification, sans la",
    "faire : outre ces hypoth\u00e8ses, l_\u03c9/l_{x_r} (table/zone_fermee), les param\u00e8tres de la",
    "m\u00e9thode de fermeture et, quand elle en produit, leurs intervalles, les observations aux \u00e2ges de la",
    "zone ferm\u00e9e et la discontinuit\u00e9 au raccordement, avec leur \u00e9tat (etapes/fermeture).",
    intervalles,
    "L'outil ne qualifie pas la fermeture au regard de ces articles et ne juge pas si les hypoth\u00e8ses de la",
    "zone ferm\u00e9e sont r\u00e9alistes : cette appr\u00e9ciation incombe \u00e0 l'entreprise d'assurance ou de",
    "r\u00e9assurance.")
  # Phrase des intervalles de zone_best_estimate(), quand l'étape incertitude les rend.
  intervalles_rendus <- paste(
    "L'\u00e9tape incertitude restitue, aux \u00e2ges de la zone ferm\u00e9e, des intervalles de bootstrap sur les",
    "q_x de la table finale avant marge (etapes/incertitude), non sur les q_x modifi\u00e9s par une marge.",
    "Conditionnels aux hypoth\u00e8ses de construction d\u00e9clar\u00e9es, loi de fermeture comprise, ils",
    "d\u00e9crivent la variabilit\u00e9 d'\u00e9chantillonnage, non l'\u00e9cart entre cette loi et les taux",
    "r\u00e9els aux grands \u00e2ges. Un intervalle r\u00e9duit \u00e0 une seule valeur (\u00e9tat sans_dispersion",
    ": \u00e2ge \u03c9, valeur fix\u00e9e par une hypoth\u00e8se d\u00e9clar\u00e9e) ne signifie pas que cette",
    "valeur est certaine. Aucun autre intervalle n'est restitu\u00e9 sur les q_x de la zone ferm\u00e9e, hormis,",
    "sous Kannisto K2, l'intervalle asymptotique de la force de cellule, conditionnel \u00e0 la forme de la loi et",
    "limit\u00e9 aux \u00e2ges de la plage d'ajustement : l'incertitude li\u00e9e au choix des hypoth\u00e8ses de",
    "la zone ferm\u00e9e (loi, \u00e2ges, plage d'ajustement, valeurs d\u00e9clar\u00e9es) n'est pas",
    "quantifi\u00e9e.")
  # Mention table_du_moment (#628), dont la première phrase, `debut`, a une variante
  # sous la marge par quantile (#531).
  moment <- function(debut) if (identical(etat_de, "tete")) paste(
    debut, "L'outil suppose",
    "la mortalité stable sur cette période et ne le teste pas ; les Lignes directrices mortalité de l'Institut des",
    "actuaires (2006, chap. 1, I) demandent de vérifier « qu'il n'y a pas d'évolution sensible de la mortalité sur la",
    "période retenue ». Le découpage par année (paramètre par_annee de l'étape exposition) donne les taux bruts par âge et",
    "par année et, si l'étape validation est au plan, un rapport observé / attendu par année, tous segments réunis : ces",
    "éléments aident à la vérification sans la remplacer. Il demande une construction sans étape lissage, avec le seul",
    "estimateur poisson et, si les données sont agrégées, avec le rôle annee.",
    "Quand la table sert au calcul d'une meilleure estimation, ce calcul « tient compte des évolutions futures attendues",
    "susceptibles d'avoir une incidence importante sur les entrées et sorties de trésorerie nécessaires pour régler les",
    "engagements d'assurance et de réassurance sur toute leur durée de vie » (règlement délégué (UE) 2015/35, article 29) :",
    "l'outil n'évalue pas ces évolutions. Leur appréciation et leur prise en compte incombent à l'utilisateur de la table.")
  else "Sans objet : mention propre à la transition de la personne."
  texte_moteur(c(
  titre_document = "Rapport figé de construction (tablexp)",
  lecture_1 = paste(
    "Ce document est le rapport figé d'une construction de tablexp : il restitue, sans recalcul, l'objet rendu",
    "par construire_table() (E3.5, E3.6). Aucune valeur n'y est calculée : chaque valeur est lue dans l'objet et",
    "écrite telle quelle, dans l'ordre de l'objet ; chaque tableau cite le chemin de ses valeurs dans l'objet."),
  lecture_2 = paste(
    "Ce rapport ne porte pas de date ; la construction est identifiée par ses empreintes. Le rapport ne lit rien",
    "dans execution (date, durée, session) : deux constructions identiques hors execution donnent le même",
    "rapport, octet pour octet."),
  lecture_3 = "Conventions d'écriture, identiques à celles de l'en-tête de la fiche de construction :",
  lecture_4 = paste(
    "Aucun arrondi : 0,95 s'écrit 0.94999999999999996, écriture à 17 chiffres significatifs du double le plus",
    "proche de 0,95."),
  lecture_5 = paste(
    "Un data.frame est présenté en table de colonnes (une colonne par colonne de l'objet, avec son type ; valeurs",
    "dans l'ordre des lignes de l'objet) ; tout autre élément en table de lignes (chemin, type, longueur,",
    "valeurs), comme le corps de la fiche ; plusieurs valeurs d'une même ligne sont séparées par un retour à la",
    "ligne. Les tables dont le volume croît avec la base, et le détail âge par âge des q_x comparés",
    "(etapes/comparaison/resultat/qx), sont citées par leur chemin, leur type et leur dimension, sans leurs",
    "valeurs ; les valeurs restent dans l'objet."),
  lecture_6 = paste(
    "Statuts des résultats (E2.20) : résultat exact, résultat asymptotique, approximation numérique, constat de",
    "simulation ; ils ne se confondent pas. Le statut de chaque grandeur des taux bruts est donné par le tableau",
    "etapes/brut/parametres/statuts."),
  lecture_7_debut = "Écrit par ecrire_rapport() ; empreinte du code de tablexp qui a écrit ce rapport : ",
  lecture_7_fin = ". Elle peut différer de fiche/empreintes/code, empreinte du code qui a construit l'objet.",
  empreinte_algorithme = paste(
    "algorithme : MD5 (fiche/empreintes/algorithme), sans rôle de sécurité : une empreinte identifie un objet,",
    "elle ne le protège pas contre une modification délibérée."),
  empreinte_donnees = paste(
    "données (fiche/empreintes/donnees) : représentation canonique (fiche/empreintes/representation) des",
    "colonnes des rôles telles que reçues par le moteur, toutes les lignes dans l'ordre reçu ; les colonnes hors",
    "rôles n'y entrent pas ; portable : même empreinte constatée sous glibc et sous Windows (R 4.3.3 ucrt,",
    "session UTF-8), non mesurée ailleurs."),
  empreinte_fichier = paste(
    "fichier (fiche/empreintes/fichier, fiche/empreintes/algorithme_fichier) : une empreinte par fichier lu,",
    "calculée par la couche de lecture sur les octets de ce fichier, dans l'ordre de fiche/provenance, et",
    "recopiée de la provenance ; non vérifiée par le moteur."),
  empreinte_resultat_code = paste(
    "résultat et code : statut consigné dans fiche/empreintes/statut_resultat_code (tableau ci-dessus)."),
  plateforme = paste(
    "L'empreinte du résultat dépend de la plateforme (R, BLAS, LAPACK, bibliothèque C) ; elle n'est un témoin",
    "d'identité que sur la même machine (E3.6, E4.6)."),
  integrite = paste(
    "Contrôle d'intégrité : avant l'écriture de ce rapport, l'empreinte du résultat a été recalculée sur",
    "l'objet et trouvée égale à fiche/empreintes/resultat, la valeur consignée à laquelle ce contrôle la compare",
    "(exclue du texte empreinté, puisqu'elle en est l'empreinte)."),
  # Suite de la même phrase (décision d'actuary, reprise de #87 ; #94) : chemins
  # de setdiff(CHEMINS_HORS_RESULTAT, c("execution", "fiche/empreintes/resultat"))
  # insérés entre les deux morceaux ; fiche/empreintes/resultat, valeur comparée
  # par le contrôle, est nommée dans le morceau integrite.
  integrite_hors_1 = " Hors du périmètre de cette empreinte, et donc de ce contrôle : ",
  integrite_hors_2 = paste(
    " ; ce que le rapport en restitue (valeurs, ou structure seule pour une table dont le volume croît avec la base)",
    "est lu dans l'objet, sans vérification de son origine. Avant l'écriture sont contrôlées : pour",
    "etapes/donnees/resultat/lignes_conservees, copie des lignes conservées de l'entrée, sa cohérence avec le",
    "périmètre de l'empreinte (un data.frame dont le nombre de lignes est la longueur de",
    "etapes/donnees/resultat/numeros_conserves et qui porte les colonnes nommées par fiche/roles) ; pour les autres",
    "chemins, leur forme, soumise à l'écrivain de la fiche (listes et vecteurs sans classe ni attribut autre que les",
    "noms, ou dates)."),
  etape_absente_1 = "Étape « ",
  etape_absente_2 = " » : non demandée par le plan (chemin etapes/",
  etape_absente_3 = " absent de l'objet).",
  # Pondération par les montants (E2.8 ; ADR 0027, point 10.2 ; #626) :
  # section etape_donnees, avant les tables, si fiche/plan porte
  # definition_montant ; textes d'actuary-approfondi. Les quatre premières
  # entourent les trois éléments de la définition.
  ponderation_definition_1 = paste(
    "Construction pondérée par les montants (E2.8). Définition du montant déclarée au plan",
    "(fiche/plan/definition_montant) : nature "),
  ponderation_definition_2 = ", date de mesure « ",
  ponderation_definition_3 = " », montant ",
  ponderation_definition_4 = paste(
    " de réassurance. Le moteur ne peut pas vérifier cette définition ; les résultats pondérés ne valent que pour",
    "elle. Les décomptes de cette étape (lignes, exclusions, relevés) ne sont pas pondérés."),
  ponderation_paliers = paste(
    "etapes/donnees/resultat/paliers : montant en vigueur de chaque observation, palier par palier. Un palier va",
    "d'une date d'entrée ou de fin de contrat à la suivante ; son montant est la somme des montants des contrats",
    "de l'observation alors en vigueur. Deux paliers voisins peuvent avoir le même montant : leur nombre n'est",
    "pas un nombre de changements de montant."),
  # Section etape_exposition (#626), avant les tables, sous la même condition.
  ponderation_exposition = paste(
    "Pondération par les montants : cinq colonnes s'ajoutent à etapes/exposition/resultat/exposition.",
    "exposition_jours_ponderee et exposition_centrale_ponderee (E^w) : somme des montants en vigueur, chacun",
    "multiplié par sa durée d'exposition dans la cellule. evenements_ponderes (D^w) : somme des montants des",
    "événements de la cellule, chacun pris juste avant l'événement. somme_carres_montants : somme des carrés de",
    "ces montants, estimation de la variance de D^w. montant_maximal : plus grand montant en vigueur à un même",
    "instant dans la cellule, ou d'un de ses événements ; 0 si la cellule n'a ni exposition ni événement. Les",
    "autres colonnes ne sont pas pondérées : ce sont celles d'une construction sans le rôle « montant » sur les",
    "mêmes lignes. Les montants sont dans l'unité de la colonne reçue, que l'objet ne porte pas."),
  ponderation_hypotheses = paste(
    "Hypothèses de la pondération (définition du montant, date de mesure, montant tenu constant, réunion par",
    "tête) : fiche/hypotheses_recette. Un montant relevé après le début de l'exposition, à la sortie ou à",
    "l'extraction, biaise le taux pondéré ; si la date de mesure déclarée est fausse, le moteur ne le détecte",
    "pas."),
  # Section etape_brut (#627), sous la même condition : ponderation_brut après
  # brut_note, ponderation_intervalles sous le tableau des statuts,
  # ponderation_concentration sous la table poisson_pondere.
  ponderation_brut = paste(
    "Taux pondérés par les montants (etapes/brut/resultat/poisson_pondere) : la colonne taux porte D^w / E^w,",
    "estimation de la moyenne des forces de transition pondérée par les montants exposés, et probabilite vaut",
    "1 - exp(-taux). Ce taux dépend de la répartition des montants : il ne se transpose pas à un portefeuille",
    "de répartition différente. Le taux non pondéré et ses intervalles sont restitués à côté, sur les mêmes lignes",
    "(etapes/brut/resultat/poisson). Les deux taux n'estiment pas la même grandeur si", vt("force"), "dépend du",
    "montant ; leur écart peut aussi ne tenir qu'au hasard, et l'outil ne le teste pas.",
    "etapes/brut/parametres/hypotheses ne décrit que les taux non pondérés ; les hypothèses des taux pondérés",
    "sont dans la colonne loi_supposee du tableau des statuts."),
  ponderation_intervalles = paste(
    "Intervalles des taux pondérés : deux intervalles côte à côte, tous deux de statut asymptotique, gamma de",
    "Fay-Feuer (borne_inf_fay_feuer, borne_sup_fay_feuer) et log-normal (borne_inf_asymptotique,",
    "borne_sup_asymptotique). Si les unités d'observation sont indépendantes, leur couverture tend vers le niveau",
    "quand le carré du plus grand montant devient négligeable devant la variance de D^w. Ce régime peut n'être pas",
    "atteint, même sur une grande base, quand quelques montants dominent. La couverture n'est alors garantie pour",
    "aucun des deux, et leurs défauts sont opposés (constats de simulation) : l'intervalle de Fay-Feuer est le plus",
    "souvent trop large, l'intervalle log-normal peut être beaucoup trop étroit. Lire concentration_montant avant",
    "les bornes. Sans identifiant de tête, les carrés sont sommés par contrat : si une tête a plusieurs contrats,",
    "les deux intervalles sont trop étroits dans ce régime, même sur une grande base ; hors de ce régime, la largeur",
    "de l'intervalle de Fay-Feuer peut masquer ce défaut sans le corriger."),
  ponderation_concentration = paste(
    "concentration_montant : carré du plus grand montant de la cellule rapporté à la variance estimée de D^w ;",
    "plus il est petit, plus le régime asymptotique est proche ; aucun seuil n'est proposé. deces_effectifs :",
    "nombre d'événements de même montant qui donnerait la même précision relative ; il est trompeur tant",
    "qu'aucun des plus grands montants exposés n'est celui d'un événement. Dans ces deux colonnes, NA se lit",
    "« non défini : aucun", vt("singulier"), "dans la cellule » : c'est le cas le moins favorable, non l'absence",
    "de difficulté. Dans une cellule exposée sans événement, la borne inférieure de Fay-Feuer vaut 0, sa borne",
    "supérieure ne dépend que du niveau, du plus grand montant et de E^w, et l'intervalle log-normal n'est pas",
    "défini."),
  # Section etape_homogeneite, étape absente, sous la même condition, si la
  # segmentation du plan n'est pas vide (#627).
  ponderation_homogeneite = paste(
    "Segmentation sous une pondération par les montants : l'étape homogeneite est refusée sous le rôle",
    "« montant », la loi de ses statistiques étant établie sur des décomptes. Le test d'homogénéité entre",
    "segments se fait par une construction sans le rôle « montant », sur les mêmes données et avec la même",
    "segmentation. Il porte alors sur les taux non pondérés ; une ligne exclue ici pour son seul montant y est",
    "conservée. Comparer les intervalles pondérés de deux segments n'est pas un test."),
  # Section etape_positionnement, sous la même condition (#632 ; ADR 0012,
  # annotation du 24/12/2026, (a) ; textes d'actuary) : à la place de
  # positionnement_methode et de positionnement_forme, qui décrivent le facteur
  # non pondéré ; positionnement_ecart_note suit, inchangée.
  positionnement_pondere = paste(
    "Positionnement par SMR pondéré par les montants (etapes/positionnement/parametres/methode) : pour chaque segment,",
    "theta^w = D^w / A^w (etapes/positionnement/resultat/smr_pondere), où D^w est la somme des montants des",
    vt("pluriel"), "observés et A^w = somme des E^w_x (-ln(1 - q~_x)) le montant attendu sous la table de référence,",
    "sur les montants exposés des cellules de la plage d'âges déclarée (etapes/positionnement/parametres/plage_ages). La",
    "table positionnée vaut q_x = 1 - (1 - q~_x)^theta^w aux seuls âges de cette plage : elle multiplie par theta^w",
    vt("force"), "de la référence, supposée constante sur chaque année d'âge. Hors de la plage, rien n'est produit. Le",
    "facteur non pondéré theta = O / A, O et A étant les nombres", vt("de_pluriel"), "observés et attendus",
    "(etapes/positionnement/resultat/smr), est restitué à côté et n'entre pas dans la table. Les deux facteurs",
    "n'estiment pas la même grandeur si", vt("mortalite"), "dépend du montant ; leur écart peut aussi ne tenir qu'au",
    "hasard, et l'outil ne le teste pas."),
  positionnement_forme_ponderee = paste(
    "La méthode suppose que", vt("mortalite"), "du segment, pondérée par les montants, a, sur la plage, la forme de la",
    "table de référence à un facteur près. Les deux intervalles de theta^w et de la table positionnée ne couvrent que",
    "l'incertitude sur ce facteur, non l'écart de forme. Ils se lisent comme ceux des taux pondérés de l'étape brut : lire",
    "concentration_montant avant les bornes. Aucun verdict ni seuil. L'écart à la note de méthode, décrit ci-après pour",
    "theta et E^c, vaut de même pour theta^w et E^w."),
  # Section etape_validation, sous la même condition (#633 ; ADR 0012, annotation
  # du 24/12/2026, (a) ; texte d'actuary) : en tête de la section, à la place des
  # mentions de relation, d'hypothèse nulle, d'hypothèses des tests, de
  # multiplicité et de Monte-Carlo.
  validation_ponderee = paste(
    "Pondération par les montants : cette étape restitue le rapport des montants des", vt("pluriel"), "observés aux",
    "montants attendus (etapes/validation/resultat/rapport_oa_pondere et sous_groupes_ponderes), sans aucun test. Une",
    "table pondérée n'est donc pas testée par cette construction. Les tests et les autres statistiques en nombres",
    "(résidus, écarts moyens, intervalles de fluctuation) se lisent dans une construction sans le rôle « montant » ; sous",
    "la relation « positionnee », ils y portent sur la table positionnée non pondérée. Sous les relations « independante »",
    "et « ajustee_hors_outil », le rapport en nombres reste donné ici (etapes/validation/resultat/statistiques,",
    "statistique smr, et sous_groupes). Aucun tirage n'est effectué : replications et graine sont sans effet. Un rapport",
    "en montants est souvent plus variable qu'un rapport en nombres. Là où des intervalles sont donnés, ils sont deux,",
    "côte à côte : celui de Fay-Feuer est le plus souvent trop large, le log-normal peut être beaucoup trop étroit ;",
    "plus ils diffèrent, plus l'incertitude tient à quelques montants. Lire concentration_montant, et",
    "concentration_montant_reste sous la relation « positionnee », avant les bornes. Sous cette relation, ils comparent un",
    "sous-groupe à son segment : ils portent sur l'écart de forme, non sur le niveau de la table."),
  # Section table_finale et export, si table/ponderation n'est pas NULL (#632 ;
  # ADR 0025, annotation du 24/12/2026, (b) ; textes d'actuary et de
  # regulatory, M1210). Les quatre premières entourent les trois éléments de la
  # définition. Sous une transition du contrat, où la pondération est refusée,
  # la seconde mention est sans objet et jamais rendue.
  table_ponderee_1 = paste(
    "Table pondérée par les montants (table/ponderation), et non par têtes : les taux rapportent les montants des",
    vt("pluriel"), "aux montants exposés. Montant déclaré : nature "),
  table_ponderee_2 = ", date de mesure « ",
  table_ponderee_3 = " », montant ",
  table_ponderee_4 = paste(
    " de réassurance. La table dépend de la répartition des montants entre les assurés du portefeuille observé : elle",
    "ne se transpose pas, sans justification, à une autre définition du montant, à un portefeuille dont les montants",
    "sont répartis autrement, ni à un calcul en nombre de têtes. Sous cette pondération, aucun test statistique de",
    "fidélité aux observations n'est calculé. Le moteur ne vérifie pas la définition déclarée."),
  table_ponderee_certification = if (identical(etat_de, "tete")) paste(
    "Les articles A132-18 du Code des assurances, A223-8 du code de la mutualité et A932-3-11 du code de la sécurité",
    "sociale, qui demandent qu'une table d'expérience soit établie d'après des données d'expérience et certifiée par un",
    "actuaire indépendant agréé, ne disent rien d'une pondération par les montants : l'outil ne conclut pas sur ce",
    "point. Pour une table certifiée, il revient au certificateur d'apprécier cette pondération et de définir les",
    "conditions d'application et de validité de la table. Les Lignes directrices mortalité de l'Institut des actuaires",
    "(2006, chap. 1, II.1) signalent que, pour des montants nets de réassurance, « un changement du programme de",
    "réassurance peut rendre la table de mortalité d'expérience caduque ».")
  else "Sans objet : pondération par les montants refusée sous une transition du contrat.",
  # Section table_finale et export, pour toute table finale dont l'état
  # d'arrivée est le décès (#628 ; ADR 0012, annotation du 24/12/2026 ; textes
  # d'actuary et de regulatory) ; jamais rendue sous une transition du contrat.
  table_du_moment = moment(paste(
    "Table du moment : elle décrit la mortalité de la période d'observation déclarée (fiche/plan/periode) et ne",
    "comporte aucune évolution future de la mortalité, hors ce qu'une marge déclarée (table/marge) représenterait.")),
  # La même sous la marge par quantile (#531 ; texte visé par regulatory-approfondi,
  # 28/12/2026, 2.3).
  table_du_moment_quantile = moment(paste(
    "Table du moment : avant marge, elle décrit la mortalité de la période d'observation déclarée",
    "(fiche/plan/periode). Elle ne comporte aucune évolution future de la mortalité, et la marge par quantile",
    "(table/marge) n'en représente aucune : elle ne tient compte que de l'incertitude d'estimation.")),
  # Section etape_lissage (#223 ; spécification de forme (0')(b)
  # d'actuary-approfondi, § 5) : mentions de la méthode wh_quadratique ;
  # aucune mention d'unité (amendement d'actuary du 11/11/2026, point 6).
  lissage_quadratique = paste(
    "Lissage de Whittaker-Henderson, critère quadratique (etapes/lissage/parametres/methode = wh_quadratique) :",
    "par segment, g minimise M = F + h S, F = somme des w_x (g_x - q^_x)^2, S = somme des (Delta^z g_x)^2, sur la",
    "plage d'âges déclarée, q^ estimateur binomial de l'étape brut (Lignes directrices, chap. 3, IV.2.a).",
    "parametre_lissage est h, déclaré ; aucun critère de choix de h n'est donné par la source. Les cellules de",
    "poids nul (état interpolee) sont interpolées ; aucune extrapolation hors de la plage."),
  lissage_conservation = paste(
    "Sous la pondération exposition, somme des E^i g = somme des D exactement, et somme des x E^i g = somme des",
    "x D pour z >= 2 seulement (la seconde identité, énoncée sans condition par les Lignes directrices, p. 32-33,",
    "est fausse pour z = 1) ; résidus dans etapes/lissage/resultat/segments. Sous la pondération uniforme, aucune",
    paste0("conservation des ", vt("pluriel"), ".")),
  # Méthode wh_poisson (#225 ; spécification de forme (0')(b), § 3) : mêmes
  # éléments, règle « lambda » (mention lissage_echelle reprise).
  lissage_poisson = paste(
    "Lissage de Whittaker-Henderson, vraisemblance de Poisson pénalisée (etapes/lissage/parametres/methode =",
    "wh_poisson) : par segment, theta = ln mu maximise l_P(theta) = somme des [D_x theta_x - E^c_x exp(theta_x)] -",
    "lambda S / 2, S = somme des (Delta^z theta_x)^2, sur la plage d'âges déclarée, D et E^c statistiques de",
    "l'estimateur poisson de l'étape brut (G. Biessy, « Whittaker-Henderson Smoothing Revisited », § 4.1),",
    "calculé par l'algorithme itératif de la source (annexe D, algorithme 1), complété de règles non tirées de la",
    "source ; q = 1 - exp(-exp(theta)). parametre_lissage est lambda, déclaré (critere_lissage = declare) ou",
    "choisi comme maximiseur local de la LAML, approximation de Laplace de la vraisemblance marginale",
    "(critere_lissage = laml ; § 5.4), sur l'intervalle déclaré intervalle_lissage (grille de ln lambda, puis",
    "méthode de Brent si le meilleur point de la grille est intérieur ; état lambda_a_la_borne si c'est une",
    "borne, lambda retenu étant alors la borne déclarée, sans recherche de Brent). Bornes de",
    "crédibilité : intervalles bayésiens asymptotiques, conditionnels au paramètre de lissage retenu, qui ne sont",
    "pas des intervalles de confiance (couverture fréquentiste non établie). Les cellules sans exposition",
    "(état interpolee) sont interpolées ; aucune extrapolation hors de la plage ; constantes numériques et règles",
    "non tirées de la source dans etapes/lissage/parametres (constantes, hypothese)."),
  lissage_conservation_poisson = paste(
    "Somme des E^c mu^ = somme des D (SMR = 1) par l'équation du score, et somme des x E^c mu^ = somme des x D",
    "pour z >= 2, à la convergence de l'algorithme près ; résidus dans etapes/lissage/resultat/segments."),
  lissage_echelle = paste(
    "parametre_lissage est h (pénalité sur q) sous wh_quadratique et lambda (pénalité sur ln mu) sous wh_poisson :",
    "grandeurs d'échelles différentes, jamais comparables d'une méthode à l'autre."),
  # Section etape_positionnement (#167 ; spécification d'actuary-approfondi,
  # § 7, textes acceptés sans lecture de regulatory, M289, Q7 ; notation de la
  # section validation : theta, q~, somme) ; la mention
  # validation_unite_contrat y est reprise sous la même condition.
  positionnement_methode = paste(
    "Positionnement par SMR (etapes/positionnement/parametres/methode) : pour chaque segment, theta = O / A, où O est le nombre", vt("de_pluriel"), "observés et",
    "A = somme des E^c_x (-ln(1 - q~_x)) le nombre", vt("de_pluriel"), "attendus sous la table de référence, sur l'exposition",
    "centrale des cellules de la plage d'âges déclarée (etapes/positionnement/parametres/plage_ages). La table",
    "positionnée vaut q_x = 1 - (1 - q~_x)^theta aux seuls âges de cette plage : elle multiplie par theta", vt("force"),
    "de la référence, supposée constante sur chaque année d'âge. Hors de la plage, rien n'est",
    "produit."),
  positionnement_forme = paste(
    "La méthode suppose que", vt("mortalite"), "du segment a, sur la plage, la forme de la table de référence à un",
    "facteur près. Les intervalles de theta et de la table positionnée ne couvrent que l'incertitude sur ce",
    "facteur, non l'écart de forme, que mesure l'étape validation. Aucun verdict ni seuil."),
  positionnement_ecart_note = paste(
    "Écart à la note de méthode (etapes/positionnement/parametres/reference_methode, référence de place, écrite",
    "pour construire « la table de mortalité propre d'un organisme », § 1, p. 1/13) : en son § 3.1 (p. 3/13), la",
    "note applique le SMR « aux probabilités conditionnelles de décès de la référence » (q_x = SMR q~_x dans la",
    "notation de l'outil ; la note écrit q~ pour la table positionnée et q^réf pour la référence) et prend pour",
    "attendus la somme des E q~, E étant son « exposition au risque », temps d'observation (§ 2.3, p. 3/13), que",
    "l'outil lit comme l'exposition centrale E^c ; l'outil multiplie", vt("force"), "de la référence et prend pour",
    "attendus la somme des E^c (-ln(1 - q~)), comme l'étape validation. Sur les mêmes cellules, le SMR du § 3.1 est",
    "donc supérieur à theta dès que O > 0, car q~ < -ln(1 - q~). Le § 1 (p. 1/13) applique le coefficient « aux",
    "forces de mortalité de la référence », sans donner la formule du SMR : l'écart sur la grandeur multipliée",
    "est un écart au § 3.1 seul, et le § 1 ne tranche pas celui des attendus. À coefficient égal c, 1 - (1 - q~_x)^c",
    "et c q~_x diffèrent",
    # Sous une transition du contrat, transposition de la méthode (précédent M772).
    if (identical(etat_de, "tete")) "d'autant plus que q~_x est grand."
    else "d'autant plus que q~_x est grand. L'outil transpose à la transition étudiée la méthode de la note."),
  # Méthode 2, modèle relationnel de Brass (#588 ; avis de forme (0'') de
  # B65, G5 ; textes à viser par actuary-approfondi) ; positionnement_brass
  # emploie le vocabulaire de la transition (vt("force"), comme la méthode
  # 1), les deux autres sont identiques sous les deux porteurs.
  positionnement_brass = paste(
    "Positionnement par le modèle relationnel de Brass (etapes/positionnement/parametres/methode = brass) : pour",
    "chaque segment, logit q_x = alpha + beta logit q~_x aux âges de la plage d'âges déclarée",
    "(etapes/positionnement/parametres/plage_ages), soit", vt("force"), "mu_x = ln(1 + exp(alpha + beta logit",
    "q~_x)), supposée constante sur chaque année d'âge. alpha et beta sont estimés par maximum de vraisemblance de Poisson",
    "(D_c de loi de Poisson d'espérance E^c_c mu_c, sur l'exposition centrale des cellules retenues de la plage),",
    "par un algorithme itératif de Fisher à demi-pas, partant de la référence elle-même (alpha = 0, beta = 1),",
    "puis, s'il échoue, par un second passage depuis le même départ, l'algorithme de Newton-Raphson sur",
    "l'information observée (passage retenu : etapes/positionnement/resultat/ajustement, colonne algorithme) ;",
    "constantes d'arrêt, plafonds et tolérance de rang dans etapes/positionnement/parametres/constantes, itérations",
    "dans etapes/positionnement/resultat/ajustement. Les bornes de la table positionnée sont les images des",
    "intervalles de Wald ponctuels de alpha + beta logit q~_x ; aucune borne exacte. Hors de la plage, rien n'est",
    "produit."),
  positionnement_brass_forme = paste(
    "La méthode suppose que le logit des taux du segment est, sur la plage, une fonction affine du logit des taux",
    "de la référence. Les intervalles ne couvrent que l'incertitude sur alpha et beta, à chaque âge séparément,",
    "non l'écart de forme, que mesure l'étape validation ; ils ne sont pas gonflés par la dispersion restituée",
    "(etapes/positionnement/resultat/ajustement, colonne dispersion). Aucun verdict ni seuil."),
  positionnement_brass_ecart_note = paste(
    "Écart à la note de méthode (etapes/positionnement/parametres/reference_methode, référence de place) :",
    "l'outil estime alpha et beta par maximum de vraisemblance de Poisson sur l'exposition centrale, et non par le",
    "critère de la note ; il ne retient aucun terme en temps et ne produit rien hors de la plage, la fermeture",
    "relevant d'une étape propre."),
  # Méthode 3, GLM de Poisson avec référence (#589 ; avis de forme (0'') de
  # B65, G5 ; textes visés par actuary-approfondi, C3 à C5) ;
  # positionnement_glm_reference emploie le vocabulaire de la transition
  # (vt("force"), comme les méthodes 1 et 2), positionnement_glm_reference_forme
  # omet sous le contrat l'exemple des tables de mortalité ; _ecart_note est
  # identique sous les deux porteurs.
  positionnement_glm_reference = paste(
    "Positionnement par un modèle de Poisson avec référence (etapes/positionnement/parametres/methode =",
    "glm_reference) : pour chaque segment, ln mu_x = beta0 + beta1 ln mu~_x + beta2 x aux âges de la plage d'âges",
    "déclarée (etapes/positionnement/parametres/plage_ages), où mu~_x = -ln(1 - q~_x) est", vt("force"),
    "de la référence et mu_x celle du segment, supposées constantes sur chaque année d'âge, et q_x = 1 -",
    "exp(-mu_x). beta0, beta1 et beta2 sont estimés par maximum de vraisemblance de Poisson (D_c de loi de",
    "Poisson d'espérance E^c_c mu_c, sur l'exposition centrale des cellules retenues de la plage), par un",
    "algorithme itératif de Fisher à demi-pas, partant de la solution de la méthode smr (beta0 = ln theta, theta",
    "= O / A, rapport des observés aux attendus de la référence sur ces cellules, beta1 = 1, beta2 = 0) ; constantes d'arrêt, plafonds et tolérance de rang dans",
    "etapes/positionnement/parametres/constantes, itérations dans etapes/positionnement/resultat/ajustement. La",
    "méthode smr est le cas beta1 = 1, beta2 = 0 : etapes/positionnement/resultat/rapport_vraisemblance compare",
    "les deux ajustements sur les mêmes cellules (2 degrés de liberté, p asymptotique), sans verdict. Les bornes",
    "de la table positionnée sont les images des intervalles de Wald ponctuels de beta0 + beta1 ln mu~_x + beta2",
    "x ; aucune borne exacte. Hors de la plage, rien n'est produit."),
  positionnement_glm_reference_forme = paste(
    "La méthode suppose que le logarithme des taux instantanés du segment est, sur la plage, une fonction affine",
    "du logarithme de ceux de la référence et de l'âge. Quand ln mu~_x est presque une fonction affine de l'âge",
    # Sous une transition du contrat, sans l'exemple des tables de mortalité
    # (précédent de validation_unite_non_determinee, M772 ; texte de la
    # variante à viser par actuary-approfondi).
    if (identical(etat_de, "tete"))
      "sur la plage (cas des tables de mortalité usuelles aux âges adultes, de forme proche de celle de Gompertz ;"
    else "sur la plage (cas d'une référence de forme proche de celle de Gompertz ;",
    "affine exactement, la méthode est refusée), les coefficients pris isolément sont mal déterminés, sans que les",
    "valeurs ajustées le soient nécessairement (bornes de la table positionnée) ;",
    "etapes/positionnement/resultat/colinearite le décrit (conditionnement, facteur d'inflation de la variance,",
    "corrélation de beta1 et beta2), sans seuil ni verdict. Les intervalles ne couvrent que l'incertitude sur les",
    "coefficients, à chaque âge séparément, non l'écart de forme, que mesure l'étape validation ; ils ne sont pas",
    "gonflés par la dispersion restituée (etapes/positionnement/resultat/ajustement, colonne dispersion). Aucun",
    "verdict ni seuil."),
  positionnement_glm_reference_ecart_note = paste(
    "\u00c9cart \u00e0 la note de m\u00e9thode (etapes/positionnement/parametres/reference_methode, r\u00e9f\u00e9rence de place) : la",
    "note \u00e9crit le mod\u00e8le sur mu_x (mu_x = beta0 + beta1 log q~_x + beta2 x + beta3 t + beta4 x t) et en tire q_x =",
    "exp(beta0 + beta1 log q~_x + \u2026) ; l'outil mod\u00e9lise ln mu_x (lien log, d\u00e9calage ln E^c sur l'exposition",
    "centrale), prend pour covariable de la r\u00e9f\u00e9rence ln mu~_x et non log q~_x, en d\u00e9duit q_x = 1 - exp(-mu_x), ne",
    "retient aucun terme en temps ni en \u00e2ge \u00d7 temps et ne produit rien hors de la plage, la fermeture relevant",
    "d'une \u00e9tape propre."),
  # Section etape_homogeneite (#168 ; spécification d'actuary-approfondi, § 6,
  # texte proposé) ; la mention validation_unite_contrat y est reprise sous
  # la même condition (avis de forme (0''), F10). Phrases de l'écart minimal
  # détectable ajoutées en fin (#218, spécification, § 8) : noms des
  # constantes, non leurs valeurs (rapport sans calcul, ADR 0012).
  homogeneite_portee = paste(
    "Test d'homogénéité entre segments : hypothèse nulle, dans chaque cellule de la plage (âge, et année civile si",
    "par_annee), un taux commun à tous les segments, sur l'exposition centrale ; tests du score conditionnels aux",
    vt("pluriel"), "de chaque strate : la cellule (global, par tranche d'âge déclarée) ou la cellule croisée avec la modalité",
    "de l'autre variable (par variable de segmentation conditionnellement à l'autre). Diagnostic sans verdict ni seuil : un test non significatif n'établit pas l'homogénéité, surtout",
    "sur une base modeste ; la décision de regrouper reste à l'utilisateur et se déclare par la segmentation du",
    "plan. Aucune correction de multiplicité. Écart minimal détectable (etapes/homogeneite/resultat/ecart_minimal) :",
    "pour chaque segment, le facteur theta appliqué à sa seule force dans toutes les cellules que le test global",
    "détecterait avec la puissance puissance_ecart_minimal au niveau niveau_ecart_minimal (conventions,",
    "etapes/homogeneite/parametres), en deux branches (theta > 1, theta < 1), conditionnellement aux", vt("pluriel"), "de",
    "chaque strate ; approximation asymptotique ; il mesure ce que les données portent, sans rien dire de",
    "l'homogénéité réelle. Le signal ecart_minimal_detectable (seuil conventionnel seuil_ecart_minimal) est un",
    "avertissement, pas un verdict : aucune p-valeur n'est comparée à un niveau."),
  # Section etape_coherence_regularite (#144 ; spécification de forme, § 3 :
  # texte de portée du § 5 de la spécification, D8 ; comparaison aux tables
  # de référence, choix de l'outil non attribué à la p. 36, M415 ; mention de
  # convention).
  coherence_portee = paste(
    "Pour les critères de régularité et de fidélité, les Lignes directrices écrivent : « sauf erreur de construction",
    "manifeste, les résultats de ces tests ne permettront pas de rejeter la table construite, ils donneront, en",
    "revanche, des éléments d'appréciation de sa qualité » (chap. 4, III, p. 38). Pour la cohérence des taux, elles",
    "prescrivent la vérification de la croissance des taux avec l'âge (« il faut s'assurer que les taux obtenus sont",
    "cohérents entre eux », chap. 4, II, p. 36 ; II.1, p. 37) et de l'ordre entre segments (« il faut vérifier »,",
    "II.3, p. 37), sans règle de rejet ; la croissance des différences premières n'est présentée que comme une",
    "vérification utile (« Il peut également être intéressant de vérifier », II.1, p. 37). Pour l'ordre entre",
    "segments, un défaut appelle à « rechercher des explications » (II.3, p. 37). L'outil restitue les valeurs et les",
    "âges où une inégalité n'est pas vérifiée, sans verdict ni seuil ; l'appréciation revient à l'actuaire."),
  coherence_comparaison = paste(
    "Les tables de référence désignées sont évaluées côte à côte, par choix de l'outil ; la comparaison n'est pas",
    "prescrite par les Lignes directrices."),
  coherence_convention = paste(
    "Convention d'âge de chaque table évaluée (etapes/coherence_regularite/parametres/tables, colonne",
    "convention_age) : pour la table construite, la convention retenue de l'étape exposition ; pour une table de",
    "référence, non portée par l'objet table_reference, qui n'a pas de champ de convention d'âge : la vérifier dans",
    "sa source (colonne source)."),
  # Section etape_validation (#4 ; M258 : textes acceptés ; ADR 0012, seconde
  # annotation du 06/11/2026, (b)). Première phrase de validation_sans_verdict
  # (validation_sans_verdict_table) conditionnelle à la relation (#167,
  # spécification, § 8 ; F9) : rendue dans le même paragraphe, hors relation
  # positionnee. Sous independante et ajustee_hors_outil, la phrase suit la
  # présence de l'étape positionnement (décision du mainteneur du 08/11/2026,
  # sur avis d'actuary) : validation_sans_verdict_table_positionnement si elle
  # est au plan, validation_sans_verdict_table sinon.
  validation_sans_verdict_table = paste(
    "Aucune table positionnée n'est produite : la table de référence est prise telle quelle."),
  validation_sans_verdict_table_positionnement = paste(
    "La validation porte sur la table de référence citée par l'étape validation, prise telle quelle",
    "(etapes/validation/parametres/table_reference) ; la table positionnée produite par l'étape positionnement de",
    "cette construction n'est pas validée par cette étape (relation « positionnee » pour la valider)."),
  validation_sans_verdict = paste(
    "Aucun verdict ni seuil : aucune p-valeur n'est comparée à un niveau, et le moteur ne conclut pas sur",
    "l'adéquation de la table."),
  validation_independante = paste(
    "Relation « independante » (etapes/validation/parametres/relation_table) : la table est déclarée indépendante",
    "des observations, aucun paramètre n'est estimé sur ces données (p = 0, ddl = n, nombre de cellules",
    "retenues)."),
  validation_ajustee = paste(
    "Relation « ajustee_hors_outil » (etapes/validation/parametres/relation_table) : la table a été ajustée hors",
    "de l'outil, sur des données qui peuvent recouper celles-ci ; le nombre de paramètres estimés n'est pas établi",
    "(état ddl_non_etabli). Aucune p-valeur (asymptotique, exacte ou de Monte-Carlo), aucun intervalle, aucune",
    "espérance ni variance sous H0, aucune statistique standardisée n'est produite, et aucun tirage de",
    "Monte-Carlo n'est effectué ; seules les grandeurs descriptives le sont."),
  # Relation positionnee (#167, spécification, § 8, texte proposé ; F9).
  validation_positionnee = paste(
    "Relation « positionnee » : la table validée est la table positionnée de cette construction",
    "(etapes/positionnement), dont le facteur theta a été estimé sur ces mêmes cellules (un paramètre par",
    "segment, ddl = n - S). Le SMR de la table positionnée vaut 1 par construction : ni intervalle ni p-valeur ne",
    "sont produits pour lui. Les lois sous H0 sont prises conditionnellement aux", vt("pluriel"), "observés de chaque segment",
    "(binomiale par cellule ou sous-groupe, multinomiale pour les réplications de Monte-Carlo), qui ne dépendent",
    "pas de theta."),
  # Relation lissee (#224, spécification de forme, § 4).
  validation_lissee = paste(
    "Relation « lissee » : la table validée est la table lissée de cette construction (étape lissage), estimée",
    "sur ces mêmes cellules ; ses degrés de liberté effectifs nu_s (etapes/validation/parametres/ddl_effectifs) ne",
    "sont en général pas entiers. Les p asymptotiques de X² et G² sont calculées à n - somme des leviers des cellules",
    "retenues degrés de liberté (colonne levier de la table lissée ; par segment, ddl_effectifs_retenus ; = n -",
    "somme des nu_s en arithmétique exacte, quand toute cellule pondérée par le lissage est retenue), au statut",
    "d'approximation non",
    "établie ; le SMR et les sous-groupes sont descriptifs. Dans un segment qui compte exactement d_s cellules",
    "pondérées (colonne ponderee de la table lissée), d_s dimension de l'espace non pénalisé du lissage (égale à",
    "l'ordre des différences z sous Whittaker-Henderson), d_s >= 1, le lissage interpole : la somme de ses leviers retenus est posée au nombre de ses cellules retenues",
    "pondérées, et sa contribution au ddl est le nombre exact de ses cellules retenues non pondérées (0 si toutes",
    "sont pondérées) ; colonne interpolation_exacte. Si le ddl est inférieur à 1, aucune p n'est produite",
    "(contraint_par_lissage)."),
  validation_h0 = paste(
    "Hypothèse nulle : D_c ~ Poisson(A_c) indépendants, A_c = E^c_c mu~_c, mu~_c = -ln(1 - q~_c) ; exacte avec",
    "l'exposition centrale E^c tenue pour fixe, asymptotique sous le modèle de survie (E^c aléatoire)."),
  # Hypothèse nulle sous la relation positionnee (#167 ; C2 d'actuary du
  # 07/11/2026, texte arrêté).
  validation_h0_positionnee = paste(
    "Hypothèse nulle : D_c ~ Poisson(theta_s A~_c) indépendants, A~_c = E^c_c mu~_c, mu~_c = -ln(1 - q~_c), theta_s",
    "inconnu, un par segment ; attendus de la table positionnée A_c = theta^_s A~_c",
    "(etapes/positionnement/resultat/smr). Conditionnellement aux", vt("pluriel"), "observés O_s de chaque segment, les", vt("pluriel"),
    "des cellules retenues du segment suivent la loi multinomiale (O_s ; pi_c), pi_c = A_c / A_s, libre de",
    "theta_s : exacte avec l'exposition centrale E^c tenue pour fixe, asymptotique sous le modèle de survie (E^c",
    "aléatoire)."),
  # Relation positionnee après un positionnement ajusté par maximum de
  # vraisemblance (brass, #588 ; avis de forme (0'') de B65, G5), communes
  # aux méthodes 2 et 3, sans mot de la transition ; l'hypothèse nulle est
  # le texte de HYPOTHESE_VALIDATION_POSITIONNEE_AJUSTEE_PAR_ETAT_DE (module
  # validation), sans sa parenthèse d'unité (le rapport porte sa mention
  # d'unité), recopié ici (R/rapport.R est évalué avant R/validation.R à
  # l'installation) ; égalité gardée par
  # tests/unitaires/test_positionnement_brass.R.
  validation_positionnee_ajustee = paste(
    "Relation « positionnee » : la table validée est la table positionnée de cette construction",
    "(etapes/positionnement), ajustée sur ces mêmes cellules par maximum de vraisemblance (p paramètres par",
    "segment, etapes/positionnement/parametres/parametres_estimes ; ddl = n - p S). Aucune loi exacte sous",
    "hypothèse nulle n'est établie : le SMR et les sous-groupes sont descriptifs, et ni la variance de X² sous H0",
    "ni aucun intervalle de fluctuation n'est produit. Les seuls moments produits, l'espérance du nombre de signes",
    "positifs et l'espérance et la variance du nombre de suites, sont calculés comme si les attendus étaient connus",
    "d'avance (colonne statut). Si le ddl vaut 0, aucune p n'est produite (contraint_par_positionnement)."),
  validation_h0_positionnee_ajustee = paste(
    "H0 : D_c ~ Poisson(E^c_c mu_c) indépendants, mu_c de la forme du positionnement",
    "(etapes/positionnement/parametres/methode), p paramètres inconnus par segment",
    "(etapes/positionnement/parametres/parametres_estimes) estimés par maximum de vraisemblance sur ces mêmes",
    "cellules ; A_c = E^c_c mu^_c (colonne taux_positionne de etapes/positionnement/resultat/cellules) ; aucune loi",
    "exacte ; X2 et G2 : loi du khi-deux à n - p S degrés de liberté, asymptotique ; suites : attendus tenus pour",
    "connus d'avance, niveau non établi ; signes et Wilcoxon : aucune p ; unités d'observation indépendantes",
    "; cellule [x, x+1) de la convention dernier_anniversaire."),
  validation_hypotheses_tests_positionnee_ajustee = paste(
    "Sous la relation « positionnee » après un positionnement ajusté par maximum de vraisemblance, les p-valeurs",
    "de X² et G² sont asymptotiques (loi du khi-deux à n - p S degrés de liberté), leur niveau réel à exposition",
    "finie n'étant pas établi. Celles des suites, calculées comme si les attendus étaient connus d'avance (colonne",
    "statut), n'ont pas de niveau établi, la table étant ajustée sur ces mêmes cellules. Aucune p-valeur n'est",
    "produite pour les signes ni pour Wilcoxon ; le nombre de signes positifs se lit à côté de son espérance. Aucune",
    "p-valeur de Monte-Carlo n'est produite."),
  validation_monte_carlo_positionnee_ajustee = paste(
    "Aucune p-valeur de Monte-Carlo : après un positionnement ajusté par maximum de vraisemblance, une réplication",
    "devrait réajuster la table positionnée ; aucun tirage n'est effectué",
    "(etapes/validation/resultat/monte_carlo/tirages_effectues = 0)."),
  # Complément sous la méthode glm_reference (#589 ; avis
  # d'actuary-approfondi, C6), émis après validation_positionnee_ajustee
  # (texte commun aux méthodes 2 et 3, inchangé) ; aucun mot de la
  # transition.
  validation_positionnee_glm_reference = paste(
    "Sous la méthode glm_reference, la constante du modèle impose O = A dans chaque segment, à la convergence de",
    "l'algorithme près (équation du score de beta0) : le SMR global, et celui de tout sous-groupe qui contient,",
    "pour chaque segment qu'il touche, toutes les cellules retenues de ce segment ou dont ce segment est saturé",
    "(n_s = p), vaut 1 par construction (état contraint_par_positionnement) et ne renseigne pas sur l'adéquation",
    "de la table positionnée ; les autres sous-groupes restent descriptifs (état",
    "non_etabli_sous_positionnement)."),
  # Hypothèse nulle sous la relation lissee : texte de l'élément de même
  # etat_de de HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE (module validation ;
  # #224, spécification de forme, § 4 ; élément contrat, #479), recopié ici
  # (R/rapport.R est évalué avant R/validation.R à l'installation) ; égalité
  # gardée par tests/unitaires/test_validation_lissee.R.
  validation_h0_lissee = paste(
    "Aucune loi exacte sous hypothèse nulle : A_c = E^c_c mu_c, mu_c = -ln(1 - g_c), g_c taux de la table lissée de",
    "cette construction, ajustée sur ces", vt("pluriel"), "(nu_s degrés de liberté effectifs par segment) ; seules sont produites",
    "les p asymptotiques de X2 et G2 à n - somme des leviers des cellules retenues degrés de liberté (= n - somme des",
    "nu_s en arithmétique exacte, quand toute cellule pondérée par le lissage est retenue) et les p des suites, attendus",
    "tenus pour connus d'avance, au statut d'approximation non établie ; aucune p des signes ni de Wilcoxon ; aucune p",
    "n'est produite si n - somme des leviers des cellules retenues < 1 (état contraint_par_lissage) ;",
    "unités d'observation indépendantes ; cellule [x, x+1) de la convention dernier_anniversaire."),
  validation_hypotheses_tests = paste(
    "Les p-valeurs asymptotiques et exactes des signes, des suites et de Wilcoxon reposent sur une hypothèse",
    "qui n'est pas H0 (i) (colonne statut) ; seules les p-valeurs de Monte-Carlo ont un niveau garanti sous",
    "H0 (i), exposition tenue pour fixe."),
  # Hypothèses des tests sous la relation lissee, à la place de
  # validation_hypotheses_tests (#245, b ; avis d'actuary du 12/11/2026) ; texte
  # de #650 (spécification du 01/01/2027, § 16.3), dont l'avertissement sur les
  # taux presque nuls entre deux âges à événements (#408 ; § 16.5).
  validation_hypotheses_tests_lissee = paste(
    "Sous la relation « lissee », aucune p-valeur n'a de niveau établi, la table étant ajustée sur ces mêmes", vt("pluriel"), ":",
    "ni les p-valeurs asymptotiques de X² et G², ni celles des suites, calculées comme si les attendus étaient connus",
    "d'avance (colonne statut). Aucune p-valeur n'est produite pour les signes ni pour Wilcoxon ; le nombre de signes",
    "positifs se lit à côté de son espérance. Aucune p-valeur de Monte-Carlo n'est produite. Ces tests peuvent ne rien",
    "signaler quand le lissage donne des taux presque nuls entre deux âges à", vt("pluriel"), ": lire aussi la colonne",
    "qx de la table lissée et, sous la méthode wh_poisson, sa colonne borne_sup_credibilite."),
  validation_multiplicite = paste(
    "Aucune correction de multiplicité : chaque p-valeur (statistiques et sous-groupes) est marginale ; sous H0,",
    "la probabilité qu'au moins une de ces p-valeurs soit petite croît avec leur nombre."),
  validation_monte_carlo = paste(
    "p-valeurs de Monte-Carlo : p_MC = (1 + K) / (B + 1), K nombre de réplications D*_c ~ Poisson(A_c) dont la",
    "statistique est au moins aussi extrême que l'observée (queue supérieure pour X² et G², inférieure pour les",
    "suites ; pour les signes et Wilcoxon, p = min(1, 2 min(p_inf, p_sup)), chaque queue de la forme",
    "(1 + K) / (B + 1)), B = etapes/validation/parametres/replications ;",
    "nombre de tirages effectués : etapes/validation/resultat/monte_carlo/tirages_effectues. Niveau exact,",
    "exposition tenue pour fixe : P_H0(p_MC <= alpha) <= alpha. Pour X² et G², la statistique est formée sur des",
    "cellules regroupées (lignes statistique_regroupee) : dans chaque séquence, de l'âge le plus élevé au plus",
    "bas, jusqu'à etapes/validation/parametres/seuil_attendus_regroupement attendus au moins par groupe ; les",
    "séquences dont le total est inférieur sont réunies entières ; si le total général est inférieur, il n'y a",
    "qu'un groupe, et ces deux tests ne disent rien de plus que le SMR global. Les signes, les suites et Wilcoxon",
    "restent jugés cellule par cellule. Le niveau est exact à exposition tenue pour fixe. Sous le modèle de",
    "survie, un événement interrompt l'exposition : le niveau est approché pour X² et G² ; la p de Wilcoxon, et",
    "plus faiblement celle des signes, sont trop souvent petites quand beaucoup de cellules ont des attendus très",
    "faibles. Erreur de Monte-Carlo, due au nombre fini de réplications, distincte de l'erreur d'estimation :",
    "e = sqrt(B p_MC (1 - p_MC)) / (B + 1) pour X², G² et les suites ; e = sqrt(B p_MC (2 - p_MC)) / (B + 1) pour",
    "les signes et Wilcoxon, dont la p est le double d'une proportion ; cette seconde erreur est surestimée quand",
    "p_MC est voisine de 1."),
  # Déclinaison de validation_monte_carlo sous la relation positionnee
  # (#167, spécification, § 8 ; F9).
  validation_monte_carlo_positionnee = paste(
    "p-valeurs de Monte-Carlo : p_MC = (1 + K) / (B + 1), K nombre de réplications dont la statistique est au",
    "moins aussi extrême que l'observée (queue supérieure pour X² et G², inférieure pour les suites ; pour les",
    "signes et Wilcoxon, p = min(1, 2 min(p_inf, p_sup)), chaque queue de la forme (1 + K) / (B + 1)),",
    "B = etapes/validation/parametres/replications ; chaque réplication tire, pour chaque segment s, les", vt("pluriel"),
    "D*_c des cellules retenues selon la loi multinomiale (O_s ; pi_c), pi_c = A_c / A_s, conditionnellement aux",
    vt("pluriel"), "observés O_s du segment ; nombre de tirages effectués :",
    "etapes/validation/resultat/monte_carlo/tirages_effectues. Niveau exact conditionnellement aux O_s,",
    "exposition tenue pour fixe, quel que soit theta : P_H0(p_MC <= alpha) <= alpha. Pour X² et G², la statistique",
    "est formée sur des cellules regroupées (lignes statistique_regroupee) : dans chaque séquence, de l'âge le plus",
    "élevé au plus bas, jusqu'à etapes/validation/parametres/seuil_attendus_regroupement attendus au moins par",
    "groupe ; les séquences dont le total est inférieur sont réunies entières ; si chaque segment tient dans un",
    "seul groupe, ces deux p ne sont pas produites (état contraint_par_positionnement). Les signes, les suites et",
    "Wilcoxon restent jugés cellule par cellule. Le niveau est exact à exposition tenue pour fixe. Sous le modèle",
    "de survie, un événement interrompt l'exposition : le niveau est approché pour X² et G² ; la p de Wilcoxon, et",
    "plus faiblement celle des signes, sont trop souvent petites quand beaucoup de cellules ont des attendus très",
    "faibles. Erreur de Monte-Carlo, due au nombre fini de réplications, distincte de l'erreur d'estimation :",
    "e = sqrt(B p_MC (1 - p_MC)) / (B + 1) pour X², G² et les suites ; e = sqrt(B p_MC (2 - p_MC)) / (B + 1) pour",
    "les signes et Wilcoxon, dont la p est le double d'une proportion ; cette seconde erreur est surestimée quand",
    "p_MC est voisine de 1."),
  # Monte-Carlo sous la relation lissee (#224, spécification de forme, § 4).
  validation_monte_carlo_lissee = paste(
    "Aucune p-valeur de Monte-Carlo : sous la relation « lissee », une réplication devrait réajuster la table",
    "lissée ; aucun tirage n'est effectué (etapes/validation/resultat/monte_carlo/tirages_effectues = 0)."),
  validation_reference = paste(
    "Référence de méthode : etapes/validation/parametres/reference_methode (référence de place) ; statistiques",
    "sous leur forme usuelle, écarts à la note documentés ; le statut de chaque grandeur est dans la colonne",
    "statut de etapes/validation/resultat/statistiques."),
  # À la place de validation_reference sous une pondération par les montants
  # (#633 ; texte d'actuary) : statuts des rapports en montants compris.
  validation_reference_ponderee = paste(
    "Référence de méthode des grandeurs en nombres : etapes/validation/parametres/reference_methode (référence de",
    "place) ; les intervalles des rapports en montants n'en sont pas tirés. Statut de chaque grandeur : pour les",
    "rapports en montants, etapes/validation/parametres/statuts_montants ; pour les grandeurs en nombres, colonne",
    "statut de etapes/validation/resultat/statistiques et etapes/validation/parametres/statuts_sous_groupes."),
  validation_unite_contrat = paste(
    "Unité d'observation contrat, sans identifiant de tête (fiche/avertissement_unite) : la variance des décès",
    "est sur-dispersée d'un facteur phi = somme k^2 E / somme k E >= 1 (k nombre de contrats d'une tête) ; dès",
    "que phi > 1, les p-valeurs, intervalles et variances calculés sous l'hypothèse d'unités d'observation",
    "indépendantes sont faussés. Le sens de l'erreur est propre à chaque grandeur (colonne statut du résultat de",
    "l'étape) : à attendus grands (résultat asymptotique), les tests fondés sur la loi de Poisson des décès sont",
    "anti-conservateurs (p-valeurs trop petites) et les intervalles trop étroits ; à petits attendus, ce sens n'est",
    "pas établi en général, ni, à tout attendu, pour les tests des signes, des suites et de Wilcoxon. phi n'est pas",
    "mesurable sans identifiant de tête."),
  # Mention d'unité non déterminée (agrégats ; avis d'actuary du 08/11/2026
  # sur #169, point 3), reprise sous la même condition que
  # validation_unite_contrat, l'unité d'observation valant non_determinee.
  validation_unite_non_determinee = paste(
    "Unité d'observation non déterminée (agrégats ; fiche/avertissement_unite) : si les effectifs comptent des",
    "contrats, les événements des contrats d'une même tête ne sont pas indépendants ; la variance des événements",
    "est sur-dispersée d'un facteur au plus phi = somme k^2 E / somme k E >= 1 (k nombre de contrats d'une tête),",
    # Q1 de la spécification de #479 (M772) : sous une transition du contrat,
    # sans l'exemple du décès.
    if (identical(etat_de, "tete"))
      "atteint quand les événements d'une tête sont simultanés, comme un décès compté sur chacun de ses contrats ;"
    else "atteint quand les événements de la transition des contrats d'une même tête sont simultanés ;",
    "dès que la variance est sur-dispersée, les p-valeurs, intervalles et variances calculés sous l'hypothèse",
    "d'unités d'observation indépendantes sont faussés. Le sens de l'erreur est propre à chaque grandeur (colonne",
    "statut du résultat de l'étape) : à attendus grands (résultat asymptotique), les tests fondés sur la loi de",
    "Poisson des événements sont anti-conservateurs (p-valeurs trop petites) et les intervalles trop étroits ; à",
    "petits attendus, ce sens n'est pas établi en général, ni, à tout attendu, pour les tests des signes, des suites",
    "et de Wilcoxon. phi n'est pas mesurable sur des agrégats."),
  validation_ensemble = paste(
    "Table de modalité « ensemble » appliquée à chaque sexe de la segmentation",
    "(etapes/validation/parametres/appariement_sexe : ensemble_par_sexe)."),
  # Titres de la section etape_validation selon la relation (#167 ; critère
  # d'actuary du 07/11/2026) : independante, titre de SECTIONS_RAPPORT ;
  # ajustee_hors_outil et positionnee, ci-dessous (titre_section()).
  titre_validation_ajustee = paste(
    "Étape validation : statistiques de validation de la table de référence ajustée hors de l'outil"),
  titre_validation_positionnee = paste(
    "Étape validation : statistiques de validation de la table positionnée de cette construction"),
  titre_validation_lissee = paste(
    "Étape validation : statistiques de validation de la table lissée de cette construction"),
  # Titre de la section etape_positionnement sous la méthode brass (#588) :
  # celui de SECTIONS_RAPPORT nomme le SMR (méthode 1).
  titre_positionnement_brass = paste(
    "Étape positionnement : positionnement par le modèle relationnel de Brass sur une table de référence et table",
    "positionnée"),
  # Titre de la section etape_positionnement sous la méthode glm_reference
  # (#589).
  titre_positionnement_glm_reference = paste(
    "Étape positionnement : positionnement par un modèle de Poisson avec référence sur une table de référence et",
    "table positionnée"),
  # Titre de la section etape_homogeneite (#479, spécification, § 2.1) : sous
  # "tete", celui de SECTIONS_RAPPORT ; lu par titre_section().
  titre_homogeneite = paste(
    "Étape homogeneite : test d'homogénéité entre segments (tests du score conditionnels aux", vt("pluriel"),
    "de chaque strate)"),
  # Section etape_importance_exclusions (#69) : texte arrêté par le mainteneur
  # le 06/11/2026 (M259), sans citation de texte réglementaire ; la mention
  # validation_unite_contrat y est reprise sous la même condition (décision
  # Q-c du 06/11/2026).
  importance_exclusions_portee = paste(
    "Ces grandeurs mesurent le poids des lignes exclues par les règles d'exclusion déclarées (volumes,",
    "événements, exposition, SMR) et permettent d'apprécier l'importance des exclusions. Elles ne disent ni si",
    "les données exclues sont pertinentes, ni si leur exclusion est justifiée."),
  # Section donnees_recues (#163, option (a), M279 ; texte d'actuary du
  # 12/11/2026) : écrite une seule fois, après le tableau de la section, si au
  # moins une table de fiche/tables_reference est de statut synthetique.
  # texte révisé par actuary le 30/11/2026 après #397 ; génération ajoutée (#674)
  tables_reference_parametres = paste(
    "Tables de référence de statut synthetique : leurs paramètres (champ parametres des éléments de",
    "fiche/tables_reference) sont déclarés par l'appelant. Le moteur n'en contrôle que la forme : une liste",
    "dont chaque élément porte un nom non vide et unique et est un vecteur logical, integer, double ou",
    "character sans autre attribut que ses noms. Ni leurs valeurs ni leur cohérence avec les q_x de la table",
    "ne sont contrôlées. Une table de référence entre en valeurs : son empreinte (champ empreinte) porte sur",
    "son contenu (âge, sexe, année ou génération si présente, q_x), non sur ses métadonnées, et aucune étape de la",
    "construction ne se sert de ces paramètres dans un calcul."),
  # Section table_finale (#430 ; ADR 0020, points 11.2, 11.3, 16.10, 16.12 et
  # 16.13 ; spécification d'actuary-approfondi, § 1.8 et § 1.9) : textes
  # repris mot pour mot, visés au rendu ; m, omega et les bornes de la zone
  # fermée lus dans table/zone_fermee, écrits par l'écrivain, sans calcul.
  table_finale_absente = paste(
    "Table finale : non produite, le plan ne contient aucune \u00e9tape productrice (lissage ou positionnement)."),
  table_non_fermee = paste(
    "Table finale non ferm\u00e9e : elle s'arr\u00eate au dernier \u00e2ge de la plage de la table construite (param\u00e8tre",
    "`plage_ages` de l'\u00e9tape productrice) ; aucun \u00e2ge de fin de table n'est d\u00e9clar\u00e9 et aucun q = 1 n'est ajout\u00e9 ;",
    "un q = 1 \u00e9ventuel vient de la table construite (\u00e9tat du producteur), non d'une fermeture. Sans convention",
    "suppl\u00e9mentaire, elle ne permet pas de calculer une esp\u00e9rance de vie r\u00e9siduelle ni un facteur de rente",
    "au-del\u00e0 de cet \u00e2ge ; une fermeture est une \u00e9tape d\u00e9clar\u00e9e du plan (E2.12)."),
  # Section etape_comparaison (#524 ; ADR 0023, point 8.4) : mentions fixes,
  # choisies par lecture de valeurs de etapes/comparaison/resultat, jamais par
  # un calcul du rendu ; textes proposés par coder, visés par actuary, et par
  # regulatory pour ceux qui citent un texte (comparaison_sexe_* : rédaction de
  # regulatory-approfondi du 10/12/2026, visa de regulatory-approfondi du
  # 11/12/2026, contrôle de fin de branche de B58). comparaison_rente_viagere,
  # comparaison_provisions, comparaison_table_unique et les mentions de ligne
  # comparaison_rente_* : décisions du mainteneur du 10/12/2026 (M891 à M893,
  # M897), rédaction de regulatory-approfondi, réserves et variantes d'actuary
  # (2 a, 2 b, 2 f, 2 g, formule de M897), visas d'actuary (fond) et de
  # regulatory (conformité) du 10/12/2026, repris mot pour mot ; parenthèse
  # sur la table d'expérience sans distinction de sexe (colonne sexe_concordant
  # sans valeur) de comparaison_rente_viagere et comparaison_provisions :
  # rédaction de regulatory, prise d'acte du mainteneur du 11/12/2026 (M901),
  # reprise mot pour mot.
  comparaison_portee = paste(
    "Comparaison de la table finale (x$table) à des tables de comparaison déclarées : q_x, espérances de vie",
    "résiduelles et facteurs de rente purs, non tarifs chargés (E2.17), aux âges, générations, taux et durées",
    "déclarés ; les taux sont ceux que l'utilisateur déclare comme taux techniques du tarif ou taux de",
    "provisionnement, non vérifiés ; aucune provision mathématique n'est calculée au niveau du portefeuille ;",
    "aucun verdict : l'étape ne conclut ni à la conformité ni à la non-conformité."),
  comparaison_rente_viagere = paste(
    "Comparaisons de nature rente viagère (temporaire comprise) au domaine des tarifs (colonne domaine de",
    "etapes/comparaison/resultat/comparaisons) : la comparaison à une table de comparaison désignée pour les",
    "contrats de rente viagère (valeur rente_viagere_2006 de la colonne designation_sexe de",
    "etapes/comparaison/resultat/tables : arrêté du 1er août 2006, art. 2), hors des lignes où la colonne",
    "sexe_concordant vaut FALSE, est une pièce du contrôle de la règle des rentes viagères (A132-18, neuvième",
    "alinéa), dont l'appréciation reste au certificateur ; pour une table d'expérience sans distinction de sexe",
    "(colonne sexe_concordant alors sans valeur, comme pour une table de comparaison sans distinction de sexe),",
    "aucun texte ne désigne la table appropriée d'une table certifiée non sexuée, et la comparaison à chaque",
    "table déclarée est restituée sans verdict ; toute autre",
    "table de ces comparaisons porte sa propre mention. La règle exclut les contrats relevant du chapitre III",
    "du titre IV du livre Ier du code des assurances, comme, pour le même objet, A223-8 du code de la mutualité",
    "(contrats relevant du chapitre II bis du titre II du livre II) et A932-3-11 du code de la sécurité sociale",
    "(contrats relevant de la section 9 du II du titre III du livre IX)."),
  comparaison_provisions = paste(
    "Comparaisons de nature rente viagère au domaine « provisions » (colonne domaine de",
    "etapes/comparaison/resultat/comparaisons) : âges atteints, générations et taux de provisionnement",
    "déclarés, pour des rentes en cours de service jusqu'à la fin de la table d'expérience (son âge de fin de",
    "table si elle est fermée, sinon son dernier âge à valeur sous la convention R1), borne choisie par",
    "l'outil, aucun texte ne fixant les âges du plancher sur les provisions. Une inégalité des facteurs établie",
    "aux âges d'entrée et au taux du tarif ne se transporte pas aux âges atteints et au taux de",
    "provisionnement des rentes en cours de service ; l'ordre des q_x le long d'une génération, tenu à partir",
    "d'un âge, est une condition suffisante (résultat exact) de l'inégalité des facteurs à tout âge atteint",
    "qui l'égale ou le suit et à tout taux, non nécessaire aux taux déclarés. A223-8 du code de la mutualité",
    "et A932-3-11 du code de la sécurité sociale écrivent le plancher des rentes viagères pour « les tarifs et",
    "les provisions techniques », A932-3-11 en le rapportant aux « tables par sexe appropriées », à",
    "l'exception, respectivement, des contrats relevant du chapitre II bis du titre II du livre II et de la",
    "section 9 du II du titre III du livre IX ; A132-18, neuvième alinéa, ne vise que le tarif. Pour une",
    "mutuelle ou union qui relève de A223-8, ou une institution de prévoyance ou union qui relève de",
    "A932-3-11, le facteur pur à l'âge atteint et au taux de provisionnement étant la provision pure d'une",
    "unité de rente viagère immédiate sur une tête, sans réversion ni annuités garanties, sous la convention",
    "de paiement restituée, la comparaison à une table désignée pour les contrats de rente viagère (valeur",
    "rente_viagere_2006 de la colonne designation_sexe de etapes/comparaison/resultat/tables), hors des",
    "lignes où la colonne sexe_concordant vaut FALSE, est une pièce du contrôle de ce plancher sur les",
    "provisions techniques, aux seules cellules déclarées et sous la borne choisie par l'outil ; pour une",
    "rente temporaire ou à annuités garanties, l'ordre des q_x en tient lieu, comme condition suffisante",
    "(résultat exact), non nécessaire, et pour une rente réversible, l'ordre des q_x, dans le même sens, de la",
    "comparaison de chacune des deux têtes, sous une même loi de dépendance des deux têtes pour les deux",
    "tables (indépendance comprise) ; pour une table d'expérience sans distinction de sexe (colonne",
    "sexe_concordant alors sans valeur, comme pour une table de comparaison sans distinction de sexe), la",
    "comparaison à chaque table déclarée est restituée sans verdict ; l'outil",
    "ne connaît pas la nature de l'organisme, que le plan ne déclare pas. Pour les entreprises d'assurance, la",
    "lecture du règlement ANC n° 2015-11, art. 142-4 (tables homologuées seules, ou aussi une table",
    "certifiée), n'est pas tranchée, et la comparaison ne la tranche pas ; l'appréciation reste au",
    "certificateur."),
  # Table d'expérience pondérée par les montants (#632 ; ADR 0023, annotation du
  # 24/12/2026 ; textes d'actuary, confirmés par regulatory) : toute nature de
  # comparaison ; puis, en plus, nature rente viagère, quel que soit son domaine.
  comparaison_table_ponderee = paste(
    "Table d'expérience pondérée par les montants (table/ponderation) : un écart avec une table de comparaison peut",
    "tenir en partie à la pondération, si", vt("mortalite"), "dépend du montant. L'étape comparaison ne mesure pas cette",
    "part et n'en donne pas le sens. Le facteur pondéré rapporté au facteur non pondéré (colonne smr de",
    "etapes/positionnement/resultat/smr_pondere et de etapes/positionnement/resultat/smr) dit, par segment et aux âges",
    "estimés, l'écart entre les deux mesures sur ces données, hasard compris."),
  comparaison_rente_ponderee = paste(
    "Règle des rentes viagères et table d'expérience pondérée par les montants : A132-18, neuvième alinéa, du Code des",
    "assurances, A223-8 du code de la mutualité et A932-3-11 du code de la sécurité sociale ne distinguent pas selon la",
    "pondération de la table certifiée ; la comparaison est restituée comme pour une table non pondérée, sans verdict.",
    "L'arrêté du 1er août 2006 (art. 2) ne dit pas si les tables qu'il désigne pour les contrats de rente viagère sont",
    "pondérées."),
  comparaison_informative = paste(
    "Comparaisons d'une autre nature (autre contrat en cas de vie, décès), et conjonction de ces comparaisons :",
    "comparaison informative ; A132-18 n'impose pas de règle d'inégalité à une table certifiée pour ces natures."),
  comparaison_ordre = paste(
    "Ordre des q_x le long de chaque génération (etapes/comparaison/resultat/ordre_synthese, et colonne",
    "ordre_fenetre de etapes/comparaison/resultat/ecarts) : condition suffisante (résultat exact) de",
    "l'inégalité des facteurs à tout taux et à tout âge d'entrée de la génération, non nécessaire aux taux",
    "déclarés ; un ordre tenu à partir d'un âge (colonne ordre_tenu_a_partir_de) vaut pour les âges d'entrée",
    "qui l'égalent ou le suivent. Comparaison exacte des q_x, sans tolérance. Un ordre rompu ne dit pas que",
    "l'inégalité des facteurs est en défaut aux cellules déclarées : celle-ci se lit dans",
    "etapes/comparaison/resultat/ecarts."),
  comparaison_r1 = paste(
    "Convention R1 : une table de comparaison se lit telle qu'imprimée, sans fermeture implicite ni",
    "prolongement ; son facteur est la rente tronquée au dernier âge à valeur (âge qui suit le dernier q_x de",
    "la table, dont la survie est connue), terme compris, soit exactement le facteur d'une table où q vaudrait",
    "1 à cet âge, valeur qui n'est jamais écrite ni restituée comme q_x.",
    "La survie à cet âge est restituée (colonne survie_derniere de etapes/comparaison/resultat/facteurs)",
    "comme mesure de la troncature ; la colonne tronquee dit si une rente temporaire est tronquée par cette",
    "convention. Au dernier âge à valeur d'une table lue sous cette convention, l'état de l'ordre se",
    "détermine comme si q valait 1 (marque « q = 1 implicite (R1) », colonnes r1_implicite_experience et",
    "r1_implicite_comparaison de etapes/comparaison/resultat/qx)."),
  comparaison_non_fermee = paste(
    "Table d'expérience non fermée (colonne etat_experience de etapes/comparaison/resultat/comparaisons) :",
    "elle est lue sous la convention R1, comme une table de comparaison ; la troncature abaisse ses propres",
    "facteurs. Sous le sens inferieur_ou_egal (colonne sens ; natures en cas de vie), un dernier âge à valeur",
    "antérieur à celui de la table de comparaison est en rupture de l'ordre, sauf si la table de comparaison",
    "y porte q = 1."),
  comparaison_qx_structure = paste(
    "etapes/comparaison/resultat/qx est cité en structure seule (chemin, type et dimension ; valeurs dans",
    "l'objet) : l'état de l'ordre des q_x se lit dans etapes/comparaison/resultat/ordre_synthese et dans la",
    "colonne ordre_fenetre de etapes/comparaison/resultat/ecarts ; une rupture au dernier âge à valeur lue",
    "sous la convention R1 (q = 1 implicite) est signalée par la colonne rupture_r1 de",
    "etapes/comparaison/resultat/ordre_synthese."),
  comparaison_convention_age = paste(
    "Convention d'âge : les âges de la table d'expérience et des tables de comparaison sont appariés par leur",
    "valeur entière ; la convention d'âge de la table d'expérience est restituée (colonne convention_age de",
    "etapes/comparaison/resultat/comparaisons). Sous des cellules à années d'effet ou d'inventaire, la",
    "génération lue g = t - x suppose l'âge millésimé."),
  comparaison_importee = paste(
    "Table de comparaison de statut importee (colonne statut de etapes/comparaison/resultat/tables) : table",
    "entrée par l'utilisateur, déclarée non homologuée et restituée comme telle, sous sa responsabilité ;",
    "aucun décalage d'âge ne s'y applique."),
  comparaison_synthetique = paste(
    "Table de comparaison de statut synthetique (colonne statut de etapes/comparaison/resultat/tables) :",
    "table simulée, non homologuée, restituée comme telle."),
  # Texte écrit entièrement en échappements \u : un littéral qui mêle un
  # caractère non ASCII écrit et un échappement \u est altéré (« <U+00E9> »)
  # par une installation sous la locale C (mesuré par
  # tests/controles/locale_c.R, rapports de R23 et R24).
  comparaison_conjonction = paste(
    "Conjonction (colonne conjonction de etapes/comparaison/resultat/comparaisons ; lignes de porteur",
    "conjonction) : maximum des facteurs de rente par cellule et minimum des q_x par \u00e2ge sous les natures en",
    "cas de vie, l'inverse sous la nature d\u00e9c\u00e8s, chacun avec la ligne de comparaison qui l'atteint (cl\u00e9 de",
    "table, sexe lu et d\u00e9calages : colonnes table_extremum, sexe_table_extremum et decalages_extremum de",
    "etapes/comparaison/resultat/qx et de etapes/comparaison/resultat/ecarts) ; le facteur de la",
    "conjonction est l'extremum des facteurs, jamais le facteur de q_x extr\u00eames ; sans verdict : pour une table",
    "d'exp\u00e9rience sans distinction de sexe, aucun texte ne d\u00e9signe la table appropri\u00e9e d'une table certifi\u00e9e non",
    "sexu\u00e9e ; pour une table d'exp\u00e9rience d'un sexe, la conjonction est informative. L'\u00e9tat de l'ordre de la",
    "conjonction agr\u00e8ge, \u00e2ge par \u00e2ge, les \u00e9tats des comparaisons deux \u00e0 deux : rupture si l'un est en rupture,",
    "sinon ordre si l'un est en ordre, sinon sans valeur ; sa marque \u00ab q = 1 implicite (R1) \u00bb vient des seules",
    "comparaisons deux \u00e0 deux qui d\u00e9terminent cet \u00e9tat, non de la ligne qui atteint l'extremum des q_x."),
  comparaison_table_unique = paste(
    "Table de comparaison à règle propre table_unique (colonne regle_comparaison de",
    "etapes/comparaison/resultat/tables) : admise pour la seule nature rente viagère et le seul domaine des",
    "tarifs ; pour les contrats conclus dans les conditions prévues à l'article L. 911-1 du code de la sécurité",
    "sociale, elle est une table admise pour le tarif, par dérogation au quatrième alinéa de A132-18",
    "(A132-18-1), sous deux lectures : (i) lecture littérale, elle n'est pas une table « mentionnée au a » et",
    "n'entre pas dans le plancher du neuvième alinéa de A132-18 ; (ii) lecture finaliste, elle tient lieu,",
    "pour ces contrats, des tables appropriées mentionnées au a dans ce plancher."),
  comparaison_decalages_non_appliques = paste(
    "décalages d'âge de A132-18, huitième alinéa, non appliqués ; comparaison informative"),
  # Mentions de ligne des comparaisons de nature rente viagère (M892) : une
  # par cas de mentions_comparaison(), clé comparaison_rente_<valeur> pour
  # chaque valeur de DESIGNATIONS_SEXE autre que DESIGNATION_RENTE_VIAGERE.
  comparaison_rente_table_unique = paste(
    "table à règle propre table_unique : pièce du contrôle de la règle des rentes viagères sous la lecture",
    "(ii), pour les seuls contrats conclus dans les conditions prévues à l'article L. 911-1 du code de la",
    "sécurité sociale ; comparaison informative sous la lecture (i) ; l'outil ne tranche pas entre ces",
    "lectures (mention de la règle propre table_unique)"),
  comparaison_rente_autres_contrats_2005 = paste(
    "table désignée pour les contrats autres que de rente viagère (arrêté du 20 décembre 2005, art. 5) : elle",
    "n'est pas une des tables appropriées aux contrats de rente viagère ; comparaison informative"),
  comparaison_rente_sans_designation = paste(
    "table embarquée qu'aucun acte retenu par l'outil ne désigne pour les contrats de rente viagère : elle",
    "n'est pas une des tables appropriées aux contrats de rente viagère ; comparaison informative"),
  comparaison_rente_non_homologuee = paste(
    "table déclarée non homologuée (statut importee ou synthetique) : l'outil ne la tient pas pour une des",
    "tables appropriées mentionnées au a ; comparaison informative"),
  comparaison_sexe_rente_viagere_2006 = paste(
    "table de comparaison d'un autre sexe que le segment : elle est désignée pour les contrats de rente viagère",
    "concernant les assurés de l'autre sexe (arrêté du 1er août 2006, art. 2)"),
  comparaison_sexe_autres_contrats_2005 = paste(
    "table de comparaison d'un autre sexe que le segment : elle est désignée pour les contrats autres que de rente",
    "viagère concernant les assurés de l'autre sexe (arrêté du 20 décembre 2005, art. 5)"),
  comparaison_sexe_sans_designation = "table de comparaison déclarée d'un autre sexe que le segment",
  comparaison_ligne_1 = "Comparaison ",
  comparaison_ligne_2 = ", table de comparaison de clé ",
  comparaison_ligne_sexe = ", sexe lu dans la table ",
  comparaison_ligne_decalages = ", d\u00e9calages appliqu\u00e9s ",
  comparaison_ligne_3 = " : ",
  comparaison_statuts = paste(
    "Statuts des grandeurs (E2.20) : etapes/comparaison/resultat/statuts. Le rapport des facteurs n'est pas",
    "défini quand le facteur de la table de comparaison est nul (NA)."),
  # Fermeture déclarée d'une table de comparaison (#529 ; ADR 0024, point 8.4 ;
  # M917) : mention fixe dès qu'une fermeture est déclarée (élément
  # etapes/comparaison/resultat/fermetures non NULL) ; puis, par ligne de
  # fermetures, libellé « hypothèse de l'utilisateur », texte de la table
  # embarquée, de la table importée (lecture de regulatory-approfondi,
  # commentaire 7625843526 sur #529) ou de la table synthétique (reprise de
  # #529, réponse de regulatory à Q1), choisi par lecture de la colonne statut,
  # identifiant (clé et sexe lu), méthode, âges de raccordement et de fin lus
  # dans l'élément (pièces comparaison_fermee_*). Caractères non ASCII en
  # échappements (incident de 977a21a).
  comparaison_fermee_r1 = paste(
    "Lecture ferm\u00e9e d'une table de comparaison (lignes de lecture fermee de etapes/comparaison/resultat/qx,",
    "ordre_synthese, facteurs, esperances et ecarts ; fermetures d\u00e9clar\u00e9es dans",
    "etapes/comparaison/resultat/fermetures) : hypoth\u00e8se de l'utilisateur. Elle ne remplace pas, pour la",
    "r\u00e8gle des rentes viag\u00e8res, la comparaison \u00e0 la table imprim\u00e9e sous R1, restitu\u00e9e sous la",
    "lecture imprimee ; les q_x de la table y sont remplac\u00e9s \u00e0 partir de l'\u00e2ge de raccordement (colonne",
    "etat_comparaison de etapes/comparaison/resultat/qx : remplacee, extrapolee, fin_de_table) ; aucune conjonction",
    "n'est form\u00e9e sous la lecture fermee ; q = 1 y est \u00e9crit \u00e0",
    "l'\u00e2ge de fin de table, sans marque R1."),
  comparaison_fermee_1_embarquee = paste(
    "Hypoth\u00e8se de l'utilisateur : fermeture d\u00e9clar\u00e9e de la table de comparaison "),
  comparaison_fermee_1_importee = paste(
    "Hypoth\u00e8se de l'utilisateur : fermeture d\u00e9clar\u00e9e de la table de comparaison import\u00e9e "),
  comparaison_fermee_1_synthetique = paste(
    "Hypoth\u00e8se de l'utilisateur : fermeture d\u00e9clar\u00e9e de la table de comparaison synth\u00e9tique "),
  comparaison_fermee_methode = " (m\u00e9thode : ",
  comparaison_fermee_raccordement = " ; \u00e2ge de raccordement : ",
  comparaison_fermee_age_fin = " ; \u00e2ge de fin de table : ",
  comparaison_fermee_2_embarquee = paste(
    "), appliqu\u00e9e par l'outil sur d\u00e9claration de l'utilisateur. La table ainsi ferm\u00e9e n'est pas la",
    "table telle qu'imprim\u00e9e au Journal officiel ; aucun texte ne pr\u00e9voit sa fermeture. Pour la r\u00e8gle des",
    "rentes viag\u00e8res (A132-18, neuvi\u00e8me alin\u00e9a, et r\u00e8gles de m\u00eame objet de A223-8 du code de la",
    "mutualit\u00e9 et de A932-3-11 du code de la s\u00e9curit\u00e9 sociale), la comparaison de r\u00e9f\u00e9rence reste",
    "celle de la table telle qu'imprim\u00e9e, sous la convention R1, restitu\u00e9e par ailleurs ; la pr\u00e9sente",
    "comparaison est un compl\u00e9ment informatif, non recommand\u00e9 pour cette r\u00e8gle."),
  comparaison_fermee_2_importee = paste(
    "), appliqu\u00e9e par l'outil sur d\u00e9claration de l'utilisateur ; la comparaison sous la convention R1 \u00e0",
    "la table telle qu'import\u00e9e est restitu\u00e9e par ailleurs."),
  comparaison_fermee_2_synthetique = paste(
    "), appliqu\u00e9e par l'outil sur d\u00e9claration de l'utilisateur ; la comparaison sous la convention R1 \u00e0",
    "la table synth\u00e9tique telle que re\u00e7ue est restitu\u00e9e par ailleurs."),
  # Section validite_usage (E3.8 ; ADR 0023, point 8.3 ; M888 ; #523) :
  # mention informative écrite si et seulement si
  # fiche/validite_usage/mention_l111_7 vaut TRUE, et aucune autre ; texte
  # d'E3.8 (docs/exigences.md) mot pour mot, rédigé par regulatory-approfondi
  # sur l'extrait DILA LEGI de L111-7 du Code des assurances, version en
  # vigueur depuis le 24/10/2024 (LEGIARTI000048252382), et la loi n° 2023-973
  # du 23 octobre 2023, art. 35, I, 1°, V et VI (extraits DILA versés :
  # docs/sources/dila_legi_20261108_LEGIARTI000048252382_L111-7.xml et
  # docs/sources/dila_legi_20261108_LEGIARTI000048243224_loi-2023-973_art35.xml ;
  # M797, M883) ;
  # comparé au mot près au texte d'E3.8 par un test.
  validite_usage_l111_7 = paste(
    "Mention informative. Code des assurances, article L111-7, version en vigueur depuis le 24 octobre",
    "2024, I, premier alin\u00e9a : \u00ab Toute discrimination directe ou indirecte fond\u00e9e sur la",
    "prise en compte du sexe comme facteur dans le calcul des primes et des prestations ayant pour effet",
    "des diff\u00e9rences en mati\u00e8re de primes et de prestations est interdite. \u00bb II bis :",
    "\u00ab La d\u00e9rogation pr\u00e9vue au dernier alin\u00e9a du I est applicable aux contrats et aux",
    "adh\u00e9sions \u00e0 des contrats d'assurance de groupe conclus ou effectu\u00e9es au plus tard le",
    "20 d\u00e9cembre 2012 et \u00e0 ces contrats et adh\u00e9sions reconduits tacitement apr\u00e8s",
    "cette date. \u00bb et \u00ab La d\u00e9rogation n'est pas applicable aux contrats et aux",
    "adh\u00e9sions mentionn\u00e9s au premier alin\u00e9a du pr\u00e9sent II bis ayant fait l'objet",
    "apr\u00e8s le 20 d\u00e9cembre 2012 d'une modification substantielle, n\u00e9cessitant l'accord des",
    "parties, autre qu'une modification qu'une au moins des parties ne peut refuser. \u00bb L'abrogation",
    "du III de l'article, qui excluait les contrats conclus dans les conditions pr\u00e9vues \u00e0",
    "l'article L. 911-1 du code de la s\u00e9curit\u00e9 sociale, s'applique aux contrats conclus et aux",
    "adh\u00e9sions \u00e0 des contrats d'assurance de groupe effectu\u00e9es apr\u00e8s son entr\u00e9e",
    "en vigueur, le 24 octobre 2024, et \u00e0 ces contrats et adh\u00e9sions reconduits tacitement",
    "apr\u00e8s cette date (loi n\u00b0 2023-973 du 23 octobre 2023, art. 35, I, 1\u00b0, V et VI).",
    "L'outil ne contr\u00f4le pas l'application de ces r\u00e8gles."),
  zone_1 = "Zone ferm\u00e9e du segment ",
  zone_2 = " : \u00e2ges ",
  zone_a = " \u00e0 ",
  zone_3 = " ; m\u00e9thode ",
  zone_4 = " ; ",
  zone_remplaces_1 = "\u00e2ges remplac\u00e9s ",
  zone_remplaces_2 = " (plage de la table construite)",
  zone_remplaces_vide = paste(
    "aucun \u00e2ge remplac\u00e9 (\u00e2ge de raccordement \u00e9gal au dernier \u00e2ge de la plage de la table construite plus un)"),
  zone_extrapoles_1 = "\u00e2ges extrapol\u00e9s ",
  zone_extrapoles_2 = " (au-del\u00e0 de la plage de la table construite)",
  zone_extrapoles_vide = "aucun \u00e2ge extrapol\u00e9 (\u03c9 \u00e9gal au dernier \u00e2ge de la plage de la table construite plus un)",
  zone_fin_1 = "\u00e2ge de fin de table ",
  zone_fin_2 = paste(
    " (q_\u03c9 = 1, convention d\u00e9clar\u00e9e) ; valeurs issues de la loi de fermeture ; les tests de fid\u00e9lit\u00e9 aux",
    "observations de l'\u00e9tape validation ne couvrent pas ces \u00e2ges, dont l'\u00e9tape fermeture restitue les",
    "observations, sans verdict. Pour une table certifi\u00e9e, le certificateur doit, dans son rapport final de",
    "certification, \u00ab d\u00e9finir pr\u00e9cis\u00e9ment les conditions d'application et de validit\u00e9 des \u00e9l\u00e9ments",
    "certifi\u00e9s \u00bb (rapport 2015 de la Commission d'agr\u00e9ment, partie 2, e, p. 17) ; que ces conditions portent",
    "aussi sur le domaine d'\u00e2ges de la table, zone ferm\u00e9e comprise, est une lecture de l'outil."),
  hypothese_1 = "Segment ",
  hypothese_2 = paste(
    " : Les valeurs de la zone ferm\u00e9e r\u00e9sultent d'une hypoth\u00e8se de construction (m\u00e9thode"),
  hypothese_3 = ", \u00e2ge de fin de table ",
  hypothese_4 = paste(
    " d\u00e9clar\u00e9), non de l'observation ; leur justification, pour l'usage auquel la table est destin\u00e9e, incombe \u00e0",
    "l'utilisateur de la table et, pour une table certifi\u00e9e, au certificateur."),
  segment_unique = "unique (sans segmentation)",
  segment_egal = " = ",
  segment_separateur = ", ",
  # Section table_finale sous une table unique par combinaison (#450 ; ADR
  # 0022, points 4.5 et 8.3, M803 ; textes à viser par actuary) : une ligne de
  # table/zone_fermee par table finale par sexe, libellée par les clés
  # restantes et le sexe, entre parenthèses.
  zone_1_par_sexe = "Zone ferm\u00e9e de la table finale d'un sexe, source de la table unique construite par l'outil (",
  hypothese_1_par_sexe = "Table finale d'un sexe, source de la table unique construite par l'outil (",
  par_sexe_fin = ")",
  # Section etape_table_unique (#450 ; ADR 0022, point 8.2) : mention (M-a)
  # sous la voie A, forme corrigée visée par regulatory-approfondi (M808,
  # point 15.2), mot pour mot ; mention (h4) d'actuary (point 15.3, à viser) ;
  # mention de l'effectif de départ sous arrondi = aucun (E2.10, à viser).
  table_unique_mention_a = paste(
    "Table unique construite par l'outil \u00e0 partir des tables finales par sexe de cette construction, selon la",
    "voie, la grandeur et la pond\u00e9ration d\u00e9clar\u00e9es au plan. Elle n'est pas la table unique pour tous les assur\u00e9s",
    "annex\u00e9e \u00e0 l'article A132-18-1 du Code des assurances (arr\u00eat\u00e9 du 18 novembre 2024), m\u00eame construite avec",
    "une pond\u00e9ration de 0,6 pour les hommes et de 0,4 pour les femmes."),
  table_unique_par_sexe = paste(
    "Sous une table unique par combinaison, les restitutions de l'\u00e9tape fermeture (zone ferm\u00e9e, l_\u03c9/l_{x_r},",
    "observations, sensibilit\u00e9) et la coh\u00e9rence de nature finale portent sur les tables finales par sexe ; la",
    "table finale (x$table) est la table unique construite par l'outil, dont la zone ferm\u00e9e est la r\u00e9union de",
    "celles des sexes qui contribuent \u00e0 chaque \u00e2ge."),
  table_unique_effectif_sans_effet = paste(
    "Sous arrondi = \u00ab aucun \u00bb (etapes/table_unique/parametres/arrondi), l'effectif de d\u00e9part",
    "(etapes/table_unique/parametres/effectif_depart) est exactement sans effet sur les q_x de la table unique",
    "construite par l'outil, calcul\u00e9s sur les l normalis\u00e9s \u00e0 1 \u00e0 l'\u00e2ge de d\u00e9part : il ne fixe que",
    "l'\u00e9chelle des l_x restitu\u00e9s (colonnes lx_avant_arrondi et lx de",
    "etapes/table_unique/resultat/valeurs_combinees)."),
  # Effet de structure (#485 ; ADR 0024, points 7.4 et 10.3) : mention de
  # l'effet sur le portefeuille observé, toujours sous la combinaison (texte
  # d'actuary, reprise de #485, Q6) ; mention de la structure déclarée (texte
  # de regulatory-approfondi, 7625844362, corrigé (septième alinéa ; R_x, G)),
  # choisie par lecture de etapes/table_unique/resultat/effet_structure_valeur
  # (non NULL) ; mention de la troncature (tables non fermées, convention R1),
  # choisie par etapes/table_unique/resultat/effet_structure_valeur/troncature ;
  # mention de la combinaison en q_x, choisie par
  # etapes/table_unique/parametres/regle (textes d'actuary, reprise de #485).
  table_unique_effet_structure = paste(
    "Effet de structure sur le portefeuille observ\u00e9",
    "(etapes/table_unique/resultat/effet_structure_attendus et effet_structure_attendus_ages) : mesure",
    "informative, sans intervalle ni verdict. Rapport des attendus A^U / A^S sur l'exposition centrale du",
    "portefeuille observ\u00e9, calcul\u00e9s avec la table unique construite par l'outil (A^U) et avec les tables",
    "finales par sexe (A^S), global et par \u00e2ge, hors des \u00e2ges exclus (\u00e2ge absent de l'une des trois",
    "tables, ou q = 1 dans l'une d'elles), dont les \u00e9v\u00e9nements sont restitu\u00e9s \u00e0 part. Un rapport",
    "sup\u00e9rieur \u00e0 1 signifie que la table unique construite par l'outil attribue au portefeuille observ\u00e9",
    "plus de d\u00e9c\u00e8s que les",
    "tables par sexe. \u00c0 chaque \u00e2ge, il est voisin de 1 quand la part observ\u00e9e des hommes (part_observee)",
    "est voisine de la part implicite \u03c0_x, et s'en \u00e9carte avec elles. Ce n'est pas un test d'ajustement :",
    "les deux attendus portent sur des tables estim\u00e9es. Il est mesur\u00e9 avant marge : il porte sur la",
    "combinaison des tables finales par sexe, non sur la marge que le plan d\u00e9clare \u00e9ventuellement apr\u00e8s",
    "l'\u00e9tape table_unique."),
  table_unique_effet_structure_valeur = paste(
    "Mesure informative, sans verdict : rapport des valeurs actuelles (R_x par \u00e2ge, G global) calcul\u00e9es",
    "avec la table unique construite par l'outil et avec les tables finales par sexe, sous la structure",
    "par sexe d\u00e9clar\u00e9e (provenance : etapes/table_unique/resultat/effet_structure_valeur, colonne",
    "structure_provenance). Aucun texte n'impose cette mesure ni n'en fixe la forme ; elle ne constitue",
    "ni le contr\u00f4le de la r\u00e8gle des rentes viag\u00e8res (A132-18, neuvi\u00e8me alin\u00e9a) ni celui de la r\u00e8gle de la",
    "table unique (A132-18, septi\u00e8me alin\u00e9a). Elle ne fixe ni primes ni prestations."),
  table_unique_effet_structure_troncature = paste(
    "Les tables ne sont pas ferm\u00e9es : les facteurs de l'effet de structure sont ceux de rentes",
    "temporaires jusqu'\u00e0 l'\u00e2ge qui suit le dernier \u00e2ge de la table (convention R1), non de rentes",
    "viag\u00e8res ; la survie \u00e0 cet \u00e2ge est restitu\u00e9e par table et par \u00e2ge d\u00e9clar\u00e9",
    "(etapes/table_unique/resultat/effet_structure_valeur_ages, colonnes survie_derniere_*). Le rapport",
    "mesure l'effet de structure sur ces rentes temporaires."),
  table_unique_effet_structure_qx = paste(
    "Sous la combinaison en q_x, la table unique construite par l'outil n'est pas le m\u00e9lange des survies",
    "par sexe, et la part",
    "implicite des hommes vaut le poids w \u00e0 tout \u00e2ge : le rapport des valeurs actuelles s'\u00e9carte de 1",
    "m\u00eame quand la structure d\u00e9clar\u00e9e \u00e9gale ce poids ; il mesure alors ensemble la r\u00e8gle de combinaison",
    "et la structure d\u00e9clar\u00e9e."),
  # Section etape_table_unique sous la voie B (#491 ; ADR 0022, point 8.2) :
  # variante de la voie B, visée par regulatory-approfondi (M808, point 15.2),
  # mot pour mot ; rappel fixe de la voie B (spécification d'actuary, § 3,
  # « la mortalité du groupe » écrit « les taux du groupe » : aucun mot de la
  # transition dans les jeux de mentions, #479) ;
  # mention « structure par sexe non mesurable » sans rôle sexe (M782) ; ces
  # deux derniers textes à viser par actuary.
  table_unique_mention_b = paste(
    "Table unique estim\u00e9e par l'outil sur la population regroup\u00e9e de cette construction, sans pond\u00e9ration",
    "d\u00e9clar\u00e9e : elle refl\u00e8te la structure par sexe du portefeuille observ\u00e9. Elle n'est pas la table unique",
    "pour tous les assur\u00e9s annex\u00e9e \u00e0 l'article A132-18-1 du Code des assurances (arr\u00eat\u00e9 du 18 novembre",
    "2024)."),
  table_unique_rappel_b = paste(
    "La table regroup\u00e9e n'est valable que pour une structure par sexe semblable \u00e0 celle observ\u00e9e ; une d\u00e9rive",
    "de cette structure d\u00e9place les taux du groupe sans qu'aucun taux par sexe ne change."),
  table_unique_non_mesurable = paste(
    "Structure par sexe non mesurable : le r\u00f4le sexe n'est pas d\u00e9clar\u00e9",
    "(etapes/table_unique/resultat/etat_structure_sexe) ; la table estim\u00e9e sur la population regroup\u00e9e embarque",
    "la structure par sexe du portefeuille observ\u00e9, que cette construction ne restitue pas."),
  # Voie B sans rôle sexe (#484 ; N1 (a), M810 ; ADR 0022, point 6.4) : le
  # niveau, requis par le plan, est sans effet ; texte à viser par actuary.
  table_unique_niveau_sans_effet = paste(
    "Le niveau d\u00e9clar\u00e9 (etapes/table_unique/parametres/niveau) est sans effet dans cette construction : le r\u00f4le",
    "sexe n'\u00e9tant pas d\u00e9clar\u00e9, aucun diagnostic de l'informativit\u00e9 de l'absence du sexe n'est calcul\u00e9."),
  # Voie B sous le rôle sexe, aucun segment à l'état produite (reprise de
  # #484, Q2 de l'audit ; texte d'actuary) : aucun intervalle calculé.
  table_unique_niveau_sans_intervalle = paste(
    "Le niveau d\u00e9clar\u00e9 (etapes/table_unique/parametres/niveau) est sans effet dans cette construction : le",
    "diagnostic de l'informativit\u00e9 de l'absence du sexe n'est \u00e0 l'\u00e9tat \u00ab produite \u00bb pour aucun segment",
    "(etapes/table_unique/resultat/informativite_sexe/etat), aucun intervalle n'est donc calcul\u00e9."),
  fermeture_portee = paste(
    "Les tests de fid\u00e9lit\u00e9 aux observations de l'\u00e9tape validation ne couvrent pas la zone ferm\u00e9e ; l'\u00e9tape",
    "fermeture en restitue les observations, sans verdict ; la table construite, que lit la validation, n'est",
    "pas modifi\u00e9e."),
  # Même section, sous une pondération par les montants (#632 ; ADR 0012,
  # annotation du 24/12/2026, (a) ; textes d'actuary et de regulatory), à la
  # suite de fermeture_portee.
  fermeture_ponderee = paste(
    "Pond\u00e9ration par les montants : les observations de la zone ferm\u00e9e sont rapproch\u00e9es de la table en montants",
    "(etapes/fermeture/resultat/observations_ages_ponderees et observations_groupes_ponderees) ; les tables en",
    "d\u00e9comptes ne portent ni attendu ni rapport, la table \u00e9tant pond\u00e9r\u00e9e. Sous cette pond\u00e9ration, aucun test statistique",
    "de fid\u00e9lit\u00e9 aux observations n'est calcul\u00e9, ni dans la zone ferm\u00e9e ni en de\u00e7\u00e0."),
  # Étape marge (#530 ; ADR 0024, points 6.3, 10.1 à 10.3) : mention fixe
  # marge_usage (texte de l'arbitrage d'actuary-approfondi, commentaire
  # 7626722408, M919), dans la section etape_marge dès que l'étape est au plan,
  # aux mêmes octets quels que soient l'usage et les facteurs ; règle de
  # l'échelle (choisie par lecture de etapes/marge/parametres/echelle) ;
  # convention R1 (une table à l'état non_fermee_convention_r1) ; mention de
  # la table après marge (section table_finale) et mention d'ordre de la
  # section etape_coherence_regularite (table/marge non NULL ; révisée par
  # #540, texte du point 6 de la spécification d'actuary-approfondi,
  # commentaire 7677419103 de #540 : nature apres_marge ; « (table/valeurs) »
  # au lieu de « (x$table) », visa d'actuary : le « $ » interdit la citation
  # mot pour mot dans docs/latex/). Textes en
  # échappements (incident de 977a21a) ; textes autres que marge_usage à viser
  # par actuary.
  marge_usage = paste(
    "Marge et usage d\u00e9clar\u00e9. La marge est une convention de l'utilisateur, d\u00e9clar\u00e9e",
    "dans le plan ; l'outil ne juge pas si elle convient \u00e0 l'emploi de la table : cette",
    "appr\u00e9ciation incombe \u00e0 l'utilisateur de la table et, pour une table certifi\u00e9e, au",
    "certificateur. L'outil ne rapproche la marge que de l'usage d\u00e9clar\u00e9",
    "(fiche/validite_usage/usage_declare) : un avertissement de code marge_usage_best_estimate est",
    "inscrit si et seulement si la marge n'est pas neutre et que l'usage d\u00e9clar\u00e9 comprend le",
    "best estimate. Quand l'usage d\u00e9clar\u00e9 est vide (\u00ab non d\u00e9clar\u00e9 \u00bb), ce",
    "rapprochement n'a pas d'objet : aucun avertissement n'est inscrit, et son absence ne dit rien de",
    "l'emploi de la table."),
  # Sous la marge par quantile (#531 ; ADR 0012, annotation du 28/12/2026), cinq
  # mentions et le titre de la section ont une variante de suffixe _quantile, choisie
  # par mention_marge(), sous la même clé dans l'export. marge_usage_quantile : texte
  # de regulatory-approfondi (28/12/2026, 2.1).
  marge_usage_quantile = paste(
    "Marge et usage d\u00e9clar\u00e9. La marge par quantile est un choix de l'utilisateur : il en d\u00e9clare, dans le",
    "plan, le niveau, le risque et la rente de calage ; l'outil en calcule le facteur d'apr\u00e8s les",
    "r\u00e9plications du bootstrap. Elle ne tient compte que de l'incertitude d'estimation, conditionnellement au",
    "plan : elle n'est pas la marge de risque de Solvabilit\u00e9 II, que l'outil ne calcule pas, et le niveau",
    "d\u00e9clar\u00e9 n'est pas celui des provisions. L'outil ne juge pas si elle convient \u00e0 l'emploi de la table :",
    "cette appr\u00e9ciation incombe \u00e0 l'utilisateur de la table et, pour une table certifi\u00e9e, au certificateur.",
    "L'outil ne rapproche la marge que de l'usage d\u00e9clar\u00e9 (fiche/validite_usage/usage_declare) : un",
    "avertissement de code marge_usage_best_estimate est inscrit si et seulement si l'usage d\u00e9clar\u00e9 comprend",
    "le best estimate, quel que soit le facteur calcul\u00e9. Quand l'usage d\u00e9clar\u00e9 est vide (\u00ab non d\u00e9clar\u00e9 \u00bb), ce",
    "rapprochement n'a pas d'objet : aucun avertissement n'est inscrit, et son absence ne dit rien de",
    "l'emploi de la table."),
  titre_marge_quantile = paste(
    "\u00c9tape marge : marge par quantile des taux de la table finale, facteur calcul\u00e9 d'apr\u00e8s les r\u00e9plications",
    "du bootstrap, effet sur les q_x, les esp\u00e9rances de vie r\u00e9siduelles et les facteurs de rente (E2.16)"),
  marge_echelle_qx = paste(
    "\u00c9chelle qx : q'_x = min(k q_x, 1), un facteur k d\u00e9clar\u00e9 par table de la table finale,",
    "uniforme sur tous ses \u00e2ges, zone ferm\u00e9e comprise. R\u00e8gle plafonnement_un : un \u00e2ge",
    "o\u00f9 k q_x atteint ou d\u00e9passe 1, en double pr\u00e9cision, prend q'_x = 1 (\u00e9tat de",
    "marge plafonnee ; nombre et bornes de ces \u00e2ges dans etapes/marge/resultat/tables et",
    "table/marge), sans refus ni avertissement ; q_x = 1 est conserv\u00e9 (\u00e9tat un_conserve) ; k =",
    "1 rend la table \u00e0 l'identique, par copie (\u00e9tat inchangee)."),
  marge_echelle_intensite = paste(
    "\u00c9chelle intensite : m'_x = k m_x, soit q'_x = 1 \u2212 (1 \u2212 q_x)^k, calcul\u00e9",
    "\u2212expm1(k log1p(\u2212q_x)), un facteur k d\u00e9clar\u00e9 par table de la table finale,",
    "uniforme sur tous ses \u00e2ges, zone ferm\u00e9e comprise ; aucun plafonnement n'est",
    "n\u00e9cessaire. q_x = 1 est conserv\u00e9 (\u00e9tat un_conserve) ; un q'_x \u00e9gal \u00e0 1 par",
    "arrondi en double pr\u00e9cision prend l'\u00e9tat arrondie_un et donne lieu \u00e0 l'avertissement",
    "marge_qx_arrondi_un ; k = 1 rend la table \u00e0 l'identique, par copie (\u00e9tat inchangee)."),
  # Textes d'actuary-approfondi (28 et 29/12/2026), comme table_apres_marge_quantile.
  marge_echelle_intensite_quantile = paste(
    "\u00c9chelle intensite, facteur calcul\u00e9 : m'_x = k m_x, soit q'_x = 1 \u2212 (1 \u2212 q_x)^k, calcul\u00e9 \u2212expm1(k",
    "log1p(\u2212q_x)). L'outil calcule un facteur k par table de la table finale, uniforme sur tous ses \u00e2ges,",
    "zone ferm\u00e9e comprise, de sorte que la rente d\u00e9clar\u00e9e atteigne, apr\u00e8s marge, son quantile dans les",
    "r\u00e9plications utiles du bootstrap : au niveau d\u00e9clar\u00e9 p sous le risque de long\u00e9vit\u00e9, 1 \u2212 p sous le risque",
    "de d\u00e9c\u00e8s. La rente (\u00e2ge, dur\u00e9e, taux, convention de paiement), ses valeurs avant et apr\u00e8s marge, son",
    "quantile, le facteur, l'erreur Monte-Carlo du quantile et celle du facteur sont dans",
    "etapes/marge/resultat/quantile ; la r\u00e8gle de calcul est dans etapes/marge/parametres/regles. Aucun",
    "plafonnement n'est n\u00e9cessaire. q_x = 1 est conserv\u00e9 (\u00e9tat un_conserve) ; un q'_x \u00e9gal \u00e0 1 par arrondi en",
    "double pr\u00e9cision prend l'\u00e9tat arrondie_un et donne lieu \u00e0 l'avertissement marge_qx_arrondi_un. Si le",
    "facteur calcul\u00e9 vaut exactement 1, la table est rendue \u00e0 l'identique, par copie (\u00e9tat inchangee), et la",
    "marge par quantile reste non neutre."),
  marge_r1 = paste(
    "Table non ferm\u00e9e (etapes/marge/resultat/tables, colonne etat_table) : esp\u00e9rances de vie et",
    "facteurs de rente lus sous la convention R1, avant comme apr\u00e8s la marge (somme arr\u00eat\u00e9e au",
    "dernier \u00e2ge \u00e0 valeur, \u00e2ge qui suit le dernier q_x, terme compris, sans terme au-del\u00e0, soit",
    "exactement les grandeurs d'une table o\u00f9 q vaudrait 1 \u00e0 cet \u00e2ge) ; l'effet de la marge au-del\u00e0",
    "de cet \u00e2ge n'est pas mesur\u00e9 ; la survie au dernier \u00e2ge \u00e0 valeur (survie_derniere_avant,",
    "survie_derniere_apres) mesure la troncature."),
  # Section table_finale, zone fermée sous un usage déclaré comprenant le
  # best estimate (#541 ; ADR 0020, point 11.3 ; décision B8 (a) du mainteneur
  # du 13/12/2026, M965) : mention écrite si et seulement si
  # fiche/validite_usage/mention_best_estimate_zone_fermee vaut TRUE, une fois
  # pour la section ; texte final de regulatory-approfondi (commentaire
  # 7679286036 de #541), mot pour mot ; trois citations (C1 à C3) de l'article
  # 22, paragraphe 1, du règlement délégué (UE) 2015/35, comparées par un test
  # au relevé figé de la couche texte de l'extrait versé (#544).
  zone_fermee_best_estimate = zone_best_estimate(paste(
    "Aucun intervalle n'est restitu\u00e9 sur les q_x de la zone ferm\u00e9e, hormis, sous Kannisto K2,",
    "l'intervalle asymptotique de la force de cellule, conditionnel \u00e0 la forme de la loi et limit\u00e9 aux",
    "\u00e2ges de la plage d'ajustement : l'incertitude de l'extrapolation n'est pas quantifi\u00e9e.")),
  # La même, quand l'étape incertitude rend ses intervalles
  # (intervalles_incertitude() ; #644 ; textes visés par regulatory-approfondi et
  # actuary-approfondi) ; même clé dans l'export.
  zone_fermee_best_estimate_incertitude = zone_best_estimate(intervalles_rendus),
  # La même sous la marge par quantile (#531 ; texte visé par regulatory-approfondi,
  # 28/12/2026, 2.2), dont les intervalles sont toujours rendus.
  zone_fermee_best_estimate_quantile = zone_best_estimate(intervalles_rendus, marge = paste(
    "sous la marge par quantile, elles portent en plus un facteur calcul\u00e9 (table/marge) d'apr\u00e8s le niveau, le",
    "risque et la rente d\u00e9clar\u00e9s (fiche/plan/etapes/marge), appliqu\u00e9 \u00e0 l'intensit\u00e9, et qui ne tient compte ni",
    "du choix de la loi de fermeture, ni de celui de ses \u00e2ges et de ses param\u00e8tres d\u00e9clar\u00e9s")),
  table_apres_marge = paste(
    "Table apr\u00e8s marge : les valeurs de table/valeurs sont celles de la table apr\u00e8s la marge",
    "d\u00e9clar\u00e9e (table/marge : \u00e9chelle, facteur de marge, provenance et \u00e2ges",
    "port\u00e9s \u00e0 1, par table) ; la colonne etat dit d'o\u00f9 vient la valeur avant marge ; table/zone_fermee",
    "d\u00e9crit la fermeture de la table avant marge. La table avant marge et l'effet de la marge sont",
    "restitu\u00e9s dans la section \u00c9tape marge (etapes/marge)."),
  table_apres_marge_quantile = paste(
    "Table apr\u00e8s marge : les valeurs de table/valeurs sont celles de la table apr\u00e8s la marge par quantile",
    "(table/marge : \u00e9chelle, facteur calcul\u00e9 par l'outil, provenance d\u00e9clar\u00e9e et \u00e2ges port\u00e9s \u00e0 1, par table)",
    "; le niveau, le risque et la rente d\u00e9clar\u00e9s sont dans fiche/plan/etapes/marge ; la colonne etat dit d'o\u00f9",
    "vient la valeur avant marge ; table/zone_fermee d\u00e9crit la fermeture de la table avant marge. La table",
    "avant marge et l'effet de la marge sont restitu\u00e9s dans la section \u00c9tape marge (etapes/marge)."),
  # Table finale dont l'étape incertitude rend les intervalles (#644 ; texte visé par
  # regulatory-approfondi et actuary-approfondi) : section table_finale et export,
  # après table_apres_marge, quel que soit l'usage déclaré.
  table_incertitude = paste(
    "Incertitude d'estimation : l'\u00e9tape incertitude (etapes/incertitude, restitu\u00e9e par le rapport",
    "fig\u00e9) rend, par \u00e2ge, un intervalle de bootstrap sur les q_x de la table finale avant marge. Il est",
    "conditionnel aux hypoth\u00e8ses de construction d\u00e9clar\u00e9es, et sa couverture n'est pas garantie.",
    "Aucun intervalle n'est restitu\u00e9 sur les valeurs de table/valeurs modifi\u00e9es par une marge. L\u00e0",
    "o\u00f9 table/sorties \u00e9crit qu'aucun intervalle n'est produit, ou que l'incertitude d'estimation n'est",
    "pas quantifi\u00e9e, ce statut porte sur l'\u00e9tape qu'il d\u00e9crit, sans tenir compte de l'\u00e9tape",
    "incertitude."),
  # Section etape_incertitude (#644, critère 1) : où lire chaque grandeur ; les
  # statuts et les limites sont dans l'objet et n'y sont pas redits.
  incertitude_portee = paste(
    "Bootstrap de la table finale avant marge. La table vis\u00e9e est recopi\u00e9e dans",
    "etapes/incertitude/resultat/valeurs (colonne qx), une ligne par table et par \u00e2ge ; sous une marge,",
    "table/valeurs porte la table apr\u00e8s marge. Le statut et les limites de chaque grandeur sont dans",
    "etapes/incertitude/parametres/statuts ; ils font foi."),
  incertitude_replications = paste(
    "R\u00e9plications demand\u00e9es, utiles et refus\u00e9es, part refus\u00e9e et son erreur Monte-Carlo :",
    "etapes/incertitude/resultat/replications ; nombre de r\u00e9plications refus\u00e9es par motif :",
    "etapes/incertitude/resultat/refus ; r\u00e8gle appliqu\u00e9e : etapes/incertitude/parametres/regle_refus."),
  incertitude_erreurs = paste(
    "Deux erreurs ne se confondent pas. L'erreur d'estimation, que d\u00e9crivent les bornes et les colonnes",
    "erreur_type_, vient des donn\u00e9es : elle ne diminue pas quand le nombre de r\u00e9plications augmente.",
    "L'erreur Monte-Carlo, que donnent les colonnes emc_, vient de ce nombre et diminue quand il augmente."),
  incertitude_non_produite = paste(
    "Aucun intervalle n'est rendu, \u00e0 aucun \u00e2ge (\u00e9tat non_produite) : le nombre de r\u00e9plications",
    "refus\u00e9es d\u00e9passe le nombre admis (colonnes refusees et refusees_admises de",
    "etapes/incertitude/resultat/replications). La table finale n'en est pas modifi\u00e9e."),
  incertitude_sans_dispersion = paste(
    "Un \u00e2ge au moins est \u00e0 l'\u00e9tat sans_dispersion (colonne etat_incertitude) : son intervalle est",
    "r\u00e9duit \u00e0 une valeur, que les r\u00e9plications ne font pas varier. Cette valeur n'est pas certaine",
    "pour autant."),
  incertitude_unite_contrat = paste(
    "Unit\u00e9 tir\u00e9e : le contrat (etapes/incertitude/parametres/unite_tiree), aucun identifiant de",
    "t\u00eate n'\u00e9tant d\u00e9clar\u00e9. Les contrats sont tir\u00e9s comme s'ils \u00e9taient",
    "ind\u00e9pendants ; si une m\u00eame personne a plusieurs contrats, la dispersion entre r\u00e9plications est",
    "en g\u00e9n\u00e9ral trop faible."),
  incertitude_table_fermee = paste(
    "Table ferm\u00e9e (table/zone_fermee) : aux \u00e2ges de la zone ferm\u00e9e, l'intervalle est conditionnel",
    "\u00e0 la loi de fermeture d\u00e9clar\u00e9e. Il ne mesure pas l'\u00e9cart entre cette loi et les taux",
    "r\u00e9els \u00e0 ces \u00e2ges. Sur les m\u00eames donn\u00e9es, une autre loi peut donner un intervalle de",
    "largeur tr\u00e8s diff\u00e9rente."),
  coherence_marge = paste(
    "Marge au plan (table/marge) : les natures finale et unique de cette \u00e9tape portent sur la table",
    "avant marge ; la nature apres_marge \u00e9value l'ordre entre segments (Lignes directrices, chap. 4,",
    "II.3) sur la table apr\u00e8s marge (table/valeurs) et d\u00e9nombre les inversions cr\u00e9\u00e9es et",
    "les d\u00e9fauts lev\u00e9s par la marge. Sous des facteurs \u00e9gaux, l'ordre est conserv\u00e9 au",
    "sens large, des \u00e9galit\u00e9s \u00e9tant possibles aux \u00e2ges port\u00e9s \u00e0 1 ; sous",
    "des facteurs diff\u00e9rents, une inversion est possible. La croissance, les diff\u00e9rences et la",
    "r\u00e9gularit\u00e9 ne sont pas r\u00e9\u00e9valu\u00e9es apr\u00e8s la marge."),
  # Section suffisance, largeur des intervalles de l'étape incertitude (#644) :
  # étape absente du plan, intervalles rendus, aucun intervalle rendu.
  largeur = "Largeur des intervalles de la table finale : non demand\u00e9e par le plan.",
  largeur_intervalles = paste(
    "Largeur des intervalles de la table finale avant marge : non calcul\u00e9e par le rapport ; bornes et erreurs",
    "types par \u00e2ge : etapes/incertitude/resultat/valeurs (section \u00c9tape incertitude)."),
  largeur_non_produite = paste(
    "Largeur des intervalles de la table finale avant marge : aucun intervalle rendu (section \u00c9tape",
    "incertitude)."),
  racine_absente = "absent de l'objet",
  structure_seule = "non reproduites (volume croissant avec la base)",
  structure_colonnes = " ; colonnes : ",
  structure_exclues = " ; nombre de lignes par motif : etapes/donnees/resultat/exclusions",
  brut_note = paste(
    "La colonne taux porte une force de transition pour l'estimateur poisson (D / E^c) et une probabilité pour",
    "binomial (D / E^i) et kaplan_meier ; un taux brut se désigne avec son estimateur."),
  brut_legende = paste(
    "Les mots « exact » et « asymptotique » des noms de colonnes désignent la formule de l'intervalle, non une",
    "couverture garantie : le statut de chaque grandeur et de chaque intervalle est celui du tableau ci-dessus",
    "(colonnes statut, loi_supposee et calcul), qui fait foi."),
  brut_binomial = paste(
    "Intervalles binomiaux (colonnes borne_inf_exacte, borne_sup_exacte, borne_inf_asymptotique et",
    "borne_sup_asymptotique de etapes/brut/resultat/binomial) : les deux formules supposent D ~ Bin(E^i, q), ce",
    "qui ne vaut que pour une cellule observée entière, sans entrée ni censure dans la cellule (E^i est alors le",
    "nombre d'unités d'observation, entier). Avec une entrée ou une censure dans la cellule, D ne suit pas",
    "Bin(E^i, q), même si E^i est entier : la couverture des deux intervalles n'est pas établie ; si E^i n'est",
    "pas entier, la formule par quantiles de lois bêta en est en outre le prolongement continu."),
  # Section suffisance : introduction commune à tous les plans (#218,
  # spécification, § 8 ; M546, P1-c : réécriture sans condition), élément
  # conditionnel de l'écart minimal détectable sur le modèle de
  # suffisance_exposition (F218).
  suffisance_intro = paste(
    "Indicateurs de suffisance (E2.15 : exposition et événements par âge et par segment, largeur des",
    "intervalles, écart minimal détectable du test d'homogénéité) : ils signalent ce que les données portent,",
    "sans rien interdire. Le rapport n'en calcule aucun lui-même ; ceux que l'objet porte sont aux chemins",
    "suivants :"),
  suffisance_exposition = paste(
    "Exposition et événements par cellule : etapes/exposition/resultat/exposition (section Étape exposition)."),
  suffisance_exposition_absente = "Exposition et événements par cellule : non demandée par le plan.",
  suffisance_brut = paste(
    "Événements, exposition et bornes d'intervalle par estimateur : etapes/brut/resultat (section Étape brut)."),
  suffisance_brut_absente = "Événements, exposition et bornes d'intervalle par estimateur : non demandée par le plan.",
  suffisance_homogeneite = paste(
    "Écart minimal détectable par segment du test d'homogénéité : etapes/homogeneite/resultat/ecart_minimal",
    "(section Étape homogeneite) ; signal ecart_minimal_detectable aux avertissements."),
  suffisance_homogeneite_absente = "Écart minimal détectable par segment du test d'homogénéité : non demandé par le plan.",
  rejeu_1 = "Ligne de rejeu de la fiche de construction (en-tête de la fiche écrite par ecrire_fiche()) : ",
  rejeu_2 = paste(
    "Rejeu outillé : rejouer_fiche(donnees, fiche, tables_reference) reçoit le data.frame des données, la",
    "fiche relue de son texte par lire_fiche() et, si la fiche porte des tables de référence importées ou",
    "synthétiques, ces tables (une table embarquée est relue dans le package) ; elle contrôle la fiche, les",
    "données et les tables de référence (version de fiche, algorithme et représentation des empreintes,",
    "contrôles d'entrée, empreinte des données, empreinte de chaque table), refuse à la première",
    "discordance, puis appelle construire_table() une seule fois ; elle rend la construction et un bilan de",
    "rejeu. Le rapport de la construction rejouée s'écrit par ecrire_rapport() appliquée à l'élément",
    "construction de ce résultat."),
  rejeu_3 = "Le bilan d'un rejeu n'entre pas dans l'objet : ce rapport ne le porte pas."))
})
# Élément "tete" du jeu, lu par la documentation (contrôle 7 de
# tests/concordance_doc_moteur.R) et les tests ; aucun rendu ne le lit
# (ecrire_rapport() passe l'élément choisi en argument).
MENTIONS_RAPPORT <- selon_etat_de(MENTIONS_RAPPORT_PAR_ETAT_DE, "tete")

# En-tête du document (forme fixe, spécification d'actuary, § 4) ; le titre
# est inséré par ecrire_rapport().
STYLE_RAPPORT <- c(
  "<style>",
  "body{font-family:sans-serif;margin:1em 2em;line-height:1.4}",
  "table{border-collapse:collapse;margin:0.5em 0 1em 0}",
  "th,td{border:1px solid #999;padding:0.15em 0.4em;vertical-align:top;text-align:left}",
  "td,code{font-family:monospace}",
  "caption{text-align:left;font-weight:bold;padding:0.2em 0}",
  "</style>")

# Échappement HTML de tout texte inséré (valeurs, chemins, noms, titres, textes
# fixes) : & d'abord, puis <, >, ". gsub(fixed = TRUE) sans useBytes : la
# marque UTF-8 est conservée (useBytes la retire, mesuré).
echapper_html <- function(s) {
  s <- gsub("&", "&amp;", s, fixed = TRUE)
  s <- gsub("<", "&lt;", s, fixed = TRUE)
  s <- gsub(">", "&gt;", s, fixed = TRUE)
  gsub("\"", "&quot;", s, fixed = TRUE)
}

# Valeurs de v écrites par l'écrivain unique en forme « texte » (chemin : rôle
# des refus) : type canonique et texte, une valeur par ligne séparée par LF,
# sans LF final ("" pour aucune valeur), marqué UTF-8.
texte_valeurs <- function(v, chemin) {
  w <- ecrire_valeurs(v, "texte", chemin)
  o <- w$octets
  s <- if (length(o)) rawToChar(o[-length(o)]) else ""
  Encoding(s) <- "UTF-8"
  list(type = w$type, texte = s)
}

# Entier n écrit par l'écrivain, pour une cellule HTML. Les appelants le lisent
# sans dispatch : .row_names_info(v, 2L) pour les lignes d'un data.frame,
# longueur_lue() pour une longueur (jamais nrow() ni length() ; #313).
texte_entier <- function(n, chemin) texte_valeurs(n, chemin)$texte

# Valeur v décrite pour un message de refus : NULL -> NULL ; atomique de
# longueur 1 de type double, integer, logical ou character sans attribut ->
# « <écriture> (<type>) », ex. « 3 (integer) » ; sinon, ou si l'écrivain
# refuse, « objet de type <typeof>, de classe <classes> ». L'écriture passe
# par neutraliser_citation() (R/outils.R, #94) : les échappements \\, \n, \r,
# \t et \" de la grammaire (ADR 0011) sont inchangés, les autres caractères
# de l'ensemble neutralisé (VT, FF, NEL, U+2028...) s'écrivent <U+XXXX>.
decrire_valeur <- function(v) {
  if (is.null(v)) return(NULL)
  # Attributs contrôlés avant length(), qui dispatche sur la classe et lève
  # sur une classe d'encodage « bytes » (mesuré ; #94).
  if (is.atomic(v) && is.null(attributes(v)) && length(v) == 1L &&
      typeof(v) %in% c("double", "integer", "logical", "character")) {
    w <- tryCatch(texte_valeurs(v, "valeur"), refus_tablexp = function(e) NULL)
    if (!is.null(w)) return(formuler("%s (%s)", neutraliser_citation(w$texte), w$type))
  }
  formuler("objet de type %s, de classe %s", typeof(v), paste(neutraliser_citation(class(v)), collapse = "/"))
}

# Valeur v pour un message de refus : chaîne unique non NA sans attribut que
# la règle cite telle quelle (citation_a_neutraliser() FALSE : ni caractère de
# l'ensemble neutralisé, ni octets qui ne sont pas de l'UTF-8 valide, ni
# encodage « bytes ») -> neutraliser_citation(v) (latin-1 converti, marque
# UTF-8 ; R/outils.R, #94) ; NULL -> « absente » ; sinon decrire_valeur(v)
# (message sur une seule ligne ; décision d'actuary, reprise de #87).
valeur_message <- function(v) {
  if (is.null(v)) return(formuler("absente"))
  if (chaine_unique(v) && !citation_a_neutraliser(v)) return(neutraliser_citation(v))
  decrire_valeur(v)
}

# Contrôles communs à tout lecteur d'un objet rendu par le moteur (rapport figé,
# export, table suivie ; ADR 0029, annotation du 30/12/2026), extraits de
# controler_rapport() en deux fonctions, car le suivi contrôle entre les deux la
# représentation du résultat (point 2.4, contrôle 3). Aucune option ne saute un
# contrôle. `livrable` : clé de LIVRABLES_CONTROLE (messages) ; `classe` :
# classe attendue, qui donne le champ de version et l'origine citée
# (CLASSES_CONTROLEES) ; `versions` : versions de fiche admises (integer).
# controler_classe_version() rend la fiche, lue sans dispatch.
controler_classe_version <- function(x, livrable, classe, versions) {
  refus <- function(motif, texte, details) refuser("rapport", motif, texte, details)
  nom <- texte_moteur(LIVRABLES_CONTROLE[[livrable]][["nom"]])
  restitue <- texte_moteur(LIVRABLES_CONTROLE[[livrable]][["restitue"]])
  modifie <- texte_moteur(LIVRABLES_CONTROLE[[livrable]][["modifie"]])
  # 1. Classe exacte, et fiche qui est une liste ; un objet qui n'est pas une
  #    liste est décrit aussi par son type (classe « construction » posée sur
  #    un vecteur, par exemple).
  origine <- texte_moteur(CLASSES_CONTROLEES[[classe]][["origine"]])
  if (!is.list(x))
    refus("rapport_objet_invalide",
          formuler("%s : objet de type %s au lieu d'une liste de classe \u00ab %s \u00bb%s", nom, typeof(x),
                   neutraliser_citation(classe), origine),
          list(lu = class(x), attendu = classe))
  if (!identical(class(x), classe))
    refus("rapport_objet_invalide",
          formuler("%s : objet de classe \u00ab %s \u00bb au lieu de \u00ab %s \u00bb%s",
                   nom, paste(neutraliser_citation(class(x)), collapse = "/"), neutraliser_citation(classe), origine),
          list(lu = class(x), attendu = classe))
  # Un nom d'encodage « bytes » au premier niveau de l'objet : x[["fiche"]]
  # lèverait une erreur R (#114) ; l'empreinte du résultat n'est pas
  # recalculable (refus 3, objet_modifie), pour une position quelconque du nom.
  # Noms lus par attr(), non par names() (voir noms_bytes()).
  noms_bytes_refus <- function(o, chemin, nb) {
    no <- attr(o, "names", exact = TRUE)
    refus("objet_modifie",
          formuler(paste("%s : %s : empreinte du r\u00e9sultat non recalculable",
                         "(nom de champ d'encodage \u00ab bytes \u00bb : champ n\u00b0 %d de %s, cit\u00e9 %s).", "%s"),
                   nom, modifie, nb[1L], if (nzchar(chemin)) "la fiche" else "l'objet", neutraliser_citation(no[nb[1L]]),
                   restitue),
          list(chemin = chemin, lignes = nb, lu = no[nb]))
  }
  # Champs de l'objet lus sans dispatch (lire_champ(), attr() ; #313) : une
  # méthode [[ ou names() de la session sur la classe « construction » ne
  # change pas les contrôles.
  nb <- noms_bytes(x)
  if (length(nb)) noms_bytes_refus(x, "", nb)
  f <- lire_champ(x, "fiche")
  if (!is.list(f)) {
    d <- decrire_valeur(f)
    refus("rapport_objet_invalide",
          formuler("%s : objet de classe \u00ab %s \u00bb dont la fiche est %s au lieu d'une liste.",
                   nom, neutraliser_citation(classe), if (is.null(d)) "absente" else d),
          list(chemin = "fiche", lu = f, attendu = "list"))
  }
  nb <- noms_bytes(f)
  if (length(nb)) noms_bytes_refus(f, "fiche", nb)
  # 2. Version de la fiche, prise dans `versions` (même motif que le rejeu).
  #    Champs de la fiche et de ses sous-listes lus par lire_champ() (R/outils.R,
  #    #128), non par [[ ]] : une fiche de classe « bytes » (sans nom « bytes »)
  #    ou une sous-liste à nom ou à classe « bytes » lèverait une erreur R ;
  #    l'objet est alors refusé à l'intégrité (3., objet_modifie), l'empreinte
  #    du résultat n'étant pas recalculable.
  v <- lire_champ(f, CLASSES_CONTROLEES[[classe]][["champ_version"]])
  if (!any(vapply(versions, identical, NA, v))) {
    ve <- lire_champ(f, "versions")
    em <- lire_champ(f, "empreintes")
    d <- decrire_valeur(v)
    refus("version_fiche_non_admise",
          formuler(paste("%s : version de fiche %s au lieu de %s (%s par ce code) ;",
                         "%s tablexp %s, empreinte du code %s ; code install\u00e9 : empreinte %s.",
                         "Aucune conversion n'est faite : %s"),
                   nom, if (is.null(d)) "absente" else d,
                   if (length(versions) == 1L) decrire_valeur(versions) else paste(formuler("%d", versions), collapse = ", "),
                   if (length(versions) == 1L) "seule version admise" else "versions admises",
                   texte_moteur(LIVRABLES_CONTROLE[[livrable]][["produit"]]),
                   valeur_message(if (is.list(ve)) lire_champ(ve, "tablexp")),
                   valeur_message(if (is.list(em)) lire_champ(em, "code")),
                   valeur_message(EMPREINTE_CODE), texte_moteur(LIVRABLES_CONTROLE[[livrable]][["version"]])),
          list(lu = v, attendu = versions))
  }
  f
}

# Intégrité de l'objet x, de fiche f (rendue par controler_classe_version()).
controler_integrite <- function(x, f, livrable, classe) {
  refus <- function(motif, texte, details) refuser("rapport", motif, texte, details)
  nom <- texte_moteur(LIVRABLES_CONTROLE[[livrable]][["nom"]])
  restitue <- texte_moteur(LIVRABLES_CONTROLE[[livrable]][["restitue"]])
  modifie <- texte_moteur(LIVRABLES_CONTROLE[[livrable]][["modifie"]])
  # 3. Intégrité : empreinte du résultat recalculée égale à celle consignée ;
  #    une erreur du recalcul (attribut inconnu, structure altérée) est un objet
  #    modifié, non une erreur de programmation.
  em <- lire_champ(f, "empreintes")
  b <- if (is.list(em)) lire_champ(em, "resultat")
  a <- tryCatch(empreinte_resultat(x, classe), error = function(e) e)
  if (inherits(a, "error"))
    refus("objet_modifie",
          formuler(paste("%s : %s : empreinte du r\u00e9sultat non recalculable",
                         "(%s) ; fiche/empreintes/resultat vaut %s."),
                   nom, modifie, neutraliser_citation(conditionMessage(a)), valeur_message(b)),
          list(lu = b, attendu = NA_character_))
  if (!identical(a, b))
    refus("objet_modifie",
          formuler(paste("%s : %s : empreinte du r\u00e9sultat recalcul\u00e9e %s",
                         "au lieu de %s (fiche/empreintes/resultat). %s"),
                   nom, modifie, a, valeur_message(b), restitue),
          list(lu = b, attendu = a))
  invisible(TRUE)
}

# Contrôles avant le rendu (ADR 0012, point 2.5, et seconde annotation du
# 24/10/2026, (b) 3 et 4 ; seconde annotation du 16/11/2026, (a) et (b)), dans
# l'ordre ; au premier refus, rien n'est rendu. Partagés par les deux rendus
# (ADR 0025, point 3 ; #437) : `livrable`, clé de LIVRABLES_CONTROLE, nomme
# dans les messages le livrable qui appelle le contrôle ; sous "rapport"
# (ecrire_rapport()), messages identiques à l'octet à ceux d'avant #437.
# `classe` : classe attendue de x (contrôle 1) et de l'empreinte recalculée
# (contrôle 3) (ADR 0029, points 6.5 et 11.2) ; en dépendent aussi la version
# admise, les champs de premier niveau et la liste des sections (contrôles 2 et 4 ;
# même ADR, seconde annotation, (aa) ; #661). Le contrôle 4 d'un suivi descend sous
# suivi, suivi/resultat et suivi/diagnostics, et refuse de plus toute racine absente,
# sauf fiche/hypotheses_recette, champ conditionnel : sinon une mention choisie sur
# un état disparaîtrait sans bruit.
controler_rapport <- function(x, livrable = "rapport", classe = "construction") {
  refus <- function(motif, texte, details) refuser("rapport", motif, texte, details)
  nom <- texte_moteur(LIVRABLES_CONTROLE[[livrable]][["nom"]])
  # 1 et 2. Classe et fiche ; version de la fiche : la version courante seule.
  attendu <- switch(classe,
    construction = list(version = VERSION_FICHE, champs = c("table", "etapes", "avertissements", "fiche", "execution"),
                        conteneurs = c("etapes", "fiche"), sections = SECTIONS_RAPPORT, facultatives = NULL),
    suivi = list(version = VERSION_FICHE_SUIVI, champs = c("etapes", "suivi", "avertissements", "fiche", "execution"),
                 conteneurs = c("etapes", "fiche", "suivi", "suivi/resultat", "suivi/diagnostics"),
                 sections = SECTIONS_RAPPORT_SUIVI, facultatives = "fiche/hypotheses_recette"),
    stop("controler_rapport() : classe sans rapport (erreur de programmation).", call. = FALSE))
  f <- controler_classe_version(x, livrable, classe, attendu$version)
  # 3. Intégrité.
  controler_integrite(x, f, livrable, classe)
  # 4. Aucun élément hors des sections : rien n'est omis en silence.
  lire <- function(chemin) lire_chemin(x, strsplit(chemin, "/", fixed = TRUE)[[1L]])
  non_prevu <- function(chemin)
    refus("rapport_objet_invalide",
          formuler("%s : \u00e9l\u00e9ment \u00ab %s \u00bb de l'objet %s",
                   nom, neutraliser_citation(chemin), texte_moteur(LIVRABLES_CONTROLE[[livrable]][["sections"]])),
          list(chemin = chemin))
  hors <- setdiff(attr(x, "names", exact = TRUE), attendu$champs)
  if (length(hors)) non_prevu(hors[1L])
  racines_sections <- .subset2(attendu$sections, "racines")
  racines <- unlist(unclass(racines_sections), use.names = FALSE)
  # Un chemin est couvert par une racine, son descendant ou son ancêtre (un
  # conteneur, dont les éléments sont jugés à leur tour).
  couvert <- function(chemin)
    any(racines == chemin | startsWith(chemin, paste0(racines, "/")) | startsWith(racines, paste0(chemin, "/")))
  for (conteneur in attendu$conteneurs) for (n in attr(lire(conteneur)$valeur, "names", exact = TRUE))
    if (!couvert(joindre_chemin(conteneur, n))) non_prevu(joindre_chemin(conteneur, n))
  if (identical(classe, "construction")) {
    for (r in unlist(unclass(racines_sections)[.subset2(attendu$sections, "nature") == "non_produite"], use.names = FALSE)) {
      l <- lire(r)
      if (l$present && !is.null(l$valeur)) non_prevu(r)
    }
  } else for (r in setdiff(racines, attendu$facultatives)) if (!lire(r)$present)
    refus("rapport_objet_invalide",
          formuler("%s : \u00e9l\u00e9ment \u00ab %s \u00bb %s",
                   nom, neutraliser_citation(r), texte_moteur(LIVRABLES_CONTROLE[[livrable]][["sections_absent"]])),
          list(chemin = r))
  # 5. Forme canonique des sous-arbres que l'empreinte du résultat n'écrit pas
  #    (execution, versions, plateforme, trois champs d'empreintes ; #141, M493) :
  #    classe, attribut autre que names ou data.frame refusés type_non_canonique
  #    par l'écrivain unique, au lieu d'être rendus sans rien dire.
  controler_forme_hors_resultat(x)
  # 6. Lignes conservées (copie de l'entrée, hors empreinte et hors forme
  #    canonique) rapprochées de numeros_conserves et des colonnes de rôle, qui
  #    sont dans le périmètre de l'empreinte (#294) : objet_modifie.
  controler_lignes_conservees(x, livrable)
  # 7. État de départ de la transition (#479, F479) : fiche/transition_code,
  #    dans le périmètre de l'empreinte du résultat, est un code du catalogue
  #    des transitions ; son etat_de choisit les mentions du rapport.
  etat_de_rapport(x, livrable)
  invisible(TRUE)
}

# Porteur de l'état de départ de la transition de l'objet x (#479 ;
# spécification d'actuary-approfondi, commentaire 7462753414, § 3, point 1) :
# fiche/transition_code, chaîne unique non NA présente une seule fois dans
# TRANSITIONS$code, donne son etat_de ; sinon refus rapport_objet_invalide.
# Lecture d'une clé de la fiche dans un catalogue du moteur, sans calcul
# (ADR 0012) ; aucune quantité nouvelle dans l'objet. Colonnes de TRANSITIONS
# lues par .subset2() : une méthode $ de la session sur data.frame ne change
# pas la lecture (#313). `livrable` : clé de LIVRABLES_CONTROLE (message).
etat_de_rapport <- function(x, livrable = "rapport") {
  tc <- lire_chemin(x, c("fiche", "transition_code"))$valeur
  codes <- .subset2(TRANSITIONS, "code")
  i <- if (is.character(tc) && length(tc) == 1L && !is.na(tc)) which(codes == tc) else integer(0)
  if (length(i) != 1L)
    refuser("rapport", "rapport_objet_invalide",
            formuler(paste("%s : fiche/transition_code vaut %s au lieu d'un code de transition du catalogue",
                           "(%s) : l'\u00e9tat de d\u00e9part, %s, n'est pas d\u00e9termin\u00e9."),
                     texte_moteur(LIVRABLES_CONTROLE[[livrable]][["nom"]]), valeur_message(tc), liste_guillemets(codes),
                     texte_moteur(LIVRABLES_CONTROLE[[livrable]][["mentions"]])),
            list(chemin = "fiche/transition_code", lu = tc, attendu = codes))
  .subset2(TRANSITIONS, "etat_de")[i]
}

# --- table suivie reçue en objet `construction` (ADR 0029, points 2.3 à 2.5 ; #658) ---

# Seuls chemins d'une construction que le suivi lit, avec leur forme :
#   chaine   : chaîne unique, non manquante, non vide, sans attribut, d'encodage
#              valide ; chaines : vecteur character sans attribut ni NA, `valeurs`
#              étant la liste fermée de ses éléments, sans doublon ;
#              `manquante` : NA_character_ admis aussi, valeur qu'écrit le moteur
#              quand les sources étaient introuvables à l'installation ;
#   entier   : integer unique non manquant ; date : Date unique non manquante,
#              double ; periode : liste (debut, fin) de telles dates ;
#   liste    : liste ;
#   table    : data.frame nu, dont `colonnes` (nom -> type) sont lues, plus les
#              clés nommées par le chemin `cles` (hors transition), character ou,
#              pour un segment reçu en entiers, integer ;
#              `facultatives` : colonnes dont l'absence est admise.
# `nul` : valeur NULL admise ; `absent` : chemin absent admis ; `si` : chemin lu
# seulement si cet autre chemin ne vaut pas NULL.
# Seule absence admise : table/ponderation, ajouté sous la fiche 8 sans incrément
# (04829ca), absent se lit « sans pondération », car la table finale pondérée est
# postérieure (1600284). Tout changement de cette liste ou de ces formes relève
# d'une annotation de l'ADR 0029 (point 2.5) ; relevé figé :
# tests/unitaires/test_suivi.R.
CHEMINS_CONSTRUCTION_SUIVIE <- list(
  "table/cles" = list(forme = "chaines", valeurs = c("transition", "sexe", "segment")),
  "table/axes" = list(forme = "chaines", valeurs = "age"),
  "table/valeurs" = list(forme = "table", cles = "table/cles",
                         colonnes = c(age = "integer", qx = "double", etat = "character")),
  "table/marge" = list(forme = "table", cles = "table/cles", colonnes = c(facteur_marge = "double"), nul = TRUE),
  "table/ponderation" = list(forme = "liste", nul = TRUE, absent = TRUE),
  "etapes/marge/resultat/valeurs_marge" = list(forme = "table", cles = "table/cles", si = "table/marge",
                                               colonnes = c(age = "integer", qx_avant = "double")),
  "fiche/plan/segmentation" = list(forme = "chaines", valeurs = c("sexe", "segment")),
  "etapes/exposition/resultat/exposition" = list(forme = "table", cles = "fiche/plan/segmentation",
                                                 colonnes = c(age = "integer", evenements = "integer"),
                                                 facultatives = c(exposition_centrale = "double")),
  "fiche/version_fiche" = list(forme = "entier"),
  "fiche/versions/tablexp" = list(forme = "chaine"),
  "fiche/empreintes/algorithme" = list(forme = "chaine"),
  "fiche/empreintes/representation" = list(forme = "chaine"),
  "fiche/empreintes/donnees" = list(forme = "chaine"),
  "fiche/empreintes/representation_resultat" = list(forme = "chaine"),
  "fiche/empreintes/resultat" = list(forme = "chaine"),
  "fiche/empreintes/code" = list(forme = "chaine", manquante = TRUE),
  "fiche/plan/periode" = list(forme = "periode"),
  "fiche/fin_effective" = list(forme = "date"),
  "fiche/transition_code" = list(forme = "chaine"),
  "fiche/convention/retenue" = list(forme = "chaine"),
  "fiche/unite_observation" = list(forme = "chaine"),
  "fiche/validite_usage/date_certification" = list(forme = "chaine"),
  "fiche/validite_usage/echeance_validite" = list(forme = "chaine"),
  "fiche/validite_usage/usage_declare" = list(forme = "chaines"))

# Écart d'une valeur `v` à sa forme `f` (élément de CHEMINS_CONSTRUCTION_SUIVIE) :
# character(0) sans écart, sinon texte de l'écart. `cles` : clés de la table.
ecart_forme_suivie <- function(v, f, cles) {
  date_nue <- function(d) date_unique(d) && is.double(d)
  chaines <- function(x) forme_exacte(x, "character") && !anyNA(x) && is.na(etat_chaines(x)$motif)
  simple <- function(ok, attendu) if (ok) character(0) else formuler("%s attendu", citer(attendu))
  switch(f$forme,
    chaine = simple((isTRUE(f$manquante) && identical(v, NA_character_)) || (chaine_unique(v) && chaines(v)), formuler("chaîne unique non vide")),
    chaines = simple(chaines(v) && (is.null(f$valeurs) || (!anyDuplicated(v) && all(v %in% f$valeurs))),
                     if (is.null(f$valeurs)) formuler("vecteur de chaînes")
                     else formuler("vecteur de chaînes sans doublon pris dans %s", liste_guillemets(f$valeurs))),
    entier = simple(forme_exacte(v, "integer") && length(v) == 1L && !is.na(v), "integer unique"),
    date = simple(date_nue(v), "Date unique"),
    periode = simple(liste_aux_noms(v, c("debut", "fin")) && date_nue(v[["debut"]]) && date_nue(v[["fin"]]),
                     formuler("liste de deux dates, debut et fin")),
    liste = simple(forme_exacte(v, "list", "names"), "liste"),
    table = {
      if (!is.list(v) || !identical(attr(v, "class", exact = TRUE), "data.frame")) return(formuler("data.frame attendu"))
      colonnes <- c(stats::setNames(rep("character ou integer", length(cles)), cles), f$colonnes)
      presentes <- attr(v, "names", exact = TRUE)
      colonnes <- c(colonnes, f$facultatives[names(f$facultatives) %in% presentes])
      ko <- !vapply(names(colonnes), function(k)
        forme_exacte(lire_champ(v, k), strsplit(colonnes[[k]], " ou ", fixed = TRUE)[[1L]]), NA)
      if (any(ko)) formuler("colonne(s) absente(s) ou d'un autre type : %s",
                            paste(formuler("%s (%s)", citer(names(colonnes)[ko]), citer(colonnes[ko])), collapse = ", "))
      else character(0)
    },
    stop("ecart_forme_suivie() : forme inconnue (erreur de programmation).", call. = FALSE))
}

# Valeurs lues dans la construction x, une par chemin de
# CHEMINS_CONSTRUCTION_SUIVIE (NULL pour un chemin admis nul, absent ou non lu),
# après contrôle de leur forme ; premier écart : refus
# construction_forme_non_admise. Le suivi ne lit rien d'autre de l'objet.
lire_construction_suivie <- function(x) {
  lus <- stats::setNames(vector("list", length(CHEMINS_CONSTRUCTION_SUIVIE)), names(CHEMINS_CONSTRUCTION_SUIVIE))
  for (chemin in names(CHEMINS_CONSTRUCTION_SUIVIE)) {
    f <- CHEMINS_CONSTRUCTION_SUIVIE[[chemin]]
    if (!is.null(f$si) && is.null(lus[[f$si]])) next
    l <- lire_chemin(x, strsplit(chemin, "/", fixed = TRUE)[[1L]])
    ecart <- if (!l$present) { if (isTRUE(f$absent)) next else formuler("chemin absent") }
             else if (is.null(l$valeur)) { if (isTRUE(f$nul)) next else formuler("valeur NULL") }
             else ecart_forme_suivie(l$valeur, f, setdiff(if (!is.null(f$cles)) lus[[f$cles]], "transition"))
    if (length(ecart))
      refuser("suivi", "construction_forme_non_admise",
              formuler(paste("Suivi d'expérience : l'élément « %s » de la construction suivie n'a pas la forme que ce",
                             "code sait lire (%s). Aucune conversion n'est faite : %s"),
                       citer(chemin), citer(ecart), texte_moteur(VOIE_TABLE_IMPORTEE)),
              list(chemin = chemin, forme = f$forme))
    lus[[chemin]] <- l$valeur
  }
  lus
}

# Contrôle de la construction suivie `x` avant lecture (ADR 0029, points 2.4 et
# 14), dans l'ordre : classe et fiche, version de fiche, représentation du
# résultat (la recalculer sous une autre définition échouerait avec un motif
# trompeur), empreinte du résultat, lignes conservées (module rapport, contrôles
# partagés avec le rapport figé et l'export) ; puis, module suivi : table finale
# absente, forme des chemins lus, table pondérée par les montants, transition,
# convention d'âge. `transition` : code de la transition du suivi ;
# `convention` : convention d'âge retenue par le suivi ; `versions` : versions de
# fiche admises (argument, pour être testé par injection). Rend les valeurs lues.
controler_construction_suivie <- function(x, transition, convention, versions = VERSIONS_FICHE_SUIVIES) {
  f <- controler_classe_version(x, "table_suivie", "construction", versions)
  em <- lire_champ(f, "empreintes")
  rr <- if (is.list(em)) lire_champ(em, "representation_resultat")
  if (!identical(rr, REPRESENTATION_RESULTAT))
    refuser("rapport", "representation_resultat_non_admise",
            formuler(paste("%s : représentation du résultat %s au lieu de « %s » ; l'empreinte du résultat ne peut pas",
                           "être recalculée, l'intégrité de l'objet n'est pas établie. Aucune conversion n'est faite : %s"),
                     texte_moteur(LIVRABLES_CONTROLE[["table_suivie"]][["nom"]]), valeur_message(rr),
                     texte_moteur(REPRESENTATION_RESULTAT), texte_moteur(VOIE_TABLE_IMPORTEE)),
            list(lu = rr, attendu = REPRESENTATION_RESULTAT))
  controler_integrite(x, f, "table_suivie", "construction")
  controler_lignes_conservees(x, "table_suivie")
  if (is.null(lire_champ(x, "table")))
    refuser("suivi", "table_suivie_sans_table",
            formuler(paste("Suivi d'expérience : la construction reçue ne porte pas de table finale (son plan n'a ni",
                           "étape lissage, ni étape positionnement) ; il n'y a pas de table à suivre.")))
  lus <- lire_construction_suivie(x)
  if (!is.null(lus[["table/ponderation"]]))
    refuser("suivi", "table_ponderee_non_suivie",
            formuler(paste("Suivi d'expérience : la table de la construction est pondérée par les montants, et le suivi",
                           "compte des décès : le rapport des décès observés aux décès attendus pourrait s'écarter de 1",
                           "sans que la mortalité ait changé. L'outil ne produit pas cette comparaison pour cette table dans",
                           "cette version ; la comparaison avec les données tirées de l'expérience reste à la charge de l'entreprise.")),
            list(ponderation = lus[["table/ponderation"]]))
  if (!identical(lus[["fiche/transition_code"]], transition))
    refuser("suivi", "table_transition_incompatible",
            formuler("Suivi d'expérience : la construction porte sur la transition « %s », le suivi sur « %s ».",
                     citer(lus[["fiche/transition_code"]]), citer(transition)),
            list(lu = lus[["fiche/transition_code"]], attendu = transition))
  if (!identical(lus[["fiche/convention/retenue"]], convention))
    refuser("suivi", "table_convention_incompatible",
            formuler(paste("Suivi d'expérience : la table de la construction est sous la convention d'âge « %s », les",
                           "observations du suivi sous « %s » ; les âges ne désignent pas les mêmes cellules."),
                     citer(lus[["fiche/convention/retenue"]]), citer(convention)),
            list(lu = lus[["fiche/convention/retenue"]], attendu = convention))
  lus
}

# --- fiche de suivi (ADR 0029, point 10 ; #658) ---------------------------------

# Ordre des champs de la fiche de suivi, sur le modèle d'ORDRE_CHAMPS_FICHE :
# mêmes noms pour le même sens ; champs propres : version_fiche_suivi,
# construction_suivie, declarations.
ORDRE_CHAMPS_FICHE_SUIVI <- c(
  "version_fiche_suivi", "versions", "plateforme",
  "roles", "provenance", "provenance_mention", "empreintes", "tables_reference", "construction_suivie",
  "plan", "declarations",
  "transition_code", "fin_effective", "unite_observation", "recette", "convention", "unite_exposition", "par_annee",
  "exclusions", "nombre_lignes_exclues",
  "avertissement_unite", "hypothese_censure", "hypotheses_recette",
  "graine", "graine_mention", "generateur",
  "avertissements")

# Fiche de suivi. Les champs communs sont ceux d'assembler_fiche() sur
# `observation`, plan de construction réduit (plan_observation(), canonique) :
# une seule définition de chacun. `plan` : plan de suivi canonique ;
# `construction_suivie` : NULL sous l'origine « reference », sinon identité de la
# construction (identite_construction_suivie()). `tirages` : nombre de
# réplications effectuées, dont graine_mention dit s'il y en a eu (ADR 0029,
# seconde annotation du 30/12/2026, (v)) ; `recouvrement` : valeurs rendues par
# controler_recouvrement_suivi(), dont deux drapeaux des déclarations.
assembler_fiche_suivi <- function(roles, plan, observation, recette, etapes, avertissements, empreintes, provenance,
                                  tables_reference, construction_suivie, tirages, recouvrement) {
  f <- assembler_fiche(roles, observation, recette, etapes, avertissements, empreintes, provenance, tables_reference)
  f <- f[intersect(names(f), ORDRE_CHAMPS_FICHE_SUIVI)]
  f$version_fiche_suivi <- VERSION_FICHE_SUIVI
  f$plan <- plan
  # list() garde un élément NULL (champ présent).
  f["construction_suivie"] <- list(construction_suivie)
  f$declarations <- fiche_declarations_suivi(plan[["declarations"]], recouvrement)
  avec_graine <- "graine" %in% names(plan)
  f$graine <- if (avec_graine) plan[["graine"]] else NA_integer_
  f$graine_mention <- texte_moteur(
    if (!avec_graine) "aucun test prévu par le plan : aucun tirage" else if (tirages > 0L) "graine du plan"
    else "graine du plan non employée : la table testée n'a aucune cellule comparée, aucun tirage")
  ordonner_fiche(f, ORDRE_CHAMPS_FICHE_SUIVI)
}

# Champ fiche$construction_suivie, à partir des valeurs lues dans la construction
# (lire_construction_suivie()).
identite_construction_suivie <- function(lus)
  list(version_fiche = lus[["fiche/version_fiche"]], version_tablexp = lus[["fiche/versions/tablexp"]],
       empreintes = list(algorithme = lus[["fiche/empreintes/algorithme"]],
                         representation = lus[["fiche/empreintes/representation"]],
                         donnees = lus[["fiche/empreintes/donnees"]],
                         representation_resultat = lus[["fiche/empreintes/representation_resultat"]],
                         resultat = lus[["fiche/empreintes/resultat"]], code = lus[["fiche/empreintes/code"]]),
       transition_code = lus[["fiche/transition_code"]], periode = lus[["fiche/plan/periode"]],
       fin_effective = lus[["fiche/fin_effective"]],
       validite_usage = list(date_certification = lus[["fiche/validite_usage/date_certification"]],
                             echeance_validite = lus[["fiche/validite_usage/echeance_validite"]],
                             usage_declare = lus[["fiche/validite_usage/usage_declare"]]))

# Champ fiche$declarations (ADR 0029, points 9.4 et 10.2) : bloc `declarations`
# du plan canonique, un champ vide s'écrivant MENTION_NON_DECLARE, puis les quatre
# drapeaux que le rapport lit pour choisir ses mentions (seconde annotation, (y) et
# (ag) ; #661), logical uniques, toujours présents : mention_best_estimate et
# mention_certification, évalués ici une fois sur usage_suivi seul (prédicats du
# module donnees) ; mention_periode_construction et mention_agregats_sans_annee,
# évalués par controler_recouvrement_suivi() et lus dans `recouvrement`.
# periode_construction n'y est que sous l'origine « reference ».
fiche_declarations_suivi <- function(d, recouvrement) {
  non_declare <- texte_moteur(MENTION_NON_DECLARE)
  date_fiche <- function(x) if (length(x)) texte_date(unclass(x)) else non_declare
  texte <- function(x) if (length(x)) x else non_declare
  pc <- d[["periode_construction"]]
  c(list(usage_suivi = texte(d[["usage_suivi"]]), date_extraction = date_fiche(d[["date_extraction"]]),
         date_certification = date_fiche(d[["date_certification"]]),
         echeance_validite = date_fiche(d[["echeance_validite"]])),
    if (!is.null(pc)) list(periode_construction = list(debut = date_fiche(pc[["debut"]]), fin = date_fiche(pc[["fin"]]))),
    list(statistiques_demandees = texte(d[["statistiques_demandees"]]),
         changement_selection = texte(d[["changement_selection"]]),
         mention_best_estimate = usage_comprend_best_estimate(d[["usage_suivi"]]),
         mention_certification = usage_comprend_certification(d[["usage_suivi"]]),
         mention_periode_construction = recouvrement$mention_periode_construction,
         mention_agregats_sans_annee = recouvrement$mention_agregats_sans_annee))
}

# Table de colonnes d'un data.frame v de chemin `chemin` : légende (chemin,
# lignes, colonnes), en-tête (segment du nom de colonne, type), une ligne <tr>
# par ligne de l'objet, dans son ordre ; valeurs par l'écrivain. Lecture sans
# dispatch, la même que celle de texte_objet() (#313).
table_colonnes <- function(v, chemin) {
  nc <- longueur_lue(v)
  s <- segments_texte(enc2utf8(attr(v, "names", exact = TRUE)), nc)
  n <- .row_names_info(v, 2L)
  entetes <- character(nc)
  colonnes <- vector("list", nc)
  for (i in seq_len(nc)) {
    w <- texte_valeurs(.subset2(v, i), joindre_chemin(chemin, s[i]))
    entetes[i] <- paste0("<th>", echapper_html(s[i]), "<br>", echapper_html(w$type), "</th>")
    colonnes[[i]] <- if (n) strsplit(echapper_html(w$texte), "\n", fixed = TRUE)[[1L]] else character(0)
    if (length(colonnes[[i]]) != n)
      stop(paste0("table_colonnes() : colonne ", joindre_chemin(chemin, s[i]),
                  " sans une valeur par ligne (erreur de programmation)."),
           call. = FALSE)
  }
  corps <- if (nc && n) paste0("<tr><td>", do.call(paste, c(unname(colonnes), sep = "</td><td>")), "</td></tr>")
  c("<table>",
    paste0("<caption><code>", echapper_html(chemin), "</code> : data.frame ; lignes : ", texte_entier(n, chemin),
           " ; colonnes : ", texte_entier(nc, chemin), "</caption>"),
    "<thead>", paste0("<tr>", paste(entetes, collapse = ""), "</tr>"), "</thead>",
    "<tbody>", corps, "</tbody>", "</table>")
}

# Lignes HTML des racines `racines` de l'objet x, parcourues dans l'ordre de
# l'objet (segments de chemin de la fiche, segments_texte() et
# joindre_chemin()) : table de lignes chemin | type | longueur | valeurs (les
# lignes du texte de la grammaire 1, texte_objet()), interrompue par une table
# de colonnes à chaque data.frame ; structure seule pour CHEMINS_STRUCTURE_SEULE
# et pour les chemins qui nomment `en_structure` (mention de chacun, à la place de
# structure_seule), propres à l'appelant ; racine absente : « absent de l'objet ». `m` : mentions choisies par
# ecrire_rapport() (élément de MENTIONS_RAPPORT_PAR_ETAT_DE). `apres` : lignes
# HTML insérées après la table de colonnes du chemin qui les nomme. Lecture
# sans dispatch, la même que celle de texte_objet() (#313).
lignes_racines <- function(x, racines, m, apres = list(), en_structure = character(0)) {
  sortie <- character(0)
  en_cours <- character(0)
  fermer <- function() {
    if (length(en_cours))
      sortie <<- c(sortie, "<table>", "<thead>", "<tr><th>chemin</th><th>type</th><th>longueur</th><th>valeurs</th></tr>",
                   "</thead>", "<tbody>", en_cours, "</tbody>", "</table>")
    en_cours <<- character(0)
  }
  # Une ligne de la table de lignes ; `valeurs` est déjà échappé.
  ligne <- function(chemin, type, longueur, valeurs)
    en_cours <<- c(en_cours, paste0("<tr><td>", echapper_html(chemin), "</td><td>", echapper_html(type), "</td><td>",
                                    longueur, "</td><td>", valeurs, "</td></tr>"))
  vecteur <- function(v, chemin) {
    w <- texte_valeurs(v, chemin)
    ligne(chemin, w$type, texte_entier(longueur_lue(v), chemin), gsub("\n", "<br>", echapper_html(w$texte), fixed = TRUE))
  }
  noms <- function(v, chemin) {
    n <- attr(v, "names", exact = TRUE)
    if (is.null(n)) ligne(joindre_chemin(chemin, "@longueur"), "integer", texte_entier(1L, chemin),
                          texte_entier(longueur_lue(v), chemin))
    else vecteur(n, joindre_chemin(chemin, "@noms"))
  }
  structure_seule <- function(v, chemin) {
    mention <- echapper_html(if (chemin %in% names(en_structure)) en_structure[[chemin]] else m[["structure_seule"]])
    if (is.data.frame(v)) {
      # Lecture sans dispatch (.row_names_info(), attr()), la même que celle du
      # contrôle 6 : une classe de l'entrée définissant dim() ou names() ne
      # change pas ce que le rapport restitue (#294).
      colonnes <- gsub("\n", " ",
                       echapper_html(texte_valeurs(attr(v, "names", exact = TRUE), joindre_chemin(chemin, "@colonnes"))$texte),
                       fixed = TRUE)
      ligne(chemin, "data.frame", texte_entier(.row_names_info(v, 2L), chemin),
            paste0(mention, echapper_html(m[["structure_colonnes"]]), colonnes))
    } else {
      ligne(chemin, typeof(v), texte_entier(longueur_lue(v), chemin),
            paste0(mention, if (identical(chemin, "etapes/donnees/resultat/lignes_exclues"))
                              echapper_html(m[["structure_exclues"]])))
    }
  }
  noeud <- function(v, chemin) {
    # Valeur de classe d'encodage « bytes » (#128) : is.data.frame() lèverait
    # une erreur R ; l'écrivain la refuse
    # (type_non_canonique, chemin cité), y compris aux chemins que l'empreinte
    # du résultat exclut (fiche/versions, fiche/plateforme...).
    if (classe_bytes(v)) return(vecteur(v, chemin))
    if (chemin %in% c(CHEMINS_STRUCTURE_SEULE, names(en_structure))) return(structure_seule(v, chemin))
    if (is.null(v)) return(ligne(chemin, "NULL", texte_entier(0L, chemin), ""))
    if (is.data.frame(v)) {
      fermer()
      sortie <<- c(sortie, table_colonnes(v, chemin), apres[[chemin]])
      return(invisible())
    }
    if (is.list(v)) {
      noms(v, chemin)
      n <- attr(v, "names", exact = TRUE)
      s <- segments_texte(if (is.null(n)) NULL else enc2utf8(n), longueur_lue(v))
      for (i in seq_len(longueur_lue(v))) noeud(.subset2(v, i), joindre_chemin(chemin, s[i]))
      return(invisible())
    }
    if (!is.null(attr(v, "names", exact = TRUE))) noms(v, chemin)
    vecteur(v, chemin)
  }
  for (r in racines) {
    l <- lire_chemin(x, strsplit(r, "/", fixed = TRUE)[[1L]])
    if (l$present) noeud(l$valeur, r)
    else ligne(r, "", "", echapper_html(m[["racine_absente"]]))
  }
  fermer()
  sortie
}

# Mention d'unité des étapes positionnement, homogeneite, validation et
# importance_exclusions : si fiche/avertissement_unite est une chaîne unique
# non manquante, validation_unite_contrat sous l'unité d'observation contrat,
# validation_unite_non_determinee sous l'unité non_determinee (agrégats) ;
# rien sinon (avis d'actuary du 08/11/2026 sur #169, point 3 : la mention
# d'unité contrat serait fausse sous les agrégats).
mention_unite <- function(x, m) {
  au <- lire_chemin(x, c("fiche", "avertissement_unite"))$valeur
  if (!(is.character(au) && length(au) == 1L && !is.na(au))) return(NULL)
  unite <- lire_chemin(x, c("fiche", "unite_observation"))$valeur
  if (identical(unite, "contrat")) return(paragraphe(m[["validation_unite_contrat"]]))
  if (identical(unite, "non_determinee")) return(paragraphe(m[["validation_unite_non_determinee"]]))
  NULL
}

# Un paragraphe, un élément de liste : texte échappé.
paragraphe <- function(...) paste0("<p>", echapper_html(paste0(...)), "</p>")
element_liste <- function(...) paste0("<li>", echapper_html(paste0(...)), "</li>")

# Construction pondérée par les montants : le plan de la fiche porte
# definition_montant, équivalent au rôle « montant » déclaré (ADR 0027, points
# 2.2 et 5.1) ; lecture du champ, aucun calcul.
rapport_pondere <- function(x) !is.null(lire_chemin(x, c("fiche", "plan", "definition_montant"))$valeur)

# L'étape incertitude est au plan et rend ses intervalles, lu dans la fiche
# seule (ADR 0025, point 1.1 : l'export ne lit rien sous etapes) : étape
# présente dans fiche/plan/etapes, avertissement incertitude_sans_bornes absent
# de fiche/avertissements. calculer_incertitude() (module fermeture) l'émet si
# et seulement si aucun intervalle n'est rendu (règle : intervalle_produit()).
# FALSE sans l'étape.
intervalles_incertitude <- function(x) {
  !is.null(lire_chemin(x, c("fiche", "plan", "etapes", "incertitude"))$valeur) &&
    !("incertitude_sans_bornes" %in% lire_chemin(x, c("fiche", "avertissements", "code"))$valeur)
}

# Table finale après une marge par quantile (#531), lue dans table/marge/echelle :
# choix des mentions de l'étape marge et de la table finale, commun au rapport figé
# et à l'export (ADR 0012 et 0025, annotations du 28/12/2026). FALSE sans marge.
marge_quantile_lue <- function(x) marge_par_quantile(.subset(lire_chemin(x, c("table", "marge", "echelle"))$valeur, 1L))

# Mention `cle` de `m`, ou sa variante sous la marge par quantile (suffixe _quantile).
mention_marge <- function(x, m, cle) m[[if (marge_quantile_lue(x)) paste0(cle, "_quantile") else cle]]

# Corps HTML des sections « lecture » et « identification », communs aux deux
# rapports figés (construction et suivi ; ADR 0029, seconde annotation, (ab)) ; `m` :
# mentions du rapport.
corps_lecture <- function(m) {
  conventions <- vapply(seq_along(CONVENTIONS_TEXTE), function(i)
    element_liste(names(CONVENTIONS_TEXTE)[i], " : ", CONVENTIONS_TEXTE[i]), "")
  c(paragraphe(m[["lecture_1"]]), paragraphe(m[["lecture_2"]]), paragraphe(m[["lecture_3"]]),
    "<ul>", conventions, "</ul>",
    paragraphe(m[["lecture_4"]]), paragraphe(m[["lecture_5"]]), paragraphe(m[["lecture_6"]]),
    paragraphe(m[["lecture_7_debut"]], texte_valeurs(EMPREINTE_CODE, "EMPREINTE_CODE")$texte, m[["lecture_7_fin"]]))
}
corps_identification <- function(x, racines, m)
  c(lignes_racines(x, racines, m),
    "<ul>", element_liste(m[["empreinte_algorithme"]]), element_liste(m[["empreinte_donnees"]]),
    element_liste(m[["empreinte_fichier"]]), element_liste(m[["empreinte_resultat_code"]]), "</ul>",
    paragraphe(m[["plateforme"]]),
    paragraphe(m[["integrite"]], m[["integrite_hors_1"]],
               paste(setdiff(CHEMINS_HORS_RESULTAT, c("execution", "fiche/empreintes/resultat")), collapse = ", "),
               m[["integrite_hors_2"]]))

# Corps HTML de la section k de SECTIONS_RAPPORT pour l'objet x (contrôlé).
# Champs de l'objet et colonnes de SECTIONS_RAPPORT lus sans dispatch
# (lire_champ(), lire_chemin(), attr(), .subset2() ; #313), comme dans
# titre_section(), mention_unite() et ecrire_rapport(). `m` : mentions
# choisies par ecrire_rapport() selon l'état de départ (etat_de_rapport()).
corps_section <- function(x, k, m) {
  id <- .subset2(SECTIONS_RAPPORT, "section")[k]
  nature <- .subset2(SECTIONS_RAPPORT, "nature")[k]
  racines <- .subset2(.subset2(SECTIONS_RAPPORT, "racines"), k)
  etapes <- attr(lire_champ(x, "etapes"), "names", exact = TRUE)
  if (identical(id, "lecture")) return(corps_lecture(m))
  if (identical(id, "identification")) return(corps_identification(x, racines, m))
  # Section donnees_recues : mention tables_reference_parametres après le
  # tableau, une fois, si une table de fiche/tables_reference est de statut
  # synthetique (lu dans l'objet, #163) ; rien sinon. vapply(tr, …) parcourt la
  # liste telle quelle, sans unclass() : une classe sur tr dispatcherait
  # as.list() (mesuré : as.list.foo appelé, #322 point 5). Cela n'arrive pas
  # par ecrire_rapport() : fiche/tables_reference est dans le périmètre de
  # l'empreinte du résultat, et l'écrivain refuse une liste de classe, sur la
  # liste comme sur un élément (erreur de recalcul : objet_modifie au contrôle 3,
  # avant tout rendu ; l'empreinte ne se reconsigne pas non plus sur un tel
  # objet). Seul un appel direct de corps_section() hors de ce contrôle
  # dispatcherait.
  if (identical(id, "donnees_recues")) {
    tr <- lire_chemin(x, c("fiche", "tables_reference"))$valeur
    synthetique <- is.list(tr) &&
      any(vapply(tr, function(e) is.list(e) && identical(lire_champ(e, "statut"), "synthetique"), NA))
    return(c(lignes_racines(x, racines, m), if (synthetique) paragraphe(m[["tables_reference_parametres"]])))
  }
  # Section validite_usage (#523 ; ADR 0023, point 8.3) : les cinq éléments
  # de fiche/validite_usage, puis la mention L111-7 d'E3.8 si et seulement si
  # le drapeau mention_l111_7, évalué par assembler_fiche(), vaut TRUE (lu,
  # jamais évalué ici ; ADR 0012, annotation du 10/12/2026, (d)).
  if (identical(id, "validite_usage")) {
    drapeau <- lire_chemin(x, c("fiche", "validite_usage", "mention_l111_7"))$valeur
    return(c(lignes_racines(x, racines, m), if (isTRUE(drapeau)) paragraphe(m[["validite_usage_l111_7"]])))
  }
  if (identical(id, "table_finale")) return(corps_table_finale(x, racines, m))
  if (identical(nature, "objet")) return(lignes_racines(x, racines, m))
  if (identical(nature, "etape")) {
    e <- .subset2(SECTIONS_RAPPORT, "etape")[k]
    if (!(e %in% etapes))
      return(c(paragraphe(m[["etape_absente_1"]], e, m[["etape_absente_2"]], e, m[["etape_absente_3"]]),
               # Segmentation sous une pondération par les montants (#627) :
               # l'étape homogeneite y est refusée, non oubliée du plan.
               if (identical(e, "homogeneite") && rapport_pondere(x) &&
                   length(lire_chemin(x, c("fiche", "plan", "segmentation"))$valeur))
                 paragraphe(m[["ponderation_homogeneite"]])))
    if (identical(e, "validation")) {
      # Étape validation : mentions fixes, lues dans l'objet (relation, unité,
      # appariement), avant ses tables (M258) ; relation à trois valeurs
      # (switch explicite, erreur de programmation par défaut ; #167, F5,
      # F9) : sous positionnee, première phrase de validation_sans_verdict
      # omise, mentions validation_positionnee et validation_h0_positionnee
      # (C2), multiplicité, hypothèses des tests et Monte-Carlo multinomial ;
      # sous les deux autres, première phrase selon la présence de l'étape
      # positionnement (décision du mainteneur du 08/11/2026). Sous lissee,
      # hypothèses des tests par validation_hypotheses_tests_lissee (#245, b).
      pv <- lire_chemin(x, c("etapes", "validation", "parametres"))$valeur
      # Sous positionnee, mentions selon la méthode du positionnement, lue
      # dans l'objet (#588 ; avis de forme (0'') de B65, G5) : smr, mentions
      # inchangées ; brass et glm_reference (#589), déclinaisons _ajustee,
      # plus, sous glm_reference, validation_positionnee_glm_reference après
      # la relation (C6) ; autre valeur : erreur de programmation.
      positionnee_lue <- function() {
        mp <- lire_chemin(x, c("etapes", "positionnement", "parametres", "methode"))$valeur
        switch(if (is.character(mp) && length(mp) == 1L && !is.na(mp)) mp else "",
          smr = list(verdict = paragraphe(m[["validation_sans_verdict"]]), relation = "validation_positionnee",
                     h0 = "validation_h0_positionnee", tests = TRUE, hyp = "validation_hypotheses_tests",
                     mc = "validation_monte_carlo_positionnee"),
          brass = , glm_reference =
            list(verdict = paragraphe(m[["validation_sans_verdict"]]),
                 relation = "validation_positionnee_ajustee", h0 = "validation_h0_positionnee_ajustee",
                 tests = TRUE, hyp = "validation_hypotheses_tests_positionnee_ajustee",
                 mc = "validation_monte_carlo_positionnee_ajustee",
                 complement = if (identical(mp, "glm_reference")) "validation_positionnee_glm_reference"),
          stop("corps_section() : méthode de positionnement sans mentions de validation (erreur de programmation).",
               call. = FALSE))
      }
      table_prise <- if ("positionnement" %in% etapes) "validation_sans_verdict_table_positionnement"
                     else "validation_sans_verdict_table"
      sans_verdict <- paragraphe(m[[table_prise]], " ", m[["validation_sans_verdict"]])
      r <- switch(relation_lue(lire_champ(pv, "relation_table")),
        independante = list(verdict = sans_verdict, relation = "validation_independante", h0 = "validation_h0",
                            tests = TRUE, hyp = "validation_hypotheses_tests", mc = "validation_monte_carlo"),
        ajustee_hors_outil = list(verdict = sans_verdict, relation = "validation_ajustee", h0 = "validation_h0",
                                  tests = FALSE, mc = NULL),
        positionnee = positionnee_lue(),
        lissee = list(verdict = paragraphe(m[["validation_sans_verdict"]]), relation = "validation_lissee",
                      h0 = "validation_h0_lissee", tests = TRUE, hyp = "validation_hypotheses_tests_lissee",
                      mc = "validation_monte_carlo_lissee"),
        stop("corps_section() : relation de l'étape validation sans mentions (erreur de programmation).", call. = FALSE))
      # Sous une pondération par les montants (#633) : validation_ponderee en
      # tête ; ni relation, ni hypothèse nulle, ni hypothèses des tests, ni
      # multiplicité, ni Monte-Carlo, qui décriraient des tests non calculés.
      if (rapport_pondere(x))
        return(c(paragraphe(m[["validation_ponderee"]]),
                 r$verdict,
                 mention_unite(x, m),
                 if (identical(lire_champ(pv, "appariement_sexe"), "ensemble_par_sexe")) paragraphe(m[["validation_ensemble"]]),
                 paragraphe(m[["validation_reference_ponderee"]]),
                 lignes_racines(x, racines, m)))
      return(c(r$verdict,
               paragraphe(m[[r$relation]]),
               if (!is.null(r$complement)) paragraphe(m[[r$complement]]),
               paragraphe(m[[r$h0]]),
               if (r$tests) paragraphe(m[[r$hyp]]),
               mention_unite(x, m),
               if (identical(lire_champ(pv, "appariement_sexe"), "ensemble_par_sexe")) paragraphe(m[["validation_ensemble"]]),
               if (r$tests) c(paragraphe(m[["validation_multiplicite"]]), paragraphe(m[[r$mc]])),
               paragraphe(m[["validation_reference"]]),
               lignes_racines(x, racines, m)))
    }
    if (identical(e, "lissage")) {
      # Étape lissage : mentions de la méthode (#223, spécification de forme,
      # § 5) ; aucune mention d'unité sous wh_quadratique (g fonction
      # déterministe de q^, sans test ni intervalle ; amendement d'actuary du
      # 11/11/2026, point 6). Une méthode sans mentions est une erreur de
      # programmation.
      methode <- lire_chemin(x, c("etapes", "lissage", "parametres", "methode"))$valeur
      mentions <- switch(if (is.character(methode) && length(methode) == 1L && !is.na(methode)) methode else "",
        wh_quadratique = c(paragraphe(m[["lissage_quadratique"]]), paragraphe(m[["lissage_conservation"]]),
                           paragraphe(m[["lissage_echelle"]])),
        wh_poisson = c(paragraphe(m[["lissage_poisson"]]), paragraphe(m[["lissage_conservation_poisson"]]),
                       paragraphe(m[["lissage_echelle"]])),
        stop("corps_section() : méthode de lissage sans mentions (erreur de programmation).", call. = FALSE))
      return(c(mentions, lignes_racines(x, racines, m)))
    }
    if (identical(e, "positionnement")) {
      # Étape positionnement : mentions fixes (#167, M289, Q7), puis mention
      # d'unité contrat sous la même condition que l'étape validation.
      # Mentions de la méthode : smr (M293 ; mentions propres sous une
      # pondération par les montants, #632), brass (#588, G5), glm_reference
      # (#589) ; une autre
      # valeur est une erreur de programmation (avis d'actuary du 07/11/2026).
      methode <- lire_chemin(x, c("etapes", "positionnement", "parametres", "methode"))$valeur
      mentions <- switch(if (is.character(methode) && length(methode) == 1L && !is.na(methode)) methode else "",
        smr = c(if (rapport_pondere(x))
                  c(paragraphe(m[["positionnement_pondere"]]), paragraphe(m[["positionnement_forme_ponderee"]]))
                else c(paragraphe(m[["positionnement_methode"]]), paragraphe(m[["positionnement_forme"]])),
                paragraphe(m[["positionnement_ecart_note"]])),
        brass = c(paragraphe(m[["positionnement_brass"]]), paragraphe(m[["positionnement_brass_forme"]]),
                  paragraphe(m[["positionnement_brass_ecart_note"]])),
        glm_reference = c(paragraphe(m[["positionnement_glm_reference"]]),
                          paragraphe(m[["positionnement_glm_reference_forme"]]),
                          paragraphe(m[["positionnement_glm_reference_ecart_note"]])),
        stop("corps_section() : méthode de positionnement sans mentions (erreur de programmation).", call. = FALSE))
      return(c(mentions,
               mention_unite(x, m),
               lignes_racines(x, racines, m)))
    }
    if (identical(e, "fermeture")) {
      # Étape fermeture : paragraphe fixe de portée (#430 ; ADR 0020, point
      # 16.12, R10), sans mention d'unité ; sous une pondération par les
      # montants, fermeture_ponderee (#632).
      return(c(paragraphe(m[["fermeture_portee"]]),
               if (rapport_pondere(x)) paragraphe(m[["fermeture_ponderee"]]), lignes_racines(x, racines, m)))
    }
    if (identical(e, "table_unique")) {
      # Étape table_unique (#450 ; ADR 0022, point 8.2) : mentions choisies par
      # la voie lue dans l'objet (etapes/table_unique/parametres/voie), sans
      # calcul ; sous la combinaison : (M-a), (h4) si l'étape fermeture est
      # au plan, puis, sous arrondi = aucun, la mention de l'effectif de
      # départ, puis celle de l'effet de structure (#485), toujours, et celle
      # de la structure déclarée si etapes/table_unique/resultat/
      # effet_structure_valeur n'est pas NULL, suivie, selon l'objet, de celle
      # de la troncature (colonne troncature) et de celle de la combinaison en
      # q_x (parametres/regle) ; sous la population
      # regroupée (#491) : variante de la voie B, rappel fixe, puis, selon
      # l'état lu dans l'objet (etapes/table_unique/resultat/etat_structure_sexe),
      # la mention « structure par sexe non mesurable » et celle du niveau sans
      # effet (#484), ou, sous le rôle sexe, celle du niveau sans intervalle
      # quand aucune valeur de etapes/table_unique/resultat/informativite_sexe/etat
      # ne vaut produite. Une voie sans mentions est une erreur de programmation.
      pt <- lire_chemin(x, c("etapes", "table_unique", "parametres"))$valeur
      voie <- lire_champ(pt, "voie")
      mentions <- switch(if (is.character(voie) && length(voie) == 1L && !is.na(voie)) voie else "",
        combinaison = c(paragraphe(m[["table_unique_mention_a"]]),
                        if ("fermeture" %in% etapes) paragraphe(m[["table_unique_par_sexe"]]),
                        if (identical(lire_champ(pt, "arrondi"), "aucun")) paragraphe(m[["table_unique_effectif_sans_effet"]]),
                        paragraphe(m[["table_unique_effet_structure"]]),
                        if (!is.null(esv <- lire_chemin(x, c("etapes", "table_unique", "resultat",
                                                              "effet_structure_valeur"))$valeur))
                          c(paragraphe(m[["table_unique_effet_structure_valeur"]]),
                            if (any(lire_champ(esv, "troncature") %in% TRUE))
                              paragraphe(m[["table_unique_effet_structure_troncature"]]),
                            if (identical(lire_champ(pt, "regle"), "combinaison_qx"))
                              paragraphe(m[["table_unique_effet_structure_qx"]]))),
        population_regroupee = c(
          paragraphe(m[["table_unique_mention_b"]]), paragraphe(m[["table_unique_rappel_b"]]),
          if (identical(lire_chemin(x, c("etapes", "table_unique", "resultat", "etat_structure_sexe"))$valeur,
                        "structure_sexe_non_mesurable"))
            c(paragraphe(m[["table_unique_non_mesurable"]]), paragraphe(m[["table_unique_niveau_sans_effet"]]))
          else if (!any(lire_chemin(x, c("etapes", "table_unique", "resultat", "informativite_sexe", "etat"))$valeur %in%
                        "produite"))
            paragraphe(m[["table_unique_niveau_sans_intervalle"]])),
        stop("corps_section() : voie de la table unique sans mentions (erreur de programmation).", call. = FALSE))
      return(c(mentions, lignes_racines(x, racines, m)))
    }
    if (identical(e, "incertitude")) {
      # Étape incertitude (#644) : mentions choisies par lecture de l'objet
      # (intervalles rendus ou non, état d'un âge, unité tirée, zone fermée),
      # puis l'étape entière.
      rendus <- intervalles_incertitude(x)
      etats <- lire_chemin(x, c("etapes", "incertitude", "resultat", "valeurs", "etat_incertitude"))$valeur
      contrat <- identical(lire_chemin(x, c("etapes", "incertitude", "parametres", "unite_tiree"))$valeur, "contrat")
      fermee <- !is.null(lire_chemin(x, c("table", "zone_fermee"))$valeur)
      cles <- c("incertitude_portee", "incertitude_replications",
                if (rendus) "incertitude_erreurs" else "incertitude_non_produite",
                if ("sans_dispersion" %in% etats) "incertitude_sans_dispersion",
                if (rendus && fermee) "incertitude_table_fermee",
                if (contrat) "incertitude_unite_contrat")
      return(c(vapply(cles, function(k) paragraphe(m[[k]]), "", USE.NAMES = FALSE), lignes_racines(x, racines, m)))
    }
    if (identical(e, "marge")) {
      # Étape marge (#530 ; ADR 0024, points 6.3 et 10.1) : mention fixe
      # marge_usage, toujours, aux mêmes octets quels que soient l'usage et
      # les facteurs (deux formes : facteur déclaré, marge par quantile,
      # #531) ; règle de l'échelle lue dans
      # etapes/marge/parametres/echelle (une échelle sans mention est une
      # erreur de programmation) ; convention R1 si une valeur de
      # etapes/marge/resultat/tables/etat_table dit une table non fermée.
      # Lecture de valeurs, aucun calcul.
      echelle <- lire_chemin(x, c("etapes", "marge", "parametres", "echelle"))$valeur
      regle <- switch(if (is.character(echelle) && length(echelle) == 1L && !is.na(echelle)) echelle else "",
        qx = m[["marge_echelle_qx"]], intensite = m[["marge_echelle_intensite"]],
        intensite_quantile = m[["marge_echelle_intensite_quantile"]],
        stop("corps_section() : \u00e9chelle de la marge sans mention (erreur de programmation).", call. = FALSE))
      r1 <- any(lire_chemin(x, c("etapes", "marge", "resultat", "tables", "etat_table"))$valeur %in%
                  "non_fermee_convention_r1")
      return(c(paragraphe(mention_marge(x, m, "marge_usage")), paragraphe(regle), if (r1) paragraphe(m[["marge_r1"]]),
               lignes_racines(x, racines, m)))
    }
    if (identical(e, "homogeneite")) {
      # Étape homogeneite : mention fixe (#168, spécification, § 6), puis
      # mention d'unité contrat sous la même condition que l'étape validation.
      return(c(paragraphe(m[["homogeneite_portee"]]),
               mention_unite(x, m),
               lignes_racines(x, racines, m)))
    }
    if (identical(e, "coherence_regularite")) {
      # Étape coherence_regularite : mentions fixes (#144, spécification de
      # forme, § 3), sans mention d'unité (aucune observation lue).
      # Sous l'étape marge (#530 ; ADR 0024, point 10.3) : mention d'ordre,
      # choisie par lecture de table/marge (non NULL).
      marge <- !is.null(lire_chemin(x, c("table", "marge"))$valeur)
      return(c(paragraphe(m[["coherence_portee"]]), paragraphe(m[["coherence_comparaison"]]),
               paragraphe(m[["coherence_convention"]]), if (marge) paragraphe(m[["coherence_marge"]]),
               lignes_racines(x, racines, m)))
    }
    if (identical(e, "comparaison")) return(c(mentions_comparaison(x, m), lignes_racines(x, racines, m)))
    if (identical(e, "importance_exclusions")) {
      # Étape importance_exclusions : mention fixe (M259), puis mention d'unité
      # contrat sous la même condition que l'étape validation (Q-c).
      return(c(paragraphe(m[["importance_exclusions_portee"]]),
               mention_unite(x, m),
               lignes_racines(x, racines, m)))
    }
    if (identical(e, "donnees")) {
      # Étape donnees : définition du montant et lecture des paliers, si le
      # plan de la fiche porte definition_montant (équivalent au rôle déclaré ;
      # ADR 0027, point 5.1). La nature, texte libre, passe par l'écrivain ;
      # les deux autres éléments sont des codes de listes fermées.
      dm <- lire_chemin(x, c("fiche", "plan", "definition_montant"))$valeur
      return(c(if (!is.null(dm))
                 c(paragraphe(m[["ponderation_definition_1"]],
                              texte_valeurs(lire_champ(dm, "nature"), "fiche/plan/definition_montant/nature")$texte,
                              m[["ponderation_definition_2"]], lire_champ(dm, "date_mesure"),
                              m[["ponderation_definition_3"]], lire_champ(dm, "reassurance"),
                              m[["ponderation_definition_4"]]),
                   paragraphe(m[["ponderation_paliers"]])),
               lignes_racines(x, racines, m)))
    }
    if (identical(e, "exposition") && rapport_pondere(x))
      return(c(paragraphe(m[["ponderation_exposition"]]), paragraphe(m[["ponderation_hypotheses"]]),
               lignes_racines(x, racines, m)))
    if (!identical(e, "brut")) return(lignes_racines(x, racines, m))
    # Étape brut : note sur la colonne taux en tête ; légendes immédiatement
    # après le tableau des statuts (spécification d'actuary, § 2.4).
    # Sous une pondération par les montants, trois mentions de plus (#627 ; ADR
    # 0027, point 10.2).
    ponderee <- rapport_pondere(x)
    legendes <- c(paragraphe(m[["brut_legende"]]),
                  if (ponderee) paragraphe(m[["ponderation_intervalles"]]),
                  if ("binomial" %in% lire_chemin(x, c("etapes", "brut", "parametres", "estimateurs"))$valeur)
                    paragraphe(m[["brut_binomial"]]))
    apres <- list("etapes/brut/parametres/statuts" = legendes)
    if (ponderee) apres[["etapes/brut/resultat/poisson_pondere"]] <- paragraphe(m[["ponderation_concentration"]])
    return(c(paragraphe(m[["brut_note"]]), if (ponderee) paragraphe(m[["ponderation_brut"]]),
             lignes_racines(x, racines, m, apres)))
  }
  if (identical(id, "suffisance"))
    return(c(paragraphe(m[["suffisance_intro"]]), "<ul>",
             element_liste(m[[if ("exposition" %in% etapes) "suffisance_exposition" else "suffisance_exposition_absente"]]),
             element_liste(m[[if ("brut" %in% etapes) "suffisance_brut" else "suffisance_brut_absente"]]),
             element_liste(m[[if ("homogeneite" %in% etapes) "suffisance_homogeneite"
                              else "suffisance_homogeneite_absente"]]),
             element_liste(m[[if (intervalles_incertitude(x)) "largeur_intervalles"
                              else if ("incertitude" %in% etapes) "largeur_non_produite" else "largeur"]]), "</ul>"))
  if (identical(id, "rejeu"))
    return(c(paragraphe(m[["rejeu_1"]], TEXTE_REJEU_FICHE), paragraphe(m[["rejeu_2"]]), paragraphe(m[["rejeu_3"]])))
  stop(paste0("corps_section() : section ", id, " sans rendu (erreur de programmation)."), call. = FALSE)
}

# Mentions fixes de la section etape_comparaison (#524 ; ADR 0023, point 8.4),
# choisies par lecture de valeurs de etapes/comparaison/resultat (colonnes
# nature, domaine, etat_experience de comparaisons ; statut,
# regle_comparaison, decalages_appliques, designation_sexe, sexe_concordant
# de tables) et de table/ponderation (non NULL : table d'expérience pondérée,
# mentions comparaison_table_ponderee et, si une comparaison est de nature rente
# viagère, comparaison_rente_ponderee ; #632), jamais par un calcul ni par un nom
# de table : portée ; règle
# des rentes viagères si une comparaison est de cette nature au domaine des
# tarifs (M891), plancher sur les provisions si une comparaison est de cette
# nature au domaine provisions (M891 ; formule de M897), l'une et l'autre
# si les deux domaines sont déclarés ; comparaison informative si une
# autre nature est déclarée ;
# ordre et convention R1 ; table d'expérience non fermée ; structure seule de
# qx ; convention d'âge ; table importée ; table synthétique ; conjonction
# (une valeur TRUE de la colonne conjonction de comparaisons) ; règle propre
# table_unique (M893) ; par ligne de tables d'une comparaison de nature rente
# viagère, quel que soit le domaine (M892), cas lus dans l'ordre : règle
# propre table_unique ; sinon désignation DESIGNATION_RENTE_VIAGERE : aucune
# mention de ligne (couverte par la règle des rentes viagères ou le plancher
# sur les provisions ; un sexe non concordant a sa mention de sexe) ; sinon
# table embarquée : mention de sa désignation (comparaison_rente_<valeur>),
# ou sans désignation ; sinon (importee, synthetique) : table non
# homologuée ; puis, par ligne, décalages non appliqués (nature
# autre_cas_de_vie) et sexe non concordant (texte selon la désignation
# déclarée au catalogue) ; renvoi aux statuts. Une mention de ligne cite la
# clé naturelle de la ligne (CLE_LIGNE_COMPARAISON, M885 ; constat F1 de la
# revue finale) : comparaison, clé de table, sexe lu (sexe_table, toujours)
# et décalages (decalages, si decalages_appliques vaut TRUE), par lecture de
# valeurs, sans recherche de doublons ni tri au rendu (ADR 0012, point 2.2).
mentions_comparaison <- function(x, m) {
  r <- lire_chemin(x, c("etapes", "comparaison", "resultat"))$valeur
  cp <- lire_champ(r, "comparaisons"); tb <- lire_champ(r, "tables")
  natures <- lire_champ(cp, "nature"); domaines <- lire_champ(cp, "domaine")
  ch <- "etapes/comparaison/resultat/tables"
  ligne <- function(k, texte)
    paragraphe(m[["comparaison_ligne_1"]], texte_valeurs(.subset2(tb, "comparaison")[k], joindre_chemin(ch, "comparaison"))$texte,
               m[["comparaison_ligne_2"]], texte_valeurs(.subset2(tb, "table")[k], joindre_chemin(ch, "table"))$texte,
               m[["comparaison_ligne_sexe"]],
               texte_valeurs(.subset2(tb, "sexe_table")[k], joindre_chemin(ch, "sexe_table"))$texte,
               if (.subset2(tb, "decalages_appliques")[k])
                 paste0(m[["comparaison_ligne_decalages"]],
                        texte_valeurs(.subset2(tb, "decalages")[k], joindre_chemin(ch, "decalages"))$texte),
               m[["comparaison_ligne_3"]], texte)
  rang <- match(.subset2(tb, "comparaison"), lire_champ(cp, "comparaison"))
  nature_ligne <- natures[rang]
  rentes <- which(nature_ligne == "rente_viagere")
  non_appliques <- which(nature_ligne == "autre_cas_de_vie" & !.subset2(tb, "decalages_appliques"))
  autre_sexe <- which(.subset2(tb, "sexe_concordant") %in% FALSE)
  texte_sexe <- function(k) {
    d <- .subset2(tb, "designation_sexe")[k]
    m[[if (is.na(d)) "comparaison_sexe_sans_designation" else paste0("comparaison_sexe_", d)]]
  }
  # Mention de ligne d'une comparaison de nature rente viagère (M892) ; NULL
  # pour une table désignée pour les contrats de rente viagère.
  texte_viagere <- function(k) {
    d <- .subset2(tb, "designation_sexe")[k]
    if (.subset2(tb, "regle_comparaison")[k] %in% "table_unique") return(m[["comparaison_rente_table_unique"]])
    if (d %in% DESIGNATION_RENTE_VIAGERE) return(NULL)
    if (.subset2(tb, "statut")[k] == "embarquee")
      return(m[[if (is.na(d)) "comparaison_rente_sans_designation" else paste0("comparaison_rente_", d)]])
    m[["comparaison_rente_non_homologuee"]]
  }
  ponderee <- !is.null(lire_chemin(x, c("table", "ponderation"))$valeur)
  c(paragraphe(m[["comparaison_portee"]]),
    if (ponderee) paragraphe(m[["comparaison_table_ponderee"]]),
    if (any(natures == "rente_viagere" & domaines == "tarif")) paragraphe(m[["comparaison_rente_viagere"]]),
    if (any(natures == "rente_viagere" & domaines == "provisions")) paragraphe(m[["comparaison_provisions"]]),
    if (ponderee && any(natures == "rente_viagere")) paragraphe(m[["comparaison_rente_ponderee"]]),
    if (any(natures != "rente_viagere")) paragraphe(m[["comparaison_informative"]]),
    paragraphe(m[["comparaison_ordre"]]), paragraphe(m[["comparaison_r1"]]),
    if (any(lire_champ(cp, "etat_experience") != "fermee")) paragraphe(m[["comparaison_non_fermee"]]),
    paragraphe(m[["comparaison_qx_structure"]]), paragraphe(m[["comparaison_convention_age"]]),
    if (any(.subset2(tb, "statut") == "importee")) paragraphe(m[["comparaison_importee"]]),
    if (any(.subset2(tb, "statut") == "synthetique")) paragraphe(m[["comparaison_synthetique"]]),
    if (any(lire_champ(cp, "conjonction"))) paragraphe(m[["comparaison_conjonction"]]),
    if (any(.subset2(tb, "regle_comparaison") %in% "table_unique")) paragraphe(m[["comparaison_table_unique"]]),
    unlist(lapply(rentes, function(k) { t <- texte_viagere(k); if (!is.null(t)) ligne(k, t) }), use.names = FALSE),
    unlist(lapply(non_appliques, function(k) ligne(k, m[["comparaison_decalages_non_appliques"]])), use.names = FALSE),
    unlist(lapply(autre_sexe, function(k) ligne(k, texte_sexe(k))), use.names = FALSE),
    mentions_fermetures_comparaison(r, m),
    paragraphe(m[["comparaison_statuts"]]))
}

# Mentions des fermetures déclarées des tables de comparaison (#529 ; ADR
# 0024, point 8.4 ; M917), par lecture de etapes/comparaison/resultat/
# fermetures (`r` : resultat de l'étape) : rien si l'élément est NULL ; sinon
# la mention fixe comparaison_fermee_r1, puis, par ligne de l'élément, dans
# son ordre, le libellé « hypothèse de l'utilisateur » de la table embarquée,
# importée ou synthétique (colonne statut ; toute autre valeur est une erreur
# de programmation, aucune branche par défaut), qui cite la clé, le
# sexe lu, la méthode, l'âge de raccordement et l'âge de fin de table de la
# ligne, écrits par texte_valeurs() ; aucun calcul.
mentions_fermetures_comparaison <- function(r, m) {
  f <- lire_champ(r, "fermetures")
  if (is.null(f)) return(character(0))
  ch <- "etapes/comparaison/resultat/fermetures"
  val <- function(col, k) texte_valeurs(.subset2(f, col)[k], joindre_chemin(ch, col))$texte
  lignes <- vapply(seq_len(.row_names_info(f, 2L)), function(k) {
    statut <- .subset2(f, "statut")[k]
    if (!(statut %in% c("embarquee", "importee", "synthetique")))
      stop("mentions_fermetures_comparaison() : statut de table sans mention (erreur de programmation).", call. = FALSE)
    paragraphe(m[[paste0("comparaison_fermee_1_", statut)]], val("table", k),
               m[["comparaison_ligne_sexe"]], val("sexe_table", k), m[["comparaison_fermee_methode"]],
               val("methode", k), m[["comparaison_fermee_raccordement"]], val("age_raccordement", k),
               m[["comparaison_fermee_age_fin"]], val("age_fin_table", k),
               m[[paste0("comparaison_fermee_2_", statut)]])
  }, "")
  c(paragraphe(m[["comparaison_fermee_r1"]]), lignes)
}

# Mentions de la section table_finale (#430 ; ADR 0020, points 11.2 et 11.3 ;
# ADR 0025, point 2.5 ; #437) : seule fonction qui décide des mentions d'une
# table finale, pour ses deux rendus. Rend des textes nus (character, marqués
# UTF-8), nommés par leur clé, dans l'ordre du document : sans zone fermée,
# table_non_fermee ; avec zone fermée, par segment (ligne de
# table/zone_fermee), zone_fermee (mention de zone fermée, A9, ensembles vides
# compris) puis hypothese_zone_fermee (phrase neutre, H) ; si le drapeau
# fiche/validite_usage/mention_best_estimate_zone_fermee vaut TRUE (#541 ;
# évalué par fiche_validite_usage(), lu ici sans rien évaluer),
# zone_fermee_best_estimate, une fois ; sous l'étape marge (table/marge non
# NULL ; #530), table_apres_marge ; si l'étape incertitude rend ses intervalles
# (intervalles_incertitude() ; #644), table_incertitude, et la mention
# précédente de la zone fermée prend sa variante, sous la même clé ; si
# table/ponderation n'est pas NULL (#632),
# table_ponderee, qui nomme la définition du montant (la nature, texte libre,
# par l'écrivain), puis table_ponderee_certification ; enfin, si l'état
# d'arrivée de la transition est le décès (TRANSITIONS$arrivee ; #628),
# table_du_moment. corps_table_finale() les balise par
# paragraphe(), ecrire_table_finale() les écrit en lignes d'en-tête. Valeurs
# lues dans table/zone_fermee, écrites par l'écrivain (texte_valeurs()) ;
# aucun calcul. `x` : objet contrôlé dont la table finale n'est pas NULL ;
# `m` : mentions choisies selon l'état de départ (etat_de_rapport()).
mentions_table_finale <- function(x, m) {
  tb <- lire_champ(x, "table")
  z <- lire_champ(tb, "zone_fermee")
  mentions <- if (is.null(z)) c(table_non_fermee = m[["table_non_fermee"]]) else {
    cles <- lire_champ(tb, "cles")
    segs <- cles[-1L]
    # Règle de lecture par le nom (ADR 0022, point 4.5, M803) : une colonne
    # sexe de zone_fermee que cles ne nomme pas identifie aussi chaque ligne ;
    # la table est alors une table unique, chaque ligne décrit la zone fermée
    # de la table finale d'un sexe (libellé par les colonnes d'identification,
    # dans l'ordre de zone_fermee, entre parenthèses).
    noms_z <- attr(z, "names", exact = TRUE)
    par_sexe <- "sexe" %in% noms_z && !("sexe" %in% cles)
    if (par_sexe) segs <- noms_z[noms_z %in% c(segs, "sexe")]
    n <- .row_names_info(z, 2L)
    ch <- "table/zone_fermee"
    ecrit <- function(col, i) texte_valeurs(.subset2(z, col)[i], joindre_chemin(ch, col))$texte
    na <- function(col, i) is.na(.subset2(z, col)[i])
    unlist(lapply(seq_len(n), function(i) {
      libelle <- if (length(segs))
        paste(vapply(segs, function(k) paste0(enc2utf8(k), m[["segment_egal"]], ecrit(k, i)), ""),
              collapse = m[["segment_separateur"]])
      else m[["segment_unique"]]
      remplaces <- if (na("age_min_remplacee", i)) m[["zone_remplaces_vide"]]
        else paste0(m[["zone_remplaces_1"]], ecrit("age_min_remplacee", i), m[["zone_a"]],
                    ecrit("age_max_remplacee", i), m[["zone_remplaces_2"]])
      extrapoles <- if (na("age_min_extrapolee", i)) m[["zone_extrapoles_vide"]]
        else paste0(m[["zone_extrapoles_1"]], ecrit("age_min_extrapolee", i), m[["zone_a"]],
                    ecrit("age_max_extrapolee", i), m[["zone_extrapoles_2"]])
      debut_zone <- if (par_sexe) m[["zone_1_par_sexe"]] else m[["zone_1"]]
      debut_hyp <- if (par_sexe) m[["hypothese_1_par_sexe"]] else m[["hypothese_1"]]
      if (par_sexe) libelle <- paste0(libelle, m[["par_sexe_fin"]])
      c(zone_fermee = paste0(debut_zone, libelle, m[["zone_2"]], ecrit("age_raccordement", i), m[["zone_a"]],
                             ecrit("age_fin_table", i), m[["zone_3"]], ecrit("methode", i), m[["zone_4"]], remplaces,
                             m[["zone_4"]], extrapoles, m[["zone_4"]], m[["zone_fin_1"]], ecrit("age_fin_table", i),
                             m[["zone_fin_2"]]),
        hypothese_zone_fermee = paste0(debut_hyp, libelle, m[["hypothese_2"]], " ", ecrit("methode", i),
                                       m[["hypothese_3"]], ecrit("age_fin_table", i), m[["hypothese_4"]]))
    }))
  }
  # Zone fermée sous un usage best estimate (#541 ; ADR 0020, point 11.3 ;
  # B8 (a), M965) : mention fixe, choisie par lecture du drapeau de la fiche,
  # après les mentions de zone fermée (phrase neutre comprise) et avant
  # table_apres_marge.
  drapeau_be <- lire_chemin(x, c("fiche", "validite_usage", "mention_best_estimate_zone_fermee"))$valeur
  # Table du moment (#628) : code de transition déjà contrôlé (etat_de_rapport()).
  arrivee <- .subset2(TRANSITIONS, "arrivee")[match(lire_chemin(x, c("fiche", "transition_code"))$valeur,
                                                    .subset2(TRANSITIONS, "code"))]
  # Table après marge (#530 ; ADR 0024, point 10.2) : mention fixe, choisie
  # par lecture de table/marge (non NULL), après les mentions de zone fermée.
  # Intervalles de l'étape incertitude (#644) : variante de la mention best
  # estimate, sous la même clé, et mention table_incertitude. Sous la marge par
  # quantile (#531), variantes de zone_fermee_best_estimate, table_apres_marge et
  # table_du_moment (mention_marge()).
  rendus <- intervalles_incertitude(x)
  c(mentions,
    if (isTRUE(drapeau_be))
      c(zone_fermee_best_estimate = if (rendus && !marge_quantile_lue(x)) m[["zone_fermee_best_estimate_incertitude"]]
                                    else mention_marge(x, m, "zone_fermee_best_estimate")),
    if (!is.null(lire_champ(tb, "marge"))) c(table_apres_marge = mention_marge(x, m, "table_apres_marge")),
    if (rendus) c(table_incertitude = m[["table_incertitude"]]),
    if (!is.null(po <- lire_champ(tb, "ponderation")))
      c(table_ponderee = paste0(m[["table_ponderee_1"]],
                                texte_valeurs(lire_champ(po, "nature"), "table/ponderation/nature")$texte,
                                m[["table_ponderee_2"]], lire_champ(po, "date_mesure"), m[["table_ponderee_3"]],
                                lire_champ(po, "reassurance"), m[["table_ponderee_4"]]),
        table_ponderee_certification = m[["table_ponderee_certification"]]),
    if (identical(arrivee, "deces")) c(table_du_moment = mention_marge(x, m, "table_du_moment")))
}

# Corps de la section table_finale (#430 ; ADR 0020, points 11.2 et 11.3) :
# table NULL : mention table_finale_absente ; sinon, les mentions de
# mentions_table_finale() (ADR 0025, point 2.5), une par paragraphe, puis les
# racines. La mention des comparaisons « non produites » est retirée par #524
# (ADR 0023, point 8.2) : la section etape_comparaison les restitue ou dit
# « non demandée par le plan ». Textes échappés par paragraphe() ; aucun calcul.
corps_table_finale <- function(x, racines, m) {
  tb <- lire_champ(x, "table")
  if (is.null(tb)) return(paragraphe(m[["table_finale_absente"]]))
  c(vapply(mentions_table_finale(x, m), paragraphe, "", USE.NAMES = FALSE), lignes_racines(x, racines, m))
}

# Relation de l'étape validation lue dans l'objet : la chaîne si elle est
# unique et non manquante, "" sinon (valeur sans mentions : erreur de
# programmation des switch qui la lisent).
relation_lue <- function(r) if (is.character(r) && length(r) == 1L && !is.na(r)) r else ""

# Titre de la section k pour l'objet x : celui de SECTIONS_RAPPORT, sauf la
# section etape_homogeneite, dont le titre est la mention titre_homogeneite
# de `m` (#479 : vocabulaire selon l'état de départ), et la section
# etape_validation d'un objet qui porte l'étape, dont le titre suit la
# relation (#167 ; critère d'actuary du 07/11/2026 : trois valeurs, erreur de
# programmation par défaut), et la section etape_positionnement d'un objet
# dont la méthode lue est brass (#588 : titre titre_positionnement_brass) ou
# glm_reference (#589 : titre titre_positionnement_glm_reference), et la section
# etape_marge d'un objet à marge par quantile (#531 : titre_marge_quantile).
titre_section <- function(x, k, m) {
  t <- .subset2(SECTIONS_RAPPORT, "titre")[k]
  if (identical(.subset2(SECTIONS_RAPPORT, "section")[k], "etape_homogeneite")) return(m[["titre_homogeneite"]])
  if (identical(.subset2(SECTIONS_RAPPORT, "section")[k], "etape_marge") && marge_quantile_lue(x))
    return(m[["titre_marge_quantile"]])
  if (identical(.subset2(SECTIONS_RAPPORT, "section")[k], "etape_positionnement") &&
      "positionnement" %in% attr(lire_champ(x, "etapes"), "names", exact = TRUE)) {
    mp <- lire_chemin(x, c("etapes", "positionnement", "parametres", "methode"))$valeur
    if (identical(mp, "brass")) return(m[["titre_positionnement_brass"]])
    if (identical(mp, "glm_reference")) return(m[["titre_positionnement_glm_reference"]])
  }
  if (!identical(.subset2(SECTIONS_RAPPORT, "section")[k], "etape_validation") ||
      !("validation" %in% attr(lire_champ(x, "etapes"), "names", exact = TRUE)))
    return(t)
  switch(relation_lue(lire_chemin(x, c("etapes", "validation", "parametres", "relation_table"))$valeur),
         independante = t, ajustee_hors_outil = m[["titre_validation_ajustee"]],
         positionnee = m[["titre_validation_positionnee"]],
         lissee = m[["titre_validation_lissee"]],
         stop("titre_section() : relation de l'étape validation sans titre (erreur de programmation).", call. = FALSE))
}

# Document HTML des deux rapports figés, en octets UTF-8, LF seul, LF final, sans BOM :
# en-tête, sommaire, une section par élément. `titre`, `ids`, `titres` : titre du
# document, ancres et titres des sections ; `corps` : liste des lignes HTML de chaque
# section.
document_html <- function(titre, ids, titres, corps) {
  titre <- echapper_html(titre)
  titres <- echapper_html(titres)
  sections <- lapply(seq_along(ids), function(k)
    c(paste0("<section id=\"", ids[k], "\">"), paste0("<h2>", titres[k], "</h2>"), corps[[k]], "</section>"))
  lignes <- c("<!DOCTYPE html>", "<html lang=\"fr\">", "<head>", "<meta charset=\"utf-8\">",
              paste0("<title>", titre, "</title>"), STYLE_RAPPORT, "</head>", "<body>",
              paste0("<h1>", titre, "</h1>"),
              "<nav><ol>", paste0("<li><a href=\"#", ids, "\">", titres, "</a></li>"), "</ol></nav>",
              unlist(sections, use.names = FALSE),
              "</body>", "</html>")
  charToRaw(enc2utf8(paste0(lignes, "\n", collapse = "")))
}

# Rapport figé de l'objet x : un objet de classe exacte `suivi` a son document
# (rapport_suivi(), section suivante ; ADR 0029, point 11) ; tout autre suit le
# chemin de la construction, dont le contrôle refuse une autre classe.
#
# Rapport figé de l'objet `construction` x (ADR 0012, point 2) : contrôles
# (controler_rapport()), puis octets UTF-8 du document HTML, LF seul, LF final,
# sans BOM. Aucune option : le rapport a une forme. L'appelant écrit le fichier
# (writeBin(ecrire_rapport(x), "rapport.html")). Mentions : élément de
# MENTIONS_RAPPORT_PAR_ETAT_DE de l'état de départ de la transition de x
# (etat_de_rapport() ; #479), choisi une fois et passé à chaque rendu.
ecrire_rapport <- function(x) {
  if (identical(class(x), "suivi")) return(rapport_suivi(x))
  # Un suivi d'une autre classe exacte, ou un rejeu de suivi, n'est pas une
  # construction manquée : refus qui nomme les deux classes admises.
  if (a_classe(x, "suivi") || (a_classe(x, "rejeu") && "suivi" %in% attr(x, "names", exact = TRUE)))
    refuser("rapport", "rapport_objet_invalide",
            formuler(paste("Rapport figé : objet de classe « %s » au lieu de « construction » ou « suivi » (objet rendu par",
                           "construire_table() ou suivre_experience(), ou élément construction ou suivi du résultat de",
                           "rejouer_fiche())."), paste(neutraliser_citation(class(x)), collapse = "/")),
            list(lu = class(x), attendu = c("construction", "suivi")))
  controler_rapport(x)
  m <- selon_etat_de(MENTIONS_RAPPORT_PAR_ETAT_DE, etat_de_rapport(x))
  ids <- .subset2(SECTIONS_RAPPORT, "section")
  document_html(m[["titre_document"]], ids, vapply(seq_along(ids), function(k) titre_section(x, k, m), ""),
                lapply(seq_along(ids), function(k) corps_section(x, k, m)))
}

# --- Rapport figé du suivi d'expérience (ADR 0029, point 11 et seconde annotation, (aa) à (ag) ; #661) ---
#
# Document d'un objet `suivi`, rendu par ecrire_rapport() : mêmes règles que la
# section « Rapport figé » (aucun calcul, aucune horloge, écrivain unique, mêmes
# primitives lignes_racines() et table_colonnes()). Chaque mention est un texte fixe
# choisi par lecture de l'objet ; aucune ne cite une valeur, sauf deux morceaux qui
# encadrent une déclaration (selection_*) ou l'empreinte du code (lecture_7_*).

# Sections du document, dans l'ordre : identifiant (ancre), titre, racines (chemins
# dans l'objet). Les résultats (comparaison, non_compares, tests) suivent les
# déclarations, nécessaires à leur lecture (M1327). Chaque élément de l'objet hors
# execution est couvert par une racine (controler_rapport(), contrôle 4).
SECTIONS_RAPPORT_SUIVI <- data.frame(
  section = c("portee", "lecture", "table_suivie", "declarations", "comparaison", "non_compares", "tests",
              "donnees_recues", "plan", "fiche_hypotheses", "etape_donnees", "etape_exposition", "avertissements",
              "parametres_suivi", "structure", "cellules", "limites", "identification", "rejeu"),
  titre = texte_moteur(c(
    "Portée du document",
    "Lecture du document",
    "Table suivie",
    "Déclarations et recouvrement",
    "Décès observés et décès attendus : total, années, sous-groupes et intervalles",
    "Cellules non comparées et lignes exclues",
    "Tests sur le cumul des années et table par âge",
    "Rôles, provenance, recette et unité d'observation",
    "Plan de suivi (plan canonique), transition, fin effective de la période et graine",
    "Paramètres retenus et hypothèses consignés dans la fiche",
    "Étape donnees : exclusions, unité d'observation et relevés",
    "Étape exposition : convention d'âge, exposition et événements par cellule",
    "Avertissements",
    "Paramètres du suivi et statuts des grandeurs",
    "Structure du portefeuille suivi",
    "Cellules : exposition, décès, taux de la table et décès attendus",
    "Limites : ce que ce document ne dit pas",
    "Identification : empreintes, versions et plateforme",
    "Rejeu")),
  racines = I(list(
    character(0),
    character(0),
    c("fiche/tables_reference", "fiche/construction_suivie"),
    "fiche/declarations",
    c("suivi/resultat/lignes", "suivi/resultat/intervalles"),
    c("suivi/resultat/non_compares", "suivi/resultat/lignes_exclues", "suivi/diagnostics/identite"),
    c("suivi/resultat/tests", "suivi/resultat/ages", "suivi/diagnostics/tirages"),
    c("fiche/roles", "fiche/provenance", "fiche/provenance_mention", "fiche/recette", "fiche/unite_observation",
      "fiche/avertissement_unite"),
    c("fiche/plan", "fiche/transition_code", "fiche/fin_effective", "fiche/graine", "fiche/graine_mention",
      "fiche/generateur"),
    c("fiche/convention", "fiche/unite_exposition", "fiche/par_annee", "fiche/exclusions", "fiche/nombre_lignes_exclues",
      "fiche/hypothese_censure", "fiche/hypotheses_recette", "fiche/avertissements"),
    "etapes/donnees",
    "etapes/exposition",
    "avertissements",
    "suivi/parametres",
    "suivi/resultat/structure",
    "suivi/resultat/cellules",
    character(0),
    c("fiche/version_fiche_suivi", "fiche/empreintes", "fiche/versions", "fiche/plateforme"),
    character(0))),
  stringsAsFactors = FALSE)

# Table citée en structure seule (ADR 0012, point 2.7), en plus de
# CHEMINS_STRUCTURE_SEULE, sous une table de génération : son volume croît avec la grille
# (segments, années de naissance, âges, années), non avec la base.
CHEMIN_STRUCTURE_GENERATION <- "etapes/exposition/resultat/exposition"

# Textes fixes du document, marqués UTF-8 ; noms ASCII. Rédigés par regulatory et
# actuary (docs/recherche/2026-12-31-suivi-experience-rapport-textes-regulatory.md,
# § 2) : un texte modifié repasse le contrôle des expressions proscrites
# (tests/unitaires/test_rapport_suivi.R).
MENTIONS_RAPPORT_SUIVI <- texte_moteur(c(
  titre_document = "Suivi d'expérience : comparaison d'une table aux décès observés (rapport figé, tablexp)",
  portee = paste(
    "Ce document compare, sur les seules cellules comparées, le nombre de décès observés au nombre de décès",
    "attendus sous la table, à exposition observée. Il ne porte ni sur l'écart entre l'exposition observée et",
    "une exposition prévue, ni sur les montants de prestations, ni sur les provisions, ni sur l'évolution future",
    "de la mortalité. Il répartit l'écart entre des sous-groupes, sans en établir les causes."),
  best_estimate = paste(
    "Meilleure estimation : la comparaison avec les données tirées de l'expérience revient à l'entreprise et à",
    "sa fonction actuarielle (directive 2009/138/CE, art. 48, § 1, d), et 83 ; règlement délégué (UE) 2015/35,",
    "art. 264 et 272 ; orientation 87 de l'EIOPA sur la valorisation des provisions techniques, reprise par la",
    "notice de l'ACPR du 17 décembre 2015, § 161 et 162, p. 36). Ce document leur fournit des éléments de",
    "calcul. Il ne remplace pas l'examen des données de marché et des tendances pertinentes, et ne formule aucune",
    "recommandation."),
  best_estimate_sources = paste(
    "Sources : ACPR, notice « Solvabilité II », Provisions techniques, version du 17/12/2015, section 6, § 161",
    "et 162, p. 36,",
    "https://acpr.banque-france.fr/system/files/import/acpr/media/2020/08/07/9._notice-solvabilite2-provisions-techniques.pdf,",
    "consultée le 31/12/2026, SHA-256 cdc88bcaf29ab2c4b1af3c62dae3082f876a153c4eb5b853574628c6a1fde524 ; EIOPA,",
    "orientations sur la valorisation des provisions techniques, EIOPA-BoS-14/166, version française, orientation",
    "87, § 1.145 et 1.146, p. 31,",
    "https://www.eiopa.europa.eu/document/download/d362668c-e692-4059-b07f-2660d29a3ba9_fr, consultées le",
    "31/12/2026, SHA-256 23db927489d3006ff95a21455c36b112aa3c9e79c2b49c222d682cf98e518a69."),
  certification = paste(
    "Usage déclaré : suivi d'une table certifiée ; l'outil ne vérifie pas cette certification. Les statistiques",
    "à préparer sont celles que le certificateur a définies dans son rapport de certification. L'actuaire chargé",
    "du suivi vérifie les données et leurs sources, les hypothèses, les conditions d'application et de validité",
    "et ces statistiques, puis se prononce sur le maintien ou l'abandon de la certification (Institut des actuaires,",
    "cahier des règles professionnelles, novembre 2004, section 3, 1.4 et 1.5, p. 98 et 99 ; rapport 2015 de la",
    "Commission d'agrément, partie 2, e, p. 17 et 18). Ce document fournit des éléments de calcul ; l'outil ne",
    "dit pas s'ils couvrent les statistiques demandées."),
  certification_sources = paste(
    "Sources : Institut des actuaires, cahier des règles professionnelles, version 1, novembre 2004,",
    "https://www.institutdesactuaires.com/docs/1122740094ReglesProfv1.pdf, consulté le 31/12/2026, SHA-256",
    "f04562d060ecf24fd8dde4ac2a5dbd925311cc21bcb4ebc045d0d5afb83dd7ba ; rapport de la Commission d'agrément 2015,",
    "https://www.institutdesactuaires.com/global/gene/link.php?doc_id=8243&fg=1, consulté le 31/12/2026, SHA-256",
    "8e663a9968a64d68c22d74d135ece9fc06ac94155f9fc2cd6c1e648e310dc395. L'outil ne dit pas si une version",
    "postérieure existe."),
  effet_financier = paste(
    "L'effet financier d'un écart dépend de la garantie : il peut être de sens opposé selon que la prestation",
    "est due au décès ou versée tant que l'assuré est en vie. Le nombre de décès ne suffit pas à l'établir."),
  lecture_1 = paste(
    "Ce document est le rapport figé d'un suivi d'expérience de tablexp : il restitue, sans recalcul, l'objet",
    "rendu par suivre_experience() (E3.5). Aucune valeur n'y est calculée : chaque valeur est lue dans l'objet et",
    "écrite telle quelle, dans l'ordre de l'objet ; chaque tableau cite le chemin de ses valeurs dans l'objet."),
  lecture_2 = paste(
    "Ce rapport ne porte pas la date de sa production ; le suivi est identifié par ses empreintes. Le rapport ne",
    "lit rien dans execution (date, durée, session) : deux suivis identiques hors execution donnent le même",
    "rapport, octet pour octet."),
  lecture_3 = "Conventions d'écriture, identiques à celles de l'en-tête de la fiche de suivi :",
  lecture_5 = paste(
    "Un data.frame est présenté en table de colonnes (une colonne par colonne de l'objet, avec son type ; valeurs",
    "dans l'ordre des lignes de l'objet) ; tout autre élément en table de lignes (chemin, type, longueur,",
    "valeurs), comme le corps de la fiche ; plusieurs valeurs d'une même ligne sont séparées par un retour à la",
    "ligne. Les tables dont le volume croît avec la base sont citées par leur chemin, leur type et leur dimension,",
    "sans leurs valeurs ; les valeurs restent dans l'objet."),
  lecture_6 = paste(
    "Statuts des résultats (E2.20) : résultat exact, résultat asymptotique, approximation numérique, constat de",
    "simulation ; ils ne se confondent pas. « descriptif » désigne une grandeur sans loi supposée. Le statut de",
    "chaque grandeur est donné par le tableau suivi/parametres/statuts et, pour les tests, par la colonne statut de",
    "suivi/resultat/tests."),
  lecture_7_debut = "Écrit par ecrire_rapport() ; empreinte du code de tablexp qui a écrit ce rapport : ",
  lecture_7_fin = ". Elle peut différer de fiche/empreintes/code, empreinte du code qui a produit l'objet.",
  table_construction = paste(
    "Table suivie : table finale de la construction identifiée par fiche/construction_suivie. Avant sa lecture ont",
    "été contrôlés la version de sa fiche, l'empreinte de son résultat, la forme des éléments lus, sa",
    "transition et sa convention d'âge. La version de tablexp et l'empreinte du code de cette construction sont",
    "reportées sans vérification."),
  table_reference = paste(
    "Table suivie reçue en objet table_reference. L'outil ne connaît ni l'état de ses âges (estimés, remplacés",
    "ou extrapolés), ni le nombre de décès de sa construction, ni la structure du portefeuille dont elle vient ;",
    "aucune ligne par état de l'âge n'est donc produite."),
  table_importee = paste(
    "Table de statut importee (fiche/tables_reference) : ses valeurs sont fournies par l'utilisateur, sous sa",
    "responsabilité. L'outil ne la présente pas comme homologuée, même si ses valeurs viennent d'une table",
    "homologuée ou la corrigent. Il ne connaît ni sa convention d'âge, ni son unité d'observation, ni la",
    "transition qu'elle décrit, ni une éventuelle pondération par les montants : si l'un de ces éléments",
    "diffère de ceux du suivi, le rapport peut s'écarter de 1 sans que la mortalité ait changé."),
  table_embarquee = paste(
    "Table de statut embarquee (fiche/tables_reference) : transcription du package, lue sans décalage d'âge. Si",
    "des décalages d'âge sont appliqués à l'emploi (Code des assurances, A132-18, huitième alinéa), les taux",
    "lus ici ne sont pas ceux qui sont employés."),
  # Table embarquée de règle propre table_unique seulement (#663 ; texte de regulatory,
  # 02/01/2027 ; aucun texte réglementaire n'exige ce rappel). En deux morceaux, de part et
  # d'autre du nom de la table, lu dans la fiche et jamais écrit ici (ADR 0023, point 12).
  table_unique_debut = "Table embarquée « ",
  table_unique_fin = paste(
    " » (fiche/tables_reference) : table unique pour tous les assurés, annexée à",
    "l'article A132-18-1 du Code des assurances (arrêté du 18 novembre 2024, JO n° 276 du 22 novembre 2024, texte 17).",
    "Selon cet article, les tarifs des contrats conclus dans les",
    "conditions prévues à l'article L. 911-1 du code de la sécurité sociale peuvent être établis d'après cette table ;",
    "les articles A223-8-1 du code de la mutualité et A932-3-12 du code de la sécurité sociale y renvoient pour les",
    "tarifs des mêmes contrats. Aucun article de cet arrêté n'emploie le mot « homologation » ni ne traite du suivi",
    "d'expérience. L'outil ne vérifie pas que le portefeuille suivi relève de ces contrats."),
  table_synthetique = paste(
    "Table de statut synthetique (fiche/tables_reference) : table simulée, non homologuée, restituée comme telle."),
  table_code_manquant = paste(
    "Empreinte du code de la construction suivie : non calculée, sources introuvables à l'installation."),
  marge_sans_marge = paste(
    "Table suivie sans marge. Sous l'origine construction, l'objet reçu le dit ; sous l'origine reference, c'est la",
    "déclaration de l'utilisateur, que l'outil ne vérifie pas."),
  marge_avec_marge = paste(
    "Table suivie avec marge. Sous l'origine construction, l'objet reçu le dit ; sous l'origine reference, c'est",
    "la déclaration de l'utilisateur, que l'outil ne vérifie pas. Là où la marge est appliquée, 1 n'est pas la",
    "valeur attendue du rapport : un intervalle qui exclut 1 peut venir de la seule marge. Quand la table avant",
    "marge est connue, ses résultats sont à côté, sous le nom avant_marge. L'avertissement suivi_table_avec_marge",
    "cite les tables concernées."),
  marge_non_declare = paste(
    "L'utilisateur n'a pas déclaré si la table suivie porte une marge. Si elle en porte une, 1 n'est pas la valeur",
    "attendue du rapport, le plafond du décompte des intervalles ne vaut pas, et l'hypothèse des tests est fausse",
    "par construction : un intervalle qui exclut 1 ou une petite valeur de p peuvent venir de la seule marge."),
  marge_avant_inconnue = paste(
    "La table avant marge n'est pas donnée : l'outil ne peut pas séparer l'effet de la marge du reste de l'écart."),
  marge_neutre = paste(
    "La construction a une étape marge, neutre pour toutes ses tables (facteur égal à 1) : la table suivie est",
    "lue comme une table sans marge. Les résultats de la table avant marge sont donnés à côté, sous le nom",
    "avant_marge."),
  table_sans_sexe = paste(
    "La table suivie ne distingue pas les sexes. Son rapport global dépend aussi de la répartition du portefeuille",
    "entre sexes, si leur mortalité diffère. Il se lit avant les lignes par sexe, s'il y en a : 1 n'est en général",
    "pas la valeur attendue de leur rapport, et leurs intervalles sont décomptés à part (intervalles_non_comptes)."),
  # Table de génération (suivi/parametres/axe_table), une mention par section où elle
  # change la lecture, et table par sexe (#663 ; textes d'actuary et de regulatory,
  # 02/01/2027).
  table_generation = paste(
    "Table de génération : ses taux dépendent de l'âge et de l'année de naissance. Ils sont lus à l'âge atteint au",
    "dernier anniversaire et à l'année civile de la date de naissance. Si la table n'a pas de valeur pour ce couple,",
    "la cellule n'est pas comparée : aucun taux n'est repris d'un autre âge ou d'une autre année de naissance. Si ces",
    "taux viennent d'une projection, ni les intervalles ni les tests ne mesurent l'incertitude de cette projection."),
  table_par_sexe = paste(
    "Deux tables suivies, une par sexe (suivi/parametres/cle) : chaque sexe est comparé à la table donnée pour lui.",
    "Les lignes qui réunissent les sexes, dont le total, additionnent les décès attendus des deux tables. La marge, le",
    "recouvrement, la période de construction et les dates de certification et d'échéance ne se déclarent qu'une fois,",
    "pour les deux tables ; si elles diffèrent sur l'un de ces points, ce document ne le montre pas, sauf pour la marge",
    "quand la table avant marge est donnée (avertissement suivi_table_avec_marge)."),
  exposition_generation = paste(
    "Table de génération : le suivi ajoute l'année de naissance (generation) aux clés de segmentation de cette étape.",
    "Elle ne figure donc pas dans la segmentation du plan."),
  exposition_generation_structure = paste(
    "Table de génération : l'exposition est découpée par année de naissance, et etapes/exposition/resultat/exposition",
    "peut porter beaucoup de lignes sans exposition ni décès, d'autant plus que la période est longue. Cette table est",
    "donc citée en structure seule (chemin, type et dimension), quelle que soit la taille de la base ; ses valeurs,",
    "dont les colonnes exposition_jours et sorties_concurrentes, restent dans l'objet. L'exposition centrale et les",
    "décès de chaque cellule qui a une exposition ou un décès sont dans suivi/resultat/cellules."),
  structure_seule_generation = "non reproduites (table de génération : voir la mention de cette section)",
  cellules_generation = paste(
    "Table de génération : seules figurent ici les cellules qui ont une exposition ou un décès. Les autres lignes de la",
    "table d'exposition n'ajoutent rien à l'exposition ni aux décès de ce document ; leur nombre n'entre que dans la",
    "dimension de cette table et dans etapes/exposition/diagnostics/cellules."),
  non_compares_generation = paste(
    "Table de génération : une cellule réunit un âge, une année de naissance et, si l'exposition est découpée par",
    "année, une année civile. generation_hors_table : la table n'a de valeur à aucun âge pour cette année de naissance",
    "(et pour ce sexe, si elle les distingue). age_hors_table : elle en a pour cette année de naissance, mais pas à cet",
    "âge. Les cellules sont plus fines que sous une table du moment ; le motif evenement_sans_exposition peut donc y",
    "compter plus de décès. Il naît quand un décès survient le jour même où la personne entre dans une cellule",
    "(anniversaire, premier jour d'observation, 1er janvier si l'exposition est découpée par année) et que la cellule",
    "n'a aucune autre exposition."),
  tests_generation = paste(
    "Table de génération : les tests réunissent, à chaque âge, toutes les années de naissance. Des écarts de sens",
    "opposés entre années de naissance, au même âge, peuvent s'y compenser : ces tests ne les montrent pas. Ni test,",
    "ni intervalle, ni ligne de résultat n'est produit par année de naissance ; les décès observés et attendus de",
    "chaque cellule comparée sont dans suivi/resultat/cellules."),
  ages_generation = paste(
    "Table par âge, sous une table de génération : une ligne réunit toutes les années de naissance observées à cet âge.",
    "Ses décès attendus divisés par son exposition donnent une moyenne, pondérée par l'exposition, des forces de",
    "mortalité de ces années de naissance, et non le taux de l'une d'elles."),
  declarations_reportees = paste(
    "Les déclarations de fiche/declarations sont reportées telles quelles et ne changent aucun calcul ; le",
    "recouvrement et la marge, déclarés dans le bloc suivi du plan, changent ce qui est produit. « non déclaré",
    "» : l'utilisateur n'a rien déclaré, et l'outil n'en déduit rien. Il ne calcule ni durée ni échéance, ne",
    "compare aucune date à celle du jour, et ne dit pas si une certification a encore effet. Sans usage déclaré,",
    "aucune mention propre à un usage n'est affichée ; cela ne dit rien des obligations de l'entreprise."),
  declarations_construction = paste(
    "Deux jeux de dates de certification et d'échéance sont restitués : celles que déclare ce suivi",
    "(fiche/declarations) et celles que déclare la construction (fiche/construction_suivie/validite_usage). S'ils",
    "diffèrent, l'outil ne choisit pas. L'usage déclaré à la construction est celui de la table ; il est",
    "distinct de l'usage du suivi et ne choisit aucune mention."),
  declarations_statistiques = paste(
    "Statistiques demandées (fiche/declarations/statistiques_demandees) : reportées telles que l'utilisateur les a",
    "écrites. L'outil ne les interprète pas et ne signale pas celles qu'il ne produit pas."),
  selection_debut = paste(
    "Un changement de sélection ou de segmentation commerciale ne se voit pas dans ces données. Déclaration de",
    "l'utilisateur : "),
  selection_fin = ".",
  recouvrement_controle_partiel = paste(
    "Recouvrement déclaré « aucun » : selon l'utilisateur, aucun décès du suivi n'a servi à construire la",
    "table ; les mêmes têtes, suivies après la construction, sont admises. L'outil ne vérifie cette déclaration",
    "qu'en partie, en comparant les périodes et les données à celles de la construction. Une nouvelle extraction",
    "du même portefeuille, ou les mêmes lignes présentées autrement, peuvent ne pas être reconnues."),
  recouvrement_non_verifiable = paste(
    "Recouvrement déclaré « aucun » : selon l'utilisateur, aucun décès du suivi n'a servi à construire la",
    "table ; les mêmes têtes, suivies après la construction, sont admises. L'outil ne connaît pas les données",
    "de cette construction et ne peut pas vérifier cette déclaration."),
  recouvrement_chevauchement = paste(
    "Recouvrement déclaré « chevauchement » : selon l'utilisateur, des décès du suivi ont servi à construire",
    "la table. L'écart est alors tiré vers zéro, et la table paraît plus proche des observations qu'elle ne",
    "l'est. L'exposition, les décès, l'écart et le rapport sont donnés, sans intervalle ni test."),
  recouvrement_inconnu = paste(
    "Recouvrement déclaré « inconnu » : l'utilisateur ne sait pas si des décès du suivi ont servi à",
    "construire la table. S'il y en a, l'écart est tiré vers zéro, et la table paraît plus proche des",
    "observations qu'elle ne l'est. L'exposition, les décès, l'écart et le rapport sont donnés, sans intervalle",
    "ni test."),
  recouvrement_periode_construction = paste(
    "La période de construction de la table n'est pas déclarée en entier : son chevauchement avec la période de",
    "suivi n'a pas pu être écarté."),
  recouvrement_agregats_sans_annee = paste(
    "Les agrégats du suivi ne portent ni date ni année : l'outil ne peut pas établir que leurs décès sont ceux",
    "de la période déclarée, ni qu'ils n'ont pas servi à la construction. L'absence de recouvrement repose sur",
    "la déclaration de l'utilisateur."),
  unite_contrat = paste(
    "Unité d'observation : contrat, sans identifiant de tête. Un décès compte une fois par contrat, et les",
    "décès des contrats d'une même tête ne sont pas indépendants. Quand les décès attendus sont nombreux, les",
    "intervalles et le test du X², s'ils sont produits, signalent alors trop souvent un écart. Quand ils sont peu",
    "nombreux, et dans tous les cas pour les tests des signes et des suites, le sens de l'erreur n'est pas établi.",
    "L'effet ne se mesure pas sans identifiant de tête."),
  unite_non_determinee = paste(
    "Unité d'observation non déterminée (agrégats). Si les agrégats comptent des contrats, ce que",
    "l'avertissement dit des intervalles trop étroits et des tests ne vaut que pour les intervalles et le test du",
    "X², quand ils sont produits. Pour les tests des signes et des suites, le sens de l'erreur n'est pas établi."),
  lignes_sens = paste(
    "Lecture du rapport des décès observés aux décès attendus : au-dessous de 1, la table donne plus de décès",
    "que le nombre observé ; au-dessus de 1, elle en donne moins. Ce document ne qualifie pas l'écart. Pour un",
    "groupe que la table ne distingue pas (sexe ou segment), un rapport différent de 1 peut exister dès la",
    "construction, sans changement de la mortalité."),
  lignes_recouvrement_declare = "État recouvrement_declare : aucun intervalle, en raison du recouvrement déclaré.",
  lignes_recouvrement_inconnu = "État recouvrement_inconnu : aucun intervalle, car le recouvrement est inconnu.",
  lignes_aucune_cellule_comparee = paste(
    "État aucune_cellule_comparee : le groupe n'a aucune cellule comparée sous cette table ; ni écart, ni",
    "rapport. Ses décès éventuels sont décomptés dans suivi/resultat/non_compares."),
  lignes_zone_fermee = paste(
    "Lignes de regroupement etat_age : âges estimés, âges remplacés et âges extrapolés à la fermeture de la",
    "table. Les valeurs des âges remplacés et extrapolés reposent sur des hypothèses de construction. La ligne",
    "globale et les tests, s'ils sont produits, les comprennent ; la ligne estimee les laisse de côté."),
  intervalle_table_exacte = paste(
    "Le niveau des intervalles (suivi/parametres/niveau) est un choix de l'utilisateur, non une norme. Un intervalle",
    "qui contient 1 n'établit pas que la mortalité est celle de la table : avec peu de décès, il est large.",
    "L'intervalle, et les tests quand ils sont produits, ne mesurent que l'aléa des décès du suivi. Ils tiennent",
    "la table pour exacte et ne comprennent pas l'incertitude de son estimation. Si la table a été estimée sur un",
    "nombre de décès qui n'est pas très supérieur à celui du suivi, les intervalles excluent 1 plus souvent que",
    "leur niveau ne l'annonce, même à mortalité inchangée, et les tests peuvent donner plus souvent de petites",
    "valeurs de p."),
  plafond_produite = paste(
    "Décompte des intervalles, état produite : si la mortalité est celle de la table dans chaque cellule, le",
    "nombre moyen d'intervalles qui excluent 1 ne dépasse pas le plafond indiqué. Ce plafond porte sur une moyenne",
    ": même dans ce cas, le nombre constaté dans un suivi peut le dépasser."),
  plafond_sans_objet = paste(
    "Décompte des intervalles, état sans_objet : aucun plafond, car la table porte une marge et 1 n'est pas la",
    "valeur attendue de ses rapports."),
  plafond_sans_intervalle = paste(
    "Décompte des intervalles, état sans_intervalle : aucun intervalle n'est compté pour cette table."),
  suivis_repetes = paste(
    "Refaire cette comparaison d'année en année augmente la probabilité d'obtenir, une fois au moins, un",
    "intervalle qui exclut 1 ou une petite valeur de p, même si la mortalité est celle de la table. L'outil",
    "n'applique aucune correction."),
  non_compares_lecture = paste(
    "L'exposition et les décès des cellules non comparées n'entrent dans aucun rapport, pas même dans celui de la",
    "dernière tranche d'âges, qui n'a pas de borne supérieure ; ils sont décomptés ici par table et par motif.",
    "age_hors_table : la table n'a pas de valeur à cet âge. evenement_sans_exposition : décès sans exposition.",
    "taux_table_egal_un : taux de 1 à un âge exposé, aucun nombre attendu fini. evenement_sous_taux_nul : taux",
    "nul, avec décès. taux_table_nul : taux nul, sans décès. Écarter des décès de motif evenement_sans_exposition",
    "ou evenement_sous_taux_nul abaisse le rapport, car aucun décès attendu ne leur répond."),
  non_compares_deux_tables = paste(
    "La table suivie et la table avant marge peuvent ne pas comparer les mêmes cellules. Si une colonne",
    "cellules_autre_table, evenements_autre_table ou exposition_autre_table porte une valeur non nulle, leurs deux",
    "rapports ne portent pas sur les mêmes décès ou la même exposition."),
  lignes_exclues = paste(
    "Les décès déclarés par les lignes exclues (suivi/resultat/lignes_exclues) ne sont pas dans les décès",
    "observés. La colonne lignes_issue_inconnue compte les lignes dont on ne sait pas si elles portent un décès,",
    "ou combien, par exemple un nombre illisible ou trop grand pour être admis ; leurs décès éventuels ne sont",
    "dans aucune des autres colonnes. Exclure des lignes selon leur issue peut déplacer le rapport vers le haut",
    "ou vers le bas. Les décès déclarés après l'extraction manquent aussi, si le délai de déclaration du plan est trop court :",
    "cela abaisse le rapport, surtout pour la dernière année. L'outil ne corrige rien."),
  tests_produite = paste(
    "\u00c9tat produite. Les tests des signes, des suites et du X\u00b2 portent sur la table que nomme",
    "suivi/parametres/table_testee, toutes ann\u00e9es r\u00e9unies ; leurs p viennent d'une simulation de Monte-Carlo sous",
    "l'hypoth\u00e8se test\u00e9e, qui tient l'exposition pour fixe. Le X\u00b2 porte sur des \u00e2ges regroup\u00e9s, et au besoin sur",
    "des modalit\u00e9s enti\u00e8res r\u00e9unies, pour que chaque groupe ait au moins le nombre de d\u00e9c\u00e8s attendus que donne",
    "suivi/parametres/seuil_attendus_regroupement ; si le total ne l'atteint pas, il n'y a qu'un groupe, et le X\u00b2",
    "ne dit rien de plus que le rapport global. Sans ce regroupement, aux \u00e2ges o\u00f9 il ne reste que quelques t\u00eates,",
    "un d\u00e9c\u00e8s interrompt l'exposition et r\u00e9duit le nombre attendu auquel il est compar\u00e9, ce qui rendrait la p trop",
    "souvent petite. M\u00eame ainsi, la p du X\u00b2 n'est qu'approch\u00e9e, un d\u00e9c\u00e8s interrompant toujours l'exposition",
    "(colonne statut). Une grande valeur de p n'\u00e9tablit pas l'hypoth\u00e8se test\u00e9e. Les trois tests portent sur les",
    "m\u00eames d\u00e9c\u00e8s et ne sont pas ind\u00e9pendants. Si chacun est lu au seuil \u03b1, la probabilit\u00e9 qu'un au moins donne une",
    "p inf\u00e9rieure ou \u00e9gale \u00e0 \u03b1 peut d\u00e9passer \u03b1, sans d\u00e9passer 3 \u03b1, sous cette hypoth\u00e8se. Les trois tests r\u00e9agissent",
    "aussi au niveau g\u00e9n\u00e9ral : si le rapport global s'\u00e9loigne nettement de 1, une petite valeur de p ne dit rien de",
    "plus que lui. L'outil ne propose aucun seuil."),
  tests_aucun_residu_non_nul = paste(
    "État aucun_residu_non_nul : dans chaque cellule testée, les décès observés égalent les décès attendus ;",
    "il n'y a aucun signe à tester, ni aucune suite."),
  tests_recouvrement_declare = paste(
    "Tests non produits : le recouvrement déclaré fait que l'hypothèse des tests ne tient plus."),
  tests_recouvrement_inconnu = paste(
    "Tests non produits : des décès du suivi ont pu servir à construire la table, et l'outil ne peut pas dire si",
    "l'hypothèse des tests tient."),
  tests_table_avec_marge = paste(
    "Tests non produits : la table suivie porte une marge et la table avant marge n'est pas donnée. Sous une table",
    "avec marge, l'hypothèse des tests est fausse par construction."),
  tests_aucune_cellule_comparee = paste(
    "Tests non produits : la table avant marge, seule table à tester, n'a aucune cellule comparée. Aucun tirage",
    "n'est fait."),
  tests_table_avant_marge = paste(
    "La table à tester est la table avant marge : sous la table suivie, qui porte une marge, l'hypothèse des tests",
    "est fausse par construction."),
  ages_produite = paste(
    "Table par âge, état produite : les bornes de fluctuation portent sur le nombre de décès observés à chaque",
    "âge, sous l'hypothèse testée. Elles valent âge par âge, non pour tous les âges ensemble."),
  ages_table_non_testee = paste(
    "Table par âge, état table_non_testee : aucun test ne porte sur cette table, et ses bornes de fluctuation ne",
    "sont pas données."),
  structure_produite = paste(
    "État produite : répartition de l'exposition centrale reçue, pour le suivi et pour la construction, cellules",
    "non comparées comprises. Le rapport global est la moyenne des rapports des groupes, pondérée par leurs",
    "décès attendus. Si ces rapports diffèrent, un changement de répartition peut donc le déplacer, même à",
    "mortalité inchangée dans chaque groupe ; l'outil ne mesure pas cet effet. La ligne avant_premiere_tranche, si",
    "elle paraît, porte les âges de la construction inférieurs à la première tranche déclarée."),
  structure_construction_inconnue = paste(
    "État construction_inconnue : la table suivie n'est pas reçue avec sa construction ; seule la structure du",
    "suivi est donnée."),
  structure_exposition_centrale_absente = paste(
    "État exposition_centrale_absente : la construction ne porte pas d'exposition centrale. La comparaison n'est",
    "pas produite, et l'exposition initiale n'est pas employée à sa place."),
  structure_cle_non_commune = paste(
    "État cle_non_commune : la construction ne distingue pas cette clé ; seule la structure du suivi est donnée."),
  jugement = paste(
    "Ce document fournit des éléments de calcul et ne conclut pas. Le maintien ou l'abandon de la certification",
    "d'une table revient à l'actuaire chargé de son suivi. L'appréciation du caractère systématique d'un",
    "écart, l'ajustement d'une hypothèse et le niveau des provisions reviennent à l'entreprise. Ce document ne",
    "tient lieu ni du document annuel de cet actuaire, ni de ceux de l'entreprise et de sa fonction actuarielle."),
  non_produit = paste(
    "Ce document ne donne ni ventilation par durée écoulée depuis l'adhésion, ni rapport en montants, ni",
    "intervalle qui comprenne l'incertitude de la table, ni test de l'évolution du rapport d'une année à l'autre,",
    "ni mesure de l'effet d'un changement de structure, ni correction pour comparaisons répétées."),
  rejeu_1 = "Ligne de rejeu de la fiche de suivi (en-tête de la fiche écrite par ecrire_fiche()) : ",
  rejeu_2 = paste(
    "Rejeu outillé : rejouer_fiche(donnees, fiche, tables_reference, construction), sur la fiche relue par",
    "lire_fiche(), contrôle la fiche, les données et la table suivie, refuse à la première discordance, puis",
    "appelle suivre_experience() une seule fois ; elle rend le suivi et un bilan de rejeu. Une table embarquée est",
    "relue dans le package ; toute autre table se fournit. L'objet construction doit être le même, bit pour bit :",
    "refait sur une autre machine, il peut différer au dernier chiffre, et le rejeu le refuse. Le rapport du suivi",
    "rejoué s'écrit par ecrire_rapport() appliquée à l'élément suivi de ce résultat."),
  rejeu_3 = "Le bilan d'un rejeu n'entre pas dans l'objet : ce rapport ne le porte pas."))
# Textes repris du rapport d'une construction par leur clé
# (MENTIONS_RAPPORT_PAR_ETAT_DE, élément de l'état de départ), liste fermée : les
# autres parlent d'une construction ou d'étapes qu'un suivi n'a pas.
MENTIONS_COMMUNES_SUIVI <- c("racine_absente", "structure_seule", "structure_colonnes", "structure_exclues", "lecture_4",
                             "empreinte_algorithme", "empreinte_donnees", "empreinte_fichier", "empreinte_resultat_code",
                             "plateforme", "integrite", "integrite_hors_1", "integrite_hors_2")
# Seul état d'une liste fermée qui n'a pas de mention (seconde annotation, (ag)).
ETATS_SANS_MENTION_SUIVI <- "lignes_produite"

# Clés des mentions des états présents dans `valeurs`, <prefixe><état>, dans l'ordre
# de la liste fermée `etats`. Valeur hors de la liste, ou état sans texte autre
# qu'ETATS_SANS_MENTION_SUIVI : erreur de programmation, jamais un silence.
cles_etats_suivi <- function(prefixe, valeurs, etats) {
  presents <- etats[etats %in% valeurs]
  cles <- if (length(presents)) setdiff(paste0(prefixe, presents), ETATS_SANS_MENTION_SUIVI)
  if (!is.character(valeurs) || !all(valeurs %in% etats) || !all(cles %in% names(MENTIONS_RAPPORT_SUIVI)))
    stop(paste0("cles_etats_suivi() : état sans mention, préfixe ", prefixe, " (erreur de programmation)."), call. = FALSE)
  cles
}

# Nom, lu dans fiche/tables_reference de l'objet `suivi` x, de la table embarquée de règle
# propre table_unique, suivie ou avant marge ; character(0) s'il n'y en a pas.
nom_table_unique_suivi <- function(x) {
  noms <- vapply(lire_chemin(x, c("fiche", "tables_reference"))$valeur, function(t) {
    nom <- lire_champ(t, "nom")
    regle <- regle_comparaison_table(structure(list(), nom = nom, statut = lire_champ(t, "statut")))
    if (identical(regle, "table_unique")) nom else NA_character_
  }, "")
  unique(unname(noms[!is.na(noms)]))
}

# Clés des mentions du document de l'objet `suivi` x (contrôlé), par section, dans
# l'ordre d'affichage : choix par lecture des paramètres, des drapeaux de
# fiche/declarations et des états, sans rien évaluer d'autre. Un drapeau qui n'est pas
# un logical unique non manquant (absent, par exemple, d'une fiche écrite avant lui)
# est refusé, rapport_objet_invalide, chemin cité : sa mention disparaîtrait sinon
# sans bruit. La condition d'une clé
# est écrite à côté d'elle ; portee, lecture_*, selection_* et rejeu_*, toujours
# affichées, sont placées par corps_section_suivi().
cles_mentions_suivi <- function(x) {
  lire <- function(...) lire_chemin(x, c(...))$valeur
  p <- function(nom) lire("suivi", "parametres", nom)
  drapeau <- function(...) {
    v <- lire(...)
    if (!(forme_exacte(v, "logical") && length(v) == 1L && !is.na(v)))
      refuser("rapport", "rapport_objet_invalide",
              formuler("%s : %s vaut %s au lieu de TRUE ou FALSE : les mentions du rapport qui en dépendent ne sont pas déterminées.",
                       texte_moteur(LIVRABLES_CONTROLE[["rapport_suivi"]][["nom"]]), citer(paste(c(...), collapse = "/")),
                       valeur_message(v)),
              list(chemin = paste(c(...), collapse = "/"), lu = v, attendu = c(TRUE, FALSE)))
    v
  }
  declare <- function(nom) drapeau("fiche", "declarations", nom)
  si <- function(...) { v <- c(...); names(v)[v] }
  etats <- function(table, colonne, prefixe, liste) cles_etats_suivi(prefixe, lire("suivi", "resultat", table, colonne), liste)
  construction <- identical(p("origine"), "construction")
  aucun <- identical(p("recouvrement"), "aucun")
  avec_marge <- identical(p("marge"), "avec_marge")
  avant <- drapeau("suivi", "parametres", "avant_marge_connue")
  generation <- identical(p("axe_table"), "generation")
  code <- lire("fiche", "construction_suivie", "empreintes", "code")
  statuts <- vapply(lire("fiche", "tables_reference"), function(t) lire_champ(t, "statut"), "")
  unite <- lire("fiche", "unite_observation")
  avertie <- !is.na(lire("fiche", "avertissement_unite"))
  best_estimate <- declare("mention_best_estimate")
  certification <- declare("mention_certification")
  list(
    portee = si(best_estimate = best_estimate, best_estimate_sources = best_estimate,
                certification = certification, certification_sources = certification, effet_financier = TRUE),
    table_suivie = c(
      cles_etats_suivi("table_", p("origine"), ORIGINES_TABLE_SUIVIE),
      # Statuts des tables de l'origine « reference » ; aucun sous « construction ».
      if (length(statuts)) cles_etats_suivi("table_", unname(statuts), rev(STATUTS_TABLE)),
      si(table_unique_debut = length(nom_table_unique_suivi(x)) > 0L, table_generation = generation, table_par_sexe = length(p("cle")) == 2L,
         table_code_manquant = construction && is.na(code)),
      cles_etats_suivi("marge_", p("marge"), MARGES_TABLE_SUIVIE),
      si(marge_avant_inconnue = avec_marge && !avant, marge_neutre = identical(p("marge"), "sans_marge") && avant,
         table_sans_sexe = !("sexe" %in% p("cles_appariement")))),
    declarations = c(
      si(declarations_reportees = TRUE, declarations_construction = construction,
         # Lue dans le plan, où un champ vide est de longueur nulle.
         declarations_statistiques = length(lire("fiche", "plan", "declarations", "statistiques_demandees")) > 0L,
         selection_debut = TRUE,
         recouvrement_controle_partiel = aucun && construction, recouvrement_non_verifiable = aucun && !construction),
      if (!aucun) cles_etats_suivi("recouvrement_", p("recouvrement"), RECOUVREMENTS_SUIVI),
      si(recouvrement_periode_construction = declare("mention_periode_construction"),
         recouvrement_agregats_sans_annee = declare("mention_agregats_sans_annee"))),
    donnees_recues = si(unite_contrat = avertie && identical(unite, "contrat"),
                        unite_non_determinee = avertie && identical(unite, "non_determinee")),
    etape_exposition = si(exposition_generation = generation, exposition_generation_structure = generation),
    comparaison = c(
      "lignes_sens", etats("lignes", "etat", "lignes_", ETATS_LIGNES_SUIVI),
      si(lignes_zone_fermee = "etat_age" %in% lire("suivi", "resultat", "lignes", "regroupement"), intervalle_table_exacte = aucun),
      etats("intervalles", "etat_plafond", "plafond_", ETATS_PLAFOND_SUIVI), si(suivis_repetes = aucun)),
    non_compares = si(non_compares_lecture = TRUE, non_compares_generation = generation, non_compares_deux_tables = avant,
                      lignes_exclues = TRUE),
    tests = c(
      etats("tests", "etat", "tests_", ETATS_TESTS_SUIVI),
      # Hypothèse absente (NA) : aucun test n'est produit.
      si(tests_table_avant_marge = identical(p("table_testee"), "avant_marge"),
         tests_generation = generation && !is.na(p("hypothese_nulle"))),
      etats("ages", "etat_fluctuation", "ages_", ETATS_FLUCTUATION_SUIVI), si(ages_generation = generation)),
    structure = etats("structure", "etat_construction", "structure_", ETATS_STRUCTURE_SUIVI),
    cellules = si(cellules_generation = generation),
    limites = c("jugement", "non_produit"))
}

# Corps HTML de la section k de SECTIONS_RAPPORT_SUIVI : mentions, puis tableaux des
# racines. `m` : textes ; `cles` : cles_mentions_suivi(x). Deux textes sont lus dans
# l'objet, non dans `m` : suivi/parametres/definition_attendus et hypothese_nulle ; deux
# mentions en deux morceaux (<clé>_debut, <clé>_fin) entourent une valeur de la fiche.
corps_section_suivi <- function(x, k, m, cles) {
  id <- .subset2(SECTIONS_RAPPORT_SUIVI, "section")[k]
  racines <- .subset2(.subset2(SECTIONS_RAPPORT_SUIVI, "racines"), k)
  if (identical(id, "lecture")) return(corps_lecture(m))
  if (identical(id, "identification")) return(corps_identification(x, racines, m))
  if (identical(id, "rejeu"))
    return(c(paragraphe(m[["rejeu_1"]], TEXTE_REJEU_FICHE_SUIVI), paragraphe(m[["rejeu_2"]]), paragraphe(m[["rejeu_3"]])))
  lu <- function(nom) lire_chemin(x, c("suivi", "parametres", nom))$valeur
  mention <- function(cle)
    if (identical(cle, "selection_debut")) {
      chemin <- "fiche/declarations/changement_selection"
      paragraphe(m[[cle]], texte_valeurs(lire_chemin(x, strsplit(chemin, "/", fixed = TRUE)[[1L]])$valeur, chemin)$texte,
                 m[["selection_fin"]])
    } else if (identical(cle, "table_unique_debut")) {
      paragraphe(m[[cle]], nom_table_unique_suivi(x), m[["table_unique_fin"]])
    } else paragraphe(m[[cle]])
  hypothese <- if (identical(id, "tests")) lu("hypothese_nulle")
  c(if (identical(id, "portee")) c(paragraphe(m[["portee"]]), paragraphe(lu("definition_attendus"))),
    if (!is.null(hypothese) && !is.na(hypothese)) paragraphe(hypothese),
    vapply(cles[[id]], mention, "", USE.NAMES = FALSE),
    lignes_racines(x, racines, m, en_structure = if (identical(lu("axe_table"), "generation"))
      stats::setNames(m[["structure_seule_generation"]], CHEMIN_STRUCTURE_GENERATION)))
}

# Rapport figé de l'objet `suivi` x, appelé par ecrire_rapport() : contrôles
# (controler_rapport(), livrable rapport_suivi), puis document.
rapport_suivi <- function(x) {
  controler_rapport(x, "rapport_suivi", "suivi")
  communes <- selon_etat_de(MENTIONS_RAPPORT_PAR_ETAT_DE, etat_de_rapport(x, "rapport_suivi"))[MENTIONS_COMMUNES_SUIVI]
  m <- c(communes, MENTIONS_RAPPORT_SUIVI)
  cles <- cles_mentions_suivi(x)
  ids <- .subset2(SECTIONS_RAPPORT_SUIVI, "section")
  document_html(m[["titre_document"]], ids, .subset2(SECTIONS_RAPPORT_SUIVI, "titre"),
                lapply(seq_along(ids), function(k) corps_section_suivi(x, k, m, cles)))
}

# --- Export de la table finale (ADR 0025 ; #437) ---
#
# ecrire_table_finale(x) : octets UTF-8 d'un fichier CSV unique et
# autoporteur, l'export de la table finale de l'objet `construction` x
# (E3.5 ; ADR 0025, points 2 à 8, accepté le 16/12/2026, M1011 à M1015).
# Le package rend des octets, l'appelant écrit le fichier (writeBin ; ADR
# 0011, point 8.1) ; LF seul, LF final, sans BOM. Le CSV fait foi ; l'xlsx en
# est une vue écrite hors du package (#571).
#
# Forme (ADR 0025, points 5 et 6) :
#  - en-tête : lignes commençant par « # » ; première ligne « # tablexp
#    export 1 » (PREMIERE_LIGNE_EXPORT) ; puis les lignes de texte
#    « # <clé> : <texte> », sans tabulation (textes_export()), N1 en premier ;
#    puis, en grammaire 1 (texte_objet(), le même écrivain que la fiche),
#    chaque ligne préfixée de « # », l'objet list(fiche, table, export) :
#    champs CHAMPS_FICHE_EXPORT de la fiche, dans l'ordre de
#    ORDRE_CHAMPS_FICHE ; tous les éléments de x$table autres que valeurs,
#    lus par leurs noms, NULL écrit ; export/colonnes, export/types et
#    export/lignes, description du corps (point 5.3.1), non un chemin de
#    l'objet ;
#  - corps : une ligne de noms de colonnes, puis une ligne par ligne de
#    x$table$valeurs, dans l'ordre de l'objet, format long (RFC 4180, virgule,
#    point décimal, LF) ; chaînes entre guillemets, guillemet doublé ; valeurs
#    par l'écrivain unique ecrire_valeurs(·, "texte", ·) (doubles en %.17g) ;
#    NA en champ vide, pour tous les types.
#
# Règles (ADR 0012, points 2.1 à 2.5, étendus par l'annotation du 16/12/2026) :
# contrôle d'intégrité de ecrire_rapport() (controler_rapport(x, "export")),
# puis refus nommés (module rapport) : export_table_absente (x$table NULL),
# export_chaine_vide (chaîne vide dans le corps), export_caractere_de_controle
# (LF ou CR dans une chaîne du corps) ; aucun calcul, chaque valeur est lue
# dans l'objet (x$table et x$fiche seulement, rien sous etapes ni dans
# execution) ; aucun horodatage ; mentions reprises par référence à leur
# constante (MENTIONS_RAPPORT_PAR_ETAT_DE, CONVENTIONS_TEXTE), jamais
# copiées (point 7.1) ; textes propres à l'export dans MENTIONS_EXPORT. Le
# contrôle statique de la section « Rapport figé » (aucun format, sprintf,
# as.character, cat...) couvre cette section, qui la suit.

PREMIERE_LIGNE_EXPORT <- "tablexp export 1"

# Champs de la fiche dans l'en-tête de l'export (ADR 0025, point 5.6 ; F (a),
# M1011) : partition de ORDRE_CHAMPS_FICHE, contrôlée par les tests (un champ
# dans aucune des deux listes, ou dans les deux, fait échouer le test).
# Critère (actuary-approfondi) : un champ n'est renvoyé à la fiche que s'il
# ne décrit ni la table, ni l'identité de la construction, ni ses
# déclarations. Vingt-cinq champs retenus, trois renvoyés ; un champ retenu
# est écrit en entier.
CHAMPS_FICHE_EXPORT <- c(
  "version_fiche", "versions", "plateforme",
  "roles", "provenance", "provenance_mention", "empreintes", "tables_reference", "decalages_age",
  "plan", "validite_usage",
  "transition_code", "fin_effective", "unite_observation", "recette", "convention", "unite_exposition", "par_annee",
  "exclusions", "nombre_lignes_exclues",
  "avertissement_unite", "hypothese_censure",
  "graine", "graine_mention",
  "avertissements")
CHAMPS_FICHE_HORS_EXPORT <- c("hypotheses_recette", "hypotheses_brut", "generateur")

# Chemins que l'empreinte du résultat ne couvre pas, cités par le texte N3 de
# l'export (controle_integrite), dans l'ordre de CHEMINS_HORS_RESULTAT
# (execution en tête) : tous sauf fiche/empreintes/resultat, que N3 nomme
# comme valeur comparée (visa d'actuary-approfondi, C2). Le rapport figé garde
# sa propre composition (integrite_hors_1, integrite_hors_2), inchangée.
CHEMINS_HORS_EXPORT <- setdiff(CHEMINS_HORS_RESULTAT, "fiche/empreintes/resultat")

# Clés des mentions de MENTIONS_RAPPORT_PAR_ETAT_DE (celles de `m`, choisies
# selon l'état de départ) que textes_export() reprend telles quelles dans
# l'en-tête de l'export, après la ligne de contrôle d'intégrité : statut des
# empreintes (algorithme, données, fichier) puis mention de plateforme, dans cet
# ordre. Hors mentions de la table finale (M9 de la spécification
# d'actuary-approfondi du 16/12/2026), qui viennent plus loin ; la clé
# empreinte_resultat_code n'y figure pas.
CLES_EMPREINTES_EXPORT <- c("empreinte_algorithme", "empreinte_donnees", "empreinte_fichier", "plateforme")

# Textes propres à l'export (ADR 0025, point 7.6 ; textes N1 à N6,
# export_doubles et export_corps proposés par actuary-approfondi et repris au
# mot près ; visa sur le diff de #437) : lecture (N1, complété de la phrase
# de B (a), M1013), sans_date (N2), code (N4, début ; suivi de l'empreinte du
# code et de lecture_7_fin, repris par référence), integrite_1 et
# integrite_2 (N3 révisé au visa, C2, de part et d'autre des chemins de
# CHEMINS_HORS_EXPORT), etats (N5, dernière phrase du visa, R-a),
# validite_usage (N6, retouché sous B (a)), doubles (export_doubles), corps
# (export_corps, « la ligne des colonnes » lue export/types et export/lignes,
# point 5.3.1 : ajustement de forme visé), chemins_export (lignes de
# l'en-tête et chemins export/…, point 5.3.1 ; texte du visa, C3) et
# chaines_entete (libellé de la ligne chaînes de CONVENTIONS_TEXTE, reprise
# pour les seules lignes d'en-tête ; visé). Aucun texte ne parle du décès : un seul jeu,
# sans jeux_par_etat_de(). Caractères non ASCII en échappement (incident de
# 977a21a).
MENTIONS_EXPORT <- texte_moteur(c(
  lecture = paste(
    "Export de la table finale d'une construction de tablexp (E3.5). Les valeurs sont lues dans l'objet",
    "rendu par construire_table() \u2014 table finale (table/\u2026) et fiche de construction",
    "(fiche/\u2026) \u2014 et \u00e9crites sans calcul, dans l'ordre de l'objet, sans arrondi de",
    "pr\u00e9sentation : chaque double est \u00e9crit \u00e0 17 chiffres significatifs (convention des",
    "doubles). Les chemins cit\u00e9s (table/\u2026, fiche/\u2026, etapes/\u2026) d\u00e9signent cet",
    "objet. Les \u00e9l\u00e9ments sous etapes/ ne sont pas export\u00e9s, dont le statut des valeurs",
    "\u00e0 l'\u00e9tat estimee auquel renvoie table/sorties : ils sont restitu\u00e9s par le rapport",
    "fig\u00e9 de la m\u00eame construction (m\u00eame fiche/empreintes/resultat), dont les sections sont",
    "cit\u00e9es par leur titre. Les param\u00e8tres d\u00e9clar\u00e9s d'une \u00e9tape figurent aussi",
    "dans cet export, sous fiche/plan/etapes/<\u00e9tape>."),
  sans_date = paste(
    "Cet export ne porte pas de date ; la construction est identifi\u00e9e par ses empreintes",
    "(fiche/empreintes)."),
  code = "\u00c9crit par ecrire_table_finale() ; empreinte du code de tablexp qui a \u00e9crit cet export : ",
  integrite_1 = paste(
    "Contr\u00f4le d'int\u00e9grit\u00e9 : avant l'\u00e9criture de cet export, l'empreinte du",
    "r\u00e9sultat a \u00e9t\u00e9 recalcul\u00e9e sur l'objet et trouv\u00e9e \u00e9gale \u00e0",
    "fiche/empreintes/resultat (exclue du texte empreint\u00e9, puisqu'elle en est l'empreinte). Elle",
    "porte sur l'objet entier, \u00e9tapes comprises, hors des chemins suivants, que ce contr\u00f4le ne",
    "couvre donc pas : "),
  integrite_2 = paste(
    " ; les lignes de cet en-t\u00eate qui les reproduisent sont lues dans l'objet, sans",
    "v\u00e9rification de leur origine, leur forme seule \u00e9tant contr\u00f4l\u00e9e. Elle ne peut pas",
    "\u00eatre recalcul\u00e9e \u00e0 partir du seul export : qui ne d\u00e9tient que ce fichier ne peut",
    "pas \u00e9tablir que son corps est celui de la construction que l'en-t\u00eate identifie. Comme",
    "t\u00e9moin d'identit\u00e9 entre deux constructions, elle ne vaut que sur la m\u00eame machine."),
  etats = paste(
    "\u00c9tats (colonnes etat et etat_construite). etat : estimee, valeur de la table construite par",
    "l'\u00e9tape productrice ; remplacee, \u00e2ge de la plage de la table construite, \u00e0 partir de",
    "l'\u00e2ge de raccordement, qui porte la valeur de la loi de fermeture ; extrapolee, \u00e2ge",
    "au-del\u00e0 de cette plage, en de\u00e7\u00e0 de \u03c9, valeur d'une forme suppos\u00e9e ;",
    "fin_de_table, \u00e2ge \u03c9, o\u00f9 q_\u03c9 = 1 par convention d\u00e9clar\u00e9e de l'outil,",
    "qu'aucun texte ne prescrit. Les \u00e2ges remplacee, extrapolee et fin_de_table forment la zone",
    "ferm\u00e9e (table/zone_fermee). Sous une table unique construite par l'outil par combinaison des",
    "tables finales par sexe, l'\u00e9tat est fin_de_table au plus grand \u03c9, sinon le plus",
    "\u00e9loign\u00e9 de l'observation parmi les sexes qui contribuent \u00e0 l'\u00e2ge (estimee : la",
    "valeur ne d\u00e9pend que de valeurs estimee des tables finales par sexe ; un sexe \u00e0 son propre",
    "\u03c9, en de\u00e7\u00e0 du plus grand, compte comme extrapolee). Sous une marge (table/marge non",
    "NULL), etat dit d'o\u00f9 vient la valeur avant marge. etat_construite : \u00e9tat de l'\u00e2ge",
    "dans la table construite, tel que l'\u00e9tape productrice le restitue \u2014 sous un lissage,",
    "observee (\u00e2ge de poids non nul), interpolee (\u00e2ge sans exposition, valeur interpol\u00e9e",
    "par le lissage) ou qx_arrondi_un (qx ou une borne de son intervalle \u00e9gal \u00e0 1 par arrondi",
    "en double pr\u00e9cision) ; sous un positionnement, produite, taux_table_nul (taux de la table de",
    "r\u00e9f\u00e9rence nul, q = 0), taux_table_egal_un (taux de la table de r\u00e9f\u00e9rence",
    "\u00e9gal \u00e0 1 \u00e0 un \u00e2ge sans exposition, q = 1), qx_arrondi_un ou, sous les m\u00e9thodes",
    "brass et glm_reference, qx_arrondi_zero (qx ou une borne asymptotique \u00e9gal \u00e0 0 en double pr\u00e9cision, de",
    "valeur exacte positive inf\u00e9rieure \u00e0 1e-308) ; vide au-del\u00e0",
    "de la plage de la table construite et sous une table unique construite par l'outil par combinaison,",
    "o\u00f9 l'\u00e9tat du producteur est sans objet."),
  validite_usage = paste(
    "Validit\u00e9 et usage (fiche/validite_usage ; E3.8) : date_certification, echeance_validite et",
    "usage_declare sont d\u00e9clar\u00e9s par l'utilisateur et report\u00e9s tels quels, \u00ab non",
    "d\u00e9clar\u00e9 \u00bb pour un champ vide ; l'outil n'en contr\u00f4le que la forme (dates, liste",
    "ferm\u00e9e des usages) et ne les calcule ni ne les d\u00e9duit. mention_l111_7 et",
    "mention_best_estimate_zone_fermee sont des drapeaux \u00e9valu\u00e9s par l'outil \u00e0 la",
    "construction, par lecture de l'usage d\u00e9clar\u00e9, des cl\u00e9s de la table et de la",
    "pr\u00e9sence d'une zone ferm\u00e9e ; ils commandent des mentions reprises ci-dessous et",
    "port\u00e9es par le rapport fig\u00e9. Une date de certification d\u00e9clar\u00e9e n'atteste aucune",
    "certification : l'outil ne certifie aucune table."),
  doubles = paste(
    "Doubles, en-t\u00eate et corps : 17 chiffres significatifs (forme %.17g de la norme C), arrondis au",
    "plus proche, \u00e9galit\u00e9 vers le chiffre pair, calcul\u00e9s par tablexp sans la",
    "biblioth\u00e8que C, sans arrondi de pr\u00e9sentation (0,95 s'\u00e9crit 0.94999999999999996). Un",
    "lecteur qui rend le double le plus proche de l'\u00e9criture d\u00e9cimale retrouve le double",
    "\u00e9crit ; R ne garantit pas le plus proche : relecture au bit pr\u00e8s par utils::read.csv()",
    "constat\u00e9e sous glibc (R 4.3.3), non mesur\u00e9e sous Windows, non garantie ailleurs."),
  corps = paste(
    "Corps, apr\u00e8s la derni\u00e8re ligne commen\u00e7ant par # : CSV (RFC 4180), s\u00e9parateur",
    "virgule, s\u00e9parateur d\u00e9cimal point, fins de ligne LF ; une ligne de noms de colonnes, puis",
    "une ligne par ligne de table/valeurs, dans l'ordre de l'objet, les tables \u00e9tant",
    "identifi\u00e9es par les colonnes que nomme table/cles. Cha\u00eenes entre guillemets droits,",
    "guillemet int\u00e9rieur doubl\u00e9, sans autre \u00e9chappement ; une cha\u00eene vide n'est",
    "jamais \u00e9crite. Valeur manquante (NA) : champ vide, pour tous les types ; \"NA\" est une",
    "cha\u00eene. Doubles sans guillemets, jetons NaN, Inf, -Inf ; entiers en d\u00e9cimal ; logiques",
    "TRUE, FALSE ; dates AAAA-MM-JJ. Lecture de r\u00e9f\u00e9rence : utils::read.csv(fichier,",
    "comment.char = \"#\", quote = \"\\\"\", na.strings = \"\", colClasses = <types de export/types,",
    "double lu numeric, factor lu character>, check.names = FALSE, encoding = \"UTF-8\", strip.white =",
    "FALSE, fill = FALSE), le nombre de lignes lues compar\u00e9 \u00e0 export/lignes."),
  chemins_export = paste(
    "Lignes de l'en-t\u00eate : la premi\u00e8re (tablexp export 1) donne la version de la forme de",
    "l'export ; une ligne sans tabulation est une ligne de texte, \u00ab # <cl\u00e9> : <texte> \u00bb ;",
    "une ligne qui porte une tabulation est, apr\u00e8s le pr\u00e9fixe \u00ab # \u00bb, une ligne de la",
    "grammaire ci-dessus, sous l'un des chemins fiche/\u2026, table/\u2026 ou export/\u2026. Les chemins",
    "export/\u2026 ne d\u00e9signent pas un \u00e9l\u00e9ment de l'objet rendu par construire_table() :",
    "ils d\u00e9crivent le corps de ce fichier \u2014 export/colonnes, noms des colonnes de",
    "table/valeurs, dans l'ordre ; export/types, type de chacune (double, integer, logical, character,",
    "Date, ou factor, \u00e9crit par ses libell\u00e9s) ; export/lignes, nombre de lignes de valeurs,",
    "ligne des noms de colonnes non comprise."),
  chaines_entete = "cha\u00eenes (lignes d'en-t\u00eate)"))

# Valeurs d'une colonne v du corps (chemin : rôle des refus), en champs CSV :
# type canonique de l'écrivain et un champ par valeur (character). Toute
# valeur passe par l'écrivain unique (ecrire_valeurs(·, "texte", ·)), qui
# contrôle aussi le codage des chaînes (motifs d'octets_chaines()) ; double,
# integer, logical et Date : son écriture, le jeton NA devenant un champ vide
# (seule écriture « NA » de ces types ; NaN, Inf, -Inf gardent leur jeton) ;
# character et factor (libellés) : la chaîne convertie en UTF-8 comme par
# l'écrivain, entre guillemets droits, guillemet intérieur doublé (RFC 4180),
# NA en champ vide ; une chaîne vide est refusée (export_chaine_vide), un LF
# ou un CR aussi (export_caractere_de_controle) : aucune modalité n'est
# réécrite (ADR 0025, point 6.6).
champs_csv <- function(v, chemin) {
  w <- ecrire_valeurs(v, "texte", chemin)
  if (!(w$type %in% c("character", "factor"))) {
    o <- w$octets
    s <- if (length(o)) strsplit(rawToChar(o[-length(o)]), "\n", fixed = TRUE)[[1L]] else character(0)
    s[s == "NA"] <- ""
    return(list(type = w$type, champs = s))
  }
  s <- vers_utf8_locale(if (identical(w$type, "factor")) levels(v)[unclass(v)] else v)
  vide <- which(!is.na(s) & !nzchar(s))
  if (length(vide))
    refuser("rapport", "export_chaine_vide",
            formuler(paste("Export de la table finale : cha\u00eene vide dans %s (ligne %d de table/valeurs) ; le",
                           "lecteur de r\u00e9f\u00e9rence la relirait comme une valeur manquante (NA). L'export ne",
                           "r\u00e9\u00e9crit aucune valeur de l'objet."),
                     neutraliser_citation(chemin), vide[1L]),
            list(chemin = chemin, lignes = vide))
  fin <- which(grepl("\n", s, fixed = TRUE) | grepl("\r", s, fixed = TRUE))
  if (length(fin))
    refuser("rapport", "export_caractere_de_controle",
            formuler(paste("Export de la table finale : fin de ligne (LF ou CR) dans une cha\u00eene de %s (ligne %d de",
                           "table/valeurs) ; elle romprait la r\u00e8gle d'une ligne par enregistrement du corps, et un",
                           "CR n'est pas relu \u00e0 l'identique par le lecteur de r\u00e9f\u00e9rence. L'export ne",
                           "r\u00e9\u00e9crit aucune valeur de l'objet."),
                     neutraliser_citation(chemin), fin[1L]),
            list(chemin = chemin, lignes = fin))
  list(type = w$type, champs = ifelse(is.na(s), "", paste0("\"", gsub("\"", "\"\"", s, fixed = TRUE), "\"")))
}

# Lignes de texte de l'en-tête de l'export de l'objet x (contrôlé, table
# finale non NULL), nommées par leur clé, dans l'ordre (ADR 0025, points 5.3,
# 7 et 7.6 ; B (a), M1013) : N1, N2, N4, N3 ; statut des empreintes
# (CLES_EMPREINTES_EXPORT) ; conventions de CONVENTIONS_TEXTE sauf doubles,
# la ligne chaînes sous le libellé chaines_entete ; export_doubles,
# export_corps, chemins export/… ; N5 ; N6 ; mentions de la table finale
# (mentions_table_finale() : table non fermée ou zone fermée par ligne,
# zone_fermee_best_estimate sous son drapeau, table_apres_marge,
# table_incertitude, table_ponderee et table_ponderee_certification, puis
# table_du_moment) ;
# marge_usage si table/marge n'est pas NULL ; validite_usage_l111_7 si le
# drapeau fiche/validite_usage/mention_l111_7 vaut TRUE ; en fin d'en-tête,
# table_unique_mention_b et table_unique_rappel_b sous la voie B, ou
# table_unique_mention_a sous la voie A, quelle que soit la pondération (#577 ;
# troisième annotation du 16/12/2026, (b)), la voie lue dans le plan
# (fiche/plan/etapes/table_unique) par les prédicats voie_population_regroupee()
# et voie_combinaison() du module fermeture (point 1.2.1 : aucun nom de voie
# écrit ici). Les autres mentions de la voie A (table_unique_par_sexe,
# table_unique_effectif_sans_effet, effet de structure) restent hors de
# l'export. N1 précède toute mention, N6 précède M3 et M7 ; aucune mention
# n'est tronquée. Lectures et choix, aucun calcul.
# `m` : mentions choisies selon l'état de départ (etat_de_rapport()).
textes_export <- function(x, m) {
  e <- MENTIONS_EXPORT
  conventions <- CONVENTIONS_TEXTE[names(CONVENTIONS_TEXTE) != "doubles"]
  libelles <- names(conventions)
  libelles[libelles == "cha\u00eenes"] <- e[["chaines_entete"]]
  names(conventions) <- libelles
  tb <- lire_champ(x, "table")
  drapeau_l111 <- lire_chemin(x, c("fiche", "validite_usage", "mention_l111_7"))$valeur
  etape_tu <- lire_chemin(x, c("fiche", "plan", "etapes", "table_unique"))$valeur
  voie_b <- voie_population_regroupee(etape_tu)
  voie_a <- voie_combinaison(etape_tu)
  c(lecture = e[["lecture"]], sans_date = e[["sans_date"]],
    code = paste0(e[["code"]], texte_valeurs(EMPREINTE_CODE, "EMPREINTE_CODE")$texte, m[["lecture_7_fin"]]),
    controle_integrite = paste0(e[["integrite_1"]],
                               paste(CHEMINS_HORS_EXPORT, collapse = ", "),
                               e[["integrite_2"]]),
    m[CLES_EMPREINTES_EXPORT],
    conventions,
    doubles = e[["doubles"]], corps = e[["corps"]], export = e[["chemins_export"]],
    etats = e[["etats"]], validite_usage = e[["validite_usage"]],
    mentions_table_finale(x, m),
    if (!is.null(lire_champ(tb, "marge"))) c(marge_usage = mention_marge(x, m, "marge_usage")),
    if (isTRUE(drapeau_l111)) c(validite_usage_l111_7 = m[["validite_usage_l111_7"]]),
    if (voie_b) m[c("table_unique_mention_b", "table_unique_rappel_b")],
    if (voie_a) m["table_unique_mention_a"])
}

# Export de la table finale de l'objet `construction` x (ADR 0025) : contrôles
# (controler_rapport(x, "export"), puis table finale présente), puis octets
# UTF-8 du fichier CSV, LF seul, LF final, sans BOM. Aucune option : l'export
# a une forme. L'appelant écrit le fichier
# (writeBin(ecrire_table_finale(x), "table.csv")). Mentions : élément de
# MENTIONS_RAPPORT_PAR_ETAT_DE de l'état de départ de la transition de x, le
# même que celui du rapport figé.
ecrire_table_finale <- function(x) {
  controler_rapport(x, "export")
  tb <- lire_champ(x, "table")
  if (is.null(tb))
    refuser("rapport", "export_table_absente",
            formuler(paste("Export de la table finale : table finale absente (table vaut NULL) : le plan ne contient",
                           "aucune \u00e9tape productrice (lissage ou positionnement) ; rien n'est export\u00e9. Le rapport",
                           "fig\u00e9 de l'objet (ecrire_rapport()) restitue la construction.")),
            list(chemin = "table"))
  m <- selon_etat_de(MENTIONS_RAPPORT_PAR_ETAT_DE, etat_de_rapport(x, "export"))
  # Corps, colonne par colonne (refus éventuels avant toute écriture).
  v <- lire_champ(tb, "valeurs")
  noms <- attr(v, "names", exact = TRUE)
  colonnes <- lapply(seq_along(noms), function(i) champs_csv(.subset2(v, i), joindre_chemin("table/valeurs", noms[i])))
  entetes <- champs_csv(noms, "table/valeurs/@colonnes")$champs
  # Objet de l'en-tête en grammaire 1 : champs retenus de la fiche (ordre de
  # ORDRE_CHAMPS_FICHE), éléments de x$table hors valeurs (ordre de l'objet,
  # NULL compris), description du corps.
  f <- lire_champ(x, "fiche")
  nf <- attr(f, "names", exact = TRUE)
  nt <- attr(tb, "names", exact = TRUE)
  objet <- list(fiche = f[intersect(intersect(ORDRE_CHAMPS_FICHE, CHAMPS_FICHE_EXPORT), nf)],
                table = tb[nt != "valeurs"],
                export = list(colonnes = noms,
                              types = vapply(colonnes, function(k) k$type, ""),
                              lignes = .row_names_info(v, 2L)))
  textes <- textes_export(x, m)
  o <- texte_objet(objet, PREMIERE_LIGNE_EXPORT, textes)
  # Préfixe « # » de la première ligne et des lignes de la grammaire 1 (les
  # lignes de texte le portent déjà) ; aucune ligne ne contient de LF
  # (échappé par l'écrivain).
  lf <- which(o == as.raw(0x0a))
  debut <- c(1L, lf[-length(lf)] + 1L)
  prefixe <- seq_along(lf) == 1L | seq_along(lf) > 1L + length(textes)
  entete <- unlist(lapply(seq_along(lf), function(i) c(if (prefixe[i]) charToRaw("# "), o[debut[i]:lf[i]])),
                   use.names = FALSE)
  lignes <- c(paste(entetes, collapse = ","),
              if (length(colonnes)) do.call(paste, c(lapply(colonnes, function(k) k$champs), sep = ",")))
  c(entete, charToRaw(enc2utf8(paste0(lignes, "\n", collapse = ""))))
}
