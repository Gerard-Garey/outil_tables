# -----------------------------------------------------------------------------
#  tests/test_reproductibilite.R : batterie de reproductibilité (E4.6 ;
#  ADR 0007, points 8 et 11.1)
#
#  Socle (#8) : reproductibilité de l'aléa sous graine locale (sous_graine,
#  générateur GENERATEUR) — tirages identiques au bit près à graine égale,
#  dans un même processus, quel que soit l'état du générateur de l'appelant,
#  et entre deux processus R de la même machine ; simulateur (#10) : jeu
#  simulé identical() à graine égale, dans le processus et dans un autre ;
#  construction (#11) : deux constructions identical() hors `execution`,
#  rejeu de la fiche, même objet dans un autre processus R, empreinte des
#  données identique sous LANG=C et LANG=C.UTF-8 et égale à la valeur
#  calculée hors R ; taux bruts (#14) : construction avec l'étape `brut`
#  identical() hors `execution`, rejeu de la fiche, même objet dans un autre
#  processus R, invariance du plan sans `brut` (R1 et R4) ; Kaplan-Meier
#  (#15) : plan R6 (R1 avec kaplan_meier) identical() hors `execution`,
#  rejeu de la fiche, même objet dans un autre processus R, invariance du
#  plan sans kaplan_meier ; non-régression (#17, ADR 0009, points 3.6 à
#  3.8) : plans R1 à R36 sur l'entrée de chaque plan (jeu_reference(),
#  jeu_reference_defauts() pour R9 et R22, agregats_reference() pour R13 et R17,
#  stocks_reference() pour R14, stocks_multi_reference() pour R30 et R34,
#  multi_reference() pour R31, montants_reference() pour R32 et R33) et plans
#  de suivi R37 et R38 sur la leur (suivi_reference, #661), aplatis,
#  aller-retour exact du format,
#  comparés à leur fichier de tests/reference/ (échec attendu renvoyant à
#  l'issue de création tant que le fichier n'existe pas, liste
#  SANS_REFERENCE : vide depuis la création de R37 et R38 (#661) à l'étape (R) de
#  B78, sur la CI, exécution 53001681600 sur e99c22f ; vide aussi
#  auparavant, depuis la création de R36 (#531) à l'étape (R2) de
#  B76, sur la CI, exécution 52594071559 sur 31342f3 ; vide aussi auparavant,
#  depuis la création de R34 et R35 (#644) à l'étape
#  (R) de B75, sur la CI, exécution 52159321102 sur 148535c ; vide aussi
#  depuis la création de R33 (#632, #633) à l'étape
#  (R2) de B73, sur la CI, exécution 51787662344 sur a8e0cdc ; vide aussi
#  depuis la création de R32 (#627) à l'étape (R) de
#  B72, sur la CI, exécution 51571668481 sur 8acd0be ; vide aussi depuis
#  la création de R30 et R31 (#190) à l'étape (R)
#  de B70, sur la CI, exécution 51137398988 sur bfddf7d ; vide aussi de
#  la création de R28 (#588) et R29 (#589) à
#  l'étape (R) de B65, sur la CI, exécution 50174071711 sur 51be404, après
#  visa P6 du mainteneur du 18/12/2026 ; vide aussi de la
#  création de R25 (#530), R26 (#485) et R27
#  (#529) à l'étape (R) de B59, sur la CI, exécution 49026773398 sur
#  602e87a, après visa du mainteneur (M944) ; R10, R13 et R15 à R24
#  régénérés le 12/12/2026, exécution 49018429238 sur 1362b6e, #530, #529,
#  #485 ; vide aussi
#  de la création de R23 et R24 (#524) à l'étape
#  (R) de B58, le 11/12/2026, exécution 48684220799 sur 408f725, visa du
#  mainteneur ; vide aussi de la création de R21 et R22 (étape (R) de B53,
#  #450, #491, #484) à l'étape (R) de B58, et de (R2) de B46 à B53 ; R1 à
#  R22 régénérés en fiche 7 le 11/12/2026, exécution 48679237334 sur
#  71c9c64, #523, #524),
#  aucune référence orpheline ;
#  R7 : aucun double sans classe de tolérance, Σd par cellule égale aux
#  evenements de l'exposition (#32) ; R8 : validation et importance des
#  exclusions, table importée passée par tables_reference (#166) ; R9 : le
#  même plan sur une entrée à défauts injectés, lignes exclues par motif et
#  retraits non nuls (#166) ; R10 : positionnement par SMR et validation de
#  la table positionnée (#167) ; R11 : test d'homogénéité entre segments
#  (#168) ; R12 : le même test sous H0 vraie, transition en_cours -> rachat
#  (#168, M307) ; R13 : recette agrégats sur la forme agrégats de l'entrée de
#  référence (#169) ; R14 : recette stocks successifs sur la forme stocks de
#  l'entrée de référence (#180) ; R30 et R31 : plusieurs contrats par tête,
#  réunis par tête, le même jeu propre en stocks successifs et en lignes
#  (#190) ; R32 : taux bruts pondérés par les montants (#627) ; R33 : table
#  finale pondérée par les montants (#632, #633) ; R34 et R35 : étape
#  incertitude, bootstrap par têtes (#644) ; R36 : marge par quantile du
#  bootstrap (#531) ; R15 à R17 :
#  lissage de Whittaker-Henderson
#  (a) et (b), coherence_regularite et validation de la table lissée (#223,
#  #225, #144, #224) ; témoins sur des copies temporaires (jamais sur
#  tests/reference/) ; règles des modes du workflow et lignes de commande
#  produire_references.R (refus d'appel) et comparer_references.R ;
#  permutation des lignes de l'entrée de référence
#  (#39) : plans R6, R4, R5, R3 et R2, deux permutations, identical() hors
#  sommes par cellule, celles-ci à la tolérance TOLERANCE_PERMUTATION, bilan
#  des écarts et témoins ; chaînes non ASCII et locale (T1 à T4, M54) ;
#  transitions de changement de résultat annoncé (ADR 0009, point 9.5, #47) :
#  liste unique TRANSITIONS_EN_COURS (vide hors transition), utilitaire
#  générique et témoins de chaque nature, de l'union et du succès inattendu.
#  Étape incertitude (#643 ; ADR 0028, point 3.2) : sous chaque plan de
#  référence à table finale qui l'admet (PLANS_INCERTITUDE), la chaîne de
#  réplication à poids tous égaux à 1 rend la table avant marge identical().
#  Rapport figé (#87, U24, U25) : ecrire_rapport() sur R1 à R12 (sections et
#  leur ordre, cellules décimales en %.17g, textes fixes, section brut ; taille
#  et durée imprimées), ligne « # rejeu » de la fiche égale à TEXTE_REJEU_FICHE.
#  Table embarquée (#303, M520, sans référence nouvelle) : plan R10 sur
#  TV 88-90 lue par son nom, fiche, rejeu (ligne 16 du bilan), rapport figé.
#  Règle absolue à une échelle déclarée et régime de comparaison (#243 ; ADR
#  0009, annotation du 26/11/2026) : décompte de TOLERANCES par classe,
#  invariants d'ECHELLES_ABSOLUES et de CONSTATS_HORS_PLATEFORME, régime de
#  chaque plan (regime_comparaison(), d'après les lignes « plateforme : » de
#  l'en-tête commité) passé à la comparaison au fichier, régimes et verdicts
#  imprimés par plan, verrou du régime strict (TABLEXP_IMAGE définie ou
#  GITHUB_ACTIONS = true), témoins de la règle absolue et du régime sur des
#  copies temporaires de R15 et de R16. Échelle déclarée des résidus de la
#  validation (#385 ; annotation du 29/11/2026) : invariant (vi) à dix
#  lignes et son témoin, témoins de la règle, de (viii) et de l'invariant
#  (xi) des facteurs de cellule sur une copie temporaire de R10.
#
#  Usage (depuis la racine du dépôt) :
#      Rscript tests/test_reproductibilite.R
#  Code de sortie 1 si au moins un échec ou un succès inattendu.
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(normalizePath(f[1L])), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

# Sortie console en octets bruts (#489) : sous LC_ALL=C, cat() échappe en
# « <U+00E9> » les chaînes marquées UTF-8 (littéraux de outils_reference.R,
# chargés par parse(encoding = "UTF-8"), et \u00e9) ; cat_octets(), de
# tests/harnais.R (#488), les écrit en octets UTF-8. Les fichiers
# (file =) gardent la conduite de base::cat().
# Limite : un format à accents natifs (littéral de ce fichier, non marqué sous
# LC_ALL=C) mêlé par sprintf() ou paste() à une valeur marquée UTF-8 (venue de
# outils_reference.R) s'imprime « <c3><a9> » ; l'accent s'écrit alors \u00e9
# dans le format, comme à l'impression de comparer_au_fichier() (« régime du
# plan », avec regime_p$raison). Recensement des cat() de ce fichier : c'est le
# seul qui mêle une valeur marquée (les autres n'impriment que des identifiants,
# régimes « strict » ou « constat », noms de grandeurs et nombres ASCII).
# Même limite pour les noms de test (#504) : le nom d'une comparaison à un
# fichier de référence, construit avec p$description, écrit \u00e0 ; tout autre
# nom de ce fichier est un littéral ou n'emploie que des valeurs ASCII
# (recensement : mesure sous LC_ALL=C, en mode verbeux ; seul le nom du test du
# producteur qui cite « <c3> » en contient).
cat <- cat_octets

RACINE <- racine_depot()
cat(R.version.string, "\n")
BIBLIOTHEQUE <- installer_tablexp(RACINE)
sous_graine <- tablexp:::sous_graine

# Tirages de référence de l'essai : trois lois, pour couvrir les trois
# réglages de GENERATEUR (kind, normal.kind, sample.kind).
tirer <- function() list(u = runif(1000), z = rnorm(1000), s = sample.int(1e6, 1000))

fichier_courant("aléa sous graine locale (sous_graine)")

a <- sous_graine(20261016L, tirer())
b <- sous_graine(20261016L, tirer())
verifier("même graine, même processus : tirages identical()", identical(a, b))
verifier("graines différentes : tirages différents",
         !identical(a, sous_graine(20261017L, tirer())))

# L'état de l'appelant (générateur et position) n'influence pas les tirages.
set.seed(1L, kind = "L'Ecuyer-CMRG"); invisible(runif(17))
c_ <- sous_graine(20261016L, tirer())
RNGkind("default", "default", "default")
verifier("appelant sous L'Ecuyer-CMRG, après 17 tirages : tirages identical()",
         identical(a, c_))

# Même graine dans un autre processus R : mêmes tirages au bit près.
# Écriture en %.17g (aller-retour exact des doubles, ADR 0007, mesures).
script <- tempfile(fileext = ".R")
sortie <- tempfile(fileext = ".txt")
writeLines(c(
  sprintf("library(tablexp, lib.loc = %s)", deparse(BIBLIOTHEQUE)),
  "x <- tablexp:::sous_graine(20261016L, list(u = runif(1000), z = rnorm(1000), s = sample.int(1e6, 1000)))",
  sprintf("writeLines(c(sprintf('%%.17g', c(x$u, x$z)), sprintf('%%d', x$s)), %s)", deparse(sortie))
), script)
r <- executer_rscript(script)
verifier("sous-processus R : exécution sans erreur",
         if (r$statut == 0L) TRUE else paste(r$sortie, collapse = " | "))
verifier("autre processus, même graine : tirages identical()", {
  if (!file.exists(sortie)) "fichier de sortie du sous-processus absent" else {
    lu <- readLines(sortie)
    identical(a, list(u = as.numeric(lu[1:1000]), z = as.numeric(lu[1001:2000]),
                      s = as.integer(lu[2001:3000])))
  }
})
unlink(c(script, sortie))

# Simulateur (#10) : même loi, même portefeuille, même graine dans un autre
# processus R : jeu simulé identical() au bit près, attribut `simulation`
# compris (saveRDS / readRDS : aller-retour exact).
fichier_courant("simulateur sous graine locale (simuler_portefeuille)")

sim_code <- c(
  "gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)",
  "ra <- tablexp:::table_constante(0.05, 0:120, 'rachat constant 5 %')",
  "loi <- list(deces = list(table = gm, facteurs = c(H = 1, F = 0.6)),",
  "            rachat = list(table = ra, facteurs = c(H = 1, F = 1)))",
  "pf <- list(mode = 'uniforme', n = 1e4, proportion_hommes = 0.5, age_min = 20, age_max = 75,",
  "           origine = as.Date('2005-01-01'))",
  "per <- list(debut = as.Date('2015-01-01'), fin = as.Date('2024-12-31'))",
  "s <- tablexp::simuler_portefeuille(loi, pf, per, 20261016L)")
eval(parse(text = sim_code))
verifier("simulateur, même processus, même graine : identical()",
         identical(s, eval(parse(text = sim_code[length(sim_code)]))))
script <- tempfile(fileext = ".R")
sortie <- tempfile(fileext = ".rds")
writeLines(c(sprintf("library(tablexp, lib.loc = %s)", deparse(BIBLIOTHEQUE)),
             "set.seed(99L); invisible(runif(5))  # état de l'appelant différent",
             sim_code, sprintf("saveRDS(s, %s)", deparse(sortie))), script)
r <- executer_rscript(script)
verifier("simulateur, sous-processus R : exécution sans erreur",
         if (r$statut == 0L) TRUE else paste(r$sortie, collapse = " | "))
verifier("simulateur, autre processus, même graine : jeu simulé identical() (attribut compris)",
         if (!file.exists(sortie)) "fichier de sortie du sous-processus absent" else
           identical(s, readRDS(sortie)))
unlink(c(script, sortie))

# Construction (#11) : identical() hors `execution` (ADR 0007, point 6.1),
# rejeu de la fiche (point 6.2), autre processus, empreinte indépendante de
# la locale (point 9.3) ; l'empreinte ne passe pas par serialize() (point
# 9.4), dont l'en-tête porte la version de R.
fichier_courant("construction (construire_table) : identical(), rejeu, autre processus, empreinte")

constr_code <- c(
  "roles <- c(id_contrat = 'id_contrat', id_tete = 'id_tete', sexe = 'sexe',",
  "           date_naissance = 'date_naissance', date_entree = 'date_entree',",
  "           date_sortie = 'date_sortie', cause_sortie = 'cause_sortie')",
  "plan <- list(transition = list(depart = 'vivant', arrivee = 'deces'), periode = per,",
  "             delai_declaration = 90, segmentation = 'sexe',",
  "             validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),",
  "                                   usage_declare = character(0)),",
  "             etapes = list(donnees = list(exclusions = character(0)),",
  "                           exposition = list(convention = 'plus_fine', par_annee = TRUE)))",
  "x <- tablexp::construire_table(s, roles, plan)",
  "x$execution <- NULL")
eval(parse(text = constr_code))
y <- sans_execution(construire_table(s, roles, plan))
verifier("construction, même processus : deux exécutions identical() hors execution", identical(x, y))
verifier("construction : rejeu construire_table(donnees, fiche$roles, fiche$plan, fiche$provenance) identical() hors execution",
         identical(x, sans_execution(construire_table(s, x$fiche$roles, x$fiche$plan, x$fiche$provenance))))
verifier("construction : seul le champ execution diffère entre deux exécutions (horodatage)", {
  a1 <- construire_table(s, roles, plan); Sys.sleep(0.01); a2 <- construire_table(s, roles, plan)
  !identical(a1$execution$debut, a2$execution$debut) && identical(sans_execution(a1), sans_execution(a2))
})
script <- tempfile(fileext = ".R")
sortie <- tempfile(fileext = ".rds")
writeLines(c(sprintf("library(tablexp, lib.loc = %s)", deparse(BIBLIOTHEQUE)),
             sim_code, constr_code, sprintf("saveRDS(x, %s)", deparse(sortie))), script)
r <- executer_rscript(script)
verifier("construction, sous-processus R : exécution sans erreur",
         if (r$statut == 0L) TRUE else paste(r$sortie, collapse = " | "))
verifier("construction, autre processus : objet identical() hors execution (fiche et empreinte comprises)",
         if (!file.exists(sortie)) "fichier de sortie du sous-processus absent" else identical(x, readRDS(sortie)))
unlink(c(script, sortie))

# Empreinte d'un petit data.frame (chaînes marquées UTF-8, non ASCII
# compris) : valeur calculée hors R (printf, md5sum de GNU coreutils ; voir
# tests/unitaires/test_construire_table.R ; doubles en octets IEEE 754 depuis
# #35, ADR 0011), recalculée dans deux processus de locales différentes.
EMPREINTE_ATTENDUE <- "2264ac10aa5504caec70eb1f97b2fb76"
emp_code <- c(
  "D <- as.Date",
  "d <- data.frame(c = c('deces', 'en_cours', NA), e = D(c('2020-03-01', '2016-05-20', '2024-02-29')),",
  "  n = D(c('1960-07-01', '1945-10-15', '1964-02-29')), s = D(c(NA, '2019-02-10', '2024-12-31')),",
  "  ic = c(1, 2, 3e10), it = c(1L, NA, 3L), sg = c('a\"b', 'c\\\\d\\te', '\\u00e9t\\u00e9'),",
  "  sx = factor(c('H', 'F', 'H')), stringsAsFactors = FALSE)",
  "Encoding(d$sg) <- 'UTF-8'",
  "roles <- c(sexe = 'sx', segment = 'sg', id_tete = 'it', id_contrat = 'ic', date_sortie = 's',",
  "           date_naissance = 'n', date_entree = 'e', cause_sortie = 'c')")
# Locale UTF-8 réellement disponible sur la plateforme (sondée par le harnais,
# issue #34) : C.UTF-8 n'existe pas partout (Windows). Aucune : échec explicite.
LOCALE_UTF8 <- locale_utf8_disponible()
verifier("empreinte, sous-processus : une locale UTF-8 est disponible",
         if (nzchar(LOCALE_UTF8)) TRUE
         else sprintf("aucune locale UTF-8 disponible parmi %s : cas UTF-8 non exécuté", paste(LOCALES_UTF8, collapse = ", ")))
for (lang in c("C", if (nzchar(LOCALE_UTF8)) LOCALE_UTF8)) {
  script <- tempfile(fileext = ".R")
  sortie <- tempfile(fileext = ".txt")
  writeLines(c(sprintf("library(tablexp, lib.loc = %s)", deparse(BIBLIOTHEQUE)), emp_code,
               sprintf("writeLines(c(Sys.getlocale('LC_CTYPE'), l10n_info()[['UTF-8']], tablexp:::empreinte_donnees(d, roles)), %s)",
                       deparse(sortie))), script)
  r <- executer_rscript(script, env = c(paste0("LANG=", lang), paste0("LC_ALL=", lang)))
  verifier(sprintf("empreinte, sous-processus LANG=%s : égale à la valeur calculée hors R (%s)", lang,
                   EMPREINTE_ATTENDUE),
           if (r$statut != 0L) paste(r$sortie, collapse = " | ")
           else if (!file.exists(sortie)) "fichier de sortie du sous-processus absent"
           else {
             lu <- readLines(sortie)  # locale, session UTF-8 (TRUE / FALSE), empreinte
             # « C » : nom exact ; locale UTF-8 : session effectivement en UTF-8
             # (le nom rendu par Sys.getlocale() varie selon la plateforme).
             effective <- if (identical(lang, "C")) identical(lu[1L], "C") else identical(lu[2L], "TRUE")
             if (!effective) sprintf("locale effective %s (UTF-8 : %s) au lieu de %s", lu[1L], lu[2L], lang)
             else if (identical(lu[3L], EMPREINTE_ATTENDUE)) TRUE
             else sprintf("locale %s : empreinte %s", lu[1L], lu[3L])
           })
  unlink(c(script, sortie))
}

# Taux bruts (#14) : plan R1 de la spécification d'actuary (B, plans de
# référence) sur le portefeuille simulé ; identical() hors `execution`,
# rejeu de la fiche, autre processus ; invariance : le plan sans `brut` donne
# l'objet du plan avec `brut` privé des seuls ajouts de l'étape.
fichier_courant("construction avec l'étape brut (construire_table) : identical(), rejeu, autre processus")

brut_code <- c(
  "plan_b <- plan",
  "plan_b$delai_declaration <- 0",
  "plan_b$etapes$exposition$par_annee <- FALSE",
  "plan_b$etapes$brut <- list(estimateurs = c('poisson', 'binomial'), niveau = 0.95)",
  "xb <- tablexp::construire_table(s, roles, plan_b)",
  "xb$execution <- NULL")
eval(parse(text = brut_code))
verifier("construction avec brut, même processus : deux exécutions identical() hors execution",
         identical(xb, sans_execution(construire_table(s, roles, plan_b))))
verifier("construction avec brut : rejeu construire_table(donnees, fiche$roles, fiche$plan, fiche$provenance) identical() hors execution",
         identical(xb, sans_execution(construire_table(s, xb$fiche$roles, xb$fiche$plan, xb$fiche$provenance))))
verifier("construction avec brut : fiche$plan porte l'étape brut, fiche$hypotheses_brut juste après fiche$hypothese_censure (#64)",
         identical(xb$fiche$plan, plan_b) &&
           identical(names(xb$fiche)[match("hypothese_censure", names(xb$fiche)) + 1L], "hypotheses_brut"))
# Invariance du plan sans `brut` (la comparaison à l'état de f9ab269 relève
# des références de non-régression, #17).
invariance_sans_brut <- function(xb, plan_b) {
  p0 <- plan_b; p0$etapes$brut <- NULL
  y0 <- sans_execution(construire_table(s, roles, p0))
  z <- xb
  z$etapes$brut <- NULL; z$fiche$hypotheses_brut <- NULL; z$fiche$plan <- p0
  garde <- z$avertissements$etape != "brut"
  z$avertissements <- z$avertissements[garde, , drop = FALSE]; rownames(z$avertissements) <- NULL
  z$fiche$avertissements <- z$avertissements
  # Empreinte du résultat (#67) : recalculée sur l'objet privé des ajouts.
  z$fiche$empreintes$resultat <- tablexp:::empreinte_resultat(z)
  identical(y0, z)
}
verifier("invariance du plan sans brut (R1) : objet identical() à celui du plan avec brut, hors etapes$brut, fiche$plan, fiche$hypotheses_brut et avertissements de l'étape brut (empreinte du résultat recalculée, #67)",
         invariance_sans_brut(xb, plan_b))
verifier("invariance du plan sans brut (R4 : sexe, par_annee = TRUE, poisson seul, 0,95) : même contrôle", {
  plan_4 <- plan_b
  plan_4$etapes$exposition$par_annee <- TRUE
  plan_4$etapes$brut$estimateurs <- "poisson"
  invariance_sans_brut(sans_execution(construire_table(s, roles, plan_4)), plan_4)
})
script <- tempfile(fileext = ".R")
sortie <- tempfile(fileext = ".rds")
writeLines(c(sprintf("library(tablexp, lib.loc = %s)", deparse(BIBLIOTHEQUE)),
             "set.seed(7L); invisible(runif(3))  # état de l'appelant différent",
             sim_code, constr_code, brut_code, sprintf("saveRDS(xb, %s)", deparse(sortie))), script)
r <- executer_rscript(script)
verifier("construction avec brut, sous-processus R : exécution sans erreur",
         if (r$statut == 0L) TRUE else paste(r$sortie, collapse = " | "))
verifier("construction avec brut, autre processus : objet identical() hors execution (taux, bornes, fiche)",
         if (!file.exists(sortie)) "fichier de sortie du sous-processus absent" else identical(xb, readRDS(sortie)))
unlink(c(script, sortie))

# Kaplan-Meier (#15) : plan R6 de l'ADR 0009 (annotation du 17/10/2026, (b)),
# R1 avec les trois estimateurs ; invariance : le plan R1 donne l'objet de R6
# privé des seuls ajouts de Kaplan-Meier (tables, hypothèse, statuts, états,
# diagnostics, paramètres, avertissement, fiche).
fichier_courant("construction avec Kaplan-Meier (plan R6) : identical(), rejeu, autre processus, invariance")

km_code <- c(
  "plan_6 <- plan_b",
  "plan_6$etapes$brut$estimateurs <- c('poisson', 'binomial', 'kaplan_meier')",
  "x6 <- tablexp::construire_table(s, roles, plan_6)",
  "x6$execution <- NULL")
eval(parse(text = km_code))
verifier("R6, même processus : deux exécutions identical() hors execution",
         identical(x6, sans_execution(construire_table(s, roles, plan_6))))
verifier("R6 : rejeu construire_table(donnees, fiche$roles, fiche$plan, fiche$provenance) identical() hors execution",
         identical(x6, sans_execution(construire_table(s, x6$fiche$roles, x6$fiche$plan, x6$fiche$provenance))))
verifier("R6 : tables kaplan_meier et kaplan_meier_sauts présentes, somme de d par cellule = événements de l'exposition ; avertissement kaplan_meier_ensemble_a_risque_vide réservé aux cellules de cet état qui portent un événement (absent s'il n'y en a aucune)", {
  km <- x6$etapes$brut$resultat$kaplan_meier
  a <- x6$avertissements[x6$avertissements$code == "kaplan_meier_ensemble_a_risque_vide", , drop = FALSE]
  n_perdus <- sum(km$etat == "ensemble_a_risque_vide" & km$evenements > 0L)
  nrow(x6$etapes$brut$resultat$kaplan_meier_sauts) > 0L &&
    identical(km$evenements, x6$etapes$exposition$resultat$exposition$evenements) &&
    (if (n_perdus) identical(a$nombre, n_perdus) else !nrow(a))
})
verifier("invariance du plan sans kaplan_meier (R1 contre R6) : objet identical() à celui de R6 privé des ajouts de Kaplan-Meier (empreinte du résultat recalculée, #67)", {
  z <- x6
  b <- z$etapes$brut
  b$resultat <- b$resultat[c("poisson", "binomial")]
  b$parametres$estimateurs <- c("poisson", "binomial")
  b$parametres$hypotheses$kaplan_meier <- NULL
  b$parametres$ensemble_a_risque <- NULL; b$parametres$denominateur_instants <- NULL
  b$parametres$statuts <- b$parametres$statuts[b$parametres$statuts$estimateur != "kaplan_meier", , drop = FALSE]
  b$diagnostics$kaplan_meier <- NULL
  b$diagnostics$etats <- b$diagnostics$etats[b$diagnostics$etats$estimateur != "kaplan_meier", , drop = FALSE]
  z$etapes$brut <- b
  garde <- z$avertissements$code != "kaplan_meier_ensemble_a_risque_vide"
  z$avertissements <- z$avertissements[garde, , drop = FALSE]; rownames(z$avertissements) <- NULL
  z$fiche$avertissements <- z$avertissements
  z$fiche$plan <- plan_b
  z$fiche$hypotheses_brut <- b$parametres[names(xb$fiche$hypotheses_brut)]
  # Empreinte du résultat (#67) : recalculée sur l'objet privé des ajouts.
  z$fiche$empreintes$resultat <- tablexp:::empreinte_resultat(z)
  identical(xb, z)
})
script <- tempfile(fileext = ".R")
sortie <- tempfile(fileext = ".rds")
writeLines(c(sprintf("library(tablexp, lib.loc = %s)", deparse(BIBLIOTHEQUE)),
             "set.seed(11L); invisible(runif(2))  # état de l'appelant différent",
             sim_code, constr_code, brut_code, km_code, sprintf("saveRDS(x6, %s)", deparse(sortie))), script)
r <- executer_rscript(script)
verifier("R6, sous-processus R : exécution sans erreur",
         if (r$statut == 0L) TRUE else paste(r$sortie, collapse = " | "))
verifier("R6, autre processus : objet identical() hors execution (Kaplan-Meier compris)",
         if (!file.exists(sortie)) "fichier de sortie du sous-processus absent" else identical(x6, readRDS(sortie)))
unlink(c(script, sortie))

# Non-régression (#17 ; ADR 0009, points 3.6 à 3.8) : chaque plan de
# référence sur son entrée (champ `entree`, point 4.1), aplati et comparé à son fichier ;
# témoins sur des copies temporaires.
fichier_courant("références de non-régression (ADR 0009) : plans R1 à R36, plans de suivi R37 et R38 (entrée suivi_reference), aller-retour, comparaison aux fichiers")

# Chargement par parse(encoding = "UTF-8") : littéraux marqués UTF-8 en
# toute locale (charger_utf8() d'outils_reference.R, recopié ici).
local(for (e in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8",
                      keep.source = FALSE)) eval(e, globalenv()))
DOSSIER_REFERENCES <- file.path(RACINE, "tests", "reference")
# Plans sans fichier de référence (point 3.7) : échec attendu renvoyant à
# l'issue de création du plan (#17 pour R1 à R6, créés en `1019d8e`). Vecteur
# nommé : identifiant du plan -> issue de création. Le commit de référence de
# la session principale retire de cette liste les plans qu'il crée (succès
# inattendu sinon).
# R13 (#169, commit (3c) de B15 ; ADR 0016, point 8.4) : recette agrégats ;
# R14 (#180, commit (4c) de B15 ; spécification de #180, § 13) : recette
# stocks successifs ; créés par le commit de référence (R) de B15, après visa
# d'actuary (M319), run CI 42637989632 (756fbfe).
# R15 (#223, #144), R16 et R17 (#225) (B19, claude/lissage-whittaker ;
# M415) : lissage de Whittaker-Henderson, coherence_regularite et validation
# de la table lissée ; création au (R) de B19, sur la CI, après visa (issue
# de création : celle de la méthode de lissage du plan) ; créés par le commit
# de référence (R) de B19, run CI 43184987915 (e8d7910), visa délégué M420.
# R18 (#430, B46, claude/fermeture ; spécification d'actuary-approfondi,
# commentaire 7324853735, § 3 ; M655, P3) : plan de R15 avec une fermeture de
# Denuit-Goderniaux ; création à l'étape (R1) de B46, sur la CI, après visa
# du mainteneur (table finale) ; créé par le commit de référence de (R1).
# R19 (#431, B46, claude/fermeture ; spécification d'actuary-approfondi,
# commentaire 7337279363, § 3 ; M659, P-E) : plan de R15 avec une fermeture
# de Kannisto K2 ; création à la régénération de fin (R2) de B46, sur la CI,
# après visa du mainteneur (table finale) ; créé par le commit de référence
# de (R2) (exécution 46941375623, sur 0a653d7).
# R20 (#433, B46, claude/fermeture ; spécification d'actuary-approfondi,
# commentaire 7348410036, § 9) : plan de R15 avec une fermeture par une
# procédure de type Coale-Kisker ; création à la régénération de fin (R2) de
# B46, sur la CI, après visa du mainteneur (table finale) ; créé par le
# commit de référence de (R2) (même exécution).
# R21 (#450, B53, claude/table-unique ; ADR 0022, point 10.2, M809) : plan de
# R19 avec une table unique par combinaison en l_x (voie A) ; R22 (#491,
# #484 ; ADR 0022, point 10.3, M805, M810) : population regroupée sur
# reference_defauts (voie B, lignes sans sexe gardées ; issue de création :
# celle de la voie B, #491, le renvoi du harnais étant d'un seul numéro ; R22
# protège aussi #484) ; création à l'étape (R) de B53, sur la CI, après visa du
# mainteneur (tables finales nouvelles, visa du 08/12/2026) ; créés par le
# commit de référence de (R) (exécution 48015338000, sur 7df2532).
# R23 et R24 (#524, B58, claude/comparaison-tables ; plan d'actuary-approfondi
# de l'étape (R) de B58, § 1 ; M898) : étape comparaison sur la table finale
# de R19 (fermée) et sur celle de R15 (non fermée) ; création à l'étape (R) de
# B58, sur la CI, après la régénération de R1 à R22 (exécution 48679237334,
# sur 71c9c64, le 11/12/2026) et le visa du mainteneur (références
# nouvelles) ; créés par le commit de référence de la création (exécution
# 48684220799, sur 408f725, le 11/12/2026, visa du mainteneur), qui les
# retire d'ici.
# R25 à R27 (#530, #529, #485, B59, claude/marge ; plans définitifs
# d'actuary-approfondi de l'étape (R) de B59, visés par le mainteneur le
# 12/12/2026, M941) : R25, plan de R18 avec une marge sur q_x ; R26, plan de
# R21 avec une structure par sexe déclarée et une marge sur l'intensité ;
# R27, plan de R23 avec la fermeture de Kannisto K1 de deux tables de
# comparaison et une marge neutre ; issue de création d'un seul numéro (renvoi
# du harnais) : #530 (marge) pour R25, #485 (effet de structure, écho de
# effet_structure et des structure_* dans etapes/table_unique/parametres)
# pour R26, qui protège aussi #530, #529 (fermeture des tables de
# comparaison) pour R27 ; création à l'étape (R) de B59, sur la CI, après la
# régénération de R10, R13 et R15 à R24 (transitions #530, #529, #485,
# closes par l'exécution 49018429238 sur 1362b6e, M943) ; le commit de
# référence de la création les a retirés d'ici : vide depuis la création de
# R25 à R27 (exécution 49026773398 sur 602e87a, visa du mainteneur).
# R28 (#588) et R29 (#589) (B65, claude/positionnement-brass-glm ; plans
# d'actuary-approfondi de l'étape (R) de B65, P1 à P4 acceptés par le
# mainteneur le 17/12/2026) : plan de R10 sous les méthodes brass et
# glm_reference, sur TD 88-90 embarquée (clé td) ; création à l'étape (R) de
# B65, sur la CI, après visa du mainteneur (références nouvelles) ; le commit
# de référence de la création les a retirés d'ici : vide depuis la création
# de R28 et R29 (exécution 50174071711 sur 51be404, visa P6 du mainteneur du
# 18/12/2026).
# R30 et R31 (#190, B70, claude/stocks-suites ; spécification
# d'actuary-approfondi, § 7 ; M1163, M1164) : recette des stocks successifs et
# recette des lignes sur le même jeu à plusieurs contrats par tête ; création à
# l'étape (R) de B70, sur la CI, après visa d'actuary-approfondi ; le commit de
# référence de la création les a retirés d'ici : vide depuis (exécution
# 51137398988 sur bfddf7d).
# R32 (#627, B72, claude/ponderation-montants ; ADR 0027, point 11.2) : taux
# bruts pondérés par les montants, sans table finale ; création à l'étape (R) de
# B72, sur la CI, après la régénération de R1 à R29 et R31 et le visa
# d'actuary-approfondi ; le commit de référence de la
# création l'a retiré d'ici : vide depuis (exécution 51571668481 sur
# 8acd0be).
# R33 (#632, #633, B73, claude/ponderation-positionnement ; spécification
# d'actuary-approfondi du 24/12/2026, § 8) : première table finale pondérée par
# les montants ; créée à l'étape (R2) de B73, sur la CI (exécution 51787662344,
# sur a8e0cdc), après visa du mainteneur (M1213).
# R34 et R35 (#644, B75, claude/bootstrap ; ADR 0028, point 12) : étape
# incertitude ; créées à l'étape (R) de B75, sur la CI (exécution 52159321102, sur
# 148535c), après deux productions comparées et le visa du mainteneur (M1249).
# R36 (#531, B76, claude/bootstrap-suites ; ADR 0009, annotation du 28/12/2026, (a))
# : marge par quantile du bootstrap ; créée à l'étape (R2) de B76, sur la CI
# (exécution 52594071559, sur 31342f3), après deux productions comparées et le
# visa du mainteneur (M1273).
# R37 et R38 (#661, B78, claude/suivi-experience ; ADR 0029, point 13 et seconde
# annotation, (ae)) : suivi d'expérience ; créées à l'étape (R) de B78, sur la CI
# (exécution 53001681600, sur e99c22f), après deux productions comparées et
# le visa du mainteneur ; leur boucle suit celle des constructions.
SANS_REFERENCE <- character(0)
# Transitions en cours (ADR 0009, point 9.5 et troisième annotation du
# 19/10/2026 ; #47) : liste unique des changements de résultat annoncés dont
# les références ne sont pas encore régénérées. Vide hors transition ; le
# commit de référence de la session principale la vide. Une transition (une
# issue peut en porter plusieurs, à plans deux à deux disjoints, ADR 0009,
# quatrième annotation du 19/10/2026, (b)) :
#   list(issue = "#N", plans = c("R1", ...), changements = list(<changement>, ...))
# Un changement nomme un chemin et la nature exacte du changement admis ; il
# doit être OBSERVÉ sur la référence commitée telle qu'elle est lue, avant
# tout alignement (sinon : « changement déclaré non observé ») :
#   list(chemin = , nature = "type", de = "double", vers = "integer")
#       conversion de type sans perte (double <-> integer) ; la référence est
#       du type `de` ; seconde conversion admise, logical -> character
#       (#177), d'un vecteur vide seulement (logical(0) -> character(0)) ;
#   list(chemin = , nature = "valeur", valeurs = , positions = )
#       valeurs numériques nouvelles (ou logiques, sur une référence
#       logical seulement : lignes ajoutées à un data.frame à colonne
#       logical, #540 ; à consigner par annotation de l'ADR 0009, troisième
#       annotation du 19/10/2026, (b)). Sans `positions`, `valeurs` remplace
#       tout le vecteur, de n'importe quelle longueur (changement de
#       longueur compris : il n'y a pas de nature « longueur ») et diffère de
#       la référence ; avec `positions` (rangs à partir de 1), la longueur
#       reste celle de la référence et chaque position déclarée diffère ;
#   list(chemin = , nature = "valeur de chaîne", valeurs = , positions = )
#       idem pour des chaînes (version, empreinte) ;
#   list(chemin = , nature = "ajout", type = , longueur = )
#       chemin absent de la référence, présent dans l'objet seul, de ce type
#       et de cette longueur (les valeurs relèvent du tableau avant / après) ;
#   list(chemin = , nature = "retrait", type = , longueur = )
#       chemin présent dans la référence seule, de ce type et de cette longueur.
# Plusieurs transitions peuvent porter sur un même plan : leurs changements
# s'unissent. Deux déclarations identiques s'appliquent une fois ; sont des
# erreurs : deux valeurs différentes à une même position, un vecteur entier et
# une autre déclaration de valeurs sur un même chemin, deux conversions de
# type, un ajout ou un retrait combiné à une autre nature sur un même chemin.
# Un changement de fiche/empreintes/donnees n'est admis qu'en « valeur de
# chaîne » sans `positions`, avec un changement de
# fiche/empreintes/representation et la garde 3.2 (entree_inchangee()), qui
# prouve que l'entrée est inchangée sous la représentation de la référence.
# Pour chaque plan listé : un test ordinaire « seul écart » aligne la
# référence sur les changements déclarés (aligner_reference()) puis exige une
# comparaison sans aucun autre écart ; la comparaison stricte est un échec
# attendu renvoyant à l'issue de la première transition de la liste qui porte
# le plan : après la régénération, elle réussit et fait échouer la batterie
# (succès inattendu), le test « seul écart » échouant aussi (changement
# déclaré non observé). Un plan non listé passe par le test ordinaire de la
# comparaison au fichier.
# Transitions #35 et #42 closes par la régénération unique de B4 (run CI
# 39315172327, d18c269) ; transitions #57, #64 et #67 closes ensemble par la
# régénération unique de B5 (run CI 39435673257, 5757c30 ; ADR 0009, point
# 9.5). Transitions #73 (commit (1) de B13, ADR 0015, point 3.4 : fiche 5,
# champ tables_reference) et #31 (commit (5) de B13 : textes des lignes 3,
# 8, 9 et 12 de STATUTS_BRUT) closes par la régénération unique (R) de B13
# (run CI 42257221627).
# Transition #169 (commit (3b) de B15, ADR 0016, point 8.2 ; M333 : fiche 6,
# champ conditionnel hypotheses_recette, absent de R1 à R12 ; seule
# fiche/version_fiche changeait dans le corps, M334) close par la
# régénération (R) de B15 (run CI 42635335347, bd63b73).
# Transitions #174, #177, #179, #178 et #185 (B16 ; types des dénombrements,
# etat_cellule, ligne khi2_pearson/variance_h0, colonnes p_*_asymptotique des
# sous-groupes, statuts du positionnement et de l'homogénéité) closes par la
# régénération unique (R) de B16 (run CI 42771679323, ecaead0).
# Transitions #199, #200 et #202 (B18 ; types des 27 chemins de dénombrement,
# textes de statut de sous_groupes/bornes_exactes et sous_groupes/p_valeurs,
# texte de tests/p_asymptotique de l'homogénéité) closes par la régénération
# unique (R) de B18 (run CI 42982198441, 140a41b) ; transition_199(),
# transition_200(), transition_202() et les constantes *_200 et *_202
# retirées. CHEMINS_199 reste : liste des 27 chemins de dénombrement de #199
# (ADR 0009, seconde annotation du 10/11/2026, point 9.6 et (e)), lue par le
# contrôle des clés retirées de TOLERANCES ; quatre jeux de plans disjoints :
# {R8, R9} 17 chemins (validation 9, importance_exclusions 8) ; {R10} 16
# (positionnement 5, validation 9, importance_exclusions 2) ; {R11, R12} 5
# (homogeneite) ; {R13} 5 (positionnement).
CHEMINS_199 <- list(
  validation = paste0("etapes/validation/", c(
    "resultat/sous_groupes/observes", "resultat/sequences_runs/positifs", "resultat/sequences_runs/negatifs",
    "resultat/sequences_runs/runs", "resultat/monte_carlo/tirages_effectues", "diagnostics/etats/evenements",
    "diagnostics/evenements_sans_attendu", "diagnostics/evenements_hors_plage", "diagnostics/evenements_total")),
  importance_exclusions_1 = paste0("etapes/importance_exclusions/resultat/smr_comparateur_1/", c(
    "observes", "evenements_sans_exposition_retenue")),
  importance_exclusions_2 = paste0("etapes/importance_exclusions/resultat/smr_comparateur_2/", c(
    "observes", "evenements_sans_valeur_table", "evenements_taux_table_egal_un", "evenements_sans_attendu",
    "evenements_hors_plage", "observes_conserves")),
  positionnement = paste0("etapes/positionnement/", c(
    "resultat/smr/observes", "diagnostics/etats/evenements", "diagnostics/evenements_sans_attendu",
    "diagnostics/evenements_hors_plage", "diagnostics/evenements_total")),
  homogeneite = paste0("etapes/homogeneite/", c(
    "resultat/segments/observes", "resultat/monte_carlo/jeux/tirages_effectues",
    "diagnostics/evenements_cellules_evenement_sans_exposition", "diagnostics/evenements_hors_plage",
    "diagnostics/evenements_total")))
# Transition #215 (porteuse claude/lissage-whittaker, commit (2c) ; tournure
# S5 de #203 des lignes sous_groupes/bornes_exactes, p_valeurs et
# p_valeurs_asymptotiques de STATUTS_VALIDATION, R8 et R9) close par la
# régénération (R) de B19 ; transition_215(), utf8_215() et les constantes
# *_215 retirées.
# Transitions de la reprise des textes de statut et des mentions (#144,
# #244, #245, #246 ; avis d'actuary-approfondi du 12/11/2026) closes par la
# régénération de R15 à R17 (exécution 43203864780) ; transition_textes_245(),
# utf8_245(), apres_245() et les constantes *_245 retirées.
# Transitions #159 (mention d'indépendance des unités en fin de statut des
# lignes de loi, R1 à R17, textes seuls) et #218 (écart minimal détectable
# theta_80 de l'homogénéité, R11 et R12, par ajouts) closes par la régénération
# unique (R) de B30 (exécution 44586537589, b29caa5) ; transition_159(),
# apres_159(), transition_218() et les constantes *_159 et *_218 retirées. Le
# bloc R11 et R12 de #218 (C4, recalcul indépendant, états, aucun signal) reste,
# lu sur les références régénérées.
# Transitions #242 (dimension du noyau de la pénalité, colonne integer
# segments/dimension_non_penalisee et statuts, R15 à R17), #247 (condition
# d'existence du maximum de wh_poisson, hypothèse du lissage de R16 et R17),
# #248 (attribution des Lignes directrices et statuts de coherence_regularite,
# R15) et #249 (forme close de ln |K'K|+, arrêt après demi-pas, plancher de bruit
# de lambda^ ; R16 et R17) closes par la régénération unique (R) de B39
# (exécution 45867016143, sur 972a0c5) ; transition_242(), transition_247(),
# transition_248(), transition_249(), statuts_lissage_b39(),
# hypothese_lissage_b39() et les constantes *_242, *_247, *_248 et *_249
# retirées. Aucun bloc de test n'en dépendait : il ne reste rien à conserver.
# Transition #484 (B53, claude/table-unique ; avis d'actuary du 08/12/2026,
# C2 : textes de statut informativite_sexe et etat_informativite de R22) close
# par la régénération de R22 sur la CI (exécution 48039901337, sur b441df9) ;
# transition_484() et les constantes *_484 retirées. Aucun bloc de test n'en
# dépendait : il ne reste rien à conserver.
# Transitions #523 (fiche 7 : version_fiche 6 -> 7, champs déclarés de validité
# et d'usage, fiche/validite_usage et fiche/plan/validite_usage ; E3.8) et #524
# (champ fiche$decalages_age ; E2.17) de B58, sur R1 à R22, fiche seule, closes
# par la régénération de R1 à R22 de l'étape (R) de B58 sur la CI (exécution
# 48679237334, sur 71c9c64, le 11/12/2026 ; M887) ; transition_523(),
# transition_524(), noms_fiche_7(), VIDE_523, controle_vide_523(),
# controle_vide_524(), en_transition_523() et en_transition_524() retirées.
# Les valeurs que leurs gardes exigeaient (bloc vide explicite, « non
# déclaré », drapeau FALSE, decalages_age NULL) sont désormais comparées aux
# références régénérées.
# Transition #524, constat F1 de la revue finale (B58, claude/comparaison-tables ;
# clé naturelle des lignes de comparaison, CLE_LIGNE_COMPARAISON, M885 ; voie
# (a) d'actuary-approfondi ; 977a21a) : R23 et R24, étape comparaison seule
# (colonnes sexe_table, decalages, sexe_table_extremum, decalages_extremum),
# close par la régénération de R23 et R24 sur la CI (exécution 48789919161,
# sur 88587f6, le 11/12/2026 ; M902) ; COLONNES_524F1, transition_524f1(),
# controle_valeurs_524f1() et en_transition_524f1() retirées. Les valeurs que
# la garde exigeait sont désormais comparées aux références régénérées.
# Transitions #530 (septième élément `marge` de x$table, NULL sans l'étape
# marge ; R10, R13, R15 à R24, table seule), #529 (fermeture déclarée d'une
# table de comparaison sous « aucune », reprise P1 comprise : colonnes
# lecture, etat_comparaison, lue_fermee, regle_lecture_imprimee,
# age_fin_cellules, fermetures NULL, ligne de statut lecture_fermee ; R23,
# R24) et #485 (effet de structure A^U / A^S sous « aucune » et écho de
# effet_structure dans etapes/table_unique/parametres ; R21, R22) de B59,
# closes par la régénération de l'exécution 49018429238, étape (R) de B59,
# M943 ; transition_530(), transition_529(), transition_485(),
# PLANS_TABLE_530, PLANS_COMPARAISON_529 et PLANS_TABLE_UNIQUE_485 retirées.
# Les gardes #529 et #485, qui contrôlent les objets construits et non la
# transition, restent (bloc de la boucle des plans), sur R23 et R24, R21 et
# R22 ; leurs valeurs sont aussi comparées aux références régénérées.
# Transition #530 des corrections du 13/12/2026 (B59, claude/marge ; M946,
# M947 ; e0a4c5f : statuts de la marge, statut composé de table/sorties,
# citation de la directive) close par la régénération de R25 à R27
# (exécution 49097959382, sur e0a4c5f) : transition_530m(), substituer_530()
# et les constantes *_530M retirées.
# Transitions #543 (textes de statut de l'étape comparaison, R23, R24, R27, et
# de qx_avant de l'étape marge, R25 à R27 ; actuary-approfondi, B60, étape
# (0'), A2 (a) du 13/12/2026), #541 (fiche 8, drapeau
# mention_best_estimate_zone_fermee de validite_usage, R1 à R27 ; ADR 0020,
# point 11.3 ; M965) et #540 (nature apres_marge de coherence_regularite, R25
# et R26 ; ADR 0024, cinquième annotation du 13/12/2026 ; M958, M959) de B60,
# closes par la régénération de R1 à R27 de l'étape (R) de B60 sur la CI
# (exécution 49275196585, sur cd56357) ; transition_543(), transition_541(),
# transition_540(), GRANDEURS_543, TEXTES_543, GRANDEURS_MARGE_543,
# TEXTE_QX_AVANT_543, NOM_APRES_MARGE_540, NOMS_AVANT_MARGE_540,
# STATUT_APRES_MARGE_540, DIAGNOSTICS_540 et ETAPE_540 retirées. La garde #541
# de la boucle des plans est recâblée sur la référence (la valeur du drapeau
# est désormais comparée à la référence régénérée ; le rendu de la mention
# dans le rapport figé, que la référence ne porte pas, reste contrôlé). Le
# témoin de la nature « valeur » à valeurs logiques (outillage général), les
# invariants R25 / R18 et R26 / R21 et sans_apres_marge() restent : la nature
# apres_marge et les noms « avant marge » demeurent dans R25 et R26.
# Transitions #550 (statuts E2.20 de la colonne etat de coherence_regularite,
# R21, R25, R26 ; textes T1 à T5 d'actuary-approfondi, M982, M984) et #549
# (« table unique construite par l'outil » dans les textes restitués, R21 et
# R26 ; M982, M983) de B61, closes par la régénération de R21, R25 et R26 de
# l'étape (R) de B61 sur la CI (exécution 49475838770, sur 47574fa) ;
# transition_550(), transition_549(), T1_550, T2_550, T3_550, T45_550,
# CHEMIN_550, FORMES_550, INSERTIONS_549, MOTIF_549 et INSERER_549 retirées.
# sans_apres_marge() garde la normalisation des statuts T1 et T3 (#550) : les
# invariants R25 / R18 et R26 / R21 restent.
# Transition #557 (statuts E2.20 des colonnes etat_superieure et
# etat_inferieure d'ordre_segments, natures finale et unique ; textes F0, F1,
# F2, U0 et U1 d'actuary-approfondi, étape (0′) de B62 ; D3 (a), M991) de
# B62, close par la régénération de R18 à R21, R25 et R26 de l'étape (R) de
# B62 sur la CI (exécution 49601866447, sur 526eef7) ; transition_557(),
# TEXTE_557, REGLE_557, MARGE_557, F0_557 à U1_557, CHEMIN_557 et FORMES_557
# retirées. sans_apres_marge() garde la normalisation des statuts F1 et U1
# (#557), lue dans le moteur : les invariants R25 / R18 et R26 / R21 restent.
# Transitions #597 (colonne algorithme de resultat/ajustement et statuts du
# second passage de Newton-Raphson sur l'information observée, R28 et R29 ;
# P9, Q4 (a), M1091), #593 (probabilité de Brass par
# -expm1(-inverse_brass(eta)), statuts de R28 ; P3 (a), P5, M1089, M1094) et
# #592 (composant etendue_ages, statuts « descriptif » et clause
# d'extrapolation au statut de qx, R10, R13, R28 et R29 ; P6, P7, M1090) de
# B66, closes par la régénération de R10, R13, R28 et R29 de l'étape (R1) de
# B66 sur la CI (exécution 50376174231, sur 922c557) ; transition_597(),
# apres_593(), transition_592(), apres_592(), SUBST_593, CHEMIN_STATUTS_597,
# CHEMIN_AJUSTEMENT_597, SOLVEUR_AVANT_597, SOLVEUR_APRES_597,
# STATUTS_BRASS_597, STATUT_GLM_597, FORMES_597, CHEMIN_RESULTAT_592,
# CLAUSE_QX_592, STATUTS_ETENDUE_592, COLONNES_ETENDUE_592 et FORMES_592
# retirées.
# Transition #591 (règle d'acceptation des pas de lisser_poisson() alignée
# sur le socle du positionnement, texte hypothese de R16 et R17 ; 11 chemins
# de la validation de R16 hors tolérance stricte ; M1088, M1094, visa du
# mainteneur du 18/12/2026) de B66, close par la régénération de R16 et R17
# de l'étape (R2) de B66 sur la CI (exécution 50397078127, sur 91e8820) ;
# transition_591(), CHEMIN_HYPOTHESE_591, SUBST_591 et APRES_R16_591
# retirées.
# Transitions #603 (arrêt de lisser_poisson() après un pas complet comme
# après un pas raccourci soumis au décrément de Newton du pas complet, règle
# V2, texte hypothese de R16 et R17 ; M1109, M1110, F1 (a), M1116) et #604
# (origine de DEMI_PAS_MAX_LISSAGE, règle de l'outil distincte de celle de
# WH 2.0.0, R16 et R17) de B67, closes par la régénération de R16 et R17 de
# l'étape (R) de B67 sur la CI (exécution 50605894810, sur 591270c) ;
# transition_603(), transition_604(), CHEMIN_HYPOTHESE_603, SUBST_603,
# CHEMIN_ORIGINE_604 et SUBST_604 retirées.
# Transition #607 (B68, étape (1) ; règle d'arrêt complète du socle dans
# l'origine de EPSILON_DEVIANCE_POSITIONNEMENT et la variable solveur des
# statuts sous brass et glm_reference, M1124, M1132 ; R28 et R29, chaînes
# seules), close par la régénération de R28 et R29 de l'étape (R) de B68 sur
# la CI (exécution 50642298785, sur 97d3d9c) ; transition_607(),
# CHEMIN_ORIGINE_607, CHEMIN_STATUT_607, AVANT_*_607, APRES_*_607 et
# SOLVEUR_607 retirées.
# Transition #190 (B70, étape (2a) ; troisième niveau de motifs des stocks
# successifs, M1158 à M1160 ; ADR 0016, annotation du 22/12/2026, (d) ; cinq
# lignes ajoutées en fin de la table des motifs de R14), close par la
# régénération de R14 de l'étape (R) de B70 sur la CI (exécution 51136928243,
# sur 27f7ca1) ; transition_190() et AJOUTS_190 retirées.
# Transition #667 (B79, étape (1) ; M1331 à M1333, M1335 ; ADR 0009, annotation du
# 01/01/2027 ; ADR 0015 et 0029, annotations du même jour) : p de Monte-Carlo de X2
# et G2 jugées sur des cellules regroupées, sur les dix-neuf références qui valident
# ou qui suivent. Aucune table finale.
#  - R8 à R10, R15 à R21, R25, R26, R28, R29, R33, R35 et R36 : paramètre
#    seuil_attendus_regroupement de la validation ; quatre lignes de plus à
#    statistiques (62 -> 66), dont les cinq colonnes sont déclarées entières ;
#  - R37 et R38 : même paramètre du suivi ; table tests (13 -> 14 lignes), deux
#    lignes retirées, trois ajoutées ; statut lignes_exclues.
# Lignes inchangées : lues dans la référence commitée, dont la forme est contrôlée
# (sinon arrêt). Valeurs nouvelles : littéraux %.17g relevés sur l'installation
# mesurée (VALEURS_667), et textes de la spécification du 01/01/2027 (§ 9 et 16) ;
# rien n'est lu dans le moteur ni dans l'objet contrôlé. Là où aucune réplication
# n'existe, les lignes ajoutées portent l'état et le statut de la p de Monte-Carlo de
# X2, inchangés. Le seuil, chemin ajouté, est contrôlé par les tests unitaires
# (test_validation.R, test_suivi.R). Close par la régénération unique (R) de B79, avec
# transition_667() et les constantes *_667. Pour les treize plans de #650, les colonnes de
# statistiques portent les valeurs finales des deux issues (appliquer_650(), plus bas).
VALEURS_667 <- list(
  R8 = list(groupes = 97, x2 = 96.582233161415232, esperance = 97, p_x2 = 0.497, e_x2 = 0.015803196164067571,
            g2 = 98.627741157774267, p_g2 = 0.46, e_g2 = 0.015752828317480008),
  R9 = list(groupes = 97, x2 = 97.129624795952253, esperance = 97, p_x2 = 0.467, e_x2 = 0.015769023083247739,
            g2 = 99.09508019564295, p_g2 = 0.433, e_g2 = 0.015660954281269068),
  R10 = list(groupes = 97, x2 = 95.473446241603199, esperance = 95, p_x2 = 0.465, e_x2 = 0.015764714554980054,
             g2 = 94.932048038630654, p_g2 = 0.497, e_g2 = 0.015803196164067571),
  R37 = list(groupes = 76, x2 = 69.693062947002858, esperance = 76, p_x2 = 0.672, e_x2 = 0.01483898864478304),
  R38 = list(groupes = 79, x2 = 70.490500020641775, esperance = 79, p_x2 = 0.763, e_x2 = 0.013440616392115355))
# Textes échappés (\u) : ce fichier est lu en codage natif sous la locale C, où un
# littéral non ASCII écrit ne serait pas marqué UTF-8.
TEXTES_667 <- local({
  regroupement <- paste("cellules retenues r\u00e9unies, dans chaque s\u00e9quence, de l'\u00e2ge le plus \u00e9lev\u00e9 au plus bas, jusqu'\u00e0 10",
                        "attendus au moins par groupe (etapes/validation/parametres/seuil_attendus_regroupement) ; les",
                        "s\u00e9quences dont le total est inf\u00e9rieur sont r\u00e9unies enti\u00e8res ; un reste rejoint un groupe d\u00e9j\u00e0",
                        "form\u00e9 ; un seul groupe, sous ce seuil, si le total g\u00e9n\u00e9ral lui est inf\u00e9rieur ; seuil choisi sur",
                        "des constats de simulation du projet, sans source")
  survie <- paste("sous le mod\u00e8le de survie, un \u00e9v\u00e9nement interrompt l'exposition et r\u00e9duit l'attendu auquel il est",
                  "compar\u00e9 : le niveau n'y est pas un r\u00e9sultat \u00e9tabli ; le regroupement le ram\u00e8ne pr\u00e8s de alpha dans les",
                  "constats de simulation du projet")
  survie_esperance <- paste("approximation sous le mod\u00e8le de survie, o\u00f9 un \u00e9v\u00e9nement interrompt l'exposition et r\u00e9duit",
                            "l'attendu auquel il est compar\u00e9")
  mc <- "e est l'erreur due au nombre fini de r\u00e9plications, distincte de l'erreur d'estimation ; queue sup\u00e9rieure"
  tests <- paste("unit\u00e9s d'observation ind\u00e9pendantes ; sous l'unit\u00e9 contrat, les d\u00e9c\u00e8s sont sur-dispers\u00e9s et les tests sont",
                 "anti-conservateurs \u00e0 attendus grands (r\u00e9sultat asymptotique), l'erreur de niveau \u00e9tant de sens non \u00e9tabli",
                 "en g\u00e9n\u00e9ral \u00e0 petits attendus")
  valeur_h0 <- paste("unit\u00e9s d'observation ind\u00e9pendantes ; sous l'unit\u00e9 contrat, les d\u00e9c\u00e8s sont sur-dispers\u00e9s et la valeur",
                     "sous H0 (i) diff\u00e8re de celle de la loi r\u00e9elle, dans un sens non \u00e9tabli en g\u00e9n\u00e9ral")
  x2r <- paste("descriptif : somme sur les groupes de (D_g - A_g)^2 / A_g, D_g et A_g sommes des D_c et des A_c du groupe ;",
               regroupement)
  g2r <- paste("descriptif : 2 somme sur les groupes de [D_g ln(D_g / A_g) - (D_g - A_g)] ;", regroupement)
  nulle <- " ; nulle par construction, \u00e0 l'arrondi pr\u00e8s, si chaque segment tient dans un seul groupe"
  constats <- " ; constats de simulation du projet :"
  list(
    groupes = paste("descriptif : nombre G de groupes ;", regroupement),
    independante = list(
      x2 = x2r, g2 = g2r,
      esperance = paste("exact sous H0 (i), E^c tenue pour fixe : E[statistique_regroupee] = G ;", survie_esperance, ";",
                        valeur_h0),
      p = paste("p de statistique_regroupee ; niveau exact sous H0 (i), E^c tenue pour fixe : P_H0(p_MC <= alpha) <= alpha,",
                "le regroupement ne d\u00e9pendant que des A_c ;", survie, ";", mc, ";", tests)),
    smr = list(
      x2 = paste0(x2r, nulle), g2 = paste0(g2r, nulle),
      esperance = paste("exact sous H0 (i) conditionnellement aux O_s, E^c tenue pour fixe, quel que soit theta : somme sur les",
                        "groupes de Var(D_g | O_s) / A_g, \u00e9gale \u00e0 G - S quand aucun groupe ne r\u00e9unit deux segments ;",
                        survie_esperance,
                        "; non produite si chaque segment tient dans un seul groupe, n = S compris : D_g = A_g par construction,",
                        "statistiques regroup\u00e9es nulles (\u00e9tat contraint_par_positionnement) ;", valeur_h0),
      p = paste("p de statistique_regroupee ; niveau exact sous H0 (i) conditionnellement aux O_s, E^c tenue pour fixe, quel",
                "que soit theta : P_H0(p_MC <= alpha | O_s) <= alpha ; r\u00e9plications multinomiales (O_s ; pi_c) par segment, le",
                "regroupement ne d\u00e9pendant que des A_c, fix\u00e9s par les O_s ;", survie, ";", mc, "; non produite si chaque",
                "segment tient dans un seul groupe (\u00e9tat contraint_par_positionnement) ;", tests)),
    # Changements de textes existants : ajout en fin, ou remplacement.
    x2_cellules = c("(D - A)^2 / A", paste("(D - A)^2 / A, cellule par cellule ; un seul \u00e9v\u00e9nement dans une cellule d'attendu",
                                           "A_c tr\u00e8s faible peut en faire l'essentiel")),
    p_asymptotique = c("seule p_monte_carlo a un niveau garanti sous H0 (i)",
                       paste("seule p_monte_carlo, calcul\u00e9e sur des cellules regroup\u00e9es, a un niveau garanti sous H0 (i), E^c",
                             "tenue pour fixe")),
    signes = paste(" ; calcul\u00e9e cellule par cellule : sous le mod\u00e8le de survie, son niveau d\u00e9passe un peu alpha quand",
                   "presque toutes les cellules ont des attendus A_c tr\u00e8s faibles (constat de simulation du projet)"),
    wilcoxon = paste(" ; calcul\u00e9e cellule par cellule : sous le mod\u00e8le de survie, elle est trop souvent petite quand beaucoup",
                     "de cellules ont des attendus A_c tr\u00e8s faibles, o\u00f9 un \u00e9v\u00e9nement interrompt l'exposition (constat de",
                     "simulation du projet)"),
    x2_ajustee = paste(constats, "quand des attendus A_c sont tr\u00e8s faibles, cette p est souvent trop petite pour une table",
                       "juste, et le test voit mal une table fausse"),
    g2_ajustee = paste(constats, "quand beaucoup d'attendus A_c sont tr\u00e8s faibles, cette p est trop grande et le test ne",
                       "signale presque plus rien, que la table soit juste ou fausse ; quand les cellules les plus \u00e2g\u00e9es ne",
                       "comptent que quelques unit\u00e9s d'observation, elle est un peu trop souvent petite pour une table juste"),
    suivi = list(
      groupes = paste("descriptif : nombre de groupes. Dans chaque modalit\u00e9 que la table distingue, les \u00e2ges sont r\u00e9unis, du",
                      "plus \u00e9lev\u00e9 au plus bas, jusqu'\u00e0 10 d\u00e9c\u00e8s attendus au moins par groupe. Les modalit\u00e9s qui n'en ont pas",
                      "autant sont r\u00e9unies enti\u00e8res ; un reste rejoint un groupe d\u00e9j\u00e0 form\u00e9. Si le total n'atteint pas 10, il",
                      "n'y a qu'un groupe. Seuil choisi sur des simulations du projet, sans source"),
      x2 = "descriptif : somme sur les groupes de (observ\u00e9s \u2212 attendus)\u00b2 / attendus",
      esperance = paste("exact sous l'hypoth\u00e8se test\u00e9e, exposition tenue pour fixe : esp\u00e9rance de la statistique regroup\u00e9e,",
                        "\u00e9gale au nombre de groupes ; sous le mod\u00e8le de survie, approximation"),
      p = paste("Monte-Carlo : proportion des r\u00e9plications, observation comprise, dont la statistique regroup\u00e9e est au moins",
                "aussi grande que celle observ\u00e9e ; sous l'hypoth\u00e8se test\u00e9e, exposition tenue pour fixe, p est inf\u00e9rieure ou",
                "\u00e9gale \u00e0 un seuil \u03b1 dans une proportion \u03b1 des cas au plus. Sous le mod\u00e8le de survie, un d\u00e9c\u00e8s interrompt",
                "l'exposition : cette proportion n'est qu'approch\u00e9e, et le regroupement la ram\u00e8ne pr\u00e8s de \u03b1 (constat de",
                "simulation). Plus petite valeur possible : 1/(B + 1), B \u00e9tant le nombre de r\u00e9plications. Le test r\u00e9agit aussi",
                "au niveau g\u00e9n\u00e9ral : si le rapport global s'\u00e9loigne nettement de 1, une petite valeur de p ne dit rien de plus",
                "que lui"),
      exclues = c("un agr\u00e9gat pour ses \u00e9v\u00e9nements. Un d\u00e9c\u00e8s",
                  paste("un agr\u00e9gat pour ses \u00e9v\u00e9nements, sauf si leur nombre est illisible ou hors de la plage des entiers :",
                        "la ligne est alors d'issue inconnue. Un d\u00e9c\u00e8s"))))
})
# Relation de la validation de chaque plan ; `aucune` : sous pondération (R33), aucun
# texte existant ne change.
RELATIONS_667 <- c(R8 = "independante", R9 = "independante", R10 = "smr", R28 = "ajustee", R29 = "ajustee", R33 = "aucune",
                   stats::setNames(rep("ajustee", 11L), paste0("R", c(15:21, 25, 26, 35, 36))))
transition_667 <- function(id) {
  ref <- lire_reference(file.path(DOSSIER_REFERENCES, paste0(id, ".tsv")))$valeurs
  arret <- function(quoi) stop(sprintf("transition_667(%s) : forme de la r\u00e9f\u00e9rence inattendue (%s)", id, quoi))
  suivi <- id %in% c("R37", "R38")
  etape <- if (suivi) "suivi/" else "etapes/validation/"
  t_ <- paste0(etape, if (suivi) "resultat/tests/" else "resultat/statistiques/")
  entier <- function(ch, v) list(chemin = ch, nature = if (is.character(v)) "valeur de chaîne" else "valeur", valeurs = v)
  colonnes <- c("statistique", "grandeur", "valeur", if (suivi) "erreur_monte_carlo", "etat", "statut")
  s <- as.data.frame(lapply(stats::setNames(colonnes, colonnes), function(c_) ref[[paste0(t_, c_)]]), stringsAsFactors = FALSE)
  rang <- function(st, g) {
    k <- which(s$statistique == st & s$grandeur == g)
    if (length(k) != 1L) arret(paste(st, g, sep = "/"))
    k
  }
  # Remplacement d'un passage du statut, présent une fois ; ajout en fin.
  remplacer <- function(st, g, de_vers) {
    k <- rang(st, g)
    if (lengths(regmatches(s$statut[k], gregexpr(de_vers[1L], s$statut[k], fixed = TRUE))) != 1L) arret(paste(st, g, "statut"))
    s$statut[k] <<- sub(de_vers[1L], de_vers[2L], s$statut[k], fixed = TRUE)
  }
  ajouter <- function(st, g, suite) { k <- rang(st, g); s$statut[k] <<- paste0(s$statut[k], suite) }
  ligne <- function(st, g, valeur, statut, etat = "produite")
    data.frame(c(list(statistique = st, grandeur = g, valeur = valeur), if (suivi) list(erreur_monte_carlo = NA_real_),
                 list(etat = etat, statut = statut)), stringsAsFactors = FALSE)
  inserer <- function(avant, l) s <<- rbind(s[seq_len(avant - 1L), ], l, s[avant:nrow(s), ])
  v <- VALEURS_667[[id]]
  if (nrow(s) != (if (suivi) 13L else 62L)) arret("nombre de lignes")
  if (suivi) {
    x <- TEXTES_667$suivi
    k <- rang("khi2_pearson", "p_monte_carlo")
    s$valeur[k] <- v$p_x2; s$erreur_monte_carlo[k] <- v$e_x2; s$statut[k] <- x$p
    s <- s[-c(rang("khi2_pearson", "statistique"), rang("khi2_pearson", "esperance_h0")), ]
    inserer(rang("khi2_pearson", "p_monte_carlo"), rbind(ligne("khi2_pearson", "groupes", v$groupes, x$groupes),
                                                         ligne("khi2_pearson", "statistique_regroupee", v$x2, x$x2),
                                                         ligne("khi2_pearson", "esperance_regroupee_h0", v$esperance, x$esperance)))
  } else {
    relation <- RELATIONS_667[[id]]
    k <- rang("khi2_pearson", "p_monte_carlo")
    if (relation %in% c("independante", "smr")) {
      x <- TEXTES_667[[relation]]
      for (st in c("khi2_pearson", "deviance")) remplacer(st, "p_asymptotique", TEXTES_667$p_asymptotique)
      s[k, c("valeur", "statut")] <- list(v$p_x2, x$p)
      s$valeur[rang("khi2_pearson", "erreur_monte_carlo")] <- v$e_x2
      s[rang("deviance", "p_monte_carlo"), c("valeur", "statut")] <- list(v$p_g2, x$p)
      s$valeur[rang("deviance", "erreur_monte_carlo")] <- v$e_g2
      # Limite avant la mention d'indépendance sous independante, en fin de statut sous smr.
      mention <- " ; unit\u00e9s d'observation ind\u00e9pendantes"
      for (st in c("signes", "wilcoxon"))
        if (relation == "independante") remplacer(st, "p_monte_carlo", c(mention, paste0(TEXTES_667[[st]], mention)))
        else ajouter(st, "p_monte_carlo", TEXTES_667[[st]])
      nouvelles <- list(c("khi2_pearson", "groupes"), c("khi2_pearson", "statistique_regroupee"),
                        c("khi2_pearson", "esperance_regroupee_h0"), c("deviance", "statistique_regroupee"))
      l <- Map(function(n, valeur, statut) ligne(n[1L], n[2L], valeur, statut), nouvelles, v[c("groupes", "x2", "esperance", "g2")],
               c(list(TEXTES_667$groupes), x[c("x2", "esperance", "g2")]))
    } else {
      if (relation == "ajustee") {
        ajouter("khi2_pearson", "p_asymptotique", TEXTES_667$x2_ajustee)
        ajouter("deviance", "p_asymptotique", TEXTES_667$g2_ajustee)
      }
      if (!is.na(s$valeur[k])) arret("p de Monte-Carlo de X2")
      l <- lapply(list(c("khi2_pearson", "groupes"), c("khi2_pearson", "statistique_regroupee"),
                       c("khi2_pearson", "esperance_regroupee_h0"), c("deviance", "statistique_regroupee")),
                  function(n) ligne(n[1L], n[2L], NA_real_, s$statut[k], s$etat[k]))
    }
    if (relation != "aucune") remplacer("khi2_pearson", "statistique", TEXTES_667$x2_cellules)
    inserer(k, do.call(rbind, l[1:3]))
    inserer(rang("deviance", "p_monte_carlo"), l[[4L]])
    if (id %in% names(PLANS_650)) s <- appliquer_650(id, s)
  }
  noms <- ref[[paste0(etape, "parametres/@noms")]]
  apres <- match(if (suivi) "replications" else "n_max_runs_exact", noms)
  if (is.na(apres)) arret("parametres/@noms")
  list(issue = "#667", plans = id, changements = c(
    list(entier(paste0(etape, "parametres/@noms"), append(noms, "seuil_attendus_regroupement", apres)),
         list(chemin = paste0(etape, "parametres/seuil_attendus_regroupement"), nature = "ajout", type = "double", longueur = 1L),
         entier(paste0(t_, "@lignes"), nrow(s))),
    lapply(colonnes, function(c_) entier(paste0(t_, c_), s[[c_]])),
    if (suivi) {
      k <- match("lignes_exclues", ref[["suivi/parametres/statuts/grandeur"]])
      st <- ref[["suivi/parametres/statuts/statut"]][k]
      if (is.na(k) || !grepl(TEXTES_667$suivi$exclues[1L], st, fixed = TRUE)) arret("lignes_exclues")
      list(list(chemin = "suivi/parametres/statuts/statut", nature = "valeur de chaîne", positions = k,
                valeurs = sub(TEXTES_667$suivi$exclues[1L], TEXTES_667$suivi$exclues[2L], st, fixed = TRUE)))
    }))
}
# Transition #650 (B79, étape (2) ; M1334 à M1336 ; ADR 0009, annotation du 01/01/2027,
# (c) ; ADR 0015 et 0017, annotations du même jour) : après ajustement (relation lissee,
# et positionnee après brass ou glm_reference), aucune p des signes ni de Wilcoxon,
# signes/esperance_positifs_h0 produite, suites jugées sur les attendus de chaque
# cellule. Treize références : R15 à R21, R25, R26, R28, R29, R35 et R36. Aucune table
# finale. #667 et #650 changent les mêmes colonnes de statistiques, déclarées entières :
# appliquer_650() pose les valeurs finales dans transition_667(), et transition_650()
# déclare à l'identique ses colonnes valeur, etat et statut ; hypothese_nulle n'est
# déclarée que par #650. Valeurs : littéraux %.17g relevés sur l'installation mesurée
# (VALEURS_650 ; même table lissée, mêmes cellules, donc mêmes valeurs, pour R15, R18 à
# R21, R25, R26, R35 et R36) ; textes de la spécification du 01/01/2027 (§ 9.4 et 16.3).
# Close avec #667 par la régénération unique (R) de B79.
VALEURS_650 <- list(
  R15 = c(66.827963528838112, 72.297755353104861, 35.062554265588503, -0.72580493126164114, 0.23397918172511528, 0.26074612786344026),
  R16 = c(65.685887800030059, 71.318374980498078, 34.409877851699633, -0.90664524714923789, 0.18229721309188038, 0.20565602266196076),
  R17 = c(65.189031009671993, 71.072072431658071, 34.441603204150908, -0.86425871457348202, 0.19372289220291744, 0.21801442163637189),
  R28 = c(67.053043240025758, 70.787716502903834, 32.911453346443253, -1.5318015598765611, 0.062785705516737012, 0.07455426679714898),
  R29 = c(66.240740315764384, 71.650552514627606, 34.460599077997671, 0.059527892611692189, 0.52373417511376796, 0.55734897087394164))
PLANS_650 <- c(R15 = "R15", R16 = "R16", R17 = "R17", R28 = "R28", R29 = "R29",
               stats::setNames(rep("R15", 8L), paste0("R", c(18:21, 25, 26, 35, 36))))
# Textes échappés (\u), comme TEXTES_667.
TEXTES_650 <- local({
  ajustee <- "la table \u00e9tant ajust\u00e9e sur ces observations"
  list(
    esperance = paste("descriptif : somme sur C+ de P(X_c - A_c > 1e-10 A_c), X_c de loi de Poisson de moyenne A_c, attendus",
                      "tenus pour connus ; \u00e0 comparer \u00e0 positifs ; tr\u00e8s inf\u00e9rieure \u00e0 la moiti\u00e9 des cellules quand",
                      "beaucoup d'attendus sont faibles"),
    signes = paste("non produite : la table est ajust\u00e9e sur ces observations ; la loi \u00ab une chance sur deux \u00bb rejette une",
                   "table juste quand des attendus sont tr\u00e8s faibles, et la loi calcul\u00e9e sur les attendus ne rejette presque",
                   "jamais, que la table soit juste ou non (constats de simulation du projet) ; lire positifs et",
                   "esperance_positifs_h0, et le test des suites ; \u00e9tat"),
    moments = paste0("moments de la loi de runs/p_exacte, somme sur les s\u00e9quences : r\u00e9sultat exact pour des attendus connus ",
                     "d'avance, approximation ici, ", ajustee),
    asymptotique = paste0("asymptotique pour des attendus connus d'avance : (R - esperance) / sqrt(variance), loi normale centr\u00e9e ",
                          "r\u00e9duite, queue inf\u00e9rieure ; approximation ici, ", ajustee, " ; \u00e9tat variance_nulle (NA) quand R est ",
                          "certain"),
    exacte = paste0("P(R <= r), conditionnellement \u00e0 (n+, n-) par s\u00e9quence, signes ind\u00e9pendants de probabilit\u00e9 P(X_c > A_c), ",
                    "X_c de loi de Poisson de moyenne A_c : loi exacte pour des attendus connus d'avance (r\u00e9currence sur les ",
                    "cellules, convolution par s\u00e9quence, arithm\u00e9tique flottante) ; elle redonne la loi des ordres ",
                    "\u00e9quiprobables quand ces probabilit\u00e9s sont \u00e9gales ; approximation ici, ", ajustee, " : niveau non \u00e9tabli, ",
                    "inf\u00e9rieur \u00e0 alpha dans les constats de simulation du projet ; peu puissante, et presque sans puissance ",
                    "quand l'ajustement est souple ; produite si la somme des n est au plus N_MAX_RUNS_EXACT"),
    # État qui l'emporte sous un ddl insuffisant, par relation : suites, puis signes et Wilcoxon.
    insuffisant = c(non_etabli_sous_lissage = " ; si n - somme des leviers retenus < 1 : non produit (\u00e9tat contraint_par_lissage)",
                    non_etabli_sous_positionnement = " ; si n - p S = 0 : non produit (\u00e9tat contraint_par_positionnement)"),
    contraint = c(non_etabli_sous_lissage = " ; si n - somme des leviers retenus < 1 : \u00e9tat contraint_par_lissage",
                  non_etabli_sous_positionnement = " ; si n - p S = 0 : \u00e9tat contraint_par_positionnement"),
    wilcoxon = paste("non produite : la table est ajust\u00e9e sur ces observations ; l'hypoth\u00e8se de diff\u00e9rences sym\u00e9triques rejette",
                     "une table juste quand des attendus sont tr\u00e8s faibles, et le test ne rejette presque jamais sinon (constats",
                     "de simulation du projet) ; \u00e9tat"),
    # Hypothèse nulle : passage remplacé, par relation.
    h0_lissage = c(paste("et les p des signes, des suites et de Wilcoxon sous leurs hypoth\u00e8ses propres, au statut d'approximation non",
                         "\u00e9tablie ; aucune de ces p n'est produite si"),
                   paste("et les p des suites, attendus tenus pour connus d'avance, au statut d'approximation non \u00e9tablie ; aucune p",
                         "des signes ni de Wilcoxon ; aucune p n'est produite si")),
    h0_positionnement = c("signes, suites, Wilcoxon : sous leurs hypoth\u00e8ses propres, niveau non \u00e9tabli ;",
                          paste("suites : attendus tenus pour connus d'avance, niveau non \u00e9tabli ; signes et Wilcoxon : aucune p ;")))
})
# Relation du plan, d'après l'état qu'elle donne aux grandeurs non produites.
etat_650 <- function(id) if (id %in% c("R28", "R29")) "non_etabli_sous_positionnement" else "non_etabli_sous_lissage"
# Valeurs finales de #650 dans `s`, lignes de statistiques de transition_667().
appliquer_650 <- function(id, s) {
  etat <- etat_650(id); x <- TEXTES_650
  poser <- function(st, g, valeur, statut, etat = "produite") {
    k <- which(s$statistique == st & s$grandeur == g)
    if (length(k) != 1L) stop(sprintf("appliquer_650(%s) : ligne %s/%s inattendue", id, st, g))
    s[k, c("valeur", "etat", "statut")] <<- list(valeur, etat, statut)
  }
  v <- VALEURS_650[[PLANS_650[[id]]]]
  poser("signes", "esperance_positifs_h0", v[1L], x$esperance)
  for (g in c("statistique", "p_asymptotique", "p_exacte")) poser("signes", g, NA_real_, paste0(x$signes, " ", etat, x$contraint[[etat]]), etat)
  runs <- c("esperance", "variance", "statistique", "p_asymptotique", "p_exacte")
  textes <- x[c("moments", "moments", "asymptotique", "asymptotique", "exacte")]
  for (k in seq_along(runs)) poser("runs", runs[k], v[k + 1L], paste0(textes[[k]], x$insuffisant[[etat]]))
  for (g in c("variance", "statistique", "p_asymptotique", "p_exacte"))
    poser("wilcoxon", g, NA_real_, paste0(x$wilcoxon, " ", etat, x$contraint[[etat]]), etat)
  s
}
transition_650 <- function(id) {
  chemins <- paste0("etapes/validation/resultat/statistiques/", c("valeur", "etat", "statut"))
  communs <- Filter(function(ch) ch$chemin %in% chemins, transition_667(id)$changements)
  h0 <- "etapes/validation/parametres/hypothese_nulle"
  avant <- lire_reference(file.path(DOSSIER_REFERENCES, paste0(id, ".tsv")))$valeurs[[h0]]
  passage <- TEXTES_650[[if (etat_650(id) == "non_etabli_sous_lissage") "h0_lissage" else "h0_positionnement"]]
  if (length(communs) != 3L || lengths(regmatches(avant, gregexpr(passage[1L], avant, fixed = TRUE))) != 1L)
    stop(sprintf("transition_650(%s) : forme de la r\u00e9f\u00e9rence inattendue", id))
  list(issue = "#650", plans = id, changements = c(communs, list(
    list(chemin = h0, nature = "valeur de chaîne", valeurs = sub(passage[1L], passage[2L], avant, fixed = TRUE)))))
}
TRANSITIONS_EN_COURS <- c(lapply(c(names(RELATIONS_667), "R37", "R38"), transition_667), lapply(names(PLANS_650), transition_650))
# Transition #218 de la correction de theta_80 (B30, constat C1 de la revue
# finale, c35eb9d) close par la seconde régénération (R′) de R1 à R17
# (exécution 44698750703, sur c35eb9d) : transition_218c(), apres_218c() et
# les constantes *_218C retirées.
# Transitions #340 (motif de precision_insuffisante) et #331 (sens de l'erreur
# de la branche +) de B32, sur les deux statuts ecart_minimal de R11 et R12,
# closes par la régénération (R) de B32 (exécution 44894726135, sur 0a29756) :
# transition_340(), transition_331(), apres_340(), apres_331(),
# statuts_apres_b32(), substituer_b32() et les constantes *_340, *_331 et
# CHEMIN_STATUTS_B32 retirées.
# Transitions #334 (V réduite sans soustraction : statuts de statistique,
# p_exacte et z) et #333 (cause « part arrondie à 0 » des deux statuts
# ecart_minimal) de B33, sur R11 et R12, closes par la régénération (R) de
# B33 (exécution 45021813451, sur 5aa23d7) : transition_334(),
# transition_333(), apres_334() et les constantes SUBST_334, SUBST_333 et
# CHEMIN_STATUTS_334 retirées.
# Transitions #330 (conséquence de la mention d'indépendance adaptée à la
# nature de la grandeur : statuts de validation/resultat/statistiques de R8,
# R9 et R10, et de statuts_sous_groupes/bornes_exactes de R10) et #329
# (mention d'indépendance en fin de statut des deux bornes de crédibilité de
# wh_poisson, R16 et R17) de B35, closes par la régénération (R) de B35
# (exécution 45258747737, sur cac4b84) : transition_330(), apres_330(),
# transition_329() et les constantes M_330, CONSEQUENCES_330,
# NATURES_STATISTIQUES_330 et GRANDEURS_329 retirées.
# Transitions #359 (mention d'indépendance qualifiée, résultat asymptotique, et
# source unique mention_independance() : textes de statut de R1 à R17, 278
# chaînes) et #361 (mention d'unité de l'hypothèse nulle de la validation,
# R8, R9 et R10) closes par la régénération (R) de B37 (exécution
# 45496372907, sur 8bc0117) : transition_359(), apres_359(), transition_361(),
# apres_361() et les constantes P_359, B_359, R_359, D_359, TESTS_359,
# SUBST_359, CHEMINS_359, SUBST_361 et CHEMIN_361 retirées.
# Transitions #360 (état non calculable attendus_hors_plage du comparateur 2 de
# importance_exclusions, R8, R9 et R10), #359 (conséquence de la mention
# d'indépendance des deux bornes de crédibilité de wh_poisson, nature
# credibilite, R16 et R17) et #361 (fin de l'avertissement unite_agregat alignée
# sur la qualification de la mention d'indépendance, R13 et R17) de la revue
# finale de B37 closes par la régénération (R′) de B37 (exécution 45591042044,
# sur 2158990) : transition_360b(), transition_359b(), transition_361b() et les
# constantes SUBST_360B, SUBST_359B, GRANDEURS_359B, SUBST_361B et CHEMINS_361B
# retirées.

# Transition #359 (nature contraste_segments de la mention d'indépendance de
# segments/z de l'homogénéité, R11 et R12 ; validation de la documentation de
# B37, étape (9), décision du mainteneur du 25/11/2026) close par la
# régénération (R″) de B37 (exécution 45607820898, sur 8094e39) :
# transition_359c() et la constante SUBST_359C retirées.

# Transition #374 (mention d'indépendance de l'homogénéité : nature
# tests_segments, ecart_minimal réécrite, contraste_segments harmonisée ;
# R11 et R12 ; B42, étape (3), voie (A) de M604) close par la régénération
# de B42 (exécution 46199939965, sur 8808a26) : transition_374() et la
# constante SUBST_374 retirées.

# Transition #374, Q2 (contraste_segments réécrite sur le modèle de
# tests_segments, R11 et R12 ; B42, décision du mainteneur du 29/11/2026)
# close par la régénération de B42 (exécution 46250026655, sur 915071a) :
# transition_374q2() et la constante SUBST_374Q2 retirées.

# Transitions #389 (refus lissage_maximum_non_representable dans l'hypothèse
# du lissage de wh_poisson, R16 et R17), #386 (colonne
# table_lissee/ponderee, statuts de segments/dimension_non_penalisee et du
# ddl de la validation lissee, R15 à R17) et #388 (constat de mesure du
# statut de segments/parametre_lissage, R16) de B43 closes par la
# régénération unique (R) de B43 (exécution 46318342653, sur ad80134) :
# transition_389(), transition_386(), substituer_386(), transition_388(),
# l'assertion « ponderee toute vraie » et les constantes *_389, *_386 et
# *_388 retirées.

# Transition #432 (sensibilité de l'étape fermeture : paramètres, restitutions
# sensibilite_variantes et sensibilite, décomptes des diagnostics, six lignes
# de statut ; R18 ; B46, étape (4)) close par la régénération (R2) de B46
# (exécution 46939815716, sur caebf60) : transition_432() et les constantes
# *_432 retirées.

# Transitions #440 (appellations d'auteur retirées de la fermeture,
# intervalle_poisson_exact_fermeture() ; R18 à R20) et #443 (textes restitués
# de la fermeture : statut et réserve de l'intervalle, formes et références
# de Kannisto et de Denuit-Goderniaux ; R18 à R20) de B47 closes par la
# régénération unique (R) de B47 (exécution 47143128291, sur 1f81585) :
# transition_440(), transition_443(), remplacer_440_443(), chaine_440_443()
# et les constantes *_440 et *_443 retirées.

# Transitions #403 (cause de la mention d'indépendance des unités selon le
# porteur de l'état de départ : hypothese_nulle et six statuts de
# l'homogénéité sous rachat, R12) et #452 (réserve des intervalles de
# Kannisto K2 alignée sur MENTION_INTERVALLE_FERMETURE, deux statuts de la
# fermeture, R19) de B48 closes par la régénération unique (R) de B48
# (exécution 47351747147, sur 5c6ad1c) : transition_403(), transition_452()
# et les constantes SUBST_403, M_452 et SUBST_452 retirées.

# Transition #428 (texte de statut de table_lissee/levier sous le lissage
# quadratique, position 2 de etapes/lissage/parametres/statuts/statut, R15,
# R18, R19 et R20) de B49 close par la régénération unique (R) de B49
# (exécution 47447552132, sur e77bc22) : transition_428() et la constante
# SUBST_428 retirées.

# Transitions #462 (sous des segments différents, parenthèse des natures
# tests_segments, contraste_segments et ecart_minimal de la mention
# d'indépendance nommant les deux sens d'erreur ; R11 et R12 ; B51, étape (2),
# option (a), M748) et #460 (sous une transition du contrat, textes de statut
# de l'homogénéité de R12 nommant les événements de la transition au lieu des
# décès ; B51, étape (3), M749) closes par la régénération unique (R) de B51
# (M750 ; exécution 47657614345) : transition_462(), substituer_462(),
# transition_460(), substituer_460() et les constantes SUBST_462 et SUBST_460
# retirées.

NATURES_TRANSITION <- c("type", "valeur", "valeur de chaîne", "ajout", "retrait")
CHAMPS_CHANGEMENT <- list(type = c("de", "vers"), valeur = c("valeurs", "positions"),
                          "valeur de chaîne" = c("valeurs", "positions"),
                          ajout = c("type", "longueur"), retrait = c("type", "longueur"))
CHAMPS_EXIGES <- list(type = c("de", "vers"), valeur = "valeurs", "valeur de chaîne" = "valeurs",
                      ajout = c("type", "longueur"), retrait = c("type", "longueur"))

# Problèmes de forme d'une liste de transitions (character(0) si elle est
# bien formée).
valider_transitions <- function(transitions, plans = names(tous_plans_reference())) {
  if (!is.list(transitions)) return("la liste des transitions n'est pas une liste")
  p <- character(0)
  # Élément non liste (ex. list("#35")) : issue NA ici, problème nommé par la
  # boucle (jamais t$issue sur un vecteur atomique, erreur R brute).
  issues <- vapply(transitions, function(t)
    if (is.list(t) && is.character(t[["issue"]]) && length(t[["issue"]]) == 1L) t[["issue"]] else NA_character_, "")
  for (k in seq_along(transitions)) {
    t <- transitions[[k]]; e <- sprintf("transition %d : ", k)
    if (!is.list(t) || !identical(sort(names(t)), c("changements", "issue", "plans"))) {
      p <- c(p, paste0(e, "champs issue, plans et changements exigés, et eux seuls")); next
    }
    if (is.na(issues[k]) || !grepl(MOTIF_ISSUE, issues[k])) p <- c(p, paste0(e, "issue de la forme \"#N\" exigée"))
    else {
      # Une issue peut porter plusieurs transitions, à plans deux à deux
      # disjoints (ADR 0009, quatrième annotation du 19/10/2026, (b)) ; un plan
      # commun à deux transitions d'une même issue est refusé.
      autres <- setdiff(which(issues == issues[k]), k)
      communs <- unique(unlist(lapply(transitions[autres], function(u) if (is.list(u)) intersect(u$plans, t$plans))))
      if (length(communs))
        p <- c(p, paste0(e, "issue ", issues[k], " : deux transitions de cette issue sur le(s) même(s) plan(s) ",
                         paste(communs, collapse = ", ")))
    }
    if (!is.character(t$plans) || !length(t$plans) || anyNA(t$plans) || !all(t$plans %in% plans))
      p <- c(p, paste0(e, "plans : identifiants de plans de référence exigés"))
    if (!is.list(t$changements) || !length(t$changements)) {
      p <- c(p, paste0(e, "au moins un changement exigé")); next
    }
    for (j in seq_along(t$changements)) {
      ch <- t$changements[[j]]; e2 <- sprintf("%schangement %d : ", e, j)
      if (!is.list(ch) || !is.character(ch$chemin) || length(ch$chemin) != 1L || is.na(ch$chemin) || !nzchar(ch$chemin) ||
          !is.character(ch$nature) || length(ch$nature) != 1L || !ch$nature %in% NATURES_TRANSITION) {
        p <- c(p, paste0(e2, "chemin et nature (parmi ", paste(NATURES_TRANSITION, collapse = ", "), ") exigés")); next
      }
      inconnus <- setdiff(names(ch), c("chemin", "nature", CHAMPS_CHANGEMENT[[ch$nature]]))
      if (length(inconnus)) p <- c(p, paste0(e2, "champ(s) hors de la nature « ", ch$nature, " » : ", paste(inconnus, collapse = ", ")))
      absents <- setdiff(CHAMPS_EXIGES[[ch$nature]], names(ch))
      if (length(absents)) { p <- c(p, paste0(e2, "champ(s) exigé(s) par la nature « ", ch$nature, " » : ", paste(absents, collapse = ", "))); next }
      if (identical(ch$chemin, CHEMIN_EMPREINTE_DONNEES) && !(ch$nature == "valeur de chaîne" && is.null(ch$positions)))
        p <- c(p, paste0(e2, CHEMIN_EMPREINTE_DONNEES, " : seule la nature « valeur de chaîne » sans positions est admise (garde 3.2)"))
      if (ch$nature == "type" && !(is.character(ch$de) && is.character(ch$vers) && length(ch$de) == 1L && length(ch$vers) == 1L &&
                                   paste(ch$de, ch$vers) %in% c("double integer", "integer double", "logical character")))
        p <- c(p, paste0(e2, "type : de et vers parmi double -> integer, integer -> double ou logical -> character"))
      if (ch$nature %in% c("ajout", "retrait")) {
        if (!(is.character(ch$type) && length(ch$type) == 1L && ch$type %in% TYPES_REFERENCE))
          p <- c(p, paste0(e2, "type : un type du format des références exigé"))
        if (!(is.numeric(ch$longueur) && length(ch$longueur) == 1L && !is.na(ch$longueur) && ch$longueur >= 0 && ch$longueur == floor(ch$longueur)))
          p <- c(p, paste0(e2, "longueur : entier >= 0 exigé"))
      }
      if (ch$nature %in% c("valeur", "valeur de chaîne")) {
        ok_v <- if (ch$nature == "valeur") (is.numeric(ch$valeurs) || is.logical(ch$valeurs)) && !is.object(ch$valeurs)
                else is.character(ch$valeurs)
        if (!ok_v || !length(ch$valeurs)) p <- c(p, paste0(e2, "valeurs ", if (ch$nature == "valeur") "numériques ou logiques" else "de type character", " non vides exigées"))
        else if (!is.null(ch$positions) && !(is.numeric(ch$positions) && length(ch$positions) == length(ch$valeurs) &&
                                              !anyNA(ch$positions) && all(ch$positions >= 1 & ch$positions == floor(ch$positions)) &&
                                              !anyDuplicated(ch$positions)))
          p <- c(p, paste0(e2, "positions : entiers distincts >= 1, en nombre égal à celui des valeurs"))
      }
    }
  }
  p
}

# Changements (union) et issues des transitions qui portent sur le plan `id`.
changements_du_plan <- function(id, transitions) {
  t <- Filter(function(t) id %in% t$plans, transitions)
  list(issues = vapply(t, function(x) x$issue, ""), changements = unlist(lapply(t, `[[`, "changements"), recursive = FALSE))
}
plans_en_transition <- function(transitions) unique(unlist(lapply(transitions, `[[`, "plans")))

decrire_changement <- function(ch) switch(ch$nature,
  type = sprintf("type de %s (%s -> %s)", ch$chemin, ch$de, ch$vers),
  sprintf("%s de %s", ch$nature, ch$chemin))

NON_OBSERVE <- "changement déclaré non observé (référence déjà régénérée ? retirer la transition)"

# Aligne `ref` (référence lue) sur les changements déclarés et rend la
# référence alignée. Les déclarations identiques s'appliquent une fois ; les
# déclarations contradictoires sont une erreur (voir TRANSITIONS_EN_COURS). Un
# changement déclaré doit être observé sur `ref` avant alignement (type de la
# référence égal à `de` ; valeurs différentes de celles de la référence, à
# chaque position déclarée ou sur le vecteur entier ; ajout absent de la
# référence ; retrait présent dans la référence), sinon erreur NON_OBSERVE.
# Ordre d'application : type, valeurs, valeurs de chaîne, ajouts, retraits ;
# l'observation des valeurs se juge sur la référence après conversion de type.
# Les autres erreurs (stop) disent pourquoi le changement n'est pas celui qu'on
# observe : chemin absent, type ou longueur inattendus, conversion avec perte,
# positions hors du vecteur, ajout absent de l'objet, retrait encore présent.
aligner_reference <- function(ref, g, changements) {
  changements <- lapply(changements, function(ch) {
    ch <- ch[sort(names(ch), method = "radix")]
    if (!is.null(ch$positions)) ch$positions <- as.integer(ch$positions)
    ch
  })
  changements <- changements[!duplicated(changements)]
  for (c_ in unique(vapply(changements, `[[`, "", "chemin"))) {
    cs <- Filter(function(x) x$chemin == c_, changements)
    if (length(cs) < 2L) next
    natures <- vapply(cs, `[[`, "", "nature")
    valeurs_ <- natures %in% c("valeur", "valeur de chaîne")
    if (sum(natures == "type") > 1L) stop(sprintf("%s : deux conversions de type différentes", c_))
    if (any(natures %in% c("ajout", "retrait"))) stop(sprintf("%s : ajout ou retrait combiné à une autre déclaration sur le même chemin", c_))
    if (sum(valeurs_) > 1L && any(vapply(cs[valeurs_], function(x) is.null(x$positions), NA)))
      stop(sprintf("%s : vecteur entier et autre déclaration de valeurs sur le même chemin", c_))
  }
  rang <- match(vapply(changements, `[[`, "", "nature"), NATURES_TRANSITION)
  ordonnes <- changements[order(rang)]
  ref_t <- NULL  # référence après conversion de type : base d'observation des valeurs
  fixees <- list()  # par chemin : positions et valeurs déjà imposées (conflit)
  for (ch in ordonnes) {
    if (is.null(ref_t) && !ch$nature %in% "type") ref_t <- ref
    c_ <- ch$chemin
    if (ch$nature %in% c("type", "valeur", "valeur de chaîne", "retrait") && !c_ %in% names(ref$types))
      stop(sprintf("%s : absent de la référence%s", c_, if (ch$nature == "retrait") paste0(" ; ", NON_OBSERVE) else ""))
    if (ch$nature == "type") {
      t <- ref$types[[c_]]
      if (identical(t, ch$vers)) stop(sprintf("%s : type déjà %s ; %s", c_, t, NON_OBSERVE))
      if (!identical(t, ch$de)) stop(sprintf("%s : type %s de la référence, %s déclaré", c_, t, ch$de))
      v <- ref$valeurs[[c_]]
      if (identical(ch$de, "logical")) {
        # logical -> character : seul le vecteur vide est sans valeur à convertir.
        if (length(v)) stop(sprintf("%s : conversion logical -> character d'un vecteur non vide refusée (%d valeur(s))", c_, length(v)))
        w <- character(0)
      } else {
        w <- if (ch$vers == "integer") suppressWarnings(as.integer(v)) else as.double(v)
        if (!identical(if (ch$de == "double") as.double(w) else as.integer(w), v))
          stop(sprintf("%s : conversion %s -> %s avec perte", c_, ch$de, ch$vers))
      }
      ref$types[[c_]] <- ch$vers; ref$valeurs[[c_]] <- w
    } else if (ch$nature %in% c("valeur", "valeur de chaîne")) {
      t <- ref$types[[c_]]; v0 <- ref_t$valeurs[[c_]]
      if (!t %in% (if (ch$nature == "valeur") c("double", "integer", "logical") else "character"))
        stop(sprintf("%s : type %s de la référence incompatible avec la nature « %s »", c_, t, ch$nature))
      # Valeurs logiques sur une référence logical seulement, et réciproquement
      # (#540) : aucune conversion entre logique et numérique.
      if (ch$nature == "valeur" && !identical(t == "logical", is.logical(ch$valeurs)))
        stop(sprintf("%s : valeurs %s déclarées pour une référence %s", c_, if (is.logical(ch$valeurs)) "logiques" else "numériques", t))
      nouveau <- switch(t, double = as.double(ch$valeurs), integer = as.integer(ch$valeurs), ch$valeurs)
      if (t == "integer" && !identical(as.double(nouveau), as.double(ch$valeurs))) stop(sprintf("%s : valeurs non entières pour un chemin integer", c_))
      if (is.null(ch$positions)) {
        if (length(nouveau) == length(v0) && all(identiques_elements(v0, nouveau))) stop(sprintf("%s : %s", c_, NON_OBSERVE))
        ref$valeurs[[c_]] <- nouveau
      } else {
        pos <- ch$positions
        if (length(pos) != length(nouveau) || any(pos > length(v0)))
          stop(sprintf("%s : %d valeur(s) déclarée(s) à des positions d'un vecteur de %d élément(s) de la référence", c_, length(nouveau), length(v0)))
        if (any(identiques_elements(v0[pos], nouveau))) stop(sprintf("%s : %s", c_, NON_OBSERVE))
        prec <- fixees[[c_]]
        if (!is.null(prec)) {
          commun <- intersect(pos, prec$pos)
          if (length(commun) && !identical(nouveau[match(commun, pos)], prec$val[match(commun, prec$pos)]))
            stop(sprintf("%s : deux transitions déclarent des valeurs différentes à la position %d", c_, commun[1L]))
        }
        fixees[[c_]] <- list(pos = c(prec$pos, pos), val = c(prec$val, nouveau))
        v <- ref$valeurs[[c_]]; v[pos] <- nouveau; ref$valeurs[[c_]] <- v
      }
    } else if (ch$nature == "ajout") {
      if (c_ %in% names(ref$types)) stop(sprintf("%s : %s", c_, NON_OBSERVE))
      if (!c_ %in% names(g$types)) stop(sprintf("%s : ajout déclaré d'un chemin absent de l'objet", c_))
      if (!identical(g$types[[c_]], ch$type)) stop(sprintf("%s : type %s de l'objet, %s déclaré", c_, g$types[[c_]], ch$type))
      if (length(g$valeurs[[c_]]) != ch$longueur)
        stop(sprintf("%s : longueur %d de l'objet, %d déclarée", c_, length(g$valeurs[[c_]]), as.integer(ch$longueur)))
      ref$types[[c_]] <- g$types[[c_]]; ref$valeurs[c_] <- list(g$valeurs[[c_]])
    } else {
      if (c_ %in% names(g$types)) stop(sprintf("%s : retrait déclaré d'un chemin encore présent dans l'objet", c_))
      if (!identical(ref$types[[c_]], ch$type)) stop(sprintf("%s : type %s de la référence, %s déclaré", c_, ref$types[[c_]], ch$type))
      if (length(ref$valeurs[[c_]]) != ch$longueur)
        stop(sprintf("%s : longueur %d de la référence, %d déclarée", c_, length(ref$valeurs[[c_]]), as.integer(ch$longueur)))
      garde <- names(ref$types) != c_
      ref$types <- ref$types[garde]; ref$valeurs <- ref$valeurs[garde]
    }
  }
  ref
}

# TRUE si `g` ne diffère de `ref` que par les changements déclarés, tous
# observés, sinon la raison (chaîne) : la référence alignée est comparée à `g`
# comme dans le test ordinaire, aux tolérances près.
# `constats` : chemins de constat du plan en régime de constat (ADR 0009,
# annotation du 26/11/2026, (f) 5), vide par défaut (strict).
seul_ecart <- function(ref, g, changements, constats = character(0)) {
  r <- tryCatch(aligner_reference(ref, g, changements), error = function(e) e)
  if (inherits(r, "error")) return(conditionMessage(r))
  if (comparer_references(r, g, constats = constats)$ok) TRUE
  else "écart autre que les changements déclarés (référence alignée, comparaison en échec)"
}

# Garde 3.2 (ADR 0009, troisième annotation du 19/10/2026, (f)) : prouve que
# l'entrée est inchangée quand l'empreinte des données change avec la
# représentation canonique. Le texte canonique de `donnees` (le package, une
# seule fois par couple donnees / roles) voit l'en-tête de sa première ligne
# (avant la première tabulation, égal à fiche/empreintes/representation de
# `g`) remplacé par celui de la référence ; son MD5 doit égaler
# fiche/empreintes/donnees de la référence. Réserve M2 de la même annotation :
# l'objet doit avoir été construit sur l'entrée passée, c'est-à-dire que le MD5
# du texte de `donnees` sous la représentation courante égale
# fiche/empreintes/donnees de `g` (le texte et ce MD5 sont dans le cache).
# Rend TRUE ou la raison.
CACHE_ENTREE <- new.env(parent = emptyenv())
entree_inchangee <- function(ref, g, donnees, roles) {
  chaine <- function(x) is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x)
  rep_r <- ref$valeurs[[CHEMIN_REPRESENTATION]]; rep_g <- g$valeurs[[CHEMIN_REPRESENTATION]]
  emp_r <- ref$valeurs[[CHEMIN_EMPREINTE_DONNEES]]; emp_g <- g$valeurs[[CHEMIN_EMPREINTE_DONNEES]]
  if (!chaine(rep_r) || !chaine(rep_g) || !chaine(emp_r) || !chaine(emp_g))
    return(sprintf("%s et %s exigés, chaînes non vides, dans la référence et l'objet", CHEMIN_REPRESENTATION, CHEMIN_EMPREINTE_DONNEES))
  if (identical(rep_r, rep_g))
    return(sprintf("représentation canonique identique des deux côtés (%s) : la différence d'empreinte ne vient pas d'une nouvelle définition, l'entrée est différente", rep_g))
  if (is.null(CACHE_ENTREE$octets) || !identical(CACHE_ENTREE$donnees, donnees) || !identical(CACHE_ENTREE$roles, roles)) {
    f <- tempfile("texte_canonique_")
    tablexp:::texte_canonique(donnees, roles, f)
    CACHE_ENTREE$octets <- readBin(f, "raw", file.info(f)$size)
    CACHE_ENTREE$md5 <- unname(tools::md5sum(f))
    CACHE_ENTREE$donnees <- donnees; CACHE_ENTREE$roles <- roles
    unlink(f)
  }
  o <- CACHE_ENTREE$octets
  tab <- which(o == as.raw(9L))[1L]
  if (is.na(tab) || !identical(o[seq_len(tab - 1L)], charToRaw(rep_g)))
    return(sprintf("en-tête du texte canonique différent de %s de l'objet (%s)", CHEMIN_REPRESENTATION, rep_g))
  if (!identical(CACHE_ENTREE$md5, emp_g))
    return(sprintf("objet non construit sur l'entrée passée : MD5 %s du texte canonique de l'entrée, %s dans l'objet (%s)",
                   CACHE_ENTREE$md5, emp_g, CHEMIN_EMPREINTE_DONNEES))
  f2 <- tempfile("texte_canonique_ref_"); on.exit(unlink(f2))
  writeBin(c(charToRaw(rep_r), o[-seq_len(tab - 1L)]), f2)
  m <- unname(tools::md5sum(f2))
  if (identical(m, emp_r)) TRUE
  else sprintf("empreinte %s sous l'en-tête « %s » au lieu de %s : l'entrée a changé", m, rep_r, emp_r)
}

# Contrôles d'un plan : listé dans `transitions` -> test « seul écart », garde
# 3.2 si les changements du plan touchent l'empreinte des données, et échec
# attendu de la comparaison stricte ; sinon test ordinaire. `ref` et `strict`
# (TRUE ou la raison de l'échec de la comparaison au fichier) ne sont évalués
# que si le plan les exige. `donnees` et `roles` : l'entrée de référence, pour
# la garde. `constats` : chemins de constat du plan, passés à seul_ecart() en
# régime de constat (vide : strict).
controler_plan <- function(id, nom, ref, g, strict, transitions, donnees = NULL, roles = NULL, constats = character(0)) {
  t <- changements_du_plan(id, transitions)
  if (!length(t$changements)) return(verifier(nom, strict))
  chemins <- vapply(t$changements, `[[`, "", "chemin")
  verifier(sprintf("%s : seul écart à tests/reference/%s.tsv : %s (%s)", id, id,
                   paste(vapply(t$changements, decrire_changement, ""), collapse = " ; "),
                   paste(unique(t$issues), collapse = ", ")),
           seul_ecart(ref, g, t$changements, constats))
  if (CHEMIN_EMPREINTE_DONNEES %in% chemins)
    verifier(sprintf("%s : garde 3.2 : entrée inchangée sous la représentation de la référence (%s)", id,
                     paste(unique(t$issues), collapse = ", ")),
             if (!CHEMIN_REPRESENTATION %in% chemins)
               sprintf("%s non déclaré dans les changements du plan : l'empreinte des données ne change pas sans nouvelle représentation", CHEMIN_REPRESENTATION)
             else entree_inchangee(ref, g, donnees, roles))
  echec_attendu(nom, t$issues[1L], strict)
}

# Doubles de la référence commitée qu'aucune clé ne classe, hors ceux que les
# transitions du plan admettent : chemin dont le type est converti depuis
# double, ou retiré avec le type déclaré double (ADR 0009, troisième
# annotation du 19/10/2026, (e)). Un chemin à valeurs nouvelles, ajouté, ou
# retiré avec un autre type n'en fait pas partie.
admet_reste <- function(ch) (ch$nature == "type" && ch$de == "double") || (ch$nature == "retrait" && ch$type == "double")
restes_hors_transitions <- function(restes, transitions) {
  for (plan_id in intersect(names(restes), plans_en_transition(transitions))) {
    ch <- changements_du_plan(plan_id, transitions)$changements
    restes[[plan_id]] <- setdiff(restes[[plan_id]], vapply(Filter(admet_reste, ch), `[[`, "", "chemin"))
  }
  restes
}
# Première issue dont une transition admet un reste (à défaut, la première).
issue_des_restes <- function(transitions) {
  t <- Filter(function(t) any(vapply(t$changements, admet_reste, NA)), transitions)
  (if (length(t)) t else transitions)[[1L]]$issue
}

# Oracle de l'empreinte du résultat (#71) : empreinte_resultat(), texte_objet()
# et ecrire_valeurs() du package, réévalués dans un environnement où les
# écrivains des entiers et des dates sont ceux d'avant #71 (R/rapport.R à
# 5a95f9c : octets_lignes(sprintf("%d", x)) et octets_lignes(txt[match(j,
# u)])). Les références ne comparent que le jeton de l'empreinte (ADR 0009,
# seconde annotation du 20/10/2026) : l'égalité à l'oracle en garde la valeur,
# sans valeur figée propre à une machine (ADR 0011, point 11.2). R1 à R12 ne
# portent aucun entier négatif (les dates s'écrivent en ISO, sans signe) : le
# signe des entiers est gardé par les tests unitaires des écrivains, non par
# cet oracle.
oracle_empreinte_resultat <- local({
  ns <- asNamespace("tablexp")
  e <- new.env(parent = ns)
  e$octets_entiers <- function(x) ns$octets_lignes(sprintf("%d", x))
  e$octets_lignes_indices <- function(textes, i) ns$octets_lignes(textes[i])
  for (f in c("ecrire_valeurs", "texte_objet", "empreinte_resultat")) {
    g <- get(f, envir = ns)
    environment(g) <- e
    assign(f, g, envir = e)
  }
  e$empreinte_resultat
})

# Rapport figé (#87, U24) : contrôles du document de R1 à R12 à 10^5 lignes
# (spécification d'actuary du 24/10/2026, U14, U18, U21, U22, repris de
# tests/unitaires/test_rapport.R) ; rend TRUE ou la liste des écarts.
controler_rapport_fige <- function(x, l, id) {
  html <- function(s) {
    for (r in list(c("&", "&amp;"), c("<", "&lt;"), c(">", "&gt;"), c("\"", "&quot;"))) s <- gsub(r[1L], r[2L], s, fixed = TRUE)
    s
  }
  section_de <- function(id) {
    d <- match(paste0("<section id=\"", id, "\">"), l)
    if (is.na(d)) character(0) else l[d:(d - 1L + match("</section>", l[d:length(l)]))]
  }
  S <- tablexp:::SECTIONS_RAPPORT
  e <- character(0)
  # U14 : sections et nav dans l'ordre de SECTIONS_RAPPORT.
  sec <- sub("^<section id=\"([a-z_]+)\">$", "\\1", grep("^<section id=", l, value = TRUE))
  nav <- sub("^<li><a href=\"#([a-z_]+)\">.*$", "\\1", grep("^<li><a href=\"#", l, value = TRUE))
  if (!identical(sec, S$section) || !identical(nav, S$section)) e <- c(e, "U14 : sections ou nav")
  # U18 : cellules décimales égales à l'écriture « texte » de l'écrivain
  # unique du moteur (ecrire_valeurs(), #104) : U18 vérifie que les cellules
  # passent par cet écrivain ; son exactitude (%.17g correctement arrondi)
  # relève des témoins T1 à T3 de la batterie unitaire et du contrôle
  # tests/controles/ecriture_doubles_texte.R. Aucune condition de plateforme.
  td <- unlist(regmatches(l, gregexpr("<td>[^<]*(<br>[^<]*)*</td>", l)))
  c_ <- unlist(strsplit(sub("^<td>(.*)</td>$", "\\1", td), "<br>", fixed = TRUE))
  d <- c_[grepl("^[-+]?([0-9]+[.]?[0-9]*|[.][0-9]+)([eE][-+]?[0-9]+)?$", c_)]
  ecrit <- if (length(d)) strsplit(rawToChar(tablexp:::ecrire_valeurs(as.numeric(d), "texte", "x")$octets), "\n",
                                   fixed = TRUE)[[1L]]
  if (!length(d) || any(d != ecrit)) e <- c(e, "U18 : cellule décimale hors de l'écriture du moteur")
  if (id == "R2") { if (!any(grepl(">0.98999999999999999<", l, fixed = TRUE))) e <- c(e, "U18 : niveau 0,99") }
  else if (!any(grepl(">0.94999999999999996<", l, fixed = TRUE)) || any(grepl(">0.95<", l, fixed = TRUE)))
    e <- c(e, "U18 : niveau 0,95")
  # U21 : textes fixes, plateforme, rejeu, sections 12 et 13.
  if (sum(grepl("L'empreinte du r\u00e9sultat d\u00e9pend de la plateforme", l, fixed = TRUE)) != 1L) e <- c(e, "U21 : plateforme")
  if (!any(grepl("Ce rapport ne porte pas de date", l, fixed = TRUE))) e <- c(e, "U21 : pas de date")
  ct <- tablexp:::CONVENTIONS_TEXTE
  if (!all(paste0("<li>", html(names(ct)), " : ", html(unname(ct)), "</li>") %in% l)) e <- c(e, "U21 : conventions")
  ident <- section_de("identification")
  if (sum(grepl("^<li>(algorithme|donn\u00e9es|fichier|r\u00e9sultat et code) ", ident)) != 4L) e <- c(e, "U21 : empreintes")
  if (!all(vapply(names(x$fiche$plateforme), function(n) any(startsWith(ident, paste0("<tr><td>fiche/plateforme/", n, "</td>"))), NA)) ||
      !"bibliotheque_c" %in% names(x$fiche$plateforme)) e <- c(e, "U21 : fiche/plateforme")
  integ <- grep("^<p>Contr\u00f4le d'int\u00e9grit\u00e9 : ", ident, value = TRUE)
  hors <- paste(html(setdiff(tablexp:::CHEMINS_HORS_RESULTAT, c("execution", "fiche/empreintes/resultat"))), collapse = ", ")
  if (length(integ) != 1L ||
      !grepl(html("trouv\u00e9e \u00e9gale \u00e0 fiche/empreintes/resultat, la valeur consign\u00e9e \u00e0 laquelle ce contr\u00f4le la compare (exclue du texte empreint\u00e9, puisqu'elle en est l'empreinte). Hors du p\u00e9rim\u00e8tre"), integ, fixed = TRUE) ||
      !grepl(paste0("de ce contr\u00f4le : ", hors, " ; ce que le rapport en restitue (valeurs, ou structure seule pour une table dont le volume cro\u00eet avec la base) est lu dans l'objet, sans v\u00e9rification de son origine.",
                      " Avant l'\u00e9criture sont contr\u00f4l\u00e9es : pour etapes/donnees/resultat/lignes_conservees, copie des lignes conserv\u00e9es de l'entr\u00e9e, sa coh\u00e9rence avec le p\u00e9rim\u00e8tre de l'empreinte",
                      " (un data.frame dont le nombre de lignes est la longueur de etapes/donnees/resultat/numeros_conserves et qui porte les colonnes nomm\u00e9es par fiche/roles)",
                      " ; pour les autres chemins, leur forme, soumise \u00e0 l'\u00e9crivain de la fiche (listes et vecteurs sans classe ni attribut autre que les noms, ou dates).</p>"), integ, fixed = TRUE))
    e <- c(e, "U21 : phrase du contrôle d'intégrité")
  rj <- section_de("rejeu")
  if (!any(grepl("rejouer_fiche(", rj, fixed = TRUE)) || !any(grepl(html(tablexp:::TEXTE_REJEU_FICHE), rj, fixed = TRUE)))
    e <- c(e, "U21 : rejeu")
  # Étape validation demandée (R8, #166) : le paragraphe « non demandée par le
  # plan » est absent, la section porte la légende des cellules et des
  # statistiques, et l'étape importance_exclusions, si le plan la demande
  # (R8 à R10 ; pas R15 à R17), a sa section.
  valid <- !is.null(x$etapes$validation)
  importance <- !is.null(x$etapes$importance_exclusions)
  comparaison <- !is.null(x$etapes$comparaison)
  if (any(grepl("<p>\u00c9tape \u00ab validation \u00bb : non demand\u00e9e par le plan", l, fixed = TRUE)) == valid ||
      # Mention « comparaisons non produites » retirée par #524 (ADR 0023,
      # point 8.2) ; paragraphe « non demandée par le plan » présent si et
      # seulement si le plan ne déclare pas l'étape comparaison (R23 et R24 la
      # déclarent, #524).
      any(grepl("<p>Comparaisons (E2.17) : non produites par cette version.</p>", l, fixed = TRUE)) ||
      any(grepl("<p>\u00c9tape \u00ab comparaison \u00bb : non demand\u00e9e par le plan", l, fixed = TRUE)) == comparaison ||
      # Section table_finale (#430 ; ADR 0020, point 11.2) : mention de la
      # table absente sans étape productrice, de la table non fermée sans
      # fermeture, de la zone fermée par segment avec fermeture, de la zone
      # fermée de la table finale d'un sexe sous une table unique par
      # combinaison (R21 ; #450, ADR 0022, points 4.5 et 8.3 : colonne sexe de
      # zone_fermee que cles ne nomme pas).
      !any(grepl(if (is.null(x$table)) "<p>Table finale : non produite, le plan ne contient aucune"
                 else if (is.null(x$table$zone_fermee)) "<p>Table finale non ferm\u00e9e : "
                 else if ("sexe" %in% names(x$table$zone_fermee) && !("sexe" %in% x$table$cles))
                   "<p>Zone ferm\u00e9e de la table finale d'un sexe, source de la table unique construite par l'outil ("
                 else "<p>Zone ferm\u00e9e du segment ", l, fixed = TRUE))) e <- c(e, "U21 : sections 12 et 13")
  legende <- function(sec, chemin) any(startsWith(section_de(sec), paste0("<caption><code>", chemin, "</code>")))
  if (valid && !(legende("etape_validation", "etapes/validation/resultat/cellules") &&
                 legende("etape_validation", "etapes/validation/resultat/statistiques") &&
                 (!importance || legende("etape_importance_exclusions", "etapes/importance_exclusions/resultat/retraits"))))
    e <- c(e, "U21 : sections validation et importance_exclusions")
  # U22 : section brut.
  b <- section_de("etape_brut")
  st <- grep("<caption><code>etapes/brut/parametres/statuts</code>", b, fixed = TRUE)
  re <- grep("<caption><code>etapes/brut/resultat/", b, fixed = TRUE)
  if (length(st) != 1L || !length(re) || st > re[1L]) e <- c(e, "U22 : ordre des légendes")
  if (any(startsWith(b, "<p>Intervalles binomiaux (colonnes borne_inf_exacte")) != ("binomial" %in% x$etapes$brut$parametres$estimateurs))
    e <- c(e, "U22 : légende binomiale")
  if (id %in% c("R6", "R7") && !any(grepl("^<tr><td>etapes/brut/resultat/kaplan_meier_sauts</td><td>data.frame</td><td>[0-9]+</td><td>non reproduites", b)))
    e <- c(e, "U22 : kaplan_meier_sauts")
  if (length(e)) e else TRUE
}

# Une entrée par plan (`entree`, ADR 0009, point 4.1 amendé), chaque entrée
# distincte tirée une seule fois ; jeu_ref est l'entrée `reference` (R1 à R8,
# R10 à R12, R15, R16, R18 à R21, R23 à R29, R35, R36), que les contrôles propres à un plan de cette
# entrée (permutation, R6) lisent.
entrees_ref <- entrees_des_plans(plans_reference())
jeu_ref <- entrees_ref[["reference"]]
verifier("entrées des plans : R1 à R8, R10 à R12, R15, R16, R18 à R21, R23 à R29, R35, R36 sur `reference`, R9 et R22 sur `reference_defauts`, R13 et R17 sur `agregats_reference`, R14 sur `stocks_reference`, R30 et R34 sur `stocks_multi_reference`, R31 sur `multi_reference`, R32 et R33 sur `montants_reference` ; une entrée tirée par nom distinct ; `reference` identical() à jeu_reference()", {
  e <- unname(vapply(plans_reference(), function(p) p$entree, ""))
  attendu <- c(rep("reference", 8L), "reference_defauts", rep("reference", 3L), "agregats_reference", "stocks_reference",
               rep("reference", 2L), "agregats_reference", "reference", "reference", "reference", "reference",
               "reference_defauts", "reference", "reference", "reference", "reference", "reference",
               "reference", "reference", "stocks_multi_reference", "multi_reference", "montants_reference",
               "montants_reference", "stocks_multi_reference", "reference", "reference")
  if (!identical(e, attendu))
    paste0("entrées des plans obtenues (", paste(e, collapse = ", "), ") contre attendues (", paste(attendu, collapse = ", "), ")")
  else if (!identical(names(entrees_ref), c("reference", "reference_defauts", "agregats_reference", "stocks_reference",
                                            "stocks_multi_reference", "multi_reference", "montants_reference")))
    paste0("entrées tirées obtenues (", paste(names(entrees_ref), collapse = ", "), ") contre attendues (reference, reference_defauts, agregats_reference, stocks_reference, stocks_multi_reference, multi_reference, montants_reference)")
  else if (!identical(jeu_ref, jeu_reference())) "entrée `reference` différente de jeu_reference()"
  else TRUE
})
# Entrée de R13 (#169 ; spécification (0') de #169, § 12) : forme agrégats de
# simuler_reference(), même graine que jeu_reference() ; attribut `simulation`
# celui du jeu propre plus le champ `forme` en fin ; colonnes aux noms des rôles.
verifier("R13, entrée : forme agrégats de l'entrée de référence (colonnes sexe, age, exposition_centrale, exposition_initiale, evenements ; attribut simulation de jeu_reference() plus forme en fin ; événements = décès de jeu_reference() dans la période)", {
  a13 <- entrees_ref[["agregats_reference"]]$donnees
  s13 <- attr(a13, "simulation"); s0 <- attr(jeu_ref$donnees, "simulation")
  dc <- jeu_ref$donnees$cause_sortie == "deces" & jeu_ref$donnees$date_sortie >= PERIODE_REFERENCE$debut &
    jeu_ref$donnees$date_sortie <= PERIODE_REFERENCE$fin
  if (!identical(names(a13), unname(ROLES_AGREGATS_R13))) paste("colonnes :", paste(names(a13), collapse = ", "))
  else if (!identical(names(s13), c(names(s0), "forme")) || !identical(s13[names(s0)], s0)) "attribut simulation différent de celui du jeu propre plus forme"
  else if (!identical(s13$forme, FORME_AGREGATS_R13)) "champ forme différent de FORME_AGREGATS_R13"
  else if (sum(a13$evenements) != sum(dc, na.rm = TRUE)) "total des événements différent des décès de la période"
  else TRUE
})
# Entrée de R14 (#180 ; spécification de #180, § 13) : forme stocks de
# simuler_reference(), même graine que jeu_reference() ; attribut
# `simulation` celui du jeu propre plus le champ `forme` en fin (nom, grille,
# décomptes) ; colonnes de la spécification, § 11 ; décomptes de lignes
# remesurés sur la table ; lignes d'événement = sorties du jeu propre dans
# ]t_1, t_M].
verifier("R14, entrée : forme stocks de l'entrée de référence (colonnes id_contrat, id_tete, type_ligne, date_inventaire, sexe, date_naissance, date_sortie, cause_sortie ; attribut simulation de jeu_reference() plus forme en fin ; lignes d'événement = sorties de jeu_reference() dans la période)", {
  a14 <- entrees_ref[["stocks_reference"]]$donnees
  s14 <- attr(a14, "simulation"); s0 <- attr(jeu_ref$donnees, "simulation")
  j0 <- jeu_ref$donnees
  dans <- !is.na(j0$date_sortie) & j0$date_sortie >= PERIODE_REFERENCE$debut & j0$date_sortie <= PERIODE_REFERENCE$fin
  if (!identical(names(a14), c("id_contrat", "id_tete", "type_ligne", "date_inventaire", "sexe", "date_naissance",
                               "date_sortie", "cause_sortie"))) paste("colonnes :", paste(names(a14), collapse = ", "))
  else if (!identical(names(s14), c(names(s0), "forme")) || !identical(s14[names(s0)], s0)) "attribut simulation différent de celui du jeu propre plus forme"
  else if (!identical(s14$forme[c("nom", "inventaires")], FORME_STOCKS_R14)) "champ forme (nom, inventaires) différent de FORME_STOCKS_R14"
  else if (!identical(unname(s14$forme$decomptes$lignes), c(sum(a14$type_ligne == "inventaire"), sum(a14$type_ligne == "evenement"))))
    "décomptes de lignes différents de la table"
  else if (sum(a14$type_ligne == "evenement") != sum(dans)) "lignes d'événement différentes des sorties de la période"
  else TRUE
})
# Entrées de R30 et de R31 (#190 ; spécification d'actuary-approfondi, § 7) :
# un seul jeu propre multi-contrats sous GRAINE_REFERENCE_MULTI ; R31 en porte
# les lignes, R30 la forme stocks (attribut `simulation` de R31 plus le champ
# `forme` en fin). 73 754 contrats, 50 000 têtes, 422 004 lignes de stocks :
# valeurs mesurées par actuary-approfondi, recopiées.
verifier("R30 et R31, entrées : même jeu propre multi-contrats (attribut simulation de R30 = celui de R31 plus forme en fin), 73754 contrats de 50000 têtes, 422004 lignes de stocks ; rôles de R30 = ceux de R14 et id_contrat, rôles de R31 = ROLES_REFERENCE ; lignes d'événement = sorties de R31 dans la période, par contrat", {
  a30 <- entrees_ref[["stocks_multi_reference"]]; a31 <- entrees_ref[["multi_reference"]]
  d30 <- a30$donnees; d31 <- a31$donnees
  s30 <- attr(d30, "simulation"); s31 <- attr(d31, "simulation")
  dans <- !is.na(d31$date_sortie) & d31$date_sortie >= PERIODE_REFERENCE$debut & d31$date_sortie <= PERIODE_REFERENCE$fin
  ev <- d30[d30$type_ligne == "evenement", ]
  i <- match(ev$id_contrat, d31$id_contrat)
  if (!identical(names(d30), c("id_contrat", "id_tete", "type_ligne", "date_inventaire", "sexe", "date_naissance",
                               "date_sortie", "cause_sortie"))) paste("colonnes :", paste(names(d30), collapse = ", "))
  else if (!identical(names(s30), c(names(s31), "forme")) || !identical(s30[names(s31)], s31)) "attribut simulation de R30 différent de celui de R31 plus forme"
  else if (!identical(s30$forme[c("nom", "inventaires")], FORME_STOCKS_R14)) "champ forme (nom, inventaires) différent de FORME_STOCKS_R14"
  else if (!identical(s31$graine, GRAINE_REFERENCE_MULTI)) "graine différente de GRAINE_REFERENCE_MULTI"
  else if (!identical(a30$roles[names(a30$roles) != "id_contrat"], ROLES_STOCKS_R14) ||
           !identical(a30$roles[["id_contrat"]], "id_contrat") || !identical(a31$roles, ROLES_REFERENCE)) "rôles"
  else if (!identical(c(nrow(d31), length(unique(d31$id_tete)), nrow(d30)), c(73754L, 50000L, 422004L)))
    sprintf("%d contrats, %d têtes, %d lignes de stocks", nrow(d31), length(unique(d31$id_tete)), nrow(d30))
  else if (nrow(ev) != sum(dans) || !setequal(i, which(dans)) ||
           !identical(ev$date_sortie, d31$date_sortie[i]) || !identical(ev$cause_sortie, d31$cause_sortie[i]) ||
           !identical(ev$id_tete, d31$id_tete[i])) "lignes d'événement différentes des sorties de la période"
  else TRUE
})
verifier("entrées des plans : tirer_entree() d'un nom inconnu -> erreur",
         inherits(tryCatch(tirer_entree("inconnue"), error = function(e) e), "error"))
# Refus nommé d'un plan sans champ `entree` exploitable (pas de valeur par
# défaut). Le message se compare sur sa partie ASCII : sous une locale non UTF-8,
# stop() rend « î » en « <U+00EE> ».
verifier("entrées des plans : entrees_des_plans() d'un plan sans champ entree, ou d'un champ non chaîne -> refus nommant le plan", {
  msg <- function(plans) tryCatch({ entrees_des_plans(plans); "aucune erreur" }, error = function(e) conditionMessage(e))
  debut <- "plan X : champ entree absent ou non cha"
  obt <- c(sans = msg(list(list(identifiant = "X"))),
           nul = msg(list(list(identifiant = "X", entree = NULL))),
           numerique = msg(list(list(identifiant = "X", entree = 1))),
           vecteur = msg(list(list(identifiant = "X", entree = c("reference", "reference")))),
           na = msg(list(list(identifiant = "X", entree = NA_character_))),
           sans_identifiant = msg(list(list(entree = NULL))))
  attendu_debut <- ifelse(names(obt) == "sans_identifiant", "plan (sans identifiant) : champ entree absent ou non cha", debut)
  mal <- !startsWith(obt, attendu_debut)
  if (!any(mal)) TRUE
  else paste0("messages obtenus (", paste(names(obt)[mal], ": ", obt[mal], collapse = " ; "), ") contre attendus (", paste(unique(attendu_debut), collapse = " ; "), "...)")
})
# Entrée de R9 : le jeu de jeu_reference() altéré après son tirage complet. Les
# lignes que les défauts n'altèrent pas sont celles de jeu_reference() (même
# loi, même portefeuille, même graine du jeu) ; les défauts sont ceux déclarés
# (graine des défauts, nombre fixe par motif, un seul motif par ligne).
verifier("R9, entrée : défauts de graine GRAINE_DEFAUTS_R9, NOMBRE_PAR_MOTIF_R9 lignes par motif de MOTIFS_DEFAUTS_R9, lignes non altérées identical() à jeu_reference()", {
  d9 <- entrees_ref[["reference_defauts"]]$donnees
  da <- attr(d9, "defauts")
  l <- da$lignes
  nus <- function(d) { attributes(d) <- attributes(d)[c("names", "class", "row.names")]; d }
  alt <- unique(l$ligne)
  if (is.null(da)) "attribut defauts absent"
  else if (!identical(da$graine, GRAINE_DEFAUTS_R9)) "graine des défauts différente de GRAINE_DEFAUTS_R9"
  else if (!identical(sort(unique(l$defaut)), sort(MOTIFS_DEFAUTS_R9)) ||
           !all(table(l$defaut) == NOMBRE_PAR_MOTIF_R9)) "motifs ou effectifs par motif différents des déclarés"
  else if (length(alt) != length(MOTIFS_DEFAUTS_R9) * NOMBRE_PAR_MOTIF_R9) "une ligne porte plusieurs motifs"
  else if (nrow(d9) != nrow(jeu_ref$donnees)) "nombre de lignes différent de jeu_reference()"
  else if (!identical(nus(d9)[-alt, ], nus(jeu_ref$donnees)[-alt, ])) "lignes non altérées différentes de jeu_reference()"
  else TRUE
})
# Invariants de structure de TOLERANCES (#175), fonctions des chemins doubles
# et d'une table de clés (témoins plus bas) ; chacune rend les chemins en défaut.
# Les clés qui classent un chemin sont toutes celles de cles_de() : une clé plus
# courte que la clé qualifiée est relevée, même si elle ne l'emporte pas.
REGEX_CHEMIN_ETAPE <- "^(fiche/plan/)?etapes/[^/]+/"
cles_nues <- function(tolerances = TOLERANCES) names(tolerances)[!grepl("/", names(tolerances), fixed = TRUE)]
doubles_etape_mal_classes <- function(doubles, tolerances = TOLERANCES) {
  d <- doubles[grepl(REGEX_CHEMIN_ETAPE, doubles)]
  etape <- sub("/.*$", "", sub("^(fiche/plan/)?etapes/", "", d))
  d[vapply(seq_along(d), function(i) {
    k <- cles_de(d[i], tolerances); !length(k) || !all(startsWith(k, paste0(etape[i], "/"))) }, NA)]
}
doubles_fiche_mal_classes <- function(doubles, tolerances = TOLERANCES) {
  d <- doubles[startsWith(doubles, "fiche/") & !grepl(REGEX_CHEMIN_ETAPE, doubles)]
  d[vapply(d, function(c_) { k <- cles_de(c_, tolerances); !length(k) || !all(startsWith(k, "fiche/")) }, NA)]
}
doubles_table_mal_classes <- function(doubles, tolerances = TOLERANCES) {
  d <- doubles[startsWith(doubles, "table/")]
  d[vapply(d, function(c_) { k <- cles_de(c_, tolerances); !length(k) || !all(startsWith(k, "table/")) }, NA)]
}
doubles_suivi_mal_classes <- function(doubles, tolerances = TOLERANCES) {
  d <- doubles[startsWith(doubles, "suivi/")]
  d[vapply(d, function(c_) { k <- cles_de(c_, tolerances); !length(k) || !all(startsWith(k, "suivi/")) }, NA)]
}
doubles_multi_cles <- function(doubles, tolerances = TOLERANCES)
  doubles[vapply(doubles, function(c_) length(cles_de(c_, tolerances)) > 1L, NA)]
verifier("TOLERANCES : toute tolérance est une classe de CLASSES_TOLERANCE (#168)", {
  hors <- names(TOLERANCES)[!(TOLERANCES %in% CLASSES_TOLERANCE)]
  if (length(hors)) paste("tolérances hors classe :", paste(hors, collapse = ", ")) else TRUE
})
verifier("TOLERANCES : aucune clé nue, sans « / » (point 3.4, #175)", {
  nues <- cles_nues()
  if (length(nues)) paste("clés nues :", paste(nues, collapse = ", ")) else TRUE
})
# Dénombrements en integer, sans clé (ADR 0009, seconde annotation du
# 10/11/2026, (e) ; #199) : les 27 clés exactes des chemins de CHEMINS_199
# sont retirées ; 148 clés, dont 41 exactes, restaient. Étape (R) de B19
# (R15 à R17) : 21 clés de l'annotation du 12/11/2026, (e) (6 exactes) et 22
# clés classées par actuary (13 exactes : 5 échos de lissage et 8 clés de
# coherence_regularite ; avis du 12/11/2026) : 191 clés, dont 60 exactes.
# #218 : cinq clés ajoutées (trois constantes exactes, deux colonnes theta_80
# à 1e-10) : 191 et 60 -> 196 et 63.
# #243 (ADR 0009, annotation du 26/11/2026, (d) 2) : trois clés de
# coherence_regularite reclassées de 1e-14 à 1e-10, aucune clé ajoutée ni
# retirée : 196 clés, exacte 63, 1e-14 39, 1e-12 75, 1e-10 8, optimisation 11.
# #430 (table finale et étape fermeture ; spécification d'actuary-approfondi,
# § 3 ; classes provisoires, à déclarer par annotation de l'ADR 0009 à (R1)) :
# 33 clés ajoutées (4 de table/, 29 de fermeture/) : 12 exactes, 3 à 1e-14,
# 18 en optimisation : 229 clés, exacte 75, 1e-14 42, 1e-12 75, 1e-10 8,
# optimisation 29.
# #431 (Kannisto K2 et K1 ; spécification d'actuary-approfondi, commentaire
# 7337279363, § 3 ; R19) : 21 clés ajoutées (1 de table/, 20 de fermeture/) :
# 2 à 1e-14, 2 à 1e-12, 17 en optimisation : 250 clés, exacte 75, 1e-14 44,
# 1e-12 77, 1e-10 8, optimisation 46.
# #433 (procédure de type Coale-Kisker ; spécification d'actuary-approfondi,
# commentaire 7348410036, § 9 ; R20) : 17 clés ajoutées (de fermeture/) : 10
# exactes, 7 en optimisation : 291 clés, exacte 100, 1e-14 44, 1e-12 77,
# 1e-10 8, optimisation 62.
# Étape (R2) de B46 (avis d'actuary du 02/12/2026 ; visa du mainteneur du
# 02/12/2026 ; annotation de l'ADR 0009 à venir) : classes de #431, #432 et
# #433 définitives (protocole de tests/mesures/tolerance_optimisation.R,
# caebf60) ; fermeture/resultat/ajustement_ages/exposition_centrale
# reclassée de 1e-14 à 1e-12 (avis : marge 3,5 -> 346), aucune clé ajoutée ni
# retirée : 291 clés, exacte 100, 1e-14 43, 1e-12 78, 1e-10 8,
# optimisation 62.
# Étape (R) de B53, premier temps (#450, #491, #484 ; R21, R22 ; ADR 0022,
# point 10.4) : 50 clés provisoires ajoutées (de table_unique/ ; classes à
# confirmer par actuary avant la création, annotation de l'ADR 0009 à (R)) :
# 10 exactes, 30 à 1e-14, 4 à 1e-12, 6 en optimisation : 341 clés, exacte 110,
# 1e-14 73, 1e-12 82, 1e-10 8, optimisation 68. Classes confirmées ou fixées
# par l'avis d'actuary du 08/12/2026 (annotation de l'ADR 0009 de l'étape (R)
# de B53, a926e93) : 15 clés d'exposition par âge (part_observee/,
# structure_sexe/, structure_sexe_age/) de 1e-14 à 1e-12, aucune clé ajoutée ni
# retirée : 341 clés, exacte 110, 1e-14 58, 1e-12 97, 1e-10 8, optimisation 68.
# Étape (4) de B55 (#496 ; décision du mainteneur du 09/12/2026, marges >= 10 à
# 1e-12 mesurées par tests/mesures/regle_absolue_permutation.R 497) : dix clés
# d'exposition et de taux de 1e-14 à 1e-12, aucune clé ajoutée ni retirée :
# 341 clés, exacte 110, 1e-14 48, 1e-12 107, 1e-10 8, optimisation 68.
# Étape (3d) de B57 (#509 ; visa du mainteneur du 09/12/2026, marges >= 10
# mesurées par tests/mesures/regle_absolue_permutation.R 497, 23 permutations,
# 7 plans) : huit clés de 1e-14 à 1e-12 (positionnement/cellules/
# exposition_centrale, six clés de cellules_niveau_{a,b}, fermeture/
# observations_ages/exposition_centrale par la règle de la copie) et cinq de
# 1e-12 à 1e-10 (validation cellules/{taux_table, attendus}, statistiques/valeur,
# homogeneite tests/p_exacte, lissage segments/fidelite), aucune clé ajoutée ni
# retirée : 341 clés, exacte 110, 1e-14 40, 1e-12 110, 1e-10 13, optimisation 68.
# Étape (R) de B58, sous-étape (i) (#524 ; R23, R24 ; plan d'actuary-approfondi
# de l'étape (R) de B58, § 2 ; décision du mainteneur du 10/12/2026, M899) : 27
# clés de comparaison/ ajoutées avant la création de R23 et de R24 : 17
# exactes (14 paramètres et échos, qx_comparaison, deux taux recopiés), 8 à
# 1e-12 (facteurs, survie_derniere, rapport, écart, espérances), 2 en
# optimisation (qx_experience, qx/ecart) : 368 clés, exacte 127, 1e-14 40,
# 1e-12 118, 1e-10 13, optimisation 70.
# #485 (B59, étape (4) ; ADR 0024, point 7.1) : six clés de table_unique/ en
# optimisation (attendus et rapport de effet_structure_attendus(_ages), que
# R21 porte sous « aucune » : règle de complétude), classe proposée, à
# confirmer par actuary à l'étape (R) de B59 : 374 clés, exacte 127, 1e-14 40,
# 1e-12 118, 1e-10 13, optimisation 76.
# Étape P4 de B59 (#530, #529, #485 ; méthode d'actuary, handoff de B59, § 2 ;
# tests/mesures/regle_absolue_permutation.R b59, 23 permutations et
# perturbations à 1 ulp des plans provisoires de R25 à R27) : 65 clés ajoutées
# avant la création de R25 à R27 (25 de marge/ et table/marge, 22 de
# table_unique/, 18 de comparaison/ : 27 exactes, 1 à 1e-14, 28 à 1e-12, 2 à
# 1e-10, 7 en optimisation) ; les six clés de #485 passent d'optimisation à
# 1e-10 ; qx_comparaison passe d'exacte à 1e-12 (Q-A1), compensée par la garde
# exacte des q imprimés (garde_qx_imprimes()) : 439 clés, exacte 153, 1e-14
# 41, 1e-12 147, 1e-10 21, optimisation 77 (avis d'actuary).
# #485 (B59, écho des paramètres effectifs ; décision du mainteneur du
# 12/12/2026) : quatre clés exactes de table_unique/parametres/ (structure_age,
# structure_effectif_hommes, structure_effectif_femmes, structure_taux), échos
# du plan sous structure_declaree (R26), classe des échos de la fiche : 443
# clés, exacte 157, 1e-14 41, 1e-12 147, 1e-10 21, optimisation 77.
# Étape (R) de B65 (#588, #589 ; P3 et P4 acceptés par le mainteneur le
# 17/12/2026, plan d'actuary-approfondi ; règle des dix fois mesurée par
# tests/mesures/regle_absolue_permutation.R b65, 23 permutations, R28 et
# R29) : 23 clés de positionnement/ ajoutées avant la création de R28 et R29
# (4 exactes, 13 à 1e-12, 6 à 1e-10) ; les deux bornes asymptotiques de
# table_positionnee passent de 1e-12 à 1e-10 : 466 clés, exacte 161, 1e-14
# 41, 1e-12 158, 1e-10 29, optimisation 77.
# Étape (R) de B72 (#627 ; avis d'actuary-approfondi des 23 et 24/12/2026) : 23
# clés des grandeurs pondérées par les montants, toutes à 1e-12, ajoutées avant
# la création de R32 : 489 clés, 1e-12 181.
# Étape (R2) de B73 (#632, #633 ; spécification d'actuary-approfondi du
# 24/12/2026, § 8) : 71 clés ajoutées avant la création de R33 (59 à 1e-12, 4 à
# 1e-10, 8 en optimisation) : 560 clés, 1e-12 240, 1e-10 33, optimisation 85.
# Étape (4) de B75 (#644 ; ADR 0028, point 12.3) : 18 clés de incertitude/
# ajoutées avant la création de R34 et R35 (4 exactes, 4 à 1e-14, 1 à 1e-12, 9 en
# optimisation) : 578 clés, exacte 165, 1e-14 45, 1e-12 241, optimisation 94.
# Étape (4b) de B76 (#531 ; ADR 0009, annotation du 28/12/2026, (b) et (c)) : 21
# clés de la marge par quantile ajoutées avant la création de R36 (12 exactes, 2 à
# 1e-14, 7 en optimisation) ; les deux recopies du facteur (facteur_marge) passent
# d'exacte à optimisation : 599 clés, exacte 175, 1e-14 47, optimisation 103.
# Préparation de l'étape (R) de B78 (#661 ; ADR 0029, seconde annotation, (ae)) : 39
# clés de suivi/ et de fiche/plan/suivi/, visées par actuary, avant la création de R37 et R38
# (8 exactes, 2 à 1e-14, 12 à 1e-12, 17 à 1e-10) : 638 clés, exacte 183, 1e-14 49,
# 1e-12 253, 1e-10 50, optimisation 103.
# Étape (1) de B79 (#667 ; ADR 0009, annotation du 01/01/2027, (d)) : deux clés
# exactes, seuil_attendus_regroupement de la validation et du suivi : 640 clés, exacte 185.
verifier("TOLERANCES : 27 clés des dénombrements de #199 retirées, 640 clés dont 185 exactes, 49 à 1e-14, 253 à 1e-12, 50 à 1e-10, 103 en optimisation (ADR 0009, point 9.6, (e) ; annotation du 12/11/2026, (e) ; #218 ; annotation du 26/11/2026, (d) 2 ; #430 ; #431 ; #432 : 15 exactes, 9 en optimisation ; #433 : 10 exactes, 7 en optimisation ; (R2) de B46 : ajustement_ages/exposition_centrale de 1e-14 à 1e-12 ; (R) de B53 : 50 clés de table_unique/, dont 15 d'exposition par âge de 1e-14 à 1e-12 (avis d'actuary du 08/12/2026) ; #496 : dix clés de 1e-14 à 1e-12 (décision du mainteneur du 09/12/2026) ; #509 : huit clés de 1e-14 à 1e-12 et cinq de 1e-12 à 1e-10 (visa du mainteneur du 09/12/2026) ; (R) de B58 : 27 clés de comparaison/, dont 8 à 1e-12 (M899) ; #485 : six clés de table_unique/ en optimisation, proposées ; P4 de B59 : 65 clés de R25 à R27, six clés de #485 à 1e-10, qx_comparaison à 1e-12 ; #485 : quatre clés exactes d'écho de table_unique/parametres/structure_* ; (R) de B65 : 23 clés de brass et glm_reference (#588, #589), bornes asymptotiques de table_positionnee de 1e-12 à 1e-10 ; préparation de (R) de B78 : 39 clés du suivi d'expérience, visées par actuary le 31/12/2026 (#661) ; (1) de B79 : deux clés exactes, seuil de regroupement (#667))", {
  cles_199 <- sub("^etapes/", "", unlist(CHEMINS_199, use.names = FALSE))
  restantes <- intersect(cles_199, names(TOLERANCES))
  par_classe <- vapply(CLASSES_TOLERANCE, function(v) sum(TOLERANCES == v), 0L)
  attendu_ <- c(exacte = 185L, "1e-14" = 49L, "1e-12" = 253L, "1e-10" = 50L, optimisation = 103L)
  if (length(cles_199) != 27L || anyDuplicated(cles_199)) "CHEMINS_199 : 27 chemins distincts attendus"
  else if (length(restantes)) paste("clés encore présentes :", paste(restantes, collapse = ", "))
  else if (length(TOLERANCES) != 640L || anyDuplicated(names(TOLERANCES)) || !identical(par_classe, attendu_))
    sprintf("%d clés (%s), au lieu de 640 (%s)", length(TOLERANCES), paste(names(par_classe), par_classe, collapse = ", "),
            paste(names(attendu_), attendu_, collapse = ", "))
  else if (!all(TOLERANCES[paste0("coherence_regularite/resultat/regularite/", c("regularite", "r_estime", "regularite_r"))] == 1e-10))
    "coherence_regularite/resultat/regularite/{regularite, r_estime, regularite_r} : classe 1e-10 attendue"
  else if (!identical(unname(TOLERANCES["fermeture/resultat/ajustement_ages/exposition_centrale"]), 1e-12))
    "fermeture/resultat/ajustement_ages/exposition_centrale : classe 1e-12 attendue ((R2) de B46)"
  else if (!all(TOLERANCES[paste0("table_unique/resultat/", c("part_observee/exposition_centrale",
             "structure_sexe/exposition_centrale_non_renseigne", "structure_sexe_age/part_hommes_exposition_centrale"))] == 1e-12) ||
           !all(TOLERANCES[paste0("table_unique/resultat/", c("part_observee/part_hommes_evenements",
             "structure_sexe_globale/exposition_centrale", "informativite_sexe/exposition_centrale_hors_comparateur"))] == 1e-14))
    "table_unique/resultat/ : exposition par âge à 1e-12, événements, globale et informativité (exposition) à 1e-14 attendus (avis d'actuary du 08/12/2026, (c))"
  else if (!all(TOLERANCES[c("exposition/resultat/exposition/exposition_centrale", "exposition/resultat/exposition/complement_initial_cellule",
             "exposition/resultat/exposition/complement_initial_fenetre", "brut/resultat/poisson/taux", "brut/resultat/poisson/exposition_centrale",
             "brut/resultat/binomial/exposition_initiale", "brut/resultat/binomial/taux", "lissage/resultat/table_lissee/poids",
             "validation/resultat/cellules/exposition_centrale", "validation/resultat/cellules/taux_brut")] == 1e-12))
    "dix clés de #496 (exposition, brut, lissage, validation) : classe 1e-12 attendue (décision du mainteneur du 09/12/2026)"
  else if (!all(TOLERANCES[c("positionnement/resultat/cellules/exposition_centrale", "fermeture/resultat/observations_ages/exposition_centrale",
             paste0("importance_exclusions/resultat/", rep(c("cellules_niveau_a", "cellules_niveau_b"), each = 3L), "/",
                    rep(c("exposition_centrale_conservee", "taux_conserves", "attendus_comparateur_1"), 2L)))] == 1e-12) ||
           !all(TOLERANCES[c("validation/resultat/cellules/taux_table", "validation/resultat/cellules/attendus",
             "validation/resultat/statistiques/valeur", "homogeneite/resultat/tests/p_exacte", "lissage/resultat/segments/fidelite")] == 1e-10))
    "huit clés de #509 à 1e-12 et cinq à 1e-10 attendues (visa du mainteneur du 09/12/2026)"
  else if (!all(TOLERANCES[paste0("comparaison/resultat/", c("facteurs/facteur", "facteurs/survie_derniere",
             "ecarts/facteur_experience", "ecarts/facteur_comparaison", "ecarts/rapport", "ecarts/ecart",
             "esperances/esperance_vie_abregee", "esperances/esperance_vie_complete", "qx/qx_comparaison"))] == 1e-12) ||
           !all(TOLERANCES[paste0("comparaison/resultat/qx/", c("qx_experience", "ecart"))] == 1e-3) ||
           !all(TOLERANCES[paste0("comparaison/resultat/", c("facteurs/taux", "ecarts/taux"))] == 0))
    "comparaison/resultat/ : facteurs, espérances, survie_derniere, rapport et écart à 1e-12 (M899), qx_comparaison à 1e-12 (P4 de B59, Q-A1), qx_experience et qx/ecart en optimisation, taux exacts attendus"
  else TRUE
})
# Règle absolue à une échelle déclarée (ADR 0009, annotation du 26/11/2026,
# (b) 4 ; #243) : invariants de la déclaration, indépendants de toute donnée,
# sauf (v), qui lit les fichiers commités. Rend les défauts (character(0) si
# conforme) ; `references` : liste nommée des références lues.
# Seuls les fichiers des plans de tous_plans_reference() sont lus (tous les usages
# de REFERENCES_LUES portent sur des identifiants de plan) : un fichier
# orphelin, même malformé, n'arrête pas la batterie, il est nommé par le test
# « aucune référence orpheline ». Une lecture qui échoue est consignée dans
# `erreurs` (rapportée par verifier()), non propagée.
lire_references_plans <- function(dossier, plans = tous_plans_reference()) {
  ids <- names(plans)[file.exists(file.path(dossier, paste0(names(plans), ".tsv")))]
  lues <- list(); erreurs <- character(0)
  for (id in ids) {
    r <- tryCatch(lire_reference(file.path(dossier, paste0(id, ".tsv"))), error = function(e) e)
    if (inherits(r, "error")) erreurs[[id]] <- conditionMessage(r) else lues[[id]] <- r
  }
  list(lues = lues, erreurs = erreurs)
}
.LECTURE_REFERENCES <- lire_references_plans(DOSSIER_REFERENCES)
REFERENCES_LUES <- .LECTURE_REFERENCES$lues
verifier("références des plans de tous_plans_reference() : chaque fichier commité est lisible (lecture stricte)", {
  e <- .LECTURE_REFERENCES$erreurs
  if (length(e)) sprintf("%s : %s", names(e), e) else TRUE
})
verifier("témoin : un orphelin malformé (CRLF, sans LF final) n'arrête pas la lecture des plans ; seul le test des orphelines le nomme", {
  d <- tempfile("references_"); dir.create(d); on.exit(unlink(d, recursive = TRUE))
  file.copy(file.path(DOSSIER_REFERENCES, "R1.tsv"), file.path(d, "R1.tsv"))
  writeBin(charToRaw("# x\r\nsans LF final"), file.path(d, "R99.tsv"))
  lu <- lire_references_plans(d)
  o <- references_orphelines(d)
  # Un plan dont le fichier est malformé est signalé nommément, sans arrêt.
  writeBin(charToRaw("# x\r\nsans LF final"), file.path(d, "R2.tsv"))
  lu2 <- lire_references_plans(d)
  if (!identical(names(lu$lues), "R1") || length(lu$erreurs)) "l'orphelin a été lu ou a produit une erreur"
  else if (!identical(o, "R99.tsv")) "l'orphelin n'est pas nommé par references_orphelines()"
  else if (!identical(names(lu2$erreurs), "R2") || !grepl("R2.tsv", lu2$erreurs[["R2"]], fixed = TRUE)) "plan malformé non nommé"
  else TRUE
})
defauts_echelles <- function(echelles = ECHELLES_ABSOLUES, tolerances = TOLERANCES, references = REFERENCES_LUES,
                             classes = CLASSES_ABSOLUES) {
  d <- defauts_forme_echelles(echelles, classes)
  if (length(d) && startsWith(d[1L], "table :")) return(d)
  hors <- echelles$cle[!echelles$cle %in% names(tolerances)]
  if (length(hors)) d <- c(d, sprintf("cle %s absente de TOLERANCES (i)", hors))
  doubles <- unique(unlist(lapply(references, function(r) names(r$types)[r$types == "double"]), use.names = FALSE))
  mortes <- echelles$cle[!vapply(echelles$cle, function(k) any(cle_couvre(k, doubles)), NA)]
  if (length(mortes)) d <- c(d, sprintf("déclaration morte : %s ne couvre aucun chemin double des références (v)", mortes))
  d
}
CLES_ECHELLES_ATTENDUES <- c("lissage/resultat/segments/residu_conservation_0", "lissage/resultat/segments/residu_conservation_1",
                             "validation/resultat/statistiques/valeur", "coherence_regularite/resultat/ages/delta1",
                             "coherence_regularite/resultat/ages/delta2", "coherence_regularite/resultat/ordre_segments/ecart",
                             "validation/resultat/cellules/residu_reponse", "validation/resultat/cellules/residu_pearson",
                             "validation/resultat/cellules/residu_deviance", "validation/resultat/cellules/fluctuation_inf_asymptotique",
                             "fermeture/resultat/sensibilite/ecart", "comparaison/resultat/ecarts/ecart",
                             "comparaison/resultat/qx/ecart", "marge/resultat/valeurs_marge/ecart_esperance_vie_abregee",
                             "marge/resultat/valeurs_marge/ecart_esperance_vie_complete", "marge/resultat/facteurs/ecart",
                             paste0("suivi/resultat/lignes/", c("ecart", "ecart_borne_inf", "ecart_borne_sup")),
                             "suivi/resultat/ages/ecart")
FACTEURS_ECHELLES_ATTENDUS <- c(1, 120, 1, 2, 4, 2, 1, 6, 6, 1, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1)
CLASSES_ECHELLES_ATTENDUES <- c(rep("abs_1e-10", 3L), rep("abs_1e-12", 3L), rep("abs_1e-10", 4L), rep("abs_1e-12", 6L), rep("abs_1e-10", 4L))
# Échelles attendues, écrites en dur dans l'ordre de CLES_ECHELLES_ATTENDUES (#661).
ECHELLES_ATTENDUES <- c("evenements", "evenements", "statistique=smr;grandeur=observes", "qx", "qx", "g_superieure",
                        "attendus", "attendus", "attendus", "fluctuation_sup_asymptotique", "valeur_table_finale",
                        "facteur_experience", "qx_experience", "esperance_vie_complete_avant",
                        "esperance_vie_complete_avant", "facteur_avant", "attendus", "attendus", "attendus", "attendus")
# Échelle nulle admise (annotation du 13/12/2026, B3 (a) ; #542) : les trois écarts de la marge, seuls.
NULLES_ECHELLES_ATTENDUES <- c(rep(FALSE, 13L), rep(TRUE, 3L), rep(FALSE, 4L))
verifier("ECHELLES_ABSOLUES : invariants (i) à (v) de la déclaration (clés de TOLERANCES, classes de CLASSES_ABSOLUES, facteurs finis > 0, couples (cle, selection) uniques et grammaire, aucune déclaration morte) (ADR 0009, annotation du 26/11/2026, (b) 4)", {
  d <- defauts_echelles()
  if (length(d)) d else TRUE
})
# Invariant (vi) (annotation du 26/11/2026, (b) 4 ; amendé par l'annotation
# du 29/11/2026, (b) 5 : dix lignes ; puis à l'étape (R2) de B46 : onze
# lignes, fermeture/resultat/sensibilite/ecart, échelle valeur_table_finale,
# facteur 2, abs_1e-12 ; avis d'actuary du 02/12/2026, visa du mainteneur du
# 02/12/2026, annotation de l'ADR 0009 à venir ; puis à l'étape (R) de B58 :
# treize lignes, comparaison/resultat/ecarts/ecart (échelle
# facteur_experience) et comparaison/resultat/qx/ecart (échelle
# qx_experience), facteur 2, abs_1e-12 ; plan d'actuary-approfondi de l'étape
# (R) de B58, § 2, #524 ; puis à l'étape (5) de B60 : seize lignes, les trois
# écarts de la marge (échelles soeurs esperance_vie_complete_avant pour les deux
# espérances, M1271, et facteur_avant), facteur 2, abs_1e-12, seules à
# admettre l'échelle nulle (`echelle_nulle`), annotation du 13/12/2026, B3 (a),
# #542 ; puis à l'étape (R) de B78 : vingt lignes, les quatre écarts O - A du suivi,
# échelle attendus, facteur 1, abs_1e-10, #661) : TRUE ou la raison.
defaut_vi <- function(echelles = ECHELLES_ABSOLUES, classes = CLASSES_ABSOLUES) {
  if (nrow(echelles) != 20L || !identical(sort(echelles$cle), sort(CLES_ECHELLES_ATTENDUES)))
    sprintf("%d ligne(s), clés : %s", nrow(echelles), paste(echelles$cle, collapse = ", "))
  else if (!identical(classes, c("abs_1e-10" = 1e-10, "abs_1e-12" = 1e-12))) "CLASSES_ABSOLUES différente de la déclaration"
  else if (any(names(classes) %in% names(CLASSES_TOLERANCE))) "nom de classe absolue commun avec CLASSES_TOLERANCE"
  else if (!identical(echelles$facteur[match(CLES_ECHELLES_ATTENDUES, echelles$cle)], FACTEURS_ECHELLES_ATTENDUS) ||
           !identical(echelles$classe[match(CLES_ECHELLES_ATTENDUES, echelles$cle)], CLASSES_ECHELLES_ATTENDUES))
    "facteurs ou classes différents des annotations du 26/11/2026, (b) 2, et du 29/11/2026, (b), de (R2) de B46, de (R) de B58, de l'étape (5) de B60 et de (R) de B78"
  else if (!identical(echelles$echelle[match(CLES_ECHELLES_ATTENDUES, echelles$cle)], ECHELLES_ATTENDUES))
    "échelles différentes d'ECHELLES_ATTENDUES"
  else if (!identical(echelles$echelle_nulle[match(CLES_ECHELLES_ATTENDUES, echelles$cle)], NULLES_ECHELLES_ATTENDUES))
    "echelle_nulle différente de l'annotation du 13/12/2026, B3 (a) : TRUE pour les trois écarts de la marge seuls"
  else TRUE
}
verifier("ECHELLES_ABSOLUES : (vi) vingt lignes, clés, facteurs, classes, échelles et échelle nulle admise fixés ; CLASSES_ABSOLUES : deux classes, abs_1e-10 = 1e-10 et abs_1e-12 = 1e-12, distinctes de CLASSES_TOLERANCE (ADR 0009, annotations du 26/11/2026, (b) 1 et 4, du 29/11/2026, (b) 5 et du 13/12/2026, B3 (a) ; (R2) de B46 : fermeture/resultat/sensibilite/ecart ; (R) de B58 : comparaison/resultat/ecarts/ecart et qx/ecart, #524 ; étape (5) de B60 : les trois écarts de la marge, #542 ; (R) de B78 : les quatre écarts du suivi, #661)",
         defaut_vi())
verifier("témoin (vi) : ECHELLES_ABSOLUES amputée d'une des quatre lignes des résidus (annotation du 29/11/2026), ou facteur 6 de residu_pearson ou de residu_deviance changé en 1, ou echelle_nulle TRUE sur une ligne hors marge (residu_conservation_0), ou FALSE sur une des trois clés de la marge (annotation du 13/12/2026, B3 (a)), ou échelle observes sur suivi/resultat/lignes/ecart (#661) -> le test de (vi) échoue", {
  e <- ECHELLES_ABSOLUES
  cles <- CLES_ECHELLES_ATTENDUES[7:10]
  amputees <- vapply(cles, function(k) is.character(defaut_vi(e[e$cle != k, , drop = FALSE])), NA)
  changes <- vapply(cles[2:3], function(k) { x <- e; x$facteur[x$cle == k] <- 1; is.character(defaut_vi(x)) }, NA)
  hors_marge <- { x <- e; x$echelle_nulle[x$cle == CLES_ECHELLES_ATTENDUES[1L]] <- TRUE; is.character(defaut_vi(x)) }
  retirees <- vapply(CLES_ECHELLES_ATTENDUES[14:16], function(k) { x <- e; x$echelle_nulle[x$cle == k] <- FALSE; is.character(defaut_vi(x)) }, NA)
  echelle_suivi <- { x <- e; x$echelle[x$cle == "suivi/resultat/lignes/ecart"] <- "observes"; is.character(defaut_vi(x)) }
  if (all(amputees) && all(changes) && hors_marge && all(retirees) && echelle_suivi) TRUE else
    sprintf("défaut non relevé : %s", paste(c(names(amputees)[!amputees], sprintf("%s (facteur 1)", names(changes)[!changes]),
                                              if (!hors_marge) "echelle_nulle TRUE hors marge",
                                              sprintf("%s (echelle_nulle FALSE)", CLES_ECHELLES_ATTENDUES[14:16][!retirees]),
                                              if (!echelle_suivi) "suivi/resultat/lignes/ecart (échelle observes)"), collapse = ", "))
})
verifier("ECHELLES_ABSOLUES : (b) 5, échelles valides du côté de la référence dans chaque fichier commité qui porte un chemin couvert (aucune déclaration d'échelle invalide)", {
  inv <- unlist(lapply(names(REFERENCES_LUES), function(id) {
    r <- REFERENCES_LUES[[id]]
    ch <- names(r$types)[r$types == "double"]
    unlist(lapply(ch, function(c_) { e <- echelle_de(c_, r); if (!is.null(e) && length(e$invalide)) paste(id, c_, e$invalide) }))
  }))
  if (length(inv)) inv else TRUE
})
# Condition de remesure (iii) de #542 (avis d'actuary, commentaire 7677419694 de
# #542 ; ADR 0009, troisième annotation du 13/12/2026, (c)) : l'échelle `*_avant`
# des trois lignes à `echelle_nulle` suppose |après| du même ordre que |avant|.
# Pour chaque référence qui contient l'une de ces clés, rapport maximal |après| /
# |avant| sur les éléments de `*_avant` finie > 0 (S > 0 ; aux éléments S = 0 la
# comparaison est exacte), `*_apres` étant la colonne soeur de même nom : pour
# ecart_esperance_vie_abregee, rapport des espérances complètes, son échelle depuis
# M1271 (ADR 0009, annotation du 29/12/2026, (d)) ; au-delà
# de RAPPORT_REMESURE_MAXIMAL, la règle absolue est à remesurer (mode b59 de
# tests/mesures/regle_absolue_permutation.R, ou mode b76 pour une marge par
# quantile).
RAPPORT_REMESURE_MAXIMAL <- 10
# data.frame (plan, cle, chemin, rapport, position) : une ligne par chemin
# double couvert par une clé à échelle nulle ; `position` : rang (1 = premier
# élément) du rapport maximal, NA s'il n'y a aucun élément S > 0 ; `defaut` :
# raison si la paire (avant, après) est illisible (sinon NA). Un après non
# fini sous un avant fini > 0 vaut un rapport infini.
rapports_remesure_iii <- function(echelles = ECHELLES_ABSOLUES, references = REFERENCES_LUES) {
  lignes <- list()
  for (k in which(echelles$echelle_nulle)) {
    cle <- echelles$cle[k]; avant <- echelles$echelle[k]; apres <- sub("_avant$", "_apres", avant)
    for (id in names(references)) {
      r <- references[[id]]
      for (chemin in names(r$types)[r$types == "double" & cle_couvre(cle, names(r$types))]) {
        ch_avant <- joindre(dirname_chemin(chemin), avant); ch_apres <- joindre(dirname_chemin(chemin), apres)
        a <- r$valeurs[[ch_avant]]; p <- r$valeurs[[ch_apres]]
        defaut <- if (identical(apres, avant)) sprintf("échelle %s sans suffixe _avant", avant)
                  else if (!is.double(a) || !is.double(p) || length(a) != length(p) || length(a) != length(r$valeurs[[chemin]]))
                    sprintf("colonnes %s et %s : doubles de la longueur de %s exigés", ch_avant, ch_apres, chemin)
                  else NA_character_
        rap <- 0; pos <- NA_integer_
        if (is.na(defaut)) {
          i <- which(is.finite(a) & a > 0)
          if (length(i)) {
            q <- abs(p[i]) / abs(a[i]); q[!is.finite(q)] <- Inf
            j <- which.max(q); rap <- q[j]; pos <- i[j]
          }
        }
        lignes[[length(lignes) + 1L]] <- data.frame(plan = id, cle = cle, chemin = chemin, rapport = rap,
                                                    position = pos, defaut = defaut, stringsAsFactors = FALSE)
      }
    }
  }
  if (length(lignes)) do.call(rbind, lignes)
  else data.frame(plan = character(0), cle = character(0), chemin = character(0), rapport = double(0),
                  position = integer(0), defaut = character(0), stringsAsFactors = FALSE)
}
defauts_remesure_iii <- function(echelles = ECHELLES_ABSOLUES, references = REFERENCES_LUES, maximal = RAPPORT_REMESURE_MAXIMAL) {
  x <- rapports_remesure_iii(echelles, references)
  illisibles <- !is.na(x$defaut)
  trop <- !illisibles & x$rapport > maximal
  c(sprintf("condition de remesure (iii) de #542 : %s (%s dans %s)", x$defaut[illisibles], x$cle[illisibles], x$plan[illisibles]),
    sprintf("condition de remesure (iii) de #542 : rapport %.6g à la position %d de %s dans %s",
            x$rapport[trop], x$position[trop], x$cle[trop], x$plan[trop]))
}
verifier("ECHELLES_ABSOLUES : condition de remesure (iii) de #542, max |après| / |avant| <= 10 sur les éléments S > 0 des trois clés à échelle nulle, dans chaque référence lue (avis d'actuary, commentaire 7677419694 de #542)", {
  d <- defauts_remesure_iii()
  if (length(d)) d else TRUE
})
verifier("témoin (iii) : le contrôle porte sur chacune des trois clés à échelle nulle dans au moins deux références (non vacuité), aucune paire illisible", {
  x <- rapports_remesure_iii()
  cles <- ECHELLES_ABSOLUES$cle[ECHELLES_ABSOLUES$echelle_nulle]
  n <- vapply(cles, function(k) length(unique(x$plan[x$cle == k])), 1L)
  if (length(cles) != 3L || any(n < 2L) || anyNA(x$position) || any(!is.na(x$defaut))) sprintf("clés %d ; plans par clé : %s", length(cles), paste(n, collapse = ", "))
  else TRUE
})
verifier("témoin muté (iii) : après portée à 11 fois avant (ou à -11 fois avant) en un élément S > 0 de chacune des trois clés (R25, R26), au rang 5 puis au dernier élément S > 0 -> échec avec le message exact « condition de remesure (iii) de #542 : rapport 11 à la position <i> de <clé> dans <plan> » ; rapport 9 et rapport exactement 10 acceptés, rapport 10,04 relevé comme tel ; après non fini -> rapport Inf ; colonne soeur absente -> défaut ; un message par clé, deux quand les deux espérances lisent la même échelle (M1271)", {
  cles <- ECHELLES_ABSOLUES$cle[ECHELLES_ABSOLUES$echelle_nulle]
  # Copie de la référence `id` où, à l'élément S > 0 de rang `rang` (NA : le dernier), après vaut `rapport` x avant ;
  # `unitaire` : avant est d'abord porté à 1, de sorte que le rapport calculé soit exactement `rapport`.
  muter <- function(id, cle, rapport, rang = 5L, valeur = NULL, unitaire = FALSE) {
    refs <- REFERENCES_LUES[id]; r <- refs[[id]]
    ch <- names(r$types)[r$types == "double" & cle_couvre(cle, names(r$types))]
    av <- joindre(dirname_chemin(ch), ECHELLES_ABSOLUES$echelle[ECHELLES_ABSOLUES$cle == cle])
    ap <- sub("_avant$", "_apres", av)
    i <- if (is.na(rang)) max(which(r$valeurs[[av]] > 0)) else which(r$valeurs[[av]] > 0)[rang]
    rang_s_positive <- sum(r$valeurs[[av]][seq_len(i)] > 0)
    if (unitaire) r$valeurs[[av]][i] <- 1
    r$valeurs[[ap]][i] <- if (is.null(valeur)) rapport * r$valeurs[[av]][i] else valeur
    refs[[id]] <- r
    list(refs = refs, i = i, decale = rang_s_positive != i)
  }
  # Un message par clé qui lit la même échelle que `cle` : les deux espérances depuis M1271 (#531).
  partagent <- function(cle) { e <- ECHELLES_ABSOLUES$echelle[match(cles, ECHELLES_ABSOLUES$cle)]; cles[e == e[match(cle, cles)]] }
  message_attendu <- function(rapport, i, cle, id)
    sprintf("condition de remesure (iii) de #542 : rapport %s à la position %d de %s dans %s", rapport, i, partagent(cle), id)
  ecarts <- character(0); decales <- 0L
  for (id in c("R25", "R26")) for (cle in cles) {
    cas <- list(list(r = 11, txt = "11", rang = 5L), list(r = 11, txt = "11", rang = NA_integer_),
                list(r = -11, txt = "11", rang = 5L), list(r = 10.04, txt = "10.04", rang = 5L, u = TRUE))
    for (k in cas) {
      m <- muter(id, cle, k$r, k$rang, unitaire = isTRUE(k$u))
      decales <- decales + m$decale
      d <- defauts_remesure_iii(references = m$refs)
      if (!identical(d, message_attendu(k$txt, m$i, cle, id)))
        ecarts <- c(ecarts, sprintf("%s, %s, rapport %g, rang %s : %s", id, cle, k$r, k$rang, paste(d, collapse = " | ")))
    }
    for (k in list(list(r = 9), list(r = 10, u = TRUE)))
      if (length(defauts_remesure_iii(references = muter(id, cle, k$r, unitaire = isTRUE(k$u))$refs)))
        ecarts <- c(ecarts, sprintf("%s, %s : rapport %g refusé", id, cle, k$r))
  }
  # Le rang dans le vecteur doit différer du rang parmi les éléments S > 0 pour au moins un cas (sinon la position
  # rapportée ne distinguerait pas le vecteur du sous-ensemble S > 0).
  if (decales == 0L) ecarts <- c(ecarts, "aucun cas où le rang dans le vecteur diffère du rang parmi les éléments S > 0")
  inf <- defauts_remesure_iii(references = muter("R25", cles[1L], NULL, valeur = NA_real_)$refs)
  if (length(inf) != 2L || !all(grepl("rapport Inf à la position", inf, fixed = TRUE))) ecarts <- c(ecarts, "après NA non relevé comme rapport Inf")
  sans <- REFERENCES_LUES["R25"]; av <- joindre(dirname_chemin(rapports_remesure_iii(references = sans)$chemin[1L]), "esperance_vie_complete_apres")
  sans[["R25"]]$valeurs[[av]] <- NULL; sans[["R25"]]$types <- sans[["R25"]]$types[names(sans[["R25"]]$types) != av]
  sa <- defauts_remesure_iii(references = sans)
  if (length(sa) != 2L || !all(grepl("doubles de la longueur", sa, fixed = TRUE))) ecarts <- c(ecarts, "colonne soeur absente non relevée")
  if (length(ecarts)) ecarts else TRUE
})
# Constat hors plateforme de référence (annotation du 26/11/2026, (f) 2) :
# invariants de CONSTATS_HORS_PLATEFORME, dont la complétude pour R16 et R17.
defauts_constats <- function(constats = CONSTATS_HORS_PLATEFORME, references = REFERENCES_LUES,
                             hors_table = VALIDATION_HORS_TABLE_LISSEE) {
  if (!is.data.frame(constats) || !identical(names(constats), c("plan", "chemin")) ||
      !identical(vapply(constats, typeof, ""), c(plan = "character", chemin = "character")))
    return("table : data.frame de colonnes plan et chemin (character) exigé")
  d <- character(0)
  inconnus <- setdiff(constats$plan, names(plans_reference()))
  if (length(inconnus)) d <- c(d, sprintf("plan %s hors de plans_reference()", inconnus))
  if (anyDuplicated(constats)) d <- c(d, "ligne (plan, chemin) répétée")
  for (i in seq_len(nrow(constats))) {
    r <- references[[constats$plan[i]]]
    # Plan de SANS_REFERENCE sans fichier : le chemin se contrôle à la création
    # du fichier (retrait de SANS_REFERENCE), pas avant.
    if (is.null(r) && constats$plan[i] %in% names(SANS_REFERENCE)) next
    if (is.null(r) || !identical(unname(r$types[constats$chemin[i]]), "double"))
      d <- c(d, sprintf("%s : %s n'est pas un chemin double du fichier du plan", constats$plan[i], constats$chemin[i]))
  }
  for (id in c("R16", "R17")) {
    r <- references[[id]]
    if (is.null(r)) { d <- c(d, sprintf("%s : référence absente", id)); next }
    ch <- names(r$types)[r$types == "double" & startsWith(names(r$types), "etapes/validation/")]
    finis <- ch[vapply(ch, function(c_) any(is.finite(r$valeurs[[c_]])), NA)]
    non_classes <- setdiff(finis, c(constats$chemin[constats$plan == id], hors_table))
    if (length(non_classes))
      d <- c(d, sprintf("%s : double fini de etapes/validation/ ni déclaré ni indépendant de la table lissée : %s", id, non_classes))
  }
  d
}
verifier("CONSTATS_HORS_PLATEFORME : plans de plans_reference(), chemins double du fichier de leur plan, complétude pour R16 et R17 (tout double fini de etapes/validation/ déclaré ou dans VALIDATION_HORS_TABLE_LISSEE) (ADR 0009, annotation du 26/11/2026, (f) 2)", {
  d <- defauts_constats()
  if (length(d)) d else TRUE
})
verifier("CONSTATS_HORS_PLATEFORME : plans R15 à R21, R25, R26, R35 et R36, cinquante-huit lignes (4, 11, 11, 4, 4, 4, 4, 4, 4, 4, 4), chemins de R16 et R17 identiques, chemins de R15, R18, R19, R20, R21, R25, R26, R35 et R36 identiques (#430, #431, #433, #450, #530, #644, #531) ; VALIDATION_HORS_TABLE_LISSEE : douze chemins (#667), disjoints des déclarés (ADR 0009, annotation du 26/11/2026, (f) 2)", {
  n <- table(CONSTATS_HORS_PLATEFORME$plan)
  if (nrow(CONSTATS_HORS_PLATEFORME) != 58L ||
      !identical(names(n), c("R15", "R16", "R17", "R18", "R19", "R20", "R21", "R25", "R26", "R35", "R36")) ||
      !identical(as.integer(n), c(4L, 11L, 11L, 4L, 4L, 4L, 4L, 4L, 4L, 4L, 4L)))
    sprintf("%d ligne(s), plans %s", nrow(CONSTATS_HORS_PLATEFORME), paste(names(n), n, collapse = ", "))
  else if (!identical(CONSTATS_HORS_PLATEFORME$chemin[CONSTATS_HORS_PLATEFORME$plan == "R16"],
                      CONSTATS_HORS_PLATEFORME$chemin[CONSTATS_HORS_PLATEFORME$plan == "R17"]))
    "chemins de R16 et de R17 différents"
  else if (!all(vapply(c("R18", "R19", "R20", "R21", "R25", "R26", "R35", "R36"), function(id)
             identical(CONSTATS_HORS_PLATEFORME$chemin[CONSTATS_HORS_PLATEFORME$plan == "R15"],
                       CONSTATS_HORS_PLATEFORME$chemin[CONSTATS_HORS_PLATEFORME$plan == id]), NA)))
    "chemins de R15 et de R18, R19, R20, R21, R25, R26, R35 ou R36 différents"
  else if (length(VALIDATION_HORS_TABLE_LISSEE) != 12L || anyDuplicated(VALIDATION_HORS_TABLE_LISSEE) ||
           length(intersect(VALIDATION_HORS_TABLE_LISSEE, CONSTATS_HORS_PLATEFORME$chemin)))
    "VALIDATION_HORS_TABLE_LISSEE : douze chemins distincts, disjoints des chemins déclarés, attendus"
  else TRUE
})
verifier("CONSTATS_HORS_PLATEFORME, témoins : chemin absent, chemin non double, plan inconnu, double fini nouveau non classé de la validation de R16 -> défauts", {
  avec <- function(plan, chemin) rbind(CONSTATS_HORS_PLATEFORME, data.frame(plan = plan, chemin = chemin, stringsAsFactors = FALSE))
  r16 <- REFERENCES_LUES[["R16"]]
  nouveau <- "etapes/validation/resultat/cellules/grandeur_nouvelle"
  r16$types[[nouveau]] <- "double"; r16$valeurs[[nouveau]] <- c(1, NA)
  refs <- REFERENCES_LUES; refs[["R16"]] <- r16
  d1 <- defauts_constats(avec("R16", "etapes/validation/resultat/cellules/inexistant"))
  d2 <- defauts_constats(avec("R16", "etapes/validation/resultat/cellules/etat"))
  d3 <- defauts_constats(avec("R99", "etapes/validation/resultat/cellules/qx_table"))
  d4 <- defauts_constats(references = refs)
  d5 <- defauts_constats(hors_table = VALIDATION_HORS_TABLE_LISSEE[-1L])
  length(d1) == 1L && length(d2) == 1L && length(d3) == 2L && length(d4) == 1L && grepl(nouveau, d4, fixed = TRUE) &&
    length(d5) == 2L && all(grepl(VALIDATION_HORS_TABLE_LISSEE[1L], d5, fixed = TRUE))
})
# Contrôle des types des dénombrements (ADR 0009, point 9.6, (f) ; #199, M396,
# Q6) : tout chemin dont le dernier segment (nom de colonne ou de
# diagnostic, jamais un nom de table) est nommé comme un dénombrement est
# integer, dans chaque plan de référence, sauf la liste fermée
# EXCEPTIONS_DENOMBREMENT, dont chaque exception est annotée à l'ADR 0009.
MOTIF_DENOMBREMENT <- "^(observes|evenements.*|cellules.*|lignes.*|tetes.*|tirages_effectues|runs|positifs|negatifs)$"
EXCEPTIONS_DENOMBREMENT <- c(
  # (c) 1 : somme d'événements de cellules exclues, non gardées (M396, Q3 (b)).
  "etapes/donnees/diagnostics/releves/poids_exclusions/evenements",
  # Étape comparaison (#524 ; R23, R24 ; étape (R) de B58) : noms de grille
  # déclarés (character : « ages_annees_effet », « ages_annees_inventaire »…)
  # et leur écho par ligne de comparaison, non des dénombrements ; nommés
  # comme tels par MOTIF_DENOMBREMENT (cellules.*) ; annotation de l'ADR 0009
  # du 11/12/2026.
  "etapes/comparaison/parametres/cellules_tarif", "etapes/comparaison/parametres/cellules_provisions",
  "fiche/plan/etapes/comparaison/cellules_tarif", "fiche/plan/etapes/comparaison/cellules_provisions",
  "etapes/comparaison/resultat/comparaisons/cellules",
  # Étapes exposition et brut (#627 ; R32 ; étape (R) de B72) : D^w, sommes de
  # montants en double, non des dénombrements ; nommées comme tels par
  # MOTIF_DENOMBREMENT (evenements.*) ; la colonne evenements reste contrôlée.
  "etapes/exposition/resultat/exposition/evenements_ponderes", "etapes/exposition/diagnostics/evenements_ponderes",
  "etapes/brut/resultat/poisson_pondere/evenements_ponderes",
  # Étapes positionnement, fermeture et validation (#632, #633 ; R33 ; étape
  # (R2) de B73) : même nature (D^w en double).
  "etapes/positionnement/resultat/smr_pondere/evenements_ponderes",
  "etapes/positionnement/resultat/cellules_montants/evenements_ponderes",
  "etapes/fermeture/resultat/observations_ages_ponderees/evenements_ponderes",
  "etapes/fermeture/resultat/observations_groupes_ponderees/evenements_ponderes",
  "etapes/validation/resultat/cellules_montants/evenements_ponderes",
  "etapes/validation/resultat/rapport_oa_pondere/evenements_ponderes",
  "etapes/validation/resultat/sous_groupes_ponderes/evenements_ponderes",
  paste0("etapes/", rep(c("positionnement", "validation"), each = 3L), "/diagnostics/evenements_ponderes_",
         c("sans_attendu", "hors_plage", "total")))
denombrements_non_entiers <- function(g) {
  ch <- names(g$types)
  d <- ch[grepl(MOTIF_DENOMBREMENT, sub("^.*/", "", ch)) & !(ch %in% EXCEPTIONS_DENOMBREMENT)]
  d[g$types[d] != "integer"]
}
# Commit préparatoire (1a) de B19 (#223 ; ADR 0017, points 1.5 et 10.1) :
# apparier_table() appelle grille_plage() (module exposition). Ancien corps
# d'apparier_table(), recopié de R/positionnement.R à 993068c (garde d'étape
# retirée, sans effet sur la valeur rendue) : la valeur rendue doit être
# identical() à celle de l'appel du package (identité exacte).
apparier_table_993068c <- function(exposition, segmentation, par_annee, table, plage_ages) {
  cles_seg <- if (length(segmentation))
    do.call(paste, c(unname(as.list(exposition[segmentation])), list(sep = "\r"))) else rep("", nrow(exposition))
  premiers <- !duplicated(cles_seg)
  segments <- exposition[premiers, segmentation, drop = FALSE]
  rownames(segments) <- NULL
  g_expo <- match(cles_seg, cles_seg[premiers])
  n_seg <- sum(premiers)
  ages <- seq(as.integer(plage_ages[1L]), as.integer(plage_ages[2L]))
  annees <- if (isTRUE(par_annee)) sort(unique(exposition$annee)) else NA_integer_
  n_age <- length(ages); n_an <- length(annees)
  n <- n_seg * n_age * n_an
  g <- rep(seq_len(n_seg), each = n_age * n_an)
  cellules <- segments[g, , drop = FALSE]
  rownames(cellules) <- NULL
  cellules$age <- rep(rep(ages, each = n_an), times = n_seg)
  if (isTRUE(par_annee)) cellules$annee <- as.integer(rep(annees, times = n_seg * n_age))
  dans <- exposition$age >= plage_ages[1L] & exposition$age <= plage_ages[2L]
  i <- ((g_expo[dans] - 1) * n_age + (exposition$age[dans] - ages[1L])) * n_an +
    (if (isTRUE(par_annee)) match(exposition$annee[dans], annees) else 1)
  Ec <- numeric(n); D <- integer(n)
  Ec[i] <- exposition$exposition_centrale[dans]
  D[i] <- exposition$evenements[dans]
  cellules$exposition_centrale <- Ec
  cellules$evenements <- D
  sexes <- unique(table$sexe)
  ensemble <- identical(sexes, "ensemble")
  sexe_cle <- if (ensemble || !("sexe" %in% segmentation)) rep("ensemble", n) else as.character(cellules$sexe)
  k <- match(paste(sexe_cle, cellules$age, sep = "\r"), paste(table$sexe, table$age, sep = "\r"))
  cellules$qx_table <- table$qx[k]
  list(cellules = cellules, segment = g,
       hors_plage = list(cellules = sum(!dans), evenements = sum(as.numeric(exposition$evenements[!dans])),
                         exposition = sum(exposition$exposition_centrale[!dans])),
       appariement_sexe = if (!("sexe" %in% segmentation)) "sans_sexe"
                          else if (ensemble) "ensemble_par_sexe" else "par_sexe")
}
# `ligne` de grille_plage() : chaque cellule à ligne non NA a les clés, l'âge
# [, l'année], E^c et D de cette ligne de la table d'exposition ; chaque
# ligne de la plage est désignée une fois ; une cellule sans ligne a E^c = 0
# et D = 0. TRUE ou le texte de l'écart.
controler_ligne_grille <- function(gr, ex, cles, par_annee, plage) {
  l <- gr$ligne; c_ <- gr$cellules; a <- !is.na(l)
  dans <- which(ex$age >= plage[1L] & ex$age <= plage[2L])
  colonnes <- c(cles, "age", if (isTRUE(par_annee)) "annee", "exposition_centrale", "evenements")
  if (!is.integer(l) || length(l) != nrow(c_)) "ligne : integer de la longueur de la grille attendu"
  else if (!identical(sort(l[a]), dans)) "lignes désignées différentes des lignes de la plage"
  else if (!isTRUE(all.equal(c_[a, colonnes], ex[l[a], colonnes], check.attributes = FALSE)) ||
           !identical(c_$exposition_centrale[a], ex$exposition_centrale[l[a]]) ||
           !identical(c_$evenements[a], ex$evenements[l[a]])) "cellule différente de sa ligne d'exposition"
  else if (any(c_$exposition_centrale[!a] != 0) || any(c_$evenements[!a] != 0L)) "cellule sans ligne non nulle"
  else TRUE
}
# Contrat de la table construite (ADR 0017, point 1.2) : table_construite()
# lève une erreur de programmation (stop(), pas un refus) sur chaque
# violation, appliquée à la table positionnée d'une construction. TRUE ou le
# texte de l'écart.
controler_violations_table_construite <- function(x, segmentation) {
  et <- x$etapes
  tp <- et$positionnement$resultat$table_positionnee
  essai <- function(t) {
    et$positionnement$resultat$table_positionnee <- t
    tryCatch({ tablexp:::table_construite(et, segmentation, "positionnement"); "aucune erreur" },
             refus_tablexp = function(r) "refus au lieu d'une erreur de programmation",
             error = function(e) if (grepl("erreur de programmation", conditionMessage(e), fixed = TRUE)) "erreur"
                                 else conditionMessage(e))
  }
  attr_en_trop <- tp; attr(attr_en_trop, "source") <- "x"
  age_double <- tp; age_double$age <- as.double(age_double$age)
  qx_15 <- tp; qx_15$qx[1L] <- 1.5
  qx_na <- tp; qx_na$qx[1L] <- NA_real_
  incomplet <- tp[-nrow(tp), , drop = FALSE]
  avec_annee <- tp; avec_annee$annee <- 2020L
  cas <- list(colonne_qx_absente = tp[setdiff(names(tp), "qx")], colonne_age_absente = tp[setdiff(names(tp), "age")],
              colonne_etat_absente = tp[setdiff(names(tp), "etat")], age_double = age_double, qx_1_5 = qx_15,
              qx_na = qx_na, segment_incomplet = incomplet, colonne_annee = avec_annee,
              attribut_en_trop = attr_en_trop)
  if (length(segmentation)) cas$cle_absente <- tp[setdiff(names(tp), segmentation[1L])]
  v <- vapply(cas, essai, "")
  if (all(v == "erreur")) TRUE else paste(sprintf("%s : %s", names(v)[v != "erreur"], v[v != "erreur"]), collapse = " ; ")
}
aplatis <- list()
# Objets construits des plans des invariants entre références de B59 (R25 à
# R27 contre leurs parents ; après T79), gardés tels quels : écrits quand R25
# à R27 étaient dans SANS_REFERENCE.
PLANS_INVARIANTS_B59 <- c("R18", "R21", "R23", "R25", "R26", "R27")
objets_b59 <- list()
# Objets construits des plans des invariants entre références de B65 (R28 et
# R29 contre R10 et entre eux ; #588, #589), écrits quand R28 et R29 étaient
# dans SANS_REFERENCE.
PLANS_INVARIANTS_B65 <- c("R10", "R28", "R29")
objets_b65 <- list()
# Objets construits de R30 et de R31 (#190), comparés après la boucle.
objets_b70 <- list()
# Objets construits de R1 et de R32 (#627), comparés après la boucle.
objets_b72 <- list()
# Objet construit de R33 (#632, #633), comparé après la boucle à R32 et à R10
# (objets_b65).
objets_b73 <- list()
# Objets construits de R34 et de R35 (#644), comparés après la boucle à R30 et à
# R18 (objets_b70, objets_b59).
objets_b75 <- list()
# Objet construit de R36 (#531), comparé après la boucle à R35 (objets_b75).
objets_b76 <- list()
# Relevé de la plateforme d'exécution, une fois (ADR 0009, annotation du
# 26/11/2026, (f) 3) ; régime et comparaison de chaque plan.
PLATEFORME <- identifiant_plateforme(RACINE)
REGIMES <- list(); COMPARAISONS <- list()
# Comparaison de l'objet aplati `g` du plan `p` à son fichier commité, pour les
# plans de construction et de suivi (#661) : régime, impression, puis échec attendu
# (SANS_REFERENCE, fichier absent) ou controler_plan(), transitions comprises.
# `entree_p` : entrée du plan, pour la garde 3.2.
juger_plan <- function(p, g, entree_p) {
  id <- p$identifiant
  # Régime de comparaison du plan (ADR 0009, annotation du 26/11/2026, (f) 3
  # et 5) : calculé une fois, d'après les lignes « plateforme : » de l'en-tête
  # du fichier commité et le relevé de la plateforme d'exécution ; en régime
  # de constat, les chemins du plan de CONSTATS_HORS_PLATEFORME sont passés à
  # la comparaison ordinaire et, sous transition, à seul_ecart().
  f_p <- file.path(DOSSIER_REFERENCES, paste0(id, ".tsv"))
  regime_p <- if (file.exists(f_p)) regime_comparaison(PLATEFORME, lire_reference(f_p)$entete)
              else list(regime = "strict", raison = "fichier de référence absent", mixte = FALSE)
  REGIMES[[id]] <<- regime_p$regime
  constats_p <- if (identical(regime_p$regime, "constat"))
    CONSTATS_HORS_PLATEFORME$chemin[CONSTATS_HORS_PLATEFORME$plan == id] else character(0)
  comparer_au_fichier <- function(id, g) {
    f <- file.path(DOSSIER_REFERENCES, paste0(id, ".tsv"))
    if (!file.exists(f)) return(sprintf("fichier de référence absent : tests/reference/%s.tsv", id))
    r <- comparer_references(lire_reference(f), g, constats = constats_p)
    COMPARAISONS[[id]] <<- r
    cat(imprimer_comparaison(r, sprintf("  -- %s : tests/reference/%s.tsv contre l'objet recalcul\u00e9 (r\u00e9gime du plan : %s ; %s%s)", id, id,
                                        regime_p$regime, regime_p$raison,
                                        if (isTRUE(regime_p$mixte)) " ; mention : r\u00e9gime strict, aucun \u00e9chec nouveau" else "")), sep = "\n")
    if (r$ok) TRUE else sprintf("comparaison en échec (%d écart(s) structurel(s), %d grandeur(s) en écart ou sans tolérance%s)",
                                length(r$structure), sum(!(r$grandeurs$verdict %in% c("identique", VERDICT_CONSTAT) |
                                                           grepl("^sous tol", r$grandeurs$verdict, useBytes = TRUE))),
                                if (r$entree$differente) ", entrée différente" else "")
  }
  nom <- sprintf("%s (%s) : comparaison \u00e0 tests/reference/%s.tsv", id, p$description, id)
  present <- file.exists(file.path(DOSSIER_REFERENCES, paste0(id, ".tsv")))
  # Échec attendu seulement si le fichier est absent : un plan encore listé
  # dont le fichier existe échoue (marque à retirer ; la comparaison devient
  # alors un test ordinaire).
  if (id %in% names(SANS_REFERENCE) && !present) echec_attendu(nom, SANS_REFERENCE[[id]], comparer_au_fichier(id, g))
  else if (id %in% names(SANS_REFERENCE))
    verifier(nom, sprintf("tests/reference/%s.tsv existe : retirer %s de SANS_REFERENCE", id, id))
  else controler_plan(id, nom, lire_reference(file.path(DOSSIER_REFERENCES, paste0(id, ".tsv"))), g,
                      comparer_au_fichier(id, g), TRANSITIONS_EN_COURS, entree_p$donnees, entree_p$roles, constats_p)
}
for (p in plans_reference()) {
  id <- p$identifiant
  entree_p <- entrees_ref[[p$entree]]
  x_ref <- construire_table(entree_p$donnees, entree_p$roles, p$plan, tables_reference = tables_du_plan(p))
  if (id %in% PLANS_INVARIANTS_B59) objets_b59[[id]] <- x_ref
  if (id %in% PLANS_INVARIANTS_B65) objets_b65[[id]] <- x_ref
  if (id %in% c("R30", "R31")) objets_b70[[id]] <- x_ref
  if (id %in% c("R1", "R32")) objets_b72[[id]] <- x_ref
  if (id == "R33") objets_b73[[id]] <- x_ref
  if (id %in% c("R34", "R35")) objets_b75[[id]] <- x_ref
  if (id == "R36") objets_b76[[id]] <- x_ref
  verifier(sprintf("%s : empreinte du résultat égale à celle de l'oracle d'avant #71 (écrivains des entiers et des dates par une chaîne par ligne)", id),
           grepl("^[0-9a-f]{32}$", x_ref$fiche$empreintes$resultat) &&
             identical(x_ref$fiche$empreintes$resultat, oracle_empreinte_resultat(x_ref)))
  # Formes lues par le suivi d'expérience (#658 ; ADR 0029, points 2.5 et 15) :
  # le relevé figé lui-même est dans tests/unitaires/test_suivi.R.
  if (!is.null(x_ref$table))
    verifier(sprintf("%s : chemins lus par suivre_experience() présents et de la forme attendue (lire_construction_suivie(), aucun refus)", id),
             identical(names(tablexp:::lire_construction_suivie(x_ref)), names(tablexp:::CHEMINS_CONSTRUCTION_SUIVIE)))
  # Rejeu outillé de la fiche écrite puis relue (#86, critère 4 ; identité
  # exacte hors execution ; verdicts des témoins, valeur calculée à la main).
  # Ligne 16 (temoin_catalogue, #267) : « identique », statut « comparaison
  # exacte » ; R23, R24 (#524) et R27 (#529) portent quatre tables de statut
  # embarquee (TGH05, TGF05, Table unique 2024, TH 00-02), R28 et R29 (#588,
  # #589) une seule (TD 88-90, clé td), relues par leur nom dans le package
  # installé : le rejeu ne reçoit que les autres (tables_du_rejeu(), NULL pour
  # R28 et R29 ; la réception d'une table embarquée est refusée, ADR 0015) ;
  # les autres plans n'en portent aucune ; le cas R10 sur TV 88-90 est couvert
  # par le bloc qui suit la boucle (#303).
  verifier(sprintf("%s : rejouer_fiche() sur la fiche écrite puis relue, identical() hors execution, témoins 10 à 14 et 16 « identique » (16 : « comparaison exacte »), 15 « non vérifiée »", id), {
    r <- rejouer_fiche(entree_p$donnees, lire_fiche(ecrire_fiche(x_ref$fiche)), tables_reference = tables_du_rejeu(p))
    identical(sans_execution(r$construction), sans_execution(x_ref)) &&
      identical(r$bilan$verdict[10:16], c(rep("identique", 5L), "non v\u00e9rifi\u00e9e", "identique")) &&
      identical(r$bilan$controle[16L], "temoin_catalogue") && identical(r$bilan$statut[16L], "comparaison exacte")
  })
  # Rapport figé (#87, U24, U25) : contrôles du document ; taille (octets) et
  # durée du rendu imprimées (constat, sans seuil ; critère 7 de #87).
  t_rapport <- system.time(o_rapport <- ecrire_rapport(x_ref))[["elapsed"]]
  cat(sprintf("  -- %s : rapport figé, %d octets, rendu en %.2f s\n", id, length(o_rapport), t_rapport))
  verifier(sprintf("%s : rapport figé (U24) : sections et nav, cellules décimales en %%.17g, textes fixes, section brut", id), {
    l <- strsplit(rawToChar(o_rapport), "\n", fixed = TRUE)[[1L]]
    Encoding(l) <- "UTF-8"
    controler_rapport_fige(x_ref, l, id)
  })
  # Mention zone_fermee_best_estimate du rapport figé (#541 ; ADR 0020, point
  # 11.3 ; M965), sur l'objet construit : la valeur du drapeau
  # fiche/validite_usage/mention_best_estimate_zone_fermee est comparée à la
  # référence régénérée (R1 à R29 : TRUE pour R25 et R27, seuls plans dont
  # l'usage déclaré comprend best_estimate, tous deux à table finale fermée ;
  # FALSE ailleurs) ; la référence ne porte pas le rapport : la mention de la
  # section table_finale est exigée ici, une fois sous le drapeau TRUE lu dans
  # la référence commitée (REFERENCES_LUES, lue une fois en tête de batterie),
  # absente sous FALSE (garde recâblée sur la référence à la clôture de la
  # transition, étape (R) de B60). Plan de SANS_REFERENCE sans fichier (R28,
  # R29 ; #588, #589 ; R36, #531) : drapeau lu sur l'objet construit, jusqu'à la création
  # de son fichier.
  verifier(sprintf("%s : mention zone_fermee_best_estimate du rapport figé (#541) : une fois sous le drapeau TRUE de la référence (R25, R27, R36 ; zone fermée présente ; R36 : texte de la marge par quantile, #531), absente sous FALSE", id), {
    attendu <- if (is.null(REFERENCES_LUES[[id]]) && id %in% names(SANS_REFERENCE))
      x_ref$fiche$validite_usage$mention_best_estimate_zone_fermee
    else REFERENCES_LUES[[id]]$valeurs[["fiche/validite_usage/mention_best_estimate_zone_fermee"]]
    l <- strsplit(rawToChar(o_rapport), "\n", fixed = TRUE)[[1L]]
    Encoding(l) <- "UTF-8"
    m <- paste0("<p>", tablexp:::echapper_html(tablexp:::mention_marge(x_ref, tablexp:::MENTIONS_RAPPORT, "zone_fermee_best_estimate")), "</p>")
    ecarts <- c(
      if (!identical(attendu, id %in% c("R25", "R27", "R36"))) "drapeau de la référence",
      if (isTRUE(attendu) && is.null(x_ref$table$zone_fermee)) "zone fermée absente",
      if (sum(l == m) != as.integer(isTRUE(attendu))) sprintf("mention écrite %d fois", sum(l == m)))
    if (length(ecarts)) paste(ecarts, collapse = ", ") else TRUE
  })
  verifier(sprintf("%s : ligne « # rejeu » de la fiche écrite égale à TEXTE_REJEU_FICHE (U25)", id), {
    l <- strsplit(rawToChar(ecrire_fiche(x_ref$fiche)), "\n", fixed = TRUE)[[1L]]
    Encoding(l) <- "UTF-8"
    identical(l[startsWith(l, "# rejeu : ")], paste0("# rejeu : ", tablexp:::TEXTE_REJEU_FICHE))
  })
  # Garde exacte des q recopiés (étape P4 de B59, Q-A1 ; avis d'actuary) :
  # comparaison/resultat/qx/qx_comparaison est en classe 1e-12 dans TOLERANCES ;
  # ses lignes recopiées restent identical() à leur source
  # (garde_qx_imprimes(), tests/reference/outils_reference.R) : lignes d'état
  # imprimee (sous les deux lectures) au q de la table lue, lignes de
  # conjonction à la ligne source de l'extremum. Décomptes exigés, comptés
  # sans lire etat_comparaison (le critère de la garde) : lignes imprimee
  # gardées = lignes de porteur table_comparaison à q fini sous la lecture
  # imprimee, plus celles de la lecture fermee dont l'âge lu (age_lu, ou
  # l'âge) est inférieur à l'âge de raccordement de la table fermée
  # (élément fermetures) ; lignes de conjonction gardées = lignes de
  # conjonction à q fini (1027 et 165 pour R23 et R24, remesurés ; R27,
  # plan définitif, âge de fin 125 de la table importée de R8 : 1324 lignes
  # imprimee, dont 297 sous la lecture fermee, et 165 lignes de conjonction,
  # remesurés à l'étape (R) de B59). Témoins d'un ulp : sur une ligne
  # de conjonction, puis sur sa ligne source seule, relevés. Plans qui portent
  # l'étape comparaison (R23, R24, R27 ; R27 exercée dès son entrée dans
  # plans_reference(), avec ou sans fichier : la garde lit l'objet construit).
  if (!is.null(x_ref$etapes$comparaison))
    verifier(sprintf("%s : garde exacte des q recopiés dans comparaison/resultat/qx (lignes imprimee au q de la table lue à age_lu, lignes de conjonction à leur ligne source ; décomptes ; témoins d'un ulp relevés) (qx_comparaison en 1e-12 ; étape P4 de B59, Q-A1)", id), {
      q <- x_ref$etapes$comparaison$resultat$qx
      tb <- tables_du_plan(p)
      r <- garde_qx_imprimes(q, tb)
      fe <- x_ref$etapes$comparaison$resultat$fermetures
      a_lu <- ifelse(is.na(q$age_lu), q$age, q$age_lu)
      x_r <- if (is.null(fe)) rep(NA_integer_, nrow(q))
             else fe$age_raccordement[match(paste(q$table, q$sexe_table), paste(fe$table, fe$sexe_table))]
      n_imp <- sum(q$porteur == "table_comparaison" & is.finite(q$qx_comparaison) &
                   (q$lecture == "imprimee" | (q$lecture == "fermee" & a_lu < x_r) %in% TRUE))
      conj <- which(q$porteur == "conjonction" & is.finite(q$qx_comparaison))
      un_ulp <- function(i) { d <- q; d$qx_comparaison[i] <- d$qx_comparaison[i] * (1 + 2^-52); d }
      if (!isTRUE(r)) return(r)
      if (!identical(attr(r, "lignes"), n_imp) || n_imp == 0L)
        return(sprintf("lignes imprimee gardées : %d au lieu de %d", attr(r, "lignes"), n_imp))
      if (!identical(attr(r, "lignes_conjonction"), length(conj)))
        return(sprintf("lignes de conjonction gardées : %d au lieu de %d", attr(r, "lignes_conjonction"), length(conj)))
      if (!length(conj)) return("aucune ligne de conjonction à q fini (témoins sans objet)")
      c1 <- conj[1L]
      s1 <- which(q$porteur == "table_comparaison" & q$lecture == "imprimee" & q$comparaison == q$comparaison[c1] &
                  q$age == q$age[c1] & q$table %in% q$table_extremum[c1] & q$sexe_table %in% q$sexe_table_extremum[c1] &
                  q$decalages %in% q$decalages_extremum[c1] &
                  ((is.na(q$generation) & is.na(q$generation[c1])) | q$generation %in% q$generation[c1]))
      if (length(s1) != 1L) return(sprintf("témoin : %d ligne(s) source", length(s1)))
      if (isTRUE(garde_qx_imprimes(un_ulp(c1), tb))) return("témoin : un ulp sur une ligne de conjonction non relevé")
      if (isTRUE(garde_qx_imprimes(un_ulp(s1), tb))) return("témoin : un ulp sur la ligne source seule non relevé")
      TRUE
    })
  g <- tryCatch(aplatir_construction(x_ref), refus_reference = function(e) e)
  verifier(sprintf("%s : aplatissement sans refus d'écriture", id),
           if (inherits(g, "refus_reference")) conditionMessage(g) else TRUE)
  if (inherits(g, "refus_reference")) next
  aplatis[[id]] <- g
  # Règle de complétude (point 3.4), avant toute création : un double sans
  # classe ferait échouer le workflow de création (critère de #32).
  verifier(sprintf("%s : aucun double sans classe de tolérance dans l'objet aplati (point 3.4)", id), {
    sans <- doubles_sans_tolerance(g)
    if (length(sans)) paste("sans tolérance :", paste(utils::head(sans, 5L), collapse = ", ")) else TRUE
  })
  # Invariants de structure de TOLERANCES (#175 ; point 3.4, seconde annotation,
  # (a)), pour tous les plans : (b) tout double d'une étape (etapes/<e>/ ou
  # fiche/plan/etapes/<e>/) n'est classé que par des clés qui commencent par
  # <e>/ ; (c) tout double de la fiche hors fiche/plan/etapes/ n'est classé que
  # par des clés qui commencent par fiche/ ; (d) aucun chemin n'est classé par
  # deux clés. Une étape nouvelle (#167, #168) ne peut ainsi hériter la classe
  # d'une colonne homonyme d'une autre étape, ni d'une clé nue.
  # Limite connue (audit de #175, constat mineur), levée pour table/ par
  # l'invariant (e) (#430 ; spécification d'actuary-approfondi, T43) : tout
  # double de la table finale (table/…) n'est classé que par des clés qui
  # commencent par table/. Un double de premier niveau sous avertissements/
  # resterait sans invariant (aucun dans R1 à R17).
  verifier(sprintf("%s : tout double d'une étape est classé par des clés qui commencent par l'étape (point 3.4)", id), {
    d <- names(g$types)[g$types == "double"]
    mal <- doubles_etape_mal_classes(d)
    if (!any(grepl(REGEX_CHEMIN_ETAPE, d))) "aucun double d'étape trouvé"
    else if (length(mal)) paste("clé non qualifiée par l'étape :", paste(utils::head(mal, 5L), collapse = ", "))
    else TRUE
  })
  verifier(sprintf("%s : tout double de la fiche hors fiche/plan/etapes/ est classé par des clés qui commencent par fiche/ (point 3.4)", id), {
    d <- names(g$types)[g$types == "double"]
    mal <- doubles_fiche_mal_classes(d)
    if (!any(startsWith(d, "fiche/") & !grepl(REGEX_CHEMIN_ETAPE, d))) "aucun double de fiche trouvé"
    else if (length(mal)) paste("clé non qualifiée par fiche/ :", paste(utils::head(mal, 5L), collapse = ", "))
    else TRUE
  })
  verifier(sprintf("%s : (e) tout double de la table finale (table/) est classé par des clés qui commencent par table/ (#430, T43)", id), {
    d <- names(g$types)[g$types == "double"]
    mal <- doubles_table_mal_classes(d)
    if (length(mal)) paste("clé non qualifiée par table/ :", paste(utils::head(mal, 5L), collapse = ", ")) else TRUE
  })
  verifier(sprintf("%s : aucun chemin classé par deux clés", id), {
    conflit <- doubles_multi_cles(names(g$types)[g$types == "double"])
    if (length(conflit)) paste("classé par plusieurs clés :", paste(utils::head(conflit, 5L), collapse = ", ")) else TRUE
  })
  verifier(sprintf("%s : tout chemin nommé comme un dénombrement est integer, hors EXCEPTIONS_DENOMBREMENT (ADR 0009, point 9.6, (f) ; #199)", id), {
    mal <- denombrements_non_entiers(g)
    if (length(mal)) paste("dénombrement non integer :", paste(sprintf("%s (%s)", mal, g$types[mal]), collapse = ", "))
    else TRUE
  })
  # T178.3 (#178 ; spécification (0'), M361) : aucun sous-groupe de R8, R9,
  # R10 ne dépasse N_MAX_PRODUITS_CONVOLUTION ; les trois colonnes des p
  # asymptotiques sont entièrement NA (valeurs des ajouts de la transition
  # #178, que l'alignement ne contrôle pas).
  if (id %in% c("R8", "R9", "R10")) verifier(sprintf("%s : T178.3 colonnes p_*_asymptotique des sous-groupes de la validation entièrement NA, aucun état convolution_au_dela_n_max (#178)", id), {
    sg <- x_ref$etapes$validation$resultat$sous_groupes
    a <- c("p_inferieure_asymptotique", "p_superieure_asymptotique", "p_centrale_asymptotique")
    if (!all(a %in% names(sg))) "colonnes absentes"
    else if (!all(vapply(sg[a], function(v) is.double(v) && all(is.na(v)), NA))) "valeurs non NA"
    else if (any(sg$etat == "convolution_au_dela_n_max")) "état convolution_au_dela_n_max"
    else TRUE
  })
  # #218 (critère 2 de l'issue, C4 du § 1.33) : theta_80 de R11 et R12 égaux
  # aux valeurs remesurées par actuary-approfondi (commentaire 7012205013 ;
  # étai du corps de #218 à la cinquième décimale), à 5e-7 près (sixième
  # décimale) ; recalcul indépendant du moteur à partir de la table
  # d'exposition (cellules d'âge de la plage 20-90, segments sexe ; strates
  # informatives D_.c > 0 et deux segments exposés ; V complète,
  # pseudo-inverse de Moore-Penrose par svd() ; lambda_80 par uniroot sur
  # pchisq ; racines par uniroot) : |lambda(theta_80) / lambda_80 - 1| <= 1e-8
  # et theta_80 égal à la racine indépendante à 1e-8 en relatif ; tous les
  # états produite ; aucun signal ecart_minimal_detectable.
  if (id %in% c("R11", "R12")) verifier(sprintf("%s : #218 theta_80 (C4 : valeurs d'actuary-approfondi à 5e-7 ; recalcul indépendant à 1e-8 à partir de la table d'exposition), états produite, aucun signal", id), local({
    # local() : les noms ci-dessous (g, D, E, k…) ne doivent pas masquer ceux
    # de la boucle des plans.
    em <- x_ref$etapes$homogeneite$resultat$ecart_minimal
    attendu <- list(R11 = c(1.090574, 1.090240, 0.917229, 0.916948), R12 = c(1.035880, 1.035860, 0.965381, 0.965363))[[id]]
    ex <- x_ref$etapes$exposition$resultat$exposition
    ex <- ex[ex$age >= 20 & ex$age <= 90, ]
    ages <- sort(unique(ex$age)); segs <- em$sexe
    E <- D <- matrix(0, length(segs), length(ages))
    ij <- cbind(match(ex$sexe, segs), match(ex$age, ages))
    E[ij] <- ex$exposition_centrale; D[ij] <- ex$evenements
    Dc <- colSums(D); inf <- Dc > 0 & colSums(E > 0) >= 2
    V <- matrix(0, length(segs), length(segs))
    for (k in which(inf)) { pk <- E[, k] / sum(E[, k]); V <- V + Dc[k] * (diag(pk) - tcrossprod(pk)) }
    sv <- svd(V); g <- sv$d > max(sv$d) * 1e-12
    Vp <- sv$v[, g, drop = FALSE] %*% (t(sv$u[, g, drop = FALSE]) / sv$d[g])
    ddl <- sum(g); q <- stats::qchisq(0.95, ddl)
    l80 <- stats::uniroot(function(l) stats::pchisq(q, ddl, ncp = l, lower.tail = FALSE) - 0.80, c(0, 100), tol = 1e-13)$root
    lam <- function(s, th) {
      de <- numeric(length(segs))
      for (k in which(inf)) { pk <- E[, k] / sum(E[, k]); w <- rep(1, length(segs)); w[s] <- th
        de <- de + Dc[k] * (pk * w / sum(pk * w) - pk) }
      drop(crossprod(de, Vp %*% de))
    }
    obt <- c(em$theta_80_superieur, em$theta_80_inferieur)
    seg_br <- rep(seq_along(segs), 2L)
    rel <- vapply(seq_along(obt), function(i) lam(seg_br[i], obt[i]) / l80 - 1, 0)
    rac <- vapply(seq_along(obt), function(i) {
      bornes <- if (i <= length(segs)) c(1, 2) else c(0.5, 1)
      stats::uniroot(function(th) lam(seg_br[i], th) - l80, bornes, tol = 1e-14)$root }, 0)
    if (!all(c(em$etat_superieur, em$etat_inferieur) == "produite")) "états"
    else if (any(abs(obt - attendu) > 5e-7)) paste("C4 :", paste(sprintf("%.7f", obt), collapse = ", "))
    else if (any(abs(rel) > 1e-8)) paste("lambda(theta_80) / lambda_80 - 1 :", paste(sprintf("%.2e", rel), collapse = ", "))
    else if (any(abs(rac / obt - 1) > 1e-8)) paste("racine indépendante :", paste(sprintf("%.10f", rac), collapse = ", "))
    else if ("ecart_minimal_detectable" %in% x_ref$avertissements$code) "signal"
    else TRUE
  }))
  # Commit préparatoire (1a) de B19 (#223 ; ADR 0017, point 10.1), R1 et R4
  # (par année) : apparier_table() sur la grille extraite rend un objet
  # identical() à l'ancien corps (993068c), table de R8, plage 20 à 90 ;
  # `ligne` de grille_plage() indexe la table d'exposition.
  if (id %in% c("R1", "R4")) {
    ex1 <- x_ref$etapes$exposition$resultat$exposition
    pa1 <- x_ref$etapes$exposition$parametres$par_annee
    tv1 <- tables_reference_r8()$tv
    verifier(sprintf("%s : apparier_table() (grille_plage(), module exposition) identical() à l'ancien corps de 993068c (#223, ADR 0017, point 10.1)", id),
             identical(tablexp:::apparier_table(ex1, p$plan$segmentation, pa1, tv1, c(20, 90), "tv", "validation"),
                       apparier_table_993068c(ex1, p$plan$segmentation, pa1, tv1, c(20, 90))))
    verifier(sprintf("%s : grille_plage() : ligne indexe la table d'exposition, cellules sans ligne nulles (#223)", id),
             controler_ligne_grille(tablexp:::grille_plage(ex1, p$plan$segmentation, pa1, c(20, 90)), ex1,
                                    p$plan$segmentation, pa1, c(20, 90)))
  }
  # Table construite (ADR 0017, points 1.2 et 1.5), R10 et R13 : la table
  # positionnée tient le contrat (table_construite() la rend telle quelle,
  # plage du positionnement, ddl_effectifs NULL faute de colonne) ; chaque
  # violation lève une erreur de programmation.
  if (id %in% c("R10", "R13")) {
    verifier(sprintf("%s : table_construite() sur table_positionnee : table rendue identical(), plage_ages du positionnement, ddl_effectifs NULL (#223, ADR 0017, point 1.5)", id), {
      tc <- tablexp:::table_construite(x_ref$etapes, p$plan$segmentation, "positionnement")
      identical(names(tc), c("table", "plage_ages", "ddl_effectifs")) &&
        identical(tc$table, x_ref$etapes$positionnement$resultat$table_positionnee) &&
        identical(tc$plage_ages, p$plan$etapes$positionnement$plage_ages) && is.null(tc$ddl_effectifs)
    })
    verifier(sprintf("%s : table_construite() : colonne absente, age double, qx à 1,5 ou NA, segment incomplet, colonne annee, attribut en trop -> erreur de programmation (#223, ADR 0017, point 1.2)", id),
             controler_violations_table_construite(x_ref, p$plan$segmentation))
  }
  # R14 (#180, C6 à l'échelle de l'entrée de référence) : relevés de la
  # construction de référence égaux aux décomptes de l'attribut simulation
  # de son entrée (P0, E, ES par cause, présents au dernier inventaire) ;
  # aucune construction supplémentaire. R30 (#190) : mêmes décomptes, en
  # contrats.
  if (id %in% c("R14", "R30")) verifier(sprintf("%s : relevés de l'étape donnees égaux aux décomptes de l'attribut simulation de l'entrée (P0, E, ES par cause, présents au dernier inventaire) (C6)", id), {
    r <- x_ref$etapes$donnees$diagnostics$releves
    dc <- attr(entree_p$donnees, "simulation")$forme$decomptes
    if (!identical(r$p0, dc$p0)) "P0 différent"
    else if (!identical(r$entrees, dc$entrees)) "E différent"
    else if (!identical(r$entres_sortis_par_cause[names(dc$entres_sortis)], dc$entres_sortis) ||
             !identical(r$entres_sortis, sum(dc$entres_sortis))) "ES par cause différents"
    else if (!identical(r$inventaires$presents[nrow(r$inventaires)], dc$presents_dernier)) "présents au dernier inventaire différents"
    else TRUE
  })
  # R30 (#190, critère 4 de la spécification, § 9) : décomptes en têtes du
  # simulateur ; sous `milieu`, aucun décès de tête sans fenêtre.
  if (id == "R30") verifier("R30 : tetes, tetes_multi_contrats et tetes_presentes égaux aux décomptes du simulateur ; tetes_deces = décès comptés, aucun décès de tête sans fenêtre (#190, critère 4)", {
    r <- x_ref$etapes$donnees$diagnostics$releves; dg <- x_ref$etapes$exposition$diagnostics
    dc <- attr(entree_p$donnees, "simulation")$forme$decomptes
    ecarts <- c(if (!identical(r$tetes, dc$tetes)) "tetes",
                if (!identical(r$tetes_multi_contrats, dc$tetes_multi_contrats)) "tetes_multi_contrats",
                if (!identical(r$inventaires$tetes_presentes, dc$tetes_presentes)) "tetes_presentes",
                if (!identical(dg$evenements, dc$tetes_deces)) "tetes_deces",
                if (!identical(dg$deces_tetes_sans_fenetre, 0L)) "deces_tetes_sans_fenetre")
    if (length(ecarts)) paste("différents :", paste(ecarts, collapse = ", ")) else TRUE
  })
  # R7 (#32) : Kaplan-Meier sous age_atteint_annee. Σd par cellule des sauts =
  # evenements de la cellule Kaplan-Meier = evenements de l'exposition (même
  # cellules, mêmes effectifs d'événements).
  if (id == "R7") verifier("R7 : Σ des evenements des sauts par cellule = evenements de Kaplan-Meier = evenements de l'exposition (#32)", {
    ex <- x_ref$etapes$exposition$resultat$exposition
    km <- x_ref$etapes$brut$resultat$kaplan_meier
    sa <- x_ref$etapes$brut$resultat$kaplan_meier_sauts
    cle <- function(d) paste(d$sexe, d$age)
    som <- tapply(sa$evenements, cle(sa), sum)
    d_sauts <- unname(ifelse(is.na(som[cle(km)]), 0L, som[cle(km)]))
    if (!identical(cle(km), cle(ex))) "cellules de Kaplan-Meier et de l'exposition différentes"
    else if (!identical(as.integer(d_sauts), km$evenements)) "Σ des sauts différente des evenements de Kaplan-Meier"
    else if (!identical(km$evenements, ex$evenements)) "evenements de Kaplan-Meier différents de ceux de l'exposition"
    else if (sum(sa$evenements) != sum(ex$evenements)) "totaux différents" else TRUE
  })
  # R9 (#166), non-vacuité : le retrait contrefactuel porte sur des lignes
  # réellement exclues, une classe de mesurabilité par motif (id_contrat_manquant :
  # mesurable aux niveaux A et B ; sexe_manquant : mesurable en A, non calculable
  # en B faute de clé sous la segmentation `sexe` ; entree_manquante : non
  # mesurable), des retraits non nuls et un SMR du comparateur 1 défini. Sans
  # défauts dans l'entrée, ces contrôles échouent (R8 les passerait à vide).
  if (id == "R9") {
    ex9 <- x_ref$etapes$donnees$resultat
    ie9 <- x_ref$etapes$importance_exclusions$resultat
    verifier("R9 : lignes exclues pour chacun des motifs de MOTIFS_DEFAUTS_R9 (NOMBRE_PAR_MOTIF_R9), nombre_lignes_exclues = leur somme", {
      n <- vapply(ex9$lignes_exclues[MOTIFS_DEFAUTS_R9], length, 1L)
      if (!identical(unname(n), rep(NOMBRE_PAR_MOTIF_R9, length(MOTIFS_DEFAUTS_R9)))) paste("effectifs par motif :", paste(names(n), n, collapse = ", "))
      else if (!identical(ex9$nombre_lignes_exclues, sum(n))) "nombre_lignes_exclues différent de la somme"
      else TRUE
    })
    ligne9 <- function(tab, ens, niveau) tab[tab$ensemble == ens & tab$niveau == niveau, , drop = FALSE]
    verifier("R9 : une classe de mesurabilité par motif (id_contrat_manquant : retrait aux niveaux A et B, sexe_manquant : A seulement, clé manquante en B, entree_manquante : aucune ligne mesurable)", {
      r <- ie9$retraits
      retire <- function(ens, niveau) { l <- ligne9(r, ens, niveau)
        nrow(l) == 1L && identical(l$etat, "produite") && isTRUE(l$evenements_retires > 0) &&
          isTRUE(l$exposition_jours_retiree > 0) && isTRUE(l$exposition_centrale_retiree > 0) }
      etat <- function(ens, niveau) { e <- ligne9(r, ens, niveau)$etat; if (length(e) == 1L) e else sprintf("(%d ligne(s))", length(e)) }
      ecarts <- c(
        if (!retire("id_contrat_manquant", "A")) "id_contrat_manquant, niveau A : pas de retrait produit non nul",
        if (!retire("id_contrat_manquant", "B")) "id_contrat_manquant, niveau B : pas de retrait produit non nul",
        if (!retire("sexe_manquant", "A")) "sexe_manquant, niveau A : pas de retrait produit non nul",
        if (!identical(etat("sexe_manquant", "B"), "cle_segmentation_manquante")) paste("sexe_manquant, niveau B : état", etat("sexe_manquant", "B")),
        if (!identical(etat("entree_manquante", "A"), "aucune_ligne_mesurable")) paste("entree_manquante, niveau A : état", etat("entree_manquante", "A")),
        if (!identical(etat("entree_manquante", "B"), "aucune_ligne_mesurable")) paste("entree_manquante, niveau B : état", etat("entree_manquante", "B")))
      if (length(ecarts)) ecarts else TRUE
    })
    verifier("R9 : retraits non nuls (total des niveaux A et B) et SMR du comparateur 1 défini, fini et positif, intervalle exact non dégénéré", {
      r <- ie9$retraits; sm <- ie9$smr_comparateur_1
      def <- function(niveau) { l <- ligne9(sm, "total", niveau)
        nrow(l) == 1L && l$etat == "produite" && l$observes > 0 && is.finite(l$attendus) && l$attendus > 0 &&
          is.finite(l$smr) && l$smr > 0 && is.finite(l$borne_inf_exacte) && is.finite(l$borne_sup_exacte) &&
          l$borne_inf_exacte < l$smr && l$smr < l$borne_sup_exacte }
      ecarts <- c(
        if (!isTRUE(ligne9(r, "total", "A")$evenements_retires > 0)) "total, niveau A : aucun événement retiré",
        if (!isTRUE(ligne9(r, "total", "B")$evenements_retires > 0)) "total, niveau B : aucun événement retiré",
        if (!isTRUE(ligne9(r, "total", "A")$exposition_centrale_retiree > 0)) "total, niveau A : aucune exposition centrale retirée",
        if (!isTRUE(def("A"))) "SMR du comparateur 1, total, niveau A : non défini, non fini, non positif ou intervalle exact dégénéré",
        if (!isTRUE(def("B"))) "SMR du comparateur 1, total, niveau B : non défini, non fini, non positif ou intervalle exact dégénéré")
      if (length(ecarts)) ecarts else TRUE
    })
  }
  # Garde #529 (R23, R24), sur l'objet construit : valeurs des colonnes de
  # #529 sous « aucune » : lecture imprimee (NA sous le porteur
  # table_experience), etat_comparaison imprimee aux âges à valeur des lignes
  # deux à deux (NA sinon, et sous la conjonction), lue_fermee FALSE,
  # fermetures NULL, statuts identical() à STATUTS_COMPARAISON suivi de
  # STATUT_LECTURE_FERMEE (D-A6), regle_lecture_imprimee égale à
  # REGLE_LECTURE_IMPRIMEE (D-A2). La transition #529 close (exécution
  # 49018429238, étape (R) de B59, M943), la comparaison aux colonnes
  # tables/lecture et facteurs/age_fin_table de l'ancienne référence
  # (renommage sans changement de valeur, D-A2, D-A3) est retirée : la
  # référence régénérée porte regle_lecture_imprimee et age_fin_cellules.
  if (id %in% c("R23", "R24"))
    verifier(sprintf("%s : garde #529 : valeurs des colonnes lecture, etat_comparaison et lue_fermee sous « aucune », fermetures NULL, statuts avec la ligne lecture_fermee, colonne regle_lecture_imprimee égale à REGLE_LECTURE_IMPRIMEE", id), {
      rc <- x_ref$etapes$comparaison$resultat
      lect <- vapply(c("qx", "ordre_synthese", "facteurs", "esperances", "ecarts"), function(el) {
        d <- rc[[el]]
        identical(d$lecture, ifelse(d$porteur == "table_experience", NA_character_, "imprimee"))
      }, NA)
      q <- rc$qx
      etat_q <- identical(q$etat_comparaison,
                          ifelse(q$porteur == "table_comparaison" & !is.na(q$qx_comparaison), "imprimee", NA_character_))
      ecarts <- c(names(lect)[!lect], if (!etat_q) "qx/etat_comparaison",
                  if (!identical(rc$tables$lue_fermee, rep(FALSE, nrow(rc$tables)))) "tables/lue_fermee",
                  if (!is.null(rc$fermetures) || !"fermetures" %in% names(rc)) "fermetures",
                  if (!identical(rc$statuts, rbind(tablexp:::STATUTS_COMPARAISON, tablexp:::STATUT_LECTURE_FERMEE)))
                    "statuts",
                  if (!identical(rc$tables$regle_lecture_imprimee, rep(tablexp:::REGLE_LECTURE_IMPRIMEE, nrow(rc$tables))))
                    "tables/regle_lecture_imprimee")
      if (length(ecarts)) paste(ecarts, collapse = ", ") else TRUE
    })
  # Garde #485 (R21), sur l'objet construit (transition #485 close par
  # l'exécution 49018429238, étape (R) de B59, M943) : valeurs des éléments
  # de l'effet de structure sous « aucune » : recoupement par calcul direct (sommes sur les lignes de la table
  # d'exposition, m = -log(1 - q) lu dans x$table et dans les tables finales
  # par sexe ; 1e-12 en relatif), aucun âge exclu (âges 20 à 94 dans les trois
  # tables, aucun q = 1), états produite ; valeurs de la spécification
  # d'actuary-approfondi (commentaire 7625843914 de #485 : D = 4228, A^U =
  # 4403,94, A^S = 4222,05, A^U / A^S = 1,0431 ; par âge 1,088 (30 ans),
  # 1,050 (65 ans), 1,017 (90 ans)), remesurées, à l'arrondi publié ;
  # effet_structure_valeur(_ages) NULL ; statuts identical() à
  # STATUTS_TABLE_UNIQUE. R22 : aucun élément effet_structure_*. R21 et R22 :
  # écho du gouvernant dans etapes/table_unique/parametres (« aucune », juste
  # avant statuts ; aucun paramètre structure_*). Recoupement et valeurs de
  # la spécification restent hors de la comparaison aux références.
  if (id %in% c("R21", "R22"))
    verifier(sprintf("%s : garde #485 : effet de structure sous « aucune » (R21 : recoupement direct à 1e-12, valeurs de la spécification remesurées à l'arrondi publié, éléments de la structure déclarée NULL, statuts ; R22 : aucun élément ; R21 et R22 : écho effet_structure = « aucune » avant statuts, sans structure_*)", id), local({
      # local() : les noms de la garde ne masquent pas ceux de la boucle (g).
      rt <- x_ref$etapes$table_unique$resultat
      pt <- x_ref$etapes$table_unique$parametres
      # Écho du gouvernant (#485 ; ADR 0007, point 6.1) : « aucune », avant
      # statuts, sans paramètre structure_*.
      echo_ <- if (!identical(pt$effet_structure, "aucune") || any(startsWith(names(pt), "structure_")) ||
                   !identical(names(pt)[length(pt) - 0:1], c("statuts", "effet_structure"))) "écho de effet_structure"
      if (id == "R22") {
        if (any(startsWith(names(rt), "effet_structure"))) "élément effet_structure_* sous la population regroupée"
        else if (length(echo_)) echo_ else TRUE
      } else {
        ex <- x_ref$etapes$exposition$resultat$exposition
        u <- x_ref$table$valeurs; ps <- rt$tables_par_sexe
        m <- function(t, a) -log(1 - t$qx[match(a, t$age)])
        mu <- m(u, ex$age); ms <- ifelse(ex$sexe == "H", m(ps[ps$sexe == "H", ], ex$age), m(ps[ps$sexe == "F", ], ex$age))
        ages <- sort(unique(ex$age))
        par_age <- function(v) vapply(ages, function(a) sum(v[ex$age == a]), 0)
        au <- par_age(ex$exposition_centrale * mu); as_ <- par_age(ex$exposition_centrale * ms)
        g <- rt$effet_structure_attendus; a <- rt$effet_structure_attendus_ages
        r_ <- function(x) a$rapport_attendus[a$age == x]
        ecarts <- c(
          if (!identical(a$age, ages) || !identical(a$etat, rep("produite", length(ages))) || !identical(g$etat, "produite") ||
              !identical(g$ages_exclus, 0L)) "âges ou états",
          if (!identical(a$evenements, as.integer(par_age(ex$evenements))) || !identical(g$evenements, 4228L)) "événements",
          if (max(abs(a$attendus_unique / au - 1), abs(a$attendus_par_sexe / as_ - 1),
                  abs(g$attendus_unique / sum(au) - 1), abs(g$attendus_par_sexe / sum(as_) - 1)) >= 1e-12) "attendus",
          if (!identical(round(c(g$attendus_unique, g$attendus_par_sexe), 2), c(4403.94, 4222.05)) ||
              !identical(round(g$rapport_attendus, 4), 1.0431) ||
              !identical(round(c(r_(30L), r_(65L), r_(90L)), 3), c(1.088, 1.050, 1.017))) "valeurs de la spécification",
          if (!all(c("effet_structure_valeur", "effet_structure_valeur_ages") %in% names(rt)) ||
              !is.null(rt$effet_structure_valeur) || !is.null(rt$effet_structure_valeur_ages)) "structure déclarée",
          if (!identical(x_ref$etapes$table_unique$parametres$statuts, tablexp:::texte_moteur(tablexp:::STATUTS_TABLE_UNIQUE)))
            "statuts", echo_)
        if (length(ecarts)) paste(ecarts, collapse = ", ") else TRUE
      }
    }))
  f <- tempfile(fileext = ".tsv")
  ecrire_reference(g, f, c(identifiant = id))
  verifier(sprintf("%s : aller-retour lire(ecrire(aplatir(x))) identical() (types et valeurs)", id), {
    lu <- lire_reference(f)
    identical(lu$types, g$types) && identical(lu$valeurs, g$valeurs)
  })
  unlink(f)
  juger_plan(p, g, entree_p)
}
# Plans de suivi R37 et R38 (#661 ; ADR 0029, seconde annotation, (ae)), sur leur
# entrée commune, tirée une fois ; R38 suit l'objet de R25 construit par la boucle
# précédente. Contrôles : rejeu depuis la fiche écrite, rapport figé, aplatissement et
# jetons, aller-retour du format, complétude et invariants de TOLERANCES, puis
# comparaison au fichier par juger_plan(), comme une construction. Invariant (f) : tout
# double du suivi (suivi/…) n'est classé que par des clés qui commencent par suivi/.
# Ne sont pas repris ici les contrôles propres à une construction (oracle de
# l'empreinte, chemins lus par le suivi, contenu détaillé du rapport), éprouvés pour un
# suivi, s'il y a lieu, par les tests unitaires.
entree_suivi <- entrees_des_plans(plans_suivi_reference())[["suivi_reference"]]
aplatis_suivi <- list()
for (p in plans_suivi_reference()) {
  id <- p$identifiant
  suivie <- if (!is.null(p$construction_suivie)) objets_b59[[p$construction_suivie]]
  x_s <- suivre_experience(entree_suivi$donnees, entree_suivi$roles, p$plan, tables_reference = tables_du_plan(p), construction = suivie)
  verifier(sprintf("%s : rejouer_fiche() sur la fiche écrite puis relue, identical() hors execution, témoins 10 à 14 et 16 « identique »", id), {
    r <- rejouer_fiche(entree_suivi$donnees, lire_fiche(ecrire_fiche(x_s$fiche)), tables_reference = tables_du_plan(p), construction = suivie)
    identical(sans_execution(r$suivi), sans_execution(x_s)) &&
      identical(r$bilan$verdict[10:16], c(rep("identique", 5L), "non v\u00e9rifi\u00e9e", "identique"))
  })
  t_rapport <- system.time(o_rapport <- ecrire_rapport(x_s))[["elapsed"]]
  cat(sprintf("  -- %s : rapport figé, %d octets, rendu en %.2f s\n", id, length(o_rapport), t_rapport))
  verifier(sprintf("%s : rapport figé : UTF-8, deux rendus aux mêmes octets, mentions des usages selon les drapeaux", id), {
    t <- rawToChar(o_rapport)
    usages <- length(p$plan$declarations$usage_suivi) > 0L
    validUTF8(t) && identical(ecrire_rapport(x_s), o_rapport) && identical(grepl("EIOPA", t, fixed = TRUE), usages) &&
      identical(grepl("Institut des actuaires", t, fixed = TRUE), usages)
  })
  g <- tryCatch(aplatir_construction(x_s), refus_reference = function(e) e)
  verifier(sprintf("%s : aplatissement sans refus d'écriture, classe suivi", id),
           if (inherits(g, "refus_reference")) conditionMessage(g) else identical(g$valeurs[["@classe"]], "suivi"))
  if (inherits(g, "refus_reference")) next
  aplatis_suivi[[id]] <- g
  verifier(sprintf("%s : empreintes du résultat et du code, celles de la construction suivie comprises, comparées par jeton ; version de tablexp de la construction suivie écartée, son empreinte des données gardée (ADR 0009, annotation du 31/12/2026)", id), {
    ch <- names(g$types); racine <- "fiche/construction_suivie"
    jetons <- c("fiche/empreintes/", if (!is.null(suivie)) paste0(racine, "/empreintes/"))
    all(vapply(g$valeurs[paste0(rep(jetons, each = 2L), c("resultat", "code"))], identical, NA, JETON_MD5)) &&
      !(paste0(racine, "/version_tablexp") %in% ch) &&
      (is.null(suivie) || identical(g$valeurs[[paste0(racine, "/empreintes/donnees")]], suivie$fiche$empreintes$donnees))
  })
  verifier(sprintf("%s : aller-retour exact du format de référence", id), {
    f <- tempfile(); ecrire_reference(g, f); l <- lire_reference(f); unlink(f)
    identical(l$types, g$types) && identical(l$valeurs, g$valeurs)
  })
  d <- names(g$types)[g$types == "double"]
  verifier(sprintf("%s : aucun double sans classe de tolérance, aucun classé par deux clés ; doubles d'étape, de fiche et (f) de suivi classés par des clés de leur racine ; aucun dénombrement non integer", id), {
    defauts <- c(doubles_sans_tolerance(g), doubles_multi_cles(d), doubles_etape_mal_classes(d), doubles_fiche_mal_classes(d),
                 doubles_suivi_mal_classes(d), denombrements_non_entiers(g))
    if (length(defauts)) paste(utils::head(unique(defauts), 5L), collapse = ", ")
    else if (sum(startsWith(d, "suivi/")) < 30L) "trop peu de doubles de suivi" else TRUE
  })
  juger_plan(p, g, entree_suivi)
}
verifier("plans de suivi : R37 et R38, hors de plans_reference(), nature suivi ; construction suivie prise dans plans_reference(), avant eux dans tous_plans_reference() ; une référence R37.tsv ou R38.tsv n'est pas orpheline", {
  s <- plans_suivi_reference(); t <- names(tous_plans_reference())
  d <- tempfile("references_"); dir.create(d); on.exit(unlink(d, recursive = TRUE))
  file.create(file.path(d, c("R37.tsv", "R38.tsv", "R99.tsv")))
  identical(names(s), c("R37", "R38")) && identical(unname(vapply(s, function(p) p$identifiant, "")), names(s)) &&
    !any(names(s) %in% names(plans_reference())) && all(vapply(s, function(p) identical(p$nature, "suivi"), NA)) &&
    is.null(s$R37$construction_suivie) && match(s$R38$construction_suivie, t) < match("R38", t) && identical(references_orphelines(d), "R99.tsv")
})
verifier("témoin (références de suivi lues, #661) : une clé d'échelle de suivi est morte sans référence de suivi, et ne l'est plus si R37.tsv est au dossier lu ; un double de suivi sans clé y est relevé", {
  d <- tempfile("references_"); dir.create(d); on.exit(unlink(d, recursive = TRUE))
  ecrire_reference(aplatis_suivi$R37, file.path(d, "R37.tsv"))
  lues <- lire_references_plans(d)$lues
  cle <- "suivi/resultat/lignes/ecart"
  e <- data.frame(cle = cle, selection = NA_character_, echelle = "attendus", facteur = 1, classe = "abs_1e-10", echelle_nulle = FALSE,
                  stringsAsFactors = FALSE)
  morte <- defauts_echelles(e, references = REFERENCES_LUES["R1"])
  if (!identical(names(lues), "R37")) "R37.tsv non lue"
  else if (length(morte) != 1L || !grepl("(v)", morte, fixed = TRUE)) "clé sans référence de suivi non relevée"
  else if (length(defauts_echelles(e, references = lues))) "clé portée par R37 déclarée morte"
  else identical(doubles_sans_tolerance(lues$R37, TOLERANCES[names(TOLERANCES) != cle]), cle)
})
verifier("témoin (invariant (f)) : double de suivi sans clé suivi/, ou classé par une clé d'une autre racine, relevé", {
  c1 <- "suivi/resultat/lignes/attendus"
  identical(doubles_suivi_mal_classes(c1), character(0)) && identical(doubles_suivi_mal_classes(c1, c(TOLERANCES, "lignes/attendus" = 0)), c1) &&
    identical(doubles_suivi_mal_classes(c1, TOLERANCES[names(TOLERANCES) != c1]), c1)
})
# R30 et R31 (#190), sur les objets construits, indépendamment des fichiers.
# Valeurs mesurées par actuary-approfondi (spécification, § 7, amendée le
# 22/12/2026), recopiées ; exposition totale à quatre décimales.
verifier("R30 et R31 : exposition totale, décès, têtes multi-contrats, chevauchements et disjoints égaux aux valeurs de la spécification (R30 : 295503,7379 années, 2838, 15937, 16886, 2363, et 64873 contrats ; R31 : 295414,8126 années, 2838, 19099, 18564, 5189) (#190, § 7)", {
  lire <- function(x, fusion) {
    ex <- x$etapes$exposition$resultat$exposition; r <- x$etapes$donnees$diagnostics$releves
    c(sprintf("%.4f", sum(ex$exposition_centrale)), sum(ex$evenements), r$tetes_multi_contrats, fusion$chevauchements, fusion$disjoints)
  }
  x30 <- objets_b70$R30; x31 <- objets_b70$R31
  o30 <- c(lire(x30, x30$etapes$exposition$diagnostics), x30$etapes$donnees$diagnostics$releves$unites)
  o31 <- lire(x31, x31$etapes$donnees$diagnostics$releves)
  if (!identical(o30, c("295503.7379", "2838", "15937", "16886", "2363", "64873"))) paste("R30 :", paste(o30, collapse = ", "))
  else if (!identical(o31, c("295414.8126", "2838", "19099", "18564", "5189"))) paste("R31 :", paste(o31, collapse = ", "))
  else TRUE
})
# Critère 3 : sous `milieu`, une entrée imputée avant l'entrée réelle peut
# ouvrir une cellule absente des lignes : ses décès se comparent à 0. Critère
# 5 : écart relatif d'exposition totale d'au plus 0,2 %.
verifier("R30 contre R31, même jeu propre : décès égaux cellule par cellule (0 pour une cellule absente de l'autre recette) ; écart relatif d'exposition totale d'au plus 0,2 % (#190, critères 3 et 5)", {
  s <- objets_b70$R30$etapes$exposition$resultat$exposition; l <- objets_b70$R31$etapes$exposition$resultat$exposition
  cs <- paste(s$sexe, s$age); cl <- paste(l$sexe, l$age); cles <- union(cs, cl)
  deces <- function(d, k) { v <- d$evenements[match(cles, k)]; v[is.na(v)] <- 0L; v }
  ecart <- sum(s$exposition_centrale) / sum(l$exposition_centrale) - 1
  mal <- deces(s, cs) != deces(l, cl)
  if (any(mal)) paste("décès différents :", paste(cles[mal], collapse = ", "))
  else if (abs(ecart) > 0.002) sprintf("écart relatif d'exposition : %.5f", ecart)
  else TRUE
})
# R32 (#627), sur l'objet construit, indépendamment du fichier. Valeurs mesurées
# par actuary-approfondi (avis du 24/12/2026, § 3), recopiées ; sommes de
# montants entiers, donc exactes.
verifier("R32 : 149 cellules, 12 sans événement, 4228 décès ; totaux des jours pondérés 2152127475000, de D^w 51110000 et des carrés 4413130000000 ; seul avertissement fenetres_vides ; aucune table finale (#627)", {
  x <- objets_b72$R32; e <- x$etapes$exposition$resultat$exposition
  o <- c(nrow(e), sum(e$evenements == 0L), sum(e$evenements), sum(e$exposition_jours_ponderee), sum(e$evenements_ponderes),
         sum(e$somme_carres_montants))
  if (!identical(o, c(149, 12, 4228, 2152127475000, 51110000, 4413130000000))) paste(format(o, digits = 17), collapse = ", ")
  else if (!identical(x$avertissements$code, "fenetres_vides")) paste(x$avertissements$code, collapse = ", ")
  else is.null(x$table)
})
verifier("R32 contre R1 (identité exacte) : même jeu, aux montants près ; table poisson et colonnes non pondérées de l'exposition identical() (#627)", {
  a <- objets_b72$R32$etapes; b <- objets_b72$R1$etapes
  d <- entrees_ref[["montants_reference"]]$donnees; ea <- a$exposition$resultat$exposition; eb <- b$exposition$resultat$exposition
  j <- jeu_ref$donnees
  identical(names(d), c(names(j), "montant")) && is.integer(d$montant) &&
    all(vapply(names(j), function(n) identical(d[[n]], j[[n]]), NA)) &&
    identical(a$brut$resultat$poisson, b$brut$resultat$poisson) && identical(ea[names(eb)], eb)
})
# R33 (#632, #633), sur l'objet construit, indépendamment du fichier. Valeurs
# attendues d'actuary-approfondi (spécification du 24/12/2026, § 8, prototype
# hors du moteur), recopiées à leur précision : cinq chiffres significatifs.
VALEURS_R33 <- list(
  F = list(deces = 1667L, smr = "0.97847", theta = c("0.92973", "0.81304", "1.0648", "0.81663", "1.0585"),
           tranches = list(c("1.4912", "0.74864", "2.6692"), c("0.80405", "0.62678", "1.0239"), c("1.0461", "0.94313", "1.1366")),
           fermes = list(remplacee = c("24", "0.76016"), extrapolee = c("9", "0.86919"))),
  H = list(deces = 2541L, smr = "0.96696", theta = c("0.99589", "0.89576", "1.1085", "0.89825", "1.1041"),
           tranches = list(c("0.84682", "0.47392", "1.4798"), c("1.0368", "0.87692", "1.2128"), c("0.99562", "0.91021", "1.0754")),
           fermes = list(remplacee = c("89", "0.50332"), extrapolee = c("11", "0.88483"))))
verifier("R33 : décès, SMR en nombres, SMR en montants et ses quatre bornes, rapports des six tranches et leurs bornes de Fay-Feuer, rapports de la zone fermée égaux aux valeurs de la spécification, à cinq chiffres significatifs (#632, #633, § 8)", {
  et <- objets_b73$R33$etapes; po <- et$positionnement$resultat
  bornes <- c("borne_inf_fay_feuer", "borne_sup_fay_feuer", "borne_inf_asymptotique", "borne_sup_asymptotique")
  cinq <- function(v) sprintf("%.5g", unlist(v, use.names = FALSE))
  ecarts <- character(0)
  juger <- function(nom, obtenu, attendu)
    if (!identical(obtenu, attendu))
      ecarts <<- c(ecarts, sprintf("%s : %s au lieu de %s", nom, paste(obtenu, collapse = ", "), paste(attendu, collapse = ", ")))
  for (s in names(VALEURS_R33)) {
    a <- VALEURS_R33[[s]]
    n <- po$smr[po$smr$sexe == s, ]; m <- po$smr_pondere[po$smr_pondere$sexe == s, ]
    juger(paste(s, "décès"), c(n$observes, m$evenements), rep(a$deces, 2L))
    juger(paste(s, "SMR en nombres"), cinq(n$smr), a$smr)
    juger(paste(s, "SMR en montants"), cinq(m[c("smr", bornes)]), a$theta)
    sg <- et$validation$resultat$sous_groupes_ponderes
    sg <- sg[sg$regroupement == "segment_tranche" & sg$sexe %in% s, ]
    juger(paste(s, "tranches"), sg$tranche_debut, c(20L, 50L, 70L))
    for (k in seq_along(a$tranches))
      juger(paste(s, "tranche", k), cinq(sg[k, c("rapport_oa", bornes[1:2])]), a$tranches[[k]])
    g <- et$fermeture$resultat$observations_groupes_ponderees
    for (gr in names(a$fermes)) {
      l <- g[g$sexe == s & g$groupe == gr, ]
      juger(paste(s, gr), c(as.character(l$evenements), cinq(l$rapport_oa)), a$fermes[[gr]])
    }
  }
  if (length(ecarts)) ecarts else TRUE
})
verifier("R33 : table finale pondérée (élément ponderation égal à la définition du plan), fermée à 130 ans (F) et 125 ans (H) ; aucun tirage ; ensemble et segments contraint_par_positionnement, rapport 1 à 1e-12 ; avertissements fenetres_vides et validation_ponderee_sans_tirage (#632, #633)", {
  x <- objets_b73$R33; v <- x$etapes$validation$resultat
  d <- plans_reference()$R33$plan$definition_montant
  z <- x$table$zone_fermee; sg <- v$sous_groupes_ponderes
  tot <- rbind(v$rapport_oa_pondere[c("rapport_oa", "etat")], sg[sg$regroupement == "segment", c("rapport_oa", "etat")])
  if (!identical(x$table$ponderation, c(list(role = "montant"), d))) "élément ponderation"
  else if (!identical(z$age_fin_table[match(c("F", "H"), z$sexe)], c(130L, 125L))) "âges de fin de table"
  else if (!identical(v$monte_carlo$tirages_effectues, 0L)) "tirages effectués"
  else if (nrow(tot) != 3L || any(abs(tot$rapport_oa - 1) > 1e-12) || !all(tot$etat == "contraint_par_positionnement")) "ensemble et segments"
  else if (!identical(x$avertissements$code, c("fenetres_vides", "validation_ponderee_sans_tirage")))
    paste(x$avertissements$code, collapse = ", ")
  else TRUE
})
# Recalcul indépendant du moteur, de la table d'exposition et de la table de R8
# seules : theta^w = D^w / somme E^w mu~, puis q = 1 - (1 - q~)^theta^w aux
# âges estimés de la table finale ; à 100 ans, âge extrapolé, loi de fermeture
# ln q = c (omega - x)^2, c par moindres carrés sur les q positionnés (82 à 90 ans
# pour F, 80 à 90 pour H), à la tolérance de la classe `optimisation`, et valeurs
# d'audit (25/12/2026).
FERMETURE_R33 <- list(F = list(ages = 82:90, omega = 130, q100 = 0.252957696), H = list(ages = 80:90, omega = 125, q100 = 0.382191357))
verifier("R33 contre R32 et R10 (identité exacte) : données, exposition et brut de R32, SMR en nombres de R10 ; q_x estimés de la table finale recalculés depuis l'exposition pondérée et la table de R8, à 1e-12 en relatif ; q_100 fermé recalculé de même par la loi de Denuit-Goderniaux, à 1e-3 en relatif (#632, #633)", {
  x <- objets_b73$R33; ea <- x$etapes; eb <- objets_b72$R32$etapes
  ex <- ea$exposition$resultat$exposition; tv <- tables_reference_r8()$tv; val <- x$table$valeurs
  if (!all(vapply(c("donnees", "exposition", "brut"), function(e) identical(ea[[e]], eb[[e]]), NA))) return("étapes de R32")
  if (!identical(ea$positionnement$resultat$smr, objets_b65$R10$etapes$positionnement$resultat$smr)) return("SMR en nombres de R10")
  ecart <- vapply(c("F", "H"), function(s) {
    r <- tv[tv$sexe == s, ]; e <- ex[ex$sexe == s & ex$age %in% r$age, ]
    theta <- sum(e$evenements_ponderes) / sum(e$exposition_centrale_ponderee * -log1p(-r$qx[match(e$age, r$age)]))
    t_ <- val[val$sexe == s & val$etat == "estimee", ]
    if (!nrow(t_)) return(c(Inf, Inf))
    fe <- FERMETURE_R33[[s]]; q <- -expm1(theta * log1p(-r$qx)); d2 <- (fe$omega - fe$ages)^2
    c_ <- sum(d2 * log(q[match(fe$ages, r$age)])) / sum(d2^2)
    q100 <- val$qx[val$sexe == s & val$age == 100L & val$etat == "extrapolee"]
    if (length(q100) != 1L) return(c(Inf, Inf))
    c(max(abs(t_$qx / q[match(t_$age, r$age)] - 1)), max(abs(q100 / c(exp(c_ * (fe$omega - 100)^2), fe$q100) - 1)))
  }, c(0, 0))
  if (any(!(ecart[1L, ] <= 1e-12))) paste("écart relatif des q_x estimés :", paste(format(ecart[1L, ]), collapse = ", "))
  else if (any(!(ecart[2L, ] <= CLASSES_TOLERANCE[["optimisation"]])))
    paste("écart relatif de q_100 fermé :", paste(format(ecart[2L, ]), collapse = ", "))
  else TRUE
})
# R34 et R35 (#644), sur l'objet construit, indépendamment du fichier. Décomptes
# mesurés à l'implémentation, hors plateforme de référence ; décès, têtes à
# plusieurs fenêtres disjointes et refus attendus de la spécification
# d'actuary-approfondi du 26/12/2026, § 8.
BILAN_B75 <- function(x) { r <- x$etapes$incertitude$resultat; list(unlist(r$replications[1:4]), r$refus) }
verifier("R34 : 200 réplications, aucune refusée ; 45622 têtes tirées, dont 2331 à plusieurs observations ; 142 âges, tous à l'état produite, estimation dans l'intervalle ; 2838 décès (#644)", {
  x <- objets_b75$R34; i <- x$etapes$incertitude; b <- BILAN_B75(x)
  if (!identical(b[[1L]], c(demandees = 200L, utiles = 200L, refusees = 0L, refusees_admises = 50L)) || nrow(b[[2L]])) paste(b[[1L]], collapse = ", ")
  else if (!identical(unlist(i$diagnostics), c(unites_tirees = 45622L, unites_plusieurs_observations = 2331L, ages = 142L,
                                               ages_estimation_hors_bornes = 0L))) paste(unlist(i$diagnostics), collapse = ", ")
  else all(i$resultat$valeurs$etat_incertitude == "produite") && identical(i$parametres$unite_tiree, "tete") &&
    sum(x$etapes$exposition$resultat$exposition$evenements) == 2838L
})
verifier("R34 contre R30 (identité exacte) : étapes donnees et exposition, taux de Poisson ; aucune étape aléatoire hors incertitude (#644)", {
  a <- objets_b75$R34$etapes; b <- objets_b70$R30$etapes
  identical(a[c("donnees", "exposition")], b[c("donnees", "exposition")]) && identical(a$brut$resultat$poisson, b$brut$resultat$poisson) &&
    identical(names(a), c("donnees", "exposition", "brut", "positionnement", "incertitude"))
})
verifier("R35 : 400 réplications, 17 refusées, toutes lissage_taux_hors_domaine, loin des 100 admises ; intervalle rendu à tout âge, sans_dispersion aux seuls âges de fin de table (#644)", {
  x <- objets_b75$R35; b <- BILAN_B75(x); v <- x$etapes$incertitude$resultat$valeurs
  if (!identical(b[[1L]], c(demandees = 400L, utiles = 383L, refusees = 17L, refusees_admises = 100L))) paste(b[[1L]], collapse = ", ")
  else identical(b[[2L]], data.frame(module = "lissage", motif = "lissage_taux_hors_domaine", nombre = 17L, stringsAsFactors = FALSE)) &&
    identical(v$etat_incertitude, ifelse(v$etat == "fin_de_table", "sans_dispersion", "produite")) && sum(v$etat == "fin_de_table") == 2L
})
verifier("R35 contre R18 (identité exacte) : x$table et toute étape hors incertitude, étape aléatoire comprise (même jeu, même plan, même graine) ; q_x visés égaux à ceux de la table finale (#644)", {
  a <- objets_b75$R35; b <- objets_b59$R18
  identical(a$table, b$table) && identical(a$etapes[names(b$etapes)], b$etapes) &&
    identical(setdiff(names(a$etapes), names(b$etapes)), "incertitude") &&
    identical(a$etapes$incertitude$resultat$valeurs$qx, b$table$valeurs$qx)
})
# Régimes et verdicts par plan (ADR 0009, annotation du 26/11/2026, (g) 1).
cat("  Régimes de comparaison et verdicts par plan (identique / sous tolérance / constat / écart) :\n")
for (id in names(COMPARAISONS)) {
  # Verdicts comparés sur leur motif ASCII ou aux constantes de l'outillage :
  # un littéral non ASCII de ce fichier n'est pas marqué en locale C.
  v <- COMPARAISONS[[id]]$grandeurs$verdict
  sous <- grepl("^sous tol", v, useBytes = TRUE)
  cat(sprintf("    %s : régime %s ; %d / %d / %d / %d\n", id, REGIMES[[id]], sum(v == "identique"), sum(sous),
              sum(v == VERDICT_CONSTAT), sum(!(v == "identique" | sous | v == VERDICT_CONSTAT))))
}
# Verrou en conditions réelles ((g) 3) : une exécution qui se déclare sur
# l'image de référence (TABLEXP_IMAGE définie) ou sur la CI (GITHUB_ACTIONS =
# true) exige le régime strict pour chaque plan ; il ne peut que faire
# échouer. Sans objet sur un poste.
verrou <- verrou_regimes(unlist(REGIMES), vapply(COMPARAISONS, function(r) length(r$constats), 0L))
if (is.na(verrou)) {
  cat("  [sans objet] verrou du régime strict : ni TABLEXP_IMAGE définie (même vide), ni GITHUB_ACTIONS = true (poste)\n")
} else verifier(sprintf("verrou : exécution déclarée sur la plateforme de référence -> régime strict pour chacun des %d plans (ADR 0009, annotation du 26/11/2026, (g) 3)",
                        length(REGIMES)), verrou)
verifier("aucune référence orpheline sous tests/reference/ (point 3.7)", {
  o <- if (dir.exists(DOSSIER_REFERENCES)) references_orphelines(DOSSIER_REFERENCES) else character(0)
  if (length(o)) paste("orphelines :", paste(o, collapse = ", ")) else TRUE
})

# Plan R10 sur une table embarquée (#303 ; avis d'actuary du 16/11/2026, M520 ;
# aucune référence nouvelle : identités exactes et textes). R23, R24 (#524) et
# R27 (#529) portent des tables de statut embarquee, à côté de la table
# importée tv ; R28 et R29 (#588, #589) portent TD 88-90 embarquée seule, sous
# la clé td ; ce bloc couvre le cas d'une table embarquée seule, sous la clé tv. Le plan de R10 (positionnement par SMR sur la clé tv,
# validation en relation positionnee, segmentation par sexe), construit ici et
# non dans plans_reference(), lit TV 88-90 par table_embarquee() sur l'entrée
# `reference`. Le rejeu ne reçoit aucune table : une table embarquée est relue
# par son nom dans le package installé, et sa réception est refusée (ADR 0015).
# Textes de la ligne 16 : valeurs de tests/unitaires/test_rejeu.R, T12.
p_emb <- plans_reference()[["R10"]]
entree_emb <- entrees_ref[[p_emb$entree]]
NOM_EMBARQUEE <- "TV 88-90"
x_emb <- tryCatch(construire_table(entree_emb$donnees, entree_emb$roles, p_emb$plan,
                                   tables_reference = list(tv = table_embarquee(NOM_EMBARQUEE))),
                  refus_tablexp = function(e) e)
verifier("table embarqu\u00e9e (R10 sur TV 88-90) : construction sans refus", {
  if (inherits(x_emb, "refus_tablexp")) conditionMessage(x_emb) else TRUE
})
if (!inherits(x_emb, "refus_tablexp")) {
  cat_emb <- tablexp::tables_embarquees()
  cat_emb <- cat_emb[cat_emb$nom == NOM_EMBARQUEE, ]
  verifier("table embarqu\u00e9e : fiche/tables_reference/tv de statut embarquee, source, forme_origine et empreinte \u00e9gales \u00e0 celles du catalogue install\u00e9", {
    t <- x_emb$fiche$tables_reference$tv
    if (!identical(names(x_emb$fiche$tables_reference), "tv")) "tables_reference : cl\u00e9 tv seule attendue"
    else if (!identical(t$nom, NOM_EMBARQUEE) || !identical(t$statut, "embarquee")) "nom ou statut diff\u00e9rents"
    else if (nrow(cat_emb) != 1L || !grepl("^[0-9a-f]{32}$", cat_emb$empreinte)) "catalogue : une ligne et une empreinte de 32 hexad\u00e9cimaux attendues"
    else if (!identical(t$source, cat_emb$source) || !nzchar(t$source)) "source diff\u00e9rente de celle du catalogue"
    else if (!identical(t$forme_origine, cat_emb$forme_origine) || !identical(t$forme_origine, "lx")) "forme_origine diff\u00e9rente"
    else if (!identical(t$empreinte, cat_emb$empreinte)) "empreinte diff\u00e9rente de celle du catalogue"
    else TRUE
  })
  # Fiche écrite puis relue, rejeu sans tables_reference : la table est relue
  # par son nom. Lignes 10 à 16 comme pour R1 à R17 ; ligne 16, textes de
  # l'attendu et du lu, verdict « identique », statut « comparaison exacte ».
  f_emb <- tryCatch(lire_fiche(ecrire_fiche(x_emb$fiche)), error = function(e) e)
  r_emb <- if (inherits(f_emb, "error")) f_emb
           else tryCatch(rejouer_fiche(entree_emb$donnees, f_emb), error = function(e) e)
  verifier("table embarqu\u00e9e : fiche relue, \u00e9l\u00e9ment tables_reference identical() \u00e0 celui de la construction", {
    if (inherits(f_emb, "error")) conditionMessage(f_emb) else identical(f_emb$tables_reference, x_emb$fiche$tables_reference)
  })
  verifier("table embarqu\u00e9e : rejouer_fiche() sans tables_reference, identical() hors execution, t\u00e9moins 10 \u00e0 14 et 16 \u00ab identique \u00bb, 15 \u00ab non v\u00e9rifi\u00e9e \u00bb", {
    if (inherits(r_emb, "error")) conditionMessage(r_emb)
    else identical(sans_execution(r_emb$construction), sans_execution(x_emb)) &&
      identical(r_emb$bilan$verdict[10:16], c(rep("identique", 5L), "non v\u00e9rifi\u00e9e", "identique"))
  })
  verifier("table embarqu\u00e9e : ligne 16 \u00ab tv : m\u00e9tadonn\u00e9es du catalogue du package install\u00e9 \u00bb contre \u00ab tv : m\u00e9tadonn\u00e9es de la fiche \u00bb, \u00ab identique \u00bb, \u00ab comparaison exacte \u00bb", {
    if (inherits(r_emb, "error")) conditionMessage(r_emb)
    else identical(unlist(r_emb$bilan[16L, ], use.names = FALSE),
                   c("temoin_catalogue", "tv : m\u00e9tadonn\u00e9es du catalogue du package install\u00e9",
                     "tv : m\u00e9tadonn\u00e9es de la fiche", "identique", "comparaison exacte"))
  })
  # Rapport figé (U24) : mêmes contrôles que pour R1 à R17.
  t_emb <- system.time(o_emb <- tryCatch(ecrire_rapport(x_emb), error = function(e) e))[["elapsed"]]
  if (!inherits(o_emb, "error"))
    cat(sprintf("  -- table embarqu\u00e9e (R10 sur %s) : rapport fig\u00e9, %d octets, rendu en %.2f s\n", NOM_EMBARQUEE, length(o_emb), t_emb))
  verifier("table embarqu\u00e9e : rapport fig\u00e9 (U24) : sections et nav, cellules d\u00e9cimales en %.17g, textes fixes, section brut", {
    if (inherits(o_emb, "error")) conditionMessage(o_emb)
    else {
      l <- strsplit(rawToChar(o_emb), "\n", fixed = TRUE)[[1L]]
      Encoding(l) <- "UTF-8"
      controler_rapport_fige(x_emb, l, "R10")
    }
  })
}

# Permutation des lignes de l'entrée de référence (#39) : une base dont les
# lignes sont permutées a une autre empreinte (E4.6 ne porte que sur des
# données identiques). Les sommes par cellule (somme_par_cellule(),
# R/exposition.R) suivent l'ordre des lignes : les doubles qui en sortent
# peuvent différer dans les derniers bits. Tout le reste est identical().
fichier_courant("permutation des lignes de l'entrée de référence (#39) : identité hors sommes par cellule, tolérance sur celles-ci")

GRAINE_PERMUTATION <- 20261019L
# STATUT : tolérance déclarée, appuyée sur un constat de mesure (écart relatif
# maximal 1,6e-14 par actuary le 19/10/2026, remesuré par le bilan imprimé
# ci-dessous), pas une borne démontrée. Elle est de la classe 1e-12 existante ;
# l'écart croît avec le nombre de termes sommés par cellule (1,73e-14 à 3e6
# lignes, plan R1) ; les grandeurs de la classe 1e-14 de TOLERANCES (exposition,
# taux) dépassent 1e-14 dès 1e6 lignes. À 1e5 lignes, borne_sup_exacte (classe
# 1e-12) le dépasse déjà (1,6e-14), tandis que taux et exposition_centrale
# restent à 5,73e-15 au plus. La borne de la sommation récursive n'est pas
# citée, faute d'avoir été vérifiée à la source.
# Ce test contrôle l'invariance à l'ordre des lignes ; la précision des sommes
# dans l'ordre reçu est gardée par la comparaison aux références (classe 1e-14).
# Un écart dépendant de l'ordre inférieur à 1e-12 n'y est pas détecté (témoin
# « taux altéré de 1e-13 »). R1 est couvert par R6, qui en contient tous les
# chemins aux mêmes valeurs, hors paramètres et diagnostics du brut liés à
# kaplan_meier ; R3 et R7 sont les plans sous age_atteint_annee : R3 est
# permuté, R7 (R3 avec kaplan_meier) ne l'est pas, son chemin Kaplan-Meier
# l'étant par R6, sous la convention plus_fine.
TOLERANCE_PERMUTATION <- CLASSES_TOLERANCE[["1e-12"]]
EMPREINTES_PERMUTATION <- c(CHEMIN_EMPREINTE_DONNEES, "etapes/donnees/resultat/lignes_conservees/@empreinte",
                            "etapes/donnees/resultat/observations/@empreinte")
# Doubles sommés par cellule, comparés à tolérance (nom de la grandeur).
SOMMES_PERMUTATION <- paste0("^(exposition_centrale|complement_initial_cellule|complement_initial_fenetre|",
                             "exposition_initiale|taux|probabilite|borne_(inf|sup)_(exacte|asymptotique)|",
                             "probabilite_borne_(inf|sup)_(exacte|asymptotique))$")
# Kaplan-Meier (tables et sauts) et diagnostics du brut : identical().
IDENTIQUES_PERMUTATION <- "^etapes/brut/(resultat/(kaplan_meier|kaplan_meier_sauts)|diagnostics)/"

# « identique » : identical() ; « tolérance » : somme par cellule ; « non
# classé » : fait échouer le contrôle (aucun double n'est admis sans classe).
classe_permutation <- function(chemin) {
  if (grepl(IDENTIQUES_PERMUTATION, chemin)) return("identique")
  if (identical(tolerance_de(chemin)$tol, 0)) return("identique")
  if (grepl(SOMMES_PERMUTATION, basename(chemin))) return("tolérance")
  "non classé"
}

# Compare l'aplati `g` de la construction sur lignes permutées à `g0` (ordre
# d'origine). Rend les défauts (character) et, pour chaque double comparé à
# tolérance, son écart relatif maximal.
controle_permutation <- function(g0, g, tolerance = TOLERANCE_PERMUTATION) {
  if (!identical(g$types, g0$types)) return(list(defauts = "structure : chemins ou types différents", ecarts = numeric(0)))
  ch <- names(g0$types)
  classe <- vapply(ch, function(c_) if (g0$types[[c_]] == "double") classe_permutation(c_) else "identique", "")
  defauts <- character(0)
  for (c_ in ch[classe == "non classé"]) defauts <- c(defauts, paste("double non classé :", c_))
  for (c_ in ch[classe == "identique"]) {
    egal <- identical(g$valeurs[[c_]], g0$valeurs[[c_]])
    if (c_ %in% EMPREINTES_PERMUTATION) { if (egal) defauts <- c(defauts, paste("empreinte identique, devrait différer :", c_)) }
    else if (!egal) defauts <- c(defauts, paste("diffère :", c_))
  }
  tol <- ch[classe == "tolérance"]
  # Règle de comparer_references() (ADR 0009, point 3.3) ; l'empreinte des
  # données, exigée des deux côtés, est posée identique.
  emp <- list(types = setNames("character", CHEMIN_EMPREINTE_DONNEES),
              valeurs = setNames(list(strrep("a", 32L)), CHEMIN_EMPREINTE_DONNEES))
  sous <- function(h) list(types = c(emp$types, h$types[tol]), valeurs = c(emp$valeurs, h$valeurs[tol]))
  feuilles <- unique(basename(tol))
  r <- comparer_references(sous(g0), sous(g), setNames(rep(tolerance, length(feuilles)), feuilles))
  for (s in r$structure) defauts <- c(defauts, paste("structure :", s))
  # Verdict comparé sur son motif ASCII : un littéral non ASCII de ce fichier
  # n'est pas marqué en locale C, le verdict l'est (charger_utf8()).
  admis <- r$grandeurs$verdict == "identique" | grepl("^sous tol", r$grandeurs$verdict, useBytes = TRUE)
  # Une grandeur déjà signalée par un défaut de structure (position des NA,
  # NaN ou Inf) ne l'est pas une seconde fois : son écart relatif porte sur
  # les seules paires finies et ne dit rien du défaut.
  couvert <- vapply(r$grandeurs$chemin, function(c_) any(startsWith(r$structure, paste0(c_, " : "))), NA)
  for (k in which(!admis & !couvert))
    defauts <- c(defauts, sprintf("hors tolérance %.3g (écart %.3g) : %s", tolerance, r$grandeurs$ecart_relatif_max[k],
                                  r$grandeurs$chemin[k]))
  e <- r$grandeurs$ecart_relatif_max[match(tol, r$grandeurs$chemin)]
  list(defauts = defauts, ecarts = setNames(e, tol))
}

# Deux permutations, les mêmes pour chaque plan : une tirée sous graine locale,
# l'ordre inverse (l'entrée de référence est triée par id_tete : l'ordre inverse
# la trie en sens contraire, le tirage la désordonne). rownames(d) <- NULL : le
# nom des lignes n'est pas celui de l'entrée d'origine.
n_perm <- nrow(jeu_ref$donnees)
ordres_permutation <- c(sous_graine(GRAINE_PERMUTATION, list(sample.int(n_perm))), list(n_perm:1))
names(ordres_permutation) <- c("tirage 1", "ordre inverse")
permuter <- function(o) { d <- jeu_ref$donnees[o, ]; rownames(d) <- NULL; d }

bilan_permutation <- data.frame(plan = character(0), permutation = character(0), grandeur = character(0), ecart = numeric(0))
t_perm <- system.time(for (id in c("R6", "R4", "R5", "R3", "R2")) {
  p <- plans_reference()[[id]]
  for (nom_o in names(ordres_permutation)) {
    g_p <- aplatir_construction(construire_table(permuter(ordres_permutation[[nom_o]]), jeu_ref$roles, p$plan))
    if (id == "R6" && nom_o == names(ordres_permutation)[1L]) g_permute_r6 <- g_p  # témoin de la garde 3.2 (#47)
    if (id == "R6" && nom_o == "tirage 1") G_PERMUTE_R6 <- g_p
    r <- controle_permutation(aplatis[[id]], g_p)
    verifier(sprintf("permutation (%s) : %s : structure identique, identical() hors sommes par cellule, sommes à la tolérance %g",
                     nom_o, id, TOLERANCE_PERMUTATION),
             if (length(r$defauts)) utils::head(r$defauts, 5L) else TRUE)
    bilan_permutation <- rbind(bilan_permutation, data.frame(plan = id, permutation = nom_o, grandeur = basename(names(r$ecarts)),
                                                              ecart = unname(r$ecarts)))
  }
})[["elapsed"]]
# Bilan : écart relatif maximal par plan et par grandeur, sur les permutations.
cat(sprintf("  permutation : écart relatif maximal par plan et par grandeur (%d permutations ; tolérance %g ; %.1f s)\n",
            length(ordres_permutation), TOLERANCE_PERMUTATION, t_perm))
for (id in unique(bilan_permutation$plan)) {
  b <- bilan_permutation[bilan_permutation$plan == id, ]
  m <- tapply(b$ecart, b$grandeur, max)
  cat(sprintf("    %s : %s\n", id, paste(sprintf("%s %.3g", names(m), m), collapse = " ; ")))
}
cat(sprintf("    maximum, tous plans : %.3g\n", max(bilan_permutation$ecart)))

# Témoins : le contrôle détecte un défaut (sur l'aplati de R6, tirage 1).
chemin_p <- "etapes/brut/resultat/poisson/taux"
chemin_j <- "etapes/exposition/resultat/exposition/exposition_jours"
chemin_c <- "etapes/exposition/resultat/exposition/exposition_centrale"
verifier("permutation, témoin : appariement des cellules cassé (colonne exposition_jours permutée) -> défaut", {
  g <- G_PERMUTE_R6; v <- g$valeurs[[chemin_j]]; g$valeurs[[chemin_j]] <- c(v[-1L], v[1L])
  any(grepl(chemin_j, controle_permutation(aplatis[["R6"]], g)$defauts, fixed = TRUE))
})
verifier("permutation, témoin : appariement des cellules cassé (colonne exposition_centrale permutée, grandeur à tolérance) -> défaut", {
  g <- G_PERMUTE_R6; v <- g$valeurs[[chemin_c]]; g$valeurs[[chemin_c]] <- rev(v)
  any(grepl(chemin_c, controle_permutation(aplatis[["R6"]], g)$defauts, fixed = TRUE))
})
# Écart de 1e-13 (sous 1e-12) puis de 1e-11 (au-delà) sur un taux ; tolérance 0.
# Le volet « tolérance 0 » compare R6 altéré à R6 lui-même (G_PERMUTE_R6 diffère
# déjà de R6 sous la permutation, ce qui signalerait le taux sans altération).
altere_taux <- function(facteur, g = G_PERMUTE_R6) {
  i <- which(is.finite(g$valeurs[[chemin_p]]) & g$valeurs[[chemin_p]] != 0)[1L]
  g$valeurs[[chemin_p]][i] <- g$valeurs[[chemin_p]][i] * facteur; g
}
verifier("permutation, témoin : taux altéré de 1e-13 -> accepté à 1e-12 ; altéré de 1e-11 -> défaut ; altéré de 1e-13 à la tolérance 0 -> défaut", {
  a13 <- altere_taux(1 + 1e-13)
  !length(controle_permutation(aplatis[["R6"]], a13)$defauts) &&
    any(grepl(chemin_p, controle_permutation(aplatis[["R6"]], altere_taux(1 + 1e-11))$defauts, fixed = TRUE)) &&
    !any(grepl(chemin_p, controle_permutation(aplatis[["R6"]], aplatis[["R6"]], tolerance = 0)$defauts, fixed = TRUE)) &&
    any(grepl(chemin_p, controle_permutation(aplatis[["R6"]], altere_taux(1 + 1e-13, aplatis[["R6"]]), tolerance = 0)$defauts, fixed = TRUE))
})
verifier("permutation, témoin : double non classé ajouté des deux côtés -> défaut « double non classé »", {
  c_ <- "etapes/brut/resultat/poisson/grandeur_inconnue"
  g0 <- aplatis[["R6"]]; g <- G_PERMUTE_R6
  for (nom in c("g0", "g")) { h <- get(nom); h$types[[c_]] <- "double"; h$valeurs[[c_]] <- c(0.5, 1); assign(nom, h) }
  identical(controle_permutation(g0, g)$defauts, paste("double non classé :", c_))
})
verifier("permutation, témoin : entier altéré (evenements) -> défaut ; empreintes identiques (aucune permutation) -> trois défauts", {
  g <- G_PERMUTE_R6; c_ <- "etapes/brut/resultat/poisson/evenements"; g$valeurs[[c_]][1L] <- g$valeurs[[c_]][1L] + 1L
  d1 <- controle_permutation(aplatis[["R6"]], g)$defauts
  d2 <- controle_permutation(aplatis[["R6"]], aplatis[["R6"]])$defauts
  any(grepl(c_, d1, fixed = TRUE)) && setequal(d2, paste("empreinte identique, devrait différer :", EMPREINTES_PERMUTATION)) && length(d2) == 3L
})

# Témoins (point 3.6) : base = R6 aplati (Kaplan-Meier, Inf compris), écrit
# dans un fichier temporaire et relu ; les doubles qu'aucune classe ne range
# encore (point 3.4) en sont retirés des deux côtés, pour que chaque témoin
# n'exerce que sa propre règle (le témoin « sans tolérance déclarée » les
# remet sous un autre nom).
fichier_courant("références de non-régression (ADR 0009) : témoins d'échec, règles des modes, ligne de commande")

retirer <- function(g, chemins) {
  garde <- !names(g$types) %in% chemins
  list(types = g$types[garde], valeurs = g$valeurs[garde])
}
base <- retirer(aplatis[["R6"]], doubles_sans_tolerance(aplatis[["R6"]]))
F_BASE <- tempfile("reference_temoin_", fileext = ".tsv")
# En-tête ASCII : un littéral non ASCII de ce fichier n'est pas marqué en
# locale C et serait refusé (règle de l'ADR 0007, point 9.3).
ecrire_reference(base, F_BASE, c(identifiant = "R6 (base des temoins)"))
ref0 <- lire_reference(F_BASE)
# Copie altérée de la référence, repassée par le fichier (écriture, lecture).
par_fichier <- function(g) {
  f <- tempfile(fileext = ".tsv"); on.exit(unlink(f))
  ecrire_reference(g, f); lire_reference(f)
}
alterer <- function(chemin, facteur, ref = ref0) {
  v <- ref$valeurs[[chemin]]
  i <- which(is.finite(v) & v != 0)[1L]
  ref$valeurs[[chemin]][i] <- v[i] * facteur
  par_fichier(ref)
}
# Chaînes comparées octet par octet : les littéraux de ce fichier ne sont
# pas marqués en locale C, ceux de l'outillage le sont (charger_utf8()).
meme <- function(a, b) length(a) == 1L && length(b) == 1L && identical(charToRaw(a), charToRaw(b))
verdict <- function(r, chemin) r$grandeurs$verdict[r$grandeurs$chemin == chemin]
attendu <- function(r, ok, chemin = NULL, v = NULL) {
  if (!identical(r$ok, ok)) return(sprintf("ok = %s au lieu de %s", r$ok, ok))
  if (!is.null(chemin) && !meme(verdict(r, chemin), v))
    return(sprintf("verdict « %s » au lieu de « %s » pour %s", paste(verdict(r, chemin), collapse = ""), v, chemin))
  TRUE
}

verifier("témoin : la base relue se compare à elle-même sans écart (ok, aucune grandeur différente)", {
  r <- comparer_references(ref0, base)
  isTRUE(attendu(r, TRUE)) && all(r$grandeurs$verdict == "identique")
})
P_TAUX <- "etapes/brut/resultat/poisson/taux"
# Chemin resté à 1e-14 dans la base (R6) depuis #496 : poisson/taux est passé à 1e-12.
P_SAUTS <- "etapes/brut/resultat/kaplan_meier_sauts/age_exact"
P_BORNE <- "etapes/brut/resultat/poisson/borne_sup_exacte"
P_KM <- "etapes/brut/resultat/kaplan_meier/taux"
P_JOURS <- "etapes/exposition/resultat/exposition/exposition_jours"
for (cas in list(
  list(chemin = P_SAUTS, facteur = 1 + 2e-14, ok = FALSE, v = "écart", classe = "1e-14, au-delà"),
  list(chemin = P_SAUTS, facteur = 1 + 0.5e-14, ok = TRUE, v = "sous tolérance", classe = "1e-14, juste en dessous"),
  list(chemin = P_TAUX, facteur = 1 + 2e-12, ok = FALSE, v = "écart", classe = "1e-12 (poisson/taux, #496), au-delà"),
  list(chemin = P_TAUX, facteur = 1 + 0.5e-12, ok = TRUE, v = "sous tolérance", classe = "1e-12 (poisson/taux, #496), juste en dessous"),
  list(chemin = P_BORNE, facteur = 1 + 2e-12, ok = FALSE, v = "écart", classe = "1e-12, au-delà"),
  list(chemin = P_BORNE, facteur = 1 + 0.5e-12, ok = TRUE, v = "sous tolérance", classe = "1e-12, juste en dessous"),
  list(chemin = P_JOURS, facteur = 1 + .Machine$double.eps, ok = FALSE, v = "écart", classe = "exacte, un ulp"),
  # Chemin de brut de classe 1e-14 : kaplan_meier_sauts/age_exact ; la même
  # altération (0,5e-12) y est un écart, alors qu'elle est sous tolérance sur
  # kaplan_meier/taux (1e-12). Les deux colonnes `taux` homonymes de classes
  # différentes ne se rencontrent plus dans R6 depuis #496 : témoin suivant,
  # par un masque en mémoire.
  list(chemin = P_KM, facteur = 1 + 0.5e-12, ok = TRUE, v = "sous tolérance", classe = "clé qualifiée brut/resultat/kaplan_meier/taux (1e-12)"),
  list(chemin = P_SAUTS, facteur = 1 + 0.5e-12, ok = FALSE, v = "écart", classe = "même altération sur kaplan_meier_sauts/age_exact (1e-14)")
)) {
  verifier(sprintf("témoin : %s altéré, classe %s -> %s", cas$chemin, cas$classe, if (cas$ok) "succès" else "échec"),
           attendu(comparer_references(alterer(cas$chemin, cas$facteur), base), cas$ok, cas$chemin, cas$v))
}
# Deux colonnes `taux` homonymes de classes différentes : brut/resultat/kaplan_meier/taux
# (1e-12) et brut/resultat/poisson/taux, ramenée en mémoire à 1e-14 (sa classe
# avant #496) ; la même altération (0,5e-12) est sous tolérance sur la première
# et un écart sur la seconde (clé qualifiée, non le nom nu).
masque_taux <- TOLERANCES
masque_taux[["brut/resultat/poisson/taux"]] <- 1e-14
for (cas in list(
  list(chemin = P_KM, ok = TRUE, v = "sous tolérance", classe = "kaplan_meier/taux (1e-12)"),
  list(chemin = P_TAUX, ok = FALSE, v = "écart", classe = "poisson/taux (1e-14, masque en mémoire)")
)) {
  verifier(sprintf("témoin : colonnes taux homonymes de classes différentes, %s altéré, classe %s -> %s", cas$chemin, cas$classe,
                   if (cas$ok) "succès" else "échec"),
           attendu(comparer_references(alterer(cas$chemin, 1 + 0.5e-12), base, masque_taux), cas$ok, cas$chemin, cas$v))
}
# Clé la plus longue retenue, les autres clés qui classent le chemin imprimées :
# la table TOLERANCES n'en a plus (invariant (d), #175), une clé plus courte est
# ajoutée en mémoire.
verifier("témoin : clé retenue pour kaplan_meier/taux = brut/resultat/kaplan_meier/taux (aussi : kaplan_meier/taux), imprimée", {
  masque <- c(TOLERANCES, "kaplan_meier/taux" = 1e-14)
  t <- tolerance_de(P_KM, masque)
  r <- comparer_references(ref0, base, masque)
  identical(tolerance_de(P_KM)$autres, character(0)) &&
    identical(t$cle, "brut/resultat/kaplan_meier/taux") && identical(t$tol, 1e-12) && identical(t$autres, "kaplan_meier/taux") &&
    any(grepl("clé retenue : etapes/brut/resultat/kaplan_meier/taux -> brut/resultat/kaplan_meier/taux (classe 1e-12 ; aussi : kaplan_meier/taux)",
              imprimer_comparaison(r), fixed = TRUE, useBytes = TRUE))
})
verifier("témoin : impression d'un écart (chemin, avant et après en %.17g, tolérance, verdict), de chaque classe de CLASSES_TOLERANCE (cinq) et de CLASSES_ABSOLUES (deux), du régime et des compteurs de constats et de déclarations d'échelle invalides", {
  avant <- alterer(P_SAUTS, 1 + 2e-14)
  r <- comparer_references(avant, base)
  l <- imprimer_comparaison(r)
  e <- r$grandeurs[r$grandeurs$chemin == P_SAUTS, ]
  sum(grepl("Écart relatif maximal, classe", l, fixed = TRUE, useBytes = TRUE)) == length(CLASSES_TOLERANCE) &&
    length(CLASSES_TOLERANCE) == 5L &&
    sum(grepl("Écart rapporté à facteur x échelle maximal, classe abs_", l, fixed = TRUE, useBytes = TRUE)) == length(CLASSES_ABSOLUES) &&
    length(CLASSES_ABSOLUES) == 2L &&
    any(grepl("Régime de la comparaison : strict", l, fixed = TRUE, useBytes = TRUE)) &&
    any(grepl("; 0 constat(s) hors plateforme de référence ; 0 déclaration(s) d'échelle invalide(s)", l, fixed = TRUE, useBytes = TRUE)) &&
    any(grepl(sprintf("%s | 3981 | 1 | ", P_SAUTS), l, fixed = TRUE, useBytes = TRUE)) &&
    any(grepl(sprintf("| %s | %s | 1e-14 | écart", e$avant, e$apres), l, fixed = TRUE, useBytes = TRUE)) &&
    identical(e$avant, sprintf("%.17g", avant$valeurs[[P_SAUTS]][e$position])) &&
    identical(e$apres, sprintf("%.17g", base$valeurs[[P_SAUTS]][e$position])) && e$avant != e$apres
})
verifier("témoin : grandeur retirée -> écart structurel « manquant »", {
  r <- comparer_references(ref0, retirer(base, P_BORNE))
  isTRUE(attendu(r, FALSE)) && identical(r$structure, paste(P_BORNE, ": manquant"))
})
verifier("témoin : grandeur ajoutée -> écart structurel « en trop »", {
  g <- base; g$types[["etapes/brut/resultat/nouvelle"]] <- "integer"; g$valeurs[["etapes/brut/resultat/nouvelle"]] <- 1L
  r <- comparer_references(ref0, par_fichier(g))
  isTRUE(attendu(r, FALSE)) && identical(r$structure, "etapes/brut/resultat/nouvelle : en trop")
})
verifier("témoin : type changé (integer -> double) -> écart structurel « type »", {
  g <- base; c_ <- "etapes/brut/resultat/poisson/evenements"
  g$types[[c_]] <- "double"; g$valeurs[[c_]] <- as.double(g$valeurs[[c_]])
  r <- comparer_references(ref0, par_fichier(g))
  isTRUE(attendu(r, FALSE)) && identical(r$structure, paste(c_, ": type double au lieu de integer"))
})
verifier("témoin : longueur changée -> écart structurel « longueur »", {
  g <- base; g$valeurs[[P_TAUX]] <- g$valeurs[[P_TAUX]][-1L]
  r <- comparer_references(ref0, par_fichier(g))
  isTRUE(attendu(r, FALSE)) && identical(r$structure, paste(P_TAUX, ": longueur 148 au lieu de 149"))
})
verifier("témoin : empreinte des données altérée -> « entrée différente », comparaison poursuivie et imprimée", {
  g <- base; g$valeurs[[CHEMIN_EMPREINTE_DONNEES]] <- strrep("0", 32L)
  r <- comparer_references(ref0, par_fichier(g))
  l <- imprimer_comparaison(r)
  isTRUE(attendu(r, FALSE)) && isTRUE(r$entree$differente) && identical(r$entree$obtenu, strrep("0", 32L)) &&
    any(grepl("ENTRÉE DIFFÉRENTE", l, fixed = TRUE, useBytes = TRUE)) && any(grepl("non interprétables", l, fixed = TRUE, useBytes = TRUE)) &&
    any(grepl("Bilan : ", l, fixed = TRUE, useBytes = TRUE)) &&
    meme(verdict(r, CHEMIN_EMPREINTE_DONNEES), "écart")
})
verifier("témoin : double de nom inconnu, identique des deux côtés -> « sans tolérance déclarée », échec", {
  g <- base; c_ <- "etapes/brut/resultat/poisson/grandeur_inconnue"
  g$types[[c_]] <- "double"; g$valeurs[[c_]] <- c(0.5, 1)
  g <- par_fichier(g)
  r <- comparer_references(g, g)
  isTRUE(attendu(r, FALSE, c_, "sans tolérance déclarée")) && identical(r$sans_tolerance, c_) &&
    any(grepl(paste("grandeur sans tolérance déclarée :", c_), imprimer_comparaison(r), fixed = TRUE, useBytes = TRUE)) &&
    identical(doubles_sans_tolerance(g), c_)
})
# Aucune clé pour une grandeur integer (ADR 0009, quatrième annotation, (b)) :
# copie en mémoire de R6, rien n'est écrit sous tests/reference/.
verifier("témoin : kaplan_meier_sauts/numerateur remis en double -> relevé par doubles_sans_tolerance(), que la clé retirée aurait masqué", {
  g <- aplatis[["R6"]]
  c_ <- grep("kaplan_meier_sauts/numerateur$", names(g$types), value = TRUE)
  if (length(c_) != 1L || !identical(unname(g$types[[c_]]), "integer")) return("numerateur de R6 : un chemin integer attendu")
  masque <- c(TOLERANCES, "kaplan_meier_sauts/numerateur" = 0)
  g$types[[c_]] <- "double"; g$valeurs[[c_]] <- as.double(g$valeurs[[c_]])
  c_ %in% doubles_sans_tolerance(g) && !c_ %in% doubles_sans_tolerance(g, masque)
})
# Les trois chemins que la clé nue `cellules` classait (#37) : le dénombrement
# de l'étape exposition (integer depuis #37) et les deux de l'étape brut. Pour
# chacun : integer dans R6 (sinon le moteur est revenu au double, et seul le
# témoin de ce chemin échoue), puis remis en double en mémoire, il est relevé
# par doubles_sans_tolerance() alors que la clé nue le classerait.
for (chemin_cellules in c("etapes/exposition/diagnostics/cellules", "etapes/brut/diagnostics/cellules",
             "etapes/brut/diagnostics/etats/cellules")) {
  verifier(sprintf("témoin : %s remis en double -> relevé par doubles_sans_tolerance(), que la clé nue cellules aurait masqué", chemin_cellules), {
    g <- aplatis[["R6"]]
    if (!identical(unname(g$types[chemin_cellules]), "integer"))
      return(sprintf("%s de R6 : un chemin integer attendu, type %s", chemin_cellules, unname(g$types[chemin_cellules])))
    masque <- c(TOLERANCES, cellules = 0)
    g$types[[chemin_cellules]] <- "double"; g$valeurs[[chemin_cellules]] <- as.double(g$valeurs[[chemin_cellules]])
    chemin_cellules %in% doubles_sans_tolerance(g) && !chemin_cellules %in% doubles_sans_tolerance(g, masque)
  })
}
# Mêmes témoins pour R8 (#166, audit m1) : les chemins integer que les clés
# nues cellules_retenues et evenements_retires auraient classés ; les clés de R8
# sont qualifiées (`<table>/<colonne>`) et n'atteignent que des doubles. Les
# deux derniers sont integer depuis #174 (B16).
for (chemin_ie in c("etapes/validation/diagnostics/cellules_retenues",
                    "etapes/importance_exclusions/resultat/cellules_niveau_a/evenements_retires",
                    "etapes/importance_exclusions/resultat/cellules_niveau_b/evenements_retires",
                    "etapes/validation/resultat/sous_groupes/cellules_retenues",
                    "etapes/importance_exclusions/resultat/retraits/evenements_retires")) {
  verifier(sprintf("témoin : %s remis en double -> relevé par doubles_sans_tolerance(), que la clé nue %s aurait masqué", chemin_ie, basename(chemin_ie)), {
    g <- aplatis[["R8"]]
    if (!identical(unname(g$types[chemin_ie]), "integer"))
      return(sprintf("%s de R8 : un chemin integer attendu, type %s", chemin_ie, unname(g$types[chemin_ie])))
    masque <- c(TOLERANCES, stats::setNames(0, basename(chemin_ie)))
    g$types[[chemin_ie]] <- "double"; g$valeurs[[chemin_ie]] <- as.double(g$valeurs[[chemin_ie]])
    chemin_ie %in% doubles_sans_tolerance(g) && !chemin_ie %in% doubles_sans_tolerance(g, masque)
  })
}
# Témoins de #199 (ADR 0009, seconde annotation du 10/11/2026, (e) et (f) ;
# critère 8 de la spécification) : un chemin par famille de clés retirées,
# integer dans le plan qui le porte, remis en double en mémoire, est relevé
# par doubles_sans_tolerance(), que la clé exacte retirée aurait masqué, et
# par denombrements_non_entiers() (contrôle des types, (f)). Rien n'est écrit
# sous tests/reference/.
for (t199 in list(c("R8", "etapes/validation/diagnostics/evenements_total"),
                  c("R8", "etapes/importance_exclusions/resultat/smr_comparateur_2/observes"),
                  c("R10", "etapes/positionnement/resultat/smr/observes"),
                  c("R11", "etapes/homogeneite/resultat/monte_carlo/jeux/tirages_effectues"))) {
  verifier(sprintf("témoin (#199) : %s de %s remis en double -> relevé par doubles_sans_tolerance() (que sa clé retirée aurait masqué) et par le contrôle des dénombrements", t199[2], t199[1]), {
    g <- aplatis[[t199[1]]]; c_ <- t199[2]
    if (!identical(unname(g$types[c_]), "integer"))
      return(sprintf("%s de %s : un chemin integer attendu, type %s", c_, t199[1], unname(g$types[c_])))
    masque <- c(TOLERANCES, stats::setNames(0, sub("^etapes/", "", c_)))
    g$types[[c_]] <- "double"; g$valeurs[[c_]] <- as.double(g$valeurs[[c_]])
    c_ %in% doubles_sans_tolerance(g) && !c_ %in% doubles_sans_tolerance(g, masque) &&
      identical(denombrements_non_entiers(g), c_)
  })
}
verifier("témoin (#199) : l'exception poids_exclusions/evenements est double dans R13 et n'est pas relevée ; sans l'exception, elle le serait", {
  g <- aplatis[["R13"]]; c_ <- EXCEPTIONS_DENOMBREMENT[1L]
  if (!identical(unname(g$types[c_]), "double")) return(sprintf("%s de R13 : double attendu", c_))
  !length(denombrements_non_entiers(g)) &&
    identical(local({ EXCEPTIONS_DENOMBREMENT <- character(0); environment(denombrements_non_entiers) <- environment()
                      denombrements_non_entiers(g) }), c_)
})
# Exceptions de l'étape comparaison (#524 ; étape (R) de B58, réserve de
# l'audit, constat 3) : les cinq chemins sont présents dans les objets aplatis
# de R23 et de R24, de type character, non relevés ; sans les exceptions, ils
# le seraient (MOTIF_DENOMBREMENT, cellules.*), et eux seuls.
verifier("témoin (#524) : les cinq exceptions comparaison (cellules_tarif, cellules_provisions, comparaisons/cellules) sont character dans R23 et R24 et non relevées ; sans les exceptions, elles le seraient, et elles seules", {
  cles <- EXCEPTIONS_DENOMBREMENT[grepl("/comparaison/", EXCEPTIONS_DENOMBREMENT, fixed = TRUE)]
  sans <- local({ EXCEPTIONS_DENOMBREMENT <- setdiff(EXCEPTIONS_DENOMBREMENT, cles)
                  environment(denombrements_non_entiers) <- environment(); denombrements_non_entiers })
  e <- character(0)
  if (length(cles) != 5L) e <- sprintf("%d exceptions comparaison au lieu de 5", length(cles))
  for (id in c("R23", "R24")) {
    g <- aplatis[[id]]
    if (is.null(g)) { e <- c(e, sprintf("%s : objet aplati absent", id)); next }
    absents <- setdiff(cles, names(g$types))
    if (length(absents)) e <- c(e, sprintf("%s : chemins absents : %s", id, paste(absents, collapse = ", ")))
    else if (!all(g$types[cles] == "character")) e <- c(e, sprintf("%s : type character attendu", id))
    if (length(denombrements_non_entiers(g))) e <- c(e, sprintf("%s : chemins relevés avec les exceptions", id))
    if (!setequal(sans(g), cles)) e <- c(e, sprintf("%s : sans les exceptions, relevés : %s", id, paste(sans(g), collapse = ", ")))
  }
  if (length(e)) e else TRUE
})
# Une table de même nom sous une autre étape n'hérite d'aucune classe (#166,
# point 3.4) : cellules, statistiques, retraits de R8 recopiés sous
# `etapes/etape_non_listee` et `etapes/homogeneite` (copies en mémoire ;
# `positionnement` a ses clés depuis #167, d'où une étape fictive ;
# `homogeneite` a les siennes depuis #168, qui ne classent aucune de ces
# tables) sont relevés par doubles_sans_tolerance(), que des clés
# `<table>/<colonne>` auraient masqués.
for (chemin_etape in c("etapes/validation/resultat/cellules/attendus",
                       "etapes/validation/resultat/cellules/taux_table",
                       "etapes/validation/resultat/statistiques/valeur",
                       "etapes/validation/resultat/sous_groupes/smr",
                       "etapes/importance_exclusions/resultat/retraits/exposition_centrale_retiree")) {
  for (autre in c("etape_non_listee", "homogeneite")) {
    chemin_autre <- sub("^etapes/[a-z_]+/", paste0("etapes/", autre, "/"), chemin_etape)
    verifier(sprintf("témoin : %s simulé sous une autre étape -> relevé par doubles_sans_tolerance()", chemin_autre), {
      g <- aplatis[["R8"]]
      if (!identical(unname(g$types[chemin_etape]), "double"))
        return(sprintf("%s de R8 : un chemin double attendu", chemin_etape))
      g$types[[chemin_autre]] <- g$types[[chemin_etape]]; g$valeurs[[chemin_autre]] <- g$valeurs[[chemin_etape]]
      !chemin_etape %in% doubles_sans_tolerance(aplatis[["R8"]]) && chemin_autre %in% doubles_sans_tolerance(g) &&
        !chemin_etape %in% doubles_sans_tolerance(g)
    })
  }
}
# Étape homogeneite (#168) : R11 et R12 la portent (plans de méthode ; références
# créées sur la CI, exécution 42465708495) ; ses clés `homogeneite/…` de TOLERANCES sont
# contrôlées ici sur une construction témoin (plan de R1 et étape homogeneite,
# segmentation sexe, entrée `reference`), en mémoire, sans écriture sous
# tests/reference/ : complétude (point 3.4), invariants (b) et (d) de #175,
# et chaque clé `homogeneite/…` classe au moins un chemin (aucune clé morte).
local({
  p <- plan_reference(graine = GRAINE_MONTE_CARLO_R8)
  p$etapes$homogeneite <- list(plage_ages = c(20, 90), tranches_age = c(20, 50, 70), replications = 99)
  g <- aplatir_construction(construire_table(jeu_ref$donnees, jeu_ref$roles, p))
  d <- names(g$types)[g$types == "double"]
  dh <- d[grepl("(^|/)etapes/homogeneite/", d)]
  cles_h <- names(TOLERANCES)[startsWith(names(TOLERANCES), "homogeneite/")]
  utilisees <- unique(unlist(lapply(dh, cles_de)))
  verifier("homogeneite (#168), construction témoin : tout double classé, par des clés homogeneite/ seules, une clé par chemin, aucune clé morte (point 3.4, #175)", {
    sans <- doubles_sans_tolerance(g)
    if (!length(dh)) "aucun double de l'étape homogeneite"
    else if (length(sans)) paste("sans tolérance :", paste(utils::head(sans, 5L), collapse = ", "))
    else if (length(mal <- doubles_etape_mal_classes(dh))) paste("mal classés :", paste(utils::head(mal, 5L), collapse = ", "))
    else if (length(m2 <- doubles_multi_cles(dh))) paste("plusieurs clés :", paste(utils::head(m2, 5L), collapse = ", "))
    else if (length(morte <- setdiff(cles_h, utilisees))) paste("clés mortes :", paste(morte, collapse = ", "))
    else TRUE
  })
})
# Colonnes qu'une clé nue classait avant #175 : pour chacune des 36 clés qui les
# remplacent, un chemin double qu'elle classe dans R6 est recopié en mémoire
# sous une étape non listée (etape_non_listee, fictive : `positionnement` a ses
# clés depuis #167 ; fiche/plan/etapes/etape_non_listee/ ou
# fiche/hypotheses_etape_non_listee/ pour la fiche). Le chemin recopié est
# relevé par doubles_sans_tolerance(), l'original ne l'est pas, et avec
# l'ancienne clé ajoutée en mémoire (sa classe est sans objet ici) le chemin
# recopié ne l'est plus : ce que la clé nue masquait. Rien n'est écrit sous
# tests/reference/.
ANCIENNES_CLES_NUES <- c(
  "etapes/exposition/resultat/exposition/exposition_jours" = "exposition_jours",
  "etapes/exposition/diagnostics/exposition_jours" = "exposition_jours",
  "etapes/exposition/parametres/delai_declaration" = "delai_declaration",
  "fiche/plan/delai_declaration" = "delai_declaration",
  "etapes/brut/parametres/niveau" = "niveau",
  "fiche/plan/etapes/brut/niveau" = "niveau",
  "fiche/hypotheses_brut/niveau" = "niveau",
  "etapes/brut/parametres/tolerance_effectif" = "tolerance_effectif",
  "fiche/hypotheses_brut/tolerance_effectif" = "tolerance_effectif",
  "etapes/exposition/resultat/exposition/exposition_centrale" = "exposition_centrale",
  "etapes/exposition/resultat/exposition/complement_initial_cellule" = "complement_initial_cellule",
  "etapes/exposition/resultat/exposition/complement_initial_fenetre" = "complement_initial_fenetre",
  "etapes/brut/resultat/poisson/exposition_centrale" = "exposition_centrale",
  "etapes/brut/resultat/poisson/taux" = "taux",
  "etapes/brut/resultat/binomial/exposition_initiale" = "exposition_initiale",
  "etapes/brut/resultat/binomial/taux" = "taux",
  "etapes/brut/resultat/kaplan_meier_sauts/age_exact" = "kaplan_meier_sauts/age_exact",
  "etapes/brut/resultat/kaplan_meier_sauts/variance_log_survie_cellule" = "kaplan_meier_sauts/variance_log_survie_cellule",
  stats::setNames(paste0("borne_", c("inf_exacte", "sup_exacte", "inf_asymptotique", "sup_asymptotique")),
                  paste0("etapes/brut/resultat/poisson/borne_", c("inf_exacte", "sup_exacte", "inf_asymptotique", "sup_asymptotique"))),
  stats::setNames(c("probabilite", paste0("probabilite_borne_", c("inf_exacte", "sup_exacte", "inf_asymptotique", "sup_asymptotique"))),
                  paste0("etapes/brut/resultat/poisson/", c("probabilite", paste0("probabilite_borne_", c("inf_exacte", "sup_exacte", "inf_asymptotique", "sup_asymptotique"))))),
  stats::setNames(paste0("borne_", c("inf_exacte", "sup_exacte", "inf_asymptotique", "sup_asymptotique")),
                  paste0("etapes/brut/resultat/binomial/borne_", c("inf_exacte", "sup_exacte", "inf_asymptotique", "sup_asymptotique"))),
  "etapes/brut/resultat/kaplan_meier/borne_inf_asymptotique" = "borne_inf_asymptotique",
  "etapes/brut/resultat/kaplan_meier/borne_sup_asymptotique" = "borne_sup_asymptotique",
  "etapes/brut/resultat/kaplan_meier/taux" = "kaplan_meier/taux",
  "etapes/brut/resultat/kaplan_meier/variance" = "kaplan_meier/variance",
  "etapes/brut/resultat/kaplan_meier_sauts/survie_cellule" = "kaplan_meier_sauts/survie_cellule")
chemin_autre_etape <- function(chemin) {
  if (startsWith(chemin, "fiche/plan/etapes/")) return(sub("^fiche/plan/etapes/[^/]+/", "fiche/plan/etapes/etape_non_listee/", chemin))
  if (identical(chemin, "fiche/plan/delai_declaration")) return("fiche/plan/etapes/etape_non_listee/delai_declaration")
  if (startsWith(chemin, "fiche/hypotheses_")) return(sub("^fiche/hypotheses_[^/]+/", "fiche/hypotheses_etape_non_listee/", chemin))
  sub("^etapes/[^/]+/", "etapes/etape_non_listee/", chemin)
}
# T42 (#430 ; spécification d'actuary-approfondi, § 2, G ; M655, P3 : R18
# reprend le jeu, le plan et la graine de R15) : toutes les grandeurs de
# etapes/ hors fermeture et coherence_regularite (et hors etapes/@noms, qui
# nomme l'étape fermeture) sont identiques entre R18 et R15.
verifier("T42 : R18 et R15, grandeurs de etapes/ hors fermeture, coherence_regularite et etapes/@noms identiques (même jeu, même plan, même graine ; #430)", {
  a <- aplatis[["R15"]]; b <- aplatis[["R18"]]
  if (is.null(a) || is.null(b)) return("R15 ou R18 non aplati")
  garde <- function(ch) ch[startsWith(ch, "etapes/") & !startsWith(ch, "etapes/@") &
                           !grepl("^etapes/(fermeture|coherence_regularite)(/|$)", ch)]
  ca <- garde(names(a$types)); cb <- garde(names(b$types))
  if (!identical(ca, cb)) "chemins différents"
  else if (!identical(a$types[ca], b$types[cb]) || !identical(a$valeurs[ca], b$valeurs[cb])) "valeurs ou types différents"
  else TRUE
})
# T70 (#431 ; spécification d'actuary-approfondi, commentaire 7337279363,
# § 2 ; M659, P-E : R19 reprend le jeu, le plan et la graine de R15) :
# toutes les grandeurs de etapes/ hors fermeture et coherence_regularite (et
# hors etapes/@noms) sont identiques entre R19 et R15.
verifier("T70 : R19 et R15, grandeurs de etapes/ hors fermeture, coherence_regularite et etapes/@noms identiques (même jeu, même plan, même graine ; #431)", {
  a <- aplatis[["R15"]]; b <- aplatis[["R19"]]
  if (is.null(a) || is.null(b)) return("R15 ou R19 non aplati")
  garde <- function(ch) ch[startsWith(ch, "etapes/") & !startsWith(ch, "etapes/@") &
                           !grepl("^etapes/(fermeture|coherence_regularite)(/|$)", ch)]
  ca <- garde(names(a$types)); cb <- garde(names(b$types))
  if (!identical(ca, cb)) "chemins différents"
  else if (!identical(a$types[ca], b$types[cb]) || !identical(a$valeurs[ca], b$valeurs[cb])) "valeurs ou types différents"
  else TRUE
})
# T79 (#433 ; spécification d'actuary-approfondi, commentaire 7348410036 :
# R20 reprend le jeu (§ 8, CK8) et le plan hors fermeture (§ 9) de R15, comme
# R18 et R19 ; réemploi de la graine de R15 confirmé par le mainteneur (M686),
# après l'admission a posteriori par actuary, #447) :
# toutes les grandeurs de etapes/ hors fermeture et coherence_regularite (et
# hors etapes/@noms) sont identiques entre R20 et R15.
verifier("T79 : R20 et R15, grandeurs de etapes/ hors fermeture, coherence_regularite et etapes/@noms identiques (même jeu, même plan, même graine ; #433)", {
  a <- aplatis[["R15"]]; b <- aplatis[["R20"]]
  if (is.null(a) || is.null(b)) return("R15 ou R20 non aplati")
  garde <- function(ch) ch[startsWith(ch, "etapes/") & !startsWith(ch, "etapes/@") &
                           !grepl("^etapes/(fermeture|coherence_regularite)(/|$)", ch)]
  ca <- garde(names(a$types)); cb <- garde(names(b$types))
  if (!identical(ca, cb)) "chemins différents"
  else if (!identical(a$types[ca], b$types[cb]) || !identical(a$valeurs[ca], b$valeurs[cb])) "valeurs ou types différents"
  else TRUE
})
# Invariants entre références de B59 (#530, #485, #529 ; plans définitifs
# d'actuary-approfondi de l'étape (R) de B59, visa du mainteneur du
# 12/12/2026, M941) : sur les objets construits (objets_b59), non sur les
# fichiers (écrits quand R25 à R27 étaient dans SANS_REFERENCE). L'étape marge suit
# table_unique et n'est lue par aucune étape ultérieure (la validation lit
# la table lissée) : hors l'étape marge et x$table, les étapes de R25 et de
# R26 sont celles de leur parent ; R27 porte une marge neutre (k = 1).
# `etapes_sans(x, sans)` : x$etapes sans les étapes nommées, et, dans
# coherence_regularite, sans la nature apres_marge (#540 : lignes de
# ordre_segments, ordre_segments_synthese, parametres/tables et
# parametres/statuts, diagnostics apres_marge_*), seule partie de l'étape
# qui lit la table après marge, et avec les noms et les statuts de la
# colonne etat (#550) et des colonnes etat_superieure et etat_inferieure
# (#557) sans marge des natures finale et unique ; le reste de l'étape est
# comparé tel quel.
sans_apres_marge <- function(e) {
  if (is.null(e)) return(e)
  hors <- function(d) { d <- d[d$nature != "apres_marge", , drop = FALSE]; rownames(d) <- NULL; d }
  for (el in c("ordre_segments", "ordre_segments_synthese")) e$resultat[[el]] <- hors(e$resultat[[el]])
  for (el in c("tables", "statuts")) e$parametres[[el]] <- hors(e$parametres[[el]])
  # Noms « avant marge » des natures finale et unique (#540, correction Q2)
  # ramenés à leur nom sans marge, seule autre différence admise.
  nm <- e$parametres$tables$nom
  for (k in c("NOM_TABLE_FINALE", "NOM_TABLE_FINALE_PAR_SEXE", "NOM_TABLE_UNIQUE"))
    nm[nm %in% getFromNamespace(paste0(k, "_AVANT_MARGE"), "tablexp")] <- getFromNamespace(k, "tablexp")
  e$parametres$tables$nom <- nm
  # Statuts de la colonne etat des natures finale (sans table unique) et
  # unique sous la marge (#550, textes T1 et T3) ramenés à leur texte sans
  # marge, de même.
  st <- e$parametres$statuts$statut
  for (n in c("finale", "unique")) {
    s0 <- getFromNamespace(if (n == "finale") "STATUTS_FINALE_COHERENCE" else "STATUTS_UNIQUE_COHERENCE", "tablexp")
    st[st %in% getFromNamespace(sprintf("STATUT_ETAT_%s_AVANT_MARGE", toupper(n)), "tablexp")] <-
      s0$statut[s0$table == "ages" & s0$grandeur == "etat"]
  }
  # Statuts des colonnes etat_superieure et etat_inferieure des natures
  # finale (sans table unique) et unique sous la marge (#557, textes F1 et
  # U1) ramenés à leur texte sans marge (F0, U0), élément par élément.
  for (n in c("FINALE", "UNIQUE")) {
    am <- getFromNamespace(sprintf("STATUT_ORDRE_%s_AVANT_MARGE", n), "tablexp")
    s0 <- getFromNamespace(sprintf("STATUT_ORDRE_%s", n), "tablexp")
    for (j in seq_along(am)) st[st %in% am[j]] <- s0[j]
  }
  e$parametres$statuts$statut <- st
  e$diagnostics <- e$diagnostics[!startsWith(names(e$diagnostics), "apres_marge_")]
  e
}
etapes_sans <- function(x, sans) {
  e <- x$etapes[setdiff(names(x$etapes), sans)]
  if (!is.null(e$coherence_regularite)) e$coherence_regularite <- sans_apres_marge(e$coherence_regularite)
  e
}
verifier("R25 et R18 : x$etapes identical() hors l'étape marge et hors la nature apres_marge de coherence_regularite (#540) (plan de R18 avec une marge sur q_x : même jeu, même plan hors marge, même graine ; x$table non comparée ; #530)", {
  a <- objets_b59[["R18"]]; b <- objets_b59[["R25"]]
  if (is.null(a) || is.null(b)) return("R18 ou R25 non construit")
  if (is.null(b$etapes$marge)) return("R25 sans étape marge")
  if (!identical(names(etapes_sans(a, "marge")), names(etapes_sans(b, "marge")))) "étapes différentes"
  else if (!identical(etapes_sans(a, "marge"), etapes_sans(b, "marge"))) "étapes hors marge différentes"
  else TRUE
})
# R36 (#531), sur l'objet construit, indépendamment du fichier.
verifier("R36 contre R35 (identité exacte) : étapes identical() hors marge et hors la nature apres_marge de coherence_regularite (mêmes tirages, mêmes 17 réplications refusées) ; table avant marge égale à celle de R35 ; marge par quantile sous 1 pour les deux tables, rente après marge égale à son quantile à 1e-12 (#531)", {
  a <- objets_b75$R35; b <- objets_b76$R36; m <- b$etapes$marge$resultat; q <- m$quantile
  if (!identical(etapes_sans(b, "marge"), etapes_sans(a, "marge"))) "étapes hors marge différentes"
  else if (!identical(setdiff(names(b$etapes), names(a$etapes)), "marge")) "étapes différentes"
  else identical(m$valeurs_marge$qx_avant, a$table$valeurs$qx) && identical(b$table$marge$facteur_marge, q$facteur_marge) &&
    all(q$facteur_marge < 1) && identical(q$replications_utiles, c(383L, 383L)) &&
    all(abs(q$grandeur_apres - q$grandeur_quantile) <= 1e-12 * q$grandeur_quantile)
})
verifier("R25, R26 et R27 : facteur déclaré au plan recopié au bit près, table par table, dans x$table$marge et dans etapes/marge/resultat/tables (#531 ; ADR 0009, annotation du 28/12/2026, (c) : compense le passage des deux clés facteur_marge d'exacte à optimisation)", {
  defauts <- unlist(lapply(c("R25", "R26", "R27"), function(id) {
    x <- objets_b59[[id]]
    if (is.null(x$etapes$marge)) return(paste(id, ": non construit ou sans étape marge"))
    pm <- x$fiche$plan$etapes$marge
    des <- list(sexe = pm$cle_sexe, segment = pm$cle_segment)
    cle <- function(d) do.call(paste, c(list("table"), unname(lapply(d, as.character)), list(sep = "\r")))
    recopies <- list("table/marge" = x$table$marge, "etapes/marge/resultat/tables" = x$etapes$marge$resultat$tables)
    unlist(lapply(names(recopies), function(n) {
      d <- recopies[[n]]
      roles <- intersect(names(des), names(d))
      if (nrow(d) != length(pm$facteur) || !identical(d$facteur_marge, pm$facteur[match(cle(d[roles]), cle(des[roles]))]))
        paste(id, n)
    }))
  }))
  if (length(defauts)) paste(defauts, collapse = " ; ") else TRUE
})
verifier("R26 et R21 : x$etapes identical() hors l'étape marge, hors la nature apres_marge de coherence_regularite (#540), hors table_unique/resultat/effet_structure_valeur et effet_structure_valeur_ages (non NULL dans R26 : structure par sexe déclarée) et hors l'écho table_unique/parametres/effet_structure et structure_* (structure_declaree dans R26, #485) (plan de R21 avec une structure déclarée et une marge sur l'intensité ; x$table non comparée ; #530, #485)", {
  a <- objets_b59[["R21"]]; b <- objets_b59[["R26"]]
  if (is.null(a) || is.null(b)) return("R21 ou R26 non construit")
  if (is.null(b$etapes$marge)) return("R26 sans étape marge")
  r <- b$etapes$table_unique$resultat
  if (is.null(r$effet_structure_valeur) || is.null(r$effet_structure_valeur_ages))
    return("R26 : effet_structure_valeur ou effet_structure_valeur_ages NULL (structure déclarée non exercée)")
  if (!identical(b$etapes$table_unique$parametres$effet_structure, "structure_declaree"))
    return("R26 : écho etapes/table_unique/parametres/effet_structure différent de structure_declaree")
  hors_effet <- function(x) {
    e <- etapes_sans(x, "marge")
    pt <- e$table_unique$parametres
    e$table_unique$parametres <- pt[!(names(pt) == "effet_structure" | startsWith(names(pt), "structure_"))]
    e$table_unique$resultat <- e$table_unique$resultat[setdiff(names(e$table_unique$resultat),
                                                               c("effet_structure_valeur", "effet_structure_valeur_ages"))]
    e
  }
  ea <- hors_effet(a); eb <- hors_effet(b)
  if (!identical(names(ea), names(eb))) "étapes différentes"
  else if (!identical(ea, eb)) "étapes hors marge et hors effet de structure différentes"
  else TRUE
})
verifier("R27 et R23 : six premiers éléments de x$table identical() (marge neutre, k = 1) ; lignes d'état imprimee de comparaison/resultat/qx (sous les deux lectures) identical() à la ligne de lecture imprimee de R23 de même clé (qx_comparaison, age_lu, qx_experience ; état imprimee dans R23) (#529, #530)", {
  a <- objets_b59[["R23"]]; b <- objets_b59[["R27"]]
  if (is.null(a) || is.null(b)) return("R23 ou R27 non construit")
  if (length(b$table) < 7L || !identical(names(a$table)[1:6], names(b$table)[1:6]))
    return(sprintf("éléments de x$table : %s contre %s", paste(names(a$table), collapse = ", "), paste(names(b$table), collapse = ", ")))
  if (!identical(a$table[1:6], b$table[1:6])) return("six premiers éléments de x$table différents")
  q3 <- a$etapes$comparaison$resultat$qx; q7 <- b$etapes$comparaison$resultat$qx
  cle <- function(q) paste(q$porteur, q$comparaison, q$table, q$sexe_table, q$decalages, q$generation, q$age, sep = "|")
  imprimee <- tablexp:::ETATS_SUITE_FERMEE[["imprimee"]]
  k7 <- which(q7$etat_comparaison %in% imprimee)
  k3 <- which(q3$lecture == "imprimee")
  if (!length(k7) || anyDuplicated(cle(q3)[k3])) return("lignes imprimee de R27 absentes ou clés de R23 répétées")
  j <- k3[match(cle(q7)[k7], cle(q3)[k3])]
  if (anyNA(j)) return(sprintf("%d ligne(s) d'état imprimee de R27 sans ligne de R23", sum(is.na(j))))
  if (!all(q3$etat_comparaison[j] %in% imprimee)) "lignes de R23 appariées hors de l'état imprimee"
  else if (!identical(q7$qx_comparaison[k7], q3$qx_comparaison[j]) || !identical(q7$age_lu[k7], q3$age_lu[j]) ||
           !identical(q7$qx_experience[k7], q3$qx_experience[j])) "valeurs des lignes d'état imprimee différentes"
  else TRUE
})
# Invariants entre références de B65 (#588, #589 ; plans d'actuary-approfondi
# de l'étape (R) de B65, P1 et P2 acceptés par le mainteneur le 17/12/2026) :
# sur les objets construits (objets_b65), non sur les fichiers (R28 et R29
# étaient dans SANS_REFERENCE). R28 et R29 reprennent le plan de R10 (même entrée,
# mêmes exclusions, même graine) ; seuls la méthode et la table de référence
# (TD 88-90 embarquée, clé td, au lieu de la table importée de R8) changent :
# les étapes en amont du positionnement, l'importance des exclusions (qui ne
# lit pas la table), l'empreinte des données, les diagnostics du
# positionnement et les colonnes de cellules qui ne dépendent pas de la
# table sont ceux de R10.
COLONNES_CELLULES_B65 <- c("sexe", "age", "exposition_centrale", "evenements", "etat")
for (id in c("R28", "R29")) {
  verifier(sprintf("%s et R10 : etapes donnees, exposition, brut et importance_exclusions, positionnement/diagnostics, fiche/empreintes/donnees et colonnes %s de positionnement/resultat/cellules identical() (plan de R10 sous la méthode %s, sur TD 88-90 ; #%s)",
                   id, paste(COLONNES_CELLULES_B65, collapse = ", "), if (id == "R28") "brass" else "glm_reference",
                   if (id == "R28") "588" else "589"), {
    a <- objets_b65[["R10"]]; b <- objets_b65[[id]]
    if (is.null(a) || is.null(b)) return(sprintf("R10 ou %s non construit", id))
    ecarts <- c(
      if (!identical(b$etapes$positionnement$parametres$methode, if (id == "R28") "brass" else "glm_reference")) "méthode",
      vapply(c("donnees", "exposition", "brut", "importance_exclusions"), function(e)
        if (identical(a$etapes[[e]], b$etapes[[e]])) "" else paste("étape", e), ""),
      if (!identical(a$etapes$positionnement$diagnostics, b$etapes$positionnement$diagnostics)) "positionnement/diagnostics",
      if (!identical(a$fiche$empreintes$donnees, b$fiche$empreintes$donnees)) "fiche/empreintes/donnees",
      if (!identical(a$etapes$positionnement$resultat$cellules[COLONNES_CELLULES_B65],
                     b$etapes$positionnement$resultat$cellules[COLONNES_CELLULES_B65])) "colonnes de cellules")
    ecarts <- ecarts[nzchar(ecarts)]
    if (length(ecarts)) paste(ecarts, collapse = ", ") else TRUE
  })
  verifier(sprintf("%s : table finale = table positionnée (x$table$valeurs$qx identical() à positionnement/resultat/table_positionnee$qx), taux_positionne de la validation identical() à celui du positionnement, aucun tirage Monte-Carlo (monte_carlo$tirages_effectues = 0L) (#%s)",
                   id, if (id == "R28") "588" else "589"), {
    b <- objets_b65[[id]]
    if (is.null(b)) return(sprintf("%s non construit", id))
    rp <- b$etapes$positionnement$resultat
    ecarts <- c(
      if (!identical(b$table$valeurs$qx, rp$table_positionnee$qx)) "qx de la table finale",
      if (!identical(b$etapes$validation$resultat$cellules$taux_positionne, rp$cellules$taux_positionne)) "taux_positionne de la validation",
      if (!identical(b$etapes$validation$resultat$monte_carlo$tirages_effectues, 0L)) "tirages Monte-Carlo effectués")
    if (length(ecarts)) paste(ecarts, collapse = ", ") else TRUE
  })
}
verifier("R28 et R29 : positionnement/resultat/cellules identical() hors taux_positionne et attendus_positionnes ; table_positionnee[sexe, age, qx_reference] identical() (même plan, même table, méthodes brass et glm_reference ; #588, #589)", {
  a <- objets_b65[["R28"]]; b <- objets_b65[["R29"]]
  if (is.null(a) || is.null(b)) return("R28 ou R29 non construit")
  ca <- a$etapes$positionnement$resultat$cellules; cb <- b$etapes$positionnement$resultat$cellules
  hors <- c("taux_positionne", "attendus_positionnes")
  ta <- a$etapes$positionnement$resultat$table_positionnee; tb <- b$etapes$positionnement$resultat$table_positionnee
  k <- c("sexe", "age", "qx_reference")
  if (!all(hors %in% names(ca)) || !identical(names(ca), names(cb))) "colonnes de cellules"
  else if (!identical(ca[setdiff(names(ca), hors)], cb[setdiff(names(cb), hors)])) "cellules hors taux et attendus positionnés"
  else if (!identical(ta[k], tb[k])) "table_positionnee[sexe, age, qx_reference]"
  else TRUE
})
verifier("R29 : somme des attendus positionnés des cellules retenues égale aux décès observés, par segment, à 1e-10 en relatif (équation du score de beta0, lien canonique ; #589)", {
  b <- objets_b65[["R29"]]
  if (is.null(b)) return("R29 non construit")
  cl <- b$etapes$positionnement$resultat$cellules
  cl <- cl[cl$etat == "retenue", , drop = FALSE]
  A <- tapply(cl$attendus_positionnes, cl$sexe, sum); O <- tapply(cl$evenements, cl$sexe, sum)
  e <- abs(A - O) / O
  if (length(A) != 2L || !identical(names(A), names(O)) || any(O <= 0)) "segments ou décès observés"
  else if (any(!is.finite(e) | e > 1e-10)) sprintf("écart relatif maximal %.3g", max(e))
  else TRUE
})
verifier("témoins des clés nues retirées : 36 chemins (un par clé qualifiée) de R6, 23 anciennes clés", {
  length(ANCIENNES_CLES_NUES) == 36L && length(unique(ANCIENNES_CLES_NUES)) == 23L && !anyDuplicated(names(ANCIENNES_CLES_NUES)) &&
    !any(ANCIENNES_CLES_NUES %in% names(TOLERANCES)[!grepl("/", names(TOLERANCES), fixed = TRUE)])
})
for (chemin_ancien in names(ANCIENNES_CLES_NUES)) {
  ancienne <- ANCIENNES_CLES_NUES[[chemin_ancien]]
  chemin_autre <- chemin_autre_etape(chemin_ancien)
  verifier(sprintf("témoin : %s simulé sous une étape non listée (%s) -> relevé par doubles_sans_tolerance(), que la clé %s aurait masqué", chemin_ancien, chemin_autre, ancienne), {
    g <- aplatis[["R6"]]
    if (!identical(unname(g$types[chemin_ancien]), "double")) return(sprintf("%s de R6 : un chemin double attendu", chemin_ancien))
    if (chemin_autre %in% names(g$types)) return(sprintf("%s déjà présent dans R6", chemin_autre))
    g$types[[chemin_autre]] <- g$types[[chemin_ancien]]; g$valeurs[[chemin_autre]] <- g$valeurs[[chemin_ancien]]
    masque <- c(TOLERANCES, stats::setNames(0, ancienne))
    !chemin_ancien %in% doubles_sans_tolerance(g) && chemin_autre %in% doubles_sans_tolerance(g) &&
      !chemin_autre %in% doubles_sans_tolerance(g, masque)
  })
}
# Témoins des invariants de structure (#175), sur des copies en mémoire : une
# clé nue fait échouer (a) ; une clé non qualifiée par l'étape ou une clé d'une
# autre étape classant un chemin d'une étape fait échouer (b) ; une clé non
# qualifiée par fiche/ classant un chemin de la fiche, (c) ; deux clés pour un
# même chemin, (d). Les invariants sont d'abord vrais sur TOLERANCES.
verifier("témoin : une clé nue ajoutée en mémoire à TOLERANCES -> (a) l'identifie", {
  identical(cles_nues(), character(0)) && identical(cles_nues(c(TOLERANCES, taux = 1e-14)), "taux")
})
verifier("témoin : une clé non qualifiée par l'étape, ou d'une autre étape, classant un chemin de brut -> (b) le relève", {
  d <- names(aplatis[["R6"]]$types)[aplatis[["R6"]]$types == "double"]
  c1 <- "etapes/brut/resultat/poisson/taux"
  c2 <- "etapes/brut/positionnement/resultat/cellules/exposition_centrale"
  if (!c1 %in% d) return(sprintf("%s absent de R6", c1))
  # chemin seul classé par la clé d'une autre étape (positionnement/…), sans clé de brut
  c2_cle <- c(TOLERANCES, "positionnement/resultat/cellules/exposition_centrale" = 1e-14)
  # clé nue et clé non qualifiée qui s'ajoutent à la clé qualifiée du chemin
  identical(doubles_etape_mal_classes(d), character(0)) &&
    identical(doubles_etape_mal_classes(c1, c(TOLERANCES, taux = 1e-14)), c1) &&
    identical(doubles_etape_mal_classes(c1, c(TOLERANCES, "poisson/taux" = 1e-14)), c1) &&
    identical(doubles_etape_mal_classes(c2, TOLERANCES), c2) &&
    identical(doubles_etape_mal_classes(c2, c2_cle), c2)
})
verifier("témoin : une clé non qualifiée par fiche/ classant un chemin de la fiche -> (c) le relève", {
  d <- names(aplatis[["R6"]]$types)[aplatis[["R6"]]$types == "double"]
  c1 <- "fiche/hypotheses_brut/niveau"
  if (!c1 %in% d) return(sprintf("%s absent de R6", c1))
  identical(doubles_fiche_mal_classes(d), character(0)) &&
    identical(doubles_fiche_mal_classes(c1, c(TOLERANCES, "hypotheses_brut/niveau" = 0)), c1) &&
    identical(doubles_fiche_mal_classes(c1, c(TOLERANCES, niveau = 0)), c1)
})
verifier("témoin : une clé non qualifiée par table/ classant un double de la table finale -> (e) le relève (#430, T43)", {
  c1 <- "table/valeurs/qx"
  identical(doubles_table_mal_classes(c1), character(0)) &&
    identical(doubles_table_mal_classes(c1, c(TOLERANCES, "valeurs/qx" = 1e-3)), c1) &&
    identical(doubles_table_mal_classes(c1, TOLERANCES[names(TOLERANCES) != c1]), c1) &&
    identical(doubles_table_mal_classes("table/valeurs/autre"), "table/valeurs/autre")
})
verifier("témoin : un chemin classé par deux clés -> (d) le relève", {
  d <- names(aplatis[["R6"]]$types)[aplatis[["R6"]]$types == "double"]
  c1 <- "etapes/brut/resultat/poisson/taux"
  identical(doubles_multi_cles(d), character(0)) &&
    identical(doubles_multi_cles(c1, c(TOLERANCES, taux = 1e-14)), c1)
})
# Un plan listé dans SANS_REFERENCE et sans fichier n'a pas de référence
# commitée à lire : son objet aplati est contrôlé par la boucle des plans
# (aucun double sans classe de tolérance).
restes_commites <- function() lapply(Filter(function(p) file.exists(file.path(DOSSIER_REFERENCES, paste0(p$identifiant, ".tsv"))) ||
                                                    !p$identifiant %in% names(SANS_REFERENCE), tous_plans_reference()), function(p) {
  f <- file.path(DOSSIER_REFERENCES, paste0(p$identifiant, ".tsv"))
  if (!file.exists(f)) return(paste("absent :", f))
  doubles_sans_tolerance(lire_reference(f))
})
restes_vides <- function(restes)
  if (all(lengths(restes) == 0L)) TRUE else paste(names(restes)[lengths(restes) > 0L], collapse = ", ")
nom_restes <- "tolérances : aucun double sans tolérance déclarée dans les références commitées (table sans clé integer)"
# Plans en transition (#47) : tant que la référence commitée porte un double
# que les transitions admettent (type converti depuis double, ou retrait), ce
# reste est admis par un test ordinaire et le test strict est un échec
# attendu. Une fois les références régénérées, il n'y a plus de reste : le test
# strict est ordinaire (un plan resté listé est relevé par controler_plan()).
restes <- restes_commites()
if (length(plans_en_transition(TRANSITIONS_EN_COURS)) && any(lengths(restes) > 0L)) {
  verifier("tolérances : dans les références à régénérer, seuls les doubles des chemins admis par les transitions (type converti depuis double, retrait) restent sans tolérance déclarée",
           restes_vides(restes_hors_transitions(restes, TRANSITIONS_EN_COURS)))
  echec_attendu(nom_restes, issue_des_restes(TRANSITIONS_EN_COURS), restes_vides(restes))
} else verifier(nom_restes, restes_vides(restes))
# Règle élément par élément (seconde annotation, (c)) : mesure d'actuary,
# a = c(Inf, 0, 0.1 + 0.2), b = c(Inf, 0, 0.3), tol = 1e-14 -> égaux ;
# Inf contre -Inf et NA contre NaN restent des écarts (structure).
# Grandeurs minimales, empreinte des données comprise (exigée des deux côtés).
mini <- function(v) list(types = c("fiche/empreintes/donnees" = "character", x = "double"),
                         valeurs = list("fiche/empreintes/donnees" = strrep("a", 32L), x = v))
verifier("témoin : empreinte des données absente d'un côté ou des deux -> échec (point 3.2)", {
  sans <- function(g) list(types = g$types[-1L], valeurs = g$valeurs[-1L])
  r1 <- comparer_references(mini(1), sans(mini(1)), c(x = 0)); r2 <- comparer_references(sans(mini(1)), sans(mini(1)), c(x = 0))
  !r1$ok && !r2$ok && any(grepl("empreinte des donn", r1$structure, fixed = TRUE, useBytes = TRUE)) &&
    sum(grepl("empreinte des donn", r2$structure, fixed = TRUE, useBytes = TRUE)) == 2L &&
    comparer_references(mini(1), mini(1), c(x = 0))$ok
})
verifier("témoin : Inf contre Inf égal, 0 contre 0 égal, 0.1 + 0.2 contre 0.3 sous tolérance (élément par élément)", {
  r <- comparer_references(mini(c(Inf, 0, 0.1 + 0.2)), mini(c(Inf, 0, 0.3)), c(x = 1e-14))
  isTRUE(attendu(r, TRUE, "x", "sous tolérance")) && identical(r$grandeurs$n_differents[r$grandeurs$chemin == "x"], 1L) &&
    identical(r$grandeurs$position[r$grandeurs$chemin == "x"], 3L)
})
verifier("témoin : Inf de la base (variance_log_survie_cellule) comparé à lui-même : identique", {
  c_ <- "etapes/brut/resultat/kaplan_meier_sauts/variance_log_survie_cellule"
  any(is.infinite(ref0$valeurs[[c_]])) && meme(verdict(comparer_references(ref0, base), c_), "identique")
})
for (cas in list(list(a = Inf, b = -Inf, nom = "Inf contre -Inf"), list(a = NA_real_, b = NaN, nom = "NA contre NaN"),
                 list(a = 1, b = Inf, nom = "fini contre Inf"), list(a = 0, b = 1e-300, nom = "zéro contre non nul"),
                 list(a = 1, b = -1, nom = "signes opposés"))) {
  verifier(sprintf("témoin : %s -> écart, même à la tolérance 1e-12", cas$nom), {
    r <- comparer_references(mini(cas$a), mini(cas$b), c(x = 1e-12))
    attendu(r, FALSE, "x", "écart")
  })
}
# Règle absolue à une échelle déclarée et régime de comparaison (ADR 0009,
# annotation du 26/11/2026, (g) 2 et 3 ; #243) : témoins sur des copies
# temporaires de R15 et de R16 (fichiers copiés puis lus ; rien n'est écrit
# sous tests/reference/). Chaque copie altérée repasse par le fichier
# (par_fichier()). S est lue du côté de la référence ; la borne d'un élément
# est tau x facteur x S.
copie_reference <- function(id) {
  f <- tempfile(paste0("reference_", id, "_"), fileext = ".tsv"); on.exit(unlink(f))
  file.copy(file.path(DOSSIER_REFERENCES, paste0(id, ".tsv")), f)
  lire_reference(f)
}
REF15 <- copie_reference("R15"); REF16 <- copie_reference("R16")
modifier <- function(ref, chemin, i, valeur) { ref$valeurs[[chemin]][i] <- valeur; ref }
CH_R0 <- "etapes/lissage/resultat/segments/residu_conservation_0"
CH_R1 <- "etapes/lissage/resultat/segments/residu_conservation_1"
CH_STAT <- "etapes/validation/resultat/statistiques/valeur"
CH_D1 <- "etapes/coherence_regularite/resultat/ages/delta1"
CH_D2 <- "etapes/coherence_regularite/resultat/ages/delta2"
CH_ECART <- "etapes/coherence_regularite/resultat/ordre_segments/ecart"
ligne_stat <- function(ref, stat, grandeur) {
  d <- dirname_chemin(CH_STAT)
  which(ref$valeurs[[joindre(d, "statistique")]] == stat & ref$valeurs[[joindre(d, "grandeur")]] == grandeur)
}
# Un élément couvert par cas : premier élément fini (ligne smr/ecart pour
# statistiques/valeur), sa borne tau x facteur x S lue sur la référence.
CAS_ABSOLUS <- list(
  list(ref = REF16, chemin = CH_R0, i = 1L), list(ref = REF16, chemin = CH_R1, i = 2L),
  list(ref = REF16, chemin = CH_STAT, i = ligne_stat(REF16, "smr", "ecart")),
  list(ref = REF15, chemin = CH_D1, i = which(is.finite(REF15$valeurs[[CH_D1]]))[1L]),
  list(ref = REF15, chemin = CH_D2, i = which(is.finite(REF15$valeurs[[CH_D2]]))[1L]),
  list(ref = REF15, chemin = CH_ECART, i = which(is.finite(REF15$valeurs[[CH_ECART]]))[1L]))
borne_de <- function(cas) {
  e <- echelle_de(cas$chemin, cas$ref)
  e$tau[cas$i] * e$facteur[cas$i] * e$S[cas$i]
}
for (cas in CAS_ABSOLUS) for (q in c(0.9, 1.1)) {
  attendu_v <- if (q < 1) "sous tolérance" else "écart"
  verifier(sprintf("témoin (règle absolue) : %s, élément %d, altéré de %.1f tau x facteur x S -> « %s »", cas$chemin, cas$i, q, attendu_v), {
    a <- cas$ref$valeurs[[cas$chemin]][cas$i]
    r <- comparer_references(cas$ref, par_fichier(modifier(cas$ref, cas$chemin, cas$i, a + q * borne_de(cas))))
    attendu(r, q < 1, cas$chemin, attendu_v)
  })
}
for (cas in CAS_ABSOLUS[c(1L, 3L, 6L)]) {
  verifier(sprintf("témoin (règle absolue) : %s, changement de signe sous la borne (0,3 contre -0,3 tau x facteur x S) -> « sous tolérance »", cas$chemin), {
    B <- borne_de(cas)
    ref <- par_fichier(modifier(cas$ref, cas$chemin, cas$i, 0.3 * B))
    attendu(comparer_references(ref, par_fichier(modifier(cas$ref, cas$chemin, cas$i, -0.3 * B))), TRUE, cas$chemin, "sous tolérance")
  })
  verifier(sprintf("témoin (règle absolue) : %s, zéro contre non nul sous la borne (0 contre 0,5 tau x facteur x S) -> « sous tolérance »", cas$chemin), {
    B <- borne_de(cas)
    ref <- par_fichier(modifier(cas$ref, cas$chemin, cas$i, 0))
    attendu(comparer_references(ref, par_fichier(modifier(cas$ref, cas$chemin, cas$i, 0.5 * B))), TRUE, cas$chemin, "sous tolérance")
  })
}
verifier("témoin (règle absolue) : autre ligne de statistiques/valeur (smr/smr), non couverte, altérée de 2e-10 en relatif -> « écart » (règle relative, classe 1e-10 depuis #509)", {
  i <- ligne_stat(REF16, "smr", "smr")
  r <- comparer_references(REF16, par_fichier(modifier(REF16, CH_STAT, i, REF16$valeurs[[CH_STAT]][i] * (1 + 2e-10))))
  isTRUE(attendu(r, FALSE, CH_STAT, "écart")) && identical(r$grandeurs$position[r$grandeurs$chemin == CH_STAT], i)
})
verifier("témoin (règle absolue) : valeur non finie (NaN) à un élément couvert -> écart structurel inchangé (position des valeurs non finies)", {
  r <- comparer_references(REF16, par_fichier(modifier(REF16, CH_R0, 1L, NaN)))
  isTRUE(attendu(r, FALSE, CH_R0, "écart")) && any(startsWith(r$structure, paste0(CH_R0, " : position des valeurs non finies")))
})
# Déclarations d'échelle invalides : (ix) sélection vide ou ambiguë, (vii)
# échelle absente, (viii) échelle nulle, négative ou non finie, (x) plage
# d'âges au-delà de 120 ; verdict « déclaration d'échelle invalide », plan en
# échec, même si le vecteur est identique ; jamais de repli.
avec_declaration <- function(ligne, selection, echelle) {
  e <- ECHELLES_ABSOLUES; k <- match(ligne, e$cle); e$selection[k] <- selection; e$echelle[k] <- echelle; e
}
invalide_attendu <- function(r, chemin) {
  if (r$ok) return("ok = TRUE au lieu de FALSE")
  v <- verdict(r, chemin)
  if (!identical(v, VERDICT_ECHELLE_INVALIDE)) return(sprintf("verdict « %s » pour %s", paste(v, collapse = ""), chemin))
  if (!any(startsWith(r$echelles_invalides, paste0(chemin, " : ")))) return("raison non relevée dans echelles_invalides")
  if (!any(grepl("DÉCLARATION D'ÉCHELLE INVALIDE", imprimer_comparaison(r), fixed = TRUE, useBytes = TRUE))) return("raison non imprimée")
  TRUE
}
CLE_STAT <- "validation/resultat/statistiques/valeur"
CLE_R0 <- "lissage/resultat/segments/residu_conservation_0"
for (cas in list(
  list(nom = "sélection vide (statistique=smr;grandeur=inexistante)", ech = avec_declaration(CLE_STAT, "statistique=smr;grandeur=inexistante", "statistique=smr;grandeur=observes"), chemin = CH_STAT),
  list(nom = "sélection ambiguë (statistique=smr)", ech = avec_declaration(CLE_STAT, "statistique=smr", "statistique=smr;grandeur=observes"), chemin = CH_STAT),
  list(nom = "échelle d'une sélection absente (grandeur=absente)", ech = avec_declaration(CLE_STAT, "statistique=smr;grandeur=ecart", "statistique=smr;grandeur=absente"), chemin = CH_STAT),
  list(nom = "échelle égale à la sélection", ech = avec_declaration(CLE_STAT, "statistique=smr;grandeur=ecart", "statistique=smr;grandeur=ecart"), chemin = CH_STAT),
  list(nom = "colonne de sélection absente (colonne_absente=smr)", ech = avec_declaration(CLE_STAT, "colonne_absente=smr", "statistique=smr;grandeur=observes"), chemin = CH_STAT),
  list(nom = "colonne soeur d'échelle absente (evenements_absents)", ech = avec_declaration(CLE_R0, NA_character_, "evenements_absents"), chemin = CH_R0),
  list(nom = "colonne soeur d'échelle de type character (sexe)", ech = avec_declaration(CLE_R0, NA_character_, "sexe"), chemin = CH_R0))) {
  verifier(sprintf("témoin (règle absolue) : %s -> « déclaration d'échelle invalide », plan en échec (vecteur identique)", cas$nom),
           invalide_attendu(comparer_references(REF16, REF16, echelles = cas$ech), cas$chemin))
}
CH_EVEN <- "etapes/lissage/resultat/segments/evenements"
CH_QX15 <- "etapes/coherence_regularite/resultat/ages/qx"
CH_GSUP <- "etapes/coherence_regularite/resultat/ordre_segments/g_superieure"
for (cas in list(
  list(nom = "evenements nul", ref = modifier(REF16, CH_EVEN, 1L, 0L), chemins = c(CH_R0, CH_R1)),
  list(nom = "evenements négatif", ref = modifier(REF16, CH_EVEN, 1L, -5L), chemins = c(CH_R0, CH_R1)),
  list(nom = "evenements manquant (NA, non fini)", ref = modifier(REF16, CH_EVEN, 1L, NA_integer_), chemins = c(CH_R0, CH_R1)),
  list(nom = "ligne smr/observes nulle", ref = modifier(REF16, CH_STAT, ligne_stat(REF16, "smr", "observes"), 0), chemins = CH_STAT),
  list(nom = "ligne smr/observes négative", ref = modifier(REF16, CH_STAT, ligne_stat(REF16, "smr", "observes"), -1), chemins = CH_STAT),
  list(nom = "qx non fini (Inf)", ref = modifier(REF15, CH_QX15, which(is.finite(REF15$valeurs[[CH_D1]]) & is.finite(REF15$valeurs[[CH_D2]]))[1L], Inf),
       chemins = c(CH_D1, CH_D2)),
  list(nom = "g_superieure non finie (NaN)", ref = modifier(REF15, CH_GSUP, which(is.finite(REF15$valeurs[[CH_ECART]]))[1L], NaN), chemins = CH_ECART),
  list(nom = "plage_ages du lissage au-delà de 120 (20 à 121)", ref = modifier(REF16, CHEMIN_PLAGE_LISSAGE, 2L, 121), chemins = CH_R1))) {
  verifier(sprintf("témoin (règle absolue) : échelle invalide côté référence (%s) -> « déclaration d'échelle invalide » sur %s, plan en échec", cas$nom,
                   paste(basename(cas$chemins), collapse = " et ")), {
    ref <- par_fichier(cas$ref)
    r <- comparer_references(ref, ref)
    v <- vapply(cas$chemins, function(ch) isTRUE(invalide_attendu(r, ch)), NA)
    autres <- r$grandeurs$verdict == VERDICT_ECHELLE_INVALIDE & !r$grandeurs$chemin %in% cas$chemins
    if (all(v) && !any(autres)) TRUE else
      sprintf("invalides : %s", paste(r$grandeurs$chemin[r$grandeurs$verdict == VERDICT_ECHELLE_INVALIDE], collapse = ", "))
  })
}
verifier("témoin (règle absolue) : plage_ages du lissage à 120 -> déclaration valide (borne incluse) ; residu_conservation_0 non concerné par (x)", {
  ref <- par_fichier(modifier(REF16, CHEMIN_PLAGE_LISSAGE, 2L, 120))
  r <- comparer_references(ref, ref)
  ref2 <- par_fichier(modifier(REF16, CHEMIN_PLAGE_LISSAGE, 2L, 121))
  r2 <- comparer_references(ref2, ref2)
  isTRUE(r$ok) && !length(r$echelles_invalides) && identical(verdict(r2, CH_R0), "identique")
})
verifier("témoin (invariants de la déclaration) : clé absente de TOLERANCES (i), classe inconnue (ii), facteur nul (iii), couple répété et grammaire (iv), déclaration morte (v) -> défauts", {
  e <- ECHELLES_ABSOLUES
  e_i <- rbind(e, data.frame(cle = "lissage/resultat/segments/inexistante", selection = NA_character_, echelle = "evenements",
                             facteur = 1, classe = "abs_1e-10", echelle_nulle = FALSE, stringsAsFactors = FALSE))
  e_ii <- e; e_ii$classe[1L] <- "abs_1e-11"
  e_iii <- e; e_iii$facteur[2L] <- 0
  e_iv <- rbind(e, e[1L, ])
  e_g <- e; e_g$selection[3L] <- "statistique==smr"
  d_i <- defauts_echelles(e_i); d_ii <- defauts_echelles(e_ii); d_iii <- defauts_echelles(e_iii)
  d_iv <- defauts_echelles(e_iv); d_g <- defauts_echelles(e_g)
  d_v <- defauts_echelles(references = REFERENCES_LUES["R1"])
  any(grepl("(i)", d_i, fixed = TRUE)) && any(grepl("(ii)", d_ii, fixed = TRUE)) && any(grepl("(iii)", d_iii, fixed = TRUE)) &&
    any(grepl("répété", d_iv, fixed = TRUE, useBytes = TRUE)) && any(grepl("grammaire", d_g, fixed = TRUE)) &&
    length(d_v) == 20L && all(grepl("(v)", d_v, fixed = TRUE)) && !length(defauts_echelles())
})
# Échelle nulle admise, ligne par ligne (annotation du 13/12/2026, B3 (a) ; #542) :
# les trois écarts de la marge, là où S = 0 sous une valeur de référence nulle
# (±0 confondus), comparaison exacte ; S = 0 ailleurs, ou sous une valeur non
# nulle, reste une déclaration invalide, sans repli. Témoins sur R26 (un ou deux
# éléments S = 0 par clé, valeur de référence nulle).
REF26 <- copie_reference("R26")
CLES_MARGE_NULLE <- ECHELLES_ABSOLUES$cle[ECHELLES_ABSOLUES$echelle_nulle]
CH_MARGE <- paste0("etapes/", CLES_MARGE_NULLE)
soeur_marge <- function(ch) joindre(dirname_chemin(ch), ECHELLES_ABSOLUES$echelle[match(sub("^etapes/", "", ch), ECHELLES_ABSOLUES$cle)])
indices_nuls <- function(ref, ch) which(ref$valeurs[[soeur_marge(ch)]] == 0)
modifier_soeur <- function(ref, ch, i, valeur) { ref$valeurs[[soeur_marge(ch)]][i] <- valeur; ref }
# Même déclaration, `echelle_nulle` forcée pour la ligne `cle`.
avec_nulle <- function(cle, valeur) { e <- ECHELLES_ABSOLUES; e$echelle_nulle[e$cle == cle] <- valeur; e }
verifier("témoin (échelle nulle) : les trois écarts de la marge (échelle nulle admise) en abs_1e-12, facteur 2, échelle soeur ; R26 : déclaration valide, chaque clé porte au moins un élément S = 0 de valeur nulle, éléments couverts, classe abs_1e-12", {
  l <- ECHELLES_ABSOLUES[ECHELLES_ABSOLUES$echelle_nulle, ]
  ok_l <- identical(l$cle, c("marge/resultat/valeurs_marge/ecart_esperance_vie_abregee", "marge/resultat/valeurs_marge/ecart_esperance_vie_complete",
                             "marge/resultat/facteurs/ecart")) &&
    identical(l$echelle, c("esperance_vie_complete_avant", "esperance_vie_complete_avant", "facteur_avant")) &&
    all(l$classe == "abs_1e-12") && all(l$facteur == 2) && all(is.na(l$selection))
  par_chemin <- vapply(CH_MARGE, function(ch) {
    e <- echelle_de(ch, REF26); i <- indices_nuls(REF26, ch)
    !length(e$invalide) && length(i) > 0L && all(REF26$valeurs[[ch]][i] == 0) && all(e$couvert) &&
      all(e$classe == "abs_1e-12") && all(e$S[i] == 0) && all(e$facteur == 2)
  }, NA)
  if (ok_l && all(par_chemin)) TRUE else sprintf("lignes : %s ; clés non conformes : %s", ok_l, paste(CH_MARGE[!par_chemin], collapse = ", "))
})
verifier("témoin (échelle nulle) : S = 0 avec a = b (référence nulle, ligne déclarée) -> accepté (identique) ; un élément S > 0 altéré de la moitié de sa borne -> « sous tolérance », plan accepté", {
  r0 <- comparer_references(REF26, REF26)
  id <- all(vapply(CH_MARGE, function(ch) identical(verdict(r0, ch), "identique"), NA)) && isTRUE(r0$ok) && !length(r0$echelles_invalides)
  sous <- vapply(CH_MARGE, function(ch) {
    j <- which(REF26$valeurs[[soeur_marge(ch)]] > 0)[1L]
    borne <- 1e-12 * 2 * REF26$valeurs[[soeur_marge(ch)]][j]
    r <- comparer_references(REF26, par_fichier(modifier(REF26, ch, j, REF26$valeurs[[ch]][j] + 0.5 * borne)))
    isTRUE(attendu(r, TRUE, ch, "sous tolérance"))
  }, NA)
  if (id && all(sous)) TRUE else sprintf("identique : %s ; sous tolérance : %s", id, paste(CH_MARGE[!sous], collapse = ", "))
})
verifier("témoin (échelle nulle) : S = 0, a = 0 et b = 5e-324 (un ulp de zéro), 1e-30 ou -5e-324 -> « écart » (comparaison exacte, norme infinie), plan en échec, position et valeurs relevées ; un S > 0 altéré de la moitié de sa borne dans le même vecteur n'y change rien", {
  res <- unlist(lapply(CH_MARGE, function(ch) lapply(c(5e-324, 1e-30, -5e-324), function(b) {
    i <- indices_nuls(REF26, ch)[1L]
    r <- comparer_references(REF26, par_fichier(modifier(REF26, ch, i, b)))
    g <- r$grandeurs[r$grandeurs$chemin == ch, ]
    isTRUE(attendu(r, FALSE, ch, "écart")) && identical(g$position, i) && is.infinite(g$ecart_absolu_max) && identical(g$echelle, 0) &&
      !length(r$echelles_invalides)
  })))
  mixte <- vapply(CH_MARGE, function(ch) {
    i <- indices_nuls(REF26, ch)[1L]; j <- which(REF26$valeurs[[soeur_marge(ch)]] > 0)[1L]
    g <- modifier(modifier(REF26, ch, i, 5e-324), ch, j, REF26$valeurs[[ch]][j] + 0.5e-12 * 2 * REF26$valeurs[[soeur_marge(ch)]][j])
    r <- comparer_references(REF26, par_fichier(g))
    isTRUE(attendu(r, FALSE, ch, "écart")) && identical(r$grandeurs$position[r$grandeurs$chemin == ch], i)
  }, NA)
  if (all(res) && all(mixte)) TRUE else sprintf("valeurs : %d échec(s) sur %d ; mixte : %s", sum(!res), length(res), paste(CH_MARGE[!mixte], collapse = ", "))
})
verifier("témoin (échelle nulle) : a = 0 et b = -0 (obtenu), puis a = -0 (référence) et b = 0, puis S = -0 -> accepté (±0 confondus : identique)", {
  r1 <- vapply(CH_MARGE, function(ch) {
    i <- indices_nuls(REF26, ch)[1L]
    r <- comparer_references(REF26, par_fichier(modifier(REF26, ch, i, -0)))
    ref_m0 <- modifier(REF26, ch, i, -0)
    r2 <- comparer_references(ref_m0, par_fichier(REF26))
    ref_s <- modifier_soeur(REF26, ch, i, -0)
    r3 <- comparer_references(ref_s, par_fichier(modifier(ref_s, ch, i, -0)))
    isTRUE(attendu(r, TRUE, ch, "identique")) && isTRUE(attendu(r2, TRUE, ch, "identique")) && isTRUE(attendu(r3, TRUE, ch, "identique")) &&
      !length(r$echelles_invalides) && !length(r2$echelles_invalides) && !length(r3$echelles_invalides) &&
      !length(echelle_de(ch, ref_m0)$invalide) && !length(echelle_de(ch, ref_s)$invalide)
  }, NA)
  if (all(r1)) TRUE else paste(CH_MARGE[!r1], collapse = ", ")
})
verifier("témoin (échelle nulle) : S = 0 sous une valeur de référence non nulle (1e-3, puis 5e-324), ligne déclarée -> « déclaration d'échelle invalide », plan en échec, même vecteur identique, sans repli", {
  res <- unlist(lapply(CH_MARGE, function(ch) lapply(c(1e-3, 5e-324), function(v) {
    ref <- modifier(REF26, ch, indices_nuls(REF26, ch)[1L], v)
    r <- comparer_references(ref, ref)
    isTRUE(invalide_attendu(r, ch)) && any(grepl("nulle sous une valeur de référence non nulle", r$echelles_invalides, fixed = TRUE, useBytes = TRUE)) &&
      sum(r$grandeurs$verdict == VERDICT_ECHELLE_INVALIDE) == 1L
  })))
  if (all(res)) TRUE else sprintf("%d échec(s) sur %d", sum(!res), length(res))
})
verifier("témoin (échelle nulle) : S = 0 sur une ligne non déclarée (echelle_nulle = FALSE) -> « déclaration d'échelle invalide » (les trois lignes de la marge, valeur de référence nulle ; residu_conservation_0 sous evenements nul et résidu nul) ; la même ligne déclarée l'accepte : l'admission est ligne par ligne", {
  nd <- vapply(seq_along(CLES_MARGE_NULLE), function(k) {
    ch <- CH_MARGE[k]; r <- comparer_references(REF26, REF26, echelles = avec_nulle(CLES_MARGE_NULLE[k], FALSE))
    isTRUE(invalide_attendu(r, ch)) && any(grepl("non finie ou non strictement positive", r$echelles_invalides, fixed = TRUE, useBytes = TRUE))
  }, NA)
  ref_r0 <- modifier(modifier(REF16, CH_EVEN, 1L, 0L), CH_R0, 1L, 0)
  inv <- comparer_references(ref_r0, ref_r0)
  nulle_r0 <- avec_nulle(CLE_R0, TRUE)
  ok_r0 <- comparer_references(ref_r0, ref_r0, echelles = nulle_r0)
  # (residu_conservation_1, même échelle evenements, reste invalide : sa valeur de référence n'est pas nulle.)
  valide_r0 <- identical(verdict(ok_r0, CH_R0), "identique") && !any(startsWith(ok_r0$echelles_invalides, paste0(CH_R0, " : ")))
  if (all(nd) && isTRUE(invalide_attendu(inv, CH_R0)) && valide_r0) TRUE
  else sprintf("marge : %s ; residu_conservation_0 non déclarée invalide : %s ; déclarée valide : %s", paste(nd, collapse = "/"),
               isTRUE(invalide_attendu(inv, CH_R0)), valide_r0)
})
verifier("témoin (échelle nulle) : sur une ligne déclarée, S négative, NA, Inf ou NaN sous une valeur finie reste invalide (viii inchangé) ; S non finie sous une valeur non finie reste sans objet", {
  res <- unlist(lapply(CH_MARGE, function(ch) lapply(list(-1, NA_real_, Inf, NaN, -5e-324), function(v) {
    ref <- modifier_soeur(REF26, ch, indices_nuls(REF26, ch)[1L], v)
    r <- comparer_references(ref, ref)
    isTRUE(invalide_attendu(r, ch)) && any(grepl("non finie ou non strictement positive", r$echelles_invalides, fixed = TRUE, useBytes = TRUE))
  })))
  i <- indices_nuls(REF26, CH_MARGE[1L])[1L]
  # Les deux espérances lisent la même échelle (M1271) : l'écart de chacune est non fini à cet élément.
  de_meme_echelle <- CH_MARGE[vapply(CH_MARGE, soeur_marge, "") == soeur_marge(CH_MARGE[1L])]
  ref_nf <- modifier_soeur(Reduce(function(r, ch) modifier(r, ch, i, NaN), de_meme_echelle, REF26), CH_MARGE[1L], i, NaN)
  r_nf <- comparer_references(ref_nf, ref_nf)
  if (all(res) && !length(echelle_de(CH_MARGE[1L], ref_nf)$invalide) && isTRUE(r_nf$ok)) TRUE
  else sprintf("%d échec(s) sur %d ; non fini sous non fini : %s", sum(!res), length(res), !length(echelle_de(CH_MARGE[1L], ref_nf)$invalide))
})
verifier("témoin (échelle nulle) : forme de la déclaration -> echelle_nulle manquante (NA) ou d'un autre type (character) = défaut ; colonne absente = défaut de table (invariants de forme)", {
  e_na <- ECHELLES_ABSOLUES; e_na$echelle_nulle[1L] <- NA
  e_ch <- ECHELLES_ABSOLUES; e_ch$echelle_nulle <- as.character(e_ch$echelle_nulle)
  e_sans <- ECHELLES_ABSOLUES[, setdiff(names(ECHELLES_ABSOLUES), "echelle_nulle")]
  d_na <- defauts_forme_echelles(e_na); d_ch <- defauts_forme_echelles(e_ch); d_sans <- defauts_forme_echelles(e_sans)
  any(grepl("echelle_nulle manquante", d_na, fixed = TRUE)) && startsWith(d_ch[1L], "table :") && startsWith(d_sans[1L], "table :") &&
    !length(defauts_forme_echelles(ECHELLES_ABSOLUES))
})
verifier("témoin (impression) : grandeur jugée par la règle absolue imprimée avec S, facteur et classe ; ligne de sa classe absolue non nulle", {
  cas <- CAS_ABSOLUS[[1L]]
  r <- comparer_references(cas$ref, par_fichier(modifier(cas$ref, cas$chemin, cas$i, cas$ref$valeurs[[cas$chemin]][cas$i] + 0.5 * borne_de(cas))))
  l <- imprimer_comparaison(r)
  S <- echelle_de(cas$chemin, cas$ref)$S[cas$i]
  any(grepl(sprintf("règle absolue : |a - b| / (facteur x S) max 5e-11, S = %.17g, facteur = 1, classe abs_1e-10", S), l, fixed = TRUE, useBytes = TRUE)) &&
    any(grepl("classe abs_1e-10 : 5e-11 (7 grandeur(s) double)", l, fixed = TRUE, useBytes = TRUE)) &&
    any(grepl("classe abs_1e-12 : 0 (0 grandeur(s) double)", l, fixed = TRUE, useBytes = TRUE))
})

# Échelle déclarée des résidus de la validation (ADR 0009, annotation du
# 29/11/2026, (b), (d) et (f) 2 ; #385), sur une copie temporaire de R10 :
# borne tau x facteur x S calculée ici, sans echelle_de() (tau de la classe
# abs_1e-10, facteur de l'annotation, S lue dans la colonne soeur de la
# référence), pour que les témoins jugent la déclaration et non s'y
# réfèrent. Chaînes comparées en échappements \u (locale C).
REF10 <- copie_reference("R10")
CH_CELL <- "etapes/validation/resultat/cellules"
CH_RREP <- joindre(CH_CELL, "residu_reponse"); CH_RPEA <- joindre(CH_CELL, "residu_pearson")
CH_RDEV <- joindre(CH_CELL, "residu_deviance"); CH_FINF <- joindre(CH_CELL, "fluctuation_inf_asymptotique")
CH_FSUP <- joindre(CH_CELL, "fluctuation_sup_asymptotique"); CH_ATT <- joindre(CH_CELL, "attendus")
CH_EVC <- joindre(CH_CELL, "evenements")
V_ECART <- "\u00e9cart"; V_SOUS <- "sous tol\u00e9rance"
CAS_RESIDUS <- list(
  list(chemin = CH_RREP, facteur = 1, echelle = CH_ATT), list(chemin = CH_RPEA, facteur = 6, echelle = CH_ATT),
  list(chemin = CH_RDEV, facteur = 6, echelle = CH_ATT), list(chemin = CH_FINF, facteur = 1, echelle = CH_FSUP))
for (k in seq_along(CAS_RESIDUS)) CAS_RESIDUS[[k]]$i <- which(is.finite(REF10$valeurs[[CAS_RESIDUS[[k]]$chemin]]) &
                                                               REF10$valeurs[[CAS_RESIDUS[[k]]$chemin]] != 0)[1L]
borne_residu <- function(cas, ref = REF10) CLASSES_ABSOLUES[["abs_1e-10"]] * cas$facteur * ref$valeurs[[cas$echelle]][cas$i]
for (cas in CAS_RESIDUS) for (q in c(0.9, 1.1)) {
  v_att <- if (q < 1) V_SOUS else V_ECART
  verifier(sprintf("témoin (résidus, #385) : %s de R10, élément %d, altéré de %.1f x 1e-10 x %g x %s -> « %s »", basename(cas$chemin), cas$i, q,
                   cas$facteur, basename(cas$echelle), if (q < 1) "sous tolérance" else "écart"), {
    a <- REF10$valeurs[[cas$chemin]][cas$i]
    attendu(comparer_references(REF10, par_fichier(modifier(REF10, cas$chemin, cas$i, a + q * borne_residu(cas)))), q < 1, cas$chemin, v_att)
  })
}
verifier("témoin (résidus, #385) : residu_reponse de R10, changement de signe sous la bande (0,3 contre -0,3 x 1e-10 x A) -> « sous tolérance »", {
  cas <- CAS_RESIDUS[[1L]]; B <- borne_residu(cas)
  ref <- par_fichier(modifier(REF10, cas$chemin, cas$i, 0.3 * B))
  attendu(comparer_references(ref, par_fichier(modifier(REF10, cas$chemin, cas$i, -0.3 * B))), TRUE, cas$chemin, V_SOUS)
})
verifier("témoin (résidus, #385) : residu_reponse de R10, zéro contre non nul sous la bande (0 contre 0,5 x 1e-10 x A) -> « sous tolérance »", {
  cas <- CAS_RESIDUS[[1L]]; B <- borne_residu(cas)
  ref <- par_fichier(modifier(REF10, cas$chemin, cas$i, 0))
  attendu(comparer_references(ref, par_fichier(modifier(REF10, cas$chemin, cas$i, 0.5 * B))), TRUE, cas$chemin, V_SOUS)
})
# fluctuation_sup_asymptotique : classe 1e-12 ; attendus : classe 1e-10 depuis #509 (visa du 09/12/2026).
for (ch in c(CH_FSUP, CH_ATT)) {
  alt <- if (identical(ch, CH_ATT)) 2e-10 else 2e-12
  verifier(sprintf("témoin (résidus, #385) : colonne non couverte %s de R10 altérée de %s en relatif -> « écart » (règle relative, classe %s)", basename(ch),
                   if (identical(ch, CH_ATT)) "2e-10" else "2e-12", if (identical(ch, CH_ATT)) "1e-10" else "1e-12"), {
    i <- which(is.finite(REF10$valeurs[[ch]]) & REF10$valeurs[[ch]] != 0)[1L]
    r <- comparer_references(REF10, par_fichier(modifier(REF10, ch, i, REF10$valeurs[[ch]][i] * (1 + alt))))
    isTRUE(attendu(r, FALSE, ch, V_ECART)) && is.na(r$grandeurs$classe_absolue[r$grandeurs$chemin == ch])
  })
}
# (viii) et (xi) : déclaration d'échelle invalide côté référence, vecteur
# identique, plan en échec, raison imprimée ; aucun autre chemin invalide.
I_CELL <- CAS_RESIDUS[[1L]]$i
avec_cellule <- function(D, A, rD = NULL, ref = REF10, i = I_CELL) {
  ref <- modifier(modifier(ref, CH_EVC, i, D), CH_ATT, i, A)
  if (!is.null(rD)) ref <- modifier(ref, CH_RDEV, i, rD)
  ref
}
deviance_exacte <- function(D, A) sign(D - A) * sqrt(2 * ((if (D > 0) D * log(D / A) else 0) - (D - A)))
sans_evenements <- function(ref = REF10) {
  garde <- names(ref$types) != CH_EVC
  ref$types <- ref$types[garde]; ref$valeurs <- ref$valeurs[garde]; ref
}
# Colonne evenements d'un autre type (character) ou d'une autre longueur
# (dernier élément retiré) : branche de type et de longueur de (xi). Ces
# deux copies sont comparées en mémoire, sans repasser par le fichier
# (fichier = FALSE) : l'altération porte sur la structure de l'objet lu.
evenements_character <- function(ref = REF10) {
  ref$types[[CH_EVC]] <- "character"; ref$valeurs[[CH_EVC]] <- as.character(ref$valeurs[[CH_EVC]]); ref
}
evenements_tronques <- function(ref = REF10) { v <- ref$valeurs[[CH_EVC]]; ref$valeurs[[CH_EVC]] <- v[-length(v)]; ref }
invalides_seuls <- function(r, chemins, motif = NULL) {
  v <- vapply(chemins, function(ch) isTRUE(invalide_attendu(r, ch)), NA)
  autres <- r$grandeurs$chemin[r$grandeurs$verdict == VERDICT_ECHELLE_INVALIDE & !r$grandeurs$chemin %in% chemins]
  raisons <- r$echelles_invalides[startsWith(r$echelles_invalides, paste0(chemins[1L], " : "))]
  m <- is.null(motif) || any(grepl(motif, raisons, fixed = TRUE))
  if (all(v) && !length(autres) && m) TRUE else
    sprintf("invalides : %s ; raisons : %s", paste(r$grandeurs$chemin[r$grandeurs$verdict == VERDICT_ECHELLE_INVALIDE], collapse = ", "),
            paste(r$echelles_invalides, collapse = " | "))
}
for (cas in list(
  list(nom = "attendus nul", ref = modifier(REF10, CH_ATT, I_CELL, 0), chemins = c(CH_RREP, CH_RPEA, CH_RDEV), motif = "(viii)"),
  list(nom = "attendus négatif", ref = modifier(REF10, CH_ATT, I_CELL, -1), chemins = c(CH_RREP, CH_RPEA, CH_RDEV), motif = "(viii)"),
  list(nom = "attendus manquant (NA, non fini)", ref = modifier(REF10, CH_ATT, I_CELL, NA_real_), chemins = c(CH_RREP, CH_RPEA, CH_RDEV), motif = "(viii)"),
  list(nom = "fluctuation_sup_asymptotique non finie (Inf) où fluctuation_inf_asymptotique est finie",
       ref = modifier(REF10, CH_FSUP, CAS_RESIDUS[[4L]]$i, Inf), chemins = CH_FINF, motif = "(viii)"),
  list(nom = "F_P > 6 (D = 1, A = 0,05 : F_P = 47 ; r_D exact)", ref = avec_cellule(1L, 0.05, deviance_exacte(1, 0.05)),
       chemins = c(CH_RPEA, CH_RDEV), motif = "F_P"),
  list(nom = "F_D > 5 (D = 0, A = 0,01 : F_P = 5, F_D = 7,07 ; r_D exact)", ref = avec_cellule(0L, 0.01, deviance_exacte(0, 0.01)),
       chemins = CH_RDEV, motif = "F_D"),
  list(nom = "r_D = 0, limite 1 / sqrt(A) = 10 > 5 (D = 0, A = 0,01)", ref = avec_cellule(0L, 0.01, 0), chemins = CH_RDEV, motif = "F_D"),
  list(nom = "evenements manquant (NA, non fini) où le résidu est fini", ref = modifier(REF10, CH_EVC, I_CELL, NA_integer_),
       chemins = c(CH_RPEA, CH_RDEV), motif = "(xi)"),
  list(nom = "colonne evenements retirée", ref = sans_evenements(), chemins = c(CH_RPEA, CH_RDEV), motif = "(xi)"),
  list(nom = "colonne evenements de type character", ref = evenements_character(), chemins = c(CH_RPEA, CH_RDEV), motif = "(xi)", fichier = FALSE),
  list(nom = "colonne evenements tronquée (un élément de moins)", ref = evenements_tronques(), chemins = c(CH_RPEA, CH_RDEV), motif = "(xi)", fichier = FALSE),
  list(nom = "frontière de F_D : D = 0, A = 1 / 60,5, r_D exact (F_D = 5,5 > facteur - 1 = 5 ; F_P = 3,9 <= 6)",
       ref = avec_cellule(0L, 1 / 60.5, deviance_exacte(0, 1 / 60.5)), chemins = CH_RDEV, motif = "F_D"),
  list(nom = "frontière de F_P : D = 1, A = 0,21 (F_P = 6,29 > 6 ; F_D = 3,03 <= 5, r_D exact)",
       ref = avec_cellule(1L, 0.21, deviance_exacte(1, 0.21)), chemins = CH_RPEA, motif = "F_P"))) {
  verifier(sprintf("témoin (résidus, #385) : %s -> « déclaration d'échelle invalide » sur %s, raison %s, plan en échec (vecteur identique)", cas$nom,
                   paste(basename(cas$chemins), collapse = ", "), cas$motif), {
    ref <- if (isFALSE(cas$fichier)) cas$ref else par_fichier(cas$ref)
    invalides_seuls(comparer_references(ref, ref), cas$chemins, cas$motif)
  })
}
verifier("témoin (résidus, #385) : (xi) r_D = 0 sur une cellule où 1 / sqrt(A) <= 5 (A de R10 conservé) -> déclaration valide, plan réussi", {
  A <- REF10$valeurs[[CH_ATT]][I_CELL]
  ref <- par_fichier(modifier(REF10, CH_RDEV, I_CELL, 0))
  r <- comparer_references(ref, ref)
  1 / sqrt(A) <= 5 && isTRUE(r$ok) && !length(r$echelles_invalides) && meme(verdict(r, CH_RDEV), "identique")
})
verifier("témoin (résidus, #385) : (xi) bornes lues sur la ligne d'ECHELLES_ABSOLUES pour residu_deviance (facteur porté à 9 : la cellule D = 0, A = 0,01, F_D = 7,07 <= 8, devient valide)", {
  e <- ECHELLES_ABSOLUES; e$facteur[e$cle == CLE_RESIDU_DEVIANCE] <- 9
  ref <- par_fichier(avec_cellule(0L, 0.01, deviance_exacte(0, 0.01)))
  r <- comparer_references(ref, ref, echelles = e)
  isTRUE(r$ok) && !length(r$echelles_invalides) && meme(verdict(r, CH_RDEV), "identique")
})
verifier("témoin (résidus, #385) : (xi) bornes lues sur la ligne d'ECHELLES_ABSOLUES (facteur de residu_pearson porté à 50 : la cellule F_P = 47 devient valide pour Pearson)", {
  e <- ECHELLES_ABSOLUES; e$facteur[e$cle == CLE_RESIDU_PEARSON] <- 50
  ref <- par_fichier(avec_cellule(1L, 0.05, deviance_exacte(1, 0.05)))
  r <- comparer_references(ref, ref, echelles = e)
  meme(verdict(r, CH_RPEA), "identique") && isTRUE(invalides_seuls(r, CH_RDEV, "F_D"))
})

# Régime de comparaison ((f) 3) : table de vérité de regime_comparaison().
LIGNES_A <- c("Image                     : x", "R                         : 4.3.3")
LIGNES_B <- c("Image                     : y", "R                         : 4.3.3")
entete_de <- function(l) c(identifiant = "R16", stats::setNames(l, rep("plateforme", length(l))), mode = "creation")
verifier("régime : table de vérité de regime_comparaison() (défauts vides et en-tête identique ou différent, défauts non vides et en-tête identique ou sans ligne « plateforme : » -> strict ; défauts non vides et en-tête différent -> constat ; indétermination -> strict)", {
  conf <- list(controle = LIGNES_A, defauts = character(0))
  hors <- list(controle = LIGNES_A, defauts = "La_version() : 3.12.0 au lieu de 3.10.0")
  cas <- list(
    list(conf, entete_de(LIGNES_A), "strict", FALSE), list(conf, entete_de(LIGNES_B), "strict", TRUE),
    list(hors, entete_de(LIGNES_A), "strict", FALSE), list(hors, c(identifiant = "R16", mode = "creation"), "strict", FALSE),
    list(hors, entete_de(LIGNES_B), "constat", FALSE), list(hors, entete_de(LIGNES_A[1L]), "constat", FALSE),
    list(hors, NULL, "strict", FALSE), list(list(controle = LIGNES_A, defauts = NA_character_), entete_de(LIGNES_B), "strict", FALSE),
    list(NULL, entete_de(LIGNES_B), "strict", FALSE))
  r <- vapply(cas, function(k) { x <- regime_comparaison(k[[1L]], k[[2L]]); identical(x$regime, k[[3L]]) && identical(x$mixte, k[[4L]]) }, NA)
  if (all(r)) TRUE else paste("cas en défaut :", paste(which(!r), collapse = ", "))
})
verifier("régime : verrou_regimes() (TABLEXP_IMAGE définie, même vide, ou GITHUB_ACTIONS = true : tout plan strict exigé, sinon échec ; ni l'une ni l'autre : sans objet)", {
  st <- c(R1 = "strict", R16 = "strict"); co <- c(R1 = "strict", R16 = "constat")
  is.na(verrou_regimes(co, image = NA, github_actions = "")) && is.na(verrou_regimes(co, image = NA, github_actions = "false")) &&
    isTRUE(verrou_regimes(st, image = "rocker/r-ver:4.3.3@sha256:0", github_actions = "")) &&
    isTRUE(verrou_regimes(st, image = NA, github_actions = "true")) &&
    is.character(verrou_regimes(co, image = "", github_actions = "")) &&
    is.character(verrou_regimes(co, image = NA, github_actions = "true")) &&
    grepl("R16", verrou_regimes(co, image = "x", github_actions = "true"), fixed = TRUE)
})
verifier("régime : verrou_regimes() avec les chemins de constat passés (tous plans strict, mais une comparaison a reçu des chemins de constat ; TABLEXP_IMAGE vide ou GITHUB_ACTIONS = true -> échec ; aucun chemin passé -> TRUE ; poste -> sans objet) (constat mineur 2 de l'audit léger)", {
  st <- c(R1 = "strict", R16 = "strict")
  avec <- c(R1 = 0L, R16 = 11L); sans <- c(R1 = 0L, R16 = 0L)
  v1 <- verrou_regimes(st, avec, image = "", github_actions = "")
  v2 <- verrou_regimes(st, avec, image = NA, github_actions = "true")
  is.character(v1) && grepl("R16", v1, fixed = TRUE) && is.character(v2) &&
    isTRUE(verrou_regimes(st, sans, image = "", github_actions = "")) &&
    isTRUE(verrou_regimes(st, sans, image = NA, github_actions = "true")) &&
    is.na(verrou_regimes(st, avec, image = NA, github_actions = ""))
})
# Régime de constat ((f) 4, (g) 3) sur une copie de R16 : chemins déclarés du
# plan ; la condition de cause est remplie par un double de
# etapes/lissage/resultat/ altéré sous sa tolérance (table_lissee/qx, classe
# optimisation, x (1 + 1e-6)).
CONSTATS_R16 <- CONSTATS_HORS_PLATEFORME$chemin[CONSTATS_HORS_PLATEFORME$plan == "R16"]
CH_QXT <- "etapes/validation/resultat/cellules/qx_table"
CH_LISSE <- "etapes/lissage/resultat/table_lissee/qx"
lissage_altere <- function(ref = REF16) modifier(ref, CH_LISSE, 1L, ref$valeurs[[CH_LISSE]][1L] * (1 + 1e-6))
qxt_altere <- function(ref) modifier(ref, CH_QXT, 1L, ref$valeurs[[CH_QXT]][1L] * (1 + 1e-9))
verifier("régime : sur la plateforme de référence (strict), qx_table de R16 (déclaré, classe exacte) altéré de 1e-9 -> « écart », plan en échec", {
  attendu(comparer_references(REF16, par_fichier(qxt_altere(lissage_altere()))), FALSE, CH_QXT, "écart")
})
verifier("régime : en régime de constat, même altération, un double du lissage altéré sous sa tolérance -> « constat hors plateforme de référence », compté et imprimé à part, plan non en échec", {
  r <- comparer_references(REF16, par_fichier(qxt_altere(lissage_altere())), constats = CONSTATS_R16)
  l <- imprimer_comparaison(r)
  isTRUE(attendu(r, TRUE, CH_QXT, VERDICT_CONSTAT)) && meme(verdict(r, CH_LISSE), "sous tolérance") &&
    any(grepl("; 1 constat(s) hors plateforme de référence ;", l, fixed = TRUE, useBytes = TRUE)) &&
    any(grepl("NON JUGÉ hors plateforme de référence sur 1 chemin(s)", l, fixed = TRUE, useBytes = TRUE)) &&
    any(grepl("Régime de la comparaison : constat hors plateforme de référence (11 chemin(s)", l, fixed = TRUE, useBytes = TRUE)) &&
    any(grepl(sprintf("    %s | 142 | 1 | ", CH_QXT), l, fixed = TRUE, useBytes = TRUE))
})
verifier("régime : en régime de constat, lissage identique au bit près (condition de cause non remplie), même altération -> « écart », plan en échec", {
  attendu(comparer_references(REF16, par_fichier(qxt_altere(REF16)), constats = CONSTATS_R16), FALSE, CH_QXT, "écart")
})
verifier("régime : en régime de constat, sous_groupes/smr (déclaré) altéré sous sa classe (5e-13) -> « sous tolérance », non constat", {
  c_ <- "etapes/validation/resultat/sous_groupes/smr"; i <- which(is.finite(REF16$valeurs[[c_]]) & REF16$valeurs[[c_]] != 0)[1L]
  g <- modifier(lissage_altere(), c_, i, REF16$valeurs[[c_]][i] * (1 + 5e-13))
  attendu(comparer_references(REF16, par_fichier(g), constats = CONSTATS_R16), TRUE, c_, "sous tolérance")
})
for (cas in list(
  list(nom = "table_lissee/qx (non déclaré) au-delà de 1e-3", chemin = CH_LISSE, facteur = 1 + 2e-3),
  list(nom = "écho du plan validation/parametres/niveau (non déclaré)", chemin = "etapes/validation/parametres/niveau", facteur = 1 + 1e-9),
  list(nom = "validation/resultat/cellules/taux_brut (double non déclaré de la validation)", chemin = "etapes/validation/resultat/cellules/taux_brut", facteur = 1 + 1e-12))) {
  verifier(sprintf("régime : en régime de constat, lissage altéré, %s -> « écart », plan en échec", cas$nom), {
    g <- lissage_altere(); v <- g$valeurs[[cas$chemin]]; i <- which(is.finite(v) & v != 0)[1L]
    attendu(comparer_references(REF16, par_fichier(modifier(g, cas$chemin, i, v[i] * cas$facteur)), constats = CONSTATS_R16),
            FALSE, cas$chemin, "écart")
  })
}
verifier("régime : en régime de constat, clé d'un double du lissage (table_lissee/qx) retirée de TOLERANCES, lissage non altéré (« sans tolérance déclarée », valeurs identiques), qx_table (déclaré) altéré -> « écart », non constat : la cause exige une différence de valeur (constat mineur 1 de l'audit léger)", {
  masque <- TOLERANCES[names(TOLERANCES) != "lissage/resultat/table_lissee/qx"]
  r <- comparer_references(REF16, par_fichier(qxt_altere(REF16)), tolerances = masque, constats = CONSTATS_R16)
  isTRUE(attendu(r, FALSE, CH_QXT, "écart")) && meme(verdict(r, CH_LISSE), "sans tolérance déclarée") &&
    !any(r$grandeurs$verdict == VERDICT_CONSTAT)
})
jamais_constat <- function(r, motif) {
  if (r$ok) return("ok = TRUE au lieu de FALSE")
  if (any(r$grandeurs$verdict == VERDICT_CONSTAT)) return("constat relevé")
  if (!is.null(motif) && !any(grepl(motif, r$structure, fixed = TRUE, useBytes = TRUE))) return(sprintf("structure sans « %s »", motif))
  TRUE
}
verifier("régime : en régime de constat, lissage altéré, sur qx_table (déclaré) : type changé, chemin retiré, chemin ajouté, position d'une valeur non finie déplacée -> échec structurel, jamais constat", {
  g <- qxt_altere(lissage_altere())
  g_type <- g; g_type$types[[CH_QXT]] <- "character"; g_type$valeurs[[CH_QXT]] <- sprintf("%.17g", g$valeurs[[CH_QXT]])
  g_nf <- modifier(g, CH_QXT, 2L, NA_real_)
  c(type = jamais_constat(comparer_references(REF16, par_fichier(g_type), constats = CONSTATS_R16), paste(CH_QXT, ": type")),
    retire = jamais_constat(comparer_references(REF16, par_fichier(retirer(g, CH_QXT)), constats = CONSTATS_R16), paste(CH_QXT, ": manquant")),
    ajoute = jamais_constat(comparer_references(par_fichier(retirer(REF16, CH_QXT)), par_fichier(g), constats = CONSTATS_R16), paste(CH_QXT, ": en trop")),
    non_fini = jamais_constat(comparer_references(REF16, par_fichier(g_nf), constats = CONSTATS_R16), paste(CH_QXT, ": position des valeurs non finies"))) -> v
  if (all(v == "TRUE")) TRUE else paste(names(v)[v != "TRUE"], v[v != "TRUE"], sep = " : ")
})
verifier("régime : en régime de constat, lissage altéré, empreinte des données altérée -> « entrée différente », échec, qx_table altéré en « écart », jamais constat", {
  g <- qxt_altere(lissage_altere()); g$valeurs[[CHEMIN_EMPREINTE_DONNEES]] <- strrep("0", 32L)
  r <- comparer_references(REF16, par_fichier(g), constats = CONSTATS_R16)
  isTRUE(jamais_constat(r, NULL)) && isTRUE(r$entree$differente) && meme(verdict(r, CH_QXT), "écart")
})
verifier("régime : en régime de constat, lissage altéré, élément couvert de statistiques/valeur (smr/ecart, déclaré) altéré au-delà de 1,1 tau x facteur x S -> constat ; même altération en régime strict -> écart", {
  cas <- CAS_ABSOLUS[[3L]]
  g <- modifier(lissage_altere(), CH_STAT, cas$i, REF16$valeurs[[CH_STAT]][cas$i] + 1.1 * borne_de(cas))
  isTRUE(attendu(comparer_references(REF16, par_fichier(g), constats = CONSTATS_R16), TRUE, CH_STAT, VERDICT_CONSTAT)) &&
    isTRUE(attendu(comparer_references(REF16, par_fichier(g)), FALSE, CH_STAT, "écart"))
})
verifier("régime : seul_ecart() strict par défaut, constat sur demande (référence alignée sans changement de valeur sur ce chemin)", {
  g <- qxt_altere(lissage_altere())
  ch <- list(list(chemin = "etapes/validation/resultat/temoin_ajout", nature = "ajout", type = "integer", longueur = 1))
  g2 <- g; g2$types[[ch[[1L]]$chemin]] <- "integer"; g2$valeurs[[ch[[1L]]$chemin]] <- 1L
  g2 <- par_fichier(g2)
  is.character(seul_ecart(REF16, g2, ch)) && isTRUE(seul_ecart(REF16, g2, ch, CONSTATS_R16))
})
# Refus d'écriture (point 2.3) : classe ou attribut hors format, avec le
# chemin fautif ; rien n'est converti en silence.
x6_ref <- construire_table(jeu_ref$donnees, jeu_ref$roles, plans_reference()$R6$plan)
refus_ecriture <- function(x, chemin) {
  e <- tryCatch({ aplatir_construction(x); NULL }, refus_reference = function(e) e)
  if (is.null(e)) return("aucun refus")
  if (!identical(e$chemin, chemin)) return(sprintf("chemin fautif %s au lieu de %s", e$chemin, chemin))
  TRUE
}
verifier("témoin : grandeur POSIXct -> refus d'écriture, chemin fautif cité", {
  x <- x6_ref; x$etapes$brut$diagnostics$horodatage <- as.POSIXct("2026-10-17 12:00:00", tz = "UTC")
  refus_ecriture(x, "etapes/brut/diagnostics/horodatage")
})
verifier("témoin : attribut inattendu sur une colonne -> refus d'écriture, chemin fautif cité", {
  x <- x6_ref; attr(x$etapes$brut$resultat$poisson$taux, "unite") <- "an"
  refus_ecriture(x, P_TAUX)
})
verifier("témoin : difftime, matrice, liste classée, noms de lignes -> refus d'écriture", {
  x1 <- x6_ref; x1$fiche$duree <- as.difftime(1, units = "secs")
  x2 <- x6_ref; x2$etapes$brut$diagnostics$m <- matrix(1:4, 2L)
  x3 <- x6_ref; x3$etapes$brut$diagnostics$l <- structure(list(a = 1L), class = "autre")
  x4 <- x6_ref; rownames(x4$avertissements) <- paste0("l", seq_len(nrow(x4$avertissements)))
  isTRUE(refus_ecriture(x1, "fiche/duree")) && isTRUE(refus_ecriture(x2, "etapes/brut/diagnostics/m")) &&
    isTRUE(refus_ecriture(x3, "etapes/brut/diagnostics/l")) && isTRUE(refus_ecriture(x4, "avertissements"))
})
verifier("témoin : l'attribut simulation de lignes_conservees n'entre pas dans l'empreinte ; une valeur changée, si", {
  x <- x6_ref; attr(x$etapes$donnees$resultat$lignes_conservees, "simulation") <- NULL
  y <- x6_ref; y$etapes$donnees$resultat$lignes_conservees$sexe[1L] <- "X"
  ch <- "etapes/donnees/resultat/lignes_conservees/@empreinte"
  identical(aplatir_construction(x)$valeurs[[ch]], aplatis[["R6"]]$valeurs[[ch]]) &&
    !identical(aplatir_construction(y)$valeurs[[ch]], aplatis[["R6"]]$valeurs[[ch]])
})
verifier("témoin : execution, fiche$versions et fiche$plateforme hors référence ; fiche$version_fiche comparée", {
  ch <- names(aplatis[["R6"]]$types)
  !any(grepl("^execution|^fiche/versions|^fiche/plateforme", ch)) && "fiche/version_fiche" %in% ch &&
    !"execution" %in% aplatis[["R6"]]$valeurs[["@noms"]]
})
# Comparaison de forme par jeton (ADR 0009, annotation du 20/10/2026, seconde,
# (i) ; #67) : témoins 1 à 5, sur des copies en mémoire de R6.
CH_RESULTAT <- "fiche/empreintes/resultat"
CH_CODE <- "fiche/empreintes/code"
verifier("jeton (i) 5 : R6 aplati porte le jeton <md5> aux deux seuls chemins, l'objet les valeurs réelles ; aller-retour lire(ecrire(aplatir(x))) identical()", {
  g <- aplatis[["R6"]]
  lu <- par_fichier(g)
  meme(g$valeurs[[CH_RESULTAT]], JETON_MD5) && meme(g$valeurs[[CH_CODE]], JETON_MD5) &&
    identical(unname(g$types[c(CH_RESULTAT, CH_CODE)]), c("character", "character")) &&
    grepl("^[0-9a-f]{32}$", x6_ref$fiche$empreintes$resultat) && grepl("^[0-9a-f]{32}$", x6_ref$fiche$empreintes$code) &&
    identical(lu$types, g$types) && identical(lu$valeurs, g$valeurs)
})
verifier("jeton (i) 1 : empreinte de résultat ou de code NA, en majuscules ou de longueur 2 -> gardée telle quelle, écart sur son chemin", {
  essai <- function(chemin, valeur) {
    y <- x6_ref
    y$fiche$empreintes[[sub("^fiche/empreintes/", "", chemin)]] <- valeur
    v <- aplatir_construction(y)$valeurs[[chemin]]
    g <- base; g$valeurs[[chemin]] <- v
    r <- comparer_references(ref0, par_fichier(g))
    identical(v, valeur) && !r$ok &&
      (length(valeur) != 1L || meme(verdict(r, chemin), "écart")) &&
      (length(valeur) == 1L || identical(r$structure, paste(chemin, ": longueur 2 au lieu de 1")))
  }
  essai(CH_RESULTAT, NA_character_) && essai(CH_CODE, NA_character_) &&
    essai(CH_RESULTAT, toupper(x6_ref$fiche$empreintes$resultat)) &&
    essai(CH_CODE, rep(x6_ref$fiche$empreintes$code, 2L))
})
verifier("jeton (i) 2 : empreinte des données altérée (32 hexadécimaux) -> non remplacée par le jeton, « entrée différente »", {
  y <- x6_ref; y$fiche$empreintes$donnees <- strrep("a", 32L)
  v <- aplatir_construction(y)$valeurs[[CHEMIN_EMPREINTE_DONNEES]]
  g <- base; g$valeurs[[CHEMIN_EMPREINTE_DONNEES]] <- v
  r <- comparer_references(ref0, par_fichier(g))
  meme(v, strrep("a", 32L)) && !r$ok && isTRUE(r$entree$differente)
})
verifier("jeton (i) 3 : lignes @empreinte des tables résumées en valeur (32 hexadécimaux), une ligne altérée reste un écart", {
  ch <- grep("/@empreinte$", names(base$types), value = TRUE)
  g <- base; g$valeurs[[ch[1L]]] <- strrep("0", 32L)
  r <- comparer_references(ref0, par_fichier(g))
  length(ch) >= 1L && all(vapply(base$valeurs[ch], function(v) grepl("^[0-9a-f]{32}$", v), NA)) &&
    !r$ok && meme(verdict(r, ch[1L]), "écart")
})
verifier("jeton (i) 4 : l'en-tête porte les deux valeurs réelles ; une autre valeur dans l'en-tête ne change pas la comparaison", {
  e <- entete_reference(list(identifiant = "R6", description = "temoin"), list(controle = c(a = "x"), consigne = character(0)),
                        x6_ref, list(commit = "c", execution = "e", adresse = "a"), "releve", "2026-10-20 00:00:00 UTC")
  e2 <- e
  e2[names(e2) %in% c("fiche$empreintes/resultat", "fiche$empreintes/code")] <- strrep("f", 32L)
  f1 <- tempfile(fileext = ".tsv"); f2 <- tempfile(fileext = ".tsv")
  ecrire_reference(base, f1, e); ecrire_reference(base, f2, e2)
  r1 <- lire_reference(f1); r2 <- lire_reference(f2); unlink(c(f1, f2))
  c1 <- comparer_references(r1, base); c2 <- comparer_references(r2, base)
  meme(unname(r1$entete[["fiche$empreintes/resultat"]]), x6_ref$fiche$empreintes$resultat) &&
    meme(unname(r1$entete[["fiche$empreintes/code"]]), x6_ref$fiche$empreintes$code) &&
    meme(unname(r2$entete[["fiche$empreintes/code"]]), strrep("f", 32L)) &&
    c1$ok && c2$ok && identical(c1$grandeurs, c2$grandeurs)
})
# Lecture stricte (point 2.4) : valeur non canonique, CR, longueur fausse.
lecture_refusee <- function(remplacer) {
  l <- readLines(F_BASE, encoding = "UTF-8")
  f <- tempfile(fileext = ".tsv"); on.exit(unlink(f))
  writeBin(remplacer(charToRaw(paste0(l, "\n", collapse = ""))), f)
  e <- tryCatch({ lire_reference(f); NULL }, error = function(e) e)
  if (is.null(e)) "aucune erreur de lecture" else TRUE
}
verifier("témoin : lecture refusée sur un double hors de la forme %.17g (zéro terminal), un CR, une longueur fausse", {
  sub_txt <- function(motif, remplacement) function(o)
    charToRaw(sub(motif, remplacement, rawToChar(o), fixed = TRUE, useBytes = TRUE))
  isTRUE(lecture_refusee(sub_txt("fiche/plan/etapes/brut/niveau\tdouble\t1\t0.94999999999999996",
                                 "fiche/plan/etapes/brut/niveau\tdouble\t1\t0.949999999999999960"))) &&
    isTRUE(lecture_refusee(sub_txt("\n@classe", "\r\n@classe"))) &&
    isTRUE(lecture_refusee(sub_txt("table\tNULL\t0", "table\tNULL\t1")))
})
# Lecture des doubles (point 2.4 : mêmes valeurs au bit près), deux branches de
# double_lu() choisies par `windows` et testées ici sur toute plateforme.
# Branche Windows : forme de %.17g seulement, car la bibliothèque C de Windows
# n'arrondit pas toujours correctement le 17e chiffre ; les textes glibc et
# Windows d'un même double se relisent en le même double. Branche stricte
# (hors Windows) : preuve d'aller-retour, texte == sprintf("%.17g") de la
# valeur lue ; elle s'appuie sur le sprintf de l'hôte, donc, pour passer à
# l'identique sous Linux et sous Windows, les cas à sprintf réel sont des
# textes que le sprintf de Windows écrit correctement (mesuré), et le texte
# glibc de 0x1.422927add0ecbp-18 (que Windows écrit à 16 chiffres) est testé
# par un formateur simulé qui renvoie le texte de glibc (Python, hors R).
# Doubles construits depuis leurs octets (petit-boutiste), aucun littéral.
double_bits <- function(...) readBin(as.raw(c(...)), "double", 1L, size = 8L, endian = "little")
meme_double <- function(a, b) identical(a, b, num.eq = FALSE)
X_ECB <- double_bits(0xcb, 0x0e, 0xdd, 0x7a, 0x92, 0x22, 0xd4, 0x3e)  # 0x1.422927add0ecbp-18
T_GLIBC <- "4.8005694404694591e-06"; T_WINDOWS <- "4.800569440469459e-06"
formateur_glibc <- function(v) { w <- sprintf("%.17g", v); w[which(v == X_ECB)] <- T_GLIBC; w }
lu_windows <- function(s) double_lu(s, "(témoin)", "x", windows = TRUE)
lu_stricte <- function(s) double_lu(s, "(témoin)", "x", windows = FALSE, formater = formateur_glibc)
lu_stricte_reelle <- function(s) double_lu(s, "(témoin)", "x", windows = FALSE)  # sprintf de l'hôte
refuse_lecture <- function(lire, s) vapply(s, function(t) inherits(tryCatch(lire(t), error = function(e) e), "error"), NA)
TEXTES_HORS_FORME <- c("1.0", "+0.5", " 0.5", "0.5 ", "00.5", ".5", "5.", "0x1p-3", "1e5", "1E+05", "1e+05", "1e-4", "0.00001", "0.10",
                       "1.50", "1e-006", "1e+017", "0e+00", "inf", "nan", "na", "NA ", "+Inf", "TRUE", "1,5", "", "-", "1e+17.5",
                       "1.2345678901234567890", "123456789012345678", "1e+400", "1e-400")
verifier("lecture des doubles, branche Windows : textes glibc et Windows de 0x1.422927add0ecbp-18 acceptés, même double", {
  meme_double(lu_windows(T_GLIBC), X_ECB) && meme_double(lu_windows(T_WINDOWS), X_ECB) &&
    meme_double(lu_windows(c(T_GLIBC, "NA", "-Inf")), c(X_ECB, NA_real_, -Inf))
})
verifier("lecture des doubles, branche Windows : le texte du double voisin est un autre double (aucune confusion)", {
  voisin <- double_bits(0xcc, 0x0e, 0xdd, 0x7a, 0x92, 0x22, 0xd4, 0x3e)
  t_voisin <- "4.8005694404694599e-06"  # %.17g du voisin 0x1.422927add0eccp-18 (Python, hors R)
  meme_double(lu_windows(t_voisin), voisin) && !meme_double(lu_windows(t_voisin), X_ECB)
})
verifier("lecture des doubles, branche Windows : formes de %.17g acceptées (NA, NaN, Inf, notations fixe et à exposant, bornes)", {
  ok <- c("NA", "NaN", "Inf", "-Inf", "0", "-0", "0.5", "-1.5", "100000", "0.0001", "1e-05", "9.9999999999999995e-07",
          "1e+17", "1.2345678901234568e+17", "5e-324", "1.7976931348623157e+308", "0.94999999999999996")
  mal <- ok[refuse_lecture(lu_windows, ok)]
  if (length(mal)) paste("refusés à tort :", paste(mal, collapse = " ")) else TRUE
})
verifier("lecture des doubles, branche Windows : textes hors de la forme %.17g refusés (zéro terminal, espace, +, zéro de tête, 0x, exposant, 18 chiffres, dépassement)", {
  mal <- TEXTES_HORS_FORME[!refuse_lecture(lu_windows, TEXTES_HORS_FORME)]
  if (length(mal)) paste("acceptés à tort :", paste(mal, collapse = " ")) else TRUE
})
verifier("lecture des doubles, branche stricte : textes que sprintf(\"%.17g\") reproduit acceptés (texte glibc simulé, NA, NaN, Inf, bornes)", {
  ok <- c("0.94999999999999996", "NA", "NaN", "Inf", "-Inf", "0", "-0", "0.5", "-1.5", "100000", "0.10000000000000001",
          "1.7976931348623157e+308")
  mal <- ok[refuse_lecture(lu_stricte_reelle, ok)]
  if (length(mal)) paste("refusés à tort :", paste(mal, collapse = " ")) else
    meme_double(lu_stricte(T_GLIBC), X_ECB) && meme_double(lu_stricte(c(T_GLIBC, "NA", "-Inf")), c(X_ECB, NA_real_, -Inf))
})
verifier("lecture des doubles, branche stricte : 0.95, le texte à 16 chiffres de Windows et tout texte hors de la forme refusés", {
  # 0.95 est un texte plus court que sprintf("%.17g", 0.95) = 0.94999999999999996
  r <- c(refuse_lecture(lu_stricte_reelle, "0.95"), refuse_lecture(lu_stricte, T_WINDOWS))
  mal <- TEXTES_HORS_FORME[!refuse_lecture(lu_stricte_reelle, TEXTES_HORS_FORME)]
  if (!all(r)) "0.95 ou le texte Windows accepté" else if (length(mal)) paste("acceptés à tort :", paste(mal, collapse = " ")) else TRUE
})
verifier("lecture des doubles, branche stricte : 0.001673229520730213, que as.numeric() lit de travers, refusé", {
  # as.numeric() lit 9ac77e84086a5b3f (0.0016732295207302129) au lieu du double le plus proche, 9bc77e84086a5b3f ;
  # le %.17g correct de ce dernier est 0.0016732295207302131 (Python, hors R) : aucun sprintf correct ne produit le texte.
  refuse_lecture(lu_stricte_reelle, "0.001673229520730213")
})
verifier("lecture des doubles : les messages de refus distinguent les deux branches", {
  msg <- function(...) tryCatch(double_lu("0.95", "(f)", "x", ...), error = function(e) conditionMessage(e))
  m_s <- msg(windows = FALSE); m_w <- tryCatch(double_lu("1.0", "(f)", "x", windows = TRUE), error = function(e) conditionMessage(e))
  grepl("sprintf", m_s, fixed = TRUE) && grepl("Windows", m_w, fixed = TRUE) && !grepl("Windows", m_s, fixed = TRUE)
})
verifier("lecture des doubles : aller-retour exact d'un fichier, branche de l'hôte (valeurs usuelles, bornes, NA, NaN, Inf)", {
  v <- c(0.1, 1 / 3, 0.94999999999999996, 1e-300, 5e-324, .Machine$double.xmax, .Machine$double.xmin, 123456789.123456789, -2^52,
         2^-18 * 1.2587401, 1e15, 1e16, 1e17, 1e-4, 1e-5, 0, NA, NaN, Inf, -Inf)
  g <- list(types = c(x = "double"), valeurs = list(x = v))
  f <- tempfile(fileext = ".tsv"); on.exit(unlink(f))
  ecrire_reference(g, f, c(identifiant = "doubles"))
  meme_double(lire_reference(f)$valeurs$x, v)
})
verifier("témoin : référence orpheline détectée (R99.tsv dans un dossier temporaire)", {
  d <- tempfile("references_"); dir.create(d)
  file.copy(F_BASE, file.path(d, "R6.tsv")); file.copy(F_BASE, file.path(d, "R99.tsv"))
  o <- references_orphelines(d); unlink(d, recursive = TRUE)
  identical(o, "R99.tsv")
})
# Règles des modes du workflow (point 5.2), table de vérité.
verifier("règles des modes : creation, regeneration, bascule, releve (table de vérité)", {
  cas <- expand.grid(mode = c("creation", "regeneration", "bascule", "releve"), vise = c(TRUE, FALSE),
                     present = c(TRUE, FALSE), reussie = c(TRUE, FALSE), stringsAsFactors = FALSE)
  cas <- cas[cas$present | !cas$reussie, ]
  attendu_ <- with(cas, ifelse(mode == "releve", TRUE, ifelse(mode == "bascule", present,
    ifelse(vise, ifelse(mode == "creation", !present, present), present & reussie))))
  obtenu <- is.na(mapply(regle_mode, cas$mode, cas$vise, cas$present, cas$reussie))
  if (identical(unname(obtenu), attendu_)) TRUE else
    paste("écart :", paste(apply(cas[obtenu != attendu_, ], 1L, paste, collapse = "/"), collapse = " ; "))
})
verifier("bascule : refusée si l'identifiant commité est celui de l'exécution, s'il manque ou s'il diffère d'un fichier à l'autre ; admise sinon", {
  a <- c("Image : x", "R : 4.3.3"); b <- c("Image : y", "R : 4.3.3")
  !is.na(controle_bascule(list(R1 = a, R2 = a), a)) && !is.na(controle_bascule(list(), a)) &&
    !is.na(controle_bascule(list(R1 = a, R2 = b), b)) && is.na(controle_bascule(list(R1 = a, R2 = a), b))
})
verifier("garde du dossier de sortie : tests/reference/ et ses sous-dossiers interdits", {
  sortie_interdite(DOSSIER_REFERENCES, DOSSIER_REFERENCES) &&
    sortie_interdite(file.path(DOSSIER_REFERENCES, "x", "y"), DOSSIER_REFERENCES) &&
    sortie_interdite(paste0(DOSSIER_REFERENCES, "/"), DOSSIER_REFERENCES) &&
    !sortie_interdite(file.path(tempdir(), "sortie"), DOSSIER_REFERENCES) &&
    !sortie_interdite(paste0(DOSSIER_REFERENCES, "_bis"), DOSSIER_REFERENCES) &&
    sortie_interdite(file.path("tests", "reference", "essai"), DOSSIER_REFERENCES, courant = RACINE)
})
# Hôte Windows (formes réelles du système de fichiers) : antislash, casse et
# nom court 8.3 désignent le même dossier.
if (.Platform$OS.type == "windows") {
  verifier("garde du dossier de sortie, hôte Windows : antislash, casse et nom court (8.3) de tests/reference/ interdits", {
    sortie_interdite(gsub("/", "\\\\", file.path(DOSSIER_REFERENCES, "x")), DOSSIER_REFERENCES) &&
      sortie_interdite(toupper(file.path(DOSSIER_REFERENCES, "x")), DOSSIER_REFERENCES) &&
      sortie_interdite(file.path(utils::shortPathName(DOSSIER_REFERENCES), "x"), DOSSIER_REFERENCES)
  })
} else cat("  [sauté] garde du dossier de sortie, hôte Windows : plateforme POSIX (formes Windows couvertes par le texte seul ci-dessous)\n")
# Hôte POSIX : « .. » après un lien. `<lien vers tests/reference/sous>/../x`
# désigne physiquement tests/reference/x (le système résout le lien avant
# « .. ») : le texte seul le classe hors du dossier, la résolution du texte
# brut l'interdit. Arbre factice dans un dossier temporaire.
lien_ok <- FALSE
if (.Platform$OS.type != "windows") {
  d_lien <- tempfile("garde_lien_"); dir.create(d_lien)
  commis_f <- file.path(normalizePath(d_lien), "depot", "tests", "reference"); dir.create(file.path(commis_f, "sous"), recursive = TRUE)
  dir.create(file.path(d_lien, "ext", "autre", "sous"), recursive = TRUE)
  lien_ok <- file.symlink(file.path(commis_f, "sous"), file.path(d_lien, "ext", "lien")) &&
    file.symlink(file.path(d_lien, "ext", "autre", "sous"), file.path(d_lien, "ext", "lien_autre"))
}
if (lien_ok) {
  verifier("garde du dossier de sortie, hôte POSIX : « .. » après un lien vers un sous-dossier de tests/reference/", {
    ext <- file.path(normalizePath(d_lien), "ext")
    interdits <- c(file.path(ext, "lien", "..", "x"), file.path(ext, "lien", "..", "neuf", "y"), file.path(ext, "lien", ".."),
                   file.path(ext, "lien", "..", "sous", "z"), file.path(ext, "lien", "z"))
    autorises <- c(file.path(ext, "x"), file.path(ext, "lien_autre", "..", "x"), file.path(ext, "lien", "..", "..", "x"),
                   file.path(ext, "lien", "..", "..", "ext", "y"), file.path(ext, "lien_autre", "..", ".."))
    est <- function(s) vapply(s, sortie_interdite, NA, commis = commis_f)
    mal <- c(interdits[!est(interdits)], autorises[est(autorises)])
    if (length(mal)) paste("mal classés :", paste(mal, collapse = " | ")) else TRUE
  })
} else cat("  [sauté] garde du dossier de sortie, hôte POSIX : liens symboliques indisponibles (hôte Windows ou système de fichiers sans liens)\n")
if (exists("d_lien", inherits = FALSE)) unlink(d_lien, recursive = TRUE)
# Formes de chemin (texte seul, `resoudre = FALSE` : exécutée sur toute
# plateforme, `courant` et `windows` posés) ; sous Windows, `/` et `\`
# séparent, un chemin absolu est `X:/`, `X:\`, UNC ou `/` (lecteur courant),
# la casse est ignorée, `X:rel` est relatif au lecteur X.
verifier("garde du dossier de sortie : formes de chemin Windows (séparateurs, lecteur, casse, UNC, relatifs)", {
  cw <- "C:/Depot/outil_tables"; rw <- "C:/Depot/outil_tables/tests/reference"
  interdits <- c("tests/reference/essai", "tests\\reference\\essai", "tests/reference", "tests/reference/", "./tests/../tests/reference/x",
                 "C:/Depot/outil_tables/tests/reference/x", "C:\\Depot\\outil_tables\\tests\\reference\\x",
                 "c:/depot/OUTIL_TABLES/Tests/Reference/x", "c:\\Depot\\outil_tables\\tests\\reference",
                 "/Depot/outil_tables/tests/reference/x", "C:tests/reference/x", "\\\\?\\C:\\Depot\\outil_tables\\tests\\reference\\x",
                 "C:/Depot/outil_tables/tests/reference/../reference/x", "C:\\Depot\\outil_tables\\tests\\reference\\\\x\\")
  autorises <- c("C:/Temp/sortie", "D:/Depot/outil_tables/tests/reference/x", "tests/reference_bis",
                 "C:/Depot/outil_tables/tests/referenceX", "C:/Depot/outil_tables/tests", "..", "tests/reference/../autre",
                 "C:autre", "\\Temp\\x", "E:\\", "C:\\")
  est <- function(s) vapply(s, sortie_interdite, NA, commis = rw, courant = cw, windows = TRUE, resoudre = FALSE)
  mal <- c(interdits[!est(interdits)], autorises[est(autorises)])
  if (length(mal)) paste("mal classés :", paste(mal, collapse = " | ")) else TRUE
})
verifier("garde du dossier de sortie : formes UNC (\\\\serveur\\partage, préfixe \\\\?\\UNC\\) et formes POSIX (casse, antislash)", {
  u <- function(s) sortie_interdite(s, "//serveur/partage/depot/tests/reference", "//serveur/partage/depot",
                                    windows = TRUE, resoudre = FALSE)
  p <- function(s) sortie_interdite(s, "/home/u/depot/tests/reference", "/home/u/depot", windows = FALSE, resoudre = FALSE)
  isTRUE(u("\\\\SERVEUR\\Partage\\depot\\tests\\reference\\x")) && isTRUE(u("\\\\?\\UNC\\serveur\\partage\\depot\\tests\\reference\\x")) &&
    isTRUE(u("tests/reference/x")) && !u("\\\\serveur\\autre\\depot\\tests\\reference\\x") && !u("\\\\serveur\\partage\\depot\\tests") &&
    all(vapply(c("tests/reference/x", "/home/u/depot/tests/reference", "/home/u/depot/tests/reference/",
                 "tests/./reference/../reference/x"), p, NA)) &&
    !any(vapply(c("/home/u/depot/tests/reference_bis", "/tmp/x", "/home/u/depot/Tests/reference", "tests\\reference", "/"), p, NA))
})
# Scripts en sous-processus : refus d'appel du producteur (avant toute
# installation ni écriture) ; ligne de commande de comparaison. Les modes
# creation, regeneration et bascule ne s'exécutent que sur la CI (issue #36) :
# les témoins qui les exercent posent GITHUB_ACTIONS=true dans leur
# sous-processus (env), faute de quoi la garde les refuserait avant le contrôle
# visé ; le cas sans CI de chaque mode est testé plus bas. Sur un poste, ces
# témoins contournent donc la garde « CI seule » (issue #46) : chacun doit
# s'arrêter sur le contrôle visé avant toute écriture, et le test échoue si le
# dossier de sortie demandé existe après l'appel (le producteur le crée avant
# toute production : une production non refusée d'emblée est détectée même
# après un réordonnancement des contrôles).
PRODUCTEUR <- file.path(RACINE, "tests", "reference", "produire_references.R")
COMPARATEUR <- file.path(RACINE, "tests", "reference", "comparer_references.R")
EN_CI <- "GITHUB_ACTIONS=true"
for (cas in list(
  list(args = c("--mode", "inconnu", "--plans", "tous", "--sortie", tempfile()), motif = "--mode parmi"),
  list(args = c("--mode", "creation", "--plans", "tous", "--sortie", tempfile()), motif = "--motif exigé", env = EN_CI),
  list(args = c("--mode", "bascule", "--plans", "R1", "--sortie", tempfile(), "--motif", "x"), motif = "--plans tous obligatoire",
       env = EN_CI),
  list(args = c("--mode", "creation", "--plans", "R99", "--sortie", tempfile(), "--motif", "x"), motif = "--plans : ", env = EN_CI),
  list(args = c("--mode", "regeneration", "--plans", "R99", "--sortie", tempfile(), "--motif", "x"), motif = "--plans : ", env = EN_CI),
  list(args = c("--mode", "creation", "--plans", "tous", "--sortie", shQuote(file.path(DOSSIER_REFERENCES, "essai")), "--motif", "x"),
       motif = "ne peut être tests/reference/", env = EN_CI),
  list(args = c("--mode", "releve", "--plans", "tous", "--sortie", tempfile()), motif = "mode releve refusé sur la CI",
       env = EN_CI))) {
  verifier(sprintf("producteur : appel refusé (%s%s), code 1, sans rien écrire sous tests/reference/", cas$motif,
                   if (is.null(cas$env)) "" else sprintf(" ; mode %s en CI", cas$args[2L])), {
    contenu <- function() if (dir.exists(DOSSIER_REFERENCES))
      list.files(DOSSIER_REFERENCES, recursive = TRUE, all.files = TRUE, include.dirs = TRUE) else NA
    avant <- contenu()
    sortie_t <- gsub("^'|'$", "", cas$args[match("--sortie", cas$args) + 1L])
    r <- executer_rscript(PRODUCTEUR, cas$args, env = if (is.null(cas$env)) "GITHUB_ACTIONS=false" else cas$env)
    if (file.exists(sortie_t) && !startsWith(normalizePath(sortie_t), normalizePath(DOSSIER_REFERENCES))) {
      fichiers <- list.files(sortie_t, recursive = TRUE, all.files = TRUE, include.dirs = TRUE)
      unlink(sortie_t, recursive = TRUE)
      sprintf("le dossier de sortie a été créé (%s)", if (length(fichiers)) paste(fichiers, collapse = ", ") else "vide")
    }
    else if (r$statut != 1L) sprintf("code %d", r$statut)
    else if (!any(grepl(cas$motif, r$sortie, fixed = TRUE, useBytes = TRUE))) paste("sortie :", paste(r$sortie, collapse = " | "))
    else if (!identical(avant, contenu())) "tests/reference/ modifié" else TRUE
  })
}
# Garde de #36 : hors CI (variable fausse ou vide), chacun des trois modes qui
# produisent des références sort avec le code 1 et le message renvoyant à
# l'ADR 0009, avant toute écriture (le dossier de sortie n'est pas créé,
# tests/reference/ est intact), même avec des arguments par ailleurs valides.
for (mode_ci in c("creation", "regeneration", "bascule")) for (ga in c("GITHUB_ACTIONS=false", "GITHUB_ACTIONS=")) {
  verifier(sprintf("producteur : mode %s refusé hors CI (%s), code 1, message ADR 0009, rien écrit", mode_ci, ga), {
    sortie_t <- tempfile("sortie_hors_ci_")
    contenu <- function() if (dir.exists(DOSSIER_REFERENCES))
      list.files(DOSSIER_REFERENCES, recursive = TRUE, all.files = TRUE, include.dirs = TRUE) else NA
    avant <- contenu()
    r <- executer_rscript(PRODUCTEUR, c("--mode", mode_ci, "--plans", "tous", "--sortie", shQuote(sortie_t), "--motif", "x"), env = ga)
    if (r$statut != 1L) sprintf("code %d", r$statut)
    else if (!any(grepl(sprintf("mode %s refus", mode_ci), r$sortie, fixed = TRUE, useBytes = TRUE)) ||
             !any(grepl("hors CI", r$sortie, fixed = TRUE, useBytes = TRUE)) ||
             !any(grepl("ADR 0009", r$sortie, fixed = TRUE, useBytes = TRUE))) paste("sortie :", paste(r$sortie, collapse = " | "))
    else if (file.exists(sortie_t)) { unlink(sortie_t, recursive = TRUE); "le dossier de sortie a été créé" }
    else if (!identical(avant, contenu())) "tests/reference/ modifié" else TRUE
  })
}
# Un plan dont la construction échoue est consigné comme non produit : les
# autres plans sont produits et comparés, ecarts.txt est écrit, code 1.
# Copie de l'outillage (même arbre installable : bibliothèque de la batterie
# réutilisée) dont plans_reference() ne garde que R1 et un R2 invalide
# (niveau 2), sans toucher tests/reference/. GITHUB_STEP_SUMMARY est vidée pour
# le sous-processus (le producteur n'écrit le résumé que si elle est non vide) :
# le résumé du job CI ne doit pas recevoir l'échec du témoin ; posée ici sur un
# fichier, elle prouve que le sous-processus ne l'écrit pas.
verifier("producteur : plan dont la construction échoue -> non produit, autres plans produits, ecarts.txt écrit, code 1 ; plan de suivi produit par suivre_experience(), non produit si la construction suivie ne l'est pas", local({
  d <- tempfile("producteur_temoin_"); dir.create(file.path(d, "tests", "reference"), recursive = TRUE)
  dir.create(file.path(d, "tests", "controles"))
  on.exit(unlink(d, recursive = TRUE))
  file.copy(file.path(RACINE, c("DESCRIPTION", "NAMESPACE", "LICENSE")), d)
  for (s in DOSSIERS_INSTALLES[dir.exists(file.path(RACINE, DOSSIERS_INSTALLES))])
    file.copy(file.path(RACINE, s), d, recursive = TRUE)
  file.copy(file.path(RACINE, "tests", "harnais.R"), file.path(d, "tests"))
  file.copy(file.path(RACINE, "tests", "controles", "plateforme.R"), file.path(d, "tests", "controles"))
  file.copy(file.path(DOSSIER_REFERENCES, c("produire_references.R", "outils_reference.R")),
            file.path(d, "tests", "reference"))
  cat("plans_reference <- function() list(",
      "R1 = list(identifiant = 'R1', description = 'temoin valide', plan = plan_reference(), entree = 'reference'),",
      "R2 = list(identifiant = 'R2', description = 'temoin invalide', plan = plan_reference(niveau = 2), entree = 'reference'))",
      # Plans de suivi (#661) : S1 suit une table reçue, S2 la construction en échec.
      "SUIVIS <- plans_suivi_reference()",
      "SUIVIS$R37$identifiant <- 'S1'; SUIVIS$R38$identifiant <- 'S2'; SUIVIS$R38$construction_suivie <- 'R2'",
      "plans_suivi_reference <- function() list(S1 = SUIVIS$R37, S2 = SUIVIS$R38)",
      sep = "\n", file = file.path(d, "tests", "reference", "outils_reference.R"), append = TRUE)
  sortie_t <- file.path(d, "sortie")
  resume_t <- file.path(d, "resume_job.md")
  ancien_resume <- Sys.getenv("GITHUB_STEP_SUMMARY", unset = NA)
  Sys.setenv(GITHUB_STEP_SUMMARY = resume_t)
  on.exit(if (is.na(ancien_resume)) Sys.unsetenv("GITHUB_STEP_SUMMARY") else Sys.setenv(GITHUB_STEP_SUMMARY = ancien_resume), add = TRUE)
  r <- executer_rscript(file.path(d, "tests", "reference", "produire_references.R"),
                        c("--mode", "releve", "--plans", "tous", "--sortie", shQuote(sortie_t)),
                        env = c("GITHUB_ACTIONS=false", "GITHUB_STEP_SUMMARY="))
  ecarts <- file.path(sortie_t, "ecarts.txt")
  texte <- if (file.exists(ecarts)) rawToChar(readBin(ecarts, "raw", file.size(ecarts))) else ""
  if (r$statut != 1L) sprintf("code %d : %s", r$statut, paste(utils::tail(r$sortie, 3L), collapse = " | "))
  else if (!file.exists(ecarts)) "ecarts.txt absent"
  else if (file.exists(resume_t) && file.size(resume_t) > 0) "le sous-processus a écrit dans GITHUB_STEP_SUMMARY"
  else if (!grepl("R2 : construction en .+chec : ", texte, useBytes = TRUE)) "R2 non consigné comme non produit dans ecarts.txt"
  else if (!grepl("R2 : fichier commit.+ non ; comparaison non produit ; admis NON", texte, useBytes = TRUE)) "ligne de bilan de R2 absente"
  else if (!file.exists(file.path(sortie_t, "references", "R1.tsv"))) "R1 non produit"
  else if (file.exists(file.path(sortie_t, "references", "R2.tsv"))) "R2.tsv produit malgré l'échec"
  else if (!grepl("R1 : fichier commit.+ non ; comparaison sans fichier commit.+ ; admis oui", texte, useBytes = TRUE)) "R1 non comparé"
  else if (!file.exists(file.path(sortie_t, "references", "S1.tsv")) ||
           !identical(lire_reference(file.path(sortie_t, "references", "S1.tsv"))$valeurs[["@classe"]], "suivi")) "plan de suivi S1 non produit"
  else if (!grepl("S2 : construction en .+chec : construction suivie R2 non produite", texte, useBytes = TRUE)) "S2 non consigné : construction suivie absente"
  else TRUE
}))
# Témoin de #28 : en LC_ALL=C, les libellés non ASCII du producteur ne sont pas
# abîmés dans ecarts.txt (« commit<c3><a9> »). Le plan témoin porte une
# description marquée UTF-8 (échappement \u), faute de quoi aucune chaîne
# marquée ne se mêle aux libellés et l'altération n'apparaîtrait pas.
verifier("producteur, sous-processus LC_ALL=C : libellés non ASCII d'ecarts.txt intacts (UTF-8, pas de <c3>)", local({
  d <- tempfile("producteur_c_"); dir.create(file.path(d, "tests", "reference"), recursive = TRUE)
  dir.create(file.path(d, "tests", "controles"))
  on.exit(unlink(d, recursive = TRUE))
  file.copy(file.path(RACINE, c("DESCRIPTION", "NAMESPACE", "LICENSE")), d)
  for (s in DOSSIERS_INSTALLES[dir.exists(file.path(RACINE, DOSSIERS_INSTALLES))])
    file.copy(file.path(RACINE, s), d, recursive = TRUE)
  file.copy(file.path(RACINE, "tests", "harnais.R"), file.path(d, "tests"))
  file.copy(file.path(RACINE, "tests", "controles", "plateforme.R"), file.path(d, "tests", "controles"))
  file.copy(file.path(DOSSIER_REFERENCES, c("produire_references.R", "outils_reference.R")),
            file.path(d, "tests", "reference"))
  cat("plans_reference <- function() list(",
      "R1 = list(identifiant = 'R1', description = 'd\\u00e9c\\u00e8s', plan = plan_reference(), entree = 'reference'))",
      "plans_suivi_reference <- function() list()",
      sep = "\n", file = file.path(d, "tests", "reference", "outils_reference.R"), append = TRUE)
  sortie_t <- file.path(d, "sortie")
  r <- executer_rscript(file.path(d, "tests", "reference", "produire_references.R"),
                        c("--mode", "releve", "--plans", "tous", "--sortie", shQuote(sortie_t)),
                        env = c("LC_ALL=C", "GITHUB_ACTIONS=false", "GITHUB_STEP_SUMMARY="))
  ecarts <- file.path(sortie_t, "ecarts.txt")
  octets <- if (file.exists(ecarts)) readBin(ecarts, "raw", file.size(ecarts)) else raw(0)
  texte <- rawToChar(octets)
  attendu <- c(charToRaw("d"), as.raw(c(0xc3, 0xa9)), charToRaw("c"), as.raw(c(0xc3, 0xa8)), charToRaw("s : aucun fichier commit"),
               as.raw(c(0xc3, 0xa9)), charToRaw(" (cr"), as.raw(c(0xc3, 0xa9)), charToRaw("ation)"))
  contient <- function(x, motif) {
    i <- seq_len(length(x) - length(motif) + 1L)
    any(vapply(i, function(k) identical(x[k:(k + length(motif) - 1L)], motif), NA))
  }
  if (r$statut != 0L) sprintf("code %d : %s", r$statut, paste(utils::tail(r$sortie, 3L), collapse = " | "))
  else if (!file.exists(ecarts)) "ecarts.txt absent"
  else if (grepl("<c3>", texte, fixed = TRUE, useBytes = TRUE)) "ecarts.txt contient <c3> (littéraux non marqués UTF-8)"
  else if (!validUTF8(texte)) "ecarts.txt n'est pas de l'UTF-8 valide"
  else if (!contient(octets, attendu)) "libellé « décès : aucun fichier commité (création) » absent ou altéré"
  else TRUE
}))
verifier("comparer_references.R : deux fichiers identiques -> code 0, verdict OK", {
  r <- executer_rscript(COMPARATEUR, c(shQuote(F_BASE), shQuote(F_BASE)))
  r$statut == 0L && any(grepl("Verdict : OK", r$sortie, fixed = TRUE, useBytes = TRUE)) &&
    any(grepl("Identifiant de plateforme : identique", r$sortie, fixed = TRUE, useBytes = TRUE))
})
verifier("comparer_references.R : référence altérée au-delà de la tolérance -> code 1, ligne d'écart imprimée", {
  f <- tempfile(fileext = ".tsv"); ecrire_reference(alterer(P_SAUTS, 1 + 2e-14), f)
  r <- executer_rscript(COMPARATEUR, c(shQuote(F_BASE), shQuote(f))); unlink(f)
  r$statut == 1L && any(grepl(paste0(P_SAUTS, " | 3981 | 1 | "), r$sortie, fixed = TRUE, useBytes = TRUE)) &&
    any(grepl("Verdict : ECHEC", r$sortie, fixed = TRUE, useBytes = TRUE))
})
verifier("comparer_references.R : appel invalide -> code 2", executer_rscript(COMPARATEUR, F_BASE)$statut == 2L)
unlink(F_BASE)

# Chaînes et locale (ADR 0007, point 9.3 ; décision M54) : T1 aller-retour
# de chaînes non ASCII, T2 refus d'une chaîne non ASCII non marquée en
# locale C, T3 sonde de l'installation, T4 grandeurs de R1 identiques octet
# pour octet en LC_ALL=C et sous une locale UTF-8.
fichier_courant("références de non-régression (ADR 0009) : chaînes non ASCII et locale (T1 à T4)")

# LOCALE_UTF8 : locale UTF-8 disponible, sondée plus haut (empreinte, sous-processus).
# Code commun aux sous-processus : tablexp de la batterie, outillage chargé
# en UTF-8, chaînes construites depuis leurs octets (aucun littéral non
# ASCII dans le script, dont le marquage dépendrait de la locale).
code_chaines <- c(
  sprintf("library(tablexp, lib.loc = %s)", deparse(BIBLIOTHEQUE)),
  sprintf("for (e in parse(%s, encoding = 'UTF-8', keep.source = FALSE)) eval(e, globalenv())",
          deparse(file.path(RACINE, "tests", "reference", "outils_reference.R"))),
  "u8 <- function(o) { x <- rawToChar(as.raw(o)); Encoding(x) <- 'UTF-8'; x }",
  # « é », « à », « « », « » », et « « été » à\\t\"x\" » (échappements compris)
  "NON_ASCII <- c(u8(c(0xc3, 0xa9)), u8(c(0xc3, 0xa0)), u8(c(0xc2, 0xab)), u8(c(0xc2, 0xbb)),",
  "  u8(c(0xc2, 0xab, 0x20, 0xc3, 0xa9, 0x74, 0xc3, 0xa9, 0x20, 0xc2, 0xbb, 0x20, 0xc3, 0xa0, 0x09, 0x22, 0x78, 0x22, 0x5c)), NA)",
  "octets <- function(v) lapply(v, function(s) if (is.na(s)) NA else charToRaw(s))",
  "aller_retour <- function(v) {",
  "  x <- structure(list(fiche = list(m = v, f = factor(v[!is.na(v)]))), class = 'construction')",
  "  g <- aplatir_construction(x); f <- tempfile(); ecrire_reference(g, f); l <- lire_reference(f); unlink(f)",
  "  identical(octets(l$valeurs[['fiche/m']]), octets(v)) && identical(l$types, g$types) &&",
  "    identical(octets(l$valeurs[['fiche/f']]), octets(v[!is.na(v)])) &&",
  "    all(validUTF8(l$valeurs[['fiche/m']][!is.na(v)])) && all(Encoding(l$valeurs[['fiche/m']][!is.na(v)]) == 'UTF-8')",
  "}")
eval(parse(text = code_chaines[-(1:2)]))
verifier("T1 : aller-retour au bit près de chaînes non ASCII marquées UTF-8 (é, à, « , », échappements)",
         aller_retour(NON_ASCII))
if (isTRUE(l10n_info()[["UTF-8"]])) {
  verifier("T1 : même aller-retour, chaînes non marquées (session UTF-8)", {
    v <- NON_ASCII; Encoding(v) <- "unknown"; aller_retour(v)
  })
} else cat("  [sauté] T1, chaînes non marquées : session hors UTF-8 (le cas relève de T2)\n")
script <- tempfile(fileext = ".R")
writeLines(c(code_chaines,
  "cat('T1', aller_retour(NON_ASCII), '\\n')",
  "v <- NON_ASCII[1L]; Encoding(v) <- 'unknown'",
  "r <- tryCatch({ atome(v, 'fiche/m'); 'aucun refus' }, refus_reference = function(e) e$chemin)",
  "cat('T2', identical(r, 'fiche/m'), '\\n')",
  "cat('T2t', identical(atome(NON_ASCII[1L], 'fiche/m')$type, 'character'), '\\n')",
  "cat('LOCALE', Sys.getlocale('LC_CTYPE'), '\\n')"), script)
r_c <- executer_rscript(script, env = "LC_ALL=C")
unlink(script)
ligne <- function(r, cle) sub(paste0("^", cle, " "), "", grep(paste0("^", cle, " "), r$sortie, value = TRUE))
verifier("T1, sous-processus LC_ALL=C : aller-retour au bit près des chaînes marquées UTF-8",
         if (r_c$statut != 0L) paste(r_c$sortie, collapse = " | ")
         else identical(trimws(ligne(r_c, "LOCALE")), "C") && identical(trimws(ligne(r_c, "T1")), "TRUE"))
verifier("T2, sous-processus LC_ALL=C : chaîne non ASCII non marquée -> refus_reference au chemin fautif",
         identical(trimws(ligne(r_c, "T2")), "TRUE"))
verifier("T2, témoin : la même chaîne marquée UTF-8 passe", identical(trimws(ligne(r_c, "T2t")), "TRUE"))

# T3 : sonde de l'installation de la batterie ; témoin : installation forcée
# en LC_ALL=C, sonde lue dans une session LC_ALL=C (une session UTF-8 ne
# convertit rien et la sonde y passerait, mesuré).
verifier("T3 : sonde UTF-8 de l'installation de la batterie (STATUT_EMPREINTE_RESULTAT)", isTRUE(sonde_utf8()))
t3 <- system.time({
  lib_c <- tempfile("tablexp_lib_C_"); dir.create(lib_c)
  # LC_ALL posée dans ce processus le temps de l'installation : sous Windows,
  # system2(env =) n'est pas pris en charge (la variable n'atteint pas
  # R CMD INSTALL, qui installe alors en UTF-8 et la sonde passe : mesuré),
  # comme dans executer_rscript().
  ancien_lc_all <- Sys.getenv("LC_ALL", unset = NA)
  Sys.setenv(LC_ALL = "C")
  inst <- suppressWarnings(system2(file.path(R.home("bin"), "R"),
                                   c("CMD", "INSTALL", "--no-docs", "-l", shQuote(lib_c), shQuote(RACINE)),
                                   stdout = TRUE, stderr = TRUE))
  if (is.na(ancien_lc_all)) Sys.unsetenv("LC_ALL") else Sys.setenv(LC_ALL = ancien_lc_all)
  script <- tempfile(fileext = ".R")
  writeLines(c("h <- new.env()", sprintf("sys.source(%s, envir = h)", deparse(file.path(RACINE, "tests", "harnais.R"))),
               sprintf("library(tablexp, lib.loc = %s)", deparse(lib_c)),
               "cat('SONDE', h$sonde_utf8(), '\\n')"), script)
  r3 <- executer_rscript(script, env = "LC_ALL=C")
  unlink(c(script, lib_c), recursive = TRUE)
})[["elapsed"]]
cat(sprintf("  T3, témoin : installation en LC_ALL=C et sonde, %.1f s\n", t3))
verifier("T3, témoin : installation forcée en LC_ALL=C -> sonde en échec (session LC_ALL=C)",
         if (!is.null(attr(inst, "status"))) paste(inst, collapse = " | ")
         else identical(trimws(ligne(r3, "SONDE")), "FALSE"))

# T4 : R1 aplati et écrit en LC_ALL=C et sous une locale UTF-8, sur la
# bibliothèque de la batterie : corps identiques octet pour octet.
if (nzchar(LOCALE_UTF8)) {
  sorties <- c(C = tempfile(fileext = ".tsv"), U = tempfile(fileext = ".tsv"))
  script <- tempfile(fileext = ".R")
  writeLines(c(code_chaines[1:2], "j <- jeu_reference()",
               "x <- construire_table(j$donnees, j$roles, plans_reference()$R1$plan)",
               "ecrire_reference(aplatir_construction(x), commandArgs(TRUE)[1L], c(identifiant = 'R1'))"), script)
  t4 <- system.time({
    r4 <- list(C = executer_rscript(script, sorties[["C"]], env = "LC_ALL=C"),
               U = executer_rscript(script, sorties[["U"]], env = paste0("LC_ALL=", LOCALE_UTF8)))
  })[["elapsed"]]
  cat(sprintf("  T4 : R1 en LC_ALL=C et LC_ALL=%s, %.1f s\n", LOCALE_UTF8, t4))
  verifier(sprintf("T4 : R1 aplati en LC_ALL=C et en LC_ALL=%s : fichiers identiques octet pour octet", LOCALE_UTF8), {
    if (r4$C$statut != 0L || r4$U$statut != 0L) paste(c(r4$C$sortie, r4$U$sortie), collapse = " | ")
    else identical(readBin(sorties[["C"]], "raw", file.info(sorties[["C"]])$size),
                   readBin(sorties[["U"]], "raw", file.info(sorties[["U"]])$size))
  })
  unlink(c(script, sorties))
} else cat("  [sauté] T4 : aucune locale UTF-8 disponible parmi", paste(LOCALES_UTF8, collapse = ", "), "\n")

# Mécanisme générique des transitions (ADR 0009, point 9.5 ; #47) : témoins
# sur des objets de référence en mémoire (rien n'est écrit sous
# tests/reference/). `nouveau` est ce que produit le moteur ; chaque témoin en
# tire la référence « commitée » (état d'avant) en défaisant le seul
# changement qu'il teste. Deux témoins rejouent des cas réels : celui de #37
# sur R1 recalculé (aplatis), remis en double en mémoire, et le constat de la
# permutation (g_permute_r6, construit plus haut) pour la garde 3.2.
fichier_courant("références de non-régression (ADR 0009, point 9.5) : mécanisme générique des transitions, témoins (#47)")

verifier("transitions en cours : liste bien formée (champs, issues, plans de référence, natures)", {
  p <- valider_transitions(TRANSITIONS_EN_COURS)
  if (length(p)) p else TRUE
})

local({
  nouveau <- list(
    types = c("fiche/empreintes/donnees" = "character", "fiche/version" = "character", "brut/resultat/poisson/taux" = "double",
              "s/cellules" = "integer", "s/n" = "integer", "s/nouveau" = "integer"),
    valeurs = list("fiche/empreintes/donnees" = strrep("a", 32L), "fiche/version" = "v2", "brut/resultat/poisson/taux" = c(0.1, 0.2, 0.3),
                   "s/cellules" = c(149L, 75L), "s/n" = c(1L, 2L, 3L), "s/nouveau" = 7L))
  # États d'avant, un par nature.
  def_type <- function(r) { r$types[["s/cellules"]] <- "double"; r$valeurs[["s/cellules"]] <- c(149, 75); r }
  def_valeur <- function(r) { r$valeurs[["brut/resultat/poisson/taux"]][3L] <- 0.35; r }
  def_chaine <- function(r) { r$valeurs[["fiche/version"]] <- "v1"; r }
  def_ajout <- function(r) { r$types <- r$types[names(r$types) != "s/nouveau"]; r$valeurs <- r$valeurs[names(r$valeurs) != "s/nouveau"]; r }
  def_retrait <- function(r) { r$types[["s/ancien"]] <- "integer"; r$valeurs[["s/ancien"]] <- 5L; r }
  derive <- function(r) { r$valeurs[["s/n"]][2L] <- 9L; r }  # dérive non déclarée
  ch <- list(
    type = list(chemin = "s/cellules", nature = "type", de = "double", vers = "integer"),
    valeur = list(chemin = "brut/resultat/poisson/taux", nature = "valeur", valeurs = 0.3, positions = 3L),
    "valeur de chaîne" = list(chemin = "fiche/version", nature = "valeur de chaîne", valeurs = "v2"),
    ajout = list(chemin = "s/nouveau", nature = "ajout", type = "integer", longueur = 1L),
    retrait = list(chemin = "s/ancien", nature = "retrait", type = "integer", longueur = 1L))
  avant <- list(type = def_type, valeur = def_valeur, "valeur de chaîne" = def_chaine, ajout = def_ajout, retrait = def_retrait)
  strict <- function(ref, g) { r <- comparer_references(ref, g); if (r$ok) TRUE else "comparaison en échec" }
  fixe <- function(...) list(...)
  # Statuts enregistrés par un appel du harnais, sans les conserver au bilan.
  lignes_de <- function(expr) {
    anciennes <- .harnais$lignes; fichier <- .harnais$fichier
    on.exit({ .harnais$lignes <- anciennes; .harnais$fichier <- fichier })
    utils::capture.output(expr)
    .harnais$lignes[seq_len(nrow(.harnais$lignes)) > nrow(anciennes), , drop = FALSE]
  }
  tr <- function(issue, plans, ...) list(issue = issue, plans = plans, changements = list(...))

  for (n in NATURES_TRANSITION) {
    old <- avant[[n]](nouveau)
    verifier(sprintf("témoin 9.5, nature « %s » : la comparaison stricte échoue, le seul écart déclaré passe", n),
             !comparer_references(old, nouveau)$ok && isTRUE(seul_ecart(old, nouveau, fixe(ch[[n]]))))
    verifier(sprintf("témoin 9.5, nature « %s » : un écart non déclaré en plus échoue", n),
             is.character(seul_ecart(derive(old), nouveau, fixe(ch[[n]]))))
    verifier(sprintf("témoin 9.5, nature « %s » : le changement non déclaré échoue", n),
             is.character(seul_ecart(old, nouveau, list())))
  }
  mauvais <- function(old, changement, motif) {
    r <- seul_ecart(old, nouveau, fixe(changement))
    if (is.character(r) && grepl(motif, r, fixed = TRUE, useBytes = TRUE)) TRUE else sprintf("résultat : %s", paste(r, collapse = " "))
  }
  verifier("témoin 9.5, valeur : valeur déclarée différente de celle de l'objet -> échec",
           is.character(seul_ecart(def_valeur(nouveau), nouveau, fixe(modifyList(ch$valeur, list(valeurs = 0.31))))))
  verifier("témoin 9.5, valeur de chaîne : chaîne déclarée différente de celle de l'objet -> échec",
           is.character(seul_ecart(def_chaine(nouveau), nouveau, fixe(modifyList(ch[["valeur de chaîne"]], list(valeurs = "v3"))))))
  verifier("témoin 9.5, type : conversion avec perte (valeurs non entières) refusée",
           mauvais({ o <- def_type(nouveau); o$valeurs[["s/cellules"]][1L] <- 149.5; o }, ch$type, "avec perte"))
  # logical -> character (#177) : vecteur vide seulement.
  vide_logique <- function(r) { r$types[["s/etat"]] <- "logical"; r$valeurs[["s/etat"]] <- logical(0); r }
  nouveau_etat <- nouveau
  nouveau_etat$types[["s/etat"]] <- "character"; nouveau_etat$valeurs[["s/etat"]] <- character(0)
  ch_etat <- list(chemin = "s/etat", nature = "type", de = "logical", vers = "character")
  verifier("témoin 9.5, type logical -> character (#177) : vecteur vide, la comparaison stricte échoue, le seul écart déclaré passe, un écart non déclaré en plus échoue",
           !comparer_references(vide_logique(nouveau_etat), nouveau_etat)$ok &&
             isTRUE(seul_ecart(vide_logique(nouveau_etat), nouveau_etat, fixe(ch_etat))) &&
             is.character(seul_ecart(derive(vide_logique(nouveau_etat)), nouveau_etat, fixe(ch_etat))))
  verifier("témoin 9.5, type logical -> character (#177) : vecteur non vide refusé ; type déjà character non observé ; type logical -> integer refusé par valider_transitions()", {
    plein <- vide_logique(nouveau_etat); plein$valeurs[["s/etat"]] <- c(TRUE, NA)
    r1 <- seul_ecart(plein, nouveau_etat, fixe(ch_etat))
    r2 <- seul_ecart(nouveau_etat, nouveau_etat, fixe(ch_etat))
    if (!(is.character(r1) && grepl("non vide", r1, fixed = TRUE, useBytes = TRUE))) paste("vecteur non vide :", paste(r1, collapse = " "))
    else if (!(is.character(r2) && grepl("type déjà character", r2, fixed = TRUE, useBytes = TRUE))) paste("type déjà character :", paste(r2, collapse = " "))
    else if (length(valider_transitions(list(tr("#901", "R1", ch_etat))))) "logical -> character refusé par valider_transitions()"
    else if (!length(valider_transitions(list(tr("#901", "R1", modifyList(ch_etat, list(vers = "integer"))))))) "logical -> integer accepté"
    else if (!length(valider_transitions(list(tr("#901", "R1", modifyList(ch_etat, list(de = "character", vers = "logical"))))))) "character -> logical accepté"
    else TRUE
  })
  # Nature « valeur » à valeurs logiques (#540) : lignes ajoutées à un
  # data.frame à colonne logical, sur une référence logical seulement.
  verifier("témoin 9.5, valeur à valeurs logiques (#540) : ligne ajoutée à un vecteur logical, la comparaison stricte échoue, le seul écart déclaré passe ; valeurs logiques différentes de l'objet, écart non déclaré en plus, valeurs numériques sur une référence logical et valeurs logiques sur une référence integer refusés ; valider_transitions() accepte des valeurs logiques non vides, refuse logical(0)", {
    nl <- nouveau; nl$types[["s/ok"]] <- "logical"; nl$valeurs[["s/ok"]] <- c(TRUE, FALSE, TRUE)
    ol <- nl; ol$valeurs[["s/ok"]] <- c(TRUE, FALSE)
    ch_l <- list(chemin = "s/ok", nature = "valeur", valeurs = c(TRUE, FALSE, TRUE))
    r_num <- seul_ecart(ol, nl, fixe(modifyList(ch_l, list(valeurs = c(1, 0, 1)))))
    r_int <- seul_ecart({ o <- nl; o$valeurs[["s/n"]] <- c(1L, 2L); o }, nl,
                        fixe(list(chemin = "s/n", nature = "valeur", valeurs = c(TRUE, TRUE, FALSE))))
    tous_l <- c(strict = !comparer_references(ol, nl)$ok, passe = isTRUE(seul_ecart(ol, nl, fixe(ch_l))),
                differente = is.character(seul_ecart(ol, nl, fixe(modifyList(ch_l, list(valeurs = c(TRUE, TRUE, TRUE)))))),
                derive = is.character(seul_ecart(derive(ol), nl, fixe(ch_l))),
                numeriques = is.character(r_num) && grepl("valeurs numériques déclarées pour une référence logical", r_num, fixed = TRUE, useBytes = TRUE),
                logiques = is.character(r_int) && grepl("valeurs logiques déclarées pour une référence integer", r_int, fixed = TRUE, useBytes = TRUE),
                forme = !length(valider_transitions(list(tr("#901", "R1", ch_l)))) &&
                  length(valider_transitions(list(tr("#901", "R1", modifyList(ch_l, list(valeurs = logical(0))))))) > 0L)
    if (all(tous_l)) TRUE else paste(names(tous_l)[!tous_l], collapse = ", ")
  })
  verifier("témoin 9.5, type : type de la référence autre que le type déclaré refusé",
           mauvais(def_type(nouveau), modifyList(ch$type, list(chemin = "fiche/version")), "type character de la référence"))
  verifier("témoin 9.5, type : chemin absent de la référence refusé",
           mauvais(def_type(nouveau), modifyList(ch$type, list(chemin = "s/inconnu")), "absent de la référence"))
  verifier("témoin 9.5, valeur : positions hors du vecteur refusées",
           mauvais(def_valeur(nouveau), modifyList(ch$valeur, list(positions = 4L)), "valeur(s) déclarée(s)"))
  verifier("témoin 9.5, valeur : nature « valeur » sur un chemin character refusée",
           mauvais(def_chaine(nouveau), modifyList(ch$valeur, list(chemin = "fiche/version")), "incompatible"))
  verifier("témoin 9.5, ajout : chemin absent de l'objet refusé",
           mauvais(def_ajout(nouveau), modifyList(ch$ajout, list(chemin = "s/inconnu")), "absent de l'objet"))
  verifier("témoin 9.5, retrait : chemin encore présent dans l'objet refusé",
           mauvais(def_ajout(nouveau), modifyList(ch$retrait, list(chemin = "s/n")), "encore présent"))

  # Plusieurs transitions simultanées sur un même plan : union.
  ref_tout <- def_retrait(def_ajout(def_chaine(def_valeur(def_type(nouveau)))))
  t_a <- tr("#901", c("R1", "R2"), ch$type, ch$valeur)
  t_b <- tr("#902", "R1", ch[["valeur de chaîne"]], ch$ajout, ch$retrait)
  verifier("témoin 9.5, union : deux transitions (cinq natures, issues différentes) sur un même plan -> seul écart", {
    u <- changements_du_plan("R1", list(t_a, t_b))
    length(u$changements) == 5L && identical(u$issues, c("#901", "#902")) &&
      isTRUE(seul_ecart(ref_tout, nouveau, u$changements)) && !comparer_references(ref_tout, nouveau)$ok
  })
  verifier("témoin 9.5, union : la transition sur un autre plan ne s'ajoute pas ; chaque transition est nécessaire", {
    u2 <- changements_du_plan("R2", list(t_a, t_b))$changements
    length(u2) == 2L && is.character(seul_ecart(ref_tout, nouveau, u2)) &&
      is.character(seul_ecart(ref_tout, nouveau, changements_du_plan("R1", list(t_a))$changements))
  })
  # Même chemin : positions disjointes (deux issues), natures différentes
  # (type puis valeur) dans l'un ou l'autre ordre, conflit, idempotence.
  n2 <- nouveau; n2$valeurs[["s/cellules"]] <- c(149L, 80L); n2$valeurs[["brut/resultat/poisson/taux"]] <- c(0.15, 0.2, 0.3)
  old2 <- def_type(n2); old2$valeurs[["brut/resultat/poisson/taux"]][1L] <- 0.1; old2$valeurs[["brut/resultat/poisson/taux"]][3L] <- 0.35
  v1 <- list(chemin = "brut/resultat/poisson/taux", nature = "valeur", valeurs = 0.15, positions = 1L)
  v3 <- list(chemin = "brut/resultat/poisson/taux", nature = "valeur", valeurs = 0.3, positions = 3L)
  vc <- list(chemin = "s/cellules", nature = "valeur", valeurs = 80L, positions = 2L)
  old2$valeurs[["s/cellules"]] <- c(149, 75)
  verifier("témoin 9.5, union sur un même chemin : positions disjointes de deux issues -> seul écart", {
    u <- changements_du_plan("R1", list(tr("#903", "R1", v1, ch$type), tr("#904", "R1", v3, vc)))$changements
    isTRUE(seul_ecart(old2, n2, u)) && is.character(seul_ecart(old2, n2, fixe(v1, ch$type, vc)))
  })
  verifier("témoin 9.5, union sur un même chemin : type et valeur du même chemin, dans l'un ou l'autre ordre", {
    isTRUE(seul_ecart(old2, n2, fixe(v1, v3, ch$type, vc))) && isTRUE(seul_ecart(old2, n2, fixe(vc, v3, v1, ch$type)))
  })
  verifier("témoin 9.5, union sur un même chemin : deux valeurs différentes à une même position -> conflit", {
    r <- seul_ecart(old2, n2, fixe(ch$type, vc, v1, v3, modifyList(v3, list(valeurs = 0.31))))
    is.character(r) && grepl("deux transitions", r, fixed = TRUE, useBytes = TRUE)
  })
  verifier("témoin 9.5, union sur un même chemin : même valeur déclarée deux fois (deux issues) -> sans conflit",
           isTRUE(seul_ecart(old2, n2, fixe(ch$type, ch$type, vc, vc, v1, v3, v3))))

  # Branchement par plan : plan listé, plan resté listé après la
  # régénération (succès inattendu), plan non listé.
  statuts <- function(id, ref, transitions, g = nouveau, donnees = NULL, roles = NULL) {
    l <- lignes_de(controler_plan(id, sprintf("%s : comparaison stricte", id), ref, g, strict(ref, g), transitions, donnees, roles))
    stats::setNames(l$statut, NULL)
  }
  verifier("témoin 9.5, plan listé : test « seul écart » réussi et comparaison stricte en échec attendu renvoyant à l'issue", {
    l <- lignes_de(controler_plan("R1", "R1 : stricte", def_type(nouveau), nouveau, strict(def_type(nouveau), nouveau), list(tr("#901", "R1", ch$type))))
    identical(l$statut, c("OK", "ATTENDU")) && grepl("{#901}", l$nom[2L], fixed = TRUE, useBytes = TRUE) &&
      grepl("#901", l$nom[1L], fixed = TRUE, useBytes = TRUE)
  })
  verifier("témoin 9.5, plans de deux issues : l'échec attendu renvoie à la première issue de la liste",
           grepl("{#901}", lignes_de(controler_plan("R1", "R1 : stricte", ref_tout, nouveau, strict(ref_tout, nouveau), list(t_a, t_b)))$nom[2L],
                 fixed = TRUE, useBytes = TRUE))
  verifier("témoin 9.5, plan resté listé après la régénération : « seul écart » en échec (changement non observé) et succès inattendu (la batterie échouerait)",
           identical(statuts("R1", nouveau, list(t_a)), c("ECHEC", "INATTENDU")))
  verifier("témoin 9.5, plan listé et écart non déclaré : « seul écart » en échec, comparaison stricte en échec attendu",
           identical(statuts("R1", derive(def_type(nouveau)), list(tr("#901", "R1", ch$type))), c("ECHEC", "ATTENDU")))
  verifier("témoin 9.5, plan non listé : test ordinaire, en échec sur un écart (R2 absent de la transition de R1)",
           identical(statuts("R2", def_type(nouveau), list(tr("#901", "R1", ch$type))), "ECHEC"))
  verifier("témoin 9.5, plan non listé : test ordinaire, réussi sans écart",
           identical(statuts("R2", nouveau, list(tr("#901", "R1", ch$type))), "OK") && identical(statuts("R1", nouveau, list()), "OK"))

  # Mal formé : chaque défaut de forme est relevé.
  bien <- list(tr("#901", "R1", ch$type, ch$valeur, ch[["valeur de chaîne"]], ch$ajout, ch$retrait))
  verifier("témoin 9.5, forme : une transition bien formée et la liste vide sont acceptées",
           !length(valider_transitions(bien)) && !length(valider_transitions(list())))
  for (cas in list(
    list("nature inconnue", list(tr("#901", "R1", list(chemin = "s/n", nature = "quelconque")))),
    list("issue sans #", list(tr("37", "R1", ch$ajout))),
    list("élément non liste (list(\"#35\"), au lieu d'une erreur R brute)", list("#35")),
    list("issue en double sur un plan commun", list(tr("#901", c("R1", "R2"), ch$ajout), tr("#901", "R2", ch$retrait))),
    list("plan de référence inconnu", list(tr("#901", "R99", ch$ajout))),
    list("aucun changement", list(tr("#901", "R1"))),
    list("champ hors de la nature (valeurs sur un type)", list(tr("#901", "R1", modifyList(ch$type, list(valeurs = 1))))),
    list("conversion de type hors double / integer", list(tr("#901", "R1", modifyList(ch$type, list(vers = "character"))))),
    list("valeurs sans positions de même longueur", list(tr("#901", "R1", modifyList(ch$valeur, list(positions = 1:2))))),
    list("positions dupliquées", list(tr("#901", "R1", modifyList(ch$valeur, list(valeurs = c(1, 2), positions = c(1L, 1L)))))),
    list("valeur de chaîne numérique", list(tr("#901", "R1", modifyList(ch[["valeur de chaîne"]], list(valeurs = 1)))))))
    verifier(sprintf("témoin 9.5, forme : %s -> relevé par valider_transitions()", cas[[1L]]), length(valider_transitions(cas[[2L]])) > 0L)

  # Doubles sans tolérance déclarée des références à régénérer.
  verifier("témoin 9.5, restes : type converti depuis double et retrait de type double admis ; retrait d'un autre type, valeur, ajout et autre plan non admis", {
    restes <- list(R1 = c("s/cellules", "s/vieux", "s/ancien", "brut/resultat/poisson/taux"), R2 = "s/cellules")
    vieux <- list(chemin = "s/vieux", nature = "retrait", type = "double", longueur = 1L)
    r <- restes_hors_transitions(restes, list(tr("#901", "R1", ch$type, vieux, ch$retrait, ch$valeur, ch$ajout)))
    identical(r$R1, c("s/ancien", "brut/resultat/poisson/taux")) && identical(r$R2, "s/cellules") &&
      identical(issue_des_restes(list(tr("#902", "R1", ch$valeur), tr("#901", "R1", ch$type))), "#901")
  })

  # Changement de longueur : « valeur » sans positions remplace tout le vecteur.
  n3 <- nouveau; n3$valeurs[["s/n"]] <- c(1L, 2L)
  v_entier <- list(chemin = "s/n", nature = "valeur", valeurs = c(1L, 2L))
  verifier("témoin 9.5, longueur : vecteur entier de longueur 3 -> 2 déclaré sans positions -> seul écart ; sans déclaration -> échec", {
    isTRUE(seul_ecart(nouveau, n3, fixe(v_entier))) && is.character(seul_ecart(nouveau, n3, list())) &&
      is.character(seul_ecart(nouveau, n3, fixe(modifyList(v_entier, list(valeurs = c(1L, 3L))))))
  })
  verifier("témoin 9.5, longueur : longueur changée avec positions -> refusée", {
    r <- seul_ecart(nouveau, n3, fixe(modifyList(v_entier, list(positions = 1:3))))
    r2 <- seul_ecart(nouveau, n3, fixe(modifyList(v_entier, list(positions = 1:2))))
    is.character(r) && is.character(r2)
  })
  verifier("témoin 9.5, longueur : chaîne, 3 -> 1 élément sans positions -> seul écart", {
    a <- nouveau; a$valeurs[["fiche/version"]] <- c("v2", "v3", "v4")
    isTRUE(seul_ecart(a, nouveau, fixe(list(chemin = "fiche/version", nature = "valeur de chaîne", valeurs = "v2"))))
  })

  # Ajout et retrait : type et longueur déclarés, vérifiés.
  for (cas in list(
    list("ajout, type faux", def_ajout(nouveau), modifyList(ch$ajout, list(type = "double"))),
    list("ajout, longueur fausse", def_ajout(nouveau), modifyList(ch$ajout, list(longueur = 2L))),
    list("retrait, type faux", def_retrait(nouveau), modifyList(ch$retrait, list(type = "double"))),
    list("retrait, longueur fausse", def_retrait(nouveau), modifyList(ch$retrait, list(longueur = 3L)))))
    verifier(sprintf("témoin 9.5, %s -> refusé", cas[[1L]]), is.character(seul_ecart(cas[[2L]], nouveau, fixe(cas[[3L]]))))

  # Règle « observé » : jugée sur la référence lue, avant alignement.
  non_observe <- function(old, changements) {
    r <- seul_ecart(old, nouveau, changements)
    if (is.character(r) && grepl("changement déclaré non observé", r, fixed = TRUE, useBytes = TRUE)) TRUE else sprintf("résultat : %s", paste(r, collapse = " "))
  }
  verifier("témoin 9.5, observé : retrait d'un chemin absent des deux côtés -> refusé", non_observe(nouveau, fixe(ch$retrait)))
  verifier("témoin 9.5, observé : ajout d'un chemin déjà présent dans la référence -> refusé", non_observe(nouveau, fixe(ch$ajout)))
  verifier("témoin 9.5, observé : type déjà converti dans la référence -> refusé", non_observe(nouveau, fixe(ch$type)))
  verifier("témoin 9.5, observé : valeur déclarée égale à celle de la référence (une position, vecteur entier) -> refusé",
           isTRUE(non_observe(nouveau, fixe(ch$valeur))) && isTRUE(non_observe(nouveau, fixe(ch[["valeur de chaîne"]]))) &&
             isTRUE(non_observe(nouveau, fixe(modifyList(ch$valeur, list(positions = NULL, valeurs = c(0.1, 0.2, 0.3)))))))
  verifier("témoin 9.5, observé : une position déclarée sur deux égale à la référence -> refusé",
           isTRUE(non_observe(def_valeur(nouveau), fixe(modifyList(ch$valeur, list(positions = c(1L, 3L), valeurs = c(0.1, 0.3)))))))
  verifier("témoin 9.5, observé : un seul des changements d'une union non observé -> refusé",
           isTRUE(non_observe(def_valeur(nouveau), fixe(ch$valeur, ch$type))))

  # Union : déclarations contradictoires.
  verifier("témoin 9.5, union : vecteur entier et autre déclaration de valeurs sur le même chemin -> erreur", {
    r <- seul_ecart(def_valeur(nouveau), nouveau, fixe(modifyList(ch$valeur, list(positions = NULL, valeurs = c(0.1, 0.2, 0.3))), ch$valeur))
    is.character(r) && grepl("vecteur entier", r, fixed = TRUE, useBytes = TRUE)
  })
  verifier("témoin 9.5, union : deux conversions de type différentes sur le même chemin -> erreur", {
    r <- seul_ecart(def_type(nouveau), nouveau, fixe(ch$type, modifyList(ch$type, list(de = "integer", vers = "double"))))
    is.character(r) && grepl("deux conversions", r, fixed = TRUE, useBytes = TRUE)
  })
  verifier("témoin 9.5, union : ajout ou retrait combiné à une autre nature sur le même chemin -> erreur", {
    a <- seul_ecart(def_ajout(nouveau), nouveau, fixe(ch$ajout, modifyList(ch$valeur, list(chemin = "s/nouveau"))))
    b <- seul_ecart(def_retrait(nouveau), nouveau, fixe(ch$retrait, ch$retrait, modifyList(ch$type, list(chemin = "s/ancien"))))
    is.character(a) && grepl("ajout ou retrait combiné", a, fixed = TRUE, useBytes = TRUE) &&
      is.character(b) && grepl("ajout ou retrait combiné", b, fixed = TRUE, useBytes = TRUE)
  })
  verifier("témoin 9.5, union : deux déclarations identiques (ajout, retrait, type) s'appliquent une fois", {
    isTRUE(seul_ecart(def_retrait(def_ajout(def_type(nouveau))), nouveau, fixe(ch$ajout, ch$retrait, ch$type, ch$ajout, ch$retrait, ch$type)))
  })

  # Forme : champs de l'ajout et du retrait ; empreinte des données.
  for (cas in list(
    list("ajout sans type ni longueur", list(chemin = "s/nouveau", nature = "ajout")),
    list("retrait de type hors du format", modifyList(ch$retrait, list(type = "complexe"))),
    list("retrait de longueur négative", modifyList(ch$retrait, list(longueur = -1))),
    list("empreinte des données en nature « valeur »", list(chemin = CHEMIN_EMPREINTE_DONNEES, nature = "valeur", valeurs = 1)),
    list("empreinte des données avec positions", list(chemin = CHEMIN_EMPREINTE_DONNEES, nature = "valeur de chaîne", valeurs = "a", positions = 1L)),
    list("empreinte des données retirée", list(chemin = CHEMIN_EMPREINTE_DONNEES, nature = "retrait", type = "character", longueur = 1L))))
    verifier(sprintf("témoin 9.5, forme : %s -> relevé par valider_transitions()", cas[[1L]]),
             length(valider_transitions(list(tr("#901", "R1", cas[[2L]])))) > 0L)
  verifier("témoin 9.5, forme : l'empreinte des données en « valeur de chaîne » sans positions est acceptée",
           !length(valider_transitions(list(tr("#901", "R1", list(chemin = CHEMIN_EMPREINTE_DONNEES, nature = "valeur de chaîne", valeurs = "a"))))))

  # Garde 3.2 : l'entrée est inchangée sous la représentation de la référence.
  d <- data.frame(c = c("deces", "en_cours", NA), e = as.Date(c("2020-03-01", "2016-05-20", "2024-02-29")),
                  it = c(1L, 2L, 3L), stringsAsFactors = FALSE)
  rl <- c(cause_sortie = "c", date_entree = "e", id_tete = "it")
  rep_g <- tablexp:::ENTETE_CANONIQUE; emp_g <- tablexp:::empreinte_donnees(d, rl)
  # Empreinte de la référence, calculée ici : texte canonique complet, en-tête
  # remplacé par une chaîne, MD5 du fichier.
  f_t <- tempfile(); tablexp:::texte_canonique(d, rl, f_t)
  texte <- rawToChar(readBin(f_t, "raw", file.info(f_t)$size)); unlink(f_t)
  rep_r <- "tablexp canonique 0"
  stopifnot(startsWith(texte, rep_g))
  writeBin(charToRaw(paste0(rep_r, substring(texte, nchar(rep_g) + 1L))), f_t)
  emp_r <- unname(tools::md5sum(f_t)); unlink(f_t)
  objet_emp <- function(rep, emp) list(types = stats::setNames(c("character", "character"), c(CHEMIN_EMPREINTE_DONNEES, CHEMIN_REPRESENTATION)),
                                       valeurs = stats::setNames(list(emp, rep), c(CHEMIN_EMPREINTE_DONNEES, CHEMIN_REPRESENTATION)))
  g_s <- objet_emp(rep_g, emp_g); ref_s <- objet_emp(rep_r, emp_r)
  ch_emp <- list(chemin = CHEMIN_EMPREINTE_DONNEES, nature = "valeur de chaîne", valeurs = emp_g)
  ch_rep <- list(chemin = CHEMIN_REPRESENTATION, nature = "valeur de chaîne", valeurs = rep_g)
  t_e <- tr("#905", "R1", ch_emp, ch_rep)
  verifier("témoin 9.5, garde 3.2 (a) : entrée inchangée sous la représentation de la référence -> TRUE ; plan complet : seul écart, garde, échec attendu",
           isTRUE(entree_inchangee(ref_s, g_s, d, rl)) && identical(statuts("R1", ref_s, list(t_e), g_s, d, rl), c("OK", "OK", "ATTENDU")))
  verifier("témoin 9.5, garde 3.2 (b) : une valeur de l'entrée altérée (objet construit sur elle) -> échec (raison citant l'empreinte) ; plan complet : garde en échec", {
    d2 <- d; d2$it[2L] <- 9L
    g_s2 <- objet_emp(rep_g, tablexp:::empreinte_donnees(d2, rl))
    t_e2 <- tr("#905", "R1", modifyList(ch_emp, list(valeurs = g_s2$valeurs[[CHEMIN_EMPREINTE_DONNEES]])), ch_rep)
    r <- entree_inchangee(ref_s, g_s2, d2, rl)
    is.character(r) && grepl("l'entrée a changé", r, fixed = TRUE, useBytes = TRUE) &&
      identical(statuts("R1", ref_s, list(t_e2), g_s2, d2, rl), c("OK", "ECHEC", "ATTENDU"))
  })
  verifier("témoin 9.5, garde 3.2 (c) : même représentation des deux côtés -> échec ; plan complet : garde en échec", {
    ref_c <- objet_emp(rep_g, emp_r)
    r <- entree_inchangee(ref_c, g_s, d, rl)
    is.character(r) && grepl("identique des deux côtés", r, fixed = TRUE, useBytes = TRUE) &&
      identical(statuts("R1", ref_c, list(tr("#905", "R1", ch_emp)), g_s, d, rl), c("OK", "ECHEC", "ATTENDU"))
  })
  verifier("témoin 9.5, garde 3.2 (d) : empreinte déclarée sans changement de représentation déclaré -> garde en échec, citant la représentation", {
    # Représentation identique des deux côtés : « seul écart » réussit (seule l'empreinte diffère), la garde échoue.
    ref_d <- objet_emp(rep_g, strrep("0", 32L))
    l <- lignes_de(controler_plan("R1", "R1 : stricte", ref_d, g_s, strict(ref_d, g_s), list(tr("#905", "R1", ch_emp)), d, rl))
    identical(l$statut, c("OK", "ECHEC", "ATTENDU")) && grepl(CHEMIN_REPRESENTATION, l$message[2L], fixed = TRUE, useBytes = TRUE) &&
      grepl("non déclaré", l$message[2L], fixed = TRUE, useBytes = TRUE)
  })
  verifier("témoin 9.5, garde 3.2 (e) : constat de la permutation rejoué sur R6 permuté (déjà construit) : les trois chaînes déclarées -> seul écart réussi, garde en échec", {
    g0 <- aplatis[["R6"]]
    chaines <- c(CHEMIN_EMPREINTE_DONNEES, "etapes/donnees/resultat/lignes_conservees/@empreinte",
                 "etapes/donnees/resultat/observations/@empreinte")
    ch3 <- lapply(chaines, function(c_) list(chemin = c_, nature = "valeur de chaîne", valeurs = g_permute_r6$valeurs[[c_]]))
    l <- lignes_de(controler_plan("R6", "R6 : stricte", g0, g_permute_r6, strict(g0, g_permute_r6), list(tr("#905", "R6", ch3[[1L]], ch3[[2L]], ch3[[3L]])),
                                  jeu_ref$donnees, jeu_ref$roles))
    identical(l$statut[1:2], c("OK", "ECHEC")) &&
      is.character(entree_inchangee(g0, g_permute_r6, jeu_ref$donnees, jeu_ref$roles))
  })
  verifier("témoin 9.5, garde 3.2 (f) : objet construit sur une autre entrée que celle passée (réserve M2) -> échec nommant les deux MD5, dans les deux sens ; plan complet : garde en échec", {
    d2 <- d; d2$it[2L] <- 9L
    g_s2 <- objet_emp(rep_g, tablexp:::empreinte_donnees(d2, rl))
    r1 <- entree_inchangee(ref_s, g_s, d2, rl)   # objet construit sur d, entrée passée d2
    r2 <- entree_inchangee(ref_s, g_s2, d, rl)   # objet construit sur d2, entrée passée d
    motif <- "objet non construit sur l'entrée passée"
    is.character(r1) && is.character(r2) && grepl(motif, r1, fixed = TRUE, useBytes = TRUE) && grepl(motif, r2, fixed = TRUE, useBytes = TRUE) &&
      grepl(emp_g, r1, fixed = TRUE, useBytes = TRUE) && grepl(g_s2$valeurs[[CHEMIN_EMPREINTE_DONNEES]], r1, fixed = TRUE, useBytes = TRUE) &&
      identical(statuts("R1", ref_s, list(t_e), g_s, d2, rl), c("OK", "ECHEC", "ATTENDU"))
  })
  verifier("témoin 9.5, garde 3.2 : le texte canonique de l'entrée est calculé une seule fois pour une même entrée (cache)", {
    entree_inchangee(ref_s, g_s, d, rl)
    o <- CACHE_ENTREE$octets; m <- CACHE_ENTREE$md5
    entree_inchangee(ref_s, g_s, d, rl)
    f <- tempfile(); writeBin(o, f); m_o <- unname(tools::md5sum(f)); unlink(f)
    identical(o, CACHE_ENTREE$octets) && identical(m, CACHE_ENTREE$md5) && identical(CACHE_ENTREE$donnees, d) && identical(m, m_o)
  })

  # Impression de la troisième cause d'une entrée différente.
  verifier("témoin 9.5, impression : représentation différente -> troisième cause nommée avec les deux valeurs ; représentation identique ou empreinte égale -> absente", {
    cause <- function(r) any(grepl("la représentation canonique a changé", imprimer_comparaison(r), fixed = TRUE, useBytes = TRUE))
    r1 <- comparer_references(ref_s, g_s)
    l1 <- imprimer_comparaison(r1)
    r2 <- comparer_references(objet_emp(rep_g, emp_r), g_s)
    r3 <- comparer_references(objet_emp(rep_r, emp_g), objet_emp(rep_g, emp_g))
    identical(r1$entree$representation_reference, rep_r) && identical(r1$entree$representation_obtenue, rep_g) && cause(r1) &&
      any(grepl(sprintf("« %s » (référence) contre « %s » (obtenu)", rep_r, rep_g), l1, fixed = TRUE, useBytes = TRUE)) &&
      !cause(r2) && !cause(r3)
  })

  # Harnais : lignes_de() sans aucune ligne déjà enregistrée.
  verifier("témoin 9.5, lignes_de() : harnais sans ligne enregistrée -> toutes les nouvelles lignes rendues", {
    essai <- function() {
      sauve <- .harnais$lignes; on.exit(.harnais$lignes <- sauve)
      .harnais$lignes <- sauve[0L, ]
      lignes_de(verifier("x", TRUE))
    }
    identical(essai()$statut, "OK") && identical(nrow(lignes_de(NULL)), 0L)
  })

  # Cas de #37 rejoué sur R1 : l'objet recalculé, remis au type double en
  # mémoire comme référence d'avant, ne diffère de l'objet que par le type de
  # ce chemin.
  verifier("témoin 9.5, cas de #37 rejoué sur R1 : objet recalculé remis en double en mémoire, seul écart déclaré, reste admis", {
    c_ <- "etapes/exposition/diagnostics/cellules"
    g <- aplatis[["R1"]]
    if (!identical(unname(g$types[c_]), "integer")) return("cellules de R1 : un chemin integer attendu")
    ref <- g
    ref$types[[c_]] <- "double"; ref$valeurs[[c_]] <- as.double(ref$valeurs[[c_]])
    t <- tr("#901", "R1", list(chemin = c_, nature = "type", de = "double", vers = "integer"))
    !comparer_references(ref, g)$ok && isTRUE(seul_ecart(ref, g, t$changements)) && identical(doubles_sans_tolerance(ref), c_) &&
      !length(restes_hors_transitions(list(R1 = doubles_sans_tolerance(ref)), list(t))$R1)
  })
})

# --- dates : aller-retour des références, années sur quatre chiffres, jeton NaN (#19) ---

local({
  J <- function(j) structure(j, class = "Date")
  v <- J(c(-354650, -719162, 2932896, NA, NaN, 19782, 0))   # 0999-01-01, 0001-01-01, 9999-12-31, NA, NaN
  g <- list(types = c(x = "Date"), valeurs = list(x = v))
  f <- tempfile(fileext = ".tsv"); on.exit(unlink(f))
  ecrire_reference(g, f)
  texte <- rawToChar(readBin(f, "raw", file.info(f)$size))
  verifier("références, Date : 0999-01-01, 0001-01-01, 9999-12-31, NA, NaN écrits en ISO sur quatre chiffres, jetons NA et NaN distincts",
           grepl("\tDate\t7\t0999-01-01\t0001-01-01\t9999-12-31\tNA\tNaN\t2024-02-29\t1970-01-01\n", texte, fixed = TRUE))
  verifier("références, Date : aller-retour lire(ecrire()) identical() sur l'objet relu, NA et NaN distingués",
           identical(lire_reference(f)$valeurs$x, v) && !identical(lire_reference(f)$valeurs$x, J(c(-354650, -719162, 2932896, NA, NA, 19782, 0))))
  refus_lecture <- function(motif_ecrit) {
    f2 <- tempfile(fileext = ".tsv"); on.exit(unlink(f2))
    writeBin(charToRaw(motif_ecrit(texte)), f2)
    tryCatch({ lire_reference(f2); "aucune erreur" }, error = function(e) conditionMessage(e))
  }
  verifier("références, Date : lecture d'une année sans zéros (999-01-01) ou de NaN écrit nan -> erreur « non canonique »",
           grepl("non canonique", refus_lecture(function(t) sub("\t0999-01-01\t", "\t999-01-01\t", t, fixed = TRUE)), fixed = TRUE) &&
             grepl("non canonique", refus_lecture(function(t) sub("\tNaN\t", "\tnan\t", t, fixed = TRUE)), fixed = TRUE))
  verifier("références, Date : une date hors domaine ou non entière est refusée à l'écriture (refus_reference)",
           all(vapply(list(J(-719163), J(2932897), J(100.5)), function(w)
             inherits(tryCatch(ecrire_reference(list(types = c(x = "Date"), valeurs = list(x = w)), tempfile()),
                               refus_reference = function(e) e), "refus_reference"), NA)))
  # Lecteur : même domaine que l'écrivain du moteur (#65).
  verifier("références, Date : lecture de 0000-12-31 (fichier ou valeurs_lues) -> erreur « date_hors_domaine »",
           grepl("date_hors_domaine", refus_lecture(function(t) sub("\t0001-01-01\t", "\t0000-12-31\t", t, fixed = TRUE)), fixed = TRUE) &&
             grepl("date_hors_domaine", tryCatch(valeurs_lues("Date", "0000-12-31", "(f)", "x"), error = function(e) conditionMessage(e)), fixed = TRUE))
  verifier("références, Date : 0001-01-01 et 9999-12-31 relues à l'identique par valeurs_lues (témoins des bornes)",
           identical(valeurs_lues("Date", c("0001-01-01", "9999-12-31"), "(f)", "x"), J(c(-719162, 2932896))))
  verifier("références, Date : bornes JOURS_DATES_REFERENCE du lecteur = dates_hors_domaine() du moteur (bornes dans le domaine, bornes -1 et +1 hors domaine)",
           !any(tablexp:::dates_hors_domaine(JOURS_DATES_REFERENCE)) &&
             all(tablexp:::dates_hors_domaine(JOURS_DATES_REFERENCE + c(-1, 1))))
})

# --- plan canonique : plans de référence déjà canoniques ; transitions d'une même issue (#42) ---

local({
  cn <- function(p) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES, tablexp:::ordres_canoniques())
  # Exceptions : R15 (et les plans qui en reprennent le plan), R23, R24
  # (usage_declare, ci-dessous) et R25 à R27 (ordres, usage_declare). R15 déclare ordres = c(3, 2, 1), non trié exprès
  # (consigne d'actuary, étape (R) de B19), pour épingler la canonisation par
  # tri croissant (TRI_NUMERIQUE ; #144) : canoniser_plan() ne change que ce
  # paramètre, rendu c(1, 2, 3).
  for (id in names(plans_reference())) {
    p <- plans_reference()[[id]]$plan
    if (id %in% c("R15", "R18", "R19", "R20", "R21", "R33", "R35")) {
      # R18 (#430), R19 (#431), R20 (#433) et R21 (#450, plan de R19) reprennent
      # le plan de R15, ordres compris, comme R35 (#644, plan de R18) ; R33
      # (#632, #633) en reprend l'étape coherence_regularite.
      q <- p
      q$etapes$coherence_regularite$ordres <- c(1, 2, 3)
      verifier(sprintf("%s : plan de référence canonique hors ordres déclaré c(3, 2, 1), que canoniser_plan() trie en c(1, 2, 3) (TRI_NUMERIQUE, #144)", id),
               identical(p$etapes$coherence_regularite$ordres, c(3, 2, 1)) && identical(cn(p), q) && identical(cn(q), q))
    } else if (id %in% c("R23", "R24")) {
      # R23 et R24 (#524 ; plan d'actuary-approfondi de l'étape (R) de B58,
      # § 1) déclarent usage_declare dans un ordre non canonique, exprès, pour
      # épingler sa canonisation : canoniser_plan() ne change que ce champ,
      # rendu dans l'ordre canonique (tarification, provisions_comptes_sociaux).
      q <- p
      q$validite_usage$usage_declare <- c("tarification", "provisions_comptes_sociaux")
      verifier(sprintf("%s : plan de référence canonique hors usage_declare déclaré (provisions_comptes_sociaux, tarification), que canoniser_plan() range en (tarification, provisions_comptes_sociaux) (#523, #524)", id),
               identical(p$validite_usage$usage_declare, c("provisions_comptes_sociaux", "tarification")) &&
                 identical(cn(p), q) && identical(cn(q), q))
    } else if (id %in% c("R25", "R26", "R27", "R36")) {
      # R25 à R27 (#530, #529, #485 ; plans définitifs d'actuary-approfondi de
      # l'étape (R) de B59, M941) : R25 et R26 reprennent le plan de R18 et de
      # R21, ordres compris ; R25 et R27 déclarent usage_declare dans un ordre
      # non canonique (celui du plan visé), rangé par canoniser_plan() ; rien
      # d'autre ne change. R36 (#531) reprend les ordres de R35 et l'usage de R25.
      ordres <- id %in% c("R25", "R26", "R36")
      usage <- list(R25 = list(c("tarification", "best_estimate"), c("best_estimate", "tarification")),
                    R27 = list(c("provisions_comptes_sociaux", "tarification", "best_estimate"),
                               c("best_estimate", "tarification", "provisions_comptes_sociaux")),
                    R36 = list(c("tarification", "best_estimate"), c("best_estimate", "tarification")))[[id]]
      q <- p
      if (ordres) q$etapes$coherence_regularite$ordres <- c(1, 2, 3)
      if (!is.null(usage)) q$validite_usage$usage_declare <- usage[[2L]]
      verifier(sprintf("%s : plan de référence canonique hors %s, que canoniser_plan() range (#144, #523, #530)", id,
                       paste(c(if (ordres) "ordres déclaré c(3, 2, 1) (trié en c(1, 2, 3))",
                               if (!is.null(usage)) sprintf("usage_declare déclaré (%s) (rangé en (%s))",
                                                            paste(usage[[1L]], collapse = ", "), paste(usage[[2L]], collapse = ", "))),
                             collapse = " et ")),
               (!ordres || identical(p$etapes$coherence_regularite$ordres, c(3, 2, 1))) &&
                 (is.null(usage) || identical(p$validite_usage$usage_declare, usage[[1L]])) &&
                 identical(cn(p), q) && identical(cn(q), q))
    } else
      verifier(sprintf("%s : plan de référence déjà canonique (canoniser_plan() le rend identical())", id), identical(cn(p), p))
  }
  ch <- list(chemin = "s/n", nature = "ajout", type = "integer", longueur = 1L)
  t <- function(issue, plans) list(issue = issue, plans = plans, changements = list(ch))
  verifier("témoin 9.5, forme : deux transitions d'une même issue à plans disjoints -> liste bien formée",
           !length(valider_transitions(list(t("#901", c("R1", "R3")), t("#901", "R2")))))
  verifier("témoin 9.5, forme : deux transitions d'une même issue partageant un plan -> refus nommé citant le plan commun",
           any(grepl("même(s) plan(s) R3", valider_transitions(list(t("#901", c("R1", "R3")), t("#901", c("R2", "R3")))),
                     fixed = TRUE)))
})


# --- sérialisation (#50 ; ADR 0011, points 6.4 et 12) : plans et fiches de R1 à R36 ---

# Aller-retour texte <-> objet identical() du plan et de la fiche ; rejeu
# construire_table() sur le plan relu de la fiche écrite, identical() hors
# execution à l'objet comparé aux références ci-dessus (même entrée, même
# plan) ; le plan relu passe par valider_plan() (ADR 0011, point 9.2).
fichier_courant("sérialisation (#50) : plans et fiches de R1 à R36, aller-retour identical(), rejeu depuis le texte")
# Plans de référence à table finale que l'étape incertitude admet (#643) : tous,
# hors agrégats (R13, R17) et pondération par les montants (R33).
PLANS_INCERTITUDE <- setdiff(names(Filter(function(p) any(c("lissage", "positionnement") %in% names(p$plan$etapes)), plans_reference())),
                             c("R13", "R17", "R33"))
# Plan muni de l'étape, au rang d'ETAPES (remplacée si le plan la porte) ; graine ajoutée si le plan n'en a pas
# (aucun tirage n'est fait).
avec_incertitude <- function(plan) {
  e <- plan$etapes
  e$incertitude <- list(replications = 400, niveau = 0.95)
  plan$etapes <- e[order(match(names(e), tablexp:::ETAPES$etape))]
  if (is.null(plan$graine)) plan$graine <- 1L
  plan
}
local({
  for (p in plans_reference()) {
    id <- p$identifiant
    entree_p <- entrees_ref[[p$entree]]
    x <- construire_table(entree_p$donnees, entree_p$roles, p$plan, tables_reference = tables_du_plan(p))
    verifier(sprintf("%s : lire_plan(ecrire_plan(plan)) identical() au plan", id),
             identical(lire_plan(ecrire_plan(p$plan)), p$plan))
    f <- lire_fiche(ecrire_fiche(x$fiche))
    verifier(sprintf("%s : lire_fiche(ecrire_fiche(fiche)) identical() à la fiche", id), identical(f, x$fiche))
    # #57 : lignes reçues = lignes conservées + lignes distinctes exclues ;
    # aucune exclusion déclarée dans R1 à R7, et R8 et R10 en déclarent deux dont aucune règle ne
    # touche l'entrée de référence : 0L et aucune ligne écartée. R9 déclare trois
    # exclusions sur une entrée qui porte NOMBRE_PAR_MOTIF_R9 lignes de chacun des
    # motifs correspondants : MOTIFS_DEFAUTS_R9 x NOMBRE_PAR_MOTIF_R9 lignes exclues.
    # R22 (#491, #484) déclare deux exclusions (id_contrat_manquant et
    # entree_manquante, sans sexe_manquant : motif non évalué sous la voie B) sur
    # la même entrée : 2 x NOMBRE_PAR_MOTIF_R9 lignes exclues.
    exclues_attendues <- if (id == "R9") length(MOTIFS_DEFAUTS_R9) * NOMBRE_PAR_MOTIF_R9
                         else if (id == "R22") 2L * NOMBRE_PAR_MOTIF_R9 else 0L
    verifier(sprintf("%s : lignes reçues = lignes conservées + nombre_lignes_exclues (%dL, integer) (#57)", id, exclues_attendues),
             identical(x$fiche$nombre_lignes_exclues, as.integer(exclues_attendues)) &&
               nrow(entree_p$donnees) == nrow(x$etapes$donnees$resultat$lignes_conservees) + x$fiche$nombre_lignes_exclues)
    # R22 : sexe_manquant n'est pas déclaré (voie B, motif non évalué) : les
    # NOMBRE_PAR_MOTIF_R9 lignes sans sexe de l'entrée sont toutes gardées.
    if (id == "R22")
      verifier("R22 : les lignes sans sexe de l'entrée (NOMBRE_PAR_MOTIF_R9) sont toutes gardées (sexe_manquant non évalué sous la voie B)",
               sum(is.na(entree_p$donnees$sexe)) == NOMBRE_PAR_MOTIF_R9 &&
                 sum(is.na(x$etapes$donnees$resultat$lignes_conservees$sexe)) == NOMBRE_PAR_MOTIF_R9)
    y <- construire_table(entree_p$donnees, f$roles, valider_plan(f$plan), f$provenance, tables_reference = tables_du_plan(p))
    verifier(sprintf("%s : rejeu sur le plan relu de la fiche écrite identical() hors execution", id),
             identical(sans_execution(y), sans_execution(x)))
    # #643 (ADR 0028, point 3.2) : chaîne de réplication à poids tous égaux à 1.
    if (id %in% PLANS_INCERTITUDE)
      verifier(sprintf("%s : sous l'étape incertitude, la chaîne à poids tous égaux à 1, partant des étapes donnees et exposition de la construction, rend la table avant marge identical() (#643)", id), {
        en <- tablexp:::controler_entrees(entree_p$donnees, entree_p$roles, avec_incertitude(p$plan), NULL, tables_du_plan(p))
        etat <- c(list(donnees = entree_p$donnees, roles = entree_p$roles, plan = en$plan, entrees = en, ponderation_x = NULL),
                  tablexp:::etat_vide())
        etat$etapes <- x$etapes["donnees"]
        noms <- names(en$plan$etapes)
        for (nom in noms[2:(match("incertitude", noms) - 1L)]) etat <- tablexp:::executer_etape(nom, etat)
        rendue <- tablexp:::chaine_replication(etat)(rep(1L, length(etat$contributions$unites)))
        avant <- if (is.null(x$table$marge)) x$table$valeurs$qx else x$etapes$marge$resultat$valeurs_marge$qx_avant
        identical(etat$etapes$exposition, x$etapes$exposition) && identical(rendue, etat$table_x) && identical(rendue$valeurs$qx, avant)
      })
    if (id != "R1") next
    # Fiche de R1 (ADR 0011, troisième annotation, (d) et (h)) : tout préfixe
    # strict du corps, coupé à une frontière de ligne, est refusé ; les blocs de
    # lecture partitionnent les champs de la fiche.
    l <- strsplit(rawToChar(ecrire_fiche(x$fiche)), "\n", fixed = TRUE)[[1L]]
    entete <- l[seq_len(match(FALSE, startsWith(l[-1L], "#")))]
    corps <- l[-seq_along(entete)]
    acceptes <- Filter(function(m) !inherits(tryCatch(lire_fiche(charToRaw(enc2utf8(paste0(paste(c(entete, corps[seq_len(m)]),
                                                                                                collapse = "\n"), "\n")))),
                                                      refus_tablexp = function(e) e), "refus_tablexp"),
                       0:(length(corps) - 1L))
    verifier(sprintf("R1 : chacun des %d préfixes stricts du corps de la fiche écrite refusé par lire_fiche()", length(corps)),
             if (!length(acceptes)) TRUE else sprintf("préfixe(s) accepté(s) : %s lignes", paste(acceptes, collapse = ", ")))
    b <- unlist(tablexp:::BLOCS_LECTURE_FICHE)
    # hypotheses_recette : champ conditionnel, absent sous la recette des
    # lignes (ADR 0016, point 8.1 ; #169).
    verifier("R1 : BLOCS_LECTURE_FICHE partitionne names(fiche) (aucun champ manquant, en double ni étranger ; seul hypotheses_recette, conditionnel, absent)",
             setequal(setdiff(b, "hypotheses_recette"), names(x$fiche)) && length(b) == length(x$fiche) + 1L &&
               !anyDuplicated(b))
  }
})

bilan()
