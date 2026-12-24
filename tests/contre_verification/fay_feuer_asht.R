# -----------------------------------------------------------------------------
#  tests/contre_verification/fay_feuer_asht.R : valeurs de contre-vérification
#  des bornes de Fay-Feuer du taux de Poisson pondéré par les montants, par
#  asht::wspoissonTest() (issue #627, critère 3 ; ADR 0002, septième
#  annotation du 23/12/2026, A20, M1194)
#
#  HORS CI ET HORS BATTERIE : exécuté à la main, sur ordre du mainteneur, sur
#  un poste muni de `asht` ; jamais sourcé par une batterie (bilan() compte en
#  échec tout espace de noms hors priorité base). N'emploie pas tablexp : il ne
#  lit que les contrats du jeu fixé tests/contre_verification/jeu_fay_feuer.csv.
#
#  Avant toute exécution de `asht` : absence de Java dans la fermeture
#  récursive de ses dépendances installées (Depends, Imports, LinkingTo, par
#  tools::package_dependencies() ; champ SystemRequirements de chaque
#  DESCRIPTION) ; rJava, xlsx et xlsxjars absents de la fermeture et des
#  bibliothèques. Le script s'arrête sinon, ou si une dépendance n'est pas
#  installée (dépendances inconnues).
#
#  Méthode : par segment et par année (un âge par année dans ce jeu), chaque
#  jour, montant en vigueur de chaque tête, jour d'entrée compris, jour de
#  sortie exclu (365 jours par an). Une tête en vigueur au moins un jour donne
#  un terme de la somme pondérée de Poisson (décompte x, poids w) :
#   - tête décédée dans l'année : x = 1, w = somme des montants de ses contrats
#     clos par le décès (somme par tête : un seul terme, un seul carré) ;
#   - tête sans décès : x = 0, w = son plus grand montant en vigueur un même
#     jour de l'année ;
#   - tête décédée dont le montant en vigueur a dépassé dans l'année le montant
#     au décès : un second terme, x = 0, w = ce plus grand montant.
#  wspoissonTest(wmtype = "max") ajoute à la borne supérieure le maximum des
#  poids de tous les termes, x nul compris : c'est ici le plus grand montant
#  exposé w_M, que ses porteurs décèdent ou non. Les termes à x = 0 n'entrent
#  ni dans la somme pondérée ni dans la somme des carrés.
#  Les bornes écrites sont celles de l'espérance de la somme pondérée ; celles
#  du taux s'obtiennent en les divisant par l'exposition pondérée,
#  jours_ponderes / 365 (jours comptés par ce script, sans asht).
#
#  Portée (A20, point 4) : la formule et son branchement, non la couverture.
#
#  Écrit, par segment, âge et niveau (0,95 et 0,99) : événements, somme
#  pondérée rendue par asht (estimate), somme des carrés, plus grand poids,
#  jours pondérés, bornes rendues par asht (conf.int), en %.17g ; termes de
#  l'appel, « tête:x:w » séparés par des espaces.
#
#  Le fichier de valeurs porte en en-tête (lignes « # ») R.version.string,
#  packageVersion("asht"), la date, le contrôle de l'absence de Java, les
#  versions de la fermeture et sessionInfo(). Il est versionné par commit
#  `tests:` de la session principale, sur ordre du mainteneur ; toute
#  régénération est accompagnée d'un tableau avant / après.
#
#  Usage (depuis la racine du dépôt ; R_LIBS : bibliothèque qui contient asht) :
#      R_LIBS=<bibliothèque> Rscript tests/contre_verification/fay_feuer_asht.R [fichier]
#  Sans argument : tests/contre_verification/valeurs_fay_feuer_asht.csv.
# -----------------------------------------------------------------------------

local({
  args_r <- commandArgs(FALSE)
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", args_r, value = TRUE)), fixed = TRUE)
  dossier <- if (length(f)) dirname(normalizePath(f[1L])) else file.path("tests", "contre_verification")
  args <- commandArgs(trailingOnly = TRUE)
  sortie <- if (length(args)) args[1L] else file.path(dossier, "valeurs_fay_feuer_asht.csv")

  # --- absence de Java, avant de charger asht ---
  JAVA <- c("rJava", "xlsx", "xlsxjars")
  CHAMPS <- c("Depends", "Imports", "LinkingTo")
  installes <- utils::installed.packages(fields = "SystemRequirements")
  installes <- installes[!duplicated(installes[, "Package"]), , drop = FALSE]   # premier de .libPaths(), celui que library() charge
  if (!"asht" %in% rownames(installes)) stop("package asht non installé (R_LIBS)")
  base <- rownames(installes)[installes[, "Priority"] %in% "base"]
  fermeture <- sort(setdiff(c("asht", tools::package_dependencies("asht", db = installes, which = CHAMPS, recursive = TRUE)$asht),
                            base), method = "radix")
  absents <- setdiff(fermeture, rownames(installes))
  if (length(absents)) stop("dépendances non installées, contrôle de Java impossible : ", paste(absents, collapse = ", "))
  exigences <- installes[fermeture, "SystemRequirements"]
  java <- c(intersect(fermeture, JAVA), fermeture[grepl("java", exigences, ignore.case = TRUE)])
  if (length(java)) stop("dépendance à Java, asht est écarté (ADR 0002, A20) : ", paste(java, collapse = ", "))
  if (any(JAVA %in% rownames(installes))) stop("package Java installé dans les bibliothèques")

  # --- termes de la somme pondérée, par segment et par année ---
  jeu <- utils::read.csv(file.path(dossier, "jeu_fay_feuer.csv"), comment.char = "#", stringsAsFactors = FALSE)
  entree <- as.Date(jeu$entree)
  sortie_c <- as.Date(ifelse(jeu$sortie == "", NA, jeu$sortie))
  termes_cellule <- function(g, annee) {
    jours <- seq(as.Date(sprintf("%d-01-01", annee)), as.Date(sprintf("%d-12-31", annee)), by = "day")
    s <- which(jeu$segment == g)
    vigueur <- vapply(s, function(i) entree[i] <= jours & (is.na(sortie_c[i]) | jours < sortie_c[i]), logical(length(jours)))
    termes <- NULL; total <- 0
    for (t in unique(jeu$tete[s])) {
      k <- jeu$tete[s] == t
      par_jour <- drop(vigueur[, k, drop = FALSE] %*% jeu$montant[s][k])
      if (!any(vigueur[, k])) next
      total <- total + sum(par_jour)
      deces <- k & jeu$cause[s] == "deces" & format(sortie_c[s], "%Y") %in% as.character(annee)
      w <- sum(jeu$montant[s][deces])
      if (any(deces)) termes <- rbind(termes, data.frame(tete = t, x = 1L, w = w))
      if (!any(deces) || max(par_jour) > w) termes <- rbind(termes, data.frame(tete = t, x = 0L, w = max(par_jour)))
    }
    list(termes = termes, jours_ponderes = total)
  }

  num <- function(x) sprintf("%.17g", x)
  res <- NULL
  for (g in sort(unique(jeu$segment), method = "radix")) for (annee in 2021:2022) {
    cc <- termes_cellule(g, annee); z <- cc$termes
    for (niveau in c(0.95, 0.99)) {
      a <- asht::wspoissonTest(x = z$x, w = z$w, wmtype = "max", conf.level = niveau)
      res <- rbind(res, data.frame(
        segment = g, age = annee - 1970L, niveau = num(niveau), evenements = sum(z$x), somme_ponderee = num(a$estimate),
        somme_carres = num(sum(z$x * z$w^2)), poids_maximal = num(max(z$w)), jours_ponderes = num(cc$jours_ponderes),
        borne_inf_somme = num(a$conf.int[1L]), borne_sup_somme = num(a$conf.int[2L]),
        termes = paste(z$tete, z$x, num(z$w), sep = ":", collapse = " "), stringsAsFactors = FALSE))
    }
  }

  entete <- c(sprintf("# R : %s", R.version.string),
              sprintf("# asht : %s", as.character(utils::packageVersion("asht"))),
              sprintf("# date : %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
              "# jeu : tests/contre_verification/jeu_fay_feuer.csv ; script : tests/contre_verification/fay_feuer_asht.R",
              "# appel : asht::wspoissonTest(x, w, wmtype = \"max\", conf.level = niveau), termes en derniere colonne (tete:x:w)",
              sprintf("# absence de Java : %d packages hors priorite base (asht compris ; Depends, Imports, LinkingTo, tools::package_dependencies() sur les packages installes) ; ni rJava, ni xlsx, ni xlsxjars ; aucune mention de Java dans SystemRequirements",
                      length(fermeture)),
              strwrap(paste(paste(fermeture, installes[fermeture, "Version"]), collapse = ", "), width = 110,
                      prefix = "#   ", initial = "# versions : "),
              "# sessionInfo() :",
              paste("#  ", utils::capture.output(print(utils::sessionInfo()))))
  con <- file(sortie, open = "wb")
  on.exit(close(con))
  writeLines(entete, con, sep = "\n")
  utils::write.csv(res, con, row.names = FALSE, quote = FALSE, eol = "\n")
  cat(sprintf("%d ligne(s) écrites dans %s\n", nrow(res), sortie))
})
