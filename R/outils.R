# -----------------------------------------------------------------------------
#  R/outils.R : services transverses sans contenu métier (ADR 0007, point 1.2)
#
#  - GENERATEUR et sous_graine() : exécution sous graine locale, générateur
#    fixé, état de l'appelant restauré (ADR 0007, point 8) ;
#  - refus_tablexp() et refuser() : un refus est une condition R typée, jamais
#    un objet retourné (ADR 0007, point 6.4) ; reformuler_refus() : refus levé
#    par une expression, relevé avec une expression remplacée dans son message ;
#  - avertissements_vides() et avertir() : les avertissements métier sont
#    inscrits dans l'objet, jamais émis par warning() (ADR 0007, point 6.5) ;
#  - denombrement_entier() : rangement en integer d'une somme d'événements
#    formée en double, refus au-delà de .Machine$integer.max (ADR 0009,
#    point 9.6 ; #199) ;
#  - LIMITE_SOMMES_DOUBLE : moitié du plus grand réel en double précision,
#    borne des sommes de termes positifs (ADR 0009, annotation du
#    23/11/2026 ; #353, M579) ;
#  - forme_exacte() : type de base exact, aucun attribut hors de ceux admis
#    (forme canonique des valeurs du plan, #23) ;
#  - liste_aux_noms() et chaine_unique() : les deux contrôles de forme qui s'y
#    appuient, partagés par les modules (#48) ;
#  - noms_complets() : la règle des noms complets, écrite une seule fois et
#    partagée par les modules et l'orchestration (#22, notes de B6) ;
#  - noms_bytes() : positions des noms d'encodage « bytes » d'un objet (#114) ;
#  - a_classe(), classe_bytes() et lire_champ() : lectures de la classe et d'un
#    champ par nom sans dispatch ni traduction, sûres sur une classe ou un nom
#    d'encodage « bytes » (#128) ; lire_chemin() : parcours d'un chemin par
#    lire_champ(), seul assistant de parcours par chemin (#301) ;
#  - texte_moteur() : texte produit par le moteur marqué UTF-8, quelle que
#    soit la locale d'installation ou d'exécution (#50) ;
#  - formuler() : seul point de passage des messages de refus, gabarit
#    marqué avant sprintf() (ADR 0007, annotation du 05/11/2026, (c) ; #127) ;
#  - neutraliser_citation() et citation_a_neutraliser() : règle unique de
#    neutralisation d'une valeur citée dans un message de refus (caractères
#    de contrôle et séparateurs de ligne, encodage ; #94) ;
#  - forme_graine() et date_unique() : prédicats de forme d'une graine et
#    d'une date unique, écrits une seule fois (#113) ;
#  - niveau_admis() : prédicat du domaine du niveau de confiance (0 < niveau
#    <= 1 - .Machine$double.eps), écrit une seule fois pour les six sites de
#    cinq modules (#449, M739) ;
#  - hausse_relative() et seuil_decrement() : règle d'acceptation des pas des
#    algorithmes itératifs à demi-pas (hausse relative signée d'une déviance,
#    seuil du décrément de Newton), comparaisons numériques sans contenu
#    métier, écrites une seule fois (#597, P1 ; avis de forme (0'') de B66,
#    H5, Q5), employées aussi par lisser_poisson() (#591) ;
#    decrement_sous_seuil() : prédicat « décrément de Newton fini et au plus
#    le seuil », lu aux sites d'arrêt et d'épuisement des demi-pas des deux
#    solveurs (#603 ; avis de forme (0'') de B67, F1 (a), M1116) ;
#  - valeurs_entieres_double() : forme des paramètres à valeur entière en
#    double (déplacée depuis le module positionnement, ADR 0017, point 10.1 ;
#    corps inchangé) ;
#  - vers_utf8_locale() : conversion des chaînes en UTF-8 selon la locale de
#    la session, partagée par l'empreinte des données et l'ordre des segments
#    (ADR 0007, point 9.3, annotation du 05/11/2026, (g) ; #113, #106) ;
#  - etat_chaines() : règle des chaînes de l'écrivain de la fiche, sans refus,
#    partagée par l'écrivain (module rapport) et table_reference() (module
#    donnees ; ADR 0015, annotation du 22/12/2026 ; #417).
#
#  Ce fichier n'appelle aucun module (graphe d'appels, ADR 0007, point 2.1 ;
#  contrôlé par tests/controles/graphe_modules.R).
# -----------------------------------------------------------------------------

# Générateur fixé : valeurs par défaut de R 4.3.3 (ADR 0007, point 8.1).
# Tout changement change tout résultat simulé : visa (ADR 0007, Conséquences).
GENERATEUR <- c(kind = "Mersenne-Twister", normal.kind = "Inversion",
                sample.kind = "Rejection")

# Motif d'un code de refus : code court stable, minuscules ASCII et soulignés.
MOTIF_CODE_REFUS <- "^[a-z][a-z0-9_]*$"

# Borne d'une somme de termes positifs (#353, M579 ; ADR 0009, annotation du
# 23/11/2026) : moitié de .Machine$double.xmax. Si une somme calculée de k
# termes positifs (k < 2^51) est au plus cette borne, toute somme partielle
# de ces termes, calculée dans n'importe quel ordre, en double (rowsum(),
# accumulation séquentielle) ou en long double (sum()), reste finie
# (analyse d'erreur de la sommation récursive ; spécification
# d'actuary-approfondi de #353, § 3). Constante de plateforme, sans contenu
# métier : lue par les modules qui gardent un total.
LIMITE_SOMMES_DOUBLE <- .Machine$double.xmax / 2

# Construit la condition de refus (classe c("refus_tablexp", "error",
# "condition")) sans la lever. module : module qui refuse ; motif : code court
# stable ; message : phrase qui dit ce qui manque (E5.5) ; details : liste
# (rôle, colonne, étape, paramètre, décompte, premiers numéros de ligne).
# Un argument mal formé est une erreur de programmation du package : stop().
refus_tablexp <- function(module, motif, message, details = list()) {
  if (!chaine_unique(module))
    stop("refus_tablexp() : 'module' doit être une chaîne non vide.", call. = FALSE)
  if (!chaine_unique(motif) || !grepl(MOTIF_CODE_REFUS, motif))
    stop("refus_tablexp() : 'motif' doit être un code court (minuscules, chiffres, '_').",
         call. = FALSE)
  if (!chaine_unique(message))
    stop("refus_tablexp() : 'message' doit être une chaîne non vide.", call. = FALSE)
  if (!is.list(details))
    stop("refus_tablexp() : 'details' doit être une liste.", call. = FALSE)
  structure(
    class = c("refus_tablexp", "error", "condition"),
    list(message = message, call = NULL, module = module, motif = motif,
         details = details)
  )
}

# Lève le refus (ne retourne jamais).
refuser <- function(module, motif, message, details = list()) {
  stop(refus_tablexp(module, motif, message, details))
}

# Évalue `expr` ; un refus levé est relevé, l'expression `ancien` remplacée par
# `nouveau` dans son message ; classe, module, motif et details gardés. Toute
# autre condition passe sans changement. `ancien` et `nouveau` : constantes du
# moteur. Limite : une valeur citée qui contient `ancien` est réécrite dans le
# message ; elle reste exacte dans les details.
reformuler_refus <- function(expr, ancien, nouveau) {
  tryCatch(expr, refus_tablexp = function(r) {
    r$message <- gsub(texte_moteur(ancien), texte_moteur(nouveau), r$message, fixed = TRUE)
    stop(r)
  })
}

# Forme exacte d'une valeur reçue (#23) : TRUE si son type de base (typeof)
# est pris dans `types` et si elle ne porte aucun attribut hors des noms
# d'attributs `attributs` (aucun par défaut : ni names, ni dim, ni classe, ni
# attribut quelconque). Un attribut admis n'est pas requis, et sa valeur n'est
# pas contrôlée : c'est l'affaire de l'appelant, qui refuse aussi sous son
# propre motif. Rend TRUE ou FALSE, jamais NA.
forme_exacte <- function(x, types, attributs = character(0)) {
  typeof(x) %in% types && all(names(attributes(x)) %in% attributs)
}

# Liste nue aux noms exactement `noms` (#48) : forme_exacte() de type list, seul
# attribut names (ni data.frame, ni classe), autant d'éléments que de noms, et
# mêmes noms, sans NA ni doublon, comparés sans tri. Pas de sort() : le tri
# radix lève « Character encoding must be UTF-8, Latin-1 or bytes » sur un nom
# non ASCII d'encodage `unknown` ou aux octets invalides, selon sa position
# (#100). Précondition : noms attendus ASCII (tous les appelants) ; la
# comparaison ne dépend alors pas de la locale et ne lève pas, quel que soit
# l'encodage d'un nom reçu (natif, octets invalides, bytes : FALSE). Avec des
# noms attendus non ASCII, setequal() passe par match(), qui traduit les
# encodages : le résultat peut dépendre de la locale, et un nom marqué `bytes`
# lève sous C.UTF-8 (mesuré par l'audit). La longueur est contrôlée à part ;
# avec NA et doublons écartés, setequal() donne l'égalité des ensembles de
# noms. as.character() : une liste sans noms (names(x) NULL) donne
# character(0), que setequal() refuse (FALSE) si des noms sont attendus. Les
# éléments se lisent par [[ ]] (jamais $, qui apparie les noms partiels). Rend
# TRUE ou FALSE ; le contenu des éléments est l'affaire de l'appelant.
liste_aux_noms <- function(x, noms) {
  forme_exacte(x, "list", "names") && length(x) == length(noms) && {
    n <- as.character(names(x))
    !anyNA(n) && !anyDuplicated(n) && setequal(n, noms)
  }
}

# Chaîne unique (#48) : forme exacte character (aucun attribut, names compris),
# longueur 1, ni NA ni vide. Rend TRUE ou FALSE, jamais NA.
chaine_unique <- function(v) {
  forme_exacte(v, "character") && length(v) == 1L && !is.na(v) && nzchar(v)
}

# Noms complets (#60, #62 ; #22, notes de B6) : présents (non NULL), sans NA et
# non vides. Prédicat sur les noms seuls, `names(x)` : la forme de l'objet, les
# doublons et la liste vide sans noms sont l'affaire de l'appelant. Rend TRUE ou
# FALSE, jamais NA.
noms_complets <- function(noms) !is.null(noms) && !anyNA(noms) && all(nzchar(noms))

# Forme d'une graine (#43, #113) : forme_exacte() integer ou double (ni names,
# ni dim, ni classe), longueur 1, ni NA, finie, entière, de valeur absolue au
# plus .Machine$integer.max. Règle de sous_graine(), partagée avec le contrôle
# de la graine des défauts du simulateur. Rend TRUE ou FALSE, jamais NA.
forme_graine <- function(g) forme_exacte(g, c("double", "integer")) && length(g) == 1L && !is.na(g) &&
  is.finite(g) && g == trunc(g) && abs(g) <= .Machine$integer.max

# Date unique (#58, #113) : stockage double ou integer, seul attribut la classe
# "Date" exacte (ni noms, ni autre attribut), longueur 1, finie, en jours
# entiers. Partagée par les bornes de la période d'observation (donnees,
# simulation) et les dates du portefeuille simulé. Rend TRUE ou FALSE, jamais NA.
date_unique <- function(x) forme_exacte(x, c("double", "integer"), "class") &&
  identical(class(x), "Date") && length(x) == 1L && !is.na(x) &&
  is.finite(unclass(x)) && unclass(x) == trunc(unclass(x))

# Domaine du niveau de confiance (#449, M739 ; avis de forme F449) : double nu
# (forme_exacte()), longueur 1, fini, 0 < niveau <= 1 - .Machine$double.eps
# (1 - 2^-52). Au-delà (le seul double nouvellement refusé est 1 - 2^-53),
# (1 + niveau) / 2 et 1 - alpha / 2 s'arrondissent à 1 en double : une borne
# calculée par qnorm(), qgamma() ou qbeta() ne serait plus celle du niveau
# déclaré (Inf, ou une valeur finie fausse). Critère exact sur binary64 ;
# constante de plateforme, sans contenu métier. Rend TRUE ou FALSE, jamais NA.
niveau_admis <- function(niveau) forme_exacte(niveau, "double") && length(niveau) == 1L &&
  is.finite(niveau) && niveau > 0 && niveau <= 1 - .Machine$double.eps

# Règle d'acceptation des pas commune aux algorithmes itératifs à demi-pas
# (#597, P1 ; avis de forme (0'') de B66, H5, Q5 ; décision du mainteneur
# du 18/12/2026, M1087), employée aussi par lisser_poisson() (#591).
# Comparaisons numériques sans contenu métier ; le seuil epsilon est propre à
# chaque solveur et passé par l'appelant.
# hausse_relative() : hausse relative signée (nouvelle - ancienne) /
# (|nouvelle| + 0,1) d'une déviance (forme du critère d'arrêt de
# glm.control, stats) ; un pas dont la déviance n'est pas finie ou dont la
# hausse relative est au moins epsilon est divisé par deux ; sa valeur
# absolue est la variation relative du critère d'arrêt.
hausse_relative <- function(nouvelle, ancienne) (nouvelle - ancienne) / (abs(nouvelle) + 0.1)

# seuil_decrement() : seuil du décrément de Newton d' H d d'un pas complet
# (règle d'épuisement des demi-pas et règle d'arrêt, #603),
# epsilon (|deviance| + 0,1) + .Machine$double.eps total, total étant la
# somme des événements (diminution de la déviance non résoluble en double
# précision : convergence numérique).
seuil_decrement <- function(epsilon, deviance, total)
  epsilon * (abs(deviance) + 0.1) + .Machine$double.eps * total

# decrement_sous_seuil() : décrément de Newton fini et au plus le seuil
# (seuil_decrement()) ; TRUE ou FALSE, jamais NA sous un seuil fini (NA,
# NaN et +-Inf donnent FALSE ; l'égalité au seuil donne TRUE). Prédicat de
# l'arrêt (après tout pas accepté, complet ou raccourci) et de l'épuisement
# des demi-pas des algorithmes itératifs (#603 ; F1 (a), M1116) ; la
# première condition d'arrêt, propre à chaque solveur, reste à son site
# (M1110).
decrement_sous_seuil <- function(decrement, seuil) is.finite(decrement) && decrement <= seuil

# Entier unique de type double, fini, à valeur entière (paramètres à valeur
# entière, M246, M257 : un integer est refusé sous le motif du paramètre).
# Forme pure, comme forme_exacte() (ADR 0017, point 10.1).
valeurs_entieres_double <- function(v) forme_exacte(v, "double") && !anyNA(v) && all(is.finite(v)) && all(v == trunc(v))

# Chaînes x (character) converties en UTF-8 selon la locale de la session
# (ADR 0007, point 9.3 ; annotation du 05/11/2026, (g) ; #113) : sous une
# locale UTF-8 ou latin-1 (l10n_info()), enc2utf8() sur tout ; sinon (locale
# C), sur les seules chaînes marquées latin-1, les autres gardant leurs octets
# (enc2utf8() échapperait une chaîne non ASCII `unknown` en « <c3><a9> »).
# Aucun refus : octets_chaines() (rapport) refuse ce que l'empreinte n'admet
# pas, sur l'état que rend etat_chaines() ; l'ordre des segments (exposition)
# range sans refuser. Rend un character de même longueur, NA conservés.
vers_utf8_locale <- function(x) {
  l <- l10n_info()
  if (isTRUE(l[["UTF-8"]]) || isTRUE(l[["Latin-1"]])) return(enc2utf8(x))
  latin1 <- Encoding(x) == "latin1"
  if (any(latin1)) x[latin1] <- enc2utf8(x[latin1])
  x
}

# État des chaînes x (character) au regard de la règle de l'écrivain de la
# fiche (ADR 0007, point 9.3 ; ADR 0015, annotation du 22/12/2026 ; #417).
# Aucun refus : chaque appelant refuse sous son module et ses motifs. Rend
# list(motif, lignes, utf8). Écarts cherchés dans cet ordre, le premier trouvé
# étant rendu : « chaine_codage_bytes » ; « chaine_codage_indetermine » (non
# ASCII sans codage déclaré, locale ni UTF-8 ni latin-1) ;
# « chaine_non_utf8 », après conversion par vers_utf8_locale() (une chaîne
# marquée latin-1 est donc admise), laquelle ne vient qu'après les deux
# premiers. lignes : positions de l'écart ; utf8 : NULL. Sans écart : motif NA,
# lignes integer(0), utf8 les chaînes converties. Les NA passent.
etat_chaines <- function(x) {
  ecart <- function(motif, fautives) list(motif = motif, lignes = which(fautives), utf8 = NULL)
  enc <- Encoding(x)
  if (any(enc == "bytes")) return(ecart("chaine_codage_bytes", enc == "bytes"))
  non_ascii <- !is.na(x) & grepl("[^\001-\177]", x, useBytes = TRUE)
  locale <- l10n_info()
  locale_connue <- isTRUE(locale[["UTF-8"]]) || isTRUE(locale[["Latin-1"]])
  indetermine <- non_ascii & enc == "unknown" & !locale_connue
  if (any(indetermine)) return(ecart("chaine_codage_indetermine", indetermine))
  y <- vers_utf8_locale(x)
  invalide <- !is.na(y) & !validUTF8(y)
  if (any(invalide)) return(ecart("chaine_non_utf8", invalide))
  list(motif = NA_character_, lignes = integer(0), utf8 = y)
}

# Positions des noms d'encodage « bytes » de x (#114) : integer(0) si x n'a pas
# de noms ou aucun de ce codage. Une lecture par nom, x[["champ"]] ou
# x$champ, lève « translating strings with "bytes" encoding is not allowed »
# dès qu'elle rencontre un tel nom placé avant le nom cherché ou à sa place
# (mesuré, #111, #114) : l'appelant qui lit par nom un objet reçu contrôle
# d'abord ses noms, pour refuser sous un motif nommé. Encoding() ne traduit
# rien et ne lève pas. Les noms se lisent par attr(x, "names", exact = TRUE) et
# non par names() : names() est un générique interne qui dispatche sur la
# classe de x, et lève la même erreur sur une classe d'encodage « bytes »
# (rejouer_fiche(data.frame(a = 1), structure(list(a = 1), class = b)), mesuré
# sous C et C.UTF-8) ; attr() ne dispatche pas. Les appelants qui citent ou
# restituent les noms repérés les lisent de même. Rend un integer, jamais NA.
noms_bytes <- function(x) {
  n <- attr(x, "names", exact = TRUE)
  if (is.null(n)) integer(0) else which(Encoding(n) == "bytes")
}

# Lectures sûres sur un objet reçu dont la classe ou un nom est d'encodage
# « bytes » (#128). inherits(), is.factor(), is.data.frame(), names(), length(),
# is.na() et x[["champ"]] dispatchent sur la classe, ou traduisent les noms,
# et lèvent « translating strings with "bytes" encoding is not allowed »
# (mesuré sous C et C.UTF-8, R 4.3.3) ; attr(), match(), %in%, Encoding(),
# unclass() et .subset2() ne le font pas.
#  - a_classe(x, classe) : TRUE si `classe` figure dans la classe de x, lue par
#    attr() ; équivaut à inherits(x, classe) pour une classe posée en attribut
#    (la classe implicite n'est jamais celle d'une classe nommée par les
#    appelants), sans lever sur une classe « bytes ». Rend TRUE ou FALSE ;
#  - classe_bytes(x) : TRUE si un élément de l'attribut `class` de x est
#    d'encodage « bytes » ; l'appelant retire alors la classe par unclass()
#    avant length(), names() ou is.na() ;
#  - lire_champ(x, nom) : élément `nom` de la liste x, trouvé par match() sur
#    les noms lus par attr() puis lu par position (.subset2()), donc sans
#    erreur R sur un nom ou une classe « bytes », quelle que soit sa position ;
#    premier élément de ce nom, NULL s'il est absent (comme x[[nom]]) ;
#  - lire_chemin(x, segments) : élément de x au chemin `segments` (vecteur de
#    noms, de la racine à l'élément), lu segment par segment par lire_champ() ;
#    rend list(present, valeur) : present FALSE (valeur NULL) dès qu'un
#    ancêtre n'est pas une liste (is.list()) ou qu'un segment manque à ses noms,
#    TRUE sinon, valeur NULL comprise (élément présent de valeur NULL). Tout
#    ancêtre qui est une liste est traversé, quelle que soit sa classe, classe
#    d'encodage « bytes » comprise (#301, variante (A), M520) : la décision sur
#    sa forme appartient à l'appelant. Seul assistant de parcours par chemin
#    (#301, N3) ;
#  - longueur_lue(x) : longueur du vecteur sous-jacent de x, lue sans dispatch,
#    length(unclass(x)) (11 champs pour un POSIXlt, qu'aucun appelant ne lit) :
#    une méthode length() de la session sur une classe de x (length.Date,
#    length.data.frame...) n'est pas appelée, et une classe « bytes » ne lève
#    pas (#313). Seul assistant de la lecture sans dispatch : les noms se lisent
#    par attr(x, "names", exact = TRUE), les éléments par .subset2(), les
#    lignes d'un data.frame par .row_names_info(x, 2L), en ligne. Coût mesuré
#    (R 4.3.3, 10^6 valeurs ; Date, facteur, data.frame de quatre colonnes) :
#    moins de 0,01 ms par appel, aucune mémoire ajoutée ; unclass() d'un
#    vecteur atomique classé rend une enveloppe ALTREP (« wrapper ») sans
#    recopier les valeurs, et rend x tel quel s'il n'a pas de classe.
a_classe <- function(x, classe) classe %in% attr(x, "class", exact = TRUE)

classe_bytes <- function(x) {
  cl <- attr(x, "class", exact = TRUE)
  is.character(cl) && any(Encoding(cl) == "bytes")
}

lire_champ <- function(x, nom) {
  k <- match(nom, attr(x, "names", exact = TRUE))
  if (is.na(k)) NULL else .subset2(x, k)
}

lire_chemin <- function(x, segments) {
  v <- x
  for (s in segments) {
    if (!is.list(v) || !(s %in% attr(v, "names", exact = TRUE))) return(list(present = FALSE, valeur = NULL))
    v <- lire_champ(v, s)
  }
  list(present = TRUE, valeur = v)
}

longueur_lue <- function(x) length(unclass(x))

# Accumulateur d'avertissements métier (ADR 0007, points 6.1 et 6.5) :
# data.frame (etape, code, message, nombre), restitué dans l'objet. avertir()
# rend l'accumulateur augmenté d'une ligne ; aucun warning() n'est émis.
# nombre : dénombrement, stocké en integer (#24) ; une valeur non entière, NA,
# infinie, négative, supérieure à .Machine$integer.max ou de longueur
# différente de 1 est une erreur de programmation du package : stop(), sans
# conversion ; de même un code qui n'est pas une chaîne unique de forme exacte
# (chaine_unique() : ni nom, ni attribut, ni NA ; #60).
avertissements_vides <- function() {
  data.frame(etape = character(0), code = character(0), message = character(0),
             nombre = integer(0), stringsAsFactors = FALSE)
}

avertir <- function(acc, etape, code, message, nombre) {
  if (!chaine_unique(code) || !grepl(MOTIF_CODE_REFUS, code))
    stop("avertir() : 'code' doit être un code court (minuscules, chiffres, '_').",
         call. = FALSE)
  if (!is.numeric(nombre) || length(nombre) != 1L || is.na(nombre) ||
      !is.finite(nombre) || nombre != trunc(nombre) ||
      nombre < 0 || nombre > .Machine$integer.max)
    stop("avertir() : 'nombre' doit être un entier unique, fini, positif ou nul.", call. = FALSE)
  rbind(acc, data.frame(etape = etape, code = code, message = texte_moteur(message),
                        nombre = as.integer(nombre), stringsAsFactors = FALSE))
}

# Rangement d'une somme d'événements non pondérés en integer (ADR 0009, point
# 9.6, (ii) à (iv) et (d) ; #199). integer est un type de stockage : la somme
# et les identités se forment en double (exacte sous 2^53), l'appelant ne
# convertit qu'au rangement dans l'objet résultat. x : vecteur double (ou
# integer) à valeurs entières positives ou nulles, NA admis (absence) ; NA
# logique admis aussi (vecteur tout NA). Rend un integer de même longueur,
# NA devenant NA_integer_, sans attribut. Au-delà de .Machine$integer.max :
# refus de l'étape `etape` sous le code générique denombrement_hors_plage,
# détails grandeur, valeur (le plus grand élément) et limite, avant toute
# conversion (as.integer() rendrait NA avec un simple avertissement).
# Valeur non finie (NaN compris : ce n'est pas une absence), négative ou non
# entière, type autre : erreur de programmation (stop()), les données étant
# admises en amont. Aucun warning(). Sans contenu métier : `etape` et
# `grandeur` sont des chaînes du moteur passées par l'appelant.
denombrement_entier <- function(x, etape, grandeur) {
  if (!chaine_unique(etape) || !chaine_unique(grandeur))
    stop("denombrement_entier() : 'etape' et 'grandeur' doivent être des chaînes uniques.", call. = FALSE)
  if (!(is.double(x) || is.integer(x) || (is.logical(x) && all(is.na(x)))) || is.object(x))
    stop(sprintf("denombrement_entier() : '%s' doit être un vecteur numérique (erreur de programmation).", grandeur),
         call. = FALSE)
  v <- x[!(is.na(x) & !is.nan(x))]
  if (length(v) && (!all(is.finite(v)) || any(v < 0) || any(v != trunc(v))))
    stop(sprintf(paste("denombrement_entier() : '%s' doit être fait de valeurs entières, finies, positives ou",
                       "nulles (erreur de programmation)."), grandeur), call. = FALSE)
  if (length(v) && max(v) > .Machine$integer.max)
    refuser(etape, "denombrement_hors_plage",
            formuler(paste("Le dénombrement « %s » (%.0f) est hors de la plage des entiers du moteur (au plus %d) :",
                           "la construction est refusée."),
                     neutraliser_citation(grandeur), max(v), .Machine$integer.max),
            list(grandeur = grandeur, valeur = max(v), limite = .Machine$integer.max))
  as.integer(x)
}

# Texte produit par le moteur (littéraux du package, et ce que paste() ou
# sprintf() en tirent), marqué UTF-8 quelle que soit la locale d'installation
# ou d'exécution (#50). Les sources sont en UTF-8 (DESCRIPTION, Encoding) ;
# installé sous une locale UTF-8, le package a ses littéraux non ASCII marqués
# UTF-8, mais paste() et sprintf() en rendent du natif non marqué sous une
# locale UTF-8 ; installé sous la locale C, il garde leurs octets UTF-8 sans
# marque (mesuré, #50). Une chaîne non ASCII non marquée dont les octets sont de
# l'UTF-8 valide est donc marquée UTF-8 ; une chaîne marquée latin-1 est
# convertie par enc2utf8() ; une autre est laissée telle quelle (l'écriture la
# refuse ensuite). x : character, ou liste (data.frame compris) dont les
# feuilles character sont traitées ; noms traités aussi ; attributs conservés.
# Réservé au texte du moteur : jamais aux données, aux rôles ni au plan de
# l'utilisateur, dont un codage indéterminé reste refusé (module rapport).
texte_moteur <- function(x) {
  if (is.list(x)) {
    x[] <- lapply(x, texte_moteur)
  } else if (is.character(x)) {
    latin1 <- Encoding(x) == "latin1"
    if (any(latin1)) x[latin1] <- enc2utf8(x[latin1])
    inconnu <- !is.na(x) & Encoding(x) == "unknown" & grepl("[^\001-\177]", x, useBytes = TRUE) & validUTF8(x)
    if (any(inconnu)) {
      y <- x[inconnu]
      Encoding(y) <- "UTF-8"
      x[inconnu] <- y
    }
  }
  if (!is.null(names(x))) names(x) <- texte_moteur(names(x))
  x
}

# Message de refus (ADR 0007, point 6.4, annotation du 05/11/2026, (c) ;
# #127) : seul point de passage de tout message de refus, avec ou sans
# valeur insérée (un message sans valeur s'écrit formuler("…"), un % littéral
# %%). Le gabarit, littéral du moteur, est marqué par texte_moteur() AVANT
# sprintf() : sous la locale C, sprintf() traduit un gabarit non marqué
# (paquet installé sous C) dès qu'un argument est marqué UTF-8, et en écrit
# les octets non ASCII « <c3><a9> » ; marquer après viendrait trop tard
# (mesuré, ADR 0007, annotation du 05/11/2026, (b)). Règle des arguments
# insérés par %s : valeur reçue citée par neutraliser_citation() (ou ses
# alias citer(), sans_controle()), texte déjà formé (formuler(),
# liste_guillemets()), constante ASCII, ou texte_moteur() d'une chaîne
# constante ou d'une constante du moteur (une constante non ASCII non
# marquée n'est insérée que par texte_moteur()) ; un nombre inséré par %d, %g
# ou %f n'est pas cité. Règle contrôlée par tests/controles/messages_refus.R.
formuler <- function(gabarit, ...) sprintf(texte_moteur(gabarit), ...)

# Valeur citée dans un message de refus (#94) : règle unique de
# neutralisation, appliquée à chaque élément d'un vecteur (texte des refus,
# jamais des valeurs écrites ni empreintées ; la valeur exacte reste dans les
# `details` du refus). Ensemble neutralisé : catégories Unicode Cc, Zl et Zp
# (67 points de code, dont U+0000, qu'aucune chaîne R ne contient) : U+0000 à
# U+001F (C0), U+007F (DEL), U+0080 à U+009F (C1, dont NEL), U+2028 et
# U+2029, points de code d'une chaîne UTF-8 (une chaîne latin-1 est d'abord
# convertie, voir plus bas) ; il contient tous les séparateurs de ligne
# (LF, VT, FF, CR, U+001C à U+001E, NEL, U+2028, U+2029) : un message
# neutralisé tient sur une ligne. Les caractères de format (Cf : U+200B à
# U+200F, U+202A à U+202E, U+2066 à U+2069, U+FEFF) ne sont pas neutralisés :
# ils ne coupent pas une ligne et sont légitimes dans certains noms (ZWJ,
# ZWNJ) ; un contrôle bidirectionnel peut réordonner l'affichage d'une valeur
# citée (limite acceptée). Par élément :
#   - NA reste NA (l'appelant l'écrit) ;
#   - une chaîne d'encodage « bytes » devient le repère « <chaîne d'encodage
#     bytes> », sans réinterprétation de ses octets (sprintf() lèverait
#     « translating strings with "bytes" encoding is not allowed », #111) ;
#   - une chaîne marquée latin-1 est convertie par enc2utf8(), qui la lit
#     selon CP1252 depuis R 3.5.0 (?Encoding, Details ; mesuré sous C et
#     C.UTF-8) : les octets 0x80 à 0x9F y deviennent des caractères
#     imprimables (€, …, œ, Œ, ’…), non des C1, et ne sont pas neutralisés ;
#     les cinq positions non définies (0x81, 0x8D, 0x8F, 0x90, 0x9D) sont
#     écrites <81>… par enc2utf8(), comme un octet invalide et avec le même
#     sens ; une chaîne marquée UTF-8, ou d'encodage `unknown` aux octets
#     UTF-8 valides, est lue en UTF-8 (convention de texte_moteur()) ; chaque
#     caractère de l'ensemble s'écrit <U+XXXX> (quatre chiffres hexadécimaux
#     majuscules : l'ensemble est dans le premier plan) ;
#   - une chaîne qui n'est pas de l'UTF-8 valide est citée octet par octet :
#     un octet >= 0x80 s'écrit <xx> (hexadécimal minuscule), un octet C0 ou
#     DEL <U+00XX>, les autres tels quels.
# Notations de ?iconv (R 4.3.3) : <xx> pour sub = "byte", <U+xxxx> pour
# sub = "Unicode". Travail sur les octets (charToRaw(), utf8ToInt()) : même
# sortie sous les locales C et UTF-8. Le résultat est marqué UTF-8 s'il
# contient un caractère non ASCII. Limite acceptée : « < » n'est pas échappé,
# un « <U+000A> » tapé tel quel se cite comme un LF.
neutraliser_citation <- function(x) {
  if (!is.character(x)) x <- as.character(x)
  repere <- texte_moteur("<chaîne d'encodage bytes>")
  une <- function(s) {
    if (is.na(s)) return(NA_character_)
    if (Encoding(s) == "bytes") return(repere)
    if (Encoding(s) == "latin1") s <- enc2utf8(s)
    if (validUTF8(s)) {
      p <- utf8ToInt(s)
      m <- p <= 0x1F | (p >= 0x7F & p <= 0x9F) | p == 0x2028 | p == 0x2029
      if (!any(m)) {
        o <- charToRaw(s)
      } else {
        morceaux <- lapply(p, function(k) charToRaw(intToUtf8(k)))
        morceaux[m] <- lapply(sprintf("<U+%04X>", p[m]), charToRaw)
        o <- unlist(morceaux, use.names = FALSE)
      }
    } else {
      b <- as.integer(charToRaw(s))
      morceaux <- lapply(b, function(k) as.raw(k))
      haut <- b >= 0x80
      ctrl <- b <= 0x1F | b == 0x7F
      morceaux[haut] <- lapply(sprintf("<%02x>", b[haut]), charToRaw)
      morceaux[ctrl] <- lapply(sprintf("<U+%04X>", b[ctrl]), charToRaw)
      o <- unlist(morceaux, use.names = FALSE)
    }
    r <- rawToChar(o)
    Encoding(r) <- if (any(o >= as.raw(0x80))) "UTF-8" else "unknown"
    r
  }
  vapply(x, une, "", USE.NAMES = FALSE)
}

# Prédicat de la règle (#94) : TRUE pour un élément que neutraliser_citation()
# ne cite pas tel quel (chaîne « bytes », octets qui ne sont pas de l'UTF-8
# valide, caractère de l'ensemble neutralisé) ; FALSE pour NA et pour une
# chaîne citée telle quelle (conversion latin-1 et marque UTF-8 mises à part).
# L'ensemble n'est défini qu'une fois, dans neutraliser_citation().
citation_a_neutraliser <- function(x) {
  if (!is.character(x)) x <- as.character(x)
  n <- neutraliser_citation(x)
  vapply(seq_along(x), function(i) {
    s <- x[i]
    if (is.na(s)) return(FALSE)
    if (Encoding(s) == "bytes") return(TRUE)
    if (Encoding(s) == "latin1") s <- enc2utf8(s)
    !identical(charToRaw(s), charToRaw(n[i]))
  }, NA)
}

# Évalue expr sous la graine `graine` et le générateur GENERATEUR, puis
# restaure l'état de l'appelant (.Random.seed de l'environnement global, ou
# son absence, et RNGkind()), y compris en cas d'erreur dans expr.
# La graine est toujours explicite : aucune valeur par défaut.
# Limite (reprise d'outil_USP) : la réserve normale de Box-Muller d'un
# appelant n'est pas dans .Random.seed et n'est pas restaurable ; sans effet
# sur le moteur, qui tire sous Inversion.
sous_graine <- function(graine, expr) {
  # Forme exacte (#43, forme_graine()) : integer ou double, aucun attribut (ni
  # names, ni dim, ni classe) ; une graine non canonique ne doit pas être
  # consignée.
  if (missing(graine) || !forme_graine(graine))
    refuser("outils", "graine_invalide",
            formuler("La graine doit être un nombre entier unique, explicite et fini, sans attribut."),
            list(graine = if (missing(graine)) NULL else graine))
  env <- globalenv()
  avait_graine <- exists(".Random.seed", envir = env, inherits = FALSE)
  graine_appelant <- if (avait_graine) env[[".Random.seed"]] else NULL
  reglage_appelant <- RNGkind()
  on.exit({
    # Le réglage d'abord : RNGkind() réécrit .Random.seed. suppressWarnings :
    # rétablir sample.kind = "Rounding" d'un appelant émet l'avertissement R
    # « non-uniform 'Rounding' sampler used », qui ne concerne que lui.
    suppressWarnings(RNGkind(kind = reglage_appelant[1L], normal.kind = reglage_appelant[2L],
                             sample.kind = reglage_appelant[3L]))
    if (avait_graine) {
      assign(".Random.seed", graine_appelant, envir = env)
    } else if (exists(".Random.seed", envir = env, inherits = FALSE)) {
      rm(list = ".Random.seed", envir = env)
    }
  }, add = TRUE)
  set.seed(as.integer(graine), kind = GENERATEUR[["kind"]],
           normal.kind = GENERATEUR[["normal.kind"]],
           sample.kind = GENERATEUR[["sample.kind"]])
  expr
}
