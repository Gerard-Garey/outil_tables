# Relevé : constats de simulation de l'étape (S) de B79 (#667, #650 ; M1318, M1338)

> *Versé par la session principale (IA) le 02/01/2027.* Sorties brutes de quatre scripts de `tests/mesures/`, sans retouche hors des chemins temporaires, abrégés en `<sortie>` et `<temp>`, et des lignes d'avancement (« lot … »), retirées.

- **Passage unique** sur `4b635884` (clone propre), 02/01/2027, terminé à 08:34 UTC, machine de session, R 4.3.3, hors plateforme de référence, sans interruption.
- **Règle de lecture** : en-tête de chaque script, et spécification du 01/01/2027, § 8 et 19, commitées avant le passage.
- **Bilan** : 48 journaux, tous critères tenus, aucun « ECART », aucun « ECART ADMIS », aucune valeur « A CONSIGNER ».
- **Statut** : constat de simulation.

## `constat_niveau_tests_suivi.R`

### `niveau_tests_suivi`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu ; empreintes MD5 : script 4cbd02e09a34e40cada9c934e0a4edee ; R/validation.R 3afb3b31a018bb733e7a9cfbc2d17f50
R = 4000 jeux par cas ; B = 499 ; seuil 0.05

cas       test            rejets      EMC  lecture
infimes   khi2_pearson     5.65%    0.37% conforme
infimes   signes           4.55%    0.33% conforme
infimes   runs             3.33%    0.28% conforme
unique    khi2_pearson     5.15%    0.35% conforme
unique    signes           3.50%    0.29% conforme
unique    runs             3.17%    0.28% conforme

Borne de lecture : 6.03 % ; durée : 184 s

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

## `constat_ajustement_signes_suites.R` (#650)

### `niveau_glm_sans`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas niveau_glm_sans
R = 10000 jeux ; dossier <sortie>

cas niveau_glm_sans : 10000 jeux retenus, 0 remplacés ; décès 770.0 ; cellules 40.0, dont 0.0 d'attendu inférieur à 0,5 ; signes positifs 19.43 pour une espérance de 19.37

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                  0.06      0.02  -                          0.0 concorde
suites_avant                  2.41      0.15  -                          2.5 concorde
suites_retenue                2.40      0.15  au plus 5.44 : tenu        2.5 concorde
suites_retenue_asympt         2.50      0.16  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `niveau_glm_avec`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas niveau_glm_avec
R = 10000 jeux ; dossier <sortie>

cas niveau_glm_avec : 10000 jeux retenus, 0 remplacés ; décès 770.3 ; cellules 70.0, dont 30.0 d'attendu inférieur à 0,5 ; signes positifs 19.60 pour une espérance de 19.55

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                 99.97      0.02  -                          100.0 concorde
suites_avant                 62.38      0.48  -                          61.8 concorde
suites_retenue                2.03      0.14  au plus 5.44 : tenu        2.0 concorde
suites_retenue_asympt         3.30      0.18  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `niveau_glm_rentiers`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas niveau_glm_rentiers
R = 10000 jeux ; dossier <sortie>

cas niveau_glm_rentiers : 10000 jeux retenus, 0 remplacés ; décès 459.6 ; cellules 47.6, dont 1.4 d'attendu inférieur à 0,5 ; signes positifs 22.81 pour une espérance de 22.27

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                  0.23      0.05  -                          0.2 concorde
suites_avant                  2.13      0.14  -                          2.2 concorde
suites_retenue                2.13      0.14  au plus 5.44 : tenu        2.2 concorde
suites_retenue_asympt         2.91      0.17  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `niveau_brass_sans`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas niveau_brass_sans
R = 10000 jeux ; dossier <sortie>

cas niveau_brass_sans : 10000 jeux retenus, 0 remplacés ; décès 682.6 ; cellules 40.0, dont 0.0 d'attendu inférieur à 0,5 ; signes positifs 19.35 pour une espérance de 19.33

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                  0.12      0.03  -                          0.1 concorde
suites_avant                  2.98      0.17  -                          2.8 concorde
suites_retenue                2.95      0.17  au plus 5.44 : tenu        2.8 concorde
suites_retenue_asympt         3.11      0.17  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `niveau_brass_avec`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas niveau_brass_avec
R = 10000 jeux ; dossier <sortie>

cas niveau_brass_avec : 10000 jeux retenus, 0 remplacés ; décès 682.9 ; cellules 70.0, dont 30.0 d'attendu inférieur à 0,5 ; signes positifs 19.47 pour une espérance de 19.45

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                100.00      0.00  -                          100.0 concorde
suites_avant                 65.33      0.48  -                          64.8 concorde
suites_retenue                2.19      0.15  au plus 5.44 : tenu        2.4 concorde
suites_retenue_asympt         3.89      0.19  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `niveau_brass_rentiers`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas niveau_brass_rentiers
R = 10000 jeux ; dossier <sortie>

cas niveau_brass_rentiers : 10000 jeux retenus, 0 remplacés ; décès 410.1 ; cellules 47.6, dont 1.5 d'attendu inférieur à 0,5 ; signes positifs 22.74 pour une espérance de 22.27

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                  0.34      0.06  -                          0.3 concorde
suites_avant                  2.59      0.16  -                          2.4 concorde
suites_retenue                2.57      0.16  au plus 5.44 : tenu        2.3 concorde
suites_retenue_asympt         3.72      0.19  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `niveau_poisson_sans`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas niveau_poisson_sans
R = 10000 jeux ; dossier <sortie>

cas niveau_poisson_sans : 10000 jeux retenus, 0 remplacés ; décès 885.3 ; cellules 40.0, dont 0.0 d'attendu inférieur à 0,5 ; signes positifs 19.50 pour une espérance de 19.41

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                  0.11      0.03  -                          0.1 concorde
suites_avant                  1.99      0.14  -                          2.1 concorde
suites_retenue                1.99      0.14  au plus 5.44 : tenu        2.1 concorde
suites_retenue_asympt         2.12      0.14  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `niveau_poisson_avec`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas niveau_poisson_avec
R = 10000 jeux ; dossier <sortie>

cas niveau_poisson_avec : 10000 jeux retenus, 0 remplacés ; décès 885.0 ; cellules 70.0, dont 30.0 d'attendu inférieur à 0,5 ; signes positifs 19.66 pour une espérance de 19.58

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                 99.99      0.01  -                          100.0 concorde
suites_avant                 60.09      0.49  -                          60.0 concorde
suites_retenue                1.49      0.12  au plus 5.44 : tenu        1.6 concorde
suites_retenue_asympt         2.59      0.16  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `niveau_poisson_rentiers`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas niveau_poisson_rentiers
R = 10000 jeux ; dossier <sortie>

cas niveau_poisson_rentiers : 10000 jeux retenus, 0 remplacés ; décès 500.6 ; cellules 47.5, dont 1.4 d'attendu inférieur à 0,5 ; signes positifs 22.77 pour une espérance de 22.26

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                  0.17      0.04  -                          0.2 concorde
suites_avant                  1.78      0.13  -                          1.9 concorde
suites_retenue                1.82      0.13  au plus 5.44 : tenu        1.9 concorde
suites_retenue_asympt         2.69      0.16  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `niveau_laml_avec`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas niveau_laml_avec
R = 10000 jeux ; dossier <sortie>

cas niveau_laml_avec : 10000 jeux retenus, 0 remplacés ; décès 884.6 ; cellules 70.0, dont 30.0 d'attendu inférieur à 0,5 ; signes positifs 19.65 pour une espérance de 19.59

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                 99.97      0.02  -                          100.0 concorde
suites_avant                 58.60      0.49  -                          56.5 concorde
suites_retenue                1.14      0.11  au plus 5.44 : tenu        1.0 concorde
suites_retenue_asympt         2.22      0.15  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_glm_sans_alterne`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_glm_sans_alterne
R = 4000 jeux ; dossier <sortie>

cas puissance_glm_sans_alterne : 4000 jeux retenus, 0 remplacés ; décès 780.2 ; cellules 40.0, dont 0.0 d'attendu inférieur à 0,5 ; signes positifs 18.89 pour une espérance de 19.37

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                  0.03      0.02  -                          0.1 concorde
suites_avant                 33.15      0.74  -                          31.6 concorde
suites_retenue               33.10      0.74  -                          31.5 concorde
suites_retenue_asympt        33.92      0.75  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_glm_avec_alterne`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_glm_avec_alterne
R = 4000 jeux ; dossier <sortie>

cas puissance_glm_avec_alterne : 4000 jeux retenus, 0 remplacés ; décès 779.9 ; cellules 70.0, dont 30.0 d'attendu inférieur à 0,5 ; signes positifs 19.14 pour une espérance de 19.58

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                100.00      0.00  -                          100.0 concorde
suites_avant                 93.53      0.39  -                          92.8 concorde
suites_retenue               27.77      0.71  -                          29.1 concorde
suites_retenue_asympt        32.48      0.74  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_glm_rentiers_alterne`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_glm_rentiers_alterne
R = 4000 jeux ; dossier <sortie>

cas puissance_glm_rentiers_alterne : 4000 jeux retenus, 0 remplacés ; décès 466.7 ; cellules 47.5, dont 1.4 d'attendu inférieur à 0,5 ; signes positifs 22.47 pour une espérance de 22.26

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                  0.35      0.09  -                          0.3 concorde
suites_avant                 13.25      0.54  -                          13.7 concorde
suites_retenue               13.23      0.54  -                          13.5 concorde
suites_retenue_asympt        16.15      0.58  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_brass_sans_alterne`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_brass_sans_alterne
R = 4000 jeux ; dossier <sortie>

cas puissance_brass_sans_alterne : 4000 jeux retenus, 0 remplacés ; décès 692.4 ; cellules 40.0, dont 0.0 d'attendu inférieur à 0,5 ; signes positifs 18.91 pour une espérance de 19.33

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                  0.20      0.07  -                          0.1 concorde
suites_avant                 30.05      0.72  -                          30.6 concorde
suites_retenue               29.75      0.72  -                          30.4 concorde
suites_retenue_asympt        30.93      0.73  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_brass_avec_alterne`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_brass_avec_alterne
R = 4000 jeux ; dossier <sortie>

cas puissance_brass_avec_alterne : 4000 jeux retenus, 0 remplacés ; décès 692.2 ; cellules 70.0, dont 30.0 d'attendu inférieur à 0,5 ; signes positifs 19.03 pour une espérance de 19.47

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                100.00      0.00  -                          100.0 concorde
suites_avant                 91.88      0.43  -                          92.2 concorde
suites_retenue               25.97      0.69  -                          23.5 concorde
suites_retenue_asympt        31.10      0.73  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_poisson_sans_alterne`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_poisson_sans_alterne
R = 4000 jeux ; dossier <sortie>

cas puissance_poisson_sans_alterne : 4000 jeux retenus, 0 remplacés ; décès 896.8 ; cellules 40.0, dont 0.0 d'attendu inférieur à 0,5 ; signes positifs 19.12 pour une espérance de 19.42

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                  0.03      0.02  -                          0.1 concorde
suites_avant                 37.35      0.76  -                          36.7 concorde
suites_retenue               37.33      0.76  -                          36.6 concorde
suites_retenue_asympt        37.90      0.77  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_poisson_avec_alterne`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_poisson_avec_alterne
R = 4000 jeux ; dossier <sortie>

cas puissance_poisson_avec_alterne : 4000 jeux retenus, 0 remplacés ; décès 897.0 ; cellules 70.0, dont 30.0 d'attendu inférieur à 0,5 ; signes positifs 19.28 pour une espérance de 19.59

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                100.00      0.00  -                          100.0 concorde
suites_avant                 94.42      0.36  -                          94.3 concorde
suites_retenue               31.18      0.73  -                          31.5 concorde
suites_retenue_asympt        36.65      0.76  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_glm_avec_niveau`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_glm_avec_niveau
R = 4000 jeux ; dossier <sortie>

cas puissance_glm_avec_niveau : 4000 jeux retenus, 0 remplacés ; décès 848.2 ; cellules 70.0, dont 30.0 d'attendu inférieur à 0,5 ; signes positifs 19.60 pour une espérance de 19.59

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                100.00      0.00  -                          100.0 concorde
suites_avant                 60.80      0.77  -                          62.2 concorde
suites_retenue                2.10      0.23  -                          2.1 concorde
suites_retenue_asympt         3.15      0.28  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_glm_avec_pente`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_glm_avec_pente
R = 4000 jeux ; dossier <sortie>

cas puissance_glm_avec_pente : 4000 jeux retenus, 0 remplacés ; décès 889.1 ; cellules 70.0, dont 30.0 d'attendu inférieur à 0,5 ; signes positifs 19.56 pour une espérance de 19.50

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                 99.95      0.04  -                          100.0 concorde
suites_avant                 62.58      0.77  -                          63.3 concorde
suites_retenue                1.82      0.21  -                          2.3 concorde
suites_retenue_asympt         3.67      0.30  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_glm_avec_bosse`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_glm_avec_bosse
R = 4000 jeux ; dossier <sortie>

cas puissance_glm_avec_bosse : 4000 jeux retenus, 0 remplacés ; décès 835.8 ; cellules 70.0, dont 30.0 d'attendu inférieur à 0,5 ; signes positifs 19.59 pour une espérance de 19.46

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                100.00      0.00  -                          100.0 concorde
suites_avant                 78.22      0.65  -                          79.1 concorde
suites_retenue                6.15      0.38  -                          6.3 concorde
suites_retenue_asympt        11.58      0.51  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_glm_avec_fin`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script b05b2d584d8b5cf9c765c93a45051b9e ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_glm_avec_fin
R = 4000 jeux ; dossier <sortie>

cas puissance_glm_avec_fin : 4000 jeux retenus, 0 remplacés ; décès 862.0 ; cellules 70.0, dont 30.0 d'attendu inférieur à 0,5 ; signes positifs 20.05 pour une espérance de 19.90

p lue                    rejets, %       EMC  critère                   spécification, %
signes_avant                 99.98      0.02  -                          100.0 concorde
suites_avant                 83.62      0.59  -                          84.0 concorde
suites_retenue               13.65      0.54  -                          13.4 concorde
suites_retenue_asympt        15.53      0.57  -                          -
p asymptotique des suites non produite : 0 jeux

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

## `constat_niveau_attendus_faibles.R` (#667)

### `taille_ordinaire_150`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas taille_ordinaire_150
R = 20000 jeux ; B = 499 ; dossier <sortie>

cas taille_ordinaire_150 : 20000 jeux retenus, 0 remplacés ; décès observés 153.2 et attendus sous la table 153.2 en moyenne ; cellules 52.6 ; groupes 11.5

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule              6.26      0.17  -                          6.4 concorde
khi2_regroupe             5.15      0.16  au plus 6.00 : tenu        4.9 concorde
deviance_cellule          5.22      0.16  -                          5.5 concorde
deviance_regroupee        5.20      0.16  au plus 6.00 : tenu        -
wilcoxon                  5.16      0.16  -                          4.4 concorde
signes                    3.65      0.13  -                          3.1 concorde
suites                    3.45      0.13  -                          3.3 concorde
un au moins des 3        11.18      0.32  - (10000 premiers jeux)    10.5 concorde

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `taille_ordinaire_500`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas taille_ordinaire_500
R = 10000 jeux ; B = 499 ; dossier <sortie>

cas taille_ordinaire_500 : 10000 jeux retenus, 0 remplacés ; décès observés 511.1 et attendus sous la table 510.8 en moyenne ; cellules 53.0 ; groupes 28.8

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule              5.47      0.23  -                          5.5 concorde
khi2_regroupe             5.23      0.22  au plus 6.00 : tenu        4.8 concorde
deviance_cellule          5.01      0.22  -                          5.1 concorde
deviance_regroupee        4.99      0.22  au plus 6.00 : tenu        -
wilcoxon                  4.62      0.21  -                          5.1 concorde
signes                    3.20      0.18  -                          3.2 concorde
suites                    3.61      0.19  -                          3.9 concorde

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `taille_ordinaire_1000`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas taille_ordinaire_1000
R = 6000 jeux ; B = 499 ; dossier <sortie>

cas taille_ordinaire_1000 : 6000 jeux retenus, 0 remplacés ; décès observés 1022.0 et attendus sous la table 1021.6 en moyenne ; cellules 53.0 ; groupes 36.4

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule              5.85      0.30  -                          -
khi2_regroupe             4.95      0.28  au plus 6.61 : tenu        -
deviance_cellule          5.20      0.29  -                          -
deviance_regroupee        4.95      0.28  au plus 6.61 : tenu        -
wilcoxon                  5.05      0.28  -                          -
signes                    3.92      0.25  -                          -
suites                    3.53      0.24  -                          -

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `taille_ordinaire_5000`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas taille_ordinaire_5000
R = 3000 jeux ; B = 499 ; dossier <sortie>

cas taille_ordinaire_5000 : 3000 jeux retenus, 0 remplacés ; décès observés 5107.4 et attendus sous la table 5107.0 en moyenne ; cellules 53.0 ; groupes 47.0

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule              4.40      0.37  -                          -
khi2_regroupe             4.60      0.38  au plus 6.87 : tenu        -
deviance_cellule          4.53      0.38  -                          -
deviance_regroupee        4.47      0.38  au plus 6.87 : tenu        -
wilcoxon                  3.93      0.35  -                          -
signes                    3.13      0.32  -                          -
suites                    3.60      0.34  -                          -

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `taille_rentiers_150`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas taille_rentiers_150
R = 20000 jeux ; B = 499 ; dossier <sortie>

cas taille_rentiers_150 : 20000 jeux retenus, 0 remplacés ; décès observés 146.8 et attendus sous la table 146.7 en moyenne ; cellules 45.5 ; groupes 11.9

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             15.04      0.25  -                          14.8 concorde
khi2_regroupe             5.33      0.16  au plus 6.00 : tenu        4.6 concorde
deviance_cellule          6.91      0.18  -                          6.7 concorde
deviance_regroupee        4.92      0.15  au plus 6.00 : tenu        -
wilcoxon                  6.38      0.17  -                          5.8 concorde
signes                    3.84      0.14  -                          3.4 concorde
suites                    3.27      0.13  -                          3.2 concorde
un au moins des 3        11.19      0.32  - (10000 premiers jeux)    10.9 concorde

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `taille_rentiers_500`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas taille_rentiers_500
R = 10000 jeux ; B = 499 ; dossier <sortie>

cas taille_rentiers_500 : 10000 jeux retenus, 0 remplacés ; décès observés 500.4 et attendus sous la table 500.6 en moyenne ; cellules 47.5 ; groupes 32.0

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             13.18      0.34  -                          13.2 concorde
khi2_regroupe             4.88      0.22  au plus 6.00 : tenu        4.9 concorde
deviance_cellule          6.21      0.24  -                          6.7 concorde
deviance_regroupee        4.92      0.22  au plus 6.00 : tenu        -
wilcoxon                  6.26      0.24  -                          5.9 concorde
signes                    3.76      0.19  -                          3.6 concorde
suites                    3.45      0.18  -                          3.8 concorde

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `taille_rentiers_1000`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas taille_rentiers_1000
R = 6000 jeux ; B = 499 ; dossier <sortie>

cas taille_rentiers_1000 : 6000 jeux retenus, 0 remplacés ; décès observés 1001.1 et attendus sous la table 1001.2 en moyenne ; cellules 48.6 ; groupes 39.8

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             13.30      0.44  -                          -
khi2_regroupe             5.40      0.29  au plus 6.61 : tenu        -
deviance_cellule          6.40      0.32  -                          -
deviance_regroupee        5.22      0.29  au plus 6.61 : tenu        -
wilcoxon                  6.12      0.31  -                          -
signes                    3.78      0.25  -                          -
suites                    3.47      0.24  -                          -

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `taille_rentiers_5000`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas taille_rentiers_5000
R = 3000 jeux ; B = 499 ; dossier <sortie>

cas taille_rentiers_5000 : 3000 jeux retenus, 0 remplacés ; décès observés 5003.9 et attendus sous la table 5005.8 en moyenne ; cellules 50.5 ; groupes 45.7

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             11.07      0.57  -                          11.2 concorde
khi2_regroupe             4.53      0.38  au plus 6.87 : tenu        5.3 concorde
deviance_cellule          5.83      0.43  -                          5.9 concorde
deviance_regroupee        4.13      0.36  au plus 6.87 : tenu        -
wilcoxon                  5.73      0.42  -                          6.0 concorde
signes                    3.70      0.34  -                          4.1 concorde
suites                    3.90      0.35  -                          3.4 concorde

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_ordinaire_niveau`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_ordinaire_niveau
R = 5000 jeux ; B = 499 ; dossier <sortie>

cas puissance_ordinaire_niveau : 5000 jeux retenus, 0 remplacés ; décès observés 559.2 et attendus sous la table 508.5 en moyenne ; cellules 53.0 ; groupes 28.8

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             20.94      0.58  -                          20.7 concorde
khi2_regroupe            25.70      0.62  -                          25.2 concorde
deviance_cellule         12.88      0.47  -                          -
deviance_regroupee       15.16      0.51  -                          -
wilcoxon                 44.64      0.70  -                          -
signes                   28.30      0.64  -                          -
suites                    6.90      0.36  -                          -

X2 regroupé moins X2 par cellule, mêmes jeux : +4.76 points, erreur type 0.62

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_ordinaire_pente`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_ordinaire_pente
R = 5000 jeux ; B = 499 ; dossier <sortie>

cas puissance_ordinaire_pente : 5000 jeux retenus, 0 remplacés ; décès observés 619.8 et attendus sous la table 503.0 en moyenne ; cellules 52.9 ; groupes 28.7

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             94.06      0.33  -                          -
khi2_regroupe            99.38      0.11  -                          -
deviance_cellule         95.02      0.31  -                          -
deviance_regroupee       98.48      0.17  -                          -
wilcoxon                 84.74      0.51  -                          -
signes                   29.32      0.64  -                          -
suites                   59.52      0.69  -                          -

X2 regroupé moins X2 par cellule, mêmes jeux : +5.32 points, erreur type 0.32

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_ordinaire_alterne`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_ordinaire_alterne
R = 5000 jeux ; B = 499 ; dossier <sortie>

cas puissance_ordinaire_alterne : 5000 jeux retenus, 0 remplacés ; décès observés 518.1 et attendus sous la table 510.5 en moyenne ; cellules 52.9 ; groupes 28.9

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             38.28      0.69  -                          37.6 concorde
khi2_regroupe            53.36      0.71  -                          53.9 concorde
deviance_cellule         46.62      0.71  -                          -
deviance_regroupee       53.20      0.71  -                          -
wilcoxon                  2.44      0.22  -                          -
signes                    2.26      0.21  -                          -
suites                   14.32      0.50  -                          -

X2 regroupé moins X2 par cellule, mêmes jeux : +15.08 points, erreur type 0.73

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_rentiers_alterne`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_rentiers_alterne
R = 5000 jeux ; B = 499 ; dossier <sortie>

cas puissance_rentiers_alterne : 5000 jeux retenus, 0 remplacés ; décès observés 508.1 et attendus sous la table 500.0 en moyenne ; cellules 47.6 ; groupes 32.1

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             54.12      0.70  -                          54.8 concorde
khi2_regroupe            54.16      0.70  -                          54.3 concorde
deviance_cellule         49.38      0.71  -                          -
deviance_regroupee       52.56      0.71  -                          -
wilcoxon                  4.70      0.30  -                          -
signes                    2.60      0.23  -                          -
suites                   15.12      0.51  -                          -

X2 regroupé moins X2 par cellule, mêmes jeux : +0.04 points, erreur type 0.65

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `puissance_ordinaire_fin`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas puissance_ordinaire_fin
R = 5000 jeux ; B = 499 ; dossier <sortie>

cas puissance_ordinaire_fin : 5000 jeux retenus, 0 remplacés ; décès observés 523.9 et attendus sous la table 509.2 en moyenne ; cellules 52.9 ; groupes 28.7

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             32.14      0.66  -                          32.3 concorde
khi2_regroupe            37.88      0.69  -                          37.9 concorde
deviance_cellule         24.40      0.61  -                          -
deviance_regroupee       28.78      0.64  -                          -
wilcoxon                 10.92      0.44  -                          -
signes                    5.80      0.33  -                          -
suites                    4.86      0.30  -                          -

X2 regroupé moins X2 par cellule, mêmes jeux : +5.74 points, erreur type 0.65

Bilan : R version 4.3.3 (2024-02-29) ; 3 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `fine_ordinaire_2_ind`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas fine_ordinaire_2_ind
R = 10000 jeux ; B = 499 ; dossier <sortie>

cas fine_ordinaire_2_ind : 10000 jeux retenus, 0 remplacés ; décès observés 153.3 et attendus sous la table 153.2 en moyenne ; cellules 207.3 ; groupes 12.1

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule              8.30      0.28  -                          8.1 concorde
khi2_regroupe             4.69      0.21  au plus 6.00 : tenu        5.1 concorde
deviance_cellule          6.10      0.24  -                          5.9 concorde
deviance_regroupee        4.59      0.21  au plus 6.00 : tenu        -
wilcoxon                  5.13      0.22  -                          5.0 concorde
signes                    4.25      0.20  -                          3.9 concorde
suites                    4.19      0.20  -                          4.2 concorde

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `fine_ordinaire_2_pos`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas fine_ordinaire_2_pos
R = 10000 jeux ; B = 499 ; dossier <sortie>

cas fine_ordinaire_2_pos : 10000 jeux retenus, 0 remplacés ; décès observés 153.2 et attendus sous la table 153.2 en moyenne ; cellules 207.3 ; groupes 12.5

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule              8.40      0.28  -                          8.1 concorde
khi2_regroupe             5.06      0.22  au plus 6.00 : tenu        4.8 concorde
deviance_cellule          6.34      0.24  -                          6.3 concorde
deviance_regroupee        4.93      0.22  au plus 6.00 : tenu        -
wilcoxon                  5.41      0.23  -                          5.3 concorde
signes                    3.71      0.19  -                          3.5 concorde
suites                    4.06      0.20  -                          4.2 concorde

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `fine_rentiers_2_ind`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas fine_rentiers_2_ind
R = 10000 jeux ; B = 499 ; dossier <sortie>

cas fine_rentiers_2_ind : 10000 jeux retenus, 0 remplacés ; décès observés 146.8 et attendus sous la table 146.8 en moyenne ; cellules 171.1 ; groupes 12.0

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             30.50      0.46  -                          30.0 concorde
khi2_regroupe             5.30      0.22  au plus 6.00 : tenu        5.2 concorde
deviance_cellule         12.66      0.33  -                          12.4 concorde
deviance_regroupee        5.32      0.22  au plus 6.00 : tenu        -
wilcoxon                  7.61      0.27  -                          7.6 concorde
signes                    4.93      0.22  -                          4.7 concorde
suites                    3.62      0.19  -                          3.6 concorde

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `fine_rentiers_2_pos`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas fine_rentiers_2_pos
R = 10000 jeux ; B = 499 ; dossier <sortie>

cas fine_rentiers_2_pos : 10000 jeux retenus, 0 remplacés ; décès observés 146.7 et attendus sous la table 146.7 en moyenne ; cellules 171.0 ; groupes 12.0

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             33.20      0.47  -                          34.0 concorde
khi2_regroupe             5.20      0.22  au plus 6.00 : tenu        5.0 concorde
deviance_cellule         12.33      0.33  -                          12.2 concorde
deviance_regroupee        5.11      0.22  au plus 6.00 : tenu        -
wilcoxon                 12.80      0.33  -                          12.3 concorde
signes                    5.04      0.22  -                          4.8 concorde
suites                    3.27      0.18  -                          3.6 concorde

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `fine_ordinaire_6_ind`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas fine_ordinaire_6_ind
R = 10000 jeux ; B = 499 ; dossier <sortie>

cas fine_ordinaire_6_ind : 10000 jeux retenus, 0 remplacés ; décès observés 153.1 et attendus sous la table 153.2 en moyenne ; cellules 589.7 ; groupes 10.5

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             16.96      0.38  -                          -
khi2_regroupe             5.08      0.22  au plus 6.00 : tenu        -
deviance_cellule         11.33      0.32  -                          -
deviance_regroupee        5.30      0.22  au plus 6.00 : tenu        -
wilcoxon                  5.43      0.23  -                          -
signes                    4.45      0.21  -                          -
suites                    4.26      0.20  -                          -

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `fine_ordinaire_6_pos`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas fine_ordinaire_6_pos
R = 10000 jeux ; B = 499 ; dossier <sortie>

cas fine_ordinaire_6_pos : 10000 jeux retenus, 590 remplacés ; décès observés 153.6 et attendus sous la table 153.2 en moyenne ; cellules 589.9 ; groupes 11.5

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             16.53      0.37  -                          16.2 concorde
khi2_regroupe             4.84      0.21  au plus 6.00 : tenu        5.2 concorde
deviance_cellule         12.86      0.33  -                          13.0 concorde
deviance_regroupee        4.69      0.21  au plus 6.00 : tenu        -
wilcoxon                  5.95      0.24  -                          6.2 concorde
signes                    3.82      0.19  -                          3.9 concorde
suites                    3.84      0.19  -                          3.9 concorde

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `fine_rentiers_6_ind`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas fine_rentiers_6_ind
R = 10000 jeux ; B = 499 ; dossier <sortie>

cas fine_rentiers_6_ind : 10000 jeux retenus, 0 remplacés ; décès observés 146.8 et attendus sous la table 146.7 en moyenne ; cellules 440.6 ; groupes 10.3

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             53.71      0.50  -                          54.1 concorde
khi2_regroupe             5.21      0.22  au plus 6.00 : tenu        5.1 concorde
deviance_cellule         28.61      0.45  -                          28.9 concorde
deviance_regroupee        5.31      0.22  au plus 6.00 : tenu        -
wilcoxon                  8.26      0.28  -                          8.5 concorde
signes                    6.02      0.24  -                          6.1 concorde
suites                    3.19      0.18  -                          3.1 concorde

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `fine_rentiers_6_pos`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 56777003ac3a9d1deba1d0ce0cb1c5c4 ; aides 0cf70f5566e1c83766cef6056b6b27af ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29) ; mode passage ; cas fine_rentiers_6_pos
R = 10000 jeux ; B = 499 ; dossier <sortie>

cas fine_rentiers_6_pos : 10000 jeux retenus, 690 remplacés ; décès observés 146.9 et attendus sous la table 146.8 en moyenne ; cellules 440.6 ; groupes 11.0

statistique          rejets, %       EMC  critère                   spécification, %
khi2_cellule             60.73      0.49  -                          60.0 concorde
khi2_regroupe             4.86      0.22  au plus 6.00 : tenu        4.9 concorde
deviance_cellule         40.30      0.49  -                          39.5 concorde
deviance_regroupee        4.91      0.22  au plus 6.00 : tenu        -
wilcoxon                 20.58      0.40  -                          21.1 concorde
signes                    7.02      0.26  -                          7.2 concorde
suites                    2.83      0.17  -                          2.8 concorde

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

## `constat_suivi_portefeuilles.R`

### `portefeuilles_vraie`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 028b4c9eec270b8836008adcb93db4a5 ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29)
Mode passage ; cas vraie ; R = 20000 jeux ; B = 499 ; dossier <sortie>

grandeur                       mesure   attendue        EMC erreur réf  bande (3)  lecture
couverture_globale             0.9563     0.9546     0.0015     0.0001     0.0044  conforme
intervalles_excluant_1         0.7985     0.7955     0.0093     0.0011     0.0280  conforme
rejets_khi2                    0.0486     0.0466     0.0015     0.0015     0.0063  conforme
rejets_signes                  0.0348     0.0338     0.0013     0.0013     0.0054  conforme
rejets_suites                  0.0340     0.0351     0.0013     0.0013     0.0055  conforme
moyenne_O_moins_A              0.1169     0.0000     0.0871     0.0000     0.2612  conforme

descriptif : décès observés 152.6 et attendus 152.5 en moyenne ; intervalles rendus 21 à 21 ; excluent 1 : 0.7985 en moyenne, plafond restitué 1.0500 ; intervalle global excluant 1 : 0.0437
Durée : 2501 s pour 20000 jeux calculés, 0.125 s par jeu ; extrapolée à 20 000 jeux : 42 min

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `portefeuilles_facteur`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 028b4c9eec270b8836008adcb93db4a5 ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29)
Mode passage ; cas facteur ; R = 20000 jeux ; B = 499 ; dossier <sortie>

grandeur                       mesure   attendue        EMC erreur réf  bande (3)  lecture
couverture_1_segment_A         0.9567     0.9562     0.0014     0.0002     0.0044  conforme
couverture_1.2_segment_B       0.9536     0.9556     0.0015     0.0002     0.0044  conforme
exclusion_globale_de_1         0.2142     0.2113     0.0029     0.0007     0.0089  conforme
rejets_khi2                    0.1481     0.1461     0.0025     0.0025     0.0106  conforme
rejets_signes                  0.1157     0.1108     0.0022     0.0022     0.0094  conforme
rejets_suites                  0.0340     0.0325     0.0013     0.0013     0.0053  conforme

descriptif : décès observés 164.1 et attendus 149.5 en moyenne ; intervalles rendus 21 à 21 ; excluent 1 : 2.2851 en moyenne, plafond restitué 1.0500 ; intervalle global excluant 1 : 0.2142
Durée : 3161 s pour 20000 jeux calculés, 0.158 s par jeu ; extrapolée à 20 000 jeux : 53 min

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `portefeuilles_disjointe`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 028b4c9eec270b8836008adcb93db4a5 ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29)
Mode passage ; cas disjointe ; R = 20000 jeux ; B = 499 ; dossier <sortie>

grandeur                       mesure   attendue        EMC erreur réf  bande (3)  lecture
exclusion_globale_de_1         0.1415     0.1403     0.0025     0.0001     0.0074  conforme
rejets_khi2                    0.0795     0.0790     0.0019     0.0019     0.0081  conforme
rejets_signes                  0.0755     0.0783     0.0019     0.0019     0.0081  conforme
rejets_suites                  0.0432     0.0420     0.0014     0.0014     0.0060  conforme

descriptif : décès observés 152.6 et attendus 152.6 en moyenne ; intervalles rendus 21 à 21 ; excluent 1 : 1.3583 en moyenne, plafond restitué 1.0500 ; intervalle global excluant 1 : 0.1415
Durée : 5314 s pour 20000 jeux calculés, 0.266 s par jeu ; extrapolée à 20 000 jeux : 89 min

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `portefeuilles_chevauchement`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 028b4c9eec270b8836008adcb93db4a5 ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29)
Mode passage ; cas chevauchement ; R = 20000 jeux ; B = 499 ; dossier <sortie>

grandeur                       mesure   attendue        EMC erreur réf  bande (3)  lecture
exclusion_globale_de_1         0.0052     0.0067     0.0006     0.0000     0.0017  conforme
rejets_khi2                    0.0379     0.0396     0.0014     0.0014     0.0059  conforme
rejets_signes                  0.0158     0.0152     0.0009     0.0009     0.0037  conforme
rejets_suites                  0.0303     0.0292     0.0012     0.0012     0.0050  conforme

descriptif : décès observés 152.6 et attendus 152.6 en moyenne ; intervalles rendus 21 à 21 ; excluent 1 : 0.5322 en moyenne, plafond restitué 1.0500 ; intervalle global excluant 1 : 0.0052
Durée : 4429 s pour 20000 jeux calculés, 0.221 s par jeu ; extrapolée à 20 000 jeux : 74 min

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```

### `portefeuilles_sexe`

```
R version 4.3.3 (2024-02-29)
tablexp : arbre de travail installé dans <temp>
Arbre : 4b6358841e2c133b23efb52a35e0449d5ccf5d60 ; fichiers modifiés ou non suivis : 0
Plateforme : x86_64-pc-linux-gnu
# script 028b4c9eec270b8836008adcb93db4a5 ; sources du package a83b9c07d23cb2a94d1c4a7fb00d5ea0 ; R version 4.3.3 (2024-02-29)
Mode passage ; cas sexe ; R = 20000 jeux ; B = 499 ; dossier <sortie>

grandeur                       mesure   attendue        EMC erreur réf  bande (3)  lecture
couverture_globale             0.9564     0.9550     0.0015     0.0001     0.0044  conforme
intervalles_excluant_1         0.7535     0.7609     0.0091     0.0011     0.0275  conforme
rejets_khi2                    0.0511     0.0512     0.0016     0.0016     0.0066  conforme
rejets_signes                  0.0362     0.0370     0.0013     0.0013     0.0057  conforme
rejets_suites                  0.0364     0.0362     0.0013     0.0013     0.0056  conforme
moyenne_O_moins_A             -0.0188     0.0000     0.0790     0.0000     0.2370  conforme

descriptif : décès observés 125.9 et attendus 125.9 en moyenne ; intervalles rendus 21 à 21 ; excluent 1 : 0.7535 en moyenne, plafond restitué 1.0500 ; intervalle global excluant 1 : 0.0436
Durée : 2987 s pour 20000 jeux calculés, 0.149 s par jeu ; extrapolée à 20 000 jeux : 50 min

Bilan : R version 4.3.3 (2024-02-29) ; 4 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```
