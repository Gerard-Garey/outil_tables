# Handoff — claude/textes-segments-contrat (06/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `e9bf168` (parent du commit de ce handoff), égale à `origin/claude/textes-segments-contrat`, arbre propre. Batteries mesurées par la session à `e9bf168`, sous `LC_ALL=C.UTF-8`, R 4.3.3, hors plateforme de référence :
> - unitaires : 6327 tests, 0 échec, 0 attendu, 0 inattendu ;
> - reproductibilité : 774 tests, 0 échec, 0 attendu ;
> - concordance `--strict` : 701 tests, 0 échec, 1 attendu (`fonctions-brut:vocabulaire_transition`, #460, entrée en attente de `docwriter`).
>
> CI :
> - `e9bf168` : trois jobs `success`, « Tests (R 4.3.3) » en cours au relevé ;
> - `f004d99` : « Tests » annulé par la poussée suivante (`cancel-in-progress`).
>
> La CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

B51 est ouverte (PR #473, brouillon). Les étapes (0) à (4) et (R) du plan décidé (§ 1.54 de `docs/feuille-de-route.md`) sont faites. Restent, dans l'ordre :

1. **Consignation par `architect`** (fiche de base, « Consignation en cours de branche ») de l'avancement depuis `7859507` et des décisions du mainteneur du 06/12/2026 prises après M757, à numéroter à partir de **M758** :
   - D-460-1 : `validation_unite_contrat` inchangé, test de garde ;
   - D-460-2 : nouvelle issue pour le rapport figé et les messages (#479) ;
   - #468, point 3 : T0 échoue en mode `passage` si l'état de l'arbre n'est pas consigné ;
   - versement des scripts θ_80 sous `tests/mesures/` (rubrique 2) ;
   - création de #481.
   
   Il faut aussi aligner le § 3 sur les issues créées (#479, #481) et fermées (#466, #469, #470, #471, #474).
2. **Versement des scripts θ_80** (circuit 3, `coder` puis `audit`), décision du mainteneur du 06/12/2026 : voir la rubrique 2.
3. **(5) #464** (circuit 3, `coder`, commentaires seuls). Même script que #468 : les MD5 du script et de l'aide cités par `docs/latex/doc_outil_tables.tex:15802` sont à fixer une seule fois, après #464 (M733).
4. **(6) `docwriter`** : un commit `docs:` par issue (#467, #462, #460, #468, #464), à partir de la surface d'impact documentaire inscrite dans chaque message de commit. S'y ajoutent :
   - la ligne `docs/latex/doc_outil_tables.tex:1966` (`timeout-minutes: 45` → renvoi à la clé ; M752) ;
   - les descriptions des quatre jeux renommés par #460, que le commit minimal `39d5448` n'a pas reprises ;
   - les lectures (L1) à (L3) de #462.
5. **(7)** Validation du diff documentaire par `actuary-approfondi`. **(8)** Revue finale complète (règle 10) : `audit` (effort `high`) et `/code-review`, sur copie. **(9)** Consignation de fin par `architect`, puis handoff de fin en dernier commit, et sortie du brouillon (`docs/agents/handoff.md`).

Première action : lancer la consignation (point 1), puis le versement des scripts θ_80.

## 2. En cours, et pourquoi

Rien de non commité. Ce qui n'est écrit nulle part ailleurs :

- **Scripts θ_80 à verser** : le commentaire d'en-tête de `R/brut.R` (#462, `b48d566`) cite, pour `ecart_minimal`, « un constat de simulation propre à cette spécification, hors #402 ». `audit` l'a relevé dans sa réserve m2 : ce constat n'est pas rejouable depuis le dépôt. Le mainteneur a décidé de verser les scripts sous `tests/mesures/`. Ils n'existaient que dans le répertoire temporaire de la session ; leur texte exact est en annexe, pour être repris tel quel.
  - Les graines `462` et `4620` sont à déclarer, ou à remplacer, selon le contrôle `tests/controles/graines.R` et `tests/controles/graines_admises.csv`.
  - Il faut aussi ajouter un en-tête de provenance (spécification d'`actuary-approfondi` du 06/12/2026, étape (0′) de B51) et la commande d'exécution (`LIBT=<bibliothèque> Rscript …`).
- **Le contrôle T0 de #468 exige un arbre consigné, pas un arbre propre** (remarque d'`audit`) : un passage fait avec des fichiers modifiés réussit T0. Si le mainteneur veut garantir l'« arbre sans modification » cité par la documentation, il faut une autre décision.
- **Questions ouvertes de `coder`** sur le correctif #480, notées au corps de la PR #480, à porter à `actuary` :
  - le terme « recoupement » dans `tests/unitaires/test_construire_table.R:1217` et `:1334`, et dans `tests/controles/ecriture_doubles*.R` ;
  - le texte de la ligne 6 du relevé `facteur_rente` (`ä_0` → `axn_advance(0)`), qui changera à sa prochaine régénération.
- **Procédé suivi pendant la session** :
  - les correctifs rapides ont été faits dans un worktree séparé, sous le répertoire temporaire, pour ne pas toucher l'arbre de B51 ;
  - les fusions de `main` dans B51 ont été faites une fois les diffs en cours commités. La fusion de #480 a été retardée pour cette raison, car `coder-approfondi` modifiait `test_lissage_quadratique.R`.
- **Durée de la CI** : le job « Tests » dure de 34 à 51 min selon l'exécuteur. La limite est à 60 min depuis #477 (M752). L'optimisation de cette durée est l'objet de #478, à ne pas commencer avant la branche suivante (M757).

## 3. En attente du mainteneur

- **Fusion de la PR #473** à la fin de B51, après les étapes de la rubrique 1.
- **Question facultative d'`audit`** : faut-il étendre la règle de lecture L0 du script de #468 à T0, c'est-à-dire suspendre la lecture T6 quand l'arbre n'est pas consigné ? Avis d'`audit` : non nécessaire. Ce choix passerait par `actuary`, puis par le mainteneur.
- **Rattachements à fixer au point d'étape après B51** : #475, #476, #478, #479, #481.

## 4. Renvois

- PR #473 (B51) : son corps donne l'avancement, les résultats modifiés, les escalades et le bilan du journal.
- Plan : § 1.54 de `docs/feuille-de-route.md`. Décisions M745 à M757 au § 4 ; prochain numéro libre : M758.
- Commits de la branche : `git log --oneline --first-parent 0148148..e9bf168`. Le détail est dans la PR.
- Régénération : exécution 47657614345, artefact 15990783865 (détails dans le message de `f004d99`).
- Correctifs rapides fusionnés : #472 (#466), #477 (#474), #480 (#469, #470, #471).
- Issues créées le 06/12/2026 : #474 à #476, #478, #479, #481.
- `EMPREINTE_CODE` à la tête : `f9ca5de59c40a36d48f768e4a3a22800`.

## 5. Skills, agents et workflows suggérés

- `architect` (fiche de base) pour la consignation, puis la consignation de fin.
- `coder`, puis `audit` (léger), pour le versement des scripts θ_80 et pour #464.
- `docwriter`, une consultation par issue, puis `actuary-approfondi` pour la validation documentaire.
- `audit` (effort `high`) et `/code-review` pour la revue finale.
- `docs/agents/handoff.md` avant de relire ou de réécrire ce handoff.

## Annexe — scripts θ_80 d'`actuary-approfondi` (06/12/2026), à verser tels quels

Ces deux scripts ont été exécutés sur une installation de `tablexp` à `4d0261f` (`LIBT` : la bibliothèque). La spécification n'est versée nulle part ; voici les sorties qu'elle rapportait (*rapportées* par `actuary-approfondi`, non remesurées par la session), à retrouver au versement :

- λ₈₀(1) = 7,848861 ; λ₈₀(2) = 9,634689 ;
- θ_80 trop proche de 1 si π₃ > 0,2275 ; seuil de niveau 0,5597.
- (E3)(b), puissance réelle en θ_80 (branches + / −) : π₃ = 1/6 : 0,819 / 0,823 ; π₃ = 1/3 : 0,775 / 0,759 ; π₃ = 2/3 : 0,687 / 0,657 ;
- niveaux nominaux 0,0233, 0,0338, 0,0577 ; erreur Monte-Carlo ≈ 0,0006.
- Sous `contrat`, ρ = 0,5 : π₃ = 1/6, niveau 0,0277, puissance 0,831 ; π₃ = 0,9, niveau 0,0553, puissance 0,721.

`theta80.R` (sous la tête, modèle de Poisson simulé, μE_a = 3 000, 400 000 réplications) :

```r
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
```

`contrat.R` (variante `etat_de = "contrat"`, loi limite à choc commun, 2·10⁶ tirages) :

```r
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
```
