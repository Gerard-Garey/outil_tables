# -----------------------------------------------------------------------------
#  tests/unitaires/test_tables_reference.R : tables de référence reçues par
#  construire_table() et rejouer_fiche() (issue #73 ; ADR 0015 ; spécification
#  de #73, commentaire 6679912499, § 6, A à F ; M235 à M248)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : ordre canonique rendu, numéros de ligne,
#    constantes, champs et ordre de la fiche, motifs, modules, details et
#    extraits des refus, ordre des contrôles, nombre d'appels (trace()) ;
#  - témoin calculé hors R : empreintes de table de deux petites tables,
#    constantes littérales (recette `printf | md5sum`, doubles en
#    struct.pack('<d', v).hex() ; trois calculs concordants, spécification,
#    § 2) ;
#  - identité exacte : objets identical() (permutations, rejeu hors
#    execution, aller-retour de la fiche).
#  Le contrôle 1.3 est testé par injection de `parametres_cle` et
#  `embarquees`, le contrôle 7 bis par injection de `embarquees` (M247 ; le
#  1.3 n'est plus fait par le 7 bis, #82) : au commit (1), aucune étape ne
#  citait de clé ; depuis le commit (3) (#4), PARAMETRES_CLE_TABLE vaut
#  « etapes/validation/table_reference », et, depuis #167, aussi
#  « etapes/positionnement/table_reference », et, depuis #144,
#  « etapes/coherence_regularite/tables_reference » ; les plans de ce fichier,
#  sans étape positionnement, coherence_regularite ni validation, ne citent
#  aucune clé. Le catalogue injecté porte des contenus (lignes d'un fichier
#  de table, ADR 0018, point 1.4), la table étant construite par
#  table_du_catalogue() ; les textes qui citent le catalogue installé le
#  lisent dans tables_embarquees() (vide avant le premier commit `donnees:`
#  de B21). Le catalogue lui-même est testé dans
#  tests/unitaires/test_tables_embarquees.R ; le chemin de bout en bout avec
#  une table (construction puis rejeu) est dans tests/unitaires/test_validation.R.
# -----------------------------------------------------------------------------

D <- as.Date
ns <- asNamespace("tablexp")
empreinte_table <- tablexp:::empreinte_table
element_table_fiche <- tablexp:::element_table_fiche
controler_forme_tables <- tablexp:::controler_forme_tables
controler_tables_reference <- tablexp:::controler_tables_reference
controler_tables_rejeu <- tablexp:::controler_tables_rejeu
CHAMPS_TABLE_FICHE <- tablexp:::CHAMPS_TABLE_FICHE
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
# Catalogue installé tel que le citent les messages (« aucune » s'il est vide).
NOMS_EMBARQUEES <- tables_embarquees()$nom
CITE_EMBARQUEES <- if (length(NOMS_EMBARQUEES)) paste0("« ", NOMS_EMBARQUEES, " »", collapse = ", ") else "aucune"

# Refus attendu : module, motif, details$lu et details$attendu (si donnés), et
# extraits du message (fixed = TRUE). Rend TRUE ou la liste des écarts.
controle_refus <- function(r, module, motif, lu, attendu, contient = character(0)) {
  if (is.null(r)) return("aucun refus levé")
  e <- character(0)
  if (!identical(r$module, module)) e <- c(e, sprintf("module « %s » au lieu de « %s »", r$module, module))
  if (!identical(r$motif, motif)) e <- c(e, sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  if (!missing(lu) && !identical(r$details$lu, lu)) e <- c(e, paste("details$lu :", paste(deparse(r$details$lu), collapse = " ")))
  if (!missing(attendu) && !identical(r$details$attendu, attendu))
    e <- c(e, paste("details$attendu :", paste(deparse(r$details$attendu), collapse = " ")))
  for (s in contient) if (!grepl(s, conditionMessage(r), fixed = TRUE)) e <- c(e, sprintf("message sans « %s »", s))
  if (length(e)) e else TRUE
}

# Appels de construire_table() et de preparer_donnees() pendant expr (trace()
# sur l'espace de noms installé, retiré à la sortie) ; un refus est rattrapé
# (comme tests/unitaires/test_rejeu.R).
compter_appels <- function(expr) {
  n <- new.env()
  n$construire_table <- 0L; n$preparer_donnees <- 0L
  for (f in c("construire_table", "preparer_donnees"))
    suppressMessages(trace(f, where = ns, print = FALSE,
                           tracer = bquote(assign(.(f), get(.(f), envir = .(n)) + 1L, envir = .(n)))))
  on.exit(for (f in c("construire_table", "preparer_donnees")) suppressMessages(untrace(f, where = ns)))
  tryCatch(force(expr), refus_tablexp = function(r) NULL)
  c(construire_table = n$construire_table, preparer_donnees = n$preparer_donnees)
}

# Un ulp au-dessus d'un double positif (bit de poids faible de la mantisse).
ulp_suivant <- function(v) {
  b <- writeBin(v, raw(), size = 8L, endian = "little")
  b[1L] <- as.raw(bitwXor(as.integer(b[1L]), 1L))
  readBin(b, "double", size = 8L, endian = "little")
}

TR <- data.frame(age = c(60L, 61L, 62L, 60L, 61L, 62L), sexe = c("H", "H", "H", "F", "F", "F"),
                 qx = c(0.01, 0.011, 0.012, 0.006, 0.0066, 0.0072), stringsAsFactors = FALSE)
importee <- function(x = TR, nom = "essai", source = "test unitaire") table_reference(x, nom, "importee", source)
T1 <- importee()

# --- A. Tri canonique (M235 ; ADR 0015, point 2.1) ------------------------------

verifier("A tri : table permutée (F puis H, entrelacée, aléatoire) : objet identical() et même empreinte (identité exacte)", {
  set.seed(20261106)
  perms <- list(c(4:6, 1:3), c(1L, 4L, 2L, 5L, 3L, 6L), sample(6L))
  e <- character(0)
  for (p in perms) {
    x <- TR[p, ]; rownames(x) <- NULL
    t <- importee(x)
    if (!identical(t, T1)) e <- c(e, sprintf("objet différent (%s)", paste(p, collapse = ",")))
    if (!identical(empreinte_table(t), empreinte_table(T1))) e <- c(e, "empreinte différente")
  }
  if (length(e)) e else TRUE
})
verifier("A tri : ordre rendu H, F (rang dans SEXES_TABLE), âges croissants, q_x suivant leur âge (valeur calculée à la main)",
         identical(T1$sexe, c("H", "H", "H", "F", "F", "F")) && identical(T1$age, c(60L, 61L, 62L, 60L, 61L, 62L)) &&
           identical(T1$qx, TR$qx))
verifier("A tri : sexe facteur aux niveaux (F, H) : même objet que le character (rang de SEXES_TABLE, non des niveaux)", {
  x <- TR; x$sexe <- factor(x$sexe, levels = c("F", "H"))
  identical(importee(x), T1)
})
verifier("A tri : par annee puis age au sein du sexe ; colonnes age, sexe, qx, annee (valeur calculée à la main)", {
  t <- importee(data.frame(age = c(61L, 60L, 61L, 60L), sexe = "H", annee = c(2021L, 2021L, 2020L, 2020L),
                           qx = c(4, 3, 2, 1) / 100))
  identical(names(t), c("age", "sexe", "qx", "annee")) && identical(t$annee, c(2020L, 2020L, 2021L, 2021L)) &&
    identical(t$age, c(60L, 61L, 60L, 61L)) && identical(t$qx, c(1, 2, 3, 4) / 100)
})
verifier("A tri : row.names automatiques après une permutation (attr(t, \"row.names\") == 1:n, jamais x[o, ])", {
  t <- importee(TR[6:1, ])
  identical(attr(t, "row.names"), seq_len(nrow(t)))
})
verifier("A tri : ancien cas « âges non croissants » (H 60, 62, 61) admis, rendu dans l'ordre canonique", {
  t <- importee(transform(TR, age = c(60L, 62L, 61L, 60L, 61L, 62L)))
  identical(t$age[1:3], 60:62) && identical(t$qx[1:3], c(0.01, 0.012, 0.011))
})
verifier("A tri : doublon non adjacent (H 60 / F 60 / H 60) : table_age_double, ligne reçue 3", {
  r <- refus_de(importee(data.frame(age = c(60L, 60L, 60L), sexe = c("H", "F", "H"), qx = 0.01)))
  ok <- controle_refus(r, "donnees", "table_age_double", contient = "lignes 3.")
  if (isTRUE(ok) && !identical(r$details$lignes, 3L)) "details$lignes" else ok
})
verifier("A tri : trou cité en numérotation reçue (H reçu 63, 60, 61 : « entre les lignes 3 et 1 (H, âges 61 et 63) », ligne suivante 1 ; ADR 0019, point 1.5)", {
  r <- refus_de(importee(transform(TR, age = c(63L, 60L, 61L, 60L, 61L, 62L))))
  ok <- controle_refus(r, "donnees", "table_ages_non_contigus", contient = "entre les lignes 3 et 1 (H, âges 61 et 63).")
  if (isTRUE(ok) && !identical(r$details, list(lignes = 1L, sexes = "H", annees = NULL, ages = 61L, ages_suivants = 63L,
                                 lignes_precedentes = 3L)))
    "details" else ok
})
verifier("A tri : tables synthétiques de jeu_reference() (Gompertz-Makeham, constante) : tri identité, objet reconstruit identical()", {
  gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  refait <- function(t) table_reference(data.frame(age = t$age, sexe = t$sexe, qx = t$qx, stringsAsFactors = FALSE),
                                        attr(t, "nom"), attr(t, "statut"), attr(t, "source"), attr(t, "parametres"),
                                        attr(t, "forme_origine"))
  identical(gm$age, 0:120) && identical(ra$age, 0:120) && identical(refait(gm), gm) && identical(refait(ra), ra)
})

# --- B. Empreinte de table (ADR 0015, point 2.2) --------------------------------

verifier("B empreinte : témoin hors R sans annee (F puis H reçus, 4 lignes) = fba5befb8439f89d56cc095a159f7605",
         identical(empreinte_table(importee(data.frame(age = c(60L, 61L, 60L, 61L), sexe = c("F", "F", "H", "H"),
                                                       qx = c(0.006, 0.0066, 0.01, 0.011)))),
                   "fba5befb8439f89d56cc095a159f7605"))
verifier("B empreinte : témoin hors R avec annee (colonnes reçues qx, annee, sexe, age) = d1f94fa332c4a430de6bfb4680870120",
         identical(empreinte_table(importee(data.frame(qx = c(0.011, 0.01), annee = 2020L, sexe = "H", age = c(61L, 60L)))),
                   "d1f94fa332c4a430de6bfb4680870120"))
verifier("B empreinte : texte empreinté, première ligne REPRESENTATION_TABLE, racine table_reference (valeur calculée à la main)", {
  d <- data.frame(age = T1$age, sexe = T1$sexe, qx = T1$qx, stringsAsFactors = FALSE)
  o <- tablexp:::texte_objet(list(table_reference = d), "tablexp table 1", character(0), "empreinte")
  l <- strsplit(rawToChar(o), "\n", fixed = TRUE)[[1L]]
  identical(l[1:3], c("tablexp table 1", "@noms\tcharacter\t1\t\"table_reference\"",
                      "table_reference/@colonnes\tcharacter\t3\t\"age\"\t\"sexe\"\t\"qx\"")) &&
    identical(tablexp:::md5_octets(o), empreinte_table(T1))
})
verifier("B empreinte : un ulp sur un q_x la change", {
  x <- TR; x$qx[2L] <- ulp_suivant(x$qx[2L])
  x$qx[2L] != TR$qx[2L] && !identical(empreinte_table(importee(x)), empreinte_table(T1))
})
verifier("B empreinte : nom, source, statut et parametres ne la changent pas", {
  e <- empreinte_table(T1)
  identical(empreinte_table(importee(nom = "autre", source = "autre source")), e) &&
    identical(empreinte_table(table_reference(TR, "essai", "synthetique", "s", parametres = list(A = 1))), e) &&
    identical(empreinte_table(table_reference(TR, "essai", "embarquee", "s")), e)
})

# Table de génération (ADR 0019, point 3 ; spécification de #272, § 4 et 5,
# E1 à E4) : tablexp table 1 étendue, colonne generation sous son nom.
# Témoins : E1, champs Empreinte-table des fichiers de provenance de
# inst/extdata/tables/ ; E2, MD5 calculé hors R (printf | md5sum du texte
# écrit à la main, doubles en struct.pack('<d', v).hex()) ; E3 et E4,
# valeurs calculées à la main et identité exacte.
TG_B <- data.frame(qx = c(0.011, 0.01), generation = 2020L, sexe = "H", age = c(61L, 60L))
verifier("B empreinte (E1) : TD 88-90, TV 88-90 et TH 00-02 inchangées (champs Empreinte-table des fichiers de provenance)", {
  e <- tables_embarquees()
  identical(e$empreinte[match(c("TD 88-90", "TV 88-90", "TH 00-02"), e$nom)],
            c("7eec92c57cdd5e1e506bfff23281ac51", "c7602b376a94cca55367a75551123b42", "d2e3d3c16212728091c85673f7ffef0e"))
})
verifier("B empreinte (E2) : mêmes valeurs sous annee et sous generation, empreintes différentes ; témoin hors R generation = 781892a17d8cd5ebe5e6885c3895c37d", {
  ea <- empreinte_table(importee(setNames(TG_B, c("qx", "annee", "sexe", "age"))))
  eg <- empreinte_table(importee(TG_B))
  identical(ea, "d1f94fa332c4a430de6bfb4680870120") && identical(eg, "781892a17d8cd5ebe5e6885c3895c37d")
})
verifier("B empreinte (E3) : texte d'une table de génération, @colonnes age, sexe, generation, qx (valeur calculée à la main)", {
  t <- importee(TG_B)
  d <- data.frame(age = t$age, sexe = t$sexe, generation = t$generation, qx = t$qx, stringsAsFactors = FALSE)
  o <- tablexp:::texte_objet(list(table_reference = d), "tablexp table 1", character(0), "empreinte")
  l <- strsplit(rawToChar(o), "\n", fixed = TRUE)[[1L]]
  identical(l[c(1L, 3L, 7L)], c("tablexp table 1",
                                "table_reference/@colonnes\tcharacter\t4\t\"age\"\t\"sexe\"\t\"generation\"\t\"qx\"",
                                "table_reference/generation\tinteger\t2\t2020\t2020")) &&
    identical(tablexp:::md5_octets(o), empreinte_table(t))
})
verifier("B empreinte (E4) : table de génération, empreinte indépendante de l'ordre des lignes reçu (inverse, entrelacé)", {
  g <- data.frame(age = c(60L, 61L, 60L, 61L), sexe = c("H", "H", "F", "F"), generation = c(1950L, 1950L, 1951L, 1951L),
                  qx = c(0.01, 0.02, 0.03, 0.04))
  e <- empreinte_table(importee(g))
  identical(empreinte_table(importee(g[4:1, ])), e) && identical(empreinte_table(importee(g[c(2L, 4L, 1L, 3L), ])), e)
})
verifier("B forme (ADR 0019, point 2.2) : table de génération admise par controler_forme_tables() ; colonnes réordonnées refusées", {
  t <- importee(TG_B)
  f <- controler_forme_tables(list(g = t))
  x <- t[c("age", "sexe", "generation", "qx")]
  attributes(x) <- c(attributes(x)[c("names", "row.names")], attributes(t)[setdiff(names(attributes(t)), c("names", "row.names"))])
  r <- refus_de(controler_forme_tables(list(g = x)))
  identical(f$tables$g, t) && identical(r$motif, "tables_reference_mal_formees") &&
    identical(r$details$lu, c("age", "sexe", "generation", "qx")) &&
    identical(r$details$attendu, "age, sexe, qx [, annee ou generation] (colonnes de table_reference())")
})

# --- C. Fiche (ADR 0015, point 3 ; VERSION_FICHE 5) ------------------------------

BASE <- data.frame(
  contrat = c("C1", "C2", "C3", "C4"), tete = c("T1", "T2", "T3", "T3"), sexe = c("H", "F", "H", "H"),
  naissance = D(c("1950-03-15", "1960-07-01", "1945-06-06", "1945-06-06")),
  entree = D(c("2016-01-01", "2020-03-01", "2016-01-01", "2019-01-01")),
  sortie = D(c("2019-12-31", NA, "2022-03-01", "2022-03-01")),
  cause = c("rachat", "en_cours", "deces", "deces"), stringsAsFactors = FALSE)
ROLES <- c(id_contrat = "contrat", id_tete = "tete", sexe = "sexe", date_naissance = "naissance",
           date_entree = "entree", date_sortie = "sortie", cause_sortie = "cause")
PLAN <- list(
  transition = list(depart = "vivant", arrivee = "deces"),
  periode = list(debut = D("2015-01-01"), fin = D("2024-12-31")), delai_declaration = 0,
  segmentation = "sexe",
  validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
  etapes = list(donnees = list(exclusions = character(0)),
                exposition = list(convention = "plus_fine", par_annee = FALSE),
                brut = list(estimateurs = c("poisson", "binomial"), niveau = 0.95)))
X <- construire_table(BASE, ROLES, PLAN)

verifier("C constantes : VERSION_FICHE 8L, VERSIONS_FICHE_REJEU 8L (#541), REPRESENTATION_TABLE « tablexp table 1 », PARAMETRES_CLE_TABLE « etapes/positionnement/table_reference » (#167), « etapes/coherence_regularite/tables_reference » (#144), « etapes/validation/table_reference » (#4), « etapes/comparaison/table » (#524), TABLES_EMBARQUEES liste nommée par les noms déclarés (ADR 0018, point 1.2)",
         identical(tablexp:::VERSION_FICHE, 8L) && identical(tablexp:::VERSIONS_FICHE_REJEU, 8L) &&
           identical(tablexp:::REPRESENTATION_TABLE, "tablexp table 1") &&
           identical(tablexp:::PARAMETRES_CLE_TABLE,
                     c("etapes/positionnement/table_reference", "etapes/coherence_regularite/tables_reference",
                       "etapes/validation/table_reference", "etapes/comparaison/table")) &&
           identical(names(tablexp:::TABLES_EMBARQUEES), tablexp:::DECLARATIONS_TABLES_EMBARQUEES$nom))
verifier("C constantes : tables_reference après empreintes dans ORDRE_CHAMPS_FICHE et dans BLOCS_LECTURE_FICHE$rejeu ; fiche/tables_reference après fiche/provenance_mention dans la section donnees_recues", {
  o <- tablexp:::ORDRE_CHAMPS_FICHE; b <- tablexp:::BLOCS_LECTURE_FICHE$rejeu; s <- tablexp:::SECTIONS_RAPPORT
  r <- s$racines[[match("donnees_recues", s$section)]]
  identical(match("tables_reference", o), match("empreintes", o) + 1L) &&
    identical(match("tables_reference", b), match("empreintes", b) + 1L) &&
    identical(match("fiche/tables_reference", r), match("fiche/provenance_mention", r) + 1L)
})
verifier("C fiche sans table : champ tables_reference présent, NULL, après empreintes ; version_fiche 6L", {
  n <- names(X$fiche)
  "tables_reference" %in% n && is.null(X$fiche$tables_reference) &&
    identical(match("tables_reference", n), match("empreintes", n) + 1L) && identical(X$fiche$version_fiche, 8L)
})
T_SYNTH <- table_reference(transform(TR, qx = TR$qx * 2), "gm", "synthetique", "loi de test",
                           parametres = list(A = 2e-4, ages = c(0L, 120L)))
PLAN_AB <- list(etapes = list(essai = list(cle = "a", cle2 = "b")))
CLES_AB <- c("etapes/essai/cle", "etapes/essai/cle2")
CHAMP_AB <- controler_tables_reference(list(b = T1, a = T_SYNTH), PLAN_AB, CLES_AB)
verifier("C élément de fiche : list(b = importée, a = synthétique) -> clés a, b ; sept champs dans l'ordre ; parametres NULL hors synthetique ; empreinte de table", {
  identical(names(CHAMP_AB), c("a", "b")) &&
    all(vapply(CHAMP_AB, function(e) identical(names(e), CHAMPS_TABLE_FICHE), NA)) &&
    identical(CHAMPS_TABLE_FICHE, c("nom", "statut", "source", "forme_origine", "parametres", "representation", "empreinte")) &&
    identical(CHAMP_AB$a, list(nom = "gm", statut = "synthetique", source = "loi de test", forme_origine = "qx",
                               parametres = list(A = 2e-4, ages = c(0L, 120L)), representation = "tablexp table 1",
                               empreinte = empreinte_table(T_SYNTH))) &&
    identical(CHAMP_AB$b, element_table_fiche(T1)) && "parametres" %in% names(CHAMP_AB$b) && is.null(CHAMP_AB$b$parametres)
})
FICHE_AB <- X$fiche; FICHE_AB["tables_reference"] <- list(CHAMP_AB)
verifier("C aller-retour lire_fiche(ecrire_fiche()) identical() avec deux tables (importée, synthétique à paramètres)",
         identical(lire_fiche(ecrire_fiche(FICHE_AB)), FICHE_AB))
verifier("C empreinte du résultat : changée par le champ tables_reference (dans son périmètre)", {
  y <- X; y$fiche <- FICHE_AB
  !identical(tablexp:::empreinte_resultat(y), X$fiche$empreintes$resultat) &&
    identical(tablexp:::empreinte_resultat(X), X$fiche$empreintes$resultat)
})

# --- D. Entrée de construire_table() (contrôle 1.3) ------------------------------

verifier("D signatures : construire_table(donnees, roles, plan, provenance = NULL, tables_reference = NULL), rejouer_fiche(donnees, fiche, tables_reference = NULL, construction = NULL), table_embarquee(nom)",
         identical(names(formals(construire_table)), c("donnees", "roles", "plan", "provenance", "tables_reference")) &&
           is.null(formals(construire_table)$tables_reference) &&
           identical(names(formals(rejouer_fiche)), c("donnees", "fiche", "tables_reference", "construction")) &&
           is.null(formals(rejouer_fiche)$tables_reference) &&
           identical(names(formals(table_embarquee)), "nom") && "table_embarquee" %in% getNamespaceExports("tablexp"))
verifier("D NULL et list() : même objet qu'un appel sans l'argument (identité exacte, hors execution)",
         identical(sans_execution(construire_table(BASE, ROLES, PLAN, tables_reference = NULL)), sans_execution(X)) &&
           identical(sans_execution(construire_table(BASE, ROLES, PLAN, tables_reference = list())), sans_execution(X)))

nom_bytes <- local({ b <- "t\xff"; Encoding(b) <- "bytes"; b })
ATTENDU_ARG <- "NULL ou liste nommée d'objets table_reference"
CLASSES_TR <- c("table_reference", "data.frame")
CAS_MAL_FORMEES <- list(
  list("data.frame seul (objet table_reference hors liste)", T1,
       "list de longueur 3, attribut(s) class, row.names, nom, statut, source, forme_origine", ATTENDU_ARG,
       "reçu : objet de classe table_reference/data.frame (type list, longueur 3)"),
  list("liste sans noms", list(T1), "list de longueur 1", ATTENDU_ARG, "reçu : objet de classe list (type list, longueur 1)"),
  list("nom en double", list(a = T1, a = T1), "list de longueur 2, noms en double : a", ATTENDU_ARG, "longueur 2"),
  list("nom vide", structure(list(T1), names = ""), "list de longueur 1, noms incomplets", ATTENDU_ARG, "liste nommée"),
  list("nom NA", structure(list(T1), names = NA_character_), "list de longueur 1, noms incomplets", ATTENDU_ARG,
       "liste nommée"),
  list("nom d'encodage bytes", structure(list(T1), names = nom_bytes),
       "list de longueur 1, nom(s) d'encodage bytes (n° 1 : <chaîne d'encodage bytes>)", ATTENDU_ARG, "liste nommée"),
  list("attribut en trop", structure(list(a = T1), x = 1), "list de longueur 1, attribut(s) x", ATTENDU_ARG,
       "sans autre attribut que ses noms"),
  list("data.frame simple", list(a = as.data.frame(T1)), "data.frame", CLASSES_TR,
       "Table de clé « a » : objet de classe data.frame au lieu de table_reference."),
  list("t[3:1, ]", list(a = T1[3:1, ]), "objet reçu", "objet reconstruit par table_reference()",
       "Table de clé « a » : objet modifié après table_reference()."),
  list("q_x porté à 2", list(a = within(T1, qx[1L] <- 2)), "table_qx_hors_bornes", "aucun refus",
       "refusé par table_reference() (motif table_qx_hors_bornes)"),
  # Nom et source d'encodage bytes (#158), nom et valeur de paramètre d'encodage
  # bytes (#256) : refusés par le constructeur, donc par la reconstruction du
  # contrôle (b), avant l'écriture de la fiche (un paramètre bytes était refusé
  # à l'écriture, chaine_codage_bytes, avant #256 ; ici l'objet valide reçoit,
  # après coup, des paramètres que le constructeur refuse).
  list("nom de table d'encodage bytes", list(a = structure(T1, nom = nom_bytes)), "table_nom_manquant",
       "aucun refus", "refusé par table_reference() (motif table_nom_manquant)"),
  list("source de table d'encodage bytes", list(a = structure(T1, source = nom_bytes)), "table_source_manquante",
       "aucun refus", "refusé par table_reference() (motif table_source_manquante)"),
  list("nom de paramètre d'encodage bytes",
       list(a = structure(table_reference(TR, "s", "synthetique", "x", parametres = list(p = 1)),
                          parametres = structure(list(1), names = nom_bytes))),
       "table_parametres_manquants", "aucun refus", "refusé par table_reference() (motif table_parametres_manquants)"),
  list("valeur de paramètre d'encodage bytes",
       list(a = structure(table_reference(TR, "s", "synthetique", "x", parametres = list(p = 1)),
                          parametres = list(p = nom_bytes))),
       "table_parametres_manquants", "aucun refus", "refusé par table_reference() (motif table_parametres_manquants)"),
  # Vecteur atomique classé table_reference, noms de colonnes exacts (#253) : pas une liste, donc
  # aucune garde de cohérence des colonnes ; la reconstruction le refuse faute de nom.
  list("vecteur atomique classé table_reference aux noms age, sexe, qx",
       list(a = structure(c(1, 2, 3), names = c("age", "sexe", "qx"), class = c("table_reference", "data.frame"))),
       "table_nom_manquant", "aucun refus", "refusé par table_reference() (motif table_nom_manquant)"),
  # Forme des paramètres (#397) : une fonction, une date ou un autre élément qui n'est pas
  # un vecteur atomique nu est refusé par le constructeur, donc par la reconstruction du
  # contrôle (b), avant l'écriture de la fiche (avant #397, la fonction était refusée à
  # l'écriture, serialisation_impossible, a/parametres/f ; la date, relue différente) ;
  # ici l'objet valide reçoit, après coup, des paramètres que le constructeur refuse.
  list("fonction dans parametres",
       list(a = structure(table_reference(TR, "s", "synthetique", "x", parametres = list(p = 1)), parametres = list(f = identity))),
       "table_parametres_manquants", "aucun refus", "refusé par table_reference() (motif table_parametres_manquants)"),
  list("date dans parametres",
       list(a = structure(table_reference(TR, "s", "synthetique", "x", parametres = list(p = 1)),
                          parametres = list(d = structure(1L, class = "Date")))),
       "table_parametres_manquants", "aucun refus", "refusé par table_reference() (motif table_parametres_manquants)"))
for (cas in CAS_MAL_FORMEES)
  verifier(sprintf("D tables_reference_mal_formees, %s : module construire_table, details$lu et $attendu, message", cas[[1L]]),
           controle_refus(refus_de(construire_table(BASE, ROLES, PLAN, tables_reference = cas[[2L]])),
                          "construire_table", "tables_reference_mal_formees", cas[[3L]], cas[[4L]],
                          c(cas[[5L]], if (identical(cas[[4L]], ATTENDU_ARG)) "(ADR 0015, point 1.1)"
                                       else "doit être l'objet rendu par table_reference(), sans modification")))
# Liste des colonnes plus courte que ses noms (#365, F344) : sous une classe dont
# length() rend 1, `[.data.frame` rend une liste d'un élément munie des trois
# noms, puis reclassée table_reference. Refusée sous le texte « objet modifié
# après table_reference() », details$lu « data.frame nu non reconstructible »
# (figé ici ; texte inchangé par #253, qui lit cette règle par
# etat_table_reference()). Un sous-processus : l'objet se fabrique sous une
# méthode length.k355 que le processus de test ne porte pas, et la lecture d'une
# colonne d'un tel objet arrête R sur l'état antérieur du simulateur (#365).
local({
  entree <- tempfile("t253_", fileext = ".rds"); sortie <- tempfile("t253_", fileext = ".rds"); script <- tempfile("t253_", fileext = ".R")
  on.exit(unlink(c(entree, sortie, script)))
  saveRDS(list(base = BASE, roles = ROLES, plan = PLAN), entree)
  writeLines(c(
    "a <- commandArgs(TRUE)",
    sprintf("suppressPackageStartupMessages(library(tablexp, lib.loc = %s))", deparse(.harnais$bibliotheque)),
    "length.k355 <- function(x) 1L",
    "e <- readRDS(a[1L])",
    "TRI <- data.frame(age = 0:2, sexe = 'H', qx = c(.01, .02, .03))",
    "x <- structure(TRI, class = c('k355', 'data.frame'))[-2L, , drop = FALSE]; class(x) <- c('table_reference', 'data.frame')",
    "r <- tryCatch(construire_table(e$base, e$roles, e$plan, tables_reference = list(a = x)), refus_tablexp = function(c) c,",
    "              error = function(c) c)",
    "saveRDS(list(classe = class(r), module = r$module, motif = r$motif, message = conditionMessage(r), details = r$details), a[2L])"),
    script)
  p <- executer_rscript(script, c(shQuote(entree), shQuote(sortie)))
  verifier("D tables_reference_mal_formees, liste de 1 colonne pour 3 noms (classe table_reference) : refus du module construire_table, message et details exacts, une ligne UTF-8, sous-processus", {
    if (!file.exists(sortie)) sprintf("aucun résultat : code de sortie %d (%s)", p$statut, paste(utils::tail(p$sortie, 3L), collapse = " | "))
    else {
      x <- readRDS(sortie)
      attendu <- paste0("Table de clé « a » : objet modifié après table_reference(). Chaque élément de « tables_reference » doit être ",
                        "l'objet rendu par table_reference(), sans modification (classe, attributs, ordre canonique des lignes, ",
                        "valeurs contrôlées), et ses métadonnées doivent s'écrire dans la fiche.")
      if (!"refus_tablexp" %in% x$classe) sprintf("condition %s : %s", paste(x$classe, collapse = "/"), paste(x$message, collapse = ""))
      else if (!identical(x$module, "construire_table") || !identical(x$motif, "tables_reference_mal_formees")) sprintf("%s / %s", x$module, x$motif)
      else if (!identical(x$message, attendu)) paste("message :", x$message)
      else if (grepl("[\n\v\f]", x$message) || !validUTF8(x$message) || !identical(Encoding(x$message), "UTF-8")) "message sur plusieurs lignes ou non marqué UTF-8"
      else if (!identical(x$details, list(cle = "a", lu = "data.frame nu non reconstructible", attendu = "colonnes de table_reference()",
                                          motif_constructeur = NA_character_, chemin = NA_character_)))
        paste("details :", paste(deparse(x$details), collapse = " "))
      else TRUE
    }
  })
})
# Clé non écrivable dans la fiche (audit de #73, m2) : message de l'argument
# inchangé, clé en cause et motif de l'écrivain dans les details seulement.
verifier("D tables_reference_mal_formees, clé aux octets non UTF-8 : details$cle, $chemin et $motif_ecriture (chaine_non_utf8), message de l'argument", {
  # Marquée UTF-8 (octets invalides) : même motif sous toute locale (une
  # chaîne `unknown` serait chaine_codage_indetermine sous C).
  k <- rawToChar(as.raw(c(0x74, 0xff))); Encoding(k) <- "UTF-8"
  r <- refus_de(controler_forme_tables(stats::setNames(list(T1, T1), c("a", k))))
  ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees",
                       contient = "reçu : objet de classe list (type list, longueur 2).")
  if (!isTRUE(ok)) ok else identical(r$details$cle, k) && identical(r$details$chemin, "tables_reference/@noms") &&
    identical(r$details$motif_ecriture, "chaine_non_utf8") && !grepl("chaine_non_utf8", conditionMessage(r), fixed = TRUE)
})
verifier("D tables_reference_mal_formees sous LC_ALL=C, clé non ASCII d'encodage indéterminé : details$motif_ecriture chaine_codage_indetermine (sous-processus)", {
  f <- tempfile(fileext = ".R"); on.exit(unlink(f))
  writeLines(c(
    'suppressMessages(library(tablexp, lib.loc = Sys.getenv("TABLEXP_BIBLIOTHEQUE")))',
    't1 <- table_reference(data.frame(age = 60:61, sexe = "H", qx = c(0.01, 0.011)), "e", "importee", "s")',
    'k <- rawToChar(as.raw(c(0x74, 0xc3, 0xa9)))',
    'r <- tryCatch(tablexp:::controler_forme_tables(stats::setNames(list(t1), k)), refus_tablexp = function(e) e)',
    'cat("RESULTAT", Sys.getlocale("LC_CTYPE"), r$motif, r$details$motif_ecriture, identical(r$details$cle, k),',
    '    Encoding(conditionMessage(r)), "\\n")'), f)
  s <- executer_rscript(f, env = c("LC_ALL=C", "LANG=C"))
  l <- grep("^RESULTAT", s$sortie, value = TRUE)
  if (s$statut != 0L || length(l) != 1L) paste(s$sortie, collapse = " | ")
  else identical(l, "RESULTAT C tables_reference_mal_formees chaine_codage_indetermine TRUE UTF-8 ")
})
verifier("D tables_reference_mal_formees : motif du constructeur et chemin dans les details", {
  r1 <- refus_de(controler_forme_tables(list(a = within(T1, qx[1L] <- 2))))
  # r2 : fonction dans parametres, posée après coup (#397 : le constructeur la refuse, la
  # reconstruction (b) en hérite ; avant #397, refus de l'écrivain, chemin a/parametres/f,
  # motif du constructeur NA ; la branche « refus de l'écrivain » de l'étape (d), qu'aucune
  # table ne provoque plus par parametres (hors chaîne non ASCII d'encodage indéterminé
  # sous la locale C, #417, et hors chaîne marquée UTF-8 invalide, refus chaine_non_utf8
  # de l'écrivain), est éprouvée par injection, plus bas : le refus
  # chaine_codage_indetermine ci-dessus porte sur la clé, branche située avant la boucle).
  r2 <- refus_de(controler_forme_tables(list(a = structure(table_reference(TR, "s", "synthetique", "x", parametres = list(p = 1)),
                                                           parametres = list(f = identity)))))
  r3 <- refus_de(controler_forme_tables(list(a = structure(T1, nom = nom_bytes))))
  r4 <- refus_de(controler_forme_tables(list(a = structure(table_reference(TR, "s", "synthetique", "x", parametres = list(p = 1)),
                                                           parametres = structure(list(1), names = nom_bytes)))))
  identical(r1$details$cle, "a") && identical(r1$details$motif_constructeur, "table_qx_hors_bornes") &&
    identical(r2$details$chemin, NA_character_) && identical(r2$details$motif_constructeur, "table_parametres_manquants") &&
    identical(r3$details$motif_constructeur, "table_nom_manquant") && identical(r3$details$chemin, NA_character_) &&
    identical(r4$details$motif_constructeur, "table_parametres_manquants") && identical(r4$details$chemin, NA_character_) &&
    identical(names(r1$details), c("cle", "lu", "attendu", "motif_constructeur", "chemin"))
})
# Refus de lire_texte() à la relecture de l'élément de fiche (étape (d) de
# controler_forme_tables(), #165) : motif et chemin gardés dans les details et
# le message, comme à l'écriture. Aucune table réelle n'écrit un texte que
# lire_texte() refuse (les deux sont tenus d'accord par construction) : le refus
# est provoqué en remplaçant texte_objet() le temps de l'appel, par une version
# qui altère les octets écrits (ceux que lit lire_texte() et que relit le repli
# sur la ligne refusée sont ainsi les mêmes ; trace() sur lire_texte() n'altère
# que les premiers) ; le refus levé est celui, réel, de lire_texte(). Valeurs
# attendues calculées à la main sur le texte écrit :
#   ligne 2 : @noms ; ligne 8 : a/parametres/p<TAB>character<TAB>1<TAB>"pv" ;
#   ligne 10 : a/representation ; ligne 11 (dernière) : a/empreinte.
T_PARAM <- table_reference(TR, "s", "synthetique", "x", parametres = list(p = "pv"))
# refus_de(expr) avec texte_objet() remplacé par une version qui applique
# `alterer` aux octets de l'écriture de l'élément de fiche (première ligne de
# la fiche, sans argument supplémentaire), puis restauré (finally).
relecture_alteree <- function(alterer, expr) {
  ancienne <- get("texte_objet", envir = ns)
  unlockBinding("texte_objet", ns)
  assign("texte_objet", function(x, premiere, entete, ...) {
    o <- ancienne(x, premiere, entete, ...)
    if (identical(premiere, tablexp:::PREMIERE_LIGNE_FICHE) && !length(entete) && !length(list(...))) alterer(o) else o
  }, envir = ns)
  tryCatch(refus_de(expr), finally = { assign("texte_objet", ancienne, envir = ns); lockBinding("texte_objet", ns) })
}
remplacer_texte <- function(de, vers)
  function(octets) charToRaw(sub(de, vers, rawToChar(octets), fixed = TRUE, useBytes = TRUE))
lignes_texte <- function(octets) strsplit(rawToChar(octets), "\n", fixed = TRUE)[[1L]]
verifier("D tables_reference_mal_formees, métadonnée écrite et non relue (valeur sans guillemets) : motif du refus de relecture, chemin de la ligne refusée (details$chemin, message)", {
  r <- relecture_alteree(remplacer_texte('\t"pv"\n', "\tpv\n"),
                         construire_table(BASE, ROLES, PLAN, tables_reference = list(a = T_PARAM)))
  ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees", "texte_valeur_invalide",
                       "relecture du texte de fiche sans refus",
                       c("Table de clé « a » : métadonnée sans écriture exacte dans la fiche",
                         "(refus texte_valeur_invalide, a/parametres/p)"))
  if (!isTRUE(ok)) ok else identical(r$details$chemin, "a/parametres/p") && identical(r$details$cle, "a") &&
    identical(r$details$motif_constructeur, NA_character_) &&
    identical(names(r$details), c("cle", "lu", "attendu", "motif_constructeur", "chemin")) &&
    !grepl("relecture différente", conditionMessage(r), fixed = TRUE)
})
verifier("D tables_reference_mal_formees, métadonnée écrite et non relue (chemin inattendu) : chemin porté par le refus de relecture", {
  r <- relecture_alteree(remplacer_texte("a/parametres/p\t", "a/parametres/q\t"), controler_forme_tables(list(a = T_PARAM)))
  ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees", "texte_chemin_inattendu",
                       "relecture du texte de fiche sans refus", "(refus texte_chemin_inattendu, a/parametres/q)")
  if (!isTRUE(ok)) ok else identical(r$details$chemin, "a/parametres/q")
})
verifier("D tables_reference_mal_formees, relecture refusée en fin de texte (dernière ligne retirée) : chemin attendu (details$attendu), non la dernière ligne lue", {
  r <- relecture_alteree(function(o) { l <- lignes_texte(o); charToRaw(paste0(paste(l[-length(l)], collapse = "\n"), "\n")) },
                         controler_forme_tables(list(a = T_PARAM)))
  ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees", "texte_chemin_inattendu",
                       "relecture du texte de fiche sans refus", "(refus texte_chemin_inattendu, a/empreinte)")
  if (!isTRUE(ok)) ok else identical(r$details$chemin, "a/empreinte")
})
verifier("D tables_reference_mal_formees, relecture refusée sur une ligne dont le premier champ est vide (ligne commençant par une tabulation) : chemin NA, motif gardé", {
  r <- relecture_alteree(remplacer_texte("\na/parametres/p\t", "\n\ta/parametres/p\t"), controler_forme_tables(list(a = T_PARAM)))
  ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees", "texte_ligne_mal_formee",
                       "relecture du texte de fiche sans refus", "(refus texte_ligne_mal_formee, NA)")
  if (!isTRUE(ok)) ok else identical(r$details$chemin, NA_character_)
})
verifier("D tables_reference_mal_formees, relecture refusée sans LF final (refus avant découpage) : motif texte_sans_lf_final, chemin NA dans details et dans le message (#306)", {
  # Le dernier octet de l'écriture (le LF de la ligne 11, « a/empreinte ») est retiré.
  r <- relecture_alteree(function(o) o[-length(o)], controler_forme_tables(list(a = T_PARAM)))
  ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees", "texte_sans_lf_final",
                       "relecture du texte de fiche sans refus", "(refus texte_sans_lf_final, NA)")
  if (!isTRUE(ok)) ok else identical(r$details$chemin, NA_character_)
})
verifier("D tables_reference_mal_formees, relecture refusée sur une ligne qui n'est pas de l'UTF-8 valide : chemin NA, motif gardé", {
  # Octet 0xff dans le chemin d'une ligne du corps.
  r <- relecture_alteree(function(o) charToRaw(sub("a/parametres/p", "a/parametres/p\xff", rawToChar(o), fixed = TRUE, useBytes = TRUE)),
                         controler_forme_tables(list(a = T_PARAM)))
  ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees", "texte_utf8_invalide",
                       "relecture du texte de fiche sans refus", "(refus texte_utf8_invalide, NA)")
  if (!isTRUE(ok)) ok else identical(r$details$chemin, NA_character_)
})
verifier("D tables_reference_mal_formees, relecture refusée sur une valeur qui n'est pas de l'UTF-8 valide (refus avant découpage) : motif texte_utf8_invalide, chemin NA dans details et dans le message, non a/parametres/p (#318)", {
  # Octet 0xff dans la valeur « pv » de la ligne a/parametres/p : le chemin de
  # la ligne est, lui, de l'UTF-8 valide ; un chemin redéduit des octets serait
  # « a/parametres/p » (repli supprimé par #306), non NA.
  r <- relecture_alteree(remplacer_texte('\t"pv"\n', rawToChar(as.raw(c(0x09, 0x22, 0x70, 0x76, 0xff, 0x22, 0x0a)))),
                         controler_forme_tables(list(a = T_PARAM)))
  ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees", "texte_utf8_invalide",
                       "relecture du texte de fiche sans refus", "(refus texte_utf8_invalide, NA)")
  if (!isTRUE(ok)) ok else identical(r$details$chemin, NA_character_) && identical(r$details$cle, "a") &&
    !grepl("a/parametres/p", conditionMessage(r), fixed = TRUE)
})
verifier("D tables_reference_mal_formees, relecture refusée sur la première ligne ou sur un octet nul écrit : motif gardé, chemin NA, aucune erreur R", {
  r1 <- relecture_alteree(remplacer_texte("tablexp fiche 1", "tablexp fiche 2"), controler_forme_tables(list(a = T_PARAM)))
  # Octet nul dans le texte écrit (octet 20 : ligne 2, « @noms ») : rawToChar()
  # lèverait une erreur R, que le contrôle ne laisse pas masquer le refus.
  r2 <- tryCatch(relecture_alteree(function(o) { o[20L] <- as.raw(0L); o }, controler_forme_tables(list(a = T_PARAM))),
                 error = function(e) paste("erreur R :", conditionMessage(e)))
  ok1 <- controle_refus(r1, "construire_table", "tables_reference_mal_formees", "texte_version_inconnue",
                        "relecture du texte de fiche sans refus", "(refus texte_version_inconnue, NA)")
  ok2 <- if (is.character(r2)) r2 else
    controle_refus(r2, "construire_table", "tables_reference_mal_formees", "texte_octet_nul",
                   "relecture du texte de fiche sans refus", "(refus texte_octet_nul, NA)")
  if (!isTRUE(ok1)) ok1 else if (!isTRUE(ok2)) ok2 else if (!bindingIsLocked("texte_objet", ns))
    "texte_objet() non restauré" else
    identical(r1$details$chemin, NA_character_) && identical(r2$details$chemin, NA_character_)
})
verifier("D tables_reference_mal_formees, relecture refusée sur un CR dans le chemin (refus avant découpage) : chemin NA dans details et dans le message (#306)", {
  r <- relecture_alteree(remplacer_texte("a/parametres/p\t", "a/parametres/p\r\t"), controler_forme_tables(list(a = T_PARAM)))
  ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees", "texte_retour_chariot",
                       "relecture du texte de fiche sans refus", "(refus texte_retour_chariot, NA)")
  if (!isTRUE(ok)) ok else identical(r$details$chemin, NA_character_) && !grepl("\r", conditionMessage(r), fixed = TRUE)
})
verifier("D tables_reference_mal_formees, relecture refusée sur un CRLF en fin de ligne (refus avant découpage) : chemin NA (#306)", {
  r <- relecture_alteree(remplacer_texte('\t"pv"\n', '\t"pv"\r\n'), controler_forme_tables(list(a = T_PARAM)))
  ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees", "texte_retour_chariot",
                       "relecture du texte de fiche sans refus", "(refus texte_retour_chariot, NA)")
  if (!isTRUE(ok)) ok else identical(r$details$chemin, NA_character_)
})
# Chemin porté par lire_texte(), non redéduit des octets (#306 ; spécification
# d'actuary, M526, cellules R1 à R3). Valeurs attendues calculées à la main sur le
# texte écrit de l'élément de fiche : la ligne 3 est « a/@noms » ; l'insertion se
# fait après elle (la ligne insérée est la ligne 4).
inserer_apres <- function(i, ligne)
  function(octets) { l <- lignes_texte(octets); charToRaw(paste0(paste(append(l, ligne, i), collapse = "\n"), "\n")) }
cas_chemin <- list(
  list("R1 ligne « # » du corps (commentaire)", inserer_apres(3L, "#commentaire"), "texte_ligne_mal_formee", NA_character_),
  list("R2 ligne « # » du corps (#x, type et valeurs bien formés)", inserer_apres(3L, "#x\tcharacter\t1\t\"a\""),
       "texte_ligne_mal_formee", NA_character_),
  list("R3 ligne sans tabulation", inserer_apres(3L, "a/zz"), "texte_ligne_mal_formee", "a/zz"),
  list("R3 type inconnu", inserer_apres(3L, "a/zz\tchose\t1\ta"), "texte_type_inconnu", "a/zz"),
  list("R3 ligne 3 doublée", function(o) { l <- lignes_texte(o); charToRaw(paste0(paste(append(l, l[3L], 3L), collapse = "\n"), "\n")) },
       "texte_chemin_en_double", "a/@noms"),
  list("R3 première ligne remplacée", remplacer_texte("tablexp fiche 1", "tablexp fiche 2"), "texte_version_inconnue", NA_character_),
  list("R3 dernière ligne retirée (details$attendu)", function(o) { l <- lignes_texte(o); charToRaw(paste0(paste(l[-length(l)], collapse = "\n"), "\n")) },
       "texte_chemin_inattendu", "a/empreinte"),
  list("R3 premier champ vide", inserer_apres(3L, "\tcharacter\t1\t\"a\""), "texte_ligne_mal_formee", NA_character_),
  list("R8 « # » qui n'est pas en tête (x#)", inserer_apres(3L, "x#\tcharacter\t1\t\"a\""), "texte_chemin_inattendu", "x#"))
for (c_ in cas_chemin)
  verifier(sprintf("D tables_reference_mal_formees, relecture refusée, %s : motif %s, chemin %s dans details et dans le message (#306)",
                   c_[[1L]], c_[[3L]], if (is.na(c_[[4L]])) "NA" else c_[[4L]]), {
    r <- relecture_alteree(c_[[2L]], controler_forme_tables(list(a = T_PARAM)))
    ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees", c_[[3L]], "relecture du texte de fiche sans refus",
                         sprintf("(refus %s, %s)", c_[[3L]], if (is.na(c_[[4L]])) "NA" else c_[[4L]]))
    if (!isTRUE(ok)) ok else identical(r$details$chemin, c_[[4L]])
  })
# Branche « refus de l'écrivain » de l'étape (d) (refus de texte_objet() à l'écriture de
# l'élément de fiche) : depuis #397 et #417, aucune table construite par table_reference()
# dans la même session ne la provoque (constat de test, non preuve ; une fonction dans
# parametres comme une chaîne que l'écrivain refuserait sont refusées plus tôt). Elle reste
# gardée, et éprouvée par injection, sur le modèle de relecture_alteree() : texte_objet()
# remplacé le temps de l'appel par une version qui lève le refus donné pour l'écriture de
# l'élément de fiche, restauré (finally) ; le refus levé est celui de controler_forme_tables().
ecriture_refusee <- function(refus_injecte, expr) {
  ancienne <- get("texte_objet", envir = ns)
  unlockBinding("texte_objet", ns)
  assign("texte_objet", function(x, premiere, entete, ...) {
    if (identical(premiere, tablexp:::PREMIERE_LIGNE_FICHE) && !length(entete) && !length(list(...))) stop(refus_injecte)
    ancienne(x, premiere, entete, ...)
  }, envir = ns)
  tryCatch(refus_de(expr), finally = { assign("texte_objet", ancienne, envir = ns); lockBinding("texte_objet", ns) })
}
CAS_ECRIVAIN <- list(
  list("chemin dans details", list(chemin = "a/parametres/p"), "a/parametres/p"),
  list("role dans details (pas de chemin)", list(role = "a/role"), "a/role"),
  list("ni chemin ni role", list(), NA_character_),
  list("chemin de longueur 2", list(chemin = c("a", "b")), NA_character_))
for (c_ in CAS_ECRIVAIN)
  verifier(sprintf("D tables_reference_mal_formees, refus de l'écrivain (injecté), %s : motif serialisation_impossible, details$lu, $attendu et $chemin, message (étape (d))", c_[[1L]]), {
    r <- ecriture_refusee(tablexp:::refus_tablexp("rapport", "serialisation_impossible", "refus injecté", c_[[2L]]),
                          controler_forme_tables(list(a = T_PARAM)))
    ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees", "serialisation_impossible",
                         tablexp:::texte_moteur("écriture du texte de fiche sans refus"),
                         sprintf("métadonnée sans écriture exacte dans la fiche (refus serialisation_impossible, %s)",
                                 if (is.na(c_[[3L]])) "NA" else c_[[3L]]))
    if (!isTRUE(ok)) ok else identical(r$details$chemin, c_[[3L]]) && identical(r$details$cle, "a")
  })
verifier("D tables_reference_mal_formees, refus de l'écrivain injecté : texte_objet() restauré, table acceptée ensuite", {
  ecriture_refusee(tablexp:::refus_tablexp("rapport", "serialisation_impossible", "x", list()), controler_forme_tables(list(a = T_PARAM)))
  f <- controler_forme_tables(list(a = T_PARAM))
  identical(f$tables$a, T_PARAM) && bindingIsLocked("texte_objet", ns)
})
# Branche « relecture différente » de l'étape (d) : aucune forme de paramètres admise par
# table_reference() n'y mène depuis #397 (avant, une date, stockée en entier, relue
# différente) ; elle reste gardée, et éprouvée ici en altérant, dans les octets écrits, la
# valeur « pv » du paramètre en « pw » (texte valide, relu sans refus, différent).
verifier("D tables_reference_mal_formees, relecture sans refus mais différente (valeur de paramètre altérée dans les octets écrits) : motif « relecture différente » inchangé, chemin NA", {
  r <- relecture_alteree(remplacer_texte('"pv"', '"pw"'), controler_forme_tables(list(a = T_PARAM)))
  ok <- controle_refus(r, "construire_table", "tables_reference_mal_formees", tablexp:::texte_moteur("élément relu différent"),
                       tablexp:::texte_moteur("élément relu identical() à l'élément écrit"),
                       "métadonnée sans écriture exacte dans la fiche (relecture différente)")
  if (!isTRUE(ok)) ok else identical(r$details$chemin, NA_character_)
})
# Propriété (#397) : chaque forme de paramètres admise par table_reference() (G1 à G3 :
# valeurs licites comprises, et les trois lois du package) passe l'étape (d) de
# controler_forme_tables() sans écart : l'élément de fiche s'écrit, se relit, et la relecture
# est identical() à l'écriture. Chaînes non ASCII marquées par Encoding() (une chaîne non
# marquée est refusée sous la locale C par table_reference(), #417 : voir en fin de fichier).
local({
  nom_u <- "d\xc3\xa9c"; Encoding(nom_u) <- "UTF-8"
  nom_l <- "f\xe9"; Encoding(nom_l) <- "latin1"
  formes <- list(
    list("NA de chaque type", list(a = NA, b = NA_integer_, c = NA_real_, d = NA_character_)),
    list("NaN, Inf, -Inf", list(a = NaN, b = Inf, c = -Inf)),
    list("-0", list(a = -0)),
    list("vecteur nommé", list(a = c(H = 1.1, F = 0.9), b = c(u = "x"))),
    list("vecteur nommé à noms NA et vides", list(a = structure(c(1, 2), names = c("u", NA)), b = structure(c(1, 2), names = c("u", "")))),
    list("vecteurs non nommés de longueur 0", list(a = integer(0), b = character(0), c = logical(0), d = double(0))),
    list("quatre types, grands et petits", list(a = TRUE, b = .Machine$integer.max, c = c(1e308, 5e-324), d = c("a\nb", "q\"u\\o", ""))),
    list("noms de paramètre : « / », espace, UTF-8, latin-1", stats::setNames(list(1, 2, 3, 4), c("a/b", "c d", nom_u, nom_l))),
    list("chaînes UTF-8 et latin-1 mêlées", list(a = c(nom_u, nom_l))),
    list("noms de vecteur non ASCII", list(a = stats::setNames(c(1, 2), c(nom_u, nom_l)))),
    list("longs vecteurs", list(a = as.numeric(1:1000), b = rep(c(TRUE, NA), 500L))),
    list("loi de Gompertz-Makeham du package", attr(tablexp:::table_gompertz_makeham(2e-4, 3e-5, 1.1, 0:120), "parametres")),
    list("loi logistique du package", attr(tablexp:::table_logistique(1e-4, 1e-5, 0.1, 0:120), "parametres")),
    list("loi constante du package (q entier)", attr(tablexp:::table_constante(1L, 0:120, "c"), "parametres")))
  for (k in formes)
    verifier(sprintf("D propriété #397 : paramètres, %s : admis par table_reference(), écrits puis relus sans écart par controler_forme_tables()", k[[1L]]), {
      y <- tryCatch(table_reference(TR, "s", "synthetique", "x", parametres = k[[2L]]), error = function(e) e)
      if (!inherits(y, "table_reference")) paste("refus de table_reference() :", conditionMessage(y))
      else {
        f <- tryCatch(controler_forme_tables(list(a = y)), error = function(e) e)
        if (inherits(f, "error")) paste("étape (d) :", conditionMessage(f))
        else identical(f$tables$a, y) && identical(f$champ$a$parametres, k[[2L]])
      }
    })
  # Formes que l'étape (d) refuse ou relit autrement (pairlist, marque S4, fonction, date, liste
  # imbriquée) : table_reference() ne les admet pas, aucune n'atteint donc l'étape (d).
  refusees <- list(
    list("pairlist (parametres)", as.pairlist(list(a = 1))),
    list("pairlist (élément)", list(a = as.pairlist(list(1)))),
    list("marque S4 (parametres)", asS4(list(a = 1))),
    list("marque S4 (élément)", list(a = asS4(1))),
    list("fonction", list(a = identity)),
    list("date", list(a = structure(19000L, class = "Date"))),
    list("liste imbriquée", list(a = list(1))))
  for (k in refusees)
    verifier(sprintf("D propriété #397 : paramètres, %s : refusés par table_reference() (motif table_parametres_manquants), jamais écrits dans la fiche", k[[1L]]),
             identical(refus_de(table_reference(TR, "s", "synthetique", "x", parametres = k[[2L]]))$motif, "table_parametres_manquants"))
  verifier("D propriété #397 : les trois lois du package construites avec leurs paramètres, objets passant l'étape (d)",
           all(vapply(list(tablexp:::table_gompertz_makeham(2e-4, 3e-5, 1.1, 0:120), tablexp:::table_logistique(1e-4, 1e-5, 0.1, 0:120),
                           tablexp:::table_constante(0.01, 0:120, "constante")),
                      function(t) is.null(refus_de(controler_forme_tables(list(a = t)))), NA)))
})
verifier("D tables_reference_mal_formees : relecture non altérée, table acceptée (texte_objet() restauré)", {
  f <- controler_forme_tables(list(a = T_PARAM))
  identical(f$tables$a, T_PARAM) && identical(names(f$champ), "a")
})
verifier("D tables_reference_mal_formees : éléments contrôlés dans l'ordre des clés triées par octets (« B » avant « a »)", {
  r <- refus_de(controler_forme_tables(list(a = 1, B = 2)))
  identical(r$details$cle, "B")
})
verifier("D table_reference_inattendue de bout en bout (plan sans étape validation : toute table reçue est inattendue), préparation non appelée", {
  n <- compter_appels(construire_table(BASE, ROLES, PLAN, tables_reference = list(t1 = T1)))
  ok <- controle_refus(refus_de(construire_table(BASE, ROLES, PLAN, tables_reference = list(t1 = T1))),
                       "construire_table", "table_reference_inattendue", "t1", character(0),
                       c("Table(s) de clé « t1 » reçue(s)", "(clés citées : aucune)"))
  if (isTRUE(ok) && n[["preparer_donnees"]] != 0L) "preparer_donnees() appelée" else ok
})

# Injection (M247) : un plan minimal qui cite la clé t1 par le paramètre
# etapes/essai/cle.
PLAN_T1 <- list(etapes = list(essai = list(cle = "t1")))
CLE_ESSAI <- "etapes/essai/cle"
# Contenu injecté (forme de TABLES_EMBARQUEES, ADR 0018, point 1.4) : une
# table en l_x, construite par table_du_catalogue() ; la discordante change
# un l_x d'une unité.
contenu_e <- function(lx = c(1000, 990, 979, 967)) list(TABLE_E = list(identifiant = "table_e", sexe = "H", format = 1L,
  lignes = c("age,lx", paste0(60:63, ",", lx))))
CAT_E <- contenu_e()
CAT_VIDE <- structure(list(), names = character(0))
T_EMB <- tablexp:::table_du_catalogue("TABLE_E", CAT_E)
verifier("D injection : table citée et reçue -> élément de fiche rendu", {
  r <- controler_tables_reference(list(t1 = T1), PLAN_T1, CLE_ESSAI)
  identical(r, list(t1 = element_table_fiche(T1)))
})
verifier("D injection : table_reference_absente (argument NULL), paramètre cité",
         controle_refus(refus_de(controler_tables_reference(NULL, PLAN_T1, CLE_ESSAI)), "construire_table",
                        "table_reference_absente", character(0), "t1",
                        c("Le plan cite la table de clé « t1 » (paramètre etapes/essai/cle)", "ne porte aucune table (NULL)",
                          "ne cherche aucune table par son nom")))
verifier("D injection : table_reference_absente (autre clé reçue), clés reçues citées",
         controle_refus(refus_de(controler_tables_reference(list(t2 = T1), PLAN_T1, CLE_ESSAI)), "construire_table",
                        "table_reference_absente", "t2", "t1", "ne porte pas cette clé (clés reçues : « t2 »)"))
verifier("D injection : table_reference_inattendue (clé t2 en trop), clés citées",
         controle_refus(refus_de(controler_tables_reference(list(t1 = T1, t2 = T1), PLAN_T1, CLE_ESSAI)),
                        "construire_table", "table_reference_inattendue", "t2", "t1", "(clés citées : « t1 »)"))
verifier("D injection : clé citée par deux paramètres, admise",
         identical(names(controler_tables_reference(list(t1 = T1), list(etapes = list(essai = list(cle = "t1", cle2 = "t1"))),
                                                    CLES_AB)), "t1"))
verifier("D injection : table embarquee, catalogue vide -> table_embarquee_absente",
         controle_refus(refus_de(controler_tables_reference(list(t1 = T_EMB), PLAN_T1, CLE_ESSAI, CAT_VIDE)), "construire_table",
                        "table_embarquee_absente", "TABLE_E", character(0),
                        c("de statut « embarquee » et de nom « TABLE_E »", "(tables embarquées : aucune)")))
verifier("D injection : table embarquee égale à celle du catalogue -> admise",
         identical(controler_tables_reference(list(t1 = T_EMB), PLAN_T1, CLE_ESSAI, CAT_E),
                   list(t1 = element_table_fiche(T_EMB))))
verifier("D injection : table embarquee discordante (un l_x changé d'une unité au catalogue) -> table_embarquee_discordante, empreintes en details", {
  cat_ <- contenu_e(c(1000, 991, 979, 967))
  e_cat <- empreinte_table(tablexp:::table_du_catalogue("TABLE_E", cat_))
  controle_refus(refus_de(controler_tables_reference(list(t1 = T_EMB), PLAN_T1, CLE_ESSAI, cat_)), "construire_table",
                 "table_embarquee_discordante", empreinte_table(T_EMB), e_cat,
                 c("Obtenir la table par table_embarquee()", e_cat))
})
# Métadonnées d'une table embarquée reçue (revue finale de B21, constat 1) :
# source et forme d'origine, reprises dans la fiche, sont celles du catalogue.
# Les tables forgées ont les valeurs de T_EMB, donc son empreinte de table :
# seule la comparaison des métadonnées peut les refuser (contre-test ci-dessous).
forgee_e <- function(source = attr(T_EMB, "source", exact = TRUE), forme = "lx")
  table_reference(data.frame(age = T_EMB$age, sexe = T_EMB$sexe, qx = T_EMB$qx), "TABLE_E", "embarquee", source,
                  forme_origine = forme)
verifier("D injection : table embarquee forgée de même nom et de même empreinte, source ou forme d'origine différente -> table_embarquee_discordante nommant le champ, lu et attendu en details", {
  src <- attr(T_EMB, "source", exact = TRUE)
  cas <- list(source = list(forgee_e("ma source"), "source", "ma source", src),
              forme = list(forgee_e(forme = "qx"), "forme_origine", "qx", "lx"))
  res <- lapply(cas, function(c_) {
    r <- refus_de(controler_tables_reference(list(t1 = c_[[1L]]), PLAN_T1, CLE_ESSAI, CAT_E))
    ok <- controle_refus(r, "construire_table", "table_embarquee_discordante", c_[[3L]], c_[[4L]],
                         c(sprintf("« %s » : « %s » reçu, « %s » au catalogue", c_[[2L]], c_[[3L]], c_[[4L]]),
                           "Obtenir la table par table_embarquee()",
                           "champ de la fiche différent de celui de la table de ce nom embarquée dans le package installé",
                           "(source, forme d'origine, paramètres, empreinte de table)", "sous un autre nom."))
    if (isTRUE(ok) && !(identical(r$details$champ, c_[[2L]]) && identical(r$details$cle, "t1"))) "details$champ ou $cle" else ok
  })
  if (all(vapply(res, isTRUE, NA))) TRUE else res[!vapply(res, isTRUE, NA)]
})
verifier("D injection : table embarquee forgée aux deux métadonnées fausses -> un refus, les deux champs en details dans l'ordre de la fiche, aucun remplacement par la table du catalogue", {
  r <- refus_de(controler_tables_reference(list(t1 = forgee_e("ma source", "qx")), PLAN_T1, CLE_ESSAI, CAT_E))
  ok <- controle_refus(r, "construire_table", "table_embarquee_discordante",
                       c("ma source", "qx"), c(attr(T_EMB, "source", exact = TRUE), "lx"),
                       c("champs de la fiche différents de ceux de la table de ce nom embarquée dans le package installé",
                         "« source » : « ma source » reçu", " ; « forme_origine » : « qx » reçu, « lx » au catalogue)"))
  if (isTRUE(ok) && !identical(r$details$champ, c("source", "forme_origine"))) "details$champ" else ok
})
verifier("D injection : table embarquee discordante par l'empreinte seule -> details$champ = empreinte", {
  r <- refus_de(controler_tables_reference(list(t1 = T_EMB), PLAN_T1, CLE_ESSAI, contenu_e(c(1000, 991, 979, 967))))
  identical(r$details$champ, "empreinte") && grepl("« empreinte » : « ", conditionMessage(r), fixed = TRUE) &&
    grepl("champ de la fiche différent de celui de la table", conditionMessage(r), fixed = TRUE)
})
verifier("contre-test : les tables forgées ont l'empreinte de table de T_EMB (la comparaison des empreintes seule les admettait) ; T_EMB intacte est admise", {
  identical(c(a = identical(empreinte_table(forgee_e("ma source")), empreinte_table(T_EMB)),
              b = identical(empreinte_table(forgee_e(forme = "qx")), empreinte_table(T_EMB)),
              c = !identical(element_table_fiche(forgee_e("ma source")), element_table_fiche(T_EMB)),
              d = identical(controler_tables_reference(list(t1 = T_EMB), PLAN_T1, CLE_ESSAI, CAT_E),
                            list(t1 = element_table_fiche(T_EMB)))),
            c(a = TRUE, b = TRUE, c = TRUE, d = TRUE))
})
# Axe temporel (#393, témoin de l'audit léger, C2) : catalogue injecté au
# format 2 à une seule génération (comme TGF05), table reçue sans colonne
# generation, de mêmes age, sexe, qx et métadonnées : les empreintes de table
# diffèrent (l'axe y entre, ADR 0019, point 3), la comparaison des colonnes
# d'ecarts_table_catalogue() rend donc l'écart « empreinte » (noms de colonnes
# comparés avant les valeurs).
verifier("D injection : catalogue au format 2 à une génération, table reçue sans colonne generation (mêmes age, sexe, qx, métadonnées) -> table_embarquee_discordante, details$champ = empreinte", {
  cat_g <- list(TABLE_G = list(identifiant = "table_g", sexe = "F", format = 2L,
                               lignes = c("age,1950", paste0(60:63, ",", c(1000, 990, 979, 967)))))
  t_g <- tablexp:::table_du_catalogue("TABLE_G", cat_g)
  recue <- table_reference(data.frame(age = t_g$age, sexe = t_g$sexe, qx = t_g$qx, stringsAsFactors = FALSE), "TABLE_G",
                           "embarquee", attr(t_g, "source", exact = TRUE), forme_origine = "lx")
  r <- refus_de(controler_tables_reference(list(t1 = recue), PLAN_T1, CLE_ESSAI, cat_g))
  identical(c(axe_catalogue = "generation" %in% names(t_g), axe_recue = "generation" %in% names(recue),
              memes_valeurs = identical(list(recue$age, recue$sexe, recue$qx), list(t_g$age, t_g$sexe, t_g$qx)),
              empreintes_differentes = !identical(empreinte_table(recue), empreinte_table(t_g))),
            c(axe_catalogue = TRUE, axe_recue = FALSE, memes_valeurs = TRUE, empreintes_differentes = TRUE)) &&
    isTRUE(controle_refus(r, "construire_table", "table_embarquee_discordante", empreinte_table(recue), empreinte_table(t_g))) &&
    identical(r$details$champ, "empreinte")
})
verifier("catalogue installé : TD 88-90 du package admise ; la même table de source « ma source » ou de forme qx est refusée table_embarquee_discordante", if (!"TD 88-90" %in% NOMS_EMBARQUEES) "TD 88-90 absente du catalogue installé" else {
  td <- table_embarquee("TD 88-90")
  forge <- function(...) table_reference(data.frame(age = td$age, sexe = td$sexe, qx = td$qx), "TD 88-90", "embarquee", ...)
  motif <- function(t) { r <- refus_de(controler_tables_reference(list(t1 = t), PLAN_T1, CLE_ESSAI)); if (is.null(r)) "admise" else r$motif }
  identical(c(motif(td), motif(forge("ma source", forme_origine = "lx")),
              motif(forge(attr(td, "source", exact = TRUE), forme_origine = "qx"))),
            c("admise", "table_embarquee_discordante", "table_embarquee_discordante"))
})
verifier("D injection : table embarquee dont le contenu au catalogue est refusé (l_x non décroissants) -> refus table_lx_non_decroissants de table_reference(), sans enveloppe (ADR 0018, point 7.2)", {
  r <- refus_de(controler_tables_reference(list(t1 = T_EMB), PLAN_T1, CLE_ESSAI, contenu_e(c(1000, 990, 995, 967))))
  ok <- controle_refus(r, "donnees", "table_lx_non_decroissants", contient = "âges 61 et 62 (l_x = 990 puis 995)")
  if (isTRUE(ok) && !identical(r$details$ages, 61L)) "details$ages" else ok
})
verifier("D injection : table embarquee dont le contenu au catalogue est illisible -> table_embarquee_illisible (module donnees)", {
  cat_ <- list(TABLE_E = list(identifiant = "table_e", sexe = "H", format = 1L, lignes = NULL))
  controle_refus(refus_de(controler_tables_reference(list(t1 = T_EMB), PLAN_T1, CLE_ESSAI, cat_)), "donnees",
                 "table_embarquee_illisible", contient = "fichier inst/extdata/tables/table_e.csv non lu")
})
verifier("D ordre des quatre contrôles : mal formées, puis absente, puis inattendue, puis embarquées (absente avant discordante)", {
  m <- function(...) refus_de(controler_tables_reference(...))$motif
  cat_ <- contenu_e(c(1000, 991, 979, 967))
  T_EMB2 <- table_reference(TR, "TABLE_F", "embarquee", "s")
  plan2 <- list(etapes = list(essai = list(cle = "t1", cle2 = "t2")))
  identical(c(m(list(t9 = 1), PLAN_T1, CLE_ESSAI),
              m(list(t9 = T1), PLAN_T1, CLE_ESSAI),
              m(list(t1 = T1, t9 = T_EMB), PLAN_T1, CLE_ESSAI),
              m(list(t1 = T_EMB, t2 = T_EMB2), plan2, CLES_AB, cat_)),
            c("tables_reference_mal_formees", "table_reference_absente", "table_reference_inattendue",
              "table_embarquee_absente"))
})
verifier("D table_embarquee() : nom absent du catalogue installé, refus table_embarquee_absente (module donnees), nom et catalogue cités ; nom non chaîne refusé de même", {
  a <- controle_refus(refus_de(table_embarquee("TABLE INCONNUE")), "donnees", "table_embarquee_absente", "TABLE INCONNUE",
                      NOMS_EMBARQUEES, c("« TABLE INCONNUE »", sprintf("(tables embarquées : %s)", CITE_EMBARQUEES)))
  b <- controle_refus(refus_de(table_embarquee(1)), "donnees", "table_embarquee_absente", 1, NOMS_EMBARQUEES, "nom illisible")
  if (isTRUE(a) && isTRUE(b)) TRUE else c(a, b)
})

# --- E. Rejeu (contrôle 7 bis, ligne 8 du bilan) ---------------------------------

FICHE <- lire_fiche(ecrire_fiche(X$fiche))
R0 <- rejouer_fiche(BASE, FICHE)
verifier("E fiche sans table rejouée avec NULL et list() : objet identical() hors execution, 16 lignes, ligne 8 (valeur calculée à la main)", {
  r1 <- rejouer_fiche(BASE, FICHE, list())
  b <- R0$bilan
  identical(sans_execution(R0$construction), sans_execution(X)) &&
    identical(sans_execution(r1$construction), sans_execution(X)) && identical(r1$bilan, b) && nrow(b) == 16L &&
    identical(unlist(b[8L, ], use.names = FALSE),
              c("tables_reference", "aucune empreinte recalculée (aucune table reçue ni relue)",
                "aucune table de référence (fiche/tables_reference : NULL)", "conforme", "exacte ; sans rôle de sécurité"))
})
verifier("E fiche sans table, liste non vide reçue : table_reference_inattendue (texte du rejeu), construire_table() non appelée", {
  n <- compter_appels(rejouer_fiche(BASE, FICHE, list(t1 = T1)))
  ok <- controle_refus(refus_de(rejouer_fiche(BASE, FICHE, list(t1 = T1))), "construire_table",
                       "table_reference_inattendue", "t1", character(0),
                       c("Rejeu : clé(s) « t1 » reçue(s)", "(clés attendues : aucune)", "jamais reçue"))
  if (isTRUE(ok) && n[["construire_table"]] != 0L) "construire_table() appelée" else ok
})
verifier("E fiche de version 4 (sans tables_reference) : version_fiche_non_admise (lu 4L, admises 8L ; #541), pas fiche_non_conforme", {
  f4 <- FICHE; f4$version_fiche <- 4L; f4$tables_reference <- NULL
  r <- refus_de(rejouer_fiche(BASE, f4))
  if (is.null(r)) "aucun refus" else identical(r$motif, "version_fiche_non_admise") && identical(r$details$lu, 4L) &&
    identical(r$details$admises, 8L)
})
FICHE_SANS <- FICHE; FICHE_SANS$tables_reference <- NULL
FORME_ATTENDUE <- paste("NULL, ou liste nommée non vide aux noms uniques, par clé triée par octets, d'éléments aux sept",
                        "champs nom, statut, source, forme_origine, parametres, representation, empreinte (dans cet",
                        "ordre) ; nom, representation, empreinte : chaînes uniques ; statut : synthetique, embarquee ou",
                        "importee")
champ_fiche <- function(v) { f <- FICHE; f["tables_reference"] <- list(v); f }
EL <- element_table_fiche(T1)
CAS_FORME <- list(
  list("champ absent (version 5)", FICHE_SANS, "champ absent"),
  list("chaîne « x »", champ_fiche("x"), "character de longueur 1"),
  list("liste vide", champ_fiche(list()), "list de longueur 0"),
  list("liste sans noms", champ_fiche(list(EL)), "list de longueur 1"),
  list("élément sans le champ empreinte", champ_fiche(list(t1 = EL[-7L])),
       "élément « t1 » : list de longueur 6, champs « nom », « statut », « source », « forme_origine », « parametres », « representation »"),
  list("statut hors STATUTS_TABLE", champ_fiche(list(t1 = replace(EL, "statut", list("officielle")))),
       "élément « t1 », champ « statut » : character de longueur 1"),
  list("empreinte NA", champ_fiche(list(t1 = replace(EL, "empreinte", list(NA_character_)))),
       "élément « t1 », champ « empreinte » : character de longueur 1, NA"))
for (cas in CAS_FORME)
  verifier(sprintf("E contrôle 2, tables_reference %s : fiche_non_conforme, details (champ, lu, attendu)", cas[[1L]]), {
    r <- refus_de(rejouer_fiche(BASE, cas[[2L]]))
    ok <- controle_refus(r, "construire_table", "fiche_non_conforme", cas[[3L]], FORME_ATTENDUE,
                         paste0("« tables_reference » : ", cas[[3L]], " au lieu de NULL"))
    if (isTRUE(ok) && !identical(r$details$champ, "tables_reference")) "details$champ" else ok
  })

# Fiche de version 5 construite à la main, qui porte la table t1 (importée) ;
# le plan ne cite aucune clé (pas d'étape validation) : le contrôle 1.3,
# fait par construire_table() que le rejeu appelle après le contrôle 7 bis
# (#82 ; #164, point 2), refuse ensuite par table_reference_inattendue.
fiche_t1 <- function(el = EL) champ_fiche(list(t1 = el))
F_T1 <- fiche_t1()
verifier("E fiche t1 : représentation fausse -> representation_table_non_admise",
         controle_refus(refus_de(rejouer_fiche(BASE, fiche_t1(replace(EL, "representation", list("tablexp table 0"))), list(t1 = T1))),
                        "construire_table", "representation_table_non_admise", "tablexp table 0", "tablexp table 1",
                        c("Table de clé « t1 » (nom « essai ») : représentation « tablexp table 0 » lue dans la fiche, « tablexp table 1 » attendue.",
                          "aucune conversion n'est faite")))
verifier("E fiche t1 : clé manquante -> table_reference_absente (texte du rejeu)",
         controle_refus(refus_de(rejouer_fiche(BASE, F_T1)), "construire_table", "table_reference_absente", character(0), "t1",
                        c(sprintf("Rejeu : la fiche porte la table de clé « t1 » (nom « essai », statut « importee », empreinte %s)",
                                  EL$empreinte), "(aucune table reçue)", "comme les données")))
verifier("E fiche t1 : clé en trop -> table_reference_inattendue (texte du rejeu)",
         controle_refus(refus_de(rejouer_fiche(BASE, F_T1, list(t1 = T1, t2 = T1))), "construire_table",
                        "table_reference_inattendue", "t2", "t1", "(clés attendues : « t1 »)"))
verifier("E fiche t1 de statut embarquee, table reçue -> table_reference_inattendue (une table embarquée n'est jamais reçue)",
         controle_refus(refus_de(rejouer_fiche(BASE, fiche_t1(replace(EL, "statut", list("embarquee"))), list(t1 = T1))),
                        "construire_table", "table_reference_inattendue", "t1", character(0),
                        "Une table embarquée est relue par son nom dans le package"))
verifier("E fiche t1 de statut embarquee hors catalogue -> table_embarquee_absente, empreinte du code de la fiche citée",
         controle_refus(refus_de(rejouer_fiche(BASE, fiche_t1(replace(EL, "statut", list("embarquee"))))),
                        "construire_table", "table_embarquee_absente", "essai", NOMS_EMBARQUEES,
                        c(sprintf("(tables embarquées : %s)", CITE_EMBARQUEES), sprintf("empreinte du code de la fiche : %s", FICHE$empreintes$code))))
verifier("E fiche t1 : un ulp sur un q_x de la table reçue -> empreinte_table_discordante, construire_table() non appelée", {
  x <- TR; x$qx[3L] <- ulp_suivant(x$qx[3L]); t <- importee(x)
  n <- compter_appels(rejouer_fiche(BASE, F_T1, list(t1 = t)))
  ok <- controle_refus(refus_de(rejouer_fiche(BASE, F_T1, list(t1 = t))), "construire_table", "empreinte_table_discordante",
                       EL$empreinte, empreinte_table(t),
                       c(sprintf("Empreinte de la table de clé « t1 » discordante : %s lue dans fiche/tables_reference", EL$empreinte),
                         sprintf("%s recalculée sur la table reçue.", empreinte_table(t)), "représentation « tablexp table 1 »",
                         "non par le rejeu."))
  if (isTRUE(ok) && n[["construire_table"]] != 0L) "construire_table() appelée" else ok
})
verifier("E fiche t1 synthétique discordante : complément libm et chemin des paramètres", {
  el <- element_table_fiche(T_SYNTH); el$empreinte <- "0"
  controle_refus(refus_de(rejouer_fiche(BASE, fiche_t1(el), list(t1 = T_SYNTH))), "construire_table",
                 "empreinte_table_discordante", "0", empreinte_table(T_SYNTH),
                 "ses paramètres sont dans fiche/tables_reference/t1/parametres.")
})
verifier("E fiche t1 : table permutée reçue, admise par le contrôle 7 bis, puis table_reference_inattendue (texte de la construction), levé par construire_table() (contrôle 1.3, une fois, #82) avant toute étape", {
  x <- TR[6:1, ]; rownames(x) <- NULL
  n <- compter_appels(rejouer_fiche(BASE, F_T1, list(t1 = importee(x))))
  ok <- controle_refus(refus_de(rejouer_fiche(BASE, F_T1, list(t1 = importee(x)))), "construire_table",
                       "table_reference_inattendue", "t1", character(0), "citée(s) par aucun paramètre du plan")
  if (isTRUE(ok) && !identical(n, c(construire_table = 1L, preparer_donnees = 0L))) "appels" else ok
})
# Bout en bout par injection dans l'espace de noms (audit de #73, m1) :
# PARAMETRES_CLE_TABLE posé à deux paramètres character du catalogue
# (convention, estimateurs), dont les valeurs servent de clés, puis restauré.
# Deux tables aux clés « poisson » et « plus_fine » : fiche aux clés triées
# par octets ; rejeu admis ; fiche aux clés dans un autre ordre refusée
# fiche_non_conforme (et non arrêtée par la garde d'erreur de programmation).
local({
  ancien <- ns$PARAMETRES_CLE_TABLE
  unlockBinding("PARAMETRES_CLE_TABLE", ns)
  assign("PARAMETRES_CLE_TABLE", c("etapes/exposition/convention", "etapes/brut/estimateurs"), envir = ns)
  on.exit({ assign("PARAMETRES_CLE_TABLE", ancien, envir = ns); lockBinding("PARAMETRES_CLE_TABLE", ns) })
  p <- PLAN; p$etapes$brut$estimateurs <- "poisson"
  tb <- importee(transform(TR, qx = TR$qx * 2), nom = "B")
  tabs <- list(poisson = tb, plus_fine = T1)
  x <- construire_table(BASE, ROLES, p, tables_reference = tabs)
  f <- lire_fiche(ecrire_fiche(x$fiche))
  r <- rejouer_fiche(BASE, f, tabs)
  verifier("E injection de bout en bout : fiche aux clés triées (plus_fine, poisson), rejeu identical() hors execution, ligne 8 « (reçue) »",
           identical(names(x$fiche$tables_reference), c("plus_fine", "poisson")) &&
             identical(sans_execution(r$construction), sans_execution(x)) &&
             identical(r$bilan$attendu[8L], sprintf("plus_fine : %s (reçue) ; poisson : %s (reçue)",
                                                    empreinte_table(T1), empreinte_table(tb))) &&
             identical(r$bilan$lu[8L], sprintf("plus_fine : %s ; poisson : %s",
                                               x$fiche$tables_reference$plus_fine$empreinte,
                                               x$fiche$tables_reference$poisson$empreinte)) &&
             identical(r$bilan$verdict[1:8], rep("conforme", 8L)))
  f2 <- f; f2$tables_reference <- f$tables_reference[c("poisson", "plus_fine")]
  verifier("E contrôle 2 : clés de fiche$tables_reference hors de l'ordre par octets -> fiche_non_conforme (pas d'erreur R)", {
    r2 <- tryCatch(rejouer_fiche(BASE, f2, tabs), error = function(e) e)
    if (!inherits(r2, "refus_tablexp")) sprintf("condition %s : %s", class(r2)[1L], conditionMessage(r2))
    else controle_refus(r2, "construire_table", "fiche_non_conforme",
                        "clés « poisson », « plus_fine » hors de l'ordre par octets « plus_fine », « poisson »",
                        FORME_ATTENDUE)
  })
})
ns_cle <- ns$PARAMETRES_CLE_TABLE
verifier("E injection de bout en bout : PARAMETRES_CLE_TABLE restauré et verrouillé",
         identical(ns_cle, c("etapes/positionnement/table_reference", "etapes/coherence_regularite/tables_reference",
                             "etapes/validation/table_reference", "etapes/comparaison/table")) &&
           bindingIsLocked("PARAMETRES_CLE_TABLE", ns))
verifier("E injection : origine « relue dans le package » d'une table embarquée, liste assemblée et textes de la ligne 8", {
  el <- element_table_fiche(T_EMB)
  r <- controler_tables_rejeu(list(t1 = el), NULL, "code", CAT_E)
  identical(r$tables, list(t1 = T_EMB)) && identical(unname(r$empreintes), el$empreinte) &&
    identical(r$lu, paste0("t1 : ", el$empreinte)) && identical(r$attendu, paste0("t1 : ", el$empreinte, " (relue dans le package)"))
})
verifier("E injection : origine « reçue », deux tables dans l'ordre de la fiche, textes joints par « ; »", {
  r <- controler_tables_rejeu(CHAMP_AB, list(b = T1, a = T_SYNTH), "code")
  identical(names(r$tables), c("a", "b")) &&
    identical(r$attendu, sprintf("a : %s (reçue) ; b : %s (reçue)", empreinte_table(T_SYNTH), empreinte_table(T1))) &&
    identical(r$lu, sprintf("a : %s ; b : %s", CHAMP_AB$a$empreinte, CHAMP_AB$b$empreinte))
})
verifier("E injection : deux clés d'origines mêlées (b embarquée relue, a reçue), textes joints par « ; » dans l'ordre de la fiche", {
  ab <- list(a = CHAMP_AB$a, b = element_table_fiche(T_EMB))
  r <- controler_tables_rejeu(ab, list(a = T_SYNTH), "code", CAT_E)
  identical(r$attendu, sprintf("a : %s (reçue) ; b : %s (relue dans le package)", empreinte_table(T_SYNTH), empreinte_table(T_EMB))) &&
    identical(r$lu, sprintf("a : %s ; b : %s", ab$a$empreinte, ab$b$empreinte))
})
# Le verdict cite le chemin sous la fiche, sans préfixe « fiche/ » (comme
# « différente : convention », tests/unitaires/test_rejeu.R, T11) ; le rejeu
# de bout en bout avec une table est dans tests/unitaires/test_validation.R
# (M247).
verifier("E témoin « fiche » : nom de table changé -> « différente : tables_reference/t1/nom » (verdict du témoin, sans refus)", {
  f2 <- fiche_t1(replace(EL, "nom", list("autre nom")))
  identical(tablexp:::verdict_chemins(tablexp:::perimetre_temoin_fiche(F_T1), tablexp:::perimetre_temoin_fiche(f2), "fiche"),
            "différente : tables_reference/t1/nom")
})

# --- F. Contrôles mécaniques -----------------------------------------------------

verifier("F PARAMETRES_CLE_TABLE : chaque chemin désigne un paramètre character de PARAMETRES_ETAPES (etapes/<étape>/<paramètre>)", {
  p <- tablexp:::PARAMETRES_CLE_TABLE
  ok <- vapply(strsplit(p, "/", fixed = TRUE), function(s) {
    length(s) == 3L && s[1L] == "etapes" && !is.null(tablexp:::PARAMETRES_ETAPES[[s[2L]]]) && {
      cat_ <- tablexp:::PARAMETRES_ETAPES[[s[2L]]]
      identical(cat_$type[match(s[3L], cat_$parametre)], "character")
    }
  }, NA)
  is.character(p) && all(ok)
})
verifier("F graphe d'appels : aucune arête de donnees vers rapport (empreinte_table() hors de donnees)", {
  g <- new.env()
  sys.source(file.path(RACINE, "tests", "controles", "graphe_modules.R"), envir = g)
  a <- g$analyser_modules(file.path(RACINE, "R"))
  !length(a$defauts) && !any(a$aretes$de == "donnees" & a$aretes$vers == "rapport")
})

# Refus factorisé d'une table à axe temporel (#288) : refuser_table_avec_axe(),
# module donnees, lit l'axe par axe_temporel_table(). Valeurs calculées à la main.
local({
  refuser_table_avec_axe <- tablexp:::refuser_table_avec_axe
  mk <- function(col) table_reference(data.frame(age = rep(0:1, 2L), sexe = "ensemble", qx = 0.01,
                                                 setNames(list(rep(2000:2001, each = 2L)), col)),
                                      "essai", "importee", "test")
  ta <- mk("annee"); tg <- mk("generation")
  tx <- structure(data.frame(age = 0:1, sexe = "H", qx = 0.01, generation = 1950L, annee = 2000L),
                  class = c("table_reference", "data.frame"))
  sans <- table_reference(data.frame(age = 0:1, sexe = "ensemble", qx = 0.01), "essai", "importee", "test")
  tx_ <- c(annee = "texte annee", generation = "texte generation")
  verdict <- function(r, module, motif, texte, details)
    !is.null(r) && identical(r$module, module) && identical(r$motif, motif) && identical(conditionMessage(r), texte) &&
      identical(r$details, details)
  verifier("refuser_table_avec_axe() : table à annee -> refus table_annee_non_admise, texte de l'axe, module et details de l'appelant",
           verdict(refus_de(refuser_table_avec_axe(ta, "mod", tx_, list(cle = "k"))), "mod", "table_annee_non_admise",
                   "texte annee", list(cle = "k")))
  verifier("refuser_table_avec_axe() : table de génération -> table_generation_non_admise, texte de la génération",
           verdict(refus_de(refuser_table_avec_axe(tg, "mod", tx_, list(cle = "k"))), "mod", "table_generation_non_admise",
                   "texte generation", list(cle = "k")))
  verifier("refuser_table_avec_axe() : objet aux colonnes generation et annee -> lu comme table à annee (axe_temporel_table())",
           verdict(refus_de(refuser_table_avec_axe(tx, "mod", tx_, list())), "mod", "table_annee_non_admise", "texte annee", list()))
  verifier("refuser_table_avec_axe() : motifs de l'appelant (simulateur : loi_invalide pour les deux axes)",
           verdict(refus_de(refuser_table_avec_axe(tg, "simulation", tx_, list(cause = "d"), c(annee = "loi_invalide", generation = "loi_invalide"))),
                   "simulation", "loi_invalide", "texte generation", list(cause = "d")))
  verifier("refuser_table_avec_axe() : table sans axe -> NULL invisible, texte non évalué (paresseux)", {
    v <- withVisible(refuser_table_avec_axe(sans, "mod", stop("texte évalué"), stop("détails évalués")))
    is.null(v$value) && !v$visible
  })
  # Correspondance axe -> motif et axe -> texte (#514, point 1) : un axe de la
  # table sans motif ou sans texte déclaré par l'appelant est un refus nommé du
  # package (table_axe_non_declare), non l'erreur R « subscript out of bounds »
  # de `[[` ; mutations : motif absent, texte absent, les deux ; contre-épreuves :
  # l'autre axe manquant ne gêne pas, une table sans axe n'évalue rien.
  motif_nu <- function(r, module, manque) {
    !is.null(r) && identical(r$module, module) && identical(r$motif, "table_axe_non_declare") &&
      grepl("« generation »", conditionMessage(r), fixed = TRUE) &&
      grepl(manque, conditionMessage(r), fixed = TRUE)
  }
  tentative <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r, error = function(e) e)
  verifier("refuser_table_avec_axe() : axe sans motif (motifs de l'appelant sans generation) -> refus table_axe_non_declare qui cite l'axe et le motif manquant, pas une erreur R",
           motif_nu(tentative(refuser_table_avec_axe(tg, "mod", tx_, list(), c(annee = "loi_invalide"))), "mod", "pour cet axe, aucun motif du refus."))
  verifier("refuser_table_avec_axe() : axe sans texte (textes de l'appelant sans generation) -> refus table_axe_non_declare qui cite l'axe et le texte manquant, pas une erreur R",
           motif_nu(tentative(refuser_table_avec_axe(tg, "mod", c(annee = "texte annee"), list())), "mod", "pour cet axe, aucun texte du refus."))
  verifier("refuser_table_avec_axe() : axe sans motif ni texte -> refus table_axe_non_declare qui cite l'axe et les deux manques",
           motif_nu(tentative(refuser_table_avec_axe(tg, "mod", c(annee = "t"), list(), c(annee = "m"))), "mod", "pour cet axe, ni motif ni texte du refus."))
  verifier("refuser_table_avec_axe() : l'axe absent des correspondances n'est pas celui de la table -> refus ordinaire de l'axe lu (contre-épreuve)", {
    r <- tentative(refuser_table_avec_axe(ta, "mod", c(annee = "texte annee"), list(), c(annee = "loi_invalide")))
    identical(r$motif, "loi_invalide") && identical(conditionMessage(r), "texte annee")
  })
  verifier("refuser_table_avec_axe() : table sans axe et correspondances vides -> NULL (rien n'est lu)",
           is.null(refuser_table_avec_axe(sans, "mod", character(0), list(), character(0))))
  verifier("MOTIFS_REFUS_TABLE_AVEC_AXE : un motif par axe de AXES_TEMPORELS_TABLE, ni plus ni moins (couplage des deux constantes ; valeur calculée à la main)",
           identical(sort(names(tablexp:::MOTIFS_REFUS_TABLE_AVEC_AXE)), c("annee", "generation")) &&
             identical(sort(tablexp:::AXES_TEMPORELS_TABLE), c("annee", "generation")))
})

# --- #417 : encodage de `nom`, `source`, `parametres` (ADR 0015, annotation du 22/12/2026) ---
# Règle de l'écrivain de la fiche appliquée par table_reference() : motif de l'argument,
# details$motif_ecriture. Textes écrits mot pour mot (spécification d'actuary, § 3.3).
# Les refus d'encodage indéterminé n'existent que hors locale UTF-8 et latin-1 : LC_CTYPE
# est posé à C le temps de l'appel. Chaînes construites par leurs octets. La propriété
# « admis implique écrit et relu » sur douze chaînes et six emplacements est dans
# tests/controles/locale_c.R et locale_latin1.R (propriete_chaines_table()).
local({
  octets <- function(b, e = "unknown") { x <- rawToChar(as.raw(b)); Encoding(x) <- e; x }
  natif <- octets(c(0x64, 0xc3, 0xa9))                  # « dé » en octets UTF-8, sans marque
  invalide <- octets(c(0xff, 0xfe), "UTF-8")            # marquée UTF-8, invalide
  l1 <- octets(c(0x64, 0xe9), "latin1")
  sous_locale <- function(locale, expr) {
    ancienne <- Sys.getlocale("LC_CTYPE")
    on.exit(Sys.setlocale("LC_CTYPE", ancienne))
    Sys.setlocale("LC_CTYPE", locale)
    force(expr)
  }
  P <- function(p, nom = "T") table_reference(TR, nom, "synthetique", "s", parametres = p)
  # Refus attendu : module donnees, motif, message identique, details identiques.
  refus_exact <- function(r, motif, message, details) {
    if (is.null(r)) return("aucun refus levé")
    e <- c(if (!identical(r$module, "donnees")) paste("module", r$module),
           if (!identical(r$motif, motif)) paste("motif", r$motif),
           if (!identical(conditionMessage(r), message)) paste("message :", conditionMessage(r)),
           if (!identical(r$details, details)) paste("details :", paste(deparse(r$details), collapse = " ")))
    if (length(e)) e else TRUE
  }
  ind <- "chaine_codage_indetermine"
  u8 <- "chaine_non_utf8"
  verifier("#417 nom, encodage indéterminé (locale C) : table_nom_manquant, texte exact, details$motif_ecriture, chaîne non citée",
           refus_exact(sous_locale("C", refus_de(table_reference(TR, natif, "importee", "s"))), "table_nom_manquant",
                       "Le nom de la table de référence est une chaîne non ASCII sans encodage déclaré, dans une session dont la locale n'est ni UTF-8 ni latin-1 : son encodage est indéterminé, et le moteur ne le devine pas. Déclarer l'encodage de la chaîne (fonction Encoding() de R) ou passer un nom ASCII.",
                       list(motif_ecriture = ind)))
  verifier("#417 source, encodage indéterminé (locale C) : table_source_manquante, texte exact, details$motif_ecriture",
           refus_exact(sous_locale("C", refus_de(table_reference(TR, "T", "importee", natif))), "table_source_manquante",
                       "Table « T » : la source est une chaîne non ASCII sans encodage déclaré, dans une session dont la locale n'est ni UTF-8 ni latin-1 : son encodage est indéterminé, et le moteur ne le devine pas. Déclarer l'encodage de la chaîne (fonction Encoding() de R) ou passer une source ASCII.",
                       list(motif_ecriture = ind)))
  verifier("#417 paramètres, encodage indéterminé (locale C) : table_parametres_manquants, texte exact, details (motif_ecriture, chemin, position)",
           refus_exact(sous_locale("C", refus_de(P(list(a = 1, b = natif)))), "table_parametres_manquants",
                       "Table synthétique « T » : le paramètre « parametres/[2] » porte un nom ou une valeur non ASCII sans encodage déclaré, dans une session dont la locale n'est ni UTF-8 ni latin-1 : son encodage est indéterminé, et le moteur ne le devine pas. Déclarer l'encodage de la chaîne (fonction Encoding() de R) ou passer des paramètres ASCII.",
                       list(motif_ecriture = ind, chemin = "parametres/[2]", position = 2L)))
  verifier("#417 nom non UTF-8 : table_nom_manquant, texte exact, details$motif_ecriture",
           refus_exact(refus_de(table_reference(TR, invalide, "importee", "s")), "table_nom_manquant",
                       "Le nom de la table de référence n'est pas de l'UTF-8 valide, une fois lu selon son encodage : il n'est pas retenu. Vérifier l'encodage déclaré de la chaîne, ou celui du fichier dont elle vient.",
                       list(motif_ecriture = u8)))
  verifier("#417 source non UTF-8 : table_source_manquante, texte exact, details$motif_ecriture",
           refus_exact(refus_de(table_reference(TR, "T", "importee", invalide)), "table_source_manquante",
                       "Table « T » : la source n'est pas de l'UTF-8 valide, une fois lue selon son encodage : elle n'est pas retenue. Vérifier l'encodage déclaré de la chaîne, ou celui du fichier dont elle vient.",
                       list(motif_ecriture = u8)))
  verifier("#417 paramètres non UTF-8 : table_parametres_manquants, texte exact, details (motif_ecriture, chemin, position)",
           refus_exact(refus_de(P(list(a = 1, b = invalide))), "table_parametres_manquants",
                       "Table synthétique « T » : le paramètre « parametres/[2] » porte un nom ou une valeur qui n'est pas de l'UTF-8 valide, une fois lu selon son encodage : il n'est pas retenu. Vérifier l'encodage déclaré de la chaîne, ou celui du fichier dont elle vient.",
                       list(motif_ecriture = u8, chemin = "parametres/[2]", position = 2L)))
  verifier("#417 session UTF-8, texte latin-1 non déclaré : nom, source et valeur refusés dès table_reference() (chaine_non_utf8)", {
    loc <- locale_utf8_disponible()
    x <- octets(c(0x64, 0xe9))
    r <- sous_locale(loc, list(refus_de(table_reference(TR, x, "importee", "s")),
                               refus_de(table_reference(TR, "T", "importee", x)), refus_de(P(list(a = x)))))
    nzchar(loc) && all(vapply(r, function(v) identical(v$details$motif_ecriture, u8), NA))
  })
  verifier("#417 paramètres : nom du paramètre, nom d'élément et valeur caractère lus ; premier paramètre en écart cité (position)", {
    cas <- list(list(stats::setNames(list(1), invalide), 1L),
                list(list(a = 1, b = stats::setNames(1:2, c("x", invalide))), 2L),
                list(list(a = "x", b = c(u = "y", v = NA, w = invalide)), 2L),
                list(list(a = invalide, b = invalide), 1L))
    all(vapply(cas, function(k) {
      r <- refus_de(P(k[[1L]]))
      identical(r$motif, "table_parametres_manquants") && identical(r$details$position, k[[2L]]) &&
        identical(r$details$motif_ecriture, u8)
    }, NA))
  })
  verifier("#417 ordre : nom avant le statut et toute citation ; source après le statut, avant les paramètres ; forme des paramètres avant leur encodage", {
    identical(refus_de(table_reference(TR, invalide, "inconnu", "s"))$motif, "table_nom_manquant") &&
      identical(refus_de(table_reference(TR, "T", "inconnu", invalide))$motif, "table_statut_inconnu") &&
      identical(refus_de(table_reference(TR, "T", "synthetique", invalide))$motif, "table_source_manquante") &&
      identical(refus_de(P(list(a = invalide, b = list(1))))$details, list(chemin = "parametres/[2]", position = 2L)) &&
      identical(refus_de(table_reference(1, "T", "synthetique", "s", parametres = list(a = invalide)))$motif,
                "table_parametres_manquants")
  })
  verifier("#417 chaîne marquée latin-1 (convertie pour le contrôle) admise sous la session et sous C, gardée telle que reçue, écrite et relue", {
    une <- function() {
      t_ <- P(list(a = l1, b = stats::setNames(1, l1)), nom = l1)
      f <- controler_forme_tables(list(k = t_))
      identical(charToRaw(attr(t_, "nom")), charToRaw(l1)) && identical(Encoding(attr(t_, "nom")), "latin1") &&
        identical(Encoding(attr(t_, "parametres")$a), "latin1") && identical(f$tables$k, t_)
    }
    une() && sous_locale("C", une())
  })
  verifier("#417 chaînes ASCII : objet identical() sous la session et sous C",
           identical(sous_locale("C", P(list(a = "x", b = c(u = "y")))), P(list(a = "x", b = c(u = "y")))))
  verifier("#417 lois synthétiques du package et table embarquée lues sous C, puis écrites et relues",
           sous_locale("C", {
             ts_ <- list(tablexp:::table_gompertz_makeham(2e-4, 3e-5, 1.1, 0:120),
                         tablexp:::table_logistique(1e-4, 1e-5, 0.1, 0:120), tablexp:::table_constante(0.01, 0:120, "c"),
                         table_embarquee("TV 88-90"))
             all(vapply(ts_, function(t_) is.null(refus_de(controler_forme_tables(list(a = t_)))), NA))
           }))
  verifier("#417 table admise sous une locale UTF-8, employée sous C : refusée à la reconstruction (motif_constructeur)", {
    loc <- locale_utf8_disponible()
    t_ <- sous_locale(loc, table_reference(TR, natif, "importee", "s"))
    r <- sous_locale("C", refus_de(controler_forme_tables(list(k = t_))))
    identical(r$motif, "tables_reference_mal_formees") && identical(r$details$motif_constructeur, "table_nom_manquant")
  })
  verifier("#417 écrivain (octets_chaines()) : trois refus, textes, ordre (bytes, indéterminé, non UTF-8) et details inchangés", {
    oc <- tablexp:::octets_chaines
    b_ <- octets(0xe9, "bytes")
    r <- sous_locale("C", list(refus_de(oc(c("a", invalide, natif, b_), "r")), refus_de(oc(c("a", invalide, natif), "r")),
                               refus_de(oc(c("a", NA, invalide), "r"))))
    identical(lapply(r, function(v) list(v$module, v$motif, v$details)),
              list(list("rapport", "chaine_codage_bytes", list(role = "r", lignes = 4L)),
                   list("rapport", ind, list(role = "r", lignes = 3L)),
                   list("rapport", u8, list(role = "r", lignes = 3L)))) &&
      identical(vapply(r, conditionMessage, ""),
                c("Rôle « r » : chaîne au codage « bytes », non convertible en UTF-8 sans deviner.",
                  "Rôle « r » : chaîne non ASCII sans codage déclaré dans une session dont la locale n'est ni UTF-8 ni latin-1 : son codage est indéterminé.",
                  "Rôle « r » : chaîne qui n'est pas de l'UTF-8 valide."))
  })
  verifier("#417 etat_chaines() : NA passés, latin-1 converti, sans écart motif NA ; x sans élément admis", {
    e <- tablexp:::etat_chaines(c(NA, "a", l1))
    identical(e$motif, NA_character_) && identical(e$lignes, integer(0)) && identical(Encoding(e$utf8), c("unknown", "unknown", "UTF-8")) &&
      is.na(e$utf8[1L]) && identical(tablexp:::etat_chaines(character(0)),
                                     list(motif = NA_character_, lignes = integer(0), utf8 = character(0)))
  })
})

