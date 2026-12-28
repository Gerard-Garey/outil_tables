# Constat de couverture des intervalles de l'étape `incertitude` (bootstrap par têtes) : note de lecture

> *Rédigé par l'agent actuary (IA)*, 27/12/2026, B75, #644, critère 3. Sortie brute en annexe. Lecture seule.

**De quoi il s'agit.** L'étape `incertitude` rend, pour chaque âge d'une table finale, un intervalle obtenu en retirant au hasard les têtes du portefeuille. On vérifie ici, sur des portefeuilles simulés sous une loi connue, à quelle fréquence cet intervalle contient cette loi. Le niveau visé est 95 %.

**Protocole.** 2 600 portefeuilles (« jeux »), 400 réplications chacun, cinq scénarios C1 à C5. Script : `tests/mesures/constat_couverture_bootstrap.R`, au commit `148535c`. Nombres de jeux, graines et règle d'arrêt ont été fixés avant le passage ; une seule passe, aucune relance (*rapporté* par la session).

**Lecture des chiffres**
- Entre parenthèses : l'erreur Monte-Carlo (EMC), en points, due au nombre de jeux.
- *Loi vraie* : la loi qui a servi à simuler.
- *Cible moyenne* : la moyenne des tables obtenues sur les jeux acceptés. C'est ce que l'intervalle vise réellement ; elle ne compte pas le biais de lissage comme une erreur.

**Statut de tout ce qui suit : constat de simulation.** Aucune couverture n'est garantie.

## 1. Verdict

**Aucun dépassement sur les sept comparaisons (C1, C2, C4).** Le code du moteur est donc compatible avec les couvertures attendues, calculées auparavant hors du moteur.

La règle ne permet pas de dire plus :
- Elle compare à des **références**, non au niveau de 95 %. La passer ne signifie pas « couverture de 95 % ». Deux des références sont nettement sous ce niveau : 91,0 et 78,9 %.
- Elle ne détecte que les gros écarts : de 2,7 à 5,5 points selon la comparaison.
- Le plus grand écart rapporté à son erreur est celui de C2 à 40-49 ans : +2,1 points, pour un seuil de 3,0.

C3 et C5 sont descriptifs : aucune règle ne s'y applique.

## 2. Ce que le constat établit, et ce qu'il n'établit pas

| Scénario | Établi dans ce scénario | Non établi |
|---|---|---|
| **C1.** SMR, 110 décès en moyenne | Couverture de 94,3 % (0,7), compatible avec 95 % | La table de référence y est la loi vraie : rien sur l'écart de forme d'une vraie référence |
| **C2.** Lissage quadratique, 40-90 ans, 616 décès | 94,5 à 96,3 % de 40 à 84 ans. **89,6 % (1,3) à 85-90 ans : sous le niveau** | L'effet d'un autre paramètre de lissage |
| **C3.** Lissage quadratique, 20-90 ans, 632 décès | **Intervalles rendus pour 229 portefeuilles sur 500.** 86,5 % (2,0) à 85-90 ans | Que le seuil d'un quart soit le meilleur |
| **C4.** SMR, plusieurs contrats par tête | Par têtes : 93,6 % (1,1). **Par contrats : 82,0 % (1,7)** | Le tirage d'un bloc de plusieurs observations : les contrats, de mêmes dates, sont ici réunis avant le tirage |
| **C5.** Poisson, paramètre choisi par la LAML, 630 décès | 93,5 à 97,1 % à partir de 30 ans | Une sous-couverture avant 30 ans : 91,0 % (2,8) et 92,4 % (2,6) restent compatibles avec 95 % |

### Le défaut à 85-90 ans vient du lissage, non du tirage (C2, C3)
- Contre la cible moyenne, la couverture de C2 remonte à 93,8 % (1,0).
- La loi vraie est au-dessus de l'intervalle dans 9,8 % des cas, au-dessous dans 0,7 %. La table est trop basse à ces âges : biais de −9,5 % à 90 ans, où la couverture tombe à 85,3 % (1,6).
- Ce biais ne disparaît pas avec un portefeuille plus grand. Le prototype donnait 89,7 % à 12 000 têtes et 79,5 % à 50 000 (spécification, § 3.2).

### Les réplications refusées (C3)
- **Beaucoup de portefeuilles n'ont pas d'intervalle.** Sur 500, 144 sont refusés dès la construction. Sur les 356 construits, 127 dépassent un quart de réplications refusées.
- **Le seuil change peu la couverture moyenne** : à 20-24 ans, 96,3 % (1,0) avec le seuil et 96,5 % (0,8) sans.
- **Un seuil strict serait trompeur, indice conforme au prototype.** Sur les 30 jeux à 5 % de refus ou moins, la couverture à 20-24 ans est de 82,0 % (6,4).
- **Au-delà de 40 % de refus, l'intervalle se dégrade** : à 20-24 ans, 75,7 % (5,6) contre la cible moyenne.
- **Entre 25 et 40 %, rien ne tranche.** Le constat ne contredit pas la règle d'un quart (M1241) ; il ne la démontre pas non plus.
- **Bien couvert ne veut pas dire précis.** Dans les jeux avec intervalles, le taux à 20 ans est en moyenne 2,8 fois le vrai, et la couverture y est pourtant de 96,5 % (1,2) : l'intervalle est très large. La sélection y contribue, car un jeu au taux surestimé par hasard a moins de refus.

### Déclarer l'identifiant de tête compte (C4)
Sur les mêmes portefeuilles, la couverture perd 11,6 points (1,5) quand les contrats sont tirés comme s'ils étaient indépendants. L'avertissement `incertitude_unite_contrat` et la décision M1235 sont justifiés. La taille de la perte dépend de la loi du nombre de contrats, choisie pour ce scénario.

### Non couvert par ce constat
- **Méthodes** : Brass, GLM sur référence, `wh_poisson` à paramètre déclaré, les quatre lois de fermeture, les trois voies de la table unique.
- **Données** : stocks successifs, rachat, plusieurs segments, autre loi que Gompertz-Makeham.
- **Réglages** : autre niveau que 0,95, autre nombre de réplications que 400.

Pour deux fermetures, seul le prototype a mesuré quelque chose. À 100 ans, l'intervalle contient la loi vraie dans 0 % des cas sous Denuit-Goderniaux et 61 % sous Kannisto K1 (spécification, § 3.2).

## 3. Avertissement `incertitude_peu_evenements`

**Décision : la phrase de constat doit se limiter à la LAML. Ailleurs, l'avertissement reste, avec un autre texte.**

Le texte actuel affirme, quel que soit le lissage : « aux âges où les événements sont rares, l'intervalle contient la loi vraie moins souvent que son niveau ».
- **Sous `wh_quadratique`, le constat ne confirme pas cette phrase et va contre elle aux jeunes âges.** De 20 à 29 ans, avec 2 événements en moyenne (*mesuré* à part), la couverture est de 96,3 à 96,5 % (C3). À 85-90 ans elle est basse, mais par biais de lissage : plus d'événements n'y remédierait pas.
- **Sous la LAML**, la phrase repose sur le prototype : 75 à 83 % avant 40 ans à 79 décès, 85 à 91 % à 315. C5 est compatible avec lui, sans suffire à lui seul.
- **Sous `wh_poisson` à paramètre déclaré**, rien n'est mesuré.
- **Le seuil de 600 reste une convention.** Le constat ne le confirme ni ne l'infirme.

**Changement à faire** (`R/fermeture.R`, `calculer_incertitude()`) : même code, même condition, même nombre ; seule la fin du message dépend de `critere_lissage`.
- `laml` : texte actuel, inchangé.
- sinon : « Table(s) lissée(s) sur moins de 600 événements : %s. Sous ce réglage du lissage, la couverture de l'intervalle n'a été mesurée sur aucun scénario de moins de 600 événements en moyenne. »

**Tests** : dans `test_incertitude.R`, le test des textes appelle l'étape sans critère et attend le texte actuel. L'appeler avec `critere = "laml"`, et ajouter le cas `declare`.

**Effet** : aucun sur R1 à R33, qui n'ont pas l'étape. Aucun sur R34 (pas de lissage) ni sur R35 (1 667 et 2 541 décès, avertissement non émis). Aucun intervalle ne change : le constat reste valable.

**Gravité** : mineure, mais c'est une affirmation non fondée dans un rapport destiné à des tiers. À corriger dans B75, avant la revue finale.

## 4. Textes pour la documentation (`docwriter`)

**Principe**
> « **Constat de simulation**, sans garantie de couverture. Sur des portefeuilles simulés sous une loi de Gompertz-Makeham connue, à une seule table, au niveau 0,95 et avec 400 réplications, on a mesuré la part des intervalles qui contiennent la loi vraie. L'erreur Monte-Carlo, entre parenthèses, est due au nombre de portefeuilles simulés. »

**Résultats**
> « Positionnement par SMR sur une référence de même forme que la loi vraie, 110 décès en moyenne : 94,3 % (0,7). Lissage quadratique de 40 à 90 ans, 616 décès : 94,5 à 96,3 % de 40 à 84 ans, 89,6 % (1,3) de 85 à 90 ans. Lissage de Poisson à paramètre choisi par la LAML, 630 décès : 93,5 à 97,1 % à partir de 30 ans, 91,0 % (2,8) de 20 à 24 ans et 92,4 % (2,6) de 25 à 29 ans, sur 100 portefeuilles seulement. »

**Biais de lissage**
> « L'intervalle ne corrige pas le biais de lissage. Sous le lissage quadratique, la table simulée est trop basse aux derniers âges, et l'intervalle y manque la loi vraie plus souvent que ne le dit son niveau. Un portefeuille plus grand n'y remédie pas : l'intervalle se resserre autour d'une valeur biaisée. »

**Réplications refusées**
> « Sous le lissage quadratique de 20 à 90 ans, avec 12 000 têtes, 144 portefeuilles sur 500 ont été refusés à la construction, et 127 des 356 autres n'ont pas reçu d'intervalle. Le seuil d'un quart est une règle décidée, que ce constat ne contredit pas ; il ne montre pas qu'elle soit la meilleure. Aux jeunes âges, une couverture élevée y va avec des intervalles très larges et une table en moyenne trop haute : elle ne signale pas une estimation précise. »

**Identifiant de tête**
> « Quand une même personne a plusieurs contrats, l'absence d'identifiant de tête rend les intervalles trop étroits : dans le scénario mesuré (un, deux ou trois contrats de mêmes dates), la couverture passe de 93,6 % (1,1) à 82,0 % (1,7). »

**Portée**
> « Le constat ne couvre ni Brass, ni le GLM sur référence, ni le lissage de Poisson à paramètre déclaré, ni les fermetures, ni la table unique, ni les stocks successifs, ni le rachat. L'admission de ces cas sous l'étape repose sur l'équivalence avec la base où les têtes tirées sont dupliquées, non sur une couverture mesurée. Le seuil de 600 événements de l'avertissement est une convention. »

**À ne pas écrire** : « couverture vérifiée », « intervalle à 95 % valide », ou toute généralisation hors de ces scénarios. Les chiffres du prototype se citent à part, comme tels.

## 5. Conséquences

- **R34 et R35** : inchangées. Le constat ne révèle aucun défaut du moteur ; le visa du mainteneur n'est pas à revoir.
- **#644, critère 3** : rempli à mes yeux. Le passage reste à consigner dans la PR.
- **Validation de fin de branche** : le constat n'y fait pas obstacle. Il reste, pour mon domaine, le message du § 3 et la validation de la documentation après `docwriter`.
- **Suite possible, hors de B75** : couverture sous les fermetures et sous `wh_poisson` à paramètre déclaré.

## Annexe : sortie brute de l'agrégation

*Versée par la session, sans la ligne qui nomme la bibliothèque temporaire. Passage du 27/12/2026, 19:25 à 23:33 UTC, dans un clone propre de `148535c` : C1 et C2, C3 et C4, C5 (1 à 50), C5 (51 à 100), à la suite, puis agrégation. Les 2 600 fichiers de jeux, au bloc-notes de la session, ne sont pas versés : le script les refait à partir de ses graines.*

```
R version 4.3.3 (2024-02-29)

=== T0 : consignation ===
Plateforme : R version 4.3.3 (2024-02-29) ; x86_64-pc-linux-gnu ; BLAS /usr/lib/x86_64-linux-gnu/blas/libblas.so.3.12.0 ; LAPACK /usr/lib/x86_64-linux-gnu/lapack/liblapack.so.3.12.0 ; calcul séquentiel
Arbre : 148535c13b22a70343b641ecd8c2a5b5c1b25a7a ; fichiers modifiés ou non suivis (git status --porcelain) : 0
Empreintes : code de tablexp 745f788cbcb2f4d2b495ee2564e5aef0 ; script a98f57f8af5aca8f943a1be8fd65d301
Paramètres : 1000, 500, 500, 500, 100 jeux (C1, C2, C3, C4, C5) ; 400 réplications ; niveau 0.95
Dossier : 2600 jeux déjà écrits, tous de cette version

=== C1 : 1000 jeux sur 1000 ===
-- tirage par tetes : construction d'origine refusée pour 0 jeux sur 1000 (0.0 %)
   événements : 110 en moyenne (76 à 143) ; part refusée : moyenne 0.0 %, médiane 0.0 %, maximum 0.0 % ; intervalles rendus : 1000 jeux sur 1000
   Couverture (%), intervalles rendus par le moteur
  ages jeux loi_vraie EMC cible_moyenne EMC_moy vraie_sous_borne vraie_au_dessus
 20-90 1000      94.3 0.7          94.4     0.7              2.4             3.3

=== C2 : 500 jeux sur 500 ===
-- tirage par tetes : construction d'origine refusée pour 5 jeux sur 500 (1.0 %) : lissage/lissage_taux_hors_domaine 5
   événements : 616 en moyenne (552 à 682) ; part refusée : moyenne 3.5 %, médiane 0.8 %, maximum 46.2 % ; intervalles rendus : 484 jeux sur 495
   réplications refusées par motif : lissage/lissage_plage_bornee_sans_exposition 1 ; lissage/lissage_taux_hors_domaine 6937
   Couverture (%), intervalles rendus par le moteur
  ages jeux loi_vraie EMC cible_moyenne EMC_moy vraie_sous_borne vraie_au_dessus
 40-49  484      96.3 0.6          96.2     0.6              1.6             2.1
 50-64  484      94.5 0.7          95.1     0.6              1.7             3.7
 65-84  484      94.8 0.6          95.5     0.5              2.3             2.9
 85-90  484      89.6 1.3          93.8     1.0              0.7             9.8

=== C3 : 500 jeux sur 500 ===
-- tirage par tetes : construction d'origine refusée pour 144 jeux sur 500 (28.8 %) : lissage/lissage_taux_hors_domaine 144
   événements : 632 en moyenne (566 à 707) ; part refusée : moyenne 22.0 %, médiane 18.9 %, maximum 62.5 % ; intervalles rendus : 229 jeux sur 356
   réplications refusées par motif : lissage/lissage_taux_hors_domaine 31397
   Couverture (%), intervalles rendus par le moteur
  ages jeux loi_vraie EMC cible_moyenne EMC_moy vraie_sous_borne vraie_au_dessus
 20-24  229      96.3 1.0          98.3     0.7              3.7             0.0
 25-29  229      96.5 1.1          98.0     0.8              3.5             0.0
 30-39  229      93.2 1.2          95.6     1.0              0.3             6.4
 40-64  229      93.2 1.0          93.4     0.9              3.8             3.1
 65-84  229      93.4 0.9          94.7     0.9              3.9             2.6
 85-90  229      86.5 2.0          92.9     1.6              1.7            11.9
   Couverture (%), sans seuil : bornes sur les réplications utiles, quelle que soit la part refusée
  ages jeux loi_vraie EMC cible_moyenne EMC_moy vraie_sous_borne vraie_au_dessus
 20-24  356      96.5 0.8          94.7     1.1              2.5             1.0
 25-29  356      94.6 1.0          95.5     1.0              2.9             2.5
 30-39  356      91.2 1.2          93.5     1.0              0.7             8.0
 40-64  356      93.3 0.8          93.4     0.7              3.4             3.3
 65-84  356      93.7 0.8          94.6     0.8              3.7             2.6
 85-90  356      88.6 1.5          94.1     1.2              1.2            10.2
   Sans seuil, part refusée dans [0,5] % (descriptif)
  ages jeux loi_vraie EMC cible_moyenne EMC_moy vraie_sous_borne vraie_au_dessus
 20-24   30      82.0 6.4          96.7     2.7             18.0             0.0
 25-29   30      93.3 4.2          94.0     4.2              6.7             0.0
 30-39   30      95.3 2.7          96.7     2.2              0.3             4.3
 40-64   30      92.0 2.9          94.8     2.0              6.7             1.3
 65-84   30      93.2 2.8          93.3     3.1              2.2             4.7
 85-90   30      86.7 5.7          95.6     3.5              0.0            13.3
   Sans seuil, part refusée dans (5,10] % (descriptif)
  ages jeux loi_vraie EMC cible_moyenne EMC_moy vraie_sous_borne vraie_au_dessus
 20-24   57      97.5 1.2         100.0     0.0              2.5             0.0
 25-29   57      96.1 2.0          99.3     0.7              3.9             0.0
 30-39   57      91.4 2.8          93.9     2.2              0.4             8.2
 40-64   57      90.7 2.3          90.1     2.2              4.1             5.2
 65-84   57      88.9 2.4          91.1     2.2              6.8             4.3
 85-90   57      78.7 5.1          86.8     4.4              4.1            17.3
   Sans seuil, part refusée dans (10,25] % (descriptif)
  ages jeux loi_vraie EMC cible_moyenne EMC_moy vraie_sous_borne vraie_au_dessus
 20-24  142      98.9 0.6          98.0     0.9              1.1             0.0
 25-29  142      97.3 1.3          98.3     0.9              2.7             0.0
 30-39  142      93.5 1.5          96.1     1.2              0.4             6.1
 40-64  142      94.4 1.1          94.5     1.1              3.1             2.6
 65-84  142      95.3 1.0          96.5     0.9              3.1             1.5
 85-90  142      89.6 2.2          94.8     1.8              1.1             9.4
   Sans seuil, part refusée dans (25,40] % (descriptif)
  ages jeux loi_vraie EMC cible_moyenne EMC_moy vraie_sous_borne vraie_au_dessus
 20-24   76      99.7 0.3          96.6     2.0              0.3             0.0
 25-29   76      95.3 1.8          95.5     1.7              1.3             3.4
 30-39   76      88.4 3.0          90.9     2.7              0.3            11.3
 40-64   76      94.2 1.5          94.4     1.5              1.9             3.9
 65-84   76      94.3 1.7          95.1     1.7              3.9             1.7
 85-90   76      90.1 3.0          93.6     2.8              0.4             9.4
   Sans seuil, part refusée dans (40,100] % (descriptif)
  ages jeux loi_vraie EMC cible_moyenne EMC_moy vraie_sous_borne vraie_au_dessus
 20-24   51      92.5 3.1          75.7     5.6              0.8             6.7
 25-29   51      85.1 4.6          84.3     4.7              2.4            12.5
 30-39   51      86.5 3.9          87.6     3.7              3.1            10.4
 40-64   51      92.8 2.0          92.1     2.0              4.0             3.2
 65-84   51      94.2 1.9          93.2     2.3              2.1             3.7
 85-90   51      96.1 2.5         100.0     0.0              0.0             3.9

=== C4 : 500 jeux sur 500 ===
-- tirage par tetes : construction d'origine refusée pour 0 jeux sur 500 (0.0 %)
   événements : 110 en moyenne (75 à 154) ; part refusée : moyenne 0.0 %, médiane 0.0 %, maximum 0.0 % ; intervalles rendus : 500 jeux sur 500
   Couverture (%), intervalles rendus par le moteur
  ages jeux loi_vraie EMC cible_moyenne EMC_moy vraie_sous_borne vraie_au_dessus
 20-90  500      93.6 1.1          93.6     1.1              3.0             3.4
-- tirage par contrats : construction d'origine refusée pour 0 jeux sur 500 (0.0 %)
   événements : 209 en moyenne (141 à 286) ; part refusée : moyenne 0.0 %, médiane 0.0 %, maximum 0.0 % ; intervalles rendus : 500 jeux sur 500
   Couverture (%), intervalles rendus par le moteur
  ages jeux loi_vraie EMC cible_moyenne EMC_moy vraie_sous_borne vraie_au_dessus
 20-90  500      82.0 1.7          81.6     1.7              7.6            10.4

=== C5 : 100 jeux sur 100 ===
-- tirage par tetes : construction d'origine refusée pour 0 jeux sur 100 (0.0 %)
   événements : 630 en moyenne (578 à 684) ; part refusée : moyenne 0.0 %, médiane 0.0 %, maximum 0.5 % ; intervalles rendus : 100 jeux sur 100
   réplications refusées par motif : lissage/lissage_plage_bornee_sans_exposition 2
   Couverture (%), intervalles rendus par le moteur
  ages jeux loi_vraie EMC cible_moyenne EMC_moy vraie_sous_borne vraie_au_dessus
 20-24  100      91.0 2.8          92.4     2.6              0.0             9.0
 25-29  100      92.4 2.6          93.2     2.5              0.0             7.6
 30-39  100      93.5 2.3          94.0     2.2              0.0             6.5
 40-64  100      97.1 1.1          97.3     1.0              0.4             2.5
 65-84  100      95.3 1.1          96.3     1.0              2.1             2.6
 85-90  100      93.8 2.2          94.8     2.1              4.8             1.3

=== Règle d'arrêt (fixée d'avance) ===
 scenario   tirage  ages couverture  EMC reference EMC_ref ecart seuil depasse
       C1    tetes 20-90      94.30 0.73      94.3     0.5 +0.00  2.66     non
       C2    tetes 40-49      96.32 0.59      94.2     0.8 +2.12  2.99     non
       C2    tetes 50-64      94.55 0.67      94.2     0.8 +0.35  3.13     non
       C2    tetes 65-84      94.78 0.56      93.6     0.8 +1.18  2.93     non
       C2    tetes 85-90      89.57 1.26      91.0     0.8 -1.43  4.47     non
       C4    tetes 20-90      93.60 1.10      94.2     0.3 -0.60  3.41     non
       C4 contrats 20-90      82.00 1.72      78.9     0.6 +3.10  5.46     non
Statut : constat de simulation ; EMC due au nombre de jeux. Aucune couverture n'est garantie.

Bilan : R version 4.3.3 (2024-02-29) ; 2 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

## Complément du 28/12/2026 (`actuary`)

Quatre chiffres de cette note ne figurent pas dans la sortie ci-dessus, que le script donne par tranche d'âge. Ils sont recalculés sur les 2 600 fichiers de jeux d'origine (empreinte du code `745f788c…`) ; scripts non versés.

- C2, 90 ans : table moyenne des 495 jeux acceptés à −9,5 % de la loi vraie (EMC 0,5 point) ; couverture de 85,3 % (1,6) sur 484 jeux.
- C3, 20 ans : taux moyen de 2,8 fois le vrai (0,1) et couverture de 96,5 % (1,2) sur les 229 jeux avec intervalles ; 2,1 fois (0,1) sur les 356 jeux acceptés.
- C3, 20 à 29 ans, **correction du § 3** : 3,4 événements en moyenne sur les 229 jeux avec intervalles, 2,4 sur les 500 jeux, et non 2. La conclusion ne change pas.
