# Handoff — claude/bootstrap-suites (28/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `e77daea`. Batteries, machine de session, R 4.3.3 : unitaires 8 791 tests, 0 échec ; reproductibilité 1 143, **13 échecs attendus** (rubrique 2) ; concordance `--strict` 951, 0 échec, 3 échecs attendus déclarés. Les deux premières ont été lancées par `coder-approfondi` sur l'arbre commité en `0e8f8e4` (*rapporté*, journaux relus par `audit`) ; seuls trois documents ont changé depuis, et la session a rejoué la concordance sur `e77daea`. CI de `e77daea` : lancée par la poussée, annulée par celle du handoff ; la CI du commit du handoff fait foi, avec le même **échec attendu**.

## 1. Suite prévue

B76, PR brouillon **#649**. Les étapes (0) à (3) sont faites : #647, #605, #241 et les textes de M1250. Le mainteneur a demandé d'arrêter après (3). Plan : `docs/feuille-de-route.md`, § 1.79.

**Première action : (R1)**, une seule régénération, par la session, sur la CI (`.github/workflows/references.yml`, mode `regeneration`).
- Treize références : `R15,R16,R17,R18,R19,R20,R21,R22,R25,R26,R28,R29,R35`.
- Textes seulement : tableau avant / après attendu dans le corps de la PR, « Résultats modifiés ». Visa d'`actuary` sur le tableau produit ; **un nombre qui bouge arrête tout** et va au mainteneur.
- Commit des références par la session après visa, plateforme consignée au message (ADR 0009, point 5.5).

Puis (4), #531, en trois commits, (4a) à (4c).

## 2. En cours, et pourquoi

Rien d'engagé ; arbre propre. À savoir :

- **CI rouge jusqu'à (R1)**, sur ces treize références et elles seules : textes de #605, #241 et M1250, aucun nombre ni écart de structure. Tout **autre** échec est à traiter.
- **Une poussée annule la CI précédente**, et « Tests (R 4.3.3) » s'affiche alors en échec : vérifier `cancelled` d'abord. La CI de `0e8f8e4` a été annulée ainsi.
- **`tests/concordance_attente.csv`** porte trois lignes provisoires (deux de #605, une de #241, `DDL_MIN_TESTS_LISSAGE`). `docwriter` les retire en documentant les constantes ; sinon, un succès inattendu fera échouer la batterie.
- **Surface de `docwriter` pour #241 et M1250** : lignes relevées au § 1.79, « Avancement après l'étape (3) ». La concordance ne signale pas ces passages devenus faux.
- **Textes de #605** : le code fait foi, non le tableau du § 1.4 de la spécification A, corrigé par une note datée. Pour `docwriter` : l'effet sur la p ne vaut qu'à D = 0.
- **Textes de #531 à coder en (4c)** : fin de la note `…-textes-marge-quantile-actuary.md`, qui dit pour chaque texte quelle version retenir, plus la phrase de M1270. La seconde phrase de `marge_quantile_zone_fermee` se relit après #648. L'annotation de l'ADR 0012 dit encore ces textes « proposés » alors que le visa est rendu : mention datée à prévoir au plus tard en (4c).
- **Avant R36, étape (4d)** : remesurer les tolérances `marge/`. La permutation des lignes ne convient pas, car elle change les tirages (ADR 0009, annotation, (e)).
- **Graines** pour #648 : plage réservée 22 562 000 à 22 569 999.
- **Machine** : un seul processeur le 28/12/2026. Une seule série de batteries à la fois ; pousser tôt. #648 demande environ 7 h de calcul (*rapporté*, spécification B, § 9.5).

## 3. En attente du mainteneur

Les deux premiers points ont été posés dans la session, sans réponse à ce jour :

- **Article de Richards** (*British Actuarial Journal*, 21(3), 2016, « Mis-estimation risk ») : inaccessible depuis la session. Son résumé, vu par un moteur de recherche, semble critiquer un décalage uniforme de la table, donc peut-être le facteur unique retenu pour #531 (M1261). PDF demandé, de préférence avant (4) ; ne pas le citer d'ici là. Sans lui, coder la règle décidée.
- **Méthode `length` qui lève** (cas artificiel, antérieur à #647) : erreur brute dans `controler_ages_parametres_fermeture()`. Recommandation : ne pas élargir B76, créer une issue reportable. Issue **non créée**, faute d'accord.
- **À venir** : visa de (R1) si un nombre change ; création de R36 ; tolérance d'`ecart_esperance_vie_abregee` après (4d) ; rattachement de #650, au prochain point d'étape.
- Prochain numéro de décision libre : M1271.

## 4. Renvois

- **PR #649** : avancement, résultats modifiés, escalades, bilan du journal. Fable : 0/3. La session y était abonnée ; une session neuve doit se réabonner (M1267).
- **Commits de la session** : `b247c0a` (#241) ; `0e8f8e4` (M1250) ; `e77daea` (feuille de route, ADR 0017, spécification A). Précédents : corps de la PR.
- **Spécifications**, sous `docs/recherche/` : A, `2026-12-28-b76-specification-605-241-avis-231-actuary.md` ; B, `2026-12-28-b76-specification-531-648-actuary.md` ; scripts à côté ; textes, `2026-12-28-b76-textes-marge-quantile-regulatory.md` et `…-actuary.md`.
- **ADR** : annotations du 28/12/2026 des ADR 0009, 0012, 0017, 0024, 0025 et 0028, acceptées ; mention après code à l'ADR 0017.
- **Décisions** : M1251 à M1270. **Issues créées** : #648 (dans B76), #650. #231 : avis rendu, sans code ; elle reste ouverte.
- **Handoff précédent** : `5e223d2`.

## 5. Skills, agents et workflows suggérés

- (R1) et (R2) : la session, par le workflow de régénération de la CI ; `actuary` pour le visa des textes.
- #531 : `coder-approfondi`, d'office (circuit 1), puis `audit` à chaque commit ; `actuary` pour les textes ; (4d) : `coder-approfondi`, puis `actuary-approfondi`.
- (5), lecture de #648 : `actuary-approfondi`, puis `regulatory` pour la phrase à relire.
- Fin de branche : `docwriter`, une consultation par issue ; `audit` en effort `high` ; `/code-review`.
