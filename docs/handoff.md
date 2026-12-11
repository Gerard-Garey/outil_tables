# Handoff — claude/marge (11/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `758bc48` (parent de ce commit), égale à `origin/claude/marge` ; PR brouillon #537.
>
> **Batteries** sur l'arbre de `758bc48`, sous `LC_ALL=C.UTF-8`, mesurées par la session :
> - unitaires : 7022 tests, 0 échec ;
> - reproductibilité : 864 tests, 0 échec, 12 échecs attendus (#530) ;
> - concordance `--strict` : 850 tests, 0 échec, 23 échecs attendus (#530).
>
> Sur la copie d'`audit` : `graphe_modules.R`, `identite_batteries.R` et `locale_c.R` OK.
>
> **CI** : celle de `9a76c00` et de `758bc48` était en file (`queued`) à la rédaction. La poussée du handoff l'annule ; c'est la CI du commit du handoff qui fait foi.

## 1. Suite prévue

B59 : étapes (0) et (0′) faites, étape (1) faite (#530, `9a76c00`). Prochaine action : **vérifier la CI verte sur le commit du handoff**, puis lancer l'étape (3), **#529**, avec `coder-approfondi` (circuit 1, d'office). Ensuite :
- l'étape (4), #485, après la décision du § 3 ci-dessous ;
- l'étape (A) : `audit` en effort `high` sur la structure des éléments nouveaux ;
- l'étape (R) : R25 à R27 créées et douze références régénérées sur la CI, après visa ;
- les étapes (5) à (7).

Le plan est au § 1.62 de `docs/feuille-de-route.md` ; la forme, dans l'ADR 0024.

## 2. En cours, et pourquoi

Rien de non commité. Points qui ne figurent nulle part ailleurs :

- **Mineurs de l'audit léger de #530, non corrigés** (verdict conforme ; décision de la session de ne pas reprendre `coder-approfondi` pour eux) :
  - (m1) l'aller-retour sous `LC_ALL=C` d'un plan à marge n'est pas couvert par les batteries (`tests/unitaires/test_marge.R:525`). `audit` l'a mesuré hors batterie : comportement correct. R25 et R26, créées à (R), le couvriront par `locale_c.R`.
  - (m2) la branche « marge neutre » de l'invariant (m-viii) n'a pas de témoin (`test_marge.R:321` ; contrôle à `R/construire_table.R:2103`). `audit` l'a mesurée : le code lève bien l'erreur. Le témoin est à ajouter au prochain passage de `coder-approfondi` sur le module.
- **Test de citation de l'avertissement** : `pdftotext` n'est pas en CI, donc le test M16 compare la citation à une transcription écrite dans le test. `audit` a vérifié cette transcription contre l'extrait versé. `coder-approfondi` propose un relevé figé sous `tests/contre_verification/`, produit hors CI (ADR 0002, cinquième annotation). Issue non rédigée.
- **TeX Live** a été installé dans ce conteneur pour recompiler le PDF (`758bc48`). Une nouvelle session devra le réinstaller avant tout commit qui touche le `.tex` (paquets : `docs/latex/CONVENTIONS.md`, § 6).
- Sauvegardes hors dépôt, devenues inutiles : `/tmp/claude-0/s/350259135538/scratchpad/wip_530.*`.

## 3. En attente du mainteneur

- **Contradiction entre deux ADR acceptés, à trancher avant #485 (étape (4))** : sous la voie « population regroupée », l'ADR 0024 (point 7.2, écart (viii)) rend `effet_structure` requis avec la seule valeur `aucune`. L'ADR 0022 (point 2.6 (b)) avait écarté cette forme pour `grandeur`, en tant que paramètre sans effet. L'ADR 0024 ne cite pas l'ADR 0022 parmi les ADR qu'il rouvre. Signalé par `architect` (`b8a57f3`, annotation de l'ADR 0022). Options : annoter l'ADR 0024 pour rouvrir explicitement le point 2.6 (b), ou rendre `effet_structure` non requis sous la population regroupée.
- **Questions de `coder-approfondi` et d'`audit` sur #530** (à porter à `actuary` puis `regulatory`) :
  - visa des textes rédigés sans source : mentions `marge_echelle_qx`, `marge_echelle_intensite`, `marge_r1`, `table_apres_marge`, `coherence_marge` ; `SORTIES_TABLE_APRES_MARGE`, `REGLES_MARGE` ; lignes `facteur`, `qx_avant`, `qx_apres` de `STATUTS_MARGE` ; messages des neuf refus et de `marge_qx_arrondi_un` ;
  - `STATUTS_MARGE`, lignes `facteurs_esperances_ecarts` et `convention_r1` : reprises mot pour mot de l'étape `comparaison` (« hérite du statut des q_x (estimation…) »), mal adaptées aux q après marge ;
  - sous une marge non neutre appliquée à une table unique, `x$table$sorties` perd la description de la combinaison (`SORTIES_TABLE_UNIQUE`) ;
  - rendu `%.15g` des facteurs dans l'avertissement ; placement des statuts dans `resultat` seul (points 5.1 et 5.2 de l'ADR).
- **Issue à rédiger** : relevé figé de la couche texte des extraits du JOUE pour le test de citation (§ 2).

## 4. Renvois

- **PR #537** : corps (avancement, escalades) ; commentaire 7630748587 (bilan du journal, `controle_bilan_journal.sh 537` au statut 0).
- **Commits de la session** : `aa3ca5f` (point d'étape), `94f1ff3` (décisions (0′)), `00475c7` et `0f1a0d4` (ADR 0024 proposé puis mis en forme), `895fd2c` (acceptation), `7bf5497` (extraits du JOUE), `b8a57f3` (annotations), `9a76c00` (#530), `758bc48` (`docs:` minimal).
- **Feuille de route** : § 1.62 ; § 4, M903 à M927, prochain numéro libre **M928**. Le § 1.62 ne décrit pas encore les commits `9a76c00` et `758bc48` : à consigner par `architect` au prochain avancement.
- **Décisions** :
  - ADR 0024 accepté (M923) ;
  - annotations des ADR 0007, 0012, 0015, 0020, 0022, 0023 ; reste l'ADR 0009, à l'étape (R) ;
  - E2.16 amendée (M921).
- **Commentaires d'issues** :
  - spécifications d'`actuary-approfondi` : 7625841567 (#530), 7625842360 (#531), 7625843146 (#529), 7625843914 (#485) ;
  - lectures de `regulatory-approfondi` : 7625841973, 7625843526, 7625844362 ;
  - arbitrage avec Fable : 7626722408 ;
  - examen de l'ADR 0024 : rapporté au point 17 de l'ADR.
- **Issues** :
  - périmètre : #530, #529, #485 (`Closes`, un par ligne) ;
  - #531 sortie vers `claude/bootstrap` (M912) ;
  - créées : #532 à #536 (E1 à E3, L1, L2) et #538 à #541 (B1, B2, B3, G).

## 5. Skills, agents et workflows suggérés

- `architect` (fiche de base) : consignation de `9a76c00` et `758bc48` au § 1.62.
- `coder-approfondi` (circuit 1, d'office) pour #529, puis #485 ; `audit` léger après chacune.
- `actuary-approfondi` : visa des textes de #530 (§ 3), et plan des références à (R).
- `regulatory` : contrôle de conformité des textes de #530 et de la mention de #529, à l'étape (5).
- Fable : 2/3 consommés pour B59 ; une seule consultation reste sans nouvel accord.
