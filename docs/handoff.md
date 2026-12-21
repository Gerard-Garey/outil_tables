# Handoff — claude/stocks-suites (21/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `d6f0525` (point d'étape, dernier commit avant celui-ci ; seul `docs/feuille-de-route.md` diffère de `main`, `4f2f61d`). CI **verte sur `d6f0525`**, sept contrôles en `success` ; batteries lues dans les journaux de ses deux jobs « Batteries » (R 4.3.3) : unitaires 7662/0 dans les deux, reproductibilité 999/0 et 1000/0, concordance `--strict` 848/0. Sur l'hôte de la session, seule la concordance a été menée à terme (848/0, C.UTF-8). L'écart entre 7662 et les 7690 tests unitaires du handoff précédent, mesurés sur un hôte de session, n'a pas été expliqué. La poussée du présent handoff lance une nouvelle CI, non relevée ici.

## 1. Suite prévue

B70 est ouverte (PR brouillon #619) et l'étape (0) est faite. Plan décidé : `docs/feuille-de-route.md`, § 1.73.

Première action : **étape (0′)**, `actuary-approfondi` spécifie #190 et rend ses avis sur #212 et #216 (questions Q1 à Q23, constats S-1 à S-8 du § 1.73) ; spécification versée en commentaire des issues. Ensuite **P1** : arrêt, et questions au mainteneur sur les sept points listés au § 1.73. Puis (0″), avis de forme et annotations d'ADR par `architect-approfondi`. **Aucun code avant (0″).**

Au commit de (0″), reporter le numéro **#619** aux § 1, § 1.73 et § 2 de la feuille de route, qui disent encore « PR brouillon ouverte à ce commit ».

## 2. En cours, et pourquoi

Rien de non commité. (0′) n'a pas été lancée : le mainteneur a demandé de finir la tâche en cours, puis le handoff.

**Ce que les commits ne disent pas.**
- Les rapports intégraux du plan (Opus) et de sa revue (Fable), avec leurs scripts (prototypes F1 et F2, 60 graines), étaient au bloc-notes de la session et **disparaissent avec le conteneur**. L'essentiel est au § 1.73 ; pour refaire les mesures : `simuler` en mode `uniforme_multi`, 20 000 têtes, graines 700001 à 700060, grille annuelle, stocks obtenus par la fonction interne `projeter_stocks()` (la forme stocks est refusée sous ce mode).
- La préférence pour F2 est un avis de forme d'architecte. Ne pas la présenter à `actuary` comme une décision : #190 demande F1 dans son premier point « À faire », et la simulation ne départage pas les règles sur le fond.
- Ce conteneur n'a qu'un cœur : lancer les batteries l'une après l'autre, ou lire celles de la CI. Le serveur MCP GitHub est resté injoignable (hôte refusé par le réseau) : tout est passé par `gh api` (REST).

## 3. En attente du mainteneur

- Rien pour lancer (0′). M1152 à M1157 sont décidées ; prochain numéro libre M1158.
- Après (0′), les sept arbitrages de P1 (§ 1.73).

## 4. Renvois

- **PR #619** (brouillon) : #190, #216, #212 ; corps avec les deux bilans du journal (hors branche ; branche, `--depuis 2026-12-21T22:55:40Z`) ; `controle_bilan_journal.sh 619` et `controle_escalades.sh 619` au statut 0.
- **Commit** : point d'étape `d6f0525`. **B69** : PR #615, fusion `4f2f61d` ; #612, #422, #613 et #327 fermées.
- **#192** (après la v1, M1152) : commentaire 7929688421, obstacles propres au contrefactuel (M1157).
- **#616, #617, #618, #435** : `claude/controles-citations-suites` (M1154), branche non créée.
- **Handoff précédent** : fin de B69, `76fd27d`.

## 5. Skills, agents et workflows suggérés

- (0′) : `actuary-approfondi`. (0″) : `architect-approfondi`, jugement d'office (contrats partagés).
- Code de #190 et #212 (circuit 1) : `coder-approfondi` d'office ; #216 (circuit 3) : `coder`.
- Fable : 1/3 pour B70 (M1155).
