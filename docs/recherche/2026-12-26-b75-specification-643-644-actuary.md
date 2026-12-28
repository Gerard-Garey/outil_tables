# Spécification de #643 et #644 : bootstrap par têtes de la table finale (E2.14 ; B75, étape (0′), seconde partie)

> *Rédigé par l'agent actuary-approfondi (IA)*, 26/12/2026. Versé par la session, sans son bloc « Retour » ; prototypes et scripts cités restés au bloc-notes, non versés. Les décisions D1 à D4 de la fin sont soumises au mainteneur à l'étape P (`docs/feuille-de-route.md`, § 1.78). Lecture seule. Le code lu et exécuté est `git archive 36799c2` (R 4.3.3, hors plateforme de référence).

**Marques.** [V] vérifié (mesuré, ou lu à la source) ; [R] rapporté ; [H] hypothèse.
**Statuts.** exact, asymptotique, approximation numérique, constat de simulation.

## 0. L'essentiel

1. **Intervalle percentile**, quantiles de type 7, sur q_x.
2. **Réplications refusées** : bornes rendues sur les réplications utiles jusqu'à **25 %** de refus, avec un avertissement. Au-delà, la table est rendue **sans bornes**, avec un avertissement.
3. **Un seuil strict est trompeur.** À 5 %, il ne garde que les jeux favorables : la couverture à 20-24 ans tombe à 83 %, contre 96 % tous jeux acceptés confondus (constat, § 3.3).
4. **Sous LAML, le paramètre de lissage est rechoisi** à chaque réplication. À 2 700 décès, couverture de 93 à 96 %, contre 81 à 95 % à paramètre fixé.
5. **L'intervalle ne couvre ni le biais de lissage, ni la loi de fermeture.** Sous Denuit-Goderniaux, il contient la vraie valeur de q₁₀₀ dans 0 % des jeux.
6. **Trois points des issues ou du plan sont à corriger** (§ 9) : `par_annee`, les variantes de fermeture, le critère 8.

## 1. Ce que l'étape estime

**Cible.** La variabilité d'échantillonnage de la table avant marge, si l'on tirait un autre portefeuille de même taille et que le même plan y soit **accepté**. La cible est la table que la méthode rendrait en moyenne, non la loi vraie.

**Fondement**
- Une cellule est une somme de contributions par tête. La table est donc une fonction H de moyennes de vecteurs, un par tête.
- Si les têtes sont indépendantes et H dérivable, le bootstrap est cohérent (asymptotique, en nombre de têtes). « Smooth function model » : Horowitz, arXiv:1809.04016, p. 17 du PDF ; condition de normalité asymptotique, p. 8 [V].
- SMR : θ̂ = D/A est un rapport de moyennes. La cohérence du percentile y est démontrée : Derumigny, Girard et Guyonvarch, arXiv:1904.07111, théorème 3.3, p. 15 [V].
- `wh_quadratique` à h déclaré, Denuit-Goderniaux, Kannisto K1, Coale-Kisker : formes closes dérivables (raisonnement).
- Brass, GLM, Kannisto K2, `wh_poisson` à λ déclaré : par la fonction implicite, si l'information est inversible [H].
- **LAML : aucun résultat trouvé.** Seul un constat de simulation l'appuie.

**Têtes à intervalles disjoints** (point 8). Admises et tirées d'un bloc. Gross et Lai (1996) ne traitent qu'une fenêtre par unité [R]. Le cadre ci-dessus ne demande que l'indépendance entre têtes et une censure non informative.

**Paramètre de lissage** (point 5). Fixe s'il est déclaré ; rechoisi sous LAML, segment par segment.

## 2. Formules

**Population tirée.** Les n têtes dont une observation porte une contribution à la table d'exposition : morceau exposé, événement ou sortie concurrente.
- Une ligne hors période ne change donc pas les intervalles.
- C'est l'unité « observée » de Gross et Lai (p. 512 [R]).
- `tete` garde la forme de l'ADR 0027, point 14.2 ; le tirage porte sur les rangs contributeurs, dans leur ordre de première apparition.
- Le résultat dépend de l'ordre des lignes : à tester.

**Tirage.** Pour b = 1, …, B, dans l'ordre et sous un seul `sous_graine(graine du plan)` : `N_b = tabulate(sample.int(n, n, replace = TRUE), n)`. Les B premières réplications sont identiques si B augmente (exact ; à tester).

**Repondération.** T_c^b = Σ_h N_bh Σ_i t_{h,i,c}, pour chaque colonne additive, par la fonction qui somme la construction. Les décomptes restent `integer`.

**Réplication utile.** La chaîne rend une table. **Refusée** : elle lève `refus_tablexp`. Toute autre erreur arrête la construction. k refusées, U = B − k utiles, f = k/B.

Avec p = α/2 ou 1 − α/2, α = 1 − niveau, et x_(1) ≤ … ≤ x_(U) les q_x utiles d'un âge :

| Grandeur | Formule | Statut |
|---|---|---|
| Borne | h = (U − 1)p + 1 ; Q(p) = x_(⌊h⌋) + (h − ⌊h⌋)(x_(⌊h⌋+1) − x_(⌊h⌋)) | asymptotique, calculée par Monte-Carlo |
| Erreur type | écart type (diviseur U − 1) de q_x ; de même pour ln m_x, m_x = −ln(1 − q_x) | idem |
| EMC d'une borne | [Q(p + δ) − Q(p − δ)]/2, δ = √(p(1 − p)/U) | asymptotique en U |
| EMC d'une erreur type | s √((b₂ − 1)/(4U)), b₂ = m₄/m₂² | asymptotique en U |
| EMC de la part refusée | √(f(1 − f)/B) | asymptotique en B |
| Borne supérieure à 95 % de la part refusée | qbeta(0,95 ; k + 1 ; B − k), 1 si k = B | exact sous la loi binomiale |
| Masse inconditionnelle | de (1 − α)(1 − f) à (1 − α)(1 − f) + f | exact pour la loi bootstrap ; f estimé |

- *Masse* : P(I) = P(I | accepté)(1 − f) + P(I, refusé), et le second terme est entre 0 et f.
- *EMC calées* [V] sur trois lois (normale, log-normale, gamma), 4 000 essais, B = 400 à 2 000 : écart quadratique moyen de 2 à 11 % au-dessus de l'erreur vraie des bornes, au plus 7 % en dessous pour l'erreur type.

**Contraintes et cas dégénérés**

| Cas | Règle |
|---|---|
| q_x ≤ 1 | tenu par construction : une borne est entre deux q_x calculés ; aucun écrêtage |
| Âge de fin de table (q = 1) | bornes 1 ; quatre erreurs types et EMC à 0 ; état `sans_dispersion` |
| Étendue des q_x utiles ≤ 1e-12 × maximum (dont x_T de Coale-Kisker, force **déclarée**) | idem, bornes = quantiles ; mention « valeur fixée par le plan » |
| Un q_x utile vaut 1 à un autre âge | q_x normal ; erreur type de ln m_x et son EMC à `NA` ; état `intensite_infinie` |
| Réplication sans décès, ou à cellule de bord sans exposition | refus de la chaîne, compté par motif |
| n < 2 | refus `incertitude_unites_insuffisantes` |

> **Note du 26/12/2026** (examen de fond de l'ADR 0028, C5 ; `actuary-approfondi`, consignée par `architect`). Vaut pour ce § 2 et pour le § 6. Oubli : un q_x utile peut aussi valoir **0** dans une partie des réplications (table unique sous `arrondi = "unite"`) ; ln m_x vaut alors −∞. Si un q_x utile vaut 0 ou 1 à un âge à dispersion non nulle, l'erreur type de ln m_x et son erreur Monte-Carlo sont `NA`, et l'état est `ln_intensite_infinie`, qui **remplace `intensite_infinie`**. La mention de `sans_dispersion` devient « aucune dispersion entre réplications : valeur fixée par le plan, par la table de référence ou par l'arrondi déclaré ». Fait foi : ADR 0028, point 9.1.

> **Note du 26/12/2026** (étape (3a-1) de #643 ; `actuary`, consignée par `architect`). Vaut pour ce § 2 et pour le § 8. « Une ligne hors période ne change donc pas les intervalles » est inexact sous la recette des lignes si la ligne, celle d'une tête déjà observée, est reçue avant la première ligne de cette tête : la population et n sont les mêmes, le rang des têtes change. Au § 8, lire : « Ligne hors période ajoutée, ordre des unités tirées inchangé (tête nouvelle, ligne en fin de base, ou stocks) : intervalles `identical()` ; ligne d'une tête observée placée avant d'autres têtes, sous les lignes : même `x$table`, même n, intervalles différents ». Fait foi : ADR 0028, points 5.1 et 5.3.

> **Note du 27/12/2026** (`actuary-approfondi`, consignée par `architect`). Vaut pour ce § 2, « Masse inconditionnelle ». « Exact pour la loi bootstrap » est trop fort : P(I | accepté) n'est égale au niveau qu'à l'erreur Monte-Carlo des bornes près, et hors des âges où des q_x se répètent. Fait foi : statut `masse` de `STATUTS_INCERTITUDE` (`R/fermeture.R`).

## 3. Mesure exploratoire de couverture

### 3.1 Protocole
- **Loi vraie** : Gompertz-Makeham (2e-4 ; 2,5e-5 ; 1,1), une table, entrée de 20 à 75 ans, rachat 5 %, observation de 10 ans. Niveau 0,95.
- **Prototype** en C, contrôlé contre le moteur [V] : `lisser_quadratique()` à 5e-10 près en relatif ; LAML, ln μ à 6e-5 près quand le maximum est intérieur, à 2e-3 près quand λ est à la borne.
- **Écart au moteur** : λ borné à 1e9 au lieu de 1e12.
- **Règle** écrite avant le premier passage : nombres de jeux et de réplications fixés, aucun arrêt anticipé, aucune relance.
- **Ajoutés après lecture des premiers résultats**, donc descriptifs : k = 10 à 13 et SMR à moins de 25 décès.
- **Calcul** : environ 1 h 10 sur les 2 h admises.
- **Réduit** : 300 jeux à 50 000 têtes en quadratique, 200 sous LAML.
- **Non couvert** : Brass, GLM, Kannisto K2, Coale-Kisker, table unique, stocks, deux segments.

### 3.2 Couverture (constat de simulation, EMC entre parenthèses)

**SMR, forme exacte**

| Décès moyens | Percentile | Normal sur ln m | Basic |
|---|---|---|---|
| 5 ; 10 ; 21 | 93,9 ; 93,8 ; 94,6 (≈ 0,5) | 93,4 ; 95,9 ; 96,3 | — |
| 37 | 95,9 (0,4) | 96,5 | 96,0 |
| 110 | 94,3 (0,5) | 95,2 | 95,5 |
| 441 | 94,3 (0,7) | 94,8 | 94,1 |

**Plusieurs contrats par tête, SMR**

| Cas | Têtes | Contrats | Poisson exact |
|---|---|---|---|
| Décès commun aux contrats | **95,6** (0,5) | **80,7** (0,9) | 82,2 |
| Rachat, fragilité commune | 95,5 (0,5) | 94,0 (0,5) | 94,2 |

M1235 est confirmée, avertissement compris.

> **Note du 27/12/2026** (`actuary-approfondi`, consignée par `architect`). Les références « décès commun aux contrats » (95,6 et 80,7) ne servent plus à C4 : la loi du nombre de contrats du prototype n'est pas consignée. Voir la note du § 10.

**Lissage, 12 000 têtes, environ 620 décès, 40-90 ans, loi vraie**

| Âges | Quadratique perc. / normal / basic | LAML rechoisi perc. / normal | λ fixé perc. |
|---|---|---|---|
| 40-49 | 94,2 / 94,9 / 92,2 | 95,1 / 97,7 | 93,1 |
| 50-64 | 94,2 / 95,0 / 94,3 | 95,9 / 98,1 | 92,8 |
| 65-84 | 93,6 / 94,3 / 93,8 | 96,0 / 97,8 | 94,0 |
| 85-90 | 91,0 / 93,4 / 93,8 | 96,2 / 98,0 | 93,5 |

EMC de 0,3 à 0,8.

**LAML, 20-90 ans, percentile, loi vraie**

| Décès | λ | 20-24 | 25-29 | 30-39 | 40-64 | 65-84 | 85-90 |
|---|---|---|---|---|---|---|---|
| 79 | rechoisi | 75,0 | 77,2 | 83,1 | 93,8 | 96,2 | 94,6 |
| ≈ 315 | rechoisi | 84,8 | 88,0 | 90,7 | 95,4 | 95,8 | 96,4 |
| ≈ 630 | rechoisi | 90,0 | 92,0 | 95,3 | 96,5 | 96,0 | 97,1 |
| ≈ 2 700 | rechoisi | 93,4 | 94,7 | 96,2 | 94,9 | 94,2 | 93,3 |
| ≈ 2 700 | fixé | 81,0 | 90,2 | 95,0 | 92,3 | 91,6 | 89,2 |

- EMC de 0,3 à 2,6.
- À 79 décès, l'erreur type bootstrap vaut 4 à 5 fois la vraie sous 40 ans.

**Ce que l'intervalle ne couvre pas**
- *Biais de lissage quadratique.* À 85-90 ans, la couverture passe de 89,7 % à 12 000 têtes à **79,5 %** à 50 000. Le biais relatif à 90 ans reste d'environ −10 % ; en écarts types il double, de −0,9 à −1,8. Plus la base est grande, moins l'intervalle contient la loi vraie.
- *Loi de fermeture.* Denuit-Goderniaux : couverture de la loi vraie de 1,4 % à 95 ans, 0 % à 100 et 110 ans. Kannisto K1 : 80, 61 et 0 %. La moyenne de la méthode, elle, est couverte à 94-95 %.

> **Note du 28/12/2026** (décision d'`actuary-approfondi`, validation de la documentation de B75 ; consignée par la session). « λ fixé » (§ 3.2) désigne un λ choisi par la LAML sur la base observée, puis gardé dans les réplications : ce n'est pas un paramètre déclaré. La couverture sous `critere_lissage = "declare"` avec `wh_poisson` n'est pas mesurée ; la ligne « Lissage » du tableau du § 7 se lit ainsi.

### 3.3 Type d'intervalle : percentile
**Ma règle préalable** écartait le percentile si, dans un scénario sans refus et pour la cible sans biais de lissage, sa couverture était inférieure à celle d'une variante de plus de 2 points et de 3 EMC.

**Elle est atteinte à la lettre une fois** : LAML, 50-64 ans, 95,9 contre 98,1. Je m'en écarte et le dis : le percentile y est au niveau, c'est la variante normale qui sur-couvre.

**Raisons de le retenir**
- Bornes dans [0, 1], et mêmes bornes sur q ou sur μ, à l'interpolation près (Hesterberg, arXiv:1411.5279, p. 32 [V]).
- Lecture directe par #531.
- Sous refus, le normal tombe à 90 % et le basic à 85-90 % aux jeunes âges.

**Limite** : le percentile porte deux fois le biais (même source, p. 47 [V]).

## 4. Réplications refusées

### 4.1 Options évaluées

| Cas mesuré [R] | Part | Seuil 10 % | **25 %** | 50 % | Refus aux deux extrêmes |
|---|---|---|---|---|---|
| R10, R28, R29 | 0 % | bornes | **bornes** | bornes | bornes |
| R18, R19, R20 | 5, 4, 6 % | bornes | **bornes** | bornes | **aucune** |
| R16, 3 000 têtes | 30 à 32 % | aucune | **aucune** | bornes | aucune |
| R15, 60 000 têtes | 33 à 48 % | aucune | **aucune** | bornes | aucune |

R18 remesuré : **18 refus sur 400** (4,5 %) [V].

**Effet du seuil sur la couverture** (percentile, loi vraie, quadratique 20-90 ans)

| Têtes | Seuil | Jeux acceptés avec bornes | 20-24 | 30-39 | 40-64 | Loi vraie sous la borne basse, 20-24 ans |
|---|---|---|---|---|---|---|
| 12 000 | 5 % | 12 % | **83,4** (2,5) | 95,4 | 94,5 | 16,6 % |
| 12 000 | 10 % | 25 % | 90,2 (1,4) | 94,8 | 92,2 | 9,8 % |
| 12 000 | **25 %** | 60 % | **95,3** (0,7) | 93,1 | 93,2 | 4,7 % |
| 12 000 | 50 % | 96 % | 96,7 (0,4) | 91,9 | 93,0 | 3,0 % |
| 50 000 | 5 % | 48 % | 95,0 (1,5) | 94,0 | 94,0 | 5,0 % |
| 50 000 | **25 %** | 86 % | 97,2 (0,9) | 95,6 | 94,6 | 2,8 % |

- Construction d'origine refusée : 27,7 % des jeux à 12 000 têtes, 7 % à 50 000. Ces jeux sont exclus.
- *Pourquoi un seuil strict nuit* : un jeu a peu de refus quand son taux à 20 ans est surestimé par hasard.
- *Pourquoi ne pas aller au-delà* : dans la classe au-dessus de 40 % de refus, la couverture tombe à 87-88 % entre 25 et 39 ans. À 25 %, la masse garantie est de 0,71 au niveau 0,95.

### 4.2 Règle proposée
- **4k ≤ B** : bornes sur les U utiles. Si k > 0, avertissement.
- **4k > B** : bornes, erreurs types et leurs EMC à `NA`, état `non_produite`, avertissement. La construction **n'est pas refusée**, et `x$table` ne change pas.
- Comparaison sur entiers, donc exacte. Le niveau n'entre pas dans le seuil, aucune mesure ne l'appuyant ; il entre dans la masse restituée.
- **Grain** : la table entière, en v1. La chaîne refuse en bloc, et la table unique mêle les sexes.
- Aucun nouveau tirage pour remplacer une réplication refusée.

**Sens du biais, par motif**

| Motif | Effet |
|---|---|
| `lissage_taux_hors_domaine` | réplications à taux très bas aux jeunes âges écartées : borne basse trop haute à ces âges ; effet faible ailleurs |
| `lissage_plage_bornee_sans_exposition` | aux âges de bord, écarte les réplications sans exposition ; sens non établi |
| `positionnement_sans_deces`, `lissage_sans_deces` | écarte les taux nuls : borne basse trop haute |
| autres | sens non établi |

## 5. Domaines, refus, avertissements

**Paramètres, sans défaut**
- `niveau` : double unique, 0 < niveau ≤ 1 − 2⁻⁵².
- `replications` : double unique à valeur entière, de 200 à 100 000, avec `replications * (1 - niveau) / 2 >= 10 - 1e-9`.
- Minimum : 200 à 0,90 ; **400 à 0,95** ; 2 000 à 0,99. À 400, l'EMC d'une borne vaut environ 7 % de la demi-largeur ; à 1 000, 4 % [V].
- La documentation conseille au moins 1 000. Hesterberg conseille 10 000 en routine et rapporte 1 000 d'Efron et Tibshirani (p. 30-31 [V]).

**Refus au plan** (éprouvés aussi par `rejouer_fiche()`)

| Code | Texte |
|---|---|
| `incertitude_sans_table_finale` | L'étape incertitude rejoue la construction de la table finale : une étape qui produit la table construite (lissage ou positionnement) doit figurer au plan, avant elle. |
| `incertitude_replications_invalides` | Le nombre de réplications (replications) doit être un nombre double unique, sans attribut, entier, de 200 à 100 000. |
| `incertitude_replications_insuffisantes` | Au niveau %s, %d réplications laissent moins de 10 réplications au-delà de chaque borne : en déclarer au moins %d. |
| `incertitude_niveau_invalide` | Le niveau des intervalles doit être un nombre double unique, fini, strictement compris entre 0 et 1. |
| `incertitude_methode_non_admise` | La méthode « %s » de l'étape « %s » n'est pas admise sous l'étape incertitude. |
| `incertitude_par_annee` | L'étape incertitude n'est pas mise en œuvre sous une exposition découpée par année. Avec une table de référence sans axe d'année, le positionnement par SMR rend la même table sous par_annee = FALSE. |
| `incertitude_agregats` (matrice des recettes) | Des agrégats ne portent aucune tête à tirer. |
| `incertitude_ponderee` (admission sous montants) | L'étape « incertitude » est refusée : le bootstrap d'une table pondérée par les montants n'est pas spécifié. |

**Refus à l'exécution** : `incertitude_unites_insuffisantes`, « Moins de deux têtes (ou contrats) contribuent à la table d'exposition : aucun rééchantillonnage possible. »

**Avertissements**

| Code (dénombrement) | Texte |
|---|---|
| `incertitude_unite_contrat` (contrats tirés) | Aucun identifiant de tête déclaré : les contrats sont tirés comme s'ils étaient indépendants. Si une même personne a plusieurs contrats, les intervalles sont en général trop étroits. |
| `incertitude_replications_refusees` (k) | %d réplication(s) sur %d refusée(s) par la construction (%s) : les intervalles décrivent les seules réplications acceptées. Entre %s et %s de la loi bootstrap est dans l'intervalle, au lieu de %s. |
| `incertitude_sans_bornes` (k) | %d réplication(s) sur %d refusée(s) (%s), plus d'un quart : aucun intervalle n'est rendu. La table n'est pas modifiée, mais le même plan échouerait souvent sur un portefeuille semblable. Revoir la plage d'âges, la méthode ou le paramètre de lissage. |
| `incertitude_peu_evenements` (tables) | Table(s) lissée(s) sur moins de 600 événements : %s. Constat de simulation : aux âges où les événements sont rares, l'intervalle contient la loi vraie moins souvent que son niveau. |

Le seuil de 600 ne vaut que sous lissage. Il vient d'un seul scénario [H], que #644 confirme ou corrige.

**Statut des bornes**
> « Intervalle percentile du bootstrap par têtes (contrats à défaut), niveau nominal %s : quantiles de type 7 des q_x des réplications utiles. Statut asymptotique quand le nombre de têtes croît, à méthode, plage et paramètre de lissage fixés ; calculé par simulation, erreur Monte-Carlo restituée à part. Aucune couverture n'est garantie. Intervalle âge par âge, non simultané : il ne se combine pas en intervalle d'une espérance de vie ou d'une rente. Il porte sur la table avant marge, conditionnellement à l'acceptation du plan, aux exclusions et aux contrôles des données. Il suppose les têtes indépendantes et la censure non informative. Il ne couvre pas : le biais de lissage, qui ne diminue pas avec l'exposition sous wh_quadratique ; l'écart de forme du positionnement ; l'erreur de la table de référence ; le choix de la loi de fermeture, de ses âges et de ses paramètres déclarés. Aux âges extrapolés, un intervalle étroit reflète la contrainte de la loi, non la connaissance des grands âges. »

*Complément sous LAML* : « Paramètre de lissage rechoisi à chaque réplication ; aucun résultat asymptotique n'est invoqué, seul un constat de simulation l'appuie. »

> **Note du 27/12/2026** (`actuary-approfondi`, consignée par `architect`). Vaut pour ce § 5.
> - *Statut des bornes* : la liste de ce que l'intervalle ne couvre pas gagne « l'évolution future des taux » (proposé par `regulatory-approfondi`, visé par `actuary`).
> - *`incertitude_replications_insuffisantes`* : si le niveau déclaré demande plus de 100 000 réplications, un texte propre demande un niveau d'au plus 0,9998, au lieu de citer un minimum inadmissible.
> - *Seuil de 600 événements* : convention d'avertissement ; contrairement à ce que dit ce § 5, le constat de #644 ne le confirme ni ne l'infirme.

> **Note du 28/12/2026** (consignée par `architect` ; décision d'`actuary-approfondi`, `docs/recherche/2026-12-27-b75-constat-couverture-actuary.md`, § 3 ; code : `abe2f45`, #644). Le texte d'`incertitude_peu_evenements` du tableau ci-dessus n'est plus le seul. Code, condition et nombre inchangés ; la fin du message dépend de `critere_lissage` :
> - `laml` : texte du tableau, inchangé ;
> - tout autre réglage : « Table(s) lissée(s) sur moins de 600 événements : %s. Sous ce réglage du lissage, la couverture de l'intervalle n'a été mesurée sur aucun scénario de moins de 600 événements en moyenne. »
>
> Motif : le constat de simulation que cite le premier texte ne s'appuie que sur des mesures faites sous la LAML ; sous `wh_quadratique`, le constat de couverture ne le confirme pas et va contre lui aux jeunes âges ; sous `wh_poisson` à paramètre déclaré, rien n'est mesuré.

## 6. Contenu de l'étape

**`parametres`** : `replications`, `niveau`, `unite_tiree` (`tete` ou `contrat`), `type_intervalle` (`percentile`), `type_quantile` (7L), `regle_refus` (texte), `statuts`.

**`resultat`**

| Élément, colonne | Type | Classe |
|---|---|---|
| `valeurs` : clés de `x$table`, `age`, `etat` | recopiés | exacte (type) |
| `valeurs$qx`, copie de la table avant marge | double | 1e-3 |
| `valeurs$borne_inf`, `borne_sup`, `emc_borne_inf`, `emc_borne_sup` | double | 1e-3 |
| `valeurs$erreur_type_qx`, `emc_erreur_type_qx`, `erreur_type_ln_intensite`, `emc_erreur_type_ln_intensite` | double | 1e-3 |
| `valeurs$etat_incertitude` : `produite`, `sans_dispersion`, `intensite_infinie`, `non_produite` | character | exacte (type) |
| `replications` (1 ligne) : `demandees`, `utiles`, `refusees`, `refusees_admises` (⌊B/4⌋) | integer | exacte (type) |
| `replications$part_refusee`, `emc_part_refusee`, `masse_min`, `masse_max` | double | 1e-14 |
| `replications$borne_sup_part_refusee` | double | 1e-12 |
| `refus` : `module`, `motif`, `nombre` (0 ligne admise ; tri par module puis motif) | character, integer | exacte (type) |
| `parametres` et leurs échos : `replications`, `niveau` | double | exacte (0) |

- *Pourquoi 1e-3* (classe `optimisation`) : c'est celle de `table/valeurs/qx`, dont tout dérive. Sous une perturbation relative de 2e-14 des expositions de R18, 400 réplications : mêmes 18 rangs refusés, écart au plus 1,1e-11 sur q et 3,7e-11 sur les EMC [V]. 1e-10 laisserait une marge inférieure à 10.
- Un changement du flux aléatoire reste visible par les décomptes exacts et par des écarts de quelques pour cent.

**`diagnostics`** (`integer`) : `unites_tirees`, `unites_plusieurs_observations`, `ages`, `ages_estimation_hors_bornes`.

**Grandeurs restituées** (point 7). **q_x seul en v1.** Espérances et rentes demandent un âge et un taux déclarés, c'est-à-dire la fonctionnelle de #531.

**Rapport figé.** Il lit ces éléments sans calcul : statut ; table visée ; réplications et refus par motif ; EMC, distincte de l'erreur d'estimation ; valeurs par âge. Mentions fixes si l'état est `sans_dispersion` ou `non_produite`, si `unite_tiree` vaut `contrat`, et si la table est fermée.

## 7. Exigences pour l'ADR 0028

1. **Population et ordre** : § 2.
2. **Une réplication ne calcule que ce qui détermine la table avant marge.** Elle ne rejoue ni la sensibilité de la fermeture, ni l'effet de structure, ni l'étape `table_unique` sous `population_regroupee`, ni Kaplan-Meier. Motif : la variante de méthode passe par les mêmes contrôles et peut lever un refus (`objet = "variante"` [V] par lecture), qui compterait à tort comme table refusée.
3. **Admission par méthode**, constante fermée à complétude testée. Valeur proposée : `oui` partout.

| Famille | Valeurs | Appui |
|---|---|---|
| Lissage | `wh_quadratique`, `wh_poisson` (`declare`, `laml`) | couverture mesurée |
| Positionnement | `smr` | couverture mesurée |
| Positionnement | `brass`, `glm_reference` | équivalence seule [R] |
| Fermeture | `denuit_goderniaux`, `kannisto_k1` | couverture mesurée |
| Fermeture | `kannisto_k2`, `coale_kisker` | équivalence seule [R] |
| Table unique | `combinaison_lx` | équivalence seule [R] |
| Table unique | `combinaison_qx`, `population_regroupee` | rien de mesuré : `oui` si le test d'équivalence passe |

4. **Pour #531** : matrice des réplications utiles (lignes de la table avant marge × U), leurs rangs et l'état. Chaque réplication reste entière, pour qu'une rente se calcule réplication par réplication. #531 refuse si l'état est `non_produite`, et hérite de la condition d'acceptation.
5. **Flux** : graine du plan, tirages en séquence, préfixe stable.
6. L'étape ne lit ni ne modifie aucun autre résultat.

> **Note du 26/12/2026** (examen de fond de l'ADR 0028, C2 ; `actuary-approfondi`, consignée par `architect`). Le point 6 est inexact pour la lecture : l'avertissement `incertitude_peu_evenements`, le complément du statut sous LAML et le diagnostic `unites_plusieurs_observations` demandent des valeurs d'autres étapes. L'étape ne **modifie** aucun autre résultat ; elle n'en lit que les valeurs énumérées par l'ADR 0028, points 2.2 et 9.3, qui font foi.

> **Note du 28/12/2026** (décision d'`actuary-approfondi`, validation de la documentation de B75 ; consignée par la session). « λ fixé » (§ 3.2) désigne un λ choisi par la LAML sur la base observée, puis gardé dans les réplications : ce n'est pas un paramètre déclaré. La couverture sous `critere_lissage = "declare"` avec `wh_poisson` n'est pas mesurée ; la ligne « Lissage » ci-dessus se lit ainsi.

## 8. Tests et références

| Cas ou condition | Attendu |
|---|---|
| Poids tous à 1 | exposition et table `identical()` |
| Poids tirés contre base dupliquée, **plan sans variante** : lignes à 1 et plusieurs contrats, stocks, rachat, fermeture, table unique (trois voies) | même issue, même motif ; q_x à la tolérance |
| B puis B′ > B | mêmes B premières réplications |
| Ligne hors période ajoutée | intervalles `identical()` |
| Lignes d'une tête non contiguës | tête tirée d'un bloc ; résultat différent du tirage par contrats |
| Lignes permutées | intervalles différents, `x$table` à sa tolérance |
| Chaîne de substitution, B = 400 : k = 0, 1, 100, 101, 400 | bornes sans avertissement ; bornes et avertissement (1 et 100) ; aucune borne (101 et 400) |
| Erreur ordinaire dans la chaîne | la construction s'arrête |
| Variante de fermeture qui échouerait sur une réplication | réplication utile |
| B = 399 et 400 à 0,95 ; 1 999 et 2 000 à 0,99 ; 199 et 200 à 0,90 | refus, puis admis |
| Formules sur matrice donnée | bornes égales à `quantile(type = 7)` ; EMC recalculées dans le test, à 1e-12 |
| q = 1 à ω ; x_T de Coale-Kisker ; q = 1 partiel ; n = 1 | § 2 |
| SMR, D ≥ 1 000, B = 2 000 | § 9, critère 8 |
| `ETAPES`, matrice, admissions, `TOLERANCES` | complétude |

**R34** : entrée de R30, SMR de R10, niveau 0,90, 200 réplications. La construction passe : 2 838 décès et 2 363 intervalles disjoints, donc des têtes à plusieurs observations [V].

**R35** : plan de R18, niveau 0,95, 400 réplications, environ 18 refus. C'est loin du seuil de 100, donc stable. Mêmes rangs refusés sous perturbation [V] ; entre plateformes [H].

**Durée ajoutée** : environ 2 min pour quatre constructions de chaque plan [H].

> **Note du 27/12/2026** (`actuary-approfondi`, consignée par `architect`). R35 compte **17** réplications refusées, non environ 18, sous la graine de R18 (test de `tests/test_reproductibilite.R`, `c57b1ef`).

## 9. Corrections à apporter

1. **#643, critère 6, et plan § 1.78.** « `par_annee = TRUE` toujours refusé par les étapes productrices » est **faux** : SMR l'admet et rend une table [V]. D'où le refus propre `incertitude_par_annee`.
2. **#643, critère 2.** L'équivalence se teste contre le plan **sans variante** de fermeture.
3. **#643, critère 8.** 1/√D n'est pas la valeur exacte. Rapport moyen mesuré : 1,018 à 37 décès, 1,006 à 110, 1,001 à 441, avec une dispersion d'un jeu à l'autre. Comparer à **√Σ_h(d_h − θ̂a_h)² / D**, d_h et a_h étant les décès et l'attendu de la tête h. Tolérance de 5 % à B = 2 000. Écart mesuré : au plus 1,2 % autour de 100 et 400 décès (B = 20 000), 2,4 % à 2 600 (B = 2 000) [V].

## 10. Constat de couverture de #644 (hors CI)

Script `tests/mesures/constat_couverture_bootstrap.R`, par le code du moteur, générateur du § 3.1, B = 400, niveau 0,95.

| Scénario | Jeux | Référence (percentile, %) | Durée [H] |
|---|---|---|---|
| C1 SMR, 2 100 têtes | 1 000 | 94,3 | 50 min |
| C2 quadratique 40-90, 12 000 têtes | 500 | 94,2 ; 94,2 ; 93,6 ; 91,0 | 1 h |
| C3 quadratique 20-90, 12 000 têtes, à refus | 500 | descriptif, avec et sans seuil | 1 h |
| C4 plusieurs contrats, décès, avec puis sans `id_tete` | 500 | 95,6 ; 80,7 | 50 min |
| C5 LAML 20-90, 12 000 têtes | 100 | descriptif | 3 h |

- **Arrêt** : jeux fixés d'avance. Sur C1, C2 et C4 (7 comparaisons), arrêt si l'écart à la référence dépasse 3 fois √(EMC² + EMC_réf²), chaque EMC étant l'écart type entre jeux divisé par la racine du nombre de jeux. Fausse alarme au plus d'environ 2 %. Aucune relance sous une autre graine.
- **Restituer** : jeux refusés d'origine, parts refusées, couverture par tranche avec EMC, cible vraie et cible moyenne.
- **Graines** : à prendre dans la plage réservée 22 540 000 à 22 549 999, en évitant 22 549 001, déjà employée hors dépôt.

> **Note du 27/12/2026** (`actuary-approfondi`, consignée par `architect`). Fixé avant tout passage ; fait foi : en-tête de `tests/mesures/constat_couverture_bootstrap.R` (`8f18fcc`).
> - *C4* : références remplacées, **94,2** (EMC 0,3) par têtes et **78,9** (EMC 0,6) par contrats, calculées hors du moteur sur le plan du script (1, 2 ou 3 contrats, probabilités 0,4, 0,3 et 0,3 ; 2 100 têtes).
> - *C2 et C3* : lissage de R15 (z = 3, h = 10⁴, pondération par l'exposition). *C5* : lissage de R16 (z = 3, λ dans [1 ; 10¹²]).
> - *C2* : EMC de référence prise à 0,8 point, borne haute du § 3.2 ; un écart inférieur à 2,4 points n'y est pas détecté.

## 11. Surface documentaire et sources

**Documentation** : aléa et graine ; plan ; exposition (`tete`) ; section nouvelle ; statut de `wh_quadratique` ; fermeture ; rapport figé ; références et tolérances ; catalogues. Hors LaTeX : `CONTEXT.md`, README.

| Source | Emploi | Statut |
|---|---|---|
| Gross et Lai (1996), *Statistica Sinica* 6(3), 509-530 | tirage d'unités entières sous troncature et censure | [R] ; hôte refusé (403), non relue |
| Horowitz, arXiv:1809.04016 | cadre asymptotique | [V] |
| Derumigny, Girard, Guyonvarch, arXiv:1904.07111 | percentile d'un rapport | [V] |
| Hesterberg, arXiv:1411.5279 | nombre de réplications, propriétés du percentile | [V] |
| Efron et Tibshirani (1993) | — | [R] par Hesterberg |
| Bootstrap d'une table lissée à paramètre rechoisi | — | **non trouvé** |

---

# Décisions du mainteneur (étape P)

**D1. Que faire quand une partie des rejeux échoue ?** Le bootstrap refait la table des centaines de fois ; certains essais échouent, par exemple avec un taux négatif à 20 ans.
- **(a) Recommandé : intervalles jusqu'à un quart d'échecs, avec un avertissement.** R18 à R20 ont leurs intervalles ; R15 à 60 000 têtes et R16 à 3 000 têtes n'en ont pas.
- (b) Limite à 10 % : mêmes cas, mais on ne garde que les portefeuilles « chanceux ». Vers 20 ans, l'intervalle est juste 90 fois sur 100 au lieu de 95.
- (c) Limite à 50 % : tous les cas ont des intervalles, moins fiables au-delà de 40 % d'échecs, et R15 oscille autour du seuil.

**D2. Et au-delà de la limite ?**
- **(a) Recommandé : la table est rendue sans intervalle, avec un avertissement au rapport.** L'échec reste visible.
- (b) Refuser la construction : l'utilisateur retirerait l'étape et obtiendrait la même table, sans trace du problème.

**D3. Combien d'essais au minimum, au niveau 95 % ?**
- **(a) Recommandé : 400 exigés, 1 000 conseillés** (400 : 7 % d'imprécision sur la demi-largeur).
- (b) 1 000 exigés : 4 % d'imprécision, R34 et R35 deux à cinq fois plus longues.

**D4. Corriger les critères 2, 6 et 8 de #643 (§ 9) ?**
- **(a) Recommandé : oui.** Le critère 6 repose sur un fait inexact ; le 8 échouerait parfois sans erreur de code.
- (b) Non : tests instables, et cas `par_annee` sans refus propre.
