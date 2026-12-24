# Relecture critique de la spécification et des annotations d'ADR de B73, avant le code (M1208)

> *Rapport de l'agent `actuary-approfondi` (IA, modèle Fable), 24 décembre 2026. Lecture seule sur `bfe849c` (copie `git archive`), R 4.3.3, hors plateforme de référence. Rien n'est écrit dans le dépôt ni sur GitHub.*

Marques : **[V]** mesure exécutée ici, **[D]** démontré ici, **[H]** hypothèse, **[NV]** non vérifié. EMC : erreur de Monte-Carlo. FF : Fay-Feuer. LN : log-normal.

## 0. Conclusion

Le code peut commencer après le point P. Aucun constat bloquant : la dérivation du § 1 est juste et l'intervalle de Fay-Feuer du rapport sous-groupe / segment n'est passé sous 95 % dans aucun de mes 204 scénarios nouveaux, avec identifiant de tête.

Trois constats majeurs sont à porter aux textes avant l'étape qu'ils touchent :

- **C1, avant l'étape (2)** : la garde du § 5 laisse sortir des `NaN` sous l'état `produite`.
- **C2, avant l'étape (4)** : le lieu des statuts des tables pondérées de `validation`, et quelques colonnes, ne sont pas spécifiés.
- **C3, avant le point P** : la réponse (b) à Q-M1 n'est pas spécifiée (état, statut, mention).

L'étape (1), l'élément `ponderation` seul, ne dépend d'aucun des trois.

## 1. Intervalle du rapport sous-groupe / segment (spécification, § 1)

**Dérivation refaite : juste.**

- **Réduction [D].** R_b = (D^w_b / D^w_s) / π ne dépend des données que par la part D^w_b / D^w_s. À exposition fixe, π est une constante. L'estimation de θ^w sur les mêmes montants est donc entièrement prise en compte.
- **Quantiles du quotient de deux lois gamma [D].** G₁ / (G₁ + G₂) = e₁B / (e₁B + e₂(1 − B)), avec B de loi Beta(a₁, a₂). L'écriture `qbeta(p, a2, a1, lower.tail = FALSE)` pour 1 − q est exacte et évite l'annulation.
- **Montants égaux [D].** La borne inférieure de la part se réduit à `qbeta(α/2, D_b, D_r + 1)` : c'est l'intervalle de Clopper-Pearson conditionnel.
- **Recoupement [V].** Mon implémentation, écrite en part et non en x (`s/f.R`), redonne à 12 chiffres toutes les valeurs du § 6 pour les configurations a, b et c, et à 5 chiffres les valeurs de R33 que j'ai recalculées.
- **Covariance [V].** Sur 24 scénarios de survie, avec des têtes à un, deux ou trois contrats de dates et de montants différents et des rachats partiels :
  - corrélation entre les martingales du sous-groupe et du reste : de −0,023 à +0,029 (EMC 0,016) ;
  - E[V] / Var : de 0,94 à 1,04.
- **Sans identifiant de tête.** Les contrats d'une tête meurent le même jour, donc dans la même cellule : aucune covariance entre sous-groupe et reste, mais V sous-estime la variance (constat C10).

**« Asymptotique » est justifié à exposition fixe [D].** La condition écrite, w_M² / Var(D^w) → 0, suffit seule :

- normalité : Σ m w³ / σ³ ≤ w_M / σ (Lyapunov) ;
- convergence de V : Var(V) / σ⁴ ≤ w_M² / σ² ;
- formes des lois gamma : y² / v ≥ v / w_M² → ∞.

Sous le modèle de survie, cela reste une hypothèse (théorème central limite des martingales, non rédigé), appuyée par les mesures ci-dessous.

À montants égaux et exposition fixe, l'intervalle est mieux qu'asymptotique : sa couverture est au moins le niveau. Calcul exact [V] : 96,68, 96,06, 95,57 et 95,35 % pour 100 ou 1 000 décès et π = 0,1 ou 0,5.

**Couverture mesurée, mon code, niveau 95 % (constat de simulation).**

| Plan | Scénarios, réplications, EMC à 95 % | FF du rapport | LN du rapport |
|---|---|---|---|
| Exposition fixe : montants géants rares (10 à 1 000 fois, 0,2 à 4 décès attendus) dans b, dans r ou dans les deux ; lois de montants différentes dans b et r ; mortalité décroissante avec le montant | 180 ; 20 000 ; 0,15 | de 96,6 à 100 ; aucun scénario sous 96 | de 3,2 à 95,3 |
| Survie, têtes à plusieurs contrats, carrés par tête ; force cumulée 0,22 à 1,33 ; π de 0,005 à 0,58 | 24 ; 4 000 ; 0,34 | de 98,8 à 100 | de 67,2 à 95,2 |
| Même plan, carrés par contrat (sans `id_tete`) | 24 ; 4 000 ; 0,34 | de 96,8 à 100 | de 62,8 à 92,8 |
| Sans `id_tete`, un à trois contrats de montant 1 clos ensemble, exposition fixe | 3 ; 20 000 ; 0,15 | **de 80,9 à 83,5** (par tête : 96,1 à 98,5) | de 79,8 à 82,4 |

- Queues unilatérales de FF : au plus 1,9 % à exposition fixe, 0,6 % en survie, pour 2,5 % nominal.
- FF est très prudent : 113 scénarios sur 180 sont à 99 % ou plus.
- Le biais relatif moyen de θ^w atteint +25 % dans un scénario (300 têtes, 1 % de montants centuples). Les statuts disent « convergent », non « sans biais » : c'est juste.

## 2. SMR agrégé et plan du constat (6) (§ 3)

**Identité de structure : juste [D]**, avec une limite que la spécification ne nomme pas. Quand le montant d'une tête change dans le temps (paliers), l'agrégat en temps opérationnel n'est une cellule de B72 que si B72 a simulé des montants variables dans la cellule, ce que je n'ai pas vérifié **[NV]**. Ma mesure couvre ce cas [V], par la fonction du moteur `taux_poisson_pondere()` :

| | FF | LN |
|---|---|---|
| Survie, carrés par tête (24 scénarios) | de 97,2 à 100 | de 46,0 à 94,5 |
| Survie, carrés par contrat | minimum **93,0** (5,8 EMC sous 95) | – |
| Exposition fixe, segment entier (180 scénarios) | de 95,9 à 100 | – |

**Seuil de 94,5 : acceptable comme règle d'arrêt, pas comme preuve du niveau.**

- À montants égaux, FF est l'intervalle exact de Poisson. Sa couverture vaut au moins 95 % par théorème ; calcul exact [V] : minimum 95,003 % pour λ de 1 à 400, 95,04 % à λ = 300.
- Le 94,7 du prototype (R = 5 000, EMC 0,31) est donc du bruit de Monte-Carlo. Le seuil n'a pas été ajusté pour laisser passer un défaut.
- Avec la marge de 3 EMC, la règle n'arrête que sous 93,85 (R = 10 000) ou 94,04 (R = 20 000). Elle détecte un défaut grossier et ne distingue pas 94 de 95.

Corrections du plan (constat C4) :

1. Écrire que 94,5 est une tolérance de principe, non révisable après (6), et que le constat conclura « aucune couverture FF inférieure à 94,5 n'est établie », jamais « couverture au moins égale au niveau ».
2. Définir l'EMC, √(c(100 − c)/R), et le dénominateur (réplications où D^w_s > 0).
3. Séparer les replis. La règle (2) renvoie à « bornes `NA` des sous-groupes » même quand c'est le SMR agrégé qui échoue, alors que la feuille de route prévoit dans ce cas un arrêt et un retour au mainteneur.
4. Remplacer les quatre c_réf à montants égaux par leurs valeurs exactes [V] : 95,677, 95,174, 95,042 et 95,017. Le c_réf de 94,69 (1 000 décès, π = 0,5) est à 2,1 EMC de la valeur exacte.
5. Ajouter à la partie B un scénario à têtes multi-contrats et paliers et, hors règle d'arrêt, le cas sans `id_tete`.
6. Restituer les queues unilatérales et la largeur médiane.

J'ai recoupé 8 des 20 c_réf : écarts de −1,3 à +2,5 écarts-types [V]. La règle (1), R fixé d'avance et sans relance, est correcte ; sa fausse alarme vaut bien 20 × 0,27 % = 5,4 %.

## 3. Garde après agrégation (§ 5)

J'ai codé la garde mot pour mot et l'ai éprouvée sur des cellules que la garde de B72 admet (`s/garde.R`, `s/garde2.R`) [V].

| Cas | Garde | Sortie |
|---|---|---|
| Deux cellules de 12 décès de 1e153 (cas de l'auteur) | refus sur le segment | FF infinies sans elle : la garde fait son office |
| b sans décès à montants 1e-165, r ordinaire | **passe** | FF supérieure du rapport = **`NaN`** |
| b ordinaire, r sans décès à montants 1e-165 | **passe** | FF inférieure = **`NaN`** |
| b : 10 décès de 1e153 ; r : 1 décès de 1e-153 | **passe** | FF supérieure = **`NaN`** avec la forme écrite au § 1.3 ; [1 ; 1] avec la forme en part |

Causes :

- à y = 0, la forme h calcule w² / w², soit 0/0 quand w² s'annule ; `taux_poisson_pondere()` évite ce piège par un cas particulier, que le § 1.3 ne reprend pas ;
- la forme x / ((1 + x)π) donne ∞/∞ quand x déborde ;
- « pour chaque groupe où A^w > 0 » dispense de garde un groupe à cellules retenues dont A^w vaut 0 ou `NaN` ;
- les lignes par âge de `observations_ages_ponderees` portent un rapport et ne sont pas des « groupes ».

Ces entrées sont absurdes (montants sous 1,5e-154, ou 300 ordres de grandeur d'écart dans un segment). Mais c'est l'objet même de la garde, et la correction est courte : constat C1.

Vérifié juste : sur 19 942 entrées aléatoires, aux niveaux de 1e-6 à 1 − 1e-12, les bornes sont finies et encadrent le rapport.

## 4. Décomptes conservés ou retirés (§ 2, ADR 0027 (g))

J'ai confronté le tableau du § 2 aux 62 lignes de `statistiques` et aux colonnes de `cellules` et `sous_groupes` de R8 et R10. Chaque ligne et chaque colonne existantes reçoivent une valeur et un état sans ambiguïté sous les trois relations. Restent C2, C7 et C8.

## 5. Les 34 lignes (ADR 0027 (j))

Aucun contre-exemple trouvé. Vérifié [V] :

- 17 références portent `table/@noms` ;
- `nombre` et `exclu` valent 0 et `FALSE` pour les deux motifs de segment dans les 32 références ;
- les mentions ne sont formées qu'au rendu (`R/rapport.R`) ;
- `fiche/empreintes/resultat` et `/code` sont comparées par jeton ;
- `calculer_marge()`, `calculer_coherence_regularite()` et `calculer_comparaison()` ne reçoivent que des tables ;
- les constantes d'états restituées dans l'objet (états de cellule, en diagnostics) ne sont pas de celles que B73 étend.

Précision à écrire : les en-têtes des 17 fichiers régénérés (empreintes du résultat et du code) changent aussi, sans être des grandeurs. Les trois conditions de (j) sont nécessaires. La plus fragile est la première : un seul statut reformulé hors du rôle change toutes les références de l'étape, parce que les tables `parametres/statuts` sont dans l'objet.

**[NV]** : le prototype complet, que je n'ai pas refait.

## 6. Contrat de `x$table` à huit éléments

Cohérent aux trois passages :

- le second passage (`table_unique`) reste refusé sous le rôle, donc `ponderation` y vaut toujours `NULL` ;
- au troisième, l'invariant « marge neutre : six premiers éléments identiques » reste vrai, `ponderation` suivant `marge` ;
- à l'étape (1), l'invariant « non `NULL` si et seulement si recette pondérée » est vide de cas, aucune étape productrice n'étant admise sous le rôle.

Une précision (C9) : `table_finale()` recalcule la table avant marge à son troisième passage. Le complément de statut doit donc être posé dans `table_finale()`, à la formation de `avant`, et non par l'orchestration après le premier passage, sinon il disparaît sous une marge non neutre.

Admission par étape : cohérente avec la spécification, § 10, point 5.

## 7. Jeu d'exemple, critères, contradictions

- **Jeu du § 6.** Recalculé à la main pour a, b, c et d : jours, jours pondérés, D, D^w, V et w_M des quatre cellules ; A^w, θ^w ; SMR en nombres (0,72098, 0,84980, 0,95184). Tout concorde. Recalculé par le moteur et ma formule pour a, b et c : toutes les lignes, segmentation par sexe et zone fermée comprises (q₉₂ = 0,397244206572 et 0,127630476464). **[NV]** : les bornes de la configuration d.
- **R33.** θ^w, FF et LN par sexe, rapports et FF des six tranches : reproduits à 5 chiffres [V]. Lignes `remplacee` et `extrapolee` : **[NV]**.
- **Contradictions.** Aucune de fond. Les noms `cellules_ponderees` et `rapport_pondere` de la spécification sont corrigés par l'ADR (c) ; l'ordre des mentions est fixé par les textes finals.
- **Critères à ajouter** : C1 (garde), C6, et un test du rapport par année sous le rôle (annoncé par le visa, § 3, absent de #633).

## 8. Si le mainteneur retient Q-M1 (b)

Le fond tient : positionnement, fermeture, table finale et SMR agrégé n'en dépendent pas. La forme ne tient pas en l'état (C3).

## Constats

| N° | Gravité | Emplacement | Constat | Correction proposée |
|---|---|---|---|---|
| C1 | majeur | spécification, § 1.3 et § 5 ; ADR 0027 (b) | `NaN` sous `produite` malgré la garde (§ 3 ci-dessus) | (i) à y = 0, forme 1 et échelle w, sans carré, dans la fonction extraite de `brut` ; (ii) bornes calculées en part, e₁q / (e₁q + e₂q′), et LN par 1 / (1 + e^{±s} / x) ; (iii) garde appliquée à tout groupe ayant au moins une cellule retenue (décompte), A^w nul ou `NaN` compris, et aux lignes par âge de la fermeture ; (iv) garde de sortie : rapport et bornes finis, 0 ≤ inf ≤ rapport ≤ sup, et sup ≤ 1/π sous `positionnee`, sinon refus `ponderation_hors_plage` ; (v) critère : les trois cas du tableau refusés ou finis |
| C2 | majeur | spécification, § 2, § 4, § 7.2 ; ADR 0027 (g) | Non spécifiés : le lieu des statuts de `rapport_oa_pondere` et `sous_groupes_ponderes` (`parametres$statuts_sous_groupes` étendu, ou table nouvelle) ; les colonnes de clés de `sous_groupes_ponderes` ; la colonne `exposition_centrale_ponderee` de `observations_groupes_ponderees`, que le groupe `au_dela_fin_table` exige et que la liste de colonnes omet ; la liste des statuts qui reçoivent `sans_tete` | les écrire dans l'annotation (g) avant l'étape (4) ; R33 fige cette structure |
| C3 | majeur si (b) | spécification, § 1.5, § 7.2, § 7.5, § 8 ; visa, § 3 | Sous (b), non définis : l'état de la ligne « partie d'un seul segment » ; son statut ; le sort de `part_attendus` et `concentration_montant_reste` ; la phrase de `validation_ponderee` sur les deux intervalles ; la classe 1e-10 ; les valeurs FF de R33 ; le critère 9 du § 10 | écrire la variante (b) avant le point P : état `bornes_non_definies`, statut « non produites », π conservé, mention amendée |
| C4 | mineur | § 3, plan du constat | six précisions du § 2 ci-dessus | celles du § 2 |
| C5 | mineur | § 7.5, `validation_ponderee` | « deux intervalles sont donnés côte à côte » est faux sous `ajustee_hors_outil`, pour l'ensemble et pour les sous-groupes de plusieurs segments sous `positionnee`, et partout sous (b) | « là où des intervalles sont donnés, ils sont deux, côte à côte » |
| C6 | mineur | § 5, identité des montants | un écart relatif de 1e-12 comme erreur de programmation : la borne d'arrondi d'une somme de n termes est n·ε, soit 1e-11 à 10⁵ cellules ; risque d'arrêt sur une base saine, surtout sans `long double` | tolérance max(1e-12, 8·n·ε), ou sommes prises dans le même ordre |
| C7 | mineur | `CONTEXT.md`, « Non calculé sous pondération » ; § 2 | sous `independante`, `mape`, `r2`, résidus et `fluctuation` passent à `NA` alors qu'ils ne sont ni des tests ni rapportés à la table pondérée ; la définition de l'état ne les couvre pas ; la mention ne dit pas que le SMR en nombres reste donné | élargir la définition (« ou que la v1 ne restitue pas sous le rôle ») et ajouter une phrase à la mention |
| C8 | mineur | § 1.5 ; #633, critère 3 | « rapport 1 » d'un segment entier : valeur calculée, égale à 1 à l'arrondi près, ou valeur posée ? | dire « calculé, non posé », comme aujourd'hui ; critère à 1e-12 inchangé |
| C9 | mineur | ADR 0020 (c), 0024 | lieu du complément de statut des `sorties` | dans `table_finale()` ; test sous marge non neutre : complément présent une fois |
| C10 | mineur | § 7.2, `sans_tete` | la sous-couverture sans `id_tete` va jusqu'à 81 % [V] (l'auteur : 86,6) ; le texte ne donne pas d'ordre de grandeur | ajouter « (constat de simulation : de l'ordre de 80 à 87 % pour 95 %, têtes à un à trois contrats de même montant) » |
| C11 | mineur | § 7.4, `positionnement_sans_deces` | le refus existant en décomptes (`R/positionnement.R:1380`) se déclenche pour le même segment ; lequel des deux textes sort sous le rôle n'est pas dit | même motif, texte pondéré sous le rôle, testé |
| C12 | mineur | textes finals, `table_du_moment` | « qui refuse ce découpage » : « ce découpage » n'a plus d'antécédent | « Dans une construction sans étape lissage (cette étape refuse le découpage par année), le paramètre par_annee… » |
| C13 | mineur | textes finals, `orientation_refus` | « en général vers une mortalité surestimée » : sens argumenté, non mesuré ni sourcé | « le plus souvent », ou une mesure sur jeu simulé |
| C14 | mineur | § 3, « ce que l'identité ne donne pas » | montants variables dans le temps non cités | les ajouter, avec le scénario de C4 |

## Avis sur Q-M1 et Q-R1

**Q-M1 : (a), les deux intervalles.** La forme est dérivée, elle contient les bornes binomiales actuelles, et FF tient le niveau dans 204 scénarios nouveaux avec identifiant de tête. Sous (b), l'étape `validation` d'une table positionnée pondérée ne dirait plus rien de l'incertitude, alors que la construction sans le rôle la donne. Trois conditions :

1. C1 corrigé ;
2. le lecteur est prévenu que FF couvre souvent 99 à 100 % et que LN peut descendre très bas (3 % dans un de mes scénarios, 43 % chez l'auteur) : l'écart entre les deux est l'information ;
3. sans `id_tete`, l'ordre de grandeur de C10 est écrit.

Réserve : les sources primaires (Fay 1999 ; Tiwari, Li et Zou) ne sont toujours pas lues, ni par l'auteur ni par moi. La formule ne leur est pas attribuée, ce qui est correct.

**Q-R1 : (a), ne pas prendre parti.** Rien dans mes calculs ne plaide pour une lecture. La pondération change la grandeur estimée, ce que la mention dit déjà. Le texte relève de `regulatory`.

## Mesures

Scripts dans `/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/s/` : `f.R` (formule), `jeu.R`, `fixe.R`, `survie.R`, `garde.R`, `garde2.R`, `r33.R`, `cref.R`, `motifs.R`, `struct.R`. Résultats : `/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/fixe.csv` et `/tmp/claude-0/s/023583675791/scratchpad/fable_b73_relecture/survie.csv`. Ils disparaissent avec le conteneur : à verser avec ce rapport si l'on veut les rejouer.

Graines employées, à ne pas reprendre : 22 528 001 à 22 528 180 ; 22 528 201 à 22 528 224 ; 22 528 301 à 22 528 303 ; 22 528 401 à 22 528 408 ; 22 528 900 ; 22 528 950.

## Retour

- **Statut** : `partiel`. Les huit points ont un verdict mesuré ou démontré. Manquent la lecture des sources primaires, les bornes de la configuration d, les lignes de zone fermée de R33 et le prototype complet des 34 lignes.
- **Résultat** : spécification et annotations **validées avec réserves**. Trois constats majeurs (C1, C2, C3), onze mineurs, aucun bloquant. Le code peut commencer après le point P, C1 étant porté avant l'étape (2), C2 avant l'étape (4), C3 avant le point P.
- **Preuves**
  - *Vérifiées* : jeu du § 6 (a, b, c, zone fermée) ; R33 (θ^w et tranches) ; couverture sur 180, 24 et 3 scénarios ; huit c_réf ; couvertures exactes à montants égaux ; garde ; structure des références.
  - *Démontrées* : réduction à la part ; quantiles ; cas binomial ; suffisance de la condition de régime à exposition fixe.
  - *Hypothèses* : normalité asymptotique sous le modèle de survie.
  - *Non vérifiées* : les quatre points du statut ; B72 a-t-il simulé des montants variables dans la cellule.
- **Informations manquantes** : Fay et Feuer (1997), Fay (1999), Tiwari, Li et Zou, non lus (problème de documentation disponible, pas de lecture divergente). Les serveurs MCP GitHub n'ont pas pu se connecter ; j'ai lu #632 et #633 par `gh api`. Je n'ai pas relu le corps de #628.
- **Décisions non résolues** : Q-M1 et Q-R1 (mainteneur) ; C7, à savoir garder ou non les statistiques descriptives en nombres sous `independante` (`actuary` et `architect`, puis mainteneur si la forme de l'objet change).
- **Critères déclenchés** : validité dans les conditions du projet établie par simulation seule pour le modèle de survie ; écart partiel avec l'auteur sur la garde (C1) et sur l'ampleur de la sous-couverture sans `id_tete` (C10) ; aucun changement de résultat existant.
- **Prochaine action recommandée** : verser ce rapport ; `architect` porte C1, C2, C3 et C9 dans l'annotation de l'ADR 0027 ; l'auteur de la spécification amende le § 3 (C4) et les textes (C5, C10, C12) ; puis le point P, avec Q-M1 présentée sous ses deux formes écrites.
