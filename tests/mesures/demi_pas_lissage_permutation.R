# -----------------------------------------------------------------------------
#  tests/mesures/demi_pas_lissage_permutation.R : constat de mesure hors CI
#  des divisions du pas (demi-pas) de lisser_poisson() (wh_poisson,
#  R/lissage.R) sous permutation des lignes de l'entrée, sous la règle
#  d'acceptation stricte d'avant #591 et sous la règle alignée sur le socle
#  du positionnement (issue #591, étape (4-0) de B66 ; spécification
#  d'actuary-approfondi, scripts a4.R et a5.R, mesures sur 28c29a7 ;
#  décisions du mainteneur M1088 et M1094 ; critères amendés au commentaire
#  7842255226 de #591).
#
#  Hors des batteries : aucun seuil sur les écarts ; verifier() contrôle
#  l'exécution, l'instrumentation et le témoin de la règle alignée.
#  Statut : constat de mesure (sur l'entrée de référence et les
#  permutations tirées ici, sur l'hôte), non garantie générale. La
#  permutation tient lieu de changement de plateforme (sommes d'exposition
#  dans un autre ordre) ; ce n'est ni une erreur d'estimation ni une erreur
#  Monte-Carlo : un même jeu, les mêmes données, des lignes dans un autre
#  ordre.
#
#  Instrumentation : copie de lisser_poisson() lue dans l'espace de noms
#  installé (le code de l'arbre), corps modifié par substitution d'appels
#  identifiés à l'expression près (chaque substitution doit porter sur le
#  nombre d'occurrences attendu, sinon arrêt) :
#    - les deux règles : un compteur après « j <- j + 1L » (une division du
#      pas) et un compteur d'appels en tête ; rien d'autre ;
#    - la règle du code installé (règle native : celle dont la condition des
#      demi-pas figure une fois dans le corps ; stricte jusqu'à f54686a,
#      alignée depuis #591) : compteurs seuls, le code du package tel quel ;
#    - l'autre règle : condition des demi-pas de la règle native remplacée
#      par celle de l'autre, « dev_n > dev » (stricte) ou
#      « hausse_relative(dev_n, dev) >= EPSILON_DEVIANCE_LISSAGE »
#      (alignée), et les deux seuils du décrément de Newton par ceux de
#      l'autre, « EPSILON_DEVIANCE_LISSAGE * abs(dev) + plancher » (code
#      d'avant #591, plancher = .Machine$double.eps * sum(D)) ou
#      « EPSILON_DEVIANCE_LISSAGE * abs(dev) + .Machine$double.eps * sum(D) »
#      (même valeur, mêmes opérations) d'un côté,
#      « seuil_decrement(EPSILON_DEVIANCE_LISSAGE, dev, sum(D)) » de l'autre.
#  Le script se lance donc avant (f54686a) comme après #591, et après #603
#  (arrêt soumis au décrément de Newton du pas complet quel que soit le
#  nombre de divisions du pas, decrement_sous_seuil(), R/outils.R : les deux
#  seuils substitués restent les arguments de seuil de ses deux appels ;
#  depuis #603, l'autre règle garde ce contrôle de l'arrêt, elle ne
#  reconstitue donc plus à l'identique le code de f54686a). La copie est
#  posée à la place de lisser_poisson() dans l'espace de noms le temps
#  d'une construction, puis l'original est remis. Témoin de
#  l'instrumentation : sous la règle native, l'objet nominal de R16, mis au
#  format des références (aplatir_construction(), qui écarte l'horodatage
#  de x$execution), est identical() à celui que construit le package non
#  instrumenté.
#
#  Mesures :
#  1. décompte des appels de lisser_poisson() par plan de référence (R1 à
#     R29, règle alignée ; a5.R) ;
#  2. plan de R16 de plans_reference(), entrée jeu_reference() : objet
#     nominal et PERMUTATIONS permutations des lignes, sous chaque règle :
#     demi-pas au nominal et par permutation, nombre de permutations dont
#     les grandeurs suivies sont identiques au bit au nominal, écart relatif
#     maximal |a - b| / max(|a|, |b|) sous permutation de lambda^
#     (parametre_lissage), regularite, qx de la table finale et levier
#     (a4.R) ; appels de lisser_poisson() par construction.
#  3. sous la règle alignée, si le code installé porte seuil_decrement()
#     (depuis #591) : à chaque itération dont la première condition d'arrêt
#     (dev_n >= (1 - EPSILON_DEVIANCE_LISSAGE) dev) est remplie, rapport
#     décrément de Newton du pas complet depuis l'itéré / seuil_decrement()
#     (compteur inséré après « k <- k + 1L », sans effet sur le calcul) ;
#     nombre de ces itérations, nombre de rapports non finis ou au-dessus
#     de 1 (arrêts qui basculent sous #603 : arrêt avant, poursuite après)
#     et rapport maximal, au nominal et sur les permutations (#603,
#     critère 4).
#  Témoin (critère de #591) : aucun demi-pas sous la règle alignée, au
#  nominal et sous chacune des permutations. Témoin (critère 4 de #603) :
#  aucun arrêt qui bascule sous la règle alignée, au nominal et sous
#  chacune des permutations.
#
#  Graine (GRAINE_PERMUTATIONS) : 22591001, une seule, hors de toute plage
#  de tests/controles/graines_admises.csv ; les permutations sont tirées à
#  la suite, sample.int(n) répété, sous set.seed(GRAINE_PERMUTATIONS,
#  "Mersenne-Twister", "Inversion", "Rejection"). Le prototype a4.R tirait
#  sous la graine 20261218, qui tombe dans la plage 20261200 à 20271199 de
#  tests/mesures/constat_positionnement.R (tests/controles/graines.R : écart)
#  et n'est donc pas reprise ici.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 recommandée) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/demi_pas_lissage_permutation.R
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

GRAINE_PERMUTATIONS <- 22591001L
PERMUTATIONS <- 20L
REGLES <- c("stricte", "alignee")
CHEMINS <- c(lambda = "etapes/lissage/resultat/segments/parametre_lissage",
             regularite = "etapes/lissage/resultat/segments/regularite",
             qx = "table/valeurs/qx",
             levier = "etapes/lissage/resultat/table_lissee/levier")

# --- plateforme et graine consignées ------------------------------------------------

plateforme <- identifiant_plateforme(RACINE)
cat(R.version.string, "\n")
cat("La_version() :", La_version(), "\n")
cat("La_library() :", La_library(), "\n")
cat("extSoftVersion()[\"BLAS\"] :", unname(extSoftVersion()["BLAS"]), "\n")
cat("Plateforme (lignes contrôlées) :\n"); cat(paste0("  ", plateforme$controle), sep = "\n")
cat("Écarts à la plateforme de référence :", if (length(plateforme$defauts)) paste(plateforme$defauts, collapse = " ; ") else "aucun", "\n")
cat("Graine des permutations :", GRAINE_PERMUTATIONS, "; permutations :", PERMUTATIONS, "\n")
cat("Générateur : set.seed(graine, \"Mersenne-Twister\", \"Inversion\", \"Rejection\"), sample.int() répété\n\n")

# --- instrumentation -----------------------------------------------------------------

NS <- asNamespace("tablexp")
ORIGINAL <- get("lisser_poisson", NS)
COMPTE <- new.env()
remettre_a_zero <- function() { COMPTE$appels <- 0L; COMPTE$demi_pas <- 0L; COMPTE$rapports <- numeric(0); invisible() }

# Remplace dans `e` chaque sous-expression identique à `de` par `vers` ; rend
# list(expr, n) (n : nombre de remplacements).
remplacer <- function(e, de, vers) {
  n <- 0L
  aller <- function(x) {
    if (identical(x, de)) { n <<- n + 1L; return(vers) }
    if (is.call(x)) for (i in seq_along(x)) if (!is.null(x[[i]])) x[[i]] <- aller(x[[i]])
    x
  }
  list(expr = aller(e), n = n)
}
substituer <- function(b, de, vers, attendu) {
  r <- remplacer(b, de, vers)
  if (r$n != attendu)
    stop(sprintf("instrumentation : %d occurrence(s) de « %s » dans lisser_poisson(), %d attendue(s)",
                 r$n, paste(deparse(de), collapse = " "), attendu), call. = FALSE)
  r$expr
}
CONDITIONS <- list(stricte = quote(dev_n > dev),
                   alignee = quote(hausse_relative(dev_n, dev) >= EPSILON_DEVIANCE_LISSAGE))
SEUILS <- list(stricte = list(quote(EPSILON_DEVIANCE_LISSAGE * abs(dev) + plancher),
                              quote(EPSILON_DEVIANCE_LISSAGE * abs(dev) + .Machine$double.eps * sum(D))),
               alignee = list(quote(seuil_decrement(EPSILON_DEVIANCE_LISSAGE, dev, sum(D)))))
NATIVE <- names(CONDITIONS)[vapply(CONDITIONS, function(cnd) remplacer(body(ORIGINAL), cnd, cnd)$n == 1L, NA)]
if (length(NATIVE) != 1L)
  stop("instrumentation : condition des demi-pas de lisser_poisson() ni stricte ni alignée (une occurrence exigée)", call. = FALSE)
cat("Règle native du code installé :", NATIVE, "\n\n")
# Mesure 3 (#603) : possible depuis #591 (seuil_decrement() dans le corps).
RAPPORTS <- "seuil_decrement" %in% all.names(body(ORIGINAL))
RELEVE_RAPPORT <- quote({
  k <- k + 1L
  if (dev_n >= (1 - EPSILON_DEVIANCE_LISSAGE) * dev)
    COMPTE$rapports <- c(COMPTE$rapports,
                         decrement_newton(it, theta) / seuil_decrement(EPSILON_DEVIANCE_LISSAGE, dev, sum(D)))
})
instrumenter <- function(regle) {
  b <- body(ORIGINAL)
  b <- substituer(b, quote(j <- j + 1L), quote({ j <- j + 1L; COMPTE$demi_pas <- COMPTE$demi_pas + 1L }), 1L)
  if (!identical(regle, NATIVE)) {
    b <- substituer(b, CONDITIONS[[NATIVE]], CONDITIONS[[regle]], 1L)
    vers <- SEUILS[[regle]][[length(SEUILS[[regle]])]]
    n <- 0L
    for (de in SEUILS[[NATIVE]]) { r <- remplacer(b, de, vers); b <- r$expr; n <- n + r$n }
    if (n != 2L) stop(sprintf("instrumentation : %d seuil(s) du décrément de Newton substitué(s), 2 attendus", n), call. = FALSE)
  }
  if (RAPPORTS && identical(regle, "alignee")) b <- substituer(b, quote(k <- k + 1L), RELEVE_RAPPORT, 1L)
  b <- as.call(c(as.name("{"), quote(COMPTE$appels <- COMPTE$appels + 1L), as.list(b)[-1L]))
  f <- ORIGINAL
  body(f) <- b
  env <- new.env(parent = NS)
  env$COMPTE <- COMPTE
  environment(f) <- env
  f
}
# Évalue `expr` avec la copie instrumentée de `regle` à la place de
# lisser_poisson() ; rend list(valeur, appels, demi_pas).
sous_regle <- function(regle, expr) {
  remettre_a_zero()
  unlockBinding("lisser_poisson", NS)
  assign("lisser_poisson", instrumenter(regle), NS)
  on.exit({ assign("lisser_poisson", ORIGINAL, NS); lockBinding("lisser_poisson", NS) })
  v <- expr
  list(valeur = v, appels = COMPTE$appels, demi_pas = COMPTE$demi_pas, rapports = COMPTE$rapports)
}

# --- 1. appels de lisser_poisson() par plan ------------------------------------------

PLANS <- plans_reference()
ENTREES <- entrees_des_plans(PLANS)
construire_plan <- function(id, entree = ENTREES[[PLANS[[id]]$entree]])
  construire_table(entree$donnees, entree$roles, PLANS[[id]]$plan, tables_reference = tables_du_plan(PLANS[[id]]))

appels <- vapply(names(PLANS), function(id) {
  r <- sous_regle("alignee", tryCatch(construire_plan(id), refus_tablexp = function(e) e))
  r$appels
}, 0L)
cat("1. Appels de lisser_poisson() par plan (règle alignée) :\n  ",
    paste(sprintf("%s:%d", names(appels), appels), collapse = " "), "\n")
cat("   Plans qui l'appellent :", paste(names(appels)[appels > 0L], collapse = ", "), "\n\n")
verifier("1. plans de référence : décompte des appels de lisser_poisson() relevé pour chacun", length(appels) == length(PLANS))

# --- 2. R16 sous permutation ------------------------------------------------------------

ENTREE <- jeu_reference()
set.seed(GRAINE_PERMUTATIONS, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
ORDRES <- lapply(seq_len(PERMUTATIONS), function(i) sample.int(nrow(ENTREE$donnees)))
permutee <- function(ordre) {
  e <- ENTREE
  e$donnees <- e$donnees[ordre, , drop = FALSE]
  rownames(e$donnees) <- NULL
  e
}
grandeurs <- function(objet) aplatir_construction(objet)$valeurs[CHEMINS]
ecart_relatif <- function(a, b) { e <- abs(a - b) / pmax(abs(a), abs(b)); e[a == b] <- 0; max(e) }

nominal_package <- aplatir_construction(construire_plan("R16", ENTREE))
resultats <- list()
for (regle in REGLES) {
  nominal <- sous_regle(regle, construire_plan("R16", ENTREE))
  if (identical(regle, NATIVE))
    verifier(sprintf("témoin de l'instrumentation : sous la règle native (%s), objet nominal de R16 (aplatir_construction()) identical() à celui du package non instrumenté", NATIVE),
             identical(aplatir_construction(nominal$valeur), nominal_package))
  g0 <- grandeurs(nominal$valeur)
  perm <- lapply(ORDRES, function(o) {
    r <- sous_regle(regle, construire_plan("R16", permutee(o)))
    list(g = grandeurs(r$valeur), appels = r$appels, demi_pas = r$demi_pas, rapports = r$rapports)
  })
  dp <- vapply(perm, `[[`, 0L, "demi_pas")
  ecarts <- vapply(names(CHEMINS), function(k) max(vapply(perm, function(p) ecart_relatif(p$g[[CHEMINS[[k]]]], g0[[CHEMINS[[k]]]]), 0)), 0)
  identiques <- sum(vapply(perm, function(p) identical(p$g, g0), NA))
  cat(sprintf("2. Règle %s : demi-pas au nominal %d (appels %d) ; par permutation : %s\n", regle, nominal$demi_pas,
              nominal$appels, paste(dp, collapse = " ")))
  cat(sprintf("   appels par permutation : %s\n", paste(vapply(perm, `[[`, 0L, "appels"), collapse = " ")))
  cat(sprintf("   permutations identiques au bit au nominal (grandeurs suivies) : %d / %d\n", identiques, PERMUTATIONS))
  cat(sprintf("   écart relatif max sous permutation : %s\n",
              paste(sprintf("%s %.3e", names(ecarts), ecarts), collapse = " ; ")))
  cat(sprintf("   lambda^ nominal par segment : %s\n\n", paste(format(g0[[CHEMINS[["lambda"]]]], digits = 17), collapse = ", ")))
  if (RAPPORTS && identical(regle, "alignee")) {
    rp <- c(list(nominal$rapports), lapply(perm, `[[`, "rapports"))
    bascule <- vapply(rp, function(x) sum(!is.finite(x) | x > 1), 0L)
    cat(sprintf("3. Règle %s : itérations à première condition d'arrêt remplie, nominal %d ; par permutation : %s\n",
                regle, length(rp[[1L]]), paste(lengths(rp[-1L]), collapse = " ")))
    cat(sprintf("   rapport décrément / seuil maximal : nominal %.5g ; permutations %.5g ; arrêts qui basculent : %s\n\n",
                max(rp[[1L]]), max(unlist(rp[-1L])), paste(bascule, collapse = " ")))
    resultats$bascules <- bascule
  }
  resultats[[regle]] <- list(nominal = nominal$demi_pas, permutations = dp, g0 = g0)
}

cat(sprintf("Écart relatif entre les deux règles, nominal : %s\n",
            paste(sprintf("%s %.3e", names(CHEMINS), vapply(CHEMINS, function(ch)
              ecart_relatif(resultats$stricte$g0[[ch]], resultats$alignee$g0[[ch]]), 0)), collapse = " ; ")))
verifier(sprintf("témoin de #591 : aucun demi-pas sous la règle alignée, au nominal et sous %d permutations", PERMUTATIONS),
         resultats$alignee$nominal == 0L && all(resultats$alignee$permutations == 0L))
if (RAPPORTS)
  verifier(sprintf("témoin de #603 : aucun arrêt qui bascule sous la règle alignée (rapport décrément / seuil fini et au plus 1 à chaque itération à première condition remplie), au nominal et sous %d permutations", PERMUTATIONS),
           all(resultats$bascules == 0L))
bilan()
