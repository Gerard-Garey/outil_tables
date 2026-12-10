# -----------------------------------------------------------------------------
#  tests/unitaires/test_regle_absolue_permutation.R : restitution du mode 497
#  de tests/mesures/regle_absolue_permutation.R (issue #510, constats 2 et 3 du
#  /code-review de B55 ; étape (2) de B57)
#
#  Aides : tests/mesures/outils_restitution_permutation.R (ASCII seul),
#  chargées par sys.source(), comme le fait le script de mesure. Le script
#  lui-même (hors CI, plusieurs minutes) n'est pas lancé ici : ses cas sont
#  éprouvés sur les fonctions qu'il appelle, avec des entrées écrites à la
#  main. Littéraux non ASCII en échappements \uXXXX (fichier lu aussi sous la
#  locale C).
#
#  Nature des attendus (ADR 0007, point 11.4) : valeurs écrites à la main
#  (verdicts, libellés, décomptes), sans calcul de grandeur du moteur.
#  Témoins rouges de #510 : chacun des cinq cas échouait sur les expressions
#  du script d'avant #510 (voir le message de commit) ; ceux de #509 (valeurs
#  non exercées, balayage des marges, clés exactes hors périmètre) éprouvent les
#  aides ajoutées à l'étape (3a) de B57.
# -----------------------------------------------------------------------------

sys.source(file.path(RACINE, "tests", "mesures", "outils_restitution_permutation.R"), envir = environment())

tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], collapse = " ; ") }
# Avertissements capturés : -Inf de max() sur des NA se signale par un avertissement.
avec_avertissements <- function(expr) {
  av <- character(0)
  v <- withCallingHandlers(expr, warning = function(w) { av <<- c(av, conditionMessage(w)); invokeRestart("muffleWarning") })
  list(valeur = v, avertissements = av)
}
SOUS_TOL <- "sous tol\u00e9rance"
ECART <- "\u00e9cart"

verifier("#510 admis() : identique et sous tol\u00e9rance admis ; \u00e9cart, sans tol\u00e9rance d\u00e9clar\u00e9e et NA non admis, jamais NA (verdict NA = \u00e9cart, cas 1)", {
  v <- c("identique", SOUS_TOL, ECART, "sans tol\u00e9rance d\u00e9clar\u00e9e", NA)
  a <- admis(v)
  tous(list(valeurs = identical(a, c(TRUE, TRUE, FALSE, FALSE, FALSE)), sans_na = !anyNA(a),
            vide = identical(admis(character(0)), logical(0)),
            vecteur_na = identical(admis(c(NA_character_, NA_character_)), c(FALSE, FALSE))))
})

verifier("#510 lignes_en_ecart() : un verdict NA est une ligne d'\u00e9cart nomm\u00e9e (plan et chemin intacts), aucune ligne enti\u00e8rement NA ; sans verdict NA, m\u00eame r\u00e9sultat que l'expression d'avant", {
  tab <- data.frame(plan = c("R21", "R21", "R22", "R22"), graine = 1:4, chemin = c("a/x", "a/y", "b/x", "b/y"),
                    verdict = c("identique", NA, ECART, SOUS_TOL), stringsAsFactors = FALSE)
  nv <- lignes_en_ecart(tab)
  propre <- tab[1:3, ]; propre$verdict[2L] <- "identique"
  tous(list(deux_lignes = nrow(nv) == 2L, plans = identical(nv$plan, c("R21", "R22")),
            chemins = identical(nv$chemin, c("a/y", "b/x")), sans_ligne_na = !anyNA(nv$plan) && !anyNA(nv$chemin),
            nombre_de_chemins = length(unique(nv$chemin)) == 2L,
            inchange = identical(lignes_en_ecart(propre), propre[propre$verdict %in% ECART, , drop = FALSE]),
            aucun = nrow(lignes_en_ecart(tab[c(1L, 4L), ])) == 0L))
})

verifier("#510 resumer_cle() : un verdict NA ne l\u00e8ve aucune erreur, met la cl\u00e9 hors classe (hors TRUE, jamais NA), sans marge, et se lit \u00ab verdict manquant \u00bb et \u00ab NON \u00c9VALU\u00c9 ! \u00bb, classe exacte comprise ; \u00ab non fini \u00bb r\u00e9serv\u00e9 au verdict \u00ab \u00e9cart \u00bb sous la classe", {
  NON_EVALUE <- "NON \u00c9VALU\u00c9 !"
  # Verdict NA, écart fini sous la classe : le test de la marge et du libellé s'arrêtait sur « missing value ».
  x1 <- data.frame(ecart = c(1e-16, 2e-16), verdict = c("identique", NA), stringsAsFactors = FALSE)
  r1 <- resumer_cle(x1, 1e-14)
  # Verdict NA, écart NA (aucun élément fini à comparer).
  x2 <- data.frame(ecart = NA_real_, verdict = NA_character_, stringsAsFactors = FALSE)
  r2 <- resumer_cle(x2, 1e-14)
  # Classe exacte avec un verdict NA : non évalué, non « écart non nul ».
  r3 <- resumer_cle(x2, 0)
  # Verdict NA sur un chemin, autre chemin en écart supérieur à la classe : la ligne de l'écart maximal est citée.
  x4 <- data.frame(ecart = c(NA, 3e-14), verdict = c(NA, ECART), stringsAsFactors = FALSE)
  r4 <- resumer_cle(x4, 1e-14)
  # Verdict « écart » sous la classe (élément non fini), sans NA : « non fini ».
  r5 <- resumer_cle(data.frame(ecart = 2e-16, verdict = ECART, stringsAsFactors = FALSE), 1e-14)
  tous(list(hors1 = identical(r1$hors, TRUE), marge1 = is.na(r1$marge), nf1 = identical(r1$non_fini, FALSE),
            txt1 = identical(r1$ecart_texte, "verdict manquant") && identical(r1$marge_texte, NON_EVALUE),
            hors2 = identical(r2$hors, TRUE), marge2 = is.na(r2$marge),
            txt2 = identical(r2$ecart_texte, "verdict manquant") && identical(r2$marge_texte, NON_EVALUE),
            exacte3 = identical(r3$hors, TRUE) && is.na(r3$marge) && identical(r3$marge_texte, NON_EVALUE),
            maximum4 = r4$j == 2L && identical(r4$hors, TRUE) && is.na(r4$marge) && identical(r4$ecart_texte, "verdict manquant"),
            non_fini5 = identical(r5$hors, TRUE) && is.na(r5$marge) && identical(r5$non_fini, TRUE) &&
              identical(r5$ecart_texte, "non fini") && identical(r5$marge_texte, "HORS CLASSE !")))
})

verifier("#510 resumer_cle() : sans verdict NA, libell\u00e9s d'avant inchang\u00e9s (marge 20, marge < 10 signal\u00e9e, \u00e9cart nul infinie, classe exacte 0 OK, hors classe) ; \u00e9cart non d\u00e9fini sur un chemin admis : sans objet", {
  ok <- function(e, tol, verdict = "identique") resumer_cle(data.frame(ecart = e, verdict = verdict, stringsAsFactors = FALSE), tol)
  tous(list(marge20 = identical(ok(5e-16, 1e-14)$marge_texte, "20") && isTRUE(all.equal(ok(5e-16, 1e-14)$marge, 20)),
            ecart_texte = identical(ok(5e-16, 1e-14)$ecart_texte, "5e-16"),
            sous10 = identical(ok(2e-15, 1e-14, SOUS_TOL)$marge_texte, "5 <10 !"),
            nul = identical(ok(0, 1e-14)$marge_texte, "infinie (0)") && is.na(ok(0, 1e-14)$marge),
            exacte = identical(ok(0, 0)$marge_texte, "exacte : 0 OK"),
            hors = identical(ok(3e-14, 1e-14, ECART)$marge_texte, "HORS CLASSE !") && !ok(3e-14, 1e-14, ECART)$non_fini,
            maximum = resumer_cle(data.frame(ecart = c(1e-16, 4e-16, 2e-16), verdict = "identique", stringsAsFactors = FALSE), 1e-14)$j == 2L,
            sans_objet = identical(ok(NA_real_, 1e-14)$marge_texte, "sans objet") && identical(ok(NA_real_, 1e-14)$ecart_texte, "sans objet")))
})

verifier("#510 texte_ecart_max() : une classe sans aucun \u00e9cart d\u00e9fini se lit \u00ab sans objet \u00bb, sans -Inf ni avertissement (cas 2) ; sinon maximum au format %.3g, NA ignor\u00e9s", {
  a <- avec_avertissements(texte_ecart_max(c(NA_real_, NA_real_)))
  b <- avec_avertissements(texte_ecart_max(c(NA_real_, 2.5e-15, 1e-16)))
  tous(list(sans_objet = identical(a$valeur, "sans objet"), sans_avertissement_a = !length(a$avertissements),
            maximum = identical(b$valeur, "2.5e-15"), sans_avertissement_b = !length(b$avertissements),
            vide = identical(texte_ecart_max(numeric(0)), "sans objet"),
            nul = identical(texte_ecart_max(c(0, 0)), "0")))
})

verifier("#510 chemins_en_ecart_constat() : un verdict NA est un chemin en \u00e9cart nomm\u00e9 (ni admis ni constat), jamais un \u00e9l\u00e9ment NA ; %in% du compte des constats et de \"identique\" sans NA", {
  CONSTAT <- "constat hors plateforme"
  g <- data.frame(chemin = c("a", "b", "c", "d", "e"), verdict = c("identique", SOUS_TOL, CONSTAT, NA, ECART),
                  stringsAsFactors = FALSE)
  ch <- chemins_en_ecart_constat(g, CONSTAT)
  tous(list(chemins = identical(ch, c("d", "e")), sans_na = !anyNA(ch),
            sans_constat = identical(chemins_en_ecart_constat(g[1:3, ], CONSTAT), character(0)),
            compte_constat = sum(g$verdict %in% CONSTAT) == 1L, compte_identique = sum(g$verdict %in% "identique") == 1L))
})

verifier("#509 valeurs_non_exercees() : vrai si toutes les valeurs compar\u00e9es valent 0 ou NA (ou s'il n'y en a aucune), faux d\u00e8s une valeur non nulle, y compris Inf, sur un chemin quelconque ; resumer_cle() lit \u00ab non exerc\u00e9e \u00bb \u00e0 la place de \u00ab infinie (0) \u00bb seulement pour un \u00e9cart nul admis", {
  NON_EXERCEE <- "non exerc\u00e9e"
  x0 <- data.frame(ecart = 0, verdict = "identique", stringsAsFactors = FALSE)
  tous(list(zeros = isTRUE(valeurs_non_exercees(list(c(0, 0, 0)))),
            zeros_et_na = isTRUE(valeurs_non_exercees(list(c(0, NA, NaN), NA_real_))),
            deux_chemins = isTRUE(valeurs_non_exercees(list(a = c(0, 0), b = 0))),
            aucune_valeur = isTRUE(valeurs_non_exercees(list(numeric(0)))) && isTRUE(valeurs_non_exercees(list())),
            une_non_nulle = identical(valeurs_non_exercees(list(c(0, 1e-300, 0))), FALSE),
            un_autre_chemin = identical(valeurs_non_exercees(list(c(0, 0), c(NA, 2))), FALSE),
            infini = identical(valeurs_non_exercees(list(c(0, Inf))), FALSE),
            negative = identical(valeurs_non_exercees(list(-1)), FALSE),
            libelle = identical(resumer_cle(x0, 1e-14, exercee = FALSE)$marge_texte, NON_EXERCEE) &&
              identical(resumer_cle(x0, 1e-14, exercee = FALSE)$non_exercee, TRUE),
            defaut_inchange = identical(resumer_cle(x0, 1e-14)$marge_texte, "infinie (0)") && identical(resumer_cle(x0, 1e-14)$non_exercee, FALSE),
            exacte = identical(resumer_cle(x0, 0, exercee = FALSE)$marge_texte, "exacte : 0 OK, non exerc\u00e9e"),
            ecart_non_nul = identical(resumer_cle(data.frame(ecart = 2e-15, verdict = "identique", stringsAsFactors = FALSE), 1e-14, exercee = FALSE)$marge_texte, "5 <10 !"),
            hors_classe = identical(resumer_cle(data.frame(ecart = 0, verdict = ECART, stringsAsFactors = FALSE), 1e-14, exercee = FALSE)$non_exercee, FALSE)))
})

verifier("#509 balayage_marges() : une ligne par cl\u00e9 de classe non exacte dont la marge est sous le seuil ou qui est hors classe (hors classe d'abord, puis marge croissante), plan et graine du maximum ; cl\u00e9 exacte, \u00e9cart nul et marge au seuil exclus ; table vide aux m\u00eames colonnes", {
  mk <- function(cle, tol, ecart, verdict = "identique", plan = "R9", graine = 1L)
    data.frame(plan = plan, graine = graine, chemin = paste0("etapes/", cle), cle = cle, tolerance = tol, ecart = ecart,
               verdict = verdict, stringsAsFactors = FALSE)
  tab <- rbind(mk("a/ok", 1e-12, 1e-14), mk("a/ok", 1e-12, 1e-16, graine = 2L),
               mk("b/serree", 1e-14, 2e-15, plan = "R11", graine = 3L), mk("b/serree", 1e-14, 1e-15, graine = 4L),
               mk("c/seuil", 1e-14, 5e-16), mk("d/nulle", 1e-14, 0), mk("e/exacte", 0, 0),
               mk("f/hors", 1e-12, 3e-12, ECART, plan = "R18", graine = 5L), mk("g/moyenne", 1e-12, 8e-14, SOUS_TOL),
               mk("h/sans_tolerance", NA_real_, 1e-3, "sans tol\u00e9rance d\u00e9clar\u00e9e"))
  b <- balayage_marges(tab, 20)
  v <- balayage_marges(tab[tab$cle %in% c("a/ok", "e/exacte"), ], 20)
  tous(list(cles = identical(b$cle, c("f/hors", "b/serree", "g/moyenne")),
            hors = identical(b$hors, c(TRUE, FALSE, FALSE)),
            marges = isTRUE(all.equal(b$marge[2:3], c(5, 12.5))) && is.na(b$marge[1L]),
            maximum = identical(b$plan, c("R18", "R11", "R9")) && identical(as.integer(b$graine), c(5L, 3L, 1L)),
            seuil_exclu = !("c/seuil" %in% b$cle),
            plus_large = "c/seuil" %in% balayage_marges(tab, 21)$cle,
            vide = nrow(v) == 0L && identical(names(v), names(b)),
            sans_ligne = nrow(balayage_marges(tab[0, ], 20)) == 0L))
})

verifier("#509 texte_marge_classe() : \u00ab non exerc\u00e9e \u00bb seulement si la cl\u00e9 l'est et que l'\u00e9cart est nul ; une cl\u00e9 aux nominaux nuls et \u00e0 l'\u00e9cart non nul s'affiche en \u00e9cart (marge chiffr\u00e9e), jamais \u00ab non exerc\u00e9e \u00bb ; verdict manquant \u00ab NON \u00c9VALU\u00c9 ! \u00bb et \u00e9l\u00e9ment non fini \u00ab HORS CLASSE ! \u00bb comme resumer_cle(), jamais \u00ab Inf \u00bb ni une marge > 10 (revue de B57)", {
  NON_EXERCEE <- "non exerc\u00e9e"
  NON_EVALUE <- "NON \u00c9VALU\u00c9 !"
  # Les tables de marges de CLES_496 et CLES_509 lisent les champs de resumer_cle() de la table principale (sans_verdict, non_fini, j).
  sv <- resumer_cle(data.frame(ecart = c(1e-16, 2e-16), verdict = c("identique", NA), stringsAsFactors = FALSE), 1e-14)
  nf <- resumer_cle(data.frame(ecart = 0, verdict = ECART, stringsAsFactors = FALSE), 1e-14)
  nf_na <- resumer_cle(data.frame(ecart = NA_real_, verdict = ECART, stringsAsFactors = FALSE), 1e-14)
  hc <- resumer_cle(data.frame(ecart = 3e-14, verdict = ECART, stringsAsFactors = FALSE), 1e-14)
  tout_na <- resumer_cle(data.frame(ecart = c(NA_real_, NA_real_), verdict = c(NA, NA), stringsAsFactors = FALSE), 1e-14)
  # Nominaux nuls (valeurs_non_exercees() vrai) mais écart non nul : resumer_cle() ne pose pas non_exercee, le texte chiffre la marge.
  r <- resumer_cle(data.frame(ecart = 2e-15, verdict = "identique", stringsAsFactors = FALSE), 1e-14, exercee = FALSE)
  r0 <- resumer_cle(data.frame(ecart = 0, verdict = "identique", stringsAsFactors = FALSE), 1e-14, exercee = FALSE)
  tous(list(ecart_non_nul = identical(texte_marge_classe(2e-15, 1e-14, r$non_exercee), "5"),
            garde_du_texte = identical(texte_marge_classe(2e-15, 1e-14, TRUE), "5"),
            ecart_nul_non_exercee = identical(texte_marge_classe(0, 1e-14, r0$non_exercee), NON_EXERCEE),
            ecart_nul_exercee = identical(texte_marge_classe(0, 1e-14, FALSE), "Inf"),
            ecart_na = identical(texte_marge_classe(NA_real_, 1e-14, FALSE), "NA"),
            # Verdict NA, écart fini sous la classe : sans le champ, « 50 » (marge à 1e-12 : 1e-12 / 2e-16 > 10) au lieu de NON ÉVALUÉ.
            sans_verdict = identical(sv$sans_verdict, TRUE) && identical(sv$j, 2L) &&
              identical(texte_marge_classe(sv$ecart, 1e-12, FALSE, sv$sans_verdict, sv$non_fini), NON_EVALUE) &&
              identical(texte_marge_classe(NA_real_, 1e-12, FALSE, TRUE), NON_EVALUE) &&
              identical(texte_marge_classe(0, 1e-12, TRUE, TRUE), NON_EVALUE),
            # Verdict « écart » d'écart fini nul : sans le champ, « Inf » ; écart non défini : « NA ».
            non_fini = identical(nf$non_fini, TRUE) && identical(texte_marge_classe(nf$ecart, 1e-12, FALSE, nf$sans_verdict, nf$non_fini), "HORS CLASSE !") &&
              identical(texte_marge_classe(nf_na$ecart, 1e-12, FALSE, nf_na$sans_verdict, nf_na$non_fini), "HORS CLASSE !"),
            # Écart fini au-dessus de la classe en vigueur : la marge à la classe voisine reste chiffrée (4e-14 sous 1e-12 : 33,3).
            hors_ecart_chiffre = identical(hc$non_fini, FALSE) && identical(hc$sans_verdict, FALSE) &&
              identical(texte_marge_classe(hc$ecart, 1e-12, FALSE, hc$sans_verdict, hc$non_fini), "33.3"),
            # Aucun écart défini et aucun verdict : resumer_cle() retombe sur la ligne 1 (plan et graine des deux tables concordent).
            ligne_un = identical(tout_na$j, 1L) && identical(sv$j, 2L) && identical(nf_na$j, 1L),
            defauts_inchanges = identical(texte_marge_classe(0, 1e-14, FALSE, FALSE, FALSE), "Inf") &&
              identical(texte_marge_classe(2e-15, 1e-14, FALSE, FALSE, FALSE), "5")))
})

verifier("#509 cles_exactes_en_ecart() : cl\u00e9s de classe exacte hors p\u00e9rim\u00e8tre au verdict non admis (NA compris), sans doublon ; p\u00e9rim\u00e8tre, classes non exactes et verdicts admis exclus", {
  mk <- function(cle, tol, verdict, plan = "R9") data.frame(plan = plan, chemin = paste0("etapes/", cle), cle = cle, tolerance = tol,
                                                             verdict = verdict, stringsAsFactors = FALSE)
  tab <- rbind(mk("x/ecart", 0, ECART), mk("x/ecart", 0, "identique"), mk("x/na", 0, NA_character_), mk("x/ok", 0, "identique"),
               mk("x/perimetre", 0, ECART), mk("y/relative", 1e-14, ECART), mk("z/sans", NA_real_, ECART))
  tous(list(cles = identical(cles_exactes_en_ecart(tab, "x/perimetre"), c("x/ecart", "x/na")),
            perimetre_complet = identical(cles_exactes_en_ecart(tab, c("x/perimetre", "x/ecart", "x/na")), character(0)),
            propre = identical(cles_exactes_en_ecart(tab[c(2L, 4L), ], character(0)), character(0)),
            vide = identical(cles_exactes_en_ecart(tab[0, ], character(0)), character(0)),
            # Constat déclaré : le couple (plan, chemin) est exclu, le même chemin dans un autre plan ne l'est pas.
            constat = identical(cles_exactes_en_ecart(rbind(mk("x/q", 0, ECART, "R18"), mk("x/q", 0, ECART, "R9")), character(0),
                                                      data.frame(plan = "R18", chemin = "etapes/x/q")), "x/q") &&
              identical(cles_exactes_en_ecart(mk("x/q", 0, ECART, "R18"), character(0), data.frame(plan = "R18", chemin = "etapes/x/q")), character(0))))
})
