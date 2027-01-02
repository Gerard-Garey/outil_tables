# -----------------------------------------------------------------------------
#  tests/unitaires/test_rapport_suivi.R : rapport figé, texte de la fiche et rejeu
#  d'un suivi d'expérience (issue #661 ; ADR 0029, points 10 et 11 et seconde
#  annotation, (y) à (ag))
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : drapeaux, sections, mentions attendues par cas,
#    motifs, modules et fragments des refus, en-tête de la fiche ;
#  - identité exacte (identical()) : octets de deux rendus, aller-retour de la
#    fiche, objet rejoué contre l'objet d'origine.
#  Jeux, tables et plans : ceux de test_suivi.R, dont ce fichier évalue la partie qui
#  précède le premier test, sans copie. Expressions proscrites :
#  expressions_proscrites_suivi.R. Déclarations neutres dans tous les cas.
# -----------------------------------------------------------------------------

cible_ <- environment()
local({
  sys.source(file.path(RACINE, "tests", "controles", "lecture_utf8.R"), envir = environment())
  lire <- function(f) analyser_fichier(file.path(RACINE, "tests", "unitaires", f), FALSE)
  for (e in lire("test_suivi.R")) {
    if (is.call(e) && identical(e[[1L]], as.name("verifier"))) break
    eval(e, cible_)
  }
  for (e in lire("expressions_proscrites_suivi.R")) eval(e, cible_)
})
rm(cible_)
interne <- function(nom) get(nom, envir = asNamespace("tablexp"), inherits = FALSE)
M_ <- interne("MENTIONS_RAPPORT_SUIVI")
SECTIONS <- interne("SECTIONS_RAPPORT_SUIVI")

# --- cas ----------------------------------------------------------------------------

# Empreinte du résultat d'un suivi refaite : seul le contrôle qui suit l'intégrité est exercé.
# retirer() d'un élément du premier niveau, classe gardée.
sans <- function(x, chemin) structure(retirer(unclass(x), chemin), class = class(x))
refaire_s <- function(x) { x$fiche$empreintes$resultat <- interne("empreinte_resultat")(x, "suivi"); x }
usages <- function(p, u) poser(p, "declarations/usage_suivi", u)
JEU_4 <- data.frame(sexe = c("H", "H", "F"), age = c(60, 70, 60), exposition_centrale = c(100, 50, 200), evenements = c(8, 10, 6))
T_4 <- table_(rep(60:70, 2L), c(rep(0.1, 10L), 0.2, rep(0.05, 11L)), rep(c("H", "F"), each = 11L))
une <- function(statut, sexe = "H", ...) table_reference(data.frame(age = 0:120, sexe = sexe, qx = q_ref(1)), "une", statut, "jeu", ...)
HOMMES <- JEU_A[JEU_A$sexe == "H", ]
CODE_NA <- X_MAR; CODE_NA$fiche$empreintes$code <- NA_character_
SANS_E <- X_POS; SANS_E$etapes$exposition$resultat$exposition$exposition_centrale <- NULL
SANS_ECART <- transform(JEU_4, evenements = c(10, 5, 8)); SANS_ECART$exposition_centrale <- SANS_ECART$evenements / -log1p(-c(0.1, 0.2, 0.05))
CAS <- list(
  marge = suivre_c(X_MAR, usages(plan_suivi("construction"), c("suivi_certification", "best_estimate"))),
  code_na = suivre_c(refaire(CODE_NA), usages(plan_suivi("construction"), "best_estimate")),
  neutre = suivre_c(X_NEU, usages(plan_suivi("construction"), "suivi_certification")),
  unique = suivre_c(X_UNI),
  inconnu = suivre_c(X_POS, plan_suivi("construction", "inconnu")),
  chevauchement = suivre_c(X_POS, plan_suivi("construction", "chevauchement")),
  segment = suivre_c(X_POS, plan_suivi("construction", segmentation = c("sexe", "segment")), cbind(JEU_N, segment = "a"),
                     c(ROLES_A, segment = "segment")),
  sans_exposition = suivre_c(refaire(SANS_E)),
  reference = suivre(),
  reference_inconnue = suivre(plan_suivi(recouvrement = "inconnu", marge = "avec_marge")),
  avec_marge = suivre(plan_suivi(marge = "avec_marge")),
  avant_marge = suivre(plan_suivi(marge = "avec_marge", avant_marge = "av"), tables = list(tv = T_M, av = T_AV)),
  avant_vide = suivre(plan_suivi(marge = "avec_marge", avant_marge = "av"), tables = list(tv = table_(60:65, 0.1), av = table_(60:65, 0, nom = "avant"))),
  non_declare = suivre(plan_suivi(marge = "non_declare", "declarations/statistiques_demandees" = "rapport par sexe")),
  sans_ecart = suivre(donnees = SANS_ECART, tables = list(tv = T_4)),
  synthetique = suivre(donnees = HOMMES, tables = list(tv = une("synthetique", parametres = list(a = 1)))),
  embarquee = suivre(donnees = HOMMES, tables = list(tv = table_embarquee("TH 00-02"))),
  lignes = suivre(plan_suivi(par_annee = TRUE, "declarations/periode_construction" = list(debut = D_("2010-01-01"), fin = D_("2014-12-31"))),
                  JEU_L, ROLES_L, list(tv = T_HF)),
  contrat = suivre_c(X_LIG_ <- construire(donnees = JEU_L, roles = ROLES_L, debut = "2020-01-01", fin = "2021-12-31"),
                     plan_suivi("construction", debut = "2022-01-01", delai = 0), JEU_L, ROLES_L[names(ROLES_L) != "id_tete"]))
# Segment pour seule clé, sexes réunis ; recouvrement déclaré sous une marge ; tables
# de deux statuts.
CAS$segment_seul <- local({
  d <- cbind(stats::aggregate(cbind(evenements, exposition_centrale) ~ age, JEU_A, sum), segment = "a")
  roles <- c(ROLES_A[-1L], segment = "segment")
  x <- construire_table(d, roles, list(
    transition = list(depart = "vivant", arrivee = "deces"), periode = list(debut = D_("2015-01-01"), fin = D_("2019-12-31")),
    delai_declaration = 0, segmentation = "segment",
    validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = character(0)),
    etapes = list(donnees = list(exclusions = character(0)), exposition = list(convention = "dernier_anniversaire", par_annee = FALSE),
                  positionnement = list(methode = "smr", table_reference = "tv", plage_ages = c(40, 90), niveau = 0.95))),
    tables_reference = list(tv = une("importee", "ensemble")))
  suivre_c(x, plan_suivi("construction", segmentation = "segment"), transform(d, evenements = evenements + (age == 40)), roles)
})
CAS$marge_inconnu <- suivre_c(X_MAR, plan_suivi("construction", "inconnu"))
CAS$marge_chevauchement <- suivre_c(X_MAR, plan_suivi("construction", "chevauchement"))
CAS$deux_statuts <- suivre(plan_suivi(marge = "avec_marge", avant_marge = "av"), HOMMES,
                           tables = list(tv = une("importee"), av = une("synthetique", parametres = list(a = 1))))
# Table de génération (#663) : par sexe, sous une marge, sans test, « ensemble » ; table
# du moment par sexe.
CAS$generation <- suivre(plan_suivi(par_annee = TRUE, "suivi/table/cle" = c(H = "h", F = "f")), JEU_L, ROLES_L, TG_S)
CAS$generation_marge <- suivre(plan_suivi(marge = "avec_marge", avant_marge = "av"), JEU_L, ROLES_L,
                               local({ r <- do.call(rbind, lapply(TG_S, as.data.frame)); m <- r; m$qx <- 0.9 * m$qx
                                       list(tv = table_reference(m, "m", "importee", "jeu"), av = table_reference(r, "r", "importee", "jeu")) }))
CAS$generation_inconnu <- suivre(plan_suivi(recouvrement = "inconnu", "suivi/table/cle" = c(H = "h", F = "f")), JEU_L, ROLES_L, TG_S)
CAS$generation_ensemble <- suivre(donnees = JEU_L, roles = ROLES_L, tables = list(tv = table_embarquee("Table unique 2024")))
CAS$par_sexe <- suivre(plan_suivi("suivi/table/cle" = c(H = "h", F = "f")), JEU_A, ROLES_A,
                       local({ d <- as.data.frame(T_HF); list(h = table_reference(d[d$sexe == "H", ], "a", "importee", "jeu"),
                                                              f = table_reference(d[d$sexe == "F", ], "b", "importee", "jeu")) }))
# Une table par sexe, marge sur H seul.
CAS$par_sexe_marge <- suivre(plan_suivi(marge = "avec_marge", avant_marge = c(H = "h", F = "f"), "suivi/table/cle" = c(H = "m", F = "f")), JEU_L, ROLES_L,
                             c(TG_S, list(m = local({ d <- as.data.frame(TG_S$h); d$qx <- 0.9 * d$qx; table_reference(d, "m", "importee", "jeu") }))))
O_ <- lapply(CAS, ecrire_rapport)
lignes_html <- function(o) { l <- strsplit(rawToChar(o), "\n", fixed = TRUE)[[1L]]; Encoding(l) <- "UTF-8"; l }
L_ <- lapply(O_, lignes_html)
echapper <- function(s) { for (r in list(c("&", "&amp;"), c("<", "&lt;"), c(">", "&gt;"), c("\"", "&quot;"))) s <- gsub(r[1L], r[2L], s, fixed = TRUE); s }
section <- function(l, id) { d <- match(paste0("<section id=\"", id, "\">"), l); l[d:(d - 1L + match("</section>", l[d:length(l)]))] }
# Clés des mentions affichées par une section, dans l'ordre ; NA pour un paragraphe
# qui n'est pas un texte de MENTIONS_RAPPORT_SUIVI.
P_ <- M_[!(names(M_) %in% c("selection_debut", "selection_fin", "table_unique_debut", "table_unique_fin", "lecture_7_debut", "lecture_7_fin", "rejeu_1"))]
affichees <- function(cas, id) {
  p <- grep("^<p>", section(L_[[cas]], id), value = TRUE)
  cles <- names(P_)[match(p, paste0("<p>", echapper(P_), "</p>"))]
  debut <- function(cle) startsWith(p, paste0("<p>", echapper(M_[[cle]])))
  for (cle in c("selection_debut", "table_unique_debut", "lecture_7_debut", "rejeu_1")) cles[debut(cle)] <- cle
  cles
}

# --- A. drapeaux des déclarations (points (h), (n), (y) et (ag)) ------------------------

DRAPEAUX <- c("mention_best_estimate", "mention_certification", "mention_periode_construction", "mention_agregats_sans_annee")
verifier("drapeaux de fiche/declarations (valeur calculée à la main) : quatre, en fin de liste, logical uniques, toujours présents ; usages lus sur usage_suivi seul ; version de la fiche de suivi inchangée", {
  d <- lapply(CAS, function(x) x$fiche$declarations)
  v <- function(cas) unname(unlist(d[[cas]][DRAPEAUX[1:2]]))
  tous(place = all(vapply(d, function(x) identical(utils::tail(names(x), 4L), DRAPEAUX), NA)),
       forme = all(vapply(d, function(x) all(vapply(x[DRAPEAUX], function(b) is.logical(b) && length(b) == 1L && !is.na(b), NA)), NA)),
       deux = identical(v("marge"), c(TRUE, TRUE)), best_estimate = identical(v("code_na"), c(TRUE, FALSE)),
       certification = identical(v("neutre"), c(FALSE, TRUE)), aucun = identical(v("reference"), c(FALSE, FALSE)),
       version = identical(CAS$reference$fiche$version_fiche_suivi, 1L))
})
verifier("mention_periode_construction (valeur calculée à la main, bornes au jour) : sous « reference » et « aucun » seulement ; aucune borne, début seul avant le suivi, fin seule après sa fin effective ; jamais avec l'avertissement de recouvrement ; jamais si la borne déclarée écarte le chevauchement", {
  # Fin effective : 31/12/2023 moins 90 jours, le 02/10/2023.
  s <- function(debut, fin, r = "aucun", ...) suivre(plan_suivi(recouvrement = r, "declarations/periode_construction" = list(debut = debut, fin = fin), ...),
                                                     JEU_L, ROLES_L, list(tv = T_HF))
  m <- function(...) { x <- s(...); c(x$fiche$declarations$mention_periode_construction, "suivi_recouvrement_periodes" %in% codes(x)) }
  oui <- c(TRUE, FALSE); non <- c(FALSE, FALSE); averti <- c(FALSE, TRUE)
  # Agrégats : une année civile commune fait naître l'avertissement, et lui seul.
  g <- function(debut, fin) { x <- suivre(plan_suivi(debut = "2020-07-01", "declarations/periode_construction" = list(debut = debut, fin = fin)))
                              c(x$fiche$declarations$mention_periode_construction, "suivi_recouvrement_periodes" %in% codes(x)) }
  tous(fin_effective = identical(s(VIDE, VIDE)$fiche$fin_effective, D_("2023-10-02")), aucune = identical(m(VIDE, VIDE), oui),
       debut_avant = identical(m(D_("2019-12-31"), VIDE), oui), debut_premier = identical(m(D_("2020-01-01"), VIDE), averti),
       debut_dernier = identical(m(D_("2023-10-02"), VIDE), averti), debut_apres = identical(m(D_("2023-10-03"), VIDE), non),
       fin_avant = identical(m(VIDE, D_("2019-12-31")), non), fin_premier = identical(m(VIDE, D_("2020-01-01")), averti),
       fin_dernier = identical(m(VIDE, D_("2023-10-02")), averti), fin_apres = identical(m(VIDE, D_("2023-10-03")), oui),
       deux = identical(m(D_("2010-01-01"), D_("2019-12-31")), non), enveloppe = identical(m(D_("2010-01-01"), D_("2024-12-31")), averti),
       recouvrement = identical(m(VIDE, VIDE, "inconnu"), non) && identical(m(VIDE, VIDE, "chevauchement"), non),
       annee_commune = identical(g(D_("2020-03-01"), VIDE), averti), annee_autre = identical(g(D_("2019-03-01"), VIDE), oui),
       construction = isFALSE(CAS$unique$fiche$declarations$mention_periode_construction))
})
verifier("mention_agregats_sans_annee (valeur calculée à la main) : agrégats sans rôle annee sous « aucun », pour les deux origines, bornes déclarées ou non ; FALSE avec le rôle annee, sur des lignes, ou sous un autre recouvrement", {
  m <- function(x) x$fiche$declarations$mention_agregats_sans_annee
  bornee <- plan_suivi("declarations/periode_construction" = list(debut = D_("2010-01-01"), fin = D_("2014-12-31")))
  annuel <- suivre(plan_suivi(par_annee = TRUE, delai = 0, fin = "2020-12-31"), cbind(JEU_M[2L, ], annee = 2020L), c(ROLES_M, annee = "annee"))
  tous(reference = m(CAS$reference), construction = m(CAS$unique), bornee = m(suivre(bornee)), annee = !m(annuel), lignes = !m(CAS$lignes),
       chevauchement = !m(CAS$chevauchement), inconnu = !m(CAS$inconnu))
})

# --- B. texte de la fiche (point 10.3 ; (y)) ---------------------------------------------

entete <- function(f) { l <- lignes_html(ecrire_fiche(f)); l[startsWith(l, "# ")] }
verifier("blocs de lecture : partition d'ORDRE_CHAMPS_FICHE_SUIVI, dans l'ordre des champs ; tables_reference et construction_suivie sous « calculé »", {
  b <- interne("BLOCS_LECTURE_FICHE_SUIVI"); o <- interne("ORDRE_CHAMPS_FICHE_SUIVI")
  tous(partition = setequal(unlist(b), o) && !anyDuplicated(unlist(b)),
       calcule = all(c("tables_reference", "construction_suivie") %in% b[[1L]]), noms = identical(enc2utf8(names(b)), enc2utf8(names(interne("BLOCS_LECTURE_FICHE")))))
})
verifier("fiche de suivi, texte : en-tête propre (version_fiche_suivi, blocs, rejeu par suivre_experience()) ; relue identical(), réécrite aux mêmes octets, pour les deux origines", {
  a <- entete(CAS$marge$fiche)
  e <- c(vapply(names(CAS), function(n) identical(lire_fiche(ecrire_fiche(CAS[[n]]$fiche)), CAS[[n]]$fiche), NA))
  n <- length(a)
  tous(version = identical(a[n - 3L], "# version_fiche_suivi : 1"), sans_version_fiche = !any(startsWith(a, "# version_fiche :")),
       representation = identical(a[n - 2L], "# representation : tablexp canonique 2"),
       lecture = grepl("plan, declarations, tables_reference, construction_suivie, transition_code", a[n - 1L], fixed = TRUE) &&
         grepl("rejeu : version_fiche_suivi, versions", a[n - 1L], fixed = TRUE),
       rejeu = identical(a[n], paste0("# rejeu : ", interne("TEXTE_REJEU_FICHE_SUIVI"))) && grepl("suivre_experience(donnees", a[n], fixed = TRUE),
       aller_retour = if (all(e)) TRUE else names(CAS)[!e],
       octets = identical(ecrire_fiche(lire_fiche(ecrire_fiche(CAS$marge$fiche))), ecrire_fiche(CAS$marge$fiche)),
       construction = any(entete(X_MAR$fiche) == "# version_fiche : 8") && !any(grepl("suivre_experience", entete(X_MAR$fiche), fixed = TRUE)))
})
verifier("nature d'une fiche : suivi si version_fiche_suivi seul, construction sinon, double si les deux ; une fiche double s'écrit avec l'en-tête d'une construction", {
  n <- interne("nature_fiche")
  double <- c(list(version_fiche = 8L), CAS$marge$fiche)
  tous(suivi = identical(n(CAS$marge$fiche), "suivi"), construction = identical(n(X_MAR$fiche), "construction"), double = identical(n(double), "double"),
       aucun = identical(n(list(a = 1)), "construction") && identical(n(NULL), "construction"), texte = any(entete(double) == "# version_fiche : 8"))
})
verifier("ecrire_fiche() d'un objet au lieu de sa fiche : serialisation_impossible, l'accès nommé (suivi, rejeu d'un suivi) ; message de l'objet construction inchangé ; rejeu d'une construction refusé comme avant", {
  r <- function(x) refus_de(ecrire_fiche(x))
  rejeu <- function(...) structure(list(..., bilan = data.frame()), class = "rejeu")
  tous(suivi = controle(r(CAS$reference), "serialisation_impossible", "rapport", c("`suivi`", "x$fiche")),
       rejeu = controle(r(rejeu(suivi = CAS$reference)), "serialisation_impossible", "rapport", c("`rejeu`", "r$suivi$fiche")),
       construction = controle(r(X_POS), "serialisation_impossible", "rapport", "objet `construction` reçu ; écrire sa fiche, x$fiche."),
       rejeu_construction = { z <- r(rejeu(construction = X_POS)); controle(z, "serialisation_impossible", "rapport") && !grepl("r$suivi", conditionMessage(z), fixed = TRUE) })
})

# --- C. document : octets, sections, tableaux ((ab)) ------------------------------------

# Résultats en 5e, 6e et 7e sections (M1327) ; ordre relatif des autres : celui de B78.
AUTRES_ <- c("portee", "lecture", "table_suivie", "declarations", "donnees_recues", "plan", "fiche_hypotheses", "etape_donnees",
             "etape_exposition", "avertissements", "parametres_suivi", "structure", "cellules", "limites", "identification", "rejeu")
IDS <- append(AUTRES_, c("comparaison", "non_compares", "tests"), after = 4L)
TITRES_ <- c(comparaison = "Décès observés et décès attendus : total", non_compares = "Cellules non comparées", tests = "Tests sur le cumul",
             donnees_recues = "Rôles, provenance", parametres_suivi = "Paramètres du suivi", structure = "Structure du portefeuille")
verifier("sections (valeur calculée à la main) : dix-neuf, dans l'ordre (comparaison, non_compares et tests en 5e, 6e et 7e), au sommaire et au corps, titres de la constante, chacun sous son identifiant ; titre du document", {
  if (!all(startsWith(SECTIONS$titre[match(names(TITRES_), SECTIONS$section)], TITRES_))) return("titre sous un autre identifiant")
  e <- vapply(L_, function(l) {
    ids <- sub("^<section id=\"(.*)\">$", "\\1", grep("^<section id=", l, value = TRUE))
    nav <- grep("^<li><a href=", l, value = TRUE)
    identical(ids, IDS) && identical(nav, paste0("<li><a href=\"#", IDS, "\">", echapper(SECTIONS$titre), "</a></li>")) &&
      identical(grep("^<h2>", l, value = TRUE), paste0("<h2>", echapper(SECTIONS$titre), "</h2>")) &&
      identical(grep("^<h1>", l, value = TRUE), paste0("<h1>", echapper(M_[["titre_document"]]), "</h1>"))
  }, NA)
  if (all(e)) TRUE else names(CAS)[!e]
})
verifier("octets : UTF-8, LF, ni BOM ni CR, LF final ; deux rendus, deux suivis identiques hors execution, relecture par readRDS(), session sous la locale C et autres options -> mêmes octets ; objet inchangé", {
  o <- O_$marge
  x <- CAS$marge; copie <- x
  f <- tempfile(); on.exit(unlink(f)); saveRDS(x, f)
  autre <- x; autre$execution$debut <- autre$execution$debut + 1e6
  sous_c <- local({
    ancienne <- Sys.getlocale("LC_CTYPE"); op <- options(digits = 3, OutDec = ",", scipen = -20)
    on.exit({ Sys.setlocale("LC_CTYPE", ancienne); options(op) })
    Sys.setlocale("LC_CTYPE", "C"); ecrire_rapport(x)
  })
  tous(forme = is.raw(o) && validUTF8(rawToChar(o)) && !any(o == as.raw(13L)) && o[length(o)] == as.raw(10L) && o[1L] == charToRaw("<"),
       deux = identical(ecrire_rapport(x), o), execution = identical(ecrire_rapport(autre), o), rds = identical(ecrire_rapport(readRDS(f)), o),
       refait = identical(ecrire_rapport(suivre_c(X_MAR, x$fiche$plan)), o), locale_c = identical(sous_c, o), objet = identical(x, copie))
})
verifier("tableaux : chaque data.frame de suivi/ rendu une fois, en entier, sous son chemin, lignes dans l'ordre de l'objet ; doubles à 17 chiffres ; lignes conservées en structure seule", {
  e <- character(0)
  for (n in c("marge", "reference", "lignes")) {
    r <- CAS[[n]]$suivi$resultat
    for (t in names(r)) {
      k <- which(startsWith(L_[[n]], paste0("<caption><code>suivi/resultat/", t, "</code> : data.frame ; lignes : ", nrow(r[[t]]), " ;")))
      if (length(k) != 1L) { e <- c(e, paste(n, t, length(k))); next }
      corps <- L_[[n]][(k + 5L):(k + 4L + nrow(r[[t]]))]
      if (nrow(r[[t]]) && !all(startsWith(corps, "<tr><td>"))) e <- c(e, paste(n, t, "lignes"))
      d <- r[[t]][vapply(r[[t]], is.double, NA)]
      for (cl in names(d)) {
        v <- d[[cl]]; j <- which(!is.na(v))
        rang <- match(cl, names(r[[t]]))
        lu <- vapply(strsplit(gsub("^<tr><td>|</td></tr>$", "", corps), "</td><td>", fixed = TRUE), `[`, "", rang)
        if (!identical(as.numeric(lu[j]), v[j])) e <- c(e, paste(n, t, cl))
      }
    }
  }
  s <- section(L_$lignes, "etape_donnees")
  tous(tables = if (length(e)) e else TRUE,
       structure = any(grepl("etapes/donnees/resultat/lignes_conservees</td><td>data.frame</td><td>1500</td><td>non reproduites", s, fixed = TRUE)))
})
verifier("racines : chaque champ de la fiche et chaque élément de suivi dans une section, une seule fois ; l'ordre des champs de la fiche vient d'ORDRE_CHAMPS_FICHE_SUIVI", {
  r <- unlist(unclass(SECTIONS$racines), use.names = FALSE)
  f <- sub("^fiche/", "", grep("^fiche/", r, value = TRUE))
  tous(uniques = !anyDuplicated(r), fiche = setequal(f, interne("ORDRE_CHAMPS_FICHE_SUIVI")),
       resultat = setequal(sub("^suivi/resultat/", "", grep("^suivi/resultat/", r, value = TRUE)), names(CAS$marge$suivi$resultat)),
       diagnostics = setequal(sub("^suivi/diagnostics/", "", grep("^suivi/diagnostics/", r, value = TRUE)), names(CAS$marge$suivi$diagnostics)))
})

# --- D. mentions ((ac) et (ag)) -----------------------------------------------------------

verifier("mentions affichées (valeur calculée à la main), section par section : construction avec marge et deux usages ; table reçue sans usage déclaré ; sections de onze autres cas", {
  attendu <- list(
    marge = list(
      portee = c("portee", NA, "best_estimate", "best_estimate_sources", "certification", "certification_sources", "effet_financier"),
      lecture = c("lecture_1", "lecture_2", "lecture_3", NA, "lecture_5", "lecture_6", "lecture_7_debut"),
      table_suivie = c("table_construction", "marge_avec_marge"),
      declarations = c("declarations_reportees", "declarations_construction", "selection_debut", "recouvrement_controle_partiel",
                       "recouvrement_agregats_sans_annee"),
      donnees_recues = "unite_non_determinee", plan = character(0), fiche_hypotheses = character(0), etape_donnees = character(0),
      etape_exposition = character(0), avertissements = character(0), parametres_suivi = character(0),
      comparaison = c("lignes_sens", "lignes_zone_fermee", "intervalle_table_exacte", "plafond_produite", "plafond_sans_objet", "suivis_repetes"),
      non_compares = c("non_compares_lecture", "non_compares_deux_tables", "lignes_exclues"),
      tests = c(NA, "tests_produite", "tests_table_avant_marge", "ages_produite", "ages_table_non_testee"),
      structure = "structure_produite", cellules = character(0), limites = c("jugement", "non_produit"), identification = c(NA, NA),
      rejeu = c("rejeu_1", "rejeu_2", "rejeu_3")),
    reference = list(
      portee = c("portee", NA, "effet_financier"), lecture = c("lecture_1", "lecture_2", "lecture_3", NA, "lecture_5", "lecture_6", "lecture_7_debut"),
      table_suivie = c("table_reference", "table_importee", "marge_sans_marge"),
      declarations = c("declarations_reportees", "selection_debut", "recouvrement_non_verifiable", "recouvrement_periode_construction",
                       "recouvrement_agregats_sans_annee"),
      donnees_recues = "unite_non_determinee", plan = character(0), fiche_hypotheses = character(0), etape_donnees = character(0),
      etape_exposition = character(0), avertissements = character(0), parametres_suivi = character(0),
      comparaison = c("lignes_sens", "lignes_aucune_cellule_comparee", "intervalle_table_exacte", "plafond_produite", "suivis_repetes"),
      non_compares = c("non_compares_lecture", "lignes_exclues"), tests = c(NA, "tests_produite", "ages_produite"),
      structure = "structure_construction_inconnue", cellules = character(0), limites = c("jugement", "non_produit"),
      identification = c(NA, NA), rejeu = c("rejeu_1", "rejeu_2", "rejeu_3")))
  e <- character(0)
  for (cas in names(attendu)) for (id in IDS) {
    a <- affichees(cas, id)
    if (!identical(as.character(a), as.character(attendu[[cas]][[id]]))) e <- c(e, paste0(cas, "/", id, " : ", paste(a, collapse = ", ")))
  }
  sections <- function(cas, id, cles) if (!identical(affichees(cas, id), cles)) e <<- c(e, paste0(cas, "/", id, " : ", paste(affichees(cas, id), collapse = ", ")))
  sections("reference_inconnue", "declarations", c("declarations_reportees", "selection_debut", "recouvrement_inconnu"))
  sections("reference_inconnue", "comparaison", c("lignes_sens", "lignes_recouvrement_inconnu", "lignes_aucune_cellule_comparee", "plafond_sans_intervalle"))
  sections("reference_inconnue", "tests", c("tests_recouvrement_inconnu", "ages_table_non_testee"))
  # Chaque usage déclare ses seules mentions, sources comprises.
  sections("code_na", "portee", c("portee", NA, "best_estimate", "best_estimate_sources", "effet_financier"))
  sections("neutre", "portee", c("portee", NA, "certification", "certification_sources", "effet_financier"))
  # Une clé, mais pas le sexe ; tables de deux statuts, dans l'ordre fermé.
  sections("segment_seul", "table_suivie", c("table_construction", "marge_sans_marge", "table_sans_sexe"))
  sections("deux_statuts", "table_suivie", c("table_reference", "table_importee", "table_synthetique", "marge_avec_marge"))
  # Table avant marge connue ou non, testée ou non : quatre combinaisons avec la marge.
  sections("avec_marge", "non_compares", c("non_compares_lecture", "lignes_exclues"))
  sections("neutre", "non_compares", c("non_compares_lecture", "non_compares_deux_tables", "lignes_exclues"))
  sections("neutre", "tests", c(NA, "tests_produite", "ages_produite", "ages_table_non_testee"))
  sections("marge_inconnu", "tests", c("tests_recouvrement_inconnu", "ages_table_non_testee"))
  sections("marge_chevauchement", "tests", c("tests_recouvrement_declare", "ages_table_non_testee"))
  sections("contrat", "donnees_recues", "unite_contrat")
  sections("lignes", "donnees_recues", character(0))
  # Table de génération, une section par mention ; rien sous une autre table (VUES, plus bas).
  sections("generation", "table_suivie", c("table_reference", "table_embarquee", "table_generation", "table_par_sexe", "marge_sans_marge"))
  sections("generation", "etape_exposition", c("exposition_generation", "exposition_generation_structure"))
  sections("generation", "cellules", "cellules_generation")
  sections("generation", "non_compares", c("non_compares_lecture", "non_compares_generation", "lignes_exclues"))
  sections("generation", "tests", c(NA, "tests_produite", "tests_generation", "ages_produite", "ages_generation"))
  sections("generation_marge", "tests", c(NA, "tests_produite", "tests_table_avant_marge", "tests_generation", "ages_produite", "ages_table_non_testee",
                                          "ages_generation"))
  sections("generation_marge", "non_compares", c("non_compares_lecture", "non_compares_generation", "non_compares_deux_tables", "lignes_exclues"))
  sections("generation_inconnu", "tests", c("tests_recouvrement_inconnu", "ages_table_non_testee", "ages_generation"))
  sections("generation_ensemble", "table_suivie", c("table_reference", "table_embarquee", "table_unique_debut", "table_generation", "marge_sans_marge", "table_sans_sexe"))
  sections("par_sexe_marge", "table_suivie", c("table_reference", "table_importee", "table_embarquee", "table_generation", "table_par_sexe", "marge_avec_marge"))
  sections("par_sexe", "table_suivie", c("table_reference", "table_importee", "table_par_sexe", "marge_sans_marge"))
  sections("neutre", "table_suivie", c("table_construction", "marge_sans_marge", "marge_neutre"))
  sections("avec_marge", "table_suivie", c("table_reference", "table_importee", "marge_avec_marge", "marge_avant_inconnue"))
  if (length(e)) e else TRUE
})
verifier("textes lus dans l'objet : définition des attendus sous portee ; hypothèse testée sous tests, absente sans test ; déclaration de sélection écrite par l'écrivain ; ligne de rejeu", {
  p <- function(cas, id) grep("^<p>", section(L_[[cas]], id), value = TRUE)
  h <- function(cas) sum(p(cas, "tests") == paste0("<p>", echapper(CAS[[cas]]$suivi$parametres$hypothese_nulle), "</p>"), na.rm = TRUE)
  x <- suivre(plan_suivi("declarations/changement_selection" = "tarif \"<A>\" ouvert\nen 2021"))
  s <- section(lignes_html(ecrire_rapport(x)), "declarations")
  tous(definition = identical(p("reference", "portee")[2L], paste0("<p>", echapper(CAS$reference$suivi$parametres$definition_attendus), "</p>")),
       hypothese = h("reference") == 1L && h("unique") == 1L, sans_test = is.na(CAS$inconnu$suivi$parametres$hypothese_nulle) && !any(grepl(">NA<", p("inconnu", "tests"))) &&
         length(p("inconnu", "tests")) == 2L,
       selection = any(endsWith(s, "l'utilisateur : &quot;tarif \\&quot;&lt;A&gt;\\&quot; ouvert\\nen 2021&quot;.</p>")),
       non_declaree = any(endsWith(section(L_$reference, "declarations"), "l'utilisateur : &quot;non déclaré&quot;.</p>")),
       rejeu = identical(p("reference", "rejeu")[1L], paste0("<p>", echapper(paste0(M_[["rejeu_1"]], interne("TEXTE_REJEU_FICHE_SUIVI"))), "</p>")))
})
VUES <- lapply(stats::setNames(names(CAS), names(CAS)), function(cas) unlist(lapply(IDS, affichees, cas = cas)))
verifier("chaque mention paraît dans un cas au moins, et une fois au plus par document", {
  vues <- unique(unlist(VUES))
  # Hors des paragraphes du corps : titre, et fins des trois mentions en deux morceaux ; cellule d'un tableau.
  jamais <- setdiff(names(M_), c(vues, "structure_seule_generation", "titre_document", "selection_fin", "table_unique_fin", "lecture_7_fin"))
  tous(toutes = if (length(jamais)) jamais else TRUE, nombre = length(M_) == 81L, une_fois = !any(vapply(VUES, function(v) anyDuplicated(v[!is.na(v)]) > 0L, NA)))
})
verifier("mentions d'une table de génération : toutes, et elles seules, sous axe_table = generation (tests_generation si des tests sont produits) ; table_par_sexe si deux clés ; aucune ailleurs", {
  g <- c("table_generation", "exposition_generation", "non_compares_generation", "tests_generation", "ages_generation",
         "exposition_generation_structure", "cellules_generation")
  e <- vapply(names(CAS), function(n) {
    p <- CAS[[n]]$suivi$parametres
    attendues <- c(if (p$axe_table == "generation") setdiff(g, if (is.na(p$hypothese_nulle)) "tests_generation"), if (length(p$cle) == 2L) "table_par_sexe")
    setequal(intersect(VUES[[n]], c(g, "table_par_sexe")), attendues)
  }, NA)
  tous(accord = if (all(e)) TRUE else names(CAS)[!e], generation = sum(vapply(VUES, function(v) "table_generation" %in% v, NA)) == 5L,
       autres = !any(vapply(L_[setdiff(names(CAS), c("generation", "generation_marge", "generation_inconnu", "generation_ensemble", "par_sexe_marge"))],
                            function(l) any(grepl("Table de génération", l, fixed = TRUE)), NA)))
})
verifier("table d'exposition : structure seule sous une table de génération, chemin, type et dimension cités, aucune valeur ; en entier sous toute autre table ; cellules rendues en entier", {
  chemin <- "etapes/exposition/resultat/exposition"
  titre <- paste0("<caption><code>", chemin, "</code>")
  e <- vapply(names(CAS), function(n) {
    s <- section(L_[[n]], "etape_exposition"); d <- CAS[[n]]$etapes$exposition$resultat$exposition
    seule <- sum(startsWith(s, paste0("<tr><td>", chemin, "</td><td>data.frame</td><td>", nrow(d), "</td><td>non reproduites (table de génération : voir la mention de cette section) ; colonnes : "))) == 1L
    entiere <- sum(startsWith(s, paste0(titre, " : data.frame ; lignes : ", nrow(d), " ;"))) == 1L
    c_ <- paste0("<caption><code>suivi/resultat/cellules</code> : data.frame ; lignes : ", nrow(CAS[[n]]$suivi$resultat$cellules), " ;")
    croit <- any(startsWith(s, paste0("<tr><td>", chemin, "</td>")) & grepl("volume croissant avec la base", s, fixed = TRUE))
    !croit && identical(c(seule, entiere), if (CAS[[n]]$suivi$parametres$axe_table == "generation") c(TRUE, FALSE) else c(FALSE, TRUE)) &&
      sum(startsWith(section(L_[[n]], "cellules"), c_)) == 1L
  }, NA)
  if (all(e)) TRUE else names(CAS)[!e]
})
verifier("mention de la table unique embarquée, son nom lu dans la fiche : sous cette table seulement ; ni sous une autre table embarquée, ni sous ses valeurs en table importée", {
  importee <- suivre(donnees = JEU_L, roles = ROLES_L, tables = list(tv = table_reference(as.data.frame(table_embarquee("Table unique 2024")), "u", "importee", "jeu")))
  oui <- vapply(VUES, function(v) "table_unique_debut" %in% v, NA)
  tu <- table_embarquee("Table unique 2024"); d <- as.data.frame(tu); d$qx <- 0.9 * d$qx
  # Clé « zv » : la table unique est seconde dans fiche/tables_reference.
  avant <- suivre(plan_suivi(marge = "avec_marge", avant_marge = "zv"), JEU_L, ROLES_L, list(tv = table_reference(d, "m", "importee", "jeu"), zv = tu))
  deux <- suivre(plan_suivi(marge = "avec_marge", avant_marge = "av"), JEU_L, ROLES_L, list(tv = tu, av = tu))
  tous(une = identical(names(CAS)[oui], "generation_ensemble"), autres = all(c("embarquee", "generation") %in% names(CAS)),
       avant_seule = sum(startsWith(section(lignes_html(ecrire_rapport(avant)), "table_suivie"), "<p>Table embarquée « Table unique 2024 » (fiche/tables_reference) : table unique pour tous les assurés, annexée à l'article")) == 1L,
       deux_cles = sum(grepl("A132-18-1", lignes_html(ecrire_rapport(deux)), fixed = TRUE)) == 1L,
       importee = !any(grepl("A132-18-1", lignes_html(ecrire_rapport(importee)), fixed = TRUE)),
       citee = sum(grepl("A132-18-1", L_$generation_ensemble, fixed = TRUE)) == 1L)
})
verifier("table_par_sexe, marge sur un seul sexe : la mention renvoie à suivi_table_avec_marge, qui cite dans le rapport la seule table modifiée, et son sexe", {
  a <- section(L_$par_sexe_marge, "avertissements")
  m <- texte_code(CAS$par_sexe_marge, "suivi_table_avec_marge")
  tous(renvoi = endsWith(M_[["table_par_sexe"]], "sauf pour la marge quand la table avant marge est donnée (avertissement suivi_table_avec_marge)."),
       citee = grepl("(table de clé « m », sexe = « H »)", m, fixed = TRUE) && !grepl("« f »", m, fixed = TRUE),
       rapport = any(grepl(echapper(m), a, fixed = TRUE)))
})
ETATS_FERMES <- list(lignes = c("etat", "lignes_", "ETATS_LIGNES_SUIVI"), intervalles = c("etat_plafond", "plafond_", "ETATS_PLAFOND_SUIVI"),
                     tests = c("etat", "tests_", "ETATS_TESTS_SUIVI"), ages = c("etat_fluctuation", "ages_", "ETATS_FLUCTUATION_SUIVI"),
                     structure = c("etat_construction", "structure_", "ETATS_STRUCTURE_SUIVI"))
verifier("marge_avec_marge renvoie à suivi_table_avec_marge : l'avertissement est dans l'objet si et seulement si la mention paraît", {
  mention <- vapply(VUES, function(v) "marge_avec_marge" %in% v, NA)
  averti <- vapply(CAS, function(x) "suivi_table_avec_marge" %in% codes(x), NA)
  tous(accord = identical(mention, averti), non_vide = sum(mention) >= 5L && !all(mention))
})
verifier("état fermé -> mention : une clé par état des cinq listes, sauf lignes/etat = produite, seule exception ; chaque état présent dans un objet, et lui seul, a sa mention ; tous les états paraissent dans un cas", {
  e <- muets <- character(0)
  for (t in names(ETATS_FERMES)) {
    f <- ETATS_FERMES[[t]]; liste <- interne(f[3L]); cles <- paste0(f[2L], liste); vus <- character(0)
    muets <- c(muets, setdiff(cles, names(M_)))
    for (cas in names(CAS)) {
      p <- unique(CAS[[cas]]$suivi$resultat[[t]][[f[1L]]]); vus <- union(vus, p)
      if (!setequal(setdiff(paste0(f[2L], p), "lignes_produite"), intersect(VUES[[cas]], cles))) e <- c(e, paste(cas, t))
    }
    if (!setequal(vus, liste)) e <- c(e, paste("états jamais vus :", t, paste(setdiff(liste, vus), collapse = ", ")))
  }
  seul <- function(cles) all(vapply(VUES, function(v) sum(v %in% cles) == 1L, NA))
  tous(accord = if (length(e)) e else TRUE, exception = identical(muets, "lignes_produite"),
       origine = seul(c("table_reference", "table_construction")), marge = seul(paste0("marge_", interne("MARGES_TABLE_SUIVIE"))),
       recouvrement = seul(c("recouvrement_controle_partiel", "recouvrement_non_verifiable", "recouvrement_chevauchement", "recouvrement_inconnu")))
})
verifier("état sans mention : erreur de programmation, jamais un silence ; colonne absente de même ; listes fermées des lignes et des bornes de fluctuation", {
  k <- interne("cles_etats_suivi")
  tous(hors_liste = !is.null(erreur_de(k("tests_", "autre", interne("ETATS_TESTS_SUIVI")))), sans_texte = !is.null(erreur_de(k("autre_", "produite", "produite"))),
       absente = !is.null(erreur_de(k("tests_", NULL, interne("ETATS_TESTS_SUIVI")))),
       ordre = identical(k("plafond_", c("sans_objet", "produite", "produite"), interne("ETATS_PLAFOND_SUIVI")), c("plafond_produite", "plafond_sans_objet")),
       lignes = identical(interne("ETATS_LIGNES_SUIVI"), c("produite", "recouvrement_declare", "recouvrement_inconnu", "aucune_cellule_comparee")),
       fluctuation = identical(interne("ETATS_FLUCTUATION_SUIVI"), c("produite", "table_non_testee")))
})
verifier("orientation 87, ACPR, EIOPA (critère de #661) : les trois noms présents si mention_best_estimate, dans ses deux mentions seulement ; absents sinon, sous le seul usage certification compris", {
  noms <- c("orientation 87", "ACPR", "EIOPA")
  deux <- paste0("<p>", echapper(M_[c("best_estimate", "best_estimate_sources")]), "</p>")
  presents <- function(l) vapply(noms, function(n) any(grepl(n, l, fixed = TRUE)), NA, USE.NAMES = FALSE)
  oui <- vapply(CAS, function(x) x$fiche$declarations$mention_best_estimate, NA)
  tous(presence = all(vapply(L_[oui], function(l) all(presents(l)) && !any(presents(l[!(l %in% deux)])), NA)), nombre = sum(oui) == 2L,
       absence = !any(vapply(L_[!oui], function(l) any(presents(l)), NA)), certification = isTRUE(CAS$neutre$fiche$declarations$mention_certification))
})
verifier("textes communs repris par référence, treize clés de MENTIONS_RAPPORT, sans clé commune aux deux jeux ; statuts du X² : même phrase sur le niveau général que les signes et les suites ; âges regroupés, seuil lu dans la constante du package, limite sous le modèle de survie (#667), propres au X² ; la mention tests_produite les dit aussi", {
  k <- interne("MENTIONS_COMMUNES_SUIVI"); g <- interne("GRANDEURS_TESTS_SUIVI")
  general <- "Le test réagit aussi au niveau général : si le rapport global s'éloigne nettement de 1, une petite valeur de p ne dit rien de plus que lui"
  s <- g$statut[g$grandeur == "p_monte_carlo"]
  x <- function(grandeur) g$statut[g$statistique == "khi2_pearson" & g$grandeur == grandeur]
  tous(communes = length(k) == 13L && all(k %in% names(interne("MENTIONS_RAPPORT"))) && !length(intersect(k, names(M_))),
       statuts = length(s) == 3L && all(endsWith(s, paste0(". ", general))),
       khi2 = grepl(paste("exposition tenue pour fixe, p est inférieure ou égale à un seuil α dans une proportion α des cas au plus. Sous le modèle de survie,",
                          "un décès interrompt l'exposition : cette proportion n'est qu'approchée, et le regroupement la ramène près de α"), s[1L], fixed = TRUE) &&
         grepl("dont la statistique regroupée est au moins aussi grande", s[1L], fixed = TRUE) &&
         grepl("1/(B + 1), B étant le nombre de réplications. Le test réagit", s[1L], fixed = TRUE),
       groupes = identical(x("groupes"), paste(
         "descriptif : nombre de groupes. Dans chaque modalité que la table distingue, les âges sont réunis, du plus élevé au plus bas,",
         "jusqu'à 10 décès attendus au moins par groupe. Les modalités qui n'en ont pas autant sont réunies entières ; un reste rejoint",
         "un groupe déjà formé. Si le total n'atteint pas 10, il n'y a qu'un groupe. Seuil choisi sur des simulations du projet, sans source")),
       esperance = grepl("égale au nombre de groupes ; sous le modèle de survie, approximation", x("esperance_regroupee_h0"), fixed = TRUE),
       khi2_seul = !any(grepl("regroup", s[-1L], fixed = TRUE)),
       mention = grepl(paste("Le X² porte sur des âges regroupés, et au besoin sur des modalités entières réunies, pour que chaque groupe ait au moins le",
                             "nombre de décès attendus que donne suivi/parametres/seuil_attendus_regroupement ;"), M_[["tests_produite"]], fixed = TRUE) &&
         grepl(paste("ce qui rendrait la p trop souvent petite. Même ainsi, la p du X² n'est qu'approchée, un décès interrompant toujours",
                     "l'exposition (colonne statut). Une grande valeur de p n'établit pas l'hypothèse testée."), M_[["tests_produite"]], fixed = TRUE) &&
         !grepl("la limite de 3 α peut être dépassée", M_[["tests_produite"]], fixed = TRUE),
       exclues = grepl("sauf si leur nombre est illisible ou hors de la plage des entiers : la ligne est alors d'issue inconnue.",
                       interne("STATUTS_SUIVI")$statut[interne("STATUTS_SUIVI")$grandeur == "lignes_exclues"], fixed = TRUE))
})

# --- E. expressions proscrites, trois niveaux, deux locales ((ad)) ---------------------------

# Lignes de texte d'un document : balises remplacées par une espace, entités décodées.
texte_lignes <- function(l) {
  l <- gsub("<[^>]*>", " ", l, perl = TRUE)
  for (r in list(c("&lt;", "<"), c("&gt;", ">"), c("&quot;", "\""), c("&amp;", "&"))) l <- gsub(r[1L], r[2L], l, fixed = TRUE)
  unique(normaliser_texte(l))
}
FIXES <- normaliser_texte(c(M_, SECTIONS$titre, interne("TEXTE_REJEU_FICHE_SUIVI"), interne("STATUTS_SUIVI")$statut, interne("GRANDEURS_TESTS_SUIVI")$statut,
                            interne("HYPOTHESE_TESTS_SUIVI"), interne("HYPOTHESE_SEXES_REUNIS_SUIVI"), interne("DEFINITION_ATTENDUS_SUIVI"),
                            interne("MENTIONS_RAPPORT")[interne("MENTIONS_COMMUNES_SUIVI")], unlist(interne("LIVRABLES_CONTROLE")$rapport_suivi)))
RENDUS <- unique(unlist(lapply(L_, function(l) texte_lignes(l[-seq_len(match("</head>", l))])), use.names = FALSE))
for (loc in unique(c("C", locale_utf8_disponible()))) if (nzchar(loc)) local({
  ancienne <- Sys.getlocale("LC_CTYPE"); on.exit(Sys.setlocale("LC_CTYPE", ancienne)); Sys.setlocale("LC_CTYPE", loc)
  frappes <- function(textes) unlist(lapply(PROSCRITES_SUIVI, function(m) {
    k <- which(proscrite(m[2L], textes)); if (length(k)) paste0(m[1L], " : ", substr(textes[k[1L]], 1L, 120L)) }))
  verifier(sprintf("expressions proscrites sous %s, niveau 1 : trente-trois expressions, numéros uniques ; chacune refuse ses deux exemples", loc), {
    e <- vapply(PROSCRITES_SUIVI, function(m) all(proscrite(m[2L], normaliser_texte(m[3:4]))), NA)
    if (length(e) != 33L || anyDuplicated(vapply(PROSCRITES_SUIVI, `[`, "", 1L))) "liste" else if (all(e)) TRUE else vapply(PROSCRITES_SUIVI[!e], `[`, "", 1L)
  })
  verifier(sprintf("expressions proscrites sous %s, niveau 2 : aucune ne frappe un texte fixe du suivi", loc), { f <- frappes(FIXES); if (length(f)) f else TRUE })
  verifier(sprintf("expressions proscrites sous %s, niveau 3 : aucune ne frappe un rapport rendu, ligne par ligne, sur tous les cas", loc), {
    f <- frappes(RENDUS); if (length(f)) f else if (length(RENDUS) < 1000L) "trop peu de lignes" else TRUE })
})

# --- F. contrôles avant le rendu ((aa)) -------------------------------------------------------

NOM_RS <- "Rapport figé du suivi d'expérience : "
rendre <- function(x) refus_de(ecrire_rapport(x))
verifier("classe et fiche : objet qui n'est pas une liste, classe de plus, fiche absente ; version absente, autre, ou champ d'une construction : version_fiche_non_admise ; textes du livrable", {
  x <- CAS$reference
  v <- function(...) { y <- x; y$fiche$version_fiche_suivi <- NULL; y$fiche <- c(list(...), y$fiche); y }
  classes <- function(y, lue) {
    r <- rendre(y)
    controle(r, "rapport_objet_invalide", "rapport") && identical(r$details, list(lu = class(y), attendu = c("construction", "suivi"))) &&
      identical(conditionMessage(r), sprintf(paste("Rapport figé : objet de classe « %s » au lieu de « construction » ou « suivi » (objet",
        "rendu par construire_table() ou suivre_experience(), ou élément construction ou suivi du résultat de rejouer_fiche())."), lue))
  }
  origine <- "(objet rendu par suivre_experience(), ou élément suivi du résultat de rejouer_fiche())."
  tous(vecteur = controle(rendre(structure(1, class = "suivi")), "rapport_objet_invalide", "rapport", c(NOM_RS, "de type double", origine)),
       classe_de_plus = classes(structure(unclass(x), class = c("suivi", "autre")), "suivi/autre"),
       classe_en_second = classes(structure(unclass(x), class = c("autre", "suivi")), "autre/suivi"),
       rejeu = classes(structure(list(suivi = x, bilan = data.frame()), class = "rejeu"), "rejeu"),
       rejeu_construction = identical(conditionMessage(rendre(structure(list(construction = X_POS, bilan = data.frame()), class = "rejeu"))),
                                      paste("Rapport figé : objet de classe « rejeu » au lieu de « construction » (objet rendu par",
                                            "construire_table(), ou élément construction du résultat de rejouer_fiche()).")),
       fiche = controle(rendre(sans(x, "fiche")), "rapport_objet_invalide", "rapport", c(NOM_RS, "« suivi » dont la fiche est absente")),
       absente = controle(rendre(v()), "version_fiche_non_admise", "rapport", c(NOM_RS, "absente au lieu de 1 (integer)", "objet produit par tablexp", "le code qui l'a produit")),
       autre = controle(rendre(v(version_fiche_suivi = 2L)), "version_fiche_non_admise", "rapport", "2 (integer) au lieu de 1 (integer)"),
       construction = controle(rendre(v(version_fiche = 1L)), "version_fiche_non_admise", "rapport", "absente"),
       export = controle(refus_de(ecrire_table_finale(x)), "rapport_objet_invalide", "rapport", c("« suivi » au lieu de « construction »", "(objet rendu par construire_table()")))
})
verifier("intégrité : valeur modifiée, élément retiré, attribut inconnu, lignes conservées absentes ou coupées, forme non canonique ; « objet modifié après sa production »", {
  x <- CAS$lignes
  valeur <- x; valeur$suivi$resultat$lignes$rapport[1L] <- 1
  attribut <- x; attr(attribut$suivi$resultat$lignes, "note") <- "a"
  absentes <- x; absentes$etapes$donnees$resultat["lignes_conservees"] <- NULL
  coupee <- x; coupee$etapes$donnees$resultat$lignes_conservees <- coupee$etapes$donnees$resultat$lignes_conservees[-1L, ]
  forme <- x; forme$fiche$versions <- structure(forme$fiche$versions, class = "autre")
  m <- "objet modifié après sa production"
  tous(valeur = controle(rendre(valeur), "objet_modifie", "rapport", c(NOM_RS, m, "que tel que suivre_experience() l'a rendu.")),
       retire = controle(rendre(sans(x, "suivi/resultat/tests")), "objet_modifie", "rapport", m),
       attribut = controle(rendre(attribut), "objet_modifie", "rapport", c(m, "non recalculable")),
       absentes = controle(rendre(absentes), "objet_modifie", "rapport", c(m, "est absente")), coupee = controle(rendre(coupee), "objet_modifie", "rapport", c(m, "compte 1499")),
       forme = controle(rendre(forme), "type_non_canonique", "rapport"),
       transition = { y <- x; y$fiche$transition_code <- "autre"; controle(rendre(refaire_s(y)), "rapport_objet_invalide", "rapport", "qui choisit les mentions du rapport") })
})
verifier("drapeau lu par une condition, empreinte refaite : absent, NA, de longueur 2, d'un autre type ou nommé -> rapport_objet_invalide, chemin cité, sans changement de version ; les quatre de fiche/declarations et avant_marge_connue", {
  e <- character(0)
  for (chemin in c(paste0("fiche/declarations/", DRAPEAUX), "suivi/parametres/avant_marge_connue")) {
    r <- function(x) rendre(refaire_s(x))
    v <- list(absent = r(sans(CAS$reference, chemin)))
    for (n in list(list("na", NA), list("deux", c(TRUE, FALSE)), list("texte", "TRUE"), list("nomme", c(a = TRUE))))
      v[[n[[1L]]]] <- r(poser(CAS$reference, chemin, n[[2L]]))
    ok <- vapply(v, function(z) isTRUE(controle(z, "rapport_objet_invalide", "rapport",
                                                c(NOM_RS, paste(chemin, "vaut"), "au lieu de TRUE ou FALSE"))) && identical(z$details$chemin, chemin), NA)
    if (!all(ok)) e <- c(e, paste(chemin, names(v)[!ok]))
  }
  ancienne <- CAS$reference; ancienne$fiche$declarations[DRAPEAUX[2:4]] <- NULL
  tous(formes = if (length(e)) e else TRUE,
       trois_absents = controle(rendre(refaire_s(ancienne)), "rapport_objet_invalide", "rapport", c("mention_certification vaut absente")))
})
verifier("élément hors des sections, empreinte refaite : refus à chacun des six niveaux, chemin cité ; aucun sous une racine", {
  r <- function(chemin) { x <- CAS$reference; controle(rendre(refaire_s(poser(x, chemin, 1))), "rapport_objet_invalide", "rapport",
                                                      c(paste0("élément « ", chemin, " » de l'objet non prévu par les sections"), "n'omet aucun élément en silence")) }
  tous(premier = r("table"), etapes = r("etapes/brut"), fiche = r("fiche/decalages_age"), suivi = r("suivi/note"), resultat = r("suivi/resultat/note"),
       diagnostics = r("suivi/diagnostics/note"), sous_racine = is.null(rendre(refaire_s(poser(CAS$reference, "suivi/parametres/note", 1)))))
})
verifier("racine absente, empreinte refaite : refus de chacune, chemin cité, sauf fiche/hypotheses_recette ; une racine présente de valeur NULL est admise", {
  r <- setdiff(unlist(unclass(SECTIONS$racines), use.names = FALSE), c("fiche/hypotheses_recette", "fiche/version_fiche_suivi", "fiche/empreintes"))
  e <- vapply(r, function(chemin) controle(rendre(refaire_s(sans(CAS$reference, chemin))), "rapport_objet_invalide", "rapport",
                                           c(paste0("élément « ", chemin, " » absent de l'objet"), "aucune absence sous silence")), NA)
  tous(absentes = if (all(e)) TRUE else r[!e], nombre = length(r) >= 30L, conditionnel = !("hypotheses_recette" %in% names(CAS$lignes$fiche)),
       nulle = is.null(CAS$reference$fiche$construction_suivie) && "construction_suivie" %in% names(CAS$reference$fiche))
})

# --- G. rejeu (point 10.4 ; (z)) ----------------------------------------------------------------

rejouer <- function(x, donnees, ..., f = lire_fiche(ecrire_fiche(x$fiche))) rejouer_fiche(donnees, f, ...)
appels <- function(expr) {
  ns <- asNamespace("tablexp"); n <- new.env(); n$suivre_experience <- n$construire_table <- 0L
  for (f in c("suivre_experience", "construire_table"))
    suppressMessages(trace(f, where = ns, print = FALSE, tracer = bquote(assign(.(f), get(.(f), envir = .(n)) + 1L, envir = .(n)))))
  on.exit(for (f in c("suivre_experience", "construire_table")) suppressMessages(untrace(f, where = ns)))
  r <- refus_de(expr)
  list(refus = r, suivi = n$suivre_experience, construction = n$construire_table)
}
verifier("rejeu identique (identité exacte, hors execution) depuis la fiche relue de son texte : tables reçues, table embarquée relue dans le package, construction, lignes ; une exécution du suivi, aucune construction", {
  meme <- function(x, ...) identical(sans_execution(rejouer(x, ...)$suivi), sans_execution(x))
  n <- appels(rejouer(CAS$reference, JEU_M, list(tv = T_M)))
  tous(tables = meme(CAS$avant_marge, JEU_M, list(tv = T_M, av = T_AV)), embarquee = meme(CAS$embarquee, HOMMES),
       construction = meme(CAS$marge, JEU_N, construction = X_MAR), code_na = meme(CAS$code_na, JEU_N, construction = refaire(CODE_NA)),
       lignes = meme(CAS$lignes, JEU_L, list(tv = T_HF)), rapport = identical(ecrire_rapport(rejouer(CAS$marge, JEU_N, construction = X_MAR)$suivi), O_$marge),
       appels = identical(n[-1L], list(suivi = 1L, construction = 0L)) && is.null(n$refus))
})
verifier("bilan (valeur calculée à la main) : classe rejeu, éléments suivi et bilan ; seize lignes, trois noms propres ; construction_suivie conforme ou sans objet ; témoins identiques", {
  a <- rejouer(CAS$marge, JEU_N, construction = X_MAR); b <- rejouer(CAS$reference, JEU_M, list(tv = T_M)); d <- a$bilan
  em <- X_MAR$fiche$empreintes$resultat
  tous(objet = identical(class(a), "rejeu") && identical(names(a), c("suivi", "bilan")),
       lignes = identical(d$controle, c("nature_arguments", "forme_fiche", "version_fiche_suivi", "algorithme_empreinte", "representation", "entrees_suivi",
                                        "empreinte_donnees", "tables_reference", "construction_suivie", "temoin_code", "temoin_versions", "temoin_plateforme",
                                        "temoin_fiche", "temoin_empreinte_resultat", "temoin_empreinte_fichier", "temoin_catalogue")),
       colonnes = identical(names(d), c("controle", "attendu", "lu", "verdict", "statut")), controles = all(d$verdict[1:9] == "conforme"),
       version = identical(c(d$attendu[3L], d$lu[3L]), c("1", "1")), construction = identical(d$lu[9L], em) && startsWith(d$attendu[9L], em),
       sans_objet = identical(b$bilan$verdict[9L], "sans objet (fiche$construction_suivie NULL)") && identical(b$bilan$lu[9L], "NULL"),
       temoins = all(d$verdict[c(10:14, 16)] == "identique"),
       textes = !any(grepl("construire_table|decalages_age|version_fiche :", unlist(d[c("attendu", "lu")]))) &&
         any(grepl("valider_plan_suivi()", d$attendu, fixed = TRUE)))
})
verifier("argument construction : construction_inattendue (fiche de construction ; suivi d'une table reçue), construction_suivie_absente (empreinte attendue citée), avant les données et sans rien exécuter", {
  autres <- JEU_M[-1L, ]
  sans_rien <- function(expr, motif, fragment = NULL) { a <- appels(expr); tous(refus = controle(a$refus, motif, "construire_table", fragment), appels = a$suivi + a$construction == 0L) }
  tous(fiche_construction = sans_rien(rejouer_fiche(JEU_A, X_POS$fiche, list(tv = T_HF), X_POS), "construction_inattendue", "fiche de construction"),
       champ_etranger = sans_rien(rejouer_fiche(JEU_A, c(X_POS$fiche, CAS$marge$fiche["construction_suivie"]), list(tv = T_HF), X_POS), "construction_inattendue"),
       table_recue = sans_rien(rejouer(CAS$reference, autres, list(tv = T_M), construction = X_POS), "construction_inattendue"),
       absente = sans_rien(rejouer(CAS$marge, autres), "construction_suivie_absente", X_MAR$fiche$empreintes$resultat))
})
verifier("construction_suivie_discordante : autre objet, champ et deux valeurs cités ; représentation d'abord ; version de fiche non suivie et classe refusées par le contrôle commun ; le tout avant suivre_experience() ; objet altéré à empreinte consignée intacte -> objet_modifie", {
  r <- function(z, f = CAS$marge$fiche) appels(rejouer_fiche(JEU_N, f, construction = z))
  un <- function(a, ...) tous(refus = controle(a$refus, ...), appels = a$suivi == 0L)
  repr <- X_MAR; repr$fiche$empreintes$representation_resultat <- "autre"; repr$fiche$empreintes$resultat <- "b"
  version <- X_MAR; version$fiche$version_fiche <- 7L
  altere <- X_MAR; altere$table$valeurs$qx[1L] <- 0.5
  a <- r(altere)
  tous(autre = un(r(X_FER), "construction_suivie_discordante", "construire_table",
                  c("(empreintes/resultat : ", X_MAR$fiche$empreintes$resultat, X_FER$fiche$empreintes$resultat, "bit pour bit")),
       representation = un(r(repr), "construction_suivie_discordante", "construire_table", c("(empreintes/representation_resultat : tablexp resultat 1 dans la fiche, autre dans l'objet)")),
       version = un(r(version), "version_fiche_non_admise", "rapport"), classe = un(r(1), "rapport_objet_invalide", "rapport"),
       altere = controle(a$refus, "objet_modifie", "rapport", "Suivi d'expérience, table suivie") && a$suivi == 1L)
})
verifier("nature et forme de la fiche : objets suivi et rejeu, l'accès nommé ; deux champs de version ; aucun : message d'une construction ; construction_suivie absente ou mal formée ; version ; tous les champs en défaut en un refus", {
  r <- function(f, ...) refus_de(rejouer_fiche(JEU_N, f, ...))
  f <- CAS$marge$fiche
  p <- function(...) poser(f, ...)
  nc <- function(x, ...) controle(x, "fiche_non_conforme", "construire_table", c(...))
  rejeu <- structure(list(suivi = CAS$marge, bilan = data.frame()), class = "rejeu")
  aucun <- r(retirer(f, "version_fiche_suivi"))
  tous(suivi = nc(r(CAS$marge), "`suivi`", "x$fiche"), rejeu = nc(r(rejeu), "r$suivi$fiche"),
       rejeu_construction = nc(r(structure(list(construction = X_POS, bilan = data.frame()), class = "rejeu")), "r$construction$fiche"),
       double = nc(r(c(list(version_fiche = 8L), f)), "version_fiche et version_fiche_suivi"),
       double_avant_donnees = nc(refus_de(rejouer_fiche(1, c(list(version_fiche = 8L), f))), "version_fiche et version_fiche_suivi"),
       aucun = nc(aucun, "« version_fiche » : champ absent", "construire_table() ;"),
       version_forme = nc(r(p("version_fiche_suivi", 1)), "« version_fiche_suivi »", "suivre_experience() ;"),
       champ_absent = nc(r(retirer(f, "construction_suivie")), "« construction_suivie » : champ absent"),
       non_liste = nc(r(p("construction_suivie", "a")), "« construction_suivie »"),
       sans_empreintes = nc(r(retirer(f, "construction_suivie/empreintes")), "« construction_suivie »"),
       empreintes_vecteur = nc(r(p("construction_suivie/empreintes", c(resultat = "a", representation_resultat = "b"))), "« construction_suivie »"),
       version_avant_champ = controle(r(retirer(p("version_fiche_suivi", 2L), "construction_suivie")), "version_fiche_non_admise", "construire_table"),
       sans_resultat = nc(r(p("construction_suivie/empreintes/resultat", NA_character_)), "« construction_suivie »"),
       sans_representation = nc(r(retirer(f, "construction_suivie/empreintes/representation_resultat")), "« construction_suivie »"),
       plusieurs = nc(r(retirer(p("construction_suivie", 1), "roles")), "« roles »", "« construction_suivie »"),
       tables = nc(r(p("tables_reference", 1)), "« tables_reference »"),
       version = controle(r(p("version_fiche_suivi", 2L)), "version_fiche_non_admise", "construire_table", c("version_fiche_suivi 2 lue", "par ce code : 1.")))
})
verifier("refus de la première couche au rejeu d'une fiche de suivi : « le suivi est refusé » ; d'une fiche de construction : « la construction est refusée » ; rien n'est exécuté", {
  a <- appels(rejouer_fiche(JEU_M, poser(CAS$reference$fiche, "plan/etapes/exposition/par_annee", TRUE), list(tv = T_M)))
  x <- appels(rejouer_fiche(JEU_A, poser(X_POS$fiche, "plan/etapes/exposition/par_annee", TRUE), list(tv = T_HF)))
  tous(suivi = controle(a$refus, "par_annee_sans_annee", "donnees", "le suivi est refusé"), sans_reste = !grepl("la construction est refusée", conditionMessage(a$refus), fixed = TRUE),
       construction = controle(x$refus, "par_annee_sans_annee", "donnees", "la construction est refusée"),
       appels = a$suivi + a$construction + x$suivi + x$construction == 0L)
})
verifier("empreinte_table_discordante au rejeu, table reçue et table embarquée : textes d'une fiche de suivi et d'une fiche de construction, mêmes details", {
  recue <- function(...) refus_de(rejouer_fiche(...))
  s <- recue(JEU_M, CAS$reference$fiche, list(tv = T_AV)); x <- recue(JEU_A, X_POS$fiche, list(tv = T_M))
  fe <- CAS$embarquee$fiche; cle <- names(fe$tables_reference)
  e <- recue(HOMMES, poser(fe, paste0("tables_reference/", cle, "/empreinte"), "0"))
  c_ <- refus_de(tablexp:::controler_tables_rejeu(poser(fe$tables_reference, paste0(cle, "/empreinte"), "0"), NULL, fe$empreintes$code))
  du_suivi <- "La table est une entrée du suivi : l'effet d'une autre table se mesure par suivre_experience(), non par le rejeu."
  de_construction <- "La table est une entrée de la construction : l'effet d'une autre table se mesure par construire_table(), non par le rejeu."
  m <- "empreinte_table_discordante"; k <- "construire_table"
  tous(suivi = controle(s, m, k, du_suivi), construction = controle(x, m, k, de_construction),
       suivi_embarquee = controle(e, m, k, c(du_suivi, "a pu corriger cette table depuis le suivi (tableau avant / après et visa, ADR 0006)")),
       construction_embarquee = controle(c_, m, k, c(de_construction, "a pu corriger cette table depuis la construction (tableau avant / après et visa, ADR 0006)")),
       sans_reste = !any(grepl("construction|construire_table", c(conditionMessage(s), conditionMessage(e)))), details = identical(e$details, c_$details))
})
verifier("ordre des contrôles d'un suivi : version, argument construction, algorithme, représentation, plan, données, tables, identité de la construction", {
  f <- CAS$marge$fiche
  r <- function(f, donnees = JEU_A, construction = X_FER, ...) { z <- refus_de(rejouer_fiche(donnees, f, ..., construction = construction)); if (is.null(z)) "aucun" else z$motif }
  pose <- function(f, ...) { v <- list(...); for (n in names(v)) f <- poser(f, n, v[[n]]); f }
  algo <- list("empreintes/algorithme" = "sha256"); rep_ <- list("empreintes/representation" = "autre"); plan <- list("plan/suivi/niveau" = 2)
  tout <- do.call(pose, c(list(f), algo, rep_, plan))
  tous(version = identical(r(poser(tout, "version_fiche_suivi", 2L), construction = NULL), "version_fiche_non_admise"),
       argument = identical(r(tout, construction = NULL), "construction_suivie_absente"), algorithme = identical(r(tout), "algorithme_empreinte_inconnu"),
       representation = identical(r(do.call(pose, c(list(f), rep_, plan))), "representation_non_admise"), plan = identical(r(do.call(pose, c(list(f), plan))), "niveau_invalide"),
       donnees = identical(r(f), "empreinte_donnees_discordante"), tables = identical(r(f, JEU_N, tables_reference = list(tv = T_HF)), "table_reference_inattendue"),
       identite = identical(r(f, JEU_N), "construction_suivie_discordante"),
       table_absente = identical({ z <- refus_de(rejouer(CAS$reference, JEU_M)); z$motif }, "table_reference_absente"),
       table_autre = identical({ z <- refus_de(rejouer(CAS$reference, JEU_M, list(tv = T_AV))); z$motif }, "empreinte_table_discordante"),
       donnees_mal_formees = identical(r(f, 1), "donnees_mal_formees"))
})
