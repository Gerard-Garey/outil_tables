# -----------------------------------------------------------------------------
#  tests/unitaires/test_positionnement_brass.R : étape `positionnement`,
#  méthode 2 (modèle relationnel de Brass, maximum de vraisemblance de
#  Poisson sur l'exposition centrale) et socle d'ajustement de Poisson à lien
#  donné (issue #588 ; décisions M1049 à M1056 ; avis de forme (0'') de B65,
#  G1 à G9, accepté par le mainteneur le 17/12/2026, P1 à P8 ;
#  docs/feuille-de-route.md, § 1.68), et validation de la table positionnée
#  sous la relation `positionnee` après un positionnement brass (G3)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : constantes, catalogue, motifs et ordre des
#    refus, états, forme de l'objet, mentions du rapport ;
#  - identité exacte : qx = expit(eta^), force et attendus de la table
#    positionnée lus tels quels par la validation, hypothèse nulle recopiée
#    dans R/rapport.R, reproductibilité de deux exécutions, rejeu ;
#  - témoin exact du socle (critère 2 de #588) : score nul à l'optimum,
#    second départ, lien log sur une constante (mu^ = somme D / somme E^c en
#    forme close), par_annee empilé égal à l'agrégé (vraisemblances égales à
#    une constante près) ;
#  - recoupement indépendant par `stats` (priorité base, en CI ; critère 3
#    de #588, amendé par le commentaire de la session, avis (0''), G7, P4) :
#    stats::glm, réponse D / E^c, poids E^c, famille quasipoisson au lien de
#    Brass, erreurs types de summary(dispersion = 1) ;
#  - référence réaliste (critère 4 de #588) : TD 88-90 embarquée, portefeuille
#    simulé sous la loi vraie logit q = alpha + beta logit q_TD (alpha =
#    -0,3, beta = 0,95), graine réservée 22311217 (portefeuille) et 22311218
#    (plan) ; constat sur un jeu (statistique de Wald jointe de (alpha^,
#    beta^) contre la loi vraie inférieure à qchisq(0,999 ; 2)), sans
#    référence de non-régression (étape (R) de B65).
# -----------------------------------------------------------------------------

D <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
erreur_de <- function(expr) tryCatch({ force(expr); NULL }, error = function(e) e)
controle <- function(r, module, motif) {
  if (is.null(r)) return("aucun refus levé")
  if (!identical(r$module, module)) return(sprintf("module « %s » au lieu de « %s »", r$module, module))
  if (!identical(r$motif, motif)) return(sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  TRUE
}
tous <- function(...) {
  l <- list(...)
  for (n in names(l)) if (!isTRUE(l[[n]])) return(paste(n, ":", l[[n]]))
  TRUE
}
programmation <- function(e) {
  if (!is.null(e) && !inherits(e, "refus_tablexp") && grepl("erreur de programmation", conditionMessage(e), fixed = TRUE))
    TRUE
  else "pas d'erreur de programmation"
}
# Lien de Brass pour stats::glm (recoupement, G7) : mu = ln(1 + e^eta),
# eta = ln(e^mu - 1), dmu/deta = expit(eta).
LIEN_BRASS_GLM <- structure(list(linkfun = function(mu) log(expm1(mu)),
                                 linkinv = function(eta) pmax(eta, 0) + log1p(exp(-abs(eta))),
                                 mu.eta = function(eta) stats::plogis(eta), valideta = function(eta) TRUE,
                                 name = "brass"), class = "link-glm")
recoupement_glm <- function(D, E, q) {
  g <- suppressWarnings(stats::glm(D / E ~ stats::qlogis(q), weights = E,
                                   family = stats::quasipoisson(link = LIEN_BRASS_GLM),
                                   control = stats::glm.control(epsilon = 1e-14, maxit = 100)))
  list(coefficients = unname(stats::coef(g)),
       erreur_type = unname(sqrt(diag(summary(g, dispersion = 1)$cov.scaled))),
       covariance = summary(g, dispersion = 1)$cov.scaled[1L, 2L], deviance = stats::deviance(g),
       attendus = unname(stats::fitted(g)) * E)
}
LIEN <- tablexp:::LIENS_POSITIONNEMENT$brass
ajuster <- tablexp:::ajuster_poisson_lien

# --- A. Constantes, catalogue, statuts (valeur calculée à la main) ----------------

verifier("A constantes du solveur (G4, P5) : EPSILON_DEVIANCE_POSITIONNEMENT 1e-10, ITERATIONS_MAX_POSITIONNEMENT 100L, DEMI_PAS_MAX_POSITIONNEMENT 30L, TOLERANCE_RANG_POSITIONNEMENT 1e-7 ; CONSTANTES_POSITIONNEMENT les restitue dans cet ordre, origine « non tirée de la source » ; départ (alpha, beta) = (0, 1)", {
  k <- tablexp:::CONSTANTES_POSITIONNEMENT
  tous(valeurs = if (identical(tablexp:::EPSILON_DEVIANCE_POSITIONNEMENT, 1e-10) &&
                     identical(tablexp:::ITERATIONS_MAX_POSITIONNEMENT, 100L) &&
                     identical(tablexp:::DEMI_PAS_MAX_POSITIONNEMENT, 30L) &&
                     identical(tablexp:::TOLERANCE_RANG_POSITIONNEMENT, 1e-7)) TRUE else "valeurs",
       table = if (identical(names(k), c("constante", "valeur", "origine")) &&
                   identical(k$constante, c("EPSILON_DEVIANCE_POSITIONNEMENT", "ITERATIONS_MAX_POSITIONNEMENT",
                                            "DEMI_PAS_MAX_POSITIONNEMENT", "TOLERANCE_RANG_POSITIONNEMENT")) &&
                   identical(k$valeur, c(1e-10, 100, 30, 1e-7)) && all(startsWith(k$origine, "non tirée de la source")))
                TRUE else "CONSTANTES_POSITIONNEMENT",
       depart = if (identical(tablexp:::DEPART_BRASS_POSITIONNEMENT, c(alpha = 0, beta = 1))) TRUE else "départ")
})
verifier("A REFERENCE_METHODE_POSITIONNEMENT_BRASS : note II1291-12 v1.7, SHA-256, § 3.2, p. 5/13, référence de place, marquée UTF-8 ; REFERENCE_METHODE_POSITIONNEMENT inchangée (§ 3.1, P8)", {
  r <- tablexp:::REFERENCE_METHODE_POSITIONNEMENT_BRASS
  grepl("II1291-12 v1.7", r, fixed = TRUE) &&
    grepl("93537ddb13bf3c989f186b3d7676976e8759d5b6ca106910c8ab66cd0e4e6dce", r, fixed = TRUE) &&
    grepl("§ 3.2, p. 5/13", r, fixed = TRUE) && grepl("référence de place", r, fixed = TRUE) &&
    identical(Encoding(r), "UTF-8") && grepl("§ 3.1, p. 3/13", tablexp:::REFERENCE_METHODE_POSITIONNEMENT, fixed = TRUE)
})
verifier("A PARAMETRES_ETAPES$positionnement : domaine de methode « smr (méthode 1), brass (méthode 2), glm_reference (méthode 3) » (#589) ; valider_plan() admet methode = brass", {
  p <- tablexp:::PARAMETRES_ETAPES$positionnement
  identical(p$domaine[p$parametre == "methode"], "smr (méthode 1), brass (méthode 2), glm_reference (méthode 3)")
})
verifier("A refus methode_invalide (valeur hors de METHODES_POSITIONNEMENT) : message nouveau (G1), sans la mention « seule mise en oeuvre »", {
  r <- refus_de(tablexp:::controler_parametres_positionnement("glm_poisson", "t", c(50, 60), 0.95))
  ok <- controle(r, "positionnement", "methode_invalide")
  if (!isTRUE(ok)) ok
  else if (!identical(conditionMessage(r), paste("La méthode de positionnement (methode) doit être une chaîne unique, sans",
                                                  "attribut, prise dans « smr », « brass », « glm_reference », sans défaut",
                                                  "(E2.12).")))
    paste("message :", conditionMessage(r))
  else if (!is.null(refus_de(tablexp:::controler_parametres_positionnement("brass", "t", c(50, 60), 0.95)))) "brass refusé"
  else TRUE
})
verifier("A adapter de lien brass : mu = ln(1 + e^eta) fini aux extrêmes (eta = -800 : 0 ; eta = 800 : 800), q = 1 - exp(-mu) = expit(eta) à 1e-15 près sur [-30, 30], probabilite = -expm1(-inverse) au bit (#593), dmu/deta = expit(eta) ; adapter log : mu = e^eta, q = -expm1(-e^eta)", {
  e <- seq(-30, 30, by = 0.25)
  lg <- tablexp:::LIENS_POSITIONNEMENT$glm_reference
  tous(extremes = if (identical(LIEN$inverse(c(-800, 800)), c(0, 800))) TRUE else "extrêmes",
       identite = proche(-expm1(-LIEN$inverse(e)), stats::plogis(e), 1e-15, 0),
       probabilite = if (identical(LIEN$probabilite(e), -expm1(-LIEN$inverse(e))) &&
                         identical(LIEN$derivee(e), stats::plogis(e)))
                       TRUE else "probabilite ou derivee",
       log = if (identical(lg$inverse(e), exp(e)) && identical(lg$probabilite(e), -expm1(-exp(e)))) TRUE else "log")
})
# Témoins aux seuils de q = -expm1(-inverse_brass(eta)) (#593, P3, P4 ;
# valeurs calculées à la main) : q = 1 par arrondi dès eta >= 54 ln 2
# (37,4299477502370 environ, seuil mesuré par bissection), q = 0 dès eta <
# ln(2^-1075) (-745,133219101941 environ) ; chaque témoin est éprouvé à -2,
# -1, 0, +1 et +2 ulp de sa valeur, pour ne pas dépendre d'un arrondi.
ulp_voisins <- function(x) x + (-2:2) * 2^(floor(log2(abs(x))) - 52)
verifier("A brass, seuils de la probabilité (#593) : eta = 37,42 -> q < 1 ; 37,43 -> q = 1 (54 ln 2) ; -745,1 -> q > 0 ; -745,2 -> q = 0 (ln 2^-1075), chacun stable à +-2 ulp ; accord probabilite = -expm1(-inverse) au bit sur [-800, 800]", {
  p <- LIEN$probabilite
  e <- c(seq(-800, 800, by = 0.125), ulp_voisins(37.42), ulp_voisins(37.43), ulp_voisins(-745.1), ulp_voisins(-745.2))
  tous(sous_un = if (all(p(ulp_voisins(37.42)) < 1)) TRUE else "37,42",
       un = if (all(p(ulp_voisins(37.43)) == 1)) TRUE else "37,43",
       positif = if (all(p(ulp_voisins(-745.1)) > 0)) TRUE else "-745,1",
       zero = if (all(p(ulp_voisins(-745.2)) == 0)) TRUE else "-745,2",
       accord = if (identical(p(e), -expm1(-LIEN$inverse(e)))) TRUE else "accord")
})
SB <- tablexp:::selon_etat_de(tablexp:::STATUTS_POSITIONNEMENT_BRASS_PAR_ETAT_DE, "tete")
verifier("A élément tete de STATUTS_POSITIONNEMENT_BRASS_PAR_ETAT_DE : (table, grandeur) uniques ; mention d'indépendance (intervalle) sur les deux bornes asymptotiques (M278) ; bornes exactes « sans objet » ; estimation : maximum de vraisemblance, approximation numérique ; aucune attribution d'auteur (M200) ; élément contrat sans « décès »", {
  st <- function(t, g) SB$statut[SB$table == t & SB$grandeur == g]
  mention <- paste("unités d'observation indépendantes ; sous l'unité contrat, les décès sont sur-dispersés et",
                   "l'intervalle est trop étroit à attendus grands (résultat asymptotique), l'écart de couverture étant",
                   "de sens non établi en général à petits attendus")
  sc <- tablexp:::selon_etat_de(tablexp:::STATUTS_POSITIONNEMENT_BRASS_PAR_ETAT_DE, "contrat")
  tous(uniques = if (!anyDuplicated(paste(SB$table, SB$grandeur)) && all(nzchar(SB$statut))) TRUE else "doublons",
       bornes = if (all(endsWith(c(st("table_positionnee", "borne_inf_asymptotique"),
                                   st("table_positionnee", "borne_sup_asymptotique")), mention))) TRUE else "mention",
       sans_objet = if (all(startsWith(c(st("table_positionnee", "borne_inf_exacte"),
                                         st("table_positionnee", "borne_sup_exacte")), "sans objet"))) TRUE
                    else "sans objet",
       estimation = if (startsWith(st("coefficients", "estimation"), "maximum de vraisemblance") &&
                        grepl("approximation numérique", st("coefficients", "estimation"), fixed = TRUE)) TRUE
                    else "estimation",
       auteur = if (!any(grepl("Liddell|Garwood|Byar|Wilson|Hilferty|Brass", SB$statut))) TRUE else "attribution",
       contrat = if (!any(grepl("décès", sc$statut, fixed = TRUE)) && identical(sc[1:2], SB[1:2])) TRUE else "contrat")
})
verifier("A HYPOTHESE_VALIDATION_POSITIONNEE_AJUSTEE_PAR_ETAT_DE : chaque élément porte une fois la parenthèse d'unité de son etat_de (parenthese_unite_validation(), comme sous smr) et, sans elle, égale la mention validation_h0_positionnee_ajustee de l'élément de même etat_de de MENTIONS_RAPPORT_PAR_ETAT_DE (copie de R/rapport.R, G5) ; X2 et G2 asymptotiques (Q3) ; suites, signes et Wilcoxon (#650, spécification du 01/01/2027, § 16.3)", {
  j <- tablexp:::MENTIONS_RAPPORT_PAR_ETAT_DE
  h <- tablexp:::HYPOTHESE_VALIDATION_POSITIONNEE_AJUSTEE_PAR_ETAT_DE
  all(vapply(tablexp:::ETATS_DE_MENTION, function(e) {
    x <- tablexp:::selon_etat_de(h, e)
    par <- paste0(" ", tablexp:::parenthese_unite_validation(e))
    lengths(regmatches(x, gregexpr(par, x, fixed = TRUE))) == 1L &&
      identical(sub(par, "", x, fixed = TRUE),
                unname(tablexp:::selon_etat_de(j, e)[["validation_h0_positionnee_ajustee"]]))
  }, NA)) &&
    grepl(paste("X2 et G2 : loi du khi-deux à n - p S degrés de liberté, asymptotique ; suites : attendus tenus pour connus",
                "d'avance, niveau non établi ; signes et Wilcoxon : aucune p ; unités d'observation indépendantes"),
          tablexp:::selon_etat_de(h, "tete"), fixed = TRUE)
})
verifier("A statuts de validation sous brass (Q3, Q2, m2) : p asymptotiques de X2 et G2 au statut asymptotique (khi-deux à n - p S), avec la mention d'indépendance des tests ; SMR : identité exacte O - A = somme (D - A)(1 - q^/mu^) ; segments saturés contraint_par_positionnement dans les statuts smr/* et sous_groupes/*", {
  b <- tablexp:::statuts_validation("positionnee", "tete", "brass")
  st <- function(s_, g) b$statut[b$statistique == s_ & b$grandeur == g]
  m <- tablexp:::mention_independance("tests", etat_de = "tete")
  sat <- "sauf segments saturés, n_s = p : D_c = A_c dans chaque cellule, à la convergence près, état contraint_par_positionnement"
  tous(p = if (all(vapply(c("khi2_pearson", "deviance"), function(s_)
                 startsWith(st(s_, "p_asymptotique"), "asymptotique : loi du khi-deux à n - p S degrés de liberté") &&
                   endsWith(st(s_, "p_asymptotique"), paste(m, ";", enc2utf8(tablexp:::PHRASES_ATTENDUS_FAIBLES[[
                     if (s_ == "deviance") "ajustee_g2" else "ajustee_x2"]]))), NA)) &&
                 st("khi2_pearson", "p_asymptotique") != st("deviance", "p_asymptotique")) TRUE else "p asymptotiques",
       smr = if (grepl("O - A = somme sur C+ de (D_c - A_c)(1 - q^_c / mu^_c)", st("smr", "ecart"), fixed = TRUE)) TRUE
             else "identité",
       sature = if (grepl(sat, st("smr", "p_centrale"), fixed = TRUE) && grepl(sat, st("sous_groupes", "smr"), fixed = TRUE) &&
                    grepl(sat, st("sous_groupes", "p_valeurs"), fixed = TRUE)) TRUE else "segments saturés")
})
verifier("A statuts_validation() sous positionnee : brass -> élément de STATUTS_VALIDATION_POSITIONNEE_BRASS_PAR_ETAT_DE, mêmes (statistique, grandeur, sous_h0) que la relation independante ; methode_positionnement absent, NULL sous positionnee, non NULL hors positionnee, hors de METHODES_POSITIONNEMENT -> erreur de programmation", {
  sv <- tablexp:::statuts_validation
  b <- sv("positionnee", "tete", "brass")
  a <- sv("independante", "tete", NULL)
  tous(brass = if (identical(b, tablexp:::selon_etat_de(tablexp:::STATUTS_VALIDATION_POSITIONNEE_BRASS_PAR_ETAT_DE, "tete")))
                 TRUE else "brass",
       lignes = if (identical(a[c("statistique", "grandeur", "sous_h0")], b[c("statistique", "grandeur", "sous_h0")])) TRUE
                else "lignes",
       absent = programmation(erreur_de(sv("positionnee", "tete"))),
       nul = programmation(erreur_de(sv("positionnee", "tete", NULL))),
       hors = programmation(erreur_de(sv("independante", "tete", "smr"))),
       inconnue = programmation(erreur_de(sv("positionnee", "tete", "glm_poisson"))))
})

# Cellule retenue d'attendu nul en double (#605 ; M1257, M1258 ; spécification
# d'actuary-approfondi de B76, § 1.4) : textes écrits à la main, lignes
# entières, sous les deux méthodes ajustées et les deux porteurs de l'état de
# départ.
verifier("A statuts des signes, des suites et de Wilcoxon sous brass et glm_reference (#650 ; spécification du 01/01/2027, § 9.4) : textes de la relation lissee, à l'état près (non_etabli_sous_positionnement, contraint_par_positionnement) et à la condition près (n - p S = 0)", {
  l <- tablexp:::statuts_validation("lissee", "tete", NULL)
  k <- (l$statistique %in% c("signes", "runs", "wilcoxon") &
          l$grandeur %in% c("esperance_positifs_h0", "esperance", "variance", "statistique", "p_asymptotique", "p_exacte"))
  attendu <- l$statut[k]
  for (r in list(c("non_etabli_sous_lissage", "non_etabli_sous_positionnement"), c("si n - somme des leviers retenus < 1 :", "si n - p S = 0 :"),
                 c("contraint_par_lissage", "contraint_par_positionnement")))
    attendu <- sub(r[1L], r[2L], attendu, fixed = TRUE)
  fin <- c(" ; si n - p S = 0 : \u00e9tat contraint_par_positionnement", " ; si n - p S = 0 : non produit (\u00e9tat contraint_par_positionnement)")
  tous(lignes = if (sum(k) == 13L) TRUE else paste(sum(k), "lignes"),
       fins = if (sum(endsWith(attendu, fin[1L])) == 7L && sum(endsWith(attendu, fin[2L])) == 5L) TRUE else "fins de statut",
       brass = if (identical(tablexp:::statuts_validation("positionnee", "tete", "brass")$statut[k], attendu)) TRUE else "brass",
       glm_reference = if (identical(tablexp:::statuts_validation("positionnee", "tete", "glm_reference")$statut[k], attendu)) TRUE
                       else "glm_reference")
})
verifier("A statuts d'une cellule retenue d'attendu nul en double (#605) : textes exacts de sept lignes de validation (statistique de X2, ddl et p asymptotiques de X2 et G2, résidus nuls des signes et de Wilcoxon) et de deux lignes de positionnement (ajustement/khi2_pearson, cellules/attendus_positionnes), sous brass et glm_reference, porteurs tete et contrat ; aucun de ces ajouts sous independante, ajustee_hors_outil, lissee, ni positionnee après smr", {
  ajout <- "nul en double"
  un <- function(m, etat) {
    v <- tablexp:::statuts_validation("positionnee", etat, m)
    sv <- function(s_, g) v$statut[v$statistique == s_ & v$grandeur == g]
    p <- tablexp:::selon_etat_de(if (m == "brass") tablexp:::STATUTS_POSITIONNEMENT_BRASS_PAR_ETAT_DE
                                 else tablexp:::STATUTS_POSITIONNEMENT_GLM_REFERENCE_PAR_ETAT_DE, etat)
    sp <- function(t, g) p$statut[p$table == t & p$grandeur == g]
    ddl <- sprintf("n - p S : n cellules retenues, p paramètres estimés sur ces données par segment positionné (etapes/positionnement/parametres/parametres_estimes ; %d sous %s), S segments ; une cellule retenue compte dans n même si son attendu positionné est nul en double ; si n - p S = 0 : aucun test défini, aucun tirage (état contraint_par_positionnement)",
                   if (m == "brass") 2L else 3L, m)
    p_asym <- paste("asymptotique : loi du khi-deux à n - p S degrés de liberté (A_c -> infini dans chaque cellule retenue), p paramètres par segment estimés par maximum de vraisemblance sur ces cellules ; queue supérieure ; approximation non garantie quand des attendus A_c sont petits ; une cellule retenue à D = 0, d'attendu voisin de 0, nul en double compris, compte pour un degré de liberté sans presque rien ajouter à la statistique, ce qui augmente la p ; niveau réel à exposition finie non établi (aucune p de Monte-Carlo sous cette relation) ; si n - p S = 0 : non produite (état contraint_par_positionnement) ;",
                    tablexp:::mention_independance("tests", etat_de = etat))
    residu <- " ; zéro : |D - A| <= 1e-10 A ; y compris une cellule à D = 0 dont A_c est nul en double (sous-dépassement) : son résidu exact, opposé de l'attendu exact, est négatif"
    obtenu <- c(x2 = sv("khi2_pearson", "statistique"), ddl_x2 = sv("khi2_pearson", "ddl"), ddl_g2 = sv("deviance", "ddl"),
                p_x2 = sv("khi2_pearson", "p_asymptotique"), p_g2 = sv("deviance", "p_asymptotique"),
                signes = sv("signes", "nuls"), wilcoxon = sv("wilcoxon", "nuls"),
                x2_pos = sp("ajustement", "khi2_pearson"), attendus_pos = sp("cellules", "attendus_positionnes"))
    attendu <- c(x2 = "descriptif : X2 = somme sur C+ de (D - A)^2 / A, cellule par cellule ; un seul événement dans une cellule d'attendu A_c très faible peut en faire l'essentiel ; terme posé à 0 où D = 0 et A_c est nul en double (sous-dépassement), approximation numérique de la valeur exacte du terme, égale à l'attendu exact, strictement positif",
                 ddl_x2 = ddl, ddl_g2 = ddl,
                 # Limites propres à chaque statistique (#667, spécification, § 16.4).
                 p_x2 = paste(p_asym, "; constats de simulation du projet : quand des attendus A_c sont très faibles, cette p est souvent trop petite pour une table juste, et le test voit mal une table fausse"),
                 p_g2 = paste(p_asym, "; constats de simulation du projet : quand beaucoup d'attendus A_c sont très faibles, cette p est trop grande et le test ne signale presque plus rien, que la table soit juste ou fausse ; quand les cellules les plus âgées ne comptent que quelques unités d'observation, elle est un peu trop souvent petite pour une table juste"),
                 signes = paste0("descriptif : nombre de cellules retenues de résidu nul (retirées du test)", residu),
                 wilcoxon = paste0("descriptif : nombre de cellules retenues de différence nulle (retirées du test)", residu),
                 x2_pos = "descriptif : somme sur C+_s de (D - m^)^2 / m^ ; terme posé à 0 où D = 0 et m^ est nul en double (sous-dépassement)",
                 attendus_pos = "descriptif : E^c_c mu^_c, attendus de la table positionnée (0 si E^c = 0), lus par l'étape validation ; peut être nul en double à E^c > 0 et D = 0 (sous-dépassement), la cellule restant retenue")
    d <- names(attendu)[obtenu != attendu]
    if (length(d)) return(paste(m, etat, ":", paste(d, collapse = ", ")))
    # Seules ces lignes portent l'ajout.
    if (!identical(sum(grepl(ajout, v$statut, fixed = TRUE)), 7L)) return(paste(m, etat, ": lignes de validation"))
    TRUE
  }
  autres <- list(c("independante", NA), c("ajustee_hors_outil", NA), c("lissee", NA), c("positionnee", "smr"))
  tous(brass_tete = un("brass", "tete"), brass_contrat = un("brass", "contrat"),
       glm_tete = un("glm_reference", "tete"), glm_contrat = un("glm_reference", "contrat"),
       autres = if (!any(vapply(autres, function(a)
                      any(grepl(ajout, tablexp:::statuts_validation(a[1L], "tete", if (is.na(a[2L])) NULL else a[2L])$statut,
                                fixed = TRUE)), NA))) TRUE else "autres relations")
})

# --- B. Socle ajuster_poisson_lien() (témoins exacts, critère 2) --------------------
# Jeu S, écrit à la main : âges 50 à 59, E^c, D, q~ = expit(-9 + 0,09 x).

S <- data.frame(age = 50:59, E = c(800, 900, 1000, 1100, 1200, 1150, 1050, 950, 850, 750),
                D = c(5, 7, 6, 10, 12, 14, 13, 16, 15, 17))
S$q <- stats::plogis(-9 + 0.09 * S$age)
XS <- cbind(1, stats::qlogis(S$q))
FS <- ajuster(XS, S$E, S$D, LIEN, c(0, 1))
verifier("B socle, jeu S : convergence, aucun motif, itérations au plus 100, demi-pas restitués (integer)", {
  identical(FS$convergence, TRUE) && is.na(FS$motif) && is.integer(FS$iterations) && FS$iterations <= 100L &&
    is.integer(FS$demi_pas)
})
verifier("B témoin exact : score nul à l'optimum (|X'(D - m) (dmu/deta) / mu| <= 1e-8 somme D, critère d'arrêt 1e-10 en déviance relative)", {
  s <- FS$score
  d1 <- LIEN$derivee(FS$eta)
  s2 <- drop(crossprod(XS, (S$D - FS$attendus) * d1 / FS$mu))
  tous(score = if (all(abs(s) <= 1e-8 * sum(S$D))) TRUE else paste("score", paste(s, collapse = " ")),
       recalcul = proche(s, s2, 0, 0))
})
verifier("B témoin exact : second départ (alpha, beta) = (-1, 0,5) -> mêmes estimations à 1e-8 près en relatif", {
  f2 <- ajuster(XS, S$E, S$D, LIEN, c(-1, 0.5))
  isTRUE(f2$convergence) && isTRUE(proche(f2$coefficients, FS$coefficients, 1e-8, 0))
})
verifier("B témoin exact : départ à l'optimum -> convergence en une itération, mêmes estimations à 1e-10 près en relatif (un pas de Fisher de plus que le premier ajustement ; écart mesuré 2,2e-12)", {
  f3 <- ajuster(XS, S$E, S$D, LIEN, FS$coefficients)
  isTRUE(f3$convergence) && identical(f3$iterations, 1L) && isTRUE(proche(f3$coefficients, FS$coefficients, 1e-10, 0))
})
verifier("B témoin des demi-pas (vraie hausse) : départ (5, 3) -> le premier pas complet, recalculé ici par qr.coef(), fait croître la déviance d'au moins EPSILON_DEVIANCE_POSITIONNEMENT (|dev_n| + 0,1) (hausse relative mesurée 0,9976) ; demi-pas effectués : 8 itérations, 2 demi-pas (valeurs mesurées ; sans aucun demi-pas : 11 itérations), convergence, mêmes estimations qu'au départ (0, 1) à 1e-10 près en relatif", {
  b <- c(5, 3)
  eta <- drop(XS %*% b); mu <- LIEN$inverse(eta); d1 <- LIEN$derivee(eta)
  w <- S$E * d1^2 / mu; z <- eta + (S$D / S$E - mu) / d1
  n <- as.numeric(qr.coef(qr(sqrt(w) * XS, tol = tablexp:::TOLERANCE_RANG_POSITIONNEMENT), sqrt(w) * z))
  dv <- function(m) 2 * sum(S$D * log(S$D / m) - (S$D - m))
  d0 <- dv(S$E * mu); dn <- dv(S$E * LIEN$inverse(drop(XS %*% n)))
  f <- ajuster(XS, S$E, S$D, LIEN, b)
  tous(hausse = if (is.finite(dn) && dn - d0 >= tablexp:::EPSILON_DEVIANCE_POSITIONNEMENT * (abs(dn) + 0.1)) TRUE
                else paste("hausse", dn - d0),
       conv = if (isTRUE(f$convergence)) TRUE else paste("motif", f$motif),
       compte = if (identical(f$iterations, 8L) && identical(f$demi_pas, 2L)) TRUE
                else paste("itérations", f$iterations, "demi_pas", f$demi_pas),
       coef = proche(f$coefficients, FS$coefficients, 1e-10, 0))
})
# Règle des demi-pas (P0 de B65, #588) : le pas n'est divisé que si la
# déviance n'est pas finie ou croît d'au moins EPSILON_DEVIANCE_POSITIONNEMENT
# en relatif ; une hausse d'arrondi près de l'optimum ne coupe plus le pas.
# Valeurs sous l'ancienne règle (dev_n > dev), mesurées : ordre ci-dessous,
# 4 itérations, 30 demi-pas, écart 9,67e-9 ; 44 permutations sur 110 avec
# demi-pas ; plan saturé, 12 demi-pas (de même sans le terme + 0,1).
verifier("B règle des demi-pas, bruit d'arrondi : jeu S dans l'ordre (2, 4, 6, 8, 10, 1, 3, 5, 7, 9), départ (0, 1) -> aucun demi-pas, 5 itérations, mêmes estimations qu'en ordre naturel à 1e-13 près en relatif (valeurs mesurées)", {
  o <- c(2, 4, 6, 8, 10, 1, 3, 5, 7, 9)
  f <- ajuster(XS[o, ], S$E[o], S$D[o], LIEN, c(0, 1))
  tous(conv = if (isTRUE(f$convergence)) TRUE else paste("motif", f$motif),
       compte = if (identical(f$demi_pas, 0L) && identical(f$iterations, 5L)) TRUE
                else paste("itérations", f$iterations, "demi_pas", f$demi_pas),
       coef = proche(f$coefficients, FS$coefficients, 1e-13, 0))
})
verifier("B règle des demi-pas, invariance par permutation : 110 permutations déterministes order((k (1:10) + j) mod 11), k = 1..10, j = 0..10, départ (0, 1) -> aucun demi-pas, mêmes estimations qu'en ordre naturel à 1e-13 près en relatif", {
  r <- NULL
  for (k in 1:10) for (j in 0:10) {
    o <- order((k * (1:10) + j) %% 11)
    f <- ajuster(XS[o, ], S$E[o], S$D[o], LIEN, c(0, 1))
    if (!isTRUE(f$convergence) || !identical(f$demi_pas, 0L) || !isTRUE(proche(f$coefficients, FS$coefficients, 1e-13, 0)))
      r <- c(r, sprintf("(k %d, j %d) demi_pas %s", k, j, f$demi_pas))
  }
  if (is.null(r)) TRUE else paste(length(r), "permutation(s) :", paste(head(r, 5L), collapse = " ; "))
})
verifier("B règle des demi-pas, terme + 0,1 de la mesure relative : plan saturé (cellules 3 et 8 de S, D = (2, 5)), départ (0, 1), déviance tendant vers 0 -> aucun demi-pas, attendus = D à 1e-12 près en relatif", {
  i <- c(3L, 8L)
  f <- ajuster(XS[i, ], S$E[i], c(2, 5), LIEN, c(0, 1))
  tous(conv = if (isTRUE(f$convergence)) TRUE else paste("motif", f$motif),
       demi = if (identical(f$demi_pas, 0L)) TRUE else paste("demi_pas", f$demi_pas),
       attendus = proche(f$attendus, c(2, 5), 1e-12, 0))
})
# Lien de Brass substitué : exact au premier appel (déviance de départ),
# force multipliée par k ensuite (tout pas candidat fait croître la
# déviance) : les demi-pas s'épuisent ; règle de l'outil (avis
# d'actuary-approfondi, Q4). Déclaré canonique (canonique = TRUE) : un seul
# passage, l'algorithme de Fisher, objet du témoin (second passage de
# Newton-Raphson exclu ; #597, P9).
lien_bruite <- function(k) {
  n <- 0L
  list(inverse = function(eta) { n <<- n + 1L; m <- LIEN$inverse(eta); if (n == 1L) m else m * k },
       derivee = LIEN$derivee, probabilite = LIEN$probabilite, canonique = TRUE)
}
verifier("B règle d'acceptation (Q4) : demi-pas épuisés depuis l'optimum (lien substitué, k = 1,01) -> décrément de Newton du pas complet sous EPSILON_DEVIANCE_POSITIONNEMENT (|dev| + 0,1) + epsilon machine somme D (seuil_decrement()) : convergence numérique au dernier itéré (estimations identical() au départ), 0 itération, 30 demi-pas ; depuis (0, 1) (k = 1000) -> décrément au-dessus : non-convergence, motif demi_pas, 30 demi-pas", {
  a <- ajuster(XS, S$E, S$D, lien_bruite(1.01), FS$coefficients)
  r <- ajuster(XS, S$E, S$D, lien_bruite(1000), c(0, 1))
  tous(accepte = if (isTRUE(a$convergence) && identical(a$coefficients, FS$coefficients) && identical(a$iterations, 0L) &&
                     identical(a$demi_pas, 30L)) TRUE else paste("acceptation :", a$convergence, a$iterations, a$demi_pas),
       refuse = if (identical(r$convergence, FALSE) && identical(r$motif, "demi_pas") && identical(r$demi_pas, 30L)) TRUE
                else paste("refus :", r$convergence, r$motif, r$demi_pas))
})
# Information finale dégénérée (#597, point 5 ; #600) : lien de Brass
# substitué, exact jusqu'à l'appel de la dérivée qui évalue le point rendu
# (FS$iterations + 1, après la convergence sur le jeu S en FS$iterations
# itérations), multipliée par v à partir de cet appel : v = 0 donne une
# information nulle (chol() en échec), v = Inf une information non finie.
# Déclaré canonique (un seul passage, l'algorithme de Fisher, comme
# lien_bruite()) : la confirmation au point rendu (#600, H = I) échoue,
# l'algorithme poursuit, et l'itération suivante, aux poids nuls ou non
# finis, échoue (motif demi_pas). Avant #600, la garde de chol2inv()
# rendait la même issue depuis le seul dernier appel ; sans elle, chol()
# levait une erreur (« the leading minor of order 1 (v = 0), 2 (v = Inf)
# is not positive », valeurs mesurées sur 46e5e61).
lien_final <- function(n_final, v) {
  n <- 0L
  list(inverse = LIEN$inverse, probabilite = LIEN$probabilite, canonique = TRUE,
       derivee = function(eta) { n <<- n + 1L; d <- LIEN$derivee(eta); if (n >= n_final) d * v else d })
}
verifier("B information finale non définie positive ou non finie (#597, point 5 ; #600) : socle appelé directement, dérivée nulle ou infinie à partir de l'évaluation du point rendu -> aucune erreur, non-convergence, motif demi_pas, itérations et demi-pas du jeu S", {
  r <- lapply(c(0, Inf), function(v)
    tryCatch(ajuster(XS, S$E, S$D, lien_final(FS$iterations + 1L, v), c(0, 1)),
             error = function(e) paste("erreur :", conditionMessage(e))))
  ok <- function(f) if (is.list(f) && identical(f$convergence, FALSE) && identical(f$motif, "demi_pas") &&
                          identical(f$iterations, FS$iterations) && identical(f$demi_pas, FS$demi_pas)) TRUE
                    else if (is.character(f)) f else paste("convergence", f$convergence, "motif", f$motif)
  tous(nulle = ok(r[[1L]]), non_finie = ok(r[[2L]]))
})
# Garde de chol2inv(chol(I)) (#597, point 5), atteignable sous brass
# seulement (avis de forme (0'') de B67, F2) : sous lien canonique, la
# confirmation exige chol(I) réussi. chol() substitué dans l'environnement
# d'une copie du socle, en échec au seul premier appel : au passage de
# Fisher, le premier chol() est celui de I au point rendu (le pas de Fisher
# passe par qr()), le second, celui de J, réussit ; convergence confirmée,
# puis garde : l'algorithme de Fisher échoue (motif demi_pas), le second
# passage converge. Sans la garde, chol2inv(NULL) lève une erreur.
verifier("B garde de chol2inv(chol(I)) (#597, point 5 ; F2) : jeu S, brass, chol(I) en échec au point rendu du passage de Fisher, chol(J) réussi -> aucune erreur, motif_fisher demi_pas, convergence au second passage (newton_observee) ; un seul chol() en échec", {
  n_ok <- 0L; n_err <- 0L
  env <- new.env(parent = environment(ajuster))
  env$chol <- function(x, ...) {
    if (n_ok + n_err == 0L) { n_err <<- 1L; stop("chol() substitué : échec") }
    n_ok <<- n_ok + 1L
    base::chol(x, ...)
  }
  f_ <- ajuster
  environment(f_) <- env
  f <- tryCatch(f_(XS, S$E, S$D, LIEN, c(0, 1)), error = function(e) paste("erreur :", conditionMessage(e)))
  if (is.character(f)) f
  else tous(issue = if (isTRUE(f$convergence) && identical(f$motif_fisher, "demi_pas") &&
                        identical(f$algorithme, "newton_observee")) TRUE
                    else paste(f$convergence, f$motif, f$motif_fisher, f$algorithme),
            chol = if (identical(n_err, 1L) && n_ok >= 1L) TRUE else paste("chol réussis", n_ok, "en échec", n_err))
})
# Confirmation au point rendu (#600 ; spécification (0'') de B67, (beta) ;
# M1111) : information observée J non définie positive au point rendu ->
# convergence non confirmée (jamais de repli sur I). Lien de Brass dont la
# dérivée seconde est substituée, 2 D (dmu/deta / mu)^2 / (D / mu - E) sur
# le jeu S : J = -X' diag(D (dmu/deta / mu)^2) X, définie négative en tout
# point (valeurs propres -0,374 et -1942 en beta^ de FS, mesurées) ; le pas
# de Fisher n'en dépend pas. Avant #600 : convergence en FS$iterations
# itérations (mesuré sur 3742a3e) ; après : chaque arrêt candidat est non
# confirmé, l'algorithme de Fisher atteint le plafond, le second passage
# (J jamais définie positive : pas de Fisher de repli, aucun arrêt admis)
# aussi. Témoin : le même lien déclaré canonique (H = I) converge vers FS.
verifier("B confirmation (#600, M1111) : jeu S, brass à dérivée seconde substituée (J définie négative) -> non-convergence, motif plafond, motif_fisher plafond (avant #600 : convergence) ; le même lien déclaré canonique (H = I) -> convergence, coefficients identical() à FS", {
  l <- LIEN
  l$derivee_seconde <- function(eta) {
    mu <- LIEN$inverse(eta)
    2 * S$D * (LIEN$derivee(eta) / mu)^2 / (S$D / mu - S$E)
  }
  f <- ajuster(XS, S$E, S$D, l, c(0, 1))
  lc <- l
  lc$canonique <- TRUE
  g <- ajuster(XS, S$E, S$D, lc, c(0, 1))
  tous(non_confirmee = if (identical(f$convergence, FALSE) && identical(f$motif, "plafond") &&
                           identical(f$motif_fisher, "plafond")) TRUE
                       else paste(f$convergence, f$motif, f$motif_fisher),
       canonique = if (isTRUE(g$convergence) && identical(g$coefficients, FS$coefficients)) TRUE
                   else paste("déclaré canonique :", g$convergence, g$motif))
})
# Confirmation à la convergence numérique (#600 ; constat C1 d'audit sur
# (2) de B67) : jeu S, départ beta^ de FS, lien de Brass non canonique dont
# la force est bruitée comme lien_bruite(1,01) (exacte au premier appel,
# multipliée par 1,01 ensuite : les demi-pas s'épuisent, le décrément du
# pas complet est sous le seuil, convergence numérique candidate au départ)
# et, si neg, dont la dérivée seconde est substituée comme au test
# précédent (J définie négative). Mesuré sur l'arbre de (2) : J définie
# négative -> la convergence numérique n'est pas confirmée, l'algorithme de
# Fisher échoue (motif demi_pas), le second passage atteint le plafond ;
# sur 3742a3e (sans confirmation) : convergence, fisher, 0 itération, 30
# demi-pas. Témoin, la vraie J : convergence, fisher, 0 itération, 30
# demi-pas. Le pouvoir de ce témoin sur le seul site de la confirmation à
# la convergence numérique est contrôlé au bloc G (muter_socle()).
lien_numerique <- function(neg) {
  n <- 0L
  list(inverse = function(eta) { n <<- n + 1L; m <- LIEN$inverse(eta); if (n == 1L) m else m * 1.01 },
       derivee = LIEN$derivee, probabilite = LIEN$probabilite, canonique = FALSE,
       derivee_seconde = if (neg) function(eta) {
         mu <- LIEN$inverse(eta)
         2 * S$D * (LIEN$derivee(eta) / mu)^2 / (S$D / mu - S$E)
       } else LIEN$derivee_seconde)
}
verifier("B confirmation à la convergence numérique (#600, constat C1 d'audit) : jeu S, départ beta^, force bruitée (k = 1,01), lien non canonique ; J définie négative -> non-convergence, motif_fisher demi_pas, motif plafond (3742a3e : convergence, fisher) ; vraie J -> convergence, fisher, 0 itération, 30 demi-pas", {
  f <- ajuster(XS, S$E, S$D, lien_numerique(TRUE), FS$coefficients)
  g <- ajuster(XS, S$E, S$D, lien_numerique(FALSE), FS$coefficients)
  tous(non_confirmee = if (identical(f$convergence, FALSE) && identical(f$motif_fisher, "demi_pas") &&
                           identical(f$motif, "plafond")) TRUE
                       else paste(f$convergence, f$motif, format(f$motif_fisher)),
       vraie_J = if (isTRUE(g$convergence) && identical(g$algorithme, "fisher") && identical(g$iterations, 0L) &&
                     identical(g$demi_pas, 30L)) TRUE
                 else paste(g$convergence, g$motif, format(g$algorithme), g$iterations, g$demi_pas))
})
# Coût de la confirmation (#600 ; F2) : le point rendu est évalué une fois,
# le bloc final lit cette évaluation ; sur un passage confirmé à son premier
# arrêt candidat (jeu S, FS$iterations = 5 itérations), lien$derivee est
# appelée FS$iterations + 1 fois (inchangé : 6 avant et après #600,
# mesurés), lien$derivee_seconde une fois (J au point rendu ; 0 avant).
verifier("B coût de la confirmation (#600, F2) : jeu S, brass -> FS$iterations + 1 appels de lien$derivee, 1 appel de lien$derivee_seconde, résultat identical() à FS", {
  n1 <- 0L; n2 <- 0L
  l <- LIEN
  l$derivee <- function(eta) { n1 <<- n1 + 1L; LIEN$derivee(eta) }
  l$derivee_seconde <- function(eta) { n2 <<- n2 + 1L; LIEN$derivee_seconde(eta) }
  f <- ajuster(XS, S$E, S$D, l, c(0, 1))
  tous(identique = if (identical(f, FS)) TRUE else "résultat différent de FS",
       derivee = if (identical(n1, FS$iterations + 1L)) TRUE else paste("appels de derivee", n1),
       derivee_seconde = if (identical(n2, 1L)) TRUE else paste("appels de derivee_seconde", n2))
})
# Garde de chol(H) au second passage (#597, m1 de la revue finale d'audit) :
# plan (1, (0, 1, 2)), E^c = 100, D = (5, 0, 0), départ (0, -800), lien de
# Brass : au premier itéré du second passage, J est finie mais non définie
# positive (chol() en échec, une fois ; instrumentation par un chol()
# substitué dans l'environnement d'une copie du socle), repli sur le pas de
# Fisher, qui échoue (motif demi_pas). Sans le tryCatch, chol() lève une
# erreur (mutation mesurée).
verifier("B garde de chol(H) au second passage (#597, m1) : X = (1, (0, 1, 2)), E^c = 100, D = (5, 0, 0), départ (0, -800), brass -> aucune erreur, non-convergence, motif demi_pas, motif_fisher demi_pas ; chol() en échec une fois, aucun chol() réussi", {
  n_ok <- 0L; n_err <- 0L
  env <- new.env(parent = environment(ajuster))
  env$chol <- function(x, ...) {
    r <- tryCatch(base::chol(x, ...), error = function(e) e)
    if (inherits(r, "error")) { n_err <<- n_err + 1L; stop(r) }
    n_ok <<- n_ok + 1L
    r
  }
  f_ <- ajuster
  environment(f_) <- env
  f <- tryCatch(f_(cbind(1, c(0, 1, 2)), rep(100, 3), c(5, 0, 0), LIEN, c(0, -800)),
                error = function(e) paste("erreur :", conditionMessage(e)))
  if (is.character(f)) f
  else tous(issue = if (identical(f$convergence, FALSE) && identical(f$motif, "demi_pas") &&
                        identical(f$motif_fisher, "demi_pas")) TRUE
                    else paste(f$convergence, f$motif, f$motif_fisher),
            chol = if (identical(c(n_ok, n_err), c(0L, 1L))) TRUE else paste("chol réussis", n_ok, "en échec", n_err))
})
# Échelle du seuil de la règle d'acceptation (n2 de l'audit) : départ
# beta^ + (0, t), même lien substitué (k = 1,01) ; décrément de Newton
# recalculé ici par le pas de Fisher d = I^-1 U (même pas, en arithmétique
# exacte, que celui du socle par QR) et rapporté au seuil
# seuil_decrement(), EPSILON_DEVIANCE_POSITIONNEMENT (|dev| + 0,1) +
# epsilon machine somme D (#597, P1) : rapport
# 0,80 à t = 2e-7 (acceptation), 1,80 à t = 3e-7 (refus) (valeurs mesurées).
rapport_seuil <- function(b) {
  eta <- drop(XS %*% b); mu <- LIEN$inverse(eta); d1 <- LIEN$derivee(eta); m <- S$E * mu
  w <- S$E * d1^2 / mu; I <- crossprod(XS, w * XS); U <- crossprod(XS, (S$D - m) * d1 / mu)
  d <- solve(I, U)
  t_ <- S$D * log(S$D / m); t_[S$D == 0] <- 0
  sum(d * (I %*% d)) / (tablexp:::EPSILON_DEVIANCE_POSITIONNEMENT * (abs(2 * sum(t_ - (S$D - m))) + 0.1) +
                          .Machine$double.eps * sum(S$D))
}
verifier("B échelle du seuil de la règle d'acceptation (n2) : demi-pas épuisés, décrément de Newton à 0,8 fois le seuil (départ beta^ + (0 ; 2e-7)) -> convergence numérique au départ ; à 1,8 fois le seuil (départ beta^ + (0 ; 3e-7)) -> non-convergence, motif demi_pas", {
  b1 <- FS$coefficients + c(0, 2e-7); b2 <- FS$coefficients + c(0, 3e-7)
  r1 <- rapport_seuil(b1); r2 <- rapport_seuil(b2)
  a <- ajuster(XS, S$E, S$D, lien_bruite(1.01), b1)
  r <- ajuster(XS, S$E, S$D, lien_bruite(1.01), b2)
  tous(rapports = if (r1 > 0.5 && r1 < 1 && r2 > 1 && r2 < 2) TRUE else paste("rapports", signif(r1, 4), signif(r2, 4)),
       sous = if (isTRUE(a$convergence) && identical(a$coefficients, b1) && identical(a$demi_pas, 30L)) TRUE
              else paste("sous le seuil :", a$convergence, a$motif),
       dessus = if (identical(r$convergence, FALSE) && identical(r$motif, "demi_pas") && identical(r$demi_pas, 30L)) TRUE
                else paste("au-dessus du seuil :", r$convergence, r$motif))
})
# Arrêt après un pas raccourci (#588, règle R2a d'actuary-approfondi ;
# règle du lissage wh_poisson, lisser_poisson() ; étendue au pas complet
# par #603, decrement_sous_seuil()) : une variation relative sous
# EPSILON_DEVIANCE_POSITIONNEMENT après des demi-pas n'arrête que si le
# décrément de Newton du pas complet depuis l'itéré passe le seuil de la
# règle d'épuisement. Distance à l'optimum mesurée par sqrt(U' I^-1 U)
# (score U, information de Fisher I au point rendu).
distance_optimum <- function(X, E, D, b) {
  eta <- drop(X %*% b); mu <- LIEN$inverse(eta); d1 <- LIEN$derivee(eta); m <- E * mu
  I <- crossprod(X, (E * d1^2 / mu) * X); U <- crossprod(X, (D - m) * d1 / mu)
  sqrt(sum(U * solve(I, U)))
}
verifier("B arrêt après un pas raccourci, jeu pathologique (9 cellules, une à D = 1e7 pour E^c = 41,4) : pas raccourci à variation relative sous le seuil mais décrément de Newton au-dessus -> l'algorithme poursuit : non-convergence, motif plafond (avant la règle : convergence déclarée en 2 itérations, 31 demi-pas, sqrt(U' I^-1 U) = 2357 ; valeurs mesurées)", local({
  q <- c(0.00724883, 0.0564605, 0.0448034, 0.00850552, 0.337538, 0.417143, 0.382522, 0.0442576, 0.159014)
  E <- c(927.618, 30757.3, 886.073, 0.00273973, 14558.4, 11063.9, 41.4157, 0.0682414, 67781.7)
  D <- c(4, 1317, 0, 0, 3521, 34192, 1e7, 0, 32)
  f <- ajuster(cbind(1, stats::qlogis(q)), E, D, LIEN, c(0, 1))
  if (identical(f$convergence, FALSE) && identical(f$motif, "plafond")) TRUE
  else paste("convergence", f$convergence, "motif", f$motif, "itérations", f$iterations, "demi_pas", f$demi_pas)
}))
verifier("B arrêt après un pas raccourci, bruit d'arrondi près de l'optimum (60 cellules, E^c ~ 1e8, somme D = 2,7e8) : demi-pas effectués, décrément sous le seuil -> convergence, sqrt(U' I^-1 U) <= 1e-5 au point rendu (mesuré 4,6e-7 ; 5 itérations, 14 demi-pas, compteurs non contrôlés)", local({
  a <- 30:89
  qr_ <- stats::plogis(-9 + 0.09 * a)
  qt <- stats::plogis(-0.3 + 1.05 * stats::qlogis(qr_))
  E <- 1e8 * (1 + 0.5 * sin(a))
  m <- -E * log1p(-qt)
  D <- round(m + sqrt(m) * sin(7 * a))
  X <- cbind(1, stats::qlogis(qr_))
  f <- ajuster(X, E, D, LIEN, c(0, 1))
  if (!isTRUE(f$convergence)) paste("motif", f$motif)
  else {
    r <- distance_optimum(X, E, D, f$coefficients)
    tous(demi = if (f$demi_pas > 0L) TRUE else "aucun demi-pas : le cas ne teste plus la règle",
         optimum = if (is.finite(r) && r <= 1e-5) TRUE else paste("sqrt(U' I^-1 U)", signif(r, 4)))
  }
}))
verifier("B témoin exact : lien log sur une constante -> e^beta^ = somme D / somme E^c (forme close) à 1e-12 près ; information somme m^ ; covariance 1 / somme D", {
  f <- ajuster(matrix(1, nrow(S), 1L), S$E, S$D, tablexp:::LIENS_POSITIONNEMENT$glm_reference, 0)
  tous(conv = isTRUE(f$convergence),
       mu = proche(exp(f$coefficients), sum(S$D) / sum(S$E), 1e-12, 0),
       info = proche(f$information[1L, 1L], sum(S$D), 1e-10, 0),
       cov = proche(f$covariance[1L, 1L], 1 / sum(S$D), 1e-10, 0))
})
verifier("B témoin : déviance de départ non finie (eta = -1000 : m = 0 où D > 0) -> non-convergence, motif demi_pas, aucune estimation", {
  f <- ajuster(XS, S$E, S$D, LIEN, c(-1000, 0))
  identical(f$convergence, FALSE) && identical(f$motif, "demi_pas") && is.null(f$coefficients)
})
verifier("B socle : entrées hors domaine (exposition nulle, décès non entier, départ de mauvaise longueur, X entier) -> erreur de programmation", tous(
  e = programmation(erreur_de(ajuster(XS, replace(S$E, 1L, 0), S$D, LIEN, c(0, 1)))),
  d = programmation(erreur_de(ajuster(XS, S$E, replace(S$D, 1L, 1.5), LIEN, c(0, 1)))),
  p = programmation(erreur_de(ajuster(XS, S$E, S$D, LIEN, 0))),
  x = programmation(erreur_de(ajuster(matrix(1L, nrow(S), 2L), S$E, S$D, LIEN, c(0, 1))))))
verifier("B recoupement par stats::glm (critère 3 amendé, G7) : réponse D / E^c, poids E^c, quasipoisson au lien de Brass -> estimations à 1e-8, erreurs types (dispersion = 1) et covariance à 1e-6, déviance à 1e-10, attendus à 1e-8 près", {
  g <- recoupement_glm(S$D, S$E, S$q)
  tous(coef = proche(FS$coefficients, g$coefficients, 1e-8, 0),
       se = proche(sqrt(diag(FS$covariance)), g$erreur_type, 1e-6, 0),
       cov = proche(FS$covariance[1L, 2L], g$covariance, 1e-6, 0),
       dev = proche(FS$deviance, g$deviance, 1e-10, 0),
       m = proche(FS$attendus, g$attendus, 1e-8, 0))
})

# --- C. Étape positionnement, méthode brass (appel direct) -------------------------

EXPO_S <- data.frame(age = S$age, exposition_jours = 0, exposition_centrale = S$E, evenements = as.integer(S$D),
                     sorties_concurrentes = 0L)
T_S <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = stats::plogis(-9 + 0.09 * (40:70))),
                       "S", "importee", "test")
pb <- function(expo = EXPO_S, table = T_S, plage = c(50, 59), segmentation = character(0), par_annee = FALSE, ...) {
  a <- list(exposition = expo, segmentation = segmentation, par_annee = par_annee, convention = "dernier_anniversaire",
            table = table, table_reference = "t", methode = "brass", plage_ages = plage, niveau = 0.95,
            etat_de = "tete")
  m <- list(...)
  a[names(m)] <- m
  do.call(tablexp:::calculer_positionnement, a)
}
RS <- pb()
# Avertissements hors positionnement_ages_sans_cellule_retenue (#592), émis
# une fois, de nombre `nombre` (âges de la plage sans cellule retenue) ; sinon
# tous les avertissements, que le test compare alors à ses attendus et rejette.
hors_etendue <- function(r, nombre) {
  av <- r$avertissements
  i <- av$code == "positionnement_ages_sans_cellule_retenue"
  if (sum(i) != 1L || !identical(av$nombre[i], as.integer(nombre))) return(av)
  av[!i, , drop = FALSE]
}
verifier("C forme de l'objet (G2) : resultat (cellules, coefficients, covariance, ajustement, table_positionnee, etendue_ages (#592)), sans smr ; parametres (… , parametres_estimes 2L, statuts, reference_methode, constantes, depart)", {
  p <- RS$parametres
  tous(resultat = if (identical(names(RS$resultat), c("cellules", "coefficients", "covariance", "ajustement",
                                                    "table_positionnee", "etendue_ages"))) TRUE else paste(names(RS$resultat), collapse = " "),
       parametres = if (identical(names(p), c("methode", "table_reference", "table_nom", "plage_ages", "niveau",
                                              "convention", "appariement_sexe", "parametres_estimes", "statuts",
                                              "reference_methode", "constantes", "depart"))) TRUE else "noms",
       valeurs = if (identical(p$methode, "brass") && identical(p$parametres_estimes, 2L) && identical(p$statuts, SB) &&
                     identical(p$reference_methode, tablexp:::REFERENCE_METHODE_POSITIONNEMENT_BRASS) &&
                     identical(p$constantes, tablexp:::CONSTANTES_POSITIONNEMENT) &&
                     identical(p$depart, c(alpha = 0, beta = 1))) TRUE else "valeurs")
})
verifier("C coefficients, covariance, ajustement égaux au socle sur les cellules retenues (identité exacte) ; colonnes dans l'ordre de G2 ; ddl = n - 2 integer, dispersion X2 / ddl, état produite", {
  co <- RS$resultat$coefficients; cv <- RS$resultat$covariance; aj <- RS$resultat$ajustement
  tous(colonnes = if (identical(names(co), c("parametre", "estimation", "erreur_type")) &&
                      identical(names(cv), c("parametre_1", "parametre_2", "covariance", "correlation")) &&
                      identical(names(aj), c("cellules_retenues", "observes", "attendus", "log_vraisemblance", "deviance",
                                             "khi2_pearson", "ddl", "dispersion", "iterations", "demi_pas", "algorithme",
                                             "etat")))
                   TRUE else "colonnes",
       coef = if (identical(co$parametre, c("alpha", "beta")) && identical(co$estimation, FS$coefficients) &&
                  identical(co$erreur_type, sqrt(diag(FS$covariance)))) TRUE else "coefficients",
       cov = if (identical(cv$covariance, FS$covariance[1L, 2L]) &&
                 identical(cv$correlation, FS$covariance[1L, 2L] / sqrt(FS$covariance[1L, 1L] * FS$covariance[2L, 2L])))
               TRUE else "covariance",
       aj = if (identical(aj$cellules_retenues, 10L) && identical(aj$observes, as.integer(sum(S$D))) &&
                identical(aj$attendus, sum(FS$attendus)) && identical(aj$deviance, FS$deviance) &&
                identical(aj$log_vraisemblance, FS$log_vraisemblance) && identical(aj$khi2_pearson, FS$khi2_pearson) &&
                identical(aj$ddl, 8L) && identical(aj$dispersion, FS$khi2_pearson / 8) &&
                identical(aj$iterations, FS$iterations) && identical(aj$algorithme, "fisher") &&
                identical(FS$algorithme, "fisher") && identical(aj$etat, "produite")) TRUE else "ajustement")
})
verifier("C table positionnée (F4) : mêmes colonnes que sous smr ; qx = expit(alpha^ + beta^ logit q~) à 1e-15 près ; bornes exactes NA_real_ ; bornes asymptotiques = expit(eta^ -+ z se), se^2 = x'Vx, à 1e-14 près ; ordre borne_inf < qx < borne_sup ; état produite (jamais NA)", {
  tp <- RS$resultat$table_positionnee
  a <- FS$coefficients
  l <- stats::qlogis(tp$qx_reference)
  eta <- a[1L] + a[2L] * l
  vc <- FS$covariance
  se <- sqrt(vc[1L, 1L] + 2 * l * vc[1L, 2L] + l^2 * vc[2L, 2L])
  z <- stats::qnorm(0.975)
  tous(colonnes = if (identical(names(tp), c("age", "qx_reference", "qx", "borne_inf_exacte", "borne_sup_exacte",
                                             "borne_inf_asymptotique", "borne_sup_asymptotique", "etat"))) TRUE
                  else "colonnes",
       qx = proche(tp$qx, stats::plogis(eta), 1e-15, 0),
       exactes = if (identical(tp$borne_inf_exacte, rep(NA_real_, 10L)) && identical(tp$borne_sup_exacte, rep(NA_real_, 10L)))
                   TRUE else "bornes exactes",
       inf = proche(tp$borne_inf_asymptotique, stats::plogis(eta - z * se), 1e-14, 0),
       sup = proche(tp$borne_sup_asymptotique, stats::plogis(eta + z * se), 1e-14, 0),
       ordre = if (all(tp$borne_inf_asymptotique < tp$qx & tp$qx < tp$borne_sup_asymptotique)) TRUE else "ordre",
       etat = if (identical(tp$etat, rep("produite", 10L))) TRUE else paste(tp$etat, collapse = " "))
})
verifier("C cellules (G3) : taux_positionne = ln(1 + e^eta^) et attendus_positionnes = E^c taux_positionne sur les cellules retenues (identité avec le socle) ; somme des attendus positionnés = ajustement$attendus", {
  ce <- RS$resultat$cellules
  tous(taux = if (identical(ce$taux_positionne, FS$mu)) TRUE else "taux",
       attendus = if (identical(ce$attendus_positionnes, FS$attendus)) TRUE else "attendus",
       somme = if (identical(sum(ce$attendus_positionnes), RS$resultat$ajustement$attendus)) TRUE else "somme")
})
verifier("C statuts : une ligne par colonne double de coefficients, covariance et table_positionnee, par colonne d'ajustement hors cellules_retenues et etat, et pour taux_positionne et attendus_positionnes de cellules, dans l'ordre", {
  doubles <- function(t) names(t)[vapply(t, is.double, NA) | names(t) == "observes"]
  g <- function(t) SB$grandeur[SB$table == t]
  r <- RS$resultat
  tous(coefficients = if (identical(g("coefficients"), doubles(r$coefficients))) TRUE else "coefficients",
       covariance = if (identical(g("covariance"), doubles(r$covariance))) TRUE else "covariance",
       ajustement = if (identical(g("ajustement"), setdiff(names(r$ajustement), c("cellules_retenues", "etat")))) TRUE
                    else paste(g("ajustement"), collapse = " "),
       table = if (identical(g("table_positionnee"), doubles(r$table_positionnee))) TRUE else "table_positionnee",
       cellules = if (identical(g("cellules"), c("taux_positionne", "attendus_positionnes"))) TRUE else "cellules")
})
verifier("C témoin exact : par_annee empilé ≡ agrégé (exposition et décès répartis sur deux années) -> mêmes estimations, mêmes qx, à 1e-12 près en relatif (maximiseurs égaux en arithmétique exacte, deux ajustements arrêtés chacun à 1e-10 en déviance relative ; écart mesuré 2e-15 sous la règle des demi-pas de #588, 1e-8 avant) ; déviance de l'empilé au moins celle de l'agrégé", {
  e2 <- rbind(transform(EXPO_S, annee = 2020L, exposition_centrale = 0.4 * S$E, evenements = as.integer(S$D %/% 2)),
              transform(EXPO_S, annee = 2021L, exposition_centrale = 0.6 * S$E,
                        evenements = as.integer(S$D - S$D %/% 2)))
  r2 <- pb(expo = e2, par_annee = TRUE)
  tous(coef = proche(r2$resultat$coefficients$estimation, RS$resultat$coefficients$estimation, 1e-12, 0),
       qx = proche(r2$resultat$table_positionnee$qx, RS$resultat$table_positionnee$qx, 1e-12, 0),
       lignes = if (nrow(r2$resultat$table_positionnee) == 10L && nrow(r2$resultat$cellules) == 20L) TRUE else "lignes",
       deviance = if (r2$resultat$ajustement$deviance >= RS$resultat$ajustement$deviance) TRUE else "déviance")
})
verifier("C reproductibilité : deux exécutions identical()", identical(pb(), RS))
verifier("C segmentation par sexe, table ensemble : un ajustement par segment, égal à l'ajustement du segment seul (identité exacte)", {
  e <- rbind(transform(EXPO_S, sexe = "F"), transform(EXPO_S, sexe = "H", evenements = EXPO_S$evenements + 2L))
  r <- pb(expo = e, segmentation = "sexe")
  rh <- pb(expo = transform(EXPO_S, evenements = EXPO_S$evenements + 2L))
  tous(segments = if (identical(r$resultat$ajustement$sexe, c("F", "H")) &&
                      identical(r$resultat$coefficients$sexe, c("F", "F", "H", "H"))) TRUE else "segments",
       f = if (identical(r$resultat$coefficients$estimation[1:2], RS$resultat$coefficients$estimation)) TRUE else "F",
       h = if (identical(r$resultat$coefficients$estimation[3:4], rh$resultat$coefficients$estimation)) TRUE else "H")
})
verifier("C piège de G2 : q~ voisin de 1 à un âge non exposé (1 - 1e-15) -> qx, bornes asymptotiques arrondies à 1, état qx_arrondi_un (bornes exactes NA comptées par na.rm), avertissement qx_arrondi_un citant eta^", {
  t_ <- table_reference(data.frame(age = 40:70, sexe = "ensemble",
                                   qx = c(rep(0.005, 10), 0.01, 0.02, 0.04, 1 - 1e-15, rep(0.5, 17))), "A", "importee", "test")
  e <- data.frame(age = 50:52, exposition_jours = 0, exposition_centrale = 1000, evenements = c(5L, 25L, 90L),
                  sorties_concurrentes = 0L)
  r <- pb(expo = e, table = t_, plage = c(50, 53))
  tp <- r$resultat$table_positionnee
  a <- hors_etendue(r, 1L)  # âge 53 extrapolé (#592)
  tous(etat = if (identical(tp$etat, c("produite", "produite", "produite", "qx_arrondi_un"))) TRUE else paste(tp$etat, collapse = " "),
       un = if (identical(c(tp$qx[4L], tp$borne_inf_asymptotique[4L], tp$borne_sup_asymptotique[4L]), c(1, 1, 1))) TRUE
            else "valeurs",
       avert = if (identical(a$code, "qx_arrondi_un") &&
                   startsWith(a$message, "Positionnement (méthode brass) : 1 ligne(s) de la table positionnée où une") &&
                   grepl("âge 53, eta^ = ", a$message, fixed = TRUE) &&
                   grepl("« qx », « borne_inf_asymptotique », « borne_sup_asymptotique »", a$message, fixed = TRUE))
                 TRUE else "avertissement")
})

verifier("C état qx_arrondi_zero (m1, décision d'actuary-approfondi ; #593) : q~ = e^-390 à un âge non exposé -> eta^ < ln(2^-1075), environ -745,13 (-760,9 mesuré) : qx et borne inférieure asymptotique arrondies à 0, état qx_arrondi_zero, avertissement de même code citant eta^ et le seuil ; la force taux_positionne de la cellule vaut 0 elle aussi", {
  t_ <- table_reference(data.frame(age = 40:70, sexe = "ensemble",
                                   qx = c(rep(0.005, 10), 0.01, 0.02, 0.04, exp(-390), rep(0.5, 17))), "Z", "importee", "test")
  e <- data.frame(age = 50:52, exposition_jours = 0, exposition_centrale = 1000, evenements = c(5L, 25L, 90L),
                  sorties_concurrentes = 0L)
  r <- pb(expo = e, table = t_, plage = c(50, 53))
  tp <- r$resultat$table_positionnee
  ce <- r$resultat$cellules
  a <- hors_etendue(r, 1L)  # âge 53 extrapolé (#592)
  tous(etat = if (identical(tp$etat, c("produite", "produite", "produite", "qx_arrondi_zero"))) TRUE
              else paste(tp$etat, collapse = " "),
       zero = if (identical(tp$qx[4L], 0) && identical(tp$borne_inf_asymptotique[4L], 0)) TRUE else "valeurs",
       force = if (identical(ce$taux_positionne[4L], 0)) TRUE else paste("taux", ce$taux_positionne[4L]),
       avert = if (identical(a$code, "qx_arrondi_zero") &&
                   startsWith(a$message, "Positionnement (méthode brass) : 1 ligne(s) de la table positionnée où 0 < q~ < 1") &&
                   grepl("inférieur à ln(2^-1075) (environ -745,13)", a$message, fixed = TRUE) &&
                   grepl("âge 53, eta^ = -", a$message, fixed = TRUE) &&
                   grepl("valeur(s) égale(s) à 0 : « qx », « borne_inf_asymptotique »", a$message, fixed = TRUE))
                 TRUE else paste(a$code, collapse = " "))
})
verifier("C état qx_arrondi_zero par la seule borne inférieure (#593 ; avis d'actuary-approfondi, m1 de l'audit) : q~ = e^-369 à un âge non exposé -> eta^ environ -719,7, au-dessus de ln(2^-1075) : qx positif sous-normal, force taux_positionne positive, borne inférieure asymptotique 0 ; état qx_arrondi_zero (un état calculé sur qx seul rendrait « produite ») ; l'avertissement ne cite que « borne_inf_asymptotique »", {
  t_ <- table_reference(data.frame(age = 40:70, sexe = "ensemble",
                                   qx = c(rep(0.005, 10), 0.01, 0.02, 0.04, exp(-369), rep(0.5, 17))), "Z", "importee", "test")
  e <- data.frame(age = 50:52, exposition_jours = 0, exposition_centrale = 1000, evenements = c(5L, 25L, 90L),
                  sorties_concurrentes = 0L)
  r <- pb(expo = e, table = t_, plage = c(50, 53))
  tp <- r$resultat$table_positionnee
  ce <- r$resultat$cellules
  a <- hors_etendue(r, 1L)  # âge 53 extrapolé (#592)
  tous(qx = if (tp$qx[4L] > 0 && tp$qx[4L] < .Machine$double.xmin) TRUE else paste("qx", tp$qx[4L]),
       force = if (ce$taux_positionne[4L] > 0) TRUE else paste("taux", ce$taux_positionne[4L]),
       borne = if (identical(tp$borne_inf_asymptotique[4L], 0)) TRUE else paste("borne", tp$borne_inf_asymptotique[4L]),
       etat = if (identical(tp$etat, c("produite", "produite", "produite", "qx_arrondi_zero"))) TRUE
              else paste(tp$etat, collapse = " "),
       avert = if (identical(a$code, "qx_arrondi_zero") &&
                   grepl("valeur(s) égale(s) à 0 : « borne_inf_asymptotique ».", a$message, fixed = TRUE) &&
                   !grepl("« qx »", a$message, fixed = TRUE))
                 TRUE else paste(a$code, collapse = " "))
})
verifier("C priorité de qx_arrondi_un et qx publié à 0 (n1 de l'audit) : jeu de 3 cellules (E^c = 100 ; D = 0, 1, 3) et q~ = e^-369 non exposé -> eta^ = -786,48 environ, qx = 0, borne inférieure 0, borne supérieure 1 : état qx_arrondi_un, et l'avertissement qx_arrondi_un cite aussi les colonnes égales à 0 ; aucun avertissement qx_arrondi_zero", {
  t_ <- table_reference(data.frame(age = 40:70, sexe = "ensemble",
                                   qx = c(rep(0.005, 10), 0.01, 0.02, 0.04, exp(-369), rep(0.5, 17))), "Z", "importee", "test")
  e <- data.frame(age = 50:52, exposition_jours = 0, exposition_centrale = 100, evenements = c(0L, 1L, 3L),
                  sorties_concurrentes = 0L)
  r <- pb(expo = e, table = t_, plage = c(50, 53))
  tp <- r$resultat$table_positionnee
  a <- hors_etendue(r, 1L)  # âge 53 extrapolé (#592)
  tous(ligne = if (identical(tp$etat[4L], "qx_arrondi_un") && identical(tp$qx[4L], 0) &&
                   identical(tp$borne_inf_asymptotique[4L], 0) && identical(tp$borne_sup_asymptotique[4L], 1)) TRUE
               else paste(tp$etat[4L], tp$qx[4L]),
       avert = if (identical(a$code, "qx_arrondi_un") &&
                   grepl("valeur(s) égale(s) à 1 : « borne_sup_asymptotique » ; valeur(s) égale(s) à 0 : « qx », « borne_inf_asymptotique »",
                         a$message, fixed = TRUE)) TRUE else paste(a$code, collapse = " "),
       # Phrase des zéros (#597, point 6 ; avis d'actuary-approfondi).
       phrase = if (grepl("qx_arrondi_un l'emporte", a$message, fixed = TRUE)) TRUE else "phrase des zéros absente",
       # La phrase sur eta >= 54 ln 2 ne porte que sur les valeurs égales à 1
       # (#593 ; ici qx = 0 est calculé en eta^ = -786,48).
       chaine = if (grepl("Chaque valeur égale à 1 citée est calculée en un eta", a$message, fixed = TRUE) &&
                    !grepl("Chaque valeur citée", a$message, fixed = TRUE)) TRUE else "phrase des valeurs égales à 1")
})
verifier("C constantes restituées marquées UTF-8 (texte_moteur(), comme le lissage) : parametres$constantes égal à texte_moteur(CONSTANTES_POSITIONNEMENT), origines non ASCII de codage UTF-8", {
  k <- RS$parametres$constantes
  na <- grepl("[^\001-\177]", k$origine, useBytes = TRUE)
  identical(k, tablexp:::texte_moteur(tablexp:::CONSTANTES_POSITIONNEMENT)) && any(na) && all(Encoding(k$origine[na]) == "UTF-8")
})

# --- D. Refus de l'étape sous brass (valeur calculée à la main) ---------------------

verifier("D table constante sur la plage -> positionnement_non_identifiable (rang 1), segment cité, rang « (colonnes centrées et normées) » (#597, P10)", {
  t_ <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = 0.01), "K", "importee", "test")
  r <- refus_de(pb(table = t_))
  ok <- controle(r, "positionnement", "positionnement_non_identifiable")
  if (!isTRUE(ok)) ok else if (!grepl("sans segmentation (A = ", conditionMessage(r), fixed = TRUE)) "segment"
  else if (!grepl("de rang (colonnes centrées et normées) inférieur à 2", conditionMessage(r), fixed = TRUE)) "rang (#597, P10)"
  else TRUE
})
verifier("D décès dans une seule cellule -> positionnement_existence_non_etablie, rang « (colonnes centrées et normées) » (#597, P10)", {
  e <- EXPO_S; e$evenements <- c(rep(0L, 9L), 17L)
  r <- refus_de(pb(expo = e))
  ok <- controle(r, "positionnement", "positionnement_existence_non_etablie")
  if (!isTRUE(ok)) ok
  else if (!grepl("de rang (colonnes centrées et normées) inférieur à 2", conditionMessage(r), fixed = TRUE)) conditionMessage(r)
  else TRUE
})
verifier("D q~ = 0 à un âge de la plage (cellule exposée) -> taux_table_hors_domaine, âge cité ; q~ = 1 à un âge non exposé -> taux_table_hors_domaine ; q~ = 1 à un âge exposé -> taux_table_egal_un (ordre inchangé)", {
  q0 <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = replace(T_S$qx, 13L, 0)), "Z", "importee", "test")
  # Âge 60 (ligne 21) hors de l'exposition (âges 50 à 59), dans la plage 50 à
  # 60 ; âge 59 (ligne 20) exposé.
  q1 <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = replace(T_S$qx, 21L, 1)), "U", "importee", "test")
  r0 <- refus_de(pb(table = q0))
  r1 <- refus_de(pb(table = q1, plage = c(50, 60)))
  q1e <- table_reference(data.frame(age = 40:70, sexe = "ensemble", qx = replace(T_S$qx, 20L, 1)), "V", "importee", "test")
  tous(zero = controle(r0, "positionnement", "taux_table_hors_domaine"),
       age = if (!is.null(r0) && grepl("(âge(s) « 52 »)", conditionMessage(r0), fixed = TRUE) &&
                 identical(r0$details$ages, 52L)) TRUE else "âge",
       un = controle(r1, "positionnement", "taux_table_hors_domaine"),
       expose = controle(refus_de(pb(table = q1e)), "positionnement", "taux_table_egal_un"))
})
verifier("D aucun décès -> positionnement_sans_deces, message propre à brass (sans « theta = O / A »)", {
  e <- EXPO_S; e$evenements <- 0L
  r <- refus_de(pb(expo = e))
  ok <- controle(r, "positionnement", "positionnement_sans_deces")
  if (!isTRUE(ok)) ok
  else if (grepl("theta = O / A", conditionMessage(r), fixed = TRUE) ||
           !startsWith(conditionMessage(r), "Positionnement (méthode brass)")) conditionMessage(r)
  else TRUE
})
verifier("D segment sans cellule exposée -> positionnement_sans_attendu, message propre à brass", {
  e <- rbind(transform(EXPO_S, sexe = "F"), transform(EXPO_S, sexe = "H", exposition_centrale = 0, evenements = 0L))
  r <- refus_de(pb(expo = e, segmentation = "sexe"))
  ok <- controle(r, "positionnement", "positionnement_sans_attendu")
  if (!isTRUE(ok)) ok
  else if (grepl("theta = O / A", conditionMessage(r), fixed = TRUE) ||
           !grepl("sexe = « H » (A = 0)", conditionMessage(r), fixed = TRUE)) conditionMessage(r)
  else TRUE
})
# Jeu pathologique à 14 âges (une cellule à D = 1e7 pour E^c = 1,61) :
# avant la règle R2a de #588, table produite à alpha^ = -2625 ; sous R2a
# (00d57c3), refus plafond ; second passage (#597, P9), information observée
# écrite D (dmu/deta / mu)^2 (avis d'actuary-approfondi sur Q1 de l'audit de
# (1c)) : convergence (newton_observee, 15 itérations, 93 demi-pas sur le
# socle, motif_fisher plafond ; issue stable sur 40 tirages à +-2 ulp de
# l'exposition), optimum confirmé par BFGS (-l = -44697700,7478966).
nll_brass <- function(b, X, E, D) {
  m <- E * LIEN$inverse(drop(X %*% b))
  -sum(ifelse(D > 0, D * log(m), 0) - m)
}
Q14 <- c(0.00244965, 0.00271095, 0.00301582, 0.00331763, 0.00368808, 0.00404169, 0.00448048, 0.00496275, 0.00549251,
         0.00610648, 0.0067008, 0.00745832, 0.00818078, 0.00906863)
E14 <- c(41046.3, 0.00132871, 1.6104, 356.432, 0.0232733, 32885.7, 0.760111, 3.11617, 0.375062, 0.00399291, 0.0936403,
         0.0302388, 0.179212, 68.3092)
D14 <- c(27635, 0, 1e7, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 157)
verifier("D refus levé par le second passage (#597, P9) : 14 âges, une cellule à D = 1e7 pour E^c = 1,61 -> table positionnée produite, ajustement$algorithme newton_observee, optimum confirmé par BFGS (avant : positionnement_non_convergence, motif plafond, sur 00d57c3)", local({
  t_ <- table_reference(data.frame(age = 50:63, sexe = "ensemble", qx = Q14), "P", "importee", "test")
  e <- data.frame(age = 50:63, exposition_jours = 0, exposition_centrale = E14, evenements = as.integer(D14),
                  sorties_concurrentes = 0L)
  r <- tryCatch(pb(expo = e, table = t_, plage = c(50, 63)), refus_tablexp = function(e) e)
  if (inherits(r, "condition")) return(conditionMessage(r))
  X <- cbind(1, stats::qlogis(Q14))
  b <- r$resultat$coefficients$estimation
  v <- nll_brass(b, X, E14, D14)
  best <- Inf
  for (st in list(b, b + c(1e-3, 0), b + c(0, 1e-3), b + c(1, 0.2))) {
    o <- tryCatch(stats::optim(st, nll_brass, X = X, E = E14, D = D14, method = "BFGS",
                               control = list(reltol = 1e-15, maxit = 1e4)), error = function(e) NULL)
    if (!is.null(o) && is.finite(o$value)) best <- min(best, o$value)
  }
  tous(algorithme = if (identical(r$resultat$ajustement$algorithme, "newton_observee")) TRUE
                    else paste("algorithme", r$resultat$ajustement$algorithme),
       optimum = if (is.finite(best) && v <= best + 1e-10 * abs(best)) TRUE
                 else sprintf("-l %.15g, BFGS %.15g", v, best))
}))
# Arrêt réservé aux pas de Newton-Raphson dans le second passage (précédent
# K2) : dérivée seconde substituée, NaN là où dmu/deta et mu ont un carré nul
# en double (information observée NaN, comme sous l'écriture D (dmu/deta)^2 /
# mu^2 antérieure à l'avis sur Q1) : chaque pas est alors un repli de Fisher.
# Avec la règle : refus, motif plafond aux deux passages ; sans la règle
# (copie du socle mesurée par la session de codage) : convergence déclarée
# en 33 itérations loin de l'optimum, sqrt(U' I^-1 U) = 19,8. Issue stable
# sur 40 tirages à +-2 ulp de l'exposition (avec la règle : 40 refus ; sans
# la règle : 40 convergences à sqrt(U' I^-1 U) voisin de 20).
verifier("B second passage, repli de Fisher forcé (information observée NaN, dérivée seconde substituée), jeu à 14 âges -> aucun arrêt sur un pas de repli : non-convergence, motif plafond, motif_fisher plafond", local({
  l <- LIEN
  l$derivee_seconde <- function(eta) {
    d <- LIEN$derivee_seconde(eta)
    d[LIEN$derivee(eta)^2 == 0 & LIEN$inverse(eta)^2 == 0] <- NaN
    d
  }
  f <- ajuster(cbind(1, stats::qlogis(Q14)), E14, D14, l, c(0, 1))
  if (identical(f$convergence, FALSE) && identical(f$motif, "plafond") && identical(f$motif_fisher, "plafond")) TRUE
  else paste("convergence", f$convergence, "motif", f$motif, "motif_fisher", f$motif_fisher)
}))
verifier("D non-convergence (socle substitué dans une copie de calculer_positionnement(), motifs plafond et demi_pas) -> positionnement_non_convergence, deux passages cités, segments et motifs des deux passages cités, details$motif (second passage) et details$motif_fisher par segment (#597, P9)", {
  f <- tablexp:::calculer_positionnement
  env <- new.env(parent = asNamespace("tablexp"))
  motifs <- c("plafond", "demi_pas")
  k <- 0L
  env$ajuster_poisson_lien <- function(...) {
    k <<- k + 1L
    list(convergence = FALSE, motif = motifs[k], iterations = 100L, demi_pas = 0L, motif_fisher = rev(motifs)[k])
  }
  environment(f) <- env
  e <- rbind(transform(EXPO_S, sexe = "F"), transform(EXPO_S, sexe = "H"))
  r <- refus_de(f(e, "sexe", FALSE, "dernier_anniversaire", T_S, "t", "brass", c(50, 59), 0.95, "tete"))
  ok <- controle(r, "positionnement", "positionnement_non_convergence")
  if (!isTRUE(ok)) ok
  else if (!identical(r$details$motif, c("plafond", "demi_pas")) ||
           !identical(r$details$motif_fisher, c("demi_pas", "plafond")) ||
           !grepl("motif(s) « plafond », « demi_pas » du second passage ; motif(s) « demi_pas », « plafond » de l'algorithme de Fisher",
                  conditionMessage(r), fixed = TRUE) ||
           !grepl("ni l'algorithme de Fisher, ni, en second passage depuis le même départ, l'algorithme de Newton-Raphson",
                  conditionMessage(r), fixed = TRUE) ||
           !grepl("information finale non définie positive", conditionMessage(r), fixed = TRUE) ||
           !grepl("2 segment(s)", conditionMessage(r), fixed = TRUE)) conditionMessage(r)
  else TRUE
})

# --- F. Segments saturés sous la validation positionnee (m2, décision d'actuary-approfondi) ---
# Segment F : jeu S (10 cellules retenues) ; segment H : deux cellules
# retenues (âges 50 et 51), n_s = p = 2 : D_c = A_c à la convergence près.

EXPO_SAT <- rbind(transform(EXPO_S, sexe = "F"),
                  transform(EXPO_S, sexe = "H", exposition_centrale = c(1000, 1000, rep(0, 8)),
                            evenements = c(8L, 20L, rep(0L, 8))))
cv_sat <- function(expo, segmentation) {
  p <- pb(expo = expo, segmentation = segmentation)
  list(p = p, v = tablexp:::calculer_validation(expo, segmentation, FALSE, "dernier_anniversaire", T_S, "t", "positionnee",
                                                c(50, 59), c(50, 52), 0.95, 99, 7L, p, NULL, NULL, "tete"))
}
verifier("F segment saturé (n_s = p = 2) : ajustement H interpolant (attendus = D à 1e-8 près, ddl 0, état dispersion_non_definie, aucun demi-pas dans les deux segments : règle des demi-pas de #588, 18 demi-pas sur H avant) ; SMR global non_etabli_sous_positionnement (segment F non saturé) ; sous-groupes : segment H et segment_tranche H x [50, 51] contraint_par_positionnement, segment F, tranches mêlant F et H non_etabli_sous_positionnement", {
  r <- cv_sat(EXPO_SAT, "sexe")
  aj <- r$p$resultat$ajustement
  ce <- r$p$resultat$cellules
  st <- r$v$resultat$statistiques
  et <- function(k) st$etat[match(k, paste(st$statistique, st$grandeur, sep = "/"))]
  sg <- r$v$resultat$sous_groupes
  e_ <- function(reg, sexe, debut) sg$etat[sg$regroupement == reg & (is.na(sexe) | sg$sexe %in% sexe) &
                                            (is.na(debut) | sg$tranche_debut %in% debut)]
  h <- ce$sexe == "H" & ce$etat == "retenue"
  tous(interpole = proche(ce$attendus_positionnes[h], as.numeric(ce$evenements[h]), 1e-8, 0),
       demi = if (identical(aj$demi_pas, c(0L, 0L))) TRUE else paste("demi_pas", paste(aj$demi_pas, collapse = " ")),
       ajustement = if (identical(aj$ddl, c(8L, 0L)) && identical(aj$etat, c("produite", "dispersion_non_definie")))
                      TRUE else "ajustement",
       smr = if (identical(et("smr/p_centrale"), "non_etabli_sous_positionnement")) TRUE else et("smr/p_centrale"),
       seg_h = if (identical(e_("segment", "H", NA), "contraint_par_positionnement")) TRUE else e_("segment", "H", NA),
       seg_f = if (identical(e_("segment", "F", NA), "non_etabli_sous_positionnement")) TRUE else e_("segment", "F", NA),
       st_h = if (identical(e_("segment_tranche", "H", 50), "contraint_par_positionnement")) TRUE
              else e_("segment_tranche", "H", 50),
       tranche = if (identical(e_("tranche", NA, 50), "non_etabli_sous_positionnement")) TRUE else e_("tranche", NA, 50))
})
verifier("F tous les segments saturés (ddl = n - p S = 0) : grandeurs sous H0 du SMR global, p asymptotiques de X2 et G2, signes, suites et Wilcoxon contraint_par_positionnement (priorité de la règle ddl = 0), état que nomme le statut de ces lignes (#650) ; signes/esperance_positifs_h0 produite ; aucun tirage", {
  e <- EXPO_SAT[EXPO_SAT$sexe == "H", setdiff(names(EXPO_SAT), "sexe")]
  r <- cv_sat(e, character(0))
  st <- r$v$resultat$statistiques
  et <- function(k) st$etat[match(k, paste(st$statistique, st$grandeur, sep = "/"))]
  k <- c("smr/borne_inf_exacte", "smr/p_centrale", "smr/p_racine_cubique", "khi2_pearson/p_asymptotique",
         "deviance/p_asymptotique")
  t_ <- st$statistique %in% c("signes", "runs", "wilcoxon") & is.na(st$valeur) &
    !(st$grandeur %in% c("p_monte_carlo", "erreur_monte_carlo"))
  tous(tests = if (sum(t_) == 12L && all(st$etat[t_] == "contraint_par_positionnement") &&
                   all(grepl("contraint_par_positionnement", st$statut[t_], fixed = TRUE))) TRUE else "signes, suites, Wilcoxon",
       esperance = if (identical(et("signes/esperance_positifs_h0"), "produite")) TRUE else "esperance_positifs_h0",
       etats = if (all(et(k) == "contraint_par_positionnement")) TRUE else paste(et(k), collapse = " "),
       ddl = if (identical(st$valeur[st$statistique == "khi2_pearson" & st$grandeur == "ddl"], 0)) TRUE else "ddl",
       tirages = if (identical(r$v$resultat$monte_carlo$tirages_effectues, 0L)) TRUE else "tirages")
})

# --- E. Construction : TD 88-90, portefeuille simulé, validation positionnee ----------
# Loi vraie : logit q = -0,3 + 0,95 logit q_TD (statut importee : table
# calculée ici, non embarquée).

TD <- table_embarquee("TD 88-90")
ALPHA_V <- -0.3
BETA_V <- 0.95
T_V <- table_reference(data.frame(age = TD$age, sexe = TD$sexe, qx = stats::plogis(ALPHA_V + BETA_V * stats::qlogis(TD$qx))),
                       "Brass sur TD 88-90", "importee", "loi vraie du test de #588")
PERIODE <- list(debut = D("2015-01-01"), fin = D("2024-12-31"))
JEU <- local({
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  loi <- list(deces = list(table = T_V, facteurs = c(H = 1, F = 1)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme", n = 20000, proportion_hommes = 0.5, age_min = 30, age_max = 75, origine = D("2005-01-01"))
  simuler_portefeuille(loi, pf, PERIODE, 22311217L)
})
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
           date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
POS <- list(methode = "brass", table_reference = "td", plage_ages = c(35, 85), niveau = 0.95)
VAL <- list(table_reference = "td", relation_table = "positionnee", plage_ages = c(35, 85),
            tranches_age = c(35, 55, 70), niveau = 0.95, replications = 99)
PLAN <- list(transition = list(depart = "vivant", arrivee = "deces"), periode = PERIODE, delai_declaration = 0,
             segmentation = character(0), graine = 22311218L,
             validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                                   usage_declare = character(0)),
             etapes = list(donnees = list(exclusions = character(0)),
                           exposition = list(convention = "plus_fine", par_annee = FALSE),
                           positionnement = POS, validation = VAL))
X <- construire_table(JEU, ROLES, PLAN, tables_reference = list(td = TD))
P <- X$etapes$positionnement
V <- X$etapes$validation
verifier("E valider_plan() admet methode = brass ; construction produite, table construite = table positionnée (51 âges, états produite)", {
  tp <- P$resultat$table_positionnee
  is.null(refus_de(valider_plan(PLAN))) && identical(tp$age, 35:85) && all(tp$etat == "produite") &&
    identical(P$parametres$methode, "brass")
})
verifier("E référence réaliste (constat sur un jeu, graine 22311217) : statistique de Wald jointe de (alpha^, beta^) contre la loi vraie (-0,3 ; 0,95), covariance asymptotique restituée, inférieure à qchisq(0,999 ; 2)", {
  co <- P$resultat$coefficients
  cv <- P$resultat$covariance
  vw <- matrix(c(co$erreur_type[1L]^2, cv$covariance, cv$covariance, co$erreur_type[2L]^2), 2L)
  d <- co$estimation - c(ALPHA_V, BETA_V)
  w <- drop(t(d) %*% solve(vw, d))
  if (w < stats::qchisq(0.999, 2)) TRUE else paste("Wald :", signif(w, 4))
})
verifier("E recoupement par stats::glm sur les cellules retenues de la construction (critère 3 amendé) : estimations à 1e-8, erreurs types à 1e-6, déviance à 1e-10 près", {
  ce <- P$resultat$cellules
  r <- ce$etat == "retenue"
  g <- recoupement_glm(ce$evenements[r], ce$exposition_centrale[r], ce$qx_table[r])
  tous(coef = proche(P$resultat$coefficients$estimation, g$coefficients, 1e-8, 0),
       se = proche(P$resultat$coefficients$erreur_type, g$erreur_type, 1e-6, 0),
       dev = proche(P$resultat$ajustement$deviance, g$deviance, 1e-10, 0))
})
verifier("E validation positionnee (G3) : p = 2 lu du positionnement, ddl = n - 2 ; attendus et taux lus tels quels (identité exacte) ; smr_positionnement absent ; p asymptotiques de X2 et G2 = pchisq(., n - 2) ; aucun tirage", {
  st <- V$resultat$statistiques
  val <- function(k) st$valeur[match(k, paste(st$statistique, st$grandeur, sep = "/"))]
  cv <- V$resultat$cellules
  pc <- P$resultat$cellules
  n <- sum(cv$etat == "retenue")
  tous(p = if (identical(V$parametres$parametres_estimes, 2L)) TRUE else "parametres_estimes",
       ddl = if (identical(val("khi2_pearson/ddl"), n - 2) && identical(val("deviance/ddl"), n - 2)) TRUE else "ddl",
       taux = if (identical(cv$taux_positionne, pc$taux_positionne)) TRUE else "taux",
       attendus = if (identical(cv$attendus, pc$attendus_positionnes)) TRUE else "attendus",
       sans_smr = if (!("smr_positionnement" %in% names(cv))) TRUE else "smr_positionnement présent",
       p_x2 = proche(val("khi2_pearson/p_asymptotique"),
                     stats::pchisq(val("khi2_pearson/statistique"), n - 2, lower.tail = FALSE), 0, 0),
       p_g2 = proche(val("deviance/p_asymptotique"),
                     stats::pchisq(val("deviance/statistique"), n - 2, lower.tail = FALSE), 0, 0),
       tirages = if (identical(V$resultat$monte_carlo$tirages_effectues, 0L)) TRUE else "tirages")
})
# Signes et Wilcoxon après ajustement : aucune p, ni grandeur dont elle dérive (#650).
NE_650 <- c(paste0("signes/", c("statistique", "p_asymptotique", "p_exacte")),
            paste0("wilcoxon/", c("variance", "statistique", "p_asymptotique", "p_exacte")))
verifier("E validation positionnee, états (G3) : non_etabli_sous_positionnement pour les espérances sous H0, variance_h0, fluctuation, Monte-Carlo, grandeurs sous H0 du SMR (brass), signes et Wilcoxon (#650) ; suites et signes/esperance_positifs_h0 produites ; sous-groupes à cellule retenue non_etabli_sous_positionnement ; hypothèse nulle et statuts de la méthode", {
  st <- V$resultat$statistiques
  et <- function(k) st$etat[match(k, paste(st$statistique, st$grandeur, sep = "/"))]
  ne <- c("residus/esperance_au_dela_2", "residus/esperance_au_dela_3", "khi2_pearson/variance_h0",
          "khi2_pearson/p_monte_carlo", "deviance/erreur_monte_carlo", NE_650, "runs/p_monte_carlo", "wilcoxon/erreur_monte_carlo", "fluctuation/hors_intervalle_exact",
          "fluctuation/esperance_hors_intervalle_asymptotique", "smr/borne_inf_exacte", "smr/p_racine_cubique")
  pr <- c("khi2_pearson/p_asymptotique", "deviance/p_asymptotique", "signes/esperance_positifs_h0",
          paste0("runs/", c("esperance", "variance", "statistique", "p_asymptotique", "p_exacte")),
          paste0("signes/", c("positifs", "effectif")), paste0("wilcoxon/", c("effectif", "w_plus")), "smr/smr")
  sg <- V$resultat$sous_groupes
  tous(non_etablies = if (all(et(ne) == "non_etabli_sous_positionnement")) TRUE else paste(ne[et(ne) != "non_etabli_sous_positionnement"], collapse = " "),
       valeurs_na = if (all(is.na(st$valeur[match(NE_650, paste(st$statistique, st$grandeur, sep = "/"))]))) TRUE else "valeurs",
       produites = if (all(et(pr) == "produite")) TRUE else paste(pr[et(pr) != "produite"], collapse = " "),
       sous_groupes = if (all(sg$etat[sg$cellules_retenues > 0L] == "non_etabli_sous_positionnement") &&
                          all(is.na(sg$p_centrale)) && !anyNA(sg$smr[sg$cellules_retenues > 0L])) TRUE else "sous-groupes",
       h0 = if (identical(V$parametres$hypothese_nulle,
                          tablexp:::selon_etat_de(tablexp:::HYPOTHESE_VALIDATION_POSITIONNEE_AJUSTEE_PAR_ETAT_DE, "tete")))
              TRUE else "hypothèse nulle",
       statuts = if (identical(st$statut, tablexp:::statuts_validation("positionnee", "tete", "brass")$statut[
         tablexp:::statuts_validation("positionnee", "tete", "brass")$statistique != "sous_groupes"])) TRUE else "statuts")
})
verifier("E rapport figé (G5) : titre titre_positionnement_brass, mentions positionnement_brass, _forme, _ecart_note ; validation : validation_positionnee_ajustee, validation_h0_positionnee_ajustee, validation_hypotheses_tests_positionnee_ajustee, validation_monte_carlo_positionnee_ajustee ; aucune mention smr du positionnement ni de la validation positionnee multinomiale", {
  h <- rawToChar(ecrire_rapport(X)); Encoding(h) <- "UTF-8"
  m <- tablexp:::MENTIONS_RAPPORT
  e <- tablexp:::echapper_html
  present <- c("titre_positionnement_brass", "positionnement_brass", "positionnement_brass_forme",
               "positionnement_brass_ecart_note", "validation_positionnee_ajustee", "validation_h0_positionnee_ajustee",
               "validation_hypotheses_tests_positionnee_ajustee", "validation_monte_carlo_positionnee_ajustee")
  absent <- c("positionnement_methode", "positionnement_forme", "positionnement_ecart_note", "validation_positionnee",
              "validation_h0_positionnee", "validation_monte_carlo_positionnee", "validation_hypotheses_tests")
  p <- vapply(present, function(k) grepl(e(m[[k]]), h, fixed = TRUE), NA)
  a <- vapply(absent, function(k) grepl(e(m[[k]]), h, fixed = TRUE), NA)
  tous(presentes = if (all(p)) TRUE else paste(present[!p], collapse = " "),
       absentes = if (!any(a)) TRUE else paste(absent[a], collapse = " "),
       titre_smr = if (!grepl("positionnement par SMR sur une table", h, fixed = TRUE)) TRUE else "titre smr")
})
verifier("E rapport figé (#602) : la mention positionnement_brass nomme le second passage (Newton-Raphson sur l'information observée, depuis le même départ, colonne algorithme de etapes/positionnement/resultat/ajustement) et le rapport figé la porte ; témoin : la mention positionnement_glm_reference (lien canonique, aucun second passage) ne le nomme pas", {
  h <- rawToChar(ecrire_rapport(X)); Encoding(h) <- "UTF-8"
  m <- tablexp:::MENTIONS_RAPPORT
  b <- m[["positionnement_brass"]]
  g <- m[["positionnement_glm_reference"]]
  frag <- paste("puis, s'il échoue, par un second passage depuis le même départ, l'algorithme de Newton-Raphson",
                "sur l'information observée (passage retenu : etapes/positionnement/resultat/ajustement,",
                "colonne algorithme)")
  tous(brass = if (grepl(frag, b, fixed = TRUE)) TRUE else "fragment absent de positionnement_brass",
       rapport = if (grepl(tablexp:::echapper_html(frag), h, fixed = TRUE)) TRUE else "fragment absent du rapport",
       temoin = if (!grepl("Newton-Raphson|second passage", g)) TRUE else "glm_reference nomme le second passage")
})
verifier("E reproductibilité et rejeu : deux constructions identical() hors execution ; rejouer_fiche() sur la fiche écrite puis relue (TD 88-90 relue par son nom dans le package) rend la même construction hors execution, huit premières lignes du bilan conformes", {
  x2 <- construire_table(JEU, ROLES, PLAN, tables_reference = list(td = TD))
  r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(X$fiche)))
  sans <- function(x) { x$execution <- NULL; x }
  tous(deux = if (identical(sans(x2), sans(X))) TRUE else "deux exécutions",
       rejeu = if (identical(sans(r$construction), sans(X)) && all(r$bilan$verdict[1:8] == "conforme")) TRUE
               else "rejeu")
})

# --- G. Refus évitables du socle (#597, P8 à P10 ; spécification d'actuary-approfondi de B66, M1091) ---
# Natures : témoin exact (optimum confirmé par stats::optim, méthode BFGS,
# depuis plusieurs départs : -log-vraisemblance du socle au plus le meilleur
# minimum BFGS à 1e-10 près en relatif) ; valeur calculée à la main (motifs,
# algorithme, rangs) ; valeurs mesurées sur l'arbre de (1c) (itérations,
# demi-pas, état antérieur mesuré sur 00d57c3).
nll_lien <- function(b, X, E, D, lien) {
  m <- E * lien$inverse(drop(X %*% b))
  -sum(ifelse(D > 0, D * log(m), 0) - m)
}
optimum_confirme <- function(f, X, E, D, lien, departs = list(c(0, 1), c(-5, 0.2), c(5, 3), c(0, -1))) {
  best <- Inf
  for (st in c(departs, list(f$coefficients + c(0.3, 0.3)))) {
    o <- tryCatch(stats::optim(st, nll_lien, X = X, E = E, D = D, lien = lien, method = "BFGS",
                               control = list(reltol = 1e-15, maxit = 1e4)), error = function(e) NULL)
    if (!is.null(o) && is.finite(o$value)) best <- min(best, o$value)
  }
  v <- nll_lien(f$coefficients, X, E, D, lien)
  if (is.finite(best) && v <= best + 1e-10 * abs(best)) TRUE
  else sprintf("-l socle %.15g, meilleur BFGS %.15g", v, best)
}
# Jeu n4 (d4.R de la spécification) : deux cellules à D = 0 poussées vers eta
# < -709, où le poids de Fisher vaut 0 ou NaN en double ; avant P8 (mesuré
# sur 00d57c3) : non-convergence, motif demi_pas, sous brass et sous
# glm_reference.
N4 <- list(E = rep(1e4, 5), D = c(0, 0, 1, 30, 900), X = cbind(1, c(-12, -11.8, -1, -0.95, -0.9)),
           Xg = cbind(1, c(-30, -29, -2, -1.9, -1.8)))
verifier("G n4 (P8) sous brass : cellules à D = 0 de poids nul neutralisées -> convergence par l'algorithme de Fisher (11 itérations, 0 demi-pas ; valeurs mesurées), eta^ < -709 sur au moins une cellule, optimum confirmé par BFGS ; score fini", {
  f <- ajuster(N4$X, N4$E, N4$D, LIEN, c(0, 1))
  if (!isTRUE(f$convergence)) paste("motif", f$motif)
  else tous(algorithme = if (identical(f$algorithme, "fisher") && is.null(f$motif_fisher)) TRUE else "algorithme",
            compte = if (identical(f$iterations, 11L) && identical(f$demi_pas, 0L)) TRUE
                     else paste("itérations", f$iterations, "demi_pas", f$demi_pas),
            neutralise = if (min(f$eta) < -709) TRUE else paste("eta min", min(f$eta)),
            score = if (all(is.finite(f$score)) && all(is.finite(f$covariance))) TRUE else "score",
            optimum = optimum_confirme(f, N4$X, N4$E, N4$D, LIEN))
})
verifier("G n4 (P8) sous glm_reference : même mécanisme (e^eta = 0 sous -745) -> convergence par l'algorithme de Fisher, optimum confirmé par BFGS", {
  L3 <- tablexp:::LIENS_POSITIONNEMENT$glm_reference
  f <- ajuster(N4$Xg, N4$E, N4$D, L3, c(0, 1))
  if (!isTRUE(f$convergence)) paste("motif", f$motif)
  else tous(algorithme = if (identical(f$algorithme, "fisher")) TRUE else "algorithme",
            neutralise = if (min(f$eta) < -745) TRUE else paste("eta min", min(f$eta)),
            optimum = optimum_confirme(f, N4$Xg, N4$E, N4$D, L3))
})
# X2 de Pearson à une cellule neutralisée (#597, A1) : sur n4, m^ = 0 en
# double aux deux cellules à D = 0 (eta^ < ln(2^-1075)) ; le terme 0/0 est
# mis à sa limite exacte, 0 (avant : X2 NaN sous brass et glm_reference,
# mesuré sur 1affe33).
verifier("G n4 (#597, A1) : X2 de Pearson fini sous brass et glm_reference, égal au bit à la somme de (D - m^)^2 / m^ sur les cellules où m^ > 0 (deux cellules à m^ = 0 et D = 0)", {
  x2 <- function(X, lien) {
    f <- ajuster(X, N4$E, N4$D, lien, c(0, 1))
    m <- f$attendus
    k <- m > 0
    if (!isTRUE(f$convergence)) paste("motif", f$motif)
    else if (!identical(sum(!k), 2L) || !all(N4$D[!k] == 0)) paste("cellules à m^ = 0 :", sum(!k))
    else if (is.finite(f$khi2_pearson) && identical(f$khi2_pearson, sum((N4$D[k] - m[k])^2 / m[k]))) TRUE
    else paste("X2", f$khi2_pearson)
  }
  tous(brass = x2(N4$X, LIEN), glm_reference = x2(N4$Xg, tablexp:::LIENS_POSITIONNEMENT$glm_reference))
})
verifier("G refus maintenu (P8) : cellule à D > 0 de force nulle en double (départ (0, 100), eta = -1200 où D = 1) -> déviance non finie, aucune neutralisation : non-convergence, motif demi_pas aux deux passages sous brass ; motif_fisher = motif sous glm_reference (un seul passage)", {
  D <- c(1, 0, 1, 30, 900)
  f <- ajuster(N4$X, N4$E, D, LIEN, c(0, 100))
  g <- ajuster(N4$Xg, N4$E, D, tablexp:::LIENS_POSITIONNEMENT$glm_reference, c(0, 100))
  tous(brass = if (identical(f$convergence, FALSE) && identical(f$motif, "demi_pas") &&
                   identical(f$motif_fisher, "demi_pas") && is.null(f$coefficients)) TRUE
               else paste("brass :", f$convergence, f$motif, f$motif_fisher),
       glm = if (identical(g$convergence, FALSE) && identical(g$motif, "demi_pas") && identical(g$motif_fisher, "demi_pas"))
               TRUE else paste("glm_reference :", g$convergence, g$motif, g$motif_fisher))
})
# Même jeu à l'étape (cas de la revue finale d'audit de B66) : âges 50 à 54,
# q~ = expit(logit q~ de n4), E^c = 1e4 ; m^ = 0 en double aux âges 50 et
# 51 (retenus, D = 0). Avant (1affe33) : X2 NaN à l'étape et à la
# validation, résidus de Pearson NaN, sous-groupe tranche [50, 51] étiqueté
# aucune_cellule_retenue (A = 0) alors que ses cellules sont retenues.
verifier("G n4 à l'étape (#597, A1) : brass -> X2 et dispersion finis ; validation positionnee : X2 et sa p asymptotique finies (état produite), résidus de Pearson nuls aux âges 50 et 51, aucun NaN dans les statistiques ; sous-groupe tranche [50, 51] non_etabli_sous_positionnement, SMR NA (0/0)", {
  t_ <- table_reference(data.frame(age = 50:54, sexe = "ensemble", qx = stats::plogis(N4$X[, 2L])), "N", "importee", "test")
  e <- data.frame(age = 50:54, exposition_jours = 0, exposition_centrale = N4$E, evenements = as.integer(N4$D),
                  sorties_concurrentes = 0L)
  p <- pb(expo = e, table = t_, plage = c(50, 54))
  v <- tablexp:::calculer_validation(e, character(0), FALSE, "dernier_anniversaire", t_, "t", "positionnee",
                                     c(50, 54), c(50, 52), 0.95, 99, 7L, p, NULL, NULL, "tete")
  aj <- p$resultat$ajustement
  st <- v$resultat$statistiques
  cl <- v$resultat$cellules
  sg <- v$resultat$sous_groupes
  ligne <- function(k) match(k, paste(st$statistique, st$grandeur, sep = "/"))
  t1 <- sg$regroupement == "tranche" & sg$tranche_debut == 50L
  tous(attendus = if (identical(cl$attendus[1:2] == 0, c(TRUE, TRUE)) && identical(cl$etat[1:2], c("retenue", "retenue"))) TRUE
                  else paste("attendus", paste(cl$attendus[1:2], collapse = " ")),
       ajustement = if (is.finite(aj$khi2_pearson) && is.finite(aj$dispersion)) TRUE
                    else paste("X2", aj$khi2_pearson, "dispersion", aj$dispersion),
       khi2 = if (all(is.finite(st$valeur[ligne(c("khi2_pearson/statistique", "khi2_pearson/p_asymptotique"))])) &&
                  all(st$etat[ligne(c("khi2_pearson/statistique", "khi2_pearson/p_asymptotique"))] == "produite")) TRUE
              else "khi2_pearson",
       nan = if (!any(is.nan(st$valeur))) TRUE else paste("NaN :", paste(st$statistique[is.nan(st$valeur)], collapse = " ")),
       residus = if (identical(cl$residu_pearson[1:2], c(0, 0))) TRUE else paste("résidus", paste(cl$residu_pearson[1:2], collapse = " ")),
       sous_groupe = if (sum(t1) == 1L && identical(sg$etat[t1], "non_etabli_sous_positionnement") && is.na(sg$smr[t1]) &&
                         identical(sg$cellules_retenues[t1], 2L)) TRUE
                     else paste("sous-groupe", paste(sg$etat[t1], collapse = " ")))
})
# Règles gardées pour ces cellules (#605 ; M1257, M1258) : elles comptent dans
# n (ddl n - p S) et leur résidu est nul (signe_residu() : 0 <= 0), donc
# retirées des signes et de Wilcoxon. Aucun saut du ddl au passage sous le
# plus petit double positif : logit q~ de -8 et -7,8 aux âges 50 et 51 au
# lieu de -12 et -11,8 (même écart) donne des attendus voisins de 5e-210 et
# 5e-204, le même ddl, mais deux résidus négatifs.
verifier("G n4 à l'étape (#605) : brass, deux cellules retenues d'attendu nul en double -> ddl de X2 et de G2 = 3 = n - p S, p = pchisq(X2 ou G2, 3) au bit, deux résidus nuls (signes, Wilcoxon), effectifs 3, aucun signe négatif de ces cellules ; cellules ramenées à un attendu infime mais positif : même ddl (aucun saut), deux résidus négatifs", {
  un <- function(lq, nul) {
    t_ <- table_reference(data.frame(age = 50:54, sexe = "ensemble", qx = stats::plogis(lq)), "N", "importee", "test")
    e <- data.frame(age = 50:54, exposition_jours = 0, exposition_centrale = N4$E, evenements = as.integer(N4$D),
                    sorties_concurrentes = 0L)
    p <- pb(expo = e, table = t_, plage = c(50, 54))
    v <- tablexp:::calculer_validation(e, character(0), FALSE, "dernier_anniversaire", t_, "t", "positionnee",
                                       c(50, 54), c(50, 52), 0.95, 99, 7L, p, NULL, NULL, "tete")
    st <- v$resultat$statistiques
    A <- v$resultat$cellules$attendus
    val <- function(k) st$valeur[match(k, paste(st$statistique, st$grandeur, sep = "/"))]
    sg <- sum(N4$D[3:5] < A[3:5])
    tous(attendus = if (if (nul) all(A[1:2] == 0) else all(A[1:2] > 0 & A[1:2] < 1e-200)) TRUE
                    else paste("attendus", paste(A[1:2], collapse = " ")),
         retenues = if (all(v$resultat$cellules$etat == "retenue")) TRUE else "cellules retenues",
         ddl = if (identical(val(c("khi2_pearson/ddl", "deviance/ddl")), c(3, 3))) TRUE else "ddl",
         p = if (identical(val("khi2_pearson/p_asymptotique"),
                           stats::pchisq(val("khi2_pearson/statistique"), 3, lower.tail = FALSE)) &&
                 identical(val("deviance/p_asymptotique"),
                           stats::pchisq(val("deviance/statistique"), 3, lower.tail = FALSE))) TRUE else "p",
         nuls = if (identical(val(c("signes/nuls", "wilcoxon/nuls")), if (nul) c(2, 2) else c(0, 0))) TRUE else "nuls",
         effectifs = if (identical(val(c("signes/effectif", "wilcoxon/effectif")), if (nul) c(3, 3) else c(5, 5))) TRUE
                     else "effectifs",
         negatifs = if (identical(val("signes/negatifs"), sg + if (nul) 0 else 2)) TRUE else "négatifs",
         # Suites et espérance des signes positifs après ajustement (#650) : ni NaN, ni erreur.
         suites = if (all(is.finite(val(c("runs/esperance", "runs/variance", "runs/p_exacte", "signes/esperance_positifs_h0")))) &&
                      !any(is.nan(st$valeur))) TRUE else "suites")
  }
  tous(nul = un(N4$X[, 2L], TRUE), infime = un(c(-8, -7.8, N4$X[3:5, 2L]), FALSE))
})
# n - p S = k0 = 2 (#605 ; audit) : la dégénérescence (ddl = 0, aucun test
# défini) se lit sur n - p S, jamais sur le nombre de cellules d'attendu non
# nul en double.
verifier("G brass à l'étape (#605), quatre cellules retenues dont deux d'attendu nul en double (n - p S = k0 = 2) : ddl de X2 et de G2 = 2, p asymptotiques à l'état produite, égales à pchisq(X2 ou G2, 2) au bit", {
  t_ <- table_reference(data.frame(age = 50:53, sexe = "ensemble", qx = stats::plogis(c(-12, -11.8, -0.95, -0.9))),
                        "N", "importee", "test")
  e <- data.frame(age = 50:53, exposition_jours = 0, exposition_centrale = rep(1e4, 4), evenements = c(0L, 0L, 30L, 900L),
                  sorties_concurrentes = 0L)
  p <- pb(expo = e, table = t_, plage = c(50, 53))
  v <- tablexp:::calculer_validation(e, character(0), FALSE, "dernier_anniversaire", t_, "t", "positionnee",
                                     c(50, 53), c(50, 52), 0.95, 99, 7L, p, NULL, NULL, "tete")
  st <- v$resultat$statistiques
  ligne <- function(k) match(k, paste(st$statistique, st$grandeur, sep = "/"))
  kp <- ligne(c("khi2_pearson/p_asymptotique", "deviance/p_asymptotique"))
  x <- st$valeur[ligne(c("khi2_pearson/statistique", "deviance/statistique"))]
  tous(attendus = if (identical(v$resultat$cellules$attendus == 0, c(TRUE, TRUE, FALSE, FALSE)) &&
                      all(v$resultat$cellules$etat == "retenue")) TRUE
                  else paste("attendus", paste(v$resultat$cellules$attendus, collapse = " ")),
       ddl = if (identical(st$valeur[ligne(c("khi2_pearson/ddl", "deviance/ddl"))], c(2, 2))) TRUE else "ddl",
       etat = if (all(st$etat[kp] == "produite")) TRUE else paste(st$etat[kp], collapse = " "),
       p = if (identical(st$valeur[kp], stats::pchisq(x, 2, lower.tail = FALSE))) TRUE else "p")
})
# Corpus C1 (c1.R de la spécification ; générateur repris de
# tests/mesures/constat_refus_evitables_positionnement.R) : jeux 1 à n sous
# la graine 42, générateur fixé ; 41 échecs de l'algorithme de Fisher sur
# 3 000 jeux avant (1c) (mesure de la spécification, sur 28c29a7), dont
# 1616 levé par P8 au premier passage, 39 par le second passage et 2381
# encore refusé (mesures de (1c)).
corpus_c1 <- function(n) tablexp:::sous_graine(42L, {
  jeux <- vector("list", n)
  for (s in seq_len(n)) {
    m <- sample(c(3, 5, 10, 30, 60), 1)
    ty <- sample(1:4, 1)
    lq <- sort(runif(m, -10, 0))
    E <- 10^runif(m, 0, 7)
    qv <- switch(ty,
                 plogis(rnorm(1, 0, 3) + rnorm(1, 1, 2) * lq),
                 plogis(-8 + 4 * sin(lq * runif(1, 0.5, 3))),
                 rev(plogis(lq)),
                 plogis(lq) * runif(m, 0.01, 100))
    qv <- pmin(pmax(qv, 1e-12), 1 - 1e-12)
    D <- rpois(m, E * -log1p(-qv))
    if (sum(D > 0) < 2 || length(unique(lq[D > 0])) < 2) D[c(1, m)] <- D[c(1, m)] + 1
    jeux[[s]] <- list(lq = lq, E = E, D = D)
  }
  jeux
})
C1 <- corpus_c1(2381L)
LIEN_FISHER <- c(LIEN[setdiff(names(LIEN), "canonique")], list(canonique = TRUE))  # premier passage seul
# Robustesse des témoins à la plateforme (constat C1 de l'audit léger de
# (1c)) : chaque issue et chaque compte affirmés ci-dessous tiennent sur 40
# tirages où chaque exposition est perturbée de -2 à +2 ulp (script
# fragile.R de l'audit, repris par la session de codage) ; les issues qui
# n'y tiennent pas ne sont pas affirmées (jeu 234 : échec de l'algorithme
# de Fisher dans 39 tirages sur 40 ; jeu 2381 : refus dans 39 tirages sur
# 40 au socle, 38 sur 40 à l'étape).
verifier("G corpus C1 (P9) : jeux 1352 (motif demi_pas) et 437 (motif plafond) de l'algorithme de Fisher seul -> levés par le second passage (newton_observee, motif_fisher restitué), optimum confirmé par BFGS (issues stables sur 40 tirages à +-2 ulp de l'exposition)", {
  r <- list()
  for (s in c(1352L, 437L)) {
    j <- C1[[s]]
    X <- cbind(1, j$lq)
    f0 <- ajuster(X, j$E, j$D, LIEN_FISHER, c(0, 1))
    f <- ajuster(X, j$E, j$D, LIEN, c(0, 1))
    attendu <- if (s == 1352L) "demi_pas" else "plafond"
    r[[paste0("jeu_", s)]] <-
      if (!identical(f0$convergence, FALSE) || !identical(f0$motif, attendu)) paste("Fisher seul :", f0$convergence, f0$motif)
      else if (!isTRUE(f$convergence) || !identical(f$algorithme, "newton_observee") || !identical(f$motif_fisher, attendu))
        paste("second passage :", f$convergence, f$motif, f$algorithme)
      else optimum_confirme(f, X, j$E, j$D, LIEN)
  }
  do.call(tous, r)
})
verifier("G corpus C1 : jeu 234 (échec de l'algorithme de Fisher sensible à l'ulp) -> convergence, optimum confirmé par BFGS, quel que soit le passage", {
  j <- C1[[234L]]
  X <- cbind(1, j$lq)
  f <- ajuster(X, j$E, j$D, LIEN, c(0, 1))
  if (!isTRUE(f$convergence)) paste("motif", f$motif) else optimum_confirme(f, X, j$E, j$D, LIEN)
})
verifier("G corpus C1 (P8) : jeu 1616 (3 cellules, D = 0 à la dernière) -> levé dès l'algorithme de Fisher (cellule neutralisée, eta^ < -709), optimum confirmé par BFGS (avant (1c) : motif demi_pas, mesuré sur 00d57c3)", {
  j <- C1[[1616L]]
  X <- cbind(1, j$lq)
  f <- ajuster(X, j$E, j$D, LIEN, c(0, 1))
  if (!isTRUE(f$convergence) || !identical(f$algorithme, "fisher")) paste(f$convergence, f$motif, f$algorithme)
  else tous(neutralise = if (min(f$eta) < -709 && any(j$D == 0)) TRUE else paste("eta min", min(f$eta)),
            optimum = optimum_confirme(f, X, j$E, j$D, LIEN))
})
# Jeu 2381 : refusé sur l'hôte de la mesure (motif demi_pas aux deux passages)
# et dans le constat hors CI, mais l'issue n'est pas stable à l'ulp ; quand
# l'algorithme de Fisher converge (1 tirage sur 40), c'est à l'optimum
# (U' I^-1 U = 1,6e-13, -log-vraisemblance égale au minimum BFGS) : seul ce
# qui ne dépend pas de la plateforme est affirmé.
verifier("G corpus C1 : jeu 2381 (3 cellules, somme D = 63 098 147) -> soit non-convergence aux deux passages, motifs demi_pas (issue de l'hôte de la mesure), soit convergence à l'optimum confirmé par BFGS ; jamais une convergence hors de l'optimum", {
  j <- C1[[2381L]]
  X <- cbind(1, j$lq)
  f <- ajuster(X, j$E, j$D, LIEN, c(0, 1))
  if (identical(f$convergence, FALSE))
    if (identical(f$motif, "demi_pas") && identical(f$motif_fisher, "demi_pas")) TRUE else paste(f$motif, f$motif_fisher)
  else optimum_confirme(f, X, j$E, j$D, LIEN)
})
# Jeux du corpus portés à l'étape : âges 50 à 49 + n, q~ = expit(logit q~ du
# jeu), sans segmentation.
etape_c1 <- function(s) {
  j <- C1[[s]]
  n <- length(j$D)
  t_ <- table_reference(data.frame(age = 50:(49 + n), sexe = "ensemble", qx = stats::plogis(j$lq)), "C1", "importee",
                        "test")
  e <- data.frame(age = 50:(49 + n), exposition_jours = 0, exposition_centrale = j$E, evenements = as.integer(j$D),
                  sorties_concurrentes = 0L)
  pb(expo = e, table = t_, plage = c(50, 49 + n))
}
verifier("G corpus C1 (#597, A1) : jeu 1616 porté à l'étape (eta^ min < -745, D = 0, m^ = 0 en double) -> ajustement$khi2_pearson et ajustement$dispersion finis (avant : NaN, mesuré sur 1affe33)", {
  r <- tryCatch(etape_c1(1616L), refus_tablexp = function(e) e)
  if (inherits(r, "condition")) conditionMessage(r)
  else {
    aj <- r$resultat$ajustement
    if (min(r$resultat$cellules$attendus_positionnes) == 0 && is.finite(aj$khi2_pearson) && is.finite(aj$dispersion)) TRUE
    else paste("attendus min", min(r$resultat$cellules$attendus_positionnes), "X2", aj$khi2_pearson,
               "dispersion", aj$dispersion)
  }
})
verifier("G étape (P9, colonne algorithme) : jeu 437 du corpus -> table positionnée produite, ajustement$algorithme newton_observee (stable sur 40 tirages à +-2 ulp de l'exposition)", {
  r <- tryCatch(etape_c1(437L), refus_tablexp = function(e) e)
  if (inherits(r, "condition")) conditionMessage(r)
  else if (identical(r$resultat$ajustement$algorithme, "newton_observee")) TRUE
  else paste("algorithme", r$resultat$ajustement$algorithme)
})
# L'échec de l'algorithme de Fisher sur ce jeu dépend de l'ordre des lignes
# et de l'ulp (arrondis) ; l'estimation, elle, n'en dépend pas (écart
# relatif maximal mesuré 3,8e-10).
verifier("G invariance sous permutation des lignes (P9) : jeu 234, 20 permutations order((k (1:5) + j) mod 7), k = 1..4, j = 0..4 -> convergence à chaque fois, mêmes estimations qu'en ordre naturel à 1e-8 près en relatif", {
  j <- C1[[234L]]
  X <- cbind(1, j$lq)
  f <- ajuster(X, j$E, j$D, LIEN, c(0, 1))
  r <- NULL
  for (k in 1:4) for (h in 0:4) {
    o <- order((k * (1:5) + h) %% 7)
    g <- ajuster(X[o, ], j$E[o], j$D[o], LIEN, c(0, 1))
    if (!isTRUE(g$convergence) || !isTRUE(proche(g$coefficients, f$coefficients, 1e-8, 0)))
      r <- c(r, sprintf("(k %d, j %d) %s %s", k, h, g$convergence, g$motif))
  }
  if (is.null(r)) TRUE else paste(length(r), "permutation(s) :", paste(head(r, 5L), collapse = " ; "))
})
# Confirmation de la convergence au point rendu (#600 ; spécification (0'')
# de B67, (beta), M1109, M1111 à M1113 ; critères 1, 2 et 5 ; critère 2
# amendé par actuary sur (2) de B67, Q3 ; recoupement durci par #608,
# spécification (0'') de B68, (gamma), M1133). Natures : témoin exact
# (optimum recoupé hors du socle : quatre départs externes, chacun mené par
# stats::optim, BFGS, puis poli par 30 pas de Newton-Raphson sur
# l'information observée J analytique, J vérifiée par différences finies
# centrées du score au point rendu (pas relatif 1e-6 ; écart relatif
# mesuré au plus 3,9e-10, exigé au plus 1e-8 : l'arrondi des différences
# centrées est estimé de l'ordre de 1e-11 (avis d'actuary), et le poids
# relatif du terme (D/mu - E) g'' dans J, au plus fort des éléments, vaut
# au moins 3,07e-5 sur les jeux 437, 467, 649, 2084 et 2273 (minimum au
# jeu 649, mesuré), d'où une omission de ce terme détectée avec une marge
# d'au moins 3 000) ;
# les fins polies coïncident (écart relatif mesuré au plus 2,3e-15, exigé
# au plus 1e-10) ; lambda^2_J = U' J^-1 U recalculé ici au point rendu b0,
# au plus le seuil, seuil = seuil_decrement(EPSILON_DEVIANCE_POSITIONNEMENT,
# déviance rendue, somme D). Deux critères portent sur la fin polie
# retenue (au minimum de -l), jugés par juger_recoupement() sur les fins de
# fins_externes() : stationnarité, lambda^2_J(fin) au plus le seuil (J en
# la fin) ; norme J, (fin - b0)' J(b0) (fin - b0) au plus le seuil. Le pas
# de Newton J^-1 U de b0 a pour norme J lambda^2_J(b0), au plus le seuil :
# la norme J est la distance au second ordre (quadratique locale de -l) du
# point rendu à l'optimum, une approximation, non une borne exacte. Le
# verdict liste toutes les branches en échec (lambda2, J, fins,
# stationnarite, normeJ).
# Depuis #608, ces deux critères remplacent la boîte par coefficient
# (|fin_i / b0_i - 1| au plus sqrt(seuil (J^-1)_ii) / |b0_i|, branche
# `socle`) et le critère à un côté 2 (-l(b0) + l(fin)) / seuil au plus 1
# (branche `optimum`). Les coefficients sont presque colinéaires (rho de
# J^-1 : 0,977 à 0,9997 sur les quatre jeux, mesuré) : la boîte est bien
# plus large que l'ellipse en norme J dans la direction anti-corrélée, et
# le coin b0 + (0,99 ; -0,99) sqrt(seuil (J^-1)_ii) était jugé conforme
# par l'ancien juge (mesuré, quatre jeux) alors qu'il est à 84,5 (467),
# 5 922 (649), 3 528 (2084) et 310 (2273) seuils en norme J (lambda^2_J :
# 84,5 ; 5 922 ; 3 524 ; 318) ; `optimum` atteint 1,04 sur un tirage sur 40
# au jeu 649 (fragile). Témoin T1 ci-dessous (fins forcées au coin).
# Valeurs mesurées sur c02f633 avec le script
# tests/mesures/robustesse_recoupement_positionnement.R (R 4.3.3, hôte,
# hors plateforme de référence), au point rendu, en unités de seuil : norme
# J de la fin polie retenue 7,1e-18 ; 0 ; 0,19 ; 0,841 (jeux 467, 649, 2084,
# 2273), lambda^2_J(fin) au plus 6,2e-17 ; sur 40 tirages par jeu où chaque
# exposition est décalée de -2 à +2 ulp (graine 608000 + jeu) : norme J au
# plus 7,7e-18 ; 0,961 ; 0,19 ; 0,841, lambda^2_J(fin) au plus 1,5e-16, 160
# verdicts TRUE sur 160 ; jeu 437 sous 20 permutations : norme J de la fin
# au plus 1,04e-4. Les fins de BFGS seules ne suffisent pas : sur le jeu
# 649, 2 (-l(fin BFGS) + l(b0)) / seuil vaut 506,6 ; 4 698 ; 4 716 ; 4 721
# selon le départ (mesuré).
# Jeux 467, 649, 2084 et 2273 de C1 : les seuls du corpus (3 000 jeux) dont
# la convergence était rendue avec lambda^2_J au-dessus du seuil avant #600
# (lambda^2_J / seuil : 5,03 ; 35,3 ; 1,00 ; 2,56 ; lambda^2_I / seuil :
# 4,63 ; 35,3 ; 10,2 ; 0,334) ; après : 7,2e-18 ; 6,1e-17 ; 0,190 ; 0,841,
# aucune convergence changée (467 et 649 levés au second passage,
# motif_fisher plafond). Issues et bornes stables sur 40 tirages à +-2 ulp
# de l'exposition (mesure de (2) de B67) ; l'algorithme rendu ne l'est pas
# (jeu 649 : fisher 13 fois sur 40), il n'est pas affirmé.
# Portée de l'indépendance : le recoupement est indépendant de la logique du
# solveur (algorithme de Fisher, second passage de Newton-Raphson, règle
# d'arrêt, confirmation), non des adaptateurs LIENS_POSITIONNEMENT (inverse,
# derivee, derivee_seconde), dont il se sert aussi ; ceux-ci sont couverts
# ailleurs : derivee comparée à plogis (bloc A, adapter de lien brass), J
# analytique aux différences finies (ci-dessus). Protocole de robustesse
# (hors CI) : tests/mesures/robustesse_recoupement_positionnement.R.
score_J <- function(b, X, E, D) {
  eta <- drop(X %*% b)
  mu <- LIEN$inverse(eta)
  d1 <- LIEN$derivee(eta)
  u <- (D - E * mu) * d1 / mu
  u[D == 0 & !is.finite(u)] <- 0
  list(U = drop(crossprod(X, u)),
       J = crossprod(X, (D * (d1 / mu)^2 - (D / mu - E) * LIEN$derivee_seconde(eta)) * X))
}
lambda2_J <- function(f, X, E, D) {
  sj <- score_J(f$coefficients, X, E, D)
  c(lambda2 = sum(sj$U * solve(sj$J, sj$U)),
    seuil = tablexp:::seuil_decrement(tablexp:::EPSILON_DEVIANCE_POSITIONNEMENT, f$deviance, sum(D)))
}
# Fins externes : quatre départs, chacun mené par stats::optim (BFGS) puis
# poli par `pas` pas de Newton-Raphson sur J analytique ; rend la matrice des
# fins (une ligne par départ : les coefficients, puis -l) ou le motif de refus.
fins_externes <- function(X, E, D, pas = 30L) {
  fins <- lapply(list(c(0, 1), c(-5, 0.2), c(5, 3), c(0, -1)), function(st) {
    o <- tryCatch(stats::optim(st, nll_lien, X = X, E = E, D = D, lien = LIEN, method = "BFGS",
                               control = list(reltol = 1e-15, maxit = 1e4)), error = function(e) NULL)
    if (is.null(o)) return(NULL)
    b <- o$par
    for (i in seq_len(pas)) {
      g <- score_J(b, X, E, D)
      R <- if (all(is.finite(g$J)) && all(is.finite(g$U))) tryCatch(chol(g$J), error = function(e) NULL)
      if (is.null(R)) return(NULL)
      b <- b + backsolve(R, forwardsolve(t(R), g$U))
    }
    c(b, nll_lien(b, X, E, D, LIEN))
  })
  if (any(vapply(fins, is.null, NA))) return("polissage de Newton en échec depuis un départ externe")
  M <- do.call(rbind, fins)
  if (!all(is.finite(M))) return("fin polie non finie")
  M
}
# Juge le recoupement : `fins` (matrice de fins_externes(), évaluée après le
# contrôle de la convergence) contre le point rendu de `f`. Rend TRUE, ou la
# liste « branche : motif » de toutes les branches en échec. `fins` chaîne
# (polissage en échec, fin non finie) : branche « fins : <motif> », avec
# lambda2 et J ; stationnarite et normeJ, qui demandent une fin, sont omises.
juger_recoupement <- function(f, X, E, D, fins) {
  if (!isTRUE(f$convergence)) return(paste("motif", f$motif))
  l <- lambda2_J(f, X, E, D)
  b0 <- f$coefficients
  h <- 1e-6 * abs(b0)
  J_df <- sapply(seq_along(b0), function(k) {
    e <- replace(numeric(length(b0)), k, h[k])
    -(score_J(b0 + e, X, E, D)$U - score_J(b0 - e, X, E, D)$U) / (2 * h[k])
  })
  J0 <- score_J(b0, X, E, D)$J
  ecart_J <- max(abs(J_df / J0 - 1))
  v <- list(lambda2 = if (is.finite(l[["lambda2"]]) && l[["lambda2"]] <= l[["seuil"]]) TRUE
                      else sprintf("lambda^2_J / seuil %.3g", l[["lambda2"]] / l[["seuil"]]),
            J = if (is.finite(ecart_J) && ecart_J <= 1e-8) TRUE
                else sprintf("J analytique contre différences finies : écart relatif %.3g", ecart_J))
  if (is.character(fins)) {
    v$fins <- fins
    echec <- !vapply(v, isTRUE, NA)
    return(paste(names(v)[echec], ":", unlist(v[echec]), collapse = " ; "))
  }
  p <- length(b0)
  ecart_fins <- max(apply(fins[, seq_len(p), drop = FALSE], 2L, function(c) (max(c) - min(c)) / abs(mean(c))))
  fin <- fins[which.min(fins[, p + 1L]), seq_len(p)]
  d <- fin - b0
  norme_J <- sum(d * drop(J0 %*% d))
  g <- score_J(fin, X, E, D)
  lambda2_fin <- tryCatch(sum(g$U * solve(g$J, g$U)), error = function(e) NA_real_)
  v <- c(v, list(
            fins = if (ecart_fins <= 1e-10) TRUE else sprintf("fins polies : écart relatif %.3g", ecart_fins),
            stationnarite = if (is.finite(lambda2_fin) && lambda2_fin <= l[["seuil"]]) TRUE
                            else sprintf("lambda^2_J(fin polie retenue) / seuil %.3g", lambda2_fin / l[["seuil"]]),
            normeJ = if (is.finite(norme_J) && norme_J <= l[["seuil"]]) TRUE
                     else sprintf("(fin polie retenue - point rendu)' J (fin polie retenue - point rendu) / seuil %.3g",
                                  norme_J / l[["seuil"]])))
  echec <- !vapply(v, isTRUE, NA)
  if (!any(echec)) TRUE else paste(names(v)[echec], ":", unlist(v[echec]), collapse = " ; ")
}
confirmee_bfgs <- function(f, X, E, D) juger_recoupement(f, X, E, D, fins_externes(X, E, D))
JEUX_600 <- c(467L, 649L, 2084L, 2273L)
verifier("G confirmation au point rendu (#600, critère 1 ; #608) : jeux 467, 649, 2084, 2273 de C1 (convergence rendue avant #600 avec lambda^2_J / seuil 5,03 ; 35,3 ; 1,00 ; 2,56) -> convergence, lambda^2_J au plus le seuil au point rendu, fin polie retenue (minimum de -l des fins polies) stationnaire (lambda^2_J(fin) au plus le seuil) et à une norme J (fin - point rendu)' J (fin - point rendu) au plus le seuil du point rendu (distance au second ordre, approximation ; mesuré : 7,1e-18 ; 0 ; 0,19 ; 0,841 seuil) (recoupement : quatre départs externes, stats::optim BFGS poli par Newton-Raphson sur J analytique vérifiée par différences finies à 1e-8, fins polies coïncidentes à 1e-10)", {
  r <- lapply(JEUX_600, function(s) {
    j <- C1[[s]]
    X <- cbind(1, j$lq)
    confirmee_bfgs(ajuster(X, j$E, j$D, LIEN, c(0, 1)), X, j$E, j$D)
  })
  names(r) <- paste0("jeu_", JEUX_600)
  do.call(tous, r)
})
# Pouvoir du recoupement externe (#608, critère 1 ; T1 et T2 de la
# spécification (0'') de B68, (gamma)). T1 : les quatre fins sont forcées au
# coin anti-corrélé b0 + (0,99 ; -0,99) sqrt(seuil (J^-1)_ii) (point rendu
# b0, J et seuil en b0) : à l'intérieur de la boîte par coefficient de
# l'ancien juge, qui rendait TRUE sur les quatre jeux (mesuré sur c02f633,
# fins forcées dans le juge d'avant #608), mais à 84,5 ; 5 922 ; 3 528 et 310
# seuils en norme J (jeux 467, 649, 2084, 2273) ; le juge nomme `normeJ` et
# `stationnarite`. T2 : fins de BFGS non polies (0 pas de Newton) aux jeux
# 649 et 2084, où elles sont à 506,6 et 3,76 seuils de l'optimum en -l
# (2 (-l(fin) + l(b0)) / seuil, minimum des quatre départs ; mesuré) :
# le juge nomme `fins` (écart relatif des fins 1,2e-5 et 7,5e-5, mesuré),
# `stationnarite` (lambda^2_J(fin) 507 et 3,95 seuils) et `normeJ` (507 et
# 5,86 seuils).
nomme <- function(v, branches) {
  if (isTRUE(v)) return("verdict TRUE")
  manquantes <- branches[!vapply(branches, function(b) grepl(paste0("(^| ; )", b, " : "), v), NA)]
  if (length(manquantes)) paste("branche(s) non nommée(s) :", paste(manquantes, collapse = ", "), "dans", v) else TRUE
}
verifier("G pouvoir du recoupement externe (#608, critère 1) : fins forcées au coin anti-corrélé b0 + (0,99 ; -0,99) sqrt(seuil (J^-1)_ii), jeux 467, 649, 2084, 2273 (jugé conforme par l'ancien juge, boîte par coefficient ; 84,5 ; 5 922 ; 3 528 ; 310 seuils en norme J, mesurés) -> verdict non TRUE nommant normeJ et stationnarite ; fins de BFGS non polies (0 pas de Newton), jeux 649 et 2084 -> verdict nommant fins, stationnarite et normeJ", {
  coin <- lapply(JEUX_600, function(s) {
    j <- C1[[s]]
    X <- cbind(1, j$lq)
    f <- ajuster(X, j$E, j$D, LIEN, c(0, 1))
    b0 <- f$coefficients
    seuil <- tablexp:::seuil_decrement(tablexp:::EPSILON_DEVIANCE_POSITIONNEMENT, f$deviance, sum(j$D))
    cn <- b0 + c(0.99, -0.99) * sqrt(seuil * diag(solve(score_J(b0, X, j$E, j$D)$J)))
    fins <- matrix(c(cn, nll_lien(cn, X, j$E, j$D, LIEN)), nrow = 4L, ncol = 3L, byrow = TRUE)
    nomme(juger_recoupement(f, X, j$E, j$D, fins), c("normeJ", "stationnarite"))
  })
  names(coin) <- paste0("coin_", JEUX_600)
  brutes <- lapply(c(649L, 2084L), function(s) {
    j <- C1[[s]]
    X <- cbind(1, j$lq)
    nomme(juger_recoupement(ajuster(X, j$E, j$D, LIEN, c(0, 1)), X, j$E, j$D, fins_externes(X, j$E, j$D, 0L)),
          c("fins", "stationnarite", "normeJ"))
  })
  names(brutes) <- paste0("sans_newton_", c(649L, 2084L))
  do.call(tous, c(coin, brutes))
})
# Polissage en échec (`fins` chaîne, rendue par fins_externes()) : le motif
# entre dans la liste « branche : motif » sous la branche fins (constat mineur
# de l'audit de B68 ; avant, le juge rendait le motif seul, sans branche).
verifier("G recoupement, polissage en échec (`fins` chaîne), jeu 467 de C1 -> « fins : <motif> », lambda2 et J conformes au point rendu", {
  j <- C1[[467L]]
  X <- cbind(1, j$lq)
  motif <- "polissage de Newton en échec depuis un départ externe"
  v <- juger_recoupement(ajuster(X, j$E, j$D, LIEN, c(0, 1)), X, j$E, j$D, motif)
  if (identical(v, paste("fins :", motif))) TRUE else paste("verdict :", v)
})
# Pouvoir des témoins (#600, critère 5) : copies d'ajuster_poisson_lien()
# mutées par substitution d'expressions identifiées (nombre exact de
# substitutions exigé, sinon le test échoue) : (i) sans confirmation,
# decrement_sous_seuil(pt$lambda2, ...) -> TRUE dans confirmee() (lue à
# l'arrêt candidat et à la convergence numérique) : code de 3742a3e, jeux
# 467 et 2273
# rendus avec lambda^2_J / seuil 5,03 et 2,56 (stables sur 40 tirages à
# +-2 ulp ; jeu 649 : de 7,8e-17 à 69,7, non affirmé) ; (ii) I à la place
# de J, isTRUE(lien$canonique) -> TRUE dans point_de() : jeu 2273 accepté à
# tort (lambda^2_I / seuil 0,334 au point rendu de 3742a3e, lambda^2_J /
# seuil 2,56 ; stable sur 40 tirages) ; (iii) sans confirmation à la seule
# convergence numérique, if (numerique) { ... } -> if (numerique) { pt <-
# point_de(eta, mu, pw); break } (constat C1 d'audit sur (2) de B67) :
# témoin de la convergence numérique (bloc B, lien_numerique(TRUE)) rendu
# convergé (mesuré : fisher, 0 itération, 30 demi-pas, comme sur 3742a3e),
# et le témoin du bloc B le refuse (mesuré : motif_fisher demi_pas).
muter_socle <- function(test, vers, dans, attendu) {
  n <- 0L
  aller <- function(x, actif) {
    if (is.call(x)) {
      if (!is.null(dans) && identical(x[[1L]], as.name("<-")) && identical(x[[2L]], as.name(dans))) actif <- TRUE
      if (actif && test(x)) { n <<- n + 1L; return(vers) }
      for (i in seq_along(x)) if (!is.null(x[[i]])) x[[i]] <- aller(x[[i]], actif)
    }
    x
  }
  f <- ajuster
  body(f) <- aller(body(f), is.null(dans))
  if (n != attendu) stop(sprintf("muter_socle() : %d substitution(s), %d attendue(s)", n, attendu))
  f
}
non_confirmee <- function(g, s) {
  j <- C1[[s]]
  X <- cbind(1, j$lq)
  f <- g(X, j$E, j$D, LIEN, c(0, 1))
  if (!isTRUE(f$convergence)) return(paste("jeu", s, ": motif", f$motif))
  l <- lambda2_J(f, X, j$E, j$D)
  if (l[["lambda2"]] > l[["seuil"]]) TRUE
  else sprintf("jeu %d : lambda^2_J / seuil %.3g, la mutation n'est pas attrapée", s, l[["lambda2"]] / l[["seuil"]])
}
verifier("G pouvoir des témoins de #600 (critère 5) : sans confirmation (decrement_sous_seuil(pt$lambda2, ...) -> TRUE dans confirmee(), un site), jeux 467 et 2273 rendus avec lambda^2_J au-dessus du seuil ; I à la place de J dans point_de() (isTRUE(lien$canonique) -> TRUE, un site), jeu 2273 accepté avec lambda^2_J au-dessus du seuil (valeurs mesurées : 5,03 ; 2,56 ; 2,56 fois le seuil) ; sans confirmation à la convergence numérique (if (numerique) { ... }, un site), témoin du bloc B (J définie négative) rendu convergé", {
  sans <- tryCatch(muter_socle(function(x) identical(x[[1L]], as.name("decrement_sous_seuil")) &&
                                 identical(x[[2L]], quote(pt$lambda2)), TRUE, "confirmee", 1L),
                   error = function(e) conditionMessage(e))
  avec_I <- tryCatch(muter_socle(function(x) identical(x, quote(isTRUE(lien$canonique))), TRUE, "point_de", 1L),
                     error = function(e) conditionMessage(e))
  numerique <- tryCatch(muter_socle(function(x) identical(x[[1L]], as.name("if")) && identical(x[[2L]], as.name("numerique")),
                                    quote(if (numerique) { pt <- point_de(eta, mu, pw); break }), NULL, 1L),
                        error = function(e) conditionMessage(e))
  if (is.character(sans)) return(sans)
  if (is.character(avec_I)) return(avec_I)
  if (is.character(numerique)) return(numerique)
  n_ <- numerique(XS, S$E, S$D, lien_numerique(TRUE), FS$coefficients)
  tous(sans_467 = non_confirmee(sans, 467L), sans_2273 = non_confirmee(sans, 2273L),
       I_2273 = non_confirmee(avec_I, 2273L),
       numerique = if (isTRUE(n_$convergence)) TRUE
                   else paste("convergence numérique sans confirmation :", n_$convergence, n_$motif, "; la mutation n'est pas attrapée"))
})
# Jeu 437 de C1 (somme D = 42 290 238 ; #600, critère 2) sous 20
# permutations des lignes tirées sous la graine 600437 (sous_graine(),
# sample.int(n) répété ; script jeu437c.R de la spécification) : avant #600
# (3742a3e), 21 exécutions convergées, lambda^2_J / seuil jusqu'à 58,2,
# (-l - BFGS) / seuil jusqu'à 28,8, écart relatif des coefficients à
# l'ordre naturel jusqu'à 2,8e-5 ; après (mesuré) : lambda^2_J / seuil au
# plus 1,04e-4, norme J de la fin polie au plus 1,04e-4 (jugement par
# juger_recoupement()), écart relatif 3,7e-8. Borne de l'écart des
# coefficients entre deux exécutions (amendement d'actuary sur (2) de B67,
# Q5, passée en norme J par M1133, #608) : en un point confirmé, lambda^2_J
# au plus le seuil donne, au second ordre, (b - b*)' J (b - b*) au plus le
# seuil de l'optimum b* ; entre deux exécutions, (b_perm - b0)' J(b0)
# (b_perm - b0) au plus 4 seuil (inégalité triangulaire en norme J, 2 fois
# le rayon), J et seuil pris à l'ordre naturel (b0 point rendu en ordre
# naturel ; mesuré : au plus 1,04e-4 seuil). Statut : approximation du
# second ordre (quadratique locale de -l), non borne exacte. Cette borne
# remplace la boîte par coefficient (écart relatif au plus 2 sqrt(seuil
# (J^-1)_ii) / |beta_i|, 7,3e-6 sur les deux coefficients, seuil 5,52e-4,
# mesurés), plus large que l'ellipse dans la direction anti-corrélée (rho de
# J^-1 : 0,9973 sur ce jeu, mesuré).
verifier("G jeu 437 de C1 sous 20 permutations des lignes (#600, critère 2 ; #608, M1133 ; graine 600437) -> chaque exécution convergée et recoupée (lambda^2_J au plus le seuil au point rendu, fin polie stationnaire et à une norme J au plus le seuil) ; (b_perm - b0)' J(b0) (b_perm - b0) au plus 4 seuil (norme J, approximation du second ordre ; avant #600 : 58,2 fois le seuil, écart 2,8e-5 ; mesurés)", {
  j <- C1[[437L]]
  n <- length(j$D)
  ordres <- tablexp:::sous_graine(600437L, lapply(1:20, function(i) sample.int(n)))
  X <- cbind(1, j$lq)
  f0 <- ajuster(X, j$E, j$D, LIEN, c(0, 1))
  l0 <- lambda2_J(f0, X, j$E, j$D)
  J0 <- score_J(f0$coefficients, X, j$E, j$D)$J
  if (!all(is.finite(J0))) return("information observée à l'ordre naturel non finie")
  r <- NULL
  for (i in seq_along(ordres)) {
    o <- ordres[[i]]
    f <- ajuster(X[o, ], j$E[o], j$D[o], LIEN, c(0, 1))
    v <- confirmee_bfgs(f, X[o, ], j$E[o], j$D[o])
    if (!isTRUE(v)) r <- c(r, sprintf("permutation %d : %s", i, v))
    else {
      d <- f$coefficients - f0$coefficients
      q <- sum(d * drop(J0 %*% d))
      if (!(is.finite(q) && q <= 4 * l0[["seuil"]]))
        r <- c(r, sprintf("permutation %d : (b_perm - b0)' J (b_perm - b0) / seuil %.3g, borne 4", i, q / l0[["seuil"]]))
    }
  }
  if (is.null(r)) TRUE else paste(length(r), "permutation(s) :", paste(head(r, 5L), collapse = " ; "))
})
# Témoin du terme + 0,1 du seuil du décrément (Q5 d'actuary-approfondi ;
# script q5b.R) : plan saturé (cellules 3 et 8 du jeu S, D = (2, 5)), départ
# beta^ + (0 ; 1e-7), lien substitué lien_bruite(1,01) : déviance et
# décrément voisins de 1,1e-12 ; nouveau seuil seuil_decrement(1e-10, dev,
# somme D) = 1,0e-11 (+ epsilon machine somme D), ancien seuil 1e-10 |dev| +
# epsilon machine somme D = 1,55e-15 (refus demi_pas sous l'ancienne règle,
# mesuré par q5b.R) ; issue stable sur 40 tirages à +-2 ulp de l'exposition.
verifier("G terme + 0,1 du seuil du décrément (Q5) : seuil_decrement(1e-10, 0, somme D) = 1e-11 + epsilon machine somme D ; plan saturé, départ beta^ + (0 ; 1e-7), lien_bruite(1,01) -> décrément entre l'ancien seuil (1e-10 |dev| + epsilon machine somme D) et le nouveau ; convergence numérique au départ, 0 itération, 30 demi-pas", {
  i <- c(3L, 8L)
  X <- XS[i, ]; E <- S$E[i]; D <- c(2, 5)
  b <- ajuster(X, E, D, LIEN, c(0, 1))$coefficients + c(0, 1e-7)
  eta <- drop(X %*% b); mu <- LIEN$inverse(eta); d1 <- LIEN$derivee(eta); m <- E * mu
  I <- crossprod(X, (E * d1^2 / mu) * X); U <- crossprod(X, (D - m) * d1 / mu)
  dec <- sum(U * solve(I, U))
  dev <- 2 * sum(D * log(D / m) - (D - m))
  ancien <- tablexp:::EPSILON_DEVIANCE_POSITIONNEMENT * abs(dev) + .Machine$double.eps * sum(D)
  nouveau <- tablexp:::seuil_decrement(tablexp:::EPSILON_DEVIANCE_POSITIONNEMENT, dev, sum(D))
  a <- ajuster(X, E, D, lien_bruite(1.01), b)
  tous(seuil = if (identical(tablexp:::seuil_decrement(1e-10, 0, 7), 1e-10 * 0.1 + .Machine$double.eps * 7)) TRUE
               else "seuil_decrement(1e-10, 0, 7)",
       encadrement = if (dec > ancien && dec < nouveau) TRUE
                     else sprintf("décrément %.3g, ancien seuil %.3g, nouveau %.3g", dec, ancien, nouveau),
       convergence = if (isTRUE(a$convergence) && identical(a$coefficients, b) && identical(a$iterations, 0L) &&
                         identical(a$demi_pas, 30L)) TRUE else paste(a$convergence, a$motif, a$iterations, a$demi_pas))
})
# Rang en deux temps (P10) : plan (1, z, x) de la méthode glm_reference, z =
# -10 + 0,1 x + epsilon (x - 75)^2, x de 60 à 90 (bande de d5.R).
rang <- tablexp:::rang_plan_positionnement
rang_brut <- function(M) qr(M, tol = tablexp:::TOLERANCE_RANG_POSITIONNEMENT)$rank
X_BANDE <- 60:90
plan_bande <- function(eps, decalage = 0) cbind(1, -10 + 0.1 * X_BANDE + eps * (X_BANDE - 75)^2, X_BANDE + decalage)
verifier("G rang (P10) invariant par translation de l'âge : bande epsilon = 1e-8 -> rang 3 pour x, x + 1000 et x - 60 (rang de qr() sur le plan brut : 2, 2 et 3, dépendant de l'origine ; valeurs mesurées) ; epsilon = 1e-7 -> 3 (brut x + 1000 : 2)", {
  tous(deux_temps = if (identical(vapply(c(0, 1000, -60), function(d) rang(plan_bande(1e-8, d)), 0L), c(3L, 3L, 3L))) TRUE
                    else "rang en deux temps",
       brut = if (identical(vapply(c(0, 1000, -60), function(d) rang_brut(plan_bande(1e-8, d)), 0L), c(2L, 2L, 3L))) TRUE
              else "le témoin ne distingue plus les deux règles",
       eps7 = if (identical(rang(plan_bande(1e-7, 1000)), 3L) && identical(rang_brut(plan_bande(1e-7, 1000)), 2L)) TRUE
              else "epsilon 1e-7")
})
verifier("G rang (P10) : z exactement affine en x (Gompertz) -> 2 ; epsilon = 1e-10 -> 2 ; colonne constante ou nulle sous brass -> 1 ; une ligne -> 1 ; invariant sous permutation des lignes", {
  tous(gompertz = if (identical(rang(plan_bande(0)), 2L) && identical(rang(plan_bande(1e-10, 1000)), 2L)) TRUE else "affine",
       constante = if (identical(rang(cbind(1, rep(-4.2, 5))), 1L) && identical(rang(cbind(1, rep(0, 5))), 1L)) TRUE
                   else "colonne constante",
       ligne = if (identical(rang(cbind(1, 0.3, 50)), 1L)) TRUE else "une ligne",
       permutation = if (identical(rang(plan_bande(1e-8)[order((7 * seq_along(X_BANDE)) %% 31), ]), 3L)) TRUE else "permutation")
})
