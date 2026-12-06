# -----------------------------------------------------------------------------
#  tests/mesures/constat_theta80_ecart_minimal.R : constat de simulation hors
#  CI de la puissance réelle du test global d'homogénéité entre segments
#  (étape `homogeneite`) en l'écart minimal détectable theta_80 de
#  `ecart_minimal`, quand des contrats d'une même tête sont dans des segments
#  différents, contre-exemple (E3)(b) à recouvrement complet.
#
#  Objet : (i) lambda_80 (non-centralité de puissance 0,80 à 1 et 2 ddl, par
#  non_centralite_ecart_minimal()), seuil de pi_3 = lambda_80(2) /
#  lambda_80(1) - 1 et seuil de niveau de (E3)(b) ; (ii) (E3)(a) : rapport
#  Var(U_1) / E[V_11] par la formule exacte P Sigma P' ; (iii) (E3)(b) :
#  theta_80 du segment s3 lu dans le package (score_homogeneite(),
#  ecart_minimal_homogeneite()), puis puissance réelle du test par
#  Monte-Carlo (marges de Poisson, B = 400 000 tirages par point), au seuil
#  de niveau réel 5 % (quantile 0,95 de T sous H0) et au seuil nominal
#  qchisq(0,95 ; 2), pour pi_3 = Eb / (2 Ea + Eb) dans {1/3, 2/3, 1/6}
#  (Eb / Ea = 1 ; 4 ; 0,4, dans cet ordre).
#
#  Provenance : spécification d'actuary-approfondi du 06/12/2026, étape (0′)
#  de B51 (#462), scripts d'origine exécutés à 4d0261f ; versés ici sur
#  décision du mainteneur du 06/12/2026, à la suite de la réserve m2 d'audit
#  (le constat cité en tête de R/brut.R pour `ecart_minimal`, « un constat de
#  simulation propre à cette spécification, hors #402 », n'était pas
#  rejouable depuis le dépôt). Corps du script inchangé depuis la
#  spécification (seuls cet en-tête et le commentaire d'usage sont ajoutés).
#
#  Statut, par objet :
#   (i) lambda_80 : approximation numérique (uniroot, tol = 1e-13,
#       non_centralite_ecart_minimal(), R/validation.R) ; seuil de pi_3 qui en
#       découle, de même statut ; seuil de niveau calculé par les quantiles
#       du khi-deux (qchisq), indépendant de lambda_80 ;
#   (ii) (E3)(a), rapport Var(U_1) / E[V_11] : résultat exact (formule
#       P Sigma P', 0,5 ; 1 ; 1,68 = 2x / (3 + x)) ; niveau « asymptotique de
#       z » : résultat asymptotique (loi limite) ;
#   (iii) (E3)(b), puissance réelle et niveaux nominaux : seul point qui soit
#       un constat de simulation. Erreur de Monte-Carlo due à B (e.t.
#       sqrt(P (1 - P) / B)) : environ 0,0006 sur une puissance de 0,80 et
#       sqrt(0,05 x 0,95 / B) = 0,00034 sur un niveau nominal voisin de 5 %,
#       à B = 400 000 ; distincte de l'erreur d'estimation (sans objet :
#       espérances fixées). La puissance réelle au seuil c* porte en plus
#       l'erreur Monte-Carlo du seuil c* : c* est le quantile 0,95 de T sous H0
#       estimé sur B tirages du même flux (set.seed unique), non connu. Les
#       prévisions « asymptotiques » sont des approximations (loi limite),
#       non des résultats exacts. Porte sur le modèle de Poisson à exposition
#       fixée, strate unique, recouvrement complet.
#
#  Graine : set.seed(462) (générateur Mersenne-Twister / Inversion /
#  Rejection posé avant les tirages, un seul flux). 462 : valeur < 1000,
#  exemptée d'unicité par le contrôle A5 de tests/controles/graines.R, qui ne
#  vise que les constantes GRAINE* ; graine à usage statistique conservée
#  telle quelle (M761 ; corps inchangé selon le handoff 213cad0, annexe) ; aucune déclaration dans
#  graines_admises.csv.
#
#  Hors harnais (M761 ; corps inchangé selon le handoff 213cad0, annexe) : vérifier que LIBT contient
#  l'installation de l'arbre ; aucune assertion, comparaison à la sortie de
#  référence ci-dessous.
#
#  Usage (depuis la racine du dépôt, après installation de tablexp dans
#  <bibliothèque>, par exemple R CMD INSTALL -l <bibliothèque> .) :
#      LIBT=<bibliothèque> Rscript tests/mesures/constat_theta80_ecart_minimal.R
#  Durée : environ 1 seconde.
#
#  Sortie de référence (remesurée le 06/12/2026, arbre à 213cad0 sans
#  modification du package, R 4.3.3 ; identique aux valeurs rapportées par
#  actuary-approfondi à 4d0261f) :
#   lambda_80 : ddl 1 = 7.848861 ; ddl 2 = 9.634689 ; seuil pi_3 = l2/l1 - 1 = 0.227527
#   seuil de niveau (E3)(b) : qchisq(.95,2)/qchisq(.95,1) - 1 = 0.559685
#   (E3)(a) x = Eb/Ea =  1.00 : rapport 0.5000 (2x/(3+x) = 0.5000) ; niveau asymptotique de z 0.0056
#   (E3)(a) x = Eb/Ea =  3.00 : rapport 1.0000 (2x/(3+x) = 1.0000) ; niveau asymptotique de z 0.0500
#   (E3)(a) x = Eb/Ea = 15.75 : rapport 1.6800 (2x/(3+x) = 1.6800) ; niveau asymptotique de z 0.1305
#   (E3)(b) pi_3 = 1/3 : niveau nominal 0.0338 (asympt. 0.0340) ; c* = 5.132 ;
#     theta_80 s3 sup 1.07105 inf 0.93216 ; puissance réelle sup 0.7745 inf 0.7589
#     (prévision asymptotique 0.7667) ; au seuil nominal sup 0.7248 inf 0.7062
#   (E3)(b) pi_3 = 2/3 : niveau nominal 0.0577 (asympt. 0.0580) ; c* = 6.393 ;
#     theta_80 s3 sup 1.05074 inf 0.95248 ; puissance réelle sup 0.6874 inf 0.6568
#     (prévision asymptotique 0.6716) ; au seuil nominal sup 0.7093 inf 0.6791
#   (E3)(b) pi_3 = 1/6 : niveau nominal 0.0233 (asympt. 0.0234) ; c* = 4.450 ;
#     theta_80 s3 sup 1.09979 inf 0.90342 ; puissance réelle sup 0.8192 inf 0.8233
#     (prévision asymptotique 0.8196) ; au seuil nominal sup 0.7273 inf 0.7273
#   erreur MC ~ 0.0006 sur chaque ligne de puissance.
# -----------------------------------------------------------------------------

library(tablexp, lib.loc = Sys.getenv("LIBT"))
ns <- asNamespace("tablexp")
l1 <- ns$non_centralite_ecart_minimal(1); l2 <- ns$non_centralite_ecart_minimal(2)
cat(sprintf("lambda_80 : ddl 1 = %.6f ; ddl 2 = %.6f ; seuil pi_3 = l2/l1 - 1 = %.6f\n", l1, l2, l2/l1 - 1))
cat(sprintf("seuil de niveau (E3)(b) : qchisq(.95,2)/qchisq(.95,1) - 1 = %.6f\n", qchisq(.95,2)/qchisq(.95,1) - 1))
# (E3)(a) : rapport Var(U_1)/E[V_11] par la formule exacte P Sigma P'
rapport_a <- function(x) { Ea <- 1; Eb <- x; M <- rbind(c(2,1), c(0,1)); Eh <- c(Ea, Eb)
  E <- colSums(M * Eh); p <- E / sum(E); P <- diag(2) - p %*% t(rep(1,2))
  VU <- P %*% (t(M) %*% diag(Eh) %*% M) %*% t(P); EV <- P %*% diag(E) %*% t(P)
  VU[1,1] / EV[1,1] }
for (x in c(1, 3, 15.75)) cat(sprintf("(E3)(a) x = Eb/Ea = %5.2f : rapport %.4f (2x/(3+x) = %.4f) ; niveau asymptotique de z %.4f\n",
  x, rapport_a(x), 2*x/(3+x), pchisq(qchisq(.95,1)/rapport_a(x), 1, lower.tail = FALSE)))
# (E3)(b), recouvrement complet : theta_80 de s3 par le package, puis puissance réelle par Monte-Carlo
theta_tool <- function(Ea, Eb, mu) {
  E <- c(Ea, Ea, Eb); D <- mu * E
  sc <- ns$score_homogeneite(D = D, E = E, strate = rep(1L, 3), groupe = 1:3, K = 1L, G = 3L)
  em <- ns$ecart_minimal_homogeneite(sc, "produite", rep("produite", 3), 3L)
  list(sup = em$superieur, inf = em$inferieur, ddl = sc$ddl, lam80 = em$lambda_80) }
stat_T <- function(Na, Nb, Ea, Eb) {  # T de l'outil, référence s3 retirée (V réduite 2x2)
  p <- c(Ea, Ea, Eb) / (2*Ea + Eb); Dp <- 2*Na + Nb
  U1 <- Na - p[1]*Dp; U2 <- U1
  # V réduite sur (s1, s2) : Dp * (diag p12 - p12 p12')
  a <- p[1]*(1-p[1]); b <- -p[1]*p[2]; det <- a*a - b*b
  (a*U1^2 - 2*b*U1*U2 + a*U2^2) / det / Dp }
RNGkind("Mersenne-Twister", "Inversion", "Rejection"); set.seed(462)
B <- 400000
for (cfg in list(c(1,1), c(1,4), c(1, 0.4))) {
  Ea <- cfg[1]; Eb <- cfg[2]; mu <- 3000 / Ea; p3 <- Eb/(2*Ea+Eb)
  tt <- theta_tool(Ea, Eb, mu)
  T0 <- stat_T(rpois(B, mu*Ea), rpois(B, mu*Eb), Ea, Eb)
  cstar <- quantile(T0, .95, names = FALSE); niv <- mean(T0 > qchisq(.95, 2))
  out <- sapply(c(tt$sup[3], tt$inf[3]), function(th) {
    T1 <- stat_T(rpois(B, mu*Ea), rpois(B, th*mu*Eb), Ea, Eb)
    c(reel = mean(T1 > cstar), nominal = mean(T1 > qchisq(.95, 2))) })
  cat(sprintf("\n(E3)(b) Ea=%g Eb=%g pi_3=%.4f mu*Ea=%g ddl=%d : niveau nominal %.4f (asympt. %.4f) ; c* = %.3f (asympt. (1+pi_3) q1 = %.3f)\n",
      Ea, Eb, p3, mu*Ea, tt$ddl, niv, pchisq(qchisq(.95,2)/(1+p3), 1, lower.tail=FALSE), cstar, (1+p3)*qchisq(.95,1)))
  cat(sprintf("  theta_80 outil s3 : sup %.5f inf %.5f\n", tt$sup[3], tt$inf[3]))
  cat(sprintf("  puissance réelle (test de niveau réel 5 %%) en theta_80 : sup %.4f inf %.4f ; prévision asymptotique %.4f\n",
      out["reel",1], out["reel",2], pchisq(qchisq(.95,1), 1, ncp = l2/(1+p3), lower.tail = FALSE)))
  cat(sprintf("  puissance au seuil nominal en theta_80 : sup %.4f inf %.4f ; erreur MC ~ %.4f\n",
      out["nominal",1], out["nominal",2], sqrt(.8*.2/B)))
}
