# Handoff — claude/positionnement-brass-glm (17/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `f62c56e` (dernier commit avant celui-ci).
>
> **Batteries** sur l'arbre de `f62c56e` (`git archive`), `LC_ALL=C.UTF-8`, R 4.3.3 : unitaires 7561 tests, 0 échec ; reproductibilité 955, 0 échec ; concordance `--strict` 895, 0 échec, **21 échecs attendus** (15 de #588, 6 de #589 : entrées de catalogue en attente du passage de `docwriter`, `tests/concordance_attente.csv`) ; code 0 pour les trois.
>
> **CI** (relevé du 17/12/2026, `gh api …/commits/<SHA>/check-runs`) : `294f905` (#588) : sept contrôles `success`. `f62c56e` : six terminés `success`, « Batteries (R 4.3.3, C.UTF-8) » `in_progress` au relevé ; la poussée du présent handoff l'annule, la CI qui fait foi est celle de ce commit.

## 1. Suite prévue

B65 (PR brouillon #587) : #588 (méthode 2, Brass, et socle) et #589 (méthode 3, `glm_reference`) sont **commitées**, auditées et validées sur le fond. Restent, dans l'ordre du plan (§ 1.68 de `docs/feuille-de-route.md`) :

1. **Consignation par `architect`** (fiche de routine) de **M1067** : acceptation des points P1 à P8 de l'avis de forme (0″) par le mainteneur, le 17/12/2026 (*rapporté* au corps de la PR #587, non encore au § 4) ; noter au § 1.68 l'avancement des étapes (1) et (2) et les réserves ci-dessous. Prochain numéro libre : M1067.
2. **(S)** constats de simulation hors CI, `tests/mesures/constat_positionnement_*.R`, et **(C)** contre-vérification `MortalityLaws` hors CI (R ≥ 4.5.0, donc poste du mainteneur ou report ; M1059). Spécification de (S) pour la méthode 3 : avis d'`actuary-approfondi` (rapporté au corps de la PR #587) — trois niveaux ≈ 400, 4 000, 40 000 décès sur la construction TD 88-90 ; lois H0 (méthode 1) et H1 (μ/μ̃ variant d'au moins 30 %) ; R ≥ 1 000 ; biais, sd contre erreurs types, couverture de Wald aux âges 35, 60, 85 et aux bornes, niveau et puissance du rapport de vraisemblance, CV de q̂ ; erreur Monte-Carlo à part. Pour la méthode 2 : biais, couverture, maximum de vraisemblance contre L1 (#588, critère 6).
3. **(R)** références R28 et R29 : plan à ajouter à `tests/reference/produire_references.R`, **visa du mainteneur** (M1060), régénération sur la CI seule par la session.
4. **(4)** `docwriter`, une consultation par issue (#588 puis #589), un commit `docs:` par issue ; surface d'impact dans les comptes rendus de `coder-approfondi` (résumée aux messages des commits `6daab78` et `84f3470`) ; il retire les 21 lignes de `tests/concordance_attente.csv`.
5. **(5)** revue finale complète (règle 10), **(6)** consignation de fin (`architect-approfondi` ; ADR 0015 annoté), **(7)** handoff de fin.

Première action : la consignation de M1067 (point 1), puis demander au mainteneur l'ordre entre (S), (C) et (R).

## 2. En cours, et pourquoi

Rien de non commité.

Ce que les commits ne disent pas :
- **Réserves mineures non corrigées** (listées au corps de la PR #587) : #588 — n4 (refus `demi_pas` quand une cellule exposée a η̂ < −709,78 alors que l'estimateur existe), Q-b (seuil d'acceptation sans terme +0,1), c1 (phrase finale de l'avertissement `qx_arrondi_un` muette sur les zéros) ; #589 — m3 (commentaire de décompte de `tests/unitaires/test_vocabulaire_rapport.R:184` : « dont une » au lieu de « dont deux »), rang QR pris sur le plan brut (seuil dépendant de l'origine de l'âge ; 0 cas trompeur sur 3000 tirages, `audit`). À corriger dans un commit de suite revu sur son diff, ou à proposer en issue à la consignation de fin.
- **Note II1291-12 v1.7** (SHA-256 `93537ddb…6dce`) : vérifiée sur le PDF par `actuary-approfondi` (§ 3.2 p. 5/13, § 3.3 p. 6-7/13), citée par deux constantes du package, **non versée** sous `docs/sources/` (ADR 0018).
- **Tomas et Planchet** : deux références discordantes dans les rapports de recherche (EAJ 2014, doi:10.1007/s13385-014-0095-y ; IME 63 (2015) 169-190), aucune lue ; `docwriter` doit citer les deux, « non lu ».
- Fichiers de travail des agents sous le bloc-notes de la session (`/tmp/claude-0/s/678899587586/scratchpad/`) : perdus avec le conteneur ; les chiffres cités ci-dessus sont *rapportés* par les agents.

## 3. En attente du mainteneur

- **Option (b) d'`actuary-approfondi`** (#588) : probabilité de Brass par `-expm1(-inverse(eta))` (cohérence avec q = 1 − e^{−μ} ; change une grandeur calculée dans les cas extrêmes) : issue ou non.
- **Issue proposée, non rédigée** (`actuary-approfondi`, #588) : avertir ou restituer l'étendue des âges exposés quand la table positionnée est produite à des âges de la plage sans cellule retenue (extrapolation de la relation de Brass ou du GLM).
- Versement de la note II1291-12 v1.7 sous `docs/sources/`.
- Ordre de (S), (C) et (R) ; poste pour (C) (R ≥ 4.5.0).
- Visa des références R28 et R29 (M1060), à l'étape (R).

## 4. Renvois

- **PR** : #587 (brouillon ; corps à jour : `Closes #588`, `Closes #589`, escalades et réserves, bilan du journal du 17/12/2026 ; `controle_bilan_journal.sh 587` et `controle_escalades.sh 587` au statut 0 le 17/12/2026).
- **Feuille de route** : § 1.68 (plan, avis (0″) G1 à G9, P1 à P8) ; § 4 jusqu'à M1066.
- **ADR** : 0002 (sixième annotation, A17 à A19, `f358957`) ; `docs/agents/routage.md` § 7 aligné sur M1064 (`0e74425`).
- **Issues** : #588, #589 (critère 3 de #588 amendé par commentaire) ; #590 (hors plan, `claude/constantes-utf8`) ; #5 (commentaire, sans `Closes`).
- **Commits de cette session (17/12/2026)** :

  | Objet | Commit |
  |---|---|
  | Point d'étape après B64 | `1923773` |
  | Consignation (0′), M1048 à M1066 ; ADR 0002 ; routage § 7 | `05ef339`, `f358957`, `0e74425` |
  | Avis de forme (0″) | `d2b1465` |
  | #588 : `moteur:` ; `tests:` | `6daab78` ; `294f905` |
  | #589 : `moteur:` ; `tests:` | `84f3470` ; `f62c56e` |

- **Handoff précédent** : `c53807b` (fin de B64 ; `git log -p -- docs/handoff.md`).

## 5. Skills, agents et workflows suggérés

- **Consignation de M1067** : `architect` (fiche de routine) ; les deux consultations `architect` de cette session ont atteint leur limite de tours (relance ciblée à chaque fois) : brief court et ciblé.
- **(S)** : `coder-approfondi` pour les scripts, `actuary-approfondi` pour le statut de constat de simulation ; **(R)** : session principale, workflow de régénération sur la CI, après visa.
- **(4)** : `docwriter`, puis validation du diff de la documentation par `actuary-approfondi` (règle 9).
- **(5)** : `audit` effort `high` et `/code-review` (règle 10), mesures sur `git archive`.
- **Fable** : 0/3 pour B65 (M1065).
