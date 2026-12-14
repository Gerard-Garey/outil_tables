# -----------------------------------------------------------------------------
#  tests/unitaires/test_effet_structure.R : effet de structure A^U / A^S de
#  la table unique (issue #485 ; ADR 0024, points 7, 9, 11, 12.2, 13, 15 et
#  16, annotation du 12/12/2026 ; M918, M923 E (a), M924, M928 ;
#  spécification d'actuary-approfondi, commentaire 7625843914 de #485 ;
#  spécification de #450, commentaire 7405257799, § 7.2 ; lecture de
#  regulatory-approfondi, commentaire 7625844362) : gouvernant requis
#  effet_structure de l'étape table_unique (« aucune » explicite), contrôle
#  croisé avec la voie, structure par sexe déclarée (paramètres
#  conditionnels), refus nommés, quatre éléments du résultat
#  (effet_structure_attendus, effet_structure_attendus_ages,
#  effet_structure_valeur, effet_structure_valeur_ages), clés naturelles,
#  statuts, mentions du rapport figé, rejeu.
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : motifs et modules des refus, ordre des
#    colonnes, états, âges exclus, textes des mentions ;
#  - identité exacte (identical()) : éléments indépendants de la structure
#    déclarée, x$table, étapes avec et sans marge, rejeu, aller-retour du plan ;
#  - recoupement par calcul direct (arithmétique différente de celle du
#    moteur) : attendus par sommes sur les lignes de la table d'exposition,
#    facteurs de rente par cumprod(1 - q), rapports et rapport des sommes, à
#    1e-12 en relatif ;
#  - identité exacte en algèbre, approximation numérique en double : R_x = 1
#    et G = 1 quand s_x = pi_x sous combinaison_lx (tolérance déclarée, écart
#    mesuré cité) ;
#  - valeurs du corps de #485 et de la spécification, remesurées (TGH05 et
#    TGF05, génération 1960 ; R21 dans tests/test_reproductibilite.R) et
#    comparées à l'arrondi publié.
#  Jeux : ceux de tests/unitaires/test_table_unique.R (agrégats écrits à la
#  main, loi de Gompertz-Makeham, table de référence écrite à la main),
#  recopiés ici, et tables embarquées TGH05 et TGF05 ; aucune étape
#  aléatoire. Témoins de mutation : chaque test nomme la mutation qui le fait
#  échouer.
# -----------------------------------------------------------------------------

D_ <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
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
sans <- function(l, n) l[setdiff(names(l), n)]
html <- function(x) { h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"; h }
compter <- function(motif, texte) lengths(regmatches(texte, gregexpr(motif, texte, fixed = TRUE)))
ecart_rel <- function(a, b) max(abs(a / b - 1))

# --- jeux (ceux de test_table_unique.R) ----------------------------------------

AGES <- 40:95
mu_vrai <- function(x, f) f * (2e-4 + 2.5e-5 * 1.1^x)
EC <- round(2000 * exp(-0.03 * (AGES - 40)), 3)
jeu <- function(segments = NULL) {
  j <- data.frame(sexe = rep(c("H", "F"), each = length(AGES)), age = as.double(c(AGES, AGES)),
                  exposition_centrale = c(EC, EC * 1.1), stringsAsFactors = FALSE)
  j$evenements <- round(j$exposition_centrale * mu_vrai(j$age, ifelse(j$sexe == "H", 1, 0.6)))
  j$exposition_initiale <- j$exposition_centrale + j$evenements / 2
  if (is.null(segments)) return(j)
  do.call(rbind, lapply(names(segments), function(s) {
    k <- j; k$segment <- s
    k$exposition_centrale <- k$exposition_centrale * segments[[s]]
    k$evenements <- round(k$evenements * segments[[s]])
    k$exposition_initiale <- k$exposition_centrale + k$evenements / 2
    k
  }))
}
JEU <- jeu()
JEU_S <- jeu(c(a = 1, b = 0.5))
ROLES <- c(sexe = "sexe", age = "age", evenements = "evenements", exposition_initiale = "exposition_initiale",
           exposition_centrale = "exposition_centrale")
ROLES_S <- c(ROLES, segment = "segment")
q_ref <- function(f) -expm1(-mu_vrai(0:120, f))
T_HF <- table_reference(data.frame(age = rep(0:120, 2L), sexe = rep(c("H", "F"), each = 121L),
                                   qx = c(q_ref(1.2), q_ref(0.7)), stringsAsFactors = FALSE),
                        "Gompertz-Makeham écrite à la main", "importee",
                        "valeurs écrites dans tests/unitaires/test_effet_structure.R")
T_E <- table_reference(data.frame(age = 0:120, sexe = "ensemble", qx = q_ref(0.9), stringsAsFactors = FALSE),
                       "Gompertz-Makeham écrite à la main, sans distinction de sexe", "importee",
                       "valeurs écrites dans tests/unitaires/test_effet_structure.R")
POS <- list(methode = "smr", table_reference = "tv", plage_ages = c(40, 90), niveau = 0.95)
FERM <- list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = c("H", "F"), cle_segment = character(0),
             age_raccordement = c(86, 88), age_fin_table = c(110, 115),
             provenance_age_fin_table = c("choix de l'entreprise", "valeur de place, jeu écrit à la main"),
             age_min_ajustement = c(80, 82), age_max_ajustement = c(90, 90),
             ages_sensibilite = c(60, 85), taux_techniques = c(0, 0.02), convention_paiement = "a_echoir",
             variantes_age_fin_table = numeric(0), variante_methode = "aucune")
# Table unique (voie A, combinaison en l_x, w = 0,6, x0 = 40), sans structure
# déclarée ; TUQ : combinaison en q_x ; TUB : population regroupée.
TU <- list(voie = "combinaison_lx", cle_segment = character(0), poids_hommes = 0.6,
           provenance_poids_hommes = "choix de l'entreprise", age_depart = 40, effectif_depart = 1e5, arrondi = "aucun",
           effet_structure = "aucune")
TUQ <- list(voie = "combinaison_qx", cle_segment = character(0), poids_hommes = 0.6,
            provenance_poids_hommes = "choix de l'entreprise", effet_structure = "aucune")
TUB <- list(voie = "population_regroupee", niveau = 0.95, effet_structure = "aucune")
# Structure par sexe déclarée (âges 60 à 85 au pas de 5 ; effectifs de R26,
# ADR 0024, point 13.3, valeurs illustratives), taux 0 et 2 %, à échoir.
STRUCT <- list(structure_cle_segment = character(0), structure_age = c(60, 65, 70, 75, 80, 85),
               structure_effectif_hommes = c(600, 550, 500, 420, 330, 230),
               structure_effectif_femmes = c(400, 420, 450, 460, 450, 400),
               structure_provenance = "structure illustrative écrite à la main", structure_taux = c(0, 0.02),
               structure_convention_paiement = "a_echoir")
avec_structure <- function(tu = TU, ...)
  modifier(c(sans(tu, "effet_structure"), list(effet_structure = "structure_declaree"), STRUCT), ...)
plan_u <- function(table_unique = TU, fermeture = FERM, segmentation = "sexe", marge = NULL) {
  e <- list(donnees = list(exclusions = character(0)),
            exposition = list(convention = "dernier_anniversaire", par_annee = FALSE), positionnement = POS)
  if (!is.null(fermeture)) e$fermeture <- fermeture
  if (!is.null(table_unique)) e$table_unique <- table_unique
  if (!is.null(marge)) e$marge <- marge
  list(transition = list(depart = "vivant", arrivee = "deces"),
       periode = list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), delai_declaration = 0,
       segmentation = segmentation,
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                             usage_declare = character(0)),
       etapes = e)
}
construire <- function(p, donnees = JEU, roles = ROLES, tables = list(tv = T_HF))
  construire_table(donnees, roles, p, tables_reference = tables)
rv <- function(...) refus_de(valider_plan(plan_u(...)))
rc <- function(p, donnees = JEU, roles = ROLES) refus_de(construire(p, donnees, roles))
plan_b <- function(table_unique = TUB) plan_u(table_unique = table_unique, fermeture = NULL, segmentation = character(0))
# Segments a et b (table non fermée : désignateurs de la fermeture non
# déclarés) ; une table unique par segment.
TU_S <- modifier(TU, cle_segment = c("a", "b"), poids_hommes = c(0.6, 0.5),
                 provenance_poids_hommes = c("choix de l'entreprise", "choix de l'entreprise"), age_depart = c(40, 40))
STRUCT_S <- list(structure_cle_segment = c("a", "a", "b", "b"), structure_age = c(60, 65, 60, 65),
                 structure_effectif_hommes = c(600, 550, 300, 280), structure_effectif_femmes = c(400, 420, 200, 210))

X <- construire(plan_u())
XS <- construire(plan_u(avec_structure()))
XS_E <- construire(plan_u(avec_structure(structure_convention_paiement = "echu")))
XNF <- construire(plan_u(fermeture = NULL))
XSEG <- construire(plan_u(do.call(avec_structure, c(list(tu = TU_S), STRUCT_S)), fermeture = NULL,
                          segmentation = c("sexe", "segment")), JEU_S, ROLES_S)
R <- X$etapes$table_unique$resultat
RS <- XS$etapes$table_unique$resultat

# Facteur de rente viagère par cumprod(1 - q) (arithmétique différente de
# celle de facteur_rente(), exp(-somme des -log1p(-q))) : q aux âges a0 ..
# a0 + n - 1 ; somme jusqu'au dernier âge à valeur a0 + n, terme compris
# (convention R1 ; nul sous q = 1).
facteur_direct <- function(q, a0, x, i, paiement) {
  p <- c(1, cumprod(1 - q[(x - a0 + 1L):length(q)]))
  v <- (1 + i)^-(seq_along(p) - 1L)
  if (paiement == "a_echoir") sum(v * p) else sum((v * p)[-1L])
}

# --- A. plan : gouvernant requis, refus nommés (ADR 0024, points 7.2, 11, 12.2) ---

verifier("ES1 (valeur calculée à la main) gouvernant effet_structure absent : refus parametre_manquant (module construire_table), message nommant l'étape table_unique et le paramètre, sous la combinaison et sous la population regroupée (M923, E (a) ; M928) [mutation : défaut implicite « aucune »]", {
  tous(list(
    a = controle(rv(sans(TU, "effet_structure")), "parametre_manquant", "construire_table",
                 c("table_unique", "effet_structure")),
    b = controle(refus_de(valider_plan(plan_b(sans(TUB, "effet_structure")))), "parametre_manquant",
                 "construire_table", c("table_unique", "effet_structure"))))
})
verifier("ES2 (valeur calculée à la main) effet_structure hors domaine (valeur inconnue, deux valeurs, NA, attribut, type autre) : refus effet_structure_invalide (module fermeture), message citant aucune et structure_declaree [mutation : contrôle du gouvernant retiré]", {
  k <- function(v) controle(rv(modifier(TU, effet_structure = v)), "effet_structure_invalide", "fermeture",
                            c("aucune", "structure_declaree"))
  tous(list(inconnue = k("partielle"), deux = k(c("aucune", "aucune")), na = k(NA_character_),
            attribut = k(c(x = "aucune")), type = k(TRUE)))
})
verifier("ES3 (valeur calculée à la main) structure_declaree sous la population regroupée : refus effet_structure_hors_combinaison (module fermeture), levé avant le contrôle de présence (paramètres de la structure absents : pas de parametre_manquant ; présents : pas de parametre_inattendu) ; « aucune » admise (ADR 0024, point 7.2 et annotation du 12/12/2026) [mutation : contrôle croisé après la présence]", {
  hc <- function(tu) controle(refus_de(valider_plan(plan_b(tu))), "effet_structure_hors_combinaison", "fermeture",
                              c("population_regroupee", "structure_declaree", "aucune"))
  tous(list(seul = hc(modifier(TUB, effet_structure = "structure_declaree")),
            complet = hc(c(modifier(TUB, effet_structure = "structure_declaree"), STRUCT)),
            aucune = is.null(refus_de(valider_plan(plan_b())))))
})
verifier("ES4 (valeur calculée à la main) paramètres conditionnels : structure_age absent sous structure_declaree -> parametre_manquant ; structure_taux présent sous « aucune » -> parametre_inattendu (module construire_table) [mutation : selon effet_structure retiré du catalogue]", {
  tous(list(
    manquant = controle(rv(sans(avec_structure(), "structure_age")), "parametre_manquant", "construire_table",
                        c("table_unique", "structure_age", "effet_structure")),
    inattendu = controle(rv(modifier(TU, structure_taux = 0.02)), "parametre_inattendu", "construire_table",
                         c("table_unique", "structure_taux", "aucune"))))
})
verifier("ES5 (valeur calculée à la main) structure_declaree_invalide, un témoin par cause (ADR 0024, point 11 ; reprise de #485, audit C3) : désignateur non vide sans segment ; longueurs inégales ; âge non entier, integer ou négatif ; effectif négatif, NA, infini ou integer ; somme N^H + N^F non finie (1e308 + 1e308) ; effectifs H et F nuls à une même ligne ; provenance vide, blanche ou NA ; taux non croissants, négatifs ou vides ; convention hors domaine [mutation : un contrôle retiré]", {
  k <- function(..., fragment = NULL) controle(rv(avec_structure(...)), "structure_declaree_invalide", "fermeture",
                                               fragment)
  tous(list(
    designateur = k(structure_cle_segment = rep("a", 6L), fragment = "structure_cle_segment"),
    longueurs = k(structure_effectif_femmes = c(400, 420), fragment = "structure_effectif_femmes"),
    age_frac = k(structure_age = c(60.5, 65, 70, 75, 80, 85), fragment = "structure_age"),
    age_entier = k(structure_age = c(60L, 65L, 70L, 75L, 80L, 85L), fragment = "structure_age"),
    age_negatif = k(structure_age = c(-1, 65, 70, 75, 80, 85)),
    eff_negatif = k(structure_effectif_hommes = c(-1, 550, 500, 420, 330, 230), fragment = "structure_effectif_hommes"),
    eff_na = k(structure_effectif_femmes = c(NA, 420, 450, 460, 450, 400)),
    eff_inf = k(structure_effectif_hommes = c(Inf, 550, 500, 420, 330, 230)),
    eff_integer = k(structure_effectif_hommes = c(600L, 550L, 500L, 420L, 330L, 230L)),
    somme_infinie = k(structure_effectif_hommes = rep(1e308, 6L), structure_effectif_femmes = rep(1e308, 6L),
                      fragment = "N^H + N^F"),
    nuls = k(structure_effectif_hommes = c(0, 550, 500, 420, 330, 230),
             structure_effectif_femmes = c(0, 420, 450, 460, 450, 400), fragment = "nuls"),
    provenance_vide = k(structure_provenance = ""), provenance_blanche = k(structure_provenance = " \t"),
    provenance_na = k(structure_provenance = NA_character_),
    taux_ordre = k(structure_taux = c(0.02, 0)), taux_negatif = k(structure_taux = -0.01),
    taux_vides = k(structure_taux = numeric(0)),
    convention = k(structure_convention_paiement = "mensuel", fragment = "a_echoir")))
})
verifier("ES6 (valeur calculée à la main) structure_convention_paiement = « continu » : refus effet_structure_convention_continue (module fermeture), message nommant continu et les deux conventions admises (M924 ; ADR 0024, point 7.2) [mutation : continu admis comme pour la marge]", {
  tous(list(continu = controle(rv(avec_structure(structure_convention_paiement = "continu")),
                               "effet_structure_convention_continue", "fermeture", c("continu", "a_echoir", "echu")),
            liste = identical(tablexp:::CONVENTIONS_PAIEMENT_EFFET_STRUCTURE, c("a_echoir", "echu"))))
})
verifier("ES7 (valeur calculée à la main) clé naturelle de la structure déclarée (CLE_STRUCTURE_DECLAREE, ADR 0024, point 9.1) : sans segment, un âge déclaré deux fois -> structure_declaree_invalide ; avec segments, deux lignes de même (segment, âge) -> refus, deux lignes de même âge sur deux segments (collision sur la clé amputée du segment) -> admises [mutation : unicité testée sur l'âge seul]", {
  ps <- function(...) plan_u(do.call(avec_structure, c(list(tu = TU_S), modifier(STRUCT_S, ...))), fermeture = NULL,
                             segmentation = c("sexe", "segment"))
  tous(list(
    cle = identical(tablexp:::CLE_STRUCTURE_DECLAREE, c("structure_cle_segment", "structure_age")),
    sans_segment = controle(rv(avec_structure(structure_age = c(60, 65, 70, 75, 80, 60))), "structure_declaree_invalide",
                            "fermeture", "position(s) 6"),
    doublon = controle(refus_de(valider_plan(ps(structure_age = c(60, 60, 60, 65)))), "structure_declaree_invalide",
                       "fermeture", "position(s) 2"),
    collision = is.null(refus_de(valider_plan(ps()))) && anyDuplicated(STRUCT_S$structure_age) > 0L))
})
verifier("ES8 (valeur calculée à la main) structure_declaree_discordante (exécution, module fermeture) : âge absent de la table unique (39) ou de la table finale des hommes (112 > ω_H = 110) ; segment déclaré absent des tables uniques ; table unique sans ligne déclarée [mutation : âge lu hors table par facteur_rente()]", {
  pseg <- function(...) plan_u(do.call(avec_structure, c(list(tu = TU_S), modifier(STRUCT_S, ...))), fermeture = NULL,
                               segmentation = c("sexe", "segment"))
  tous(list(
    avant = controle(rc(plan_u(avec_structure(structure_age = c(39, 65, 70, 75, 80, 85)))),
                     "structure_declaree_discordante", "fermeture", c("39", "40 ")),
    homme = controle(rc(plan_u(avec_structure(structure_age = c(60, 65, 70, 75, 80, 112)))),
                     "structure_declaree_discordante", "fermeture", c("112", "110")),
    segment = controle(rc(pseg(structure_cle_segment = c("a", "a", "b", "c")), JEU_S, ROLES_S),
                       "structure_declaree_discordante", "fermeture", "segment = « c »"),
    sans_ligne = controle(rc(pseg(structure_cle_segment = c("a", "a", "a", "a"), structure_age = c(60, 65, 70, 75)),
                             JEU_S, ROLES_S),
                          "structure_declaree_discordante", "fermeture", "segment = « b »")))
})

# --- B. effet de structure sur le portefeuille observé (point 7.1 (i)) ----------

# Recoupement direct : sur les lignes de la table d'exposition, m = -log(1 -
# q) lu par âge dans la table unique et dans la table finale du sexe.
attendus_direct <- function(x) {
  ex <- x$etapes$exposition$resultat$exposition
  u <- x$table$valeurs; ps <- x$etapes$table_unique$resultat$tables_par_sexe
  m <- function(age_t, q_t, a) -log(1 - q_t[match(a, age_t)])
  mu <- m(u$age, u$qx, ex$age)
  ms <- ifelse(ex$sexe == "H", m(ps$age[ps$sexe == "H"], ps$qx[ps$sexe == "H"], ex$age),
               m(ps$age[ps$sexe == "F"], ps$qx[ps$sexe == "F"], ex$age))
  ok <- is.finite(mu) & is.finite(ex$age %in% u$age) & !is.na(ms) & is.finite(ms) &
    ex$age %in% ps$age[ps$sexe == "H"] & ex$age %in% ps$age[ps$sexe == "F"]
  ages <- sort(unique(ex$age))
  list(au = vapply(ages, function(a) sum((ex$exposition_centrale * mu)[ex$age == a]), 0),
       as = vapply(ages, function(a) sum((ex$exposition_centrale * ms)[ex$age == a]), 0),
       d = vapply(ages, function(a) sum(ex$evenements[ex$age == a]), 0), ages = ages, ok = ok, ex = ex)
}
verifier("ES9 (recoupement par calcul direct, 1e-12 en relatif) effet_structure_attendus sous une fermeture : par âge de la table d'exposition (40 à 95), D_x, A^U_x = somme E^c m^U, A^S_x = somme E^c m^s, rapport ; global sur tous les âges (aucun exclu), état produite ; colonnes dans l'ordre écrit à la main (clés de x$table, puis grandeurs) [mutation : intensité du sexe prise sur la table unique]", {
  d <- attendus_direct(X)
  g <- R$effet_structure_attendus; a <- R$effet_structure_attendus_ages
  tous(list(
    colonnes = identical(names(g), c("transition", "evenements", "ages_exclus", "evenements_ages_exclus",
                                     "attendus_unique", "attendus_par_sexe", "rapport_attendus", "etat")) &&
      identical(names(a), c("transition", "age", "evenements", "attendus_unique", "attendus_par_sexe",
                            "rapport_attendus", "etat")),
    ages = identical(a$age, 40:95) && identical(a$etat, rep("produite", 56L)),
    d = identical(a$evenements, as.integer(d$d)) && identical(g$evenements, as.integer(sum(d$d))),
    au = ecart_rel(a$attendus_unique, d$au) < 1e-12 && ecart_rel(g$attendus_unique, sum(d$au)) < 1e-12,
    as = ecart_rel(a$attendus_par_sexe, d$as) < 1e-12 && ecart_rel(g$attendus_par_sexe, sum(d$as)) < 1e-12,
    rapport = ecart_rel(a$rapport_attendus, d$au / d$as) < 1e-12 &&
      ecart_rel(g$rapport_attendus, sum(d$au) / sum(d$as)) < 1e-12,
    global = identical(g$ages_exclus, 0L) && identical(g$evenements_ages_exclus, 0L) && identical(g$etat, "produite") &&
      identical(g$transition, X$table$valeurs$transition[1L])))
})
verifier("ES10 (valeur calculée à la main et recoupement direct) table non fermée (dernier âge 90) : âges 91 à 95 de la table d'exposition à l'état age_hors_table, attendus NA ; global : 5 âges exclus, leurs événements à part, D et attendus sur 40 à 90 seuls [mutation : âge hors table compté comme attendu nul]", {
  d <- attendus_direct(XNF)
  g <- XNF$etapes$table_unique$resultat$effet_structure_attendus
  a <- XNF$etapes$table_unique$resultat$effet_structure_attendus_ages
  ret <- d$ages <= 90
  tous(list(
    etats = identical(a$etat, c(rep("produite", 51L), rep("age_hors_table", 5L))) &&
      all(is.na(a$attendus_unique[!ret])) && all(is.na(a$rapport_attendus[!ret])),
    exclus = identical(g$ages_exclus, 5L) && identical(g$evenements_ages_exclus, as.integer(sum(d$d[!ret]))) &&
      identical(g$evenements, as.integer(sum(d$d[ret]))),
    attendus = ecart_rel(g$attendus_unique, sum(d$au[ret])) < 1e-12 &&
      ecart_rel(g$attendus_par_sexe, sum(d$as[ret])) < 1e-12))
})
verifier("ES11 (valeur calculée à la main) effet_structure_attendus_table(), états et ordre de priorité (ETATS_EFFET_STRUCTURE_AGE) : âge à q = 1 dans une table -> q_un (exclu) ; âge absent d'une table -> age_hors_table, prioritaire sur q_un ; q = 0 aux deux tables -> attendus_nuls, rapport NA ; sans exposition centrale -> exposition_centrale_absente partout, attendus NA, âges exclus comptés [mutation : q_un non exclu (attendu infini)]", {
  f <- tablexp:::effet_structure_attendus_table
  cl <- data.frame(transition = "t", stringsAsFactors = FALSE)
  ex <- data.frame(sexe = c("H", "F", "H", "F", "H", "F"), age = c(60L, 60L, 61L, 61L, 62L, 62L),
                   exposition_centrale = c(10, 20, 10, 20, 10, 20), evenements = c(1L, 0L, 2L, 1L, 0L, 3L),
                   stringsAsFactors = FALSE)
  # Table unique 60 à 62, H 60 à 61 (62 absent ; q = 1 en 61), F 60 à 62.
  r <- f(cl, ex, 1:6, 60:62, c(0.01, 0.5, 0.2), 60:61, c(0.02, 1), 60:62, c(0.005, 0.3, 0.1))
  z <- f(cl, ex[1:2, ], 1:2, 60L, 0, 60L, 0, 60L, 0)
  nc <- f(cl, ex[c("sexe", "age", "evenements")], 1:6, 60:62, c(0.01, 0.5, 0.2), 60:62, c(0.02, 0.4, 1),
          60:62, c(0.005, 0.3, 0.1))
  tous(list(
    ordre = identical(unname(tablexp:::ETATS_EFFET_STRUCTURE_AGE),
                      c("age_hors_table", "q_un", "exposition_centrale_absente", "attendus_nuls", "produite")),
    etats = identical(r$ages$etat, c("produite", "q_un", "age_hors_table")),
    exclus = identical(r$global$ages_exclus, 2L) && identical(r$global$evenements_ages_exclus, 6L) &&
      identical(r$global$evenements, 1L) && ecart_rel(r$global$attendus_unique, 30 * -log(1 - 0.01)) < 1e-14 &&
      ecart_rel(r$global$attendus_par_sexe, 10 * -log(1 - 0.02) + 20 * -log(1 - 0.005)) < 1e-14,
    nuls = identical(z$ages$etat, "attendus_nuls") && is.na(z$ages$rapport_attendus) &&
      identical(z$global$etat, "attendus_nuls") && is.na(z$global$rapport_attendus),
    sans_ec = identical(nc$ages$etat, c("exposition_centrale_absente", "exposition_centrale_absente", "q_un")) &&
      all(is.na(nc$ages$attendus_unique)) &&
      identical(nc$global$etat, "exposition_centrale_absente") && is.na(nc$global$attendus_unique) &&
      identical(nc$global$ages_exclus, 1L)))
})
verifier("ES11b (valeur calculée à la main) effet_structure_attendus_table(), état attribué âge par âge (jamais une valeur unique recopiée) : exposition 59 à 61, tables 60 et 61, q = 0 à 60 -> age_hors_table, attendus_nuls, produite (A^S_61 > 0) ; sans l'âge 59 -> attendus_nuls, produite ; sans exposition centrale, âges 59 à 62, q = 1 à 62 (H) -> age_hors_table, puis exposition_centrale_absente aux âges non exclus, q_un à 62 ; mélange des cinq états (58 hors table, 59 q_un, 60 attendus nuls, 61 produite, 62 hors table) [mutation : ifelse() imbriqué sur le scalaire centrale (code de f15f1d7)]", {
  f <- tablexp:::effet_structure_attendus_table
  cl <- data.frame(transition = "t", stringsAsFactors = FALSE)
  ex <- function(ages, centrale = TRUE) {
    e <- data.frame(sexe = rep(c("H", "F"), length(ages)), age = rep(as.integer(ages), each = 2L),
                    exposition_centrale = rep(c(10, 20), length(ages)), evenements = rep(c(1L, 0L), length(ages)),
                    stringsAsFactors = FALSE)
    if (centrale) e else e[c("sexe", "age", "evenements")]
  }
  q <- c(0, 0.01)
  a <- f(cl, ex(59:61), 1:6, 60:61, q, 60:61, c(0, 0.02), 60:61, q)
  b <- f(cl, ex(60:61), 1:4, 60:61, q, 60:61, c(0, 0.02), 60:61, q)
  nc <- f(cl, ex(59:62, FALSE), 1:8, 60:62, c(0, 0.01, 0.2), 60:62, c(0, 0.02, 1), 60:62, c(0, 0.01, 0.1))
  m <- f(cl, ex(58:62), 1:10, 59:61, c(0.1, 0, 0.01), 59:61, c(1, 0, 0.02), 59:61, c(0.05, 0, 0.01))
  E <- c("age_hors_table", "q_un", "exposition_centrale_absente", "attendus_nuls", "produite")
  tous(list(
    a = identical(a$ages$etat, E[c(1L, 4L, 5L)]) && identical(a$ages$age, 59:61) && a$ages$attendus_par_sexe[3L] > 0,
    b = identical(b$ages$etat, E[c(4L, 5L)]) && identical(b$global$etat, "produite"),
    sans_ec = identical(nc$ages$etat, E[c(1L, 3L, 3L, 2L)]) && identical(nc$global$etat, "exposition_centrale_absente"),
    melange = identical(m$ages$etat, E[c(1L, 2L, 4L, 5L, 1L)]) && identical(m$global$ages_exclus, 3L) &&
      is.na(m$ages$rapport_attendus[3L]) && !is.na(m$ages$rapport_attendus[4L])))
})

# --- C. rapport des valeurs actuelles sous une structure déclarée (point 7.1 (ii)) ---

valeur_direct <- function(x, paiement) {
  u <- x$table$valeurs; ps <- x$etapes$table_unique$resultat$tables_par_sexe
  h <- ps[ps$sexe == "H", ]; f <- ps[ps$sexe == "F", ]
  ages <- STRUCT$structure_age; nh <- STRUCT$structure_effectif_hommes; nf <- STRUCT$structure_effectif_femmes
  lignes <- expand.grid(taux = STRUCT$structure_taux, k = seq_along(ages))
  fd <- function(t, i, k) facteur_direct(t$qx, t$age[1L], ages[k], i, paiement)
  au <- mapply(function(i, k) fd(u, i, k), lignes$taux, lignes$k)
  ah <- mapply(function(i, k) fd(h, i, k), lignes$taux, lignes$k)
  af <- mapply(function(i, k) fd(f, i, k), lignes$taux, lignes$k)
  s <- nh[lignes$k] / (nh[lignes$k] + nf[lignes$k])
  g <- vapply(STRUCT$structure_taux, function(i) {
    j <- lignes$taux == i
    sum((nh + nf) * au[j]) / sum(nh * ah[j] + nf * af[j])
  }, 0)
  list(au = au, ah = ah, af = af, r = au / (s * ah + (1 - s) * af), g = g, s = s, k = lignes$k, taux = lignes$taux)
}
verifier("ES12 (recoupement par calcul direct, 1e-12 en relatif) effet_structure_valeur et effet_structure_valeur_ages sous a_echoir et echu : facteurs par cumprod(1 - q), R_x = ä^U / (s ä^H + (1 - s) ä^F), G = rapport des sommes ; lignes (âge, taux) dans l'ordre des âges puis des taux ; colonnes écrites à la main ; provenance, convention, effectifs et parts restitués [mutation : G pris comme moyenne simple des R_x]", {
  un <- function(x, paiement) {
    v <- valeur_direct(x, paiement)
    a <- x$etapes$table_unique$resultat$effet_structure_valeur_ages
    g <- x$etapes$table_unique$resultat$effet_structure_valeur
    tous(list(
      colonnes = identical(names(a), c("transition", "age", "taux", "effectif_hommes", "effectif_femmes",
                                       "part_hommes_declaree", "part_hommes_implicite", "facteur_unique",
                                       "facteur_hommes", "facteur_femmes", "survie_derniere_unique",
                                       "survie_derniere_hommes", "survie_derniere_femmes", "rapport")) &&
        identical(names(g), c("transition", "taux", "convention_paiement", "structure_provenance", "ages_declares",
                              "effectif_hommes", "effectif_femmes", "valeur_unique", "valeur_par_sexe", "rapport",
                              "troncature")),
      lignes = identical(a$age, as.integer(STRUCT$structure_age[v$k])) && identical(a$taux, v$taux),
      facteurs = ecart_rel(a$facteur_unique, v$au) < 1e-12 && ecart_rel(a$facteur_hommes, v$ah) < 1e-12 &&
        ecart_rel(a$facteur_femmes, v$af) < 1e-12,
      rapport = ecart_rel(a$rapport, v$r) < 1e-12 && ecart_rel(g$rapport, v$g) < 1e-12 &&
        abs(g$rapport[2L] - mean(v$r[v$taux == 0.02])) > 1e-6,
      parts = identical(a$part_hommes_declaree, v$s) &&
        identical(a$part_hommes_implicite,
                  x$etapes$table_unique$resultat$valeurs_combinees$part_hommes[match(a$age, x$table$valeurs$age)]),
      global = identical(g$taux, STRUCT$structure_taux) && identical(g$convention_paiement, rep(paiement, 2L)) &&
        identical(g$structure_provenance, rep(STRUCT$structure_provenance, 2L)) && identical(g$ages_declares, c(6L, 6L)) &&
        identical(g$troncature, c(FALSE, FALSE)) &&
        all(c(a$survie_derniere_unique, a$survie_derniere_hommes, a$survie_derniere_femmes) == 0) &&
        identical(g$effectif_hommes, rep(sum(STRUCT$structure_effectif_hommes), 2L))))
  }
  tous(list(a_echoir = un(XS, "a_echoir"), echu = un(XS_E, "echu")))
})
verifier("ES13 (identité exacte en algèbre, approximation numérique, tolérance 1e-12) sous combinaison_lx, s_x = π_x à chaque âge déclaré (effectifs π_x et 1 - π_x) : R_x = 1 et G = 1 sous a_echoir et sous echu (écart maximal mesuré 2,2e-16 sur ce jeu, 4,4e-16 sur le plan de R21) ; sous combinaison_qx, aucune identité (R_x différent de 1 au-delà de 1e-6 ; écart mesuré 1,36e-2) ; sous arrondi = unite (L0 = 1e5, sans fermeture), écart non nul et borné par 1e-3, qui mesure l'arrondi (aucune valeur exacte) [mutation : convention de la table unique prise sur un seul sexe]", {
  pi_ <- function(x, a) x$etapes$table_unique$resultat$valeurs_combinees$part_hommes[match(a, x$table$valeurs$age)]
  a <- STRUCT$structure_age
  FQ <- modifier(FERM, age_fin_table = c(112, 112))
  ident <- function(tu, conv, sans_fermeture = FALSE) {
    qx <- identical(tu$voie, "combinaison_qx")
    p <- pi_(if (qx) XQ else if (sans_fermeture) XNF else X, a)
    x <- construire(plan_u(avec_structure(tu, structure_effectif_hommes = p, structure_effectif_femmes = 1 - p,
                                          structure_convention_paiement = conv),
                           fermeture = if (sans_fermeture) NULL else if (qx) FQ else FERM))
    e <- x$etapes$table_unique$resultat
    c(max(abs(e$effet_structure_valeur_ages$rapport - 1)), max(abs(e$effet_structure_valeur$rapport - 1)))
  }
  XQ <- construire(plan_u(TUQ, fermeture = FQ))
  lx <- rbind(ident(TU, "a_echoir"), ident(TU, "echu"))
  qx <- ident(TUQ, "a_echoir")
  # Sous unite, table sans fermeture (sous la fermeture de FERM, l'arrondi
  # annule l^U avant la fin : refus arrondi_lx_nul_avant_fin) ; π_x lu sur
  # la table sans arrondi du même plan (XNF).
  un <- ident(modifier(TU, arrondi = "unite"), "a_echoir", sans_fermeture = TRUE)
  tous(list(lx = all(lx < 1e-12), qx = qx[1L] > 1e-6, unite = un[1L] > 0 && un[1L] < 1e-3))
})
verifier("ES14 (identité exacte, valeur calculée à la main) effet_structure_valeur_table() : tables par sexe égales à la table unique -> rapport 1 à 1e-15 ; s_x = 1 (effectif des femmes nul) -> rapport ä^U / ä^H à 1e-15 [mutation : N^F pris pour N^H au dénominateur]", {
  f <- tablexp:::effet_structure_valeur_table
  cl <- data.frame(transition = "t", stringsAsFactors = FALSE)
  q <- c(-expm1(-mu_vrai(60:110, 1)), 1); a <- 60:111
  qh <- c(-expm1(-mu_vrai(60:110, 1.2)), 1)
  eg <- f(cl, c(60, 70, 80), c(3, 1, 2), c(1, 5, 2), c(0, 0.03), "echu", "p", a, q, rep(0.5, 52L), a, q, a, q)
  s1 <- f(cl, c(60, 70), c(1, 2), c(0, 0), 0.02, "a_echoir", "p", a, q, rep(0.5, 52L), a, qh, a, q)
  tous(list(egales = max(abs(eg$ages$rapport - 1)) < 1e-15 && max(abs(eg$global$rapport - 1)) < 1e-15,
            s1 = ecart_rel(s1$ages$rapport, s1$ages$facteur_unique / s1$ages$facteur_hommes) < 1e-15 &&
              identical(s1$ages$part_hommes_declaree, c(1, 1))))
})
verifier("ES15 (valeurs du corps de #485 et de la spécification 7625843914, remesurées) TGH05 et TGF05, génération 1960, combinaison en l_x, w = 0,6, x0 = premier âge imprimé, sans arrondi, tables closes par q = 1 au-delà du dernier âge imprimé : π_65 = 0,5980 et π_105 = 0,3647 ; à 65 ans, 2 %, à échoir, ä^U = 20,8089, ä^H = 19,9729, ä^F = 22,0526 ; s = 0,5 : R = 0,9903 (arrondis publiés) [mutation : poids des femmes pris pour w]", {
  H <- table_embarquee("TGH05"); F <- table_embarquee("TGF05")
  h <- H[H$generation == 1960L, ]; f <- F[F$generation == 1960L, ]
  clore <- function(t) list(age = c(t$age, max(t$age) + 1L), qx = c(t$qx, 1),
                            etat = c(rep("estimee", nrow(t)), "fin_de_table"))
  th <- clore(h); tf <- clore(f)
  r <- tablexp:::combiner_tables_sexe(th$age, th$qx, th$etat, tf$age, tf$qx, tf$etat, "lx", 0.6, th$age[1L], 1e5,
                                      "aucun")
  v <- tablexp:::effet_structure_valeur_table(data.frame(transition = "t", stringsAsFactors = FALSE), 65, 1, 1, 0.02,
                                              "a_echoir", "s = 0,5", r$age, r$qx, r$part_hommes, th$age, th$qx,
                                              tf$age, tf$qx)$ages
  tous(list(pi = identical(round(r$part_hommes[r$age %in% c(65L, 105L)], 4), c(0.5980, 0.3647)),
            au = identical(round(v$facteur_unique, 4), 20.8089), ah = identical(round(v$facteur_hommes, 4), 19.9729),
            af = identical(round(v$facteur_femmes, 4), 22.0526), r = identical(round(v$rapport, 4), 0.9903)))
})

# --- D. clés naturelles, structure de l'objet, étapes voisines -----------------

verifier("ES16 (valeur calculée à la main) clés naturelles des quatre éléments (CLES_NATURELLES_EFFET_STRUCTURE, ADR 0024, point 9.1) sur deux tables uniques (segments a et b) et deux taux : unicité sur la clé entière (transition, segment, puis age, taux) ; collision sur chaque clé amputée (sans segment ; sans age ; sans taux) [mutation : clé sans la colonne segment]", {
  e <- XSEG$etapes$table_unique$resultat
  cles <- XSEG$table$cles
  k <- function(el) tablexp:::cle_naturelle_effet_structure(el, cles)
  dup <- function(el, cle) anyDuplicated(e[[el]][cle]) > 0L
  els <- names(tablexp:::CLES_NATURELLES_EFFET_STRUCTURE)
  tous(list(
    cles = identical(cles, c("transition", "segment")) &&
      identical(els, c("effet_structure_attendus", "effet_structure_attendus_ages", "effet_structure_valeur",
                       "effet_structure_valeur_ages")),
    uniques = !any(vapply(els, function(el) dup(el, k(el)), NA)),
    sans_segment = all(vapply(els, function(el) dup(el, setdiff(k(el), "segment")), NA)),
    sans_age = dup("effet_structure_attendus_ages", setdiff(k("effet_structure_attendus_ages"), "age")) &&
      dup("effet_structure_valeur_ages", setdiff(k("effet_structure_valeur_ages"), "age")),
    sans_taux = dup("effet_structure_valeur", setdiff(k("effet_structure_valeur"), "taux")) &&
      dup("effet_structure_valeur_ages", setdiff(k("effet_structure_valeur_ages"), "taux")),
    segments = identical(e$effet_structure_attendus$segment, c("a", "b")) &&
      identical(e$effet_structure_valeur_ages$segment, rep(c("a", "b"), each = 4L))))
})
verifier("ES17 (identité exacte) « aucune » et structure_declaree : éléments effet_structure_valeur et effet_structure_valeur_ages NULL sous « aucune », leur nom gardé ; x$table, les quatre premiers éléments du résultat et effet_structure_attendus(_ages) identical() sous les deux valeurs ; parametres identical() hors de l'écho du gouvernant et de la structure déclarée (ES27) [mutation : x$table recalculée sur la structure]", {
  tous(list(noms = identical(names(R), names(RS)) && "effet_structure_valeur" %in% names(R) &&
              is.null(R$effet_structure_valeur) && is.null(R$effet_structure_valeur_ages),
            table = identical(X$table, XS$table),
            resultat = identical(R[1:6], RS[1:6]),
            parametres = local({
              pa <- X$etapes$table_unique$parametres; n_ <- setdiff(names(pa), "effet_structure")
              identical(pa[n_], XS$etapes$table_unique$parametres[n_])
            })))
})
verifier("ES18 (identité exacte) effet mesuré avant marge (ADR 0024, point 7.4) : sous une étape marge (échelle intensite, facteur 0,9), etapes$table_unique identical() à celle du même plan sans marge ; x$table différente [mutation : effet calculé sur la table après marge]", {
  mg <- list(echelle = "intensite", cle_sexe = character(0), cle_segment = character(0), facteur = 0.9,
             provenance_facteur = "facteur illustratif", taux_techniques = 0, convention_paiement = "echu")
  xm <- construire(plan_u(avec_structure(), marge = mg))
  tous(list(etape = identical(xm$etapes$table_unique, XS$etapes$table_unique),
            table = !identical(xm$table$valeurs$qx, XS$table$valeurs$qx)))
})
verifier("ES19 (valeur calculée à la main) population regroupée : aucun élément effet_structure_* dans le résultat, statuts de la voie B sans ligne effet_structure_* ; combinaison : lignes effet_structure_attendus et effet_structure_valeur des statuts, avant la ligne intervalle (ADR 0024, point 16) [mutation : éléments posés à NULL sous la voie B]", {
  xb <- construire(plan_b(), tables = list(tv = T_E))
  rb <- xb$etapes$table_unique
  st <- X$etapes$table_unique$parametres$statuts$grandeur
  tous(list(b = !any(startsWith(names(rb$resultat), "effet_structure")) &&
              !any(startsWith(rb$parametres$statuts$grandeur, "effet_structure")),
            a = identical(st[(length(st) - 2L):length(st)], c("effet_structure_attendus", "effet_structure_valeur",
                                                              "intervalle"))))
})

verifier("ES24 (valeur calculée à la main et identité en algèbre, tolérance 1e-12) troncature (reprise de #485, audit C1, forme (i) d'actuary) : sans fermeture (dernier âge 90, convention R1), s_x = π_x : R_x = 1 et G = 1 à 1e-12, survies au dernier âge positives pour les trois tables, troncature vraie, mention table_unique_effet_structure_troncature une fois ; avec fermeture : survies toutes nulles, troncature fausse, mention absente ; aucun avertissement de l'étape [mutation : troncature lue sur la seule table unique]", {
  a <- STRUCT$structure_age
  p <- XNF$etapes$table_unique$resultat$valeurs_combinees$part_hommes[match(a, XNF$table$valeurs$age)]
  x <- construire(plan_u(avec_structure(structure_effectif_hommes = p, structure_effectif_femmes = 1 - p),
                         fermeture = NULL))
  e <- x$etapes$table_unique$resultat
  v <- e$effet_structure_valeur_ages
  h <- html(x)
  m <- tablexp:::MENTIONS_RAPPORT[["table_unique_effet_structure_troncature"]]
  esc <- function(t) gsub("'", "&#39;", gsub("\"", "&quot;", gsub(">", "&gt;", gsub("<", "&lt;", gsub("&", "&amp;", t, fixed = TRUE), fixed = TRUE), fixed = TRUE), fixed = TRUE), fixed = TRUE)
  n_ <- function(h) max(compter(m, h), compter(esc(m), h))
  tous(list(
    identite = max(abs(v$rapport - 1)) < 1e-12 && max(abs(e$effet_structure_valeur$rapport - 1)) < 1e-12,
    survies = all(v$survie_derniere_unique > 0) && all(v$survie_derniere_hommes > 0) && all(v$survie_derniere_femmes > 0),
    troncature = identical(e$effet_structure_valeur$troncature, c(TRUE, TRUE)) && n_(h) == 1L,
    fermee = identical(RS$effet_structure_valeur$troncature, c(FALSE, FALSE)) && n_(html(XS)) == 0L,
    avertissements = !any(x$avertissements$etape %in% "table_unique")))
})
verifier("ES25 (valeur calculée à la main) combinaison en q_x et structure déclarée : mention table_unique_effet_structure_qx une fois ; absente sous combinaison_lx (XS) [mutation : mention de la combinaison en q_x inconditionnelle]", {
  m <- tablexp:::MENTIONS_RAPPORT[["table_unique_effet_structure_qx"]]
  esc <- function(t) gsub("'", "&#39;", gsub("\"", "&quot;", gsub(">", "&gt;", gsub("<", "&lt;", gsub("&", "&amp;", t, fixed = TRUE), fixed = TRUE), fixed = TRUE), fixed = TRUE), fixed = TRUE)
  n_ <- function(h) max(compter(m, h), compter(esc(m), h))
  xq <- construire(plan_u(avec_structure(TUQ), fermeture = modifier(FERM, age_fin_table = c(112, 112))))
  tous(list(qx = n_(html(xq)) == 1L, lx = n_(html(XS)) == 0L))
})
verifier("ES26 (valeur calculée à la main) sommes N_x ä_x non finies à l'exécution (effectifs 1e307, somme par ligne finie, produit par ä infini) : refus structure_declaree_invalide (module fermeture), table citée (reprise de #485, audit C3) [mutation : contrôle d'exécution retiré]", {
  controle(rc(plan_u(avec_structure(structure_effectif_hommes = rep(1e307, 6L),
                                    structure_effectif_femmes = rep(1e307, 6L)))),
           "structure_declaree_invalide", "fermeture", c("unique (sans segmentation)", "finies"))
})
verifier("ES27 (valeur calculée à la main) écho des paramètres effectifs dans etapes/table_unique/parametres (ADR 0007, point 6.1 ; #485, décision du mainteneur du 12/12/2026) : effet_structure toujours, après les paramètres de la combinaison (regle) et avant statuts, sous la combinaison en l_x et en q_x et sous la population regroupée (après niveau) ; les sept structure_* sous structure_declaree seulement, dans l'ordre du catalogue, valeurs identical() à celles du plan (désignateur des segments compris), absents sous « aucune » [mutation : structure_* renvoyés sous « aucune » ou effet_structure omis]", {
  nm <- function(x) names(x$etapes$table_unique$parametres)
  pt <- function(x) x$etapes$table_unique$parametres
  base_lx <- c("voie", "grandeur", "cle_segment", "poids_hommes", "provenance_poids_hommes", "age_depart", "effectif_depart",
               "arrondi", "regle")
  base_qx <- c("voie", "grandeur", "cle_segment", "poids_hommes", "provenance_poids_hommes", "regle")
  st <- c("structure_cle_segment", "structure_age", "structure_effectif_hommes", "structure_effectif_femmes",
          "structure_provenance", "structure_taux", "structure_convention_paiement")
  fq <- modifier(FERM, age_fin_table = c(112, 112))
  xq <- construire(plan_u(TUQ, fermeture = fq))
  xqs <- construire(plan_u(avec_structure(TUQ), fermeture = fq))
  xb <- construire(plan_b(), tables = list(tv = T_E))
  tous(list(
    lx_aucune = identical(nm(X), c(base_lx, "effet_structure", "statuts")) && identical(pt(X)$effet_structure, "aucune"),
    lx_declaree = identical(nm(XS), c(base_lx, "effet_structure", st, "statuts")) &&
      identical(pt(XS)$effet_structure, "structure_declaree") && identical(pt(XS)[st], STRUCT[st]),
    qx_aucune = identical(nm(xq), c(base_qx, "effet_structure", "statuts")) && identical(pt(xq)$effet_structure, "aucune"),
    qx_declaree = identical(nm(xqs), c(base_qx, "effet_structure", st, "statuts")) && identical(pt(xqs)[st], STRUCT[st]),
    segments = identical(pt(XSEG)$structure_cle_segment, c("a", "a", "b", "b")) &&
      identical(pt(XSEG)$structure_age, STRUCT_S$structure_age) && identical(pt(XSEG)$structure_taux, STRUCT$structure_taux),
    regroupee = identical(nm(xb), c("voie", "niveau", "effet_structure", "statuts")) &&
      identical(pt(xb)$effet_structure, "aucune")))
})

# --- E. rapport figé, fiche, rejeu ---------------------------------------------

verifier("ES20 (valeur calculée à la main) rapport figé, section etape_table_unique : mention table_unique_effet_structure une fois sous la combinaison (« mesuré avant marge ») ; mention table_unique_effet_structure_valeur (neuvième et septième alinéas) une fois sous structure_declaree, absente sous « aucune » ; aucune des deux sous la population regroupée ; mentions de troncature et de la combinaison en q_x absentes sous une table fermée en l_x [mutation : mention de la structure déclarée inconditionnelle]", {
  m <- tablexp:::MENTIONS_RAPPORT
  esc <- function(t) gsub("'", "&#39;", gsub("\"", "&quot;", gsub(">", "&gt;", gsub("<", "&lt;", gsub("&", "&amp;", t, fixed = TRUE), fixed = TRUE), fixed = TRUE), fixed = TRUE), fixed = TRUE)
  n <- function(x, cle) { h <- html(x); max(compter(m[[cle]], h), compter(esc(m[[cle]]), h)) }
  xb <- construire(plan_b(), tables = list(tv = T_E))
  cles <- c("table_unique_effet_structure", "table_unique_effet_structure_valeur",
            "table_unique_effet_structure_troncature", "table_unique_effet_structure_qx")
  nn <- function(x) vapply(cles, function(k) n(x, k), 0L, USE.NAMES = FALSE)
  tous(list(
    texte = grepl("mesuré avant marge", m[["table_unique_effet_structure"]], fixed = TRUE) &&
      grepl("A132-18, neuvième alinéa", m[["table_unique_effet_structure_valeur"]], fixed = TRUE) &&
      grepl("A132-18, septième alinéa", m[["table_unique_effet_structure_valeur"]], fixed = TRUE),
    aucune = identical(nn(X), c(1L, 0L, 0L, 0L)),
    declaree = identical(nn(XS), c(1L, 1L, 0L, 0L)),
    regroupee = identical(nn(xb), c(0L, 0L, 0L, 0L))))
})
verifier("ES21 (identité exacte) aller-retour lire_plan(ecrire_plan()) du plan à structure déclarée ; rejouer_fiche() : construction identical() hors execution [mutation : paramètre structure_* perdu à l'écriture]", {
  p <- XS$fiche$plan
  f <- lire_fiche(ecrire_fiche(XS$fiche))
  r <- rejouer_fiche(JEU, f, tables_reference = list(tv = T_HF))
  tous(list(plan = identical(lire_plan(ecrire_plan(p)), p),
            rejeu = identical(sans_execution(r$construction), sans_execution(XS))))
})
verifier("ES22 (valeur calculée à la main) rejeu d'une fiche de version courante (8, #541) privée du gouvernant (cas de forme, ADR 0024, point 12.2 ; une fiche réellement antérieure à #485 est refusée sur sa version, D2 de test_validite_usage.R) : refus parametre_manquant (module construire_table) de valider_plan(), message nommant l'étape et le paramètre ; version_fiche 8 inchangée [mutation : absence lue comme « aucune »]", {
  f <- X$fiche
  f$plan$etapes$table_unique$effet_structure <- NULL
  f <- lire_fiche(ecrire_fiche(f))
  tous(list(version = identical(f$version_fiche, 8L),
            refus = controle(refus_de(rejouer_fiche(JEU, f, tables_reference = list(tv = T_HF))), "parametre_manquant",
                             "construire_table", c("table_unique", "effet_structure"))))
})
verifier("ES23 (critère mécanique, grep) une définition de effet_structure_attendus_table, effet_structure_valeur_table et controler_effet_structure, dans R/fermeture.R ; facteurs par facteur_rente() (aucune somme de survie nouvelle) ; « structure_declaree » écrit seulement dans R/fermeture.R (constante) et dans le catalogue de R/construire_table.R [mutation : seconde définition]", {
  fichiers <- list.files(file.path(RACINE, "R"), pattern = "[.]R$", full.names = TRUE)
  lignes <- lapply(fichiers, readLines, encoding = "UTF-8", warn = FALSE)
  names(lignes) <- basename(fichiers)
  def <- function(f) unlist(lapply(names(lignes), function(n) if (any(grepl(paste0("^", f, " <- function"), lignes[[n]]))) n))
  corps <- deparse(tablexp:::effet_structure_valeur_table)
  lit <- vapply(lignes, function(l) any(grepl("\"structure_declaree\"", l, fixed = TRUE)), NA)
  tous(list(
    defs = identical(def("effet_structure_attendus_table"), "fermeture.R") &&
      identical(def("effet_structure_valeur_table"), "fermeture.R") &&
      identical(def("controler_effet_structure"), "fermeture.R"),
    rente = sum(grepl("facteur_rente(", corps, fixed = TRUE)) == 3L && !any(grepl("cumprod", corps, fixed = TRUE)),
    litteral = identical(names(lit)[lit], c("construire_table.R", "fermeture.R"))))
})
