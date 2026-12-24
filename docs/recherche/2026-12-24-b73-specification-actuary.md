# Positionnement, fermeture et validation pondérés par les montants : complément de spécification (B73, étape (0′))

> *Rapport de l'agent `actuary-approfondi` (IA), 24 décembre 2026, pour #632, #633 et #628. Lecture seule sur `eb10c2a`. Mesures : R 4.3.3, copie `git archive`, hors plateforme de référence.*

Marques : **[V]** vérifié (mesure exécutée ou texte lu), **[D]** démontré ici, **[H]** hypothèse ou convention, **[NV]** non vérifié. EMC : erreur de Monte-Carlo. FF : Fay-Feuer. LN : log-normal.

## 0. Conclusions

1. **Sous-groupes sous `positionnee` : intervalle justifié, pas `NA`.** Le plan dit que les bornes actuelles « ne se transposent pas ». Elles se généralisent : à montants égaux, la forme proposée redonne les bornes binomiales du moteur (écart relatif au plus 1,1e-15) **[V]**. Restent `NA` les sous-groupes de plusieurs segments.
2. **SMR agrégé : l'identité de structure est démontrée**, mais B72 n'a pas couvert tout le domaine utile. L'étape (6) est requise ; elle est courte.
3. **Un défaut à prévenir** : la garde `ponderation_hors_plage`, par cellule, ne suffit pas après agrégation. Une borne infinie sort sous un état défini **[V]**.
4. **Neuf corrections** aux formes et aux critères : § 10.
5. **Une question au mainteneur** : § 11.

## 1. Q1 : sous-groupes sous `positionnee`

### 1.1 Ce qui est estimé
Segment s, sous-groupe b, reste du segment r. Λ : montants d'événements espérés. A : attendus pondérés sous la référence, A = Σ E^w μ̃.

- π = A_b / A_s ; x = D^w_b / D^w_r.
- Rapport restitué : R_b = D^w_b / (θ^w A_b) = x / ((1 + x) π).
- Cible : ρ_b = (Λ_b / A_b) / (Λ_s / A_s), rapport de la mortalité en montants du sous-groupe à celle du segment. ρ_b = 1 si la forme de la référence est juste.

R_b est compris entre 0 et 1/π. L'intervalle porte sur l'**écart de forme**, non sur le niveau de la table.

### 1.2 Dépendance et variance [D]
- **Cellules d'une même tête.** Pour des cellules disjointes c et c′, les martingales M_c = ∫ W 1_c (dN − Yμ dt) ont une covariation prévisible nulle. Une tête présente dans plusieurs cellules n'y crée donc aucune covariance. **[V]** Corrélation entre b et r au plus 0,029 en valeur absolue sur 36 scénarios (EMC 0,014).
- **Sous-groupe et segment.** D^w_s contient D^w_b. On raisonne sur b et r, disjoints. Avec D_s = D^w_s, à exposition fixe :
  - Var(D^w_b − π D_s) = (1 − π)² Var_b + π² Var_r ;
  - au premier ordre, Var(ln R_b) = (1 − F)² (V_b / D_b² + V_r / D_r²), F = D_b / D_s, V = somme des carrés des montants.
- **Résultat asymptotique.** Si le plus grand montant au carré est négligeable devant la variance, dans b et dans r, ln x est asymptotiquement normal et la couverture tend vers le niveau.

### 1.3 Formule
y, v, w : D^w, V et plus grand montant, pour b (indice 1) et pour r (indice 2). α = 1 − niveau. Formes et échelles :
- g(y, v) : forme y²/v, échelle v/y ;
- h(y, v, w) : forme (y + w)²/(v + w²), échelle (v + w²)/(y + w).

| Borne sur x | Numérateur | Dénominateur | Ordre |
|---|---|---|---|
| FF inférieure | g(y₁, v₁) | h(y₂, v₂, w₂) | α/2 |
| FF supérieure | h(y₁, v₁, w₁) | g(y₂, v₂) | 1 − α/2 |
| LN | x exp(∓ z √(v₁/y₁² + v₂/y₂²)) | | |

Quantile d'un quotient de deux gamma (a₁, e₁) et (a₂, e₂) : (e₁/e₂) · q/q′, avec q = `qbeta(p, a1, a2)` et q′ = `qbeta(p, a2, a1, lower.tail = FALSE)`. Pour l'ordre 1 − α/2 : `qbeta(alpha/2, a1, a2, lower.tail = FALSE) / qbeta(alpha/2, a2, a1)`.

Chaque borne en x devient ρ = x / ((1 + x) π).

**Cas limites**
- y₁ = 0 : rapport 0, FF inférieure 0, LN `NA`.
- y₂ = 0 : FF supérieure = 1/π, LN `NA`.
- Les deux nuls : impossible, le segment est refusé (`positionnement_sans_deces`).

**[V]** Recoupement par intégration numérique : 0,025 dans chaque queue, sur deux cas.

### 1.4 Couverture mesurée (95 %, constat de simulation)

| Plan | FF | LN |
|---|---|---|
| Exposition fixe, 78 scénarios, R = 20 000 | de 95,05 (EMC 0,15 ; montants égaux) à 100 | de 43,3 à 95,7 |
| Survie, 36 scénarios, R = 5 000, EMC 0,31 à 95 % | de 95,5 à 100 | de 72,9 à 95,3 |
| Carrés par contrat, têtes à 1, 2 ou 3 contrats clos ensemble | **86,6** (96,1 par tête) | 85,7 (94,9 par tête) |

- Aucune couverture FF sous 95 % dans ces scénarios. Ne pas écrire « garantie ».
- Contrepartie : à petits effectifs et montants dispersés, FF occupe presque tout [0, 1/π]. C'est une information vraie.
- Aucun seuil.

### 1.5 Sorties par sous-groupe

| Sous-groupe | Rapport | Bornes | État |
|---|---|---|---|
| Partie d'un seul segment | oui | FF et LN | `produite` |
| Segment entier, ou réunion de segments entiers | 1 | `NA` | `contraint_par_positionnement` |
| Plusieurs segments, l'un au moins partiel | oui | `NA` | `bornes_non_definies` |
| Aucune cellule retenue | `NA` | `NA` | `aucune_cellule_retenue` |

La détection des segments entiers reste `segments_complets()`, par décompte. Un sous-groupe de plusieurs segments n'a pas de forme FF établie. Donner le log-normal seul contredirait M1183.

**Sources.** Fay (1999), *Commun. Statist. Theory Methods* 28(9), 2141-2160, et Tiwari, Li et Zou, *J. Data Science* 8, 471-482 (sous-région rapportée à sa région), traitent ce problème d'après des extraits de moteur de recherche. **Repérées, non lues** : réseau refusé. Ne pas leur attribuer la formule ; elle est dérivée ici.

## 2. Q2 : autres relations, et ratio en nombres

**Tables nouvelles de `validation`, sous le rôle seulement**
- `resultat$cellules_ponderees` : clés, `age`, `annee` si présente, `tranche_age`, les quatre colonnes de l'exposition (E^w, D^w, V, w_M), `attendus_ponderes`, `etat`. Sous `positionnee`, `attendus_ponderes` = θ^w E^w μ̃.
- `resultat$rapport_pondere` : une ligne, ensemble des cellules retenues.
- `resultat$sous_groupes_ponderes` : mêmes lignes, dans le même ordre, que `sous_groupes`.

Colonnes des deux dernières : `evenements`, `evenements_ponderes`, `attendus_ponderes`, `somme_carres_montants`, `montant_maximal`, `rapport_oa`, `borne_inf_fay_feuer`, `borne_sup_fay_feuer`, `borne_inf_asymptotique`, `borne_sup_asymptotique`, `concentration_montant`, `deces_effectifs`, `etat`. `sous_groupes_ponderes` ajoute `part_attendus` (π) et `concentration_montant_reste`, `NA` hors `positionnee` à un segment partiel.

| Relation | Bornes pondérées | État |
|---|---|---|
| `independante` | `taux_poisson_pondere(D, D^w, A^w, V, w_M, niveau)` | `produite` |
| `ajustee_hors_outil` | `NA` | `ddl_non_etabli` |
| `positionnee`, ensemble | `NA`, rapport 1 | `contraint_par_positionnement` |
| `positionnee`, sous-groupes | § 1.5 | § 1.5 |

**Ratio en nombres**
- **`independante` et `ajustee_hors_outil` : oui.** La table validée est la référence, non la table pondérée. `smr/observes`, `attendus`, `smr`, `ecart` et, sous `independante`, les deux bornes exactes sont `identical()` à la construction sans le rôle. Même principe que `poisson` à côté de `poisson_pondere`.
- **`positionnee` : non.** O / (θ^w A) mêle les deux mesures et n'apporte rien : pour un segment, il vaut θ/θ^w, lisible dans `smr` et `smr_pondere`.

**Tables en décomptes sous le rôle**

| Élément | `independante` | `ajustee_hors_outil` | `positionnee` |
|---|---|---|---|
| `statistiques`, `smr/observes` | produite | produite | produite |
| `smr/attendus`, `smr`, `ecart` | produites | produites | `NA` (a) |
| `smr`, bornes exactes | produites | `NA`, `ddl_non_etabli` | `NA` (a) |
| toutes les autres lignes | `NA` (a) | `NA` (a) | `NA` (a) |
| `sous_groupes`, `observes` | produite | produite | produite |
| `sous_groupes`, attendus, SMR, bornes | produits ; p `NA`, état (b) | comme sans le rôle | `NA` (a) |
| `cellules`, `attendus` | produite | produite | `NA` |
| `cellules`, résidus et `fluctuation_*` | `NA` | `NA` | `NA` |

(a) état `non_calcule_sous_ponderation`. (b) état `tests_non_calcules_sous_ponderation`. `aucune_cellule_retenue` l'emporte.

- `taux_brut` et `probabilite_brute` : inchangées. `smr_positionnement` vaut θ^w, `taux_positionne` vaut θ^w μ̃.
- `sequences_runs` : zéro ligne, mêmes colonnes. `tirages_effectues` : `0L`.
- Le statut de chaque ligne à l'état (a) est remplacé par le texte `non_calcule` (§ 7).

## 3. Q3 : couverture du SMR agrégé

**À exposition fixe [D].** Une borne de θ^w vaut B(D, D^w, V, w_M) / A^w. Elle couvre θ si et seulement si B encadre θA^w = E[D^w]. La couverture ne dépend donc que de la loi de (D, D^w, V) et de w_M, c'est-à-dire des couples (montant w_j, espérance m_j). Réunir des cellules change m_j en θ Σ_c E_jc μ̃_c et ne crée aucune loi nouvelle : tout agrégat est une cellule de mêmes (w_j, m_j).

**Sous le modèle de survie [D].** Pour une tête d'intensité θ μ̃(t), le temps opérationnel ∫ μ̃ dt donne une intensité constante θ et une durée d'observation égale à la force de référence cumulée. L'agrégat est exactement une cellule de B72, à durées cumulées.

**Ce que l'identité ne donne pas.** La force cumulée peut dépasser 1, alors que B72 s'arrête à 0,30. Les montants peuvent aussi croître avec l'âge. **[V]** Prototype (36 scénarios, force cumulée moyenne 0,22 et 1,31, montants croissant avec l'âge compris) :
- FF de 94,7 à 99,7 ; LN de 58,8 à 95,5 ;
- le minimum FF, 94,7, est à montants égaux, à 1 EMC du niveau ;
- biais relatif de θ^w jusqu'à +7,2 % (500 têtes, dont cinq à montant centuple et plus exposées).

**Table estimée.** Sous `positionnee`, la question est celle du § 1. En zone fermée, l'intervalle est pris à table fixée : § 4.

**Verdict** : M1183 vaut pour le SMR agrégé. Étape (6) requise, surtout pour la forme du § 1.

**Plan du constat.** Script `tests/mesures/constat_couverture_rapport_pondere.R` ; les fonctions du moteur, jamais une copie ; niveau 95 %.

| Partie | Contenu | R | Arrêt |
|---|---|---|---|
| I | sans aléa : montants égaux (1, 100, 1/3), bornes FF du § 1 contre binomiales | – | écart relatif > 1e-12 |
| A | exposition fixe : montants de B72, π = 0,1 et 0,5, 30, 100 et 1 000 décès, g = 0, ±0,3 (78 scénarios) | 20 000 | (1) et (2) |
| B | survie : 500 et 3 000 têtes, forces cumulées 0,22 et 1,31, cinq répartitions, g = 0 et 0,3 (36 scénarios) ; SMR agrégé et sous-groupe | 10 000 | (2) |

1. Sur 20 scénarios à g = 0, couverture LN : arrêt si |c − c_réf| > 3 √(c_réf (100 − c_réf)(1/R + 1/20 000)). Fausse alarme au plus 5,4 % environ.
2. FF : arrêt si c + 3 EMC < 94,5, dans tout scénario. Repli : bornes `NA` pour tous les sous-groupes sous `positionnee`, retour au mainteneur.

R est fixé d'avance ; aucune relance sous une autre graine. c_réf (LN) :

| Montants | 100 décès, π 0,1 | 100, π 0,5 | 1 000, π 0,1 | 1 000, π 0,5 |
|---|---|---|---|---|
| égaux | 95,64 | 95,11 | 95,19 | 94,69 |
| log-normaux σ = 1 | 90,17 | 93,53 | 94,17 | 94,65 |
| σ = 2 | 73,75 | 84,85 | 85,70 | 91,62 |
| Pareto 1,2 | 80,50 | 86,09 | 82,35 | 90,78 |
| 1 % à 100 | 77,45 | 83,88 | 63,47 | 92,86 |

**Graines** : partie A, 22 521 000 + k (k = 1 à 78) ; partie B, k = 201 à 236 ; essai court, + 500. Déjà employées par le présent avis, à ne pas reprendre : 22 529 001 à 22 529 078, 22 529 201 à 22 529 236, 22 529 900 à 22 529 903.

## 4. Q4 : zone fermée

Deux tables nouvelles dans `etapes/fermeture/resultat` :
- **`observations_ages_ponderees`** : clés, `age`, `etat`, `evenements`, les quatre colonnes pondérées, `attendus_ponderes` = E^w_x · (−ln(1 − q_x)) sur la table finale, `rapport_oa`, `etat_observation` (`produite`, `exposition_nulle`, `fin_de_table`).
- **`observations_groupes_ponderees`** : `groupe`, `ages`, `age_min`, `age_max`, puis les colonnes de `rapport_pondere`.

Trois groupes par segment :

| Groupe | Contenu | État |
|---|---|---|
| `remplacee`, `extrapolee` | comme aujourd'hui, en montants ; bornes par `taux_poisson_pondere()`, w_M au maximum | `produite`, `ensemble_vide`, `attendus_nuls` |
| `au_dela_fin_table` | âges > ω : D^w, E^w (colonne `exposition_centrale_ponderee`), V, w_M ; attendu, rapport et bornes `NA` | `sans_attendu`, ou `ensemble_vide` |

- À ω, l'attendu est `NA` (q = 1). Les montants de cet âge restent visibles dans la table par âge et n'entrent dans aucun groupe, comme aujourd'hui.
- Tables en décomptes : `evenements` et expositions conservés ; `attendus`, `rapport_oa` et bornes `NA`. L'état `produite` (et `attendus_nuls` pour un groupe) devient `non_calcule_sous_ponderation`. `evenements_au_dela_fin_table` et `exposition_au_dela_fin_table` sont inchangés.
- Statut : asymptotique, à table fixée. L'incertitude de θ^w n'y est pas comptée.

## 5. Q5 : échelle monétaire

**`PLAGE_ATTENDUS` ne s'applique pas à A^w.** `attendus_cellules()` reste appelée sur les décomptes, dont l'attendu ne dépend pas de l'unité monétaire. Son refus et ses états restent identiques. Les cellules retenues sont les mêmes en nombres et en montants [D] : après la garde de l'ADR 0027 (point 7.2), E^c > 0 équivaut à E^w > 0.

**Garde nouvelle, après agrégation.** **[V]** Deux cellules admises (D^w = 1,2e154 chacune) donnent des bornes FF infinies sous l'état `defini`. Deux autres donnent une concentration infinie.

Refus `ponderation_hors_plage`, module de l'étape, pour chaque groupe où A^w > 0, si l'une de ces conditions est vraie :
1. A^w non fini ou inférieur à `.Machine$double.xmin` ;
2. (D^w + w_M)² ou ((D^w + w_M) / A^w)² non fini ;
3. D ≥ 1, et V < `.Machine$double.xmin` ou w_M² / V non fini ;
4. sous `positionnee`, 1/π non fini.

`details` : `grandeur`, `valeur`. L'invariance par changement d'unité vaut hors de ces refus, inatteignables par une base plausible.

**Identité des montants** : D^w retenu + sans attendu + hors plage d'âges = total, à 1e-12 en relatif, sinon erreur de programmation. Diagnostics ajoutés : `evenements_ponderes_sans_attendu`, `evenements_ponderes_hors_plage`, `evenements_ponderes_total`.

## 6. Q6 : jeu d'exemple et quatre jeux d'identifiants

**Jeu** : celui de l'avis du 23/12/2026, § 6 (K1 à K8, période 2021-2022, âges 51 et 52), plus `sexe` : T1, T2 et T5 = H ; T3, T4 et T6 = F. **Ligne répétée** : K2. **Référence** : table « ensemble », q̃₅₁ = 1 − e^(−0,365), q̃₅₂ = 1 − e^(−0,73). Donc A^w₅₁ = jours pondérés × 0,001 et A^w₅₂ = jours pondérés × 0,002.

**Configurations**

| `id_tete`, `id_contrat` | Sans répétition | K2 répétée |
|---|---|---|
| oui, oui | **a** | refus `ligne_invalide`, motif `contrat_duplique`, 2 lignes |
| oui, non | **a** | **b** ; `ponderation_lignes_identiques` |
| non, oui | **c** ; `unite_contrat`, `ponderation_unite_contrat` | même refus |
| non, non | **c** ; mêmes avertissements | **d** ; mêmes avertissements, répétition **non signalée** |

Si `contrat_duplique` est exclu par règle, les **deux** lignes K2 partent : D^w₅₂ = 1 100, V₅₂ = 1 010 000, jours pondérés 195 830 et 345 550.

**Base calculée à la main.** **[V]** Calcul jour par jour hors moteur, égal au moteur sur les cas construits, sans segmentation et par sexe.

| Cellule | Grandeur | a | b | c | d |
|---|---|---|---|---|---|
| H, 51 | jours ; D | 730 ; 0 | 730 ; 0 | 914 ; 0 | 1 098 ; 0 |
| | jours pondérés ; w_M | 107 660 ; 200 | 116 860 ; 200 | 107 660 ; 200 | 116 860 ; 200 |
| H, 52 | jours ; D | 819 ; 2 | 819 ; 2 | 1 000 ; 3 | 1 181 ; 4 |
| | jours pondérés ; D^w | 329 350 ; 1 150 | 338 400 ; 1 200 | 329 350 ; 1 150 | 338 400 ; 1 200 |
| | V ; w_M | 1 022 500 ; 1 000 | 1 040 000 ; 1 000 | 1 012 500 ; 1 000 | 1 015 000 ; 1 000 |
| F, 51 | jours ; D ; jours pondérés ; D^w ; V ; w_M | 883 ; 1 ; 97 370 ; 40 ; 1 600 ; 240 | idem | idem | idem |
| F, 52 | jours ; D ; jours pondérés ; w_M | 455 ; 0 ; 25 250 ; 240 | idem | idem | idem |

Sans segmentation : sommes, w_M au maximum (240 à 51 ans, 1 000 à 52).

**Sans segmentation, âges 51-52** : `smr_pondere`, et `rapport_pondere` sous `independante`

| | a | b | c | d |
|---|---|---|---|---|
| D ; D^w | 3 ; 1 190 | 3 ; 1 240 | 4 ; 1 190 | 5 ; 1 240 |
| A^w | 914,23 | 941,53 | 914,23 | 941,53 |
| V | 1 024 100 | 1 041 600 | 1 014 100 | 1 016 600 |
| θ^w | 1,3016418188 | 1,31700529988 | 1,3016418188 | 1,31700529988 |
| FF inf. | 0,0785018380342 | 0,0916114478734 | 0,0802500139279 | 0,096374827104 |
| FF sup. | 6,26772125138 | 6,1434370359 | 6,25649113879 | 6,11636439008 |
| LN inf. | 0,245826152357 | 0,262423019719 | 0,247839713097 | 0,267584256064 |
| LN sup. | 6,89215288203 | 6,60956863381 | 6,83615794771 | 6,48208151495 |
| Concentration | 0,976467141881 | 0,960061443932 | 0,986096045755 | 0,983671060397 |
| Décès effectifs | 1,38277511962 | 1,47619047619 | 1,39641061039 | 1,51249262247 |
| SMR en nombres | 0,720980533526 | 0,720980533526 | 0,849798172934 | 0,951837045498 |

**Sous-groupes, `independante`**

| | a | b | c | d |
|---|---|---|---|---|
| 51 : rapport | 0,195093400966 | 0,186715212622 | = a | = b |
| 51 : FF | 0,00493933726465 ; 4,47634986441 | 0,00472721990091 ; 4,28411526257 | = a | = b |
| 51 : LN | 0,0274815381346 ; 1,38498198005 | 0,0263013572503 ; 1,32550462293 | = a | = b |
| 52 : rapport | 1,62154540327 | 1,64993812732 | 1,62154540327 | 1,64993812732 |
| 52 : FF | 0,083672504452 ; 8,03698025193 | 0,0998063109492 ; 7,91093185069 | 0,0856717205712 ; 8,02243979664 | 0,105359099567 ; 7,8757331608 |
| 52 : LN | 0,2893831278 ; 9,08625708368 | 0,311950327087 ; 8,72669648853 | 0,291838194618 ; 9,00981963073 | 0,318297209566 ; 8,55268517023 |

**Sous-groupes, `positionnee`, sans segmentation**

| | a | b | c | d |
|---|---|---|---|---|
| 51 : π | 0,224265228662 | 0,227533907576 | = a | = b |
| 51 : rapport | 0,149882554592 | 0,14177255979 | = a | = b |
| 51 : FF | 0,00211099732336 ; 3,72259918186 | 0,00203299175172 ; 3,55333803022 | 0,00211093943458 ; 3,7098896168 | 0,00203285865168 ; 3,52128622033 |
| 51 : LN | 0,011377091501 ; 1,43175795005 | 0,0111600756817 ; 1,33537027223 | 0,0114404840703 ; 1,42634843434 | 0,0113056965248 ; 1,32331860149 |
| 52 : rapport | 1,2457692891 | 1,25279535888 | 1,2457692891 | 1,25279535888 |
| 52 : FF | 0,212895501612 ; 1,28849010465 | 0,24790099517 ; 1,29395637588 | 0,216569841889 ; 1,28849012139 | 0,257342022574 ; 1,29395641508 |
| 52 : LN | 0,875178606176 ; 1,28581127317 | 0,901214940987 ; 1,29126794581 | 0,876742499305 ; 1,28579294635 | 0,904764823323 ; 1,29122505243 |

**Segmentation par sexe** (cas limites)

| | a | b | c | d |
|---|---|---|---|---|
| θ^w de H | 1,5006002401 | 1,511982461 | 1,5006002401 | 1,511982461 |
| FF de H | 0,077431677224 ; 7,43753117943 | 0,0914612427908 ; 7,24947803216 | 0,0792817790974 ; 7,42407524372 | 0,0965497481481 ; 7,21722239731 |
| `positionnee`, H × 51 : FF (rapport 0) | 0 ; 5,594674285 | 0 ; 5,12785995857 | 0 ; 5,57082972856 | 0 ; 5,0711044933 |
| `positionnee`, H × 52 : rapport = FF sup. = 1/π | 1,16344314559 | 1,17266548463 | 1,16344314559 | 1,17266548463 |
| `positionnee`, H × 52 : FF inf. | 0,249031981899 | 0,287261059754 | 0,252929211209 | 0,297060769671 |

- LN `NA` dans ces deux cellules.
- F, toutes configurations : θ^w = 0,270507878542 ; FF 0,00684866652716 et 6,20670868127 ; LN 0,0381046849512 et 1,92035473977.
- Regroupement `tranche` seul : `bornes_non_definies`. Regroupement `segment` : `contraint_par_positionnement`.

**Zone fermée, configuration a, naissances au 01/01/1930** (âges 91 et 92, mêmes jours). Référence : force 0,365 · e^(0,1 (x − 91)) jusqu'à 91 ans, 0,73 à 92 ans. Denuit-Goderniaux, x* = 80, ω = 120, x_r = 92.

| | Plage 60-92, groupe `remplacee` {92} | Plage 60-91, groupe `extrapolee` {92} |
|---|---|---|
| θ^w | 1,3016418188 | 0,195093400966 |
| q₉₂ fermé | 0,397244206571 | 0,127630476464 |
| A^w | 491,818687941 | 132,651662423 |
| Rapport | 2,33826007062 | 8,66932218558 |
| FF | 0,120655317930 ; 11,5892838853 | 0,447341096774 ; 42,9683751455 |
| LN | 0,417288971053 ; 13,1023356406 | 1,54713865237 ; 48,5781588111 |

Obtenu par les fonctions internes de fermeture sur θ^w calculé à la main, non par une construction complète. Les autres configurations s'en déduisent par la base ci-dessus.

**Hypothèses et statuts.** Sans `id_tete`, ajouter à chaque statut d'intervalle le texte `sans_tete` (§ 7). L'hypothèse `montants_par_tete` garde ses quatre énoncés.

## 7. Q7 : textes

**[V]** Textes analysés et évalués. Aucun n'emploie « exact » pour une grandeur pondérée ; seul le **nom de colonne** `borne_*_exacte` y paraît.

**Vocabulaire** : les textes qui contiennent « décès » ou « mortalité » n'existent que pour `etat_de = "tete"`. Dans `MENTIONS_RAPPORT_PAR_ETAT_DE`, les porter par cet élément seul ou par `vt()`, sinon `test_vocabulaire_rapport.R` échoue.

Fragments communs :
```r
regime <- "asymptotique (plus grand montant au carré négligeable devant la variance de D^w)"
indep <- "unités d'observation indépendantes (les têtes ; les contrats, sans identifiant de tête)"
image <- paste("image par q = 1 - (1 - q~)^theta, fonction croissante de theta : même couverture, même régime, mêmes",
  "réserves ; sous l'hypothèse de forme (force proportionnelle à celle de la référence) ; ne couvre pas",
  "l'écart de forme")
```

### 7.1 Statuts de `positionnement`
Les lignes `smr` existantes sont inchangées. Celles de `table_positionnee` sont remplacées, sauf `qx_reference`.
```r
# smr_pondere
evenements = "descriptif : O, nombre d'événements des cellules retenues du segment, non pondéré"
evenements_ponderes = "descriptif : D^w, somme des montants des événements des cellules retenues"
attendus_ponderes = "descriptif : A^w = somme sur les cellules retenues de E^w mu~, mu~ = -ln(1 - q~) (log1p)"
somme_carres_montants = "descriptif : V, somme des carrés des montants des événements ; estime la variance de D^w"
montant_maximal = "descriptif : w_M, plus grand montant des cellules retenues (maximum des cellules, jamais leur somme)"
smr = paste("estimateur des moments (équation d'estimation) : theta^w = D^w / A^w ; convergent pour le rapport des",
  "montants d'événements espérés à ceux qu'attend la table de référence sur les mêmes montants exposés ; ce",
  "n'est pas un maximum de vraisemblance")
bornes_fay_feuer = paste(regime, ": quantiles gamma de mêmes moyenne et variance estimées, borne supérieure augmentée du plus",
  "grand montant, divisés par A^w ; hors de ce régime, couverture non garantie, le plus souvent supérieure",
  "au niveau (constat de simulation), des cas de couverture inférieure étant connus ;", indep)
bornes_asymptotiques = paste(regime, ": theta^w exp(-+ z sqrt(V) / D^w), normal sur l'échelle de ln theta ; hors de ce régime,",
  "l'intervalle peut être beaucoup trop étroit quand les montants sont dispersés (constat de simulation) ;", indep)
# table_positionnee
qx = paste("image de theta^w (etapes/positionnement/resultat/smr_pondere) par q = 1 - (1 - q~)^theta^w ; force de la",
  "référence multipliée par un facteur estimé en montants ; vaut 1 par arrondi si theta^w mu~ >= 54 ln 2",
  "(état qx_arrondi_un)")   # suivi de CLAUSE_ETENDUE_QX_POSITIONNEMENT
borne_exacte = "non produites sous le rôle « montant » : ces colonnes portent un intervalle établi sur des décomptes ; NA"
borne_fay_feuer = paste("bornes de Fay-Feuer de theta^w,", image)
borne_asymptotique = paste("bornes log-normales de theta^w,", image)
```
`concentration_montant` et `deces_effectifs` : textes de `STATUTS_BRUT`, « des cellules retenues » à la place de « de la cellule ».

### 7.2 Statuts de `validation`
```r
regime2 <- paste("asymptotique (plus grand montant au carré négligeable devant la variance des montants d'événements, dans",
  "le sous-groupe et dans le reste du segment)")
rapport_oa = paste("descriptif : D^w / A^w, montants des événements observés sur montants attendus sous la table validée ;",
  "relation positionnee : 1 par construction pour un segment entier")
bornes_independante = paste(regime, ": relation independante, table prise telle quelle ; mêmes formules que",
  "etapes/brut/resultat/poisson_pondere, A^w à la place de E^w ; mêmes réserves hors de ce régime ;", indep)
bornes_ajustee = "relation ajustee_hors_outil : non produites, nombre de paramètres estimés non établi (ddl_non_etabli) ; NA"
bornes_positionnee = paste(regime2, ": relation positionnee, sous-groupe d'un seul segment ; intervalle du rapport du",
  "sous-groupe au segment entier, qui tient compte de l'estimation de theta^w sur les mêmes montants : image,",
  "par rho = x / ((1 + x) pi), de l'intervalle du quotient x des montants d'événements du sous-groupe et du reste",
  "du segment, approché par un quotient de lois gamma (Fay-Feuer) ou log-normal ; pi, part du sous-groupe dans",
  "A^w ; hors de ce régime, couverture non garantie : le plus souvent supérieure au niveau pour Fay-Feuer, parfois",
  "très inférieure pour le log-normal (constat de simulation) ; à montants par unité d'observation tous égaux,",
  "l'intervalle de Fay-Feuer coïncide avec l'intervalle binomial conditionnel des décomptes ; il porte sur l'écart de",
  "forme, non sur le niveau de la table ; aucune correction de multiplicité ;", indep)
bornes_plusieurs_segments = "sous-groupe de plusieurs segments : non produites (état bornes_non_definies) ; NA"
non_calcule = paste("non calculé : construction pondérée par les montants ; grandeur établie sur des décomptes, à lire",
  "dans une construction sans le rôle « montant »")
sans_tete = "; carrés sommés par contrat : variance sous-estimée si une tête a plusieurs contrats"
# parametres$hypothese_nulle sous le rôle
HYPOTHESE_VALIDATION_PONDEREE <- paste(
  "Aucune hypothèse nulle n'est testée : construction pondérée par les montants. Hypothèses des intervalles pondérés :",
  "montants connus avant l'exposition qu'ils pondèrent, troncature à gauche et censure non informatives, unités",
  "d'observation indépendantes (les têtes ; les contrats, sans identifiant de tête) ; cellule [x, x+1) de la convention",
  "dernier_anniversaire.")
```

### 7.3 Statuts de `fermeture` et `sorties$statut`
Les lignes `attendus`, `intervalle` et `au_dela_fin_table` sont remplacées sous le rôle par :
```r
attendus = paste("A^w_x = E^w_x m_x, m_x = -ln(1 - q_x) de la table finale, tenue pour fixe ; montants des décès et",
  "montants exposés, sommés sur les années sous une table par année ; les tables en décomptes gardent décès et",
  "expositions, sans attendu ni rapport (état non_calcule_sous_ponderation)")
intervalle = paste(regime, ": intervalles gamma de Fay-Feuer et log-normal de D^w / A^w, à table fixée ; mêmes réserves",
  "hors de ce régime que etapes/brut/resultat/poisson_pondere ; ils portent sur D^w / A^w, non sur la loi de fermeture ;",
  "non calibrés aux âges remplacés de la plage d'ajustement, où la loi a été ajustée sur ces mêmes observations (à",
  "travers la table construite) ; aux âges extrapolés, contrôle hors échantillon, de faible puissance, qui",
  "néglige l'incertitude de la table ; aucun verdict ;", indep)
au_dela_fin_table = paste("montants des décès et montants exposés aux âges supérieurs à \u03c9, restitués sans attendu ni verdict : un",
  "montant exposé au-delà de \u03c9 contredit q_\u03c9 = 1")
# ajouté une fois à chaque ligne de x$table$sorties$statut, avant le passage de la marge
suffixe = paste(" ; construction pondérée par les montants (table/ponderation) : taux établis sur les montants des",
  "décès et les montants exposés, valables pour la répartition des montants du portefeuille observé")
```

### 7.4 Refus et avertissements
```r
positionnement_sans_deces = paste("Positionnement pondéré par les montants : %d segment(s) sans %s observé sur les cellules retenues",
  "de la plage d'âges %d à %d : %s. theta^w = D^w / A^w = 0 donnerait une table à %s : le positionnement est refusé.",
  "L'étape validation (relation independante) donne, sur ces données, le rapport en montants, nul, et sa borne",
  "supérieure de Fay-Feuer, -ln(alpha/2) w_M / A^w, w_M plus grand montant exposé.")
# à la suite de « Rôle « montant » : »
positionnement_modele_pondere = paste("la méthode « %s » est refusée : son inférence repose sur la vraisemblance de Poisson de",
  "décomptes, qui ne vaut pas pour des montants ; retenir « smr ».")
ponderation_hors_plage = paste("%s : « %s », agrégé sur un groupe de cellules, hors de la plage de calcul du moteur ; vérifier la",
  "colonne du rôle « montant » et son unité ; la construction est refusée.")   # %s : Positionnement, Fermeture ou Validation
validation_ponderee_sans_tirage = paste("Étape validation sous le rôle « montant » : aucun test n'est défini sur des montants et aucun",
  "tirage n'est effectué. Les paramètres replications et graine, exigés par la forme du plan, sont sans effet sur les",
  "résultats. Les tests relèvent d'une construction sans le rôle « montant » sur les mêmes données ; ils y portent sur",
  "des décomptes et, sous la relation « positionnee », sur la table positionnée non pondérée, non sur la table pondérée.")
```
La dernière phrase **remplace** celle de l'examen du 23/12/2026, § 1, point 7, qui laissait croire que ces tests valident la table pondérée.

### 7.5 Mentions
`table_ponderee` va dans `mentions_table_finale()`, après `table_non_fermee` ou les mentions de zone fermée. Elle est donc portée au rapport et au CSV ; la nature y est écrite par `texte_valeurs()`. Les trois autres précèdent les tables de leur section. `validation_ponderee` remplace les mentions de relation, d'hypothèse nulle, d'hypothèses des tests, de multiplicité et de Monte-Carlo.
```r
table_ponderee_1 = paste("Table pondérée par les montants (table/ponderation), et non par têtes : les taux rapportent les montants des",
  "décès aux montants exposés. Montant déclaré : nature ")
table_ponderee_2 = ", date de mesure « "; table_ponderee_3 = " », montant "
table_ponderee_4 = paste(" de réassurance. La table dépend de la répartition des montants entre les assurés du portefeuille observé",
  ": elle ne se transpose ni à une autre définition du montant, ni à un portefeuille dont les montants sont",
  "répartis autrement, ni à un calcul en nombre de têtes. Le moteur ne vérifie pas la définition déclarée.")
positionnement_pondere = paste("Pondération par les montants : la table positionnée emploie theta^w = D^w / A^w",
  "(etapes/positionnement/resultat/smr_pondere), D^w somme des montants des décès et A^w = somme des E^w (-ln(1 - q~)), à",
  "la place de theta. Le facteur non pondéré (etapes/positionnement/resultat/smr) est restitué à côté et n'entre pas",
  "dans la table. Les deux facteurs n'estiment pas la même grandeur si la mortalité dépend du montant ; leur écart peut",
  "aussi ne tenir qu'au hasard, et l'outil ne le teste pas. Les intervalles se lisent comme ceux des taux pondérés de",
  "l'étape brut : lire concentration_montant avant les bornes.")
fermeture_ponderee = paste("Pondération par les montants : les observations de la zone fermée sont rapprochées de la table en montants",
  "(etapes/fermeture/resultat/observations_ages_ponderees et observations_groupes_ponderees) ; les tables en décomptes",
  "ne portent ni attendu ni rapport, la table étant pondérée.")
validation_ponderee = paste("Pondération par les montants : cette étape restitue le rapport des montants de décès observés aux",
  "montants attendus (etapes/validation/resultat/rapport_pondere et sous_groupes_ponderes), sans aucun test. Une table",
  "pondérée n'est donc pas testée par cette construction. Les tests des décomptes se lisent dans une construction sans",
  "le rôle « montant » ; sous la relation « positionnee », ils y portent sur la table positionnée non pondérée. Aucun",
  "tirage n'est effectué : replications et graine sont sans effet. Un rapport en montants est souvent plus variable",
  "qu'un rapport en nombres ; deux intervalles sont donnés côte à côte, lire concentration_montant, et",
  "concentration_montant_reste sous la relation « positionnee », avant les bornes.")
```

## 8. Q8 : R33 et tolérances

**Plan de R33** (« positionnement par SMR pondéré par les montants, fermeture et validation »)

| Élément | Valeur |
|---|---|
| Entrée | `montants_reference` (jeu et montants de R32, graines inchangées) |
| Base | plan de R32 : segmentation `sexe`, `plus_fine`, Poisson, niveau 0,95, même `definition_montant` |
| `positionnement` | `smr`, table `tv` de R8, plage 20-90, niveau 0,95 (celui de R10) |
| `fermeture` | `fermeture_r18`, telle quelle |
| `coherence_regularite` | `coherence_r15` |
| `validation` | `validation_positionnee` : tranches 20, 50, 70 ; 999 réplications, sans effet |
| `graine` | 22 520 001, sans effet |
| Tables | `tables_reference_r8` |

- Ni marge ni comparaison : elles ne lisent que la table. Des tests unitaires vérifient que `x$table$ponderation` est `identical()` aux trois passages, sous marge neutre et non neutre.
- `independante` et `ajustee_hors_outil` : tests unitaires, sur le jeu du § 6.
- Tests unitaires aléatoires : graines 22 520 100 à 22 520 999.

**Valeurs attendues** **[V]** (prototype, 5 chiffres, pour contrôler la création de R33) :

| | F | H |
|---|---|---|
| Décès retenus ; SMR en nombres | 1 667 ; 0,97847 | 2 541 ; 0,96696 |
| θ^w | 0,92973 | 0,99589 |
| FF | 0,81304 ; 1,0648 | 0,89576 ; 1,1085 |
| LN | 0,81663 ; 1,0585 | 0,89825 ; 1,1041 |
| Rapport 20-49, FF | 1,4912 (0,74864 ; 2,6692) | 0,84682 (0,47392 ; 1,4798) |
| Rapport 50-69, FF | 0,80405 (0,62678 ; 1,0239) | 1,0368 (0,87692 ; 1,2128) |
| Rapport 70-90, FF | 1,0461 (0,94313 ; 1,1366) | 0,99562 (0,91021 ; 1,0754) |
| `remplacee` : décès, rapport | 24 ; 0,76016 | 89 ; 0,50332 |
| `extrapolee` : décès, rapport | 9 ; 0,86919 | 11 ; 0,88483 |

La variante Kannisto K1 de `fermeture_r18` n'a pas été exécutée sur la table pondérée **[NV]**.

**Tolérances des clés nouvelles**

| Classe | Grandeurs |
|---|---|
| 1e-12 | `positionnement` : toutes les colonnes `double` de `smr_pondere` et `cellules_ponderees`, bornes FF de `table_positionnee`, diagnostics pondérés. `validation` : `cellules_ponderees`, `rapport_pondere`, et, dans `sous_groupes_ponderes`, tout sauf les bornes. `fermeture` : E^w, D^w, V, w_M, concentration, décès effectifs |
| 1e-10 | les quatre bornes de `sous_groupes_ponderes` |
| 1e-3 (`optimisation`) | `fermeture` : `attendus_ponderes`, `rapport_oa` et bornes, comme leurs homologues en décomptes |
| exacte, sans clé | `integer`, `character`, `NULL` ; `table/ponderation` |

- **Motif du 1e-10 [V]** : sous une perturbation des entrées de 2e-14, les bornes du § 1 bougent au plus de 2,1e-13. La marge serait de 5 à 1e-12, sous la marge de 10 que le projet demande.
- Sous six permutations des lignes de R32, écart maximal 9,4e-16 **[V]**.
- Reprendre 1e-3 évite deux classes pour des grandeurs de même nature. Une classe plus stricte demanderait une mesure sur la plateforme de référence.

## 9. Q9 : #628

**Mention 1**, avertissement de `donnees`, code `exclusion_segments_multiples` :
- un par motif exclu avec au moins une ligne (`tete_segment_incoherent`, `unite_segment_incoherent`), sous une transition de la personne ;
- premier `%s` : « têtes », ou « contrats » pour `unite_segment_incoherent` quand l'unité est le contrat ;
- quatre nombres : lignes exclues sous ce motif, lignes reçues, puis les mêmes de cause `deces`.
```r
exclusion_segments_multiples = paste("Exclusion de %s à segments différents : %d ligne(s) sur %d, dont %d porte(nt) un décès sur %d. Si",
  "le segment est une caractéristique du contrat (produit, réseau) et non de la personne, ou s'il a changé pendant",
  "l'observation, cette exclusion biaise les taux : elle écarte de préférence des personnes observées assez longtemps",
  "pour avoir plusieurs segments, effet qui surestime la mortalité ; un effet de composition, de sens inconnu, peut",
  "s'y ajouter.",
  "Ce biais n'est pas mesuré, ni par cette étape ni par l'étape importance_exclusions. Voie sans cette exclusion :",
  "documentation, section de l'unité d'observation.")
```
**Complément du refus `ligne_invalide`**, sous la même condition, après l'orientation existante :
```r
orientation_refus = paste(" Si le segment est une caractéristique du contrat (produit, réseau) et non de la personne, exclure ces lignes",
  "biaise la table, en général vers une mortalité surestimée : former avant l'outil un identifiant de tête par couple tête et segment, le",
  "déclarer dans la provenance, ou renoncer à cette segmentation (documentation, section de l'unité d'observation).")
```
**Mention 2**, clé `table_du_moment` de `mentions_table_finale()`, en dernier, pour toute table finale dont l'arrivée est le décès :
```r
table_du_moment = paste("Table du moment : elle décrit la mortalité de la période d'observation déclarée (fiche/plan/periode) et ne",
  "comporte aucune évolution future de la mortalité. L'outil suppose la mortalité stable sur cette période et ne le teste",
  "pas ; les Lignes directrices mortalité de l'Institut des actuaires (2006, chap. 1, I) demandent de vérifier l'absence",
  "d'évolution sensible. Un découpage par année (paramètre par_annee de l'étape exposition) donne des taux et, à l'étape",
  "validation, un rapport observé / attendu par année, qui aident à cette vérification sans la remplacer. La prise en",
  "compte d'une évolution future, si l'usage la demande, incombe à l'utilisateur de la table.")
```
La vérification sur la période est ainsi dite, sans test ni verdict. Le passage des Lignes directrices est cité d'après `regulatory` (commentaire 7967853980, lu sur image), non relu ici. Portée et citations juridiques : à `regulatory`.

## 10. Erreurs relevées dans le plan et les critères

1. **« Les bornes actuelles […] ne se transposent pas » et « Aucune formule nouvelle »** : à remplacer. Une formule nouvelle, § 1.3, qui contient l'actuelle comme cas particulier.
2. **F1** : la fonction d'agrégation doit aussi servir au **reste du segment**, et porter la garde du § 5.
3. **F2** : `calculer_validation()` lit aujourd'hui `resultat$smr$smr`, comme la table positionnée et l'avertissement `qx_arrondi_un` ; les trois doivent lire `smr_pondere$smr`. L'état `qx_arrondi_un` porte alors sur sept colonnes. Ajouter `cellules_ponderees`.
4. **F3** : juste sous `positionnee` et en fermeture. Sous `independante` et `ajustee_hors_outil`, l'attendu en nombres est légitime (§ 2).
5. **#632, critère 7** : au commit 3, `validation` est encore refusée ; l'ajouter à la liste. Le refus de `relation_table = lissee` relève de #633.
6. **#632, critère 10** : limiter le test aux grandeurs pondérées. « Exact » reste juste pour les calculs déterministes de fermeture et le `smr` en nombres.
7. **#633, critère 5** : exclure les échos (`parametres/replications`, `monte_carlo/replications`, `monte_carlo/graine`, plan de la fiche, empreinte du résultat).
8. **#633, critère 9** : sur un seul jeu, l'écart est une erreur d'**estimation**, non de Monte-Carlo. Critère proposé : 20 000 têtes, montants indépendants, validation contre la loi vraie, |D^w − A^w| ≤ 4 √V. La couverture relève de l'étape (6).
9. **#633, critères à ajouter** : à montants 1 et un contrat à la fois, sous `positionnee`, bornes FF des sous-groupes d'un segment égales aux bornes exactes actuelles à 1e-12 ; garde du § 5 éprouvée en appel direct.

F4 à F7 : pas d'autre objection. L'ordre des étapes tient.

## 11. Question pour le mainteneur

**Q-M1. Donner un intervalle aux sous-groupes sous `positionnee` ?** M1183 décide des intervalles d'un taux ; ici, il s'agit d'un rapport de deux taux.
- (a) *Recommandé* : les deux intervalles du § 1, côte à côte, dans l'esprit de M1183. Le lecteur sait si l'écart d'une tranche d'âges peut tenir au hasard. Coût : une formule de plus et l'étape (6).
- (b) Ratio seul, `NA`. Plus simple, mais un ratio de 1,49 (femmes, 20-49 ans, R33) se lirait sans savoir que son intervalle va de 0,75 à 2,67.

À poser au point P, après la relecture sous Fable.

## 12. Dépendances envers `regulatory`

Portée de `table_du_moment` ; phrase de certification à joindre à `table_ponderee` ; mention éventuelle à l'étape `comparaison` pour une table pondérée ; C3 et art. 29. Aucun de mes calculs n'en dépend.

## Retour

- **Statut** : `partiel`. Les neuf questions ont une réponse applicable ; manquent la lecture des sources primaires de la forme du § 1 et le constat (6) sur le code du moteur.
- **Résultat** : intervalles retenus en Q1, sauf sous-groupes de plusieurs segments ; M1183 confirmée pour le SMR agrégé ; textes, jeu d'exemple, R33 et tolérances rendus ; neuf corrections.
- **Preuves**
  - *Vérifiées* : identité avec les bornes du moteur ; intégration ; 78 et 36 scénarios ; jeu du § 6 sur les quatre configurations ; insuffisance de la garde ; valeurs de R33 par prototype ; stabilité numérique ; textes évalués.
  - *Démontrées* : dépendance et variance (§ 1.2) ; identité de structure (§ 3) ; égalité des cellules retenues (§ 5).
  - *Hypothèses* : extension au modèle de survie par le théorème central limite des martingales, esquissée et non rédigée ; noms de colonnes et d'états, à confirmer par `architect`.
  - *Non vérifiées* : rendu dans `ecrire_rapport()` et sous locale C ; variante K1 de R33 ; plateforme de référence.
- **Informations manquantes** : Fay et Feuer (1997), Fay (1999), Tiwari, Li et Zou. Les hôtes `wonder.cdc.gov` et `ncbi.nlm.nih.gov` sont refusés à la session : à déposer, ou à autoriser. Le code peut avancer sans eux.
- **Décisions non résolues** : Q-M1 (mainteneur) ; visas de (R1) et (R2), inchangés.
- **Critères déclenchés** : contradiction avec le plan de `architect` (bornes non transposables) ; validité établie seulement par prototype jusqu'à (6) ; source primaire non disponible (problème de documentation).
- **Prochaine action recommandée** : verser cet avis ; `architect` porte les §§ 1, 2, 4, 5 et 10 en annotations ; relecture Fable centrée sur le § 1 ; puis point P avec Q-M1.

**Scripts**, dans `/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/` : `rapport.R` (formule), `identite.R`, `couv_fixe.R`, `couv_survie.R`, `jeu.R`, `tableaux.R`, `dup.R`, `check2.R`, `check3.R`, `r33.R`, `tendance.R`, `textes.R`, `ctrl.R`. Ils disparaissent avec le conteneur : verser au moins `rapport.R`, `couv_fixe.R`, `couv_survie.R`, `jeu.R` et `textes.R`, ou les reprendre à l'étape (6). Aucune écriture dans le dépôt ni sur GitHub.

Sources des extraits de recherche :
- [Fay (1999), page de l'éditeur](https://www.tandfonline.com/doi/abs/10.1080/03610929908832411)
- [Tiwari, Li et Zou, PMC3279758](https://pmc.ncbi.nlm.nih.gov/articles/PMC3279758/)
- [Fay et Feuer (1997)](https://wonder.cdc.gov/controller/pdf/FayFeuerConfidenceIntervals.pdf)
