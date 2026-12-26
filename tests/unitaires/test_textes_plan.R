# -----------------------------------------------------------------------------
#  tests/unitaires/test_textes_plan.R : textes du plan non convertibles en
#  UTF-8, refusés dès valider_plan() (issue #634 ; spécification
#  d'actuary-approfondi, docs/recherche/2026-12-25-b74-specification-actuary.md,
#  § 6, cas P1 à P4)
#
#  Attendus : valeurs écrites à la main (motif, message, chemin, positions,
#  motif de l'écrivain). Vingt champs admettent une chaîne fautive jusqu'au
#  dernier contrôle : les dix-neuf du recensement (§ 6.2), portés par PLAN_19,
#  et comparaison/cle_sexe, porté par PLAN_R23 (sous table_unique, PLAN_19 n'a
#  pas de désignateur de sexe). Les deux plans viennent de
#  tests/reference/outils_reference.R ; les modalités de segment et les textes
#  de PLAN_19 sont accentués, pour que les contrôles antérieurs comparent une
#  chaîne fautive à du non ASCII. La construction et le rejeu portent sur un petit jeu
#  d'agrégats écrit à la main : un refus du plan y précède tout contrôle des
#  données. Témoins de mutation : chaque test nomme la mutation qui le fait
#  échouer.
# -----------------------------------------------------------------------------

REF <- new.env()
for (e_ in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8", keep.source = FALSE))
  eval(e_, REF)
rm(e_)

MOTIF <- "texte_plan_non_convertible"
MESSAGE <- function(champ, elements) sprintf(paste(
  "Champ « %s » du plan : une chaîne ne se convertit pas en UTF-8 valide sans deviner son encodage (élément(s) %s) :",
  "elle n'est pas retenue. Vérifier l'encodage déclaré de la chaîne (fonction Encoding() de R), ou celui du fichier",
  "dont elle vient."), champ, elements)

# « c », 0xe9, « d » : latin-1 valide, UTF-8 invalide ; sans codage déclaré, la
# locale décide (indéterminée sous la locale C, latin-1 admis sous une locale
# latin-1, où le cas ne s'essaie pas).
fautive <- function(codage) { x <- rawToChar(as.raw(c(0x63, 0xe9, 0x64))); Encoding(x) <- codage; x }
ECARTS <- list(bytes = list(fautive("bytes"), "chaine_codage_bytes"),
               "UTF-8 invalide" = list(fautive("UTF-8"), "chaine_non_utf8"))
if (!isTRUE(l10n_info()[["Latin-1"]]))
  ECARTS[["sans codage déclaré"]] <- list(fautive("unknown"),
                                          if (isTRUE(l10n_info()[["UTF-8"]])) "chaine_non_utf8"
                                          else "chaine_codage_indetermine")
BYTES <- ECARTS$bytes[[1L]]
FAUX <- ECARTS[["UTF-8 invalide"]][[1L]]
latin1 <- function(x) iconv(x, "UTF-8", "latin1")

# --- plans portant les vingt champs ---------------------------------------------------

SEG_A <- "a\u00e8"; SEG_B <- "b\u00e8"; TEXTE <- "\u00e9tude"
plan_19 <- function() {
  pl <- REF$plans_reference()
  etapes <- function(id, nom) pl[[id]]$plan$etapes[[nom]]
  p <- pl$R20$plan
  p$segmentation <- c("sexe", "segment")
  p$graine <- 1
  f <- etapes("R20", "fermeture")
  f$cle_segment <- c(SEG_A, SEG_A)
  f$provenance_age_fin_table <- f$provenance_force_terminale <- c(TEXTE, TEXTE)
  tu <- etapes("R26", "table_unique")
  tu$cle_segment <- SEG_A
  tu$structure_cle_segment <- rep(SEG_A, length(tu$structure_age))
  tu$provenance_poids_hommes <- tu$structure_provenance <- TEXTE
  m <- etapes("R26", "marge")
  m$cle_segment <- SEG_A; m$provenance_facteur <- TEXTE
  coh <- etapes("R15", "coherence_regularite")
  coh$ordre_variable <- "segment"; coh$ordre_superieur <- SEG_A; coh$ordre_inferieur <- SEG_B
  k <- etapes("R27", "comparaison")
  k$cle_sexe <- character(0); k$cle_segment <- rep(SEG_A, length(k$comparaison))
  k$methode_fermeture_comparaison <- "coale_kisker"
  k$fermeture_age_min_ajustement <- k$fermeture_age_max_ajustement <- NULL
  k$fermeture_age_terminal <- c(120, 120); k$fermeture_force_terminale <- c(1, 1)
  k$fermeture_provenance_age_fin_table <- k$fermeture_provenance_force_terminale <- c(TEXTE, TEXTE)
  k$fermeture_decalage_debut_fenetre_pente <- c(-4, -4); k$fermeture_decalage_fin_fenetre_pente <- c(3, 3)
  p$etapes <- list(donnees = p$etapes$donnees, exposition = p$etapes$exposition, brut = p$etapes$brut,
                   positionnement = etapes("R10", "positionnement"), fermeture = f, table_unique = tu, marge = m,
                   coherence_regularite = coh, validation = etapes("R10", "validation"), comparaison = k)
  p
}
PLAN_19 <- plan_19()
PLAN_R23 <- REF$plans_reference()$R23$plan
# Champ sous `etapes`, position rendue fautive ; `bytes` : motif qui refusait
# déjà la chaîne « bytes » et reste le sien (cas P4).
champ <- function(etape, nom, position = 1L, bytes = NULL, avant = identity, plan = PLAN_19)
  list(etape = etape, nom = nom, position = position, bytes = bytes, avant = avant, plan = plan)
CHAMPS <- list(
  champ("marge", "provenance_facteur"),
  champ("fermeture", "provenance_age_fin_table", 2L),
  champ("fermeture", "provenance_force_terminale", 2L),
  champ("table_unique", "provenance_poids_hommes"),
  champ("table_unique", "structure_provenance"),
  champ("comparaison", "comparaison", 8L, "comparaison_lignes_invalides"),
  champ("comparaison", "fermeture_provenance_age_fin_table", 2L),
  champ("comparaison", "fermeture_provenance_force_terminale", 2L),
  # La validation d'une table positionnée cite la clé du positionnement : la
  # même chaîne aux deux champs, le premier dans l'ordre du plan étant cité.
  champ("positionnement", "table_reference",
        avant = function(q) { q$etapes$validation$table_reference <- q$etapes$positionnement$table_reference; q }),
  champ("validation", "table_reference",
        avant = function(q) { q$etapes$validation$relation_table <- "independante"; q }),
  champ("coherence_regularite", "tables_reference"),
  champ("comparaison", "table", 1L, "comparaison_lignes_invalides"),
  champ("fermeture", "cle_segment", 2L),
  champ("table_unique", "cle_segment"),
  champ("marge", "cle_segment"),
  champ("comparaison", "cle_segment", 8L, "comparaison_lignes_invalides"),
  champ("table_unique", "structure_cle_segment", 8L),
  champ("coherence_regularite", "ordre_superieur"),
  champ("coherence_regularite", "ordre_inferieur"),
  # Seule ligne de sa comparaison : aucune incohérence ne la refuse avant.
  champ("comparaison", "cle_sexe", 8L, "comparaison_lignes_invalides", plan = PLAN_R23))
# Plan du champ `k`, dont la position voulue porte `valeur`.
plan_fautif <- function(k, valeur) {
  q <- k$plan
  q$etapes[[k$etape]][[k$nom]][k$position] <- valeur
  k$avant(q)
}

# --- construction et rejeu ------------------------------------------------------------

AGES <- 40:95
JEU <- data.frame(sexe = rep(c("H", "F"), each = length(AGES)), age = as.double(c(AGES, AGES)),
                  exposition_centrale = rep(round(2000 * exp(-0.03 * (AGES - 40)), 3), 2L), stringsAsFactors = FALSE)
JEU$evenements <- round(JEU$exposition_centrale * (2e-4 + 2.5e-5 * 1.1^JEU$age))
JEU$exposition_initiale <- JEU$exposition_centrale + JEU$evenements / 2
ROLES <- c(sexe = "sexe", age = "age", evenements = "evenements", exposition_initiale = "exposition_initiale",
           exposition_centrale = "exposition_centrale")
q_ref <- function(f) -expm1(-f * (2e-4 + 2.5e-5 * 1.1^(0:120)))
TABLES <- list(tv = table_reference(data.frame(age = rep(0:120, 2L), sexe = rep(c("H", "F"), each = 121L),
                                               qx = c(q_ref(1.2), q_ref(0.7)), stringsAsFactors = FALSE),
                                    "table écrite à la main", "importee", "valeurs écrites dans le test"))
plan_court <- function(provenance = c("sans marge", "majoration déclarée"))
  list(transition = list(depart = "vivant", arrivee = "deces"),
       periode = list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31")), delai_declaration = 0,
       segmentation = "sexe",
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                             usage_declare = character(0)),
       etapes = list(donnees = list(exclusions = character(0)),
                     exposition = list(convention = "dernier_anniversaire", par_annee = FALSE),
                     positionnement = list(methode = "smr", table_reference = "tv", plage_ages = c(40, 90),
                                           niveau = 0.95),
                     marge = list(echelle = "qx", cle_sexe = c("H", "F"), cle_segment = character(0),
                                  facteur = c(1, 1.2), provenance_facteur = provenance,
                                  taux_techniques = c(0, 0.02), convention_paiement = "a_echoir")))
construire <- function(p) construire_table(JEU, ROLES, p, tables_reference = TABLES)
X <- construire(plan_court())
rejouer <- function(p) { f <- X$fiche; f$plan <- p; rejouer_fiche(JEU, f, tables_reference = TABLES) }

# Refus (module, motif, message, details), ou description de ce qui s'est passé.
issue <- function(expr) tryCatch({ force(expr); "admis" },
                                 refus_tablexp = function(r) list(r$module, r$motif, conditionMessage(r), r$details),
                                 error = function(e) paste("erreur de R :", conditionMessage(e)))
motif_de <- function(r) if (is.list(r)) r[[2L]] else r
attendu <- function(chemin, positions, ecriture)
  list("construire_table", MOTIF, MESSAGE(chemin, paste(positions, collapse = ", ")),
       list(champ = chemin, elements = positions, motif_ecriture = ecriture))

# --- témoins --------------------------------------------------------------------------

verifier("#634 témoin : les plans des vingt champs sont admis, chaque champ présent à la position essayée", {
  presents <- vapply(CHAMPS, function(k) length(k$plan$etapes[[k$etape]][[k$nom]]) >= k$position, NA)
  length(CHAMPS) == 20L && all(presents) && identical(issue(valider_plan(PLAN_19)), "admis") &&
    identical(issue(valider_plan(PLAN_R23)), "admis")
})

# --- P4 : les vingt champs, sous les trois écarts -----------------------------------------

for (k in CHAMPS) {
  chemin <- paste("etapes", k$etape, k$nom, sep = "/")
  verifier(sprintf("#634 P4 %s : refus sous chaque écart de codage, par valider_plan(), construire_table() et rejouer_fiche() (valeur écrite à la main ; mutations : récursion arrêtée, position fausse, champ oublié, appel retiré)", chemin), {
    ecarts <- vapply(names(ECARTS), function(e) {
      q <- plan_fautif(k, ECARTS[[e]][[1L]])
      r <- list(issue(valider_plan(q)), issue(construire(q)), issue(rejouer(q)))
      if (e == "bytes" && !is.null(k$bytes)) ok <- all(vapply(r, function(x) identical(motif_de(x), k$bytes), NA))
      else ok <- all(vapply(r, identical, NA, attendu(chemin, k$position, ECARTS[[e]][[2L]])))
      if (ok) "" else sprintf("%s : %s", e, paste(unique(vapply(r, motif_de, "")), collapse = ", "))
    }, "")
    if (all(ecarts == "")) TRUE else paste(ecarts[ecarts != ""], collapse = " ; ")
  })
}
verifier("#634 plusieurs éléments fautifs : tous les rangs du champ, dans le message et dans details (valeur écrite à la main ; mutation : premier élément seul)", {
  q <- PLAN_19; q$etapes$fermeture$provenance_age_fin_table <- c(FAUX, FAUX)
  identical(issue(valider_plan(q)), attendu("etapes/fermeture/provenance_age_fin_table", 1:2, "chaine_non_utf8"))
})
verifier("#634 dix puis onze éléments fautifs : le message cite dix rangs au plus, puis « et suivants », details$elements les porte tous (valeur écrite à la main ; mutations : liste non tronquée, suffixe dès dix, rangs 1 à 10 cités, details tronqués)", {
  all(vapply(list(list(11L, "2, 3, 4, 5, 6, 7, 8, 9, 10, 11"),
                  list(12L, "2, 3, 4, 5, 6, 7, 8, 9, 10, 11 et suivants")), function(k) {
    n <- k[[1L]]
    q <- PLAN_19
    tu <- q$etapes$table_unique
    tu$structure_age <- as.double(seq(60, by = 1, length.out = n))
    tu$structure_effectif_hommes <- tu$structure_effectif_femmes <- rep(100, n)
    # Première ligne saine : les rangs fautifs vont de 2 à n.
    tu$structure_cle_segment <- c(SEG_A, rep(FAUX, n - 1L))
    q$etapes$table_unique <- tu
    identical(issue(valider_plan(q)), list("construire_table", MOTIF,
      MESSAGE("etapes/table_unique/structure_cle_segment", k[[2L]]),
      list(champ = "etapes/table_unique/structure_cle_segment", elements = 2:n, motif_ecriture = "chaine_non_utf8")))
  }, NA))
})
verifier("#634 deux champs fautifs : le premier dans l'ordre du plan est cité (mutation : parcours inversé, ou dernier écart retenu)", {
  q <- PLAN_19
  q$etapes$comparaison$fermeture_provenance_age_fin_table[1L] <- FAUX
  q$etapes$marge$provenance_facteur[1L] <- FAUX
  a <- issue(valider_plan(q))
  # Étapes réordonnées, hors de ce que valider_plan() admet : l'ordre reçu fait foi.
  q$etapes <- q$etapes[c("comparaison", setdiff(names(q$etapes), "comparaison"))]
  b <- issue(tablexp:::controler_textes_plan(q))
  identical(a[[4L]]$champ, "etapes/marge/provenance_facteur") &&
    identical(b[[4L]]$champ, "etapes/comparaison/fermeture_provenance_age_fin_table")
})

# --- priorité des refus existants -----------------------------------------------------

verifier("#634 un refus existant du plan, même d'une étape postérieure au champ fautif, garde la priorité (mutation : contrôle des textes appelé avant la fin de valider_plan())", {
  q <- PLAN_19
  q$etapes$fermeture$provenance_age_fin_table[1L] <- FAUX
  q$etapes$comparaison$convention_paiement <- "jamais"
  identical(motif_de(issue(valider_plan(q))), "comparaison_convention_invalide")
})
verifier("#634 désignateurs « bytes » à la fermeture et à la table unique, âge de départ dans la zone fermée : age_depart_zone_fermee, inchangé (mutation : désignateur « bytes » écarté même face à un « bytes »)", {
  q <- PLAN_19
  q$etapes$fermeture$cle_segment <- c(BYTES, BYTES)
  q$etapes$table_unique$cle_segment <- BYTES
  q$etapes$table_unique$age_depart <- 90
  identical(motif_de(issue(valider_plan(q))), "age_depart_zone_fermee")
})
verifier("#634 désignateurs accentués valides en UTF-8 à la fermeture et à la table unique, âge de départ dans la zone fermée : age_depart_zone_fermee (mutation : tout désignateur d'encodage déclaré écarté)", {
  q <- PLAN_19
  q$etapes$table_unique$age_depart <- 90
  identical(Encoding(c(q$etapes$fermeture$cle_segment, q$etapes$table_unique$cle_segment)), rep("UTF-8", 3L)) &&
    identical(motif_de(issue(valider_plan(q))), "age_depart_zone_fermee")
})
verifier("#634 désignateur « bytes » à la fermeture face au désignateur accentué de la table unique, UTF-8 ou latin-1 : refus nommé, aucune erreur de R (mutation : comparaison %in% sur le désignateur « bytes »)", {
  all(vapply(list(SEG_A, latin1(SEG_A)), function(s) {
    q <- PLAN_19
    q$etapes$fermeture$cle_segment <- c(BYTES, BYTES)
    q$etapes$table_unique$cle_segment <- s
    identical(issue(valider_plan(q)), attendu("etapes/fermeture/cle_segment", 1:2, "chaine_codage_bytes"))
  }, NA))
})

# --- P1, P2 : aucune étape exécutée ---------------------------------------------------

# Nombre d'appels des fonctions d'étape pendant expr, compté par trace() sur
# l'espace de noms installé.
etapes_executees <- function(expr) {
  ns <- asNamespace("tablexp")
  cpt <- new.env(); cpt$n <- 0L
  fonctions <- tablexp:::ETAPES$fonction
  for (nom in fonctions)
    suppressMessages(trace(nom, tracer = bquote(assign("n", get("n", envir = .(cpt)) + 1L, envir = .(cpt))),
                           print = FALSE, where = ns))
  on.exit(for (nom in fonctions) suppressMessages(untrace(nom, where = ns)))
  r <- issue(expr)
  list(n = cpt$n, issue = r)
}
for (cas in list(list("P1 construire_table()", construire), list("P2 rejouer_fiche()", rejouer)))
  verifier(sprintf("#634 %s : provenance du facteur en octets 63 e9 64 marqués UTF-8, refus sans aucune étape exécutée ; contre-épreuve : le plan admis en exécute (valeur écrite à la main ; mutation : refus reporté à l'empreinte)", cas[[1L]]), {
    q <- plan_court(c("sans marge", FAUX))
    a <- etapes_executees(cas[[2L]](q))
    b <- etapes_executees(cas[[2L]](plan_court()))
    identical(a$n, 0L) && identical(a$issue, attendu("etapes/marge/provenance_facteur", 2L, "chaine_non_utf8")) &&
      b$n > 0L && identical(b$issue, "admis")
  })

# --- P3 : textes accentués admis ------------------------------------------------------

verifier("#634 P3 « étude » en latin-1 déclaré ou en UTF-8 : admis à la construction et au rejeu de la fiche relue (mutation : latin-1 refusé, ou tout non ASCII refusé)", {
  all(vapply(list(TEXTE, latin1(TEXTE)), function(t) {
    x <- construire(plan_court(c("sans marge", t)))
    identical(issue(rejouer_fiche(JEU, lire_fiche(ecrire_fiche(x$fiche)), tables_reference = TABLES)), "admis")
  }, NA))
})
verifier("#634 les vingt champs en latin-1 déclaré (textes, désignateurs de segment et de sexe) : admis par valider_plan() (mutation : latin-1 refusé)", {
  conv <- function(x) if (is.list(x)) { x[] <- lapply(x, conv); x } else if (is.character(x)) latin1(x) else x
  q <- PLAN_19; q$etapes <- conv(q$etapes)
  r <- PLAN_R23; r$etapes$comparaison$cle_sexe[8L] <- latin1("\u00e9")
  identical(Encoding(c(q$etapes$marge$provenance_facteur, r$etapes$comparaison$cle_sexe[8L])), c("latin1", "latin1")) &&
    identical(issue(valider_plan(q)), "admis") && identical(issue(valider_plan(r)), "admis")
})

# --- la fonction : noms, chemins, lecture par position --------------------------------
# Aucun champ du plan n'admet de noms fautifs jusqu'au dernier contrôle (un
# motif existant les refuse avant) : la règle des noms s'éprouve sur la
# fonction.

textes <- function(x) issue(tablexp:::controler_textes_plan(x))
verifier("#634 noms d'une liste ou d'un vecteur : chemin « @noms » de l'objet et rangs fautifs (valeur écrite à la main ; mutation : noms non contrôlés)", {
  l <- structure(list(1, 2), names = c("a", FAUX))
  v <- structure(c("x", "y"), names = c(BYTES, "b"))
  n <- structure(c(1, 2), names = c("a", FAUX))
  identical(textes(l), attendu("@noms", 2L, "chaine_non_utf8")) &&
    identical(textes(list(etapes = list(x = v))), attendu("etapes/x/@noms", 1L, "chaine_codage_bytes")) &&
    identical(textes(list(x = n)), attendu("x/@noms", 2L, "chaine_non_utf8"))
})
verifier("#634 les noms sont contrôlés avant les valeurs (mutation : ordre inversé)", {
  identical(textes(list(x = structure(FAUX, names = FAUX))), attendu("x/@noms", 1L, "chaine_non_utf8"))
})
verifier("#634 éléments lus par position, sous une liste sans noms ou aux noms en double : segment « [i] » du chemin (valeur écrite à la main ; mutation : lecture par nom)", {
  identical(textes(list(a = list("x", FAUX))), attendu("a/[2]", 1L, "chaine_non_utf8")) &&
    identical(textes(list(a = "x", a = FAUX)), attendu("[2]", 1L, "chaine_non_utf8"))
})
verifier("#634 valeurs autres que des chaînes (nombres, dates, logiques, NULL, NA, vide) : aucun refus", {
  identical(textes(list(a = 1, b = as.Date("2020-01-01"), c = TRUE, d = NULL, e = NA_character_, f = character(0),
                        g = list())), "admis")
})
