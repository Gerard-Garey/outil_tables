# -----------------------------------------------------------------------------
#  tests/unitaires/test_controles_concordance.R : concordance documentation <->
#  moteur (tests/concordance_doc_moteur.R, E3.3), sur des témoins : catalogues,
#  constantes de version et fiche, noms coupés, citations « mot pour mot »,
#  numéros de ligne (issue #8, critères d'acceptation). Part de l'ancien
#  test_controles.R (#478) ; le script est exécuté comme en CI, dans un
#  sous-processus Rscript, et jugé sur son code de sortie.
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

# --- concordance documentation <-> moteur (E3.3) -----------------------------

CONCORDANCE <- file.path(RACINE, "tests", "concordance_doc_moteur.R")
concordance <- function(...) executer_rscript(CONCORDANCE, c(...))
# Écriture en octets (useBytes = TRUE) : sous la locale C, writeLines() sans
# useBytes convertit les chaînes marquées UTF-8 vers le codage natif et écrit
# « <U+00E9> » à la place de « é » (#70). Pas d'enc2utf8() : sous la locale C, il
# change en « <c3><a9> » une chaîne non marquée qui porte des octets UTF-8.
latex_temoin <- function(lignes) {
  d <- tempfile("latex_temoin_"); dir.create(d)
  writeLines(lignes, file.path(d, "temoin.tex"), useBytes = TRUE)
  d
}
# Témoin dont le marqueur ASCII `@@OCTET@@` est remplacé, dans le fichier écrit,
# par l'octet brut `octet` (raw ; plusieurs octets admis). Un octet invalide en UTF-8 ne
# peut pas passer par une chaîne R : sous LC_ALL=C, paste0() d'une chaîne marquée
# UTF-8 et d'une chaîne portant un octet brut traduit l'octet en texte « <e9> »
# (UTF-8 valide) et le témoin perd son défaut. Le remplacement se fait donc sur
# les octets du fichier, quelle que soit la locale du processus.
latex_temoin_octet <- function(lignes, octet, marqueur = "@@OCTET@@")
  latex_remplacer_octet(latex_temoin(lignes), octet, marqueur)
# Même remplacement, dans le fichier d'un témoin déjà écrit (`d`), pour un
# second marqueur (`marqueur`, ASCII, présent une seule fois).
latex_remplacer_octet <- function(d, octet, marqueur) {
  f <- file.path(d, "temoin.tex")
  brut <- readBin(f, "raw", file.size(f))
  m <- charToRaw(marqueur)
  i <- which(brut == m[1L])
  i <- i[vapply(i, function(k) k + length(m) - 1L <= length(brut) && all(brut[k:(k + length(m) - 1L)] == m), logical(1L))]
  stopifnot(length(i) == 1L, length(octet) >= 1L)
  writeBin(c(brut[seq_len(i - 1L)], octet, brut[-seq_len(i + length(m) - 1L)]), f)
  d
}
attente_temoin <- function(lignes) {
  f <- tempfile("attente_", fileext = ".csv")
  writeLines(c("type,nom,issue,motif", lignes), f, useBytes = TRUE)
  f
}
# Témoins construits sur les sources des catalogues requis (exports,
# fonctions-<fichier>, roles, recettes ; docs/latex/CONVENTIONS.md, section
# 3.2), relues ici indépendamment du script, pour rester valables quand un
# export, une définition ou un rôle s'ajoute.
EXPORTS <- sort(getNamespaceExports("tablexp"))
SOURCES <- local({
  g <- new.env()
  sys.source(file.path(CONTROLES, "graphe_modules.R"), envir = g)
  defs <- g$analyser_modules(file.path(RACINE, "R"))$symboles
  fichiers <- sort(sub("\\.[Rr]$", "", list.files(file.path(RACINE, "R"), pattern = "\\.[Rr]$")))
  f <- lapply(fichiers, function(m) defs$symbole[defs$module == m])
  names(f) <- paste0("fonctions-", gsub("_", "-", fichiers, fixed = TRUE, useBytes = TRUE))
  c(list(exports = EXPORTS), f,
    list(roles = catalogue_roles()$role, recettes = tablexp:::CATALOGUE_RECETTES$recette))
})
echapper <- function(n) gsub("_", "\\_", n, fixed = TRUE, useBytes = TRUE)
code_latex <- function(n) sprintf("\\code{%s()}", echapper(n))
# Entrée \catalogue{k}{nom} ; `()` pour une fonction de tablexp dans exports
# et fonctions-<fichier>.
entree <- function(k, n) {
  fonction <- (k == "exports" || startsWith(k, "fonctions-")) &&
    is.function(get(n, envir = asNamespace("tablexp")))
  sprintf("\\catalogue{%s}{%s%s}", k, echapper(n), if (fonction) "()" else "")
}
CATALOGUES_COMPLETS <- unlist(lapply(names(SOURCES), function(k)
  vapply(SOURCES[[k]], function(n) entree(k, n), character(1L))), use.names = FALSE)
retirer <- function(lignes, x) lignes[lignes != x]
vide <- latex_temoin("% aucun \\code{construire\\_table()} cité : ligne commentée")
cite <- latex_temoin(paste0("Exports : ", paste(code_latex(EXPORTS), collapse = ", "),
                            ", \\code{tools::md5sum()}, \\code{set.seed()}."))
inconnu <- latex_temoin("\\code{construire\\_table()} et \\code{fonction\\_inconnue()}.")
inconnu_args <- latex_temoin("\\code{construire\\_table(donnees, roles, plan)} et \\code{autre\\_inconnue(x, y = 2)}.")
cite_args <- latex_temoin("\\code{construire\\_table(donnees, roles, plan)}.")
# Catalogues complets, exports cités par le seul catalogue `exports` ; une
# entrée commentée n'est pas lue ; la ligne de définition de la macro n'est
# pas une entrée.
complet <- latex_temoin(c("\\newcommand{\\catalogue}[2]{\\code{#2}}", CATALOGUES_COMPLETS,
                          "% \\catalogue{bidule}{commentee}"))
role_retire <- SOURCES$roles[1L]
incomplet <- latex_temoin(retirer(CATALOGUES_COMPLETS, entree("roles", role_retire)))
en_trop <- latex_temoin(c(CATALOGUES_COMPLETS, "\\catalogue{recettes}{recette\\_inventee}"))
doublon <- latex_temoin(c(CATALOGUES_COMPLETS, entree("fonctions-outils", "sous_graine")))
cat_inconnu <- latex_temoin(c(CATALOGUES_COMPLETS, "\\catalogue{bidule}{x}"))
sans_roles <- latex_temoin(CATALOGUES_COMPLETS[!startsWith(CATALOGUES_COMPLETS, "\\catalogue{roles}")])
forme <- latex_temoin(c(retirer(CATALOGUES_COMPLETS, entree("fonctions-outils", "sous_graine")),
                        "\\catalogue{fonctions-outils}{sous\\_graine}"))
lignes_catalogues <- sprintf("catalogue,%s,#11,en attente", names(SOURCES))
attente_ok <- attente_temoin(c(sprintf("export,%s,#11,en attente", EXPORTS), lignes_catalogues))
attente_cat <- attente_temoin(lignes_catalogues)
attente_vide <- attente_temoin(character(0))
attente_perimee <- attente_temoin(c(sprintf("export,%s,#11,en attente", EXPORTS), lignes_catalogues,
                                    "export,nom_disparu,#9,retiré"))
attente_sans_issue <- attente_temoin(c("export,construire_table,11,en attente", lignes_catalogues))
attente_cat_inconnu <- attente_temoin(c(lignes_catalogues, "catalogue,bidule,#11,en attente"))
attente_type <- attente_temoin(c(lignes_catalogues, "fonction,construire_table,#11,en attente"))
attente_doublon <- attente_temoin(c(lignes_catalogues, lignes_catalogues[1L]))
attente_ancienne <- tempfile("attente_", fileext = ".csv")
writeLines(c("nom,issue,motif", "construire_table,#11,en attente"), attente_ancienne)

r_depot <- concordance("--strict")
verifier("concordance : passe sur le dépôt (--strict)", passe(r_depot))
# Sans --latex, le contrôle 8 lit CONTEXT.md (#327, option de #332) : le script le dit, et compte ses renvois.
verifier("concordance : sur le dépôt, CONTEXT.md est lu par défaut (ligne « Fichier de contexte », 0 renvoi)",
         { l <- r_depot$sortie[startsWith(r_depot$sortie, "Fichier de contexte : ")]
           if (length(l) == 1L && grepl(file.path(RACINE, "CONTEXT.md"), l, fixed = TRUE, useBytes = TRUE) &&
               any(grepl("Renvois par numéro de ligne : 0", r_depot$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
           else paste("ligne de contexte :", paste(l, collapse = " | ")) })
verifier("concordance : export non cité, en attente -> code 0",
         passe(concordance("--strict", "--latex", shQuote(vide), "--attente", shQuote(attente_ok))))
verifier("concordance : export non cité, hors attente -> échec",
         echoue(concordance("--strict", "--latex", shQuote(vide), "--attente", shQuote(attente_cat)),
                "absent de la liste d'attente"))
verifier("concordance : export cité et encore en attente -> succès inattendu, échec",
         echoue(concordance("--strict", "--latex", shQuote(cite), "--attente", shQuote(attente_ok)),
                "succès inattendu"))
verifier("concordance : export cité, catalogues en attente, fonctions de base citées -> code 0",
         passe(concordance("--strict", "--latex", shQuote(cite), "--attente", shQuote(attente_cat))))
verifier("concordance : fonction citée introuvable -> échec",
         echoue(concordance("--strict", "--latex", shQuote(inconnu), "--attente", shQuote(attente_cat)),
                "fonction_inconnue() existe"))
verifier("concordance : ligne d'attente qui n'est pas un export -> échec",
         echoue(concordance("--strict", "--latex", shQuote(vide), "--attente", shQuote(attente_perimee)),
                "nom_disparu"))
verifier("concordance : ligne d'attente sans renvoi « #N » -> échec",
         echoue(concordance("--strict", "--latex", shQuote(vide), "--attente", shQuote(attente_sans_issue))))
verifier("concordance : fonction citée avec arguments introuvable -> échec",
         echoue(concordance("--strict", "--latex", shQuote(inconnu_args), "--attente", shQuote(attente_cat)),
                "autre_inconnue() existe"))
verifier("concordance : export cité avec arguments -> lu comme cité (succès inattendu en attente)",
         echoue(concordance("--strict", "--latex", shQuote(cite_args), "--attente", shQuote(attente_ok)),
                "succès inattendu"))
# Citation \code{nom(...)} répartie sur deux lignes ou plus (#90) : lue comme
# une citation sur une ligne ; un témoin de chaque issue du contrôle 1.
inconnu_2l <- latex_temoin(c("\\code{construire\\_table(donnees, roles, plan)} et",
                             "\\code{fantome\\_deux\\_lignes(x,", "  y = 2)}."))
inconnu_3l <- latex_temoin(c("\\code{fantome\\_trois\\_lignes(x,", "  y = 2,", "  z = 3)}."))
cite_2l <- latex_temoin(c("\\code{construire\\_table(donnees,", "  roles, plan)}."))
base_2l <- latex_temoin(c("\\code{tools::md5sum(files,", "  x)} et \\code{set.seed(", "1)}."))
verifier("concordance : fonction citée introuvable, \\code{nom(...)} sur deux lignes -> échec (#90)",
         echoue(concordance("--strict", "--latex", shQuote(inconnu_2l), "--attente", shQuote(attente_cat)),
                "fantome_deux_lignes() existe"))
verifier("concordance : fonction citée introuvable, \\code{nom(...)} sur trois lignes -> échec (#90)",
         echoue(concordance("--strict", "--latex", shQuote(inconnu_3l), "--attente", shQuote(attente_cat)),
                "fantome_trois_lignes() existe"))
verifier("concordance : export cité sur deux lignes -> lu comme cité (succès inattendu en attente) (#90)",
         echoue(concordance("--strict", "--latex", shQuote(cite_2l), "--attente", shQuote(attente_ok)),
                "succès inattendu"))
verifier("concordance : fonctions de base citées sur deux lignes (pkg::nom et nom) -> code 0 (#90)",
         passe(concordance("--strict", "--latex", shQuote(base_2l), "--attente", shQuote(attente_ok))))
verifier("concordance : --latex sans valeur -> échec",
         echoue(concordance("--strict", "--latex")))
verifier("concordance : --latex vers un dossier inexistant -> échec",
         echoue(concordance("--strict", "--latex", shQuote(tempfile("absent_"))), "dossier introuvable"))
verifier("concordance : sans --strict, écart -> code 0 (mode rapport)",
         passe(concordance("--latex", shQuote(inconnu), "--attente", shQuote(attente_vide))))
# Catalogues (CONVENTIONS.md, section 3.2).
verifier(sprintf("concordance : témoin des catalogues complet (%d entrées, %d catalogues)",
                 length(CATALOGUES_COMPLETS), length(SOURCES)),
         length(CATALOGUES_COMPLETS) > length(SOURCES) && all(lengths(SOURCES) > 0L))
verifier("concordance : catalogues complets, attente vide -> code 0 (exports cités par le catalogue)",
         passe(concordance("--strict", "--latex", shQuote(complet), "--attente", shQuote(attente_vide))))
verifier("concordance : catalogue incomplet -> échec",
         echoue(concordance("--strict", "--latex", shQuote(incomplet), "--attente", shQuote(attente_vide)),
                paste("absents du document :", role_retire)))
verifier("concordance : nom de catalogue en trop -> échec",
         echoue(concordance("--strict", "--latex", shQuote(en_trop), "--attente", shQuote(attente_vide)),
                "absents de la source : recette_inventee"))
verifier("concordance : nom de catalogue en double -> échec",
         echoue(concordance("--strict", "--latex", shQuote(doublon), "--attente", shQuote(attente_vide)),
                "en double : sous_graine"))
verifier("concordance : catalogue inconnu -> échec",
         echoue(concordance("--strict", "--latex", shQuote(cat_inconnu), "--attente", shQuote(attente_vide)),
                "catalogue inconnu"))
verifier("concordance : fonction de catalogue sans () -> échec",
         echoue(concordance("--strict", "--latex", shQuote(forme), "--attente", shQuote(attente_vide)),
                "forme fausse : sous_graine (fonction sans ())"))
# Entrées de catalogue en attente (type `entree`, #15).
entree_attendue <- SOURCES[["fonctions-exposition"]][1L]
sans_entree <- latex_temoin(retirer(CATALOGUES_COMPLETS, entree("fonctions-exposition", entree_attendue)))
attente_entree <- attente_temoin(sprintf("entree,fonctions-exposition:%s,#15,en attente", entree_attendue))
verifier("concordance : entrée de catalogue absente, en attente (type entree) -> code 0",
         passe(concordance("--strict", "--latex", shQuote(sans_entree), "--attente", shQuote(attente_entree))))
verifier("concordance : entrée de catalogue absente, hors attente -> échec",
         echoue(concordance("--strict", "--latex", shQuote(sans_entree), "--attente", shQuote(attente_vide)),
                paste("absents du document :", entree_attendue)))
verifier("concordance : entrée de catalogue présente et encore en attente -> succès inattendu, échec",
         echoue(concordance("--strict", "--latex", shQuote(complet), "--attente", shQuote(attente_entree)),
                "succès inattendu"))
verifier("concordance : entrée en attente absente de la source -> échec",
         echoue(concordance("--strict", "--latex", shQuote(complet), "--attente",
                            shQuote(attente_temoin("entree,fonctions-exposition:nom_disparu,#15,en attente"))),
                "absent de la source de fonctions-exposition"))
verifier("concordance : entrée en attente hors de la forme <catalogue>:<nom> -> échec",
         echoue(concordance("--strict", "--latex", shQuote(complet), "--attente",
                            shQuote(attente_temoin(sprintf("entree,%s,#15,en attente", entree_attendue)))),
                "hors de la forme"))
verifier("concordance : entrée en attente d'un catalogue lui-même en attente -> échec (ligne redondante)",
         echoue(concordance("--strict", "--latex", shQuote(vide), "--attente",
                            shQuote(attente_temoin(c(sprintf("export,%s,#11,en attente", EXPORTS), lignes_catalogues,
                                                     sprintf("entree,fonctions-exposition:%s,#15,en attente",
                                                             entree_attendue))))),
                "ligne redondante"))
# Entrées que le motif ne lit pas : signalées, jamais ignorées (constat M1).
for (cas in list(
  list(nom = "catalogue en majuscules", lignes = "\\catalogue{Roles}{x}"),
  list(nom = "espace avant l'accolade", lignes = "\\catalogue {roles}{x}"),
  list(nom = "accolade dans le nom", lignes = "\\catalogue{roles}{\\textit{x}}"),
  list(nom = "entrée coupée sur deux lignes", lignes = c("\\catalogue{roles}", "{x}")),
  list(nom = "deuxième entrée illisible sur une ligne lue",
       lignes = "\\catalogue{roles}{x} & \\catalogue{Roles}{y}")
)) {
  d <- latex_temoin(c(CATALOGUES_COMPLETS, cas$lignes))
  verifier(sprintf("concordance : entrée de catalogue illisible (%s) -> échec", cas$nom),
           echoue(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                  "entrée de catalogue illisible"))
  unlink(d, recursive = TRUE)
}
# Retrait des commentaires LaTeX : `%` précédé d'un nombre pair de barres
# obliques inverses, hors \verb et premier argument de \url et \href. Une
# citation placée après un `%` qui n'ouvre pas de commentaire est lue (et
# échoue ici, la fonction n'existant pas) ; après un vrai commentaire, elle
# ne l'est pas.
for (cas in list(
  list(nom = "après \\url{...%...}", ligne = "\\url{https://exemple.org/a%20b} \\code{inconnue\\_url()}",
       motif = "inconnue_url() existe"),
  list(nom = "après \\href{...%...}{...}", ligne = "\\href{https://exemple.org/%41}{lien} \\code{inconnue\\_href()}",
       motif = "inconnue_href() existe"),
  list(nom = "après \\verb|...%...|", ligne = "\\verb|50%| \\code{inconnue\\_verb()}",
       motif = "inconnue_verb() existe"),
  list(nom = "après \\%", ligne = "50\\% \\code{inconnue\\_pct()}", motif = "inconnue_pct() existe"),
  list(nom = "après \\\\\\% (trois barres)", ligne = "a\\\\\\% \\code{inconnue\\_trois()}",
       motif = "inconnue_trois() existe")
)) {
  d <- latex_temoin(c(CATALOGUES_COMPLETS, cas$ligne))
  verifier(sprintf("concordance : %% qui n'ouvre pas de commentaire (%s) -> citation lue, échec", cas$nom),
           echoue(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), cas$motif))
  unlink(d, recursive = TRUE)
}
d <- latex_temoin(c(CATALOGUES_COMPLETS, "fin de ligne\\\\% \\code{inconnue\\_commentee()}",
                    "\\url{https://exemple.org/a%20b} texte % \\catalogue{bidule}{commentee}",
                    "\\verb|%| texte % \\code{inconnue\\_apres\\_verb()}"))
verifier("concordance : citations après un vrai commentaire (\\\\%, % après \\url et \\verb) non lues -> code 0",
         passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide))))
unlink(d, recursive = TRUE)
verifier("concordance : catalogue requis absent, hors attente -> échec",
         echoue(concordance("--strict", "--latex", shQuote(sans_roles), "--attente", shQuote(attente_vide)),
                "catalogue requis sans entrée"))
verifier("concordance : catalogues présents et encore en attente -> succès inattendu, échec",
         echoue(concordance("--strict", "--latex", shQuote(complet), "--attente", shQuote(attente_cat)),
                "succès inattendu"))
verifier("concordance : ligne d'attente d'un catalogue inconnu -> échec",
         echoue(concordance("--strict", "--latex", shQuote(vide), "--attente", shQuote(attente_cat_inconnu)),
                "pas un catalogue requis"))
verifier("concordance : ligne d'attente de type inconnu -> échec",
         echoue(concordance("--strict", "--latex", shQuote(cite), "--attente", shQuote(attente_type)),
                "type « fonction »"))
verifier("concordance : ligne d'attente en double -> échec",
         echoue(concordance("--strict", "--latex", shQuote(cite), "--attente", shQuote(attente_doublon)),
                "ligne en double"))
verifier("concordance : liste d'attente à l'ancien format (nom, issue, motif) -> échec",
         echoue(concordance("--strict", "--latex", shQuote(complet), "--attente", shQuote(attente_ancienne)),
                "colonnes lues : nom, issue, motif"))
unlink(c(vide, cite, inconnu, inconnu_args, cite_args, inconnu_2l, inconnu_3l, cite_2l, base_2l, complet, incomplet, en_trop, doublon,
         cat_inconnu, sans_roles, forme), recursive = TRUE)
unlink(c(attente_ok, attente_cat, attente_vide, attente_perimee, attente_sans_issue,
         attente_cat_inconnu, attente_type, attente_doublon, attente_ancienne))

# --- concordance : constantes de version et fiche de construction (#70) ------
#
# Témoins construits sur les valeurs du package (constantes, ORDRE_CHAMPS_FICHE
# et BLOCS_LECTURE_FICHE ; leur égalité à names(fiche) est contrôlée par
# test_serialisation.R), pour rester valables quand la fiche évolue : la
# concordance est lancée sur un document minimal qui reprend les formes lues
# (liste d'items à partir de \textbf{identification}, paragraphe
# \emph{<bloc>}~:, citations des constantes, ligne de catalogue), dans l'état
# juste, puis avec des écarts ; les écarts de constantes, de noms fantômes et
# de blocs, qui se signalent par des messages distincts, sont groupés par
# témoin (un lancement du script coûte quelques secondes).
attente_vide <- attente_temoin(character(0))  # la précédente est supprimée plus haut
NS_TABLEXP <- asNamespace("tablexp")
V_FICHE <- NS_TABLEXP[["VERSION_FICHE"]]
CHAMPS_FICHE <- NS_TABLEXP[["ORDRE_CHAMPS_FICHE"]]
BLOCS_FICHE <- NS_TABLEXP[["BLOCS_LECTURE_FICHE"]]
numero <- function(nom) as.integer(sub("^.*[^0-9]", "", NS_TABLEXP[[nom]]))
code_champs <- function(x, sep) paste(sprintf("\\code{%s}", echapper(x)), collapse = sep)
# Lignes du document minimal ; chaque argument remplace la valeur juste.
# `ajout` : texte ajouté à la fin de la liste des champs ; `phrase` : ligne
# ajoutée après la liste.
fiche_temoin <- function(version = V_FICHE, version_catalogue = V_FICHE, champs = CHAMPS_FICHE,
                         blocs = BLOCS_FICHE, entete = numero("ENTETE_CANONIQUE"),
                         resultat = numero("REPRESENTATION_RESULTAT"),
                         suivi = numero("REPRESENTATION_RESULTAT_SUIVI"),
                         plan = numero("PREMIERE_LIGNE_PLAN"), fiche = numero("PREMIERE_LIGNE_FICHE"),
                         ajout = "", phrase = character(0)) {
  c(sub("\\catalogue{fonctions-rapport}{VERSION\\_FICHE}",
        sprintf("\\catalogue{fonctions-rapport}{VERSION\\_FICHE} & constante & --- & version de la fiche (%s) \\\\", version_catalogue),
        CATALOGUES_COMPLETS, fixed = TRUE),
    "\\begin{itemize}",
    sprintf("  \\item \\textbf{identification}~: %s (\\code{VERSION\\_FICHE}, %s)~; %s%s", code_champs(champs[1L], ""),
            version, code_champs(champs[-1L], "~; "), ajout),
    "\\end{itemize}",
    phrase,
    sprintf("(\\code{ENTETE\\_CANONIQUE}, \\code{\"tablexp canonique %s\"})", entete),
    sprintf("\\code{tablexp resultat %s} (\\code{REPRESENTATION\\_RESULTAT})", resultat),
    sprintf("\\code{tablexp suivi %s} (\\code{REPRESENTATION\\_RESULTAT\\_SUIVI})", suivi),
    sprintf("\\code{tablexp plan %s} (\\code{PREMIERE\\_LIGNE\\_PLAN}) et \\code{tablexp fiche %s}", plan, fiche),
    paste0(paste(sprintf("\\emph{%s}~: %s", names(blocs), vapply(blocs, code_champs, "", sep = ", ")), collapse = "~; "), "."))
}
# Témoins à écarts, chacun avec les motifs que la sortie doit tous contenir.
ecarts_fiche <- list(
  list("sept écarts de constantes (VERSION_FICHE dans la liste et dans le catalogue, cinq en-têtes)",
       fiche_temoin(version = V_FICHE - 1L, version_catalogue = V_FICHE + 1L, entete = 9L, resultat = 9L, suivi = 9L,
                    plan = 9L, fiche = 9L),
       c(sprintf("VERSION_FICHE citée avec sa valeur (%d)", V_FICHE),
         sprintf("le document cite %d, %d, le package %d", V_FICHE - 1L, V_FICHE + 1L, V_FICHE),
         "ENTETE_CANONIQUE citée avec sa valeur", "REPRESENTATION_RESULTAT citée avec sa valeur",
         "REPRESENTATION_RESULTAT_SUIVI citée avec sa valeur",
         "PREMIERE_LIGNE_PLAN citée avec sa valeur", "PREMIERE_LIGNE_FICHE citée avec sa valeur")),
  list("VERSION_FICHE citée en prose (« La constante \\code{VERSION\\_FICHE} vaut N. »)",
       fiche_temoin(phrase = sprintf("La constante \\code{VERSION\\_FICHE} vaut %d.", V_FICHE - 1L)),
       sprintf("le document cite %d, le package %d", V_FICHE - 1L, V_FICHE)),
  list("champ de la fiche absent du document (nombre_lignes_exclues)",
       fiche_temoin(champs = setdiff(CHAMPS_FICHE, "nombre_lignes_exclues")),
       "champs de la fiche absents du document : nombre_lignes_exclues"),
  list("ordre des champs", fiche_temoin(champs = CHAMPS_FICHE[c(2L, 1L, seq_along(CHAMPS_FICHE)[-(1:2)])]),
       "ordre du document"),
  list("trois noms fantômes (en tête de clause, après « et », après une virgule)",
       fiche_temoin(ajout = " \\code{versions} et \\code{fantome\\_et}, \\code{fantome\\_virgule}~; \\code{fantome\\_tete}"),
       "absents de la fiche, du package et de la liste blanche : fantome_et, fantome_virgule, fantome_tete"),
  list("fonction citée avec () inconnue dans la liste des champs",
       fiche_temoin(ajout = " \\code{fonction\\_fantome()}"),
       "absents de la fiche, du package et de la liste blanche : fonction_fantome"),
  list("trois écarts de blocs de lecture (champ absent, ordre d'un bloc, bloc en plus)",
       fiche_temoin(blocs = c(Map(function(champs, b) if (b == "hypothèses") setdiff(champs, "nombre_lignes_exclues")
                                                      else if (b == "calculé") rev(champs) else champs,
                                  BLOCS_FICHE, names(BLOCS_FICHE)), list(en_plus = "plan"))),
       c("bloc hypothèses : document", "bloc calculé : document", "bloc(s) dans le document")),
  list("ordre des blocs de lecture (hypothèses avant calculé)", fiche_temoin(blocs = BLOCS_FICHE[c(2L, 1L, 3L)]),
       "ordre des blocs du document : hypothèses, calculé, rejeu ; ordre du package : calculé, hypothèses, rejeu")
)
verifier("concordance fiche : témoin exact -> code 0 (constantes, champs, blocs)",
         { d <- latex_temoin(fiche_temoin()); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide))) })
for (cas in ecarts_fiche) {
  d <- latex_temoin(cas[[2L]])
  verifier(sprintf("concordance fiche : %s -> échec", cas[[1L]]),
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), cas[[3L]]))
  unlink(d, recursive = TRUE)
}
# Liste d'attente (type fiche) : écart déclaré -> échec attendu ; document juste
# et ligne encore là -> succès inattendu ; nom hors de la liste -> échec.
d_ecart <- latex_temoin(fiche_temoin(version = V_FICHE - 1L)); d_juste <- latex_temoin(fiche_temoin())
attente_fiche_v <- attente_temoin("fiche,VERSION_FICHE,#70,document en retard")
verifier("concordance fiche : écart déclaré en attente (type fiche) -> code 0",
         passe(concordance("--strict", "--latex", shQuote(d_ecart), "--attente", shQuote(attente_fiche_v))))
verifier("concordance fiche : document juste et ligne encore en attente -> succès inattendu, échec",
         echoue(concordance("--strict", "--latex", shQuote(d_juste), "--attente", shQuote(attente_fiche_v)),
                "succès inattendu"))
verifier("concordance fiche : ligne d'attente de type fiche à nom inconnu -> échec",
         echoue(concordance("--strict", "--latex", shQuote(d_juste), "--attente",
                            shQuote(attente_temoin("fiche,VERSION_INCONNUE,#70,x"))), "hors de : VERSION_FICHE"))
unlink(c(d_ecart, d_juste, attente_fiche_v, attente_vide), recursive = TRUE)

# --- concordance : aucun nom coupé par \allowbreak entre deux \code{} (#84) --
#
# Contrôle 6 : deux motifs interdits, \code{}\allowbreak\code{...( et
# \code{...(...}\allowbreak (parenthèse ouverte non fermée). Témoins sur le
# document minimal du bloc #70 (état juste) auquel on ajoute des lignes : les
# formes interdites sont groupées (même ligne, coupure de ligne après
# \allowbreak, espace après \allowbreak, \allowbreak{}, nom coupé dans ses
# arguments, `%` de fin de ligne), de même que les emplois légitimes de
# \allowbreak, qui doivent passer (dont un \allowbreak séparateur entre deux
# citations).
attente_vide <- attente_temoin(character(0))
coupes_interdites <- c(
  "Nom coupé~: \\code{kaplan\\_meier\\_}\\allowbreak\\code{ensemble()}.",
  "Coupure de ligne~: \\code{tests/}\\allowbreak",
  "\\code{fichier(x, y)}.",
  "Espace~: \\code{tablexp::}\\allowbreak \\code{construire\\_table()}.",
  "Accolades~: \\code{lire\\_}\\allowbreak{}\\code{plan()}.",
  "Arguments~: \\code{construire\\_table(}\\allowbreak\\code{donnees)}.",
  "Pour-cent~: \\code{lire\\_}%",
  "\\allowbreak\\code{plan()}.")
allowbreak_licites <- c(
  # chemins et noms sans parenthèse (usage du document), parenthèse avant ou
  # après le \code{}, \allowbreak séparateur (virgule ou texte avant, {} suivi
  # d'un blanc)
  "Chemin~: \\code{etapes/}\\allowbreak\\code{donnees/}\\allowbreak\\code{exclusions} (\\code{c(MOTIFS\\_LIGNES,} \\code{MOTIFS\\_TETE)}).",
  "Voir (\\code{docs/}\\allowbreak\\code{feuille-de-route.md}, §~2) et \\code{construire\\_table()}.",
  "Nom~: \\code{kaplan\\_meier\\_}\\allowbreak\\code{ensemble\\_a\\_risque\\_vide}~; \\code{set.seed()}.",
  "Séparateurs~: \\code{construire\\_table()}, \\allowbreak \\code{set.seed()}~; \\code{stats::sd()}~: \\allowbreak \\code{tools::md5sum()}",
  "et \\code{construire\\_table()}\\allowbreak{} \\code{set.seed()}.",
  "% \\code{commentaire\\_}\\allowbreak\\code{retire()} : ligne commentée")
verifier("concordance \\allowbreak : témoin exact (usages licites de \\allowbreak) -> code 0",
         { d <- latex_temoin(fiche_temoin(phrase = allowbreak_licites)); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide))) })
verifier("concordance \\allowbreak : six noms coupés (même ligne, fin de ligne, espace, {}, arguments, après `%`) -> échec",
         { d <- latex_temoin(fiche_temoin(phrase = coupes_interdites)); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                       c("aucun nom de fonction coupé par \\allowbreak entre deux \\code{}",
                         "6 occurrence(s)", "« \\code{kaplan\\_meier\\_}\\allowbreak\\code{ensemble( »",
                         "« \\code{tests/}\\allowbreak \\code{fichier( »",
                         "« \\code{tablexp::}\\allowbreak \\code{construire\\_table( »",
                         "« \\code{lire\\_}\\allowbreak{}\\code{plan( »",
                         "« \\code{construire\\_table(}\\allowbreak »",
                         "« \\code{lire\\_} \\allowbreak\\code{plan( »")) })
unlink(attente_vide)

# --- concordance : citations « mot pour mot » (contrôle 7 ; #130) -----------------
#
# Témoins sur le document minimal du bloc #70 (état juste) auquel on ajoute des
# marqueurs `% citation : CONSTANTE["libellé"]` suivis de la citation « »,
# construite ici, indépendamment du script, par l'inverse de la règle de
# normalisation (% -> \%, _ -> \_, ~ -> \textasciitilde{}, ^ -> \^{}, espaces et
# retours à la ligne ; #609), sur les valeurs de CONVENTIONS_TEXTE et de
# MENTIONS_RAPPORT. Une valeur dont l'écriture LaTeX n'est pas l'inverse de la
# règle fermée (barre oblique inverse, accolade, #, $, &, « ou » qui borneraient
# la citation, blancs de bord ou doubles) ne se cite pas : elle est écartée du
# témoin, et l'écart est compté ci-dessous. Les témoins opèrent sur une copie
# temporaire, jamais sur docs/latex/.
attente_vide <- attente_temoin(character(0))
CITABLES <- list(CONVENTIONS_TEXTE = NS_TABLEXP[["CONVENTIONS_TEXTE"]], MENTIONS_RAPPORT = NS_TABLEXP[["MENTIONS_RAPPORT"]])
citable <- function(v) !grepl("[\\\\{}#$&\u00ab\u00bb]|[[:space:]]{2}|^[[:space:]]|[[:space:]]$", v)
libelles_citables <- lapply(CITABLES, function(v) names(v)[vapply(v, citable, logical(1L)) & !grepl("[^a-z0-9_]", names(v))])
latex_citation <- function(v) {
  for (e in list(c("%", "\\%"), c("_", "\\_"), c("~", "\\textasciitilde{}"), c("^", "\\^{}")))
    v <- gsub(e[1L], e[2L], v, fixed = TRUE)
  l <- strwrap(v, width = 70)
  l[1L] <- paste0("«~", l[1L]); l[length(l)] <- paste0(l[length(l)], "~»")
  l
}
marqueur <- function(constante, libelle) sprintf("%% citation : %s[\"%s\"]", constante, libelle)
bloc_citation <- function(constante, libelle, valeur = CITABLES[[constante]][[libelle]])
  c("", marqueur(constante, libelle), latex_citation(valeur))
blocs_justes <- unlist(lapply(names(CITABLES), function(k)
  unlist(lapply(libelles_citables[[k]], function(l) bloc_citation(k, l)))), use.names = FALSE)
# Phrases « mot pour mot » marquées : citation d'une constante, exemptions (dont
# l'expression coupée par un passage à la ligne).
phrases_marquees <- c("", "Le moteur écrit, mot pour mot~:", marqueur("CONVENTIONS_TEXTE", "dates"),
                      latex_citation(CITABLES$CONVENTIONS_TEXTE[["dates"]]),
                      "", "Un test relit la mention mot pour mot,", "% citation : aucune (témoin : test, aucune constante citée)",
                      "puis la mention dite mot", "pour mot~;", "% citation : aucune (témoin : expression coupée par un retour à la ligne)",
                      "", "Un autre test relit mot\\ pour\\ mot,", "% citation : aucune (témoin : espaces de contrôle)",
                      # pas des expressions : mots non bornés
                      "", "Le calcul est motivé : mot pour motiver, mot pour moteur, automot pour mots.")
lignes_justes <- fiche_temoin(phrase = c(blocs_justes, phrases_marquees))
# Écrit en octets (writeLines(useBytes = TRUE)) : sous la locale C, cat() d'une
# chaîne marquée UTF-8 écrit « <U+00EE> ».
writeLines(enc2utf8(sprintf("Temoin des citations : %d libelle(s) citable(s) sur %d (CONVENTIONS_TEXTE : %s non citables ; MENTIONS_RAPPORT : %d non citables)",
                            sum(lengths(libelles_citables)), sum(lengths(CITABLES)),
                            paste(setdiff(names(CITABLES$CONVENTIONS_TEXTE), libelles_citables$CONVENTIONS_TEXTE), collapse = ", "),
                            length(CITABLES$MENTIONS_RAPPORT) - length(libelles_citables$MENTIONS_RAPPORT))),
           useBytes = TRUE)
verifier("concordance citations : témoin exact (tous les libellés citables, exemptions) -> code 0",
         { d <- latex_temoin(lignes_justes); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide))) })
verifier("concordance citations : le témoin cite doubles (valeur avec %) et au moins une valeur à souligné",
         all(c("doubles", "dates") %in% libelles_citables$CONVENTIONS_TEXTE) &&
           any(grepl("_", CITABLES$MENTIONS_RAPPORT[libelles_citables$MENTIONS_RAPPORT], fixed = TRUE)) &&
           any(grepl("\\%", lignes_justes, fixed = TRUE)) && any(grepl("\\_", lignes_justes, fixed = TRUE)))
# Critère 3 : un caractère altéré dans la copie de la citation de doubles ; le
# message donne le libellé, la ligne du marqueur et la première position d'écart
# (point de code du texte normalisé, de 1).
doubles <- CITABLES$CONVENTIONS_TEXTE[["doubles"]]
pos_altere <- regexpr("17 chiffres", doubles, fixed = TRUE)[[1L]] + 1L
lignes_altere <- fiche_temoin(phrase = c(bloc_citation("CONVENTIONS_TEXTE", "doubles",
                                                       sub("17 chiffres", "18 chiffres", doubles, fixed = TRUE)),
                                         bloc_citation("MENTIONS_RAPPORT", "titre_document")))
ligne_marqueur <- which(lignes_altere == marqueur("CONVENTIONS_TEXTE", "doubles"))
verifier("concordance citations : un caractère altéré (17 -> 18) -> échec, libellé, ligne et position d'écart",
         { d <- latex_temoin(lignes_altere); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                       c(sprintf("citation CONVENTIONS_TEXTE[\"doubles\"] (temoin.tex ligne %d) égale à la valeur de la constante",
                                 ligne_marqueur),
                         sprintf("première différence à la position %d du texte normalisé", pos_altere),
                         "document « lu fait foi ; 18 chiffres", "constante « lu fait foi ; 17 chiffres")) })
# Libellé inexistant, constante hors de la liste, marqueur illisible, citation
# absente (paragraphe sans « »), citation tronquée du dernier caractère (position
# n + 1), un marqueur juste en plus : chaque écart a son message.
tronquee <- substr(CITABLES$CONVENTIONS_TEXTE[["dates"]], 1L, nchar(CITABLES$CONVENTIONS_TEXTE[["dates"]]) - 1L)
lignes_ecarts <- fiche_temoin(phrase = c(
  bloc_citation("CONVENTIONS_TEXTE", "libelle_inexistant", "texte quelconque"),
  bloc_citation("CONSTANTES_INCONNUES", "doubles", "texte quelconque"),
  "", "% citation : CONVENTIONS_TEXTE[doubles]", "«~texte~»",
  "", marqueur("MENTIONS_RAPPORT", "titre_document"), "Aucune citation entre guillemets dans ce paragraphe.",
  "", "% citation : aucune ()", "",
  bloc_citation("CONVENTIONS_TEXTE", "dates", tronquee),
  bloc_citation("MENTIONS_RAPPORT", "titre_document")))
verifier("concordance citations : libellé inexistant, constante inconnue, marqueur illisible, citation absente, citation tronquée -> échec",
         { d <- latex_temoin(lignes_ecarts); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                       c("libellé « libelle_inexistant » inexistant dans CONVENTIONS_TEXTE",
                         "constante CONSTANTES_INCONNUES non citable (admises : CONVENTIONS_TEXTE, MENTIONS_RAPPORT, MENTIONS_RAPPORT_PAR_ETAT_DE$<élément>)",
                         "marqueur illisible : temoin.tex ligne", "aucune citation « » entre le marqueur et le marqueur suivant ou la fin de son paragraphe",
                         sprintf("première différence à la position %d du texte normalisé", nchar(tronquee) + 1L),
                         "citation MENTIONS_RAPPORT[\"titre_document\"] (temoin.tex ligne")) })
# Critère 4 : une phrase « mot pour mot » sans marqueur sur la ligne suivante
# (marqueur deux lignes plus loin, ou absent) fait échouer la batterie ; déclarée
# en attente (type citation), elle est un échec attendu, et un document juste
# avec la ligne encore là un succès inattendu.
phrase_longue <- "Éléphants énormes écrivent à l'éditeur une très longue phrase accentuée, mot pour mot."
lignes_sans_marqueur <- fiche_temoin(phrase = c("", "Le moteur écrit la mention mot pour mot.", "",
                                                "Autre phrase, dite MOT POUR MOT,", "et sa suite.", marqueur("CONVENTIONS_TEXTE", "dates"),
                                                latex_citation(CITABLES$CONVENTIONS_TEXTE[["dates"]]),
                                                "", "Séparateur de contrôle, mot\\ pour\\ mot", "% commentaire", "", phrase_longue))
debut_longue <- intToUtf8(utf8ToInt(phrase_longue)[1:60])
attente_citation <- attente_temoin("citation,marqueurs,#130,documentation en retard")
verifier("concordance citations : deux phrases « mot pour mot » sans marqueur sur la ligne suivante -> échec",
         { d <- latex_temoin(lignes_sans_marqueur); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                       c("toute expression « mot pour mot » est suivie d'un marqueur de citation",
                         "4 expression(s) sans marqueur sur la ligne suivante",
                         "Le moteur écrit la mention mot pour mot.", "Autre phrase, dite MOT POUR MOT,",
                         "Séparateur de contrôle, mot\\ pour\\ mot",
                         # tronquée à 60 points de code, sans couper un caractère
                         sprintf("« %s »", debut_longue))) })
# m1 : même témoin sous la locale C
verifier("concordance citations : phrases sans marqueur sous LC_ALL=C -> même verdict, troncature par points de code",
         { d <- latex_temoin(lignes_sans_marqueur); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                                        env = "LC_ALL=C"),
                       c("4 expression(s) sans marqueur sur la ligne suivante", sprintf("« %s »", debut_longue))) })
verifier("concordance citations : phrases sans marqueur déclarées en attente (type citation) -> code 0",
         { d <- latex_temoin(lignes_sans_marqueur); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_citation))) })
verifier("concordance citations : document juste et ligne encore en attente -> succès inattendu, échec",
         { d <- latex_temoin(lignes_justes); on.exit(unlink(d, recursive = TRUE))
           echoue(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_citation)), "succès inattendu") })
verifier("concordance citations : ligne d'attente de type citation à nom inconnu -> échec",
         { d <- latex_temoin(lignes_justes); on.exit(unlink(d, recursive = TRUE))
           echoue(concordance("--strict", "--latex", shQuote(d), "--attente",
                              shQuote(attente_temoin("citation,inconnu,#130,x"))), "hors de : marqueurs") })
# Marqueurs mal formés : variantes de casse, de nombre de `%` et de nombre du mot,
# chacune lue comme marqueur et déclarée illisible (une ligne de commentaire qui
# ressemble à un marqueur n'est jamais ignorée en silence) ; le marqueur exact du
# même document reste lu.
variantes <- c("% Citation : CONVENTIONS_TEXTE[\"dates\"]", "%% citation : CONVENTIONS_TEXTE[\"dates\"]",
               "% citations : CONVENTIONS_TEXTE[\"dates\"]", "% CITATION: aucune (motif)")
lignes_variantes <- fiche_temoin(phrase = c(unlist(lapply(variantes, function(v) c("", v))),
                                            bloc_citation("CONVENTIONS_TEXTE", "dates")))
verifier("concordance citations : `% Citation :`, `%% citation :`, `% citations :`, `% CITATION:` -> marqueurs illisibles, échec",
         { d <- latex_temoin(lignes_variantes); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                       c(sprintf("marqueur illisible : %s",
                                 paste(sprintf("temoin.tex ligne %d", match(variantes, lignes_variantes)), collapse = " ; ")),
                         "Marqueurs de citation : 5 ;")) })

# --- #609 : `\textasciitilde{}` et `\^{}` lus par la règle fermée ; forme « fragment » ---
#
# Règle fermée étendue : `\textasciitilde{}` lu `~`, `\^{}` lu `^` ; le témoin exact
# ci-dessus cite désormais toute valeur à `~` ou `^` sans « ou » (latex_citation()
# écrit l'inverse), ce qui échoue sur la règle d'avant. Forme `(fragment)` : le
# marqueur demande l'inclusion de la citation normalisée dans la valeur. Chaque
# écart a son mutant (une citation altérée d'un caractère, un fragment absent de la
# mention) ; le plus long préfixe inclus est recompté ici par une boucle
# indépendante de celle du script.
mention <- function(l) CITABLES$MENTIONS_RAPPORT[[l]]
marqueur_fragment <- function(constante, libelle) paste(marqueur(constante, libelle), "(fragment)")
bloc_fragment <- function(libelle, texte_latex, constante = "MENTIONS_RAPPORT")
  c("", marqueur_fragment(constante, libelle), texte_latex)
# Première position d'un caractère dans la valeur (points de code) ; fenêtre de
# 25 caractères de part et d'autre de la première occurrence de `ch`.
pos1 <- function(v, ch) regexpr(ch, v, fixed = TRUE)[[1L]]
fenetre <- function(v, ch, marge = 25L) trimws(substr(v, max(1L, pos1(v, ch) - marge), pos1(v, ch) + marge))
# Écart d'un cas : la sortie contient, sur une ligne unique, l'étiquette `c[1]` (ligne
# « [ECHEC] citation ... »), et la ligne qui la suit porte le détail `c[2]` ; code de
# sortie non nul. Lie le message au libellé et à la ligne du marqueur.
echoue_paires <- function(r, cas) {
  v <- vapply(cas, function(c) {
    i <- which(grepl(c[1L], r$sortie, fixed = TRUE, useBytes = TRUE))
    length(i) == 1L && i < length(r$sortie) && grepl(c[2L], r$sortie[i + 1L], fixed = TRUE, useBytes = TRUE)
  }, logical(1L))
  if (r$statut != 0L && all(v)) TRUE
  else paste("code de sortie", r$statut, "; cas non signalés :", paste(vapply(cas[!v], `[`, "", 1L), collapse = " | "),
             "| sortie :", paste(r$sortie, collapse = " | "))
}
# Plus long préfixe de `f` inclus dans `v`, par essais successifs.
prefixe_inclus <- function(f, v) {
  k <- 0L
  while (k < nchar(f) && grepl(substr(f, 1L, k + 1L), v, fixed = TRUE)) k <- k + 1L
  k
}
verifier("concordance #609 : les mentions à ~ ou ^ des témoins sont des libellés citables (sans « ou »)",
         all(c("positionnement_methode", "positionnement_brass", "positionnement_glm_reference", "lissage_quadratique",
               "validation_monte_carlo", "validation_h0", "validation_h0_positionnee", "lissage_conservation",
               "positionnement_glm_reference_forme") %in% libelles_citables$MENTIONS_RAPPORT) &&
           !("positionnement_ecart_note" %in% libelles_citables$MENTIONS_RAPPORT) &&
           all(grepl("~", CITABLES$MENTIONS_RAPPORT[c("positionnement_methode", "positionnement_brass", "validation_monte_carlo")], fixed = TRUE)) &&
           all(grepl("^", CITABLES$MENTIONS_RAPPORT[c("positionnement_methode", "positionnement_glm_reference", "lissage_quadratique")], fixed = TRUE)))
verifier("concordance #609 : le témoin exact cite des valeurs à ~ et à ^ (\\textasciitilde{} et \\^{} dans le document)",
         any(grepl("\\textasciitilde{}", lignes_justes, fixed = TRUE)) && any(grepl("\\^{}", lignes_justes, fixed = TRUE)))
# Piste 1 : mentions entières à ~ et à ^ (SMR : 2 et 2 ; Brass : 3 et 1), citées avec
# \textasciitilde{} et \^{} -> code 0 ; échoue sur la règle d'avant.
lignes_tilde <- fiche_temoin(phrase = c(bloc_citation("MENTIONS_RAPPORT", "positionnement_methode"),
                                        bloc_citation("MENTIONS_RAPPORT", "positionnement_brass")))
verifier("concordance #609 : mentions entières à \\textasciitilde{} et \\^{} (positionnement_methode, positionnement_brass) -> code 0",
         { d <- latex_temoin(lignes_tilde); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide))) })
# Mutants de la piste 1, un libellé chacun : (a) un ~ remplacé par un tiret ; (b) le
# ~ écrit seul (espace insécable, lue comme une espace : deux chaînes distinctes
# ne s'égalent pas) ; (c) \^{} supprimé ; (d) \^ sans {} ; (e) \textasciitilde sans {}.
# Position attendue : première occurrence du caractère altéré dans la valeur.
mutants_p1 <- list(
  a = list(l = "positionnement_methode", ch = "~",
           lignes = function(v) latex_citation(sub("~", "-", v, fixed = TRUE))),
  b = list(l = "positionnement_brass", ch = "~",
           lignes = function(v) gsub("\\textasciitilde{}", "~", latex_citation(v), fixed = TRUE)),
  c = list(l = "positionnement_glm_reference", ch = "^",
           lignes = function(v) gsub("\\^{}", "", latex_citation(v), fixed = TRUE)),
  d = list(l = "lissage_quadratique", ch = "^",
           lignes = function(v) gsub("\\^{}", "\\^", latex_citation(v), fixed = TRUE)),
  e = list(l = "validation_monte_carlo", ch = "~",
           lignes = function(v) gsub("\\textasciitilde{}", "\\textasciitilde", latex_citation(v), fixed = TRUE)))
lignes_mutants_p1 <- fiche_temoin(phrase = unlist(lapply(mutants_p1, function(m)
  c("", marqueur("MENTIONS_RAPPORT", m$l), m$lignes(mention(m$l)))), use.names = FALSE))
verifier("concordance #609 : ~ altéré, ~ écrit seul, \\^{} supprimé, \\^ et \\textasciitilde sans {} -> échec, libellé et première position d'écart",
         { d <- latex_temoin(lignes_mutants_p1); on.exit(unlink(d, recursive = TRUE))
           echoue_paires(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                         lapply(mutants_p1, function(m)
                           c(sprintf("citation MENTIONS_RAPPORT[\"%s\"] (temoin.tex ligne %d) égale à la valeur de la constante",
                                     m$l, which(lignes_mutants_p1 == marqueur("MENTIONS_RAPPORT", m$l))),
                             sprintf("première différence à la position %d du texte normalisé", pos1(mention(m$l), m$ch))))) })
# Piste 2, fragments justes : fragment de #602 (puis, s'il échoue ... colonne
# algorithme)), fragment à ~ et ^ de la mention qui reste non citable entière
# (positionnement_ecart_note, « » dans la valeur), mention entière sous la forme
# fragment, début, fin et fragment à souligné ; une expression « mot pour mot »
# suivie d'un marqueur fragment.
brass <- mention("positionnement_brass")
debut_602 <- pos1(brass, "puis, s'il ")
fin_602 <- pos1(brass, "colonne algorithme)") + nchar("colonne algorithme)") - 1L
frag_602 <- substr(brass, debut_602, fin_602)
note <- mention("positionnement_ecart_note")
frag_note <- substr(note, pos1(note, "q_x = SMR"), pos1(note, "q^") + 1L)
methode <- mention("positionnement_methode")
fragments_justes <- list(
  list("positionnement_brass", frag_602),
  list("positionnement_ecart_note", frag_note),
  list("positionnement_brass_ecart_note", mention("positionnement_brass_ecart_note")),
  list("positionnement_methode", substr(methode, 1L, 40L)),
  list("validation_h0", substring(mention("validation_h0"), nchar(mention("validation_h0")) - 39L)),
  list("positionnement_glm_reference", fenetre(mention("positionnement_glm_reference"), "^")),
  list("positionnement_brass", fenetre(brass, "_")))
lignes_fragments <- fiche_temoin(phrase = c(
  unlist(lapply(fragments_justes, function(f) bloc_fragment(f[[1L]], latex_citation(f[[2L]]))), use.names = FALSE),
  "", "Le rapport écrit, mot pour mot~:", marqueur_fragment("MENTIONS_RAPPORT", "positionnement_brass"),
  latex_citation(frag_602)))
verifier("concordance #609 : fragments justes (#602, note SMR à ~ et ^, mention entière, début, fin, à ^ et à _) -> code 0",
         { d <- latex_temoin(lignes_fragments); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide))) })
verifier("concordance #609 : les fragments justes valent des sous-chaînes strictes, dont un à ~ et ^, un à _ et un sur plusieurs lignes",
         all(vapply(fragments_justes, function(f) grepl(f[[2L]], mention(f[[1L]]), fixed = TRUE), logical(1L))) &&
           grepl("~", frag_note, fixed = TRUE) && grepl("^", frag_note, fixed = TRUE) &&
           nchar(frag_602) > 70L && nchar(frag_602) < nchar(brass) && grepl("_", fragments_justes[[7L]][[2L]], fixed = TRUE))
# Mutants de la piste 2, un libellé chacun. `doc` : le texte normalisé que lit le
# script, écrit ici à la main ; l'écart attendu donne le plus long préfixe inclus.
f_alt <- sub("Newton-Raphson", "Newton-Raphsom", frag_602, fixed = TRUE)
f_absent <- substr(mention("positionnement_brass_forme"), 1L, 60L)
w_tilde <- fenetre(mention("positionnement_methode"), "~")
w_caret <- fenetre(mention("positionnement_glm_reference"), "^")
w_tilde2 <- fenetre(mention("validation_h0_positionnee"), "~")
v_mc <- mention("validation_monte_carlo")
mutants_p2 <- list(
  alteree = list(l = "positionnement_brass", doc = f_alt, lignes = latex_citation(f_alt)),
  absente = list(l = "validation_h0", doc = f_absent, lignes = latex_citation(f_absent)),
  tilde_seul = list(l = "positionnement_methode", doc = gsub("~", " ", w_tilde, fixed = TRUE),
                    lignes = gsub("\\textasciitilde{}", "~", latex_citation(w_tilde), fixed = TRUE)),
  accent_supprime = list(l = "positionnement_glm_reference", doc = gsub("^", "", w_caret, fixed = TRUE),
                         lignes = gsub("\\^{}", "", latex_citation(w_caret), fixed = TRUE)),
  sans_accolades = list(l = "validation_h0_positionnee", doc = gsub("~", "\\textasciitilde", w_tilde2, fixed = TRUE),
                        lignes = gsub("\\textasciitilde{}", "\\textasciitilde", latex_citation(w_tilde2), fixed = TRUE)),
  trop_long = list(l = "validation_monte_carlo", doc = paste(v_mc, "x"), lignes = latex_citation(paste(v_mc, "x"))))
lignes_mutants_p2 <- fiche_temoin(phrase = c(
  unlist(lapply(mutants_p2, function(m) bloc_fragment(m$l, m$lignes)), use.names = FALSE),
  bloc_fragment("lissage_quadratique", "«~~»"), bloc_fragment("lissage_conservation", "« »"),
  bloc_fragment("libelle_inexistant", latex_citation("texte quelconque"))))
etiquette_fragment <- function(l) sprintf("citation MENTIONS_RAPPORT[\"%s\"] (fragment) (temoin.tex ligne %d) incluse dans la valeur de la constante",
                                          l, which(lignes_mutants_p2 == marqueur_fragment("MENTIONS_RAPPORT", l)))
cas_p2 <- c(
  lapply(mutants_p2, function(m) {
    doc <- trimws(gsub("[[:space:]]+", " ", m$doc))
    k <- prefixe_inclus(doc, mention(m$l))
    c(etiquette_fragment(m$l),
      sprintf("fragment non inclus dans la valeur de la constante : le plus long préfixe inclus compte %d point(s) de code sur %d, première position hors de la valeur %d",
              k, nchar(doc), k + 1L))
  }),
  list(c(etiquette_fragment("lissage_quadratique"), "fragment vide"), c(etiquette_fragment("lissage_conservation"), "fragment vide"),
       c(etiquette_fragment("libelle_inexistant"), "libellé « libelle_inexistant » inexistant dans MENTIONS_RAPPORT")))
verifier("concordance #609 : fragment altéré, absent, ~ écrit seul, \\^{} supprimé, \\textasciitilde sans {}, trop long, vide, libellé inexistant -> échec, plus long préfixe inclus",
         { d <- latex_temoin(lignes_mutants_p2); on.exit(unlink(d, recursive = TRUE))
           echoue_paires(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), cas_p2) })
verifier("concordance #609 : mêmes fragments fautifs sous LC_ALL=C -> même verdict, préfixe compté en points de code",
         { d <- latex_temoin(lignes_mutants_p2); on.exit(unlink(d, recursive = TRUE))
           echoue_paires(executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                                          env = "LC_ALL=C"), cas_p2) })
# Le fragment sans la forme `(fragment)` reste jugé à l'égalité (aucune inclusion
# silencieuse) ; les variantes du marqueur sont illisibles.
lignes_egalite <- fiche_temoin(phrase = c("", marqueur("MENTIONS_RAPPORT", "positionnement_brass"), latex_citation(frag_602)))
verifier("concordance #609 : un fragment sous un marqueur sans `(fragment)` -> échec à l'égalité, première position d'écart",
         { d <- latex_temoin(lignes_egalite); on.exit(unlink(d, recursive = TRUE))
           echoue_paires(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                         list(c(sprintf("citation MENTIONS_RAPPORT[\"positionnement_brass\"] (temoin.tex ligne %d) égale à la valeur de la constante",
                                        which(lignes_egalite == marqueur("MENTIONS_RAPPORT", "positionnement_brass"))),
                                "première différence à la position 1 du texte normalisé"))) })
variantes_fragment <- paste(marqueur("MENTIONS_RAPPORT", "positionnement_brass"),
                            c("(Fragment)", "(fragments)", "(fragment", "fragment", "(fragment) suite", "()"))
lignes_variantes_fragment <- fiche_temoin(phrase = c(unlist(lapply(variantes_fragment, function(v) c("", v))),
                                                      bloc_fragment("positionnement_brass", latex_citation(frag_602))))
verifier("concordance #609 : `(Fragment)`, `(fragments)`, `(fragment`, `fragment`, `(fragment) suite`, `()` -> marqueurs illisibles, échec",
         { d <- latex_temoin(lignes_variantes_fragment); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                       c(sprintf("marqueur illisible : %s",
                                 paste(sprintf("temoin.tex ligne %d", match(variantes_fragment, lignes_variantes_fragment)), collapse = " ; ")),
                         "Marqueurs de citation : 7 ;")) })
unlink(c(attente_vide, attente_citation))

# --- #422 : marqueur d'expression `JEU$élément["libellé"]` (jeux par état de départ) ---
#
# Grammaire fermée du marqueur : `CONSTANTE["libellé"]` ou
# `MENTIONS_RAPPORT_PAR_ETAT_DE$élément["libellé"]`, résolue par selon_etat_de()
# dans l'espace de noms ; `$tete` vaut la forme courte MENTIONS_RAPPORT. Valeurs
# relues dans le package (MENTIONS_RAPPORT_PAR_ETAT_DE), jamais recopiées ; la
# phrase « transpose » est la seule citation propre au contrat de docs/latex/
# (avis de forme d'architect, PR #615). Chaque document est lancé sous la locale C
# et sous une locale UTF-8, avec le même verdict.
attente_vide <- attente_temoin(character(0))
LOCALE_UTF8_422 <- locale_utf8_disponible()
verifier("concordance #422 : une locale UTF-8 est disponible pour les témoins (CI : C.UTF-8)", nzchar(LOCALE_UTF8_422))
LOCALES_422 <- c("LC_ALL=C", paste0("LC_ALL=", LOCALE_UTF8_422))
JEU_422 <- "MENTIONS_RAPPORT_PAR_ETAT_DE"
MENTIONS_ETAT <- NS_TABLEXP[[JEU_422]]
jeu_el <- function(element) paste0(JEU_422, "$", element)
# (a) la phrase « transpose », tirée de la valeur contrat de positionnement_ecart_note
# (du début de la phrase au premier point qui suit), absente de la valeur tete.
note_contrat <- MENTIONS_ETAT$contrat[["positionnement_ecart_note"]]
debut_transpose <- regexpr("L'outil transpose", note_contrat, fixed = TRUE)[[1L]]
phrase_transpose <- substr(note_contrat, debut_transpose,
                           debut_transpose + regexpr(".", substring(note_contrat, debut_transpose), fixed = TRUE)[[1L]] - 1L)
verifier("concordance #422 : la phrase « transpose » est dans la valeur contrat de positionnement_ecart_note, pas dans la valeur tete",
         identical(phrase_transpose, "L'outil transpose \u00e0 la transition \u00e9tudi\u00e9e la m\u00e9thode de la note.") &&
           !grepl(phrase_transpose, MENTIONS_ETAT$tete[["positionnement_ecart_note"]], fixed = TRUE))
# (c) un libellé dont les valeurs tete et contrat diffèrent, citables entières l'une et
# l'autre : le plus court (le choix suit les valeurs du package).
differents <- names(MENTIONS_ETAT$tete)[MENTIONS_ETAT$tete != MENTIONS_ETAT$contrat[names(MENTIONS_ETAT$tete)]]
differents <- differents[vapply(differents, function(l) citable(MENTIONS_ETAT$tete[[l]]) && citable(MENTIONS_ETAT$contrat[[l]]),
                                logical(1L)) & !grepl("[^a-z0-9_]", differents)]
verifier("concordance #422 : au moins un libellé citable diffère entre tete et contrat",
         length(differents) >= 1L && identical(names(MENTIONS_ETAT), c("tete", "contrat")))
l_422 <- differents[which.min(nchar(MENTIONS_ETAT$contrat[differents]))]
v_tete <- MENTIONS_ETAT$tete[[l_422]]; v_contrat <- MENTIONS_ETAT$contrat[[l_422]]
pos_tete_contrat <- local({
  a <- utf8ToInt(v_tete); b <- utf8ToInt(v_contrat); n <- min(length(a), length(b))
  i <- which(a[seq_len(n)] != b[seq_len(n)]); if (length(i)) i[1L] else n + 1L
})
writeLines(enc2utf8(sprintf("Temoin #422 : libelle %s (tete et contrat differents a la position %d)", l_422, pos_tete_contrat)),
           useBytes = TRUE)
# Document juste : (a) la phrase sous `$contrat[...] (fragment)` ; (c) la valeur contrat
# entière sous `$contrat` ; (d) la valeur tete sous `$tete` et sous la forme courte.
lignes_justes_422 <- fiche_temoin(phrase = c(
  bloc_fragment("positionnement_ecart_note", latex_citation(phrase_transpose), constante = jeu_el("contrat")),
  bloc_citation(jeu_el("contrat"), l_422, v_contrat),
  bloc_citation(jeu_el("tete"), l_422, v_tete),
  bloc_citation("MENTIONS_RAPPORT", l_422, v_tete)))
for (env in LOCALES_422)
  verifier(sprintf("concordance #422 : phrase « transpose » sous $contrat (fragment), valeur contrat entière sous $contrat, valeur tete sous $tete et sous MENTIONS_RAPPORT sous %s -> code 0", env),
           { d <- latex_temoin(lignes_justes_422); on.exit(unlink(d, recursive = TRUE))
             passe(executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), env = env)) })
# Document des écarts : (b) mutation « transpose » -> « transposent » ; la phrase sous
# la forme courte (valeur tete) ; (c) la valeur tete sous `$contrat` ; (d) une même
# altération sous `$tete` et sous la forme courte, même position ; (e) les cinq écarts
# nommés de la résolution (message avec l'expression complète).
transposent <- sub("transpose", "transposent", phrase_transpose, fixed = TRUE)
v_tete_x <- paste(v_tete, "x")
lignes_ecarts_422 <- fiche_temoin(phrase = c(
  bloc_fragment("positionnement_ecart_note", latex_citation(transposent), constante = jeu_el("contrat")),
  bloc_fragment("positionnement_ecart_note", latex_citation(phrase_transpose)),
  bloc_citation(jeu_el("contrat"), l_422, v_tete),
  bloc_citation(jeu_el("tete"), l_422, v_tete_x),
  bloc_citation("MENTIONS_RAPPORT", l_422, v_tete_x),
  bloc_citation("CONSTANTES_INCONNUES$tete", "titre_document", "texte quelconque"),
  bloc_citation(JEU_422, "titre_document", "texte quelconque"),
  bloc_citation("MENTIONS_RAPPORT$contrat", "titre_document", "texte quelconque"),
  bloc_citation(jeu_el("tetes"), "titre_document", "texte quelconque"),
  bloc_citation(jeu_el("contrat"), "libelle_inexistant", "texte quelconque")))
ligne_422 <- function(m) which(lignes_ecarts_422 == m)
etiquette_422 <- function(expr, l, fragment = FALSE)
  sprintf("citation %s[\"%s\"]%s (temoin.tex ligne %d) %s la valeur de la constante", expr, l,
          if (fragment) " (fragment)" else "",
          ligne_422(if (fragment) marqueur_fragment(expr, l) else marqueur(expr, l)),
          if (fragment) "incluse dans" else "égale à")
prefixe_fragment <- function(f, v) {
  k <- prefixe_inclus(f, v)
  sprintf("fragment non inclus dans la valeur de la constante : le plus long préfixe inclus compte %d point(s) de code sur %d, première position hors de la valeur %d",
          k, nchar(f), k + 1L)
}
cas_422 <- list(
  b = c(etiquette_422(jeu_el("contrat"), "positionnement_ecart_note", TRUE), prefixe_fragment(transposent, note_contrat)),
  tete_courte = c(etiquette_422("MENTIONS_RAPPORT", "positionnement_ecart_note", TRUE),
                  prefixe_fragment(phrase_transpose, MENTIONS_ETAT$tete[["positionnement_ecart_note"]])),
  c = c(etiquette_422(jeu_el("contrat"), l_422),
        sprintf("première différence à la position %d du texte normalisé", pos_tete_contrat)),
  d_tete = c(etiquette_422(jeu_el("tete"), l_422),
             sprintf("première différence à la position %d du texte normalisé", nchar(v_tete) + 1L)),
  d_courte = c(etiquette_422("MENTIONS_RAPPORT", l_422),
               sprintf("première différence à la position %d du texte normalisé", nchar(v_tete) + 1L)),
  e_constante = c(etiquette_422("CONSTANTES_INCONNUES$tete", "titre_document"),
                  "constante CONSTANTES_INCONNUES non citable (admises : CONVENTIONS_TEXTE, MENTIONS_RAPPORT, MENTIONS_RAPPORT_PAR_ETAT_DE$<élément>)"),
  e_requis = c(etiquette_422(JEU_422, "titre_document"),
               "MENTIONS_RAPPORT_PAR_ETAT_DE est un jeu par porteur de l'état de départ : élément requis ($tete ou $contrat)"),
  e_refuse = c(etiquette_422("MENTIONS_RAPPORT$contrat", "titre_document"),
               "MENTIONS_RAPPORT n'est pas un jeu : élément $contrat refusé"),
  e_hors = c(etiquette_422(jeu_el("tetes"), "titre_document"), "élément $tetes hors de ETATS_DE_MENTION (tete, contrat)"),
  e_libelle = c(etiquette_422(jeu_el("contrat"), "libelle_inexistant"),
                "libellé « libelle_inexistant » inexistant dans MENTIONS_RAPPORT_PAR_ETAT_DE$contrat"))
verifier("concordance #422 : les témoins d'écart sont des écarts (mutation hors de la valeur, tete != contrat au libellé choisi)",
         !grepl(transposent, note_contrat, fixed = TRUE) && !identical(v_tete, v_contrat) &&
           "titre_document" %in% names(MENTIONS_ETAT$contrat))
for (env in LOCALES_422)
  verifier(sprintf("concordance #422 : « transposent », phrase contrat sous la forme courte, valeur tete sous $contrat, même altération sous $tete et MENTIONS_RAPPORT, cinq écarts de résolution sous %s -> échec, chaque cas nommé", env),
           { d <- latex_temoin(lignes_ecarts_422); on.exit(unlink(d, recursive = TRUE))
             echoue_paires(executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                                            env = env), cas_422) })
# (f) hors de la grammaire : texte après la forme, `[[`, blanc avant `[`, élément en
# majuscules, élément vide, deux éléments -> marqueurs illisibles (comportement des
# marqueurs illisibles d'avant #422) ; le marqueur juste du même document reste lu.
variantes_422 <- paste("% citation :", c(paste0(jeu_el("contrat"), "[\"", l_422, "\"] suite"),
                                         paste0(jeu_el("contrat"), "[[\"", l_422, "\"]]"),
                                         paste0(jeu_el("contrat"), " [\"", l_422, "\"]"),
                                         paste0(jeu_el("Contrat"), "[\"", l_422, "\"]"),
                                         paste0(jeu_el(""), "[\"", l_422, "\"]"),
                                         paste0(jeu_el("contrat"), "$tete[\"", l_422, "\"]")))
lignes_variantes_422 <- fiche_temoin(phrase = c(unlist(lapply(variantes_422, function(v) c("", v))),
                                                bloc_citation(jeu_el("contrat"), l_422, v_contrat)))
for (env in LOCALES_422)
  verifier(sprintf("concordance #422 : texte après la forme, `[[`, blanc avant `[`, `$Contrat`, `$` vide, deux éléments sous %s -> marqueurs illisibles, échec", env),
           { d <- latex_temoin(lignes_variantes_422); on.exit(unlink(d, recursive = TRUE))
             r <- executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), env = env)
             v <- echoue_tous(r, c(sprintf("marqueur illisible : %s",
                                           paste(sprintf("temoin.tex ligne %d", match(variantes_422, lignes_variantes_422)), collapse = " ; ")),
                                   sprintf("Marqueurs de citation : %d ;", length(variantes_422) + 1L)))
             # le marqueur juste n'est pas en écart (seule la lisibilité échoue)
             if (isTRUE(v) && any(grepl(sprintf("[ECHEC] citation %s", jeu_el("contrat")), r$sortie, fixed = TRUE, useBytes = TRUE)))
               "le marqueur juste est en écart" else v })
unlink(attente_vide)

# --- concordance : lecture des .tex aux octets non UTF-8 valides (section 0 ; #612) ---
#
# Un octet invalide dans un .tex (latin-1, séquence tronquée) arrêtait le script dans
# nchar() sous une locale UTF-8 (statut 1, « Execution halted », contrôles suivants
# non exécutés) et, sous la locale C, ne laissait qu'un écart de citation sans
# diagnostic d'encodage. lignes_latex() relève maintenant chaque ligne invalide
# (fichier, ligne, premier octet invalide, sa position en octets), la remplace par
# son texte où l'octet est écrit « <xx> » (la ligne garde sa place), et la section 0
# porte l'écart nommé « fichiers .tex en UTF-8 valide » ; les contrôles suivants
# tournent sur le texte assaini. Les octets invalides sont posés dans le fichier par
# latex_temoin_octet() (marqueur ASCII `@@OCTET@@` remplacé au niveau des octets,
# jamais par paste0() d'une chaîne marquée : voir son commentaire) ; les lignes
# sont écrites à la main (sous une locale UTF-8, strwrap() de latex_citation()
# réécrit l'octet invalide en « <e9> », texte valide). Chaque témoin est lancé sous
# la locale C et sous une locale UTF-8, avec le même verdict.
attente_vide <- attente_temoin(character(0))
LOCALE_UTF8_612 <- locale_utf8_disponible()
verifier("concordance #612 : une locale UTF-8 est disponible pour les témoins (CI : C.UTF-8)", nzchar(LOCALE_UTF8_612))
LOCALES_612 <- c("LC_ALL=C", paste0("LC_ALL=", LOCALE_UTF8_612))
# Écart de lecture attendu : statut non nul, ligne détail de l'écart nommé, aucune
# erreur R, ligne « Bilan » présente (le script est allé au bout).
ECART_LECTURE <- "ligne(s) non UTF-8 (octet invalide remplacé par <xx> pour la suite de la lecture) : "
octet_612 <- function(ligne, marqueur = "@@OCTET@@") regexpr(marqueur, ligne, fixed = TRUE, useBytes = TRUE)[[1L]]
ecart_lecture <- function(r, cas) {
  # cas : liste de c(ligne du fichier, position de l'octet, valeur de l'octet) ; la
  # ligne détail joint les cas par « ; ».
  detail <- paste0(ECART_LECTURE, paste(vapply(cas, function(k)
    sprintf("temoin.tex ligne %d, premier octet invalide 0x%02X à l'octet %d", k[1L], k[3L], k[2L]), ""), collapse = " ; "))
  i <- which(grepl("fichiers .tex en UTF-8 valide", r$sortie, fixed = TRUE, useBytes = TRUE))
  ecarts <- c(if (r$statut == 0L) "code de sortie 0",
              if (length(i) != 1L) sprintf("%d ligne(s) « fichiers .tex en UTF-8 valide »", length(i))
              else if (i == length(r$sortie) || !grepl(detail, r$sortie[i + 1L], fixed = TRUE, useBytes = TRUE))
                paste("détail attendu :", detail),
              if (any(grepl("Error|Execution halted", r$sortie, useBytes = TRUE))) "erreur R dans la sortie",
              if (!any(grepl("^Bilan", r$sortie, useBytes = TRUE))) "pas de ligne « Bilan »")
  if (length(ecarts)) paste(c(ecarts, "| sortie :", r$sortie), collapse = " ") else TRUE
}
lancer_612 <- function(lignes, octet, env) {
  d <- latex_temoin_octet(lignes, octet); on.exit(unlink(d, recursive = TRUE))
  executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), env = env)
}
# (a) 0xE9 isolé dans une ligne de texte (latin-1 de « café »), après des caractères
# UTF-8 valides : l'octet est le 8e de la ligne (é en deux octets).
l_a <- "Un caf\u00e9 pas fait~: caf@@OCTET@@ au lait."
lignes_a <- fiche_temoin(phrase = c("", l_a, ""))
for (env in LOCALES_612)
  verifier(sprintf("concordance #612 : 0xE9 isolé dans une ligne de texte sous %s -> écart de lecture nommé (ligne, octet), sans erreur R, Bilan présent", env),
           ecart_lecture(lancer_612(lignes_a, as.raw(0xe9), env),
                         list(c(which(lignes_a == l_a), octet_612(l_a), 0xe9L))))
# (b) 0xC3 tronqué en fin de ligne (début d'un « é » dont la suite manque).
l_b <- "Fin de ligne tronqu\u00e9e~: @@OCTET@@"
lignes_b <- fiche_temoin(phrase = c("", l_b, "Ligne suivante intacte."))
for (env in LOCALES_612)
  verifier(sprintf("concordance #612 : 0xC3 tronqué en fin de ligne sous %s -> écart de lecture nommé, sans erreur R, Bilan présent", env),
           ecart_lecture(lancer_612(lignes_b, as.raw(0xc3), env),
                         list(c(which(lignes_b == l_b), octet_612(l_b), 0xc3L))))
# (c) octet dans une citation marquée : écart de lecture, puis écart de citation sur
# le texte assaini (« <e9> » n'est pas dans la valeur : 20 points de code inclus sur
# 44, 4 pour « <e9> »), sans erreur R. Même fragment que le témoin de #609.
f_non_utf8 <- paste0(substr(frag_602, 1L, 20L), "@@OCTET@@", substr(frag_602, 21L, 40L))
l_c <- paste0("«~", f_non_utf8, "~»")
lignes_c <- fiche_temoin(phrase = bloc_fragment("positionnement_brass", l_c))
for (env in LOCALES_612)
  verifier(sprintf("concordance #612 : 0xE9 dans une citation marquée sous %s -> écart de lecture plus écart de citation, sans erreur R", env),
           { r <- lancer_612(lignes_c, as.raw(0xe9), env)
             e1 <- ecart_lecture(r, list(c(which(lignes_c == l_c), octet_612(l_c), 0xe9L)))
             e2 <- echoue_paires(r, list(c(sprintf("citation MENTIONS_RAPPORT[\"positionnement_brass\"] (fragment) (temoin.tex ligne %d) incluse dans la valeur de la constante",
                                                  which(lignes_c == marqueur_fragment("MENTIONS_RAPPORT", "positionnement_brass"))),
                                          "le plus long préfixe inclus compte 20 point(s) de code sur 44, première position hors de la valeur 21")))
             if (isTRUE(e1) && isTRUE(e2)) TRUE else paste(if (!isTRUE(e1)) e1, if (!isTRUE(e2)) e2) })
# Octet 0xC3 seul dans la citation (début de « é », dont les octets figurent dans la
# valeur de la constante : un jugement par octets le dirait conforme) : l'écart de
# lecture le nomme, et la citation lue « <c3> » n'est pas incluse dans la valeur.
l_c3 <- "«~@@OCTET@@~»"
lignes_c3 <- fiche_temoin(phrase = bloc_fragment("positionnement_brass", l_c3))
for (env in LOCALES_612)
  verifier(sprintf("concordance #612 : citation réduite à l'octet 0xC3 (présent dans la constante) sous %s -> écart de lecture, citation non incluse, pas de faux succès", env),
           { r <- lancer_612(lignes_c3, as.raw(0xc3), env)
             e1 <- ecart_lecture(r, list(c(which(lignes_c3 == l_c3), octet_612(l_c3), 0xc3L)))
             e2 <- echoue_paires(r, list(c(sprintf("citation MENTIONS_RAPPORT[\"positionnement_brass\"] (fragment) (temoin.tex ligne %d) incluse dans la valeur de la constante",
                                                  which(lignes_c3 == marqueur_fragment("MENTIONS_RAPPORT", "positionnement_brass"))),
                                          "le plus long préfixe inclus compte 0 point(s) de code sur 4, première position hors de la valeur 1")))
             if (isTRUE(e1) && isTRUE(e2)) TRUE else paste(if (!isTRUE(e1)) e1, if (!isTRUE(e2)) e2) })
# Séquences au-delà de U+10FFFF (0xF5 0x80 0x80 0x80 ; 0xF4 0x90 0x80 0x80) dans une
# citation marquée : iconv() de la glibc, d'UTF-8 vers UTF-8, les laisse passer sans
# remplacement, le texte « assaini » restait invalide et ecart_fragment() s'arrêtait
# (missing value where TRUE/FALSE needed) sous la locale C. L'assainissement par
# octets les remplace octet par octet : « <f5><80><80><80> », 16 points de code.
for (seq_octets in list(f5 = c(0xf5, 0x80, 0x80, 0x80), f4 = c(0xf4, 0x90, 0x80, 0x80))) {
  for (env in LOCALES_612)
    verifier(sprintf("concordance #612 : séquence %s dans une citation marquée sous %s -> écart de lecture (premier octet) plus écart de citation, sans erreur R",
                     paste(sprintf("%02X", seq_octets), collapse = " "), env),
             { r <- lancer_612(lignes_c, as.raw(seq_octets), env)
               e1 <- ecart_lecture(r, list(c(which(lignes_c == l_c), octet_612(l_c), as.integer(seq_octets[1L]))))
               e2 <- echoue_paires(r, list(c(sprintf("citation MENTIONS_RAPPORT[\"positionnement_brass\"] (fragment) (temoin.tex ligne %d) incluse dans la valeur de la constante",
                                                    which(lignes_c == marqueur_fragment("MENTIONS_RAPPORT", "positionnement_brass"))),
                                            "le plus long préfixe inclus compte 20 point(s) de code sur 56, première position hors de la valeur 21")))
               if (isTRUE(e1) && isTRUE(e2)) TRUE else paste(if (!isTRUE(e1)) e1, if (!isTRUE(e2)) e2) })
}
# Deux lignes invalides dans le même fichier : un seul écart nommé, les deux cas
# joints par « ; », dans l'ordre du fichier.
l_e1 <- "Premier~: @@OCTET@@ ici."
l_e2 <- "Second~: encore un octet @@OCTET2@@"
lignes_e <- fiche_temoin(phrase = c("", l_e1, "", l_e2))
for (env in LOCALES_612)
  verifier(sprintf("concordance #612 : deux lignes invalides sous %s -> un écart nommé qui joint les deux cas par « ; »", env),
           { d <- latex_temoin_octet(lignes_e, as.raw(0xe9)); on.exit(unlink(d, recursive = TRUE))
             latex_remplacer_octet(d, as.raw(0xc3), "@@OCTET2@@")
             ecart_lecture(executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), env = env),
                           list(c(which(lignes_e == l_e1), octet_612(l_e1), 0xe9L),
                                c(which(lignes_e == l_e2), octet_612(l_e2, "@@OCTET2@@"), 0xc3L))) })
# (d) fichier valide, accents compris : aucun écart nommé, code 0 (le témoin exact des
# citations ci-dessus passe déjà ; celui-ci porte des caractères UTF-8 de un, deux et
# trois octets dans le texte et dans une ligne de commentaire).
lignes_d <- fiche_temoin(phrase = c("", "Caf\u00e9, na\u00efve, \u20ac et \u00ab guillemets \u00bb valides.",
                                    "% commentaire accentu\u00e9 \u2014 valide"))
for (env in LOCALES_612)
  verifier(sprintf("concordance #612 : fichier UTF-8 valide (accents, euro, tiret long) sous %s -> code 0, aucun écart de lecture", env),
           { d <- latex_temoin(lignes_d); on.exit(unlink(d, recursive = TRUE))
             r <- executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), env = env)
             if (r$statut == 0L && !any(grepl("fichiers .tex en UTF-8 valide|non UTF-8", r$sortie, useBytes = TRUE))) TRUE
             else paste(r$statut, paste(r$sortie, collapse = " | ")) })
# premier_octet_invalide() : position (octets) et valeur du premier octet invalide, NA
# si la chaîne est valide ; chaque cas comparé à validUTF8() (accord) et à la valeur
# attendue écrite à la main. La fonction est lue dans le script par son nom (le
# script s'exécute en entier : il ne se charge pas par source()).
fonctions_script <- local({
  sys.source(file.path(RACINE, "tests", "controles", "lecture_utf8.R"), envir = environment())
  ex <- as.list(analyser_fichier(CONCORDANCE, FALSE))
  env <- new.env(parent = baseenv())
  for (nom in c("premier_octet_invalide", "assainir_utf8")) {
    e <- Filter(function(x) is.call(x) && identical(x[[1L]], as.name("<-")) && identical(x[[2L]], as.name(nom)), ex)
    stopifnot(length(e) == 1L)
    assign(nom, eval(e[[1L]][[3L]], env), envir = env)
  }
  env
})
premier_octet_invalide <- fonctions_script$premier_octet_invalide
assainir_utf8 <- fonctions_script$assainir_utf8
cas_octets <- list(
  list("ASCII seul", c(0x61, 0x62), NA_integer_),
  list("é (2 octets), € (3 octets), emoji (4 octets) valides", c(0xc3, 0xa9, 0xe2, 0x82, 0xac, 0xf0, 0x9f, 0x98, 0x80), NA_integer_),
  list("0xE9 isolé au milieu", c(0x61, 0xe9, 0x62), c(2L, 0xe9L)),
  list("0xC3 en fin de ligne", c(0x61, 0xc3), c(2L, 0xc3L)),
  list("0xC3 suivi d'un octet non continuation", c(0xc3, 0x28), c(1L, 0xc3L)),
  list("0xC0 0xAF (forme trop longue)", c(0xc0, 0xaf), c(1L, 0xc0L)),
  list("continuation 0x80 isolée", c(0x62, 0x80), c(2L, 0x80L)),
  list("séquence de 3 octets tronquée (0xE2 0x82)", c(0xe2, 0x82), c(1L, 0xe2L)),
  list("séquence de 4 octets tronquée (0xF0 0x9F 0x98)", c(0xf0, 0x9f, 0x98), c(1L, 0xf0L)),
  list("0xE0 0x80 0x80 (forme trop longue)", c(0xe0, 0x80, 0x80), c(1L, 0xe0L)),
  list("substitut 0xED 0xA0 0x80", c(0xed, 0xa0, 0x80), c(1L, 0xedL)),
  list("0xF5 (au-delà de U+10FFFF)", c(0xf5, 0x80, 0x80, 0x80), c(1L, 0xf5L)),
  list("0xFF", c(0x41, 0xff), c(2L, 0xffL)),
  list("é valide puis 0xE9 : position en octets, pas en caractères", c(0xc3, 0xa9, 0x41, 0xe9), c(4L, 0xe9L)),
  list("€ valide puis 0xC3 en fin", c(0xe2, 0x82, 0xac, 0xc3), c(4L, 0xc3L)))
verifier("concordance #612 : premier_octet_invalide() rend la position (octets) et la valeur du premier octet invalide, NA si valide, en accord avec validUTF8()",
         { e <- unlist(lapply(cas_octets, function(k) {
             x <- rawToChar(as.raw(k[[2L]]))
             r <- premier_octet_invalide(x)
             c(if (!identical(r, k[[3L]])) sprintf("%s : %s au lieu de %s", k[[1L]], paste(r, collapse = ","), paste(k[[3L]], collapse = ",")),
               if (is.na(r[1L]) != validUTF8(x)) sprintf("%s : en désaccord avec validUTF8()", k[[1L]]))
           }))
           if (length(e)) paste(e, collapse = " ; ") else TRUE })
# assainir_utf8() : texte valide quel que soit l'octet invalide, octets invalides
# écrits « <xx> » (hexadécimal minuscule), parties valides inchangées, chaîne valide
# rendue telle quelle. Sa valeur est celle que lit tout le reste du script : elle
# doit être valide pour chaque cas du catalogue, pour les séquences au-delà de
# U+10FFFF que iconv() de la glibc laisse passer (0xF4 0x90.., 0xF5 à 0xF7, 0xF8 et
# 0xFC), et pour tous les mots de 1 et 2 octets et les 1024 mots de 4 octets de tête
# 0xF0 à 0xFF suivie de trois octets pris parmi 0x80, 0x8F, 0x90 et 0xBF.
hex_octets <- function(b) paste0(sprintf("<%02x>", b), collapse = "")
au_dela <- list(c(0xf4, 0x90, 0x80, 0x80), c(0xf5, 0x80, 0x80, 0x80), c(0xf7, 0xbf, 0xbf, 0xbf),
                c(0xf8, 0x88, 0x80, 0x80, 0x80), c(0xfc, 0x84, 0x80, 0x80, 0x80, 0x80))
verifier("concordance #612 : assainir_utf8() rend un texte valide, octets invalides en <xx> minuscule, parties valides intactes, y compris au-delà de U+10FFFF",
         { sain <- function(b) { x <- rawToChar(as.raw(b)); r <- assainir_utf8(x); list(x = x, r = r) }
           e <- c(
             unlist(lapply(c(lapply(cas_octets, `[[`, 2L), au_dela), function(b)
               if (!validUTF8(sain(b)$r)) sprintf("%s : résultat invalide", paste(sprintf("%02X", b), collapse = " ")))),
             if (!identical(charToRaw(sain(c(0x61, 0xe9, 0x62))$r), charToRaw("a<e9>b"))) "0xE9 isolé : « a<e9>b » attendu",
             if (!identical(charToRaw(sain(c(0xc3, 0xa9, 0xff))$r), c(as.raw(c(0xc3, 0xa9)), charToRaw("<ff>")))) "é valide puis 0xFF : é conservé, « <ff> » attendu",
             unlist(lapply(au_dela, function(b)
               if (!identical(charToRaw(sain(b)$r), charToRaw(hex_octets(b)))) sprintf("%s : chaque octet attendu en <xx>", paste(sprintf("%02X", b), collapse = " ")))),
             if (!identical(sain(c(0x41, 0xc3, 0xa9, 0xe2, 0x82, 0xac))$r, sain(c(0x41, 0xc3, 0xa9, 0xe2, 0x82, 0xac))$x)) "chaîne valide modifiée")
           cont <- c(0x80, 0x8f, 0x90, 0xbf)
           tetes <- as.matrix(expand.grid(0xf0:0xff, cont, cont, cont))
           mots <- c(as.list(1:255),
                     unlist(lapply(1:255, function(a) lapply(1:255, function(b) c(a, b))), recursive = FALSE),
                     lapply(seq_len(nrow(tetes)), function(i) unname(tetes[i, ])))
           invalides <- sum(!vapply(mots, function(b) validUTF8(assainir_utf8(rawToChar(as.raw(b)))), logical(1L)))
           if (invalides) e <- c(e, sprintf("%d mot(s) énuméré(s) dont l'assainissement reste invalide", invalides))
           if (length(e)) paste(e, collapse = " ; ") else TRUE })
unlink(attente_vide)

# --- concordance : aucun numéro de ligne vers un fichier du dépôt (contrôle 8 ; #187) ---
#
# Décision D4 (b) du 19/11/2026 : le renvoi se fait par le symbole. Témoins sur le
# document minimal du bloc #70 (état juste) auquel on ajoute des phrases, sur une
# copie temporaire. État juste : renvoi à une source externe (chemin hors du dépôt
# ou \url dans la même phrase, y compris après une phrase qui cite un chemin du
# dépôt), « ligne~N » d'un bilan sans chemin, chemins du dépôt cités sans numéro,
# renvoi en commentaire LaTeX. Écarts : chaque forme lue (« l. », « ll. », `:N`,
# « ligne N de <chemin> »), chaque variante de blanc (`~`, espace, `\ `, `\,`),
# un chemin du dépôt cité par son seul nom, par app/ (dossier pas encore au
# dépôt), un renvoi sur la ligne suivant le chemin, un renvoi sans source nommée
# avant lui dans la phrase, et un renvoi à ligne accentuée (troncature par points
# de code). Reprise de l'audit léger : phrase ouverte par une commande LaTeX
# (frontière de phrase, deux sondes de l'audit), « Ligne~N de », « chemin~:~N »,
# « chemin, ligne~N » ; URL du dépôt (règle d'`actuary`) : ancre #L sur une branche
# et sur un SHA de 40 caractères, « l. N » rattaché à une URL du dépôt ; une URL du
# dépôt sans numéro passe.
attente_vide <- attente_temoin(character(0))
renvois_justes <- c(
  "",
  "Source externe~: \\code{src/main/platform.c} de R (\\url{https://svn.r-project.org/R/tags/R-4-3-3/src/main/platform.c},",
  "l.~3592--3610, relu le 24/10/2026).",
  "",
  "Voir \\code{R/validation.R}. Source~: \\code{src/main/platform.c}, l.~3592 à~3610.",
  "",
  "Les lignes~9 et~13 du bilan, la ligne~15 et les lignes 111 et~112 d'une table.",
  "",
  "Chemins cités sans numéro~: \\code{R/validation.R}, \\code{tests/harnais.R}, \\code{app/app.R}.",
  "",
  "URL du dépôt sans numéro~: \\url{https://github.com/Gerard-Garey/outil_tables/blob/main/R/validation.R}.",
  "% \\code{R/validation.R}, l.~118 (renvoi en commentaire LaTeX, non lu)")
renvois_refuses <- c(
  "",
  "Un~: \\code{R/validation.R}, l.~118.",
  "Deux~: (\\code{tests/reference/outils\\_reference.R},",
  "constantes l.~350 à~352, défauts l. 372 et~373).",
  "Trois~: \\code{harnais.R}, ll.\\,3 à~5.",
  "Quatre~: \\code{app/app.R}, l.\\ 7.",
  "Cinq~: \\code{R/validation.R:118}.",
  "Six~: \\code{R/validation.R}:~118.",
  "Sept~: ligne~118 de \\code{R/validation.R}.",
  "Huit~: lignes~118 à~120 du fichier \\code{R/validation.R}.",
  "Neuf~: voir l.~42.",
  "",
  "Voir \\code{R/validation.R}. \\code{set.seed()} est décrite par \\url{https://x.org/c.pdf}. \\code{sum()} l.~9.",
  "",
  "\\url{https://x.org/d.pdf}. \\code{N\\_MAX} vaut 3 (l.~118).",
  "",
  "Ligne~118 de \\code{R/validation.R}.",
  "Dix~: \\code{R/validation.R}~:~118.",
  "Onze~: \\code{R/validation.R}, ligne~118.",
  "Douze~: \\url{https://github.com/Gerard-Garey/outil_tables/blob/main/R/validation.R#L118-L120}.",
  "Treize~: \\href{https://GitHub.com/gerard-garey/Outil_Tables/blob/0123456789abcdef0123456789abcdef01234567/R/validation.R\\#L118}{ici}.",
  "Quatorze~: \\url{https://raw.githubusercontent.com/Gerard-Garey/outil_tables/main/R/validation.R}, l.~118.",
  "",
  "Éléphants énormes écrivent, \\code{R/validation.R}, l.~118 puis une très longue suite accentuée : éléphants énormes écrivent à l'éditeur.")
lignes_renvois_justes <- fiche_temoin(phrase = renvois_justes)
lignes_renvois_refuses <- fiche_temoin(phrase = renvois_refuses)
ligne_de <- function(x) match(x, lignes_renvois_refuses)
suite_accentuee <- "l.~118 puis une très longue suite accentuée : éléphants énormes écrivent à l'éditeur."
debut_accentue <- intToUtf8(utf8ToInt(suite_accentuee)[1:60])
motifs_refuses <- c(
  "aucun renvoi par numéro de ligne vers un fichier du dépôt",
  "19 renvoi(s) par numéro de ligne vers un fichier du dépôt ou sans source nommée",
  sprintf("temoin.tex ligne %d « l.~118. » vers R/validation.R", ligne_de("Un~: \\code{R/validation.R}, l.~118.")),
  sprintf("temoin.tex ligne %d « l.~350 à~352, défauts l. 372 et~373). » vers tests/reference/outils_reference.R",
          ligne_de("constantes l.~350 à~352, défauts l. 372 et~373).")),
  sprintf("temoin.tex ligne %d « l. 372 et~373). » vers tests/reference/outils_reference.R",
          ligne_de("constantes l.~350 à~352, défauts l. 372 et~373).")),
  sprintf("temoin.tex ligne %d « ll.\\,3 à~5. » vers harnais.R", ligne_de("Trois~: \\code{harnais.R}, ll.\\,3 à~5.")),
  sprintf("temoin.tex ligne %d « l.\\ 7. » vers app/app.R", ligne_de("Quatre~: \\code{app/app.R}, l.\\ 7.")),
  sprintf("temoin.tex ligne %d « R/validation.R:118}. » vers R/validation.R", ligne_de("Cinq~: \\code{R/validation.R:118}.")),
  sprintf("temoin.tex ligne %d « R/validation.R}:~118. » vers R/validation.R", ligne_de("Six~: \\code{R/validation.R}:~118.")),
  sprintf("temoin.tex ligne %d « R/validation.R}. » vers R/validation.R", ligne_de("Sept~: ligne~118 de \\code{R/validation.R}.")),
  sprintf("temoin.tex ligne %d « R/validation.R}. » vers R/validation.R", ligne_de("Huit~: lignes~118 à~120 du fichier \\code{R/validation.R}.")),
  sprintf("temoin.tex ligne %d « l.~42. » : aucune source nommée avant le renvoi dans la phrase", ligne_de("Neuf~: voir l.~42.")),
  sprintf("temoin.tex ligne %d « l.~9. » : aucune source nommée avant le renvoi dans la phrase",
          ligne_de("Voir \\code{R/validation.R}. \\code{set.seed()} est décrite par \\url{https://x.org/c.pdf}. \\code{sum()} l.~9.")),
  sprintf("temoin.tex ligne %d « l.~118). » : aucune source nommée avant le renvoi dans la phrase",
          ligne_de("\\url{https://x.org/d.pdf}. \\code{N\\_MAX} vaut 3 (l.~118).")),
  sprintf("temoin.tex ligne %d « R/validation.R}. » vers R/validation.R", ligne_de("Ligne~118 de \\code{R/validation.R}.")),
  sprintf("temoin.tex ligne %d « R/validation.R}~:~118. » vers R/validation.R", ligne_de("Dix~: \\code{R/validation.R}~:~118.")),
  sprintf("temoin.tex ligne %d « R/validation.R}, ligne~118. » vers R/validation.R", ligne_de("Onze~: \\code{R/validation.R}, ligne~118.")),
  sprintf("temoin.tex ligne %d « \\url{https://github.com/Gerard-Garey/outil_tables/blob/main/ » vers https://github.com/Gerard-Garey/outil_tables/blob/main/R/validation.R#L118-L120",
          ligne_de("Douze~: \\url{https://github.com/Gerard-Garey/outil_tables/blob/main/R/validation.R#L118-L120}.")),
  sprintf("temoin.tex ligne %d « \\href{https://GitHub.com/gerard-garey/Outil_Tables/blob/0123 » vers https://GitHub.com/gerard-garey/Outil_Tables/blob/0123456789abcdef0123456789abcdef01234567/R/validation.R#L118",
          ligne_de("Treize~: \\href{https://GitHub.com/gerard-garey/Outil_Tables/blob/0123456789abcdef0123456789abcdef01234567/R/validation.R\\#L118}{ici}.")),
  sprintf("temoin.tex ligne %d « l.~118. » vers https://raw.githubusercontent.com/Gerard-Garey/outil_tables/main/R/validation.R",
          ligne_de("Quatorze~: \\url{https://raw.githubusercontent.com/Gerard-Garey/outil_tables/main/R/validation.R}, l.~118.")),
  sprintf("« %s » vers R/validation.R", debut_accentue))
verifier("concordance renvois : témoin exact (source externe, lignes de bilan, chemins et URL du dépôt sans numéro, commentaire) -> code 0",
         { d <- latex_temoin(lignes_renvois_justes); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide))) })
verifier("concordance renvois : dix-neuf renvois (l., ll., :N, ~:~N, , ligne N, (L)ligne N de, blancs, nom seul, app/, sans source avant, phrase ouverte par une commande, URL du dépôt) -> échec, un message par renvoi",
         { d <- latex_temoin(lignes_renvois_refuses); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), motifs_refuses) })
verifier("concordance renvois : mêmes renvois sous LC_ALL=C -> même verdict, troncature par points de code",
         { d <- latex_temoin(lignes_renvois_refuses); on.exit(unlink(d, recursive = TRUE))
           echoue_tous(executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                                        env = "LC_ALL=C"), motifs_refuses) })
verifier("concordance renvois : témoin exact sous LC_ALL=C -> code 0",
         { d <- latex_temoin(lignes_renvois_justes); on.exit(unlink(d, recursive = TRUE))
           passe(executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)),
                                  env = "LC_ALL=C")) })
attente_renvoi <- attente_temoin("renvoi,lignes,#187,documentation en retard")
verifier("concordance renvois : renvois déclarés en attente (type renvoi) -> code 0",
         { d <- latex_temoin(lignes_renvois_refuses); on.exit(unlink(d, recursive = TRUE))
           passe(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_renvoi))) })
verifier("concordance renvois : document juste et ligne encore en attente -> succès inattendu, échec",
         { d <- latex_temoin(lignes_renvois_justes); on.exit(unlink(d, recursive = TRUE))
           echoue(concordance("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_renvoi)), "succès inattendu") })
verifier("concordance renvois : ligne d'attente de type renvoi à nom inconnu -> échec",
         { d <- latex_temoin(lignes_renvois_justes); on.exit(unlink(d, recursive = TRUE))
           echoue(concordance("--strict", "--latex", shQuote(d), "--attente",
                              shQuote(attente_temoin("renvoi,inconnu,#187,x"))), "hors de : lignes") })
unlink(c(attente_vide, attente_renvoi))

# --- concordance : citation lue par appariement des guillemets (contrôle 7 ; #613) ---
#
# La citation « » d'un marqueur n'est plus lue « du premier « au premier » », mais du
# premier « du paragraphe (jusqu'à la première ligne blanche) au premier retour à zéro
# de la profondeur (« +1, » -1) : une valeur à guillemets intérieurs appariés se cite
# entière, forme égalité, et un marqueur intérieur ne coupe plus la citation qui
# l'englobe. Un « non fermé avant la fin du paragraphe est un écart nommé (nombre,
# ligne et position de l'ouvrant, en points de code).
# Les fonctions du script sont lues par leur nom dans son texte, analysé comme le fait
# Rscript (parse() sans encodage, chaînes non marquées comme à l'exécution du script :
# analyser_fichier() les marquerait UTF-8, ce que la locale C ne compare pas aux octets
# lus). L'ancienne lecture, citation_apres_v0, est une copie figée de la fonction du
# script à la tête 00490f9 : les guillemets littéraux y sont les variables OUV et FER
# (octets UTF-8 non marqués), seul écart au texte d'origine. Témoin d'identité sur
# docs/latex/ : conçu pour rester juste quand les marqueurs intérieurs seront retirés
# (l'identité est exigée sauf pour la mention positionnement_ecart_note, quelle que soit
# la forme de son marqueur), il ne dépend d'aucun numéro de ligne.
attente_vide <- attente_temoin(character(0))
lecteur <- local({
  env <- new.env(parent = baseenv())
  noms <- c("MOTIF_MARQUEUR_APPROCHE", "MOTIF_MARQUEUR", "MOTIF_MARQUEUR_CONSTANTE", "MOTIF_MARQUEUR_AUCUNE",
            "octets_utf8", "retirer_commentaires", "premier_octet_invalide", "assainir_utf8", "lire_lignes_utf8", "lignes_latex",
            "lire_marqueurs", "normaliser_citation", "citation_apres")
  for (e in parse(CONCORDANCE, keep.source = FALSE))
    if (is.call(e) && identical(e[[1L]], as.name("<-")) && is.symbol(e[[2L]]) && as.character(e[[2L]]) %in% noms)
      assign(as.character(e[[2L]]), eval(e[[3L]], env), envir = env)
  stopifnot(all(noms %in% ls(env)))
  env$OUV <- rawToChar(as.raw(c(0xc2, 0xab)))
  env$FER <- rawToChar(as.raw(c(0xc2, 0xbb)))
  env
})
citation_apres_v0 <- function(f, j) {
  suite <- seq_len(nrow(f))[seq_len(nrow(f)) > j]
  arret <- suite[grepl("^[[:space:]]*$", f$brut[suite]) | grepl(MOTIF_MARQUEUR_APPROCHE, f$brut[suite], ignore.case = TRUE)]
  zone <- if (length(arret)) suite[suite < arret[1L]] else suite
  if (!length(zone)) return("aucune ligne entre le marqueur et la fin de son paragraphe")
  t <- f$texte[zone]
  collee <- t != f$brut[zone]
  zone_texte <- paste0(t, ifelse(collee, "", " "), collapse = "")
  ouvrante <- regexpr(OUV, zone_texte, fixed = TRUE)
  if (ouvrante < 0L) return("aucune citation \u00ab \u00bb entre le marqueur et la fin de son paragraphe")
  reste <- substring(zone_texte, ouvrante + attr(ouvrante, "match.length"))
  fermante <- regexpr(FER, reste, fixed = TRUE)
  if (fermante < 0L) return("citation \u00ab non ferm\u00e9e par \u00bb avant la fin du paragraphe")
  data.frame(texte = substr(reste, 1L, fermante - 1L),
             ligne = f$ligne[zone][which(grepl(OUV, t, fixed = TRUE))[1L]], stringsAsFactors = FALSE)
}
environment(citation_apres_v0) <- lecteur
lecteur$citation_apres_v0 <- citation_apres_v0
# Marqueurs de constante d'un dossier et lecture de chacun par `fonction` (une
# data.frame d'une ligne, ou la chaîne de l'écart).
doc_613 <- function(lignes) {
  m <- lecteur$lire_marqueurs(lignes)
  list(lignes = lignes, marqueurs = m[m$forme == "constante", , drop = FALSE])
}
lectures_613 <- function(fonction, doc)
  lapply(seq_len(nrow(doc$marqueurs)), function(i) {
    m <- doc$marqueurs[i, , drop = FALSE]
    fonction(doc$lignes[doc$lignes$fichier == m$fichier, , drop = FALSE], m$ligne)
  })
reel_613 <- doc_613(lecteur$lignes_latex(file.path(RACINE, "docs", "latex")))
ancien_613 <- lectures_613(lecteur$citation_apres_v0, reel_613)
nouveau_613 <- lectures_613(lecteur$citation_apres, reel_613)
note_613 <- "positionnement_ecart_note"
valeur_note <- lecteur$octets_utf8(CITABLES$MENTIONS_RAPPORT[[note_613]])
diverge_613 <- !mapply(identical, ancien_613, nouveau_613)
# Valeur de la constante visée par le marqueur `m` (une ligne de marqueurs), résolue comme
# le script (constante, ou jeu par état de départ et son élément), en octets non marqués.
valeur_613 <- function(m) {
  v <- if (m$constante %in% "MENTIONS_RAPPORT_PAR_ETAT_DE")
    NS_TABLEXP[["selon_etat_de"]](NS_TABLEXP[[m$constante]], m$element) else NS_TABLEXP[[m$constante]]
  lecteur$octets_utf8(v)[[m$libelle]]
}
# Écarts du témoin d'identité sur `doc` (liste vide : juste). Identité stricte de la
# lecture ancienne et nouvelle, sauf pour un marqueur dont la lecture change : la
# nouvelle doit être une citation (non une chaîne d'écart) dont le texte normalisé est
# égal à la valeur propre du marqueur (forme égalité) ou incluse dans elle (forme
# fragment) ; une citation légitime à guillemets intérieurs appariés, posée plus tard,
# n'échoue donc pas. En outre, la mention positionnement_ecart_note doit figurer parmi
# les lectures changées, entière (égale à sa valeur).
ecarts_identite_613 <- function(doc) {
  anc <- lectures_613(lecteur$citation_apres_v0, doc)
  nou <- lectures_613(lecteur$citation_apres, doc)
  mq <- doc$marqueurs
  diverge <- !mapply(identical, anc, nou)
  juste <- vapply(seq_len(nrow(mq)), function(i) {
    n <- nou[[i]]
    if (!is.data.frame(n)) return(FALSE)
    d <- lecteur$normaliser_citation(n$texte); v <- valeur_613(mq[i, , drop = FALSE])
    if (mq$fragment[i]) nzchar(d) && grepl(d, v, fixed = TRUE, useBytes = TRUE) else identical(d, v)
  }, logical(1L))
  note <- which(diverge & mq$constante == "MENTIONS_RAPPORT" & mq$libelle == note_613)
  note_entiere <- vapply(note, function(i)
    is.data.frame(nou[[i]]) && identical(lecteur$normaliser_citation(nou[[i]]$texte), valeur_note), logical(1L))
  c(if (nrow(mq) < 30L) sprintf("%d marqueurs de constante lus (30 au moins attendus)", nrow(mq)),
    if (!length(note)) sprintf("la lecture de %s ne change pas (elle devait être lue entière)", note_613)
    else if (!all(note_entiere)) sprintf("la mention %s n'est pas lue entière (égale à la valeur) par la nouvelle lecture", note_613),
    if (any(diverge & !juste))
      sprintf("lecture changée sans citation juste de sa propre valeur : %s",
              paste(sprintf("ligne %d %s", mq$ligne[diverge & !juste], mq$libelle[diverge & !juste]), collapse = " ; ")),
    if (sum(!diverge) < 30L) sprintf("%d marqueurs seulement lus à l'identique (30 au moins attendus)", sum(!diverge)))
}
verifier("concordance #613 : lecture des marqueurs de docs/latex/ identique à l'ancienne ; si elle change, citation juste de sa propre valeur, dont positionnement_ecart_note, lue entière",
         { e <- ecarts_identite_613(reel_613); if (length(e)) paste(e, collapse = " ; ") else TRUE })
verifier("concordance #613 : tout marqueur de forme égalité de docs/latex/ est lu égal à sa valeur résolue (constante ou jeu par état de départ)",
         { mq <- reel_613$marqueurs
           ko <- vapply(which(!mq$fragment), function(i)
             !(is.data.frame(nouveau_613[[i]]) &&
                 identical(lecteur$normaliser_citation(nouveau_613[[i]]$texte), valeur_613(mq[i, , drop = FALSE]))), logical(1L))
           if (any(ko)) paste("marqueurs lus différents de leur valeur :", paste(mq$libelle[!mq$fragment][ko], collapse = ", ")) else TRUE })
# Mutation E^c -> E^i sur la ligne de la citation entre deux marqueurs de la mention
# (« que l'outil lit comme l'exposition centrale E^c ; l'outil ») : cherchée par son
# contenu, unique. L'ancienne lecture ne la voit pas (identique avant et après), la
# nouvelle la voit (la lecture de la mention change, et d'elle seule).
ligne_mutee <- grep("E\\^{}c~; l'outil", reel_613$lignes$brut, fixed = TRUE, useBytes = TRUE)
verifier("concordance #613 : la ligne « E\\^{}c~; l'outil » est unique dans docs/latex/ (témoin de mutation)", length(ligne_mutee) == 1L)
muter <- function(x) sub("E\\^{}c~; l'outil", "E\\^{}i~; l'outil", x, fixed = TRUE, useBytes = TRUE)
mute_613 <- reel_613
mute_613$lignes$brut[ligne_mutee] <- muter(mute_613$lignes$brut[ligne_mutee])
mute_613$lignes$texte[ligne_mutee] <- muter(mute_613$lignes$texte[ligne_mutee])
verifier("concordance #613 : la mutation E^c -> E^i d'une ligne hors marqueur est invisible à l'ancienne lecture, vue par la nouvelle (la mention seule change)",
         { ancien_mute <- lectures_613(lecteur$citation_apres_v0, mute_613)
           nouveau_mute <- lectures_613(lecteur$citation_apres, mute_613)
           change <- !mapply(identical, nouveau_613, nouveau_mute)
           ecarts <- c(if (!identical(ancien_613, ancien_mute)) "l'ancienne lecture voit la mutation (la ligne n'est plus hors marqueur)",
                       if (!any(change)) "la nouvelle lecture ne voit pas la mutation",
                       if (any(change & reel_613$marqueurs$libelle != note_613)) "la mutation change la lecture d'un autre marqueur")
           if (length(ecarts)) paste(ecarts, collapse = " ; ") else TRUE })
# Bout en bout, sous la locale C et sous une locale UTF-8 : la même mutation, dans une
# copie de docs/latex/doc_outil_tables.tex (le seul .tex du dossier), fait échouer le
# contrôle de la mention, et d'elle seule.
copie_mutee <- function() {
  d <- tempfile("latex_mute_"); dir.create(d)
  lignes <- readLines(file.path(RACINE, "docs", "latex", "doc_outil_tables.tex"), warn = FALSE)
  i <- grep("E\\^{}c~; l'outil", lignes, fixed = TRUE, useBytes = TRUE)
  stopifnot(length(i) == 1L)
  lignes[i] <- muter(lignes[i])
  writeLines(lignes, file.path(d, "doc_outil_tables.tex"), useBytes = TRUE)
  d
}
for (env in LOCALES_612)
  verifier(sprintf("concordance #613 : copie de docs/latex/ mutée (E^c -> E^i hors marqueur) sous %s -> échec de la seule citation de %s", env, note_613),
           { d <- copie_mutee(); on.exit(unlink(d, recursive = TRUE))
             r <- executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d)), env = env)
             echecs <- r$sortie[grepl("^  \\[ECHEC\\] ", r$sortie, useBytes = TRUE)]
             if (r$statut != 0L && length(echecs) == 1L &&
                 grepl(sprintf("citation MENTIONS_RAPPORT[\"%s\"]", note_613), echecs, fixed = TRUE, useBytes = TRUE) &&
                 grepl("(doc_outil_tables.tex ligne ", echecs, fixed = TRUE, useBytes = TRUE)) TRUE
             else paste("code de sortie", r$statut, "; échecs :", paste(echecs, collapse = " | ")) })
# --- Témoins synthétiques (document minimal du bloc #70, copie temporaire) ---
# (a) toute valeur citable à guillemets intérieurs appariés (« et » en nombre égal,
# profondeur jamais négative), citée entière sous la forme égalité ; (c) la même
# valeur coupée par un marqueur intérieur (forme fragment), qui ne coupe plus la
# citation englobante ; un » isolé après la fermeture est sans effet.
echapper_613 <- function(v) {
  for (e in list(c("%", "\\%"), c("_", "\\_"), c("~", "\\textasciitilde{}"), c("^", "\\^{}")))
    v <- gsub(e[1L], e[2L], v, fixed = TRUE)
  v
}
apparie_613 <- function(v) {
  p <- cumsum(c(1L, -1L)[match(utf8ToInt(v)[utf8ToInt(v) %in% c(0xABL, 0xBBL)], c(0xABL, 0xBBL))])
  length(p) > 0L && all(p >= 0L) && p[length(p)] == 0L
}
citables_613 <- lapply(CITABLES, function(v) names(v)[vapply(v, function(x)
  !grepl("[\\\\{}#$&]|[[:space:]]{2}|^[[:space:]]|[[:space:]]$", x) && grepl("[\u00ab\u00bb]", x) && apparie_613(x), logical(1L)) &
  !grepl("[^a-z0-9_]", names(v))])
verifier("concordance #613 : le témoin cite des valeurs à guillemets intérieurs appariés, dont positionnement_ecart_note (4 paires)",
         length(citables_613$MENTIONS_RAPPORT) >= 5L && note_613 %in% citables_613$MENTIONS_RAPPORT &&
           !("etape_absente_1" %in% citables_613$MENTIONS_RAPPORT))
# Témoin d'identité : une citation légitime ajoutée à docs/latex/ (en mémoire : la lecture
# est celle du script, sans sous-processus) n'est pas un écart ; la même, altérée, en est un.
ajout_613 <- function(lignes_ajoutees) {
  lignes_ajoutees <- lecteur$octets_utf8(lignes_ajoutees)  # octets non marqués, comme readLines() du script
  l <- reel_613$lignes
  nouvelles <- data.frame(fichier = l$fichier[nrow(l)], ligne = max(l$ligne[l$fichier == l$fichier[nrow(l)]]) + seq_along(lignes_ajoutees),
                          brut = lignes_ajoutees, stringsAsFactors = FALSE)
  nouvelles$texte <- lecteur$retirer_commentaires(nouvelles$brut)
  doc_613(rbind(l, nouvelles))
}
verifier("concordance #613 : le témoin d'identité accepte une citation entière de brut_legende (guillemets intérieurs appariés) ajoutée à docs/latex/ ; altérée, il la refuse",
         { stopifnot("brut_legende" %in% citables_613$MENTIONS_RAPPORT)
           v <- CITABLES$MENTIONS_RAPPORT[["brut_legende"]]
           juste <- ecarts_identite_613(ajout_613(bloc_citation("MENTIONS_RAPPORT", "brut_legende")))
           alteree <- ecarts_identite_613(ajout_613(bloc_citation("MENTIONS_RAPPORT", "brut_legende", sub(" ", "  X ", v, fixed = TRUE))))
           e <- c(if (length(juste)) paste("citation juste refusée :", paste(juste, collapse = " ; ")),
                  if (!any(grepl("brut_legende", alteree, fixed = TRUE))) "citation altérée acceptée")
           if (length(e)) paste(e, collapse = " ; ") else TRUE })
# Valeur de positionnement_ecart_note coupée avant son deuxième « (premier « intérieur),
# et ce « intérieur précédé d'un marqueur (fragment) : le fragment est le « ... » intérieur.
cp_note <- utf8ToInt(CITABLES$MENTIONS_RAPPORT[[note_613]])
coupe_613 <- which(cp_note == 0xABL)[2L]
debut_note <- echapper_613(intToUtf8(cp_note[seq_len(coupe_613 - 1L)]))
suite_note <- echapper_613(intToUtf8(cp_note[coupe_613:length(cp_note)]))
l_debut <- strwrap(debut_note, 70); l_suite <- strwrap(suite_note, 70)
l_debut[1L] <- paste0("\u00ab~", l_debut[1L]); l_suite[length(l_suite)] <- paste0(l_suite[length(l_suite)], "~\u00bb")
lignes_apparies <- fiche_temoin(phrase = c(
  unlist(lapply(citables_613$MENTIONS_RAPPORT, function(l) bloc_citation("MENTIONS_RAPPORT", l)), use.names = FALSE),
  unlist(lapply(citables_613$CONVENTIONS_TEXTE, function(l) bloc_citation("CONVENTIONS_TEXTE", l)), use.names = FALSE),
  "", marqueur("MENTIONS_RAPPORT", note_613), l_debut, marqueur_fragment("MENTIONS_RAPPORT", note_613), l_suite,
  "puis un \u00bb isol\u00e9 apr\u00e8s la fermeture, sans effet.",
  "", marqueur("CONVENTIONS_TEXTE", "dates"), latex_citation(CITABLES$CONVENTIONS_TEXTE[["dates"]]),
  "puis un \u00bb isol\u00e9 apr\u00e8s la fermeture, sans effet."))
for (env in LOCALES_612)
  verifier(sprintf("concordance #613 : valeurs à guillemets intérieurs appariés citées entières, marqueur intérieur dans la citation, » isolé après la fermeture sous %s -> code 0", env),
           { d <- latex_temoin(lignes_apparies); on.exit(unlink(d, recursive = TRUE))
             passe(executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), env = env)) })
# (b) guillemets non appariés : un « non fermé (écart nommé : nombre de « ouverts non
# fermés, ligne et position de l'ouvrant en points de code, après des caractères non
# ASCII sur la ligne), deux « non fermés (le compte est celui de la profondeur finale),
# et un marqueur suivant avant tout « (aucune citation pour le premier marqueur ; le
# second lit la sienne).
l_un <- "\u00c9crit \u00e0 l'\u00e9diteur~: \u00ab~d\u00e9but de citation \u00ab~int\u00e9rieure~\u00bb jamais ferm\u00e9e."
l_deux <- "Voici \u00ab~un \u00ab~deux \u00ab~trois~\u00bb et rien d'autre."
lignes_non_apparies <- fiche_temoin(phrase = c(
  "", marqueur("CONVENTIONS_TEXTE", "dates"), l_un,
  "", marqueur("CONVENTIONS_TEXTE", "doubles"), "Sans guillemet sur cette ligne,", l_deux,
  "", marqueur("MENTIONS_RAPPORT", "titre_document"), "Texte sans guillemet avant le marqueur suivant.",
  marqueur("MENTIONS_RAPPORT", "titre_document"), latex_citation(CITABLES$MENTIONS_RAPPORT[["titre_document"]])))
pos_613 <- function(l) which(utf8ToInt(l) == 0xABL)[1L]
non_apparies <- function(libelle, constante, ligne_texte, n)
  c(sprintf("citation %s[\"%s\"] (temoin.tex ligne %d) égale à la valeur de la constante", constante, libelle,
            which(lignes_non_apparies == marqueur(constante, libelle))[1L]),
    sprintf("guillemet \u00ab non appari\u00e9 : %d \u00ab ouvert(s) non ferm\u00e9(s) avant la fin du paragraphe (ouvrant ligne %d, position %d)",
            n, which(lignes_non_apparies == ligne_texte), pos_613(ligne_texte)))
verifier("concordance #613 : « non fermés -> écart nommé (nombre, ligne, position de l'ouvrant en points de code), marqueur suivant avant tout « -> aucune citation, sous les deux locales",
         { ecarts <- unlist(lapply(LOCALES_612, function(env) {
             d <- latex_temoin(lignes_non_apparies); on.exit(unlink(d, recursive = TRUE))
             r <- executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente_vide)), env = env)
             v <- echoue_paires(r, list(non_apparies("dates", "CONVENTIONS_TEXTE", l_un, 1L),
                                        non_apparies("doubles", "CONVENTIONS_TEXTE", l_deux, 2L),
                                        c(sprintf("citation MENTIONS_RAPPORT[\"titre_document\"] (temoin.tex ligne %d) égale à la valeur de la constante",
                                                  which(lignes_non_apparies == marqueur("MENTIONS_RAPPORT", "titre_document"))[1L]),
                                          "aucune citation \u00ab \u00bb entre le marqueur et le marqueur suivant ou la fin de son paragraphe")))
             if (isTRUE(v)) NULL else sprintf("%s : %s", env, v) }))
           if (length(ecarts)) paste(ecarts, collapse = " ; ") else TRUE })
verifier("concordance #613 : la position de l'ouvrant est en points de code, non en octets (trois accents avant le « du témoin ; aucun avant celui de l'autre)",
         { pos_octets <- function(l) { b <- charToRaw(l); which(b[-length(b)] == as.raw(0xc2) & b[-1L] == as.raw(0xab))[1L] }
           pos_octets(l_un) == pos_613(l_un) + 3L && pos_octets(l_deux) == pos_613(l_deux) })
unlink(attente_vide)

# --- concordance : contrôle 8, ancres à colonne et de diff, « d’ » typographique, rattachement durci, CONTEXT.md (#327, option de #332) ---
#
# Reprise des constats mineurs de la revue de B29 (M2 et compléments 1, 2, 3) : (a) une
# ancre à colonne (#L12C3, #L12C3-L14C1) ou de diff de PR (#diff-<hachage>R12, L12-R14) vers
# le dépôt est un renvoi par numéro de ligne ; (b) « lignes 118 d’ » avec l'apostrophe
# typographique U+2019 (écrite \u2019) est lu comme « d' » ; (c) un « l. N » est refusé si
# une source du dépôt le précède dans la même phrase, même quand la plus proche est une
# source externe. Limites déclarées, constatées ici (en-tête du script, contrôle 8) :
# une abréviation suivie d'une majuscule, d'une lettre accentuée ou d'une commande
# (« cf.~\ref », « cf.~Annexe », « M.~Dupont ») est prise pour une fin de phrase, d'où un
# refus (sens sûr) ; une fin de phrase non vue avant un chiffre fait admettre un « l. N » sans
# source dans sa propre phrase (sens non sûr).
# Option de #332 : CONTEXT.md est lu par le contrôle 8 (lignes_markdown()), par défaut ; avec
# --latex et sans --context, aucun fichier markdown n'est lu ; --context <fichier> le donne ;
# un fichier absent est un écart, une option sans valeur un échec. Formes à accents graves :
# `R/x.R:118`, `R/x.R`:118, ``R/x.R``:118, R/x.R#L118 (lien relatif ou chemin nu, avec colonne), « ligne 118 de `R/x.R` », « `R/x.R`, l. 118 » ; une ancre de section (#lissage) n'est pas un renvoi. Le `%` n'est pas un
# commentaire en markdown. Un octet non UTF-8 est relevé comme pour les .tex (#612).
# Chaque témoin est lancé sous la locale C et sous une locale UTF-8 (LOCALES_612), avec le même
# verdict.
attente_vide <- attente_temoin(character(0))
HACHAGE_327 <- strrep("0123456789abcdef", 4L)
DEPOT_327 <- "https://github.com/Gerard-Garey/outil_tables"
PLATEFORME_327 <- "\\url{https://svn.r-project.org/R/tags/R-4-3-3/src/main/platform.c}"
url_ancre_327 <- function(ancre) sprintf("\\url{%s/blob/main/R/validation.R%s}", DEPOT_327, ancre)
url_diff_327 <- function(ancre) sprintf("\\url{%s/pull/615/files#diff-%s%s}", DEPOT_327, HACHAGE_327, ancre)
# Écrit un fichier CONTEXT.md de témoin (lignes, ou octets bruts) dans son propre dossier.
contexte_temoin <- function(contenu) {
  d <- tempfile("contexte_"); dir.create(d)
  f <- file.path(d, "CONTEXT.md")
  if (is.raw(contenu)) writeBin(contenu, f) else writeLines(contenu, f, useBytes = TRUE)
  f
}
lancer_327 <- function(lignes_tex, env, contexte = NULL, attente = attente_vide) {
  d <- latex_temoin(lignes_tex); on.exit(unlink(d, recursive = TRUE))
  executer_rscript(CONCORDANCE, c("--strict", "--latex", shQuote(d), "--attente", shQuote(attente),
                                  if (!is.null(contexte)) c("--context", shQuote(contexte))), env = env)
}
# Verdict d'un témoin sous chaque locale : TRUE, ou la liste des écarts par locale.
sous_locales_327 <- function(controle) {
  e <- unlist(lapply(LOCALES_612, function(env) {
    v <- controle(env)
    if (isTRUE(v)) NULL else sprintf("%s : %s", env, v) }))
  if (length(e)) paste(e, collapse = " ; ") else TRUE
}
renvoi_327 <- function(lignes, ligne, extrait, vers)
  sprintf("temoin.tex ligne %d « %s » %s", match(ligne, lignes), extrait, vers)

# (a), (b), (c) et limites de la frontière de phrase : documents LaTeX.
lignes_refus_327 <- c(
  paste0("Un~: ", url_ancre_327("#L12C3"), "."),
  paste0("Deux~: ", url_ancre_327("#L12C3-L14C1"), "."),
  paste0("Trois~: ", url_diff_327("R12"), "."),
  paste0("Quatre~: ", url_diff_327("L12-R14"), "."),
  "Cinq~: lignes~118 d\u2019\\code{R/rapport.R}.",
  "Six~: lignes~118 d'\\code{R/rapport.R}.",
  "Sept~: \\code{R/rapport.R} (fonction \\code{f}, voir aussi \\url{https://cran.r-project.org/x.pdf}), l.~118.",
  paste0("Huit~: ", PLATEFORME_327, ", cf.~\\ref{sec}, l.~118."),
  paste0("Neuf~: ", PLATEFORME_327, ", cf.~Annexe, l.~118."),
  paste0("Dix~: ", PLATEFORME_327, ", voir M.~Dupont, l.~118."))
lignes_refus_tex_327 <- fiche_temoin(phrase = c("", lignes_refus_327))
SANS_SOURCE_327 <- ": aucune source nommée avant le renvoi dans la phrase"
motifs_refus_327 <- local({
  L <- lignes_refus_tex_327
  extrait <- function(x) substr(x, 1L, 60L)
  c("aucun renvoi par numéro de ligne vers un fichier du dépôt",
    "10 renvoi(s) par numéro de ligne vers un fichier du dépôt ou sans source nommée",
    renvoi_327(L, lignes_refus_327[1L], extrait(url_ancre_327("#L12C3")), paste("vers", paste0(DEPOT_327, "/blob/main/R/validation.R#L12C3"))),
    renvoi_327(L, lignes_refus_327[2L], extrait(url_ancre_327("#L12C3-L14C1")), paste("vers", paste0(DEPOT_327, "/blob/main/R/validation.R#L12C3-L14C1"))),
    renvoi_327(L, lignes_refus_327[3L], extrait(url_diff_327("R12")), paste("vers", paste0(DEPOT_327, "/pull/615/files#diff-", HACHAGE_327, "R12"))),
    renvoi_327(L, lignes_refus_327[4L], extrait(url_diff_327("L12-R14")), paste("vers", paste0(DEPOT_327, "/pull/615/files#diff-", HACHAGE_327, "L12-R14"))),
    renvoi_327(L, lignes_refus_327[5L], "R/rapport.R}.", "vers R/rapport.R"),
    renvoi_327(L, lignes_refus_327[6L], "R/rapport.R}.", "vers R/rapport.R"),
    renvoi_327(L, lignes_refus_327[7L], "l.~118.", "vers R/rapport.R"),
    renvoi_327(L, lignes_refus_327[8L], "l.~118.", SANS_SOURCE_327),
    renvoi_327(L, lignes_refus_327[9L], "l.~118.", SANS_SOURCE_327),
    renvoi_327(L, lignes_refus_327[10L], "l.~118.", SANS_SOURCE_327))
})
lignes_justes_tex_327 <- fiche_temoin(phrase = c(
  "",
  "Ancre externe~: \\url{https://github.com/r-lib/x/blob/main/R/x.R#L12C3}.",
  paste0("Diff du dépôt sans numéro de ligne~: \\url{", DEPOT_327, "/pull/615/files#diff-", HACHAGE_327, "}."),
  "Les lignes~9 et~13 d\u2019un bilan, \\code{R/rapport.R}.",
  "",
  "Voir \\code{R/rapport.R}. Source~: \\code{src/main/platform.c}, l.~3592 à~3610.",
  "",
  "Limite (sens non sûr)~: voir \\url{https://x.org/a.pdf}. 5 appels, l.~9."))
# Contexte : formes à accents graves, `%` non commentaire, sources, bilan.
lignes_refus_ctx_327 <- c(
  "# T\u00e9moin de contexte", "",
  "Un : `R/lissage.R:651`.",
  "Deux : `R/lissage.R`:651.",
  "Trois : `R/lissage.R`, ligne 651.",
  "Quatre : voir la ligne 651 de `R/lissage.R`.",
  "Cinq : voir les lignes 651 \u00e0 653 d\u2019`R/lissage.R`.",
  "Six : `R/lissage.R`, l. 651.",
  "Sept : voir l. 3.",
  "Huit : 50 % puis `R/lissage.R:651`.",
  "Neuf : voir [`lissage`](R/lissage.R#L651).",
  "Dix : voir R/lissage.R#L651C3.",
  "Onze : voir ``R/lissage.R``:651.",
  "Douze (limite, faux refus du glossaire) : `R/lissage.R` : 12 t\u00e9moins.")
motifs_refus_ctx_327 <- local({
  L <- lignes_refus_ctx_327
  m <- function(i, extrait, vers = "vers R/lissage.R") sprintf("CONTEXT.md ligne %d « %s » %s", i, extrait, vers)
  c("12 renvoi(s) par numéro de ligne vers un fichier du dépôt ou sans source nommée",
    m(3L, "R/lissage.R:651`."), m(4L, "R/lissage.R`:651."), m(5L, "R/lissage.R`, ligne 651."),
    m(6L, "R/lissage.R`."), m(7L, "R/lissage.R`."), m(8L, "l. 651."),
    m(9L, "l. 3.", SANS_SOURCE_327), m(10L, "R/lissage.R:651`."),
    m(11L, "R/lissage.R#L651)."), m(12L, "R/lissage.R#L651C3."), m(13L, "R/lissage.R``:651."),
    m(14L, "R/lissage.R` : 12 t\u00e9moins."))
})
lignes_justes_ctx_327 <- c(
  "# Contexte juste", "",
  "Chemins cités sans numéro : `R/lissage.R`, `tests/harnais.R`, `CONTEXT.md`.",
  "Source externe : `src/main/platform.c` de R, l. 3592 \u00e0 3610.",
  "Les lignes 9 et 13 du bilan, 50 % de la ligne 15 d\u2019un fichier.",
  "Ancres de section, non de ligne : [x](R/lissage.R#lissage), R/lissage.R#Lissage et R/lissage.R#section-651.",
  paste0("Lien markdown sans ancre : [source](", DEPOT_327, "/blob/main/R/validation.R)."),
  paste0("Limite (lien markdown non lu) : [source](", DEPOT_327, "/blob/main/R/validation.R#L118)."))
verifier("concordance #327 : ancres à colonne et de diff vers le dépôt, « d’ » typographique, source du dépôt plus tôt dans la phrase, limites de la frontière de phrase -> échec, un message par renvoi, sous les deux locales",
         sous_locales_327(function(env) echoue_tous(lancer_327(lignes_refus_tex_327, env), motifs_refus_327)))
verifier("concordance #327 : ancre externe, diff du dépôt sans ligne, « d’un bilan », sources externes seules (et fin de phrase non vue avant un chiffre) -> code 0, sous les deux locales",
         sous_locales_327(function(env) passe(lancer_327(lignes_justes_tex_327, env))))
verifier("concordance #327 : CONTEXT.md, formes à accents graves (simple, double), ancre #L collée au chemin, « d’ » typographique, `%` non commentaire, « l. » sans source, faux refus du glossaire -> échec, un message par renvoi, sous les deux locales",
         { f <- contexte_temoin(lignes_refus_ctx_327); on.exit(unlink(dirname(f), recursive = TRUE))
           sous_locales_327(function(env)
             echoue_tous(lancer_327(lignes_justes_tex_327, env, contexte = f), motifs_refus_ctx_327)) })
verifier("concordance #327 : CONTEXT.md juste (sans numéro, source externe, bilan, lien markdown sans ancre ou non lu) -> code 0, sous les deux locales",
         { f <- contexte_temoin(lignes_justes_ctx_327); on.exit(unlink(dirname(f), recursive = TRUE))
           sous_locales_327(function(env) passe(lancer_327(lignes_justes_tex_327, env, contexte = f))) })
# Copie de CONTEXT.md du dépôt avec deux renvois injectés (mesure attendue de l'option de #332).
verifier("concordance #327 : copie de CONTEXT.md avec `R/lissage.R:651` injecté -> écart nommé (fichier, ligne), sous les deux locales",
         { reel <- readLines(file.path(RACINE, "CONTEXT.md"), warn = FALSE)
           inj <- c("", "Renvoi inject\u00e9 un~: `R/lissage.R:651`.", "", "Renvoi inject\u00e9 deux~: voir la ligne 651 de `R/lissage.R`.")
           f <- contexte_temoin(c(reel, inj)); on.exit(unlink(dirname(f), recursive = TRUE))
           sous_locales_327(function(env)
             echoue_tous(lancer_327(lignes_justes_tex_327, env, contexte = f),
                         c("2 renvoi(s) par numéro de ligne vers un fichier du dépôt ou sans source nommée",
                           sprintf("CONTEXT.md ligne %d « R/lissage.R:651`. » vers R/lissage.R", length(reel) + 2L),
                           sprintf("CONTEXT.md ligne %d « R/lissage.R`. » vers R/lissage.R", length(reel) + 4L)))) })
# Octet non UTF-8 : écart nommé de lecture, ligne assainie, contrôles suivants exécutés (le renvoi de la ligne 2 est relevé).
verifier("concordance #327 : CONTEXT.md avec un octet 0xE9 isolé -> écart « fichier de contexte en UTF-8 valide » (ligne, octet), renvoi suivant relevé, sans erreur R, sous les deux locales",
         { f <- contexte_temoin(c(charToRaw("Un caf"), as.raw(0xe9), charToRaw(" au lait.\n"), charToRaw("Renvoi~: `R/lissage.R:651`.\n")))
           on.exit(unlink(dirname(f), recursive = TRUE))
           sous_locales_327(function(env) {
             r <- lancer_327(lignes_justes_tex_327, env, contexte = f)
             ecarts <- c(if (r$statut == 0L) "code de sortie 0",
                         if (!any(grepl("fichier de contexte en UTF-8 valide", r$sortie, fixed = TRUE, useBytes = TRUE)))
                           "écart « fichier de contexte en UTF-8 valide » absent",
                         if (!any(grepl("CONTEXT.md ligne 1, premier octet invalide 0xE9 à l'octet 7", r$sortie, fixed = TRUE, useBytes = TRUE)))
                           "détail (ligne 1, 0xE9, octet 7) absent",
                         if (!any(grepl("CONTEXT.md ligne 2 « R/lissage.R:651`. » vers R/lissage.R", r$sortie, fixed = TRUE, useBytes = TRUE)))
                           "renvoi de la ligne 2 non relevé",
                         if (any(grepl("Error|Execution halted", r$sortie, useBytes = TRUE))) "erreur R dans la sortie",
                         if (!any(grepl("^Bilan", r$sortie, useBytes = TRUE))) "pas de ligne « Bilan »")
             if (length(ecarts)) paste(c(ecarts, "| sortie :", r$sortie), collapse = " ") else TRUE }) })
# Fichier absent, option sans valeur, et CONTEXT.md non lu avec --latex seul.
verifier("concordance #327 : --context vers un fichier absent -> écart « fichier de contexte existant », sans erreur R, sous les deux locales",
         sous_locales_327(function(env) {
           absent <- file.path(tempfile("contexte_absent_"), "CONTEXT.md")
           r <- lancer_327(lignes_justes_tex_327, env, contexte = absent)
           if (r$statut != 0L && any(grepl("fichier de contexte existant", r$sortie, fixed = TRUE, useBytes = TRUE)) &&
               any(grepl("fichier introuvable", r$sortie, fixed = TRUE, useBytes = TRUE)) &&
               !any(grepl("Error|Execution halted", r$sortie, useBytes = TRUE))) TRUE
           else paste(c("écart attendu non signalé | sortie :", r$sortie), collapse = " ") }))
verifier("concordance #327 : --context sans valeur -> échec (option sans valeur)",
         { d <- latex_temoin(lignes_justes_tex_327); on.exit(unlink(d, recursive = TRUE))
           echoue(concordance("--strict", "--latex", shQuote(d), "--context"), "option --context sans valeur") })
verifier("concordance #327 : --latex sans --context -> aucun fichier markdown lu (ligne « aucun »), sans mention de CONTEXT.md, sous les deux locales",
         sous_locales_327(function(env) {
           r <- lancer_327(lignes_justes_tex_327, env)
           if (r$statut == 0L && any(grepl("Fichier de contexte : aucun (--latex sans --context)", r$sortie, fixed = TRUE, useBytes = TRUE)) &&
               !any(grepl("CONTEXT.md", r$sortie, fixed = TRUE, useBytes = TRUE))) TRUE
           else paste(c("code", r$statut, "| sortie :", r$sortie), collapse = " ") }))
# Liste d'attente (type renvoi, nom lignes) : les renvois de CONTEXT.md s'y déclarent comme ceux des .tex.
attente_327 <- attente_temoin("renvoi,lignes,#327,contexte en retard")
verifier("concordance #327 : renvois de CONTEXT.md déclarés en attente (type renvoi) -> code 0",
         { f <- contexte_temoin(lignes_refus_ctx_327); on.exit(unlink(dirname(f), recursive = TRUE))
           passe(lancer_327(lignes_justes_tex_327, "LC_ALL=C", contexte = f, attente = attente_327)) })
verifier("concordance #327 : CONTEXT.md juste et ligne encore en attente -> succès inattendu, échec",
         { f <- contexte_temoin(lignes_justes_ctx_327); on.exit(unlink(dirname(f), recursive = TRUE))
           echoue(lancer_327(lignes_justes_tex_327, "LC_ALL=C", contexte = f, attente = attente_327), "succès inattendu") })

# --- concordance : revue finale de B69 (#327) : ancre `\#L` d'un .tex, plages à trait d'union ou tiret ---
#
# (C1) Dans un .tex, `#` s'écrit `\#` : « R/x.R\#L118 », « \code{R/x.R\#L118} » et
# « \code{R/x.R}\#L118 » sont des renvois (CONVENTIONS.md, section 3.6) ; une ancre de
# section (« \#Lissage », « \#L-installation ») n'en est pas un. (C2) « lignes N-M de
# <chemin> » et « lignes N–M de <chemin> » (U+2013) se lisent comme « N à M » et « N--M » ;
# « chemin, lignes N-M » et « chemin:N–M » l'étaient déjà (seul le numéro de tête compte).
lignes_refus_rev <- c(
  "Un~: \\code{R/rapport.R\\#L118}.",
  "Deux~: \\code{R/rapport.R}\\#L118.",
  "Trois~: R/rapport.R\\#L118.",
  "Quatre~: lignes~120-122 de \\code{R/lissage.R}.",
  "Cinq~: lignes 131\u2013133 de \\code{R/lissage.R}.",
  "Six~: \\code{R/rapport.R}, lignes~118-120.",
  "Sept~: \\code{R/rapport.R}:120\u2013122.")
lignes_refus_rev_tex <- fiche_temoin(phrase = c("", lignes_refus_rev))
motifs_refus_rev <- local({
  L <- lignes_refus_rev_tex
  c("aucun renvoi par numéro de ligne vers un fichier du dépôt",
    "7 renvoi(s) par numéro de ligne vers un fichier du dépôt ou sans source nommée",
    renvoi_327(L, lignes_refus_rev[1L], "R/rapport.R\\#L118}.", "vers R/rapport.R"),
    renvoi_327(L, lignes_refus_rev[2L], "R/rapport.R}\\#L118.", "vers R/rapport.R"),
    renvoi_327(L, lignes_refus_rev[3L], "R/rapport.R\\#L118.", "vers R/rapport.R"),
    renvoi_327(L, lignes_refus_rev[4L], "R/lissage.R}.", "vers R/lissage.R"),
    renvoi_327(L, lignes_refus_rev[5L], "R/lissage.R}.", "vers R/lissage.R"),
    renvoi_327(L, lignes_refus_rev[6L], "R/rapport.R}, lignes~118-120.", "vers R/rapport.R"),
    renvoi_327(L, lignes_refus_rev[7L], "R/rapport.R}:120\u2013122.", "vers R/rapport.R"))
})
lignes_justes_rev_tex <- fiche_temoin(phrase = c(
  "",
  "Ancres de section, non de ligne~: R/rapport.R\\#Lissage, \\code{R/rapport.R}\\#L-installation et \\code{R/rapport.R\\#Lexique}.",
  "Les lignes~9-13 d'un bilan, \\code{R/rapport.R}, et les lignes 15\u201317 du tableau."))
lignes_refus_rev_ctx <- c(
  "# T\u00e9moin de contexte", "",
  "Un : lignes 118-120 de `R/lissage.R`.",
  "Deux : lignes 131\u2013133 de `R/lissage.R`.",
  "Trois : `R/lissage.R`, lignes 118-120.",
  "Quatre : `R/lissage.R`:120\u2013122.")
motifs_refus_rev_ctx <- c(
  "4 renvoi(s) par numéro de ligne vers un fichier du dépôt ou sans source nommée",
  sprintf("CONTEXT.md ligne %d « R/lissage.R`. » vers R/lissage.R", 3:4),
  sprintf("CONTEXT.md ligne %d « R/lissage.R`, lignes 118-120. » vers R/lissage.R", 5L),
  sprintf("CONTEXT.md ligne %d « R/lissage.R`:120\u2013122. » vers R/lissage.R", 6L))
lignes_justes_rev_ctx <- c(
  "# Contexte juste", "",
  "Les lignes 9-13 du bilan et les lignes 15\u201317 d\u2019un tableau : `R/lissage.R`.")
verifier("concordance #327 (revue finale) : ancre `\\#L` d'un .tex (nue, dans \\code{}, après \\code{}), plages « lignes N-M de », « N–M de » (tiret U+2013), « , lignes N-M », « :N–M » -> échec, un message par renvoi, sous les deux locales",
         sous_locales_327(function(env) echoue_tous(lancer_327(lignes_refus_rev_tex, env), motifs_refus_rev)))
verifier("concordance #327 (revue finale) : ancres de section `\\#Lissage` et `\\#L-installation`, plages de bilan sans chemin voisin -> code 0, sous les deux locales",
         sous_locales_327(function(env) passe(lancer_327(lignes_justes_rev_tex, env))))
verifier("concordance #327 (revue finale) : CONTEXT.md, plages à trait d'union et à tiret U+2013 -> échec, un message par renvoi, sous les deux locales",
         { f <- contexte_temoin(lignes_refus_rev_ctx); on.exit(unlink(dirname(f), recursive = TRUE))
           sous_locales_327(function(env)
             echoue_tous(lancer_327(lignes_justes_tex_327, env, contexte = f), motifs_refus_rev_ctx)) })
verifier("concordance #327 (revue finale) : CONTEXT.md, plages de bilan à trait d'union et à tiret U+2013 sans chemin voisin -> code 0, sous les deux locales",
         { f <- contexte_temoin(lignes_justes_rev_ctx); on.exit(unlink(dirname(f), recursive = TRUE))
           sous_locales_327(function(env) passe(lancer_327(lignes_justes_tex_327, env, contexte = f))) })
unlink(c(attente_vide, attente_327))
