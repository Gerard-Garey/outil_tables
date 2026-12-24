# Couverture des intervalles du taux pondéré par les montants : avis sur l'étape (4) de #627 (B72)

> *Rapport de l'agent `actuary-approfondi` (IA), 24 décembre 2026. Porte sur `constat_couverture_ponderation.R` (passage complet, script `eea8e9d5…`, `R/brut.R` `3483c54c…`, tous deux inchangés depuis), sur le relevé `asht` et sur `test_ponderation_fay_feuer.R`. Aucune simulation relancée.*

**Visa de l'étape (4) : accordé, sans correction de code.** La règle d'arrêt fixée d'avance ne se déclenche pas : partie E égale aux valeurs attendues, 0 dépassement sur 18 en partie A (écart maximal 1,8 EMC de la différence). EMC : erreur de Monte-Carlo.

## 1. Minimum de Fay-Feuer, taux croissant avec le montant : citer 95,64

- **Oui, citer la valeur remesurée**, avec son scénario : 1 % des têtes à 100, 1 000 décès attendus, g = +0,3 ; 95,64 %, EMC 0,14.
- L'écart est compatible avec le hasard. Mon prototype donnait 95,85 sur le même scénario, soit 1,0 EMC de la différence. L'ancienne plage (95,8 à 96,0) est un minimum sur une grille, sans scénario consigné : ne plus la citer.
- **Ne pas écrire que c'est le minimum de l'intervalle.** La sommation donne 95,04 à montants égaux, et 98,60 pour un niveau de 99 %. Écrire : « aucune couverture simulée sous 95 % dans les 74 scénarios des parties A′ et B ; des cas de couverture inférieure au niveau sont connus ».

## 2. Biais de +5,00 % : le dire, en documentation seulement

**Ce n'est pas un défaut.** C'est le biais à effectif fini d'un quotient : quand une tête à gros montant décède tôt, D^w monte et E^w baisse ensemble. Au premier ordre, avec c_i la durée d'observation prévue :

biais relatif ≈ Σ w_i² A_i / (Σ w_i E[E_i] · Σ w_i E[D_i]), où A_i = (1 − e^(−mu_i c_i)(1 + mu_i c_i)) / mu_i.

Ce calcul, fait sans tirage, donne **+4,75 %** pour ce scénario. Il s'accorde avec les 26 scénarios : écart maximal 2,1 EMC, somme des carrés 29,0 pour 26 termes. À intensités égales et modérées, il vaut environ la moitié de Σ(w_i c_i)² / (Σ w_i c_i)².

**Phrase pour `docwriter`** :

> Le taux pondéré est convergent, mais il n'est pas sans biais à effectif fini : le biais est positif au premier ordre et dépend de la concentration des montants exposés. Il est négligeable quand aucune tête ne domine (+0,12 %, EMC 0,10, pour 500 têtes de même montant) et atteint +5,0 % (EMC 0,48 ; +4,75 % par le calcul au premier ordre) pour 500 têtes dont cinq portent un montant cent fois plus élevé et une intensité plus forte. Il reste faible devant la largeur des intervalles, qui est alors d'environ deux fois le taux.

Le statut du moteur dit « convergent » et n'annonce pas l'absence de biais : il reste vrai. Aucun changement de code.

## 3. M1183 tient

- **Log-normal seul : exclu.** Sa couverture tombe à 22,3 % (partie A) et à 3,1 % (partie A′).
- **Fay-Feuer seul : insuffisant.** Il est souvent trop large pour servir : largeur de 48,6 fois le taux pour Pareto à 100 décès. Dans le régime asymptotique, le log-normal est plus étroit et proche du niveau (log-normaux σ = 1, 1 000 décès : 94,84 %, largeur 0,20 contre 0,26).
- **« Aucun seuil » est confirmé.** À w_M²/Var = 0,38, le log-normal couvre 90,5 % dans un scénario ; à 0,82, il couvre 94,9 % dans un autre.
- Rien n'est à rouvrir auprès du mainteneur : une information suffit.

## 4. Appel à `asht` : découpage correct

- **Principe** : chaque palier de montant est un terme de la somme pondérée de Poisson. Une tête passée de 3 500 à 500 avant son décès donne x = 0 au poids 3 500 et x = 1 au poids 500.
- **Code lu** (`wspoissonTest`, `wmtype = "max"`) : y = Σwx, v = Σxw², w_M = max(w) sur **tous** les termes. Un terme à x = 0 n'agit donc que par le maximum. Omettre les paliers plus petits est sans effet.
- **Le cas est discriminant** (B, 52 ans) : 14 708,8 avec le second terme, valeur du relevé ; 7 316,7 si seuls les poids des têtes décédées entrent.
- **Portée** : la formule et son branchement. Les deux programmes appellent `stats::qgamma()` ; l'indépendance numérique vient du calcul par série de `test_ponderation_montants.R`. Le jeu ne contient ni décès sans exposition, ni décès le jour d'une nouvelle entrée : d'autres tests les couvrent.

## 5. Chiffres que `docwriter` peut citer

Niveau 95 % sauf mention. FF : Fay-Feuer ; LN : log-normal. Entre parenthèses : EMC, en points.

| Cas | FF | LN | Largeur FF / LN | Statut |
|---|---|---|---|---|
| Montants égaux, 100 décès attendus | 95,47 | 94,91 | 0,40 / 0,39 | couverture : sommation (approximation numérique) ; largeur : simulation |
| Montants égaux, 300 | 95,04 | 94,70 | – | sommation |
| Montants 0,01 et 1, moyennes 300 et 4,35, **niveau 99 %** | **98,60** | – | – | sommation |
| Log-normaux σ = 1, 10 | 99,20 (0,04) | 89,58 (0,15) | 13,2 / 1,69 | constat de simulation, R = 40 000 |
| σ = 1, 100 | 98,88 (0,05) | 93,85 (0,12) | 1,47 / 0,61 | idem |
| σ = 1, 1 000 | 98,14 (0,07) | 94,84 (0,11) | 0,26 / 0,20 | idem |
| σ = 2, 100 | 99,77 (0,02) | 80,59 (0,20) | 16,8 / 1,09 | idem |
| σ = 2, 1 000 | 99,61 (0,03) | 88,61 (0,16) | 1,77 / 0,53 | idem |
| Pareto 1,2, 100 | 99,94 (0,01) | 64,86 (0,24) | 48,6 / 0,69 | idem |
| Pareto 1,2, 1 000 | 99,93 (0,01) | 71,12 (0,23) | 4,78 / 0,46 | idem |
| 1 % des têtes à 100, 30 | 99,64 (0,03) | **22,35** (0,21) | 6,15 / 0,38 | idem |
| Minimum en A′, g = −0,3 | 98,22 (0,09) ; σ = 1, 1 000 | 48,38 (0,35) ; 1 % à 100, 100 | – | constat de simulation, R = 20 000 ; minimum sur une grille |
| Minimum en A′, g = +0,3 | **95,64** (0,14) ; 1 % à 100, 1 000 | **3,12** (0,12) ; 1 % à 100, 3 | – | idem |
| Modèle de survie, 26 scénarios | de 95,75 (0,20) à 99,94 (0,02) | de 49,07 (0,50) à 95,28 (0,21) | – | constat de simulation, R = 10 000 |
| Variance estimée / empirique, mêmes scénarios | 0,971 à 1,032 | – | – | idem |
| Biais relatif maximal, mêmes scénarios | +5,00 % (0,48) ; calcul +4,75 % | – | – | constat ; approximation du premier ordre |
| Carrés par contrat, deux contrats par tête clos ensemble | 83,4 à la limite | 83,4 à la limite | – | résultat asymptotique : 2Φ(1,96/√2) − 1 |
| `asht` 1.0.3 contre moteur, 16 cas | écart relatif ≤ 8,9e-16 | non couvert | – | contre-vérification de la formule, non de la couverture |

**Règles de citation**
- Toujours donner le scénario et le statut. Les largeurs sont des **médianes**, rapportées au taux.
- L'EMC n'est pas l'erreur d'estimation d'un taux.
- Ces chiffres remplacent ceux de la spécification de #623 et du § 10 de l'avis (0′).
- Ne jamais écrire « exact », « garanti » ni « couverture au moins égale au niveau ».

## Retour

- **Statut** : `complet`.
- **Résultat** : étape (4) visée sans correction. Citer 95,64 ; dire le biais en documentation ; M1183 maintenue ; découpage de l'appel à `asht` correct.
- **Preuves**
  - *Vérifiées* : sortie complète du constat lue ; empreintes du script et de `R/brut.R` égales aux fichiers actuels ; code de `wspoissonTest` lu et exécuté sur le cas B, 52 ans ; biais au premier ordre calculé (`/tmp/claude-0/s/133691449169/scratchpad/actuary_4/biais.R`).
  - *Hypothèses* : aucune.
  - *Non vérifiées* : écart de 8,9e-16 et batteries, rapportés par la session ; constat non refait sur la plateforme de référence.
- **Informations manquantes** : article de Fay et Feuer (1997), toujours non lu. Citer la formule d'après Nonomiya (2026, prépublication) et `asht`.
- **Décisions non résolues** : aucune.
- **Critères déclenchés** : aucun. Aucun résultat du moteur ne change.
- **Prochaine action recommandée** : verser cet avis et commiter l'étape (4) ; passer à (R) avec R32 ; donner à `docwriter` les §§ 1, 2 et 5.
