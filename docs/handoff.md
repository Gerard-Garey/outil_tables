# Handoff — claude/ci-mesures-rapport (06/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `5018492` (parent du commit de ce handoff), égale à `origin/claude/ci-mesures-rapport` ; PR brouillon #482.
> - Batteries mesurées par `audit` sur une copie `git archive` de `7d0158e` avec le diff de #481 appliqué, contenu identique à celui de `5018492` : unitaires 6327 tests, 0 échec ; reproductibilité 774 tests, 0 échec (sous `LC_ALL=C.UTF-8`) ; concordance `--strict` 698 tests, 0 échec. Concordance remesurée par la session à `5018492` : 698 tests, 0 échec.
> - CI : `7d0158e`, quatre jobs `success`. `5018492` au relevé : « Contrôles du dépôt » `success`, les trois autres en cours ; la poussée de ce handoff les annule, la CI qui fait foi est celle du commit de ce handoff.
> - `tests/controles/absence_java.R` échoue dans le conteneur (proxy : `packagemanager.posit.co` refusé), avant comme après #481 ; il passe en CI (`7d0158e`).

## 1. Suite prévue

Consigner d'abord, par `architect` (fiche de base, commit `docs:`), les décisions du mainteneur prises depuis `7d0158e`, qui ne sont écrites qu'ici et dans les commentaires d'issues (rubrique 3). Prochain numéro libre : **M775**.

Ensuite, étape (2) de #478, forme D10 (a), dans cet ordre (§ 1.55 et ADR 0008, annotation proposée du 06/12/2026, à passer en décidée) :
- (2a) `repo:` scission du job « Tests (R 4.3.3) » en trois jobs, avec un agrégateur qui garde ce nom (D11 (a), ruleset inchangé) ; `coder` ;
- (2b) `tests:` extension de `tests/controles/identite_batteries.R` (agrégateur, `if: ${{ always() }}`, `needs` complet, BLAS et plateforme par job), puis chronométrage par `tests/mesures/duree_batteries.R` ;
- (2c) `tests:` lanceur parallèle de la batterie unitaire (`parallel`), triplets (fichier, test, statut) identiques au séquentiel ; **`coder-approfondi`** (accord du mainteneur) ; #170 avec lui (D12 (a)) ;
- (2d) `tests:` scission de `test_controles.R` (545 s sur 1075 s), puis chronométrage.

Repli : si (2c) ne rend pas des triplets identiques après une reprise, (2c) et (2d) partent en issue nouvelle, et (2a) et (2b) ferment #478. Puis (3) #479 (`coder-approfondi` d'office, circuit 1, spécification au commentaire 7462753414), (4) `docwriter`, (5) `actuary-approfondi`, (6) revue finale, (7) handoff de fin.

## 2. En cours, et pourquoi

Rien de non commité. Ce qui n'est écrit nulle part ailleurs :

- **Statut « chronométrage »** : une durée mesurée n'est pas un « constat de mesure » (non reproductible), avis d'`actuary`. L'entrée de `CONTEXT.md` (`7d0158e`) a été précisée par `architect` : un chronométrage peut fonder une décision d'organisation (comme `8b844fe`, délai de la CI), jamais un seuil ni un verdict.
- **Chronométrage par section de `test_controles.R`** : partiel (deux dernières sections non relues), sortie éphémère du conteneur. Les chiffres partiels sont dans le § 1.55 et l'annotation de l'ADR 0008. À remesurer en (2d).
- **Corrections de la session sur `duree_batteries.R`** (`8fa0d83`) : titre de la consignation sans « chronométrage », largeur de l'événement portée à 17 (reste mineur de m2). Notées dans le commit.
- **Choix tranchés par la session sur avis d'`audit`, pour #481** : nouveau libellé T0 (y compris dans le script du biais), MD5 de l'aide ajouté aux lignes d'empreintes. L'arrêt en `passage` n'imprime pas la ligne MD5 (avis d'`audit` : acceptable, aucun calcul n'est lancé).
- **Relecture des textes de #450** : faite par une session fille à accès réseau complet (environnement « Accès_complet »), archivée à sa fin. Livrable : commentaire 7464999344 de #450. Elle suggère de verser sous `docs/sources/` les Lignes directrices 2006 et les extraits DILA (non décidé).

## 3. En attente du mainteneur

Décisions déjà prises le 06/12/2026, **à consigner** (aucun numéro M encore) :
- D10 (a) forme de #478 : (i) + (ii) + scission de `test_controles.R` ; D11 (a) agrégateur ; D12 (a) #170 dans B52 (`Closes #170` ajouté à la PR #482) ; D13 (a) #483 hors plan jusqu'au point d'étape après B52 ; D14 : session à accès complet (faite) ; `coder-approfondi` accordé pour (2c).
- #450 : QM1 (a) en bloc, QM2 (b), QM3 (a), QM4 (a) ; détail au commentaire 7465111142 de #450. Issues créées : #484 (Q2 (c)), #485 (effet de structure).
- #481 : **arrêt du script dès l'échec de T0 en mode `passage`** (modifie M760 et M770 ; appliqué en `5018492`). Issue créée : #486 (contrôle mécanique de `system2("git", …)`).
- Aucune décision : versement des Lignes directrices et des extraits DILA sous `docs/sources/` ; report du cas de la table unique dans #434 (QM4) ; variante de libellé de la voie B à viser par `regulatory`.

## 4. Renvois

- PR #482 (avancement, escalades). Plan : § 1.55 de `docs/feuille-de-route.md` ; M763 à M774 au § 4.
- Commits : `git log --oneline 4192ff0..5018492` (cinq commits).
- Commentaires : #337 (7462533565), #450 (7462636722, 7464999344, 7465111142), #479 (7462753414).
- Issues créées : #483, #484, #485, #486.
- ADR 0008 et 0007 : annotations proposées du 06/12/2026 ; ADR 0012, point 2.9 annoté.
- `EMPREINTE_CODE` inchangée : `f9ca5de59c40a36d48f768e4a3a22800` (mesurée par `audit` sur la copie de #481).

## 5. Skills, agents et workflows suggérés

- `architect` (fiche de base) pour la consignation de la rubrique 3.
- `coder` puis `audit` pour (2a), (2b), (2d) ; `coder-approfondi` pour (2c) ; workflow `circuit-technique` seulement sur ordre du mainteneur.
- `coder-approfondi` d'office pour #479, visa d'`actuary` (D4 (a)).
- `docs/agents/handoff.md` avant de relire ou de réécrire ce handoff.
