# -----------------------------------------------------------------------------
#  tests/controles/ponderation_hors_donnees.R : hors de R/donnees.R, aucun
#  module ne teste le nom du rôle `montant`, ni la présence d'une colonne
#  pondérée pour décider d'un calcul : il lit recette$ponderation_montants
#  (ADR 0027, point 2 ; issue #631 ; principe 7 des workflows : un contrôle
#  récurrent est un script)
#
#  Méthode : chaque fichier de R/ hors donnees.R (PROPRIETAIRE) est lu sur son
#  arbre d'analyse (lire_arbre() de recettes_invariant.R, sourcé : UTF-8 quelle
#  que soit la locale ; jamais un commentaire). Deux règles :
#    R1 (rôle) : le littéral "montant", seul ou dans c(...), opérande de ==,
#                != ou %in% (des deux côtés), argument de identical(), match(),
#                is.element(), hasName(), intersect() ou setdiff() ; étiquette
#                montant d'un switch() ; is.null(x$montant) et
#                is.null(x[["montant"]]) ;
#    R2 (colonne pondérée, COLONNES_PONDEREES) : son nom en littéral, seul ou
#                dans c(...), opérande de ==, != ou %in%, ou argument de
#                match(), is.element(), hasName(), intersect() ou setdiff() ;
#                is.null(x$col) et is.null(x[["col"]]).
#  Des parenthèses autour d'un opérande sont traversées, comme un appel
#  qualifié (base::match). Lire le rôle ou une colonne pour l'inscrire ou la
#  calculer (col("montant"), x$evenements_ponderes, x[["montant"]], liste de
#  colonnes) n'est relevé par aucune règle.
#
#  Lieux admis (LIEUX_ADMIS, liste fermée) : une ligne admet UNE occurrence,
#  désignée par le fichier, la fonction de premier niveau, la règle, le nom et
#  la forme, jamais par un numéro de ligne. Un écart est : une occurrence non
#  admise (celle en surnombre dans un lieu admis comprise), ou une admission
#  devenue inutile. L'admission ne lit pas l'usage de l'occurrence : le %in%
#  d'une garde admise, réemployé dans la même fonction pour décider d'un calcul
#  à la place de la garde, reste admis.
#
#  Formes non couvertes (faux négatifs ; contrôle syntaxique, l'audit reste en
#  appui) : les grandeurs pondérées dérivées, hors de COLONNES_PONDEREES
#  (attendus_ponderes, poisson_pondere, smr_pondere, élément ponderation) ;
#  une indirection par variable ou constante (nom porté par une variable,
#  COLONNES_PONDEREES_BRUT %in% names(t), nom construit par paste0()) ; une
#  colonne pondérée comparée par identical() ou en étiquette de switch() ; la
#  présence lue autrement (length(), ncol(), lengths(), x["col"], x[, "col"],
#  exists(), %in% ou match() écrits en appel entre accents graves, un nom en
#  tête d'un pipe natif) ; grepl(), startsWith() et les autres fonctions hors
#  des listes ci-dessus. La liste des colonnes pondérées est écrite ici : une
#  colonne nouvelle s'y ajoute à la main. R/donnees.R et les fichiers hors de R/
#  ne sont pas contrôlés.
#  Fausses alertes possibles : une colonne ou une grandeur nommée « montant »
#  qui n'est pas le rôle (is.null(paliers$montant), grandeur == "montant"), ou
#  un nom comparé ou cherché sans décider d'un calcul (grandeur ==
#  "evenements_ponderes") : à récrire, ou à admettre par une ligne de
#  LIEUX_ADMIS, avec sa raison.
#
#  Usage : Rscript tests/controles/ponderation_hors_donnees.R [dossier R/]
#  Sans argument : R/ à la racine du dépôt. Les témoins (un fautif par règle et
#  par forme reconnue, des admis, l'admission) sont rejoués à chaque exécution,
#  avant R/ : un témoin non conforme est un écart. Code de sortie 1 en cas
#  d'écart, 0 sinon. Sourcé (tests), le fichier ne fait que définir.
# -----------------------------------------------------------------------------

PROPRIETAIRE <- "donnees.R"
ROLE <- "montant"
COLONNES_PONDEREES <- c("exposition_jours_ponderee", "exposition_centrale_ponderee", "evenements_ponderes",
                        "somme_carres_montants", "montant_maximal")
# Fonctions qui cherchent un nom (R1 et R2), et celle qui le compare (R1 seul ;
# les opérateurs ==, != et %in% valent pour R1 et R2).
FONCTIONS_RECHERCHE <- c("match", "is.element", "hasName", "intersect", "setdiff")
FONCTIONS_EGALITE <- "identical"

# Les trois gardes de cohérence entre recette et colonnes de la table
# d'exposition : elles refusent (erreur de programmation), sans décider d'un
# calcul, que la décision prise sur recette$ponderation_montants ne s'accorde
# pas avec la table reçue.
LIEUX_ADMIS <- data.frame(
  fichier = c("positionnement.R", "fermeture.R", "validation.R"),
  fonction = c("calculer_positionnement", "calculer_fermeture", "calculer_validation"),
  regle = "R2",
  nom = "evenements_ponderes",
  forme = "%in%",
  justification = "garde de cohérence recette / table d'exposition (erreur de programmation) ; #631",
  stringsAsFactors = FALSE)

# Arbre d'analyse : lire_arbre() et ses fermetures sont ceux de
# recettes_invariant.R, sourcé dans un environnement à part.
outils_arbre <- new.env()
local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  d <- c(if (length(f)) c(dirname(f[1L]), file.path(dirname(f[1L]), "controles")),
         if (exists("RACINE")) file.path(RACINE, "tests", "controles"),
         file.path("tests", "controles"))
  p <- file.path(d, "recettes_invariant.R")
  p <- p[file.exists(p)]
  if (!length(p)) stop("recettes_invariant.R introuvable (à côté du script, ou tests/controles du répertoire courant)", call. = FALSE)
  sys.source(p[1L], envir = outils_arbre)
})

occurrences_vides <- function()
  data.frame(fichier = character(0), ligne = integer(0), fonction = character(0), regle = character(0),
             nom = character(0), forme = character(0), stringsAsFactors = FALSE)

# Occurrences de R1 et R2 dans un fichier : data.frame, ou une erreur de lecture.
occurrences_fichier <- function(fichier) {
  a <- outils_arbre$lire_arbre(fichier)
  if (inherits(a, "error")) return(a)
  pd <- a$pd
  occ <- list()
  noter <- function(id, nom, forme)
    occ[[length(occ) + 1L]] <<- data.frame(fichier = basename(fichier), ligne = a$ligne(id),
                                           fonction = a$fonction_englobante(id),
                                           regle = if (nom == ROLE) "R1" else "R2", nom = nom, forme = forme,
                                           stringsAsFactors = FALSE)
  # Littéraux visés d'un opérande : le littéral lui-même, ou ceux d'un c(...).
  operande <- function(id, forme, noms) {
    id <- a$deballer(id)
    v <- a$litteral(id)
    if (!is.na(v)) { if (v %in% noms) noter(id, v, forme); return(invisible()) }
    k <- a$enfants(id)
    if (a$jeton(id) == "expr" && length(k) >= 3L && a$jeton(k[1L]) == "expr") {
      tete <- a$enfants(k[1L])
      if (a$jeton(tete[length(tete)]) == "SYMBOL_FUNCTION_CALL" && a$texte_terminal(tete[length(tete)]) == "c")
        for (y in a$arguments(tete[length(tete)])$args)
          if (!is.null(y$expr)) operande(y$expr, forme, noms)
    }
    invisible()
  }
  # Nom lu par x$nom ou x[["nom"]] (argument de is.null()), sinon NA.
  accesseur <- function(id) {
    id <- a$deballer(id)
    k <- a$enfants(id)
    if (a$jeton(id) != "expr") return(NA_character_)
    if (length(k) == 3L && a$jeton(k[2L]) == "'$'" && a$jeton(k[3L]) %in% c("SYMBOL", "STR_CONST")) {
      nom <- a$texte_terminal(k[3L])
      return(if (a$jeton(k[3L]) == "STR_CONST") outils_arbre$valeur_chaine(nom)
             else outils_arbre$sans_accents_graves(nom))
    }
    if (length(k) >= 5L && a$jeton(k[2L]) == "LBB") return(a$litteral(k[3L]))
    NA_character_
  }
  tous <- c(ROLE, COLONNES_PONDEREES)
  # Opérateurs ==, != et %in% (rôle et colonnes).
  ops <- pd$id[pd$token %in% c("EQ", "NE") | (pd$token == "SPECIAL" & pd$text == "%in%")]
  for (o in ops) {
    k <- a$enfants(pd$parent[match(o, pd$id)])
    if (length(k) != 3L) next
    for (x in k[c(1L, 3L)]) operande(x, a$texte_terminal(o), tous)
  }
  for (s in pd$id[pd$token == "SYMBOL_FUNCTION_CALL"]) {
    f <- a$texte_terminal(s)
    if (f %in% FONCTIONS_RECHERCHE || f %in% FONCTIONS_EGALITE) {
      for (x in a$arguments(s)$args)
        if (!is.null(x$expr)) operande(x$expr, f, if (f %in% FONCTIONS_EGALITE) ROLE else tous)
    } else if (f == "is.null") {
      for (x in a$arguments(s)$args) {
        if (is.null(x$expr)) next
        v <- accesseur(x$expr)
        if (v %in% tous) noter(x$expr, v, "is.null")
      }
    } else if (f == "switch") {
      args <- a$arguments(s)$args
      if (!length(args)) next
      noms_args <- vapply(args, function(x) x$nom, "")
      isujet <- if (any(noms_args == "EXPR", na.rm = TRUE)) which(noms_args == "EXPR")[1L] else 1L
      for (j in seq_along(args)[-isujet])
        if (identical(args[[j]]$nom, ROLE)) noter(args[[j]]$id_nom, ROLE, "switch")
    }
  }
  if (!length(occ)) return(occurrences_vides())
  do.call(rbind, occ)
}

# Analyse le dossier R/ (hors PROPRIETAIRE) ; rend list(defauts, occurrences,
# fichiers). Chaque ligne de `lieux` admet une occurrence.
analyser_ponderation <- function(dossier, lieux = LIEUX_ADMIS) {
  fichiers <- sort(setdiff(list.files(dossier, pattern = "\\.[Rr]$"), PROPRIETAIRE))
  if (!length(fichiers))
    return(list(defauts = sprintf("aucun fichier R lu dans %s hors %s (contrôle vide)", dossier, PROPRIETAIRE),
                occurrences = occurrences_vides(), fichiers = fichiers))
  defauts <- character(0)
  occ <- occurrences_vides()
  for (f in fichiers) {
    o <- occurrences_fichier(file.path(dossier, f))
    if (inherits(o, "error")) {
      defauts <- c(defauts, sprintf("%s : illisible (%s)", f, conditionMessage(o)))
      next
    }
    occ <- rbind(occ, o)
  }
  occ <- occ[order(occ$fichier, occ$ligne, occ$regle, method = "radix"), , drop = FALSE]
  employee <- rep(FALSE, nrow(lieux))
  for (i in seq_len(nrow(occ))) {
    l <- which(!employee & lieux$fichier == occ$fichier[i] & lieux$fonction == occ$fonction[i] &
                 lieux$regle == occ$regle[i] & lieux$nom == occ$nom[i] & lieux$forme == occ$forme[i])
    if (length(l)) { employee[l[1L]] <- TRUE; next }
    defauts <- c(defauts, sprintf("%s:%d : fonction %s : règle %s : « %s » (%s) hors des lieux admis : lire recette$ponderation_montants (ADR 0027, point 2.2)",
                                  occ$fichier[i], occ$ligne[i], occ$fonction[i], occ$regle[i], occ$nom[i], occ$forme[i]))
  }
  for (j in which(!employee))
    defauts <- c(defauts, sprintf("admission inutile : %s, fonction %s, règle %s, « %s » (%s) : aucune occurrence ; à retirer de LIEUX_ADMIS",
                                  lieux$fichier[j], lieux$fonction[j], lieux$regle[j], lieux$nom[j], lieux$forme[j]))
  list(defauts = defauts, occurrences = occ, fichiers = fichiers)
}

# --- témoins ------------------------------------------------------------------

# Fautifs : code d'une fonction f et occurrences attendues (« règle nom forme »).
TEMOINS_FAUTIFS <- list(
  c("x == \"montant\"", "R1 montant =="),
  c("\"montant\" != x", "R1 montant !="),
  c("\"montant\" %in% names(roles)", "R1 montant %in%"),
  c("names(roles) %in% \"montant\"", "R1 montant %in%"),
  c("any(c(\"segment\", \"montant\") %in% names(roles))", "R1 montant %in%"),
  c("(\"montant\") == x", "R1 montant =="),
  c("identical(x, \"montant\")", "R1 montant identical"),
  c("match(\"montant\", names(roles))", "R1 montant match"),
  c("base::match(x, c(\"montant\", \"a\"))", "R1 montant match"),
  c("is.element(\"montant\", names(roles))", "R1 montant is.element"),
  c("utils::hasName(roles, \"montant\")", "R1 montant hasName"),
  c("intersect(names(roles), \"montant\")", "R1 montant intersect"),
  c("setdiff(c(\"montant\"), names(roles))", "R1 montant setdiff"),
  c("switch(role, montant = 1, 2)", "R1 montant switch"),
  c("switch(role, \"montant\" = 1, 2)", "R1 montant switch"),
  c("is.null(roles$montant)", "R1 montant is.null"),
  c("!is.null(roles[[\"montant\"]])", "R1 montant is.null"),
  c("names(e) == \"evenements_ponderes\"", "R2 evenements_ponderes =="),
  c("any(\"montant_maximal\" != names(e))", "R2 montant_maximal !="),
  c("\"evenements_ponderes\" %in% names(e)", "R2 evenements_ponderes %in%"),
  c("names(e) %in% \"montant_maximal\"", "R2 montant_maximal %in%"),
  c("all(c(\"somme_carres_montants\", \"a\") %in% names(e))", "R2 somme_carres_montants %in%"),
  c("match(\"exposition_centrale_ponderee\", names(e))", "R2 exposition_centrale_ponderee match"),
  c("is.element(\"exposition_jours_ponderee\", names(e))", "R2 exposition_jours_ponderee is.element"),
  c("hasName(e, \"evenements_ponderes\")", "R2 evenements_ponderes hasName"),
  c("intersect(names(e), c(\"evenements_ponderes\", \"a\"))", "R2 evenements_ponderes intersect"),
  c("setdiff(\"montant_maximal\", names(e))", "R2 montant_maximal setdiff"),
  c("is.null(e$exposition_jours_ponderee)", "R2 exposition_jours_ponderee is.null"),
  c("is.null(e$a$exposition_centrale_ponderee)", "R2 exposition_centrale_ponderee is.null"),
  c("is.null(e[[\"evenements_ponderes\"]])", "R2 evenements_ponderes is.null"),
  c("is.null(e$\"somme_carres_montants\")", "R2 somme_carres_montants is.null"),
  c("is.null((e$`montant_maximal`))", "R2 montant_maximal is.null"),
  c("is.null(e[[\"montant_maximal\", exact = TRUE]])", "R2 montant_maximal is.null"))

# Admis : lecture, inscription et calcul, et formes voisines non visées.
TEMOINS_ADMIS <- c(
  "col(\"montant\")",
  "roles[[\"montant\"]]",
  "c(\"evenements_ponderes\", \"montant\")",
  "list(evenements_ponderes = x$evenements_ponderes)",
  "isTRUE(recette$ponderation_montants)",
  "e$evenements_ponderes > 0",
  "sum(e$montant_maximal) %in% y",
  "is.null(e$evenements_ponderes$autre)",
  "is.null(e$concentration_montant)",
  "\"definition_montant\" %in% names(plan)",
  "identical(x, \"evenements_ponderes\")",
  "switch(role, a = \"montant\")",
  "paste(\"montant\", x)",
  "1 # \"montant\" %in% names(roles)",
  "\"if (is.null(e$evenements_ponderes)) 1\"")

# Écarts des témoins (vide si tous sont conformes).
temoins <- function() {
  d <- tempfile("temoins_ponderation_")
  dir.create(d)
  on.exit(unlink(d, recursive = TRUE))
  ecrire <- function(fichier, lignes) writeLines(lignes, file.path(d, fichier))
  vide <- LIEUX_ADMIS[0L, ]
  ecarts <- character(0)
  exiger <- function(ok, cas) if (!isTRUE(ok)) ecarts <<- c(ecarts, paste("témoin non conforme :", cas))
  releve <- function(o) sprintf("%s %s %s", o$regle, o$nom, o$forme)
  for (t in TEMOINS_FAUTIFS) {
    ecrire("autre.R", sprintf("f <- function(x) %s", t[1L]))
    r <- analyser_ponderation(d, vide)
    exiger(identical(releve(r$occurrences), t[2L]) && length(r$defauts) == 1L, t[1L])
  }
  for (code in TEMOINS_ADMIS) {
    ecrire("autre.R", sprintf("f <- function(x) %s", code))
    r <- analyser_ponderation(d, vide)
    exiger(!nrow(r$occurrences) && !length(r$defauts), code)
  }
  # Admission : une ligne admet une occurrence de son lieu, et une seule.
  lieu <- data.frame(fichier = "autre.R", fonction = "f", regle = "R2", nom = "evenements_ponderes",
                     forme = "%in%", justification = "témoin", stringsAsFactors = FALSE)
  garde <- "f <- function(e) \"evenements_ponderes\" %in% names(e)"
  ecrire("autre.R", garde)
  exiger(!length(analyser_ponderation(d, lieu)$defauts), "occurrence dans son lieu admis")
  ecrire(PROPRIETAIRE, "g <- function(roles) \"montant\" %in% names(roles)")
  exiger(!length(analyser_ponderation(d, lieu)$defauts), "fichier propriétaire non contrôlé")
  ecrire("autre.R", c(garde, "g <- function(e) \"evenements_ponderes\" %in% names(e)"))
  exiger(length(analyser_ponderation(d, lieu)$defauts) == 1L, "même test dans une autre fonction")
  ecrire("autre.R", paste("f <- function(e) c(\"evenements_ponderes\" %in% names(e),",
                          "all(\"evenements_ponderes\" %in% names(e)))"))
  exiger(length(analyser_ponderation(d, lieu)$defauts) == 1L, "second test dans le lieu admis")
  ecrire("autre.R", "f <- function(e) \"montant_maximal\" %in% names(e)")
  exiger(length(analyser_ponderation(d, lieu)$defauts) == 2L, "autre colonne dans le lieu admis")
  # Chaque élément de la clé compte : un test seul, hors de ce que la ligne
  # désigne, est relevé, et la ligne devient inutile (deux écarts).
  ecrire("autre.R", "g <- function(e) \"evenements_ponderes\" %in% names(e)")
  exiger(length(analyser_ponderation(d, lieu)$defauts) == 2L, "admission d'une autre fonction")
  ecrire("autre.R", garde)
  ailleurs <- lieu
  ailleurs$fichier <- "tiers.R"
  exiger(length(analyser_ponderation(d, ailleurs)$defauts) == 2L, "admission d'un autre fichier")
  ecrire("autre.R", "f <- function(e) !is.null(e$evenements_ponderes)")
  exiger(length(analyser_ponderation(d, lieu)$defauts) == 2L, "autre forme dans le lieu admis")
  ecrire("autre.R", "f <- function(e) 1")
  r <- analyser_ponderation(d, lieu)
  exiger(length(r$defauts) == 1L && startsWith(r$defauts[1L], "admission inutile"), "admission devenue inutile")
  unlink(file.path(d, "autre.R"))
  exiger(length(analyser_ponderation(d, vide)$defauts) == 1L, "dossier sans fichier à contrôler")
  ecrire("autre.R", "f <- function(")
  exiger(length(analyser_ponderation(d, vide)$defauts) == 1L, "fichier illisible")
  ecarts
}

principal <- function(args = commandArgs(trailingOnly = TRUE)) {
  script <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  dossier <- if (length(args)) args[1L] else
    file.path(dirname(dirname(dirname(normalizePath(script)))), "R")
  cat("Pondération hors de", PROPRIETAIRE, ":", dossier, "\n")
  defauts <- temoins()
  cat(sprintf("  témoins : %d fautif(s), %d admis, et l'admission ; %d non conforme(s)\n",
              length(TEMOINS_FAUTIFS), length(TEMOINS_ADMIS), length(defauts)))
  r <- analyser_ponderation(dossier)
  cat(sprintf("  %d fichier(s) lu(s), hors %s ; %d occurrence(s) relevée(s) ; %d lieu(x) admis\n",
              length(r$fichiers), PROPRIETAIRE, nrow(r$occurrences), nrow(LIEUX_ADMIS)))
  defauts <- c(defauts, r$defauts)
  if (length(defauts)) {
    cat(paste0("  ECHEC : ", defauts, "\n"), sep = "")
    if (identical(Sys.getenv("GITHUB_ACTIONS"), "true"))
      cat("::error title=Pondération hors de donnees.R::", paste(defauts, collapse = " ; "), "\n", sep = "")
    quit(save = "no", status = 1L)
  }
  cat(sprintf("  OK : hors lieux admis, aucune forme reconnue de test du rôle « montant » ni des %d colonnes pondérées de la liste ; aucune admission inutile (ADR 0027, point 2).\n",
              length(COLONNES_PONDEREES)))
  invisible(TRUE)
}

if (sys.nframe() == 0L) principal()
