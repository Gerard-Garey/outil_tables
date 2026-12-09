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
#  Témoins rouges : chacun des cinq cas échouait sur les expressions du
#  script d'avant #510 (voir le message de commit).
# -----------------------------------------------------------------------------

sys.source(file.path(RACINE, "tests", "mesures", "outils_restitution_permutation.R"), envir = environment())

tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], collapse = " ; ") }
# Avertissements capturés : -Inf de max() sur des NA se signale par un avertissement.
avec_avertissements <- function(expr) {
  av <- character(0)
  v <- withCallingHandlers(expr, warning = function(w) { av <<- c(av, conditionMessage(w)); invokeRestart("muffleWarning") })
  list(valeur = v, avertissements = av)
}
SOUS_TOL <- "sous tolérance"
ECART <- "écart"

verifier("#510 admis() : identique et sous tolérance admis ; écart, sans tolérance déclarée et NA non admis, jamais NA (verdict NA = écart, cas 1)", {
  v <- c("identique", SOUS_TOL, ECART, "sans tolérance déclarée", NA)
  a <- admis(v)
  tous(list(valeurs = identical(a, c(TRUE, TRUE, FALSE, FALSE, FALSE)), sans_na = !anyNA(a),
            vide = identical(admis(character(0)), logical(0)),
            vecteur_na = identical(admis(c(NA_character_, NA_character_)), c(FALSE, FALSE))))
})

verifier("#510 lignes_en_ecart() : un verdict NA est une ligne d'écart nommée (plan et chemin intacts), aucune ligne entièrement NA ; sans verdict NA, même résultat que l'expression d'avant", {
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

verifier("#510 resumer_cle() : sans verdict NA, libellés d'avant inchangés (marge 20, marge < 10 signalée, écart nul infinie, classe exacte 0 OK, hors classe) ; écart non défini sur un chemin admis : sans objet", {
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

verifier("#510 texte_ecart_max() : une classe sans aucun écart défini se lit « sans objet », sans -Inf ni avertissement (cas 2) ; sinon maximum au format %.3g, NA ignorés", {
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
