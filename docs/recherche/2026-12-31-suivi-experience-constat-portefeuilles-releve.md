# Relevé : constat de simulation du suivi d'expérience sur portefeuilles individuels (#662)

> *Versé par la session principale (IA) le 31/12/2026.* Sorties brutes de `tests/mesures/constat_suivi_portefeuilles.R`, mode `passage`, sans retouche hors des chemins temporaires, abrégés en `<sortie>` et `<temp>`.

- **Passage unique** sur `a431a9d` (clone propre), 31/12/2026, de 13:14 à 18:43 UTC, machine de session, R 4.3.3, hors plateforme de référence. Cinq cas, 20 000 jeux chacun, graines de l'en-tête du script.
- **Interruptions** : trois au moins, pendant `vraie`, `facteur` et `disjointe` (limite de durée de la commande, arrêt du conteneur) ; chaque lot ayant sa graine, elles sont sans effet sur les tirages ; reprises au lot suivant par la même commande. Un journal repris ne montre que les lots calculés après la reprise ; le tableau porte sur les 200 lots.
- **Règle de lecture** : en-tête du script, fixée avant le passage. **Bilan : 26 comparaisons, 25 `conforme`, 1 `ECART ADMIS` (`chevauchement`, `rejets_khi2`), aucun `ECART`.**
- **Statut** : constat de simulation. Lecture : `docs/recherche/2026-12-31-suivi-experience-constat-portefeuilles-avis-actuary.md`.

## Cas `vraie`

```
R version 4.3.3 (2024-02-29) 
tablexp : arbre de travail installé dans <temp>
Arbre : a431a9d7e6913c109d91fe5acea9fcb7840ba0b6 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 57a3c5a3401a5ec46e664c679f4d49e9 ; sources du package 7d3a7bc75f094c730cadbec906d53a5e ; R version 4.3.3 (2024-02-29)
Mode passage ; cas vraie ; R = 20000 jeux ; B = 499 ; dossier <sortie>

lot 130 sur 200 ; 130 s écoulées ; 0.144 s par jeu ; reste environ 17 min
lot 140 sur 200 ; 264 s écoulées ; 0.139 s par jeu ; reste environ 14 min
lot 150 sur 200 ; 394 s écoulées ; 0.136 s par jeu ; reste environ 11 min
lot 160 sur 200 ; 527 s écoulées ; 0.135 s par jeu ; reste environ 9 min
lot 170 sur 200 ; 654 s écoulées ; 0.133 s par jeu ; reste environ 7 min
lot 180 sur 200 ; 790 s écoulées ; 0.134 s par jeu ; reste environ 4 min
lot 190 sur 200 ; 932 s écoulées ; 0.135 s par jeu ; reste environ 2 min
lot 200 sur 200 ; 1077 s écoulées ; 0.136 s par jeu ; reste environ 0 min

grandeur                       mesure   attendue        EMC erreur réf  bande (3)  lecture
couverture_globale             0.9563     0.9546     0.0015     0.0001     0.0044  conforme
intervalles_excluant_1         0.7985     0.7955     0.0093     0.0011     0.0280  conforme
rejets_khi2                    0.0636     0.0597     0.0017     0.0017     0.0071  conforme
rejets_signes                  0.0348     0.0338     0.0013     0.0013     0.0054  conforme
rejets_suites                  0.0340     0.0351     0.0013     0.0013     0.0055  conforme
moyenne_O_moins_A              0.1169     0.0000     0.0871     0.0000     0.2612  conforme

descriptif : décès observés 152.6 et attendus 152.5 en moyenne ; intervalles rendus 21 à 21 ; excluent 1 : 0.7985 en moyenne, plafond restitué 1.0500 ; intervalle global excluant 1 : 0.0437
Durée : 1077 s pour 7900 jeux calculés, 0.136 s par jeu ; extrapolée à 20 000 jeux : 45 min

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

## Cas `facteur`

```
R version 4.3.3 (2024-02-29) 
tablexp : arbre de travail installé dans <temp>
Arbre : a431a9d7e6913c109d91fe5acea9fcb7840ba0b6 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 57a3c5a3401a5ec46e664c679f4d49e9 ; sources du package 7d3a7bc75f094c730cadbec906d53a5e ; R version 4.3.3 (2024-02-29)
Mode passage ; cas facteur ; R = 20000 jeux ; B = 499 ; dossier <sortie>

lot 40 sur 200 ; 108 s écoulées ; 0.155 s par jeu ; reste environ 41 min
lot 50 sur 200 ; 273 s écoulées ; 0.161 s par jeu ; reste environ 40 min
lot 60 sur 200 ; 437 s écoulées ; 0.162 s par jeu ; reste environ 38 min
lot 70 sur 200 ; 598 s écoulées ; 0.162 s par jeu ; reste environ 35 min
lot 80 sur 200 ; 751 s écoulées ; 0.160 s par jeu ; reste environ 32 min
lot 90 sur 200 ; 905 s écoulées ; 0.159 s par jeu ; reste environ 29 min
lot 100 sur 200 ; 1061 s écoulées ; 0.158 s par jeu ; reste environ 26 min
lot 110 sur 200 ; 1216 s écoulées ; 0.158 s par jeu ; reste environ 24 min
lot 120 sur 200 ; 1375 s écoulées ; 0.158 s par jeu ; reste environ 21 min
lot 130 sur 200 ; 1533 s écoulées ; 0.158 s par jeu ; reste environ 18 min
lot 140 sur 200 ; 1695 s écoulées ; 0.158 s par jeu ; reste environ 16 min
lot 150 sur 200 ; 1860 s écoulées ; 0.159 s par jeu ; reste environ 13 min
lot 160 sur 200 ; 2020 s écoulées ; 0.159 s par jeu ; reste environ 11 min
lot 170 sur 200 ; 2178 s écoulées ; 0.159 s par jeu ; reste environ 8 min
lot 180 sur 200 ; 2339 s écoulées ; 0.159 s par jeu ; reste environ 5 min
lot 190 sur 200 ; 2500 s écoulées ; 0.159 s par jeu ; reste environ 3 min
lot 200 sur 200 ; 2659 s écoulées ; 0.159 s par jeu ; reste environ 0 min

grandeur                       mesure   attendue        EMC erreur réf  bande (3)  lecture
couverture_1_segment_A         0.9567     0.9562     0.0014     0.0002     0.0044  conforme
couverture_1.2_segment_B       0.9536     0.9556     0.0015     0.0002     0.0044  conforme
exclusion_globale_de_1         0.2142     0.2113     0.0029     0.0007     0.0089  conforme
rejets_khi2                    0.1131     0.1170     0.0023     0.0023     0.0096  conforme
rejets_signes                  0.1157     0.1108     0.0022     0.0022     0.0094  conforme
rejets_suites                  0.0340     0.0325     0.0013     0.0013     0.0053  conforme

descriptif : décès observés 164.1 et attendus 149.5 en moyenne ; intervalles rendus 21 à 21 ; excluent 1 : 2.2851 en moyenne, plafond restitué 1.0500 ; intervalle global excluant 1 : 0.2142
Durée : 2659 s pour 16700 jeux calculés, 0.159 s par jeu ; extrapolée à 20 000 jeux : 53 min

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

## Cas `disjointe`

```
R version 4.3.3 (2024-02-29) 
tablexp : arbre de travail installé dans <temp>
Arbre : a431a9d7e6913c109d91fe5acea9fcb7840ba0b6 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 57a3c5a3401a5ec46e664c679f4d49e9 ; sources du package 7d3a7bc75f094c730cadbec906d53a5e ; R version 4.3.3 (2024-02-29)
Mode passage ; cas disjointe ; R = 20000 jeux ; B = 499 ; dossier <sortie>

lot 180 sur 200 ; 51 s écoulées ; 0.254 s par jeu ; reste environ 8 min
lot 190 sur 200 ; 303 s écoulées ; 0.253 s par jeu ; reste environ 4 min
lot 200 sur 200 ; 561 s écoulées ; 0.255 s par jeu ; reste environ 0 min

grandeur                       mesure   attendue        EMC erreur réf  bande (3)  lecture
exclusion_globale_de_1         0.1415     0.1403     0.0025     0.0001     0.0074  conforme
rejets_khi2                    0.0745     0.0765     0.0019     0.0019     0.0080  conforme
rejets_signes                  0.0755     0.0783     0.0019     0.0019     0.0081  conforme
rejets_suites                  0.0432     0.0420     0.0014     0.0014     0.0060  conforme

descriptif : décès observés 152.6 et attendus 152.6 en moyenne ; intervalles rendus 21 à 21 ; excluent 1 : 1.3583 en moyenne, plafond restitué 1.0500 ; intervalle global excluant 1 : 0.1415
Durée : 561 s pour 2200 jeux calculés, 0.255 s par jeu ; extrapolée à 20 000 jeux : 85 min

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

## Cas `chevauchement`

```
R version 4.3.3 (2024-02-29) 
tablexp : arbre de travail installé dans <temp>
Arbre : a431a9d7e6913c109d91fe5acea9fcb7840ba0b6 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 57a3c5a3401a5ec46e664c679f4d49e9 ; sources du package 7d3a7bc75f094c730cadbec906d53a5e ; R version 4.3.3 (2024-02-29)
Mode passage ; cas chevauchement ; R = 20000 jeux ; B = 499 ; dossier <sortie>

lot 10 sur 200 ; 221 s écoulées ; 0.221 s par jeu ; reste environ 70 min
lot 20 sur 200 ; 451 s écoulées ; 0.225 s par jeu ; reste environ 68 min
lot 30 sur 200 ; 668 s écoulées ; 0.223 s par jeu ; reste environ 63 min
lot 40 sur 200 ; 898 s écoulées ; 0.224 s par jeu ; reste environ 60 min
lot 50 sur 200 ; 1119 s écoulées ; 0.224 s par jeu ; reste environ 56 min
lot 60 sur 200 ; 1356 s écoulées ; 0.226 s par jeu ; reste environ 53 min
lot 70 sur 200 ; 1589 s écoulées ; 0.227 s par jeu ; reste environ 49 min
lot 80 sur 200 ; 1814 s écoulées ; 0.227 s par jeu ; reste environ 45 min
lot 90 sur 200 ; 2028 s écoulées ; 0.225 s par jeu ; reste environ 41 min
lot 100 sur 200 ; 2238 s écoulées ; 0.224 s par jeu ; reste environ 37 min
lot 110 sur 200 ; 2454 s écoulées ; 0.223 s par jeu ; reste environ 33 min
lot 120 sur 200 ; 2686 s écoulées ; 0.224 s par jeu ; reste environ 30 min
lot 130 sur 200 ; 2913 s écoulées ; 0.224 s par jeu ; reste environ 26 min
lot 140 sur 200 ; 3143 s écoulées ; 0.224 s par jeu ; reste environ 22 min
lot 150 sur 200 ; 3361 s écoulées ; 0.224 s par jeu ; reste environ 19 min
lot 160 sur 200 ; 3580 s écoulées ; 0.224 s par jeu ; reste environ 15 min
lot 170 sur 200 ; 3802 s écoulées ; 0.224 s par jeu ; reste environ 11 min
lot 180 sur 200 ; 4033 s écoulées ; 0.224 s par jeu ; reste environ 7 min
lot 190 sur 200 ; 4263 s écoulées ; 0.224 s par jeu ; reste environ 4 min
lot 200 sur 200 ; 4482 s écoulées ; 0.224 s par jeu ; reste environ 0 min

grandeur                       mesure   attendue        EMC erreur réf  bande (3)  lecture
exclusion_globale_de_1         0.0052     0.0067     0.0006     0.0000     0.0017  conforme
rejets_khi2                    0.0621     0.0549     0.0016     0.0016     0.0068  ECART ADMIS
rejets_signes                  0.0158     0.0152     0.0009     0.0009     0.0037  conforme
rejets_suites                  0.0303     0.0292     0.0012     0.0012     0.0050  conforme

descriptif : décès observés 152.6 et attendus 152.6 en moyenne ; intervalles rendus 21 à 21 ; excluent 1 : 0.5322 en moyenne, plafond restitué 1.0500 ; intervalle global excluant 1 : 0.0052
Durée : 4482 s pour 20000 jeux calculés, 0.224 s par jeu ; extrapolée à 20 000 jeux : 75 min

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

## Cas `sexe`

```
R version 4.3.3 (2024-02-29) 
tablexp : arbre de travail installé dans <temp>
Arbre : a431a9d7e6913c109d91fe5acea9fcb7840ba0b6 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 57a3c5a3401a5ec46e664c679f4d49e9 ; sources du package 7d3a7bc75f094c730cadbec906d53a5e ; R version 4.3.3 (2024-02-29)
Mode passage ; cas sexe ; R = 20000 jeux ; B = 499 ; dossier <sortie>

lot 10 sur 200 ; 148 s écoulées ; 0.148 s par jeu ; reste environ 47 min
lot 20 sur 200 ; 293 s écoulées ; 0.146 s par jeu ; reste environ 44 min
lot 30 sur 200 ; 437 s écoulées ; 0.146 s par jeu ; reste environ 41 min
lot 40 sur 200 ; 576 s écoulées ; 0.144 s par jeu ; reste environ 38 min
lot 50 sur 200 ; 714 s écoulées ; 0.143 s par jeu ; reste environ 36 min
lot 60 sur 200 ; 851 s écoulées ; 0.142 s par jeu ; reste environ 33 min
lot 70 sur 200 ; 986 s écoulées ; 0.141 s par jeu ; reste environ 31 min
lot 80 sur 200 ; 1120 s écoulées ; 0.140 s par jeu ; reste environ 28 min
lot 90 sur 200 ; 1254 s écoulées ; 0.139 s par jeu ; reste environ 26 min
lot 100 sur 200 ; 1391 s écoulées ; 0.139 s par jeu ; reste environ 23 min
lot 110 sur 200 ; 1524 s écoulées ; 0.139 s par jeu ; reste environ 21 min
lot 120 sur 200 ; 1659 s écoulées ; 0.138 s par jeu ; reste environ 18 min
lot 130 sur 200 ; 1797 s écoulées ; 0.138 s par jeu ; reste environ 16 min
lot 140 sur 200 ; 1935 s écoulées ; 0.138 s par jeu ; reste environ 14 min
lot 150 sur 200 ; 2074 s écoulées ; 0.138 s par jeu ; reste environ 12 min
lot 160 sur 200 ; 2208 s écoulées ; 0.138 s par jeu ; reste environ 9 min
lot 170 sur 200 ; 2349 s écoulées ; 0.138 s par jeu ; reste environ 7 min
lot 180 sur 200 ; 2498 s écoulées ; 0.139 s par jeu ; reste environ 5 min
lot 190 sur 200 ; 2647 s écoulées ; 0.139 s par jeu ; reste environ 2 min
lot 200 sur 200 ; 2787 s écoulées ; 0.139 s par jeu ; reste environ 0 min

grandeur                       mesure   attendue        EMC erreur réf  bande (3)  lecture
couverture_globale             0.9564     0.9550     0.0015     0.0001     0.0044  conforme
intervalles_excluant_1         0.7535     0.7609     0.0091     0.0011     0.0275  conforme
rejets_khi2                    0.0722     0.0675     0.0018     0.0018     0.0075  conforme
rejets_signes                  0.0362     0.0370     0.0013     0.0013     0.0057  conforme
rejets_suites                  0.0364     0.0362     0.0013     0.0013     0.0056  conforme
moyenne_O_moins_A             -0.0188     0.0000     0.0790     0.0000     0.2370  conforme

descriptif : décès observés 125.9 et attendus 125.9 en moyenne ; intervalles rendus 21 à 21 ; excluent 1 : 0.7535 en moyenne, plafond restitué 1.0500 ; intervalle global excluant 1 : 0.0436
Durée : 2787 s pour 20000 jeux calculés, 0.139 s par jeu ; extrapolée à 20 000 jeux : 46 min

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```
