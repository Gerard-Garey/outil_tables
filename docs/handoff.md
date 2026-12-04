# Handoff — B47 `claude/fermeture-textes` (03/12/2026, fin de branche)

Passation rédigée en fin de branche, à l'étape (9), sur la demande du mainteneur « Lis le handoff puis termine la branche ». Elle suit la règle du handoff en fichier (`CLAUDE.md`, « Git et GitHub » ; M677) et remplace le handoff de `3cb1f2a`.

## État

- **Branche de travail** : `claude/fermeture-textes` (B47), PR **#442**. La tête est le commit qui porte ce fichier.
- **Plan** (D8 (a), M683 ; `docs/feuille-de-route.md`, § 1.50) : #440, #443, #445, #439, #447. **Tout est fait**, de (0) à (9).
- **Sortie du brouillon** : faite le 03/12/2026. La PR #442 est ouverte, hors brouillon, après une CI verte sur `9d74592` (quatre jobs `success`). Le corps de la PR est à jour : avancement, résultats, escalades, bilan du journal, cases de contrôle cochées.
- **Prochaine étape** : fusion par le mainteneur, par commit de fusion (ni squash ni rebase). Après la fusion, vérifier que #440, #443, #445, #439 et #447 sont fermées. Une fois `main` fusionnée, ce handoff devient celui de `main`.
- **Prochain numéro de décision libre** : **M686**. La session n'a ouvert aucun numéro.
- **Consignation de fin** : `9a29cb0`, rédigée par `architect` (§ 1.50, § 2, § 3, § 5 ; ADR 0020 annoté le 03/12/2026). Elle cite `20185d8` comme tête ; le PDF de la CI a été commité ensuite, en `dfdc1b0`.

## Commits de la session (03/12/2026, après `3cb1f2a`)

| Étape | Commit | Objet |
|---|---|---|
| (3) #445 | `1f81585` | Message du cas (a) du refus K2 (ni J ni I) ; T53 par injection et par le chemin réel |
| (R) | `0e92d65` | R18 à R20 régénérées sur la CI (exécution 47143128291, sur `1f81585`) ; transitions #440 et #443 closes |
| (4) #439 | `5303b0d` | FR9 : minimalité de l'âge de troncature T |
| (5) #447 | `9a22693` | Graine 22011201 : réemploi par R20 et T79 consigné |
| (6) `docwriter` | `caef321` (#440), `d277884` + `38b1dff` (#443), `98ddd1e` (#445), `a11cca8` (#439) | #447 sans objet |
| (7) réserves d'`actuary` et de `regulatory` | `cc93831` (#440), `a81ab2b` (#445), `58cc8e0` (#439), `44af523` (#443, m1) | — |
| (8) constats de la revue finale | `6725a7d` (C1, C2, commentaires), `20185d8` (C3, R4) | — |
| PDF | `dfdc1b0` | Artefact du job « Documentation » de l'exécution 47186892456 |
| (9) | `9a29cb0` | Consignation de fin |

## Résultats

- **(R)** : visa d'`actuary` du 03/12/2026. Huit grandeurs textuelles changent (R18 : 3, R19 : 4, R20 : 1). Aucune table finale ni aucun verdict ne change. R1 à R17 sont identiques au bit près. Le tableau avant / après est au message de `0e92d65`.
- **Batteries à la tête**, sous `C.UTF-8`, mesurées par `audit` sur copie : unitaires 6206, reproductibilité 774, concordance 689. Aucun échec, aucun échec attendu.
  - Sous la locale POSIX, la reproductibilité compte 773 : le test T1 « chaînes non marquées » est gardé par `l10n_info()`. C'est attendu (#409).
  - Le décompte de la reproductibilité est passé de 777 à 774 avec la clôture des transitions : ce sont les trois tests « seul écart », l. 820.
- **`EMPREINTE_CODE`** à la tête : `4be386ed5fd87ec769ad1c5109af6537`. Elle change depuis `1f81585` par les seuls commentaires de `6725a7d`. L'ancienne valeur `3f9066ec…` reste dans la ligne d'en-tête `# fiche$empreintes/code` de R18 à R20, qui n'est pas comparée.
- **CI** :
  - `5303b0d` : quatre jobs `success` ;
  - `20185d8` : « Documentation », « Contrôles du dépôt » et « Absence de Java » `success`, « Tests » annulé par la poussée suivante ;
  - `9d74592` : quatre jobs `success`, dont « Tests (R 4.3.3) ».
  - La CI du commit qui porte ce fichier est à constater avant la fusion : il ne change que `docs/handoff.md`.

## Revues

- **(7)** :
  - `actuary` : validé avec réserves (R1 à R4), corrigées et relues ;
  - `regulatory` : conforme, constat mineur m1 corrigé.
- **(8)** :
  - `audit`, effort `high` : conforme avec réserves (C1 à C3), corrigées ; audit léger des corrections conforme ;
  - `/code-review` : quatre nits. Deux sont versés à l'issue proposée B, un est C1/C2, le dernier est le handoff, réécrit ici ;
  - `regulatory` : conforme.
- **Avis d'`actuary` sans décision du mainteneur** :
  - `doc_outil_tables.tex`, l. 22172 (Breslow et Day) : « forme de Wald linéarisée » est remplacé par la forme quadratique (7.16). La formule n'a pas été relue sur l'image : l'hôte de l'IARC est refusé par le proxy. Elle repose sur la lecture consignée en #218 ;
  - T28 et T51 : rien à changer.

## Points ouverts pour le mainteneur

1. **Fusion de la PR #442** (hors brouillon, CI verte).
2. **Issues proposées, non créées** : texte complet au § 3 de la feuille de route et dans les comptes rendus de la session.
   - **A** (`actuary`) : réserve de surdispersion des intervalles de K2 (`STATUTS_KANNISTO_K2`), à aligner sur la mention d'indépendance (unité contrat). L'hétérogénéité seule ne sur-disperse pas le comptage. À la même occasion, revoir « exactement de Poisson » dans « Ce que le jugement n'établit pas ».
   - **B** (`actuary`, nits de `/code-review`) : refus K2.
     - Le cas (a) devrait rappeler que le maximum peut ne pas exister.
     - `details$iterations` manque.
     - Au cas (b), « pas un maximum local strict » est trop fort.
   - **C** (`actuary`, `audit`, `coder`) : les commentaires de R20 (`tests/reference/outils_reference.R:1092-1095`) et de T79 (`tests/test_reproductibilite.R:2238-2241`) attribuent à tort « même graine » au § 9 de la spécification de #433.
   - **D** (`audit`) : les décomptes cités dans le commentaire de `.github/workflows/ci.yml:182-183` sont périmés.
3. **Réemploi de la graine 22011201 par R20** : `actuary` l'a admis a posteriori le 03/12/2026. Pour R18 et R19, la décision était du mainteneur (M655, M659). Une confirmation du mainteneur est possible, par souci d'uniformité.
4. **Encore ouverts, des passations antérieures** :
   - #438 ;
   - contre-vérification ELT de Denuit-Goderniaux (commentaire sur #5) ;
   - préparation de #450 ;
   - la branche cloud `ccr-6c3f0ecb-owy4wf` reste sur `origin`, à supprimer par le mainteneur.

## Escalades, relances et arrêts (session du 03/12/2026, après `3cb1f2a`)

- **Relance ciblée d'`actuary`** : la validation (7) s'est arrêtée à sa limite de 40 tours sans rapport ; elle a été reprise par message.
- **Circuit 3 sans le workflow `circuit-technique`** : `coder` (Sonnet), puis `audit`, pour #445, #439, #447 et les corrections. Il y a eu une reprise de `coder` pour #445 (test par le chemin réel, condition du visa d'`actuary`) et une pour #447 (textes de la décision fixés par `actuary`).
- **`coder-approfondi`** : aucun emploi dans cette session. **Fable** : 0/3.
- **Incident** : `coder` a créé `/copie`, `/d1`, `/dossier` et `/fermeture_orig.R` à la racine du conteneur. C'est hors du dépôt, sans effet ; la suppression a été refusée par le garde-fou.

## Bilan du journal

`bash .claude/outils/bilan_journal.sh --depuis 2026-12-03T10:27:00Z` (depuis l'ouverture de B47 ; relevé avant la consignation) :

```
agent                    modele(s) servi(s)               n reprises  appels    ctx moyen      ctx max duree moy
actuary                  claude-opus-5-5                  8        0     115        58125       135504      244s
actuary-approfondi       claude-opus-5-5                  1        1      52       204222       204222      743s
architect-approfondi     claude-opus-5-5                  1        3     105       291751       291751     5398s
audit                    claude-opus-5-5                  8        0     276        81861       185423      830s
coder                    claude-sonnet-5-5                5        3     133        69354        77448     2543s
coder-approfondi         claude-opus-5-5                  2        1     201       221862       258172     3318s
docwriter                claude-opus-5-5                  6        1     197        81238       197759      586s
general-purpose          claude-opus-5-5                  1        0      57       215790       215790     1120s
regulatory               claude-opus-5-5                  3        0      89        93050       117173      337s
regulatory-approfondi    claude-opus-5-5                  1        1      82       221502       221502      844s
```

## Repères

- Commits : auteur `Claude <noreply@anthropic.com>`.
- Le `main` local de la session est en retard (`589981d`) ; `origin/main` est à `22c7db4`. Pour comparer, utiliser `origin/main...HEAD`.
