# Handoff — claude/bootstrap (26/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `4eb5187`. CI entièrement verte (sept contrôles) à `ebda075`, commit de #642. À `4eb5187` : concordance `--strict`, 0 échec, 7 échecs attendus (#642, à solder par `docwriter`). Les batteries unitaire (8 631 tests) et de reproductibilité (1 085) ont passé sur le code de #641, avant l'ajout d'un dernier test (*rapporté* par `coder`) ; les deux fichiers de tests touchés passent avec lui, en C.UTF-8 et en C (*rapporté*). La CI qui fait foi pour #641 est celle du présent commit.

## 1. Suite prévue

B75, PR brouillon #645, cinq issues : #642 et #641 sont faites. Première action : lire la CI du présent commit, puis coder **#646**, étape (3a-3), prête à coder :

- brief : `docs/recherche/2026-12-26-b75-specification-646-actuary.md`, § 1 (code, textes, tests T1 à T15) ; refus aussi sans fermeture (M1246) ;
- circuit 1 : `coder-approfondi`, puis `audit` ; commit propre.

Ensuite #643, dans l'ordre (3a-1), (3a-2), (3b) : l'ADR 0028 est accepté et rien n'est à demander au mainteneur avant le code. Puis #644, étapes (4) et (R), et les étapes (5) à (7). Plan : `docs/feuille-de-route.md`, § 1.78.

## 2. En cours, et pourquoi

Rien d'engagé dans le code ; arbre propre. La session s'est arrêtée après #641 à la demande du mainteneur. À savoir pour la suite :

- **Essai de mutations** (§ 1.78) : demander à `coder` le tableau « condition → test », et à `audit` des mutants hors de ce tableau. Il a trouvé des tests manquants à #642 et à #641. Bilan à faire après la revue finale.
- **Encore dû en (0′)** : l'annotation du rapport `docs/recherche/2026-11-11-positionnement-methodes-2-3-bootstrap.md` (Gross et Lai, 1996, trouvée et lue). La source n'a pas été relue le 26/12/2026 : l'hôte refuse l'accès.
- **Prototypes non versés** : ceux que citent les spécifications sont au bloc-notes de cette session et disparaissent avec le conteneur. Les spécifications suffisent à coder ; les scripts de simulation de couverture sont à réécrire pour #644 (protocole : spécification de #643 et #644, §§ 3.1 et 10).
- **CI** : une poussée annule la CI du commit précédent, et « Tests (R 4.3.3) » apparaît alors en échec. Vérifier `cancelled` sur les jobs avant de chercher un défaut.
- **Conteneur** : un seul processeur ; batterie unitaire d'environ 32 minutes (*rapporté*). Il a redémarré plusieurs fois : le travail non commité a survécu, pas les agents en cours.

## 3. En attente du mainteneur

- **Issue proposée, non créée** (`enhancement`, `needs-triage`), tirée de l'audit de #641 ; défauts antérieurs, aucun résultat faux : « plan : âges d'ajustement de la fermeture d'une classe à attributs, refus qui ne nomme pas la cause ».
  - *Constat 1* : pour une valeur nommée, une Date ou une valeur `noquote`, `controler_segments_fermeture()` cite la condition sur les bornes, pourtant vraie, au lieu de la forme. Un test fige ce texte (cas `noms` de `tests/unitaires/test_fermeture.R`).
  - *Constat 2* : une classe S3 dont la méthode `[` lève une erreur fait sortir `valider_plan()` sur l'erreur brute, sans refus nommé (cas artificiel).
  - *Critères* : refus de forme nommé dans les deux cas ; autres refus inchangés ; R1 à R33 identiques. *Recommandation* : créer ; circuit 3 ; hors B75.
- **Plus tard dans la branche** : visa de R34 et R35, étape (R).
- Prochain numéro de décision libre : M1247.

## 4. Renvois

- **PR #645** : effet sur les résultats, escalades, bilan du journal. Fable : 2/3.
- **Décisions** : M1228 à M1246, feuille de route, § 4.
- **ADR** : 0028 (accepté) ; annotations du 26/12/2026 des ADR 0005, 0007, 0009, 0016, 0022, 0024 et 0027.
- **Spécifications** (`docs/recherche/`) : `2026-12-26-b75-specification-642-actuary.md`, `…-643-644-actuary.md`, `…-646-actuary.md`. Le § 2.1 de la dernière donne une limite à documenter pour #642.
- **Code** : #642, `ebda075` ; #641, `d9390c4`. Leurs messages portent la surface documentaire pour `docwriter`.
- **Handoff précédent** : `20efc42`.

## 5. Skills, agents et workflows suggérés

- #646 et #643 : `coder-approfondi`, puis `audit` (circuit 1).
- #644 : `coder-approfondi`, puis `audit` ; `actuary-approfondi` pour le constat de couverture et avant le visa de R34 et R35.
- Fin de branche : `docwriter`, une consultation par issue ; validation par `actuary-approfondi` ; revue finale par `audit` en effort `high` et `/code-review`.
