# -----------------------------------------------------------------------------
#  tests/unitaires/test_harnais.R : le harnais lui-même (ADR 0007, point
#  11.2 ; issue #8, critère « harnais testé »)
#
#  Chaque témoin est un script exécuté dans un sous-processus Rscript qui
#  source tests/harnais.R : on lit son code de sortie et sa ligne de bilan.
#  Nature des attendus : valeurs exactes (codes de sortie, décomptes).
# -----------------------------------------------------------------------------

HARNAIS <- file.path(RACINE, "tests", "harnais.R")

# Exécute un témoin dont `corps` est le code R après le chargement du harnais.
temoin <- function(corps, env = character(0)) {
  f <- tempfile("temoin_harnais_", fileext = ".R")
  on.exit(unlink(f))
  writeLines(enc2utf8(c(sprintf("source(%s)", deparse(HARNAIS)), corps)), f, useBytes = TRUE)
  executer_rscript(f, env = env)
}
ligne_bilan <- function(r) grep("^Bilan : ", r$sortie, value = TRUE)

r <- temoin(c('verifier("vrai", TRUE)', "bilan()"))
verifier("témoin : assertion vraie -> code 0", r$statut == 0L)
verifier("témoin : la ligne de bilan cite R.version.string et les décomptes",
         # Octets comparés : sortie du sous-processus non marquée, littéral
         # marqué UTF-8 (chargement des tests par parse(encoding = "UTF-8")).
         identical(lapply(ligne_bilan(r), charToRaw), list(charToRaw(sprintf(
           "Bilan : %s ; 2 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)",
           R.version.string)))))

r <- temoin(c('verifier("faux", FALSE)', "bilan()"))
verifier("témoin : assertion fausse -> code non nul", r$statut != 0L)
verifier("témoin : assertion fausse -> 1 échec au bilan",
         grepl("; 1 échec(s) ;", ligne_bilan(r), fixed = TRUE, useBytes = TRUE))

r <- temoin(c('verifier("erreur", stop("boum"))', "bilan()"))
verifier("témoin : erreur dans une assertion -> code non nul", r$statut != 0L)

r <- temoin(c('verifier("chaîne", "écart décrit")', "bilan()"))
verifier("témoin : assertion qui rend une chaîne -> échec", r$statut != 0L)

r <- temoin(c('echec_attendu("défaut connu", "#8", FALSE)', "bilan()"))
verifier("témoin : échec attendu qui échoue -> code 0, compté attendu",
         r$statut == 0L && grepl("; 1 échec(s) attendu(s) ;", ligne_bilan(r), fixed = TRUE, useBytes = TRUE))

r <- temoin(c('echec_attendu("défaut corrigé", "#8", TRUE)', "bilan()"))
verifier("témoin : échec attendu qui réussit (succès inattendu) -> code non nul",
         r$statut != 0L && grepl("; 1 succès inattendu(s)", ligne_bilan(r), fixed = TRUE, useBytes = TRUE))

r <- temoin(c('echec_attendu("sans issue", "issue 8", FALSE)', "bilan()"))
verifier("témoin : échec attendu sans renvoi « #N » -> code non nul", r$statut != 0L)

r <- temoin(c('verifier("faux", FALSE)', "bilan(code_sortie = FALSE)"))
verifier("témoin : bilan(code_sortie = FALSE) -> code 0 malgré l'échec (mode rapport)",
         r$statut == 0L && any(r$sortie == "ECHEC"))

# Espace de noms hors priorité base chargé en fin de batterie : un package
# témoin minimal, installé dans une bibliothèque temporaire (aucun package
# du CRAN n'est requis).
lib_temoin <- tempfile("lib_temoin_")
src_temoin <- file.path(tempfile("src_temoin_"), "temoinhorsbase")
dir.create(lib_temoin); dir.create(file.path(src_temoin, "R"), recursive = TRUE)
writeLines(c("Package: temoinhorsbase", "Version: 0.0.1", "Title: Temoin",
             "Description: Paquet temoin des tests du harnais.",
             "Authors@R: person('T', 'T', role = c('aut', 'cre'), email = 't@example.org')",
             "License: GPL-2"), file.path(src_temoin, "DESCRIPTION"))
writeLines("export(f)", file.path(src_temoin, "NAMESPACE"))
writeLines("f <- function() 1", file.path(src_temoin, "R", "f.R"))
inst <- suppressWarnings(system2(file.path(R.home("bin"), "R"),
                                 c("CMD", "INSTALL", "--no-docs", "-l", shQuote(lib_temoin),
                                   shQuote(src_temoin)), stdout = TRUE, stderr = TRUE))
verifier("package témoin hors base installé",
         if (is.null(attr(inst, "status"))) TRUE else paste(inst, collapse = " | "))
r <- temoin(c(sprintf('loadNamespace("temoinhorsbase", lib.loc = %s)', deparse(lib_temoin)),
              'verifier("vrai", TRUE)', "bilan()"))
verifier("témoin : espace de noms hors base chargé en fin de batterie -> code non nul",
         r$statut != 0L && any(grepl("temoinhorsbase", r$sortie, fixed = TRUE, useBytes = TRUE)))
# lib_temoin est retirée après le témoin du mode parallèle (fils qui charge un
# espace de noms hors base), plus bas.

verifier("espaces_hors_base() : base et tablexp exclus, le reste relevé",
         identical(espaces_hors_base(c("base", "stats", "tablexp", "survival", "Matrix")),
                   c("Matrix", "survival")))
# #652 : aucun fichier écrit dans tempdir(), commun aux fils du mode parallèle
# (sous-processus : son tempdir() est neuf).
r <- temoin(c('avant <- list.files(tempdir(), all.files = TRUE)', 'invisible(espaces_hors_base())',
              'verifier("tempdir() inchangé", identical(list.files(tempdir(), all.files = TRUE), avant))',
              'bilan()'))
verifier("espaces_hors_base() : aucun fichier écrit dans tempdir() (#652)",
         if (r$statut == 0L) TRUE else paste(r$sortie, collapse = " | "))

# Outils du harnais.
verifier("proche() : égalité dans la tolérance", isTRUE(proche(1 + 1e-13, 1, rel = 1e-12, abs = 0)))
verifier("proche() : écart hors tolérance décrit",
         is.character(proche(1.1, 1, rel = 1e-12, abs = 0)))
verifier("proche() : tolérances obligatoires",
         inherits(tryCatch(proche(1, 1), error = function(e) e), "error"))
verifier("sans_execution() retire le seul champ execution",
         identical(sans_execution(list(a = 1, execution = Sys.time(), b = 2)), list(a = 1, b = 2)))

# --- garde de sortie et lanceur (audit de #8, m1 et m2) ----------------------

r <- temoin(c('verifier("vrai", TRUE)', "quit(save = 'no', status = 0L)"))
verifier("témoin : quit(status = 0) avant bilan() -> code non nul", r$statut != 0L)
r <- temoin('verifier("vrai", TRUE)')
verifier("témoin : fin de script sans bilan() -> code non nul", r$statut != 0L)

LANCEUR <- file.path(RACINE, "tests", "test_unitaires.R")
dossier_temoin <- function(fichiers) {
  d <- tempfile("unitaires_temoin_"); dir.create(d)
  for (n in names(fichiers)) writeLines(enc2utf8(fichiers[[n]]), file.path(d, n), useBytes = TRUE)
  d
}
for (cas in list(
  list(nom = "quit() dans un fichier de test", f = c('verifier("vrai", TRUE)', "quit(status = 0)"),
       motif = "quit() interdit"),
  list(nom = "base::quit() dans un fichier de test", f = c('verifier("vrai", TRUE)', "base::quit(status = 0)"),
       motif = "avant la ligne de bilan"),
  list(nom = "fichier de test sans assertion", f = "x <- 1", motif = "sans aucune assertion")
)) {
  d <- dossier_temoin(list(test_temoin.R = cas$f))
  r <- executer_rscript(LANCEUR, c("--dossier", shQuote(d)))
  verifier(sprintf("lanceur : %s -> code non nul", cas$nom),
           if (r$statut == 0L) "code de sortie 0"
           else if (!any(grepl(cas$motif, r$sortie, fixed = TRUE, useBytes = TRUE)))
             paste("motif non signalé :", paste(r$sortie, collapse = " | ")) else TRUE)
  unlink(d, recursive = TRUE)
}
d <- dossier_temoin(list(test_temoin.R = 'verifier("vrai", TRUE)'))
r <- executer_rscript(LANCEUR, c("--dossier", shQuote(d)))
verifier("lanceur : fichier témoin conforme -> code 0",
         if (r$statut == 0L) TRUE else paste(r$sortie, collapse = " | "))
unlink(d, recursive = TRUE)
# Lecture des fichiers de test en UTF-8 quelle que soit la locale (#213) : sous
# LC_ALL=C, un fichier qui n'est pas de l'UTF-8 valide est refusé (avant :
# chargé sans rien dire, code 0 mesuré ; en UTF-8 : refusé) ; un fichier à nom,
# littéral et commentaire non ASCII est chargé, littéral intact, sans
# avertissement du parseur.
dossier_octets <- function(fichiers) {
  d <- tempfile("unitaires_octets_"); dir.create(d)
  for (n in names(fichiers)) writeBin(fichiers[[n]], file.path(d, n))
  d
}
d <- dossier_octets(list(test_temoin.R = c(charToRaw("verifier(\"vrai\", TRUE)\nx <- \""), as.raw(0xff), charToRaw("\"\n"))))
for (env in list(character(0), "LC_ALL=C")) {
  r <- executer_rscript(LANCEUR, c("--dossier", shQuote(d)), env = env)
  verifier(sprintf("lanceur : fichier de test qui n'est pas de l'UTF-8 valide -> code non nul, chargement refusé (%s)",
                   if (length(env)) env else "locale de la session"),
           if (r$statut == 0L) "code de sortie 0"
           else if (!any(grepl("chargement complet du fichier", r$sortie, fixed = TRUE, useBytes = TRUE)))
             paste("motif non signalé :", paste(r$sortie, collapse = " | ")) else TRUE)
}
unlink(d, recursive = TRUE)
d <- dossier_octets(list(test_temoin.R = c(
  charToRaw("# commentaire "), as.raw(c(0xc3, 0xa9)), charToRaw("\nx <- list(\"d"), as.raw(c(0xc3, 0xa9)), charToRaw("lais\" = 1)\n"),
  charToRaw("verifier(\"litteral UTF-8 intact\", identical(charToRaw(\""), as.raw(c(0xc3, 0xa9)),
  charToRaw("\"), as.raw(c(0xc3, 0xa9))))\n"))))
r <- executer_rscript(LANCEUR, c("--dossier", shQuote(d)), env = "LC_ALL=C")
verifier("lanceur : sous LC_ALL=C, fichier de test à nom, littéral et commentaire non ASCII -> code 0, littéral intact, aucun avertissement du parseur",
         if (r$statut == 0L && !any(grepl("unable to translate|In parse\\(", r$sortie, useBytes = TRUE))) TRUE
         else paste(r$sortie, collapse = " | "))
unlink(d, recursive = TRUE)
# Le lanceur ne laisse aucune de ses variables dans globalenv(), parent des
# environnements de test : un test qui lirait `e`, `f`, `env`, `r`, `avant` ou
# `t0` comme variable libre lirait celle du lanceur (ou d'un fichier précédent).
# Le second fichier les cherche (le premier laisse `env` et `r` en cas de fuite).
d <- dossier_temoin(list(
  test_a.R = 'verifier("premier fichier", TRUE)',
  test_b.R = c('presentes <- intersect(c("e", "f", "env", "r", "avant", "t0"), ls(globalenv(), all.names = TRUE))',
               'verifier("globalenv sans variable du lanceur", if (length(presentes)) paste("présentes :", paste(presentes, collapse = ", ")) else TRUE)')))
r <- executer_rscript(LANCEUR, c("--dossier", shQuote(d)))
verifier("lanceur : aucune variable du lanceur dans globalenv() pour les fichiers de test",
         if (r$statut == 0L) TRUE else paste(r$sortie, collapse = " | "))
unlink(d, recursive = TRUE)

# --- mode parallèle du lanceur (#478 ; ADR 0007, annotation du 06/12/2026) ---

# Témoins lancés avec TABLEXP_FILS=2 (mode parallèle forcé, quel que soit le
# nombre de processeurs) ; TABLEXP_FILS=1 : mode séquentiel forcé. Hors POSIX
# le lanceur reste séquentiel : les témoins propres au parallèle y sont sautés.
POSIX <- .Platform$OS.type == "unix"
lanceur <- function(d, fils, env = character(0))
  executer_rscript(LANCEUR, c("--dossier", shQuote(d)), env = c(paste0("TABLEXP_FILS=", fils), env))
contient <- function(r, motif) any(grepl(motif, r$sortie, fixed = TRUE, useBytes = TRUE))
decrire <- function(r) paste("code", r$statut, ":", paste(r$sortie, collapse = " | "))
if (POSIX) {
  d <- dossier_temoin(list(test_a.R = 'verifier("vrai", TRUE)', test_b.R = 'verifier("faux", FALSE)'))
  r <- lanceur(d, 2)
  verifier("lanceur parallèle : fichier en échec -> code non nul, 1 échec au bilan, sous son fichier",
           if (r$statut != 0L && contient(r, "Exécution : parallèle, 2 fils") &&
               grepl("; 3 tests ; 1 échec(s) ;", ligne_bilan(r), fixed = TRUE, useBytes = TRUE) &&
               which(r$sortie == "== test_b.R") < which(grepl("[ECHEC] faux", r$sortie, fixed = TRUE, useBytes = TRUE)))
             TRUE else decrire(r))
  unlink(d, recursive = TRUE)

  # Fils tué (SIGKILL) : ses lignes sont perdues, un échec nommé est compté
  # sous son fichier, le fichier suivant est compté normalement.
  d <- dossier_temoin(list(test_a.R = c('verifier("vrai", TRUE)', "tools::pskill(Sys.getpid(), tools::SIGKILL)"),
                           test_b.R = 'verifier("vrai", TRUE)'))
  r <- lanceur(d, 2)
  i_a <- which(r$sortie == "== test_a.R"); i_b <- which(r$sortie == "== test_b.R")
  i_m <- which(grepl("[ECHEC] chargement complet du fichier", r$sortie, fixed = TRUE, useBytes = TRUE))
  verifier("lanceur parallèle : fils qui meurt -> code non nul, échec « chargement complet du fichier » sous son fichier",
           if (r$statut != 0L && length(i_a) == 1L && length(i_b) == 1L && length(i_m) == 1L &&
               i_a < i_m && i_m < i_b && contient(r, "processus fils mort") &&
               grepl("; 3 tests ; 1 échec(s) ;", ligne_bilan(r), fixed = TRUE, useBytes = TRUE))
             TRUE else decrire(r))
  unlink(d, recursive = TRUE)

  # base::quit() dans un fils : motif de la garde, fils compté en échec ; le
  # parent garde son tempdir() (quit() dans un fils l'effacerait) et rend le bilan.
  d <- dossier_temoin(list(test_a.R = c('verifier("vrai", TRUE)', "base::quit(status = 0)"),
                           test_b.R = c('writeLines("x", f <- tempfile()); verifier("tempdir() intact", file.exists(f))')))
  r <- lanceur(d, 2)
  verifier("lanceur parallèle : base::quit() dans un fichier -> code non nul, motif signalé, bilan rendu",
           if (r$statut != 0L && contient(r, "avant la ligne de bilan") &&
               contient(r, "[ECHEC] chargement complet du fichier") &&
               grepl("; 3 tests ; 1 échec(s) ;", ligne_bilan(r), fixed = TRUE, useBytes = TRUE))
             TRUE else decrire(r))
  unlink(d, recursive = TRUE)

  # Ordre de sortie : test_a.R finit après test_b.R ; la sortie, du premier
  # « == » à « Durée », est octet pour octet celle du mode séquentiel.
  d <- dossier_temoin(list(test_a.R = c("Sys.sleep(2)", 'cat("sortie de a\n")', 'message("message de a")', 'verifier("a", TRUE)'),
                           test_b.R = c('cat("sortie de b\n")', 'message("message de b")', 'verifier("b", FALSE)')))
  troncon <- function(r) {
    s <- r$sortie; i <- which(startsWith(s, "== "))[1L]; j <- which(grepl("^Durée : ", s, useBytes = TRUE))[1L]
    if (is.na(i) || is.na(j)) return(NULL)
    lapply(s[i:(j - 1L)], charToRaw)
  }
  r1 <- lanceur(d, 1); r2 <- lanceur(d, 2)
  verifier("lanceur parallèle : sorties dans l'ordre alphabétique, octet pour octet comme en séquentiel, même bilan",
           if (contient(r1, "Exécution : séquentielle") && contient(r2, "Exécution : parallèle, 2 fils") &&
               !is.null(troncon(r1)) && identical(troncon(r1), troncon(r2)) &&
               identical(ligne_bilan(r1), ligne_bilan(r2)) && r1$statut != 0L && r2$statut != 0L)
             TRUE else paste(decrire(r1), "||", decrire(r2)))
  unlink(d, recursive = TRUE)

  for (cas in list(
    list(nom = "échec attendu qui réussit", f = 'echec_attendu("corrigé", "#8", TRUE)', motif = "; 1 succès inattendu(s)"),
    list(nom = "fichier sans assertion", f = "x <- 1", motif = "sans aucune assertion"),
    list(nom = "bilan() dans un fichier", f = c('verifier("vrai", TRUE)', "bilan()"), motif = "bilan() interdit"))) {
    d <- dossier_temoin(list(test_a.R = 'verifier("vrai", TRUE)', test_b.R = cas$f))
    r <- lanceur(d, 2)
    verifier(sprintf("lanceur parallèle : %s -> code non nul, motif signalé", cas$nom),
             if (r$statut != 0L && contient(r, cas$motif)) TRUE else decrire(r))
    unlink(d, recursive = TRUE)
  }

  d <- dossier_temoin(list(test_a.R = 'verifier("vrai", TRUE)',
                           test_b.R = c(sprintf('loadNamespace("temoinhorsbase", lib.loc = %s)', deparse(lib_temoin)),
                                        'verifier("vrai", TRUE)')))
  r <- lanceur(d, 2)
  verifier("lanceur parallèle : espace de noms hors base chargé dans un fils -> code non nul au bilan",
           if (r$statut != 0L && contient(r, "chargés : temoinhorsbase")) TRUE else decrire(r))
  unlink(d, recursive = TRUE)
} else cat("  [sauté] lanceur parallèle : plateforme non POSIX, mode séquentiel seul\n")
unlink(c(lib_temoin, dirname(src_temoin)), recursive = TRUE)

d <- dossier_temoin(list(test_a.R = 'verifier("vrai", TRUE)'))
for (v in c("0", "deux", "-1")) {
  r <- lanceur(d, v)
  verifier(sprintf("lanceur : TABLEXP_FILS=%s -> code non nul, valeur refusée", v),
           if (r$statut != 0L && contient(r, "TABLEXP_FILS")) TRUE else decrire(r))
}
unlink(d, recursive = TRUE)

# #170 : sous la locale C, ligne « [sauté] » d'un fichier de test (cat()) et
# ligne d'un échec attendu à nom accentué écrites en octets UTF-8, sans
# « <U+00E9> », dans les deux modes.
e_aigu <- rawToChar(as.raw(c(0xc3, 0xa9)))
d <- dossier_octets(list(test_a.R = c(
  charToRaw('cat("  [sauté] d'), as.raw(c(0xc3, 0xa9)), charToRaw('tail\\n")\n'),
  charToRaw('echec_attendu("d'), as.raw(c(0xc3, 0xa9)), charToRaw('faut connu", "#170", FALSE)\n'))))
for (fils in if (POSIX) c(1, 2) else 1) {
  r <- lanceur(d, fils, env = "LC_ALL=C")
  verifier(sprintf("lanceur, LC_ALL=C, %s : lignes « [sauté] » et d'échec attendu en octets UTF-8, sans <U+00E9> (#170)",
                   if (fils == 1) "séquentiel" else "parallèle"),
           if (r$statut == 0L && contient(r, paste0("  [saut", e_aigu, "] d", e_aigu, "tail")) &&
               contient(r, paste0("[attendu] d", e_aigu, "faut connu {#170}")) && !contient(r, "<U+00E9>"))
             TRUE else decrire(r))
}
unlink(d, recursive = TRUE)

# #488 : cat_octets(), définie une fois dans le harnais. Sous la locale C, une
# chaîne marquée UTF-8 sort de la console en octets UTF-8 (sans « <U+00E9> ») ;
# pour un fichier (file =), la conduite de base::cat() est gardée (octets
# identiques à ceux de base::cat()) ; en locale UTF-8, octets inchangés.
temoin_cat <- c(
  'x <- rawToChar(as.raw(c(0xc3, 0xa9))); Encoding(x) <- "UTF-8"',
  'cat_octets("console:", x, "\n")',
  'f1 <- tempfile(); f2 <- tempfile()',
  'cat_octets("a", x, file = f1); base::cat("a", x, file = f2)',
  'cat_octets("b", x, file = f1, append = TRUE); base::cat("b", x, file = f2, append = TRUE)',
  'cat("fichier identique a base::cat :", identical(readBin(f1, "raw", 99L), readBin(f2, "raw", 99L)), "\n")',
  'bilan()')
for (loc in list(list(env = "LC_ALL=C", nom = "LC_ALL=C"), list(env = "LC_ALL=C.UTF-8", nom = "LC_ALL=C.UTF-8"))) {
  r <- temoin(temoin_cat, env = loc$env)
  verifier(sprintf("cat_octets, %s : console en octets UTF-8 sans <U+00E9>, fichier comme base::cat() (#488)", loc$nom),
           if (r$statut == 0L && contient(r, paste0("console: ", e_aigu)) && !contient(r, "<U+00E9>") &&
               contient(r, "fichier identique a base::cat : TRUE")) TRUE else decrire(r))
}

# #489 : les lignes de bilan de la comparaison aux références
# (imprimer_comparaison(), tests/reference/outils_reference.R, chargé par
# parse(encoding = "UTF-8")) écrites par cat_octets() : sous la locale C, octets
# UTF-8 sans « <U+00E9> » ni « <c3> » ; la batterie de reproductibilité
# l'emploie pour toute sa sortie console (cat <- cat_octets).
temoin_comparaison <- c(
  sprintf('for (e in parse(%s, encoding = "UTF-8", keep.source = FALSE)) eval(e, globalenv())',
          deparse(file.path(RACINE, "tests", "reference", "outils_reference.R"))),
  'g <- list(types = setNames(list("character"), CHEMIN_EMPREINTE_DONNEES), valeurs = setNames(list("abc"), CHEMIN_EMPREINTE_DONNEES))',
  'r <- comparer_references(g, g)',
  'cat_octets(imprimer_comparaison(r, sprintf("  -- %s : objet recalcul\\u00e9 (r\\u00e9gime : %s)", "R1", "constat")), sep = "\\n")',
  'bilan()')
for (loc in list(list(env = "LC_ALL=C", nom = "LC_ALL=C"), list(env = "LC_ALL=C.UTF-8", nom = "LC_ALL=C.UTF-8"))) {
  r <- temoin(temoin_comparaison, env = loc$env)
  verifier(sprintf("cat_octets, %s : lignes de imprimer_comparaison() en octets UTF-8, sans <U+ ni <c3> (#489)", loc$nom),
           if (r$statut == 0L && contient(r, paste0("objet recalcul", e_aigu, " (r", e_aigu, "gime : constat)")) &&
               contient(r, paste0("R", e_aigu, "gime de la comparaison : strict")) &&
               contient(r, paste0("Bilan : 1 grandeur(s) compar", e_aigu, "e(s)")) &&
               !contient(r, "<U+") && !contient(r, "<c3>")) TRUE else decrire(r))
}

# --- natures d'un échec attendu (audit de #8, m3) ----------------------------

refus_temoin <- 'structure(class = c("refus_tablexp", "error", "condition"), list(message = "refus", call = NULL, motif = "role_absent"))'
for (cas in list(
  list(nom = "erreur ordinaire", expr = 'stop("panne")', opt = "", code0 = FALSE),
  list(nom = "erreur ordinaire, erreur_quelconque = TRUE", expr = 'stop("panne")',
       opt = ", erreur_quelconque = TRUE", code0 = TRUE, nature = "1 par erreur quelconque"),
  list(nom = "refus sans motif attendu", expr = sprintf("stop(%s)", refus_temoin), opt = "",
       code0 = TRUE, nature = "1 par refus"),
  list(nom = "refus du motif attendu", expr = sprintf("stop(%s)", refus_temoin),
       opt = ', motif = "role_absent"', code0 = TRUE, nature = "1 par refus"),
  list(nom = "refus d'un autre motif", expr = sprintf("stop(%s)", refus_temoin),
       opt = ', motif = "autre_motif"', code0 = FALSE),
  list(nom = "valeur FALSE", expr = "FALSE", opt = "", code0 = TRUE, nature = "1 par valeur")
)) {
  r <- temoin(c(sprintf('echec_attendu("défaut", "#8", %s%s)', cas$expr, cas$opt), "bilan()"))
  verifier(sprintf("échec attendu, %s -> code %s", cas$nom, if (cas$code0) "0" else "non nul"),
           if ((r$statut == 0L) != cas$code0) paste("code", r$statut, ":", paste(r$sortie, collapse = " | "))
           else if (!is.null(cas$nature) && !any(grepl(cas$nature, r$sortie, fixed = TRUE, useBytes = TRUE)))
             "nature non décomptée au bilan" else TRUE)
}

# --- réutilisation d'une bibliothèque (audit de #8, M1) ----------------------

# Copie de l'arbre source (DESCRIPTION, NAMESPACE, R/ et, s'il existe, inst/,
# qui entre dans empreinte_source() : tables embarquées, ADR 0018) ; le témoin appelle
# installer_tablexp() sur la copie avec la bibliothèque de la batterie,
# transmise par executer_rscript() (TABLEXP_BIBLIOTHEQUE).
copie_source <- function(modifier = NULL) {
  d <- tempfile("source_temoin_"); dir.create(file.path(d, "R"), recursive = TRUE)
  file.copy(file.path(RACINE, c("DESCRIPTION", "NAMESPACE", "LICENSE")), d)
  file.copy(list.files(file.path(RACINE, "R"), full.names = TRUE), file.path(d, "R"))
  if (dir.exists(file.path(RACINE, "inst"))) file.copy(file.path(RACINE, "inst"), d, recursive = TRUE)
  if (!is.null(modifier)) modifier(d)
  d
}
installe <- function(d) temoin(c(sprintf("installer_tablexp(%s)", deparse(d)), 'verifier("vrai", TRUE)', "bilan()"))

d <- copie_source()
r <- installe(d)
verifier("bibliothèque fournie, arbre identique -> réutilisée, code 0",
         r$statut == 0L && any(grepl("empreinte de l'arbre identique", r$sortie, fixed = TRUE, useBytes = TRUE)))
unlink(d, recursive = TRUE)
d <- copie_source(function(d) cat("f_ajoutee <- function() 1\n", file = file.path(d, "R", "outils.R"), append = TRUE))
r <- installe(d)
verifier("bibliothèque fournie, arbre modifié -> réinstallée, code 0",
         r$statut == 0L && any(grepl("réinstallation", r$sortie, fixed = TRUE, useBytes = TRUE)))
unlink(d, recursive = TRUE)
d <- copie_source(function(d) cat("f_cassee <- function( {\n", file = file.path(d, "R", "outils.R"), append = TRUE))
r <- installe(d)
verifier("bibliothèque fournie, arbre cassé -> réinstallation en échec, code non nul",
         r$statut != 0L && any(grepl("réinstallation", r$sortie, fixed = TRUE, useBytes = TRUE)))
unlink(d, recursive = TRUE)

# --- proche() et noms d'assertion (audit de #8, m6) --------------------------

verifier("proche() : Inf égal à Inf", isTRUE(proche(c(1, Inf, -Inf), c(1, Inf, -Inf), rel = 0, abs = 0)))
verifier("proche() : Inf différent de -Inf", is.character(proche(Inf, -Inf, rel = 1, abs = 1)))
verifier("proche() : Inf différent d'un fini", is.character(proche(Inf, 1, rel = 1, abs = 1)))
verifier("proche() : NaN distingué de NA", is.character(proche(NaN, NA_real_, rel = 0, abs = 0)))
verifier("proche() : NaN égal à NaN, NA égal à NA",
         isTRUE(proche(c(NaN, NA), c(NaN, NA), rel = 0, abs = 0)))
r <- temoin(c('verifier(c("a", "b"), TRUE)', "bilan()"))
verifier("témoin : nom d'assertion de longueur 2 -> code non nul", r$statut != 0L)

# --- nom de test sans durée mesurée (#487) -----------------------------------

# Un nom qui contient une durée mesurée (nombre décimal à point suivi de « s »)
# est un ECHEC, quel que soit le résultat de l'expression, y compris pour un
# échec attendu ; les bornes écrites en dur (entier, virgule décimale) passent.
# Les noms ci-dessous sont des littéraux de témoins : aucun ne contient lui-même
# une durée à point décimal suivie de « s ».
r <- temoin(c('verifier(sprintf("constat ; graine 1 ; %.1f s)", 0.9), TRUE)', "bilan()"))
verifier("témoin : nom qui contient une durée mesurée en fin de parenthèse -> code non nul, 1 échec, message explicite",
         r$statut != 0L && grepl("; 1 échec(s) ;", ligne_bilan(r), fixed = TRUE, useBytes = TRUE) &&
           any(grepl("durée mesurée", r$sortie, fixed = TRUE, useBytes = TRUE)))
r <- temoin(c('verifier(sprintf("constat ; %.2f s", 12.4), TRUE)', "bilan()"))
verifier("témoin : nom qui se termine par une durée mesurée -> code non nul", r$statut != 0L)
r <- temoin(c('verifier(sprintf("C3a (valeur calculée, %.2f s) = spécification", 0.05), TRUE)', "bilan()"))
verifier("témoin : nom qui contient une durée mesurée au milieu -> code non nul", r$statut != 0L)
r <- temoin(c('echec_attendu(sprintf("défaut ; %.1f s", 3.1), "#8", FALSE)', "bilan()"))
verifier("témoin : échec attendu dont le nom contient une durée mesurée -> code non nul", r$statut != 0L)
r <- temoin(c('verifier("python3 dort 5 s, délai 1 s ; texte « n.n s » (2,5 s) ; 30 s par appel ; 5 s)", TRUE)',
              'verifier("seconde : 1.5 secondes de borne", TRUE)', "bilan()"))
verifier("témoin : bornes écrites en dur (entier, virgule décimale, mot « secondes ») -> code 0",
         r$statut == 0L && grepl("; 0 échec(s) ;", ligne_bilan(r), fixed = TRUE, useBytes = TRUE))
r <- temoin(c('verifier("seuil 1.5 série ; écart 2.5 s.e. ; v 1.5 sé ; 0.5 sd", TRUE)', "bilan()"))
verifier("témoin : « 1.5 série », « 2.5 s.e. », « 1.5 sé », « 0.5 sd » ne sont pas des durées -> code 0",
         r$statut == 0L && grepl("; 0 échec(s) ;", ligne_bilan(r), fixed = TRUE, useBytes = TRUE))
verifier("MOTIF_DUREE_MESUREE : durées reconnues (fin, espace, virgule, parenthèse, point-virgule, point final), faux amis écartés",
         all(grepl(MOTIF_DUREE_MESUREE, c("c 1.5 s", "c 1.5 s,", "c 1.5 s)", "c ; 0.9 s)", "c 1.5 s ;", "c 1.5 s."), useBytes = TRUE)) &&
           !any(grepl(MOTIF_DUREE_MESUREE, c("seuil 1.5 sé", "v 1.5 série", "R 4.3.3 sur", "0.5 sd", "écart 2.5 s.e.", "5 s", "2,5 s"), useBytes = TRUE)))
verifier("MOTIF_DUREE_MESUREE : forme collée, notation scientifique, espace insécable, saut de ligne final ou médian, point-virgule collé reconnus ; entiers, « 1e5 série », « 12s », « 1e-3 sd » écartés",
         all(grepl(MOTIF_DUREE_MESUREE, c("c 1.5s", "c ; 1.5s)", "c 1e-3 s", "c 1.23e-02 s)", "c 1.5E3s", "c 1.5\u00a0s", "c 1.5 s\n", "c 1.5 s.\n", "c 1.5 s \n", "c 1.5s;", "c 1.5 s\nsuite"), useBytes = TRUE)) &&
           !any(grepl(MOTIF_DUREE_MESUREE, c("c 5 s", "c 30 s par appel", "c 12s", "c 1e5 série", "c 1e-3 sd", "c 1.5 s.e.\n", "c 1.5 secondes"), useBytes = TRUE)))
verifier("MOTIF_DUREE_MESUREE : tabulation et retour chariot en milieu de nom reconnus après la durée (classe médiane ; #507) ; « s » suivi d'une lettre après eux écarté",
         all(grepl(MOTIF_DUREE_MESUREE, c("c 1.5 s\tsuite", "c 1.5s\tsuite", "c 1.5 s\rsuite", "c 1.5s\rsuite", "c ; 1.5 s\t)"), useBytes = TRUE)) &&
           !any(grepl(MOTIF_DUREE_MESUREE, c("c 1.5 sé\tsuite", "c 1.5 série\rsuite", "c 5 s\tsuite", "c 5 s\rsuite"), useBytes = TRUE)))
r <- temoin(c('verifier("durées collée 1.5s ; scientifique 1.2e-3 s", TRUE)', "bilan()"))
verifier("témoin : durée collée ou en notation scientifique dans un nom -> code non nul",
         r$statut != 0L && any(grepl("durée mesurée", r$sortie, fixed = TRUE, useBytes = TRUE)))
# Valeur de retour : le statut enregistré (nom à durée mesurée -> FALSE, bien que expr vaille TRUE).
r <- temoin(c('a <- verifier(sprintf("c ; %.1f s", 0.9), TRUE)', 'b <- verifier("c sans durée", TRUE)',
              'c <- echec_attendu(sprintf("d ; %.1f s", 0.9), "#8", FALSE)', 'e <- echec_attendu("d sans durée", "#8", FALSE)',
              'cat("RETOUR", a, b, c, e, "\n")', "bilan()"))
verifier("verifier() et echec_attendu() rendent le statut enregistré : FALSE pour un nom à durée mesurée, TRUE sinon (ok, attendu)",
         any(grepl("RETOUR FALSE TRUE FALSE TRUE", r$sortie, fixed = TRUE, useBytes = TRUE)))
verifier("avec_duree() : durée insérée avant la parenthèse finale, ou ajoutée en fin sans parenthèse",
         identical(avec_duree("constat (a ; b)", 1.234), "constat (a ; b ; 1.2 s)") &&
           identical(avec_duree("constat (a ; b)", 1.234, chiffres = 2L), "constat (a ; b ; 1.23 s)") &&
           identical(avec_duree("constat (a ; b)", 1.234, parenthese = FALSE), "constat (a ; b) ; 1.2 s"))
verifier("avec_duree() : la ligne sans durée, sans parenthèse finale, est refusée si parenthese = TRUE",
         inherits(tryCatch(avec_duree("constat", 1), error = function(e) e), "error"))
verifier("avec_duree() : la ligne qu'elle rend n'est pas un nom admis, la ligne qu'elle prend en est un",
         grepl(MOTIF_DUREE_MESUREE, avec_duree("constat (a)", 0.9), useBytes = TRUE) &&
           !grepl(MOTIF_DUREE_MESUREE, "constat (a)", useBytes = TRUE))

# --- constats résiduels d'audit de #8 (R1, R4, R5, R6, valeurs d'echec_attendu)

# R1 : bilan() neutralisé dans un fichier de test.
d <- dossier_temoin(list(test_temoin.R = c('verifier("vrai", TRUE)', "bilan()")))
r <- executer_rscript(LANCEUR, c("--dossier", shQuote(d)))
verifier("lanceur : bilan() dans un fichier de test -> code non nul, motif signalé",
         if (r$statut == 0L) "code de sortie 0"
         else if (!any(grepl("bilan() interdit", r$sortie, fixed = TRUE, useBytes = TRUE)))
           paste("motif non signalé :", paste(r$sortie, collapse = " | ")) else TRUE)
unlink(d, recursive = TRUE)

# R4 : proche() refuse les comparaisons sans objet ou mal déclarées.
verifier("proche() : chaîne contre nombre -> écart décrit (pas d'égalité par as.numeric)",
         is.character(proche("1", 1, rel = 0, abs = 0)))
verifier("proche() : NULL contre NULL -> écart décrit", is.character(proche(NULL, NULL, rel = 0, abs = 0)))
verifier("proche() : longueur 0 des deux côtés -> écart décrit",
         is.character(proche(numeric(0), numeric(0), rel = 0, abs = 0)))
verifier("proche() : logique admis (TRUE contre 1)", isTRUE(proche(TRUE, 1, rel = 0, abs = 0)))
for (tol in list(list(rel = NA_real_, abs = 0), list(rel = 0, abs = -1), list(rel = c(0, 1), abs = 0),
                 list(rel = "0", abs = 0)))
  verifier(sprintf("proche() : tolérances rel = %s, abs = %s -> erreur", deparse(tol$rel), deparse(tol$abs)),
           inherits(tryCatch(proche(1, 1, rel = tol$rel, abs = tol$abs), error = function(e) e), "error"))

# Valeurs d'echec_attendu() : ni FALSE ni chaîne -> ECHEC, comme verifier().
for (v in c("NA", "1", "list(FALSE)", "character(0)")) {
  r <- temoin(c(sprintf('echec_attendu("défaut", "#8", %s)', v), "bilan()"))
  verifier(sprintf("échec attendu qui rend %s -> code non nul (ECHEC)", v),
           r$statut != 0L && grepl("; 1 échec(s) ;", ligne_bilan(r), fixed = TRUE, useBytes = TRUE))
}

# R5 : empreinte de l'arbre installable (inst/, data/, src/, sous-dossiers).
d <- copie_source()
e0 <- empreinte_source(d)
dir.create(file.path(d, "inst", "extdata"), recursive = TRUE)
writeLines("a", file.path(d, "inst", "extdata", "table.csv"))
e1 <- empreinte_source(d)
writeLines("b", file.path(d, "inst", "extdata", "table.csv"))
e2 <- empreinte_source(d)
dir.create(file.path(d, "data")); writeLines("x", file.path(d, "data", "jeu.R"))
dir.create(file.path(d, "src")); writeLines("/* */", file.path(d, "src", "f.c"))
e3 <- empreinte_source(d)
verifier("empreinte_source() : change quand inst/ apparaît, quand un fichier d'inst/ change, quand data/ et src/ apparaissent",
         length(unique(c(e0, e1, e2, e3))) == 4L)
unlink(file.path(d, c("data", "src")), recursive = TRUE)
r <- installe(d)
verifier("bibliothèque fournie, fichier d'inst/ ajouté -> réinstallée, code 0",
         r$statut == 0L && any(grepl("réinstallation", r$sortie, fixed = TRUE, useBytes = TRUE)))
unlink(d, recursive = TRUE)

# R6 : sorties délibérées sans le message de la garde .Last.
GARDE <- "sortie du processus avant la ligne de bilan"
d <- copie_source(function(d) cat("f_cassee <- function( {\n", file = file.path(d, "R", "outils.R"), append = TRUE))
r <- installe(d)
verifier("installation en échec : code non nul, sans le message de la garde de sortie",
         r$statut != 0L && any(grepl("ECHEC : installation", r$sortie, fixed = TRUE, useBytes = TRUE)) &&
           !any(grepl(GARDE, r$sortie, fixed = TRUE, useBytes = TRUE)))
unlink(d, recursive = TRUE)
r <- executer_rscript(file.path(RACINE, "tests", "concordance_doc_moteur.R"), c("--strict", "--latex"))
verifier("concordance, option sans valeur : code non nul, sans le message de la garde de sortie",
         r$statut != 0L && any(grepl("option --latex sans valeur", r$sortie, fixed = TRUE, useBytes = TRUE)) &&
           !any(grepl(GARDE, r$sortie, fixed = TRUE, useBytes = TRUE)))
r <- temoin(c('verifier("faux", FALSE)', "bilan()"))
verifier("bilan() en échec : code non nul, sans le message de la garde de sortie",
         r$statut != 0L && !any(grepl(GARDE, r$sortie, fixed = TRUE, useBytes = TRUE)))

# --- locale UTF-8 sondée et variables d'environnement (#34) -------------------

# poser_environnement() : pose puis restaure (variable absente, variable
# existante, valeur contenant « = »).
local({
  Sys.setenv(TABLEXP_TEMOIN_B = "avant")
  Sys.unsetenv("TABLEXP_TEMOIN_A")
  restaurer <- poser_environnement(c("TABLEXP_TEMOIN_A=1=2", "TABLEXP_TEMOIN_B=apres"))
  pose <- Sys.getenv(c("TABLEXP_TEMOIN_A", "TABLEXP_TEMOIN_B"), unset = NA)
  restaurer()
  restaure <- Sys.getenv(c("TABLEXP_TEMOIN_A", "TABLEXP_TEMOIN_B"), unset = NA)
  Sys.unsetenv("TABLEXP_TEMOIN_B")
  verifier("poser_environnement() : variables posées, valeur avec « = » conservée",
           identical(unname(pose), c("1=2", "apres")))
  verifier("poser_environnement() : variable absente retirée, variable existante restaurée",
           identical(unname(restaure), c(NA, "avant")))
  verifier("poser_environnement() : liste vide -> restauration sans effet",
           is.null(poser_environnement(character(0))()))
})

# locale_utf8_disponible() : aucune candidate disponible -> "" (le test de la
# batterie de reproductibilité échoue alors explicitement), LC_CTYPE restaurée.
# Candidates inventées avec un modificateur « @tablexp » : refusées par setlocale
# sous glibc (locale non installée) comme par l'UCRT de Windows (mesuré), alors
# que l'UCRT accepte des noms de pays inventés comme « xx_XX.UTF-8 » (#102).
r <- temoin(c('LOCALES_UTF8 <- c("xx_XX.UTF-8@tablexp", "yy_YY.utf8@tablexp")',
              'avant <- Sys.getlocale("LC_CTYPE")',
              'cat("DISPO[", locale_utf8_disponible(), "] RESTAUREE ", identical(Sys.getlocale("LC_CTYPE"), avant), "\\n", sep = "")',
              'verifier("vrai", TRUE)', "bilan()"))
verifier("locale_utf8_disponible() : aucune candidate disponible -> chaîne vide, LC_CTYPE restaurée",
         any(grepl("DISPO[] RESTAUREE TRUE", r$sortie, fixed = TRUE, useBytes = TRUE)))
# Une candidate disponible est rendue, sans changer LC_CTYPE.
r <- temoin(c('avant <- Sys.getlocale("LC_CTYPE")',
              'l <- locale_utf8_disponible()',
              'cat("DANS_LISTE ", l %in% c(LOCALES_UTF8, ""), " RESTAUREE ", identical(Sys.getlocale("LC_CTYPE"), avant), "\\n", sep = "")',
              'verifier("vrai", TRUE)', "bilan()"))
verifier("locale_utf8_disponible() : rend une candidate de LOCALES_UTF8 (ou une chaîne vide), LC_CTYPE restaurée",
         any(grepl("DANS_LISTE TRUE RESTAUREE TRUE", r$sortie, fixed = TRUE, useBytes = TRUE)))

# installer_tablexp() : LC_ALL posée le temps de R CMD INSTALL puis restaurée
# (arbre modifié, donc réinstallation).
d <- copie_source(function(d) cat("f_ajoutee <- function() 1\n", file = file.path(d, "R", "outils.R"), append = TRUE))
# Le témoin est lancé en session LC_ALL=C (hors UTF-8, quelle que soit la
# session de la batterie) : la pose a donc lieu aussi sur la CI.
r <- temoin(c(sprintf("installer_tablexp(%s)", deparse(d)),
              'cat("LC_ALL_APRES[", Sys.getenv("LC_ALL", unset = "<non posee>"), "]\\n", sep = "")',
              'verifier("vrai", TRUE)', "bilan()"), env = "LC_ALL=C")
verifier("installer_tablexp() : session LC_ALL=C, réinstallation sous une locale UTF-8, LC_ALL=C restaurée après R CMD INSTALL",
         r$statut == 0L && any(grepl("réinstallation", r$sortie, fixed = TRUE, useBytes = TRUE)) &&
           any(grepl("(R CMD INSTALL sous LC_ALL=", r$sortie, fixed = TRUE, useBytes = TRUE)) &&
           any(grepl("LC_ALL_APRES[C]", r$sortie, fixed = TRUE, useBytes = TRUE)))
unlink(d, recursive = TRUE)
