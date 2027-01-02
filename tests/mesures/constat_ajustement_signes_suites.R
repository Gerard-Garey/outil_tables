# -----------------------------------------------------------------------------
#  tests/mesures/constat_ajustement_signes_suites.R : constat de simulation hors CI des
#  tests des signes et des suites de la validation quand la table est ajustée sur les
#  mêmes décès (issue #650 ; M1334, M1335, M1338 ; étape (S) de B79 ; docs/recherche/
#  2027-01-01-tests-attendus-faibles-specification-actuary.md, « la spécification »,
#  § 5, 8 et 18)
#
#  Objet. Taux de rejet au seuil de 5 %, loi d'avant #650 et loi retenue :
#    signes : loi d'avant, une chance sur deux (p exacte) ; loi retenue, aucune : la p
#      n'est plus rendue, ce que le script contrôle à chaque jeu ;
#    suites : loi d'avant, ordres équiprobables ; loi retenue, calculée sur les attendus
#      de chaque cellule, sachant le nombre de signes positifs ; p exacte pour les deux,
#      et p asymptotique de la loi retenue.
#  Ajustements et p viennent du moteur : ajuster_glm_reference(), ajuster_poisson_lien(),
#  lisser_poisson(), choisir_lambda_poisson(), statistiques_validation(). Les p de la
#  loi d'avant sont celles que le moteur rend encore sous la relation `independante`,
#  aux mêmes attendus. Sont écrits ici les expositions, la loi vraie et les décès.
#
#  Cas (constante CAS), un par exécution, niveau_ (table juste) ou puissance_ (écart) :
#    ajustement : glm     GLM avec référence, 3 paramètres ; force vraie 0,85 m(x)
#                         exp(0,004 (x - 65)), m force de la table ;
#                 brass   2 paramètres ; logit du taux vrai : -0,15 + 1,03 x celui de
#                         la table ;
#                 poisson lissage de Whittaker-Henderson de Poisson, ordre 3, lambda =
#                         1e7 déclaré ; force vraie m(x) ;
#                 laml    le même, lambda choisi par la LAML entre 1 et 1e12 ;
#    scénario :   sans     40 âges, de 50 à 89 ans, tous au-dessus de 0,5 attendu ;
#                 avec     les mêmes, et 30 âges infimes, de 20 à 49 ans, 5 années-têtes
#                          chacun ; dans ces deux scénarios, décès de loi de Poisson à
#                          exposition fixe ;
#                 rentiers portefeuille individuel de 5 800 têtes, environ 500 décès,
#                          cumul par âge (outils_portefeuilles_survie.R) ;
#    écart :      force vraie multipliée par : alterne, 1,2 puis 1/1,2 tous les cinq ans
#                 d'âge ; niveau, 1,1 ; pente, exp(0,02 (x - 65)) ; bosse, 1,3 de 60 à 69
#                 ans ; fin, 1,5 dès 80 ans.
#
#  RÈGLE DE LECTURE (spécification, § 1 et 8 ; FIXÉE ET COMMITÉE AVANT TOUT PASSAGE)
#  1. 10 000 jeux par cas de niveau, 4 000 par cas de puissance, fixés d'avance ; graines
#     fixées ; aucun arrêt anticipé, aucune relance sous une autre graine. Un jeu dont
#     l'ajustement ne converge pas est remplacé dans son lot ; leur nombre est imprimé.
#     Ce nombre se lit avec le taux ; il n'a pas de critère.
#  2. Niveau (critère de #650, M1325 : au plus 5 % à l'erreur de Monte-Carlo près) :
#     rejets des suites, loi retenue, p exacte, au plus 5 % + 2 x racine(0,05 x 0,95 / R),
#     soit 5,44 %, dans chaque cas niveau_. Signes : aucune p rendue, dans aucun jeu. La
#     p asymptotique est imprimée sans critère. Dix cas : probabilité d'au moins un
#     manquement fortuit de 23 % au plus si chaque niveau réel vaut exactement 5 %, de
#     moins de 0,01 % s'ils valent au plus 4,5 % (spécification, § 5 et 18 : 3,04 % au
#     plus).
#  3. Puissance : aucun critère, le taux est à écrire. Un écart de niveau ou de pente est
#     absorbé par l'ajustement (§ 18) : ces deux taux sont des niveaux, non une
#     puissance manquante. Écarts de × 1,2 et ÷ 1,2, comme au § 5 ; les taux du § 18, à
#     × 1,15, ne s'y comparent pas.
#  4. Concordance : un écart de plus de 3 erreurs types (celles des deux mesures) avec le
#     § 5 de la spécification (constante CONCORDANCE), arrondi de 0,05 point compris, est
#     imprimé « A CONSIGNER » et revient à actuary ; il n'arrête rien. Sur 63
#     comparaisons, un dépassement fortuit au moins a une probabilité d'environ 16 %. Le
#     chiffre écrit dans la documentation est toujours celui du passage, concordant ou
#     non.
#  5. Manquement à 2 : le script sort avec le code 1, les cas suivants ne sont pas lancés,
#     le tableau est rendu tel quel à actuary. Les autres scripts de l'étape (S),
#     indépendants, peuvent aller à leur terme ; aucun chiffre de l'étape n'entre dans la
#     documentation avant l'avis d'actuary.
#  Déjà connus avant le passage : les § 5 et 18 de la spécification, sous d'autres
#  graines ; le passage vaut confirmation.
#  Ne vaut comme passage qu'une exécution dont le journal imprime « fichiers modifiés ou
#  non suivis : 0 ».
#
#  Statut : constat de simulation ; l'EMC imprimée est due au nombre de jeux.
#
#  Graines (plage [22920000 ; 22929999], déclarée dans
#  tests/controles/graines_admises.csv), base du cas k = GRAINE_BASE + 400 (k - 1),
#  k = 1 à 21 : base + l, lot l du passage (l = 1 à 200) ; base + 301, lot unique de
#  l'essai.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_ajustement_signes_suites.R <mode> <cas> [dossier]
#  mode : passage (dossier requis, hors du dépôt) ; essai (un lot, sans lecture) ; liste (sans cas)
#  imprime les noms des cas. Un fichier CSV par lot, une ligne par jeu ; une exécution
#  interrompue se reprend par la même commande. Passage depuis un clone propre du commit
#  qui porte la règle :
#      for cas in $(Rscript tests/mesures/constat_ajustement_signes_suites.R liste); do
#        LC_ALL=C.UTF-8 Rscript tests/mesures/constat_ajustement_signes_suites.R \
#          passage $cas <dossier extérieur> > <dossier extérieur>/$cas.log 2>&1 || break
#      done
# -----------------------------------------------------------------------------

# Cas, puis rejets à 5 % du § 5 de la spécification, en %, sur `jeux_ref` jeux.
CAS <- utils::read.csv(text = "nom,ajustement,scenario,ecart,jeux_ref,signes_avant,suites_avant,suites_retenue
niveau_glm_sans,glm,sans,aucun,10000,0.0,2.5,2.5
niveau_glm_avec,glm,avec,aucun,10000,100,61.8,2.0
niveau_glm_rentiers,glm,rentiers,aucun,10000,0.2,2.2,2.2
niveau_brass_sans,brass,sans,aucun,10000,0.1,2.8,2.8
niveau_brass_avec,brass,avec,aucun,10000,100,64.8,2.4
niveau_brass_rentiers,brass,rentiers,aucun,10000,0.3,2.4,2.3
niveau_poisson_sans,poisson,sans,aucun,10000,0.1,2.1,2.1
niveau_poisson_avec,poisson,avec,aucun,10000,100,60.0,1.6
niveau_poisson_rentiers,poisson,rentiers,aucun,10000,0.2,1.9,1.9
niveau_laml_avec,laml,avec,aucun,1000,100,56.5,1.0
puissance_glm_sans_alterne,glm,sans,alterne,4000,0.1,31.6,31.5
puissance_glm_avec_alterne,glm,avec,alterne,4000,100,92.8,29.1
puissance_glm_rentiers_alterne,glm,rentiers,alterne,4000,0.3,13.7,13.5
puissance_brass_sans_alterne,brass,sans,alterne,4000,0.1,30.6,30.4
puissance_brass_avec_alterne,brass,avec,alterne,4000,100,92.2,23.5
puissance_poisson_sans_alterne,poisson,sans,alterne,4000,0.1,36.7,36.6
puissance_poisson_avec_alterne,poisson,avec,alterne,4000,100,94.3,31.5
puissance_glm_avec_niveau,glm,avec,niveau,4000,100,62.2,2.1
puissance_glm_avec_pente,glm,avec,pente,4000,100,63.3,2.3
puissance_glm_avec_bosse,glm,avec,bosse,4000,100,79.1,6.3
puissance_glm_avec_fin,glm,avec,fin,4000,100,84.0,13.4
", stringsAsFactors = FALSE)
ARGS <- commandArgs(trailingOnly = TRUE)
if (identical(ARGS, "liste")) {
  cat(CAS$nom, sep = "\n")
  quit(save = "no", status = 0L)
}

local({
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
  harnais <- if (length(f)) file.path(dirname(dirname(normalizePath(f[1L]))), "harnais.R")
             else file.path("tests", "harnais.R")
  source(harnais, local = globalenv())
})

RACINE <- racine_depot()
cat(R.version.string, "\n")
if (!isTRUE(l10n_info()[["UTF-8"]])) {
  verifier("locale UTF-8 requise (l10n_info()[[\"UTF-8\"]])", FALSE)
  bilan()
}
if (!(length(ARGS) %in% 2:3) || !(ARGS[1L] %in% c("passage", "essai")) || !(ARGS[2L] %in% CAS$nom) ||
    (ARGS[1L] == "passage" && length(ARGS) != 3L))
  stop("usage : liste | <passage|essai> <cas> [dossier] ; dossier requis pour passage ; cas : ", paste(CAS$nom, collapse = ", "))
MODE <- ARGS[1L]
RANG <- match(ARGS[2L], CAS$nom)
ce <- CAS[RANG, ]
DOSSIER <- if (length(ARGS) == 3L) ARGS[3L] else tempfile("constat_ajustement_")
if (!dir.exists(DOSSIER) && !dir.create(DOSSIER, recursive = TRUE)) stop("dossier de sortie impossible à créer : ", DOSSIER)

installer_tablexp(RACINE)
AIDES <- file.path(RACINE, "tests", "mesures", c("constat_ajustement_signes_suites.R", "outils_portefeuilles_survie.R"))
sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = globalenv())
sys.source(AIDES[2L], envir = globalenv())

GRAINE_BASE <- 22920000L
BASE <- GRAINE_BASE + 400L * (RANG - 1L)
TAILLE_LOT <- 50L
NIVEAU <- ce$ecart == "aucun"
JEUX <- if (NIVEAU) 10000L else 4000L
LOTS <- if (MODE == "passage") JEUX %/% TAILLE_LOT else 1L
SEUIL <- 0.05
TETES <- 5800L

etat <- etat_arbre(RACINE)
cat(if (etat$consigne) sprintf("Arbre : %s ; fichiers modifiés ou non suivis : %d\n", etat$tete, length(etat$modifies))
    else sprintf("Arbre : %s ; état de l'arbre non consigné\n", etat$motif))
if (length(etat$modifies)) cat(paste0("  ", etat$modifies, "\n"), sep = "")
# T0 (M760, M770) : en passage seul, l'état de l'arbre est consigné, sinon arrêt.
if (MODE == "passage") {
  verifier("T0 état de l'arbre consigné (racine du dépôt, git rev-parse HEAD et git status --porcelain réussis ; M760, M770)",
           etat$consigne)
  if (!etat$consigne) bilan()
}
IDENTITE <- sprintf("# script %s ; aides %s ; sources du package %s ; %s ; mode %s ; cas %s", unname(tools::md5sum(AIDES[1L])),
                    unname(tools::md5sum(AIDES[2L])), empreinte_source(RACINE), R.version.string, MODE, ce$nom)
cat(sprintf("Plateforme : %s\n%s\nR = %d jeux ; dossier %s%s\n\n", R.version$platform, IDENTITE, LOTS * TAILLE_LOT, DOSSIER,
            if (MODE == "essai") " ; ESSAI, aucune mesure à retenir" else ""))

# --- loi vraie et décès ------------------------------------------------------------------

x <- 0:125
TAUX_TABLE <- -expm1(-FORCE_TABLE)
VRAIE <- switch(ce$ajustement, glm = 0.85 * FORCE_TABLE * exp(0.004 * (x - 65)),
                brass = -log1p(-stats::plogis(-0.15 + 1.03 * stats::qlogis(TAUX_TABLE))), FORCE_TABLE) *
  switch(ce$ecart, aucun = 1, alterne = ifelse((x %/% 5) %% 2 == 0, 1.2, 1 / 1.2), niveau = 1.1, pente = exp(0.02 * (x - 65)),
         bosse = ifelse(x %in% 60:69, 1.3, 1), fin = ifelse(x >= 80, 1.5, 1))
AGES <- switch(ce$scenario, sans = 50:89, avec = 20:89, AGES_SURVIE)
EXPOSITION <- ifelse(AGES < 50, 5, 30 / FORCE_TABLE[AGES + 1L] * exp(-((AGES - 72) / 14)^2 / 2))

# `n` jeux : liste de list(age, D, E), cellules exposées seulement.
tirer_jeux <- function(n) {
  if (ce$scenario != "rentiers")
    return(lapply(seq_len(n), function(i) list(age = AGES, E = EXPOSITION,
                                               D = as.numeric(stats::rpois(length(AGES), EXPOSITION * VRAIE[AGES + 1L])))))
  z <- simuler_portefeuilles("rentiers", n, TETES, multiplicateur = matrix(VRAIE / FORCE_TABLE))
  lapply(seq_len(n), function(i) {
    E <- rowSums(z$exposition[, , 1L, i])
    k <- E > 0
    list(age = AGES_SURVIE[k], E = E[k], D = rowSums(z$deces[, , 1L, i])[k])
  })
}

# --- ajustement et p d'un jeu --------------------------------------------------------------

# Attendus ajustés et, sous lissage, degrés de liberté ; NULL si l'ajustement échoue (non
# convergé, ou refus du moteur). Toute autre erreur arrête le script.
ajuster <- function(j) {
  force <- FORCE_TABLE[j$age + 1L]
  n <- length(j$age)
  theta <- sum(j$D) / sum(j$E * force)
  tryCatch({
    if (ce$ajustement %in% c("glm", "brass")) {
      f <- if (ce$ajustement == "glm") tablexp:::ajuster_glm_reference(log(force), j$age, j$E, j$D, theta)
           else tablexp:::ajuster_poisson_lien(cbind(1, stats::qlogis(TAUX_TABLE[j$age + 1L])), j$E, j$D,
                                               tablexp:::LIENS_POSITIONNEMENT$brass, c(log(theta), 1))
      if (!isTRUE(f$convergence)) return(NULL)
      list(A = f$attendus)
    } else {
      penalite <- tablexp:::log_det_penalite(n, 3)
      f <- if (ce$ajustement == "poisson") tablexp:::lisser_poisson(j$D, j$E, 1e7, 3, as.numeric(j$age), penalite)
           else tablexp:::choisir_lambda_poisson(j$D, j$E, 3, as.numeric(j$age), c(1, 1e12), penalite)$ajustement
      if (is.null(f) || f$statut != "produite") return(NULL)
      list(A = j$E * exp(f$theta), ddl = f$ddl_effectifs)
    }
  }, refus_tablexp = function(e) NULL)
}
mesurer <- function(j) {
  f <- ajuster(j)
  if (is.null(f) || any(!is.finite(f$A)) || any(f$A <= 0)) return(NULL)
  n <- length(f$A)
  mu <- f$A / j$E
  # Une réplication sous la graine 1, sans usage ici : aucune p de Monte-Carlo n'est lue,
  # et sous_graine() rend au flux du lot l'état qu'il avait.
  valider <- function(relation, ...)
    tablexp:::statistiques_validation(j$D, j$E, -expm1(-mu), mu, f$A, rep("retenue", n), rep(1L, n), j$age, 0.95, relation, 1, 1L,
                                      etat_de = "tete", ...)$statistiques
  lissee <- ce$ajustement %in% c("poisson", "laml")
  apres <- if (lissee) valider("lissee", somme_ddl = f$ddl, methode_positionnement = NULL)
           else valider("positionnee", segment = rep(1L, n), methode_positionnement = if (ce$ajustement == "glm") "glm_reference" else "brass",
                        parametres_estimes = if (ce$ajustement == "glm") 3L else 2L)
  avant <- valider("independante", methode_positionnement = NULL)
  lire <- function(s, statistique, grandeur, colonne = "valeur") s[[colonne]][s$statistique == statistique & s$grandeur == grandeur]
  c(signes_avant = lire(avant, "signes", "p_exacte"), suites_avant = lire(avant, "runs", "p_exacte"),
    suites_retenue = lire(apres, "runs", "p_exacte"), suites_retenue_asympt = lire(apres, "runs", "p_asymptotique"),
    signes_rendus = as.numeric(!is.na(lire(apres, "signes", "p_exacte")) ||
                                 lire(apres, "signes", "p_exacte", "etat") != if (lissee) "non_etabli_sous_lissage" else "non_etabli_sous_positionnement"),
    cellules = n, infimes = sum(f$A < 0.5), observes = sum(j$D), positifs = lire(apres, "signes", "positifs"),
    esperance_positifs = lire(apres, "signes", "esperance_positifs_h0"))
}
calculer_lot <- function(l) {
  tablexp:::sous_graine(BASE + (if (MODE == "essai") 300L else 0L) + l, {
    lignes <- list()
    ecartes <- 0L
    while (length(lignes) < TAILLE_LOT) {
      if (ecartes > 20L * TAILLE_LOT) stop("ajustement : plus de ", ecartes, " jeux écartés dans le lot ", l)
      for (j in tirer_jeux(TAILLE_LOT - length(lignes))) {
        p <- mesurer(j)
        if (is.null(p)) ecartes <- ecartes + 1L else lignes[[length(lignes) + 1L]] <- p
      }
    }
    data.frame(jeu = (l - 1L) * TAILLE_LOT + seq_len(TAILLE_LOT), do.call(rbind, lignes),
               ecartes = c(ecartes, integer(TAILLE_LOT - 1L)))
  })
}

# --- passage ou essai, puis lecture ---------------------------------------------------------

d <- executer_lots(LOTS, TAILLE_LOT, calculer_lot, DOSSIER, paste(MODE, ce$nom, sep = "_"), IDENTITE)
R <- nrow(d)
stopifnot(R == LOTS * TAILLE_LOT, identical(as.integer(d$jeu), seq_len(R)), !anyNA(d[c("signes_avant", "suites_avant", "suites_retenue")]))
emc <- function(p, n) sqrt(p * (1 - p) / n)
cat(sprintf(paste0("\ncas %s : %d jeux retenus, %d remplacés ; décès %.1f ; cellules %.1f, dont %.1f d'attendu inférieur à 0,5 ;",
                   " signes positifs %.2f pour une espérance de %.2f\n\n"),
            ce$nom, R, sum(d$ecartes), mean(d$observes), mean(d$cellules), mean(d$infimes), mean(d$positifs), mean(d$esperance_positifs)))
plafond <- SEUIL + 2 * emc(SEUIL, JEUX)
tenu <- TRUE
cat(sprintf("%-24s %9s %9s  %-26s %s\n", "p lue", "rejets, %", "EMC", "critère", "spécification, %"))
for (g in c("signes_avant", "suites_avant", "suites_retenue", "suites_retenue_asympt")) {
  # p asymptotique non produite (variance nulle) : comptée comme une absence de rejet.
  p <- mean(!is.na(d[[g]]) & d[[g]] <= SEUIL)
  critere <- concordance <- "-"
  if (MODE == "passage") {
    if (NIVEAU && g == "suites_retenue") {
      tenu <- p <= plafond
      critere <- sprintf("au plus %.2f : %s", 100 * plafond, if (tenu) "tenu" else "MANQUE")
    }
    if (g %in% names(ce)) {
      q <- ce[[g]] / 100
      ecart <- abs(p - q) > 3 * sqrt(emc(p, R)^2 + emc(q, ce$jeux_ref)^2) + 5e-4
      concordance <- sprintf("%.1f %s", 100 * q, if (ecart) "A CONSIGNER" else "concorde")
    }
  }
  cat(sprintf("%-24s %9.2f %9.2f  %-26s %s\n", g, 100 * p, 100 * emc(p, R), critere, concordance))
}
cat(sprintf("p asymptotique des suites non produite : %d jeux\n", sum(is.na(d$suites_retenue_asympt))))
verifier("signes : aucune p rendue après ajustement, dans aucun jeu (règle, 2)", !any(d$signes_rendus > 0))
if (MODE == "essai") {
  verifier("essai : tous les jeux mesurés, aucune lecture", R == TAILLE_LOT)
} else if (NIVEAU)
  verifier(sprintf("cas %s : niveau des suites, loi retenue (règle, 2)", ce$nom), tenu)
bilan()
