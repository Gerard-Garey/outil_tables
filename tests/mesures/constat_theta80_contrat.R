# -----------------------------------------------------------------------------
#  tests/mesures/constat_theta80_contrat.R : constat de simulation hors CI de
#  la puissance du test global d'homogénéité entre segments (étape
#  `homogeneite`) en l'écart minimal détectable theta_80 de `ecart_minimal`,
#  sous la loi limite d'un choc commun de part rho entre segments d'une même
#  tête (unité contrat), par tirage direct de la loi limite (aucune donnée,
#  aucun appel au moteur hors non_centralite_ecart_minimal()).
#
#  Objet : loi limite de T sous (E3)(b) à choc commun de part rho (marges de
#  Poisson, Cov = rho mu E_a) : T = (1 - rho) chi2_1 + (1 + rho pi_3) chi2_1,
#  valeurs propres de V^- Var(U) = 1 - rho et 1 + rho pi_3 ; l'alternative
#  sur s3 porte sur la seconde direction, de non-centralité lambda_80(2) /
#  (1 + rho pi_3). Pour rho dans {0,5 ; 1} et pi_3 dans {1/6, 1/3, 2/3, 0,9} :
#  niveau nominal (seuil qchisq(0,95 ; 2)) et puissance en theta_80, au seuil
#  de niveau réel 5 % et au seuil nominal. Le cas rho = 1 retrouve les
#  prévisions asymptotiques de constat_theta80_ecart_minimal.R.
#
#  Provenance : spécification d'actuary-approfondi du 06/12/2026, étape (0′)
#  de B51 (#462), script d'origine exécuté à 4d0261f ; versé ici sur
#  décision du mainteneur du 06/12/2026, à la suite de la réserve m2 d'audit
#  (le constat cité en tête de R/brut.R pour `ecart_minimal` n'était pas
#  rejouable depuis le dépôt). Corps du script inchangé depuis la
#  spécification (seuls cet en-tête et le commentaire d'usage sont ajoutés).
#
#  Statut : la loi limite de T est un résultat asymptotique (loi limite à
#  distance infinie, non des données à distance finie) ; son évaluation (niveau
#  nominal, puissance en theta_80) est un constat de simulation par
#  Monte-Carlo. lambda_80 (non_centralite_ecart_minimal()) est une
#  approximation numérique (uniroot, tol = 1e-13). Erreur de Monte-Carlo due à
#  B = 2 000 000 (e.t. sqrt(P (1 - P) / B)) : environ 0,0003 sur une
#  puissance de 0,80 et sqrt(0,05 x 0,95 / B) = 0,00015 sur un niveau nominal
#  voisin de 5 % ; distincte de l'erreur d'estimation (sans objet). La
#  puissance au seuil de niveau réel porte en plus l'erreur Monte-Carlo du
#  seuil : le quantile 0,95 de T sous H0 est estimé sur les mêmes B tirages
#  (z1, z2) que ceux qui servent à T1, non connu.
#
#  Graine : set.seed(4620) (Mersenne-Twister / Inversion / Rejection, un
#  seul flux ; mêmes tirages z1, z2 pour toutes les lignes). 4620 >= 1000 :
#  valeur à occurrence unique dans tests/, R/ et inst/ (contrôlé par
#  tests/controles/graines.R) ; aucune déclaration dans graines_admises.csv.
#
#  Hors harnais (M761 ; corps inchangé selon le handoff 213cad0, annexe) : vérifier que LIBT contient
#  l'installation de l'arbre ; aucune assertion, comparaison à la sortie de
#  référence ci-dessous.
#
#  Usage (depuis la racine du dépôt, après installation de tablexp dans
#  <bibliothèque>, par exemple R CMD INSTALL -l <bibliothèque> .) :
#      LIBT=<bibliothèque> Rscript tests/mesures/constat_theta80_contrat.R
#  Durée : environ 2 secondes.
#
#  Sortie de référence (remesurée le 06/12/2026, arbre à 213cad0 sans
#  modification du package, R 4.3.3 ; ρ = 0,5 identique aux valeurs
#  rapportées par actuary-approfondi à 4d0261f) :
#   rho=0.5 pi_3=0.167 : niveau nominal 0.0277 ; puissance en theta_80 outil : test de niveau réel 0.8307, seuil nominal 0.7662
#   rho=0.5 pi_3=0.333 : niveau nominal 0.0334 ; puissance en theta_80 outil : test de niveau réel 0.8050, seuil nominal 0.7581
#   rho=0.5 pi_3=0.667 : niveau nominal 0.0461 ; puissance en theta_80 outil : test de niveau réel 0.7548, seuil nominal 0.7440
#   rho=0.5 pi_3=0.900 : niveau nominal 0.0553 ; puissance en theta_80 outil : test de niveau réel 0.7214, seuil nominal 0.7354
#   rho=1.0 pi_3=0.167 : niveau nominal 0.0233 ; puissance en theta_80 outil : test de niveau réel 0.8198, seuil nominal 0.7281
#   rho=1.0 pi_3=0.333 : niveau nominal 0.0339 ; puissance en theta_80 outil : test de niveau réel 0.7668, seuil nominal 0.7149
#   rho=1.0 pi_3=0.667 : niveau nominal 0.0580 ; puissance en theta_80 outil : test de niveau réel 0.6715, seuil nominal 0.6943
#   rho=1.0 pi_3=0.900 : niveau nominal 0.0757 ; puissance en theta_80 outil : test de niveau réel 0.6147, seuil nominal 0.6830
#   erreur MC (2e6) ~ 0.0003
# -----------------------------------------------------------------------------

library(tablexp, lib.loc = Sys.getenv("LIBT")); ns <- asNamespace("tablexp")
l2 <- ns$non_centralite_ecart_minimal(2); q2 <- qchisq(.95, 2)
RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(4620)
B <- 2e6; z1 <- rchisq(B, 1); z2 <- rnorm(B)
# Loi limite de T sous (E3)(b) à choc commun de part rho (marges de Poisson, Cov = rho mu E_a) :
# valeurs propres de V^- Var(U) : 1 - rho et 1 + rho pi_3 ; l'alternative sur s3 porte sur la seconde direction.
for (rho in c(0.5, 1)) for (p3 in c(1/6, 1/3, 2/3, 0.9)) {
  a <- 1 - rho; b <- 1 + rho * p3
  T0 <- a * z1 + b * z2^2; niv <- mean(T0 > q2); cst <- quantile(T0, .95, names = FALSE)
  nu <- l2 / b; T1 <- a * z1 + b * (z2 + sqrt(nu))^2
  cat(sprintf("rho=%.1f pi_3=%.3f : niveau nominal %.4f ; puissance en theta_80 outil : test de niveau réel %.4f, seuil nominal %.4f\n",
              rho, p3, niv, mean(T1 > cst), mean(T1 > q2)))
}
cat(sprintf("erreur MC (2e6) ~ %.4f\n", sqrt(.8*.2/B)))
