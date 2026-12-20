# -----------------------------------------------------------------------------
#  tests/mesures/confirmation_point_rendu.R : constat de mesure hors CI de la
#  confirmation de la convergence au point rendu (issue #600 ; spécification
#  (0'') de B67, partie (beta), commentaire 7868814274 de la PR #606 ;
#  décisions du mainteneur M1109, M1111 à M1114 ; critères 1, 3 et 4).
#
#  Hors des batteries : aucun seuil, verifier() ne contrôle que l'exécution.
#  Statut : constat de mesure (corpus déterministes, sur l'hôte), non
#  garantie générale. lambda^2 = U' H^-1 U au point rendu est une
#  prédiction locale du second ordre du gain de déviance restant (H = J,
#  information observée, sous le lien de Brass ; H = I sous le lien
#  canonique de glm_reference, où J = I ; H = W + P au lissage wh_poisson),
#  recalculée ici hors du socle, rapportée à seuil_decrement() de la
#  déviance rendue (R/outils.R).
#
#  Mesures :
#  1. corpus C1 (générateur de tests/mesures/
#     constat_refus_evitables_positionnement.R, 3 000 jeux, graine 42),
#     socle ajuster_poisson_lien() sous brass et sous glm_reference, départ
#     (0, 1) : convergences (par algorithme), refus, échecs de l'algorithme
#     de Fisher (motif_fisher renseigné : suivis d'un second passage sous
#     brass, refus sous glm_reference), et, sur les convergences, nombre de
#     lambda^2 / seuil au-dessus de 1 (non défini compris) et maximum (#600,
#     critère 1 ; glm_reference : critère 4, Pβ3) ;
#  2. lissage wh_poisson, lisser_poisson() (R/lissage.R), sans
#     confirmation (Pβ4 (a), M1114 : mesure seule) : lambda^2 du pas
#     complet de Newton depuis le point rendu, d'(W + P)d (decrement_newton()
#     de lisser_poisson(), recalculé par iteration_pirls()), rapporté à
#     seuil_decrement(EPSILON_DEVIANCE_LISSAGE, deviance_penalisee, somme D),
#     maximum par plan : (a) plans R16 et R17 de plans_reference() (copie
#     enveloppante posée à la place de lisser_poisson() dans l'espace de noms
#     le temps d'une construction) ; (b) R16 sous PERMUTATIONS permutations
#     des lignes de l'entrée (GRAINE_PERMUTATIONS) ; (c) PROBLEMES problèmes
#     aléatoires (GRAINE_PROBLEMES ; générateur du script corpus_lis.R de la
#     spécification : n parmi 10, 20, 40, 71, z de 2 à 4, E^c = 10^U(0, 6),
#     theta vrai -9 + 0,09 x 70 / n + bruit normal d'écart type U(0 ; 1,5),
#     lambda = 10^U(-4, 7)) ;
#  3. plans R28 et R29 de plans_reference() : lambda^2 / seuil à chaque
#     convergence du socle (copie enveloppante de ajuster_poisson_lien()),
#     maximum (#600, critère 3 : mesure de la spécification, 3,08e-17 pour
#     un seuil de 5,98e-9 à 7,1e-9).
#  Mesures de (2) de B67 (19/12/2026, conteneur de la session, R 4.3.3,
#  LAPACK 3.12.0, hors plateforme de référence ; 46 s avec l'installation) :
#  1. brass : 2 999 convergences (fisher 2 956, newton_observee 43), 1
#     refus, 44 échecs de l'algorithme de Fisher, lambda^2_J / seuil au plus
#     0,904, aucun au-dessus de 1 (avant #600, sur 3742a3e : 4, jeux 467,
#     649, 2084 et 2273) ; glm_reference : 2 999 convergences, 1 refus,
#     lambda^2_I / seuil au plus 0,238, aucun au-dessus de 1, aucun jeu
#     changé par #600 ;
#  2. au plus 1,63e-7 (R16, 91 lissages ; 20 permutations, 1 871 lissages),
#     1,25e-14 (R17, 2 lissages), 4,09e-6 (2 993 problèmes produits sur
#     3 000, 7 non_convergent) : aucun au-dessus de 1 (mêmes valeurs que la
#     spécification, sous d'autres permutations de R16 pour 2b) ;
#  3. R28 : lambda^2 au plus 3,08e-17, seuil de 6,91e-9 à 7,10e-9 ; R29 :
#     6,36e-24, seuil de 5,98e-9 à 6,40e-9.
#
#  Graines : 42 (corpus C1, graine de garde, règle A5 de
#  tests/controles/graines.R) ; GRAINE_PERMUTATIONS 600016 et
#  GRAINE_PROBLEMES 600004, une seule fois chacune, hors de toute plage de
#  tests/controles/graines_admises.csv ; tirages sous sous_graine()
#  (Mersenne-Twister, Inversion, Rejection).
#
#  Usage (depuis la racine du dépôt, locale UTF-8 recommandée) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/confirmation_point_rendu.R
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
installer_tablexp(RACINE)
local(for (e in parse(file.path(RACINE, "tests", "reference", "outils_reference.R"), encoding = "UTF-8",
                      keep.source = FALSE)) eval(e, globalenv()))

GRAINE_PERMUTATIONS <- 600016L
GRAINE_PROBLEMES <- 600004L
PERMUTATIONS <- 20L
PROBLEMES <- 3000L

plateforme <- identifiant_plateforme(RACINE)
cat(R.version.string, "\n")
cat("La_version() :", La_version(), "\n")
cat("extSoftVersion()[\"BLAS\"] :", unname(extSoftVersion()["BLAS"]), "\n")
cat("Écarts à la plateforme de référence :", if (length(plateforme$defauts)) paste(plateforme$defauts, collapse = " ; ") else "aucun", "\n\n")

NS <- asNamespace("tablexp")
LIENS <- tablexp:::LIENS_POSITIONNEMENT
seuil_pos <- function(dev, D) tablexp:::seuil_decrement(tablexp:::EPSILON_DEVIANCE_POSITIONNEMENT, dev, sum(D))

# lambda^2 / seuil au point rendu d'une convergence du socle (NA si H n'est
# pas définie positive).
rapport_socle <- function(f, X, E, D, lien) {
  d1 <- lien$derivee(f$eta)
  mu <- f$mu
  w <- E * d1^2 / mu
  nul <- (w == 0 | is.nan(w)) & D == 0
  u <- (D - E * mu) * d1 / mu
  u[nul] <- 0
  U <- drop(crossprod(X, u))
  jo <- if (isTRUE(lien$canonique)) ifelse(nul, 0, w) else D * (d1 / mu)^2 - (D / mu - E) * lien$derivee_seconde(f$eta)
  jo[nul] <- 0
  l2 <- tryCatch({ R <- chol(crossprod(X, jo * X)); sum(forwardsolve(t(R), U)^2) }, error = function(e) NA_real_)
  l2 / seuil_pos(f$deviance, D)
}
# Copie enveloppante de la fonction `nom` de l'espace de noms le temps de
# expr : apres(f, args) reçoit la valeur et les arguments de chaque appel.
sous_enveloppe <- function(nom, apres, expr) {
  original <- get(nom, NS)
  env <- environment()
  enveloppe <- function(...) {
    v <- original(...)
    apres(v, list(...))
    v
  }
  unlockBinding(nom, NS)
  assign(nom, enveloppe, NS)
  on.exit({ assign(nom, original, NS); lockBinding(nom, NS) })
  expr
}
PLANS <- plans_reference()
ENTREES <- entrees_des_plans(PLANS)
construire_plan <- function(id, entree = ENTREES[[PLANS[[id]]$entree]])
  construire_table(entree$donnees, entree$roles, PLANS[[id]]$plan, tables_reference = tables_du_plan(PLANS[[id]]))
resume <- function(r) sprintf("%d valeur(s), au-dessus de 1 ou non définies : %d, maximum %.3g", length(r),
                              sum(!is.finite(r) | r > 1), if (length(r)) max(r, na.rm = TRUE) else NA_real_)

# --- 1. corpus C1 sous brass et sous glm_reference ------------------------------------

verifier("1. corpus C1 (3 000 jeux), brass et glm_reference : lambda^2 / seuil au point rendu de chaque convergence", {
  src <- readLines(file.path(RACINE, "tests", "mesures", "constat_refus_evitables_positionnement.R"), encoding = "UTF-8")
  eval(parse(text = src[grep("^corpus_c1 <- function", src):(grep("^  jeux$", src)[1L] + 1L)]), environment())
  jeux <- corpus_c1()
  for (nom in c("brass", "glm_reference")) {
    lien <- LIENS[[nom]]
    r <- lapply(jeux, function(j) {
      X <- cbind(1, j$lq)
      f <- tablexp:::ajuster_poisson_lien(X, j$E, j$D, lien, c(0, 1))
      list(conv = isTRUE(f$convergence), algo = if (isTRUE(f$convergence)) f$algorithme else NA_character_,
           second = !is.null(f$motif_fisher), rapport = if (isTRUE(f$convergence)) rapport_socle(f, X, j$E, j$D, lien) else NA_real_)
    })
    conv <- vapply(r, `[[`, NA, "conv")
    algo <- vapply(r, `[[`, "", "algo")
    rap <- vapply(r, `[[`, 0, "rapport")[conv]
    cat(sprintf("  %s : %d convergences (fisher %d, newton_observee %d), %d refus, %d échec(s) de l'algorithme de Fisher ; lambda^2 / seuil : %s\n",
                nom, sum(conv), sum(algo == "fisher", na.rm = TRUE), sum(algo == "newton_observee", na.rm = TRUE), sum(!conv),
                sum(vapply(r, `[[`, NA, "second")), resume(rap)))
  }
  TRUE
})

# --- 2. lissage wh_poisson (mesure seule, Pβ4) ----------------------------------------

RAPPORTS_LISSAGE <- new.env()
releve_lissage <- function(v, a) {
  if (!identical(v$statut, "produite")) return(invisible())
  names(a)[seq_len(min(6L, length(a)))] <- c("D", "Ec", "lambda", "z", "x", "log_det_p")[seq_len(min(6L, length(a)))]
  n <- length(a$D)
  pond <- a$Ec > 0
  A <- sqrt(a$lambda) * diff(diag(n), differences = a$z)
  it <- tablexp:::iteration_pirls(v$theta, a$D, a$Ec, pond, A)
  l2 <- if (isTRUE(it$fini) && identical(it$rang, n)) {
    pas <- it$theta - v$theta
    sum((it$racine_m * pas)^2) + a$lambda * tablexp:::somme_differences_carrees(pas, a$z)
  } else NA_real_
  RAPPORTS_LISSAGE$r <- c(RAPPORTS_LISSAGE$r,
                          l2 / tablexp:::seuil_decrement(tablexp:::EPSILON_DEVIANCE_LISSAGE, v$deviance_penalisee, sum(a$D)))
  invisible()
}
lissage_de <- function(expr) {
  RAPPORTS_LISSAGE$r <- numeric(0)
  sous_enveloppe("lisser_poisson", releve_lissage, expr)
  RAPPORTS_LISSAGE$r
}
verifier("2a. lissage wh_poisson, plans R16 et R17 : lambda^2 / seuil au point rendu de chaque lissage produit", {
  for (id in c("R16", "R17")) cat(sprintf("  %s : %s\n", id, resume(lissage_de(construire_plan(id)))))
  TRUE
})
verifier("2b. lissage wh_poisson, plan R16 sous 20 permutations des lignes (graine 600016) : lambda^2 / seuil au point rendu", {
  entree <- ENTREES[[PLANS$R16$entree]]
  ordres <- tablexp:::sous_graine(GRAINE_PERMUTATIONS, lapply(seq_len(PERMUTATIONS), function(i) sample.int(nrow(entree$donnees))))
  r <- numeric(0)
  for (o in ordres) {
    e <- entree
    e$donnees <- e$donnees[o, , drop = FALSE]
    rownames(e$donnees) <- NULL
    r <- c(r, lissage_de(construire_plan("R16", e)))
  }
  cat(sprintf("  R16 sous %d permutations : %s\n", PERMUTATIONS, resume(r)))
  TRUE
})
verifier("2c. lissage wh_poisson, 3 000 problèmes aléatoires (graine 600004) : lambda^2 / seuil au point rendu", {
  cas <- tablexp:::sous_graine(GRAINE_PROBLEMES, lapply(seq_len(PROBLEMES), function(i) {
    n <- sample(c(10, 20, 40, 71), 1)
    z <- sample(2:4, 1)
    x <- 1:n
    Ec <- 10^runif(n, 0, 6)
    th <- -9 + 0.09 * x * 70 / n + rnorm(n, 0, runif(1, 0, 1.5))
    list(n = n, z = z, x = x, Ec = Ec, D = rpois(n, Ec * exp(th)), lam = 10^runif(1, -4, 7))
  }))
  statuts <- character(0)
  r <- lissage_de(for (c_ in cas) statuts <- c(statuts, get("lisser_poisson", NS)(
    c_$D, c_$Ec, c_$lam, c_$z, c_$x, tablexp:::log_det_penalite(c_$n, c_$z))$statut))
  cat(sprintf("  statuts : %s ; %s\n", paste(names(table(statuts)), table(statuts), collapse = ", "), resume(r)))
  TRUE
})

# --- 3. R28 et R29 : lambda^2 / seuil au point rendu du socle --------------------------

verifier("3. plans R28 et R29 : lambda^2 / seuil à chaque convergence du socle", {
  for (id in c("R28", "R29")) {
    r <- numeric(0)
    l2 <- numeric(0)
    seuils <- numeric(0)
    sous_enveloppe("ajuster_poisson_lien", function(v, a) if (isTRUE(v$convergence)) {
      q <- rapport_socle(v, a[[1L]], a[[2L]], a[[3L]], a[[4L]])
      s <- seuil_pos(v$deviance, a[[3L]])
      r <<- c(r, q); seuils <<- c(seuils, s); l2 <<- c(l2, q * s)
    }, construire_plan(id))
    cat(sprintf("  %s : %s ; lambda^2 maximal %.3g, seuil de %.3g à %.3g\n", id, resume(r), max(l2), min(seuils), max(seuils)))
  }
  TRUE
})

bilan()
