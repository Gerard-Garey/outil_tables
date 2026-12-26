# -----------------------------------------------------------------------------
#  tests/unitaires/test_controles_depot_ci.R : scripts de tests/controles/ de
#  l'invariant des recettes, de la pondération, des locales, de l'identité des
#  batteries, de la plateforme et des commits d'une empreinte du code, sur le
#  dépôt et sur des témoins (issue #8, critères d'acceptation). Seconde part de
#  l'ancien test_controles.R (#478) ; chaque script est exécuté comme en CI,
#  dans un sous-processus Rscript, et jugé sur son code de sortie.
#  Nature des attendus : valeurs exactes (codes de sortie, écarts relevés).
# -----------------------------------------------------------------------------

# Aide commune (tests/unitaires/aide_controles.R : CONTROLES, controle(), echoue(),
# echoue_tous(), passe()), lue en UTF-8 quelle que soit la locale (#213), comme
# les fichiers de test : analyser_fichier() est celle de tests/controles/
# lecture_utf8.R, chargée dans un local() (hors de l'environnement du fichier).
aide_cible_ <- environment()
local({
  sys.source(file.path(RACINE, "tests", "controles", "lecture_utf8.R"), envir = environment())
  for (e in analyser_fichier(file.path(RACINE, "tests", "unitaires", "aide_controles.R"), FALSE)) eval(e, aide_cible_)
})
rm(aide_cible_)

# --- invariant des recettes (ADR 0016, point 4.4 ; #194, M380) ----------------
# Le script lit l'arbre d'analyse de R/ ; les témoins d'injection travaillent
# sur une copie de R/ dans tempfile() (R/ n'est jamais modifié) et les cas de
# règles sur un arbre fabriqué, sans lieu admis, par appel des fonctions du
# script.

verifier("invariant des recettes : passe sur R/ du dépôt", passe(controle("recettes_invariant.R")))
copie_R <- function() {
  d <- tempfile("R_copie_")
  dir.create(d)
  file.copy(list.files(file.path(RACINE, "R"), pattern = "\\.[Rr]$", full.names = TRUE), d)
  d
}
# Ajoute `lignes` à la fin du fichier de la copie ; rend le numéro de la première ligne ajoutée.
injecter <- function(d, fichier, lignes) {
  f <- file.path(d, fichier)
  n <- length(readLines(f, encoding = "UTF-8"))
  cat(c("", lignes), file = f, sep = "\n", append = TRUE)
  n + 2L
}
# Remplace `ancien` (fixe) par `nouveau` dans le fichier de la copie ; refuse si rien ne change.
remplacer <- function(d, fichier, ancien, nouveau) {
  f <- file.path(d, fichier)
  l <- readLines(f, encoding = "UTF-8")
  m <- gsub(ancien, nouveau, l, fixed = TRUE, useBytes = TRUE)
  stopifnot(!identical(l, m))
  writeLines(m, f, useBytes = TRUE)
}
recettes <- function(d) controle("recettes_invariant.R", shQuote(d))

d <- copie_R()
n <- injecter(d, "brut.R", c("fonction_injectee <- function(recette) {",
                             "  if (recette$recette == \"agregats\") 1 else 2", "}"))
r <- recettes(d)
verifier("invariant des recettes : échoue sur un `if (recette$recette == \"agregats\")` injecté dans brut.R (R3, fichier:ligne et fonction)",
         echoue(r, sprintf("brut.R:%d : fonction fonction_injectee : règle R3 : jeton recette$recette", n + 1L)))
verifier("invariant des recettes : le littéral de la comparaison injectée est relevé de même",
         echoue(r, sprintf("brut.R:%d : fonction fonction_injectee : règle R3 : jeton \"agregats\"", n + 1L)))
verifier("invariant des recettes : témoin R3 sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("recettes_invariant.R", shQuote(d)))
unlink(d, recursive = TRUE)

d <- copie_R()
n <- injecter(d, "brut.R", c("fonction_injectee <- function(recette) {",
                             "  switch(recette$recette, agregats = 1, stocks_successifs = 2, 3)", "}"))
r <- recettes(d)
verifier("invariant des recettes : échoue sur un `switch(recette$recette, ...)` injecté (R1, sujet)",
         echoue(r, sprintf("brut.R:%d : fonction fonction_injectee : règle R1 : jeton recette$recette", n + 1L)))
verifier("invariant des recettes : le même `switch` est relevé en R2 (étiquette de cas)",
         echoue(r, sprintf("brut.R:%d : fonction fonction_injectee : règle R2 : jeton stocks_successifs", n + 1L)))
unlink(d, recursive = TRUE)

# Règle non admise dans un lieu admis : R3 dans exposition_fenetres (admise en R1 et R2 seulement).
d <- copie_R()
remplacer(d, "exposition.R", "fs <- switch(recette$recette,",
          "if (recette$recette == \"agregats\") NULL\n  fs <- switch(recette$recette,")
verifier("invariant des recettes : échoue sur une règle non admise dans un lieu admis (R3 dans exposition_fenetres)",
         echoue(recettes(d), "fonction exposition_fenetres : règle R3 : jeton recette$recette"))
unlink(d, recursive = TRUE)
# Fonction voisine d'un lieu admis : l'admission est par nom de fonction exact.
d <- copie_R()
n <- injecter(d, "exposition.R", "exposition_fenetres_bis <- function(recette) switch(recette$recette, a = 1)")
verifier("invariant des recettes : échoue sur une fonction voisine d'un lieu admis (admission par nom de fonction exact)",
         echoue(recettes(d), sprintf("exposition.R:%d : fonction exposition_fenetres_bis : règle R1", n)))
unlink(d, recursive = TRUE)

# Admission devenue inutile : l'occurrence de controler_parametres_recette disparaît.
d <- copie_R()
remplacer(d, "construire_table.R", "cat_e$recette %in% recette$recette", "TRUE")
verifier("invariant des recettes : échoue sur une admission devenue inutile (retrait de l'occurrence de controler_parametres_recette)",
         echoue(recettes(d), "admission inutile : construire_table.R, fonction controler_parametres_recette"))
unlink(d, recursive = TRUE)
# Fonction renommée : occurrence hors lieu admis et admission inutile.
d <- copie_R()
remplacer(d, "construire_table.R", "controler_parametres_recette <- function(", "controler_parametres_recettes <- function(")
r <- recettes(d)
verifier("invariant des recettes : fonction admise renommée -> occurrence hors lieu admis",
         echoue(r, "fonction controler_parametres_recettes : règle R3 : jeton cat_e$recette"))
verifier("invariant des recettes : fonction admise renommée -> admission inutile",
         echoue(r, "admission inutile : construire_table.R, fonction controler_parametres_recette (règles R3)"))
unlink(d, recursive = TRUE)

# Catalogue : absent, mal placé, non littéral.
d <- copie_R()
remplacer(d, "donnees.R", "CATALOGUE_RECETTES <- data.frame(", "CATALOGUE_AUTRE <- data.frame(")
verifier("invariant des recettes : échoue si donnees.R n'a plus CATALOGUE_RECETTES",
         echoue(recettes(d), "CATALOGUE_RECETTES : affectation de premier niveau absente"))
unlink(d, recursive = TRUE)
d <- copie_R()
remplacer(d, "donnees.R", "recette = c(\"lignes_dates_completes\", \"agregats\", \"stocks_successifs\"),",
          "recette = c(\"lignes_dates_completes\", paste0(\"agre\", \"gats\"), \"stocks_successifs\"),")
verifier("invariant des recettes : échoue si l'argument recette du catalogue n'est pas un vecteur littéral",
         echoue(recettes(d), "pas un vecteur littéral de chaînes"))
unlink(d, recursive = TRUE)
d <- tempfile("R_vide_")
dir.create(d)
verifier("invariant des recettes : échoue si donnees.R est introuvable",
         echoue(recettes(d), "donnees.R introuvable"))
unlink(d, recursive = TRUE)

# Les noms sont lus dans le catalogue de la copie, jamais recopiés dans le script :
# une 4e recette du catalogue est relevée, un nom retiré ne l'est plus.
CATALOGUE_COPIE <- "recette = c(\"lignes_dates_completes\", \"agregats\", \"stocks_successifs\"),"
d <- copie_R()
remplacer(d, "donnees.R", CATALOGUE_COPIE,
          "recette = c(\"lignes_dates_completes\", \"agregats\", \"stocks_successifs\", \"recette_temoin\"),")
n <- injecter(d, "brut.R", "fonction_injectee <- function(x) x == \"recette_temoin\"")
verifier("invariant des recettes : une 4e recette ajoutée au catalogue est relevée en R3 (noms lus dans le catalogue)",
         echoue(recettes(d), sprintf("brut.R:%d : fonction fonction_injectee : règle R3 : jeton \"recette_temoin\"", n)))
unlink(d, recursive = TRUE)
d <- copie_R()
remplacer(d, "donnees.R", CATALOGUE_COPIE,
          "recette = c(\"lignes_dates_completes\", \"stocks_successifs\"),")
n <- injecter(d, "brut.R", "fonction_injectee <- function(x) x == \"agregats\"")
r <- recettes(d)
verifier("invariant des recettes : un nom retiré du catalogue n'est plus relevé (aucun écart en brut.R)",
         !any(grepl("brut.R:", r$sortie, fixed = TRUE, useBytes = TRUE)))
verifier("invariant des recettes : un nom retiré du catalogue retire aussi les occurrences admises qui le portaient (simuler_portefeuille : admission inutile)",
         echoue(r, "admission inutile : simulation.R, fonction simuler_portefeuille"))
unlink(d, recursive = TRUE)

# Littéraux isolés, lecture pour inscription et comparaisons voisines : aucun écart.
d <- copie_R()
injecter(d, "brut.R", c("fonction_isolee <- function(recette, forme) {",
                        "  famille <- \"agregats\"",
                        "  cles <- c(\"stocks_successifs\", \"autre\")",
                        "  list(recette = recette$recette, seam = recette$seam, f = forme$nom)",
                        "  if (recette$seam == \"fenetres\" && forme$nom == \"autre\") sprintf(\"%s\", recette$recette)",
                        "}"))
verifier("invariant des recettes : un littéral isolé, une inscription de recette$recette et une comparaison sur une propriété ne sont pas relevés",
         passe(recettes(d)))
unlink(d, recursive = TRUE)

# Règles sur un arbre fabriqué, sans lieu admis (appel direct des fonctions du script).
env_recettes <- new.env()
sys.source(file.path(CONTROLES, "recettes_invariant.R"), envir = env_recettes)
CAT_TEMOIN <- "CATALOGUE_RECETTES <- data.frame(recette = c(\"lignes_dates_completes\", \"agregats\", \"stocks_successifs\"), x = 1)"
arbre_recettes <- function(...) {
  d <- tempfile("arbre_recettes_")
  dir.create(d)
  writeLines(CAT_TEMOIN, file.path(d, "donnees.R"))
  writeLines(c(...), file.path(d, "autre.R"))
  d
}
releve <- function(...) {
  d <- arbre_recettes(...)
  on.exit(unlink(d, recursive = TRUE))
  o <- env_recettes$analyser_recettes(d, env_recettes$LIEUX_ADMIS[0L, ])$occurrences
  o <- o[o$fichier == "autre.R", ]
  sort(sprintf("%s %s", o$regle, o$jeton))
}
for (cas in list(
  list(code = "f <- function(x) x == \"agregats\"", attendu = "R3 \"agregats\""),
  list(code = "f <- function(x) \"agregats\" != x", attendu = "R3 \"agregats\""),
  list(code = "f <- function(x) x %in% c(\"lignes_dates_completes\", \"autre\")", attendu = "R3 \"lignes_dates_completes\""),
  list(code = "f <- function(x) identical(x, \"agregats\")", attendu = "R3 \"agregats\""),
  list(code = "f <- function(x) match(x, c(\"agregats\", \"stocks_successifs\"))",
       attendu = c("R3 \"agregats\"", "R3 \"stocks_successifs\"")),
  list(code = "f <- function(x) is.element(\"stocks_successifs\", x)", attendu = "R3 \"stocks_successifs\""),
  list(code = "f <- function(r, y) r$recette == y", attendu = "R3 r$recette"),
  list(code = "f <- function(r, y) y != r[[\"recette\"]]", attendu = "R3 r[[\"recette\"]]"),
  list(code = "f <- function(r, y) identical(r$recette, y)", attendu = "R3 r$recette"),
  list(code = "f <- function(r, y) (r$recette) == y", attendu = "R3 r$recette"),
  list(code = "f <- function(r, y) g(r)$recette %in% y", attendu = "R3 g(r)$recette"),
  list(code = "f <- function(r, y) base::match(r$recette, y)", attendu = "R3 r$recette"),
  list(code = "f <- function(r) switch(r$recette, a = 1)", attendu = "R1 r$recette"),
  list(code = "f <- function(r) switch(EXPR = r[[\"recette\"]], a = 1)", attendu = "R1 r[[\"recette\"]]"),
  list(code = "f <- function(r) base::switch(r$recette, 1)", attendu = "R1 r$recette"),
  list(code = "f <- function(r, y) r$`recette` == y", attendu = "R3 r$`recette`"),
  list(code = "f <- function(r) switch(r$recette, `agregats` = 1, 2)",
       attendu = c("R1 r$recette", "R2 agregats")),
  list(code = "f <- function(x) switch(x, agregats = 1, \"stocks_successifs\" = , 2)",
       attendu = c("R2 agregats", "R2 stocks_successifs")),
  list(code = "f <- function(x, r) switch(x, a = r$recette == \"agregats\")",
       attendu = c("R3 \"agregats\"", "R3 r$recette"))
)) verifier(sprintf("invariant des recettes : règle relevée sur « %s »", cas$code),
            if (identical(releve(cas$code), sort(cas$attendu))) TRUE
            else paste("relevé :", paste(releve(cas$code), collapse = " | ")))
for (code in c("f <- function(x) x <- \"agregats\"",
               "f <- function(x) list(famille = \"agregats\", cle = c(\"stocks_successifs\", \"autre\"))",
               "f <- function(r) r$recette",
               "f <- function(r) paste(r$recette, r$seam)",
               "f <- function(r) list(recette = r$recette)",
               "f <- function(x) switch(x, a = 1, 2)",
               "f <- function(x) switch(x, 1, 2)",
               "f <- function(x) x == \"autre\"",
               "f <- function(x, y) x == y",
               "f <- function(x) x$nom == y$nom",
               "f <- function(r) r$seam == \"fenetres\"",
               "f <- function(r) r$recettes == 1",
               "f <- function(r) r$recette[1L]",
               "f <- function(x) x %in% c(\"autre\", \"x\")",
               "f <- function(x) paste0(x, \"agregats\") == \"y\"",
               "f <- function(x) switch(x, a = \"agregats\")",
               "# if (x == \"agregats\") 1",
               "f <- function(x) \"if (x == 'agregats') 1\""))
  verifier(sprintf("invariant des recettes : non relevé sur « %s »", code),
           if (identical(releve(code), character(0))) TRUE
           else paste("relevé :", paste(releve(code), collapse = " | ")))
# Fonction englobante : définition de premier niveau, fonction locale comprise.
englobante <- function(...) {
  d <- arbre_recettes(...)
  on.exit(unlink(d, recursive = TRUE))
  o <- env_recettes$analyser_recettes(d, env_recettes$LIEUX_ADMIS[0L, ])$occurrences
  o <- o[o$fichier == "autre.R", ]
  sprintf("%d:%s", o$ligne, o$fonction)
}
verifier("invariant des recettes : fonction englobante = définition de premier niveau (fonction locale, `=`, constante, hors affectation)",
         identical(englobante("f <- function() {", "  h <- function(x) x == \"agregats\"", "  h(1)", "}",
                              "g = function(x) x == \"agregats\"",
                              "K <- list(a = (1 == \"agregats\"))",
                              "if (TRUE == \"agregats\") 1"),
                   c("2:f", "5:g", "6:K", "7:<premier niveau>")))

# --- pondération hors de donnees.R (ADR 0027, point 2 ; #631) -----------------
# Les formes reconnues et l'admission sont éprouvées par les témoins que le
# script rejoue lui-même à chaque exécution ; ici, le dépôt et une injection.

verifier("pondération hors de donnees.R : passe sur R/ du dépôt", passe(controle("ponderation_hors_donnees.R")))
d <- copie_R()
n <- injecter(d, "brut.R", c("fonction_injectee <- function(exposition) {",
                             "  if (is.null(exposition$montant_maximal)) 1 else 2", "}"))
verifier("pondération hors de donnees.R : échoue sur un `is.null(exposition$montant_maximal)` injecté dans brut.R (R2, fichier:ligne et fonction)",
         echoue(controle("ponderation_hors_donnees.R", shQuote(d)),
                sprintf("brut.R:%d : fonction fonction_injectee : règle R2 : « montant_maximal » (is.null)", n + 1L)))
verifier("pondération hors de donnees.R : témoin sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("ponderation_hors_donnees.R", shQuote(d)))
unlink(d, recursive = TRUE)

# --- tablexp sous la locale C (issue #66) -------------------------------------
# Le contrôle complet (deux installations, tous les plans de plans_reference()
# sous C et sous UTF-8) dure une trentaine de secondes : il est une étape de la
# CI, non rejouée ici. Seul le chemin d'échec bon marché l'est : une racine sans
# package sort en code 1 et nomme l'installation en échec.

racine_sans_package <- tempfile("racine_sans_package_")
dir.create(racine_sans_package)
verifier("locale C : racine sans package -> échec, installation sous LC_ALL=C nommée",
         echoue(controle("locale_c.R", shQuote(racine_sans_package)), "installation sous LC_ALL=C en échec"))
verifier("locale C : racine sans package sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("locale_c.R", shQuote(racine_sans_package)))
unlink(racine_sans_package, recursive = TRUE)

# locale_c.R sourcé ne fait que définir (sa dernière ligne ne lance principal()
# que hors de toute fonction, sys.nframe() == 0L). LOCALES_UTF8 y est dupliquée
# du harnais : l'égalité est contrôlée ici. ecart_octets() (message d'écart de
# la comparaison octet à octet) n'est pas atteinte par le chemin d'échec bon
# marché ci-dessus : attendus écrits à la main.
# Chargement par parse(encoding = "UTF-8"), comme le harnais lit les tests
# (tests/test_unitaires.R) : sys.source() sans encodage laisse les littéraux
# non ASCII de locale_c.R « unknown » alors que les attendus ci-dessous sont
# marqués UTF-8, et identical() rend alors FALSE sous la locale C (issue #81).
# La garde sys.nframe() == 0L reste sans effet : eval() ouvre un cadre.
env_locale_c <- new.env()
for (expr_ in parse(file.path(CONTROLES, "locale_c.R"), encoding = "UTF-8")) eval(expr_, env_locale_c)
verifier("locale C : sourcé, locale_c.R ne définit que des fonctions et constantes ; LOCALES_UTF8 identique à celle du harnais",
         identical(env_locale_c$LOCALES_UTF8, LOCALES_UTF8) && is.function(env_locale_c$ecart_octets) &&
           is.function(env_locale_c$locale_utf8_disponible) &&
           identical(env_locale_c$locale_utf8_disponible(), locale_utf8_disponible()) &&
           identical(env_locale_c$LOCALE_INVENTEE, LOCALE_INVENTEE) &&
           identical(deparse(env_locale_c$locale_utf8_disponible), deparse(locale_utf8_disponible)))
octets_ <- function(t) charToRaw(t)
verifier("locale C : ecart_octets() — textes identiques (le premier octet « différent » est celui qui suit la fin)",
         identical(env_locale_c$ecart_octets(octets_("ab\ncd\n"), octets_("ab\ncd\n")),
                   "longueurs 6 et 6 octets ; premier octet différent : 7 (ligne 3)"))
verifier("locale C : ecart_octets() — premier octet différent à la ligne 2",
         identical(env_locale_c$ecart_octets(octets_("ab\ncd\n"), octets_("ab\nXd\n")),
                   "longueurs 6 et 6 octets ; premier octet différent : 4 (ligne 2)"))
verifier("locale C : ecart_octets() — longueurs inégales à préfixe commun (premier octet différent = premier octet manquant)",
         identical(env_locale_c$ecart_octets(octets_("ab\ncd"), octets_("ab\ncd\nef")),
                   "longueurs 5 et 8 octets ; premier octet différent : 6 (ligne 2)") &&
           identical(env_locale_c$ecart_octets(octets_("ab\ncd\nef"), octets_("ab\ncd")),
                     "longueurs 8 et 5 octets ; premier octet différent : 6 (ligne 2)"))

# --- tablexp sous une locale latin-1 (issue #115) -------------------------------
# Comme pour la locale C : le contrôle complet (deux installations, tous les
# plans de plans_reference() et quatre jeux de segments sous latin-1 et sous
# UTF-8) est une étape de la CI, non rejouée ici. Chemins d'échec bon marché :
# racine sans package (la locale est générée par localedef, l'installation sous
# latin-1 échoue et est nommée) ; localedef introuvable (PATH réduit à sh, sed,
# uname, rm, que le script R lance) : échec nommé, jamais un saut silencieux du
# contrôle.
# Ces deux tests dépendent de l'environnement et se sautent, avec leur raison,
# quand il ne le permet pas : le premier hors POSIX ou si la locale latin-1 ne
# peut pas être générée (critère de locale_latin1.R : generer_locale_latin1()
# réussit) ; le second hors POSIX, sans sh, sed, uname ou rm, ou si un lien
# symbolique échoue (privilèges requis sous Windows).

env_latin1 <- new.env()
for (expr_ in parse(file.path(CONTROLES, "locale_latin1.R"), encoding = "UTF-8")) eval(expr_, env_latin1)

raison_saut <- if (.Platform$OS.type != "unix") "plateforme non POSIX" else
  if (!nzchar(Sys.which("localedef"))) "localedef introuvable" else
  if (!nzchar(env_latin1$locale_utf8_disponible())) "aucune locale UTF-8 disponible" else {
    dossier_ <- tempfile("locale_generee_"); dir.create(dossier_)
    g_ <- env_latin1$generer_locale_latin1(dossier_)
    unlink(dossier_, recursive = TRUE)
    if (g_$ok) "" else "locale fr_FR.ISO-8859-1 non générable par localedef (par exemple sources fr_FR ou charmap ISO-8859-1 absents)"
  }
if (!nzchar(raison_saut)) {
  racine_sans_package <- tempfile("racine_sans_package_")
  dir.create(racine_sans_package)
  verifier("locale latin-1 : racine sans package -> échec, installation sous LC_ALL=fr_FR.ISO-8859-1 nommée",
           echoue(controle("locale_latin1.R", shQuote(racine_sans_package)),
                  "installation sous LC_ALL=fr_FR.ISO-8859-1 en échec"))
  verifier("locale latin-1 : racine sans package sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
           annotation_ci("locale_latin1.R", shQuote(racine_sans_package)))
  unlink(racine_sans_package, recursive = TRUE)
} else cat(sprintf("  [sauté] locale latin-1 : racine sans package : %s\n", raison_saut))

cmds_ <- c("sh", "sed", "uname", "rm")
chemin_reduit <- tempfile("chemin_reduit_")
dir.create(chemin_reduit)
liens_ <- .Platform$OS.type == "unix" && all(nzchar(Sys.which(cmds_))) &&
  all(file.symlink(Sys.which(cmds_), file.path(chemin_reduit, cmds_)))
if (liens_) {
  verifier("locale latin-1 : localedef introuvable -> échec nommé (aucun saut silencieux)",
           echoue(executer_rscript(file.path(CONTROLES, "locale_latin1.R"), shQuote(RACINE),
                                   env = paste0("PATH=", chemin_reduit)),
                  "locale latin-1 non générée par localedef"))
} else cat("  [sauté] locale latin-1 : localedef introuvable : plateforme non POSIX, sh, sed, uname ou rm absent, ou lien symbolique impossible\n")
unlink(chemin_reduit, recursive = TRUE)

# Jeux de segments du contrôle, sourcé (mêmes précautions que locale_c.R) :
# marquage des chaînes et ordre de référence, vérifiés dans la session courante
# (UTF-8 ou C) ; le jeu mêlé, qui emploie des chaînes natives de la session, ne
# l'est que sous une session UTF-8 (sous C, les octets natifs sont du latin-1).
verifier("locale latin-1 : sourcé, locale_latin1.R ne définit que des fonctions et constantes ; LOCALES_UTF8 identique à celle du harnais",
         identical(env_latin1$LOCALES_UTF8, LOCALES_UTF8) && is.function(env_latin1$valeurs_segment) &&
           identical(env_latin1$locale_utf8_disponible(), locale_utf8_disponible()) &&
           identical(env_latin1$LOCALE_INVENTEE, LOCALE_INVENTEE) &&
           identical(deparse(env_latin1$locale_utf8_disponible), deparse(locale_utf8_disponible)))
verifier("locale latin-1 : jeux de segments — marquages (latin-1, UTF-8) et octets UTF-8 de référence, ordre des octets",
         {
           l1 <- env_latin1$valeurs_segment("latin1"); u8 <- env_latin1$valeurs_segment("utf8")
           identical(Encoding(l1), c("latin1", "unknown", "latin1", "latin1")) &&
             identical(Encoding(u8), c("UTF-8", "unknown", "UTF-8", "UTF-8")) &&
             identical(env_latin1$hex_octets(enc2utf8(l1)), c("c3bf", "61", "c3a9", "c3a0")) &&
             identical(env_latin1$ordre_reference(l1), c("61", "c3a0", "c3a9", "c3bf")) &&
             identical(env_latin1$ordre_reference(u8), c("61", "c3a9", "c3bf", "e282ac")) &&
             (!isTRUE(l10n_info()[["UTF-8"]]) ||
                identical(env_latin1$ordre_reference(env_latin1$valeurs_segment("mixte")),
                          c("61", "c3a0", "c3a9", "c3bf", "e282ac")))
         })

# --- identité des batteries et de l'image (CLAUDE.md, BATTERIES, ci.yml) -----

verifier("identité des batteries : passe sur le dépôt", passe(controle("identite_batteries.R")))
copie_racine <- function() {
  d <- tempfile("racine_temoin_")
  dir.create(file.path(d, ".claude", "workflows"), recursive = TRUE)
  dir.create(file.path(d, ".github", "workflows"), recursive = TRUE)
  file.copy(file.path(RACINE, "CLAUDE.md"), d)
  file.copy(file.path(RACINE, ".claude", "workflows", "circuit-technique.js"),
            file.path(d, ".claude", "workflows"))
  file.copy(file.path(RACINE, ".github", "workflows", c("ci.yml", "references.yml")),
            file.path(d, ".github", "workflows"))
  d
}
# Remplace la première occurrence de `motif` (éventuellement sur plusieurs
# lignes, séparées par \n) dans le texte entier ; rend le nombre
# d'occurrences.
modifier <- function(chemin, motif, remplacement) {
  texte <- paste(readLines(chemin), collapse = "\n")
  n <- sum(gregexpr(motif, texte, fixed = TRUE, useBytes = TRUE)[[1L]] > 0L)
  writeLines(sub(motif, remplacement, texte, fixed = TRUE, useBytes = TRUE), chemin)
  n
}
for (cas in list(
  list(nom = "batterie retirée de BATTERIES", fichier = c(".claude", "workflows", "circuit-technique.js"),
       motif = "  'Rscript tests/test_reproductibilite.R',", remplacement = "",
       ecart = "batteries différentes"),
  list(nom = "batterie modifiée dans CLAUDE.md", fichier = "CLAUDE.md",
       motif = "Rscript tests/concordance_doc_moteur.R --strict",
       remplacement = "Rscript tests/concordance_doc_moteur.R", ecart = "batteries différentes"),
  # Deux clôtures consécutives : verdict « liste vide », non deux commandes « ``` » (#266).
  list(nom = "bloc de code vide dans CLAUDE.md (#266)", fichier = "CLAUDE.md",
       motif = "```\nRscript tests/test_unitaires.R\nRscript tests/test_reproductibilite.R\nRscript tests/concordance_doc_moteur.R --strict\n```",
       remplacement = "```\n```", ecart = "CLAUDE.md : aucune batterie lue"),
  list(nom = "étape de batterie modifiée dans ci.yml", fichier = c(".github", "workflows", "ci.yml"),
       motif = "run: Rscript tests/test_unitaires.R", remplacement = "run: Rscript tests/test_unitaires.R --x",
       ecart = "batteries différentes"),
  list(nom = "marque « À ADAPTER » dans CLAUDE.md", fichier = "CLAUDE.md",
       motif = NA, remplacement = NA, ecart = "marque"),
  list(nom = "continue-on-error sur une étape de batterie", fichier = c(".github", "workflows", "ci.yml"),
       motif = "        run: Rscript tests/test_unitaires.R",
       remplacement = "        continue-on-error: true\n        run: Rscript tests/test_unitaires.R",
       ecart = "continue-on-error interdit"),
  list(nom = "continue-on-error sur une étape hors batterie (R2)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "        run: Rscript tests/controles/plateforme.R --exiger",
       remplacement = "        continue-on-error: true\n        run: Rscript tests/controles/plateforme.R --exiger",
       plusieurs = TRUE,
       ecart = "continue-on-error interdit"),
  list(nom = "continue-on-error au niveau du job (R2)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    name: Batteries (R 4.3.3, C.UTF-8)\n",
       remplacement = "    name: Batteries (R 4.3.3, C.UTF-8)\n    continue-on-error: true\n",
       ecart = "continue-on-error interdit"),
  list(nom = "if: au niveau du job de tests (m4)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    name: Batteries (R 4.3.3, C.UTF-8)\n",
       remplacement = "    name: Batteries (R 4.3.3, C.UTF-8)\n    if: false\n",
       ecart = "condition interdite au niveau du job"),
  list(nom = "if: false sur une étape de batterie (R2)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      - name: \"Batterie : concordance documentation et moteur\"\n        if: ${{ !cancelled() }}",
       remplacement = "      - name: \"Batterie : concordance documentation et moteur\"\n        if: false",
       ecart = "condition `if: false` interdite"),
  list(nom = "if: always() sur une étape de batterie (R2)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      - name: \"Batterie : tests unitaires\"\n        if: ${{ !cancelled() }}",
       remplacement = "      - name: \"Batterie : tests unitaires\"\n        if: ${{ always() && false }}",
       ecart = "interdite sur l'étape"),
  list(nom = "job de tests sans container:", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    container:\n      # Empreinte de l'index multi-architecture",
       remplacement = "    conteneur_retire:\n      # Empreinte de l'index multi-architecture",
       ecart = "sans `container:`"),
  list(nom = "job de tests renommé (batteries hors du job tests:)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "  tests:", remplacement = "  autres:",
       ecart = "job `tests:` absent"),
  list(nom = "TABLEXP_IMAGE différente de container.image", fichier = c(".github", "workflows", "ci.yml"),
       motif = "TABLEXP_IMAGE: rocker/r-ver:4.3.3", remplacement = "TABLEXP_IMAGE: rocker/r-ver:4.3.2",
       # Une TABLEXP_IMAGE par job conteneurisé (les trois jobs R, absence_java) :
       # en modifier une seule (la première) suffit à l'écart.
       plusieurs = TRUE,
       ecart = "chaînes d'image différentes"),
  # Contrôle 5 : jobs R et agrégateur « Tests (R 4.3.3) » de ci.yml (ADR 0008,
  # point 6, annotation du 06/12/2026 ; #478). Motifs d'écart en ASCII.
  list(nom = "agrégateur : if: always() retiré (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    needs: [tests, tests_locale_c, tests_locales]\n    if: ${{ always() }}\n",
       remplacement = "    needs: [tests, tests_locale_c, tests_locales]\n",
       ecart = "condition de job `if: (absente)"),
  list(nom = "agrégateur : if: !cancelled() au lieu de always() (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    needs: [tests, tests_locale_c, tests_locales]\n    if: ${{ always() }}\n",
       remplacement = "    needs: [tests, tests_locale_c, tests_locales]\n    if: ${{ !cancelled() }}\n",
       ecart = "condition de job `if: ${{ !cancelled() }}`"),
  list(nom = "agrégateur : needs incomplet, un job R oublié (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    needs: [tests, tests_locale_c, tests_locales]\n",
       remplacement = "    needs: [tests, tests_locale_c]\n",
       ecart = "`needs:` n'inclut pas le job R `tests_locales:`"),
  list(nom = "agrégateur : needs en liste de bloc incomplète (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    needs: [tests, tests_locale_c, tests_locales]\n",
       remplacement = "    needs:\n      - tests\n      - tests_locale_c\n",
       ecart = "`needs:` n'inclut pas le job R `tests_locales:`"),
  list(nom = "agrégateur : needs absent (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    needs: [tests, tests_locale_c, tests_locales]\n", remplacement = "",
       ecart = "`needs:` absent ou r"),
  list(nom = "agrégateur : résultat d'un job R non testé (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      RESULTAT_TESTS_LOCALES: ${{ needs.tests_locales.result }}\n", remplacement = "",
       ecart = "`needs.tests_locales.result`)"),
  list(nom = "agrégateur : comparaison à success retirée (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "[ \"${!var}\" = success ] ||", remplacement = "[ \"${!var}\" = skipped ] ||",
       ecart = "du bloc attendu (RUN_AGREGATEUR)"),
  # Constat m1 de l'audit de #478 : le bloc run: de l'agrégateur est comparé en entier.
  list(nom = "agrégateur : exit 0 à la place de exit $statut (m1)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "statut=1; }\n          done\n          exit $statut\n",
       remplacement = "statut=1; }\n          done\n          exit 0\n",
       ecart = "du bloc attendu (RUN_AGREGATEUR)"),
  list(nom = "agrégateur : != success (m1)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "[ \"${!var}\" = success ] ||", remplacement = "[ \"${!var}\" != success ] ||",
       ecart = "du bloc attendu (RUN_AGREGATEUR)"),
  list(nom = "agrégateur : || [ skipped ] ajouté (m1)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "= success ] ||", remplacement = "= success ] || [ \"${!var}\" = skipped ] ||",
       ecart = "du bloc attendu (RUN_AGREGATEUR)"),
  list(nom = "agrégateur : shell: sh (m1)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "        shell: bash\n        run: |\n          set -uo pipefail", remplacement = "        shell: sh\n        run: |\n          set -uo pipefail",
       ecart = "`shell: bash` attendu"),
  list(nom = "agrégateur : variable de résultat croisée entre deux jobs (m1)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      RESULTAT_TESTS: ${{ needs.tests.result }}", remplacement = "      RESULTAT_TESTS: ${{ needs.tests_locale_c.result }}",
       ecart = "RESULTAT_TESTS: ${{ needs.tests.result }}`"),
  # Constat m3 : liste figée des étapes de chaque job R.
  list(nom = "étape de contrôle retirée du job tests (m3)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      - name: Ordre des modules\n        if: ${{ !cancelled() }}\n        run: Rscript tests/controles/graphe_modules.R\n",
       remplacement = "", ecart = "ETAPES_ATTENDUES"),
  list(nom = "agrégateur : nom du contrôle requis porté par aucun job (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "  tests_requis:\n    name: Tests (R 4.3.3)\n", remplacement = "  tests_requis:\n    name: Tests agrege\n",
       ecart = "au lieu d'un"),
  list(nom = "agrégateur : continue-on-error (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    needs: [tests, tests_locale_c, tests_locales]\n",
       remplacement = "    needs: [tests, tests_locale_c, tests_locales]\n    continue-on-error: true\n",
       ecart = "continue-on-error interdit dans l'agr"),
  list(nom = "job R sans bascule BLAS et LAPACK (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      # Même bascule que le job `tests` (voir le job `tests_locale_c`).\n      - name: BLAS et LAPACK de référence",
       remplacement = "      # Même bascule que le job `tests` (voir le job `tests_locale_c`).\n      - name: Bascule retirée",
       ecart = "lance Rscript sans l'"),
  list(nom = "job R sans plateforme en mode strict (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "        run: Rscript tests/controles/plateforme.R --exiger\n      # Issue #91 :",
       remplacement = "        run: echo plateforme\n      # Issue #91 :",
       ecart = "plateforme.R --exiger`) absente ou en double"),
  list(nom = "bascule d'un job R différente de celle du job tests (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      # s'exécutent même si l'une des deux échoue (ADR 0008, point 3).\n      - name: BLAS et LAPACK de référence\n        run: |\n          set -euo pipefail\n",
       remplacement = "      # s'exécutent même si l'une des deux échoue (ADR 0008, point 3).\n      - name: BLAS et LAPACK de référence\n        run: |\n          set -euo pipefail\n          set -x\n",
       ecart = "job `tests_locale_c:` : bloc run:"),
  list(nom = "OPENBLAS_NUM_THREADS à 2 dans le job tests (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      OPENBLAS_NUM_THREADS: \"1\"", remplacement = "      OPENBLAS_NUM_THREADS: \"2\"",
       plusieurs = TRUE,
       ecart = "OPENBLAS_NUM_THREADS : 2"),
  list(nom = "if: au niveau d'un job R autre que tests (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    name: Locales et écritures (R 4.3.3)\n",
       remplacement = "    name: Locales et écritures (R 4.3.3)\n    if: false\n",
       ecart = "condition interdite au niveau du job `tests_locales:`"),
  list(nom = "continue-on-error dans un job R autre que tests (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "    name: Batteries (R 4.3.3, locale C)\n",
       remplacement = "    name: Batteries (R 4.3.3, locale C)\n    continue-on-error: true\n",
       ecart = "continue-on-error interdit dans le job `tests_locale_c:`"),
  list(nom = "étape « Batterie : » hors du job tests (#478)", fichier = c(".github", "workflows", "ci.yml"),
       motif = "      - name: \"Locale C : tests unitaires\"", remplacement = "      - name: \"Batterie : locale C\"",
       ecart = "hors du job `tests:`"),
  # Contrôle 4 : workflow de régénération (ADR 0009, point 6.1). Motifs
  # d'écart en ASCII : la sortie du sous-processus est lue sans conversion
  # (locale C en CI comme sur le poste).
  list(nom = "bascule BLAS et LAPACK modifiée dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "          apt-get update -q\n", remplacement = "          apt-get update -qq\n",
       ecart = "de celui de ci.yml (ligne 4 du bloc"),
  list(nom = "bascule BLAS et LAPACK modifiée dans ci.yml seul", fichier = c(".github", "workflows", "ci.yml"),
       motif = "          dpkg-query -W -f='${Package} ${Version}\\n' libblas3",
       plusieurs = TRUE,
       remplacement = "          dpkg-query -l\n          dpkg-query -W -f='${Package} ${Version}\\n' libblas3",
       ecart = "de celui de ci.yml (ligne 10 du bloc"),
  list(nom = "on: push ajouté à references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "on:\n  workflow_dispatch:", remplacement = "on:\n  push:\n  workflow_dispatch:",
       ecart = "(s) push, workflow_dispatch au lieu de workflow_dispatch seul"),
  list(nom = "étape de plateforme retirée de references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "          Rscript tests/controles/plateforme.R --exiger | tee", remplacement = "          echo plateforme | tee",
       ecart = "plateforme (`Rscript tests/controles/plateforme.R --exiger`) absente"),
  list(nom = "commande de production à la place de la plateforme dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "          Rscript tests/controles/plateforme.R --exiger | tee \"$SORTIE/plateforme.txt\"\n",
       remplacement = "          Rscript tests/reference/produire_references.R --mode x\n",
       ecart = "absente ou en double"),
  list(nom = "if: always() sur la production de references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "      - name: Production et comparaison des références\n",
       remplacement = "      - name: Production et comparaison des références\n        if: always()\n",
       ecart = "condition `if:` interdite"),
  list(nom = "permissions: contents: write dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "  contents: read", remplacement = "  contents: write", ecart = "`contents: read` attendu"),
  list(nom = "permissions au niveau du job de references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "    timeout-minutes: 30\n", remplacement = "    timeout-minutes: 30\n    permissions: write-all\n",
       ecart = "`contents: read` attendu"),
  list(nom = "secret employé dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "      SORTIE: sortie_references", remplacement = "      SORTIE: sortie_references\n      JETON: ${{ secrets.JETON }}",
       ecart = "references.yml : secret employ"),
  list(nom = "continue-on-error dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "    timeout-minutes: 30\n", remplacement = "    timeout-minutes: 30\n    continue-on-error: true\n",
       ecart = "references.yml : continue-on-error interdit"),
  list(nom = "OMP_NUM_THREADS à 2 dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "      OMP_NUM_THREADS: \"1\"", remplacement = "      OMP_NUM_THREADS: \"2\"", ecart = "OMP_NUM_THREADS : 2"),
  list(nom = "SHA d'actions/checkout différent dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "actions/checkout@11d5960a326750d5838078e36cf38b85af677262",
       remplacement = "actions/checkout@0000000000000000000000000000000000000000", ecart = "SHA de actions/checkout"),
  list(nom = "action non épinglée par SHA dans references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02", remplacement = "actions/upload-artifact@v4",
       ecart = "par SHA : actions/upload-artifact@v4"),
  list(nom = "references.yml sans container:", fichier = c(".github", "workflows", "references.yml"),
       motif = "    container:\n", remplacement = "    conteneur_retire:\n", ecart = "sans `container:`"),
  list(nom = "inputs interpolé dans un run: de references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "--motif \"$MOTIF\"", remplacement = "--motif \"${{ inputs.motif }}\"",
       ecart = "interpolation d'entr"),
  list(nom = "github.event interpolé dans un run: de references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "            echo \"mode : $MODE\"", remplacement = "            echo \"mode : ${{ github.event.inputs.mode }}\"",
       ecart = "interpolation d'entr"),
  list(nom = "persist-credentials retiré de references.yml", fichier = c(".github", "workflows", "references.yml"),
       motif = "          persist-credentials: false", remplacement = "          persist-credentials: true",
       ecart = "persist-credentials: false absent")
)) {
  d <- copie_racine()
  chemin <- do.call(file.path, as.list(c(d, cas$fichier)))
  n <- if (cas$ecart == "marque") {
    # Octets UTF-8 écrits tels quels (useBytes), quelle que soit la locale.
    con <- file(chemin, "a"); writeLines("**\u00c0 ADAPTER** : marque témoin", con, useBytes = TRUE)
    close(con); 1L
  } else modifier(chemin, cas$motif, cas$remplacement)
  verifier(sprintf("identité des batteries : témoin « %s » préparé (%d occurrence(s), 1 remplacée)", cas$nom, n),
           if (isTRUE(cas$plusieurs)) n >= 1L else n == 1L)
  verifier(sprintf("identité des batteries : échoue sur le témoin « %s »", cas$nom),
           echoue(controle("identite_batteries.R", shQuote(d)), cas$ecart))
  unlink(d, recursive = TRUE)
}

# Constat m3 : étape latin-1 (bloc de plusieurs lignes) retirée du job des locales.
d <- copie_racine()
chemin_ci <- file.path(d, ".github", "workflows", "ci.yml")
l_ci <- readLines(chemin_ci)
i_lat <- grep("^      - name: Locale latin-1", l_ci)
i_suite <- grep("^      # Issue #104", l_ci)
verifier("identité des batteries : témoin « étape latin-1 retirée (m3) » préparé (un bloc de lignes retiré)",
         length(i_lat) == 1L && length(i_suite) == 1L && i_suite > i_lat)
writeLines(l_ci[-(i_lat:(i_suite - 1L))], chemin_ci)
verifier("identité des batteries : échoue sur le témoin « étape latin-1 retirée (m3) »",
         echoue(controle("identite_batteries.R", shQuote(d)), "ETAPES_ATTENDUES"))
unlink(d, recursive = TRUE)
# Constat m2 : `needs:` en liste de bloc complète, accepté (ses lignes `      - tests` ne sont pas des étapes).
d <- copie_racine()
n_bloc <- modifier(file.path(d, ".github", "workflows", "ci.yml"), "    needs: [tests, tests_locale_c, tests_locales]\n",
                   "    needs:\n      - tests\n      - tests_locale_c\n      - tests_locales\n")
verifier("identité des batteries : témoin « needs en bloc complet (m2) » préparé", n_bloc == 1L)
verifier("identité des batteries : passe sur le témoin « needs en liste de bloc complète (m2) »",
         passe(controle("identite_batteries.R", shQuote(d))))
unlink(d, recursive = TRUE)

d <- copie_racine()
unlink(file.path(d, ".github", "workflows", "references.yml"))
verifier("identité des batteries : échoue sur le témoin « references.yml absent »",
         echoue(controle("identite_batteries.R", shQuote(d)), "references.yml absent"))
verifier("identité des batteries : témoin « references.yml absent » sous GITHUB_ACTIONS=true : ligne ::error présente, mêmes lignes ECHEC (#507)",
         annotation_ci("identite_batteries.R", shQuote(d)))
unlink(d, recursive = TRUE)
d <- copie_racine()
verifier("identité des batteries : passe sur la copie non altérée (references.yml compris)",
         passe(controle("identite_batteries.R", shQuote(d))))
unlink(d, recursive = TRUE)

# --- plateforme (ADR 0008, points 3 à 5) --------------------------------------

env_plateforme <- new.env()
sys.source(file.path(CONTROLES, "plateforme.R"), envir = env_plateforme)
conforme <- list(
  r = "R version 4.3.3 (2024-02-29)",
  bibliotheques = c("extSoftVersion()[\"BLAS\"]" = "/usr/lib/x86_64-linux-gnu/blas/libblas.so.3.10.0",
                    "sessionInfo()$BLAS" = "/usr/lib/x86_64-linux-gnu/blas/libblas.so.3.10.0",
                    "sessionInfo()$LAPACK" = "/usr/lib/x86_64-linux-gnu/lapack/liblapack.so.3.10.0",
                    "La_library()" = "/usr/lib/x86_64-linux-gnu/lapack/liblapack.so.3.10.0"),
  la_version = "3.10.0",
  fils = c(OPENBLAS_NUM_THREADS = "1", OMP_NUM_THREADS = "1"),
  image = paste0("rocker/r-ver:4.3.3@sha256:", strrep("0123456789abcdef", 4L)))
verifier("plateforme : relevé simulé conforme -> aucun écart",
         identical(env_plateforme$defauts_plateforme(conforme), character(0)))
perturber <- function(champ, valeur, nom = NULL) {
  x <- conforme
  if (is.null(nom)) x[[champ]] <- valeur else x[[champ]][[nom]] <- valeur
  x
}
for (cas in list(
  list(nom = "R 4.3.1", x = perturber("r", "R version 4.3.1 (2023-06-16)"), motif = "R :"),
  list(nom = "OpenBLAS", x = perturber("bibliotheques", "/usr/lib/x86_64-linux-gnu/openblas-pthread/libblas.so.3",
                                       "extSoftVersion()[\"BLAS\"]"), motif = "optimisée"),
  list(nom = "BLAS interne de R", x = perturber("bibliotheques", "/usr/local/lib/R/lib/libRblas.so",
                                                "sessionInfo()$BLAS"), motif = "inattendue"),
  list(nom = "LAPACK vide", x = perturber("bibliotheques", "", "La_library()"), motif = "chemin vide"),
  list(nom = "LAPACK 3.12.0", x = perturber("la_version", "3.12.0"), motif = "La_version()"),
  list(nom = "OPENBLAS_NUM_THREADS = 2", x = perturber("fils", "2", "OPENBLAS_NUM_THREADS"),
       motif = "OPENBLAS_NUM_THREADS"),
  list(nom = "OMP_NUM_THREADS non définie", x = perturber("fils", "(non définie)", "OMP_NUM_THREADS"),
       motif = "OMP_NUM_THREADS"),
  list(nom = "image sans empreinte", x = perturber("image", "rocker/r-ver:4.3.3"), motif = "TABLEXP_IMAGE")
)) {
  d <- env_plateforme$defauts_plateforme(cas$x)
  verifier(sprintf("plateforme : écart relevé sur le témoin « %s »", cas$nom),
           if (length(d) == 1L && grepl(cas$motif, d, fixed = TRUE, useBytes = TRUE)) TRUE
           else paste("écarts :", paste(d, collapse = " ; ")))
}
# Version de la glibc (issue #72) : consignée, hors identifiant contrôlé.
verifier("plateforme : analyser_glibc lit getconf, puis ldd, sinon « inconnue »",
         identical(env_plateforme$analyser_glibc("glibc 2.35"), "glibc 2.35") &&
           identical(env_plateforme$analyser_glibc("getconf: Unrecognized variable", "ldd (Ubuntu GLIBC 2.35-0ubuntu3.8) 2.35"),
                     "ldd (Ubuntu GLIBC 2.35-0ubuntu3.8) 2.35") &&
           identical(env_plateforme$analyser_glibc(character(0), "musl libc (x86_64)"), "inconnue") &&
           identical(env_plateforme$analyser_glibc(), "inconnue"))
verifier("plateforme : version_glibc() rend une chaîne unique, sans erreur ni avertissement",
         {
           avert <- character(0)
           v <- withCallingHandlers(env_plateforme$version_glibc(),
                                    warning = function(w) { avert <<- c(avert, conditionMessage(w)); invokeRestart("muffleWarning") })
           is.character(v) && length(v) == 1L && nzchar(v) && !length(avert)
         })
verifier("plateforme : la glibc figure dans consignes_plateforme(), pas dans lignes_identifiant()",
         "glibc (libm)" %in% names(env_plateforme$consignes_plateforme()) &&
           !any(grepl("glibc", env_plateforme$lignes_identifiant(conforme), ignore.case = TRUE)) &&
           any(grepl("glibc (libm)", env_plateforme$lignes_consignees(), fixed = TRUE)))
# GITHUB_STEP_SUMMARY vidée : le résumé du job CI ne reçoit que le relevé de
# l'étape « Plateforme (mode strict) », pas ceux des témoins.
r <- executer_rscript(file.path(CONTROLES, "plateforme.R"), env = "GITHUB_STEP_SUMMARY=")
verifier("plateforme : mode relevé -> code 0 et sessionInfo() au journal",
         r$statut == 0L && any(r$sortie == "sessionInfo()") &&
           any(grepl(R.version.string, r$sortie, fixed = TRUE, useBytes = TRUE)))
r <- executer_rscript(file.path(CONTROLES, "plateforme.R"), "--exiger",
                      env = c("OPENBLAS_NUM_THREADS=2", "GITHUB_STEP_SUMMARY="))
verifier("plateforme : mode strict hors plateforme de référence -> code non nul et ::error",
         r$statut != 0L && any(startsWith(r$sortie, "::error")))

# --- commits d'une empreinte du code (ADR 0011, annotation du 27/10/2026, (e) ; #89) ---
# Mode « arbre » et refus : sans git, aussi dans les jobs R de la CI. Le
# parcours de l'historique exige git, absent du conteneur de ces jobs, et un clone
# complet : il est testé plus bas sur des dépôts synthétiques (seulement si git
# est présent), et `Rscript tests/controles/commits_empreinte_code.R historique
# <empreinte>` ou `references` sur le dépôt réel se lance hors CI.
# Nature des attendus : égalité exacte à l'empreinte installée (EMPREINTE_CODE)
# et au recalcul en R d'un témoin ; codes de sortie et motifs du refus.

COMMITS <- "commits_empreinte_code.R"
recalcul_releve <- function(racine) {
  fichiers <- list.files(file.path(racine, "R"))
  fichiers <- fichiers[grepl("[.]R$", fichiers, useBytes = TRUE)]
  # Tri par l'hexadécimal des octets, indépendant du moteur (#131).
  hex <- vapply(fichiers, function(n) paste(sprintf("%02x", as.integer(charToRaw(n))), collapse = ""), "")
  fichiers <- fichiers[order(hex, method = "radix")]
  md5 <- unname(tools::md5sum(file.path(racine, "R", fichiers)))
  t <- tempfile(); on.exit(unlink(t))
  writeBin(charToRaw(paste0(md5, "  R/", fichiers, "\n", collapse = "")), t)
  unname(tools::md5sum(t))
}
verifier("commits_empreinte_code arbre : l'empreinte des R/*.R du dépôt est EMPREINTE_CODE (recalcul indépendant, sans tablexp)", {
  r <- controle(COMMITS, "arbre", "--racine", shQuote(RACINE))
  r$statut == 0L && identical(r$sortie, tablexp:::EMPREINTE_CODE)
})
verifier("commits_empreinte_code arbre : sans --racine, la racine du dépôt (même empreinte)", {
  r <- controle(COMMITS, "arbre")
  r$statut == 0L && identical(r$sortie, tablexp:::EMPREINTE_CODE)
})
verifier("commits_empreinte_code arbre : racine témoin (fichiers .r et cachés ignorés, dossier hors R/) = empreinte_sources() et recalcul en R", {
  d <- tempfile("racine_commits_"); dir.create(file.path(d, "R"), recursive = TRUE); on.exit(unlink(d, recursive = TRUE))
  writeLines(c("Package: tablexp", "Version: 1"), file.path(d, "DESCRIPTION"))
  writeLines("x <- 1", file.path(d, "R", "rapport.R")); writeLines("y <- 2", file.path(d, "R", "a.R"))
  writeLines("z <- 3", file.path(d, "R", "b.r")); writeLines("w <- 4", file.path(d, "R", ".c.R"))
  r <- controle(COMMITS, "arbre", "--racine", shQuote(d))
  r$statut == 0L && identical(r$sortie, recalcul_releve(d)) && identical(r$sortie, tablexp:::empreinte_sources(d))
})
# Nom de R/ qui n'est pas de l'UTF-8 valide (#131). Avant : empreinte_arbre()
# (list.files(pattern =)) écartait ce fichier en silence sous une locale UTF-8 ;
# mesuré à 5e4f92d sur ce témoin : deux empreintes différentes sous LC_ALL=C et
# sous C.UTF-8. Attendu : même empreinte sous les deux, égale au relevé construit
# ici en octets (noms posés par octets bruts, tri par l'hexadécimal des octets,
# hachage de chaque contenu par un fichier témoin), non au recalcul en R de
# recalcul_releve() (aligné sur la même règle en octets, tri par l'hexadécimal).
# Aucun nom ASCII ne précède les noms non ASCII dans l'ordre de list.files() : le
# premier nom lu n'est pas ASCII, cas où sort(method = "radix") levait « Character
# encoding must be UTF-8, Latin-1 or bytes » (mesuré sur la première version du
# correctif, 2fbe1b6c). Sautés si le système de fichiers refuse ces noms
# (temoin_131() rend NA).
octets_131 <- function(...) as.raw(c(...))
NOMS_131 <- list(rapport.R = charToRaw("rapport.R"), z.R = charToRaw("z.R"),
                 latin1 = c(charToRaw("caf"), octets_131(0xe9), charToRaw(".R")),
                 seul = c(octets_131(0xe9), charToRaw(".R")),
                 utf8 = c(charToRaw("caf"), octets_131(0xc3, 0xa9), charToRaw(".R")),
                 autre = charToRaw("b.r"))
CONTENUS_131 <- vapply(seq_along(NOMS_131), function(i) sprintf("v%d <- %d\n", i, i), "")
# Pose le témoin dans `d` ; rend l'empreinte attendue, ou NA si les noms sont refusés.
temoin_131 <- function(d) {
  dir.create(file.path(d, "R"), recursive = TRUE)
  writeLines(c("Package: tablexp", "Version: 1"), file.path(d, "DESCRIPTION"))
  for (i in seq_along(NOMS_131))
    suppressWarnings(try(writeBin(charToRaw(CONTENUS_131[i]), file.path(d, "R", rawToChar(NOMS_131[[i]]))), silent = TRUE))
  if (length(list.files(file.path(d, "R"))) != length(NOMS_131)) return(NA_character_)
  md5_contenu <- function(texte) { t <- tempfile(); on.exit(unlink(t)); writeBin(charToRaw(texte), t); unname(tools::md5sum(t)) }
  retenus <- setdiff(seq_along(NOMS_131), match("autre", names(NOMS_131)))   # tout sauf b.r
  hex <- vapply(NOMS_131[retenus], function(n) paste(sprintf("%02x", as.integer(n)), collapse = ""), "")
  ordre <- retenus[order(hex, method = "radix")]
  releve <- unlist(lapply(ordre, function(i) c(charToRaw(paste0(md5_contenu(CONTENUS_131[i]), "  R/")), NOMS_131[[i]], octets_131(10L))))
  md5_contenu(rawToChar(releve))
}
LOCALE_UTF8_131 <- locale_utf8_disponible()
arbre_sous_locale <- function(racine, locale)
  executer_rscript(file.path(CONTROLES, COMMITS), c("arbre", "--racine", shQuote(racine)), env = paste0("LC_ALL=", locale))
verifier("#131 : une locale UTF-8 est disponible pour les témoins (sinon la moitié des témoins ne porte pas)",
         if (nzchar(LOCALE_UTF8_131)) TRUE else "aucune locale de LOCALES_UTF8 acceptée par Sys.setlocale")
d_131 <- tempfile("racine_commits_131_")
ATTENDU_131 <- temoin_131(d_131)
if (!is.na(ATTENDU_131)) {
  verifier("commits_empreinte_code arbre (#131) : nom de R/ non UTF-8, sous LC_ALL=C : empreinte = relevé en octets, égale à empreinte_sources()", {
    r <- arbre_sous_locale(d_131, "C")
    r$statut == 0L && identical(r$sortie, ATTENDU_131) && identical(r$sortie, tablexp:::empreinte_sources(d_131))
  })
  if (nzchar(LOCALE_UTF8_131))
    verifier("commits_empreinte_code arbre (#131) : nom de R/ non UTF-8, sous une locale UTF-8 : même empreinte que sous LC_ALL=C (relevé en octets)", {
      r <- arbre_sous_locale(d_131, LOCALE_UTF8_131)
      r$statut == 0L && identical(r$sortie, ATTENDU_131)
    })
} else cat("  [sauté] commits_empreinte_code arbre (#131) : le système de fichiers refuse un nom de fichier qui n'est pas de l'UTF-8 valide\n")
unlink(d_131, recursive = TRUE)
verifier("commits_empreinte_code arbre : sources introuvables (sans DESCRIPTION, autre paquet, sans R/rapport.R) -> refus code 1, rien de deviné", {
  d <- tempfile("racine_commits_"); dir.create(file.path(d, "R"), recursive = TRUE); on.exit(unlink(d, recursive = TRUE))
  r1 <- controle(COMMITS, "arbre", "--racine", shQuote(d))
  writeLines("Package: autre", file.path(d, "DESCRIPTION")); writeLines("x <- 1", file.path(d, "R", "rapport.R"))
  r2 <- controle(COMMITS, "arbre", "--racine", shQuote(d))
  writeLines("Package: tablexp", file.path(d, "DESCRIPTION")); file.remove(file.path(d, "R", "rapport.R"))
  writeLines("y <- 2", file.path(d, "R", "a.R"))
  r3 <- controle(COMMITS, "arbre", "--racine", shQuote(d))
  all(vapply(list(r1, r2, r3), function(r) r$statut == 1L && grepl("sources introuvables", r$sortie[1L], fixed = TRUE), NA))
})
for (cas in list(
  list(args = character(0), motif = "mode attendu"),
  list(args = "inconnu", motif = "mode attendu"),
  list(args = "historique", motif = "32 caractères hexadécimaux minuscules"),
  list(args = c("historique", "369798534cf73b02f9aa20f1bc72e2b"), motif = "32 caractères hexadécimaux minuscules"),
  list(args = c("historique", "369798534cf73b02f9aa20f1bc72e2baa"), motif = "32 caractères hexadécimaux minuscules"),
  list(args = c("historique", "369798534CF73B02F9AA20F1BC72E2BA"), motif = "32 caractères hexadécimaux minuscules"),
  list(args = c("historique", "369798534cf73b02f9aa20f1bc72e2bg"), motif = "32 caractères hexadécimaux minuscules"),
  list(args = c("arbre", "x"), motif = "ne prend pas d'argument"),
  list(args = c("references", "x"), motif = "ne prend pas d'argument"))) {
  # Racine : dossier vide hors dépôt ; le refus de l'argument précède tout appel à git.
  d <- tempfile("racine_commits_"); dir.create(d)
  verifier(sprintf("commits_empreinte_code : refus code 1 avant tout appel à git (%s)", paste(c(cas$args, "-"), collapse = " ")),
           { r <- controle(COMMITS, shQuote(cas$args), "--racine", shQuote(d))
             r$statut == 1L && length(r$sortie) == 1L && startsWith(r$sortie, "REFUS : ") && grepl(cas$motif, r$sortie, fixed = TRUE, useBytes = TRUE) })
  unlink(d, recursive = TRUE)
}
verifier("commits_empreinte_code historique : empreinte bien formée sur une racine hors d'un dépôt (ou sans git) -> refus nommé, code 1", {
  d <- tempfile("racine_commits_"); dir.create(d); on.exit(unlink(d, recursive = TRUE))
  r <- controle(COMMITS, "historique", "369798534cf73b02f9aa20f1bc72e2ba", "--racine", shQuote(d))
  r$statut == 1L && startsWith(r$sortie[1L], "REFUS : ") &&
    grepl(if (nzchar(Sys.which("git"))) "racine hors d'un dépôt git" else "git absent", r$sortie[1L], fixed = TRUE, useBytes = TRUE)
})

# Parcours de l'historique sur dépôts synthétiques (#89). Dépôts dans
# tempfile(), toujours désignés par --racine, jamais le dépôt réel ; git appelé
# avec une identité, sans signature ni conversion de fins de ligne ; GIT_DIR,
# GIT_WORK_TREE et GIT_INDEX_FILE neutralisés pour chaque appel. Sans git
# (conteneur des jobs R de la CI : ces assertions n'y tournent pas) :
# « [sauté] » affiché, aucune assertion enregistrée. Attendus : égalités
# exactes des SHA, de leur ordre et des codes de sortie ; empreintes attendues
# par le recalcul en R du relevé (recalcul_releve), non par le script.
if (nzchar(Sys.which("git"))) {
  sans_env_git <- function(f) function(...) {
    v <- Sys.getenv(c("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE"), unset = NA)
    Sys.unsetenv(names(v))
    on.exit(for (n in names(v)) if (!is.na(v[[n]])) do.call(Sys.setenv, stats::setNames(list(v[[n]]), n)))
    f(...)
  }
  git_t <- sans_env_git(function(dir, ...) {
    r <- suppressWarnings(system2("git", c("-C", shQuote(dir), "-c", "user.name=Test",
                                           "-c", "user.email=test@example.invalid", "-c", "commit.gpgsign=false",
                                           "-c", "core.autocrlf=false", "-c", "init.defaultBranch=main", c(...)),
                                  stdout = TRUE, stderr = TRUE))
    if (!is.null(attr(r, "status"))) stop("git a échoué : ", paste(c(...), collapse = " "), " | ", paste(r, collapse = " "))
    as.character(r)
  })
  controle_t <- sans_env_git(controle)
  ecrire_octets <- function(dir, rel, texte) {
    f <- file.path(dir, rel); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    writeBin(charToRaw(texte), f)
  }
  # Un commit : fichiers écrits (nom relatif = contenu), fichiers supprimés ; rend le SHA.
  etape <- function(dir, message, ecrits = list(), supprimes = character(0)) {
    for (n in names(ecrits)) ecrire_octets(dir, n, ecrits[[n]])
    for (n in supprimes) file.remove(file.path(dir, n))
    git_t(dir, "add", "-A"); git_t(dir, "commit", "-q", "-m", shQuote(message))
    git_t(dir, "rev-parse", "HEAD")
  }
  # Empreinte attendue d'un jeu de fichiers R/ (nom -> contenu), par recalcul en R.
  attendue <- function(fichiers) {
    d <- tempfile("attendue_"); on.exit(unlink(d, recursive = TRUE))
    for (n in names(fichiers)) ecrire_octets(d, file.path("R", n), fichiers[[n]])
    recalcul_releve(d)
  }
  shas_de <- function(r) regmatches(r$sortie, regexpr("^[0-9a-f]{40}", r$sortie))
  historique <- function(empreinte, racine) controle_t(COMMITS, "historique", empreinte, "--racine", shQuote(racine))
  references <- function(racine, ...) {
    d <- file.path(racine, "tests", "reference"); dir.create(d, recursive = TRUE, showWarnings = FALSE)
    on.exit(unlink(d, recursive = TRUE))
    lots <- list(...)
    for (i in seq_along(lots))
      writeLines(c(sprintf("# fiche$empreintes/code : %s", lots[[i]][1L]), sprintf("# commit : %s", lots[[i]][2L]), "colonne", "1"),
                 file.path(d, sprintf("T%d.tsv", i)))
    controle_t(COMMITS, "references", "--racine", shQuote(racine))
  }
  DESC <- "Package: tablexp\nVersion: 1\n"
  A1 <- list(rapport.R = "x <- 1\n", a.R = "a <- 1\n")
  A2 <- list(rapport.R = "x <- 1\n", a.R = "a <- 2\n")
  A3 <- list(rapport.R = "x <- 1\n", a.R = "a <- 3\n")
  court <- function(sha) substr(sha, 1L, 7L)

  depot <- tempfile("depot_commits_"); dir.create(depot)
  git_t(depot, "init", "-q")
  c1 <- etape(depot, "c1 empreinte E1", list(DESCRIPTION = DESC, `R/rapport.R` = A1$rapport.R, `R/a.R` = A1$a.R))
  c2 <- etape(depot, "c2 empreinte E2", list(`R/a.R` = A2$a.R))
  c3 <- etape(depot, "c3 hors R/, classe de c2", list(`LISEZMOI` = "texte\n"))
  c4 <- etape(depot, "c4 retour du texte de c1 : classe reformee", list(`R/a.R` = A1$a.R))
  c5 <- etape(depot, "c5 autre paquet, R/ de E1", list(DESCRIPTION = "Package: autre\n"))
  c6 <- etape(depot, "c6 tablexp sans R/rapport.R", list(DESCRIPTION = DESC), "R/rapport.R")
  c7 <- etape(depot, "c7 empreinte E3", list(`R/rapport.R` = A3$rapport.R, `R/a.R` = A3$a.R))
  E1 <- attendue(A1); E2 <- attendue(A2); E3 <- attendue(A3)
  E6 <- attendue(list(a.R = A1$a.R))   # empreinte que c6 aurait avec la formule sans la garde

  verifier("commits_empreinte_code historique (dépôt synthétique) : classe E1 = c1 puis c4 (du plus ancien au plus récent), ni c5 (autre paquet) ni c6 (sans R/rapport.R) -> code 0", {
    r <- historique(E1, depot)
    r$statut == 0L && identical(shas_de(r), c(c1, c4))
  })
  verifier("commits_empreinte_code historique (dépôt synthétique) : classe E2 = c2 puis c3 (commit hors R/ dans la classe de son parent) -> code 0", {
    r <- historique(E2, depot)
    r$statut == 0L && identical(shas_de(r), c(c2, c3))
  })
  verifier("commits_empreinte_code historique (dépôt synthétique) : E3 = c7 seul ; l'en-tête compte les commits trouvés sur les commits lus", {
    r <- historique(E3, depot)
    r$statut == 0L && identical(shas_de(r), c7) && grepl("1 commit(s) sur 7 lus", r$sortie[1L], fixed = TRUE)
  })
  verifier("commits_empreinte_code historique (dépôt synthétique) : l'empreinte que c6 aurait sans la garde n'est celle d'aucun commit -> code 2 (historique complet)", {
    r <- historique(E6, depot)
    r$statut == 2L && grepl("aucun commit", r$sortie[1L], fixed = TRUE)
  })
  verifier("commits_empreinte_code historique (dépôt synthétique) : empreinte absente d'un historique complet -> code 2", {
    historique(strrep("0", 32L), depot)$statut == 2L
  })
  verifier("commits_empreinte_code references (dépôt synthétique) : commit dans la classe de l'empreinte -> code 0 ; écart -> code 2 (commit d'une autre classe, commit absent) ; l'écart l'emporte sur le reste", {
    ok <- references(depot, c(E1, court(c4)))
    ec1 <- references(depot, c(E1, court(c2)))
    ec2 <- references(depot, c(E1, "abcdef0"))
    ok$statut == 0L && startsWith(ok$sortie[1L], "OK ") && ec1$statut == 2L && grepl("ECART", ec1$sortie[1L], fixed = TRUE) &&
      ec2$statut == 2L && grepl("absent de l'historique", ec2$sortie[1L], fixed = TRUE)
  })

  clone <- tempfile("clone_commits_")
  git_t(depot, "clone", "-q", "--depth", "1", shQuote(paste0("file://", normalizePath(depot, winslash = "/"))), shQuote(clone))
  verifier("commits_empreinte_code historique (clone --depth 1) : empreinte d'un commit tronqué -> code 3 (non déterminable), jamais 2", {
    r <- historique(E1, clone)
    r$statut == 3L && grepl("NON DÉTERMINABLE", r$sortie[1L], fixed = TRUE, useBytes = TRUE)
  })
  verifier("commits_empreinte_code historique (clone --depth 1) : empreinte du commit présent -> code 0, avec l'avertissement de liste possiblement incomplète", {
    r <- historique(E3, clone)
    r$statut == 0L && identical(shas_de(r), c7) && any(grepl("clone superficiel", r$sortie, fixed = TRUE))
  })
  verifier("commits_empreinte_code references (clone --depth 1) : commit tronqué -> code 3 (non déterminable), jamais l'écart", {
    r <- references(clone, c(E1, court(c1)))
    r$statut == 3L && grepl("NON DÉTERMINABLE ", r$sortie[1L], fixed = TRUE, useBytes = TRUE)
  })

  # Témoin : un blob de R/ identique à DESCRIPTION (même oid). Mesuré avant
  # correction : le mode arbre rend f25008aa..., le mode historique code 2.
  temoin <- tempfile("depot_commits_"); dir.create(temoin)
  git_t(temoin, "init", "-q")
  ct <- etape(temoin, "temoin : R/z.R identique a DESCRIPTION",
              list(DESCRIPTION = "Package: tablexp\n", `R/z.R` = "Package: tablexp\n", `R/rapport.R` = "x <- 1\n"))
  verifier("commits_empreinte_code historique (blob de R/ identique à DESCRIPTION) : le commit est trouvé (empreinte f25008aa..., égale au mode arbre et au recalcul)", {
    et <- attendue(list(z.R = "Package: tablexp\n", rapport.R = "x <- 1\n"))
    ra <- controle_t(COMMITS, "arbre", "--racine", shQuote(temoin))
    r <- historique(et, temoin)
    identical(et, "f25008aa31052c6a55f54e21d021da59") && identical(ra$sortie, et) && r$statut == 0L && identical(shas_de(r), ct)
  })

  # Entrée non ordinaire de R/ : lien symbolique (120000) posé par l'index, sans
  # dépendre du système de fichiers. Le commit n'a pas d'empreinte (NA) : aucun
  # commit trouvé ne vaut pas « non commité » -> code 3, commit nommé.
  lien <- tempfile("depot_commits_"); dir.create(lien)
  git_t(lien, "init", "-q")
  ecrire_octets(lien, "cible", "a.R")
  oid_lien <- git_t(lien, "hash-object", "-w", shQuote(file.path(lien, "cible")))
  file.remove(file.path(lien, "cible"))
  for (n in names(A1)) ecrire_octets(lien, file.path("R", n), A1[[n]])
  ecrire_octets(lien, "DESCRIPTION", DESC)
  git_t(lien, "add", "-A"); git_t(lien, "update-index", "--add", "--cacheinfo", shQuote(paste0("120000,", oid_lien, ",R/b.R")))
  git_t(lien, "commit", "-q", "-m", shQuote("lien symbolique dans R/"))
  cl <- git_t(lien, "rev-parse", "HEAD")
  verifier("commits_empreinte_code historique (lien symbolique dans R/) : aucun commit mais un commit non évaluable -> code 3 nommant ce commit, jamais 2", {
    r <- historique(strrep("0", 32L), lien)
    r$statut == 3L && grepl("NON DÉTERMINABLE", r$sortie[1L], fixed = TRUE, useBytes = TRUE) && grepl(cl, r$sortie[1L], fixed = TRUE)
  })
  verifier("commits_empreinte_code references (lien symbolique dans R/) : commit non évaluable -> code 3 ; un écart par ailleurs l'emporte (code 2)", {
    r3 <- references(lien, c(strrep("0", 32L), court(cl)))
    r2 <- references(lien, c(strrep("0", 32L), court(cl)), c(strrep("0", 32L), "abcdef0"))
    r3$statut == 3L && grepl("NON DÉTERMINABLE", r3$sortie[1L], fixed = TRUE, useBytes = TRUE) && r2$statut == 2L
  })

  # Code remisé (git stash) : le commit « WIP on … » est dans refs/stash, que
  # git rev-list --all lit. Mesuré avant correction : l'empreinte du code remisé
  # était « trouvée » (code 0, 1 commit sur 3 lus) ; attendu : non commité, code 2.
  remise <- tempfile("depot_commits_"); dir.create(remise)
  git_t(remise, "init", "-q")
  cr <- etape(remise, "c1 empreinte E1", list(DESCRIPTION = DESC, `R/rapport.R` = A1$rapport.R, `R/a.R` = A1$a.R))
  ecrire_octets(remise, "R/rapport.R", "x <- 2\n")
  Erem <- attendue(list(rapport.R = "x <- 2\n", a.R = A1$a.R))
  git_t(remise, "stash", "-q")
  verifier("commits_empreinte_code historique (code remisé, git stash) : l'empreinte du code remisé n'est celle d'aucun commit -> code 2 (non commité), pas le commit « WIP on … »", {
    r <- historique(Erem, remise)
    length(git_t(remise, "stash", "list")) == 1L && r$statut == 2L && !any(grepl("WIP", r$sortie, fixed = TRUE))
  })
  verifier("commits_empreinte_code historique (code remisé, git stash) : l'empreinte du commit c1 est trouvée seule, sur 1 commit lu (les commits du remisage ne sont pas lus)", {
    r <- historique(E1, remise)
    r$statut == 0L && identical(shas_de(r), cr) && grepl("1 commit(s) sur 1 lus", r$sortie[1L], fixed = TRUE)
  })

  # Noms de R/ que git cite entre guillemets (", \\, tabulation, saut de ligne) :
  # posés par l'index (--cacheinfo), sans dépendre du système de fichiers.
  # Mesuré avant correction : ces fichiers étaient écartés en silence, le commit
  # n'était pas trouvé (code 2, faux négatif) ; attendu : trouvé, code 0.
  noms_cites <- c(rapport.R = "x <- 1\n", `a"b.R` = "a <- 1\n", `a\\b.R` = "a <- 2\n",
                  `t\tb.R` = "a <- 3\n", `n\nc.R` = "a <- 4\n")
  releve_de <- function(fichiers) {   # relevé attendu sans fichier sur disque
    fichiers <- fichiers[order(names(fichiers), method = "radix")]
    md5 <- vapply(fichiers, function(x) { t <- tempfile(); on.exit(unlink(t)); writeBin(charToRaw(x), t); unname(tools::md5sum(t)) }, "")
    t <- tempfile(); on.exit(unlink(t))
    writeBin(charToRaw(paste0(md5, "  R/", names(fichiers), "\n", collapse = "")), t)
    unname(tools::md5sum(t))
  }
  cites <- tempfile("depot_commits_"); dir.create(cites)
  git_t(cites, "init", "-q")
  # Git for Windows (core.protectNTFS, vrai par défaut) refuse ces noms dans
  # l'index (« Invalid path 'R/a"b.R' ») ; ils n'existent ici que dans l'index
  # et les objets, jamais sur le disque : protection levée pour ce seul dépôt
  # synthétique (la CI sous Linux admettait déjà ces noms).
  git_t(cites, "config", "core.protectNTFS", "false")
  pose <- function(chemin, texte) {
    f <- tempfile(); on.exit(unlink(f)); writeBin(charToRaw(texte), f)
    oid <- git_t(cites, "hash-object", "-w", shQuote(f))
    git_t(cites, "update-index", "--add", "--cacheinfo", shQuote(paste0("100644,", oid, ",", chemin)))
  }
  pose("DESCRIPTION", DESC)
  for (n in names(noms_cites)) pose(paste0("R/", n), noms_cites[[n]])
  git_t(cites, "commit", "-q", "-m", shQuote("noms cites dans R/"))
  cc <- git_t(cites, "rev-parse", "HEAD")
  verifier("commits_empreinte_code historique (noms de R/ cités par git : guillemet, barre oblique inverse, tabulation, saut de ligne) : le commit est trouvé, empreinte du recalcul en R (code 0)", {
    r <- historique(releve_de(noms_cites), cites)
    r$statut == 0L && identical(shas_de(r), cc)
  })
  verifier("commits_empreinte_code historique (noms de R/ cités par git) : sans l'un des fichiers, l'empreinte n'est pas celle du commit -> code 2 (aucun fichier ignoré)", {
    historique(releve_de(noms_cites[-2L]), cites)$statut == 2L
  })
  verifier("commits_empreinte_code references (noms de R/ cités par git) : commit dans la classe de l'empreinte -> code 0", {
    references(cites, c(releve_de(noms_cites), court(cc)))$statut == 0L
  })
  # Nom de R/ non UTF-8 (#131), fichiers sur disque : l'empreinte que rend le mode
  # arbre sous locale UTF-8 doit retrouver le commit (le mode historique lit déjà
  # les noms en octets). Mesuré à 5e4f92d : arbre sous C.UTF-8 rendait une autre
  # empreinte, d'où « aucun commit » (code 2).
  non_utf8 <- tempfile("depot_commits_131_")
  attendu_131 <- temoin_131(non_utf8)
  if (!is.na(attendu_131)) {
    git_t(non_utf8, "init", "-q"); git_t(non_utf8, "add", "-A"); git_t(non_utf8, "commit", "-q", "-m", shQuote("nom non UTF-8 dans R/"))
    c131 <- git_t(non_utf8, "rev-parse", "HEAD")
    for (loc in c("C", LOCALE_UTF8_131)) if (nzchar(loc)) local({
      loc <- loc
      verifier(sprintf("commits_empreinte_code (#131) : sous LC_ALL=%s, l'empreinte du mode arbre (nom de R/ non UTF-8) retrouve le commit en mode historique (code 0)", loc), {
        ra <- sans_env_git(arbre_sous_locale)(non_utf8, loc)
        rh <- sans_env_git(executer_rscript)(file.path(CONTROLES, COMMITS), c("historique", ra$sortie[1L], "--racine", shQuote(non_utf8)),
                                             env = paste0("LC_ALL=", loc))
        ra$statut == 0L && identical(ra$sortie, attendu_131) && rh$statut == 0L && identical(shas_de(rh), c131)
      })
    })
  } else cat("  [sauté] commits_empreinte_code (#131) : le système de fichiers refuse un nom de fichier qui n'est pas de l'UTF-8 valide\n")
  unlink(non_utf8, recursive = TRUE)
  unlink(c(depot, clone, temoin, lien, remise, cites), recursive = TRUE)
} else cat("  [sauté] commits_empreinte_code : git absent : parcours de l'historique sur dépôts synthétiques non exécuté\n")
