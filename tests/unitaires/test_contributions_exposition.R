# -----------------------------------------------------------------------------
#  tests/unitaires/test_contributions_exposition.R : contributions à la table
#  d'exposition, tête de chaque observation et somme sous des poids de tirage
#  (issue #643, étape (3a-1) ; ADR 0028, points 2.3, 4 et 5 ; spécification
#  d'actuary-approfondi,
#  docs/recherche/2026-12-26-b75-specification-643-644-actuary.md, § 2 et § 8)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  valeurs calculées à la main (petite base) ; identité exacte (poids tous
#  égaux à 1, élément rendu ou non, ordre des lignes) ; oracle de la base
#  dupliquée : chaque tête de la population tirée y est écrite autant de fois
#  que son poids, sous des identifiants neufs, et construire_table() en rend la
#  table d'exposition (jours et décomptes exacts, grandeurs en années à 1e-12
#  près en relatif).
#  Graines (plage 22540000 à 22549999 de B75) : 22540001 et 22540002 (jeux),
#  22540003 (ordre des lignes et numéros de contrat), 22540004 (poids),
#  22540005 (ordre des lignes d'une seconde lecture).
# -----------------------------------------------------------------------------

D <- as.Date
VIDE <- D(character(0))
VD <- list(depart = "vivant", arrivee = "deces")
RA <- list(depart = "en_cours", arrivee = "rachat")
GRAINES_CONTRIBUTIONS <- c(un_contrat = 22540001L, multi = 22540002L, ordre = 22540003L, poids = 22540004L,
                           ordre_2 = 22540005L)
sous <- function(nom, expr) tablexp:::sous_graine(GRAINES_CONTRIBUTIONS[[nom]], expr)
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
           date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
ROLES_ST <- c(id_contrat = "id_contrat", id_tete = "id_tete", type_ligne = "type_ligne", date_inventaire = "date_inventaire",
              sexe = "sexe", date_naissance = "date_naissance", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
PER <- list(debut = D("2015-01-01"), fin = D("2018-12-31"))
GRILLE <- D(c("2014-12-31", "2015-12-31", "2016-12-31", "2017-12-31", "2018-12-31"))

plan_c <- function(transition = VD, segmentation = "sexe", entree = NULL, par_annee = FALSE, periode = PER)
  c(list(transition = transition, periode = periode, delai_declaration = 0),
    if (!is.null(entree)) list(inventaires = GRILLE),
    list(segmentation = segmentation,
         validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = character(0)),
         etapes = list(donnees = list(exclusions = character(0)),
                       exposition = c(list(convention = "plus_fine", par_annee = par_annee),
                                      if (!is.null(entree)) list(entree_entre_inventaires = entree)))))
# Construction, puis étape exposition appelée sur ses observations, avec et sans
# les contributions.
contribuer <- function(d, roles, plan) {
  x <- construire_table(d, roles, plan)
  obs <- x$etapes$donnees$resultat$observations
  ex <- plan$etapes$exposition
  etape <- function(...)
    tablexp:::calculer_exposition(obs, tablexp:::valeurs_parametres_donnees(plan$transition, plan$periode, 0, plan$inventaires),
                                  plan$segmentation, tablexp:::deduire_recette(roles), x$etapes$exposition$parametres$convention,
                                  ex$par_annee, ex$entree_entre_inventaires, ...)
  avec <- etape(contributions = TRUE)
  list(table = x$etapes$exposition$resultat$exposition, observations = obs, avec = avec, sans = etape(),
       contributions = avec$contributions)
}
sommer <- function(cn, poids = NULL) tablexp:::sommer_contributions(cn, poids)

# --- petite base (valeurs calculées à la main) --------------------------------------

# Toutes les têtes sont nées le 01/01/1960 (55 ans en 2015, 56 ans en 2016) :
#   Z, sortie en 2014, hors de la période, première ligne reçue ;
#   B, contrat du 01/01/2014 au 11/04/2015 (100 jours, sortie concurrente),
#      puis contrat en cours depuis le 01/01/2016 (366 jours) ; A est entre les deux ;
#   A, décès le premier jour de la période : événement sans morceau exposé ;
#   C, rachat le premier jour de la période : sortie sans morceau exposé.
MAIN <- data.frame(id_contrat = 1:5, id_tete = c("Z", "B", "A", "B", "C"), sexe = "H", date_naissance = D("1960-01-01"),
                   date_entree = D(c("2013-01-01", "2014-01-01", "2014-01-01", "2016-01-01", "2014-01-01")),
                   date_sortie = D(c("2014-06-01", "2015-04-11", "2015-01-01", NA, "2015-01-01")),
                   cause_sortie = c("rachat", "rachat", "deces", "en_cours", "rachat"), stringsAsFactors = FALSE)
PLAN_MAIN <- plan_c(periode = list(debut = D("2015-01-01"), fin = D("2016-12-31")))
M <- contribuer(MAIN, ROLES, PLAN_MAIN)
verifier("contributions_exposition (valeurs calculées à la main) : éléments, tête au rang de première apparition, population sans la tête hors période, avec la tête au seul événement et la tête à la seule sortie concurrente", {
  attendu <- structure(list(
    tete = c(1L, 2L, 2L, 3L, 4L), unite_tiree = "tete", unites = 2:4,
    morceaux = list(observation = 2:3, cellule = c(1, 2), jours = c(100, 366), exposition = c(100 / 365, 1)),
    evenements = list(observation = 4L, cellule = 1, complement_initial_cellule = 1, complement_initial_fenetre = 1),
    sorties_concurrentes = list(observation = c(2L, 5L), cellule = c(1, 1)), cellules = 2L),
    class = "contributions_exposition")
  if (identical(M$contributions, attendu)) TRUE else paste(all.equal(M$contributions, attendu), collapse = " ; ")
})
verifier("sommer_contributions() (valeurs calculées à la main) : poids 2, 0, 3 puis 0, 3, 1 des têtes B, A, C ; compléments et décomptes pesés, décomptes integer", {
  a <- list(exposition_jours = c(200, 732), exposition_centrale = c(2 * (100 / 365), 2),
            complement_initial_cellule = c(0, 0), complement_initial_fenetre = c(0, 0), evenements = c(0L, 0L),
            sorties_concurrentes = c(5L, 0L))
  b <- list(exposition_jours = c(0, 0), exposition_centrale = c(0, 0), complement_initial_cellule = c(3, 0),
            complement_initial_fenetre = c(3, 0), evenements = c(3L, 0L), sorties_concurrentes = c(1L, 0L))
  identical(sommer(M$contributions, c(2L, 0L, 3L)), a) && identical(sommer(M$contributions, c(0L, 3L, 1L)), b)
})
verifier("sommer_contributions() : poids en double, de longueur autre que la population tirée, manquant ou négatif -> erreur de programmation, non un refus", {
  err <- function(p) tryCatch({ sommer(M$contributions, p); FALSE }, refus_tablexp = function(e) FALSE,
                              error = function(e) grepl("^sommer_contributions\\(\\) : poids", conditionMessage(e)))
  all(vapply(list(c(1, 1, 1), c(1L, 1L), rep(1L, 4L), c(1L, NA, 1L), c(1L, -1L, 1L)), err, NA))
})
verifier("unite_tiree (valeur écrite à la main) : tete si id_tete est déclaré, avec ou sans id_contrat, contrat sinon, sous les lignes et sous les stocks", {
  u <- function(r, ...) tablexp:::deduire_recette(r[!(names(r) %in% c(...))])$unite_tiree
  identical(c(u(ROLES), u(ROLES, "id_contrat"), u(ROLES, "id_tete"), u(ROLES, "id_tete", "id_contrat"),
              u(ROLES_ST), u(ROLES_ST, "id_contrat"), u(ROLES_ST, "id_tete")),
            c("tete", "tete", "contrat", "contrat", "tete", "tete", "contrat"))
})
verifier("seam « cellules » : aucune contribution rendue, même demandée ; autres éléments identical()", {
  r <- c(age = "a", evenements = "d", exposition_centrale = "e")
  obs <- data.frame(age = c(60, 61), evenements = c(1, 0), exposition_centrale = c(10, 12))
  f <- function(...) tablexp:::calculer_exposition(obs, tablexp:::valeurs_parametres_donnees(VD, PER, 0), character(0),
                                                   tablexp:::deduire_recette(r),
                                                   tablexp:::resoudre_convention("dernier_anniversaire", NA_character_), FALSE, NULL, ...)
  identical(f(contributions = TRUE), f()) && is.null(f(contributions = TRUE)$contributions)
})

# --- jeux simulés ---------------------------------------------------------------------

LOI <- local({
  gm <- tablexp:::table_gompertz_makeham(2e-3, 2.5e-5, 1.1, 0:120)
  ra <- tablexp:::table_constante(0.08, 0:120, "rachat constant 8 %")
  list(deces = list(table = gm, facteurs = c(H = 1, F = 0.6)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
})
PF <- list(mode = "uniforme_multi", n = 400, proportion_hommes = 0.5, age_min = 40, age_max = 85,
           origine = D("2010-01-01"), loi_contrats = c(0.4, 0.3, 0.3))
sans_attribut <- function(d) { attr(d, "simulation") <- NULL; d }
# Numéros de contrat permutés et lignes mélangées : les lignes d'une tête, et
# ses contrats rangés par numéro, ne se suivent pas.
melanger <- function(d) sous("ordre", {
  k <- max(d$id_contrat)
  d$id_contrat <- sample.int(k)[d$id_contrat]
  d <- d[sample.int(nrow(d)), ]
  rownames(d) <- NULL
  d
})
JEU_1 <- melanger(sans_attribut(simuler_portefeuille(LOI, c(PF[c("n", "proportion_hommes", "age_min", "age_max", "origine")],
                                                             mode = "uniforme"), PER, GRAINES_CONTRIBUTIONS[["un_contrat"]])))
JEU_M <- melanger(sans_attribut(simuler_portefeuille(LOI, PF, PER, GRAINES_CONTRIBUTIONS[["multi"]])))
STOCKS <- local({
  st <- melanger(sans_attribut(simuler_portefeuille(LOI, PF, PER, GRAINES_CONTRIBUTIONS[["multi"]],
                                                    forme = list(nom = "stocks_successifs", inventaires = GRILLE))))
  # Tête 0, première des identifiants : décès avant le premier inventaire, donc
  # sans fenêtre, dans les deux modes d'entrée.
  rbind(st, data.frame(id_contrat = 0L, id_tete = 0L, type_ligne = "evenement", date_inventaire = D(NA), sexe = "H",
                       date_naissance = D("1950-01-01"), date_sortie = D("2014-06-01"), cause_sortie = "deces",
                       stringsAsFactors = FALSE))
})
CAS <- list(
  un_contrat = list(JEU_1, ROLES, plan_c()),
  lignes = list(JEU_M, ROLES, plan_c()),
  lignes_par_annee = list(JEU_M, ROLES, plan_c(par_annee = TRUE)),
  lignes_rachat = list(JEU_M, ROLES, plan_c(RA)),
  lignes_sans_tete = list(JEU_M, ROLES[names(ROLES) != "id_tete"], plan_c(RA)),
  stocks_milieu = list(STOCKS, ROLES_ST, plan_c(entree = "milieu")),
  stocks_premier = list(STOCKS, ROLES_ST, plan_c(entree = "premier_inventaire")),
  stocks_rachat = list(STOCKS, ROLES_ST, plan_c(RA, entree = "milieu")),
  stocks_sans_tete = list(STOCKS, ROLES_ST[names(ROLES_ST) != "id_tete"], plan_c(RA, entree = "milieu")))
X <- lapply(CAS, function(k) do.call(contribuer, k))

# Observations du seam, relues hors du moteur : identifiant de la tête (du
# contrat à défaut) de chacune, et présence dans la période. Sous les stocks :
# observations de l'étape donnees qui ont une fenêtre (classe HF jamais, classe
# ES sous « milieu » seulement), une par réunion si les contrats sont réunis.
identifiants <- function(nom) {
  x <- X[[nom]]; o <- x$observations
  id <- if (nom %in% c("lignes_rachat", "stocks_rachat")) o$id_tete else o$unite
  if (!startsWith(nom, "stocks")) {
    a <- pmax(as.numeric(o$debut), as.numeric(PER$debut)); s <- as.numeric(o$fin); b <- as.numeric(PER$fin) + 1
    s[is.na(s)] <- Inf
    contribue <- a < pmin(s, b) | (s >= as.numeric(PER$debut) & s < b)
    return(list(tetes = unique(id), tirees = unique(id)[unique(id) %in% id[contribue]]))
  }
  id <- unique(id[o$classe %in% c("P0", "E", if (nom != "stocks_premier") "ES")])
  list(tetes = id, tirees = id)
}
# Poids d'un tirage avec remise de n unités.
tirage <- function(n) sous("poids", tabulate(sample.int(n, n, replace = TRUE), n))
# Base où chaque unité tirée est écrite autant de fois que son poids, sous des
# identifiants neufs ; les unités hors de la population n'y sont pas.
dupliquer <- function(d, colonne, ids, poids) {
  k <- lapply(seq_len(max(poids)), function(j) {
    e <- d[d[[colonne]] %in% ids[poids >= j], ]
    e$id_contrat <- paste(e$id_contrat, j, sep = "-"); e$id_tete <- paste(e$id_tete, j, sep = "-")
    e
  })
  do.call(rbind, k)
}
cle <- function(t) do.call(paste, c(unname(lapply(t[intersect(c("sexe", "age", "annee"), names(t))], as.character)), sep = "|"))

for (nom in names(CAS)) {
  x <- X[[nom]]; cn <- x$contributions; id <- identifiants(nom)
  verifier(sprintf("%s (identité exacte) : contributions sans poids, puis à poids tous égaux à 1, identical() aux colonnes de la construction, décomptes integer compris", nom), {
    colonnes <- as.list(x$table)[!(names(x$table) %in% c("sexe", "age", "annee"))]
    is.integer(colonnes$evenements) && sum(colonnes$evenements) > 20L && is.integer(colonnes$sorties_concurrentes) &&
      identical(sommer(cn), colonnes) && identical(sommer(cn, rep(1L, length(cn$unites))), colonnes)
  })
  verifier(sprintf("%s (identité exacte) : sans la demande, aucun élément contributions ; avec elle, les autres éléments de l'étape sont identical()", nom), {
    identical(names(x$sans), c("parametres", "resultat", "diagnostics", "avertissements", "fenetres")) &&
      identical(names(x$avec), c(names(x$sans), "contributions")) && identical(x$avec[names(x$sans)], x$sans)
  })
  verifier(sprintf("%s : rangs de tête, un par observation, dans l'ordre de première apparition ; population tirée relue hors du moteur (valeur calculée dans le test)", nom), {
    if (!is.integer(cn$tete) || !identical(unique(cn$tete), seq_along(id$tetes))) "rangs"
    else if (length(cn$tete) != length(x$avec$fenetres$a)) "un rang par observation"
    else if (!identical(id$tetes[cn$unites], id$tirees)) "population tirée"
    else TRUE
  })
  verifier(sprintf("%s (oracle de la base dupliquée) : exposition sous les poids d'un tirage égale à celle de construire_table() sur les têtes dupliquées ; jours et décomptes exacts, années à 1e-12 près ; cellules absentes nulles", nom), {
    w <- tirage(length(cn$unites))
    k <- CAS[[nom]]
    t <- construire_table(dupliquer(k[[1L]], if (endsWith(nom, "sans_tete")) "id_contrat" else "id_tete", id$tirees, w),
                          k[[2L]], k[[3L]])$etapes$exposition$resultat$exposition
    r <- sommer(cn, w); i <- match(cle(t), cle(x$table))
    exactes <- intersect(c("exposition_jours", "evenements", "sorties_concurrentes"), names(r))
    if (anyNA(i)) "cellule de la base dupliquée absente de la construction"
    else if (max(w) < 3L || !any(w == 0L)) "poids sans portée"
    else if (any(vapply(r, function(v) any(v[-i] != 0), NA))) "cellule absente non nulle"
    else if (!identical(lapply(r[exactes], `[`, i), as.list(t[exactes]))) "jours ou décomptes"
    else {
      e <- lapply(setdiff(names(r), exactes), function(v) proche(r[[v]][i], t[[v]], rel = 1e-12, abs = 1e-15))
      if (all(vapply(e, isTRUE, NA))) TRUE else paste(unlist(e), collapse = " ; ")
    }
  })
}

verifier("rien n'est formé sans la demande : aucun appel de rangs_tetes() (trace() sur l'espace de noms installé), un seul avec la demande, sous les lignes et sous les stocks", {
  ns <- asNamespace("tablexp"); compteur <- new.env(); compteur$n <- 0L
  suppressMessages(trace("rangs_tetes", where = ns, print = FALSE,
                         tracer = bquote(assign("n", get("n", envir = .(compteur)) + 1L, envir = .(compteur)))))
  appels <- tryCatch(vapply(c("lignes", "stocks_milieu"), function(nom) {
    k <- CAS[[nom]]; pl <- k[[3L]]
    vapply(c(FALSE, TRUE), function(demande) {
      compteur$n <- 0L
      tablexp:::calculer_exposition(X[[nom]]$observations,
                                    tablexp:::valeurs_parametres_donnees(pl$transition, pl$periode, 0, pl$inventaires),
                                    pl$segmentation, tablexp:::deduire_recette(k[[2L]]), X[[nom]]$avec$parametres$convention,
                                    FALSE, pl$etapes$exposition$entree_entre_inventaires, contributions = demande)
      compteur$n
    }, 0L)
  }, c(0L, 0L)), finally = suppressMessages(untrace("rangs_tetes", where = ns)))
  if (identical(unname(appels), matrix(c(0L, 1L, 0L, 1L), 2L))) TRUE else paste(appels, collapse = " ")
})
verifier("jeux mélangés : observations d'une même tête non contiguës sous l'unité contrat, lignes et stocks ; têtes à plusieurs observations sous l'unité tête", {
  suites <- function(nom) length(rle(X[[nom]]$contributions$tete)$lengths) > max(X[[nom]]$contributions$tete)
  suites("lignes_rachat") && suites("stocks_rachat") && !suites("lignes") && anyDuplicated(X$lignes$contributions$tete) > 0L &&
    anyDuplicated(X$stocks_milieu$contributions$tete) > 0L
})

# --- lignes sans effet, ordre des têtes -----------------------------------------------

verifier("lignes hors de la période (identité exacte) : une tête de plus, première ligne reçue, et une ligne de plus d'une tête observée ne changent ni la population tirée, ni la somme sous les mêmes poids", {
  hors <- function(tete, contrat, naissance)
    data.frame(id_contrat = contrat, id_tete = tete, sexe = "H", date_naissance = naissance, date_entree = D("2012-01-01"),
               date_sortie = D("2013-01-01"), cause_sortie = "rachat", stringsAsFactors = FALSE)
  # Homme observé dont aucun contrat ne commence avant 2014.
  j <- JEU_M[JEU_M$sexe == "H" & !(JEU_M$id_tete %in% JEU_M$id_tete[JEU_M$date_entree < D("2014-01-01")]), ][1L, ]
  plus <- rbind(hors(9999L, 9999L, D("1950-01-01")), JEU_M, hors(j$id_tete, 9998L, j$date_naissance))
  ok <- vapply(list(VD, RA), function(tr) {
    y <- contribuer(plus, ROLES, plan_c(tr)); x <- X[[if (identical(tr, VD)) "lignes" else "lignes_rachat"]]
    w <- tirage(length(x$contributions$unites))
    nrow(y$observations) == nrow(x$observations) + 2L && y$contributions$unites[1L] > 1L &&
      identical(length(y$contributions$unites), length(x$contributions$unites)) && identical(y$table, x$table) &&
      identical(sommer(y$contributions, w), sommer(x$contributions, w))
  }, NA)
  if (all(ok)) TRUE else paste(ok, collapse = " ")
})
verifier("lignes permutées : sous les lignes, têtes dans l'ordre de première apparition des lignes reçues, donc somme différente sous les mêmes poids ; sous les stocks (tri par identifiant), contributions identical()", {
  permuter <- function(d) sous("ordre_2", d[sample.int(nrow(d)), ])
  jm <- permuter(JEU_M); st <- permuter(STOCKS)
  l <- contribuer(jm, ROLES, plan_c()); s <- contribuer(st, ROLES_ST, plan_c(entree = "milieu"))
  sr <- contribuer(st, ROLES_ST, plan_c(RA, entree = "milieu"))
  n <- length(l$contributions$unites); w <- tirage(n)
  o <- X$stocks_milieu$observations
  if (!identical(unique(l$observations$unite), unique(jm$id_tete))) "ordre de première apparition sous les lignes"
  else if (!identical(n, length(X$lignes$contributions$unites))) "taille de la population"
  else if (identical(sommer(l$contributions, w)$evenements, sommer(X$lignes$contributions, w)$evenements)) "somme inchangée"
  else if (is.unsorted(o$unite)) "observations des stocks non triées par identifiant de tête"
  else if (!identical(s$contributions, X$stocks_milieu$contributions)) "stocks, unité tête"
  else identical(sr$contributions, X$stocks_rachat$contributions)
})
verifier("ligne hors de la période d'une tête observée, reçue avant les autres têtes : sous les lignes, même table et même population, mais rang des têtes changé, donc 2 puis 0 décès sous les poids 2 et 0 (valeurs calculées à la main) ; sous les stocks, contributions identical()", {
  l <- function(id, tete, e, s, cause)
    data.frame(id_contrat = id, id_tete = tete, sexe = "H", date_naissance = D("1960-01-01"), date_entree = D(e),
               date_sortie = D(s), cause_sortie = cause, stringsAsFactors = FALSE)
  base <- rbind(l(1L, "A", "2014-01-01", "2015-06-01", "deces"), l(2L, "B", "2015-01-01", NA, "en_cours"))
  x <- contribuer(base, ROLES, PLAN_MAIN)
  y <- contribuer(rbind(l(3L, "B", "2010-01-01", "2011-01-01", "rachat"), base), ROLES, PLAN_MAIN)
  deces <- function(z) sum(sommer(z$contributions, c(2L, 0L))$evenements)
  # Contrat clos avant le premier inventaire, premier des identifiants, de la dernière tête.
  j <- STOCKS[STOCKS$id_tete == max(STOCKS$id_tete), ][1L, ]
  j$id_contrat <- -1L; j$type_ligne <- "evenement"; j$date_inventaire <- D(NA)
  j$date_sortie <- D("2014-06-01"); j$cause_sortie <- "rachat"
  stocks <- vapply(c("stocks_milieu", "stocks_premier", "stocks_rachat"), function(nom)
    identical(contribuer(rbind(j, STOCKS), ROLES_ST, CAS[[nom]][[3L]])$contributions, X[[nom]]$contributions), NA)
  identical(y$table, x$table) && identical(y$contributions$unites, x$contributions$unites) &&
    identical(c(deces(x), deces(y)), c(2L, 0L)) && all(stocks)
})
