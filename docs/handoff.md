# Handoff — claude/arret-solveurs (19/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `57e9c09` (dernier commit avant celui-ci).
>
> **Batteries** (R 4.3.3, `LC_ALL=C.UTF-8`, hôte de la session, mesures des agents) :
> - mesurées par `coder` sur l'arbre de `57e9c09` avant commit : unitaires 7620 tests, 0 échec ; reproductibilité 1001 tests, 0 échec, 2 échecs attendus (R16 et R17, {#603}) ; concordance `--strict` 832 tests, 0 échec ;
> - remesurées par `audit` sur une copie identique (`diff -r` vide) : reproductibilité et concordance ;
> - les tests unitaires n'ont pas été relancés après la dernière reprise de #604, qui ne touche ni `tests/unitaires/` ni le code hors une chaîne et des commentaires.
>
> Sous la locale POSIX de la session, un test T1 de la reproductibilité est sauté (1000 au lieu de 1001) : lancer les batteries sous `LC_ALL=C.UTF-8`.
>
> **CI** :
> - `3742a3e` (#603) et `9d48e60` (#600) : sept contrôles en `success` (*vérifié*, `gh api …/check-runs`) ;
> - `57e9c09` (#604) : en cours au relevé ; la poussée de ce handoff l'annule, et la CI qui fait foi est celle du présent commit.

## 1. Suite prévue

B67 suit le plan du § 1.70 de `docs/feuille-de-route.md`. Les étapes (0) à (3) sont faites : #603, #600, #604. Ensuite :

1. **Vérifier la CI** du commit de ce handoff (sept contrôles). R16 et R17 doivent rester les seuls échecs attendus de la reproductibilité.
2. **Étape (R) : régénération unique de R16 et R17 sur la CI, par la session** (jamais par un agent).
   - Workflow « Références de non-régression » (`.github/workflows/references.yml`, `workflow_dispatch`) : mode `regeneration`, plans `R16,R17`, motif « #603, #604 (étape (R) de B67) ».
   - Copier les deux fichiers de l'artefact après contrôle du `MD5SUMS`, sur le modèle du message de `ddc0a2a`.
   - Retirer de `tests/test_reproductibilite.R` `transition_603()`, `transition_604()`, `SUBST_603`, `SUBST_604`, `CHEMIN_HYPOTHESE_603`, `CHEMIN_ORIGINE_604` et leurs entrées de `TRANSITIONS_EN_COURS`, avec un commentaire de clôture sur le modèle des transitions précédentes.
   - Visas déjà donnés :
     - texte `hypothese` (#603) : `actuary-approfondi` ;
     - texte `origine` (#604) : `actuary`, avec réserve, levée par le choix du mainteneur de la tournure « distincte de celle de WH 2.0.0 ».
   - Aucune valeur ne change : la régénération ne demande pas le visa du mainteneur.
3. **Étape (4), #602** (circuit 3) : `coder`, puis `audit`. Texte de la mention `positionnement_brass` dans la spécification (γ) (commentaire 7868814274 de la PR #606), à faire viser par `actuary`. Sous Pβ2 (a), la confirmation n'y figure pas.
4. **Étape (5)** : passage unique de `docwriter`, une consultation par issue (#603, #600, #604, #602, #601). #601 est relue par `regulatory` (circuit 4). Surface accumulée : rubrique 2.
5. **Étapes suivantes** :
   - (6) revue finale complète : `audit` en `effort: "high"`, `/code-review`, `regulatory` sur #601, `actuary-approfondi` sur le diff de la documentation ;
   - (7) consignation de fin par `architect-approfondi`, avec F3 (ADR 0007 point 1.2, 0017 point 9.5, 0009 ; `CONTEXT.md`) ;
   - (8) handoff de fin.

Première action : relever la CI de ce commit, puis lancer (R).

## 2. En cours, et pourquoi

Rien de non commité.

**Décisions du mainteneur du 19/12/2026, prises en session, non encore consignées au § 4 de la feuille de route.** Elles sont à numéroter à partir de **M1117** à la prochaine consignation : `architect`, routine, ou la consignation de fin.

- **#603, Q-b (a)** : assertion de pouvoir permanente du témoin du socle. Recommandée par `actuary-approfondi`, faite (`352b199`), convertie en déclaration d'équivalence par #600 (`9d48e60`).
- **#603, Q-c (a)** : la documentation suffit. La chaîne `origine` d'`EPSILON_DEVIANCE_POSITIONNEMENT` ne nomme pas le contrôle du décrément ; seules R28 et R29 la restituent. Issue **#607** créée.
- **#600, seconde reprise de `coder-approfondi`**, par dérogation à la reprise unique : critères `ecart_fins` à 1e-10 et `socle` de `confirmee_bfgs()`.
- **#600, commit en l'état** : le constat mineur résiduel d'`audit` (borne par coefficient plus large que la norme J) va à l'issue **#608**.
- **#604** : tournure « règle de l'outil, distincte de celle de WH 2.0.0 (…) ». Elle remplace le texte de la spécification (M1109), après le visa avec réserve d'`actuary`.
- **Visa du tableau hors références de #600** : donné par `actuary-approfondi` (option (a) de son avis : aucune table finale ni verdict), noté dans la PR pour information du mainteneur.

**Surface documentaire pour le passage unique de `docwriter`** (en plus de celle des messages de commit `1e29133`, `352b199`, `9fb0cb0`, `9d48e60`, `8606e62`) :
- R-1 d'`actuary-approfondi` : deux phrases justes mais incomplètes depuis #603 (`doc_outil_tables.tex`, vers les l. 18553 et 20048) ;
- R-2 : les témoins de #603 et #600 ne sont pas décrits dans les sections de vérification ;
- observation préexistante : « δ = dᵀ I d (I = XᵀWX) » au paragraphe « Arrêt » du socle (vers la l. 20036) ; sous le second passage, la matrice est J ;
- #604 : « Règle des demi-pas » (vers les l. 18608-18617) et `DEMI_PAS_MAX_LISSAGE` (vers les l. 18672 et 19439) ; aucune citation de l'ancien texte ;
- décomptes : unitaires 7607 → 7620 ; PDF à recompiler.

**Ce que les commits ne disent pas.**
- Le commit `docs:` minimal `3742a3e` est une exception de la règle 9. La recherche d'`arret_pirls` dans le premier avis de forme avait manqué la forme échappée `arret\_pirls` du `.tex`.
- Les 22 cas de #600 n'ont pas été reproduits : 16 mesurés sur l'état d'avant #603. Après #603, seuls 4 jeux de C1 changent sous #600.
- Le décrément du témoin de #603 vaut 100,2 depuis θ0, et 49,85 depuis le point rendu par l'ancienne règle, celui que cite l'issue. Les deux sont justes (avis d'`actuary-approfondi`).
- Une clause de commentaire facultative proposée par `actuary` pour `confirmee_bfgs()` n'a pas été ajoutée. Elle explique le rapport 0,0102 du jeu 437 sous permutations, qui vaut √(λ²_J/seuil). À reprendre avec #608.
- Les scripts de mesure des agents sont dans le scratchpad de la session, éphémère : `actuary_b67/`, `val603/`, `val600/`, `audit600*/`, `audit604*/`. Rien n'en est à garder hors de ce qui est versé sous `tests/mesures/`.

## 3. En attente du mainteneur

Rien de bloquant. Pour information :
- les décisions de la rubrique 2, à consigner sous M1117 et suivants ;
- les issues **#607** et **#608**, créées avec son accord, hors périmètre ;
- la seconde consultation de `coder-approfondi` sur #600 : dérogation déjà accordée, notée dans la PR.

## 4. Renvois

- **PR #606** (brouillon). Corps à jour : résultats modifiés, escalades, bilan du journal (`--depuis 2026-12-19T11:45:13Z`).
  - `controle_bilan_journal.sh 606` : statut 0.
  - `controle_escalades.sh 606` : statut 0.
- **Spécification (0″)** acceptée : commentaire 7868814274 de la PR #606.
- **Amendement de #603** : commentaire 7866428138.
- **Commits de la branche** :

  | Objet | Commit |
  |---|---|
  | point d'étape après B66, M1100 à M1108 | `561a6bb` |
  | spécification acceptée, M1109 à M1115 | `7243574` |
  | F1 (a), M1116 | `1ab5241` |
  | #603, `moteur:` | `1e29133` |
  | #603, `tests:` | `352b199` |
  | #603, `docs:` minimal | `3742a3e` |
  | #600, `moteur:` | `9fb0cb0` |
  | #600, `tests:` | `9d48e60` |
  | #604, `moteur:` | `8606e62` |
  | #604, `tests:` | `57e9c09` |

- **Feuille de route** : § 1.70 (plan, spécification, avis de forme) ; § 4 jusqu'à M1116, prochain numéro libre **M1117**.
- **Issues** :
  - créées : #605 (`claude/positionnement-derive`), #607, #608 ;
  - au périmètre : #603, #600 et #604 faites, à fermer par la fusion ; #602 et #601 à faire.
- **Handoff précédent** (fin de B66) : `acd1d35`.

## 5. Skills, agents et workflows suggérés

- (R) : la session elle-même, workflow « Références de non-régression » (`gh api -X POST repos/Gerard-Garey/outil_tables/actions/workflows/references.yml/dispatches` avec `ref=claude/arret-solveurs` et les entrées).
- (4) #602 : `coder`, puis `audit`, puis `actuary` (visa du texte).
- (5) : `docwriter`, une consultation par issue ; `regulatory` sur #601 ; `actuary-approfondi` pour valider le diff de la documentation.
- (6) : `audit` avec `effort: "high"`, `/code-review` sur copie `git archive`.
- (7) : `architect-approfondi`, consignation de fin, avec M1117 et suivants.
- Fable : 0/3 pour B67.
