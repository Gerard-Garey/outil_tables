# -----------------------------------------------------------------------------
#  tests/contre_verification/tables/controles_coherence_generation.R :
#  décomptes du champ Controles-coherence des tables de génération (format 2 ;
#  issue #279, spécification d'actuary-approfondi du 15/11/2026,
#  https://github.com/Gerard-Garey/outil_tables/issues/279#issuecomment-6892063963
#  et son correctif
#  https://github.com/Gerard-Garey/outil_tables/issues/279#issuecomment-6892068057)
#
#  Hors CI : lancé à la main. Lit des fichiers de table au format 2 (ADR 0019,
#  point 5.2), jamais les objets du moteur, et refuse un fichier mal formé.
#  R base seul (R 4.3.3), aucun outil externe. Déterministe : aucune horloge,
#  aucun aléa.
#
#  Sorties, par fichier :
#    S1 structure : premier et dernier âge à valeur par génération ; l_x au
#       premier âge ; « - » intercalé et l_x croissants (refusés) ; l_x nuls ;
#       q_x = 1 ; l_x = l_{x+1} > 0 ; maximum de q_x < 1 (fraction exacte).
#       q_x = d_x / l_x, d_x = l_x - l_{x+1}, défini si l_x >= 1 et l_{x+1}
#       est une valeur, éventuellement 0 (ADR 0019, points 4.1 et 4.2).
#    S2 décroissances de q_x aux âges x >= 31 (x second âge du couple
#       (x-1, x)), comparées en entiers : d_x l_{x-1} < d_{x-1} l_x ; chaque
#       couple est classé par le critère exact de compatibilité avec un
#       arrondi au plus proche, (2 l_{x+1} - 1)(2 l_{x-1} - 1) <= (2 l_x + 1)^2
#       (égalité comptée compatible, et comptée à part).
#    S3 test joint, par génération, sur la fenêtre de max(30, premier âge à
#       valeur) au dernier âge où l_x >= 1 : existe-t-il des L_x dans
#       [l_x - 1/2 ; l_x + 1/2] avec log L_x concave ? Oui si et seulement si
#       la plus petite majorante concave M de lo_x = log(l_x - 1/2) vérifie
#       M <= hi_x = log(l_x + 1/2). M : enveloppe concave supérieure de lo
#       (chaîne monotone), interpolée entre ses sommets ; marge m_x = hi_x -
#       M_x aux âges qui ne sont pas des sommets (« aucun âge hors des
#       sommets » quand tous le sont : aucune marge à citer).
#         - Incompatibilité (m_x < -DELTA) : résultat exact, certifié par un
#           triplet témoin (i, x, j) de largeur j - i minimale, vérifié en
#           entiers exacts (entiers longs en base 10^4, ci-dessous) :
#           (2 l_i - 1)^(j-x) (2 l_j - 1)^(x-i) > (2 l_x + 1)^(j-i).
#           Un défaut sans témoin entier est un échec.
#         - Compatibilité (m_x > DELTA en tout âge) : approximation numérique
#           à marge certifiée (erreur de m_x de l'ordre de 1e-12 si log() est
#           juste à quelques ulps près : hypothèse sur la bibliothèque
#           mathématique, non vérifiée ici).
#         - |m_x| <= DELTA : indécis ; le script échoue en citant la cellule.
#       Contrôle croisé : tout couple incompatible de S2 est un défaut joint.
#    S4 médianes des rapports q_x / q_{x-1}, âges 53 à 70, sur les
#       générations 1940 à 2005 qui portent les âges x-1 à x+1 (minimum et
#       maximum joints) ; médiane de q_60 / q_58 sur les générations qui
#       portent les âges 58 à 61. Rapports en flottants (approximation
#       numérique), écrits à 4 décimales. q_{x-1} = 0 (l_{x-1} = l_x, admis) :
#       rapport infini ou NaN, écarté de la médiane, du minimum et du maximum
#       et signalé par le nombre et les générations écartés.
#
#  Témoin (--temoin) : grilles forgées dans un dossier temporaire, calculs à
#  la main ci-dessous (fonction temoin()) ; le script doit y trouver les
#  décomptes attendus (dont l'égalité du critère, q_x = q_{x-1}, l'absence
#  d'âge hors des sommets et les rapports non finis de S4), échouer sur un cas
#  indécis et refuser deux fichiers mal formés. Code de sortie non nul si un
#  cas du témoin n'est pas tenu.
#
#  SHA-256 : sha256_r_base.R, dans le dossier de ce script (#290).
#
#  Usage, depuis la racine du dépôt :
#    Rscript tests/contre_verification/tables/controles_coherence_generation.R \
#      inst/extdata/tables/tgf05.csv inst/extdata/tables/tgh05.csv
#    Rscript tests/contre_verification/tables/controles_coherence_generation.R --temoin
#  Échec : « ECHEC : … » sur la sortie d'erreur, code 1.
# -----------------------------------------------------------------------------

local({

DELTA <- 1e-9               # bande d'indécision du test joint
AGE_DECROISSANCE <- 31L     # premier âge x des couples (x-1, x) de S2
AGE_FENETRE <- 30L          # premier âge de la fenêtre du test joint
L_MAX <- 1e7                # l_x plus grand : produits de S1 et S2 exacts en doubles (< 2^53)
MEDIANES_GENERATIONS <- 1940:2005
MEDIANES_AGES <- 53:70
CELLULE <- "^(0|[1-9][0-9]{0,14}|-)$"

# Sorties en octets UTF-8, quelle que soit la locale (POSIX comprise) : les
# littéraux du script (UTF-8) sont écrits tels quels, sans conversion.
ecrire <- function(x, con = stdout()) writeLines(x, con, useBytes = TRUE)
# Un échec est une condition : le témoin l'attrape, le niveau principal sort
# avec le code 1.
echec <- function(msg) stop(structure(class = c("echec_controle", "error", "condition"),
                                      list(message = msg, call = NULL)))

# Plages compactes d'entiers triés : 1938-1944, 1946.
plages <- function(v) {
  v <- sort(unique(v))
  if (!length(v)) return("aucune")
  debut <- c(TRUE, diff(v) != 1L)
  g <- cumsum(debut)
  paste(vapply(split(v, g), function(s) if (length(s) == 1L) as.character(s) else
    sprintf("%d-%d", s[1L], s[length(s)]), ""), collapse = ", ")
}

# --- SHA-256 (FIPS 180-4) en R base ------------------------------------------
# Exemplaire unique : sha256_r_base.R, dans le dossier de ce script (issue #290).
# Le lanceur de R remplace chaque espace des arguments par « ~+~ » dans --file=.
script_ <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
if (length(script_) != 1L) echec("sha256_r_base.R : dossier du script introuvable (lancer par Rscript)")
sha_ <- file.path(dirname(script_), "sha256_r_base.R")
if (!file.exists(sha_)) echec(sprintf("%s : fichier absent", sha_))
source(sha_, local = TRUE)

# --- Entiers longs (base 10^4, chiffres de poids faible en tête) -------------
# Produits partiels < 10^8, sommes de colonnes < 10^8 x longueur : exacts en
# doubles. Suffisent au témoin entier de S3 quelle que soit la largeur.
BASE <- 10000
long_de <- function(n) {
  if (n < 0 || n != floor(n) || n >= 2^53) echec(sprintf("entier long : %s hors domaine", format(n)))
  r <- numeric(0)
  repeat { r <- c(r, n %% BASE); n <- n %/% BASE; if (n == 0) break }
  r
}
long_mul <- function(a, b) {
  r <- numeric(length(a) + length(b))
  for (i in seq_along(a)) {
    k <- i:(i + length(b) - 1L)
    r[k] <- r[k] + a[i] * b
  }
  for (k in seq_len(length(r) - 1L)) {
    r[k + 1L] <- r[k + 1L] + r[k] %/% BASE
    r[k] <- r[k] %% BASE
  }
  n <- length(r)
  while (n > 1L && r[n] == 0) n <- n - 1L
  r[seq_len(n)]
}
long_puis <- function(a, e) { r <- 1; for (k in seq_len(e)) r <- long_mul(r, a); r }
# Signe de a - b : -1, 0 ou 1.
long_cmp <- function(a, b) {
  if (length(a) != length(b)) return(if (length(a) > length(b)) 1L else -1L)
  for (k in rev(seq_along(a))) if (a[k] != b[k]) return(if (a[k] > b[k]) 1L else -1L)
  0L
}
long_chaine <- function(a) {
  n <- length(a)
  paste0(format(a[n], scientific = FALSE), paste(sprintf("%04d", as.integer(rev(a[-n]))), collapse = ""))
}
# Témoin entier du défaut au rang x (rangs dans le vecteur l) :
# (2 l_i - 1)^(j-x) (2 l_j - 1)^(x-i) > (2 l_x + 1)^(j-i).
temoin_entier <- function(l, i, x, j) {
  gauche <- long_mul(long_puis(long_de(2 * l[i] - 1), j - x), long_puis(long_de(2 * l[j] - 1), x - i))
  long_cmp(gauche, long_puis(long_de(2 * l[x] + 1), j - i)) > 0L
}

# --- Lecture d'un fichier de table au format 2 ----------------------------------
# Octets ASCII, LF, dernière ligne terminée ; en-tête age,<g_1>,…,<g_n>,
# générations et âges croissants et consécutifs ; cellule entière en chiffres
# seuls ou « - » ; au moins une valeur par ligne et par génération ; aucun
# « - » entre deux valeurs d'une génération ; l_x décroissants au sens large.
lire_grille <- function(chemin) {
  if (!file.exists(chemin)) echec(sprintf("%s : fichier absent", chemin))
  brut <- readBin(chemin, "raw", file.size(chemin))
  if (!length(brut) || brut[length(brut)] != as.raw(0x0a) || any(brut == as.raw(0x0d)))
    echec(sprintf("%s : fin de ligne (LF attendu, dernière ligne terminée)", chemin))
  if (any(brut > as.raw(0x7f))) echec(sprintf("%s : octet non ASCII", chemin))
  lignes <- strsplit(rawToChar(brut), "\n", fixed = TRUE)[[1L]]
  champs <- lapply(lignes, function(x) strsplit(paste0(x, ","), ",", fixed = TRUE)[[1L]])
  tete <- champs[[1L]]
  if (length(tete) < 2L || tete[1L] != "age" || !all(grepl("^[0-9]{4}$", tete[-1L])))
    echec(sprintf("%s : en-tête age,<générations> attendu", chemin))
  gens <- as.integer(tete[-1L])
  if (length(gens) > 1L && any(diff(gens) != 1L)) echec(sprintf("%s : générations non consécutives", chemin))
  corps <- champs[-1L]
  if (!length(corps)) echec(sprintf("%s : aucune ligne d'âge", chemin))
  larg <- vapply(corps, length, 0L)
  if (any(larg != length(tete))) echec(sprintf("%s : ligne %d de longueur anormale", chemin, which(larg != length(tete))[1L] + 1L))
  ages_txt <- vapply(corps, `[`, "", 1L)
  if (!all(grepl("^(0|[1-9][0-9]{0,2})$", ages_txt))) echec(sprintf("%s : âge mal formé", chemin))
  ages <- as.integer(ages_txt)
  if (length(ages) > 1L && any(diff(ages) != 1L)) echec(sprintf("%s : âges non consécutifs", chemin))
  cel <- do.call(rbind, lapply(corps, `[`, -1L))
  dim(cel) <- c(length(ages), length(gens))
  if (!all(grepl(CELLULE, cel))) {
    k <- which(!grepl(CELLULE, cel))[1L]
    echec(sprintf("%s : cellule mal formée « %s » (âge %d, génération %d)", chemin, cel[k],
                  ages[row(cel)[k]], gens[col(cel)[k]]))
  }
  L <- matrix(suppressWarnings(as.numeric(cel)), nrow(cel), ncol(cel))
  if (any(L > L_MAX, na.rm = TRUE)) echec(sprintf("%s : l_x supérieur à %s", chemin, format(L_MAX, scientific = FALSE)))
  if (any(rowSums(!is.na(L)) == 0L)) echec(sprintf("%s : ligne sans valeur (âge %d)", chemin, ages[which(rowSums(!is.na(L)) == 0L)[1L]]))
  for (j in seq_along(gens)) {
    v <- which(!is.na(L[, j]))
    if (!length(v)) echec(sprintf("%s : génération %d sans valeur", chemin, gens[j]))
    if (length(v) != v[length(v)] - v[1L] + 1L)
      echec(sprintf("%s : génération %d, « - » intercalé (âges %s)", chemin, gens[j],
                    plages(ages[setdiff(v[1L]:v[length(v)], v)])))
    if (length(v) > 1L && any(diff(L[v, j]) > 0))
      echec(sprintf("%s : génération %d, l_x croissant (âge %d)", chemin, gens[j], ages[v[which(diff(L[v, j]) > 0)[1L]] + 1L]))
  }
  list(chemin = chemin, sha = sha256(brut), ages = ages, gens = gens, L = L)
}

# --- Enveloppe concave supérieure (chaîne monotone) ------------------------------
# Rangs des sommets de la plus petite majorante concave de (x, y), x croissants.
enveloppe <- function(x, y) {
  h <- integer(0)
  for (k in seq_along(x)) {
    while (length(h) >= 2L) {
      o <- h[length(h) - 1L]; a <- h[length(h)]
      if ((x[a] - x[o]) * (y[k] - y[o]) - (y[a] - y[o]) * (x[k] - x[o]) >= 0) h <- h[-length(h)] else break
    }
    h <- c(h, k)
  }
  h
}

# --- Analyse d'une grille ---------------------------------------------------------
analyser <- function(g) {
  ages <- g$ages; gens <- g$gens; L <- g$L
  na <- length(ages); ng <- length(gens)
  rang <- function(a) a - ages[1L] + 1L
  sortie <- character(0)
  dire <- function(...) sortie <<- c(sortie, sprintf(...))
  dire("Fichier : %s", g$chemin)
  dire("SHA-256 : %s", g$sha)
  dire("Grille : %d générations (%d-%d), âges %d-%d", ng, gens[1L], gens[ng], ages[1L], ages[na])

  # S1. Structure.
  prem <- vapply(seq_len(ng), function(j) ages[min(which(!is.na(L[, j])))], 0L)
  dern <- vapply(seq_len(ng), function(j) ages[max(which(!is.na(L[, j])))], 0L)
  dire("S1. Structure")
  cle <- sprintf("%d-%d", prem, dern)
  for (k in unique(cle)) dire("  âges à valeur %s : générations %s", k, plages(gens[cle == k]))
  rad <- vapply(seq_len(ng), function(j) L[rang(prem[j]), j], 0)
  dire("  l_x = 100000 au premier âge à valeur : %d générations sur %d%s", sum(rad == 100000), ng,
       if (any(rad != 100000)) sprintf(" (autres : %s)", plages(gens[rad != 100000])) else "")
  dire("  « - » intercalé : aucun ; l_x décroissants au sens large : oui (refus sinon, à la lecture)")
  dire("  l_x nuls : %d", sum(L == 0, na.rm = TRUE))
  # Cellules où q_x est défini : l_x >= 1 et l_{x+1} valeur.
  lx <- L[-na, , drop = FALSE]; lx1 <- L[-1L, , drop = FALSE]
  def <- !is.na(lx) & lx >= 1 & !is.na(lx1)
  cell_age <- matrix(ages[-na], na - 1L, ng); cell_gen <- matrix(gens, na - 1L, ng, byrow = TRUE)
  un <- def & lx1 == 0
  dire("  q_x = 1 : %d%s", sum(un), if (any(un)) sprintf(" (âges %s ; générations %s)", plages(cell_age[un]), plages(cell_gen[un])) else "")
  egaux <- def & lx1 == lx
  dire("  l_x = l_{x+1} > 0 : %d%s", sum(egaux),
       if (any(egaux)) sprintf(" (%s)", paste(sprintf("%d à %d ans", cell_gen[egaux], cell_age[egaux])[order(cell_gen[egaux], cell_age[egaux])], collapse = ", ")) else "")
  # Maximum de q_x < 1, en fractions exactes (produits < 10^14).
  cand <- which(def & lx1 > 0)
  cand <- cand[order(cell_gen[cand], cell_age[cand])]
  max_q <- NULL
  if (length(cand)) {
    dd <- lx[cand] - lx1[cand]; ll <- lx[cand]
    best <- 1L; ex <- 1L
    for (k in seq_along(cand)[-1L]) {
      s <- dd[k] * ll[best] - dd[best] * ll[k]
      if (s > 0) { best <- k; ex <- k } else if (s == 0) ex <- c(ex, k)
    }
    pgcd <- function(a, b) { while (b != 0) { t <- a %% b; a <- b; b <- t }; a }
    p <- pgcd(dd[best], ll[best])
    max_q <- sprintf("%s/%s", format(dd[best] / p, scientific = FALSE), format(ll[best] / p, scientific = FALSE))
    dire("  maximum de q_x < 1 : %s, en %d cellule(s) : %s", max_q, length(ex),
         paste(sprintf("%d à %d ans (l_x = %s, l_{x+1} = %s)", cell_gen[cand[ex]], cell_age[cand[ex]],
                       format(lx[cand[ex]], scientific = FALSE), format(lx1[cand[ex]], scientific = FALSE)), collapse = ", "))
  }

  # S2. Décroissances de q_x aux âges x >= 31, couple (x-1, x).
  couples <- list()
  for (j in seq_len(ng)) for (a in ages[ages >= max(AGE_DECROISSANCE, ages[1L] + 1L) & ages < ages[na]]) {
    r <- rang(a)
    l0 <- L[r - 1L, j]; l1 <- L[r, j]; l2 <- L[r + 1L, j]
    if (is.na(l0) || is.na(l1) || is.na(l2) || l0 < 1 || l1 < 1) next
    if ((l1 - l2) * l0 < (l0 - l1) * l1) {
      gauche <- (2 * l2 - 1) * (2 * l0 - 1); droite <- (2 * l1 + 1)^2
      couples[[length(couples) + 1L]] <- data.frame(gen = gens[j], age = a, compatible = gauche <= droite,
                                                    egalite = gauche == droite)
    }
  }
  cp <- if (length(couples)) do.call(rbind, couples) else data.frame(gen = integer(0), age = integer(0), compatible = logical(0), egalite = logical(0))
  dire("S2. Décroissances de q_x (x >= %d) : %d couples, %d compatibles, %d incompatibles ; égalités du critère : %d",
       AGE_DECROISSANCE, nrow(cp), sum(cp$compatible), sum(!cp$compatible), sum(cp$egalite))
  for (a in sort(unique(cp$age))) {
    s <- cp[cp$age == a, ]
    dire("  %d ans : %d couples ; compatibles %d (%s) ; incompatibles %d (%s)", a, nrow(s),
         sum(s$compatible), plages(s$gen[s$compatible]), sum(!s$compatible), plages(s$gen[!s$compatible]))
  }

  # S3. Test joint.
  defauts <- list(); indecis <- character(0); min_m <- Inf; min_cell <- ""; min_pos <- Inf; pos_cell <- ""
  for (j in seq_len(ng)) {
    v <- which(!is.na(L[, j]) & L[, j] >= 1)
    a0 <- max(AGE_FENETRE, prem[j]); r <- v[ages[v] >= a0]
    if (length(r) < 3L) next
    l <- L[r, j]; x <- ages[r]
    lo <- log(l - 0.5); hi <- log(l + 0.5)
    h <- enveloppe(x, lo)
    M <- approx(x[h], lo[h], xout = x)$y
    m <- hi - M
    hors <- setdiff(seq_along(x), h)
    if (!length(hors)) next
    k <- hors[which.min(abs(m[hors]))]
    if (abs(m[k]) < min_m) { min_m <- abs(m[k]); min_cell <- sprintf("%d à %d ans", gens[j], x[k]) }
    # Plus petite marge positive : celle qui porte le statut des compatibilités.
    pos <- hors[m[hors] > 0]
    if (length(pos)) {
      k <- pos[which.min(m[pos])]
      if (m[k] < min_pos) { min_pos <- m[k]; pos_cell <- sprintf("%d à %d ans", gens[j], x[k]) }
    }
    for (k in hors[abs(m[hors]) <= DELTA]) indecis <- c(indecis, sprintf("%d à %d ans (m = %.3e)", gens[j], x[k], m[k]))
    for (k in hors[m[hors] < -DELTA]) {
      tem <- NULL
      for (w in 2:(length(x) - 1L)) {
        for (i in max(1L, k - w + 1L):min(k - 1L, length(x) - w)) {
          if (temoin_entier(l, i, k, i + w)) { tem <- c(i, i + w); break }
        }
        if (!is.null(tem)) break
      }
      if (is.null(tem)) echec(sprintf("%s : génération %d, âge %d : défaut en flottants sans témoin entier", g$chemin, gens[j], x[k]))
      defauts[[length(defauts) + 1L]] <- data.frame(gen = gens[j], age = x[k], i = x[tem[1L]], j = x[tem[2L]])
    }
  }
  if (length(indecis)) echec(sprintf("%s : test joint indécis (|m_x| <= %g) : %s", g$chemin, DELTA, paste(indecis, collapse = ", ")))
  df <- if (length(defauts)) do.call(rbind, defauts) else data.frame(gen = integer(0), age = integer(0), i = integer(0), j = integer(0))
  # Contrôle croisé : un couple incompatible est un défaut joint au même âge.
  inc <- cp[!cp$compatible, ]
  manque <- !paste(inc$gen, inc$age) %in% paste(df$gen, df$age)
  if (any(manque)) echec(sprintf("%s : couple incompatible sans défaut joint (%d à %d ans)", g$chemin, inc$gen[manque][1L], inc$age[manque][1L]))
  porteurs <- sum(vapply(seq_len(ng), function(j) sum(!is.na(L[, j]) & L[, j] >= 1 & ages >= AGE_FENETRE) >= 3L, NA))
  # Aucun âge hors des sommets (enveloppe égale à la chaîne) : pas de marge à
  # citer, ni « Inf () » ni valeur fictive.
  dire("S3. Test joint : %d générations en défaut sur %d testées (fenêtre de max(%d, premier âge) au dernier âge où l_x >= 1) ; indécis : 0 ; min |m_x| hors sommets : %s",
       length(unique(df$gen)), porteurs, AGE_FENETRE,
       if (is.finite(min_m)) sprintf("%.1e (%s)", min_m, min_cell) else "aucun âge hors des sommets")
  dire("  min m_x > 0 hors sommets : %s", if (is.finite(min_pos)) sprintf("%.2e (%s)", min_pos, pos_cell) else "aucun")
  for (a in sort(unique(df$age))) {
    # Générations dont la fenêtre porte les âges a-1 à a+1 (l >= 1, âges >= 30).
    n_a <- sum(vapply(seq_len(ng), function(j) {
      r <- rang((a - 1L):(a + 1L))
      a - 1L >= AGE_FENETRE && all(r >= 1L & r <= na) && all(!is.na(L[r, j]) & L[r, j] >= 1)
    }, NA))
    dire("  âge en défaut %d : %d générations sur les %d qui portent les âges %d à %d (%s)", a, sum(df$age == a), n_a,
         a - 1L, a + 1L, plages(df$gen[df$age == a]))
  }
  tem <- sprintf("%d-%d", df$i, df$j)
  for (t in sort(unique(tem))) dire("  témoin entier %s (largeur %d) : %d défaut(s), générations %s", t,
                                    df$j[tem == t][1L] - df$i[tem == t][1L], sum(tem == t), plages(df$gen[tem == t]))
  seul <- setdiff(unique(df$gen), inc$gen)
  dire("  générations en défaut joint, compatibles couple par couple : %s", plages(seul))

  # S4. Médianes des rapports q_x / q_{x-1}.
  dire("S4. Rapports q_x / q_{x-1}, générations %d-%d qui portent les âges x-1 à x+1 (médiane [min ; max])",
       MEDIANES_GENERATIONS[1L], MEDIANES_GENERATIONS[length(MEDIANES_GENERATIONS)])
  q <- function(a, j) { r <- rang(a); (L[r, j] - L[r + 1L, j]) / L[r, j] }
  porte <- function(a, j) { r <- rang(a); r >= 1L && r <= na && !is.na(L[r, j]) && L[r, j] >= 1 }
  jj <- which(gens %in% MEDIANES_GENERATIONS)
  for (a in MEDIANES_AGES) {
    if (a - 1L < ages[1L] || a + 1L > ages[na]) next
    sel <- jj[vapply(jj, function(j) porte(a - 1L, j) && porte(a, j) && !is.na(L[rang(a + 1L), j]), NA)]
    if (!length(sel)) next
    rr <- vapply(sel, function(j) q(a, j) / q(a - 1L, j), 0)
    # q_{x-1} = 0 (l_{x-1} = l_x, admis par le format) : rapport infini (q_x > 0)
    # ou NaN (q_x = 0), écarté de la médiane et du minimum et maximum, signalé.
    fini <- is.finite(rr)
    nf <- if (all(fini)) "" else sprintf(" ; %d rapport(s) non fini(s) (q_{x-1} nul) écarté(s) : générations %s", sum(!fini), plages(gens[sel[!fini]]))
    if (!any(fini)) { dire("  %d ans : %d générations, aucun rapport fini%s", a, length(sel), nf); next }
    dire("  %d ans : %d générations, %.4f [%.4f ; %.4f]%s", a, length(sel), median(rr[fini]), min(rr[fini]), max(rr[fini]), nf)
  }
  if (58L >= ages[1L] && 62L <= ages[na] + 1L) {
    sel <- jj[vapply(jj, function(j) all(vapply(58:60, porte, NA, j = j)) && !is.na(L[rang(61L), j]), NA)]
    if (length(sel)) {
      rr <- vapply(sel, function(j) q(60L, j) / q(58L, j), 0)
      fini <- is.finite(rr)
      nf <- if (all(fini)) "" else sprintf(" ; %d rapport(s) non fini(s) (q_58 nul) écarté(s) : générations %s", sum(!fini), plages(gens[sel[!fini]]))
      dire("  q_60 / q_58 : %d générations (âges 58 à 61), %s%s", length(sel),
           if (any(fini)) sprintf("médiane %.4f", median(rr[fini])) else "aucun rapport fini", nf)
    }
  }
  list(sortie = sortie, couples = cp, defauts = df, max_q = max_q, min_m = min_m, min_pos = min_pos)
}

# --- Témoin ---------------------------------------------------------------------
# Grilles forgées, vérifiées à la main en entiers (correctif d'actuary-
# approfondi, https://github.com/Gerard-Garey/outil_tables/issues/279#issuecomment-6892068057).
#
#  T1, âges 30 à 33, générations 2001 à 2003 :
#    2001 : 1000, 990, 985, -   couple (30, 31) : décroît, 5 x 1000 = 5 000 <
#           10 x 990 = 9 900 ; incompatible, (2 x 985 - 1)(2 x 1000 - 1) =
#           1969 x 1999 = 3 936 031 > (2 x 990 + 1)^2 = 1981^2 = 3 924 361 ;
#           défaut joint à 31 ans, témoin 30-32 (largeur 2).
#    2002 : 1000, 985, 970, 957 couple (30, 31) : ne décroît pas, 15 x 1000 =
#           15 000 >= 15 x 985 = 14 775 ; couple (31, 32) : décroît, 13 x 985 =
#           12 805 < 15 x 970 = 14 550, compatible, 1913 x 1969 = 3 766 697 <=
#           1941^2 = 3 767 481 ; défaut joint à 32 ans seulement, témoin 30-33
#           (largeur 3) : 1999 x 1913^2 = 7 315 478 431 > 1941^3 =
#           7 312 680 621 ; à 31 ans, aucun témoin : (30, 31, 32) est le couple
#           compatible 1939 x 1999 = 3 876 061 <= 1971^2 = 3 884 841, et
#           (30, 31, 33) donne 1999^2 x 1913 = 7 644 349 913 <= 1971^3 =
#           7 657 021 611.
#    2003 : 1000, 990, 981, -   couple (30, 31) : décroît, 9 x 1000 = 9 000 <
#           10 x 990 = 9 900 ; compatible, 1961 x 1999 = 3 920 039 <= 1981^2 =
#           3 924 361 ; aucun défaut joint (fenêtre de trois âges).
#    Attendu : 3 couples, 2 compatibles, 1 incompatible, 0 égalité ; défauts
#    joints 2001 à 31 ans (30-32) et 2002 à 32 ans (30-33) ; défaut joint
#    seulement : 2002 ; maximum de q_x < 1 : 3/197, en 2002 à 31 ans
#    (2002 : q_30 = 15/1000 = 3/200, q_31 = 15/985 = 3/197, q_32 = 13/970 ;
#    2001 : 1/100, 1/198 ; 2003 : 1/100, 1/110 ; 3 x 200 = 600 > 3 x 197 =
#    591, 15 x 970 = 14 550 > 13 x 985 = 12 805).
#  T2 (égalité, indécis) : âges 30 à 32, génération 2001 : 13, 7, 5 ; couple
#    (30, 31) : décroît, 2 x 13 = 26 < 6 x 7 = 42 ; égalité du critère, 9 x 25
#    = 225 = 15^2 ; m_31 = 0 en réels (log 7,5 = (log 12,5 + log 4,5) / 2,
#    car 12,5 x 4,5 = 56,25 = 7,5^2) : le script doit échouer (indécis).
#  T3 et T4 (refus) : « - » intercalé ; l_x croissant.
#  T5 (égalité du critère sans indécision ; #290, C1) : âges 30 à 33, génération
#    2001 : 13, 7, 5, 4. Couple (30, 31) : décroît, 2 x 13 = 26 < 6 x 7 = 42 ;
#    égalité du critère, 9 x 25 = 225 = 15^2, comptée compatible et à part ;
#    couple (31, 32) : décroît, 1 x 7 = 7 < 2 x 5 = 10 ; compatible, 7 x 13 = 91
#    <= 11^2 = 121, sans égalité. Attendu : 2 couples (31 et 32 ans), 2
#    compatibles, 0 incompatible, 1 égalité (un `<` au lieu de `<=` donnerait 1
#    compatible et 1 incompatible). Test joint : 31 ans n'est pas un sommet de
#    l'enveloppe concave de log(l - 1/2) (chaîne 30, 33) ; défaut joint à 31 ans,
#    témoin 30-33 (largeur 3) : 25^2 x 7 = 4 375 > 15^3 = 3 375 (le triplet
#    30-32 donne 9 x 25 = 225 = 15^2, sans dépassement) ; aucun défaut à 32 ans.
#    Maximum de q_x < 1 : 6/13 (q_30 ; q_31 = 2/7 et q_32 = 1/5, 6 x 7 = 42 >
#    2 x 13 = 26).
#  T6 (q_x = q_{x-1} ; #290, C2) : âges 30 à 32, génération 2001 : 400, 200,
#    100 ; q_30 = q_31 = 1/2 ; le couple (30, 31) ne décroît pas (strictement),
#    100 x 400 = 40 000 = 200 x 200 : 0 couple (un `<=` au lieu de `<` en
#    compterait un). Maximum de q_x < 1 : 1/2, en 2 cellules (30 et 31 ans).
#    L'enveloppe de log(l - 1/2) est la chaîne même (pente de log 199,5 / 399,5
#    à log 99,5 / 199,5 décroissante) : aucun âge hors des sommets, la sortie
#    de S3 le dit (et n'écrit ni « Inf » ni parenthèses vides ; #290, C3).
#  T7 (rapports non finis en S4 ; #290, C3) : âges 52 à 56, génération 2001 :
#    1000, 1000, 1000, 990, 980. 53 ans : q_53 = q_52 = 0, rapport 0 / 0 = NaN ;
#    54 ans : q_54 = 10 / 1000, q_53 = 0, rapport infini ; 55 ans : q_55 =
#    10 / 990, q_54 = 1 / 100, rapport 1,0101. Attendu : 53 et 54 ans, « aucun
#    rapport fini », un rapport non fini écarté (génération 2001) ; 55 ans,
#    1,0101 [1,0101 ; 1,0101], sans mention de rapport non fini.
#  T8 (rapport q_60 / q_58 non fini ; #290, reprise de l'audit, m2) : âges 57 à
#    61, générations 2001 et 2002 : 2001 : 1000, 900, 900, 880, 850 (q_58 = 0 ;
#    q_60 = 30 / 880 : rapport infini) ; 2002 : 1000, 900, 880, 850, 800 (q_58 =
#    20 / 900, q_60 = 50 / 850, rapport 45 000 / 17 000 = 2,6471). Attendu :
#    « q_60 / q_58 : 2 générations (âges 58 à 61), médiane 2.6471 ; 1 rapport(s)
#    non fini(s) (q_58 nul) écarté(s) : générations 2001 ». Génération 2001
#    seule : « aucun rapport fini » et la même mention.
temoin <- function() {
  dossier <- tempfile("controles_coherence_temoin_")
  dir.create(dossier)
  ici <- setwd(dossier)  # chemins relatifs : sortie du témoin indépendante du dossier temporaire
  on.exit({ setwd(ici); unlink(dossier, recursive = TRUE) }, add = TRUE)
  forger <- function(nom, texte) {
    f <- nom
    con <- file(f, "wb"); writeBin(charToRaw(texte), con); close(con)
    f
  }
  ok <- TRUE
  verifier <- function(libelle, cond) {
    ecrire(sprintf("  %s : %s", if (isTRUE(cond)) "tenu" else "NON TENU", libelle))
    if (!isTRUE(cond)) ok <<- FALSE
  }
  echoue <- function(f, motif) {
    m <- tryCatch({ analyser(lire_grille(f)); "" }, echec_controle = function(e) conditionMessage(e))
    grepl(motif, m, fixed = TRUE)
  }
  ecrire("Témoin")
  # Entiers longs : valeurs calculées à la main.
  verifier("entier long 1999 x 1913^2 = 7315478431",
           long_chaine(long_mul(long_de(1999), long_puis(long_de(1913), 2L))) == "7315478431")
  verifier("entier long 1941^3 = 7312680621", long_chaine(long_puis(long_de(1941), 3L)) == "7312680621")
  verifier("entier long 200001^4 = 1600032000240000800001 (> 2^53)",
           long_chaine(long_puis(long_de(200001), 4L)) == "1600032000240000800001")
  f1 <- forger("t1.csv", "age,2001,2002,2003\n30,1000,1000,1000\n31,990,985,990\n32,985,970,981\n33,-,957,-\n")
  r <- analyser(lire_grille(f1))
  for (x in r$sortie) ecrire(paste0("    ", x))
  cp <- r$couples; df <- r$defauts
  verifier("T1 : 3 couples décroissants, 2001 et 2003 à 31 ans, 2002 à 32 ans",
           identical(paste(cp$gen, cp$age), c("2001 31", "2002 32", "2003 31")))
  verifier("T1 : seul 2001 à 31 ans incompatible ; 0 égalité",
           identical(cp$compatible, c(FALSE, TRUE, TRUE)) && !any(cp$egalite))
  verifier("T1 : défauts joints 2001 à 31 ans (témoin 30-32), 2002 à 32 ans (témoin 30-33)",
           identical(paste(df$gen, df$age, df$i, df$j), c("2001 31 30 32", "2002 32 30 33")))
  verifier("T1 : maximum de q_x < 1 égal à 3/197", identical(r$max_q, "3/197"))
  f2 <- forger("t2.csv", "age,2001\n30,13\n31,7\n32,5\n")
  verifier("T2 : égalité du critère par couple, test joint indécis, échec", echoue(f2, "test joint indécis"))
  f3 <- forger("t3.csv", "age,2001,2002\n30,1000,1000\n31,-,990\n32,980,980\n")
  verifier("T3 : « - » intercalé refusé", echoue(f3, "intercalé"))
  f4 <- forger("t4.csv", "age,2001\n30,1000\n31,990\n32,995\n")
  verifier("T4 : l_x croissant refusé", echoue(f4, "l_x croissant"))
  # T5 : égalité du critère et sens de `<=`, sans indécision (C1).
  f5 <- forger("t5.csv", "age,2001\n30,13\n31,7\n32,5\n33,4\n")
  r5 <- analyser(lire_grille(f5))
  for (x in r5$sortie) ecrire(paste0("    ", x))
  verifier("T5 : 2 couples décroissants, à 31 et 32 ans", identical(paste(r5$couples$gen, r5$couples$age), c("2001 31", "2001 32")))
  verifier("T5 : 2 compatibles, 0 incompatible, 1 égalité du critère (couple 31 ans, comptée compatible)",
           identical(r5$couples$compatible, c(TRUE, TRUE)) && identical(r5$couples$egalite, c(TRUE, FALSE)))
  verifier("T5 : défaut joint à 31 ans seul, témoin 30-33", identical(paste(r5$defauts$gen, r5$defauts$age, r5$defauts$i, r5$defauts$j), "2001 31 30 33"))
  verifier("T5 : maximum de q_x < 1 égal à 6/13", identical(r5$max_q, "6/13"))
  verifier("T5 : la sortie de S2 compte 2 compatibles, 0 incompatible, 1 égalité",
           any(grepl("2 couples, 2 compatibles, 0 incompatibles ; égalités du critère : 1", r5$sortie, fixed = TRUE)))
  # T6 : q_x = q_{x-1}, couple non décroissant ; aucun âge hors des sommets (C2, C3).
  f6 <- forger("t6.csv", "age,2001\n30,400\n31,200\n32,100\n")
  r6 <- analyser(lire_grille(f6))
  for (x in r6$sortie) ecrire(paste0("    ", x))
  verifier("T6 : q_x = q_{x-1} (l = 400, 200, 100) : aucun couple décroissant", nrow(r6$couples) == 0L)
  verifier("T6 : maximum de q_x < 1 égal à 1/2, en 2 cellules", identical(r6$max_q, "1/2") &&
             any(grepl("maximum de q_x < 1 : 1/2, en 2 cellule(s)", r6$sortie, fixed = TRUE)))
  verifier("T6 : S3 sans âge hors des sommets, sans « Inf » ni parenthèses vides",
           any(grepl("min |m_x| hors sommets : aucun âge hors des sommets", r6$sortie, fixed = TRUE)) &&
             any(grepl("  min m_x > 0 hors sommets : aucun", r6$sortie, fixed = TRUE)) &&
             !any(grepl("Inf|\\(\\)", r6$sortie)))
  # T7 : rapports non finis de S4, écartés et signalés (C3).
  f7 <- forger("t7.csv", "age,2001\n52,1000\n53,1000\n54,1000\n55,990\n56,980\n")
  r7 <- analyser(lire_grille(f7))
  for (x in r7$sortie) ecrire(paste0("    ", x))
  s4 <- r7$sortie[-seq_len(grep("^S4[.]", r7$sortie))]  # lignes de S4, la dernière section
  verifier("T7 : S4, 53 et 54 ans sans rapport fini (NaN, infini), 55 ans à 1,0101",
           identical(s4, c("  53 ans : 1 générations, aucun rapport fini ; 1 rapport(s) non fini(s) (q_{x-1} nul) écarté(s) : générations 2001",
                           "  54 ans : 1 générations, aucun rapport fini ; 1 rapport(s) non fini(s) (q_{x-1} nul) écarté(s) : générations 2001",
                           "  55 ans : 1 générations, 1.0101 [1.0101 ; 1.0101]")))
  verifier("T7 : S4 n'écrit ni NaN ni Inf ni NA", !any(grepl("NaN|Inf|NA", s4)))
  # T8 : q_60 / q_58, rapport non fini écarté et signalé (m2).
  f8 <- forger("t8.csv", "age,2001,2002\n57,1000,1000\n58,900,900\n59,900,880\n60,880,850\n61,850,800\n")
  s8 <- analyser(lire_grille(f8))$sortie
  for (x in s8[grep("q_60 / q_58", s8, fixed = TRUE)]) ecrire(paste0("    ", x))
  verifier("T8 : q_60 / q_58, médiane des rapports finis, un rapport infini écarté (2001)",
           identical(s8[grep("q_60 / q_58", s8, fixed = TRUE)],
                     "  q_60 / q_58 : 2 générations (âges 58 à 61), médiane 2.6471 ; 1 rapport(s) non fini(s) (q_58 nul) écarté(s) : générations 2001"))
  f8b <- forger("t8b.csv", "age,2001\n57,1000\n58,900\n59,900\n60,880\n61,850\n")
  s8b <- analyser(lire_grille(f8b))$sortie
  verifier("T8 : q_60 / q_58, aucun rapport fini",
           identical(s8b[grep("q_60 / q_58", s8b, fixed = TRUE)],
                     "  q_60 / q_58 : 1 générations (âges 58 à 61), aucun rapport fini ; 1 rapport(s) non fini(s) (q_58 nul) écarté(s) : générations 2001"))
  ok
}

# --- Niveau principal ---------------------------------------------------------------
args <- commandArgs(trailingOnly = TRUE)
tryCatch({
  ecrire(sprintf("controles_coherence_generation.R (%s)", R.version.string))
  if (identical(args, "--temoin")) {
    if (!temoin()) echec("témoin non tenu")
    ecrire("OK : témoin tenu")
  } else {
    if (!length(args) || any(startsWith(args, "--"))) echec("usage : controles_coherence_generation.R <fichier.csv> [...] | --temoin")
    for (f in args) { ecrire(""); ecrire(analyser(lire_grille(f))$sortie) }
  }
}, echec_controle = function(e) {
  ecrire(paste0("ECHEC : ", conditionMessage(e)), stderr())
  quit(save = "no", status = 1L)
})

})
