# -----------------------------------------------------------------------------
#  tests/mesures/constat_niveau_attendus_faibles.R : constat de simulation hors CI du
#  niveau et de la puissance des tests de Monte-Carlo de la validation et du suivi
#  quand des cellules ont très peu de décès attendus (issue #667 ; M1318, M1338 ;
#  étape (S) de B79 ; docs/recherche/2027-01-01-tests-attendus-faibles-specification-
#  actuary.md, « la spécification », § 2, 3 et 8)
#
#  Objet. X2 et G2 du moteur sont formés sur des cellules regroupées (#667). Le script
#  refait les chiffres simulés de la documentation : niveau selon la taille du
#  portefeuille, niveau de X2, G2 et Wilcoxon par année et segment, puissance, et
#  probabilité qu'un au moins de X2, signes et suites rejette.
#
#  Ce qui est mesuré. Les statistiques, le regroupement et les p viennent du moteur :
#  statistiques_test(), regrouper_cellules(), pvaleur_monte_carlo(). Sont écrits ici le
#  portefeuille (outils_portefeuilles_survie.R), les attendus et le tirage des B
#  réplications, par lot. Sept p par jeu :
#    X2 et G2 regroupés : p rendues ; X2 et G2 par cellule : p d'avant #667, que le
#    moteur ne rend plus ; Wilcoxon, signes, suites : p rendues, par cellule.
#  Avant chaque passage, sur JEUX_RECOUPES jeux sous d'autres graines, les cinq p rendues
#  doivent être égales à celles de statistiques_validation(), mêmes réplications ;
#  sinon arrêt.
#
#  Cas (constante CAS), un par exécution ; suivi de deux ans, B = 499 :
#    taille_<portefeuille>_<décès>       table vraie, cumul par âge, `independante` ;
#    fine_<portefeuille>_<S>_<relation>  table vraie, cellules âge x année x segment ;
#      S = 2 segments égaux, ou 6 inégaux (50, 25, 12, 8, 3 et 2 %) ; relation ind
#      (`independante`) ou pos (`positionnee` après smr, un coefficient par segment) ;
#    puissance_<portefeuille>_<écart>    table fausse, cumul par âge, `independante`,
#      environ 500 décès attendus ; la force vraie est celle de la table multipliée par :
#      niveau : 1,1 ; pente : exp(0,02 (x - 65)) ; alterne : 1,2 puis 1/1,2 tous les
#      cinq ans d'âge ; fin : 1,8 à partir de 88 ans.
#
#  RÈGLE DE LECTURE (spécification, § 8 ; FIXÉE ET COMMITÉE AVANT TOUT PASSAGE)
#  1. Nombres de jeux et graines fixés d'avance (CAS) ; aucun arrêt anticipé, aucune
#     relance sous une autre graine. Sous `positionnee`, un jeu dont un segment n'a aucun
#     décès, que le moteur refuse, est remplacé dans son lot ; l'effectif compte les
#     jeux retenus, le nombre de remplacés est imprimé.
#  2. Niveau de X2 et de G2 regroupés, cas taille_ et fine_ : au plus 6,0 % de p <= 0,05
#     dans chaque cas d'au moins 10 000 jeux ; en dessous de 10 000 jeux, au plus 6,0 %
#     + 2 erreurs types, racine(0,06 x 0,94 / R) chacune, soit 6,61 % à 6 000 jeux et
#     6,87 % à 3 000.
#  3. Puissance, cas puissance_*_alterne (cumul ; M1339) : rejets du X2 regroupé moins
#     rejets du X2 par cellule, sur les mêmes jeux, au moins -2,0 points. L'erreur type
#     de l'écart apparié est imprimée ; le critère porte sur la mesure. Mesure de la
#     spécification : +16,3 points (ordinaire) et -0,6 (rentiers), erreur type 0,7 et
#     0,6.
#  4. Constat de portefeuilles : autre script, constat_suivi_portefeuilles.R.
#  5. Concordance : un écart de plus de 3 erreurs types (celles des deux mesures) avec
#     les § 2 et 3 de la spécification (constante CONCORDANCE), arrondi de 0,05 point
#     compris, est imprimé « A CONSIGNER » et revient à actuary ; il n'arrête rien. Sur 82
#     comparaisons, un dépassement fortuit au moins a une probabilité d'environ 20 %. Le
#     chiffre écrit dans la documentation est toujours celui du passage, concordant ou
#     non.
#  6. Manquement à 2 ou 3 : le script sort avec le code 1, les cas suivants ne sont pas
#     lancés, le tableau est rendu tel quel à actuary. Les autres scripts de l'étape (S),
#     indépendants, peuvent aller à leur terme ; aucun chiffre de l'étape n'entre dans la
#     documentation avant l'avis d'actuary.
#  7. « Un au moins des trois tests » (X2 regroupé, signes, suites) : lu sur les 10 000
#     premiers jeux des deux cas taille_*_150 ; descriptif, sans autre lecture que la règle 5.
#  8. Critères bloquants : 34, soit 32 niveaux (16 cas, X2 et G2) et 2 puissances.
#     Probabilité d'au moins un manquement fortuit sur les niveaux (borne de la somme,
#     approximation normale) : moins de 0,01 % si chaque niveau réel vaut 5 %, 2 % au
#     plus s'il vaut 5,3 %, 29 % au plus s'il vaut 5,5 %. Puissance : négligeable pour
#     ordinaire ; pour rentiers, environ 1 % si l'écart réel est celui de la
#     spécification, environ 5 % en comptant l'incertitude de cette mesure. Un manquement
#     fortuit se traite comme un autre : arrêt, sans nouvelle graine.
#  Les autres lignes n'ont pas de critère. Déjà connus avant le passage : les § 2, 3, 17
#  de la spécification, sous d'autres graines ; l'issue d'un critère n'est donc pas une
#  surprise, et le passage vaut confirmation.
#  Ne vaut comme passage qu'une exécution dont le journal imprime « fichiers modifiés ou
#  non suivis : 0 ».
#
#  Statut : constat de simulation. L'EMC imprimée, due au nombre de jeux, se distingue de
#  l'erreur de Monte-Carlo de chaque p, due à B.
#
#  Graines (plage [22900000 ; 22919999], déclarée dans
#  tests/controles/graines_admises.csv), base du cas k = GRAINE_BASE + 900 (k - 1),
#  k = 1 à 21 :
#    base + l            lot l du passage, l = 1 à 600 (portefeuilles et réplications) ;
#    base + 700          portefeuilles du recoupement ; base + 700 + i, réplications de
#                        son jeu i ;
#    base + 801          lot unique de l'essai.
#
#  Usage (depuis la racine du dépôt, locale UTF-8 requise) :
#      LC_ALL=C.UTF-8 Rscript tests/mesures/constat_niveau_attendus_faibles.R <mode> <cas> [dossier]
#  mode : passage (dossier requis, hors du dépôt) ; essai (un lot, sans lecture) ; liste (sans cas)
#  imprime les noms des cas. Un fichier CSV par lot, une ligne par jeu ; une exécution
#  interrompue se reprend par la même commande. Passage depuis un clone propre du commit
#  qui porte la règle :
#      for cas in $(Rscript tests/mesures/constat_niveau_attendus_faibles.R liste); do
#        LC_ALL=C.UTF-8 Rscript tests/mesures/constat_niveau_attendus_faibles.R \
#          passage $cas <dossier extérieur> > <dossier extérieur>/$cas.log 2>&1 || break
#      done
# -----------------------------------------------------------------------------

# jeux : retenus ; lot : jeux par lot ; grille : 0 cumul par âge, sinon nombre de segments.
CAS <- utils::read.csv(text = "nom,portefeuille,tetes,grille,relation,ecart,jeux,lot
taille_ordinaire_150,ordinaire,4500,0,ind,aucun,20000,100
taille_ordinaire_500,ordinaire,15000,0,ind,aucun,10000,40
taille_ordinaire_1000,ordinaire,30000,0,ind,aucun,6000,20
taille_ordinaire_5000,ordinaire,150000,0,ind,aucun,3000,5
taille_rentiers_150,rentiers,1700,0,ind,aucun,20000,100
taille_rentiers_500,rentiers,5800,0,ind,aucun,10000,100
taille_rentiers_1000,rentiers,11600,0,ind,aucun,6000,50
taille_rentiers_5000,rentiers,58000,0,ind,aucun,3000,10
puissance_ordinaire_niveau,ordinaire,15000,0,ind,niveau,5000,40
puissance_ordinaire_pente,ordinaire,15000,0,ind,pente,5000,40
puissance_ordinaire_alterne,ordinaire,15000,0,ind,alterne,5000,40
puissance_rentiers_alterne,rentiers,5800,0,ind,alterne,5000,100
puissance_ordinaire_fin,ordinaire,15000,0,ind,fin,5000,40
fine_ordinaire_2_ind,ordinaire,4500,2,ind,aucun,10000,100
fine_ordinaire_2_pos,ordinaire,4500,2,pos,aucun,10000,100
fine_rentiers_2_ind,rentiers,1700,2,ind,aucun,10000,100
fine_rentiers_2_pos,rentiers,1700,2,pos,aucun,10000,100
fine_ordinaire_6_ind,ordinaire,4500,6,ind,aucun,10000,100
fine_ordinaire_6_pos,ordinaire,4500,6,pos,aucun,10000,100
fine_rentiers_6_ind,rentiers,1700,6,ind,aucun,10000,100
fine_rentiers_6_pos,rentiers,1700,6,pos,aucun,10000,100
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
DOSSIER <- if (length(ARGS) == 3L) ARGS[3L] else tempfile("constat_niveau_")
if (!dir.exists(DOSSIER) && !dir.create(DOSSIER, recursive = TRUE)) stop("dossier de sortie impossible à créer : ", DOSSIER)

installer_tablexp(RACINE)
AIDES <- file.path(RACINE, "tests", "mesures", c("constat_niveau_attendus_faibles.R", "outils_portefeuilles_survie.R"))
sys.source(file.path(RACINE, "tests", "mesures", "outils_etat_arbre.R"), envir = globalenv())
sys.source(AIDES[2L], envir = globalenv())

GRAINE_BASE <- 22900000L
BASE <- GRAINE_BASE + 900L * (RANG - 1L)
B <- 499L
SEUIL <- 0.05
NIVEAU_MAX <- 0.06
PUISSANCE_MIN <- -0.02
JEUX_RECOUPES <- 5L
TROIS <- c("khi2_regroupe", "signes", "suites")
JEUX_TROIS <- 10000L

# Spécification, § 2 (niveau), § 3.1 (puissance) et § 8 (`trois` : un au moins des trois
# tests), en % ; NA : non mesuré.
CONCORDANCE <- utils::read.csv(text = "nom,jeux,khi2_cellule,khi2_regroupe,deviance_cellule,wilcoxon,signes,suites,trois
taille_ordinaire_150,10000,6.4,4.9,5.5,4.4,3.1,3.3,10.5
taille_ordinaire_500,10000,5.5,4.8,5.1,5.1,3.2,3.9,NA
taille_rentiers_150,10000,14.8,4.6,6.7,5.8,3.4,3.2,10.9
taille_rentiers_500,10000,13.2,4.9,6.7,5.9,3.6,3.8,NA
taille_rentiers_5000,3000,11.2,5.3,5.9,6.0,4.1,3.4,NA
puissance_ordinaire_niveau,5000,20.7,25.2,NA,NA,NA,NA,NA
puissance_ordinaire_alterne,5000,37.6,53.9,NA,NA,NA,NA,NA
puissance_rentiers_alterne,5000,54.8,54.3,NA,NA,NA,NA,NA
puissance_ordinaire_fin,5000,32.3,37.9,NA,NA,NA,NA,NA
fine_ordinaire_2_ind,10000,8.1,5.1,5.9,5.0,3.9,4.2,NA
fine_ordinaire_2_pos,10000,8.1,4.8,6.3,5.3,3.5,4.2,NA
fine_rentiers_2_ind,10000,30.0,5.2,12.4,7.6,4.7,3.6,NA
fine_rentiers_2_pos,10000,34.0,5.0,12.2,12.3,4.8,3.6,NA
fine_ordinaire_6_pos,10000,16.2,5.2,13.0,6.2,3.9,3.9,NA
fine_rentiers_6_ind,10000,54.1,5.1,28.9,8.5,6.1,3.1,NA
fine_rentiers_6_pos,10000,60.0,4.9,39.5,21.1,7.2,2.8,NA
", stringsAsFactors = FALSE)
stopifnot(all(CONCORDANCE$nom %in% CAS$nom), sum(!is.na(CONCORDANCE[-(1:2)])) == 82L, all(CAS$jeux %% CAS$lot == 0L),
          all(CAS$jeux / CAS$lot <= 600L))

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
LOTS <- if (MODE == "passage") ce$jeux / ce$lot else 1L
cat(sprintf("Plateforme : %s\n%s\nR = %d jeux ; B = %d ; dossier %s%s\n\n", R.version$platform, IDENTITE, LOTS * ce$lot, B, DOSSIER,
            if (MODE == "essai") " ; ESSAI, aucune mesure à retenir" else ""))

# --- un jeu ---------------------------------------------------------------------------

S <- max(1L, ce$grille)
POIDS <- if (S == 6L) c(0.5, 0.25, 0.12, 0.08, 0.03, 0.02) else rep(1 / S, S)
x <- 0:125
ECART <- matrix(switch(ce$ecart, aucun = rep(1, 126L), niveau = rep(1.1, 126L), pente = exp(0.02 * (x - 65)),
                       alterne = ifelse((x %/% 5) %% 2 == 0, 1.2, 1 / 1.2), fin = ifelse(x >= 88, 1.8, 1)), 126L, S)
MU <- FORCE_TABLE[AGES_SURVIE + 1L]

# Cellules exposées du jeu j : décès, exposition, force et attendus sous la table
# testée, séquence (segment x année), segment, âge, premier rang de la séquence. NULL
# si un segment n'a aucun décès sous `positionnee`.
cellules <- function(z, j) {
  D <- z$deces[, , , j, drop = FALSE]; E <- z$exposition[, , , j, drop = FALSE]
  N <- length(AGES_SURVIE)
  if (ce$grille == 0L) { D <- rowSums(D); E <- rowSums(E) }
  sequence <- rep(seq_len(length(D) / N), each = N)
  k <- which(E > 0)
  c_ <- list(D = as.vector(D)[k], E = as.vector(E)[k], mu = rep_len(MU, length(E))[k], sequence = sequence[k],
             segment = ((sequence + 1L) %/% 2L)[k], age = rep_len(AGES_SURVIE, length(E))[k])
  if (ce$grille == 0L) c_$segment[] <- 1L
  if (ce$relation == "pos") {
    c_$O <- as.vector(rowsum(c_$D, c_$segment))
    if (any(c_$O == 0)) return(NULL)
    theta <- c_$O / as.vector(rowsum(c_$E * c_$mu, c_$segment))
    c_$mu <- theta[match(c_$segment, sort(unique(c_$segment)))] * c_$mu
  }
  c_$A <- c_$E * c_$mu
  c_$debut <- match(c_$sequence, c_$sequence)
  c_
}
# Réplications : Poisson(A), ou multinomiale par segment sachant ses décès.
repliquer <- function(c_) {
  if (ce$relation == "ind") return(matrix(stats::rpois(length(c_$A) * B, c_$A), ncol = B))
  m <- matrix(0, length(c_$A), B)
  s <- sort(unique(c_$segment))
  for (g in seq_along(s)) {
    i <- which(c_$segment == s[g])
    m[i, ] <- stats::rmultinom(B, c_$O[g], c_$A[i])
  }
  m
}
STATISTIQUES <- c(khi2_cellule = "khi2", khi2_regroupe = "khi2_regroupe", deviance_cellule = "deviance",
                  deviance_regroupee = "deviance_regroupee", wilcoxon = "wilcoxon", signes = "signes", suites = "runs")
SENS <- c("superieure", "superieure", "superieure", "superieure", "centrale", "centrale", "inferieure")
p_valeurs <- function(c_, m) {
  groupe <- tablexp:::regrouper_cellules(c_$A, c_$sequence, tablexp:::SEUIL_ATTENDUS_REGROUPEMENT)
  t <- tablexp:::statistiques_test(cbind(c_$D, m), c_$A, c_$E, c_$mu, c_$debut, groupe)
  p <- vapply(seq_along(STATISTIQUES), function(i) {
    v <- t[[STATISTIQUES[[i]]]]
    tablexp:::pvaleur_monte_carlo(v[1L], v[-1L], SENS[i])[["p"]]
  }, 0)
  c(stats::setNames(p, names(STATISTIQUES)), cellules = length(c_$A), groupes = max(groupe), observes = sum(c_$D),
    attendus = sum(c_$E * MU[match(c_$age, AGES_SURVIE)]))
}
simuler <- function(jeux) simuler_portefeuilles(ce$portefeuille, jeux, ce$tetes, POIDS, ECART)
calculer_lot <- function(l) {
  tablexp:::sous_graine(BASE + (if (MODE == "essai") 800L else 0L) + l, {
    lignes <- list()
    ecartes <- 0L
    while (length(lignes) < ce$lot) {
      z <- simuler(ce$lot)
      for (j in seq_len(ce$lot)) {
        if (length(lignes) == ce$lot) break
        c_ <- cellules(z, j)
        if (is.null(c_)) ecartes <- ecartes + 1L
        else lignes[[length(lignes) + 1L]] <- p_valeurs(c_, repliquer(c_))
      }
    }
    data.frame(jeu = (l - 1L) * ce$lot + seq_len(ce$lot), do.call(rbind, lignes), ecartes = c(ecartes, integer(ce$lot - 1L)))
  })
}

# --- recoupement avec le moteur entier --------------------------------------------------

# Cinq p rendues par statistiques_validation() contre p_valeurs(), mêmes réplications.
recouper <- function() {
  z <- tablexp:::sous_graine(BASE + 700L, simuler(2L * JEUX_RECOUPES))
  jeux <- Filter(Negate(is.null), lapply(seq_len(2L * JEUX_RECOUPES), function(j) cellules(z, j)))
  stopifnot(length(jeux) >= JEUX_RECOUPES)
  egal <- vapply(seq_len(JEUX_RECOUPES), function(i) {
    c_ <- jeux[[i]]
    n <- length(c_$D)
    graine <- BASE + 700L + i
    garder <- function(m) list(m = as.vector(m))
    pos <- ce$relation == "pos"
    m <- if (pos) tablexp:::replications_multinomiales(c_$A, match(c_$segment, sort(unique(c_$segment))), c_$O, B, graine, garder)
         else tablexp:::replications_poisson(c_$A, B, graine, garder)
    s <- tablexp:::statistiques_validation(c_$D, c_$E, -expm1(-c_$mu), c_$mu, c_$A, rep("retenue", n), c_$sequence, c_$age, 0.95,
                                           if (pos) "positionnee" else "independante", B, graine,
                                           segment = if (pos) c_$segment, etat_de = "tete",
                                           methode_positionnement = if (pos) "smr", parametres_estimes = if (pos) 1L)$statistiques
    moteur <- s$valeur[s$grandeur == "p_monte_carlo"][match(c("khi2_pearson", "deviance", "wilcoxon", "signes", "runs"),
                                                            s$statistique[s$grandeur == "p_monte_carlo"])]
    identical(moteur, unname(p_valeurs(c_, matrix(m$m, n))[c("khi2_regroupe", "deviance_regroupee", "wilcoxon", "signes", "suites")]))
  }, NA)
  verifier(sprintf("recoupement : p rendues identiques à celles de statistiques_validation() (%d jeux)", JEUX_RECOUPES), all(egal))
}
if (!recouper()) bilan()

# --- passage ou essai, puis lecture -----------------------------------------------------

d <- executer_lots(LOTS, ce$lot, calculer_lot, DOSSIER, paste(MODE, ce$nom, sep = "_"), IDENTITE)
R <- nrow(d)
stopifnot(R == LOTS * ce$lot, identical(as.integer(d$jeu), seq_len(R)))
rejets <- as.matrix(d[names(STATISTIQUES)]) <= SEUIL
emc <- function(p, n) sqrt(p * (1 - p) / n)
cat(sprintf("\ncas %s : %d jeux retenus, %d remplacés ; décès observés %.1f et attendus sous la table %.1f en moyenne ; cellules %.1f ; groupes %.1f\n\n",
            ce$nom, R, sum(d$ecartes), mean(d$observes), mean(d$attendus), mean(d$cellules), mean(d$groupes)))
reference <- CONCORDANCE[CONCORDANCE$nom == ce$nom, ]
niveau <- ce$ecart == "aucun"
plafond <- NIVEAU_MAX + (if (ce$jeux < 10000L) 2 * emc(NIVEAU_MAX, ce$jeux) else 0)
concorder <- function(p, n, colonne) {
  q <- if (nrow(reference) && colonne %in% names(reference)) reference[[colonne]] / 100 else NA
  if (is.na(q)) return("-")
  sprintf("%.1f %s", 100 * q, if (abs(p - q) > 3 * sqrt(emc(p, n)^2 + emc(q, reference$jeux)^2) + 5e-4) "A CONSIGNER" else "concorde")
}
tenu <- TRUE
cat(sprintf("%-20s %9s %9s  %-26s %s\n", "statistique", "rejets, %", "EMC", "critère", "spécification, %"))
for (g in names(STATISTIQUES)) {
  p <- mean(rejets[, g])
  critere <- "-"
  if (MODE == "passage" && niveau && g %in% c("khi2_regroupe", "deviance_regroupee")) {
    ok <- p <= plafond
    tenu <- tenu && ok
    critere <- sprintf("au plus %.2f : %s", 100 * plafond, if (ok) "tenu" else "MANQUE")
  }
  cat(sprintf("%-20s %9.2f %9.2f  %-26s %s\n", g, 100 * p, 100 * emc(p, R), critere, if (MODE == "essai") "-" else concorder(p, R, g)))
}
if (ce$nom %in% c("taille_ordinaire_150", "taille_rentiers_150")) {
  n <- min(R, JEUX_TROIS)
  p <- mean(rowSums(rejets[seq_len(n), TROIS]) > 0)
  cat(sprintf("%-20s %9.2f %9.2f  %-26s %s\n", "un au moins des 3", 100 * p, 100 * emc(p, n), sprintf("- (%d premiers jeux)", n),
              if (MODE == "essai") "-" else concorder(p, n, "trois")))
}
if (MODE == "essai") {
  verifier("essai : tous les jeux mesurés, aucune lecture", !anyNA(rejets))
} else if (niveau) {
  verifier(sprintf("cas %s : niveau de X2 et de G2 regroupés (règle, 2)", ce$nom), tenu)
} else {
  e <- rejets[, "khi2_regroupe"] - rejets[, "khi2_cellule"]
  cat(sprintf("\nX2 regroupé moins X2 par cellule, mêmes jeux : %+.2f points, erreur type %.2f\n", 100 * mean(e), 100 * stats::sd(e) / sqrt(R)))
  if (ce$ecart == "alterne")
    verifier(sprintf("cas %s : puissance au moins égale à celle du X2 par cellule, à 2 points près (règle, 3)", ce$nom), mean(e) >= PUISSANCE_MIN)
}
bilan()
