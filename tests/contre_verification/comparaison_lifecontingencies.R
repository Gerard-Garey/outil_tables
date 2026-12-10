# -----------------------------------------------------------------------------
#  tests/contre_verification/comparaison_lifecontingencies.R : valeurs de
#  contre-vérification des espérances de vie et des facteurs de rente de
#  l'étape comparaison (facteur_rente(), module fermeture, argument duree
#  compris : rentes temporaires), par le package lifecontingencies (issue
#  #524 ; ADR 0023, points 6.1, 6.3 et 12 ; ADR 0002, point 4, troisième
#  annotation du 16/10/2026 et cinquième annotation du 05/12/2026)
#
#  HORS CI ET HORS BATTERIE : exécuté à la main, sur un poste muni de
#  `lifecontingencies` (installé hors du dépôt, dans une bibliothèque propre,
#  passée par la variable d'environnement R_LIBS ou .libPaths() ; aucune
#  dépendance à Java) ; jamais sourcé par une batterie. N'emploie pas
#  tablexp : il lit les fichiers embarqués du dépôt (jeu fixé, voir
#  ci-dessous) et en déduit les q_x par la formule de conversion
#  q_x = (l_x - l_{x+1}) / l_x et, pour la table décalée, par les bandes du
#  fichier des décalages (q'_y = q_{y + d(y)}), écrites ici indépendamment
#  du moteur (recoupement). Le relevé est lu à l'exécution par
#  tests/unitaires/test_comparaison.R (ADR 0002, cinquième annotation).
#
#  Jeu fixé (fichiers de inst/extdata/tables/, lus tels quels) :
#    TH     : TH 00-02 (th_00-02.csv), table du moment, convention R1 (dernier
#             âge à valeur 110, aucun q = 1) ;
#    TGH05  : TGH05 (tgh05.csv), génération 1965, le long de la génération,
#             convention R1 ;
#    THD    : TH 00-02 sous les décalages d'âge de TH 00-02
#             (decalages_th_00-02.csv), à partir de 16 ans, jusqu'au dernier
#             âge y dont l'âge décalé y + d(y) porte un q_x (convention R1) ;
#    TU1930 : table unique 2024 (table_unique_2024.csv), génération 1930
#             (dernier q = 1, calculé à l'âge qui précède le premier l nul
#             imprimé : somme R1 complète, troncature nulle).
#  Grandeurs, par jeu, âge et taux : exn_curtate (e_x, taux 0), axn_advance
#  et axn_arrears (rentes viagères : n = dernier âge à valeur - x + 1, terme
#  du dernier âge à valeur compris, comme facteur_rente()), axn_advance_n et
#  axn_arrears_n (rentes temporaires de n termes, n de DUREES, seulement si
#  la rente n'est pas tronquée par le dernier âge à valeur : n - 1 <= K à
#  échoir, n <= K échu, K = dernier âge à valeur - x). e̊_x et la convention
#  continue ne sont pas comparés (règle infra-annuelle de lifecontingencies
#  non établie comme la force constante du moteur ; voir
#  facteur_rente_lifecontingencies.R).
#
#  Étalonnage obligatoire, avant toute valeur (le script s'arrête sans rien
#  écrire si un point échoue ; tout écart de convention est consigné, jamais
#  ajusté) :
#    E1 : q = 0,1 ; 0,5 aux âges 0 et 1 (R1, dernier âge à valeur 2), i = 10 % :
#         ä_0 = 1 + 0,9 v + 0,45 v^2 ; a_0 = 0,9 v + 0,45 v^2 ; e_0 = 1,35 ;
#    E2 : même table : ä_{0:1} = 1 ; ä_{0:2} = 1 + 0,9 v ; a_{0:1} = 0,9 v
#         (rentes temporaires, n passé explicitement) ;
#  écarts relatifs <= 1e-12.
#
#  Usage (depuis la racine du dépôt) :
#      Rscript tests/contre_verification/comparaison_lifecontingencies.R [fichier]
#  Sans argument : tests/contre_verification/valeurs_comparaison_lifecontingencies.csv.
# -----------------------------------------------------------------------------

local({
  args_r <- commandArgs(FALSE)
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", args_r, value = TRUE)), fixed = TRUE)
  dossier <- if (length(f)) dirname(normalizePath(f[1L])) else file.path("tests", "contre_verification")
  racine <- normalizePath(file.path(dossier, "..", ".."))
  args <- commandArgs(trailingOnly = TRUE)
  sortie <- if (length(args)) args[1L] else file.path(dossier, "valeurs_comparaison_lifecontingencies.csv")
  suppressPackageStartupMessages(library(lifecontingencies))
  tables <- file.path(racine, "inst", "extdata", "tables")
  lire <- function(nom) utils::read.csv(file.path(tables, nom), stringsAsFactors = FALSE, check.names = FALSE,
                                        na.strings = "-", colClasses = "character")
  # q_x d'une suite de l_x (âges consécutifs) : une valeur de moins que de l_x ;
  # les l_x nuls terminaux ne donnent aucun q (un seul q = 1, à l'âge qui
  # précède le premier l nul).
  q_de_l <- function(l) {
    k <- which(l == 0)
    if (length(k)) l <- l[seq_len(k[1L])]
    (l[-length(l)] - l[-1L]) / l[-length(l)]
  }
  th <- lire("th_00-02.csv")
  q_th <- q_de_l(as.numeric(th$lx))
  a0_th <- as.integer(th$age[1L])
  tg <- lire("tgh05.csv")
  l_g <- as.numeric(tg[["1965"]]); a_g <- as.integer(tg$age)
  ok_g <- !is.na(l_g)
  q_tgh <- q_de_l(l_g[ok_g]); a0_tgh <- min(a_g[ok_g])
  tu <- lire("table_unique_2024.csv")
  l_u <- as.numeric(tu[["1930"]]); a_u <- as.integer(tu$age)
  ok_u <- !is.na(l_u)
  q_tu <- q_de_l(l_u[ok_u]); a0_tu <- min(a_u[ok_u])
  # Table décalée : q'_y = q_{y + d(y)}, d de la bande qui contient y, à partir
  # de la première borne, jusqu'au dernier y dont l'âge décalé porte un q.
  d <- utils::read.csv(file.path(tables, "decalages_th_00-02.csv"), stringsAsFactors = FALSE)
  dernier_q_th <- a0_th + length(q_th) - 1L
  y <- seq.int(d$age_min[1L], dernier_q_th - min(d$decalage))
  lu <- y + d$decalage[findInterval(y, d$age_min)]
  garde <- lu <= dernier_q_th
  n_d <- if (all(garde)) length(y) else which(!garde)[1L] - 1L
  q_thd <- q_th[lu[seq_len(n_d)] - a0_th + 1L]; a0_thd <- y[1L]
  jeux <- list(TH = list(q = q_th, a0 = a0_th), TGH05 = list(q = q_tgh, a0 = a0_tgh),
               THD = list(q = q_thd, a0 = a0_thd), TU1930 = list(q = q_tu, a0 = a0_tu))
  table_actuarielle <- function(qx, i, nom) {
    lt <- probs2lifetable(probs = qx, radix = 1e6, type = "qx", name = nom)
    new("actuarialtable", x = lt@x, lx = lt@lx, interest = i, name = nom)
  }
  rel <- function(a, b) abs(a / b - 1)
  # E1, E2.
  v <- 1 / 1.1
  te <- table_actuarielle(c(0.1, 0.5), 0.1, "E")
  obtenu <- c(axn(te, x = 0, n = 3, payment = "advance"), axn(te, x = 0, n = 3, payment = "arrears"),
              exn(te, x = 0, n = 3, type = "curtate"), axn(te, x = 0, n = 1, payment = "advance"),
              axn(te, x = 0, n = 2, payment = "advance"), axn(te, x = 0, n = 1, payment = "arrears"))
  attendu <- c(1 + 0.9 * v + 0.45 * v^2, 0.9 * v + 0.45 * v^2, 1.35, 1, 1 + 0.9 * v, 0.9 * v)
  e <- rel(obtenu, attendu)
  if (any(!(e <= 1e-12)))
    stop(sprintf("étalonnage E1/E2 en échec : obtenu %s, attendu %s ; aucune valeur écrite",
                 paste(sprintf("%.17g", obtenu), collapse = ", "), paste(sprintf("%.17g", attendu), collapse = ", ")),
         call. = FALSE)
  etalonnage <- sprintf("# etalonnage E1, E2 : ecarts relatifs %s (<= 1e-12)", paste(sprintf("%.3g", e), collapse = ", "))
  AGES <- c(60L, 65L, 70L, 85L, 100L)
  TAUX <- c(0, 0.02, 0.05)
  DUREES <- c(1L, 5L, 10L, 20L)
  res <- NULL
  ligne <- function(j, x, g, i, n, val)
    data.frame(jeu = j, age = x, grandeur = g, taux = i, duree = n, valeur = sprintf("%.17g", val), stringsAsFactors = FALSE)
  for (j in names(jeux)) {
    q <- jeux[[j]]$q; a0 <- jeux[[j]]$a0
    L <- a0 + length(q)
    for (x in AGES[AGES >= a0 & AGES < L]) {
      xl <- x - a0; K <- L - x
      for (i in TAUX) {
        tab <- table_actuarielle(q, i, j)
        res <- rbind(res, ligne(j, xl + a0, "axn_advance", i, NA_integer_, axn(tab, x = xl, n = K + 1L, payment = "advance")),
                     ligne(j, x, "axn_arrears", i, NA_integer_, axn(tab, x = xl, n = K + 1L, payment = "arrears")))
        if (i == 0) res <- rbind(res, ligne(j, x, "exn_curtate", 0, NA_integer_, exn(tab, x = xl, n = K + 1L, type = "curtate")))
        for (n in DUREES) {
          if (n - 1L <= K) res <- rbind(res, ligne(j, x, "axn_advance_n", i, n, axn(tab, x = xl, n = n, payment = "advance")))
          if (n <= K) res <- rbind(res, ligne(j, x, "axn_arrears_n", i, n, axn(tab, x = xl, n = n, payment = "arrears")))
        }
      }
    }
  }
  entete <- c(paste("# R :", R.version.string),
              paste("# lifecontingencies :", as.character(utils::packageVersion("lifecontingencies"))),
              paste("# date :", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")), etalonnage,
              paste("# jeux : TH (a0", a0_th, ", L", a0_th + length(q_th), ") ; TGH05 1965 (a0", a0_tgh, ", L",
                    a0_tgh + length(q_tgh), ") ; THD (a0", a0_thd, ", L", a0_thd + length(q_thd), ") ; TU1930 (a0", a0_tu,
                    ", L", a0_tu + length(q_tu), ")"),
              paste("#", utils::capture.output(utils::sessionInfo())))
  con <- file(sortie, open = "w", encoding = "UTF-8")
  on.exit(close(con))
  writeLines(entete, con)
  utils::write.csv(res, con, row.names = FALSE, quote = TRUE)
  cat(sprintf("%d valeur(s) écrite(s) dans %s\n", nrow(res), sortie))
})
