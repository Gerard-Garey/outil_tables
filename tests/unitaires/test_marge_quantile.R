# -----------------------------------------------------------------------------
#  tests/unitaires/test_marge_quantile.R : marge par quantile du bootstrap par
#  têtes, valeur intensite_quantile de l'échelle de l'étape marge (issue #531 ;
#  E2.16 ; ADR 0024 et 0028, annotations du 28/12/2026 ; spécification
#  d'actuary-approfondi,
#  docs/recherche/2026-12-28-b76-specification-531-648-actuary.md, § 8, critères 2 à
#  14 ; textes : docs/recherche/2026-12-28-b76-textes-marge-quantile-actuary.md)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test : valeurs
#  écrites à la main (textes, refus, bornes) ; formules recalculées dans le test
#  (rente par cumprod(1 - q), quantile(type = 7), facteur par uniroot()) ; résultat
#  exact sous le SMR sans fermeture (k = theta*_(j) / theta^) ; identité exacte.
#  Le critère 1 (plans sans la marge par quantile) est tenu par test_marge.R et par
#  test_reproductibilite.R.
#  Graines (plage 22550000 à 22559999 de B76) : 22554900 (jeu), 22554901 (graine des
#  plans), 22554902 (réplications imposées).
# -----------------------------------------------------------------------------

D <- as.Date
VIDE <- D(character(0))
GRAINES_MARGE_QUANTILE <- c(jeu = 22554900L, plan = 22554901L, repliques = 22554902L)
G <- GRAINES_MARGE_QUANTILE[["plan"]]
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], collapse = " ; ") }
modifier <- function(l, ...) { v <- list(...); for (n in names(v)) l[n] <- list(v[[n]]); l }
proche <- function(a, b, tol = 1e-12) length(a) == length(b) && all(abs(a - b) <= tol * abs(b))
est <- function(r, motif, fragments = character(0), module = "fermeture") inherits(r, "refus_tablexp") &&
  identical(c(r$module, r$motif), c(module, motif)) && all(vapply(fragments, grepl, NA, conditionMessage(r), fixed = TRUE))

# --- jeu et plans ------------------------------------------------------------------------

PER <- list(debut = D("2015-01-01"), fin = D("2018-12-31"))
ROLES <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
           date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
JEU <- simuler_portefeuille(
  list(deces = list(table = tablexp:::table_gompertz_makeham(2e-3, 2.5e-5, 1.1, 0:120), facteurs = c(H = 1, F = 0.6)),
       rachat = list(table = tablexp:::table_constante(0.08, 0:120, "rachat constant 8 %"), facteurs = c(H = 1, F = 1))),
  list(mode = "uniforme", n = 2000, proportion_hommes = 0.5, age_min = 50, age_max = 85, origine = D("2010-01-01")),
  PER, GRAINES_MARGE_QUANTILE[["jeu"]])
TR <- list(tr = table_reference(data.frame(age = rep(0:120, 2L), sexe = rep(c("H", "F"), each = 121L),
                                           qx = pmin(1, rep(c(0.8, 0.5), each = 121L) * 1.2e-4 * 1.09^rep(0:120, 2L)),
                                           stringsAsFactors = FALSE), nom = "référence de test", statut = "importee",
                                source = "test"))
SMR <- list(methode = "smr", table_reference = "tr", plage_ages = c(55, 88), niveau = 0.95)
DG <- list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = c("H", "F"), cle_segment = character(0),
           age_raccordement = c(86, 84), age_fin_table = c(115, 115), provenance_age_fin_table = c("test", "test"),
           age_min_ajustement = c(70, 70), age_max_ajustement = c(86, 86), ages_sensibilite = c(60, 85), taux_techniques = 0,
           convention_paiement = "a_echoir", variantes_age_fin_table = numeric(0), variante_methode = "aucune")
MQ <- list(echelle = "intensite_quantile", cle_sexe = c("H", "F"), cle_segment = character(0), quantile_niveau = c(0.95, 0.9),
           quantile_risque = "longevite", quantile_age = 65, quantile_duree = numeric(0), quantile_taux = 0.02,
           provenance_facteur = c("choix H", "choix F"), taux_techniques = c(0, 0.02), convention_paiement = "a_echoir")
mq <- function(...) modifier(MQ, ...)
plan_q <- function(marge = MQ, ..., replications = 200, niveau = 0.9, usage = character(0), segmentation = "sexe", suite = list()) {
  incertitude <- if (!is.null(replications)) list(incertitude = list(replications = replications, niveau = niveau))
  c(list(transition = list(depart = "vivant", arrivee = "deces"), periode = PER, delai_declaration = 0, segmentation = segmentation),
    if (!is.null(replications)) list(graine = G),
    list(validite_usage = list(date_certification = VIDE, echeance_validite = VIDE, usage_declare = usage),
         etapes = c(list(donnees = list(exclusions = character(0)), exposition = list(convention = "plus_fine", par_annee = FALSE)),
                    list(...), incertitude, if (!is.null(marge)) list(marge = marge), suite)))
}
tables_de <- function(plan) if ("positionnement" %in% names(plan$etapes)) TR
construire <- function(plan, d = JEU) construire_table(d, ROLES, plan, tables_reference = tables_de(plan))
FICHE <- construire(plan_q(marge = NULL, positionnement = SMR, replications = NULL))$fiche
# Refus de construire_table() si rejouer_fiche(), sur la fiche au plan remplacé, rend le même ; NULL sinon.
refus_double <- function(plan, d = JEU) {
  # Autre jeu, ou plan sans table de référence : fiche du même plan sans incertitude ni marge.
  f <- if (identical(d, JEU) && "positionnement" %in% names(plan$etapes)) FICHE else {
    reduit <- plan; reduit$graine <- NULL
    reduit$etapes <- plan$etapes[!(names(plan$etapes) %in% c("incertitude", "marge"))]
    construire(reduit, d)$fiche
  }
  f$plan <- plan
  a <- refus_de(construire(plan, d)); b <- refus_de(rejouer_fiche(d, f, tables_reference = tables_de(plan)))
  if (is.null(a) || !identical(a[c("module", "motif", "message", "details")], b[c("module", "motif", "message", "details")])) NULL else a
}
# État de la construction juste après l'étape incertitude, matrice des
# réplications comprise.
apres_incertitude <- function(plan, d = JEU) {
  en <- tablexp:::controler_entrees(d, ROLES, plan, NULL, tables_de(plan))
  etat <- c(list(donnees = d, roles = ROLES, plan = en$plan, entrees = en, ponderation_x = NULL), tablexp:::etat_vide())
  noms <- names(en$plan$etapes)
  Reduce(function(e, nom) tablexp:::executer_etape(nom, e), noms[noms != "marge"], etat)
}
# calculer_marge() sur la table `table`, la matrice `Q` et son bilan ; `m` : paramètres de l'étape.
marger <- function(table, Q, m = MQ, refusees = 0L, usage = character(0), critere = NULL)
  do.call(tablexp:::calculer_marge, c(list(table), m[setdiff(names(m), "facteur")],
    list(facteur = NULL, usage_declare = usage, critere_lissage = critere, repliques = Q,
         bilan = tablexp:::bilan_replications(ncol(Q) + refusees, refusees, 0.9))))
marger_etat <- function(e, m = MQ, ...) marger(e$table_x, e$repliques, m, e$etapes$incertitude$resultat$replications$refusees, ...)
# Rente recalculée sans le moteur, par cumprod(1 - q) ; R1 : terme du dernier âge à valeur compris.
rente <- function(q, a0, x, i, convention = "a_echoir", n = Inf) {
  p <- c(1, cumprod(1 - q[(x - a0 + 1):length(q)])); k <- seq_along(p) - 1
  sum((p * (1 + i)^-k)[if (convention == "a_echoir") k < n else k >= 1 & k <= n])
}

# --- A. réplications imposées : formules -----------------------------------------------------

# Deux tables non fermées, âges 60 à 90 ; 300 réplications, forme et niveau aléatoires.
A <- 60:90
Q0 <- list(F = -expm1(-3e-5 * 1.1^A), H = -expm1(-5e-5 * 1.1^A))
T2 <- list(cles = c("transition", "sexe"),
           valeurs = data.frame(transition = "vivant_decede", sexe = rep(c("F", "H"), each = length(A)), age = rep(A, 2L),
                                qx = c(Q0$F, Q0$H), intensite = -log1p(-c(Q0$F, Q0$H)), etat = "estimee", stringsAsFactors = FALSE))
R2 <- tablexp:::sous_graine(GRAINES_MARGE_QUANTILE[["repliques"]], vapply(1:300, function(b)
  -expm1(log1p(-T2$valeurs$qx) * exp(rep(stats::rnorm(2L, 0, 0.1), each = length(A)) + rep(stats::rnorm(2L, 0, 0.01), each = length(A)) *
                                       (T2$valeurs$age - 75))), numeric(2L * length(A))))
verifier("facteur, grandeurs et erreurs Monte-Carlo (formules recalculées dans le test ; critère 2) : quantile(type = 7) des rentes, G(q') = quantile à 1e-12, facteur et erreur de uniroot(), écart type, masse unilatérale ; deux tables, deux risques, rente viagère et temporaire, à échoir et échue ; colonnes de resultat$quantile dans l'ordre de l'ADR 0024", {
  cas <- function(risque, duree, convention) {
    r <- marger(T2, R2, mq(quantile_risque = risque, quantile_duree = duree, convention_paiement = convention), refusees = 20L)$resultat
    u <- r$quantile; n <- if (length(duree)) duree else Inf
    ok <- vapply(1:2, function(s) {
      l <- which(T2$valeurs$sexe == c("F", "H")[s]); p <- c(0.9, 0.95)[s]; pi <- if (risque == "longevite") p else 1 - p
      g <- apply(R2[l, ], 2L, rente, 60, 65, 0.02, convention, n); q <- T2$valeurs$qx[l]
      apres <- function(k) rente(1 - (1 - q)^k, 60, 65, 0.02, convention, n)
      solution <- function(cible) exp(stats::uniroot(function(t) apres(exp(t)) - cible, c(-2, 2), tol = 1e-15)$root)
      d <- sqrt(p * (1 - p) / 300); b <- stats::quantile(g, c(pi, pi - d, pi + d), type = 7, names = FALSE)
      tous(list(avant = proche(u$grandeur_avant[s], apres(1)), type = proche(u$ecart_type_grandeur[s], stats::sd(g), 1e-10),
                cible = proche(u$grandeur_quantile[s], b[1L]), apres = proche(u$grandeur_apres[s], b[1L]),
                recalcul = proche(rente(r$valeurs_marge$qx_apres[l], 60, 65, 0.02, convention, n), b[1L]),
                emc = proche(u$emc_grandeur[s], (b[3L] - b[2L]) / 2, 1e-9), k = proche(u$facteur_marge[s], solution(b[1L]), 1e-10),
                emc_k = proche(u$emc_facteur[s], abs(solution(b[3L]) - solution(b[2L])) / 2, 1e-8),
                masse = proche(c(u$masse_min[s], u$masse_max[s]), p * (300 / 320) + c(0, 20 / 320), 1e-14)))
    }, NA)
    all(ok) && identical(u$facteur_marge, r$tables$facteur_marge) &&
      identical(names(u), c("transition", "sexe", "quantile_niveau", "quantile_risque", "quantile_age", "quantile_duree", "quantile_taux",
                            "convention_paiement", "replications_utiles", "grandeur_avant", "ecart_type_grandeur", "grandeur_quantile",
                            "emc_grandeur", "grandeur_apres", "facteur_marge", "emc_facteur", "masse_min", "masse_max")) &&
      identical(list(u$sexe, u$quantile_niveau, u$quantile_age, u$quantile_duree, u$replications_utiles),
                list(c("F", "H"), c(0.9, 0.95), c(65, 65), rep(if (length(duree)) duree else NA_real_, 2L), c(300L, 300L)))
  }
  tous(list(longevite = cas("longevite", numeric(0), "a_echoir"), deces = cas("deces", numeric(0), "a_echoir"),
            temporaire = cas("longevite", 10, "a_echoir"), echue = cas("deces", 10, "echu")))
})
verifier("k = 1 exactement (identité exacte ; critère 11) : quantile égal à la rente de la table avant marge -> facteur 1 au bit, table copiée, sens neutre, avertissement marge_usage_best_estimate émis sous le best estimate, sur toutes les tables ; aucun sens contraire", {
  # 401 réplications, p = 0,95 : le quantile est la 381e valeur (rang entier), 21e en intensité.
  e <- exp(0.001 * (seq_len(401L) - 21L)); Q <- vapply(e, function(k) if (k == 1) T2$valeurs$qx else -expm1(k * log1p(-T2$valeurs$qx)), T2$valeurs$qx)
  m <- mq(quantile_niveau = c(0.95, 0.95)); r <- marger(T2, Q, m, usage = "best_estimate"); s <- marger(T2, Q, m)
  a <- r$avertissements
  tous(list(facteur = identical(r$resultat$tables$facteur_marge, c(1, 1)), copie = identical(r$resultat$valeurs_marge$qx_apres, T2$valeurs$qx),
            sens = identical(r$resultat$tables$sens, c("neutre", "neutre")), avertissement = identical(a$code, "marge_usage_best_estimate") && identical(a$nombre, 2L),
            sans_usage = nrow(s$avertissements) == 0L && identical(s$resultat, r$resultat)))
})
verifier("niveau croissant (critère 6) : rente après marge croissante sous le risque de longévité, décroissante sous le risque de décès", {
  g <- function(risque) vapply(c(0.55, 0.75, 0.9, 0.95), function(p)
    marger(T2, R2, mq(quantile_niveau = c(p, p), quantile_risque = risque))$resultat$quantile$grandeur_apres, numeric(2L))
  all(apply(g("longevite"), 1L, diff) > 0) && all(apply(g("deces"), 1L, diff) < 0)
})
verifier("taux 0, rente viagère (critère 7) : même facteur à échoir et échue, à 1e-12", {
  k <- function(convention) marger(T2, R2, mq(quantile_taux = 0, convention_paiement = convention))$resultat$quantile$facteur_marge
  proche(k("echu"), k("a_echoir"))
})
verifier("ordre des désignateurs inversé (identité exacte ; critère 8) : mêmes valeurs pour chaque table", {
  inverse <- mq(cle_sexe = c("F", "H"), quantile_niveau = c(0.9, 0.95), provenance_facteur = c("choix F", "choix H"))
  identical(marger(T2, R2, inverse)$resultat, marger(T2, R2)$resultat)
})
verifier("facteur contre le risque déclaré (texte visé par actuary-approfondi et regulatory-approfondi, 28/12/2026, 2.6) : réplications décalées d'un quart en intensité -> avertissement marge_quantile_sens_contraire, tables nommées, sous les deux risques ; ni plancher ni refus", {
  decale <- function(d, risque) marger(T2, -expm1(d * log1p(-R2)), mq(quantile_risque = risque, quantile_niveau = c(0.6, 0.6)))
  a <- decale(1.25, "longevite"); b <- decale(0.75, "deces")
  texte <- paste0("Table(s) sexe = « F » ; sexe = « H » : le facteur calculé va à l'encontre du risque déclaré ; la marge diminue la rente ",
                  "déclarée sous le risque de longévité, ou l'augmente sous le risque de décès. Au moins la moitié des réplications donnent une ",
                  "rente plus petite (longévité) ou plus grande (décès) que la table estimée : les réplications sont décalées ou, pour un niveau ",
                  "proche de 50 %, l'erreur Monte-Carlo suffit à l'expliquer. Aucun plancher n'est appliqué.")
  ok <- function(r) identical(r$avertissements$code, "marge_quantile_sens_contraire") && identical(r$avertissements$nombre, 2L) &&
    identical(r$avertissements$message, texte)
  tous(list(longevite = ok(a) && all(a$resultat$tables$facteur_marge > 1), deces = ok(b) && all(b$resultat$tables$facteur_marge < 1),
            sens = nrow(decale(0.75, "longevite")$avertissements) == 0L && nrow(decale(1.25, "deces")$avertissements) == 0L))
})
verifier("refus à l'exécution, appel direct : rente temporaire tronquée par la fin de la table non fermée, à un terme près selon la convention ; troncature lue dans la table et dans les réplications (q = 1 au dernier âge des unes seulement) ; q_x = 1 à l'âge de la rente et réplications au-dessous de 1 -> facteur introuvable", {
  r <- function(...) refus_de(marger(T2, R2, mq(...)))
  hors <- function(x) est(x, "marge_quantile_grandeur_hors_table", c("table sexe = « F »", "n'est pas fermée et s'arrête à 90 ans"))
  # Âge 65, dernier 90 : l_91 est le dernier terme lu, k = 26.
  T1 <- T2; T1$valeurs$qx[T1$valeurs$age == 90] <- 1
  R1 <- R2; R1[T2$valeurs$age == 90, ] <- 1
  T65 <- T2; T65$valeurs$qx[T65$valeurs$age == 65] <- 1
  tous(list(echoir = is.null(r(quantile_duree = 27)) && hors(r(quantile_duree = 28)),
            echu = is.null(r(quantile_duree = 26, convention_paiement = "echu")) && hors(r(quantile_duree = 27, convention_paiement = "echu")),
            repliques = hors(refus_de(marger(T1, R2, mq(quantile_duree = 28)))),
            table = hors(refus_de(marger(T2, R1, mq(quantile_duree = 28)))),
            introuvable = est(refus_de(marger(T65, R2)), "marge_quantile_facteur_introuvable", c("sexe = « F »", "exp(−32) et exp(32)"))))
})
verifier("intervalle de recherche du facteur : solution au-delà de exp(1) trouvée (réplications à cinq fois l'intensité, exact) ; erreur Monte-Carlo du facteur NA si une borne de l'erreur est hors d'atteinte", {
  e <- 5 * exp(0.001 * (seq_len(401L) - 21L)); Q <- vapply(e, function(k) -expm1(k * log1p(-T2$valeurs$qx)), T2$valeurs$qx)
  loin <- marger(T2, Q, mq(quantile_niveau = c(0.95, 0.95)))$resultat$quantile
  # q = 1 à 80 ans dans la table : la rente y est bornée ; les réplications les plus hautes la dépassent.
  t <- T2; t$valeurs$qx[t$valeurs$age == 80] <- 1
  plafond <- rente(c(rep(0, 20L), 1), 60, 65, 0.02)
  bas <- -expm1(2 * log1p(-t$valeurs$qx)); haut <- rep(0, length(bas))
  Q2 <- cbind(matrix(bas, length(bas), 370L), matrix(haut, length(bas), 20L))
  Q2[, 1:185] <- -expm1(3 * log1p(-t$valeurs$qx))
  u <- marger(t, Q2, mq(quantile_niveau = c(0.94, 0.94)))$resultat$quantile
  tous(list(loin = proche(loin$facteur_marge, c(5, 5), 1e-11), na = all(is.na(u$emc_facteur)) && proche(u$facteur_marge, c(2, 2), 1e-11) &&
              all(u$grandeur_quantile < plafond)))
})

# Réplications 1 à n portées à `valeur` aux âges `ages`, les deux tables au niveau 0,95.
# `table` : table avant marge.
sature <- function(ages, valeur, n, ..., table = T2) {
  Q <- R2; for (i in seq_along(ages)) Q[T2$valeurs$age == ages[i], seq_len(n)] <- rep_len(valeur, length(ages))[i]
  tryCatch(marger(table, Q, mq(quantile_niveau = c(0.95, 0.95), ...))$resultat$quantile, refus_tablexp = identity)
}
verifier("rente à une limite qu'aucun facteur n'atteint (avis d'actuary-approfondi, 29/12/2026) : q = 1 à l'âge de la rente dans 30 réplications sur 300, risque de décès, à échoir et échue, ou q = 0 aux cinq âges lus, risque de longévité, à échoir et en continu -> marge_quantile_facteur_introuvable ; q = 1 dans 13 réplications : facteur inchangé (résolu par uniroot() à 1e-10), son erreur Monte-Carlo NA, celle de la rente finie ; même refus à 1e-14 près d'une limite, et quand la table porte q = 1 (longévité) ou q = 0 (décès) à un âge lu ; table et quantile à la même limite : facteur 1 exactement ; seuil de 1e-12 encadré : facteur 1e-10 rendu, 1e-11 refusé", {
  avec <- function(ages, q) { t <- T2; t$valeurs$qx[t$valeurs$age %in% ages] <- q; t }
  introuvable <- function(r) est(r, "marge_quantile_facteur_introuvable", "autrement que par arrondi")
  # Réplications 1 à 30 à kappa fois l'intensité de la table : solution exacte k = kappa,
  # à 3e-12 (kappa = 1e-10) ou 3e-13 (1e-11) de la limite, en valeur relative.
  presque_limite <- function(kappa) {
    Q <- R2; Q[, 1:30] <- -expm1(kappa * log1p(-T2$valeurs$qx))
    tryCatch(marger(T2, Q, mq(quantile_niveau = c(0.95, 0.95), quantile_duree = 5))$resultat$quantile, refus_tablexp = identity)
  }
  # q = 1 à 61 ans partout, q = 0 à 60 ans dans 30 réplications : rente à 60 ans, au plus 1 + v.
  Q61 <- R2; Q61[T2$valeurs$age == 61, ] <- 1; Q61[T2$valeurs$age == 60, 1:30] <- 0
  table_un <- refus_de(marger(avec(60:61, c(0.001, 1)), Q61, mq(quantile_niveau = c(0.95, 0.95), quantile_age = 60)))
  u <- sature(65, 1, 13L, quantile_risque = "deces")
  k <- vapply(1:2, function(s) {
    l <- which(T2$valeurs$sexe == c("F", "H")[s]); q <- T2$valeurs$qx[l]
    exp(stats::uniroot(function(t) rente(1 - (1 - q)^exp(t), 60, 65, 0.02) - u$grandeur_quantile[s], c(-2, 2), tol = 1e-15)$root)
  }, 0)
  tous(list(deces = introuvable(sature(65, 1, 30L, quantile_risque = "deces")),
            deces_echu = introuvable(sature(65, 1, 30L, quantile_risque = "deces", convention_paiement = "echu")),
            longevite = introuvable(sature(65:69, 0, 30L, quantile_duree = 5)),
            longevite_continu = introuvable(sature(65:69, 0, 30L, quantile_duree = 5, convention_paiement = "continu")),
            presque = introuvable(sature(65, 1 - 1e-14, 30L, quantile_risque = "deces")),
            seuil_admis = proche(presque_limite(1e-10)$facteur_marge, c(1e-10, 1e-10), 1e-3),
            seuil_refus = introuvable(presque_limite(1e-11)),
            table_un = introuvable(table_un),
            table_zero = introuvable(sature(65:66, c(0, 1), 30L, quantile_risque = "deces", table = avec(65, 0))),
            exception = identical(sature(65:69, 0, 30L, quantile_duree = 5, table = avec(65:69, 0))$facteur_marge, c(1, 1)),
            facteur = proche(u$facteur_marge, k, 1e-10) && all(u$facteur_marge > 1 & u$facteur_marge < 1.3),
            emc = all(is.na(u$emc_facteur)) && all(is.finite(u$emc_grandeur) & u$emc_grandeur > 0)))
})

# --- B. SMR sans fermeture : résultats exacts -----------------------------------------------------

E1 <- apres_incertitude(plan_q(positionnement = SMR, replications = 401, niveau = 0.95))
E0 <- apres_incertitude(plan_q(positionnement = SMR, replications = 400, niveau = 0.95))
# theta*_b / theta^, trié, par table : rapport des intensités, le même à tous les âges.
rapports <- function(e) lapply(c(F = "F", H = "H"), function(s) {
  l <- match(s, e$table_x$valeurs$sexe); sort(log1p(-e$repliques[l, ]) / log1p(-e$table_x$valeurs$qx[l]))
})
facteurs <- function(e, p, risque, ...) marger_etat(e, mq(quantile_niveau = c(p, p), quantile_risque = risque, ...))$resultat$quantile$facteur_marge
verifier("SMR, 401 réplications (résultat exact ; critère 3) : aux niveaux 0,90, 0,95 et 0,975, sous les deux risques, facteur égal à theta*_(j) / theta^ à 1e-12, j = 41, 21 et 11 (longévité), 361, 381 et 391 (décès)", {
  r <- rapports(E1); rang <- list("0.9" = 41L, "0.95" = 21L, "0.975" = 11L)
  ok <- vapply(names(rang), function(p) {
    j <- rang[[p]]
    proche(facteurs(E1, as.numeric(p), "longevite"), vapply(r, `[`, 0, j)) &&
      proche(facteurs(E1, as.numeric(p), "deces"), vapply(r, `[`, 0, 402L - j))
  }, NA)
  identical(ncol(E1$repliques), 401L) && all(ok)
})
verifier("SMR, 401 réplications, niveau 0,975 (résultat exact ; critère 4) : table après marge égale, âge par âge, à la borne à 95 % de l'étape incertitude, inférieure en longévité, supérieure en décès, à 1e-12", {
  v <- E1$etapes$incertitude$resultat$valeurs
  q <- function(risque) marger_etat(E1, mq(quantile_niveau = c(0.975, 0.975), quantile_risque = risque))$resultat$valeurs_marge$qx_apres
  proche(q("longevite"), v$borne_inf) && proche(q("deces"), v$borne_sup)
})
verifier("SMR, 400 réplications, niveau 0,975, rang non entier (critère 5) : facteur strictement entre les deux rapports voisins", {
  r <- rapports(E0); l <- facteurs(E0, 0.975, "longevite"); d <- facteurs(E0, 0.975, "deces")
  # (400 - 1) 0,025 = 9,975 : rangs 10 et 11 ; 390 et 391 du côté du décès.
  entre <- function(k, j) all(vapply(1:2, function(s) k[s] > r[[s]][j] && k[s] < r[[s]][j + 1L], NA))
  entre(l, 10L) && entre(d, 390L)
})

# --- C. constructions entières ----------------------------------------------------------------------

PF <- plan_q(marge = mq(quantile_niveau = c(0.95, 0.9)), positionnement = SMR, fermeture = DG, usage = c("best_estimate", "tarification"))
XF <- construire(PF)
# Chemins de `x` dont le nom est `repliques`, ou qui portent au moins `n` valeurs numériques.
porteurs <- function(x, n, chemin = "") {
  d <- unlist(lapply(seq_along(x), function(i) {
    nom <- paste0(chemin, "/", if (is.null(names(x))) i else names(x)[i]); e <- x[[i]]
    c(if (identical(names(x)[i], "repliques")) nom, if (is.list(e)) porteurs(e, n, nom) else if (is.numeric(e) && length(e) >= n) nom)
  }))
  if (is.null(d)) character(0) else d
}
verifier("matrice des réplications hors de l'objet et de la fiche (identité exacte ; critère 9) : etapes$incertitude identique avec et sans la marge par quantile, par construire_table() et par rejouer_fiche() sur la fiche relue de ses octets ; aucun élément de l'objet, de la fiche ni du rejeu nommé repliques ou de la taille de la matrice (témoin : objet où elle est posée) ; rejeu identique hors execution", {
  sans <- construire(modifier(PF, etapes = PF$etapes[names(PF$etapes) != "marge"]))
  y <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(XF$fiche)), tables_reference = TR)$construction
  n <- nrow(XF$table$valeurs) * XF$etapes$incertitude$resultat$replications$utiles
  hors <- function(x) x[names(x) != "execution"]
  temoin <- XF; temoin$etapes$marge$resultat$cache <- matrix(0, nrow(XF$table$valeurs), n / nrow(XF$table$valeurs))
  nomme <- XF; nomme$etapes$incertitude["repliques"] <- list(NULL)
  tous(list(incertitude = identical(XF$etapes$incertitude, sans$etapes$incertitude), rejeu = identical(hors(unclass(y)), hors(unclass(XF))),
            objet = !length(porteurs(unclass(XF), n)), fiche = !length(porteurs(unclass(XF$fiche), n)), rejoue = !length(porteurs(unclass(y), n)),
            temoin = identical(porteurs(unclass(temoin), n), "/etapes/marge/resultat/cache") &&
              identical(porteurs(unclass(nomme), n), "/etapes/incertitude/repliques")))
})
verifier("table finale et paramètres (valeurs écrites à la main) : x$table après marge = appliquer_marge(q, k, intensite), élément marge sous l'échelle intensite_quantile, sans colonne de plus ; dans parametres, les cinq paramètres remplacent facteur ; règles ; resultat à cinq éléments ; clé naturelle de quantile", {
  m <- XF$etapes$marge; t <- XF$table; k <- t$marge$facteur_marge
  q <- m$resultat$valeurs_marge$qx_avant; kk <- k[match(t$valeurs$sexe, t$marge$sexe)]
  attendu <- ifelse(q == 1, 1, -expm1(kk * log1p(-q)))
  tous(list(table = identical(t$valeurs$qx, attendu) && identical(k, m$resultat$quantile$facteur_marge),
            element = identical(names(t$marge), c("transition", "sexe", tablexp:::COLONNES_ELEMENT_MARGE)) &&
              identical(t$marge$echelle, rep("intensite_quantile", 2L)) && all(is.na(t$marge$regle_plafonnement)),
            parametres = identical(names(m$parametres), c(names(MQ), "regles")) && identical(m$parametres[names(MQ)], MQ),
            regles = identical(m$parametres$regles$regle, c("echelle_intensite_quantile", "un_conserve", "copie_facteur_un_quantile")),
            resultat = identical(names(m$resultat), c("tables", "valeurs_marge", "facteurs", "statuts", "quantile")),
            cle = identical(tablexp:::cle_naturelle_marge("quantile", t$cles), c("transition", "sexe"))))
})
verifier("textes de l'objet (littéraux visés le 28/12/2026 : 2.4, 2.5, 2.7, 2.8) : avertissements marge_usage_best_estimate (parenthèse et phrase propres à la marge par quantile) et marge_quantile_zone_fermee, dénombrés par tables ; statut du facteur, avec et sans complément LAML ; statut de la table après marge, dans les statuts et dans table/sorties ; textes d'actuary-approfondi du 29/12/2026 : qx_avant, facteurs_esperances_ecarts, cinq statuts propres, complément de table/sorties", {
  a <- XF$avertissements[XF$avertissements$etape == "marge", ]; s <- XF$etapes$marge$resultat$statuts; k <- XF$table$marge$facteur_marge
  st <- function(x, g) x$statut[x$grandeur == g]
  virgule <- function(v) { t <- vapply(c("%.15g", "%.16g", "%.17g"), sprintf, "", v); sub(".", ",", t[as.numeric(t) == v][1L], fixed = TRUE) }
  usage <- sprintf(paste0("Marge non neutre (forme : quantile de l'incertitude d'estimation, sur la rente déclarée, risque de longévité ; paramètre : ",
                          "niveau 0,9, facteur calculé %s (table sexe = « F »), niveau 0,95, facteur calculé %s (table sexe = « H »)) et usage déclaré ",
                          "comprenant le best estimate. "), virgule(k[1L]), virgule(k[2L]))
  zone <- paste0("Marge par quantile calée sur une rente qui lit la zone fermée : le quantile ne tient compte ni du choix de la loi de fermeture, ni ",
                 "de celui de ses âges et de ses paramètres déclarés. Constat de simulation, sous une loi vraie connue : pour certaines des ",
                 "combinaisons essayées de loi de fermeture, de risque et de rente, une marge au niveau de 95 % n'a pas couvert la vraie valeur ",
                 "de la rente dans bien plus de 5 % des portefeuilles.")
  facteur <- function(duree, convention, risque) paste0(
    "k, facteur calculé par l'outil : il multiplie l'intensité de la table de sorte que la rente déclarée (âge 65, durée ", duree,
    ", taux 0,02, convention de paiement ", convention, ") atteigne, après marge, son quantile de niveau p sous le risque de longévité, 1 − p ",
    "sous le risque de décès, dans les réplications utiles du bootstrap par têtes (contrats à défaut) ; p est le niveau déclaré de la table, ",
    "le risque déclaré est : ", risque, ". La rente ainsi atteinte est une borne percentile unilatérale. Statut asymptotique quand le nombre ",
    "d'unités tirées croît, à méthode, plage et paramètre de lissage fixés ; calculé par simulation, erreur Monte-Carlo restituée à part ; ",
    "niveau non garanti. Le quantile n'est calé que pour cette rente et pour cette table : en général, il ne se transpose ni à une autre ",
    "rente, ni âge par âge, ni à l'ensemble des tables. Il est conditionnel à l'acceptation du plan, aux exclusions et aux contrôles des ",
    "données ; il suppose les unités tirées (têtes, contrats à défaut) indépendantes et la censure non informative. Il ne couvre pas : le ",
    "biais de lissage ; l'écart de forme du positionnement et l'erreur de la table de référence ; le choix de la loi de fermeture, de ses ",
    "âges et de ses paramètres déclarés ; l'écart entre le portefeuille observé et les engagements auxquels la table s'applique ; ",
    "l'évolution future des taux ; les fluctuations futures des décès. Ce facteur n'est ni la marge de risque, ni un choc du capital de ",
    "solvabilité requis. Sens neutre : facteur égal à 1, table inchangée ; la marge par quantile reste non neutre au sens d'E2.16.")
  laml <- paste0(" Paramètre de lissage rechoisi à chaque réplication : aucun résultat asymptotique n'est invoqué, et la couverture de la marge ",
                 "n'a pas été mesurée sous ce réglage.")
  table <- paste0("transformation déterministe de la table avant marge par un facteur calculé, lui-même affecté d'une erreur Monte-Carlo ; ce ",
                  "n'est ni une estimation de la loi de la transition, ni, en général, une borne des q_x âge par âge")
  avant <- paste0("copie de la table avant marge (table finale que rendrait le même plan sans l'étape marge) ; recopie exacte ; son statut ",
                  "(étape productrice, fermeture ; sous la voie A, table unique construite par l'outil par combinaison des tables finales par ",
                  "sexe) est repris dans table/sorties, à la suite du statut de la table après marge, ou seul si tous les facteurs calculés ",
                  "valent exactement 1 ; sur la population regroupée (voie B), ce statut est celui de l'étape productrice et de la fermeture, la ",
                  "population regroupée étant décrite par le statut « table » de etapes/table_unique/parametres")
  effet <- paste0("calcul déterministe à partir des q_x avant et après marge (somme finie, facteur_rente()) : à ces q_x donnés, résultat exact ",
                  "en arithmétique exacte, approximation numérique en double précision ; grandeurs avant marge : statut de qx_avant ; grandeurs ",
                  "après marge : statut de qx_apres (transformation par un facteur calculé, non estimation) ; seule la rente déclarée pour le ",
                  "calage est amenée à son quantile : en général, les autres facteurs de rente et les espérances de vie après marge n'atteignent ",
                  "pas le leur ; écarts (après − avant) et rapports (après / avant, NA si l'avant vaut 0) : effet de la marge par quantile sur ",
                  "la table avant marge, non estimation d'un effet ; aucun intervalle ; l'erreur Monte-Carlo du facteur se transmet aux ",
                  "grandeurs après marge, aux écarts et aux rapports, et n'est restituée que pour la rente de calage ",
                  "(etapes/marge/resultat/quantile) ; convention continu et e̊_x : force constante sur chaque âge entier, hypothèse et non ",
                  "estimation")
  propres <- paste0("quantile de type 7 de la rente déclarée entre les U réplications utiles, au niveau p (risque de longévité) ou 1 − p (risque ",
                    "de décès) : cible du calage, que grandeur_apres atteint aux arrondis près ; même statut que le facteur (facteur_marge) | ",
                    "écart type (diviseur U − 1) de la rente déclarée entre les U réplications utiles : erreur type d'estimation de la rente avant ",
                    "marge ; même statut que le facteur (facteur_marge) ; son erreur Monte-Carlo n'est pas restituée ; la marge ne s'en déduit pas ",
                    "| erreur Monte-Carlo, due au nombre de réplications, du quantile Q(r) de la rente, r = p ou 1 − p : [Q(r + d) − Q(r − d)] / ",
                    "2, d = racine de p (1 − p) / U ; asymptotique quand U croît ; distincte de l'erreur d'estimation | erreur Monte-Carlo du ",
                    "facteur : demi-écart entre les facteurs calés sur Q(r + d) et sur Q(r − d) ; asymptotique quand U croît ; distincte de ",
                    "l'erreur d'estimation ; NA si l'un de ces deux facteurs n'existe pas, faute de solution entre exp(−32) et exp(32) : l'erreur ",
                    "n'est alors pas calculée, elle n'est pas nulle | masse_min et masse_max : part de la loi bootstrap, réplications refusées ",
                    "comprises, où la rente déclarée ne dépasse pas son quantile (risque de longévité) ou ne lui est pas inférieure (risque de ",
                    "décès) : de p (1 − f) à p (1 − f) + f, f part des réplications refusées. Encadrement où la part des réplications utiles est ",
                    "prise égale à p : à l'erreur Monte-Carlo du quantile près, et hors du cas où des rentes se répètent ; f y est estimée")
  complement <- paste0(" ; à facteur donné, résultat exact en arithmétique exacte, approximation numérique en double précision ; statut du facteur : ",
                       "etapes/marge/resultat/statuts ; aucun intervalle sur q'_x ; la colonne etat dit d'où vient la valeur avant marge (estimée, ",
                       "remplacée, extrapolée, fin de table)")
  dec <- function(n, critere) st(marger(T2, R2, mq(quantile_risque = "deces", quantile_duree = n, convention_paiement = "echu"),
                                        critere = critere)$resultat$statuts, "facteur_marge")
  # Phrase de la directive (M1270) : citation contrôlée par M16 de test_marge.R.
  tous(list(directive = grepl(" Directive 2009/138/CE, article 77, paragraphe 2, premier alinéa : « La meilleure estimation ", a$message[1L], fixed = TRUE),
            codes = identical(a$code, c("marge_usage_best_estimate", "marge_quantile_zone_fermee")) && identical(a$nombre, c(2L, 2L)),
            usage = startsWith(a$message[1L], usage) &&
              grepl(" L'outil ne calcule pas la marge de risque, et la marge par quantile n'en tient pas lieu. L'outil ne juge pas si", a$message[1L], fixed = TRUE),
            zone = identical(a$message[2L], zone), facteur = identical(st(s, "facteur_marge"), facteur("viagère", "a_echoir", "longévité")),
            laml = identical(dec(20, "laml"), paste0(facteur("20 ans", "echu", "décès"), laml)),
            declare = identical(dec(1, "declare"), facteur("1 an", "echu", "décès")), table = identical(st(s, "qx_apres"), table),
            avant = identical(st(s, "qx_avant"), avant), effet = identical(st(s, "facteurs_esperances_ecarts"), effet),
            grandeurs = identical(s$grandeur, c("facteur_marge", "qx_avant", "qx_apres", "facteurs_esperances_ecarts", "convention_r1",
                                                "grandeur_quantile", "ecart_type_grandeur", "emc_grandeur", "emc_facteur", "masse_quantile")) &&
              !anyNA(match(setdiff(names(XF$etapes$marge$resultat$quantile)[11:18], c("grandeur_apres", "masse_min", "masse_max")), s$grandeur)),
            propres = identical(paste(s$statut[6:10], collapse = " | "), propres),
            r1 = identical(st(s, "convention_r1"), st(tablexp:::texte_moteur(tablexp:::STATUTS_MARGE), "convention_r1")),
            sorties = grepl(paste0(table, complement, " ; statut de la table avant marge : "), XF$table$sorties$statut[1L], fixed = TRUE) && !grepl("convention de l'utilisateur", XF$table$sorties$statut[1L], fixed = TRUE)))
})
verifier("complément LAML d'une construction entière : critère de lissage du plan transmis à l'étape marge", {
  e <- function(critere) list(brut = list(estimateurs = "poisson", niveau = 0.95),
    lissage = c(list(methode = "wh_poisson", plage_ages = c(55, 80), ordre_difference = 2, critere_lissage = critere, niveau = 0.95),
                if (critere == "laml") list(intervalle_lissage = c(1, 1e8)) else list(parametre_lissage = 100)))
  s <- vapply(c("laml", "declare"), function(cr) {
    st <- construire(do.call(plan_q, e(cr)))$etapes$marge$resultat$statuts
    grepl("Paramètre de lissage rechoisi à chaque réplication", st$statut[st$grandeur == "facteur_marge"], fixed = TRUE)
  }, NA)
  identical(unname(s), c(TRUE, FALSE))
})
verifier("marge_quantile_zone_fermee, âges lus par la rente (bornes écrites à la main ; critère 14) : raccordements à 84 (F) et 86 (H), rente à 65 ans ; à échoir, 20 termes lisent jusqu'à 83 ans -> aucun avertissement, 21 -> une table, 23 -> deux ; échue, 19, 20 et 22 ; viagère : deux tables ; échue d'un terme, l'âge de la rente lui-même : 83 ans -> aucune, 84 -> une, 86 -> deux", {
  e <- apres_incertitude(PF)
  n <- function(duree, convention, age = 65) {
    a <- marger_etat(e, mq(quantile_duree = duree, convention_paiement = convention, quantile_age = age))$avertissements
    k <- a$nombre[a$code == "marge_quantile_zone_fermee"]; if (length(k)) k else 0L
  }
  identical(c(n(20, "a_echoir"), n(21, "a_echoir"), n(23, "a_echoir"), n(19, "echu"), n(20, "echu"), n(22, "echu"),
              n(19, "continu"), n(20, "continu"), n(numeric(0), "a_echoir"),
              n(1, "echu", 83), n(1, "echu", 84), n(1, "echu", 86)), c(0L, 1L, 2L, 0L, 1L, 2L, 0L, 1L, 2L, 0L, 1L, 2L))
})
verifier("table finale à une seule ligne (SMR, plage de 79 à 79 ans, hommes seuls, sans fermeture) : construction menée à terme ; rente échue d'un terme, fonction affine de q : table après marge au niveau 0,95 égale à la borne inférieure de l'étape incertitude au niveau 0,9, à 1e-10", {
  m <- mq(cle_sexe = "H", quantile_niveau = 0.95, provenance_facteur = "choix", quantile_age = 79, convention_paiement = "echu")
  d <- JEU[JEU$sexe == "H", ]; rownames(d) <- NULL
  x <- construire(plan_q(marge = m, positionnement = modifier(SMR, plage_ages = c(79, 79))), d)
  v <- x$etapes$incertitude$resultat$valeurs; u <- x$etapes$marge$resultat$quantile
  tous(list(lignes = nrow(x$table$valeurs) == 1L && nrow(u) == 1L, sens = u$facteur_marge < 1,
            table = proche(x$table$valeurs$qx, 1 - (1 - v$qx)^u$facteur_marge),
            borne = proche(x$table$valeurs$qx, v$borne_inf, 1e-10)))
})

# --- D. refus : construction et rejeu (critère 10) ---------------------------------------------

rq <- function(...) refus_double(plan_q(marge = mq(...), positionnement = SMR))
verifier("refus au plan (valeurs écrites à la main ; construction et rejeu) : étape incertitude absente ; niveau à 0,5, à 1, NA, integer ; risque inconnu, double, NA, nommé ; âge négatif, non entier, double ; durée nulle, non entière, double ; taux négatif, infini, double, nommé ; niveau de longueur différente du nombre de tables, provenance absente ; facteur présent, paramètre absent ; quantile_niveau sous l'échelle intensite", {
  grandeur <- function(...) est(rq(...), "marge_quantile_grandeur_invalide", c("quantile_age", "quantile_duree", "quantile_taux"))
  niveau <- function(v) est(rq(quantile_niveau = v), "marge_quantile_niveau_invalide", c("quantile_risque", "0,5 et 1"))
  risque <- function(v) est(rq(quantile_risque = v), "marge_quantile_risque_invalide", "« longevite », « deces »")
  absent <- plan_q(marge = MQ[names(MQ) != "quantile_taux"], positionnement = SMR)
  declaree <- c(MQ[setdiff(names(MQ), grep("^quantile_", names(MQ), value = TRUE))], list(facteur = c(1, 1)))
  tous(list(
    incertitude = est(refus_double(plan_q(positionnement = SMR, replications = NULL)), "marge_quantile_sans_incertitude", "l'étape incertitude doit figurer au plan", "construire_table"),
    niveau = all(vapply(list(c(0.5, 0.9), c(0.9, 1), c(NA, 0.9), c(1L, 1L), c(a = 0.9, b = 0.9)), niveau, NA)),
    risque = all(vapply(list("vie", c("longevite", "deces"), NA_character_, c(a = "longevite")), risque, NA)),
    age = grandeur(quantile_age = -1) && grandeur(quantile_age = 65.5) && grandeur(quantile_age = c(65, 66)),
    duree = grandeur(quantile_duree = 0) && grandeur(quantile_duree = 1.5) && grandeur(quantile_duree = c(1, 2)),
    taux = grandeur(quantile_taux = -0.01) && grandeur(quantile_taux = Inf) && grandeur(quantile_taux = c(0, 0.02)) && grandeur(quantile_taux = c(a = 0.02)),
    longueur = est(rq(quantile_niveau = 0.9), "marge_tables_invalides", c("cle_segment, quantile_niveau, provenance_facteur", "« quantile_niveau » doit(vent)")),
    provenance = est(rq(provenance_facteur = c("a", " ")), "marge_provenance_absente"),
    provenance_type = est(rq(provenance_facteur = 1), "marge_provenance_absente", "position 1, 2"),
    facteur = est(rq(facteur = c(1, 1)), "parametre_inattendu", "« facteur » sans objet sous echelle = « intensite_quantile »", "construire_table"),
    absent = est(refus_double(absent), "parametre_manquant", "« quantile_taux »", "construire_table"),
    autre_echelle = est(refus_double(plan_q(marge = modifier(declaree, echelle = "intensite", quantile_taux = 0.02), positionnement = SMR)), "parametre_inattendu", "« quantile_taux »", "construire_table")))
})
verifier("refus à l'exécution, après le bootstrap (construction et rejeu) : âge de la rente absent de la table ; rente temporaire au-delà d'une table non fermée ; un terme à échoir, sans dispersion ; un seul âge et peu de décès, plus d'un quart des réplications refusées ; table unique en l_x arrondi à effectif minime, q_x = 0 à tous les âges lus -> facteur introuvable ; rente à une limite, par une table arrondie à 140 têtes (longévité) ou par wh_poisson au dernier âge d'une plage presque vide (décès) -> facteur introuvable ; à 100 têtes, facteur 1 exactement", {
  hommes <- JEU[JEU$sexe == "H", ]; rownames(hommes) <- NULL
  rare <- plan_q(marge = mq(cle_sexe = "H", quantile_niveau = 0.95, provenance_facteur = "choix", quantile_age = 84),
                 positionnement = modifier(SMR, plage_ages = c(84, 84)))
  unique_ <- plan_q(marge = mq(cle_sexe = character(0), quantile_niveau = 0.95, provenance_facteur = "choix", quantile_risque = "deces",
                                quantile_age = 79), positionnement = SMR,
                    table_unique = list(voie = "combinaison_lx", cle_segment = character(0), poids_hommes = 0.6, provenance_poids_hommes = "test",
                                        age_depart = 55, effectif_depart = 2, arrondi = "unite", effet_structure = "aucune"))
  # Même table unique, risque de longévité, deux termes : q_x = 0 aux âges lus dans plus de 5 % des réplications.
  arrondie <- function(effectif, duree) modifier(unique_, etapes = modifier(unique_$etapes,
    table_unique = modifier(unique_$etapes$table_unique, effectif_depart = effectif),
    marge = modifier(unique_$etapes$marge, quantile_risque = "longevite", quantile_age = 55, quantile_duree = duree)))
  # Deux hommes de 87 à 88 ans, seuls au dernier âge de la plage ; un décès : intensité lissée très grande à 88 ans dans
  # les réplications qui le tirent plusieurs fois.
  jeunes <- hommes[as.numeric(D("2015-01-01") - hommes$date_naissance) / 365.25 < 82, ]
  deux <- jeunes[c(1L, 1L), ]
  deux$id_tete <- max(JEU$id_tete) + 1:2; deux$id_contrat <- max(JEU$id_contrat) + 1:2
  deux$date_naissance <- D(c("1928-01-01", "1928-01-01")); deux$date_entree <- D(c("2015-06-01", "2015-06-01"))
  deux$date_sortie <- D(c("2016-01-04", NA)); deux$cause_sortie <- c("deces", "en_cours")
  presque_vide <- rbind(jeunes, deux); rownames(presque_vide) <- NULL
  lissee <- plan_q(marge = mq(cle_sexe = "H", quantile_niveau = 0.95, provenance_facteur = "choix", quantile_risque = "deces", quantile_age = 88),
                   brut = list(estimateurs = "poisson", niveau = 0.95),
                   lissage = list(methode = "wh_poisson", plage_ages = c(55, 88), ordre_difference = 2, critere_lissage = "declare",
                                  niveau = 0.95, parametre_lissage = 0.01))
  tous(list(sature_longevite = est(refus_double(arrondie(140, 2)), "marge_quantile_facteur_introuvable", "unique (sans segmentation)"),
            un = identical(construire(arrondie(100, 5))$table$marge$facteur_marge, 1),
            sature_deces = est(refus_double(lissee, presque_vide), "marge_quantile_facteur_introuvable", "sexe = « H »"),
            age = est(rq(quantile_age = 30), "marge_quantile_grandeur_hors_table", "(quantile_age, 30) n'est pas dans la table sexe = « F », dont les âges vont de 55 à 88"),
            au_dela = est(rq(quantile_age = 89), "marge_quantile_grandeur_hors_table"),
            tronquee = est(rq(quantile_duree = 30), "marge_quantile_grandeur_hors_table", "n'est pas fermée et s'arrête à 88 ans"),
            dispersion = est(rq(quantile_duree = 1), "marge_quantile_sans_dispersion", "table sexe = « F »"),
            intervalle = est(refus_double(rare, hommes), "marge_quantile_sans_intervalle", "réplications sur 200 refusées"),
            introuvable = est(refus_double(unique_), "marge_quantile_facteur_introuvable", "unique (sans segmentation)")))
})
verifier("messages de refus d'actuary-approfondi (29/12/2026, en entier) : facteur introuvable, rentes sans dispersion ; sous la marge par quantile seulement, tables sans niveau déclaré et provenance du niveau, du risque et de la rente ; dispersion d'arrondi des rentes, non nulle et inférieure à 1e-12 en valeur relative -> sans dispersion ; étape marge sans table construite", {
  introuvable <- paste0("Marge par quantile : aucun facteur compris entre exp(−32) et exp(32) n'amène, autrement que par arrondi, la rente déclarée de ",
                        "la table %s à son quantile dans les réplications. Cela se produit quand des q_x valent 0 ou 1, dans la table ou dans les ",
                        "réplications, à des âges que lit cette rente : le facteur multiplie l'intensité, il ne change pas un q_x de la table égal à 0 ",
                        "ou à 1. Déclarer une autre rente (quantile_age, quantile_duree), ou revoir la plage d'âges, la fermeture ou l'arrondi de la ",
                        "table. Déclarer un facteur lèverait le refus, sans changer ces q_x.")
  dispersion <- paste0("Marge par quantile : la rente déclarée de la table %s a la même valeur dans toutes les réplications utiles, à 1e-12 près en ",
                       "valeur relative : elles n'y mesurent aucune incertitude d'estimation, et son quantile ne définit pas de marge. Déclarer une ",
                       "autre rente (quantile_age, quantile_duree).")
  T65 <- T2; T65$valeurs$qx[T65$valeurs$age == 65] <- 1
  # Réplications à 1,5e-13 près de la table, en valeur relative : rentes voisines, non toutes égales.
  E <- vapply(1:300, function(b) T2$valeurs$qx * (1 + (b - 150) * 1e-15), T2$valeurs$qx)
  g <- apply(E[T2$valeurs$sexe == "F", ], 2L, rente, 60, 65, 0.02)
  message_de <- function(r) if (is.null(r)) "" else conditionMessage(r)
  discordantes <- function(m) message_de(refus_de(do.call(tablexp:::calculer_marge, c(list(T2), m, list(usage_declare = character(0))))))
  F_ <- modifier(MQ[setdiff(names(MQ), grep("^quantile_", names(MQ), value = TRUE))], echelle = "intensite", facteur = c(1, 1), cle_sexe = c("H", "X"))
  tous(list(
    introuvable = identical(message_de(refus_de(marger(T65, R2))), sprintf(introuvable, "sexe = « F »")),
    dispersion = max(g) > min(g) && identical(message_de(refus_de(marger(T2, E))), sprintf(dispersion, "sexe = « F »")),
    niveau = grepl("; table(s) de x$table sans niveau déclaré : sexe = « F » ; table(s) déclarée(s) absente(s) de x$table : sexe = « X ».",
                   message_de(refus_de(marger(T2, R2, mq(cle_sexe = c("H", "X"))))), fixed = TRUE),
    facteur = grepl("; table(s) de x$table sans facteur : sexe = « F » ;", discordantes(c(F_, list(repliques = NULL))), fixed = TRUE),
    provenance = startsWith(message_de(rq(provenance_facteur = c("a", " "))),
                            "Marge : la provenance du niveau, du risque et de la rente déclarés (provenance_facteur) est un texte libre obligatoire,"),
    provenance_facteur = startsWith(message_de(refus_double(plan_q(marge = modifier(F_, cle_sexe = c("H", "F"), provenance_facteur = c("a", " ")), positionnement = SMR))),
                                    "Marge : la provenance du facteur (provenance_facteur) est un texte libre obligatoire, une par table"),
    sans_table = est(refus_double(plan_q(marge = modifier(F_, cle_sexe = c("H", "F")), replications = NULL)), "marge_sans_table_finale", module = "construire_table") &&
      identical(message_de(refus_double(plan_q(marge = modifier(F_, cle_sexe = c("H", "F")), replications = NULL))),
                paste0("L'étape marge transforme la table finale de la construction (x$table) par un facteur déclaré ou calculé : une étape qui ",
                       "produit la table construite (lissage ou positionnement) doit figurer au plan, avant elle."))))
})
verifier("statuts des étapes suivantes (textes d'actuary-approfondi, 29/12/2026) : sous la marge par quantile, coherence_regularite et comparaison disent la table après marge une transformation par un facteur calculé ; sous l'échelle intensite, constantes inchangées (identité exacte)", {
  suite <- list(coherence_regularite = list(tables_reference = character(0), plage_ages = c(55, 88), ordres = 1, ordre_variable = "sexe",
                                            ordre_superieur = "H", ordre_inferieur = "F"),
                comparaison = list(comparaison = "c1", cle_sexe = "H", cle_segment = character(0), nature = "rente_viagere", domaine = "tarif",
                                   table = "tr", sexe_table = "H", decalages = "aucun", cellules_tarif = "ages", ages_tarif = 60, taux_tarif = 0.02,
                                   cellules_provisions = "aucune", convention_paiement = "a_echoir", durees = numeric(0),
                                   methode_fermeture_comparaison = "aucune"))
  declaree <- modifier(MQ[setdiff(names(MQ), grep("^quantile_", names(MQ), value = TRUE))], echelle = "intensite", facteur = c(0.9, 0.9))
  lire <- function(m) {
    e <- construire(plan_q(marge = m, positionnement = SMR, suite = suite))$etapes
    st <- e$coherence_regularite$parametres$statuts
    list(coherence = st$statut[st$nature == "apres_marge"], comparaison = e$comparaison$resultat$statuts$statut)
  }
  constantes <- list(coherence = tablexp:::STATUTS_APRES_MARGE_COHERENCE$statut,
                     comparaison = rbind(tablexp:::STATUTS_COMPARAISON, tablexp:::STATUT_LECTURE_FERMEE)$statut)
  variante <- list(
    coherence = sub("un écart déclaré à l'estimation (table/marge)",
                    "la transformation de la table avant marge par un facteur calculé par table (table/marge), et non une estimation",
                    constantes$coherence, fixed = TRUE),
    comparaison = sub("sous une marge non neutre, écart déclaré à l'estimation, non estimation",
                      "sous la marge par quantile, transformation de la table avant marge par un facteur calculé, non estimation",
                      constantes$comparaison, fixed = TRUE))
  q <- lire(MQ); d <- lire(declaree)
  tous(list(declaree = identical(d, constantes), quantile = identical(q, variante),
            changes = sum(q$coherence != d$coherence) == 1L && sum(q$comparaison != d$comparaison) == 1L,
            programmation = inherits(tryCatch(tablexp:::variante_marge_quantile("a", "b", "c"), error = identity), "simpleError")))
})
verifier("nombre de réplications (bornes écrites à la main ; critère 12) : 199 refusé par l'étape incertitude, 200 admis à 0,95 ; 999 refusé et 1 000 admis à 0,99, le plus grand des niveaux ; 1 999 et 2 000 à 0,995 ; au-delà de 100 000, niveau à réduire ; construction et rejeu", {
  plan <- function(B, p) plan_q(marge = mq(quantile_niveau = p), positionnement = SMR, replications = B)
  admis <- function(B, p) is.null(refus_de(valider_plan(plan(B, p))))
  insuffisantes <- function(B, p, texte) {
    r <- refus_double(plan(B, p)); est(r, "marge_quantile_replications_insuffisantes") && identical(conditionMessage(r), texte)
  }
  texte <- function(p, B, min) sprintf("Marge par quantile : au niveau %s, %d réplications de l'étape incertitude en laissent moins de 10 au-delà du quantile : en déclarer au moins %d.", p, B, min)
  tous(list(r199 = est(refus_double(plan(199, c(0.95, 0.9))), "incertitude_replications_invalides"), r200 = admis(200, c(0.95, 0.95)),
            r999 = insuffisantes(999, c(0.6, 0.99), texte("0,99", 999L, 1000L)), r1000 = admis(1000, c(0.6, 0.99)),
            r1999 = insuffisantes(1999, c(0.995, 0.9), texte("0,995", 1999L, 2000L)), r2000 = admis(2000, c(0.995, 0.9)),
            maximum = admis(1e5, c(0.9999, 0.9)) && insuffisantes(1e5, c(0.99995, 0.9), paste(
              "Marge par quantile : le niveau déclaré demande plus de 100 000 réplications, maximum admis de l'étape incertitude, pour en laisser 10",
              "au-delà du quantile : déclarer un niveau d'au plus 0,9999."))))
})
verifier("réplications refusées, de part et d'autre du quart (chaîne de substitution ; critère 13) : 50 refus sur 200 -> marge rendue, masse de p (1 - f) à p (1 - f) + f ; 51 -> marge_quantile_sans_intervalle, texte de la spécification", {
  etape <- function(k) {
    b <- 0L
    i <- tablexp:::calculer_incertitude(T2, 200, 0.9, G, "tete", list(unites = 5L, plusieurs_observations = 0L), NULL, NULL, function(w) {
      b <<- b + 1L; if (b <= k) tablexp:::refuser("lissage", "motif_a", "refus de substitution")
      r <- T2; r$valeurs$qx <- R2[, b]; r
    }, repliques = TRUE)
    refus_ou <- function(expr) tryCatch(expr, refus_tablexp = identity)
    refus_ou(do.call(tablexp:::calculer_marge, c(list(T2), MQ, list(facteur = NULL, usage_declare = character(0), repliques = i$repliques,
                                                                    bilan = i$resultat$replications))))
  }
  a <- etape(50L); b <- etape(51L); u <- a$resultat$quantile
  tous(list(rendue = proche(u$masse_min, c(0.9, 0.95) * 0.75, 1e-14) && proche(u$masse_max, c(0.9, 0.95) * 0.75 + 0.25, 1e-14) &&
              identical(u$replications_utiles, c(150L, 150L)),
            refusee = est(b, "marge_quantile_sans_intervalle") && identical(conditionMessage(b), paste(
              "Marge par quantile : 51 réplications sur 200 refusées, plus d'un quart ; l'étape incertitude ne rend aucun intervalle et aucun",
              "quantile n'est défini. Retirer la marge par quantile, déclarer un facteur, ou revoir la plage d'âges, la méthode ou le paramètre de lissage."))))
})

# --- E. rapport figé (ADR 0012, annotation du 28/12/2026) -------------------------------------------

html <- function(x) { h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"; strsplit(h, "\n", fixed = TRUE)[[1L]] }
section_de <- function(l, id) { d <- match(sprintf("<section id=\"%s\">", id), l); l[d:(d + match("</section>", l[d:length(l)]) - 1L)] }
par <- function(t) paste0("<p>", tablexp:::echapper_html(unname(t)), "</p>")
MR <- tablexp:::MENTIONS_RAPPORT
RF <- html(XF)
verifier("rapport figé sous la marge par quantile (textes visés le 28/12/2026, littéraux) : marge_usage, règle de l'échelle, table après marge, première phrase de table_du_moment, fragment de la zone fermée ; le reste de ces deux mentions est celui des mentions existantes", {
  usage <- paste0("Marge et usage déclaré. La marge par quantile est un choix de l'utilisateur : il en déclare, dans le plan, le niveau, le ",
                  "risque et la rente de calage ; l'outil en calcule le facteur d'après les réplications du bootstrap. Elle ne tient compte que ",
                  "de l'incertitude d'estimation, conditionnellement au plan : elle n'est pas la marge de risque de Solvabilité II, que l'outil ",
                  "ne calcule pas, et le niveau déclaré n'est pas celui des provisions. L'outil ne juge pas si elle convient à l'emploi de la ",
                  "table : cette appréciation incombe à l'utilisateur de la table et, pour une table certifiée, au certificateur. L'outil ne ",
                  "rapproche la marge que de l'usage déclaré (fiche/validite_usage/usage_declare) : un avertissement de code ",
                  "marge_usage_best_estimate est inscrit si et seulement si l'usage déclaré comprend le best estimate, quel que soit le facteur ",
                  "calculé. Quand l'usage déclaré est vide (« non déclaré »), ce rapprochement n'a pas d'objet : aucun avertissement n'est ",
                  "inscrit, et son absence ne dit rien de l'emploi de la table.")
  echelle <- paste0("Échelle intensite, facteur calculé : m'_x = k m_x, soit q'_x = 1 − (1 − q_x)^k, calculé −expm1(k log1p(−q_x)). L'outil ",
                    "calcule un facteur k par table de la table finale, uniforme sur tous ses âges, zone fermée comprise, de sorte que la rente ",
                    "déclarée atteigne, après marge, son quantile dans les réplications utiles du bootstrap : au niveau déclaré p sous le risque ",
                    "de longévité, 1 − p sous le risque de décès. La rente (âge, durée, taux, convention de paiement), ses valeurs avant et après ",
                    "marge, son quantile, le facteur, l'erreur Monte-Carlo du quantile et celle du facteur sont dans ",
                    "etapes/marge/resultat/quantile ; la règle de calcul est dans etapes/marge/parametres/regles. Aucun plafonnement n'est ",
                    "nécessaire. q_x = 1 est conservé (état un_conserve) ; un q'_x égal à 1 par arrondi en double précision prend l'état ",
                    "arrondie_un et donne lieu à l'avertissement marge_qx_arrondi_un. Si le facteur calculé vaut exactement 1, la table est rendue ",
                    "à l'identique, par copie (état inchangee), et la marge par quantile reste non neutre.")
  apres <- paste0("Table après marge : les valeurs de table/valeurs sont celles de la table après la marge par quantile (table/marge : échelle, ",
                  "facteur calculé par l'outil, provenance déclarée et âges portés à 1, par table) ; le niveau, le risque et la rente déclarés ",
                  "sont dans fiche/plan/etapes/marge ; la colonne etat dit d'où vient la valeur avant marge ; table/zone_fermee décrit la ",
                  "fermeture de la table avant marge. La table avant marge et l'effet de la marge sont restitués dans la section Étape marge ",
                  "(etapes/marge).")
  moment <- paste0("Table du moment : avant marge, elle décrit la mortalité de la période d'observation déclarée (fiche/plan/periode). Elle ne ",
                   "comporte aucune évolution future de la mortalité, et la marge par quantile (table/marge) n'en représente aucune : elle ne ",
                   "tient compte que de l'incertitude d'estimation.")
  zone <- paste0("sous la marge par quantile, elles portent en plus un facteur calculé (table/marge) d'après le niveau, le risque et la rente ",
                 "déclarés (fiche/plan/etapes/marge), appliqué à l'intensité, et qui ne tient compte ni du choix de la loi de fermeture, ni de ",
                 "celui de ses âges et de ses paramètres déclarés")
  suite <- function(t) substring(t, regexpr("L'outil suppose la mortalité stable", t, fixed = TRUE))
  sm <- section_de(RF, "etape_marge"); st <- section_de(RF, "table_finale")
  zone_attendue <- sub("sous une marge non neutre, elles portent en plus le facteur de marge déclaré, appliqué selon l'échelle déclarée (table/marge)", zone,
                       MR[["zone_fermee_best_estimate_incertitude"]], fixed = TRUE)
  tous(list(etape = identical(sm[3:4], par(c(usage, echelle))), apres = sum(st == par(apres)) == 1L,
            moment = sum(st == par(paste(moment, suite(MR[["table_du_moment"]])))) == 1L,
            zone = zone_attendue != MR[["zone_fermee_best_estimate_incertitude"]] && sum(st == par(zone_attendue)) == 1L,
            absents = !any(par(MR[c("marge_usage", "marge_echelle_intensite", "table_apres_marge", "table_du_moment", "zone_fermee_best_estimate",
                                    "zone_fermee_best_estimate_incertitude")]) %in% RF)))
})
verifier("rapport figé, section etape_marge : titre propre sous la marge par quantile, dans la section et la table des matières, titre existant sous une marge déclarée et sans l'étape ; élément quantile restitué en entier, sans section de plus ; table non fermée : mention marge_r1", {
  titre <- function(l) section_de(l, "etape_marge")[2L]
  declaree <- html(construire(plan_q(marge = modifier(MQ[setdiff(names(MQ), grep("^quantile_", names(MQ), value = TRUE))], echelle = "intensite", facteur = c(0.9, 1)),
                                     positionnement = SMR, replications = NULL)))
  sans <- html(construire(plan_q(marge = NULL, positionnement = SMR, replications = NULL)))
  ouverte <- html(construire(plan_q(positionnement = SMR)))
  ancien <- "<h2>Étape marge : abattement ou majoration déclarés des taux de la table finale, effet sur les q_x, les espérances de vie résiduelles et les facteurs de rente (E2.16)</h2>"
  nouveau <- paste0("<h2>", tablexp:::echapper_html(paste0("Étape marge : marge par quantile des taux de la table finale, facteur calculé d'après les réplications du bootstrap, effet ",
                        "sur les q_x, les espérances de vie résiduelles et les facteurs de rente (E2.16)")), "</h2>")
  colonnes <- names(XF$etapes$marge$resultat$quantile); sm <- paste(section_de(RF, "etape_marge"), collapse = "\n")
  sections <- function(l) l[startsWith(l, "<section id=")]
  tous(list(titres = identical(c(titre(RF), titre(ouverte), titre(declaree), titre(sans)), c(nouveau, nouveau, ancien, ancien)),
            matieres = sum(grepl(tablexp:::echapper_html(MR[["titre_marge_quantile"]]), RF, fixed = TRUE)) == 2L,
            quantile = grepl("<code>etapes/marge/resultat/quantile</code> : data.frame ; lignes : 2", sm, fixed = TRUE) &&
              all(vapply(colonnes, grepl, NA, sm, fixed = TRUE)),
            sections = identical(sections(RF), sections(sans)),
            r1 = par(MR[["marge_r1"]]) %in% section_de(ouverte, "etape_marge") && !(par(MR[["marge_r1"]]) %in% RF)))
})
verifier("rapport figé, erreur Monte-Carlo du facteur absente (avis d'actuary-approfondi, 29/12/2026) : jeton NA écrit dans la cellule emc_facteur, ni vide, ni 0 ; statut emc_facteur, qui en dit le sens, dans la même section", {
  x <- XF; x$etapes$marge$resultat$quantile$emc_facteur <- c(NA_real_, NA_real_)
  x$fiche$empreintes$resultat <- tablexp:::empreinte_resultat(x)
  l <- section_de(html(x), "etape_marge")
  d <- grep("<code>etapes/marge/resultat/quantile</code>", l, fixed = TRUE)
  t <- l[d:length(l)]; t <- t[seq_len(match("</table>", t))]
  cellules <- function(ligne) regmatches(ligne, gregexpr("(?<=<t[dh]>)[^<]*(?=<)", ligne, perl = TRUE))[[1L]]
  entete <- cellules(t[grep("<th>emc_facteur<br>", t, fixed = TRUE)[1L]]); k <- match("emc_facteur", entete)
  lignes <- lapply(t[grepl("<td>", t, fixed = TRUE)], cellules)
  tous(list(colonne = !is.na(k), na = length(lignes) == 2L && identical(vapply(lignes, `[`, "", k), c("NA", "NA")),
            statut = any(grepl("l'erreur n'est alors pas calculée, elle n'est pas nulle", l, fixed = TRUE))))
})
