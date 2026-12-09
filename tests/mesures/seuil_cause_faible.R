# -----------------------------------------------------------------------------
#  tests/mesures/seuil_cause_faible.R : seuil du résidu (ii) des causes nulles
#  du simulateur, par la loi du temps latent (issue #383 ; avis d'
#  actuary-approfondi du 30/11/2026 sur #383, sur l'arbre 41d666c ; décision du
#  mainteneur du 30/11/2026 : verser les mesures de l'avis ici, hors batteries,
#  sans seuil d'échec ; B44, PR #416, étape (5)).
#
#  Question (#383) : à partir de quel risque cumulé une cause du simulateur
#  (rachat à taux faible, par exemple) ne produit-elle plus aucune sortie, et
#  que vaut la probabilité d'une cause vide au-dessus de ce seuil ? Le temps
#  latent d'une transition vient de stats::rexp(n) (R/simulation.R,
#  simuler_portefeuille()), inversé par le risque cumulé linéaire par morceaux
#  sur l'âge (temps_latent()), mu = -log1p(-q) (R/simulation.R). Une sortie de
#  cause c a lieu dans la fenêtre observée si E < S_c, risque cumulé de c sur la
#  fenêtre ; le plus petit E que rexp() puisse rendre fixe donc un seuil.
#
#  Mesures (cinq blocs, dans l'ordre de l'avis) :
#   (1) constantes : 2^-32, i2_32m1 (RNG.c), u_min = 0,5 * i2_32m1, E_min =
#       fl(log(2) * u_min) ; le même E_min est contrôlé par identical() et par
#       sprintf("%.17g") ; 0,5 / (2^32 - 1) calculé en double s'en écarte ;
#   (2) identité de rexp() : bit à bit, rexp(n) = réimplantation R de
#       exp_rand() (Ahrens et Dieter, 1972) sur le flux runif(), flux resté
#       synchronisé ; la sortie de runif() est un multiple de 2^-32 ;
#   (3) loi de E dénombrée près de E_min : P_gen(E <= s) sous l'idéalisation
#       « sorties 32 bits i.i.d. uniformes », nulle sous E_min, et écart à
#       1 - exp(-s) (en unités de 2^-32). Bloc 3 : écart |P_gen(E <= s) -
#       (1 - e^(-s))|, P_gen dénombrée exactement sous l'idéalisation de sorties
#       32 bits iid, valable pour s < ln 2 (tirages à a = 0 seulement). Maxima
#       affichés par le script (s <= 1e-9, s <= 1e-4, s < ln 2) ; constat sur une
#       grille, sans majorant démontré. Minorant exact : 0,5 * 2^-32 (atomes de
#       masse 2^-32). Grille : 2e5 points log-uniformes sur [1e-11 ; 0,69]
#       (graine GRAINE_BASE + 1) et les points k 2^-31 et k 2^-31 (1 - 1e-12), k = 1 à 20 000 ;
#   (4) frontière forcée dans temps_latent() : cible de risque cumulé S =
#       E_min (1 +- 1e-12) sur 1 et 40 âges ; l'événement tombe-t-il dans la
#       fenêtre ? (fonction interne, appelée par tablexp:::) ;
#   (5) constat de simulation : P(cause vide) observée sur R portefeuilles
#       contre E[exp(-mu tau*)] (q constant), graines GRAINE_BASE + 100 + r,
#       r = 1 à R. tau* : exposition
#       en années jusqu'à la première des autres sorties ou à la censure, sorties
#       de la cause étudiée (rachat) exclues ; obtenue en rejouant la même
#       graine sous une loi de rachat nulle, table_constante(0, ...), à tirages
#       communs (entrées et sexes identiques, vérifié). Le script imprime aussi
#       E[exp(-mu tau)] avec tau l'exposition réalisée (écourtée par les rachats
#       observés) et l'écart relatif entre les deux prédictions.
#   Option facultative, activée par défaut : lecture du flux jusqu'au tirage
#   qui rend le seul 0 (remplacé par fixup()) de la graine 1 (bloc 2 bis).
#
#  Statuts (ne se confondent pas) :
#   - E_min et le seuil d'impossibilité max_s somme_x -log(1 - q_x^s) < E_min :
#     RÉSULTAT EXACT sous R 4.3.3 (lecture du code, calcul en double
#     contrôlé ici ; condition suffisante, non complète : pas de condition
#     nécessaire) ;
#   - écart du générateur à 1 - exp(-s) (bloc 3) et déplacement de la
#     frontière par l'arrondi (bloc 4) : APPROXIMATION NUMÉRIQUE ; le
#     maximum de l'écart est un constat sur une grille, sans majorant démontré ;
#     seul le minorant 0,5 * 2^-32 est un résultat exact. Le dénombrement suppose
#     des sorties 32 bits i.i.d. (hypothèse) et l'atteinte de E_min sous une
#     graine donnée n'est pas vérifiée ;
#   - bloc 5 : CONSTAT DE SIMULATION. L'erreur de Monte-Carlo (écart type
#     binomial sqrt(p (1 - p) / R), fonction du nombre R de réplications)
#     est celle de la comparaison ; elle ne se confond pas avec l'erreur
#     d'estimation (exposition, 1 / sqrt(D) par cellule), qui n'intervient
#     pas ici : on compare une fréquence de vide à une probabilité, sans
#     estimer de taux. L'écart entre les prédictions en tau et en tau* est une
#     erreur d'approximation de la prédiction, distincte des deux. Aucun seuil
#     d'échec : l'écart en écarts types est imprimé.
#
#  Sources : R 4.3.3, src/nmath/sexp.c (exp_rand) et src/main/RNG.c
#  (i2_32m1, fixup, MT_genrand), https://svn.r-project.org/R/tags/R-4-3-3/ ;
#  Ahrens et Dieter (1972), Comm. ACM 15, 873-882.
#
#  Graines (sous le générateur du moteur, tablexp:::GENERATEUR) : plage dédiée
#  de 10 000 valeurs, GRAINE_BASE = 22141200 à 22151199, déclarée dans
#  tests/controles/graines_admises.csv (classe plage ; usage statistique, règle
#  A5 de tests/controles/graines.R : aucune valeur de garde < 1000), en
#  sous-plages par bloc :
#    bloc 2 : GRAINE_BASE (flux runif de 1e7 tirages) et GRAINE_BASE + 2 (identité
#      de rexp) ;
#    bloc 3 : GRAINE_BASE + 1 (grille) ;
#    bloc 5 : GRAINE_BASE + 100 + r, r = 1 à R (la graine du portefeuille r est
#      GRAINE_BASE + 100 + r ; simuler_portefeuille(..., graine = ...)), d'où
#      1 <= R <= 9000 (deux gardes, arrêt hors de cet intervalle ; défaut 4000,
#      graines GRAINE_BASE + 101 à GRAINE_BASE + 4100, soit 22141301 à 22145300).
#  Bloc 2 bis : graine 1, seule : graine de garde, sans usage statistique :
#  vérification bit à bit au tirage n° 3 429 826 837 du flux de la graine 1.
#
#  Hors des batteries (aucun seuil, aucune assertion qui fasse sortir en échec,
#  hors les gardes de domaine, stopifnot(s < ln 2) du bloc 3 et 1 <= R <= 9000 de
#  la plage de graines du bloc 5 : les identités exactes passent par verifier(),
#  signalées au bilan, code de sortie inchangé).
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/seuil_cause_faible.R [R] [--sans-fixup]
#  R : entier nu, nombre de réplications du bloc 5 (défaut 4000, de 1 à 9000 ;
#  tout autre argument est ignoré). --sans-fixup : omet le bloc 2 bis.
#  Durée (R 4.3.3, un cœur, aux défauts), mesurée au dernier passage complet :
#  bloc 2 bis 69 s (3,45e9 tirages lus par lots de 5e7 ; pic de mémoire
#  échantillonné 1,1 Go à un passage antérieur), bloc 5 63 s (R = 4000, deux
#  simulations par graine), 137 s de mesures au total, 71 s avec
#  --sans-fixup, installation du paquet en sus. Un R plus récent peut changer
#  exp_rand() ou le générateur ; l'identité du bloc 2 le signalerait.
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
cat(R.version.string, "\n")
# Locale requise : les libellés du script et du package sont en UTF-8.
if (!isTRUE(l10n_info()[["UTF-8"]])) {
  verifier("locale UTF-8 requise (l10n_info()[[\"UTF-8\"]])", FALSE)
  bilan()
}
cat(sprintf("plateforme : %s ; BLAS : %s ; locale LC_CTYPE : %s\n",
            R.version$platform, extSoftVersion()[["BLAS"]], Sys.getlocale("LC_CTYPE")))
installer_tablexp(RACINE)
T0 <- Sys.time()

ARGS <- commandArgs(trailingOnly = TRUE)
FIXUP <- !("--sans-fixup" %in% ARGS)
num <- ARGS[grepl("^[0-9]+$", ARGS)]
R_REPLICATIONS <- if (length(num)) as.integer(num[1L]) else 4000L
# Plage de graines dédiée (graines_admises.csv) : bloc 5 sous GRAINE_BASE + 100 + r.
GRAINE_BASE <- 22141200L
stopifnot(R_REPLICATIONS >= 1L, R_REPLICATIONS <= 9000L)
cat(sprintf("R (réplications du bloc 5) = %d ; bloc 2 bis (fixup) : %s\n", R_REPLICATIONS,
            if (FIXUP) "oui" else "non (--sans-fixup)"))

GENERATEUR <- tablexp:::GENERATEUR
sous_graine <- tablexp:::sous_graine
cat(sprintf("générateur : %s\n", paste(names(GENERATEUR), GENERATEUR, sep = " = ", collapse = ", ")))

# --- (1) constantes -----------------------------------------------------------
cat("\n(1) Constantes de RNG.c et de sexp.c (R 4.3.3)\n")
I2_32 <- 2.3283064365386963e-10   # RNG.c : MT_genrand() = entier 32 bits * I2_32
I2_32M1 <- 2.328306437080797e-10  # RNG.c : #define i2_32m1, « = 1/(2^32 - 1) »
Q0 <- 0.6931471805599453          # sexp.c : q[0] = log(2)
U_MIN <- 0.5 * I2_32M1            # RNG.c : fixup(0) = 0.5 * i2_32m1
E_MIN <- U_MIN * Q0               # sexp.c : a + umin * q[0], a = 0, umin = fixup(0)
cat(sprintf("2^-32                = %.17g\nconstante MT         = %.17g\ni2_32m1              = %.17g\n1/(2^32 - 1) (double) = %.17g\n",
            2^-32, I2_32, I2_32M1, 1 / (2^32 - 1)))
cat(sprintf("u_min = 0,5 * i2_32m1 = %.17g\n0,5 / (2^32 - 1)      = %.17g\n", U_MIN, 0.5 / (2^32 - 1)))
cat(sprintf("E_min = fl(log(2) * u_min) = %.17g\n2^-31 (branche 1, plus petit E de la première branche) = %.17g\nlog(2) * 2^-32       = %.17g\n",
            E_MIN, 2^-31, Q0 * 2^-32))
verifier("constante MT == 2^-32", identical(I2_32, 2^-32))
verifier("q[0] de sexp.c == log(2) en double", identical(Q0, log(2)))
verifier("i2_32m1 != 1/(2^32 - 1) en double (écriture décimale approchée)", !identical(I2_32M1, 1 / (2^32 - 1)))
verifier("0,5 * i2_32m1 != 0,5 / (2^32 - 1) en double", !identical(U_MIN, 0.5 / (2^32 - 1)))
verifier("E_min == 8.0692952117106304e-11 (identical)", identical(E_MIN, 8.0692952117106304e-11))
verifier("E_min : sprintf(\"%.17g\") == \"8.0692952117106304e-11\"", identical(sprintf("%.17g", E_MIN), "8.0692952117106304e-11"))
verifier("u_min : sprintf(\"%.17g\") == \"1.1641532185403984e-10\"", identical(sprintf("%.17g", U_MIN), "1.1641532185403984e-10"))
verifier("log(2) * 2^-32 > E_min (la valeur fixup est la plus petite de la seconde branche)", Q0 * 2^-32 > E_MIN)

# --- (2) identité de rexp() ---------------------------------------------------
cat("\n(2) rexp() contre la réimplantation de exp_rand() sur le flux runif()\n")
Q <- c(0.6931471805599453, 0.9333736875190459, 0.9888777961838675, 0.9984959252914960, 0.9998292811061389,
       0.9999833164100727, 0.9999985691438767, 0.9999998906925558, 0.9999999924734159, 0.9999999995283275,
       0.9999999999728814, 0.9999999999985598, 0.9999999999999289, 0.9999999999999968, 0.9999999999999999, 1.0)
exp_rand_R <- function(n) {
  out <- numeric(n)
  for (j in seq_len(n)) {
    a <- 0; u <- runif(1)
    repeat { u <- u + u; if (u > 1) break; a <- a + Q[1L] }
    u <- u - 1
    if (u <= Q[1L]) { out[j] <- a + u; next }
    i <- 1; ustar <- runif(1); um <- ustar
    repeat { ustar <- runif(1); if (um > ustar) um <- ustar; i <- i + 1; if (!(u > Q[i])) break }
    out[j] <- a + um * Q[1L]
  }
  out
}
N_FLUX <- 1e7; N_REXP <- 2e5
u <- sous_graine(GRAINE_BASE, runif(N_FLUX))
k <- u * 2^32
cat(sprintf("runif(%.0e) : tous les u * 2^32 sont entiers : %s ; k min = %.0f, k max = %.0f ; u max = %.17g\n",
            N_FLUX, all(k == round(k)), min(k), max(k), max(u)))
verifier("runif() : sorties multiples de 2^-32", all(k == round(k)))
GRAINE_ID <- GRAINE_BASE + 2L
e1 <- sous_graine(GRAINE_ID, rexp(N_REXP))
e2 <- sous_graine(GRAINE_ID, exp_rand_R(N_REXP))
cat(sprintf("rexp == exp_rand réimplanté (%.0e tirages, graine %d) : %s\n", N_REXP, GRAINE_ID, identical(e1, e2)))
verifier("rexp(n) identique à la réimplantation de exp_rand()", identical(e1, e2))
suite1 <- sous_graine(GRAINE_ID, { invisible(rexp(N_REXP)); runif(5) })
suite2 <- sous_graine(GRAINE_ID, { invisible(exp_rand_R(N_REXP)); runif(5) })
verifier("flux runif synchronisé après les deux (mêmes 5 tirages suivants)", identical(suite1, suite2))
rm(u, k, e1, e2)

# (2 bis) Tirage rendant 0 : seul le 32-bits nul est remplacé par fixup() ; pas de
# E < E_min hors de lui. Lecture du flux de la graine 1 par lots de 5e7.
if (FIXUP) {
  cat("\n(2 bis) Premier tirage runif() < 2^-32 sous la graine 1 (le 32-bits nul, remplacé par fixup)\n")
  t_f <- Sys.time()
  res_f <- sous_graine(1L, {
    lot <- 5e7; tot <- 0; m <- Inf; trouve <- NULL
    for (b in 1:140) {
      u <- runif(lot)
      j <- which(u < 2^-32)
      if (length(j)) {
        trouve <- list(rang = tot + j[1L], valeur = u[j[1L]])
        m <- min(m, min(u[-j[1L]]))
        tot <- tot + lot
        break
      }
      m <- min(m, min(u)); tot <- tot + lot
    }
    list(trouve = trouve, tot = tot, min_hors_fixup = m)
  })
  if (is.null(res_f$trouve)) {
    cat(sprintf("aucun tirage < 2^-32 en %.0f tirages ; min = %.17g\n", res_f$tot, res_f$min_hors_fixup))
  } else {
    v <- res_f$trouve$valeur
    cat(sprintf("tirage n° %.0f : u = %.17g ; == 0,5 * i2_32m1 : %s ; == 0,5 / (2^32 - 1) : %s\n",
                res_f$trouve$rang, v, v == U_MIN, v == 0.5 / (2^32 - 1)))
    cat(sprintf("plus petit tirage hors fixup sur les %.0f premiers tirages : %.17g (== 2^-32 : %s) ; durée %.0f s\n",
                res_f$tot, res_f$min_hors_fixup, res_f$min_hors_fixup == 2^-32,
                as.numeric(difftime(Sys.time(), t_f, units = "secs"))))
    verifier("graine 1 : premier tirage < 2^-32 == 0,5 * i2_32m1 (fixup)", identical(v, U_MIN))
    verifier("graine 1 : plus petit tirage hors fixup >= 2^-32", res_f$min_hors_fixup >= 2^-32)
  }
  rm(res_f)
}

# --- (3) loi de E dénombrée près de E_min -------------------------------------
cat("\n(3) P_gen(E <= s) dénombrée (sorties 32 bits i.i.d. uniformes sur {0, ..., 2^32 - 1}), contre 1 - exp(-s)\n")
M32 <- 2^32
# Hypothèse : s < q[0] (donc E < q[0] impose a = 0 : u > 1/2 au premier tirage, E
# = (k - 2^31) / 2^31). Le résultat est celui de l'idéalisation, non d'un
# tirage.
P_gen <- function(s) {
  # branche 1 : E = (k - 2^31) / 2^31 pour k dans (2^31, 2^31 (1 + q0)]
  P1 <- min(floor(s * 2^31), floor(2^31 * Q[1L])) / M32
  # branche 2 : u' = (k - 2^31) / 2^31 > q0 ; J = i + 1 uniformes, i premier indice (base 0, i >= 1)
  # avec u' <= q[i] ; E = umin * q0, umin le minimum des J uniformes, dont fixup(0) = u_min
  bornes <- 2^31 * Q                                  # exact (puissance de 2)
  nk <- diff(pmin(floor(bornes), M32 - 1 - 2^31))     # effectif des k de chaque intervalle (q[i-1], q[i]], i = 1..15
  J <- 1 + seq_along(nk)
  # p_t = P(un uniforme du générateur, fixup compris, a umin * q0 <= s)
  m <- floor(s / (Q[1L] * 2^-32)) + 3
  while (m >= 1 && m * 2^-32 * Q[1L] > s) m <- m - 1
  pt <- ((U_MIN * Q[1L] <= s) + max(m, 0)) / M32
  P2 <- sum(nk * (1 - (1 - pt)^J)) / M32
  c(P1 = P1, P2 = P2, total = P1 + P2)
}
cat(sprintf("E_min = %.17g\n", E_MIN))
# Grille : 2e5 points log-uniformes sur [1e-11 ; 0,69] (graine GRAINE_BASE + 1, GENERATEUR),
# plus k 2^-31 et k 2^-31 (1 - 1e-12), k = 1 à 20 000 (là où P1 saute).
S_GRILLE <- sort(c(sous_graine(GRAINE_BASE + 1L, exp(runif(2e5, log(1e-11), log(0.69)))),
                   (1:20000) * 2^-31, (1:20000) * 2^-31 * (1 - 1e-12)))
stopifnot(all(S_GRILLE < log(2)))
cat(sprintf("domaine : s < ln 2 = %.17g (tirages à a = 0 seulement) ; %d points, s de %.3g à %.17g\n",
            log(2), length(S_GRILLE), min(S_GRILLE), max(S_GRILLE)))
ECART <- vapply(S_GRILLE, function(x) (P_gen(x)[["total"]] - (-expm1(-x))) * M32, 0)
cat("écart (P_gen(E <= s) - (1 - exp(-s))) * 2^32, par plage de s :\n")
for (pl in list(c("s <= 1e-9", 1e-9), c("s <= 1e-4", 1e-4), c("s < ln 2", Inf))) {
  w <- S_GRILLE <= as.numeric(pl[2L]); i <- which.max(abs(ECART[w]))
  cat(sprintf("  %-10s max |écart| = %.4f à s = %.17g ; min = %+.4f ; max = %+.4f ; points %d\n",
              pl[1L], abs(ECART[w][i]), S_GRILLE[w][i], min(ECART[w]), max(ECART[w]), sum(w)))
}
cat("  minorant exact de la distance de Kolmogorov (atomes de masse 2^-32) : 0.5 * 2^-32, soit 0.5 en unités de 2^-32\n")
verifier("P_gen(E <= E_min (1 - 1e-15)) == 0 : aucune sortie sous E_min", P_gen(E_MIN * (1 - 1e-15))[["total"]] == 0)
verifier("P_gen(E <= E_min) > 0 : E_min est atteignable", P_gen(E_MIN)[["total"]] > 0)

# --- (4) frontière forcée dans temps_latent() ---------------------------------
cat("\n(4) temps_latent() à la frontière S = E_min (1 +- 1e-12), cible e = E_min\n")
tl <- tablexp:::temps_latent; cd <- tablexp:::composantes_distinctes; ja <- tablexp:::jour_anniversaire
nais <- as.numeric(as.Date("1980-01-01")); cn <- cd(nais); e_ent <- ja(cn, 30L)
for (n in c(1L, 40L)) for (f in c(1 - 1e-12, 1 + 1e-12)) {
  l <- data.frame(age = 0:120, mu = E_MIN / n * f)
  t <- tl(l, cn, 30L, 0, e_ent, E_MIN)
  dedans <- t$instant < ja(cn, 30L + n)
  cat(sprintf("n = %2d âges, S / E_min = 1 %+.0e : instant de l'événement %s anniversaire des %d ans (%s)\n",
              n, f - 1, if (dedans) "<" else ">=", 30L + n,
              if (dedans) "événement dans la fenêtre" else "hors fenêtre"))
}

# --- (5) constat de simulation : P(cause vide) ---------------------------------
# Prédiction : P(vide | exposition) = exp(-mu tau*), tau* = exposition en années
# jusqu'à la première des autres sorties (décès) ou à la censure, sorties de la
# cause étudiée (rachat) exclues. tau* s'obtient en rejouant la même graine sous
# une loi de rachat nulle, table_constante(0, ...) : les tirages communs (entrées,
# sexes) sont vérifiés par identité ; sur un portefeuille sans rachat, tau = tau*
# (vérifié). La prédiction par l'exposition réalisée tau (écourtée par les
# rachats observés) est imprimée aussi ; son écart relatif à la prédiction en
# tau* est la mesure de l'erreur d'approximation de la prédiction (6,56e-4 au
# défaut R = 4000, soit environ 30 fois sous l'erreur MC relative de 2,1 %).
cat(sprintf("\n(5) P(vide) observée contre E[exp(-mu tau*)], R = %d (graines %d + 100 + r, r = 1 à %d), cause rachat à q = 2.5e-4\n",
            R_REPLICATIONS, GRAINE_BASE, R_REPLICATIONS))
tc <- tablexp:::table_constante; tg <- tablexp:::table_gompertz_makeham
QR <- 2.5e-4; MU <- -log1p(-QR)
loi_avec <- function(q) list(deces = list(table = tg(2e-4, 2.5e-5, 1.1, 0:120), facteurs = c(H = 1, F = 0.6)),
                             rachat = list(table = tc(q, 0:120, "rachat faible"), facteurs = c(H = 1, F = 1)))
loi <- loi_avec(QR); loi_nulle <- loi_avec(0)
pf <- list(mode = "uniforme", n = 1000, proportion_hommes = 0.5, age_min = 30, age_max = 60,
           origine = as.Date("2010-01-01"))
per <- list(debut = as.Date("2015-01-01"), fin = as.Date("2017-12-31"))
borne <- as.numeric(per$fin) + 1
exposition <- function(j)
  sum(ifelse(is.na(j$date_sortie), borne, as.numeric(j$date_sortie)) - as.numeric(j$date_entree)) / 365.25
t5 <- Sys.time()
res <- t(vapply(seq_len(R_REPLICATIONS), function(g) {
  graine <- GRAINE_BASE + 100L + as.integer(g)
  j <- simuler_portefeuille(loi, pf, per, graine)
  j0 <- simuler_portefeuille(loi_nulle, pf, per, graine)
  vide <- !any(j$cause_sortie == "rachat")
  c(vide = vide, tau = exposition(j), tau_star = exposition(j0),
    communs = identical(j0$date_entree, j$date_entree) && identical(j0$sexe, j$sexe),
    egal_si_vide = if (vide) exposition(j) == exposition(j0) else NA)
}, numeric(5)))
verifier("bloc 5 : tirages communs (dates d'entrée et sexes identiques) sous la loi nulle",
         all(res[, "communs"] == 1))
verifier("bloc 5 : tau == tau* sur les portefeuilles sans rachat", all(res[, "egal_si_vide"] == 1, na.rm = TRUE))
p_tau <- mean(exp(-MU * res[, "tau"])); p_star <- mean(exp(-MU * res[, "tau_star"]))
pv <- mean(res[, "vide"]); se <- sqrt(pv * (1 - pv) / R_REPLICATIONS)
cat(sprintf("R = %d réplications (graines %d + 100 + r), q = %g : P(vide) observée = %.4f (erreur MC %.4f) ; exposition moyenne tau = %.1f, tau* = %.1f années\n",
            R_REPLICATIONS, GRAINE_BASE, QR, pv, se, mean(res[, "tau"]), mean(res[, "tau_star"])))
cat(sprintf("E[exp(-mu tau)] = %.6f ; E[exp(-mu tau*)] = %.6f ; écart relatif tau / tau* = %.2e ; (observée - prédiction tau*) / erreur MC = %.2f ; durée %.0f s\n",
            p_tau, p_star, p_tau / p_star - 1, (pv - p_star) / se,
            as.numeric(difftime(Sys.time(), t5, units = "secs"))))
cat(sprintf("z sur R = %d : %.2f (erreur MC sur p observé, sqrt(p (1 - p) / R)), %.2f (sur p prédit)\n",
            R_REPLICATIONS, (pv - p_star) / se,
            (pv - p_star) / sqrt(p_star * (1 - p_star) / R_REPLICATIONS)))
# Blocs consécutifs de 1000 réplications, à titre d'information (aucun seuil).
for (b in seq_len(R_REPLICATIONS %/% 1000L)) {
  i <- ((b - 1L) * 1000L + 1L):(b * 1000L)
  pb <- mean(res[i, "vide"]); ps <- mean(exp(-MU * res[i, "tau_star"]))
  cat(sprintf("  réplications %d à %d : observée %.4f ; E[exp(-mu tau*)] = %.6f ; z = %.2f (p observé), %.2f (p prédit)\n",
              i[1L], i[1000L], pb, ps, (pb - ps) / sqrt(pb * (1 - pb) / 1000),
              (pb - ps) / sqrt(ps * (1 - ps) / 1000)))
}

cat(sprintf("\nDurée totale des mesures : %.0f s\n", as.numeric(difftime(Sys.time(), T0, units = "secs"))))
bilan(code_sortie = FALSE)
