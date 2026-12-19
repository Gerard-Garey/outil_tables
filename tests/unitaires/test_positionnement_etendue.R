# -----------------------------------------------------------------------------
#  tests/unitaires/test_positionnement_etendue.R : étape `positionnement`,
#  étendue des âges retenus par segment (resultat$etendue_ages) et
#  avertissement positionnement_ages_sans_cellule_retenue, sous les trois
#  méthodes smr, brass et glm_reference (issue #592 ; spécification
#  d'actuary-approfondi de B66, P6, P7 ; avis de forme (0'') de B66, H1 ;
#  décision M1090 ; docs/feuille-de-route.md, § 1.69)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : forme de etendue_ages, âges retenus,
#    extrapolés et intérieurs d'un jeu construit, âges aux états
#    taux_table_nul et taux_table_egal_un exclus des décomptes sous smr,
#    nombre et texte de l'avertissement (phrase de forme de chaque méthode),
#    statuts ;
#  - valeur mesurée : plans de R28 (brass) et R29 (glm_reference) à plage
#    15-95 (6 et 7 âges extrapolés, mesurés par le prototype de l'avis de
#    forme (0'') de B66 et remesurés à l'écriture de ces tests) ;
#  - identité exacte : invariance sous permutation des lignes ;
#    table_positionnee, x$table et corps de l'export identiques avec et sans
#    le signal (copie de calculer_positionnement() qui le retire, substituée
#    dans l'espace de noms le temps d'une construction).
# -----------------------------------------------------------------------------

tous <- function(...) {
  l <- list(...)
  for (n in names(l)) if (!isTRUE(l[[n]])) return(paste(n, ":", l[[n]]))
  TRUE
}
CODE <- "positionnement_ages_sans_cellule_retenue"
COLONNES <- c("age_min_retenu", "age_max_retenu", "ages_plage", "ages_sans_cellule_retenue", "ages_extrapoles")
METHODES <- c("smr", "brass", "glm_reference")

# --- A. Jeu construit (appel direct) ---------------------------------------------
# Âges 40 à 60, E^c = 2000, D = arrondi de 1,1 E^c q~ ; D = 0 à l'âge 40
# (cellule retenue à D = 0, à l'extrémité de l'étendue) ; âge 50 sans
# exposition (lacune intérieure) dans EXPO_L ; table de référence aux âges 30
# à 70.

AGES <- 40:60
Q_T <- function(a) stats::plogis(-9 + 0.09 * a)
EXPO <- data.frame(age = AGES, exposition_jours = 0, exposition_centrale = 2000,
                   evenements = as.integer(round(1.1 * 2000 * Q_T(AGES))), sorties_concurrentes = 0L)
EXPO$evenements[EXPO$age == 40] <- 0L
EXPO_L <- EXPO[EXPO$age != 50, ]
T_E <- table_reference(data.frame(age = 30:70, sexe = "ensemble", qx = Q_T(30:70)), "E", "importee", "test")
pe <- function(expo, plage, methode, segmentation = character(0)) {
  tablexp:::calculer_positionnement(expo, segmentation, FALSE, "dernier_anniversaire", T_E, "t", methode, plage, 0.95,
                                    "tete")
}
etendue_attendue <- function(r, mi, ma, n, sans, ex) {
  e <- r$resultat$etendue_ages
  tous(dernier = if (identical(utils::tail(names(r$resultat), 1L), "etendue_ages")) TRUE
                 else paste(names(r$resultat), collapse = " "),
       colonnes = if (identical(names(e), COLONNES)) TRUE else paste(names(e), collapse = " "),
       integer = if (all(vapply(e, is.integer, NA))) TRUE else "colonnes non integer",
       valeurs = if (identical(unname(unlist(e[1L, ])), as.integer(c(mi, ma, n, sans, ex)))) TRUE
                 else paste(unlist(e[1L, ]), collapse = " "))
}
avertissement <- function(r) r$avertissements[r$avertissements$code == CODE, , drop = FALSE]

verifier("A couverture complète (plage 40-60, D = 0 à l'âge 40), trois méthodes : etendue_ages en dernier composant, colonnes age_min_retenu, age_max_retenu, ages_plage, ages_sans_cellule_retenue, ages_extrapoles (integer) = (40, 60, 21, 0, 0) ; aucun avertissement positionnement_ages_sans_cellule_retenue (valeur calculée à la main)", {
  for (m in METHODES) {
    r <- pe(EXPO, c(40, 60), m)
    ok <- tous(etendue = etendue_attendue(r, 40, 60, 21, 0, 0),
               avertissement = if (nrow(avertissement(r)) == 0L) TRUE else "avertissement émis")
    if (!isTRUE(ok)) return(paste(m, ":", ok))
  }
  TRUE
})

verifier("A lacune intérieure et extrapolation (plage 38-62, âge 50 sans exposition), trois méthodes : étendue 40 à 60, 25 âges, 5 sans cellule retenue dont 4 extrapolés (38, 39, 61, 62) et 1 intérieur (50) ; avertissement émis une fois, module positionnement, nombre 5, âges cités par nature ; table_positionnee produite aux 25 âges, état produite (valeur calculée à la main)", {
  for (m in METHODES) {
    r <- pe(EXPO_L, c(38, 62), m)
    a <- avertissement(r)
    tp <- r$resultat$table_positionnee
    ok <- tous(etendue = etendue_attendue(r, 40, 60, 25, 5, 4),
               un = if (nrow(a) == 1L && identical(a$etape, "positionnement") && identical(a$nombre, 5L)) TRUE
                    else "avertissement absent, double ou nombre faux",
               extrapoles = if (grepl("4 âge(s) extrapolé(s) : « 38 », « 39 », « 61 », « 62 »", a$message, fixed = TRUE))
                              TRUE else a$message,
               interieur = if (grepl("1 âge(s) intérieur(s) sans cellule retenue : « 50 »", a$message, fixed = TRUE))
                             TRUE else a$message,
               etendue_citee = if (grepl("sans segmentation, âges retenus de 40 à 60", a$message, fixed = TRUE)) TRUE
                               else a$message,
               tp = if (identical(as.integer(tp$age), 38:62) && all(tp$etat == "produite")) TRUE else "table_positionnee")
    if (!isTRUE(ok)) return(paste(m, ":", ok))
  }
  TRUE
})

verifier("A texte de l'avertissement (visé par actuary-approfondi) : méthode nommée sous brass et glm_reference, non sous smr (style des messages smr) ; extrapolation hors de l'étendue, interpolation à l'intérieur ; renvoi à etapes/positionnement/resultat/etendue_ages ; hypothèse de forme ; ni refus, ni retrait (valeur calculée à la main)", {
  msg <- vapply(METHODES, function(m) avertissement(pe(EXPO_L, c(38, 62), m))$message, "")
  communs <- c("âge(s) de la table positionnée, comptés par segment, sans cellule retenue (aucune cellule de l'âge à l'état retenue ; âges aux états taux_table_nul et taux_table_egal_un non comptés, q y valant q~ exactement)",
               "À ces âges, la table positionnée est produite, sans cellule retenue, par la relation ajustée sur les âges retenus (",
               "hors de l'étendue des âges retenus du segment (age_min_retenu à age_max_retenu, etapes/positionnement/resultat/etendue_ages), par extrapolation ; à l'intérieur de cette étendue, par interpolation",
               "Sa valeur n'y vaut que sous cette hypothèse de forme, que ces âges ne permettent pas de vérifier",
               "(état de la table positionnée inchangé ; ni refus, ni retrait de ces âges).")
  # Phrase de forme propre à chaque méthode (Q2 du visa d'actuary-approfondi).
  forme <- c(smr = "(forces proportionnelles à celles de la table de référence, de facteur theta^ constant sur la plage) :",
             brass = "(logit q fonction affine de logit q~, q = expit(alpha^ + beta^ logit q~)) :",
             glm_reference = "(ln mu fonction affine de ln mu~ et de l'âge, ln mu = beta0^ + beta1^ ln mu~ + beta2^ x) :")
  tous(smr = if (startsWith(msg[["smr"]], "Positionnement : 5 âge(s)")) TRUE else msg[["smr"]],
       brass = if (startsWith(msg[["brass"]], "Positionnement (méthode brass) : 5 âge(s)")) TRUE else msg[["brass"]],
       glm = if (startsWith(msg[["glm_reference"]], "Positionnement (méthode glm_reference) : 5 âge(s)")) TRUE
             else msg[["glm_reference"]],
       communs = if (all(vapply(communs, function(t) all(grepl(t, msg, fixed = TRUE)), NA))) TRUE else "texte commun",
       forme = if (all(vapply(METHODES, function(m)
                 grepl(forme[[m]], msg[[m]], fixed = TRUE) && sum(vapply(forme, grepl, NA, msg[[m]], fixed = TRUE)) == 1L,
                 NA))) TRUE else "phrase de forme")
})

# Âges à q~ = 0 sous smr (état taux_table_nul, q = q~ exactement ; Q1 du
# visa d'actuary-approfondi, m1 de l'audit) : jeu EXPO, table à q~ = 0 aux
# âges 38 (hors de l'étendue) et 45 (intérieur, sans exposition), plage
# 38-61 ; âges sans cellule retenue comptés : 39 et 61 (extrapolés) et 50
# (lacune intérieure). Mutation attrapée : exclusion retirée (décompte 5,
# âges 38 et 45 cités).
T_Z <- table_reference(data.frame(age = 30:70, sexe = "ensemble", qx = ifelse(30:70 %in% c(38, 45), 0, Q_T(30:70))),
                       "Z", "importee", "test")
verifier("A smr, âges à q~ = 0 (état taux_table_nul) hors de l'étendue (38) et intérieur (45) : absents des décomptes et des listes de l'avertissement ; étendue inchangée (40 à 60) ; décompte 3 : âges 39 et 61 extrapolés, âge 50 intérieur (valeur calculée à la main)", {
  e <- EXPO_L[EXPO_L$age != 45, ]
  r <- tablexp:::calculer_positionnement(e, character(0), FALSE, "dernier_anniversaire", T_Z, "t", "smr", c(38, 61), 0.95,
                                         "tete")
  a <- avertissement(r)
  tp <- r$resultat$table_positionnee
  tous(etats = if (identical(tp$etat[tp$age %in% c(38, 45)], c("taux_table_nul", "taux_table_nul"))) TRUE else "états",
       etendue = etendue_attendue(r, 40, 60, 24, 3, 2),
       nombre = if (nrow(a) == 1L && identical(a$nombre, 3L)) TRUE else "nombre",
       listes = if (grepl("2 âge(s) extrapolé(s) : « 39 », « 61 », 1 âge(s) intérieur(s) sans cellule retenue : « 50 »", a$message,
                          fixed = TRUE) && !grepl("« 38 »", a$message, fixed = TRUE) &&
                    !grepl("« 45 »", a$message, fixed = TRUE)) TRUE else a$message)
})

verifier("A segments : clés de segmentation en tête de etendue_ages, une ligne par segment dans l'ordre des segments ; segment H sans lacune, segment F avec lacune à l'âge 50 -> F (40, 60, 21, 1, 0), H (40, 60, 21, 0, 0) ; avertissement : nombre 1, segment F seul cité (valeur calculée à la main)", {
  e <- rbind(transform(EXPO_L, sexe = "F"), transform(EXPO, sexe = "H"))
  for (m in METHODES) {
    r <- pe(e, c(40, 60), m, "sexe")
    et <- r$resultat$etendue_ages
    a <- avertissement(r)
    ok <- tous(colonnes = if (identical(names(et), c("sexe", COLONNES)) && identical(et$sexe, c("F", "H"))) TRUE
                          else paste(names(et), collapse = " "),
               valeurs = if (identical(et$ages_sans_cellule_retenue, c(1L, 0L)) && identical(et$ages_extrapoles, c(0L, 0L)) &&
                             identical(et$age_min_retenu, c(40L, 40L)) && identical(et$ages_plage, c(21L, 21L))) TRUE
                         else "valeurs",
               nombre = if (identical(a$nombre, 1L)) TRUE else "nombre",
               cite = if (grepl("sexe = « F », âges retenus de 40 à 60", a$message, fixed = TRUE) &&
                          !grepl("« H »", a$message, fixed = TRUE)) TRUE else a$message)
    if (!isTRUE(ok)) return(paste(m, ":", ok))
  }
  TRUE
})

# Permutations à l'intérieur de chaque segment : sous un appel direct,
# l'ordre des segments suit celui de leur première ligne dans l'exposition
# (comportement antérieur à #592, mesuré ; construire_table() passe une
# exposition déjà ordonnée).
verifier("A invariance sous permutation des lignes de l'exposition à l'intérieur de chaque segment (trois permutations déterministes, deux segments, lacune) : etendue_ages, avertissements et table_positionnee identical() à ceux de l'ordre naturel, trois méthodes (identité exacte)", {
  e <- rbind(transform(EXPO_L, sexe = "F"), transform(EXPO, sexe = "H"))
  iF <- which(e$sexe == "F")
  iH <- which(e$sexe == "H")
  permuter <- function(p) c(iF[p(length(iF))], iH[p(length(iH))])
  ordres <- lapply(list(function(n) rev(seq_len(n)), function(n) order((7 * seq_len(n)) %% n),
                        function(n) order((11 * seq_len(n) + 3) %% n)), permuter)
  for (m in METHODES) {
    r0 <- pe(e, c(38, 62), m, "sexe")
    for (o in ordres) {
      r <- pe(e[o, ], c(38, 62), m, "sexe")
      if (!identical(r$resultat$etendue_ages, r0$resultat$etendue_ages)) return(paste(m, ": etendue_ages"))
      if (!identical(r$avertissements, r0$avertissements)) return(paste(m, ": avertissements"))
      if (!identical(r$resultat$table_positionnee, r0$resultat$table_positionnee)) return(paste(m, ": table_positionnee"))
    }
  }
  TRUE
})

verifier("A statuts : cinq lignes « descriptif » de etendue_ages en fin de chacun des trois jeux de statuts (tete) ; clause d'extrapolation à la fin du statut de table_positionnee/qx des trois méthodes (valeur calculée à la main)", {
  jeux <- list(smr = tablexp:::STATUTS_POSITIONNEMENT_PAR_ETAT_DE, brass = tablexp:::STATUTS_POSITIONNEMENT_BRASS_PAR_ETAT_DE,
               glm_reference = tablexp:::STATUTS_POSITIONNEMENT_GLM_REFERENCE_PAR_ETAT_DE)
  clause <- paste("; aux âges hors de l'étendue des âges retenus (etendue_ages), sauf aux états taux_table_nul et",
                  "taux_table_egal_un (q = q~ exactement), extrapolation de la relation ajustée : le statut ne vaut que",
                  "sous l'hypothèse de forme de la méthode (avertissement positionnement_ages_sans_cellule_retenue), non",
                  "vérifiable sur ces âges")
  for (m in names(jeux)) {
    s <- tablexp:::selon_etat_de(jeux[[m]], "tete")
    n <- nrow(s)
    fin <- s[(n - 4L):n, ]
    qx <- s$statut[s$table == "table_positionnee" & s$grandeur == "qx"]
    ok <- tous(lignes = if (all(fin$table == "etendue_ages") && identical(fin$grandeur, COLONNES) &&
                            all(startsWith(fin$statut, "descriptif : ")) && sum(s$table == "etendue_ages") == 5L) TRUE
                        else "lignes etendue_ages",
               clause = if (length(qx) == 1L && endsWith(qx, clause)) TRUE else "clause du statut de qx")
    if (!isTRUE(ok)) return(paste(m, ":", ok))
  }
  TRUE
})

# --- B. Plans de R28 et R29 à plage 15-95 (construction complète) -----------------
# Étapes donnees, exposition, brut et positionnement des plans de référence
# R28 (brass) et R29 (glm_reference), plage du positionnement portée à 15-95
# (étape validation retirée : sa plage doit égaler celle du positionnement ;
# graine retirée : aucune étape ne tire d'aléa). Sous smr : plan de R28,
# méthode smr (la table de R28 couvre 15-95).

REF <- new.env()
for (e_ in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8", keep.source = FALSE))
  eval(e_, REF)
rm(e_)
PLANS <- REF$plans_reference()[c("R28", "R29")]
ENTREES <- REF$entrees_des_plans(PLANS)
plan_15_95 <- function(id, methode = NULL) {
  plan <- PLANS[[id]]$plan
  plan$etapes <- plan$etapes[intersect(names(plan$etapes), c("donnees", "exposition", "brut", "positionnement"))]
  plan$etapes$positionnement$plage_ages <- c(15, 95)
  if (!is.null(methode)) plan$etapes$positionnement$methode <- methode
  plan$graine <- NULL
  plan
}
construire <- function(id, plan) {
  e <- ENTREES[[PLANS[[id]]$entree]]
  suppressWarnings(construire_table(e$donnees, e$roles, plan, tables_reference = REF$tables_du_plan(PLANS[[id]])))
}
X <- list(R28 = construire("R28", plan_15_95("R28")), R29 = construire("R29", plan_15_95("R29")),
          smr = construire("R28", plan_15_95("R28", "smr")))

verifier("B plans de R28 (brass), R29 (glm_reference) et R28 sous smr, plage 15-95 : etendue_ages F (20, 94, 81, 6, 6), H (20, 93, 81, 7, 7) ; avertissement positionnement_ages_sans_cellule_retenue de nombre 13, âges extrapolés 15 à 19 et 95 (F), 15 à 19, 94 et 95 (H), aucun intérieur ; x$table aux âges 15 à 95, état estimee (valeur mesurée)", {
  for (k in names(X)) {
    x <- X[[k]]
    et <- x$etapes$positionnement$resultat$etendue_ages
    a <- x$avertissements[x$avertissements$code == CODE, , drop = FALSE]
    v <- x$table$valeurs
    ok <- tous(etendue = if (identical(et$sexe, c("F", "H")) && identical(et$age_min_retenu, c(20L, 20L)) &&
                             identical(et$age_max_retenu, c(94L, 93L)) && identical(et$ages_plage, c(81L, 81L)) &&
                             identical(et$ages_sans_cellule_retenue, c(6L, 7L)) && identical(et$ages_extrapoles, c(6L, 7L)))
                           TRUE else paste(unlist(et), collapse = " "),
               nombre = if (nrow(a) == 1L && identical(a$nombre, 13L)) TRUE else "avertissement",
               F_ = if (grepl("6 âge(s) extrapolé(s) : « 15 », « 16 », « 17 », « 18 », « 19 », « 95 », 0 âge(s) intérieur(s) sans cellule retenue : aucun",
                              a$message, fixed = TRUE)) TRUE else a$message,
               H_ = if (grepl("7 âge(s) extrapolé(s) : « 15 », « 16 », « 17 », « 18 », « 19 », « 94 », « 95 », 0 âge(s) intérieur(s) sans cellule retenue : aucun",
                              a$message, fixed = TRUE)) TRUE else a$message,
               table = if (isTRUE(all.equal(range(v$age), c(15, 95))) && all(v$etat == "estimee")) TRUE
                       else paste(range(v$age), paste(unique(v$etat), collapse = ","), collapse = " "))
    if (!isTRUE(ok)) return(paste(k, ":", ok))
  }
  TRUE
})

verifier("B fiche : l'avertissement positionnement_ages_sans_cellule_retenue figure dans x$avertissements, que la fiche et l'en-tête de l'export reprennent (ligne de l'export qui le cite) ; aucune autre ligne d'en-tête n'en dépend (valeur mesurée)", {
  for (k in names(X)) {
    o <- strsplit(rawToChar(ecrire_table_finale(X[[k]])), "\r?\n")[[1L]]
    if (!any(grepl(CODE, o[startsWith(o, "#")], fixed = TRUE))) return(paste(k, ": en-tête sans l'avertissement"))
  }
  TRUE
})

# Copie de calculer_positionnement() qui retire le signal (composant
# etendue_ages et avertissement), substituée dans l'espace de noms le temps
# d'une construction.
F0 <- tablexp:::calculer_positionnement
sans_signal <- function(id, plan) {
  f0 <- F0
  ns <- asNamespace("tablexp")
  f <- function(...) {
    r <- f0(...)
    r$resultat$etendue_ages <- NULL
    r$avertissements <- r$avertissements[r$avertissements$code != CODE, , drop = FALSE]
    r
  }
  utils::assignInNamespace("calculer_positionnement", f, ns)
  on.exit(utils::assignInNamespace("calculer_positionnement", f0, ns))
  construire(id, plan)
}
corps <- function(x) {
  o <- strsplit(rawToChar(ecrire_table_finale(x)), "\n", fixed = TRUE)[[1L]]
  o[!startsWith(o, "#")]
}

verifier("B table_positionnee, x$table et corps de l'export identical() avec et sans le signal (même plan : R28 brass, R29 glm_reference, R28 smr, plage 15-95), seul l'avertissement distingue les deux constructions dans x$avertissements (identité exacte)", {
  plans <- list(R28 = list("R28", plan_15_95("R28")), R29 = list("R29", plan_15_95("R29")),
                smr = list("R28", plan_15_95("R28", "smr")))
  for (k in names(plans)) {
    x <- X[[k]]
    s <- sans_signal(plans[[k]][[1L]], plans[[k]][[2L]])
    ok <- tous(tp = if (identical(x$etapes$positionnement$resultat$table_positionnee,
                                  s$etapes$positionnement$resultat$table_positionnee)) TRUE else "table_positionnee",
               table = if (identical(x$table, s$table)) TRUE else "x$table",
               corps = if (identical(corps(x), corps(s))) TRUE else "corps de l'export",
               avert = if (identical(x$avertissements$code[x$avertissements$code != CODE], s$avertissements$code) &&
                           !(CODE %in% s$avertissements$code)) TRUE else "avertissements")
    if (!isTRUE(ok)) return(paste(k, ":", ok))
  }
  if (!identical(F0, get("calculer_positionnement", asNamespace("tablexp"))))
    return("espace de noms non restauré")
  TRUE
})
