# Handoff — claude/suivi-experience (30/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `c3c009d`. Batteries, machine de session, R 4.3.3, 0 échec : unitaires, 8 867 tests, et reproductibilité, 1 166, sur le code et les tests de `6aaa13d` (journaux de `coder-approfondi` lus par la session ; fichiers comparés par `md5sum` à ceux jugés par `audit`) ; concordance `--strict`, 957, sur `c3c009d`. CI : sept contrôles verts sur `531aeb5` ; les commits suivants sont poussés avec le handoff : la CI du présent commit fait foi.

## 1. Suite prévue

B78 (PR brouillon #665), étape **(1b)** de #658 : `suivre_experience()`, plan de suivi, deux entrées de la table suivie, contrôle de la construction suivie, âges non comparés, recouvrement, refus, objet et fiche. Non commencée ; arrêt demandé par le mainteneur après (1a).

1. Se placer sur `claude/suivi-experience` et vérifier la CI de la tête.
2. Lancer `coder-approfondi` sur (1b) (circuit 1) avec : ADR 0029 et son annotation du 30/12/2026 ; feuille de route, § 1.81 ; #658 et son commentaire, qui l'emporte sur le corps de l'issue.
3. Puis `audit` sur le diff, commit, et (2) #659, (3) #660, point d'arrêt (D).

## 2. En cours, et pourquoi

Rien d'engagé ; arbre propre. À savoir pour (1b) et la suite :

- **Contrôle commun à extraire** : classe, version et empreinte sortent de `controler_rapport()` en une fonction qui reçoit les versions admises. Pas d'option qui saute des contrôles. `controler_rapport(classe = "suivi")` existe, mais rien ne l'appelle hors des tests ; ses textes restent ceux d'une construction jusqu'à (5).
- **Numéro de fiche insuffisant** : `table/ponderation` est apparu sous la fiche 8 sans incrément. Contrôler la forme des chemins lus et la comparer à un relevé figé (ADR 0029, point 2.5).
- **Refus à reprendre** : les refus liés à l'étape `validation` sont perdus par le plan réduit du suivi. Les relever tous, pas seulement l'exposition centrale absente (point 9.2).
- **Quatre précisions d'`architect`** dans l'ADR (code `construction_forme_non_admise` ; sommes des tranches à 1e-12 près sur l'exposition et les attendus ; `suivi/parametres/deces_construction` ; contrôle 5, lignes conservées) : à confirmer par `actuary` à la validation du code.
- **Catalogue** : tout nom ajouté sous `R/` fait échouer la concordance. Prévoir à chaque étape un commit `docs:` minimal de `docwriter`, dans la même poussée.
- **Locale C** : les expressions des formulations proscrites (`docs/recherche/2026-12-30-suivi-experience-notice-scripts-actuary.md`) échouent sous la locale C, que la CI teste. À traiter en (5), #661.
- **Mentions du rapport, (5)** : textes P, D et F dans l'avis d'`actuary` ; B dans sa version corrigée, note de `regulatory`, § 11, qui ajoute trois expressions aux 23.
- **Graines** : 22 710 001 à 22 710 299 déjà employées par les essais ; prendre 22 710 300 et au-delà.
- **Liens dans les issues** : la passerelle GitHub de la session cloud abîme les adresses `…/blob/…` des corps et commentaires (accents graves ajoutés). Citer le chemin du fichier et le SHA.
- **Durées** : reproductibilité, un peu plus de dix minutes ; un `timeout` de 590 s la coupe. Les trois batteries tiennent ensemble sur la machine de session (4 fils, 15 Go), `nproc` affichant 1 à tort.
- **CI** : une poussée annule la CI du commit précédent, et « Tests (R 4.3.3) » s'affiche alors en échec : chercher `cancelled` d'abord.
- **TeX Live** n'est pas dans l'image : à installer pour recompiler le PDF.

## 3. En attente du mainteneur

- Rien ne bloque (1b).
- **Plus tard** : repli éventuel de #662 au point (D) ; visa de R37 et R38 à l'étape (R) ; texte exact d'E2.18, avec #664 (seconde branche).
- **Article de Richards** (2016) : toujours non lu, à déposer ou hôte à autoriser avant la livraison.
- Prochain numéro de décision libre : M1311.

## 4. Renvois

- **PR #665** : avancement, consultations, bilan du journal. Fable : 1/3.
- **Feuille de route** : § 1.81 (plan, avancement), § 3, § 4 (M1297 à M1310).
- **ADR 0029** : accepté (M1304), annotation du 30/12/2026 (points 2.4, 5.2 et 16).
- **Notes** : `docs/recherche/2026-12-30-suivi-experience-*.md` ; la notice ACPR a sa note, son avis et ses scripts ; l'ADR, son avis et ses scripts.
- **Commits** : `6aaa13d` (code de (1a)), `8f205a6` (feuille de route, annotation), `c3c009d` (catalogue), `531aeb5` (étape P), `5b5f886` (`CLAUDE.md`).
- **Issues créées** : #658 à #664 ; commentaires sur #658 à #660 et #664.
- **Handoff précédent** : `8c80571`.

## 5. Skills, agents et workflows suggérés

- (1b), (2), (3) : `coder-approfondi`, puis `audit` ; `docwriter` pour le catalogue.
- Question de forme sur l'ADR : `architect-approfondi`. Question de fond : `actuary-approfondi`.
- Textes de (5) : `regulatory-approfondi`, puis `actuary-approfondi`.
