> *Rédigé par l'agent actuary-approfondi (IA).*

# Constat de simulation du suivi sur portefeuilles individuels : lecture (#662, étape (4) de B78)

31/12/2026. Relevé lu : `2026-12-31-suivi-experience-constat-portefeuilles-releve.md`. Règle appliquée : en-tête de `tests/mesures/constat_suivi_portefeuilles.R`, fixée avant le passage et non retouchée. Aucune relance.

**Statuts.** **[S]** constat de simulation (passage ou recalcul de ce jour) ; **[D]** déduction ; **[L]** lu dans le code ou un document. EMC : erreur de Monte-Carlo, due au nombre de jeux.

## 0. Conclusions

1. **Le passage est valable.** 26 comparaisons : 25 `conforme`, 1 `ECART ADMIS`, aucun `ECART`.
2. **L'`ECART ADMIS` n'indique pas un défaut du code.** Sur 10 100 des 20 000 portefeuilles du cas, un calcul indépendant prévoit 604,7 ± 7,9 rejets ; l'outil en rend 606.
3. **Aucune mention du rapport ni aucun statut ne change.**
4. **R37 et R38 restent valables** : ni nouvelle production, ni nouveau visa avant #667.
5. **Les critères d'acceptation de #662 sont satisfaits**, sauf la ligne « table de génération », qui relève de #663.

## 1. Lecture par cas

20 000 jeux par cas, B = 499, niveau 95 %, seuil 5 %. Environ 150 décès par jeu (126 pour `sexe`). Tout est **[S]**.

| Cas | Mesure (attendue) | Lecture |
|---|---|---|
| `vraie` | couverture 95,63 % (95,46) ; 0,799 intervalle excluant 1 (0,795 ; plafond 1,05) ; X² 6,36 % (5,97) ; signes 3,48 % (3,38) ; suites 3,40 % (3,51) ; O − A : +0,12 ± 0,09 décès (0) | Intervalles, signes et suites respectent leur niveau. Le X² dépasse 5 %, comme annoncé (M1316). |
| `sexe` | couverture 95,64 % (95,50) ; 0,754 intervalle (0,761 ; plafond 1,05) ; X² 7,22 % (6,75) ; signes 3,62 % (3,71) ; suites 3,64 % (3,62) ; O − A : −0,02 ± 0,08 (0) | Même lecture, avec deux séquences. |
| `facteur` | couverture de 1 sur le segment A 95,67 % (95,62) ; de 1,2 sur le segment B 95,36 % (95,56) ; intervalle global excluant 1 : 21,4 % (21,1) ; X² 11,3 % (11,7) ; signes 11,6 % (11,1) ; suites 3,4 % (3,2) | Chaque segment retrouve son facteur. Avec 150 décès, l'écart d'un seul segment n'est vu au global qu'une fois sur cinq. |
| `disjointe` | intervalle global excluant 1 : 14,15 % (14,03) ; X² 7,45 % (7,64) ; signes 7,55 % (7,83) ; suites 4,32 % (4,20) | Table estimée sur presque autant de décès que le suivi : l'intervalle exclut 1 près de trois fois plus souvent que 5 %, sans que la mortalité ait changé. |
| `chevauchement` | intervalle global excluant 1 : 0,52 % (0,67) ; X² **6,21 % (5,49), `ECART ADMIS`** ; signes 1,58 % (1,52) ; suites 3,03 % (2,92) | L'écart est bien tiré vers zéro : l'outil a raison de ne rendre ni intervalle ni test quand le chevauchement est déclaré. |

**Portée de « conforme ».**
- Intervalles : l'attendu vient de la loi de Poisson à exposition fixe. Le modèle de survie s'en écarte de moins que la bande.
- Trois tests : l'attendu vient déjà du modèle de survie (règle 2 bis). « Conforme » dit que l'outil rend ce que rend un calcul indépendant. Seuls les signes et les suites d'une table vraie sont aussi jugés sur le seuil de 5 %.

**Limites.**
- Une loi (Gompertz-Makeham), un portefeuille de 6 000 têtes, entrées de 40 à 80 ans, environ 150 décès, deux années. Sur des rentiers, le X² va jusqu'à 11 à 15 % (`2026-12-31-suivi-experience-khi2-niveau-reel-actuary.md`).
- Délai de déclaration nul, têtes indépendantes, un contrat par tête, aucune marge ni fermeture.
- Machine de session, hors plateforme de référence. Code mesuré : `a431a9d`. De ce commit à `0a82208`, `R/validation.R` ne change que des textes de statut et des contrôles de listes fermées, et `R/donnees.R` gagne un prédicat [L].

## 2. L'`ECART ADMIS` du X² sous `chevauchement`

**Le fait [S].** 6,21 % contre 5,49 %, soit 0,72 point pour une bande de 0,68. Il est admis, car il reste sous la marge de 1 point et la grandeur n'a pas de nominal.

**Ce que ce n'est pas.** La règle 5 dit de consigner un tel écart « comme distance entre la loi de Poisson à exposition fixée et le modèle de survie ». Ce libellé ne vaut plus pour les trois tests : leur attendu est déjà sous le modèle de survie. L'écart sépare deux calculs du même modèle, sur des portefeuilles différents.

**Vérification [S].** J'ai recalculé des lots du passage sur les **mêmes portefeuilles** (mêmes graines), avec le code de la référence, sans `suivre_experience()` ni `construire_table()`. Les p sont tirées sous d'autres graines. « Prévu » : nombre de rejets que l'outil doit rendre avec B = 499, d'après la p indépendante (9 999 réplications aux petites p).

| Cas (lots) | Jeux | Rejets de l'outil | Prévu | Rejets du calcul indépendant (B = 499) |
|---|---|---|---|---|
| `chevauchement` (1 à 45, 121 à 176) | 10 100 | 606 | 604,7 ± 7,9 | 595 |
| `sexe` (1 à 25) | 2 500 | 193 | 192,8 ± 4,4 | 189 |
| `vraie` (1 à 25) | 2 500 | 166 | 167,3 ± 4,5 | 174 |

- Sur les mêmes portefeuilles, l'outil et le calcul indépendant diffèrent de 0,11 ± 0,11 point (`chevauchement`). L'écart de 0,72 point ne vient donc pas du code.
- Décès et attendus sont égaux, sauf dans 10 jeux sur 15 100 pour les décès (un décès au plus) et 4 pour les attendus (0,3 % environ). Un cas examiné : décès le jour de l'anniversaire, dans une cellule (âge, année, segment) sans exposition. L'outil le compte en non comparé (`evenement_sans_exposition`), comme prévu ; la référence, qui réunit années et segments, le garde. Les autres cas n'ont pas été examinés un par un.
- La p moyenne de l'outil dépasse celle du calcul indépendant de 0,0007 ± 0,0003 (`chevauchement` seul). C'est infime, dans le sens de moins de rejets, et non expliqué.

**Interprétation.**
- *Déduit* : les portefeuilles du passage et ceux de la référence viennent du même simulateur et de la même loi, sous des graines différentes. L'écart restant est donc une fluctuation entre deux échantillons de 20 000 jeux.
- *Mesuré* : elle vaut 3,1 écarts types, soit 0,17 % de chances pour une comparaison donnée, et 4,3 % au plus pour l'une des 26. La règle annonçait 7,0 % au plus d'au moins un dépassement fortuit. C'est peu fréquent, non anormal.
- *Réserve* : pris ensemble, les cinq écarts du X² sont plus dispersés que prévu (khi-deux à 5 degrés de liberté, p = 0,3 %) ; sans `chevauchement`, p = 8 %. Ce calcul est fait après coup et ne change pas la lecture.

**Effet pratique** : aucun. Quand le chevauchement est déclaré, l'outil ne rend pas ce test.

## 3. Mentions et statuts

Table du § 6 de `2026-12-31-suivi-experience-rapport-avis-actuary.md`, avec la correction du § 5.4 de l'avis sur le X² (signes ou suites, non X²).

| Mention ou statut | Condition de changement | Mesure | Décision |
|---|---|---|---|
| `intervalle_table_exacte`, dernière phrase | `disjointe` : intervalle global excluant 1 dans 5 % des jeux ou moins | 14,15 % | **gardée** |
| la même, « et les tests peuvent… » | `disjointe` : ni signes ni suites au-dessus de 5,46 % | signes 7,55 % | **gardée** |
| `tests_produite` | `vraie`, `sexe` : signes ou suites au-dessus de 5 %, au-delà de la bande | 3,40 à 3,64 % | **gardée** ; sa phrase sur le X² est confirmée (6,36 et 7,22 %) |
| `plafond_produite` | `vraie` : nombre moyen au-dessus du plafond de 1,05 | 0,799 (`sexe` : 0,754) | **gardée** |
| `recouvrement_chevauchement`, `recouvrement_inconnu` | `chevauchement` : intervalle global excluant 1 aussi souvent que sous `vraie` | 0,52 % contre 4,37 % | **gardées** |
| statut `lignes/bornes` | `vraie`, `facteur` : couverture au-dessous de 95 %, au-delà de la bande | 95,36 à 95,67 % | **gardé** |

- Les statuts du X² (`khi2_pearson`, `p_monte_carlo` et `esperance_h0`) sont gardés : le passage va dans leur sens.
- « Tiré vers zéro » porte sur l'écart O − A et son rapport, non sur le X², qui rejette encore 6,2 % des jeux. Le texte parle bien de l'écart : rien à changer.

**R37 et R38 restent valables.** Le passage ne révèle aucun défaut de calcul et ne change aucun texte porté par l'objet. La réserve de M1317 (nouvelle production, nouveau visa) est levée. Leur régénération avec #667 reste prévue (M1316).

## 4. Valeur à citer pour le X², et documentation

**Valeurs à citer sous une table vraie, au seuil de 5 %** : **6,4 %** (`vraie`) et **7,2 %** (`sexe`), EMC 0,2 point : ce que l'outil rend dans le passage. La référence indépendante donne 6,0 et 6,8 %. Les 6,60 et 7,02 % de l'audit ne se citent que comme trace. Les 5,98 % de la réserve d'audit sont la valeur attendue, non une mesure de l'outil ; elle se cite comme référence, pas seule.

**Texte proposé à `docwriter`** (section du suivi ; statut : constat de simulation) :

> Le suivi a été éprouvé sur des portefeuilles simulés tête par tête : 20 000 jeux par cas, 6 000 têtes et environ 150 décès par jeu, une seule loi. Sous une table vraie, l'intervalle à 95 % du rapport global couvre 1 dans 95,6 % des jeux ; les tests des signes et des suites rejettent la table dans 3,4 à 3,6 % des jeux, pour un seuil de 5 %. Le test du X² la rejette dans 6,4 % des jeux, et 7,2 % avec une table par sexe : ses réplications tiennent l'exposition pour fixe, alors qu'un décès l'interrompt (issue #667). Quand la table est estimée sur un nombre de décès voisin de celui du suivi, l'intervalle global exclut 1 dans 14 % des jeux, même à mortalité inchangée. Quand la période du suivi a servi à construire la table, il ne l'exclut plus que dans 0,5 % des jeux : l'écart est tiré vers zéro. L'erreur de Monte-Carlo de ces proportions est d'au plus 0,3 point. Ces valeurs ne se transposent pas à un autre portefeuille ; pour le X², l'excès est plus fort aux âges élevés.

Pour le dernier point, citer l'avis sur le X² (11 à 15 % sur des rentiers). L'`ECART ADMIS` se dit dans le constat, non dans la section de méthode : « Une des 26 comparaisons sort de sa bande, dans la marge admise ; un recalcul indépendant sur les mêmes portefeuilles l'attribue au tirage, non au code. »

## 5. Critères d'acceptation de #662

| Critère | État | Preuve |
|---|---|---|
| Tableau du § 11 de la spécification rempli | **satisfait, une ligne reportée** | ci-dessous |
| Relevé versé, avec les versions de R et des packages | **satisfait une fois le relevé et le présent avis commités** | R 4.3.3 et empreinte des sources de `tablexp` dans le relevé ; R 4.3.3 et `survival` 3.5.8 dans `valeurs_suivi_pyears.csv` |
| Graines déclarées | **satisfait** | `tests/controles/graines_admises.csv`, plage 22 720 000 à 22 844 999 |

| Contrôle du § 11 | Résultat |
|---|---|
| Table vraie, 2 000 jeux au moins | 20 000 jeux ; couverture 95,63 %, au-dessus du nominal |
| Facteur 1,2 sur un segment | l'intervalle du segment couvre 1,2 dans 95,36 % des jeux |
| Table estimée, périodes disjointes puis chevauchantes | 14,15 % (§ 4.3 : 14,3 ± 0,4) ; 0,52 % (§ 8 : 0,6) |
| Table de génération | **sans objet ici** : axe codé avec #663, à y vérifier |
| Identité comparés + non comparés | tests unitaires de `test_suivi.R` [L] |
| Même calcul par `construire_table()` et par le suivi | tests unitaires, `identical()` [L] |
| `survival::pyears()` et `stats::poisson.test()` | relevé figé, lu par `test_suivi.R` à 1e-12 en relatif [L] |

La ligne « table de génération » est à reporter explicitement à #663 à la fermeture de #662.

## 6. Recalcul du § 2 : méthode

- Fonctions `tirer_ensemble()`, `cellules_lot()` et `p_tests()` du script du passage, prises telles quelles ; lots tirés par `tirer_ensemble(l, 100, 20000, 20500)`, comme le passage. Seul code commun avec l'outil : le simulateur, la table GM et `sous_graine()`.
- Graines des réplications : 71 400 000 + 1 000 k + l, k étant le rang du cas (1 `vraie`, 4 `chevauchement`, 5 `sexe`) et l le lot ; hors de la plage du passage.
- p du calcul indépendant : 499 réplications ; si p ≤ 0,15, 9 999 de plus, d'où une p précise π. Rejets prévus : somme de P(Binomiale(499, π) ≤ 24).
- Lots choisis sans tirage au sort ; la comparaison étant faite jeu par jeu, ce choix n'y introduit pas de biais.
- Durée : huit minutes environ. Script de séance, non versé.
