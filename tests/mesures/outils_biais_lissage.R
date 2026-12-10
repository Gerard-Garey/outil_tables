# -----------------------------------------------------------------------------
#  tests/mesures/outils_biais_lissage.R : constat de simulation du biais de
#  lissage de wh_quadratique aux bords (issue #426, M710 ; specification
#  d'actuary-approfondi, commentaire 7425776614 de #426, etape (3')(a) de
#  B49, sections 1 a 5)
#
#  Fichier en ASCII seul (commentaires compris) : il est charge par
#  sys.source() sous les locales C et UTF-8 ; tout libelle non ASCII s'y
#  ecrit en echappement \uXXXX. Il ne definit que des fonctions et des
#  constantes, n'installe rien et ne tire aucun alea lui-meme (aucun
#  set.seed() ; le seul alea est celui de simuler_portefeuille(), sous la
#  graine locale du jeu). Le package doit etre installe et charge par
#  l'appelant (tests/unitaires/test_biais_lissage_quadratique.R,
#  tests/mesures/constat_biais_lissage_quadratique.R).
#
#  Notation (specification, en-tete) : g table lissee, q loi vraie, q^ =
#  D / E^i taux brut binomial ; H_r = (W_r + h K'K)^-1 W_r pour la
#  replique r, w_r calcule a partir de E^i_r. Decomposition exacte, replique
#  par replique : g_r - q = (H_r - I) q + H_r (q^_r - q).
#
#  Portefeuille et construction (section 1.1) : ceux de R15
#  (tests/reference/outils_reference.R, simuler_reference() et le plan de
#  R15 sans lissage) ; loi du deces : table de la loi k, facteurs H = 1, F =
#  0,6 ; rachat constant 5 %, facteurs 1 ; plan vivant -> deces,
#  segmentation sexe, delai 0, etapes donnees, exposition
#  (dernier_anniversaire, sans annee) et brut (poisson, binomial, 0,95) ;
#  aucune graine dans le plan (aucune etape aleatoire).
#
#  Lois (section 1.2), ages 0 a 120, puis min(f_s q_x, 1) par le simulateur :
#    k = 1 GM    : table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120) ;
#    k = 2 PERKS : q_x = -expm1(-(A + (psi / ln c) (log1p(B c^(x+1) / psi)
#                  - log1p(B c^x / psi)))), A = 2e-4, B = 2,5e-5, c = 1,1,
#                  psi = 0,1 : integrale exacte sur [x, x+1[ de la force
#                  mu(x) = A + B c^x / (1 + B c^x / psi) ; loi stylisee,
#                  non calibree ;
#    k = 3 QUAD  : q_x = 3e-4 + 1,6e-5 (x - 20)^2 (temoin, degre 2).
#
#  Graines (section 2.2 ; plage [22271200 ; 22301199], declaree dans
#  tests/controles/graines_admises.csv) : jeu r de la loi k sous
#  GRAINE_BIAIS_LISSAGE + 10000 (k - 1) + (r - 1), k dans 1:3, r dans
#  1:10000 ; aucune graine de plan. Un meme jeu sert a tous les plans de sa
#  loi (nombres aleatoires communs).
#
#  Statuts (section 6) : (H_r q)/q par replique, identite exacte evaluee par
#  approximation numerique (QR dqrdc2) ; (H - I) q = 0 sous S7 et S8,
#  resultat exact ; sd_asym, calcul exact sous le modele binomial a exposition
#  initiale donnee et a poids traites comme fixes (l'approximation tient a ces
#  hypotheses : E^i non entieres, poids dependant de E^i ; sd_all la mesure) ;
#  frequences, moyennes, medianes : constats de simulation.
# -----------------------------------------------------------------------------

# Seul litteral de la plage dans le depot (specification, section 2.3).
GRAINE_BIAIS_LISSAGE <- 22271200L

# Graine du jeu r de la loi k ; stop() hors de k dans 1:3, r dans 1:10000,
# ou hors de la plage.
graine_biais_lissage <- function(k, r) {
  if (!(is.numeric(k) && length(k) == 1L && k %in% 1:3) || !(is.numeric(r) && length(r) == 1L && r %in% 1:10000))
    stop("graine_biais_lissage() : k entier de 1 a 3 et r entier de 1 a 10000 (plage de graines de #426).", call. = FALSE)
  g <- GRAINE_BIAIS_LISSAGE + 10000L * (as.integer(k) - 1L) + (as.integer(r) - 1L)
  if (g < GRAINE_BIAIS_LISSAGE || g > GRAINE_BIAIS_LISSAGE + 29999L)
    stop("graine_biais_lissage() : graine hors de la plage [22271200 ; 22301199].", call. = FALSE)
  g
}

# --- constantes (specification, sections 1 et 4) --------------------------------
PERIODE_BIAIS_LISSAGE <- list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31"))
PF_BIAIS_LISSAGE <- list(mode = "uniforme", n = 1e5, proportion_hommes = 0.5, age_min = 20, age_max = 75,
                         origine = as.Date("2005-01-01"))
ROLES_BIAIS_LISSAGE <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe",
                         date_naissance = "date_naissance", date_entree = "date_entree",
                         date_sortie = "date_sortie", cause_sortie = "cause_sortie")
FACTEURS_BIAIS_LISSAGE <- c(H = 1, F = 0.6)
PLAGE_BIAIS_LISSAGE <- c(20, 90)
AGES_PLAGE_BIAIS_LISSAGE <- 20:90
AGES_RESTITUES_BIAIS_LISSAGE <- c(20L, 21L, 22L, 55L, 88L, 89L, 90L)
AGES_LUS_BIAIS_LISSAGE <- c(20L, 90L)
SEXES_BIAIS_LISSAGE <- c("F", "H")
NOMS_LOIS_BIAIS_LISSAGE <- c("GM", "PERKS", "QUAD")
# z_B : Bonferroni sur les 32 intervalles lus (8 scenarios x 2 sexes x 2
# ages ; specification, sections 2.1 et 4, L2 et L3).
Z_B_BIAIS_LISSAGE <- stats::qnorm(1 - 0.05 / (2 * 32))
# Seuil descriptif de l'effondrement (L5) : min de g/q < 1/100.
SEUIL_EFFONDREMENT_BIAIS_LISSAGE <- 1 / 100
MOTIF_HORS_DOMAINE <- "lissage_taux_hors_domaine"
MOTIF_RANG_DEFICIENT <- "lissage_systeme_rang_deficient"
STATUT_ACCEPTEE <- "acceptee"
STATUT_GRILLE_INCOMPLETE <- "grille_incomplete"

# Scenarios (section 1.3) : loi (k), z, h, ponderation, nombre de jeux R de
# la loi, temoin (biais attendu nul, resultat exact ; L3). Valeurs de z et
# de h en double (valeurs_entieres_double, R/lissage.R).
SCENARIOS_BIAIS_LISSAGE <- data.frame(
  scenario = paste0("S", 1:8),
  loi = c(1L, 1L, 1L, 1L, 1L, 2L, 3L, 3L),
  z = c(3, 4, 3, 2, 3, 3, 3, 3),
  h = c(1e4, 1e4, 1e6, 1e4, 1e4, 1e4, 1e4, 1e4),
  ponderation = c("exposition", "exposition", "exposition", "exposition", "uniforme", "exposition", "exposition",
                  "uniforme"),
  R = c(2000L, 2000L, 2000L, 2000L, 2000L, 2000L, 1000L, 1000L),
  temoin = c(FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE),
  stringsAsFactors = FALSE)
# Nombre de jeux du passage par loi (2 000, 2 000, 1 000 : 5 000 jeux).
R_LOIS_BIAIS_LISSAGE <- c(GM = 2000L, PERKS = 2000L, QUAD = 1000L)

# --- lois et plans ----------------------------------------------------------------

# Les trois tables (section 1.2), ages 0 a 120, sexe "ensemble".
lois_biais_lissage <- function() {
  x <- 0:120
  A <- 2e-4; B <- 2.5e-5; cc <- 1.1; psi <- 0.1
  q_perks <- -expm1(-(A + (psi / log(cc)) * (log1p(B * cc^(x + 1) / psi) - log1p(B * cc^x / psi))))
  q_quad <- 3e-4 + 1.6e-5 * (x - 20)^2
  list(
    GM = tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, x),
    PERKS = tablexp::table_reference(
      data.frame(age = x, sexe = "ensemble", qx = q_perks, stringsAsFactors = FALSE), "Perks stylisee (constat #426)",
      statut = "synthetique",
      source = paste("Table synthetique stylisee, non calibree (constat #426) : mu(x) = A + B c^x / (1 + B c^x / psi) ;",
                     "q_x = -expm1(-(A + (psi / ln c) (log1p(B c^(x+1) / psi) - log1p(B c^x / psi))))"),
      parametres = list(loi = "perks", A = A, B = B, c = cc, psi = psi, ages = range(x))),
    QUAD = tablexp::table_reference(
      data.frame(age = x, sexe = "ensemble", qx = q_quad, stringsAsFactors = FALSE), "Quadratique temoin (constat #426)",
      statut = "synthetique",
      source = "Table synthetique temoin (constat #426) : q_x = 3e-4 + 1.6e-5 (x - 20)^2",
      parametres = list(loi = "quadratique", a = 3e-4, b = 1.6e-5, x0 = 20, ages = range(x))))
}

# Loi des deux transitions pour la loi k (section 1.1).
loi_biais_lissage <- function(k) {
  list(deces = list(table = lois_biais_lissage()[[k]], facteurs = FACTEURS_BIAIS_LISSAGE),
       rachat = list(table = tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %"), facteurs = c(H = 1, F = 1)))
}

# Plan de la construction ; s = NULL : sans lissage ; sinon avec l'etape
# lissage du scenario s (indice dans SCENARIOS_BIAIS_LISSAGE). Aucune graine.
plan_biais_lissage <- function(s = NULL) {
  etapes <- list(donnees = list(exclusions = character(0)),
                 exposition = list(convention = "dernier_anniversaire", par_annee = FALSE),
                 brut = list(estimateurs = c("poisson", "binomial"), niveau = 0.95))
  if (!is.null(s)) {
    sc <- SCENARIOS_BIAIS_LISSAGE[s, ]
    etapes$lissage <- list(methode = "wh_quadratique", plage_ages = PLAGE_BIAIS_LISSAGE, ordre_difference = sc$z,
                           critere_lissage = "declare", ponderation = sc$ponderation, parametre_lissage = sc$h)
  }
  list(transition = list(depart = "vivant", arrivee = "deces"), periode = PERIODE_BIAIS_LISSAGE,
       delai_declaration = 0,
       segmentation = "sexe",
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
       etapes = etapes)
}

# etat_de de la transition vivant -> deces (R/donnees.R, TRANSITIONS).
etat_de_biais_lissage <- function() {
  tr <- tablexp:::TRANSITIONS
  tr$etat_de[tr$depart == "vivant" & tr$arrivee == "deces"]
}

# Etape lissage du scenario s par calculer_lissage(), avec exactement les
# arguments de construire_table() (R/construire_table.R) ; un refus est rendu
# (objet refus_tablexp), non leve.
calculer_lissage_biais <- function(x0, s) {
  sc <- SCENARIOS_BIAIS_LISSAGE[s, ]
  tryCatch(
    tablexp:::calculer_lissage(x0$etapes$exposition$resultat$exposition, brut = x0$etapes$brut$resultat,
                               segmentation = "sexe",
                               convention = x0$etapes$exposition$parametres$convention$retenue,
                               methode = "wh_quadratique", plage_ages = PLAGE_BIAIS_LISSAGE, ordre_difference = sc$z,
                               critere_lissage = "declare", ponderation = sc$ponderation, niveau = NULL,
                               parametre_lissage = sc$h, intervalle_lissage = NULL, etat_de = etat_de_biais_lissage()),
    refus_tablexp = function(e) e)
}

# (H q) et ecart-type de g sous la loi vraie, modele binomial, poids fixes (section 2.1) :
# hq = lisser_quadratique(q, w, h, z, x)$g ; sd_asym = sqrt(diag(H V H')),
# V = diag(q (1 - q) / E^i), H = (W + h K'K)^-1 W obtenue par qr.coef() sur
# le meme systeme augmente que lisser_quadratique(). Rang < n : hq et
# sd_asym NA.
attendu_biais_lissage <- function(q, w, Ei, h, z, x) {
  n <- length(q)
  a <- tablexp:::lisser_quadratique(q, w, h, z, x)
  if (a$rang < n) return(list(rang = a$rang, hq = rep(NA_real_, n), sd_asym = rep(NA_real_, n)))
  rw <- sqrt(w)
  Q <- qr(rbind(diag(rw, n), sqrt(h) * diff(diag(n), differences = z)), LAPACK = FALSE)
  H <- qr.coef(Q, rbind(diag(rw, n), matrix(0, n - z, n)))
  v <- q * (1 - q) / Ei
  list(rang = a$rang, hq = a$g, sd_asym = sqrt(rowSums(H^2 * rep(v, each = n))))
}

# --- replique ---------------------------------------------------------------------

# Replique r de la loi k (section 1.4). lire_taux = FALSE (mode prevision) :
# poids et loi vraie seuls, ni q^, ni g, ni calculer_lissage(). Rend
# list(k, r, graine, grille_complete, tables, cellules) :
#   tables   : une ligne par scenario de la loi : statut (acceptee, motif du
#              refus, grille_incomplete ; NA sous lire_taux = FALSE), rang_F,
#              rang_H, hors_F, hors_H (g hors de ]0, 1[ par le chemin direct ;
#              NA si rang deficient), min_gq (min de g/q sur la plage et les
#              deux sexes), booleens de concordance c_identique, c_rang,
#              c_hors, c_acceptee (T4 ; specification, section 5) ;
#   cellules : une ligne par scenario, sexe et age restitue : gq (g/q), hq
#              ((H_r q)/q), sd_asym (ecart-type binomial a poids fixes / q).
replique_biais_lissage <- function(k, r, lire_taux = TRUE) {
  graine <- graine_biais_lissage(k, r)
  jeu <- tablexp::simuler_portefeuille(loi_biais_lissage(k), PF_BIAIS_LISSAGE, PERIODE_BIAIS_LISSAGE, graine)
  x0 <- tablexp::construire_table(jeu, ROLES_BIAIS_LISSAGE, plan_biais_lissage())
  plans <- which(SCENARIOS_BIAIS_LISSAGE$loi == k)
  eff <- attr(jeu, "simulation")$loi_vraie$effective
  tb <- x0$etapes$brut$resultat$binomial
  x <- AGES_PLAGE_BIAIS_LISSAGE
  n <- length(x)
  donnees <- lapply(SEXES_BIAIS_LISSAGE, function(s) {
    b <- tb[tb$sexe == s & tb$age >= x[1L] & tb$age <= x[n], , drop = FALSE]
    b <- b[order(b$age), , drop = FALSE]
    e <- eff[eff$cause == "deces" & eff$sexe == s, , drop = FALSE]
    list(complete = nrow(b) == n && identical(as.integer(b$age), x) && all(b$etat == "defini") &&
           all(b$exposition_initiale > 0),
         Ei = b$exposition_initiale, qhat = b$taux, q = e$qx[match(x, e$age)])
  })
  names(donnees) <- SEXES_BIAIS_LISSAGE
  complete <- all(vapply(donnees, `[[`, NA, "complete"))
  vide <- data.frame(scenario = character(0), r = integer(0), sexe = character(0), age = integer(0), gq = numeric(0),
                     hq = numeric(0), sd_asym = numeric(0), stringsAsFactors = FALSE)
  if (!complete) {
    tables <- data.frame(scenario = SCENARIOS_BIAIS_LISSAGE$scenario[plans], r = as.integer(r),
                         statut = STATUT_GRILLE_INCOMPLETE, rang_F = NA_integer_, rang_H = NA_integer_, hors_F = NA,
                         hors_H = NA, min_gq = NA_real_, c_identique = TRUE, c_rang = TRUE, c_hors = TRUE,
                         c_acceptee = TRUE, stringsAsFactors = FALSE)
    return(list(k = k, r = r, graine = graine, grille_complete = FALSE, tables = tables, cellules = vide))
  }
  idx <- match(AGES_RESTITUES_BIAIS_LISSAGE, x)
  lignes <- list(); cel <- list()
  for (s in plans) {
    sc <- SCENARIOS_BIAIS_LISSAGE[s, ]
    res <- if (lire_taux) calculer_lissage_biais(x0, s) else NULL
    statut <- if (!lire_taux) NA_character_ else if (inherits(res, "refus_tablexp")) res$motif else STATUT_ACCEPTEE
    rang <- c(F = NA_integer_, H = NA_integer_); hors <- c(F = NA, H = NA); identique <- TRUE; min_gq <- Inf
    for (sx in SEXES_BIAIS_LISSAGE) {
      d <- donnees[[sx]]
      w <- if (identical(sc$ponderation, "exposition")) d$Ei / mean(d$Ei) else rep(1, n)
      a <- attendu_biais_lissage(d$q, w, d$Ei, sc$h, sc$z, x)
      gq <- rep(NA_real_, n)
      if (lire_taux) {
        fit <- tablexp:::lisser_quadratique(d$qhat, w, sc$h, sc$z, x)
        rang[[sx]] <- as.integer(fit$rang)
        if (fit$rang == n) {
          gq <- fit$g / d$q
          hors[[sx]] <- any(!(fit$g > 0 & fit$g < 1))
          min_gq <- min(min_gq, gq)
        }
        if (identical(statut, STATUT_ACCEPTEE)) {
          tl <- res$resultat$table_lissee
          i <- which(tl$sexe == sx)
          i <- i[order(tl$age[i])]
          identique <- identique && identical(as.integer(tl$age[i]), x) && identical(fit$g, tl$qx[i]) &&
            identical(w, tl$poids[i])
        }
      } else {
        rang[[sx]] <- as.integer(a$rang)
      }
      cel[[length(cel) + 1L]] <- data.frame(scenario = sc$scenario, r = as.integer(r), sexe = sx,
                                            age = AGES_RESTITUES_BIAIS_LISSAGE, gq = gq[idx], hq = a$hq[idx] / d$q[idx],
                                            sd_asym = a$sd_asym[idx] / d$q[idx], stringsAsFactors = FALSE)
    }
    deficient <- any(rang < n)
    hors_tout <- !deficient && any(hors)
    if (!lire_taux) {
      conc <- c(NA, NA, NA, NA)
      min_gq <- NA_real_
    } else {
      if (deficient) min_gq <- NA_real_
      conc <- c(!identical(statut, STATUT_ACCEPTEE) || identique,
                identical(statut, MOTIF_RANG_DEFICIENT) == deficient,
                identical(statut, MOTIF_HORS_DOMAINE) == isTRUE(hors_tout),
                identical(statut, STATUT_ACCEPTEE) == (!deficient && !isTRUE(hors_tout)))
    }
    lignes[[length(lignes) + 1L]] <- data.frame(scenario = sc$scenario, r = as.integer(r), statut = statut,
                                                rang_F = rang[["F"]], rang_H = rang[["H"]], hors_F = hors[["F"]],
                                                hors_H = hors[["H"]], min_gq = min_gq, c_identique = conc[1L],
                                                c_rang = conc[2L], c_hors = conc[3L], c_acceptee = conc[4L],
                                                stringsAsFactors = FALSE)
  }
  list(k = k, r = r, graine = graine, grille_complete = TRUE, tables = do.call(rbind, lignes),
       cellules = do.call(rbind, cel))
}

# Empilement des repliques : list(tables, cellules).
empiler_biais_lissage <- function(repliques) {
  list(tables = do.call(rbind, lapply(repliques, `[[`, "tables")),
       cellules = do.call(rbind, lapply(repliques, `[[`, "cellules")))
}

# T2 (section 5) sur le jeu r de la loi k : pour chaque scenario de
# `scenarios` (indices), construire_table() sous le plan avec l'etape lissage
# rend une etape identical() a celle de calculer_lissage_biais()
# (parametres et resultat), ou un refus de meme motif et de meme message.
# Rend un vecteur logique nomme par scenario.
bout_en_bout_biais_lissage <- function(k, r, scenarios = which(SCENARIOS_BIAIS_LISSAGE$loi == k)) {
  jeu <- tablexp::simuler_portefeuille(loi_biais_lissage(k), PF_BIAIS_LISSAGE, PERIODE_BIAIS_LISSAGE,
                                       graine_biais_lissage(k, r))
  x0 <- tablexp::construire_table(jeu, ROLES_BIAIS_LISSAGE, plan_biais_lissage())
  ok <- vapply(scenarios, function(s) {
    a <- tryCatch(tablexp::construire_table(jeu, ROLES_BIAIS_LISSAGE, plan_biais_lissage(s))$etapes$lissage,
                  refus_tablexp = function(e) e)
    b <- calculer_lissage_biais(x0, s)
    if (inherits(a, "refus_tablexp") && inherits(b, "refus_tablexp"))
      identical(a$motif, b$motif) && identical(conditionMessage(a), conditionMessage(b))
    else if (!inherits(a, "refus_tablexp") && !inherits(b, "refus_tablexp"))
      identical(a$parametres, b$parametres) && identical(a$resultat, b$resultat)
    else FALSE
  }, NA)
  names(ok) <- SCENARIOS_BIAIS_LISSAGE$scenario[scenarios]
  ok
}

# --- resumes ----------------------------------------------------------------------

# Intervalle de Clopper-Pearson a 95 % (binom.test()$conf.int) ; NA si n = 0.
cp_biais_lissage <- function(k, n) {
  if (is.na(n) || n == 0) return(c(NA_real_, NA_real_))
  as.numeric(stats::binom.test(k, n)$conf.int)
}

# Mediane et son intervalle par statistiques d'ordre (section 3) : l =
# qbinom(0.025, n, 0.5), [x_(l) ; x_(n - l + 1)] ; NA si l < 1.
mediane_biais_lissage <- function(x) {
  x <- sort(x[!is.na(x)])
  n <- length(x)
  if (!n) return(c(NA_real_, NA_real_, NA_real_))
  l <- stats::qbinom(0.025, n, 0.5)
  c(stats::median(x), if (l >= 1) x[l] else NA_real_, if (l >= 1) x[n - l + 1L] else NA_real_)
}

moyenne_na <- function(x) if (length(x)) mean(x) else NA_real_
ecart_type_na <- function(x) if (length(x) >= 2L) stats::sd(x) else NA_real_

# Prevision (mode prevision, et T3 en passage) : par scenario, sexe et age
# lu (20, 90), sur les jeux `jeux` : n, hq_moyen et hq_sd (moyenne et
# ecart-type de (H_r q)/q), sd_asym (moyenne de l'ecart-type binomial a poids
# fixes / q). cellules : colonnes scenario, r, sexe, age, hq, sd_asym.
resumer_prevision_biais_lissage <- function(cellules, jeux = 1:100) {
  c0 <- cellules[cellules$r %in% jeux & cellules$age %in% AGES_LUS_BIAIS_LISSAGE, , drop = FALSE]
  cles <- unique(c0[c("scenario", "sexe", "age")])
  cles <- cles[order(match(cles$scenario, SCENARIOS_BIAIS_LISSAGE$scenario), cles$sexe, cles$age), , drop = FALSE]
  out <- lapply(seq_len(nrow(cles)), function(i) {
    v <- c0[c0$scenario == cles$scenario[i] & c0$sexe == cles$sexe[i] & c0$age == cles$age[i], , drop = FALSE]
    h <- v$hq[!is.na(v$hq)]
    data.frame(scenario = cles$scenario[i], sexe = cles$sexe[i], age = cles$age[i], n = length(h),
               hq_moyen = moyenne_na(h), hq_sd = ecart_type_na(h), sd_asym = moyenne_na(v$sd_asym[!is.na(v$sd_asym)]),
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  out
}

# T5a et T5b (section 3). tables et cellules : sorties empilees des
# repliques ; prevision : PREVISION (colonnes scenario, sexe, age,
# hq_moyen), pour la colonne hq_prevision (NA hors des ages lus).
resumer_biais_lissage <- function(tables, cellules, prevision = NULL) {
  noms <- SCENARIOS_BIAIS_LISSAGE$scenario
  scen <- noms[noms %in% tables$scenario]
  t5a <- do.call(rbind, lapply(scen, function(sn) {
    t <- tables[tables$scenario == sn, , drop = FALSE]
    gi <- sum(t$statut == STATUT_GRILLE_INCOMPLETE)
    t <- t[t$statut != STATUT_GRILLE_INCOMPLETE, , drop = FALSE]
    n <- nrow(t)
    acc <- t$statut == STATUT_ACCEPTEE
    refus <- sum(!acc)
    motifs <- t$statut[!acc & !(t$statut %in% c(MOTIF_HORS_DOMAINE, MOTIF_RANG_DEFICIENT))]
    tab <- table(motifs)
    autres <- if (length(tab)) paste(names(tab), as.integer(tab), sep = " = ", collapse = ", ") else ""
    deficient <- (!is.na(t$rang_F) & t$rang_F < length(AGES_PLAGE_BIAIS_LISSAGE)) |
      (!is.na(t$rang_H) & t$rang_H < length(AGES_PLAGE_BIAIS_LISSAGE))
    hF <- t$hors_F[!is.na(t$hors_F)]; hH <- t$hors_H[!is.na(t$hors_H)]
    deux <- !is.na(t$hors_F) & !is.na(t$hors_H)
    hFH <- t$hors_F[deux] & t$hors_H[deux]
    n_acc <- sum(acc)
    eff <- sum(acc & !is.na(t$min_gq) & t$min_gq < SEUIL_EFFONDREMENT_BIAIS_LISSAGE)
    ci <- cp_biais_lissage(refus, n); cF <- cp_biais_lissage(sum(hF), length(hF))
    cH <- cp_biais_lissage(sum(hH), length(hH)); cFH <- cp_biais_lissage(sum(hFH), length(hFH))
    ce <- cp_biais_lissage(eff, n_acc)
    data.frame(scenario = sn, R = nrow(tables[tables$scenario == sn, , drop = FALSE]), grille_incomplete = gi, n = n,
               refus = refus, freq_refus = if (n) refus / n else NA_real_, ic_inf = ci[1L], ic_sup = ci[2L],
               n_hors_domaine = sum(t$statut == MOTIF_HORS_DOMAINE),
               n_rang_deficient = sum(t$statut == MOTIF_RANG_DEFICIENT), n_autres = length(motifs),
               autres_motifs = autres, rang_deficient = sum(deficient),
               hors_F = sum(hF), n_F = length(hF), hors_F_inf = cF[1L], hors_F_sup = cF[2L],
               hors_H = sum(hH), n_H = length(hH), hors_H_inf = cH[1L], hors_H_sup = cH[2L],
               hors_FH = sum(hFH), n_FH = length(hFH), hors_FH_inf = cFH[1L], hors_FH_sup = cFH[2L],
               n_acc = n_acc, effondrement = eff, eff_ic_inf = ce[1L], eff_ic_sup = ce[2L], stringsAsFactors = FALSE)
  }))
  st <- tables$statut[match(paste(cellules$scenario, cellules$r), paste(tables$scenario, tables$r))]
  cles <- unique(cellules[c("scenario", "sexe", "age")])
  cles <- cles[order(match(cles$scenario, noms), cles$sexe, cles$age), , drop = FALSE]
  t5b <- do.call(rbind, lapply(seq_len(nrow(cles)), function(i) {
    m <- cellules$scenario == cles$scenario[i] & cellules$sexe == cles$sexe[i] & cellules$age == cles$age[i]
    v <- cellules[m, , drop = FALSE]
    s_v <- st[m]
    ok <- !is.na(v$gq)
    g <- v$gq[ok]; h <- v$hq[ok]; acc <- s_v[ok] == STATUT_ACCEPTEE
    n <- length(g)
    ga <- g[acc]; gr <- g[!acc]
    ma <- mediane_biais_lissage(g); mc <- mediane_biais_lissage(ga)
    sd_all <- ecart_type_na(g); sd_acc <- ecart_type_na(ga); sd_ref <- ecart_type_na(gr)
    hp <- NA_real_
    if (!is.null(prevision)) {
      j <- which(prevision$scenario == cles$scenario[i] & prevision$sexe == cles$sexe[i] & prevision$age == cles$age[i])
      if (length(j) == 1L) hp <- prevision$hq_moyen[j]
    }
    data.frame(scenario = cles$scenario[i], sexe = cles$sexe[i], age = cles$age[i], n = n, hq_prevision = hp,
               hq_moyen = moyenne_na(h), hq_sd = ecart_type_na(h), m_all = moyenne_na(g), med_all = ma[1L],
               med_inf = ma[2L], med_sup = ma[3L], sd_all = sd_all, emc_all = sd_all / sqrt(n),
               sd_asym = moyenne_na(v$sd_asym[ok & !is.na(v$sd_asym)]), residu = moyenne_na(g - h),
               emc_residu = ecart_type_na(g - h) / sqrt(n), n_acc = length(ga), m_acc = moyenne_na(ga),
               emc_acc = sd_acc / sqrt(length(ga)), med_acc = mc[1L], med_acc_inf = mc[2L], med_acc_sup = mc[3L],
               n_ref = length(gr), m_ref = moyenne_na(gr), emc_ref = sd_ref / sqrt(length(gr)),
               ecart_acc_ref = moyenne_na(ga) - moyenne_na(gr),
               se_welch = sqrt(sd_acc^2 / length(ga) + sd_ref^2 / length(gr)), stringsAsFactors = FALSE)
  }))
  rownames(t5a) <- NULL; rownames(t5b) <- NULL
  list(t5a = t5a, t5b = t5b)
}

# --- regle de lecture (section 4), fonction pure ----------------------------------

# Libelles exacts (specification, section 4), en echappements \uXXXX.
LIBELLES_BIAIS_LISSAGE <- list(
  suspendue = "lecture suspendue (contr\u00f4le %s en \u00e9chec)",
  remonter_l0 = " ; \u00e0 remonter \u00e0 actuary (%s)",
  l1_aucun = "aucun refus constat\u00e9 (borne sup\u00e9rieure de Clopper-Pearson %.4f)",
  l1_minoritaire = "refus constat\u00e9, minoritaire",
  l1_majoritaire = "refus constat\u00e9, majoritaire",
  l1_non_situe = "refus constat\u00e9, proportion non situ\u00e9e par rapport \u00e0 1/2",
  l2_compatible = "compatible avec le biais de lissage attendu",
  l2_positif = paste("\u00e9cart au biais de lissage attendu constat\u00e9 (r\u00e9sidu positif) : \u00e0 remonter",
                     "\u00e0 actuary avant docwriter"),
  l2_negatif = paste("\u00e9cart au biais de lissage attendu constat\u00e9 (r\u00e9sidu n\u00e9gatif) : \u00e0 remonter",
                     "\u00e0 actuary avant docwriter"),
  l3_sur = "surestimation moyenne constat\u00e9e",
  l3_sous = "sous-estimation moyenne constat\u00e9e",
  l3_non_resolu = "signe non r\u00e9solu par la simulation (erreur Monte-Carlo)",
  l3_meme = ", de m\u00eame signe que le biais attendu",
  l3_contraire = ", de signe contraire au biais attendu : \u00e0 remonter \u00e0 actuary avant docwriter",
  l3_temoin = " ; biais attendu nul (r\u00e9sultat exact)",
  l3_temoin_signe = " : \u00e0 remonter \u00e0 actuary avant docwriter",
  l3_non_situe = paste(", biais attendu non situ\u00e9 (pr\u00e9vision absente ou \u00e9gale \u00e0 1) : \u00e0 remonter",
                       "\u00e0 actuary avant docwriter"),
  non_lisible_l1 = "non lisible (aucun jeu \u00e0 grille compl\u00e8te)",
  non_lisible = "non lisible (moins de 2 ajustements calcul\u00e9s)",
  l4_non_mesurable = "effet de s\u00e9lection non mesurable (moins de 2 tables accept\u00e9es ou refus\u00e9es)",
  l4_superieure = paste("effet de s\u00e9lection constat\u00e9 : moyenne des tables accept\u00e9es sup\u00e9rieure \u00e0",
                        "celle des refus\u00e9es"),
  l4_inferieure = paste("effet de s\u00e9lection constat\u00e9 : moyenne des tables accept\u00e9es inf\u00e9rieure \u00e0",
                        "celle des refus\u00e9es"),
  l4_non_constate = "effet de s\u00e9lection non constat\u00e9",
  l5_sans_objet = "sans objet (aucune table accept\u00e9e)",
  l5_aucune = paste("aucune table accept\u00e9e \u00e0 g < q/100 constat\u00e9e (borne sup\u00e9rieure de",
                    "Clopper-Pearson %.4f)"),
  l5_constatees = "tables accept\u00e9es \u00e0 g < q/100 constat\u00e9es : %d sur %d [%.4f ; %.4f]")

# Lecture (L0 a L5) a partir de T5a, T5b, PREVISION et des controles
# (vecteur logique nomme T1 a T4). Rend un data.frame (regle, scenario,
# sexe, age, verdict, inf, sup, ecart_acc_all, med_acc, med_acc_inf,
# med_acc_sup, med_all, med_inf, med_sup) : L1 et L5 par scenario (sexe et
# age NA), L2 a L4 par scenario, sexe et age lu (20, 90) ; inf et sup :
# intervalle lu par la regle. Fonction pure (aucune lecture hors de ses
# arguments, hors des constantes du fichier).
lire_biais_lissage <- function(t5a, t5b, prevision, controles, scenarios = SCENARIOS_BIAIS_LISSAGE) {
  L <- LIBELLES_BIAIS_LISSAGE
  zb <- Z_B_BIAIS_LISSAGE
  echec <- names(controles)[!vapply(controles, isTRUE, NA)]
  b <- t5b[t5b$age %in% AGES_LUS_BIAIS_LISSAGE, , drop = FALSE]
  mesurable <- !is.na(b$n_acc) & !is.na(b$n_ref) & b$n_acc >= 2 & b$n_ref >= 2
  m4 <- sum(mesurable)
  z4 <- if (m4 > 0) stats::qnorm(1 - 0.05 / (2 * m4)) else NA_real_
  ligne <- function(regle, sn, sexe, age, verdict, inf = NA_real_, sup = NA_real_, extra = NULL) {
    d <- data.frame(regle = regle, scenario = sn, sexe = sexe, age = age, verdict = verdict, inf = inf, sup = sup,
                    ecart_acc_all = NA_real_, med_acc = NA_real_, med_acc_inf = NA_real_, med_acc_sup = NA_real_,
                    med_all = NA_real_, med_inf = NA_real_, med_sup = NA_real_, stringsAsFactors = FALSE)
    for (nm in names(extra)) d[[nm]] <- extra[[nm]]
    d
  }
  out <- list()
  for (i in seq_len(nrow(t5a))) {
    a <- t5a[i, ]
    sn <- a$scenario
    temoin <- isTRUE(scenarios$temoin[match(sn, scenarios$scenario)])
    decompte <- c(if (a$grille_incomplete > 0) sprintf("grille_incomplete = %d", as.integer(a$grille_incomplete)),
                  if (a$rang_deficient > 0) sprintf("rang_deficient = %d", as.integer(a$rang_deficient)),
                  if (a$n_autres > 0) sprintf("autres_motifs = %d", as.integer(a$n_autres)))
    suffixe <- if (length(decompte)) sprintf(L$remonter_l0, paste(decompte, collapse = ", ")) else ""
    lignes <- list()
    # (L1) refus de la table
    v1 <- if (a$n == 0) L$non_lisible_l1
          else if (a$refus == 0) sprintf(L$l1_aucun, a$ic_sup)
          else if (a$ic_sup < 0.5) L$l1_minoritaire
          else if (a$ic_inf > 0.5) L$l1_majoritaire
          else L$l1_non_situe
    lignes[[length(lignes) + 1L]] <- ligne("L1", sn, NA_character_, NA_integer_, v1, a$ic_inf, a$ic_sup)
    for (j in which(b$scenario == sn)) {
      l <- b[j, ]
      # Moins de 2 ajustements calcules (ou erreur de Monte-Carlo NA) : L2
      # et L3 non lisibles, sans intervalle ni complement (decision
      # d'actuary-approfondi du 05/12/2026) ; z_B reste fixe a 32.
      if (is.na(l$n) || l$n < 2 || is.na(l$emc_residu) || is.na(l$emc_all)) {
        lignes[[length(lignes) + 1L]] <- ligne("L2", sn, l$sexe, l$age, L$non_lisible)
        lignes[[length(lignes) + 1L]] <- ligne("L3", sn, l$sexe, l$age, L$non_lisible)
      } else {
        # (L2) hypotheses du biais de lissage
        i2 <- l$residu + c(-1, 1) * zb * l$emc_residu
        v2 <- if (i2[1L] > 0) L$l2_positif else if (i2[2L] < 0) L$l2_negatif else L$l2_compatible
        lignes[[length(lignes) + 1L]] <- ligne("L2", sn, l$sexe, l$age, v2, i2[1L], i2[2L])
        # (L3) signe de l'erreur moyenne
        i3 <- l$m_all + c(-1, 1) * zb * l$emc_all
        signe <- if (i3[1L] > 1) 1 else if (i3[2L] < 1) -1 else 0
        v3 <- if (signe > 0) L$l3_sur else if (signe < 0) L$l3_sous else L$l3_non_resolu
        if (temoin) {
          v3 <- paste0(v3, L$l3_temoin, if (signe != 0) L$l3_temoin_signe else "")
        } else if (signe != 0) {
          jp <- which(prevision$scenario == sn & prevision$sexe == l$sexe & prevision$age == l$age)
          attendu <- if (length(jp) == 1L) sign(prevision$hq_moyen[jp] - 1) else NA_real_
          v3 <- paste0(v3, if (is.na(attendu) || attendu == 0) L$l3_non_situe
                           else if (attendu == signe) L$l3_meme else L$l3_contraire)
        }
        lignes[[length(lignes) + 1L]] <- ligne("L3", sn, l$sexe, l$age, v3, i3[1L], i3[2L])
      }
      # (L4) effet de selection
      extra <- list(ecart_acc_all = l$m_acc - l$m_all, med_acc = l$med_acc, med_acc_inf = l$med_acc_inf,
                    med_acc_sup = l$med_acc_sup, med_all = l$med_all, med_inf = l$med_inf, med_sup = l$med_sup)
      if (!mesurable[j]) {
        lignes[[length(lignes) + 1L]] <- ligne("L4", sn, l$sexe, l$age, L$l4_non_mesurable, extra = extra)
      } else {
        i4 <- l$ecart_acc_ref + c(-1, 1) * z4 * l$se_welch
        v4 <- if (i4[1L] > 0) L$l4_superieure else if (i4[2L] < 0) L$l4_inferieure else L$l4_non_constate
        lignes[[length(lignes) + 1L]] <- ligne("L4", sn, l$sexe, l$age, v4, i4[1L], i4[2L], extra)
      }
    }
    # (L5) effondrement parmi les tables acceptees
    v5 <- if (a$n_acc == 0) L$l5_sans_objet
          else if (a$effondrement == 0) sprintf(L$l5_aucune, a$eff_ic_sup)
          else sprintf(L$l5_constatees, as.integer(a$effondrement), as.integer(a$n_acc), a$eff_ic_inf, a$eff_ic_sup)
    lignes[[length(lignes) + 1L]] <- ligne("L5", sn, NA_character_, NA_integer_, v5, a$eff_ic_inf, a$eff_ic_sup)
    d <- do.call(rbind, lignes)
    d$verdict <- paste0(d$verdict, suffixe)
    out[[length(out) + 1L]] <- d
  }
  res <- do.call(rbind, out)
  rownames(res) <- NULL
  # (L0) controle T1 a T4 en echec : chaque ligne de lecture est suspendue.
  if (length(echec)) res$verdict <- sprintf(L$suspendue, paste(echec, collapse = ", "))
  res
}
