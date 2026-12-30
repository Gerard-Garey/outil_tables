> *Rédigé par l'agent actuary-approfondi (IA)*, 29/12/2026.

# Constat de couverture de #648 : lecture (B76, étape (5))

**De quoi il s'agit.** Sur des portefeuilles simulés sous une loi connue, on mesure deux choses :
- à quelle fréquence l'intervalle à 95 % de l'étape `incertitude` contient la bonne valeur ;
- à quelle fréquence la rente après marge par quantile atteint sa cible.

**Conclusion.**
- **Aucune règle d'arrêt ne joue** : aucun défaut du moteur n'est révélé, à la précision de ces règles (§ 2).
- **Le tirage est décrit à un niveau compatible avec le niveau déclaré, sauf dans deux tranches d'âges.** Contre la moyenne de la méthode, 201 lectures sur 203 sont compatibles. Les deux autres sont sous le niveau : P3, 20-24 et 25-29 ans.
- **L'intervalle et la marge ne corrigent ni le lissage, ni la loi de fermeture.** Contre la loi vraie, 60 lectures sur 203 sont sous le niveau, 22 au-dessus et 121 compatibles. La part tombe à 0,0 % dans certains cas.
- **Aucun texte du moteur n'est à corriger** (§ 6). R36 n'a pas à changer.

**Statut de tout ce qui suit : constat de simulation.** Aucune couverture n'est garantie.

## 1. Ce qui a tourné

- **Script** : `tests/mesures/constat_couverture_bootstrap.R`, commit `d398de0`, clone figé et propre. Règles fixées avant le passage : `2026-12-28-b76-specification-531-648-actuary.md`, § 9 et 9.7, commit `65dd6bd`.
- **Code du moteur** : empreinte `d63e208b6c3d7f855d476969fbdb9096`, la même que celle de R36.
- **Passage** : 4 300 portefeuilles sur 4 300, une seule agrégation, code 0, 5 tests sans échec. Sortie brute : `2026-12-29-b76-constat-couverture-releve.md`.
- **Plateforme** : R 4.3.3, x86_64-pc-linux-gnu, BLAS et LAPACK 3.12.0, calcul séquentiel. Ce n'est pas la plateforme de référence.
- **Graines** : portefeuilles 22562001 à 22564500, tirage des têtes 22565001 à 22567500.
- **Réglages** : 400 réplications, niveau 0,95 ; 12 000 têtes en F et en P, 2 100 en M1. Lissage de 40 à 90 ans en F, de 20 à 90 ans en P ; raccordement à 86 ans et fin de table à 120 ans en F.
- **Lois vraies** : GM, Gompertz-Makeham ; « GM puis Kannisto », GM jusqu'à 80 ans, puis Kannisto ; TH 00-02.

| Scénario | Loi vraie | Méthode | Portefeuilles | Refusés à la construction | Sans intervalle | Événements, moyenne (étendue) | Réplications refusées, moyenne / maximum |
|---|---|---|---|---|---|---|---|
| F1 | GM | lissage quadratique, Denuit-Goderniaux | 300 | 2 | 7 sur 298 | 623 (557 à 700) | 3,3 % / 47,2 % |
| F2 | GM | lissage quadratique, Kannisto K1 | 300 | 2 | 7 sur 298 | 623 (557 à 700) | 3,3 % / 47,2 % |
| F3 | GM | lissage quadratique, Kannisto K2 | 300 | 2 | 7 sur 298 | 623 (557 à 700) | 3,3 % / 47,2 % |
| F4 | GM | lissage quadratique, Coale-Kisker | 300 | 2 | 7 sur 298 | 623 (557 à 700) | 3,3 % / 47,2 % |
| F5 | GM puis Kannisto | lissage quadratique, Denuit-Goderniaux | 300 | 2 | 10 sur 298 | 620 (550 à 693) | 3,4 % / 46,5 % |
| F6 | GM puis Kannisto | lissage quadratique, Kannisto K1 | 300 | 2 | 10 sur 298 | 620 (550 à 693) | 3,4 % / 46,5 % |
| F7 | GM puis Kannisto | lissage quadratique, Kannisto K2 | 300 | 2 | 10 sur 298 | 620 (550 à 693) | 3,4 % / 46,5 % |
| F8 | GM puis Kannisto | lissage quadratique, Coale-Kisker | 300 | 2 | 10 sur 298 | 620 (550 à 693) | 3,4 % / 46,5 % |
| P1 | TH 00-02 | wh_poisson, λ = 1e6 | 300 | 0 | 0 sur 300 | 809 (737 à 892) | 0,0 % / 1,8 % |
| P2 | TH 00-02 | wh_poisson, λ = 1e10 | 300 | 0 | 0 sur 300 | 803 (730 à 873) | 0,0 % / 4,5 % |
| P3 | GM | wh_poisson, λ = 1e6 | 300 | 0 | 0 sur 300 | 629 (551 à 683) | 0,0 % / 0,0 % |
| M1 | GM | SMR sur la loi vraie | 1 000 | 0 | 0 sur 1 000 | 110 (81 à 142) | 0,0 % / 0,0 % |

- **Refus à la construction** : toujours `lissage_taux_hors_domaine`.
- **Sans intervalle** : plus d'un quart des réplications est refusé. La marge l'est alors aussi (`marge_quantile_sans_intervalle`).
- **Réplications refusées, par motif** : `lissage_taux_hors_domaine`, 3 916 dans chacun de F1 à F4 et 4 078 dans chacun de F5 à F8 ; `kannisto_k2_pente_non_positive`, 6 en F3 et 10 en F7 ; `lissage_plage_bornee_sans_exposition`, 29 en P1 et 37 en P2.
- **Portefeuilles communs** : F1 à F4 portent sur les mêmes 300 portefeuilles, F5 à F8 sur 300 autres. P1, P2, P3 et M1 ont chacun les leurs.

## 2. Règles d'arrêt

**R-a (M1, loi vraie, rente viagère à 65 ans) : aucun arrêt.** Les références viennent d'un calcul fait hors du moteur.

| p | Risque | n | Mesure (EMC) | Référence (EMC) | Écart | Seuil | Arrêt |
|---|---|---|---|---|---|---|---|
| 0,75 | longévité | 1 000 | 74,50 (1,38) | 77,0 (0,7) | −2,50 | 4,64 | non |
| 0,75 | décès | 1 000 | 72,30 (1,42) | 75,0 (0,7) | −2,70 | 4,74 | non |
| 0,95 | longévité | 1 000 | 94,20 (0,74) | 95,7 (0,3) | −1,50 | 2,39 | non |
| 0,95 | décès | 1 000 | 94,10 (0,75) | 94,6 (0,4) | −0,50 | 2,54 | non |

Les quatre écarts sont négatifs, sur les mêmes portefeuilles. Aucun n'atteint son seuil. Un écart réel plus petit que le seuil a moins d'une chance sur deux environ d'être détecté.

**R-b (F1 à F8, moyenne de la méthode) : aucun arrêt sur 48 comparaisons**, chacune sur 288 ou 291 portefeuilles, pour 240 exigés. La plus basse est F5, 106-119 ans : 92,01 %, borne de décision 95,87 pour un plancher de 90. La règle ne détecte qu'une couverture inférieure à 86 % environ.

## 3. Résultats

**Lire les tableaux**
- Chaque part, en %, est suivie de son erreur Monte-Carlo (EMC), en points, due au nombre de portefeuilles. Une EMC de 0,0 veut dire que les portefeuilles donnent tous, ou presque, le même résultat, non que la part est certaine.
- *n* : portefeuilles mesurés. Toute part vaut sous condition que la table et son intervalle soient rendus.
- *Loi vraie* : la loi qui a servi à simuler. *Moyenne de la méthode* : la moyenne des tables, ou des rentes avant marge, des portefeuilles acceptés.
- **↓** : « sous le niveau, dans ce scénario ». **↑** : « au-dessus du niveau, dans ce scénario ». Sans signe : « compatible avec le niveau, dans ce scénario ».
- F1 à F4 se lisent sur une seule ligne là où la fermeture ne joue pas : les résultats y sont identiques. De même pour F5 à F8.

### 3.1 Intervalles à 95 %

| Scénario | Âges | n | Loi vraie | Moyenne de la méthode |
|---|---|---|---|---|
| F1 à F4 | 40-85 | 291 | 94,6 (0,6) | 94,9 (0,5) |
| F1 | 86-90 | 291 | 0,1 (0,1) ↓ | 95,9 (1,2) |
| F1 | 91-95 | 291 | 0,0 (0,0) ↓ | 95,9 (1,2) |
| F1 | 96-105 | 291 | 0,0 (0,0) ↓ | 95,9 (1,2) |
| F1 | 106-119 | 291 | 0,0 (0,0) ↓ | 95,9 (1,2) |
| F2 | 86-90 | 291 | 89,2 (1,7) ↓ | 94,8 (1,3) |
| F2 | 91-95 | 291 | 82,2 (2,1) ↓ | 94,4 (1,3) |
| F2 | 96-105 | 291 | 49,8 (2,2) ↓ | 93,8 (1,4) |
| F2 | 106-119 | 291 | 0,7 (0,2) ↓ | 93,9 (1,4) |
| F3 | 86-90 | 291 | 95,4 (1,2) | 95,5 (1,2) |
| F3 | 91-95 | 291 | 94,1 (1,3) | 94,7 (1,3) |
| F3 | 96-105 | 291 | 83,6 (1,7) ↓ | 94,2 (1,4) |
| F3 | 106-119 | 291 | 9,8 (0,6) ↓ | 93,6 (1,4) |
| F4 | 86-90 | 291 | 89,4 (1,7) ↓ | 94,8 (1,3) |
| F4 | 91-95 | 291 | 84,1 (2,1) ↓ | 94,2 (1,3) |
| F4 | 96-105 | 291 | 78,5 (2,3) ↓ | 93,4 (1,4) |
| F4 | 106-109 | 291 | 40,0 (2,0) ↓ | 92,8 (1,5) |
| F5 à F8 | 40-85 | 288 | 93,4 (0,6) | 94,0 (0,6) |
| F5 | 86-90 | 288 | 0,1 (0,1) ↓ | 92,4 (1,6) |
| F5 | 91-95 | 288 | 0,0 (0,0) ↓ | 92,4 (1,6) |
| F5 | 96-105 | 288 | 0,0 (0,0) ↓ | 92,3 (1,6) |
| F5 | 106-119 | 288 | 0,0 (0,0) ↓ | 92,0 (1,6) |
| F6 | 86-90 | 288 | 90,2 (1,7) | 94,8 (1,3) |
| F6 | 91-95 | 288 | 88,1 (1,9) ↓ | 94,7 (1,3) |
| F6 | 96-105 | 288 | 87,1 (2,0) ↓ | 94,2 (1,4) |
| F6 | 106-119 | 288 | 87,4 (1,9) ↓ | 93,4 (1,4) |
| F7 | 86-90 | 288 | 95,6 (1,1) | 96,0 (1,1) |
| F7 | 91-95 | 288 | 95,7 (1,2) | 95,5 (1,2) |
| F7 | 96-105 | 288 | 95,8 (1,2) | 95,6 (1,2) |
| F7 | 106-119 | 288 | 95,7 (1,2) | 95,0 (1,3) |
| F8 | 86-90 | 288 | 90,6 (1,6) | 94,8 (1,3) |
| F8 | 91-95 | 288 | 91,4 (1,6) | 94,5 (1,3) |
| F8 | 96-105 | 288 | 75,4 (1,2) ↓ | 94,5 (1,3) |
| F8 | 106-109 | 288 | 0,6 (0,2) ↓ | 93,8 (1,4) |
| P1 | 20-24 | 300 | 79,0 (2,2) ↓ | 92,5 (1,5) |
| P1 | 25-29 | 300 | 91,5 (1,4) | 93,7 (1,3) |
| P1 | 30-39 | 300 | 90,0 (1,5) ↓ | 94,4 (1,1) |
| P1 | 40-64 | 300 | 91,3 (1,0) ↓ | 93,4 (1,0) |
| P1 | 65-84 | 300 | 93,2 (0,9) | 93,4 (0,9) |
| P1 | 85-90 | 300 | 94,9 (1,1) | 95,2 (1,2) |
| P2 | 20-24 | 300 | 88,0 (1,6) ↓ | 94,3 (1,3) |
| P2 | 25-29 | 300 | 92,6 (1,3) | 94,4 (1,3) |
| P2 | 30-39 | 300 | 83,3 (2,0) ↓ | 94,9 (1,2) |
| P2 | 40-64 | 300 | 79,2 (1,4) ↓ | 94,4 (1,0) |
| P2 | 65-84 | 300 | 91,7 (0,9) ↓ | 93,8 (0,9) |
| P2 | 85-90 | 300 | 87,8 (1,8) ↓ | 94,4 (1,3) |
| P3 | 20-24 | 300 | 84,5 (2,1) ↓ | 85,5 (2,0) ↓ |
| P3 | 25-29 | 300 | 87,3 (1,9) ↓ | 88,5 (1,8) ↓ |
| P3 | 30-39 | 300 | 92,8 (1,2) | 92,9 (1,2) |
| P3 | 40-64 | 300 | 93,0 (1,0) | 93,4 (1,0) |
| P3 | 65-84 | 300 | 94,8 (0,8) | 95,0 (0,8) |
| P3 | 85-90 | 300 | 96,6 (0,9) | 96,7 (0,9) |
| M1 | 20-90 | 1 000 | 93,8 (0,8) | 93,8 (0,8) |

**Âges sans dispersion**, ni couverts ni lus : 120 ans en F1 à F3 et F5 à F7 ; 110 à 120 ans en F4 et F8. Leur valeur est fixée par un paramètre déclaré ou par la fin de la table. La dernière tranche de F4 et F8 s'arrête donc à 109 ans et ne se compare pas à celle des autres.

**Denuit-Goderniaux** : la loi fermée n'a qu'un paramètre ajusté. Les quatre tranches de F1, comme celles de F5, ne sont donc pas quatre constats séparés.

### 3.2 Marge à p = 0,95

Part des portefeuilles où la rente après marge atteint la cible : au moins en longévité, au plus en décès. Rentes à échoir, à 2 %.

| Scénario | Rente | n | Longévité : loi vraie | Longévité : moyenne | Décès : loi vraie | Décès : moyenne |
|---|---|---|---|---|---|---|
| F1 | 65 ans | 291 | 38,8 (2,9) ↓ | 94,8 (1,3) | 100,0 (0,0) ↑ | 95,5 (1,2) |
| F2 | 65 ans | 291 | 97,3 (1,0) | 94,5 (1,3) | 89,7 (1,8) | 95,5 (1,2) |
| F3 | 65 ans | 291 | 94,8 (1,3) | 93,1 (1,5) | 94,2 (1,4) | 95,9 (1,2) |
| F4 | 65 ans | 291 | 96,2 (1,1) | 94,5 (1,3) | 92,8 (1,5) | 95,2 (1,3) |
| F5 | 65 ans | 288 | 35,1 (2,8) ↓ | 94,4 (1,4) | 100,0 (0,0) ↑ | 95,5 (1,2) |
| F6 | 65 ans | 288 | 96,5 (1,1) | 93,1 (1,5) | 89,2 (1,8) ↓ | 95,5 (1,2) |
| F7 | 65 ans | 288 | 95,8 (1,2) | 93,4 (1,5) | 95,8 (1,2) | 96,5 (1,1) |
| F8 | 65 ans | 288 | 95,5 (1,2) | 93,8 (1,4) | 93,1 (1,5) | 96,5 (1,1) |
| P1 | 65 ans, arrêtée à 90 ans | 300 | 94,0 (1,4) | 94,7 (1,3) | 93,0 (1,5) | 92,7 (1,5) |
| P2 | 65 ans, arrêtée à 90 ans | 300 | 96,0 (1,1) | 96,0 (1,1) | 92,3 (1,5) | 92,7 (1,5) |
| P3 | 65 ans, arrêtée à 90 ans | 300 | 94,3 (1,3) | 94,3 (1,3) | 93,7 (1,4) | 94,3 (1,3) |
| M1 | 65 ans, arrêtée à 90 ans | 1 000 | 94,2 (0,7) | 93,8 (0,8) | 94,1 (0,7) | 94,4 (0,7) |
| F1 | 85 ans | 291 | 0,0 (0,0) ↓ | 94,8 (1,3) | 100,0 (0,0) ↑ | 95,9 (1,2) |
| F2 | 85 ans | 291 | 99,7 (0,3) ↑ | 93,8 (1,4) | 78,4 (2,4) ↓ | 94,8 (1,3) |
| F3 | 85 ans | 291 | 98,3 (0,8) | 91,8 (1,6) | 92,1 (1,6) | 95,9 (1,2) |
| F4 | 85 ans | 291 | 99,3 (0,5) ↑ | 94,5 (1,3) | 82,8 (2,2) ↓ | 94,8 (1,3) |
| F5 | 85 ans | 288 | 0,0 (0,0) ↓ | 93,1 (1,5) | 100,0 (0,0) ↑ | 94,4 (1,4) |
| F6 | 85 ans | 288 | 98,6 (0,7) | 94,1 (1,4) | 83,0 (2,2) ↓ | 95,1 (1,3) |
| F7 | 85 ans | 288 | 97,6 (0,9) | 95,5 (1,2) | 94,4 (1,4) | 95,8 (1,2) |
| F8 | 85 ans | 288 | 97,6 (0,9) | 93,8 (1,4) | 88,9 (1,9) ↓ | 94,8 (1,3) |
| P1 | 85 ans, arrêtée à 90 ans | 300 | 94,7 (1,3) | 94,7 (1,3) | 94,7 (1,3) | 94,3 (1,3) |
| P2 | 85 ans, arrêtée à 90 ans | 300 | 99,3 (0,5) ↑ | 93,3 (1,4) | 77,3 (2,4) ↓ | 94,7 (1,3) |
| P3 | 85 ans, arrêtée à 90 ans | 300 | 96,3 (1,1) | 96,3 (1,1) | 97,3 (0,9) | 97,3 (0,9) |
| M1 | 85 ans, arrêtée à 90 ans | 1 000 | 94,2 (0,7) | 94,2 (0,7) | 94,1 (0,7) | 94,2 (0,7) |
| F1 à F4 | 45 à 64 ans | 291 | 97,3 (1,0) | 97,3 (1,0) | 92,8 (1,5) | 92,8 (1,5) |
| F5 à F8 | 45 à 64 ans | 288 | 94,4 (1,4) | 94,4 (1,4) | 92,7 (1,5) | 92,0 (1,6) |
| P1 | 45 à 64 ans | 300 | 98,3 (0,7) | 96,0 (1,1) | 88,7 (1,8) ↓ | 93,3 (1,4) |
| P2 | 45 à 64 ans | 300 | 99,3 (0,5) ↑ | 94,7 (1,3) | 61,7 (2,8) ↓ | 93,0 (1,5) |
| P3 | 45 à 64 ans | 300 | 96,7 (1,0) | 96,3 (1,1) | 92,0 (1,6) | 93,3 (1,4) |
| M1 | 45 à 64 ans | 1 000 | 94,2 (0,7) | 94,3 (0,7) | 94,1 (0,7) | 94,0 (0,8) |

### 3.3 Marge à p = 0,75

| Scénario | Rente | n | Longévité : loi vraie | Longévité : moyenne | Décès : loi vraie | Décès : moyenne |
|---|---|---|---|---|---|---|
| F1 | 65 ans | 291 | 10,3 (1,8) ↓ | 76,3 (2,5) | 99,3 (0,5) ↑ | 74,2 (2,6) |
| F2 | 65 ans | 291 | 86,6 (2,0) ↑ | 71,5 (2,7) | 61,5 (2,9) ↓ | 73,2 (2,6) |
| F3 | 65 ans | 291 | 73,5 (2,6) | 71,8 (2,6) | 69,1 (2,7) | 73,9 (2,6) |
| F4 | 65 ans | 291 | 82,8 (2,2) ↑ | 71,1 (2,7) | 64,6 (2,8) ↓ | 73,5 (2,6) |
| F5 | 65 ans | 288 | 9,4 (1,7) ↓ | 76,0 (2,5) | 99,7 (0,3) ↑ | 73,6 (2,6) |
| F6 | 65 ans | 288 | 84,4 (2,1) ↑ | 76,4 (2,5) | 63,2 (2,8) ↓ | 74,7 (2,6) |
| F7 | 65 ans | 288 | 79,2 (2,4) | 74,7 (2,6) | 70,8 (2,7) | 75,0 (2,6) |
| F8 | 65 ans | 288 | 82,6 (2,2) | 76,7 (2,5) | 68,4 (2,7) | 75,7 (2,5) |
| P1 | 65 ans, arrêtée à 90 ans | 300 | 72,0 (2,6) | 73,7 (2,5) | 76,0 (2,5) | 73,7 (2,5) |
| P2 | 65 ans, arrêtée à 90 ans | 300 | 72,3 (2,6) | 72,3 (2,6) | 74,3 (2,5) | 75,3 (2,5) |
| P3 | 65 ans, arrêtée à 90 ans | 300 | 78,0 (2,4) | 77,7 (2,4) | 74,3 (2,5) | 76,0 (2,5) |
| M1 | 65 ans, arrêtée à 90 ans | 1 000 | 74,5 (1,4) | 73,8 (1,4) | 72,3 (1,4) | 73,2 (1,4) |
| F1 | 85 ans | 291 | 0,0 (0,0) ↓ | 72,5 (2,6) | 100,0 (0,0) ↑ | 75,6 (2,5) |
| F2 | 85 ans | 291 | 92,4 (1,6) ↑ | 69,4 (2,7) | 44,0 (2,9) ↓ | 77,7 (2,4) |
| F3 | 85 ans | 291 | 78,7 (2,4) | 68,4 (2,7) | 66,0 (2,8) ↓ | 77,3 (2,5) |
| F4 | 85 ans | 291 | 90,0 (1,8) ↑ | 69,8 (2,7) | 50,2 (2,9) ↓ | 76,6 (2,5) |
| F5 | 85 ans | 288 | 0,0 (0,0) ↓ | 75,3 (2,5) | 100,0 (0,0) ↑ | 75,0 (2,6) |
| F6 | 85 ans | 288 | 87,8 (1,9) ↑ | 74,3 (2,6) | 55,2 (2,9) ↓ | 78,5 (2,4) |
| F7 | 85 ans | 288 | 77,1 (2,5) | 72,9 (2,6) | 72,9 (2,6) | 79,2 (2,4) |
| F8 | 85 ans | 288 | 84,4 (2,1) ↑ | 75,3 (2,5) | 62,2 (2,9) ↓ | 77,8 (2,5) |
| P1 | 85 ans, arrêtée à 90 ans | 300 | 75,7 (2,5) | 76,3 (2,5) | 74,3 (2,5) | 73,0 (2,6) |
| P2 | 85 ans, arrêtée à 90 ans | 300 | 91,7 (1,6) ↑ | 72,7 (2,6) | 44,7 (2,9) ↓ | 71,7 (2,6) |
| P3 | 85 ans, arrêtée à 90 ans | 300 | 75,7 (2,5) | 75,7 (2,5) | 75,0 (2,5) | 75,0 (2,5) |
| M1 | 85 ans, arrêtée à 90 ans | 1 000 | 74,5 (1,4) | 74,2 (1,4) | 72,3 (1,4) | 72,7 (1,4) |
| F1 à F4 | 45 à 64 ans | 291 | 77,7 (2,4) | 77,0 (2,5) | 73,5 (2,6) | 74,6 (2,6) |
| F5 à F8 | 45 à 64 ans | 288 | 74,7 (2,6) | 75,3 (2,5) | 72,6 (2,6) | 71,5 (2,7) |
| P1 | 45 à 64 ans | 300 | 85,7 (2,0) ↑ | 72,7 (2,6) | 57,3 (2,9) ↓ | 72,3 (2,6) |
| P2 | 45 à 64 ans | 300 | 96,7 (1,0) ↑ | 76,0 (2,5) | 25,7 (2,5) ↓ | 74,0 (2,5) |
| P3 | 45 à 64 ans | 300 | 77,0 (2,4) | 75,7 (2,5) | 71,7 (2,6) | 73,0 (2,6) |
| M1 | 45 à 64 ans | 1 000 | 74,5 (1,4) | 74,9 (1,4) | 72,3 (1,4) | 72,1 (1,4) |

Aucun facteur ne va à l'encontre du risque déclaré. Les facteurs moyens sont dans le relevé.

### 3.4 Rentes avant marge : loi vraie / moyenne de la méthode

Entre parenthèses, l'écart relatif de la moyenne de la méthode, calculé sur les valeurs imprimées. En P et M1, les rentes viagères sont arrêtées à 90 ans et ne se comparent pas à celles de F.

| Scénario | Viagère à 65 ans | Viagère à 85 ans | Temporaire de 45 à 64 ans |
|---|---|---|---|
| F1 | 15,789 / 15,406 (−2,4 %) | 6,754 / 5,673 (−16,0 %) | 16,125 / 16,126 (0,0 %) |
| F2 | 15,789 / 15,898 (+0,7 %) | 6,754 / 7,214 (+6,8 %) | 16,125 / 16,126 (0,0 %) |
| F3 | 15,789 / 15,824 (+0,2 %) | 6,754 / 6,982 (+3,4 %) | 16,125 / 16,126 (0,0 %) |
| F4 | 15,789 / 15,852 (+0,4 %) | 6,754 / 7,071 (+4,7 %) | 16,125 / 16,126 (0,0 %) |
| F5 | 15,848 / 15,442 (−2,6 %) | 6,932 / 5,698 (−17,8 %) | 16,125 / 16,123 (0,0 %) |
| F6 | 15,848 / 15,948 (+0,6 %) | 6,932 / 7,272 (+4,9 %) | 16,125 / 16,123 (0,0 %) |
| F7 | 15,848 / 15,881 (+0,2 %) | 6,932 / 7,063 (+1,9 %) | 16,125 / 16,123 (0,0 %) |
| F8 | 15,848 / 15,900 (+0,3 %) | 6,932 / 7,121 (+2,7 %) | 16,125 / 16,123 (0,0 %) |
| P1 | 14,107 / 14,096 (−0,1 %) | 4,541 / 4,536 (−0,1 %) | 15,770 / 15,794 (+0,2 %) |
| P2 | 14,107 / 14,109 (0,0 %) | 4,541 / 4,645 (+2,3 %) | 15,770 / 15,834 (+0,4 %) |
| P3 | 15,230 / 15,238 (+0,1 %) | 5,013 / 5,013 (0,0 %) | 16,125 / 16,127 (0,0 %) |
| M1 | 15,230 / 15,239 (+0,1 %) | 5,013 / 5,015 (0,0 %) | 16,125 / 16,124 (0,0 %) |

## 4. Lecture

**(1) « L'écart vient de la méthode ou de la loi de fermeture, non du tirage. »** La loi vraie est manquée, la moyenne de la méthode est couverte, et la grandeur lit un âge d'au moins 86 ans (44 lectures).
- Intervalles :
  - F1 : 86-90, 91-95, 96-105, 106-119 ans ;
  - F2 : 86-90, 91-95, 96-105, 106-119 ans ;
  - F3 : 96-105, 106-119 ans ;
  - F4 : 86-90, 91-95, 96-105, 106-109 ans ;
  - F5 : 86-90, 91-95, 96-105, 106-119 ans ;
  - F6 : 91-95, 96-105, 106-119 ans ;
  - F8 : 96-105, 106-109 ans.
- Marge, avec le niveau entre parenthèses :
  - F1 : viagère à 65 ans, longévité (0,75 et 0,95) ; viagère à 85 ans, longévité (0,75 et 0,95) ;
  - F2 : viagère à 65 ans, décès (0,75) ; viagère à 85 ans, décès (0,75 et 0,95) ;
  - F3 : viagère à 85 ans, décès (0,75) ;
  - F4 : viagère à 65 ans, décès (0,75) ; viagère à 85 ans, décès (0,75 et 0,95) ;
  - F5 : viagère à 65 ans, longévité (0,75 et 0,95) ; viagère à 85 ans, longévité (0,75 et 0,95) ;
  - F6 : viagère à 65 ans, décès (0,75 et 0,95) ; viagère à 85 ans, décès (0,75 et 0,95) ;
  - F8 : viagère à 85 ans, décès (0,75 et 0,95).

**(2) « L'écart vient de la méthode de lissage, non du tirage. »** Même constat, sans fermeture (14 lectures).
- Intervalles :
  - P1 : 20-24, 30-39, 40-64 ans ;
  - P2 : 20-24, 30-39, 40-64, 65-84, 85-90 ans.
- Marge :
  - P1 : temporaire de 45 à 64 ans, décès (0,75 et 0,95) ;
  - P2 : viagère à 85 ans, décès (0,75 et 0,95) ; temporaire de 45 à 64 ans, décès (0,75 et 0,95).

**(3) « L'intervalle, ou la marge, n'atteint pas son niveau, même contre la moyenne de la méthode, dans ce scénario. »** Deux lectures, que le script n'assortit d'aucune phrase : les intervalles de P3 à 20-24 ans (85,5 %, EMC 2,0) et à 25-29 ans (88,5 %, EMC 1,8). R-b ne porte pas sur P3. La phrase (1) ou (2) ne s'y applique pas, car la moyenne de la méthode y est manquée aussi. Les décès sont rares à ces âges ; que ce soit la cause est une *hypothèse*, non testée ici.

**(4) « Le biais de la méthode va ici dans le sens de la prudence ; ce n'est pas une marge acquise. »** La marge est au-dessus du niveau contre la loi vraie, mais non contre la moyenne de la méthode (22 lectures). Le script n'imprime pas non plus cette phrase.
  - F1 : viagère à 65 ans, décès (0,75 et 0,95) ; viagère à 85 ans, décès (0,75 et 0,95) ;
  - F2 : viagère à 65 ans, longévité (0,75) ; viagère à 85 ans, longévité (0,75 et 0,95) ;
  - F4 : viagère à 65 ans, longévité (0,75) ; viagère à 85 ans, longévité (0,75 et 0,95) ;
  - F5 : viagère à 65 ans, décès (0,75 et 0,95) ; viagère à 85 ans, décès (0,75 et 0,95) ;
  - F6 : viagère à 65 ans, longévité (0,75) ; viagère à 85 ans, longévité (0,75) ;
  - F8 : viagère à 85 ans, longévité (0,75) ;
  - P1 : temporaire de 45 à 64 ans, longévité (0,75) ;
  - P2 : viagère à 85 ans, longévité (0,75 et 0,95) ; temporaire de 45 à 64 ans, longévité (0,75 et 0,95).

**(5) Le sens de l'écart suit celui des rentes du § 3.4.** Partout où la marge est sous le niveau contre la loi vraie, la rente moyenne de la méthode est trop basse en longévité, trop haute en décès. Partout où elle est au-dessus, c'est l'inverse. Contrôlé par script sur toutes les lignes ↓ et ↑.

**(6) M1** : toutes les lectures sont compatibles avec le niveau, dans ce scénario. La table de référence y est la loi vraie.

**(7) Lectures fragiles.** Contre la loi vraie, 14 lectures ↓ ou ↑ sont à moins d'un point de leur seuil, sur les valeurs imprimées. Aucune ne fonde de conclusion à elle seule :
- F2 : 86-90 ans ; viagère à 85 ans, longévité, 0,95 ;
- F4 : 86-90 ans ; viagère à 65 ans, longévité, 0,75 ; viagère à 85 ans, longévité, 0,95 ;
- P1 : 30-39 ans ; 40-64 ans ; temporaire de 45 à 64 ans, décès, 0,95 ;
- P2 : 65-84 ans ; viagère à 85 ans, longévité, 0,95 ; temporaire de 45 à 64 ans, longévité, 0,95 ;
- F3 : viagère à 85 ans, décès, 0,75 ;
- F6 : viagère à 65 ans, décès, 0,95 ;
- F8 : viagère à 85 ans, décès, 0,95.

Les 406 lectures dépendent les unes des autres : aucune, prise seule et proche de son seuil, ne suffit.

## 5. Ce que ces résultats ne disent pas

- **Quelle fermeture choisir.** Chaque ligne dépend des deux lois vraies simulées et des réglages déclarés. Aucun classement ne s'en déduit.
- **Ce qui se passerait ailleurs** : autre portefeuille, autre loi, autre λ, autre niveau que ceux mesurés, autre nombre de réplications, plusieurs tables. Cela vaut aussi pour R36. Son plan combine Denuit-Goderniaux, risque de longévité, rente viagère à 65 ans à 2 % et p = 0,95, comme une ligne de F1 et de F5 ; ces parts ne lui sont pas transposables.
- **Que « compatible » veut dire « atteint ».** L'EMC laisse passer des écarts de quelques points.
- **Que la marge corrige un biais.** Une ligne ↑ n'est pas une prudence acquise.
- **La part du lissage et celle de la fermeture** dans l'écart en F : elles ne sont pas séparées.
- **L'effet de λ** : P1 et P2 n'ont pas les mêmes portefeuilles, et aucune comparaison n'est prévue.
- **Ce qui n'a pas été simulé** : Brass, GLM sur référence, table unique, stocks successifs ; la marge sous un λ choisi par la LAML.

## 6. Conséquences

### (a) Avertissement `marge_quantile_zone_fermee` : exact, à garder

La seconde phrase dit : « Constat de simulation, sous une loi vraie connue : pour certaines des combinaisons essayées de loi de fermeture, de risque et de rente, une marge au niveau de 95 % n'a pas couvert la vraie valeur de la rente dans bien plus de 5 % des portefeuilles. »

- **Elle est confirmée.** Parmi les 32 marges à 0,95 dont la rente lit la zone fermée, 9 sont sous le niveau contre la loi vraie. La cible y est manquée dans 10,8 % (F6, 65 ans, décès) à 100,0 % des portefeuilles (F1 et F5, 85 ans, longévité).
- **« Certaines »** est le bon mot : les 23 autres ne sont pas sous le niveau.
- **« Sous une loi vraie connue »** reste vrai de chaque portefeuille, mais dit moins que le constat, qui en compte deux.

**Changement : non nécessaire, à peine préférable. Je recommande de garder le texte.** Un avertissement doit rester vrai sans dépendre des scénarios ; les chiffres ont leur place dans la documentation. Si le mainteneur préfère un texte plus complet, voici la seconde phrase à coder :

> Constat de simulation, sous deux lois vraies connues : pour certaines des combinaisons essayées de loi vraie, de loi de fermeture, de risque et de rente, une marge au niveau de 95 % n'a pas couvert la vraie valeur de la rente dans bien plus de 5 % des portefeuilles ; pour deux d'entre elles, elle ne l'a couverte dans aucun.

Ce choix demanderait le visa de `regulatory` sur le texte, la mise à jour de `tests/unitaires/test_marge_quantile.R` et la régénération de R36 : deux textes de message, et les empreintes de l'en-tête. Aucun nombre ne devrait changer (*hypothèse*, à mesurer).

### (b) Statuts et limites du rapport figé : inchangés

| Texte | Verdict | Raison |
|---|---|---|
| `STATUTS_INCERTITUDE`, `bornes` | exact | « Aucune couverture n'est garantie » ; biais de lissage et choix de la loi de fermeture non couverts ; « un intervalle étroit reflète la contrainte de la loi » |
| `COMPLEMENT_STATUT_LAML` | exact | aucun scénario ici n'est sous la LAML |
| Statut du facteur de marge | exact | « niveau non garanti » ; mêmes exclusions |
| Complément LAML du facteur (« la couverture de la marge n'a pas été mesurée sous ce réglage ») | exact | toujours vrai après #648 |
| Avertissement `incertitude_peu_evenements`, paramètre déclaré | exact | aucun scénario lissé n'a moins de 600 événements en moyenne : de 620 à 809 |
| Mentions `zone_fermee_best_estimate_incertitude`, `zone_fermee_best_estimate_quantile`, `table_incertitude`, `incertitude_table_fermee` | exactes | elles réservent déjà l'écart entre la loi de fermeture et les taux réels |

- **Pas d'avertissement nouveau pour le biais de lissage.** Une marge peut manquer la loi vraie sur une table non fermée (P1, P2), et seul le statut du facteur le dit. Cela suffit : l'outil ne sait pas mesurer ce biais sur des données réelles. La documentation doit le montrer.
- **ADR 0028, point 7.4** : la liste des méthodes dont la couverture a été mesurée est dépassée. S'y ajoutent `wh_poisson` à paramètre déclaré, `kannisto_k2` et `coale_kisker` ; `denuit_goderniaux` et `kannisto_k1` le sont désormais par le moteur. Annotation à faire par `architect`.

### (c) Éléments pour `docwriter`

**1. Tableau `tab:admission-incertitude`**, dernière colonne :
- `wh_poisson` sous `declare` : « oui, à λ = 1e6 et 1e10 » ; la remarque sur la mesure exploratoire tombe ;
- les quatre fermetures : « oui, après le lissage quadratique, sous deux lois vraies » ;
- `brass`, `glm_reference` et les trois voies de `table_unique` : toujours « non ».

**2. Section « Constat de couverture »** : ajouter les scénarios du § 1, les règles du § 2, les tableaux du § 3.1 et la lecture du § 4. Texte proposé :
> « L'intervalle décrit la variabilité du tirage, non l'écart entre la méthode et la loi vraie. Contre la moyenne de la méthode, sa couverture est compatible avec 95 % dans toutes les tranches mesurées, sauf deux : sous `wh_poisson` à λ = 1e6 et une loi de Gompertz-Makeham, 85,5 % (2,0) de 20 à 24 ans et 88,5 % (1,8) de 25 à 29 ans. Contre la loi vraie, elle dépend de la loi de fermeture et de la loi vraie. Exemple : avec la fermeture de Denuit-Goderniaux, sous les deux lois simulées, l'intervalle ne contient presque jamais la loi vraie au-delà de 85 ans, 0,1 % (0,1) de 86 à 90 ans et 0,0 % ensuite, alors qu'il contient la moyenne de la méthode dans 95,9 % (1,2) des cas sous la première loi et 92,0 à 92,4 % (1,6) sous la seconde. »

**3. Encadré « Portée du constat »** : retirer le lissage de Poisson à paramètre déclaré et les fermetures de la liste des cas non couverts. Remplacer « une autre loi vraie » par « d'autres lois vraies que celles simulées ». Garder le reste.

**4. Section de la marge par quantile** : tableaux des § 3.2 à 3.4. Texte proposé :
> « La marge par quantile ne vise que l'incertitude d'échantillonnage. Contre la rente moyenne de la méthode, elle est compatible avec son niveau dans tous les scénarios simulés. Contre la rente de la loi vraie, elle peut le manquer de beaucoup, parce que la loi de fermeture ou le lissage déplace la rente. Exemple : fermeture de Denuit-Goderniaux, loi de Gompertz-Makeham, rente viagère à 65 ans, risque de longévité, p = 0,95 ; la cible est atteinte dans 38,8 % (2,9) des 291 portefeuilles mesurés. L'écart peut aussi aller dans le sens de la prudence ; ce n'est pas une marge acquise. Il existe aussi sans fermeture : avec `wh_poisson` à λ = 1e10 sous TH 00-02, la rente temporaire de 45 à 64 ans, risque de décès, atteint sa cible dans 61,7 % (2,8) des 300 portefeuilles. »

**5. À citer avec chaque chiffre** : l'EMC, l'effectif, le scénario, « constat de simulation ». En P et M1, écrire « arrêtée à 90 ans ».

**6. À ne pas écrire** : « couverture vérifiée », « marge suffisante », « fermeture la plus sûre », tout classement, et toute phrase étendue hors de ces scénarios.

## Contrôle de ce compte rendu

- Les tableaux et les listes sont produits par script à partir de la sortie brute.
- Les 406 lectures ont été recalculées sur les valeurs imprimées : aucune différence.
- Les 58 cas des phrases (1) et (2) correspondent en nombre à ceux que le script imprime. Les phrases (3) et (4) ont été ajoutées ici, comme le veut le § 9.7, point 9.
