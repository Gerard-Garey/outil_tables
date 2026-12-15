# Handoff — claude/marge-textes-suites (15/12/2026, fin de branche, avant la sortie du brouillon)

> *Rédigé par la session principale (IA).* État mesuré : tête `ae831d8` (parent de ce commit).
>
> **Batteries** (sous `LC_ALL=C.UTF-8`, sauf mention) :
>
> | Batterie | Tests | Échecs | Mesure |
> |---|---|---|---|
> | Unitaires | 7371 | 0 | `audit`, sous `C.UTF-8` et sous `C`, sur le diff de `caac5ec` et `c4c3079` ; `architect-approfondi` sur `05f42ff` |
> | Reproductibilité | 955 | 0 | `audit`, même diff ; donne 954 hors UTF-8, car un test y est sauté |
> | Concordance `--strict` | 796 | 0 | `actuary-approfondi` et `architect-approfondi`, sur `05f42ff` |
>
> Depuis `05f42ff`, seuls `docs/feuille-de-route.md` (`ae831d8`) et ce fichier ont changé. Les batteries n'ont pas été relancées sur `ae831d8`.
>
> **CI** :
> - `05f42ff` : sept contrôles en `success`, dont « Tests (R 4.3.3) » et « Documentation » (*vérifié*, `gh api …/commits/05f42ff/check-runs`) ;
> - `ae831d8` : en cours au moment de l'écriture ; la poussée de ce handoff l'annule.
>
> La CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

B62 n'est **pas** sortie du brouillon. Le mainteneur a demandé d'arrêter là : « ne lance aucune autre tâche, commit et rédige le handoff ». Il reste à faire, dans l'ordre :

1. **Contrôle de `regulatory-approfondi` (M999 (a), écart (iii) de la consignation de fin).** Il porte sur `git diff 5680070 ae831d8 -- tests/controles/table_unique_construite.R README.md` et sur la ligne `table_unique_construite.R` du tableau `tab:scripts-controle`. Lancé puis **arrêté sans résultat** sur la consigne du mainteneur : à relancer. Points demandés :
   - la conformité à M982, M983 et au classement 7705154931 de #549, y compris l'exemption de la graphie « assures » sans accent ;
   - l'exactitude des citations, sur le fac-similé `docs/sources/jo_2024-11-22_n276_texte17.pdf`, lu en image ;
   - le septième alinéa de l'art. A132-18, cité dans les Limites du script : peut-il être vérifié sur une source du dépôt ?
   - le contrôle sur `R/` laisse-t-il passer un texte non conforme ?
2. **Correctif rapide PR #564** (M999 (c)) : attend la fusion du mainteneur. Ensuite, fusionner `main` dans B62. Cette fusion périme ce handoff : le réécrire.
3. **PDF** : `docs/latex/doc_outil_tables.pdf` n'est pas à jour, car `pdflatex` est absent du conteneur. Le reprendre de l'artefact « doc_outil_tables » de la CI sur la dernière tête qui touche `docs/latex/` (aujourd'hui `05f42ff`, exécution 49636178989, verte), puis commiter.
4. **Corps de la PR #561 à compléter.** C'est l'écart (i) de la consignation, et rien de tout cela n'est encore fait. Y porter :
   - « Résultats modifiés » (R18 à R21, R25, R26 : renvoi à `526eef7` et `a498b8c`) ;
   - l'« Avancement » jusqu'à `ae831d8` ;
   - les lignes d'escalade, de reprise et d'arrêt de la rubrique 2 ;
   - la ligne `/code-review` sous la fiche `general-purpose` (M708) ;
   - la création de #562 et #563 ;
   - le bilan du journal (rubrique 4), suivi de `bash .claude/outils/controle_bilan_journal.sh 561`, qui doit rendre le statut 0.
5. Handoff réécrit, `bash .claude/outils/controle_handoff.sh origin/claude/marge-textes-suites` au statut 0, CI verte, puis sortie du brouillon (`gh api -X POST repos/Gerard-Garey/outil_tables/pulls/561/ccr/ready_for_review`).

## 2. En cours, et pourquoi

Aucun travail non commité. Points qui ne sont écrits qu'ici :

- **Spécification de #557 par `actuary-approfondi`** (étape (0′)) : elle était dans le bloc-notes du conteneur, qui disparaît avec lui. Le code (`526eef7`) et la documentation (`aaf94ed`) en reprennent les textes F0 à U1 mot pour mot, et le message de `526eef7` porte le tableau avant / après et le visa.
- **Avis de `regulatory` sur la fiche de base** (constat 6 de #558, option (b)) : non publié ailleurs que dans le message de `2c1188e`. La lettre « une table unique pour tous les assurés » a été lue sur le fac-similé, p. 1, art. 1er, 1°.
- **Arrêts et reprises, à porter au corps de la PR** :
  - #558 : une reprise de `coder-approfondi`, après C1 d'`audit` et l'avis de `regulatory` ;
  - corrections de la revue finale : une reprise de `coder`, après M1 majeur d'`audit` ; N1 a été inscrit en limite (`caac5ec`) et versé dans #563 ;
  - contrôle de `regulatory-approfondi` : arrêté sur consigne du mainteneur.
- **#552 et #519** : le critère mesuré est « aucune cellule Nom en Overfull » (33 → 0), sur le journal de la CI de `130f073`, exécution 49613016579. Les 37 Overfull qui restent sur des lignes `\catalogue` viennent des colonnes Entrées et Sortie : ils relèvent de #562.

## 3. En attente du mainteneur

- **Fusion de la PR #564** (correctif rapide `claude:`, M999 (c)).
- Décisions prises le 15/12/2026 et consignées dans `ae831d8` : M989 à M999. Prochain numéro libre : M1000.
- Aucune issue proposée en attente : #562 et #563 sont créées (M998).

## 4. Renvois

- **PR #561** (brouillon), **PR #560** (fusionnée en `725ac09`), **PR #564** (ouverte).
- **Plan et fin de branche** : `docs/feuille-de-route.md`, § 1.65 (bloc « Fin de branche de B62 »), § 3, § 4 (M989 à M999).
- **Commits** :

  | Étape | Commit(s) |
  |---|---|
  | (0) point d'étape | `9d2690e` |
  | fusion de `main` (PR #560) | `90de5a4` |
  | (1) #559 | `6bf2fb3` |
  | (2) #558 | `2c1188e` |
  | (3) #557 | `526eef7` |
  | (R) régénération (exécution 49601866447) | `a498b8c` |
  | (5) documentation | `0ad2833`, `aaf94ed`, `f80c631`, `130f073` |
  | corrections de la revue finale | `caac5ec`, `c4c3079`, `05f42ff` |
  | consignation de fin | `ae831d8` |

- **Bilan du journal des agents**, relevé avant ce handoff. Commande : `bash .claude/outils/bilan_journal.sh --depuis 2026-12-15T10:01:47Z`. Sortie :

  ```
  agent                    modele(s) servi(s)               n reprises  appels    ctx moyen      ctx max duree moy
  actuary-approfondi       claude-opus-5-5                  2        2     152       191036       248000    12590s
  architect-approfondi     claude-opus-5-5                  2        1     140       220396       254338     4282s
  audit                    claude-opus-5-5                  7        1     262       109085       197893     1520s
  coder                    claude-sonnet-5-5                2        1     105       121146       122552     3929s
  coder-approfondi         claude-opus-5-5                  2        1     159       184950       195551     3958s
  docwriter                claude-opus-5-5                  2        2     101       155845       219149     1044s
  general-purpose          claude-opus-5-5                  1        0      40       237296       237296      414s
  regulatory               claude-opus-5-5                  1        0      21        59784        59784      211s
  periode : lignes datees a partir de 2026-12-15T10:01:47Z (UTC) ; lignes sans date exclues : 0
  evenements SubagentStop sans transcript au moment du hook (hors tableau) : 27
  ```

  Le `regulatory-approfondi` arrêté n'y figure pas. Le `general-purpose` est `/code-review` de la revue finale. Ce bilan est à coller au corps de la PR #561 : le journal disparaît avec le conteneur.

## 5. Skills, agents et workflows suggérés

- `regulatory-approfondi` pour le point 1 de la rubrique 1. Si un constat demande une correction : circuit 2 réduit (`coder` → `audit`, puis contrôle de conformité), et une nouvelle revue sur le diff de cette correction.
- La session seule pour les points 2 à 5. Lancer les batteries sous `LC_ALL=C.UTF-8`. Donner à chaque agent un sous-dossier propre du bloc-notes (règle de la PR #564).
- Fable : 0/3 consommé pour B62.
