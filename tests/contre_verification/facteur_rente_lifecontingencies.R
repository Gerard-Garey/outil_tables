# -----------------------------------------------------------------------------
#  tests/contre_verification/facteur_rente_lifecontingencies.R : valeurs de
#  contre-vérification de facteur_rente() (module fermeture ; facteur de rente
#  annuel à échoir et échu, espérance de vie abrégée), par le package
#  lifecontingencies (issue #432 ; spécification d'actuary-approfondi,
#  commentaire 7344943365, § 4 ; ADR 0002, point 4 et troisième annotation du
#  16/10/2026 ; ADR 0020, troisième annotation du 02/12/2026, (i))
#
#  HORS CI ET HORS BATTERIE : exécuté à la main, sur ordre du mainteneur, sur
#  un poste muni de `lifecontingencies` (installé hors du dépôt, dans une
#  bibliothèque propre ; aucune dépendance à Java) ; jamais sourcé par une
#  batterie. N'emploie pas tablexp : il ne lit que le jeu fixé
#  tests/contre_verification/jeu_facteur_rente.csv (J1 à J4, voir son
#  en-tête). NON EXÉCUTÉ à sa création (02/12/2026) : le package n'est pas
#  installé sur le poste de l'étape (4) de B46 ; l'API ci-dessous
#  (probs2lifetable(), new("actuarialtable", ...), axn(), exn(), getOmega())
#  est employée d'après sa documentation, NON VÉRIFIÉE ici : l'étalonnage
#  qui suit la vérifie avant toute valeur.
#
#  Étalonnage obligatoire, avant toute valeur (spécification, § 4) ; le
#  script s'arrête, sans rien écrire, si l'un des points échoue, en
#  imprimant les valeurs obtenues (tout écart de convention est consigné
#  comme écart documenté, jamais ajusté en silence) :
#    E1 : table FR3 (q = 0,1 ; 0,5 ; 1 aux âges 0 à 2, i = 10 %) :
#         ä_0 = 265/121, a_0 = 144/121, e_0 = 1,35, à 1e-12 en relatif ;
#    E2 : getOmega() de la table FR3 (2 attendu : dernier âge, q = 1) ;
#    E3 : terme du dernier âge à valeur en convention R1 (q = 0,1 ; 0,5 aux
#         âges 0 et 1, sans q = 1) : ä_0 = 1 + 0,9 v + 0,45 v^2 (terme de
#         l'âge 2 compris) à 1e-12 ; s'il échoue, les jeux R1 (J2, J4) ne
#         sont pas comparés et l'écart est imprimé (écart documenté).
#  Le nombre de termes `n` est toujours passé explicitement (le défaut
#  d'axn() et d'exn() n'est pas vérifié ici) : n = dernier âge à valeur - x
#  + 1, de sorte que le terme de l'âge omega (table fermée) ou du dernier âge
#  à valeur (R1) soit compris ; les termes au-delà sont nuls.
#  e̊ (exn(type = "complete")) n'est pas comparé : sa règle infra-annuelle
#  n'est pas établie comme la force constante du moteur ; e̊ est
#  contre-vérifié par les formes closes FR1 et FR5 de
#  tests/unitaires/test_facteur_rente.R.
#
#  Écrit, par jeu, âge et taux : jeu, age, grandeur (exn_curtate,
#  axn_advance, axn_arrears), taux (0 pour exn_curtate), valeur en %.17g,
#  aux âges 0, 20, 50, 65, 85, 100 et 105 inférieurs au dernier âge à valeur
#  du jeu, aux taux 0, 1 %, 2,5 % et 5 %. Le fichier de valeurs porte en
#  en-tête (lignes « # ») R.version.string, packageVersion("lifecontingencies"),
#  la date, sessionInfo() et le résultat de l'étalonnage. Il est versionné par
#  commit `tests:` de la session principale, sur ordre du mainteneur ; toute
#  régénération est accompagnée d'un tableau avant / après. Comparaison au
#  moteur (à écrire quand le fichier existera) : facteur_rente(qx du jeu, 0,
#  age, taux, "a_echoir" | "echu") et facteur_rente(qx, 0, age, 0, "echu")
#  contre axn_advance, axn_arrears et exn_curtate, écart relatif <= 1e-12 ou
#  dix fois l'écart maximal mesuré, consigné.
#
#  Usage (depuis la racine du dépôt) :
#      Rscript tests/contre_verification/facteur_rente_lifecontingencies.R [fichier]
#  Sans argument : tests/contre_verification/valeurs_facteur_rente_lifecontingencies.csv.
# -----------------------------------------------------------------------------

local({
  args_r <- commandArgs(FALSE)
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", args_r, value = TRUE)), fixed = TRUE)
  dossier <- if (length(f)) dirname(normalizePath(f[1L])) else file.path("tests", "contre_verification")
  args <- commandArgs(trailingOnly = TRUE)
  sortie <- if (length(args)) args[1L] else file.path(dossier, "valeurs_facteur_rente_lifecontingencies.csv")
  jeu <- utils::read.csv(file.path(dossier, "jeu_facteur_rente.csv"), comment.char = "#", stringsAsFactors = FALSE,
                         colClasses = c("character", "integer", "character", "character"))
  jeu$qx <- as.numeric(jeu$qx)
  suppressPackageStartupMessages(library(lifecontingencies))
  # Table actuarielle d'un vecteur de q aux âges 0 .. n - 1, au taux i.
  table_actuarielle <- function(qx, i, nom) {
    lt <- probs2lifetable(probs = qx, radix = 1e6, type = "qx", name = nom)
    new("actuarialtable", x = lt@x, lx = lt@lx, interest = i, name = nom)
  }
  # Grandeurs à l'âge x : n = dernier âge à valeur (dernier âge du jeu si
  # fermé, dernier âge plus un sous R1) - x + 1.
  grandeurs <- function(qx, convention, x, i, nom) {
    dernier <- length(qx) - 1L + if (identical(convention, "R1")) 1L else 0L
    n <- dernier - x + 1L
    tab <- table_actuarielle(qx, i, nom)
    c(axn_advance = axn(tab, x = x, n = n, payment = "advance"),
      axn_arrears = axn(tab, x = x, n = n, payment = "arrears"),
      exn_curtate = exn(tab, x = x, n = n, type = "curtate"))
  }
  rel <- function(a, b) abs(a / b - 1)
  # E1, E2 : table FR3.
  fr3 <- c(0.1, 0.5, 1)
  g3 <- grandeurs(fr3, "fermee", 0L, 0.1, "FR3")
  omega3 <- getOmega(probs2lifetable(probs = fr3, radix = 1e6, type = "qx", name = "FR3"))
  e1 <- c(rel(g3[["axn_advance"]], 265 / 121), rel(g3[["axn_arrears"]], 144 / 121), rel(g3[["exn_curtate"]], 1.35))
  if (any(!(e1 <= 1e-12)) || !identical(as.numeric(omega3), 2))
    stop(sprintf(paste("étalonnage E1/E2 en échec : ä_0 = %.17g (265/121 attendu), a_0 = %.17g (144/121), e_0 = %.17g (1,35),",
                       "getOmega() = %s (2 attendu) ; aucune valeur écrite"),
                 g3[["axn_advance"]], g3[["axn_arrears"]], g3[["exn_curtate"]], format(omega3)), call. = FALSE)
  # E3 : terme du dernier âge à valeur sous R1.
  r1 <- c(0.1, 0.5)
  g1 <- grandeurs(r1, "R1", 0L, 0.1, "R1")
  attendu_r1 <- 1 + 0.9 / 1.1 + 0.45 / 1.21
  r1_ok <- rel(g1[["axn_advance"]], attendu_r1) <= 1e-12
  etalonnage <- c(sprintf("# etalonnage E1 : ecarts relatifs %s (<= 1e-12)", paste(sprintf("%.3g", e1), collapse = ", ")),
                  sprintf("# etalonnage E2 : getOmega() = %s", format(omega3)),
                  sprintf("# etalonnage E3 (R1) : axn_advance(0) = %.17g, attendu %.17g : %s", g1[["axn_advance"]], attendu_r1,
                          if (r1_ok) "conforme" else "ECART DOCUMENTE, jeux R1 non compares"))
  ages <- c(0L, 20L, 50L, 65L, 85L, 100L, 105L)
  taux <- c(0, 0.01, 0.025, 0.05)
  res <- NULL
  for (j in unique(jeu$jeu)) {
    t <- jeu[jeu$jeu == j, , drop = FALSE]
    t <- t[order(t$age), , drop = FALSE]
    conv <- unique(t$convention)
    if (identical(conv, "R1") && !r1_ok) next
    dernier <- max(t$age) + if (identical(conv, "R1")) 1L else 0L
    for (x in ages[ages < dernier]) for (i in taux) {
      g <- grandeurs(t$qx, conv, x, i, j)
      lignes <- data.frame(jeu = j, age = x, grandeur = c("axn_advance", "axn_arrears"), taux = i,
                           valeur = sprintf("%.17g", unname(g[c("axn_advance", "axn_arrears")])), stringsAsFactors = FALSE)
      if (i == 0) lignes <- rbind(lignes, data.frame(jeu = j, age = x, grandeur = "exn_curtate", taux = 0,
                                                    valeur = sprintf("%.17g", unname(g[["exn_curtate"]])),
                                                    stringsAsFactors = FALSE))
      res <- rbind(res, lignes)
    }
  }
  entete <- c(paste("# R :", R.version.string),
              paste("# lifecontingencies :", as.character(utils::packageVersion("lifecontingencies"))),
              paste("# date :", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")), etalonnage,
              paste("#", utils::capture.output(utils::sessionInfo())))
  con <- file(sortie, open = "w", encoding = "UTF-8")
  on.exit(close(con))
  writeLines(entete, con)
  utils::write.csv(res, con, row.names = FALSE, quote = TRUE)
  cat(sprintf("%d valeur(s) écrite(s) dans %s\n", nrow(res), sortie))
})
