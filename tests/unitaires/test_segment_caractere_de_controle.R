# -----------------------------------------------------------------------------
#  tests/unitaires/test_segment_caractere_de_controle.R : base refusée si une
#  modalité de segment porte un caractère de commande ou un séparateur de
#  ligne (issue #576 ; spécification d'actuary-approfondi,
#  docs/recherche/2026-12-25-b74-specification-actuary.md, § 4.2, § 4.3 et
#  § 5.3, V5 à V7 ; ADR 0016, annotation du 25/12/2026, (g) ; M1218)
#
#  Le refus est posé par controler_roles() : avant toute étape, sous les trois
#  recettes, pour construire_table() et rejouer_fiche() ; aucune règle
#  d'exclusion ne s'y applique. Attendus : valeurs écrites à la main (motif,
#  message, modalités, numéros de ligne).
# -----------------------------------------------------------------------------

D <- as.Date
SEG <- "segment_manquant"
MOTIF <- "segment_caractere_de_controle"
VIDE <- D(character(0))
GI <- D(c("2019-12-31", "2020-12-31", "2021-12-31", "2022-12-31"))
attrape <- function(expr) tryCatch(expr, refus_tablexp = function(r) r)
egal <- function(lu, attendu) if (identical(lu, attendu)) TRUE else paste(lu, collapse = " | ")
plan <- function(exclusions = character(0), segmentation = "segment", convention = "plus_fine")
  list(transition = list(depart = "vivant", arrivee = "deces"),
       periode = list(debut = D("2020-01-01"), fin = D("2022-12-31")), delai_declaration = 0, segmentation = segmentation,
       validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = character(0)),
       etapes = list(donnees = list(exclusions = exclusions), exposition = list(convention = convention, par_annee = FALSE)))
# Trois contrats ; trois cellules ; quatre inventaires d'un contrat.
JEUX <- list(
  lignes = list(d = data.frame(contrat = c("A", "B", "C"), naissance = D("1950-05-05"), entree = D("2019-01-01"), sortie = D(NA),
                               cause = "en_cours", segment = "a", stringsAsFactors = FALSE),
                roles = c(id_contrat = "contrat", date_naissance = "naissance", date_entree = "entree", date_sortie = "sortie",
                          cause_sortie = "cause", segment = "segment"), plan = plan),
  agregats = list(d = data.frame(age = c(60, 61, 62), segment = "a", ec = 10, d = 1, stringsAsFactors = FALSE),
                  roles = c(age = "age", segment = "segment", exposition_centrale = "ec", evenements = "d"),
                  plan = function(...) plan(..., convention = "dernier_anniversaire")),
  stocks = list(d = data.frame(contrat = "A", type = "inventaire", inv = GI, naissance = D("1950-05-05"), sortie = D(NA),
                               cause = NA_character_, segment = "a", stringsAsFactors = FALSE),
                roles = c(id_contrat = "contrat", type_ligne = "type", date_inventaire = "inv", date_naissance = "naissance",
                          date_sortie = "sortie", cause_sortie = "cause", segment = "segment"),
                plan = function(...) {
                  p <- plan(...); p$inventaires <- GI; p$etapes$exposition$entree_entre_inventaires <- "milieu"; p }))
construire <- function(jeu, segment, ...) {
  j <- JEUX[[jeu]]; j$d$segment <- segment
  attrape(construire_table(j$d, j$roles, j$plan(...)))
}
lignes <- function(segment, ...) construire("lignes", segment, ...)
motif <- function(x) if (inherits(x, "refus_tablexp")) x$motif else "admis"
# Refus attendu : motif, modalités et lignes ; TRUE ou le motif lu.
refuse <- function(x, modalites, l) motif(x) == MOTIF && identical(x$module, "donnees") &&
  identical(x$details, list(role = "segment", colonne = "segment", modalites = modalites, lignes = l))

# --- V5 : caractères refusés ---------------------------------------------------------

CARACTERES <- c("U+0009" = "\t", "U+0001" = "\001", "U+007F" = "\177", "U+000A" = "\n", "U+000D" = "\r", "U+0080" = "\u0080",
                "U+0085" = "\u0085", "U+009F" = "\u009f", "U+2028" = "\u2028", "U+2029" = "\u2029", "U+001F" = "\037")
for (n in names(CARACTERES))
  verifier(sprintf("#576 V5, %s, character et facteur, segment_manquant exclu ou non, segmentation qui l'emploie ou non (valeur écrite à la main) : refus, modalité et ligne citées, caractère écrit <%s>", n, n), {
    m <- paste0("a", CARACTERES[[n]], "b"); v <- c("c", m, "d")
    l <- c(list(lignes(v), lignes(factor(v))), lapply(list(v, factor(v)), lignes, exclusions = SEG),
           lapply(list(v, factor(v)), lignes, segmentation = character(0)))
    all(vapply(l, function(x) refuse(x, m, 2L) && grepl(sprintf("\u00ab a<%s>b \u00bb (chaque", n), conditionMessage(x), fixed = TRUE) &&
                              !grepl(CARACTERES[[n]], conditionMessage(x), fixed = TRUE), NA))
  })
for (j in names(JEUX))
  verifier(sprintf("#576 recette %s, character et facteur (valeur écrite à la main) : même refus par construire_table() et rejouer_fiche(), la colonne changée après la fiche", j), {
    d <- JEUX[[j]]$d
    f <- construire(j, d$segment)$fiche
    v <- replace(d$segment, 2L, "a\tb")
    r <- lapply(list(v, factor(v)), function(s) { d$segment <- s; attrape(rejouer_fiche(d, f)) })
    all(vapply(c(list(construire(j, v), construire(j, factor(v))), r), refuse, NA, modalites = "a\tb", l = 2L))
  })
verifier("#576 message complet (texte de la spécification, § 4.3) : colonne, modalités et lignes citées, colonne à caractère de commande neutralisée", {
  d <- JEUX$lignes$d; d$segment <- c("a\tb", "x", "a\tb")
  names(d)[names(d) == "segment"] <- "co\tl"
  x <- attrape(construire_table(d, replace(JEUX$lignes$roles, "segment", "co\tl"), plan()))
  identical(x$details$colonne, "co\tl") &&
    egal(conditionMessage(x), paste(
      "Rôle « segment », colonne « co<U+0009>l » : 1 modalité(s) porte(nt) un caractère invisible (tabulation, saut de ligne ou",
      "autre caractère de commande), sur 2 ligne(s), premières lignes 1, 3 : « a<U+0009>b » (chaque caractère invisible est écrit",
      "ici <U+XXXX>). La base est refusée et aucune règle d'exclusion ne s'applique : corriger la colonne à la source, ou la",
      "lecture du fichier (séparateur, guillemets, fins de ligne)."))
})
verifier("#576 douze modalités sur douze lignes (valeur écrite à la main) : dix lignes et dix modalités citées, « et suivantes » ; toutes dans details", {
  d <- JEUX$lignes$d[rep(1L, 12L), ]; d$contrat <- LETTERS[1:12]; d$segment <- paste0(letters[1:12], "\n")
  x <- attrape(construire_table(d, JEUX$lignes$roles, plan()))
  refuse(x, d$segment, 1:12) &&
    grepl("12 modalité(s) porte(nt)", conditionMessage(x), fixed = TRUE) &&
    grepl(paste0("sur 12 ligne(s), premières lignes 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 et suivantes : ",
                 paste0("« ", letters[1:10], "<U+000A> »", collapse = ", "), " et suivantes (chaque"), conditionMessage(x), fixed = TRUE)
})

# --- V6, V7 : ce qui n'est pas jugé, ordre des refus ------------------------------------

verifier("#576 V6 (valeur écrite à la main) : niveau de facteur inutilisé à LF, admis ; facteur de codes NA et de niveau NA, segment_manquant seul", {
  egal(c(motif(lignes(factor(c("a", "b", "a"), levels = c("a", "b", "a\nb")))),
         names(lignes(factor(c("a", "b", NA), levels = c("a", "b", "a\nb")))$details$lignes),
         names(lignes(addNA(factor(c("a", "b", NA))))$details$lignes)), c("admis", SEG, SEG))
})
verifier("#576 V7 (valeur écrite à la main) : segment vide et segment à tabulation dans la même colonne : le refus de la base l'emporte, exclusion déclarée ou non", {
  v <- c("", "a\tb", NA)
  all(refuse(lignes(v), "a\tb", 2L), refuse(lignes(v, exclusions = SEG), "a\tb", 2L), refuse(lignes(factor(v)), "a\tb", 2L))
})
verifier("#576 place du refus (valeur écrite à la main) : après date_hors_domaine, avant le refus des lignes et avant role_requis_manquant", {
  d <- JEUX$lignes$d; d$segment <- "a\tb"
  f <- function(d, p) motif(attrape(construire_table(d, JEUX$lignes$roles, p)))
  hors <- d; hors$naissance[1L] <- D(-1e6)
  sans <- d; sans$naissance[1L] <- D(NA)
  egal(c(f(hors, plan()), f(sans, plan()), f(d, plan(segmentation = c("sexe", "segment")))), c("date_hors_domaine", MOTIF, MOTIF))
})
verifier("#576 non refusés (valeur écrite à la main) : espace insécable, espaces de bord, U+200B, U+200D, U+FEFF, « < », entier ; latin-1 déclaré, octet 0x85 (points de suspension) et é", {
  l <- c("\x85b", "\xe9"); Encoding(l) <- "latin1"
  v <- list(c("\u00a0", " a", "a "), c("a\u200bb", "a\u200db", "\ufeffa"), c("<U+0009>", "a<b", "NA"), 1:3, c(l, "c"), factor(c(l, "c")))
  egal(vapply(v, function(s) motif(lignes(s)), ""), rep("admis", 6L))
})
verifier("#576 latin-1 déclaré à tabulation (valeur écrite à la main) : jugé après conversion, refusé", {
  l <- "\xe9\tb"; Encoding(l) <- "latin1"
  x <- lignes(c("a", l, "c"))
  refuse(x, l, 2L) && grepl("\u00ab \u00e9<U+0009>b \u00bb", conditionMessage(x), fixed = TRUE)
})
verifier("#576 chaîne « bytes » et modalité fautive non ASCII dans une même colonne (valeur écrite à la main) : refus nommé, modalité et lignes citées, character et facteur ; valeur vide comprise", {
  b <- "z\xe9"; Encoding(b) <- "bytes"; l <- "\xe9\t"; Encoding(l) <- "latin1"
  un <- function(m) { v <- c(b, m, ""); refuse(lignes(v), m, 2L) && refuse(lignes(factor(1:3, labels = v)), m, 2L) &&
                        refuse(lignes(c(m, b, m)), m, c(1L, 3L)) }
  ok <- vapply(c("\u00e9\tb", "a\u2028b", "a\u0085b", l, "a\tb"), un, NA)
  if (all(ok)) TRUE else paste("cas", which(!ok), collapse = ", ")
})
# Octets « z\xff » : chaine_non_utf8 sous une locale UTF-8, codage indéterminé
# sous la locale C (etat_chaines()).
verifier("#576 chaîne non convertible, avec ou sans tabulation (valeur écrite à la main) : refus inchangé du module rapport ; une autre modalité de la colonne, convertible et à tabulation, est refusée", {
  b <- "a\tb\xe9"; Encoding(b) <- "bytes"
  octets <- if (isTRUE(l10n_info()[["UTF-8"]])) "chaine_non_utf8" else "chaine_codage_indetermine"
  l <- lapply(list(b, "z\xff", "z\t\xff", c(b, "z\xff")), function(s) lignes(c(s, "c", "d")[1:3]))
  tous <- lignes(c(b, "z\t\xff", "a\tb"))
  egal(c(vapply(l, function(x) paste(x$module, x$motif), ""), motif(tous), tous$details$lignes),
       c(paste("rapport", c("chaine_codage_bytes", octets, octets, "chaine_codage_bytes")), MOTIF, 3L))
})
