# -----------------------------------------------------------------------------
#  tests/mesures/cout_catalogue_embarque.R : coût d'un appel au catalogue des
#  tables embarquées (issue #270, point 2 ; issue #420 ; étape (3) de B56,
#  § 1.59 de docs/feuille-de-route.md, décision M842, D3 (a) : mesure d'abord,
#  aucun cache ; ADR 0002, point 6)
#
#  Question : table_du_catalogue() (R/donnees.R) reparse les lignes du fichier
#  et relance les contrôles de table_reference() à chaque appel, et
#  tables_embarquees() (R/rapport.R) construit chaque table et calcule son
#  empreinte (empreinte_table()) à chaque appel ; loi_effective()
#  (R/simulation.R) reconstruit la table embarquée d'une loi à chaque
#  simulation (#393). Ce coût est-il négligeable, et à quelle échelle d'appels ?
#  La règle « aucune mémoire entre deux appels » est maintenue (ADR 0018,
#  point 1.3 ; ADR 0019, point 5.5) : le script ne change rien dans R/.
#
#  Hors des batteries et hors CI (aucun seuil, aucun verdict, aucun résultat du
#  moteur lu ni changé). Statut des chiffres : chronométrage (CONTEXT.md : une
#  durée est un chronométrage, non un constat de mesure), hors plateforme de
#  référence : la médiane et l'étendue de REPETITIONS appels, une machine, une
#  charge, un arbre ; seuls les ordres de grandeur se lisent, aucune valeur de
#  référence n'en sort. La durée se lit par Sys.time() : proc.time() a une
#  résolution de 1 ms (mesurée), du même ordre que table_embarquee().
#
#  Mesures (chacune précédée d'un appel à blanc, non compté, et d'un gc() avant
#  chaque répétition) :
#   A. tables_embarquees() ; puis SERIE appels consécutifs, sans gc() entre
#      les appels (la série de la mesure de /code-review citée par #270) ;
#   B. table_embarquee(nom), puis table_du_catalogue(nom) appelée directement
#      (table_embarquee() la délègue sans rien ajouter), pour chaque table du
#      catalogue ; une table refusée est chronométrée jusqu'à son refus, dont le
#      motif doit être celui que déclare tables_embarquees() (sinon la mesure
#      échoue, de même si aucun refus n'est levé) ;
#   C. empreinte_table() de chaque table admise (la part des empreintes dans A ;
#      la double empreinte au rejeu de #270, N2) et somme reconstituée de B et C ;
#   D. loi_effective() (#420) pour une loi dont la table est embarquée, contre
#      un témoin qui a les mêmes valeurs, les mêmes sexes et le même nombre de
#      lignes mais le statut `importee` sous un autre nom (table_reference()
#      sur les colonnes age, sexe, qx de la table embarquée) : il saute la
#      seule branche du catalogue de loi_effective(), et la différence des
#      médianes est le coût de cette branche (les paramètres propres au statut
#      embarquee, ou le format d'origine « lx », en restent hors). Branche
#      aussi chronométrée directement : table_du_catalogue() puis
#      ecarts_table_catalogue(metadonnees_table(table), table du catalogue, table) ;
#      c'est ce chronométrage direct qui est retenu (et que lit E) : la
#      différence de deux médianes indépendantes est instable d'un passage à
#      l'autre (de 1 à 3,5 ms à 30 répétitions, audit de B56, étape (3)) et ne
#      sert qu'à le recouper ;
#   E. simuler_portefeuille() de bout en bout sur une loi de décès qui lit
#      « TD 88-90 » (rachat constant), pour chaque taille de TAILLES, avec la part
#      de la branche du catalogue (D, médiane propre) et celle de la paire de
#      loi_effective() de la simulation (décès et rachat ; médiane de la paire
#      mesurée à part de la simulation ; graine locale, consignée).
#
#  Locale UTF-8 requise (le moteur refuse certaines tables hors locale UTF-8).
#
#  Usage (depuis la racine du dépôt) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/cout_catalogue_embarque.R [repetitions=30]
#          [repetitions_longues=5] [serie=50] [tailles=1e5,1e6]
#  Sans argument : 30 répétitions des appels brefs (A, B, C, D), 5 pour la
#  série et la simulation, série de 50 appels, simulations de 10^5 et 10^6 têtes
#  (une minute environ sur le poste de la mesure).
# -----------------------------------------------------------------------------

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
ARGS <- commandArgs(trailingOnly = TRUE)

# --- paramètres ------------------------------------------------------------------
argument <- function(cle, defaut) {
  a <- grep(paste0("^", cle, "="), ARGS, value = TRUE)
  if (length(a)) sub(paste0("^", cle, "="), "", a[1L]) else defaut
}
inconnus <- ARGS[!grepl("^(repetitions|repetitions_longues|serie|tailles)=", ARGS)]
if (length(inconnus)) stop("argument inconnu : ", paste(inconnus, collapse = ", "), " (voir l'en-tête).", call. = FALSE)
entier_min <- function(cle, defaut, minimum) {
  v <- suppressWarnings(as.integer(argument(cle, defaut)))
  if (is.na(v) || v < minimum) stop(sprintf("%s : entier >= %d attendu.", cle, minimum), call. = FALSE)
  v
}
REPETITIONS <- entier_min("repetitions", "30", 3L)
REPETITIONS_LONGUES <- entier_min("repetitions_longues", "5", 3L)
SERIE <- entier_min("serie", "50", 2L)
TAILLES <- suppressWarnings(as.numeric(strsplit(argument("tailles", "1e5,1e6"), ",", fixed = TRUE)[[1L]]))
if (!length(TAILLES) || anyNA(TAILLES) || any(TAILLES < 1000))
  stop("tailles : nombres >= 1000 séparés par des virgules attendus.", call. = FALSE)
if (!isTRUE(l10n_info()[["UTF-8"]])) stop("locale UTF-8 requise (LC_ALL=C.UTF-8).", call. = FALSE)

# Graine locale de la simulation de la mesure E (valeur hors des plages de
# tests/controles/graines_admises.csv ; aucun autre usage).
GRAINE_MESURE <- 20350101L

cat(R.version.string, "\n")
installer_tablexp(RACINE)

# --- consignation (tête git ; hors dépôt dit comme tel ; plateforme) ---------------
# etat_arbre() (tests/mesures/outils_etat_arbre.R, #481) lit les codes de sortie de git et contrôle que la
# racine est celle du dépôt ; chargée dans un environnement local : rien dans globalenv().
local({
  sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = environment())
  etat <- etat_arbre(RACINE)
  proc <- if (file.exists("/proc/cpuinfo"))
    sub("^.*:\\s*", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]) else NA
  coeurs_disponibles <- tryCatch(suppressWarnings(system2("nproc", stdout = TRUE, stderr = FALSE)[1L]),
                                 error = function(e) NA_character_)
  fils <- Sys.getenv(c("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS"), unset = "non définie")
  cat("\n=== Consignation (chronométrage hors plateforme de référence) ===\n")
  cat(sprintf("Plateforme : %s ; %s ; processeur %s\n", R.version.string, R.version$platform, proc))
  cat(sprintf("BLAS %s ; LAPACK %s\n", extSoftVersion()[["BLAS"]], La_library()))
  cat(sprintf("Fils : detectCores() = %s ; nproc = %s ; OMP_NUM_THREADS = %s ; OPENBLAS_NUM_THREADS = %s ; MKL_NUM_THREADS = %s\n",
              parallel::detectCores(), coeurs_disponibles, fils[[1L]], fils[[2L]], fils[[3L]]))
  cat(sprintf("Locale : %s ; UTF-8 : %s\n", Sys.getlocale("LC_CTYPE"), l10n_info()[["UTF-8"]]))
  cat(sprintf("Tête git : %s ; %s\n", if (etat$consigne) etat$tete else sprintf("non consignée (%s)", etat$motif),
              if (etat$consigne) sprintf("fichiers modifiés ou non suivis (git status --porcelain) : %d", length(etat$modifies))
              else "état de l'arbre inconnu"))
  if (etat$consigne && length(etat$modifies)) cat(sprintf("  %s\n", etat$modifies), sep = "")
  cat(sprintf("Paramètres : repetitions=%d ; repetitions_longues=%d ; serie=%d ; tailles=%s ; graine de la simulation %d\n",
              REPETITIONS, REPETITIONS_LONGUES, SERIE, paste(format(TAILLES, scientific = FALSE, trim = TRUE), collapse = ","), GRAINE_MESURE))
})

# --- outils de mesure --------------------------------------------------------------
# Durées en secondes de `repetitions` appels de f(), précédés d'un appel à blanc non compté
# (chargement paresseux, compilation à la volée), gc() avant chaque appel.
durees <- function(f, repetitions) {
  invisible(f())
  r <- numeric(repetitions)
  for (k in seq_len(repetitions)) {
    invisible(gc())
    t0 <- Sys.time()
    f()
    r[k] <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  }
  r
}
mesurer <- function(f, repetitions) {
  r <- durees(f, repetitions)
  list(mediane = stats::median(r), min = min(r), max = max(r), n = repetitions)
}
duree <- function(s) if (s < 1) sprintf("%.2f ms", 1000 * s) else sprintf("%.2f s", s)
resume <- function(m) sprintf("médiane %s (%s à %s ; %d répétitions)", duree(m$mediane), duree(m$min), duree(m$max), m$n)
# f() doit lever le refus de motif `motif` : un autre refus est relancé, l'absence de refus est une erreur.
refus_attendu <- function(f, motif) function() {
  r <- tryCatch(f(), refus_tablexp = function(r) r)
  if (!inherits(r, "refus_tablexp")) stop("mesure invalide : aucun refus levé pour une table déclarée refusée", call. = FALSE)
  if (!identical(r$motif, motif)) stop(r)
  NULL
}

# --- A. tables_embarquees() --------------------------------------------------------
cat("\n=== A. tables_embarquees() ===\n")
CAT <- tables_embarquees()
cat(sprintf("Catalogue : %d tables (%s)\n", nrow(CAT),
            paste(sprintf("%s [%s]", CAT$nom, CAT$etat), collapse = " ; ")))
mA <- mesurer(tables_embarquees, REPETITIONS)
cat(sprintf("  tables_embarquees(), un appel : %s\n", resume(mA)))
mS <- mesurer(function() for (i in seq_len(SERIE)) tables_embarquees(), REPETITIONS_LONGUES)
cat(sprintf("  %d appels en série, sans gc() entre les appels (ramassages compris) : %s, soit %s par appel (médiane de la série divisée par %d)\n",
            SERIE, resume(mS), duree(mS$mediane / SERIE), SERIE))

# --- B. table_embarquee() et table_du_catalogue() par table ---------------------------
cat("\n=== B. table_embarquee(nom) et table_du_catalogue(nom), par table du catalogue ===\n")
table_du_catalogue <- tablexp:::table_du_catalogue
mB <- list(); mB_dc <- list()
for (k in seq_len(nrow(CAT))) {
  nom <- CAT$nom[k]
  refusee <- identical(CAT$etat[k], "refusee")
  motif <- CAT$motif_refus[k]
  f_e <- if (refusee) refus_attendu(function() table_embarquee(nom), motif) else function() table_embarquee(nom)
  f_d <- if (refusee) refus_attendu(function() table_du_catalogue(nom), motif) else function() table_du_catalogue(nom)
  mB[[nom]] <- mesurer(f_e, REPETITIONS)
  mB_dc[[nom]] <- mesurer(f_d, REPETITIONS)
  cat(sprintf("  %-18s [%s]%s\n    table_embarquee()      : %s\n    table_du_catalogue()   : %s\n", nom, CAT$etat[k],
              if (refusee) sprintf(" (durée jusqu'au refus « %s »)", motif) else "", resume(mB[[nom]]), resume(mB_dc[[nom]])))
}
somme_B <- sum(vapply(mB_dc, function(m) m$mediane, 0))
cat(sprintf("  somme des médianes de table_du_catalogue() sur les %d tables : %s\n", nrow(CAT), duree(somme_B)))

# --- C. empreinte_table() ------------------------------------------------------------
cat("\n=== C. empreinte_table() des tables admises (calculée au catalogue, et au rejeu par le contrôle (c)) ===\n")
empreinte_table <- tablexp:::empreinte_table
mC <- list()
for (nom in CAT$nom[CAT$etat == "admise"]) {
  t <- table_embarquee(nom)
  mC[[nom]] <- mesurer(function() empreinte_table(t), REPETITIONS)
  cat(sprintf("  %-18s %s\n", nom, resume(mC[[nom]])))
}
somme_C <- sum(vapply(mC, function(m) m$mediane, 0))
cat(sprintf("  somme des médianes d'empreinte_table() : %s\n", duree(somme_C)))
cat(sprintf("  somme reconstituée B + C : %s ; tables_embarquees() mesurée (A) : %s ; écart %s\n",
            duree(somme_B + somme_C), duree(mA$mediane), duree(mA$mediane - somme_B - somme_C)))

# --- D. loi_effective() (#420) ---------------------------------------------------------
cat("\n=== D. loi_effective() : loi dont la table est embarquée, contre la même table de statut importee ===\n")
loi_effective <- tablexp:::loi_effective
ecarts_table_catalogue <- tablexp:::ecarts_table_catalogue
metadonnees_table <- tablexp:::metadonnees_table
ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
TD <- table_embarquee("TD 88-90")
cas <- list(list("TD 88-90", c(H = 1, F = 0.6), c("H", "F")),
            list("TV 88-90", c(H = 1, F = 1), c("H", "F")),
            list("TH 00-02", c(H = 1, F = 1), "H"))
mD <- list(); mD_t <- list(); mD_b <- list()
for (c_ in cas) {
  nom <- c_[[1L]]
  emb <- table_embarquee(nom)
  # Témoin : mêmes lignes (age, sexe, qx), statut importee, autre nom, hors du catalogue.
  tem <- tablexp:::table_reference(data.frame(age = emb$age, sexe = emb$sexe, qx = emb$qx, stringsAsFactors = FALSE),
                                   paste(nom, "(importee, temoin)"), "importee", "témoin de mesure")
  f_emb <- function() loi_effective(list(table = emb, facteurs = c_[[2L]]), "deces", c_[[3L]])
  f_tem <- function() loi_effective(list(table = tem, facteurs = c_[[2L]]), "deces", c_[[3L]])
  f_bra <- function() ecarts_table_catalogue(metadonnees_table(emb), table_du_catalogue(nom), emb)
  verifier(sprintf("%s : mêmes lignes (%d) pour la table embarquée et le témoin, branche sans écart", nom, nrow(emb)),
           identical(nrow(emb), nrow(tem)) && identical(emb$qx, tem$qx) && identical(emb$sexe, tem$sexe) && !length(f_bra()))
  mD[[nom]] <- mesurer(f_emb, REPETITIONS)
  mD_t[[nom]] <- mesurer(f_tem, REPETITIONS)
  mD_b[[nom]] <- mesurer(f_bra, REPETITIONS)
  cat(sprintf("  %s, sexes %s\n    loi_effective(), table embarquée          : %s\n    loi_effective(), même table importee      : %s\n    différence des médianes (branche du catalogue) : %s\n    branche seule (table_du_catalogue() + ecarts_table_catalogue()) : %s\n",
              nom, paste(c_[[3L]], collapse = " et "),
              resume(mD[[nom]]), resume(mD_t[[nom]]), duree(mD[[nom]]$mediane - mD_t[[nom]]$mediane), resume(mD_b[[nom]])))
}

# --- E. simulation de bout en bout ---------------------------------------------------
cat("\n=== E. simuler_portefeuille() : décès lu dans « TD 88-90 », rachat constant 5 % ===\n")
PER <- list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31"))
LOI <- list(deces = list(table = TD, facteurs = c(H = 1, F = 0.6)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
# Deux loi_effective() par simulation (une par cause, R/simulation.R), sexes H et F : la loi de décès, puis le rachat.
mLoi <- mesurer(function() {
  loi_effective(LOI$deces, "deces", c("H", "F"))
  loi_effective(LOI$rachat, "rachat", c("H", "F"))
}, REPETITIONS)
cat(sprintf("  la paire de loi_effective() d'une simulation (décès embarqué, puis rachat constant, qui compte aussi) : %s\n", resume(mLoi)))
branche <- mD_b[["TD 88-90"]]$mediane
for (n in TAILLES) {
  pf <- list(mode = "uniforme", n = n, proportion_hommes = 0.5, age_min = 20, age_max = 75, origine = as.Date("2005-01-01"))
  m <- mesurer(function() simuler_portefeuille(LOI, pf, PER, GRAINE_MESURE), REPETITIONS_LONGUES)
  cat(sprintf("  n = %s têtes : simuler_portefeuille() %s\n", format(n, scientific = FALSE, big.mark = " "), resume(m)))
  cat(sprintf("    part de la branche du catalogue seule (médiane propre, D, TD 88-90) : %.2f %%\n", 100 * branche / m$mediane))
  cat(sprintf("    part de la paire de loi_effective() (rachat compris ; deux médianes mesurées séparément) : %.2f %%\n",
              100 * mLoi$mediane / m$mediane))
}

verifier("mesure exécutée", TRUE)
bilan()
