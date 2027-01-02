# -----------------------------------------------------------------------------
#  tests/unitaires/test_rapport.R : rapport figé HTML ecrire_rapport() (issue
#  #87 ; ADR 0012, point 2, et seconde annotation du 24/10/2026, (b) ;
#  spécification d'actuary du 24/10/2026, tests U1 à U23 ; U24 et U25 dans
#  tests/test_reproductibilite.R, C1 dans tests/controles/locale_c.R)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : forme du document (en-tête, balises,
#    attributs, sections et leur ordre, textes fixes), motifs, modules et
#    details des refus, liste des noms interdits du contrôle statique ;
#  - identité exacte : octets de deux rendus, de deux constructions identiques
#    hors `execution`, sous d'autres options et une autre locale, après
#    saveRDS()/readRDS() ; objet inchangé par le rendu ; lignes de la table de
#    lignes égales aux lignes du corps de la fiche écrite ; cellules décimales
#    égales à leur écriture %.17g.
#
#  Jeu réduit : 3 000 têtes simulées sous la loi de jeu_reference()
#  (tests/reference/outils_reference.R), plans de même forme que R1 à R6, et un
#  plan réduit à l'étape donnees.
# -----------------------------------------------------------------------------

D <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
texte_de <- function(o) { s <- rawToChar(o); Encoding(s) <- "UTF-8"; s }
lignes_de <- function(o) { l <- strsplit(rawToChar(o), "\n", fixed = TRUE)[[1L]]; Encoding(l) <- "UTF-8"; l }
# Échappement HTML du test, écrit à la main (indépendant d'echapper_html()).
html <- function(s) {
  for (r in list(c("&", "&amp;"), c("<", "&lt;"), c(">", "&gt;"), c("\"", "&quot;"))) s <- gsub(r[1L], r[2L], s, fixed = TRUE)
  s
}
# Lignes de la section `id` du document `l` (lignes), balises de section comprises.
section_de <- function(l, id) {
  d <- match(paste0("<section id=\"", id, "\">"), l)
  if (is.na(d)) return(character(0))
  f <- d - 1L + match("</section>", l[d:length(l)])
  l[d:f]
}

PERIODE <- list(debut = D("2015-01-01"), fin = D("2024-12-31"))
JEU <- local({
  gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  loi <- list(deces = list(table = gm, facteurs = c(H = 1, F = 0.6)),
              rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme", n = 3000, proportion_hommes = 0.5, age_min = 20, age_max = 75,
             origine = D("2005-01-01"))
  simuler_portefeuille(loi, pf, PERIODE, 20261016L)
})
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
           date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
plan_forme <- function(transition = c("vivant", "deces"), segmentation = "sexe", delai = 0,
                       convention = "plus_fine", par_annee = FALSE, estimateurs = c("poisson", "binomial"),
                       niveau = 0.95)
  list(transition = list(depart = transition[1L], arrivee = transition[2L]), periode = PERIODE,
       delai_declaration = delai,
       segmentation = segmentation,
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
       etapes = list(donnees = list(exclusions = character(0)),
                     exposition = list(convention = convention, par_annee = par_annee),
                     brut = list(estimateurs = estimateurs, niveau = niveau)))
PLANS <- list(
  R1 = plan_forme(),
  R2 = plan_forme(segmentation = character(0), delai = 90, niveau = 0.99),
  R3 = plan_forme(convention = "age_atteint_annee"),
  R4 = plan_forme(par_annee = TRUE, estimateurs = "poisson"),
  R5 = plan_forme(transition = c("en_cours", "rachat")),
  R6 = plan_forme(estimateurs = c("poisson", "binomial", "kaplan_meier")),
  donnees_seule = { p <- plan_forme(); p$etapes <- p$etapes["donnees"]; p })
X <- lapply(PLANS, function(p) construire_table(JEU, ROLES, p))
O <- lapply(X, ecrire_rapport)
L <- lapply(O, lignes_de)
x1 <- X$R1
o1 <- O$R1

# --- U1 : forme des octets (valeur calculée à la main) -------------------------

verifier("U1 : raw, UTF-8 valide, ni BOM ni CR, LF final, <!DOCTYPE html> en tête, <meta charset=\"utf-8\">", {
  e <- character(0)
  for (id in names(O)) {
    o <- O[[id]]
    if (!is.raw(o) || !length(o)) { e <- c(e, paste(id, ": pas un raw non vide")); next }
    if (!validUTF8(rawToChar(o))) e <- c(e, paste(id, ": UTF-8 invalide"))
    if (identical(o[1:3], as.raw(c(0xef, 0xbb, 0xbf)))) e <- c(e, paste(id, ": BOM"))
    if (any(o == as.raw(0x0d))) e <- c(e, paste(id, ": CR"))
    if (o[length(o)] != as.raw(0x0a)) e <- c(e, paste(id, ": sans LF final"))
    if (!identical(o[1:16], charToRaw("<!DOCTYPE html>\n"))) e <- c(e, paste(id, ": en-tête"))
    if (!"<meta charset=\"utf-8\">" %in% L[[id]]) e <- c(e, paste(id, ": meta charset"))
  }
  if (length(e)) e else TRUE
})

# --- U2 à U5, U9, U23 : déterminisme (identité exacte) -------------------------

verifier("U2 : deux rendus du même objet identical()", identical(ecrire_rapport(x1), o1))
verifier("U3 : deux constructions identiques hors execution (execution forcée différente) : octets identical()", {
  y <- construire_table(JEU, ROLES, PLANS$R1)
  y$execution <- list(debut = "autre", duree_secondes = -1)
  identical(ecrire_rapport(y), o1)
})
verifier("U4 : octets identiques sous options(OutDec = \",\", scipen = 100, digits = 3) et (OutDec = \",\", scipen = -100, digits = 22) ; options restaurées", {
  avant <- options(OutDec = ",", scipen = 100, digits = 3)
  a <- tryCatch(ecrire_rapport(x1), finally = options(avant))
  avant <- options(OutDec = ",", scipen = -100, digits = 22)
  b <- tryCatch(ecrire_rapport(x1), finally = options(avant))
  identical(a, o1) && identical(b, o1) && identical(getOption("OutDec"), ".")
})
verifier("U5 : octets identiques après Sys.setlocale(LC_CTYPE et LC_COLLATE = C) en cours de session ; locale restaurée", {
  ct <- Sys.getlocale("LC_CTYPE"); co <- Sys.getlocale("LC_COLLATE")
  a <- tryCatch({ Sys.setlocale("LC_CTYPE", "C"); Sys.setlocale("LC_COLLATE", "C"); ecrire_rapport(X$R6) },
                finally = { Sys.setlocale("LC_CTYPE", ct); Sys.setlocale("LC_COLLATE", co) })
  identical(a, O$R6) && identical(Sys.getlocale("LC_CTYPE"), ct)
})
verifier("U9 : objet sauvegardé puis rechargé (saveRDS, readRDS) : rendu sans refus, octets identical()", {
  f <- tempfile(fileext = ".rds"); on.exit(unlink(f))
  saveRDS(x1, f)
  identical(ecrire_rapport(readRDS(f)), o1)
})
verifier("U23 : objet identical() avant et après le rendu", {
  copie <- x1
  ecrire_rapport(x1)
  identical(x1, copie)
})

# --- U6 à U8, U10 : refus (valeur calculée à la main) --------------------------

# Refus attendu : module, motif, details (si donnés) et fragments du message.
controle_refus <- function(r, motif, details = NULL, contient = character(0)) {
  if (is.null(r)) return("aucun refus levé")
  e <- character(0)
  if (!identical(r$module, "rapport")) e <- c(e, sprintf("module « %s »", r$module))
  if (!identical(r$motif, motif)) e <- c(e, sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  for (n in names(details))
    if (!identical(r$details[[n]], details[[n]])) e <- c(e, sprintf("details$%s inattendu", n))
  for (s in contient) if (!grepl(s, conditionMessage(r), fixed = TRUE)) e <- c(e, sprintf("message sans « %s »", s))
  if (length(e)) e else TRUE
}
# Objet altéré par f, empreinte consignée recalculée (le contrôle 3 passe).
reconsigne <- function(x, f) {
  x <- f(x)
  x$fiche$empreintes$resultat <- tablexp:::empreinte_resultat(x)
  x
}

for (cas in list(list("unclass(x)", unclass(x1), "list"), list("list()", list(), "list"), list("NULL", NULL, "NULL"),
                 list("1", 1, "numeric"),
                 list("classe c(construction, x)", structure(list(), class = c("construction", "x")),
                      c("construction", "x"))))
  verifier(sprintf("U6 : refus 1, objet %s : rapport_objet_invalide, details lu et attendu", cas[[1L]]),
           controle_refus(refus_de(ecrire_rapport(cas[[2L]])), "rapport_objet_invalide",
                          list(lu = cas[[3L]], attendu = "construction")))
verifier("U6 : refus 1, vecteur de classe construction : rapport_objet_invalide, message « objet de type double au lieu d'une liste de classe « construction » »", {
  controle_refus(refus_de(ecrire_rapport(structure(1, class = "construction"))), "rapport_objet_invalide",
                 list(lu = "construction", attendu = "construction"),
                 paste("Rapport figé : objet de type double au lieu d'une liste de classe « construction » (objet rendu par",
                       "construire_table(), ou élément construction du résultat de rejouer_fiche())."))
})
verifier("U6 : refus 1 b, fiche qui vaut \"a\" : rapport_objet_invalide, details chemin, lu (valeur brute), attendu", {
  y <- x1; y$fiche <- "a"
  controle_refus(refus_de(ecrire_rapport(y)), "rapport_objet_invalide",
                 list(chemin = "fiche", lu = "a", attendu = "list"), "\"a\" (character)")
})

# Contrôle d'intégrité paramétré par la classe (#658 ; ADR 0029, points 6.5 et
# 11.2) : objet x1 sous la classe suivi, seule la classe diffère d'une
# construction. Depuis #661 (même ADR, seconde annotation, (aa) et (ab)), la version
# se lit dans version_fiche_suivi et ecrire_rapport() rend un objet suivi : cet objet
# de façade est refusé par les deux ; le document d'un vrai suivi est éprouvé par
# test_rapport_suivi.R.
verifier("controler_rapport(classe = \"suivi\") : construction sous la classe suivi refusée pour sa version, par ecrire_rapport() aussi ; sous version_fiche_suivi, refusée objet_modifie avec l'empreinte d'une construction ; construction, type et fiche refusés, classe attendue citée", {
  controler <- function(x) refus_de(tablexp:::controler_rapport(x, classe = "suivi"))
  s <- x1; class(s) <- "suivi"
  admis <- s; admis$fiche$empreintes$resultat <- tablexp:::empreinte_resultat(s, "suivi")
  sans_fiche <- s; sans_fiche$fiche <- NULL
  versionne <- s; names(versionne$fiche)[names(versionne$fiche) == "version_fiche"] <- "version_fiche_suivi"
  versionne$fiche$version_fiche_suivi <- 1L
  r <- list(version = controle_refus(controler(admis), "version_fiche_non_admise", list(attendu = 1L), "version de fiche absente"),
            empreinte = controle_refus(controler(versionne), "objet_modifie", list(lu = x1$fiche$empreintes$resultat)),
            classe = controle_refus(controler(x1), "rapport_objet_invalide", list(lu = "construction", attendu = "suivi"),
                                    "objet de classe « construction » au lieu de « suivi »"),
            type = controle_refus(controler(1), "rapport_objet_invalide", list(lu = "numeric", attendu = "suivi"),
                                  "objet de type double au lieu d'une liste de classe « suivi »"),
            fiche = controle_refus(controler(sans_fiche), "rapport_objet_invalide", list(chemin = "fiche", attendu = "list"),
                                   "objet de classe « suivi » dont la fiche est absente"),
            ecriture = controle_refus(refus_de(ecrire_rapport(admis)), "version_fiche_non_admise", list(attendu = 1L),
                                      "Rapport figé du suivi d'expérience : version de fiche absente"))
  ko <- !vapply(r, isTRUE, NA)
  if (any(ko)) paste(names(r)[ko], vapply(r[ko], paste, "", collapse = " ; "), sep = " : ") else TRUE
})

# Classes citées par neutraliser_citation() (reprise de #94) : refus 1 (classe
# de l'objet) et refus 1 b (repli de decrire_valeur()) ; classe « a<VT>b »
# citée <U+000B>, classe d'encodage bytes citée sous le repère (auparavant :
# erreur R « translating strings with "bytes" encoding is not allowed ») ;
# details : valeur exacte ; message sur une ligne, marqué UTF-8.
une_ligne_utf8 <- function(r, ok) {
  if (!isTRUE(ok)) ok
  else if (grepl("[\n\v\f]", conditionMessage(r))) "message sur plusieurs lignes"
  else if (!identical(Encoding(conditionMessage(r)), "UTF-8")) "message non marqué UTF-8" else TRUE
}
CLASSE_BYTES <- local({ b <- "ab\xff"; Encoding(b) <- "bytes"; b })
for (k in list(list("a<VT>b", "a\u000bb", "a<U+000B>b"), list("d'encodage bytes", CLASSE_BYTES, "<chaîne d'encodage bytes>"))) {
  verifier(sprintf("U6 : refus 1, objet de classe %s : rapport_objet_invalide (pas une erreur R), classe citée « %s », une ligne, UTF-8",
                   k[[1L]], k[[3L]]), {
    r <- tryCatch(ecrire_rapport(structure(list(), class = k[[2L]])), error = function(e) e)
    if (!inherits(r, "refus_tablexp")) return(sprintf("condition %s : %s", class(r)[1L], conditionMessage(r)))
    une_ligne_utf8(r, controle_refus(r, "rapport_objet_invalide", list(lu = k[[2L]], attendu = "construction"),
                                     paste0("objet de classe « ", k[[3L]], " » au lieu de « construction »")))
  })
  verifier(sprintf("U6 : refus 1 b, fiche structure(1, class = %s) : repli de decrire_valeur(), classe citée « %s », une ligne, UTF-8",
                   k[[1L]], k[[3L]]), {
    y <- x1; y$fiche <- structure(1, class = k[[2L]])
    r <- tryCatch(ecrire_rapport(y), error = function(e) e)
    if (!inherits(r, "refus_tablexp")) return(sprintf("condition %s : %s", class(r)[1L], conditionMessage(r)))
    une_ligne_utf8(r, controle_refus(r, "rapport_objet_invalide", list(chemin = "fiche", lu = y$fiche, attendu = "list"),
                                     paste0("dont la fiche est objet de type double, de classe ", k[[3L]], " au lieu d'une liste.")))
  })
}

verifier("U7 : refus 2, version_fiche 3L : version_fiche_non_admise (pas objet_modifie), message « 3 (integer) » et « 8 (integer) »", {
  y <- x1; y$fiche$version_fiche <- 3L
  controle_refus(refus_de(ecrire_rapport(y)), "version_fiche_non_admise", list(lu = 3L, attendu = 8L),
                 c("3 (integer)", "8 (integer)", tablexp:::EMPREINTE_CODE))
})
verifier("U7 : refus 2, version_fiche 6 (double) : version_fiche_non_admise, message « 6 (double) »", {
  y <- x1; y$fiche$version_fiche <- 6
  controle_refus(refus_de(ecrire_rapport(y)), "version_fiche_non_admise", list(lu = 6, attendu = 8L),
                 c("6 (double)", "8 (integer)"))
})
verifier("U7 : refus 2, versions$tablexp « a<LF>b » : valeur décrite par l'écrivain, message sur une seule ligne", {
  y <- x1; y$fiche$version_fiche <- 3L; y$fiche$versions$tablexp <- "a\nb"
  r <- refus_de(ecrire_rapport(y))
  ok <- controle_refus(r, "version_fiche_non_admise", list(lu = 3L, attendu = 8L), "\"a\\nb\" (character)")
  if (isTRUE(ok) && grepl("\n", conditionMessage(r), fixed = TRUE)) "message sur plusieurs lignes" else ok
})
# NEL et U+2028 : décrits par l'écrivain, puis neutralisés <U+XXXX> (règle
# unique neutraliser_citation(), #94) ; aucun n'est écrit en clair.
verifier("U7 : refus 2, versions$tablexp « a<U+0085>b » (NEL) : décrite par l'écrivain, NEL cité <U+0085>, pas en clair", {
  y <- x1; y$fiche$version_fiche <- 3L; y$fiche$versions$tablexp <- "a\u0085b"
  r <- refus_de(ecrire_rapport(y))
  ok <- controle_refus(r, "version_fiche_non_admise", list(lu = 3L, attendu = 8L), "\"a<U+0085>b\" (character)")
  if (isTRUE(ok) && grepl("\u0085", conditionMessage(r), fixed = TRUE)) "NEL écrit en clair" else ok
})
verifier("U7 : refus 2, versions$tablexp « a<U+2028>b » : décrite par l'écrivain, U+2028 cité <U+2028>, pas en clair", {
  y <- x1; y$fiche$version_fiche <- 3L; y$fiche$versions$tablexp <- "a\u2028b"
  r <- refus_de(ecrire_rapport(y))
  ok <- controle_refus(r, "version_fiche_non_admise", list(lu = 3L), "\"a<U+2028>b\" (character)")
  if (isTRUE(ok) && grepl("\u2028", conditionMessage(r), fixed = TRUE)) "U+2028 écrit en clair" else ok
})
verifier("U7 : refus 2, versions$tablexp « a<VT>b » et « a<FF>b » : décrites par l'écrivain, citées <U+000B> et <U+000C> (#94)", {
  e <- character(0)
  for (k in list(c("\u000b", "<U+000B>"), c("\u000c", "<U+000C>"))) {
    y <- x1; y$fiche$version_fiche <- 3L; y$fiche$versions$tablexp <- paste0("a", k[1L], "b")
    r <- refus_de(ecrire_rapport(y))
    ok <- controle_refus(r, "version_fiche_non_admise", list(lu = 3L), paste0("\"a", k[2L], "b\" (character)"))
    if (!isTRUE(ok)) e <- c(e, ok) else if (grepl(k[1L], conditionMessage(r), fixed = TRUE)) e <- c(e, "caractère écrit en clair")
  }
  if (length(e)) e else TRUE
})
verifier("U7 : valeur_message() et decrire_valeur() : même règle (neutraliser_citation()) ; \\n de la grammaire inchangé ; octets non UTF-8 décrits par le type (#94)", {
  vm <- tablexp:::valeur_message; dv <- tablexp:::decrire_valeur
  inv <- rawToChar(as.raw(c(0x61, 0xe9)))
  identical(vm("a\u000bb"), "\"a<U+000B>b\" (character)") && identical(dv("a b"), "\"a<U+2029>b\" (character)") &&
    identical(vm("a\nb"), "\"a\\nb\" (character)") && identical(vm("a b"), "a b") &&
    identical(vm(inv), "objet de type character, de classe character")
})
verifier("U8 : refus 3, empreinte non recalculable : message de l'erreur cité par neutraliser_citation(), une ligne, marqué UTF-8 (#94)", {
  y <- x1; attr(y$etapes, "truc") <- 1
  r <- refus_de(ecrire_rapport(y))
  ok <- controle_refus(r, "objet_modifie", NULL, "empreinte du résultat non recalculable (")
  if (isTRUE(ok) && !identical(Encoding(conditionMessage(r)), "UTF-8")) "message non marqué UTF-8"
  else if (isTRUE(ok) && grepl("[\n\v\f]", conditionMessage(r))) "message sur plusieurs lignes" else ok
})
verifier("U7 : refus 2, versions$tablexp « é » : écrite en clair (caractère non ASCII ordinaire)", {
  y <- x1; y$fiche$version_fiche <- 3L; y$fiche$versions$tablexp <- "\u00e9"
  controle_refus(refus_de(ecrire_rapport(y)), "version_fiche_non_admise", list(lu = 3L), "tablexp \u00e9, empreinte")
})
verifier("U7 : refus 2, version_fiche retirée : version_fiche_non_admise", {
  y <- x1; y$fiche$version_fiche <- NULL
  controle_refus(refus_de(ecrire_rapport(y)), "version_fiche_non_admise", list(attendu = 8L), "8 (integer)")
})

verifier("U8 : refus 3, taux altéré d'un ulp (octet de poids faible) : objet_modifie, message avec les deux empreintes", {
  y <- x1
  t <- y$etapes$brut$resultat$poisson$taux
  i <- which(is.finite(t) & t > 0)[1L]
  b <- writeBin(t[i], raw(), size = 8L, endian = "little")
  b[1L] <- as.raw(bitwXor(as.integer(b[1L]), 1L))
  t[i] <- readBin(b, "double", size = 8L, endian = "little")
  y$etapes$brut$resultat$poisson$taux <- t
  a <- tablexp:::empreinte_resultat(y)
  controle_refus(refus_de(ecrire_rapport(y)), "objet_modifie", list(lu = x1$fiche$empreintes$resultat, attendu = a),
                 c(a, x1$fiche$empreintes$resultat))
})
verifier("U8 : refus 3, attribut ajouté à un data.frame : objet_modifie (refus, non erreur de programmation), attendu NA", {
  y <- x1; attr(y$etapes$brut$resultat$poisson, "foo") <- 1
  controle_refus(refus_de(ecrire_rapport(y)), "objet_modifie", list(lu = x1$fiche$empreintes$resultat, attendu = NA_character_),
                 c("non recalculable", x1$fiche$empreintes$resultat))
})
verifier("U8 : refus 3, empreinte consignée NA : objet_modifie, message avec les deux valeurs", {
  y <- x1; y$fiche$empreintes$resultat <- NA_character_
  controle_refus(refus_de(ecrire_rapport(y)), "objet_modifie", list(lu = NA_character_, attendu = x1$fiche$empreintes$resultat),
                 c(x1$fiche$empreintes$resultat, "NA (character)"))
})
verifier("U8 : refus 3, empreinte consignée autre MD5 : objet_modifie, message avec les deux valeurs", {
  y <- x1; y$fiche$empreintes$resultat <- "0123456789abcdef0123456789abcdef"
  controle_refus(refus_de(ecrire_rapport(y)), "objet_modifie", list(attendu = x1$fiche$empreintes$resultat),
                 c(x1$fiche$empreintes$resultat, "0123456789abcdef0123456789abcdef"))
})

# `table` n'est plus une racine de nature non_produite (#430 ; ADR 0020,
# point 11.2) : un objet qui la porte n'est plus refusé à ce titre (cas
# retiré).
for (cas in list(list("etapes$inconnue <- list()", function(x) { x$etapes$inconnue <- list(); x }, "etapes/inconnue"),
                 list("fiche$nouveau <- 1", function(x) { x$fiche$nouveau <- 1; x }, "fiche/nouveau"),
                 list("autre <- 1", function(x) { x$autre <- 1; x }, "autre")))
  verifier(sprintf("U10 : refus 4, %s (empreinte reconsignée) : rapport_objet_invalide, details$chemin « %s »",
                   cas[[1L]], cas[[3L]]),
           controle_refus(refus_de(ecrire_rapport(reconsigne(x1, cas[[2L]]))), "rapport_objet_invalide",
                          list(chemin = cas[[3L]]), cas[[3L]]))

# Chemin cité par neutraliser_citation() dans le refus 4 (reprise de #94) :
# élément « a<VT>b » hors des sections, à la racine et sous etapes, cité
# <U+000B> ; details$chemin exact. Un nom d'encodage bytes n'atteint pas le
# refus 4 : l'empreinte n'est pas recalculable (refus 3, objet_modifie),
# refus nommé, pas une erreur R.
for (cas in list(list("racine", function(x) x, ""), list("etapes", function(x) x$etapes, "etapes/"))) {
  verifier(sprintf("U10 : refus 4, élément « a<VT>b » (%s, empreinte reconsignée) : chemin cité <U+000B>, une ligne, UTF-8", cas[[1L]]), {
    y <- x1
    if (cas[[1L]] == "racine") y[["a\u000bb"]] <- 1 else y$etapes[["a\u000bb"]] <- list()
    r <- refus_de(ecrire_rapport(reconsigne(y, identity)))
    une_ligne_utf8(r, controle_refus(r, "rapport_objet_invalide", list(chemin = paste0(cas[[3L]], "a\u000bb")),
                                     paste0("élément « ", cas[[3L]], "a<U+000B>b » de l'objet non prévu")))
  })
  verifier(sprintf("U10 : élément de nom d'encodage bytes (%s) : refus objet_modifie (pas une erreur R), une ligne, UTF-8", cas[[1L]]), {
    y <- x1
    if (cas[[1L]] == "racine") {
      y$autre <- 1; n <- names(y); n[length(n)] <- CLASSE_BYTES; names(y) <- n
    } else {
      y$etapes$autre <- list(); n <- names(y$etapes); n[length(n)] <- CLASSE_BYTES; names(y$etapes) <- n
    }
    r <- tryCatch(ecrire_rapport(y), error = function(e) e)
    if (!inherits(r, "refus_tablexp")) return(sprintf("condition %s : %s", class(r)[1L], conditionMessage(r)))
    une_ligne_utf8(r, controle_refus(r, "objet_modifie", NULL, "empreinte du résultat non recalculable ("))
  })
}

# Nom d'encodage bytes au premier niveau de la fiche ou de l'objet (#114),
# en première position, au milieu et en dernière : refus nommé au lieu de
# l'erreur R « translating strings with "bytes" encoding is not allowed »
# (x[["fiche"]], f[["empreintes"]]... la lèvent), nom cité par
# neutraliser_citation() (repère), valeur brute dans les details.
# ecrire_fiche() : chaine_codage_bytes, role « @noms » ; ecrire_rapport() :
# objet_modifie (empreinte non recalculable), details$chemin « » (objet) ou
# « fiche ».
local({
  pos <- function(n) c(1L, 4L, n)
  avec_nom_bytes <- function(o, k) { n <- names(o); n[k] <- CLASSE_BYTES; names(o) <- n; o }
  verdict <- function(r, motif, details, contient) {
    if (!inherits(r, "refus_tablexp")) return(sprintf("condition %s : %s", class(r)[1L], conditionMessage(r)))
    une_ligne_utf8(r, controle_refus(r, motif, details, contient))
  }
  for (k in pos(length(x1$fiche))) {
    fb <- avec_nom_bytes(x1$fiche, k)
    verifier(sprintf("U10 : nom d'encodage bytes en position %d de la fiche : ecrire_fiche() refuse chaine_codage_bytes (pas une erreur R)", k),
             verdict(tryCatch(ecrire_fiche(fb), error = function(e) e), "chaine_codage_bytes",
                     list(role = "@noms", lignes = k, lu = CLASSE_BYTES),
                     c(sprintf("Nom de champ n° %d de la fiche : <chaîne d'encodage bytes>.", k), "« bytes »")))
    xb <- x1; xb$fiche <- fb
    verifier(sprintf("U10 : nom d'encodage bytes en position %d de la fiche : ecrire_rapport() refuse objet_modifie, chemin « fiche »", k),
             verdict(tryCatch(ecrire_rapport(xb), error = function(e) e), "objet_modifie",
                     list(chemin = "fiche", lignes = k, lu = CLASSE_BYTES),
                     c("empreinte du résultat non recalculable (", sprintf("champ n° %d de la fiche, cité <chaîne d'encodage bytes>", k))))
  }
  for (k in pos(length(x1))) {
    xb <- avec_nom_bytes(x1, k)
    verifier(sprintf("U10 : nom d'encodage bytes en position %d de l'objet : ecrire_rapport() refuse objet_modifie, chemin vide", k),
             verdict(tryCatch(ecrire_rapport(xb), error = function(e) e), "objet_modifie",
                     list(chemin = "", lignes = k, lu = CLASSE_BYTES),
                     c("empreinte du résultat non recalculable (", sprintf("champ n° %d de l'objet, cité <chaîne d'encodage bytes>", k))))
  }
})

# Nom d'encodage bytes au deuxième niveau de la fiche, classe d'encodage bytes
# de la fiche ou d'une sous-liste (#128) : refus nommé au lieu de l'erreur R
# « translating strings with "bytes" encoding is not allowed » (contre-épreuve :
# ces tests échouent sur le code antérieur). Une erreur R est rendue, non
# propagée. ecrire_fiche() : `empreintes`, lue par nom pour l'en-tête, refusée
# sous chaine_codage_bytes (role « empreintes/@noms », comme `versions`) ;
# classe de la fiche ou d'une sous-liste : serialisation_impossible (chemin
# cité). ecrire_rapport() : `empreintes` et fiche de classe bytes, objet_modifie
# (empreinte non recalculable) ; sous-liste exclue de l'empreinte (versions,
# plateforme) de classe bytes, type_non_canonique par le contrôle de forme
# canonique des sous-arbres hors empreinte (#141, M493 ; auparavant à l'écriture
# de la section, sous un autre libellé).
local({
  attrape <- function(expr) tryCatch(expr, error = function(e) e)
  verdict <- function(r, motif, details, contient) {
    if (!inherits(r, "refus_tablexp")) return(sprintf("condition %s : %s", class(r)[1L], conditionMessage(r)))
    une_ligne_utf8(r, controle_refus(r, motif, details, contient))
  }
  nom_bytes <- function(o, k) { n <- attr(o, "names", exact = TRUE); n[k] <- CLASSE_BYTES; attr(o, "names") <- n; o }
  for (k in c(1L, 2L, 4L, length(x1$fiche$empreintes))) {
    fb <- x1$fiche; fb$empreintes <- nom_bytes(x1$fiche$empreintes, k)
    verifier(sprintf("U10 : nom d'encodage bytes en position %d de fiche$empreintes : ecrire_fiche() refuse chaine_codage_bytes, role empreintes/@noms", k),
             verdict(attrape(ecrire_fiche(fb)), "chaine_codage_bytes", list(role = "empreintes/@noms", lignes = k),
                     "« bytes »"))
    xb <- x1; xb$fiche <- fb
    verifier(sprintf("U10 : nom d'encodage bytes en position %d de fiche$empreintes : ecrire_rapport() refuse objet_modifie (empreinte non recalculable)", k),
             verdict(attrape(ecrire_rapport(xb)), "objet_modifie", list(attendu = NA_character_),
                     c("empreinte du résultat non recalculable (", "Rôle « fiche/empreintes/@noms »",
                       paste("fiche/empreintes/resultat vaut", x1$fiche$empreintes$resultat))))
  }
  for (ch in c("versions", "plateforme")) {
    fb <- x1$fiche; fb[[ch]] <- nom_bytes(x1$fiche[[ch]], 1L); xb <- x1; xb$fiche <- fb
    verifier(sprintf("U10 : nom d'encodage bytes dans fiche$%s : ecrire_fiche() et ecrire_rapport() refusent chaine_codage_bytes (role %s/@noms)", ch, ch),
             {
               r1 <- verdict(attrape(ecrire_fiche(fb)), "chaine_codage_bytes", list(role = paste0(ch, "/@noms"), lignes = 1L), "« bytes »")
               if (!isTRUE(r1)) r1
               else verdict(attrape(ecrire_rapport(xb)), "chaine_codage_bytes", list(role = paste0("fiche/", ch, "/@noms"), lignes = 1L), "« bytes »")
             })
  }
  # Classe d'encodage bytes (m2, m3) : fiche entière, puis sous-listes.
  verifier("U10 : ecrire_fiche(structure(list(a = 1), class = <bytes>)) : refus serialisation_impossible, racine, classe citée (pas une erreur R)",
           verdict(attrape(ecrire_fiche(structure(list(a = 1), class = CLASSE_BYTES))), "serialisation_impossible",
                   list(chemin = ""), c("« (racine) »", "liste de classe <chaîne d'encodage bytes> ou")))
  fc <- structure(x1$fiche, class = CLASSE_BYTES)
  verifier("U10 : fiche réelle de classe bytes : ecrire_fiche() refuse serialisation_impossible, racine (pas une erreur R)",
           verdict(attrape(ecrire_fiche(fc)), "serialisation_impossible", list(chemin = ""),
                   c("« (racine) »", "liste de classe <chaîne d'encodage bytes> ou")))
  xc <- x1; xc$fiche <- fc
  verifier("U10 : x$fiche de classe bytes sans nom bytes : ecrire_rapport() refuse objet_modifie, fiche citée (controler_rapport, pas une erreur R)",
           verdict(attrape(ecrire_rapport(xc)), "objet_modifie", list(attendu = NA_character_),
                   c("empreinte du résultat non recalculable (", "« fiche » : liste de classe <chaîne d'encodage bytes> ou")))
  for (ch in c("empreintes", "versions", "plateforme")) {
    fb <- x1$fiche; fb[[ch]] <- structure(unclass(x1$fiche[[ch]]), class = CLASSE_BYTES); xb <- x1; xb$fiche <- fb
    verifier(sprintf("U10 : fiche$%s de classe bytes : ecrire_fiche() refuse serialisation_impossible, chemin %s", ch, ch),
             verdict(attrape(ecrire_fiche(fb)), "serialisation_impossible", list(chemin = ch),
                     c(sprintf("« %s »", ch), "liste de classe <chaîne d'encodage bytes> ou")))
    if (ch == "empreintes")
      verifier("U10 : fiche$empreintes de classe bytes : ecrire_rapport() refuse objet_modifie (pas une erreur R)",
               verdict(attrape(ecrire_rapport(xb)), "objet_modifie", list(attendu = NA_character_),
                       c("empreinte du résultat non recalculable (", "« fiche/empreintes » : liste de classe")))
    else
      verifier(sprintf("U10 : fiche$%s de classe bytes (hors empreinte du résultat) : ecrire_rapport() refuse type_non_canonique, rôle fiche/%s", ch, ch),
               verdict(attrape(ecrire_rapport(xb)), "type_non_canonique", list(role = paste0("fiche/", ch)),
                       "liste de classe <chaîne d'encodage bytes> ou d'attribut(s) names, class"))
  }
})

# #141, élargie par M493 (Q2) : forme canonique des sous-arbres hors empreinte
# du résultat (CHEMINS_HORS_RESULTAT sauf lignes_conservees, copie de l'entrée),
# contrôlée par l'écrivain unique, texte_objet(canonique = TRUE) : classe,
# attribut autre que names, dim, data.frame, sur la liste, sur un élément, sur
# execution et sur les trois derniers champs de fiche/empreintes ; refus
# type_non_canonique, chemin cité (details$role). Chaque cas passait sans refus
# au code antérieur (versions converti en data.frame : rendu différent), sauf
# les classes posées sur un élément, déjà refusées (contre-épreuve).
local({
  attrape <- function(expr) tryCatch(expr, error = function(e) e)
  avec_classe <- function(o) { class(o) <- "k"; o }
  avec_attr <- function(o) { attr(o, "z") <- 1; o }
  avec_dim <- function(o) { dim(o) <- 1L; o }
  cas <- list(
    list("classe k sur fiche$versions", function(y) { y$fiche$versions <- avec_classe(y$fiche$versions); y }, "fiche/versions", "liste de classe k"),
    list("classe k sur fiche$plateforme", function(y) { y$fiche$plateforme <- avec_classe(y$fiche$plateforme); y }, "fiche/plateforme", "liste de classe k"),
    list("classe k sur execution", function(y) { y$execution <- avec_classe(y$execution); y }, "execution", "liste de classe k"),
    list("attribut z sur fiche$versions", function(y) { y$fiche$versions <- avec_attr(y$fiche$versions); y }, "fiche/versions", "attribut(s) names, z"),
    list("attribut z sur fiche$versions[[1]]", function(y) { y$fiche$versions[[1L]] <- avec_attr(y$fiche$versions[[1L]]); y }, "fiche/versions/tablexp", "attribut(s) z"),
    list("attribut z sur execution", function(y) { y$execution <- avec_attr(y$execution); y }, "execution", "attribut(s) names, z"),
    list("attribut z sur fiche$empreintes$code", function(y) { y$fiche$empreintes$code <- avec_attr(y$fiche$empreintes$code); y }, "fiche/empreintes/code", "attribut(s) z"),
    list("attribut z sur fiche$empreintes$statut_resultat_code", function(y) { y$fiche$empreintes$statut_resultat_code <- avec_attr(y$fiche$empreintes$statut_resultat_code); y }, "fiche/empreintes/statut_resultat_code", "attribut(s) z"),
    list("attribut z sur execution$debut", function(y) { y$execution$debut <- avec_attr(y$execution$debut); y }, "execution/debut", "attribut(s) class, z"),
    list("dim sur fiche$plateforme[[1]]", function(y) { y$fiche$plateforme[[1L]] <- avec_dim(y$fiche$plateforme[[1L]]); y }, "fiche/plateforme/sysname", "attribut(s) dim"),
    list("fiche$versions convertie en data.frame", function(y) { y$fiche$versions <- as.data.frame(y$fiche$versions); y }, "fiche/versions", "liste de classe data.frame"),
    list("execution$session convertie en data.frame", function(y) { y$execution$session <- as.data.frame(y$execution$session[1:5]); y }, "execution/session", "liste de classe data.frame"),
    # Déjà refusés avant #141 (classe posée sur un élément) : contre-épreuve de
    # la règle, motif et chemin inchangés, libellé de l'écrivain.
    list("classe k sur fiche$versions[[1]] (élément)", function(y) { y$fiche$versions[[1L]] <- avec_classe(y$fiche$versions[[1L]]); y }, "fiche/versions/tablexp", "classe k"),
    # Formes sans écriture (reprise unique de #141) : tzone, POSIXlt, facteur
    # (refusé en forme texte), closure, environnement, data.frame profond, matrice.
    list("tzone sur execution$debut", function(y) { attr(y$execution$debut, "tzone") <- "UTC"; y }, "execution/debut", "attribut(s) class, tzone"),
    list("execution$debut en POSIXlt", function(y) { y$execution$debut <- as.POSIXlt(y$execution$debut); y }, "execution/debut", "liste de classe POSIXlt/POSIXt"),
    list("facteur sur fiche$versions[[1]]", function(y) { y$fiche$versions[[1L]] <- factor("a"); y }, "fiche/versions/tablexp", "facteur, sans écriture"),
    list("facteur sur execution$session$R", function(y) { y$execution$session$R <- factor("a"); y }, "execution/session/R", "facteur, sans écriture"),
    list("closure sur execution$session$R", function(y) { y$execution$session$R <- function(x) x; y }, "execution/session/R", "objet de type closure"),
    list("environnement sur fiche$versions[[1]]", function(y) { y$fiche$versions[[1L]] <- new.env(); y }, "fiche/versions/tablexp", "objet de type environment"),
    list("data.frame profond execution/session/z/a/b", function(y) { y$execution$session$z <- list(a = list(b = data.frame(q = 1))); y }, "execution/session/z/a/b", "liste de classe data.frame"),
    list("matrice sur fiche$plateforme[[1]]", function(y) { y$fiche$plateforme[[1L]] <- matrix("a", 1L, 1L); y }, "fiche/plateforme/sysname", "attribut(s) dim"),
    list("matrice sur execution$duree_secondes", function(y) { y$execution$duree_secondes <- matrix(1, 1L, 1L); y }, "execution/duree_secondes", "attribut(s) dim"))
  for (c_ in cas) {
    verifier(sprintf("#141 : %s : ecrire_rapport() refuse type_non_canonique, chemin %s cité (details$role), une ligne, UTF-8", c_[[1L]], c_[[3L]]), {
      r <- attrape(ecrire_rapport(c_[[2L]](x1)))
      if (!inherits(r, "refus_tablexp")) sprintf("condition ou rendu : %s", class(r)[1L])
      else une_ligne_utf8(r, controle_refus(r, "type_non_canonique", list(role = c_[[3L]]),
                                            c(sprintf("Rôle « %s » : ", c_[[3L]]), c_[[4L]])))
    })
  }
  verifier("#141 : objet intact : aucun refus, octets inchangés (identical à o1) ; execution, versions et plateforme d'origine admis", {
    identical(ecrire_rapport(x1), o1) && is.list(x1$execution) && inherits(x1$execution$debut, "POSIXct")
  })
  verifier("#141 : entrée de classe tbl_df et d'attribut quelconque (etapes/donnees/resultat/lignes_conservees, copie de l'entrée, hors forme canonique) : rapport rendu sans refus", {
    j <- JEU; class(j) <- c("tbl_df", "tbl", "data.frame"); attr(j, "simulation") <- list(a = 1)
    y <- construire_table(j, ROLES, PLANS$R1)
    r <- attrape(ecrire_rapport(y))
    if (inherits(r, "error")) conditionMessage(r) else is.raw(r) && inherits(y$etapes$donnees$resultat$lignes_conservees, "tbl_df")
  })
  # #294 (ADR 0012, seconde annotation du 16/11/2026, (b), « exception ancrée ») :
  # lignes_conservees, copie de l'entrée hors empreinte et hors forme canonique,
  # rapprochée de numeros_conserves et de fiche/roles (périmètre de l'empreinte).
  # Refus objet_modifie, chemin cité (details$chemin) ; valeurs calculées à la
  # main (3 000 lignes, 7 colonnes de rôle, jeu du test). Les trois écarts de
  # l'issue sont mesurés sur R1 : JEU[1:5, 1:2], "x", classe « k ».
  LC <- "etapes/donnees/resultat/lignes_conservees"
  lc1 <- x1$etapes$donnees$resultat$lignes_conservees
  avec_lc <- function(v) { y <- x1; y$etapes$donnees$resultat["lignes_conservees"] <- list(v); y }
  classe_k <- function(o) { class(o) <- "k"; o }
  M1 <- "n'est pas un data.frame (liste de classe data.frame) ; valeur lue : "
  cas_294 <- list(
    list("JEU[1:5, 1:2]", function() JEU[1:5, 1:2], list(lu = 5L, attendu = 3000L),
         "compte 5 ligne(s) au lieu de 3000, longueur de etapes/donnees/resultat/numeros_conserves"),
    list("\"x\"", function() "x", list(lu = "character", attendu = "data.frame"),
         paste0(M1, "\"x\" (character)")),
    list("classe « k » sur la liste", function() classe_k(unclass(lc1)), list(lu = "k", attendu = "data.frame"),
         paste0(M1, "objet de type list, de classe k")),
    list("NULL (élément présent)", function() NULL, list(lu = "NULL", attendu = "data.frame"),
         paste0(M1, "NULL")),
    list("liste sans classe data.frame", function() as.list(lc1), list(lu = "list", attendu = "data.frame"),
         paste0(M1, "objet de type list, de classe list")),
    list("vecteur de classe data.frame", function() structure(letters, class = "data.frame"),
         list(lu = "data.frame", attendu = "data.frame"), paste0(M1, "objet de type character, de classe data.frame")),
    list("1 ligne de moins", function() lc1[-1L, ], list(lu = 2999L, attendu = 3000L),
         "compte 2999 ligne(s) au lieu de 3000"),
    list("0 ligne", function() lc1[0L, ], list(lu = 0L, attendu = 3000L), "compte 0 ligne(s) au lieu de 3000"),
    list("row.names compacts c(NA, NA) : nombre de lignes illisible", function() { v <- lc1; attr(v, "row.names") <- c(NA_integer_, NA_integer_); v },
         list(lu = NA_integer_, attendu = 3000L), "compte NA ligne(s) au lieu de 3000, longueur de etapes/donnees/resultat/numeros_conserves"),
    list("colonne sexe retirée", function() lc1[, names(lc1) != "sexe"], list(colonnes = "sexe"),
         "ne porte pas la ou les colonne(s) « sexe », déclarée(s) par fiche/roles"),
    list("colonnes id_contrat et date_sortie retirées", function() lc1[, !(names(lc1) %in% c("id_contrat", "date_sortie"))],
         list(colonnes = c("id_contrat", "date_sortie")),
         "ne porte pas la ou les colonne(s) « id_contrat », « date_sortie », déclarée(s) par fiche/roles"),
    list("colonne renommée", function() { v <- lc1; names(v)[3L] <- "genre"; v }, list(colonnes = "sexe"),
         "colonne(s) « sexe »"),
    list("aucune colonne, 3 000 lignes", function() lc1[, character(0)], list(colonnes = names(lc1)),
         "ne porte pas la ou les colonne(s) « id_contrat », « id_tete », « sexe »"))
  for (c_ in cas_294) {
    verifier(sprintf("#294 : lignes_conservees %s : ecrire_rapport() refuse objet_modifie, chemin cité, une ligne, UTF-8", c_[[1L]]), {
      r <- attrape(ecrire_rapport(avec_lc(c_[[2L]]())))
      if (!inherits(r, "refus_tablexp")) sprintf("condition ou rendu : %s", class(r)[1L])
      else une_ligne_utf8(r, controle_refus(r, "objet_modifie", c(list(chemin = LC), c_[[3L]]),
                                            c(paste("Rapport figé : objet modifié après sa construction :", LC,
                                                    "(copie de l'entrée, hors de l'empreinte du résultat)"), c_[[4L]],
                                              "Le rapport ne restitue un objet que tel que construire_table() l'a rendu.")))
    })
  }
  verifier("#294 : message d'une valeur de classe d'encodage bytes ou d'un nom de colonne bytes : refus objet_modifie (pas une erreur R), classe ou colonne citée sous le repère", {
    b <- as.list(lc1); class(b) <- CLASSE_BYTES
    n <- lc1[, names(lc1) != "sexe"]; names(n)[1L] <- CLASSE_BYTES
    r1 <- attrape(ecrire_rapport(avec_lc(b))); r2 <- attrape(ecrire_rapport(avec_lc(n)))
    if (!inherits(r1, "refus_tablexp") || !inherits(r2, "refus_tablexp")) return("refus attendus")
    ok <- une_ligne_utf8(r1, controle_refus(r1, "objet_modifie", list(chemin = LC), paste0(M1, "objet de type list, de classe <chaîne d'encodage bytes>")))
    if (!isTRUE(ok)) ok
    else une_ligne_utf8(r2, controle_refus(r2, "objet_modifie", list(chemin = LC), "colonne(s) « id_contrat », « sexe »"))
  })
  verifier("#294 : lignes_conservees admise sans refus, rendue : tbl_df et attribut quelconque ajoutés à l'objet construit (même empreinte), classe « k » devant data.frame, colonne hors rôle ajoutée, noms de lignes quelconques", {
    j <- lc1; class(j) <- c("tbl_df", "tbl", "data.frame"); attr(j, "simulation") <- list(a = 1); attr(j, "z") <- "z"
    k <- lc1; class(k) <- c("k", "data.frame")
    h <- lc1; h$autre <- seq_len(nrow(h))
    r <- lc1; rownames(r) <- paste0("l", seq_len(nrow(r)))
    e <- character(0)
    for (cas in list(list("tbl_df", j), list("classe k", k), list("colonne hors rôle", h), list("noms de lignes", r))) {
      o <- attrape(ecrire_rapport(avec_lc(cas[[2L]])))
      if (!is.raw(o)) e <- c(e, sprintf("%s : %s", cas[[1L]], if (inherits(o, "error")) conditionMessage(o) else "pas de rendu"))
    }
    if (length(e)) e else TRUE
  })
  # Absence (décision du mainteneur du 17/11/2026, M522) : refusée, distincte de
  # l'élément présent de valeur NULL (cas « NULL » ci-dessus).
  verifier("#294 : lignes_conservees absente de l'objet, numeros_conserves présent (3 000 numéros) : refus objet_modifie, chemin cité, texte exact, une ligne, UTF-8", {
    y <- x1; y$etapes$donnees$resultat$lignes_conservees <- NULL
    r <- attrape(ecrire_rapport(y))
    if (!inherits(r, "refus_tablexp")) sprintf("condition ou rendu : %s", class(r)[1L])
    else une_ligne_utf8(r, controle_refus(r, "objet_modifie", list(chemin = LC, lu = "absente", attendu = "data.frame"),
      paste("Rapport figé : objet modifié après sa construction :", LC,
            "(copie de l'entrée, hors de l'empreinte du résultat) est absente, alors que",
            "etapes/donnees/resultat/numeros_conserves établit 3000 ligne(s) conservée(s). Le rapport ne restitue un objet",
            "que tel que construire_table() l'a rendu.")))
  })
  verifier("#294 : textes exacts des refus de valeur non data.frame (\"x\") et de colonne manquante (sexe)", {
    r1 <- attrape(ecrire_rapport(avec_lc("x"))); r2 <- attrape(ecrire_rapport(avec_lc(lc1[, names(lc1) != "sexe"])))
    if (!inherits(r1, "refus_tablexp") || !inherits(r2, "refus_tablexp")) return("refus attendus")
    ok <- controle_refus(r1, "objet_modifie", NULL,
      paste("Rapport figé : objet modifié après sa construction :", LC,
            "(copie de l'entrée, hors de l'empreinte du résultat) n'est pas un data.frame (liste de classe data.frame) ;",
            "valeur lue : \"x\" (character). Le rapport ne restitue un objet que tel que construire_table() l'a rendu."))
    if (!isTRUE(ok)) ok
    else controle_refus(r2, "objet_modifie", NULL,
      paste("Rapport figé : objet modifié après sa construction :", LC,
            "(copie de l'entrée, hors de l'empreinte du résultat) ne porte pas la ou les colonne(s) « sexe », déclarée(s) par",
            "fiche/roles. Le rapport ne restitue un objet que tel que construire_table() l'a rendu."))
  })
  # Classe de l'entrée à méthodes S3 (admise par M499 (a)) : le contrôle et le
  # rendu lisent la structure sans dispatch (.row_names_info(), attr()), les
  # méthodes dim(), names(), length(), [[ et $ ne sont jamais appelées (elles
  # mentent ou lèvent une erreur : un appel ferait échouer le test) ; méthodes définies dans
  # globalenv() (trouvées par le dispatch) puis retirées.
  verifier("#294 : lignes_conservees de classe « k » à méthodes dim(), names(), length(), [[ et $ (qui mentent ou lèvent une erreur) : rendue, octets identiques à o1 (structure lue sans dispatch) ; moins de lignes que numeros_conserves : refus objet_modifie", {
    m <- list(dim.k = function(x) c(5L, 2L), names.k = function(x) c("a", "b"), length.k = function(x) stop("length.k appelée"),
              `[[.k` = function(x, i, ...) stop("[[.k appelée"), `$.k` = function(x, name) stop("$.k appelée"))
    for (n in names(m)) assign(n, m[[n]], envir = globalenv())
    tryCatch({
      k <- lc1; class(k) <- c("k", "data.frame")
      k2 <- lc1[-1L, ]; class(k2) <- c("k", "data.frame")
      o <- attrape(ecrire_rapport(avec_lc(k))); r <- attrape(ecrire_rapport(avec_lc(k2)))
      if (!is.raw(o)) sprintf("classe k : %s", if (inherits(o, "error")) conditionMessage(o) else class(o)[1L])
      else if (!identical(o, o1)) "classe k : octets différents de o1"
      else if (!inherits(r, "refus_tablexp")) sprintf("classe k, 2999 lignes : %s", class(r)[1L])
      else controle_refus(r, "objet_modifie", list(chemin = LC, lu = 2999L, attendu = 3000L), "compte 2999 ligne(s) au lieu de 3000")
    }, finally = rm(list = names(m), envir = globalenv()))
  })
  verifier("#141 : execution absent ou de forme libre (liste simple de chaînes et de nombres, comme U3) : rendu identique à o1", {
    y <- x1; y$execution <- NULL
    z <- x1; z$execution <- list(debut = "autre", duree_secondes = -1)
    identical(ecrire_rapport(y), o1) && identical(ecrire_rapport(z), o1)
  })
  # #297 (M520 ; ADR 0012, seconde annotation du 16/11/2026, point (d) 1) :
  # admission documentée. Le contrôle 5 garantit la fidélité de la restitution,
  # non l'authenticité ; rien d'execution n'est restitué ni ancré sur le
  # périmètre de l'empreinte. Ni la présence ni la structure d'execution ne sont
  # exigées : un non-liste (chaîne, entiers, liste vide, liste à champ inconnu)
  # est rendu, octets identiques à o1. Seules la forme canonique (ni classe, ni
  # attribut autre que names) et l'exception du POSIXct nu sous le nom debut sont
  # contrôlées. Valeurs mesurées sous C et C.UTF-8 (o1 : 146 052 octets).
  verifier("#297 : execution remplacé par \"abc\", 1:3, list() ou list(z = 1) (non-liste ou liste sans les champs attendus) : rapport rendu, octets identiques à o1 (admission documentée)", {
    e <- character(0)
    for (v in list("abc", 1:3, list(), list(z = 1))) {
      y <- x1; y$execution <- v
      r <- attrape(ecrire_rapport(y))
      if (!identical(r, o1)) e <- c(e, sprintf("execution = %s : %s", paste(deparse(v), collapse = ""),
                                               if (is.raw(r)) "octets différents de o1" else if (inherits(r, "error")) conditionMessage(r) else class(r)[1L]))
    }
    if (length(e)) e else TRUE
  })
  verifier("#297 : contre-épreuves, frontière de forme inchangée : execution de classe k, d'attribut z ou facteur : refus type_non_canonique, rôle execution ; unname(execution) : refus type_non_canonique, rôle execution/[1] (l'exception du POSIXct nu est liée au nom debut)", {
    cas <- list(list("chaîne de classe k", structure("abc", class = "k"), "execution"),
                list("chaîne d'attribut z", structure("abc", z = 1), "execution"),
                list("facteur", factor("abc"), "execution"),
                list("liste sans noms", unname(x1$execution), "execution/[1]"))
    e <- character(0)
    for (c_ in cas) {
      y <- x1; y$execution <- c_[[2L]]
      r <- attrape(ecrire_rapport(y))
      if (!inherits(r, "refus_tablexp")) e <- c(e, sprintf("%s : %s", c_[[1L]], if (is.raw(r)) "rendu sans refus" else class(r)[1L]))
      else {
        v <- controle_refus(r, "type_non_canonique", list(role = c_[[3L]]), sprintf("Rôle « %s » : ", c_[[3L]]))
        if (!isTRUE(v)) e <- c(e, paste0(c_[[1L]], " : ", v))
      }
    }
    if (length(e)) e else TRUE
  })
  # #302 (M520 ; ADR 0012, seconde annotation du 16/11/2026, point (d) 2) :
  # admission documentée. Un nom vide, NA, en double ou réservé ("[2]") dans un
  # sous-arbre hors empreinte (fiche/versions, fiche/plateforme) est une forme
  # canonique de la grammaire 1 (ADR 0011, troisième annotation du 19/10/2026,
  # (f) 2) : écrit [i], le nom étant porté par @noms, comme à l'écriture de la
  # fiche. Le rapport le restitue sans refus, de façon injective (vide, NA sans
  # guillemets, "NA" entre guillemets, trois documents distincts). Le contrôle 5
  # garantit la fidélité, non l'authenticité. Contre-épreuve : un nom bytes
  # reste refusé (chaine_codage_bytes) ; la classe k reste refusée (#141, plus
  # haut). Valeurs mesurées sous C et C.UTF-8 (o1 : 146 052 octets ; nom 2
  # "", NA, "NA" : 146 053, 146 043, 146 054 octets ; le volet du rejeu, ligne
  # 10 du bilan, relève de #305).
  nom_k <- function(o, k, v) { n <- names(o); n[k] <- v; names(o) <- n; o }
  ligne_tr <- function(chemin, type, longueur, valeurs)
    paste0("<tr><td>", chemin, "</td><td>", type, "</td><td>", longueur, "</td><td>", paste(valeurs, collapse = "<br>"), "</td></tr>")
  guil <- function(s) paste0("&quot;", html(s), "&quot;")
  verifier("#302 : fiche/versions, nom 2 \"\", NA ou \"NA\" : rapport rendu sans refus, ligne @noms (\"\" entre guillemets, NA sans, \"NA\" entre guillemets) et chemin de l'élément 2 (fiche/versions/[2], [2], NA) ; trois documents deux à deux différents et différents de o1", {
    v2 <- x1$fiche$versions[[2L]]; n1 <- names(x1$fiche$versions)[1L]
    cas <- list(list("\"\"", "", "&quot;&quot;", "[2]"),
                list("NA", NA_character_, "NA", "[2]"),
                list("\"NA\"", "NA", "&quot;NA&quot;", "NA"))
    e <- character(0); o_ <- list()
    for (c_ in cas) {
      y <- x1; y$fiche$versions <- nom_k(y$fiche$versions, 2L, c_[[2L]])
      o <- attrape(ecrire_rapport(y))
      if (!is.raw(o)) { e <- c(e, sprintf("nom 2 %s : %s", c_[[1L]], if (inherits(o, "error")) conditionMessage(o) else class(o)[1L])); next }
      o_[[length(o_) + 1L]] <- o
      l <- lignes_de(o)
      if (!ligne_tr("fiche/versions/@noms", "character", 2L, c(guil(n1), c_[[3L]])) %in% l) e <- c(e, sprintf("nom 2 %s : ligne @noms", c_[[1L]]))
      if (!ligne_tr(paste0("fiche/versions/", c_[[4L]]), "character", 1L, guil(v2)) %in% l) e <- c(e, sprintf("nom 2 %s : ligne de l'élément 2", c_[[1L]]))
      if (any(startsWith(l, "<tr><td>fiche/versions/R</td>"))) e <- c(e, sprintf("nom 2 %s : ligne fiche/versions/R encore présente", c_[[1L]]))
    }
    if (length(e)) return(e)
    if (identical(o_[[1L]], o_[[2L]]) || identical(o_[[1L]], o_[[3L]]) || identical(o_[[2L]], o_[[3L]])) "deux documents identiques"
    else if (any(vapply(o_, identical, NA, o1))) "un document identique à o1"
    else TRUE
  })
  verifier("#302 : fiche/versions, nom 2 \"[2]\" (réservé) ou nom 2 égal au nom 1 (doublon) : rapport rendu sans refus, éléments aux chemins [1], [2] ou [2] selon la grammaire 1, noms portés par @noms", {
    v1 <- x1$fiche$versions[[1L]]; v2 <- x1$fiche$versions[[2L]]; n1 <- names(x1$fiche$versions)[1L]
    y1 <- x1; y1$fiche$versions <- nom_k(y1$fiche$versions, 2L, "[2]")
    y2 <- x1; y2$fiche$versions <- nom_k(y2$fiche$versions, 2L, n1)
    o1_ <- attrape(ecrire_rapport(y1)); o2_ <- attrape(ecrire_rapport(y2))
    if (!is.raw(o1_) || !is.raw(o2_)) return(sprintf("rendu attendu : %s, %s", class(o1_)[1L], class(o2_)[1L]))
    l1 <- lignes_de(o1_); l2 <- lignes_de(o2_)
    if (!ligne_tr("fiche/versions/@noms", "character", 2L, c(guil(n1), "&quot;[2]&quot;")) %in% l1 ||
        !ligne_tr("fiche/versions/[2]", "character", 1L, guil(v2)) %in% l1) "nom \"[2]\" : lignes @noms ou [2]"
    else if (!ligne_tr("fiche/versions/@noms", "character", 2L, c(guil(n1), guil(n1))) %in% l2 ||
             !ligne_tr("fiche/versions/[1]", "character", 1L, guil(v1)) %in% l2 ||
             !ligne_tr("fiche/versions/[2]", "character", 1L, guil(v2)) %in% l2) "doublon : lignes @noms, [1] ou [2]"
    else TRUE
  })
  verifier("#302 : fiche/plateforme, nom 1 NA : rapport rendu sans refus, @noms avec NA sans guillemets, élément 1 au chemin fiche/plateforme/[1]", {
    p <- x1$fiche$plateforme
    y <- x1; y$fiche$plateforme <- nom_k(y$fiche$plateforme, 1L, NA_character_)
    o <- attrape(ecrire_rapport(y))
    if (!is.raw(o)) return(sprintf("rendu attendu : %s", class(o)[1L]))
    l <- lignes_de(o)
    if (!ligne_tr("fiche/plateforme/@noms", "character", length(p), c("NA", guil(names(p)[-1L]))) %in% l) "ligne @noms"
    else if (!ligne_tr("fiche/plateforme/[1]", "character", 1L, guil(p[[1L]])) %in% l) "ligne de l'élément 1"
    else if (any(startsWith(l, paste0("<tr><td>fiche/plateforme/", names(p)[1L], "</td>")))) "ligne du nom d'origine encore présente"
    else TRUE
  })
  verifier("#302 : contre-épreuve, nom 2 d'encodage bytes dans fiche/versions (ou nom 1 dans fiche/plateforme) : refus chaine_codage_bytes, rôle fiche/versions/@noms (ou fiche/plateforme/@noms), une ligne, UTF-8", {
    y1 <- x1; y1$fiche$versions <- nom_k(y1$fiche$versions, 2L, CLASSE_BYTES)
    y2 <- x1; y2$fiche$plateforme <- nom_k(y2$fiche$plateforme, 1L, CLASSE_BYTES)
    r1 <- attrape(ecrire_rapport(y1)); r2 <- attrape(ecrire_rapport(y2))
    if (!inherits(r1, "refus_tablexp") || !inherits(r2, "refus_tablexp")) return("refus attendus")
    ok <- une_ligne_utf8(r1, controle_refus(r1, "chaine_codage_bytes", list(role = "fiche/versions/@noms"), "Rôle « fiche/versions/@noms » : "))
    if (!isTRUE(ok)) ok
    else une_ligne_utf8(r2, controle_refus(r2, "chaine_codage_bytes", list(role = "fiche/plateforme/@noms"), "Rôle « fiche/plateforme/@noms » : "))
  })
  verifier("#302 : forme canonique au sens de l'écrivain : lire_fiche(ecrire_fiche(f)) identique à f pour un nom 2 de fiche$versions \"\", NA, \"NA\" ou égal au nom 1 ; texte écrit : ligne versions/@noms puis versions/[2] (NA sans guillemets)", {
    n1 <- names(x1$fiche$versions)[1L]
    e <- character(0)
    for (c_ in list(list("\"\"", ""), list("NA", NA_character_), list("\"NA\"", "NA"), list("doublon", n1))) {
      f <- x1$fiche; f$versions <- nom_k(f$versions, 2L, c_[[2L]])
      g <- attrape(lire_fiche(ecrire_fiche(f)))
      if (!identical(g, f)) e <- c(e, sprintf("nom 2 %s : aller-retour %s", c_[[1L]], if (inherits(g, "error")) conditionMessage(g) else "différent"))
    }
    f <- x1$fiche; f$versions <- nom_k(f$versions, 2L, NA_character_)
    t <- lignes_de(ecrire_fiche(f)); t <- t[startsWith(t, "versions/")]
    if (length(e)) e
    else if (!identical(t[1L], paste0("versions/@noms\tcharacter\t2\t\"", n1, "\"\tNA"))) sprintf("ligne @noms : %s", t[1L])
    else if (!"versions/[2]" %in% sub("\t.*$", "", t)) "ligne versions/[2] absente"
    else TRUE
  })
  # Reprise unique de #141. execution : forme seule, aucun contrôle de codage (ses
  # valeurs et ses noms ne sont jamais rendus) ; fiche/* : codage contrôlé,
  # refus inchangés (mesurés sur l'état antérieur, sous C et C.UTF-8).
  non_ascii_inconnu <- rawToChar(as.raw(c(0xc3, 0xa9)))
  verifier("#141 : chaîne bytes, ou non ASCII sans codage déclaré, ou nom bytes dans execution/session (objet intact par ailleurs) : rendu, octets identiques à o1", {
    a <- function(f) { y <- x1; y$execution$session <- f(y$execution$session); identical(attrape(ecrire_rapport(y)), o1) }
    nom_bytes <- function(l) { n <- names(l); n[1L] <- CLASSE_BYTES; names(l) <- n; l }
    a(function(l) { l$systeme <- CLASSE_BYTES; l }) && a(function(l) { l$systeme <- non_ascii_inconnu; l }) && a(nom_bytes)
  })
  # Réserve R1 de l'audit de #141 : un nom bytes au premier niveau d'execution
  # (hors forme : ses noms ne sont jamais rendus) ne désactive pas l'exception du
  # POSIXct nu de execution/debut ; le rapport est rendu, octets identiques à o1.
  # Contre-épreuve : un attribut tzone sur debut reste refusé, l'exception étant
  # bornée au POSIXct nu.
  verifier("#141, réserve R1 : nom bytes au premier niveau d'execution (autre que debut, quelle que soit sa position) : rendu, octets identiques à o1 ; avec attribut tzone sur debut : refus type_non_canonique, rôle execution/debut", {
    nb <- function(k) { y <- x1; n <- attr(y$execution, "names", exact = TRUE); n[k] <- CLASSE_BYTES; attr(y$execution, "names") <- n; y }
    e <- character(0)
    for (k in seq_along(x1$execution)[names(x1$execution) != "debut"]) {
      r <- attrape(ecrire_rapport(nb(k)))
      if (!identical(r, o1)) e <- c(e, sprintf("nom bytes en position %d : %s", k, if (is.raw(r)) "octets différents de o1" else conditionMessage(r)))
    }
    y <- nb(which(names(x1$execution) != "debut")[1L]); attr(y$execution$debut, "tzone") <- "UTC"
    r <- attrape(ecrire_rapport(y))
    if (length(e)) e
    else if (!inherits(r, "refus_tablexp") || !identical(r$motif, "type_non_canonique") || !identical(r$details$role, "execution/debut")) "tzone sur debut : refus type_non_canonique, rôle execution/debut attendu"
    else TRUE
  })
  verifier("#141 : même chaîne bytes dans fiche/plateforme : refus chaine_codage_bytes, rôle fiche/plateforme/sysname (inchangé) ; non ASCII sans codage déclaré : chaine_codage_indetermine hors locale UTF-8 ou latin-1, rendu sinon (inchangé)", {
    y <- x1; y$fiche$plateforme$sysname <- CLASSE_BYTES
    r1 <- attrape(ecrire_rapport(y))
    z <- x1; z$fiche$plateforme$sysname <- non_ascii_inconnu
    r2 <- attrape(ecrire_rapport(z))
    li <- l10n_info()
    if (!inherits(r1, "refus_tablexp") || !identical(r1$motif, "chaine_codage_bytes") || !identical(r1$details$role, "fiche/plateforme/sysname")) "bytes : motif ou rôle"
    else if (isTRUE(li[["UTF-8"]]) || isTRUE(li[["Latin-1"]])) { if (is.raw(r2)) TRUE else "non ASCII inconnu rendu attendu" }
    else if (inherits(r2, "refus_tablexp") && identical(r2$motif, "chaine_codage_indetermine")) TRUE else "non ASCII inconnu : refus attendu"
  })
  verifier("#141 : Date nue admise (règle de l'écrivain unique) : sur fiche/versions rendue avec son type Date, sur execution rendue sans effet sur les octets", {
    y <- x1; y$fiche$versions[[1L]] <- as.Date("2026-01-02")
    z <- x1; z$execution$session$locale <- as.Date("2026-01-02")
    l <- lignes_de(attrape(ecrire_rapport(y)))
    any(startsWith(l, "<tr><td>fiche/versions/tablexp</td><td>Date</td>")) && identical(attrape(ecrire_rapport(z)), o1)
  })
  verifier("#141 : ecrire_fiche() d'une liste de classe k sur fiche$versions : serialisation_impossible (règle de l'écrivain, inchangée) ; texte_objet(canonique = FALSE) admet un data.frame, canonique = TRUE le refuse", {
    fb <- x1$fiche; fb$versions <- avec_classe(fb$versions)
    r1 <- attrape(ecrire_fiche(fb))
    a <- attrape(tablexp:::texte_objet(list(d = data.frame(a = 1)), "t", character(0)))
    b <- attrape(tablexp:::texte_objet(list(d = data.frame(a = 1)), "t", character(0), canonique = TRUE))
    if (!inherits(r1, "refus_tablexp") || !identical(r1$motif, "serialisation_impossible")) "ecrire_fiche : motif"
    else if (!is.raw(a)) "texte_objet(data.frame) refusé en forme libre"
    else if (!inherits(b, "refus_tablexp") || !identical(b$motif, "type_non_canonique") || !identical(b$details$role, "d")) "canonique = TRUE : motif ou rôle"
    else TRUE
  })
})

# --- #301 : contrôle 5, forme d'execution déclarée et règle des ancêtres ------
#
# N1 (valeur calculée à la main) : FORME_EXECUTION, déclarée à côté
# d'informations_execution(), décrit la forme produite (champs feuilles dans
# l'ordre, classes) ; le contrôle 5 en lit l'exception du POSIXct nu. Contre-
# épreuves : un champ produit ajouté, une classe changée ou une ligne retirée de
# la constante sont détectés ; une constante qui ne déclare plus debut en
# POSIXct fait refuser l'execution produite (la constante est bien lue).
# N4, critère (3) amendé par M520 (variante (A) ; ADR 0012, seconde annotation
# du 16/11/2026, (c)) : appel direct de controler_forme_hors_resultat() ; un
# ancêtre de classe « bytes » (fiche, fiche/empreintes, racine) est traversé
# comme un ancêtre de classe « k » et le sous-arbre fautif est refusé
# type_non_canonique, rôle = son chemin ; sans défaut dessous, TRUE. Sur le code
# antérieur (1e548c5), l'ancêtre bytes faisait sauter le sous-arbre (TRUE).
local({
  attrape <- function(expr) tryCatch(expr, error = function(e) e)
  forme <- tryCatch(tablexp:::FORME_EXECUTION, error = function(e) NULL)
  cfh <- tablexp:::controler_forme_hors_resultat
  # Champs feuilles d'une liste sans classe (chemin joint par /, classe jointe par /).
  feuilles <- function(v, pref = character(0)) {
    if (is.list(v) && is.null(attr(v, "class", exact = TRUE)))
      return(do.call(rbind, c(list(data.frame(champ = character(0), classe = character(0))),
                              lapply(names(v), function(n) feuilles(v[[n]], c(pref, n))))))
    data.frame(champ = paste(pref, collapse = "/"), classe = paste(class(v), collapse = "/"))
  }
  ecarts <- function(e, f) {
    p <- feuilles(e)
    r <- character(0)
    if (!identical(p$champ, unique(f$champ)))
      r <- c(r, sprintf("champs produits %s, déclarés %s", paste(p$champ, collapse = ","), paste(unique(f$champ), collapse = ",")))
    for (i in seq_len(nrow(p)))
      if (!p$classe[i] %in% f$classe[f$champ == p$champ[i]]) r <- c(r, sprintf("%s de classe %s non déclarée", p$champ[i], p$classe[i]))
    r
  }
  e <- tablexp:::informations_execution(Sys.time())
  e_null <- e; e_null$session["systeme"] <- list(NULL)
  verifier("#301, N1 : FORME_EXECUTION décrit la forme produite par informations_execution(Sys.time()) (champs feuilles dans l'ordre, classes ; session/systeme character ou NULL) ; le contrôle 5 admet l'execution produite, systeme NULL compris", {
    r <- if (is.null(forme)) "FORME_EXECUTION absente" else c(ecarts(e, forme), ecarts(e_null, forme))
    if (length(r)) r
    else if (!identical(forme$champ[forme$classe == "POSIXct/POSIXt"], "debut")) "debut seul déclaré POSIXct attendu"
    else isTRUE(cfh(list(execution = e))) && isTRUE(cfh(list(execution = e_null)))
  })
  verifier("#301, N1 : contre-épreuves : champ ajouté sans déclaration, classe changée, ligne retirée de la constante : écart détecté ; constante sans debut en POSIXct : execution produite refusée type_non_canonique, rôle execution/debut", {
    e_z <- e; e_z$session$z <- 1
    e_cl <- e; e_cl$duree_secondes <- 1L
    f_moins <- forme[forme$champ != "session/locale", ]
    f_debut <- forme; f_debut$classe[f_debut$champ == "debut"] <- "numeric"
    ns <- asNamespace("tablexp")
    utils::assignInNamespace("FORME_EXECUTION", f_debut, ns)
    r <- tryCatch(attrape(cfh(list(execution = e))), finally = utils::assignInNamespace("FORME_EXECUTION", forme, ns))
    if (!length(ecarts(e_z, forme)) || !length(ecarts(e_cl, forme)) || !length(ecarts(e, f_moins))) "écart non détecté"
    else if (!identical(tablexp:::FORME_EXECUTION, forme)) "constante non restaurée"
    else if (!inherits(r, "refus_tablexp") || !identical(r$motif, "type_non_canonique") || !identical(r$details$role, "execution/debut"))
      "constante sans debut POSIXct : refus type_non_canonique, rôle execution/debut attendu"
    else TRUE
  })
  avec_classe <- function(o, cl) { class(o) <- cl; o }
  u <- unclass(x1)
  cas <- list(
    list("fiche de classe k, fiche/versions de classe k", function(y, cl) { y$fiche$versions <- avec_classe(y$fiche$versions, "k"); y$fiche <- avec_classe(y$fiche, cl); y }, "fiche/versions"),
    list("fiche/empreintes de classe k, fiche/empreintes/code d'attribut z", function(y, cl) { attr(y$fiche$empreintes$code, "z") <- 1; y$fiche$empreintes <- avec_classe(y$fiche$empreintes, cl); y }, "fiche/empreintes/code"),
    list("racine de classe k, fiche/versions de classe k", function(y, cl) { y$fiche$versions <- avec_classe(y$fiche$versions, "k"); avec_classe(y, cl) }, "fiche/versions"),
    list("racine de classe k, execution de classe k", function(y, cl) { y$execution <- avec_classe(y$execution, "k"); avec_classe(y, cl) }, "execution"),
    list("fiche de classe k, sous-arbres intacts", function(y, cl) { y$fiche <- avec_classe(y$fiche, cl); y }, NA),
    list("fiche/empreintes de classe k, sous-arbres intacts", function(y, cl) { y$fiche$empreintes <- avec_classe(y$fiche$empreintes, cl); y }, NA),
    list("racine de classe k, sous-arbres intacts", function(y, cl) avec_classe(y, cl), NA))
  for (c_ in cas) {
    verifier(sprintf("#301, N4 : appel direct, %s, et même ancêtre de classe bytes : %s", c_[[1L]],
                     if (is.na(c_[[3L]])) "TRUE dans les deux cas" else sprintf("refus type_non_canonique, rôle %s, dans les deux cas", c_[[3L]])), {
      r <- lapply(list(k = "k", bytes = CLASSE_BYTES), function(cl) attrape(cfh(c_[[2L]](u, cl))))
      ok <- vapply(r, function(z) if (is.na(c_[[3L]])) isTRUE(z)
                   else inherits(z, "refus_tablexp") && identical(z$module, "rapport") && identical(z$motif, "type_non_canonique") &&
                     identical(z$details$role, c_[[3L]]), NA)
      if (all(ok)) TRUE
      else sprintf("ancêtre de classe %s : %s", names(r)[!ok],
                   vapply(r[!ok], function(z) if (inherits(z, "condition")) conditionMessage(z) else "TRUE", ""))
    })
  }
  verifier("#301, N4 : par ecrire_rapport(), un ancêtre de classe bytes (fiche, fiche/empreintes) reste refusé objet_modifie par le contrôle 3, sous-arbre fautif ou non (motif inchangé)", {
    r <- list(attrape(ecrire_rapport(structure(cas[[1L]][[2L]](u, CLASSE_BYTES), class = "construction"))),
              attrape(ecrire_rapport(structure(cas[[2L]][[2L]](u, CLASSE_BYTES), class = "construction"))),
              attrape(ecrire_rapport(structure(cas[[5L]][[2L]](u, CLASSE_BYTES), class = "construction"))))
    all(vapply(r, function(z) inherits(z, "refus_tablexp") && identical(z$motif, "objet_modifie"), NA))
  })
})

# --- U11, U12 : ressources, balises, attributs, entités (valeur calculée à la main) ---

BALISES <- c("!DOCTYPE", "html", "head", "meta", "title", "style", "body", "h1", "h2", "nav", "ol", "ul", "li", "a",
             "section", "p", "table", "caption", "thead", "tbody", "tr", "th", "td", "code", "br")
verifier("U11 : aucune ressource externe ; chaque href de forme #[a-z_]+ et de cible id existante", {
  e <- character(0)
  for (id in names(O)) {
    s <- texte_de(O[[id]])
    for (m in c("<link", "<script", "<img", "<iframe", "<object", "<embed", "@import", "url(", "src=", "://", "@font-face"))
      if (grepl(m, s, fixed = TRUE)) e <- c(e, sprintf("%s : « %s »", id, m))
    h <- regmatches(s, gregexpr("href=\"[^\"]*\"", s))[[1L]]
    cibles <- regmatches(s, gregexpr("id=\"[^\"]*\"", s))[[1L]]
    if (!length(h) || !all(grepl("^href=\"#[a-z_]+\"$", h))) e <- c(e, paste(id, ": href hors forme"))
    if (!all(sub("^href=\"#", "id=\"", h) %in% cibles)) e <- c(e, paste(id, ": href sans cible"))
  }
  if (length(e)) e else TRUE
})
verifier("U12 : chaque < ouvre une balise de la liste fermée (attributs lang, charset, id, href seuls) ; chaque & ouvre &amp; &lt; &gt; &quot;", {
  e <- character(0)
  # Ligne par ligne : regmatches() sur le document d'un seul tenant est
  # quadratique (indices de caractères UTF-8), mesuré à 56 s.
  compte <- function(l, motif, fixed = FALSE) sum(lengths(regmatches(l, gregexpr(motif, l, fixed = fixed))))
  for (id in names(L)) {
    s <- L[[id]]
    b <- unlist(regmatches(s, gregexpr("<[^>]*>", s)))
    if (compte(s, "<", TRUE) != length(b)) e <- c(e, paste(id, ": < hors balise"))
    noms <- sub("^</?([!A-Za-z0-9]+).*$", "\\1", b)
    if (!all(noms %in% BALISES)) e <- c(e, paste(id, ": balises", paste(unique(setdiff(noms, BALISES)), collapse = ", ")))
    attributs <- unlist(regmatches(b, gregexpr(" [a-z-]+=", b)))
    if (!all(attributs %in% c(" lang=", " charset=", " id=", " href="))) e <- c(e, paste(id, ": attribut hors liste"))
    if (compte(s, "&", TRUE) != compte(s, "&(amp|lt|gt|quot);")) e <- c(e, paste(id, ": & hors entité"))
  }
  if (length(e)) e else TRUE
})

# --- U13 : échappement d'une modalité et d'un nom de colonne <>&" --------------

verifier("U13 : segment aux modalités a<b et c&\"d\">, colonne seg<>&\"x : valeurs échappées, aucun a<b brut", {
  j <- JEU[1:600, ]
  j[["seg<>&\"x"]] <- rep(c("a<b", "c&\"d\">"), length.out = nrow(j))
  r <- c(ROLES, segment = "seg<>&\"x")
  p <- plan_forme(segmentation = "segment")
  s <- texte_de(ecrire_rapport(construire_table(j, r, p)))
  e <- character(0)
  for (m in c("&quot;a&lt;b&quot;", "&quot;c&amp;\\&quot;d\\&quot;&gt;&quot;", "&quot;seg&lt;&gt;&amp;\\&quot;x&quot;"))
    if (!grepl(m, s, fixed = TRUE)) e <- c(e, sprintf("absent : %s", m))
  if (grepl("a<b", s, fixed = TRUE)) e <- c(e, "a<b brut présent")
  if (length(e)) e else TRUE
})

# --- U14 à U17 : sections (valeur calculée à la main) ---------------------------

S <- tablexp:::SECTIONS_RAPPORT
verifier("U14 : <section id> de chaque section, une fois, dans l'ordre de SECTIONS_RAPPORT ; <nav> dans le même ordre", {
  e <- character(0)
  for (id in names(L)) {
    l <- L[[id]]
    sec <- sub("^<section id=\"([a-z_]+)\">$", "\\1", grep("^<section id=", l, value = TRUE))
    nav <- sub("^<li><a href=\"#([a-z_]+)\">.*$", "\\1", grep("^<li><a href=\"#", l, value = TRUE))
    if (!identical(sec, S$section)) e <- c(e, paste(id, ": sections"))
    if (!identical(nav, S$section)) e <- c(e, paste(id, ": nav"))
  }
  if (length(e)) e else TRUE
})
verifier("U15 : sections etape = ETAPES$etape (même ordre) ; aucune racine non_produite sous etapes/<e> du catalogue ; identifiants uniques ^[a-z_]+$ ; nature dans la liste fermée", {
  et <- tablexp:::ETAPES$etape
  np <- as.character(unlist(S$racines[S$nature == "non_produite"]))
  identical(S$etape[S$nature == "etape"], et) &&
    !any(vapply(et, function(e) any(np == paste0("etapes/", e) | startsWith(np, paste0("etapes/", e, "/"))), NA)) &&
    !anyDuplicated(S$section) && all(grepl("^[a-z_]+$", S$section)) &&
    all(S$nature %in% c("texte", "objet", "etape", "renvoi", "non_produite"))
})
verifier("U16 : couverture : chaque élément de l'objet (hors execution) couvert par exactement une racine, sur R1 à R6 et « donnees seule » ; racines fiche/* = ORDRE_CHAMPS_FICHE", {
  r <- unlist(S$racines)
  e <- character(0)
  for (id in names(X)) {
    x <- X[[id]]
    chemins <- c(setdiff(names(x), c("execution", "etapes", "fiche")), paste0("etapes/", names(x$etapes)),
                 paste0("fiche/", names(x$fiche)))
    n <- vapply(chemins, function(p) sum(r == p | startsWith(p, paste0(r, "/"))), 0L)
    if (any(n != 1L)) e <- c(e, sprintf("%s : %s", id, paste(chemins[n != 1L], collapse = ", ")))
  }
  f <- sub("^fiche/", "", grep("^fiche/", r, value = TRUE))
  if (!setequal(f, tablexp:::ORDRE_CHAMPS_FICHE) || anyDuplicated(f)) e <- c(e, "racines fiche/* différentes de ORDRE_CHAMPS_FICHE")
  if (length(e)) e else TRUE
})
verifier("U17 : « donnees seule » : « non demandée par le plan » dans etape_exposition, etape_brut et suffisance ; fiche/hypotheses_brut « absent de l'objet »", {
  l <- L$donnees_seule
  all(vapply(c("etape_exposition", "etape_brut", "suffisance"),
             function(id) any(grepl("non demandée par le plan", section_de(l, id), fixed = TRUE)), NA)) &&
    "<tr><td>fiche/hypotheses_brut</td><td></td><td></td><td>absent de l'objet</td></tr>" %in% section_de(l, "fiche_hypotheses") &&
    any(grepl("chemin etapes/exposition absent de l'objet", section_de(l, "etape_exposition"), fixed = TRUE))
})

# --- tables de colonnes : cellules égales aux valeurs de l'objet (identité exacte ; audit, reprise de #87) ---

# Pour chaque légende <caption><code>chemin</code>, les nrow lignes <tr> qui
# suivent <tbody>, découpées en cellules, comparées matrice contre matrice à
# l'écriture de chaque colonne de l'objet par l'écrivain, échappée.
verifier("tables de colonnes : chaque cellule égale à l'écriture échappée de la valeur de l'objet, même ligne et même colonne (data.frame des étapes et de la fiche)", {
  e <- character(0)
  n_tables <- 0L
  for (id in names(X)) {
    l <- L[[id]]
    k <- grep("^<caption><code>", l)
    for (i in k) {
      chemin <- sub("^<caption><code>([^<]*)</code>.*$", "\\1", l[i])
      v <- unclass(X[[id]])
      for (s_ in strsplit(chemin, "/", fixed = TRUE)[[1L]]) v <- v[[s_]]
      if (!is.data.frame(v) || l[i + 4L] != "<tbody>") { e <- c(e, sprintf("%s : %s introuvable", id, chemin)); next }
      lignes <- l[i + 4L + seq_len(nrow(v))]
      if (l[i + 5L + nrow(v)] != "</tbody>") { e <- c(e, sprintf("%s : %s, nombre de lignes", id, chemin)); next }
      lu <- do.call(rbind, strsplit(sub("^<tr><td>(.*)</td></tr>$", "\\1", lignes), "</td><td>", fixed = TRUE))
      attendu <- vapply(seq_along(v), function(j) {
        o <- tablexp:::ecrire_valeurs(v[[j]], "texte", "colonne")$octets
        html(lignes_de(o))
      }, character(nrow(v)))
      # Ligne d'en-tête : nom de colonne échappé, <br>, type rendu par
      # l'écrivain, dans l'ordre des colonnes de l'objet.
      types <- vapply(v, function(col) tablexp:::ecrire_valeurs(col, "texte", "colonne")$type, "")
      entete <- paste0("<tr>", paste0("<th>", html(names(v)), "<br>", types, "</th>", collapse = ""), "</tr>")
      if (l[i + 2L] != entete) e <- c(e, sprintf("%s : %s, en-tête", id, chemin))
      if (nrow(v) && !identical(unname(lu), matrix(attendu, nrow = nrow(v)))) e <- c(e, sprintf("%s : %s", id, chemin))
      n_tables <- n_tables + 1L
    }
  }
  if (n_tables < 50L) e <- c(e, sprintf("%d tables seulement", n_tables))
  if (length(e)) utils::head(e, 5L) else TRUE
})

# --- U18 : nombres, écriture %.17g (identité exacte) ---------------------------

# Cellules <td> découpées sur <br> ; chaque cellule décimale (regex de
# valeurs_texte()) égale à son écriture par l'écrivain unique du moteur
# (ecrire_valeurs(), forme « texte », #104) : U18 vérifie que les cellules
# passent par cet écrivain ; son exactitude (%.17g correctement arrondi)
# relève des témoins T1 à T3 (test_construire_table.R) et du contrôle
# tests/controles/ecriture_doubles_texte.R. Aucune condition de plateforme.
ecriture_texte <- function(v) strsplit(rawToChar(tablexp:::ecrire_valeurs(v, "texte", "x")$octets), "\n", fixed = TRUE)[[1L]]
cellules_decimales <- function(l) {
  td <- unlist(regmatches(l, gregexpr("<td>[^<]*(<br>[^<]*)*</td>", l)))
  c_ <- unlist(strsplit(sub("^<td>(.*)</td>$", "\\1", td), "<br>", fixed = TRUE))
  c_[grepl("^[-+]?([0-9]+[.]?[0-9]*|[.][0-9]+)([eE][-+]?[0-9]+)?$", c_)]
}
verifier("U18 : toute cellule décimale égale à l'écriture « texte » du moteur (ecrire_valeurs) de sa valeur ; 0.94999999999999996 présent et >0.95< absent (R1) ; 0.98999999999999999 (R2)", {
  e <- character(0)
  for (id in names(L)) {
    d <- cellules_decimales(L[[id]])
    faux <- d[d != ecriture_texte(as.numeric(d))]
    if (!length(d) || length(faux)) e <- c(e, sprintf("%s : %s", id, paste(utils::head(faux, 3L), collapse = ", ")))
  }
  s1 <- texte_de(o1)
  if (!grepl(">0.94999999999999996<", s1, fixed = TRUE) || grepl(">0.95<", s1, fixed = TRUE)) e <- c(e, "R1 : niveau")
  if (!grepl(">0.98999999999999999<", texte_de(O$R2), fixed = TRUE)) e <- c(e, "R2 : niveau")
  if (length(e)) e else TRUE
})

# --- U19 : contrôle statique de la section « Rapport figé » ---------------------

MARQUEUR <- "# --- Rapport figé (ADR 0012, point 2 ; #87) ---"
INTERDITS <- c("format", "formatC", "prettyNum", "format.Date", "format.POSIXct", "strftime", "as.character",
               "as.vector", "toString", "sprintf", "gettextf", "cat", "print", "message", "deparse", "dput",
               "encodeString", "storage.mode<-", "mode<-", "writeLines", "writeBin", "file", "Sys.time", "Sys.Date",
               "date", "Sys.getenv", "Sys.info", "sessionInfo")
noms_interdits <- function(exprs) intersect(unique(unlist(lapply(exprs, all.names))), INTERDITS)
verifier("U19 : témoin du contrôle statique : function(x) base::format(x) détecté",
         identical(noms_interdits(parse(text = "f <- function(x) base::format(x)", keep.source = FALSE)), "format"))
verifier("U19 : R/rapport.R : marqueur « Rapport figé » une seule fois ; après lui, des définitions de premier niveau seulement, aucun nom interdit (format, sprintf, as.character, cat, Sys.time...)", {
  l <- readLines(file.path(RACINE, "R", "rapport.R"), encoding = "UTF-8", warn = FALSE)
  k <- which(l == MARQUEUR)
  if (length(k) != 1L) return(sprintf("marqueur trouvé %d fois", length(k)))
  ex <- parse(text = l[(k + 1L):length(l)], keep.source = FALSE, encoding = "UTF-8")
  definitions <- vapply(ex, function(e) is.call(e) && identical(e[[1L]], as.name("<-")) && is.symbol(e[[2L]]), NA)
  n <- noms_interdits(ex)
  noms <- vapply(ex[definitions], function(e) as.character(e[[2L]]), "")
  e <- c(if (!all(definitions)) "expression de premier niveau qui n'est pas une définition",
         if (length(n)) paste("noms interdits :", paste(n, collapse = ", ")),
         if (!all(c("ecrire_rapport", "SECTIONS_RAPPORT") %in% noms)) "ecrire_rapport ou SECTIONS_RAPPORT hors de la section")
  if (length(e)) e else TRUE
})

# --- U20 : table de lignes = corps de la fiche écrite (identité exacte) --------

verifier("U20 : chaque ligne du corps de la fiche écrite (hors data.frame et @noms racine) présente en <tr> fiche/<chemin> | type | longueur | valeurs", {
  e <- character(0)
  for (id in names(X)) {
    t <- lignes_de(ecrire_fiche(X[[id]]$fiche))
    corps <- t[-1L][!startsWith(t[-1L], "#")]
    ch <- sub("\t.*$", "", corps)
    df <- grepl("/@(colonnes|lignes)$", ch) | grepl("^(exclusions|avertissements|hypotheses_brut/statuts)/", ch) |
      ch == "@noms"
    for (c_ in corps[!df]) {
      f <- strsplit(c_, "\t", fixed = TRUE)[[1L]]
      attendu <- paste0("<tr><td>", html(paste0("fiche/", f[1L])), "</td><td>", f[2L], "</td><td>", f[3L], "</td><td>",
                        paste(html(f[-(1:3)]), collapse = "<br>"), "</td></tr>")
      if (!attendu %in% L[[id]]) e <- c(e, sprintf("%s : %s", id, f[1L]))
    }
  }
  if (length(e)) utils::head(e, 5L) else TRUE
})

# --- U21, U22 : textes fixes et section brut (valeur calculée à la main) --------

# --- #310 : fin de la phrase du contrôle d'intégrité (integrite_hors_2) ---
# Texte arrêté par actuary-approfondi (#310, Q3), littéral de la spécification
# (valeur calculée à la main) ; commence par une espace, puis « ; ».
MENTION_310 <- paste0(
  " ; ce que le rapport en restitue (valeurs, ou structure seule pour une table dont le volume croît avec la base) est lu dans l'objet, sans vérification de son origine.",
  " Avant l'écriture sont contrôlées : pour etapes/donnees/resultat/lignes_conservees, copie des lignes conservées de l'entrée, sa cohérence avec le périmètre de l'empreinte",
  " (un data.frame dont le nombre de lignes est la longueur de etapes/donnees/resultat/numeros_conserves et qui porte les colonnes nommées par fiche/roles)",
  " ; pour les autres chemins, leur forme, soumise à l'écrivain de la fiche (listes et vecteurs sans classe ni attribut autre que les noms, ou dates).")
verifier("U21 : phrase de plateforme une fois ; « pas de date » ; conventions ; quatre mentions d'empreinte ; fiche/plateforme/<n> ; rejeu ; mentions des sections 12 et 13", {
  e <- character(0)
  ct <- tablexp:::CONVENTIONS_TEXTE
  for (id in names(L)) {
    l <- L[[id]]
    if (sum(grepl("L'empreinte du résultat dépend de la plateforme (R, BLAS, LAPACK, bibliothèque C)", l, fixed = TRUE)) != 1L)
      e <- c(e, paste(id, ": phrase de plateforme"))
    if (!any(grepl("Ce rapport ne porte pas de date", l, fixed = TRUE))) e <- c(e, paste(id, ": pas de date"))
    if (!all(paste0("<li>", html(names(ct)), " : ", html(unname(ct)), "</li>") %in% l)) e <- c(e, paste(id, ": conventions"))
    ul <- section_de(l, "identification")
    if (sum(grepl("^<li>(algorithme|données|fichier|résultat et code) ", ul)) != 4L) e <- c(e, paste(id, ": mentions d'empreinte"))
    pf <- paste0("<tr><td>fiche/plateforme/", names(X[[id]]$fiche$plateforme), "</td>")
    if (!all(vapply(pf, function(p) any(startsWith(ul, p)), NA)) || !"bibliotheque_c" %in% names(X[[id]]$fiche$plateforme))
      e <- c(e, paste(id, ": plateforme"))
    rj <- section_de(l, "rejeu")
    if (!any(grepl("rejouer_fiche(", rj, fixed = TRUE)) || !any(grepl(html(tablexp:::TEXTE_REJEU_FICHE), rj, fixed = TRUE)))
      e <- c(e, paste(id, ": rejeu"))
    integ <- grep("^<p>Contrôle d'intégrité : ", ul, value = TRUE)
    hors <- setdiff(tablexp:::CHEMINS_HORS_RESULTAT, c("execution", "fiche/empreintes/resultat"))
    if (length(integ) != 1L ||
        !grepl(html("trouvée égale à fiche/empreintes/resultat, la valeur consignée à laquelle ce contrôle la compare (exclue du texte empreinté, puisqu'elle en est l'empreinte). Hors du périmètre"), integ, fixed = TRUE) ||
        !grepl(paste0("Hors du périmètre de cette empreinte, et donc de ce contrôle : ", paste(html(hors), collapse = ", "),
                      MENTION_310, "</p>"), integ, fixed = TRUE))
      e <- c(e, paste(id, ": phrase du contrôle d'intégrité"))
    if (!"<p>Étape « validation » : non demandée par le plan (chemin etapes/validation absent de l'objet).</p>" %in% l ||
        !"<p>Table finale : non produite, le plan ne contient aucune étape productrice (lissage ou positionnement).</p>" %in% l ||
        "<p>Comparaisons (E2.17) : non produites par cette version.</p>" %in% l ||
        !"<p>Étape « comparaison » : non demandée par le plan (chemin etapes/comparaison absent de l'objet).</p>" %in% l)
      e <- c(e, paste(id, ": sections 12 et 13"))
  }
  if (length(e)) e else TRUE
})
verifier("U22 : etape_brut : légende de etapes/brut/parametres/statuts avant la première légende etapes/brut/resultat/ ; légende binomiale R1 et R6, absente R4 ; kaplan_meier_sauts en structure seule (R6)", {
  e <- character(0)
  for (id in c("R1", "R2", "R3", "R4", "R5", "R6")) {
    b <- section_de(L[[id]], "etape_brut")
    st <- grep("<caption><code>etapes/brut/parametres/statuts</code>", b, fixed = TRUE)
    re <- grep("<caption><code>etapes/brut/resultat/", b, fixed = TRUE)
    if (length(st) != 1L || !length(re) || st > re[1L]) e <- c(e, paste(id, ": ordre des légendes"))
    # Légende des mots « exact » et « asymptotique » immédiatement après le
    # tableau des statuts (spécification d'actuary, § 2.4).
    fin <- st - 1L + match("</table>", b[st:length(b)])
    if (is.na(fin) || !startsWith(b[fin + 1L], "<p>Les mots « exact » et « asymptotique »"))
      e <- c(e, paste(id, ": légende hors de sa place"))
    bin <- any(startsWith(b, "<p>Intervalles binomiaux (colonnes borne_inf_exacte"))
    if (bin != (id != "R4")) e <- c(e, paste(id, ": légende binomiale"))
  }
  b <- section_de(L$R6, "etape_brut")
  if (!any(grepl("^<tr><td>etapes/brut/resultat/kaplan_meier_sauts</td><td>data.frame</td><td>[0-9]+</td><td>non reproduites", b)) ||
      any(grepl("<code>etapes/brut/resultat/kaplan_meier_sauts</code>", b, fixed = TRUE)))
    e <- c(e, "R6 : kaplan_meier_sauts")
  if (length(e)) e else TRUE
})

# --- export et constante TEXTE_REJEU_FICHE (valeur calculée à la main) ----------

verifier("ecrire_rapport : exportée, signature (x)",
         "ecrire_rapport" %in% getNamespaceExports("tablexp") && identical(names(formals(ecrire_rapport)), "x"))
verifier("U25 : la ligne « # rejeu : » de la fiche écrite égale TEXTE_REJEU_FICHE", {
  t <- lignes_de(ecrire_fiche(x1$fiche))
  identical(t[startsWith(t, "# rejeu : ")], paste0("# rejeu : ", tablexp:::TEXTE_REJEU_FICHE))
})

# --- #163 (option (a), M279) : mention tables_reference_parametres (valeur calculée à la main) ---
# Texte d'actuary du 12/11/2026 (issue #163), révisé le 30/11/2026 après #397
# et complété de la génération (#674), écrit en dur ; condition : au moins une table de fiche/tables_reference de
# statut synthetique ; une seule fois, après le tableau de la section
# donnees_recues.

MENTION_163 <- paste0("<p>", html(paste(
  "Tables de référence de statut synthetique : leurs paramètres (champ parametres des éléments de",
  "fiche/tables_reference) sont déclarés par l'appelant. Le moteur n'en contrôle que la forme : une liste",
  "dont chaque élément porte un nom non vide et unique et est un vecteur logical, integer, double ou",
  "character sans autre attribut que ses noms. Ni leurs valeurs ni leur cohérence avec les q_x de la table",
  "ne sont contrôlées. Une table de référence entre en valeurs : son empreinte (champ empreinte) porte sur",
  "son contenu (âge, sexe, année ou génération si présente, q_x), non sur ses métadonnées, et aucune étape de la",
  "construction ne se sert de ces paramètres dans un calcul.")), "</p>")
PLAN_163 <- plan_forme()
PLAN_163$etapes$validation <- list(table_reference = "tv", relation_table = "independante", plage_ages = c(20, 90),
                                   tranches_age = c(20, 50, 70), niveau = 0.95, replications = 49)
PLAN_163$graine <- 7L
GM_163 <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
DF_163 <- rbind(data.frame(age = GM_163$age, sexe = "H", qx = GM_163$qx),
                data.frame(age = GM_163$age, sexe = "F", qx = 0.6 * GM_163$qx))
PARAM_163 <- list(loi = "gompertz_makeham", A = 2e-4, B = 2.5e-5, c = 1.1, ages = c(0L, 120L))
# Table synthétique déclarée par l'appelant, nom et source ASCII (utilisable sous LC_ALL=C).
T_SYN_163 <- table_reference(DF_163, "tv synthetique", "synthetique", "essai #163", parametres = PARAM_163)
T_IMP_163 <- table_reference(DF_163, "tv importee", "importee", "essai #163")
X163 <- list(
  synthetique = construire_table(JEU, ROLES, PLAN_163, tables_reference = list(tv = T_SYN_163)),
  loi_package = construire_table(JEU, ROLES, PLAN_163, tables_reference = list(tv = GM_163)),
  importee = construire_table(JEU, ROLES, PLAN_163, tables_reference = list(tv = T_IMP_163)),
  sans_table = X$R1)
L163 <- lapply(X163, function(x) lignes_de(ecrire_rapport(x)))
# Lignes de la section donnees_recues : le tableau, puis la mention seule avant </section>.
verifier("#163 : table synthétique déclarée par table_reference() (nom ASCII) : mention une seule fois dans le document, dernière ligne de donnees_recues, juste après </table>", {
  l <- L163$synthetique; s <- section_de(l, "donnees_recues"); n <- length(s)
  identical(X163$synthetique$fiche$tables_reference$tv$statut, "synthetique") &&
    sum(l == MENTION_163) == 1L && identical(s[n - 1L], MENTION_163) && identical(s[n], "</section>") &&
    identical(s[n - 2L], "</table>") && sum(s == MENTION_163) == 1L
})
verifier("#163 : table rendue par table_gompertz_makeham() (toute locale) : même mention, une seule fois, au même endroit", {
  l <- L163$loi_package; s <- section_de(l, "donnees_recues"); n <- length(s)
  identical(X163$loi_package$fiche$tables_reference$tv$statut, "synthetique") &&
    sum(l == MENTION_163) == 1L && identical(s[n - 1L], MENTION_163) && identical(s[n - 2L], "</table>")
})
verifier("#163 : table importée, ou aucune table : aucune mention (aucun paragraphe de donnees_recues ne cite « statut synthetique »), section terminée par </table>", {
  e <- character(0)
  for (id in c("importee", "sans_table")) {
    l <- L163[[id]]; s <- section_de(l, "donnees_recues"); n <- length(s)
    if (any(l == MENTION_163) || any(grepl("Tables de référence de statut synthetique", l, fixed = TRUE)) ||
        !identical(s[(n - 1L):n], c("</table>", "</section>")))
      e <- c(e, id)
  }
  if (length(e)) e else TRUE
})
verifier("#163 contre-épreuve : même objet, statut de la table relu importee dans la fiche (empreinte du résultat reconsignée) : mention absente ; témoin de comptage : un texte à deux mentions en compte 2", {
  y <- reconsigne(X163$synthetique, function(x) { x$fiche$tables_reference$tv$statut <- "importee"; x })
  l <- lignes_de(ecrire_rapport(y))
  sum(l == MENTION_163) == 0L && sum(c(L163$synthetique, MENTION_163) == MENTION_163) == 2L
})
# Classe posée sur fiche/tables_reference (#322, point 5) : la liste est dans le
# périmètre de l'empreinte du résultat, l'écrivain refuse une liste de classe
# (sur la liste comme sur un élément) ; l'empreinte ne se recalcule pas, refus
# objet_modifie au contrôle 3, avant tout rendu. Méthode as.list.foo définie dans
# globalenv() (qui échouerait si le rendu de donnees_recues parcourait la liste
# classée par dispatch), puis retirée.
for (cas in list(list("sur la liste", function(y) { class(y$fiche$tables_reference) <- "foo"; y }, "fiche/tables_reference"),
                 list("sur l'élément tv", function(y) { class(y$fiche$tables_reference$tv) <- "foo"; y }, "fiche/tables_reference/tv")))
  verifier(sprintf("#322 : classe foo posée %s de fiche$tables_reference : ecrire_rapport() refuse objet_modifie au contrôle 3, chemin %s cité (pas une erreur R, as.list.foo non appelée)", cas[[1L]], cas[[3L]]), {
    assign("as.list.foo", function(x, ...) stop("as.list.foo appelée"), envir = globalenv())
    tryCatch({
      r <- tryCatch(ecrire_rapport(cas[[2L]](X163$synthetique)), error = function(e) e)
      if (!inherits(r, "refus_tablexp")) sprintf("condition ou rendu : %s", if (inherits(r, "error")) conditionMessage(r) else class(r)[1L])
      else une_ligne_utf8(r, controle_refus(r, "objet_modifie", list(attendu = NA_character_),
                                            c("empreinte du résultat non recalculable (",
                                              sprintf("« %s » : liste de classe foo", cas[[3L]]))))
    }, finally = rm("as.list.foo", envir = globalenv()))
  })
verifier("#163 sous LC_ALL=C : table synthétique au nom ASCII construite par table_reference() : rapport écrit, mention une seule fois (sous-processus)", {
  f <- tempfile(fileext = ".R"); e <- tempfile(fileext = ".rds"); on.exit(unlink(c(f, e)))
  saveRDS(list(jeu = JEU, roles = ROLES, plan = PLAN_163, t = T_SYN_163, mention = MENTION_163), e)
  writeLines(c(
    'suppressMessages(library(tablexp, lib.loc = Sys.getenv("TABLEXP_BIBLIOTHEQUE")))',
    sprintf('e <- readRDS(%s)', deparse(e)),
    'x <- construire_table(e$jeu, e$roles, e$plan, tables_reference = list(tv = e$t))',
    'o <- ecrire_rapport(x)',
    'l <- strsplit(rawToChar(o), "\\n", fixed = TRUE)[[1L]]; Encoding(l) <- "UTF-8"',
    'cat("RESULTAT", Sys.getlocale("LC_CTYPE"), sum(l == e$mention), "\\n")'), f)
  s <- executer_rscript(f, env = c("LC_ALL=C", "LANG=C"))
  l <- grep("^RESULTAT", s$sortie, value = TRUE)
  if (s$statut != 0L || length(l) != 1L) paste(s$sortie, collapse = " | ")
  else identical(l, "RESULTAT C 1 ")
})
verifier("#163 : MENTIONS_RAPPORT$tables_reference_parametres égale le texte de la spécification (marqué UTF-8) ; clé ASCII", {
  m <- tablexp:::MENTIONS_RAPPORT
  identical(Encoding(m[["tables_reference_parametres"]]), "UTF-8") &&
    identical(paste0("<p>", html(unname(m[["tables_reference_parametres"]])), "</p>"), MENTION_163)
})

# --- #129 : mention de l'empreinte des données, portabilité constatée sous glibc et sous Windows ---
# Texte arrêté par actuary-approfondi (#129, Q1), littéral de la spécification
# (valeur calculée à la main) ; seule la dernière clause change.
MENTION_129 <- paste(
  "données (fiche/empreintes/donnees) : représentation canonique (fiche/empreintes/representation) des",
  "colonnes des rôles telles que reçues par le moteur, toutes les lignes dans l'ordre reçu ; les colonnes hors",
  "rôles n'y entrent pas ; portable : même empreinte constatée sous glibc et sous Windows (R 4.3.3 ucrt,",
  "session UTF-8), non mesurée ailleurs.")
verifier("#129 : MENTIONS_RAPPORT$empreinte_donnees égale mot pour mot le texte arrêté ; écrite une seule fois dans le rapport figé de R1", {
  m <- unname(tablexp:::MENTIONS_RAPPORT[["empreinte_donnees"]])
  h <- texte_de(ecrire_rapport(x1))
  identical(m, MENTION_129) && identical(Encoding(m), "UTF-8") &&
    lengths(regmatches(h, gregexpr(html(MENTION_129), h, fixed = TRUE))) == 1L &&
    !grepl("exacte sous glibc", h, fixed = TRUE)
})

verifier("#310 : MENTIONS_RAPPORT$integrite_hors_2 égale mot pour mot le texte arrêté ; écrite une seule fois dans le rapport figé de R1, après la liste des chemins hors empreinte", {
  m <- unname(tablexp:::MENTIONS_RAPPORT[["integrite_hors_2"]])
  h <- texte_de(ecrire_rapport(x1))
  identical(m, MENTION_310) && identical(Encoding(m), "UTF-8") && startsWith(m, " ; ce que le rapport") &&
    lengths(regmatches(h, gregexpr(html(MENTION_310), h, fixed = TRUE))) == 1L &&
    !grepl("sans vérification.</p>", h, fixed = TRUE)
})

# --- #443 : phrase du certificateur et titre de la section de cohérence ---
# Textes d'actuary-approfondi ((0′) de B47, § 2.2 et § 2.8 ; lecture de
# regulatory-approfondi, rapport 2015 de la Commission d'agrément, p. 17),
# littéraux de la spécification (valeur calculée à la main).
MENTION_443_ZONE_FIN_2 <- paste(
  " (q_ω = 1, convention déclarée) ; valeurs issues de la loi de fermeture ; les tests de fidélité aux",
  "observations de l'étape validation ne couvrent pas ces âges, dont l'étape fermeture restitue les",
  "observations, sans verdict. Pour une table certifiée, le certificateur doit, dans son rapport final de",
  "certification, « définir précisément les conditions d'application et de validité des éléments certifiés »",
  "(rapport 2015 de la Commission d'agrément, partie 2, e, p. 17) ; que ces conditions portent aussi sur le",
  "domaine d'âges de la table, zone fermée comprise, est une lecture de l'outil.")
TITRE_443 <- paste("Étape coherence_regularite : cohérence des taux et régularité de la table construite et des tables de",
                   "référence déclarées, cohérence des taux de la table finale sous une fermeture et de la table unique",
                   "construite par l'outil sous une combinaison (avant marge sous une marge), ordre entre segments de la",
                   "table après marge (Lignes directrices, chap. 4, II et III.1)")
verifier("#443 (N) : MENTIONS_RAPPORT$zone_fin_2 et le titre de la section etape_coherence_regularite égalent mot pour mot les textes arrêtés (marqués UTF-8) ; « dont son domaine » absent (mutation : ancienne phrase « Les conditions d'application et de validité de la table, dont son domaine d'âges, sont définies par le certificateur » ; #551, témoin : ancien titre « de la table unique sous une combinaison » absent, motif A2 sans occurrence)", {
  m <- unname(tablexp:::MENTIONS_RAPPORT[["zone_fin_2"]])
  s <- tablexp:::SECTIONS_RAPPORT
  t <- s$titre[s$section == "etape_coherence_regularite"]
  identical(m, MENTION_443_ZONE_FIN_2) && identical(Encoding(m), "UTF-8") &&
    identical(t, TITRE_443) && identical(Encoding(t), "UTF-8") &&
    !grepl("dont son domaine", m, fixed = TRUE) &&
    !grepl("de la table unique sous une combinaison", t, fixed = TRUE) &&
    !grepl("table unique(?! construite par l'outil)(?! 2024)(?! pour tous)", t, perl = TRUE)
})

# --- #313 : lecture sans dispatch de l'écrivain, des contrôles et du rendu (identité exacte) ---
# Une méthode S3 de la session, posée dans globalenv() (trouvée par le
# dispatch, base ne définissant ni names() ni length() pour data.frame et
# Date, ni rien pour construction), ne change ni l'empreinte du résultat
# recalculée ni les octets du rapport figé d'un objet intact : R1 (x1, o1) et
# le plan de #163 qui lit une table de référence importée. Méthodes qui
# mentent (noms en capitales, longueur 0, dimensions 1 x 1, élément "z") ;
# chacune posée seule, puis toutes ensemble, retirée dans un finally. Attendus
# calculés avant la pose des méthodes. Témoin : sur 2e79567 (code qui précède
# #313), onze des dix-neuf méthodes faisaient refuser le rapport d'un objet
# intact : objet_modifie (names.data.frame, length.data.frame, names.Date,
# length.Date, $.POSIXlt, $.default) ou rapport_objet_invalide
# (names.construction, [[.construction, $.data.frame, unlist.AsIs,
# unlist.default) ; les huit autres le laissaient inchangé (docs/latex,
# « Lecture sans dispatch », Motif).
local({
  attrape <- function(expr) tryCatch(expr, error = function(e) e)
  objets <- list(R1 = x1, table_importee = X163$importee)
  attendus <- lapply(objets, function(x) list(rapport = ecrire_rapport(x), empreinte = tablexp:::empreinte_resultat(x)))
  menteuses <- list(names = function(x) toupper(attr(x, "names", exact = TRUE)), length = function(x) 0L,
                    dim = function(x) c(1L, 1L), "[[" = function(x, i, ...) "z", "$" = function(x, name) "z",
                    unlist = function(x, recursive = TRUE, use.names = TRUE) "z")
  methodes <- list()
  # unlist et $ aussi sur AsIs (colonne racines de SECTIONS_RAPPORT), POSIXlt
  # (composantes_date(), R/donnees.R) et default (reprise de #313 après audit).
  paires <- rbind(expand.grid(g = names(menteuses), cl = c("data.frame", "Date", "construction"), stringsAsFactors = FALSE),
                  data.frame(g = c("unlist", "unlist", "$", "$"), cl = c("AsIs", "default", "POSIXlt", "default")))
  for (j in seq_len(nrow(paires))) {
    nom <- paste0(paires$g[j], ".", paires$cl[j])
    if (!exists(nom, envir = baseenv(), inherits = FALSE)) methodes[[nom]] <- menteuses[[paires$g[j]]]
  }
  # Écarts (rapport ou empreinte) des objets sous les méthodes `m`, posées puis retirées.
  ecarts <- function(m) {
    for (n in names(m)) assign(n, m[[n]], envir = globalenv())
    r <- tryCatch(lapply(objets, function(x) list(rapport = attrape(ecrire_rapport(x)),
                                                   empreinte = attrape(tablexp:::empreinte_resultat(x)))),
                  finally = rm(list = names(m), envir = globalenv()))
    e <- character(0)
    for (id in names(objets)) {
      if (!identical(r[[id]]$rapport, attendus[[id]]$rapport))
        e <- c(e, sprintf("%s : rapport %s", id, if (inherits(r[[id]]$rapport, "error")) conditionMessage(r[[id]]$rapport) else "différent"))
      if (!identical(r[[id]]$empreinte, attendus[[id]]$empreinte)) e <- c(e, sprintf("%s : empreinte différente", id))
    }
    e
  }
  verifier(sprintf("#313 : méthodes de session %s, chacune seule : empreinte du résultat recalculée et octets du rapport identiques à ceux de l'objet intact (R1 et plan à table de référence)",
                   paste(names(methodes), collapse = ", ")), {
    e <- character(0)
    for (n in names(methodes)) { k <- ecarts(methodes[n]); if (length(k)) e <- c(e, paste0(n, " : ", k)) }
    if (length(e)) e else TRUE
  })
  verifier("#313 : les mêmes méthodes de session toutes ensemble : empreinte et octets du rapport identiques ; aucune méthode laissée dans globalenv()", {
    e <- ecarts(methodes)
    restantes <- names(methodes)[vapply(names(methodes), exists, NA, envir = globalenv(), inherits = FALSE)]
    if (length(e) || length(restantes)) c(e, restantes) else TRUE
  })
  verifier("#313 : longueur_lue() : longueur sans dispatch (length.Date de session ignorée), classe d'encodage bytes sans erreur R, valeur sans classe inchangée", {
    d <- as.Date("2020-01-01") + 0:4
    b <- structure(1:3, class = CLASSE_BYTES)
    assign("length.Date", function(x) 0L, envir = globalenv())
    n <- tryCatch(tablexp:::longueur_lue(d), finally = rm("length.Date", envir = globalenv()))
    identical(n, 5L) && identical(tablexp:::longueur_lue(b), 3L) && identical(tablexp:::longueur_lue(list(1, 2)), 2L) &&
      identical(tablexp:::longueur_lue(NULL), 0L)
  })
})
