# -----------------------------------------------------------------------------
#  tests/unitaires/test_comparaison.R : étape `comparaison` du module
#  validation (E2.17 ; issue #524 ; ADR 0023, points 1 à 15 et annotation du
#  10/12/2026, points 5.5 à 5.7, (a) à (c) ; avis d'actuary-approfondi du
#  10/12/2026, points 1 à 6 ; lecture de regulatory-approfondi du 10/12/2026
#  sur la mention de sexe), argument duree de facteur_rente() (point 6.3),
#  décalages d'âge appliqués par qx_decales() (module donnees, point 7),
#  champ fiche$decalages_age et contrôle 7 ter du rejeu (points 4.2 et 4.4)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : états de l'ordre, fenêtres, marques R1,
#    motifs, mentions, catalogue ;
#  - identité exacte (identical()) : bits de facteur_rente() sous duree =
#    NULL contre le texte de la fonction avant #524 (FA_AVANT, recopié de
#    R/fermeture.R à 9b50ba0, témoin figé), q tronqués, R1 contre q = 1
#    ajouté, rejeu, aller-retour ;
#  - recoupement par somme directe (cumprod(), arithmétique différente de
#    celle du moteur) : écart relatif <= 1e-13 ;
#  - contre-vérification hors CI : relevé figé
#    tests/contre_verification/valeurs_comparaison_lifecontingencies.csv
#    (lifecontingencies 1.6.0, R 4.3.3 ; ADR 0002, cinquième annotation),
#    écart relatif <= 1e-12.
#  Témoins T1 à T12 : numérotation de ce fichier, sur les points de l'ADR
#  0023, point 12 (la liste T1 à T12 de la spécification d'actuary n'est pas
#  versée au dépôt ; question au compte rendu de #524).
#  Jeux : agrégats écrits à la main (loi de Gompertz-Makeham, comme
#  test_facteur_rente.R), tables de comparaison écrites à la main (importées)
#  et tables embarquées ; aucune étape aléatoire, aucune graine.
# -----------------------------------------------------------------------------

D_ <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
controle <- function(r, motif, module = "validation", fragment = NULL) {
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
CC <- tablexp:::calculer_comparaison
DEC_TH <- "Décalages d'âge TH 00-02"

# Texte de facteur_rente() avant l'argument duree (R/fermeture.R à 9b50ba0),
# témoin figé des bits sous duree = NULL (ADR 0023, point 6.3).
FA_AVANT <- function(qx, age_min, ages, taux, paiement) {
  n <- length(qx)
  m <- -log1p(-qx)
  delta <- log1p(taux)
  valeur <- matrix(NA_real_, length(ages), length(taux))
  survie <- numeric(length(ages))
  for (a in seq_along(ages)) {
    j <- ages[a] - age_min + 1
    mm <- m[j:n]
    K <- length(mm)
    H <- c(0, cumsum(mm))
    survie[a] <- exp(-H[K + 1L])
    k <- 0:K
    for (r in seq_along(taux)) {
      e <- exp(-(k * delta[r] + H))
      valeur[a, r] <- switch(paiement,
        a_echoir = sum(e),
        echu = sum(e[-1L]),
        continu = {
          y <- mm + delta[r]
          g <- -expm1(-y) / y
          g[y == 0] <- 1
          g[y == Inf] <- 0
          sum(e[-(K + 1L)] * g)
        })
    }
  }
  list(valeur = valeur, survie_derniere = survie)
}
# Somme directe (recoupement) : survie par cumprod(1 - q), v^k, n termes
# (n NULL : viager) ; à échoir ou échu.
somme_directe <- function(q, a0, x, i, paiement, n = NULL) {
  p <- cumprod(c(1, 1 - q[(x - a0 + 1L):length(q)]))
  K <- length(p) - 1L
  k <- 0:K
  t <- p * (1 / (1 + i))^k
  b <- if (is.null(n)) K else if (paiement == "a_echoir") min(n - 1L, K) else min(n, K)
  if (paiement == "a_echoir") sum(t[seq_len(b + 1L)]) else sum(t[1L + seq_len(b)])
}

# --- jeux ----------------------------------------------------------------------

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
                        "valeurs écrites dans tests/unitaires/test_comparaison.R")
# Table de comparaison importée du moment (H, F), âges 30 à 105.
T_CMP <- table_reference(data.frame(age = rep(30:105, 2L), sexe = rep(c("H", "F"), each = 76L),
                                    qx = c(q_ref(1.5)[31:106], q_ref(0.9)[31:106]), stringsAsFactors = FALSE),
                         "comparaison écrite à la main", "importee", "valeurs écrites dans tests/unitaires/test_comparaison.R")
POS <- list(methode = "smr", table_reference = "tv", plage_ages = c(40, 90), niveau = 0.95)
FERM <- list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = c("H", "F"), cle_segment = character(0),
             age_raccordement = c(86, 88), age_fin_table = c(110, 115),
             provenance_age_fin_table = c("choix de l'entreprise", "valeur de place, jeu écrit à la main"),
             age_min_ajustement = c(80, 82), age_max_ajustement = c(90, 90),
             ages_sensibilite = c(40, 60), taux_techniques = 0.025, convention_paiement = "a_echoir",
             variantes_age_fin_table = numeric(0), variante_methode = "aucune")
COMP <- list(comparaison = c("H_rente", "F_rente"), cle_sexe = c("H", "F"), cle_segment = character(0),
             nature = c("rente_viagere", "rente_viagere"), domaine = c("tarif", "tarif"), table = c("cmp", "cmp"),
             sexe_table = c("H", "F"), decalages = c("aucun", "aucun"), cellules_tarif = "ages",
             ages_tarif = c(60, 65), taux_tarif = c(0, 0.02), cellules_provisions = "aucune",
             convention_paiement = "a_echoir", durees = c(1, 10), methode_fermeture_comparaison = "aucune")
plan_c <- function(comparaison = COMP, fermeture = NULL, transition = c("vivant", "deces")) {
  e <- list(donnees = list(exclusions = character(0)),
            exposition = list(convention = "dernier_anniversaire", par_annee = FALSE), positionnement = POS)
  if (!is.null(fermeture)) e$fermeture <- fermeture
  if (!is.null(comparaison)) e$comparaison <- comparaison
  list(transition = list(depart = transition[1L], arrivee = transition[2L]),
       periode = list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), delai_declaration = 0,
       segmentation = "sexe",
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                             usage_declare = character(0)),
       etapes = e)
}
TABLES <- list(tv = T_HF, cmp = T_CMP)
construire <- function(p, tables = TABLES) construire_table(JEU, ROLES, p, tables_reference = tables)
rc <- function(p, tables = TABLES) refus_de(construire(p, tables))

# Table finale fabriquée (un segment sexe = H) : q aux âges a0 .., fermée si
# `fermee` (dernière ligne à l'état fin_de_table, q = 1 écrit ; zone_fermee
# d'une ligne, x_r = omega = dernier âge, comme x$table d'une table fermée,
# #434 ; NULL sinon).
finale_fab <- function(q, a0, fermee = FALSE) {
  n <- length(q)
  etat <- rep("estimee", n); if (fermee) etat[n] <- "fin_de_table"
  omega <- as.integer(a0) + n - 1L
  list(axes = "age", cles = c("transition", "sexe"),
       valeurs = data.frame(transition = "vivant_decede", sexe = "H", age = seq.int(as.integer(a0), length.out = n), qx = q,
                            intensite = -log1p(-q), etat = etat, etat_construite = NA_character_,
                            stringsAsFactors = FALSE),
       zone_fermee = if (fermee) data.frame(transition = "vivant_decede", sexe = "H", methode = "fabriquee",
                                            age_raccordement = omega, age_fin_table = omega, stringsAsFactors = FALSE))
}
table_fab <- function(q, a0, nom) table_reference(data.frame(age = seq.int(a0, length.out = length(q)), sexe = "H", qx = q),
                                                  nom, "importee", "écrite à la main")
p_fab <- function(tables, nature = "rente_viagere", ages = 60, taux = 0, paiement = "a_echoir", durees = numeric(0))
  list(comparaison = rep("c", length(tables)), cle_sexe = rep("H", length(tables)), cle_segment = character(0),
       nature = rep(nature, length(tables)), domaine = rep("tarif", length(tables)), table = tables,
       sexe_table = rep("H", length(tables)), decalages = rep("aucun", length(tables)), cellules_tarif = "ages",
       ages_tarif = ages, taux_tarif = taux, cellules_provisions = "aucune", convention_paiement = paiement,
       durees = durees, methode_fermeture_comparaison = "aucune")
cc <- function(finale, tables, ...) {
  p <- p_fab(names(tables), ...)
  ident <- lapply(tables, tablexp:::element_table_fiche)
  CC(finale, tables, list(), ident, NULL, p, "dernier_anniversaire")$resultat
}

# --- A. facteur_rente() : argument duree (ADR 0023, point 6.3) -------------------

JEUX_Q <- list(gm_r1 = q_ref(1)[41:111], gm_fermee = c(q_ref(1)[41:110], 1),
               th = { t <- table_embarquee("TH 00-02"); t$qx[t$sexe == "H"] },
               tgh_1950 = { t <- table_embarquee("TGH05"); t$qx[t$generation == 1950] })
A0 <- c(gm_r1 = 40L, gm_fermee = 40L, th = 0L, tgh_1950 = local({ t <- table_embarquee("TGH05"); min(t$age[t$generation == 1950]) }))
verifier("FR-D1 (identité exacte) duree = NULL : facteur_rente() identical() au texte d'avant #524 (FA_AVANT), quatre jeux, trois conventions, quatre taux (bits inchangés, ADR 0023, point 6.3)", {
  ok <- unlist(lapply(names(JEUX_Q), function(j) vapply(c("a_echoir", "echu", "continu"), function(pm) {
    q <- JEUX_Q[[j]]; a0 <- A0[[j]]; x <- a0 + c(0L, 5L, length(q) - 1L)
    identical(FR(q, a0, x, c(0, 0.01, 0.05, 1), pm), FA_AVANT(q, a0, x, c(0, 0.01, 0.05, 1), pm)) &&
      identical(FR(q, a0, x, c(0, 0.01, 0.05, 1), pm, duree = NULL), FA_AVANT(q, a0, x, c(0, 0.01, 0.05, 1), pm))
  }, NA)))
  all(ok)
})
verifier("FR-D2 (identité exacte, règle R-a) facteur_rente(q) identical() à facteur_rente(c(q, 1)) : jeux sans q = 1 final, trois conventions, quatre taux (ADR 0023, point 5.5)", {
  all(unlist(lapply(c("gm_r1", "th", "tgh_1950"), function(j) vapply(c("a_echoir", "echu", "continu"), function(pm) {
    q <- JEUX_Q[[j]]; a0 <- A0[[j]]; x <- a0 + c(0L, 7L, length(q) - 1L)
    identical(FR(q, a0, x, c(0, 0.01, 0.05, 1), pm)$valeur, FR(c(q, 1), a0, x, c(0, 0.01, 0.05, 1), pm)$valeur)
  }, NA))))
})
verifier("FR-D3 (identité exacte) duree = n : égal au facteur sur les q tronqués (n - 1 q à échoir, n q échu et continu), n de 2 à 25, quatre jeux, quatre taux", {
  all(unlist(lapply(names(JEUX_Q), function(j) {
    q <- JEUX_Q[[j]]; a0 <- A0[[j]]; x <- a0 + 3L
    unlist(lapply(c(2L, 5L, 10L, 25L), function(n) vapply(c("a_echoir", "echu", "continu"), function(pm) {
      m <- if (pm == "a_echoir") n - 1L else n
      j0 <- x - a0 + 1L
      qt <- q[j0:min(length(q), j0 + m - 1L)]
      identical(FR(q, a0, x, c(0, 0.01, 0.05, 1), pm, duree = n)$valeur, FR(qt, x, x, c(0, 0.01, 0.05, 1), pm)$valeur)
    }, NA)))
  })))
})
verifier("FR-D4 (valeur calculée à la main) ä_{x:1} = 1 exactement à tout taux, sans cas particulier ; a_{x:1} = v p_x ; tronquee FALSE", {
  q <- JEUX_Q$gm_r1
  f1 <- FR(q, 40, c(40, 60, 110), c(0, 0.03, 1), "a_echoir", duree = 1)
  f2 <- FR(q, 40, 60, 0.03, "echu", duree = 1)
  identical(f1$valeur, matrix(1, 3L, 3L)) && identical(f1$tronquee, c(FALSE, FALSE, FALSE)) &&
    abs(f2$valeur[1L, 1L] / ((1 - q[21L]) / 1.03) - 1) <= 4 * .Machine$double.eps
})
verifier("FR-D5 (recoupement par somme directe, 1e-13 en relatif) duree = n et viager, à échoir et échu, deux jeux, n de 1 à 40", {
  e <- unlist(lapply(c("gm_r1", "th"), function(j) {
    q <- JEUX_Q[[j]]; a0 <- A0[[j]]; x <- a0 + 20L
    unlist(lapply(c(1L, 2L, 10L, 40L), function(n) unlist(lapply(c("a_echoir", "echu"), function(pm) {
      v <- FR(q, a0, x, 0.025, pm, duree = n)$valeur[1L, 1L]
      abs(v / somme_directe(q, a0, x, 0.025, pm, n) - 1)
    }))))
  }))
  max(e) <= 1e-13
})
verifier("FR-D6 (valeur calculée à la main) indicateur de troncature rendu par facteur_rente() (réserve R-f) : K = 3 (q aux âges 60 à 62, R1) ; à échoir TRUE ssi n - 1 > 3, échu et continu TRUE ssi n > 3 ; élément absent sous duree = NULL", {
  q <- c(0.1, 0.2, 0.3)
  te <- function(pm, n) FR(q, 60, 60, 0, pm, duree = n)$tronquee
  identical(c(te("a_echoir", 4), te("a_echoir", 5), te("echu", 3), te("echu", 4), te("continu", 3), te("continu", 4)),
            c(FALSE, TRUE, FALSE, TRUE, FALSE, TRUE)) &&
    identical(names(FR(q, 60, 60, 0, "echu")), c("valeur", "survie_derniere")) &&
    identical(names(FR(q, 60, 60, 0, "echu", duree = 2)), c("valeur", "survie_derniere", "tronquee"))
})
verifier("FR-D6 bis (valeur calculée à la main) réserve R1 d'actuary-approfondi : tronquee FALSE quand la survie au dernier âge vaut 0 (suite fermée, q = 1 au dernier âge), même si n dépasse K ; suite fermée écrite à la main et table unique 2024, génération 1930 (q = 1 à 118) ; TRUE sous la même durée pour la suite non fermée", {
  qf <- c(0.1, 0.2, 1); qo <- c(0.1, 0.2, 0.3)
  tu <- table_embarquee("Table unique 2024"); k <- tu$generation == 1930
  ftu <- FR(tu$qx[k], min(tu$age[k]), c(70, 110, 118), c(0, 0.02), "a_echoir", duree = 60)
  fermee <- vapply(c("a_echoir", "echu", "continu"), function(pm) FR(qf, 60, 60:62, 0, pm, duree = 10)$tronquee, logical(3))
  ouverte <- vapply(c("a_echoir", "echu", "continu"), function(pm) FR(qo, 60, 60:62, 0, pm, duree = 10)$tronquee, logical(3))
  tous(list(
    fermee = !any(fermee) && identical(FR(qf, 60, 60:62, 0, "echu", duree = 10)$survie_derniere, c(0, 0, 0)),
    ouverte = all(ouverte),
    table_unique = identical(tail(tu$qx[k], 1L), 1) && identical(ftu$tronquee, c(FALSE, FALSE, FALSE)) &&
      identical(ftu$survie_derniere, c(0, 0, 0))))
})
verifier("FR-D7 (N) duree hors domaine : 0, 1,5, NA, deux valeurs, chaîne -> erreur de programmation préfixée", {
  all(vapply(list(0, 1.5, NA_real_, c(2, 3), "2"), function(n) {
    m <- tryCatch({ FR(c(0.1, 0.2), 60, 60, 0, "echu", duree = n); "" }, error = function(e) conditionMessage(e))
    startsWith(m, "facteur_rente() : duree doit")
  }, NA))
})

# --- B. état de l'ordre, règle R-a, conjonction, fenêtres (calcul direct) --------

TA <- finale_fab(c(0.1, 0.1), 60)
TB <- list(b = table_fab(c(0.1, 0.1, 0.5), 60, "B"))
verifier("T1 (valeur calculée à la main) règle R-a, L_A = 62 < L_B = 63, sens <= (rente_viagere) : 60 et 61 ordre, 62 rupture marquée « q = 1 implicite (R1) » côté expérience, 63 sans_valeur sans marque ; q_x restitués sans valeur implicite ; ä^A_60 = 2,71 < ä^B_60 = 3,115 au taux 0 ; synthèse : 1 rupture, ordre tenu NA, rupture_r1 (ADR 0023, point 5.5 ; avis 4 et 5)", {
  r <- cc(TA, TB)
  q <- r$qx; s <- r$ordre_synthese; f <- r$facteurs
  tous(list(
    ages = identical(q$age, 60:63),
    etats = identical(q$etat_ordre, c("ordre", "ordre", "rupture", "sans_valeur")),
    marque_e = identical(q$r1_implicite_experience, c(FALSE, FALSE, TRUE, FALSE)),
    marque_c = identical(q$r1_implicite_comparaison, c(FALSE, FALSE, FALSE, FALSE)),
    qx = identical(q$qx_experience, c(0.1, 0.1, NA, NA)) && identical(q$qx_comparaison, c(0.1, 0.1, 0.5, NA)),
    facteurs = abs(f$facteur[f$porteur == "table_experience"] - 2.71) < 1e-14 &&
      abs(f$facteur[f$porteur == "table_comparaison"] - 3.115) < 1e-14,
    synthese = identical(s$nombre_ruptures, 1L) && identical(s$premier_age_defaut, 62L) &&
      is.na(s$ordre_tenu_a_partir_de) && identical(s$rupture_r1, TRUE) && identical(s$dernier_age_ordre, 62L)))
})
verifier("T1 (valeur calculée à la main) règle R-a sous le sens >= (deces) : même cas, 62 en ordre (1 >= 0,5) ; L_B = 61 < L_A = 63 : 61 en rupture marquée côté comparaison (0,1 < 1)", {
  r1 <- cc(TA, TB, nature = "deces")
  r2 <- cc(finale_fab(c(0.1, 0.1, 0.1), 60), list(b = table_fab(0.1, 60, "B1")), nature = "deces")
  tous(list(
    egal = identical(r1$qx$etat_ordre, c("ordre", "ordre", "ordre", "sans_valeur")),
    inverse = identical(r2$qx$etat_ordre, c("ordre", "rupture", "sans_valeur", "sans_valeur")) &&
      identical(r2$qx$r1_implicite_comparaison, c(FALSE, TRUE, FALSE, FALSE)) &&
      identical(r2$ordre_synthese$rupture_r1, TRUE)))
})
verifier("T2 (valeur calculée à la main) table d'expérience fermée (omega = 62, q_omega = 1 lu) : 62 en rupture sans marque (q^B = 0,5 < 1), 63 sans_valeur, aucun q implicite en omega + 1, aucune marque ; colonnes age_fin_cellules 62 et dernier_age_valeur NA (annotation du 10/12/2026, (a))", {
  r <- cc(finale_fab(c(0.1, 0.2, 1), 60, fermee = TRUE), list(b = table_fab(c(0.1, 0.3, 0.5, 0.6), 60, "B")))
  q <- r$qx; f <- r$facteurs[r$facteurs$porteur == "table_experience", ]
  tous(list(
    etats = identical(q$etat_ordre, c("ordre", "ordre", "rupture", "sans_valeur", "sans_valeur")),
    marques = !any(q$r1_implicite_experience) && !any(q$r1_implicite_comparaison),
    colonnes = identical(f$age_fin_cellules, 62L) && identical(f$dernier_age_valeur, NA_integer_) &&
      identical(f$survie_derniere, 0),
    comparaisons = identical(r$comparaisons$etat_experience, "fermee"),
    synthese = identical(r$ordre_synthese$rupture_r1, FALSE)))
})
verifier("T2 (valeur calculée à la main) L_B < L_A sous le sens <= : l'âge L_B est en ordre (q^A <= 1 implicite), marqué côté comparaison ; ordre tenu à partir de 60", {
  r <- cc(finale_fab(c(0.1, 0.1, 0.1), 60), list(b = table_fab(c(0.2, 0.2), 60, "B")))
  identical(r$qx$etat_ordre, c("ordre", "ordre", "ordre", "sans_valeur")) &&
    identical(r$qx$r1_implicite_comparaison, c(FALSE, FALSE, TRUE, FALSE)) &&
    identical(r$ordre_synthese$ordre_tenu_a_partir_de, 60L) && identical(r$ordre_synthese$nombre_ruptures, 0L)
})
B1 <- table_fab(c(0.05, 0.6, 0.6), 60, "B1"); B2 <- table_fab(c(0.4, 0.05, 0.05), 60, "B2")
verifier("T3 (valeur calculée à la main) conjonction : facteur = maximum des facteurs par cellule (sens <=), jamais facteur_rente() des q minimaux ; table extremum et ex_aequo ; état de conjonction rupture si un état deux à deux l'est (ADR 0023, point 5.6 ; avis 2)", {
  A <- finale_fab(c(0.1, 0.1, 0.1), 60)
  r <- cc(A, list(b1 = B1, b2 = B2))
  f <- r$facteurs; e <- r$ecarts
  fb1 <- f$facteur[f$table %in% "b1"]; fb2 <- f$facteur[f$table %in% "b2"]
  fc <- f$facteur[f$porteur == "conjonction"]
  qmin <- pmin(c(0.05, 0.6, 0.6), c(0.4, 0.05, 0.05))
  ec <- e[e$porteur == "conjonction", ]
  qc <- r$qx[r$qx$porteur == "conjonction", ]
  tous(list(
    extremum = identical(fc, max(fb1, fb2)) && fc != FR(qmin, 60, 60, 0, "a_echoir")$valeur[1L, 1L],
    table = identical(ec$table_extremum, if (fb1 >= fb2) "b1" else "b2") && identical(ec$ex_aequo, FALSE),
    qx_min = identical(qc$qx_comparaison[1:3], qmin),
    etat = identical(qc$etat_ordre[1:3], c("rupture", "rupture", "rupture")) &&
      identical(ec$ordre_fenetre, "rupture")))
})
verifier("T3 (valeur calculée à la main) conjonction : ex aequo (deux tables identiques sous deux clés) -> première table du plan, ex_aequo TRUE ; sous le sens >= (deces), minimum des facteurs", {
  A <- finale_fab(c(0.1, 0.1, 0.1), 60)
  r <- cc(A, list(z = B1, a = B1))
  e <- r$ecarts[r$ecarts$porteur == "conjonction", ]
  r2 <- cc(A, list(b1 = B1, b2 = B2), nature = "deces")
  f2 <- r2$facteurs
  identical(e$table_extremum, "z") && identical(e$ex_aequo, TRUE) &&
    identical(f2$facteur[f2$porteur == "conjonction"], min(f2$facteur[f2$porteur == "table_comparaison"]))
})
verifier("T3 (valeur calculée à la main) état de conjonction sans_valeur quand tous les états deux à deux le sont, ordre si tous ordre ou sans_valeur et l'un au moins ordre (annotation, (c))", {
  ag <- tablexp:::agreger_etats_ordre
  identical(c(ag(c("sans_valeur", "sans_valeur")), ag(c("ordre", "sans_valeur")), ag(c("ordre", "rupture")), ag(character(0))),
            c("sans_valeur", "ordre", "rupture", "sans_valeur"))
})
verifier("T3 bis (valeur calculée à la main) colonnes table_extremum et ex_aequo des lignes qx (réserve R5) : conjonction, minimum des q par âge sur les tables qui ont une valeur (b1 à 60, b2 à 61 et 62), NA à 63 (aucune valeur) ; NA sur les lignes deux à deux ; ex aequo (tables identiques) -> première table, TRUE ; sous deces, maximum", {
  A <- finale_fab(c(0.1, 0.1, 0.1), 60)
  q <- cc(A, list(b1 = B1, b2 = B2))$qx
  qc <- q[q$porteur == "conjonction", ]; qd <- q[q$porteur == "table_comparaison", ]
  qe <- cc(A, list(z = B1, a = B1))$qx; qe <- qe[qe$porteur == "conjonction", ]
  qm <- cc(A, list(b1 = B1, b2 = B2), nature = "deces")$qx; qm <- qm[qm$porteur == "conjonction", ]
  tous(list(
    colonnes = all(c("table_extremum", "ex_aequo") %in% names(q)),
    conjonction = identical(qc$age, 60:63) && identical(qc$table_extremum, c("b1", "b2", "b2", NA)) &&
      identical(qc$ex_aequo, c(FALSE, FALSE, FALSE, NA)) && identical(qc$qx_comparaison, c(0.05, 0.05, 0.05, NA)),
    deux_a_deux = all(is.na(qd$table_extremum)) && all(is.na(qd$ex_aequo)) && is.character(qd$table_extremum) &&
      is.logical(qd$ex_aequo),
    ex_aequo = identical(qe$table_extremum, c("z", "z", "z", NA)) && identical(qe$ex_aequo, c(TRUE, TRUE, TRUE, NA)),
    deces = identical(qm$table_extremum, c("b2", "b1", "b1", NA)) && identical(qm$qx_comparaison, c(0.4, 0.6, 0.6, NA))))
})
verifier("T3 ter (valeur calculée à la main) rupture_r1 et marques R1 de la conjonction (constat C1 de l'audit) : table fermée omega = 62 (0,1 ; 0,1 ; 1), B1 0,2 de 60 à 63, B2 0,2 de 60 à 61 : à 62, B1 en rupture sans marque, B2 en ordre marquée R1 -> conjonction en rupture, non marquée, rupture_r1 FALSE ; contre-épreuve : deux lignes en rupture marquée R1 à 62 -> conjonction marquée, rupture_r1 TRUE", {
  r <- cc(finale_fab(c(0.1, 0.1, 1), 60, fermee = TRUE),
          list(b1 = table_fab(c(0.2, 0.2, 0.2, 0.5), 60, "B1"), b2 = table_fab(c(0.2, 0.2), 60, "B2")))
  q <- r$qx; s <- r$ordre_synthese
  q62 <- q[q$age == 62L, ]
  r2 <- cc(TA, list(b = table_fab(c(0.1, 0.1, 0.5), 60, "B"), c = table_fab(c(0.1, 0.1, 0.5, 0.5), 60, "C")))
  q2 <- r2$qx[r2$qx$porteur == "conjonction" & r2$qx$age == 62L, ]
  tous(list(
    lignes = identical(q62$etat_ordre, c("rupture", "ordre", "rupture")) &&
      identical(q62$r1_implicite_comparaison, c(FALSE, TRUE, FALSE)) && !any(q62$r1_implicite_experience),
    synthese = identical(s$porteur, c("table_comparaison", "table_comparaison", "conjonction")) &&
      identical(s$rupture_r1, c(FALSE, FALSE, FALSE)),
    contre_epreuve = identical(q2$etat_ordre, "rupture") && identical(q2$r1_implicite_experience, TRUE) &&
      identical(r2$ordre_synthese$rupture_r1[r2$ordre_synthese$porteur == "conjonction"], TRUE)))
})
verifier("T2 ter (valeur calculée à la main) L_A = 62 < L_B = 63 et q^B(62) = 1 (sens <=) : 62 en ordre (q = 1 implicite <= 1), marqué côté expérience ; aucune rupture, ordre tenu à partir de 60, rupture_r1 FALSE (mention comparaison_non_fermee : « sauf si la table de comparaison y porte q = 1 »)", {
  r <- cc(TA, list(b = table_fab(c(0.1, 0.1, 1), 60, "B")))
  q <- r$qx; s <- r$ordre_synthese
  identical(q$age, 60:63) && identical(q$etat_ordre, c("ordre", "ordre", "ordre", "sans_valeur")) &&
    identical(q$r1_implicite_experience, c(FALSE, FALSE, TRUE, FALSE)) && identical(s$nombre_ruptures, 0L) &&
    identical(s$ordre_tenu_a_partir_de, 60L) && identical(s$rupture_r1, FALSE)
})
verifier("T3 quater (valeur calculée à la main) colonne rapport de ecarts (constat C3 de l'audit) : NA quand le facteur de comparaison vaut 0 (0/0 et x/0), jamais NaN ni Inf ; défini sinon (échu, B : q = 1 à 62)", {
  B <- list(b = table_fab(c(0.2, 0.3, 1), 60, "B"))
  e0 <- cc(finale_fab(c(0.1, 0.1, 1), 60, fermee = TRUE), B, ages = c(60, 62), paiement = "echu")$ecarts
  ei <- cc(finale_fab(c(0.1, 0.1, 0.1), 60), B, ages = c(60, 62), paiement = "echu")$ecarts
  tous(list(
    nan = identical(e0$facteur_comparaison[2L], 0) && identical(e0$facteur_experience[2L], 0) && identical(e0$rapport[2L], NA_real_),
    inf = identical(ei$facteur_comparaison[2L], 0) && ei$facteur_experience[2L] > 0 && identical(ei$rapport[2L], NA_real_),
    defini = identical(e0$rapport[1L], e0$facteur_experience[1L] / e0$facteur_comparaison[1L]),
    aucun = !any(is.nan(c(e0$rapport, ei$rapport))) && all(is.finite(c(e0$rapport, ei$rapport)) | is.na(c(e0$rapport, ei$rapport)))))
})
verifier("T4 bis (valeur calculée à la main) durée .Machine$integer.max (admise au plan, constat C2 de l'audit) : fenêtre [60, L] calculée sans dépassement d'entier ni avertissement, facteur égal au viager", {
  A <- finale_fab(rep(0.1, 10L), 60)
  B <- list(b = table_fab(rep(0.2, 10L), 60, "B"))
  av <- character(0)
  e <- withCallingHandlers(cc(A, B, paiement = "a_echoir", durees = .Machine$integer.max)$ecarts,
                           warning = function(w) { av <<- c(av, conditionMessage(w)); invokeRestart("muffleWarning") })
  !length(av) && identical(e$fenetre_fin, c(70L, 70L)) && identical(e$facteur_experience[1L], e$facteur_experience[2L])
})
verifier("T4 (valeur calculée à la main) ordre_fenetre d'une rente temporaire sous les trois conventions (q^A = 0,1 de 60 à 69, q^B = 0,2 sauf 0,05 à 63, L = 70) : n = 1 à échoir, fenêtre vide [60, 59] sans_valeur ; n = 4 à échoir [60, 62] ordre ; n = 4 échu et continu [60, 63] rupture ; viager [60, 70] rupture (ADR 0023, point 5.7 ; annotation, (b) ; avis 2 et 3)", {
  A <- finale_fab(rep(0.1, 10L), 60)
  B <- list(b = table_fab(replace(rep(0.2, 10L), 4L, 0.05), 60, "B"))
  f <- function(pm) { e <- cc(A, B, paiement = pm, durees = c(1, 4))$ecarts; e[, c("duree", "ordre_fenetre", "fenetre_debut", "fenetre_fin")] }
  a <- f("a_echoir"); b <- f("echu"); k <- f("continu")
  tous(list(
    a_echoir = identical(a$ordre_fenetre, c("rupture", "sans_valeur", "ordre")) &&
      identical(a$fenetre_fin, c(70L, 59L, 62L)) && identical(a$fenetre_debut, rep(60L, 3L)),
    echu = identical(b$ordre_fenetre, c("rupture", "ordre", "rupture")) && identical(b$fenetre_fin, c(70L, 60L, 63L)),
    continu = identical(k$ordre_fenetre, b$ordre_fenetre) && identical(k$fenetre_fin, b$fenetre_fin)))
})

# --- C. décalages d'âge (qx_decales(), module donnees ; ADR 0023, point 7) ------

T_TH <- table_embarquee("TH 00-02")
D_TH <- tablexp:::decalages_du_catalogue(DEC_TH)
verifier("T5 (valeur calculée à la main) q'_x = q_{x + d(x)} sur TH 00-02 : 16 -> 3 (d = -13), 38 -> 25, 39 -> 32 (d = -7), 75 -> 72 (d = -3) ; âge décalé au-delà du dernier q (113 + -3 = 110) : qx NA (ADR 0019, point 6.6 ; E7 (α))", {
  r <- tablexp:::qx_decales(T_TH, D_TH, "H", c(16L, 38L, 39L, 75L, 113L))
  q <- T_TH$qx[T_TH$sexe == "H"]
  identical(r$age_lu, c(3L, 25L, 32L, 72L, 110L)) && identical(r$qx, c(q[c(4L, 26L, 33L, 73L)], NA))
})
verifier("T5 refus de qx_decales() : table importée (même nom refusé à la construction, statut importee) -> decalages_table_discordante (M889) ; TGH05 -> decalages_table_discordante ; âge 15 -> decalages_age_hors_bande (module donnees)", {
  imp <- table_reference(data.frame(age = T_TH$age, sexe = "H", qx = T_TH$qx), "TH importée", "importee", "copie")
  tous(list(
    importee = controle(refus_de(tablexp:::qx_decales(imp, D_TH, "H", 60L)), "decalages_table_discordante", "donnees"),
    generation = controle(refus_de(tablexp:::qx_decales(table_embarquee("TGH05"), D_TH, "H", 60L)), "decalages_table_discordante", "donnees"),
    bande = controle(refus_de(tablexp:::qx_decales(T_TH, D_TH, "H", c(15L, 60L))), "decalages_age_hors_bande", "donnees",
                     "15")))
})
verifier("T5 decalages_hors_domaine (module donnees) : table nommée TH 00-02 par injection, premier âge 10 : l'âge 16 (lu 3) est sous le premier âge", {
  t <- T_TH[T_TH$age >= 10, ]
  attributs <- attributes(T_TH)[c("nom", "statut", "source", "forme_origine")]
  t2 <- structure(data.frame(age = t$age, sexe = t$sexe, qx = t$qx), class = c("table_reference", "data.frame"))
  for (a in names(attributs)) attr(t2, a) <- attributs[[a]]
  controle(refus_de(tablexp:::qx_decales(t2, D_TH, "H", 16L)), "decalages_hors_domaine", "donnees")
})

# --- D. construction : étape au plan, refus avant et pendant l'exécution ----------

X0 <- construire(plan_c(comparaison = NULL), tables = TABLES["tv"])
X1 <- construire(plan_c())
XF <- construire(plan_c(fermeture = FERM))
verifier("T10 (identité exacte) un plan sans l'étape comparaison rend l'objet du plan avec l'étape privé de etapes$comparaison, du plan, des tables de comparaison de la fiche et de l'empreinte du résultat : x$table, étapes, avertissements identical() ; fiche$decalages_age NULL", {
  a <- sans_execution(X0); b <- sans_execution(X1)
  identical(a$table, b$table) && identical(a$etapes, b$etapes[names(b$etapes) != "comparaison"]) &&
    identical(a$avertissements, b$avertissements) && is.null(a$fiche$decalages_age) &&
    "decalages_age" %in% names(a$fiche) &&
    identical(a$fiche[setdiff(names(a$fiche), c("plan", "empreintes", "tables_reference"))],
              b$fiche[setdiff(names(b$fiche), c("plan", "empreintes", "tables_reference"))]) &&
    identical(a$fiche$tables_reference$tv, b$fiche$tables_reference$tv)
})
R1_ <- X1$etapes$comparaison$resultat
verifier("objet : éléments du résultat dans l'ordre (comparaisons, tables, decalages, fermetures, qx, ordre_synthese, zone_fermee_experience, facteurs, esperances, ecarts, statuts) ; decalages NULL sans décalage ; fermetures NULL sous « aucune » (#529) ; zone_fermee_experience NULL sans fermeture (#434) ; parametres = plan + convention_age ; diagnostics ; statuts : ligne lecture_fermee présente sans fermeture déclarée (D-A6)", {
  tous(list(
    noms = identical(names(R1_), c("comparaisons", "tables", "decalages", "fermetures", "qx", "ordre_synthese",
                                   "zone_fermee_experience", "facteurs", "esperances", "ecarts", "statuts")),
    decalages = is.null(R1_$decalages),
    fermetures = "fermetures" %in% names(R1_) && is.null(R1_$fermetures),
    zone_fermee = "zone_fermee_experience" %in% names(R1_) && is.null(R1_$zone_fermee_experience),
    synthese_nf = identical(R1_$ordre_synthese$age_debut_zone_fermee, rep(NA_integer_, 2L)) &&
      identical(R1_$ordre_synthese$age_fin_table_experience, rep(NA_integer_, 2L)),
    parametres = identical(X1$etapes$comparaison$parametres, c(X1$fiche$plan$etapes$comparaison,
                                                               list(convention_age = "dernier_anniversaire"))),
    diagnostics = identical(X1$etapes$comparaison$diagnostics,
                            list(nombre_comparaisons = 2L, nombre_lignes = 2L, nombre_cellules_tarif = 2L,
                                 nombre_cellules_provisions = 0L)),
    statuts = identical(R1_$statuts, rbind(tablexp:::STATUTS_COMPARAISON, tablexp:::STATUT_LECTURE_FERMEE)),
    etat = identical(R1_$comparaisons$etat_experience, rep("non_fermee_convention_r1", 2L)) &&
      identical(R1_$comparaisons$dernier_age_valeur_experience, c(91L, 91L))))
})
verifier("statuts (valeur calculée à la main, littéraux ; #543, textes visés par actuary-approfondi, B60, étape (0′)(ii), étendus par la suite A2 de #543, voies A et B, décision du mainteneur du 13/12/2026) : lignes qx_experience et facteurs_esperances_ecarts de STATUTS_COMPARAISON égales aux textes visés ; les quatre autres lignes (qx_comparaison, convention_r1, ordre_qx, verdict) inchangées, mot pour mot, dans cet ordre [mutation : texte d'avant #543 rétabli]", {
  S <- tablexp:::STATUTS_COMPARAISON
  attendu <- c(
    qx_comparaison = paste0("copie, ou copie \u00e0 l'\u00e2ge x + d(x), des q_x de l'objet table_reference cit\u00e9, sans calcul ",
                            "(transformation exacte) ; leur statut propre est celui de la table cit\u00e9e"),
    qx_experience = paste0("copie des q_x de x$table, sans calcul ; leur statut est celui de la sortie qx de x$table ",
                           "(table/sorties : \u00e9tape productrice, fermeture, table unique construite par l'outil par ",
                           "combinaison des tables finales par sexe (voie A), marge) ; sous une table unique construite ",
                           "par l'outil sur la population regroup\u00e9e (voie B), table/sorties porte le statut de ",
                           "l'\u00e9tape productrice et de la fermeture, la population regroup\u00e9e \u00e9tant d\u00e9crite par ",
                           "le statut \u00ab table \u00bb de etapes/table_unique/parametres"),
    facteurs_esperances_ecarts = paste0(
      "calcul d\u00e9terministe \u00e0 partir des q_x (somme finie) : r\u00e9sultat exact en arithm\u00e9tique exacte, ",
      "approximation num\u00e9rique en double pr\u00e9cision ; h\u00e9rite du statut des q_x somm\u00e9s : pour la table ",
      "d'exp\u00e9rience, celui de la sortie qx de x$table (table/sorties ; sous une marge non neutre, \u00e9cart ",
      "d\u00e9clar\u00e9 \u00e0 l'estimation, non estimation ; sous une table unique construite par l'outil par ",
      "combinaison des tables finales par sexe (voie A), pond\u00e9ration conventionnelle d\u00e9clar\u00e9e ; sur la ",
      "population regroup\u00e9e (voie B), aucune pond\u00e9ration d\u00e9clar\u00e9e, la table embarquant la structure ",
      "par sexe du portefeuille observ\u00e9 (etapes/table_unique/parametres, statut \u00ab table \u00bb)) ; ",
      "pour une table de comparaison, celui de qx_comparaison, et de lecture_fermee sous la lecture ferm\u00e9e ; ",
      "\u00e9carts et rapports : diff\u00e9rence et rapport de deux grandeurs de ces statuts, aucun intervalle ; ",
      "convention continu et e\u030a_x : force constante sur chaque \u00e2ge entier, hypoth\u00e8se et non estimation"),
    convention_r1 = paste0("convention de l'outil, non estimation ; rend exactement les facteurs d'une table o\u00f9 q ",
                           "vaudrait 1 au dernier \u00e2ge \u00e0 valeur ; l_L/l_x mesure la troncature"),
    ordre_qx = paste0(
      "condition suffisante (r\u00e9sultat exact) de l'in\u00e9galit\u00e9 des facteurs \u00e0 tout taux et \u00e0 tout \u00e2ge ",
      "d'entr\u00e9e de la g\u00e9n\u00e9ration, non n\u00e9cessaire aux taux d\u00e9clar\u00e9s, l'\u00e9tat au dernier \u00e2ge \u00e0 valeur ",
      "\u00e9tant lu sous R1 ; comparaison exacte des q_x, sans tol\u00e9rance"),
    verdict = "aucun : l'\u00e9tape ne conclut ni \u00e0 la conformit\u00e9 ni \u00e0 la non-conformit\u00e9")
  ok <- vapply(names(attendu), function(g) identical(S$statut[S$grandeur == g], attendu[[g]]), NA)
  if (identical(S$grandeur, names(attendu)) && all(ok)) TRUE else paste(c(names(ok)[!ok], "grandeur"[!identical(S$grandeur, names(attendu))]), collapse = ", ")
})
verifier("colonnes communes à tables et à chacun des cinq éléments en format long (qx, ordre_synthese, facteurs, esperances, ecarts) : exactement CLE_LIGNE_COMPARAISON, dans cet ordre (merge() joint sur la clé de ligne ; D-A2) [mutation : colonne regle_lecture_imprimee de tables renommée lecture]", {
  ok <- vapply(c("qx", "ordre_synthese", "facteurs", "esperances", "ecarts"), function(el)
    identical(intersect(names(R1_$tables), names(R1_[[el]])), tablexp:::CLE_LIGNE_COMPARAISON), NA)
  if (all(ok)) TRUE else paste(names(ok)[!ok], collapse = ", ")
})
verifier("recoupement direct (somme directe, 1e-13 en relatif) : facteurs viagers et temporaires de la table d'expérience non fermée (R1) et de la table de comparaison, à échoir, deux taux, deux âges", {
  f <- R1_$facteurs
  v <- X1$table$valeurs
  e <- numeric(0)
  for (k in seq_len(nrow(f))) {
    s <- if (f$comparaison[k] == "H_rente") "H" else "F"
    q <- if (f$porteur[k] == "table_experience") v$qx[v$sexe == s] else T_CMP$qx[T_CMP$sexe == s]
    a0 <- if (f$porteur[k] == "table_experience") 40L else 30L
    n <- if (is.na(f$duree[k])) NULL else f$duree[k]
    e <- c(e, abs(f$facteur[k] / somme_directe(q, a0, f$age[k], f$taux[k], "a_echoir", n) - 1))
  }
  length(e) == 48L && max(e) <= 1e-13
})
verifier("e_x et e̊_x : appels de facteur_rente() (échu au taux 0, continu au taux 0), identical()", {
  e <- R1_$esperances; v <- X1$table$valeurs
  k <- e$porteur == "table_experience" & e$comparaison == "H_rente"
  identical(e$esperance_vie_abregee[k], FR(v$qx[v$sexe == "H"], 40L, c(60L, 65L), 0, "echu")$valeur[, 1L]) &&
    identical(e$esperance_vie_complete[k], FR(v$qx[v$sexe == "H"], 40L, c(60L, 65L), 0, "continu")$valeur[, 1L])
})
verifier("T2 construction fermée : etat_experience fermee, age_fin_table_experience omega (110 H, 115 F), survie nulle de la table d'expérience", {
  r <- XF$etapes$comparaison$resultat
  f <- r$facteurs[r$facteurs$porteur == "table_experience", ]
  identical(r$comparaisons$etat_experience, c("fermee", "fermee")) &&
    identical(r$comparaisons$age_fin_table_experience, c(110L, 115L)) && all(f$survie_derniere == 0)
})
verifier("zone fermée en regard (#434 ; valeurs calculées à la main, identité exacte) : construction fermée, ordre_synthese porte age_debut_zone_fermee (x_r : 86 H, 88 F) et age_fin_table_experience (omega : 110 H, 115 F) à côté de premier_age_defaut et dernier_age_defaut, égaux au premier âge à l'état remplacee, extrapolee ou fin_de_table et au dernier âge du segment ; zone_fermee_experience identical() aux colonnes recopiées de x$table$zone_fermee (sexe NA, sexe étant une clé de x$table)", {
  r <- XF$etapes$comparaison$resultat
  # Lignes de x$table$zone_fermee dans l'ordre des comparaisons (H, F) ;
  # zone_fermee suit l'ordre des segments de la table construite (F, H).
  s <- r$ordre_synthese; z <- XF$table$zone_fermee[match(c("H", "F"), XF$table$zone_fermee$sexe), ]; v <- XF$table$valeurs
  k <- match(c("premier_age_defaut", "dernier_age_defaut", "age_debut_zone_fermee", "age_fin_table_experience"), names(s))
  par_etat <- vapply(c("H", "F"), function(sx) min(v$age[v$sexe == sx & v$etat != "estimee"]), 0L, USE.NAMES = FALSE)
  tous(list(
    colonnes = identical(diff(k), c(1L, 1L, 1L)),
    debut = identical(s$age_debut_zone_fermee, c(86L, 88L)) && identical(s$age_debut_zone_fermee, z$age_raccordement) &&
      identical(s$age_debut_zone_fermee, par_etat),
    fin = identical(s$age_fin_table_experience, c(110L, 115L)) && identical(s$age_fin_table_experience, z$age_fin_table),
    zone = identical(r$zone_fermee_experience,
                     data.frame(comparaison = c("H_rente", "F_rente"), sexe = NA_character_, methode = z$methode,
                                age_raccordement = z$age_raccordement, age_fin_table = z$age_fin_table,
                                stringsAsFactors = FALSE))))
})
# Tables embarquées : TGH05 et TGF05 (génération, années d'effet), table unique
# 2024, TH 00-02 sous décalages.
EMB <- c(TABLES, list(tgh = table_embarquee("TGH05"), tgf = table_embarquee("TGF05"), th = T_TH,
                      tu = table_embarquee("Table unique 2024")))
COMP_EMB <- list(comparaison = c("H_rente", "H_rente", "F_vie"), cle_sexe = c("H", "H", "F"), cle_segment = character(0),
                 nature = c("rente_viagere", "rente_viagere", "autre_cas_de_vie"), domaine = rep("tarif", 3L),
                 table = c("tgh", "tgf", "th"), sexe_table = c("H", "F", "H"), decalages = c("aucun", "aucun", DEC_TH),
                 cellules_tarif = "ages_annees_effet", ages_tarif = c(60, 65), taux_tarif = 0.02, annees_effet = 2025,
                 cellules_provisions = "aucune", convention_paiement = "echu", durees = 10,
                 methode_fermeture_comparaison = "aucune")
XE <- construire(plan_c(COMP_EMB), tables = EMB[c("tv", "tgh", "tgf", "th")])
RE <- XE$etapes$comparaison$resultat
verifier("T5 construction : décalages de TH 00-02 sous autre_cas_de_vie ; fiche$decalages_age (table, source, representation, empreinte) ; resultat$decalages, cinq bandes ; générations g = t - x (1965, 1960) ; conjonction de TGH05 et TGF05 (segment H) ; sexe_concordant FALSE pour TGF05 et TH 00-02 sur F", {
  fd <- XE$fiche$decalages_age
  tous(list(
    fiche = identical(names(fd), DEC_TH) && identical(fd[[1L]], list(table = "TH 00-02", source = attr(D_TH, "source"),
                                                                       representation = "tablexp decalages 1",
                                                                       empreinte = tablexp:::empreinte_decalages(D_TH))),
    bandes = identical(nrow(RE$decalages), 5L) && identical(RE$decalages$decalage, D_TH$decalage),
    generations = identical(unique(RE$facteurs$generation), c(1965L, 1960L)),
    conjonction = identical(RE$comparaisons$conjonction, c(TRUE, FALSE)) &&
      any(RE$facteurs$porteur == "conjonction"),
    sexe = identical(RE$tables$sexe_concordant, c(TRUE, FALSE, FALSE)),
    designation = identical(RE$tables$designation_sexe, c("rente_viagere_2006", "rente_viagere_2006", "autres_contrats_2005")),
    decale = identical(RE$tables$decalages_appliques, c(FALSE, FALSE, TRUE)) &&
      identical(range(RE$qx$age_lu[RE$qx$table %in% "th"], na.rm = TRUE), c(53L, 109L))))
})
verifier("T6 table unique 2024 : admise sous rente_viagere et tarif (regle_comparaison table_unique restituée) ; refusée sous provisions et sous autre nature (comparaison_table_unique_hors_domaine, M872)", {
  ok <- modifier(COMP, comparaison = "u", cle_sexe = "H", nature = "rente_viagere", domaine = "tarif", table = "tu",
                 sexe_table = "ensemble", decalages = "aucun", cellules_tarif = "ages_generations", generations_tarif = 1960,
                 durees = numeric(0))
  ok <- ok[intersect(tablexp:::PARAMETRES_ETAPES$comparaison$parametre, names(ok))]
  x <- construire(plan_c(ok), tables = EMB[c("tv", "tu")])
  prov <- modifier(ok, domaine = "provisions", cellules_tarif = "aucune", cellules_provisions = "ages_generations",
                   ages_provisions = 70, taux_provisions = 0.01, generations_provisions = 1950)
  prov[c("ages_tarif", "taux_tarif", "generations_tarif")] <- NULL
  prov <- prov[intersect(tablexp:::PARAMETRES_ETAPES$comparaison$parametre, names(prov))]
  autre <- modifier(ok, nature = "deces")
  tous(list(
    admise = identical(x$etapes$comparaison$resultat$tables$regle_comparaison, "table_unique"),
    provisions = controle(rc(plan_c(prov), EMB[c("tv", "tu")]), "comparaison_table_unique_hors_domaine"),
    nature = controle(rc(plan_c(autre), EMB[c("tv", "tu")]), "comparaison_table_unique_hors_domaine")))
})

# Refus sur le plan seul (ADR 0023, point 9.1), un témoin par motif.
vp <- function(k = COMP, ...) refus_de(valider_plan(plan_c(k, ...)))
sans <- function(k, ...) { for (n in c(...)) k[[n]] <- NULL; k }
verifier("T8 refus sur le plan seul : comparaison_sans_table_finale, comparaison_transition_hors_deces (module construire_table)", {
  p <- plan_c(); p$etapes$positionnement <- NULL
  tous(list(
    sans_table = controle(refus_de(valider_plan(p)), "comparaison_sans_table_finale", "construire_table"),
    rachat = controle(vp(transition = c("en_cours", "rachat")), "comparaison_transition_hors_deces", "construire_table")))
})
verifier("T8 comparaison_transition_hors_deces lu dans le catalogue des transitions (injecté) : état d'arrivée autre que deces refusé, deces admis, sans nom de transition testé", {
  tr <- data.frame(depart = c("vivant", "valide"), arrivee = c("deces", "invalide"), code = c("a", "b"),
                   etat_de = c("tete", "tete"), stringsAsFactors = FALSE)
  f <- tablexp:::controler_domaine_comparaison
  is.null(f(list(depart = "vivant", arrivee = "deces"), tr)) &&
    isTRUE(controle(refus_de(f(list(depart = "valide", arrivee = "invalide"), tr)), "comparaison_transition_hors_deces",
                    "construire_table"))
})
verifier("T8 refus sur le plan seul (module validation sauf mention) : lignes invalides (longueurs, nature hors liste, ligne en double), incohérente, domaine non déclaré, provisions hors nature, décalages hors nature, décalages inconnus (donnees), grille, convention, durées, gouvernant", {
  tous(list(
    longueurs = controle(vp(modifier(COMP, table = "cmp")), "comparaison_lignes_invalides"),
    nature = controle(vp(modifier(COMP, nature = c("rente_viagere", "mixte"))), "comparaison_lignes_invalides", fragment = "mixte"),
    double = controle(vp(modifier(COMP, comparaison = c("c", "c"), cle_sexe = c("H", "H"), sexe_table = c("H", "H"))),
                      "comparaison_lignes_invalides", fragment = "en double"),
    incoherente = controle(vp(modifier(COMP, comparaison = c("c", "c"))), "comparaison_incoherente"),
    domaine = controle(vp(modifier(COMP, domaine = c("tarif", "provisions"))), "comparaison_domaine_non_declare"),
    provisions = controle(vp(sans(modifier(COMP, domaine = c("provisions", "provisions"), nature = c("deces", "deces"),
                                           cellules_tarif = "aucune", cellules_provisions = "ages", ages_provisions = 70,
                                           taux_provisions = 0.01, durees = numeric(0)), "ages_tarif", "taux_tarif")),
                          "comparaison_provisions_hors_nature"),
    decalages_nature = controle(vp(modifier(COMP, decalages = c(DEC_TH, "aucun"))), "decalages_hors_nature"),
    decalages_inconnus = controle(vp(modifier(COMP, nature = rep("autre_cas_de_vie", 2L), decalages = c("zzz", "aucun"),
                                              durees = numeric(0))), "decalages_inconnus", "donnees"),
    grille = controle(vp(modifier(COMP, ages_tarif = c(65, 60))), "comparaison_grille_invalide"),
    entier = controle(vp(modifier(COMP, ages_tarif = 60L)), "comparaison_grille_invalide"),
    convention = controle(vp(modifier(COMP, convention_paiement = "trimestriel")), "comparaison_convention_invalide"),
    duree = controle(vp(modifier(COMP, durees = c(10, 1))), "comparaison_duree_invalide"),
    duree_sans_rente = controle(vp(modifier(COMP, nature = rep("deces", 2L))), "comparaison_duree_invalide"),
    gouvernant = controle(vp(modifier(COMP, cellules_tarif = "ages_annees_inventaire")), "comparaison_cellules_invalides"),
    manquant = controle(vp(sans(COMP, "ages_tarif")), "parametre_manquant", "construire_table"),
    inattendu = controle(vp(modifier(COMP, annees_effet = 2025)), "parametre_inattendu", "construire_table")))
})
verifier("T8 bis refus sur le plan seul (constat C2 de l'audit) : âge, génération, année ou durée au-delà de .Machine$integer.max, et génération lue g = t - x sous -.Machine$integer.max -> comparaison_grille_invalide, comparaison_duree_invalide, avant toute coercition (aucun avertissement) ; .Machine$integer.max admis", {
  m <- .Machine$integer.max
  av <- character(0)
  sans_av <- function(expr) withCallingHandlers(expr, warning = function(w) { av <<- c(av, conditionMessage(w)); invokeRestart("muffleWarning") })
  ga <- modifier(COMP, cellules_tarif = "ages_annees_effet", annees_effet = 2025)
  gg <- modifier(COMP, cellules_tarif = "ages_generations", generations_tarif = 1960)
  r <- tous(list(
    age = controle(sans_av(vp(modifier(COMP, ages_tarif = c(60, 3e9)))), "comparaison_grille_invalide"),
    annee = controle(sans_av(vp(modifier(ga, annees_effet = 3e9))), "comparaison_grille_invalide"),
    generation = controle(sans_av(vp(modifier(gg, generations_tarif = -3e9))), "comparaison_grille_invalide"),
    g_lue = controle(sans_av(vp(modifier(ga, ages_tarif = c(60, 2e8), annees_effet = -2e9))), "comparaison_grille_invalide",
                     fragment = "g = t - x"),
    duree = controle(sans_av(vp(modifier(COMP, durees = c(5, 3e9)))), "comparaison_duree_invalide"),
    admis = is.null(sans_av(vp(modifier(COMP, durees = c(5, m))))) &&
      is.null(sans_av(vp(modifier(COMP, ages_tarif = c(60, m)))))))
  if (length(av)) paste("avertissement(s) :", paste(av, collapse = " ; ")) else r
})
verifier("T8 ter longueur des désignateurs contrôlée au plan contre les clés de x$table déduites du plan (réserve R4) : sexe dans la segmentation et cle_sexe vide -> comparaison_lignes_invalides ; sous l'étape table_unique (sexe hors des clés), cle_sexe non vide -> comparaison_lignes_invalides, cle_sexe vide admis et construit, zone fermée en regard sur la réunion des sexes contributeurs (#434) ; contrôle direct (cle_segment sans segment)", {
  avec_tu <- function(k) {
    p <- plan_c(k, fermeture = modifier(FERM, age_fin_table = c(110, 110)))
    e <- p$etapes
    p$etapes <- c(e[setdiff(names(e), "comparaison")],
                  list(table_unique = list(voie = "combinaison_qx", cle_segment = character(0), poids_hommes = 0.6,
                                           provenance_poids_hommes = "choix de l'entreprise",
                                           effet_structure = "aucune")),
                  e["comparaison"])
    p
  }
  k0 <- modifier(COMP, cle_sexe = character(0))
  xu <- tryCatch(construire(avec_tu(k0)), refus_tablexp = function(r) r)
  f <- tablexp:::controler_designateurs_comparaison
  tous(list(
    sexe_vide = controle(vp(k0), "comparaison_lignes_invalides"),
    table_unique = controle(refus_de(valider_plan(avec_tu(COMP))), "comparaison_lignes_invalides", fragment = "« cle_sexe »"),
    tu_admis = is.null(refus_de(valider_plan(avec_tu(k0)))) && !inherits(xu, "refus_tablexp") &&
      identical(xu$table$cles, "transition") && identical(nrow(xu$etapes$comparaison$resultat$comparaisons), 2L),
    # Zone fermée en regard sous la table unique fermée (#434) : réunion des
    # zones fermées des sexes contributeurs, premier âge 86 (x_r H), omega
    # 110 ; deux lignes de zone_fermee_experience par comparaison, une par
    # sexe (F, H : ordre de x$table$zone_fermee), colonnes recopiées.
    tu_zone = !inherits(xu, "refus_tablexp") && local({
      r <- xu$etapes$comparaison$resultat; z <- xu$table$zone_fermee; v <- xu$table$valeurs
      identical(r$ordre_synthese$age_debut_zone_fermee, c(86L, 86L)) &&
        identical(r$ordre_synthese$age_debut_zone_fermee, rep(min(v$age[v$etat != "estimee"]), 2L)) &&
        identical(r$ordre_synthese$age_fin_table_experience, c(110L, 110L)) &&
        identical(z$sexe, c("F", "H")) &&
        identical(r$zone_fermee_experience,
                  data.frame(comparaison = rep(c("H_rente", "F_rente"), each = 2L), sexe = rep(z$sexe, 2L),
                             methode = rep(z$methode, 2L), age_raccordement = rep(z$age_raccordement, 2L),
                             age_fin_table = rep(z$age_fin_table, 2L), stringsAsFactors = FALSE))
    }),
    direct = isTRUE(f(c("a", "b"), character(0), character(0), "transition")) &&
      isTRUE(controle(refus_de(f(c("a", "b"), character(0), c("x", "y"), c("transition", "sexe"))),
                      "comparaison_lignes_invalides"))))
})
# Refus sur le plan et les tables (point 9.2), puis à l'exécution (point 9.3).
verifier("T9 refus avant toute étape : table à axe annee (table_annee_non_admise), sexe absent, générations manquantes, générations sans objet, décalages sur table importée", {
  t_an <- table_reference(data.frame(age = rep(30:105, 2L), sexe = "H", annee = rep(2020:2021, each = 76L),
                                     qx = rep(q_ref(1)[31:106], 2L)), "prospective", "importee", "écrite à la main")
  th_seul <- modifier(COMP, comparaison = "c", cle_sexe = "H", nature = "rente_viagere", domaine = "tarif", table = "th",
                      sexe_table = "H", decalages = "aucun", ages_tarif = 60)
  tous(list(
    annee = controle(rc(plan_c(modifier(COMP, table = c("an", "an"))), list(tv = T_HF, an = t_an)), "table_annee_non_admise"),
    sexe = controle(rc(plan_c(modifier(COMP, table = c("cmp", "tv"), sexe_table = c("H", "ensemble")))),
                    "comparaison_sexe_table_absent"),
    manquantes = controle(rc(plan_c(modifier(COMP, table = c("tgh", "cmp"))), EMB[c("tv", "cmp", "tgh")]),
                          "comparaison_generations_manquantes"),
    sans_objet = controle(rc(plan_c(modifier(COMP, cellules_tarif = "ages_generations", generations_tarif = 1960)
                                    [intersect(tablexp:::PARAMETRES_ETAPES$comparaison$parametre,
                                               c(names(COMP), "generations_tarif"))])),
                          "comparaison_generations_sans_objet"),
    importee = controle(rc(plan_c(modifier(COMP, comparaison = c("a", "b"), nature = rep("autre_cas_de_vie", 2L),
                                           decalages = c(DEC_TH, "aucun"), durees = numeric(0)))),
                        "decalages_table_discordante", "donnees")))
})
verifier("T9 comparaison_cellule_hors_table (M879 ; avis d'actuary, point 1) : TH 00-02, âge 109 admis (dernier q), 110 = dernier âge à valeur refusé par ce motif, jamais par l'erreur de facteur_rente() ; message nommant ages_annees_effet ; génération 1890 absente de TGH05", {
  th_seul <- modifier(COMP, comparaison = "c", cle_sexe = "H", nature = "rente_viagere", domaine = "tarif", table = "th",
                      sexe_table = "H", decalages = "aucun", ages_tarif = 60)
  grand <- modifier(FERM, age_fin_table = c(120, 120))
  r_l <- rc(plan_c(modifier(th_seul, ages_tarif = c(60, 110)), fermeture = grand), EMB[c("tv", "th")])
  ok <- refus_de(construire(plan_c(modifier(th_seul, ages_tarif = c(60, 109)), fermeture = grand), EMB[c("tv", "th")]))
  g <- modifier(th_seul, table = "tgh", cellules_tarif = "ages_generations", generations_tarif = 1890)
  g <- g[intersect(tablexp:::PARAMETRES_ETAPES$comparaison$parametre, names(g))]
  tous(list(
    l = controle(r_l, "comparaison_cellule_hors_table", fragment = c("110", "ages_annees_effet")),
    admis = is.null(ok),
    generation = controle(rc(plan_c(g), EMB[c("tv", "tgh")]), "comparaison_cellule_hors_table", fragment = "1890")))
})
verifier("T9 à l'exécution : comparaison_segment_inconnu (segment absent) ; comparaison_age_hors_table_finale (âge 95 > 90, table non fermée) ; désignateur cle_sexe absent alors que sexe est une clé : refusé au plan (comparaison_lignes_invalides, réserve R4)", {
  tous(list(
    designateur = controle(vp(modifier(COMP, cle_sexe = character(0))), "comparaison_lignes_invalides",
                           fragment = "« cle_sexe »"),
    segment = controle(refus_de(CC(finale_fab(c(0.1, 0.1), 60), list(b = table_fab(c(0.1, 0.2, 0.3), 60, "B")), list(),
                                   list(b = tablexp:::element_table_fiche(table_fab(c(0.1, 0.2, 0.3), 60, "B"))), NULL,
                                   modifier(p_fab("b"), cle_sexe = "F"), "dernier_anniversaire")),
                       "comparaison_segment_inconnu"),
    age = controle(rc(plan_c(modifier(COMP, ages_tarif = c(60, 95)))), "comparaison_age_hors_table_finale")))
})
verifier("zone fermée en regard, invariant (ix) de controler_table_finale() rompu (#434, mineurs M-1 et M-2 de l'audit ; appel direct sur une table fabriquée) : segment à l'état fin_de_table sans ligne de zone_fermee (NULL, ou aucune ligne du segment) -> stop() d'erreur de programmation nommant calculer_comparaison() et zone_fermee, jamais un refus ni un résultat vide ; table fermée complète admise, une ligne recopiée", {
  tb <- list(b = table_fab(c(0.1, 0.2, 0.3), 60, "B"))
  appel <- function(finale) tryCatch(cc(finale, tb), error = function(e) e)
  erreur_prog <- function(r) inherits(r, "error") && !inherits(r, "refus_tablexp") &&
    grepl("calculer_comparaison()", conditionMessage(r), fixed = TRUE) &&
    grepl("zone_fermee", conditionMessage(r), fixed = TRUE) &&
    grepl("erreur de programmation", conditionMessage(r), fixed = TRUE)
  f_ok <- finale_fab(c(0.1, 0.2, 1), 60, TRUE)
  f_nul <- f_ok; f_nul["zone_fermee"] <- list(NULL)
  f_autre <- f_ok; f_autre$zone_fermee$sexe <- "F"
  f_vide <- f_ok; f_vide$zone_fermee <- f_ok$zone_fermee[0L, ]
  f_sans_cle <- f_ok; f_sans_cle$zone_fermee$sexe <- NULL
  r_ok <- appel(f_ok)
  tous(list(
    ok = !inherits(r_ok, "error") && identical(r_ok$zone_fermee_experience,
      data.frame(comparaison = "c", sexe = NA_character_, methode = "fabriquee", age_raccordement = 62L, age_fin_table = 62L,
                 stringsAsFactors = FALSE)),
    nul = erreur_prog(appel(f_nul)),
    autre_segment = erreur_prog(appel(f_autre)),
    zone_vide = erreur_prog(appel(f_vide)),
    colonne_cle_absente = erreur_prog(appel(f_sans_cle))))
})
verifier("T9 aucune table refusée parce qu'elle n'est pas fermée (M887) : TH 00-02, TGH05 et table d'expérience non fermée admises ; aucune occurrence de comparaison_table_non_fermee dans R/ (grep)", {
  l <- unlist(lapply(list.files(file.path(RACINE, "R"), pattern = "[.]R$", full.names = TRUE), readLines, warn = FALSE))
  !is.null(XE) && !any(grepl("comparaison_table_non_fermee", l, fixed = TRUE))
})

# --- E. rapport figé (ADR 0023, point 8) ----------------------------------------

html <- function(x) { h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"; h }
# Échappement de echapper_html() (R/rapport.R) : &, <, > et guillemet droit.
esc <- function(t) gsub("\"", "&quot;", gsub(">", "&gt;", gsub("<", "&lt;", gsub("&", "&amp;", t, fixed = TRUE), fixed = TRUE), fixed = TRUE), fixed = TRUE)
M <- tablexp:::MENTIONS_RAPPORT
H0 <- html(X0); HE <- html(XE)
# Texte de la mention retirée par #524 (ADR 0023, point 8.2) : littéral, la
# constante MENTIONS_RAPPORT$table_comparaisons n'existe plus.
TEXTE_RETIRE <- esc("Comparaisons (E2.17) : non produites par cette version.")
verifier("T11 rapport : section etape_comparaison après table_finale et avant rejeu ; « non demandée par le plan » sans l'étape ; titre « Table finale » ; plus aucune mention « comparaisons non produites »", {
  s <- tablexp:::SECTIONS_RAPPORT$section
  tous(list(
    place = identical(match("etape_comparaison", s), match("table_finale", s) + 1L) &&
      identical(match("rejeu", s), match("etape_comparaison", s) + 1L),
    absente = grepl("Étape « comparaison » : non demandée par le plan (chemin etapes/comparaison absent de l'objet).", H0,
                    fixed = TRUE),
    titre = identical(tablexp:::SECTIONS_RAPPORT$titre[match("table_finale", s)], "Table finale"),
    retiree = !grepl(TEXTE_RETIRE, H0, fixed = TRUE) && !grepl(TEXTE_RETIRE, HE, fixed = TRUE)))
})
verifier("T11 rapport : qx en structure seule (CHEMINS_STRUCTURE_SEULE ; ligne etapes/comparaison/resultat/qx citée sans valeurs) ; mentions de portée, rente viagère, informative, ordre, R1, qx, convention d'âge, statuts ; mentions par ligne : décalages appliqués (aucune), sexe non concordant M-a et M-b mot pour mot ; ni importée ni table unique ; table d'expérience non fermée (XE) et fermée (XF)", {
  tous(list(
    structure = "etapes/comparaison/resultat/qx" %in% tablexp:::CHEMINS_STRUCTURE_SEULE &&
      grepl("etapes/comparaison/resultat/qx", HE, fixed = TRUE),
    fixes = all(vapply(c("comparaison_portee", "comparaison_rente_viagere", "comparaison_informative", "comparaison_ordre",
                         "comparaison_r1", "comparaison_qx_structure", "comparaison_convention_age", "comparaison_statuts"),
                       function(k) grepl(esc(M[[k]]), HE, fixed = TRUE), NA)),
    ma = grepl(paste0("Comparaison &quot;H_rente&quot;, table de comparaison de clé &quot;tgf&quot;, sexe lu dans la table &quot;F&quot; : ",
                      esc("table de comparaison d'un autre sexe que le segment : elle est désignée pour les contrats de rente viagère concernant les assurés de l'autre sexe (arrêté du 1er août 2006, art. 2)")),
               HE, fixed = TRUE),
    mb = grepl(esc("table de comparaison d'un autre sexe que le segment : elle est désignée pour les contrats autres que de rente viagère concernant les assurés de l'autre sexe (arrêté du 20 décembre 2005, art. 5)"),
               HE, fixed = TRUE),
    sans = !grepl(esc(M[["comparaison_decalages_non_appliques"]]), HE, fixed = TRUE) &&
      !grepl(esc(M[["comparaison_importee"]]), HE, fixed = TRUE) && !grepl(esc(M[["comparaison_table_unique"]]), HE, fixed = TRUE),
    fermee = !grepl(esc(M[["comparaison_non_fermee"]]), html(XF), fixed = TRUE) &&
      grepl(esc(M[["comparaison_non_fermee"]]), HE, fixed = TRUE)))
})
verifier("rapport : etapes/comparaison/resultat/zone_fermee_experience restituée en entier (#434) : hors de CHEMINS_STRUCTURE_SEULE ; table de colonnes (légende data.frame, 2 lignes, 5 colonnes) sous XF ; ligne NULL sous XE (table d'expérience non fermée)", {
  HF <- html(XF)
  ch <- "etapes/comparaison/resultat/zone_fermee_experience"
  tous(list(
    entier = !ch %in% tablexp:::CHEMINS_STRUCTURE_SEULE,
    xf = grepl(paste0("<caption><code>", ch, "</code> : data.frame ; lignes : 2 ; colonnes : 5</caption>"), HF, fixed = TRUE),
    xe = grepl(paste0("<tr><td>", ch, "</td><td>NULL</td><td>0</td>"), HE, fixed = TRUE) &&
      !grepl(paste0("<caption><code>", ch, "</code>"), HE, fixed = TRUE)))
})
verifier("T7 mentions par ligne (texte mot pour mot) : décalages non appliqués sous autre_cas_de_vie ; sexe non concordant d'une table importée (M-c) ; table importée « déclarée non homologuée »", {
  k <- modifier(COMP, comparaison = c("vie", "rente"), nature = c("autre_cas_de_vie", "rente_viagere"), sexe_table = c("H", "F"),
                cle_sexe = c("F", "F"))
  h <- html(construire(plan_c(k)))
  grepl(paste0("Comparaison &quot;vie&quot;, table de comparaison de clé &quot;cmp&quot;, sexe lu dans la table &quot;H&quot; : ",
               esc("décalages d'âge de A132-18, huitième alinéa, non appliqués ; comparaison informative")), h, fixed = TRUE) &&
    grepl(paste0("Comparaison &quot;vie&quot;, table de comparaison de clé &quot;cmp&quot;, sexe lu dans la table &quot;H&quot; : ",
                 esc("table de comparaison déclarée d'un autre sexe que le segment")), h, fixed = TRUE) &&
    !grepl(paste0("Comparaison &quot;rente&quot;, table de comparaison de clé &quot;cmp&quot;, sexe lu dans la table &quot;F&quot; : ",
                  esc("table de comparaison déclarée d'un autre sexe que le segment")), h, fixed = TRUE) &&
    grepl(esc(M[["comparaison_importee"]]), h, fixed = TRUE)
})
verifier("T11 bis mentions comparaison_conjonction (une valeur TRUE de la colonne conjonction : XE, conjonction du segment H, mention émise avec son texte : informative pour une table d'expérience d'un sexe, état de l'ordre agrégé, marque R1) et comparaison_synthetique (une table de statut synthetique), mot pour mot ; absentes sinon", {
  t_syn <- table_reference(data.frame(age = rep(30:105, 2L), sexe = rep(c("H", "F"), each = 76L),
                                      qx = c(q_ref(1.5)[31:106], q_ref(0.9)[31:106]), stringsAsFactors = FALSE),
                           "comparaison simulée", "synthetique", "valeurs écrites dans tests/unitaires/test_comparaison.R",
                           parametres = list(loi = "Gompertz-Makeham", facteurs = c(1.5, 0.9)))
  hs <- html(construire(plan_c(), tables = list(tv = T_HF, cmp = t_syn)))
  h0 <- html(construire(plan_c()))
  tous(list(
    conjonction = grepl(esc(M[["comparaison_conjonction"]]), HE, fixed = TRUE) &&
      !grepl(esc(M[["comparaison_conjonction"]]), h0, fixed = TRUE),
    segment_h = local({
      cp <- XE$etapes$comparaison$resultat$comparaisons
      any(cp$conjonction) && all(cp$sexe[cp$conjonction] == "H")
    }),
    texte = identical(M[["comparaison_conjonction"]], paste0(
      "Conjonction (colonne conjonction de etapes/comparaison/resultat/comparaisons ; lignes de porteur conjonction) : ",
      "maximum des facteurs de rente par cellule et minimum des q_x par âge sous les natures en cas de vie, l'inverse ",
      "sous la nature décès, chacun avec la ligne de comparaison qui l'atteint (clé de table, sexe lu et décalages : ",
      "colonnes table_extremum, sexe_table_extremum et decalages_extremum de etapes/comparaison/resultat/qx et de ",
      "etapes/comparaison/resultat/ecarts) ; le facteur de la conjonction est l'extremum des ",
      "facteurs, jamais le facteur de q_x extrêmes ; sans verdict : pour une table d'expérience sans distinction de ",
      "sexe, aucun texte ne désigne la table appropriée d'une table certifiée non sexuée ; pour une table ",
      "d'expérience d'un sexe, la conjonction est informative. L'état de l'ordre de la conjonction agrège, âge par ",
      "âge, les états des comparaisons deux à deux : rupture si l'un est en rupture, sinon ordre si l'un est en ",
      "ordre, sinon sans valeur ; sa marque « q = 1 implicite (R1) » vient des seules comparaisons deux à deux qui ",
      "déterminent cet état, non de la ligne qui atteint l'extremum des q_x.")) &&
      grepl(paste0("son facteur est la rente tronquée au dernier âge à valeur (âge qui suit le dernier q_x de la ",
                   "table, dont la survie est connue), terme compris,"), M[["comparaison_r1"]], fixed = TRUE),
    synthetique = grepl(esc(M[["comparaison_synthetique"]]), hs, fixed = TRUE) &&
      !grepl(esc(M[["comparaison_synthetique"]]), HE, fixed = TRUE) && !grepl(esc(M[["comparaison_importee"]]), hs, fixed = TRUE),
    rapport_na = grepl(esc("Le rapport des facteurs n'est pas défini quand le facteur de la table de comparaison est nul (NA)."),
                       HE, fixed = TRUE)))
})
# Mentions des comparaisons de nature rente viagère (décisions du mainteneur
# du 10/12/2026, M891 à M893, M897 ; textes de regulatory-approfondi visés par
# actuary et regulatory ; parenthèse sur la table d'expérience sans distinction
# de sexe : rédaction de regulatory, prise d'acte du mainteneur du 11/12/2026,
# M901) : valeurs écrites à la main (textes, choix). Une
# mention de ligne cite la clé naturelle de la ligne (constat F1 de la revue
# finale) : comparaison, clé de table, sexe lu, décalages s'ils sont appliqués.
ligne_h <- function(comparaison, cle, sexe, texte, decalages = NULL)
  paste0("Comparaison &quot;", comparaison, "&quot;, table de comparaison de clé &quot;", cle,
         "&quot;, sexe lu dans la table &quot;", sexe, "&quot;",
         if (!is.null(decalages)) paste0(", décalages appliqués &quot;", esc(decalages), "&quot;"), " : ", esc(texte))
verifier("mentions rente viagère (texte mot pour mot, M891 à M893, M897) : comparaison_rente_viagere, comparaison_provisions, comparaison_table_unique et les quatre mentions de ligne comparaison_rente_*", {
  tous(list(
    a = identical(M[["comparaison_rente_viagere"]], paste0(
      "Comparaisons de nature rente viagère (temporaire comprise) au domaine des tarifs (colonne domaine de ",
      "etapes/comparaison/resultat/comparaisons) : la comparaison à une table de comparaison désignée pour les ",
      "contrats de rente viagère (valeur rente_viagere_2006 de la colonne designation_sexe de ",
      "etapes/comparaison/resultat/tables : arrêté du 1er août 2006, art. 2), hors des lignes où la colonne ",
      "sexe_concordant vaut FALSE, est une pièce du contrôle de la règle des rentes viagères (A132-18, neuvième ",
      "alinéa), dont l'appréciation reste au certificateur ; pour une table d'expérience sans distinction de sexe ",
      "(colonne sexe_concordant alors sans valeur, comme pour une table de comparaison sans distinction de sexe), ",
      "aucun texte ne désigne la table appropriée d'une table certifiée non sexuée, et la comparaison à chaque ",
      "table déclarée est restituée sans verdict ; toute autre ",
      "table de ces comparaisons porte sa propre mention. La règle exclut les contrats relevant du chapitre III ",
      "du titre IV du livre Ier du code des assurances, comme, pour le même objet, A223-8 du code de la mutualité ",
      "(contrats relevant du chapitre II bis du titre II du livre II) et A932-3-11 du code de la sécurité sociale ",
      "(contrats relevant de la section 9 du II du titre III du livre IX).")),
    b = identical(M[["comparaison_provisions"]], paste0(
      "Comparaisons de nature rente viagère au domaine « provisions » (colonne domaine de ",
      "etapes/comparaison/resultat/comparaisons) : âges atteints, générations et taux de provisionnement ",
      "déclarés, pour des rentes en cours de service jusqu'à la fin de la table d'expérience (son âge de fin de ",
      "table si elle est fermée, sinon son dernier âge à valeur sous la convention R1), borne choisie par ",
      "l'outil, aucun texte ne fixant les âges du plancher sur les provisions. Une inégalité des facteurs établie ",
      "aux âges d'entrée et au taux du tarif ne se transporte pas aux âges atteints et au taux de ",
      "provisionnement des rentes en cours de service ; l'ordre des q_x le long d'une génération, tenu à partir ",
      "d'un âge, est une condition suffisante (résultat exact) de l'inégalité des facteurs à tout âge atteint ",
      "qui l'égale ou le suit et à tout taux, non nécessaire aux taux déclarés. A223-8 du code de la mutualité ",
      "et A932-3-11 du code de la sécurité sociale écrivent le plancher des rentes viagères pour « les tarifs et ",
      "les provisions techniques », A932-3-11 en le rapportant aux « tables par sexe appropriées », à ",
      "l'exception, respectivement, des contrats relevant du chapitre II bis du titre II du livre II et de la ",
      "section 9 du II du titre III du livre IX ; A132-18, neuvième alinéa, ne vise que le tarif. Pour une ",
      "mutuelle ou union qui relève de A223-8, ou une institution de prévoyance ou union qui relève de ",
      "A932-3-11, le facteur pur à l'âge atteint et au taux de provisionnement étant la provision pure d'une ",
      "unité de rente viagère immédiate sur une tête, sans réversion ni annuités garanties, sous la convention ",
      "de paiement restituée, la comparaison à une table désignée pour les contrats de rente viagère (valeur ",
      "rente_viagere_2006 de la colonne designation_sexe de etapes/comparaison/resultat/tables), hors des ",
      "lignes où la colonne sexe_concordant vaut FALSE, est une pièce du contrôle de ce plancher sur les ",
      "provisions techniques, aux seules cellules déclarées et sous la borne choisie par l'outil ; pour une ",
      "rente temporaire ou à annuités garanties, l'ordre des q_x en tient lieu, comme condition suffisante ",
      "(résultat exact), non nécessaire, et pour une rente réversible, l'ordre des q_x, dans le même sens, de la ",
      "comparaison de chacune des deux têtes, sous une même loi de dépendance des deux têtes pour les deux ",
      "tables (indépendance comprise) ; pour une table d'expérience sans distinction de sexe (colonne ",
      "sexe_concordant alors sans valeur, comme pour une table de comparaison sans distinction de sexe), la ",
      "comparaison à chaque table déclarée est restituée sans verdict ; l'outil ",
      "ne connaît pas la nature de l'organisme, que le plan ne déclare pas. Pour les entreprises d'assurance, la ",
      "lecture du règlement ANC n° 2015-11, art. 142-4 (tables homologuées seules, ou aussi une table ",
      "certifiée), n'est pas tranchée, et la comparaison ne la tranche pas ; l'appréciation reste au ",
      "certificateur.")),
    c = identical(M[["comparaison_table_unique"]], paste0(
      "Table de comparaison à règle propre table_unique (colonne regle_comparaison de ",
      "etapes/comparaison/resultat/tables) : admise pour la seule nature rente viagère et le seul domaine des ",
      "tarifs ; pour les contrats conclus dans les conditions prévues à l'article L. 911-1 du code de la sécurité ",
      "sociale, elle est une table admise pour le tarif, par dérogation au quatrième alinéa de A132-18 ",
      "(A132-18-1), sous deux lectures : (i) lecture littérale, elle n'est pas une table « mentionnée au a » et ",
      "n'entre pas dans le plancher du neuvième alinéa de A132-18 ; (ii) lecture finaliste, elle tient lieu, ",
      "pour ces contrats, des tables appropriées mentionnées au a dans ce plancher.")),
    d_tu = identical(M[["comparaison_rente_table_unique"]], paste0(
      "table à règle propre table_unique : pièce du contrôle de la règle des rentes viagères sous la lecture ",
      "(ii), pour les seuls contrats conclus dans les conditions prévues à l'article L. 911-1 du code de la ",
      "sécurité sociale ; comparaison informative sous la lecture (i) ; l'outil ne tranche pas entre ces ",
      "lectures (mention de la règle propre table_unique)")),
    d_2005 = identical(M[["comparaison_rente_autres_contrats_2005"]], paste0(
      "table désignée pour les contrats autres que de rente viagère (arrêté du 20 décembre 2005, art. 5) : elle ",
      "n'est pas une des tables appropriées aux contrats de rente viagère ; comparaison informative")),
    d_sans = identical(M[["comparaison_rente_sans_designation"]], paste0(
      "table embarquée qu'aucun acte retenu par l'outil ne désigne pour les contrats de rente viagère : elle ",
      "n'est pas une des tables appropriées aux contrats de rente viagère ; comparaison informative")),
    d_nh = identical(M[["comparaison_rente_non_homologuee"]], paste0(
      "table déclarée non homologuée (statut importee ou synthetique) : l'outil ne la tient pas pour une des ",
      "tables appropriées mentionnées au a ; comparaison informative"))))
})
verifier("mentions rente viagère (complétude, M897) : chaque valeur de DESIGNATIONS_SEXE autre que DESIGNATION_RENTE_VIAGERE (rente_viagere_2006) a sa clé comparaison_rente_<valeur> dans MENTIONS_RAPPORT", {
  d <- tablexp:::DESIGNATIONS_SEXE; r <- tablexp:::DESIGNATION_RENTE_VIAGERE
  autres <- setdiff(d, r)
  manquantes <- autres[!paste0("comparaison_rente_", autres) %in% names(M)]
  tous(list(
    valeur = identical(r, "rente_viagere_2006") && r %in% d && length(autres) >= 1L,
    cles = if (length(manquantes)) paste("sans clé :", paste(manquantes, collapse = ", ")) else TRUE))
})
verifier("mentions rente viagère (choix par domaine, M891, M893) : tarif seul -> comparaison_rente_viagere sans comparaison_provisions ; provisions seul -> comparaison_provisions sans comparaison_rente_viagere, et mention de ligne comparaison_rente_non_homologuee de la table importée (M897, quel que soit le domaine) ; les deux domaines -> les deux mentions", {
  a <- esc(M[["comparaison_rente_viagere"]]); b <- esc(M[["comparaison_provisions"]])
  prov <- modifier(COMP, domaine = c("provisions", "provisions"), cellules_tarif = "aucune", cellules_provisions = "ages",
                   ages_provisions = 70, taux_provisions = 0.01, durees = numeric(0))
  prov[c("ages_tarif", "taux_tarif")] <- NULL
  prov <- prov[intersect(tablexp:::PARAMETRES_ETAPES$comparaison$parametre, names(prov))]
  deux <- modifier(COMP, domaine = c("tarif", "provisions"), cellules_provisions = "ages", ages_provisions = 70,
                   taux_provisions = 0.01)
  deux <- deux[intersect(tablexp:::PARAMETRES_ETAPES$comparaison$parametre, names(deux))]
  ht <- html(X1); hp <- html(construire(plan_c(prov))); hd <- html(construire(plan_c(deux)))
  tous(list(
    tarif = grepl(a, ht, fixed = TRUE) && !grepl(b, ht, fixed = TRUE),
    provisions = grepl(b, hp, fixed = TRUE) && !grepl(a, hp, fixed = TRUE),
    ligne_provisions = grepl(ligne_h("H_rente", "cmp", "H", M[["comparaison_rente_non_homologuee"]]), hp, fixed = TRUE) &&
      grepl(ligne_h("F_rente", "cmp", "F", M[["comparaison_rente_non_homologuee"]]), hp, fixed = TRUE),
    deux = grepl(a, hd, fixed = TRUE) && grepl(b, hd, fixed = TRUE)))
})
verifier("mentions de ligne rente viagère (M897), une comparaison par table (segment H, tarif) : table unique 2024 -> comparaison_rente_table_unique ; TGH05 (rente_viagere_2006) -> aucune ; TH 00-02 (autres_contrats_2005) et TD 88-90 (sans désignation) -> leur mention ; importée et synthétique -> comparaison_rente_non_homologuee ; texte C écrit ; mentions de ligne après C, dans l'ordre des lignes de tables", {
  t_syn <- table_reference(data.frame(age = rep(30:105, 2L), sexe = rep(c("H", "F"), each = 76L),
                                      qx = c(q_ref(1.5)[31:106], q_ref(0.9)[31:106]), stringsAsFactors = FALSE),
                           "comparaison simulée", "synthetique", "valeurs écrites dans tests/unitaires/test_comparaison.R",
                           parametres = list(loi = "Gompertz-Makeham", facteurs = c(1.5, 0.9)))
  cles <- c("tu", "tgh", "th", "td", "cmp", "syn")
  k <- list(comparaison = paste0("c_", cles), cle_sexe = rep("H", 6L), cle_segment = character(0),
            nature = rep("rente_viagere", 6L), domaine = rep("tarif", 6L), table = cles,
            sexe_table = c("ensemble", "H", "H", "ensemble", "H", "H"), decalages = rep("aucun", 6L),
            cellules_tarif = "ages_annees_effet", ages_tarif = c(60, 65), taux_tarif = 0.02, annees_effet = 2025,
            cellules_provisions = "aucune", convention_paiement = "echu", durees = 10,
            methode_fermeture_comparaison = "aucune")
  tb <- c(EMB[c("tv", "tu", "tgh", "th")], list(td = table_embarquee("TD 88-90"), cmp = T_CMP, syn = t_syn))
  x <- construire(plan_c(k), tables = tb)
  if (inherits(x, "refus_tablexp")) return(conditionMessage(x))
  h <- html(x)
  attendues <- c(ligne_h("c_tu", "tu", "ensemble", M[["comparaison_rente_table_unique"]]),
                 ligne_h("c_th", "th", "H", M[["comparaison_rente_autres_contrats_2005"]]),
                 ligne_h("c_td", "td", "ensemble", M[["comparaison_rente_sans_designation"]]),
                 ligne_h("c_cmp", "cmp", "H", M[["comparaison_rente_non_homologuee"]]),
                 ligne_h("c_syn", "syn", "H", M[["comparaison_rente_non_homologuee"]]))
  pos <- vapply(attendues, function(t) regexpr(t, h, fixed = TRUE)[[1L]], 0L, USE.NAMES = FALSE)
  tb_r <- x$etapes$comparaison$resultat$tables
  tous(list(
    proprietes = identical(tb_r$regle_comparaison, c("table_unique", NA, NA, NA, NA, NA)) &&
      identical(tb_r$designation_sexe, c(NA, "rente_viagere_2006", "autres_contrats_2005", NA, NA, NA)) &&
      identical(tb_r$statut, c(rep("embarquee", 4L), "importee", "synthetique")),
    lignes = all(pos > 0L) && !is.unsorted(pos),
    apres_c = all(pos > regexpr(esc(M[["comparaison_table_unique"]]), h, fixed = TRUE)[[1L]]) &&
      grepl(esc(M[["comparaison_table_unique"]]), h, fixed = TRUE),
    tgh = !grepl("Comparaison &quot;c_tgh&quot;", h, fixed = TRUE),
    a = grepl(esc(M[["comparaison_rente_viagere"]]), h, fixed = TRUE) &&
      !grepl(esc(M[["comparaison_provisions"]]), h, fixed = TRUE)))
})
verifier("mentions de ligne rente viagère (M897) : place avant les lignes de décalages non appliqués et de sexe non concordant ; table importée de l'autre sexe en rente viagère (r) : ligne comparaison_rente_non_homologuee puis ligne de sexe ; autre_cas_de_vie sans décalage (v) : ligne de décalages entre les deux", {
  k <- modifier(COMP, comparaison = c("r", "v"), cle_sexe = c("H", "H"), nature = c("rente_viagere", "autre_cas_de_vie"),
                table = c("cmp", "cmp"), sexe_table = c("F", "H"))
  x <- construire(plan_c(k))
  if (inherits(x, "refus_tablexp")) return(conditionMessage(x))
  h <- html(x)
  p <- vapply(c(ligne_h("r", "cmp", "F", M[["comparaison_rente_non_homologuee"]]),
                ligne_h("v", "cmp", "H", M[["comparaison_decalages_non_appliques"]]),
                ligne_h("r", "cmp", "F", M[["comparaison_sexe_sans_designation"]])),
              function(t) regexpr(t, h, fixed = TRUE)[[1L]], 0L, USE.NAMES = FALSE)
  tous(list(
    sexe = identical(x$etapes$comparaison$resultat$tables$sexe_concordant, c(FALSE, TRUE)),
    presentes = all(p > 0L),
    ordre = !is.unsorted(p, strictly = TRUE)))
})
verifier("mentions rente viagère (M891) : table d'expérience sans distinction de sexe (étape table_unique, cle_sexe vide) comparée à la seule TGH05 en rente viagère au domaine tarif, exécutée par construire_table() : sexe_concordant NA ; comparaison_rente_viagere écrite ; aucune mention de ligne ni de sexe", {
  k <- list(comparaison = "u", cle_sexe = character(0), cle_segment = character(0), nature = "rente_viagere",
            domaine = "tarif", table = "tgh", sexe_table = "H", decalages = "aucun", cellules_tarif = "ages_annees_effet",
            ages_tarif = c(60, 65), taux_tarif = 0.02, annees_effet = 2025, cellules_provisions = "aucune",
            convention_paiement = "echu", durees = 10, methode_fermeture_comparaison = "aucune")
  p <- plan_c(k, fermeture = modifier(FERM, age_fin_table = c(110, 110)))
  e <- p$etapes
  p$etapes <- c(e[setdiff(names(e), "comparaison")],
                list(table_unique = list(voie = "combinaison_qx", cle_segment = character(0), poids_hommes = 0.6,
                                         provenance_poids_hommes = "choix de l'entreprise",
                                         effet_structure = "aucune")),
                e["comparaison"])
  x <- tryCatch(construire(p, tables = EMB[c("tv", "tgh")]), refus_tablexp = function(r) r)
  if (inherits(x, "refus_tablexp")) return(paste("plan refusé :", conditionMessage(x)))
  h <- html(x)
  tous(list(
    sans_sexe = !("sexe" %in% x$table$cles) && identical(x$etapes$comparaison$resultat$tables$sexe_concordant, NA),
    a = grepl(esc(M[["comparaison_rente_viagere"]]), h, fixed = TRUE) &&
      !grepl(esc(M[["comparaison_provisions"]]), h, fixed = TRUE),
    sans_ligne = !grepl("Comparaison &quot;u&quot;", h, fixed = TRUE)))
})
# --- E bis. clé naturelle des lignes de comparaison (constat F1 de la revue finale) --
# Deux lignes d'une comparaison peuvent citer la même clé de table et ne
# différer que par sexe_table ou decalages (CLE_LIGNE_COMPARAISON, M885) :
# qx, ordre_synthese, facteurs, esperances et ecarts portent sexe_table et
# decalages après table ; sous la conjonction, qx et ecarts désignent la
# ligne qui atteint l'extremum par table_extremum, sexe_table_extremum et
# decalages_extremum (spécification d'actuary-approfondi, voie (a)).
ELEMENTS_LIGNE <- c("qx", "ordre_synthese", "facteurs", "esperances", "ecarts")
ORDRES_F1 <- list(
  qx = c("porteur", "comparaison", "table", "sexe_table", "decalages", "lecture", "generation", "age", "qx_experience",
         "etat_experience", "qx_comparaison", "age_lu", "etat_comparaison", "ecart", "etat_ordre",
         "r1_implicite_experience", "r1_implicite_comparaison", "table_extremum", "sexe_table_extremum",
         "decalages_extremum", "ex_aequo"),
  ordre_synthese = c("porteur", "comparaison", "table", "sexe_table", "decalages", "lecture", "generation", "age_debut",
                     "dernier_age_ordre", "nombre_ruptures", "premier_age_defaut", "dernier_age_defaut",
                     "age_debut_zone_fermee", "age_fin_table_experience", "ordre_tenu_a_partir_de", "rupture_r1"),
  facteurs = c("porteur", "comparaison", "table", "sexe_table", "decalages", "lecture", "generation", "annee", "age",
               "duree", "taux", "facteur", "dernier_age_valeur", "age_fin_cellules", "survie_derniere", "tronquee"),
  esperances = c("porteur", "comparaison", "table", "sexe_table", "decalages", "lecture", "generation", "annee", "age",
                 "esperance_vie_abregee", "esperance_vie_complete"),
  ecarts = c("porteur", "comparaison", "table", "sexe_table", "decalages", "lecture", "generation", "annee", "age",
             "duree", "taux", "facteur_experience", "facteur_comparaison", "ecart", "rapport", "ordre_fenetre",
             "fenetre_debut", "fenetre_fin", "table_extremum", "sexe_table_extremum", "decalages_extremum", "ex_aequo"))
# Colonnes d'identification d'une ligne de chaque élément (clé naturelle et
# cellule ou âge ; colonne de clé lecture, #529, ADR 0024, point 9.1).
ID_F1 <- list(qx = c(ORDRES_F1$qx[1:7], "age"), ordre_synthese = ORDRES_F1$ordre_synthese[1:7],
              facteurs = ORDRES_F1$facteurs[1:11], esperances = ORDRES_F1$esperances[1:9],
              ecarts = ORDRES_F1$ecarts[1:11])
# Même table TH 00-02, même sexe lu, sans puis avec décalages (segment F,
# autre_cas_de_vie) ; chaque ligne exécutée seule.
TH_F1 <- list(tv = T_HF, th = T_TH)
K_F1 <- modifier(COMP, comparaison = c("F_vie", "F_vie"), cle_sexe = c("F", "F"), nature = rep("autre_cas_de_vie", 2L),
                 table = c("th", "th"), sexe_table = c("H", "H"), decalages = c("aucun", DEC_TH), durees = numeric(0))
seule_f1 <- function(k, i) { for (n in c("comparaison", "cle_sexe", "nature", "domaine", "table", "sexe_table", "decalages"))
  k[[n]] <- k[[n]][i]; k }
X_F1 <- construire(plan_c(K_F1), tables = TH_F1)
lignes_de <- function(d, k) { d <- d[k, , drop = FALSE]; rownames(d) <- NULL; d }
verifier("F1-a (identité exacte) même clé de table TH 00-02, même sexe lu H, décalages « aucun » puis TH 00-02 : (i) aucune ligne en double sur les colonnes d'identification de qx, ordre_synthese, facteurs, esperances et ecarts ; (ii) lignes de chaque ligne de comparaison identical() à celles de la ligne exécutée seule (qx : aux âges de la ligne seule ; âges au-delà sans valeur) ; (iii) ecarts, conjonction : la ligne désignée par (table_extremum, sexe_table_extremum, decalages_extremum) porte le facteur_comparaison de la conjonction ; (iv) rapport : deux paragraphes de sexe distincts, décalages cités sur le seul second", {
  if (inherits(X_F1, "refus_tablexp")) return(conditionMessage(X_F1))
  r <- X_F1$etapes$comparaison$resultat
  seuls <- lapply(1:2, function(i) construire(plan_c(seule_f1(K_F1, i)), tables = TH_F1)$etapes$comparaison$resultat)
  doubles <- vapply(ELEMENTS_LIGNE, function(el) {
    if (!all(ID_F1[[el]] %in% names(r[[el]]))) return(NA)
    anyDuplicated(r[[el]][ID_F1[[el]]]) > 0L
  }, NA)
  identiques <- vapply(ELEMENTS_LIGNE, function(el) all(vapply(1:2, function(i) {
    d <- r[[el]]; s1 <- seuls[[i]][[el]]
    if (!all(c("sexe_table", "decalages") %in% names(d))) return(FALSE)
    a <- lignes_de(d, d$porteur == "table_comparaison" & d$decalages %in% K_F1$decalages[i])
    b <- lignes_de(s1, s1$porteur == "table_comparaison")
    # qx : grille d'âges des lignes deux à deux d'une comparaison à plusieurs
    # lignes prolongée jusqu'au dernier âge de la plus longue (mesuré : 3 âges
    # de plus, 111 à 113, pour la ligne sans décalages), sans valeur.
    sup <- if (el == "qx") !(a$age %in% b$age) else rep(FALSE, nrow(a))
    nrow(a) > 0L && identical(lignes_de(a, !sup), b) &&
      all(a$etat_ordre[sup] == "sans_valeur") && all(is.na(a$qx_comparaison[sup]))
  }, NA)), NA)
  e <- r$ecarts
  ec <- e[e$porteur %in% "conjonction", ]
  cellule <- c("generation", "annee", "age", "duree", "taux")
  designee <- if (!all(c("sexe_table_extremum", "decalages_extremum") %in% names(ec)) || !nrow(ec)) FALSE else
    all(vapply(seq_len(nrow(ec)), function(z) {
      k <- which(e$porteur == "table_comparaison" & e$table == ec$table_extremum[z] &
                   e$sexe_table == ec$sexe_table_extremum[z] & e$decalages == ec$decalages_extremum[z] &
                   vapply(seq_len(nrow(e)), function(w) identical(unname(as.list(e[w, cellule])), unname(as.list(ec[z, cellule]))), NA))
      length(k) == 1L && identical(e$facteur_comparaison[k], ec$facteur_comparaison[z])
    }, NA))
  h <- html(X_F1)
  t_sexe <- M[["comparaison_sexe_autres_contrats_2005"]]
  p1 <- ligne_h("F_vie", "th", "H", t_sexe); p2 <- ligne_h("F_vie", "th", "H", t_sexe, decalages = DEC_TH)
  tous(list(
    doubles = if (any(is.na(doubles) | doubles)) paste("en double ou colonnes absentes :", paste(ELEMENTS_LIGNE[is.na(doubles) | doubles], collapse = ", ")) else TRUE,
    identiques = if (!all(identiques)) paste("différent de la ligne seule :", paste(ELEMENTS_LIGNE[!identiques], collapse = ", ")) else TRUE,
    designee = designee,
    rapport = p1 != p2 && identical(lengths(regmatches(h, gregexpr(p1, h, fixed = TRUE))), 1L) &&
      grepl(p2, h, fixed = TRUE)))
})
verifier("F1-b (valeur calculée à la main, cas M871) table d'expérience sans distinction de sexe (étape table_unique) face à la table importée cmp lue aux sexes H et F, une seule comparaison de rente viagère : deux lignes table_comparaison d'ordre_synthese, sexe_table H et F ; conjonction des q_x : sexe_table_extremum celui de la ligne dont qx_comparaison égale la conjonction (F : q_ref(0,9) < q_ref(1,5), minimum sous rente viagère) ; deux paragraphes comparaison_rente_non_homologuee, sexe lu « H » et « F » ; aucune mention de sexe", {
  k <- list(comparaison = c("u", "u"), cle_sexe = character(0), cle_segment = character(0),
            nature = rep("rente_viagere", 2L), domaine = rep("tarif", 2L), table = c("cmp", "cmp"),
            sexe_table = c("H", "F"), decalages = rep("aucun", 2L), cellules_tarif = "ages", ages_tarif = c(60, 65),
            taux_tarif = 0.02, cellules_provisions = "aucune", convention_paiement = "echu", durees = 10,
            methode_fermeture_comparaison = "aucune")
  p <- plan_c(k, fermeture = modifier(FERM, age_fin_table = c(110, 110)))
  e <- p$etapes
  p$etapes <- c(e[setdiff(names(e), "comparaison")],
                list(table_unique = list(voie = "combinaison_qx", cle_segment = character(0), poids_hommes = 0.6,
                                         provenance_poids_hommes = "choix de l'entreprise",
                                         effet_structure = "aucune")),
                e["comparaison"])
  x <- tryCatch(construire(p), refus_tablexp = function(r) r)
  if (inherits(x, "refus_tablexp")) return(paste("plan refusé :", conditionMessage(x)))
  r <- x$etapes$comparaison$resultat
  s <- r$ordre_synthese; q <- r$qx
  if (!all(c("sexe_table", "sexe_table_extremum") %in% c(names(s), names(q)))) return("colonnes sexe_table ou sexe_table_extremum absentes")
  qc <- q[q$porteur == "conjonction" & !is.na(q$table_extremum), ]
  extremum <- vapply(seq_len(nrow(qc)), function(z) {
    k <- which(q$porteur == "table_comparaison" & q$age == qc$age[z] & q$sexe_table == qc$sexe_table_extremum[z])
    length(k) == 1L && identical(q$qx_comparaison[k], qc$qx_comparaison[z])
  }, NA)
  h <- html(x)
  sexes_m <- unlist(M[grep("^comparaison_sexe_", names(M))])
  tous(list(
    sans_sexe = !("sexe" %in% x$table$cles) && identical(r$tables$sexe_concordant, c(NA, NA)),
    synthese = identical(s$sexe_table[s$porteur == "table_comparaison"], c("H", "F")) &&
      identical(s$table[s$porteur == "table_comparaison"], c("cmp", "cmp")),
    extremum = nrow(qc) > 0L && all(extremum) && identical(unique(qc$sexe_table_extremum), "F"),
    paragraphes = grepl(ligne_h("u", "cmp", "H", M[["comparaison_rente_non_homologuee"]]), h, fixed = TRUE) &&
      grepl(ligne_h("u", "cmp", "F", M[["comparaison_rente_non_homologuee"]]), h, fixed = TRUE),
    aucune_sexe = !any(vapply(sexes_m, function(t) grepl(esc(t), h, fixed = TRUE), NA))))
})
verifier("F1-c (valeur calculée à la main) ex aequo entre deux lignes de même clé de table : table importée « z » aux sexes H et F de q identiques, lignes sexe_table F puis H : conjonction (qx et ecarts) table_extremum « z », sexe_table_extremum « F » (première ligne du plan), decalages_extremum « aucun », ex_aequo TRUE", {
  q <- c(0.05, 0.6, 0.6)
  tz <- table_reference(data.frame(age = rep(60:62, 2L), sexe = rep(c("H", "F"), each = 3L), qx = c(q, q)),
                        "Z", "importee", "écrite à la main")
  p <- modifier(p_fab(c("z", "z")), sexe_table = c("F", "H"))
  r <- CC(finale_fab(c(0.1, 0.1, 0.1), 60), list(z = tz), list(), list(z = tablexp:::element_table_fiche(tz)), NULL, p,
          "dernier_anniversaire")$resultat
  qc <- r$qx[r$qx$porteur == "conjonction" & !is.na(r$qx$table_extremum), ]
  ec <- r$ecarts[r$ecarts$porteur == "conjonction", ]
  ok <- function(d) nrow(d) > 0L && all(d$table_extremum == "z") && identical(unique(d$sexe_table_extremum), "F") &&
    identical(unique(d$decalages_extremum), "aucun") && all(d$ex_aequo)
  tous(list(qx = isTRUE(ok(qc)), ecarts = isTRUE(ok(ec))))
})
# Invariants sur trois résultats : XE (conjonction, décalages), X_F1 (même
# clé de table) et X1 (sans conjonction).
verifier("F1-d (invariants de type et de NA) sexe_table et decalages character dans les cinq éléments, NA exactement sous les porteurs table_experience et conjonction, sinon identical() aux colonnes de tables de la ligne ; « aucun » recopié ; colonnes d'extremum de qx et ecarts character, NA ensemble, renseignées exactement sur les lignes de conjonction dont table_extremum l'est, et désignant une ligne de tables", {
  un <- function(r, nom) {
    tb <- r$tables
    cle_tb <- paste(tb$comparaison, tb$table, tb$sexe_table, tb$decalages, sep = "\r")
    res <- vapply(ELEMENTS_LIGNE, function(el) {
      d <- r[[el]]
      if (!all(c("sexe_table", "decalages") %in% names(d))) return(FALSE)
      tc <- d$porteur == "table_comparaison"
      base <- is.character(d$sexe_table) && is.character(d$decalages) &&
        identical(is.na(d$sexe_table), !tc) && identical(is.na(d$decalages), !tc) && identical(is.na(d$table), !tc) &&
        all(paste(d$comparaison, d$table, d$sexe_table, d$decalages, sep = "\r")[tc] %in% cle_tb)
      if (!el %in% c("qx", "ecarts")) return(base)
      if (!all(c("sexe_table_extremum", "decalages_extremum") %in% names(d))) return(FALSE)
      na3 <- cbind(is.na(d$table_extremum), is.na(d$sexe_table_extremum), is.na(d$decalages_extremum))
      renseigne <- !na3[, 1L]
      base && is.character(d$sexe_table_extremum) && is.character(d$decalages_extremum) &&
        all(na3[, 1L] == na3[, 2L] & na3[, 1L] == na3[, 3L]) && !any(renseigne & d$porteur != "conjonction") &&
        all(paste(d$comparaison, d$table_extremum, d$sexe_table_extremum, d$decalages_extremum, sep = "\r")[renseigne] %in% cle_tb)
    }, NA)
    if (all(res)) TRUE else paste(nom, ":", paste(ELEMENTS_LIGNE[!res], collapse = ", "))
  }
  tous(list(xe = un(RE, "XE"), f1 = un(X_F1$etapes$comparaison$resultat, "X_F1"), x1 = un(R1_, "X1"),
            aucun = "aucun" %in% RE$qx$decalages && DEC_TH %in% RE$qx$decalages))
})
verifier("F1-e (valeur écrite à la main) ordre exact des colonnes de qx (21), ordre_synthese (16), facteurs (16), esperances (11) et ecarts (22) : sexe_table et decalages juste après table, lecture juste après decalages (#529) ; etat_comparaison après age_lu (qx) ; colonnes d'extremum après table_extremum", {
  k <- vapply(ELEMENTS_LIGNE, function(el) identical(names(RE[[el]]), ORDRES_F1[[el]]), NA)
  tous(list(ordres = if (all(k)) TRUE else paste("ordre différent :", paste(ELEMENTS_LIGNE[!k], collapse = ", ")),
            longueurs = identical(lengths(ORDRES_F1, use.names = FALSE), c(21L, 16L, 16L, 11L, 22L))))
})
verifier("T11 aucun nom de table du catalogue écrit dans R/validation.R ni R/rapport.R (grep des noms de DECLARATIONS_TABLES_EMBARQUEES et DECLARATIONS_DECALAGES_EMBARQUES ; ADR 0023, point 12)", {
  noms <- c(tablexp:::DECLARATIONS_TABLES_EMBARQUEES$nom, tablexp:::DECLARATIONS_DECALAGES_EMBARQUES$nom)
  l <- unlist(lapply(file.path(RACINE, "R", c("validation.R", "rapport.R")), readLines, warn = FALSE, encoding = "UTF-8"))
  trouves <- noms[vapply(noms, function(n) any(grepl(n, l, fixed = TRUE)), NA)]
  if (length(trouves)) paste("trouvés :", paste(trouves, collapse = ", ")) else TRUE
})

# --- F. fiche, rejeu, aller-retour (ADR 0023, points 4.2 et 4.4) ------------------

verifier("T12 (identité exacte) aller-retour lire_plan(ecrire_plan()) du plan avec l'étape comparaison, décalages accentués et années d'effet", {
  p <- XE$fiche$plan
  identical(lire_plan(ecrire_plan(p)), p)
})
verifier("T12 (identité exacte) rejouer_fiche() avec comparaison, décalages et bloc validite_usage déclaré : construction identical() hors execution ; fiche relue de son texte ; ligne decalages_age du bilan (ligne 9) « conforme », citant les décalages relus", {
  p <- modifier(plan_c(COMP_EMB), validite_usage = list(date_certification = D_("2026-01-15"),
                                                        echeance_validite = D_("2031-01-15"),
                                                        usage_declare = "tarification"))
  x <- construire(p, tables = EMB[c("tv", "tgh", "tgf", "th")])
  f <- lire_fiche(ecrire_fiche(x$fiche))
  r <- rejouer_fiche(JEU, f, tables_reference = list(tv = T_HF))
  identical(sans_execution(r$construction), sans_execution(x)) && identical(f$decalages_age, x$fiche$decalages_age) &&
    identical(which(r$bilan$controle == "decalages_age"), 9L) &&
    identical(r$bilan$verdict[r$bilan$controle == "decalages_age"], "conforme") &&
    grepl("(relus dans le package)", r$bilan$attendu[r$bilan$controle == "decalages_age"], fixed = TRUE) &&
    !grepl("décalages :", r$bilan$attendu[r$bilan$controle == "decalages_age"], fixed = TRUE) &&
    !grepl("décalages :", r$bilan$lu[r$bilan$controle == "decalages_age"], fixed = TRUE) &&
    startsWith(r$bilan$lu[r$bilan$controle == "decalages_age"], tablexp:::citer_segment(names(f$decalages_age)[1L])) &&
    !grepl("décalages", r$bilan$attendu[r$bilan$controle == "tables_reference"], fixed = TRUE)
})
verifier("T12 rejeu : décalages discordants (catalogue injecté : bande modifiée ; nom absent) -> decalages_embarques_discordants (module construire_table) ; fiche sans decalages_age -> fiche_non_conforme", {
  fd <- XE$fiche$decalages_age
  cat_ <- tablexp:::DECALAGES_EMBARQUES
  modifie <- cat_; l <- modifie[[DEC_TH]]$lignes; l[2L] <- "16,38,-12"; modifie[[DEC_TH]]$lignes <- l
  f <- XE$fiche; f$decalages_age <- NULL
  tous(list(
    bande = controle(refus_de(tablexp:::controler_decalages_rejeu(fd, names(fd), "code", modifie)),
                     "decalages_embarques_discordants", "construire_table", "empreinte"),
    absent = controle(refus_de(tablexp:::controler_decalages_rejeu(fd, names(fd), "code", cat_[names(cat_) != DEC_TH])),
                      "decalages_embarques_discordants", "construire_table"),
    nul = is.null(tablexp:::controler_decalages_rejeu(NULL, character(0), "code")),
    sans_champ = controle(refus_de(rejouer_fiche(JEU, f, tables_reference = list(tv = T_HF))), "fiche_non_conforme",
                          "construire_table", "decalages_age")))
})
verifier("T12 rejeu (contrôle 7 ter, réserve RV1) : ensemble des noms de fiche$decalages_age différent des décalages nommés par le plan -> decalages_embarques_discordants (module construire_table), dans les deux sens : décalage nommé par le plan, fiche$decalages_age NULL ; décalage de la fiche non nommé par le plan (plan sans décalage) ; fiche de construire_table() rejouée sans refus", {
  f_nul <- XE$fiche; f_nul["decalages_age"] <- list(NULL)
  f_trop <- X0$fiche; f_trop$decalages_age <- XE$fiche$decalages_age
  f_trop <- f_trop[names(X0$fiche)]
  r_ok <- rejouer_fiche(JEU, XE$fiche, tables_reference = list(tv = T_HF))
  r_nul <- rejouer_fiche(JEU, X0$fiche, tables_reference = list(tv = T_HF))
  tous(list(
    plan_sans_fiche = controle(refus_de(rejouer_fiche(JEU, f_nul, tables_reference = list(tv = T_HF))),
                               "decalages_embarques_discordants", "construire_table", "decalages_age"),
    fiche_sans_plan = controle(refus_de(rejouer_fiche(JEU, f_trop, tables_reference = list(tv = T_HF))),
                               "decalages_embarques_discordants", "construire_table", "decalages_age"),
    direct = controle(refus_de(tablexp:::controler_decalages_rejeu(XE$fiche$decalages_age, character(0), "code")),
                      "decalages_embarques_discordants", "construire_table"),
    conforme = identical(r_ok$bilan$verdict[r_ok$bilan$controle == "decalages_age"], "conforme"),
    sans_objet = identical(r_nul$bilan$verdict[r_nul$bilan$controle == "decalages_age"],
                           "sans objet (fiche$decalages_age NULL)")))
})

verifier("T12 encodage (constat N-enc d'actuary) : nom de décalage non ASCII en encodage « unknown » dans le plan, sous une locale UTF-8 (plan lu par readLines() sans encoding) : construction rendue, fiche$decalages_age identique à celle de XE, rejeu de cette fiche « conforme » au contrôle decalages_age (enc2utf8() avant le tri par octets) ; sans objet hors locale UTF-8", {
  if (!isTRUE(l10n_info()[["UTF-8"]])) return(TRUE)
  C <- COMP_EMB; d3 <- C$decalages[3L]; Encoding(d3) <- "unknown"; C$decalages[3L] <- d3
  x <- tryCatch(construire(plan_c(C), tables = EMB[c("tv", "tgh", "tgf", "th")]), error = function(e) e)
  if (inherits(x, "condition")) return(FALSE)
  r <- tryCatch(rejouer_fiche(JEU, x$fiche, tables_reference = list(tv = T_HF)), error = function(e) e)
  identical(Encoding(C$decalages[3L]), "unknown") && identical(x$fiche$decalages_age, XE$fiche$decalages_age) &&
    inherits(r, "rejeu") && identical(r$bilan$verdict[r$bilan$controle == "decalages_age"], "conforme")
})

verifier("T12 encodage latin1 (constat M1 d'audit) : nom de décalage marqué latin1 dans le plan, sous toute locale (C comprise) : construction rendue, fiche$decalages_age identique à celle de XE, rejeu « conforme » au contrôle decalages_age (enc2utf8() avant la recherche par nom dans series_comparaison())", {
  C <- COMP_EMB; C$decalages[3L] <- iconv(C$decalages[3L], "UTF-8", "latin1")
  x <- tryCatch(construire(plan_c(C), tables = EMB[c("tv", "tgh", "tgf", "th")]), error = function(e) e)
  if (inherits(x, "condition")) return(FALSE)
  r <- tryCatch(rejouer_fiche(JEU, x$fiche, tables_reference = list(tv = T_HF)), error = function(e) e)
  identical(Encoding(C$decalages[3L]), "latin1") && identical(x$fiche$decalages_age, XE$fiche$decalages_age) &&
    inherits(r, "rejeu") && identical(r$bilan$verdict[r$bilan$controle == "decalages_age"], "conforme")
})

# --- G. contre-vérification hors CI (lifecontingencies ; relevé figé) -------------

RELEVE <- file.path(RACINE, "tests", "contre_verification", "valeurs_comparaison_lifecontingencies.csv")
verifier("contre-vérification (relevé figé de lifecontingencies 1.6.0, R 4.3.3) : e_x, ä_x, a_x viagers et temporaires (TH 00-02, TGH05 génération 1965, TH 00-02 décalée, table unique 2024 génération 1930) égaux à facteur_rente() à 1e-12 en relatif ; en-tête versions", {
  entete <- readLines(RELEVE, n = 4L, encoding = "UTF-8")
  v <- utils::read.csv(RELEVE, comment.char = "#", stringsAsFactors = FALSE, colClasses = c("character", "integer",
                       "character", "numeric", "integer", "character"))
  v$valeur <- as.numeric(v$valeur)
  tgh <- table_embarquee("TGH05"); tu <- table_embarquee("Table unique 2024")
  qd <- local({ a <- tablexp:::qx_decales(T_TH, D_TH, "H", 16:115); a$qx[seq_len(which(is.na(a$qx))[1L] - 1L)] })
  jeux <- list(TH = list(q = T_TH$qx, a0 = 0L), TGH05 = list(q = tgh$qx[tgh$generation == 1965], a0 = min(tgh$age[tgh$generation == 1965])),
               THD = list(q = qd, a0 = 16L), TU1930 = list(q = tu$qx[tu$generation == 1930], a0 = min(tu$age[tu$generation == 1930])))
  e <- vapply(seq_len(nrow(v)), function(k) {
    j <- jeux[[v$jeu[k]]]
    pm <- if (grepl("advance", v$grandeur[k])) "a_echoir" else "echu"
    n <- if (is.na(v$duree[k])) NULL else v$duree[k]
    m <- FR(j$q, j$a0, v$age[k], v$taux[k], pm, duree = n)$valeur[1L, 1L]
    abs(m / v$valeur[k] - 1)
  }, 0)
  grepl("^# R : R version 4.3.3", entete[1L]) && grepl("^# lifecontingencies : 1.6.0", entete[2L]) &&
    nrow(v) == 543L && max(e) <= 1e-12
})
