# -----------------------------------------------------------------------------
#  tests/unitaires/test_table_unique.R : étape `table_unique`, voie A
#  (combinaison des tables finales par sexe en q_x ou en l_x) et second
#  passage de table_finale() (issue #450 ; ADR 0022, points 1 à 5, 8 à 10, 12,
#  13 et 15 ; spécification d'actuary-approfondi, commentaire 7405257799 de
#  #450, § 2, § 5 et § 9, tests 1 à 6 ; E2.10, E2.27) ; cohérence de nature
#  unique (issue #492 ; ADR 0022, points 7 et 15.3 ; même spécification, § 6
#  et § 9, test 9 ; E2.12) ; voie B, population regroupée et structure par
#  sexe (issue #491 ; ADR 0022, points 2.2, 2.4, 5.2, 5.3, 6.4 (E-3) et 8.2 ;
#  même spécification, § 3 et § 9, test 7 ; E2.10) ; identité exacte à trois
#  groupes de la voie B (issue #500 ; même spécification, § 3 et § 9, test 7,
#  forme à trois groupes ; ADR 0022, point 6.4)
#
#  Natures des attendus (ADR 0007, point 11.4), nommées dans chaque test :
#  - valeur calculée à la main : catalogue, motifs, ordre des refus, états,
#    textes fixes, contre-exemples exacts de la spécification ;
#  - identité exacte (identical()) : tables égales en q_x, invariance de
#    x$table en L0 sous arrondi = aucun, x$table et table_finale() relue,
#    tables par sexe restituées, zone fermée, nature finale de la cohérence ;
#  - approximation numérique à tolérance déclarée : q^U = 0,6 q^H + 0,4 q^F,
#    q^U = pi q^H + (1 - pi) q^F, pi_{x0} = w, e et ä moyennes pi-pondérées,
#    q^U = q^F au-delà de omega_H, D / E^c = somme sur trois groupes de
#    s^g m^g à 1e-14 en relatif (tolérances mesurées, citées par test) ;
#  - résultat exact sur des entiers : témoin « table unique 2024 » (0 écart
#    sur 7 921 cellules).
#  Jeux : ceux de tests/unitaires/test_fermeture.R (agrégats écrits à la main,
#  loi de Gompertz-Makeham, table de référence écrite à la main), recopiés
#  ici ; tables embarquées TGH05, TGF05 et table unique 2024 pour le témoin ;
#  aucune étape aléatoire. Témoins de mutation : chaque test (N) nomme la
#  mutation qui le fait échouer (règle des témoins).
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
# Échappement d'echapper_html() (R/rapport.R) : &, <, > et guillemet droit.
esc <- function(t) gsub("\"", "&quot;", gsub(">", "&gt;", gsub("<", "&lt;", gsub("&", "&amp;", t, fixed = TRUE), fixed = TRUE), fixed = TRUE), fixed = TRUE)

# --- jeux et plans (ceux de test_fermeture.R) ----------------------------------------

AGES <- 40:95
mu_vrai <- function(x, f) f * (2e-4 + 2.5e-5 * 1.1^x)
EC <- round(2000 * exp(-0.03 * (AGES - 40)), 3)
jeu <- function(segments = NULL) {
  j <- data.frame(sexe = rep(c("H", "F"), each = length(AGES)), age = as.double(c(AGES, AGES)),
                  exposition_centrale = c(EC, EC * 1.1), stringsAsFactors = FALSE)
  j$evenements <- round(j$exposition_centrale * mu_vrai(j$age, ifelse(j$sexe == "H", 1, 0.6)))
  j$exposition_initiale <- j$exposition_centrale + j$evenements / 2
  if (is.null(segments)) return(j)
  # Segments : facteur multiplicatif de l'exposition et des décès par segment.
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
                        "Gompertz-Makeham écrite à la main", "importee", "valeurs écrites dans tests/unitaires/test_table_unique.R")
POS <- list(methode = "smr", table_reference = "tv", plage_ages = c(40, 90), niveau = 0.95)
FERM <- list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = c("H", "F"), cle_segment = character(0),
             age_raccordement = c(86, 88), age_fin_table = c(110, 115),
             provenance_age_fin_table = c("choix de l'entreprise", "valeur de place, jeu écrit à la main"),
             age_min_ajustement = c(80, 82), age_max_ajustement = c(90, 90),
             ages_sensibilite = c(60, 85), taux_techniques = c(0, 0.02), convention_paiement = "a_echoir",
             variantes_age_fin_table = numeric(0), variante_methode = "aucune")
fe <- function(...) modifier(FERM, ...)
# Table unique (voie A) : combinaison en l_x, w = 0,6, x0 = 40, L0 = 100 000,
# sans arrondi ; provenance accentuée (texte libre restitué tel quel).
TU <- list(voie = "combinaison_lx", cle_segment = character(0), poids_hommes = 0.6,
           provenance_poids_hommes = "pondération de la notice de l'arrêté du 18/11/2024", age_depart = 40,
           effectif_depart = 1e5, arrondi = "aucun", effet_structure = "aucune")
TUQ <- list(voie = "combinaison_qx", cle_segment = character(0), poids_hommes = 0.6,
            provenance_poids_hommes = "choix de l'entreprise", effet_structure = "aucune")
tu <- function(...) modifier(TU, ...)
plan_u <- function(table_unique = TU, fermeture = FERM, pos = POS, segmentation = "sexe", coherence = NULL,
                   transition = list(depart = "vivant", arrivee = "deces")) {
  e <- list(donnees = list(exclusions = character(0)),
            exposition = list(convention = "dernier_anniversaire", par_annee = FALSE))
  if (!is.null(pos)) e$positionnement <- pos
  if (!is.null(fermeture)) e$fermeture <- fermeture
  if (!is.null(table_unique)) e$table_unique <- table_unique
  if (!is.null(coherence)) e$coherence_regularite <- coherence
  list(transition = transition, periode = list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), delai_declaration = 0,
       segmentation = segmentation,
       validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
       etapes = e)
}
construire <- function(p, donnees = JEU, roles = ROLES)
  construire_table(donnees, roles, p, tables_reference = if (!is.null(p$etapes$positionnement)) list(tv = T_HF))
rv <- function(...) refus_de(valider_plan(plan_u(...)))
X0 <- construire(plan_u(table_unique = NULL))
X <- construire(plan_u())
TF <- function(x, combinaison = x$etapes$table_unique$resultat) {
  e <- x$etapes
  tablexp:::table_finale(e$positionnement$resultat$table_positionnee, e$positionnement$parametres$plage_ages,
                         e$fermeture$resultat, e$donnees$parametres$transition, x$fiche$plan$segmentation,
                         combinaison = combinaison)
}
cb <- function(...) tablexp:::combiner_tables_sexe(...)

# Tables de Gompertz synthétiques (spécification, § 9, test 2), closes à
# omega (q = 1) : q = 1 - exp(-b e^{c x}) aux âges 30 à omega - 1 ; états
# d'une table fermée sans âge remplacé (plage 30 à 90) : estimee jusqu'à 90,
# extrapolee au-delà, fin_de_table en omega.
gompertz <- function(b, c, omega, debut = 30L) {
  a <- debut:omega
  q <- -expm1(-b * exp(c * a)); q[length(a)] <- 1
  list(age = a, qx = q, etat = c(ifelse(a[-length(a)] <= 90L, "estimee", "extrapolee"), "fin_de_table"))
}
GH <- gompertz(5e-5, 0.1, 105L)
GF <- gompertz(2e-5, 0.1, 110L)

# --- A. Combinaison (combiner_tables_sexe(), spécification, § 9, tests 1 à 3 et 5) -----

verifier("TU1 (P) en q_x : q^U = 0,6 q^H + 0,4 q^F à 2 ulp relatifs (approximation numérique), convexité min <= q^U <= max sur une grille déterministe de 10 000 triplets (q^H, q^F, w), pi = w à chaque âge ; tables égales -> q^U identical() à q (mutation : w q^H + (1 - w) q^F, qui n'est pas exact sur tables égales)", {
  a <- 40:90
  qh <- -expm1(-mu_vrai(a, 1.2)); qf <- -expm1(-mu_vrai(a, 0.7))
  r <- cb(a, qh, rep("estimee", 51L), a, qf, rep("estimee", 51L), "qx", 0.6)
  ref <- 0.6 * qh + 0.4 * qf
  i <- 1:10000
  g <- list(h = i / 10001, f = ((i * 7919) %% 10000) / 10000, w = ((i * 104729) %% 9973 + 1) / 9975)
  conv <- g$f + g$w * (g$h - g$f)
  egal <- cb(a, qh, rep("estimee", 51L), a, qh, rep("estimee", 51L), "qx", 0.37)
  un <- cb(a, c(qh[-51L], 1), rep("estimee", 51L), a, c(qf[-51L], 1), rep("estimee", 51L), "qx", 0.3)
  tous(list(formule = max(abs(r$qx - ref) / ref) <= 2 * .Machine$double.eps,
            convexite = all(conv >= pmin(g$h, g$f) & conv <= pmax(g$h, g$f)),
            pi = identical(r$part_hommes, rep(0.6, 51L)),
            egales = identical(egal$qx, qh),
            un = identical(un$qx[51L], 1),
            colonnes = identical(names(r), c("age", "qx", "etat", "part_hommes"))))
})
verifier("TU2 (P) en l_x, Gompertz synthétiques (omega_H 105, omega_F 110), w = 0,6, x0 = 50 : q^U = pi q^H + (1 - pi) q^F à 1e-12 en relatif aux âges où q^H et q^F existent (approximation numérique ; écart maximal mesuré 1,5e-13, à 38 ans, où q ~ 1e-3), pi_{x0} = w à 2 ulp, pi > w en deçà de x0 et décroissant ; L0 sans effet sous aucun : qx identical() pour L0 = 1e5 et 3,7, lx = L0 lx normalisé (mutation : q^U tiré des l à l'échelle L0)", {
  r1 <- cb(GH$age, GH$qx, GH$etat, GF$age, GF$qx, GF$etat, "lx", 0.6, 50L, 1e5, "aucun")
  r2 <- cb(GH$age, GH$qx, GH$etat, GF$age, GF$qx, GF$etat, "lx", 0.6, 50L, 3.7, "aucun")
  i <- r1$age <= 104L
  qh <- GH$qx[match(r1$age[i], GH$age)]; qf <- GF$qx[match(r1$age[i], GF$age)]
  pi_ <- r1$part_hommes[i]
  id <- pi_ * qh + (1 - pi_) * qf
  k0 <- match(50L, r1$age)
  tous(list(identite = max(abs(r1$qx[i] - id) / id) <= 1e-12,
            pi_x0 = abs(r1$part_hommes[k0] - 0.6) <= 2 * .Machine$double.eps,
            pi_avant = all(r1$part_hommes[r1$age < 50L] > 0.6) && !is.unsorted(rev(r1$part_hommes)),
            l0 = identical(r1$qx, r2$qx) && identical(r1$qx_sans_arrondi, r1$qx),
            lx = identical(r1$lx, r1$lx_avant_arrondi) && abs(r1$lx[k0] - 1e5) <= 1e5 * 2 * .Machine$double.eps,
            colonnes = identical(names(r1), c("age", "qx", "etat", "part_hommes", "lx_avant_arrondi", "lx",
                                              "qx_sans_arrondi"))))
})
verifier("TU2 (P) identités e et ä (spécification, § 2.3) : par facteur_rente(), e^U_x (échu au taux 0) et ä^U_x (à échoir, 2 %) = moyennes pi_x-pondérées de celles des tables par sexe, à 1e-12 en relatif, aux âges 30, 50, 80 et 100 (approximation numérique)", {
  r <- cb(GH$age, GH$qx, GH$etat, GF$age, GF$qx, GF$etat, "lx", 0.6, 50L, 1e5, "aucun")
  x <- c(30, 50, 80, 100)
  pi_ <- r$part_hommes[match(x, r$age)]
  f <- function(q, a0, pay, i) tablexp:::facteur_rente(q, a0, x, i, pay)$valeur[, 1L]
  ok <- function(pay, i) {
    u <- f(r$qx, 30, pay, i); h <- f(GH$qx, 30, pay, i); fm <- f(GF$qx, 30, pay, i)
    max(abs(u - (pi_ * h + (1 - pi_) * fm)) / u) <= 1e-12
  }
  tous(list(e = ok("echu", 0), a = ok("a_echoir", 0.02)))
})
verifier("TU3 (P) omega différents en l_x : q^U = q^F au-delà de omega_H à 1e-12 en relatif (exact en algèbre), q^U < 1 en omega_H, q^U = 1 en omega^U seulement ; états : estimee jusqu'à 90, extrapolee de 91 à 109 (omega_H = 105 compris), fin_de_table en 110 seulement ; pi = 0 au-delà de omega_H (valeurs calculées à la main ; mutation : fin_de_table d'un sexe gardé)", {
  r <- cb(GH$age, GH$qx, GH$etat, GF$age, GF$qx, GF$etat, "lx", 0.6, 50L, 1e5, "aucun")
  au_dela <- r$age > 105L
  qf <- GF$qx[match(r$age[au_dela], GF$age)]
  tous(list(qf = max(abs(r$qx[au_dela] - qf) / qf) <= 1e-12,
            omega_h = r$qx[r$age == 105L] < 1,
            un = identical(which(r$qx == 1), length(r$qx)) && identical(r$age[length(r$age)], 110L),
            etats = identical(r$etat, c(rep("estimee", 61L), rep("extrapolee", 19L), "fin_de_table")),
            pi = all(r$part_hommes[au_dela] == 0) && r$part_hommes[r$age == 105L] > 0))
})
verifier("TU3 (P) règle d'état sur des états mêlés (valeurs calculées à la main) : en q_x, le plus éloigné des deux sexes à chaque âge ; en l_x, la fin de table d'un sexe (42), en deçà du plus grand omega (44), compte comme extrapolee, puis le sexe éteint ne contribue plus (mutation : fin_de_table d'un sexe gardé)", {
  a <- 40:44
  eh <- c("estimee", "estimee", "remplacee", "extrapolee", "fin_de_table")
  ef <- c("estimee", "remplacee", "remplacee", "remplacee", "fin_de_table")
  q <- c(0.1, 0.2, 0.3, 0.4, 1)
  rq <- cb(a, q, eh, a, q, ef, "qx", 0.5)
  rl <- cb(40:42, c(0.1, 0.2, 1), c("estimee", "remplacee", "fin_de_table"), a, q, eh, "lx", 0.5, 40L, 1, "aucun")
  tous(list(qx = identical(rq$etat, c("estimee", "remplacee", "remplacee", "extrapolee", "fin_de_table")),
            lx = identical(rl$etat, c("estimee", "remplacee", "extrapolee", "extrapolee", "fin_de_table"))))
})
verifier("TU3 (P) contre-exemple exact de la spécification, § 2.3 (pas de croissance garantie en l_x) : q^H = 0,5 aux deux âges, q^F = 0 puis 0,01, pi_x = 0,5 -> pi_{x+1} = 1/3, q^U_x = 0,25, q^U_{x+1} = 0,1733... à 1e-15 (valeurs calculées à la main)", {
  r <- cb(0:2, c(0.5, 0.5, 1), rep("estimee", 3L), 0:2, c(0, 0.01, 1), rep("estimee", 3L), "lx", 0.5, 0L, 1, "aucun")
  tous(list(pi = abs(r$part_hommes[2L] - 1 / 3) <= 1e-15,
            q0 = abs(r$qx[1L] - 0.25) <= 1e-15,
            q1 = abs(r$qx[2L] - (1 - (0.5 * 0.25 + 0.5 * 0.99) / 0.75)) <= 1e-15 && r$qx[2L] < r$qx[1L]))
})
verifier("TU5 (P) arrondi unite : l = floor(L0 l_normalisé + 0,5) (demi vers le haut : 2,5 -> 3, non round() à pair), l arrondis non croissants, q^U tiré des l arrondis, âges où l'arrondi rend q^U = 0 lisibles (qx = 0, qx_sans_arrondi > 0) (valeurs calculées à la main ; mutation : round())", {
  # Table de deux âges pour le demi : l_normalisé 1 puis 0,5 (q = 0,5) ; L0 = 5 -> 2,5 -> 3.
  d <- cb(0:1, c(0.5, 1), c("estimee", "fin_de_table"), 0:1, c(0.5, 1), c("estimee", "fin_de_table"),
          "lx", 0.5, 0L, 5, "unite")
  r <- cb(GH$age, GH$qx, GH$etat, GF$age, GF$qx, GF$etat, "lx", 0.6, 30L, 1e12, "unite")
  nul <- r$qx == 0 & r$qx_sans_arrondi > 0
  z <- cb(0:3, c(1e-7, 1e-7, 0.5, 1), rep("estimee", 4L), 0:3, c(1e-7, 1e-7, 0.5, 1), rep("estimee", 4L), "lx", 0.5,
          0L, 1000, "unite")
  tous(list(demi = identical(d$lx, c(5, 3)) && identical(d$qx, c(1 - 3 / 5, 1)),
            decroissance = !is.unsorted(rev(r$lx)) && all(r$lx == floor(r$lx_avant_arrondi + 0.5)),
            q = identical(r$qx, 1 - c(r$lx[-1L], 0) / r$lx),
            zero = identical(z$qx[1:2], c(0, 0)) && all(z$qx_sans_arrondi[1:2] > 0)))
})

# --- témoin « table unique 2024 » (spécification, § 9, test 4 ; § 12) ----------------

verifier("TU4 (P) témoin « table unique 2024 » : par combiner_tables_sexe(), q^s tirés des tables embarquées TGH05 et TGF05 (table_embarquee()), w = 0,6, x0 = premier âge imprimé de chaque génération, L0 = 100 000, arrondi unite : 0 écart sur les 7 921 cellules où TGH05 et TGF05 portent chacune une valeur, comparées aux cellules imprimées de la table unique 2024 (résultat exact sur des entiers ; 106 générations ; convention du test : chaque table par sexe est arrêtée au dernier âge commun, close par q = 1 si c'est son dernier âge imprimé, sinon prolongée de son q tiré de la table ; les 171 cellules où seule TGF05 porte une valeur, qui demandent la convention « - » = 0 (M464), sont hors du témoin)", {
  TE <- tablexp:::TABLES_EMBARQUEES
  lire <- function(nom) as.data.frame(tablexp:::analyser_table_format2(TE[[nom]]$lignes, nom, nom))
  H <- table_embarquee("TGH05"); F <- table_embarquee("TGF05")
  lu <- lire("Table unique 2024"); lh <- lire("TGH05"); lf <- lire("TGF05")
  n <- 0L; e <- 0L
  gens <- sort(unique(lh$generation))
  for (g in gens) {
    ch <- lh[lh$generation == g, ]; cf <- lf[lf$generation == g, ]; cu <- lu[lu$generation == g, ]
    dc <- as.integer(min(max(ch$age), max(cf$age)))
    sexe <- function(t, dernier) {
      v <- t[t$generation == g & t$age < dc, ]
      q_dc <- if (dernier == dc) 1 else t$qx[t$generation == g & t$age == dc]
      list(age = c(v$age, dc), qx = c(v$qx, q_dc),
           etat = c(rep("estimee", nrow(v)), if (dernier == dc) "fin_de_table" else "estimee"))
    }
    th <- sexe(H, max(ch$age)); tf <- sexe(F, max(cf$age))
    r <- cb(th$age, th$qx, th$etat, tf$age, tf$qx, tf$etat, "lx", 0.6, th$age[1L], 1e5, "unite")
    communs <- intersect(ch$age, cf$age)
    n <- n + length(communs)
    e <- e + sum(r$lx[match(communs, r$age)] != cu$lx[match(communs, cu$age)])
  }
  tous(list(generations = identical(length(gens), 106L), cellules = identical(n, 7921L), ecarts = identical(e, 0L)))
})

# --- B. Plan (valider_plan(), ADR 0022, point 13) ---------------------------------------

verifier("TU6 (P) plans valides : valider_plan() ne refuse pas sous combinaison_lx (aucun, unite avec L0 = 1e12), combinaison_qx (omega communs), sans fermeture, et sous c(sexe, segment) ; aller-retour lire_plan(ecrire_plan(p)) identical() sous la locale de la session et sous LC_CTYPE = C, pour chacun de ces plans (provenance accentuée)", {
  cn <- function(p) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES,
                                             tablexp:::ordres_canoniques())
  sous_c <- function(expr) {
    ancienne <- Sys.getlocale("LC_CTYPE"); on.exit(Sys.setlocale("LC_CTYPE", ancienne)); Sys.setlocale("LC_CTYPE", "C")
    force(expr)
  }
  plans <- list(aucun = plan_u(), unite = plan_u(tu(arrondi = "unite", effectif_depart = 1e12)),
                qx = plan_u(TUQ, fe(age_fin_table = c(112, 112))), sans_fermeture = plan_u(fermeture = NULL),
                segment = plan_u(tu(cle_segment = c("a", "b"), poids_hommes = c(0.6, 0.55),
                                    provenance_poids_hommes = c("x", "y"), age_depart = c(40, 50)),
                                 fermeture = NULL, segmentation = c("sexe", "segment")))
  ar <- function(p) { c1 <- cn(p); identical(lire_plan(ecrire_plan(c1)), c1) && sous_c(identical(lire_plan(ecrire_plan(c1)), c1)) }
  tous(c(lapply(plans, function(p) { r <- refus_de(valider_plan(p)); if (is.null(r)) TRUE else r$motif }),
         setNames(lapply(plans, ar), paste0("aller_retour_", names(plans)))))
})
verifier("TU6 (N) refus de structure et de domaine, module construire_table : table_unique_sans_table_construite (sans étape productrice) ; table_unique_transition_contrat sous en_cours -> rachat (détails etape, transition, etat_de), avant les paramètres de l'étape (voie invalide non citée) (mutations : refus supprimés, refus placé après la voie)", {
  rachat <- list(depart = "en_cours", arrivee = "rachat")
  r1 <- rv(pos = NULL, fermeture = NULL)
  r2 <- rv(fermeture = NULL, table_unique = tu(voie = "inconnue"), transition = rachat)
  tous(list(sans = controle(r1, "table_unique_sans_table_construite", module = "construire_table"),
            contrat = controle(r2, "table_unique_transition_contrat", module = "construire_table",
                               fragment = c("« en_cours » -> « rachat »", "porté par « contrat »")),
            details = identical(r2$details, list(etape = "table_unique", transition = rachat, etat_de = "contrat"))))
})
verifier("TU6 (N) sentinelle du domaine (ADR 0022, points 1.3 et 12 ; modèle de T6 de #461) : toute transition dont l'état de départ est porté par la tête arrive au décès (valeur calculée à la main ; mutation : transition de la tête autre que le décès ajoutée à TRANSITIONS, qui rouvre le domaine de la table unique, E2.10)", {
  tr <- tablexp:::TRANSITIONS
  if (any(tr$etat_de == "tete") && all(tr$arrivee[tr$etat_de == "tete"] == "deces")) TRUE else
    "une transition de la tête autre que le décès rouvre le domaine de la table unique (E2.10)"
})
verifier("TU6 (N) voie : voie_table_unique_invalide (valeur inconnue, NA, deux valeurs, integer ; population_regroupee admise depuis #491, TU11), combinaison_sans_sexe (segmentation segment seule, ou vide), avant la présence des paramètres (mutation : contrôle retiré)", {
  vi <- function(v) controle(rv(fermeture = NULL, table_unique = tu(voie = v)), "voie_table_unique_invalide")
  ss <- function(seg) controle(refus_de(valider_plan(plan_u(fermeture = NULL, segmentation = seg))),
                               "combinaison_sans_sexe")
  tous(list(inconnue = vi("combinaison"), na = vi(NA_character_),
            deux = vi(c("combinaison_qx", "combinaison_lx")), entier = vi(1L),
            segment = ss("segment"), vide = ss(character(0))))
})
verifier("TU6 (N) présence par le gouvernant voie (règle 3.3 de l'ADR 0017) : arrondi absent sous combinaison_lx -> parametre_manquant ; age_depart présent sous combinaison_qx -> parametre_inattendu ; voie absente -> parametre_manquant (module construire_table)", {
  sans <- TU; sans$arrondi <- NULL
  avec <- modifier(TUQ, age_depart = 40)
  sv <- TU; sv$voie <- NULL
  tous(list(manquant = controle(rv(table_unique = sans), "parametre_manquant", module = "construire_table",
                                fragment = "« arrondi »"),
            inattendu = controle(rv(table_unique = avec, fermeture = NULL), "parametre_inattendu",
                                 module = "construire_table", fragment = "« age_depart »"),
            voie = controle(rv(table_unique = sv), "parametre_manquant", module = "construire_table",
                            fragment = "« voie »")))
})
verifier("TU6 (N) forme et domaine des paramètres (ADR 0022, point 13, rubriques 5 à 9), un refus par code (mutation : contrôle retiré)", {
  fs <- function(...) refus_de(valider_plan(plan_u(tu(...), fermeture = NULL, segmentation = c("sexe", "segment"))))
  tous(list(
    cle_vide = controle(fs(cle_segment = character(0)), "cle_segment_table_unique_invalide"),
    cle_hors_segment = controle(rv(tu(cle_segment = "a")), "cle_segment_table_unique_invalide"),
    cle_double = controle(fs(cle_segment = c("a", "a"), poids_hommes = c(0.6, 0.6), provenance_poids_hommes = c("x", "x"),
                             age_depart = c(40, 40)), "cle_segment_table_unique_invalide"),
    longueur = controle(fs(cle_segment = c("a", "b")), "longueur_parametre_table_unique",
                        fragment = c("« poids_hommes »", "« provenance_poids_hommes »", "« age_depart »")),
    poids_0 = controle(rv(tu(poids_hommes = 0)), "poids_hommes_invalide"),
    poids_1 = controle(rv(tu(poids_hommes = 1)), "poids_hommes_invalide"),
    poids_na = controle(rv(tu(poids_hommes = NA_real_)), "poids_hommes_invalide"),
    poids_inf = controle(rv(tu(poids_hommes = Inf)), "poids_hommes_invalide"),
    provenance = controle(rv(tu(provenance_poids_hommes = " \t")), "provenance_poids_hommes_invalide",
                          fragment = "unique (sans segmentation)"),
    provenance_na = controle(rv(tu(provenance_poids_hommes = NA_character_)), "provenance_poids_hommes_invalide"),
    x0_non_entier = controle(rv(tu(age_depart = 40.5)), "age_depart_invalide"),
    x0_entier_r = controle(rv(tu(age_depart = 40L)), "age_depart_invalide"),
    x0_hors_plage = controle(rv(tu(age_depart = 39)), "age_depart_invalide"),
    x0_ferme = controle(rv(tu(age_depart = 86)), "age_depart_zone_fermee",
                        fragment = "de chaque sexe (sexe « H » : âge de raccordement 86) ;"),
    x0_ferme_deux = controle(rv(tu(age_depart = 88)), "age_depart_zone_fermee",
                             fragment = "(sexe « H » : âge de raccordement 86 ; sexe « F » : âge de raccordement 88)"),
    x0_ferme_f = controle(rv(tu(age_depart = 87)), "age_depart_zone_fermee", fragment = "« H »"),
    l0_nul = controle(rv(tu(effectif_depart = 0)), "effectif_depart_invalide"),
    l0_inf = controle(rv(tu(effectif_depart = Inf)), "effectif_depart_invalide"),
    l0_deux = controle(rv(tu(effectif_depart = c(1, 2))), "effectif_depart_invalide"),
    l0_non_entier_unite = controle(rv(tu(effectif_depart = 1e5 + 0.5, arrondi = "unite")), "effectif_depart_invalide"),
    l0_borne_unite = controle(rv(tu(effectif_depart = 2^52, arrondi = "unite")), "effectif_depart_invalide",
                              fragment = "inférieur à 2^52 (4 503 599 627 370 496)"),
    arrondi = controle(rv(tu(arrondi = "pair")), "arrondi_invalide"),
    omega_qx = controle(rv(TUQ), "ages_differents_combinaison_qx", fragment = c("110", "115"))))
})
verifier("TU6 (P) L0 non entier admis sous arrondi = aucun ; x0 = 85 admis (dernier âge estimé du sexe H, x_r = 86) ; L0 = 2^52 - 1 admis au plan sous unite (borne exclue) ; L0 = 1,7e308 admis au plan sous aucun",
         is.null(rv(tu(effectif_depart = 1e5 + 0.5))) && is.null(rv(tu(age_depart = 85))) &&
           is.null(rv(tu(effectif_depart = 2^52 - 1, arrondi = "unite"))) && is.null(rv(tu(effectif_depart = 1.7e308))))

# --- C. Refus à l'exécution (module fermeture) ------------------------------------------

verifier("TU6 (N) refus à l'exécution : segments_table_unique_discordants (segment de la table construite non déclaré) ; segment_sans_deux_sexes (segment b sans femmes) ; arrondi_lx_nul_avant_fin (L0 = 1e5 sous unite, l^U nul avant omega^U = 115 ; âges cités) (mutations : contrôles retirés)", {
  ps <- function(t) plan_u(t, fermeture = NULL, segmentation = c("sexe", "segment"))
  t1 <- tu(cle_segment = "a", age_depart = 40)
  jb <- JEU_S[!(JEU_S$segment == "b" & JEU_S$sexe == "F"), ]
  t2 <- tu(cle_segment = c("a", "b"), poids_hommes = c(0.6, 0.6), provenance_poids_hommes = c("x", "y"),
           age_depart = c(40, 40))
  tous(list(discordants = controle(refus_de(construire(ps(t1), JEU_S, ROLES_S)), "segments_table_unique_discordants",
                                   fragment = "segment = « b »"),
            deux_sexes = controle(refus_de(construire(ps(t2), jb, ROLES_S)), "segment_sans_deux_sexes",
                                  fragment = "segment = « b »"),
            arrondi = controle(refus_de(construire(plan_u(tu(arrondi = "unite")))), "arrondi_lx_nul_avant_fin",
                               fragment = c("(dernier âge de la table 115)", "effectif_depart"))))
})
verifier("TU6 (N) refus de combiner_tables_sexe() : ages_differents_combinaison_qx (âges différents) ; effectif_nul_age_depart (q = 1 d'un sexe avant x0) ; lx_unique_nul_avant_fin (deux sexes éteints avant le dernier âge, sans arrondi) (mutations : contrôles retirés)", {
  e3 <- rep("estimee", 3L)
  tous(list(
    qx = controle(refus_de(cb(40:42, c(0.1, 0.2, 1), e3, 40:43, c(0.1, 0.2, 0.3, 1), rep("estimee", 4L), "qx", 0.5)),
                  "ages_differents_combinaison_qx"),
    x0 = controle(refus_de(cb(40:42, c(1, 0.2, 0.3), e3, 40:42, c(0.1, 0.2, 0.3), e3, "lx", 0.5, 41L, 1, "aucun")),
                  "effectif_nul_age_depart", fragment = "« H »"),
    nul = controle(refus_de(cb(40:43, c(0.1, 1, 0.3, 0.4), rep("estimee", 4L), 40:43, c(0.1, 1, 0.3, 0.4),
                               rep("estimee", 4L), "lx", 0.5, 40L, 1, "aucun")), "lx_unique_nul_avant_fin",
                  fragment = c("(42, 43)", "l'outil ne le devine pas"))))
})

verifier("TU6 (N) arrondi_lx_nul_avant_fin à l'âge qui suit le dernier âge (avis d'actuary, Q2 ; lecture « omega^U compris », M781, spécification, § 2.7) : table non close de deux âges (q = 0,1 puis 0,9), L0 = 1, unite -> l^U(2) = floor(0,09 + 0,5) = 0 alors que m > 0 : refus, âge 1 cité ; une fin de table posée par q = 1 (m nul exactement) n'est pas refusée (valeurs calculées à la main ; mutation : contrôle restreint aux âges 1 à n)", {
  r <- refus_de(cb(0:1, c(0.1, 0.9), rep("estimee", 2L), 0:1, c(0.1, 0.9), rep("estimee", 2L), "lx", 0.5, 0L, 1, "unite"))
  ok <- cb(0:1, c(0.1, 1), c("estimee", "fin_de_table"), 0:1, c(0.1, 1), c("estimee", "fin_de_table"), "lx", 0.5, 0L, 10,
           "unite")
  tous(list(refus = controle(r, "arrondi_lx_nul_avant_fin", fragment = c("pose q = 1 à l'âge (ou aux âges) 1 alors", "(dernier âge de la table 1)")),
            ages = identical(r$details$ages, 1L),
            fin = identical(ok$lx, c(10, 9)) && identical(ok$qx, c(1 - 9 / 10, 1))))
})
# q^U arrondi à 1 en double avant le dernier âge de la table unique (#646 ; M1245, M1246 ; ADR 0022, annotation du
# 26/12/2026 ; docs/recherche/2026-12-26-b75-specification-646-actuary.md, § 1.6, cas T1 à T15). Tables écrites à la
# main : un sexe s'éteint (q = 1), l'autre n'a plus que 1e-18 de son effectif de départ. ET_F(n) : états d'une table
# fermée de n âges ; ET_E(n) : table sans fermeture.
QF_646 <- c(1 - 1e-9, 1 - 1e-9, 0.5, 0.5, 1)
ET_F <- function(n) c(rep("extrapolee", n - 1L), "fin_de_table")
ET_E <- function(n) rep("estimee", n)
lx_646 <- function(qh, qf, etats, arrondi = "aucun", l0 = 1, segment = character(0))
  cb(39L + seq_along(qh), qh, etats(length(qh)), 39L + seq_along(qf), qf, etats(length(qf)), "lx", 0.5, 40L, l0, arrondi,
     segment)
# Refus attendu : motif, details exacts (âge en cause, dernier âge, sexe éteint) et suite du message.
refus_646 <- function(r, age, fin, sexe, suite) {
  k <- controle(r, "qx_unique_un_avant_fin",
                fragment = c(sprintf("à l'âge %d, avant le dernier âge de la table (%d). ", age, fin),
                             sprintf("La table du sexe « %s » %s", sexe, suite)))
  if (!isTRUE(k)) return(k)
  if (identical(r$details, list(ages = age, age_fin = fin, sexe = sexe))) TRUE else "details différents"
}
un_a <- function(r) r$age[r$qx == 1]

verifier("TU6 (N) qx_unique_un_avant_fin sous une fermeture (#646 ; T1 à T4) : table des hommes close à 42 ans, effectif des femmes négligeable (1e-18), dernier âge 44 -> refus, details ages 42, age_fin 44, sexe H ; sexes échangés -> sexe F ; sous unite, arrondi_lx_nul_avant_fin aux âges 42 et 43, inchangé ; même âge de fin -> admis, q^U = 1 à 44 ans seulement (valeurs calculées à la main ; mutations : contrôle retiré, dernier âge compris, sexe fixe, contrôle placé avant la branche unite)", {
  h <- c(0.1, 0.2, 1)
  u <- refus_de(lx_646(h, QF_646, ET_F, "unite", 1e5))
  tous(list(
    hommes = refus_646(refus_de(lx_646(h, QF_646, ET_F)), 42L, 44L, "H", "y finit"),
    femmes = refus_646(refus_de(lx_646(QF_646, h, ET_F)), 42L, 44L, "F", "y finit"),
    unite = controle(u, "arrondi_lx_nul_avant_fin"), unite_ages = identical(u$details$ages, 42:43),
    meme_fin = identical(un_a(lx_646(c(0.1, 0.2, 0.3, 0.4, 1), QF_646, ET_F)), 44L)))
})
verifier("TU6 (N) qx_unique_un_avant_fin sans fermeture (M1246 ; T5 à T7) : q^H = 1 à 42 ans, effectif des femmes négligeable, dernier âge 43 -> refus, texte propre ; effectif des femmes appréciable -> admis, aucun q^U = 1 ; q^H = 1 au dernier âge de la table -> admis, q^U = 1 à cet âge (valeurs calculées à la main ; mutations : portée réduite aux tables fermées, dernier âge compris)", {
  h <- c(0.1, 0.2, 1, 0.5)
  tous(list(
    refus = refus_646(refus_de(lx_646(h, QF_646[1:4], ET_E)), 42L, 43L, "H", "y vaut q = 1"),
    survie = identical(un_a(lx_646(h, c(0.1, 0.1, 0.5, 0.5), ET_E)), integer(0)),
    dernier = identical(un_a(lx_646(h[1:3], QF_646[1:3], ET_E)), 42L)))
})
verifier("TU6 (N) qx_unique_un_avant_fin, seuil en double (T8, T9) : m_{x+1} / m_x = 2^-54 -> refus ; 2^-53 et 2^-52 -> admis, q^U = 1 - 2^-53 et 1 - 2^-52, sous 1 (valeurs calculées à la main ; mutation : == 1 remplacé par un seuil plus large)", {
  d <- function(qh, qf) lx_646(c(qh, 0.5), c(qf, 0.5), ET_E)
  tous(list(s54 = refus_646(refus_de(d(1, 1 - 2^-53)), 40L, 41L, "H", "y vaut q = 1"),
            s53 = identical(d(1, 1 - 2^-52)$qx[1L], 1 - 2^-53),
            s52 = identical(d(1 - 2^-52, 1 - 2^-52)$qx[1L], 1 - 2^-52)))
})
verifier("TU6 (N) qx_unique_un_avant_fin, messages entiers (T15), un par texte : sous une fermeture, segment cité ; sans fermeture (valeurs calculées à la main ; mutation : choix du texte inversé)", {
  tous(list(
    fermee = identical(conditionMessage(refus_de(lx_646(c(0.1, 0.2, 1), QF_646, ET_F, segment = c(segment = "a")))), paste(
      "Table unique, table segment = « a » : q^U vaut 1 en double précision à l'âge 42, avant le dernier âge de la table",
      "(44). La table du sexe « H » y finit, et l'effectif survivant de l'autre sexe est négligeable devant celui de cet",
      "âge. Déclarer le même âge de fin de table pour les deux sexes (age_fin_table), ou revoir la fermeture.")),
    non_fermee = identical(conditionMessage(refus_de(lx_646(c(0.1, 0.2, 1, 0.5), QF_646[1:4], ET_E))), paste(
      "Table unique, table unique (sans segmentation) : q^U vaut 1 en double précision à l'âge 42, avant le dernier âge",
      "de la table (43). La table du sexe « H » y vaut q = 1, et l'effectif survivant de l'autre sexe est négligeable",
      "devant celui de cet âge : les taux des âges suivants porteraient sur un effectif nul à la précision du calcul.",
      "Arrêter la plage d'âges au plus tard à cet âge, ou déclarer une fermeture dont l'âge de raccordement ne dépasse",
      "pas cet âge, avec le même âge de fin pour les deux sexes."))))
})
verifier("TU6 (N) qx_unique_un_avant_fin par construire_table() et rejouer_fiche() sous une fermeture (T10 à T12) : JEU, décès des femmes multipliés par 60, âges de fin 110 (H) et 130 (F) -> refus nommé, et non l'invariant (vi) ; âge de fin commun 130 -> admis, q^U = 1 à 130 ans seulement ; fiche de cette construction, âge de fin des hommes ramené à 110 -> même refus au rejeu (mutation : contrôle retiré)", {
  j <- JEU
  f <- j$sexe == "F"
  j$evenements[f] <- j$evenements[f] * 60
  j$exposition_initiale <- j$exposition_centrale + j$evenements / 2
  x <- construire(plan_u(fermeture = fe(age_fin_table = c(130, 130))), j)
  fiche <- lire_fiche(ecrire_fiche(x$fiche))
  fiche$plan$etapes$fermeture$age_fin_table <- c(110, 130)
  tous(list(
    construire = refus_646(refus_de(construire(plan_u(fermeture = fe(age_fin_table = c(110, 130))), j)), 110L, 130L, "H",
                           "y finit"),
    meme_fin = identical(un_a(x$table$valeurs), 130L),
    rejeu = refus_646(refus_de(rejouer_fiche(j, fiche, tables_reference = list(tv = T_HF))), 110L, 130L, "H", "y finit")))
})
verifier("TU6 (N) qx_unique_un_avant_fin par construire_table() sans fermeture (T13, T14) : table de référence portant q^H = 1 à 80 ans et q^F = 1 - 1e-6 de 77 à 80 ans, aucune exposition à ces âges, plage 40 à 90 -> refus à 80 ans ; q^F = 0,05 à ces quatre âges -> admis, aucun q^U = 1 (mutation : portée réduite aux tables fermées)", {
  j <- JEU[JEU$age < 77 | JEU$age > 80, ]
  essai <- function(qf) {
    qh <- q_ref(1.2); qh[81L] <- 1
    qff <- q_ref(0.7); qff[78:81] <- qf
    tr <- table_reference(data.frame(age = rep(0:120, 2L), sexe = rep(c("H", "F"), each = 121L), qx = c(qh, qff),
                                     stringsAsFactors = FALSE),
                          "table artificielle, q = 1 à 80 ans", "importee", "valeurs écrites dans tests/unitaires/test_table_unique.R")
    construire_table(j, ROLES, plan_u(fermeture = NULL), tables_reference = list(tv = tr))
  }
  tous(list(refus = refus_646(refus_de(essai(1 - 1e-6)), 80L, 90L, "H", "y vaut q = 1"),
            survie = identical(un_a(essai(0.05)$table$valeurs), integer(0))))
})

verifier("TU6 (N) effectif_depart_hors_domaine_numerique (avis d'actuary, Q1 (b)), après effectif_nul_age_depart : sous aucun, L0 = 1,7e308 et x0 = 85 (l normalisé 2,02 au premier âge, 40) -> l^U non fini ; sous unite, L0 = 4e15 < 2^52 et x0 = 85 -> L0 m(40) >= 2^52 ; message citant L0, le maximum normalisé et les âges (mutation : contrôle retiré)", {
  ra <- refus_de(construire(plan_u(tu(age_depart = 85, effectif_depart = 1.7e308))))
  ru <- refus_de(construire(plan_u(tu(age_depart = 85, effectif_depart = 4e15, arrondi = "unite"))))
  tous(list(aucun = controle(ra, "effectif_depart_hors_domaine_numerique",
                             fragment = c("1.7e+308", "au premier âge, 40, en deçà de l'âge de départ 85", "(l^U non fini)")),
            unite = controle(ru, "effectif_depart_hors_domaine_numerique",
                             fragment = c("4e+15", "(l^U au moins égal à 2^52, borne de l'arrondi demi vers le haut exact)")),
            ordre = controle(refus_de(cb(40:42, c(1, 0.2, 0.3), rep("estimee", 3L), 40:42, c(0.1, 0.2, 0.3), rep("estimee", 3L),
                                         "lx", 0.5, 41L, 1.7e308, "aucun")), "effectif_nul_age_depart")))
})

verifier("TU6 (N) effectif_depart_hors_domaine_numerique par sous-dépassement (avis d'actuary, C3), sous aucun seulement : L0 = 1e-320 annule L0 m en double à 115, où m = 1,94e-16 > 0 -> refus, message citant le minimum normalisé et son âge, « plus grand » ; détails effectif_depart, minimum_normalise, age ; L0 = 1e-300 (L0 m > 0 partout) accepté (valeurs calculées à la main ; mutation : contrôle retiré)", {
  r <- refus_de(construire(plan_u(tu(effectif_depart = 1e-320))))
  v <- X$etapes$table_unique$resultat$valeurs_combinees
  mn <- min(v$lx_avant_arrondi) / 1e5
  tous(list(refus = controle(r, "effectif_depart_hors_domaine_numerique",
                             fragment = c("à l'âge 115, son plus petit positif", "s'annule en double",
                                          "déclarer un effectif de départ plus grand.")),
            details = identical(names(r$details), c("effectif_depart", "minimum_normalise", "age")) &&
              identical(r$details$effectif_depart, 1e-320) && identical(r$details$age, 115L) &&
              proche(r$details$minimum_normalise, mn, 1e-12, 0),
            accepte = is.null(refus_de(construire(plan_u(tu(effectif_depart = 1e-300)))))))
})

# --- D. Table finale (second passage) et contrat ---------------------------------------

V <- X$table$valeurs
verifier("TU7 (P) contrat de x$table sous la voie A : cles = transition, valeurs sans colonne sexe, etat_construite NA sur toute ligne, intensite_analytique NULL, sorties à deux lignes aux textes de combinaison_lx_aucun (« table unique construite par l'outil »), zone_fermee identical() à celle des tables finales par sexe (deux lignes, colonne sexe hors de cles), âges 40 à 115 (plus grand omega) (valeurs calculées à la main)", {
  tous(list(cles = identical(X$table$cles, "transition"),
            colonnes = identical(names(V), c("transition", "age", "qx", "intensite", "etat", "etat_construite")),
            etat_c = all(is.na(V$etat_construite)),
            ia = is.null(X$table$intensite_analytique),
            sorties = identical(X$table$sorties, tablexp:::texte_moteur(tablexp:::SORTIES_TABLE_UNIQUE$combinaison_lx_aucun)) &&
              startsWith(X$table$sorties$statut[1L], "table unique construite par l'outil"),
            zone = identical(X$table$zone_fermee, X0$table$zone_fermee) && identical(X$table$zone_fermee$sexe, c("F", "H")),
            ages = identical(V$age, 40:115) && identical(V$etat[V$age == 115L], "fin_de_table")))
})
verifier("TU7 (P) textes de l'intervalle, bornés à l'étape table_unique (M1250 ; littéral d'actuary) : statut intervalle des voies A et B ; fin du statut de la sortie qx des trois règles de SORTIES_TABLE_UNIQUE", {
  iv <- function(t) { t <- tablexp:::texte_moteur(t); t$statut[t$grandeur == "intervalle"] }
  s <- vapply(tablexp:::SORTIES_TABLE_UNIQUE, function(t) tablexp:::texte_moteur(t$statut[1L]), "", USE.NAMES = FALSE)
  tous(list(voie_a = identical(iv(tablexp:::STATUTS_TABLE_UNIQUE), "l'étape table_unique ne calcule aucun intervalle"),
            voie_b = identical(iv(tablexp:::STATUTS_TABLE_UNIQUE_REGROUPEE),
                               paste("l'étape table_unique ne calcule aucun intervalle sur la table ; seul intervalle :",
                                     "celui du rapport O/A de informativite_sexe")),
            sorties = length(s) == 3L && all(endsWith(s, " ; aucun intervalle calculé par l'étape table_unique"))))
})
verifier("TU7 (P) fonction pure des étapes (ADR 0022, point 3.4) : x$table identical() à table_finale(..., combinaison = resultat de l'étape) ; table_finale(..., NULL) identical() à la table finale du même plan sans l'étape (tables finales par sexe) ; tables_par_sexe du résultat identical() à ses colonnes ; étapes communes identical() avec et sans table_unique", {
  tp <- TF(X, NULL)
  tous(list(unique = identical(X$table, TF(X)),
            par_sexe = identical(tp, X0$table),
            restituees = identical(X$etapes$table_unique$resultat$tables_par_sexe,
                                   `rownames<-`(X0$table$valeurs[c("sexe", "age", "qx", "etat", "etat_construite")], NULL)),
            etapes = identical(X$etapes[names(X0$etapes)], X0$etapes)))
})
verifier("TU7 (P) normalisation (ADR 0022, points 1.5 et 12) : sous arrondi = aucun, x$table identical() pour L0 = 100 000 et L0 = 3,7 ; lx restitués à l'échelle de L0 (mutation : q^U tiré des l à l'échelle L0)", {
  x2 <- construire(plan_u(tu(effectif_depart = 3.7)))
  v1 <- X$etapes$table_unique$resultat$valeurs_combinees; v2 <- x2$etapes$table_unique$resultat$valeurs_combinees
  identical(x2$table, X$table) && identical(v1$qx, v2$qx) && abs(v2$lx[1L] - 3.7) <= 3.7 * 4 * .Machine$double.eps
})
verifier("TU7 (P) deux appels de table_finale() sous la voie A, un sans l'étape (compteur sous trace())", {
  ns <- asNamespace("tablexp")
  n <- 0L
  suppressMessages(trace("table_finale", function() n <<- n + 1L, where = ns, print = FALSE))
  on.exit(suppressMessages(untrace("table_finale", where = ns)))
  invisible(construire(plan_u()))
  n1 <- n; n <- 0L
  invisible(construire(plan_u(table_unique = NULL)))
  identical(c(n1, n), c(2L, 1L))
})
verifier("TU7 (P) critère mécanique (ADR 0022, points 1.5 et 3.5) : une seule définition de table_finale et de combiner_tables_sexe dans R/ ; appels de table_finale() dans R/construire_table.R seul, trois sites (troisième passage sous l'étape marge, ADR 0024, point 3.3, #530) ; combiner_tables_sexe() appelée dans R/fermeture.R seul", {
  f <- list.files(file.path(RACINE, "R"), pattern = "[.]R$", full.names = TRUE)
  lignes <- setNames(lapply(f, readLines, encoding = "UTF-8"), basename(f))
  # Lignes de code, commentaires retirés ; appel : nom précédé d'un caractère
  # qui ne prolonge pas un identificateur (controler_table_finale() exclue).
  compte <- function(motif) vapply(lignes, function(l) sum(grepl(motif, sub("#.*$", "", l))), 0L)
  def_tf <- compte("^table_finale <- function"); app_tf <- compte("(^|[^[:alnum:]_.])table_finale\\(")
  def_cb <- compte("^combiner_tables_sexe <- function")
  app_cb <- compte("(^|[^[:alnum:]_.])combiner_tables_sexe\\(")
  tous(list(def_tf = identical(sum(def_tf), 1L) && def_tf[["fermeture.R"]] == 1L,
            app_tf = identical(names(app_tf)[app_tf > 0L], "construire_table.R") && app_tf[["construire_table.R"]] == 3L,
            def_cb = identical(sum(def_cb), 1L) && def_cb[["fermeture.R"]] == 1L,
            app_cb = identical(names(app_cb)[app_cb > 0L], "fermeture.R")))
})
verifier("#632 critère 9, appel direct (identité exacte) : second passage (table unique) et ponderation : élément recopié de l'argument, autres éléments identical() à ceux de x$table, complément de statut des sorties compris une fois ; controler_table_finale() l'accepte sous une recette pondérée, lève (xii) sous une recette non pondérée, et lève (xii) sur un élément NULL sous une recette pondérée", {
  e <- X$etapes
  po <- list(role = "montant", nature = "capital", date_mesure = "constant", reassurance = "brut")
  t <- tablexp:::table_finale(e$positionnement$resultat$table_positionnee, e$positionnement$parametres$plage_ages,
                              e$fermeture$resultat, e$donnees$parametres$transition, X$fiche$plan$segmentation,
                              combinaison = e$table_unique$resultat, ponderation = po)
  ctf <- function(f, ponderee) {
    r <- erreur_de(tablexp:::controler_table_finale(f, tablexp:::table_construite(e, "sexe", "positionnement"), "sexe", TRUE,
                                                    ponderee, po[-1L], combinaison = e$table_unique$resultat, par_sexe = X0$table))
    if (is.null(r)) "" else conditionMessage(r)
  }
  tous(list(pose = identical(t$ponderation, po) && identical(t[-c(4L, 8L)], X$table[-c(4L, 8L)]) &&
              identical(t$sorties$statut, paste0(X$table$sorties$statut, tablexp:::texte_moteur(tablexp:::COMPLEMENT_SORTIES_PONDERATION))), admise = identical(ctf(t, TRUE), ""),
            non_ponderee = grepl("invariant (xii)", ctf(t, FALSE), fixed = TRUE),
            absente = grepl("invariant (xii)", ctf(X$table, TRUE), fixed = TRUE)))
})
verifier("TU7 (N) contrat du second passage : chaque invariant violé seul lève l'erreur de programmation « controler_table_finale() : invariant (…) » (cles avec sexe, colonne sexe, etat_construite renseigné, qx différent des valeurs combinées, zone_fermee retirée, intensite_analytique posée, sorties à trois lignes, dernier âge tronqué ; troncature cohérente des valeurs et de la combinaison -> (viii') ; âges permutés -> (iv) ; qx > 1, intensité doublée -> (v) ; deux fin_de_table, blocs d'états non ordonnés, état inconnu -> (vi)) (mutation : contrôle retiré)", {
  e <- X$etapes
  tc <- tablexp:::table_construite(e, "sexe", "positionnement")
  ctf <- function(f) erreur_de(tablexp:::controler_table_finale(f, tc, "sexe", TRUE, FALSE, NULL,
                                                                combinaison = e$table_unique$resultat, par_sexe = X0$table))
  inv <- function(f, i) { r <- ctf(f); !is.null(r) && grepl(sprintf("invariant (%s)", i), conditionMessage(r), fixed = TRUE) }
  t <- X$table
  m <- function(...) modifier(t, ...)
  vq <- t$valeurs; vq$qx[3L] <- vq$qx[3L] * (1 + 1e-15); vq$intensite <- -log1p(-vq$qx)
  vs <- t$valeurs; vs$sexe <- "H"; vs <- vs[c("transition", "sexe", setdiff(names(vs), c("transition", "sexe")))]
  ve <- t$valeurs; ve$etat_construite[1L] <- "estimee"
  vt <- t$valeurs[-nrow(t$valeurs), ]; vt$etat[nrow(vt)] <- "fin_de_table"; vt$qx[nrow(vt)] <- 1; vt$intensite <- -log1p(-vt$qx)
  # (viii') : troncature cohérente des valeurs et de la combinaison (le
  # dernier âge retiré, fin de table reportée à 114) : (vii') tient, (viii')
  # lève (dernier âge différent du plus grand omega, 115 ; scripts d'audit,
  # s6.R).
  n <- nrow(t$valeurs)
  vc8 <- e$table_unique$resultat$valeurs_combinees[-n, ]; vc8$qx[n - 1L] <- 1; vc8$etat[n - 1L] <- "fin_de_table"
  c8 <- e$table_unique$resultat; c8$valeurs_combinees <- vc8
  v8 <- t$valeurs[-n, ]; v8$qx[n - 1L] <- 1; v8$etat[n - 1L] <- "fin_de_table"; v8$intensite <- -log1p(-v8$qx)
  rownames(v8) <- NULL
  r8 <- erreur_de(tablexp:::controler_table_finale(m(valeurs = v8), tc, "sexe", TRUE, FALSE, NULL, combinaison = c8, par_sexe = X0$table))
  # (iv), (v), (vi) violés seuls sur la valeur de la table unique.
  v4 <- t$valeurs[c(2L, 1L, 3:n), ]; rownames(v4) <- NULL
  v5 <- t$valeurs; v5$qx[2L] <- 1.5; v5$intensite <- -log1p(-pmin(v5$qx, 1))
  v5b <- t$valeurs; v5b$intensite[2L] <- v5b$intensite[2L] * 2
  v6 <- t$valeurs; v6$etat[n - 1L] <- "fin_de_table"
  v6b <- t$valeurs; v6b$etat[2L] <- "extrapolee"
  v6c <- t$valeurs; v6c$etat[1L] <- "inconnu"
  tous(list(valide = is.null(ctf(t)),
            cles = inv(m(cles = c("transition", "sexe")), "ii'"),
            sexe = inv(m(valeurs = vs), "iii'"),
            etat_c = inv(m(valeurs = ve), "iii'"),
            qx = inv(m(valeurs = vq), "vii'"),
            zone = inv(m(zone_fermee = NULL), "ix'"),
            ia = inv(m(intensite_analytique = data.frame(a = 1)), "ix'"),
            sorties = inv(m(sorties = rbind(t$sorties, t$sorties[1L, ])), "ix'"),
            dernier = inv(m(valeurs = vt), "vii'"),
            troncature = !is.null(r8) && grepl("invariant (viii')", conditionMessage(r8), fixed = TRUE),
            contiguite = inv(m(valeurs = v4), "iv"),
            qx_hors = inv(m(valeurs = v5), "v"),
            intensite = inv(m(valeurs = v5b), "v"),
            deux_fins = inv(m(valeurs = v6), "vi"),
            blocs = inv(m(valeurs = v6b), "vi"),
            etat_inconnu = inv(m(valeurs = v6c), "vi")))
})
XQ <- construire(plan_u(TUQ, fe(age_fin_table = c(112, 112))))
XK <- construire(plan_u(fermeture = fe(methode = "kannisto_k1")))
verifier("TU7 (P) combinaison_qx sous une fermeture à omega commun (112) : q^U = q^F + 0,6 (q^H - q^F) identical() aux tables par sexe recopiées, qx = 1 en 112 seulement, sorties de combinaison_qx ; sous Kannisto K1, intensite_analytique NULL et sorties à deux lignes (le mélange de deux lois de Kannisto n'en est pas une), zone_fermee des deux sexes", {
  tp <- XQ$etapes$table_unique$resultat$tables_par_sexe
  qh <- tp$qx[tp$sexe == "H"]; qf <- tp$qx[tp$sexe == "F"]
  tous(list(qx = identical(XQ$table$valeurs$qx, qf + 0.6 * (qh - qf)),
            fin = identical(which(XQ$table$valeurs$qx == 1), nrow(XQ$table$valeurs)) &&
              identical(XQ$table$valeurs$age[nrow(XQ$table$valeurs)], 112L),
            sorties = identical(XQ$table$sorties$statut, tablexp:::texte_moteur(tablexp:::SORTIES_TABLE_UNIQUE$combinaison_qx$statut)),
            kannisto = is.null(XK$table$intensite_analytique) && nrow(XK$table$sorties) == 2L &&
              !is.null(construire(plan_u(table_unique = NULL, fermeture = fe(methode = "kannisto_k1")))$table$intensite_analytique) &&
              identical(nrow(XK$table$zone_fermee), 2L)))
})
XS <- construire(plan_u(tu(cle_segment = c("b", "a"), poids_hommes = c(0.55, 0.6), provenance_poids_hommes = c("y", "x"),
                           age_depart = c(50, 40)), fermeture = NULL, segmentation = c("sexe", "segment")),
                 JEU_S, ROLES_S)
verifier("TU7 (P) segments (ADR 0022, point 2.3) : cles = c(transition, segment), une table unique par modalité dans l'ordre de la table construite (a puis b), paramètres pris par désignateur (ordre déclaré b, a), table non fermée : tout estimee, dernier âge 90 ; part observée des hommes aux âges de la table, statuts et état nommé (valeurs calculées à la main)", {
  v <- XS$table$valeurs
  tb <- XS$etapes$table_unique$resultat$tables
  po <- XS$etapes$table_unique$resultat$part_observee
  pos <- po$segment == "a" & po$age == 40L
  tous(list(cles = identical(XS$table$cles, c("transition", "segment")),
            ordre = identical(unique(v$segment), c("a", "b")) && identical(tb$segment, c("a", "b")),
            poids = identical(tb$poids_hommes, c(0.6, 0.55)) && identical(tb$age_depart, c(40L, 50L)),
            etats = all(v$etat == "estimee") && identical(range(v$age), c(40L, 90L)) && is.null(XS$table$zone_fermee),
            part = identical(po$evenements_hommes[pos] + 0L, as.integer(JEU_S$evenements[JEU_S$segment == "a" & JEU_S$sexe == "H" & JEU_S$age == 40])) &&
              identical(po$part_hommes_exposition_centrale[pos], 2000 / (2000 + 2200)) &&
              all(po$etat_part_evenements %in% tablexp:::ETATS_PART_OBSERVEE),
            pi_x0 = abs(XS$etapes$table_unique$resultat$valeurs_combinees$part_hommes[v$segment == "b" & v$age == 50L] - 0.55) <=
              2 * .Machine$double.eps))
})
COH <- list(tables_reference = character(0), plage_ages = c(40, 90), ordres = c(1, 2), ordre_variable = "sexe",
            ordre_superieur = "H", ordre_inferieur = "F")
XC <- construire(plan_u(coherence = COH))
XC0 <- construire(plan_u(table_unique = NULL, coherence = COH))
FS <- fe(cle_sexe = c("H", "F", "H", "F"), cle_segment = c("a", "a", "b", "b"), age_raccordement = c(86, 88, 84, 85),
         age_fin_table = c(110, 115, 105, 108), provenance_age_fin_table = rep("p", 4L), age_min_ajustement = c(80, 82, 78, 79),
         age_max_ajustement = rep(90, 4L))
TS <- function(x0b) tu(cle_segment = c("b", "a"), poids_hommes = c(0.55, 0.6), provenance_poids_hommes = c("y", "x"),
                       age_depart = c(x0b, 85))
verifier("TU7 (N) segments et fermeture (audit, A5 ; scripts s5.R) : x0 = 84 refusé pour le segment b, dont x_r(H) = 84 (age_depart_zone_fermee, segment « b » cité) ; x0 = 83 admis, construction aboutie : par segment, dernier âge = plus grand omega (a : 115, b : 108), une ligne fin_de_table, zone_fermee à quatre lignes, une par table finale par sexe (valeurs calculées à la main ; mutation : x_r lu sans le désignateur de segment)", {
  ps <- function(x0b) plan_u(TS(x0b), fermeture = FS, segmentation = c("sexe", "segment"))
  r <- refus_de(valider_plan(ps(84)))
  x <- construire(ps(83), JEU_S, ROLES_S)
  v <- x$table$valeurs
  tous(list(refus = controle(r, "age_depart_zone_fermee", fragment = c("segment = « b »", "sexe « H » : âge de raccordement 84")),
            fins = identical(vapply(c("a", "b"), function(s) max(v$age[v$segment == s]), 0L), c(a = 115L, b = 108L)) &&
              identical(v$age[v$etat == "fin_de_table"], c(115L, 108L)),
            zone = identical(nrow(x$table$zone_fermee), 4L) && "sexe" %in% names(x$table$zone_fermee)))
})
verifier("TU7 (P) part observée sous par_annee (audit, A5) : agrégats répartis sur deux années (exposition par moitiés, événements floor(D / 2) et le reste) ; événements et parts des événements identical() au plan sans par_annee ; exposition et parts d'exposition à 1e-15 près en relatif (somme en flottant ; écart mesuré nul)", {
  j <- rbind(transform(JEU, annee = 2016, exposition_centrale = exposition_centrale / 2, evenements = floor(evenements / 2)),
             transform(JEU, annee = 2017, exposition_centrale = exposition_centrale / 2,
                       evenements = evenements - floor(evenements / 2)))
  j$exposition_initiale <- j$exposition_centrale + j$evenements / 2
  jt <- JEU; jt$exposition_initiale <- jt$exposition_centrale + jt$evenements / 2
  p_an <- plan_u(); p_an$etapes$exposition$par_annee <- TRUE
  pa <- construire(p_an, j, c(ROLES, annee = "annee"))$etapes$table_unique$resultat$part_observee
  pt <- construire(plan_u(), jt)$etapes$table_unique$resultat$part_observee
  # Parts NA (denominateur_nul) aux mêmes âges ; écart relatif sur les autres.
  rel <- function(a, b) {
    if (!identical(is.na(a), is.na(b))) return(Inf)
    k <- !is.na(b) & b != 0
    max(c(0, abs(a[k] - b[k]) / abs(b[k])))
  }
  tous(list(evenements = identical(pa[c("age", "evenements_hommes", "evenements", "part_hommes_evenements",
                                        "etat_part_evenements")],
                                   pt[c("age", "evenements_hommes", "evenements", "part_hommes_evenements",
                                        "etat_part_evenements")]),
            exposition = rel(pa$exposition_centrale, pt$exposition_centrale) <= 1e-15 &&
              rel(pa$part_hommes_exposition_centrale, pt$part_hommes_exposition_centrale) <= 1e-15 &&
              identical(pa$etat_part_exposition_centrale, pt$etat_part_exposition_centrale)))
})
# Résultat de l'étape coherence_regularite sans les lignes de nature unique
# (#492), noms de lignes remis à zéro.
sans_unique <- function(r) lapply(r, function(t) { t <- t[t$nature != "unique", , drop = FALSE]; rownames(t) <- NULL; t })
verifier("TU7 (P) nature finale de la cohérence (ADR 0022, point 7.2) : sous la voie A, l'étape coherence_regularite lit les tables finales par sexe : resultat, hors lignes de nature unique (#492), identical() à celui du même plan sans l'étape table_unique (valeurs seules : nom et statuts de la nature finale testés à part, TU10)",
         identical(sans_unique(XC$etapes$coherence_regularite$resultat),
                   sans_unique(XC0$etapes$coherence_regularite$resultat)))
verifier("TU7 (P) restitutions de l'étape : parametres (voie « combinaison », grandeur « lx », paramètres déclarés, règle, effet_structure « aucune » (#485), statuts), tables (une ligne, règle combinaison_lx_aucun, écart d'arrondi 0) ; sous unite (L0 = 1e5, plan sans fermeture), écart relatif d'arrondi positif et règle combinaison_lx_unite (valeurs calculées à la main)", {
  pt <- X$etapes$table_unique$parametres
  tb <- X$etapes$table_unique$resultat$tables
  xu <- construire(plan_u(tu(arrondi = "unite"), fermeture = NULL))
  tu_ <- xu$etapes$table_unique$resultat$tables
  tous(list(noms = identical(names(pt), c("voie", "grandeur", "cle_segment", "poids_hommes", "provenance_poids_hommes",
                                          "age_depart", "effectif_depart", "arrondi", "regle", "effet_structure",
                                          "statuts")) && identical(pt$effet_structure, "aucune"),
            voie = identical(pt$voie, "combinaison") && identical(pt$grandeur, "lx") &&
              identical(pt$provenance_poids_hommes, TU$provenance_poids_hommes),
            # Quatre éléments de l'effet de structure (#485 ; ADR 0024, point
            # 7.3), les deux derniers NULL sous « aucune », leur nom gardé.
            resultat = identical(names(X$etapes$table_unique$resultat),
                                 c("valeurs_combinees", "tables", "tables_par_sexe", "part_observee",
                                   "effet_structure_attendus", "effet_structure_attendus_ages", "effet_structure_valeur",
                                   "effet_structure_valeur_ages")) &&
              is.null(X$etapes$table_unique$resultat$effet_structure_valeur) &&
              is.null(X$etapes$table_unique$resultat$effet_structure_valeur_ages),
            tables = identical(tb$regle, "combinaison_lx_aucun") && identical(tb$ecart_relatif_max_arrondi, 0) &&
              identical(tb$ages_qx_nul_arrondi, 0L),
            unite = identical(tu_$regle, "combinaison_lx_unite") && tu_$ecart_relatif_max_arrondi > 0 &&
              identical(xu$table$sorties$statut, tablexp:::texte_moteur(tablexp:::SORTIES_TABLE_UNIQUE$combinaison_lx_unite$statut))))
})

# --- E. Catalogue, fiche, rejeu --------------------------------------------------------

verifier("TU8 ETAPES : table_unique au rang 7, après fermeture et avant incertitude (#643 ; marge avant #643), module fermeture, calculer_table_unique, préalables donnees et exposition, non aléatoire, table_construite NA ; MATRICE_RECETTES : 3 lignes oui ; PARAMETRES_ETAPES : voie et effet_structure (#485) gouvernants, sans condition (valeurs calculées à la main)", {
  e <- tablexp:::ETAPES; k <- match("table_unique", e$etape)
  m <- tablexp:::MATRICE_RECETTES[tablexp:::MATRICE_RECETTES$etape == "table_unique", ]
  pe <- tablexp:::PARAMETRES_ETAPES$table_unique
  tous(list(etape = identical(k, 7L) && identical(e$etape[k + c(-1L, 1L)], c("fermeture", "incertitude")) &&
              identical(e$module[k], "fermeture") && identical(e$fonction[k], "calculer_table_unique") &&
              identical(e$prealable[[k]], c("donnees", "exposition")) && identical(e$aleatoire[k], FALSE) &&
              is.na(e$table_construite[k]) && nrow(e) == 14L,
            matrice = identical(m$recette, c("lignes_dates_completes", "agregats", "stocks_successifs")) &&
              all(m$admis == "oui") && all(is.na(m$role_requis)) && all(is.na(m$motif)) && all(is.na(m$estimateur)),
            parametres = identical(pe$parametre, c("voie", "cle_segment", "poids_hommes", "provenance_poids_hommes",
                                                   "age_depart", "effectif_depart", "arrondi", "niveau",
                                                   "effet_structure", "structure_cle_segment", "structure_age",
                                                   "structure_effectif_hommes", "structure_effectif_femmes",
                                                   "structure_provenance", "structure_taux",
                                                   "structure_convention_paiement")) &&
              identical(unique(pe$selon[!is.na(pe$selon)]), c("voie", "effet_structure")) && is.na(pe$selon[1L]) &&
              is.na(pe$selon[9L]) &&
              identical(names(tablexp:::PARAMETRES_ETAPES), e$etape)))
})
verifier("TU8 fiche (ADR 0022, point 9.1) : mêmes champs avec et sans l'étape, VERSION_FICHE = 8 (#541) ; rejouer_fiche() identical() hors execution", {
  r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(X$fiche)), tables_reference = list(tv = T_HF))
  tous(list(champs = identical(names(X$fiche), names(X0$fiche)) && identical(X$fiche$version_fiche, 8L) &&
              identical(tablexp:::VERSION_FICHE, 8L),
            rejeu = identical(sans_execution(r$construction), sans_execution(X))))
})

# --- F. Rapport figé (ADR 0022, point 8) ------------------------------------------------

verifier("TU9 (P) rapport, voie A : section etape_table_unique après etape_fermeture, mention (M-a) mot pour mot (forme corrigée, M808), mention (h4), mention de l'effectif de départ sous aucun seulement ; zone fermée : deux paragraphes, un par sexe, « Zone fermée de la table finale d'un sexe, source de la table unique construite par l'outil (sexe = \"F\") » et « (sexe = \"H\") », phrase neutre par sexe ; aucune « Zone fermée du segment unique » (mutation : libellé par cles seul) ; sans l'étape : « Étape « table_unique » : non demandée par le plan » ; octets identiques sur deux constructions identiques", {
  m <- tablexp:::MENTIONS_RAPPORT
  s <- tablexp:::SECTIONS_RAPPORT
  h <- html(X); h0 <- html(X0)
  hu <- html(construire(plan_u(tu(arrondi = "unite"), fermeture = NULL)))
  ma <- paste("Table unique construite par l'outil à partir des tables finales par sexe de cette construction, selon la",
              "voie, la grandeur et la pondération déclarées au plan. Elle n'est pas la table unique pour tous les assurés",
              "annexée à l'article A132-18-1 du Code des assurances (arrêté du 18 novembre 2024), même construite avec",
              "une pondération de 0,6 pour les hommes et de 0,4 pour les femmes.")
  tous(list(section = identical(s$section[match("etape_fermeture", s$section) + 1L], "etape_table_unique") &&
              identical(s$etape[s$nature == "etape"], tablexp:::ETAPES$etape),
            ma = identical(unname(m[["table_unique_mention_a"]]), ma) && grepl(esc(ma), h, fixed = TRUE),
            h4 = grepl(esc(m[["table_unique_par_sexe"]]), h, fixed = TRUE),
            aucun = grepl(esc(m[["table_unique_effectif_sans_effet"]]), h, fixed = TRUE) &&
              !grepl(esc(m[["table_unique_effectif_sans_effet"]]), hu, fixed = TRUE) &&
              grepl(esc(ma), hu, fixed = TRUE),
            zone = grepl("Zone fermée de la table finale d'un sexe, source de la table unique construite par l'outil (sexe = &quot;F&quot;) : âges 88 à 115",
                         h, fixed = TRUE) &&
              grepl("Zone fermée de la table finale d'un sexe, source de la table unique construite par l'outil (sexe = &quot;H&quot;) : âges 86 à 110",
                    h, fixed = TRUE) &&
              grepl("Table finale d'un sexe, source de la table unique construite par l'outil (sexe = &quot;H&quot;) : Les valeurs de la zone fermée",
                    h, fixed = TRUE) &&
              !grepl("segment unique", h, fixed = TRUE),
            absente = grepl("Étape « table_unique » : non demandée par le plan (chemin etapes/table_unique absent de l'objet).",
                            h0, fixed = TRUE) && !grepl(esc(ma), h0, fixed = TRUE),
            octets = identical(ecrire_rapport(X), ecrire_rapport(construire(plan_u())))))
})

verifier("TU9 (P) rapport, voie A : mention (h4) (table_unique_par_sexe) seulement si l'étape fermeture est dans l'objet (avis d'actuary, C1) : présente sous le plan avec fermeture, absente sous plan_u(fermeture = NULL), (M-a) présente dans les deux (valeurs calculées à la main ; mutation : condition retirée)", {
  m <- tablexp:::MENTIONS_RAPPORT
  debut <- "Sous une table unique par combinaison, les restitutions de l'étape fermeture"
  hs <- html(construire(plan_u(fermeture = NULL)))
  tous(list(texte = startsWith(unname(m[["table_unique_par_sexe"]]), debut),
            avec = grepl(debut, html(X), fixed = TRUE),
            sans = !grepl(debut, hs, fixed = TRUE),
            ma = grepl(esc(m[["table_unique_mention_a"]]), hs, fixed = TRUE)))
})

# --- G. Cohérence de nature unique (#492 ; ADR 0022, points 7.1 à 7.4 et 15.3) ------------

# Textes (h1) et (h2) d'actuary-approfondi (ADR 0022, point 15.3), mot pour mot ; H2_FINALE : texte T2 de #550
# (commentaire 7705406959 ; lecture intermédiaire de la règle A2, M982) ; H1_FINALE : « construite par l'outil »
# ajouté par #549 (règle A2, M982).
H1_FINALE <- paste("tables finales par sexe (recalculées depuis les étapes ; x$table est la table unique construite",
                   "par l'outil), zone fermée comprise")
H1_UNIQUE <- "table unique construite par l'outil (x$table), combinaison des tables finales par sexe"
H2_FINALE <- paste("état de l'âge dans la table finale du sexe (estimee, remplacee, extrapolee, fin_de_table), recopié des",
                   "tables finales par sexe ; NA sur les lignes des natures construite et reference ; sur les lignes de",
                   "nature unique, état de la table unique construite par l'outil (statut de nature unique)")
H2_UNIQUE <- paste("état de l'âge dans la table unique construite par l'outil, recopié de x$table : fin_de_table au plus",
                   "grand ω ; sinon l'état le plus éloigné de l'observation parmi les sexes qui contribuent à l'âge ;",
                   "estimee : la valeur ne dépend que de valeurs à l'état estimee des tables finales par sexe ; NA sur",
                   "les lignes des natures construite et reference")
H5_DIFFERENCES <- paste("en zone fermée des tables finales par sexe, des différences premières non croissantes sont",
                        "attendues par la forme aux très grands âges (Lignes directrices, chap. 4, II.1, p. 37 : exception",
                        "des âges très élevés) ; s'y ajoutent, aux âges de raccordement des sexes, la rencontre d'une valeur",
                        "estimée et d'une valeur de la loi de fermeture, et, sous une combinaison en l_x, la variation de la",
                        "part implicite des hommes et la fin de table du sexe dont ω est le plus petit ; aucun verdict")
H3_REGULARITE <- paste("S_z non évalué sur la table de nature unique : les sauts en ω, et à l'âge de fin de table du sexe",
                       "dont ω est le plus petit, y domineraient")
# Statuts des colonnes etat_superieure et etat_inferieure de ordre_segments
# sous une table unique sans marge (#557 ; textes F2 et U0 de la
# spécification d'actuary-approfondi, étape (0′) de B62, mot pour mot).
F2_557 <- sprintf(paste("état de l'âge (estimee, remplacee, extrapolee, fin_de_table) dans la table finale du sexe, pour",
                        "le segment de la modalité de la colonne %s, lu âge par âge dans la colonne etat des tables",
                        "finales par sexe (recalculées depuis les étapes) ; NA sur les lignes des natures construite et",
                        "reference"), c("superieure", "inferieure"))
U0_557 <- sprintf(paste("état de l'âge (estimee, remplacee, extrapolee, fin_de_table) dans la table unique construite par",
                        "l'outil (x$table), pour le segment de la modalité de la colonne %s, lu âge par âge dans sa",
                        "colonne etat (règle de l'état : statut de la colonne etat de nature unique, table ages) ; lignes",
                        "présentes seulement pour un ordre déclaré sur la variable segment (ordre déclaré sur sexe :",
                        "ligne de synthèse sans_objet, aucune ligne) ; NA sur les lignes des natures construite et",
                        "reference"), c("superieure", "inferieure"))
statut_de <- function(cr, table, grandeur, nature) {
  st <- cr$parametres$statuts
  st$statut[st$table == table & st$grandeur == grandeur & st$nature == nature]
}
# Appel direct de la fonction d'étape (tables de référence absentes, ordre 1,
# plage des deux premiers âges) ; `finale` et `unique` écrits à la main.
coh <- function(construite, segmentation, ov, os, oi, finale = NULL, unique = NULL)
  tablexp:::calculer_coherence_regularite(construite, list(), segmentation, c(0, 1), 1, ov, os, oi,
                                          "dernier_anniversaire", finale = finale, unique = unique)
# Table unique (liste x$table réduite aux éléments lus) d'une combinaison
# cb() par segment.
tu_de <- function(l) {
  v <- do.call(rbind, lapply(names(l), function(s)
    data.frame(transition = "vivant -> deces", segment = s, age = l[[s]]$age, qx = l[[s]]$qx, etat = l[[s]]$etat,
               stringsAsFactors = FALSE)))
  list(cles = c("transition", "segment"), valeurs = v)
}
fin_de <- function(l) do.call(rbind, lapply(names(l), function(k) {
  s <- strsplit(k, ".", fixed = TRUE)[[1L]]
  data.frame(sexe = s[1L], segment = s[2L], age = seq_along(l[[k]]) - 1L, qx = l[[k]],
             etat = c(rep("estimee", length(l[[k]]) - 1L), "fin_de_table"), stringsAsFactors = FALSE)
}))

verifier("TU10 (P) voie A, nature unique (ADR 0022, points 7.1 à 7.3) : séries recopiées de x$table (qx et etat identical()), étendue 40 à 115, après la nature finale ; aucune ligne de régularité de nature unique ; parametres$tables : construite, finale, unique, noms (h1) mot pour mot ; statuts = STATUTS_COHERENCE_REGULARITE, puis ceux de la nature finale avec le statut d'etat (h2) et ceux d'etat_superieure et d'etat_inferieure (F2, #557), puis STATUTS_UNIQUE_COHERENCE (etat (h2), etat_superieure et etat_inferieure (U0, #557), différences premières, S_z (h3) mot pour mot ; textes visés par actuary) ; ordre sur sexe : synthèse sans_objet sur la nature unique ; décomptes unique_* ; aucun avertissement de l'étape ; rapport figé : nom de la nature unique restitué (valeurs calculées à la main ; mutation : nature unique non évaluée)", {
  cr <- XC$etapes$coherence_regularite
  a <- cr$resultat$ages; u <- a$nature == "unique"
  syn <- cr$resultat$ordre_segments_synthese
  sf <- tablexp:::STATUTS_FINALE_COHERENCE
  sf$statut[sf$table == "ages" & sf$grandeur == "etat"] <- tablexp:::texte_moteur(H2_FINALE)
  sf$statut[sf$table == "ordre_segments" & sf$grandeur %in% c("etat_superieure", "etat_inferieure")] <-
    tablexp:::texte_moteur(F2_557)
  tous(list(series = identical(a$qx[u], XC$table$valeurs$qx) && identical(a$etat[u], XC$table$valeurs$etat) &&
              identical(a$age[u], 40:115) && identical(unique(a$nature), c("construite", "finale", "unique")) &&
              all(a$segment[u] == "sans segmentation"),
            regularite = !any(cr$resultat$regularite$nature == "unique"),
            tables = identical(cr$parametres$tables$nature, c("construite", "finale", "unique")) &&
              identical(cr$parametres$tables$nom[2:3], c(H1_FINALE, H1_UNIQUE)) &&
              !any(grepl("table finale (x$table)", cr$parametres$tables$nom, fixed = TRUE)),
            statuts = identical(cr$parametres$statuts, rbind(tablexp:::STATUTS_COHERENCE_REGULARITE, sf,
                                                             tablexp:::STATUTS_UNIQUE_COHERENCE)) &&
              identical(statut_de(cr, "ages", "etat", "finale"), H2_FINALE) &&
              identical(statut_de(cr, "ages", "etat", "unique"), H2_UNIQUE) &&
              identical(statut_de(cr, "ordre_segments", "etat_superieure", "finale"), F2_557[1L]) &&
              identical(statut_de(cr, "ordre_segments", "etat_inferieure", "finale"), F2_557[2L]) &&
              identical(statut_de(cr, "ordre_segments", "etat_superieure", "unique"), U0_557[1L]) &&
              identical(statut_de(cr, "ordre_segments", "etat_inferieure", "unique"), U0_557[2L]) &&
              identical(statut_de(cr, "ages", "differences_croissantes", "unique"), H5_DIFFERENCES) &&
              identical(statut_de(cr, "regularite", "regularite", "unique"), H3_REGULARITE),
            sexe = identical(syn$etat[syn$nature == "unique"], "sans_objet") &&
              identical(syn$variable[syn$nature == "unique"], "sexe"),
            decomptes = identical(cr$diagnostics$unique_segments_evalues, 1L) &&
              identical(cr$diagnostics$unique_ages_evalues, 76L) &&
              identical(cr$diagnostics$unique_ordre_segments_sans_objet, 1L) &&
              identical(cr$diagnostics[names(XC0$etapes$coherence_regularite$diagnostics)],
                        XC0$etapes$coherence_regularite$diagnostics),
            avertissements = !any(XC$avertissements$etape == "coherence_regularite"),
            rapport = grepl(esc(H1_UNIQUE), html(XC), fixed = TRUE)))
})
verifier("TU10 (P) sans l'étape table_unique, nom et statut d'etat de la nature finale inchangés (NOM_TABLE_FINALE, « recopié de x$table ») et aucune nature unique ; sans fermeture, voie A : nature unique après la table construite, sans nature finale, colonne etat NA sur la table construite (valeurs calculées à la main ; mutation : variante choisie sans tester la présence de la table unique)", {
  c0 <- XC0$etapes$coherence_regularite
  xs <- construire(plan_u(coherence = COH, fermeture = NULL))
  cs <- xs$etapes$coherence_regularite
  as_ <- cs$resultat$ages
  tous(list(inchange = identical(c0$parametres$tables$nom[2L], tablexp:::NOM_TABLE_FINALE) &&
              grepl("recopié de x$table ;", statut_de(c0, "ages", "etat", "finale"), fixed = TRUE) &&
              !any(c0$resultat$ages$nature == "unique") && !any(c0$parametres$statuts$nature == "unique"),
            sans_fermeture = identical(cs$parametres$tables$nature, c("construite", "unique")) &&
              identical(unique(as_$nature), c("construite", "unique")) &&
              all(is.na(as_$etat[as_$nature == "construite"])) &&
              identical(as_$qx[as_$nature == "unique"], xs$table$valeurs$qx) &&
              !any(cs$parametres$statuts$nature == "finale")))
})
verifier("TU10 (P) test 9 de la spécification (§ 9) : le contre-exemple exact du § 2.3 (q^H = 0,5 aux deux âges, q^F = 0 puis 0,01, w = 0,5) rend sur la nature unique une décroissance restituée (croissance FALSE à l'âge 0, q^U 0,25 puis 0,1733...), décompte unique_croissance_en_defaut = 1, sans verdict ni avertissement ; la nature finale (tables par sexe) ne présente aucun défaut de croissance (valeurs calculées à la main ; mutation : nature unique non évaluée)", {
  r <- cb(0:2, c(0.5, 0.5, 1), rep("estimee", 3L), 0:2, c(0, 0.01, 1), rep("estimee", 3L), "lx", 0.5, 0L, 1, "aucun")
  fin <- data.frame(sexe = rep(c("H", "F"), each = 3L), age = rep(0:2, 2L), qx = c(0.5, 0.5, 1, 0, 0.01, 1),
                    etat = rep(c("estimee", "estimee", "fin_de_table"), 2L), stringsAsFactors = FALSE)
  uni <- list(cles = "transition", valeurs = data.frame(transition = "vivant -> deces", age = r$age, qx = r$qx,
                                                       etat = r$etat, stringsAsFactors = FALSE))
  cr <- coh(fin[fin$age <= 1L, ], "sexe", character(0), character(0), character(0), finale = list(valeurs = fin),
            unique = uni)
  a <- cr$resultat$ages; u <- a$nature == "unique"
  tous(list(decroissance = identical(a$croissance[u][1L], FALSE) && abs(a$qx[u][1L] - 0.25) <= 1e-15 &&
              a$qx[u][2L] < a$qx[u][1L],
            decompte = identical(cr$diagnostics$unique_croissance_en_defaut, 1L) &&
              identical(cr$resultat$coherence$croissance_ages_en_defaut[cr$resultat$coherence$nature == "unique"], "0") &&
              identical(cr$diagnostics$finale_croissance_en_defaut, 0L),
            sans_verdict = identical(nrow(cr$avertissements), 0L) && !any(grepl("verdict", names(cr$resultat))) &&
              !any(grepl("verdict", names(cr$diagnostics)))))
})
verifier("TU10 (P) omega distincts (réserve d'actuary, ADR 0022, point 7.3) : omega_H = 1 < omega_F = 3, w = 0,5 : q^U = 0,6 au plus petit omega (part pi_1 = 0,5 de la convention q = 1 des hommes), puis q^U = q^F = 0,3 : décroissance restituée sur la nature unique, sans verdict ni avertissement ; statut « omega distincts » restitué (valeurs calculées à la main)", {
  r <- cb(0:1, c(0.1, 1), c("estimee", "fin_de_table"), 0:3, c(0.1, 0.2, 0.3, 1), c(rep("estimee", 3L), "fin_de_table"),
          "lx", 0.5, 0L, 1, "aucun")
  uni <- list(cles = "transition", valeurs = data.frame(transition = "vivant -> deces", age = r$age, qx = r$qx,
                                                       etat = r$etat, stringsAsFactors = FALSE))
  cons <- data.frame(sexe = rep(c("H", "F"), each = 2L), age = rep(0:1, 2L), qx = c(0.1, 0.2, 0.1, 0.2))
  cr <- coh(cons, "sexe", character(0), character(0), character(0), unique = uni)
  a <- cr$resultat$ages; u <- a$nature == "unique"
  tous(list(valeurs = abs(a$qx[u][2L] - 0.6) <= 1e-15 && abs(a$qx[u][3L] - 0.3) <= 1e-15,
            decroissance = identical(a$croissance[u][2L], FALSE) &&
              identical(cr$resultat$coherence$croissance_ages_en_defaut[cr$resultat$coherence$nature == "unique"], "1"),
            statut = identical(length(statut_de(cr, "ages", "qx", "unique")), 1L) &&
              grepl("aucun verdict", statut_de(cr, "ages", "qx", "unique"), fixed = TRUE),
            sans_verdict = identical(nrow(cr$avertissements), 0L)))
})
verifier("TU10 (P) II.3 sur la nature unique, contre-exemples exacts d'actuary (F (c), M807) : en q_x, segment a (q^H 0,02 ; q^F 0,01 ; w 0,9) -> 0,019 et b (0,03 ; 0,015 ; w 0,1) -> 0,0165 ; en l_x, w = 0,5, âge 0 : a (0,1 ; 0,1), b (0,9 ; 0,1), âge 1 : a et b (0,5 ; 0,1) -> q^U_1 = 0,30 (a) et 0,14 (b) ; ordre déclaré segment b >= a vérifié sur les tables par sexe (nature finale, aucun défaut), en défaut sur la nature unique (aux deux âges en q_x, à l'âge 1 en l_x), restitué sans verdict ; ordre sur sexe : sans_objet sur la nature unique, évalué sur la nature finale (valeurs calculées à la main ; mutation : II.3 non évalué sur la nature unique)", {
  # En q_x : deux âges de mêmes taux, fin de table hors plage (âge 2).
  fq <- fin_de(list(H.a = c(0.02, 0.02, 1), F.a = c(0.01, 0.01, 1), H.b = c(0.03, 0.03, 1), F.b = c(0.015, 0.015, 1)))
  pr <- function(h, f, w) cb(0:2, h, c("estimee", "estimee", "fin_de_table"), 0:2, f, c("estimee", "estimee", "fin_de_table"),
                             "qx", w)
  uq <- tu_de(list(a = pr(c(0.02, 0.02, 1), c(0.01, 0.01, 1), 0.9), b = pr(c(0.03, 0.03, 1), c(0.015, 0.015, 1), 0.1)))
  ov <- c("sexe", "segment"); os <- c("H", "b"); oi <- c("F", "a")
  sg <- c("sexe", "segment")
  cq <- coh(fq[fq$age <= 1L, ], sg, ov, os, oi, finale = list(valeurs = fq), unique = uq)
  # En l_x : w = 0,5, x0 = 0, L0 = 1, sans arrondi.
  fl <- fin_de(list(H.a = c(0.1, 0.5, 1), F.a = c(0.1, 0.1, 1), H.b = c(0.9, 0.5, 1), F.b = c(0.1, 0.1, 1)))
  pl <- function(h, f) cb(0:2, h, c("estimee", "estimee", "fin_de_table"), 0:2, f, c("estimee", "estimee", "fin_de_table"),
                          "lx", 0.5, 0L, 1, "aucun")
  ul <- tu_de(list(a = pl(c(0.1, 0.5, 1), c(0.1, 0.1, 1)), b = pl(c(0.9, 0.5, 1), c(0.1, 0.1, 1))))
  cl <- coh(fl[fl$age <= 1L, ], sg, ov, os, oi, finale = list(valeurs = fl), unique = ul)
  q1 <- function(u, s) u$valeurs$qx[u$valeurs$segment == s & u$valeurs$age == 1L]
  syn <- function(cr, nat, v) { s <- cr$resultat$ordre_segments_synthese; s[s$nature == nat & s$variable == v, ] }
  tous(list(qx = abs(uq$valeurs$qx[1L] - 0.019) <= 1e-15 && abs(uq$valeurs$qx[4L] - 0.0165) <= 1e-15,
            lx = abs(q1(ul, "a") - 0.3) <= 1e-15 && abs(q1(ul, "b") - 0.14) <= 1e-15,
            finale = all(syn(cq, "finale", "segment")$ages_en_defaut == 0L) &&
              all(syn(cl, "finale", "segment")$ages_en_defaut == 0L) && identical(nrow(syn(cq, "finale", "segment")), 2L),
            unique_q = identical(syn(cq, "unique", "segment")$liste_ages_en_defaut, "0, 1"),
            unique_l = identical(syn(cl, "unique", "segment")$liste_ages_en_defaut, "1") &&
              identical(syn(cl, "unique", "segment")$autres, "sans autre variable"),
            sexe = identical(syn(cq, "unique", "sexe")$etat, "sans_objet") &&
              identical(syn(cq, "finale", "sexe")$etat, c("produite", "produite")),
            decompte = identical(cl$diagnostics$unique_ordre_segments_en_defaut, 1L) &&
              identical(cl$diagnostics$finale_ordre_segments_en_defaut, 0L),
            etats = all(c("etat_superieure", "etat_inferieure") %in% names(cl$resultat$ordre_segments)),
            sans_verdict = identical(nrow(cq$avertissements), 0L) && identical(nrow(cl$avertissements), 0L)))
})
verifier("TU10 (P) II.1 sous combinaison_qx (F (d), ADR 0022, point 7.3) : la nature unique est évaluée aussi sous la combinaison en q_x, séries recopiées de x$table (qx identical()), étendue 40 à 112 ; et, construction segmentée sans fermeture (sexe, segment), ordre sur segment évalué sur la nature unique aux âges communs (produite, segment a contre b), ordre sur sexe sans_objet (valeurs calculées à la main)", {
  xq <- construire(plan_u(TUQ, fe(age_fin_table = c(112, 112)), coherence = COH))
  aq <- xq$etapes$coherence_regularite$resultat$ages
  coh_s <- modifier(COH, ordre_variable = c("sexe", "segment"), ordre_superieur = c("H", "a"), ordre_inferieur = c("F", "b"))
  xs <- construire(plan_u(tu(cle_segment = c("b", "a"), poids_hommes = c(0.55, 0.6), provenance_poids_hommes = c("y", "x"),
                             age_depart = c(50, 40)), fermeture = NULL, segmentation = c("sexe", "segment"),
                          coherence = coh_s), JEU_S, ROLES_S)
  s <- xs$etapes$coherence_regularite$resultat$ordre_segments_synthese
  su <- s[s$nature == "unique", ]
  tous(list(qx = identical(aq$qx[aq$nature == "unique"], xq$table$valeurs$qx) &&
              identical(aq$age[aq$nature == "unique"], 40:112),
            segments = identical(su$variable, c("sexe", "segment")) && identical(su$etat, c("sans_objet", "produite")) &&
              identical(su$ages_examines[2L], 51L) &&
              identical(unique(xs$etapes$coherence_regularite$resultat$ages$segment[
                xs$etapes$coherence_regularite$resultat$ages$nature == "unique"]), c("segment = a", "segment = b"))))
})

# Témoins W1 et W2 de #557 (spécification d'actuary-approfondi, étape (0′) de
# B62) : construction segmentée (sexe, segment) avec fermeture par segment,
# table unique par segment, ordre déclaré sur sexe (H > F) et sur segment
# (a > b) ; W2 : même plan sous une marge par segment (échelle intensite,
# facteur 0,9 pour a et b).
COH_S557 <- modifier(COH, ordre_variable = c("sexe", "segment"), ordre_superieur = c("H", "a"),
                     ordre_inferieur = c("F", "b"))
P_W1 <- plan_u(TS(83), fermeture = FS, segmentation = c("sexe", "segment"), coherence = COH_S557)
P_W2 <- local({
  p <- P_W1
  p$etapes$marge <- list(echelle = "intensite", cle_sexe = character(0), cle_segment = c("a", "b"), facteur = c(0.9, 0.9),
                         provenance_facteur = c("abattement déclaré", "abattement déclaré"), taux_techniques = c(0, 0.02),
                         convention_paiement = "a_echoir")
  p$etapes <- p$etapes[c(setdiff(names(p$etapes), c("marge", "coherence_regularite")), "marge", "coherence_regularite")]
  p
})
XW1 <- construire(P_W1, JEU_S, ROLES_S)
XW2 <- construire(P_W2, JEU_S, ROLES_S)
# Lignes de nature unique de ordre_segments, états de x$table au segment et à
# l'âge, statuts etat_superieure et etat_inferieure d'une nature.
os_u <- function(x) { d <- x$etapes$coherence_regularite$resultat$ordre_segments; d[d$nature == "unique", ] }
etat_tu <- function(x, s, a) x$table$valeurs$etat[match(paste(s, a), paste(x$table$valeurs$segment, x$table$valeurs$age))]
st_os <- function(x, nat) c(statut_de(x$etapes$coherence_regularite, "ordre_segments", "etat_superieure", nat),
                            statut_de(x$etapes$coherence_regularite, "ordre_segments", "etat_inferieure", nat))
verifier("TU10 (P) W1 (#557) : construction segmentée (sexe, segment) avec fermeture et table unique, ordre sur segment a > b : 69 lignes de nature unique dans ordre_segments, etat_superieure et etat_inferieure égaux, âge par âge, à la colonne etat de x$table aux segments a et b ; au moins deux états distincts sur chaque colonne ; statuts etat_superieure et etat_inferieure de nature unique = U0, de nature finale = F2 (littéraux) (valeurs mesurées ; mutations : F0 sous la table unique ; variante « avant marge » sans marge)", {
  du <- os_u(XW1)
  tous(list(lignes = identical(nrow(du), 69L) && all(du$variable == "segment"),
            etats = identical(du$etat_superieure, etat_tu(XW1, "a", du$age)) &&
              identical(du$etat_inferieure, etat_tu(XW1, "b", du$age)),
            melanges = length(unique(du$etat_superieure)) >= 2L && length(unique(du$etat_inferieure)) >= 2L,
            u0 = identical(st_os(XW1, "unique"), U0_557),
            f2 = identical(st_os(XW1, "finale"), F2_557)))
})
verifier("TU10 (P) W2 (#557) : même plan sous une marge par segment : lignes de nature unique de ordre_segments identical() à celles de W1, etat_superieure et etat_inferieure égaux à la colonne etat de x$table après marge aux segments a et b ; statuts etat_superieure et etat_inferieure de nature unique = U1, de nature finale = F2 (littéraux) (valeurs mesurées ; mutations : U0 sous la marge ; F1 sous la table unique)", {
  du <- os_u(XW2)
  U1 <- sprintf(paste("état de l'âge (estimee, remplacee, extrapolee, fin_de_table) dans la table unique construite par",
                      "l'outil avant marge, pour le segment de la modalité de la colonne %s, lu âge par âge dans sa",
                      "colonne etat (x$table est la table après marge ; la marge ne change que qx et intensite, la",
                      "colonne etat est identique dans les deux tables ; règle de l'état : statut de la colonne etat",
                      "de nature unique, table ages) ; lignes présentes seulement pour un ordre déclaré sur la variable",
                      "segment (ordre déclaré sur sexe : ligne de synthèse sans_objet, aucune ligne) ; NA sur les",
                      "lignes des natures construite et reference"), c("superieure", "inferieure"))
  tous(list(lignes = identical(du, os_u(XW1)),
            etats = identical(du$etat_superieure, etat_tu(XW2, "a", du$age)) &&
              identical(du$etat_inferieure, etat_tu(XW2, "b", du$age)),
            u1 = identical(st_os(XW2, "unique"), U1),
            f2 = identical(st_os(XW2, "finale"), F2_557)))
})

# --- H. Voie B : population regroupée, structure par sexe (#491 ; ADR 0022, points 2.2, 2.4, 5.2, 5.3, 6.4 (E-3), 8.2
#        et 15.2 ; spécification, § 3 et § 9, test 7 ; QM2 (b), M782 ; réponse (g) d'actuary, M809) ------------------

# Table de référence sans distinction de sexe (modalité ensemble), pour le
# positionnement d'une construction sans sexe dans la segmentation ; même clé
# « tv » que T_HF.
T_E <- table_reference(data.frame(age = 0:120, sexe = "ensemble", qx = q_ref(0.9), stringsAsFactors = FALSE),
                       "Gompertz-Makeham écrite à la main, sans distinction de sexe", "importee",
                       "valeurs écrites dans tests/unitaires/test_table_unique.R")
# niveau : N1 (a), M810 (#484), requis sous population_regroupee.
TUB <- list(voie = "population_regroupee", niveau = 0.95, effet_structure = "aucune")
# Plan de la voie B : positionnement par SMR sur T_E, segmentation sans sexe,
# brut de Poisson (test 7) ; `brut` NULL l'omet.
plan_b <- function(table_unique = TUB, segmentation = character(0), par_annee = FALSE, brut = TRUE) {
  p <- plan_u(table_unique = table_unique, fermeture = NULL, segmentation = segmentation)
  p$etapes$exposition$par_annee <- par_annee
  if (brut) p$etapes <- c(p$etapes[c("donnees", "exposition")], list(brut = list(estimateurs = "poisson", niveau = 0.95)),
                          p$etapes[setdiff(names(p$etapes), c("donnees", "exposition"))])
  p
}
construire_b <- function(p, donnees = JEU, roles = ROLES, tables = list(tv = T_E))
  construire_table(donnees, roles, p, tables_reference = tables)
XB <- construire_b(plan_b())
XB0 <- construire_b(plan_b(table_unique = NULL))
# Données sans le rôle sexe : agrégats sommés sur les sexes, à la main.
JEU_U <- local({
  a <- AGES
  data.frame(age = as.double(a),
             exposition_centrale = vapply(a, function(x) sum(JEU$exposition_centrale[JEU$age == x]), 0),
             exposition_initiale = vapply(a, function(x) sum(JEU$exposition_initiale[JEU$age == x]), 0),
             evenements = vapply(a, function(x) sum(JEU$evenements[JEU$age == x]), 0))
})
ROLES_U <- ROLES[names(ROLES) != "sexe"]
XBU <- construire_b(plan_b(), JEU_U, ROLES_U)
# Portefeuille simulé (lignes à dates complètes), loi de jeu_reference(), 3 000
# têtes, graine propre à ce fichier (20260491, hors des plages déclarées de
# tests/controles/graines_admises.csv) ; mêmes rôles que
# tests/unitaires/test_validation.R.
JEU_L <- local({
  gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  loi <- list(deces = list(table = gm, facteurs = c(H = 1, F = 0.6)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme", n = 3000, proportion_hommes = 0.5, age_min = 20, age_max = 75, origine = D_("2005-01-01"))
  simuler_portefeuille(loi, pf, list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), 20260491L)
})
ROLES_L <- c(id_contrat = "id_contrat", id_tete = "id_tete", sexe = "sexe", date_naissance = "date_naissance",
             date_entree = "date_entree", date_sortie = "date_sortie", cause_sortie = "cause_sortie")

verifier("TU11 (N) plan, voie B : regroupee_avec_sexe (segmentation sexe, ou sexe et segment ; module fermeture) ; parametre_inattendu pour cle_segment et poids_hommes sous population_regroupee (règle 3.3 de l'ADR 0017, gouvernant voie) ; table_unique_sans_table_construite sous la voie B (aucune étape productrice) ; aucun refus regroupee_sans_role_sexe (M782) (mutations : contrôle retiré ; voie B rendue au domaine des paramètres de la combinaison)", {
  r_sexe <- refus_de(valider_plan(plan_b(segmentation = "sexe")))
  r_deux <- refus_de(valider_plan(plan_b(segmentation = c("sexe", "segment"))))
  r_cle <- refus_de(valider_plan(plan_b(modifier(TUB, cle_segment = character(0)))))
  r_poids <- refus_de(valider_plan(plan_b(modifier(TUB, poids_hommes = 0.6))))
  p_sans <- plan_b(); p_sans$etapes$positionnement <- NULL
  tous(list(sexe = controle(r_sexe, "regroupee_avec_sexe", fragment = c("« population_regroupee »", "« sexe »")),
            deux = controle(r_deux, "regroupee_avec_sexe", fragment = "« sexe », « segment »"),
            cle = controle(r_cle, "parametre_inattendu", module = "construire_table", fragment = "« cle_segment »"),
            poids = controle(r_poids, "parametre_inattendu", module = "construire_table", fragment = "« poids_hommes »"),
            sans = controle(refus_de(valider_plan(p_sans)), "table_unique_sans_table_construite", module = "construire_table"),
            sans_role = is.null(refus_de(construire_b(plan_b(), JEU_U, ROLES_U)))))
})
verifier("TU11 (P) plans valides sous la voie B : sans segmentation, segmentation segment, par année ; aller-retour lire_plan(ecrire_plan(p)) identical() sous la locale de la session et sous LC_CTYPE = C ; PARAMETRES_ETAPES : population_regroupee au domaine de voie, absente des valeurs d'emploi des paramètres de la combinaison, seule valeur d'emploi de niveau (#484, N1 (a)) (valeurs calculées à la main)", {
  plans <- list(vide = plan_b(), segment = plan_b(segmentation = "segment"), annee = plan_b(par_annee = TRUE))
  cn <- function(p) tablexp:::canoniser_plan(p, tablexp:::CHAMPS_PLAN, tablexp:::PARAMETRES_ETAPES,
                                             tablexp:::ordres_canoniques())
  sous_c <- function(expr) {
    ancienne <- Sys.getlocale("LC_CTYPE"); on.exit(Sys.setlocale("LC_CTYPE", ancienne)); Sys.setlocale("LC_CTYPE", "C")
    force(expr)
  }
  ar <- function(p) { c1 <- cn(p); identical(lire_plan(ecrire_plan(c1)), c1) && sous_c(identical(lire_plan(ecrire_plan(c1)), c1)) }
  pe <- tablexp:::PARAMETRES_ETAPES$table_unique
  tous(c(lapply(plans, function(p) { r <- refus_de(valider_plan(p)); if (is.null(r)) TRUE else r$motif }),
         setNames(lapply(plans, ar), paste0("aller_retour_", names(plans))),
         list(domaine = grepl("population_regroupee", pe$domaine[1L], fixed = TRUE) &&
                !any(vapply(unclass(pe$valeurs)[pe$parametre != "niveau"], function(v) "population_regroupee" %in% v, NA)),
              voies = identical(tablexp:::VOIES_TABLE_UNIQUE, c("combinaison_qx", "combinaison_lx", "population_regroupee")),
              niveau = identical(unclass(pe$valeurs)[[match("niveau", pe$parametre)]], "population_regroupee") &&
                identical(pe$selon[pe$parametre == "niveau"], "voie"))))
})
verifier("TU11 (P) x$table sous la voie B (ADR 0022, point 3.7) : identical() à celle du même plan sans l'étape, rôle sexe déclaré ou non ; étapes communes identical() ; un seul appel de table_finale() (aucun second passage ; compteur sous trace()) ; aucune nature unique ; resultat sans valeurs_combinees (mutation : second passage sous la voie B)", {
  ns <- asNamespace("tablexp")
  n <- 0L
  suppressMessages(trace("table_finale", function() n <<- n + 1L, where = ns, print = FALSE))
  on.exit(suppressMessages(untrace("table_finale", where = ns)))
  invisible(construire_b(plan_b()))
  n1 <- n
  tous(list(table = identical(XB$table, XB0$table),
            sans_role = identical(XBU$table, construire_b(plan_b(table_unique = NULL), JEU_U, ROLES_U)$table),
            etapes = identical(XB$etapes[names(XB0$etapes)], XB0$etapes),
            un_passage = identical(n1, 1L),
            combinees = is.null(XB$etapes$table_unique$resultat$valeurs_combinees)))
})
verifier("TU11 (P) structure par sexe, agrégats (spécification, § 3) : événements et expositions centrale et initiale par sexe et par âge identical() aux cellules du jeu écrit à la main (valeur calculée à la main) ; totaux = hommes + femmes ; événements totaux identical() à la table d'exposition du plan, exposition à 1e-15 près en relatif ; parts dans [0, 1] ou NA sous denominateur_nul ; structure_sexe_age = structure_sexe sans année ; globale : sommes calculées à la main (mutation : groupe femmes par différence avec le total)", {
  r <- XB$etapes$table_unique$resultat
  s <- r$structure_sexe
  ex <- XB$etapes$exposition$resultat$exposition
  jh <- JEU[JEU$sexe == "H", ]; jf <- JEU[JEU$sexe == "F", ]
  parts <- function(p, e) all(is.na(p) == (e == "denominateur_nul")) && all(p[!is.na(p)] >= 0 & p[!is.na(p)] <= 1)
  rel <- function(a, b) max(abs(a - b) / pmax(abs(b), .Machine$double.xmin))
  g <- r$structure_sexe_globale
  tous(list(noms = identical(names(r), c("etat_structure_sexe", "structure_sexe", "structure_sexe_age",
                                         "structure_sexe_globale", "informativite_sexe")) &&
              identical(r$etat_structure_sexe, "mesuree"),
            colonnes = identical(names(s), c("age", unlist(lapply(c("evenements", "exposition_centrale", "exposition_initiale"),
                                                                  function(k) c(paste0(k, c("_hommes", "_femmes", "_non_renseigne")),
                                                                                k, paste0(c("part_hommes_", "part_non_renseigne_",
                                                                                            "etat_part_"), k)))))),
            # #484 : groupe non renseigné nul sans ligne sans sexe ; diagnostic à l'état aucune_ligne_non_renseignee.
            non_renseigne = identical(s$evenements_non_renseigne, integer(length(AGES))) &&
              identical(s$exposition_centrale_non_renseigne, numeric(length(AGES))) &&
              identical(r$informativite_sexe$etat, "aucune_ligne_non_renseignee"),
            ages = identical(s$age, AGES),
            hommes = identical(s$evenements_hommes, as.integer(jh$evenements)) &&
              identical(s$exposition_centrale_hommes, jh$exposition_centrale) &&
              identical(s$exposition_initiale_hommes, jh$exposition_initiale),
            femmes = identical(s$evenements_femmes, as.integer(jf$evenements)) &&
              identical(s$exposition_centrale_femmes, jf$exposition_centrale),
            totaux = identical(s$evenements, s$evenements_hommes + s$evenements_femmes) &&
              identical(s$exposition_centrale, s$exposition_centrale_hommes + s$exposition_centrale_femmes),
            plan = identical(s$evenements, as.integer(ex$evenements)) && rel(s$exposition_centrale, ex$exposition_centrale) <= 1e-15,
            parts = parts(s$part_hommes_evenements, s$etat_part_evenements) &&
              parts(s$part_hommes_exposition_centrale, s$etat_part_exposition_centrale) &&
              identical(s$part_hommes_evenements[s$evenements > 0L],
                        s$evenements_hommes[s$evenements > 0L] / s$evenements[s$evenements > 0L]),
            par_age = identical(r$structure_sexe_age, s),
            globale = identical(nrow(g), 1L) && identical(g$evenements_hommes, as.integer(sum(jh$evenements))) &&
              identical(g$evenements_femmes, as.integer(sum(jf$evenements))) &&
              rel(g$exposition_centrale_femmes, sum(jf$exposition_centrale)) <= 1e-15))
})
verifier("TU11 (P) test 7 de la spécification (§ 9) : sur chaque cellule, D / E^c regroupé (brut de Poisson de la voie B) = s_x m^H_x + (1 - s_x) m^F_x, s_x part des hommes dans l'exposition centrale restituée et m^s le brut de Poisson d'une construction segmentée par sexe sur les mêmes données ; écart relatif au plus 4e-16 (approximation numérique ; écart mesuré 2,05e-16 sur 56 cellules)", {
  b <- XB$etapes$brut$resultat$poisson
  ps <- plan_b(segmentation = "sexe", table_unique = NULL)
  bs <- construire_b(ps, tables = list(tv = T_HF))$etapes$brut$resultat$poisson
  s <- XB$etapes$table_unique$resultat$structure_sexe
  sx <- s$part_hommes_exposition_centrale
  mh <- bs$taux[bs$sexe == "H"][match(b$age, bs$age[bs$sexe == "H"])]
  mf <- bs$taux[bs$sexe == "F"][match(b$age, bs$age[bs$sexe == "F"])]
  k <- !is.na(sx) & b$taux > 0
  e <- max(abs(b$taux[k] - (sx[k] * mh[k] + (1 - sx[k]) * mf[k])) / b$taux[k])
  if (identical(b$age, s$age) && sum(k) > 40L && e <= 4e-16) TRUE else sprintf("écart relatif %.3g sur %d cellules", e, sum(k))
})
verifier("TU11 (P) structure par sexe sous par_annee (réponse (g)) : agrégats répartis sur deux années (exposition par moitiés, événements floor(D / 2) et le reste) ; structure_sexe au grain (annee, age) ; structure_sexe_age : événements identical() au plan sans par_annee, exposition à 1e-15 près en relatif ; globale identique en événements", {
  j <- rbind(transform(JEU, annee = 2016, exposition_centrale = exposition_centrale / 2, evenements = floor(evenements / 2)),
             transform(JEU, annee = 2017, exposition_centrale = exposition_centrale / 2,
                       evenements = evenements - floor(evenements / 2)))
  j$exposition_initiale <- j$exposition_centrale + j$evenements / 2
  jt <- JEU; jt$exposition_initiale <- jt$exposition_centrale + jt$evenements / 2
  xa <- construire_b(plan_b(par_annee = TRUE, brut = FALSE), j, c(ROLES, annee = "annee"))
  xt <- construire_b(plan_b(brut = FALSE), jt)
  ra <- xa$etapes$table_unique$resultat; rt <- xt$etapes$table_unique$resultat
  ev <- c("age", "evenements_hommes", "evenements_femmes", "evenements", "part_hommes_evenements", "etat_part_evenements")
  rel <- function(a, b) max(abs(a - b) / pmax(abs(b), .Machine$double.xmin))
  tous(list(grain = identical(names(ra$structure_sexe)[1:2], c("annee", "age")) &&
              identical(nrow(ra$structure_sexe), nrow(xa$etapes$exposition$resultat$exposition)) &&
              identical(ra$structure_sexe$evenements, as.integer(xa$etapes$exposition$resultat$exposition$evenements)),
            age = identical(ra$structure_sexe_age[ev], rt$structure_sexe_age[ev]) &&
              rel(ra$structure_sexe_age$exposition_centrale_femmes, rt$structure_sexe_age$exposition_centrale_femmes) <= 1e-15,
            globale = identical(ra$structure_sexe_globale[ev[-1L]], rt$structure_sexe_globale[ev[-1L]])))
})
verifier("TU11 (P) structure par sexe, lignes à dates complètes (portefeuille simulé, 3 000 têtes, graine 20260491) et segments (agrégats, segment a et b) : structure_sexe identical() à la table d'exposition d'une construction segmentée par sexe (événements et exposition centrale par sexe, mêmes cellules) ; segment : clés par segment, globale à deux lignes a puis b, événements identical() aux sommes du jeu écrit à la main", {
  pl <- function(seg, tu) {
    p <- list(transition = list(depart = "vivant", arrivee = "deces"),
              periode = list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), delai_declaration = 0,
              segmentation = seg,
              validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
              etapes = list(donnees = list(exclusions = character(0)),
                            exposition = list(convention = "dernier_anniversaire", par_annee = FALSE),
                            positionnement = list(methode = "smr", table_reference = "tv", plage_ages = c(20, 90),
                                                  niveau = 0.95)))
    if (!is.null(tu)) p$etapes$table_unique <- tu
    p
  }
  xl <- construire_table(JEU_L, ROLES_L, pl(character(0), TUB), tables_reference = list(tv = T_E))
  es <- construire_table(JEU_L, ROLES_L, pl("sexe", NULL), tables_reference = list(tv = T_HF))$etapes$exposition$resultat$exposition
  s <- xl$etapes$table_unique$resultat$structure_sexe
  de <- function(sx, col) { l <- es$sexe == sx; v <- es[[col]][l][match(s$age, es$age[l])]; v[is.na(v)] <- 0; v }
  xs <- construire_b(plan_b(segmentation = "segment", brut = FALSE), JEU_S, ROLES_S)
  g <- xs$etapes$table_unique$resultat$structure_sexe_globale
  sh <- function(seg, sx) as.integer(sum(JEU_S$evenements[JEU_S$segment == seg & JEU_S$sexe == sx]))
  tous(list(lignes = identical(s$evenements_hommes, as.integer(de("H", "evenements"))) &&
              identical(s$evenements_femmes, as.integer(de("F", "evenements"))) &&
              identical(s$exposition_centrale_hommes, de("H", "exposition_centrale")) &&
              identical(s$exposition_centrale_femmes, de("F", "exposition_centrale")) && sum(s$evenements) > 0L,
            segment_cles = identical(names(g)[1L], "segment") && identical(g$segment, c("a", "b")) &&
              identical(names(xs$etapes$table_unique$resultat$structure_sexe)[1:2], c("segment", "age")),
            segment_somme = identical(g$evenements_hommes, c(sh("a", "H"), sh("b", "H"))) &&
              identical(g$evenements_femmes, c(sh("a", "F"), sh("b", "F")))))
})
verifier("TU11 (P) rôle sexe non déclaré (M782) : resultat réduit à etat_structure_sexe = structure_sexe_non_mesurable, aucun décompte ; diagnostics ; parametres (voie population_regroupee, effet_structure « aucune » (#485), statuts de la voie B, sans grandeur) ; aucun avertissement role_non_employe (valeurs calculées à la main)", {
  r <- XBU$etapes$table_unique
  tous(list(resultat = identical(r$resultat, list(etat_structure_sexe = "structure_sexe_non_mesurable")),
            diagnostics = identical(r$diagnostics, list(structure_sexe = "structure_sexe_non_mesurable", cellules = 0L)) &&
              identical(XB$etapes$table_unique$diagnostics, list(structure_sexe = "mesuree", cellules = length(AGES))),
            parametres = identical(names(r$parametres), c("voie", "niveau", "effet_structure", "statuts")) &&
              identical(r$parametres$effet_structure, "aucune") &&
              identical(r$parametres$voie, "population_regroupee") && identical(r$parametres$niveau, 0.95) &&
              identical(r$parametres$statuts, tablexp:::texte_moteur(tablexp:::STATUTS_TABLE_UNIQUE_REGROUPEE)) &&
              identical(XB$etapes$table_unique$parametres, r$parametres),
            avertissement = !("role_non_employe" %in% XBU$avertissements$code)))
})
verifier("TU11 (P) (E-3) variante de l'avertissement role_non_employe sous la voie B seulement (ADR 0022, point 6.4 ; texte à viser par actuary) : agrégats, « … à l'étape exposition ; employé par l'étape table_unique (structure par sexe). » ; lignes, « … : contrôlé, et employé par l'étape table_unique (structure par sexe). » ; sans l'étape, textes d'avant inchangés ; rôle segment non concerné (mutation : variante sous tout plan)", {
  msg <- function(x, role = "sexe") x$avertissements$message[x$avertissements$code == "role_non_employe" &
                                                                 grepl(sprintf("« %s »", role), x$avertissements$message, fixed = TRUE)]
  pl <- function(tu) {
    p <- list(transition = list(depart = "vivant", arrivee = "deces"),
              periode = list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), delai_declaration = 0,
              segmentation = character(0),
              validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
              etapes = list(donnees = list(exclusions = character(0)),
                            exposition = list(convention = "dernier_anniversaire", par_annee = FALSE),
                            positionnement = list(methode = "smr", table_reference = "tv", plage_ages = c(20, 90),
                                                  niveau = 0.95)))
    if (!is.null(tu)) p$etapes$table_unique <- tu
    p
  }
  xl <- construire_table(JEU_L, ROLES_L, pl(TUB), tables_reference = list(tv = T_E))
  xl0 <- construire_table(JEU_L, ROLES_L, pl(NULL), tables_reference = list(tv = T_E))
  xs <- construire_b(plan_b(brut = FALSE), JEU_S, ROLES_S)
  agr <- paste("Rôle « sexe » déclaré, non employé par la segmentation du plan : contrôlé (motifs, clé des cellules),",
               "puis cellules de même clé sommées sur ses modalités à l'étape exposition")
  seg <- paste("Rôle « segment » déclaré, non employé par la segmentation du plan : contrôlé (motifs, clé des cellules),",
               "puis cellules de même clé sommées sur ses modalités à l'étape exposition.")
  tous(list(agregats = identical(msg(XB), paste0(agr, " ; employé par l'étape table_unique (structure par sexe)."))
                       && identical(msg(XB0), paste0(agr, ".")),
            lignes = identical(msg(xl), paste("Rôle « sexe » déclaré, non employé par la segmentation du plan : contrôlé,",
                                              "et employé par l'étape table_unique (structure par sexe).")) &&
              identical(msg(xl0), "Rôle « sexe » déclaré, non employé par la segmentation du plan (contrôlé seulement)."),
            segment = identical(msg(xs, "segment"), seg),
            emis = identical(sum(XB$avertissements$code == "role_non_employe"), 1L)))
})
verifier("TU11 (P) rapport, voie B (ADR 0022, points 8.1 et 8.2) : titre commun aux deux voies ; variante de la voie B mot pour mot (visée par regulatory-approfondi, M808, point 15.2), rappel fixe de la voie B ; mention « structure par sexe non mesurable » sans rôle sexe seulement ; ni (M-a) ni (h4) sous la voie B ; octets identiques sur deux constructions identiques (mutation : mention non mesurable sous tout plan)", {
  m <- tablexp:::MENTIONS_RAPPORT
  s <- tablexp:::SECTIONS_RAPPORT
  h <- html(XB); hu <- html(XBU)
  mb <- paste("Table unique estimée par l'outil sur la population regroupée de cette construction, sans pondération",
              "déclarée : elle reflète la structure par sexe du portefeuille observé. Elle n'est pas la table unique pour",
              "tous les assurés annexée à l'article A132-18-1 du Code des assurances (arrêté du 18 novembre 2024).")
  titre <- paste("Étape table_unique : table unique construite par l'outil (combinaison des tables finales par sexe ou",
                 "estimation sur la population regroupée), part implicite des hommes, part observée et structure par sexe")
  tous(list(titre = identical(s$titre[s$section == "etape_table_unique"], titre) && grepl(esc(titre), h, fixed = TRUE),
            mb = identical(unname(m[["table_unique_mention_b"]]), mb) && grepl(esc(mb), h, fixed = TRUE) &&
              grepl(esc(mb), hu, fixed = TRUE),
            rappel = grepl(esc(m[["table_unique_rappel_b"]]), h, fixed = TRUE) && grepl(esc(m[["table_unique_rappel_b"]]), hu, fixed = TRUE),
            non_mesurable = grepl(esc(m[["table_unique_non_mesurable"]]), hu, fixed = TRUE) &&
              !grepl(esc(m[["table_unique_non_mesurable"]]), h, fixed = TRUE),
            voie_a = !grepl(esc(m[["table_unique_mention_a"]]), h, fixed = TRUE) && !grepl(esc(m[["table_unique_par_sexe"]]), h, fixed = TRUE) &&
              !grepl(esc(mb), html(X), fixed = TRUE),
            octets = identical(ecrire_rapport(XB), ecrire_rapport(construire_b(plan_b())))))
})
verifier("TU11 fiche sous la voie B (ADR 0022, point 9.1) : mêmes champs avec et sans l'étape, VERSION_FICHE = 8 (#541) ; rejouer_fiche() identical() hors execution", {
  r <- rejouer_fiche(JEU, lire_fiche(ecrire_fiche(XB$fiche)), tables_reference = list(tv = T_E))
  tous(list(champs = identical(names(XB$fiche), names(XB0$fiche)) && identical(XB$fiche$version_fiche, 8L),
            rejeu = identical(sans_execution(r$construction), sans_execution(XB))))
})

# --- I. Voie B : lignes sans sexe (#484 ; ADR 0022, points 2.2, 3.7, 6.2 à 6.4, 10.3 et 15.4 ; E2.7, E2.10 ;
#        (E-1) et (E-2) d'actuary, M804, M806 ; N1 (a), M810) ----------------------------------------------------

# Agrégats du jeu écrit à la main, plus des cellules sans sexe (NA) à chaque
# âge : exposition 5 % de celle des hommes, décès sous un facteur 0,8.
JEU_NA <- rbind(JEU, local({
  k <- JEU[JEU$sexe == "H", ]
  k$sexe <- NA_character_
  k$exposition_centrale <- round(k$exposition_centrale * 0.05, 3)
  k$evenements <- round(k$exposition_centrale * mu_vrai(k$age, 0.8))
  k$exposition_initiale <- k$exposition_centrale + k$evenements / 2
  k
}))
XN <- construire_b(plan_b(), JEU_NA)
# Têtes de plusieurs contrats (portefeuille simulé, mode uniforme_multi, graine
# du fichier 20260491) : sexe retiré de toutes les lignes d'une tête sur dix
# (rang de la tête congru à 0 modulo 10) et de la première ligne seule d'une
# tête de plusieurs contrats sur dix (rang congru à 5) : têtes mi-renseignées,
# chaque sexe présent cohérent au sein de sa tête.
JEU_M <- local({
  gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
  ra <- tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %")
  loi <- list(deces = list(table = gm, facteurs = c(H = 1, F = 0.6)), rachat = list(table = ra, facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme_multi", n = 3000, proportion_hommes = 0.5, age_min = 20, age_max = 75,
             origine = D_("2005-01-01"), loi_contrats = c(0.6, 0.3, 0.1))
  simuler_portefeuille(loi, pf, list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), 20260491L)
})
RANG_M <- match(JEU_M$id_tete, unique(JEU_M$id_tete))
MULTI_M <- JEU_M$id_tete %in% JEU_M$id_tete[duplicated(JEU_M$id_tete)]
VIDES_M <- RANG_M %% 10L == 0L
MI_M <- RANG_M %% 10L == 5L & MULTI_M & !duplicated(JEU_M$id_tete)
JEU_MN <- JEU_M; JEU_MN$sexe[VIDES_M | MI_M] <- NA
plan_l <- function(tu = TUB, seg = character(0), pos = TRUE) {
  p <- list(transition = list(depart = "vivant", arrivee = "deces"),
            periode = list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), delai_declaration = 0,
            segmentation = seg,
            validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
            etapes = list(donnees = list(exclusions = character(0)),
                          exposition = list(convention = "dernier_anniversaire", par_annee = FALSE)))
  if (pos) p$etapes$positionnement <- list(methode = "smr", table_reference = "tv", plage_ages = c(20, 90), niveau = 0.95)
  if (!is.null(tu)) p$etapes$table_unique <- tu
  p
}
construire_l <- function(p, d = JEU_MN, roles = ROLES_L)
  construire_table(d, roles, p, tables_reference = if (!is.null(p$etapes$positionnement))
    list(tv = if ("sexe" %in% p$segmentation) T_HF else T_E))
XM <- construire_l(plan_l())

verifier("TU12 (P) critère d'acceptation de #484 (ADR 0022, point 6.4) : sous la voie B, x$table identical() avec et sans le rôle sexe, sur des données dont chaque sexe présent vaut H, F ou manque, cohérent au sein de chaque tête (lignes à dates complètes, têtes vides et mi-renseignées ; sous les agrégats, retirer le rôle sexe rend les cellules H, F et NA d'un même âge dupliquées : critère sans objet) ; étapes communes identical() ; une règle d'exclusion sexe_manquant déclarée est sans objet (avertissement exclusion_motif_non_evalue, cause (4)) et ne change pas la table (mutation : sexe_manquant évalué sous la voie B)", {
  ro <- ROLES_L[names(ROLES_L) != "sexe"]
  xu <- construire_l(plan_l(), roles = ro)
  pe <- plan_l(); pe$etapes$donnees$exclusions <- "sexe_manquant"
  xe <- construire_l(pe)
  a <- xe$avertissements$message[xe$avertissements$code == "exclusion_motif_non_evalue"]
  tous(list(lignes = identical(XM$table, xu$table) && sum(is.na(JEU_MN$sexe)) > 300L && sum(MI_M) > 30L,
            etapes = identical(XM$etapes[c("exposition", "positionnement")], xu$etapes[c("exposition", "positionnement")]),
            exclusion = identical(xe$table, XM$table) &&
              identical(a, paste("Règle d'exclusion « sexe_manquant » sans objet dans cette configuration, la règle",
                                 "n'écarte aucune ligne : motif non évalué, rôle « sexe » employé par l'étape table_unique",
                                 "sous la population regroupée : les lignes sans sexe sont gardées ; celles d'une tête ou",
                                 "d'une unité sans modalité valide sont restituées à part dans la structure par sexe (sexe",
                                 "non renseigné), les autres prennent la seule modalité valide de leur tête ou unité.")) &&
              identical(xe$etapes$donnees$resultat$nombre_lignes_exclues, 0L)))
})
verifier("TU12 (P) (E-1) tête mi-renseignée (ADR 0022, point 6.4 ; tête construite comme la mesure M2 d'actuary : première ligne sans sexe, seconde « H ») : sous la voie B, sexe fusionné « H », non NA ; tête de deux composantes disjointes, la première sans sexe : « F » pour chacune (règle par tête) ; tête sans aucune modalité : NA ; unité contrat : sexe de chaque ligne ; stocks successifs, unité aux lignes NA puis « H » : « H » (valeurs calculées à la main ; mutation : sexe de la première ligne)", {
  b <- data.frame(contrat = c("C1", "C2", "C3", "C4", "C5", "C6", "C7"), tete = c("T1", "T1", "T2", "T3", "T3", "T4", "T4"),
                  sexe = c(NA, "H", "F", NA, NA, NA, "F"),
                  naissance = D_(c("1945-06-06", "1945-06-06", "1960-07-01", "1950-03-15", "1950-03-15", "1955-01-01",
                                   "1955-01-01")),
                  entree = D_(c("2016-01-01", "2019-01-01", "2020-03-01", "2016-01-01", "2018-01-01", "2016-01-01",
                                "2019-01-01")),
                  sortie = D_(c("2022-03-01", "2022-03-01", NA, "2019-12-31", "2019-12-31", "2016-12-31", "2020-12-31")),
                  cause = c("deces", "deces", "en_cours", "rachat", "rachat", "rachat", "rachat"), stringsAsFactors = FALSE)
  ro <- c(id_contrat = "contrat", id_tete = "tete", sexe = "sexe", date_naissance = "naissance",
          date_entree = "entree", date_sortie = "sortie", cause_sortie = "cause")
  pv <- tablexp:::valeurs_parametres_donnees(list(depart = "vivant", arrivee = "deces"),
                                             list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), 0)
  pr <- function(d, r, b_ = TRUE) tablexp:::preparer_donnees(d, r, pv, character(0), character(0),
                                                             tablexp:::deduire_recette(r), sexe_table_unique = b_)$resultat
  o <- pr(b, ro)$observations
  oc <- pr(b, ro[names(ro) != "id_tete"])$observations
  # Stocks : unité A présente aux trois inventaires, sexe NA, « H », « H » ;
  # unité B aux trois inventaires, sexe « F ».
  g3 <- D_(c("2014-12-31", "2015-12-31", "2016-12-31"))
  js <- data.frame(id = rep(c("A", "B"), each = 3L), t = "inventaire", di = g3[c(1, 2, 3, 1, 2, 3)],
                   sx = c(NA, "H", "H", "F", "F", "F"),
                   n = D_("1950-03-01"), s = D_(NA), c = NA_character_, stringsAsFactors = FALSE)
  rs <- c(id_tete = "id", type_ligne = "t", date_inventaire = "di", sexe = "sx", date_naissance = "n", date_sortie = "s",
          cause_sortie = "c")
  ps <- tablexp:::valeurs_parametres_donnees(list(depart = "vivant", arrivee = "deces"),
                                             list(debut = D_("2015-01-01"), fin = D_("2016-12-31")), 0, g3)
  os <- tablexp:::preparer_donnees(js, rs, ps, character(0), character(0), tablexp:::deduire_recette(rs),
                                   sexe_table_unique = TRUE)$resultat$observations
  tous(list(tete = identical(o$unite, c("T1", "T2", "T3", "T4", "T4")) && identical(o$sexe, c("H", "F", NA, "F", "F")),
            contrat = identical(oc$sexe, b$sexe),
            stocks = identical(os$unite, c("A", "B")) && identical(os$sexe, c("H", "F")),
            hors_voie_b = controle(refus_de(pr(b, ro, FALSE)), "ligne_invalide", module = "donnees",
                                   fragment = "« sexe_manquant » : 4 ligne(s)")))
})
verifier("TU12 (P) (E-1) sur un portefeuille simulé (têtes vides et mi-renseignées, JEU_M) : par âge, événements des hommes + femmes + non renseignés identical() aux hommes + femmes du jeu complet ; non renseignés identical() aux événements des seules têtes vides du jeu complet ; hommes identical() aux hommes du jeu complet moins ceux des têtes vides (les têtes mi-renseignées gardent leur sexe) (identité exacte ; mutation : sexe de la première ligne)", {
  sm <- XM$etapes$table_unique$resultat$structure_sexe_age
  sc <- construire_l(plan_l(), JEU_M)$etapes$table_unique$resultat$structure_sexe_age
  ev <- construire_l(plan_l(tu = NULL, seg = "sexe", pos = FALSE), JEU_M[VIDES_M, ])$etapes$exposition$resultat$exposition
  par_age <- function(v, a) { r <- integer(nrow(sm)); k <- match(a, sm$age); r[k] <- as.integer(v); r }
  vh <- par_age(ev$evenements[ev$sexe == "H"], ev$age[ev$sexe == "H"])
  vf <- par_age(ev$evenements[ev$sexe == "F"], ev$age[ev$sexe == "F"])
  tous(list(ages = identical(sm$age, sc$age),
            total = identical(sm$evenements, sc$evenements) && sum(sm$evenements_non_renseigne) > 0L,
            non_renseigne = identical(sm$evenements_non_renseigne, vh + vf),
            hommes = identical(sm$evenements_hommes, sc$evenements_hommes - vh) &&
              identical(sm$evenements_femmes, sc$evenements_femmes - vf)))
})
verifier("TU12 (P) groupe « sexe non renseigné », agrégats (ADR 0022, point 6.4 ; demande d'actuary : calculé directement, jamais par différence) : événements et expositions des cellules NA identical() au jeu écrit à la main ; total = hommes + femmes + non renseignés (identical()) ; part_non_renseigne_* = non renseignés / total ; événements totaux identical() à la table d'exposition du plan (valeur calculée à la main ; mutation : cellules sans sexe omises du groupe non renseigné)", {
  s <- XN$etapes$table_unique$resultat$structure_sexe
  jn <- JEU_NA[is.na(JEU_NA$sexe), ]
  ex <- XN$etapes$exposition$resultat$exposition
  tous(list(nr = identical(s$evenements_non_renseigne, as.integer(jn$evenements)) &&
              identical(s$exposition_centrale_non_renseigne, jn$exposition_centrale) &&
              identical(s$exposition_initiale_non_renseigne, jn$exposition_initiale),
            total = identical(s$evenements, s$evenements_hommes + s$evenements_femmes + s$evenements_non_renseigne) &&
              identical(s$exposition_centrale, s$exposition_centrale_hommes + s$exposition_centrale_femmes +
                          s$exposition_centrale_non_renseigne),
            part = identical(s$part_non_renseigne_exposition_centrale, s$exposition_centrale_non_renseigne / s$exposition_centrale),
            plan = identical(s$evenements, as.integer(ex$evenements))))
})
# Diagnostic de l'informativité recalculé dans le test (structure_sexe_age).
oa_main <- function(r, niveau) {
  s <- r$structure_sexe_age
  er <- s$exposition_centrale_hommes + s$exposition_centrale_femmes
  dr <- as.numeric(s$evenements_hommes + s$evenements_femmes)
  k <- er > 0
  o <- sum(s$evenements_non_renseigne[k]); a <- sum(s$exposition_centrale_non_renseigne[k] * dr[k] / er[k])
  list(o = o, a = a, ic = as.numeric(stats::poisson.test(o, a, conf.level = niveau)$conf.int))
}
verifier("TU12 (P) (E-2) O/A des lignes sans sexe, agrégats (ADR 0022, point 6.4) : O identical() à la somme des événements non renseignés ; A = somme E^c_NR,x m^_x recalculée dans le test à 1e-14 près en relatif (ordre des sommes) ; bornes = stats::poisson.test(O, A, conf.level = niveau)$conf.int à 1e-14 près, au niveau 0,95 et 0,9 (mutation : niveau ignoré) ; état produite ; niveau restitué ; diagnostics (approximation numérique)", {
  i <- XN$etapes$table_unique$resultat$informativite_sexe
  m <- oa_main(XN$etapes$table_unique$resultat, 0.95)
  x9 <- construire_b(plan_b(modifier(TUB, niveau = 0.9)), JEU_NA)
  i9 <- x9$etapes$table_unique$resultat$informativite_sexe
  m9 <- oa_main(x9$etapes$table_unique$resultat, 0.9)
  tous(list(colonnes = identical(names(i), c("evenements_non_renseigne", "exposition_centrale_non_renseigne", "attendus",
                                             "rapport_oa", "borne_inf", "borne_sup", "evenements_hors_comparateur",
                                             "exposition_centrale_hors_comparateur", "etat")) && identical(nrow(i), 1L),
            o = identical(i$evenements_non_renseigne, as.integer(m$o)),
            a = proche(i$attendus, m$a, 1e-14, 0),
            rapport = proche(i$rapport_oa, m$o / m$a, 1e-14, 0),
            bornes = proche(c(i$borne_inf, i$borne_sup), m$ic, 1e-14, 0),
            bornes_09 = proche(c(i9$borne_inf, i9$borne_sup), m9$ic, 1e-14, 0) && i9$borne_sup < i$borne_sup,
            etat = identical(i$etat, "produite") && identical(i$evenements_hors_comparateur, 0L),
            niveau = identical(x9$etapes$table_unique$parametres$niveau, 0.9) &&
              identical(x9$table, XN$table)))
})
# Scénario informatif de (E-2) (jeu à exclusion informative, graine des
# défauts 20261025) : tests/unitaires/test_importance_exclusions.R, T3, où le
# jeu est déjà construit (graines 20261016 et 20261025 tenues dans leurs
# fichiers d'héritage, tests/controles/graines.R).
verifier("TU12 (P) (E-2) états (ADR 0022, points 6.4 et 15.4 ; reprise : comparateur_absent) : segment dont toutes les cellules sont sans sexe -> comparateur_absent, O = A = 0, tout hors_comparateur ; aucune ligne sans sexe -> aucune_ligne_non_renseignee ; lignes sans sexe à un âge sans exposition des lignes renseignées -> événements et exposition hors_comparateur, hors de O et de A ; attendus nuls (aucun événement renseigné à l'âge des lignes sans sexe) -> attendus_nuls, rapport et bornes NA ; sans exposition centrale -> exposition_centrale_absente, O compté, A NA (aucun attendu binomial substitué) (valeurs calculées à la main)", {
  # Âge 96 : une cellule sans sexe seule (E^c 5, 1 décès).
  jh <- rbind(JEU_NA, data.frame(sexe = NA_character_, age = 96, exposition_centrale = 5, evenements = 1, exposition_initiale = 5.5))
  ih <- construire_b(plan_b(), jh)$etapes$table_unique$resultat$informativite_sexe
  # Lignes sans sexe à l'âge 95 seul, où hommes et femmes n'ont aucun décès.
  j0 <- JEU; j0$evenements[j0$age == 95] <- 0; j0$exposition_initiale <- j0$exposition_centrale + j0$evenements / 2
  j0 <- rbind(j0, data.frame(sexe = NA_character_, age = 95, exposition_centrale = 10, evenements = 2, exposition_initiale = 11))
  i0 <- construire_b(plan_b(), j0)$etapes$table_unique$resultat$informativite_sexe
  # Sans exposition centrale : appel direct de structure_par_sexe() sur les
  # observations et la table d'exposition du plan sans étape productrice.
  ro <- ROLES[names(ROLES) != "exposition_centrale"]
  pb <- plan_b(table_unique = NULL, brut = FALSE); pb$etapes$positionnement <- NULL
  e <- tablexp:::controler_plan_roles(JEU_NA, ro, pb, NULL)
  ob <- tablexp:::preparer_donnees(JEU_NA, ro, e$p, character(0), character(0), e$recette,
                                   sexe_table_unique = TRUE)$resultat$observations
  ex <- tablexp:::calculer_exposition(ob, e$p, character(0), e$recette, e$conv, FALSE, NULL)$resultat$exposition
  ia <- tablexp:::structure_par_sexe(ob, ex, character(0), e$p, e$recette, e$conv, FALSE, NULL, 0.95)$informativite_sexe
  # Segment b dont toutes les cellules sont sans sexe (reprise : comparateur_absent).
  jc <- rbind(transform(JEU_NA, segment = "a"),
              transform(JEU_NA[is.na(JEU_NA$sexe), ], segment = "b"))
  ic <- construire_b(plan_b(segmentation = "segment", brut = FALSE), jc, ROLES_S)$etapes$table_unique$resultat$informativite_sexe
  nb <- JEU_NA[is.na(JEU_NA$sexe), ]
  tous(list(comparateur = identical(ic$segment, c("a", "b")) && identical(ic$etat, c("produite", "comparateur_absent")) &&
              identical(ic$evenements_non_renseigne[2L], 0L) && identical(ic$attendus[2L], 0) &&
              identical(ic$evenements_hors_comparateur[2L], as.integer(sum(nb$evenements))) &&
              proche(ic$exposition_centrale_hors_comparateur[2L], sum(nb$exposition_centrale), 1e-14, 0) &&
              all(is.na(c(ic$rapport_oa[2L], ic$borne_inf[2L], ic$borne_sup[2L]))),
            aucune = identical(XB$etapes$table_unique$resultat$informativite_sexe$etat, "aucune_ligne_non_renseignee") &&
              identical(XB$etapes$table_unique$resultat$informativite_sexe$evenements_non_renseigne, 0L),
            hors = identical(ih$evenements_hors_comparateur, 1L) && identical(ih$exposition_centrale_hors_comparateur, 5) &&
              identical(ih$evenements_non_renseigne,
                        XN$etapes$table_unique$resultat$informativite_sexe$evenements_non_renseigne) &&
              identical(ih$attendus, XN$etapes$table_unique$resultat$informativite_sexe$attendus),
            nuls = identical(i0$etat, "attendus_nuls") && identical(i0$evenements_non_renseigne, 2L) &&
              identical(i0$attendus, 0) && all(is.na(c(i0$rapport_oa, i0$borne_inf, i0$borne_sup))),
            absente = identical(ia$etat, "exposition_centrale_absente") &&
              identical(ia$evenements_non_renseigne, as.integer(sum(JEU_NA$evenements[is.na(JEU_NA$sexe)]))) &&
              all(is.na(c(ia$attendus, ia$rapport_oa, ia$borne_inf, ia$exposition_centrale_non_renseigne))),
            etats = identical(tablexp:::ETATS_INFORMATIVITE_SEXE,
                              c("produite", "aucune_ligne_non_renseignee", "comparateur_absent", "attendus_nuls",
                                "exposition_centrale_absente"))))
})
# Textes de statut du diagnostic sous exposition_centrale_absente (avis
# d'actuary du 08/12/2026, C2 ; #484), mot pour mot.
INF_ABSENTE <- paste("diagnostic de l'informativité de l'absence du sexe, par segment, standardisé au grain de la table",
                     "d'exposition du plan (âge et, sous une table par année, année) : O = événements des lignes sans sexe",
                     "aux cellules où E^c_R > 0 (décompte exact) ; A = somme sur ces cellules de E^c_NR m^, m^ = D_R /",
                     "E^c_R taux de Poisson des lignes renseignées (hommes et femmes) de la cellule, comparateur estimé,",
                     "calcul en flottant ; une cellule où D_R = 0 contribue 0 à A ; cellules où E^c_R = 0 : événements",
                     "et exposition centrale des lignes sans sexe restitués à part (hors_comparateur), hors de O et de A ;",
                     "rapport O/A ; sous l'état exposition_centrale_absente, aucune cellule n'est classée faute",
                     "d'exposition centrale : O = événements des lignes sans sexe sommés sur toutes les cellules",
                     "(décompte exact), exposition centrale des lignes sans sexe, A, rapport, bornes et colonnes",
                     "hors_comparateur à NA ; aucun verdict")
ETAT_ABSENTE <- paste("exposition_centrale_absente (table d'exposition sans exposition centrale : O restitué, sommé sur",
                      "toutes les cellules ; attendus, rapport, bornes et colonnes hors_comparateur à NA, aucun attendu",
                      "binomial substitué)")
verifier("TU12 (N) (E-2) agrégats sans exposition centrale sous la voie B, par construire_table() (brut binomial, lissage wh_quadratique sur E^i ; avis d'actuary, C2) : état exposition_centrale_absente, O = somme exacte des décès des lignes sans sexe sur toutes les cellules (48), exposition centrale, attendus, rapport, bornes et colonnes hors_comparateur NA ; textes de statut informativite_sexe (entier) et etat_informativite (parenthèse de exposition_centrale_absente) mot pour mot (valeurs calculées à la main ; mutation : O restreint aux cellules où E^c_R > 0, soit 0)", {
  j <- JEU_NA[c("sexe", "age", "evenements", "exposition_initiale")]
  ro <- ROLES[c("sexe", "age", "evenements", "exposition_initiale")]
  p <- plan_b()
  p$etapes$brut$estimateurs <- "binomial"
  p$etapes$positionnement <- NULL
  p$etapes$lissage <- list(methode = "wh_quadratique", plage_ages = c(40, 90), ordre_difference = 2,
                           critere_lissage = "declare", ponderation = "exposition", parametre_lissage = 100)
  p$etapes <- p$etapes[c("donnees", "exposition", "brut", "lissage", "table_unique")]
  x <- construire_table(j, ro, p)
  ia <- x$etapes$table_unique$resultat$informativite_sexe
  st <- x$etapes$table_unique$parametres$statuts
  na <- c("exposition_centrale_non_renseigne", "attendus", "rapport_oa", "borne_inf", "borne_sup",
          "evenements_hors_comparateur", "exposition_centrale_hors_comparateur")
  tous(list(etat = identical(ia$etat, "exposition_centrale_absente"),
            o = identical(ia$evenements_non_renseigne, 48L) &&
              identical(ia$evenements_non_renseigne, as.integer(sum(JEU_NA$evenements[is.na(JEU_NA$sexe)]))),
            na = all(vapply(na, function(k) length(ia[[k]]) == 1L && is.na(ia[[k]]), NA)),
            statut = identical(st$statut[st$grandeur == "informativite_sexe"], INF_ABSENTE),
            etat_statut = endsWith(st$statut[st$grandeur == "etat_informativite"], ETAT_ABSENTE) &&
              !grepl("attendus non calcul", st$statut[st$grandeur == "etat_informativite"], fixed = TRUE)))
})
verifier("TU12 (N) motifs du sexe sous la voie B (réponse (f) d'actuary ; E2.4, E2.7) : sexe_hors_modalites (« X ») et tete_sexe_incoherent (H puis F dans une tête) refusés (ligne_invalide) ; unite_sexe_incoherent (stocks, H puis F) refusé ; hors de la voie B, sexe_manquant inchangé : refus sous la voie A (segmentation sexe), sous un plan sans l'étape (rôle sexe hors de la segmentation) et sous un plan segmenté par sexe (mutation : condition étendue aux autres motifs du sexe, ou portée à tout plan)", {
  jx <- JEU_M; jx$sexe[1L] <- "X"
  t2 <- JEU_M$id_tete[MULTI_M][1L]; jt <- JEU_M; l <- which(jt$id_tete == t2); jt$sexe[l] <- c("H", rep("F", length(l) - 1L))
  g3 <- D_(c("2014-12-31", "2015-12-31", "2016-12-31"))
  js <- data.frame(id = c("A", "A", "A"), t = "inventaire", di = g3, sx = c("H", "F", "F"),
                   n = D_("1950-03-01"), s = D_(NA), c = NA_character_, stringsAsFactors = FALSE)
  rs <- c(id_tete = "id", type_ligne = "t", date_inventaire = "di", sexe = "sx", date_naissance = "n", date_sortie = "s",
          cause_sortie = "c")
  ps <- tablexp:::valeurs_parametres_donnees(list(depart = "vivant", arrivee = "deces"),
                                             list(debut = D_("2015-01-01"), fin = D_("2016-12-31")), 0, g3)
  rs_ <- refus_de(tablexp:::preparer_donnees(js, rs, ps, character(0), character(0), tablexp:::deduire_recette(rs),
                                             sexe_table_unique = TRUE))
  tous(list(hors_modalites = controle(refus_de(construire_l(plan_l(), jx)), "ligne_invalide", module = "donnees",
                                      fragment = "« sexe_hors_modalites » : 1 ligne(s)"),
            tete = controle(refus_de(construire_l(plan_l(), jt)), "ligne_invalide", module = "donnees",
                            fragment = "« tete_sexe_incoherent »"),
            unite = controle(rs_, "ligne_invalide", module = "donnees", fragment = "« unite_sexe_incoherent »"),
            voie_a = controle(refus_de(construire(plan_u(), JEU_NA)), "ligne_invalide", module = "donnees",
                              fragment = "« sexe_manquant » : 56 ligne(s)"),
            sans_etape = controle(refus_de(construire_l(plan_l(tu = NULL))), "ligne_invalide", module = "donnees",
                                  fragment = "« sexe_manquant »"),
            segmente = controle(refus_de(construire_l(plan_l(tu = NULL, seg = "sexe"))), "ligne_invalide", module = "donnees",
                                fragment = "« sexe_manquant »")))
})
verifier("TU12 (N) niveau (N1 (a), M810 ; ADR 0022, points 2.2 et 6.4) : absent sous population_regroupee -> parametre_manquant ; présent sous combinaison_lx -> parametre_inattendu (module construire_table) ; 1, 1 - 2^-53, 1L, NA_real_, c(0,9, 0,95) -> niveau_table_unique_invalide (module fermeture, message citant 0,9999999999999998) ; 1 - 2^-52 admis (mutation : contrôle retiré, ou domaine autre que niveau_admis())", {
  rn <- function(v) refus_de(valider_plan(plan_b(modifier(TUB, niveau = v))))
  sans <- TUB; sans$niveau <- NULL
  tous(c(list(absent = controle(refus_de(valider_plan(plan_b(sans))), "parametre_manquant", module = "construire_table",
                                fragment = "« niveau »"),
              voie_a = controle(rv(table_unique = tu(niveau = 0.95)), "parametre_inattendu", module = "construire_table",
                                fragment = "« niveau »"),
              admis = is.null(rn(1 - 2^-52))),
         lapply(list(un = 1, presque = 1 - 2^-53, entier = 1L, na = NA_real_, deux = c(0.9, 0.95)), function(v)
           controle(rn(v), "niveau_table_unique_invalide", fragment = "0,9999999999999998"))))
})
verifier("TU12 (P) rapport, voie B (ADR 0022, point 8.2 ; N1 (a)) : mention « niveau sans effet » sans rôle sexe seulement ; mention « niveau sans intervalle » sous le rôle sexe quand aucun segment n'est produite (tous aucune_ligne_non_renseignee, ou tous comparateur_absent), absente dès qu'un segment est produite (reprise, Q2 de l'audit) ; table informativite_sexe restituée (chemin etapes/table_unique/resultat/informativite_sexe) sous le rôle sexe ; statuts de la voie B : lignes informativite_sexe, informativite_sexe_bornes, etat_informativite et niveau ; octets identiques sur deux constructions identiques (mutation : mention sous tout plan)", {
  m <- tablexp:::MENTIONS_RAPPORT[["table_unique_niveau_sans_effet"]]
  mi <- tablexp:::MENTIONS_RAPPORT[["table_unique_niveau_sans_intervalle"]]
  hn <- html(XN); hu <- html(XBU); hb <- html(XB)
  # Rôle sexe, tous les segments à comparateur_absent : cellules sans sexe
  # seules à des âges sans cellule renseignée.
  jca <- rbind(JEU, data.frame(sexe = NA_character_, age = 96:97, exposition_centrale = 5, evenements = 1,
                               exposition_initiale = 5.5))
  xca <- construire_b(plan_b(), jca)
  hca <- html(xca)
  st <- tablexp:::STATUTS_TABLE_UNIQUE_REGROUPEE$grandeur
  tous(list(sans_role = grepl(esc(m), hu, fixed = TRUE) && !grepl(esc(m), hn, fixed = TRUE),
            sans_intervalle = identical(XB$etapes$table_unique$resultat$informativite_sexe$etat, "aucune_ligne_non_renseignee") &&
              grepl(esc(mi), hb, fixed = TRUE) &&
              identical(xca$etapes$table_unique$resultat$informativite_sexe$etat, "comparateur_absent") &&
              grepl(esc(mi), hca, fixed = TRUE) && !grepl(esc(mi), hn, fixed = TRUE) && !grepl(esc(mi), hu, fixed = TRUE),
            table = grepl("etapes/table_unique/resultat/informativite_sexe", hn, fixed = TRUE),
            statuts = all(c("informativite_sexe", "informativite_sexe_bornes", "etat_informativite", "niveau") %in% st),
            octets = identical(ecrire_rapport(XN), ecrire_rapport(construire_b(plan_b(), JEU_NA)))))
})

# --- J. Reprise de #484 (audit M1, Q1, Q2 ; avis d'actuary du 08/12/2026 ; décision du mainteneur du 08/12/2026 :
#        grain du diagnostic) ------------------------------------------------------------------------------------

verifier("TU13 (N) cellule_dupliquee sous la voie B (constat M1 de l'audit, Q6 d'actuary) : deux cellules (NA, âge 50) -> refus ligne_invalide cellule_dupliquee (lignes citées), jamais sommées sans motif ; hors de la voie B (sexe_table_unique = FALSE, exclusion sexe_manquant déclarée) : les deux cellules portent sexe_manquant, aucune cellule_dupliquee ; une cellule NA par âge (JEU_NA) : aucun doublon (mutation : NA ignoré dans la clé sexe)", {
  jd <- rbind(JEU_NA, JEU_NA[is.na(JEU_NA$sexe) & JEU_NA$age == 50, ])
  r <- refus_de(construire_b(plan_b(), jd))
  pv <- tablexp:::valeurs_parametres_donnees(list(depart = "vivant", arrivee = "deces"),
                                             list(debut = D_("2015-01-01"), fin = D_("2024-12-31")), 0)
  rec <- tablexp:::deduire_recette(ROLES)
  hors <- tablexp:::preparer_donnees(jd, ROLES, pv, character(0), c("sexe_manquant", "cellule_dupliquee"), rec)$resultat$exclusions
  dans <- tablexp:::evaluer_motifs_agregats(JEU_NA, ROLES, pv, sexe_table_unique = TRUE)$motifs
  k <- which(is.na(jd$sexe) & jd$age == 50)
  tous(list(refus = controle(r, "ligne_invalide", module = "donnees",
                             fragment = sprintf("« cellule_dupliquee » : 2 ligne(s), premières lignes %d, %d", k[1L], k[2L])),
            hors_voie_b = identical(hors$nombre, c(sum(is.na(jd$sexe)), 0L)),
            sans_doublon = !length(dans$cellule_dupliquee)))
})
verifier("TU13 (P) grain du diagnostic (décision du mainteneur du 08/12/2026) : sous par_annee, A = somme sur les cellules (âge, année) de E^c_NR D_R / E^c_R, recalculée sur structure_sexe à 1e-14 près en relatif, différente de la standardisation sur l'âge seul (structure_sexe_age) ; structure_sexe_age reste sommée sur les années ; sans par_annee, la même règle sur les cellules (âge) (approximation numérique ; mutation : standardisation sur structure_sexe_age)", {
  # Deux années ; renseignés : taux doublé en 2017 ; lignes sans sexe surtout en 2017.
  a16 <- transform(JEU_NA, annee = 2016)
  a17 <- transform(JEU_NA, annee = 2017)
  a17$evenements[!is.na(a17$sexe)] <- 2 * a17$evenements[!is.na(a17$sexe)]
  a16$exposition_centrale[is.na(a16$sexe)] <- a16$exposition_centrale[is.na(a16$sexe)] / 10
  j <- rbind(a16, a17); j$exposition_initiale <- j$exposition_centrale + j$evenements / 2
  r <- construire_b(plan_b(par_annee = TRUE, brut = FALSE), j, c(ROLES, annee = "annee"))$etapes$table_unique$resultat
  a_main <- function(s) {
    er <- s$exposition_centrale_hommes + s$exposition_centrale_femmes
    dr <- as.numeric(s$evenements_hommes + s$evenements_femmes); k <- er > 0
    sum(s$exposition_centrale_non_renseigne[k] * dr[k] / er[k])
  }
  i <- r$informativite_sexe
  tous(list(grain = identical(names(r$structure_sexe)[1:2], c("annee", "age")) &&
              proche(i$attendus, a_main(r$structure_sexe), 1e-14, 0),
            age_seul = abs(i$attendus / a_main(r$structure_sexe_age) - 1) > 1e-3,
            sans_annee = proche(XN$etapes$table_unique$resultat$informativite_sexe$attendus,
                                a_main(XN$etapes$table_unique$resultat$structure_sexe), 1e-14, 0)))
})
verifier("TU13 (N) garde de ligne_sexe_unites() (reprise, mineur) : une tête à deux modalités valides distinctes (H puis F) est une erreur de programmation, pas un refus ; H, NA, H rend la première ligne valide (valeurs calculées à la main ; mutation : garde retirée)", {
  e <- erreur_de(tablexp:::ligne_sexe_unites(c(1L, 1L, 2L), c("H", "F", "F")))
  !is.null(e) && !inherits(e, "refus_tablexp") && grepl("erreur de programmation", conditionMessage(e), fixed = TRUE) &&
    identical(tablexp:::ligne_sexe_unites(c(1L, 1L, 1L, 2L), c(NA, "H", "H", NA)), c(2L, NA))
})
verifier("TU13 (P) critère d'acceptation sous agrégats (Q7, reformulé) : x$table sur les cellules (H, F, NA) avec le rôle sexe, contre x$table sur les cellules sommées sur le sexe par âge sans le rôle : événements de la table d'exposition identical(), exposition centrale et qx à 1e-12 près en relatif (ordre des sommes) (approximation numérique)", {
  ag <- function(col) vapply(AGES, function(x) sum(JEU_NA[[col]][JEU_NA$age == x]), 0)
  ju <- data.frame(age = as.double(AGES), exposition_centrale = ag("exposition_centrale"),
                   exposition_initiale = ag("exposition_initiale"), evenements = ag("evenements"))
  xu <- construire_b(plan_b(), ju, ROLES_U)
  e1 <- XN$etapes$exposition$resultat$exposition; e2 <- xu$etapes$exposition$resultat$exposition
  tous(list(evenements = identical(e1$evenements, e2$evenements),
            exposition = proche(e1$exposition_centrale, e2$exposition_centrale, 1e-12, 0),
            qx = identical(XN$table$cles, xu$table$cles) && proche(XN$table$valeurs$qx, xu$table$valeurs$qx, 1e-12, 0)))
})
verifier("TU13 (P) critère d'acceptation sous stocks_successifs (Q7) : portefeuille simulé en stocks (3 000 contrats, graine du fichier 20260491), sexe retiré de toutes les lignes d'une unité sur dix et de la première ligne seule d'une unité sur dix (unités mi-renseignées) : x$table identical() avec et sans le rôle sexe ; groupe non renseigné non vide", {
  g4 <- D_(c("2014-12-31", "2015-12-31", "2016-12-31", "2017-12-31"))
  per <- list(debut = D_("2015-01-01"), fin = D_("2017-12-31"))
  gm <- tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)
  loi <- list(deces = list(table = gm, facteurs = c(H = 1, F = 0.6)),
              rachat = list(table = tablexp:::table_constante(0.05, 0:120, "rachat constant 5 %"), facteurs = c(H = 1, F = 1)))
  pf <- list(mode = "uniforme", n = 3000, proportion_hommes = 0.5, age_min = 30, age_max = 80, origine = D_("2010-01-01"))
  js <- simuler_portefeuille(loi, pf, per, 20260491L, forme = list(nom = "stocks_successifs", inventaires = g4))
  rg <- match(js$id_contrat, unique(js$id_contrat))
  js$sexe[rg %% 10L == 0L | (rg %% 10L == 5L & !duplicated(js$id_contrat))] <- NA
  rs <- c(id_contrat = "id_contrat", type_ligne = "type_ligne", date_inventaire = "date_inventaire", sexe = "sexe",
          date_naissance = "date_naissance", date_sortie = "date_sortie", cause_sortie = "cause_sortie")
  p <- list(transition = list(depart = "vivant", arrivee = "deces"), periode = per, delai_declaration = 0,
            inventaires = g4,
            segmentation = character(0),
            validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
            etapes = list(donnees = list(exclusions = character(0)),
                          exposition = list(convention = "plus_fine", par_annee = FALSE, entree_entre_inventaires = "milieu"),
                          positionnement = list(methode = "smr", table_reference = "tv", plage_ages = c(30, 85), niveau = 0.95),
                          table_unique = TUB))
  x <- construire_table(js, rs, p, tables_reference = list(tv = T_E))
  xu <- construire_table(js, rs[names(rs) != "sexe"], p, tables_reference = list(tv = T_E))
  s <- x$etapes$table_unique$resultat$structure_sexe_globale
  tous(list(table = identical(x$table, xu$table),
            non_renseigne = s$exposition_centrale_non_renseigne > 0 && s$exposition_centrale_hommes > 0))
})

# --- K. Voie B : identité exacte à trois groupes (#500 ; spécification d'actuary-approfondi, § 3 et § 9, test 7,
#        forme à trois groupes ; ADR 0022, points 2.2 et 6.4) -------------------------------------------------------

verifier("TU14 (P) identité exacte à trois groupes de la voie B (#500) : sur chaque cellule, D / E^c regroupé (brut de Poisson de la voie B, rôle sexe déclaré) = s^H_x m^H_x + s^F_x m^F_x + s^NR_x m^NR_x, s^g_x = E^{c,g}_x / E^c_x lue sur structure_sexe restituée et m^g le brut de Poisson d'une construction sans le rôle sexe sur les seules lignes du groupe g (un groupe sans exposition à un âge n'y contribue pas : m^NR absent à 46 des 72 âges, s^NR = 0) ; portefeuille simulé JEU_L (graine 20260491), sexe retiré des têtes nées avant 1950 dont le numéro est multiple de 3 ; tolérance 1e-14 en relatif sur les 44 cellules à taux non nul (approximation numérique ; écart relatif maximal mesuré 7,4e-16, de 6,5e-16 à 8,9e-16 sur cinq variantes du retrait : modulo 2, 3, 4, 5 et 7 ; quelques ulp d'une somme de trois termes et d'un quotient, tolérance ≈ 11 fois le plus grand (8,9e-16)) ; témoins de mutation : la somme privée d'un groupe (hommes, femmes ou non renseignés) s'écarte de plus de 1e-3 sur au moins 10 cellules (mesuré : 34, 25 et 16) et le test échoue", {
  nr <- JEU_L$id_tete %% 3L == 0L & JEU_L$date_naissance < D_("1950-01-01")
  jt <- JEU_L; jt$sexe[nr] <- NA
  # Brut de Poisson sans l'étape table_unique ni le rôle sexe, par exposition ; positionnement omis.
  pl <- function(tu, pos) {
    p <- plan_l(tu = tu, pos = pos)
    p$etapes <- c(p$etapes[c("donnees", "exposition")], list(brut = list(estimateurs = "poisson", niveau = 0.95)),
                  p$etapes[setdiff(names(p$etapes), c("donnees", "exposition"))])
    p
  }
  brut_de <- function(d) construire_table(d, ROLES_L[names(ROLES_L) != "sexe"], pl(NULL, FALSE))$etapes$brut$resultat$poisson
  x <- construire_table(jt, ROLES_L, pl(TUB, TRUE), tables_reference = list(tv = T_E))
  b <- x$etapes$brut$resultat$poisson
  s <- x$etapes$table_unique$resultat$structure_sexe
  bh <- brut_de(jt[!is.na(jt$sexe) & jt$sexe == "H", ]); bf <- brut_de(jt[!is.na(jt$sexe) & jt$sexe == "F", ])
  bn <- brut_de(jt[is.na(jt$sexe), ])
  m <- function(bg) { v <- bg$taux[match(b$age, bg$age)]; v[is.na(v)] <- 0; v }
  part <- function(col) s[[col]] / s$exposition_centrale
  termes <- list(H = part("exposition_centrale_hommes") * m(bh), F = part("exposition_centrale_femmes") * m(bf),
                 NR = part("exposition_centrale_non_renseigne") * m(bn))
  somme <- function(g) Reduce(`+`, c(list(0), termes[g]))
  k <- b$taux > 0
  ecart <- function(g) abs(b$taux[k] - somme(g)[k]) / b$taux[k]
  sans <- s$exposition_centrale_non_renseigne == 0
  tous(list(ages = identical(b$age, s$age) && identical(nrow(b), 72L),
            sans_exposition = sum(sans) >= 40L && identical(sort(setdiff(b$age, bn$age)), sort(s$age[sans])) &&
              all(s$part_non_renseigne_exposition_centrale[sans] == 0) && sum(s$evenements_non_renseigne) > 0L,
            parts = proche(part("exposition_centrale_hommes") + part("exposition_centrale_femmes") +
                             part("exposition_centrale_non_renseigne"), rep(1, nrow(s)), 1e-14, 0),
            cellules = sum(k) >= 40L && all(somme(c("H", "F", "NR"))[!k] == 0),
            identite = proche(somme(c("H", "F", "NR"))[k], b$taux[k], 1e-14, 0),
            sans_hommes = sum(ecart(c("F", "NR")) > 1e-3) >= 10L,
            sans_femmes = sum(ecart(c("H", "NR")) > 1e-3) >= 10L,
            sans_non_renseignes = sum(ecart(c("H", "F")) > 1e-3) >= 10L))
})
