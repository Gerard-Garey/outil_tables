# Handoff — claude/bootstrap-suites (28/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `50e3667`. Batteries, machine de session, R 4.3.3, `LC_ALL=C.UTF-8` : unitaires 8 785 tests, 0 échec ; reproductibilité 1 144, **2 échecs attendus, R28 et R29** ; concordance `--strict` 947, 0 échec, 2 échecs attendus déclarés (#605). Les deux premières ont tourné sur `91fc738` ; seuls deux documents ont changé depuis, et la concordance a été rejouée sur `50e3667`. CI de `50e3667` : quatre contrôles en `success`, les deux « Batteries » en cours à la rédaction ; **échec attendu** sur R28 et R29.

## 1. Suite prévue

B76, PR brouillon **#649**. Les étapes (0) à (2) sont faites, #647 et #605 comprises ; le mainteneur a demandé d'arrêter là. Plan : `docs/feuille-de-route.md`, § 1.79.

**Première action : étape (3), #241**, par `coder-approfondi` (circuit 1), puis `audit`.
- Règle : ADR 0017, annotation du 28/12/2026, et § 2 de la spécification A (rubrique 4). Tout est décidé (M1259, M1268) : aucune question à poser avant de coder.
- R21 et R26 changent de textes : l'instruction M1250 s'applique (R21, R22, R26), avant (R1).

Puis (R1), une seule régénération sur la CI, après visa : treize références, textes seulement. Un nombre qui bouge arrête tout. Puis (4), #531.

## 2. En cours, et pourquoi

Rien d'engagé ; arbre propre. À savoir :

- **CI rouge jusqu'à (R1)** : `3d24d57` change des textes de statut de R28 et R29, deux lignes chacune, aucun nombre. Ce n'est pas une régression. Tableau avant / après : corps de la PR. Tout **autre** échec est à traiter.
- **Une poussée annule la CI précédente**, et « Tests (R 4.3.3) » s'affiche alors en échec : vérifier `cancelled` d'abord. La CI de `b75419e` (#647) a été annulée ainsi : #647 n'a pas de CI complète à elle seule.
- **`tests/concordance_attente.csv`** porte deux lignes provisoires (#605). `docwriter` les retire en documentant les deux constantes ; sinon, un succès inattendu fera échouer la batterie.
- **Textes de #605** : le code fait foi, non le tableau du § 1.4 de la spécification A, corrigé par une note datée. Pour `docwriter` : l'effet sur la p ne vaut qu'à D = 0.
- **Textes de #531 à coder en (4c)** : fin de la note `…-textes-marge-quantile-actuary.md`, qui dit pour chaque texte quelle version retenir. La seconde phrase de `marge_quantile_zone_fermee` se relit après #648. L'annotation de l'ADR 0012 dit encore ces textes « proposés » alors que le visa est rendu : mention datée à prévoir au plus tard en (4c).
- **Avant R36, étape (4d)** : remesurer les tolérances `marge/`. La permutation des lignes ne convient pas, car elle change les tirages (ADR 0009, annotation, (e)).
- **Fiches `audit` et `coder`** : la consigne de mutation (M1255) prend effet dans une session neuve ; vérifier qu'elle est bien suivie.
- **Graines** : A a employé 22 550 001 à 22 554 001 ; B est sortie de sa plage, jusqu'à 22 561 000 (*rapporté*). Pour #648, plage proposée : 22 562 000 à 22 569 999.
- **Machine** : un seul processeur (`nproc`), deux redémarrages du conteneur le 28/12/2026. Ne pas lancer deux séries de batteries à la fois ; pousser tôt. #648 demande environ 7 h de calcul (*rapporté*, spécification B, § 9.5).

## 3. En attente du mainteneur

- **Méthode `length` qui lève** (cas artificiel, antérieur à #647) : erreur brute dans `controler_ages_parametres_fermeture()`. Créer une issue reportable, ou abandonner. Issue non créée. Recommandation d'`architect` : ne pas élargir B76.
- **Article de Richards** (*British Actuarial Journal*, 21(3), 2016, « Mis-estimation risk ») : inaccessible depuis la session. Son résumé, vu par un moteur de recherche, semble critiquer un décalage uniforme de la table, donc peut-être le facteur unique retenu pour #531 (M1261). PDF demandé, de préférence avant (4) ; ne pas le citer d'ici là.
- **À venir** : visa de (R1) si un nombre change ; création de R36 ; tolérance d'`ecart_esperance_vie_abregee` après (4d) ; rattachement de #650, au prochain point d'étape.
- Prochain numéro de décision libre : M1271.

## 4. Renvois

- **PR #649** : avancement, résultats modifiés, escalades, bilan du journal. Fable : 0/3. La session y était abonnée ; une session neuve doit se réabonner (M1267).
- **Commits** : `b75419e` (#647) ; `3d24d57` (#605) ; `91fc738` (M929) ; `4bd9e2c` (fiches) ; `645d22d` (textes de #531) ; `50e3667` (feuille de route).
- **Spécifications**, sous `docs/recherche/` : A, `2026-12-28-b76-specification-605-241-avis-231-actuary.md` ; B, `2026-12-28-b76-specification-531-648-actuary.md` ; scripts à côté ; textes, `2026-12-28-b76-textes-marge-quantile-regulatory.md` et `…-actuary.md`.
- **ADR** : annotations du 28/12/2026 des ADR 0009, 0012, 0017, 0024, 0025 et 0028, acceptées.
- **Décisions** : M1251 à M1270. **Issues créées** : #648 (dans B76), #650. #231 : avis rendu, sans code ; elle reste ouverte.
- **Handoff précédent** : `4b1f725`.

## 5. Skills, agents et workflows suggérés

- #241 et #531 : `coder-approfondi`, d'office (circuit 1), puis `audit` ; `actuary` pour valider les textes changés.
- (R1) et (R2) : la session, par le workflow de régénération de la CI.
- (5), lecture de #648 : `actuary-approfondi`, puis `regulatory` pour la phrase à relire.
