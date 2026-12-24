# -----------------------------------------------------------------------------
#  tests/unitaires/test_ponderation_fay_feuer.R : contre-vérification des
#  bornes de Fay-Feuer du taux de Poisson pondéré par les montants par le
#  package asht (E2.8 ; issue #627, critère 3 ; ADR 0002, septième annotation,
#  A20, M1194), étapes `exposition` et `brut`
#
#  Nature des attendus : contre-vérification. Relevé
#  tests/contre_verification/valeurs_fay_feuer_asht.csv, produit hors CI par
#  tests/contre_verification/fay_feuer_asht.R (R 4.3.3, asht 1.0.3) sur le jeu
#  tests/contre_verification/jeu_fay_feuer.csv, lu ici à l'exécution (ADR 0002,
#  cinquième annotation, A16). `asht` n'est jamais chargé par une batterie
#  (bilan() compte en échec tout espace de noms hors priorité base).
#
#  Le relevé donne les bornes de l'espérance de la somme pondérée ; celles du
#  taux s'en déduisent par l'exposition pondérée (jours pondérés du relevé,
#  comptés sans le moteur, / 365).
#
#  Tolérance : 1e-12 en relatif, tolérance de mesure et non borne garantie.
#  Écart maximal mesuré le 24/12/2026 : 8,9e-16. Les deux programmes appellent
#  stats::qgamma() ; ils diffèrent par l'ordre des opérations et par la queue
#  demandée (asht : 1 - alpha/2 ; moteur : alpha/2, queue supérieure). Un
#  dépassement n'est pas à absorber en élargissant la tolérance : question à
#  actuary.
#  Portée : la formule et son branchement (carrés par tête, plus grand montant
#  exposé), non la couverture (tests/mesures/constat_couverture_ponderation.R).
# -----------------------------------------------------------------------------

D <- as.Date
FICHIER_JEU_FF <- file.path(RACINE, "tests", "contre_verification", "jeu_fay_feuer.csv")
FICHIER_FF <- file.path(RACINE, "tests", "contre_verification", "valeurs_fay_feuer_asht.csv")
TOL_FF <- 1e-12
FF <- local({
  if (!file.exists(FICHIER_FF) || !file.exists(FICHIER_JEU_FF)) return(NULL)
  l <- readLines(FICHIER_FF, warn = FALSE, encoding = "UTF-8")
  v <- utils::read.csv(text = l[!startsWith(l, "#")], stringsAsFactors = FALSE,
                       colClasses = c("character", "integer", "numeric", "integer", rep("numeric", 6L), "character"))
  j <- utils::read.csv(FICHIER_JEU_FF, comment.char = "#", stringsAsFactors = FALSE)
  for (k in c("naissance", "entree", "sortie")) j[[k]] <- D(ifelse(j[[k]] == "", NA, j[[k]]))
  list(entete = l[startsWith(l, "#")], releve = v, jeu = j)
})

verifier("relevé asht : fichiers versés ; en-tête complet (R, asht 1.0.3, date, absence de Java, sessionInfo) ; quatre segments, deux âges, deux niveaux", {
  if (is.null(FF)) "relevé ou jeu absent (tests/contre_verification/, à produire par fay_feuer_asht.R)"
  else {
    e <- FF$entete; v <- FF$releve
    any(startsWith(e, "# R : R version ")) && "# asht : 1.0.3" %in% e && any(startsWith(e, "# date : ")) &&
      any(startsWith(e, "# absence de Java : ")) && any(startsWith(e, "# sessionInfo()")) &&
      identical(paste(v$segment, v$age, v$niveau),
                paste(rep(c("A", "B", "C", "D"), each = 4L), rep(51:52, each = 2L), c(0.95, 0.99)))
  }
})

# Table poisson_pondere du jeu fixé, segmentée, au niveau donné.
table_ff <- function(niveau) {
  p <- list(transition = list(depart = "vivant", arrivee = "deces"),
            periode = list(debut = D("2021-01-01"), fin = D("2022-12-31")), delai_declaration = 0,
            definition_montant = list(nature = "capital décès", date_mesure = "constant", reassurance = "brut"),
            segmentation = "segment",
            validite_usage = list(date_certification = D(character(0)), echeance_validite = D(character(0)), usage_declare = character(0)),
            etapes = list(donnees = list(exclusions = character(0)),
                          exposition = list(convention = "plus_fine", par_annee = FALSE),
                          brut = list(estimateurs = "poisson", niveau = niveau)))
  construire_table(FF$jeu, c(id_contrat = "contrat", id_tete = "tete", date_naissance = "naissance", date_entree = "entree",
                             date_sortie = "sortie", cause_sortie = "cause", montant = "montant", segment = "segment"),
                   p)$etapes$brut$resultat$poisson_pondere
}
for (niveau in c(0.95, 0.99))
  verifier(sprintf("contre-vérification par asht::wspoissonTest(wmtype = \"max\") (relevé hors CI), niveau %.2f : huit cellules ; événements, somme pondérée, somme des carrés par tête et plus grand montant exposé égaux ; exposition pondérée et deux bornes de Fay-Feuer à 1e-12 en relatif, borne inférieure nulle sans événement", niveau), {
    m <- table_ff(niveau); v <- FF$releve[FF$releve$niveau == niveau, ]
    exposition <- v$jours_ponderes / 365
    egaux <- c(cles = identical(paste(m$segment, m$age), paste(v$segment, v$age)), D = identical(m$evenements, v$evenements),
               Dw = identical(m$evenements_ponderes, v$somme_ponderee), V = identical(m$somme_carres_montants, v$somme_carres),
               wM = identical(m$montant_maximal, v$poids_maximal), etat = all(m$etat == "defini"))
    r <- list(proche(m$exposition_centrale_ponderee, exposition, rel = TOL_FF, abs = 0),
              proche(m$borne_inf_fay_feuer, v$borne_inf_somme / exposition, rel = TOL_FF, abs = 0),
              proche(m$borne_sup_fay_feuer, v$borne_sup_somme / exposition, rel = TOL_FF, abs = 0))
    if (!all(egaux)) paste("différents :", paste(names(egaux)[!egaux], collapse = ", "))
    else if (!all(vapply(r, isTRUE, NA))) unlist(Filter(is.character, r))
    else TRUE
  })

verifier("jeu du relevé (ADR 0002, A20, point 3) : montants inégaux ; plus grand montant porté par une tête sans événement et par une tête décédée au-delà de son montant au décès ; montants tous égaux ; cellule sans événement ; le plus grand montant des seuls décès (appel direct) déplace la borne supérieure du relevé de plus de 5 % dans les cellules A 51, B 51, B 52 et D 52, et d'elles seules", {
  v <- FF$releve[FF$releve$niveau == 0.95, ]; cle <- paste(v$segment, v$age)
  t <- lapply(strsplit(v$termes, " ", fixed = TRUE), function(x) {
    z <- do.call(rbind, strsplit(x, ":", fixed = TRUE))
    data.frame(tete = z[, 1L], x = as.integer(z[, 2L]), w = as.numeric(z[, 3L]), stringsAsFactors = FALSE)
  })
  names(t) <- cle
  porteur <- vapply(t, function(z) z$tete[which.max(z$w)], ""); decedee <- mapply(function(z, p) any(z$x[z$tete == p] == 1L), t, porteur)
  w_deces <- vapply(t, function(z) max(0, z$w[z$x == 1L]), 0); k <- v$evenements > 0L
  f <- tablexp:::taux_poisson_pondere(v$evenements[k], v$somme_ponderee[k], rep(1, sum(k)), v$somme_carres[k], w_deces[k], 0.95)
  ecart <- abs(f$borne_sup_fay_feuer / v$borne_sup_somme[k] - 1)
  identical(unname(porteur[c("B 51", "B 52")]), c("TB1", "TB2")) && !decedee[["B 51"]] && decedee[["B 52"]] &&
    w_deces[["B 52"]] < v$poids_maximal[cle == "B 52"] && all(t[["C 51"]]$w == 100) && v$evenements[cle == "D 51"] == 0L &&
    identical(cle[k][ecart > 0.05], c("A 51", "B 51", "B 52", "D 52"))
})
