# -----------------------------------------------------------------------------
#  tests/unitaires/test_facteur_rente.R : fonction unique facteur_rente() et
#  sensibilité des espérances de vie et des facteurs de rente à la fermeture
#  (issue #432 ; ADR 0020, point 8.4, point 10 et troisième annotation du
#  02/12/2026, M662 à M667 ; spécification de l'implémentation et des tests
#  d'actuary-approfondi, commentaire 7344943365 de #432, § 4, tests FR1 à
#  FR17, refus et témoins C7)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : FR3 (table écrite à la main), catalogue,
#    motifs, ordre et nombre des lignes, états ;
#  - forme close à tolérance déclarée : FR1, FR2 (1e-14 en relatif) ;
#  - identité exacte (identical()) : FR5, FR7, FR10 à FR14, écarts nuls,
#    aller-retour du plan, rejeu ;
#  - identités en arithmétique exacte, approximation numérique à tolérance
#    déclarée : FR4 (quelques ulps : 8 .Machine$double.eps en relatif), FR8
#    (1e-12), FR9 (somme directe à 1e-13) ;
#  - constat de mesure : illustration de #432 (FR9, quatre décimales du
#    pourcentage).
#  Jeux : agrégats écrits à la main (loi de Gompertz-Makeham, comme
#  test_fermeture.R), table de référence importée écrite à la main ; aucune
#  étape aléatoire, aucune graine. Témoins de mutation : chaque test (N)
#  nomme la mutation qui le fait échouer ; chaque test (P) échoue sur
#  l'état antérieur (050edc6 : ni facteur_rente(), ni resultat$sensibilite ;
#  règle des témoins, C7).
# -----------------------------------------------------------------------------

D_ <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
erreur_de <- function(expr) tryCatch({ force(expr); NULL }, error = function(e) e)
controle <- function(r, motif, module = "fermeture", fragment = NULL) {
  if (is.null(r)) return("aucun refus levé")
  if (!identical(r$module, module)) return(sprintf("module « %s » (motif %s)", r$module, r$motif))
  if (!identical(r$motif, motif)) return(sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  if (!is.null(fragment) && !all(vapply(fragment, grepl, NA, conditionMessage(r), fixed = TRUE)))
    return(sprintf("message « %s »", conditionMessage(r)))
  TRUE
}
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], unlist(l[!k]), collapse = " ; ") }
modifier <- function(l, ...) { v <- list(...); for (n in names(v)) l[n] <- list(v[[n]]); l }
ecart_rel <- function(a, b) max(abs(a / b - 1))
FR <- tablexp:::facteur_rente
VAL <- function(...) FR(...)$valeur

# --- jeu agrégats écrit à la main, table de référence, plans (comme
# test_fermeture.R) ------------------------------------------------------------

AGES <- 40:95
mu_vrai <- function(x, f) f * (2e-4 + 2.5e-5 * 1.1^x)
EC <- round(2000 * exp(-0.03 * (AGES - 40)), 3)
JEU <- local({
  j <- data.frame(sexe = rep(c("H", "F"), each = length(AGES)), age = as.double(c(AGES, AGES)),
                  exposition_centrale = c(EC, EC * 1.1), stringsAsFactors = FALSE)
  j$evenements <- round(j$exposition_centrale * mu_vrai(j$age, ifelse(j$sexe == "H", 1, 0.6)))
  j$exposition_initiale <- j$exposition_centrale + j$evenements / 2
  j
})
ROLES <- c(sexe = "sexe", age = "age", evenements = "evenements", exposition_initiale = "exposition_initiale",
           exposition_centrale = "exposition_centrale")
q_ref <- function(f) -expm1(-mu_vrai(0:120, f))
T_HF <- table_reference(data.frame(age = rep(0:120, 2L), sexe = rep(c("H", "F"), each = 121L),
                                   qx = c(q_ref(1.2), q_ref(0.7)), stringsAsFactors = FALSE),
                        "Gompertz-Makeham écrite à la main", "importee",
                        "valeurs écrites dans tests/unitaires/test_facteur_rente.R")
POS <- list(methode = "smr", table_reference = "tv", plage_ages = c(40, 90), niveau = 0.95)
LIS <- list(methode = "wh_quadratique", plage_ages = c(40, 90), ordre_difference = 2, critere_lissage = "declare",
            ponderation = "exposition", parametre_lissage = 100)
# Fermeture de Denuit-Goderniaux, omega 110 (H) et 115 (F) ; grille omega'
# 100, 110 et 115 (110 = omega de H, 115 = omega de F : écart nul, FR10) ;
# variante Kannisto K1 aux mêmes x*, x_max, x_r et omega.
FERM <- list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = c("H", "F"), cle_segment = character(0),
             age_raccordement = c(86, 88), age_fin_table = c(110, 115),
             provenance_age_fin_table = c("choix de l'entreprise", "valeur de place, jeu écrit à la main"),
             age_min_ajustement = c(80, 82), age_max_ajustement = c(90, 90),
             ages_sensibilite = c(40, 60, 87, 95), taux_techniques = c(0, 0.025), convention_paiement = "a_echoir",
             variantes_age_fin_table = c(100, 110, 115), variante_methode = "kannisto_k1",
             variante_age_raccordement = c(86, 88), variante_age_fin_table = c(110, 115),
             variante_age_min_ajustement = c(80, 82), variante_age_max_ajustement = c(90, 90))
fe <- function(...) modifier(FERM, ...)
# Sans variante de méthode (variante_methode = aucune : les quatre âges de la
# variante sont interdits).
sans_variante <- function(f) {
  f$variante_methode <- "aucune"
  f[c("variante_age_raccordement", "variante_age_fin_table", "variante_age_min_ajustement",
      "variante_age_max_ajustement")] <- NULL
  f
}
plan_f <- function(fermeture = FERM, pos = POS, lissage = NULL) {
  e <- list(donnees = list(exclusions = character(0)),
            exposition = list(convention = "dernier_anniversaire", par_annee = FALSE))
  if (!is.null(lissage)) e$brut <- list(estimateurs = c("poisson", "binomial"), niveau = 0.95)
  if (!is.null(lissage)) e$lissage <- lissage
  if (!is.null(pos)) e$positionnement <- pos
  e$fermeture <- fermeture
  list(transition = list(depart = "vivant", arrivee = "deces"),
       periode = list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), delai_declaration = 0,
       segmentation = "sexe",
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
       etapes = e)
}
construire <- function(p, donnees = JEU, roles = ROLES)
  construire_table(donnees, roles, p, tables_reference = if (!is.null(p$etapes$positionnement)) list(tv = T_HF))
rv <- function(f) refus_de(valider_plan(plan_f(fermeture = f)))
XD <- construire(plan_f())
XK <- construire(plan_f(fermeture = fe(methode = "kannisto_k1", variante_methode = "kannisto_k2",
                                       variantes_age_fin_table = c(100, 105))))
SD <- XD$etapes$fermeture$resultat
SK <- XK$etapes$fermeture$resultat
# q de la table finale d'un segment, premier âge.
q_seg <- function(x, s) { v <- x$table$valeurs; v <- v[v$sexe == s, ]; list(q = v$qx, a0 = v$age[1L], age = v$age) }
lignes <- function(sens, s, variante, grandeur, taux = NA_real_, w = NULL) {
  l <- sens$sexe == s & sens$variante == variante & sens$grandeur == grandeur &
    (if (is.na(taux)) is.na(sens$taux) else !is.na(sens$taux) & sens$taux == taux)
  if (!is.null(w)) l <- l & !is.na(sens$age_fin_table) & sens$age_fin_table == w
  sens[l, ]
}

# --- A. facteur_rente() : formes closes (FR1 à FR6) -----------------------------

verifier("FR1 (N) table fermée à q constant (q = 0,1, i = 3 %, x = 60 à 69, omega = 70) : ä, a, e, e̊ égaux aux formes closes (1 - rho^(N+1))/(1 - rho), rho (1 - rho^N)/(1 - rho), p (1 - p^N)/(1 - p), (1 - p^N)/m à 1e-14 en relatif ; survie_derniere nulle (mutation : sum(e[-1L]) -> sum(e) dans la branche échue)", {
  q <- c(rep(0.1, 10L), 1); x <- 60:69; N <- 70 - x
  p <- 0.9; m <- -log(p); rho <- p / 1.03
  tous(list(
    a_echoir = ecart_rel(VAL(q, 60, x, 0.03, "a_echoir")[, 1L], (1 - rho^(N + 1)) / (1 - rho)) <= 1e-14,
    echu = ecart_rel(VAL(q, 60, x, 0.03, "echu")[, 1L], rho * (1 - rho^N) / (1 - rho)) <= 1e-14,
    e = ecart_rel(VAL(q, 60, x, 0, "echu")[, 1L], p * (1 - p^N) / (1 - p)) <= 1e-14,
    e_complete = ecart_rel(VAL(q, 60, x, 0, "continu")[, 1L], (1 - p^N) / m) <= 1e-14,
    survie = identical(FR(q, 60, x, 0.03, "echu")$survie_derniere, rep(0, 10L))))
})
verifier("FR2 (N) convention R1 à q constant (q = 0,1 aux âges 60 à 69, sans q = 1, dernier âge à valeur L = 70) : mêmes formes closes avec N = L - x ; survie_derniere = p^(L - x) à 1e-14 en relatif (mutation : somme arrêtée au dernier q connu)", {
  q <- rep(0.1, 10L); x <- 60:69; N <- 70 - x
  p <- 0.9; m <- -log(p); rho <- p / 1.03
  tous(list(
    a_echoir = ecart_rel(VAL(q, 60, x, 0.03, "a_echoir")[, 1L], (1 - rho^(N + 1)) / (1 - rho)) <= 1e-14,
    echu = ecart_rel(VAL(q, 60, x, 0.03, "echu")[, 1L], rho * (1 - rho^N) / (1 - rho)) <= 1e-14,
    e = ecart_rel(VAL(q, 60, x, 0, "echu")[, 1L], p * (1 - p^N) / (1 - p)) <= 1e-14,
    e_complete = ecart_rel(VAL(q, 60, x, 0, "continu")[, 1L], (1 - p^N) / m) <= 1e-14,
    survie = ecart_rel(FR(q, 60, x, 0.03, "echu")$survie_derniere, p^N) <= 1e-14))
})
verifier("FR3 (N) table écrite à la main q = (0,1 ; 0,5 ; 1) aux âges 0 à 2, i = 10 % : ä_0 = 265/121, a_0 = 144/121, e_0 = 1,35, ä_1 = 16/11, ä_2 = 1, a_2 = e_2 = e̊_2 = 0, e̊_0 = 0,1/(-ln 0,9) + 0,45/ln 2 (valeurs calculées à la main, 4 ulps ; mutation : sum(e[-1L]) -> sum(e))", {
  q <- c(0.1, 0.5, 1)
  pres <- function(a, b) abs(a - b) <= 4 * .Machine$double.eps * max(1, abs(b))
  ae <- VAL(q, 0, 0:2, 0.1, "a_echoir")[, 1L]; ec <- VAL(q, 0, 0:2, 0.1, "echu")[, 1L]
  e <- VAL(q, 0, 0:2, 0, "echu")[, 1L]; eo <- VAL(q, 0, 0:2, 0, "continu")[, 1L]
  tous(list(a0 = pres(ae[1L], 265 / 121), echu0 = pres(ec[1L], 144 / 121), e0 = pres(e[1L], 1.35),
            a1 = pres(ae[2L], 16 / 11), a2 = identical(ae[3L], 1), nuls = identical(c(ec[3L], e[3L], eo[3L]), c(0, 0, 0)),
            eo0 = pres(eo[1L], 0.1 / (-log(0.9)) + 0.45 / log(2))))
})
# Table de Gompertz-Makeham fermée en 110 (âges 20 à 110).
Q_GM <- c(q_ref(1)[21:110], 1)
verifier("FR4 (N) identités en arithmétique exacte sur une table de Gompertz-Makeham fermée en 110 (âges 20 à 109, i = 0 ; 1 % ; 2,5 % ; 5 %) : ä = 1 + a, ä(0) = 1 + e, ä_x = 1 + v p_x ä_(x+1) à 8 ulps en relatif ; ä strictement décroissant en i (approximation numérique ; mutation : terme de rang 0 omis de ä)", {
  x <- 20:109; i <- c(0, 0.01, 0.025, 0.05)
  ae <- VAL(Q_GM, 20, x, i, "a_echoir"); ec <- VAL(Q_GM, 20, x, i, "echu"); e <- VAL(Q_GM, 20, x, 0, "echu")[, 1L]
  tol <- 8 * .Machine$double.eps
  rec <- vapply(seq_along(i), function(r) max(abs((1 + (1 - Q_GM[1:89]) / (1 + i[r]) * ae[2:90, r]) / ae[1:89, r] - 1)), 0)
  tous(list(un_plus_a = max(abs((1 + ec) / ae - 1)) <= tol, e = max(abs((1 + e) / ae[, 1L] - 1)) <= tol,
            recurrence = max(rec) <= tol, decroissant = all(apply(ae[1:89, ], 1L, function(v) all(diff(v) < 0)))))
})
verifier("FR5 (N) q = 0 aux âges 50 à 79 puis q_80 = 1 : e̊_x = 80 - x exactement (g(0) = 1, g(+Inf) = 0 ; identical()), et e_x = 80 - x (survie jusqu'à omega, décès immédiat en omega) (mutation : g(0) laissé à NaN)", {
  q <- c(rep(0, 30L), 1); x <- 50:79
  identical(VAL(q, 50, x, 0, "continu")[, 1L], as.double(80 - x)) && identical(VAL(q, 50, x, 0, "echu")[, 1L], as.double(80 - x))
})
verifier("FR6 (N) gardes : qx NA, hors de [0, 1], integer ou vide ; âge hors bornes ou non entier ; age_min non entier ; taux négatif, NA, Inf ou integer ; paiement inconnu ou « annuel » -> stop() (erreur de programmation, jamais un refus ; mutation : contrôle du taux retiré)", {
  q <- c(0.1, 0.2, 1)
  e <- list(erreur_de(FR(c(0.1, NA), 0, 0, 0, "echu")), erreur_de(FR(c(0.1, 1.5), 0, 0, 0, "echu")),
            erreur_de(FR(c(0L, 1L), 0, 0, 0, "echu")), erreur_de(FR(numeric(0), 0, 0, 0, "echu")),
            erreur_de(FR(q, 0, 3, 0, "echu")), erreur_de(FR(q, 0, -1, 0, "echu")), erreur_de(FR(q, 0, 0.5, 0, "echu")),
            erreur_de(FR(q, 0.5, 1, 0, "echu")), erreur_de(FR(q, 0, 0, -0.01, "echu")), erreur_de(FR(q, 0, 0, NA_real_, "echu")),
            erreur_de(FR(q, 0, 0, Inf, "echu")), erreur_de(FR(q, 0, 0, 0L, "echu")), erreur_de(FR(q, 0, 0, 0, "annuel")),
            erreur_de(FR(q, 0, 0, 0, c("echu", "a_echoir"))))
  all(vapply(e, function(x) !is.null(x) && !inherits(x, "refus_tablexp") &&
               grepl("erreur de programmation", conditionMessage(x), fixed = TRUE), NA))
})

# --- B. Intégration sur des constructions (FR7 à FR15) --------------------------

verifier("FR7 (P) survie de x_r à omega de la variante table_finale identical() à zone_fermee$l_fin_sur_l_raccordement (Denuit-Goderniaux et K1) ; valeurs de la variante table_finale identical() à facteur_rente() sur le qx de x$table (q de la variante identique au bit à celui de la table finale)", {
  ok <- character(0)
  for (x in list(XD, XK)) {
    v <- x$etapes$fermeture$resultat$sensibilite_variantes; z <- x$table$zone_fermee
    tf <- v[v$variante == "table_finale", ]
    if (!identical(tf$l_fin_sur_l_raccordement, z$l_fin_sur_l_raccordement[match(tf$sexe, z$sexe)])) ok <- c(ok, "survie")
    s <- x$etapes$fermeture$resultat$sensibilite
    for (sx in c("H", "F")) {
      t <- q_seg(x, sx); a <- c(40, 60, 87, 95)
      if (!identical(lignes(s, sx, "table_finale", "facteur_rente", 0.025)$valeur, VAL(t$q, t$a0, a, 0.025, "a_echoir")[, 1L]) ||
          !identical(lignes(s, sx, "table_finale", "esperance_vie_complete")$valeur, VAL(t$q, t$a0, a, 0, "continu")[, 1L]) ||
          !identical(lignes(s, sx, "table_finale", "esperance_vie_abregee")$valeur, VAL(t$q, t$a0, a, 0, "echu")[, 1L]))
        ok <- c(ok, sx)
    }
  }
  if (length(ok)) paste(ok, collapse = ", ") else TRUE
})
verifier("FR8 (N) part de la zone fermée : 1 - Q^{<x_r}/Q égale aux trois formes v^n p a_{x_r}/ä_x, p e_{x_r}/e_x, p e̊_{x_r}/e̊_x aux âges < x_r (1e-12 en relatif) ; 1 pour e et e̊ aux âges >= x_r ; 1 - 1/ä pour la rente à échoir (identical(), Denuit-Goderniaux, i = 2,5 % ; mutation : tête sommée jusqu'à x_r - 1)", {
  s <- SD$sensibilite; ok <- character(0)
  for (sx in c("H", "F")) {
    t <- q_seg(XD, sx); xr <- if (sx == "H") 86 else 88; a <- c(40, 60, 87, 95); inf <- a < xr
    np <- vapply(a[inf], function(x) exp(-sum(-log1p(-t$q[(x - t$a0 + 1):(xr - t$a0)]))), 0)
    n <- xr - a[inf]
    r <- lignes(s, sx, "table_finale", "facteur_rente", 0.025); e <- lignes(s, sx, "table_finale", "esperance_vie_abregee")
    eo <- lignes(s, sx, "table_finale", "esperance_vie_complete")
    a_xr <- VAL(t$q, t$a0, xr, 0.025, "echu")[1L, 1L]; e_xr <- VAL(t$q, t$a0, xr, 0, "echu")[1L, 1L]
    eo_xr <- VAL(t$q, t$a0, xr, 0, "continu")[1L, 1L]
    f1 <- 1.025^(-n) * np * a_xr / r$valeur[inf]; f2 <- np * e_xr / e$valeur[inf]; f3 <- np * eo_xr / eo$valeur[inf]
    if (ecart_rel(r$part_zone_fermee[inf], f1) > 1e-12 || ecart_rel(e$part_zone_fermee[inf], f2) > 1e-12 ||
        ecart_rel(eo$part_zone_fermee[inf], f3) > 1e-12) ok <- c(ok, paste(sx, "formes"))
    if (!identical(e$part_zone_fermee[!inf], rep(1, sum(!inf))) || !identical(eo$part_zone_fermee[!inf], rep(1, sum(!inf))) ||
        !identical(r$part_zone_fermee[!inf], 1 - 1 / r$valeur[!inf])) ok <- c(ok, paste(sx, "au-delà de x_r"))
  }
  if (length(ok)) paste(ok, collapse = ", ") else TRUE
})
# Somme directe de la rente à échoir non tronquée à l'âge x : tête de la
# table finale (produit des 1 - q) jusqu'à x_r, puis survie de Kannisto en
# forme close (survie_kannisto()) de x_r à x_r + 3 000.
direct_nt <- function(t, tf, x, i) {
  xr <- tf$age_raccordement
  d <- tablexp:::survie_kannisto(tf$ln_b_estime, tf$c_estime, xr, xr + 0:3000)
  if (x >= xr) {
    d <- tablexp:::survie_kannisto(tf$ln_b_estime, tf$c_estime, x, x + 0:3000)
    return(sum(d / (1 + i)^(0:3000)))
  }
  n <- xr - x
  kp <- c(1, cumprod(1 - t$q[(x - t$a0 + 1):(xr - t$a0)]))
  sum(kp[1:n] / (1 + i)^(0:(n - 1))) + kp[n + 1L] / (1 + i)^n * sum(d / (1 + i)^(0:3000))
}
# Somme directe de e̊ non tronquée à l'âge x (audit C2) : somme des kp_x
# g(DeltaH), g(y) = -expm1(-y)/y, tête de la table finale (m = -log1p(-q))
# jusqu'à x_r, puis survie et force de cellule de Kannisto en forme close
# de x_r à x_r + 3 000.
g_ <- function(y) -expm1(-y) / y
direct_eo <- function(t, tf, x) {
  xr <- tf$age_raccordement
  queue <- function(a) {
    u <- a + 0:3000
    sum(tablexp:::survie_kannisto(tf$ln_b_estime, tf$c_estime, a, u) *
          g_(tablexp:::force_cellule_kannisto(tf$ln_b_estime, tf$c_estime, u)))
  }
  if (x >= xr) return(queue(x))
  m <- -log1p(-t$q[(x - t$a0 + 1):(xr - t$a0)])
  kp <- exp(-c(0, cumsum(m)))
  n <- length(m)
  sum(kp[1:n] * g_(m)) + kp[n + 1L] * queue(xr)
}
verifier("FR9 (N) Kannisto non tronquée (K1 et variante K2) : égale à la somme directe (tête de la table finale, puis survie_kannisto() jusqu'à x_r + 3 000) à 1e-13 en relatif (i = 0 et 2,5 %, âges 60, 87 et 95, ä, e = ä(0) - 1 et e̊, somme des kp g(DeltaH), audit C2) ; majorant restitué <= .Machine$double.eps ; âge de troncature >= omega et minimal (B(T - 1) > epsilon ou T = omega : appel de serie_kannisto_non_tronquee() aux arguments reconstruits, pour K1 et K2 ; B(T - 1) lu au majorant d'un appel au plafond injecté à T - 1, état troncature_non_atteinte ; mutation : bissection qui rend T trop grand, #439) ; Q(omega' = 100) < Q(105) < Q(omega) < Q(non tronquée) (mutation : q_omega = 1 gardé dans la série)", {
  v <- SK$sensibilite_variantes; s <- SK$sensibilite; ok <- character(0)
  for (sx in c("H", "F")) {
    nt <- v[v$sexe == sx & v$variante == "non_tronquee", ]; tf <- v[v$sexe == sx & v$variante == "table_finale", ]
    if (!(nt$majorant_reste_relatif <= .Machine$double.eps) || !(nt$age_troncature_serie >= tf$age_fin_table) ||
        !identical(nt$etat, "produite")) ok <- c(ok, paste(sx, "majorant"))
    t <- q_seg(XK, sx)
    for (x in c(60, 87, 95)) {
      for (i in c(0, 0.025)) {
        val <- lignes(s, sx, "non_tronquee", "facteur_rente", i)$valeur[c(40, 60, 87, 95) == x]
        r <- val / direct_nt(t, tf, x, i) - 1
        if (abs(r) > 1e-13) ok <- c(ok, sprintf("%s x %g i %g : %g", sx, x, i, r))
      }
      val <- lignes(s, sx, "non_tronquee", "esperance_vie_abregee")$valeur[c(40, 60, 87, 95) == x]
      r <- val / (direct_nt(t, tf, x, 0) - 1) - 1
      if (abs(r) > 1e-13) ok <- c(ok, sprintf("%s e x %g : %g", sx, x, r))
      val <- lignes(s, sx, "non_tronquee", "esperance_vie_complete")$valeur[c(40, 60, 87, 95) == x]
      r <- val / direct_eo(t, tf, x) - 1
      if (abs(r) > 1e-13) ok <- c(ok, sprintf("%s e̊ x %g : %g", sx, x, r))
    }
    q <- function(var, w = NULL) lignes(s, sx, var, "facteur_rente", 0, w)$valeur
    if (!all(q("age_fin_table", 100) < q("age_fin_table", 105) & q("age_fin_table", 105) < q("table_finale") &
             q("table_finale") < q("non_tronquee"))) ok <- c(ok, paste(sx, "ordre"))
  }
  # Minimalité de l'âge de troncature T (#439) : B(T - 1) > epsilon ou T = omega.
  # Arguments de la série reconstruits comme sensibilite_fermeture() : tête de
  # la table finale (q aux âges < x_r), loi ajustée (ln b, c) de la ligne, table
  # tronquée en omega (zone fermée valeurs_kannisto() puis q_omega = 1) pour les
  # minorants. B(T - 1) est le majorant restitué par un appel dont le plafond est
  # injecté à T - 1 : la série n'y atteint pas l'ordre epsilon (état
  # troncature_non_atteinte, âge T - 1) si et seulement si B(T - 1) > epsilon.
  ages_s <- c(40, 60, 87, 95); taux_s <- c(0, 0.025); f <- tablexp:::serie_kannisto_non_tronquee
  for (sx in c("H", "F")) for (cas in list(c("non_tronquee", "table_finale", "kannisto_k1"),
                                           c("methode_non_tronquee", "methode", "kannisto_k2"))) {
    nt <- v[v$sexe == sx & v$variante == cas[1L], ]; tr <- v[v$sexe == sx & v$variante == cas[2L], ]
    t <- q_seg(XK, sx); xr <- nt$age_raccordement; om <- tr$age_fin_table
    q_tr <- c(t$q[t$age < xr], tablexp:::valeurs_kannisto(nt$ln_b_estime, nt$c_estime, xr:(om - 1L), methode = cas[3L]), 1)
    g <- tablexp:::grandeurs_sensibilite(q_tr, t$a0, ages_s, taux_s, "a_echoir")
    appel <- function(plafond = NULL) {
      h <- f
      if (!is.null(plafond))
        environment(h) <- list2env(list(SERIE_KANNISTO_PLAFOND = plafond), parent = asNamespace("tablexp"))
      h(t$q[t$age < xr], t$a0, nt$ln_b_estime, nt$c_estime, xr, om, ages_s, taux_s, "a_echoir", g, NULL, cas[3L], cas[1L])
    }
    T <- appel()$age_troncature
    if (!identical(T, nt$age_troncature_serie)) { ok <- c(ok, sprintf("%s %s T rejoué", sx, cas[1L])); next }
    if (T > om) {
      m <- appel(T - 1L - as.integer(om))
      if (!identical(m$etat, "troncature_non_atteinte") || !identical(m$age_troncature, T - 1L) ||
          !(m$majorant > .Machine$double.eps)) ok <- c(ok, sprintf("%s %s T = %d non minimal", sx, cas[1L], T))
    }
  }
  mt <- v[v$variante == "methode_non_tronquee", ]
  if (nrow(mt) != 2L || any(mt$majorant_reste_relatif > .Machine$double.eps) || !all(mt$methode == "kannisto_k2"))
    ok <- c(ok, "methode_non_tronquee")
  if (length(ok)) paste(ok, collapse = " ; ") else TRUE
})
verifier("FR9 (P) illustration de #432 (c = 0,09, mu(110) = 0,35, x_r = 95, i = 0, ä_95 à échoir) : écart de la table tronquée à la non tronquée -7,2409 %, -1,1852 %, -0,0071 % pour omega = 105, 110, 120 (constat de mesure, quatre décimales du pourcentage)", {
  c_ <- 0.09; ln_b <- stats::qlogis(0.35) - c_ * 110
  ec <- vapply(c(105, 110, 120), function(w) {
    q_tr <- c(tablexp:::valeurs_kannisto(ln_b, c_, 95:(w - 1), methode = "kannisto_k2"), 1)
    g <- tablexp:::grandeurs_sensibilite(q_tr, 95, 95, 0, "a_echoir")
    r <- tablexp:::serie_kannisto_non_tronquee(numeric(0), 95, ln_b, c_, 95, w, 95, 0, "a_echoir", g, NULL, "kannisto_k2",
                                               "non_tronquee")
    100 * (g$rente[1L, 1L] / r$g$rente[1L, 1L] - 1)
  }, 0)
  r <- sprintf("%.4f", ec)
  if (identical(r, c("-7.2409", "-1.1852", "-0.0071"))) TRUE else paste(r, collapse = ", ")
})
verifier("FR9 (N) plafond de la série atteint (plafond injecté à 1 an au-delà de omega) : valeurs NA, état troncature_non_atteinte, âge de troncature omega + 1, majorant restitué > epsilon et égal, à 1e-12 en relatif, au majorant recalculé dans le test à T = 106 (survie_kannisto(), mu(106) = plogis(-4,7) ≈ 0,009, nettement inférieur à 1), sans refus (mutations : refus au lieu de l'état ; mu(T + 5) au lieu de mu(T), audit C1)", {
  f <- tablexp:::serie_kannisto_non_tronquee
  environment(f) <- list2env(list(SERIE_KANNISTO_PLAFOND = 1L), parent = asNamespace("tablexp"))
  q_tr <- c(tablexp:::valeurs_kannisto(-10, 0.05, 95:104, methode = "kannisto_k1"), 1)
  g <- tablexp:::grandeurs_sensibilite(q_tr, 95, c(95, 100), c(0, 0.02), "echu")
  r <- f(numeric(0), 95, -10, 0.05, 95, 105, c(95, 100), c(0, 0.02), "echu", g, NULL, "kannisto_k1", "non_tronquee")
  # Majorant recalculé : S(106)/S(x) en forme close, x >= x_r = 95.
  s106 <- tablexp:::survie_kannisto(-10, 0.05, c(95, 100), 106)
  mu <- stats::plogis(-10 + 0.05 * 106); d <- log1p(c(0, 0.02))
  b_r <- outer(s106, c(1, 1)) * exp(-outer(106 - c(95, 100), d)) / matrix(expm1(d + mu), 2L, 2L, byrow = TRUE)
  maj <- max(c(s106 / expm1(mu) / g$e, s106 / mu / g$eo, b_r / g$rente))
  tous(list(etat = identical(r$etat, "troncature_non_atteinte") && identical(r$age_troncature, 106L) &&
              all(is.na(c(r$g$e, r$g$eo, r$g$rente))) && identical(dim(r$g$rente), c(2L, 2L)),
            majorant = r$majorant > .Machine$double.eps && abs(r$majorant / maj - 1) <= 1e-12))
})
verifier("FR10 (N) variante d'âge de fin de table sous Denuit-Goderniaux : c identical() à ajuster_denuit_goderniaux(..., omega') sur la table construite ; omega' = omega (110 pour H, 115 pour F) : écart exactement nul (mutation : c de la table principale gardé)", {
  v <- SD$sensibilite_variantes; s <- SD$sensibilite
  tc <- XD$etapes$positionnement$resultat$table_positionnee
  ok <- character(0)
  for (sx in c("H", "F")) for (w in c(100, 110, 115)) {
    t <- tc[tc$sexe == sx, ]; xs <- if (sx == "H") 80 else 82
    a <- tablexp:::ajuster_denuit_goderniaux(t$age, t$qx, xs, 90, w)
    if (!identical(v$c_estime[v$sexe == sx & v$variante == "age_fin_table" & v$age_fin_table == w], a$c)) ok <- c(ok, paste(sx, w))
  }
  e_h <- s$ecart[s$sexe == "H" & s$variante == "age_fin_table" & s$age_fin_table %in% 110]
  e_f <- s$ecart[s$sexe == "F" & s$variante == "age_fin_table" & s$age_fin_table %in% 115]
  if (!identical(e_h, rep(0, 16L)) || !identical(e_f, rep(0, 16L))) ok <- c(ok, "écart non nul")
  if (length(ok)) paste(ok, collapse = ", ") else TRUE
})
verifier("FR11 (N) variante d'âge de fin de table sous Kannisto : q identical() à ceux de la table principale sur [x_r, omega' - 1], puis 1 (valeurs identical() à facteur_rente() sur la table finale tronquée en omega') ; ln b et c inchangés (mutation : réajustement de la loi sous omega')", {
  v <- SK$sensibilite_variantes; s <- SK$sensibilite; ok <- character(0)
  for (sx in c("H", "F")) for (w in c(100, 105)) {
    t <- q_seg(XK, sx); qw <- c(t$q[t$age < w], 1)
    if (!identical(lignes(s, sx, "age_fin_table", "facteur_rente", 0.025, w)$valeur,
                   VAL(qw, t$a0, c(40, 60, 87, 95), 0.025, "a_echoir")[, 1L])) ok <- c(ok, paste(sx, w))
    l <- v$sexe == sx & v$variante %in% c("table_finale", "age_fin_table")
    if (length(unique(v$c_estime[l])) != 1L || length(unique(v$ln_b_estime[l])) != 1L) ok <- c(ok, paste(sx, "loi"))
  }
  if (length(ok)) paste(ok, collapse = ", ") else TRUE
})
verifier("FR12 (N) variante de méthode identique à la méthode principale (mêmes paramètres) : écart exactement nul, sous Denuit-Goderniaux et sous K1 (variante non tronquée de méthode identical() à la non tronquée) (mutation : x* de la variante lu sur la table principale décalé)", {
  xd <- construire(plan_f(fermeture = fe(variante_methode = "denuit_goderniaux", variantes_age_fin_table = numeric(0))))
  xk <- construire(plan_f(fermeture = fe(methode = "kannisto_k1", variantes_age_fin_table = numeric(0))))
  sd <- xd$etapes$fermeture$resultat$sensibilite; sk <- xk$etapes$fermeture$resultat$sensibilite
  tous(list(dg = identical(sd$ecart[sd$variante == "methode"], rep(0, 32L)),
            k1 = identical(sk$ecart[sk$variante == "methode"], rep(0, 32L)),
            nt = identical(sk$valeur[sk$variante == "methode_non_tronquee"], sk$valeur[sk$variante == "non_tronquee"])))
})
verifier("FR13 (N) non-ingérence : deux plans qui ne diffèrent que par la sensibilité (âges, taux, convention, grille, variante de méthode) rendent x$table identical() et les autres éléments de l'étape identical() (resultat hors sensibilite_variantes et sensibilite, diagnostics hors leurs deux décomptes) ; rien dans x$table (mutation : table de variante écrite dans x$table)", {
  x2 <- construire(plan_f(fermeture = sans_variante(fe(ages_sensibilite = 70, taux_techniques = 0.04, convention_paiement = "echu",
                                                       variantes_age_fin_table = numeric(0)))))
  r1 <- XD$etapes$fermeture; r2 <- x2$etapes$fermeture
  hors <- function(l, n) l[setdiff(names(l), n)]
  tous(list(table = identical(XD$table, x2$table),
            resultat = identical(hors(r1$resultat, c("sensibilite_variantes", "sensibilite")),
                                 hors(r2$resultat, c("sensibilite_variantes", "sensibilite"))),
            diagnostics = identical(hors(r1$diagnostics, c("variantes", "lignes_sensibilite")),
                                    hors(r2$diagnostics, c("variantes", "lignes_sensibilite"))),
            autres_etapes = identical(XD$etapes[setdiff(names(XD$etapes), "fermeture")],
                                      x2$etapes[setdiff(names(x2$etapes), "fermeture")]),
            noms_table = identical(names(XD$table), c("axes", "cles", "valeurs", "sorties", "intensite_analytique", "zone_fermee",
                                                      "marge", "ponderation"))))
})
verifier("FR14 (N) permuter les segments déclarés (F, H) et leurs paramètres, variante comprise, ne change pas la sensibilité (identical() ; ordre des segments de la table construite ; mutation : paramètres de variante lus dans l'ordre déclaré)", {
  p <- c(2L, 1L)
  f <- FERM
  for (n in c("cle_sexe", "age_raccordement", "age_fin_table", "provenance_age_fin_table", "age_min_ajustement",
              "age_max_ajustement", "variante_age_raccordement", "variante_age_fin_table", "variante_age_min_ajustement",
              "variante_age_max_ajustement")) f[[n]] <- f[[n]][p]
  x2 <- construire(plan_f(fermeture = f))
  identical(x2$etapes$fermeture$resultat$sensibilite, SD$sensibilite) &&
    identical(x2$etapes$fermeture$resultat$sensibilite_variantes, SD$sensibilite_variantes)
})
verifier("FR15 (N) forme : sensibilite_variantes, une ligne par (segment, variante), segments dans l'ordre de la table construite, variantes dans l'ordre table_finale, non_tronquee, age_fin_table (omega' croissants), methode, methode_non_tronquee ; colonnes et types ; sensibilite : segments x variantes x (2 + taux) x âges lignes, ordre segment, variante, grandeur, taux, âge ; écart et écart relatif exactement nuls sur table_finale ; décomptes des diagnostics (valeurs calculées à la main)", {
  v <- SD$sensibilite_variantes; s <- SD$sensibilite; vk <- SK$sensibilite_variantes
  cols_v <- c("sexe", "variante", "methode", "age_raccordement", "age_fin_table", "age_min_ajustement", "age_max_ajustement",
              "c_estime", "ln_b_estime", "l_fin_sur_l_raccordement", "age_troncature_serie", "majorant_reste_relatif", "etat")
  cols_s <- c("sexe", "variante", "age_fin_table", "grandeur", "age", "taux", "valeur", "part_zone_fermee",
              "valeur_table_finale", "ecart", "ecart_relatif", "etat")
  attendu_v <- rep(c("table_finale", "age_fin_table", "age_fin_table", "age_fin_table", "methode", "methode_non_tronquee"), 2L)
  bloc <- data.frame(grandeur = rep(c("esperance_vie_abregee", "esperance_vie_complete", "facteur_rente", "facteur_rente"), each = 4L),
                     taux = rep(c(NA, NA, 0, 0.025), each = 4L), age = rep(c(40L, 60L, 87L, 95L), 4L), stringsAsFactors = FALSE)
  premier <- s[s$sexe == "F" & s$variante == "table_finale", ]
  tous(list(
    colonnes_v = identical(names(v), cols_v), colonnes_s = identical(names(s), cols_s),
    types = identical(vapply(v, typeof, ""), stats::setNames(c("character", "character", "character", "integer", "integer", "integer",
                                                                 "integer", "double", "double", "double", "integer", "double",
                                                                 "character"), cols_v)) &&
      identical(vapply(s, typeof, ""), stats::setNames(c("character", "character", "integer", "character", "integer", "double",
                                                           "double", "double", "double", "double", "double", "character"), cols_s)),
    ordre_v = identical(v$sexe, rep(c("F", "H"), each = 6L)) && identical(v$variante, attendu_v) &&
      identical(v$age_fin_table, c(115L, 100L, 110L, 115L, 115L, NA, 110L, 100L, 110L, 115L, 110L, NA)),
    ordre_k = identical(vk$variante, rep(c("table_finale", "non_tronquee", "age_fin_table", "age_fin_table", "methode",
                                            "methode_non_tronquee"), 2L)),
    lignes = nrow(s) == 2L * 6L * (2L + 2L) * 4L,
    ordre_s = identical(premier$grandeur, bloc$grandeur) && identical(premier$taux, bloc$taux) && identical(premier$age, bloc$age) &&
      identical(unique(s$variante[s$sexe == "F"]), unique(attendu_v)),
    nuls = identical(s$ecart[s$variante == "table_finale"], rep(0, 32L)) &&
      identical(s$ecart_relatif[s$variante == "table_finale"], rep(0, 32L)),
    etats = all(s$etat == "produite") && all(v$etat == "produite"),
    na = all(is.na(v$ln_b_estime[v$methode == "denuit_goderniaux"])) &&
      all(is.na(v$l_fin_sur_l_raccordement[v$variante == "methode_non_tronquee"])) &&
      all(is.na(v$age_troncature_serie[v$variante != "methode_non_tronquee"])),
    diagnostics = identical(XD$etapes$fermeture$diagnostics[c("variantes", "lignes_sensibilite")],
                            list(variantes = 12L, lignes_sensibilite = 192L))))
})
# Critère de la spécification (FR16) précisé : le motif
# « (rente|esperance)[A-Za-z_]* <- function » de la spécification trouve aussi
# controler_recettes_concurrentes() (R/donnees.R, « concur-rentes ») ; le
# motif ci-dessous exige que « rente » ou « esperance » commence le nom ou
# suive un souligné.
verifier("FR16 (N) unicité (ADR 0020, point 10.1 ; spécification, FR16) : une seule définition de facteur_rente dans R/, dans R/fermeture.R, et aucune autre définition d'un nom dont un mot (début ou après un souligné) commence par rente ou esperance (grep)", {
  fichiers <- list.files(file.path(RACINE, "R"), pattern = "[.]R$", full.names = TRUE)
  trouve <- function(motif) unlist(lapply(fichiers, function(f) {
    l <- readLines(f, encoding = "UTF-8", warn = FALSE)
    k <- grep(motif, l)
    if (length(k)) paste(basename(f), k, sep = ":") else character(0)
  }))
  a <- trouve("^[[:space:]]*facteur_rente[[:space:]]*<-[[:space:]]*function")
  b <- trouve("^[[:space:]]*([A-Za-z0-9_.]*_)?(rente|esperance)[A-Za-z0-9_.]*[[:space:]]*<-[[:space:]]*function")
  if (length(a) == 1L && startsWith(a, "fermeture.R:") && identical(a, b)) TRUE
  else sprintf("définitions %s ; noms en rente ou esperance %s", paste(a, collapse = ", "), paste(b, collapse = ", "))
})
verifier("FR17 (P) aller-retour lire_plan(ecrire_plan(p)) identical() avec numeric(0) et « aucune », et avec une variante de méthode, sous la locale de la session et sous LC_CTYPE = C ; rejouer_fiche() identical() hors execution ; VERSION_FICHE 8 (#541)", {
  sous_c <- function(expr) {
    ancienne <- Sys.getlocale("LC_CTYPE"); on.exit(Sys.setlocale("LC_CTYPE", ancienne)); Sys.setlocale("LC_CTYPE", "C")
    force(expr)
  }
  cn <- function(p) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES, tablexp:::ordres_canoniques())
  p1 <- cn(plan_f(fermeture = sans_variante(fe(variantes_age_fin_table = numeric(0)))))
  p2 <- cn(plan_f())
  r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(XD$fiche)), tables_reference = list(tv = T_HF))
  tous(list(vide = identical(lire_plan(ecrire_plan(p1)), p1), vide_c = sous_c(identical(lire_plan(ecrire_plan(p1)), p1)),
            variante = identical(lire_plan(ecrire_plan(p2)), p2), variante_c = sous_c(identical(lire_plan(ecrire_plan(p2)), p2)),
            aucune = identical(p1$etapes$fermeture$variante_methode, "aucune") &&
              identical(p1$etapes$fermeture$variantes_age_fin_table, numeric(0)),
            rejeu = identical(sans_execution(r$construction), sans_execution(XD)),
            version = identical(XD$fiche$version_fiche, 8L)))
})
verifier("paramètres de l'étape : paramètres déclarés en échos dans l'ordre du catalogue (variante comprise) ; six lignes de statut de la sensibilité après celles de la méthode, textes de STATUTS_SENSIBILITE_FERMETURE (visés le 02/12/2026) ; « sans objet sinon » et Denuit-Goderniaux réajusté cités (valeur écrite à la main)", {
  p <- XD$etapes$fermeture$parametres; st <- p$statuts
  tous(list(noms = identical(names(p), c(intersect(tablexp:::PARAMETRES_ETAPES$fermeture$parametre, names(FERM)),
                                         "plage_table_construite", "forme", "reference_methode", "ecarts", "statuts")),
            echos = identical(p[c("ages_sensibilite", "taux_techniques", "convention_paiement", "variantes_age_fin_table",
                                  "variante_methode", "variante_age_fin_table")],
                              FERM[c("ages_sensibilite", "taux_techniques", "convention_paiement", "variantes_age_fin_table",
                                     "variante_methode", "variante_age_fin_table")]),
            lignes = identical(st$grandeur[12:17], c("esperance_vie_abregee", "esperance_vie_complete", "facteur_rente",
                                                     "part_zone_fermee", "ecart_variante", "non_tronquee")) &&
              identical(st$statut[12:17], tablexp:::texte_moteur(tablexp:::STATUTS_SENSIBILITE_FERMETURE)$statut) &&
              nrow(st) == 17L,
            textes = grepl("quand elles sont de Kannisto (K2, K1), sans objet sinon ;", st$statut[17L], fixed = TRUE) &&
              grepl("sous Denuit-Goderniaux, c est réajusté pour chaque ω′ : l'écart mêle forme et troncature", st$statut[16L], fixed = TRUE) &&
              grepl("qui diffère de e_x + ½ (répartition uniforme, non retenue)", st$statut[13L], fixed = TRUE),
            constantes = identical(tablexp:::CONVENTIONS_PAIEMENT_FERMETURE, c("a_echoir", "echu")) &&
              identical(tablexp:::VARIANTE_METHODE_AUCUNE, "aucune") &&
              identical(tablexp:::SERIE_KANNISTO_EPSILON, .Machine$double.eps) &&
              identical(tablexp:::VARIANTES_SENSIBILITE, c("table_finale", "non_tronquee", "age_fin_table", "methode",
                                                            "methode_non_tronquee"))))
})

# --- C. Refus du plan ---------------------------------------------------------------

for (m in c("denuit_goderniaux", "kannisto_k2", "kannisto_k1")) for (n in c("variante_age_raccordement", "variante_age_fin_table",
                                                                              "variante_age_min_ajustement", "variante_age_max_ajustement")) {
  verifier(sprintf("refus (N) variante_methode = %s, %s absent -> parametre_manquant (module construire_table, aucun défaut ; mutation : condition variante_methode retirée du catalogue)", m, n), {
    f <- fe(variante_methode = m); f[[n]] <- NULL
    r <- rv(f)
    tous(list(motif = controle(r, "parametre_manquant", module = "construire_table"), detail = identical(r$details$parametre, n)))
  })
}
verifier("refus (N) variante_age_raccordement présent sous variante_methode = aucune -> parametre_inattendu (module construire_table ; mutation : paramètre de variante sans condition)", {
  f <- sans_variante(FERM); f$variante_age_raccordement <- c(86, 88)
  r <- rv(f)
  tous(list(motif = controle(r, "parametre_inattendu", module = "construire_table", fragment = "variante_methode"),
            detail = identical(r$details$parametre, "variante_age_raccordement")))
})
# Un cas par contrainte : libellé, fermeture, motif attendu, mutation, fragment
# du message (NULL : non cherché).
CAS_REFUS <- list(
  list("âges integer", fe(ages_sensibilite = c(60L, 87L)), "ages_sensibilite_invalides", "type integer admis"),
  list("âge non entier", fe(ages_sensibilite = c(60, 87.5)), "ages_sensibilite_invalides", "valeurs_entieres_double() retiré"),
  list("âges non croissants", fe(ages_sensibilite = c(87, 60)), "ages_sensibilite_invalides", "tri silencieux"),
  list("âges en double", fe(ages_sensibilite = c(60, 60)), "ages_sensibilite_invalides", "croissance large admise"),
  list("âges vides", fe(ages_sensibilite = numeric(0)), "ages_sensibilite_invalides", "longueur nulle admise"),
  list("âge NA", fe(ages_sensibilite = c(60, NA)), "ages_sensibilite_invalides", "NA admis"),
  list("taux NA", fe(taux_techniques = c(0, NA)), "taux_techniques_invalides", "NA admis"),
  list("taux Inf", fe(taux_techniques = c(0, Inf)), "taux_techniques_invalides", "Inf admis"),
  list("taux integer", fe(taux_techniques = 0L), "taux_techniques_invalides", "type integer admis"),
  list("taux négatif (M664)", fe(taux_techniques = c(-0.01, 0)), "taux_techniques_invalides", "i > -1 admis"),
  list("taux non croissants", fe(taux_techniques = c(0.025, 0)), "taux_techniques_invalides", "tri silencieux"),
  list("taux vides", fe(taux_techniques = numeric(0)), "taux_techniques_invalides", "longueur nulle admise"),
  list("convention de longueur 2", fe(convention_paiement = c("a_echoir", "echu")), "convention_paiement_invalide",
       "longueur non contrôlée"),
  list("convention continu (interne, M665)", fe(convention_paiement = "continu"), "convention_paiement_invalide",
       "convention interne admise au plan"),
  list("convention NA", fe(convention_paiement = NA_character_), "convention_paiement_invalide", "NA admis"),
  list("omega' = 131", fe(variantes_age_fin_table = c(100, 131)), "variantes_age_fin_table_invalides", "borne AGE_ABERRANT retirée"),
  list("omega' non croissants", fe(variantes_age_fin_table = c(110, 100)), "variantes_age_fin_table_invalides", "tri silencieux"),
  list("omega' integer", fe(variantes_age_fin_table = 100L), "variantes_age_fin_table_invalides", "type integer admis"),
  list("omega' non entier", fe(variantes_age_fin_table = 100.5), "variantes_age_fin_table_invalides", "valeurs_entieres_double() retiré"),
  list("omega' = max(plage) = 90", fe(variantes_age_fin_table = 90), "variante_age_fin_table_hors_domaine",
       "omega' > max(plage) relâché", "segment sexe = « H »"),
  list("omega' = x_r du segment F (91)", fe(age_raccordement = c(86, 91), variante_age_raccordement = c(86, 91),
                                            variantes_age_fin_table = 91), "variante_age_fin_table_hors_domaine",
       "omega' > x_r relâché", c("segment sexe = « F »", "variante 91", "segment (91)")),
  list("variante_methode = kannisto", fe(variante_methode = "kannisto"), "variante_methode_invalide",
       "controler_variante_methode_fermeture() retiré"),
  list("variante_methode double (contrôlée avant controler_parametres_condition())", fe(variante_methode = 1),
       "variante_methode_invalide", "contrôle placé après controler_parametres_condition() (stop())"),
  list("variante_methode NA", fe(variante_methode = NA_character_), "variante_methode_invalide", "NA admis"),
  list("x_r de variante de longueur 1", fe(variante_age_raccordement = 86), "longueur_parametre_fermeture",
       "longueurs de la variante non contrôlées", c("Fermeture, variante de méthode :", "« variante_age_raccordement »")),
  list("x_r de variante non entier", fe(variante_age_raccordement = c(86.5, 88)), "age_raccordement_invalide",
       "x_r de la variante non contrôlé", "(variante_age_raccordement)"),
  list("omega de variante = 131", fe(variante_age_fin_table = c(131, 115)), "age_fin_table_invalide",
       "borne AGE_ABERRANT de la variante retirée", "(variante_age_fin_table)"),
  list("omega de variante = max(plage)", fe(variante_age_fin_table = c(90, 115)), "age_fin_table_dans_plage",
       "R2 de la variante retiré", "Fermeture, variante de méthode, segment sexe = « H »"),
  list("plage de variante x* = x_max", fe(variante_age_min_ajustement = c(90, 82)), "plage_ajustement_invalide",
       "plage de la variante non contrôlée", "Fermeture (Kannisto K1), variante de méthode, segment sexe = « H »"),
  list("x_r de variante avant x*", fe(variante_age_raccordement = c(79, 88)), "raccordement_avant_ajustement",
       "x_r >= x* de la variante retiré", "variante de méthode"),
  list("âge = omega de H (110)", fe(ages_sensibilite = c(60, 110), variantes_age_fin_table = numeric(0)), "age_sensibilite_hors_table",
       "x < omega relâché en x <= omega", c("segment sexe = « H »", "l'âge de fin de table (110)")),
  list("âge = omega' (100)", fe(ages_sensibilite = c(60, 100)), "age_sensibilite_hors_table",
       "âges non confrontés à la grille omega'", "un âge de fin de table de variante (100)"),
  list("âge = omega de la variante de méthode (105 < omega)", fe(ages_sensibilite = c(60, 105), variantes_age_fin_table = numeric(0),
                                                             variante_age_fin_table = c(105, 115)), "age_sensibilite_hors_table",
       "âges non confrontés à l'omega de la variante", "l'âge de fin de table de la variante de méthode (105)"),
  list("âge < min(plage) (39)", fe(ages_sensibilite = c(39, 60)), "age_sensibilite_hors_table", "borne inférieure retirée",
       "premier âge de la plage de la table construite (40)"))
for (cas in CAS_REFUS)
  verifier(sprintf("refus (N) %s -> %s (mutation : %s)", cas[[1L]], cas[[3L]], cas[[4L]]),
           controle(rv(cas[[2L]]), cas[[3L]], fragment = if (length(cas) >= 5L) cas[[5L]]))
verifier("refus : bords admis : âge = omega - 1 (109 pour H, sans grille), omega' = 130, omega' = max(plage) + 1 = 91, taux 0, âge = min(plage) ; détail objet = variante sur un refus réemployé", tous(list(
  age = is.null(rv(fe(ages_sensibilite = c(60, 109), variantes_age_fin_table = numeric(0)))),
  omega_130 = is.null(rv(fe(variantes_age_fin_table = c(100, 130)))),
  omega_91 = is.null(rv(fe(variantes_age_fin_table = 91, ages_sensibilite = c(40, 90)))),
  taux_0 = is.null(rv(fe(taux_techniques = 0))),
  objet = identical(rv(fe(variante_age_fin_table = c(90, 115)))$details$objet, "variante"),
  principal = is.null(rv(fe(age_fin_table = c(90, 115)))$details$objet))))
verifier("refus (N) messages de la fermeture principale inchangés par la mention de variante (texte vide) : « Fermeture, segment sexe = « H » : l'âge de fin de table 90 » (mutation : mention non vide sous la fermeture principale)",
         controle(rv(fe(age_fin_table = c(90, 115))), "age_fin_table_dans_plage",
                  fragment = "Fermeture, segment sexe = « H » : l'âge de fin de table 90 n'est pas"))

# --- D. Refus à l'exécution de la variante ----------------------------------------

J_EI <- JEU[c("sexe", "age", "evenements", "exposition_initiale")]
R_EI <- ROLES[c("sexe", "age", "evenements", "exposition_initiale")]
plan_ei <- function(f) { p <- plan_f(fermeture = f, pos = NULL, lissage = LIS); p$etapes$brut$estimateurs <- "binomial"; p }
verifier("refus (N) variante K2 sous agrégats sans exposition centrale (fermeture principale Denuit-Goderniaux admise) -> kannisto_k2_exposition_centrale_absente, mention « variante de méthode », détail objet = variante (mutation : variante non ajustée)", {
  r <- refus_de(construire(plan_ei(fe(variante_methode = "kannisto_k2", variantes_age_fin_table = numeric(0))), J_EI, R_EI))
  tous(list(motif = controle(r, "kannisto_k2_exposition_centrale_absente", fragment = "Fermeture (Kannisto K2), variante de méthode :"),
            objet = identical(r$details$objet, "variante")))
})
verifier("refus (N) ordre : la fermeture principale K2 refusée l'est avant sa variante (message sans mention de variante, aucun détail objet ; mutation : variantes ajustées avant la fermeture principale)", {
  r <- refus_de(construire(plan_ei(fe(methode = "kannisto_k2", variante_methode = "kannisto_k2", variantes_age_fin_table = numeric(0))),
                           J_EI, R_EI))
  tous(list(motif = controle(r, "kannisto_k2_exposition_centrale_absente", fragment = "Fermeture (Kannisto K2) : le maximum"),
            objet = is.null(r$details$objet)))
})
verifier("refus (N) valeur dégénérée sous omega' (Denuit-Goderniaux, c réajusté) : mention « variante d'âge de fin de table 120 » dans le message (valeurs_denuit_goderniaux(), appel direct ; mutation : mention absente)",
         controle(refus_de(tablexp:::valeurs_denuit_goderniaux(-1, 90, 120, c(sexe = "H"), 120)), "denuit_goderniaux_valeur_degeneree",
                  fragment = "Fermeture (Denuit-Goderniaux), variante d'âge de fin de table 120, segment sexe = « H »"))

# --- E. Contre-vérification par lifecontingencies (#438) -----------------------------
#
# facteur_rente() contre les valeurs axn_advance (ä, à échoir), axn_arrears (a,
# échu) et exn_curtate (e, au taux 0) du package lifecontingencies, sur les jeux
# J1 à J4 de tests/contre_verification/jeu_facteur_rente.csv (J1 : Gompertz-
# Makeham fermée en 110 ; J2 : la même sans q = 1, convention R1 ; J3 :
# Gompertz-Makeham puis Kannisto, fermée en 120 ; J4 : q = 0 puis q = 1 - 1e-12,
# convention R1). Relevé valeurs_facteur_rente_lifecontingencies.csv, produit
# hors CI par tests/contre_verification/facteur_rente_lifecontingencies.R
# (commit 11a280a, R 4.3.3, lifecontingencies 1.6.0, étalonnage E1 à E3
# conforme ; ADR 0002, troisième annotation du 16/10/2026 ; M682 (i)), lu ici à
# l'exécution : décision du mainteneur du 05/12/2026, précédents
# test_lissage_quadratique.R, section I, et test_fermeture.R (relevé ELT). Le
# test contrôle l'en-tête du relevé (version de R, version de
# lifecontingencies, étalonnage) et sa couverture (jeu, âge, grandeur, taux de
# la grille du script) : un relevé tronqué ou régénéré sous une autre version
# fait échouer le test, il ne passe pas en silence.
# Statut : contre-vérification, tolérance de MESURE et non borne garantie :
# écart relatif <= 1e-12, contre des écarts maximaux mesurés de 2,33e-15 sur ä
# (J3), 2,11e-15 sur a (J3) et 4,44e-16 sur e (J1 à J3) ; marge d'environ 4e2.
# Un dépassement n'est pas à absorber en élargissant la tolérance : question à
# actuary. Écart de convention (spécification de #432, § 4) : aucun mesuré ; la
# convention R1 (J2, J4 : somme jusqu'au dernier âge à valeur, terme compris)
# est celle d'axn() et d'exn() quand n est passé (étalonnage E3 conforme, relevé).
# Non couvert, par construction du script : le nombre de termes `n` par défaut
# d'axn() et d'exn() (toujours passé explicitement au relevé), e̊ (exn(type =
# "complete"), contre-vérifié par FR1 et FR5), les taux hors de 0 à 5 %.

FICHIER_FR_LC <- file.path(RACINE, "tests", "contre_verification", "valeurs_facteur_rente_lifecontingencies.csv")
FICHIER_JEU_FR <- file.path(RACINE, "tests", "contre_verification", "jeu_facteur_rente.csv")
VERSION_LC <- "# lifecontingencies : 1.6.0"
TOL_LC <- 1e-12
AGES_LC <- c(0L, 20L, 50L, 65L, 85L, 100L, 105L)
TAUX_LC <- c(0, 0.01, 0.025, 0.05)
PAIEMENT_LC <- c(axn_advance = "a_echoir", axn_arrears = "echu", exn_curtate = "echu")
CONVENTION_LC <- c(J1 = "fermee", J2 = "R1", J3 = "fermee", J4 = "R1")
# Relevé et jeux lus une fois ; NULL si l'un des fichiers manque.
LC <- local({
  if (!file.exists(FICHIER_FR_LC) || !file.exists(FICHIER_JEU_FR)) return(NULL)
  l <- readLines(FICHIER_FR_LC, warn = FALSE, encoding = "UTF-8")
  v <- utils::read.csv(text = l[!startsWith(l, "#")], colClasses = "character", stringsAsFactors = FALSE)
  v$age <- as.integer(v$age); v$taux <- as.numeric(v$taux); v$valeur <- as.numeric(v$valeur)
  j <- utils::read.csv(FICHIER_JEU_FR, comment.char = "#", stringsAsFactors = FALSE,
                       colClasses = c("character", "integer", "character", "character"))
  j$qx <- as.numeric(j$qx)
  list(entete = l[startsWith(l, "#")], releve = v, jeu = j)
})
absent_lc <- "relevé ou jeu absent (à produire par facteur_rente_lifecontingencies.R)"
# q d'un jeu, par âge croissant (âges 0 à n - 1).
q_lc <- function(j) { t <- LC$jeu[LC$jeu$jeu == j, , drop = FALSE]; t$qx[order(t$age)] }
# Dernier âge à valeur : dernier âge du jeu (fermée) ou âge qui le suit (R1).
dernier_lc <- function(j) length(q_lc(j)) - 1L + if (identical(unname(CONVENTION_LC[j]), "R1")) 1L else 0L
# Écarts relatifs de facteur_rente(q, ...) au relevé, pour la grandeur g du jeu j ;
# f remplace la fonction éprouvée et taux_f le taux passé (témoins).
ecarts_lc <- function(j, g, q = q_lc(j), paiement = PAIEMENT_LC[[g]], f = FR, taux_f = identity) {
  w <- LC$releve[LC$releve$jeu == j & LC$releve$grandeur == g, , drop = FALSE]
  m <- vapply(seq_len(nrow(w)), function(k) f(q, 0, w$age[k], taux_f(w$taux[k]), paiement)$valeur[1L, 1L], 0)
  abs(m / w$valeur - 1)
}
verifier("CV-LC1 (N) en-tête du relevé de facteur_rente() par lifecontingencies : version de R, version de lifecontingencies (1.6.0), date, étalonnage E1 (écarts <= 1e-12), E2 (getOmega() = 2) et E3 (R1) conforme (mutation : relevé régénéré sous une autre version ou étalonnage en échec)",
         if (is.null(LC)) absent_lc else {
           h <- LC$entete
           e1 <- grep("^# etalonnage E1 : ecarts relatifs ", h, value = TRUE)
           ec <- if (length(e1) == 1L) as.numeric(strsplit(sub(" \\(<= 1e-12\\)$", "", sub("^# etalonnage E1 : ecarts relatifs ", "", e1)), ", ")[[1L]]) else NA_real_
           ok <- function(cond, msg) if (isTRUE(cond)) TRUE else msg
           tous(list(
             r = ok(sum(grepl("^# R : R version [0-9]+\\.[0-9]+\\.[0-9]+ ", h)) == 1L, "en-tête : version de R absente"),
             lc = ok(VERSION_LC %in% h, sprintf("en-tête : « %s » absent", VERSION_LC)),
             date = ok(sum(grepl("^# date : [0-9]{4}-[0-9]{2}-[0-9]{2} ", h)) == 1L, "en-tête : date absente"),
             e1 = ok(length(ec) == 3L && !anyNA(ec) && all(ec <= 1e-12), "étalonnage E1 absent ou en échec"),
             e2 = ok("# etalonnage E2 : getOmega() = 2" %in% h, "étalonnage E2 absent ou en échec"),
             e3 = ok(sum(grepl("^# etalonnage E3 \\(R1\\) : .*: conforme$", h)) == 1L, "étalonnage E3 (R1) absent ou non conforme")))
         })
verifier("CV-LC2 (N) jeu fixé et couverture du relevé : J1 à J4 (âges 0 à n - 1 contigus ; q = 1 au dernier âge des jeux fermés J1 et J3, q < 1 partout sous R1 pour J2 et J4) ; le relevé porte, par jeu, exactement les âges de la grille (0, 20, 50, 65, 85, 100, 105) inférieurs au dernier âge à valeur, aux taux 0, 1 %, 2,5 % et 5 % pour ä et a, au taux 0 pour e, sans doublon ni valeur manquante (mutation : ligne du relevé supprimée ou dupliquée)",
         if (is.null(LC)) absent_lc else {
           ok <- function(cond, msg) if (isTRUE(cond)) TRUE else msg
           cle <- function(a, g, i) sprintf("%d|%s|%.17g", a, g, i)
           tous(setNames(lapply(names(CONVENTION_LC), function(j) {
             t <- LC$jeu[LC$jeu$jeu == j, , drop = FALSE]; q <- q_lc(j); d <- dernier_lc(j); ages <- AGES_LC[AGES_LC < d]
             attendu <- c(as.vector(outer(ages, TAUX_LC, function(a, i) cle(a, "axn_advance", i))),
                          as.vector(outer(ages, TAUX_LC, function(a, i) cle(a, "axn_arrears", i))), cle(ages, "exn_curtate", 0))
             w <- LC$releve[LC$releve$jeu == j, , drop = FALSE]
             ok(identical(sort(t$age), 0:(length(q) - 1L)) && identical(unique(t$convention), unname(CONVENTION_LC[j])) &&
                  !anyNA(q) && all(q >= 0 & q <= 1) &&
                  (if (identical(unname(CONVENTION_LC[j]), "R1")) all(q < 1) else q[length(q)] == 1 && all(q[-length(q)] < 1)) &&
                  identical(sort(cle(w$age, w$grandeur, w$taux)), sort(attendu)) && !anyNA(w$valeur) && all(w$valeur > 0),
                sprintf("jeu %s : jeu fixé ou couverture du relevé différents de l'attendu (%d lignes au relevé, %d attendues)",
                        j, nrow(w), length(attendu)))
           }), names(CONVENTION_LC)))
         })
for (jj in names(CONVENTION_LC))
  verifier(sprintf("CV-LC3 (N) %s (%s) : ä (axn_advance, a_echoir), a (axn_arrears, echu) et e (exn_curtate, echu au taux 0) de facteur_rente() égaux à ceux de lifecontingencies à 1e-12 en relatif, à tous les âges et taux du relevé (écarts maximaux mesurés <= 2,33e-15 ; mutation : sum(e[-1L]) -> sum(e) dans la branche échue, terme du dernier âge à valeur omis sous R1, taux ou q altéré)",
                   jj, CONVENTION_LC[[jj]]),
           if (is.null(LC)) absent_lc else {
             tous(setNames(lapply(names(PAIEMENT_LC), function(g) {
               e <- ecarts_lc(jj, g); n <- sum(LC$releve$jeu == jj & LC$releve$grandeur == g)
               if (length(e) == n && n > 0L && !anyNA(e) && max(e) <= TOL_LC) TRUE
               else sprintf("%d écart(s) comparé(s) sur %d, écart relatif maximal %.3g", length(e), n, suppressWarnings(max(e)))
             }), names(PAIEMENT_LC)))
           })
verifier("CV-LC4 (N) témoin de sensibilité de la comparaison : un taux altéré de 1e-9 en relatif, ou le terme du dernier âge à valeur omis sous R1 (J2, q du dernier âge retiré), ou le paiement échu confronté à ä, donnent un écart relatif > 1e-12 au relevé (la tolérance de CV-LC3 ne rend pas la comparaison vide ; mutations mesurées : 8,6e-10, 7,5e-3 et 0,55 sur J1 et J2)",
         if (is.null(LC)) absent_lc else {
           tous(list(
             taux = all(vapply(names(CONVENTION_LC), function(j) max(ecarts_lc(j, "axn_advance", taux_f = function(i) i * (1 + 1e-9))) > TOL_LC, NA)),
             dernier_age = { q <- q_lc("J2"); max(ecarts_lc("J2", "axn_advance", q = q[-length(q)])) > TOL_LC },
             paiement = all(vapply(c("J1", "J2"), function(j) max(ecarts_lc(j, "axn_advance", paiement = "echu")) > TOL_LC, NA))))
         })
