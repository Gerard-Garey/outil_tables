# Handoff — claude/positionnement-suites (18/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `ec0db8d` (dernier commit avant celui-ci).
>
> **Batteries** (arbre identique à `ec0db8d`, R 4.3.3, hôte de la session ; *vérifié* : `diff` de l'arbre contre le patch audité) :
> - unitaires : 7593 tests, 0 échec, sous C et sous C.UTF-8 (`coder-approfondi`, puis `audit` sur une copie) ;
> - reproductibilité : 1003 tests, 4 échecs attendus (R10, R13, R28, R29 ; transitions #592, #593, #597) ;
> - concordance `--strict` : 848 tests, 5 échecs attendus (entrées en attente de `docwriter`, `tests/concordance_attente.csv`) ; mesurée par la session.
>
> **CI** : `d58fb37` et `bb17e18` ont leurs sept contrôles en `success`. `572b81a` et `4d99219` n'ont pas de CI (annulée par la poussée suivante). `ec0db8d` était en file au relevé. La CI qui fait foi est celle du présent commit.

## 1. Suite prévue

B66 n'est **pas terminée**. Le mainteneur a demandé de terminer #592 puis d'écrire ce handoff. Les étapes (0) à (3) sont faites. Il reste, dans l'ordre du § 1.69 de `docs/feuille-de-route.md` (H7, M1093) :

1. **(R1)** régénération de R10, R13, R28 et R29 sur la CI : workflow `.github/workflows/references.yml`, plans `R10,R13,R28,R29`, motif `#597, #593, #592`. Visas déjà obtenus :
   - R28, table finale : visa du mainteneur du 18/12/2026, sur le tableau du commit `4d99219` ;
   - structure et chaînes de R10, R13, R28 et R29 : `actuary-approfondi`.

   Ensuite, retirer les transitions `transition_597()`, `apres_593()` et `transition_592()` de `tests/test_reproductibilite.R`, avec les échecs attendus. Commit de référence par la session seule ; plateforme consignée dans le message.
2. **(4-0)** script de mesure de #591 sous `tests/mesures/` (protocole `a4.R` de la spécification), puis **(4a)/(4b)** #591 (`coder-approfondi`, circuit 1).
   - Le diff porte sur `lisser_poisson()` (`R/lissage.R`, vers les lignes 634, 637 et 650), qui doit utiliser `hausse_relative()` et `seuil_decrement()`, présentes dans `R/outils.R` depuis `572b81a`. Il porte aussi sur le texte `hypothese`, qui doit cesser de dire « reprise du code de WH 2.0.0 ».
   - **R16 change** : table finale ≤ 1,18e-6 en relatif, validation hors tolérance, verdicts identiques ; mesure de la spécification. Visa du mainteneur à demander sur le tableau mesuré, dont le principe est accepté (M1094).
   - R17 ne change qu'en chaîne.
3. **(R2)** régénération de R16 et R17.
4. **(5)** `docwriter`, passage unique, une consultation et un commit `docs:` par issue : #597, #593, #592, #591, #598. La surface d'impact est dans le message de chaque commit `moteur:`. Pour #598 : P11 ; la note II1291-11 v1.4 est citée par lien (`docs/sources/README.md:90`). `regulatory` relit les citations. Retirer les entrées en attente de `tests/concordance_attente.csv`.
5. **(6)** validation d'`actuary`, **(7)** revue finale complète (`audit` en `effort: "high"`, plus `/code-review`), consignation de fin (`architect`), **(8)** handoff de fin, contrôles, sortie du brouillon.

Première action : lancer (R1) (`gh api -X POST repos/Gerard-Garey/outil_tables/actions/workflows/references.yml/dispatches` avec les entrées du workflow ; lire ses entrées avant).

## 2. En cours, et pourquoi

Rien de non commité. Ce que les commits ne disent pas :

- **Mesures hors dépôt, perdues avec le conteneur.** La spécification (0″) et ses 22 scripts sont versés en commentaires de la PR #596 (7841846299, 7841846629), ainsi que l'avis de forme (7842115813). Les autres scripts (`c1c/`, `audit*/`, `b593/`, `t592/`, `actscripts/`) étaient dans le bloc-notes. Leurs résultats sont dans les messages des commits.
- **Écarts de plateforme de l'hôte.** Avec le code inchangé de `28c29a7`, R4, R5, R12 et R26 s'écartent déjà de leurs références au dernier bit, sous tolérance (mesure de la session). Les tableaux avant / après se mesurent donc entre deux installations sur le même hôte, jamais contre les références commitées (H0).
- **Témoins sensibles aux arrondis.** En (1c), des témoins qui affirmaient le passage emprunté par le solveur ont été retirés (audit, constat majeur). Seules les issues stables sous ±2 ulp de l'exposition sont affirmées.
  - Jeu 2381 : critère H9 amendé, refus `demi_pas` ou optimum confirmé par BFGS (commentaire 7846382306 de #597).
  - La colonne `algorithme` peut dépendre des arrondis quand Fisher est à la limite de l'échec. C'est dit dans son statut ; sans effet sur R28 et R29, qui convergent largement par Fisher.
- **Écart de forme au plan.** La reprise de (1c) écrit J = D (dμ/dη / μ)² − … dans le second passage seulement, ce qui lève le refus du témoin à 14 âges (avis d'`actuary-approfondi`). La règle « arrêt seulement après un pas de Newton » n'a plus de témoin naturel : son témoin est une dérivée seconde substituée.
- **Témoin facultatif non écrit** : branche « J finie mais non définie positive » du second passage (avis d'`actuary-approfondi`), à signaler à la revue finale.
- **Remarque de forme non tranchée** : dans le message `qx_arrondi_un` sous brass, « Chaque valeur citée » couvre à la lettre les valeurs égales à 0 de la même ligne (audit de la reprise de #593). À porter à `actuary` en (6).
- **Numéro M** : le visa de R28 accordé le 18/12/2026 n'a pas encore de numéro M (prochain libre : M1095, § 4). À consigner en (7), avec la création éventuelle de l'issue de Q2.

## 3. En attente du mainteneur

- **Issue proposée, non créée** : convergence de l'algorithme de Fisher loin de l'optimum sur les segments à très forte déviance (Q2 de (1c), défaut antérieur à la branche, hors périmètre, sans effet sur R1 à R29). Corps complet dans le commentaire 7845480517 de la PR #596.
- **Visa de R16** (#591), au commit (4a), sur le tableau mesuré.
- **Classement de #591** en « Rep » au § 2 de la feuille de route : proposé par `architect`, non examiné par `actuary`.

## 4. Renvois

- **PR** : #596 (brouillon). **Issues** : #597, #593, #592, #591, #598 (`Closes`) ; #599 (hors plan) ; #594 amendée, #533 fermée ; commentaire de fin sur #5.
- **Décisions** : M1079 à M1094 (`docs/feuille-de-route.md`, § 4) ; § 1.69 (plan, avis (0″), corrections H0).
- **Commentaires de la PR #596** :
  - spécification : 7841846299 ;
  - scripts : 7841846629 ;
  - avis de forme : 7842115813 ;
  - issue proposée Q2 : 7845480517.
- **Critères amendés** : #597 (7842254212, 7846382306), #593 (7842254565), #592 (7842254884), #591 (7842255226), #598 (7842255572, 7841345924).
- **Commits de cette session** :

  | Objet | Commit |
  |---|---|
  | Point d'étape après B65 | `28c29a7` |
  | Consignations (0′), (0″) | `fd115ea`, `46e5e61` |
  | #597 (1a)/(1b) | `c3c1516`, `00d57c3` |
  | #597 (1c)/(1d) | `572b81a`, `d58fb37` |
  | #593 (2a)/(2b), visa R28 | `4d99219`, `bb17e18` |
  | #592 (3a)/(3b) | `334b8fe`, `ec0db8d` |

- **Bilan du journal** : `--depuis 2026-12-18T12:50:02Z`, collé au corps de la PR. `controle_bilan_journal.sh 596` et `controle_escalades.sh 596` sont au statut 0.
- **Handoff précédent** : `edd4d2b` (fin de B65).

## 5. Skills, agents et workflows suggérés

- (R1), (R2) : la session seule, workflow `references.yml` sur la CI (jamais d'agent).
- #591 : `coder-approfondi` d'office (circuit 1), puis `audit` (léger), `actuary-approfondi` sur les textes.
- (5) : `docwriter` (une consultation par issue), `regulatory` pour les citations de #598, `actuary` pour la validation du diff de la documentation.
- (7) : `audit` en `effort: "high"`, `/code-review`, puis `architect` pour la consignation de fin.
- Fable : 0/3 pour B66.
