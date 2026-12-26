# Handoff — claude/bootstrap (26/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `e03a7a8`. Concordance `--strict` sur cette tête : 945 tests, 0 échec, 9 échecs attendus (7 de #642, 2 de #643, à solder par `docwriter`). Reproductibilité : 1 085 tests, 0 échec (*rapporté*, `coder-approfondi`, sur le code de `93f7fc6`). Batterie unitaire : 8 678 tests, 0 échec (*rapporté*), passée **avant** la reprise de (3a-1), qui n'a changé que des commentaires de `R/` et des tests ; non relancée depuis. CI entièrement verte (sept contrôles) à `95a6039` (#646). La CI qui fait foi pour (3a-1) est celle du présent commit.

## 1. Suite prévue

B75, PR brouillon #645, cinq issues : #642, #641 et #646 sont faites, ainsi que l'étape (3a-1) de #643. Première action : lire la CI du présent commit, puis coder **(3a-2)** de #643 :

- objet : le corps de boucle de `construire_table()` devient une fonction de `R/construire_table.R`, en une seule copie ; aucun résultat changé (ADR 0028, points 2 et 3) ;
- circuit 1 : `coder-approfondi`, puis `audit` ; commit propre.

Ensuite **(3b)** : étape `incertitude`, tirage, intervalles, refus, admissions, et branchement des contributions dans l'orchestration. Puis #644, étapes (4) et (R), et les étapes (5) à (7). Rien n'est à demander au mainteneur avant le visa de R34 et R35. Plan : `docs/feuille-de-route.md`, § 1.78.

## 2. En cours, et pourquoi

Rien d'engagé dans le code ; arbre propre. La session s'est arrêtée après (3a-1) à la demande du mainteneur. À savoir pour la suite :

- **Brief de (3b), ligne hors période** : citer l'ADR 0028 (points 5.1 et 5.3) ou la note du § 2 de la spécification, **pas** le tableau du § 8, dont la ligne d'origine est inexacte et n'est corrigée que par cette note.
- **Contributions non demandées à ce jour** : `construire_table()` n'appelle pas `calculer_exposition(contributions = TRUE)`. Conservation et libération de l'objet (166 Mo à 10⁶ têtes, *rapporté*) sont à traiter en (3b).
- **`unite_tiree` sous les agrégats** vaut « contrat », alors qu'il n'y a ni tête ni contrat. Sans effet aujourd'hui, aucune contribution n'y étant rendue ; (3b) refuse les agrégats.
- **Mémoire** : pic du processus de +23 à +43 Mo à 10⁶ têtes selon l'environnement, dû à l'allocateur (message de `93f7fc6`). Pour comparer avant et après en (3a-2) et (3b), fixer `MALLOC_MMAP_THRESHOLD_=131072`, sinon l'écart mesuré n'est pas celui du code.
- **Essai de mutations** (§ 1.78) : demander à `coder` le tableau « condition → test », et à `audit` des mutants hors de ce tableau. Il a encore trouvé deux manques de tests en (3a-1). Bilan après la revue finale.
- **Graines** : 22540001 à 22540005 employées dans `tests/` ; 22540006 pour une mesure hors dépôt.
- **Encore dû en (0′)** : l'annotation du rapport `docs/recherche/2026-11-11-positionnement-methodes-2-3-bootstrap.md` (Gross et Lai, 1996, trouvée et lue). L'hôte de la source refusait l'accès le 26/12/2026.
- **Prototypes non versés** : perdus avec le conteneur. Les spécifications suffisent à coder ; les scripts de couverture sont à réécrire pour #644 (spécification de #643 et #644, §§ 3.1 et 10 ; plus de six heures de calcul, *hypothèse*).
- **CI** : une poussée annule la CI du commit précédent, et « Tests (R 4.3.3) » apparaît alors en échec. Vérifier `cancelled` sur les jobs avant de chercher un défaut.
- **Conteneur** : un seul processeur ; batterie unitaire de 14 à 32 minutes selon les passages (*rapporté*).

## 3. En attente du mainteneur

- **Issue proposée, non créée** (`enhancement`, `needs-triage`), tirée de l'audit de #641, question posée de nouveau le 26/12/2026, sans réponse ; défauts antérieurs, aucun résultat faux : « plan : âges d'ajustement de la fermeture d'une classe à attributs, refus qui ne nomme pas la cause ».
  - *Constat 1* : pour une valeur nommée, une Date ou une valeur `noquote`, `controler_segments_fermeture()` cite la condition sur les bornes, pourtant vraie, au lieu de la forme. Un test fige ce texte (cas `noms` de `tests/unitaires/test_fermeture.R`).
  - *Constat 2* : une classe S3 dont la méthode `[` lève une erreur fait sortir `valider_plan()` sur l'erreur brute, sans refus nommé (cas artificiel).
  - *Critères* : refus de forme nommé dans les deux cas ; autres refus inchangés ; R1 à R33 identiques. *Recommandation* : créer ; circuit 3 ; hors B75.
- **Pour information** : une phrase de l'ADR 0028 (point 5.1), accepté, a été corrigée sur avis d'`actuary-approfondi`, sans règle changée ; l'ancienne phrase est citée en tête de l'ADR.
- **Plus tard dans la branche** : visa de R34 et R35, étape (R).
- Prochain numéro de décision libre : M1247.

## 4. Renvois

- **PR #645** : effet sur les résultats, escalades, bilan du journal. Fable : 2/3.
- **Décisions** : M1228 à M1246, feuille de route, § 4.
- **ADR** : 0028 (accepté, point 5.1 corrigé) ; annotations du 26/12/2026 des ADR 0005, 0007, 0009, 0016, 0022, 0024 et 0027.
- **Spécifications** (`docs/recherche/`) : `2026-12-26-b75-specification-642-actuary.md`, `…-643-644-actuary.md`, `…-646-actuary.md`. Le § 2.1 de la dernière donne une limite à documenter pour #642.
- **Code** : #642, `ebda075` ; #641, `d9390c4` ; #646, `95a6039` ; (3a-1), `93f7fc6`. Leurs messages portent la surface documentaire pour `docwriter`.
- **Handoff précédent** : `0051b2d`.

## 5. Skills, agents et workflows suggérés

- (3a-2) et (3b) : `coder-approfondi`, puis `audit` (circuit 1).
- #644 : `coder-approfondi`, puis `audit` ; `actuary-approfondi` pour le constat de couverture et avant le visa de R34 et R35.
- Fin de branche : `docwriter`, une consultation par issue ; validation par `actuary-approfondi` ; revue finale par `audit` en effort `high` et `/code-review`.
