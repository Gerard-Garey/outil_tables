# -----------------------------------------------------------------------------
#  tests/unitaires/test_fermeture.R : étape `fermeture` (méthode de
#  Denuit-Goderniaux) et table finale `x$table` (issue #430 ; ADR 0020,
#  points 2 à 16 et annotation du 01/12/2026, M655 ; spécification de
#  l'implémentation et des tests d'actuary-approfondi, commentaire 7324853735
#  de #430, tests T1 à T44 ; E2.12, E2.27)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : constantes, catalogue, motifs, modules,
#    ordre des refus, états, textes fixes ;
#  - identité exacte (identical()) : lignes estimee de la table finale et
#    table construite, intensité et -log1p(-qx), intervalle et
#    stats::poisson.test(), x$table et table_finale() relue, rejeu ;
#  - approximation numérique à tolérance déclarée : c estimé sur sa propre
#    forme (1e-14 en relatif), c et lm() (1e-12), l_omega / l_x_r et produit
#    des (1 - q) (1e-12) ;
#  - résultat exact sur les valeurs enregistrées : T33 (âges en défaut de
#    differences_croissantes).
#  Jeux : agrégats écrits à la main, D = round(E^c mu_vrai) sous une loi de
#  Gompertz-Makeham (2e-4 ; 2,5e-5 ; 1,1), facteurs H = 1 et F = 0,6, sans
#  graine ; table de référence importée écrite à la main ; aucune étape
#  aléatoire. Témoins de mutation : chaque test (N) nomme la mutation qui le
#  fait échouer (règle des témoins, C7 du § 1.49).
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

# --- jeu agrégats écrit à la main, table de référence, plans ---------------------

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
reference <- function(qh = q_ref(1.2), qf = q_ref(0.7))
  table_reference(data.frame(age = rep(0:120, 2L), sexe = rep(c("H", "F"), each = 121L), qx = c(qh, qf),
                             stringsAsFactors = FALSE),
                  "Gompertz-Makeham écrite à la main", "importee", "valeurs écrites dans tests/unitaires/test_fermeture.R")
T_HF <- reference()
POS <- list(methode = "smr", table_reference = "tv", plage_ages = c(40, 90), niveau = 0.95)
LIS <- list(methode = "wh_quadratique", plage_ages = c(40, 90), ordre_difference = 2, critere_lissage = "declare",
            ponderation = "exposition", parametre_lissage = 100)
FERM <- list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = c("H", "F"), cle_segment = character(0),
             age_raccordement = c(86, 88), age_fin_table = c(110, 115),
             provenance_age_fin_table = c("choix de l'entreprise", "valeur de place, jeu écrit à la main"),
             age_min_ajustement = c(80, 82), age_max_ajustement = c(90, 90),
             # Sensibilité (#432) : requise dès que l'étape est au plan (M663).
             ages_sensibilite = c(60, 85), taux_techniques = c(0, 0.02), convention_paiement = "a_echoir",
             variantes_age_fin_table = numeric(0), variante_methode = "aucune")
fe <- function(...) modifier(FERM, ...)
plan_f <- function(fermeture = FERM, pos = POS, lissage = NULL, segmentation = "sexe", par_annee = FALSE,
                   coherence = NULL) {
  e <- list(donnees = list(exclusions = character(0)),
            exposition = list(convention = "dernier_anniversaire", par_annee = par_annee))
  if (!is.null(lissage)) e$brut <- list(estimateurs = c("poisson", "binomial"), niveau = 0.95)
  if (!is.null(lissage)) e$lissage <- lissage
  if (!is.null(pos)) e$positionnement <- pos
  if (!is.null(fermeture)) e$fermeture <- fermeture
  if (!is.null(coherence)) e$coherence_regularite <- coherence
  list(transition = list(depart = "vivant", arrivee = "deces"),
       periode = list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), delai_declaration = 0,
       segmentation = segmentation,
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
       etapes = e)
}
construire <- function(p, donnees = JEU, tables = list(tv = T_HF))
  construire_table(donnees, ROLES, p, tables_reference = if (!is.null(p$etapes$positionnement)) tables)
rv <- function(...) refus_de(valider_plan(plan_f(...)))
X <- construire(plan_f())
X0 <- construire(plan_f(fermeture = NULL))
XL <- construire(plan_f(pos = NULL, lissage = LIS))
F_ <- X$etapes$fermeture
V <- X$table$valeurs
dg <- function(age, qx, a, b, w) tablexp:::ajuster_denuit_goderniaux(age, qx, a, b, w)

# --- A. Méthode de Denuit-Goderniaux ------------------------------------------------

verifier("T1 (P) forme propre : c estimé = c0 à 1e-14 en relatif, R² centré = 1 à 1e-12, q_omega littéral 1 (3 x 3 cas ; approximation numérique, exacte en arithmétique exacte)", {
  ages <- 70:100
  ok <- character(0)
  for (c0 in c(-0.0025, -0.01, -1e-4)) for (w in c(110, 120, 130)) {
    q <- exp(c0 * (w - ages)^2)
    a <- dg(ages, q, 80, 95, w)
    if (abs(a$c - c0) > 1e-14 * abs(c0) || abs(a$r2_centre - 1) > 1e-12 || !identical(a$etat_r2, "produite") ||
        !identical(a$ages, 16L)) ok <- c(ok, sprintf("c0 = %g, omega = %g", c0, w))
  }
  if (length(ok)) paste(ok, collapse = " ; ") else TRUE
})
verifier("T1 (P) q_omega = 1 (littéral) dans la table finale, à chaque segment", {
  fin <- V[V$etat == "fin_de_table", ]
  identical(fin$qx, c(1, 1)) && identical(fin$age[fin$sexe == "H"], 110L) && identical(fin$age[fin$sexe == "F"], 115L)
})
# Table lissée du jeu unitaire, segment H, plage [80, 90], omega = 110.
TLH <- XL$etapes$lissage$resultat$table_lissee
TLH <- TLH[TLH$sexe == "H", ]
P_ <- TLH$age >= 80 & TLH$age <= 90
y_ <- log(TLH$qx[P_]); z_ <- (110 - TLH$age[P_])^2; x_ <- TLH$age[P_]
A_ <- dg(TLH$age, TLH$qx, 80, 90, 110)
verifier("T2 (N) c égal à coef(lm(y ~ z - 1)) à 1e-12 en relatif (mutation : ajustement avec constante)", {
  cl <- unname(stats::coef(stats::lm(y_ ~ z_ - 1)))
  abs(A_$c - cl) <= 1e-12 * abs(cl)
})
verifier("T3 (N) identité des deux temps (C2, exacte en arithmétique exacte) : c = somme z y^ / somme z², y^ ajusté de lm(y ~ x + x²), à 1e-12 en relatif (mutation : plage de la première étape décalée)", {
  yh <- stats::fitted(stats::lm(y_ ~ x_ + I(x_^2)))
  c2 <- sum(z_ * yh) / sum(z_^2)
  abs(A_$c - c2) <= 1e-12 * abs(c2)
})
verifier("T4 (N) R² centré égal à 1 - SCR(lm(y ~ z - 1)) / somme (y - ybar)² à 1e-12 (mutation : R² non centré)", {
  r2 <- 1 - sum(stats::resid(stats::lm(y_ ~ z_ - 1))^2) / sum((y_ - mean(y_))^2)
  abs(A_$r2_centre - r2) <= 1e-12
})
verifier("T4 (N) q constant = 0,1 sur [80, 82] : r2_centre NA, état variance_nulle, c fini", {
  a <- dg(78:84, rep(0.1, 7), 80, 82, 110)
  is.na(a$r2_centre) && identical(a$etat_r2, "variance_nulle") && is.finite(a$c) && a$c < 0
})
verifier("T5 (N) c < 0, q strictement croissant sur [x_r, omega - 1], q_(omega-1) < 1 (jeu de T22 ; mutation : signe de c inversé)", {
  s <- F_$resultat$segments
  af <- F_$resultat$ages_fermes
  all(s$c_estime < 0) && all(vapply(split(af, af$sexe), function(d) {
    q <- d$qx[d$etat != "fin_de_table"]; all(diff(q) > 0) && q[length(q)] < 1 }, NA))
})
verifier("T6 (N) valeurs dégénérées : q = 1 (c = -1e-17, x = 119, omega = 120) et q = 0 (c = -1, x = 90, omega = 120) refusées denuit_goderniaux_valeur_degeneree (mutation : contrôle retiré)", tous(list(
  un = controle(refus_de(tablexp:::valeurs_denuit_goderniaux(-1e-17, 119, 120)), "denuit_goderniaux_valeur_degeneree"),
  zero = controle(refus_de(tablexp:::valeurs_denuit_goderniaux(-1, 90, 120)), "denuit_goderniaux_valeur_degeneree"),
  segment = controle(refus_de(tablexp:::valeurs_denuit_goderniaux(-1, 90, 120, c(sexe = "H"))),
                     "denuit_goderniaux_valeur_degeneree", fragment = "segment sexe = « H »"))))

# --- B. Plan (valider_plan) -----------------------------------------------------------

verifier("T7 (P) plan fermé valide (provenance accentuée) : valider_plan() passe, canoniser_plan() idempotente, aller-retour ecrire_plan() / lire_plan() identical(), sous la locale de la session et sous LC_CTYPE = C", {
  cn <- function(p) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES,
                                             tablexp:::ordres_canoniques())
  p <- plan_f()
  c1 <- cn(p)
  sous_c <- function(expr) {
    ancienne <- Sys.getlocale("LC_CTYPE"); on.exit(Sys.setlocale("LC_CTYPE", ancienne)); Sys.setlocale("LC_CTYPE", "C")
    force(expr)
  }
  tous(list(valide = isTRUE(is.null(refus_de(valider_plan(p)))),
            utf8 = identical(Encoding(p$etapes$fermeture$provenance_age_fin_table[2L]), "UTF-8"),
            idempotente = identical(cn(c1), c1),
            ordre_recu = identical(c1$etapes$fermeture$cle_sexe, c("H", "F")),
            aller_retour = identical(lire_plan(ecrire_plan(c1)), c1),
            aller_retour_c = sous_c(identical(lire_plan(ecrire_plan(c1)), c1))))
})
verifier("T7 (P) sous LC_CTYPE = C, une provenance non ASCII sans codage déclaré est refusée (chaine_codage_indetermine, #417)", {
  inconnue <- rawToChar(as.raw(c(0x61, 0xc3, 0xa9)))
  ancienne <- Sys.getlocale("LC_CTYPE"); on.exit(Sys.setlocale("LC_CTYPE", ancienne)); Sys.setlocale("LC_CTYPE", "C")
  p <- plan_f(fermeture = fe(provenance_age_fin_table = c(inconnue, "b")))
  r <- refus_de(ecrire_plan(p))
  !is.null(r) && identical(r$motif, "chaine_codage_indetermine")
})
for (n in names(FERM)) {
  verifier(sprintf("T8 (N) paramètre %s retiré -> parametre_manquant, details$parametre exact (aucun défaut ; mutation : défaut donné à la provenance)", n), {
    f <- FERM; f[[n]] <- NULL
    r <- refus_de(valider_plan(plan_f(fermeture = f)))
    if (is.null(r)) "aucun refus" else if (!identical(r$motif, "parametre_manquant")) sprintf("motif %s", r$motif)
    else if (!identical(r$details$parametre, n)) sprintf("details$parametre %s", paste(r$details$parametre, collapse = ","))
    else TRUE
  })
}
verifier("T9 (N) PARAMETRES_ETAPES$fermeture : 27 paramètres dans l'ordre, types, 12 sans condition ; sous methode : 2 sous denuit_goderniaux, kannisto_k2 ou kannisto_k1 (#431) et 5 sous coale_kisker (#433) ; sous variante_methode : x_r et omega sous les quatre méthodes, x* et x_max sous les trois premières (#432), 4 sous coale_kisker (#433) ; recette NA partout (aucun défaut)", {
  p <- tablexp:::PARAMETRES_ETAPES$fermeture
  trois <- c("denuit_goderniaux", "kannisto_k2", "kannisto_k1")
  identical(p$parametre, c("methode", "niveau", "cle_sexe", "cle_segment", "age_raccordement", "age_fin_table",
                           "provenance_age_fin_table", "age_min_ajustement", "age_max_ajustement", "age_terminal",
                           "force_terminale", "provenance_force_terminale", "decalage_debut_fenetre_pente",
                           "decalage_fin_fenetre_pente", "ages_sensibilite",
                           "taux_techniques", "convention_paiement", "variantes_age_fin_table", "variante_methode",
                           "variante_age_raccordement", "variante_age_fin_table", "variante_age_min_ajustement",
                           "variante_age_max_ajustement", "variante_age_terminal", "variante_force_terminale",
                           "variante_decalage_debut_fenetre_pente", "variante_decalage_fin_fenetre_pente")) &&
    identical(p$type, c("character", "double", "character", "character", "double", "double", "character", "double",
                        "double", "double", "double", "character", "double", "double", "double", "double", "character",
                        "double", "character", "double", "double", "double", "double", "double", "double", "double",
                        "double")) &&
    all(is.na(p$recette)) && identical(which(is.na(p$selon)), c(1:7, 15:19)) &&
    identical(p$selon[c(8:14, 20:27)], c(rep("methode", 7L), rep("variante_methode", 8L))) &&
    identical(unclass(p$valeurs)[c(8:9, 22:23)], rep(list(trois), 4L)) &&
    identical(unclass(p$valeurs)[c(20:21)], rep(list(c(trois, "coale_kisker")), 2L)) &&
    identical(unclass(p$valeurs)[c(10:14, 24:27)], rep(list("coale_kisker"), 9L)) &&
    all(lengths(unclass(p$valeurs)[c(1:7, 15:19)]) == 0L)
})
# Un cas par contrainte : libellé, fermeture, motif attendu, mutation qui
# fait échouer le cas (règle des témoins), fragment du message (NULL : non
# cherché).
CAS_T10 <- list(
  list("methode = kannisto", fe(methode = "kannisto"), "methode_fermeture_invalide",
       "controler_methode_fermeture() retiré de valider_plan()"),
  list("niveau = 1", fe(niveau = 1), "niveau_fermeture_invalide", "borne niveau >= 1 relâchée en niveau > 1"),
  list("cle_sexe = X", fe(cle_sexe = c("H", "X")), "designateurs_fermeture_invalides",
       "contrôle des modalités de MODALITES_SEXE retiré"),
  list("désignateur en double", fe(cle_sexe = c("H", "H")), "designateurs_fermeture_invalides",
       "contrôle des segments déclarés deux fois retiré"),
  list("cle_segment non vide sans le rôle", fe(cle_segment = c("a", "b")), "designateurs_fermeture_invalides",
       "contrôle du désignateur non vide pour un rôle absent de la segmentation retiré"),
  list("x_r de longueur 1 pour k = 2", fe(age_raccordement = 86), "longueur_parametre_fermeture",
       "contrôle des longueurs retiré (recyclage admis)"),
  list("x_r = 85,5", fe(age_raccordement = c(85.5, 88)), "age_raccordement_invalide",
       "valeurs_entieres_double() retiré du contrôle de x_r"),
  list("x_r integer", fe(age_raccordement = c(86L, 88L)), "age_raccordement_invalide",
       "type integer admis pour x_r (forme double non exigée)"),
  list("omega = 120,5", fe(age_fin_table = c(120.5, 115)), "age_fin_table_invalide",
       "valeurs_entieres_double() retiré du contrôle de omega"),
  list("omega = 131 (au-delà d'AGE_ABERRANT, M655)", fe(age_fin_table = c(131, 115)), "age_fin_table_invalide",
       "borne AGE_ABERRANT retirée"),
  list("provenance blanche", fe(provenance_age_fin_table = c(" ", "x")), "provenance_age_fin_table_invalide",
       "test des chaînes faites de seuls blancs retiré"),
  list("provenance NA", fe(provenance_age_fin_table = c("x", NA)), "provenance_age_fin_table_invalide",
       "test de NA retiré", "segment(s) en défaut : sexe = « F »"),
  list("omega = x_r", fe(age_raccordement = c(86, 88), age_fin_table = c(110, 88)), "age_fin_table_inferieur_raccordement",
       "omega <= x_r remplacé par omega < x_r", "segment sexe = « F »"),
  list("x_r = max + 2", fe(age_raccordement = c(92, 88)), "raccordement_hors_plage",
       "borne max(plage) + 1 relâchée en max(plage) + 2"),
  list("x_r = min - 1", fe(age_raccordement = c(39, 88), age_min_ajustement = c(40, 82)), "raccordement_hors_plage",
       "borne x_r >= min(plage) retirée"),
  list("omega = max(plage)", fe(age_fin_table = c(90, 115)), "age_fin_table_dans_plage",
       "< mis à la place de <= dans le contrôle R2"),
  list("x* = x_max", fe(age_min_ajustement = c(90, 82)), "plage_ajustement_invalide",
       "x* < x_max relâché en x* <= x_max"),
  list("x_max = max + 1", fe(age_max_ajustement = c(91, 90)), "plage_ajustement_invalide",
       "borne x_max <= max(plage) retirée"),
  list("x* non entier", fe(age_min_ajustement = c(80.5, 82)), "plage_ajustement_invalide",
       "valeurs_entieres_double() retiré du contrôle de x*", "segment sexe = « H »"),
  list("x* non entier au 2e segment (audit m1)", fe(age_min_ajustement = c(80, 82.5)), "plage_ajustement_invalide",
       "contrôle d'entier fait sur le vecteur entier au lieu du segment (le segment 1 serait cité)",
       c("segment sexe = « F »", "[82.5, 90]")),
  list("x_r = x* - 1", fe(age_raccordement = c(79, 88)), "raccordement_avant_ajustement",
       "contrôle x_r >= x* retiré"))
for (cas in CAS_T10)
  verifier(sprintf("T10 (N) %s -> %s (mutation : %s)", cas[[1L]], cas[[3L]], cas[[4L]]),
           controle(rv(fermeture = cas[[2L]]), cas[[3L]], fragment = if (length(cas) >= 5L) cas[[5L]]))
for (cas in list(list("absent", NULL), list("de longueur 2", c(0.9, 0.95)), list("NaN", NaN), list("Inf", Inf),
                 list("égal à 0", 0), list("égal à 1", 1), list("NA", NA_real_), list("integer", 1L))) {
  verifier(sprintf("M655 (P1) niveau %s refusé (double scalaire, 0 < niveau <= 1 - 2^-52, sans défaut)", cas[[1L]]), {
    f <- FERM
    if (is.null(cas[[2L]])) f$niveau <- NULL else f$niveau <- cas[[2L]]
    controle(rv(fermeture = f), if (is.null(cas[[2L]])) "parametre_manquant" else "niveau_fermeture_invalide",
             module = if (is.null(cas[[2L]])) "construire_table" else "fermeture")
  })
}
verifier("#449 niveau : 1 - 2^-53 refusé (module fermeture, niveau_fermeture_invalide, details$niveau identique, message citant 1 - 2^-52) ; 1 - 2^-52, 0,95 et 0,99 admis (mutation : garde niveau >= 1 restaurée ; seuil inventé, niveau >= 1 - 2^-52 ou > 0,9999)", {
  r <- rv(fermeture = fe(niveau = 1 - 2^-53))
  tous(list(refus = controle(r, "niveau_fermeture_invalide", fragment = c("0,9999999999999998", "entre cette valeur et 1")),
            details = identical(r$details, list(niveau = 1 - 2^-53)),
            admis = all(vapply(c(1 - 2^-52, 0.95, 0.99), function(v) is.null(rv(fermeture = fe(niveau = v))), NA))))
})
verifier("#449 suffisance du critère : à niveau = 1 - 2^-52, l'intervalle exact de Poisson de la fermeture (O = 5, A = 4) est fini et identical() à stats::poisson.test() ; sous Denuit-Goderniaux les bornes des groupes sont finies ; sous K2 les bornes des paramètres sont finies ; témoin de nécessité du critère : à 1 - 2^-53 (hors domaine) la borne supérieure vaut Inf", {
  n <- 1 - 2^-52
  ci <- tablexp:::intervalle_poisson_exact_fermeture(5, 4, n)
  xg <- construire(plan_f(fermeture = fe(niveau = n)))
  g <- xg$etapes$fermeture$resultat$observations_groupes
  s <- construire(plan_f(pos = NULL, lissage = LIS, fermeture = fe(methode = "kannisto_k2", niveau = n)))$etapes$fermeture$resultat$segments
  b2 <- c("borne_inf_ln_b", "borne_sup_ln_b", "borne_inf_c", "borne_sup_c")
  tous(list(necessite = identical(tablexp:::intervalle_poisson_exact_fermeture(5, 4, 1 - 2^-53)[2L], Inf),
            poisson = all(is.finite(ci)) && identical(ci, as.vector(stats::poisson.test(5, 4, conf.level = n)$conf.int)),
            temoin = identical(tablexp:::intervalle_poisson_exact_fermeture(5, 4, 0.95),
                               as.vector(stats::poisson.test(5, 4, conf.level = 0.95)$conf.int)),
            groupes = any(g$etat == "produite") && all(is.finite(g$borne_sup[g$etat == "produite"])),
            k2 = all(b2 %in% names(s)) && all(is.finite(unlist(s[b2])))))
})
verifier("M655 (P2) omega = 130 admis (bord exact d'AGE_ABERRANT), 131 refusé", tous(list(
  admis = is.null(rv(fermeture = fe(age_fin_table = c(130, 130)))),
  construit = identical(max(construire(plan_f(fermeture = fe(age_fin_table = c(130, 115))))$table$valeurs$age), 130L),
  refuse = controle(rv(fermeture = fe(age_fin_table = c(131, 130))), "age_fin_table_invalide"))))
verifier("T10 messages : segment cité « sexe = « H » », bornes de la plage", tous(list(
  r2 = controle(rv(fermeture = fe(age_fin_table = c(90, 115))), "age_fin_table_dans_plage",
                fragment = c("segment sexe = « H »", "l'âge de fin de table 90", "(90)")),
  hp = controle(rv(fermeture = fe(age_raccordement = c(86, 92))), "raccordement_hors_plage",
                fragment = c("segment sexe = « F »", "entre 40 et 91")))))
verifier("T11 (N) fermeture sans étape productrice -> fermeture_sans_table_construite, module construire_table (mutation : contrôle retiré)",
         controle(rv(pos = NULL), "fermeture_sans_table_construite", module = "construire_table"))
verifier("T13 (N) paramètre propre à la méthode présent sous une autre valeur du gouvernant (catalogue injecté, M247) -> parametre_inattendu", {
  cat_ <- tablexp:::PARAMETRES_ETAPES$fermeture
  cat_$valeurs[8:9] <- list("autre_methode", "autre_methode")
  r <- refus_de(tablexp:::controler_parametres_condition("fermeture", FERM, cat_))
  controle(r, "parametre_inattendu", module = "construire_table")
})
verifier("T14 (N) tout plan à x_max = omega est refusé (R2 ou plage_ajustement_invalide) : aucune branche x_max < omega nécessaire", {
  m <- vapply(91:95, function(w) {
    r <- rv(fermeture = fe(age_max_ajustement = c(w, 90), age_fin_table = c(w, 115)))
    if (is.null(r)) "aucun" else r$motif }, "")
  m90 <- rv(fermeture = fe(age_fin_table = c(90, 115)))$motif
  all(m %in% c("age_fin_table_dans_plage", "plage_ajustement_invalide")) && identical(m90, "age_fin_table_dans_plage")
})
verifier("valider_plan : fermeture avant l'étape productrice -> etapes_hors_ordre (ordre attendu positionnement, fermeture) ; message etape_inconnue qui liste ETAPES$etape, fermeture comprise", {
  p <- plan_f(); p$etapes <- c(p$etapes[c("donnees", "exposition")], list(fermeture = FERM), p$etapes["positionnement"])
  r <- refus_de(valider_plan(p))
  p2 <- plan_f(); p2$etapes$inconnue <- list()
  r2 <- refus_de(valider_plan(p2))
  !is.null(r) && identical(r$motif, "etapes_hors_ordre") &&
    grepl("ordre attendu « donnees », « exposition », « positionnement », « fermeture »", conditionMessage(r), fixed = TRUE) &&
    !is.null(r2) && identical(r2$motif, "etape_inconnue") &&
    grepl("« positionnement », « fermeture », « table_unique », « incertitude », « marge », « homogeneite »",
          conditionMessage(r2), fixed = TRUE)
})

# --- C. Refus à l'exécution ------------------------------------------------------------

T_UN <- reference(qh = replace(q_ref(1.2), 86L, 1))  # q = 1 à 85 ans (indice 86 : âges 0 à 120)
# Cellule non exposée là où la table vaut 1 (le positionnement refuse un
# attendu infini sur une cellule exposée).
sans_exposition <- function(age, sexe = "H") {
  j <- JEU; l <- j$sexe == sexe & j$age == age
  j$exposition_centrale[l] <- 0; j$exposition_initiale[l] <- 0; j$evenements[l] <- 0; j
}
verifier("T15 (N) R3 : positionnement sur une table à q = 1 à 85 ans, x_r = 88 -> fermeture_apres_q_un (segment, âge 85, état taux_table_egal_un ; mutation : contrôle restreint à [x*, x_max])", {
  r <- refus_de(construire(plan_f(fermeture = fe(age_raccordement = c(88, 88), age_min_ajustement = c(86, 82))),
                           donnees = sans_exposition(85), tables = list(tv = T_UN)))
  tous(list(motif = controle(r, "fermeture_apres_q_un", fragment = c("sexe = « H », âge 85, état « taux_table_egal_un »")),
            details = identical(r$details$age, 85L) && identical(r$details$etat, "taux_table_egal_un")))
})
verifier("T15 sans fermeture : construction acceptée, intensité Inf à 85 ans, état estimee, etat_construite taux_table_egal_un (ADR 0020, point 5.2)", {
  x <- construire(plan_f(fermeture = NULL), donnees = sans_exposition(85), tables = list(tv = T_UN))
  v <- x$table$valeurs
  l <- v$sexe == "H" & v$age == 85L
  identical(v$intensite[l], Inf) && identical(v$etat[l], "estimee") && identical(v$etat_construite[l], "taux_table_egal_un") &&
    identical(which(is.infinite(v$intensite)), which(l))
})
J_INT <- local({ j <- JEU; l <- j$sexe == "H" & j$age == 85; j$exposition_initiale[l] <- 0; j$exposition_centrale[l] <- 0
  j$evenements[l] <- 0; j })
verifier("T16 (N) R9 : lissage à E^i = 0 à 85 ans (état interpolee) dans [x*, x_max] -> etat_producteur_exclu, âge et état cités (mutation : exclusion silencieuse)", {
  r <- refus_de(construire(plan_f(pos = NULL, lissage = LIS), donnees = J_INT))
  controle(r, "etat_producteur_exclu", fragment = "sexe = « H », âge 85, état « interpolee »")
})
verifier("T16 même état à un âge remplacé hors de [x*, x_max] : aucun refus", {
  x <- construire(plan_f(pos = NULL, lissage = LIS, fermeture = fe(age_min_ajustement = c(86, 82), age_raccordement = c(86, 88))),
                  donnees = J_INT)
  identical(x$etapes$lissage$resultat$table_lissee$etat[x$etapes$lissage$resultat$table_lissee$sexe == "H" &
                                                            x$etapes$lissage$resultat$table_lissee$age == 85L], "interpolee") &&
    is.list(x$table)
})
verifier("T17 (N) q = 0 dans P (taux_table_nul) -> denuit_goderniaux_taux_hors_domaine", {
  t0 <- reference(qh = replace(q_ref(1.2), 88L, 0))
  j <- JEU; j$evenements[j$sexe == "H" & j$age == 87] <- 0
  controle(refus_de(construire(plan_f(), donnees = j, tables = list(tv = t0))), "denuit_goderniaux_taux_hors_domaine",
           fragment = "sexe = « H », âge 87, q = 0, état « taux_table_nul »")
})
verifier("T17 (N) q = 1 dans P à un âge >= x_r -> denuit_goderniaux_taux_hors_domaine, et non R3", {
  t1 <- reference(qh = replace(q_ref(1.2), 90L, 1))  # 89 ans
  controle(refus_de(construire(plan_f(), donnees = sans_exposition(89), tables = list(tv = t1))),
           "denuit_goderniaux_taux_hors_domaine",
           fragment = "âge 89, q = 1")
})
verifier("T18 (N) segments discordants : segment déclaré absent des données, puis segment des données non déclaré", {
  jh <- JEU[JEU$sexe == "H", ]
  r1 <- refus_de(construire(plan_f(), donnees = jh))
  r2 <- refus_de(construire(plan_f(fermeture = fe(cle_sexe = "H", age_raccordement = 86, age_fin_table = 110,
                                                   provenance_age_fin_table = "x", age_min_ajustement = 80,
                                                   age_max_ajustement = 90))))
  tous(list(absent = controle(r1, "segments_fermeture_discordants", fragment = "absent(s) des données : sexe = « F »"),
            non_declare = controle(r2, "segments_fermeture_discordants", fragment = "non déclaré(s) : sexe = « F »")))
})

# --- D. Table finale ------------------------------------------------------------------

verifier("T19 (N) plan sans étape productrice : x$table NULL (mutation : table toujours produite)",
         is.null(construire(plan_f(fermeture = NULL, pos = NULL))$table))
verifier("T20 (P) sans fermeture : huit noms (septième élément marge NULL, #530 ; huitième, ponderation, NULL, #632), tout estimee, zone_fermee et intensite_analytique NULL, sorties (2 lignes, textes du § 1.8), clés, âges, q et état identical() à la table construite, intensité identical() à -log1p(-qx)", {
  t <- X0$table; v <- t$valeurs
  tc <- X0$etapes$positionnement$resultat$table_positionnee
  so <- tablexp:::SORTIES_TABLE_FINALE
  tous(list(noms = identical(names(t), c("axes", "cles", "valeurs", "sorties", "intensite_analytique", "zone_fermee",
                                         "marge", "ponderation")) && is.null(t$marge) && is.null(t$ponderation),
            axes = identical(t$axes, "age") && identical(t$cles, c("transition", "sexe")),
            estimee = all(v$etat == "estimee"),
            nul = is.null(t$zone_fermee) && is.null(t$intensite_analytique),
            sorties = identical(t$sorties, tablexp:::texte_moteur(so)) && identical(so$sortie, c("qx", "intensite")) &&
              identical(so$pas, c(1, 1)) && identical(so$nature, c("probabilite_discrete", "constante_par_morceaux")),
            regle = identical(so$regle[2L], "m_x = −ln(1 − q_x), calculée par log1p ; image de q_x, aucune estimation propre"),
            valeurs = identical(lapply(v[c("sexe", "age", "qx")], identity), lapply(tc[c("sexe", "age", "qx")], identity)) &&
              identical(v$etat_construite, tc$etat),
            transition = all(v$transition == "vivant_decede"),
            intensite = identical(v$intensite, -log1p(-v$qx))))
})
verifier("T21 (P) avec fermeture, deux segments d'omega différents : états contigus, une ligne fin_de_table par table (la dernière, qx 1, Inf), aucun autre Inf, lignes estimee identical() à la table construite, etat_construite NA au-delà de la plage, âges remplacés x_r:max ; x$table identical() à table_finale() relue (ADR 0020, point 8.1)", {
  tc <- X$etapes$positionnement$resultat$table_positionnee
  ok <- list()
  for (s in c("F", "H")) {
    v <- V[V$sexe == s, ]
    xr <- if (s == "H") 86L else 88L; w <- if (s == "H") 110L else 115L
    r <- match(v$etat, tablexp:::ETATS_TABLE_FINALE)
    c_ <- tc[tc$sexe == s & tc$age < xr, ]
    ok[[s]] <- !is.unsorted(r) && sum(v$etat == "fin_de_table") == 1L && v$etat[nrow(v)] == "fin_de_table" &&
      identical(v$qx[nrow(v)], 1) && identical(v$intensite[nrow(v)], Inf) && identical(v$age[nrow(v)], w) &&
      identical(lapply(v[v$etat == "estimee", c("sexe", "age", "qx")], identity), lapply(c_[c("sexe", "age", "qx")], identity)) &&
      identical(v$etat_construite[v$etat == "estimee"], c_$etat) &&
      identical(is.na(v$etat_construite), v$age > 90L) && identical(v$age[v$etat == "remplacee"], xr:90L)
  }
  relue <- tablexp:::table_finale(X$etapes$positionnement$resultat$table_positionnee,
                                  X$etapes$positionnement$parametres$plage_ages, X$etapes$fermeture$resultat,
                                  X$etapes$donnees$parametres$transition, X$fiche$plan$segmentation)
  tous(c(ok, list(un_inf = sum(is.infinite(V$intensite)) == 2L, ordre_segments = identical(unique(V$sexe), unique(tc$sexe)),
                  relue = identical(X$table, relue))))
})
verifier("T22 (N) blocs vides et bornes NA de zone_fermee : x_r = min(plage) (aucun estimee, discontinuite NA), x_r = max + 1 (aucun remplacee), omega = max + 1 (aucun extrapolee) (mutation : bornes d'un ensemble vide mises à x_r)", {
  x1 <- construire(plan_f(fermeture = fe(age_raccordement = c(40, 88), age_min_ajustement = c(40, 82))))
  x2 <- construire(plan_f(fermeture = fe(age_raccordement = c(91, 88))))
  x3 <- construire(plan_f(fermeture = fe(age_fin_table = c(91, 115))))
  z1 <- x1$table$zone_fermee[x1$table$zone_fermee$sexe == "H", ]
  z2 <- x2$table$zone_fermee[x2$table$zone_fermee$sexe == "H", ]
  z3 <- x3$table$zone_fermee[x3$table$zone_fermee$sexe == "H", ]
  v1 <- x1$table$valeurs; v2 <- x2$table$valeurs; v3 <- x3$table$valeurs
  s1 <- x1$etapes$fermeture$resultat$segments
  tous(list(estimee = !any(v1$sexe == "H" & v1$etat == "estimee") && is.na(s1$discontinuite[s1$sexe == "H"]) &&
              is.na(s1$q_avant_raccordement[s1$sexe == "H"]),
            remplacee = !any(v2$sexe == "H" & v2$etat == "remplacee") && is.na(z2$age_min_remplacee) &&
              is.na(z2$age_max_remplacee) && identical(z2$age_min_extrapolee, 91L),
            extrapolee = !any(v3$sexe == "H" & v3$etat == "extrapolee") && is.na(z3$age_min_extrapolee) &&
              is.na(z3$age_max_extrapolee) && identical(v3$age[v3$sexe == "H" & v3$etat == "fin_de_table"], 91L),
            T12 = identical(v3$qx[v3$sexe == "H" & v3$age == 91L], 1),
            groupes = identical(x3$etapes$fermeture$resultat$observations_groupes$etat[2L], "ensemble_vide") ||
              identical(x3$etapes$fermeture$resultat$observations_groupes$etat[4L], "ensemble_vide"),
            z1 = identical(z1$age_min_remplacee, 40L)))
})
CTF <- function(f, fermee = TRUE, x = X) tablexp:::controler_table_finale(f, tablexp:::table_construite(x$etapes, "sexe", names(x$etapes)[!is.na(tablexp:::ETAPES$table_construite[match(names(x$etapes), tablexp:::ETAPES$etape)])]), "sexe", fermee, FALSE, NULL)
verifier("T23 (N) contrat de controler_table_finale() : neuf invariants violés seuls -> erreur « controler_table_finale() », jamais refus_tablexp (mutation : un contrôle retiré)", {
  t <- X$table
  m <- list(
    i = { u <- t; u$axes <- NULL; u },
    ii = { u <- t; u$axes <- "duree"; u },
    iii = { u <- t; u$valeurs$etat[3L] <- NA; u },
    iv = { u <- t; u$valeurs$age[2L] <- 99L; u },
    v = { u <- t; u$valeurs$intensite[1L] <- u$valeurs$intensite[1L] * (1 + 1e-15) + 1e-18; u },
    vi = { u <- t; u$valeurs$etat[nrow(u$valeurs) - 1L] <- "fin_de_table"; u },
    vii = { u <- t; u$valeurs$qx[1L] <- u$valeurs$qx[1L] / 2; u$valeurs$intensite[1L] <- -log1p(-u$valeurs$qx[1L]); u },
    viii = { u <- t; v <- u$valeurs; h <- v$sexe == "H"; u$valeurs <- rbind(v[h, ], v[!h, ]); rownames(u$valeurs) <- NULL; u },
    ix = { u <- t; u["zone_fermee"] <- list(NULL); u })
  base <- is.null(erreur_de(CTF(t)))
  res <- vapply(names(m), function(k) {
    e <- erreur_de(CTF(m[[k]]))
    !is.null(e) && !inherits(e, "refus_tablexp") && startsWith(conditionMessage(e), sprintf("controler_table_finale() : invariant (%s)", k))
  }, NA)
  if (!base) "table de référence rejetée" else if (all(res)) TRUE else paste("invariants non relevés :", paste(names(m)[!res], collapse = ", "))
})
verifier("T23 (N) invariant (iv), contiguïté des tables (#430) : lignes des segments entrelacées (âges croissants et contigus dans chaque table) -> erreur « invariant (iv) » ; table rangée par segment admise (mutation : is.unsorted(which(cle_v == s)), toujours faux)", {
  t <- X$table
  v <- t$valeurs
  # Une ligne de H, une de F, etc. : les âges de chaque table restent croissants et contigus.
  u <- t
  u$valeurs <- v[order(ave(seq_len(nrow(v)), v$sexe, FUN = seq_along), match(v$sexe, unique(v$sexe))), ]
  rownames(u$valeurs) <- NULL
  e <- erreur_de(CTF(u))
  ages_ok <- all(vapply(split(u$valeurs$age, u$valeurs$sexe), function(a) all(diff(a) == 1L), NA))
  tous(list(entrelacee = ages_ok && !identical(u$valeurs$sexe, v$sexe) && !is.null(e) && !inherits(e, "refus_tablexp") &&
              startsWith(conditionMessage(e), "controler_table_finale() : invariant (iv)"),
            rangee = is.null(erreur_de(CTF(t)))))
})
verifier("T23 sans fermeture : un état autre que estimee, ou une zone_fermee, -> erreur de programmation", {
  t <- X0$table
  u <- t; u$valeurs$etat[1L] <- "remplacee"
  w <- t; w$zone_fermee <- X$table$zone_fermee
  is.null(erreur_de(CTF(t, FALSE, X0))) && !is.null(erreur_de(CTF(u, FALSE, X0))) && !is.null(erreur_de(CTF(w, FALSE, X0)))
})
verifier("T24 (N) unicité, par parse() : une seule définition de table_finale dans R/ (R/fermeture.R) ; ses appels dans R/construire_table.R seul, trois sites au plus (critère reformulé par l'ADR 0022, point 3.5, M802 : tables par segment du plan, puis table unique sous la voie A ; ADR 0024, point 3.3 : puis table après marge, #530)", {
  racine <- RACINE
  defs <- character(0); appels <- character(0)
  for (f in list.files(file.path(racine, "R"), pattern = "\\.R$", full.names = TRUE)) {
    e <- parse(f, keep.source = FALSE, encoding = "UTF-8")
    for (x in as.list(e)) {
      if (is.call(x) && identical(x[[1L]], as.name("<-")) && identical(x[[2L]], as.name("table_finale")))
        defs <- c(defs, basename(f))
      visiter <- function(y) {
        if (is.call(y)) {
          if (identical(y[[1L]], as.name("table_finale"))) appels <<- c(appels, basename(f))
          for (k in as.list(y)[-1L]) if (!missing(k)) visiter(k)
        }
      }
      visiter(if (is.call(x) && identical(x[[1L]], as.name("<-"))) x[[3L]] else x)
    }
  }
  identical(defs, "fermeture.R") && identical(unique(appels), "construire_table.R") && length(appels) <= 3L
})
verifier("T25 (N) l_omega / l_x_r : identical() à exp(-somme des intensités de x_r à omega - 1), égal au produit des (1 - q) à 1e-12 en relatif (mutation : omega inclus dans la somme, valeur 0)", {
  z <- X$table$zone_fermee
  ok <- vapply(seq_len(nrow(z)), function(i) {
    v <- V[V$sexe == z$sexe[i] & V$age >= z$age_raccordement[i] & V$age < z$age_fin_table[i], ]
    a <- exp(-sum(v$intensite)); p <- prod(1 - v$qx)
    identical(z$l_fin_sur_l_raccordement[i], a) && abs(a - p) <= 1e-12 * p && a > 0
  }, NA)
  all(ok)
})

# --- E. Observations en zone fermée -----------------------------------------------------

OA <- F_$resultat$observations_ages
verifier("T26 (P) par âge : D et E^c sommés de la table d'exposition, A = E^c x intensité (identical()), O/A, états ; omega limité à D et E^c", {
  ex <- X$etapes$exposition$resultat$exposition
  ok <- list()
  for (i in seq_len(nrow(OA))) {
    e <- ex[ex$sexe == OA$sexe[i] & ex$age == OA$age[i], ]
    d <- sum(e$evenements); c_ <- sum(e$exposition_centrale); i_ <- sum(e$exposition_initiale)
    m <- V$intensite[V$sexe == OA$sexe[i] & V$age == OA$age[i]]
    fin <- OA$etat[i] == "fin_de_table"
    a <- if (fin) NA_real_ else c_ * m
    ok[[i]] <- identical(OA$evenements[i], d) && identical(OA$exposition_centrale[i], c_) &&
      identical(OA$attendus[i], a) && identical(OA$exposition_initiale[i], i_) &&
      identical(OA$rapport_oa[i], if (!fin && a > 0) d / a else NA_real_) &&
      identical(OA$etat_observation[i], if (fin) "fin_de_table" else if (c_ == 0) "exposition_nulle" else "produite")
  }
  all(unlist(ok)) && any(OA$etat_observation == "exposition_nulle") && sum(OA$etat_observation == "fin_de_table") == 2L
})
verifier("T27 (N) groupes : O, A, O/A et bornes identical() à stats::poisson.test(O, A, conf.level = niveau)$conf.int, dont un groupe à O = 0 (borne inférieure 0 ; mutation : intervalle asymptotique normal ou par racine cubique)", {
  g <- F_$resultat$observations_groupes
  ok <- vapply(which(g$etat == "produite"), function(i) {
    ci <- as.vector(stats::poisson.test(g$evenements[i], g$attendus[i], conf.level = 0.95)$conf.int)
    identical(c(g$borne_inf[i], g$borne_sup[i]), ci) && identical(g$rapport_oa[i], g$evenements[i] / g$attendus[i])
  }, NA)
  zero <- tablexp:::intervalle_poisson_exact_fermeture(0, 2.5, 0.9)
  all(ok) && length(ok) >= 2L &&
    identical(zero, as.vector(stats::poisson.test(0, 2.5, conf.level = 0.9)$conf.int)) && identical(zero[1L], 0) &&
    identical(tablexp:::intervalle_poisson_exact_fermeture(11, 8.5, 0.99),
              as.vector(stats::poisson.test(11, 8.5, conf.level = 0.99)$conf.int))
})
verifier("T27 groupe extrapolee : seuls les âges extrapolés à exposition positive", {
  g <- F_$resultat$observations_groupes; o <- OA
  ge <- g[g$groupe == "extrapolee" & g$sexe == "H", ]
  a <- o$age[o$sexe == "H" & o$etat == "extrapolee" & o$exposition_centrale > 0]
  identical(ge$ages, length(a)) && identical(ge$age_min, min(a)) && identical(ge$age_max, max(a)) &&
    identical(ge$evenements, sum(o$evenements[o$sexe == "H" & o$age %in% a]))
})
verifier("T28 (N) par_annee : à 90 ans, D et E^c sommés sur les années (30 et 3), non ceux de la dernière année (20 et 2) (ADR 0020, point 16.4 ; mutation : grille_plage(…, FALSE, …))", {
  tc <- data.frame(sexe = rep("H", 51L), age = 40:90, qx = q_ref(1)[41:91], etat = "produite", stringsAsFactors = FALSE)
  ex <- data.frame(sexe = "H", age = c(88L, 89L, 90L, 88L, 89L, 90L), annee = rep(c(2015L, 2016L), each = 3L),
                   exposition_centrale = c(5, 5, 10, 5, 5, 20), evenements = c(0L, 0L, 1L, 0L, 0L, 2L),
                   stringsAsFactors = FALSE)
  r <- tablexp:::calculer_fermeture(tc, c(40, 90), ex, "sexe", "denuit_goderniaux", 0.95, "H", character(0), 86, 100,
                                    "x", 80, 90, 60, 0, "a_echoir", numeric(0), "aucune", NULL, NULL, NULL, NULL)
  o <- r$resultat$observations_ages
  identical(o$exposition_centrale[o$age == 90L], 30) && identical(o$evenements[o$age == 90L], 3L)
})
verifier("T28 intégration : positionnement sous par_annee sur agrégats à deux années -> observations égales à la somme des années", {
  j <- rbind(transform(JEU, annee = 2016), transform(JEU, annee = 2017, exposition_centrale = exposition_centrale / 2,
                                                       evenements = round(evenements / 2)))
  j$exposition_initiale <- j$exposition_centrale + j$evenements / 2
  x <- construire_table(j, c(ROLES, annee = "annee"), plan_f(par_annee = TRUE), tables_reference = list(tv = T_HF))
  o <- x$etapes$fermeture$resultat$observations_ages
  l <- o$sexe == "H" & o$age == 90L
  identical(o$exposition_centrale[l], sum(j$exposition_centrale[j$sexe == "H" & j$age == 90])) &&
    identical(o$evenements[l], as.integer(sum(j$evenements[j$sexe == "H" & j$age == 90])))
})
verifier("T29 (N) agrégats sans E^c (lissage wh_quadratique sur E^i) : aucun refus, D et E^i restitués, A, O/A et bornes NA, état exposition_centrale_absente (mutation : A = E^i q)", {
  j <- JEU[c("sexe", "age", "evenements", "exposition_initiale")]
  ro <- ROLES[c("sexe", "age", "evenements", "exposition_initiale")]
  p <- plan_f(pos = NULL, lissage = LIS); p$etapes$brut$estimateurs <- "binomial"
  x <- construire_table(j, ro, p)
  o <- x$etapes$fermeture$resultat$observations_ages
  g <- x$etapes$fermeture$resultat$observations_groupes
  ex <- x$etapes$exposition$resultat$exposition
  tous(list(colonnes = identical(names(ex)[names(ex) %in% c("exposition_centrale", "exposition_initiale")], "exposition_initiale"),
            etats = all(o$etat_observation[o$etat != "fin_de_table"] == "exposition_centrale_absente"),
            na = all(is.na(o$attendus)) && all(is.na(o$rapport_oa)) && all(is.na(o$exposition_centrale)),
            ei = identical(o$exposition_initiale[o$sexe == "H" & o$age == 90L], j$exposition_initiale[j$sexe == "H" & j$age == 90]),
            groupes = all(g$etat[g$ages > 0L] == "exposition_centrale_absente") && all(is.na(g$borne_inf)) &&
              all(!is.na(g$evenements[g$ages > 0L]))))
})
verifier("T30 (N) ensemble vide (ensemble_vide, ages 0, reste NA), A = 0 (attendus_nuls : A = 0 restitué, rapport et bornes NA), exposition au-delà de omega restituée dans segments", {
  x2 <- construire(plan_f(fermeture = fe(age_raccordement = c(91, 88))))
  g <- x2$etapes$fermeture$resultat$observations_groupes
  gv <- g[g$sexe == "H" & g$groupe == "remplacee", ]
  tc <- data.frame(sexe = "H", age = 40:90, qx = q_ref(1)[41:91], etat = "produite", stringsAsFactors = FALSE)
  ex <- data.frame(sexe = "H", age = c(88L, 95L, 101L), exposition_centrale = c(0, 3, 2), evenements = c(1L, 0L, 1L),
                   stringsAsFactors = FALSE)
  r <- tablexp:::calculer_fermeture(tc, c(40, 90), ex, "sexe", "denuit_goderniaux", 0.95, "H", character(0), 86, 100,
                                    "x", 80, 90, 60, 0, "a_echoir", numeric(0), "aucune", NULL, NULL, NULL, NULL)
  gr <- r$resultat$observations_groupes
  s <- r$resultat$segments
  tous(list(vide = identical(gv$ages, 0L) && identical(gv$etat, "ensemble_vide") && is.na(gv$evenements) && is.na(gv$age_min),
            nuls = identical(gr$etat[gr$groupe == "remplacee"], "attendus_nuls") && identical(gr$evenements[1L], 1L) &&
              identical(gr$attendus[1L], 0) && is.na(gr$rapport_oa[1L]) && is.na(gr$borne_inf[1L]) &&
              is.na(gr$borne_sup[1L]),
            au_dela = identical(s$evenements_au_dela_fin_table, 1L) && identical(s$exposition_au_dela_fin_table, 2)))
})

# --- E bis. Discontinuité et rapport de remplacement non définis (reprise de #430,
# question de l'audit tranchée par actuary : NA sous un état nommé, jamais Inf)

aucun_inf <- function(res) {
  d <- unlist(lapply(res, function(t) unlist(t[vapply(t, is.double, NA)], use.names = FALSE)), use.names = FALSE)
  !any(is.infinite(d))
}
J_Q0_85 <- local({ j <- JEU; j$evenements[j$sexe == "H" & j$age == 85] <- 0; j })
J_Q0_89 <- local({ j <- JEU; j$evenements[j$sexe == "H" & j$age == 89] <- 0; j })
X_Q0_85 <- construire(plan_f(fermeture = fe(age_raccordement = c(86, 88), age_min_ajustement = c(86, 82),
                                            age_fin_table = c(100, 115))),
                      donnees = J_Q0_85, tables = list(tv = reference(qh = replace(q_ref(1.2), 86L, 0))))
X_Q0_89 <- construire(plan_f(fermeture = fe(age_raccordement = c(86, 88), age_max_ajustement = c(88, 90),
                                            age_fin_table = c(100, 115))),
                      donnees = J_Q0_89, tables = list(tv = reference(qh = replace(q_ref(1.2), 90L, 0))))
verifier("Q-audit cas 1 : q = 0 à 85 ans (taux_table_nul), x* = x_r = 86 -> q_avant_raccordement identical(0), discontinuite NA, état q_avant_nul, aucun Inf (mutation : garde retirée, Inf)", {
  s <- X_Q0_85$etapes$fermeture$resultat$segments
  h <- s$sexe == "H"
  identical(X_Q0_85$etapes$positionnement$resultat$table_positionnee$etat[
    X_Q0_85$etapes$positionnement$resultat$table_positionnee$sexe == "H" &
      X_Q0_85$etapes$positionnement$resultat$table_positionnee$age == 85L], "taux_table_nul") &&
    identical(s$q_avant_raccordement[h], 0) && is.na(s$discontinuite[h]) && identical(s$etat_discontinuite[h], "q_avant_nul") &&
    identical(s$etat_discontinuite[!h], "produite") && aucun_inf(X_Q0_85$etapes$fermeture$resultat)
})
verifier("Q-audit cas 2 : q = 0 à 89 ans, x_max = 88, x_r = 86 -> à 89 ans rapport NA, état qx_construite_nulle, qx_construite identical(0), qx_fermee > 0 ; autres âges produite ; aucun Inf", {
  r <- X_Q0_89$etapes$fermeture$resultat$remplacement
  l <- r$sexe == "H" & r$age == 89L
  identical(names(r)[match("rapport", names(r)) + 1L], "etat_rapport") &&
    is.na(r$rapport[l]) && identical(r$etat_rapport[l], "qx_construite_nulle") && identical(r$qx_construite[l], 0) &&
    r$qx_fermee[l] > 0 && all(r$etat_rapport[!l] == "produite") && !anyNA(r$rapport[!l]) &&
    aucun_inf(X_Q0_89$etapes$fermeture$resultat)
})
verifier("Q-audit témoins : premier_age_plage (x_r = min(plage) : q_avant et discontinuite NA) et produite ; colonne etat_discontinuite juste après discontinuite ; constantes d'états ; aucun Inf dans le résultat de l'étape du jeu principal", {
  x1 <- construire(plan_f(fermeture = fe(age_raccordement = c(40, 88), age_min_ajustement = c(40, 82))))
  s1 <- x1$etapes$fermeture$resultat$segments; s <- F_$resultat$segments
  h <- s1$sexe == "H"
  identical(names(s)[match("discontinuite", names(s)) + 1L], "etat_discontinuite") &&
    identical(s1$etat_discontinuite[h], "premier_age_plage") && is.na(s1$q_avant_raccordement[h]) &&
    is.na(s1$discontinuite[h]) && all(s$etat_discontinuite == "produite") &&
    identical(s$discontinuite, s$q_raccordement / s$q_avant_raccordement) &&
    identical(tablexp:::ETATS_DISCONTINUITE, c("produite", "premier_age_plage", "q_avant_nul")) &&
    identical(tablexp:::ETATS_RAPPORT_REMPLACEMENT, c("produite", "qx_construite_nulle")) &&
    aucun_inf(F_$resultat) && aucun_inf(x1$etapes$fermeture$resultat)
})
verifier("Q-audit : remplacement vide (x_r = max + 1) -> etat_rapport character(0)", {
  r <- construire(plan_f(fermeture = fe(age_raccordement = c(91, 91))))$etapes$fermeture$resultat$remplacement
  nrow(r) == 0L && identical(r$etat_rapport, character(0)) && identical(r$rapport, numeric(0))
})

# --- F. coherence_regularite (nature finale) ---------------------------------------------

COH <- list(tables_reference = character(0), plage_ages = c(40, 90), ordres = c(1, 2), ordre_variable = "sexe",
            ordre_superieur = "H", ordre_inferieur = "F")
XC <- construire(plan_f(coherence = COH))
XC0 <- construire(plan_f(coherence = COH, fermeture = NULL))
verifier("T31 (N) finale = NULL : sortie identical() à l'appel sans l'argument ; 9 et 11 colonnes ; statuts inchangés (mutation : colonne etat toujours ajoutée)", {
  tc <- XC0$etapes$positionnement$resultat$table_positionnee
  vide <- stats::setNames(list(), character(0))
  a <- tablexp:::calculer_coherence_regularite(tc, vide, "sexe", c(40, 90), c(1, 2), "sexe", "H", "F", "dernier_anniversaire")
  b <- tablexp:::calculer_coherence_regularite(tc, vide, "sexe", c(40, 90), c(1, 2), "sexe", "H", "F", "dernier_anniversaire",
                                               finale = NULL)
  identical(a, b) && identical(a[c("parametres", "resultat", "diagnostics")], XC0$etapes$coherence_regularite) &&
    ncol(a$resultat$ages) == 9L && ncol(a$resultat$ordre_segments) == 11L &&
    identical(a$parametres$statuts, tablexp:::STATUTS_COHERENCE_REGULARITE)
})
verifier("T32 (P) avec fermeture : lignes finale du premier âge à omega par segment, colonne etat (NA ailleurs), etat_superieure et etat_inferieure, paires finale aux âges communs, aucune régularité finale, 6 statuts (dont etat_superieure et etat_inferieure, texte F0 de #557), ligne finale en 2e position de parametres$tables, diagnostics existants identical() à ceux sans finale", {
  cr <- XC$etapes$coherence_regularite; cr0 <- XC0$etapes$coherence_regularite
  a <- cr$resultat$ages
  af <- a[a$nature == "finale", ]
  os <- cr$resultat$ordre_segments
  tous(list(
    ages_f = identical(range(af$age[af$segment == "sexe = H"]), c(40L, 110L)) &&
      identical(range(af$age[af$segment == "sexe = F"]), c(40L, 115L)),
    etat = identical(names(a)[ncol(a)], "etat") && all(is.na(a$etat[a$nature != "finale"])) &&
      identical(af$etat, V$etat[order(match(V$sexe, unique(V$sexe)))]),
    colonnes_os = identical(names(os)[12:13], c("etat_superieure", "etat_inferieure")) &&
      all(is.na(os$etat_superieure[os$nature != "finale"])),
    communs = identical(os$age[os$nature == "finale"], 40:110) &&
      identical(os$etat_superieure[os$nature == "finale" & os$age == 110L], "fin_de_table") &&
      identical(os$etat_inferieure[os$nature == "finale" & os$age == 110L], "extrapolee"),
    regularite = !any(cr$resultat$regularite$nature == "finale"),
    statuts = identical(cr$parametres$statuts, rbind(tablexp:::STATUTS_COHERENCE_REGULARITE, tablexp:::STATUTS_FINALE_COHERENCE)) &&
      nrow(tablexp:::STATUTS_FINALE_COHERENCE) == 6L &&
      identical(tablexp:::STATUTS_FINALE_COHERENCE$grandeur[4:5], c("etat_superieure", "etat_inferieure")) &&
      identical(tablexp:::STATUTS_FINALE_COHERENCE$statut[4:5], sprintf(paste(
        "\u00e9tat de l'\u00e2ge (estimee, remplacee, extrapolee, fin_de_table) dans la table finale (x$table), pour le",
        "segment de la modalit\u00e9 de la colonne %s, lu \u00e2ge par \u00e2ge dans sa colonne etat ; NA sur les lignes",
        "des natures construite et reference"), c("superieure", "inferieure"))),
    tables = identical(cr$parametres$tables$nature, c("construite", "finale")) &&
      identical(cr$parametres$tables$nom[2L], tablexp:::NOM_TABLE_FINALE),
    synthese = identical(names(cr$resultat$ordre_segments_synthese), names(cr0$resultat$ordre_segments_synthese)) &&
      identical(cr$resultat$ordre_segments_synthese$nature, c("construite", "finale")),
    diagnostics = identical(cr$diagnostics[names(cr0$diagnostics)], cr0$diagnostics) &&
      identical(setdiff(names(cr$diagnostics), names(cr0$diagnostics)),
                c("finale_segments_evalues", "finale_ages_evalues", "finale_croissance_en_defaut",
                  "finale_differences_en_defaut", "finale_ordre_segments_en_defaut"))))
})
verifier("T33 (N) forme attendue (I3) : table finale à la main, âges 60 à 120, DG à partir de 90 (c = ln(0,4)/400, omega = 120) : âges >= 90 en défaut de differences_croissantes exactement 105:118 (résultat exact sur les valeurs enregistrées)", {
  ages <- 60:120
  c0 <- log(0.4) / 400
  q <- ifelse(ages < 90, 0.4 * exp(c0 * 900) * exp(0.09 * (ages - 90)), exp(c0 * (120 - ages)^2))
  q[ages == 120] <- 1
  et <- ifelse(ages < 90, "estimee", "extrapolee"); et[length(et)] <- "fin_de_table"
  fin <- list(valeurs = data.frame(transition = "t", age = ages, qx = q, intensite = -log1p(-q), etat = et,
                                   etat_construite = NA_character_, stringsAsFactors = FALSE))
  tc <- data.frame(age = 60:90, qx = q[1:31], etat = "produite", stringsAsFactors = FALSE)
  r <- tablexp:::calculer_coherence_regularite(tc, list(), character(0), c(60, 90), 1, character(0), character(0),
                                               character(0), "dernier_anniversaire", finale = fin)
  a <- r$resultat$ages
  d <- a$age[a$nature == "finale" & a$age >= 90L & a$differences_croissantes %in% FALSE]
  identical(d, 105:118)
})

# --- G. Orchestration, fiche, rejeu, rapport ------------------------------------------------

verifier("T34 ETAPES : fermeture au rang 6, après positionnement et avant table_unique (#450 ; homogeneite avant #450), module fermeture, calculer_fermeture, préalables donnees et exposition, non aléatoire, table_construite NA ; 14 étapes (marge, #530 ; incertitude, #643) ; MATRICE_RECETTES : 3 lignes oui", {
  e <- tablexp:::ETAPES; k <- match("fermeture", e$etape)
  m <- tablexp:::MATRICE_RECETTES[tablexp:::MATRICE_RECETTES$etape == "fermeture", ]
  identical(k, 6L) && identical(e$etape[k + c(-1L, 1L)], c("positionnement", "table_unique")) &&
    identical(e$module[k], "fermeture") && identical(e$fonction[k], "calculer_fermeture") &&
    identical(e$prealable[[k]], c("donnees", "exposition")) && identical(e$aleatoire[k], FALSE) &&
    is.na(e$table_construite[k]) && nrow(e) == 14L &&
    identical(m$recette, c("lignes_dates_completes", "agregats", "stocks_successifs")) && all(m$admis == "oui") &&
    all(is.na(m$role_requis)) && all(is.na(m$motif)) && all(is.na(m$estimateur))
})
verifier("T35 fiche : mêmes champs avec et sans fermeture, VERSION_FICHE = 8 (ADR 0020, point 12.1 ; #541)",
         identical(names(X$fiche), names(X0$fiche)) && identical(tablexp:::VERSION_FICHE, 8L) &&
           identical(X$fiche$version_fiche, 8L))
verifier("T36 rejouer_fiche() sur une construction fermée : résultat identical() hors execution", {
  r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(X$fiche)), tables_reference = list(tv = T_HF))
  identical(sans_execution(r$construction), sans_execution(X))
})
verifier("T37 graphe : arête construire_table -> fermeture ; aucune arête de fermeture vers validation, rapport ou construire_table", {
  sortie <- executer_rscript(file.path(RACINE, "tests", "controles", "graphe_modules.R"), shQuote(file.path(RACINE, "R")))
  s <- sortie$sortie
  identical(sortie$statut, 0L) && any(grepl("construire_table -> fermeture", s, fixed = TRUE)) &&
    !any(grepl("^ *fermeture -> (validation|rapport|construire_table)", s))
})
verifier("T39 (P) rapport, trois objets : sections etape concordantes avec ETAPES$etape ; mention de la table non fermée mot pour mot ; mention A9 et phrase H par segment avec m et omega ; ni « art. 22 » ni « best estimate » ; octets identiques sur deux constructions identiques", {
  html <- function(x) { h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"; h }
  s <- tablexp:::SECTIONS_RAPPORT
  h0 <- html(construire(plan_f(fermeture = NULL, pos = NULL))); h1 <- html(X0); h2 <- html(X)
  m <- tablexp:::MENTIONS_RAPPORT
  esc <- function(t) gsub("'", "&#39;", gsub("\"", "&quot;", gsub(">", "&gt;", gsub("<", "&lt;", gsub("&", "&amp;", t, fixed = TRUE), fixed = TRUE), fixed = TRUE), fixed = TRUE), fixed = TRUE)
  tous(list(
    etapes = identical(s$etape[s$nature == "etape"], tablexp:::ETAPES$etape),
    sans_table = grepl(m[["table_finale_absente"]], h0, fixed = TRUE),
    non_fermee = grepl(m[["table_non_fermee"]], h1, fixed = TRUE) && !grepl(m[["table_non_fermee"]], h2, fixed = TRUE),
    a9 = grepl("Zone fermée du segment sexe = &quot;H&quot; : âges 86 à 110 ; méthode &quot;denuit_goderniaux&quot; ; âges remplacés 86 à 90 (plage de la table construite) ; âges extrapolés 91 à 109", h2, fixed = TRUE) &&
      grepl("Zone fermée du segment sexe = &quot;F&quot; : âges 88 à 115", h2, fixed = TRUE),
    h = grepl("Segment sexe = &quot;H&quot; : Les valeurs de la zone fermée résultent d'une hypothèse de construction (méthode &quot;denuit_goderniaux&quot;, âge de fin de table 110 déclaré)", h2, fixed = TRUE),
    # Mention « comparaisons non produites » retirée par #524 (ADR 0023,
    # point 8.2) ; la section etape_comparaison dit « non demandée par le plan ».
    comparaisons = !any(vapply(list(h0, h1, h2), grepl, NA, pattern = "Comparaisons (E2.17) : non produites par cette version.", fixed = TRUE)) &&
      all(vapply(list(h0, h1, h2), grepl, NA, pattern = "Étape « comparaison » : non demandée par le plan", fixed = TRUE)),
    portee = grepl(m[["fermeture_portee"]], h2, fixed = TRUE),
    interdits = !any(grepl("art. 22|best estimate", c(h0, h1, h2), ignore.case = TRUE)),
    octets = identical(ecrire_rapport(X), ecrire_rapport(construire(plan_f())))))
})
verifier("T40 constat de construction : un seul appel de table_finale() par construction (compteur sous trace())", {
  ns <- asNamespace("tablexp")
  n <- 0L
  suppressMessages(trace("table_finale", function() n <<- n + 1L, where = ns, print = FALSE))
  on.exit(suppressMessages(untrace("table_finale", where = ns)))
  invisible(construire(plan_f()))
  n1 <- n; n <- 0L
  invisible(construire(plan_f(fermeture = NULL)))
  n2 <- n; n <- 0L
  invisible(construire(plan_f(fermeture = NULL, pos = NULL)))
  identical(c(n1, n2, n), c(1L, 1L, 0L))
})
verifier("T44 ETATS_PRODUCTEUR_EXCLUS_FERMETURE inclus dans ETATS_TABLE_LISSEE ; états et méthodes (quatre méthodes, #431, #433 ; trois à plage d'ajustement)", {
  all(tablexp:::ETATS_PRODUCTEUR_EXCLUS_FERMETURE %in% tablexp:::ETATS_TABLE_LISSEE) &&
    identical(tablexp:::ETATS_TABLE_FINALE, c("estimee", "remplacee", "extrapolee", "fin_de_table")) &&
    identical(tablexp:::METHODES_FERMETURE, c("denuit_goderniaux", "kannisto_k2", "kannisto_k1", "coale_kisker")) &&
    identical(tablexp:::METHODES_AVEC_PLAGE, c("denuit_goderniaux", "kannisto_k2", "kannisto_k1")) &&
    identical(unname(tablexp:::LIBELLES_METHODE_FERMETURE[["coale_kisker"]]), "procédure de type Coale-Kisker") &&
    identical(tablexp:::DESIGNATEURS_FERMETURE, c(sexe = "cle_sexe", segment = "cle_segment")) &&
    identical(unname(names(tablexp:::DESIGNATEURS_FERMETURE)), tablexp:::ROLES_SEGMENTATION)
})
verifier("paramètres et diagnostics de l'étape : échos dans l'ordre du catalogue, plage de la table construite, textes A5, E1, statuts (toutes les lignes) ; diagnostics integer", {
  p <- F_$parametres; d <- F_$diagnostics
  tous(list(noms = identical(names(p), c(intersect(tablexp:::PARAMETRES_ETAPES$fermeture$parametre, names(FERM)),
                                         "plage_table_construite", "forme", "reference_methode", "ecarts", "statuts")),
            plage = identical(p$plage_table_construite, c(40, 90)),
            forme = startsWith(p$forme, "forme ln q = c(ω − x)², q_ω = 1, dérivée nulle en ω"),
            ecarts = grepl("quatre écarts d'ELT 1.7 non retenus", p$ecarts, fixed = TRUE),
            statuts_textes = identical(p$statuts$statut[p$statuts$grandeur == "discontinuite"],
                                       "q_{x_r} / q_{x_r − 1}, première valeur fermée sur dernière valeur estimée ; descriptif, aucun lissage du raccord ; NA si x_r est le premier âge de la plage (état premier_age_plage) ou si q_{x_r − 1} vaut 0 (état q_avant_nul : rapport non défini, q_{x_r − 1} restitué)") &&
              identical(p$statuts$statut[p$statuts$grandeur == "remplacement"],
                        "q fermé / q construit à chaque âge remplacé ; descriptif ; NA si q construit vaut 0 (état qx_construite_nulle : rapport non défini, les deux q restitués)"),
            reference = identical(p$reference_methode, paste("note II1291-11 v1.4, « Construction et validation des références de mortalité de place », fichier", "II1291-11_v1.4.pdf (jeu ISFA),", "https://www.ressources-actuarielles.net/EXT/ISFA/fp-isfa.nsf/0/7ad72b268cdaa41dc1257b720042873e/$FILE/II1291-11_v1.4.pdf,", "consulté le 03/12/2026, SHA-256 57d86b3286b75105fba2602b38b43cd07f0329d68b92f019f96afd4607d25e3e,", "§ 2.5, p. 9/37 (paragraphe « Fermeture des tables ») ; référence de place, écarts documentés ; fermeture", "décrite d'après cette note ; note II1291-15 v1.5, « Construction d'une table de mortalité par positionnement :", "mode d'emploi », fichier II1291-15_v1.5.pdf (jeu ISFA),", "https://www.ressources-actuarielles.net/EXT/ISFA/fp-isfa.nsf/0/7ad72b268cdaa41dc1257b720042873e/$FILE/II1291-15_v1.5.pdf,", "consulté le 03/12/2026, SHA-256 358ad1accf63e2fb714fc90e2a28565775ab093a53f49e33191be07e656a45af, § 6, p. 20/35", "(« Fermeture des tables »), référence de place, citée pour l'adéquation ; Denuit et Goderniaux (2005), « Closing", "and projecting life tables using log-linear models », Bulletin of the Swiss Association of Actuaries (1), 29-48 :", "non lu, aucune forme n'est attribuée à l'article")),
            statuts = identical(p$statuts$grandeur, c("c_estime", "r2_centre", "qx_remplacee", "qx_extrapolee", "fin_de_table",
                                                      "discontinuite", "remplacement", "attendus", "intervalle",
                                                      "exposition_centrale_absente", "au_dela_fin_table",
                                                      "esperance_vie_abregee", "esperance_vie_complete", "facteur_rente",
                                                      "part_zone_fermee", "ecart_variante", "non_tronquee")),
            diagnostics = identical(d, list(segments_fermes = 2L, ages_remplaces = 8L, ages_extrapoles = 43L,
                                            ages_ajustement = 20L, variantes = 2L, lignes_sensibilite = 16L))))
})
verifier("resultat$remplacement : âges x_r à max(plage), rapport q fermé / q construit", {
  r <- F_$resultat$remplacement
  tc <- X$etapes$positionnement$resultat$table_positionnee
  qc <- tc$qx[match(paste(r$sexe, r$age), paste(tc$sexe, tc$age))]
  identical(r$qx_construite, qc) && identical(r$rapport, r$qx_fermee / qc) && nrow(r) == 8L &&
    all(r$etat_rapport == "produite")
})

# --- Kannisto K2 et K1 (#431 ; spécification d'actuary-approfondi, commentaire
# 7337279363 de #431, tests T45 à T71 ; ADR 0020, annotation du 02/12/2026)
#
# Natures des attendus : identité exacte (identical()) pour les sommes, la
# table finale relue, le rejeu, les recalculs depuis intensite_analytique et
# la vraisemblance sous par_annee (constat C4) ; approximation numérique à
# tolérance déclarée pour la forme close (1e-12), les dérivées (1e-5), le
# point estimé (en erreurs types), K1 (1e-10 à 1e-15) et A6 (1e-12) ;
# inégalité exacte vérifiée sur grille pour la borne C1 (T46). Jeux : JEU
# ci-dessus, et tables d'exposition écrites à la main (sans graine).

FC <- tablexp:::force_cellule_kannisto
DFC <- tablexp:::derivees_force_cellule_kannisto
AJ2 <- tablexp:::ajuster_kannisto_k2
DEP2 <- tablexp:::depart_kannisto_k2
CRIT <- tablexp:::critere_kannisto_k2
DCRIT <- tablexp:::derivees_critere_kannisto_k2
FK2 <- fe(methode = "kannisto_k2")
FK1 <- fe(methode = "kannisto_k1")
XK2 <- construire(plan_f(pos = NULL, lissage = LIS, fermeture = FK2))
XK1 <- construire(plan_f(fermeture = FK1))
# Erreurs types de theta = (ln b, c) à partir de la variance des paramètres
# centrés V (transformation T = [[1, -t0], [0, 1]]).
se_theta <- function(V, t0) { Tm <- matrix(c(1, 0, -t0, 1), 2L); sqrt(diag(Tm %*% V %*% t(Tm))) }
# Information de Fisher recalculée dans le test à partir des dérivées de la
# force de cellule (validées par T48).
fisher <- function(a, c_, s, E) {
  g <- DFC(a, c_, s)
  matrix(c(sum(E * g$da^2 / g$d), sum(E * g$da * g$dc / g$d), sum(E * g$da * g$dc / g$d), sum(E * g$dc^2 / g$d)), 2L)
}
# Loi exacte de T47 : âges 80 à 100, b = e^-10, c = 0,1, t0 = 90,5.
X47 <- 80:100
E47 <- c(rep(5000, 5L), rep(1000, 16L))
T047 <- (80 + 100 + 1) / 2
AV <- -10 + 0.1 * T047
D47 <- E47 * FC(-10, 0.1, X47)
K47 <- AJ2(X47, D47, E47, T047, DEP2(X47, D47, E47, T047))
SE47 <- se_theta(solve(K47$I), T047)
# Table construite et table d'exposition écrites à la main pour les appels
# directs de calculer_fermeture() (âges 40 à 100, plage [40, 100]).
TC100 <- data.frame(sexe = "H", age = 40:100, qx = q_ref(1)[41:101], etat = "produite", stringsAsFactors = FALSE)
ex_de <- function(age, E, D, annee = NULL) {
  d <- data.frame(sexe = "H", age = as.integer(age), stringsAsFactors = FALSE)
  if (!is.null(annee)) d$annee <- as.integer(annee)
  d$exposition_centrale <- E; d$evenements <- D
  d
}
k2_direct <- function(ex, xs = 80, xm = 100, niveau = 0.95, methode = "kannisto_k2")
  tablexp:::calculer_fermeture(TC100, c(40, 100), ex, "sexe", methode, niveau, "H", character(0), 95, 110,
                               "x", xs, xm, 60, 0, "a_echoir", numeric(0), "aucune", NULL, NULL, NULL, NULL)

# --- A′. Forme de Kannisto

verifier("T45 (P) forme close de la force de cellule contre stats::integrate() (rel.tol 1e-13), b = e^-10, c = 0,05, 0,1, 0,2, âges 0 à 129 : écart relatif <= 1e-12 (approximation numérique) ; q < 1 - e^-1 à u = +40 (mutation : mu(x + 1/2) au lieu de DeltaH_x)", {
  e <- 0
  for (c_ in c(0.05, 0.1, 0.2)) {
    x <- 0:129
    ex <- vapply(x, function(a) stats::integrate(function(t) stats::plogis(-10 + c_ * t), a, a + 1, rel.tol = 1e-13)$value, 0)
    e <- max(e, abs(FC(-10, c_, x) / ex - 1))
  }
  q40 <- vapply(c(0.05, 0.1, 0.2), function(c_) -expm1(-FC(40, c_, 0)), 0)
  e <= 1e-12 && all(q40 < 0.6321206)
})
verifier("T46 (N) borne C1 : |DeltaH_x / mu(x + 1/2) - 1| <= beta(c) = 2 sinh(c/2)/c - 1 (max r <= beta + 1e-13 en absolu : erreur d'arrondi de max r - beta mesurée au plus à 3,3e-15, atteinte à c = 0,1, sur les quatre c ; min r >= -(c²/24) e^(c/2) / 8) pour c = 0,01, 0,1, 0,2, 1 sur u dans [-40, 40] ; borne pour tout c > 0 (spécification de #236, § 7, Q1) : pour c = 6, 10, 20, 50 sur u dans [-60, 60], max r <= beta (1 + 1e-12) (écart relatif mesuré au plus à 5,1e-16 ; l'absolu 1e-13 ne tient pas à c = 20 : 2,3e-13) et min r >= -1/2 ; témoin : u = -35, c = 0,1, r > c²/24 (mutation : borne c²/24)", {
  u <- seq(-40, 40, by = 0.001)
  ok <- vapply(c(0.01, 0.1, 0.2, 1), function(c_) {
    r <- FC(u, c_, 0) / stats::plogis(u + c_ / 2) - 1
    b <- 2 * sinh(c_ / 2) / c_ - 1
    max(r) <= b + 1e-13 && min(r) >= -(c_^2 / 24) * exp(c_ / 2) / 8
  }, NA)
  u60 <- seq(-60, 60, by = 0.001)
  grands <- vapply(c(6, 10, 20, 50), function(c_) {
    r <- FC(u60, c_, 0) / stats::plogis(u60 + c_ / 2) - 1
    max(r) <= (2 * sinh(c_ / 2) / c_ - 1) * (1 + 1e-12) && min(r) >= -0.5
  }, NA)
  r35 <- FC(-35, 0.1, 0) / stats::plogis(-35 + 0.05) - 1
  all(ok) && all(grands) && r35 > 0.1^2 / 24
})

# --- B′. K2

verifier("T47 (P) K2 sur une loi exacte (D = E DeltaH réel, âges 80 à 100) : convergée, |theta^ - theta_v| <= 1e-8 se + 1e-12 |theta_v|, J et I égales à 1e-12 en relatif (biais de forme nul, approximation numérique ; mutation : mu(x + 1/2) dans le critère)", {
  th <- c(K47$a - K47$c * T047, K47$c); tv <- c(-10, 0.1)
  identical(K47$etat, "convergee") && all(abs(th - tv) <= 1e-8 * SE47 + 1e-12 * abs(tv)) &&
    max(abs(K47$J - K47$I)) <= 1e-12 * max(abs(K47$I))
})
verifier("T48 (N) gradient et information observée analytiques contre différences centrées (h = 1e-6), en theta_v et theta_v + (0,3 ; 0,01) : écart <= 1e-5 x max(|g|, 1) sur le gradient (nul en theta_v), relatif <= 1e-5 sur J ; point estimé contre stats::optim(Nelder-Mead, reltol 1e-14) à 1e-4 erreur type (mesuré 8,3e-6 ; plancher dû à la tolérance de Nelder-Mead sur la fonction, reltol, non au point) (mutation : signe du terme -DeltaH/c de la dérivée en c)", {
  s <- X47 - T047; h <- 1e-6
  ok <- vapply(list(c(AV, 0.1), c(AV + 0.3, 0.11)), function(p) {
    d <- DCRIT(p, s, D47, E47)
    gn <- vapply(1:2, function(k) { e <- c(0, 0); e[k] <- h; (CRIT(p + e, s, D47, E47) - CRIT(p - e, s, D47, E47)) / (2 * h) }, 0)
    Jn <- vapply(1:2, function(k) { e <- c(0, 0); e[k] <- h; -(DCRIT(p + e, s, D47, E47)$g - DCRIT(p - e, s, D47, E47)$g) / (2 * h) }, c(0, 0))
    max(abs(gn - d$g)) <= 1e-5 * max(abs(d$g), 1) && max(abs(Jn - d$J)) <= 1e-5 * max(abs(d$J))
  }, NA)
  o <- stats::optim(c(AV + 0.3, 0.11), function(p) -CRIT(p, s, D47, E47), method = "Nelder-Mead",
                    control = list(reltol = 1e-14, maxit = 5000))
  so <- sqrt(diag(solve(K47$I)))
  all(ok) && all(abs(o$par - c(K47$a, K47$c)) <= 1e-4 * so)
})
verifier("T49 (N) convergence sur la loi exacte de T47 : départ K1 brut contre départ constant, |delta theta_j| <= 2e-8 se_j ; itérations <= 10 (mutation : arrêt sur le code de nlminb)", {
  k <- AJ2(X47, D47, E47, T047, list(a = stats::qlogis(min(sum(D47) / sum(E47), 0.5)), c = 0.1))
  d <- abs(c(k$a - k$c * T047 - (K47$a - K47$c * T047), k$c - K47$c))
  identical(k$etat, "convergee") && all(d <= 2e-8 * SE47) && K47$iterations <= 10L && k$iterations <= 10L
})
verifier("T50 (N) départ : JEU, segment H, plage [75, 90], départ K1 brut contre départ constant, |delta theta_j| <= 2e-8 se_j (constat) ; décès sur un seul âge -> origine constante", {
  j <- JEU[JEU$sexe == "H" & JEU$age >= 75 & JEU$age <= 90, ]
  t0 <- (75 + 90 + 1) / 2
  d0 <- DEP2(j$age, j$evenements, j$exposition_centrale, t0)
  a <- AJ2(j$age, j$evenements, j$exposition_centrale, t0, d0)
  b <- AJ2(j$age, j$evenements, j$exposition_centrale, t0,
           list(a = stats::qlogis(min(sum(j$evenements) / sum(j$exposition_centrale), 0.5)), c = 0.1))
  se <- se_theta(solve(a$I), t0)
  d <- abs(c(a$a - a$c * t0 - (b$a - b$c * t0), a$c - b$c))
  un <- DEP2(80:90, c(rep(0, 5L), 3, rep(0, 5L)), rep(100, 11L), 85.5)
  identical(d0$origine, "k1_taux_bruts") && identical(a$etat, "convergee") && identical(b$etat, "convergee") &&
    all(d <= 2e-8 * se) && identical(un$origine, "constante") && identical(un$c, 0.1)
})
E51 <- c(40, 36, 32, 28, 30); D51 <- c(2, 3, 3, 4, 3)
verifier("T51 (N) par_annee : à 90 ans E = 10 et 20, D = 1 et 2 (sommes 30 et 3), autres âges E/2 par année, D partagé floor/ceil : theta^ identical() à celui de la table agrégée (constat C4 ; mutation : grille_plage(…, FALSE, …), dernière année seule)", {
  ag <- ex_de(86:90, E51, D51)
  pa <- rbind(ex_de(86:90, c(E51[1:4] / 2, 10), c(floor(D51[1:4] / 2), 1), annee = 2015),
              ex_de(86:90, c(E51[1:4] / 2, 20), c(ceiling(D51[1:4] / 2), 2), annee = 2016))
  a <- k2_direct(ag, 86, 90)$resultat$segments
  b <- k2_direct(pa, 86, 90)$resultat$segments
  identical(a$ln_b_estime, b$ln_b_estime) && identical(a$c_estime, b$c_estime) &&
    identical(b$exposition_ajustement, sum(E51)) && identical(b$evenements_ajustement, as.integer(sum(D51)))
})
verifier("T51 intégration : agrégats à deux années, positionnement, par_annee TRUE contre FALSE -> theta^ de K2 identical()", {
  j <- rbind(transform(JEU, annee = 2016), transform(JEU, annee = 2017, exposition_centrale = exposition_centrale / 2,
                                                       evenements = round(evenements / 2)))
  j$exposition_initiale <- j$exposition_centrale + j$evenements / 2
  x <- lapply(c(TRUE, FALSE), function(pa)
    construire_table(j, c(ROLES, annee = "annee"), plan_f(fermeture = FK2, par_annee = pa), tables_reference = list(tv = T_HF)))
  s <- lapply(x, function(y) y$etapes$fermeture$resultat$segments)
  identical(s[[1L]]$ln_b_estime, s[[2L]]$ln_b_estime) && identical(s[[1L]]$c_estime, s[[2L]]$c_estime)
})
verifier("T52 (N) convention 0 ln 0 : un âge de P à E = 0 et D = 0 : aucun NaN, theta^ identical() à l'ajustement sans cet âge, ages_exposition_nulle = 1, ligne exposition_nulle à résidus NA (mutation : convention retirée)", {
  ex <- ex_de(86:90, c(40, 36, 0, 28, 30), c(2, 3, 0, 4, 3))
  r <- k2_direct(ex, 86, 90)$resultat
  s <- r$segments; a <- r$ajustement_ages
  k <- c(1L, 2L, 4L, 5L)
  t0 <- (86 + 90 + 1) / 2
  dk <- DEP2((86:90)[k], ex$evenements[k], ex$exposition_centrale[k], t0)
  f <- AJ2((86:90)[k], ex$evenements[k], ex$exposition_centrale[k], t0, dk)
  l <- a$age == 88L
  identical(s$ln_b_estime, f$a - f$c * t0) && identical(s$c_estime, f$c) && identical(s$ages_exposition_nulle, 1L) &&
    identical(s$ages_ajustement, 4L) && identical(a$etat[l], "exposition_nulle") && is.na(a$residu_pearson[l]) &&
    is.na(a$residu_deviance[l]) && !anyNA(a$residu_pearson[!l]) && !any(is.nan(unlist(s[vapply(s, is.double, NA)])))
})
# Calculer_fermeture() dont l'ajustement de K2 est remplacé (injection dans
# une copie de la fonction, sans crochet dans le code de production) ;
# depuis #432, l'ajustement est appelé par ajuster_methode_fermeture(),
# copiée elle aussi.
avec_ajustement <- function(f_aj) {
  m <- tablexp:::ajuster_methode_fermeture
  environment(m) <- list2env(list(ajuster_kannisto_k2 = f_aj), parent = asNamespace("tablexp"))
  f <- tablexp:::calculer_fermeture
  environment(f) <- list2env(list(ajuster_methode_fermeture = m), parent = asNamespace("tablexp"))
  f
}
verifier("T53 (N) refus de K2, un cas par motif, module fermeture, segment dans les details", {
  j <- JEU[c("sexe", "age", "evenements", "exposition_initiale")]
  ro <- ROLES[c("sexe", "age", "evenements", "exposition_initiale")]
  p <- plan_f(pos = NULL, lissage = LIS, fermeture = FK2); p$etapes$brut$estimateurs <- "binomial"
  E <- rep(100, 21L)
  dern <- refus_de(k2_direct(ex_de(80:100, E, c(rep(0, 20L), 5))))
  dec <- refus_de(k2_direct(ex_de(80:100, E47, round(E47 * rev(FC(-10, 0.1, X47))))))
  # (b) J non définie positive, I définie positive (état information) ; (a) ni J ni I ; (c) état convergee,
  # I non définie positive (#445).
  appel_inj <- function(f_aj) refus_de(avec_ajustement(f_aj)(TC100, c(40, 100), ex_de(80:100, E, rep(1, 21L)), "sexe",
                       "kannisto_k2", 0.95, "H", character(0), 95, 110, "x", 80, 100, 60, 0, "a_echoir", numeric(0),
                       "aucune", NULL, NULL, NULL, NULL))
  info <- appel_inj(function(...) list(etat = "information", a = 0, c = 0.1, iterations = 2L, J = matrix(1, 2L, 2L), I = diag(2)))
  info_a <- appel_inj(function(...) list(etat = "information", a = 0, c = 0.1, iterations = 2L, J = matrix(1, 2L, 2L),
                                         I = matrix(1, 2L, 2L)))
  info_c <- appel_inj(function(...) list(etat = "convergee", a = 0, c = 0.1, iterations = 2L, J = diag(2), I = matrix(1, 2L, 2L)))
  info_r <- refus_de(k2_direct(ex_de(80:100, c(rep(100, 20L), 5), c(rep(0, 20L), 1))))
  tous(list(
    centrale = controle(refus_de(construire_table(j, ro, p)), "kannisto_k2_exposition_centrale_absente"),
    sans_expo = controle(refus_de(k2_direct(ex_de(80:100, replace(E, 3L, 0), rep(1, 21L)))),
                         "kannisto_k2_deces_sans_exposition", fragment = "sexe = « H », âge 82, 1 décès"),
    un_age = controle(refus_de(k2_direct(ex_de(80:100, c(100, rep(0, 20L)), c(1, rep(0, 20L))))),
                      "kannisto_k2_ages_insuffisants", fragment = "sexe = « H », 1"),
    sans_deces = controle(refus_de(k2_direct(ex_de(80:100, E, rep(0, 21L)))), "kannisto_k2_sans_deces"),
    dernier = controle(dern, "kannisto_k2_non_convergence", fragment = "« iterations »") &&
      identical(dern$details$segment, c(sexe = "H")),
    # (b) : texte final de #453 (commentaire 7439484180 d'actuary) ; « maximum local strict » absent (J non définie positive n'exclut pas un maximum local strict)
    information = !tablexp:::information_definie_positive(matrix(1, 2L, 2L)) &&
      tablexp:::information_definie_positive(diag(2)) &&
      isTRUE(controle(info, "kannisto_k2_information_non_definie_positive",
                      fragment = c("au point atteint (ln b = ", "après 2 itération(s)",
                                   "la condition suffisante du second ordre n'est pas vérifiée (matrice d'information observée J non définie positive)",
                                   "le point stationnaire n'est pas établi comme maximum local"))) &&
      !grepl("de Fisher", conditionMessage(info), fixed = TRUE) &&
      !grepl("maximum local strict", conditionMessage(info), fixed = TRUE) &&
      identical(info$details$iterations, 2L) && identical(info$details$etat, "information"),
    information_ni_j_ni_i = isTRUE(controle(info_a, "kannisto_k2_information_non_definie_positive",
                                            fragment = c("observée", "de Fisher", "après 2 itération(s)", "le maximum peut ne pas exister"))) &&
      identical(info_a$details$iterations, 2L) && identical(info_a$details$etat, "information"),
    # (c) : message « de Fisher », sans le texte du cas (a) ; tue la mutation qui retire le test de l'état (#445) ;
    # J définie positive : « maximum local strict atteint au seuil de convergence », seuls les intervalles sont non définis (#453)
    information_convergee = isTRUE(controle(info_c, "kannisto_k2_information_non_definie_positive",
                                            fragment = c("maximum local strict atteint au seuil de convergence",
                                                         "après 2 itération(s) ; matrice d'information observée J définie positive",
                                                         "mais l'information de Fisher n'est pas définie positive : les intervalles ne sont pas définis",
                                                         "de Fisher"))) &&
      !grepl("ni la matrice", conditionMessage(info_c), fixed = TRUE) &&
      !grepl("condition suffisante", conditionMessage(info_c), fixed = TRUE) &&
      identical(info_c$details$iterations, 2L) && identical(info_c$details$etat, "convergee"),
    # (a) par le chemin réel, sans injection (#445) ; ni itérations, ni ln b, ni c contrôlés en valeur (libm) ;
    # `details$iterations` présent, entier de longueur 1 (#453)
    information_ni_j_ni_i_reel = isTRUE(controle(info_r, "kannisto_k2_information_non_definie_positive",
                                                 fragment = c("ni la matrice d'information observée", "le maximum peut ne pas exister"))) &&
      identical(info_r$details$etat, "information") && is.integer(info_r$details$iterations) && length(info_r$details$iterations) == 1L,
    pente = controle(dec, "kannisto_k2_pente_non_positive") && dec$details$c < 0))
})
# Branche `information` d'ajuster_kannisto_k2() (constat M1 de l'audit de
# #431) : dérivées injectées dans une copie de la fonction (fichier de test
# seul), cas mesurés par actuary.
avec_derivees <- function(g, J, I) {
  f <- AJ2
  environment(f) <- list2env(list(derivees_critere_kannisto_k2 = function(...) list(g = g, J = J, I = I)),
                             parent = asNamespace("tablexp"))
  f(X47, D47, E47, T047, list(a = AV, c = 0.1))
}
verifier("T53 (N) branche information de ajuster_kannisto_k2() (injection des dérivées) : g = 0, J = diag(1, -1), I = diag(2) -> information, 0 itération ; J = I = matrix(1, 2, 2) -> information, 0 itération ; témoin g = 0, J = I = diag(2) -> convergee, 0 itération (mutation : information remplacé par convergee au point stationnaire sous I)", {
  a <- avec_derivees(c(0, 0), diag(c(1, -1)), diag(2))
  b <- avec_derivees(c(0, 0), matrix(1, 2L, 2L), matrix(1, 2L, 2L))
  t <- avec_derivees(c(0, 0), diag(2), diag(2))
  identical(a$etat, "information") && identical(a$iterations, 0L) && identical(b$etat, "information") &&
    identical(b$iterations, 0L) && identical(t$etat, "convergee") && identical(t$iterations, 0L)
})
verifier("M2 (P) (audit de #431, C2) survie de la loi ajustée sous débordement de expm1 (ln b = -10, c = 25, x_r = 86, omega = 120 : expm1(850) infini) : forme log-stable, 1,713908e-15 (1e-6 en relatif sur la valeur écrite) contre exp(-somme des forces de cellule) à 1e-13 en relatif, >= e^-(omega - x_r), admise par survie_kannisto_controlee() ; point non saturé (u_r = ln b + c x_r = -5, c = 25, x_r = 91, omega = 125 : 2,093935e-15, > e^-34) contre exp(-somme des forces de cellule) à 1e-13 en relatif ; vecteur (ln b = -2300, -2200 ; c = 25, x_r = 91, omega = 125) identical() aux appels scalaires (4,658886e-15 et 1,713908e-15) ; bits de la forme close inchangés là où expm1(c (omega - x_r)) est fini (identical(), grille) ; garde conservé : entrée NaN -> kannisto_valeur_degeneree (échoue à 470e178 : survie 0, refusée ; mutations : contrôle du garde retiré ; sp(u) = u ; max() au lieu de pmax() dans sp())", {
  v <- tablexp:::survie_kannisto(-10, 25, 86, 120)
  close_ <- function(ln_b, c_, xr, om) exp(-log1p(stats::plogis(ln_b + c_ * xr) * expm1(c_ * (om - xr))) / c_)
  g <- expand.grid(ln_b = c(-30, -10, -3), c_ = c(0.05, 0.1, 1, 5, 20), xr = c(86, 100), om = c(101, 120, 130))
  g <- g[is.finite(expm1(g$c_ * (g$om - g$xr))), ]
  bits <- all(vapply(seq_len(nrow(g)), function(i)
    identical(tablexp:::survie_kannisto(g$ln_b[i], g$c_[i], g$xr[i], g$om[i]), close_(g$ln_b[i], g$c_[i], g$xr[i], g$om[i])), NA))
  # Le cas de l'audit est saturé (v = e^-34 exactement) ; le point u_r = -5 ne l'est pas.
  ns <- tablexp:::survie_kannisto(-5 - 25 * 91, 25, 91, 125)
  vv <- tablexp:::survie_kannisto(c(-2300, -2200), 25, 91, 125)
  tous(list(valeur = abs(v / exp(-sum(FC(-10, 25, 86:119))) - 1) <= 1e-13 && abs(v / 1.713908e-15 - 1) <= 1e-6,
            non_sature = !is.finite(expm1(25 * (125 - 91))) && abs(ns / exp(-sum(FC(-5 - 25 * 91, 25, 91:124))) - 1) <= 1e-13 &&
              abs(ns / 2.093935e-15 - 1) <= 1e-6,
            vecteur = identical(vv, c(tablexp:::survie_kannisto(-2300, 25, 91, 125), tablexp:::survie_kannisto(-2200, 25, 91, 125))) &&
              abs(vv[1L] / 4.658886e-15 - 1) <= 1e-6 && abs(vv[2L] / 1.713908e-15 - 1) <= 1e-6,
            borne = v >= exp(-(120 - 86)),
            valeurs = all(tablexp:::valeurs_kannisto(-10, 25, 86:119, methode = "kannisto_k1") < 1),
            controlee = identical(tablexp:::survie_kannisto_controlee(-10, 25, 86, 120, c(sexe = "H"), "kannisto_k1"), v),
            bits = nrow(g) > 0L && bits,
            garde = controle(refus_de(tablexp:::survie_kannisto_controlee(NaN, 0.1, 86, 120, c(sexe = "H"), "kannisto_k1")),
                             "kannisto_valeur_degeneree", fragment = c("Fermeture (Kannisto K1), segment sexe = « H »", "S(ω)/S(x_r)")),
            admise = identical(tablexp:::survie_kannisto_controlee(-10, 0.1, 86, 120, methode = "kannisto_k2"),
                               tablexp:::survie_kannisto(-10, 0.1, 86, 120))))
})
# Témoin d'intégration C1 (audit de #431 ; spécification d'actuary-approfondi
# de #236, § 7) : JEU, positionnement smr sur une référence écrite à la main
# raide (q_89 = 1e-10, q_90 = 0,3 pour les deux sexes, le reste comme
# reference()) ; K1 sur [89, 90], x_r = 91, omega = 125 : c estimé ~ 22,3,
# expm1(c (omega - x_r)) infini. Refusé à 470e178 (kannisto_valeur_degeneree,
# segment F) ; admis par la forme log-stable de survie_kannisto().
T_RAIDE <- reference(qh = replace(q_ref(1.2), c(90L, 91L), c(1e-10, 0.3)),
                     qf = replace(q_ref(0.7), c(90L, 91L), c(1e-10, 0.3)))  # indices 90 et 91 : âges 89 et 90
verifier("C1 (P) (audit de #431) K1 raide (référence à q_89 = 1e-10, q_90 = 0,3 ; P = [89, 90], x_r = 91, omega = 125) : construction admise, c estimé dans [22,30 ; 22,35] pour H et F, expm1(c (omega - x_r)) infini, survie_loi_fin_sur_raccordement contre l_fin_sur_l_raccordement à 1e-12 en relatif (échoue à 470e178 : kannisto_valeur_degeneree, segment F)", {
  f <- modifier(FK1, age_raccordement = c(91, 91), age_fin_table = c(125, 125), age_min_ajustement = c(89, 89),
                age_max_ajustement = c(90, 90))
  x <- tryCatch(construire(plan_f(fermeture = f), tables = list(tv = T_RAIDE)), refus_tablexp = function(r) r)
  if (inherits(x, "refus_tablexp")) return(sprintf("refus %s : %s", x$motif, conditionMessage(x)))
  s <- x$etapes$fermeture$resultat$segments; z <- x$table$zone_fermee
  l <- z$l_fin_sur_l_raccordement[match(s$sexe, z$sexe)]
  tous(list(segments = identical(sort(s$sexe), c("F", "H")),
            pente = all(s$c_estime >= 22.30 & s$c_estime <= 22.35),
            debordement = all(!is.finite(expm1(s$c_estime * (125 - 91)))),
            survie = all(is.finite(s$survie_loi_fin_sur_raccordement) & s$survie_loi_fin_sur_raccordement > 0) &&
              all(abs(s$survie_loi_fin_sur_raccordement / l - 1) <= 1e-12)))
})
verifier("T54 (N) restitutions sur P : lignes de ajustement_ages = âges de P ; D et E^c identical() aux sommes ; A, résidus et bornes delta égaux aux formules (1e-14) ; déviance = somme des carrés (1e-12) ; intervalles des paramètres = theta^ ± z se, se de solve(I) recalculée (1e-12) (mutation : lignes sur [x_r, omega))", {
  F2 <- XK2$etapes$fermeture
  a <- F2$resultat$ajustement_ages; s <- F2$resultat$segments
  ex <- XK2$etapes$exposition$resultat$exposition
  z <- stats::qnorm(0.975)
  ok <- vapply(seq_len(nrow(s)), function(i) {
    sx <- s$sexe[i]; P <- s$age_min_ajustement[i]:s$age_max_ajustement[i]; ai <- a[a$sexe == sx, ]
    D <- vapply(P, function(x) sum(ex$evenements[ex$sexe == sx & ex$age == x]), 0)
    E <- vapply(P, function(x) sum(ex$exposition_centrale[ex$sexe == sx & ex$age == x]), 0)
    t0 <- (min(P) + max(P) + 1) / 2
    lb <- s$ln_b_estime[i]; c_ <- s$c_estime[i]
    V <- solve(fisher(lb + c_ * t0, c_, P - t0, E))
    se <- se_theta(V, t0)
    dh <- FC(lb, c_, P); A <- E * dh
    g <- DFC(lb + c_ * t0, c_, P - t0)
    sl <- sqrt(V[1, 1] * g$da^2 + 2 * V[1, 2] * g$da * g$dc + V[2, 2] * g$dc^2) / (dh * (1 - dh))
    rd <- sign(D - A) * sqrt(pmax(0, 2 * (ifelse(D > 0, D * log(D / A), 0) - (D - A))))
    pr <- function(u, v) all(abs(u - v) <= 1e-14 * pmax(abs(u), abs(v), 1e-300))
    identical(ai$age, P) && identical(as.double(ai$evenements), D) && identical(ai$exposition_centrale, E) &&
      pr(ai$force_cellule, dh) && pr(ai$attendus, A) && pr(ai$residu_pearson, (D - A) / sqrt(A)) &&
      pr(ai$residu_deviance, rd) && all(abs(ai$borne_inf_force_cellule - stats::plogis(stats::qlogis(dh) - z * sl)) <= 1e-14) &&
      all(abs(ai$borne_sup_force_cellule - stats::plogis(stats::qlogis(dh) + z * sl)) <= 1e-14) &&
      abs(s$deviance[i] - sum(ai$residu_deviance^2)) <= 1e-12 * s$deviance[i] &&
      all(abs(c(s$erreur_type_ln_b[i], s$erreur_type_c[i]) - se) <= 1e-12 * se) &&
      abs(s$borne_inf_c[i] - (c_ - z * s$erreur_type_c[i])) <= 1e-15 && abs(s$borne_sup_ln_b[i] - (lb + z * s$erreur_type_ln_b[i])) <= 1e-14 &&
      identical(s$degres_liberte[i], length(P) - 2L) && identical(s$ages_ajustement[i], length(P))
  }, NA)
  all(ok) && nrow(a) == sum(s$age_max_ajustement - s$age_min_ajustement + 1)
})
verifier("T54 témoin niveau (ADR 0020, annotation du 02/12/2026, (i) ; M657) : niveau = 0,9 sous K2 -> bornes normales des paramètres et bornes delta à z = qnorm(0,95), intervalle des observations à conf.level = 0,9 ; erreurs types et forces de cellule inchangées (mutation : z fixé à qnorm(0,975))", {
  x9 <- construire(plan_f(pos = NULL, lissage = LIS, fermeture = fe(methode = "kannisto_k2", niveau = 0.9)))
  s9 <- x9$etapes$fermeture$resultat$segments; s5 <- XK2$etapes$fermeture$resultat$segments
  a9 <- x9$etapes$fermeture$resultat$ajustement_ages; a5 <- XK2$etapes$fermeture$resultat$ajustement_ages
  g9 <- x9$etapes$fermeture$resultat$observations_groupes
  z9 <- stats::qnorm(0.95); z5 <- stats::qnorm(0.975)
  rap <- function(b, f) (stats::qlogis(b) - stats::qlogis(f))
  ci <- vapply(which(g9$etat == "produite"), function(i)
    identical(c(g9$borne_inf[i], g9$borne_sup[i]), as.vector(stats::poisson.test(g9$evenements[i], g9$attendus[i], conf.level = 0.9)$conf.int)), NA)
  identical(s9$erreur_type_c, s5$erreur_type_c) && identical(a9$force_cellule, a5$force_cellule) &&
    all(abs(s9$borne_sup_c - (s9$c_estime + z9 * s9$erreur_type_c)) <= 1e-15) &&
    all(abs(s9$borne_inf_ln_b - (s9$ln_b_estime - z9 * s9$erreur_type_ln_b)) <= 1e-13) &&
    all(abs(rap(a9$borne_sup_force_cellule, a9$force_cellule) / rap(a5$borne_sup_force_cellule, a5$force_cellule) - z9 / z5) <= 1e-10) &&
    length(ci) >= 1L && all(ci)
})

# --- C′. K1

verifier("T55 (P) K1 sur une loi exacte (âges 80 à 100, b = e^-10, c = 0,1) : identité c^ - c_v = somme (s - sbar) delta / somme (s - sbar)² (1e-15) ; c^ = 0,099983632898 et ln b^ = -9,998347147382 (1e-10) ; écart relatif sur DeltaH de 101 à 129 <= 5e-5 (biais de forme ; mutation : régression sur x)", {
  q <- -expm1(-FC(-10, 0.1, X47))
  a <- tablexp:::ajuster_kannisto_k1(X47, q, 80, 100)
  s <- X47 + 0.5; y <- stats::qlogis(-log1p(-q)); dl <- y - (-10 + 0.1 * s)
  idt <- sum((s - mean(s)) * dl) / sum((s - mean(s))^2)
  x <- 101:129
  abs((a$c - 0.1) - idt) <= 1e-15 && abs(a$c - 0.099983632898) <= 1e-10 && abs(a$ln_b - -9.998347147382) <= 1e-10 &&
    max(abs(FC(a$ln_b, a$c, x) / FC(-10, 0.1, x) - 1)) <= 5e-5 && identical(a$ages, 21L)
})
verifier("T56 (N) K1 contre coef(lm(qlogis(m) ~ I(x + 0,5))) sur la table lissée du jeu unitaire (H, [80, 90]) : c à 1e-12 en relatif, ln b à 1e-12 en absolu (mutation : pondération)", {
  a <- tablexp:::ajuster_kannisto_k1(TLH$age, TLH$qx, 80, 90)
  m <- -log1p(-TLH$qx[P_]); x <- TLH$age[P_]
  co <- unname(stats::coef(stats::lm(stats::qlogis(m) ~ I(x + 0.5))))
  abs(a$c - co[2L]) <= 1e-12 * abs(co[2L]) && abs(a$ln_b - co[1L]) <= 1e-12
})
verifier("T57 (N) refus de K1 : q = 0,92 sur P (hors domaine m < 1), q = 0 (même motif), état interpolee (etat_producteur_exclu), table décroissante sur P (kannisto_k1_pente_non_positive)", {
  t_haut <- reference(qh = replace(q_ref(1.2), 86L, 0.95))
  t0 <- reference(qh = replace(q_ref(1.2), 88L, 0))
  j0 <- JEU; j0$evenements[j0$sexe == "H" & j0$age == 87] <- 0
  qd <- q_ref(1.2); qd[81:91] <- rev(qd[81:91])
  tous(list(
    haut = controle(refus_de(construire(plan_f(fermeture = FK1), donnees = sans_exposition(85), tables = list(tv = t_haut))),
                    "kannisto_k1_taux_hors_domaine", fragment = c("sexe = « H », âge 85", "1 − e⁻¹")),
    zero = controle(refus_de(construire(plan_f(fermeture = FK1), donnees = j0, tables = list(tv = t0))),
                    "kannisto_k1_taux_hors_domaine", fragment = "âge 87, q = 0"),
    interpolee = controle(refus_de(construire(plan_f(pos = NULL, lissage = LIS, fermeture = FK1), donnees = J_INT)),
                          "etat_producteur_exclu", fragment = "âge 85, état « interpolee »"),
    pente = controle(refus_de(construire(plan_f(fermeture = FK1), tables = list(tv = reference(qh = qd)))),
                     "kannisto_k1_pente_non_positive", fragment = "sexe = « H », ĉ = -")))
})
verifier("T58 (N) K2 ne lit pas les états du producteur : âge interpolee dans P (E = 0, D = 0) -> aucun refus, compté dans ages_exposition_nulle (mutation : R9 appliqué à K2)", {
  x <- construire(plan_f(pos = NULL, lissage = LIS, fermeture = FK2), donnees = J_INT)
  s <- x$etapes$fermeture$resultat$segments
  a <- x$etapes$fermeture$resultat$ajustement_ages
  identical(s$ages_exposition_nulle[s$sexe == "H"], 1L) && identical(a$etat[a$sexe == "H" & a$age == 85L], "exposition_nulle")
})
verifier("T59 (N) valeurs dégénérées : valeurs_kannisto(-800, 0,1) (q = 0) et valeurs_kannisto(-10, 800) (expm1 infini) -> kannisto_valeur_degeneree (mutation : contrôle retiré)", tous(list(
  zero = controle(refus_de(tablexp:::valeurs_kannisto(-800, 0.1, 90:95, methode = "kannisto_k2")), "kannisto_valeur_degeneree",
                  fragment = "Fermeture (Kannisto K2), segment (non précisé) : la valeur fermée vaut 0 à l'âge 90"),
  infini = controle(refus_de(tablexp:::valeurs_kannisto(-10, 800, 90:95, c(sexe = "F"), "kannisto_k1")),
                    "kannisto_valeur_degeneree", fragment = c("Fermeture (Kannisto K1), segment sexe = « F »", "à l'âge 90")))))

# --- D′. Plan, table finale, orchestration

verifier("T60 (N) plan : kannisto_k2 et kannisto_k1 admis ; x* et x_max requis sous K2 et K1 (parametre_manquant) ; contraintes de plage et de raccordement sous K2 et K1, libellé de la méthode dans le message ; message de Denuit-Goderniaux identical() à celui de #430", {
  manque <- function(f, n) { f[[n]] <- NULL; r <- refus_de(valider_plan(plan_f(fermeture = f))); !is.null(r) && identical(r$motif, "parametre_manquant") }
  refus_dg <- rv(fermeture = fe(age_min_ajustement = c(90, 82)))
  tous(list(
    admis = is.null(rv(fermeture = FK2)) && is.null(rv(fermeture = FK1)),
    manquants = manque(FK2, "age_min_ajustement") && manque(FK2, "age_max_ajustement") && manque(FK1, "age_min_ajustement") &&
      manque(FK1, "age_max_ajustement"),
    plage_k2 = controle(rv(fermeture = fe(methode = "kannisto_k2", age_min_ajustement = c(90, 82))), "plage_ajustement_invalide",
                        fragment = "Fermeture (Kannisto K2), segment sexe = « H » : la plage d'ajustement [90, 90]"),
    plage_k1 = controle(rv(fermeture = fe(methode = "kannisto_k1", age_max_ajustement = c(91, 90))), "plage_ajustement_invalide",
                        fragment = "Fermeture (Kannisto K1)"),
    raccord_k2 = controle(rv(fermeture = fe(methode = "kannisto_k2", age_raccordement = c(79, 88))), "raccordement_avant_ajustement"),
    dg = identical(conditionMessage(refus_dg), paste("Fermeture (Denuit-Goderniaux), segment sexe = « H » : la plage d'ajustement [90, 90] doit vérifier",
                                               "40 <= x* < x_max <= 90 (au moins deux âges, dans la plage de la table construite)."))))
})
verifier("T61 (P) intensite_analytique et sorties sous K2 et K1 : structure exacte, deux lignes par segment (ln_b, c), age_min et age_max = x_r et omega, valeurs relues de segments ; sorties à trois lignes, textes identical() aux constantes ; qx de [x_r, omega) identical() au recalcul ; sous Denuit-Goderniaux NULL et deux lignes", {
  so3 <- tablexp:::texte_moteur(rbind(tablexp:::SORTIES_TABLE_FINALE, tablexp:::SORTIE_INTENSITE_ANALYTIQUE))
  un <- function(x) {
    t <- x$table; ia <- t$intensite_analytique; s <- x$etapes$fermeture$resultat$segments; v <- t$valeurs
    ord <- unique(v$sexe); s <- s[match(ord, s$sexe), ]
    rec <- vapply(seq_len(nrow(s)), function(i) {
      l <- v$sexe == s$sexe[i] & v$age >= s$age_raccordement[i] & v$age < s$age_fin_table[i]
      lb <- ia$valeur[ia$sexe == s$sexe[i] & ia$parametre == "ln_b"]; c_ <- ia$valeur[ia$sexe == s$sexe[i] & ia$parametre == "c"]
      identical(v$qx[l], -expm1(-FC(lb, c_, as.double(v$age[l]))))
    }, NA)
    identical(names(ia), c("transition", "sexe", "forme", "age_min", "age_max", "parametre", "valeur")) &&
      identical(ia$sexe, rep(ord, each = 2L)) && identical(ia$parametre, rep(c("ln_b", "c"), 2L)) &&
      identical(ia$forme, rep("kannisto", 4L)) && identical(ia$age_min, as.integer(rep(s$age_raccordement, each = 2L))) &&
      identical(ia$age_max, as.integer(rep(s$age_fin_table, each = 2L))) &&
      identical(ia$valeur, as.vector(rbind(s$ln_b_estime, s$c_estime))) && identical(t$sorties, so3) &&
      identical(t$sorties$pas[3L], NA_real_) && identical(t$sorties$nature[3L], "analytique") && all(rec)
  }
  tous(list(k2 = un(XK2), k1 = un(XK1), dg = is.null(X$table$intensite_analytique) && nrow(X$table$sorties) == 2L))
})
verifier("T62 (N) contrat (ix) et (x) : intensite_analytique présente sous Denuit-Goderniaux, ligne manquante, valeur de c modifiée d'un ulp, sorties à deux lignes sous Kannisto -> erreur « controler_table_finale() » (mutation : un contrôle retiré)", {
  t <- XK2$table
  m <- list(
    ix_dg = list({ u <- X$table; u$intensite_analytique <- t$intensite_analytique; u }, X, "ix"),
    ix_ligne = list({ u <- t; u$intensite_analytique <- u$intensite_analytique[-1L, ]; u }, XK2, "ix"),
    x_ulp = list({ u <- t; u$intensite_analytique$valeur[2L] <- u$intensite_analytique$valeur[2L] * (1 + 2^-52); u }, XK2, "x"),
    ix_sorties = list({ u <- t; u$sorties <- u$sorties[1:2, ]; u }, XK2, "ix"))
  base <- is.null(erreur_de(CTF(t, x = XK2)))
  res <- vapply(m, function(k) {
    e <- erreur_de(CTF(k[[1L]], x = k[[2L]]))
    !is.null(e) && !inherits(e, "refus_tablexp") && startsWith(conditionMessage(e), sprintf("controler_table_finale() : invariant (%s)", k[[3L]]))
  }, NA)
  if (!base) "table de référence rejetée" else if (all(res)) TRUE else paste("non relevés :", paste(names(m)[!res], collapse = ", "))
})
verifier("T63 (P) table finale sous K2 (lissage) et sous K1 (positionnement) : Inf à omega seulement, une ligne fin_de_table par table, x$table identical() à table_finale() relue ; R3 levé sous Kannisto", {
  un <- function(x, prod) {
    v <- x$table$valeurs
    relue <- tablexp:::table_finale(x$etapes[[prod]]$resultat[[if (prod == "lissage") "table_lissee" else "table_positionnee"]],
                                    x$etapes[[prod]]$parametres$plage_ages, x$etapes$fermeture$resultat,
                                    x$etapes$donnees$parametres$transition, "sexe")
    identical(which(is.infinite(v$intensite)), which(v$etat == "fin_de_table")) && sum(v$etat == "fin_de_table") == 2L &&
      identical(x$table, relue)
  }
  r3 <- function(f) controle(refus_de(construire(plan_f(fermeture = modifier(f, age_raccordement = c(88, 88), age_min_ajustement = c(86, 82))),
                                                 donnees = sans_exposition(85), tables = list(tv = T_UN))), "fermeture_apres_q_un")
  tous(list(k2 = un(XK2, "lissage"), k1 = un(XK1, "positionnement"), r3_k2 = r3(FK2), r3_k1 = r3(FK1)))
})
verifier("T64 (N) A6 : survie_loi_fin_sur_raccordement contre l_fin_sur_l_raccordement à 1e-12 en relatif, sous K2 et K1, et omega = x_r + 1 (mutation : omega - x_r - 1 dans expm1)", {
  pr <- function(x) {
    s <- x$etapes$fermeture$resultat$segments; z <- x$table$zone_fermee
    l <- z$l_fin_sur_l_raccordement[match(s$sexe, z$sexe)]
    all(abs(s$survie_loi_fin_sur_raccordement / l - 1) <= 1e-12)
  }
  sv <- tablexp:::survie_kannisto(-10, 0.1, 100, 101)
  pr(XK2) && pr(XK1) && abs(sv / exp(log1p(-(-expm1(-FC(-10, 0.1, 100))))) - 1) <= 1e-12
})
verifier("T65 fiche sous K2 : mêmes champs que sans fermeture (lissage), VERSION_FICHE = 8 (#541) ; rejouer_fiche() identical() hors execution", {
  r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(XK2$fiche)))
  identical(names(XK2$fiche), names(XL$fiche)) && identical(XK2$fiche$version_fiche, 8L) &&
    identical(sans_execution(r$construction), sans_execution(XK2))
})
verifier("T66 (P) rapport sous K2 : FORME_KANNISTO mot pour mot, phrase H avec la méthode kannisto_k2, intensite_analytique rendue ; ni « art. 22 » ni « best estimate » ; octets identiques sur deux constructions", {
  h <- rawToChar(ecrire_rapport(XK2)); Encoding(h) <- "UTF-8"
  tous(list(
    forme = grepl(tablexp:::echapper_html(tablexp:::FORME_KANNISTO), h, fixed = TRUE),
    h = grepl("Segment sexe = &quot;H&quot; : Les valeurs de la zone fermée résultent d'une hypothèse de construction (méthode &quot;kannisto_k2&quot;, âge de fin de table 110 déclaré)", h, fixed = TRUE),
    analytique = grepl("<code>table/intensite_analytique</code>", h, fixed = TRUE),
    interdits = !grepl("art. 22|best estimate", h, ignore.case = TRUE),
    octets = identical(ecrire_rapport(XK2), ecrire_rapport(construire(plan_f(pos = NULL, lissage = LIS, fermeture = FK2))))))
})
verifier("T67 graphe : fermeture n'appelle que outils et donnees, brut pour mention_independance() (#443 : statut intervalle), taux_poisson_pondere() et les textes de statut des montants (#632), et exposition pour calculer_exposition(), par structure_par_sexe() (#491 : structure par sexe de la voie B ; ADR 0022, points 5.3 et 11), et pour l'agrégation et les gardes des montants, par observations_zone_fermee_ponderees() (#632 ; ADR 0027, annotation du 24/12/2026, (b)) (stats par ::)", {
  sortie <- executer_rscript(file.path(RACINE, "tests", "controles", "graphe_modules.R"), shQuote(file.path(RACINE, "R")))
  l <- grep("^ *fermeture -> ", sortie$sortie, value = TRUE)
  cibles <- unique(sub("^ *fermeture -> ([a-z_]+).*$", "\\1", l))
  brut <- grep("^ *fermeture -> brut ", l, value = TRUE)
  expo <- grep("^ *fermeture -> exposition ", l, value = TRUE)
  identical(sortie$statut, 0L) && all(cibles %in% c("outils", "donnees", "brut", "exposition")) && length(brut) > 0L &&
    setequal(sub("^.*-> (.*)[)]$", "\\1", brut),
             c("mention_independance", "taux_poisson_pondere", "statuts_sommes_montants", "REGIME_MONTANTS", "INDEP_MONTANTS",
               "HORS_REGIME_FF", "HORS_REGIME_LN", "NON_CALCULE", "SANS_TETE")) &&
    setequal(sub("^.*[(](.*)[)]$", "\\1", expo),
             c("structure_par_sexe -> calculer_exposition",
               paste("observations_zone_fermee_ponderees ->",
                     c("agreger_montants", "controler_sommes_montants", "controler_rapports_montants", "refuser_montants_hors_plage"))))
})
# Phrase de C2 (suites de l'audit de #431 ; spécification de #236, § 7), mot
# pour mot, à la fin de survie_loi_fin_sur_raccordement sous K2 et sous K1.
C2_SURVIE <- paste("au-delà de ω ; si expm1(c (ω − x_r)) déborde en double précision, H(ω) − H(x_r) est évaluée par",
                   "ln(1 + e^u) = max(u, 0) + log1p(e^{−|u|}), u = ln b + c t (identité exacte) ; S(ω)/S(x_r) ≥ e^{−(ω − x_r)} > 0")
verifier("paramètres de l'étape sous K2 et K1 : échos, textes de forme, référence, écarts, statuts (toutes les lignes), algorithme sous K2 seulement ; ajustement_ages sous K2 seulement", {
  p2 <- XK2$etapes$fermeture$parametres; p1 <- XK1$etapes$fermeture$parametres
  base <- c(intersect(tablexp:::PARAMETRES_ETAPES$fermeture$parametre, names(FERM)), "plage_table_construite", "forme",
            "reference_methode", "ecarts", "statuts")
  tous(list(noms = identical(names(p2), c(base, "algorithme")) && identical(names(p1), base),
            textes = identical(p2$forme, tablexp:::texte_moteur(tablexp:::FORME_KANNISTO)) &&
              identical(p1$reference_methode, tablexp:::texte_moteur(tablexp:::REFERENCE_METHODE_KANNISTO)) &&
              identical(p2$algorithme, tablexp:::texte_moteur(tablexp:::ALGORITHME_KANNISTO_K2)),
            statuts = identical(p2$statuts, tablexp:::texte_moteur(rbind(tablexp:::STATUTS_KANNISTO_K2,
                                                                          tablexp:::STATUTS_SENSIBILITE_FERMETURE))) &&
              identical(p1$statuts, tablexp:::texte_moteur(rbind(tablexp:::STATUTS_KANNISTO_K1,
                                                                 tablexp:::STATUTS_SENSIBILITE_FERMETURE))) &&
              grepl("≤ 2 sinh(c/2)/c − 1 pour tout c > 0 (≈ c²/24 quand c est petit)", p1$statuts$statut[1L], fixed = TRUE) &&
              all(vapply(list(p2, p1), function(p) endsWith(p$statuts$statut[p$statuts$grandeur == "survie_loi_fin_sur_raccordement"],
                                                            C2_SURVIE), NA)) &&
              identical(p1$statuts$statut[p1$statuts$grandeur == "intervalle"],
                        F_$parametres$statuts$statut[F_$parametres$statuts$grandeur == "intervalle"]) &&
              grepl("(directement : la vraisemblance de K2 porte sur ces décès et ces expositions)",
                    p2$statuts$statut[p2$statuts$grandeur == "intervalle"], fixed = TRUE),
            resultat = identical(names(XK2$etapes$fermeture$resultat), c("segments", "ajustement_ages", "ages_fermes", "remplacement",
                                                                         "observations_ages", "observations_groupes",
                                                                         "sensibilite_variantes", "sensibilite")) &&
              identical(names(XK1$etapes$fermeture$resultat), names(F_$resultat)),
            colonnes_k1 = identical(setdiff(names(XK1$etapes$fermeture$resultat$segments), names(F_$resultat$segments)),
                                    c("ln_b_estime", "survie_loi_fin_sur_raccordement"))))
})

# --- D. Procédure de type Coale-Kisker, généralisée (#433) ------------------------
#
# Spécification d'actuary-approfondi, commentaire 7348410036 de #433, § 2 à 8,
# tests CK1 à CK12 (CK13 : tests/unitaires/test_jugement_fermeture.R, T78) ;
# M668, M669 (x_p tenu pour x_r) ; ADR 0020, quatrième annotation du
# 02/12/2026. Natures : identités exactes (identical()) pour la queue, le
# recalcul de la table et la non-ingérence ; approximation numérique à
# tolérance déclarée pour (C8) et (C9) ; constat de mesure (1e-9 en relatif)
# pour les valeurs de CK8, relevées sur le prototype de la spécification
# (m5.R). Témoins de mutation nommés dans chaque test (N).

CKP <- function(age, qx, xp, dl, du, xT, mT)
  tablexp:::parametres_coale_kisker(age, qx, as.integer(xp), as.integer(dl), as.integer(du), as.integer(xT), mT)
# Gompertz en force de cellule : m_x = B c^x (c - 1) / ln c (B = 3e-5, c = 1,1).
B_CK <- 3e-5; C_CK <- 1.1
m_gompertz <- function(x) B_CK * C_CK^x * (C_CK - 1) / log(C_CK)
AGES_CK <- 20:100
Q_GOMPERTZ <- -expm1(-m_gompertz(AGES_CK))
# ln m quadratique : -9 + 0,09 (x - 60) + 4e-4 (x - 60)^2 (gamma = 4e-4).
GAMMA_CK <- 4e-4
lnm_quad <- function(x) -9 + 0.09 * (x - 60) + GAMMA_CK * (x - 60)^2
Q_QUAD <- -expm1(-exp(lnm_quad(AGES_CK)))

verifier("CK1 (N) Gompertz (force de cellule B c^x (c - 1)/ln c, B = 3e-5, c = 1,1, âges 20 à 100), x_p 85, x_T 110, m_{x_T} vraie, omega 120, fenêtres (-4, 3), (-10, -1), (-1, 5), (-30, 15) : |k - ln c| <= 1e-14, |s| <= 1e-15, max |m/m_v - 1| sur 85 à 109 <= 1e-13 (approximation numérique ; exact en arithmétique exacte) (mutation : n - 1 au lieu de n dans s)", {
  ok <- character(0)
  for (w in list(c(-4, 3), c(-10, -1), c(-1, 5), c(-30, 15))) {
    a <- CKP(AGES_CK, Q_GOMPERTZ, 85, w[1L], w[2L], 110, m_gompertz(110))
    m <- tablexp:::forces_coale_kisker(a, 120L)[1:25]
    if (!(abs(a$pente - log(C_CK)) <= 1e-14)) ok <- c(ok, sprintf("(%g, %g) k : %.3g", w[1L], w[2L], a$pente - log(C_CK)))
    if (!(abs(a$courbure) <= 1e-15)) ok <- c(ok, sprintf("(%g, %g) s : %.3g", w[1L], w[2L], a$courbure))
    if (!(max(abs(m / m_gompertz(85:109) - 1)) <= 1e-13)) ok <- c(ok, sprintf("(%g, %g) m", w[1L], w[2L]))
  }
  if (length(ok)) paste(ok, collapse = " ; ") else TRUE
})

verifier("CK2 (N) ln m quadratique (-9 + 0,09 (x - 60) + 4e-4 (x - 60)²), x_p 85, x_T 110, m_{x_T} vraie : fenêtres centrées (-4, 3) et (-6, 5) : |s - 2 gamma| <= 1e-14 et max |ln m - ln m_v| sur 85 à 109 <= 1e-13 ; fenêtres décentrées (-3, 3), (-8, -1), (-1, 5) : (C8) à 1e-12 en absolu, s - 2 gamma = -2 dk/(n - 1) et écart de ln m = dk j(n - j)/(n - 1), dk = 2 gamma (c_w - x_p), c_w = (l + u + 1)/2 (mutation : diviseur u - l + 1)", {
  ok <- character(0); n <- 26
  for (w in list(c(-4, 3), c(-6, 5), c(-3, 3), c(-8, -1), c(-1, 5))) {
    a <- CKP(AGES_CK, Q_QUAD, 85, w[1L], w[2L], 110, exp(lnm_quad(110)))
    e <- log(tablexp:::forces_coale_kisker(a, 120L)[1:25]) - lnm_quad(85:109)
    dk <- 2 * GAMMA_CK * ((85 + w[1L] + 85 + w[2L] + 1) / 2 - 85)
    j <- 1:25
    centree <- identical(dk, 0)
    if (centree && !(abs(a$courbure - 2 * GAMMA_CK) <= 1e-14 && max(abs(e)) <= 1e-13))
      ok <- c(ok, sprintf("(%g, %g) centrée", w[1L], w[2L]))
    if (!centree && !(abs(a$courbure - 2 * GAMMA_CK + 2 * dk / (n - 1)) <= 1e-12 &&
                      max(abs(e - dk * j * (n - j) / (n - 1))) <= 1e-12))
      ok <- c(ok, sprintf("(%g, %g) décentrée", w[1L], w[2L]))
    if (!centree && !(max(abs(e)) > 1e-3)) ok <- c(ok, sprintf("(%g, %g) écart de forme non visible", w[1L], w[2L]))
  }
  if (length(ok)) paste(ok, collapse = " ; ") else TRUE
})

verifier("CK3 (N) identités sur une table en forme close non gompertzienne (q = plogis(-9 + 0,1 x + 1e-4 (x - 60)²), sans tirage), x_p 85, fenêtre (-4, 3), x_T 110, m_{x_T} = 1 : (C9) k_85 = ln(m_88/m_81)/7 et s = -[ln(m_84/m_110) + 26 k_85]/325 à 1e-13 en relatif ; voie algébrique indépendante (ln m = a0 + a1 t + a2 t², t = x - 85, système 3 x 3 par solve() : ln m_84, ln m_110 = ln m_{x_T} et pente ln m_85 - ln m_84 = a1 - a2 = k) : ln m de 85 à 109 à 1e-13 en absolu (mutation : signe de s inversé, la coquille de la source)", {
  q <- stats::plogis(-9 + 0.1 * AGES_CK + 1e-4 * (AGES_CK - 60)^2)
  m <- function(x) -log1p(-q[match(x, AGES_CK)])
  a <- CKP(AGES_CK, q, 85, -4, 3, 110, 1)
  k85 <- log(m(88) / m(81)) / 7
  s_src <- -(log(m(84) / 1) + 26 * k85) / 325
  A <- rbind(c(1, -1, 1), c(1, 25, 625), c(0, 1, -1))
  coef <- solve(A, c(log(m(84)), log(1), k85))
  t <- 0:24
  lnm_solve <- coef[1L] + coef[2L] * t + coef[3L] * t^2
  tous(list(k = abs(a$pente / k85 - 1) <= 1e-13, s = abs(a$courbure / s_src - 1) <= 1e-13,
            solve = max(abs(log(tablexp:::forces_coale_kisker(a, 111L)[1:25]) - lnm_solve)) <= 1e-13))
})

# Appel direct de calculer_fermeture() sur une table construite écrite à la
# main, sans segmentation (plage = âges de la table) : exposition de 100 à
# chaque âge, aucun décès ; sensibilité minimale.
ck_direct <- function(age, qx, etat = rep("estimee", length(age)), xr = 85, om = 120, xT = 110, mT = 0.9, dl = -4,
                      du = 3) {
  age <- as.integer(age)
  tablexp:::calculer_fermeture(
    data.frame(age = age, qx = qx, etat = etat, stringsAsFactors = FALSE), as.double(range(age)),
    data.frame(age = age, evenements = 0, exposition_centrale = 100, exposition_initiale = 100),
    segmentation = character(0), methode = "coale_kisker", niveau = 0.95, cle_sexe = character(0),
    cle_segment = character(0), age_raccordement = xr, age_fin_table = om, provenance_age_fin_table = "p",
    age_min_ajustement = NULL, age_max_ajustement = NULL, ages_sensibilite = as.double(min(age)),
    taux_techniques = 0, convention_paiement = "a_echoir", variantes_age_fin_table = numeric(0),
    variante_methode = "aucune", variante_age_raccordement = NULL, variante_age_fin_table = NULL,
    variante_age_min_ajustement = NULL, variante_age_max_ajustement = NULL, age_terminal = xT, force_terminale = mT,
    provenance_force_terminale = "choix de l'entreprise", decalage_debut_fenetre_pente = dl,
    decalage_fin_fenetre_pente = du)
}

verifier("CK4 (N) terminal et queue (Gompertz de CK1, fenêtre (-4, 3), m_{x_T} = 0,9, omega 120) : m sur [x_T, omega - 1] identical() à m_{x_T}, q sur ces âges identical() à -expm1(-m_{x_T}), q_omega = 1 (littéral) ; forme close à j = n égale à m_{x_T} à 1e-13 en relatif (m_{x_T} = 0,9 et vraie) ; forme close égale au cumul exp(ln m_{x_p-1} + Σ k_i) à 1e-13 en relatif ; omega = x_T + 1 : aucun âge à m constant, m_{x_T} seul ; x_T dans la plage (plage 20 à 100, x_r 85, x_T 95, m_{x_T} = 0,5, omega 110, calculer_fermeture() direct) : aux âges 95 à 100 de la plage, q identical() à -expm1(-m_{x_T}) et état remplacee ; de 85 à 94, q identical() à la forme close relue de segments ; de 101 à 109, q = -expm1(-m_{x_T}) et état extrapolee ; q_omega = 1 (mutation : queue à m_{x_T - 1})", {
  a <- CKP(AGES_CK, Q_GOMPERTZ, 85, -4, 3, 110, 0.9)
  m <- tablexp:::forces_coale_kisker(a, 120L)
  q <- tablexp:::valeurs_zone_fermee("coale_kisker", a, 85:120, 120L, NULL)
  n <- 26
  close_n <- function(a) exp(log(a$force_ancrage) + n * a$pente + a$courbure * n * (n - 1) / 2)
  av <- CKP(AGES_CK, Q_GOMPERTZ, 85, -4, 3, 110, m_gompertz(110))
  cumul <- exp(log(a$force_ancrage) + cumsum(a$pente + a$courbure * (85:109 - 85)))
  m1 <- tablexp:::forces_coale_kisker(a, 111L)
  tous(list(queue_m = identical(m[26:35], rep(0.9, 10L)), queue_q = identical(q[26:35], rep(-expm1(-0.9), 10L)),
            omega = identical(q[36L], 1) && length(q) == 36L,
            close = abs(close_n(a) / 0.9 - 1) <= 1e-13 && abs(close_n(av) / m_gompertz(110) - 1) <= 1e-13,
            cumul = max(abs(m[1:25] / cumul - 1)) <= 1e-13,
            omega_xt1 = length(m1) == 26L && identical(m1[26L], 0.9) && identical(m1[1:25], m[1:25]),
            xt_plage = {
              r <- ck_direct(AGES_CK, Q_GOMPERTZ, xT = 95, om = 110, mT = 0.5)
              af <- r$resultat$ages_fermes; sg <- r$resultat$segments; j <- 1:10
              close <- -expm1(-exp(log(sg$force_ancrage) + j * sg$pente_pivot + sg$courbure * j * (j - 1) / 2))
              identical(af$age, 85:110) && identical(af$etat, c(rep("remplacee", 16L), rep("extrapolee", 9L), "fin_de_table")) &&
                identical(af$qx[11:25], rep(-expm1(-0.5), 15L)) && identical(af$qx[1:10], close) && identical(af$qx[26L], 1)
            }))
})

verifier("CK5 (N) avertissement (Gompertz de CK1, x_p 85, fenêtre (-4, 3), x_T 110) : m_{x_T} = 0,1 m_v(110) -> s = ln(0,1)/325 à 1e-12 en relatif, k_x < 0 aux 12 âges 99 à 110, une ligne coale_kisker_pente_negative (étape fermeture, nombre 12, âges 99 et 110 cités, « aucun refus »), ages_pente_negative = 12 ; avec m_{x_T} vraie : aucune ligne, ages_pente_negative = 0 (mutation : test < 0 remplacé par < -1)", {
  r <- ck_direct(AGES_CK, Q_GOMPERTZ, mT = 0.1 * m_gompertz(110))
  r0 <- ck_direct(AGES_CK, Q_GOMPERTZ, mT = m_gompertz(110))
  sg <- r$resultat$segments; av <- r$avertissements
  tous(list(s = abs(sg$courbure / (log(0.1) / 325) - 1) <= 1e-12,
            ages = identical(tablexp:::ages_pente_negative_coale_kisker(tablexp:::parametres_coale_kisker(
              AGES_CK, Q_GOMPERTZ, 85L, -4L, 3L, 110L, 0.1 * m_gompertz(110))), 99:110),
            ligne = nrow(av) == 1L && identical(av$etape, "fermeture") && identical(av$code, "coale_kisker_pente_negative") &&
              identical(av$nombre, 12L) && grepl("de 99 à 110 ans", av$message, fixed = TRUE) &&
              grepl("force décroissante avec l'âge dans la zone fermée ; aucun refus", av$message, fixed = TRUE),
            colonne = identical(sg$ages_pente_negative, 12L),
            vraie = nrow(r0$avertissements) == 0L && identical(r0$resultat$segments$ages_pente_negative, 0L)))
})

verifier("CK6 (N) refus à l'exécution (table de CK1, x_r 85, fenêtre (-4, 3) : âges lus 84 et 81 à 88) : état interpolee à l'ancre 84, à l = 81, à l'âge intérieur 83, à u = 88 -> quatre refus etat_producteur_exclu (âge cité) ; à l'ancre 84 hors de la fenêtre (0, 3) : même refus ; à 89, hors des âges lus : aucun refus ; q = 0 à 83 -> coale_kisker_taux_hors_domaine ; q = 1 à u = 88 >= x_r -> coale_kisker_taux_hors_domaine (et non R3) ; q = 1 à 84 < x_r -> fermeture_apres_q_un en premier ; s grand (fenêtre (-1, 0), k = 5, m_{x_T} = 0,5) -> coale_kisker_valeur_degeneree, premier âge où q fermé vaut 1 cité (mutation : R9 restreint à la fenêtre, ancre exclue)", {
  et <- function(a) { e <- rep("estimee", length(AGES_CK)); e[AGES_CK == a] <- "interpolee"; e }
  qa <- function(a, v) { q <- Q_GOMPERTZ; q[AGES_CK == a] <- v; q }
  exclu <- function(a, dl = -4) {
    r <- refus_de(ck_direct(AGES_CK, Q_GOMPERTZ, et(a), dl = dl))
    tous(list(m = controle(r, "etat_producteur_exclu", fragment = c(sprintf("âge %d, état « interpolee »", a),
                                                                       "x_r − 1 et fenêtre de pente")),
              age = identical(r$details$age, as.integer(a))))
  }
  # Table à pente k = 5 entre 84 et 85 : la forme close dépasse 37,43 en
  # force, q = 1 en double précision avant x_T.
  qd <- Q_GOMPERTZ; qd[AGES_CK == 84] <- -expm1(-0.01); qd[AGES_CK == 85] <- -expm1(-0.01 * exp(5))
  ad <- CKP(AGES_CK, qd, 85, -1, 0, 110, 0.5)
  premier <- 84L + which(-expm1(-tablexp:::forces_coale_kisker(ad, 120L)) == 1)[1L]
  rd <- refus_de(ck_direct(AGES_CK, qd, dl = -1, du = 0, mT = 0.5))
  tous(list(ancre = exclu(84), ancre_hors_fenetre = exclu(84, dl = 0), debut = exclu(81), interieur = exclu(83), fin = exclu(88),
            hors = is.null(refus_de(ck_direct(AGES_CK, Q_GOMPERTZ, et(89)))),
            q0 = controle(refus_de(ck_direct(AGES_CK, qa(83, 0))), "coale_kisker_taux_hors_domaine",
                          fragment = "âge 83, q = 0"),
            q1_u = controle(refus_de(ck_direct(AGES_CK, qa(88, 1))), "coale_kisker_taux_hors_domaine",
                            fragment = "âge 88, q = 1"),
            q1_avant = controle(refus_de(ck_direct(AGES_CK, qa(84, 1))), "fermeture_apres_q_un"),
            degeneree = controle(rd, "coale_kisker_valeur_degeneree", fragment = sprintf("vaut 1 à l'âge %d", premier)) &&
              identical(rd$details$age, premier) && premier < 110L))
})

# Plan sous la procédure sur le jeu de ce fichier (positionnement, plage 40 à
# 90), paramètres dans l'ordre du catalogue ; valeurs illustratives.
FCK <- list(methode = "coale_kisker", niveau = 0.95, cle_sexe = c("H", "F"), cle_segment = character(0),
            age_raccordement = c(86, 88), age_fin_table = c(110, 115),
            provenance_age_fin_table = c("choix de l'entreprise", "valeur de place, jeu écrit à la main"),
            age_terminal = c(105, 108), force_terminale = c(0.9, 0.7),
            provenance_force_terminale = c("choix de l'entreprise", "valeur illustrative, jeu écrit à la main"),
            decalage_debut_fenetre_pente = c(-4, -8), decalage_fin_fenetre_pente = c(3, -1),
            ages_sensibilite = c(60, 85), taux_techniques = c(0, 0.02), convention_paiement = "a_echoir",
            variantes_age_fin_table = numeric(0), variante_methode = "aucune")
fck <- function(...) modifier(FCK, ...)
# Variante de méthode sous la procédure, aux paramètres de la méthode
# principale (écart nul attendu).
VCK <- list(variante_age_raccordement = c(86, 88), variante_age_fin_table = c(110, 115), variante_age_terminal = c(105, 108),
            variante_force_terminale = c(0.9, 0.7), variante_decalage_debut_fenetre_pente = c(-4, -8),
            variante_decalage_fin_fenetre_pente = c(3, -1))
avec_vck <- function(f, ...) modifier(c(modifier(f, variante_methode = "coale_kisker"), VCK), ...)

# Un cas par motif du § 3 de la spécification, bords compris : libellé,
# fermeture, motif attendu (NULL : admis), module, fragment du message.
# Témoins : un cas refusé échoue si son contrôle est retiré (mesuré pour
# coale_kisker_ancrage_hors_plage) ; un bord admis échoue si l'inégalité est
# resserrée (mesuré pour u = dernier âge : u > max devenu u >= max).
CAS_CK7 <- list(
  list("x_T = x_r (86)", fck(age_terminal = c(86, 108)), "coale_kisker_age_terminal_non_superieur_raccordement",
       "fermeture", c("segment sexe = « H »", "x_T (86)", "raccordement 86")),
  list("x_T = x_r + 1 admis", fck(age_terminal = c(87, 108)), NULL),
  list("omega = x_T (100)", fck(age_terminal = c(100, 108), age_fin_table = c(100, 115)),
       "coale_kisker_age_fin_table_non_superieur_terminal", "fermeture", c("fin de table 100", "x_T (100)")),
  list("omega = x_T + 1 admis", fck(age_terminal = c(100, 108), age_fin_table = c(101, 115)), NULL),
  list("ancrage : x_r = premier âge (40)", fck(age_raccordement = c(40, 88), decalage_debut_fenetre_pente = c(0, -8)),
       "coale_kisker_ancrage_hors_plage", "fermeture", c("x_r − 1 = 39", "premier âge 40")),
  list("ancrage : x_r = premier âge + 1 admis", fck(age_raccordement = c(41, 88), decalage_debut_fenetre_pente = c(-1, -8)),
       NULL),
  list("fenêtre : l = premier âge - 1", fck(decalage_debut_fenetre_pente = c(-47, -8)),
       "coale_kisker_fenetre_pente_hors_plage", "fermeture", c("[39, 89]", "[40, 90]")),
  list("fenêtre : l = premier âge admis", fck(decalage_debut_fenetre_pente = c(-46, -8)), NULL),
  list("fenêtre : u = dernier âge + 1", fck(decalage_fin_fenetre_pente = c(5, -1)),
       "coale_kisker_fenetre_pente_hors_plage", "fermeture", "[82, 91]"),
  list("fenêtre : u = dernier âge admis", fck(decalage_fin_fenetre_pente = c(4, -1)), NULL),
  list("fenêtre : d_l = d_u", fck(decalage_debut_fenetre_pente = c(3, -8)), "coale_kisker_fenetre_pente_invalide",
       "fermeture", "decalage_debut_fenetre_pente"),
  list("fenêtre : d_l = d_u - 1 admis", fck(decalage_debut_fenetre_pente = c(2, -8)), NULL),
  list("force terminale 37,5", fck(force_terminale = c(37.5, 0.7)), "coale_kisker_force_terminale_invalide",
       "fermeture", "force_terminale"),
  list("force terminale 37,4 admise", fck(force_terminale = c(37.4, 0.7)), NULL),
  list("grille : omega' = x_T (105)", fck(age_terminal = c(105, 105), variantes_age_fin_table = 105),
       "variante_age_fin_table_hors_domaine", "fermeture", c("variante 105", "x_T du segment (105)")),
  list("grille : omega' = x_T + 1 admis", fck(age_terminal = c(105, 105), variantes_age_fin_table = 106), NULL),
  list("x_T integer", fck(age_terminal = c(105L, 108L)), "coale_kisker_age_terminal_invalide", "fermeture", "age_terminal"),
  list("x_T NA", fck(age_terminal = c(105, NA)), "coale_kisker_age_terminal_invalide"),
  list("x_T NaN", fck(age_terminal = c(NaN, 108)), "coale_kisker_age_terminal_invalide"),
  list("x_T Inf", fck(age_terminal = c(Inf, 108)), "coale_kisker_age_terminal_invalide"),
  list("x_T = 110,5", fck(age_terminal = c(110.5, 108)), "coale_kisker_age_terminal_invalide"),
  list("x_T négatif", fck(age_terminal = c(-1, 108)), "coale_kisker_age_terminal_invalide"),
  list("force terminale 0", fck(force_terminale = c(0, 0.7)), "coale_kisker_force_terminale_invalide"),
  list("force terminale -0,1", fck(force_terminale = c(-0.1, 0.7)), "coale_kisker_force_terminale_invalide"),
  list("force terminale NA", fck(force_terminale = c(0.9, NA)), "coale_kisker_force_terminale_invalide"),
  list("force terminale Inf", fck(force_terminale = c(Inf, 0.7)), "coale_kisker_force_terminale_invalide"),
  list("force terminale integer", fck(force_terminale = c(1L, 1L)), "coale_kisker_force_terminale_invalide"),
  list("d_l integer", fck(decalage_debut_fenetre_pente = c(-4L, -8L)), "coale_kisker_fenetre_pente_invalide"),
  list("d_u NaN", fck(decalage_fin_fenetre_pente = c(3, NaN)), "coale_kisker_fenetre_pente_invalide"),
  list("d_l = -4,5", fck(decalage_debut_fenetre_pente = c(-4.5, -8)), "coale_kisker_fenetre_pente_invalide"),
  list("provenance de m_{x_T} NA", fck(provenance_force_terminale = c("x", NA)),
       "coale_kisker_provenance_force_terminale_invalide", "fermeture", "segment(s) en défaut : sexe = « F »"),
  list("provenance de m_{x_T} vide", fck(provenance_force_terminale = c("", "x")),
       "coale_kisker_provenance_force_terminale_invalide", "fermeture", "segment(s) en défaut : sexe = « H »"),
  list("provenance de m_{x_T} blanche", fck(provenance_force_terminale = c(" \t", "x")),
       "coale_kisker_provenance_force_terminale_invalide"),
  list("provenance « choix de l'entreprise » admise",
       fck(provenance_force_terminale = c("choix de l'entreprise", "choix de l'entreprise")), NULL),
  list("x_T de longueur 1 pour k = 2", fck(age_terminal = 105), "longueur_parametre_fermeture", "fermeture",
       "« age_terminal »"),
  list("provenance de m_{x_T} de longueur 1", fck(provenance_force_terminale = "x"), "longueur_parametre_fermeture"),
  list("age_min_ajustement sous coale_kisker", fck(age_min_ajustement = c(80, 82)), "parametre_inattendu",
       "construire_table", "« age_min_ajustement »"),
  list("age_terminal sous denuit_goderniaux", fe(age_terminal = c(105, 108)), "parametre_inattendu", "construire_table",
       "« age_terminal »"),
  # Deux défauts : le premier dans l'ordre du § 3 l'emporte.
  list("deux défauts : x_T non entier et provenance de omega vide (étapes 3 et 4)",
       fck(age_terminal = c(105.5, 108), provenance_age_fin_table = c("", "x")), "coale_kisker_age_terminal_invalide"),
  list("deux défauts : force terminale nulle et fenêtre d_l = d_u (étape 3, ordre interne)",
       fck(force_terminale = c(0, 0.7), decalage_debut_fenetre_pente = c(3, -8)), "coale_kisker_force_terminale_invalide"),
  list("deux défauts : provenance de m_{x_T} vide et x_T = x_r (étapes 4 et 5)",
       fck(provenance_force_terminale = c("", "x"), age_terminal = c(86, 108)),
       "coale_kisker_provenance_force_terminale_invalide"),
  list("deux défauts : R2 (omega = 90) et fenêtre hors plage au même segment (étape 5, refus communs d'abord)",
       fck(age_fin_table = c(90, 115), decalage_fin_fenetre_pente = c(5, -1)), "age_fin_table_dans_plage"),
  list("deux défauts : x_T = x_r et omega = x_T (étape 5, ordre interne)",
       fck(age_terminal = c(86, 108), age_fin_table = c(110, 108)), "coale_kisker_age_terminal_non_superieur_raccordement"),
  # Variante de méthode sous la procédure.
  list("variante coale_kisker aux paramètres de la méthode admise", avec_vck(FCK), NULL),
  list("variante coale_kisker : x_T = x_r (motif repris, mention)", avec_vck(FCK, variante_age_terminal = c(86, 108)),
       "coale_kisker_age_terminal_non_superieur_raccordement", "fermeture",
       c("(procédure de type Coale-Kisker), variante de méthode, segment sexe = « H »")),
  list("variante coale_kisker : force terminale 37,5 (mention, nom de la clé)",
       avec_vck(FCK, variante_force_terminale = c(37.5, 0.7)), "coale_kisker_force_terminale_invalide", "fermeture",
       c(", variante de méthode :", "variante_force_terminale")),
  list("variante coale_kisker : fenêtre hors plage", avec_vck(FCK, variante_decalage_fin_fenetre_pente = c(5, -1)),
       "coale_kisker_fenetre_pente_hors_plage", "fermeture", ", variante de méthode, segment sexe = « H »"),
  list("variante coale_kisker : variante_age_min_ajustement", avec_vck(FCK, variante_age_min_ajustement = c(80, 82)),
       "parametre_inattendu", "construire_table", "« variante_age_min_ajustement »"),
  list("variante coale_kisker sous denuit_goderniaux admise", avec_vck(fe()), NULL))
for (cas in CAS_CK7) {
  attendu <- if (length(cas) >= 3L) cas[[3L]]
  verifier(sprintf("CK7 (N) plan : %s -> %s", cas[[1L]], if (is.null(attendu)) "admis" else attendu), {
    r <- rv(fermeture = cas[[2L]])
    if (is.null(attendu)) { if (is.null(r)) TRUE else sprintf("refus %s : %s", r$motif, conditionMessage(r)) }
    else controle(r, attendu, module = if (length(cas) >= 4L) cas[[4L]] else "fermeture",
                  fragment = if (length(cas) >= 5L) cas[[5L]])
  })
}
for (n in c("age_terminal", "force_terminale", "provenance_force_terminale", "decalage_debut_fenetre_pente",
            "decalage_fin_fenetre_pente")) {
  verifier(sprintf("CK7 (N) %s retiré sous coale_kisker -> parametre_manquant, details$parametre exact (aucun défaut ; mutation : condition methode retirée du catalogue)", n), {
    f <- FCK; f[[n]] <- NULL
    r <- rv(fermeture = f)
    tous(list(motif = controle(r, "parametre_manquant", module = "construire_table"), detail = identical(r$details$parametre, n)))
  })
}
for (n in names(VCK)) {
  verifier(sprintf("CK7 (N) variante_methode = coale_kisker, %s retiré -> parametre_manquant (aucun défaut)", n), {
    f <- avec_vck(FCK); f[[n]] <- NULL
    r <- rv(fermeture = f)
    tous(list(motif = controle(r, "parametre_manquant", module = "construire_table"), detail = identical(r$details$parametre, n)))
  })
}
verifier("CK7 (N) message de methode_fermeture_invalide : les quatre méthodes citées", {
  controle(rv(fermeture = fe(methode = "kannisto")), "methode_fermeture_invalide",
           fragment = "« denuit_goderniaux », « kannisto_k2 », « kannisto_k1 », « coale_kisker »")
})

# CK8 : jeu et lissage de R15 (plan de R18 : tests/reference/outils_reference.R,
# chargé en UTF-8 dans un environnement propre), plan de R20 sans variante de
# méthode ni grille omega'.
REF <- new.env()
for (e_ in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8", keep.source = FALSE))
  eval(e_, REF)
rm(e_)
P20 <- REF$plans_reference()$R20
E20 <- REF$tirer_entree(P20$entree)
plan_ck8 <- local({
  p <- P20$plan; f <- p$etapes$fermeture
  f$variantes_age_fin_table <- numeric(0); f$variante_methode <- "aucune"
  f[grep("^variante_(age|force|decalage)", names(f))] <- NULL
  p$etapes$fermeture <- f; p
})
X8 <- construire_table(E20$donnees, E20$roles, plan_ck8, tables_reference = REF$tables_du_plan(P20))
X20 <- construire_table(E20$donnees, E20$roles, P20$plan, tables_reference = REF$tables_du_plan(P20))
S8 <- X8$etapes$fermeture$resultat$segments

verifier("CK8 (N) construction (jeu et lissage de R15 ; H : x_r 86, fenêtre (-4, 3), x_T 110, m 0,9, omega 120 ; F : x_r 91, fenêtre (-8, -1), x_T 110, m 0,7, omega 130) : états (F raccordé à max + 1 : aucun âge remplacé), zone_fermee (bornes d'ajustement NA), intensite_analytique NULL, sorties à deux lignes ; ages_fermes$qx identical() au recalcul (C4) et (C5) depuis force_ancrage, pente_pivot, courbure et force_terminale relus ; x$table identical() à table_finale() ; controler_table_finale() passe ; segments (colonnes, centre de F = 87), textes et statuts ; valeurs de contrôle du prototype (m5.R) à 1e-9 en relatif (constat de mesure) (mutation : forme close évaluée en j - 1)", {
  v <- X8$table$valeurs; zf <- X8$table$zone_fermee; af <- X8$etapes$fermeture$resultat$ages_fermes
  p <- X8$etapes$fermeture$parametres
  recalc <- unlist(lapply(seq_len(nrow(S8)), function(i) {
    sg <- S8[i, ]; j <- seq_len(sg$age_terminal - sg$age_raccordement)
    m <- c(exp(log(sg$force_ancrage) + j * sg$pente_pivot + sg$courbure * j * (j - 1) / 2),
           rep(sg$force_terminale, sg$age_fin_table - sg$age_terminal))
    c(-expm1(-m), 1)
  }))
  tc <- tablexp:::table_construite(X8$etapes, "sexe", "lissage")
  attendu <- list(F = c(0.0755925008259, 0.00421125347015, 0.0720616999645, 9.92311156724e-09),
                  H = c(0.0756804453099, 0.00182912637705, 0.0810729780422, 8.8381402476e-08))
  valeurs <- vapply(c("F", "H"), function(sx) {
    i <- match(sx, S8$sexe)
    abs(c(S8$pente_pivot[i], S8$courbure[i], v$qx[v$sexe == sx & v$age == S8$age_raccordement[i]],
          zf$l_fin_sur_l_raccordement[zf$sexe == sx]) / attendu[[sx]] - 1) <= 1e-9
  }, logical(4L))
  cols <- c("sexe", "methode", "age_raccordement", "age_fin_table", "provenance_age_fin_table", "age_min_ajustement",
            "age_max_ajustement", "age_terminal", "force_terminale", "provenance_force_terminale", "age_debut_fenetre_pente",
            "age_fin_fenetre_pente", "centre_fenetre_pente", "force_ancrage", "force_debut_fenetre_pente",
            "force_fin_fenetre_pente", "pente_pivot", "courbure", "ages_pente_negative", "q_raccordement",
            "q_avant_raccordement", "discontinuite", "etat_discontinuite", "evenements_au_dela_fin_table",
            "exposition_au_dela_fin_table")
  tous(list(
    etats = identical(unique(v$etat[v$sexe == "H"]), c("estimee", "remplacee", "extrapolee", "fin_de_table")) &&
      identical(unique(v$etat[v$sexe == "F"]), c("estimee", "extrapolee", "fin_de_table")),
    zone = identical(zf$age_min_ajustement, c(NA_integer_, NA_integer_)) && identical(zf$age_max_ajustement, zf$age_min_ajustement) &&
      identical(zf$methode, c("coale_kisker", "coale_kisker")) && identical(zf$age_raccordement, c(91L, 86L)),
    analytique = is.null(X8$table$intensite_analytique) && identical(X8$table$sorties$sortie, c("qx", "intensite")),
    recalcul = identical(af$qx, recalc),
    table_finale = identical(X8$table, tablexp:::table_finale(tc$table, tc$plage_ages, X8$etapes$fermeture$resultat,
                                                              X8$etapes$donnees$parametres$transition, "sexe")),
    controle = isTRUE(tablexp:::controler_table_finale(X8$table, tc, "sexe", TRUE, FALSE, NULL)),
    colonnes = identical(names(S8), cols) && identical(S8$centre_fenetre_pente, c(87, 86)) &&
      identical(S8$age_debut_fenetre_pente, c(83L, 82L)) && identical(S8$age_fin_fenetre_pente, c(90L, 89L)) &&
      identical(S8$force_terminale, c(0.7, 0.9)) && identical(S8$ages_pente_negative, c(0L, 0L)),
    textes = identical(p$forme, tablexp:::texte_moteur(tablexp:::FORME_COALE_KISKER)) &&
      identical(p$reference_methode, tablexp:::texte_moteur(tablexp:::REFERENCE_METHODE_COALE_KISKER)) &&
      identical(p$ecarts, tablexp:::texte_moteur(tablexp:::ECARTS_COALE_KISKER)) &&
      identical(p$statuts, tablexp:::texte_moteur(rbind(tablexp:::STATUTS_COALE_KISKER, tablexp:::STATUTS_SENSIBILITE_FERMETURE))),
    diagnostics = identical(X8$etapes$fermeture$diagnostics$ages_ajustement, 0L) && nrow(X8$avertissements[X8$avertissements$etape == "fermeture", ]) == 0L,
    valeurs = if (all(valeurs)) TRUE else paste(which(!valeurs), collapse = ",")))
})

verifier("CK8 (N) textes fixes et statuts (§ 5 de la spécification, visés au commit) : FORME_COALE_KISKER, REFERENCE_METHODE_COALE_KISKER, ECARTS_COALE_KISKER mot pour mot (débuts et fins, valeurs écrites à la main) ; STATUTS_COALE_KISKER : treize lignes dans l'ordre, textes communs identical() à ceux de STATUTS_FERMETURE, qx_extrapolee et intervalle propres ; qx_remplacee identical() au texte visé en reprise, écrit à la main", {
  st <- tablexp:::STATUTS_COALE_KISKER; sf <- tablexp:::STATUTS_FERMETURE
  g <- function(n, t = st) t$statut[t$grandeur == n]
  tous(list(
    forme = startsWith(tablexp:::FORME_COALE_KISKER, "forme : ln m_x quadratique en x de x_p − 1 à x_T (k_x = ln(m_x/m_{x−1}) affine en x,") &&
      endsWith(tablexp:::FORME_COALE_KISKER, "q_ω = 1 (convention de l'outil) ; adéquation à la plage d'âges visée non documentée par une source lue"),
    reference = startsWith(tablexp:::REFERENCE_METHODE_COALE_KISKER, "Coale et Kisker (1990), Asian and Pacific Population Forum 4(1), p. 17-18, http://hdl.handle.net/10125/3598, consulté le 25/10/2026 ; non relu sur l'image ; SHA-256 non mesuré ; MD5 déclaré par l'archive d4c43b24ed66cce463bdf779c22052b1, non mesuré") &&
      grepl("(k_x = k₈₅ + s(x − 85), s = −[ln(m₈₄/m₁₁₀) + 26 k₈₅]/325, k₈₅ = ln(m₈₈/m₈₁)/7), dite « de type Coale-Kisker, généralisée »",
            tablexp:::REFERENCE_METHODE_COALE_KISKER, fixed = TRUE),
    ecarts = startsWith(tablexp:::ECARTS_COALE_KISKER, "généralisée : âge pivot (égal à l'âge de raccordement), x_T, m_{x_T}, fenêtre de pente et ω déclarés") &&
      grepl("m = 1 donne q ≈ 0,632 contre 0,667 sous répartition uniforme", tablexp:::ECARTS_COALE_KISKER, fixed = TRUE),
    grandeurs = identical(st$grandeur, c("parametres_calcules", "qx_remplacee", "qx_extrapolee", "force_terminale", "pente_negative",
                                         "variante_age_fin_table", "fin_de_table", "discontinuite", "remplacement", "attendus",
                                         "intervalle", "exposition_centrale_absente", "au_dela_fin_table")),
    communs = all(vapply(c("fin_de_table", "discontinuite", "remplacement", "attendus", "exposition_centrale_absente",
                           "au_dela_fin_table"), function(n) identical(g(n), g(n, sf)), NA)),
    extrapolee = identical(g("qx_extrapolee"), paste(g("qx_extrapolee", sf), "; de x_T à ω − 1, m constant égal à m_{x_T} déclarée, règle non tirée de la source (M406, (4d))")),
    intervalle = identical(g("intervalle"), paste0(sub("non calibré aux âges remplacés.*$", "", g("intervalle", sf)),
                                                   "non calibré aux âges de la fenêtre de pente lus par la procédure (à travers la table construite) ; ailleurs, contrôle de faible puissance ; aucun verdict")),
    pente = identical(g("pente_negative"), "nombre d'âges de [x_p, x_T] où k_x < 0 ; avertissement coale_kisker_pente_negative, sans refus ni verdict"),
    remplacee = identical(g("qx_remplacee"), paste("q_x = 1 − exp(−m_x), ln m_x = ln m_{x_p−1} + j k_{x_p} + s j(j − 1)/2, j = x − x_p + 1,",
                                                   "aux âges de la plage de la table construite de x_p à x_T − 1, et m_x = m_{x_T} déclarée",
                                                   "aux âges de la plage à partir de x_T s'il y en a (règle non tirée de la source, M406, (4d)) ;",
                                                   "calcul déterministe, sans intervalle ; valeur d'une forme supposée dès l'âge pivot, dont",
                                                   "le risque de modèle n'est pas quantifié"))))
})

# Jeu de ce fichier, procédure avec grille omega' (109 ; 110 = omega de H ;
# 115 = omega de F).
XC <- construire(plan_f(fermeture = fck(variantes_age_fin_table = c(109, 110, 115))))
SC <- XC$etapes$fermeture$resultat

verifier("CK9 (N) sensibilité sous la procédure : omega' (109, 110, 115) : valeurs identical() à facteur_rente() sur la table finale tronquée en omega' (omega' <= omega) ou prolongée à m_{x_T} constant (omega' > omega), soit q identical() à la table principale sur [x_r, min(omega, omega') - 1] ; omega' = omega : écart exactement nul ; k et s recopiés sur les lignes omega' ; c_estime, ln_b_estime, x* et x_max NA ; aucune ligne non tronquée ; colonnes pente_pivot et courbure juste après ln_b_estime, absentes sous Denuit-Goderniaux (plan de R18 : variante K1) (mutation : colonnes pente_pivot et courbure ajoutées sous toute méthode)", {
  v <- SC$sensibilite_variantes; s <- SC$sensibilite; ok <- character(0)
  sg <- SC$segments
  for (sx in c("H", "F")) for (w in c(109, 110, 115)) {
    tv <- XC$table$valeurs; tv <- tv[tv$sexe == sx, ]
    om <- max(tv$age); mt <- sg$force_terminale[sg$sexe == sx]
    qw <- if (w <= om) c(tv$qx[tv$age < w], 1) else c(tv$qx[tv$age < om], rep(-expm1(-mt), w - om), 1)
    l <- s$sexe == sx & s$variante == "age_fin_table" & s$age_fin_table == w & s$grandeur == "facteur_rente" & s$taux == 0.02
    if (!identical(s$valeur[l], tablexp:::facteur_rente(qw, tv$age[1L], c(60, 85), 0.02, "a_echoir")$valeur[, 1L]))
      ok <- c(ok, paste(sx, w))
    if (w == om && !identical(s$ecart[s$sexe == sx & s$variante == "age_fin_table" & s$age_fin_table == w], rep(0, 8L)))
      ok <- c(ok, paste(sx, w, "écart non nul"))
  }
  i_ln <- match("ln_b_estime", names(v))
  tous(list(valeurs = if (length(ok)) paste(ok, collapse = ", ") else TRUE,
            recopie = all(vapply(c("H", "F"), function(sx) length(unique(v$pente_pivot[v$sexe == sx])) == 1L &&
                                   length(unique(v$courbure[v$sexe == sx])) == 1L, NA)) &&
              identical(v$pente_pivot[v$variante == "table_finale"], sg$pente_pivot),
            na = all(is.na(v$c_estime)) && all(is.na(v$ln_b_estime)) && all(is.na(v$age_min_ajustement)) &&
              all(is.na(v$age_max_ajustement)),
            non_tronquee = !any(v$variante %in% c("non_tronquee", "methode_non_tronquee")),
            colonnes = identical(names(v)[i_ln + 1:2], c("pente_pivot", "courbure")) &&
              !any(c("pente_pivot", "courbure") %in% names(F_$resultat$sensibilite_variantes))))
})

verifier("CK9 (N) variante de méthode coale_kisker aux paramètres de la méthode principale : écart exactement nul ; sous Denuit-Goderniaux avec variante coale_kisker, colonnes pente_pivot et courbure présentes, NA sur les lignes de Denuit-Goderniaux, égales à k et s de la variante (recalculés par parametres_coale_kisker()) sur la ligne methode ; omega' <= x_T de la méthode principale seul refusé (la variante de méthode n'entre pas dans la grille) (mutation : colonnes pente_pivot et courbure omises quand seule la variante de méthode est coale_kisker)", {
  x1 <- construire(plan_f(fermeture = avec_vck(FCK)))
  x2 <- construire(plan_f(fermeture = avec_vck(fe(variantes_age_fin_table = numeric(0)))))
  s1 <- x1$etapes$fermeture$resultat$sensibilite
  v2 <- x2$etapes$fermeture$resultat$sensibilite_variantes
  tc <- tablexp:::table_construite(x2$etapes, "sexe", "positionnement")$table
  th <- tc[tc$sexe == "H", ]
  a <- tablexp:::parametres_coale_kisker(th$age, th$qx, 86L, -4L, 3L, 105L, 0.9)
  tous(list(nul = identical(s1$ecart[s1$variante == "methode"], rep(0, 16L)),
            colonnes = identical(v2$variante, rep(c("table_finale", "methode"), 2L)) &&
              all(is.na(v2$pente_pivot[v2$variante == "table_finale"])) && all(is.na(v2$courbure[v2$variante == "table_finale"])) &&
              identical(v2$pente_pivot[v2$sexe == "H" & v2$variante == "methode"], a$pente) &&
              identical(v2$courbure[v2$sexe == "H" & v2$variante == "methode"], a$courbure) &&
              identical(v2$c_estime[v2$variante == "methode"], c(NA_real_, NA_real_))))
})

verifier("CK10 (N) non-ingérence : deux plans sous la procédure qui ne diffèrent que par la variante de méthode et la sensibilité (âges, taux, convention, grille) rendent x$table identical() et les autres éléments de l'étape identical() (hors sensibilite_variantes, sensibilite et leurs deux décomptes) ; R20 et son plan sans variante ni grille (CK8) : x$table identical() (mutation : force terminale de la variante de méthode lue pour la fermeture principale)", {
  x2 <- construire(plan_f(fermeture = avec_vck(fck(ages_sensibilite = 70, taux_techniques = 0.04, convention_paiement = "echu"),
                                               variante_force_terminale = c(0.5, 0.4))))
  r1 <- XC$etapes$fermeture; r2 <- x2$etapes$fermeture
  hors <- function(l, n) l[setdiff(names(l), n)]
  tous(list(table = identical(XC$table, x2$table),
            resultat = identical(hors(r1$resultat, c("sensibilite_variantes", "sensibilite")),
                                 hors(r2$resultat, c("sensibilite_variantes", "sensibilite"))),
            diagnostics = identical(hors(r1$diagnostics, c("variantes", "lignes_sensibilite")),
                                    hors(r2$diagnostics, c("variantes", "lignes_sensibilite"))),
            avertissements = identical(XC$avertissements, x2$avertissements),
            r20 = identical(X20$table, X8$table)))
})

verifier("CK11 (P) plan sous la procédure (provenance de m_{x_T} accentuée, marquée UTF-8) : valider_plan() passe, valider_plan(canoniser_plan(p)) passe, canoniser_plan() idempotente, aller-retour lire_plan(ecrire_plan(p)) identical() sous la locale de la session et sous LC_CTYPE = C ; rejouer_fiche() identical() hors execution ; rapport figé écrit (forme citée)", {
  cn <- function(p) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES,
                                             tablexp:::ordres_canoniques())
  p <- plan_f(fermeture = avec_vck(fck(variantes_age_fin_table = c(109, 115))))
  c1 <- cn(p)
  sous_c <- function(expr) {
    ancienne <- Sys.getlocale("LC_CTYPE"); on.exit(Sys.setlocale("LC_CTYPE", ancienne)); Sys.setlocale("LC_CTYPE", "C")
    force(expr)
  }
  x <- construire(p)
  r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(x$fiche)), tables_reference = list(tv = T_HF))
  h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"
  tous(list(valide = is.null(refus_de(valider_plan(p))), canonique = is.null(refus_de(valider_plan(c1))),
            utf8 = identical(Encoding(p$etapes$fermeture$provenance_force_terminale[2L]), "UTF-8"),
            idempotente = identical(cn(c1), c1),
            aller_retour = identical(lire_plan(ecrire_plan(c1)), c1),
            aller_retour_c = sous_c(identical(lire_plan(ecrire_plan(c1)), c1)),
            rejeu = identical(sans_execution(r$construction), sans_execution(x)),
            rapport = grepl(tablexp:::echapper_html(tablexp:::FORME_COALE_KISKER), h, fixed = TRUE)))
})

verifier("CK12 (N) unicité, par parse() : parametres_coale_kisker, forces_coale_kisker, valeurs_coale_kisker, table_finale et facteur_rente définies une seule fois dans R/, dans R/fermeture.R (graphe des modules : T37 et T67) (mutation : seconde définition de valeurs_coale_kisker() dans R/construire_table.R)", {
  defs <- character(0)
  noms <- c("parametres_coale_kisker", "forces_coale_kisker", "valeurs_coale_kisker", "table_finale", "facteur_rente")
  for (f in list.files(file.path(RACINE, "R"), pattern = "\\.R$", full.names = TRUE))
    for (x in as.list(parse(f, keep.source = FALSE, encoding = "UTF-8")))
      if (is.call(x) && identical(x[[1L]], as.name("<-")) && is.name(x[[2L]]) && as.character(x[[2L]]) %in% noms)
        defs <- c(defs, paste(as.character(x[[2L]]), basename(f)))
  identical(sort(defs), sort(paste(noms, "fermeture.R")))
})

# --- #443 : textes restitués de l'étape fixés mot pour mot (textes
# d'actuary-approfondi, (0′) de B47, § 2.1, 2.3 à 2.7 ; lecture de
# regulatory-approfondi) : littéraux de la spécification (valeur calculée à la
# main). PREFIXE_443 s'arrête avant la mention d'indépendance, appelée par
# mention_independance("intervalle") (source unique, R/brut.R).
PREFIXE_443 <- paste(
  "intervalle exact de Poisson sur O/A, au niveau déclaré : [qgamma((1 − niveau)/2, O), qgamma((1 +",
  "niveau)/2, O + 1)] / A, borne inférieure 0 si O = 0 ; exact sous O ~ Poisson(θ A) à table fixée et",
  "E^c donnée, couverture ≥ niveau (intervalle exact conservatif), asymptotique sous le modèle de",
  "survie ; qgamma, approximation numérique ;")
INTERVALLE_443 <- paste(
  "intervalle exact de Poisson sur O/A, au niveau déclaré : [qgamma((1 − niveau)/2, O), qgamma((1 +",
  "niveau)/2, O + 1)] / A, borne inférieure 0 si O = 0 ; exact sous O ~ Poisson(θ A) à table fixée et",
  "E^c donnée, couverture ≥ niveau (intervalle exact conservatif), asymptotique sous le modèle de",
  "survie ; qgamma, approximation numérique ; unités d'observation indépendantes ; sous l'unité",
  "contrat, les décès sont sur-dispersés et l'intervalle est trop étroit à attendus grands (résultat",
  "asymptotique), l'écart de couverture étant de sens non établi en général à petits attendus ; il",
  "porte sur O/A, non sur la loi de fermeture ; non calibré aux âges remplacés de la plage",
  "d'ajustement, où la loi a été ajustée sur ces mêmes observations (à travers la table construite) ;",
  "aux âges extrapolés, contrôle hors échantillon, de faible puissance ; aucun verdict")
FORME_KANNISTO_443 <- paste(
  "forme : logit μ(x) = ln b + c x, linéaire en l'âge, μ(x) = b e^{cx}/(1 + b e^{cx}) → 1 quand x → ∞,",
  "d'où ΔH_x < 1 et q_x < 1 − e⁻¹ à tout âge ; adéquation : Lignes directrices, chap. 3, II.5, p. 25/40",
  "— d'après Thatcher, Kannisto et Vaupel (1998), sur la mortalité aux âges de 80 ans et plus, modèle",
  "parmi ceux qui donnent les meilleurs ajustements, utilisable « pour prolonger les courbes de",
  "mortalité » ; Thatcher et al. (1998), chap. 2 : définition (logit μ linéaire en l'âge) vérifiée,",
  "écriture paramétrique au statut « incertain » ; limites : p. 24/40, divergence des modèles aux âges",
  "très élevés (« même avec un ajustement très similaire sur la plage 80-100 ans, on observe une",
  "divergence au-delà de 100 ans ») ; p. 22/40, modèles « largement validés pour des données de",
  "population générale », l'homogénéité de la population étudiée étant à vérifier pour des données",
  "d'assurance ; le modèle n'a pas d'âge limite (p. 24/40 : « il n'existe pas de limite maximale à la",
  "durée de vie humaine ») : q_ω = 1 tronque le modèle (convention de l'outil)")
REFERENCE_KANNISTO_443 <- paste(
  "Lignes directrices mortalité de la Commission d'agrément, version approuvée, insérée en tant que",
  "recommandation dans les règles professionnelles de l'Institut des actuaires par le Conseil",
  "d'administration du 20 juin 2006, chap. 3, II (p. 22) et II.5 (p. 24-25),",
  "https://www.institutdesactuaires.com/global/gene/link.php?doc_id=173&fg=1, consulté le 03/12/2026,",
  "SHA-256 70ba7463b840bb4fd378dd05c7dad66213239d0bb033ea126b7b0b4669d26835 ; Thatcher A. R., Kannisto",
  "V., Vaupel J. W. (1998), The Force of Mortality at Ages 80 to 120, Monographs on Population Aging 5,",
  "Odense University Press (année d'après les Lignes directrices, p. 25, non imprimée sur les pages",
  "lues), édition électronique sans pagination, https://www.demogr.mpg.de/Papers/Books/Monograph5/,",
  "consultée le 03/12/2026 (collection et éditeur : mainfraim.htm, SHA-256",
  "0711ac79b75bc4822271dca836a5a7a99af72d755ba080359ec380c8e2ab64e8) : chap. 2, « Choice of models to",
  "be compared », section « The Kannisto model » (choice.htm, SHA-256",
  "3783e8ffe6a5ae85550d06a82d57a95b262e3eed93787919e694bd49b2581655 ; formules choic1image15.gif,",
  "SHA-256 b05ab64dbdc1a8b9906b7893f4c06e8c9258d70c09f0c7b0ebf11c314865f72f, et choic1image16.gif,",
  "SHA-256 836ab8285978ecc6b0a5fb608d32f46079f6ee52fb23f6e6fdc53c53137da882 ; éq. (4),",
  "choic1image17.gif, SHA-256 0edd6cb73a7081bd3e3050ab646a7799a381e3bd88eff2bd6bf6a8e8d886b3be ; éq.",
  "(5), choic1image18.gif, SHA-256 6b286b1351012e0ac8bb362e5208dd9fb3be91ac9c8f4e665699b594d03aaff2),",
  "définition ; chap. 6, « Comparisons using pooled data », section « Methodology and data », (a) à (c)",
  "(cdata.htm, SHA-256 9df6fc6ed26f2d973551cac80b9189d8d4129aa2b5ac54686f4b7586c30a8843) : ajustement",
  "par maximum de vraisemblance binomial sur 80-98 ans (K3), non retenu")
FORME_DG_443 <- paste(
  "forme ln q = c(ω − x)², q_ω = 1, dérivée nulle en ω ; adéquation non documentée par une source lue",
  "(note II1291-15 v1.5, référence de place, § 6, p. 20/35 : « la partie complétée aux âges élevés est",
  "assez formelle et n'est pas validée »)")
REFERENCE_DG_443 <- paste(
  "note II1291-11 v1.4, « Construction et validation des références de mortalité de place », fichier",
  "II1291-11_v1.4.pdf (jeu ISFA),",
  "https://www.ressources-actuarielles.net/EXT/ISFA/fp-isfa.nsf/0/7ad72b268cdaa41dc1257b720042873e/$FILE/II1291-11_v1.4.pdf,",
  "consulté le 03/12/2026, SHA-256 57d86b3286b75105fba2602b38b43cd07f0329d68b92f019f96afd4607d25e3e, §",
  "2.5, p. 9/37 (paragraphe « Fermeture des tables ») ; référence de place, écarts documentés ;",
  "fermeture décrite d'après cette note ; note II1291-15 v1.5, « Construction d'une table de mortalité",
  "par positionnement : mode d'emploi », fichier II1291-15_v1.5.pdf (jeu ISFA),",
  "https://www.ressources-actuarielles.net/EXT/ISFA/fp-isfa.nsf/0/7ad72b268cdaa41dc1257b720042873e/$FILE/II1291-15_v1.5.pdf,",
  "consulté le 03/12/2026, SHA-256 358ad1accf63e2fb714fc90e2a28565775ab093a53f49e33191be07e656a45af, §",
  "6, p. 20/35 (« Fermeture des tables »), référence de place, citée pour l'adéquation ; Denuit et",
  "Goderniaux (2005), « Closing and projecting life tables using log-linear models », Bulletin of the",
  "Swiss Association of Actuaries (1), 29-48 : non lu, aucune forme n'est attribuée à l'article")
verifier("#443 (N) textes fixés : statut intervalle de STATUTS_FERMETURE et de K1 mot pour mot (identiques), préfixe commun aux quatre tables jusqu'à « non sur la loi de fermeture ; » avec la mention d'indépendance (nature intervalle), marqué UTF-8, sans octet traduit ; biais de K1 « calcul déterministe (approximation numérique) ; valeur relevée par constat de mesure » ; FORME_KANNISTO, REFERENCE_METHODE_KANNISTO, FORME_DENUIT_GODERNIAUX et REFERENCE_METHODE_DENUIT_GODERNIAUX mot pour mot ; début d'ECARTS_KANNISTO ; ni « constat de calcul » ni « (données de population), » (mutation : « (données de population), » rétabli dans FORME_KANNISTO ; la mutation « mention collée sans marquage UTF-8 » survit sous le harnais, qui installe sous UTF-8 : son témoin est tests/controles/locale_c.R, rapport figé de R18 à R20 sous C contre sous C.UTF-8)", {
  g <- function(t, n) t$statut[t$grandeur == n]
  tabs <- list(sf = tablexp:::STATUTS_FERMETURE, k2 = tablexp:::STATUTS_KANNISTO_K2,
               k1 = tablexp:::STATUTS_KANNISTO_K1, ck = tablexp:::STATUTS_COALE_KISKER)
  mi <- tablexp:::mention_independance("intervalle", etat_de = "tete")
  Encoding(mi) <- "UTF-8"  # chaîne non marquée (octets UTF-8 du source), comme dans le module
  pre <- paste(PREFIXE_443, mi, "; il porte sur O/A, non sur la loi de fermeture ;")
  iv <- vapply(tabs, g, "", "intervalle")
  tous(list(
    intervalle = identical(iv[["sf"]], INTERVALLE_443) && identical(iv[["k1"]], INTERVALLE_443),
    prefixes = all(startsWith(iv, pre)),
    utf8 = all(Encoding(iv) == "UTF-8") && all(validUTF8(iv)) && !any(grepl("<c3>", iv, fixed = TRUE)),
    k1_biais = grepl(paste("(calcul déterministe (approximation numérique) ; valeur relevée par constat de mesure :",
                           "−1,6e-4 en relatif pour b = e⁻¹⁰, c = 0,1, plage 80-100)"),
                     g(tabs$k1, "parametres_estimes"), fixed = TRUE),
    forme_kannisto = identical(tablexp:::FORME_KANNISTO, FORME_KANNISTO_443) &&
      !grepl("(données de population),", tablexp:::FORME_KANNISTO, fixed = TRUE) &&
      grepl("« largement validés pour des données de population générale »", tablexp:::FORME_KANNISTO, fixed = TRUE),
    reference_kannisto = identical(tablexp:::REFERENCE_METHODE_KANNISTO, REFERENCE_KANNISTO_443),
    ecarts_kannisto = startsWith(tablexp:::ECARTS_KANNISTO, paste(
      "K3 (maximum de vraisemblance binomial de Thatcher, Kannisto et Vaupel (1998), 80-98 ans) non retenu (E2.12,",
      "M80) ; K2 : vraisemblance de Poisson sur l'exposition centrale")),
    forme_dg = identical(tablexp:::FORME_DENUIT_GODERNIAUX, FORME_DG_443),
    reference_dg = identical(tablexp:::REFERENCE_METHODE_DENUIT_GODERNIAUX, REFERENCE_DG_443),
    constat = !any(grepl("constat de calcul", unlist(lapply(tabs, `[[`, "statut")), fixed = TRUE))))
})

# Réserve d'indépendance des intervalles de K2 (#452 ; spécification
# d'actuary-approfondi, commentaire 7405983167, « Tests » ; avis de forme
# F452) : MENTION_INTERVALLE_FERMETURE écrite en entier sur les deux lignes,
# plus de réserve de surdispersion par l'hétérogénéité.
verifier("#452 (N) statuts de K2 : intervalles_parametres et intervalle_force_cellule portent MENTION_INTERVALLE_FERMETURE exactement une fois, aux places de la spécification (fin de statut ; avant « ; aux âges de la plage d'ajustement seulement ») ; STATUTS_KANNISTO_K2 ne contient plus ni « hétérogénéité » ni « surdispersion » ; « unités d'observation indépendantes » sur trois lignes de K2 exactement (intervalles_parametres, intervalle_force_cellule, intervalle) ; parametres_estimes sans mention", {
  k2 <- tablexp:::STATUTS_KANNISTO_K2; st <- enc2utf8(k2$statut)
  g <- function(n) st[k2$grandeur == n]
  m <- enc2utf8(tablexp:::MENTION_INTERVALLE_FERMETURE)
  n_m <- function(x) lengths(regmatches(x, gregexpr(m, x, fixed = TRUE)))
  ip <- g("intervalles_parametres"); ifc <- g("intervalle_force_cellule")
  tous(list(
    une_fois = identical(n_m(ip), 1L) && identical(n_m(ifc), 1L),
    places = endsWith(ip, paste("(l'erreur de mod\u00e8le n'est pas couverte) ;", m)) &&
      endsWith(ifc, paste("conditionnel \u00e0 la forme de Kannisto ;", m,
                          "; aux \u00e2ges de la plage d'ajustement seulement")),
    sans_heterogeneite = !any(grepl("h\u00e9t\u00e9rog\u00e9n\u00e9it\u00e9", st, fixed = TRUE)) &&
      !any(grepl("surdispersion", st, fixed = TRUE)),
    trois_lignes = identical(k2$grandeur[grepl("unit\u00e9s d'observation ind\u00e9pendantes", st, fixed = TRUE)],
                             c("intervalles_parametres", "intervalle_force_cellule", "intervalle")),
    parametres_estimes = identical(n_m(g("parametres_estimes")), 0L)))
})

# Contre-vérification de la fermeture de Denuit-Goderniaux par une implémentation
# tierce indépendante (#5, part de l'issue parapluie ; spécification d'actuary-approfondi
# de #430, commentaire 7324853735, § 4 ; avis préalable à (E1) de B50,
# commentaire 7439215498, § 4 et 5 ; M731). Source : ELT 1.7, fonction
# .CompletionDG2005 de ELT/R/S07.R (source hors dépôt, sans Java), exécutée hors
# CI par tests/contre_verification/denuit_goderniaux_elt.R (ADR 0002, troisième
# annotation du 16/10/2026) sur le jeu jeu_denuit_goderniaux.csv ; relevé
# valeurs_denuit_goderniaux_elt.csv, lu ici à l'exécution (précédent de
# test_lissage_quadratique.R, section I, et de test_brut_kaplan_meier.R). Statut :
# contre-vérification (ELT recalcule c en deux temps, quadratique avec constante puis
# régression sans constante ; égalité exacte en arithmétique exacte à au moins
# trois âges dans la plage, avis § 4) ; tolérance de MESURE, non borne garantie :
# écart relatif <= 1e-12, contre des écarts mesurés au relevé <= 5,6e-16 sur c et
# <= 9,9e-16 sur les valeurs (marge d'environ 10^3 ; le conditionnement du design
# d'ELT, jusqu'à 3,3e6, est la cause attendue d'un dépassement). Exact :
# OptAge = x* et q(omega) = 1. Non comparés : QxtFinal, R² (écarts 8 et 9 de l'avis).
# Un écart > 1e-12 n'est pas à absorber en élargissant la tolérance (question à actuary).

DOSSIER_CV <- file.path(RACINE, "tests", "contre_verification")
FICHIER_DG_ELT <- file.path(DOSSIER_CV, "valeurs_denuit_goderniaux_elt.csv")
# Paramètres de l'en-tête du relevé (x*, x_max, x_r) ; omega = 130 (imposé par ELT).
SHA_ELT_DG <- "# SHA-256 de l'archive ELT_1.7.tar.gz : 0c3127a9cac3c4ee6b79a52ec726db5b6667c8ffd734471fdf3af5f96d66f7d9"
PARAM_DG_ELT <- list(A_R15_F = c(xs = 82L, xmax = 90L, xr = 88L, omega = 130L),
                     B_R16_H = c(xs = 70L, xmax = 90L, xr = 91L, omega = 130L),
                     etalonnage = c(xs = 70L, xmax = 90L, xr = 80L, omega = 130L))
controle_dg_elt <- function(j) {
  if (!file.exists(FICHIER_DG_ELT)) return("relevé absent (à produire par denuit_goderniaux_elt.R)")
  p <- PARAM_DG_ELT[[j]]
  l <- readLines(FICHIER_DG_ELT, warn = FALSE, encoding = "UTF-8")
  val <- utils::read.csv(text = l[!startsWith(l, "#")], colClasses = "character", stringsAsFactors = FALSE)
  jeu <- utils::read.csv(file.path(DOSSIER_CV, "jeu_denuit_goderniaux.csv"), comment.char = "#",
                         colClasses = c("character", "integer", "character"))
  jeu <- jeu[jeu$jeu == j, , drop = FALSE]; v <- val[val$jeu == j, , drop = FALSE]
  g <- function(n) v[v$grandeur == n, , drop = FALSE]
  qf <- g("q_ferme"); age_f <- as.integer(qf$age); val_f <- as.numeric(qf$valeur)
  rel <- function(a, b) abs(a - b) / abs(b)
  m <- dg(jeu$age, as.numeric(jeu$qx), p[["xs"]], p[["xmax"]], p[["omega"]])
  ages <- p[["xr"]]:(p[["omega"]] - 1L)
  fermees <- tablexp:::valeurs_denuit_goderniaux(m$c, ages, p[["omega"]])
  entete <- sprintf("# parametres %s : x* = %d, x_max = %d, x_r = %d, omega = %d", j,
                    p[["xs"]], p[["xmax"]], p[["xr"]], p[["omega"]])
  ok <- function(cond, msg) if (isTRUE(cond)) TRUE else msg
  tous(list(
    provenance = ok(SHA_ELT_DG %in% l && any(startsWith(l, "# R : R version ")),
                    "en-tête du relevé : SHA-256 de l'archive ELT_1.7.tar.gz ou version de R absents"),
    entete = ok(entete %in% l, "paramètres de l'en-tête du relevé différents de ceux du test"),
    jeu = ok(identical(jeu$age, 20:90), "jeu : âges 20 à 90 contigus attendus"),
    ages_releve = ok(identical(age_f, p[["xr"]]:p[["omega"]]), "relevé : q_ferme de x_r à omega attendu"),
    opt_age = ok(identical(as.numeric(g("opt_age")$valeur), as.numeric(p[["xs"]])), "OptAge différent de x*"),
    c = {
      e <- rel(m$c, as.numeric(g("opt_ct")$valeur))
      ok(length(e) == 1L && e <= 1e-12, sprintf("écart relatif %.6g", e))
    },
    valeurs = {
      e <- max(rel(fermees, val_f[age_f < p[["omega"]]]))
      ok(length(fermees) == sum(age_f < p[["omega"]]) && e <= 1e-12, sprintf("écart relatif max %.6g", e))
    },
    q_omega = ok(identical(val_f[age_f == p[["omega"]]], 1), "q(omega) d'ELT différent de 1")))
}
verifier("T83 (N) contre-vérification par ELT 1.7 (implémentation indépendante, source hors dépôt, sans Java ; relevé hors CI ; #5, commentaire 7439215498), table lissée F de R15 (x* 82, x_max 90, x_r 88, omega 130) : c contre OptCt et valeurs fermées de x_r à 129 contre CompletionMat à 1e-12 en relatif (tolérance de mesure, non borne garantie ; écarts mesurés < 1e-15), OptAge = x*, q(130) = 1 exactement (mutation : plage d'ajustement décalée d'un âge, age >= age_min + 1)",
         controle_dg_elt("A_R15_F"))
verifier("T84 (N) contre-vérification par ELT 1.7 (idem T83), table lissée H de R16 (Whittaker-Henderson Poisson ; x* 70, x_max 90, x_r 91 = x_max + 1, aucun âge estimé remplacé, omega 130) : mêmes comparaisons et mêmes tolérances que T83 (mutation : plage d'ajustement décalée d'un âge, age >= age_min + 1)",
         controle_dg_elt("B_R16_H"))
verifier("T85 (N) contre-vérification par ELT 1.7 (idem T83), étalonnage sur loi connue q_x = exp(-1e-3 (130 - x)^2) (x* 70, x_max 90, x_r 80, omega 130) : mêmes comparaisons et mêmes tolérances que T83 (mutation : constante ajoutée à ln q dans l'ajustement, log(qx[p]) + 1e-9 ; la mutation de plage est sans effet sur une loi exacte)",
         controle_dg_elt("etalonnage"))

# Fermeture sous une transition du contrat (#403, avis de forme F403 (f) ;
# décision du mainteneur M697, D-B (a)) : refus de plan
# fermeture_transition_contrat (#461 ; spécification d'actuary-approfondi,
# commentaire 7438993795 de #461, § 6, tests T1 à T6 ; avis de forme F461 ;
# ADR 0020, annotation du 05/12/2026 ; E2.27, (3)). L'échec attendu {#461}
# posé par #403 devient le test ordinaire T1 (sous Denuit-Goderniaux, avec
# les trois autres méthodes).
RACHAT <- list(depart = "en_cours", arrivee = "rachat")
sous <- function(p, transition) { p$transition <- transition; p }
PLANS_461 <- list(denuit_goderniaux = FERM, kannisto_k2 = FK2, kannisto_k1 = FK1, coale_kisker = FCK)
# Texte final visé par actuary-approfondi (reprise de #461), mot pour mot.
MESSAGE_461 <- paste("Fermeture sous la transition « en_cours » -> « rachat », dont l'état de départ est porté par",
                     "« contrat » : refusée. Les méthodes de fermeture sont des lois de mortalité aux grands âges, et",
                     "q_ω = 1 ferait sortir à ω, par cette transition, toutes les unités encore dans l'état",
                     "« en_cours » ; l'étape fermeture n'est admise que sous une transition dont l'état de départ est",
                     "porté par la tête (E2.27, (3)).")
refus_461 <- function(r) {
  k <- controle(r, "fermeture_transition_contrat", module = "construire_table")
  if (!isTRUE(k)) return(k)
  if (!identical(conditionMessage(r), MESSAGE_461)) return(sprintf("message « %s »", conditionMessage(r)))
  if (!identical(r$details, list(etape = "fermeture", transition = RACHAT, etat_de = "contrat")))
    return(sprintf("details : %s", paste(deparse(r$details), collapse = " ")))
  TRUE
}
verifier("#461 T1 (N) fermeture sous en_cours -> rachat (#403 F403 (f), ancien échec attendu {#461}), sous chacune des quatre méthodes (FERM, FK2, FK1, FCK) : valider_plan() et construire_table() refusent, module construire_table, motif fermeture_transition_contrat, details list(etape = « fermeture », transition, etat_de = « contrat »), message identique au texte final visé par actuary-approfondi (MESSAGE_461 ; valeurs calculées à la main ; mutation : refus supprimé)", {
  tous(unlist(lapply(names(PLANS_461), function(m) {
    p <- sous(plan_f(fermeture = PLANS_461[[m]]), RACHAT)
    setNames(list(refus_461(refus_de(valider_plan(p))), refus_461(refus_de(construire(p)))),
             paste0(m, c("_valider", "_construire")))
  }), recursive = FALSE))
})
verifier("#461 T2 (N) les mêmes quatre plans sous vivant -> deces : valider_plan() ne refuse pas ; construction acceptée (Denuit-Goderniaux et K1 : constructions X et XK1 du fichier, aux mêmes plans, réutilisées ; K2 et Coale-Kisker : construites ici) (mutations : condition inversée, refus inconditionnel)", {
  faites <- list(denuit_goderniaux = X, kannisto_k1 = XK1)
  tous(unlist(lapply(names(PLANS_461), function(m) {
    p <- plan_f(fermeture = PLANS_461[[m]])
    rv_ <- refus_de(valider_plan(p))
    rc <- if (m %in% names(faites)) {
      if (identical(ecrire_plan(faites[[m]]$fiche$plan), ecrire_plan(p)) && !is.null(faites[[m]]$etapes$fermeture)) NULL else
        list(motif = "construction du fichier différente du plan ou sans étape fermeture")
    } else refus_de(construire(p))
    setNames(list(if (is.null(rv_)) TRUE else sprintf("valider_plan : motif %s", rv_$motif),
                  if (is.null(rc)) TRUE else sprintf("construire : motif %s", rc$motif)),
             paste0(m, c("_valider", "_construire")))
  }), recursive = FALSE))
})
verifier("#461 T3 (N) place après le contrôle de la transition : transition hors catalogue (valide -> invalide) ou mal formée (depart = 1) avec l'étape fermeture -> donnees/transition_inconnue, non fermeture_transition_contrat (mutation : refus placé avant le contrôle de la transition)", {
  ti <- function(tr) { r <- refus_de(valider_plan(sous(plan_f(), tr))); controle(r, "transition_inconnue", module = "donnees") }
  tous(list(hors_catalogue = ti(list(depart = "valide", arrivee = "invalide")),
            mal_formee = ti(list(depart = 1, arrivee = "deces"))))
})
verifier("#461 T4 (N) ordre des refus : sous en_cours -> rachat avec fe(niveau = 2) -> fermeture_transition_contrat (pas niveau_fermeture_invalide) ; sous en_cours -> rachat sans étape productrice -> fermeture_sans_table_construite (mutation : refus après les paramètres de l'étape)", {
  tous(list(avant_parametres = refus_461(refus_de(valider_plan(sous(plan_f(fermeture = fe(niveau = 2)), RACHAT)))),
            apres_structure = controle(refus_de(valider_plan(sous(plan_f(pos = NULL), RACHAT))),
                                       "fermeture_sans_table_construite", module = "construire_table")))
})
verifier("#461 T5 (N) localité et forme positive : critère lu dans TRANSITIONS$etat_de (liaison remplacée dans l'espace de noms le temps de trois appels, puis restaurée) ; etat_de de vivant -> deces passé à « contrat » : plan décès refusé (etat_de « contrat » dans details) ; etat_de de en_cours -> rachat passé à « tete » : plan rachat admis ; etat_de de vivant -> deces passé à un porteur futur « porteur_futur » : plan décès refusé, porteur dans details et cité dans le message ; catalogue d'origine rendu à l'identique (mutations : critère écrit sur un nom de transition ou d'état ; forme négative identical(porteur, « contrat »))", {
  ns <- asNamespace("tablexp"); nom <- "TRANSITIONS"
  ancienne <- get(nom, envir = ns)
  avec <- function(etat_de, expr) {
    t_ <- ancienne; t_$etat_de <- etat_de
    unlockBinding(nom, ns); assign(nom, t_, envir = ns)
    tryCatch(expr, finally = { assign(nom, ancienne, envir = ns); lockBinding(nom, ns) })
  }
  rd <- avec(c("contrat", "contrat"), refus_de(valider_plan(plan_f())))
  rr <- avec(c("tete", "tete"), refus_de(valider_plan(sous(plan_f(), RACHAT))))
  rf <- avec(c("porteur_futur", "contrat"), refus_de(valider_plan(plan_f())))
  tous(list(restaure = identical(get(nom, envir = ns), ancienne) && bindingIsLocked(nom, ns) &&
              identical(ancienne$etat_de, c("tete", "contrat")),
            deces_refuse = isTRUE(controle(rd, "fermeture_transition_contrat", module = "construire_table",
                                           fragment = c("« vivant »", "« deces »", "porté par « contrat »"))) &&
              identical(rd$details$etat_de, "contrat"),
            rachat_admis = if (is.null(rr)) TRUE else sprintf("motif %s", rr$motif),
            porteur_futur = isTRUE(controle(rf, "fermeture_transition_contrat", module = "construire_table",
                                            fragment = c("porté par « porteur_futur »", "dans l'état « vivant »"))) &&
              identical(rf$details$etat_de, "porteur_futur")))
})
verifier("#461 T6 (N) sentinelle du catalogue : toute transition dont l'état de départ est porté par la tête arrive au décès (réserve du § 8 de la spécification ; valeur calculée à la main ; mutation : transition de la tête autre que le décès ajoutée à TRANSITIONS)", {
  tr <- tablexp:::TRANSITIONS
  if (any(tr$etat_de == "tete") && all(tr$arrivee[tr$etat_de == "tete"] == "deces")) TRUE else
    "une transition de la tête autre que le décès rouvre le domaine de la fermeture (E2.27, (3))"
})

# --- #641 : attribut étranger sur les vecteurs de la plage d'ajustement -----------

verifier("#641 (N) attribut étranger posé tour à tour sur chaque paramètre d'étape de chaque plan de plans_reference() : valider_plan() refuse tous les essais, sur des plans admis sans lui, les quatre champs de la plage d'ajustement essayés (mutation : contrôle de forme de la plage retiré de controler_segments_fermeture())", {
  essais <- character(0); admis <- character(0); invalides <- character(0)
  for (id in names(REF$plans_reference())) {
    p <- REF$plans_reference()[[id]]$plan
    if (!is.null(refus_de(valider_plan(p)))) invalides <- c(invalides, id)
    for (e in names(p$etapes)) for (q in names(p$etapes[[e]])) {
      p2 <- p
      attr(p2$etapes[[e]][[q]], "etranger") <- "x"
      essais <- c(essais, q)
      if (is.null(refus_de(valider_plan(p2)))) admis <- c(admis, paste(id, e, q))
    }
  }
  tous(list(plans_admis = if (length(invalides)) paste(invalides, collapse = ", ") else TRUE,
            champs_essayes = all(c("age_min_ajustement", "age_max_ajustement", "variante_age_min_ajustement",
                                   "variante_age_max_ajustement") %in% essais),
            aucun_admis = if (length(admis)) paste(admis, collapse = ", ") else TRUE))
})
# Fermeture du jeu avec une variante de méthode, pour les quatre champs.
FV641 <- fe(variante_methode = "denuit_goderniaux", variante_age_raccordement = c(86, 88),
            variante_age_fin_table = c(110, 115), variante_age_min_ajustement = c(80, 82),
            variante_age_max_ajustement = c(90, 90))
XV641 <- construire(plan_f(fermeture = FV641))
refus_641 <- function(r, champ) {
  variante <- startsWith(champ, "variante_")
  k <- controle(r, "plage_ajustement_invalide",
                fragment = c(paste0("Fermeture (", tablexp:::LIBELLES_METHODE_FERMETURE[["denuit_goderniaux"]], ")",
                                    if (variante) ", variante de méthode", " :"),
                             paste0("« ", champ, " »"), "sans attribut"))
  if (!isTRUE(k)) return(k)
  attendu <- c(list(parametre = champ), if (variante) list(objet = "variante"))
  if (identical(r$details, attendu)) TRUE else sprintf("details : %s", paste(deparse(r$details), collapse = " "))
}
for (champ in c("age_min_ajustement", "age_max_ajustement", "variante_age_min_ajustement",
                "variante_age_max_ajustement")) {
  verifier(sprintf("#641 (N) %s à attribut étranger : valider_plan(), construire_table() et rejouer_fiche() refusent, plage_ajustement_invalide, paramètre cité (mutation : contrôle de forme de ce champ retiré)", champ), {
    p <- plan_f(fermeture = FV641)
    attr(p$etapes$fermeture[[champ]], "etranger") <- "x"
    fiche <- XV641$fiche
    attr(fiche$plan$etapes$fermeture[[champ]], "etranger") <- "x"
    tous(list(valider = refus_641(refus_de(valider_plan(p)), champ),
              construire = refus_641(refus_de(construire(p)), champ),
              rejouer = refus_641(refus_de(rejouer_fiche(JEU, fiche, tables_reference = list(tv = T_HF))), champ)))
  })
  verifier(sprintf("#641 (N) %s à attribut dim ou class, retiré par l'indexation -> même refus (mutation : attribut dim ou class toléré)", champ), {
    v <- FV641[[champ]]
    r <- function(w) { f <- FV641; f[[champ]] <- w; refus_641(refus_de(valider_plan(plan_f(fermeture = f))), champ) }
    tous(list(dim = r(array(v, length(v))), matrice = r(matrix(v)), classe = r(structure(v, class = "etrangere"))))
  })
}
verifier("#641 (N) sous Kannisto K1, le refus de forme porte le libellé de la méthode (mutation : libellé de Denuit-Goderniaux écrit en dur)", {
  f <- FK1
  attr(f$age_min_ajustement, "etranger") <- "x"
  controle(refus_de(valider_plan(plan_f(fermeture = f))), "plage_ajustement_invalide",
           fragment = "Fermeture (Kannisto K1) : le(s) paramètre(s) « age_min_ajustement »")
})
verifier("#641 (N) deux champs d'une même plage en défaut : cités ensemble (mutation : seul le premier cité)", {
  f <- FERM
  attr(f$age_min_ajustement, "etranger") <- "x"; attr(f$age_max_ajustement, "etranger") <- "x"
  r <- refus_de(valider_plan(plan_f(fermeture = f)))
  tous(list(refus = controle(r, "plage_ajustement_invalide"),
            cites = identical(r$details$parametre, c("age_min_ajustement", "age_max_ajustement"))))
})
verifier("#641 (N) refus antérieurs des quatre champs inchangés en présence d'un attribut : plage hors bornes et raccordement avant la plage gardent le refus par segment, son texte et ses details (mutation : contrôle de forme placé avant la boucle des segments)", {
  avec <- function(v) { attr(v, "etranger") <- "x"; v }
  par_segment <- function(f, motif, segment, fragment) {
    r <- refus_de(valider_plan(plan_f(fermeture = f)))
    k <- controle(r, motif, fragment = fragment)
    if (!isTRUE(k)) return(k)
    if (identical(r$details$segment, segment) && is.null(r$details$parametre)) TRUE else
      sprintf("details : %s", paste(deparse(r$details), collapse = " "))
  }
  vf <- function(...) modifier(FV641, ...)
  tous(list(
    bornes = par_segment(fe(age_min_ajustement = avec(c(90, 82))), "plage_ajustement_invalide", 1L, "[90, 90] doit vérifier"),
    bornes_max_2 = par_segment(fe(age_max_ajustement = avec(c(90, 91))), "plage_ajustement_invalide", 2L, "[82, 91] doit vérifier"),
    avant_plage = par_segment(fe(age_raccordement = c(79, 88), age_min_ajustement = avec(c(80, 82))),
                              "raccordement_avant_ajustement", 1L, "précède la plage d'ajustement"),
    variante = par_segment(vf(variante_age_min_ajustement = avec(c(90, 82))), "plage_ajustement_invalide", 1L,
                           c("variante de méthode", "[90, 90] doit vérifier"))))
})

# --- #647 : refus de forme des âges de la plage d'ajustement, distinct de celui des bornes

# Classes de test (enregistrées dans la table S3, noms propres à #647) : `[`
# qui lève, qui rend 0, 2 éléments ou un environnement classé, ou dont l'élément a une
# méthode length qui lève.
.S3method("[", "crochet_leve_647", function(x, ...) stop("méthode [ de test"))
.S3method("[", "crochet_vide_647", function(x, ...) numeric(0))
.S3method("[", "crochet_deux_647", function(x, ...) c(80, 82))
.S3method("[", "crochet_env_647", function(x, ...) structure(new.env(), class = "objet_647"))
.S3method("[", "element_647", function(x, i) structure(.subset(x, i), class = "element_647"))
.S3method("length", "element_647", function(x) { n <- length(unclass(x)); if (n == 1L) stop("méthode length de test"); n })
CHAMPS_647 <- c("age_min_ajustement", "age_max_ajustement", "variante_age_min_ajustement", "variante_age_max_ajustement")
# Refus de forme d'un segment : texte et details ; le texte des bornes est exclu.
forme_647 <- function(r, champs, segment = 1L, lieu = "segment sexe = « H »", valeurs = NULL) {
  variante <- startsWith(champs[1L], "variante_")
  k <- controle(r, "plage_ajustement_invalide",
                fragment = c(paste0("Fermeture (", tablexp:::LIBELLES_METHODE_FERMETURE[["denuit_goderniaux"]], ")",
                                    if (variante) ", variante de méthode", ", ", lieu, " :"),
                             paste0("le(s) paramètre(s) ", paste0("« ", champs, " »", collapse = ", "), " de la plage"),
                             "doit(vent) être un vecteur double de valeurs entières finies, sans attribut", valeurs))
  if (!isTRUE(k)) return(k)
  if (grepl("doit vérifier", conditionMessage(r), fixed = TRUE)) return(sprintf("texte des bornes : %s", conditionMessage(r)))
  if (!identical(r$details$parametre, champs) || !identical(r$details$segment, segment) ||
      !identical(r$details$objet, if (variante) "variante")) return(sprintf("details : %s", paste(deparse(r$details), collapse = " ")))
  TRUE
}
# Les trois chemins, sur la valeur posée dans un champ de FV641.
chemins_647 <- function(champ, v, ...) {
  p <- plan_f(fermeture = FV641)
  p$etapes$fermeture[[champ]] <- v
  fiche <- XV641$fiche
  fiche$plan$etapes$fermeture[[champ]] <- v
  essai <- function(expr) tryCatch(forme_647(refus_de(expr), champ, ...),
                                   error = function(e) paste("erreur brute :", conditionMessage(e)))
  tous(list(valider = essai(valider_plan(p)), construire = essai(construire(p)),
            rejouer = essai(rejouer_fiche(JEU, fiche, tables_reference = list(tv = T_HF)))))
}
for (champ in CHAMPS_647) {
  verifier(sprintf("#647 (N) %s nommé, Date ou noquote : valider_plan(), construire_table() et rejouer_fiche() refusent la forme, paramètre et segment cités, valeurs écrites (mutations : forme et bornes sous un seul texte ; terme de ce champ retiré de en_defaut)", champ), {
    v <- FV641[[champ]]
    valeurs <- sprintf("de la plage d'ajustement [%g, %g]", FV641[[sub("max", "min", champ)]][1L],
                       FV641[[sub("min", "max", champ)]][1L])
    tous(list(nomme = chemins_647(champ, c(a = v[1L], b = v[2L]), valeurs = valeurs),
              date = chemins_647(champ, structure(v, class = "Date"), valeurs = valeurs),
              noquote = chemins_647(champ, noquote(v), valeurs = valeurs)))
  })
  verifier(sprintf("#647 (N) %s d'une classe dont la méthode `[` lève : refus de forme nommé par les trois chemins, non une erreur brute (mutation : indexation sans tryCatch())", champ),
           chemins_647(champ, structure(FV641[[champ]], class = "crochet_leve_647")))
}
verifier("#647 (N) méthode `[` qui rend 0 ou 2 éléments : refus de forme (mutation : longueur de l'élément non contrôlée)", {
  r <- function(cl) chemins_647("age_min_ajustement", structure(c(80, 82), class = cl))
  tous(list(vide = r("crochet_vide_647"), deux = r("crochet_deux_647")))
})
verifier("#647 (N) élément non lu (méthode `[` qui lève) ou de longueur 0 ou 2 : « (valeur illisible) », non « (valeur non double) » (mutation : mention de longueur confondue avec celle du type)", {
  r <- function(champ, cl) {
    f <- fe()
    class(f[[champ]]) <- cl
    refus_de(valider_plan(plan_f(fermeture = f)))
  }
  e <- function(cl) forme_647(r("age_min_ajustement", cl), "age_min_ajustement",
                              valeurs = "[(valeur illisible), 90]")
  tous(list(leve = e("crochet_leve_647"), vide = e("crochet_vide_647"), deux = e("crochet_deux_647"),
            max = forme_647(r("age_max_ajustement", "crochet_leve_647"), "age_max_ajustement",
                            valeurs = "[80, (valeur illisible)]")))
})
verifier("#647 (N) méthode `[` qui rend un environnement classé, pour x* puis x_max : refus de forme « (valeur illisible) », l'élément qui n'est pas un vecteur n'est pas passé à unclass() (mutation : unclass() sans la condition is.atomic() || is.list())", {
  tous(list(min = chemins_647("age_min_ajustement", structure(c(80, 82), class = "crochet_env_647"),
                              valeurs = "[(valeur illisible), 90]"),
            max = chemins_647("age_max_ajustement", structure(c(90, 90), class = "crochet_env_647"),
                              valeurs = "[80, (valeur illisible)]")))
})
verifier("#647 (N) élément dont la méthode length lève : refus de forme, valeur écrite sans appeler les méthodes de sa classe (mutation : unclass() retiré)", {
  tous(list(min = chemins_647("age_min_ajustement", structure(c(80, 82), class = "element_647"), valeurs = "[80, 90]"),
            max = chemins_647("age_max_ajustement", structure(c(90, 90), class = "element_647"), valeurs = "[80, 90]")))
})
verifier("#647 (N) valeur non indexable sans segmentation (fonction, symbole, environnement) : refus de forme par valider_plan(), construire_table() et rejouer_fiche(), non une erreur brute (mutation : indexation sans tryCatch())", {
  r <- function(v) {
    f <- modifier(FERM, cle_sexe = character(0), age_raccordement = 86, age_fin_table = 110,
                  provenance_age_fin_table = "choix", age_max_ajustement = 90)
    f["age_min_ajustement"] <- list(v)
    p <- plan_f(fermeture = f, segmentation = character(0))
    fiche <- XV641$fiche
    fiche$plan <- p
    essai <- function(expr) tryCatch(forme_647(refus_de(expr), "age_min_ajustement", lieu = "segment unique (sans segmentation)",
                                               valeurs = "[(valeur illisible), 90]"),
                                     error = function(e) paste("erreur brute :", conditionMessage(e)))
    tous(list(valider = essai(valider_plan(p)), construire = essai(construire(p)),
              rejouer = essai(rejouer_fiche(JEU, fiche, tables_reference = list(tv = T_HF)))))
  }
  e <- new.env(); assign("a", 1, e)
  tous(list(fonction = r(sum), symbole = r(quote(z)), environnement = r(e)))
})
verifier("#647 (N) deux champs en défaut au même segment : cités ensemble ; défaut au second segment seul : segment « F » cité (mutation : seul le premier paramètre cité)", {
  r <- function(...) refus_de(valider_plan(plan_f(fermeture = fe(...))))
  tous(list(deux = forme_647(r(age_min_ajustement = c(80L, 82L), age_max_ajustement = c(90L, 90L)),
                             c("age_min_ajustement", "age_max_ajustement")),
            second = forme_647(r(age_max_ajustement = c(90, 89.5)), "age_max_ajustement", 2L, "segment sexe = « F »",
                               "[82, 89.5]")))
})
verifier("#647 (N) refus de forme d'un segment sur des integer : élément unique non double (integer, liste) écrit « (valeur non double) », details complets (mutations : age_min_ajustement, age_max_ajustement ou plage_table_construite retiré des details ; élément integer écrit « (valeur illisible) » ; condition is.list() retirée)", {
  r <- refus_de(valider_plan(plan_f(fermeture = fe(age_min_ajustement = c(80L, 82L)))))
  liste <- refus_de(valider_plan(plan_f(fermeture = fe(age_min_ajustement = list(80, 82)))))
  tous(list(texte = forme_647(r, "age_min_ajustement", valeurs = "[(valeur non double), 90]"),
            liste = forme_647(liste, "age_min_ajustement", valeurs = "[(valeur non double), 90]"),
            details = identical(r$details, list(parametre = "age_min_ajustement", segment = 1L, age_min_ajustement = 80L,
                                                age_max_ajustement = 90, plage_table_construite = c(40, 90)))))
})
verifier("#647 (N) rang des refus : x_r = omega, x_r hors plage et omega dans la plage au premier segment précèdent la forme du même segment ; bornes du premier segment avant la forme du second (mutations : forme contrôlée avant omega > x_r ou avant x_r dans la plage ; forme de tous les segments contrôlée avant la boucle)", {
  r <- function(...) refus_de(valider_plan(plan_f(fermeture = fe(...))))
  bornes <- r(age_min_ajustement = c(90, 82.5))
  tous(list(omega = controle(r(age_min_ajustement = c(80.5, 82), age_fin_table = c(86, 115)),
                             "age_fin_table_inferieur_raccordement"),
            raccordement = controle(r(age_min_ajustement = c(80.5, 82), age_raccordement = c(39, 88)),
                                    "raccordement_hors_plage"),
            fin = controle(r(age_min_ajustement = c(80.5, 82), age_fin_table = c(90, 115)), "age_fin_table_dans_plage"),
            bornes = controle(bornes, "plage_ajustement_invalide", fragment = "[90, 90] doit vérifier"),
            segment = identical(bornes$details$segment, 1L) && is.null(bornes$details$parametre)))
})
verifier("#647 (N) forme contrôlée avant les bornes : valeur nommée et hors bornes -> refus de forme ; mêmes valeurs nues -> refus des bornes, texte et details inchangés (mutation : bornes contrôlées avant la forme)", {
  r <- function(v) refus_de(valider_plan(plan_f(fermeture = fe(age_min_ajustement = v))))
  nu <- r(c(90, 82))
  tous(list(nomme = forme_647(r(c(a = 90, b = 82)), "age_min_ajustement", valeurs = "[90, 90]"),
            bornes = identical(conditionMessage(nu), paste("Fermeture (Denuit-Goderniaux), segment sexe = « H » : la plage d'ajustement [90, 90] doit vérifier",
                                                          "40 <= x* < x_max <= 90 (au moins deux âges, dans la plage de la table construite).")),
            details = identical(names(nu$details), c("segment", "age_min_ajustement", "age_max_ajustement", "plage_table_construite"))))
})
verifier("#647 (N) x* sous le premier âge de la table construite -> refus des bornes (mutation : borne inférieure min(plage) <= x* retirée)",
         controle(rv(fermeture = fe(age_min_ajustement = c(39, 82))), "plage_ajustement_invalide",
                  fragment = "[39, 90] doit vérifier 40 <= x*"))
verifier("#647 (N) contrôle de fin (attribut étranger) : texte de #641 et details inchangés, sans segment ni plage écrite ; refus d'un segment : texte entier (mutation : garde is.null(i) de la plage écrite retirée)", {
  texte <- function(lieu, plage) paste0("Fermeture (Denuit-Goderniaux)", lieu, " : le(s) paramètre(s) « age_min_ajustement » de la plage d'ajustement",
                                        plage, " doit(vent) être un vecteur double de valeurs entières finies, sans attribut (un integer est refusé).")
  r <- function(v) refus_de(valider_plan(plan_f(fermeture = fe(age_min_ajustement = v))))
  fin <- r(structure(c(80, 82), etranger = "x"))
  seg <- r(c(a = 80, b = 82))
  tous(list(fin = identical(conditionMessage(fin), texte("", "")),
            details = identical(fin$details, list(parametre = "age_min_ajustement")),
            segment = identical(conditionMessage(seg), texte(", segment sexe = « H »", " [80, 90]"))))
})
