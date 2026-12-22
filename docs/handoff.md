# Handoff — claude/stocks-suites (22/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `690c09a`, arbre propre. Batteries lancées par `coder` sur une copie de l'arbre de l'étape (3), C.UTF-8 : unitaires 7740/0, reproductibilité 1043/0 avec 3 échecs attendus (R14, R30, R31), concordance `--strict` 850/0. Depuis, seul un commentaire de `R/donnees.R` a changé ; la concordance a été relancée par la session (850/0), pas les deux autres. CI **verte sur `e3afb97`** (sept contrôles) ; celle de `690c09a`, lancée à la poussée, n'a pas été relevée et la poussée du présent handoff l'annule.

## 1. Suite prévue

B70 (PR brouillon #619) : étapes (0) à (3) faites. Reste, dans l'ordre du § 1.73 de `docs/feuille-de-route.md` : (4), (C), (R), (5) à (8).

Première action : **étape (4), #212**, `coder-approfondi` (circuit 1, d'office), puis `audit`, puis `actuary`. Spécification complète : commentaire 7940107722 de #212 (M1161). Forme fixée en (0″) : fonction `avertir_periode_apres_donnees()` du module `donnees`, appelée dans la branche `lignes_dates_completes` de `preparer_donnees()`, après `avertir_releves_lignes()`, sur les lignes conservées ; tests dans `test_donnees.R` ; aucun champ de relevé. **Avant de coder**, compter les constructions des batteries qui déclencheraient l'avertissement. La fonction nouvelle demande un commit `docs:` minimal aussitôt (contrôle 4 de la concordance).

Ensuite :
- **(C)** constat hors CI, `tests/mesures/constat_stocks_fusion_tete.R` : § 8 de la spécification de #190 ; pilote d'abord ; graines à déclarer dans `graines_admises.csv` ; visa d'`actuary-approfondi`.
- **(R)** sur la CI, workflow `references.yml`, en **deux exécutions et deux commits** : `regeneration` de R14, puis, une fois R14 commitée, `creation` de R30 et R31. La première exécution finit en échec par la seule règle de mode (R30 et R31 sans fichier), l'artefact étant publié : attendu (précédent : ADR 0009, annotation du 02/12/2026, (a) 3). Le commit de R14 retire sa transition (`TRANSITIONS_EN_COURS`, `transition_190()`, `AJOUTS_190`) ; celui de R30 et R31 vide `SANS_REFERENCE`. R14 est déjà visée ; R30 et R31 restent à viser par `actuary-approfondi`.
- **(5)** `docwriter`, une consultation par issue. Partir des surfaces d'impact des messages de `def279b`, `c55910a`, `4078949`, `e3afb97` et `dd88a18`.

## 2. En cours, et pourquoi

Rien de non commité. Le mainteneur a demandé le handoff après les batteries de l'étape (3) : (4) n'a pas été lancée.

**Ce que les commits ne disent pas.**
- `docs/feuille-de-route.md` n'a pas été touchée depuis (0″) : le tableau des étapes du § 1.73 ne marque pas (1) à (3) comme faites, et sa ligne « Mécanisme » parle d'un seul commit de référence là où il en faut deux. À reprendre par `architect-approfondi` à la consignation de fin (7).
- L'avis de forme de (0″) et les scripts de mesure sont au bloc-notes et **disparaissent avec le conteneur** ; ce qui sert encore est ci-dessus, le reste dans les ADR 0007, 0014 et 0016 (annotations du 22/12/2026).
- À écrire par `docwriter` en plus des surfaces : les limites relevées par `actuary` (exclusion de lignes qui écarte surtout les contrats longs ; motifs déjà exclus sous `id_tete` seul, donc ni refus ni orientation ; cellules ouvertes par l'entrée imputée sous `milieu` ; quasi-absence de biais au pas annuel par compensation). Sources : les trois commentaires de #190 cités en rubrique 4.
- Le défaut corrigé par `f6cbca5` (noms de lignes explicites) avait échappé à l'audit et à la validation de (2b), `identical()` ne le voyant pas : la revue finale doit aplatir les constructions, pas seulement les comparer.
- Les batteries sont lentes sur un hôte à un cœur : unitaires environ 40 min, reproductibilité 9 min, concordance 3 min.

## 3. En attente du mainteneur

Rien pour lancer (4). Les arbitrages P1 sont rendus (M1158 à M1165) ; prochain numéro libre M1166. Le mainteneur a demandé d'aller au bout de la branche sans nouvelle question, sauf visa ou question de fond imprévue.

## 4. Renvois

- **PR #619** : étapes et commits, agents, bilan du journal de cette session. Son bilan est à compléter par la session suivante, dans un autre conteneur.
- **#190** : spécification 7940107355, amendement du § 2.5 7945598609, amendement du § 4 et attendus de R30 7949736962. **#212** : 7940107722. **#216** : 7940108090. **#192** : 7940108436.
- **Commits** : `e922890` (0″) ; `def279b` (1) ; `c55910a` (2a) ; `4078949`, `529086a`, `f6cbca5` (2b) ; `e3afb97` (2c) ; `dd88a18`, `690c09a` (3).
- **Issues créées** (M1165), hors B70, sans rang : #620 (période qui déborde les données), #621 (défauts simulés propres à la tête).
- **Handoff précédent** : `b974994`.

## 5. Skills, agents et workflows suggérés

- (4) : `coder-approfondi`, `audit`, `actuary`. (C) : `coder-approfondi`, `actuary-approfondi`.
- (5) : `docwriter`, puis `actuary-approfondi`. (6) : `audit` avec `effort: "high"` et `/code-review`, sur une copie. (7) : `architect-approfondi`.
- Fable : 1/3 pour B70 (M1155), aucune consultation dans cette session.
