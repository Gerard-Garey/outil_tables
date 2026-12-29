# -----------------------------------------------------------------------------
#  tests/unitaires/test_marge.R : étape `marge` (abattement ou majoration
#  des taux de la table finale ; issue #530 ; ADR 0024, points 1 à 6, 9 à 11,
#  15 et 16 ; E2.16) : appliquer_marge() et l'ordre de priorité des états de
#  marge, contrôles du plan et refus nommés, troisième passage de
#  table_finale() et septième élément `marge` de x$table, contrôle propre de
#  la table après marge, effet restitué, avertissements
#  marge_usage_best_estimate et marge_qx_arrondi_un, mention fixe
#  marge_usage, section etape_marge du rapport figé, clés naturelles
#  (spécification d'actuary-approfondi, commentaire 7625841567 de #530,
#  témoins T1 à T11 ; arbitrage, commentaire 7626722408, témoins T5a à T5e ;
#  lecture de regulatory-approfondi, commentaire 7625841973, texte A) ;
#  revue finale de B59 : facteur de l'avertissement rendu sans perte
#  (M16b), comparaison d'une table après marge à âges intérieurs portés à 1
#  (M13b). Section J : mention de la zone fermée sous un usage déclaré
#  comprenant le best estimate, section table_finale (issue #541 ; ADR 0020,
#  point 11.3 ; décision B8 (a) du mainteneur, M965 ; texte de
#  regulatory-approfondi, commentaire 7679286036 de #541) : drapeau
#  fiche/validite_usage/mention_best_estimate_zone_fermee, rendu, citations
#  comparées au relevé figé (M22 à M25). Section K : nature apres_marge de
#  coherence_regularite (issue #540 ; ADR 0024, annotation du 13/12/2026
#  (cinquième) ; spécification d'actuary-approfondi, commentaire 7677419103
#  de #540, témoins T1 à T8 ; décisions B1 (a) et B2 (a), M958, M959) :
#  inversions créées et défauts levés, états mélangés par âge (M956), clés
#  naturelles CLES_NATURELLES_COHERENCE et réserve sur autres, textes visés
#  (M26 à M37) ; noms « avant marge » des natures finale et unique (M38).
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : motifs et ordre des refus, états de marge,
#    textes fixes, dénombrements ;
#  - identité exacte (identical()) : marge neutre (six éléments de x$table),
#    recalcul de x$table par table_finale(), qx_avant, invariance en l'usage
#    déclaré (T5d), rejeu, échelle qx (min(k q, 1) au bit) ;
#  - approximation numérique à tolérance déclarée : échelle intensite contre
#    1 - (1 - q)^k, e_x et facteurs contre cumprod(1 - q), à 1e-12 en
#    relatif (T6) ;
#  - citation : passages de la directive 2009/138/CE cités par
#    l'avertissement, comparés au relevé figé de la couche texte de l'extrait
#    versé docs/sources/joue_2009-12-17_L335_directive-2009-138_art76-77.pdf
#    (tests/contre_verification/releve_couche_texte_joue.csv, lu à
#    l'exécution ; #544) ; le test contrôle le SHA-256 des deux PDF versés,
#    inscrit dans le relevé (par sha256sum quand l'outil est présent, sinon
#    par sha256_r_base.R, repli en R base, une soixantaine de secondes ; l'outil
#    employé est écrit sur la sortie du fichier), et normalise les apostrophes
#    (U+2019 en U+0027, décision B5) ; le relevé est produit hors batteries par
#    tests/contre_verification/releve_couche_texte_joue.R, la couche texte
#    d'un PDF n'étant pas lisible en R de base.
#  Jeux : ceux de tests/unitaires/test_table_unique.R (agrégats écrits à la
#  main, loi de Gompertz-Makeham, table de référence écrite à la main),
#  recopiés ici ; aucune étape aléatoire. Témoins de mutation : chaque test
#  nomme la mutation qui le fait échouer (règle des témoins).
# -----------------------------------------------------------------------------

D_ <- as.Date
refus_de <- function(expr) tryCatch({ force(expr); NULL }, refus_tablexp = function(r) r)
erreur_de <- function(expr) tryCatch({ force(expr); NULL }, error = function(e) e)
controle <- function(r, motif, module = "fermeture", fragment = NULL) {
  if (is.null(r)) return("aucun refus levé")
  if (!identical(r$module, module)) return(sprintf("module « %s » (motif %s)", r$module, r$motif))
  if (!identical(r$motif, motif)) return(sprintf("motif « %s » au lieu de « %s »", r$motif, motif))
  if (!is.null(fragment) && !all(vapply(fragment, grepl, NA, conditionMessage(r), fixed = TRUE)))
    return(sprintf("message « %s »", conditionMessage(r)))
  TRUE
}
tous <- function(l) { k <- vapply(l, isTRUE, NA); if (all(k)) TRUE else paste(names(l)[!k], unlist(l[!k]), collapse = " ; ") }
modifier <- function(l, ...) { v <- list(...); for (n in names(v)) l[n] <- list(v[[n]]); l }
html <- function(x) { h <- rawToChar(ecrire_rapport(x)); Encoding(h) <- "UTF-8"; h }
esc <- function(t) gsub("\"", "&quot;", gsub(">", "&gt;", gsub("<", "&lt;", gsub("&", "&amp;", t, fixed = TRUE), fixed = TRUE), fixed = TRUE), fixed = TRUE)
# Section d'identifiant `id` du document (de son ouverture à la suivante).
section <- function(h, id) {
  d <- regexpr(sprintf("<section id=\"%s\">", id), h, fixed = TRUE)
  f <- regexpr("</section>", substring(h, d), fixed = TRUE)
  substr(h, d, d + f - 1L)
}
compter <- function(motif, texte) lengths(regmatches(texte, gregexpr(motif, texte, fixed = TRUE)))

# --- jeux et plans (ceux de test_table_unique.R) --------------------------------------

AGES <- 40:95
mu_vrai <- function(x, f) f * (2e-4 + 2.5e-5 * 1.1^x)
EC <- round(2000 * exp(-0.03 * (AGES - 40)), 3)
jeu <- function(segments = NULL) {
  j <- data.frame(sexe = rep(c("H", "F"), each = length(AGES)), age = as.double(c(AGES, AGES)),
                  exposition_centrale = c(EC, EC * 1.1), stringsAsFactors = FALSE)
  j$evenements <- round(j$exposition_centrale * mu_vrai(j$age, ifelse(j$sexe == "H", 1, 0.6)))
  j$exposition_initiale <- j$exposition_centrale + j$evenements / 2
  if (is.null(segments)) return(j)
  do.call(rbind, lapply(names(segments), function(s) {
    k <- j; k$segment <- s
    k$exposition_centrale <- k$exposition_centrale * segments[[s]]
    k$evenements <- round(k$evenements * segments[[s]])
    k$exposition_initiale <- k$exposition_centrale + k$evenements / 2
    k
  }))
}
JEU <- jeu()
JEU_S <- jeu(c(a = 1, b = 0.5))
ROLES <- c(sexe = "sexe", age = "age", evenements = "evenements", exposition_initiale = "exposition_initiale",
           exposition_centrale = "exposition_centrale")
ROLES_S <- c(ROLES, segment = "segment")
q_ref <- function(f) -expm1(-mu_vrai(0:120, f))
T_HF <- table_reference(data.frame(age = rep(0:120, 2L), sexe = rep(c("H", "F"), each = 121L),
                                   qx = c(q_ref(1.2), q_ref(0.7)), stringsAsFactors = FALSE),
                        "Gompertz-Makeham écrite à la main", "importee", "valeurs écrites dans tests/unitaires/test_marge.R")
POS <- list(methode = "smr", table_reference = "tv", plage_ages = c(40, 90), niveau = 0.95)
FERM <- list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = c("H", "F"), cle_segment = character(0),
             age_raccordement = c(86, 88), age_fin_table = c(110, 115),
             provenance_age_fin_table = c("choix de l'entreprise", "valeur de place, jeu écrit à la main"),
             age_min_ajustement = c(80, 82), age_max_ajustement = c(90, 90),
             ages_sensibilite = c(60, 85), taux_techniques = c(0, 0.02), convention_paiement = "a_echoir",
             variantes_age_fin_table = numeric(0), variante_methode = "aucune")
fe <- function(...) modifier(FERM, ...)
TU <- list(voie = "combinaison_lx", cle_segment = character(0), poids_hommes = 0.6,
           provenance_poids_hommes = "pondération de la notice de l'arrêté du 18/11/2024", age_depart = 40,
           effectif_depart = 1e5, arrondi = "aucun", effet_structure = "aucune")
# Marge : échelle qx, H neutre, F majorée de 20 % (plan de R25, ADR 0024,
# point 13.3, sur le jeu de test_table_unique.R) ; provenance accentuée.
MARGE <- list(echelle = "qx", cle_sexe = c("H", "F"), cle_segment = character(0), facteur = c(1, 1.2),
              provenance_facteur = c("table d'expérience sans marge", "majoration de prudence déclarée"),
              taux_techniques = c(0, 0.02), convention_paiement = "a_echoir")
mg <- function(...) modifier(MARGE, ...)
VIDE <- character(0)
plan_m <- function(marge = MARGE, fermeture = FERM, table_unique = NULL, pos = POS, segmentation = "sexe",
                   usage = VIDE, coherence = NULL, transition = list(depart = "vivant", arrivee = "deces")) {
  e <- list(donnees = list(exclusions = character(0)),
            exposition = list(convention = "dernier_anniversaire", par_annee = FALSE))
  if (!is.null(pos)) e$positionnement <- pos
  if (!is.null(fermeture)) e$fermeture <- fermeture
  if (!is.null(table_unique)) e$table_unique <- table_unique
  if (!is.null(marge)) e$marge <- marge
  if (!is.null(coherence)) e$coherence_regularite <- coherence
  list(transition = transition, periode = list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), delai_declaration = 0,
       segmentation = segmentation,
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)),
                             usage_declare = usage),
       etapes = e)
}
construire <- function(p, donnees = JEU, roles = ROLES)
  construire_table(donnees, roles, p, tables_reference = if (!is.null(p$etapes$positionnement)) list(tv = T_HF))
rv <- function(...) refus_de(valider_plan(plan_m(...)))
# Troisième passage relu (ADR 0024, point 3.3) : table_finale() sur les
# étapes de l'objet ; marge = NULL rend la table avant marge.
TF <- function(x, marge = x$etapes$marge$resultat) {
  e <- x$etapes
  tablexp:::table_finale(e$positionnement$resultat$table_positionnee, e$positionnement$parametres$plage_ages,
                         e$fermeture$resultat, e$donnees$parametres$transition, x$fiche$plan$segmentation,
                         combinaison = if (!is.null(e$table_unique$resultat$valeurs_combinees)) e$table_unique$resultat,
                         marge = marge)
}
am <- function(...) tablexp:::appliquer_marge(...)
E <- tablexp:::ETATS_MARGE

X0 <- construire(plan_m(marge = NULL))
XQ <- construire(plan_m(usage = c("best_estimate", "tarification")))
XI <- construire(plan_m(marge = mg(echelle = "intensite", facteur = c(0.9, 0.9), convention_paiement = "echu")))
RQ <- XQ$etapes$marge$resultat
RI <- XI$etapes$marge$resultat

# --- A. appliquer_marge() : règles et ordre de priorité des états (point 3.2) ------------

verifier("M1 (valeur calculée à la main) appliquer_marge(), ordre de priorité des états de marge : k = 1 -> inchangee à tous les âges, q = 1 et q = 0 compris, qx rendu identical() (copie, sans calcul) sous les deux échelles ; k != 1 : q = 1 -> un_conserve (q' = 1) ; q = 0 -> transformee (q' = +0, pas -0) ; échelle qx : k q >= 1 -> plafonnee (q' = 1), sinon transformee (q' = k q au bit) ; échelle intensite : q' égal à 1 en double -> arrondie_un, sinon transformee ; plafonnee n'apparaît que sous qx, arrondie_un que sous intensite (mutations : copie omise à k = 1 ; q = 1 non conservé sous qx ; q = 0 rendu -0)", {
  q <- c(0, 0.1, 0.5, 0.9, 1)
  # Sous l'échelle intensite, k = 20 sur q = 0,9 : k m = 20 ln 10 = 46,05 >=
  # 54 ln 2 (37,43) : q' arrondi à 1 ; q = 0,5 : k m = 13,9, q' < 1.
  u1q <- am(q, 1, "qx"); u1i <- am(q, 1, "intensite")
  q8 <- am(q, 0.8, "qx"); q25 <- am(q, 2.5, "qx"); i20 <- am(q, 20, "intensite"); i08 <- am(q, 0.8, "intensite")
  tous(list(
    copie = identical(u1q$qx, q) && identical(u1i$qx, q) && identical(u1q$etat, rep(E[["inchangee"]], 5L)) &&
      identical(u1i$etat, rep(E[["inchangee"]], 5L)),
    qx_08 = identical(q8$qx, c(0, 0.8 * 0.1, 0.8 * 0.5, 0.8 * 0.9, 1)) &&
      identical(q8$etat, c(rep(E[["transformee"]], 4L), E[["un_conserve"]])),
    qx_25 = identical(q25$qx, c(0, 2.5 * 0.1, 1, 1, 1)) &&
      identical(q25$etat, c(E[["transformee"]], E[["transformee"]], E[["plafonnee"]], E[["plafonnee"]], E[["un_conserve"]])),
    int_20 = identical(i20$etat, c(E[["transformee"]], E[["transformee"]], E[["transformee"]], E[["arrondie_un"]],
                                   E[["un_conserve"]])) && identical(i20$qx[4:5], c(1, 1)) && i20$qx[3] < 1,
    int_08 = identical(i08$etat, c(rep(E[["transformee"]], 4L), E[["un_conserve"]])) &&
      identical(i08$qx[2:4], -expm1(0.8 * log1p(-q[2:4]))),
    zero_positif = identical(1 / i08$qx[1L], Inf) && identical(1 / q8$qx[1L], Inf),
    vocabulaire = identical(unname(E), c("inchangee", "un_conserve", "plafonnee", "arrondie_un", "transformee"))))
})
verifier("M1 (erreur de programmation) appliquer_marge() : qx hors de [0, 1], facteur nul, non fini ou de longueur 2, échelle hors liste -> stop()", {
  tous(list(qx = !is.null(erreur_de(am(c(0.1, 1.2), 0.9, "qx"))), nul = !is.null(erreur_de(am(0.1, 0, "qx"))),
            infini = !is.null(erreur_de(am(0.1, Inf, "qx"))), deux = !is.null(erreur_de(am(0.1, c(1, 2), "qx"))),
            echelle = !is.null(erreur_de(am(0.1, 0.9, "quantile")))))
})

# --- B. plan : catalogue, paramètres et refus nommés (points 1, 2 et 11) --------------

verifier("M2 (valeur calculée à la main) catalogue : marge au rang 9 de 14 (8 de 13 avant l'étape incertitude, #643), module fermeture, fonction calculer_marge, préalables donnees et exposition, non aléatoire, table_construite NA ; douze paramètres sans recette, dans l'ordre de l'ADR 0024, point 2.1 et annotation du 28/12/2026, (a) (#531) : facteur sous les échelles qx et intensite, cinq paramètres quantile_* sous intensite_quantile, les six autres sans condition ; une ligne (recette, marge, NA) à oui sous chaque recette de la matrice", {
  et <- tablexp:::ETAPES
  k <- match("marge", et$etape)
  pm <- tablexp:::PARAMETRES_ETAPES$marge
  m <- tablexp:::MATRICE_RECETTES
  lm <- m[m$etape == "marge", , drop = FALSE]
  tous(list(rang = identical(k, 9L) && nrow(et) == 14L &&
              identical(et$etape[7:10], c("table_unique", "incertitude", "marge", "homogeneite")),
            ligne = identical(et$module[k], "fermeture") && identical(et$fonction[k], "calculer_marge") &&
              identical(et$prealable[[k]], c("donnees", "exposition")) && identical(et$aleatoire[k], FALSE) &&
              is.na(et$table_construite[k]),
            parametres = identical(pm$parametre, c("echelle", "cle_sexe", "cle_segment", "facteur", "quantile_niveau",
                                                   "quantile_risque", "quantile_age", "quantile_duree", "quantile_taux",
                                                   "provenance_facteur", "taux_techniques", "convention_paiement")) &&
              identical(pm$type, c("character", "character", "character", "double", "double", "character", "double", "double",
                                   "double", "character", "double", "character")) &&
              all(is.na(pm$recette)) && identical(pm$selon, rep(c(NA, "echelle", NA), c(3L, 6L, 3L))) &&
              identical(unclass(pm$valeurs), c(rep(list(character(0)), 3L), list(c("qx", "intensite")),
                                               rep(list("intensite_quantile"), 5L), rep(list(character(0)), 3L))),
            matrice = identical(sort(lm$recette), sort(tablexp:::CATALOGUE_RECETTES$recette)) && all(lm$admis == "oui") &&
              all(is.na(lm$estimateur))))
})
verifier("M3 T1 (valeur calculée à la main) étape marge sans paramètre -> parametre_manquant (module construire_table), le message nomme l'étape et les paramètres sans condition ; un seul paramètre absent, facteur compris -> parametre_manquant le citant (mutation : un défaut implicite)", {
  r1 <- rv(marge = list())
  r2 <- rv(marge = MARGE[setdiff(names(MARGE), "convention_paiement")])
  tous(list(vide = controle(r1, "parametre_manquant", "construire_table", c("marge", "echelle", "provenance_facteur")),
            facteur = controle(rv(marge = MARGE[names(MARGE) != "facteur"]), "parametre_manquant", "construire_table",
                               c("« facteur » sous echelle = « qx »")),
            un = controle(r2, "parametre_manquant", "construire_table", c("marge", "convention_paiement"))))
})
verifier("M4 T8 (valeur calculée à la main) refus du plan, module construire_table : étape marge sans étape productrice -> marge_sans_table_finale ; transition en_cours -> rachat (état d'arrivée autre que deces) -> marge_transition_hors_deces, levé avant les paramètres (mutation : critère de l'état de départ, celui de la fermeture)", {
  p <- plan_m(fermeture = NULL, pos = NULL)
  pr <- plan_m(fermeture = NULL, marge = mg(echelle = "faux"), transition = list(depart = "en_cours", arrivee = "rachat"))
  # Transition du catalogue injecté : état d'arrivée deces sous un état de
  # départ porté par le contrat (le critère est l'arrivée, non le porteur).
  tr <- data.frame(depart = c("vivant", "en_cours"), arrivee = c("deces", "deces"), code = c("a", "b"),
                   etat_de = c("tete", "contrat"), stringsAsFactors = FALSE)
  tous(list(sans_table = controle(refus_de(valider_plan(p)), "marge_sans_table_finale", "construire_table"),
            hors_deces = controle(refus_de(valider_plan(pr)), "marge_transition_hors_deces", "construire_table",
                                  c("rachat", "E2.16")),
            porteur = is.null(refus_de(tablexp:::controler_domaine_marge(list(depart = "en_cours", arrivee = "deces"), tr)))))
})
verifier("M5 T8 (valeur calculée à la main) refus du plan, module fermeture, dans l'ordre du point 11 : marge_echelle_invalide (quantile, deux valeurs, NA) ; marge_tables_invalides (cle_sexe d'une seule modalité pour deux facteurs, cle_sexe vide alors que sexe est une clé, cle_sexe non vide sous la table unique, table en double, modalité X, cle_segment sans rôle segment, facteur de longueur 3) ; marge_facteur_invalide (0, -1, NA, Inf, integer) ; marge_provenance_absente (blancs, NA, vide) ; marge_taux_invalides (décroissants, négatif, vide, integer) ; marge_convention_invalide (annuel) ; l'échelle est contrôlée avant les tables (mutation : ordre des contrôles)", {
  r <- function(...) rv(marge = mg(...))
  tous(list(
    echelle = controle(r(echelle = "quantile"), "marge_echelle_invalide", fragment = c("qx", "intensite")),
    echelle2 = controle(r(echelle = c("qx", "intensite")), "marge_echelle_invalide"),
    echelle_na = controle(r(echelle = NA_character_, cle_sexe = "H"), "marge_echelle_invalide"),
    longueur = controle(r(cle_sexe = "H"), "marge_tables_invalides", fragment = "facteur"),
    vide = controle(r(cle_sexe = character(0)), "marge_tables_invalides", fragment = "cle_sexe"),
    unique = controle(rv(table_unique = TU), "marge_tables_invalides", fragment = c("cle_sexe", "table_unique")),
    double = controle(r(cle_sexe = c("H", "H")), "marge_tables_invalides", fragment = "plusieurs fois"),
    modalite = controle(r(cle_sexe = c("H", "X")), "marge_tables_invalides", fragment = "X"),
    segment = controle(r(cle_segment = c("a", "b")), "marge_tables_invalides", fragment = "cle_segment"),
    trois = controle(r(facteur = c(1, 1.2, 1.3)), "marge_tables_invalides", fragment = "facteur"),
    nul = controle(r(facteur = c(1, 0)), "marge_facteur_invalide"),
    negatif = controle(r(facteur = c(-1, 1)), "marge_facteur_invalide"),
    na = controle(r(facteur = c(NA, 1)), "marge_facteur_invalide"),
    infini = controle(r(facteur = c(Inf, 1)), "marge_facteur_invalide"),
    entier = controle(r(facteur = c(1L, 2L)), "marge_facteur_invalide"),
    blancs = controle(r(provenance_facteur = c("ok", "  ")), "marge_provenance_absente", fragment = "2"),
    prov_na = controle(r(provenance_facteur = c(NA, "ok")), "marge_provenance_absente", fragment = "1"),
    prov_vide = controle(r(provenance_facteur = c("ok", "")), "marge_provenance_absente"),
    taux = controle(r(taux_techniques = c(0.02, 0)), "marge_taux_invalides"),
    taux_neg = controle(r(taux_techniques = -0.01), "marge_taux_invalides"),
    taux_vide = controle(r(taux_techniques = numeric(0)), "marge_taux_invalides"),
    taux_int = controle(r(taux_techniques = 0L), "marge_taux_invalides"),
    convention = controle(r(convention_paiement = "annuel"), "marge_convention_invalide",
                          fragment = c("a_echoir", "echu", "continu")),
    ordre = controle(r(echelle = "quantile", facteur = 0), "marge_echelle_invalide")))
})
verifier("M5 T8 (valeur calculée à la main) refus à l'exécution marge_tables_discordantes (module fermeture) : segmentation sexe et segment, tables déclarées dont une absente de x$table (segment « z ») -> le message cite la table sans facteur et la table absente ; les mêmes tables dans un autre ordre sont admises (aucune valeur étendue d'une table à l'autre ; mutation : appariement par position)", {
  fs <- fe(cle_sexe = c("H", "F", "H", "F"), cle_segment = c("a", "a", "b", "b"), age_raccordement = rep(c(86, 88), 2L),
           age_fin_table = rep(c(110, 115), 2L), provenance_age_fin_table = rep("choix de l'entreprise", 4L),
           age_min_ajustement = rep(c(80, 82), 2L), age_max_ajustement = rep(90, 4L))
  ms <- mg(cle_sexe = c("H", "F", "H", "F"), cle_segment = c("a", "a", "z", "b"), facteur = c(1, 1.1, 1.2, 1.3),
           provenance_facteur = rep("choix", 4L))
  r <- refus_de(construire(plan_m(marge = ms, fermeture = fs, segmentation = c("sexe", "segment")), JEU_S, ROLES_S))
  ok <- construire(plan_m(marge = modifier(ms, cle_segment = c("b", "a", "b", "a"), cle_sexe = c("F", "F", "H", "H")),
                          fermeture = fs, segmentation = c("sexe", "segment")), JEU_S, ROLES_S)
  tm <- ok$table$marge
  tous(list(refus = controle(r, "marge_tables_discordantes", fragment = c("« z »", "« b »")),
            ordre = identical(tm$facteur_marge[tm$sexe == "F" & tm$segment == "b"], 1) &&
              identical(tm$facteur_marge[tm$sexe == "F" & tm$segment == "a"], 1.1) &&
              identical(tm$facteur_marge[tm$sexe == "H" & tm$segment == "a"], 1.3)))
})

# --- C. x$table : septième élément, troisième passage, marge neutre (points 3 et 4) -------

verifier("M6 (identité exacte) septième élément marge : NULL sous un plan sans l'étape (nom gardé), présent sous l'étape ; huit noms dans l'ordre (le huitième, ponderation, NULL ; #632) ; recalcul identical(x$table, table_finale(…, marge = etapes$marge$resultat)) sous les deux échelles ; table_finale(…, marge = NULL) rend la table du plan sans l'étape (T7 reformulé, écart (xi)) (mutation : x$table écrit par l'étape)", {
  n8 <- c("axes", "cles", "valeurs", "sorties", "intensite_analytique", "zone_fermee", "marge", "ponderation")
  tous(list(sans = identical(names(X0$table), n8) && is.null(X0$table$marge) && is.null(X0$table$ponderation),
            avec = identical(names(XQ$table), n8) && is.data.frame(XQ$table$marge) && is.null(XQ$table$ponderation),
            recalcul_qx = identical(XQ$table, TF(XQ)), recalcul_int = identical(XI$table, TF(XI)),
            avant = identical(TF(XQ, NULL), X0$table) && identical(TF(XI, NULL), X0$table)))
})
verifier("M7 T2 (identité exacte) marge neutre (tous les facteurs à 1), échelles qx et intensite, usage best estimate : les six premiers éléments de x$table identical() à ceux du plan sans l'étape ; élément marge présent, sens neutre ; qx_apres identical() à qx_avant, états inchangee ; trois écarts (espérances abrégée et complète, facteurs) identical() à 0 ; aucun avertissement de la marge (mutation : calcul à k = 1)", {
  r <- lapply(c("qx", "intensite"), function(e)
    construire(plan_m(marge = mg(echelle = e, facteur = c(1, 1)), usage = "best_estimate")))
  ok <- function(x) {
    vm <- x$etapes$marge$resultat$valeurs_marge
    identical(x$table[1:6], X0$table[1:6]) && identical(x$table$marge$sens, c("neutre", "neutre")) &&
      identical(vm$qx_apres, vm$qx_avant) && all(vm$etat_marge == E[["inchangee"]]) &&
      identical(vm$ecart_esperance_vie_abregee, rep(0, nrow(vm))) && identical(vm$ecart_esperance_vie_complete, rep(0, nrow(vm))) &&
      identical(x$etapes$marge$resultat$facteurs$ecart, rep(0, nrow(x$etapes$marge$resultat$facteurs))) &&
      !any(x$avertissements$etape == "marge")
  }
  tous(list(qx = ok(r[[1L]]), intensite = ok(r[[2L]])))
})
verifier("M8 T3 et T4 (valeur calculée à la main) échelle qx, k = 1,2 sur F (Denuit-Goderniaux, omega 115) : âges plafonnés = âges où 1,2 q >= 1 et q < 1 dans la table avant marge, comptés et bornés dans table/marge et etapes/marge/resultat/tables ; qx = 1 et intensite Inf à ces âges et à omega seulement ; q_omega = 1 conservé (un_conserve) pour k = 0,8 et 1,2 sous les deux échelles ; etat et etat_construite recopiés ; aucun avertissement pour un âge plafonné (mutation : plafonnement omis ; q_omega rendu k)", {
  va <- X0$table$valeurs
  f <- va$sexe == "F"
  attendus <- va$age[f & 1.2 * va$qx >= 1 & va$qx < 1]
  tm <- XQ$table$marge
  v <- XQ$table$valeurs
  omega <- function(x) { w <- x$table$valeurs; w$qx[w$etat == "fin_de_table"] }
  k <- lapply(list(c("qx", 0.8), c("qx", 1.2), c("intensite", 0.8), c("intensite", 1.2)), function(a)
    construire(plan_m(marge = mg(echelle = a[1L], facteur = rep(as.numeric(a[2L]), 2L)))))
  tous(list(
    plafonnes = length(attendus) > 0L && identical(tm$ages_portes_a_un[tm$sexe == "F"], length(attendus)) &&
      identical(tm$age_min_porte_a_un[tm$sexe == "F"], min(attendus)) &&
      identical(tm$age_max_porte_a_un[tm$sexe == "F"], max(attendus)) &&
      identical(RQ$valeurs_marge$age[RQ$valeurs_marge$etat_marge == E[["plafonnee"]]], attendus),
    un = identical(v$age[f & v$qx == 1], c(attendus, 115L)) && identical(which(is.infinite(v$intensite)), which(v$qx == 1)),
    h = identical(tm$ages_portes_a_un[tm$sexe == "H"], 0L) && is.na(tm$age_min_porte_a_un[tm$sexe == "H"]),
    regle = identical(tm$regle_plafonnement, rep("plafonnement_un", 2L)) && all(is.na(XI$table$marge$regle_plafonnement)),
    omega = all(vapply(k, function(x) identical(omega(x), c(1, 1)), NA)) &&
      all(vapply(k, function(x) {
        vm <- x$etapes$marge$resultat$valeurs_marge
        all(vm$etat_marge[vm$qx_avant == 1] == E[["un_conserve"]])
      }, NA)),
    etats = identical(v[c("etat", "etat_construite")], va[c("etat", "etat_construite")]),
    sans_avert = !any(XQ$avertissements$code == "marge_qx_arrondi_un")))
})
verifier("M9 T10 (identité exacte) autres éléments sous une marge non neutre : sorties à deux lignes (qx, intensite), statut « après marge » de l'échelle suivi de « ; statut de la table avant marge : » et du statut de la même sortie de la table avant marge (décision du mainteneur du 13/12/2026 sur #530, option a) ; sous une marge neutre, sorties identical() à celles de la table avant marge ; zone_fermee identical() à celle de la table avant marge ; sous Kannisto K1, intensite_analytique non NULL sans l'étape et sous une marge neutre (identical()), NULL sous une marge non neutre, table de facteur 1 comprise (écart (v)) (mutation : intensite_analytique gardée)", {
  fk <- fe(methode = "kannisto_k1")
  k0 <- construire(plan_m(marge = NULL, fermeture = fk))
  kn <- construire(plan_m(marge = mg(facteur = c(1, 1)), fermeture = fk))
  kq <- construire(plan_m(fermeture = fk))
  so <- XQ$table$sorties
  sm <- tablexp:::SORTIES_TABLE_APRES_MARGE
  avec_avant <- function(s, avant) {
    s$statut <- paste0(s$statut, " ; statut de la table avant marge : ", avant$statut[match(s$sortie, avant$sortie)])
    tablexp:::texte_moteur(s)
  }
  xn <- construire(plan_m(marge = mg(facteur = c(1, 1))))
  tous(list(sorties = identical(so$sortie, c("qx", "intensite")) && identical(so, avec_avant(sm$qx, X0$table$sorties)) &&
              identical(XI$table$sorties, avec_avant(sm$intensite, X0$table$sorties)) &&
              grepl("table après marge, échelle qx", so$statut[1L], fixed = TRUE),
            neutre = identical(xn$table$sorties, X0$table$sorties),
            zone = identical(XQ$table$zone_fermee, X0$table$zone_fermee) && identical(XI$table$zone_fermee, X0$table$zone_fermee),
            k1 = !is.null(k0$table$intensite_analytique) && identical(kn$table$intensite_analytique, k0$table$intensite_analytique) &&
              is.null(kq$table$intensite_analytique) && nrow(kq$table$sorties) == 2L))
})
verifier("M10 T9 (identité exacte) table unique (combinaison en l_x) : cle_sexe character(0), une table, facteur 0,9 sous intensite ; x$table$marge à une ligne, colonnes transition puis COLONNES_ELEMENT_MARGE ; recalcul par table_finale(…, combinaison, marge) ; table avant marge = table unique du plan sans l'étape (mutation : combinaison omise au troisième passage)", {
  u0 <- construire(plan_m(marge = NULL, table_unique = TU))
  u <- construire(plan_m(marge = mg(echelle = "intensite", cle_sexe = character(0), facteur = 0.9,
                                    provenance_facteur = "abattement déclaré"), table_unique = TU))
  tous(list(ligne = identical(names(u$table$marge), c("transition", tablexp:::COLONNES_ELEMENT_MARGE)) &&
              nrow(u$table$marge) == 1L && identical(u$table$marge$sens, "abattement"),
            recalcul = identical(u$table, TF(u)), avant = identical(TF(u, NULL), u0$table),
            cles = identical(u$table$cles, "transition")))
})
verifier("M10b (identité exacte) table/sorties sous une marge non neutre reprend le statut de la table avant marge (décision du mainteneur du 13/12/2026 sur #530, option a) : table unique (combinaison en l_x, comme R26), le statut de la ligne qx contient « combinaison en l_x » (texte de la table unique, absent du statut après marge) et chaque statut finit par le statut de la même sortie de la table unique sans l'étape ; table finale fermée sans table unique (comme R25), chaque statut finit par le statut de la même sortie de la table finale sans l'étape (mutation : statut avant marge omis)", {
  u0 <- construire(plan_m(marge = NULL, table_unique = TU))
  u <- construire(plan_m(marge = mg(echelle = "intensite", cle_sexe = character(0), facteur = 0.9,
                                    provenance_facteur = "abattement déclaré"), table_unique = TU))
  su <- u$table$sorties; sq <- XQ$table$sorties
  fin <- function(s, avant) all(endsWith(s$statut, paste0(" ; statut de la table avant marge : ",
                                                         avant$statut[match(s$sortie, avant$sortie)])))
  tous(list(unique = grepl("combinaison en l_x", su$statut[su$sortie == "qx"], fixed = TRUE) && fin(su, u0$table$sorties) &&
              !any(grepl("combinaison en l_x", tablexp:::SORTIES_TABLE_APRES_MARGE$intensite$statut, fixed = TRUE)),
            finale = fin(sq, X0$table$sorties) && !any(grepl("combinaison en l_x", sq$statut, fixed = TRUE))))
})

verifier("M10c (identité exacte) noms des sorties de la table après marge inclus dans ceux de chaque jeu de sorties d'une table avant marge (SORTIES_TABLE_FINALE, chaque jeu de SORTIES_TABLE_UNIQUE) : le match() du troisième passage de table_finale() ne rend jamais NA, sans quoi le statut composé finirait par « NA » (constat m1 de l'audit léger du 13/12/2026 sur #530) (mutation : sortie après marge absente d'un jeu avant marge)", {
  jeux <- function(o) if (is.data.frame(o)) list(o) else if (is.list(o)) do.call(c, lapply(o, jeux)) else list()
  avant <- c(list(tablexp:::SORTIES_TABLE_FINALE), jeux(tablexp:::SORTIES_TABLE_UNIQUE))
  apres <- jeux(tablexp:::SORTIES_TABLE_APRES_MARGE)
  inclus <- function(a, b) all(a$sortie %in% b$sortie)
  length(avant) >= 2L && length(apres) == length(tablexp:::ECHELLES_MARGE) &&
    all(vapply(apres, function(a) all(vapply(avant, function(b) inclus(a, b), TRUE)), TRUE)) &&
    !inclus(data.frame(sortie = c("qx", "absente")), avant[[1L]])
})

# --- D. contrôles des contrats (point 4) --------------------------------------------

verifier("M11 (erreur de programmation) controler_table_apres_marge() : objet rendu accepté ; chaque invariant (m-i) à (m-viii) violé seul lève l'erreur nommée par son invariant, (m-viii) sous ses deux branches (marge non neutre ; marge neutre : sorties altérées, message « marge neutre ») ; controler_table_finale() refuse une table avant marge dont l'élément marge n'est pas NULL (invariant (xi)) (mutation : un invariant retiré)", {
  ct <- function(a, b, m) { e <- erreur_de(tablexp:::controler_table_apres_marge(a, b, m, FALSE)); if (is.null(e)) "" else conditionMessage(e) }
  av <- TF(XQ, NULL); ap <- XQ$table; m <- RQ
  inv <- function(i, a = ap, b = av, mm = m) grepl(sprintf("invariant (%s)", i), ct(a, b, mm), fixed = TRUE)
  a1 <- ap; a1$marge <- NULL
  a2 <- ap; a2$cles <- c(a2$cles, "x")
  a3 <- ap; a3$valeurs$etat[1L] <- "remplacee"
  a4 <- ap; a4$valeurs$qx[1L] <- a4$valeurs$qx[1L] * 2; a4$valeurs$intensite <- -log1p(-a4$valeurs$qx)
  a4b <- ap; a4b$valeurs$intensite[1L] <- 0
  m5 <- m; m5$valeurs_marge$qx_avant[1L] <- 0.5
  # (m-vi) : q = 1 à omega rendu 0,99 (qx_apres aligné, (m-iv) tenu) ; puis
  # qx = 1 au premier âge, hors des âges plafonnés.
  n <- nrow(ap$valeurs); w <- which(av$valeurs$qx == 1)[1L]
  a6 <- ap; a6$valeurs$qx[w] <- 0.99; a6$valeurs$intensite <- -log1p(-a6$valeurs$qx)
  m6 <- m; m6$valeurs_marge$qx_apres[w] <- 0.99
  a6b <- ap; a6b$valeurs$qx[1L] <- 1; a6b$valeurs$intensite <- -log1p(-a6b$valeurs$qx)
  m6b <- m; m6b$valeurs_marge$qx_apres[1L] <- 1
  a7 <- ap; a7$marge$facteur_marge[1L] <- 1.3
  a8 <- ap; a8$intensite_analytique <- data.frame(x = 1)
  # (m-viii), branche « marge neutre » (tous les facteurs à 1) : objet neutre
  # accepté, puis sorties altérées seules ((m-i) à (m-vii) tenus).
  xn <- construire(plan_m(marge = mg(facteur = c(1, 1))))
  apn <- xn$table; avn <- TF(xn, NULL); mn <- xn$etapes$marge$resultat
  a8n <- apn; a8n$sorties$statut[1L] <- paste(a8n$sorties$statut[1L], "(altéré)")
  m8n <- ct(a8n, avn, mn)
  fin <- X0$table; fin$marge <- XQ$table$marge
  e_xi <- erreur_de(tablexp:::controler_table_finale(fin, list(table = XQ$etapes$positionnement$resultat$table_positionnee,
                                                                plage_ages = c(40, 90)), "sexe", TRUE, FALSE, NULL))
  tous(list(base = identical(ct(ap, av, m), ""), i = inv("m-i", a1), ii = inv("m-ii", a2), iii = inv("m-iii", a3),
            iv = inv("m-iv", a4), iv_int = inv("m-iv", a4b), v = inv("m-v", mm = m5), vi = inv("m-vi", a6, mm = m6),
            vi_hors = inv("m-vi", a6b, mm = m6b), vii = inv("m-vii", a7), viii = inv("m-viii", a8),
            viii_neutre = identical(ct(apn, avn, mn), "") && grepl("invariant (m-viii) : marge neutre", m8n, fixed = TRUE),
            xi = !is.null(e_xi) && grepl("invariant (xi)", conditionMessage(e_xi), fixed = TRUE)))
})

# Élément `ponderation` (#632, critère 9 ; ADR 0027, annotation du 24/12/2026,
# (f)) : les fonctions sont éprouvées ici en appel direct sur les étapes
# d'objets non pondérés, l'élément écrit à la main ; par construction sous le
# rôle montant, dans test_fermeture_ponderee.R.
COMPLEMENT <- tablexp:::texte_moteur(tablexp:::COMPLEMENT_SORTIES_PONDERATION)
une_fois <- function(t) all(lengths(regmatches(t$sorties$statut, gregexpr(COMPLEMENT, t$sorties$statut, fixed = TRUE))) == 1L)
PO <- list(role = "montant", nature = "capital restant d\u00fb", date_mesure = "constant", reassurance = "brut")
TFP <- function(x, marge = x$etapes$marge$resultat, ponderation = PO) {
  e <- x$etapes
  tablexp:::table_finale(e$positionnement$resultat$table_positionnee, e$positionnement$parametres$plage_ages,
                         e$fermeture$resultat, e$donnees$parametres$transition, x$fiche$plan$segmentation,
                         marge = marge, ponderation = ponderation)
}
CTFP <- function(f, ponderee, definition = PO[-1L]) {
  r <- erreur_de(tablexp:::controler_table_finale(f, tablexp:::table_construite(XQ$etapes, "sexe", "positionnement"), "sexe",
                                                  TRUE, ponderee, definition))
  if (is.null(r)) "" else conditionMessage(r)
}
verifier("#632 critère 9, appel direct (identité exacte) : ponderation identical() à l'argument sans marge, sous marge neutre et sous marge non neutre, éléments identical() à ceux de la table non pondérée hors le complément de statut des sorties (critère 16 : une fois dans chaque statut) ; contrôles acceptés sous une recette pondérée (mutation : élément perdu au troisième passage)", {
  xn <- construire(plan_m(marge = mg(facteur = c(1, 1))))
  ok <- function(x) {
    t <- TFP(x); av <- TFP(x, marge = NULL)
    identical(t$ponderation, PO) && identical(av$ponderation, PO) && identical(t[-c(4L, 8L)], x$table[-c(4L, 8L)]) &&
      identical(t$sorties[-6L], x$table$sorties[-6L]) && une_fois(t) && une_fois(av) &&
      identical(sub(COMPLEMENT, "", t$sorties$statut, fixed = TRUE), x$table$sorties$statut) &&
      identical(CTFP(av, TRUE), "") &&
      is.null(erreur_de(tablexp:::controler_table_apres_marge(t, av, x$etapes$marge$resultat, TRUE)))
  }
  tous(list(sans = identical(TFP(X0, marge = NULL)$ponderation, PO) && une_fois(TFP(X0, marge = NULL)), neutre = ok(xn), qx = ok(XQ), intensite = ok(XI)))
})
verifier("#632 critère 9, appel direct (erreur de programmation) : controler_table_finale(), invariant (xii) : ponderation NULL sous une recette pondérée, non NULL sinon ; forme (élément absent, en trop, ordre, attribut, vecteur de chaînes, chaîne vide, NA, non chaîne, rôle hors de la famille ponderation, modalités inconnues) ; nature à tabulation, guillemet et fin de ligne admise ; élément différent de la définition du montant du plan, élément par élément, ou plan sans définition (mutation : un contrôle retiré)", {
  t <- TFP(X0, marge = NULL)
  avec <- function(p) { t["ponderation"] <- list(p); t }
  xii <- function(m) startsWith(m, "controler_table_finale() : invariant (xii)")
  dif <- function(...) xii(CTFP(t, TRUE, modifier(PO[-1L], ...)))
  formes <- list(absent = PO[-4L], en_trop = c(PO, x = "a"), ordre = PO[c(2L, 1L, 3L, 4L)], attribut = structure(PO, class = "x"),
                 vecteur = unlist(PO), vide = modifier(PO, nature = ""), na = modifier(PO, nature = NA_character_),
                 non_chaine = modifier(PO, nature = 1), role = modifier(PO, role = "segment"),
                 date_mesure = modifier(PO, date_mesure = "sortie_ou_extraction"), reassurance = modifier(PO, reassurance = "x"))
  tous(c(list(base = identical(CTFP(t, TRUE), "") && identical(CTFP(X0$table, FALSE), ""),
              nature = identical(CTFP(avec(modifier(PO, nature = "a\tb\"c\nd")), TRUE, modifier(PO[-1L], nature = "a\tb\"c\nd")), ""),
              definition = dif(nature = "autre") && dif(date_mesure = "entree_contrat") && dif(reassurance = "net") &&
                xii(CTFP(t, TRUE, NULL)),
              nulle = xii(CTFP(X0$table, TRUE)), non_ponderee = xii(CTFP(t, FALSE))),
         lapply(formes, function(p) xii(CTFP(avec(p), TRUE)))))
})
verifier("#632 critère 9, appel direct (erreur de programmation) : controler_table_apres_marge(), invariant (m-ix) : ponderation NULL sous une recette pondérée, non NULL sinon, ou différente de celle de la table avant marge, sous une marge neutre comme non neutre (mutation : contrôle retiré)", {
  xn <- construire(plan_m(marge = mg(facteur = c(1, 1))))
  ix <- function(x) {
    ct <- function(a, b, ponderee) {
      r <- erreur_de(tablexp:::controler_table_apres_marge(a, b, x$etapes$marge$resultat, ponderee))
      !is.null(r) && startsWith(conditionMessage(r), "controler_table_apres_marge() : invariant (m-ix)")
    }
    p <- TFP(x); ap <- TFP(x, marge = NULL); n <- x$table; an <- TF(x, NULL)
    autre <- p; autre$ponderation$nature <- "autre"
    nul <- function(t) { t["ponderation"] <- list(NULL); t }
    ct(n, an, TRUE) && ct(p, ap, FALSE) && ct(autre, ap, TRUE) && ct(p, nul(ap), TRUE) && ct(nul(p), ap, FALSE)
  }
  tous(list(neutre = ix(xn), qx = ix(XQ), intensite = ix(XI)))
})

# --- E. effet restitué (point 5) ----------------------------------------------------

verifier("M12 T6 (approximation numérique, 1e-12 en relatif ; identité exacte sous qx) recoupement direct : qx_apres = pmin(1,2 q, 1) au bit (qx) et 1 - (1 - q)^0,9 (intensite) ; e_x avant et après = somme des kp_x (cumprod(1 - q)), facteur à échoir à 2 % = somme v^k kp_x, aux âges 40, 65 et 100 de F ; écart = après - avant, rapport = après / avant (mutation : facteur après calculé sur la table avant marge)", {
  vm <- RQ$valeurs_marge
  f <- vm$sexe == "F"
  vi <- RI$valeurs_marge
  e_dir <- function(q, i) { s <- cumprod(1 - q); s[-length(s)][seq_len(i)] }
  dir <- function(q, ages, a0, taux, avance) vapply(ages, function(x) {
    qq <- q[(x - a0 + 1L):length(q)]; s <- c(1, cumprod(1 - qq)); k <- seq_along(s) - 1L
    sum((if (avance) s else s[-1L]) * (1 + taux)^-(if (avance) k else k[-1L]))
  }, 0)
  ages <- c(40L, 65L, 100L)
  qa <- vm$qx_avant[f]; qb <- vm$qx_apres[f]
  i <- match(ages, vm$age[f])
  fa <- RQ$facteurs[RQ$facteurs$sexe == "F" & RQ$facteurs$taux == 0.02, ]
  rel <- function(a, b) max(abs(a - b) / abs(b))
  tous(list(qx = identical(qb, pmin(1.2 * qa, 1)),
            int = rel(vi$qx_apres[vi$qx_avant < 1], -expm1(0.9 * log1p(-vi$qx_avant[vi$qx_avant < 1]))) <= 1e-12 &&
              rel(vi$qx_apres[vi$qx_avant < 1 & vi$qx_avant > 0], 1 - (1 - vi$qx_avant[vi$qx_avant < 1 & vi$qx_avant > 0])^0.9) <= 1e-12,
            e = rel(vm$esperance_vie_abregee_avant[f][i], dir(qa, ages, 40L, 0, FALSE)) <= 1e-12 &&
              rel(vm$esperance_vie_abregee_apres[f][i], dir(qb, ages, 40L, 0, FALSE)) <= 1e-12,
            a = rel(fa$facteur_avant[i], dir(qa, ages, 40L, 0.02, TRUE)) <= 1e-12 &&
              rel(fa$facteur_apres[i], dir(qb, ages, 40L, 0.02, TRUE)) <= 1e-12,
            ecart = identical(RQ$facteurs$ecart, RQ$facteurs$facteur_apres - RQ$facteurs$facteur_avant) &&
              identical(vm$ecart_esperance_vie_abregee, vm$esperance_vie_abregee_apres - vm$esperance_vie_abregee_avant),
            rapport = identical(RQ$facteurs$rapport[RQ$facteurs$facteur_avant > 0],
                                (RQ$facteurs$facteur_apres / RQ$facteurs$facteur_avant)[RQ$facteurs$facteur_avant > 0])))
})
verifier("M13 (valeur calculée à la main) effet : qx_avant identical() au qx du plan sans l'étape ; rapport NA là où l'avant vaut 0 (facteur échu au taux 0 à omega, convention echu), jamais NaN ni Inf ; table fermée : etat_table fermee, debut_zone = premier âge non estimee (86 pour H, 88 pour F), survie_derniere nulle, survie de la zone fermée avant marge proche de l_omega/l_x_r de zone_fermee (1e-12 en relatif), survie au premier âge porté à 1 = produit des (1 - q) depuis 40 ans (1e-12) ; table non fermée (plan sans fermeture) : etat_table non_fermee_convention_r1, debut_zone NA, survie_derniere positive, règle convention_r1 et mention R1 (mutation : debut_zone pris à x_r déclaré)", {
  vm <- RQ$valeurs_marge; tb <- RQ$tables
  xe <- construire(plan_m(marge = mg(convention_paiement = "echu"), usage = VIDE))
  fe_ <- xe$etapes$marge$resultat$facteurs
  nf <- construire(plan_m(fermeture = NULL))
  tn <- nf$etapes$marge$resultat$tables
  z <- X0$table$zone_fermee
  f <- vm$sexe == "F"
  a_star <- tb$age_min_porte_a_un[tb$sexe == "F"]
  s_dir <- prod(1 - vm$qx_apres[f][vm$age[f] < a_star])
  rel <- function(a, b) abs(a - b) / abs(b)
  tous(list(avant = identical(vm$qx_avant, X0$table$valeurs$qx),
            rapport_na = all(is.na(fe_$rapport[fe_$facteur_avant == 0])) && any(fe_$facteur_avant == 0) &&
              !any(is.nan(fe_$rapport)) && all(is.finite(fe_$rapport[!is.na(fe_$rapport)])),
            fermee = identical(tb$etat_table, c("fermee", "fermee")) &&
              identical(tb$debut_zone[match(c("H", "F"), tb$sexe)], c(86L, 88L)) && all(vm$survie_derniere_avant == 0),
            zone = all(rel(tb$survie_zone_avant[match(z$sexe, tb$sexe)], z$l_fin_sur_l_raccordement) <= 1e-12),
            porte = rel(tb$survie_porte_a_un_apres[tb$sexe == "F"], s_dir) <= 1e-12,
            r1 = identical(tn$etat_table, rep("non_fermee_convention_r1", 2L)) && all(is.na(tn$debut_zone)) &&
              all(nf$etapes$marge$resultat$valeurs_marge$survie_derniere_avant > 0) &&
              "convention_r1" %in% nf$etapes$marge$parametres$regles$regle &&
              grepl(esc(tablexp:::MENTIONS_RAPPORT[["marge_r1"]]), section(html(nf), "etape_marge"), fixed = TRUE)))
})
# Comparaison (étape comparaison, #524) d'une table après marge qui porte des
# âges intérieurs à 1 : échelle qx, k = 3 sur les deux tables (H plafonnée dès
# 94 ans, omega 110), table de comparaison T_HF (q < 1 jusqu'à 120 ans),
# âges d'entrée de part et d'autre du premier âge porté à 1 (revue finale de
# B59, question Q1 de l'audit, scénario e9 sur R27 ramené à ce jeu).
CMP_M <- list(comparaison = "H_rente", cle_sexe = "H", cle_segment = character(0), nature = "rente_viagere",
              domaine = "tarif", table = "tv", sexe_table = "H", decalages = "aucun", cellules_tarif = "ages",
              ages_tarif = c(60, 96, 100, 104, 108), taux_tarif = c(0, 0.02), cellules_provisions = "aucune",
              convention_paiement = "a_echoir", durees = numeric(0), methode_fermeture_comparaison = "aucune")
verifier("M13b (valeur calculée à la main) comparaison d'une table après marge à âges intérieurs portés à 1 (échelle qx, k = 3, H : premier âge porté à 1 avant omega) : aucun NaN dans facteurs ni dans les colonnes numériques d'ecarts ; etat_ordre rupture à tout âge où qx_experience = 1 et qx_comparaison < 1, sans marque R1 (r1_implicite_experience FALSE : table fermée) ; aux âges d'entrée qui suivent le premier âge porté à 1, facteur de la table d'expérience égal à 1 à échoir et à 0 en échu, aux deux taux ; à 60 ans, facteur > 1 (mutation : âges qui suivent le premier q' = 1 sautés)", {
  xs <- lapply(c(a_echoir = "a_echoir", echu = "echu"), function(pm) {
    p <- plan_m(marge = mg(facteur = c(3, 3)))
    p$etapes$comparaison <- modifier(CMP_M, convention_paiement = pm)
    construire(p)
  })
  a_star <- xs$a_echoir$table$marge$age_min_porte_a_un[xs$a_echoir$table$marge$sexe == "H"]
  omega <- max(xs$a_echoir$table$valeurs$age[xs$a_echoir$table$valeurs$sexe == "H"])
  ok <- lapply(xs, function(x) {
    r <- x$etapes$comparaison$resultat
    q <- r$qx[r$qx$porteur == "table_comparaison", , drop = FALSE]
    un <- q$qx_experience %in% 1 & !is.na(q$qx_comparaison) & q$qx_comparaison < 1
    fx <- r$facteurs[r$facteurs$porteur == "table_experience", , drop = FALSE]
    list(nan = !any(is.nan(r$facteurs$facteur)) &&
           !any(vapply(r$ecarts, function(v) is.numeric(v) && any(is.nan(v)), NA)),
         rupture = sum(un) >= omega - a_star + 1L && all(q$etat_ordre[un] == "rupture") &&
           identical(q$r1_implicite_experience[un], rep(FALSE, sum(un))),
         apres = fx[fx$age > a_star, , drop = FALSE], avant = fx$facteur[fx$age == 60])
  })
  ap <- ok$a_echoir$apres; ae <- ok$echu$apres
  tous(list(interieur = a_star < 96 && omega == 110L,
            nan = ok$a_echoir$nan && ok$echu$nan, rupture = ok$a_echoir$rupture && ok$echu$rupture,
            ages = identical(sort(unique(ap$age)), c(96L, 100L, 104L, 108L)) && nrow(ap) == 8L && nrow(ae) == 8L,
            a_echoir = all(ap$facteur == 1), echu = all(ae$facteur == 0),
            soixante = all(ok$a_echoir$avant > 1) && all(ok$echu$avant > 0)))
})
verifier("M14 (identité exacte) statuts de l'étape : clé grandeur, cinq lignes, textes identical() à STATUTS_MARGE (après texte_moteur()) ; textes propres à la marge (décision du mainteneur du 13/12/2026 sur #530) : facteurs_esperances_ecarts distinct de la ligne de même nom de STATUTS_COMPARAISON et renvoyant aux statuts de qx_avant et qx_apres ; qx_avant renvoie à table/sorties ; qx_apres dit l'incertitude transmise sans être quantifiée ; convention_r1 identical() à celle de STATUTS_COMPARAISON, inchangée (mutation : texte de comparaison recopié)", {
  s <- RQ$statuts; sc <- tablexp:::STATUTS_COMPARAISON
  st <- function(g) s$statut[s$grandeur == g]
  tous(list(cle = identical(s$grandeur, c("facteur_marge", "qx_avant", "qx_apres", "facteurs_esperances_ecarts", "convention_r1")),
            textes = identical(s, tablexp:::texte_moteur(tablexp:::STATUTS_MARGE)),
            propre = !identical(st("facteurs_esperances_ecarts"), sc$statut[sc$grandeur == "facteurs_esperances_ecarts"]) &&
              grepl("grandeurs avant marge : statut de qx_avant ; grandeurs après marge : statut de qx_apres",
                    st("facteurs_esperances_ecarts"), fixed = TRUE),
            avant = grepl("celui de table/sorties sous une marge neutre", st("qx_avant"), fixed = TRUE),
            apres = endsWith(st("qx_apres"), "se transmet aux q après marge, sans être quantifiée (aucun intervalle)"),
            r1 = identical(st("convention_r1"), sc$statut[sc$grandeur == "convention_r1"])))
})
verifier("M14b (valeur calculée à la main, littéral ; #543, suite A2, voies A et B, décision du mainteneur du 13/12/2026) : statut qx_avant de l'étape égal au texte visé par actuary-approfondi (voie A : table unique par combinaison des tables finales par sexe ; voie B : population regroupée décrite par le statut « table » de etapes/table_unique/parametres) [mutation : texte d'avant la suite A2 rétabli]", {
  attendu <- paste0(
    "copie de la table avant marge (table finale que rendrait le m\u00eame plan sans l'\u00e9tape marge) ; recopie ",
    "exacte ; son statut (\u00e9tape productrice, fermeture ; sous la voie A, table unique construite par l'outil par ",
    "combinaison des tables finales par sexe) est celui de table/sorties sous une marge neutre, et y est repris \u00e0 ",
    "la suite du statut de la marge sous une marge non neutre ; sur la population regroup\u00e9e (voie B), ce statut ",
    "est celui de l'\u00e9tape productrice et de la fermeture, la population regroup\u00e9e \u00e9tant d\u00e9crite par le ",
    "statut \u00ab table \u00bb de etapes/table_unique/parametres")
  identical(RQ$statuts$statut[RQ$statuts$grandeur == "qx_avant"], attendu)
})

# --- F. avertissements et mention (point 6 ; T5a à T5e) ------------------------------

USAGES <- list(vide = VIDE, tarification = "tarification", best_estimate = "best_estimate",
               be_tarification = c("best_estimate", "tarification"))
CAS <- unlist(lapply(names(USAGES), function(u) lapply(c(neutre = 1, non_neutre = 1.2), function(k)
  list(usage = u, k = k, x = construire(plan_m(marge = mg(facteur = c(1, k)), usage = USAGES[[u]]))))), recursive = FALSE)
verifier("M15 T5a (valeur calculée à la main) huit cas (usage vide, tarification, best_estimate, best_estimate et tarification ; marge neutre ou non) : avertissement marge_usage_best_estimate si et seulement si best_estimate est déclaré et la marge n'est pas neutre, une ligne, étape marge, dénombrement 1 (tables de facteur différent de 1) ; aucun refus (mutation : condition sur la seule marge)", {
  r <- vapply(CAS, function(c_) {
    a <- c_$x$avertissements; l <- a[a$code == "marge_usage_best_estimate", , drop = FALSE]
    attendu <- c_$k != 1 && "best_estimate" %in% USAGES[[c_$usage]]
    if (attendu) nrow(l) == 1L && identical(l$etape, "marge") && identical(l$nombre, 1L) else nrow(l) == 0L
  }, NA)
  if (all(r)) TRUE else paste("cas en défaut :", paste(which(!r), collapse = ", "))
})
verifier("M15 T5b, T5c (valeur calculée à la main) mention fixe marge_usage : présente une fois dans la section etape_marge, aux mêmes octets dans les huit cas ; sous l'usage vide, ni « 2009/138 » ni « 2015/35 » dans la section etape_marge ni dans les avertissements (mutation : mention conditionnée à l'usage)", {
  m <- esc(tablexp:::MENTIONS_RAPPORT[["marge_usage"]])
  sec <- lapply(CAS, function(c_) section(html(c_$x), "etape_marge"))
  vides <- vapply(CAS, function(c_) c_$usage == "vide", NA)
  tous(list(une = all(vapply(sec, function(s) compter(m, s) == 1L, NA)),
            texte = grepl("Marge et usage déclaré. La marge est une convention de l'utilisateur", m, fixed = TRUE),
            vide = !any(vapply(seq_along(CAS)[vides], function(i)
              grepl("2009/138", sec[[i]], fixed = TRUE) || grepl("2015/35", sec[[i]], fixed = TRUE) ||
                any(grepl("2009/138", CAS[[i]]$x$avertissements$message, fixed = TRUE)) ||
                any(grepl("2015/35", CAS[[i]]$x$avertissements$message, fixed = TRUE)), NA))))
})
verifier("M15 T5d, T5e (identité exacte) x$table et etapes$marge identical() d'un usage à l'autre, à marge égale ; l'usage n'entre ni dans etapes$marge ni dans x$table ; rejeu de la fiche relue de son texte (usage best_estimate, marge non neutre) : construction identical() hors execution (mutation : usage recopié dans les paramètres de l'étape)", {
  meme <- function(k) {
    l <- Filter(function(c_) c_$k == k, CAS)
    all(vapply(l, function(c_) identical(c_$x$table, l[[1L]]$x$table) &&
                 identical(c_$x$etapes$marge, l[[1L]]$x$etapes$marge), NA))
  }
  f <- lire_fiche(ecrire_fiche(XQ$fiche))
  r <- rejouer_fiche(JEU, f, tables_reference = list(tv = T_HF))
  tous(list(neutre = meme(1), non_neutre = meme(1.2), sans_usage = !("usage_declare" %in% names(RQ)) &&
              !("usage_declare" %in% names(XQ$etapes$marge$parametres)),
            rejeu = identical(sans_execution(r$construction), sans_execution(XQ))))
})
# Relevé figé de la couche texte des extraits du JOUE (#544), produit hors
# batteries par tests/contre_verification/releve_couche_texte_joue.R : lignes
# « # » d'en-tête, ligne de titres, puis une ligne par passage (pièce, SHA-256,
# page de l'extrait, folio JO, article, paragraphe, alinéa ou point, texte entre
# guillemets). Lu ici à l'exécution ; la couche texte ne sert qu'à la
# comparaison (E2.26).
RELEVE_JOUE <- file.path(RACINE, "tests", "contre_verification", "releve_couche_texte_joue.csv")
lire_releve_joue <- function(f) {
  l <- readLines(f, encoding = "UTF-8", warn = FALSE)
  entete <- l[startsWith(l, "#")]
  l <- l[!startsWith(l, "#")]
  m <- regmatches(l[-1L], regexec("^([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),\"(.*)\"$", l[-1L]))
  col <- function(k) { v <- vapply(m, function(x) if (length(x)) x[k + 1L] else NA_character_, ""); Encoding(v) <- "UTF-8"; v }
  r <- data.frame(piece = col(1L), sha256 = col(2L), page = col(3L), folio = col(4L), article = col(5L),
                  paragraphe = col(6L), alinea = col(7L), stringsAsFactors = FALSE)
  r$texte <- gsub("\"\"", "\"", col(8L), fixed = TRUE)
  list(titres = l[1L], lignes = r, entete = entete)
}
# SHA-256 d'un fichier : par sha256sum quand l'outil est présent (précédent :
# tests/controles/tables_embarquees.R), sinon par sha256_r_base.R, qui sert ici
# de repli (R base, exemplaire unique, lent : une soixantaine de secondes pour
# les deux PDF). Le repli, sourcé seulement s'il sert, est dans un environnement
# à part ; NA si l'outil échoue.
SHA256SUM_JOUE <- Sys.which("sha256sum")
sha256_joue <- if (nzchar(SHA256SUM_JOUE)) {
  function(f) {
    s <- suppressWarnings(system2(SHA256SUM_JOUE, shQuote(f), stdout = TRUE, stderr = FALSE))
    if (length(s) == 1L && is.null(attr(s, "status"))) substr(s, 1L, 64L) else NA_character_
  }
} else local({
  e <- new.env()
  sys.source(file.path(RACINE, "tests", "contre_verification", "tables", "sha256_r_base.R"), envir = e)
  function(f) e$sha256(readBin(f, "raw", file.size(f)))
})
cat(sprintf("  (M16 : SHA-256 des PDF par %s)\n", if (nzchar(SHA256SUM_JOUE)) "sha256sum" else "sha256_r_base.R, repli en R base"))
verifier("M16 (citation) avertissement marge_usage_best_estimate (sous la marge par quantile seulement, premier alinéa de l'article 77, paragraphe 2, #531, M1270) : texte A de regulatory-approfondi, forme (échelle) et paramètre (facteur de chaque table) renseignés ; les trois passages de l'article 77 de la directive 2009/138/CE cités au mot près, comparés au relevé figé de la couche texte de l'extrait versé (JO L 335 du 17.12.2009, p. L 335/45 (art. 77, § 1) et L 335/46 (§ 2, premier et deuxième alinéas) ; relevé lu à l'exécution, SHA-256 des deux PDF versés contrôlé (sha256sum, repli en R base), apostrophes normalisées) ; renvoi à l'article 22, paragraphe 1, du règlement délégué (UE) 2015/35 (mutation : mot altéré dans le relevé ou dans le texte du moteur)", {
  msg <- XQ$avertissements$message[XQ$avertissements$code == "marge_usage_best_estimate"]
  # Normalisation déclarée (décision B5) : la couche texte de la directive rend
  # l'apostrophe typographique U+2019, le texte du moteur l'apostrophe U+0027 ;
  # les deux côtés de chaque comparaison passent par norm().
  norm <- function(s) gsub("\u2019", "'", s, fixed = TRUE)
  rj <- lire_releve_joue(RELEVE_JOUE)
  r <- rj$lignes
  passage <- function(article, paragraphe, alinea) {
    t <- r$texte[r$article == article & r$paragraphe == paragraphe & r$alinea == alinea &
                   grepl("art76-77", r$piece, fixed = TRUE)]
    if (length(t) == 1L) norm(t) else NA_character_
  }
  # Le relevé est celui de l'extrait versé : les deux pièces, leurs empreintes
  # (celles de l'en-tête et celles des PDF versés, mesurées par sha256_joue()).
  pieces <- unique(r[c("piece", "sha256")])
  empreintes <- nrow(pieces) == 2L && all(vapply(seq_len(nrow(pieces)), function(i) {
    f <- file.path(RACINE, "docs", "sources", pieces$piece[i])
    file.exists(f) && identical(sha256_joue(f), pieces$sha256[i]) &&
      any(grepl(pieces$sha256[i], rj$entete, fixed = TRUE))
  }, NA))
  # Passages cités : § 1 en entier ; § 2, deuxième alinéa, jusqu'à « réalistes ».
  p1 <- passage("77", "1", "unique")
  a2 <- passage("77", "2", "alinea_2")
  p2 <- if (is.na(a2)) NA_character_ else substr(a2, 1L, regexpr("réalistes", a2, fixed = TRUE) + nchar("réalistes") - 1L)
  # Marge par quantile (#531, M1270) : premier alinéa du § 2, jusqu'à « futurs », sur
  # la table de X0 et 200 réplications imposées.
  a1 <- passage("77", "2", "alinea_1")
  p3 <- if (is.na(a1)) NA_character_ else substr(a1, 1L, regexpr("futurs", a1, fixed = TRUE) + nchar("futurs") - 1L)
  repliques <- vapply(1:200, function(b) -expm1((0.8 + b / 500) * log1p(-X0$table$valeurs$qx)), X0$table$valeurs$qx)
  mq <- tablexp:::calculer_marge(X0$table, "intensite_quantile", c("H", "F"), character(0), NULL, c("a", "b"), 0, "a_echoir", "best_estimate",
                                 quantile_niveau = c(0.95, 0.95), quantile_risque = "longevite", quantile_age = 65, quantile_duree = numeric(0),
                                 quantile_taux = 0.02, repliques = repliques, bilan = tablexp:::bilan_replications(200L, 0L, 0.9))$avertissements
  mq <- norm(mq$message[mq$code == "marge_usage_best_estimate"])
  tous(list(une = length(msg) == 1L,
            quantile = length(mq) == 1L && !is.na(p3) && grepl("futurs$", p3) &&
              grepl(paste0("article 22, paragraphe 1. Directive 2009/138/CE, article 77, paragraphe 2, premier alinéa : « ", p3, " […] » ; la marge par quantile est calée sur un ",
                           "quantile, non sur une moyenne. Directive 2009/138/CE, article 77, paragraphe 1 : « ", p1, " »"), mq, fixed = TRUE),
            facteur_declare = !grepl("premier alinéa", msg, fixed = TRUE),
            releve = identical(rj$titres, "piece,sha256,page_extrait,folio_jo,article,paragraphe,alinea_ou_point,texte") &&
              nrow(r) == 12L && !anyNA(r) && !anyDuplicated(r[c("article", "paragraphe", "alinea", "piece")]) &&
              identical(unique(r$folio[grepl("art76-77", r$piece, fixed = TRUE)]), c("L 335/45", "L 335/46")),
            empreintes = empreintes,
            debut = startsWith(norm(msg), paste0("Marge non neutre (forme : échelle « qx » ; paramètre : ",
                                                 "facteur 1.2 (table sexe = « F »), facteur 1 (table sexe = « H »))")),
            art77_2 = !is.na(p2) && grepl("réalistes$", p2) &&
              grepl(paste0("article 77, paragraphe 2, deuxième alinéa : « ", p2, " […] »"), norm(msg), fixed = TRUE),
            art77_1 = !is.na(p1) && grepl(paste0("Directive 2009/138/CE, article 77, paragraphe 1 : « ", p1, " »"), norm(msg), fixed = TRUE),
            art22 = grepl("règlement délégué (UE) 2015/35, article 22, paragraphe 1.", msg, fixed = TRUE),
            fin = endsWith(norm(msg), paste("L'outil ne calcule pas la marge de risque. L'outil ne juge pas si la table après",
                                            "la marge repose sur des hypothèses réalistes : cette appréciation relève de",
                                            "l'entreprise."))))
})
verifier("M16b (valeur calculée à la main) avertissement marge_usage_best_estimate, facteur rendu sans perte (premier rendu parmi %.15g, %.16g et %.17g qui redonne k) : k = 1 + 2^-52 sur F (sens majoration) -> « facteur 1.0000000000000002 (table sexe = « F ») », jamais « facteur 1 » pour une table non neutre ; k = 1 sur H -> « facteur 1 » ; k = 1,2 (XQ) -> « facteur 1.2 » (mutation : rendu %.15g seul)", {
  xu <- construire(plan_m(marge = mg(facteur = c(1, 1 + 2^-52)), usage = "best_estimate"))
  mu <- xu$avertissements$message[xu$avertissements$code == "marge_usage_best_estimate"]
  mq <- XQ$avertissements$message[XQ$avertissements$code == "marge_usage_best_estimate"]
  tm <- xu$table$marge
  tous(list(une = length(mu) == 1L && length(mq) == 1L,
            sens = identical(tm$sens[tm$sexe == "F"], "majoration") && identical(tm$sens[tm$sexe == "H"], "neutre"),
            ulp = grepl("facteur 1.0000000000000002 (table sexe = « F »), facteur 1 (table sexe = « H »)", mu, fixed = TRUE),
            douze = grepl("facteur 1.2 (table sexe = « F »)", mq, fixed = TRUE)))
})
verifier("M17 (valeur calculée à la main) avertissement marge_qx_arrondi_un : échelle intensite, k = 30 sur les deux tables, âges où q < 1 et q' = 1 en double (état arrondie_un) dénombrés, une ligne, nombre égal au total d'âges arrondie_un et à la somme de ages_portes_a_un, âges cités ; aucun sous l'échelle qx au même facteur (mutation : dénombrement par table)", {
  xi <- construire(plan_m(marge = mg(echelle = "intensite", facteur = c(30, 30))))
  xq <- construire(plan_m(marge = mg(facteur = c(30, 30))))
  a <- xi$avertissements[xi$avertissements$code == "marge_qx_arrondi_un", , drop = FALSE]
  vm <- xi$etapes$marge$resultat$valeurs_marge
  n <- sum(vm$etat_marge == E[["arrondie_un"]])
  tous(list(n = n > 0L, une = nrow(a) == 1L && identical(a$nombre, n) && identical(a$etape, "marge"),
            portes = identical(sum(xi$table$marge$ages_portes_a_un), n),
            age = grepl(sprintf("%d", vm$age[vm$etat_marge == E[["arrondie_un"]]][1L]), a$message, fixed = TRUE),
            qx = !any(xq$avertissements$code == "marge_qx_arrondi_un") &&
              !any(xq$etapes$marge$resultat$valeurs_marge$etat_marge == E[["arrondie_un"]])))
})

# --- G. rapport figé (point 10) --------------------------------------------------------

verifier("M18 (valeur calculée à la main) rapport figé : section etape_marge après etape_table_unique et etape_incertitude (#643), avant etape_homogeneite ; sans l'étape, « non demandée par le plan » ; sous l'étape, mention marge_usage puis règle de l'échelle (qx ou intensite), quatre éléments du resultat restitués en entier (aucune structure seule) ; section table_finale : mention table_apres_marge sous l'étape, absente sans ; section etape_coherence_regularite : mention coherence_marge sous l'étape, absente sans (mutation : mention choisie par le plan)", {
  s <- tablexp:::SECTIONS_RAPPORT$section
  m <- tablexp:::MENTIONS_RAPPORT
  h0 <- html(X0); hq <- html(XQ); hi <- html(XI)
  coh <- list(tables_reference = character(0), plage_ages = c(40, 90), ordres = 1, ordre_variable = character(0),
              ordre_superieur = character(0), ordre_inferieur = character(0))
  hc <- html(construire(plan_m(coherence = coh))); hc0 <- html(construire(plan_m(marge = NULL, coherence = coh)))
  sq <- section(hq, "etape_marge")
  tous(list(ordre = identical(match(c("etape_table_unique", "etape_incertitude", "etape_marge", "etape_homogeneite"), s), 16:19),
            absente = grepl("non demandée par le plan", section(h0, "etape_marge"), fixed = TRUE),
            usage = regexpr(esc(m[["marge_usage"]]), sq, fixed = TRUE) < regexpr(esc(m[["marge_echelle_qx"]]), sq, fixed = TRUE),
            intensite = grepl(esc(m[["marge_echelle_intensite"]]), section(hi, "etape_marge"), fixed = TRUE),
            entiers = !any(startsWith(tablexp:::CHEMINS_STRUCTURE_SEULE, "etapes/marge")) &&
              grepl("etapes/marge/resultat/facteurs</code> : data.frame ; lignes : ", sq, fixed = TRUE),
            finale = grepl(esc(m[["table_apres_marge"]]), section(hq, "table_finale"), fixed = TRUE) &&
              !grepl(esc(m[["table_apres_marge"]]), section(h0, "table_finale"), fixed = TRUE),
            coherence = grepl(esc(m[["coherence_marge"]]), section(hc, "etape_coherence_regularite"), fixed = TRUE) &&
              !grepl(esc(m[["coherence_marge"]]), section(hc0, "etape_coherence_regularite"), fixed = TRUE)))
})

# --- H. clés naturelles (point 9 ; T11) ---------------------------------------------------

# Plan à quatre tables (sexe et segment) : cas adverse du point 9.2, deux
# tables qui ne diffèrent que par segment.
FS <- fe(cle_sexe = c("H", "F", "H", "F"), cle_segment = c("a", "a", "b", "b"), age_raccordement = rep(c(86, 88), 2L),
         age_fin_table = rep(c(110, 115), 2L), provenance_age_fin_table = rep("choix de l'entreprise", 4L),
         age_min_ajustement = rep(c(80, 82), 2L), age_max_ajustement = rep(90, 4L))
XS <- construire(plan_m(marge = mg(cle_sexe = c("H", "F", "H", "F"), cle_segment = c("a", "a", "b", "b"),
                                   facteur = c(1, 1.1, 0.9, 1.2), provenance_facteur = rep("choix", 4L)),
                        fermeture = FS, segmentation = c("sexe", "segment")), JEU_S, ROLES_S)
verifier("M19 T11 (valeur calculée à la main) clés naturelles (ADR 0024, point 9.1) : unicité (anyDuplicated() nul, NA compté comme valeur) de table/marge, tables, valeurs_marge, facteurs et statuts, sur la clé de cle_naturelle_marge(), plans à deux et à quatre tables ; cas adverse à quatre tables (deux tables qui ne diffèrent que par segment) : chaque clé amputée de la colonne segment entre en collision (témoin) ; plan : tables déclarées en double refusées (M5)", {
  un <- function(x) {
    r <- x$etapes$marge$resultat; cles <- x$table$cles
    el <- list(marge = x$table$marge, tables = r$tables, valeurs_marge = r$valeurs_marge, facteurs = r$facteurs,
               statuts = r$statuts)
    all(vapply(names(el), function(n) anyDuplicated(el[[n]][tablexp:::cle_naturelle_marge(n, cles)]) == 0L, NA))
  }
  r <- XS$etapes$marge$resultat; cles <- XS$table$cles
  ampute <- function(n, d) anyDuplicated(d[setdiff(tablexp:::cle_naturelle_marge(n, cles), "segment")]) > 0L
  tous(list(deux = un(XQ) && un(XI), quatre = un(XS) && nrow(XS$table$marge) == 4L,
            cles = identical(cles, c("transition", "sexe", "segment")),
            temoin = ampute("marge", XS$table$marge) && ampute("tables", r$tables) &&
              ampute("valeurs_marge", r$valeurs_marge) && ampute("facteurs", r$facteurs),
            statuts = identical(tablexp:::cle_naturelle_marge("statuts", cles), "grandeur")))
})

# --- I. fiche, aller-retour, critères mécaniques (points 12 et 15) ------------------------

verifier("M20 (identité exacte) fiche : VERSION_FICHE 8, aucun champ nouveau (noms de la fiche identiques avec et sans l'étape) ; paramètres de la marge dans fiche$plan ; aller-retour lire_plan(ecrire_plan()) du plan à marge (provenance accentuée), sous la locale courante (mutation : champ de fiche ajouté)", {
  p <- XQ$fiche$plan
  tous(list(version = identical(XQ$fiche$version_fiche, 8L) && identical(names(XQ$fiche), names(X0$fiche)),
            plan = identical(p$etapes$marge$facteur, c(1, 1.2)) && identical(names(p$etapes)[5L], "marge"),
            aller_retour = identical(lire_plan(ecrire_plan(p)), p)))
})
verifier("M21 (valeur calculée à la main) critères mécaniques (ADR 0024, point 15) : une définition de table_finale, d'appliquer_marge, de cles_table_plan, de rapport_facteurs (dans R/fermeture.R), de calculer_marge ; appels de table_finale() dans R/construire_table.R seulement, trois sites ; aucun code d'usage écrit dans R/fermeture.R ; expression des clés déduites du plan écrite une fois (mutation : rapport_facteurs laissée dans R/validation.R)", {
  dossier <- file.path(RACINE, "R")
  lignes <- function(f) readLines(file.path(dossier, f), encoding = "UTF-8", warn = FALSE)
  fichiers <- list.files(dossier, pattern = "\\.R$")
  code <- lapply(stats::setNames(fichiers, fichiers), function(f) { l <- lignes(f); l[!grepl("^\\s*#", l)] })
  defs <- function(n) unlist(lapply(names(code), function(f) rep(f, sum(grepl(sprintf("^%s <- function", n), code[[f]])))))
  appels <- unlist(lapply(names(code), function(f)
    rep(f, sum(grepl("(^|[^A-Za-z0-9_.])table_finale\\(", code[[f]]) & !grepl("^table_finale <- function", code[[f]])))))
  tous(list(table_finale = identical(defs("table_finale"), "fermeture.R"),
            appliquer = identical(defs("appliquer_marge"), "fermeture.R"),
            calculer = identical(defs("calculer_marge"), "fermeture.R"),
            cles = identical(defs("cles_table_plan"), "construire_table.R"),
            rapport = identical(defs("rapport_facteurs"), "fermeture.R"),
            appels = identical(appels, rep("construire_table.R", 3L)),
            usage = !any(grepl("\"best_estimate\"", code[["fermeture.R"]], fixed = TRUE)),
            expression = sum(vapply(code, function(l) sum(grepl("setdiff(segmentation, if (\"table_unique\" %in% noms) \"sexe\")", l, fixed = TRUE)), 0L)) == 1L))
})

# --- J. mention de la zone fermée sous un usage best estimate (#541) ---------------------

# Constructions de la section : best estimate déclaré, table fermée (XB) ;
# même plan sous un autre usage (XP), sous l'usage vide (X0, section A) ;
# best estimate sans fermeture (XBN) ; autre usage sans fermeture (XPN) ;
# best estimate sans table finale (XBT : ni positionnement, ni fermeture) ;
# table unique par combinaison, best estimate (XBU) ; best estimate et
# tarification, marge non neutre (XQ, section A).
XB <- construire(plan_m(marge = NULL, usage = "best_estimate"))
XP <- construire(plan_m(marge = NULL, usage = "provisions_comptes_sociaux"))
XBN <- construire(plan_m(marge = NULL, fermeture = NULL, usage = "best_estimate"))
XPN <- construire(plan_m(marge = NULL, fermeture = NULL, usage = "tarification"))
XBT <- construire(plan_m(marge = NULL, fermeture = NULL, pos = NULL, usage = "best_estimate"))
XBU <- construire(plan_m(marge = NULL, table_unique = TU, usage = "best_estimate"))
drapeau_be <- function(x) x$fiche$validite_usage$mention_best_estimate_zone_fermee
MENTION_541 <- unname(tablexp:::MENTIONS_RAPPORT[["zone_fermee_best_estimate"]])
P_541 <- paste0("<p>", esc(MENTION_541), "</p>")
# Lignes du document (une par élément HTML, LF seul) et sections par
# identifiant.
lignes_doc <- function(x) strsplit(html(x), "\n", fixed = TRUE)[[1L]]
sections_doc <- function(l) {
  d <- grepl("^<section id=", l)
  ids <- sub("^<section id=\"([^\"]*)\">$", "\\1", l[d])
  split(l, factor(c("avant", ids)[cumsum(d) + 1L], levels = c("avant", ids)))
}

verifier("M22 (valeur calculée à la main) drapeau mention_best_estimate_zone_fermee (#541) : TRUE si et seulement si l'usage déclaré comprend best_estimate et x$table porte une zone fermée ; quatre cas (best estimate oui / non x zone fermée oui / non), sans table finale, usage vide, table unique par combinaison (zone_fermee à colonne sexe, cles sans sexe), best estimate avec tarification et marge ; logical unique, cinquième et dernier élément de fiche/validite_usage, après mention_l111_7 (mutation : condition sur le seul usage, ou sur la seule zone fermée)", tous(list(
  "best estimate, fermée" = isTRUE(drapeau_be(XB)) && !is.null(XB$table$zone_fermee),
  "best estimate, non fermée" = identical(drapeau_be(XBN), FALSE) && !is.null(XBN$table) && is.null(XBN$table$zone_fermee),
  "autre usage, fermée" = identical(drapeau_be(XP), FALSE) && !is.null(XP$table$zone_fermee),
  "autre usage, non fermée" = identical(drapeau_be(XPN), FALSE) && !is.null(XPN$table) && is.null(XPN$table$zone_fermee),
  "sans table finale" = identical(drapeau_be(XBT), FALSE) && is.null(XBT$table),
  "usage vide, fermée" = identical(drapeau_be(X0), FALSE) && !is.null(X0$table$zone_fermee) &&
    identical(X0$fiche$plan$validite_usage$usage_declare, character(0)),
  "table unique" = isTRUE(drapeau_be(XBU)) && "sexe" %in% names(XBU$table$zone_fermee) && !("sexe" %in% XBU$table$cles),
  "marge, tarification" = isTRUE(drapeau_be(XQ)) && !is.null(XQ$table$marge),
  forme = identical(names(XB$fiche$validite_usage), c("date_certification", "echeance_validite", "usage_declare",
                                                      "mention_l111_7", "mention_best_estimate_zone_fermee")))))
verifier("M23 (valeur calculée à la main) rendu (#541) : mention zone_fermee_best_estimate une seule fois dans le rapport figé, dans la section table_finale, après la dernière mention de zone fermée (phrase neutre, qui reste) et avant table_apres_marge, sous la table unique (deux lignes de zone_fermee) comme sous des tables par sexe ; absente dans les six autres cas ; drapeau restitué dans la section validite_usage ; aucun avertissement ni refus nouveau : avertissements, x$table et étapes identical() d'un usage à l'autre (mutation : mention par segment, ou choisie par lecture de l'usage dans le rendu)", {
  une <- function(x) {
    l <- lignes_doc(x); s <- sections_doc(l)$table_finale
    k <- which(s == P_541); h <- which(startsWith(s, "<p>Segment ") | startsWith(s, "<p>Table finale d'un sexe"))
    am <- which(s == paste0("<p>", esc(tablexp:::MENTIONS_RAPPORT[["table_apres_marge"]]), "</p>"))
    sum(l == P_541) == 1L && length(k) == 1L && length(h) >= 2L && max(h) < k && (!length(am) || k < am)
  }
  absente <- function(x) !grepl("Zone fermée et usage déclaré", html(x), fixed = TRUE)
  tous(list(
    presente = une(XB) && une(XBU) && une(XQ) && nrow(XBU$table$zone_fermee) == 2L,
    avant_marge = any(sections_doc(lignes_doc(XQ))$table_finale ==
                        paste0("<p>", esc(tablexp:::MENTIONS_RAPPORT[["table_apres_marge"]]), "</p>")),
    absente = all(vapply(list(XP, XBN, XPN, XBT, X0, XU0 = construire(plan_m(marge = NULL, table_unique = TU))),
                         absente, NA)),
    restitue = grepl("fiche/validite_usage/mention_best_estimate_zone_fermee",
                     section(html(XB), "validite_usage"), fixed = TRUE),
    avertissements = identical(XB$avertissements, XP$avertissements) && identical(XB$avertissements, X0$avertissements),
    calcul = identical(XB$table, XP$table) && identical(XB$etapes, XP$etapes)))
})
verifier("M24 (identité exacte) octets du rapport figé (#541) : sous le best estimate et une table fermée, la section table_finale est celle du même plan sous un autre usage, plus la seule ligne de la mention ; les autres sections sont identiques octet pour octet, hormis celles qui restituent le plan, la fiche et l'empreinte du résultat (identification, plan, validite_usage) ; même constat sous la table unique (mutation : mention ajoutée ailleurs, ou autre texte de la section modifié)", {
  compare <- function(xb, xp) {
    sb <- sections_doc(lignes_doc(xb)); sp <- sections_doc(lignes_doc(xp))
    tf <- sb$table_finale
    differentes <- names(sb)[!vapply(names(sb), function(n) identical(sb[[n]], sp[[n]]), NA)]
    identical(names(sb), names(sp)) && identical(tf[tf != P_541], sp$table_finale) && sum(tf == P_541) == 1L &&
      identical(differentes, c("identification", "plan", "validite_usage", "table_finale"))
  }
  tous(list(tables_par_sexe = compare(XB, XP),
            table_unique = compare(XBU, construire(plan_m(marge = NULL, table_unique = TU,
                                                          usage = "provisions_comptes_sociaux")))))
})
verifier("M25 (citation) mention zone_fermee_best_estimate (#541) : texte de regulatory-approfondi (commentaire 7679286036 de #541) au mot près, épinglé par son MD5 (3b46d9b6db86eaf58667d6b5d9374045, octets UTF-8 du texte du commentaire, mesuré à l'implémentation) ; apostrophes droites seules, guillemets U+00AB et U+00BB à espace ordinaire intérieure, exactement trois paires (C1 à C3) ; C1 sous-chaîne de l'introduction, C2 du point a), C3 du point b) de l'article 22, paragraphe 1, du règlement délégué (UE) 2015/35, dans le relevé figé de la couche texte de l'extrait versé (JO L 12 du 17.1.2015), après normalisation (U+2019 en U+0027 ; toute suite de blancs en une espace) ; paragraphe 1 complet dans le relevé (introduction, points a) à e), alinéa final, une ligne chacun, texte non vide) ; identique sous les deux états de départ (mutation : mot altéré dans le relevé ou dans le texte du moteur ; citation tronquée hors du relevé)", {
  f <- tempfile(); writeBin(charToRaw(enc2utf8(MENTION_541)), f)
  md5 <- unname(tools::md5sum(f)); unlink(f)
  norm <- function(t) gsub("[[:space:]]+", " ", gsub("’", "'", t, fixed = TRUE))
  u <- utf8ToInt(MENTION_541)
  ouv <- which(u == 0xABL); fer <- which(u == 0xBBL)
  citations <- if (length(ouv) == length(fer) && all(ouv < fer))
    vapply(seq_along(ouv), function(i) intToUtf8(u[(ouv[i] + 2L):(fer[i] - 2L)]), "") else character(0)
  r <- lire_releve_joue(RELEVE_JOUE)$lignes
  a22 <- r[r$article == "22" & r$paragraphe == "1" & grepl("rd-2015-35_art22", r$piece, fixed = TRUE), , drop = FALSE]
  parties <- c("introduction", "point_a", "point_b", "point_c", "point_d", "point_e", "alinea_final")
  texte <- function(a) { t <- a22$texte[a22$alinea == a]; if (length(t) == 1L) norm(t) else NA_character_ }
  dans <- function(c, a) !is.na(texte(a)) && grepl(norm(c), texte(a), fixed = TRUE)
  tous(list(
    md5 = identical(md5, "3b46d9b6db86eaf58667d6b5d9374045"),
    apostrophes = !any(u %in% c(0x2019L, 0x2018L, 0x00A0L, 0x202FL)),
    guillemets = length(ouv) == 3L && length(fer) == 3L && all(u[ouv + 1L] == 32L) && all(u[fer - 1L] == 32L) &&
      length(citations) == 3L,
    complet = identical(sort(a22$alinea), sort(parties)) && !anyDuplicated(a22$alinea) && all(nzchar(a22$texte)),
    c1 = length(citations) == 3L && dans(citations[1L], "introduction") &&
      startsWith(citations[1L], "Des hypothèses ne sont considérées comme réalistes"),
    c2 = length(citations) == 3L && dans(citations[2L], "point_a"),
    c3 = length(citations) == 3L && dans(citations[3L], "point_b"),
    etats = identical(unname(tablexp:::selon_etat_de(tablexp:::MENTIONS_RAPPORT_PAR_ETAT_DE, "contrat")[["zone_fermee_best_estimate"]]),
                      MENTION_541)))
})

# --- K. nature apres_marge de coherence_regularite (#540) --------------------------------
#
# Spécification d'actuary-approfondi (commentaire 7677419103 de #540,
# témoins T1 à T8) ; décisions B1 (a) et B2 (a) du mainteneur (M958, M959) ;
# ADR 0024, annotation du 13/12/2026 (cinquième), (b) et (c). Appels directs
# de calculer_coherence_regularite() sur des tables écrites à la main
# (valeurs décimales simples, comparaisons sans ambiguïté d'arrondi), et
# constructions par construire_table() sur le jeu de la section A.

COH_HF <- list(tables_reference = character(0), plage_ages = c(40, 90), ordres = 1, ordre_variable = "sexe",
               ordre_superieur = "H", ordre_inferieur = "F")
# Table (liste axes, cles, valeurs) à deux segments H et F, âges `ages`,
# états par âge ; lignes entrelacées (H, F, H, F, ...) si `entrelace`.
table_hf <- function(qh, qf, eh = rep("estimee", length(qh)), ef = rep("estimee", length(qf)), ages = 60 + seq_along(qh) - 1,
                     entrelace = FALSE) {
  v <- data.frame(transition = "vivant_deces", sexe = rep(c("H", "F"), each = length(ages)), age = as.integer(c(ages, ages)),
                  qx = c(qh, qf), etat = c(eh, ef), stringsAsFactors = FALSE)
  if (entrelace) v <- v[order(v$age, v$sexe == "F"), ]
  rownames(v) <- NULL
  list(cles = c("transition", "sexe"), valeurs = v)
}
# Appel direct : table construite = table avant marge sur la plage.
cm <- function(avant, apres, variable = "sexe", sup = "H", inf = "F") {
  tc <- avant$valeurs[c("sexe", "age", "qx")]
  tablexp:::calculer_coherence_regularite(tc, list(), "sexe", as.double(range(tc$age)), 1, variable, sup, inf,
                                          "dernier_anniversaire", marge_tables = list(avant = avant, apres = apres))
}
am_lignes <- function(r) r$resultat$ordre_segments[r$resultat$ordre_segments$nature == "apres_marge", , drop = FALSE]
dg <- function(r) unlist(r$diagnostics[c("apres_marge_ordre_segments_en_defaut", "apres_marge_inversions",
                                         "apres_marge_defauts_leves", "apres_marge_ordre_segments_sans_objet")])

verifier("M26 T3 (valeur calculée à la main) inversion construite à un âge : avant H = (0,10 ; 0,20 ; 0,30), F = (0,05 ; 0,15 ; 0,25) (H >= F partout) ; après F x 1,25 = (0,0625 ; 0,1875 ; 0,3125) : seul l'âge 62 en défaut, une inversion, aucun défaut levé ; synthèse produite, 3 âges examinés, « 62 » ; aucune ligne apres_marge dans ages, coherence ni regularite (mutation : inégalité évaluée sur la table avant marge)", {
  r <- cm(table_hf(c(0.10, 0.20, 0.30), c(0.05, 0.15, 0.25)), table_hf(c(0.10, 0.20, 0.30), c(0.0625, 0.1875, 0.3125)))
  d <- am_lignes(r); s <- r$resultat$ordre_segments_synthese
  s <- s[s$nature == "apres_marge", ]
  tous(list(lignes = identical(d$age, 60:62) && identical(d$inegalite_verifiee, c(TRUE, TRUE, FALSE)),
            g = identical(d$g_inferieure, c(0.0625, 0.1875, 0.3125)) && identical(d$g_superieure, c(0.10, 0.20, 0.30)),
            synthese = nrow(s) == 1L && identical(s$ages_examines, 3L) && identical(s$ages_en_defaut, 1L) &&
              identical(s$liste_ages_en_defaut, "62") && identical(s$etat, "produite"),
            diagnostics = identical(dg(r), c(apres_marge_ordre_segments_en_defaut = 1L, apres_marge_inversions = 1L,
                                             apres_marge_defauts_leves = 0L, apres_marge_ordre_segments_sans_objet = 0L)),
            c3_seul = !any(c(r$resultat$ages$nature, r$resultat$coherence$nature, r$resultat$regularite$nature) == "apres_marge")))
})
verifier("M27 T4 (valeur calculée à la main) défaut levé : avant H = (0,10 ; 0,20), F = (0,12 ; 0,15) (défaut à 60) ; après F x 0,8 = (0,096 ; 0,12) : aucun âge en défaut, un défaut levé, aucune inversion (mutation : décomptes inversion et levée échangés)", {
  r <- cm(table_hf(c(0.10, 0.20), c(0.12, 0.15)), table_hf(c(0.10, 0.20), c(0.12, 0.15) * 0.8))
  tous(list(lignes = identical(am_lignes(r)$inegalite_verifiee, c(TRUE, TRUE)),
            diagnostics = identical(dg(r), c(apres_marge_ordre_segments_en_defaut = 0L, apres_marge_inversions = 0L,
                                             apres_marge_defauts_leves = 1L, apres_marge_ordre_segments_sans_objet = 0L))))
})
verifier("M28 T6 (valeur calculée à la main) états mélangés par âge (M956) : lignes entrelacées (H, F par âge), états différents d'un âge à l'autre et d'un segment à l'autre : etat_superieure et etat_inferieure de chaque ligne apres_marge égaux à l'état du segment à cet âge, q de même (mutation : état du premier âge recyclé ; lignes lues dans l'ordre sans regroupement par segment)", {
  eh <- c("estimee", "remplacee", "extrapolee", "fin_de_table"); ef <- c("estimee", "estimee", "remplacee", "extrapolee")
  qh <- c(0.10, 0.20, 0.40, 1); qf <- c(0.05, 0.25, 0.30, 0.90)
  av <- table_hf(qh, qf, eh, ef, entrelace = TRUE); ap <- table_hf(qh, qf * 1.1, eh, ef, entrelace = TRUE)
  d <- am_lignes(cm(av, ap))
  tous(list(entrelace = identical(av$valeurs$sexe[1:2], c("H", "F")),
            etats = identical(d$etat_superieure, eh) && identical(d$etat_inferieure, ef),
            q = identical(d$g_superieure, qh) && identical(d$g_inferieure, qf * 1.1) && identical(d$age, 60:63)))
})
verifier("M29 (erreur de programmation) tables avant et après marge aux âges différents, table après marge ou table avant marge sans colonne age ou sans colonne qx, valeurs NULL : arrêt préfixé dans chaque cas (mutation : contrôle des clés retiré ; présence des colonnes testée sur un seul des deux côtés, ou après le sous-ensemble)", {
  av <- table_hf(c(0.1, 0.2), c(0.05, 0.1))
  sans <- function(col) { x <- av; x$valeurs[[col]] <- NULL; x }
  # Table de travail tirée de la table intacte (cm() la tire de la table avant marge).
  appel <- function(avant, apres) {
    tc <- av$valeurs[c("sexe", "age", "qx")]
    tablexp:::calculer_coherence_regularite(tc, list(), "sexe", as.double(range(tc$age)), 1, "sexe", "H", "F",
                                            "dernier_anniversaire", marge_tables = list(avant = avant, apres = apres))
  }
  cas <- list(ages = list(av, table_hf(c(0.1, 0.2), c(0.05, 0.1), ages = 61:62)), sans_age = list(av, sans("age")),
              sans_qx = list(av, sans("qx")), valeurs_nulles = list(av, list(cles = av$cles, valeurs = NULL)),
              avant_sans_age = list(sans("age"), av), avant_sans_qx = list(sans("qx"), av))
  ok <- vapply(cas, function(k) {
    e <- erreur_de(appel(k[[1L]], k[[2L]]))
    !is.null(e) && grepl("calculer_coherence_regularite() : tables avant et apr", conditionMessage(e), fixed = TRUE)
  }, NA)
  if (all(ok)) TRUE else sprintf("arrêt non préfixé : %s", paste(names(ok)[!ok], collapse = ", "))
})

XC0 <- construire(plan_m(marge = NULL, coherence = COH_HF))
XCN <- construire(plan_m(marge = mg(facteur = c(1, 1)), coherence = COH_HF))
XCQ <- construire(plan_m(coherence = COH_HF))
verifier("M30 T1 et T8 (identité exacte) marge neutre : nature apres_marge présente (B2), lignes de ordre_segments identical() à celles de la nature finale hors colonne nature, aucune inversion ni défaut levé ; sans l'étape marge : aucune nature apres_marge, ni ligne de parametres/tables, ni statut, ni diagnostic apres_marge_* ; ordre_segments de la nature finale identique avec et sans marge neutre ; appel direct sans marge_tables identical() à l'appel avec marge_tables = NULL (mutation : nature déclenchée par une marge non neutre seulement)", {
  c0 <- XC0$etapes$coherence_regularite; cn <- XCN$etapes$coherence_regularite
  d <- cn$resultat$ordre_segments
  fi <- d[d$nature == "finale", ]; ap <- d[d$nature == "apres_marge", ]
  rownames(fi) <- rownames(ap) <- NULL; ap$nature <- "finale"
  tc <- XCQ$etapes$positionnement$resultat$table_positionnee
  direct <- function(...) tablexp:::calculer_coherence_regularite(tc, list(), "sexe", c(40, 90), 1, "sexe", "H", "F",
                                                                 "dernier_anniversaire", finale = XC0$table, ...)
  tous(list(presente = nrow(ap) > 0L && identical(ap, fi),
            decomptes = identical(unname(dg(cn)), c(sum(!fi$inegalite_verifiee), 0L, 0L, 0L)),
            sans = !any(c(c0$resultat$ordre_segments$nature, c0$resultat$ordre_segments_synthese$nature,
                          c0$parametres$tables$nature, c0$parametres$statuts$nature) == "apres_marge") &&
              !any(startsWith(names(c0$diagnostics), "apres_marge")),
            finale = identical(c0$resultat$ordre_segments, `rownames<-`(d[d$nature != "apres_marge", ], NULL)),
            direct = identical(direct(), direct(marge_tables = NULL))))
})
verifier("M31 T2 (valeur calculée à la main) facteurs égaux avec plafonnement (échelle qx, k = 4 sur H et F) : aucune inversion ; aux âges où les deux q sont portés à 1, écart nul et inégalité vérifiée (égalités) ; au moins un tel âge (mutation : comparaison stricte >)", {
  x <- construire(plan_m(marge = mg(facteur = c(4, 4)), coherence = COH_HF))
  cc <- x$etapes$coherence_regularite
  d <- am_lignes(cc)
  un <- d$g_superieure == 1 & d$g_inferieure == 1
  tous(list(inversions = identical(cc$diagnostics$apres_marge_inversions, 0L), plafonnes = any(un),
            egalites = all(d$ecart[un] == 0) && all(d$inegalite_verifiee[un])))
})
verifier("M32 (valeur calculée à la main) plan de R25 sur ce jeu (H x 1, F x 1,2, échelle qx) : lignes apres_marge = âges communs de la nature finale ; q lus dans x$table (après marge) ; inégalité recalculée ; inversions = âges vrais avant (nature finale) et faux après, défauts levés = l'inverse ; ligne apres_marge de parametres/tables (nom NOM_TABLE_APRES_MARGE) après la nature finale ; statuts de nature apres_marge en dernier (inegalite_verifiee, puis etat_superieure et etat_inferieure, #550) (mutation : q lus dans la table avant marge)", {
  cc <- XCQ$etapes$coherence_regularite
  d <- cc$resultat$ordre_segments
  fi <- d[d$nature == "finale", ]; ap <- d[d$nature == "apres_marge", ]
  v <- XCQ$table$valeurs
  q <- function(s, a) v$qx[match(paste(s, a), paste(v$sexe, v$age))]
  tous(list(ages = identical(ap$age, fi$age),
            q = identical(ap$g_superieure, q("H", ap$age)) && identical(ap$g_inferieure, q("F", ap$age)),
            inegalite = identical(ap$inegalite_verifiee, ap$g_superieure >= ap$g_inferieure),
            decomptes = identical(cc$diagnostics$apres_marge_inversions, sum(fi$inegalite_verifiee & !ap$inegalite_verifiee)) &&
              identical(cc$diagnostics$apres_marge_defauts_leves, sum(!fi$inegalite_verifiee & ap$inegalite_verifiee)),
            tables = identical(cc$parametres$tables$nature, c("construite", "finale", "apres_marge")) &&
              identical(cc$parametres$tables$nom[3L], tablexp:::NOM_TABLE_APRES_MARGE),
            statut = identical(`rownames<-`(utils::tail(cc$parametres$statuts, 3L), NULL),
                               tablexp:::STATUTS_APRES_MARGE_COHERENCE)))
})
verifier("M33 T5 (valeur calculée à la main) table unique (combinaison en l_x, clés sans sexe) : ordre sur sexe -> ligne de synthèse apres_marge sans_objet, aucune ligne apres_marge dans ordre_segments, diagnostic apres_marge_ordre_segments_sans_objet = 1 ; ligne apres_marge de parametres/tables après la nature unique (mutation : ordre sur sexe évalué sur la table unique)", {
  x <- construire(plan_m(marge = mg(echelle = "intensite", cle_sexe = character(0), facteur = 0.9,
                                    provenance_facteur = "abattement déclaré"), table_unique = TU, coherence = COH_HF))
  cc <- x$etapes$coherence_regularite
  s <- cc$resultat$ordre_segments_synthese
  tous(list(synthese = identical(s$etat[s$nature == "apres_marge"], "sans_objet"),
            detail = !any(cc$resultat$ordre_segments$nature == "apres_marge"),
            diagnostics = identical(unname(dg(cc)), c(0L, 0L, 0L, 1L)),
            tables = identical(cc$parametres$tables$nature, c("construite", "finale", "unique", "apres_marge"))))
})
verifier("M34 (identité exacte) marge sans fermeture : colonnes etat_superieure et etat_inferieure dans ordre_segments (états de x$table), aucune colonne etat dans ages (C3 seulement) ; sans marge ni fermeture, ordre_segments sans colonne d'état (mutation : colonnes d'état de ages ajoutées par la nature apres_marge)", {
  x <- construire(plan_m(fermeture = NULL, coherence = COH_HF))
  x0 <- construire(plan_m(marge = NULL, fermeture = NULL, coherence = COH_HF))
  r <- x$etapes$coherence_regularite$resultat; r0 <- x0$etapes$coherence_regularite$resultat
  ap <- r$ordre_segments[r$ordre_segments$nature == "apres_marge", ]
  tous(list(etat = all(c("etat_superieure", "etat_inferieure") %in% names(r$ordre_segments)) &&
              all(ap$etat_superieure == "estimee") && all(is.na(r$ordre_segments$etat_superieure[r$ordre_segments$nature == "construite"])),
            ages = !("etat" %in% names(r$ages)) && identical(r$ages, r0$ages),
            sans = !any(c("etat_superieure", "etat_inferieure") %in% names(r0$ordre_segments))))
})

# T7 : clés naturelles (ADR 0024, point 9.1, annotation du 13/12/2026
# (cinquième), (c)) et réserve d'actuary sur `autres` (libellé).
XC4 <- construire(plan_m(marge = mg(cle_sexe = c("H", "F", "H", "F"), cle_segment = c("a", "a", "b", "b"),
                                    facteur = c(1, 1.1, 0.9, 1.2), provenance_facteur = rep("choix", 4L)),
                         fermeture = FS, segmentation = c("sexe", "segment"),
                         coherence = modifier(COH_HF, ordre_variable = c("sexe", "segment"), ordre_superieur = c("H", "a"),
                                              ordre_inferieur = c("F", "b"))), JEU_S, ROLES_S)
verifier("M35 T7 (valeur calculée à la main) clés naturelles CLES_NATURELLES_COHERENCE : unicité (anyDuplicated() nul) de ordre_segments et de ordre_segments_synthese sous R25 sur ce jeu, sous la marge neutre, sous la table unique et sous un plan à sexe et segment (quatre tables, deux ordres) ; cas adverse : la clé amputée de autres ou de nature entre en collision sur le plan à sexe et segment (témoin)", {
  K <- tablexp:::CLES_NATURELLES_COHERENCE
  un <- function(x) { r <- x$etapes$coherence_regularite$resultat
    anyDuplicated(r$ordre_segments[K$ordre_segments]) == 0L &&
      anyDuplicated(r$ordre_segments_synthese[K$ordre_segments_synthese]) == 0L }
  r <- XC4$etapes$coherence_regularite$resultat
  ampute <- function(sans) anyDuplicated(r$ordre_segments[setdiff(K$ordre_segments, sans)]) > 0L
  tous(list(cles = identical(K$ordre_segments_synthese, setdiff(K$ordre_segments, "age")),
            unicite = un(XCQ) && un(XCN) && un(XC4),
            quatre = all(c("finale", "apres_marge") %in% r$ordre_segments_synthese$nature) &&
              sum(r$ordre_segments_synthese$nature == "apres_marge") == 4L,
            temoin = ampute("autres") && ampute("nature")))
})
verifier("M36 T7 (valeur calculée à la main, cas adverse) réserve d'actuary sur autres : modalités de segment contenant « ; » et « = » (« a ; sexe = H » et « a ») : aucune collision de clé par construire_table(), la segmentation du plan (sexe, segment) ne laissant qu'une autre variable dans le libellé ; collision mesurée par appel direct de la fonction d'étape sous une segmentation à trois variables, que valider_plan() refuse (motif segmentation_invalide) (mutation : libellé de autres sans le nom de la variable)", {
  j <- JEU_S; j$segment[j$segment == "b"] <- "a ; sexe = H"
  p <- plan_m(marge = mg(cle_sexe = c("H", "F", "H", "F"), cle_segment = c("a", "a", "a ; sexe = H", "a ; sexe = H"),
                         facteur = c(1, 1.1, 0.9, 1.2), provenance_facteur = rep("choix", 4L)),
              fermeture = modifier(FS, cle_segment = c("a", "a", "a ; sexe = H", "a ; sexe = H")),
              segmentation = c("sexe", "segment"), coherence = COH_HF)
  x <- construire(p, j, ROLES_S)
  K <- tablexp:::CLES_NATURELLES_COHERENCE
  r <- x$etapes$coherence_regularite$resultat
  # Trois variables (hors plan) : v1 = « m ; v2 = n », v2 = « o » et v1 = « m », v2 = « n ; v2 = o » donnent le
  # même libellé « v1 = m ; v2 = n ; v2 = o ».
  t3 <- data.frame(s = rep(c("H", "F"), each = 4L), v1 = rep(c("m ; v2 = n", "m"), each = 2L, times = 2L),
                   v2 = rep(c("o", "n ; v2 = o"), each = 2L, times = 2L), age = rep(60:61, 4L),
                   qx = c(0.2, 0.3, 0.2, 0.3, 0.1, 0.2, 0.1, 0.2), stringsAsFactors = FALSE)
  r3 <- tablexp:::calculer_coherence_regularite(t3, list(), c("s", "v1", "v2"), c(60, 61), 1, "s", "H", "F",
                                                "dernier_anniversaire")$resultat
  pr <- refus_de(valider_plan(modifier(plan_m(), segmentation = c("sexe", "segment", "v1"))))
  tous(list(autres = all(c("segment = a", "segment = a ; sexe = H") %in% r$ordre_segments$autres),
            unicite = anyDuplicated(r$ordre_segments[K$ordre_segments]) == 0L &&
              anyDuplicated(r$ordre_segments_synthese[K$ordre_segments_synthese]) == 0L,
            collision_hors_plan = length(unique(r3$ordre_segments_synthese$autres)) == 1L &&
              anyDuplicated(r3$ordre_segments_synthese[K$ordre_segments_synthese]) > 0L,
            refus = !is.null(pr) && identical(pr$motif, "segmentation_invalide")))
})
verifier("M37 (valeur calculée à la main, littéral) textes visés : mention coherence_marge et statut de inegalite_verifiee de nature apres_marge au mot près (points 6 et 5 de la spécification d'actuary-approfondi, commentaire 7677419103 de #540), mention révisée sur un mot (« (table/valeurs) » au lieu de « (x$table) », visa d'actuary) ; mention présente une fois dans la section etape_coherence_regularite sous la marge (mutation : texte de B59 conservé)", {
  mention <- paste(
    "Marge au plan (table/marge) : les natures finale et unique de cette étape portent sur la table avant marge ;",
    "la nature apres_marge évalue l'ordre entre segments (Lignes directrices, chap. 4, II.3) sur la table après",
    "marge (table/valeurs) et dénombre les inversions créées et les défauts levés par la marge. Sous des facteurs",
    "égaux, l'ordre est conservé au sens large, des égalités étant possibles aux âges portés à 1 ; sous des",
    "facteurs différents, une inversion est possible. La croissance, les différences et la régularité ne sont",
    "pas réévaluées après la marge.")
  statut <- paste(
    "résultat exact sur les valeurs enregistrées de la table après marge (x$table), à tables fixées : inégalité",
    "g_x(a) >= g_x(b) pour l'ordre déclaré (Lignes directrices, chap. 4, II.3), aux âges communs aux deux",
    "segments ; la table après marge est un écart déclaré à l'estimation (table/marge) ; sous des facteurs égaux,",
    "l'ordre de la table avant marge est conservé au sens large (transformation croissante commune : exact en",
    "double précision sous l'échelle qx, l'arrondi correct de la multiplication étant monotone ; en arithmétique",
    "exacte sous l'échelle intensite, la monotonie de log1p et expm1 en double précision n'étant pas garantie par",
    "la norme IEEE 754), des égalités étant possibles aux âges portés à 1 ; sous des facteurs différents, une",
    "inversion est possible ; croissance, différences et régularité non réévaluées après marge ; aucun verdict")
  m <- tablexp:::MENTIONS_RAPPORT[["coherence_marge"]]
  h <- section(html(XCQ), "etape_coherence_regularite")
  tous(list(mention = identical(enc2utf8(m), enc2utf8(mention)),
            statut = identical(enc2utf8(tablexp:::STATUTS_APRES_MARGE_COHERENCE$statut[1L]), enc2utf8(statut)),
            rendu = compter(esc(m), h) == 1L))
})
verifier("M38 (identité exacte ; correction Q2 d'actuary) noms de parametres/tables sous la marge : nature finale -> NOM_TABLE_FINALE_AVANT_MARGE (plan de R25 sur ce jeu, marge neutre comprise) ; sous la table unique, natures finale et unique -> NOM_TABLE_FINALE_PAR_SEXE_AVANT_MARGE et NOM_TABLE_UNIQUE_AVANT_MARGE ; sans marge, NOM_TABLE_FINALE et NOM_TABLE_UNIQUE inchangés ; textes au mot près (mutation : noms d'origine conservés sous la marge)", {
  nom <- function(x) x$etapes$coherence_regularite$parametres$tables$nom
  u <- construire(plan_m(marge = mg(echelle = "intensite", cle_sexe = character(0), facteur = 0.9,
                                    provenance_facteur = "abattement déclaré"), table_unique = TU, coherence = COH_HF))
  u0 <- construire(plan_m(marge = NULL, table_unique = TU, coherence = COH_HF))
  V <- function(n) enc2utf8(getFromNamespace(n, "tablexp"))
  tous(list(r25 = identical(nom(XCQ)[2L], tablexp:::NOM_TABLE_FINALE_AVANT_MARGE) &&
              identical(nom(XCN)[2L], tablexp:::NOM_TABLE_FINALE_AVANT_MARGE),
            unique = identical(nom(u)[2:3], c(tablexp:::NOM_TABLE_FINALE_PAR_SEXE_AVANT_MARGE, tablexp:::NOM_TABLE_UNIQUE_AVANT_MARGE)),
            sans = identical(nom(XC0)[2L], tablexp:::NOM_TABLE_FINALE) &&
              identical(nom(u0)[2:3], c(tablexp:::NOM_TABLE_FINALE_PAR_SEXE, tablexp:::NOM_TABLE_UNIQUE)),
            textes = identical(V("NOM_TABLE_FINALE_AVANT_MARGE"),
                               enc2utf8("table finale avant marge (x$table est la table après marge), zone fermée comprise")) &&
              identical(V("NOM_TABLE_FINALE_PAR_SEXE_AVANT_MARGE"), enc2utf8(paste(
                "tables finales par sexe (recalculées depuis les étapes ; x$table est la table unique construite par l'outil",
                "après marge), zone fermée comprise"))) &&
              identical(V("NOM_TABLE_UNIQUE_AVANT_MARGE"), enc2utf8(paste(
                "table unique construite par l'outil avant marge (x$table est la table après marge), combinaison des tables",
                "finales par sexe")))))
})

# T8 : statuts E2.20 des colonnes d'état sous la marge (#550 ; textes T1 à T5
# d'actuary-approfondi, commentaire 7705406959 de #550, mot pour mot ; T2 sous
# la lecture intermédiaire de la règle A2, M982 ; T3, M984) et des colonnes
# etat_superieure et etat_inferieure de ordre_segments des natures finale et
# unique (#557 ; textes F0, F1, F2, U0 et U1 de la spécification
# d'actuary-approfondi, étape (0′) de B62, mot pour mot ; M980 levée par
# #557).
T1_550 <- paste("état de l'âge dans la table finale avant marge (estimee, remplacee, extrapolee, fin_de_table), recopié de",
                "cette table (x$table est la table après marge ; la marge ne change que qx et intensite, la colonne etat",
                "est identique dans les deux tables) ; NA sur les lignes des natures construite et reference")
T2_550 <- paste("état de l'âge dans la table finale du sexe (estimee, remplacee, extrapolee, fin_de_table), recopié des",
                "tables finales par sexe ; NA sur les lignes des natures construite et reference ; sur les lignes de",
                "nature unique, état de la table unique construite par l'outil (statut de nature unique)")
T3_550 <- paste("état de l'âge dans la table unique construite par l'outil avant marge, recopié de cette table (x$table est",
                "la table après marge ; la marge ne change que qx et intensite, la colonne etat est identique dans les",
                "deux tables) : fin_de_table au plus grand ω ; sinon l'état le plus éloigné de l'observation parmi les",
                "sexes qui contribuent à l'âge ; estimee : la valeur ne dépend que de valeurs à l'état estimee des",
                "tables finales par sexe ; NA sur les lignes des natures construite et reference")
T45_550 <- function(col) paste0(
  "état de l'âge (estimee, remplacee, extrapolee, fin_de_table) dans la table après marge (x$table), pour le ",
  "segment de la modalité de la colonne ", col, ", lu âge par âge dans sa colonne etat, identique à celle de la ",
  "table avant marge (la marge ne change que qx et intensite) ; l'état de marge de l'âge (inchangee, un_conserve, ",
  "plafonnee, arrondie_un, transformee) n'y figure pas : il est restitué par l'étape marge ",
  "(etapes/marge/resultat/valeurs_marge, colonne etat_marge)")
F_557 <- function(table, lecture, col) paste0(
  "état de l'âge (estimee, remplacee, extrapolee, fin_de_table) dans ", table, ", pour le segment de la ",
  "modalité de la colonne ", col, ", lu âge par âge dans ", lecture,
  " ; NA sur les lignes des natures construite et reference")
F0_557 <- function(col) F_557("la table finale (x$table)", "sa colonne etat", col)
F1_557 <- function(col) F_557("la table finale avant marge", paste(
  "sa colonne etat (x$table est la table après marge ; la marge ne change que qx et intensite, la colonne etat est",
  "identique dans les deux tables)"), col)
F2_557 <- function(col) F_557("la table finale du sexe",
                              "la colonne etat des tables finales par sexe (recalculées depuis les étapes)", col)
U_557 <- function(table, parenthese, col) F_557(table, paste0(
  "sa colonne etat (", parenthese, "règle de l'état : statut de la colonne etat de nature unique, table ages) ; ",
  "lignes présentes seulement pour un ordre déclaré sur la variable segment (ordre déclaré sur sexe : ligne de ",
  "synthèse sans_objet, aucune ligne)"), col)
U0_557 <- function(col) U_557("la table unique construite par l'outil (x$table)", "", col)
U1_557 <- function(col) U_557("la table unique construite par l'outil avant marge", paste0(
  "x$table est la table après marge ; la marge ne change que qx et intensite, la colonne etat est identique dans ",
  "les deux tables ; "), col)
st_ <- function(x, tb, gr, nat) {
  s <- x$etapes$coherence_regularite$parametres$statuts
  s$statut[s$table == tb & s$grandeur == gr & s$nature == nat]
}
XCU <- construire(plan_m(marge = mg(echelle = "intensite", cle_sexe = character(0), facteur = 0.9,
                                    provenance_facteur = "abattement déclaré"), table_unique = TU, coherence = COH_HF))
XCU0 <- construire(plan_m(marge = NULL, table_unique = TU, coherence = COH_HF))
verifier("M39 T8 (littéral) textes T1 à T5 de #550 et F1, F2, U1 de #557 au mot près : sous la marge sans table unique (plan de R25 sur ce jeu, marge neutre comprise), etat de nature finale = T1, etat_superieure et etat_inferieure de nature finale = F1 ; sous la table unique et la marge, etat de nature finale = T2, etat de nature unique = T3, etat_superieure et etat_inferieure de nature finale = F2 et de nature unique = U1 ; lignes etat_superieure (T4) puis etat_inferieure (T5) de nature apres_marge juste après inegalite_verifiee, une fois chacune ; lignes etat_superieure puis etat_inferieure des natures finale et unique juste après leur inegalite_verifiee, une fois chacune (mutation : texte d'origine conservé sous la marge ; colonnes inversées ; F0 sous la table unique ; U0 sous la marge)", {
  U <- function(x) enc2utf8(x)
  sa <- function(x) { s <- x$etapes$coherence_regularite$parametres$statuts; s[s$nature == "apres_marge", ] }
  ordre_am <- function(x) identical(sa(x)$grandeur, c("inegalite_verifiee", "etat_superieure", "etat_inferieure"))
  # Lignes ordre_segments d'une nature : inegalite_verifiee, etat_superieure,
  # etat_inferieure, dans cet ordre et consécutives.
  ordre_os <- function(x, nat) {
    s <- x$etapes$coherence_regularite$parametres$statuts
    i <- which(s$nature == nat & s$table == "ordre_segments")
    identical(s$grandeur[i], c("inegalite_verifiee", "etat_superieure", "etat_inferieure")) && identical(diff(i), c(1L, 1L))
  }
  os_ <- function(x, nat, f) identical(U(st_(x, "ordre_segments", "etat_superieure", nat)), U(f("superieure"))) &&
    identical(U(st_(x, "ordre_segments", "etat_inferieure", nat)), U(f("inferieure")))
  tous(list(t1 = identical(U(st_(XCQ, "ages", "etat", "finale")), U(T1_550)) &&
              identical(U(st_(XCN, "ages", "etat", "finale")), U(T1_550)),
            t2 = identical(U(st_(XCU, "ages", "etat", "finale")), U(T2_550)) &&
              identical(U(tablexp:::STATUT_ETAT_FINALE_PAR_SEXE), U(T2_550)),
            t3 = identical(U(st_(XCU, "ages", "etat", "unique")), U(T3_550)),
            t4 = identical(U(st_(XCQ, "ordre_segments", "etat_superieure", "apres_marge")), U(T45_550("superieure"))) &&
              identical(U(st_(XCU, "ordre_segments", "etat_superieure", "apres_marge")), U(T45_550("superieure"))),
            t5 = identical(U(st_(XCQ, "ordre_segments", "etat_inferieure", "apres_marge")), U(T45_550("inferieure"))),
            ordre = ordre_am(XCQ) && ordre_am(XCN) && ordre_am(XCU),
            f1 = os_(XCQ, "finale", F1_557) && os_(XCN, "finale", F1_557),
            f2 = os_(XCU, "finale", F2_557),
            u1 = os_(XCU, "unique", U1_557),
            ordre_os = ordre_os(XCQ, "finale") && ordre_os(XCN, "finale") && ordre_os(XCU, "finale") &&
              ordre_os(XCU, "unique")))
})
verifier("M40 T8 (identité exacte) sans marge, statuts inchangés par #550 : sans table unique, parametres/statuts = STATUTS_COHERENCE_REGULARITE puis STATUTS_FINALE_COHERENCE (texte d'origine de etat, « recopié de x$table » ; etat_superieure et etat_inferieure = F0, #557) ; sous la table unique, etat de nature unique = texte d'origine de STATUTS_UNIQUE_COHERENCE, etat_superieure et etat_inferieure de nature finale = F2 et de nature unique = U0 (#557) ; sous la marge, seules les lignes etat, etat_superieure et etat_inferieure des natures finale (sans table unique) et unique diffèrent, et les trois lignes apres_marge s'ajoutent (mutation : variante « avant marge » choisie sans marge)", {
  s <- function(x) x$etapes$coherence_regularite$parametres$statuts
  base <- rbind(tablexp:::STATUTS_COHERENCE_REGULARITE, tablexp:::STATUTS_FINALE_COHERENCE)
  su0 <- tablexp:::STATUTS_UNIQUE_COHERENCE
  hors_etat <- function(a) a[!(a$table == "ages" & a$grandeur == "etat") &
                               !(a$table == "ordre_segments" & a$nature %in% c("finale", "unique") &
                                   a$grandeur %in% c("etat_superieure", "etat_inferieure")), ]
  sq <- s(XCQ); su <- s(XCU); s0u <- s(XCU0)
  tous(list(sans = identical(s(XC0), base) &&
              identical(enc2utf8(st_(XC0, "ordre_segments", "etat_superieure", "finale")), enc2utf8(F0_557("superieure"))) &&
              identical(enc2utf8(st_(XC0, "ordre_segments", "etat_inferieure", "finale")), enc2utf8(F0_557("inferieure"))),
            unique = identical(st_(XCU0, "ages", "etat", "unique"), su0$statut[su0$table == "ages" & su0$grandeur == "etat"]) &&
              identical(enc2utf8(st_(XCU0, "ordre_segments", "etat_superieure", "finale")), enc2utf8(F2_557("superieure"))) &&
              identical(enc2utf8(st_(XCU0, "ordre_segments", "etat_inferieure", "finale")), enc2utf8(F2_557("inferieure"))) &&
              identical(enc2utf8(st_(XCU0, "ordre_segments", "etat_superieure", "unique")), enc2utf8(U0_557("superieure"))) &&
              identical(enc2utf8(st_(XCU0, "ordre_segments", "etat_inferieure", "unique")), enc2utf8(U0_557("inferieure"))),
            marge = identical(`rownames<-`(hors_etat(sq[sq$nature != "apres_marge", ]), NULL), `rownames<-`(hors_etat(base), NULL)) &&
              identical(`rownames<-`(hors_etat(su[su$nature != "apres_marge", ]), NULL), `rownames<-`(hors_etat(s0u), NULL)) &&
              nrow(sq) == nrow(base) + 3L && nrow(su) == nrow(s0u) + 3L))
})
verifier("M41 T8 (identité exacte) états mélangés par âge sous le plan de R25 sur ce jeu (les colonnes que décrivent T4 et T5) : etat_superieure et etat_inferieure de chaque ligne apres_marge égaux à la colonne etat de x$table (après marge) au segment et à l'âge, et à la colonne etat de la table finale avant marge (lignes de nature finale de même âge) ; au moins deux états distincts sur chaque colonne (mutation : état du premier âge recyclé)", {
  d <- XCQ$etapes$coherence_regularite$resultat$ordre_segments
  ap <- d[d$nature == "apres_marge", ]; fi <- d[d$nature == "finale", ]
  v <- XCQ$table$valeurs
  e <- function(s, a) v$etat[match(paste(s, a), paste(v$sexe, v$age))]
  tous(list(apres = identical(ap$etat_superieure, e("H", ap$age)) && identical(ap$etat_inferieure, e("F", ap$age)),
            avant = identical(ap$etat_superieure, fi$etat_superieure) && identical(ap$etat_inferieure, fi$etat_inferieure),
            melanges = length(unique(ap$etat_superieure)) >= 2L && length(unique(ap$etat_inferieure)) >= 2L))
})
