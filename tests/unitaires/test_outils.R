# -----------------------------------------------------------------------------
#  tests/unitaires/test_outils.R : R/outils.R (ADR 0007, points 6.4 et 8)
#  Nature des attendus : valeurs exactes (classes, champs, identical()).
# -----------------------------------------------------------------------------

refus_tablexp <- tablexp:::refus_tablexp
refuser <- tablexp:::refuser
reformuler_refus <- tablexp:::reformuler_refus
sous_graine <- tablexp:::sous_graine
GENERATEUR <- tablexp:::GENERATEUR

# --- refus typé ---------------------------------------------------------------

r <- refus_tablexp("donnees", "role_absent", "Le rôle « date_naissance » est absent.",
                   list(role = "date_naissance"))
verifier("refus_tablexp : classe c(refus_tablexp, error, condition)",
         identical(class(r), c("refus_tablexp", "error", "condition")))
verifier("refus_tablexp : champs module, motif, message, details",
         identical(r$module, "donnees") && identical(r$motif, "role_absent") &&
           identical(conditionMessage(r), "Le rôle « date_naissance » est absent.") &&
           identical(r$details, list(role = "date_naissance")))
attrape <- tryCatch(refuser("donnees", "role_absent", "absent", list(n = 3L)),
                    refus_tablexp = function(c) c)
verifier("refuser() lève une condition attrapable par refus_tablexp =",
         inherits(attrape, "refus_tablexp") && identical(attrape$details$n, 3L))
verifier("refuser() est aussi une erreur ordinaire (tryCatch error =)",
         inherits(tryCatch(refuser("m", "motif", "msg"), error = function(e) e), "error"))
verifier("leve_refus() reconnaît le motif",
         leve_refus(refuser("m", "motif_a", "msg"), "motif_a"))
verifier("leve_refus() distingue un autre motif",
         is.character(leve_refus(refuser("m", "motif_a", "msg"), "motif_b")))
verifier("leve_refus() distingue une erreur qui n'est pas un refus",
         is.character(leve_refus(stop("autre"), "motif_a")))
verifier("refus_tablexp : motif mal formé -> erreur de programmation, pas un refus", {
  e <- tryCatch(refus_tablexp("m", "Motif Libre", "msg"), error = function(e) e)
  inherits(e, "error") && !inherits(e, "refus_tablexp")
})
verifier("refus_tablexp : details non liste -> erreur",
         inherits(tryCatch(refus_tablexp("m", "motif", "msg", "x"), error = function(e) e), "error"))

# --- avertissements métier (ADR 0007, point 6.5) ------------------------------

avertir <- tablexp:::avertir
avertissements_vides <- tablexp:::avertissements_vides
a0 <- avertissements_vides()
verifier("avertissements_vides() : data.frame (etape, code, message, nombre) sans ligne",
         identical(names(a0), c("etape", "code", "message", "nombre")) && nrow(a0) == 0L)
verifier("avertissements_vides() : nombre en integer (#24)", identical(typeof(a0$nombre), "integer"))
a <- avertir(avertir(a0, "donnees", "unite_contrat", "msg 1", 3L), "donnees", "exclusion", "msg 2", 2)
verifier("avertir() : lignes ajoutées dans l'ordre, nombre en integer (double entier converti, #24)",
         identical(a, data.frame(etape = c("donnees", "donnees"), code = c("unite_contrat", "exclusion"),
                                 message = c("msg 1", "msg 2"), nombre = c(3L, 2L), stringsAsFactors = FALSE)))
# Nombre mal formé : erreur de programmation (stop()), pas un refus typé (#24).
erreur_programmation <- function(expr) {
  e <- tryCatch({ expr; NULL }, error = function(e) e)
  inherits(e, "error") && !inherits(e, "refus_tablexp") &&
    grepl("'nombre'", conditionMessage(e), fixed = TRUE)
}
for (cas in list(list("non entier", 2.5), list("NA entier", NA_integer_), list("NA double", NA_real_),
                 list("Inf", Inf), list("-Inf", -Inf), list("NaN", NaN), list("longueur 0", integer(0)),
                 list("longueur 2", c(1L, 2L)), list("caractère", "3"), list("logique", TRUE),
                 list("hors étendue des entiers", 2^31), list("négatif (double)", -1),
                 list("négatif (integer)", -1L)))
  verifier(sprintf("avertir() : nombre %s -> erreur de programmation (#24)", cas[[1L]]),
           erreur_programmation(avertir(a0, "donnees", "code", "msg", cas[[2L]])))
verifier("avertir() : nombre 0 et .Machine$integer.max admis",
         identical(avertir(a0, "e", "c", "m", 0)$nombre, 0L) &&
           identical(avertir(a0, "e", "c", "m", .Machine$integer.max)$nombre, .Machine$integer.max))
verifier("avertir() : aucun warning() émis",
         is.null(tryCatch({ avertir(a0, "donnees", "code", "msg", 1); NULL }, warning = function(w) w)))
verifier("avertir() : code mal formé -> erreur de programmation",
         inherits(tryCatch(avertir(a0, "donnees", "Code Libre", "msg", 1), error = function(e) e), "error"))
# Code : chaîne unique de forme exacte (chaine_unique(), #60) ; erreur de
# programmation (stop()), jamais un refus typé.
erreur_code <- function(expr) {
  e <- tryCatch({ expr; NULL }, error = function(e) e)
  inherits(e, "error") && !inherits(e, "refus_tablexp") &&
    grepl("'code'", conditionMessage(e), fixed = TRUE)
}
for (cas in list(list("nommé", c(a = "code")), list("à attribut", structure("code", foo = "x")),
                 list("NA", NA_character_), list("vide", ""), list("facteur", factor("code")),
                 list("longueur 2", c("code", "code")), list("longueur 0", character(0)),
                 list("NULL", NULL), list("numérique", 1)))
  verifier(sprintf("avertir() : code %s -> erreur de programmation (#60)", cas[[1L]]),
           erreur_code(avertir(a0, "donnees", cas[[2L]], "msg", 1)))

# --- dénombrements en integer (ADR 0009, point 9.6 ; #199) -------------------

# Valeur écrite à la main : conversion, refus (module, motif, message,
# détails), erreurs de programmation, absence de tout warning().
denombrement_entier <- tablexp:::denombrement_entier
imax <- .Machine$integer.max
tous <- function(...) {
  l <- list(...)
  for (n in names(l)) if (!isTRUE(l[[n]])) return(paste(n, ":", l[[n]]))
  TRUE
}
sans_warning <- function(expr) {
  w <- NULL
  r <- withCallingHandlers(tryCatch(expr, error = function(e) e),
                           warning = function(x) { w <<- x; invokeRestart("muffleWarning") })
  list(valeur = r, warning = w)
}
verifier("denombrement_entier() (#199) : 2147483647 -> 2147483647L ; c(0, NA, 3) -> c(0L, NA, 3L) ; NA (logique) et NA_real_ -> NA_integer_ ; vide -> integer(0) ; integer reçu inchangé ; noms retirés", {
  tous(borne = identical(denombrement_entier(imax + 0, "validation", "evenements_total"), imax),
       na = identical(denombrement_entier(c(0, NA, 3), "validation", "observes"), c(0L, NA, 3L)),
       na_logique = identical(denombrement_entier(NA, "validation", "observes"), NA_integer_),
       na_double = identical(denombrement_entier(NA_real_, "validation", "observes"), NA_integer_),
       vide = identical(denombrement_entier(numeric(0), "validation", "observes"), integer(0)),
       entier = identical(denombrement_entier(c(4L, 0L), "validation", "observes"), c(4L, 0L)),
       noms = identical(denombrement_entier(c(a = 2), "validation", "observes"), 2L))
})
verifier("denombrement_entier() (#199) : 2^31 -> refus de l'étape passée, motif denombrement_hors_plage, message à gabarit fixe, détails grandeur, valeur (le plus grand élément), limite", {
  r <- tryCatch({ denombrement_entier(c(5, 2^31, NA, 2^31 - 1), "homogeneite", "evenements_total"); NULL },
                refus_tablexp = function(e) e)
  if (is.null(r)) return("aucun refus levé")
  tous(module = identical(r$module, "homogeneite"), motif = identical(r$motif, "denombrement_hors_plage"),
       message = identical(conditionMessage(r), paste(
         "Le dénombrement « evenements_total » (2147483648) est hors de la plage des entiers du moteur (au plus",
         "2147483647) : la construction est refusée.")),
       details = identical(r$details, list(grandeur = "evenements_total", valeur = 2^31, limite = imax)))
})
verifier("reformuler_refus() : expression remplacée partout dans le message, classe, module, motif et details gardés ; message sans l'expression, valeur rendue et erreur de programmation inchangés", {
  lever <- function(expr) tryCatch({ expr; NULL }, error = function(e) e)
  r <- refus_tablexp("donnees", "un_motif", "« x » : la clé est refusée ; la clé est refusée.", list(lu = "la clé est refusée", n = NULL))
  attendu <- r; attendu$message <- "« x » : le rôle est refusé ; le rôle est refusé."
  autre <- refus_tablexp("donnees", "un_motif", "message é sans rapport")
  f <- function(expr) reformuler_refus(expr, "la clé est refusée", "le rôle est refusé")
  e <- simpleError("la clé est refusée")
  tous(remplace = identical(lever(f(stop(r))), attendu), autre = identical(lever(f(stop(autre))), autre),
       valeur = identical(f(3L), 3L), erreur = identical(lever(f(stop(e))), e))
})
# Valeur non finie (NaN compris), négative, non entière, type autre :
# erreur de programmation (stop()), jamais un refus typé.
for (cas in list(list("non entier", c(1, 2.5)), list("négatif", c(-1, 3)), list("Inf", Inf), list("-Inf", -Inf),
                 list("NaN", c(NaN, 1)), list("caractère", "3"), list("logique non NA", TRUE),
                 list("facteur", factor(3)), list("liste", list(1))))
  verifier(sprintf("denombrement_entier() (#199) : %s -> erreur de programmation, pas un refus", cas[[1L]]), {
    e <- tryCatch({ denombrement_entier(cas[[2L]], "validation", "observes"); NULL }, error = function(e) e)
    inherits(e, "error") && !inherits(e, "refus_tablexp") &&
      grepl("denombrement_entier()", conditionMessage(e), fixed = TRUE)
  })
verifier("denombrement_entier() (#199) : étape ou grandeur mal formée -> erreur de programmation", {
  e1 <- tryCatch(denombrement_entier(1, NA_character_, "observes"), error = function(e) e)
  e2 <- tryCatch(denombrement_entier(1, "validation", c("a", "b")), error = function(e) e)
  inherits(e1, "error") && !inherits(e1, "refus_tablexp") && inherits(e2, "error") && !inherits(e2, "refus_tablexp")
})
verifier("denombrement_entier() (#199) : aucun warning() émis (conversion, NA, refus au-delà de la borne, erreurs de programmation)", {
  cas <- list(1, c(NA, 2), NA, 2^31, c(1e12, 1), 2.5, -1, Inf, NaN)
  w <- vapply(cas, function(x) is.null(sans_warning(denombrement_entier(x, "validation", "observes"))$warning), NA)
  if (all(w)) TRUE else paste("warning émis pour le cas", paste(which(!w), collapse = ", "))
})

# --- générateur et graine locale ---------------------------------------------

verifier("GENERATEUR : Mersenne-Twister / Inversion / Rejection (valeurs de R 4.3.3)",
         identical(GENERATEUR, c(kind = "Mersenne-Twister", normal.kind = "Inversion",
                                 sample.kind = "Rejection")))

# État de l'appelant : générateur et .Random.seed sauvegardés pour l'essai.
etat_initial <- if (exists(".Random.seed", globalenv())) globalenv()$.Random.seed else NULL
reglage_initial <- RNGkind()

RNGkind("Mersenne-Twister", "Inversion", "Rejection")
set.seed(42L); attendu <- runif(5)
verifier("sous_graine(42) : mêmes tirages que set.seed(42) sous le générateur par défaut",
         identical(sous_graine(42L, runif(5)), attendu))
verifier("sous_graine : graine double entière admise (42 et 42L)",
         identical(sous_graine(42, runif(5)), attendu))

set.seed(7L, kind = "L'Ecuyer-CMRG")
avant <- globalenv()$.Random.seed
x <- sous_graine(42L, runif(5))
verifier("appelant sous L'Ecuyer-CMRG : tirages de GENERATEUR", identical(x, attendu))
verifier("appelant sous L'Ecuyer-CMRG : RNGkind() restauré",
         identical(RNGkind()[1L], "L'Ecuyer-CMRG"))
verifier("appelant sous L'Ecuyer-CMRG : .Random.seed restauré",
         identical(globalenv()$.Random.seed, avant))
suite_avec <- runif(3)
set.seed(7L, kind = "L'Ecuyer-CMRG"); suite_sans <- runif(3)
verifier("appelant : tirage suivant identique à celui qu'il aurait eu sans l'appel",
         identical(suite_avec, suite_sans))

RNGkind("Mersenne-Twister", "Inversion", "Rejection")
if (exists(".Random.seed", globalenv())) rm(".Random.seed", envir = globalenv())
invisible(sous_graine(1L, runif(1)))
verifier("appelant sans .Random.seed : absence restaurée",
         !exists(".Random.seed", globalenv(), inherits = FALSE))

# Appelant sous L'Ecuyer-CMRG sans .Random.seed : seul RNGkind() porte son
# réglage ; il doit lui être rendu.
RNGkind("L'Ecuyer-CMRG")
rm(".Random.seed", envir = globalenv())
invisible(sous_graine(1L, runif(1)))
verifier("appelant sans .Random.seed, sous L'Ecuyer-CMRG : RNGkind() restauré",
         identical(RNGkind()[1L], "L'Ecuyer-CMRG") &&
           !exists(".Random.seed", globalenv(), inherits = FALSE))
RNGkind("Mersenne-Twister", "Inversion", "Rejection")

set.seed(3L); avant <- globalenv()$.Random.seed
e <- tryCatch(sous_graine(1L, { runif(2); stop("erreur dans expr") }), error = function(e) e)
verifier("erreur dans expr : l'erreur est propagée", inherits(e, "error"))
verifier("erreur dans expr : .Random.seed restauré",
         identical(globalenv()$.Random.seed, avant))

# Appelant sous sample.kind = "Rounding" : la restauration ne doit émettre
# aucun avertissement (R en émet un à chaque RNGkind(sample.kind =
# "Rounding"), mesuré avant la correction).
suppressWarnings(RNGkind(sample.kind = "Rounding"))
set.seed(3L); avant <- globalenv()$.Random.seed; reglage_avant <- RNGkind()
avertissements <- character(0)
x <- withCallingHandlers(sous_graine(1L, runif(1)), warning = function(w) {
  avertissements <<- c(avertissements, conditionMessage(w)); invokeRestart("muffleWarning")
})
verifier("appelant sous sample.kind = \"Rounding\" : aucun avertissement émis",
         if (length(avertissements)) paste("avertissements :", paste(avertissements, collapse = " ; ")) else TRUE)
verifier("appelant sous sample.kind = \"Rounding\" : RNGkind() et .Random.seed restaurés",
         identical(RNGkind(), reglage_avant) && identical(RNGkind()[3L], "Rounding") &&
           identical(globalenv()$.Random.seed, avant))
RNGkind("Mersenne-Twister", "Inversion", "Rejection")

for (g in list(NA_integer_, 1.5, "1", c(1L, 2L), Inf, 2^31))
  verifier(sprintf("sous_graine(%s) : refus graine_invalide", deparse(g)),
           leve_refus(sous_graine(g, runif(1)), "graine_invalide"))
verifier("sous_graine() sans graine : refus graine_invalide (aucune graine par défaut)",
         leve_refus(sous_graine(expr = runif(1)), "graine_invalide"))

# Restauration de l'état de l'appelant de l'essai.
RNGkind(reglage_initial[1L], reglage_initial[2L], reglage_initial[3L])
if (is.null(etat_initial)) {
  if (exists(".Random.seed", globalenv())) rm(".Random.seed", envir = globalenv())
} else assign(".Random.seed", etat_initial, envir = globalenv())

# --- forme exacte (#23) -------------------------------------------------------

forme_exacte <- tablexp:::forme_exacte
cas_forme <- list(
  list("double nu", 0.95, "double", character(0), TRUE),
  list("double nommé", c(a = 0.95), "double", character(0), FALSE),
  list("double en matrix", matrix(0.95), "double", character(0), FALSE),
  list("double à attribut quelconque", structure(0.95, foo = "x"), "double", character(0), FALSE),
  list("integer sous types double seul", 1L, "double", character(0), FALSE),
  list("integer sous types integer ou double", 1L, c("integer", "double"), character(0), TRUE),
  list("facteur sous type integer (levels, class)", factor("a"), "integer", character(0), FALSE),
  list("chaîne vide character(0)", character(0), "character", character(0), TRUE),
  list("character(0) aux noms character(0)", { x <- character(0); names(x) <- character(0); x },
       "character", character(0), FALSE),
  list("NULL sous type character", NULL, "character", character(0), FALSE),
  list("liste nommée, names admis", list(a = 1), "list", "names", TRUE),
  list("liste nommée, aucun attribut admis", list(a = 1), "list", character(0), FALSE),
  list("liste sans noms, names admis (admis non requis)", list(1), "list", "names", TRUE),
  list("data.frame, names admis", data.frame(a = 1), "list", "names", FALSE),
  list("liste à classe, names admis", structure(list(a = 1), class = "x"), "list", "names", FALSE),
  list("Date, class admis", as.Date("2015-01-01"), "double", "class", TRUE),
  list("Date nommée, class admis", structure(16436, class = "Date", names = "a"), "double", "class", FALSE))
for (k in cas_forme)
  verifier(sprintf("forme_exacte : %s -> %s (valeur calculée à la main)", k[[1]], k[[5]]),
           identical(forme_exacte(k[[2]], k[[3]], k[[4]]), k[[5]]))

# --- liste aux noms exacts et chaîne unique (#48) -------------------------------

liste_aux_noms <- tablexp:::liste_aux_noms
chaine_unique <- tablexp:::chaine_unique
AB <- c("a", "b")
cas_liste <- list(
  list("liste nommée exactement", list(a = 1, b = 2), AB, TRUE),
  list("mêmes noms dans l'autre ordre", list(b = 2, a = 1), AB, TRUE),
  list("éléments de types quelconques (contenu non contrôlé)", list(a = NULL, b = 1:3), AB, TRUE),
  list("liste vide, aucun nom attendu", list(), character(0), TRUE),
  list("élément manquant (un élément)", list(a = 1), AB, FALSE),
  list("élément en trop (trois éléments)", list(a = 1, b = 2, c = 3), AB, FALSE),
  list("nom inconnu à la place d'un nom attendu", list(a = 1, c = 2), AB, FALSE),
  list("nom partiel (ab pour a)", list(ab = 1, b = 2), AB, FALSE),
  list("noms en double (a, a)", list(a = 1, a = 2), AB, FALSE),
  list("noms en double avec b présent (a, a, b)", list(a = 1, a = 2, b = 3), AB, FALSE),
  list("nom vide", setNames(list(1, 2), c("a", "")), AB, FALSE),
  list("nom NA", setNames(list(1, 2), c("a", NA)), AB, FALSE),
  list("nom NA en plus des noms attendus (sort() le retire : la longueur le refuse)",
       setNames(list(1, 2, 3), c("a", "b", NA)), AB, FALSE),
  list("liste sans noms (sort(NULL) lèverait une erreur)", list(1, 2), AB, FALSE),
  list("liste vide, noms attendus", list(), AB, FALSE),
  list("data.frame", data.frame(a = 1, b = 2), AB, FALSE),
  list("liste de classe", structure(list(a = 1, b = 2), class = "x"), AB, FALSE),
  list("liste à attribut quelconque", structure(list(a = 1, b = 2), foo = "x"), AB, FALSE),
  list("vecteur atomique nommé", c(a = 1, b = 2), AB, FALSE),
  list("NULL", NULL, AB, FALSE))
for (k in cas_liste)
  verifier(sprintf("liste_aux_noms : %s -> %s (valeur calculée à la main)", k[[1]], k[[4]]),
           identical(liste_aux_noms(k[[2]], k[[3]]), k[[4]]))

# #100 : un nom non ASCII d'encodage `unknown` (octets UTF-8 de « é » lus sous
# la locale C) ou aux octets invalides (0xC9 seul) ne fait pas lever la
# comparaison, quelle que soit sa position (le tri radix levait « Character
# encoding must be UTF-8, Latin-1 or bytes » en première position, mesuré sur
# l'ancien code ; en seconde position il rendait FALSE). Le résultat est
# évalué sous tryCatch : une erreur est consignée comme échec de l'assertion,
# elle n'interrompt pas le fichier.
E_NAT <- rawToChar(as.raw(c(0xc3, 0xa9)))
E_INV <- rawToChar(as.raw(0xc9))
liste_ou_erreur <- function(x, noms)
  tryCatch(liste_aux_noms(x, noms), error = function(e) paste("erreur :", conditionMessage(e)))
cas_liste_encodage <- list(
  list("nom natif non ASCII en 1re position", setNames(list(1, 2), c(E_NAT, "b")), AB, FALSE),
  list("nom natif non ASCII en 2e position", setNames(list(1, 2), c("a", E_NAT)), AB, FALSE),
  list("octets invalides en 1re position", setNames(list(1, 2), c(E_INV, "b")), AB, FALSE),
  list("octets invalides en 2e position", setNames(list(1, 2), c("a", E_INV)), AB, FALSE),
  list("octets invalides en 1re position, nom attendu b", setNames(list(1, 2), c(E_INV, "b")), c("b", "a"), FALSE),
  list("deux noms non ASCII natifs distincts", setNames(list(1, 2), c(E_NAT, E_INV)), AB, FALSE),
  list("deux mêmes noms aux octets invalides (doublon)", setNames(list(1, 2), c(E_INV, E_INV)), AB, FALSE),
  list("nom UTF-8 déclaré non ASCII en 1re position", setNames(list(1, 2), c("é", "b")), AB, FALSE),
  list("nom natif non ASCII attendu et présent (aucune erreur)", setNames(list(1, 2), c("b", E_NAT)), c(E_NAT, "b"), TRUE),
  list("octets invalides attendus et présents (aucune erreur)", setNames(list(1, 2), c(E_INV, "b")), c("b", E_INV), TRUE))
for (k in cas_liste_encodage)
  verifier(sprintf("liste_aux_noms (#100) : %s -> %s (valeur calculée à la main)", k[[1]], k[[4]]),
           identical(liste_ou_erreur(k[[2]], k[[3]]), k[[4]]))

cas_chaine <- list(
  list("chaîne nue", "a", TRUE),
  list("chaîne d'un blanc (non vide)", " ", TRUE),
  list("chaîne vide", "", FALSE),
  list("NA_character_", NA_character_, FALSE),
  list("NA logique", NA, FALSE),
  list("longueur 2", c("a", "b"), FALSE),
  list("longueur 0", character(0), FALSE),
  list("NULL", NULL, FALSE),
  list("chaîne nommée", c(x = "a"), FALSE),
  list("chaîne de classe", structure("a", class = "x"), FALSE),
  list("chaîne à attribut quelconque", structure("a", foo = "x"), FALSE),
  list("chaîne en matrix", matrix("a"), FALSE),
  list("facteur", factor("a"), FALSE),
  list("nombre", 1, FALSE),
  list("liste d'une chaîne", list("a"), FALSE))
for (k in cas_chaine)
  verifier(sprintf("chaine_unique : %s -> %s (valeur calculée à la main)", k[[1]], k[[3]]),
           identical(chaine_unique(k[[2]]), k[[3]]))

# Témoin du refus nouveau (#48) : refus_tablexp() testait is.character()
# (attributs admis) ; la forme exacte refuse une chaîne nommée, par stop()
# (erreur de programmation du package). Les témoins de table_reference() sont
# dans test_donnees.R.
verifier("refus_tablexp : module, motif ou message nommé -> erreur de programmation (stop())",
         inherits(tryCatch(refus_tablexp(c(m = "donnees"), "a", "x"), error = function(e) e), "simpleError") &&
           inherits(tryCatch(refus_tablexp("donnees", c(m = "a"), "x"), error = function(e) e), "simpleError") &&
           inherits(tryCatch(refus_tablexp("donnees", "a", c(m = "x")), error = function(e) e), "simpleError"))
verifier("refus_tablexp : chaînes nues admises (inchangé)",
         inherits(refus_tablexp("donnees", "a", "x"), "refus_tablexp"))

# Forme exacte de la graine (#43) : integer ou double, aucun attribut. Une
# graine nommée, en matrix ou à attribut rendait le tirage de la graine nue.
for (g in list(c(a = 1), matrix(1L), structure(1, x = 1), structure(1L, class = "x"), array(1, 1L)))
  verifier(sprintf("sous_graine(%s) : refus graine_invalide (forme exacte)", paste(deparse(g), collapse = "")),
           leve_refus(sous_graine(g, runif(1)), "graine_invalide"))
verifier("sous_graine : graines nues 1 et 1L admises, même tirage (0,2655087 sous Mersenne-Twister, Inversion, Rejection)", {
  u1 <- sous_graine(1, runif(1)); u2 <- sous_graine(1L, runif(1))
  identical(u1, u2) && abs(u1 - 0.2655087) < 1e-7
})

# --- neutralisation d'une valeur citée dans un message de refus (#94) ---------
# Attendus calculés à la main : ensemble Cc ∪ Zl ∪ Zp (C0, DEL, C1 dont NEL,
# U+2028, U+2029) écrit <U+XXXX> ; octets d'une chaîne qui n'est pas de
# l'UTF-8 valide écrits <xx> (>= 0x80) ou <U+00XX> (C0, DEL) ; « bytes » sous
# un repère ; marque UTF-8 dès qu'un caractère n'est pas ASCII. Chaînes
# construites par leurs points de code (intToUtf8) ou leurs octets (rawToChar),
# indépendamment de la locale.
neutraliser_citation <- tablexp:::neutraliser_citation
citation_a_neutraliser <- tablexp:::citation_a_neutraliser
u <- function(...) intToUtf8(c(...))
octets_de <- function(...) rawToChar(as.raw(c(...)))
for (k in list(list("VT", 0x0B, "<U+000B>"), list("FF", 0x0C, "<U+000C>"), list("LF", 0x0A, "<U+000A>"),
               list("CR", 0x0D, "<U+000D>"), list("TAB", 0x09, "<U+0009>"), list("SOH", 0x01, "<U+0001>"),
               list("DEL", 0x7F, "<U+007F>"), list("NEL", 0x85, "<U+0085>"), list("U+009F", 0x9F, "<U+009F>"),
               list("U+2028", 0x2028, "<U+2028>"), list("U+2029", 0x2029, "<U+2029>")))
  verifier(sprintf("neutraliser_citation : %s -> %s, ASCII non marqué, une ligne ; prédicat TRUE", k[[1L]], k[[3L]]), {
    r <- neutraliser_citation(u(0x61, k[[2L]], 0x62))
    identical(charToRaw(r), charToRaw(paste0("a", k[[3L]], "b"))) && identical(Encoding(r), "unknown") &&
      isTRUE(citation_a_neutraliser(u(0x61, k[[2L]], 0x62)))
  })
verifier("neutraliser_citation : ensemble de 66 points de code représentables de U+0001 à U+FFFF (Cc, Zl, Zp ; U+0000 hors chaîne R)", {
  k <- setdiff(1:0xFFFF, 0xD800:0xDFFF)
  n <- k[vapply(k, function(i) citation_a_neutraliser(intToUtf8(i)), NA)]
  identical(n, c(1:0x1F, 0x7F:0x9F, 0x2028L, 0x2029L))
})
verifier("neutraliser_citation : caractères de format (ZWJ U+200D, U+202E, U+FEFF) et « é » cités tels quels, marqués UTF-8 ; prédicat FALSE", {
  s <- c(u(0x61, 0x200D, 0x62), u(0x202E, 0x61), u(0xFEFF), u(0xE9))
  r <- neutraliser_citation(s)
  identical(lapply(r, charToRaw), lapply(s, charToRaw)) && all(Encoding(r) == "UTF-8") &&
    identical(citation_a_neutraliser(s), rep(FALSE, 4L))
})
verifier("neutraliser_citation : NA reste NA, ASCII inchangé, vecteur sans noms, prédicat FALSE pour NA", {
  r <- neutraliser_citation(c(a = NA, b = "x y"))
  identical(r, c(NA_character_, "x y")) && identical(citation_a_neutraliser(c(NA, "x y")), c(FALSE, FALSE))
})
verifier("neutraliser_citation : chaîne « bytes » -> repère « <chaîne d'encodage bytes> » marqué UTF-8 ; prédicat TRUE", {
  b <- octets_de(0x6d, 0x0b, 0xe9); Encoding(b) <- "bytes"
  r <- neutraliser_citation(b)
  identical(charToRaw(r), charToRaw(u(0x3c, utf8ToInt("cha"), 0xee, utf8ToInt("ne d'encodage bytes>")))) &&
    identical(Encoding(r), "UTF-8") && isTRUE(citation_a_neutraliser(b))
})
verifier("neutraliser_citation : octets qui ne sont pas de l'UTF-8 valide -> <xx> et <U+00XX>, ASCII ; prédicat TRUE", {
  s <- octets_de(0xe2, 0x61, 0x0b, 0xe9, 0x7f)
  r <- neutraliser_citation(s)
  identical(r, "<e2>a<U+000B><e9><U+007F>") && identical(Encoding(r), "unknown") && isTRUE(citation_a_neutraliser(s))
})
verifier("neutraliser_citation : chaîne marquée latin-1 « âge » convertie, marquée UTF-8 ; prédicat FALSE", {
  s <- octets_de(0xe2, 0x67, 0x65); Encoding(s) <- "latin1"
  r <- neutraliser_citation(s)
  identical(charToRaw(r), as.raw(c(0xc3, 0xa2, 0x67, 0x65))) && identical(Encoding(r), "UTF-8") &&
    identical(citation_a_neutraliser(s), FALSE)
})
verifier("neutraliser_citation : UTF-8 valide non marqué (« é » natif) lu en UTF-8, marqué ; non character converti", {
  s <- octets_de(0xc3, 0xa9); Encoding(s) <- "unknown"
  r <- neutraliser_citation(s)
  identical(charToRaw(r), as.raw(c(0xc3, 0xa9))) && identical(Encoding(r), "UTF-8") &&
    identical(neutraliser_citation(3L), "3")
})
verifier("neutraliser_citation : idempotente (une citation neutralisée n'est plus à neutraliser)", {
  s <- c(u(0x61, 0x0B, 0x85, 0x2028, 0xE9), octets_de(0xe2, 0x0c))
  r <- neutraliser_citation(s)
  identical(neutraliser_citation(r), r) && identical(citation_a_neutraliser(r), c(FALSE, FALSE))
})

# noms_bytes() (#114) : positions des noms d'encodage bytes, sans traduction
# (Encoding() ne lève pas), integer(0) sans noms ou sans nom bytes.
verifier("noms_bytes : positions des noms bytes (début, milieu, fin), integer(0) sans noms, sans nom bytes, NA ou ASCII", {
  b <- octets_de(0xe9); Encoding(b) <- "bytes"
  noms_bytes <- tablexp:::noms_bytes
  identical(noms_bytes(setNames(list(1, 2, 3), c(b, "a", "b"))), 1L) &&
    identical(noms_bytes(setNames(list(1, 2, 3), c("a", b, "b"))), 2L) &&
    identical(noms_bytes(setNames(list(1, 2, 3), c("a", "b", b))), 3L) &&
    identical(noms_bytes(setNames(list(1, 2, 3), c(b, "a", b))), c(1L, 3L)) &&
    identical(noms_bytes(list(1, 2)), integer(0)) && identical(noms_bytes(NULL), integer(0)) &&
    identical(noms_bytes(setNames(list(1, 2), c("a", NA))), integer(0)) &&
    identical(noms_bytes(setNames(list(1), u(0xe9))), integer(0)) &&
    # classe d'encodage bytes : names() dispatcherait et lèverait, attr() non
    identical(noms_bytes(structure(list(a = 1), class = b)), integer(0)) &&
    identical(noms_bytes(structure(setNames(list(1, 2), c("a", b)), class = b)), 2L)
})

# a_classe(), classe_bytes() et lire_champ() (#128) : lectures de la classe et
# d'un champ par nom qui ne lèvent pas sur une classe ou un nom d'encodage
# bytes, là où inherits(), names(), length() et x[["champ"]] lèvent « translating
# strings with "bytes" encoding is not allowed ». Contre-épreuve incluse : les
# lectures usuelles lèvent bien sur les mêmes objets (sinon le test ne prouve rien).
verifier("a_classe : classe lue par attr(), sans erreur sur une classe bytes ; équivaut à inherits() sinon", {
  b <- octets_de(0xe9); Encoding(b) <- "bytes"
  a_classe <- tablexp:::a_classe
  x <- structure(list(a = 1), class = b)
  y <- structure(1L, levels = "a", class = c("factor", b))
  inherits(tryCatch(inherits(x, "construction"), error = function(e) e), "error") &&
    identical(a_classe(x, "construction"), FALSE) && identical(a_classe(x, "factor"), FALSE) &&
    identical(a_classe(y, "factor"), TRUE) && identical(a_classe(y, b), TRUE) &&
    identical(a_classe(structure(1, class = "construction"), "construction"), TRUE) &&
    identical(a_classe(structure(list(), class = c("a", "data.frame")), "data.frame"), TRUE) &&
    identical(a_classe(list(a = 1), "construction"), FALSE) && identical(a_classe(NULL, "construction"), FALSE) &&
    identical(a_classe(data.frame(a = 1), "data.frame"), is.data.frame(data.frame(a = 1)))
})
verifier("classe_bytes : TRUE si un élément de la classe est bytes (toute position), FALSE sinon ; sans erreur", {
  b <- octets_de(0xe9); Encoding(b) <- "bytes"
  classe_bytes <- tablexp:::classe_bytes
  identical(classe_bytes(structure(1, class = b)), TRUE) &&
    identical(classe_bytes(structure(1, class = c("a", b))), TRUE) &&
    identical(classe_bytes(structure(1, class = c(b, "a"))), TRUE) &&
    identical(classe_bytes(structure(1, class = "a")), FALSE) &&
    identical(classe_bytes(structure(1, class = u(0xe9))), FALSE) &&
    identical(classe_bytes(1), FALSE) && identical(classe_bytes(NULL), FALSE) &&
    identical(classe_bytes(setNames(list(1), b)), FALSE) &&
    identical(classe_bytes(data.frame(a = 1)), FALSE)
})
verifier("lire_champ : champ lu par nom sans erreur sur un nom ou une classe bytes (toute position) ; NULL si absent ; premier de ce nom", {
  b <- octets_de(0xe9); Encoding(b) <- "bytes"
  lire_champ <- tablexp:::lire_champ
  l <- setNames(list(1, 2, 3), c("a", b, "c"))
  l0 <- setNames(list(1, 2, 3), c(b, "a", "c"))
  lc <- structure(list(a = 1, c = 3), class = b)
  inherits(tryCatch(l[["c"]], error = function(e) e), "error") &&
    inherits(tryCatch(l0[["a"]], error = function(e) e), "error") &&
    inherits(tryCatch(lc[["a"]], error = function(e) e), "error") &&
    identical(lire_champ(l, "c"), 3) && identical(lire_champ(l, "a"), 1) && identical(lire_champ(l, b), 2) &&
    identical(lire_champ(l0, "a"), 2) && identical(lire_champ(l0, "c"), 3) &&
    identical(lire_champ(lc, "c"), 3) && is.null(lire_champ(lc, "z")) &&
    is.null(lire_champ(l, "z")) && is.null(lire_champ(list(1), "a")) && is.null(lire_champ(NULL, "a")) &&
    identical(lire_champ(list(a = 1, a = 2), "a"), 1) &&
    identical(lire_champ(list(abc = 1), "a"), NULL) &&
    identical(lire_champ(data.frame(x = 1:2, y = 3:4), "y"), 3:4)
})

# lire_chemin() (#301, N3 ; variante (A), M520) : seul assistant de parcours par
# chemin, par lire_champ() ; présence et valeur ; tout ancêtre liste traversé,
# de classe quelconque, « bytes » comprise. Contre-épreuve : la lecture par
# names() et [[ ]] (celle de lire_racine(), supprimée) lève sur une classe ou un
# nom bytes, et dispatche [[ ]] sur une classe qui le définit.
verifier("lire_chemin : présence et valeur par lire_champ() ; absent si segment manquant ou ancêtre non liste ; présent de valeur NULL ; ancêtre de classe bytes ou à méthode [[ traversé sans dispatch ; premier de ce nom", {
  b <- octets_de(0xe9); Encoding(b) <- "bytes"
  lire_chemin <- tablexp:::lire_chemin
  absent <- list(present = FALSE, valeur = NULL)
  vu <- function(v) list(present = TRUE, valeur = v)
  lb <- structure(list(a = list(c = 3)), class = b)
  ln <- setNames(list(1, list(c = 3)), c(b, "a"))
  # Méthode définie dans globalenv() (le dispatch depuis le package ne voit pas le
  # cadre local de verifier()), puis retirée.
  assign("[[.kk_test", function(x, i) "dispatch", envir = globalenv())
  lk <- structure(list(a = 1), class = "kk_test")
  tryCatch(
  inherits(tryCatch(lb[["a"]], error = function(e) e), "error") &&
    inherits(tryCatch(names(lb), error = function(e) e), "error") &&
    inherits(tryCatch(ln[["a"]], error = function(e) e), "error") && identical(lk[["a"]], "dispatch") &&
    identical(lire_chemin(list(a = list(b = 1)), c("a", "b")), vu(1)) &&
    identical(lire_chemin(list(a = list(b = 1)), "a"), vu(list(b = 1))) &&
    identical(lire_chemin(list(a = 1), character(0)), vu(list(a = 1))) &&
    identical(lire_chemin(list(a = list(b = 1)), c("a", "z")), absent) &&
    identical(lire_chemin(list(a = c(b = 1)), c("a", "b")), absent) &&
    identical(lire_chemin(NULL, "a"), absent) &&
    identical(lire_chemin(list(a = list(b = NULL)), c("a", "b")), vu(NULL)) &&
    identical(lire_chemin(lb, c("a", "c")), vu(3)) &&
    identical(lire_chemin(list(x = lb), c("x", "a", "c")), vu(3)) &&
    identical(lire_chemin(ln, c("a", "c")), vu(3)) &&
    identical(lire_chemin(lk, "a"), vu(1)) &&
    identical(lire_chemin(list(a = 1, a = 2), "a"), vu(1)) &&
    identical(lire_chemin(list(abc = 1), "a"), absent) &&
    identical(lire_chemin(list(d = data.frame(x = 1:2, y = 3:4)), c("d", "y")), vu(3:4)),
  finally = rm("[[.kk_test", envir = globalenv()))
})

# --- niveau_admis() (#449, M739 ; avis de forme F449) -------------------------

verifier("niveau_admis() (#449) : vrai sur 2^-1074, 0,5, 0,95, 0,99 et 1 - 2^-52 ; faux sur 1 - 2^-53, 1 et 1 + 2^-52 (borne exacte 1 - .Machine$double.eps ; mutation : garde niveau >= 1, ou seuil inventé)", {
  niveau_admis <- tablexp:::niveau_admis
  vrai <- c(2^-1074, 0.5, 0.95, 0.99, 1 - 2^-52); faux <- c(1 - 2^-53, 1, 1 + 2^-52)
  identical(.Machine$double.eps, 2^-52) &&
    all(vapply(vrai, function(v) identical(niveau_admis(v), TRUE), NA)) &&
    all(vapply(faux, function(v) identical(niveau_admis(v), FALSE), NA)) &&
    identical((1 + (1 - 2^-53)) / 2, 1) && (1 + (1 - 2^-52)) / 2 < 1
})
verifier("niveau_admis() (#449) : faux, jamais NA, hors du domaine ou de la forme (0, négatif, NA_real_, NaN, Inf, NA, 1L, double nommé, matrice, attribut, longueur 2, longueur 0, chaîne)", {
  niveau_admis <- tablexp:::niveau_admis
  hors <- list(0, -0.1, NA_real_, NaN, Inf, -Inf, NA, 1L, c(a = 0.95), matrix(0.95), structure(0.95, foo = "x"),
               c(0.9, 0.95), numeric(0), "0.95", NULL, TRUE)
  all(vapply(hors, function(v) identical(niveau_admis(v), FALSE), NA))
})

# --- decrement_sous_seuil() (#603 ; avis de forme (0'') de B67, F1 (a), M1116) --

verifier("decrement_sous_seuil() (#603) : table de vérité ; vrai si et seulement si le décrément est fini et au plus le seuil (seuil 1e-6 : 0, 1e-7 et l'égalité au seuil vrais ; 1e-6 + 2^-72, 1e-5, Inf, -Inf, NaN et NA_real_ faux ; TRUE ou FALSE, jamais NA) (valeur calculée à la main)", {
  ds <- tablexp:::decrement_sous_seuil
  s <- 1e-6
  vrai <- c(0, 1e-7, s)
  faux <- c(s + 2^-72, 1e-5, Inf, -Inf, NaN, NA_real_)
  (s + 2^-72) > s &&
    all(vapply(vrai, function(d) identical(ds(d, s), TRUE), NA)) &&
    all(vapply(faux, function(d) identical(ds(d, s), FALSE), NA))
})
