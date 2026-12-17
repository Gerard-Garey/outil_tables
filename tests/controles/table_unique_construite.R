# -----------------------------------------------------------------------------
#  tests/controles/table_unique_construite.R : règle A2, « table unique
#  construite par l'outil », dans les textes restitués par une construction
#  (issue #549 ; lecture intermédiaire, décisions du mainteneur M982 et M983 ;
#  CONTEXT.md, « table unique » ; ADR 0022, point 4.1)
#
#  Pourquoi : la table unique que rend une construction (étape table_unique)
#  ne se confond pas avec la table unique 2024 (désignation du projet,
#  CONTEXT.md ; M211) annexée à l'art. A132-18-1 du Code des assurances,
#  embarquée (tables_embarquees()) et utilisable comme table de comparaison.
#  Les textes restitués (statuts, noms, mentions et titres du rapport figé)
#  qui désignent la table rendue, ou cette table avant marge, la nomment
#  « table unique construite par l'outil ». Ce contrôle relève toute autre
#  désignation (principe 7 des workflows : un contrôle récurrent est un
#  script).
#
#  Méthode : chaque *.R du dossier R/ est lu par parse(keep.source = TRUE), en
#  UTF-8 quelle que soit la locale (analyser_fichier(), #213) ; les jetons
#  STR_CONST de getParseData() sont évalués (seul le code est lu, jamais un
#  commentaire) et regroupés par appel (parent de leur expression : les
#  morceaux d'un paste() sont joints par la valeur de son argument sep, une
#  espace par défaut, ceux d'un paste0() sans séparateur ; un argument nommé
#  autre que sep, collapse et recycle0 est un morceau, comme dans R, #558), de
#  sorte qu'un texte coupé entre deux chaînes est lu entier. Dans chaque texte,
#  les séparateurs Unicode (\p{Z} : espaces insécables U+00A0 et U+202F, fine
#  U+2009, idéographique U+3000…) et les caractères de format (\p{Cf} : U+00AD,
#  U+200B…) sont d'abord lus comme des espaces (normaliser_espaces(), un
#  caractère pour un caractère : positions inchangées ; #565, point 1), puis
#  le MOTIF (singulier, pluriel, « table(s) unique(s) », une ou plusieurs
#  espaces ASCII entre les mots (\s : espace, tabulation, saut de ligne),
#  casse quelconque, « TABLE UNIQUE » compris, entre deux frontières de mot :
#  ni lettre, ni chiffre, ni souligné, accents compris, de part et d'autre,
#  #558) est une occurrence, sauf s'il est suivi de
#  « construite(s) par l'outil », de « 2024 » (table unique 2024 :
#  désignation du projet, CONTEXT.md, M211, de la table annexée à l'art.
#  A132-18-1 par l'arrêté du 18/11/2024, qui ne la nomme pas ainsi, JO n° 276
#  du 22/11/2024, texte 17, p. 1 et 2) ou de
#  « pour tous les assurés », forme accentuée seule, en toute casse (lettre
#  de l'art. A132-18-1, JO n° 276 du 22/11/2024, texte 17, p. 1 ; avis de
#  regulatory, #558 ; « assures » sans accent relevé : constat 1 du contrôle
#  de conformité de fin de B62, option (a), décision du mainteneur du
#  15/12/2026), chacune suivie d'une frontière de mot (#558 :
#  « l'outillage », « 20245 » relevés ; « 2024-bis » admis, le tiret n'étant
#  pas une lettre). « assurés » est écrit dans MOTIF par des échappements
#  PCRE (\x{e9}, \x{c9}), jamais en lettre accentuée : sous LC_ALL=C, le
#  script s'arrêterait (mesuré par regulatory, #558).
#  Hors champ, écartés mécaniquement (M983) : les chaînes placées sous un
#  appel à refuser() ou stop() (refus et erreurs de programmation, à toute
#  profondeur ; sans préfixe, ou base::stop() et base:::stop() : un autre
#  préfixe, pkg::stop(), x$stop(), x@stop(), n'écarte rien ; #565, point 2),
#  sous un appel sans préfixe à hors() qui se résout sur un auxiliaire d'erreur
#  de programmation, ou sous un appel sans préfixe à un relais de refuser() de
#  RELAIS_REFUSER (refus_plan(), auxiliaire local de valider_plan()), et celles de l'affectation de premier niveau (en <- ou en
#  =, #558) de PARAMETRES_ETAPES (noms d'étape et de paramètre, domaines du
#  schéma du plan). Garde : est un auxiliaire de refus (relais, hors) une
#  fonction dont le corps est un seul appel, nu ou seul dans un bloc { }
#  (#558), de refuser() (relais), de stop() ou de refuser() (hors), sous les
#  mêmes préfixes (#565) ; une fonction appelée qui n'est pas un symbole
#  ((g)(m), f()(m)) n'en fait pas un, et n'arrête pas le contrôle (#558).
#  stop et refuser étant écartés sur leur nom, toute liaison de ces noms dans
#  le dossier (affectation en <- ou =, à tout niveau, ou argument formel) est
#  un écart, sauf une affectation de premier niveau de refuser, unique, dans
#  outils.R (sa définition, R/outils.R) : une seconde dans outils.R, ou une
#  dans un autre fichier, est relevée, comme chacune des définitions de
#  outils.R (#565, point 2) ; o$stop <- ... et o@stop <- ... ne lient pas stop. Un relais appelé dans le dossier
#  doit y être défini en auxiliaire de refus à chacune de ses définitions ;
#  sinon écart (un nom de RELAIS_REFUSER qui ne relaierait plus refuser()
#  n'écarte rien en silence). Un appel à hors() se résout par la portée
#  lexicale (#558) : liaisons de hors (affectation en <- ou =, de toute
#  valeur, ou argument formel) de la fonction englobante la plus proche qui
#  en contient, sinon du premier niveau de tout le dossier ; dans la portée
#  immédiate de l'appel (la fonction qui le contient), seules les liaisons qui
#  le précèdent dans l'ordre du source (ligne, colonne) comptent, sauf si
#  l'appel est dans une boucle (for, while, repeat) de cette portée, où elles
#  comptent toutes (une liaison postérieure est atteinte à l'itération
#  suivante), et sauf les arguments formels, toujours liés (valeur par défaut
#  évaluée paresseusement) ; dans les portées englobantes, toutes les liaisons
#  comptent (une fonction imbriquée s'exécute quand elle est appelée, non où
#  elle est écrite) ; une portée dont aucune liaison ne précède l'appel dans
#  le source (boucle, fonction imbriquée) ajoute ses liaisons à celles des
#  portées suivantes, jusqu'à la première qui a une liaison antérieure à
#  l'appel, sinon jusqu'au premier niveau (au premier tour de la boucle, ou à
#  un appel de la fonction imbriquée fait avant la liaison, R résout l'appel
#  plus haut ; #563) ; ses chaînes ne
#  sont écartées que si ces liaisons existent et sont toutes des définitions
#  d'auxiliaires de refus (une valeur qui n'est pas une expression de
#  fonction, hors <- identity, ou un argument formel ne l'est pas) ; sinon
#  elles sont lues (hors de R/validation.R, fonction de probabilité,
#  n'écarte rien).
#
#  Exceptions : une occurrence admise l'est par une ligne de
#  table_unique_admises.csv (colonnes fichier, fonction, extrait, classe,
#  motif, decision) : `fonction` est le nom affecté au premier niveau qui
#  contient la chaîne, `extrait` un passage littéral du texte concaténé qui
#  contient l'occurrence en entier ; une ligne couvre toutes les occurrences
#  comprises dans un passage `extrait` de sa fonction ; une ligne sans
#  occurrence couverte est périmée, et fait échouer le contrôle ; une ligne en
#  double ou sans motif ni décision aussi.
#
#  Limites (faux négatifs, écartés avec leur raison) : un texte construit à
#  l'exécution à partir de variables (paste(a, "unique") où a vaut « table »),
#  ou réparti entre deux appels imbriqués (paste(paste("la table"),
#  "unique")) ; un paste() dont l'argument sep n'est pas une chaîne constante
#  (morceaux joints par une espace) ; un message de refus formé hors de
#  l'appel à refuser() puis transmis par une variable (defaut <-
#  formuler(...)), ou par un auxiliaire absent de RELAIS_REFUSER, n'est pas
#  écarté mécaniquement : il entre au CSV (classe refus, M983) ; un relais de
#  RELAIS_REFUSER qui n'est plus appelé n'est pas signalé (il n'écarte rien) ;
#  une affectation écrite en ->, en <<- ou par assign() n'est pas lue comme
#  une définition de hors, d'un relais ni de PARAMETRES_ETAPES, ni comme une
#  liaison interdite de stop ou de refuser (R lexe <<- en LEFT_ASSIGN : seul
#  le texte <- l'est, avec = ; un nom écrit en chaîne, "stop" <- ..., ou
#  entre accents graves, `stop` <- ..., est lu comme le symbole pour hors,
#  les relais, stop et refuser, #573, mais pas pour PARAMETRES_ETAPES, dont
#  les chaînes sont alors lues, ni pour le nom de fonction rapporté et
#  cherché dans les exceptions : "f" <- function() ... est rapporté
#  « (premier niveau) »), ni une variable de boucle for (hors in ...),
#  for (stop in ...) comme une liaison ; un argument formel écrit entre
#  accents graves, function(`stop`), n'est pas lu comme une liaison de stop,
#  de refuser ni de hors (jeton SYMBOL_FORMALS comparé à son texte) ; le
#  corps de la définition de premier niveau de refuser n'est pas lu
#  (refuser <- function(...) m l'écarterait) ;
#  la garde est lue sur la forme du corps, non sur son exécution :
#  hors <- function(m) stop(return(m)) passe pour une garde alors qu'elle rend
#  son argument (#565, point 3) ; une liaison de hors écrite
#  dans une branche ou une boucle qui peut ne pas s'exécuter (if (c) hors <-
#  ..., for (i in seq_len(0)) hors <- ...), ou dans local({ ... }) (que
#  portee() confond avec la portée qui l'entoure), compte comme si elle
#  liait hors dans cette portée (faux négatif : une chaîne sous un appel de
#  hors() qui se résout en fait sur le premier niveau est alors écartée) ;
#  sans aucune liaison de hors au premier niveau, un appel dont les liaisons
#  retenues sont toutes des gardes est écarté (R échoue, « could not find
#  function », avant d'émettre la chaîne sans garde) ; une exception dont
#  l'extrait contient un caractère normalisé (\p{Z} autre que l'espace, \p{Cf})
#  ne couvre rien (l'extrait est cherché dans le texte normalisé) ; un
#  caractère de format écrit dans un mot (« ta » U+00AD « ble unique ») le
#  coupe, et les mots joints par un tiret ou une autre ponctuation
#  (« table-unique ») ne sont pas lus, ni un caractère de commande (U+0085,
#  NEL, catégorie Cc) entre les mots (#565, point 1) ; les fichiers hors de R/
#  (tests/, app/) ; un texte qui appellerait la table rendue « table unique
#  pour tous les assurés », au sens du septième alinéa de l'art. A132-18, ou
#  « table unique 2024 » (#565, point 4), resterait exempté (la lettre de
#  l'art. A132-18-1 n'est pas distinctive, avis de regulatory, #558 ;
#  « table unique 2024 » est la désignation du projet de la table annexée à
#  cet article par l'arrêté du 18/11/2024, qui ne la nomme pas ainsi, JO
#  n° 276 du 22/11/2024, texte 17, p. 1 et 2 ; M982) ; à l'inverse (faux
#  positifs possibles), deux chaînes voisines d'un même appel sans lien (deux
#  éléments d'une liste) sont concaténées ; un appel de hors() dans une
#  fonction imbriquée écrite avant la liaison garde de la portée englobante,
#  mais appelée seulement après, est relevé (la remontée de #563 suppose l'appel
#  possible avant la liaison) ; une définition garde de hors écrite en ->, en
#  <<- ou par assign() n'étant pas lue, la chaîne d'un appel de hors() qu'elle
#  garde est relevée si l'appel se résout, pour le contrôle, sur une liaison
#  non garde (hors <- function(q) q au premier niveau), alors que R s'arrête
#  sur l'erreur avant de l'émettre.
#
#  Usage : Rscript tests/controles/table_unique_construite.R [dossier R/ [exceptions]]
#  Sans argument : R/ à la racine du dépôt et table_unique_admises.csv à côté
#  du script ; `exceptions` (témoins) : fichier CSV de mêmes colonnes qui le
#  remplace. Code de sortie 1 en cas d'écart, ou si aucun fichier n'est lu
#  (contrôle vide). Sourcé (tests), le fichier ne fait que définir les
#  fonctions.
# -----------------------------------------------------------------------------

# Frontière de mot : ni lettre, ni chiffre (classes Unicode, accents compris,
# sous LC_ALL=C comme sous C.UTF-8), ni souligné ; \w de PCRE ne lit que
# l'ASCII (« étable unique » relevé, mesuré, R 4.3.3, #558).
MOTIF <- paste0("(?i)(?<![\\p{L}\\p{N}_])(?>table\\(s\\)\\s+unique\\(s\\)|tables?\\s+uniques?)(?![\\p{L}\\p{N}_])",
                "(?!\\s+construite(?:s|\\(s\\))?\\s+par\\s+l'outil(?![\\p{L}\\p{N}_]))(?!\\s+2024(?![\\p{L}\\p{N}_]))",
                "(?!\\s+pour\\s+tous\\s+les\\s+assur[\\x{e9}\\x{c9}]s(?![\\p{L}\\p{N}_]))")
RELAIS_REFUSER <- "refus_plan"
APPELS_HORS_CHAMP <- c("refuser", "stop", RELAIS_REFUSER)
# Auxiliaire d'erreur de programmation, écarté s'il se résout sur une
# définition qui appelle l'une de ces fonctions (#558).
AUXILIAIRE_HORS <- "hors"
APPELS_AUXILIAIRE_HORS <- c("stop", "refuser")
AFFECTATIONS_HORS_CHAMP <- "PARAMETRES_ETAPES"
# Arguments de paste() et de paste0() qui ne sont pas des morceaux (#558).
ARGUMENTS_RESERVES <- list(paste = c("sep", "collapse", "recycle0"), paste0 = c("collapse", "recycle0"))
COLONNES <- c("fichier", "fonction", "extrait", "classe", "motif", "decision")

# Lecture d'un fichier R en UTF-8 quelle que soit la locale (#206, #213) :
# analyser_fichier() et ses auxiliaires sont dans tests/controles/
# lecture_utf8.R, chargé ici dans l'environnement du script (#228).
local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  d <- c(if (length(f)) c(dirname(f[1L]), file.path(dirname(f[1L]), "controles")),
         if (exists("RACINE")) file.path(RACINE, "tests", "controles"),
         file.path("tests", "controles"))
  p <- file.path(d, "lecture_utf8.R")
  p <- p[file.exists(p)]
  if (!length(p)) stop("lecture_utf8.R introuvable (à côté du script, ou tests/controles du répertoire courant)", call. = FALSE)
  sys.source(p[1L], envir = parent.env(environment()))
})

# Arbre d'une analyse syntaxique `ex` (parse(keep.source = TRUE)) : list(pd
# (getParseData(), lignes dans l'ordre du source), pere (indice de ligne du
# parent de chaque noeud, NA à la racine), enfants (indices des enfants de
# chaque noeud, dans l'ordre du source)) ; NULL sans données d'analyse.
arbre <- function(ex) {
  pd <- utils::getParseData(ex)
  if (is.null(pd)) return(NULL)
  pd <- pd[order(pd$line1, pd$col1), , drop = FALSE]
  pere <- match(pd$parent, pd$id)
  list(pd = pd, pere = pere, enfants = split(seq_len(nrow(pd)), factor(pere, levels = seq_len(nrow(pd)))))
}

# Vrai si le noeud `i` de l'arbre `a` est une expression de fonction
# (function(...) ou \(...)).
est_fonction <- function(a, i) {
  e <- a$enfants[[i]]
  length(e) > 0L && a$pd$token[e[1L]] %in% c("FUNCTION", "'\\\\'")
}

# Vrai si le jeton `k` de l'arbre `a` est un opérateur d'affectation lu par
# ce contrôle : `<-` ou `=` (EQ_ASSIGN). R lexe aussi `<<-` et `:=` en
# LEFT_ASSIGN : seul le texte `<-` est retenu (limite documentée).
est_affectation <- function(a, k)
  a$pd$token[k] == "EQ_ASSIGN" | (a$pd$token[k] == "LEFT_ASSIGN" & a$pd$text[k] == "<-")

# Nom que lie le jeton `i` (SYMBOL ou STR_CONST) de l'arbre `a` écrit en
# membre gauche : le texte d'un symbole nu ; la valeur d'une chaîne constante
# ("stop", 'hors', "\x73top") ou d'un symbole entre accents graves (`stop`,
# échappements compris), que R lie comme le symbole (#573) ; NA sinon.
nom_lie <- function(a, i) {
  t <- a$pd$text[i]
  if (a$pd$token[i] == "SYMBOL" && !startsWith(t, "`")) return(t)
  v <- tryCatch(eval(call("quote", parse(text = t, keep.source = FALSE, encoding = "UTF-8")[[1L]])),
                error = function(err) NULL)
  if (is.name(v)) v <- as.character(v)
  if (is.character(v) && length(v) == 1L && !is.na(v)) enc2utf8(v) else NA_character_
}

# Définitions par affectation (<- ou =, à tout niveau) du nom `nom` dans
# l'arbre `a` : data.frame(affectation, valeur (indices de ligne des noeuds),
# ligne). Le membre gauche est le symbole `nom`, nu ou entre accents graves
# (`stop` <- ...), ou une chaîne constante de valeur `nom` ("stop" <- ...,
# 'hors' = ...), échappements compris : R les lie comme le symbole (#573).
definitions <- function(a, nom) {
  aff <- integer(0); val <- integer(0)
  if (!is.null(a)) for (i in which((a$pd$token == "SYMBOL" & (a$pd$text == nom | startsWith(a$pd$text, "`"))) | a$pd$token == "STR_CONST")) {
    e <- a$pere[i]
    g <- if (is.na(e)) NA_integer_ else a$pere[e]
    if (is.na(g)) next
    f <- a$enfants[[g]]
    if (length(f) == 3L && f[1L] == e && est_affectation(a, f[2L])) {
      if (!identical(nom_lie(a, i), nom)) next
      aff <- c(aff, g); val <- c(val, f[3L])
    }
  }
  data.frame(affectation = aff, valeur = val, ligne = if (is.null(a)) integer(0) else a$pd$line1[aff])
}

# Vrai si le noeud `v` de l'arbre `a` est un auxiliaire de refus : une
# fonction dont le corps est un seul appel (corps nu, ou seule instruction
# d'un bloc { }) de l'une des fonctions `appels` (sans préfixe, ou stop()
# préfixé par base:: ou base::: ; #565, point 2). Faux sinon, y compris quand
# la fonction appelée n'est pas un symbole ((g)(m), f()(m)), sans erreur
# (#558). Seule la forme est lue, pas l'exécution : stop(return(m)) passe pour
# une garde (limite, #565, point 3).
est_auxiliaire_refus <- function(a, v, appels) {
  x <- tryCatch(parse(text = utils::getParseText(a$pd, a$pd$id[v]), keep.source = FALSE, encoding = "UTF-8")[[1L]],
                error = function(err) NULL)
  if (!is.call(x) || !identical(x[[1L]], as.name("function"))) return(FALSE)
  corps <- x[[3L]]
  if (is.call(corps) && identical(corps[[1L]], as.name("{"))) {
    if (length(corps) != 2L) return(FALSE)
    corps <- corps[[2L]]
  }
  if (!is.call(corps)) return(FALSE)
  f <- corps[[1L]]
  if (is.call(f) && length(f) == 3L && (identical(f[[1L]], as.name("::")) || identical(f[[1L]], as.name(":::")))) {
    if (!identical(f[[2L]], as.name("base")) || !identical(f[[3L]], as.name("stop"))) return(FALSE)
    f <- f[[3L]]
  }
  is.name(f) && as.character(f) %in% appels
}

# Vrai si le jeton SYMBOL_FUNCTION_CALL `k` de l'arbre `a` est appelé sans
# préfixe (f(...)), ou, pour stop, sous le préfixe base:: ou base::: ; faux
# pour pkg::f(...) d'un autre paquet, x$f(...) ou x@f(...) : ce n'est pas la
# fonction de base ou du paquet que le contrôle écarte (#565, point 2).
appel_sans_prefixe <- function(a, k) {
  f <- a$enfants[[a$pere[k]]]
  if (length(f) == 1L) return(TRUE)
  length(f) == 3L && a$pd$text[k] == "stop" && a$pd$token[f[1L]] == "SYMBOL_PACKAGE" && a$pd$text[f[1L]] == "base" &&
    a$pd$token[f[2L]] %in% c("NS_GET", "NS_GET_INT")
}

# Liaisons de stop et de refuser (APPELS_AUXILIAIRE_HORS) dans l'arbre `a` du
# fichier `f` : "<f>:<ligne> (<nom>)" pour chaque affectation d'un symbole nu
# (<- ou =, à tout niveau ; o$stop <- et o@stop <- ne lient pas stop) ou
# argument formel, sauf la définition de refuser : une seule affectation de
# premier niveau de refuser, dans outils.R (R/outils.R) ; si outils.R en a
# plusieurs, ou si un autre fichier en a une, chacune est relevée (#565). Une
# telle liaison ferait écarter sur leur seul nom des chaînes qui ne vont pas à
# la fonction de base ou du paquet (#565, point 2) : écart.
liaisons_interdites <- function(a, f) {
  if (is.null(a)) return(character(0))
  r <- character(0)
  for (n in APPELS_AUXILIAIRE_HORS) {
    d <- definitions(a, n)
    nu <- vapply(d$affectation, function(i) length(a$enfants[[a$enfants[[i]][1L]]]) == 1L, NA)
    d <- d[nu, , drop = FALSE]
    p <- vapply(d$affectation, function(i) portee(a, i), 0L)
    definition <- n == "refuser" & p == 0L
    admise <- definition & f == "outils.R" & sum(definition) == 1L
    l <- d$ligne[!admise]
    l <- c(l, a$pd$line1[a$pd$token == "SYMBOL_FORMALS" & a$pd$text == n])
    r <- c(r, sprintf("%s:%d (%s)", f, sort(l), rep(n, length(l))))
  }
  r
}

# Liaisons de AUXILIAIRE_HORS dans l'arbre `a` : data.frame(portee (indice
# de ligne de la fonction englobante la plus proche, 0 au premier niveau),
# garde (auxiliaire de refus), ligne et colonne (début de l'affectation ; 0
# pour un argument formel, toujours lié) : dans la portée immédiate d'un
# appel hors boucle, une liaison ne compte que si elle le précède dans le
# source). Toute affectation (<- ou =) compte, y compris
# d'une valeur qui n'est pas une expression de fonction (hors <- identity :
# non garde), ainsi qu'un argument formel hors (jeton SYMBOL_FORMALS, portée
# de sa fonction, non garde) : une liaison locale masque les définitions des
# portées englobantes (audit, C1, #558).
definitions_hors <- function(a) {
  d <- definitions(a, AUXILIAIRE_HORS)
  f <- if (is.null(a)) integer(0) else which(a$pd$token == "SYMBOL_FORMALS" & a$pd$text == AUXILIAIRE_HORS)
  data.frame(portee = c(vapply(d$affectation, function(i) portee(a, i), 0L), as.integer(a$pere[f])),
             garde = c(vapply(d$valeur, function(v) est_fonction(a, v) && est_auxiliaire_refus(a, v, APPELS_AUXILIAIRE_HORS), NA),
                       rep(FALSE, length(f))),
             ligne = c(if (is.null(a)) integer(0) else a$pd$line1[d$affectation], rep(0L, length(f))),
             colonne = c(if (is.null(a)) integer(0) else a$pd$col1[d$affectation], rep(0L, length(f))))
}

# Fonction englobante la plus proche du noeud `i` (indice de ligne), 0 au
# premier niveau.
portee <- function(a, i) {
  repeat {
    i <- a$pere[i]
    if (is.na(i)) return(0L)
    if (est_fonction(a, i)) return(i)
  }
}

# Textes d'une analyse syntaxique `ex` (parse(keep.source = TRUE)), regroupés
# par appel : data.frame(ligne (première ligne du groupe), fonction (nom
# affecté au premier niveau, "(premier niveau)" sinon), texte, ecartes (nombre
# de chaînes du groupe hors champ)). Seules les chaînes dans le champ sont
# concaténées (texte vide si toutes sont hors champ). `hors_paquet` : gardes
# des définitions de premier niveau de AUXILIAIRE_HORS dans tout le dossier.
textes <- function(ex, hors_paquet = logical(0)) {
  vide <- data.frame(ligne = integer(0), fonction = character(0), texte = character(0), ecartes = integer(0),
                     stringsAsFactors = FALSE)
  a <- arbre(ex)
  if (is.null(a) || !any(a$pd$token == "STR_CONST")) return(vide)
  pd <- a$pd; pere <- a$pere; enfants <- a$enfants
  # Nom de la fonction appelée par le noeud d'appel i ("" sinon, dont une
  # fonction appelée qui n'est pas un symbole) : premier enfant expr, dont un
  # enfant est SYMBOL_FUNCTION_CALL (tout préfixe pkg::, x$, x@ admis : sert au
  # seul regroupement des morceaux de paste() et de paste0()).
  nom_appel <- function(i) {
    e <- enfants[[i]]
    if (!length(e) || pd$token[e[1L]] != "expr") return("")
    f <- enfants[[e[1L]]]
    t <- pd$text[f][pd$token[f] == "SYMBOL_FUNCTION_CALL"]
    if (length(t) == 1L) t else ""
  }
  # Nom de l'argument de l'expression e dans l'appel g ("" s'il n'est pas nommé).
  nom_argument <- function(e, g) {
    f <- enfants[[g]]; k <- match(e, f)
    if (k > 2L && pd$token[f[k - 1L]] == "EQ_SUB") pd$text[f[k - 2L]] else ""
  }
  # Vrai si le noeud k est dans une boucle (for, while, repeat) de la fonction
  # p : un ancêtre de k, en deçà de p, dont le premier enfant est FOR, WHILE ou
  # REPEAT.
  dans_boucle <- function(k, p) {
    i <- pere[k]
    while (!is.na(i) && i != p) {
      if (pd$token[enfants[[i]][1L]] %in% c("FOR", "WHILE", "REPEAT")) return(TRUE)
      i <- pere[i]
    }
    FALSE
  }
  # Noeuds hors champ : l'expression d'appel de refuser(), stop(), d'un relais
  # (SYMBOL_FUNCTION_CALL -> expr de la fonction -> expr de l'appel), appelés
  # sans préfixe (stop() aussi sous base:: ; #565, point 2) ; celle d'un appel
  # sans préfixe de hors() résolu sur des auxiliaires de refus ;
  # l'affectation de premier niveau de PARAMETRES_ETAPES.
  fc <- which(pd$token == "SYMBOL_FUNCTION_CALL" & pd$text %in% APPELS_HORS_CHAMP)
  fc <- fc[vapply(fc, function(k) appel_sans_prefixe(a, k), NA)]
  hors_champ <- pere[pere[fc]]
  dh <- definitions_hors(a)
  # Liaisons retenues pour l'appel (jeton k), portée par portée, de la plus
  # proche au premier niveau : dans une fonction, celles qui précèdent l'appel
  # dans l'ordre du source si c'est sa portée immédiate et que l'appel n'est
  # pas dans une boucle de cette portée, toutes sinon (portée englobante : une
  # fonction imbriquée s'exécute quand elle est appelée). La remontée s'arrête
  # à la première portée dont une liaison précède l'appel dans le source
  # (argument formel compris) ; une portée qui n'en a pas ajoute ses liaisons
  # retenues (postérieures) et laisse remonter : au premier tour d'une boucle,
  # ou à un appel de la fonction imbriquée fait avant la liaison, R résout
  # l'appel plus haut (#563). Au premier niveau, tout le dossier.
  for (k in which(pd$token == "SYMBOL_FUNCTION_CALL" & pd$text == AUXILIAIRE_HORS)) {
    if (!appel_sans_prefixe(a, k)) next
    i <- pere[pere[k]]
    p <- i
    immediate <- TRUE
    g <- logical(0)
    repeat {
      p <- portee(a, p)
      if (p == 0L) { g <- c(g, hors_paquet); break }
      l <- dh$portee == p
      avant <- l & (dh$ligne < pd$line1[k] | (dh$ligne == pd$line1[k] & dh$colonne < pd$col1[k]))
      if (immediate && !dans_boucle(k, p)) l <- avant
      g <- c(g, dh$garde[l])
      immediate <- FALSE
      if (any(avant)) break
    }
    if (length(g) && all(g)) hors_champ <- c(hors_champ, i)
  }
  racines <- which(is.na(pere) & pd$token %in% c("expr", "expr_or_assign_or_help", "equal_assign"))
  nom_racine <- rep("(premier niveau)", nrow(pd))
  for (r in racines) {
    e <- enfants[[r]]
    if (length(e) >= 3L && est_affectation(a, e[2L]) && pd$token[e[1L]] == "expr") {
      f <- enfants[[e[1L]]]
      if (length(f) == 1L && pd$token[f] == "SYMBOL") {
        nom_racine[r] <- pd$text[f]
        if (pd$text[f] %in% AFFECTATIONS_HORS_CHAMP) hors_champ <- c(hors_champ, r)
      }
    }
  }
  s <- which(pd$token == "STR_CONST")
  ancetres <- lapply(s, function(i) { a <- integer(0); repeat { i <- pere[i]; if (is.na(i)) break; a <- c(a, i) }; a })
  ecartee <- vapply(ancetres, function(a) any(a %in% hors_champ), NA)
  racine <- vapply(ancetres, function(a) a[length(a)], 0L)
  evaluer <- function(t) {
    v <- tryCatch(eval(parse(text = t, keep.source = FALSE, encoding = "UTF-8")[[1L]]), error = function(e) NA_character_)
    if (is.character(v) && length(v) == 1L && !is.na(v)) enc2utf8(v) else ""
  }
  valeur <- vapply(pd$text[s], evaluer, "", USE.NAMES = FALSE)
  # Groupe d'une chaîne : l'appel paste() ou paste0() dont elle est un
  # morceau (argument non nommé, ou nommé hors de ARGUMENTS_RESERVES : texte
  # coupé entre plusieurs chaînes), elle seule sinon (deux éléments d'une
  # liste ne sont pas concaténés).
  expr_chaine <- pere[s]
  appel <- pere[expr_chaine]
  colle <- vapply(seq_along(s), function(j) {
    if (is.na(appel[j])) return(FALSE)
    n <- nom_appel(appel[j])
    n %in% names(ARGUMENTS_RESERVES) && !nom_argument(expr_chaine[j], appel[j]) %in% ARGUMENTS_RESERVES[[n]]
  }, NA)
  groupe <- ifelse(colle, appel, -s)
  # Séparateur d'un groupe : "" pour paste0() ; pour paste(), la valeur de
  # sep si c'est une chaîne constante, une espace sinon (défaut de paste() ;
  # sep non constant : limite).
  separateur <- function(g) {
    if (g < 0L) return(" ")
    if (nom_appel(g) == "paste0") return("")
    f <- enfants[[g]]
    k <- which(pd$token[f] == "SYMBOL_SUB" & pd$text[f] == "sep")
    if (length(k) != 1L || k + 2L > length(f) || pd$token[f[k + 1L]] != "EQ_SUB") return(" ")
    v <- enfants[[f[k + 2L]]]
    if (length(v) == 1L && pd$token[v] == "STR_CONST") evaluer(pd$text[v]) else " "
  }
  r <- list()
  for (g in unique(groupe)) {
    k <- which(groupe == g)
    garde <- k[!ecartee[k]]
    r[[length(r) + 1L]] <- data.frame(ligne = min(pd$line1[s[k]]), fonction = nom_racine[racine[k[1L]]],
                                      texte = if (length(garde)) paste(valeur[garde], collapse = separateur(g)) else "",
                                      ecartes = sum(ecartee[k]), stringsAsFactors = FALSE)
  }
  do.call(rbind, r)
}

# Texte en octets UTF-8, sans marque de codage (comme octets_bruts() de
# tests/controles/locale_c.R) : les messages du contrôle, dont les guillemets
# « » sont des octets lus en locale native, mêlent ces octets et des textes
# lus en UTF-8 ; sous LC_ALL=C, sprintf() d'une chaîne marquée UTF-8 traduit
# vers le natif les octets non marqués du format en « <c3><a9> » (mesuré, R 4.3.3).
octets_bruts <- function(x) { Encoding(x) <- "unknown"; x }

# Relais de refuser() appelés dans une analyse syntaxique `ex` (noms de
# RELAIS_REFUSER).
relais_appeles <- function(ex) {
  pd <- utils::getParseData(ex)
  if (is.null(pd)) character(0) else unique(pd$text[pd$token == "SYMBOL_FUNCTION_CALL" & pd$text %in% RELAIS_REFUSER])
}
# Définitions du relais `r` dans `ex` (fichier `f`) : "relais" pour un
# auxiliaire de refus qui appelle refuser() (corps fait d'un seul appel de
# refuser(), nu ou seul dans un bloc { }), "<f>:<ligne>" pour toute autre
# définition.
relais_definis <- function(ex, r, f) {
  a <- arbre(ex)
  d <- definitions(a, r)
  vapply(seq_len(nrow(d)), function(k) if (est_auxiliaire_refus(a, d$valeur[k], "refuser")) "relais"
                                       else sprintf("%s:%d", f, d$ligne[k]), "")
}

# Séparateurs Unicode (\p{Z} : espaces insécables U+00A0 et U+202F, fine
# U+2009, cadratin U+2003, idéographique U+3000…) et caractères de format
# (\p{Cf} : trait d'union conditionnel U+00AD, espace sans chasse U+200B…)
# lus comme des espaces, un caractère pour un caractère (#565, point 1 : \s de
# PCRE ne lit que l'ASCII). Motif écrit en ASCII (classes PCRE), lu sous
# LC_ALL=C comme sous C.UTF-8 (mesuré, R 4.3.3, #565).
normaliser_espaces <- function(x) gsub("[\\p{Z}\\p{Cf}]", " ", x, perl = TRUE)

# Occurrences du MOTIF dans un texte : data.frame(debut, fin) (caractères).
occurrences_motif <- function(x) {
  m <- gregexpr(MOTIF, x, perl = TRUE)[[1L]]
  if (m[1L] < 0L) return(data.frame(debut = integer(0), fin = integer(0)))
  data.frame(debut = as.integer(m), fin = as.integer(m) + attr(m, "match.length") - 1L)
}

# Vrai si l'occurrence [debut, fin] de `x` est comprise dans un passage
# littéral `extrait` de `x`.
couverte_par <- function(x, debut, fin, extrait) {
  p <- gregexpr(extrait, x, fixed = TRUE)[[1L]]
  if (p[1L] < 0L) return(FALSE)
  any(p <= debut & fin <= p + nchar(extrait) - 1L)
}

# Écarts d'un dossier R/ : list(ecarts, fichiers (lus), occurrences
# (relevées), couvertes (par une exception)).
analyser <- function(dossier, exceptions) {
  if (!dir.exists(dossier)) return(list(ecarts = sprintf("dossier absent : %s", dossier), fichiers = character(0),
                                        occurrences = 0L, couvertes = 0L))
  fichiers <- sort(list.files(dossier, pattern = "\\.[Rr]$"))
  ecarts <- character(0)
  if (!length(fichiers)) ecarts <- sprintf("aucun fichier R lu dans %s (contrôle vide)", dossier)
  exceptions$employee <- rep(FALSE, nrow(exceptions))
  n_occ <- 0L; n_couvertes <- 0L
  appels_relais <- character(0)
  definitions_relais <- stats::setNames(rep(list(character(0)), length(RELAIS_REFUSER)), RELAIS_REFUSER)
  # Première passe : analyse de chaque fichier ; définitions de premier
  # niveau de AUXILIAIRE_HORS dans tout le dossier (portée du paquet).
  analyses <- list()
  for (f in fichiers) {
    ex <- tryCatch(analyser_fichier(file.path(dossier, f), keep.source = TRUE), error = function(e) e)
    if (inherits(ex, "error")) {
      ecarts <- c(ecarts, sprintf("%s : lecture impossible : %s", f, conditionMessage(ex)))
      next
    }
    analyses[[f]] <- ex
  }
  hors_paquet <- unlist(lapply(analyses, function(ex) { d <- definitions_hors(arbre(ex)); d$garde[d$portee == 0L] }),
                        use.names = FALSE)
  for (f in names(analyses)) {
    ex <- analyses[[f]]
    tx <- textes(ex, as.logical(hors_paquet))
    tx$texte <- normaliser_espaces(tx$texte)
    ecarts <- c(ecarts, sprintf("%s : liaison de stop ou de refuser (affectation ou argument formel, hors la définition unique de premier niveau de refuser dans outils.R) : les appels de ce nom ne seraient plus écartés à bon droit ; ne pas lier ce nom (#565)",
                                octets_bruts(liaisons_interdites(arbre(ex), f))))
    appels_relais <- union(appels_relais, relais_appeles(ex))
    for (r in names(definitions_relais)) definitions_relais[[r]] <- c(definitions_relais[[r]], relais_definis(ex, r, f))
    for (g in seq_len(nrow(tx))) {
      o <- occurrences_motif(tx$texte[g])
      for (k in seq_len(nrow(o))) {
        n_occ <- n_occ + 1L
        i <- which(exceptions$fichier == f & exceptions$fonction == tx$fonction[g] &
                     vapply(exceptions$extrait, function(e) couverte_par(tx$texte[g], o$debut[k], o$fin[k], e), NA))
        if (length(i)) { exceptions$employee[i] <- TRUE; n_couvertes <- n_couvertes + 1L; next }
        ecarts <- c(ecarts, sprintf("%s:%d : « %s » sans « construite par l'outil », dans %s : « %s » : écrire « table unique construite par l'outil » (règle A2, M982), ou, hors champ, une ligne de table_unique_admises.csv",
                                    octets_bruts(f), tx$ligne[g], octets_bruts(substr(tx$texte[g], o$debut[k], o$fin[k])),
                                    octets_bruts(tx$fonction[g]),
                                    octets_bruts(substr(tx$texte[g], max(1L, o$debut[k] - 40L), o$fin[k] + 40L))))
      }
    }
  }
  for (r in appels_relais) {
    d <- definitions_relais[[r]]
    if (!length(d) || any(d != "relais"))
      ecarts <- c(ecarts, sprintf("relais %s() appelé mais %s : ses chaînes ne peuvent être écartées comme des refus (RELAIS_REFUSER)",
                                  r, if (!length(d)) "non défini dans le dossier"
                                     else paste("défini autrement que comme un appel de refuser() :", paste(d[d != "relais"], collapse = ", "))))
  }
  for (i in which(!exceptions$employee))
    ecarts <- c(ecarts, sprintf("exception périmée (aucune occurrence couverte) : %s, %s, « %s »",
                                octets_bruts(exceptions$fichier[i]), octets_bruts(exceptions$fonction[i]),
                                octets_bruts(exceptions$extrait[i])))
  list(ecarts = ecarts, fichiers = fichiers, occurrences = n_occ, couvertes = n_couvertes)
}

lire_exceptions <- function(chemin) {
  x <- utils::read.csv(chemin, colClasses = "character", encoding = "UTF-8")
  if (!identical(names(x), COLONNES))
    stop(sprintf("%s : colonnes %s attendues", chemin, paste(COLONNES, collapse = ", ")), call. = FALSE)
  for (n in COLONNES) x[[n]] <- enc2utf8(x[[n]])
  x
}

principal <- function(args = commandArgs(trailingOnly = TRUE)) {
  script <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  racine <- dirname(dirname(dirname(normalizePath(script))))
  dossier <- if (length(args) >= 1L) args[1L] else file.path(racine, "R")
  chemin <- if (length(args) >= 2L) args[2L] else file.path(dirname(normalizePath(script)), "table_unique_admises.csv")
  exceptions <- lire_exceptions(chemin)
  cat("Table unique construite par l'outil (règle A2) :", dossier, "\n")
  if (anyDuplicated(exceptions[c("fichier", "fonction", "extrait")]) ||
      any(!nzchar(exceptions$extrait) | !nzchar(exceptions$motif) | !nzchar(exceptions$decision))) {
    cat("  ECHEC : liste d'exceptions : ligne en double, ou sans extrait, motif ou décision\n")
    quit(save = "no", status = 1L)
  }
  r <- analyser(dossier, exceptions)
  cat(sprintf("  %d fichier(s) lu(s) ; %d occurrence(s) relevée(s), dont %d couverte(s) par une exception ; %d exception(s)\n",
              length(r$fichiers), r$occurrences, r$couvertes, nrow(exceptions)))
  if (length(r$ecarts)) {
    cat(paste0("  ECHEC : ", r$ecarts, "\n"), sep = "")
    if (identical(Sys.getenv("GITHUB_ACTIONS"), "true"))
      cat("::error title=Table unique construite par l'outil::", paste(r$ecarts, collapse = " ; "), "\n", sep = "")
    quit(save = "no", status = 1L)
  }
  cat("  OK : toute table unique restituée est « construite par l'outil », hors champ et exceptions admises.\n")
  invisible(TRUE)
}

if (sys.nframe() == 0L) principal()
