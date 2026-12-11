# -----------------------------------------------------------------------------
#  tests/unitaires/test_niveau_homogeneite.R : niveau asymptotique prévu du
#  test global d'homogénéité quand des contrats d'une même tête se
#  recouvrent (issue #402, critère 1 ; spécification d'actuary-approfondi,
#  commentaire 7406006429 de #402, § 1, tests (i) à (vii) : NH1 à NH7 ;
#  NH8 ; NH9 et NH10 : constats 1 et 2 de l'audit léger de la reprise)
#
#  Aides : tests/mesures/outils_niveau_homogeneite.R (ASCII seul), chargées
#  par sys.source() ; aucune fonction du package (outil de constat hors
#  moteur), hors matrices_homogeneite() qui passe par construire_table().
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - résultat exact (algèbre des moments de la spécification, § 1) : valeurs
#    propres en forme close des cas (i) à (v), comparées à 1e-10 (arithmétique
#    flottante) ;
#  - approximation numérique à tolérance déclarée : niveaux (forme close
#    1e-8, convolution et Imhof 1e-6 contre alpha, recoupement Imhof /
#    convolution ou forme close 1e-7) ;
#  - identité exacte (identical(), ou 1e-12 pour une somme) : matrices E
#    et G sur des jeux écrits à la main (NH8, NH9) ;
#  - refus et recoupement (NH10) : messages des stop(), avertissement et NA
#    d'Imhof sous une panne simulée.
#  Aucun aléa : aucune graine.
# -----------------------------------------------------------------------------

sys.source(file.path(RACINE, "tests", "mesures", "outils_niveau_homogeneite.R"), envir = environment())

tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], unlist(l[!k]), collapse = " ; ") }
ALPHA <- 0.05

# G d'une liste de cellules : diag(E_c) plus, pour chaque paire (a, b, o),
# o (e_a e_b' + e_b e_a').
matrice_g <- function(E, paires) {
  K <- nrow(E); S <- ncol(E)
  G <- array(0, c(K, S, S))
  for (c in seq_len(K)) {
    G[c, , ] <- diag(E[c, ], S)
    for (p in paires[[c]]) {
      G[c, p[1L], p[2L]] <- G[c, p[1L], p[2L]] + p[3L]
      G[c, p[2L], p[1L]] <- G[c, p[2L], p[1L]] + p[3L]
    }
  }
  G
}
seg <- function(E) { colnames(E) <- paste0("s", seq_len(ncol(E))); E }

verifier("NH1 (i) G = diag(E), aucun recouvrement : lambda identiquement 1 (résultat exact, 1e-10) ; niveau = alpha, forme close à deux segments (1e-8), convolution et Imhof à trois segments (1e-6) (mutation : P_c G_c P_c' remplacé par G_c)", {
  E2 <- seg(rbind(c(10, 4), c(7, 9), c(1, 30)))
  E3 <- seg(rbind(c(10, 4, 3), c(7, 9, 1), c(1, 30, 12), c(5, 5, 5)))
  mu2 <- c(0.01, 0.02, 0.05); mu3 <- c(0.01, 0.02, 0.05, 0.1)
  n2 <- niveau_asymptotique(E2, matrice_g(E2, vector("list", 3L)), mu2, ALPHA)
  n3 <- niveau_asymptotique(E3, matrice_g(E3, vector("list", 4L)), mu3, ALPHA)
  tous(list(lambda2 = proche(n2$lambda, 1, rel = 0, abs = 1e-10), lambda3 = proche(n3$lambda, c(1, 1), rel = 0, abs = 1e-10),
            methode2 = identical(n2$methode, "forme_close"), niveau2 = proche(n2$niveau, ALPHA, rel = 0, abs = 1e-8),
            methode3 = identical(n3$methode, "convolution"), niveau3 = proche(n3$niveau, ALPHA, rel = 0, abs = 1e-6),
            imhof3 = proche(n3$niveau_imhof, ALPHA, rel = 0, abs = 1e-6)))
})

verifier("NH2 (ii) têtes (1, 1, 0) et (0, 0, 1), recouvrement complet, parts égales dans s1 et s2 (E = (a, a, b), O_12 = a) : lambda_1 = 1 + pi_3, lambda_2 = 0 (résultat exact, 1e-10) ; niveau en forme close sur lambda_1 (mutation : lambda nuls gardés dans la méthode, convolution sur lambda_2 = 0)", {
  a <- 4; b <- 7
  E <- seg(rbind(c(a, a, b)))
  n <- niveau_asymptotique(E, matrice_g(E, list(list(c(1, 2, a)))), 0.03, ALPHA)
  p3 <- b / (2 * a + b)
  tous(list(lambda = proche(n$lambda, c(1 + p3, 0), rel = 0, abs = 1e-10), methode = identical(n$methode, "forme_close"),
            niveau = proche(n$niveau, stats::pchisq(stats::qchisq(1 - ALPHA, 2) / (1 + p3), 1, lower.tail = FALSE),
                            rel = 0, abs = 1e-12)))
})

verifier("NH3 (iii) têtes (2, 1) d'exposition a et (0, 1) d'exposition b, recouvrement complet (E = (2a, a + b), G_11 = 4a, G_12 = 2a) : lambda = 2b / (3a + b) (résultat exact, 1e-10) ; a = 1, b = 3 donne lambda = 1, a = 2, b = 1 donne 2/7 (mutation : E[V] sans le terme - pi_c pi_c')", {
  l <- function(a, b) {
    E <- seg(rbind(c(2 * a, a + b)))
    niveau_asymptotique(E, matrice_g(E, list(list(c(1, 1, a), c(1, 2, a), c(1, 2, a)))), 0.02, ALPHA)$lambda
  }
  tous(list(un = proche(l(1, 3), 1, rel = 0, abs = 1e-10), deux_septiemes = proche(l(2, 1), 2 / 7, rel = 0, abs = 1e-10),
            general = proche(l(1.5, 4), 2 * 4 / (3 * 1.5 + 4), rel = 0, abs = 1e-10)))
})

verifier("NH4 (iv) (E2) têtes (1, 1) d'exposition a, (1, 0) et (0, 1) d'expositions b1 et b2 : lambda = 1 - 2a / S, S = 2a + b1 + b2 (résultat exact, 1e-10) (mutation : P_c G_c P_c au lieu de P_c G_c P_c')", {
  a <- 3; b1 <- 5; b2 <- 2
  E <- seg(rbind(c(a + b1, a + b2)))
  n <- niveau_asymptotique(E, matrice_g(E, list(list(c(1, 2, a)))), 0.04, ALPHA)
  proche(n$lambda, 1 - 2 * a / (2 * a + b1 + b2), rel = 0, abs = 1e-10)
})

verifier("NH5 (v) cas (ii) à parts variables selon la cellule (E_c = (a_c, a_c, b_c), mu_c variable) : lambda_1 = somme w_c (1 + pi_3c) / somme w_c, w_c = mu_c S_c pi_3c (1 - pi_3c), lambda_2 = 0 (résultat exact, 1e-10) ; part_s3() rend la part pondérée somme w_c pi_3c / somme w_c (mutation : E[V] sans mu_c)", {
  a <- c(4, 2, 6, 1); b <- c(1, 5, 6, 9); mu <- c(0.01, 0.03, 0.02, 0.08)
  E <- seg(cbind(a, a, b))
  n <- niveau_asymptotique(E, matrice_g(E, lapply(a, function(x) list(c(1, 2, x)))), mu, ALPHA)
  S <- 2 * a + b; p3 <- b / S; w <- mu * S * p3 * (1 - p3)
  tous(list(lambda = proche(n$lambda, c(sum(w * (1 + p3)) / sum(w), 0), rel = 0, abs = 1e-10),
            part = proche(part_s3(E, mu), c(sum(b) / sum(S), sum(w * p3) / sum(w)), rel = 0, abs = 1e-12)))
})

# Cas général à trois segments, recouvrements partiels dans les deux sens.
E_GEN <- seg(rbind(c(10, 4, 3), c(7, 9, 1), c(1, 30, 12), c(5, 5, 5)))
G_GEN <- matrice_g(E_GEN, list(list(c(1, 2, 2), c(1, 1, 1)), list(c(2, 3, 0.5)), list(c(1, 3, 1), c(2, 2, 3)), list()))
MU_GEN <- c(0.01, 0.02, 0.05, 0.1)

verifier("NH6 (vi) invariance au segment de référence : lambda identiques à 1e-10 pour les références s1, s2 et s3 (résultat exact en arithmétique exacte) ; référence par défaut au plus grand attendu (s2) (mutation : P_c pris égal à I)", {
  l <- lapply(1:3, function(r) niveau_asymptotique(E_GEN, G_GEN, MU_GEN, ALPHA, reference = r)$lambda)
  d <- niveau_asymptotique(E_GEN, G_GEN, MU_GEN, ALPHA)
  tous(list(r2 = proche(l[[2L]], l[[1L]], rel = 0, abs = 1e-10), r3 = proche(l[[3L]], l[[1L]], rel = 0, abs = 1e-10),
            defaut = identical(d$reference, "s2"), deux = length(d$lambda) == 2L && all(d$lambda > 0)))
})

verifier("NH7 (vii) recoupement des approximations numériques : Imhof contre convolution (deux lambda > 0, cas NH6 et lambda = (1,3164 ; 0,1961)) et contre la forme close (un lambda) à 1e-7 en valeur absolue ; Imhof seul à trois lambda (G = diag(E) à quatre segments) égal à alpha à 1e-7 (mutation : demi-angle theta sans le facteur 1/2)", {
  d <- niveau_asymptotique(E_GEN, G_GEN, MU_GEN, ALPHA)
  q2 <- stats::qchisq(1 - ALPHA, 2); q1 <- stats::qchisq(1 - ALPHA, 1)
  E4 <- seg(rbind(c(10, 4, 3, 2), c(7, 9, 1, 8)))
  n4 <- niveau_asymptotique(E4, matrice_g(E4, vector("list", 2L)), c(0.01, 0.02), ALPHA)
  tous(list(nh6 = proche(d$niveau_imhof, d$niveau, rel = 0, abs = 1e-7) && identical(d$methode, "convolution"),
            spec = proche(queue_imhof(c(1.3164, 0.1961), q2), queue_convolution(c(1.3164, 0.1961), q2), rel = 0, abs = 1e-7),
            forme_close = proche(queue_imhof(1.3, q1), stats::pchisq(q1 / 1.3, 1, lower.tail = FALSE), rel = 0, abs = 1e-7),
            imhof3 = identical(n4$methode, "imhof") && proche(n4$niveau, ALPHA, rel = 0, abs = 1e-7)))
})

verifier("NH8 matrices_homogeneite() sur un jeu écrit à la main (identité exacte) : tête 1 à deux contrats de mêmes dates en s1 et s2, tête 2 à un contrat en s2, tête 3 à deux contrats disjoints en s1 (recouvrement vide écarté) : G[, s1, s2] identique à l'exposition du contrat de la tête 1 en s1 (identical()), diagonale de G identique à E, G[, s1, s1] sans terme de paire, une seule paire gardée (mutation : recouvrement pris de l'entrée la plus précoce)", {
  roles <- c(id_contrat = "id_contrat", sexe = "sexe", date_naissance = "date_naissance", date_entree = "date_entree",
             date_sortie = "date_sortie", cause_sortie = "cause_sortie", segment = "segment")
  d <- function(x) as.Date(x)
  jeu <- data.frame(id_contrat = 1:5, id_tete = c(1L, 1L, 2L, 3L, 3L), sexe = "H",
                    date_naissance = d(c("1950-03-01", "1950-03-01", "1948-07-15", "1955-01-10", "1955-01-10")),
                    date_entree = d(c("2016-02-01", "2016-02-01", "2015-06-01", "2015-03-01", "2019-05-01")),
                    date_sortie = d(c("2021-08-10", "2021-08-10", NA, "2018-04-01", NA)),
                    cause_sortie = c("deces", "deces", "en_cours", "rachat", "en_cours"),
                    segment = c("s1", "s2", "s2", "s1", "s1"), stringsAsFactors = FALSE)
  plan <- list(transition = list(depart = "vivant", arrivee = "deces"),
               periode = list(debut = d("2015-01-01"), fin = d("2024-12-31")), delai_declaration = 0,
               segmentation = "segment",
               validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
               etapes = list(donnees = list(exclusions = character(0)), exposition = list(convention = "plus_fine", par_annee = FALSE)))
  ex <- construire_table(jeu, roles, plan)$etapes$exposition$resultat$exposition
  ages <- 60:75
  m <- matrices_homogeneite(jeu, ex, ages, roles, plan)
  seul <- construire_table(jeu[1L, ], roles, plan)$etapes$exposition$resultat$exposition
  e1 <- numeric(length(ages)); e1[match(seul$age, ages)] <- seul$exposition_centrale
  diag_ok <- all(vapply(seq_along(m$segments), function(j) identical(m$G[, j, j], m$E[, j]), NA))
  tous(list(paire = identical(unname(m$G[, "s1", "s2"]), e1), symetrie = identical(m$G[, "s1", "s2"], m$G[, "s2", "s1"]),
            diagonale = diag_ok, nombre = identical(m$paires, 1L), segments = identical(m$segments, c("s1", "s2"))))
})

verifier("NH9 matrices_homogeneite(), paire d'un même segment (identité exacte à 1e-12) : tête 1 à deux contrats en s1 qui se recouvrent, l'un en cours, l'autre racheté et entré plus tard ; tête 2 à un contrat en s2 : G[, s1, s1] = E[, s1] + 2 O, O exposition du contrat racheté seul (il finit le premier) ; G[, s1, s2] nul (mutation de l'audit : if (a[l] != b[l]) devant la seconde affectation de G, terme O compté une fois)", {
  roles <- c(id_contrat = "id_contrat", sexe = "sexe", date_naissance = "date_naissance", date_entree = "date_entree",
             date_sortie = "date_sortie", cause_sortie = "cause_sortie", segment = "segment")
  d <- function(x) as.Date(x)
  jeu <- data.frame(id_contrat = 1:3, id_tete = c(1L, 1L, 2L), sexe = "F",
                    date_naissance = d(c("1952-09-20", "1952-09-20", "1949-04-02")),
                    date_entree = d(c("2016-01-01", "2016-06-01", "2015-02-01")),
                    date_sortie = d(c(NA, "2020-03-15", NA)),
                    cause_sortie = c("en_cours", "rachat", "en_cours"),
                    segment = c("s1", "s1", "s2"), stringsAsFactors = FALSE)
  plan <- list(transition = list(depart = "vivant", arrivee = "deces"),
               periode = list(debut = d("2015-01-01"), fin = d("2024-12-31")), delai_declaration = 0,
               segmentation = "segment",
               validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
               etapes = list(donnees = list(exclusions = character(0)), exposition = list(convention = "plus_fine", par_annee = FALSE)))
  ages <- 60:75
  m <- matrices_homogeneite(jeu, construire_table(jeu, roles, plan)$etapes$exposition$resultat$exposition, ages, roles, plan)
  seul <- construire_table(jeu[2L, ], roles, plan)$etapes$exposition$resultat$exposition
  o <- numeric(length(ages)); o[match(seul$age, ages)] <- seul$exposition_centrale
  tous(list(o_positif = sum(o) > 0, diagonale = proche(m$G[, "s1", "s1"], m$E[, "s1"] + 2 * o, rel = 0, abs = 1e-12),
            croise = identical(unname(m$G[, "s1", "s2"]), numeric(length(ages))), nombre = identical(m$paires, 1L)))
})

verifier("NH10 refus et recoupement : niveau_asymptotique() refuse « aucun lambda positif » (deux segments à recouvrement complet et parts égales) et « E[V]_g singulière » (chaque cellule n'expose qu'un segment) ; matrices_homogeneite() refuse une exposition à plusieurs lignes par (segment, age) ; un échec d'Imhof rend niveau_imhof NA avec un avertissement, la méthode retenue inchangée (mutation : tryCatch retiré)", {
  msg <- function(expr) tryCatch({ force(expr); "" }, error = function(e) conditionMessage(e))
  E0 <- seg(rbind(c(3, 3)))
  E1 <- seg(rbind(c(5, 0), c(0, 5)))
  ex <- data.frame(segment = c("s1", "s1"), age = c(60L, 60L), exposition_centrale = c(1, 2))
  ref <- niveau_asymptotique(E_GEN, G_GEN, MU_GEN, ALPHA)
  vrai_imhof <- queue_imhof
  queue_imhof <- function(lambda, q) stop("panne simulee")
  avert <- NULL
  n <- tryCatch(withCallingHandlers(niveau_asymptotique(E_GEN, G_GEN, MU_GEN, ALPHA),
                                    warning = function(w) { avert <<- conditionMessage(w); invokeRestart("muffleWarning") }),
                error = function(e) list(niveau = NA_real_, niveau_imhof = 0), finally = queue_imhof <- vrai_imhof)
  tous(list(aucun = grepl("aucune valeur propre", msg(niveau_asymptotique(E0, matrice_g(E0, list(list(c(1, 2, 3)))), 0.02, ALPHA)),
                          fixed = TRUE),
            singuliere = grepl("singuliere", msg(niveau_asymptotique(E1, matrice_g(E1, vector("list", 2L)), c(0.01, 0.02), ALPHA)),
                               fixed = TRUE),
            doublons = grepl("plusieurs lignes", msg(matrices_homogeneite(data.frame(id_tete = 1L), ex, 60L, NULL, NULL)),
                             fixed = TRUE),
            imhof_na = is.na(n$niveau_imhof) && !is.null(avert) && grepl("panne simulee", avert, fixed = TRUE),
            retenue = identical(n$niveau, ref$niveau)))
})
