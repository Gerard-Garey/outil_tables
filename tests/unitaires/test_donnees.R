# -----------------------------------------------------------------------------
#  tests/unitaires/test_donnees.R : module `donnees` (issue #9 ; E2.2, E2.4,
#  E2.7 ; ADR 0007, points 4, 6.4, 6.5 et 7 ; spécification d'actuary, A.0,
#  A.1 et cas F1 à F7 de A.4)
#
#  Nature des attendus : valeurs calculées à la main (numéros de ligne,
#  décomptes, intervalles fusionnés en dates, nombres de jours), écrites en
#  dur dans le test ; aucun attendu n'est produit par le module testé.
#  Les motifs de refus sont lus par leur code (champ `motif` du refus, et
#  `details` pour les motifs de ligne) ; les messages sont contrôlés sur
#  leurs fragments ASCII (noms de rôle, de colonne, numéros de ligne).
# -----------------------------------------------------------------------------

preparer_donnees <- tablexp:::preparer_donnees
age_revolu <- tablexp:::age_revolu
D <- as.Date

PER <- list(debut = D("2015-01-01"), fin = D("2024-12-31"))  # B = 2025-01-01
B <- D("2025-01-01")
VD <- list(depart = "vivant", arrivee = "deces")
RA <- list(depart = "en_cours", arrivee = "rachat")

# Base valide de quatre contrats, trois têtes (T3 : deux contrats).
BASE <- data.frame(
  contrat = c("C1", "C2", "C3", "C4"),
  tete = c("T1", "T2", "T3", "T3"),
  sexe = c("H", "F", "H", "H"),
  naissance = D(c("1950-03-15", "1960-07-01", "1945-06-06", "1945-06-06")),
  entree = D(c("2016-01-01", "2020-03-01", "2016-01-01", "2019-01-01")),
  sortie = D(c("2019-12-31", NA, "2022-03-01", "2022-03-01")),
  cause = c("rachat", "en_cours", "deces", "deces"),
  autre_colonne = c(1.5, 2.5, 3.5, 4.5),  # non déclarée : ignorée
  stringsAsFactors = FALSE)
ROLES <- c(id_contrat = "contrat", id_tete = "tete", sexe = "sexe", date_naissance = "naissance",
           date_entree = "entree", date_sortie = "sortie", cause_sortie = "cause")

# Contrôles du module donnees dans l'ordre de construire_table() (paramètres
# par controler_parametres_donnees(), que valider_plan() appelle, puis rôles
# par controler_roles()), puis l'étape sur les valeurs validées
# (valeurs_parametres_donnees(), que controler_plan_roles() forme seule ; le
# contrôle ne les rend plus, #186) : la fonction d'étape ne contrôle plus rien
# (#82).
prep <- function(d = BASE, roles = ROLES, exclusions = character(0), transition = VD,
                 segmentation = "sexe", periode = PER, delai = 0) {
  tablexp:::controler_parametres_donnees(transition, periode, delai, segmentation, exclusions)
  p <- tablexp:::valeurs_parametres_donnees(transition, periode, delai)
  recette <- tablexp:::controler_roles(d, roles, segmentation)
  preparer_donnees(d, roles, p, segmentation, exclusions, recette)
}
# Condition de refus levée par expr (NULL si aucune).
refus <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
contient <- function(r, ...) {
  if (is.null(r)) return("aucun refus levé")
  m <- conditionMessage(r)
  manque <- Filter(function(f) !grepl(f, m, fixed = TRUE), c(...))
  if (length(manque)) sprintf("fragment(s) absent(s) du message : %s | message : %s",
                              paste(manque, collapse = " ; "), m) else TRUE
}

# --- catalogue fermé des rôles ------------------------------------------------

cat_r <- catalogue_roles()
verifier("catalogue_roles() : 23 rôles (type_ligne ajouté, #180, commit (4a)), colonnes role, famille, type_admis, recettes (sans usage ; ADR 0016, point 3)",
         nrow(cat_r) == 23L && identical(names(cat_r), c("role", "famille", "type_admis", "recettes")))
verifier("catalogue_roles() : rôles requis de la recette = date_naissance, date_entree, date_sortie, cause_sortie (CATALOGUE_RECETTES)",
         identical(tablexp:::CATALOGUE_RECETTES$requis[[1L]],
                   c("date_naissance", "date_entree", "date_sortie", "cause_sortie")))
NON_PRIS <- c("age_fourni", "date_age_fourni", "date_evenement", "etat_depart", "etat_arrivee", "date_changement")
AGREGATS <- c("age", "annee", "exposition_centrale", "exposition_initiale", "evenements")
STOCKS <- c("type_ligne", "date_inventaire")
verifier("catalogue_roles() : rôles qu'aucune recette n'emploie signalés (recettes vide), agregats et stocks_successifs pour leurs rôles propres, les trois recettes pour sexe et segment, lignes_dates_completes pour date_entree et montant (#626), « lignes_dates_completes, stocks_successifs » pour les autres (#169, #180 commit (4b))", {
  v <- stats::setNames(cat_r$recettes, cat_r$role)
  identical(cat_r$role[cat_r$recettes == ""], NON_PRIS) && all(v[AGREGATS] == "agregats") &&
    all(v[STOCKS] == "stocks_successifs") &&
    all(v[c("sexe", "segment")] == "lignes_dates_completes, agregats, stocks_successifs") &&
    identical(unname(v[c("date_entree", "montant")]), rep("lignes_dates_completes", 2L)) &&
    all(v[setdiff(cat_r$role, c(NON_PRIS, AGREGATS, STOCKS, "sexe", "segment", "date_entree", "montant"))] ==
          "lignes_dates_completes, stocks_successifs")
})
verifier("catalogue_roles() : noms sans accents, uniques",
         !anyDuplicated(cat_r$role) && all(grepl("^[a-z_]+$", cat_r$role)))
verifier("catalogue_roles() : type admis de date_naissance = Date",
         identical(cat_r$type_admis[cat_r$role == "date_naissance"], "Date (valeurs entières finies)"))

# --- base valide --------------------------------------------------------------

r <- prep()
verifier("base valide : aucune exclusion, lignes conservées identical() à l'entrée",
         identical(r$resultat$lignes_conservees, BASE) &&
           identical(r$resultat$numeros_conserves, 1:4))
verifier("base valide : unité tête (vivant -> décédé, id_tete déclaré)",
         identical(r$resultat$unite_observation, "tete") &&
           identical(r$parametres$unite_observation, "tete") &&
           identical(r$parametres$transition, "vivant_decede"))
verifier("base valide : aucun motif porté, diagnostics complets (23 motifs)",
         nrow(r$diagnostics$motifs) == 23L && all(r$diagnostics$motifs$nombre == 0L) &&
           r$diagnostics$lignes_porteuses == 0L)
verifier("base valide : seul avertissement, le chevauchement des deux contrats de T3 (relevé de fusion)",
         identical(r$avertissements$code, "chevauchements") && r$avertissements$nombre == 1 &&
           r$diagnostics$releves$chevauchements == 1L)

# --- refus au niveau des rôles ------------------------------------------------

verifier("donnees non data.frame : refus donnees_mal_formees",
         leve_refus(prep(d = as.list(BASE)), "donnees_mal_formees"))
verifier("rôles non nommés : refus roles_mal_formes",
         leve_refus(prep(roles = unname(ROLES)), "roles_mal_formes"))
verifier("rôles en liste : refus roles_mal_formes",
         leve_refus(prep(roles = as.list(ROLES)), "roles_mal_formes"))
# Forme exacte des rôles (#62, forme_exacte()) : vecteur character dont le
# seul attribut est names. Chaque témoin porte un attribut de plus, ou un dim,
# sur des rôles valides par ailleurs : refus roles_mal_formes, par
# controler_roles() appelée directement et par prep() (controler_roles()
# avant preparer_donnees(), comme construire_table()) ; ROLES nu est admis.
cr <- tablexp:::controler_roles
ROLES_REFUSES <- list(
  "attribut quelconque (foo)" = structure(ROLES, foo = 1),
  "classe noquote" = noquote(ROLES),
  "classe AsIs (I)" = I(ROLES),
  "classe quelconque (bar)" = structure(ROLES, class = "bar"),
  "attribut comment" = structure(ROLES, comment = "x"),
  "attribut foo et classe bar" = structure(ROLES, foo = 1, class = "bar"),
  "tableau a une dimension (dim, dimnames)" =
    array(unname(ROLES), dim = length(ROLES), dimnames = list(names(ROLES))),
  "matrice a une colonne (dim, dimnames)" =
    matrix(unname(ROLES), ncol = 1L, dimnames = list(names(ROLES), NULL)))
for (k in names(ROLES_REFUSES))
  verifier(sprintf("rôles, forme exacte : %s -> refus roles_mal_formes (controler_roles et prep)", k),
           leve_refus(cr(BASE, ROLES_REFUSES[[k]], "sexe"), "roles_mal_formes") &&
             leve_refus(prep(roles = ROLES_REFUSES[[k]]), "roles_mal_formes"))
x <- refus(cr(BASE, structure(ROLES, foo = 1), "sexe"))
verifier("rôles, forme exacte : message et détails du refus nomment l'attribut en cause",
         identical(x$motif, "roles_mal_formes") && isTRUE(contient(x, "sans autre attribut que ses noms")) &&
           identical(x$details, list(classe = "character", attributs = c("names", "foo"))))
verifier("rôles, forme exacte : vecteur nommé sans autre attribut admis (controler_roles rend la recette retenue, rôles inchangés)",
         identical(cr(BASE, ROLES, "sexe"), tablexp:::deduire_recette(ROLES)) &&
           identical(attributes(ROLES), list(names = names(ROLES))))
x <- refus(prep(roles = c(ROLES, age_exact = "autre_colonne")))
verifier("rôle inconnu : refus role_inconnu, message nomme rôle et colonne",
         identical(x$motif, "role_inconnu") && isTRUE(contient(x, "age_exact", "autre_colonne")) &&
           identical(x$details$role, "age_exact"))
x <- refus(prep(roles = c(ROLES, sexe = "autre_colonne")))
verifier("rôle déclaré deux fois : refus role_declare_deux_fois, message nomme rôle et colonnes",
         identical(x$motif, "role_declare_deux_fois") && isTRUE(contient(x, "sexe", "autre_colonne")))
for (role in NON_PRIS) {
  x <- refus(prep(roles = c(ROLES, stats::setNames("autre_colonne", role))))
  verifier(sprintf("rôle %s : refus role_non_pris_en_charge, message nomme rôle et colonne", role),
           if (is.null(x)) "aucun refus" else if (!identical(x$motif, "role_non_pris_en_charge"))
             x$motif else contient(x, role, "autre_colonne"))
}
# Rôles discriminants de la recette stocks_successifs (#180, commit (4b)) sur
# une base en lignes : recettes_concurrentes (auparavant role_non_pris_en_charge).
for (role in STOCKS) {
  x <- refus(prep(roles = c(ROLES, stats::setNames("autre_colonne", role))))
  verifier(sprintf("rôle %s (discriminant des stocks successifs) : refus recettes_concurrentes, message nomme rôle et colonne", role),
           if (is.null(x)) "aucun refus" else if (!identical(x$motif, "recettes_concurrentes"))
             x$motif else contient(x, role, "autre_colonne"))
}
x <- refus(prep(roles = replace(ROLES, "sexe", "genre")))
verifier("colonne absente : refus colonne_absente, message nomme rôle et colonne",
         identical(x$motif, "colonne_absente") && isTRUE(contient(x, "genre", "sexe")))
# Rôle ou colonne au codage bytes (#111) : refus nommé, message lisible, sans erreur R.
OCTETS <- "\xe9t\xe9"; Encoding(OCTETS) <- "bytes"
x <- refus(prep(roles = replace(ROLES, "sexe", OCTETS)))
verifier("colonne absente au codage bytes : refus colonne_absente, chaîne remplacée par un repère",
         identical(x$motif, "colonne_absente") && isTRUE(contient(x, "<chaîne d'encodage bytes>", "sexe")))
x <- refus(prep(roles = c(ROLES, stats::setNames("autre_colonne", OCTETS))))
verifier("rôle inconnu au codage bytes : refus role_inconnu, chaîne remplacée par un repère",
         identical(x$motif, "role_inconnu") && isTRUE(contient(x, "<chaîne d'encodage bytes>", "autre_colonne")))
x <- refus(prep(transition = list(depart = OCTETS, arrivee = "deces")))
verifier("transition au codage bytes : refus transition_inconnue, chaîne remplacée par un repère",
         identical(x$motif, "transition_inconnue") && isTRUE(contient(x, "<chaîne d'encodage bytes> -> deces")))
# Caractères de contrôle et séparateurs de ligne (#94) : citer() et
# liste_guillemets() appliquent neutraliser_citation() (R/outils.R) ; message
# sur une ligne, valeur exacte dans les details.
for (k in list(list("VT", 0x0B, "<U+000B>"), list("FF", 0x0C, "<U+000C>"), list("NEL", 0x85, "<U+0085>"),
               list("U+2028", 0x2028, "<U+2028>"))) {
  s <- intToUtf8(c(0x73, 0x65, k[[2L]], 0x78, 0x65))
  verifier(sprintf("citer() et liste_guillemets() : %s cité %s", k[[1L]], k[[3L]]),
           identical(tablexp:::citer(c(s, NA)), c(paste0("se", k[[3L]], "xe"), NA)) &&
             identical(tablexp:::liste_guillemets(s), paste0("« se", k[[3L]], "xe »")))
  x <- refus(prep(roles = replace(ROLES, "sexe", s)))
  verifier(sprintf("colonne absente « se<%s>xe » : refus colonne_absente, colonne citée %s, message sur une ligne", k[[1L]], k[[3L]]),
           identical(x$motif, "colonne_absente") && isTRUE(contient(x, paste0("« se", k[[3L]], "xe »"))) &&
             !grepl(intToUtf8(k[[2L]]), conditionMessage(x), fixed = TRUE))
}
x <- refus(prep(roles = replace(ROLES, "id_contrat", "tete")))
verifier("colonne déclarée deux fois : refus colonne_declaree_deux_fois, message nomme colonne et rôles",
         identical(x$motif, "colonne_declaree_deux_fois") &&
           isTRUE(contient(x, "tete", "id_contrat", "id_tete")))
TYPES_KO <- list(
  "date en chaîne" = list(col = "naissance", val = as.character(BASE$naissance), role = "date_naissance"),
  "date POSIXct" = list(col = "entree", val = as.POSIXct(BASE$entree), role = "date_entree"),
  "date fractionnaire" = list(col = "sortie", val = BASE$sortie + 0.5, role = "date_sortie"),
  "date infinie" = list(col = "sortie", val = structure(c(1, 2, Inf, 3), class = "Date"), role = "date_sortie"),
  "date en nombre" = list(col = "naissance", val = as.numeric(BASE$naissance), role = "date_naissance"),
  "identifiant double non entier" = list(col = "contrat", val = c(1, 2.5, 3, 4), role = "id_contrat"),
  "identifiant facteur" = list(col = "tete", val = factor(BASE$tete), role = "id_tete"),
  "sexe entier" = list(col = "sexe", val = c(1L, 2L, 1L, 1L), role = "sexe"),
  "cause logique" = list(col = "cause", val = c(TRUE, FALSE, TRUE, TRUE), role = "cause_sortie"))
for (nom in names(TYPES_KO)) {
  cas <- TYPES_KO[[nom]]
  d <- BASE; d[[cas$col]] <- cas$val
  x <- refus(prep(d = d))
  verifier(sprintf("type incompatible (%s) : refus type_incompatible, message nomme rôle et colonne", nom),
           if (is.null(x)) "aucun refus" else if (!identical(x$motif, "type_incompatible")) x$motif
           else contient(x, cas$role, cas$col))
}
# Colonne et classe citées par citer() (#127, constat 2 et critère 3) : VT et
# U+2028 écrits <U+XXXX>, message sur une ligne, marqué UTF-8 ; colonne brute
# dans les details.
for (k in list(list("VT", 0x0B, "<U+000B>"), list("U+2028", 0x2028, "<U+2028>"))) {
  s_ <- intToUtf8(c(0x73, 0x65, k[[2L]], 0x78, 0x65))
  d <- BASE; names(d)[names(d) == "sexe"] <- s_; d[[s_]] <- structure(1:4, class = s_)
  x <- refus(prep(d = d, roles = replace(ROLES, "sexe", s_)))
  verifier(sprintf("type incompatible, colonne et classe « se<%s>xe » : type_incompatible, cités %s, une ligne, UTF-8", k[[1L]], k[[3L]]),
           if (is.null(x)) "aucun refus" else if (!identical(x$motif, "type_incompatible")) x$motif
           else if (!isTRUE(contient(x, paste0("colonne « se", k[[3L]], "xe »"), paste0("attendu, se", k[[3L]], "xe reçu"))))
             contient(x, paste0("colonne « se", k[[3L]], "xe »"), paste0("attendu, se", k[[3L]], "xe reçu"))
           else if (grepl(intToUtf8(k[[2L]]), conditionMessage(x), fixed = TRUE)) "caractère écrit en clair"
           else if (!identical(Encoding(conditionMessage(x)), "UTF-8")) "message non marqué UTF-8"
           else identical(x$details$colonne, s_))
}
# Chaîne d'encodage bytes en nom ou en classe de colonne (#128, extension de
# périmètre acceptée par le mainteneur le 05/11/2026, reliquat du critère 3 de
# #127) : refus type_incompatible, colonne et classe citées sous le repère,
# message sur une ligne, marqué UTF-8, colonne brute dans les details. Avant
# #128, `[[.data.frame`, dim() et is.factor() levaient l'erreur R « translating
# strings with "bytes" encoding is not allowed » (contre-épreuve : ce test
# échoue sur le code antérieur). Le data.frame est assemblé sans `[[<-` ni
# `$<-`, qui lèveraient la même erreur.
local({
  avec_sexe <- function(nom, valeur) {
    l <- unclass(BASE); l$sexe <- valeur; names(l)[names(l) == "sexe"] <- nom
    structure(l, class = "data.frame", row.names = seq_len(nrow(BASE)))
  }
  # Refus ou erreur R (une erreur R est rendue, non propagée : le test échoue
  # proprement sur le code antérieur).
  refus_ou_erreur <- function(expr) tryCatch({ force(expr); NULL }, error = function(e) e)
  une_ligne_utf8 <- function(x, fragments) {
    r <- contient(x, fragments)
    if (!isTRUE(r)) r
    else if (!identical(x$motif, "type_incompatible")) x$motif
    else if (grepl("[\n\v\f]", conditionMessage(x))) "message sur plusieurs lignes"
    else if (!identical(Encoding(conditionMessage(x)), "UTF-8")) "message non marqué UTF-8" else TRUE
  }
  x <- refus_ou_erreur(prep(d = avec_sexe("sexe", structure(1:4, class = OCTETS))))
  verifier("type incompatible, classe de colonne d'encodage bytes : type_incompatible, classe citée sous le repère, une ligne, UTF-8", {
    ok <- if (is.null(x)) "aucun refus" else if (!inherits(x, "refus_tablexp")) conditionMessage(x)
          else une_ligne_utf8(x, c("rôle « sexe », colonne « sexe »", "<chaîne d'encodage bytes> reçu"))
    if (isTRUE(ok)) identical(x$details$colonne, "sexe") else ok
  })
  x <- refus_ou_erreur(prep(d = avec_sexe(OCTETS, structure(1:4, class = "k")), roles = replace(ROLES, "sexe", OCTETS)))
  verifier("type incompatible, nom de colonne d'encodage bytes : type_incompatible, colonne citée sous le repère, une ligne, UTF-8", {
    ok <- if (is.null(x)) "aucun refus" else if (!inherits(x, "refus_tablexp")) conditionMessage(x)
          else une_ligne_utf8(x, c("rôle « sexe », colonne « <chaîne d'encodage bytes> »", "k reçu"))
    if (isTRUE(ok)) identical(x$details$colonne, OCTETS) else ok
  })
  # Colonne conforme sous un nom bytes : le type est jugé, non le nom (le refus
  # chaine_codage_bytes de la fiche vient plus tard, module rapport).
  verifier("nom de colonne d'encodage bytes, type conforme : controler_roles() ne lève rien et rend la recette",
           identical(tryCatch(tablexp:::controler_roles(avec_sexe(OCTETS, BASE$sexe), replace(ROLES, "sexe", OCTETS), "sexe"),
                              error = function(e) conditionMessage(e)),
                     tablexp:::deduire_recette(ROLES)))
})
# Classe d'encodage bytes en position quelconque de la classe d'une colonne de
# rôle ou des données (#150) : a_classe(x, "factor") est vrai pour
# c(<bytes>, "factor") et la suite lèverait l'erreur R « translating strings
# with "bytes" encoding is not allowed » ; is.data.frame() la lève pour des
# données de classe c(<bytes>, "data.frame"). Colonne : refus type_incompatible
# du module donnees (avant #150 : controler_roles() ne refusait rien, et
# construire_table() refusait type_non_canonique au module rapport). Données :
# refus donnees_mal_formees (avant #150 : erreur R). Témoins non bytes
# (c("autre", "factor"), c("autre", "data.frame")) acceptés. Contre-épreuve : ces
# tests échouent sur le code antérieur. Une erreur R est rendue, non propagée ;
# les data.frame sont assemblés sans `$<-`, qui lèverait la même erreur.
local({
  b <- "\xe9"; Encoding(b) <- "bytes"
  PLAN <- list(
    transition = VD, periode = PER, delai_declaration = 0,
    segmentation = "sexe",
    validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
    etapes = list(donnees = list(exclusions = character(0)),
                  exposition = list(convention = "plus_fine", par_annee = FALSE),
                  brut = list(estimateurs = "poisson", niveau = 0.95)))
  attrape <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r, error = function(e) e)
  avec_sexe <- function(classe) {
    l <- unclass(BASE)
    l$sexe <- structure(as.integer(factor(l$sexe)), levels = c("F", "H"), class = classe)
    structure(l, class = "data.frame", row.names = seq_len(nrow(BASE)))
  }
  avec_classe <- function(classe) structure(unclass(BASE), class = classe, row.names = seq_len(nrow(BASE)))
  chemins <- list(controler_roles = function(d) tablexp:::controler_roles(d, ROLES, "sexe"),
                  construire_table = function(d) construire_table(d, ROLES, PLAN))
  verdict <- function(x, motif, fragments) {
    if (is.null(x)) return("aucun refus levé")
    if (!inherits(x, "refus_tablexp")) return(sprintf("condition %s : %s", class(x)[1L], conditionMessage(x)))
    r <- contient(x, fragments)
    if (!isTRUE(r)) r
    else if (!identical(x$module, "donnees")) sprintf("module « %s »", x$module)
    else if (!identical(x$motif, motif)) sprintf("motif « %s »", x$motif)
    else if (grepl("[\n\v\f]", conditionMessage(x))) "message sur plusieurs lignes"
    else if (!identical(Encoding(conditionMessage(x)), "UTF-8")) "message non marqué UTF-8" else TRUE
  }
  for (cl in list(list(c(b, "factor"), "<chaîne d'encodage bytes>/factor"),
                  list(c("factor", b), "factor/<chaîne d'encodage bytes>")))
    for (k in names(chemins))
      verifier(sprintf("colonne sexe de classe %s : %s -> refus type_incompatible du module donnees, classe citée sous le repère, une ligne, UTF-8",
                       cl[[2L]], k),
               verdict(attrape(chemins[[k]](avec_sexe(cl[[1L]]))), "type_incompatible",
                       c("rôle « sexe », colonne « sexe »", paste0("attendu, ", cl[[2L]], " reçu"))))
  for (cl in list(list(c(b, "data.frame"), "<chaîne d'encodage bytes>/data.frame"),
                  list(c("data.frame", b), "data.frame/<chaîne d'encodage bytes>")))
    for (k in names(chemins)) {
      x <- attrape(chemins[[k]](avec_classe(cl[[1L]])))
      verifier(sprintf("données de classe %s : %s -> refus donnees_mal_formees du module donnees, classe citée sous le repère, une ligne, UTF-8",
                       cl[[2L]], k),
               verdict(x, "donnees_mal_formees",
                       paste0("Les données portent une classe d'encodage « bytes » (classe ", cl[[2L]], ")")))
      verifier(sprintf("données de classe %s : %s -> details$classe = la classe reçue", cl[[2L]], k),
               inherits(x, "refus_tablexp") && identical(x$details, list(classe = cl[[1L]])))
    }
  for (k in names(chemins)) {
    verifier(sprintf("colonne sexe de classe c(\"autre\", \"factor\") (sans encodage bytes) : %s ne refuse rien", k),
             is.null(attrape(chemins[[k]](avec_sexe(c("autre", "factor"))))))
    verifier(sprintf("données de classe c(\"autre\", \"data.frame\") (sans encodage bytes) : %s ne refuse rien", k),
             is.null(attrape(chemins[[k]](avec_classe(c("autre", "data.frame"))))))
  }
  # Même colonne dans table_reference() (type_conforme() y juge age, sexe, annee) :
  # refus table_colonne_mal_typee ; avant #150, anyNA() levait l'erreur R.
  for (cl in list(c(b, "factor"), c("factor", b))) {
    t <- structure(list(age = 0:1, sexe = structure(c(1L, 1L), levels = "H", class = cl), qx = c(0.1, 0.2)),
                   class = "data.frame", row.names = 1:2)
    verifier(sprintf("table_reference() : colonne sexe de classe %s -> refus table_colonne_mal_typee (pas une erreur R)",
                     paste(tablexp:::neutraliser_citation(cl), collapse = "/")),
             identical(verdict(attrape(table_reference(t, "t", "importee", "source de test")),
                               "table_colonne_mal_typee", "colonne(s) mal typée(s)"), TRUE))
  }
})
# Facteur mal formé en colonne de rôle (#342, F342 ; spécification
# d'actuary-approfondi, commentaire de #342, amendée par M573) : un seul
# prédicat, facteur_bien_forme() (niveaux character, codes integer, chaque
# code NA ou de 1 au nombre de niveaux), appelé par type_conforme() pour
# categorie et categorie_ou_entier. Refus type_incompatible du module donnees,
# partie « reçu » précisée, message et details exacts, par construire_table()
# (avec et sans exclusion sexe_manquant) et par type_conforme() (avant #342 :
# erreur R « malformed factor », appel as.character.factor(x), mesurée sur
# 7c800c0 pour chaque cas). Témoins : construction identique à la colonne
# character. Facteur à codes doubles : unserialize() d'une sérialisation ASCII
# dont l'en-tête 781 (INTSXP, objet, attributs) devient 782 (REALSXP).
# Littéraux non ASCII en \u00XX ; méthodes S3 de session dans globalenv(),
# retirées par on.exit(). Une erreur R est rendue, non propagée.
local({
  plan342 <- function(exclusions) list(
    transition = VD, periode = PER, delai_declaration = 0,
    segmentation = "sexe",
    validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
    etapes = list(donnees = list(exclusions = exclusions),
                  exposition = list(convention = "plus_fine", par_annee = FALSE),
                  brut = list(estimateurs = "poisson", niveau = 0.95)))
  attrape <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r, error = function(e) e)
  # Valeur de expr, ou la condition levée.
  valeur <- function(expr) tryCatch(expr, refus_tablexp = function(r) r, error = function(e) e)
  avec <- function(...) {
    l <- unclass(BASE); v <- list(...)
    for (n in names(v)) l[[n]] <- v[[n]]
    structure(l, class = "data.frame", row.names = seq_len(nrow(BASE)))
  }
  fac <- function(codes, niveaux, classe = "factor") {
    x <- codes; attr(x, "levels") <- niveaux; oldClass(x) <- classe; x
  }
  sans_niveaux <- function(classe = "factor") {
    x <- fac(c(2L, 1L, 2L, 2L), c("F", "H"), classe); attr(x, "levels") <- NULL; x
  }
  s <- rawToChar(serialize(fac(c(2L, 1L, 2L, 2L), c("F", "H")), NULL, ascii = TRUE))
  codes_doubles <- unserialize(charToRaw(sub("\n781\n", "\n782\n", s, fixed = TRUE)))
  verifier("#342 construction du facteur \u00e0 codes doubles : classe factor, codes de type double, niveaux F, H",
           identical(oldClass(codes_doubles), "factor") && identical(typeof(unclass(codes_doubles)), "double") &&
             identical(attr(codes_doubles, "levels", exact = TRUE), c("F", "H")))
  MF <- paste(" mal form\u00e9 (niveaux absents ou non character, ou code qui n'est ni NA ni un integer de 1 au",
              "nombre de niveaux)")
  partie <- function(role, colonne, attendu, recu)
    sprintf("r\u00f4le \u00ab %s \u00bb, colonne \u00ab %s \u00bb : %s attendu, %s re\u00e7u", role, colonne, attendu, recu)
  message_attendu <- function(...) paste0("Type incompatible : ", paste(c(...), collapse = " ; "), ".")
  CAT <- "character, factor"
  # Refus exact : module, motif, message, details.
  exact <- function(x, msg, details) {
    if (is.null(x)) "aucun refus lev\u00e9"
    else if (!inherits(x, "refus_tablexp")) sprintf("condition %s : %s", class(x)[1L], conditionMessage(x))
    else if (!identical(x$module, "donnees")) sprintf("module \u00ab %s \u00bb", x$module)
    else if (!identical(x$motif, "type_incompatible")) sprintf("motif \u00ab %s \u00bb", x$motif)
    else if (!identical(conditionMessage(x), msg)) paste("message :", conditionMessage(x))
    else if (!identical(x$details, details)) paste("details :", paste(deparse(x$details), collapse = ""))
    else TRUE
  }
  d_sexe <- list(role = "sexe", colonne = "sexe", type_attendu = CAT)
  m_sexe <- message_attendu(partie("sexe", "sexe", CAT, paste0("factor", MF)))
  m_cause <- message_attendu(partie("cause_sortie", "cause", CAT, paste0("factor", MF)))
  REFUSES <- list(
    list(nom = "sexe sans levels", d = list(sexe = sans_niveaux()), m = m_sexe, det = d_sexe),
    list(nom = "sexe de classe monf/factor sans levels", d = list(sexe = sans_niveaux(c("monf", "factor"))),
         m = message_attendu(partie("sexe", "sexe", CAT, paste0("monf/factor", MF))), det = d_sexe),
    list(nom = "sexe aux levels entiers (1:2)", d = list(sexe = fac(c(2L, 1L, 2L, 2L), 1:2)), m = m_sexe, det = d_sexe),
    list(nom = "sexe aux levels doubles", d = list(sexe = fac(c(2L, 1L, 2L, 2L), c(1, 2))), m = m_sexe, det = d_sexe),
    list(nom = "sexe aux levels eux-m\u00eames facteur", d = list(sexe = fac(c(2L, 1L, 2L, 2L), factor(c("F", "H")))),
         m = m_sexe, det = d_sexe),
    list(nom = "sexe, code 3 pour deux niveaux", d = list(sexe = fac(c(2L, 1L, 3L, 2L), c("F", "H"))), m = m_sexe, det = d_sexe),
    list(nom = "sexe, code 0", d = list(sexe = fac(c(2L, 1L, 0L, 2L), c("F", "H"))), m = m_sexe, det = d_sexe),
    list(nom = "sexe, code -1", d = list(sexe = fac(c(2L, 1L, -1L, 2L), c("F", "H"))), m = m_sexe, det = d_sexe),
    list(nom = "cause_sortie, code 4 pour trois niveaux",
         d = list(cause = fac(c(3L, 2L, 1L, 4L), c("deces", "en_cours", "rachat"))), m = m_cause,
         det = list(role = "cause_sortie", colonne = "cause", type_attendu = CAT)),
    list(nom = "sexe aux codes doubles (unserialize)", d = list(sexe = codes_doubles), m = m_sexe, det = d_sexe),
    list(nom = "sexe et cause_sortie mal form\u00e9s",
         d = list(sexe = sans_niveaux(), cause = fac(c(3L, 2L, 1L, 4L), c("deces", "en_cours", "rachat"))),
         m = message_attendu(partie("sexe", "sexe", CAT, paste0("factor", MF)),
                             partie("cause_sortie", "cause", CAT, paste0("factor", MF))),
         det = list(role = c("sexe", "cause_sortie"), colonne = c("sexe", "cause"), type_attendu = c(CAT, CAT))))
  for (cas in REFUSES) {
    d <- do.call(avec, cas$d)
    for (ex in list(character(0), "sexe_manquant"))
      verifier(sprintf("#342 %s : construire_table()%s -> refus type_incompatible, message et details exacts", cas$nom,
                       if (length(ex)) " avec exclusion sexe_manquant" else ""),
               exact(attrape(construire_table(d, ROLES, plan342(ex))), cas$m, cas$det))
    verifier(sprintf("#342 %s : type_conforme() -> FALSE pour categorie et categorie_ou_entier", cas$nom),
             all(vapply(cas$d, function(v) !tablexp:::type_conforme(v, "categorie") &&
                          !tablexp:::type_conforme(v, "categorie_ou_entier"), logical(1L))))
  }
  # Rôle segment (categorie_ou_entier) : refus par controler_roles(), partie
  # « reçu » précisée, type attendu de categorie_ou_entier.
  RS <- c(ROLES, segment = "seg")
  x <- attrape(tablexp:::controler_roles(avec(seg = fac(c(1L, 2L, 3L, 1L), c("a", "b"))), RS, "sexe"))
  verifier("#342 segment (categorie_ou_entier), code 3 pour deux niveaux : controler_roles() -> refus type_incompatible exact",
           exact(x, message_attendu(partie("segment", "seg", "character, factor, integer", paste0("factor", MF))),
                 list(role = "segment", colonne = "seg", type_attendu = "character, factor, integer")))
  verifier("#342 segment : facteur bien form\u00e9 et integer admis par controler_roles()",
           is.null(attrape(tablexp:::controler_roles(avec(seg = fac(c(1L, 2L, 2L, 1L), c("a", "b"))), RS, "sexe"))) &&
             is.null(attrape(tablexp:::controler_roles(avec(seg = c(1L, 2L, 2L, 1L)), RS, "sexe"))))
  # Rôle segment mal formé de bout en bout, par construire_table() : segment
  # dans la segmentation du plan et segment déclaré mais hors de la
  # segmentation (réserve 2 du visa d'actuary, étape (3)). Avant #342 (mesuré
  # sur 7c800c0 et dd541a6, les quatre combinaisons) : erreur R « malformed
  # factor », appel as.character.factor(x).
  SEG <- list(dans = c("sexe", "segment"), hors = "sexe")
  seg_mal <- list("code 3 pour deux niveaux" = fac(c(1L, 2L, 3L, 1L), c("a", "b")),
                  "codes doubles (unserialize)" = unserialize(charToRaw(sub("\n781\n", "\n782\n",
                    rawToChar(serialize(fac(c(1L, 2L, 1L, 1L), c("a", "b")), NULL, ascii = TRUE)), fixed = TRUE))))
  verifier("#342 segment aux codes doubles : classe factor, codes de type double 1, 2, 1, 1, niveaux a, b",
           identical(oldClass(seg_mal[[2L]]), "factor") && identical(typeof(unclass(seg_mal[[2L]])), "double") &&
             identical(attr(seg_mal[[2L]], "levels", exact = TRUE), c("a", "b")) &&
             identical(as.vector(unclass(seg_mal[[2L]])), c(1, 2, 1, 1)))
  for (k in names(seg_mal))
    for (z in names(SEG))
      verifier(sprintf("#342 segment %s, %s la segmentation du plan : construire_table() -> refus type_incompatible exact, pas une erreur R",
                       k, if (z == "dans") "dans" else "hors de"),
               exact(attrape(construire_table(avec(seg = seg_mal[[k]]), RS, modifyList(plan342(character(0)), list(segmentation = SEG[[z]])))),
                     message_attendu(partie("segment", "seg", "character, factor, integer", paste0("factor", MF))),
                     list(role = "segment", colonne = "seg", type_attendu = "character, factor, integer")))
  for (z in names(SEG))
    verifier(sprintf("#342 segment en facteur bien form\u00e9, %s la segmentation du plan : construit", if (z == "dans") "dans" else "hors de"),
             is.null(attrape(construire_table(avec(seg = fac(c(1L, 2L, 1L, 1L), c("a", "b"))), RS,
                                              modifyList(plan342(character(0)), list(segmentation = SEG[[z]]))))))
  # Partie « reçu » réservée aux facteurs mal formés des types categorie et
  # categorie_ou_entier : facteur (bien ou mal formé) pour id_tete, et integer
  # pour sexe, gardent leur seule classe.
  m_tete <- message_attendu(partie("id_tete", "tete", "character, integer, double entier fini", "factor"))
  d_tete <- list(role = "id_tete", colonne = "tete", type_attendu = "character, integer, double entier fini")
  for (k in list(list("bien form\u00e9", factor(BASE$tete)), list("sans levels", sans_niveaux())))
    verifier(sprintf("#342 id_tete en facteur %s : refus type_incompatible inchang\u00e9, \u00ab factor re\u00e7u \u00bb", k[[1L]]),
             exact(attrape(construire_table(avec(tete = k[[2L]]), ROLES, plan342(character(0)))), m_tete, d_tete))
  verifier("#342 sexe integer : refus type_incompatible inchang\u00e9, \u00ab integer re\u00e7u \u00bb",
           exact(attrape(construire_table(avec(sexe = c(1L, 2L, 1L, 1L)), ROLES, plan342(character(0)))),
                 message_attendu(partie("sexe", "sexe", CAT, "integer")), d_sexe))
  # Témoins : construits, brut identical() à la colonne character.
  brut_ref <- function(d, ex) construire_table(d, ROLES, plan342(ex))$etapes$brut$resultat
  ref <- brut_ref(BASE, character(0))
  TEMOINS <- list(
    "facteur nu" = factor(BASE$sexe),
    "structure() aux codes doubles (convertis en integer)" = structure(c(2, 1, 2, 2), class = "factor", levels = c("F", "H")),
    "facteur ordonn\u00e9" = factor(BASE$sexe, ordered = TRUE),
    "sous-classe monf/factor bien form\u00e9e" = fac(c(2L, 1L, 2L, 2L), c("F", "H"), c("monf", "factor")),
    "levels nomm\u00e9s" = fac(c(2L, 1L, 2L, 2L), c(a = "F", b = "H")),
    "niveau inutilis\u00e9" = factor(BASE$sexe, levels = c("F", "H", "X")))
  for (k in names(TEMOINS))
    for (ex in list(character(0), "sexe_manquant"))
      verifier(sprintf("#342 t\u00e9moin %s%s : construit, brut identical() \u00e0 la colonne character", k,
                       if (length(ex)) " (exclusion sexe_manquant)" else ""), {
        r <- valeur(brut_ref(avec(sexe = TEMOINS[[k]]), ex))
        if (inherits(r, "condition")) conditionMessage(r) else identical(r, ref)
      })
  verifier("#342 t\u00e9moin structure() : codes de type integer (le facteur \u00e0 codes doubles ne se construit pas ainsi)",
           is.integer(unclass(TEMOINS[[2L]])))
  b_na <- BASE; b_na$sexe[2L] <- NA
  ref_na <- brut_ref(b_na, "sexe_manquant")
  for (k in list(list("code NA", fac(c(2L, NA, 2L, 2L), c("F", "H"))),
                 list("niveau NA", factor(c("H", NA, "H", "H"), levels = c("F", "H", NA), exclude = NULL)))) {
    verifier(sprintf("#342 t\u00e9moin %s sans exclusion : refus ligne_invalide (sexe_manquant), inchang\u00e9", k[[1L]]), {
      x <- attrape(construire_table(avec(sexe = k[[2L]]), ROLES, plan342(character(0))))
      inherits(x, "refus_tablexp") && identical(x$motif, "ligne_invalide") &&
        identical(x$details$lignes, list(sexe_manquant = 2L))
    })
    verifier(sprintf("#342 t\u00e9moin %s avec exclusion sexe_manquant : construit, brut identical() \u00e0 la colonne character", k[[1L]]), {
      r <- valeur(brut_ref(avec(sexe = k[[2L]]), "sexe_manquant"))
      if (inherits(r, "condition")) conditionMessage(r) else identical(r, ref_na)
    })
  }
  verifier("#342 t\u00e9moin niveaux r\u00e9p\u00e9t\u00e9s (H, H) : construit (hors p\u00e9rim\u00e8tre)",
           is.null(attrape(construire_table(avec(sexe = fac(c(2L, 1L, 2L, 2L), c("H", "H"))), ROLES, plan342(character(0))))))
  # Prédicat lu sans dispatch : méthodes de session qui lèvent une erreur.
  m342 <- list(levels.k342 = function(x) stop("dispatch levels"), length.k342 = function(x) stop("dispatch length"),
               `[.k342` = function(x, ...) stop("dispatch ["), Ops.k342 = function(e1, e2) stop("dispatch Ops"),
               is.na.k342 = function(x) stop("dispatch is.na"))
  for (n in names(m342)) assign(n, m342[[n]], envir = globalenv())
  on.exit(rm(list = names(m342), envir = globalenv()))
  bon <- fac(c(2L, 1L, 2L, 2L), c("F", "H"), c("k342", "factor"))
  mauvais <- fac(c(2L, 1L, 3L, 2L), c("F", "H"), c("k342", "factor"))
  verifier("#342 classe k342/factor aux m\u00e9thodes levels, length, [, Ops, is.na qui l\u00e8vent : facteur_bien_forme() rend TRUE / FALSE sans erreur",
           identical(tryCatch(c(tablexp:::facteur_bien_forme(bon), tablexp:::facteur_bien_forme(mauvais)),
                              error = function(e) conditionMessage(e)), c(TRUE, FALSE)))
  verifier("#342 classe k342/factor mal form\u00e9e : controler_roles() -> refus type_incompatible exact, sans erreur R",
           exact(attrape(tablexp:::controler_roles(avec(sexe = mauvais), ROLES, "sexe")),
                 message_attendu(partie("sexe", "sexe", CAT, paste0("k342/factor", MF))), d_sexe))
  # Même prédicat pour la colonne sexe d'une table de référence (type_conforme()
  # categorie) : refus table_colonne_mal_typee (avant #342 : erreur R
  # « malformed factor »).
  tr <- function(sx) structure(list(age = 0:1, sexe = sx, qx = c(0.1, 0.2)), class = "data.frame", row.names = 1:2)
  for (k in list(list("code 2 pour un niveau", fac(c(1L, 2L), "H")),
                 list("codes doubles", unserialize(charToRaw(sub("\n781\n", "\n782\n",
                   rawToChar(serialize(fac(c(1L, 1L), "H"), NULL, ascii = TRUE)), fixed = TRUE))))))
    verifier(sprintf("#342 table_reference(), sexe en facteur mal form\u00e9 (%s) : refus table_colonne_mal_typee, details colonne sexe", k[[1L]]), {
      x <- attrape(table_reference(tr(k[[2L]]), "t", "importee", "source de test"))
      inherits(x, "refus_tablexp") && identical(x$motif, "table_colonne_mal_typee") &&
        identical(x$details, list(colonne = "sexe"))
    })
  verifier("#342 table_reference(), sexe en facteur bien form\u00e9 : admis",
           is.null(attrape(table_reference(tr(fac(c(1L, 1L), "H")), "t", "importee", "source de test"))))
  # Texte du refus (#356, spécification d'actuary, commentaire 7124476603) : le
  # type attendu de sexe est « chaîne ou facteur bien formé » (avant #356 :
  # « chaîne », faux pour un facteur bien formé, admis). Message écrit à la main.
  verifier("#356 table_reference(), sexe en facteur mal form\u00e9 : texte exact du refus table_colonne_mal_typee, module donnees", {
    x <- attrape(table_reference(tr(fac(c(1L, 2L), "H")), "t", "importee", "source de test"))
    inherits(x, "refus_tablexp") && identical(x$motif, "table_colonne_mal_typee") && identical(x$module, "donnees") &&
      identical(conditionMessage(x),
                paste0("Table \u00ab t \u00bb : colonne(s) mal typ\u00e9e(s), munie(s) d'une dimension, hors de la plage des ",
                       "entiers ou avec valeur manquante \u00ab sexe \u00bb (chaque colonne est un vecteur sans dimension ; ",
                       "age : entier >= 0 ; annee : entier ; generation : entier ; ",
                       "sexe : cha\u00eene ou facteur bien form\u00e9 ; qx : double ; lx : nombre ; ",
                       "un entier est au plus \u00e9gal \u00e0 2147483647 en valeur absolue)."))
  })
})
verifier("#342 les m\u00e9thodes de session sont retir\u00e9es de globalenv()",
         !any(c("levels.k342", "length.k342", "[.k342", "Ops.k342", "is.na.k342") %in% ls(globalenv(), all.names = TRUE)))
# Décomptes de lignes des données (#312) : nrow() (avec dispatch), noms de
# lignes (.row_names_info(, 2L)) et nombre de lignes de chaque colonne, toutes
# les colonnes, doivent concorder ; sinon refus donnees_mal_formees de
# controler_roles(), avant toute étape, sans avertissement R (avant #312 :
# objet construit sous avertissements de recyclage, erreur R, base_vide au
# diagnostic faux ou ligne_invalide au diagnostic faux ; mesuré sur 8d9ef92).
# Messages attendus écrits à la main (gabarit de la spécification d'actuary,
# #312) ; littéraux non ASCII en \u00XX ; méthodes S3 définies dans globalenv()
# (trouvées par le dispatch) puis retirées. Une erreur R est rendue, non propagée.
local({
  PLAN <- list(
    transition = VD, periode = PER, delai_declaration = 0,
    segmentation = "sexe",
    validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
    etapes = list(donnees = list(exclusions = character(0)),
                  exposition = list(convention = "plus_fine", par_annee = FALSE),
                  brut = list(estimateurs = "poisson", niveau = 0.95)))
  m312 <- list(dim.k312moins = function(x) c(.row_names_info(x, 2L) - 1L, length(unclass(x))),
               dim.k312plus = function(x) c(.row_names_info(x, 2L) + 1L, length(unclass(x))),
               dim.k312cols = function(x) c(.row_names_info(x, 2L), length(unclass(x)) + 1L),
               dim.k312null = function(x) NULL,
               length.k312fac = function(x) length(unclass(x)) + 1L,
               length.k312na = function(x) NA_integer_,
               length.k312abc = function(x) "abc",
               length.k312l2 = function(x) c(4L, 4L))
  for (n in names(m312)) assign(n, m312[[n]], envir = globalenv())
  on.exit(rm(list = names(m312), envir = globalenv()))
  attrape <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r, error = function(e) e)
  # Nombre d'avertissements R levés par expr (refus et erreur rattrapés).
  avertissements <- function(expr) {
    n <- 0L
    withCallingHandlers(attrape(expr), warning = function(w) { n <<- n + 1L; invokeRestart("muffleWarning") })
    n
  }
  chemins <- list(controler_roles = function(d) tablexp:::controler_roles(d, ROLES, "sexe"),
                  construire_table = function(d) construire_table(d, ROLES, PLAN))
  avec_rn <- function(d, m) { attr(d, "row.names") <- m; d }
  col_courte <- function(d, nom) { l <- unclass(d); l[[nom]] <- l[[nom]][-1L]; structure(l, class = "data.frame", row.names = 1:4) }
  avec_col <- function(nom, v) { l <- unclass(BASE); l[[nom]] <- v; structure(l, class = "data.frame", row.names = 1:4) }
  PREFIXE <- "Les donn\u00e9es sont un data.frame mal form\u00e9 : nrow(), les noms de lignes et les colonnes n'y donnent pas un m\u00eame nombre de lignes ("
  SUFFIXE <- "). Le moteur ne choisit pas entre ces d\u00e9comptes, et ne les corrige pas : passer un data.frame dont nrow(), les noms de lignes et chaque colonne comptent le m\u00eame nombre de lignes."
  col8 <- function(k) paste0("colonne \u00ab ", c("contrat", "tete", "sexe", "naissance", "entree", "sortie", "cause", "autre_colonne"), " \u00bb : ", k, collapse = " ; ")
  cas <- list(
    list("(1) dim() d'une ligne de moins", structure(BASE, class = c("k312moins", "data.frame")),
         "noms de lignes : 4 ; nrow() : 3, classe k312moins/data.frame",
         list(classe = c("k312moins", "data.frame"), lignes = 4L, nrow = 3L, colonne = character(0), position = integer(0), lignes_colonne = numeric(0))),
    list("(2) dim() d'une ligne de plus", structure(BASE, class = c("k312plus", "data.frame")),
         "noms de lignes : 4 ; nrow() : 5, classe k312plus/data.frame",
         list(classe = c("k312plus", "data.frame"), lignes = 4L, nrow = 5L, colonne = character(0), position = integer(0), lignes_colonne = numeric(0))),
    list("(3) noms de lignes n + 1", avec_rn(BASE, c(NA_integer_, -5L)),
         paste0("noms de lignes : 5 ; nrow() : 5 ; ", col8(4L)),
         list(classe = "data.frame", lignes = 5L, nrow = 5L, colonne = names(BASE), position = 1:8, lignes_colonne = rep(4, 8))),
    list("(4) noms de lignes n - 1", avec_rn(BASE, c(NA_integer_, -3L)),
         paste0("noms de lignes : 3 ; nrow() : 3 ; ", col8(4L)),
         list(classe = "data.frame", lignes = 3L, nrow = 3L, colonne = names(BASE), position = 1:8, lignes_colonne = rep(4, 8))),
    list("(5) colonne de r\u00f4le de n - 1 valeurs (sexe)", col_courte(BASE, "sexe"),
         "noms de lignes : 4 ; nrow() : 4 ; colonne \u00ab sexe \u00bb : 3",
         list(classe = "data.frame", lignes = 4L, nrow = 4L, colonne = "sexe", position = 3L, lignes_colonne = 3)),
    list("(7) noms de lignes c(NA, NA)", avec_rn(BASE, c(NA_integer_, NA_integer_)),
         "noms de lignes : illisibles ; nrow() : illisible (type \u00ab integer \u00bb, longueur 1)",
         list(classe = "data.frame", lignes = NA_integer_, nrow = NA_integer_, colonne = character(0), position = integer(0), lignes_colonne = numeric(0))),
    list("(8) dim() qui rend NULL", structure(BASE, class = c("k312null", "data.frame")),
         "noms de lignes : 4 ; nrow() : illisible (type \u00ab NULL \u00bb, longueur 0)",
         list(classe = c("k312null", "data.frame"), lignes = 4L, nrow = NA_integer_, colonne = character(0), position = integer(0), lignes_colonne = numeric(0))),
    list("(9) attribut row.names absent", avec_rn(BASE, NULL),
         paste0("noms de lignes : 0 ; nrow() : 0 ; ", col8(4L)),
         list(classe = "data.frame", lignes = 0L, nrow = 0L, colonne = names(BASE), position = 1:8, lignes_colonne = rep(4, 8))),
    list("(10) colonne hors r\u00f4le de n - 1 valeurs", col_courte(BASE, "autre_colonne"),
         "noms de lignes : 4 ; nrow() : 4 ; colonne \u00ab autre_colonne \u00bb : 3",
         list(classe = "data.frame", lignes = 4L, nrow = 4L, colonne = "autre_colonne", position = 8L, lignes_colonne = 3)))
  for (c1 in cas) for (k in names(chemins)) {
    x <- attrape(chemins[[k]](c1[[2L]]))
    avertissements(chemins[[k]](c1[[2L]]))  # amorce : premier appel sous la locale C (chargement paresseux)
    verifier(sprintf("#312 %s : %s -> refus donnees_mal_formees du module donnees, message attendu, une ligne UTF-8 valide, details \u00e0 six cl\u00e9s, 0 avertissement R", c1[[1L]], k), {
      if (is.null(x)) "aucun refus"
      else if (!inherits(x, "refus_tablexp")) sprintf("condition %s : %s", class(x)[1L], conditionMessage(x))
      else if (!identical(x$module, "donnees") || !identical(x$motif, "donnees_mal_formees")) sprintf("%s / %s", x$module, x$motif)
      else if (!identical(conditionMessage(x), paste0(PREFIXE, c1[[3L]], SUFFIXE))) paste("message :", conditionMessage(x))
      else if (grepl("[\n\v\f]", conditionMessage(x)) || !validUTF8(conditionMessage(x)) ||
               !identical(Encoding(conditionMessage(x)), "UTF-8")) "message sur plusieurs lignes ou non UTF-8"
      else if (!identical(x$details, c1[[4L]])) paste("details :", paste(deparse(x$details), collapse = " "))
      else if (avertissements(chemins[[k]](c1[[2L]])) != 0L) "avertissement R"
      else TRUE
    })
  }
  verifier("#312 : onze colonnes dont les noms de lignes comptent une ligne de plus : dix colonnes cit\u00e9es puis \u00ab et 1 autre(s) colonne(s) \u00bb ; details$colonne et position sans plafond", {
    l <- stats::setNames(rep(list(1:4), 11L), sprintf("v%02d", 1:11))
    x <- attrape(tablexp:::controler_roles(structure(l, class = "data.frame", row.names = 1:5), ROLES, "sexe"))
    if (!inherits(x, "refus_tablexp")) return("aucun refus")
    identical(x$motif, "donnees_mal_formees") &&
      grepl(paste0("colonne \u00ab v10 \u00bb : 4 ; et 1 autre(s) colonne(s)", SUFFIXE), conditionMessage(x), fixed = TRUE) &&
      !grepl("v11", conditionMessage(x), fixed = TRUE) &&
      identical(x$details$colonne, sprintf("v%02d", 1:11)) && identical(x$details$position, 1:11)
  })
  verifier("#312 : colonnes sans nom, noms de lignes discordants : refus donnees_mal_formees (pas d'erreur R), colonne de nom vide cit\u00e9e, position 2", {
    d <- structure(list(1:3, 1:2), class = "data.frame", row.names = 1:3)
    x <- attrape(tablexp:::controler_roles(d, ROLES, "sexe"))
    inherits(x, "refus_tablexp") && identical(x$motif, "donnees_mal_formees") &&
      grepl("colonne \u00ab  \u00bb : 2", conditionMessage(x), fixed = TRUE) &&
      identical(x$details$colonne, "") && identical(x$details$position, 2L)
  })
  # Décompte de colonne illisible (reprise de #312, audit léger) : la méthode
  # length() d'une colonne de classe liste rend NA, du texte ou deux valeurs ;
  # le décompte n'est retenu que s'il est lisible (jugé avant toute conversion),
  # sinon la colonne est discordante : refus donnees_mal_formees au fragment
  # « illisible (type, longueur) », lignes_colonne NA (avant : erreur R de
  # vapply() ou colonne tenue pour concordante ; mesuré sur 17b601e1).
  for (c1 in list(list("length() rend NA", "k312na", "integer", 1L), list("length() rend \"abc\"", "k312abc", "character", 1L),
                  list("length() rend deux valeurs", "k312l2", "integer", 2L)))
    for (k in names(chemins)) {
      l <- unclass(BASE); l$l <- structure(list(1, 2, 3, 4), class = c1[[2L]])
      d <- structure(l, class = "data.frame", row.names = 1:4)
      x <- attrape(chemins[[k]](d))
      avertissements(chemins[[k]](d))
      verifier(sprintf("#312 colonne de classe liste dont %s : %s -> refus donnees_mal_formees, fragment \u00ab l \u00bb : illisible (type %s, longueur %d), lignes_colonne NA, 0 avertissement R", c1[[1L]], k, c1[[3L]], c1[[4L]]), {
        if (is.null(x)) "aucun refus"
        else if (!inherits(x, "refus_tablexp")) sprintf("condition %s : %s", class(x)[1L], conditionMessage(x))
        else if (!identical(x$motif, "donnees_mal_formees")) x$motif
        else if (!identical(conditionMessage(x), paste0(PREFIXE, "noms de lignes : 4 ; nrow() : 4 ; colonne \u00ab l \u00bb : illisible (type \u00ab ",
                                                         c1[[3L]], " \u00bb, longueur ", c1[[4L]], ")", SUFFIXE))) paste("message :", conditionMessage(x))
        else if (!identical(x$details, list(classe = "data.frame", lignes = 4L, nrow = 4L, colonne = "l", position = 9L,
                                            lignes_colonne = NA_real_))) paste("details :", paste(deparse(x$details), collapse = " "))
        else if (avertissements(chemins[[k]](d)) != 0L) "avertissement R"
        else TRUE
      })
    }
  # Objet classé « data.frame » qui n'est pas une liste (environnement, vecteur
  # de caractères) : refus du message « pas un data.frame », avant la lecture
  # des colonnes (avant : erreur R de unclass() ou refus aux colonnes absurdes ;
  # mesuré sur 17b601e1).
  e312 <- new.env(); class(e312) <- "data.frame"
  for (c1 in list(list("environnement", e312), list("vecteur de caract\u00e8res", structure(letters[1:4], class = "data.frame"))))
    for (k in names(chemins)) {
      x <- attrape(chemins[[k]](c1[[2L]]))
      avertissements(chemins[[k]](c1[[2L]]))
      verifier(sprintf("#312 %s de classe data.frame : %s -> refus donnees_mal_formees au message existant (pas un data.frame), details$classe, 0 avertissement R", c1[[1L]], k), {
        if (is.null(x)) "aucun refus"
        else if (!inherits(x, "refus_tablexp")) sprintf("condition %s : %s", class(x)[1L], conditionMessage(x))
        else if (!identical(x$motif, "donnees_mal_formees") || !identical(x$module, "donnees")) sprintf("%s / %s", x$module, x$motif)
        else if (!identical(conditionMessage(x), "Les donn\u00e9es doivent \u00eatre un data.frame (le moteur ne lit pas de fichier).")) conditionMessage(x)
        else if (!identical(x$details, list(classe = "data.frame"))) "details"
        else if (avertissements(chemins[[k]](c1[[2L]])) != 0L) "avertissement R"
        else TRUE
      })
    }
  # Entrées bien formées, à colonne hors rôle d'un type objet : admises, mêmes
  # empreintes des données et même estimation brute que le témoin ; le cas dim()
  # qui ne ment que sur les colonnes reste admis (le décompte des colonnes n'est
  # pas lu) ; base vide bien formée : base_vide ; colonne de rôle de classe
  # factorielle à méthode length() qui ment : admise (le vecteur compte n
  # valeurs). La colonne de classe bytes se construit sans `$<-`.
  b <- "\xe9"; Encoding(b) <- "bytes"
  X0 <- construire_table(BASE, ROLES, PLAN)
  bien <- list(
    list("colonne hors r\u00f4le POSIXlt", avec_col("autre_colonne", as.POSIXlt(as.Date("2016-01-01") + 0:3))),
    list("colonne hors r\u00f4le matrice n x 2", avec_col("autre_colonne", matrix(1:8, 4L, 2L))),
    list("colonne hors r\u00f4le data.frame", avec_col("autre_colonne", structure(list(a = 1:4, b = 4:1), class = "data.frame", row.names = 1:4))),
    list("colonne hors r\u00f4le liste", avec_col("autre_colonne", list(1, 2, 3, 4))),
    list("colonne hors r\u00f4le I(liste)", avec_col("autre_colonne", I(list(1, 2, 3, 4)))),
    list("colonne hors r\u00f4le facteur", avec_col("autre_colonne", factor(c("a", "b", "a", "b")))),
    list("colonne hors r\u00f4le POSIXct", avec_col("autre_colonne", as.POSIXct(as.Date("2016-01-01") + 0:3))),
    list("colonne hors r\u00f4le de classe bytes (n valeurs)", avec_col("autre_colonne", structure(1:4, class = b))),
    list("dim() qui ment sur le nombre de colonnes", structure(BASE, class = c("k312cols", "data.frame"))),
    list("data.frame sans autre colonne", BASE[setdiff(names(BASE), "autre_colonne")]))
  for (c1 in bien) {
    verifier(sprintf("#312 %s : admis par controler_roles() et construire_table(), empreinte des donn\u00e9es et estimation brute du t\u00e9moin, 0 avertissement R", c1[[1L]]), {
      r <- attrape(chemins$controler_roles(c1[[2L]]))
      x <- tryCatch(construire_table(c1[[2L]], ROLES, PLAN), error = function(e) e)
      if (!is.null(r)) sprintf("controler_roles : %s", conditionMessage(r))
      else if (inherits(x, "error")) sprintf("construire_table : %s", conditionMessage(x))
      else if (!identical(x$fiche$empreintes$donnees, X0$fiche$empreintes$donnees)) "empreinte des donn\u00e9es diff\u00e9rente"
      else if (!identical(x$etapes$brut$resultat, X0$etapes$brut$resultat)) "estimation brute diff\u00e9rente"
      else if (avertissements(construire_table(c1[[2L]], ROLES, PLAN)) != 0L) "avertissement R"
      else TRUE
    })
  }
  verifier("#312 base vide bien form\u00e9e (BASE[0, ]) : refus base_vide, inchang\u00e9 (noms de lignes, nrow() et colonnes \u00e0 0)", {
    x <- attrape(construire_table(BASE[0L, ], ROLES, PLAN))
    inherits(x, "refus_tablexp") && identical(x$module, "donnees") && identical(x$motif, "base_vide")
  })
  verifier("#312 colonne de r\u00f4le sexe de classe c(\"k312fac\", \"factor\") \u00e0 m\u00e9thode length() qui ajoute 1 : admise par controler_roles() et construire_table(), 0 avertissement R (le vecteur compte n valeurs)", {
    l <- unclass(BASE)
    l$sexe <- structure(as.integer(factor(l$sexe)), levels = c("F", "H"), class = c("k312fac", "factor"))
    d <- structure(l, class = "data.frame", row.names = 1:4)
    is.null(attrape(chemins$controler_roles(d))) && is.null(attrape(chemins$construire_table(d))) &&
      avertissements(chemins$construire_table(d)) == 0L
  })
})
# Extraction des lignes conservées sous une exclusion (#319 ; réserve R1 de la
# spécification de #312) : preparer_donnees() extrait par `[` avec dispatch sur
# la classe de l'entrée ; une méthode qui rend un nombre de lignes différent de
# celui des numéros conservés fait refuser donnees_mal_formees (message propre,
# details classe, lignes, attendu), avant toute étape et sans avertissement R
# (avant #319 : objet construit sans signal, calculé sur d'autres lignes que
# celles de la fiche, empreinte des données identique à celle du témoin ;
# mesuré sur 101419a). Une méthode `[` correcte reste respectée telle quelle :
# lignes_conservees est ce qu'elle rend (classe, attributs, noms de lignes),
# les autres grandeurs celles du témoin (un `[.data.frame` appelé sans dispatch
# aurait remplacé ses noms de lignes et ses attributs : piste (a) écartée sur
# mesure). Sans exclusion, `[` n'est pas appelée. Méthodes S3 définies dans
# globalenv() puis retirées ; littéraux non ASCII en \u00XX.
local({
  # r avec la colonne `nom` remplacée par f(colonne) ; classe, noms de lignes et autres attributs conservés.
  # Classe d'encodage « bytes » posée par la méthode k319byt (position de valeur, intacte en toute locale).
  CLASSE_BYTES <- "autre\xe9"; Encoding(CLASSE_BYTES) <- "bytes"
  modifiee <- function(r, nom, f) { cl <- class(r); r <- unclass(r); r[[nom]] <- f(r[[nom]]); class(r) <- cl; r }
  m319 <- list(
    `[.k319moins` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); cl <- class(r); class(r) <- "data.frame"; r <- r[-1L, , drop = FALSE]; class(r) <- cl; r },
    `[.k319plus` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); cl <- class(r); class(r) <- "data.frame"; r <- rbind(r, r[1L, ]); class(r) <- cl; r },
    `[.k319na` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); attr(r, "row.names") <- c(NA_integer_, NA_integer_); r },
    `[.k319sub` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); cl <- class(r); class(r) <- "data.frame"
      r <- r[c(2L, 2:.row_names_info(r, 2L)), , drop = FALSE]; class(r) <- cl; r },
    `[.k319perm` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); cl <- class(r); class(r) <- "data.frame"
      r <- r[rev(seq_len(.row_names_info(r, 2L))), , drop = FALSE]; class(r) <- cl; r },
    `[.k319dl` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); cl <- class(r); class(r) <- "data.frame"
      r[] <- lapply(r, function(v) if (is.factor(v)) droplevels(v) else v); class(r) <- cl; r },
    `[.k319ok` = function(x, i, j, ..., drop = TRUE) NextMethod(),
    `[.k319reset` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); attr(r, "row.names") <- seq_len(.row_names_info(r, 2L)); attr(r, "histo") <- "extrait"; r },
    # Reprise de #319 (constats M1 et M2 de la validation d'actuary) : forme du résultat, décompte des colonnes.
    `[.k319cl0` = function(x, i, j, ..., drop = TRUE) { r <- NextMethod(); class(r) <- NULL; r },
    `[.k319cla` = function(x, i, j, ..., drop = TRUE) { r <- NextMethod(); class(r) <- "autre"; r },
    `[.k319atom` = function(x, i, j, ..., drop = TRUE) {
      r <- seq_len(.row_names_info(NextMethod(), 2L)); class(r) <- "data.frame"; r },
    `[.k319nul` = function(x, i, j, ..., drop = TRUE) NULL,
    `[.k319byt` = function(x, i, j, ..., drop = TRUE) { r <- NextMethod(); class(r) <- CLASSE_BYTES; r },
    `[.k319hrc` = function(x, i, j, ..., drop = TRUE) modifiee(NextMethod(), "autre_colonne", function(v) v[-1L]),
    `[.k319hrl` = function(x, i, j, ..., drop = TRUE) modifiee(NextMethod(), "autre_colonne", function(v) c(v, v[1L])),
    `[.k319hrm` = function(x, i, j, ..., drop = TRUE) modifiee(NextMethod(), "autre_colonne", function(v) matrix(v[-1L], ncol = 1L)),
    `[.k319hrd` = function(x, i, j, ..., drop = TRUE) modifiee(NextMethod(), "autre_colonne", function(v) data.frame(a = v[-1L])),
    `[.k319rol` = function(x, i, j, ..., drop = TRUE) modifiee(NextMethod(), "sortie", function(v) v[-1L]),
    `[.k319tout` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); cl <- class(r); r <- unclass(r); r[] <- lapply(r, function(v) v[-1L]); class(r) <- cl; r },
    # Message de la cause « colonne » sous un data.frame ordinaire : méthode `[` de colonne qui rend une valeur de moins.
    `[.k319col` = function(x, i, ...) structure(unclass(x)[i][-1L], class = oldClass(x)),
    # Colonne de rôle dont `[` dépend du signe de l'indice (`[.data.frame` extrait avec -exclues, le contrôle (3) relit avec numeros).
    `[.k319neg` = function(x, i, ...) { r <- NextMethod(); if (all(i < 0)) r <- rev(r); r },
    # Colonne dont `[` rend NULL : retirée sans signal par `[.data.frame` (contrôle (1 bis)).
    `[.k319cnul` = function(x, i, ...) NULL,
    # Colonne dont `[` rend 0 valeur (élément non NULL, de décompte 0).
    `[.k319zero` = function(x, i, ...) unclass(x)[0L],
    # Méthodes d'entrée qui rendent une colonne renommée, ajoutée, ou les colonnes dans l'ordre inverse.
    `[.k319ren` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); nm <- names(r); nm[nm == "autre_colonne"] <- "renomme"; names(r) <- nm; r },
    # Renommée en nom vide, ou en NA : colonne en trop sans nom (compte « N colonne(s) sans nom »).
    `[.k319vid` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); nm <- names(r); nm[nm == "autre_colonne"] <- ""; names(r) <- nm; r },
    `[.k319nan` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); nm <- names(r); nm[nm == "autre_colonne"] <- NA_character_; names(r) <- nm; r },
    `[.k319dr12` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); cl <- class(r); class(r) <- "data.frame"; r <- r[1:8]; class(r) <- cl; r },
    `[.k319add` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); cl <- class(r); class(r) <- "data.frame"; r$extra <- seq_len(.row_names_info(r, 2L)); class(r) <- cl; r },
    `[.k319ord` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); cl <- class(r); class(r) <- "data.frame"; r <- r[rev(seq_along(r))]; class(r) <- cl; r },
    # Réserves 2 et 3 d'actuary : méthode qui rend c("autre", "data.frame") et retire l'attribut non essentiel « histo ».
    `[.k319qd` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); class(r) <- c("autre", "data.frame"); attr(r, "histo") <- NULL; r })
  for (n in names(m319)) assign(n, m319[[n]], envir = globalenv())
  on.exit(rm(list = names(m319), envir = globalenv()))
  attrape <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r, error = function(e) e)
  avertissements <- function(expr) {
    n <- 0L
    withCallingHandlers(attrape(expr), warning = function(w) { n <<- n + 1L; invokeRestart("muffleWarning") })
    n
  }
  PLAN <- list(
    transition = VD, periode = PER, delai_declaration = 0,
    segmentation = "sexe",
    validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
    etapes = list(donnees = list(exclusions = "entree_manquante"),
                  exposition = list(convention = "plus_fine", par_annee = FALSE),
                  brut = list(estimateurs = "poisson", niveau = 0.95)))
  PLAN0 <- PLAN; PLAN0$etapes$donnees$exclusions <- character(0)
  B1 <- BASE; B1$entree[2L] <- as.Date(NA)  # une ligne exclue (entree_manquante) : 3 lignes conserv\u00e9es
  classee <- function(d, k) structure(d, class = c(k, "data.frame"))
  X0 <- construire_table(B1, ROLES, PLAN)
  chemins <- list(prep = function(d) prep(d, exclusions = "entree_manquante"),
                  construire_table = function(d) construire_table(d, ROLES, PLAN))
  verifier("#319 t\u00e9moin : data.frame sans classe, une ligne exclue : 3 lignes conserv\u00e9es, numeros 1, 3, 4 (lignes_conservees de 3 lignes, noms de lignes 1, 3, 4)", {
    lc <- X0$etapes$donnees$resultat$lignes_conservees
    identical(X0$etapes$donnees$resultat$numeros_conserves, c(1L, 3L, 4L)) && identical(.row_names_info(lc, 2L), 3L) &&
      identical(attr(lc, "row.names"), c(1L, 3L, 4L))
  })
  PREF <- "Les lignes conserv\u00e9es, extraites des donn\u00e9es par la m\u00e9thode \u00ab [ \u00bb de la classe "
  SUFF <- " : le moteur ne corrige pas une extraction fausse ; passer un data.frame dont la m\u00e9thode \u00ab [ \u00bb rend exactement les lignes demand\u00e9es (ou qui n'a pas de m\u00e9thode \u00ab [ \u00bb propre)."
  cas <- list(
    list("m\u00e9thode qui rend une ligne de moins (cas de la r\u00e9serve R1 de #312)", "k319moins",
         "k319moins/data.frame, comptent 2 ligne(s) au lieu de 3", 2L, character(0), "1"),
    list("m\u00e9thode qui rend une ligne de plus", "k319plus",
         "k319plus/data.frame, comptent 4 ligne(s) au lieu de 3", 4L, character(0), "1"),
    list("m\u00e9thode qui rend des noms de lignes illisibles (NA)", "k319na",
         "k319na/data.frame, comptent un nombre de lignes illisible au lieu de 3", NA_integer_, character(0), "1"),
    list("m\u00e9thode qui rend le bon nombre de lignes, la premi\u00e8re remplac\u00e9e par un doublon de la deuxi\u00e8me", "k319sub",
         paste0("k319sub/data.frame, comptent 3 ligne(s) comme demand\u00e9 mais ne reprennent pas les valeurs des lignes demand\u00e9es dans la ou les colonne(s) de r\u00f4le ",
                "\u00ab contrat \u00bb, \u00ab tete \u00bb, \u00ab naissance \u00bb, \u00ab sortie \u00bb, \u00ab cause \u00bb"),
         3L, c("contrat", "tete", "naissance", "sortie", "cause"), "3 b"),
    list("m\u00e9thode qui rend le bon nombre de lignes dans l'ordre inverse", "k319perm",
         paste0("k319perm/data.frame, comptent 3 ligne(s) comme demand\u00e9 mais ne reprennent pas les valeurs des lignes demand\u00e9es dans la ou les colonne(s) de r\u00f4le ",
                "\u00ab contrat \u00bb, \u00ab tete \u00bb, \u00ab naissance \u00bb, \u00ab entree \u00bb, \u00ab sortie \u00bb, \u00ab cause \u00bb"),
         3L, c("contrat", "tete", "naissance", "entree", "sortie", "cause"), "3 b"))
  for (c1 in cas) for (k in names(chemins)) {
    d <- classee(B1, c1[[2L]])
    x <- attrape(chemins[[k]](d))
    avertissements(chemins[[k]](d))  # amorce : premier appel sous la locale C (chargement paresseux)
    verifier(sprintf("#319 %s : %s -> refus donnees_mal_formees du module donnees, message attendu, une ligne UTF-8 valide, details cause (#369), classe, classe_rendue, lignes, attendu, colonnes, colonne, position, lignes_colonne, 0 avertissement R", c1[[1L]], k), {
      if (is.null(x)) "aucun refus"
      else if (!inherits(x, "refus_tablexp")) sprintf("condition %s : %s", class(x)[1L], conditionMessage(x))
      else if (!identical(x$module, "donnees") || !identical(x$motif, "donnees_mal_formees")) sprintf("%s / %s", x$module, x$motif)
      else if (!identical(conditionMessage(x), paste0(PREF, c1[[3L]], SUFF))) paste("message :", conditionMessage(x))
      else if (grepl("[\n\v\f]", conditionMessage(x)) || !validUTF8(conditionMessage(x)) ||
               !identical(Encoding(conditionMessage(x)), "UTF-8")) "message sur plusieurs lignes ou non UTF-8"
      else if (!identical(x$details, list(cause = c1[[6L]], classe = c(c1[[2L]], "data.frame"), classe_rendue = c(c1[[2L]], "data.frame"),
                                          lignes = c1[[4L]], attendu = 3L, colonnes = c1[[5L]], colonne = character(0),
                                          position = integer(0), lignes_colonne = numeric(0))))
        paste("details :", paste(deparse(x$details), collapse = " "))
      else if (avertissements(chemins[[k]](d)) != 0L) "avertissement R"
      else TRUE
    })
  }
  # Reprise de #319 : (0) forme du résultat de l'extraction (liste classée data.frame, sans dispatch) ;
  # (2) décompte de lignes de chaque colonne, toutes, après celui des noms de lignes et avant l'identité
  # des colonnes de rôle. Avant la reprise : M1, construction acceptée puis ecrire_rapport() refuse
  # objet_modifie ; M2, colonne hors rôle raccourcie acceptée sans signal.
  cc <- function(k, rendue, type) paste0(k, "/data.frame, ne sont pas un data.frame (classe rendue ", rendue, ", type \u00ab ", type, " \u00bb)")
  col <- function(k, txt) paste0(k, "/data.frame, comptent 3 ligne(s) comme demand\u00e9 mais leurs colonnes ne comptent pas toutes ce nombre de lignes (", txt, ")")
  B12 <- B1; for (e in 1:4) B12[[paste0("x", e)]] <- 1:4 + 0
  nm12 <- names(B12)
  plafond <- paste(c(sprintf("colonne \u00ab %s \u00bb : 2", nm12[1:10]), "et 2 autre(s) colonne(s)"), collapse = " ; ")
  cas2 <- list(
    list("M1 : m\u00e9thode qui rend les bonnes lignes sans classe (class(r) <- NULL)", "k319cl0", B1,
         cc("k319cl0", "list", "list"), NA_integer_, "list", character(0), integer(0), numeric(0)),
    list("M1 : m\u00e9thode qui rend les bonnes lignes sous la classe \u00ab autre \u00bb", "k319cla", B1,
         cc("k319cla", "autre", "list"), NA_integer_, "autre", character(0), integer(0), numeric(0)),
    list("m\u00e9thode qui rend un vecteur entier de classe data.frame (a_classe() vrai, is.list() faux)", "k319atom", B1,
         cc("k319atom", "data.frame", "integer"), NA_integer_, "data.frame", character(0), integer(0), numeric(0)),
    list("m\u00e9thode qui rend une classe d'encodage bytes (cit\u00e9e sans erreur R)", "k319byt", B1,
         cc("k319byt", "<cha\u00eene d'encodage bytes>", "list"), NA_integer_, CLASSE_BYTES, character(0), integer(0), numeric(0)),
    list("m\u00e9thode qui rend NULL", "k319nul", B1, cc("k319nul", "NULL", "NULL"), NA_integer_, "NULL", character(0), integer(0), numeric(0)),
    list("M2 : colonne hors r\u00f4le raccourcie d'une valeur (noms de lignes : 3, colonne : 2)", "k319hrc", B1,
         col("k319hrc", "colonne \u00ab autre_colonne \u00bb : 2"), 3L, c("k319hrc", "data.frame"), "autre_colonne", 8L, 2),
    list("M2 : colonne hors r\u00f4le allong\u00e9e d'une valeur (colonne : 4)", "k319hrl", B1,
         col("k319hrl", "colonne \u00ab autre_colonne \u00bb : 4"), 3L, c("k319hrl", "data.frame"), "autre_colonne", 8L, 4),
    list("colonne hors r\u00f4le remplac\u00e9e par une matrice \u00e0 2 lignes (dim[1])", "k319hrm", B1,
         col("k319hrm", "colonne \u00ab autre_colonne \u00bb : 2"), 3L, c("k319hrm", "data.frame"), "autre_colonne", 8L, 2),
    list("colonne hors r\u00f4le remplac\u00e9e par un data.frame \u00e0 2 lignes (NROW() avec dispatch)", "k319hrd", B1,
         col("k319hrd", "colonne \u00ab autre_colonne \u00bb : 2"), 3L, c("k319hrd", "data.frame"), "autre_colonne", 8L, 2),
    list("colonne de r\u00f4le raccourcie : le d\u00e9compte (2) est refus\u00e9 avant l'identit\u00e9 des colonnes de r\u00f4le", "k319rol", B1,
         col("k319rol", "colonne \u00ab sortie \u00bb : 2"), 3L, c("k319rol", "data.frame"), "sortie", 6L, 2),
    list("toutes les colonnes raccourcies (12 colonnes : dix citées puis leur nombre restant, details sans plafond)", "k319tout", B12,
         col("k319tout", plafond), 3L, c("k319tout", "data.frame"), nm12, 1:12, rep(2, 12)))
  for (c1 in cas2) for (k in names(chemins)) {
    d <- classee(c1[[3L]], c1[[2L]])
    x <- attrape(chemins[[k]](d))
    avertissements(chemins[[k]](d))  # amorce : premier appel sous la locale C (chargement paresseux)
    verifier(sprintf("#319 reprise, %s : %s -> refus donnees_mal_formees du module donnees, message attendu, une ligne UTF-8 valide, details complets, 0 avertissement R", c1[[1L]], k), {
      forme_refusee <- is.na(c1[[5L]])
      attendu <- if (forme_refusee) list(cause = "0", classe = c(c1[[2L]], "data.frame"), classe_rendue = c1[[6L]], lignes = NA_integer_,
                                         attendu = 3L, colonnes = character(0), colonne = character(0),
                                         position = integer(0), lignes_colonne = numeric(0))
                 else list(cause = "2", classe = c(c1[[2L]], "data.frame"), classe_rendue = c1[[6L]], lignes = 3L, attendu = 3L,
                           colonnes = character(0), colonne = c1[[7L]], position = c1[[8L]], lignes_colonne = c1[[9L]])
      if (is.null(x)) "aucun refus"
      else if (!inherits(x, "refus_tablexp")) sprintf("condition %s : %s", class(x)[1L], conditionMessage(x))
      else if (!identical(x$module, "donnees") || !identical(x$motif, "donnees_mal_formees")) sprintf("%s / %s", x$module, x$motif)
      else if (!identical(conditionMessage(x), paste0(PREF, c1[[4L]], SUFF))) paste("message :", conditionMessage(x))
      else if (grepl("[\n\v\f]", conditionMessage(x)) || !validUTF8(conditionMessage(x)) ||
               !identical(Encoding(conditionMessage(x)), "UTF-8")) "message sur plusieurs lignes ou non UTF-8"
      else if (!identical(x$details, attendu)) paste("details :", paste(deparse(x$details), collapse = " "))
      else if (avertissements(chemins[[k]](d)) != 0L) "avertissement R"
      else TRUE
    })
  }
  # Cause « colonne » sous une entrée de classe exactement « data.frame » (sans méthode `[` propre) : la méthode
  # `[` en cause est celle d'une colonne hors rôle ; le message nomme la classe des colonnes citées (non « la classe
  # data.frame » seule) et conseille leur méthode. Avant ce correctif : « la méthode « [ » de la classe data.frame »,
  # conseil « ou qui n'a pas de méthode « [ » propre ».
  PREF3 <- "Les lignes conserv\u00e9es, extraites des donn\u00e9es par la m\u00e9thode \u00ab [ \u00bb de la classe data.frame, qui applique \u00e0 chaque colonne la m\u00e9thode \u00ab [ \u00bb de sa classe, comptent 3 ligne(s) comme demand\u00e9 mais leurs colonnes ne comptent pas toutes ce nombre de lignes ("
  SUFF3 <- function(cl) paste0(") : le moteur ne corrige pas une extraction fausse ; passer un data.frame dont les colonnes cit\u00e9es (classe ", cl, ") ont une m\u00e9thode \u00ab [ \u00bb qui rend exactement les lignes demand\u00e9es (ou n'ont pas de m\u00e9thode \u00ab [ \u00bb propre).")
  B3a <- B1; B3a$autre_colonne <- structure(B3a$autre_colonne, class = "k319col")
  B3b <- B3a; B3b$x1 <- structure(1:4 + 0, class = c("k319col2", "k319col")); B3b$x2 <- structure(1:4 + 0, class = "k319col")
  cas3 <- list(
    list("une colonne hors r\u00f4le de classe k319col", B3a,
         "colonne \u00ab autre_colonne \u00bb (classe k319col) : 2", "k319col", "autre_colonne", 8L, 2),
    list("trois colonnes hors r\u00f4le : classes k319col, k319col2/k319col (multiple, jointe par /), k319col (r\u00e9p\u00e9t\u00e9e, cit\u00e9e une fois dans le conseil)", B3b,
         paste("colonne \u00ab autre_colonne \u00bb (classe k319col) : 2", "colonne \u00ab x1 \u00bb (classe k319col2/k319col) : 2",
               "colonne \u00ab x2 \u00bb (classe k319col) : 2", sep = " ; "),
         "k319col, k319col2/k319col", c("autre_colonne", "x1", "x2"), 8:10, rep(2, 3)))
  for (c1 in cas3) for (k in names(chemins)) {
    d <- c1[[2L]]
    x <- attrape(chemins[[k]](d))
    avertissements(chemins[[k]](d))  # amorce : premier appel sous la locale C (chargement paresseux)
    verifier(sprintf("#319 reprise, entr\u00e9e data.frame ordinaire, %s : %s -> refus donnees_mal_formees, message qui nomme la classe des colonnes (et non celle de l'entr\u00e9e), une ligne UTF-8 valide, details complets, 0 avertissement R", c1[[1L]], k), {
      attendu <- list(cause = "2", classe = "data.frame", classe_rendue = "data.frame", lignes = 3L, attendu = 3L, colonnes = character(0),
                      colonne = c1[[5L]], position = c1[[6L]], lignes_colonne = c1[[7L]])
      if (is.null(x)) "aucun refus"
      else if (!inherits(x, "refus_tablexp")) sprintf("condition %s : %s", class(x)[1L], conditionMessage(x))
      else if (!identical(x$module, "donnees") || !identical(x$motif, "donnees_mal_formees")) sprintf("%s / %s", x$module, x$motif)
      else if (!identical(conditionMessage(x), paste0(PREF3, c1[[3L]], SUFF3(c1[[4L]])))) paste("message :", conditionMessage(x))
      else if (grepl("[\n\v\f]", conditionMessage(x)) || !validUTF8(conditionMessage(x)) ||
               !identical(Encoding(conditionMessage(x)), "UTF-8")) "message sur plusieurs lignes ou non UTF-8"
      else if (!identical(x$details, attendu)) paste("details :", paste(deparse(x$details), collapse = " "))
      else if (avertissements(chemins[[k]](d)) != 0L) "avertissement R"
      else TRUE
    })
  }
  # Cause « identit\u00e9 des colonnes de r\u00f4le » sous une entr\u00e9e de classe exactement \u00ab data.frame \u00bb : colonne de r\u00f4le
  # de classe c("k319neg", "factor") (passe le contr\u00f4le de type) dont `[` d\u00e9pend du signe de l'indice ; le message nomme
  # la classe des colonnes de r\u00f4le cit\u00e9es, lue sans dispatch (et non \u00ab la classe data.frame \u00bb seule).
  Bneg <- B1; Bneg$cause <- structure(factor(B1$cause), class = c("k319neg", "factor"))
  Bneg2 <- Bneg; Bneg2$sexe <- structure(factor(c("H", "H", "F", "F")), class = c("k319neg", "factor"))
  PREF4 <- "Les lignes conserv\u00e9es, extraites des donn\u00e9es par la m\u00e9thode \u00ab [ \u00bb de la classe data.frame, qui applique \u00e0 chaque colonne la m\u00e9thode \u00ab [ \u00bb de sa classe, comptent 3 ligne(s) comme demand\u00e9 mais "
  cas4 <- list(
    list("une colonne de r\u00f4le (cause) de classe k319neg/factor", Bneg, "\u00ab cause \u00bb (classe k319neg/factor)", "k319neg/factor", "cause"),
    list("deux colonnes de r\u00f4le (sexe, cause), m\u00eame classe (cit\u00e9e une fois dans le conseil)", Bneg2,
         "\u00ab sexe \u00bb (classe k319neg/factor), \u00ab cause \u00bb (classe k319neg/factor)", "k319neg/factor", c("sexe", "cause")))
  for (c1 in cas4) for (k in names(chemins)) {
    d <- c1[[2L]]
    x <- attrape(chemins[[k]](d))
    avertissements(chemins[[k]](d))  # amorce : premier appel sous la locale C (chargement paresseux)
    verifier(sprintf("#319 reprise, entr\u00e9e data.frame ordinaire, cause identit\u00e9 des colonnes de r\u00f4le, %s : %s -> refus donnees_mal_formees, message qui nomme la classe des colonnes de r\u00f4le, une ligne UTF-8 valide, details complets, 0 avertissement R", c1[[1L]], k), {
      msg <- paste0(PREF4, "ne reprennent pas les valeurs des lignes demand\u00e9es dans la ou les colonne(s) de r\u00f4le ", c1[[3L]],
                    " : le moteur ne corrige pas une extraction fausse ; passer un data.frame dont les colonnes cit\u00e9es (classe ", c1[[4L]],
                    ") ont une m\u00e9thode \u00ab [ \u00bb qui rend exactement les lignes demand\u00e9es (ou n'ont pas de m\u00e9thode \u00ab [ \u00bb propre).")
      attendu <- list(cause = "3 b", classe = "data.frame", classe_rendue = "data.frame", lignes = 3L, attendu = 3L, colonnes = c1[[5L]],
                      colonne = character(0), position = integer(0), lignes_colonne = numeric(0))
      if (is.null(x)) "aucun refus"
      else if (!inherits(x, "refus_tablexp")) sprintf("condition %s : %s", class(x)[1L], conditionMessage(x))
      else if (!identical(x$module, "donnees") || !identical(x$motif, "donnees_mal_formees")) sprintf("%s / %s", x$module, x$motif)
      else if (!identical(conditionMessage(x), msg)) paste("message :", conditionMessage(x))
      else if (grepl("[\n\v\f]", conditionMessage(x)) || !validUTF8(conditionMessage(x)) ||
               !identical(Encoding(conditionMessage(x)), "UTF-8")) "message sur plusieurs lignes ou non UTF-8"
      else if (!identical(x$details, attendu)) paste("details :", paste(deparse(x$details), collapse = " "))
      else if (avertissements(chemins[[k]](d)) != 0L) "avertissement R"
      else TRUE
    })
  }
  # Contr\u00f4le (1 bis), colonnes de l'extraction (nombre et noms) compar\u00e9es \u00e0 celles de l'entr\u00e9e, sans dispatch,
  # avant le d\u00e9compte (2) : une colonne dont `[` rend NULL est retir\u00e9e sans signal par `[.data.frame` (avant la
  # reprise : construction accept\u00e9e, lignes conserv\u00e9es sans cette colonne, rapport diff\u00e9rent du t\u00e9moin ; une colonne
  # fautive plac\u00e9e apr\u00e8s elle \u00e9tait cit\u00e9e sous le nom d\u00e9cal\u00e9 de sa voisine). Entr\u00e9e data.frame ordinaire : le message
  # nomme la classe de la colonne de l'entr\u00e9e \u00e0 la premi\u00e8re position \u00e9cart\u00e9e (seule cit\u00e9e avec sa classe, les suivantes
  # \u00ab d\u00e9cal\u00e9es \u00bb : avant la reprise v4, des noms d\u00e9cal\u00e9s accusaient une colonne saine, et des noms r\u00e9p\u00e9t\u00e9s
  # dont le premier `[` rend NULL donnaient le message de l'entr\u00e9e) ; details$colonne : les seules colonnes absentes ;
  # sous-classe : message de l'entr\u00e9e, colonnes en trop sans nom compt\u00e9es.
  Bnul <- B1; Bnul$autre_colonne <- structure(B1$autre_colonne, class = "k319cnul")
  Bnul2 <- Bnul; Bnul2$x1 <- structure(1:4 + 0, class = "k319col")
  # Sondes de la reprise v4 : deux colonnes \u00e0 `[` NULL suivies d'une colonne saine (x2) ; colonne fautive en premi\u00e8re
  # position ; noms r\u00e9p\u00e9t\u00e9s dont la premi\u00e8re occurrence est fautive (aucune colonne absente au sens des noms).
  Bnul3 <- Bnul; Bnul3$x1 <- structure(1:4, class = "k319cnul"); Bnul3$x2 <- 11:14
  Bnul4 <- B1[c(8, 1:7)]; Bnul4$autre_colonne <- structure(Bnul4$autre_colonne, class = "k319cnul")
  Bdup <- B1; Bdup$autre_colonne <- structure(Bdup$autre_colonne, class = "k319cnul"); Bdup$y <- 1:4 + 0
  names(Bdup)[9] <- "autre_colonne"
  prem <- function(pos) sprintf("colonne \u00ab autre_colonne \u00bb (position %d, classe k319cnul), premi\u00e8re position o\u00f9 l'extraction s'\u00e9carte des donn\u00e9es", pos)
  decal <- "extraction d\u00e9cal\u00e9e \u00e0 partir de cette colonne"
  B20 <- B1; for (e in 1:12) B20[[paste0("x", e)]] <- 1:4 + 0
  # Réserve 1 de l'audit léger de la reprise v4 : première colonne écartée fausse par son décompte (k319col : une valeur de
  # moins, position 9), suivie d'une colonne à `[` NULL (x1, position 10) puis d'une colonne saine : la première ne décale
  # rien (« autres écarts à partir de la position 10 », sans « décalée »).
  Bcn <- B1; Bcn$x0 <- structure(1:4 + 0, class = "k319col"); Bcn$x1 <- structure(1:4, class = "k319cnul"); Bcn$x2 <- 11:14
  # Doute 1 d'actuary : « élément vide » = élément NULL laissé par `[.data.frame`, non un décompte 0 : une colonne dont `[`
  # rend légitimement 0 valeur (k319zero, position 9) ne décale rien, même suivie d'une colonne à `[` NULL.
  Bzero <- B1; Bzero$x0 <- structure(1:4 + 0, class = "k319zero"); Bzero$x1 <- structure(1:4, class = "k319cnul"); Bzero$x2 <- 11:14
  col1 <- function(txt) paste0(PREF4, "n'ont pas les colonnes des donn\u00e9es (", txt, ")")
  suff1 <- function(cl) paste0(" : le moteur ne corrige pas une extraction fausse ; passer un data.frame dont les colonnes cit\u00e9es (classe ", cl, ") ont une m\u00e9thode \u00ab [ \u00bb qui rend exactement les lignes demand\u00e9es (ou n'ont pas de m\u00e9thode \u00ab [ \u00bb propre).")
  cites10 <- paste(sprintf("\u00ab x%d \u00bb", 1:10), collapse = ", ")
  cas5 <- list(
    list("colonne hors r\u00f4le dont `[` rend NULL (7 colonnes au lieu de 8)", Bnul,
         paste0(col1(paste("7 colonne(s) au lieu de 8", "absente(s) : \u00ab autre_colonne \u00bb", prem(8L), sep = " ; ")), suff1("k319cnul")),
         c(class = "data.frame"), "autre_colonne"),
    # `[.data.frame` range la colonne suivante \u00e0 la position de la colonne retir\u00e9e + 1 : la liste rendue compte 9 \u00e9l\u00e9ments (le
    # 8e est NULL, de nom vide), comme l'entr\u00e9e ; seuls les noms diff\u00e8rent. La colonne fautive x1 n'est pas cit\u00e9e sous un nom d\u00e9cal\u00e9.
    list("colonne retir\u00e9e puis colonne fautive (k319col) : refus (1 bis) (m\u00eame nombre de colonnes, noms diff\u00e9rents)", Bnul2,
         paste0(col1(paste("absente(s) : \u00ab autre_colonne \u00bb", "1 colonne(s) sans nom", prem(8L), decal, sep = " ; ")), suff1("k319cnul")),
         c(class = "data.frame"), "autre_colonne"),
    list("sonde 1 : deux colonnes hors r\u00f4le dont `[` rend NULL (autre_colonne, x1) puis une colonne saine (x2, entier) : seule la premi\u00e8re est cit\u00e9e avec sa classe", Bnul3,
         paste0(col1(paste("absente(s) : \u00ab autre_colonne \u00bb, \u00ab x2 \u00bb", "2 colonne(s) sans nom", prem(8L), decal, sep = " ; ")), suff1("k319cnul")),
         c(class = "data.frame"), c("autre_colonne", "x2")),
    list("colonne fautive en premi\u00e8re position (position 1, colonnes de r\u00f4le d\u00e9cal\u00e9es non accus\u00e9es)", Bnul4,
         paste0(col1(paste("absente(s) : \u00ab autre_colonne \u00bb", "1 colonne(s) sans nom", prem(1L), decal, sep = " ; ")), suff1("k319cnul")),
         c(class = "data.frame"), "autre_colonne"),
    list("sonde 2 : noms r\u00e9p\u00e9t\u00e9s dont la premi\u00e8re occurrence est fautive (aucune colonne absente au sens des noms) : cause \u00ab colonne \u00bb, position de la colonne fautive", Bdup,
         paste0(col1(paste("1 colonne(s) sans nom", prem(8L), decal, sep = " ; ")), suff1("k319cnul")),
         c(class = "data.frame"), character(0)),
    list("r\u00e9serve 1 de l'audit : premi\u00e8re colonne \u00e9cart\u00e9e fausse par son d\u00e9compte (k319col, position 9) puis colonne \u00e0 `[` NULL : \u00ab autres \u00e9carts \u00bb, sans \u00ab d\u00e9cal\u00e9e \u00bb", Bcn,
         paste0(col1(paste("absente(s) : \u00ab x1 \u00bb", "1 colonne(s) sans nom",
                           "colonne \u00ab x0 \u00bb (position 9, classe k319col), premi\u00e8re position o\u00f9 l'extraction s'\u00e9carte des donn\u00e9es",
                           "autres \u00e9carts \u00e0 partir de la position 10", sep = " ; ")), suff1("k319col")),
         c(class = "data.frame"), "x1"),
    list("doute 1 d'actuary : premi\u00e8re colonne \u00e9cart\u00e9e qui rend 0 valeur (k319zero, position 9, \u00e9l\u00e9ment non NULL) puis colonne \u00e0 `[` NULL : \u00ab autres \u00e9carts \u00bb, sans \u00ab d\u00e9cal\u00e9e \u00bb", Bzero,
         paste0(col1(paste("absente(s) : \u00ab x1 \u00bb", "1 colonne(s) sans nom",
                           "colonne \u00ab x0 \u00bb (position 9, classe k319zero), premi\u00e8re position o\u00f9 l'extraction s'\u00e9carte des donn\u00e9es",
                           "autres \u00e9carts \u00e0 partir de la position 10", sep = " ; ")), suff1("k319zero")),
         c(class = "data.frame"), "x1"),
    list("m\u00e9thode d'entr\u00e9e qui retire douze colonnes (dix cit\u00e9es, puis leur nombre restant ; details sans plafond)", classee(B20, "k319dr12"),
         paste0(PREF, "k319dr12/data.frame, comptent 3 ligne(s) comme demand\u00e9 mais n'ont pas les colonnes des donn\u00e9es (8 colonne(s) au lieu de 20 ; absente(s) : ",
                cites10, " ; et 2 autre(s) absente(s))", SUFF),
         c("k319dr12", "data.frame"), paste0("x", 1:12)),
    list("m\u00e9thode d'entr\u00e9e qui renomme une colonne (absente et en trop, m\u00eame nombre)", classee(B1, "k319ren"),
         paste0(PREF, "k319ren/data.frame, comptent 3 ligne(s) comme demand\u00e9 mais n'ont pas les colonnes des donn\u00e9es (absente(s) : \u00ab autre_colonne \u00bb ; en trop : \u00ab renomme \u00bb)", SUFF),
         c("k319ren", "data.frame"), "autre_colonne"),
    list("m\u00e9thode d'entr\u00e9e qui renomme une colonne en nom vide (colonne en trop sans nom, compt\u00e9e)", classee(B1, "k319vid"),
         paste0(PREF, "k319vid/data.frame, comptent 3 ligne(s) comme demand\u00e9 mais n'ont pas les colonnes des donn\u00e9es (absente(s) : \u00ab autre_colonne \u00bb ; 1 colonne(s) sans nom)", SUFF),
         c("k319vid", "data.frame"), "autre_colonne"),
    list("m\u00e9thode d'entr\u00e9e qui renomme une colonne en NA (colonne en trop sans nom, compt\u00e9e)", classee(B1, "k319nan"),
         paste0(PREF, "k319nan/data.frame, comptent 3 ligne(s) comme demand\u00e9 mais n'ont pas les colonnes des donn\u00e9es (absente(s) : \u00ab autre_colonne \u00bb ; 1 colonne(s) sans nom)", SUFF),
         c("k319nan", "data.frame"), "autre_colonne"),
    list("m\u00e9thode d'entr\u00e9e qui ajoute une colonne (en trop)", classee(B1, "k319add"),
         paste0(PREF, "k319add/data.frame, comptent 3 ligne(s) comme demand\u00e9 mais n'ont pas les colonnes des donn\u00e9es (9 colonne(s) au lieu de 8 ; en trop : \u00ab extra \u00bb)", SUFF),
         c("k319add", "data.frame"), character(0)),
    list("m\u00e9thode d'entr\u00e9e qui rend les colonnes dans l'ordre inverse", classee(B1, "k319ord"),
         paste0(PREF, "k319ord/data.frame, comptent 3 ligne(s) comme demand\u00e9 mais n'ont pas les colonnes des donn\u00e9es (m\u00eames noms de colonnes, dans un autre ordre ou r\u00e9p\u00e9t\u00e9s)", SUFF),
         c("k319ord", "data.frame"), character(0)))
  for (c1 in cas5) for (k in names(chemins)) {
    d <- c1[[2L]]
    x <- attrape(chemins[[k]](d))
    avertissements(chemins[[k]](d))  # amorce : premier appel sous la locale C (chargement paresseux)
    verifier(sprintf("#319 reprise, contr\u00f4le (1 bis), %s : %s -> refus donnees_mal_formees, message attendu, une ligne UTF-8 valide, details complets, 0 avertissement R", c1[[1L]], k), {
      attendu <- list(cause = "1 bis", classe = unname(c1[[4L]]), classe_rendue = unname(c1[[4L]]), lignes = 3L, attendu = 3L, colonnes = character(0),
                      colonne = c1[[5L]], position = integer(0), lignes_colonne = numeric(0))
      if (is.null(x)) "aucun refus"
      else if (!inherits(x, "refus_tablexp")) sprintf("condition %s : %s", class(x)[1L], conditionMessage(x))
      else if (!identical(x$module, "donnees") || !identical(x$motif, "donnees_mal_formees")) sprintf("%s / %s", x$module, x$motif)
      else if (!identical(conditionMessage(x), c1[[3L]])) paste("message :", conditionMessage(x))
      else if (grepl("[\n\v\f]", conditionMessage(x)) || !validUTF8(conditionMessage(x)) ||
               !identical(Encoding(conditionMessage(x)), "UTF-8")) "message sur plusieurs lignes ou non UTF-8"
      else if (!identical(x$details, attendu)) paste("details :", paste(deparse(x$details), collapse = " "))
      else if (avertissements(chemins[[k]](d)) != 0L) "avertissement R"
      else TRUE
    })
  }
  # Colonne hors r\u00f4le \u00e0 d\u00e9compte juste (matrice, data.frame) sous une m\u00e9thode `[` correcte : accept\u00e9e,
  # lignes_conservees ce que rend la m\u00e9thode (m\u00eame r\u00e9sultat qu'avant la reprise).
  verifier("#319 reprise : colonnes hors r\u00f4le matrice et data.frame \u00e0 d\u00e9compte juste (3 lignes), classe dont la m\u00e9thode `[` est correcte : construction accept\u00e9e, lignes_conservees identical() \u00e0 ce que rend sa m\u00e9thode, observations du t\u00e9moin, 0 avertissement R", {
    Bn <- B1; Bn$mat <- matrix(1:4 + 0, ncol = 1L); Bn$dfc <- data.frame(a = 1:4)
    d <- classee(Bn, "k319ok")
    x <- tryCatch(construire_table(d, ROLES, PLAN), error = function(e) e)
    if (inherits(x, "error")) return(conditionMessage(x))
    r <- x$etapes$donnees$resultat
    if (!identical(r$lignes_conservees, d[-2L, , drop = FALSE])) "lignes_conservees diff\u00e9rentes de celles que rend la m\u00e9thode"
    else if (!identical(.row_names_info(r$lignes_conservees$dfc, 2L), 3L) || !identical(NROW(r$lignes_conservees$mat), 3L)) "colonnes imbriqu\u00e9es \u00e0 3 lignes attendues"
    else if (!identical(r$observations, X0$etapes$donnees$resultat$observations)) "observations diff\u00e9rentes du t\u00e9moin"
    else if (avertissements(construire_table(d, ROLES, PLAN)) != 0L) "avertissement R"
    else TRUE
  })
  # Rapport figé d'une entrée admise (réserve 2 d'actuary, reprise de #319) : sous une classe dont la méthode `[`
  # est correcte, ecrire_rapport() rend le rapport (octets HTML : en-tête, UTF-8 valide), sans refus, et ses octets
  # sont ceux du témoin sans classe sur les mêmes données (B1 ; Bf3, facteur à niveaux H/F/X, pour k319dl).
  Bf3 <- B1; Bf3$sexe <- factor(Bf3$sexe, levels = c("H", "F", "X"))
  for (k in c("k319ok", "k319reset", "k319dl")) {
    verifier(sprintf("#319 reprise : classe %s dont la m\u00e9thode `[` est correcte : ecrire_rapport() rend le rapport (raw non vide, <!DOCTYPE html> en t\u00eate, UTF-8 valide), sans refus, octets identiques \u00e0 ceux du t\u00e9moin sans classe", k), {
      base <- if (k == "k319dl") Bf3 else B1
      d <- classee(base, k)
      h <- tryCatch(ecrire_rapport(construire_table(d, ROLES, PLAN)), error = function(e) e)
      if (inherits(h, "error")) paste("erreur ou refus :", conditionMessage(h))
      else if (!is.raw(h) || !length(h)) "pas un raw non vide"
      else if (!identical(h[1:16], charToRaw("<!DOCTYPE html>\n")) || !validUTF8(rawToChar(h))) "en-t\u00eate ou UTF-8 invalide"
      else if (!identical(h, ecrire_rapport(construire_table(base, ROLES, PLAN)))) "octets diff\u00e9rents de ceux du t\u00e9moin sans classe"
      else TRUE
    })
  }
  # Méthode `[` qui rend c("autre", "data.frame") et retire un attribut non essentiel (réserve 3 d'actuary, Q-d) :
  # le résultat reste une liste classée data.frame, il est admis ; brut, observations et empreinte du résultat
  # sont ceux du témoin sans classe, le rapport est rendu.
  verifier("#319 reprise : m\u00e9thode `[` qui rend c(\"autre\", \"data.frame\") et retire l'attribut non essentiel \u00ab histo \u00bb de l'entr\u00e9e : construction admise, lignes_conservees de classe autre/data.frame sans \u00ab histo \u00bb, observations, brut et empreinte du r\u00e9sultat du t\u00e9moin, rapport rendu aux octets du t\u00e9moin sans classe, 0 avertissement R", {
    d <- classee(B1, "k319qd"); attr(d, "histo") <- "source"
    x <- tryCatch(construire_table(d, ROLES, PLAN), error = function(e) e)
    if (inherits(x, "error")) return(conditionMessage(x))
    r <- x$etapes$donnees$resultat; r0 <- X0$etapes$donnees$resultat
    h <- tryCatch(ecrire_rapport(x), error = function(e) e)
    if (!identical(class(r$lignes_conservees), c("autre", "data.frame")) || !is.null(attr(r$lignes_conservees, "histo")))
      "lignes_conservees : classe ou attribut diff\u00e9rents de ce que rend la m\u00e9thode"
    else if (!identical(r$observations, r0$observations) || !identical(r$numeros_conserves, r0$numeros_conserves)) "observations ou numeros diff\u00e9rents du t\u00e9moin"
    else if (!identical(x$etapes$brut$resultat, X0$etapes$brut$resultat)) "brut diff\u00e9rent du t\u00e9moin"
    else if (!identical(x$fiche$empreintes$resultat, X0$fiche$empreintes$resultat)) "empreinte du r\u00e9sultat diff\u00e9rente du t\u00e9moin"
    else if (inherits(h, "error") || !is.raw(h) || !length(h)) "rapport non rendu"
    else if (!identical(h, ecrire_rapport(X0))) "octets du rapport diff\u00e9rents de ceux du t\u00e9moin sans classe"
    else if (avertissements(construire_table(d, ROLES, PLAN)) != 0L) "avertissement R"
    else TRUE
  })
  # Méthode `[` correcte : respectée telle quelle (lignes_conservees = ce qu'elle rend), autres grandeurs du témoin.
  for (k in c("k319ok", "k319reset")) {
    verifier(sprintf("#319 classe %s dont la m\u00e9thode `[` est correcte : construction accept\u00e9e, lignes_conservees identical() \u00e0 ce que rend sa m\u00e9thode (classe, attributs, noms de lignes), observations, exposition, brut et empreintes de donn\u00e9es et de r\u00e9sultat du t\u00e9moin, 0 avertissement R", k), {
      d <- classee(B1, k)
      x <- tryCatch(construire_table(d, ROLES, PLAN), error = function(e) e)
      if (inherits(x, "error")) return(conditionMessage(x))
      r <- x$etapes$donnees$resultat; r0 <- X0$etapes$donnees$resultat
      if (!identical(r$lignes_conservees, d[-2L, , drop = FALSE])) "lignes_conservees diff\u00e9rentes de celles que rend la m\u00e9thode"
      else if (k == "k319reset" && !identical(attr(r$lignes_conservees, "histo"), "extrait")) "attribut de la m\u00e9thode perdu"
      else if (!identical(r$observations, r0$observations) || !identical(r$numeros_conserves, r0$numeros_conserves)) "observations ou numeros diff\u00e9rents du t\u00e9moin"
      else if (!identical(x$etapes$exposition$resultat, X0$etapes$exposition$resultat) ||
               !identical(x$etapes$brut$resultat, X0$etapes$brut$resultat)) "exposition ou brut diff\u00e9rents du t\u00e9moin"
      else if (!identical(x$fiche$empreintes$donnees, X0$fiche$empreintes$donnees) ||
               !identical(x$fiche$empreintes$resultat, X0$fiche$empreintes$resultat)) "empreintes diff\u00e9rentes du t\u00e9moin"
      else if (avertissements(construire_table(d, ROLES, PLAN)) != 0L) "avertissement R"
      else TRUE
    })
  }
  # Colonne de rôle facteur (sexe) à niveau inutilisé : une méthode `[` qui retire les niveaux
  # inutilisés (droplevels()) rend les mêmes libellés sur les lignes demandées : admise (l'identité des
  # colonnes de rôle compare les libellés d'un facteur, non ses niveaux).
  verifier("#319 colonne de r\u00f4le sexe en facteur \u00e0 niveau inutilis\u00e9, classe dont la m\u00e9thode `[` retire les niveaux inutilis\u00e9s (droplevels) : construction accept\u00e9e, lignes_conservees identical() \u00e0 ce que rend sa m\u00e9thode (niveau H seul : F et X retir\u00e9s), observations et brut du t\u00e9moin, 0 avertissement R", {
    Bf <- B1; Bf$sexe <- factor(Bf$sexe, levels = c("H", "F", "X"))
    d <- classee(Bf, "k319dl")
    xf <- construire_table(Bf, ROLES, PLAN)
    x <- tryCatch(construire_table(d, ROLES, PLAN), error = function(e) e)
    if (inherits(x, "error")) return(conditionMessage(x))
    r <- x$etapes$donnees$resultat
    if (!identical(r$lignes_conservees, d[-2L, , drop = FALSE]) || !identical(levels(r$lignes_conservees$sexe), "H"))
      "lignes_conservees diff\u00e9rentes de celles que rend la m\u00e9thode"
    else if (!identical(as.character(r$observations$sexe), as.character(xf$etapes$donnees$resultat$observations$sexe)))
      "observations$sexe diff\u00e9rent du t\u00e9moin"
    else if (!identical(x$etapes$brut$resultat, xf$etapes$brut$resultat)) "brut diff\u00e9rent du t\u00e9moin"
    else if (avertissements(construire_table(d, ROLES, PLAN)) != 0L) "avertissement R"
    else TRUE
  })
  verifier("#319 sans ligne exclue ni exclusion d\u00e9clar\u00e9e : `[` n'est pas appel\u00e9e, m\u00eame pour une classe dont la m\u00e9thode ment ; lignes_conservees est l'entr\u00e9e (identical())", {
    d <- classee(BASE, "k319moins")
    x <- attrape(construire_table(d, ROLES, PLAN0))
    if (inherits(x, "error") || inherits(x, "refus_tablexp")) return(if (inherits(x, "error")) conditionMessage(x) else x$motif)
    r <- construire_table(d, ROLES, PLAN0)$etapes$donnees$resultat
    identical(r$lignes_conservees, d) && identical(r$numeros_conserves, 1:4)
  })
  verifier("#319 base enti\u00e8rement exclue, classe sans m\u00e9thode propre : refus aucune_ligne_conservee inchang\u00e9 (extraction \u00e0 0 ligne, d\u00e9compte concordant)", {
    B0 <- B1; B0$entree <- as.Date(rep(NA, 4L))
    x <- attrape(construire_table(B0, ROLES, PLAN))
    inherits(x, "refus_tablexp") && identical(x$motif, "aucune_ligne_conservee")
  })
})
verifier("#319 les m\u00e9thodes `[` de session sont retir\u00e9es de globalenv()",
         !any(vapply(c("k319moins", "k319plus", "k319na", "k319sub", "k319perm", "k319dl", "k319ok", "k319reset",
                       "k319cl0", "k319cla", "k319atom", "k319nul", "k319byt", "k319hrc", "k319hrl", "k319hrm", "k319hrd", "k319rol", "k319tout",
                       "k319col", "k319qd", "k319neg", "k319cnul", "k319zero", "k319ren", "k319add", "k319ord", "k319dr12"),
                     function(k) exists(paste0("[.", k), envir = globalenv(), inherits = FALSE), logical(1L))))
# Réserves de la revue finale de B28 dans R/donnees.R (#322, points 1, 2 et
# 4). (1) decompte_lisible() juge la valeur sur unclass() : une méthode
# is.na() de la classe qui rend deux valeurs ne lève plus l'erreur R de &&
# (mesuré avant #322 : « 'length = 2' in coercion to 'logical(1)' ») ; une
# méthode is.numeric() qui rend deux valeurs vaut non numérique ; Date,
# facteur, chaîne, NA, négatif, non entier, au-delà de .Machine$integer.max et
# longueur 2 restent illisibles. (2) Contrôle (3) de controler_lignes_extraites()
# (spécification d'actuary, Q1 ; M558) : libellés d'un facteur lus sans
# dispatch (libelles_facteur()) ; cinq cas, appel direct de l'outil et par
# preparer_donnees() : facteur nu et méthode d'entrée droplevels() (k322dl)
# admis ; méthode d'entrée qui rend sexe en chaîne (k322chr) et colonne dont
# `[` dépend du signe de l'indice (k322neg) refusées, comme avant #322 ;
# colonne facteur sous-classé dont `[` ment de façon cohérente sous les deux
# signes (k322rev) refusée par le message existant de la cause (3) (avant
# #322 : admise, objet construit sur d'autres sexes que ceux des lignes,
# mesuré). Méthodes S3 définies dans globalenv() puis retirées ; littéraux
# non ASCII en \u00XX.
local({
  lisible <- tablexp:::decompte_lisible
  m322 <- list(
    `is.na.k322na` = function(x) c(FALSE, FALSE),
    `is.numeric.k322num` = function(x) c(TRUE, TRUE),
    # C2 de l'audit : dim() qui rend un objet de classe k322v munie d'Ops et d'is.na() à deux valeurs.
    `dim.k322dim` = function(x) structure(c(3L, 1L), class = "k322v"),
    `[.k322v` = function(x, i) structure(unclass(x)[i], class = "k322v"),
    `Ops.k322v` = function(e1, e2) c(TRUE, TRUE),
    `is.na.k322v` = function(x) c(FALSE, FALSE),
    `[.k322dl` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); cl <- class(r); class(r) <- "data.frame"
      r[] <- lapply(r, function(v) if (is.factor(v)) droplevels(v) else v); class(r) <- cl; r },
    `[.k322chr` = function(x, i, j, ..., drop = TRUE) {
      r <- NextMethod(); cl <- class(r); class(r) <- "data.frame"; r$sexe <- as.character(r$sexe); class(r) <- cl; r },
    `[.k322rev` = function(x, i, ...) {
      r <- NextMethod(); u <- unclass(r); structure(rev(as.vector(u)), levels = attr(u, "levels"), class = oldClass(r)) },
    `[.k322neg` = function(x, i, ...) {
      r <- NextMethod()
      if (all(i < 0)) { u <- unclass(r); r <- structure(rev(as.vector(u)), levels = attr(u, "levels"), class = oldClass(r)) }
      r })
  for (n in names(m322)) assign(n, m322[[n]], envir = globalenv())
  on.exit(rm(list = names(m322), envir = globalenv()))
  attrape <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r, error = function(e) e)

  # (1) decompte_lisible().
  x <- tryCatch(lisible(structure(3, class = "k322na")), error = function(e) e)
  verifier("#322 point 1 : decompte_lisible() d'un 3 de classe k322na (is.na() de la classe rend deux valeurs) : TRUE, sans erreur R",
           if (inherits(x, "error")) conditionMessage(x) else identical(x, TRUE))
  x <- tryCatch(lisible(structure(3, class = "k322num")), error = function(e) e)
  verifier("#322 point 1 : decompte_lisible() d'un 3 de classe k322num (is.numeric() de la classe rend deux valeurs) : FALSE, sans erreur R",
           if (inherits(x, "error")) conditionMessage(x) else identical(x, FALSE))
  verifier("#322 point 1 : decompte_lisible() inchang\u00e9 sur les valeurs ordinaires (3L, 3, matrice 1 x 1 et classe sans m\u00e9thode : TRUE ; Date, facteur, cha\u00eene, NA, NaN, -1, 2.5, 2^31, longueur 2, NULL : FALSE)",
           identical(vapply(list(3L, 3, matrix(3L), structure(3L, class = "k322sans")), lisible, logical(1L)), rep(TRUE, 4L)) &&
             identical(vapply(list(as.Date("2020-01-01"), factor("a"), "3", NA_real_, NaN, -1, 2.5, 2^31, c(1, 2), NULL),
                              lisible, logical(1L)), rep(FALSE, 10L)))

  # C2 de l'audit : controler_lignes_donnees() lit le décompte lisible de nrow() sur unclass() (avant : erreur R
  # « 'length = 2' in coercion to 'logical(1)' » de `nr == rn`, mesuré).
  x <- tryCatch(tablexp:::controler_lignes_donnees(structure(data.frame(a = 1:3), class = c("k322dim", "data.frame"))),
                error = function(e) e, refus_tablexp = function(r) r)
  verifier("#322 C2 : controler_lignes_donnees() d'un data.frame dont dim() rend un objet de classe munie d'Ops (deux valeurs) : TRUE, sans erreur R",
           if (inherits(x, "condition")) conditionMessage(x) else identical(x, TRUE))

  # (2) libelles_facteur() : égal à as.character(f[i]) pour un facteur nu (NA, niveaux inutilisés, facteur ordonné).
  f <- factor(c("b", NA, "a", "b"), levels = c("a", "b", "z"))
  o <- factor(c("haut", "bas", NA), levels = c("bas", "haut"), ordered = TRUE)
  verifier("#322 point 2 : libelles_facteur() d'un facteur nu (NA, niveau inutilis\u00e9) et d'un facteur ordonn\u00e9 : as.character(f[i])",
           identical(tablexp:::libelles_facteur(f, c(4L, 2L, 3L)), as.character(f[c(4L, 2L, 3L)])) &&
             identical(tablexp:::libelles_facteur(o, 3:1), as.character(o[3:1])))
  fn <- factor(c("b", "a")); attr(fn, "levels") <- c(x = "a", y = "b")
  verifier("#322 C1 : libelles_facteur() d'un facteur aux niveaux nomm\u00e9s : as.character(f[i]), sans noms",
           identical(tablexp:::libelles_facteur(fn, 2:1), as.character(fn[2:1])))

  # (2) Cinq cas du contrôle (3) : une ligne exclue (entree_manquante), lignes conservées 1, 3, 4, sexes H, F, F
  # (non palindromes : une inversion se voit).
  d <- BASE; d$entree[2L] <- as.Date(NA)
  d$sexe <- factor(c("H", "F", "F", "F"), levels = c("F", "H", "X"))
  dk <- d; dk$sexe <- structure(d$sexe, class = c("k322rev", "factor"))
  dn <- d; dn$sexe <- structure(d$sexe, class = c("k322neg", "factor"))
  cas <- list(facteur_nu = list(d, NULL), k322dl = list(structure(d, class = c("k322dl", "data.frame")), NULL),
              k322chr = list(structure(d, class = c("k322chr", "data.frame")), "k322chr/data.frame"),
              k322rev = list(dk, "k322rev/factor"), k322neg = list(dn, "k322neg/factor"))
  PREF_E <- "Les lignes conserv\u00e9es, extraites des donn\u00e9es par la m\u00e9thode \u00ab [ \u00bb de la classe "
  SUFF_E <- " : le moteur ne corrige pas une extraction fausse ; passer un data.frame dont la m\u00e9thode \u00ab [ \u00bb rend exactement les lignes demand\u00e9es (ou qui n'a pas de m\u00e9thode \u00ab [ \u00bb propre)."
  CONSTAT <- "comptent 3 ligne(s) comme demand\u00e9 mais ne reprennent pas les valeurs des lignes demand\u00e9es dans la ou les colonne(s) de r\u00f4le \u00ab sexe \u00bb"
  attendu_message <- function(k, cl)
    if (k == "k322chr") paste0(PREF_E, cl, ", ", CONSTAT, SUFF_E)
    else paste0(PREF_E, "data.frame, qui applique \u00e0 chaque colonne la m\u00e9thode \u00ab [ \u00bb de sa classe, ", CONSTAT,
                " (classe ", cl, ") : le moteur ne corrige pas une extraction fausse ; passer un data.frame dont les colonnes cit\u00e9es (classe ",
                cl, ") ont une m\u00e9thode \u00ab [ \u00bb qui rend exactement les lignes demand\u00e9es (ou n'ont pas de m\u00e9thode \u00ab [ \u00bb propre).")
  chemins <- list(
    outil = function(x) tablexp:::controler_lignes_extraites(x, x[-2L, , drop = FALSE], c(1L, 3L, 4L), ROLES),
    preparer_donnees = function(x) prep(x, exclusions = "entree_manquante"))
  for (k in names(cas)) for (ch in names(chemins)) {
    x <- cas[[k]][[1L]]; cl <- cas[[k]][[2L]]
    r <- attrape(chemins[[ch]](x))
    verifier(sprintf("#322 point 2, %s : %s -> %s", ch, k,
                     if (is.null(cl)) "admis" else "refus donnees_mal_formees du module donnees, message existant de la cause (3), details"), {
      if (is.null(cl)) {
        if (!is.null(r)) paste("condition :", conditionMessage(r))
        else if (ch == "outil") identical(withVisible(chemins$outil(x)), list(value = TRUE, visible = FALSE))
        else identical(chemins$preparer_donnees(x)$resultat$numeros_conserves, c(1L, 3L, 4L))
      } else if (is.null(r)) "aucun refus"
      else if (!inherits(r, "refus_tablexp")) sprintf("condition %s : %s", class(r)[1L], conditionMessage(r))
      else if (!identical(r$module, "donnees") || !identical(r$motif, "donnees_mal_formees")) sprintf("%s / %s", r$module, r$motif)
      else if (!identical(conditionMessage(r), attendu_message(k, cl))) paste("message :", conditionMessage(r))
      else if (!identical(Encoding(conditionMessage(r)), "UTF-8")) "message non marqu\u00e9 UTF-8"
      else if (!identical(r$details, list(cause = "3 b", classe = class(x), classe_rendue = class(x), lignes = 3L, attendu = 3L,
                                          colonnes = "sexe", colonne = character(0), position = integer(0),
                                          lignes_colonne = numeric(0))))
        paste("details :", paste(deparse(r$details), collapse = " "))
      else TRUE
    })
  }
  # C1 de l'audit : facteur de rôle aux niveaux nommés, méthode d'entrée droplevels() (k322dl) : admis, comme avant
  # #322 (refusé à tort sans unname() dans libelles_facteur()).
  dnom <- d; attr(dnom$sexe, "levels") <- c(f = "F", h = "H", x = "X")
  dnom <- structure(dnom, class = c("k322dl", "data.frame"))
  for (ch in names(chemins)) {
    r <- attrape(chemins[[ch]](dnom))
    verifier(sprintf("#322 C1, %s : niveaux nomm\u00e9s et m\u00e9thode d'entr\u00e9e droplevels() (k322dl) -> admis", ch),
             if (!is.null(r)) paste("condition :", conditionMessage(r)) else TRUE)
  }
  # C3 de l'audit : `etape` hors des clés de SUJETS_LIGNES_EXTRAITES : erreur de programmation (stop()), avant tout contrôle.
  for (e in list("validation", NA_character_, c("donnees", "donnees"), 1L, character(0))) {
    r <- tryCatch({ tablexp:::controler_lignes_extraites(d, d[-2L, , drop = FALSE], c(1L, 3L, 4L), ROLES, etape = e); NULL },
                  refus_tablexp = function(r) r, error = function(e) e)
    verifier(sprintf("#322 C3 : etape = %s -> erreur de programmation nomm\u00e9e (non un refus)", paste(deparse(e), collapse = "")),
             if (is.null(r)) "aucune erreur"
             else if (inherits(r, "refus_tablexp")) "refus au lieu d'une erreur de programmation"
             # Fragments ASCII seuls : un message de stop() n'est pas marqué UTF-8, sa comparaison exacte
             # dépend de l'encodage natif (échec sous LC_ALL=C).
             else inherits(r, "error") &&
               grepl("controler_lignes_extraites() : 'etape'", conditionMessage(r), fixed = TRUE) &&
               grepl("SUJETS_LIGNES_EXTRAITES", conditionMessage(r), fixed = TRUE))
  }
})
verifier("#322 les m\u00e9thodes de session sont retir\u00e9es de globalenv()",
         !any(vapply(c("is.na.k322na", "is.numeric.k322num", "dim.k322dim", "[.k322v", "Ops.k322v", "is.na.k322v", "[.k322dl", "[.k322chr", "[.k322rev", "[.k322neg"),
                     exists, logical(1L), envir = globalenv(), inherits = FALSE)))
# Revue finale de B31 (#322) : controler_lignes_extraites() lit le nombre de
# colonnes de la liste rendue par `[`, non le seul attribut names. Une méthode
# length() de la classe qui ment (length.k322klen rend 1) fait rendre à
# `[.data.frame` une liste d'un élément munie de huit noms ; les noms de
# l'extraction sont ceux de l'entrée, et decomptes_colonnes() levait l'erreur R
# « 'names' attribute [8] must be the same length as the vector [1] » (mesuré
# sur dab4345 ; à faa0709, refus donnees_mal_formees par le nombre de colonnes).
# Même refus et mêmes details qu'à faa0709, sous le module de l'étape
# appelante : appel direct de l'outil (donnees, importance_exclusions),
# preparer_donnees() et construire_table() ; constat amendé par #345 (« liste
# de 1 colonne(s) pour 8 nom(s) de colonne », constat commun de F344, au lieu
# de « mêmes noms de colonnes, dans un autre ordre ou répétés », texte de
# faa0709 à e14d33e), message exact sur les trois chemins. Témoin : un environnement classé
# « data.frame » rendu par `[` est le refus (0), non l'erreur R « cannot
# unclass an environment » (mesuré avant la correction : le refus lisait les
# noms avant le contrôle de forme).
local({
  m <- list(`length.k322klen` = function(x) 1L,
            `[.k322env` = function(x, ...) { e <- new.env(); class(e) <- "data.frame"; e })
  for (n in names(m)) assign(n, m[[n]], envir = globalenv())
  on.exit(rm(list = names(m), envir = globalenv()))
  attrape <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r, error = function(e) e)
  d <- BASE; d$entree[2L] <- as.Date(NA)
  dk <- structure(d, class = c("k322klen", "data.frame"))
  PLAN <- list(
    transition = VD, periode = PER, delai_declaration = 0,
    segmentation = "sexe",
    validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
    etapes = list(donnees = list(exclusions = "entree_manquante"),
                  exposition = list(convention = "plus_fine", par_annee = FALSE),
                  brut = list(estimateurs = "poisson", niveau = 0.95)))
  verifier("#322 revue finale : length(unclass()) de l'extraction du témoin k322klen (1) diffère de celui des noms (8), égal à celui de l'entrée",
           identical(vapply(list(dk[-2L, , drop = FALSE]), function(e) c(length(unclass(e)), length(attr(e, "names", exact = TRUE))),
                            integer(2L))[, 1L], c(1L, 8L)) && length(unclass(dk)) == 8L)
  PREF_E <- "Les lignes conserv\u00e9es, extraites des donn\u00e9es par la m\u00e9thode \u00ab [ \u00bb de la classe "
  SUFF_E <- " : le moteur ne corrige pas une extraction fausse ; passer un data.frame dont la m\u00e9thode \u00ab [ \u00bb rend exactement les lignes demand\u00e9es (ou qui n'a pas de m\u00e9thode \u00ab [ \u00bb propre)."
  msg <- paste0(PREF_E, "k322klen/data.frame, comptent 3 ligne(s) comme demand\u00e9 mais n'ont pas les colonnes des donn\u00e9es ",
                "(liste de 1 colonne(s) pour 8 nom(s) de colonne)", SUFF_E)
  SUJET_IE <- paste0("Les lignes relues par l'\u00e9tape \u00ab importance_exclusions \u00bb (lignes exclues et, sous ",
                     "l'unit\u00e9 t\u00eate, lignes conserv\u00e9es des m\u00eames t\u00eates)")
  details_k <- list(cause = "1 bis", classe = class(dk), classe_rendue = class(dk), lignes = 3L, attendu = 3L, colonnes = character(0),
                    colonne = character(0), position = integer(0), lignes_colonne = numeric(0))
  chemins <- list(
    outil = function(x) tablexp:::controler_lignes_extraites(x, x[-2L, , drop = FALSE], c(1L, 3L, 4L), ROLES),
    preparer_donnees = function(x) prep(x, exclusions = "entree_manquante"),
    construire_table = function(x) construire_table(x, ROLES, PLAN))
  for (ch in names(chemins)) {
    r <- attrape(chemins[[ch]](dk))
    verifier(sprintf("#322 revue finale, %s : entrée de classe dont length() ment -> refus donnees_mal_formees du module donnees (colonnes), non l'erreur R de names", ch),
             if (is.null(r)) "aucun refus"
             else if (!inherits(r, "refus_tablexp")) sprintf("condition %s : %s", class(r)[1L], conditionMessage(r))
             else if (!identical(r$module, "donnees") || !identical(r$motif, "donnees_mal_formees")) sprintf("%s / %s", r$module, r$motif)
             else if (!identical(conditionMessage(r), msg)) paste("message :", conditionMessage(r))
             else if (!identical(Encoding(conditionMessage(r)), "UTF-8")) "message non marqu\u00e9 UTF-8"
             else if (!identical(r$details, details_k)) paste("details :", paste(deparse(r$details), collapse = " "))
             else TRUE)
  }
  r <- attrape(tablexp:::controler_lignes_extraites(dk, dk[-2L, , drop = FALSE], c(1L, 3L, 4L), ROLES, etape = "importance_exclusions"))
  verifier("#322 revue finale, outil, etape importance_exclusions : m\u00eame refus sous le module importance_exclusions (constat de #345)",
           inherits(r, "refus_tablexp") && identical(r$module, "importance_exclusions") && identical(r$motif, "donnees_mal_formees") &&
             identical(conditionMessage(r),
                       sub("Les lignes conserv\u00e9es", SUJET_IE, msg, fixed = TRUE)) &&
             identical(r$details, details_k))
  # Témoin : entrée de classe exactement « data.frame », extraction faite sous un length.data.frame qui ment
  # (posé dans globalenv() le temps de l'extraction seul, puis retiré) : même cause, variante sans classe de colonne
  # attribuée (le nombre de colonnes de la liste, 1, n'est pas celui des noms, 8), sans erreur R.
  assign("length.data.frame", function(x) 1L, envir = globalenv())
  ex <- tryCatch(d[-2L, , drop = FALSE], error = function(e) e)
  rm(list = "length.data.frame", envir = globalenv())
  verifier("#322 revue finale : length.data.frame de session retir\u00e9e de globalenv() apr\u00e8s l'extraction",
           !exists("length.data.frame", envir = globalenv(), inherits = FALSE))
  r <- if (inherits(ex, "error")) ex else attrape(tablexp:::controler_lignes_extraites(d, ex, c(1L, 3L, 4L), ROLES))
  verifier("#322 revue finale, outil : entr\u00e9e exactement data.frame, extraction sous length.data.frame qui ment -> refus donnees_mal_formees du module donnees (colonnes, sans classe de colonne), non l'erreur R de names",
           if (inherits(ex, "error")) paste("extraction :", conditionMessage(ex))
           else if (!identical(c(length(unclass(ex)), length(attr(ex, "names", exact = TRUE))), c(1L, 8L))) "extraction de forme inattendue"
           else if (is.null(r)) "aucun refus"
           else if (!inherits(r, "refus_tablexp")) sprintf("condition %s : %s", class(r)[1L], conditionMessage(r))
           else if (!identical(r$module, "donnees") || !identical(r$motif, "donnees_mal_formees")) sprintf("%s / %s", r$module, r$motif)
           else if (!identical(conditionMessage(r), sub("k322klen/data.frame", "data.frame", msg, fixed = TRUE))) paste("message :", conditionMessage(r))
           else if (!identical(r$details, list(cause = "1 bis", classe = "data.frame", classe_rendue = "data.frame", lignes = 3L, attendu = 3L,
                                               colonnes = character(0), colonne = character(0), position = integer(0),
                                               lignes_colonne = numeric(0))))
             paste("details :", paste(deparse(r$details), collapse = " "))
           else TRUE)
  # Témoin : environnement classé « data.frame » rendu par `[`, refus (0) sans erreur R.
  e <- new.env(); class(e) <- "data.frame"
  for (et in c("donnees", "importance_exclusions")) {
    r <- attrape(tablexp:::controler_lignes_extraites(BASE, e, 1:3, ROLES, etape = et))
    verifier(sprintf("#322 revue finale, %s : environnement classé data.frame rendu par `[` -> refus (0) donnees_mal_formees, non une erreur R", et),
             if (is.null(r)) "aucun refus"
             else if (!inherits(r, "refus_tablexp")) sprintf("condition %s : %s", class(r)[1L], conditionMessage(r))
             else if (!identical(r$module, et) || !identical(r$motif, "donnees_mal_formees")) sprintf("%s / %s", r$module, r$motif)
             else grepl("ne sont pas un data.frame", conditionMessage(r), fixed = TRUE) && identical(r$details$cause, "0"))
  }
  de <- structure(d, class = c("k322env", "data.frame"))
  r <- attrape(prep(de, exclusions = "entree_manquante"))
  verifier("#322 revue finale, preparer_donnees : `[` qui rend un environnement classé data.frame -> refus (0) du module donnees",
           inherits(r, "refus_tablexp") && identical(r$module, "donnees") && identical(r$motif, "donnees_mal_formees") &&
             grepl("ne sont pas un data.frame", conditionMessage(r), fixed = TRUE) && identical(r$details$cause, "0"))
})
verifier("#322 revue finale : les méthodes de session sont retirées de globalenv()",
         !any(vapply(c("length.k322klen", "[.k322env"), exists, logical(1L), envir = globalenv(), inherits = FALSE)))
# Constat du refus (1 bis) d'une extraction dont la liste n'a pas autant
# d'éléments que ses noms (#345 ; spécification d'actuary-approfondi,
# commentaire de #345) : le constat commun de F344 (constat_colonnes_lues(),
# « liste de N colonne(s) pour M nom(s) de colonne ») remplace toute la
# parenthèse, même si les noms diffèrent aussi de ceux de l'entrée ; motif,
# module et details inchangés. Entrée exactement data.frame, extraction tirée
# d'une classe dont length() ment. Avant (mesuré à e14d33e) : « mêmes noms de
# colonnes, dans un autre ordre ou répétés » (corps de l'issue), « absente(s) :
# « b » ; en trop : « z » » (noms différents), « 3 colonne(s) au lieu de 2 ;
# en trop : « c » » (liste de 2 éléments, égale au nombre de colonnes de
# l'entrée, pour 3 noms : tue le mutant qui jugerait la cohérence sur le nombre
# de colonnes de l'entrée). Témoins : extraction juste admise ; liste cohérente
# aux noms différents, constat des noms inchangé.
local({
  m <- list(`length.k345a` = function(x) 1L, `length.k345z` = function(x) 1L, `length.k345d` = function(x) 2L)
  for (n in names(m)) assign(n, m[[n]], envir = globalenv())
  on.exit(rm(list = names(m), envir = globalenv()))
  attrape <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r, error = function(e) e)
  d <- data.frame(a = 1:3, b = 4:6)
  extraire <- function(x, cl) { x <- structure(x, class = c(cl, "data.frame")); x[1:3, , drop = FALSE] }
  ea <- extraire(d, "k345a")
  ez <- extraire(data.frame(a = 1:3, z = 4:6), "k345z")
  ed <- extraire(data.frame(a = 1:3, b = 4:6, c = 7:9), "k345d")
  verifier("#345 formes des extractions : listes de 1, 1 et 2 \u00e9l\u00e9ments pour 2, 2 et 3 noms",
           identical(lapply(list(ea, ez, ed), function(e) list(length(unclass(e)), attr(e, "names", exact = TRUE))),
                     list(list(1L, c("a", "b")), list(1L, c("a", "z")), list(2L, c("a", "b", "c")))))
  PREF <- "Les lignes conserv\u00e9es, extraites des donn\u00e9es par la m\u00e9thode \u00ab [ \u00bb de la classe data.frame, "
  SUJET_IE <- paste0("Les lignes relues par l'\u00e9tape \u00ab importance_exclusions \u00bb (lignes exclues et, sous ",
                     "l'unit\u00e9 t\u00eate, lignes conserv\u00e9es des m\u00eames t\u00eates), extraites des donn\u00e9es par la ",
                     "m\u00e9thode \u00ab [ \u00bb de la classe data.frame, ")
  MILIEU <- "comptent 3 ligne(s) comme demand\u00e9 mais n'ont pas les colonnes des donn\u00e9es ("
  SUFF <- paste0(") : le moteur ne corrige pas une extraction fausse ; passer un data.frame dont la m\u00e9thode \u00ab [ \u00bb ",
                 "rend exactement les lignes demand\u00e9es (ou qui n'a pas de m\u00e9thode \u00ab [ \u00bb propre).")
  details <- function(cl, colonne) list(cause = "1 bis", classe = "data.frame", classe_rendue = c(cl, "data.frame"), lignes = 3L, attendu = 3L,
                                        colonnes = character(0), colonne = colonne, position = integer(0),
                                        lignes_colonne = numeric(0))
  cas <- list(
    list(nom = "corps de l'issue (1 colonne pour 2 noms)", ex = ea, etape = "donnees",
         msg = paste0(PREF, MILIEU, "liste de 1 colonne(s) pour 2 nom(s) de colonne", SUFF), details = details("k345a", character(0))),
    list(nom = "liste incoh\u00e9rente et noms diff\u00e9rents (a, z)", ex = ez, etape = "donnees",
         msg = paste0(PREF, MILIEU, "liste de 1 colonne(s) pour 2 nom(s) de colonne", SUFF), details = details("k345z", "b")),
    list(nom = "liste de 2 \u00e9l\u00e9ments (nombre de colonnes de l'entr\u00e9e) pour 3 noms", ex = ed, etape = "donnees",
         msg = paste0(PREF, MILIEU, "liste de 2 colonne(s) pour 3 nom(s) de colonne", SUFF), details = details("k345d", character(0))),
    list(nom = "etape importance_exclusions, noms diff\u00e9rents", ex = ez, etape = "importance_exclusions",
         msg = paste0(SUJET_IE, MILIEU, "liste de 1 colonne(s) pour 2 nom(s) de colonne", SUFF), details = details("k345z", "b")))
  for (cc in cas) {
    r <- attrape(tablexp:::controler_lignes_extraites(d, cc$ex, 1:3, c(age = "a"), etape = cc$etape))
    verifier(sprintf("#345 %s -> refus donnees_mal_formees, constat commun de F344, message et details exacts", cc$nom),
             if (is.null(r)) "aucun refus"
             else if (!inherits(r, "refus_tablexp")) sprintf("condition %s : %s", class(r)[1L], conditionMessage(r))
             else if (!identical(r$module, cc$etape) || !identical(r$motif, "donnees_mal_formees")) sprintf("%s / %s", r$module, r$motif)
             else if (!identical(conditionMessage(r), cc$msg)) paste("message :", conditionMessage(r))
             else if (!identical(Encoding(conditionMessage(r)), "UTF-8")) "message non marqu\u00e9 UTF-8"
             else if (!identical(r$details, cc$details)) paste("details :", paste(deparse(r$details), collapse = " "))
             else TRUE)
  }
  # Témoin d'ordre : liste incohérente et décompte de lignes faux (2 pour 3) : refus (1), avant le (1 bis) ; le
  # constat commun ne remonte pas avant le décompte des lignes.
  e2 <- structure(d, class = c("k345a", "data.frame"))[1:2, , drop = FALSE]
  r <- attrape(tablexp:::controler_lignes_extraites(d, e2, 1:3, c(age = "a")))
  verifier("#345 t\u00e9moin d'ordre : liste incoh\u00e9rente (1 pour 2) et 2 lignes pour 3 -> refus (1) du d\u00e9compte, non le constat commun",
           if (!identical(c(length(unclass(e2)), length(attr(e2, "names", exact = TRUE))), c(1L, 2L))) "extraction de forme inattendue"
           else if (!inherits(r, "refus_tablexp")) "aucun refus"
           else if (!identical(conditionMessage(r),
                               paste0(PREF, "comptent 2 ligne(s) au lieu de 3", sub(")", "", SUFF, fixed = TRUE))))
             paste("message :", conditionMessage(r))
           else identical(r$details, list(cause = "1", classe = "data.frame", classe_rendue = c("k345a", "data.frame"), lignes = 2L,
                                          attendu = 3L, colonnes = character(0), colonne = character(0),
                                          position = integer(0), lignes_colonne = numeric(0))))
  # Témoins : extraction juste (admise) ; liste cohérente aux noms différents (constat des noms, inchangé).
  r <- attrape(tablexp:::controler_lignes_extraites(d, d[1:3, , drop = FALSE], 1:3, c(age = "a")))
  verifier("#345 t\u00e9moin : extraction juste -> admise", if (is.null(r)) TRUE else paste("condition :", conditionMessage(r)))
  r <- attrape(tablexp:::controler_lignes_extraites(d, data.frame(a = 1:3, z = 4:6), 1:3, c(age = "a")))
  verifier("#345 t\u00e9moin : liste coh\u00e9rente aux noms diff\u00e9rents -> constat des noms inchang\u00e9",
           inherits(r, "refus_tablexp") &&
             identical(conditionMessage(r),
                       paste0(sub("data.frame, ", "data.frame, qui applique \u00e0 chaque colonne la m\u00e9thode \u00ab [ \u00bb de sa classe, ",
                                  PREF, fixed = TRUE),
                              MILIEU, "absente(s) : \u00ab b \u00bb ; en trop : \u00ab z \u00bb ; colonne \u00ab b \u00bb (position 2, classe ",
                              "integer), premi\u00e8re position o\u00f9 l'extraction s'\u00e9carte des donn\u00e9es) : le moteur ne corrige ",
                              "pas une extraction fausse ; passer un data.frame dont les colonnes cit\u00e9es (classe integer) ont une ",
                              "m\u00e9thode \u00ab [ \u00bb qui rend exactement les lignes demand\u00e9es (ou n'ont pas de m\u00e9thode ",
                              "\u00ab [ \u00bb propre).")) &&
             identical(r$details, list(cause = "1 bis", classe = "data.frame", classe_rendue = "data.frame", lignes = 3L, attendu = 3L,
                                       colonnes = character(0), colonne = "b", position = integer(0),
                                       lignes_colonne = numeric(0))))
})
verifier("#345 les m\u00e9thodes de session sont retir\u00e9es de globalenv()",
         !any(vapply(c("length.k345a", "length.k345z", "length.k345d"), exists, logical(1L), envir = globalenv(), inherits = FALSE)))
# Champ cause des details du refus donnees_mal_formees d'une extraction (#369 ;
# avis d'actuary du 28/11/2026) : le contrôle en défaut de
# controler_lignes_extraites(), character(1) parmi "0", "1", "1 bis", "2", "3 a",
# "3 b", premier champ des details, aux deux étapes appelantes. Une entrée
# data.frame ordinaire et une extraction construite à la main par cause
# (valeurs écrites à la main) ; ordre des champs : cause en premier, neuf champs.
local({
  d <- data.frame(a = 1:3, s = factor(c("x", "y", "x")))
  ro <- c(age = "a", sexe = "s")
  bad <- d; bad$s <- structure(c(1L, 2L, 99L), levels = c("x", "y"), class = "factor")
  perm <- d; perm$a <- 3:1
  court <- structure(list(a = 1:3, s = d$s[1:2]), class = "data.frame", row.names = 1:3)
  cas <- list(list("0", NULL), list("1", d[1:2, ]), list("1 bis", d[, "a", drop = FALSE]),
              list("2", court), list("3 a", bad), list("3 b", perm))
  for (e in c("donnees", "importance_exclusions")) for (c1 in cas) {
    r <- tryCatch(tablexp:::controler_lignes_extraites(d, c1[[2L]], 1:3, ro, etape = e), refus_tablexp = function(r) r)
    verifier(sprintf("#369 appel direct, \u00e9tape %s, cause %s -> refus donnees_mal_formees, details$cause \"%s\" en premier champ (neuf champs)", e, c1[[1L]], c1[[1L]]),
             if (!inherits(r, "refus_tablexp")) "aucun refus"
             else if (!identical(r$module, e) || !identical(r$motif, "donnees_mal_formees")) sprintf("%s / %s", r$module, r$motif)
             else if (!identical(names(r$details), c("cause", "classe", "classe_rendue", "lignes", "attendu", "colonnes",
                                                     "colonne", "position", "lignes_colonne"))) paste(names(r$details), collapse = ",")
             else identical(r$details$cause, c1[[1L]]))
  }
})
# Cohérence de la liste des colonnes et de ses noms à l'entrée (#344, F344 ;
# spécification d'actuary-approfondi, commentaire de #344) : sous une classe
# dont length() ment, `[.data.frame` rend une liste de 1 (ou 3) élément(s)
# munie de huit noms. Passée en entrée, elle levait l'erreur R « 'names'
# attribute [8] must be the same length as the vector [1] » (mesuré à
# e76b75b, appel direct, controler_roles() et construire_table()) ; elle
# reçoit le refus donnees_mal_formees de l'étape donnees, premier contrôle de
# controler_lignes_donnees(), avant nrow() et les noms de lignes. Messages
# attendus écrits à la main (texte de la spécification) ; littéraux non ASCII
# en \u00XX. Témoins : data.frame nu et sous-classes à méthode « [ » correcte,
# admis, mêmes grandeurs que le data.frame nu. Précondition de
# decomptes_colonnes() : erreur de programmation sur une liste incohérente.
local({
  m <- list(length.k344n1 = function(x) 1L, length.k344n3 = function(x) 3L,
            dim.k344nr = function(x) c(99L, 8L),
            `[.k344ok` = function(x, i, j, ..., drop = TRUE) NextMethod(),
            `[.k344reset` = function(x, i, j, ..., drop = TRUE) {
              r <- NextMethod(); attr(r, "row.names") <- seq_len(.row_names_info(r, 2L)); attr(r, "histo") <- "extrait"; r },
            `[.k344attr` = function(x, i, j, ..., drop = TRUE) { r <- NextMethod(); attr(r, "histo") <- "extrait"; r })
  for (n in names(m)) assign(n, m[[n]], envir = globalenv())
  on.exit(rm(list = names(m), envir = globalenv()))
  attrape <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r, error = function(e) e)
  avertissements <- function(expr) {
    n <- 0L
    withCallingHandlers(attrape(expr), warning = function(w) { n <<- n + 1L; invokeRestart("muffleWarning") })
    n
  }
  PLAN <- list(
    transition = VD, periode = PER, delai_declaration = 0,
    segmentation = "sexe",
    validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
    etapes = list(donnees = list(exclusions = character(0)),
                  exposition = list(convention = "plus_fine", par_annee = FALSE),
                  brut = list(estimateurs = "poisson", niveau = 0.95)))
  chemins <- list(controler_lignes_donnees = function(d) tablexp:::controler_lignes_donnees(d),
                  controler_roles = function(d) tablexp:::controler_roles(d, ROLES, "sexe"),
                  construire_table = function(d) construire_table(d, ROLES, PLAN))
  PREF <- paste0("Les donn\u00e9es sont un data.frame mal form\u00e9 : la liste de ses colonnes et ses noms de colonnes ",
                 "n'ont pas la m\u00eame longueur (")
  SUFF <- paste0("). Le moteur ne choisit pas entre ces d\u00e9comptes, et ne les corrige pas : passer un data.frame ",
                 "dont la liste des colonnes et les noms de colonnes ont la m\u00eame longueur.")
  x1 <- structure(BASE, class = c("k344n1", "data.frame"))[-2L, , drop = FALSE]
  x3 <- structure(BASE, class = c("k344n3", "data.frame"))[-2L, , drop = FALSE]
  # Liste incohérente, noms de lignes (7) et nrow() (99) discordants avec les colonnes : la cohérence est jugée la première.
  xnr <- x1; attr(xnr, "row.names") <- 1:7; class(xnr) <- c("k344nr", "k344n1", "data.frame")
  verifier("#344 : entr\u00e9es de forme attendue (1 et 3 colonnes de liste pour 8 noms ; noms de lignes 7 et nrow() 99 pour la troisi\u00e8me)",
           identical(c(length(unclass(x1)), length(attr(x1, "names", exact = TRUE))), c(1L, 8L)) &&
             identical(c(length(unclass(x3)), length(attr(x3, "names", exact = TRUE))), c(3L, 8L)) &&
             identical(.row_names_info(xnr, 2L), 7L) && identical(nrow(xnr), 99L))
  cas <- list(
    list("1 colonne(s) pour 8 nom(s)", x1, "liste de 1 colonne(s) pour 8 nom(s) de colonne ; classe k344n1/data.frame",
         list(classe = c("k344n1", "data.frame"), nombre_colonnes = 1L, nombre_noms = 8L)),
    list("3 colonne(s) pour 8 nom(s)", x3, "liste de 3 colonne(s) pour 8 nom(s) de colonne ; classe k344n3/data.frame",
         list(classe = c("k344n3", "data.frame"), nombre_colonnes = 3L, nombre_noms = 8L)),
    list("1 colonne(s) pour 8 nom(s), noms de lignes et nrow() discordants", xnr,
         "liste de 1 colonne(s) pour 8 nom(s) de colonne ; classe k344nr/k344n1/data.frame",
         list(classe = c("k344nr", "k344n1", "data.frame"), nombre_colonnes = 1L, nombre_noms = 8L)))
  for (c1 in cas) for (k in names(chemins)) {
    x <- attrape(chemins[[k]](c1[[2L]]))
    verifier(sprintf("#344 %s : %s -> refus donnees_mal_formees du module donnees, message et details exacts, une ligne marqu\u00e9e UTF-8, 0 avertissement R (avant : erreur R de names)", c1[[1L]], k), {
      if (is.null(x)) "aucun refus"
      else if (!inherits(x, "refus_tablexp")) sprintf("condition %s : %s", class(x)[1L], conditionMessage(x))
      else if (!identical(x$module, "donnees") || !identical(x$motif, "donnees_mal_formees")) sprintf("%s / %s", x$module, x$motif)
      else if (!identical(conditionMessage(x), paste0(PREF, c1[[3L]], SUFF))) paste("message :", conditionMessage(x))
      else if (grepl("[\n\v\f]", conditionMessage(x)) || !validUTF8(conditionMessage(x)) ||
               !identical(Encoding(conditionMessage(x)), "UTF-8")) "message sur plusieurs lignes ou non marqu\u00e9 UTF-8"
      else if (!identical(x$details, c1[[4L]])) paste("details :", paste(deparse(x$details), collapse = " "))
      else if (avertissements(chemins[[k]](c1[[2L]])) != 0L) "avertissement R"
      else TRUE
    })
  }
  # Ordre (reprise de l'audit léger, mutant M2) : la cohérence est jugée avant nrow(), donc avant dim(). Sous une
  # classe dont dim() compte ses appels puis lève une erreur, la liste incohérente reçoit le refus de cohérence et
  # dim() n'est jamais appelée, par les trois chemins.
  appels_dim <- 0L
  assign("dim.k344dim", function(x) { appels_dim <<- appels_dim + 1L; stop("dim.k344dim appel\u00e9e") }, envir = globalenv())
  xdim <- x1; class(xdim) <- c("k344dim", "k344n1", "data.frame")
  for (k in names(chemins)) {
    appels_dim <- 0L
    x <- attrape(chemins[[k]](xdim))
    verifier(sprintf("#344 ordre : liste incoh\u00e9rente sous une classe dont dim() l\u00e8ve une erreur, %s -> refus de coh\u00e9rence, 0 appel \u00e0 dim()", k), {
      if (is.null(x)) "aucun refus"
      else if (!inherits(x, "refus_tablexp")) sprintf("condition %s : %s", class(x)[1L], conditionMessage(x))
      else if (!identical(x$motif, "donnees_mal_formees") ||
               !identical(conditionMessage(x), paste0(PREF, "liste de 1 colonne(s) pour 8 nom(s) de colonne ; classe k344dim/k344n1/data.frame", SUFF)))
        paste("refus :", x$motif, conditionMessage(x))
      else if (appels_dim != 0L) sprintf("dim() appel\u00e9e %d fois", appels_dim)
      else TRUE
    })
  }
  rm(list = "dim.k344dim", envir = globalenv())
  verifier("#344 : decomptes_colonnes() sur une liste incoh\u00e9rente -> erreur de programmation (stop()), non l'erreur R de names", {
    e <- tryCatch({ tablexp:::decomptes_colonnes(x1); NULL }, error = function(e) e)
    if (is.null(e)) "aucune erreur"
    else if (inherits(e, "refus_tablexp")) "refus au lieu d'une erreur de programmation"
    else grepl("erreur de programmation", conditionMessage(e), fixed = TRUE) &&
      !grepl("'names' attribute", conditionMessage(e), fixed = TRUE)
  })
  verifier("#344 : colonnes_lues() d'une liste sans attribut names : autant de noms (vides) que de colonnes, coh\u00e9rente",
           identical(tablexp:::colonnes_lues(structure(list(1:2, 3:4), class = "data.frame", row.names = 1:2)),
                     list(nombre_colonnes = 2L, nombre_noms = 2L, coherente = TRUE)))
  # Témoins : data.frame nu et sous-classes à méthode « [ » correcte, admis ; objet construit identical() à celui du
  # data.frame nu hors `execution` (horodatage, durée, session) et empreinte du code, la seule différence admise étant
  # la classe de lignes_conservees (celle de l'entrée, sans autre attribut).
  X0 <- construire_table(BASE, ROLES, PLAN)
  net <- function(x) { x$execution <- NULL; x$fiche$empreintes$code <- NULL; x }
  verifier("#344 t\u00e9moin : controler_lignes_donnees(BASE) rend TRUE", isTRUE(tablexp:::controler_lignes_donnees(BASE)))
  for (k in c("k344ok", "k344reset", "k344attr")) {
    d <- structure(BASE, class = c(k, "data.frame"))
    verifier(sprintf("#344 t\u00e9moin : classe %s, admise par controler_lignes_donnees() et construire_table() ; objet construit identical() \u00e0 celui du data.frame nu hors execution et empreinte du code (lignes_conservees de classe %s/data.frame), 0 avertissement R", k, k), {
      r <- attrape(tablexp:::controler_lignes_donnees(d))
      x <- tryCatch(construire_table(d, ROLES, PLAN), error = function(e) e)
      if (!is.null(r)) sprintf("controler_lignes_donnees : %s", conditionMessage(r))
      else if (inherits(x, "error")) sprintf("construire_table : %s", conditionMessage(x))
      else if (!identical(class(x$etapes$donnees$resultat$lignes_conservees), c(k, "data.frame")))
        paste("classe de lignes_conservees :", paste(class(x$etapes$donnees$resultat$lignes_conservees), collapse = "/"))
      else {
        y <- net(x); class(y$etapes$donnees$resultat$lignes_conservees) <- "data.frame"
        if (!identical(y, net(X0))) paste("objet diff\u00e9rent du t\u00e9moin :", paste(all.equal(y, net(X0)), collapse = " | "))
        else if (avertissements(construire_table(d, ROLES, PLAN)) != 0L) "avertissement R"
        else TRUE
      }
    })
  }
})
verifier("#344 : les m\u00e9thodes de session sont retir\u00e9es de globalenv()",
         !any(vapply(c("length.k344n1", "length.k344n3", "dim.k344nr", "dim.k344dim", "[.k344ok", "[.k344reset", "[.k344attr"),
                     exists, logical(1L), envir = globalenv(), inherits = FALSE)))
# Colonne de rôle de type conforme sous un nom d'encodage bytes, à
# preparer_donnees() (#140, suite de #128) : lue par lire_champ(), sans erreur
# R ; observations et lignes conservées égales à celles du même jeu sous le
# nom d'origine. Avant #140, `[[.data.frame` levait « translating strings with
# "bytes" encoding is not allowed » dans les six lecteurs de colonne locaux
# (contre-épreuve : ce test échoue sur le code antérieur). Une erreur R est
# rendue, non propagée. Les trois recettes ; le data.frame est assemblé sans
# `[[<-` ni `$<-`, qui lèveraient la même erreur.
local({
  renomme <- function(d, ancien, nom) {
    l <- unclass(d); names(l)[names(l) == ancien] <- nom
    structure(l, class = "data.frame", row.names = seq_len(nrow(d)))
  }
  prepare <- function(d, roles, p, segmentation, exclusions = character(0))
    preparer_donnees(d, roles, p, segmentation, exclusions, tablexp:::controler_roles(d, roles, segmentation))
  G3 <- D(c("2014-12-31", "2015-12-31", "2016-12-31"))
  p_ldc <- tablexp:::valeurs_parametres_donnees(VD, PER, 0)
  AG <- data.frame(sexe = c("H", "F", "H", "F"), age = c(60L, 60L, 61L, 61L), ec = c(100, 90, 95, 85),
                   d = c(1, 0, 2, 1), stringsAsFactors = FALSE)
  ST <- data.frame(id = c("A", "A", "A", "B", "B", "B"),
                   t = c("inventaire", "inventaire", "inventaire", "inventaire", "inventaire", "evenement"),
                   di = c(G3, G3[1:2], D(NA)), sx = c("H", "H", "H", "F", "F", "F"),
                   seg = c("a", "a", "a", "b", "b", "b"),
                   n = D(c(rep("1950-03-01", 3), rep("1960-07-15", 3))), an = c(rep(1950L, 3), rep(1960L, 3)),
                   s = D(c(NA, NA, NA, NA, NA, "2016-05-01")), c = c(NA, NA, NA, NA, NA, "deces"),
                   stringsAsFactors = FALSE)
  CAS <- list(
    lignes_dates_completes = list(BASE, ROLES, "sexe", p_ldc),
    agregats = list(AG, c(sexe = "sexe", age = "age", exposition_centrale = "ec", evenements = "d"), "sexe", p_ldc),
    stocks_successifs = list(ST, c(id_tete = "id", sexe = "sx", date_naissance = "n", annee_naissance = "an",
                                   type_ligne = "t", date_inventaire = "di", date_sortie = "s", cause_sortie = "c",
                                   segment = "seg"),
                             "segment", tablexp:::valeurs_parametres_donnees(VD, PER, 0, G3)))
  for (recette in names(CAS)) {
    k <- CAS[[recette]]
    ref <- prepare(k[[1L]], k[[2L]], k[[4L]], k[[3L]])
    for (role in names(k[[2L]])) {
      x <- tryCatch(prepare(renomme(k[[1L]], k[[2L]][[role]], OCTETS), replace(k[[2L]], role, OCTETS),
                            k[[4L]], k[[3L]]), error = function(e) e)
      verifier(sprintf("preparer_donnees, recette %s, colonne du rôle %s sous un nom d'encodage bytes : sans erreur R, observations et lignes conservées égales", recette, role),
               if (inherits(x, "error")) conditionMessage(x)
               else identical(x$resultat$observations, ref$resultat$observations) &&
                 identical(x$resultat$numeros_conserves, ref$resultat$numeros_conserves) &&
                 identical(x$resultat$observation_des_lignes, ref$resultat$observation_des_lignes))
    }
  }
  # Chemin des exclusions (retrait de lignes d'un data.frame aux noms bytes).
  d <- BASE; d$sexe[2L] <- NA
  x <- tryCatch(prepare(renomme(d, "sexe", OCTETS), replace(ROLES, "sexe", OCTETS), p_ldc, "sexe", "sexe_manquant"),
                error = function(e) e)
  verifier("preparer_donnees, ligne exclue (sexe_manquant), colonne sexe sous un nom d'encodage bytes : sans erreur R, une ligne exclue, lignes conservées 1, 3, 4",
           if (inherits(x, "error")) conditionMessage(x)
           else identical(x$resultat$nombre_lignes_exclues, 1L) && identical(x$resultat$numeros_conserves, c(1L, 3L, 4L)))
})
d <- BASE; d$an <- c(1950.5, 1960, 1945, 1945)
verifier("type incompatible : annee_naissance non entière",
         leve_refus(prep(d = d, roles = c(ROLES, annee_naissance = "an")), "type_incompatible"))
d <- BASE; d$contrat <- c(1, 2, 3, 4)
verifier("identifiant double entier fini : admis", is.list(prep(d = d)))
d <- BASE; d$sexe <- factor(d$sexe); d$cause <- factor(d$cause)
verifier("sexe et cause en facteur : admis", is.list(prep(d = d)))
x <- refus(prep(roles = ROLES[names(ROLES) != "date_naissance"]))
verifier("rôle requis de la recette absent : refus aucune_recette, message nomme la recette et le rôle absent",
         identical(x$motif, "aucune_recette") &&
           isTRUE(contient(x, "lignes_dates_completes", "date_naissance")) &&
           identical(x$details$role, list(lignes_dates_completes = "date_naissance")))
x <- refus(prep(segmentation = c("sexe", "segment")))
verifier("rôle employé par la segmentation absent : refus role_requis_manquant, message nomme rôle et recette",
         identical(x$motif, "role_requis_manquant") && isTRUE(contient(x, "segment", "lignes_dates_completes")))
verifier("sexe dans la segmentation sans rôle sexe : refus role_requis_manquant",
         leve_refus(prep(roles = ROLES[names(ROLES) != "sexe"]), "role_requis_manquant"))

# --- paramètres de l'étape ----------------------------------------------------

verifier("transition inconnue : refus transition_inconnue",
         leve_refus(prep(transition = list(depart = "vivant", arrivee = "rachat")), "transition_inconnue"))
verifier("transition en chaîne : refus transition_inconnue",
         leve_refus(prep(transition = "vivant_decede"), "transition_inconnue"))
verifier("période en chaînes : refus periode_invalide",
         leve_refus(prep(periode = list(debut = "2015-01-01", fin = "2024-12-31")), "periode_invalide"))
for (dl in list(-1, 1.5, NA_real_, "0", c(0, 1)))
  verifier(sprintf("délai %s : refus delai_invalide", deparse(dl)),
           leve_refus(prep(delai = dl), "delai_invalide"))
verifier("délai 3653 j (fin effective 2014-12-31 < début) : refus periode_vide",
         leve_refus(prep(delai = 3653), "periode_vide"))
verifier("délai 3652 j (fin effective = début) : admis", is.list(prep(delai = 3652)))
verifier("segmentation hors {sexe, segment} : refus segmentation_invalide",
         leve_refus(prep(segmentation = "age"), "segmentation_invalide"))
verifier("exclusions non chaînes : refus exclusions_invalides",
         leve_refus(prep(exclusions = NULL), "exclusions_invalides"))
x <- refus(prep(exclusions = c("naissance_manquante", "motif_invente")))
verifier("code d'exclusion inconnu : refus exclusion_inconnue, message nomme le code",
         identical(x$motif, "exclusion_inconnue") && isTRUE(contient(x, "motif_invente")))

# --- motifs de ligne : refus par défaut, puis exclusion déclarée -------------

# Pour chaque cas : base modifiée, rôles, motif attendu, numéros de ligne
# attendus (calculés à la main).
avec <- function(...) { d <- BASE; m <- list(...); for (n in names(m)) d[[n]] <- m[[n]]; d }
CAS_LIGNES <- list(
  list(motif = "id_contrat_manquant", d = avec(contrat = c("C1", NA, "C3", "C4")), lignes = 2L),
  list(motif = "id_tete_manquant", d = avec(tete = c("T1", "T2", NA, "T3")), lignes = 3L),
  list(motif = "naissance_manquante", d = avec(naissance = D(c("1950-03-15", NA, "1945-06-06", "1945-06-06"))),
       lignes = 2L),
  list(motif = "entree_manquante", d = avec(entree = D(c(NA, "2020-03-01", "2016-01-01", "2019-01-01"))),
       lignes = 1L),
  list(motif = "sortie_manquante", d = avec(sortie = D(c(NA, NA, "2022-03-01", "2022-03-01"))), lignes = 1L),
  list(motif = "cause_manquante", d = avec(cause = c("rachat", NA, "deces", "deces")), lignes = 2L),
  list(motif = "cause_hors_modalites", d = avec(cause = c("Rachat", "en_cours", "deces", "deces")),
       lignes = 1L),
  list(motif = "sexe_manquant", d = avec(sexe = c(NA, "F", "H", "H")), lignes = 1L),
  list(motif = "sexe_hors_modalites", d = avec(sexe = c("H", "M", "H", "H")), lignes = 2L),
  list(motif = "naissance_apres_entree",
       d = avec(naissance = D(c("2016-01-02", "1960-07-01", "1945-06-06", "1945-06-06"))), lignes = 1L),
  list(motif = "sortie_avant_entree", d = avec(sortie = D(c("2015-12-31", NA, "2022-03-01", "2022-03-01"))),
       lignes = 1L),
  list(motif = "en_cours_avant_fin", d = avec(sortie = D(c("2019-12-31", "2024-12-30", "2022-03-01", "2022-03-01"))),
       lignes = 2L),
  list(motif = "age_aberrant", d = avec(naissance = D(c("1950-03-15", "1894-12-31", "1945-06-06", "1945-06-06"))),
       lignes = 2L),
  list(motif = "contrat_duplique", d = avec(contrat = c("C1", "C3", "C3", "C4")), lignes = 2:3),
  # Motifs qui demandent un rôle facultatif ou une segmentation (constat m3).
  list(motif = "segment_manquant", d = avec(segment = c("a", NA, "b", "b")),
       roles = c(ROLES, segment = "segment"), seg = c("sexe", "segment"), lignes = 2L),
  list(motif = "annee_naissance_incoherente", d = avec(an = c(1950L, 1961L, 1945L, 1945L)),
       roles = c(ROLES, annee_naissance = "an"), lignes = 2L),
  # Motifs de tête (T3 = lignes 3 et 4).
  list(motif = "tete_sexe_incoherent", d = avec(sexe = c("H", "F", "H", "F")), lignes = 3:4),
  list(motif = "tete_segment_incoherent", d = avec(segment = c("a", "a", "b", "c")),
       roles = c(ROLES, segment = "segment"), seg = c("sexe", "segment"), lignes = 3:4),
  list(motif = "tete_observee_apres_deces",
       d = avec(sortie = D(c("2019-12-31", NA, "2022-03-01", "2022-03-15")),
                cause = c("rachat", "en_cours", "deces", "autre")), lignes = 3:4)
)
for (cas in CAS_LIGNES) {
  cas_roles <- if (is.null(cas$roles)) ROLES else cas$roles
  cas_seg <- if (is.null(cas$seg)) "sexe" else cas$seg
  x <- refus(prep(d = cas$d, roles = cas_roles, segmentation = cas_seg))
  verifier(sprintf("%s : refus ligne_invalide, décompte %d, lignes %s, message", cas$motif,
                   length(cas$lignes), paste(cas$lignes, collapse = ",")),
           if (is.null(x)) "aucun refus" else if (!identical(x$motif, "ligne_invalide")) x$motif
           else if (!identical(names(x$details$decompte), cas$motif)) paste("motifs :", paste(names(x$details$decompte), collapse = ","))
           else if (!identical(unname(x$details$decompte), length(cas$lignes))) "décompte"
           else if (!identical(x$details$lignes[[cas$motif]], cas$lignes)) "numéros de ligne"
           else contient(x, cas$motif, sprintf("%d ligne(s)", length(cas$lignes)),
                         paste(cas$lignes, collapse = ", ")))
  r <- tryCatch(prep(d = cas$d, roles = cas_roles, segmentation = cas_seg, exclusions = cas$motif),
                refus_tablexp = function(e) e)
  verifier(sprintf("%s déclaré en exclusion : ligne(s) %s exclue(s), comptée(s), lignes conservées identical()",
                   cas$motif, paste(cas$lignes, collapse = ",")),
           if (inherits(r, "refus_tablexp")) paste("refus", r$motif, conditionMessage(r))
           else if (!identical(r$resultat$lignes_conservees, cas$d[-cas$lignes, , drop = FALSE])) "lignes conservées"
           else if (!identical(r$resultat$exclusions,
                               data.frame(motif = cas$motif, nombre = length(cas$lignes), stringsAsFactors = FALSE)))
             "décompte des exclusions"
           else if (!identical(r$resultat$lignes_exclues, stats::setNames(list(cas$lignes), cas$motif))) "liste des exclusions"
           else if (!identical(r$resultat$numeros_conserves, setdiff(seq_len(nrow(cas$d)), cas$lignes))) "numéros conservés"
           else if (!identical(r$resultat$nombre_lignes_exclues, length(cas$lignes))) "nombre de lignes exclues"
           else if (!any(r$avertissements$code == "exclusion")) "avertissement d'exclusion absent"
           else TRUE)
}
d <- avec(segment = c("a", NA, "b", "b"))
x <- refus(prep(d = d, roles = c(ROLES, segment = "segment"), segmentation = c("sexe", "segment")))
verifier("segment_manquant : refus ligne_invalide, ligne 2",
         identical(x$details$lignes$segment_manquant, 2L))
d <- avec(an = c(1950L, 1961L, 1945L, 1945L))
x <- refus(prep(d = d, roles = c(ROLES, annee_naissance = "an")))
verifier("annee_naissance_incoherente : refus, ligne 2 (1961 au lieu de 1960)",
         identical(x$details$lignes$annee_naissance_incoherente, 2L))
verifier("annee_naissance cohérente : admis",
         is.list(prep(d = avec(an = c(1950, 1960, 1945, 1945)), roles = c(ROLES, annee_naissance = "an"))))

# Égalités admises et motifs non levés sur NA.
verifier("naissance = entrée, sortie = entrée : admises",
         is.list(prep(d = avec(naissance = D(c("2016-01-01", "1960-07-01", "1945-06-06", "1945-06-06")),
                               sortie = D(c("2016-01-01", NA, "2022-03-01", "2022-03-01"))))))
verifier("en_cours avec sortie = fin ou postérieure : admis",
         is.list(prep(d = avec(sortie = D(c("2019-12-31", "2024-12-31", "2022-03-01", "2022-03-01"))))) &&
           is.list(prep(d = avec(sortie = D(c("2019-12-31", "2026-01-01", "2022-03-01", "2022-03-01"))))))
x <- refus(prep(d = avec(cause = c("rachat", NA, "deces", "deces"))))
verifier("cause NA et sortie NA : cause_manquante seule (sortie_manquante non levée)",
         identical(names(x$details$decompte), "cause_manquante"))
x <- refus(prep(d = avec(entree = D(c(NA, "2020-03-01", "2016-01-01", "2019-01-01")),
                         naissance = D(c("2030-01-01", "1960-07-01", "1945-06-06", "1945-06-06")))))
verifier("entrée NA : naissance_apres_entree non levée (comparaison à une date NA)",
         identical(names(x$details$decompte), "entree_manquante"))
# Âge aberrant : borne 130 (âge au dernier anniversaire à min(sortie, fin)).
verifier("age_aberrant : 129 ans à la fin (naissance 1895-01-01) admis",
         is.list(prep(d = avec(naissance = D(c("1950-03-15", "1895-01-01", "1945-06-06", "1945-06-06"))))))
x <- refus(prep(d = avec(naissance = D(c("1885-01-01", "1960-07-01", "1945-06-06", "1945-06-06")),
                         entree = D(c("2014-01-01", "2020-03-01", "2016-01-01", "2019-01-01")),
                         sortie = D(c("2014-12-31", NA, "2022-03-01", "2022-03-01")))))
verifier("age_aberrant : âge à la sortie (129 ans au 2014-12-31), non à la fin : admis",
         is.null(x))

# Exhaustivité : une ligne porte plusieurs motifs ; tous évalués.
d <- avec(sortie = D(c("2015-12-31", NA, "2022-03-01", "2022-03-01")),
          cause = c("Rachat", "en_cours", "deces", "deces"),
          sexe = c("H", "X", "H", "H"))
x <- refus(prep(d = d))
verifier("exhaustivité : ligne 1 porte cause_hors_modalites et sortie_avant_entree ; ligne 2 sexe_hors_modalites",
         identical(as.list(x$details$decompte),
                   list(cause_hors_modalites = 1L, sexe_hors_modalites = 1L, sortie_avant_entree = 1L)) &&
           identical(x$details$total_lignes, 2L))
r <- tryCatch(prep(d = d, exclusions = c("cause_hors_modalites", "sexe_hors_modalites")),
              refus_tablexp = function(e) e)
verifier("ligne portant un motif déclaré et un motif non déclaré : refus (sortie_avant_entree, ligne 1)",
         inherits(r, "refus_tablexp") && identical(names(r$details$decompte), "sortie_avant_entree") &&
           identical(r$details$lignes$sortie_avant_entree, 1L))

# Message limité aux 10 premiers numéros ; liste complète dans l'objet.
d <- BASE[rep(1L, 12L), ]; d$contrat <- sprintf("C%02d", 1:12); d$tete <- sprintf("T%02d", 1:12)
d$cause <- "Deces"; rownames(d) <- NULL
x <- refus(prep(d = d))
verifier("12 lignes invalides : message cite les 10 premières, objet les 12",
         identical(x$details$lignes$cause_hors_modalites, 1:12) &&
           identical(x$details$premieres_lignes$cause_hors_modalites, 1:10) &&
           isTRUE(contient(x, "12 ligne(s)", "1, 2, 3, 4, 5, 6, 7, 8, 9, 10 et suivantes")) &&
           !grepl("10, 11", conditionMessage(x), fixed = TRUE))

# --- motifs de tête -----------------------------------------------------------

# F7 : naissances discordantes au sein de T3 (lignes 3 et 4).
d <- avec(naissance = D(c("1950-03-15", "1960-07-01", "1945-06-06", "1945-06-07")))
x <- refus(prep(d = d))
verifier("F7 naissances discordantes : refus tete_naissance_incoherente, lignes 3 et 4",
         identical(names(x$details$decompte), "tete_naissance_incoherente") &&
           identical(x$details$lignes$tete_naissance_incoherente, 3:4))
r <- prep(d = d, exclusions = "tete_naissance_incoherente")
verifier("F7 exclu : toutes les lignes de la tête écartées, lignes 1 et 2 conservées identical()",
         identical(r$resultat$lignes_conservees, d[1:2, ]) && identical(r$resultat$exclusions$nombre, 2L))
x <- refus(prep(d = avec(sexe = c("H", "F", "H", "F"))))
verifier("sexes différents dans une tête : refus tete_sexe_incoherent, lignes 3 et 4",
         identical(x$details$lignes$tete_sexe_incoherent, 3:4))
x <- refus(prep(d = avec(sexe = c("H", "F", "H", "F")), segmentation = character(0)))
verifier("sexe déclaré hors segmentation : tete_sexe_incoherent levé quand même (contrôlé s'il est déclaré)",
         identical(x$details$lignes$tete_sexe_incoherent, 3:4))
d <- avec(segment = c("a", "a", "b", "c"))
x <- refus(prep(d = d, roles = c(ROLES, segment = "segment"), segmentation = c("sexe", "segment")))
verifier("segments différents dans une tête, segmentation par segment : refus tete_segment_incoherent, lignes 3 et 4",
         identical(x$details$lignes$tete_segment_incoherent, 3:4))
r <- prep(d = d, roles = c(ROLES, segment = "segment"), segmentation = "sexe")
verifier("segments différents, segment hors segmentation : admis, avertissement role_non_employe",
         "role_non_employe" %in% r$avertissements$code)
# #380, option (c1) (E2.4 amendée, M616) : pour une transition du contrat
# (rachat), le segment est traité comme un attribut du contrat ; même jeu
# (T3 dans les segments b et c), id_tete déclaré, segmentation par segment.
# Avant (c1) : refus tete_segment_incoherent, lignes 3 et 4, sous le rachat
# comme sous le décès (constat mesuré à 18905f9 et à 5b06f86).
R_SEG <- c(ROLES, segment = "segment")
x <- refus(prep(d = d, roles = R_SEG, segmentation = c("sexe", "segment"), transition = VD))
verifier("#380 (c1), décès (transition de la personne), segments différents dans une tête : refus tete_segment_incoherent inchangé, lignes 3 et 4",
         identical(names(x$details$decompte), "tete_segment_incoherent") &&
           identical(x$details$lignes$tete_segment_incoherent, 3:4))
r <- prep(d = d, roles = R_SEG, segmentation = c("sexe", "segment"), transition = RA)
verifier("#380 (c1), rachat (transition du contrat), segments différents dans une tête : aucun refus, aucune ligne exclue, motif au catalogue à 0, unité contrat",
         identical(r$resultat$numeros_conserves, 1:4) && identical(r$resultat$nombre_lignes_exclues, 0L) &&
           identical(r$diagnostics$motifs$nombre[r$diagnostics$motifs$motif == "tete_segment_incoherent"], 0L) &&
           identical(r$resultat$unite_observation, "contrat"))
r0 <- prep(d = d, roles = R_SEG[names(R_SEG) != "id_tete"], segmentation = c("sexe", "segment"), transition = RA)
verifier("#380 (c1), rachat : observations identical() à celles de la construction sans id_tete (hors colonne id_tete), même correspondance des lignes",
         identical(r$resultat$observations[names(r0$resultat$observations)], r0$resultat$observations) &&
           identical(r$resultat$observation_des_lignes, r0$resultat$observation_des_lignes))
r <- prep(d = d, roles = R_SEG, segmentation = c("sexe", "segment"), transition = RA,
          exclusions = "tete_segment_incoherent")
verifier("#380 (c1), rachat, règle d'exclusion tete_segment_incoherent déclarée : sans objet, aucune ligne exclue",
         identical(r$resultat$numeros_conserves, 1:4) && identical(r$resultat$nombre_lignes_exclues, 0L))
# #628 (textes d'actuary et de regulatory, B73 ; valeurs écrites à la main) :
# têtes à plusieurs segments exclues, transition de la personne ; même jeu
# (T3, lignes 3 et 4, deux des quatre lignes, seuls décès).
AV_628 <- function(r) { a <- r$avertissements[r$avertissements$code == "exclusion_segments_multiples", ]; rownames(a) <- NULL; a }
SEG2 <- c("sexe", "segment")
verifier("#628 exclusion_segments_multiples, tete_segment_incoherent exclu avec deux lignes, décès (texte d'actuary, valeur écrite à la main) : un avertissement de l'étape donnees, texte exact, nombre 2", {
  a <- AV_628(prep(d = d, roles = R_SEG, segmentation = SEG2, exclusions = "tete_segment_incoherent"))
  identical(a, data.frame(etape = "donnees", code = "exclusion_segments_multiples", message = paste(
    "Exclusion de têtes à segments différents : 2 ligne(s) sur 4, dont 2 porte(nt) un décès sur 2. Si le segment est une",
    "caractéristique du contrat (produit, réseau) et non de la personne, cette exclusion biaise les taux : elle écarte de",
    "préférence des personnes observées assez longtemps pour avoir plusieurs segments, effet qui surestime la mortalité ;",
    "un effet de composition, de sens inconnu, peut s'y ajouter. Ce biais n'est pas mesuré, ni par cette étape ni par",
    "l'étape importance_exclusions. Voie sans cette exclusion : former avant l'outil un identifiant de tête par couple tête",
    "et segment (documentation, section de l'unité d'observation)."), nombre = 2L, stringsAsFactors = FALSE))
})
verifier("#628 exclusion_segments_multiples absent (valeur écrite à la main) : règle déclarée sans ligne touchée, autre motif de tête exclu avec des lignes, rachat (transition du contrat), aucune règle", {
  n <- function(...) nrow(AV_628(prep(...)))
  identical(n(d = avec(segment = c("a", "a", "b", "b")), roles = R_SEG, segmentation = SEG2, exclusions = "tete_segment_incoherent"), 0L) &&
    identical(n(d = avec(sexe = c("H", "F", "H", "F")), exclusions = "tete_sexe_incoherent"), 0L) &&
    identical(n(d = d, roles = R_SEG, segmentation = SEG2, transition = RA, exclusions = "tete_segment_incoherent"), 0L) &&
    identical(n(d = avec(segment = c("a", "a", "b", "b")), roles = R_SEG, segmentation = SEG2), 0L)
})
verifier("#628 refus ligne_invalide, tete_segment_incoherent (texte d'actuary, valeur écrite à la main) : message complet, orientation comprise ; un autre motif de tête seul : aucune orientation", {
  m <- conditionMessage(refus(prep(d = d, roles = R_SEG, segmentation = SEG2)))
  s <- conditionMessage(refus(prep(d = avec(sexe = c("H", "F", "H", "F")))))
  identical(m, paste("Lignes invalides, sans règle d'exclusion déclarée pour leur motif (E2.7) : « tete_segment_incoherent » :",
                     "2 ligne(s), premières lignes 3, 4. Total : 2 ligne(s) distincte(s). Si le segment est une caractéristique du",
                     "contrat (produit, réseau) et non de la personne, exclure ces lignes biaise la table : l'effet de survie",
                     "surestime la mortalité, et un effet de composition, de sens inconnu, peut s'y ajouter. Former avant l'outil",
                     "un identifiant de tête par couple tête et segment et consigner ce recodage dans le rapport sur le nettoyage",
                     "des données, établi hors de l'outil, ou renoncer à cette segmentation (documentation, section de l'unité",
                     "d'observation).")) &&
    endsWith(s, "Total : 2 ligne(s) distincte(s).")
})
verifier("#628 voies nommées par le message (valeur écrite à la main) : identifiant par couple tête et segment, ou segmentation sans le segment : aucun refus, aucune ligne exclue, aucun avertissement exclusion_segments_multiples", {
  dc <- d; dc$tete <- paste(d$tete, d$segment, sep = "|")
  a <- prep(d = dc, roles = R_SEG, segmentation = SEG2); b <- prep(d = d, roles = R_SEG, segmentation = "sexe")
  identical(a$resultat$nombre_lignes_exclues, 0L) && identical(b$resultat$nombre_lignes_exclues, 0L) &&
    !nrow(AV_628(a)) && !nrow(AV_628(b))
})
# Table construite (exposition, brut) sous le rachat : identical() avec et
# sans id_tete (identité exacte).
PLAN_380 <- list(transition = RA, periode = PER, delai_declaration = 0,
                 segmentation = "segment",
                 validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
                 etapes = list(donnees = list(exclusions = character(0)),
                               exposition = list(convention = "plus_fine", par_annee = FALSE),
                               brut = list(estimateurs = "poisson", niveau = 0.95)))
x1 <- construire_table(d, R_SEG, PLAN_380)
x0 <- construire_table(d, R_SEG[names(R_SEG) != "id_tete"], PLAN_380)
verifier("#380 (c1), rachat + id_tete + segmentation par segment : table construite, exposition et brut identical() à la construction sans id_tete (identité exacte)",
         identical(x1$etapes$exposition$resultat, x0$etapes$exposition$resultat) &&
           identical(x1$etapes$brut$resultat, x0$etapes$brut$resultat) &&
           sum(x1$etapes$exposition$resultat$exposition$evenements) == 1L)
# F5 : observation après le décès ; F6 : deux décès à dates différentes.
x <- refus(prep(d = avec(sortie = D(c("2019-12-31", NA, "2022-03-01", "2022-03-15")),
                         cause = c("rachat", "en_cours", "deces", "autre"))))
verifier("F5 observation après décès : refus tete_observee_apres_deces, les deux lignes listées",
         identical(names(x$details$decompte), "tete_observee_apres_deces") &&
           identical(x$details$lignes$tete_observee_apres_deces, 3:4))
x <- refus(prep(d = avec(sortie = D(c("2019-12-31", NA, "2022-03-01", "2023-01-10")))))
verifier("F6 deux décès à dates différentes : refus tete_observee_apres_deces, lignes 3 et 4",
         identical(x$details$lignes$tete_observee_apres_deces, 3:4))
x <- refus(prep(d = avec(sortie = D(c("2019-12-31", NA, "2022-03-01", NA)),
                         cause = c("rachat", "en_cours", "deces", "en_cours"))))
verifier("contrat en cours (sortie NA = +Inf) d'une tête décédée : refus tete_observee_apres_deces",
         identical(x$details$lignes$tete_observee_apres_deces, 3:4))
verifier("deux lignes closes par le décès le même jour (F4) : cohérentes", is.list(prep()))
# Motifs de tête évalués sur les lignes exemptes de motif de ligne : la ligne
# 4 porte cause_hors_modalites ; T3 n'a plus qu'une ligne propre.
d <- avec(naissance = D(c("1950-03-15", "1960-07-01", "1945-06-06", "1945-06-07")),
          cause = c("rachat", "en_cours", "deces", "Deces"))
x <- refus(prep(d = d))
verifier("motif de tête évalué sur les lignes propres seulement : seul cause_hors_modalites (ligne 4)",
         identical(names(x$details$decompte), "cause_hors_modalites") &&
           identical(x$details$lignes$cause_hors_modalites, 4L))
verifier("sans id_tete : aucun motif de tête évalué",
         is.list(prep(d = avec(naissance = D(c("1950-03-15", "1960-07-01", "1945-06-06", "1945-06-07"))),
                      roles = ROLES[names(ROLES) != "id_tete"])))

# --- fusion par tête : cas F1 à F4 et H7 (vivant -> décédé) -------------------

tete <- function(naissance, entree, sortie, cause, id = "T")
  data.frame(tete = id, naissance = D(naissance), entree = D(entree), sortie = D(sortie),
             cause = cause, stringsAsFactors = FALSE)
R_T <- c(id_tete = "tete", date_naissance = "naissance", date_entree = "entree",
         date_sortie = "sortie", cause_sortie = "cause")
R_C <- R_T[-1L]
pt <- function(d, roles = R_T, transition = VD, delai = 0)
  prep(d = d, roles = roles, transition = transition, segmentation = character(0), delai = delai)
# Jours observés dans la période [2015-01-01, B) (fin NA = +Inf).
jours <- function(o) {
  f <- o$fin; f[is.na(f)] <- B
  sum(pmax(0, as.numeric(pmin(f, B)) - as.numeric(pmax(o$debut, PER$debut))))
}
obs_attendue <- function(debut, fin, cause) list(debut = D(debut), fin = D(fin), cause = cause)
lire <- function(o) list(debut = o$debut, fin = o$fin, cause = o$cause)

F1 <- tete("1950-03-15", c("2016-01-01", "2018-07-01"), c("2019-12-31", NA), c("rachat", "en_cours"))
r <- pt(F1)
verifier("F1 chevauchants : [2016-01-01, +Inf), en cours, 3288 j dans la période",
         identical(lire(r$resultat$observations), obs_attendue("2016-01-01", NA, "en_cours")) &&
           jours(r$resultat$observations) == 3288)
verifier("F1 relevés : 1 tête multi-contrats, 1 chevauchement, 0 contiguïté, 0 disjoint",
         identical(r$diagnostics$releves[c("tetes", "tetes_multi_contrats", "chevauchements", "contiguites",
                                           "disjoints", "ecarts_un_jour", "fenetres_vides", "observations")],
                   list(tetes = 1L, tetes_multi_contrats = 1L, chevauchements = 1L, contiguites = 0L,
                        disjoints = 0L, ecarts_un_jour = 0L, fenetres_vides = 0L, observations = 1L)))
r <- pt(F1, roles = R_C)
verifier("F1 unité contrat : deux observations, 3836 j",
         nrow(r$resultat$observations) == 2L && jours(r$resultat$observations) == 3836)

F2 <- tete("1952-09-30", c("2016-01-01", "2018-01-01"), c("2018-01-01", "2021-05-10"), c("terme", "deces"))
r <- pt(F2)
verifier("F2 contigus : [2016-01-01, 2021-05-10), décès compté une fois, 1956 j",
         identical(lire(r$resultat$observations), obs_attendue("2016-01-01", "2021-05-10", "deces")) &&
           jours(r$resultat$observations) == 1956)
verifier("F2 relevés : 1 contiguïté, 0 chevauchement",
         r$diagnostics$releves$contiguites == 1L && r$diagnostics$releves$chevauchements == 0L)
r <- pt(F2, roles = R_C)
verifier("F2 unité contrat : 1956 j, 1 décès",
         jours(r$resultat$observations) == 1956 && sum(r$resultat$observations$cause == "deces") == 1L)

F3 <- tete("1949-11-11", c("2016-01-01", "2017-01-02"), c("2017-01-01", NA), c("terme", "en_cours"))
r <- pt(F3)
verifier("F3 disjoints d'un jour : deux composantes [2016-01-01, 2017-01-01) censure et [2017-01-02, +Inf), 3287 j",
         identical(lire(r$resultat$observations),
                   obs_attendue(c("2016-01-01", "2017-01-02"), c("2017-01-01", NA), c("censure", "en_cours"))) &&
           jours(r$resultat$observations) == 3287)
verifier("F3 relevés : 1 disjoint dont 1 écart d'un jour ; avertissement ecarts_un_jour",
         r$diagnostics$releves$disjoints == 1L && r$diagnostics$releves$ecarts_un_jour == 1L &&
           all(c("disjoints", "ecarts_un_jour") %in% r$avertissements$code))
verifier("F3 unité contrat : 3287 j", jours(pt(F3, roles = R_C)$resultat$observations) == 3287)

F4 <- tete("1945-06-06", c("2016-01-01", "2019-01-01"), c("2022-03-01", "2022-03-01"), c("deces", "deces"))
r <- pt(F4)
verifier("F4 décès sur les deux contrats : [2016-01-01, 2022-03-01), un seul décès, 2251 j",
         identical(lire(r$resultat$observations), obs_attendue("2016-01-01", "2022-03-01", "deces")) &&
           jours(r$resultat$observations) == 2251)
r <- pt(F4, roles = R_C)
verifier("F4 unité contrat : 3406 j, deux décès",
         jours(r$resultat$observations) == 3406 && sum(r$resultat$observations$cause == "deces") == 2L)

H7 <- tete("1948-08-20", c("2016-01-01", "2018-07-01"), c("2019-01-01", "2021-05-10"), c("terme", "deces"))
verifier("H7 tête fusionnée : [2016-01-01, 2021-05-10), décès, 1956 j",
         identical(lire(pt(H7)$resultat$observations), obs_attendue("2016-01-01", "2021-05-10", "deces")) &&
           jours(pt(H7)$resultat$observations) == 1956)

# Trois contrats : le troisième chevauche le premier, pas le deuxième
# (maximum cumulé des fins) ; têtes entrelacées dans l'ordre reçu.
d <- rbind(tete("1950-01-01", "2016-01-01", "2020-01-01", "rachat", "A"),
           tete("1960-01-01", "2017-05-05", NA, "en_cours", "Z"),
           tete("1950-01-01", "2017-01-01", "2018-01-01", "terme", "A"),
           tete("1950-01-01", "2019-01-01", "2021-01-01", "autre", "A"))
r <- pt(d)
o <- r$resultat$observations
verifier("maximum cumulé : tête A en une composante [2016-01-01, 2021-01-01) censure ; tête Z [2017-05-05, +Inf)",
         identical(lire(o), obs_attendue(c("2016-01-01", "2017-05-05"), c("2021-01-01", NA), c("censure", "en_cours"))) &&
           identical(o$unite, c("A", "Z")) && identical(o$ligne, c(1L, 2L)) && identical(o$nb_lignes, c(3L, 1L)) &&
           identical(o$date_naissance, D(c("1950-01-01", "1960-01-01"))))
verifier("maximum cumulé : 2 chevauchements, 2 têtes dont 1 multi-contrats",
         r$diagnostics$releves$chevauchements == 2L && r$diagnostics$releves$tetes == 2L &&
           r$diagnostics$releves$tetes_multi_contrats == 1L)
verifier("fusion : lignes conservées identical() à l'entrée (aucune donnée modifiée)",
         identical(r$resultat$lignes_conservees, d))

# Fenêtres vides : sortie avant le début (H10a), décès le jour d'entrée (H11).
d <- rbind(tete("1950-05-05", "2005-01-01", "2014-12-31", "deces", "H10a"),
           tete("1980-01-01", "2018-06-15", "2018-06-15", "deces", "H11"),
           tete("1960-07-01", "2020-03-01", NA, "en_cours", "H1"))
r <- pt(d)
verifier("fenêtres vides : H10a et H11 relevées (2), avertissement fenetres_vides",
         r$diagnostics$releves$fenetres_vides == 2L && "fenetres_vides" %in% r$avertissements$code)
d <- tete("1960-07-01", "2024-11-01", NA, "en_cours")
verifier("délai de 90 j (B = 2024-10-03) : entrée au 2024-11-01, fenêtre vide ; délai 0 : fenêtre non vide",
         pt(d, delai = 90)$diagnostics$releves$fenetres_vides == 1L &&
           pt(d)$diagnostics$releves$fenetres_vides == 0L)

# --- unité contrat et avertissement (E2.4, M46) -------------------------------

MSG_UNITE <- "contrat (aucun identifiant de t"
r <- pt(F4, roles = R_C)
verifier("sans id_tete (vivant -> décédé) : avertissement unite_contrat inscrit dans l'objet, nombre = 2",
         identical(r$avertissements$code, "unite_contrat") && identical(r$avertissements$etape, "donnees") &&
           r$avertissements$nombre == 2 && grepl(MSG_UNITE, r$avertissements$message, fixed = TRUE) &&
           identical(r$resultat$unite_observation, "contrat"))
verifier("avec id_tete : pas d'avertissement unite_contrat", !("unite_contrat" %in% pt(F4)$avertissements$code))
r <- pt(F1, transition = RA)
verifier("en cours -> racheté avec id_tete : unité contrat (M46), relevé de chevauchement sans avertissement, causes d'origine",
         identical(r$resultat$unite_observation, "contrat") && nrow(r$avertissements) == 0L &&
           r$diagnostics$releves$chevauchements == 1L &&
           identical(lire(r$resultat$observations),
                     obs_attendue(c("2016-01-01", "2018-07-01"), c("2019-12-31", NA), c("rachat", "en_cours"))) &&
           identical(r$parametres$transition, "en_cours_rachete"))
verifier("en cours -> racheté : contrôles de tête appliqués (F5 refusé)",
         leve_refus(pt(tete("1945-06-06", c("2016-01-01", "2019-01-01"), c("2022-03-01", "2022-03-15"),
                            c("deces", "autre")), transition = RA), "ligne_invalide"))
r <- pt(F1, roles = R_C, transition = RA)
verifier("en cours -> racheté sans id_tete : pas d'avertissement unite_contrat",
         nrow(r$avertissements) == 0L)
r <- prep(roles = ROLES[names(ROLES) != "id_tete"])
verifier("unité contrat avec id_contrat : unite = id_contrat, ligne = numéro",
         identical(r$resultat$observations$unite, BASE$contrat) && identical(r$resultat$observations$ligne, 1:4) &&
           identical(r$resultat$observations$sexe, BASE$sexe))

# --- âge au dernier anniversaire (A.0, T2 : 29 février) -----------------------

verifier("age_revolu : né le 1964-02-29 -> 56 au 2021-02-28, 57 au 2021-03-01, 59 au 2024-02-28, 60 au 2024-02-29",
         identical(age_revolu(D(rep("1964-02-29", 4)), D(c("2021-02-28", "2021-03-01", "2024-02-28", "2024-02-29"))),
                   c(56L, 57L, 59L, 60L)))
verifier("age_revolu : veille et jour d'anniversaire, NA propagé",
         identical(age_revolu(D(c("1955-04-12", "1955-04-12", NA)), D(c("2020-04-11", "2020-04-12", "2020-01-01"))),
                   c(64L, 65L, NA)))

# --- table de référence (A.1 ; ADR 0007, point 7) ------------------------------

TR <- data.frame(age = c(60L, 61L, 62L, 60L, 61L, 62L), sexe = c("H", "H", "H", "F", "F", "F"),
                 qx = c(0.01, 0.011, 0.012, 0.006, 0.0066, 0.0072), stringsAsFactors = FALSE)
tr <- function(x = TR, ...) {
  a <- list(x = x, nom = "essai", statut = "synthetique", source = "test unitaire",
            parametres = list(A = 2e-4))
  m <- list(...); a[names(m)] <- m
  do.call(table_reference, a)
}
t <- tr()
verifier("table_reference : classe, colonnes age (integer), sexe, qx, attributs",
         identical(class(t), c("table_reference", "data.frame")) &&
           identical(names(t), c("age", "sexe", "qx")) && is.integer(t$age) &&
           identical(attr(t, "nom"), "essai") && identical(attr(t, "statut"), "synthetique") &&
           identical(attr(t, "source"), "test unitaire") && identical(attr(t, "forme_origine"), "qx") &&
           identical(attr(t, "parametres"), list(A = 2e-4)) && identical(t$qx, TR$qx))
verifier("table_reference : sexe « ensemble », âges en double entier, bornes 0 et 1 admis",
         inherits(tr(data.frame(age = c(0, 1, 2), sexe = "ensemble", qx = c(0, 0.5, 1))), "table_reference"))
verifier("table_reference : embarquée sans paramètres admise",
         inherits(tr(statut = "embarquee", parametres = NULL), "table_reference"))
verifier("table_reference : annee (v2), contiguïté par (sexe, annee)",
         inherits(tr(data.frame(age = c(60L, 61L, 60L, 61L), sexe = "H", qx = 0.01, annee = c(2020L, 2020L, 2021L, 2021L))),
                  "table_reference"))
CAS_TABLE <- list(
  list(nom = "q_x > 1", x = transform(TR, qx = c(0.01, 1.2, 0.012, 0.006, 0.0066, 0.0072)),
       motif = "table_qx_hors_bornes", lignes = 2L),
  list(nom = "q_x < 0", x = transform(TR, qx = c(0.01, 0.011, 0.012, -0.006, 0.0066, 0.0072)),
       motif = "table_qx_hors_bornes", lignes = 4L),
  list(nom = "q_x NA", x = transform(TR, qx = c(0.01, NA, 0.012, 0.006, 0.0066, 0.0072)),
       motif = "table_qx_non_fini", lignes = 2L),
  list(nom = "âge en double", x = transform(TR, age = c(60L, 61L, 61L, 60L, 61L, 62L)),
       motif = "table_age_double", lignes = 3L),
  list(nom = "âges non contigus", x = transform(TR, age = c(60L, 61L, 63L, 60L, 61L, 62L)),
       motif = "table_ages_non_contigus", lignes = 3L),
  list(nom = "sexe hors modalités", x = transform(TR, sexe = c("H", "H", "H", "M", "M", "M")),
       motif = "table_sexe_hors_modalites", lignes = 4:6),
  list(nom = "âge non entier", x = transform(TR, age = c(60, 61.5, 62, 60, 61, 62)),
       motif = "table_colonne_mal_typee", lignes = NULL),
  list(nom = "colonne qx absente", x = TR[c("age", "sexe")], motif = "table_colonne_manquante", lignes = NULL),
  list(nom = "colonne q_x (orthographe de la spécification)", x = setNames(TR, c("age", "sexe", "q_x")),
       motif = "table_colonne_manquante", lignes = NULL),
  list(nom = "colonne inconnue", x = transform(TR, l_x = 1), motif = "table_colonne_inconnue", lignes = NULL),
  list(nom = "colonnes qx et lx ensemble (#146)", x = transform(TR, lx = 1), motif = "table_forme_incoherente",
       lignes = NULL),
  list(nom = "table vide", x = TR[0, ], motif = "table_vide", lignes = NULL),
  list(nom = "âge négatif (Q10)", x = transform(TR, age = c(-1L, 0L, 1L, 60L, 61L, 62L)),
       motif = "table_colonne_mal_typee", lignes = NULL),
  list(nom = "ensemble avec H (Q10)", x = transform(TR, sexe = c("H", "H", "H", "ensemble", "ensemble", "ensemble")),
       motif = "table_sexes_melanges", lignes = NULL))
for (cas in CAS_TABLE) {
  x <- refus(tr(cas$x))
  verifier(sprintf("table_reference, %s : refus %s%s", cas$nom, cas$motif,
                   if (is.null(cas$lignes)) "" else paste0(", lignes ", paste(cas$lignes, collapse = ","))),
           if (is.null(x)) "aucun refus" else if (!identical(x$motif, cas$motif)) x$motif
           else if (!is.null(cas$lignes) && !identical(x$details$lignes, cas$lignes)) "numéros de ligne"
           else TRUE)
}
# Âges non croissants (refus table_ages_non_croissants retiré, M235 ; ADR 0015,
# point 2.1 ; #73) : l'objet est rendu dans l'ordre canonique, chaque q_x
# suivant son âge (valeur calculée à la main).
verifier("table_reference : âges H reçus 60, 62, 61, rendus 60, 61, 62 avec leurs q_x ; F inchangé (ordre canonique, #73)", {
  t <- tr(transform(TR, age = c(60L, 62L, 61L, 60L, 61L, 62L)))
  identical(t$sexe, c("H", "H", "H", "F", "F", "F")) && identical(t$age, c(60L, 61L, 62L, 60L, 61L, 62L)) &&
    identical(t$qx, c(0.01, 0.012, 0.011, 0.006, 0.0066, 0.0072))
})
verifier("table_reference : âges non contigus au sein d'une même année",
         leve_refus(tr(data.frame(age = c(60L, 61L, 60L, 62L), sexe = "H", qx = 0.01, annee = c(2020L, 2020L, 2021L, 2021L))),
                    "table_ages_non_contigus"))
# Trou cité avec son groupe et ses deux âges, pour une table à annee comme pour
# les deux autres formes (ADR 0019, point 1.5 ; valeurs calculées à la main).
x <- refus(tr(data.frame(age = c(60L, 61L, 60L, 62L), sexe = "H", qx = 0.01, annee = c(2020L, 2020L, 2021L, 2021L))))
verifier("table_reference : trou d'une table à annee, message citant sexe, année et âges, details (ADR 0019, point 1.5)",
         identical(x$details, list(lignes = 4L, sexes = "H", annees = 2021L, ages = 60L, ages_suivants = 62L,
                                   lignes_precedentes = 3L)) &&
           isTRUE(contient(x, "entre les lignes 3 et 4 (H, année 2021, âges 60 et 62).")))
x <- refus(tr(transform(TR, age = c(-1L, 0L, 1L, 60L, 61L, 62L))))
verifier("table_reference : âge négatif, message explicite (entier >= 0)", contient(x, "age", ">= 0"))
verifier("table_reference : ensemble et H dans la même année refusés, dans deux années différentes admis",
         leve_refus(tr(data.frame(age = c(60L, 61L, 60L, 61L), sexe = c("H", "H", "ensemble", "ensemble"), qx = 0.01,
                                  annee = 2020L)), "table_sexes_melanges") &&
           inherits(tr(data.frame(age = c(60L, 61L, 60L, 61L), sexe = c("H", "H", "ensemble", "ensemble"), qx = 0.01,
                                  annee = c(2020L, 2020L, 2021L, 2021L))), "table_reference"))
verifier("table_reference : statut inconnu", leve_refus(tr(statut = "officielle"), "table_statut_inconnu"))
verifier("table_reference : synthétique sans paramètres",
         leve_refus(tr(parametres = NULL), "table_parametres_manquants"))
verifier("table_reference : importée avec paramètres",
         leve_refus(tr(statut = "importee"), "table_parametres_inattendus"))
verifier("table_reference : source manquante", leve_refus(tr(source = ""), "table_source_manquante"))
verifier("table_reference : nom manquant", leve_refus(tr(nom = NA_character_), "table_nom_manquant"))
verifier("table_reference : forme d'origine inconnue", leve_refus(tr(forme_origine = "mu"), "table_forme_inconnue"))
verifier("table_reference : data.frame exigé", leve_refus(tr(as.list(TR)), "table_mal_formee"))

# --- table de référence transcrite en l_x (#146) --------------------------------
# Spécification d'actuary-approfondi (commentaire 6848954642 de #146), cas T1 à
# T11. Valeurs attendues des q_x : littéraux hexadécimaux de la spécification,
# confirmés par un oracle à fractions exactes (témoin calculé hors du moteur) ;
# numéros de ligne, âges, motifs et extraits de message : valeurs calculées à
# la main.
tl <- function(x, forme_origine = "lx") tr(x, statut = "importee", parametres = NULL, forme_origine = forme_origine)
lx_df <- function(age, lx, sexe = "ensemble", ...) data.frame(age = age, sexe = sexe, lx = lx, ..., stringsAsFactors = FALSE)
empreinte_table <- tablexp:::empreinte_table
controler_forme_tables <- tablexp:::controler_forme_tables
# T1 : conversion (l_x - l_{x+1}) / l_x, dernier âge sans ligne, forme d'origine ;
# la forme interdite 1 - l_{x+1} / l_x donne d'autres bits (non-vacuité).
t <- tl(lx_df(0:2, c(100000, 99616, 99583), sexe = "F"))
verifier("table_reference, l_x (T1) : âges 0 et 1, q_x exacts au bit près, forme d'origine lx, colonnes age, sexe, qx",
         identical(t$age, 0:1) && identical(t$sexe, c("F", "F")) &&
           identical(t$qx, c(0x1.f75104d551d69p-9, 0x1.5b5d2c5338fd5p-12)) &&
           identical(attr(t, "forme_origine"), "lx") && identical(names(t), c("age", "sexe", "qx")) &&
           identical(class(t), c("table_reference", "data.frame")))
verifier("table_reference, l_x (T1) : la forme interdite 1 - l_{x+1} / l_x donne d'autres bits (non-vacuité)",
         identical(1 - c(99616, 99583) / c(100000, 99616), c(0x1.f75104d551dp-9, 0x1.5b5d2c5339p-12)) &&
           identical(1 - 99000 / 100000, 0x1.47ae147ae148p-7) &&
           identical(tl(lx_df(0:1, c(100000, 99000)))$qx, 0x1.47ae147ae147bp-7))
# T2 : égalité l_{x+1} = l_x admise, q_x = +0.
t <- tl(lx_df(20:24, c(1000, 997, 994, 994, 990)))
verifier("table_reference, l_x (T2) : égalité l_{x+1} = l_x admise, q_x = +0, q_x exacts",
         identical(t$age, 20:23) &&
           identical(t$qx, c(0x1.89374bc6a7efap-9, 0x1.8a6631d03d9ffp-9, 0, 0x1.07b9f29b8eae2p-8)) &&
           identical(1 / t$qx[3L], Inf))
# T3 : l_x non décroissants, paires d'âges consécutifs citées.
LX3 <- c(1000, 990, 995, 980, 900, 960, 950, 955, 940)
x <- refus(tl(lx_df(0:8, LX3)))
verifier("table_reference, l_x (T3) : refus table_lx_non_decroissants, paires (1, 2), (4, 5), (6, 7), details",
         identical(x$module, "donnees") && identical(x$motif, "table_lx_non_decroissants") &&
           identical(x$details$ages, c(1L, 4L, 6L)) && identical(x$details$lx, c(990, 900, 950)) &&
           identical(x$details$lx_suivants, c(995, 960, 955)) && identical(x$details$sexes, rep("ensemble", 3L)) &&
           is.null(x$details$annees) && "annees" %in% names(x$details) &&
           identical(x$details$lignes, c(2L, 5L, 7L)) && identical(x$details$lignes_suivantes, c(3L, 6L, 8L)) &&
           isTRUE(contient(x, "3 paire(s)", "ensemble, âges 1 et 2 (l_x = 990 puis 995)", "âges 4 et 5", "âges 6 et 7",
                           "refusée sans correction", "statut « importee »", "ne se déclare pas homologuée")) &&
           !grepl("paires en tout", conditionMessage(x), fixed = TRUE))
perm <- c(9L, 3L, 1L, 7L, 5L, 2L, 8L, 4L, 6L)
x <- refus(tl(lx_df((0:8)[perm], LX3[perm])))
verifier("table_reference, l_x (T3) : lignes permutées, mêmes paires d'âges, lignes dans la numérotation reçue",
         identical(x$motif, "table_lx_non_decroissants") && identical(x$details$ages, c(1L, 4L, 6L)) &&
           identical(x$details$lignes, match(c(2L, 5L, 7L), perm)) &&
           identical(x$details$lignes_suivantes, match(c(3L, 6L, 8L), perm)))
x <- refus(tl(lx_df(rep(0:3, 2), c(100, 90, 80, 70, 100, 101, 90, 95), sexe = rep(c("F", "H"), each = 4))))
verifier("table_reference, l_x (T3) : deux sexes, paires de H seules citées, H avant F dans l'ordre canonique",
         identical(x$motif, "table_lx_non_decroissants") && identical(x$details$sexes, c("H", "H")) &&
           identical(x$details$ages, c(0L, 2L)) && identical(x$details$lignes, c(5L, 7L)) &&
           isTRUE(contient(x, "2 paire(s)", "H, âges 0 et 1 (l_x = 100 puis 101) ; H, âges 2 et 3 (l_x = 90 puis 95)")))
x <- refus(tl(lx_df(0:22, rep(c(10, 20), length.out = 23))))
verifier("table_reference, l_x (T3) : onze paires, dix citées puis le total, liste complète dans details",
         identical(x$motif, "table_lx_non_decroissants") && identical(x$details$ages, seq(0L, 20L, by = 2L)) &&
           isTRUE(contient(x, "11 paire(s)", "âges 18 et 19", "… (11 paires en tout ; liste complète dans les détails du refus)")) &&
           !grepl("âges 20 et 21", conditionMessage(x), fixed = TRUE))
x <- refus(tl(lx_df(c(0:2, 0:2), c(10, 11, 5, 10, 9, 8), sexe = "H", annee = rep(c(1950L, 1951L), each = 3))))
verifier("table_reference, l_x (T3) : avec annee, paire citée « H, année 1950, âges 0 et 1 », details$annees",
         identical(x$motif, "table_lx_non_decroissants") && identical(x$details$annees, 1950L) &&
           isTRUE(contient(x, "H, année 1950, âges 0 et 1 (l_x = 10 puis 11)")))
# T4 : un seul âge par groupe.
x <- refus(tl(data.frame(age = 60L, sexe = "H", lx = 1000)))
verifier("table_reference, l_x (T4) : un seul âge, refus table_lx_age_unique",
         identical(x$motif, "table_lx_age_unique") && identical(x$details$ages, 60L) &&
           isTRUE(contient(x, "un seul âge pour H (âge 60)", "au moins deux âges consécutifs")))
x <- refus(tl(lx_df(c(60:62, 70L), c(100, 90, 80, 50), sexe = c("H", "H", "H", "F"))))
verifier("table_reference, l_x (T4) : H sur trois âges, F sur un seul, refus table_lx_age_unique sur F",
         identical(x$motif, "table_lx_age_unique") && identical(x$details$sexes, "F") &&
           identical(x$details$ages, 70L) && identical(x$details$lignes, 4L))
# T5 : l_x nuls terminaux (ADR 0019, point 4.2 ; M465) : le premier l_x nul
# clôt le groupe, q_x = 1 à l'âge qui le précède, aucune ligne aux âges nuls ;
# un, deux ou trois zéros terminaux donnent le même objet ; un premier âge nul
# est refusé (table_lx_nul). Valeurs calculées à la main.
t <- tl(lx_df(108:110, c(10, 4, 0)))
verifier("table_reference, l_x (T5) : l_x nul au dernier âge, q_x = 1 exactement",
         identical(t$age, 108:109) && identical(t$qx, c(0x1.3333333333333p-1, 1)))
verifier("table_reference, l_x (T5) : deux et trois l_x nuls terminaux, objet identical() à un seul zéro terminal",
         identical(tl(lx_df(108:111, c(10, 4, 0, 0))), t) && identical(tl(lx_df(108:112, c(10, 4, 0, 0, 0))), t))
x <- refus(tl(lx_df(108:110, c(0, 0, 0))))
verifier("table_reference, l_x (T5) : premier âge nul, refus table_lx_nul à l'âge 108 seul, message et details",
         identical(x$motif, "table_lx_nul") &&
           identical(x$details, list(sexes = "ensemble", annees = NULL, ages = 108L, lignes = 1L)) &&
           isTRUE(contient(x, "l_x nul au premier âge (aucun q_x défini) : ensemble, âge 108.",
                           "clôt le groupe et doit suivre un l_x non nul.")))
verifier("table_reference, l_x (T5) : l_x = 10, 0, 4 : refus table_lx_non_decroissants (avant table_lx_nul)",
         leve_refus(tl(lx_df(108:110, c(10, 0, 4))), "table_lx_non_decroissants"))
verifier("table_reference, l_x : -0 se comporte comme 0 (zéros terminaux admis, q_x = 1 ; premier âge -0, refus table_lx_nul)",
         identical(tl(lx_df(0:1, c(10, -0)))$qx, 1) && identical(tl(lx_df(0:2, c(10, -0, 0))), tl(lx_df(0:1, c(10, 0)))) &&
           leve_refus(tl(lx_df(0:1, c(-0, 0))), "table_lx_nul"))
# Deux groupes (sexe, annee) : l'un clos par deux zéros, l'autre non ; aucun
# q_x entre les groupes, le zéro de l'un n'affecte pas l'autre.
t <- tl(lx_df(c(0:3, 0:2), c(8, 2, 0, 0, 5, 4, 1), sexe = "H", annee = rep(c(2000L, 2001L), c(4L, 3L))))
verifier("table_reference, l_x (T5) : zéros terminaux par groupe (sexe, annee), q_x = 6/8 et 1 pour 2000, 1/5 et 3/4 pour 2001",
         identical(t$age, c(0L, 1L, 0L, 1L)) && identical(t$annee, c(2000L, 2000L, 2001L, 2001L)) &&
           identical(t$qx, c(0.75, 1, 0.2, 0.75)))
# T6 : dernier âge l_omega > 0, q_omega non posé.
verifier("table_reference, l_x (T6) : l_x = 10, 5, 2 aux âges 104 à 106 : deux lignes, q_106 absent",
         identical(tl(lx_df(104:106, c(10, 5, 2)))$age, 104:105))
# T7 : échelle de l_x sans effet, premier âge quelconque.
LX7 <- c(98000, 97000, 95500, 93000)
t1 <- tl(lx_df(40:43, LX7)); t2 <- tl(lx_df(40:43, 2 * LX7))
verifier("table_reference, l_x (T7) : l et 2 l donnent les mêmes q_x et la même empreinte de table ; premier âge 40 admis",
         identical(t1$qx, t2$qx) && identical(empreinte_table(t1), empreinte_table(t2)) && identical(t1$age, 40:42))
# T8 : l_x non entiers admis.
verifier("table_reference, l_x (T8) : l_x non entiers, q_x exacts au bit près",
         identical(tl(lx_df(0:3, c(1000.5, 999.25, 400.125, 7.75)))$qx,
                   c(0x1.4784286d8363fp-10, 0x1.32fb73dce6d44p-1, 0x1.f61545fa66d91p-1)))
# T9 : refus partagés et propres aux l_x.
verifier("table_reference, l_x (T9) : âges 0, 1, 3 : refus table_ages_non_contigus",
         leve_refus(tl(lx_df(c(0L, 1L, 3L), c(10, 9, 8))), "table_ages_non_contigus"))
for (v in list(c("10", "9"), factor(c("10", "9")))) {
  x <- refus(tl(lx_df(0:1, v)))
  verifier(sprintf("table_reference, l_x (T9) : lx de classe %s, refus table_colonne_mal_typee", class(v)),
           identical(x$motif, "table_colonne_mal_typee") && identical(x$details$colonne, "lx") &&
             isTRUE(contient(x, "lx : nombre")))
}
for (v in list(NA_real_, NaN, Inf, -Inf, NA_integer_)) {
  x <- refus(tl(lx_df(0:2, c(10, v, 5))))
  verifier(sprintf("table_reference, l_x (T9) : l_x %s, refus table_lx_non_fini, ligne 2 citée avec son âge", format(v)),
           identical(x$motif, "table_lx_non_fini") && identical(x$details$lignes, 2L) && identical(x$details$ages, 1L) &&
             isTRUE(contient(x, "aux lignes 2 (ensemble, âge 1)")))
}
x <- refus(tl(lx_df(0:2, c(10, 5, -1), sexe = "F", annee = 2000L)))
verifier("table_reference, l_x (T9) : l_x = -1, refus table_lx_negatif, ligne citée avec son groupe et son âge",
         identical(x$motif, "table_lx_negatif") && identical(x$details$lignes, 3L) && identical(x$details$annees, 2000L) &&
           isTRUE(contient(x, "aux lignes 3 (F, année 2000, âge 2)")))
verifier("table_reference, l_x (T9) : lx entier, mêmes q_x qu'en double",
         identical(tl(lx_df(0:2, c(100000L, 99616L, 99583L)))$qx, tl(lx_df(0:2, c(100000, 99616, 99583)))$qx))
# T10 : cohérence des colonnes et de la forme d'origine.
x <- refus(tl(lx_df(0:2, c(10, 9, 8)), forme_origine = "qx"))
verifier("table_reference, l_x (T10) : lx sous la forme d'origine par défaut, refus table_forme_incoherente",
         identical(x$motif, "table_forme_incoherente") && identical(x$details$colonnes, "lx") &&
           identical(x$details$forme_origine, "qx") && isTRUE(contient(x, "déclarer forme_origine = « lx »")))
verifier("table_reference, l_x (T10) : forme d'origine par défaut de table_reference(), lx refusée",
         leve_refus(table_reference(lx_df(0:2, c(10, 9, 8)), "essai", "importee", "test unitaire"),
                    "table_forme_incoherente"))
x <- refus(tl(transform(lx_df(0:2, c(10, 9, 8)), qx = 0.1)))
verifier("table_reference, l_x (T10) : qx et lx ensemble, refus table_forme_incoherente",
         identical(x$motif, "table_forme_incoherente") && identical(x$details$colonnes, c("qx", "lx")) &&
           isTRUE(contient(x, "reçues ensemble")))
t <- tl(data.frame(age = 0:1, sexe = "H", qx = c(0.1, 0.2)))
verifier("table_reference, l_x (T10) : qx déclarée forme d'origine lx admise, q_x inchangés",
         identical(attr(t, "forme_origine"), "lx") && identical(t$qx, c(0.1, 0.2)))
verifier("table_reference, l_x (T10) : un objet issu de l_x passe controler_forme_tables()",
         is.null(refus(controler_forme_tables(list(a = tl(lx_df(0:2, c(100000, 99616, 99583))))))))
x <- refus(tl(data.frame(age = 0:2, sexe = "H")))
verifier("table_reference : ni qx ni lx, refus table_colonne_manquante, details$colonne « qx », message des deux formes",
         identical(x$motif, "table_colonne_manquante") && identical(x$details$colonne, "qx") &&
           isTRUE(contient(x, "« qx » (une table de référence entre par « qx » ou par « lx »)")))
x <- refus(tr(transform(TR, l_x = 1)))
verifier("table_reference : colonne inconnue, message des colonnes admises (qx ou lx ; annee ou generation, ADR 0019)",
         isTRUE(contient(x, "(admises : age, sexe, qx ou lx, annee ou generation)")))
# T11 : q_x hors bornes, lignes citées avec leur groupe et leur âge.
x <- refus(tr(data.frame(age = 0:2, sexe = "ensemble", qx = c(0.01, -0.001, 0.02))))
verifier("table_reference (T11) : q_x hors de [0, 1], ligne citée avec son groupe et son âge, details$ages",
         identical(x$motif, "table_qx_hors_bornes") && identical(x$details$lignes, 2L) &&
           identical(x$details$ages, 1L) && identical(x$details$sexes, "ensemble") && is.null(x$details$annees) &&
           isTRUE(contient(x, "lignes 2 (ensemble, âge 1)")))

# --- table de génération (ADR 0019, points 1 et 2 ; #272) ----------------------
# Spécification d'actuary-approfondi (commentaire 6860921818 de #272, § 5),
# cas T1 à T7. Cas construits à la main, aucun tirage ; q_x attendus :
# rapports de petits entiers, calculés à la main ; numéros de ligne, âges,
# générations, motifs, details et extraits de message : valeurs calculées à
# la main. details de T7 : valeurs à bb2c318, calculées à la main et
# confirmées identical() à la bibliothèque installée depuis ce commit.
G1 <- data.frame(age = c(60L, 61L, 60L, 61L, 60L, 61L), sexe = c("F", "F", "F", "F", "H", "H"),
                 generation = c(1950L, 1950L, 1951L, 1951L, 1950L, 1950L), qx = c(0.01, 0.02, 0.03, 0.04, 0.05, 0.06),
                 stringsAsFactors = FALSE)
tg <- function(x) tr(x, statut = "importee", parametres = NULL)
t <- tg(G1)
verifier("table_reference, génération (T1) : table en q_x admise, colonnes age, sexe, qx, generation, types, ordre canonique (sexe, génération, âge)",
         identical(names(t), c("age", "sexe", "qx", "generation")) && is.integer(t$age) && is.character(t$sexe) &&
           is.double(t$qx) && is.integer(t$generation) && identical(t$sexe, c("H", "H", "F", "F", "F", "F")) &&
           identical(t$generation, c(1950L, 1950L, 1950L, 1950L, 1951L, 1951L)) &&
           identical(t$age, c(60L, 61L, 60L, 61L, 60L, 61L)) && identical(t$qx, c(0.05, 0.06, 0.01, 0.02, 0.03, 0.04)) &&
           identical(class(t), c("table_reference", "data.frame")) && identical(attr(t, "row.names"), 1:6))
verifier("table_reference, génération (T1) : objet identical() pour l'ordre reçu inverse et pour un ordre entrelacé",
         identical(tg(G1[6:1, ]), t) && identical(tg(G1[c(2L, 5L, 1L, 6L, 3L, 4L), ]), t))
# T2 : deux générations, premiers âges 2 et 0, derniers âges 4 et 1 ; reçues
# 1951 d'abord.
t <- tl(lx_df(c(0L, 1L, 2L, 3L, 4L), c(4, 3, 10, 8, 5), sexe = "F", generation = c(1951L, 1951L, 1950L, 1950L, 1950L)))
verifier("table_reference, génération (T2) : l_x par génération, q_2 = 2/10, q_3 = 3/8 (1950), q_0 = 1/4 (1951), aucun q au dernier âge, rien avant le premier",
         identical(t$age, c(2L, 3L, 0L)) && identical(t$generation, c(1950L, 1950L, 1951L)) &&
           identical(t$qx, c(0.2, 0.375, 0.25)) && identical(t$sexe, rep("F", 3L)) &&
           identical(names(t), c("age", "sexe", "qx", "generation")) && identical(attr(t, "forme_origine"), "lx"))
# T3 : contre-exemple d'enchaînement (1950 finit à 5 ans, 1951 commence à 6) ;
# enchaînées, les deux lignes donneraient l_6 = 9 > l_5 = 6 (hausse).
X3 <- lx_df(c(4L, 5L, 6L, 7L), c(10, 6, 9, 3), sexe = "H", generation = c(1950L, 1950L, 1951L, 1951L))
t3 <- tl(X3)
X3a <- X3; names(X3a)[names(X3a) == "generation"] <- "annee"
t3a <- tl(X3a)
verifier("table_reference, génération (T3) : aucun q_x entre deux générations (q_4 = 4/10, q_6 = 6/9) ; sous annee, mêmes q_x, autre empreinte",
         identical(t3$age, c(4L, 6L)) && identical(t3$qx, c(0.4, 2 / 3)) && identical(t3$generation, c(1950L, 1951L)) &&
           identical(t3a$qx, t3$qx) && identical(t3a$age, t3$age) && identical(t3a$annee, t3$generation) &&
           !identical(empreinte_table(t3a), empreinte_table(t3)))
# T4 : refus de forme.
x <- refus(tg(transform(G1, annee = 2000L)))
verifier("table_reference, génération (T4) : annee et generation reçues ensemble, refus table_annee_et_generation, details$colonnes",
         identical(x$module, "donnees") && identical(x$motif, "table_annee_et_generation") &&
           identical(x$details, list(colonnes = c("annee", "generation"))) &&
           isTRUE(contient(x, "colonnes « annee » et « generation » reçues ensemble", "au plus un axe temporel",
                           "« annee » (année calendaire, table prospective)",
                           "« generation » (année de naissance, table de génération).")))
verifier("table_reference, génération (T4) : annee et generation avec q_x manquant, table_annee_et_generation avant tout contrôle de valeurs ; colonne inconnue d'abord",
         leve_refus(tg(transform(G1, annee = 2000L, qx = NA_real_)), "table_annee_et_generation") &&
           leve_refus(tg(transform(G1, annee = 2000L, z = 1)), "table_colonne_inconnue"))
x <- refus(tg(setNames(G1, c("age", "sexe", "génération", "qx"))))
verifier("table_reference, génération (T4) : colonne « génération » accentuée, refus table_colonne_inconnue",
         identical(x$motif, "table_colonne_inconnue") && identical(x$details$colonne, "génération") &&
           isTRUE(contient(x, "(admises : age, sexe, qx ou lx, annee ou generation)")))
for (v in list(1950.5, NA_integer_, factor(1950L), "1950")) {
  x <- refus(tg(transform(G1, generation = v)))
  verifier(sprintf("table_reference, génération (T4) : generation %s (%s), refus table_colonne_mal_typee",
                   format(v), class(v)),
           identical(x$motif, "table_colonne_mal_typee") && identical(x$details$colonne, "generation") &&
             isTRUE(contient(x, "generation : entier")))
}
# T5 : refus de contenu nommant la génération.
x <- refus(tg(data.frame(age = c(60L, 62L, 60L, 61L), sexe = "F", generation = c(1951L, 1950L, 1950L, 1951L), qx = 0.01)))
verifier("table_reference, génération (T5) : trou, table_ages_non_contigus citant sexe, génération et âges ; details",
         identical(x$motif, "table_ages_non_contigus") &&
           identical(x$details, list(lignes = 2L, sexes = "F", generations = 1950L, ages = 60L, ages_suivants = 62L,
                                     lignes_precedentes = 3L)) &&
           isTRUE(contient(x, "entre les lignes 3 et 2 (F, génération 1950, âges 60 et 62).")))
# Onze trous reçus en ordre inverse (âges 22, 20, ..., 0) : dix paires citées
# puis le total ; details complets, lignes_precedentes (ligne qui précède le
# trou, âge ages) et lignes (ligne qui le suit, âge ages_suivants) en
# numérotation reçue (visa d'actuary, C1 et C2 ; valeurs calculées à la main).
x <- refus(tg(data.frame(age = seq(22L, 0L, by = -2L), sexe = "F", generation = 1950L, qx = 0.01)))
verifier("table_reference, génération (T5) : onze trous, dix paires citées puis le total, details lignes_precedentes et lignes",
         identical(x$motif, "table_ages_non_contigus") &&
           identical(x$details, list(lignes = 11:1, sexes = rep("F", 11L), generations = rep(1950L, 11L),
                                     ages = seq(0L, 20L, by = 2L), ages_suivants = seq(2L, 22L, by = 2L),
                                     lignes_precedentes = 12:2)) &&
           isTRUE(contient(x, "entre les lignes 12 et 11 (F, génération 1950, âges 0 et 2), 11 et 10",
                           "3 et 2 (F, génération 1950, âges 18 et 20) … (11 paires en tout ; liste complète dans les détails du refus).")) &&
           !grepl("âges 20 et 22", conditionMessage(x), fixed = TRUE))
x <- refus(tg(data.frame(age = c(60L, 61L, 60L), sexe = "F", generation = 1950L, qx = 0.01)))
verifier("table_reference, génération (T5) : doublon, table_age_double « au sein d'un même sexe et d'une même génération »",
         identical(x$motif, "table_age_double") && identical(x$details, list(lignes = 3L)) &&
           isTRUE(contient(x, "au sein d'un même sexe et d'une même génération, lignes 3.")))
x <- refus(tl(lx_df(rep(0:2, 2), c(10, 11, 5, 10, 9, 12), sexe = "H", generation = rep(c(1950L, 1951L), each = 3L))))
verifier("table_reference, génération (T5) : hausses dans deux générations, paires citées avec leur génération, aucune paire entre générations",
         identical(x$motif, "table_lx_non_decroissants") &&
           identical(x$details, list(sexes = c("H", "H"), generations = c(1950L, 1951L), ages = c(0L, 1L),
                                     lx = c(10, 9), lx_suivants = c(11, 12), lignes = c(1L, 5L), lignes_suivantes = c(2L, 6L))) &&
           isTRUE(contient(x, "2 paire(s)", "H, génération 1950, âges 0 et 1 (l_x = 10 puis 11) ; H, génération 1951, âges 1 et 2 (l_x = 9 puis 12)")))
x <- refus(tl(lx_df(0:22, rep(c(10, 20), length.out = 23), generation = 1960L)))
verifier("table_reference, génération (T5) : onze hausses, dix citées puis le total, liste complète dans details",
         identical(x$motif, "table_lx_non_decroissants") && identical(x$details$ages, seq(0L, 20L, by = 2L)) &&
           identical(x$details$generations, rep(1960L, 11L)) && !("annees" %in% names(x$details)) &&
           isTRUE(contient(x, "11 paire(s)", "ensemble, génération 1960, âges 18 et 19",
                           "… (11 paires en tout ; liste complète dans les détails du refus)")) &&
           !grepl("âges 20 et 21", conditionMessage(x), fixed = TRUE))
x <- refus(tl(lx_df(c(0L, 1L, 5L), c(10, 9, 8), sexe = "H", generation = c(1950L, 1950L, 1951L))))
verifier("table_reference, génération (T5) : une génération à un seul âge, table_lx_age_unique",
         identical(x$motif, "table_lx_age_unique") &&
           identical(x$details, list(sexes = "H", generations = 1951L, ages = 5L, lignes = 3L)) &&
           isTRUE(contient(x, "un seul âge pour H, génération 1951 (âge 5)", "par sexe (et par année ou par génération).")))
x <- refus(tl(lx_df(c(0:2, 0:1), c(10, 0, 0, 0, 0), sexe = "H", generation = rep(c(1950L, 1951L), c(3L, 2L)))))
verifier("table_reference, génération (T5) : 1950 close par deux zéros admise, 1951 à premier âge nul, table_lx_nul sur 1951 seule",
         identical(x$motif, "table_lx_nul") &&
           identical(x$details, list(sexes = "H", generations = 1951L, ages = 0L, lignes = 4L)) &&
           isTRUE(contient(x, "H, génération 1951, âge 0", "(et d'une année ou d'une génération)")))
x <- refus(tl(lx_df(0:2, c(10, NA, 5), sexe = "F", generation = 1950L)))
verifier("table_reference, génération (T5) : l_x manquant, table_lx_non_fini",
         identical(x$motif, "table_lx_non_fini") &&
           identical(x$details, list(lignes = 2L, ages = 1L, sexes = "F", generations = 1950L)) &&
           isTRUE(contient(x, "aux lignes 2 (F, génération 1950, âge 1)")))
x <- refus(tl(lx_df(0:2, c(10, 5, -1), sexe = "F", generation = 1950L)))
verifier("table_reference, génération (T5) : l_x négatif, table_lx_negatif",
         identical(x$motif, "table_lx_negatif") &&
           identical(x$details, list(lignes = 3L, ages = 2L, sexes = "F", generations = 1950L)) &&
           isTRUE(contient(x, "aux lignes 3 (F, génération 1950, âge 2)")))
x <- refus(tg(data.frame(age = 0:2, sexe = "ensemble", generation = 2000L, qx = c(0.01, 1.5, 0.02))))
verifier("table_reference, génération (T5) : q_x hors de [0, 1], table_qx_hors_bornes",
         identical(x$motif, "table_qx_hors_bornes") &&
           identical(x$details, list(lignes = 2L, ages = 1L, sexes = "ensemble", generations = 2000L)) &&
           isTRUE(contient(x, "aux lignes 2 (ensemble, génération 2000, âge 1)")))
x <- refus(tg(data.frame(age = 0L, sexe = c("F", "ensemble", "H", "H"), generation = c(1950L, 1950L, 1951L, 1952L), qx = 0.01)))
verifier("table_reference, génération (T5) : ensemble et F dans la même génération, table_sexes_melanges « (générations 1950) »",
         identical(x$motif, "table_sexes_melanges") && identical(x$details, list(generations = 1950L)) &&
           isTRUE(contient(x, "coexiste avec H ou F (générations 1950).")))
# T6 : générations extrêmes adjacentes (aucune différence d'entiers calculée).
M <- .Machine$integer.max
t <- tg(data.frame(age = c(0L, 1L, 0L, 1L), sexe = "H", generation = c(M, M, -M, -M), qx = c(0.1, 0.2, 0.3, 0.4)))
t6 <- tl(lx_df(c(0L, 1L, 0L, 1L), c(8, 6, 4, 1), sexe = "H", generation = c(M, M, -M, -M)))
verifier("table_reference, génération (T6) : générations ±.Machine$integer.max, aucun débordement, deux groupes distincts",
         identical(t$generation, c(-M, -M, M, M)) && identical(t$qx, c(0.3, 0.4, 0.1, 0.2)) &&
           identical(t6$generation, c(-M, M)) && identical(t6$qx, c(0.75, 0.25)))
# generation hors de la plage des integer de R (double entier) : refusée
# comme mal typée, jamais convertie en NA (ADR 0019, point 1.1 ; constat
# d'audit) ; la borne elle-même, en double, est admise.
for (v in list(3e9, -3e9, -2147483648)) {
  x <- refus(tg(data.frame(age = 0:1, sexe = "H", qx = 0.1, generation = v)))
  verifier(sprintf("table_reference, génération : generation = %.0f (double hors des integer), refus table_colonne_mal_typee", v),
           identical(x$motif, "table_colonne_mal_typee") && identical(x$details, list(colonne = "generation")))
}
verifier("table_reference, génération : generation = 2147483647 (double, borne des integer) admise, rendue integer",
         identical(tg(data.frame(age = 0:1, sexe = "H", qx = 0.1, generation = 2147483647))$generation, rep(M, 2L)))
# T7 : details des refus touchés, tables sans axe et à annee : inchangés.
T7 <- list(
  qx_hors_0 = list(refus(tr(data.frame(age = 0:2, sexe = "ensemble", qx = c(0.01, -0.001, 0.02)))),
                   list(lignes = 2L, ages = 1L, sexes = "ensemble", annees = NULL)),
  lx_non_fini_0 = list(refus(tl(lx_df(0:2, c(10, NA, 5)))), list(lignes = 2L, ages = 1L, sexes = "ensemble", annees = NULL)),
  lx_negatif_an = list(refus(tl(lx_df(0:2, c(10, 5, -1), sexe = "F", annee = 2000L))),
                       list(lignes = 3L, ages = 2L, sexes = "F", annees = 2000L)),
  melange_0 = list(refus(tr(data.frame(age = 0L, sexe = c("H", "ensemble"), qx = 0.01))), list(annees = NULL)),
  melange_an = list(refus(tr(data.frame(age = 0L, sexe = c("H", "ensemble"), qx = 0.01, annee = 2020L))), list(annees = 2020L)),
  double_an = list(refus(tr(data.frame(age = c(0L, 0L), sexe = "H", qx = 0.01, annee = 2020L))), list(lignes = 2L)),
  unique_0 = list(refus(tl(lx_df(c(60:62, 70L), c(100, 90, 80, 50), sexe = c("H", "H", "H", "F")))),
                  list(sexes = "F", annees = NULL, ages = 70L, lignes = 4L)),
  non_decr_0 = list(refus(tl(lx_df(0:2, c(10, 11, 5)))),
                    list(sexes = "ensemble", annees = NULL, ages = 0L, lx = 10, lx_suivants = 11, lignes = 1L,
                         lignes_suivantes = 2L)),
  non_decr_an = list(refus(tl(lx_df(c(0:2, 0:2), c(10, 11, 5, 10, 9, 8), sexe = "H", annee = rep(c(1950L, 1951L), each = 3)))),
                     list(sexes = "H", annees = 1950L, ages = 0L, lx = 10, lx_suivants = 11, lignes = 1L,
                          lignes_suivantes = 2L)),
  nul_an = list(refus(tl(lx_df(0:1, c(0, 0), sexe = "F", annee = 1990L))),
                list(sexes = "F", annees = 1990L, ages = 0L, lignes = 1L)),
  inconnue = list(refus(tr(transform(TR, foo = 1))), list(colonne = "foo")),
  mal_typee = list(refus(tr(transform(TR, annee = 2020.5))), list(colonne = "annee")))
for (n in names(T7))
  verifier(sprintf("table_reference, génération (T7) : details du refus %s (table sans axe ou à annee) inchangés", n),
           !is.null(T7[[n]][[1L]]) && identical(T7[[n]][[1L]]$details, T7[[n]][[2L]]))

# --- cas limites ----------------------------------------------------------------

verifier("aucune ligne : refus base_vide (Q10)", leve_refus(pt(F1[0, ]), "base_vide"))
d <- tete("1950-01-01", "2016-01-01", NA, "deces", "A")
x <- refus(prep(d = d, roles = R_T, segmentation = character(0), exclusions = "sortie_manquante"))
verifier("toutes les lignes exclues : refus aucune_ligne_conservee, message nomme le motif (Q10)",
         identical(x$motif, "aucune_ligne_conservee") && isTRUE(contient(x, "sortie_manquante")) &&
           identical(x$details$lignes_exclues, 1L))

# Constat M1 : colonne déclarée présente deux fois sous le même nom.
x <- refus(pt(cbind(F1, sortie = D(c("2030-01-01", "2030-01-01")))))
verifier("colonne présente deux fois dans les données : refus colonne_ambigue, message nomme colonne et rôle",
         identical(x$motif, "colonne_ambigue") && isTRUE(contient(x, "sortie", "date_sortie")))

# Nom de colonne NA (#321 ; spécification d'actuary, Q2) : un rôle ne pouvant
# valoir NA (roles_mal_formes), une colonne nommée NA est toujours hors rôle ;
# comme un nom vide ou en double hors rôle, elle est admise et jamais lue (avant
# #321 : refus colonne_ambigue citant sept rôles « NA », mesuré). Seul
# lignes_conservees (l'entrée recopiée) diffère du témoin, par ce nom. Une colonne
# de rôle nommée NA est une colonne absente ; une vraie colonne de rôle en double
# reste refusée, sans « NA » dans le refus. Contre-épreuve : les cas 1 et 3
# échouent sur le code antérieur.
local({
  PLAN <- list(
    transition = VD, periode = PER, delai_declaration = 0,
    segmentation = "sexe",
    validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
    etapes = list(donnees = list(exclusions = "entree_manquante"),
                  exposition = list(convention = "plus_fine", par_annee = FALSE),
                  brut = list(estimateurs = "poisson", niveau = 0.95)))
  PLAN0 <- PLAN; PLAN0$etapes$donnees$exclusions <- character(0)
  B1 <- BASE; B1$entree[2L] <- as.Date(NA)  # une ligne exclue (entree_manquante)
  avertissements <- function(expr) {
    n <- 0L
    withCallingHandlers(force(expr), warning = function(w) { n <<- n + 1L; invokeRestart("muffleWarning") })
    n
  }
  nom_na <- function(d, nom) { names(d)[names(d) == nom] <- NA_character_; d }
  for (cfg in list(list("sans exclusion", BASE, PLAN0), list("avec une exclusion (entree_manquante)", B1, PLAN))) {
    d <- cfg[[2L]]; plan <- cfg[[3L]]
    dn <- nom_na(d, "autre_colonne")
    verifier(sprintf("#321 %s : colonne hors rôle nommée NA : construction admise sans erreur ni avertissement R, étapes identiques au témoin hors lignes_conservees, lignes_conservees identique au témoin au nom NA près, empreintes de données et de résultat du témoin", cfg[[1L]]), {
      x <- tryCatch(construire_table(dn, ROLES, plan), error = function(e) e)
      if (inherits(x, "error")) return(if (inherits(x, "refus_tablexp")) paste(x$motif, conditionMessage(x)) else conditionMessage(x))
      x0 <- construire_table(d, ROLES, plan)
      lc <- x$etapes$donnees$resultat$lignes_conservees
      e <- x$etapes; e0 <- x0$etapes
      e$donnees$resultat$lignes_conservees <- NULL; e0$donnees$resultat$lignes_conservees <- NULL
      if (!identical(names(lc), c(names(d)[1:7], NA_character_))) "noms de lignes_conservees : le nom NA doit être recopié"
      else if (!identical(setNames(lc, names(d)), x0$etapes$donnees$resultat$lignes_conservees)) "lignes_conservees différentes du témoin au nom NA près"
      else if (!identical(e, e0)) "étapes différentes du témoin"
      else if (!identical(x$fiche$empreintes$donnees, x0$fiche$empreintes$donnees) ||
               !identical(x$fiche$empreintes$resultat, x0$fiche$empreintes$resultat)) "empreintes différentes du témoin"
      else if (avertissements(construire_table(dn, ROLES, plan)) != 0L) "avertissement R"
      else TRUE
    })
    x <- refus(construire_table(nom_na(d, "sexe"), ROLES, plan))
    verifier(sprintf("#321 %s : colonne de rôle sexe nommée NA : refus colonne_absente, message et details exacts (rôle sexe, colonne sexe), aucun NA", cfg[[1L]]),
             identical(x$motif, "colonne_absente") &&
               identical(conditionMessage(x), "Colonne absente des données : « sexe » (rôle « sexe »).") &&
               identical(x$details, list(role = "sexe", colonne = "sexe")))
    x <- refus(construire_table(cbind(dn, sortie = d$sortie), ROLES, plan))
    verifier(sprintf("#321 %s : colonne de rôle en double (sortie) en présence d'un nom NA : refus colonne_ambigue, message et details exacts (le seul rôle date_sortie, aucun NA)", cfg[[1L]]),
             identical(x$motif, "colonne_ambigue") &&
               identical(conditionMessage(x), "Colonne présente plusieurs fois sous le même nom dans les données : « sortie » (rôle « date_sortie »).") &&
               identical(x$details, list(role = "date_sortie", colonne = "sortie")))
  }
})

# Constat m2 : étendue des dates hors de la précision de la fusion.
d <- tete("1950-01-01", c("2016-01-01", "2017-01-01"), c("2018-01-01", "2018-01-01"), c("rachat", "terme"))
d$sortie[1] <- structure(5e15, class = "Date")
# Depuis #19, le domaine des dates [0001-01-01, 9999-12-31] est contrôlé en amont
# (refus date_hors_domaine) : 5e15 jours n'atteint plus la fusion par tête, dont
# le refus dates_hors_plage reste atteint par appel direct (étendue de 5e15 jours).
verifier("date de sortie 5e15 jours : refus date_hors_domaine (#19), avant la fusion par tête",
         leve_refus(pt(d), "date_hors_domaine"))
verifier("fusion par tête, étendue de 5e15 jours (appel direct) : refus dates_hors_plage (et non erreur ordinaire)",
         leve_refus(tablexp:::fusionner_intervalles(c(1L, 2L), c(0, 0), c(5e15, 1)), "dates_hors_plage"))

# Constat m1 : cause des observations toujours en chaîne.
verifier("cause des observations : character (unité tête et unité contrat)",
         is.character(pt(F4)$resultat$observations$cause) && is.character(pt(F4, roles = R_C)$resultat$observations$cause))

# --- Q7 : lecture B d'E2.4 (décision du mainteneur du 16/10/2026) ------------

# Deux contrats d'une tête : A (entrée 2016-01-01, décès à sA), B en cours
# (entrée 2018-01-01, date de sortie sB). B = 2025-01-01 (délai 0).
q7 <- function(sA, sB, delai = 0, cA = "deces")
  pt(tete("1950-01-01", c("2016-01-01", "2018-01-01"), c(sA, sB), c(cA, "en_cours")), delai = delai)
for (cas in list(
  list(nom = "1 : décès 2025-02-01 (>= B), B en cours sortie NA", sA = "2025-02-01", sB = NA, delai = 0),
  list(nom = "2 : décès 2025-02-01, B en cours sortie 2025-01-15", sA = "2025-02-01", sB = "2025-01-15", delai = 0),
  list(nom = "3 : décès 2025-02-01, B en cours sortie 2025-03-01", sA = "2025-02-01", sB = "2025-03-01", delai = 0),
  list(nom = "4 : décès 2024-12-01, délai 90 (B = 2024-10-03), B en cours sortie NA", sA = "2024-12-01", sB = NA,
       delai = 90))) {
  r <- tryCatch(q7(cas$sA, cas$sB, cas$delai), refus_tablexp = function(e) e)
  verifier(sprintf("Q7 cas %s : accepté, relevé = 1, composante en cours [2016-01-01, +Inf), 0 décès, avertissement", cas$nom),
           if (inherits(r, "refus_tablexp")) paste("refus", r$motif)
           else if (!identical(r$diagnostics$releves$observations_apres_deces_hors_periode, 1L)) "relevé"
           else if (!identical(lire(r$resultat$observations), obs_attendue("2016-01-01", NA, "en_cours"))) "composante"
           else if (!("observations_apres_deces_hors_periode" %in% r$avertissements$code)) "avertissement"
           else TRUE)
}
x <- refus(q7("2022-03-01", NA))
verifier("Q7 cas 5 : décès 2022-03-01 (< B), B en cours : refus tete_observee_apres_deces, lignes 1 et 2",
         identical(x$details$lignes$tete_observee_apres_deces, 1:2))
x <- refus(pt(tete("1950-01-01", c("2010-01-01", "2012-01-01"), c("2014-06-01", NA), c("deces", "en_cours"))))
verifier("Q7 : décès avant le début de période, B en cours : refus tete_observee_apres_deces",
         identical(x$details$lignes$tete_observee_apres_deces, 1:2))
r <- pt(tete("1950-01-01", c("2016-01-01", "2018-01-01"), c("2025-02-01", "2025-03-01"), c("deces", "deces")))
verifier("Q7 : deux décès à dates différentes, tous deux >= B : accepté, relevé = 1",
         identical(r$diagnostics$releves$observations_apres_deces_hors_periode, 1L))
verifier("Q7 : sans observation après décès, relevé = 0 ; sans id_tete, relevé NA",
         identical(pt(F4)$diagnostics$releves$observations_apres_deces_hors_periode, 0L) &&
           identical(pt(F4, roles = R_C)$diagnostics$releves$observations_apres_deces_hors_periode, NA_integer_))

# Relevé en unité contrat (E2.4, M46, M48 : contrôle par identifiant de tête
# quelle que soit l'unité). Période 2016-01-01 -> 2023-12-31, délai 30 :
# fin effective 2023-12-01, B = 2023-12-02. Tête T1 : contrat décédé à sA,
# second contrat en cours.
PER_RA <- list(debut = D("2016-01-01"), fin = D("2023-12-31"))
t1 <- function(sA, id = "T1", naissance = c("1950-01-01", "1950-01-01"))
  tete(naissance, c("2016-01-01", "2018-01-01"), c(sA, NA), c("deces", "en_cours"), id)
pra <- function(d, transition = RA, exclusions = character(0))
  prep(d = d, roles = R_T, transition = transition, segmentation = character(0), periode = PER_RA,
       delai = 30, exclusions = exclusions)
r <- pra(t1("2023-12-20"))
verifier("relevé, unité contrat (en_cours -> rachat), décès 2023-12-20 >= B = 2023-12-02 : relevé = 1, averti",
         identical(r$resultat$unite_observation, "contrat") &&
           identical(r$diagnostics$releves$observations_apres_deces_hors_periode, 1L) &&
           "observations_apres_deces_hors_periode" %in% r$avertissements$code)
x <- refus(pra(t1("2023-11-20")))
verifier("unité contrat, décès 2023-11-20 < B : refus tete_observee_apres_deces, lignes 1 et 2",
         identical(x$motif, "ligne_invalide") &&
           identical(x$details$lignes$tete_observee_apres_deces, 1:2))

# Exclusion de tête déclarée : T3 (naissances discordantes, même profil de
# décès après B) est écartée et n'entre pas dans le relevé (règle d'actuary :
# relevé calculé sur les seules lignes conservées).
d <- rbind(t1("2023-12-20"), t1("2023-12-20", "T3", c("1950-01-01", "1951-01-01")))
for (tr_ in list(RA, VD)) {
  r <- pra(d, transition = tr_, exclusions = "tete_naissance_incoherente")
  verifier(sprintf("relevé, %s -> %s, T3 exclue (tete_naissance_incoherente) : relevé = 1 (et non 2), lignes 1 et 2 conservées",
                   tr_$depart, tr_$arrivee),
           identical(r$diagnostics$releves$observations_apres_deces_hors_periode, 1L) &&
             identical(r$resultat$numeros_conserves, 1:2) &&
             any(grepl("Relevé : 1 ", r$avertissements$message[
               r$avertissements$code == "observations_apres_deces_hors_periode"], fixed = TRUE)))
}
# Deux exclusions de tête déclarées : T1 (décès >= B, relevé), T2 (décès
# 2023-11-20 < B, écartée par tete_observee_apres_deces), T3 (écartée par
# tete_naissance_incoherente) : seules les lignes de T1 sont conservées.
d <- rbind(t1("2023-12-20"), t1("2023-11-20", "T2"), t1("2023-12-20", "T3", c("1950-01-01", "1951-01-01")))
for (tr_ in list(RA, VD)) {
  r <- pra(d, transition = tr_, exclusions = c("tete_naissance_incoherente", "tete_observee_apres_deces"))
  verifier(sprintf("relevé, %s -> %s, T2 et T3 exclues (deux motifs de tête) : relevé = 1, lignes 1 et 2 conservées",
                   tr_$depart, tr_$arrivee),
           identical(r$diagnostics$releves$observations_apres_deces_hors_periode, 1L) &&
             identical(r$resultat$numeros_conserves, 1:2) &&
             identical(r$resultat$exclusions$nombre, c(2L, 2L)))
}
# Non-régression (non une preuve de la règle) : résultat identique à
# l'ancien calcul, les lignes à motif de ligne étant déjà hors de `propres`.
d <- rbind(t1("2023-12-20"), tete("1950-01-01", "2017-01-01", "2016-06-01", "rachat", "T1"))
r <- pra(d, exclusions = "sortie_avant_entree")
verifier("relevé : tête dont une seule ligne est exclue (motif de ligne) comptée sur ses lignes conservées (relevé = 1)",
         identical(r$resultat$numeros_conserves, 1:2) &&
           identical(r$diagnostics$releves$observations_apres_deces_hors_periode, 1L))

# Borne B au jour près (B = fin - délai + 1) : période PER (fin 2024-12-31).
for (cas in list(list(delai = 0, sA = "2024-12-31", refuse = TRUE),
                 list(delai = 0, sA = "2025-01-01", refuse = FALSE),
                 list(delai = 30, sA = "2024-12-01", refuse = TRUE),
                 list(delai = 30, sA = "2024-12-02", refuse = FALSE))) {
  r <- tryCatch(pt(t1(cas$sA), delai = cas$delai), refus_tablexp = function(e) e)
  verifier(sprintf("borne B, délai %d, décès %s : %s", cas$delai, cas$sA,
                   if (cas$refuse) "refus tete_observee_apres_deces" else "accepté, relevé = 1"),
           if (cas$refuse) inherits(r, "refus_tablexp") &&
             identical(r$details$lignes$tete_observee_apres_deces, 1:2)
           else !inherits(r, "refus_tablexp") &&
             identical(r$diagnostics$releves$observations_apres_deces_hors_periode, 1L))
}

# --- Q9 : colonnes des observations, lignes exclues, correspondance -----------

d <- data.frame(id = c("A", "B"), t = c(1, 1), n = D(c("1950-01-01", "1950-01-01")),
                e = D(c("2016-01-01", "2017-01-01")), s = D(c("2018-01-01", NA)), c = c("terme", "en_cours"),
                g = factor(c("x", "y")), stringsAsFactors = FALSE)
R9 <- c(id_contrat = "id", id_tete = "t", date_naissance = "n", date_entree = "e", date_sortie = "s",
        cause_sortie = "c", segment = "g")
r <- prep(d = d, roles = R9, segmentation = character(0))
verifier("Q9 (cas q9.R) : segment déclaré hors segmentation -> pas de colonne segment dans les observations",
         !("segment" %in% names(r$resultat$observations)) && "role_non_employe" %in% r$avertissements$code)
verifier("Q9 : segment employé et incohérent dans la tête, tout exclu -> refus aucune_ligne_conservee",
         leve_refus(prep(d = d, roles = R9, segmentation = "segment", exclusions = "tete_segment_incoherent"),
                    "aucune_ligne_conservee"))
d$g <- factor(c("x", "x"))
r <- prep(d = d, roles = R9, segmentation = "segment")
verifier("Q9 : segment employé -> colonne segment, type d'origine (factor) conservé",
         is.factor(r$resultat$observations$segment) && identical(as.character(r$resultat$observations$segment), "x"))
r <- pt(F1, transition = RA)
verifier("rachat (unité contrat) avec id_tete : colonne id_tete dans les observations",
         identical(r$resultat$observations$id_tete, c("T", "T")))
d <- rbind(tete("1950-01-01", "2016-01-01", "2020-01-01", "rachat", "A"),
           tete("1960-01-01", "2017-05-05", NA, "en_cours", "Z"),
           tete("1950-01-01", "2017-01-01", "2018-01-01", "terme", "A"),
           tete("1950-01-01", "2019-01-01", "2021-01-01", "autre", "A"))
verifier("correspondance ligne conservée -> observation : A (lignes 1, 3, 4) -> 1, Z (ligne 2) -> 2",
         identical(pt(d)$resultat$observation_des_lignes, c(1L, 2L, 1L, 1L)) &&
           identical(pt(d, roles = R_C)$resultat$observation_des_lignes, 1:4))
d <- avec(sortie = D(c("2015-12-31", NA, "2022-03-01", "2022-03-01")),
          cause = c("Rachat", "en_cours", "deces", "deces"))
r <- prep(d = d, exclusions = c("cause_hors_modalites", "sortie_avant_entree"))
verifier("ligne 1 exclue pour deux motifs : décomptes par motif 1 et 1, lignes exclues distinctes 1",
         identical(r$resultat$exclusions$nombre, c(1L, 1L)) && identical(r$resultat$nombre_lignes_exclues, 1L))

# --- fusion : vérifiée contre un second algorithme (boucle naïve écrite dans
# le test), tête par tête -------------------------------------------------------

# Nature : valeur attendue calculée par un second algorithme (boucle), sur un
# jeu déterministe sans tirage : 600 têtes de 2 ou 3 lignes (300 de chaque,
# mesuré), dans un ordre mélangé, entrées et durées par arithmétique
# modulaire, 1 ligne sur 7 en cours (+Inf) ; 1123 composantes, 376
# chevauchements, 1 contiguïté, 523 disjonctions (mesuré).
fusionner_intervalles <- tablexp:::fusionner_intervalles
i <- seq_len(1500L)
g <- (i * 7919L) %% 600L + 1L
e <- as.numeric((i * 104729L) %% 3001L)
f <- e + (i * 1299709L) %% 801L
f[i %% 7L == 0L] <- Inf
r <- fusionner_intervalles(g, e, f)
naif <- do.call(rbind, lapply(split(i, g), function(k) {
  k <- k[order(e[k])]; out <- NULL; deb <- e[k[1L]]; fc <- f[k[1L]]
  for (j in k[-1L]) {
    if (e[j] <= fc) fc <- max(fc, f[j]) else { out <- rbind(out, c(deb, fc)); deb <- e[j]; fc <- f[j] }
  }
  rbind(out, c(deb, fc))
}))
verifier("fusion vectorisée = fusion naïve (600 têtes, 1500 lignes, ordre mélangé, 1123 composantes)",
         identical(r$debut, unname(naif[, 1L])) && identical(r$fin, unname(naif[, 2L])) &&
           length(unique(g)) == 600L && nrow(naif) == 1123L && any(is.infinite(r$fin)))

# --- chaîne unique et liste aux noms exacts (#48) -------------------------------

# table_reference() testait is.character() (attributs admis) : la forme exacte
# refuse désormais une chaîne nommée ou à attribut, sous le motif existant.
CHAINES_ATTR <- list("nommée" = c(n = "qx"), "à attribut foo" = structure("qx", foo = "x"))
for (k in names(CHAINES_ATTR)) {
  v <- CHAINES_ATTR[[k]]
  verifier(sprintf("table_reference : nom %s -> refus table_nom_manquant", k),
           leve_refus(tr(nom = v), "table_nom_manquant"))
  verifier(sprintf("table_reference : statut %s -> refus table_statut_inconnu", k),
           leve_refus(tr(statut = v), "table_statut_inconnu"))
  verifier(sprintf("table_reference : source %s -> refus table_source_manquante", k),
           leve_refus(tr(source = v), "table_source_manquante"))
  verifier(sprintf("table_reference : forme_origine %s -> refus table_forme_inconnue", k),
           leve_refus(tr(forme_origine = v), "table_forme_inconnue"))
}
verifier("table_reference : nom, statut, source et forme_origine nus admis (inchangé)",
         inherits(tr(forme_origine = "qx"), "table_reference"))
# Défauts de la table, jugés après le nom : un nom ordinaire laisse venir le refus
# propre à chaque défaut (contre-épreuve du refus du nom bytes, #158).
TR_SEXE <- TR; TR_SEXE$sexe[1L] <- "Z"
TR_EN_PLUS <- TR; TR_EN_PLUS$zz <- 1
DEFAUTS_TABLE <- list(
  list("statut inconnu", list(statut = "zzz"), "table_statut_inconnu"),
  list("source vide", list(source = ""), "table_source_manquante"),
  list("paramètres manquants", list(parametres = NULL), "table_parametres_manquants"),
  list("paramètres inattendus", list(statut = "importee", parametres = list(A = 1)), "table_parametres_inattendus"),
  list("forme_origine inconnue", list(forme_origine = "zz"), "table_forme_inconnue"),
  list("x non data.frame", list(x = 1), "table_mal_formee"),
  list("colonne inconnue", list(x = TR_EN_PLUS), "table_colonne_inconnue"),
  list("sexe hors modalités", list(x = TR_SEXE), "table_sexe_hors_modalites"))
# Nom au codage bytes (#158, règle de #128 ; avant, #111 le citait sous un repère
# et l'admettait) : refus table_nom_manquant dès l'entrée, avant tout autre
# contrôle de la table (donc quel que soit le défaut), message d'une ligne marqué
# UTF-8, sans erreur R, aucune valeur citée ; refus plutôt que l'écriture de la
# fiche, où octets_chaines() le refuserait (chaine_codage_bytes) après les calculs.
ligne_utf8 <- function(r) !grepl("[\n\v\f]", conditionMessage(r)) && identical(Encoding(conditionMessage(r)), "UTF-8")
for (k in c(list(list("aucun défaut", list(), NA_character_)), DEFAUTS_TABLE)) {
  x <- refus(do.call(tr, c(list(nom = OCTETS), k[[2]])))
  verifier(sprintf("table_reference : nom au codage bytes, %s -> refus table_nom_manquant, message propre, sans valeur citée", k[[1]]),
           identical(x$motif, "table_nom_manquant") && identical(x$module, "donnees") && ligne_utf8(x) &&
             isTRUE(contient(x, "Le nom de la table de référence est une chaîne d'encodage « bytes »", "sans deviner",
                             "sans encodage bytes")) &&
             !grepl("<chaîne d'encodage bytes>", conditionMessage(x), fixed = TRUE))
  if (!is.na(k[[3]])) {
    y <- refus(do.call(tr, c(list(nom = "essai"), k[[2]])))
    verifier(sprintf("table_reference : nom ordinaire, %s -> refus %s (contre-épreuve)", k[[1]], k[[3]]),
             identical(y$motif, k[[3]]) && !grepl("encodage « bytes »", conditionMessage(y), fixed = TRUE))
  }
}
x <- refus(tr(nom = structure("essai", class = OCTETS)))
verifier("table_reference : nom de classe bytes (attribut) -> refus table_nom_manquant existant, sans erreur R",
         identical(x$motif, "table_nom_manquant") && isTRUE(contient(x, "sans attribut")))
verifier("table_reference : nom ordinaire non ASCII (UTF-8) admis, nom de l'objet inchangé (contre-épreuve)",
         identical(attr(tr(nom = "d\u00e9c\u00e8s"), "nom"), "d\u00e9c\u00e8s"))
# Source au codage bytes : refus table_source_manquante, nom de la table cité ;
# le nom est jugé d'abord ; un défaut antérieur (statut) l'emporte.
x <- refus(tr(source = OCTETS))
verifier("table_reference : source au codage bytes -> refus table_source_manquante, nom cité, message propre, sans valeur citée",
         identical(x$motif, "table_source_manquante") && identical(x$module, "donnees") && ligne_utf8(x) &&
           isTRUE(contient(x, "Table « essai » : la source est une chaîne d'encodage « bytes »", "sans deviner",
                           "sans encodage bytes")) &&
           !grepl("<chaîne d'encodage bytes>", conditionMessage(x), fixed = TRUE))
verifier("table_reference : source ordinaire non ASCII (UTF-8) admise, attribut conservé (contre-épreuve)",
         identical(attr(tr(source = "arr\u00eat\u00e9"), "source"), "arr\u00eat\u00e9"))
verifier("table_reference : source bytes et nom bytes -> le nom est refusé d'abord",
         identical(refus(tr(nom = OCTETS, source = OCTETS))$motif, "table_nom_manquant"))
verifier("table_reference : source bytes et statut inconnu -> statut refusé d'abord (ordre nom, statut, source)",
         identical(refus(tr(source = OCTETS, statut = "zzz"))$motif, "table_statut_inconnu"))
x <- refus(tr(source = structure("s", class = OCTETS)))
verifier("table_reference : source de classe bytes (attribut) -> refus table_source_manquante existant, sans erreur R",
         identical(x$motif, "table_source_manquante") && isTRUE(contient(x, "sans attribut")))
# statut et forme_origine bytes : valeurs d'un ensemble fermé, refusées par %in%
# sous leur motif existant, sans erreur R et sans citer la valeur (mesuré).
x <- refus(tr(statut = OCTETS))
verifier("table_reference : statut au codage bytes -> refus table_statut_inconnu, sans erreur R, valeur non citée",
         identical(x$motif, "table_statut_inconnu") && ligne_utf8(x) &&
           !grepl("<chaîne d'encodage bytes>", conditionMessage(x), fixed = TRUE))
x <- refus(tr(forme_origine = OCTETS))
verifier("table_reference : forme_origine au codage bytes -> refus table_forme_inconnue, sans erreur R, valeur non citée",
         identical(x$motif, "table_forme_inconnue") && ligne_utf8(x) &&
           !grepl("<chaîne d'encodage bytes>", conditionMessage(x), fixed = TRUE))
# Table entière de classe d'encodage bytes (#158, réserve de l'audit de #150) :
# classe_bytes() avant is.data.frame(), dont inherits() levait l'erreur R
# « translating strings with "bytes" encoding is not allowed » (contre-épreuve :
# ces tests échouent sur le code antérieur) ; la classe est citée sous le repère.
refus_ou_erreur <- function(expr) tryCatch({ force(expr); NULL }, error = function(e) e)
for (k in list(list("c(<bytes>, data.frame)", c(OCTETS, "data.frame")),
               list("c(data.frame, <bytes>)", c("data.frame", OCTETS)),
               list("c(<bytes>, table_reference, data.frame)", c(OCTETS, "table_reference", "data.frame")))) {
  x <- refus_ou_erreur(tr(x = structure(TR, class = k[[2]])))
  verifier(sprintf("table_reference : x de classe %s -> refus table_mal_formee, classe citée sous le repère, sans erreur R", k[[1]]),
           if (is.null(x)) "aucun refus" else if (!inherits(x, "refus_tablexp")) conditionMessage(x)
           else identical(x$motif, "table_mal_formee") && identical(x$module, "donnees") && ligne_utf8(x) &&
             identical(x$details$classe, k[[2]]) &&
             isTRUE(contient(x, "Table « essai » : la table porte une classe d'encodage « bytes » (classe ",
                             "<chaîne d'encodage bytes>", "sans deviner", "ne porte aucune chaîne d'encodage bytes")))
}
verifier("table_reference : x de classe c(\"autre\", \"data.frame\") (sans encodage bytes) : accepté (contre-épreuve)",
         inherits(tr(x = structure(TR, class = c("autre", "data.frame"))), "table_reference"))
verifier("table_reference : x non data.frame sans classe bytes -> message « un data.frame est attendu » inchangé",
         isTRUE(contient(refus(tr(x = 1)), "un data.frame est attendu")))
# Nom ou valeur d'encodage bytes à toute profondeur de `parametres` (#256, règle
# de #128) : refus table_parametres_manquants dès la construction, jugé après le
# nom, le statut, la source et le contrôle des paramètres (manquants, inattendus),
# message d'une ligne marqué UTF-8, sans erreur R, aucune valeur citée ; avant
# #256, l'objet était construit et refusé à l'écriture de la fiche
# (chaine_codage_bytes) ; contre-épreuves : mêmes paramètres sans encodage bytes.
nom_octets <- function(v) structure(list(v), names = OCTETS)
profond <- local({ p <- OCTETS; for (i in seq_len(3000L)) p <- list(p); p })
CAS_PARAM_BYTES <- list(
  list("nom, profondeur 1", nom_octets(1)),
  list("valeur, profondeur 1", list(p = OCTETS)),
  list("valeur parmi d'autres éléments de profondeur 1", list(A = 2e-4, p = c("x", OCTETS, "y"))),
  list("nom, profondeur 2", list(a = nom_octets(1))),
  list("valeur, profondeur 2", list(a = list(b = OCTETS))),
  list("nom, profondeur 3, sous des listes sans nom", list(list(list(nom_octets(1))))),
  list("valeur, profondeur 3, vecteur de chaînes", list(a = list(b = list(c = c("x", OCTETS))))),
  list("nom de vecteur atomique nommé, profondeur 2", list(a = list(b = structure(1, names = OCTETS)))),
  list("valeur, profondeur 3000 (liste très profonde)", profond))
for (k in CAS_PARAM_BYTES) {
  x <- refus_ou_erreur(tr(parametres = k[[2]]))
  verifier(sprintf("table_reference : paramètres, %s, d'encodage bytes -> refus table_parametres_manquants, message propre, sans valeur citée", k[[1]]),
           if (is.null(x)) "aucun refus" else if (!inherits(x, "refus_tablexp")) conditionMessage(x)
           else identical(x$motif, "table_parametres_manquants") && identical(x$module, "donnees") && ligne_utf8(x) &&
             isTRUE(contient(x, "Table synthétique « essai » : ses paramètres portent un nom ou une valeur d'encodage « bytes »",
                             "à toute profondeur", "sans deviner", "sans encodage bytes")) &&
             !grepl("<chaîne d'encodage bytes>", conditionMessage(x), fixed = TRUE))
}
verifier("table_reference : paramètres bytes et nom bytes -> le nom est refusé d'abord",
         identical(refus(tr(nom = OCTETS, parametres = list(p = OCTETS)))$motif, "table_nom_manquant"))
verifier("table_reference : paramètres bytes et source bytes -> la source est refusée d'abord",
         identical(refus(tr(source = OCTETS, parametres = list(p = OCTETS)))$motif, "table_source_manquante"))
verifier("table_reference : paramètres bytes et statut importee -> table_parametres_inattendus d'abord",
         identical(refus(tr(statut = "importee", parametres = list(p = OCTETS)))$motif, "table_parametres_inattendus"))
verifier("table_reference : paramètres bytes et forme_origine inconnue -> les paramètres sont refusés d'abord",
         identical(refus(tr(forme_origine = "zz", parametres = list(p = OCTETS)))$motif, "table_parametres_manquants"))
# Contre-épreuves : chaînes sans encodage bytes (ASCII, UTF-8 non ASCII, latin-1
# déclaré), parmi des paramètres de la forme admise (#397 : liste nue de vecteurs
# atomiques nus, sans imbrication) ; l'objet porte les paramètres reçus, tels quels.
PARAM_LATIN1 <- "d\xe9c"; Encoding(PARAM_LATIN1) <- "latin1"
PARAM_VALIDES <- c(list(A = 2e-4, ages = c(0L, 120L), loi = "Gompertz-Makeham", unite = c(un = "an")),
                   stats::setNames(list(c("\u00e9t\u00e9", PARAM_LATIN1)), "d\u00e9c\u00e8s"))
verifier("table_reference : paramètres sans encodage bytes (ASCII, UTF-8, latin-1 ; vecteurs atomiques nus) admis, parametres identiques à l'entrée (contre-épreuve)", {
  y <- tryCatch(tr(parametres = PARAM_VALIDES), error = function(e) e)
  if (inherits(y, "error")) conditionMessage(y) else inherits(y, "table_reference") && identical(attr(y, "parametres"), PARAM_VALIDES)
})
verifier("table_reference : paramètres : NA de chaque type, NaN, Inf, -Inf, -0, vecteur nommé, vecteurs de longueur 0 -> admis (#397, valeurs licites)",
         inherits(tr(parametres = list(a = 1, b = NA, c = NA_integer_, d = NA_real_, e = NA_character_, f = NaN, g = Inf, h = -Inf,
                                       i = -0, j = c(u = "x", v = "y"), k = integer(0), l = character(0))), "table_reference"))
verifier("table_reference : paramètres : data.frame à nom de colonne bytes -> refus table_parametres_manquants sans erreur R",
         identical(refus(tr(parametres = list(d = structure(data.frame(a = 1), names = OCTETS))))$motif, "table_parametres_manquants"))
# Classe d'encodage bytes de `parametres` lui-même (#392 ; décision P1 sur l'avis
# d'actuary, étape (0') de B41) : refus table_parametres_manquants dès la
# construction, texte et details écrits à la main. Avant #392 (mesuré à 24bbd41) :
# erreur R « translating strings with "bytes" encoding is not allowed » (appel
# length(parametres), avec dispatch). Une classe ASCII n'est pas marquée « bytes »
# (Encoding() rend "unknown") : les cas emploient une classe non ASCII. Le refus
# vient avant parametres_bytes() (#256) et après table_parametres_inattendus.
local({
  cl_b <- "cl\xe9"; Encoding(cl_b) <- "bytes"
  cl_deux <- c("autre", cl_b)
  appel <- function(p, ...) {
    n <- 0L
    r <- withCallingHandlers(tryCatch(tr(parametres = p, ...), refus_tablexp = function(c) c, error = function(c) c),
                             warning = function(w) { n <<- n + 1L; invokeRestart("muffleWarning") })
    list(r = r, n = n)
  }
  msg <- function(cl) paste0("Table synthétique « essai » : ses paramètres portent une classe d'encodage « bytes » (classe ", cl,
                             "), non convertible en UTF-8 sans deviner : ils ne sont pas lus. Passer des paramètres ",
                             "(liste non vide) dont la classe ne porte aucune chaîne d'encodage bytes.")
  verifier("#392 une classe non ASCII est marquée bytes, une classe ASCII ne l'est pas (hypothèse du test)",
           identical(Encoding(cl_b), "bytes") && !identical(Encoding(local({ a <- "cl"; Encoding(a) <- "bytes"; a })), "bytes"))
  cas <- list(
    list("liste de classe bytes", structure(list(A = 2e-4), class = cl_b), msg("<chaîne d'encodage bytes>"), cl_b),
    list("liste de classe c(\"autre\", <bytes>)", structure(list(A = 2e-4), class = cl_deux), msg("autre/<chaîne d'encodage bytes>"), cl_deux))
  for (k in cas)
    verifier(sprintf("#392 refus (valeur écrite à la main) : paramètres, %s -> donnees/table_parametres_manquants, message et details exacts, une ligne UTF-8, aucune erreur R, 0 avertissement R", k[[1L]]), {
      a <- appel(k[[2L]])
      x <- a$r
      if (!inherits(x, "refus_tablexp")) { if (inherits(x, "error")) paste("erreur R :", conditionMessage(x)) else "aucun refus levé" }
      else if (!identical(x$module, "donnees") || !identical(x$motif, "table_parametres_manquants")) sprintf("%s / %s", x$module, x$motif)
      else if (!identical(conditionMessage(x), k[[3L]])) paste("message :", conditionMessage(x))
      else if (!ligne_utf8(x)) "message sur plusieurs lignes ou non marqué UTF-8"
      else if (!identical(x$details, list(classe = k[[4L]]))) paste("details :", paste(deparse(x$details), collapse = " "))
      else if (a$n != 0L) sprintf("%d avertissement(s) R", a$n)
      else TRUE
    })
  # Une classe ASCII sur `parametres` n'est plus admise depuis #397 (G1 : aucun
  # attribut autre que les noms) : le témoin ne garde que la liste nue ; le refus
  # de la classe ordinaire est éprouvé par le bloc « #397 » plus bas.
  verifier("#392 témoin : paramètres list(A = 1) admis, aucun refus ni avertissement R, parametres identiques à l'entrée", {
    a <- appel(list(A = 1))
    inherits(a$r, "table_reference") && identical(attr(a$r, "parametres"), list(A = 1)) && a$n == 0L
  })
  verifier("#392 liste vide de classe bytes : refus « liste non vide requis » du premier contrôle (longueur 0 lue sans dispatch), sans erreur R", {
    a <- appel(structure(list(), class = cl_b))
    x <- a$r
    inherits(x, "refus_tablexp") && identical(x$motif, "table_parametres_manquants") &&
      identical(conditionMessage(x), "Table synthétique « essai » : ses paramètres (liste non vide) sont requis.") && a$n == 0L
  })
  verifier("#392 parametres non liste de classe bytes : refus « liste non vide requis » inchangé, sans erreur R (is.list() court-circuite)", {
    a <- appel(structure(1, class = cl_b))
    x <- a$r
    inherits(x, "refus_tablexp") && identical(x$motif, "table_parametres_manquants") &&
      identical(conditionMessage(x), "Table synthétique « essai » : ses paramètres (liste non vide) sont requis.") && a$n == 0L
  })
  # Classe bytes imbriquée : refusée depuis #397 (avant, admise, à l'écrivain de la
  # fiche d'en décider, étape (d)) ; le refus ne cite pas la classe.
  verifier("#392 classe bytes imbriquée : refusée par la forme des paramètres (#397), motif table_parametres_manquants, classe non citée, sans erreur R ni avertissement", {
    a <- appel(list(A = structure(list(1), class = cl_b)))
    x <- a$r
    inherits(x, "refus_tablexp") && identical(x$motif, "table_parametres_manquants") && ligne_utf8(x) &&
      identical(x$details, list(chemin = "parametres/[1]", position = 1L)) &&
      !grepl("<chaîne d'encodage bytes>", conditionMessage(x), fixed = TRUE) && a$n == 0L
  })
  verifier("#392 paramètres de classe bytes et statut importee -> table_parametres_inattendus d'abord ; et forme_origine inconnue -> paramètres refusés d'abord",
           identical(appel(structure(list(A = 1), class = cl_b), statut = "importee")$r$motif, "table_parametres_inattendus") &&
             identical(appel(structure(list(A = 1), class = cl_b), forme_origine = "zz")$r$details, list(classe = cl_b)))
  # length() surchargé par une méthode de classe : la longueur est lue sans dispatch
  # (longueur_lue()). Avant #392, la méthode (qui rend 0) faisait refuser une liste
  # non vide comme vide ; elle n'est plus appelée. Depuis #397, la classe elle-même
  # est refusée (G1), sous le refus de la forme et non sous « liste non vide requis ».
  verifier("#392 parametres dont length() est surchargé (méthode de classe rendant 0) : longueur lue sans dispatch, refus de la classe (#397), pas « liste non vide requis »", {
    classe <- "classe_longueur_surchargee_392"
    assign(paste0("length.", classe), function(x) 0L, envir = globalenv())
    p <- structure(list(A = 1), class = classe)
    a <- tryCatch(c(appel(p), list(dispatch = length(p))), finally = rm(list = paste0("length.", classe), envir = globalenv()))
    x <- a$r
    identical(a$dispatch, 0L) && inherits(x, "refus_tablexp") && identical(x$motif, "table_parametres_manquants") &&
      identical(x$details, list(chemin = "parametres", position = NA_integer_)) &&
      !grepl("(liste non vide) sont requis", conditionMessage(x), fixed = TRUE) && a$n == 0L
  })
})
# Forme des paramètres d'une table synthétique (#397 ; point P1-d, délégué par le
# mainteneur à actuary, qui a retenu la grammaire « plate », G1 à G3, avis du
# 30/11/2026, étape (0') de B44) : refus
# table_parametres_manquants dès la construction, après #392 et #256, message qui
# cite le chemin par position (« parametres/[i] », nom entre parenthèses s'il
# existe) et jamais la classe ; textes et details écrits à la main. Avant #397
# (mesuré à 4e33004), tous les cas ci-dessous étaient admis par table_reference()
# et par le simulateur, et refusés (ou, pour la liste vide imbriquée, la date, le
# data.frame et le NULL, admis) à l'étape (d) de controler_forme_tables().
local({
  cl_b <- "cl\xe9"; Encoding(cl_b) <- "bytes"
  appel <- function(p, ...) {
    n <- 0L
    r <- withCallingHandlers(tryCatch(tr(parametres = p, ...), refus_tablexp = function(c) c, error = function(c) c),
                             warning = function(w) { n <<- n + 1L; invokeRestart("muffleWarning") })
    list(r = r, n = n)
  }
  GRAMMAIRE <- paste("Les paramètres d'une table synthétique sont une liste nommée (noms non vides, uniques) de vecteurs atomiques",
                     "nus : logical, integer, double ou character, sans autre attribut que leurs noms, de longueur non nulle",
                     "s'ils sont nommés. Une liste imbriquée, un élément NULL, une classe (facteur, date…) ou un autre attribut",
                     "n'y sont pas admis : passer chaque paramètre sous cette forme (une date en chaîne AAAA-MM-JJ, un groupe de",
                     "valeurs en vecteur nommé).")
  msg <- function(debut) paste0("Table synthétique « essai » : ", debut, ". ", GRAMMAIRE)
  elt <- function(i, nom, quoi) paste0("le paramètre « parametres/[", i, "] » (nom « ", nom, " ») ", quoi)
  ATTR <- "porte un attribut autre que ses noms ou la marque S4"
  PARAMS_ATTR <- "les paramètres portent un attribut autre que leurs noms ou la marque S4 (liste nue attendue)"
  SANS_NOM <- function(i) paste0("les paramètres ne sont pas tous nommés : nom absent, vide ou NA en position ", i, " (« parametres/[", i, "] »)")
  profond <- local({ p <- list(1); for (i in seq_len(200L)) p <- list(a = p); p })
  # Un élément « X » en position 2, après un paramètre valide.
  deux <- function(v) { p <- list(A = 2e-4); p["X"] <- list(v); p }
  cas <- list(
    # Cas admis à tort avant #397 (M4 de l'avis de forme (0') ; table_reference() et simulateur).
    list("facteur", deux(factor("a")), elt(2, "X", ATTR), "parametres/[2]", 2L),
    list("classe bytes imbriquée", deux(structure(list(1), class = cl_b)), elt(2, "X", ATTR), "parametres/[2]", 2L),
    list("classe ordinaire imbriquée", deux(structure(1, class = "k397")), elt(2, "X", ATTR), "parametres/[2]", 2L),
    list("dim", deux(matrix(1, 1L, 1L)), elt(2, "X", ATTR), "parametres/[2]", 2L),
    list("attribut libre", deux(structure(1, foo = "x")), elt(2, "X", ATTR), "parametres/[2]", 2L),
    list("fonction", deux(identity), elt(2, "X", "est de type « closure »"), "parametres/[2]", 2L),
    list("environnement", deux(emptyenv()), elt(2, "X", "est de type « environment »"), "parametres/[2]", 2L),
    list("symbole", deux(quote(a)), elt(2, "X", "est de type « symbol »"), "parametres/[2]", 2L),
    list("complexe", deux(1i), elt(2, "X", "est de type « complex »"), "parametres/[2]", 2L),
    list("raw", deux(as.raw(1L)), elt(2, "X", "est de type « raw »"), "parametres/[2]", 2L),
    list("liste imbriquée de profondeur 200", deux(profond), elt(2, "X", "est une liste (liste imbriquée)"), "parametres/[2]", 2L),
    list("classe ordinaire de parametres", structure(list(A = 1), class = "k397"), PARAMS_ATTR, "parametres", NA_integer_),
    # Pairlist (admise par table_reference() à 4e33004 puis refusée à l'étape (d) : relecture différente)
    # et marque S4 sans attribut (admise aux deux endroits ; isS4() la lit, attributes() ne la rend pas).
    list("pairlist (parametres)", as.pairlist(list(A = 1)), "les paramètres sont de type « pairlist » (liste nue attendue)",
         "parametres", NA_integer_),
    list("marque S4 sur parametres", asS4(list(A = 1)), PARAMS_ATTR, "parametres", NA_integer_),
    list("marque S4 sur un élément", list(A = asS4(1)), elt(1, "A", ATTR), "parametres/[1]", 1L),
    list("pairlist imbriquée", deux(as.pairlist(list(1))), elt(2, "X", "est une liste (liste imbriquée)"), "parametres/[2]", 2L),
    # Admis aussi avant #397, refusés à l'étape (d) ou admis par elle.
    list("Date", deux(structure(19000, class = "Date")), elt(2, "X", ATTR), "parametres/[2]", 2L),
    list("data.frame imbriqué", deux(data.frame(u = 1)), elt(2, "X", ATTR), "parametres/[2]", 2L),
    list("liste nue imbriquée", deux(list(1)), elt(2, "X", "est une liste (liste imbriquée)"), "parametres/[2]", 2L),
    list("liste vide imbriquée", deux(list()), elt(2, "X", "est une liste (liste imbriquée)"), "parametres/[2]", 2L),
    list("élément NULL", deux(NULL), elt(2, "X", "vaut NULL"), "parametres/[2]", 2L),
    list("vecteur nommé de longueur 0", deux(c(u = 1)[0]), elt(2, "X", "est un vecteur nommé de longueur 0"), "parametres/[2]", 2L),
    # Niveau de `parametres`.
    list("data.frame", data.frame(A = 1), PARAMS_ATTR, "parametres", NA_integer_),
    list("attribut libre de parametres", structure(list(A = 1), foo = 1), PARAMS_ATTR, "parametres", NA_integer_),
    list("liste sans noms", list(1, 2),
         "les paramètres ne sont pas tous nommés : nom absent, vide ou NA en position 1 (« parametres/[1] »)", "parametres/[1]", 1L),
    list("nom vide en position 2", structure(list(1, 2), names = c("A", "")),
         "les paramètres ne sont pas tous nommés : nom absent, vide ou NA en position 2 (« parametres/[2] »)", "parametres/[2]", 2L),
    list("nom NA en position 2", structure(list(1, 2), names = c("A", NA)),
         "les paramètres ne sont pas tous nommés : nom absent, vide ou NA en position 2 (« parametres/[2] »)", "parametres/[2]", 2L),
    list("nom en double", list(A = 1, B = 2, A = 3),
         "les paramètres portent deux fois le nom « A » (« parametres/[1] » et « parametres/[3] »)", "parametres/[3]", 3L),
    # Ordre des constats (G1, G2, G3) : type de parametres avant attribut ; noms avant éléments (un
    # élément refusé est toujours nommé, d'un nom unique) ; premier élément fautif ; attribut avant
    # liste, avant vecteur nommé vide ; nom citable avec « / ».
    list("deux éléments fautifs : le premier", list(A = 1, X = factor("a"), Y = NULL), elt(2, "X", ATTR), "parametres/[2]", 2L),
    list("élément NULL sans nom : nom absent d'abord", list(NULL), SANS_NOM(1L), "parametres/[1]", 1L),
    list("élément NULL à nom vide : nom absent d'abord", structure(list(NULL), names = ""), SANS_NOM(1L), "parametres/[1]", 1L),
    list("nom absent en position 2 avant l'élément fautif en position 1", structure(list(NULL, 1), names = c("a", "")),
         SANS_NOM(2L), "parametres/[2]", 2L),
    list("nom en double avant l'élément fautif", list(a = 1, a = NULL),
         "les paramètres portent deux fois le nom « a » (« parametres/[1] » et « parametres/[2] »)", "parametres/[2]", 2L),
    list("nom en double avant l'élément fautif (fonction)", list(a = 1, a = identity),
         "les paramètres portent deux fois le nom « a » (« parametres/[1] » et « parametres/[2] »)", "parametres/[2]", 2L),
    list("élément fautif nommé, noms valides : G3", list(a = 1, b = identity), elt(2, "b", "est de type « closure »"), "parametres/[2]", 2L),
    list("liste classée vide : attribut avant liste", deux(structure(list(), class = "k397")), elt(2, "X", ATTR), "parametres/[2]", 2L),
    list("vecteur nommé vide classé : attribut avant longueur 0", deux(structure(c(u = 1)[0], class = "k397")), elt(2, "X", ATTR),
         "parametres/[2]", 2L),
    list("nom contenant « / »", structure(list(NULL), names = "a/b"), elt(1, "a/b", "vaut NULL"), "parametres/[1]", 1L),
    list("pairlist avant attribut : type d'abord", structure(as.pairlist(list(A = 1)), class = "k397"),
         "les paramètres sont de type « pairlist » (liste nue attendue)", "parametres", NA_integer_))
  for (k in cas)
    verifier(sprintf("#397 refus (texte et details écrits à la main) : paramètres, %s -> donnees/table_parametres_manquants, message exact, une ligne UTF-8, aucune erreur R, 0 avertissement R", k[[1L]]), {
      a <- appel(k[[2L]])
      x <- a$r
      if (!inherits(x, "refus_tablexp")) { if (inherits(x, "error")) paste("erreur R :", conditionMessage(x)) else "aucun refus levé" }
      else if (!identical(x$module, "donnees") || !identical(x$motif, "table_parametres_manquants")) sprintf("%s / %s", x$module, x$motif)
      else if (!identical(conditionMessage(x), msg(k[[3L]]))) paste("message :", conditionMessage(x))
      else if (!ligne_utf8(x)) "message sur plusieurs lignes ou non marqué UTF-8"
      else if (!identical(x$details, list(chemin = k[[4L]], position = k[[5L]]))) paste("details :", paste(deparse(x$details), collapse = " "))
      else if (grepl("k397", conditionMessage(x), fixed = TRUE) || grepl("<chaîne d'encodage bytes>", conditionMessage(x), fixed = TRUE)) "classe citée"
      else if (a$n != 0L) sprintf("%d avertissement(s) R", a$n)
      else TRUE
    })
  # Nom non ASCII (UTF-8 marqué) cité sous le repère de citer() ; posé par setNames() (#258).
  nom_u <- "d\xc3\xa9c"; Encoding(nom_u) <- "UTF-8"
  verifier("#397 refus : nom de paramètre non ASCII (UTF-8) cité en clair, élément NULL", {
    x <- appel(stats::setNames(list(NULL), nom_u))$r
    inherits(x, "refus_tablexp") && identical(x$motif, "table_parametres_manquants") &&
      grepl(paste0("(nom « ", nom_u, " »)"), conditionMessage(x), fixed = TRUE) && ligne_utf8(x)
  })
  # Même nom écrit en UTF-8 et en latin-1 : deux fois le même nom (G2), cité une fois.
  nom_l1 <- "d\xe9c"; Encoding(nom_l1) <- "latin1"
  verifier("#397 refus : le même nom de paramètre en UTF-8 et en latin-1 est un nom en double (positions 1 et 2)", {
    x <- appel(stats::setNames(list(1, 2), c(nom_u, nom_l1)))$r
    inherits(x, "refus_tablexp") && identical(x$motif, "table_parametres_manquants") &&
      identical(x$details, list(chemin = "parametres/[2]", position = 2L)) &&
      grepl(paste0("portent deux fois le nom « ", nom_u, " » (« parametres/[1] » et « parametres/[2] »)"), conditionMessage(x), fixed = TRUE)
  })
  # Priorités : les refus de #392 et #256 (messages inchangés), du nom, de la source, du statut et des
  # paramètres manquants précèdent la forme ; la forme précède le contrôle de forme_origine.
  fautif <- list(A = 1, X = factor("a"))
  verifier("#397 priorité : classe bytes de parametres (#392) et élément facteur -> message de #392 inchangé",
           isTRUE(contient(appel(structure(fautif, class = cl_b))$r, "ses paramètres portent une classe d'encodage « bytes »")))
  verifier("#397 priorité : valeur bytes (#256) et élément facteur -> message de #256 inchangé",
           isTRUE(contient(appel(c(list(p = OCTETS), fautif))$r, "ses paramètres portent un nom ou une valeur d'encodage « bytes »")))
  verifier("#397 priorité : nom bytes, source bytes, statut importee, statut inconnu -> refusés d'abord, paramètres fautifs",
           identical(appel(fautif, nom = OCTETS)$r$motif, "table_nom_manquant") &&
             identical(appel(fautif, source = OCTETS)$r$motif, "table_source_manquante") &&
             identical(appel(fautif, statut = "importee")$r$motif, "table_parametres_inattendus") &&
             identical(appel(fautif, statut = "zzz")$r$motif, "table_statut_inconnu"))
  verifier("#397 priorité : paramètres vides ou non liste -> « liste non vide requis » inchangé, avant la forme",
           identical(conditionMessage(appel(list())$r), "Table synthétique « essai » : ses paramètres (liste non vide) sont requis.") &&
             identical(conditionMessage(appel(1)$r), "Table synthétique « essai » : ses paramètres (liste non vide) sont requis."))
  verifier("#397 priorité : forme_origine inconnue et paramètres fautifs -> paramètres refusés d'abord",
           identical(appel(fautif, forme_origine = "zz")$r$details, list(chemin = "parametres/[2]", position = 2L)))
  verifier("#397 statut importee ou embarquee : aucune forme de paramètres lue (parametres NULL admis, comme avant)",
           inherits(appel(NULL, statut = "importee")$r, "table_reference") &&
             inherits(appel(NULL, statut = "embarquee")$r, "table_reference"))
  # Valeurs licites : admises sans refus ni avertissement, parametres identiques à l'entrée.
  licites <- list(
    list("NA de chaque type", list(a = NA, b = NA_integer_, c = NA_real_, d = NA_character_)),
    list("NaN, Inf, -Inf", list(a = NaN, b = Inf, c = -Inf)),
    list("-0", list(a = -0)),
    list("vecteur nommé", list(a = c(H = 1.1, F = 0.9))),
    list("vecteur nommé à noms NA et vides", list(a = structure(c(1, 2), names = c("u", NA)), b = structure(c(1, 2), names = c("u", "")))),
    list("vecteurs non nommés de longueur 0", list(a = integer(0), b = character(0), c = logical(0), d = double(0))),
    list("les quatre types", list(a = TRUE, b = 1L, c = 2.5, d = "x")),
    list("nom contenant « / » et espace", stats::setNames(list(1, 2), c("a/b", "c d"))))
  for (k in licites)
    verifier(sprintf("#397 valeur licite : paramètres, %s -> admis, aucun avertissement R, parametres identiques à l'entrée", k[[1L]]), {
      a <- appel(k[[2L]])
      inherits(a$r, "table_reference") && identical(attr(a$r, "parametres"), k[[2L]]) && a$n == 0L
    })
  verifier("#397 valeur licite : -0 conservé tel quel dans l'objet (1 / -0 vaut -Inf)",
           identical(1 / attr(appel(list(a = -0))$r, "parametres")$a, -Inf))
  # Constructeurs de lois du package : paramètres de la forme admise, toujours construits.
  verifier("#397 les trois lois du package (Gompertz-Makeham, logistique, constante) sont toujours construites, avec des paramètres admis",
           all(vapply(list(tablexp:::table_gompertz_makeham(2e-4, 3e-5, 1.1, 0:120), tablexp:::table_logistique(1e-4, 1e-5, 0.1, 0:120),
                           tablexp:::table_constante(0.01, 0:120, "constante")),
                      function(t) inherits(t, "table_reference") && is.list(attr(t, "parametres")) &&
                        length(attr(t, "parametres")) > 0L && !is.null(attr(attr(t, "parametres"), "names", exact = TRUE)), NA)))
})
# Sous LC_ALL=C (sous-processus, bibliothèque des batteries) : un nom qui n'est pas bytes
# est cité exactement comme le ferait sprintf() sur le nom reçu (oracle : la formule
# d'avant #111, octet pour octet, sans traduction ajoutée par le masquage (un nom latin1
# reste « déc » en UTF-8 valide, jamais « d<e9>c ») ; le nom bytes est remplacé par le repère.
script_nom <- tempfile(fileext = ".R")
writeLines(c(sprintf("library(tablexp, lib.loc = %s)", deparse(.harnais$bibliotheque)),
  "T0 <- data.frame(age = 0:1, sexe = 'ensemble', qx = c(.1, .2))",
  "tr <- function(nom, source = 's', x = T0, statut = 'zzz') tryCatch(table_reference(x, nom, statut, source),",
  "                             refus_tablexp = function(c) conditionMessage(c))",
  "L1 <- 'd\\xe9c'; Encoding(L1) <- 'latin1'; B <- 'd\\xe9c'; Encoding(B) <- 'bytes'",
  "gabarit <- paste0('Table \\u00ab %s \\u00bb : statut (cha\\u00eene sans attribut) \\u00e0 prendre dans ',",
  "  '\\u00ab synthetique \\u00bb, \\u00ab embarquee \\u00bb, \\u00ab importee \\u00bb.')",
  "cas <- list(ascii = list('essai', 'essai'), latin1 = list(L1, L1), utf8 = list('d\\u00e9c\\u00e8s', 'd\\u00e9c\\u00e8s'))",
  "cat('LOCALE', Sys.getlocale('LC_CTYPE'), '\\n')",
  "for (k in names(cas)) {",
  "  m <- tr(cas[[k]][[1]]); e <- sprintf(gabarit, cas[[k]][[2]])",
  "  cat('CAS', k, identical(charToRaw(m), charToRaw(e)), if (!identical(charToRaw(m), charToRaw(e))) paste(charToRaw(m), collapse = ''), '\\n')",
  "}",
  "# Chaines bytes (#158) : nom, source, classe de x ; messages attendus octet pour octet.",
  "gab_bytes <- list(",
  "  nom = paste0('Le nom de la table de r\\u00e9f\\u00e9rence est une cha\\u00eene d\\'encodage \\u00ab bytes \\u00bb, non convertible en UTF-8 ',",
  "               'sans deviner : il n\\'est pas lu. Passer un nom (cha\\u00eene non vide, sans attribut) sans encodage bytes.'),",
  "  source = paste0('Table \\u00ab essai \\u00bb : la source est une cha\\u00eene d\\'encodage \\u00ab bytes \\u00bb, non convertible en UTF-8 sans deviner : ',",
  "                  'elle n\\'est pas lue. Passer une source (cha\\u00eene non vide, sans attribut) sans encodage bytes.'),",
  "  classe = paste0('Table \\u00ab essai \\u00bb : la table porte une classe d\\'encodage \\u00ab bytes \\u00bb (classe <cha\\u00eene d\\'encodage bytes>/data.frame), ',",
  "                  'non convertible en UTF-8 sans deviner : elle n\\'est pas lue. Passer un data.frame dont la classe ne porte aucune ',",
  "                  'cha\\u00eene d\\'encodage bytes.'))",
  "obt <- list(nom = tr(B), source = tr('essai', source = B, statut = 'importee'),",
  "            classe = tr('essai', x = structure(T0, class = c(B, 'data.frame')), statut = 'importee'))",
  "for (k in names(gab_bytes)) {",
  "  m <- obt[[k]]; e <- gab_bytes[[k]]",
  "  cat('CAS bytes_', k, ' ', identical(charToRaw(m), charToRaw(e)), if (!identical(charToRaw(m), charToRaw(e))) paste(charToRaw(m), collapse = ''), '\\n', sep = '')",
  "}"), script_nom)
r_nom <- executer_rscript(script_nom, env = "LC_ALL=C")
unlink(script_nom)
for (k in c("ascii", "latin1", "utf8"))
  verifier(sprintf("table_reference : nom %s sous LC_ALL=C, message égal octet pour octet à sprintf() sur le nom", k), {
    loc <- trimws(sub("^LOCALE ", "", grep("^LOCALE ", r_nom$sortie, value = TRUE)))
    l <- grep(paste0("^CAS ", k, " "), r_nom$sortie, value = TRUE)
    if (r_nom$statut == 0L && identical(loc, "C") && length(l) == 1L && grepl(" TRUE ", paste0(l, " "), fixed = TRUE)) TRUE
    else paste("statut", r_nom$statut, ":", paste(r_nom$sortie, collapse = " | "))
  })
for (k in c("nom", "source", "classe"))
  verifier(sprintf("table_reference : %s au codage bytes sous LC_ALL=C, refus de message égal octet pour octet au texte attendu, sans erreur R", k), {
    loc <- trimws(sub("^LOCALE ", "", grep("^LOCALE ", r_nom$sortie, value = TRUE)))
    l <- grep(paste0("^CAS bytes_", k, " "), r_nom$sortie, value = TRUE)
    if (r_nom$statut == 0L && identical(loc, "C") && length(l) == 1L && grepl(" TRUE", l, fixed = TRUE)) TRUE
    else paste("statut", r_nom$statut, ":", paste(r_nom$sortie, collapse = " | "))
  })
# Liste des colonnes et noms de longueurs différentes à l'entrée de
# table_reference() (#355, F355 ; spécification d'actuary, commentaire
# 7124469548 de #355) : sous une classe dont length() rend 1, `[.data.frame`
# rend une liste d'un élément munie des trois noms (age, sexe, qx), puis
# reclassée. Avant #355 : arrêt de R (segmentation fault, code de sortie 139,
# pile type_conforme(x$sexe, "categorie"), mesuré à d3b11ac) ; d'où un
# sous-processus Rscript par cas (bibliothèque des batteries, locale de la
# batterie), dont le résultat revient par saveRDS(). Un environnement classé
# « data.frame » recevait table_colonne_manquante (faux constat) : il reçoit
# le refus « un data.frame est attendu » (garde is.list(), précédent de
# controler_roles()). Messages attendus écrits à la main (texte de la
# spécification), en caractères UTF-8 bruts (« », é, à) dans le fichier ; la
# ligne marquée UTF-8 est contrôlée à chaque cas.
local({
  # Avertissements R comptés au second appel (comme au test de #344) : sous
  # LC_ALL=C, le premier usage des chaînes UTF-8 du package avertit « strings
  # not representable in native encoding will be translated to UTF-8 », appel
  # nominal compris (mesuré en sous-processus).
  script <- tempfile("t355_", fileext = ".R")
  on.exit(unlink(script))
  writeLines(c(
    "a <- commandArgs(TRUE)",
    sprintf("suppressPackageStartupMessages(library(tablexp, lib.loc = %s))", deparse(.harnais$bibliotheque)),
    "length.k355 <- function(x) 1L",
    "incoherente <- function(d, classe = 'data.frame') {",
    "  x <- structure(d, class = c('k355', 'data.frame'))[-2L, , drop = FALSE]; class(x) <- classe; x }",
    "env_df <- function() { e <- new.env(); class(e) <- 'data.frame'; e }",
    "TRI <- data.frame(age = 0:2, sexe = 'H', qx = c(.01, .02, .03))",
    "x <- switch(a[2L], liste = incoherente(TRI), sous_classe = incoherente(TRI, c('k355', 'data.frame')),",
    "            sans_qx = incoherente(setNames(TRI, c('age', 'sexe', 'foo'))), env = env_df())",
    "appel <- function() tryCatch({ table_reference(x, 't', 'importee', 's'); NULL }, refus_tablexp = function(e) e, error = function(e) e)",
    "r <- suppressWarnings(appel())",
    "n_avert <- 0L",
    "withCallingHandlers(appel(), warning = function(w) { n_avert <<- n_avert + 1L; invokeRestart('muffleWarning') })",
    "saveRDS(list(classe = class(r), module = r$module, motif = r$motif,",
    "             message = if (!is.null(r)) conditionMessage(r), details = r$details, avertissements = n_avert), a[1L])"),
    script)
  executer <- function(k) {
    sortie <- tempfile("t355_", fileext = ".rds")
    on.exit(unlink(sortie))
    p <- executer_rscript(script, c(shQuote(sortie), k))
    if (!file.exists(sortie)) return(sprintf("aucun résultat : code de sortie %d (%s)", p$statut,
                                             paste(utils::tail(p$sortie, 3L), collapse = " | ")))
    readRDS(sortie)
  }
  MSG <- function(classe) paste0(
    "Table « t » : la table est un data.frame mal formé, dont la liste des colonnes et les noms ",
    "de colonnes n'ont pas la même longueur (liste de 1 colonne(s) pour 3 nom(s) de colonne ; classe ", classe,
    "). Le moteur ne choisit pas entre ces décomptes, et ne les corrige pas : passer un data.frame dont la ",
    "liste des colonnes et les noms de colonnes ont la même longueur.")
  cas <- list(
    list("liste de 1 colonne pour 3 noms, classe data.frame", "liste", MSG("data.frame"),
         list(classe = "data.frame", nombre_colonnes = 1L, nombre_noms = 3L)),
    list("liste de 1 colonne pour 3 noms, classe k355/data.frame", "sous_classe", MSG("k355/data.frame"),
         list(classe = c("k355", "data.frame"), nombre_colonnes = 1L, nombre_noms = 3L)),
    list("liste de 1 colonne pour 3 noms dont aucun qx (cohérence jugée avant les colonnes)", "sans_qx",
         MSG("data.frame"), list(classe = "data.frame", nombre_colonnes = 1L, nombre_noms = 3L)),
    list("environnement classé data.frame (avant : table_colonne_manquante)", "env",
         "Table « t » : un data.frame est attendu.", list()))
  for (c1 in cas)
    verifier(sprintf("#355 table_reference : %s -> refus table_mal_formee du module donnees, message et details exacts, une ligne marquée UTF-8, 0 avertissement R, sous-processus", c1[[1L]]), {
      x <- executer(c1[[2L]])
      if (is.character(x)) x
      else if (!"refus_tablexp" %in% x$classe) sprintf("condition %s : %s", paste(x$classe, collapse = "/"),
                                                       paste(x$message, collapse = ""))
      else if (!identical(x$module, "donnees") || !identical(x$motif, "table_mal_formee")) sprintf("%s / %s", x$module, x$motif)
      else if (!identical(x$message, c1[[3L]])) paste("message :", x$message)
      else if (grepl("[\n\v\f]", x$message) || !validUTF8(x$message) || !identical(Encoding(x$message), "UTF-8"))
        "message sur plusieurs lignes ou non marqué UTF-8"
      else if (!identical(x$details, c1[[4L]])) paste("details :", paste(deparse(x$details), collapse = " "))
      else if (x$avertissements != 0L) sprintf("%d avertissement(s) R", x$avertissements)
      else TRUE
    })
})

# Nombre de lignes et longueur de chaque colonne à l'entrée de table_reference()
# (#368 ; spécification d'actuary, avis de l'étape (0') de B41) : le nombre de
# lignes lu sans dispatch (.row_names_info(x, 2L)) doit être celui de chaque
# colonne ; sinon refus table_mal_formee, avant toute lecture de colonne, donc
# avant table_colonne_manquante et table_vide. Avant #368 (mesuré à 992749c) :
# colonne plus courte ou plus longue, erreur R « argument lengths differ » ; table
# sans attribut row.names (ou row.names = integer(0)) à colonnes de trois
# valeurs, refus table_vide à tort ; noms de lignes illisibles
# (row.names = c(NA_integer_, NA_integer_)), erreur R « missing value where
# TRUE/FALSE needed ». Une table vraiment vide (colonnes de longueur 0) reste
# table_vide. Messages et details écrits à la main (texte de l'avis) ;
# lignes_colonne est un double (décompte lu par decomptes_colonnes()).
local({
  df_noms <- function(l, row.names) {
    x <- structure(l, class = "data.frame")
    if (!missing(row.names)) attr(x, "row.names") <- row.names
    x
  }
  cols <- list(age = 0:2, sexe = c("H", "H", "H"), qx = c(0.01, 0.02, 0.03))
  # Avertissements R comptés au second appel (comme au test de #355).
  appel <- function(x) {
    f <- function() tryCatch(table_reference(x, "t", "importee", "s"), refus_tablexp = function(c) c, error = function(c) c)
    r <- suppressWarnings(f())
    n <- 0L
    withCallingHandlers(f(), warning = function(w) { n <<- n + 1L; invokeRestart("muffleWarning") })
    list(r = r, n = n)
  }
  MSG <- function(constat) paste0(
    "Table « t » : la table est un data.frame mal formé, dont les noms de lignes et les colonnes ne donnent pas un ",
    "même nombre de lignes (", constat, " ; classe data.frame). Le moteur ne choisit pas entre ces décomptes, et ne ",
    "les corrige pas : passer un data.frame dont les noms de lignes et chaque colonne comptent le même nombre de lignes.")
  trois <- "noms de lignes : 0 ; colonne « age » : 3 ; colonne « sexe » : 3 ; colonne « qx » : 3"
  det3 <- list(classe = "data.frame", lignes = 0L, colonne = c("age", "sexe", "qx"), position = 1:3,
               lignes_colonne = c(3, 3, 3))
  cas <- list(
    list("colonne sexe de 1 valeur pour 3 lignes (avant : erreur R « argument lengths differ »)",
         df_noms(list(age = 0:2, sexe = "H", qx = cols$qx), c(NA_integer_, -3L)),
         MSG("noms de lignes : 3 ; colonne « sexe » : 1"),
         list(classe = "data.frame", lignes = 3L, colonne = "sexe", position = 2L, lignes_colonne = 1)),
    list("colonne sexe de 4 valeurs pour 3 lignes (avant : erreur R « argument lengths differ »)",
         df_noms(list(age = 0:2, sexe = rep("H", 4L), qx = cols$qx), c(NA_integer_, -3L)),
         MSG("noms de lignes : 3 ; colonne « sexe » : 4"),
         list(classe = "data.frame", lignes = 3L, colonne = "sexe", position = 2L, lignes_colonne = 4)),
    list("sans attribut row.names, colonnes de 3 valeurs (avant : table_vide à tort)", df_noms(cols),
         MSG(trois), det3),
    list("row.names = integer(0), colonnes de 3 valeurs (avant : table_vide à tort)", df_noms(cols, integer(0)),
         MSG(trois), det3),
    list("noms de lignes illisibles (avant : erreur R « missing value where TRUE/FALSE needed »)",
         df_noms(list(age = 0:1, sexe = c("H", "H"), qx = c(0.01, 0.02)), c(NA_integer_, NA_integer_)),
         MSG("noms de lignes : illisibles"),
         list(classe = "data.frame", lignes = NA_integer_, colonne = character(0), position = integer(0),
              lignes_colonne = numeric(0))),
    list("colonne qx absente, colonne sexe de 1 valeur (nombre de lignes jugé avant table_colonne_manquante)",
         df_noms(list(age = 0:2, sexe = "H"), c(NA_integer_, -3L)),
         MSG("noms de lignes : 3 ; colonne « sexe » : 1"),
         list(classe = "data.frame", lignes = 3L, colonne = "sexe", position = 2L, lignes_colonne = 1)))
  for (c1 in cas)
    verifier(sprintf("#368 table_reference : %s -> refus table_mal_formee du module donnees, message et details exacts, une ligne marquée UTF-8, aucune erreur R, 0 avertissement R", c1[[1L]]), {
      a <- appel(c1[[2L]])
      x <- a$r
      if (!inherits(x, "refus_tablexp")) {
        if (inherits(x, "error")) paste("erreur R :", conditionMessage(x)) else "aucun refus levé"
      }
      else if (!identical(x$module, "donnees") || !identical(x$motif, "table_mal_formee")) sprintf("%s / %s", x$module, x$motif)
      else if (!identical(conditionMessage(x), c1[[3L]])) paste("message :", conditionMessage(x))
      else if (grepl("[\n\v\f]", conditionMessage(x)) || !validUTF8(conditionMessage(x)) ||
               !identical(Encoding(conditionMessage(x)), "UTF-8")) "message sur plusieurs lignes ou non marqué UTF-8"
      else if (!identical(x$details, c1[[4L]])) paste("details :", paste(deparse(x$details), collapse = " "))
      else if (a$n != 0L) sprintf("%d avertissement(s) R", a$n)
      else TRUE
    })
  verifier("#368 table_reference, table vraiment vide (colonnes de longueur 0) : refus table_vide conservé, aucune erreur R",
           { a <- appel(data.frame(age = integer(0), sexe = character(0), qx = numeric(0)))
             inherits(a$r, "refus_tablexp") && identical(a$r$motif, "table_vide") && a$n == 0L })
  verifier("#368 table_reference, témoin : trois lignes bien formées (noms de lignes automatiques) admises, classe table_reference",
           inherits(appel(data.frame(cols))$r, "table_reference"))
  # Colonne liste classée dont la méthode length() ou dim() lève une erreur R
  # (revue finale de B41 ; #368 comptait les lignes d'une telle colonne par NROW(),
  # avec dispatch : erreur R nue, là où avant #368 (mesuré à 3ed3973) la colonne
  # inconnue ou mal typée était refusée). Une telle colonne n'est pas comptée : son
  # refus est celui d'avant, une colonne atomique discordante de la même table
  # reste refusée par #368. Méthodes S3 de session dans globalenv(), retirées
  # ensuite ; les data.frame sont formés avant leur pose (leur construction
  # appelle length()). Motifs écrits à la main (colonne l : inconnue ; colonnes
  # admises : mal typées, sauf lx, présente avec qx : formes incohérentes).
  k <- structure(list(1, 2, 3), class = "k368")
  k2 <- structure(list(1, 2), class = "k368")
  avec <- function(nom, v = k, l = cols) { l[[nom]] <- v; df_noms(l, c(NA_integer_, -3L)) }
  tables <- list(
    list("l", "table_colonne_inconnue", avec("l")),
    list("age", "table_colonne_mal_typee", avec("age")),
    list("sexe", "table_colonne_mal_typee", avec("sexe")),
    list("qx", "table_colonne_mal_typee", avec("qx")),
    list("lx", "table_forme_incoherente", avec("lx")),
    list("annee", "table_colonne_mal_typee", avec("annee")),
    list("generation", "table_colonne_mal_typee", avec("generation")),
    list("l de 2 valeurs pour 3 lignes", "table_colonne_inconnue", avec("l", k2)))
  mixte <- avec("l", k, list(age = 0:2, sexe = "H", qx = cols$qx))
  methodes <- list(length = list(length.k368 = function(x) stop("length.k368 : erreur de session")),
                   dim = list(dim.k368 = function(x) stop("dim.k368 : erreur de session")),
                   `length et dim` = list(length.k368 = function(x) stop("length.k368 : erreur de session"),
                                          dim.k368 = function(x) stop("dim.k368 : erreur de session")))
  for (m in names(methodes)) {
    for (n in names(methodes[[m]])) assign(n, methodes[[m]][[n]], envir = globalenv())
    ap <- lapply(tables, function(t) appel(t[[3L]]))
    ap_mixte <- appel(mixte)
    for (n in names(methodes[[m]])) rm(list = n, envir = globalenv())
    for (i in seq_along(tables))
      verifier(sprintf("#368 table_reference, colonne liste classée %s, méthode %s en erreur : refus %s (comme avant #368), aucune erreur R", tables[[i]][[1L]], m, tables[[i]][[2L]]), {
        x <- ap[[i]]$r
        if (!inherits(x, "refus_tablexp")) {
          if (inherits(x, "error")) paste("erreur R :", conditionMessage(x)) else "aucun refus levé"
        }
        else if (!identical(x$module, "donnees") || !identical(x$motif, tables[[i]][[2L]])) sprintf("%s / %s", x$module, x$motif)
        else if (ap[[i]]$n != 0L) sprintf("%d avertissement(s) R", ap[[i]]$n)
        else TRUE
      })
    verifier(sprintf("#368 table_reference, colonne liste classée l et colonne atomique sexe de 1 valeur pour 3 lignes, méthode %s en erreur : refus table_mal_formee qui cite sexe seule (acquis conservé), aucune erreur R", m), {
      x <- ap_mixte$r
      if (!inherits(x, "refus_tablexp")) {
        if (inherits(x, "error")) paste("erreur R :", conditionMessage(x)) else "aucun refus levé"
      }
      else if (!identical(x$motif, "table_mal_formee")) x$motif
      else if (!identical(x$details$colonne, "sexe") || !identical(x$details$position, 2L) ||
               !identical(x$details$lignes_colonne, 1)) paste("details :", paste(deparse(x$details), collapse = " "))
      else if (ap_mixte$n != 0L) sprintf("%d avertissement(s) R", ap_mixte$n)
      else TRUE
    })
  }
  verifier("#368 les méthodes length.k368 et dim.k368 de session sont retirées de globalenv()",
           !any(c("length.k368", "dim.k368") %in% ls(globalenv(), all.names = TRUE)))
})

# Nom de colonne en double à l'entrée de table_reference() (#281 ; spécification
# d'actuary, § 3.1) : refus table_colonne_double, après table_mal_formee (#355,
# #368) et avant table_colonne_manquante. Avant #281 : colonnes admises (age,
# sexe, annee, generation, qx, et lx sous la forme lx) lues à leur première
# occurrence, table admise ; les autres cas refusés sous un autre motif. Messages et details écrits à la main.
local({
  df <- function(l, n = 3L) structure(l, class = "data.frame", row.names = c(NA_integer_, -n))
  b <- list(age = 60:62, sexe = c("H", "H", "H"), qx = c(0.01, 0.02, 0.03))
  en_plus <- function(noms, l = b, v = l$age) df(c(l, stats::setNames(rep(list(v), length(noms)), noms)))
  refus_de <- function(x, ...) tryCatch(table_reference(x, "T", "importee", "s", ...), refus_tablexp = function(e) e,
                                        error = function(e) e)
  MSG <- function(cites) paste0(
    "Table « T » : colonne(s) en double ", cites, ". Le moteur ne choisit pas entre deux colonnes de même nom, ",
    "même égales : passer une table dont chaque nom de colonne est unique.")
  attendu <- function(x, cites, colonne, position, ...) {
    r <- refus_de(x, ...)
    if (!inherits(r, "refus_tablexp"))
      return(if (inherits(r, "error")) paste("erreur R :", conditionMessage(r)) else "aucun refus levé")
    if (!identical(r$module, "donnees") || !identical(r$motif, "table_colonne_double"))
      return(sprintf("%s / %s", r$module, r$motif))
    if (!identical(conditionMessage(r), MSG(cites))) return(paste("message :", conditionMessage(r)))
    if (grepl("[\n\v\f]", conditionMessage(r)) || !identical(Encoding(conditionMessage(r)), "UTF-8"))
      return("message sur plusieurs lignes ou non marqué UTF-8")
    if (!identical(r$details, list(colonne = colonne, position = position)))
      return(paste("details :", paste(deparse(r$details), collapse = " ")))
    TRUE
  }
  verifier("#281 table_reference : deux colonnes qx différentes, texte exact et details",
           attendu(en_plus("qx", v = c(0.5, 0.6, 0.7)), "« qx »", "qx", c(3L, 4L)))
  verifier("#281 table_reference : deux colonnes qx dans l'autre ordre, même refus (l'ordre ne décide plus)",
           attendu(df(c(b[c("age", "sexe")], list(qx = c(0.5, 0.6, 0.7)), b["qx"])), "« qx »", "qx", c(3L, 4L)))
  verifier("#281 table_reference : deux colonnes qx égales, refus", attendu(en_plus("qx", v = b$qx), "« qx »", "qx", c(3L, 4L)))
  verifier("#281 table_reference : sexe en double", attendu(en_plus("sexe", v = c("F", "F", "F")), "« sexe »", "sexe", c(2L, 4L)))
  verifier("#281 table_reference : age en double (avant : admise)", attendu(en_plus("age"), "« age »", "age", c(1L, 4L)))
  lx <- list(age = 0:2, sexe = c("H", "H", "H"), lx = c(3, 2, 1))
  verifier("#281 table_reference : lx en double sous la forme lx (avant : admise)",
           attendu(en_plus("lx", lx, c(9, 8, 1)), "« lx »", "lx", c(3L, 4L), forme_origine = "lx"))
  verifier("#281 table_reference : lx en double sous la forme qx (avant : table_forme_incoherente)",
           attendu(en_plus("lx", lx, c(9, 8, 1)), "« lx »", "lx", c(3L, 4L)))
  for (a in c("annee", "generation"))
    verifier(sprintf("#281 table_reference : %s en double", a),
             attendu(en_plus(c(a, a), v = rep(2000L, 3L)), sprintf("« %s »", a), a, c(4L, 5L)))
  verifier("#281 table_reference : trois colonnes qx et deux sexe, noms uniques dans l'ordre des répétitions, toutes les positions",
           attendu(en_plus(c("qx", "sexe", "qx")), "« qx », « sexe »", c("qx", "sexe"), c(2L, 3L, 4L, 5L, 6L)))
  verifier("#281 table_reference : qx en double sans sexe, jugé avant table_colonne_manquante",
           attendu(en_plus("qx", b[c("age", "qx")]), "« qx »", "qx", c(2L, 3L)))
  verifier("#281 table_reference : deux noms inconnus identiques (avant : table_colonne_inconnue)",
           attendu(en_plus(c("z", "z")), "« z »", "z", c(4L, 5L)))
  verifier("#281 table_reference : deux noms NA", attendu(en_plus(c(NA_character_, NA_character_)), "« NA »", NA_character_, c(4L, 5L)))
  verifier("#281 table_reference : deux noms vides", attendu(en_plus(c("", "")), "«  »", "", c(4L, 5L)))
  u <- "\u00e9"
  oct <- u
  Encoding(oct) <- "bytes"
  verifier("#281 table_reference : deux noms d'encodage bytes, cités sous le repère",
           attendu(en_plus(c(oct, oct)), "« <chaîne d'encodage bytes> »", oct, c(4L, 5L)))
  # Noms « bytes » mêlés à des noms répétés : sur l'ensemble, %in% lève
  # « translating strings with \"bytes\" encoding is not allowed », et duplicated()
  # ne voit plus égaux un nom latin-1 et le même nom en UTF-8.
  verifier("#281 table_reference : un nom bytes et un nom UTF-8 en double, aucune erreur R",
           attendu(en_plus(c(oct, u, u)), "« é »", u, c(5L, 6L)))
  l1 <- iconv(u, "UTF-8", "latin1")
  verifier("#281 table_reference : même nom en latin-1 et en UTF-8, en double, avec ou sans nom bytes",
           identical(Encoding(l1), "latin1") && isTRUE(attendu(en_plus(c(l1, u)), "« é »", u, c(4L, 5L))) &&
             isTRUE(attendu(en_plus(c(oct, l1, u)), "« é »", u, c(5L, 6L))))
  verifier("#281 table_reference : un nom NA et un nom « NA » ne sont pas en double (table_colonne_inconnue conservé)", {
    r <- refus_de(en_plus(c(NA_character_, "NA")))
    inherits(r, "refus_tablexp") && identical(r$motif, "table_colonne_inconnue")
  })
  verifier("#281 table_reference : un nom bytes et un nom UTF-8 de mêmes octets ne sont pas en double (table_colonne_inconnue conservé)", {
    r <- refus_de(en_plus(c(oct, u)))
    inherits(r, "refus_tablexp") && identical(r$motif, "table_colonne_inconnue")
  })
  verifier("#281 table_reference : QX et qx sont deux noms (table_colonne_inconnue conservé)", {
    r <- refus_de(en_plus("QX"))
    inherits(r, "refus_tablexp") && identical(r$motif, "table_colonne_inconnue") && identical(r$details$colonne, "QX")
  })
  verifier("#281 table_reference : colonne en double et de longueur discordante, table_mal_formee (#368) jugé avant", {
    r <- refus_de(en_plus("qx", v = 0.5))
    inherits(r, "refus_tablexp") && identical(r$motif, "table_mal_formee")
  })
  verifier("#281 table_reference : témoin, noms uniques dans tout ordre, même objet admis",
           inherits(refus_de(df(b)), "table_reference") && identical(refus_de(df(b)), refus_de(df(rev(b)))))
})

# qx sans dimension (#398 ; spécification d'actuary, § 3.2). Avant #398 : une
# matrice (la première colonne seule était gardée), un tableau à une dimension
# et le résultat de tapply() étaient admis. Un vecteur nommé ou muni d'un
# attribut reste admis, lu comme le vecteur nu. Messages et details écrits à la
# main.
local({
  v <- c(0.01, 0.011, 0.012, 0.006, 0.0066, 0.0072)
  appel <- function(q) {
    x <- data.frame(age = c(60:62, 60:62), sexe = rep(c("H", "F"), each = 3L))
    x$qx <- q
    tryCatch(table_reference(x, "T", "importee", "s"), refus_tablexp = function(e) e, error = function(e) e)
  }
  MSG <- paste0(
    "Table « T » : colonne(s) mal typée(s), munie(s) d'une dimension, hors de la plage des entiers ou avec valeur ",
    "manquante « qx » (chaque colonne est un vecteur sans dimension ; age : entier >= 0 ; annee : entier ; ",
    "generation : entier ; sexe : chaîne ou facteur bien formé ; qx : double ; lx : nombre ; un entier est au plus ",
    "égal à 2147483647 en valeur absolue).")
  refuses <- list("matrice n x 2" = matrix(c(v, v / 2), 6L, 2L), "matrice n x 1" = matrix(v, 6L, 1L),
                  "tableau à une dimension" = array(v, 6L), "résultat de tapply()" = tapply(v, 1:6, sum),
                  "vecteur de type integer (refusé avant #398 aussi)" = rep(0L, 6L))
  for (n in names(refuses))
    verifier(sprintf("#398 table_reference : qx en %s, refus table_colonne_mal_typee, texte exact et details", n), {
      r <- appel(refuses[[n]])
      if (!inherits(r, "refus_tablexp")) {
        if (inherits(r, "error")) paste("erreur R :", conditionMessage(r)) else "aucun refus levé"
      }
      else if (!identical(r$module, "donnees") || !identical(r$motif, "table_colonne_mal_typee"))
        sprintf("%s / %s", r$module, r$motif)
      else if (!identical(conditionMessage(r), MSG)) paste("message :", conditionMessage(r))
      else if (!identical(r$details, list(colonne = "qx"))) paste("details :", paste(deparse(r$details), collapse = " "))
      else TRUE
    })
  admis <- list("vecteur nommé" = stats::setNames(v, letters[1:6]), "vecteur muni d'un attribut label" = structure(v, label = "z"))
  nu <- appel(v)
  for (n in names(admis))
    verifier(sprintf("#398 table_reference : qx en %s, admis, objet identical() à celui du vecteur nu", n),
             inherits(nu, "table_reference") && identical(appel(admis[[n]]), nu))
})

# age et annee hors de la plage des integer de R (#280 ; spécification
# d'actuary, § 3.2) : refus table_colonne_mal_typee, comme generation. Avant
# #280, un double entier hors de cette plage était admis et as.integer() le
# rendait NA, sous l'avertissement R « NAs introduced by coercion ». Bornes,
# messages et details écrits à la main.
local({
  appel <- function(age = 0:1, annee = NULL, generation = NULL, lx = FALSE) {
    x <- data.frame(age = age, sexe = "H")
    if (lx) x$lx <- c(10, 5) else x$qx <- 0.1
    x$annee <- annee
    x$generation <- generation
    n <- 0L
    r <- withCallingHandlers(
      tryCatch(table_reference(x, "T", "importee", "s", forme_origine = if (lx) "lx" else "qx"),
               refus_tablexp = function(e) e, error = function(e) e),
      warning = function(w) { n <<- n + 1L; invokeRestart("muffleWarning") })
    list(r = r, n = n)
  }
  MSG <- function(cites) paste0(
    "Table « T » : colonne(s) mal typée(s), munie(s) d'une dimension, hors de la plage des entiers ou avec valeur ",
    "manquante ", cites, " (chaque colonne est un vecteur sans dimension ; age : entier >= 0 ; annee : entier ; ",
    "generation : entier ; sexe : chaîne ou facteur bien formé ; qx : double ; lx : nombre ; un entier est au plus ",
    "égal à 2147483647 en valeur absolue).")
  refuse <- function(a, cites, colonne) {
    r <- a$r
    if (!inherits(r, "refus_tablexp"))
      return(if (inherits(r, "error")) paste("erreur R :", conditionMessage(r)) else "aucun refus levé")
    if (!identical(r$module, "donnees") || !identical(r$motif, "table_colonne_mal_typee"))
      return(sprintf("%s / %s", r$module, r$motif))
    if (a$n != 0L) return(sprintf("%d avertissement(s) R", a$n))
    if (!identical(conditionMessage(r), MSG(cites))) return(paste("message :", conditionMessage(r)))
    if (!identical(r$details, list(colonne = colonne))) return(paste("details :", paste(deparse(r$details), collapse = " ")))
    TRUE
  }
  admis <- function(a, colonne, valeurs) {
    r <- a$r
    if (!inherits(r, "table_reference"))
      return(if (inherits(r, "refus_tablexp")) paste("refus", r$motif) else paste("erreur R :", conditionMessage(r)))
    if (a$n != 0L) return(sprintf("%d avertissement(s) R", a$n))
    if (!identical(r[[colonne]], valeurs)) return(paste(colonne, ":", paste(deparse(r[[colonne]]), collapse = " ")))
    TRUE
  }
  M <- 2147483647L
  verifier("#280 table_reference : age = 2147483647 (double, borne des integer) admis, rendu integer",
           admis(appel(c(2147483646, 2147483647)), "age", c(M - 1L, M)))
  verifier("#280 table_reference : age = 2147483648 refusé, texte exact et details, aucun avertissement R",
           refuse(appel(c(2147483647, 2147483648)), "« age »", "age"))
  verifier("#280 table_reference : age = 3e9 en l_x refusé, aucun avertissement R",
           refuse(appel(c(3e9, 3e9 + 1), lx = TRUE), "« age »", "age"))
  verifier("#280 table_reference : age = 1e300 refusé, aucun avertissement R", refuse(appel(1e300), "« age »", "age"))
  for (v in c(-2147483647, 2147483647))
    verifier(sprintf("#280 table_reference : annee = %.0f (double, borne des integer) admise, rendue integer", v),
             admis(appel(annee = v), "annee", rep(as.integer(v), 2L)))
  for (v in c(-2147483648, 2147483648, 3e9, -3e9, 1e300, -1e300))
    verifier(sprintf("#280 table_reference : annee = %.10g refusée, texte exact et details, aucun avertissement R", v),
             refuse(appel(annee = v), "« annee »", "annee"))
  for (v in c(-2147483647, 2147483647))
    verifier(sprintf("#280 table_reference : generation = %.0f (borne des integer) toujours admise, sans avertissement R", v),
             admis(appel(generation = v), "generation", rep(as.integer(v), 2L)))
  for (v in c(-2147483648, 2147483648))
    verifier(sprintf("#280 table_reference : generation = %.0f toujours refusée, texte exact et details", v),
             refuse(appel(generation = v), "« generation »", "generation"))
  verifier("#280 table_reference : age et annee hors de la plage, les deux colonnes citées",
           refuse(appel(c(3e9, 3e9 + 1), annee = 3e9), "« age », « annee »", c("age", "annee")))
})

# Un nom d'état vide était refusé au second contrôle de la transition (non prise
# en charge) ; il l'est au premier (forme), sous le même motif.
verifier("transition : nom d'état vide (depart, puis arrivee) -> refus transition_inconnue",
         isTRUE(leve_refus(prep(transition = list(depart = "", arrivee = "deces")), "transition_inconnue")) &&
           isTRUE(leve_refus(prep(transition = list(depart = "vivant", arrivee = "")), "transition_inconnue")))

# --- ligne en_cours dont la date de sortie précède l'entrée : refus voulu (#20) --

# Avis d'actuary du 19/10/2026 (issue #20) : le refus est voulu. La date de
# sortie d'une ligne `en_cours` atteste que le contrat est en cours jusqu'à
# cette date ; antérieure à l'entrée, la ligne se contredit (cause fausse, ou
# dates fausses). Le moteur ne choisit pas entre la cause et les dates (E2.7 :
# aucune correction automatique) ; le recours est une exclusion déclarée des
# motifs. Cas (i) à (v) de l'avis ; attendus calculés à la main (ligne 2 de
# BASE modifiée, période 2015-01-01 à 2024-12-31).
EC_AVANT <- avec(entree = D(c("2016-01-01", "2005-01-01", "2016-01-01", "2019-01-01")),
                 sortie = D(c("2019-12-31", "2004-01-01", "2022-03-01", "2022-03-01")))
x <- refus(prep(d = EC_AVANT))
verifier("(i) en_cours, entrée 2005-01-01, sortie 2004-01-01 : refus ligne_invalide, motifs sortie_avant_entree et en_cours_avant_fin, ligne 2",
         if (is.null(x)) "aucun refus" else if (!identical(x$motif, "ligne_invalide")) x$motif
         else if (!identical(names(x$details$decompte), c("sortie_avant_entree", "en_cours_avant_fin")) ||
                    !identical(unname(x$details$decompte), c(1L, 1L))) "décompte"
         else if (!identical(x$details$lignes, list(sortie_avant_entree = 2L, en_cours_avant_fin = 2L))) "numéros de ligne"
         else if (!identical(x$details$total_lignes, 1L)) "total de lignes"
         else contient(x, "sortie_avant_entree", "en_cours_avant_fin"))
# Entrée après la fin de la période (2026-01-01 > 2024-12-31) : la sortie
# antérieure à l'entrée reste postérieure à la fin, en_cours_avant_fin n'est pas levé.
x <- refus(prep(d = avec(entree = D(c("2016-01-01", "2026-01-01", "2016-01-01", "2019-01-01")),
                         sortie = D(c("2019-12-31", "2025-06-01", "2022-03-01", "2022-03-01")))))
verifier("(ii) en_cours, entrée après la fin de la période, sortie antérieure à l'entrée : refus par sortie_avant_entree seul, ligne 2",
         if (is.null(x)) "aucun refus" else if (!identical(x$motif, "ligne_invalide")) x$motif
         else if (!identical(names(x$details$decompte), "sortie_avant_entree") ||
                    !identical(unname(x$details$decompte), 1L)) "décompte"
         else if (!identical(x$details$lignes, list(sortie_avant_entree = 2L))) "numéros de ligne"
         else contient(x, "sortie_avant_entree"))
r <- tryCatch(prep(d = avec(entree = D(c("2016-01-01", "2005-01-01", "2016-01-01", "2019-01-01")),
                            sortie = D(c("2019-12-31", "2024-12-31", "2022-03-01", "2022-03-01")))),
              refus_tablexp = function(e) e)
verifier("(iii) en_cours, entrée 2005-01-01, sortie = fin de la période : ligne acceptée, aucune exclusion",
         if (inherits(r, "refus_tablexp")) paste("refus", r$motif, conditionMessage(r))
         else if (!identical(r$resultat$numeros_conserves, 1:4)) "numéros conservés"
         else if (!identical(r$resultat$nombre_lignes_exclues, 0L)) "nombre de lignes exclues"
         else TRUE)
r <- tryCatch(prep(d = EC_AVANT, exclusions = c("sortie_avant_entree", "en_cours_avant_fin")),
              refus_tablexp = function(e) e)
verifier("(iv) exclusion déclarée des deux motifs : ligne 2 acceptée à l'exclusion, une ligne exclue (comptée sous chaque motif)",
         if (inherits(r, "refus_tablexp")) paste("refus", r$motif, conditionMessage(r))
         else if (!identical(r$resultat$nombre_lignes_exclues, 1L)) "nombre de lignes exclues"
         else if (!identical(r$resultat$numeros_conserves, c(1L, 3L, 4L))) "numéros conservés"
         else if (!identical(r$resultat$lignes_conservees, EC_AVANT[-2L, , drop = FALSE])) "lignes conservées"
         else if (!identical(r$resultat$exclusions,
                             data.frame(motif = c("sortie_avant_entree", "en_cours_avant_fin"), nombre = c(1L, 1L),
                                        stringsAsFactors = FALSE))) "décompte des exclusions"
         else if (!identical(r$resultat$lignes_exclues,
                             list(sortie_avant_entree = 2L, en_cours_avant_fin = 2L))) "liste des exclusions"
         else if (!identical(sum(r$avertissements$code == "exclusion"), 2L)) "avertissements d'exclusion (un par motif)"
         else TRUE)
x <- refus(prep(d = EC_AVANT, exclusions = "sortie_avant_entree"))
verifier("(v) exclusion de sortie_avant_entree seule : refus par en_cours_avant_fin (lever un seul motif ne change rien au cas), ligne 2",
         if (is.null(x)) "aucun refus" else if (!identical(x$motif, "ligne_invalide")) x$motif
         else if (!identical(names(x$details$decompte), "en_cours_avant_fin") ||
                    !identical(unname(x$details$decompte), 1L)) "décompte"
         else if (!identical(x$details$lignes, list(en_cours_avant_fin = 2L))) "numéros de ligne"
         else contient(x, "en_cours_avant_fin"))

# --- dates hors du domaine [0001-01-01, 9999-12-31] (#19 ; ADR 0011, point 4) ---

# Nature : bornes en jours depuis 1970-01-01 calculées hors R (Python 3.13 :
# date(1,1,1).toordinal() - date(1970,1,1).toordinal() = 1 - 719163 = -719162 ;
# date(9999,12,31).toordinal() - 719163 = 3652059 - 719163 = 2932896) ; les
# jours voisins (-719163, 2932897) portent les années 0 et 10000.
J <- function(j) structure(j, class = "Date")
verifier("domaine des dates : composantes_date() rend 0001-01-01 en -719162, l'année 0 la veille, 9999-12-31 en 2932896, l'année 10000 le lendemain", {
  cd <- tablexp:::composantes_date(c(-719163, -719162, 2932896, 2932897))
  identical(cd$an, c(0L, 1L, 9999L, 10000L)) && identical(cd$mois, c(11L, 0L, 11L, 0L)) &&
    identical(cd$jour, c(31L, 1L, 31L, 1L))
})
verifier("dates_hors_domaine : bornes incluses, manquants (NA, NaN) jamais hors domaine, infinis hors domaine",
         identical(tablexp:::dates_hors_domaine(c(-719163, -719162, 0, 2932896, 2932897, NA, NaN, Inf, -Inf)),
                   c(TRUE, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE)))
for (cas in list(list("naissance", "date_naissance", 2L), list("entree", "date_entree", 3L),
                 list("sortie", "date_sortie", 1L)))
  for (v in c(-719163, 2932897)) {
    col <- BASE[[cas[[1L]]]]; col[cas[[3L]]] <- J(v)
    dd <- BASE; dd[[cas[[1L]]]] <- col
    x <- refus(prep(d = dd))
    verifier(sprintf("date hors domaine (rôle %s, jour %d) : refus date_hors_domaine, ligne %d citée", cas[[2L]], v, cas[[3L]]),
             if (is.null(x)) "aucun refus" else if (!identical(x$motif, "date_hors_domaine")) x$motif
             else if (!identical(x$details$lignes, stats::setNames(list(cas[[3L]]), cas[[2L]]))) "numéros de ligne"
             else contient(x, cas[[2L]], cas[[1L]], sprintf("lignes %d", cas[[3L]])))
  }
verifier("date hors domaine dans deux rôles (naissance ligne 2, sortie lignes 1 et 3) : un seul refus qui nomme les deux rôles, colonnes et lignes", {
  dd <- BASE
  dd$naissance[2L] <- J(-719163); dd$sortie[c(1L, 3L)] <- J(2932897)
  x <- refus(prep(d = dd))
  if (is.null(x)) "aucun refus" else if (!identical(x$motif, "date_hors_domaine")) x$motif
  else if (!identical(x$details$role, c("date_naissance", "date_sortie")) ||
           !identical(x$details$colonne, c("naissance", "sortie")) ||
           !identical(x$details$lignes, list(date_naissance = 2L, date_sortie = c(1L, 3L)))) "détails du refus"
  else contient(x, "« date_naissance », colonne « naissance » : 1 date(s) (premières lignes 2)",
                "« date_sortie », colonne « sortie » : 2 date(s) (premières lignes 1, 3)")
})
verifier("date hors domaine dans une colonne non déclarée : sans effet",
         is.list(prep(d = avec(autre_date = J(c(-719163, 2932897, NA, NaN))))))
verifier("dates aux bornes du domaine (0001-01-01, 9999-12-31) : acceptées par le contrôle des rôles",
         identical(tablexp:::controler_roles(
           avec(naissance = J(c(-719162, 2932896, -719162, 2932896)), entree = J(rep(-719162, 4L))),
           ROLES, "sexe"), tablexp:::deduire_recette(ROLES)))
verifier("période : borne début à 0000-12-31 (-719163) ou borne fin à 10000-01-01 (2932897) : refus date_hors_domaine",
         leve_refus(prep(periode = list(debut = J(-719163), fin = PER$fin)), "date_hors_domaine") &&
           leve_refus(prep(periode = list(debut = PER$debut, fin = J(2932897))), "date_hors_domaine") &&
           leve_refus(prep(periode = list(debut = J(-719163), fin = J(2932897))), "date_hors_domaine"))
verifier("période : bornes 0001-01-01 et 9999-12-31 acceptées par le contrôle des paramètres",
         is.null(refus(tablexp:::controler_parametres_donnees(VD, list(debut = J(-719162), fin = J(2932896)), 0, "sexe",
                                                               character(0)))))
verifier("période : borne non finie ou manquante reste periode_invalide (non date_hors_domaine)",
         leve_refus(prep(periode = list(debut = J(NA_real_), fin = PER$fin)), "periode_invalide") &&
           leve_refus(prep(periode = list(debut = PER$debut, fin = J(Inf))), "periode_invalide"))
# Années 1 à 999 : admises, relevées par age_aberrant, exclues par une règle déclarée.
d <- avec(naissance = J(c(-719162, as.numeric(D("1960-07-01")), as.numeric(D("1945-06-06")),
                          as.numeric(D("1945-06-06")))))  # ligne 1 : 0001-01-01
x <- refus(prep(d = d))
verifier("naissance en l'an 1 (0001-01-01) : non refusée comme date, relevée par age_aberrant (ligne 1)",
         identical(x$motif, "ligne_invalide") && identical(names(x$details$decompte), "age_aberrant") &&
           identical(x$details$lignes$age_aberrant, 1L))
r <- prep(d = d, exclusions = "age_aberrant")
verifier("naissance en l'an 1 avec la règle age_aberrant déclarée : ligne 1 exclue, comptée",
         identical(r$resultat$lignes_exclues, list(age_aberrant = 1L)) && r$resultat$nombre_lignes_exclues == 1L)
# 0019-05-12 = jour -712457 (Python : date(19,5,12).toordinal() - date(1970,1,1).toordinal())
d <- avec(naissance = J(c(-712457, as.numeric(D("1960-07-01")), as.numeric(D("1945-06-06")),
                          as.numeric(D("1945-06-06")))))
verifier("naissance en l'an 19 (0019-05-12) : relevée par age_aberrant (ligne 1), non refusée comme date",
         identical(refus(prep(d = d))$details$lignes$age_aberrant, 1L))

# --- assistants du module (#196, points 4 et 5) --------------------------------

verifier("lignes_cle_dupliquee() : toutes les lignes d'une même clé exacte (deux colonnes, valeurs distinctes mais proches non confondues), lignes incomplètes jamais en cause, aucune ligne -> logique(0) (valeur écrite à la main)", {
  f <- tablexp:::lignes_cle_dupliquee
  id <- c("a", "a", "b", "a", "b", NA, NA)
  v <- c(1, 1, 1, 1 + 1e-12, 1, 1, 1)
  identical(f(list(id, v), !is.na(id)), c(TRUE, TRUE, TRUE, FALSE, TRUE, FALSE, FALSE)) &&
    identical(f(list(id, v), !is.na(id) & seq_along(id) != 2L), c(FALSE, FALSE, TRUE, FALSE, TRUE, FALSE, FALSE)) &&
    identical(f(list(factor(c("x", "y", "x")), c(1, 2, 1)), rep(TRUE, 3L)), c(TRUE, FALSE, TRUE)) &&
    identical(f(list(character(0), numeric(0)), logical(0)), logical(0))
})
verifier("sous_indicer_categorie() : chaîne et entier sous-indicés sans attribut ; facteur recopié sous forme normalisée (classe factor ou ordered, niveaux et ordre inchangés, niveau inutilisé conservé, autre attribut retiré) (valeur écrite à la main)", {
  f <- tablexp:::sous_indicer_categorie
  fa <- factor(c("b", "a", "b"), levels = c("a", "b", "c")); attr(fa, "contrasts") <- "x"
  fo <- factor(c("b", "a", "b"), levels = c("b", "a", "c"), ordered = TRUE)
  ca <- structure(c("H", "F", "H"), label = "sexe")
  identical(f(ca, c(3L, 1L)), c("H", "H")) && identical(f(c(2L, 1L, 3L), 2:3), c(1L, 3L)) &&
    identical(f(fa, c(2L, 1L)), factor(c("a", "b"), levels = c("a", "b", "c"))) &&
    identical(f(fo, 1:2), factor(c("b", "a"), levels = c("b", "a", "c"), ordered = TRUE)) &&
    identical(class(f(fo, 1:2)), c("ordered", "factor"))
})

# --- période postérieure à toutes les dates connues (#212 ; M1161) ------------

# Avertissement periode_apres_derniere_date, spécification
# d'actuary-approfondi (commentaire 7940107722 de #212) : émis si la plus
# grande des dates connues des lignes conservées (entrées, et sorties des
# lignes dont la cause n'est pas en_cours) précède strictement le début de la
# période et qu'une ligne conservée au moins est en_cours. Période 2030.
P30 <- list(debut = D("2030-01-01"), fin = D("2030-12-31"))
R_T30 <- c(id_contrat = "contrat", R_T)
avec_contrat <- function(d) cbind(contrat = sprintf("C%d", seq_len(nrow(d))), d, stringsAsFactors = FALSE)
p30 <- function(d, id_tete = TRUE, ...)
  prep(d = avec_contrat(d), roles = if (id_tete) R_T30 else R_T30[names(R_T30) != "id_tete"],
       segmentation = character(0), periode = P30, ...)
# Nombre de l'avertissement (lignes en cours conservées) ; 0 s'il n'est pas
# émis ; NA s'il l'est plus d'une fois, ou sans ligne en cours (nombre nul).
averti <- function(r, code = "periode_apres_derniere_date") {
  a <- r$avertissements[r$avertissements$code == code, ]
  if (!nrow(a)) 0L else if (nrow(a) == 1L && a$etape == "donnees" && a$nombre > 0L) a$nombre else NA_integer_
}

# Jeu de l'issue : dernière date connue le 2019-06-30, une ligne en cours ;
# texte entier, exposition inchangée (365 jours : la ligne en cours, sur 2030).
JEU_212 <- tete(c("1960-01-01", "1970-01-01"), c("2015-01-01", "2016-05-01"), c("2019-06-30", NA),
                c("rachat", "en_cours"), c("T1", "T2"))
x <- construire_table(JEU_212, R_T, list(
  transition = VD, periode = P30, delai_declaration = 0, segmentation = character(0),
  validite_usage = list(date_certification = D(character(0)), echeance_validite = D(character(0)),
                        usage_declare = character(0)),
  etapes = list(donnees = list(exclusions = character(0)),
                exposition = list(convention = "plus_fine", par_annee = FALSE))))
verifier("#212, jeu de l'issue (dernière date 2019, une ligne en cours, période 2030) : un seul avertissement periode_apres_derniere_date, après celui des fenêtres vides, nombre = 1 ligne en cours",
         identical(x$avertissements$code, c("fenetres_vides", "periode_apres_derniere_date")) &&
           identical(averti(x), 1L))
verifier("#212, jeu de l'issue : texte entier (dernière date connue, début, 1 ligne en cours, fin effective)",
         identical(x$avertissements$message[2L], paste(
           "Période d'observation postérieure à toutes les dates connues : la dernière date d'entrée des lignes",
           "conservées, ou de sortie de celles qui ne sont pas en cours (2019-06-30), précède le début de la période",
           "(2030-01-01) ; toute l'exposition vient de 1 ligne(s) en cours, censurée(s) à la fin effective (2030-12-31),",
           "sans qu'aucune de ces dates n'atteste une présence dans la période. Vérifier la période déclarée et la date",
           "d'extraction de la base.")))
verifier("#212, jeu de l'issue : exposition inchangée (2 observations, 1 cellule, 365 jours, 0 événement), aucun relevé ajouté", {
  e <- x$etapes$exposition$resultat$exposition
  nrow(x$etapes$donnees$resultat$observations) == 2L && nrow(e) == 1L && e$exposition_jours == 365 &&
    e$evenements == 0L &&
    identical(names(x$etapes$donnees$diagnostics$releves), names(prep()$diagnostics$releves))
})
verifier("#212, fin effective citée : délai de 90 jours -> 2030-10-02",
         grepl("(2030-10-02)", p30(JEU_212, delai = 90)$avertissements$message[2L], fixed = TRUE))

# Tableau de la spécification et bornes, dans les deux unités (tête, puis
# contrat sans id_tete) : nombre de lignes en cours cité, ou 0 (silence).
NAI <- "1970-01-01"
CAS_212 <- list(
  list("dernière entrée la veille du début, lignes en cours", 2L,
       tete(NAI, c("2016-05-01", "2029-12-31"), NA, "en_cours", c("T1", "T2"))),
  list("sortie connue après la période, aucune ligne en cours", 0L,
       tete(NAI, "2016-05-01", "2031-02-01", "rachat", "T1")),
  list("sortie connue après la période, une ligne en cours", 0L,
       tete(NAI, "2016-05-01", c("2031-02-01", NA), c("rachat", "en_cours"), c("T1", "T2"))),
  list("entrée connue après la période, lignes en cours", 0L,
       tete(NAI, c("2016-05-01", "2031-02-01"), NA, "en_cours", c("T1", "T2"))),
  list("entrée le premier jour de la période", 0L,
       tete(NAI, c("2016-05-01", "2030-01-01"), NA, "en_cours", c("T1", "T2"))),
  list("sortie le premier jour de la période", 0L,
       tete(NAI, "2016-05-01", c("2030-01-01", NA), c("rachat", "en_cours"), c("T1", "T2"))),
  list("sortie dans la période", 0L,
       tete(NAI, "2016-05-01", c("2030-06-15", NA), c("rachat", "en_cours"), c("T1", "T2"))),
  list("ligne en cours dont la date de sortie (9999-12-31) est postérieure à la période : date ignorée", 1L,
       tete(NAI, c("2015-01-01", "2016-05-01"), c("2019-06-30", "9999-12-31"), c("rachat", "en_cours"), c("T1", "T2"))),
  list("tête à deux contrats, le premier sorti dans la période (date effacée par la fusion)", 0L,
       tete(NAI, c("2015-01-01", "2016-05-01"), c("2030-06-15", NA), c("rachat", "en_cours"), "T1")),
  list("tête à deux contrats, le premier sorti avant la période", 1L,
       tete(NAI, c("2015-01-01", "2016-05-01"), c("2019-06-30", NA), c("rachat", "en_cours"), "T1")))
for (k in CAS_212)
  verifier(sprintf("#212, %s : %s, unités tête et contrat", k[[1L]],
                   if (k[[2L]]) sprintf("avertissement, nombre = %d", k[[2L]]) else "silence"), {
    a <- p30(k[[3L]]); b <- p30(k[[3L]], id_tete = FALSE)
    identical(c(a$resultat$unite_observation, b$resultat$unite_observation), c("tete", "contrat")) &&
      identical(c(averti(a), averti(b)), rep(k[[2L]], 2L))
  })
verifier("#212, date égale au jour qui suit la fin effective, avant la fin (délai de 90 jours) : silence",
         identical(averti(p30(tete(NAI, c("2016-05-01", "2030-10-03"), NA, "en_cours", c("T1", "T2")), delai = 90)), 0L))

# Date de sortie d'une ligne en cours égale à une vraie date d'extraction,
# postérieure à la fin de la période (PER, 2015-2024) : ignorée, le texte cite
# la date d'entrée.
a <- pt(tete("1960-01-01", "2010-03-01", "2025-03-31", "en_cours"))
verifier("#212, ligne en cours entrée le 2010-03-01, date_sortie 2025-03-31, période 2015-2024 : avertissement, nombre = 1, dernière date connue 2010-03-01",
         identical(averti(a), 1L) &&
           grepl("(2010-03-01)", a$avertissements$message[a$avertissements$code == "periode_apres_derniere_date"], fixed = TRUE))

# Lignes exclues hors du critère : une ligne exclue pour naissance manquante,
# seule datée dans la période, puis seule en cours.
d <- rbind(JEU_212, tete(NA, "2030-06-15", NA, "en_cours", "T3"))
verifier("#212, ligne exclue (naissance manquante), entrée dans la période et en cours : elle ne compte ni dans les dates ni dans le nombre",
         identical(averti(p30(d, exclusions = "naissance_manquante")), 1L) &&
           identical(averti(p30(d, id_tete = FALSE, exclusions = "naissance_manquante")), 1L) &&
           identical(averti(p30(transform(d, naissance = D(NAI)))), 0L))
d <- rbind(JEU_212[1L, ], tete(NA, "2016-05-01", NA, "en_cours", "T3"))
verifier("#212, seule ligne en cours exclue : silence (période sans exposition, refusée par l'étape exposition)",
         identical(averti(p30(d, exclusions = "naissance_manquante")), 0L))

# Silence sur les plans de référence de la recette des lignes : étape
# `donnees` de chaque plan, sur son entrée (tests/reference/outils_reference.R).
ref <- new.env()
for (e_ in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8", keep.source = FALSE))
  eval(e_, ref)
pl <- Filter(function(p) p$entree %in% c("reference", "reference_defauts", "multi_reference"), ref$plans_reference())
en <- ref$entrees_des_plans(pl)
nb <- vapply(pl, function(p) {
  e <- en[[p$entree]]; q <- p$plan
  x <- preparer_donnees(
    e$donnees, e$roles, tablexp:::valeurs_parametres_donnees(q$transition, q$periode, q$delai_declaration),
    q$segmentation, q$etapes$donnees$exclusions, tablexp:::controler_roles(e$donnees, e$roles, q$segmentation),
    sexe_table_unique = tablexp:::voie_population_regroupee(q$etapes$table_unique))
  c(averti(x), averti(x, "periode_depasse_derniere_date"))
}, c(0L, 0L))
verifier("#212, plans de référence de la recette des lignes (R1 à R36 hors R13, R14, R17, R30 et R32 à R34) : aucun avertissement periode_apres_derniere_date",
         ncol(nb) == 29L && !anyNA(nb[1L, ]) && all(nb[1L, ] == 0L))
verifier("#620, mêmes plans : aucun avertissement periode_depasse_derniere_date",
         ncol(nb) == 29L && !anyNA(nb[2L, ]) && all(nb[2L, ] == 0L))

# --- période qui finit après la dernière date connue (#620 ; M1174) -----------

# Avertissement periode_depasse_derniere_date, spécification
# d'actuary-approfondi (commentaire 7967853235 de la PR #624, § 1.3 à § 1.8).
# Trois lignes entrées le 2015-01-01 : une en cours, un décès le 2015-01-11, un
# rachat le 2015-01-21 (dernière date connue). À la main : e1 = 21 + 10 + 20 =
# 51 jours, deux dates de sortie, une ligne en cours ; (1 + 459 / 51)^2 = 100,
# égalité atteinte à la fin effective 2016-04-24 : silence ; avertissement dès
# le lendemain.
JEU_620 <- tete("1960-01-01", "2015-01-01", c(NA, "2015-01-11", "2015-01-21"), c("en_cours", "deces", "rachat"),
                c("T1", "T2", "T3"))
p620 <- function(d = JEU_620, fin = "2016-04-25", debut = "2015-01-01", id_tete = TRUE, ...)
  prep(d = avec_contrat(d), roles = if (id_tete) R_T30 else R_T30[names(R_T30) != "id_tete"],
       segmentation = character(0), periode = list(debut = D(debut), fin = D(fin)), ...)
avec_date_en_cours <- function(d, s) { d$sortie[d$cause == "en_cours"] <- D(s); d }
# Nombres attendus de periode_apres_derniere_date (#212) et de
# periode_depasse_derniere_date (#620).
CAS_620 <- list(
  list("fin effective 2016-04-24, égalité (1 + 9)^2 = 100", c(0L, 0L), p620(fin = "2016-04-24")),
  list("fin effective 2016-04-25", c(0L, 1L), p620()),
  list("fin 2016-05-24, délai de 30 jours (fin effective 2016-04-24)", c(0L, 0L), p620(fin = "2016-05-24", delai = 30)),
  list("fin 2016-05-25, délai de 30 jours (fin effective 2016-04-25)", c(0L, 1L), p620(fin = "2016-05-25", delai = 30)),
  list("fin effective 2016-04-25, sans id_tete", c(0L, 1L), p620(id_tete = FALSE)),
  list("fin effective 2016-04-25, transition rachat", c(0L, 1L), p620(transition = RA)),
  list("une entrée le jour de la fin effective", c(0L, 0L),
       p620(rbind(JEU_620, tete("1960-01-01", "2016-04-25", NA, "en_cours", "T4")))),
  list("une entrée après la fin", c(0L, 0L),
       p620(rbind(JEU_620, tete("1960-01-01", "2016-06-01", NA, "en_cours", "T4")))),
  list("une entrée entre la fin effective et la fin (délai de 30 jours)", c(0L, 0L),
       p620(rbind(JEU_620, tete("1960-01-01", "2016-05-10", NA, "en_cours", "T4")), fin = "2016-05-25", delai = 30)),
  list("ligne en cours de date_sortie 9999-12-31 (ignorée)", c(0L, 1L), p620(avec_date_en_cours(JEU_620, "9999-12-31"))),
  list("aucune ligne en cours, période 2015-2030", c(0L, 0L), p620(JEU_620[-1L, ], fin = "2030-12-31")),
  list("aucune sortie connue, période 2015-2030 (limite documentée)", c(0L, 0L), p620(JEU_620[1L, ], fin = "2030-12-31")),
  list("début 2015-01-22, lendemain de la dernière date connue : periode_apres_derniere_date seul", c(1L, 0L),
       p620(debut = "2015-01-22", fin = "2030-12-31")),
  list("début 2015-01-21, jour de la dernière date connue", c(0L, 1L), p620(debut = "2015-01-21", fin = "2030-12-31")),
  # Exposition comptée depuis la première sortie, le 2015-01-11, antérieure au
  # début : e1 = 11 + 0 + 10 = 21 ; (1 + 189 / 21)^2 = 100 à la fin 2015-07-29.
  list("début 2015-01-21, fin 2015-07-29, égalité (1 + 189 / 21)^2 = 100", c(0L, 0L),
       p620(debut = "2015-01-21", fin = "2015-07-29")),
  list("début 2015-01-21, fin 2015-07-30", c(0L, 1L), p620(debut = "2015-01-21", fin = "2015-07-30")),
  list("quatre sorties en 2014, dernière entrée le 2015-01-02, période 2015-2030 (sorties antérieures au début comptées)",
       c(0L, 2L),
       p620(tete("1960-01-01", c(rep("2014-01-01", 5L), "2015-01-02"),
                 c("2014-03-01", "2014-05-01", "2014-07-01", "2014-09-01", NA, NA),
                 rep(c("rachat", "en_cours"), c(4L, 2L)), sprintf("T%d", 1:6)), fin = "2030-12-31")))
for (k in CAS_620)
  verifier(sprintf("#620, %s : %s", k[[1L]],
                   if (k[[2L]][2L]) sprintf("avertissement, nombre = %d", k[[2L]][2L])
                   else if (k[[2L]][1L]) "aucun avertissement propre" else "silence"),
           identical(c(averti(k[[3L]]), averti(k[[3L]], "periode_depasse_derniere_date")), k[[2L]]))
verifier("#620, fin effective 2016-04-25 : texte entier (valeurs calculées à la main : 460 jours, 460 / 511 = 90,0 %), aucun relevé ajouté", {
  x <- CAS_620[[2L]][[3L]]
  identical(x$avertissements$message[x$avertissements$code == "periode_depasse_derniere_date"], paste(
    "Période d'observation prolongée au-delà des dates connues : la dernière date d'entrée des lignes conservées, ou",
    "de sortie de celles qui ne sont pas en cours (2015-01-21), précède de 460 jour(s) la fin effective (2016-04-25).",
    "Ces jours comptent 90,0 % de l'exposition des lignes, portée par 1 ligne(s) en cours, sans aucune sortie. Au",
    "rythme des 2 date(s) de sortie distincte(s) connue(s) depuis le 2015-01-01, la probabilité d'une telle absence",
    "est inférieure à 1 % (calcul approché, sous un taux de sortie constant ; seuil conventionnel). Si la base a été",
    "extraite avant la fin effective, l'exposition est surestimée et les taux sont sous-estimés. Vérifier la période",
    "et le délai de déclaration déclarés, et la date d'extraction de la base.")) &&
    identical(names(x$diagnostics$releves), names(prep()$diagnostics$releves))
})
# Début postérieur à la première sortie : la date citée est celle de la première
# sortie (2015-01-11), non le début ; la part est comptée depuis le début. À la
# main : 190 jours du 2015-01-21 au 2015-07-30, un seul jour exposé du début à la
# dernière date connue, 190 / 191 = 99,5 % (depuis la première sortie, ce serait
# 190 / 211 = 90,0 %).
verifier("#620, début 2015-01-21, fin 2015-07-30 : texte, première sortie citée (2015-01-11), part comptée depuis le début (99,5 %)", {
  a <- p620(debut = "2015-01-21", fin = "2015-07-30")$avertissements
  m <- a$message[a$code == "periode_depasse_derniere_date"]
  length(m) == 1L && all(vapply(c(
    "(2015-01-21), précède de 190 jour(s) la fin effective (2015-07-30). Ces jours comptent 99,5 % de l'exposition",
    "Au rythme des 2 date(s) de sortie distincte(s) connue(s) depuis le 2015-01-11, la probabilité"),
    grepl, NA, x = m, fixed = TRUE))
})
# Dates distinctes, et non lignes : la même vague de sorties le même jour ne
# compte qu'une fois. e1 = 21 + 20 * 20 = 421, e2 = 460 : (1 + 460 / 421)^1 < 100,
# quand vingt sorties distinctes en donneraient bien plus.
verifier("#620, vingt sorties le même jour : une seule date distincte, silence",
         identical(averti(p620(tete("1960-01-01", "2015-01-01", c(NA, rep("2015-01-21", 20L)),
                                    rep(c("en_cours", "rachat"), c(1L, 20L)), sprintf("T%d", 1:21))),
                          "periode_depasse_derniere_date"), 0L))

# Jeu simulé (20 000 têtes, un à trois contrats, loi du jeu de référence, base
# connue jusqu'au 2024-12-31) : silence quand la période finit avec les
# données, avertissement un mois après et au-delà. Exposition et événements de
# l'étape exposition, unité contrat (sans id_tete), égaux au calcul direct sur
# les lignes : l'avertissement n'y change rien.
SIM_620 <- simuler_portefeuille(
  list(deces = list(table = tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120), facteurs = c(H = 1, F = 0.6)),
       rachat = list(table = tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %"), facteurs = c(H = 1, F = 1))),
  list(mode = "uniforme_multi", n = 2e4, proportion_hommes = 0.5, age_min = 20, age_max = 75, origine = D("2005-01-01"),
       loi_contrats = c(0.6, 0.3, 0.1)), PER, 700001L)
R_620 <- ref$ROLES_REFERENCE[names(ref$ROLES_REFERENCE) != "id_tete"]
for (fin in c("2024-12-31", "2025-01-31", "2025-12-31", "2030-12-31"))
  verifier(sprintf("#620, jeu simulé, fin %s : %s ; exposition et événements égaux au calcul direct sur les lignes", fin,
                   if (fin == "2024-12-31") "silence" else "avertissement, nombre = lignes en cours"), {
    x <- construire_table(SIM_620, R_620, list(
      transition = VD, periode = list(debut = PER$debut, fin = D(fin)), delai_declaration = 0, segmentation = character(0),
      validite_usage = list(date_certification = D(character(0)), echeance_validite = D(character(0)),
                            usage_declare = character(0)),
      etapes = list(donnees = list(exclusions = character(0)),
                    exposition = list(convention = "plus_fine", par_annee = FALSE))))
    e <- x$etapes$exposition$resultat$exposition
    l <- lapply(c("date_entree", "date_sortie", "cause_sortie"), function(r) SIM_620[[R_620[[r]]]])
    ec <- l[[3L]] == "en_cours"; s <- as.numeric(l[[2L]]); s[ec] <- Inf
    deb <- as.numeric(PER$debut); b <- as.numeric(D(fin)) + 1
    identical(averti(x, "periode_depasse_derniere_date"), if (fin == "2024-12-31") 0L else sum(ec)) &&
      identical(averti(x), 0L) &&
      sum(e$exposition_jours) == sum(pmax(pmin(s, b) - pmax(as.numeric(l[[1L]]), deb), 0)) &&
      sum(e$evenements) == sum(l[[3L]] == "deces" & s >= deb & s < b)
  })

# Recettes `agregats` (dernière année 2015, période 2015-2030) et
# `stocks_successifs` (dernière sortie le 2015-01-21, dernier inventaire le
# 2016-12-31) : critère de la recette des lignes seule.
verifier("#620, recettes agregats et stocks_successifs : aucun avertissement periode_depasse_derniere_date", {
  etapes <- function(cv, ...) list(donnees = list(exclusions = character(0)),
                                   exposition = list(convention = cv, par_annee = FALSE, ...))
  plan <- function(fin, etapes, ...) c(
    list(transition = VD, periode = list(debut = D("2015-01-01"), fin = D(fin)), delai_declaration = 0, ...),
    list(segmentation = character(0),
         validite_usage = list(date_certification = D(character(0)), echeance_validite = D(character(0)),
                               usage_declare = character(0)),
         etapes = etapes))
  ag <- construire_table(data.frame(age = 60:61, annee = 2015L, ec = c(100, 90), d = c(3L, 2L)),
                         c(age = "age", annee = "annee", exposition_centrale = "ec", evenements = "d"),
                         plan("2030-12-31", etapes("dernier_anniversaire")))
  inv <- D(c("2014-12-31", "2016-12-31"))
  st <- construire_table(
    data.frame(id = c("A", "A", "B", "B", "C", "C"), type = c(rep("inventaire", 3L), "evenement", "inventaire", "evenement"),
               inv = c(inv, inv[1L], NA, inv[1L], NA), naissance = D("1960-01-01"),
               sortie = D(c(NA, NA, NA, "2015-01-11", NA, "2015-01-21")), cause = c(NA, NA, NA, "deces", NA, "rachat"),
               stringsAsFactors = FALSE),
    c(id_contrat = "id", type_ligne = "type", date_inventaire = "inv", date_naissance = "naissance",
      date_sortie = "sortie", cause_sortie = "cause"),
    plan("2016-12-31", etapes("plus_fine", entree_entre_inventaires = "milieu"), inventaires = inv))
  identical(c(averti(ag, "periode_depasse_derniere_date"), averti(st, "periode_depasse_derniere_date")), c(0L, 0L))
})

# --- textes au jour de la fin effective (#620, amendement (c) ; M1167) --------

# Règle : décès au plus tard à la fin effective -> refus
# tete_observee_apres_deces ; à partir du lendemain -> avertissement
# observations_apres_deces_hors_periode. Période PER (fin 2024-12-31) ; délai de
# 90 jours : fin effective 2024-10-02.
for (cas in list(list(delai = 0, bord = "2024-12-31", suivant = "2025-01-01"),
                 list(delai = 90, bord = "2024-10-02", suivant = "2024-10-03"))) {
  x <- refus(pt(t1(cas$bord), delai = cas$delai))
  verifier(sprintf("#620 (c), délai %d, décès %s (jour de la fin effective) : refus tete_observee_apres_deces",
                   cas$delai, cas$bord),
           identical(names(x$details$lignes), "tete_observee_apres_deces"))
  a <- pt(t1(cas$suivant), delai = cas$delai)$avertissements
  verifier(sprintf("#620 (c), délai %d, décès %s (lendemain de la fin effective) : avertissement, texte exact", cas$delai, cas$suivant),
           identical(a$message[a$code == "observations_apres_deces_hors_periode"], paste(
             "Relevé : 1 tête(s) dont un contrat est observé après le premier décès de la tête, survenu après la fin",
             "effective de la période (contrôle par identifiant de tête ; non refusé, E2.4, lecture B).")))
}
verifier("#620 (c), libellé du motif tete_observee_apres_deces : texte exact",
         identical(tablexp:::LIBELLES_MOTIFS[["tete_observee_apres_deces"]],
                   "tête observée après son premier décès, survenu au plus tard à la fin effective de la période"))
