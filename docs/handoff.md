# Handoff — claude/export-suites (16/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `ad98a7e` (dernier commit avant celui-ci).
>
> **Batteries** : `R/` et `tests/` identiques entre `64b6a83` et `ad98a7e` (`git diff --stat 64b6a83 ad98a7e -- R/ tests/` vide ; depuis, seuls `.github/workflows/ci.yml`, par la fusion de `main`, et `docs/recherche/` ont changé). Sur une copie identique à `64b6a83` (`diff -rq` : identique), audit de la reprise de #572, `LC_ALL=C.UTF-8` : unitaires 7445, reproductibilité 955, concordance `--strict` 806 ; 0 échec, 0 échec attendu, 0 succès inattendu ; `tests/controles/locale_c.R` OK (94 textes) ; `tests/controles/litteraux_mixtes.R` code 0 sous C et C.UTF-8 ; `identite_batteries.R` OK. Concordance `--strict` relancée sur l'arbre de `ad98a7e` : code 0.
>
> **CI** (relevé du 16/12/2026, `gh api …/commits/<SHA>/check-runs`) : `64b6a83`, jobs R annulés par la poussée suivante (`cancel-in-progress`), d'où l'agrégateur « Tests (R 4.3.3) » en `failure` ; `9e8a6bc`, Contrôles du dépôt, Absence de Java, Documentation `success`, les trois jobs R en cours au relevé ; `ad98a7e`, pas encore lancée. **Aucune CI complète n'a encore abouti sur le code de #572** (dont l'étape nouvelle « Littéraux non ASCII écrits et échappés mêlés ») : celle du commit de ce handoff fait foi, à vérifier en premier.

## 1. Suite prévue

B64, plan décidé au § 1.67 de `docs/feuille-de-route.md` (D1 à D12, M1027 à M1044). Étape (1), #572, **faite** (`a127c65`, `d9614f4`, `64b6a83`). Ordre restant : (2) #579 → (2 bis) #577 → (3) #581 → (4) #573 → (5) #580 ; (8′) note de lecture d'E3.8 pour #570 (M1038, M1043) à tout moment avant la revue finale ; puis (6) `docwriter`, (7) revue finale, (9) consignation de fin.

Première action : vérifier la CI du commit de ce handoff (les quatre jobs, dont « Locales et écritures » avec l'étape de #572) ; si elle est rouge, corriger avant toute autre étape. Ensuite (2) #579 : circuit 3, `coder` (Sonnet) → `audit` (M1028 ; correction d'un commentaire de `R/rapport.R`, `EMPREINTE_CODE` change).

## 2. En cours, et pourquoi

Rien de non commité.

Ce que les commits ne disent pas encore :
- **Décisions du mainteneur du 16/12/2026 non consignées au § 4** (notées seulement au corps de la PR #583) : `R/rapport.R:344` laissé écrit, critère « corrigé » de l'étape (1) levé ; critère « passe sur `c50343b` » lu ainsi : échec sur la reprise de #437, échec à `c50343b` limité à `R/donnees.R:4543` et `:4555` (mélanges réels de `70ecb48`), succès sur l'état final. À consigner par `architect` en **M1045** et **M1046** (prochain numéro libre au § 4 : M1045, *vérifié* à `a48b739`).
- **Remarque cosmétique d'audit, non corrigée** : `tests/controles/litteraux_mixtes.R:38`, ligne d'en-tête de 104 caractères ; à recouper si `coder` repasse sur ce fichier.
- **`actuary` sur #572, Q4** : pas d'issue pour les 17 `stop()` échappés (erreurs de programmation, hors AR4, classe de #405) ; phrase « hors AR4 : les `stop()` d'erreur de programmation ; #405 » à reprendre à la consignation de fin.
- **#577 (2 bis)** : la spécification est l'avis d'`actuary-approfondi` du 16/12/2026, résumé au § 1.67 et dans l'annotation (troisième) du 16/12/2026 de l'ADR 0025. Le texte intégral de l'avis et la lecture de `regulatory-approfondi` n'existent que dans le bloc-notes de cette session (perdu avec le conteneur) : points utiles au codage, *rapportés* de l'avis — mention placée en fin d'en-tête comme la voie B (`textes_export()`, `R/rapport.R:4152-4153`), sélection par un prédicat jumeau de `voie_population_regroupee()` (`R/fermeture.R:2909`), aucune liste littérale des voies dans `R/rapport.R` (ADR 0025, point 1.2.1), T3 (`ATTENDUES` reçoit `table_unique_mention_a = c("R21", "R26")`) et T11 (`SOURCES_DECLAREES`), T7 étendu à la voie A ; +421 octets attendus sur l'export de R21 et R26 (déduits, à remesurer). `coder-approfondi` d'office (circuit 1 réduit, M1040).
- **Bilan du journal** : collé au corps de la PR #583 après l'étape (1) (`--depuis 2026-12-16T15:58:59Z`, heure de création de la branche, *vérifié* par `git reflog`) ; le conteneur a redémarré une fois en cours de session, journal conservé. Une session dans un autre conteneur ne mesure que le sien (M986).
- **Bilan hors branche** du corps de la PR (`--depuis 2026-12-16T15:34:57Z`) : relevé après le point d'étape, la branche ayant été créée après la consultation d'`architect-approfondi` (écart à M688, qui veut la branche créée avant le point d'étape) ; à noter à la consignation de fin.

## 3. En attente du mainteneur

- Rien de bloquant pour la suite du plan.
- Au point d'étape après B64 : décisions Q1, Q4 à Q8 sur les méthodes 2 et 3 et création des issues A et B (`docs/recherche/2026-12-16-positionnement-methodes-2-3-reponses-m371.md`, `ad98a7e`) ; avis de forme d'`architect` (Q9, noms, désaccord avec l'ADR 0002, A9).
- Effort `high` pour `coder-approfondi`, s'il était proposé : demande son accord (D4 ne couvre que l'effort `medium`).

## 4. Renvois

- **PR** : #583 (brouillon ; sept `Closes` : #572, #579, #581, #573, #580, #577, #570 ; lignes d'escalade ; bilan) ; correctifs rapides fusionnés : #584 (#582, fusion `8bc0df0`), #586 (#585).
- **Feuille de route** : § 1.67 (plan, D1 à D12, critères), § 4 M1021 à M1044.
- **ADR** : 0025, annotation (troisième) du 16/12/2026.
- **Issues créées dans la session** : #576 à #582 (P1 à P7 de B63), #585 ; commentaires : #566, #572, #533 (https://github.com/Gerard-Garey/outil_tables/issues/533#issuecomment-7782584479).
- **Commits de la session** :

  | Objet | Commit |
  |---|---|
  | Point d'étape après B63, plan proposé | `786b361` |
  | Plan décidé (M1027 à M1037) | `e001051` |
  | Fusion de `main` (#584) | `ae04133` |
  | #570, #577, #585 (M1038 à M1044) ; ADR 0025 | `a48b739` |
  | #572 : `moteur:`, `tests:`, `repo:` | `a127c65`, `d9614f4`, `64b6a83` |
  | Fusion de `main` (#586) | `9e8a6bc` |
  | Rapport du rang 14 sous `docs/recherche/` | `ad98a7e` |

## 5. Skills, agents et workflows suggérés

- (2) #579 : `coder` → `audit` (léger, sur copie `git archive`).
- (2 bis) #577 : `coder-approfondi` d'office → `audit` → `regulatory` (lecture du diff, T11) → visa d'`actuary` (M1041).
- (3) #581, (5) #580 : `coder` → `audit` ; (4) #573 : `coder-approfondi` (D4 (a), M1030) → `audit`.
- (8′) #570 : note rédigée par la session dans `docs/exigences.md` près d'E3.8, lue par `regulatory` puis `actuary`.
- Consignation de M1045, M1046 : `architect` (routine), au plus tard à la consignation de fin (`architect-approfondi`, M974).
- Avant la sortie du brouillon : `bash .claude/outils/controle_escalades.sh 583` (code 0 au 16/12/2026) et `controle_bilan_journal.sh 583`.
- Fable : 0/3 pour B64 (M1037).
