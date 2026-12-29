# Constat de couverture de #648 : relevé (B76, étape (5))

> *Versé par la session principale (IA)*, 29/12/2026. Sortie brute de l'agrégation, sans retouche. Lecture par `actuary-approfondi` dans une note à part.

- **Script** : `tests/mesures/constat_couverture_bootstrap.R`, commit `d398de0`, clone figé ; règles fixées avant le passage (`2026-12-28-b76-specification-531-648-actuary.md`, § 9 et 9.7, commit `65dd6bd`).
- **Passage** : unique, du 29/12/2026 18:39 au 20:58 UTC, trois processus, machine de session (hors plateforme de référence) ; 4 300 portefeuilles sur 4 300, code 0, aucune erreur, aucune relance.
- **Agrégation** : `agregation_b76`, lancée une seule fois, code 0. Règles d'arrêt R-a et R-b : aucun arrêt.
- **Statut** : constat de simulation.

```
R version 4.3.3 (2024-02-29) 
tablexp : arbre de travail installé dans /tmp/RtmpAGRYmF/tablexp_lib_2ca076d5dafb

=== T0 : consignation ===
Plateforme : R version 4.3.3 (2024-02-29) ; x86_64-pc-linux-gnu ; BLAS /usr/lib/x86_64-linux-gnu/blas/libblas.so.3.12.0 ; LAPACK /usr/lib/x86_64-linux-gnu/lapack/liblapack.so.3.12.0 ; calcul séquentiel
Arbre : d398de03c6f3ec9474ed415e27abb8fbfb58176e ; fichiers modifiés ou non suivis (git status --porcelain) : 0
Empreintes : code de tablexp d63e208b6c3d7f855d476969fbdb9096 ; script 9d7f6e074184bc8a05c508797c7b610f
Paramètres : 300, 300, 300, 300, 300, 300, 300, 300, 300, 300, 300, 1000 jeux (F1, F2, F3, F4, F5, F6, F7, F8, P1, P2, P3, M1) ; 400 réplications ; niveau 0.95
Dossier : 4300 jeux déjà écrits, tous de cette version

=== F1 (Gompertz-Makeham ; lissage quadratique, Denuit-Goderniaux) : 300 portefeuilles sur 300 ===
   Construction d'origine refusée : 2 portefeuilles sur 300 : lissage/lissage_taux_hors_domaine 2
   Événements : 623 en moyenne (557 à 700) ; part de réplications refusées : moyenne 3.3 %, maximum 47.2 % ; sans intervalle : 7 portefeuilles sur 298
   Réplications refusées par motif : lissage/lissage_taux_hors_domaine 3916
   Couverture des intervalles à 95 % (%)
    ages jeux loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy
   40-85  291      94.6 0.6 compatible avec le niveau            94.9     0.5 compatible avec le niveau
   86-90  291       0.1 0.1            sous le niveau            95.9     1.2 compatible avec le niveau
   91-95  291       0.0 0.0            sous le niveau            95.9     1.2 compatible avec le niveau
  96-105  291       0.0 0.0            sous le niveau            95.9     1.2 compatible avec le niveau
 106-119  291       0.0 0.0            sous le niveau            95.9     1.2 compatible avec le niveau
   Loi vraie manquée, moyenne de la méthode couverte (86-90 ans ; 91-95 ans ; 96-105 ans ; 106-119 ans) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Sans dispersion, hors des tranches : 120-120 ans, 291 portefeuilles sur 298 ; valeur fixée par un paramètre déclaré ou par la fin de la table : ni intervalle, ni couverture.
   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)
                     rente    risque    p jeux refus loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy facteur_moyen EMC_facteur sens_contraire
          viagère à 65 ans longevite 0.75  291     7      10.3 1.8            sous le niveau            76.3     2.5 compatible avec le niveau        0.9721      0.0002            0.0
          viagère à 65 ans longevite 0.95  291     7      38.8 2.9            sous le niveau            94.8     1.3 compatible avec le niveau        0.9335      0.0003            0.0
          viagère à 65 ans     deces 0.75  291     7      99.3 0.5       au-dessus du niveau            74.2     2.6 compatible avec le niveau        1.0278      0.0002            0.0
          viagère à 65 ans     deces 0.95  291     7     100.0 0.0       au-dessus du niveau            95.5     1.2 compatible avec le niveau        1.0687      0.0003            0.0
          viagère à 85 ans longevite 0.75  291     7       0.0 0.0            sous le niveau            72.5     2.6 compatible avec le niveau        0.9673      0.0002            0.0
          viagère à 85 ans longevite 0.95  291     7       0.0 0.0            sous le niveau            94.8     1.3 compatible avec le niveau        0.9226      0.0003            0.0
          viagère à 85 ans     deces 0.75  291     7     100.0 0.0       au-dessus du niveau            75.6     2.5 compatible avec le niveau        1.0326      0.0002            0.0
          viagère à 85 ans     deces 0.95  291     7     100.0 0.0       au-dessus du niveau            95.9     1.2 compatible avec le niveau        1.0812      0.0004            0.0
 temporaire de 45 à 64 ans longevite 0.75  291     7      77.7 2.4 compatible avec le niveau            77.0     2.5 compatible avec le niveau        0.9224      0.0005            0.0
 temporaire de 45 à 64 ans longevite 0.95  291     7      97.3 1.0 compatible avec le niveau            97.3     1.0 compatible avec le niveau        0.8191      0.0009            0.0
 temporaire de 45 à 64 ans     deces 0.75  291     7      73.5 2.6 compatible avec le niveau            74.6     2.6 compatible avec le niveau        1.0741      0.0006            0.0
 temporaire de 45 à 64 ans     deces 0.95  291     7      92.8 1.5 compatible avec le niveau            92.8     1.5 compatible avec le niveau        1.1879      0.0011            0.0
   Rentes, loi vraie / moyenne de la méthode : viagère à 65 ans 15.789 / 15.406 ; viagère à 85 ans 6.754 / 5.673 ; temporaire de 45 à 64 ans 16.125 / 16.126
   Loi vraie manquée, moyenne de la méthode couverte (viagère à 65 ans, longevite, 0.75 ; viagère à 65 ans, longevite, 0.95 ; viagère à 85 ans, longevite, 0.75 ; viagère à 85 ans, longevite, 0.95) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Marges refusées par motif (12 par portefeuille) : fermeture/marge_quantile_sans_intervalle 84

=== F2 (Gompertz-Makeham ; lissage quadratique, Kannisto K1) : 300 portefeuilles sur 300 ===
   Construction d'origine refusée : 2 portefeuilles sur 300 : lissage/lissage_taux_hors_domaine 2
   Événements : 623 en moyenne (557 à 700) ; part de réplications refusées : moyenne 3.3 %, maximum 47.2 % ; sans intervalle : 7 portefeuilles sur 298
   Réplications refusées par motif : lissage/lissage_taux_hors_domaine 3916
   Couverture des intervalles à 95 % (%)
    ages jeux loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy
   40-85  291      94.6 0.6 compatible avec le niveau            94.9     0.5 compatible avec le niveau
   86-90  291      89.2 1.7            sous le niveau            94.8     1.3 compatible avec le niveau
   91-95  291      82.2 2.1            sous le niveau            94.4     1.3 compatible avec le niveau
  96-105  291      49.8 2.2            sous le niveau            93.8     1.4 compatible avec le niveau
 106-119  291       0.7 0.2            sous le niveau            93.9     1.4 compatible avec le niveau
   Loi vraie manquée, moyenne de la méthode couverte (86-90 ans ; 91-95 ans ; 96-105 ans ; 106-119 ans) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Sans dispersion, hors des tranches : 120-120 ans, 291 portefeuilles sur 298 ; valeur fixée par un paramètre déclaré ou par la fin de la table : ni intervalle, ni couverture.
   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)
                     rente    risque    p jeux refus loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy facteur_moyen EMC_facteur sens_contraire
          viagère à 65 ans longevite 0.75  291     7      86.6 2.0       au-dessus du niveau            71.5     2.7 compatible avec le niveau        0.9647      0.0003            0.0
          viagère à 65 ans longevite 0.95  291     7      97.3 1.0 compatible avec le niveau            94.5     1.3 compatible avec le niveau        0.9149      0.0006            0.0
          viagère à 65 ans     deces 0.75  291     7      61.5 2.9            sous le niveau            73.2     2.6 compatible avec le niveau        1.0319      0.0002            0.0
          viagère à 65 ans     deces 0.95  291     7      89.7 1.8 compatible avec le niveau            95.5     1.2 compatible avec le niveau        1.0785      0.0004            0.0
          viagère à 85 ans longevite 0.75  291     7      92.4 1.6       au-dessus du niveau            69.4     2.7 compatible avec le niveau        0.9129      0.0008            0.0
          viagère à 85 ans longevite 0.95  291     7      99.7 0.3       au-dessus du niveau            93.8     1.4 compatible avec le niveau        0.7901      0.0015            0.0
          viagère à 85 ans     deces 0.75  291     7      44.0 2.9            sous le niveau            77.7     2.4 compatible avec le niveau        1.0874      0.0007            0.0
          viagère à 85 ans     deces 0.95  291     7      78.4 2.4            sous le niveau            94.8     1.3 compatible avec le niveau        1.2153      0.0014            0.0
 temporaire de 45 à 64 ans longevite 0.75  291     7      77.7 2.4 compatible avec le niveau            77.0     2.5 compatible avec le niveau        0.9224      0.0005            0.0
 temporaire de 45 à 64 ans longevite 0.95  291     7      97.3 1.0 compatible avec le niveau            97.3     1.0 compatible avec le niveau        0.8191      0.0009            0.0
 temporaire de 45 à 64 ans     deces 0.75  291     7      73.5 2.6 compatible avec le niveau            74.6     2.6 compatible avec le niveau        1.0741      0.0006            0.0
 temporaire de 45 à 64 ans     deces 0.95  291     7      92.8 1.5 compatible avec le niveau            92.8     1.5 compatible avec le niveau        1.1879      0.0011            0.0
   Rentes, loi vraie / moyenne de la méthode : viagère à 65 ans 15.789 / 15.898 ; viagère à 85 ans 6.754 / 7.214 ; temporaire de 45 à 64 ans 16.125 / 16.126
   Loi vraie manquée, moyenne de la méthode couverte (viagère à 65 ans, deces, 0.75 ; viagère à 85 ans, deces, 0.75 ; viagère à 85 ans, deces, 0.95) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Marges refusées par motif (12 par portefeuille) : fermeture/marge_quantile_sans_intervalle 84

=== F3 (Gompertz-Makeham ; lissage quadratique, Kannisto K2) : 300 portefeuilles sur 300 ===
   Construction d'origine refusée : 2 portefeuilles sur 300 : lissage/lissage_taux_hors_domaine 2
   Événements : 623 en moyenne (557 à 700) ; part de réplications refusées : moyenne 3.3 %, maximum 47.2 % ; sans intervalle : 7 portefeuilles sur 298
   Réplications refusées par motif : fermeture/kannisto_k2_pente_non_positive 6 ; lissage/lissage_taux_hors_domaine 3916
   Couverture des intervalles à 95 % (%)
    ages jeux loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy
   40-85  291      94.6 0.6 compatible avec le niveau            94.9     0.5 compatible avec le niveau
   86-90  291      95.4 1.2 compatible avec le niveau            95.5     1.2 compatible avec le niveau
   91-95  291      94.1 1.3 compatible avec le niveau            94.7     1.3 compatible avec le niveau
  96-105  291      83.6 1.7            sous le niveau            94.2     1.4 compatible avec le niveau
 106-119  291       9.8 0.6            sous le niveau            93.6     1.4 compatible avec le niveau
   Loi vraie manquée, moyenne de la méthode couverte (96-105 ans ; 106-119 ans) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Sans dispersion, hors des tranches : 120-120 ans, 291 portefeuilles sur 298 ; valeur fixée par un paramètre déclaré ou par la fin de la table : ni intervalle, ni couverture.
   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)
                     rente    risque    p jeux refus loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy facteur_moyen EMC_facteur sens_contraire
          viagère à 65 ans longevite 0.75  291     7      73.5 2.6 compatible avec le niveau            71.8     2.6 compatible avec le niveau        0.9621      0.0003            0.0
          viagère à 65 ans longevite 0.95  291     7      94.8 1.3 compatible avec le niveau            93.1     1.5 compatible avec le niveau        0.9067      0.0008            0.0
          viagère à 65 ans     deces 0.75  291     7      69.1 2.7 compatible avec le niveau            73.9     2.6 compatible avec le niveau        1.0341      0.0003            0.0
          viagère à 65 ans     deces 0.95  291     7      94.2 1.4 compatible avec le niveau            95.9     1.2 compatible avec le niveau        1.0831      0.0005            0.0
          viagère à 85 ans longevite 0.75  291     7      78.7 2.4 compatible avec le niveau            68.4     2.7 compatible avec le niveau        0.8941      0.0010            0.0
          viagère à 85 ans longevite 0.95  291     7      98.3 0.8 compatible avec le niveau            91.8     1.6 compatible avec le niveau        0.7465      0.0018            0.0
          viagère à 85 ans     deces 0.75  291     7      66.0 2.8            sous le niveau            77.3     2.5 compatible avec le niveau        1.1096      0.0009            0.0
          viagère à 85 ans     deces 0.95  291     7      92.1 1.6 compatible avec le niveau            95.9     1.2 compatible avec le niveau        1.2691      0.0019            0.0
 temporaire de 45 à 64 ans longevite 0.75  291     7      77.7 2.4 compatible avec le niveau            77.0     2.5 compatible avec le niveau        0.9224      0.0005            0.0
 temporaire de 45 à 64 ans longevite 0.95  291     7      97.3 1.0 compatible avec le niveau            97.3     1.0 compatible avec le niveau        0.8191      0.0009            0.0
 temporaire de 45 à 64 ans     deces 0.75  291     7      73.5 2.6 compatible avec le niveau            74.6     2.6 compatible avec le niveau        1.0741      0.0006            0.0
 temporaire de 45 à 64 ans     deces 0.95  291     7      92.8 1.5 compatible avec le niveau            92.8     1.5 compatible avec le niveau        1.1879      0.0011            0.0
   Rentes, loi vraie / moyenne de la méthode : viagère à 65 ans 15.789 / 15.824 ; viagère à 85 ans 6.754 / 6.982 ; temporaire de 45 à 64 ans 16.125 / 16.126
   Loi vraie manquée, moyenne de la méthode couverte (viagère à 85 ans, deces, 0.75) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Marges refusées par motif (12 par portefeuille) : fermeture/marge_quantile_sans_intervalle 84

=== F4 (Gompertz-Makeham ; lissage quadratique, Coale-Kisker) : 300 portefeuilles sur 300 ===
   Construction d'origine refusée : 2 portefeuilles sur 300 : lissage/lissage_taux_hors_domaine 2
   Événements : 623 en moyenne (557 à 700) ; part de réplications refusées : moyenne 3.3 %, maximum 47.2 % ; sans intervalle : 7 portefeuilles sur 298
   Réplications refusées par motif : lissage/lissage_taux_hors_domaine 3916
   Couverture des intervalles à 95 % (%)
    ages jeux loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy
   40-85  291      94.6 0.6 compatible avec le niveau            94.9     0.5 compatible avec le niveau
   86-90  291      89.4 1.7            sous le niveau            94.8     1.3 compatible avec le niveau
   91-95  291      84.1 2.1            sous le niveau            94.2     1.3 compatible avec le niveau
  96-105  291      78.5 2.3            sous le niveau            93.4     1.4 compatible avec le niveau
 106-109  291      40.0 2.0            sous le niveau            92.8     1.5 compatible avec le niveau
   Loi vraie manquée, moyenne de la méthode couverte (86-90 ans ; 91-95 ans ; 96-105 ans ; 106-109 ans) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Sans dispersion, hors des tranches : 110-120 ans, 291 portefeuilles sur 298 ; valeur fixée par un paramètre déclaré ou par la fin de la table : ni intervalle, ni couverture.
   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)
                     rente    risque    p jeux refus loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy facteur_moyen EMC_facteur sens_contraire
          viagère à 65 ans longevite 0.75  291     7      82.8 2.2       au-dessus du niveau            71.1     2.7 compatible avec le niveau        0.9673      0.0002            0.0
          viagère à 65 ans longevite 0.95  291     7      96.2 1.1 compatible avec le niveau            94.5     1.3 compatible avec le niveau        0.9220      0.0004            0.0
          viagère à 65 ans     deces 0.75  291     7      64.6 2.8            sous le niveau            73.5     2.6 compatible avec le niveau        1.0308      0.0002            0.0
          viagère à 65 ans     deces 0.95  291     7      92.8 1.5 compatible avec le niveau            95.2     1.3 compatible avec le niveau        1.0760      0.0004            0.0
          viagère à 85 ans longevite 0.75  291     7      90.0 1.8       au-dessus du niveau            69.8     2.7 compatible avec le niveau        0.9236      0.0006            0.0
          viagère à 85 ans longevite 0.95  291     7      99.3 0.5       au-dessus du niveau            94.5     1.3 compatible avec le niveau        0.8192      0.0010            0.0
          viagère à 85 ans     deces 0.75  291     7      50.2 2.9            sous le niveau            76.6     2.5 compatible avec le niveau        1.0781      0.0006            0.0
          viagère à 85 ans     deces 0.95  291     7      82.8 2.2            sous le niveau            94.8     1.3 compatible avec le niveau        1.1956      0.0011            0.0
 temporaire de 45 à 64 ans longevite 0.75  291     7      77.7 2.4 compatible avec le niveau            77.0     2.5 compatible avec le niveau        0.9224      0.0005            0.0
 temporaire de 45 à 64 ans longevite 0.95  291     7      97.3 1.0 compatible avec le niveau            97.3     1.0 compatible avec le niveau        0.8191      0.0009            0.0
 temporaire de 45 à 64 ans     deces 0.75  291     7      73.5 2.6 compatible avec le niveau            74.6     2.6 compatible avec le niveau        1.0741      0.0006            0.0
 temporaire de 45 à 64 ans     deces 0.95  291     7      92.8 1.5 compatible avec le niveau            92.8     1.5 compatible avec le niveau        1.1879      0.0011            0.0
   Rentes, loi vraie / moyenne de la méthode : viagère à 65 ans 15.789 / 15.852 ; viagère à 85 ans 6.754 / 7.071 ; temporaire de 45 à 64 ans 16.125 / 16.126
   Loi vraie manquée, moyenne de la méthode couverte (viagère à 65 ans, deces, 0.75 ; viagère à 85 ans, deces, 0.75 ; viagère à 85 ans, deces, 0.95) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Marges refusées par motif (12 par portefeuille) : fermeture/marge_quantile_sans_intervalle 84

=== F5 (Gompertz-Makeham puis Kannisto ; lissage quadratique, Denuit-Goderniaux) : 300 portefeuilles sur 300 ===
   Construction d'origine refusée : 2 portefeuilles sur 300 : lissage/lissage_taux_hors_domaine 2
   Événements : 620 en moyenne (550 à 693) ; part de réplications refusées : moyenne 3.4 %, maximum 46.5 % ; sans intervalle : 10 portefeuilles sur 298
   Réplications refusées par motif : lissage/lissage_taux_hors_domaine 4078
   Couverture des intervalles à 95 % (%)
    ages jeux loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy
   40-85  288      93.4 0.6 compatible avec le niveau            94.0     0.6 compatible avec le niveau
   86-90  288       0.1 0.1            sous le niveau            92.4     1.6 compatible avec le niveau
   91-95  288       0.0 0.0            sous le niveau            92.4     1.6 compatible avec le niveau
  96-105  288       0.0 0.0            sous le niveau            92.3     1.6 compatible avec le niveau
 106-119  288       0.0 0.0            sous le niveau            92.0     1.6 compatible avec le niveau
   Loi vraie manquée, moyenne de la méthode couverte (86-90 ans ; 91-95 ans ; 96-105 ans ; 106-119 ans) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Sans dispersion, hors des tranches : 120-120 ans, 288 portefeuilles sur 298 ; valeur fixée par un paramètre déclaré ou par la fin de la table : ni intervalle, ni couverture.
   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)
                     rente    risque    p jeux refus loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy facteur_moyen EMC_facteur sens_contraire
          viagère à 65 ans longevite 0.75  288    10       9.4 1.7            sous le niveau            76.0     2.5 compatible avec le niveau        0.9724      0.0002            0.0
          viagère à 65 ans longevite 0.95  288    10      35.1 2.8            sous le niveau            94.4     1.4 compatible avec le niveau        0.9336      0.0003            0.0
          viagère à 65 ans     deces 0.75  288    10      99.7 0.3       au-dessus du niveau            73.6     2.6 compatible avec le niveau        1.0281      0.0002            0.0
          viagère à 65 ans     deces 0.95  288    10     100.0 0.0       au-dessus du niveau            95.5     1.2 compatible avec le niveau        1.0694      0.0003            0.0
          viagère à 85 ans longevite 0.75  288    10       0.0 0.0            sous le niveau            75.3     2.5 compatible avec le niveau        0.9673      0.0002            0.0
          viagère à 85 ans longevite 0.95  288    10       0.0 0.0            sous le niveau            93.1     1.5 compatible avec le niveau        0.9229      0.0003            0.0
          viagère à 85 ans     deces 0.75  288    10     100.0 0.0       au-dessus du niveau            75.0     2.6 compatible avec le niveau        1.0330      0.0002            0.0
          viagère à 85 ans     deces 0.95  288    10     100.0 0.0       au-dessus du niveau            94.4     1.4 compatible avec le niveau        1.0820      0.0004            0.0
 temporaire de 45 à 64 ans longevite 0.75  288    10      74.7 2.6 compatible avec le niveau            75.3     2.5 compatible avec le niveau        0.9218      0.0005            0.0
 temporaire de 45 à 64 ans longevite 0.95  288    10      94.4 1.4 compatible avec le niveau            94.4     1.4 compatible avec le niveau        0.8188      0.0009            0.0
 temporaire de 45 à 64 ans     deces 0.75  288    10      72.6 2.6 compatible avec le niveau            71.5     2.7 compatible avec le niveau        1.0731      0.0006            0.0
 temporaire de 45 à 64 ans     deces 0.95  288    10      92.7 1.5 compatible avec le niveau            92.0     1.6 compatible avec le niveau        1.1863      0.0010            0.0
   Rentes, loi vraie / moyenne de la méthode : viagère à 65 ans 15.848 / 15.442 ; viagère à 85 ans 6.932 / 5.698 ; temporaire de 45 à 64 ans 16.125 / 16.123
   Loi vraie manquée, moyenne de la méthode couverte (viagère à 65 ans, longevite, 0.75 ; viagère à 65 ans, longevite, 0.95 ; viagère à 85 ans, longevite, 0.75 ; viagère à 85 ans, longevite, 0.95) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Marges refusées par motif (12 par portefeuille) : fermeture/marge_quantile_sans_intervalle 120

=== F6 (Gompertz-Makeham puis Kannisto ; lissage quadratique, Kannisto K1) : 300 portefeuilles sur 300 ===
   Construction d'origine refusée : 2 portefeuilles sur 300 : lissage/lissage_taux_hors_domaine 2
   Événements : 620 en moyenne (550 à 693) ; part de réplications refusées : moyenne 3.4 %, maximum 46.5 % ; sans intervalle : 10 portefeuilles sur 298
   Réplications refusées par motif : lissage/lissage_taux_hors_domaine 4078
   Couverture des intervalles à 95 % (%)
    ages jeux loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy
   40-85  288      93.4 0.6 compatible avec le niveau            94.0     0.6 compatible avec le niveau
   86-90  288      90.2 1.7 compatible avec le niveau            94.8     1.3 compatible avec le niveau
   91-95  288      88.1 1.9            sous le niveau            94.7     1.3 compatible avec le niveau
  96-105  288      87.1 2.0            sous le niveau            94.2     1.4 compatible avec le niveau
 106-119  288      87.4 1.9            sous le niveau            93.4     1.4 compatible avec le niveau
   Loi vraie manquée, moyenne de la méthode couverte (91-95 ans ; 96-105 ans ; 106-119 ans) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Sans dispersion, hors des tranches : 120-120 ans, 288 portefeuilles sur 298 ; valeur fixée par un paramètre déclaré ou par la fin de la table : ni intervalle, ni couverture.
   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)
                     rente    risque    p jeux refus loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy facteur_moyen EMC_facteur sens_contraire
          viagère à 65 ans longevite 0.75  288    10      84.4 2.1       au-dessus du niveau            76.4     2.5 compatible avec le niveau        0.9645      0.0003            0.0
          viagère à 65 ans longevite 0.95  288    10      96.5 1.1 compatible avec le niveau            93.1     1.5 compatible avec le niveau        0.9142      0.0005            0.0
          viagère à 65 ans     deces 0.75  288    10      63.2 2.8            sous le niveau            74.7     2.6 compatible avec le niveau        1.0326      0.0002            0.0
          viagère à 65 ans     deces 0.95  288    10      89.2 1.8            sous le niveau            95.5     1.2 compatible avec le niveau        1.0801      0.0004            0.0
          viagère à 85 ans longevite 0.75  288    10      87.8 1.9       au-dessus du niveau            74.3     2.6 compatible avec le niveau        0.9117      0.0007            0.0
          viagère à 85 ans longevite 0.95  288    10      98.6 0.7 compatible avec le niveau            94.1     1.4 compatible avec le niveau        0.7893      0.0013            0.0
          viagère à 85 ans     deces 0.75  288    10      55.2 2.9            sous le niveau            78.5     2.4 compatible avec le niveau        1.0890      0.0008            0.0
          viagère à 85 ans     deces 0.95  288    10      83.0 2.2            sous le niveau            95.1     1.3 compatible avec le niveau        1.2178      0.0015            0.0
 temporaire de 45 à 64 ans longevite 0.75  288    10      74.7 2.6 compatible avec le niveau            75.3     2.5 compatible avec le niveau        0.9218      0.0005            0.0
 temporaire de 45 à 64 ans longevite 0.95  288    10      94.4 1.4 compatible avec le niveau            94.4     1.4 compatible avec le niveau        0.8188      0.0009            0.0
 temporaire de 45 à 64 ans     deces 0.75  288    10      72.6 2.6 compatible avec le niveau            71.5     2.7 compatible avec le niveau        1.0731      0.0006            0.0
 temporaire de 45 à 64 ans     deces 0.95  288    10      92.7 1.5 compatible avec le niveau            92.0     1.6 compatible avec le niveau        1.1863      0.0010            0.0
   Rentes, loi vraie / moyenne de la méthode : viagère à 65 ans 15.848 / 15.948 ; viagère à 85 ans 6.932 / 7.272 ; temporaire de 45 à 64 ans 16.125 / 16.123
   Loi vraie manquée, moyenne de la méthode couverte (viagère à 65 ans, deces, 0.75 ; viagère à 65 ans, deces, 0.95 ; viagère à 85 ans, deces, 0.75 ; viagère à 85 ans, deces, 0.95) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Marges refusées par motif (12 par portefeuille) : fermeture/marge_quantile_sans_intervalle 120

=== F7 (Gompertz-Makeham puis Kannisto ; lissage quadratique, Kannisto K2) : 300 portefeuilles sur 300 ===
   Construction d'origine refusée : 2 portefeuilles sur 300 : lissage/lissage_taux_hors_domaine 2
   Événements : 620 en moyenne (550 à 693) ; part de réplications refusées : moyenne 3.4 %, maximum 46.5 % ; sans intervalle : 10 portefeuilles sur 298
   Réplications refusées par motif : fermeture/kannisto_k2_pente_non_positive 10 ; lissage/lissage_taux_hors_domaine 4078
   Couverture des intervalles à 95 % (%)
    ages jeux loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy
   40-85  288      93.4 0.6 compatible avec le niveau            94.0     0.6 compatible avec le niveau
   86-90  288      95.6 1.1 compatible avec le niveau            96.0     1.1 compatible avec le niveau
   91-95  288      95.7 1.2 compatible avec le niveau            95.5     1.2 compatible avec le niveau
  96-105  288      95.8 1.2 compatible avec le niveau            95.6     1.2 compatible avec le niveau
 106-119  288      95.7 1.2 compatible avec le niveau            95.0     1.3 compatible avec le niveau
   Sans dispersion, hors des tranches : 120-120 ans, 288 portefeuilles sur 298 ; valeur fixée par un paramètre déclaré ou par la fin de la table : ni intervalle, ni couverture.
   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)
                     rente    risque    p jeux refus loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy facteur_moyen EMC_facteur sens_contraire
          viagère à 65 ans longevite 0.75  288    10      79.2 2.4 compatible avec le niveau            74.7     2.6 compatible avec le niveau        0.9617      0.0003            0.0
          viagère à 65 ans longevite 0.95  288    10      95.8 1.2 compatible avec le niveau            93.4     1.5 compatible avec le niveau        0.9054      0.0007            0.0
          viagère à 65 ans     deces 0.75  288    10      70.8 2.7 compatible avec le niveau            75.0     2.6 compatible avec le niveau        1.0349      0.0003            0.0
          viagère à 65 ans     deces 0.95  288    10      95.8 1.2 compatible avec le niveau            96.5     1.1 compatible avec le niveau        1.0845      0.0005            0.0
          viagère à 85 ans longevite 0.75  288    10      77.1 2.5 compatible avec le niveau            72.9     2.6 compatible avec le niveau        0.8927      0.0009            0.0
          viagère à 85 ans longevite 0.95  288    10      97.6 0.9 compatible avec le niveau            95.5     1.2 compatible avec le niveau        0.7428      0.0017            0.0
          viagère à 85 ans     deces 0.75  288    10      72.9 2.6 compatible avec le niveau            79.2     2.4 compatible avec le niveau        1.1113      0.0010            0.0
          viagère à 85 ans     deces 0.95  288    10      94.4 1.4 compatible avec le niveau            95.8     1.2 compatible avec le niveau        1.2733      0.0020            0.0
 temporaire de 45 à 64 ans longevite 0.75  288    10      74.7 2.6 compatible avec le niveau            75.3     2.5 compatible avec le niveau        0.9218      0.0005            0.0
 temporaire de 45 à 64 ans longevite 0.95  288    10      94.4 1.4 compatible avec le niveau            94.4     1.4 compatible avec le niveau        0.8188      0.0009            0.0
 temporaire de 45 à 64 ans     deces 0.75  288    10      72.6 2.6 compatible avec le niveau            71.5     2.7 compatible avec le niveau        1.0731      0.0006            0.0
 temporaire de 45 à 64 ans     deces 0.95  288    10      92.7 1.5 compatible avec le niveau            92.0     1.6 compatible avec le niveau        1.1863      0.0010            0.0
   Rentes, loi vraie / moyenne de la méthode : viagère à 65 ans 15.848 / 15.881 ; viagère à 85 ans 6.932 / 7.063 ; temporaire de 45 à 64 ans 16.125 / 16.123
   Marges refusées par motif (12 par portefeuille) : fermeture/marge_quantile_sans_intervalle 120

=== F8 (Gompertz-Makeham puis Kannisto ; lissage quadratique, Coale-Kisker) : 300 portefeuilles sur 300 ===
   Construction d'origine refusée : 2 portefeuilles sur 300 : lissage/lissage_taux_hors_domaine 2
   Événements : 620 en moyenne (550 à 693) ; part de réplications refusées : moyenne 3.4 %, maximum 46.5 % ; sans intervalle : 10 portefeuilles sur 298
   Réplications refusées par motif : lissage/lissage_taux_hors_domaine 4078
   Couverture des intervalles à 95 % (%)
    ages jeux loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy
   40-85  288      93.4 0.6 compatible avec le niveau            94.0     0.6 compatible avec le niveau
   86-90  288      90.6 1.6 compatible avec le niveau            94.8     1.3 compatible avec le niveau
   91-95  288      91.4 1.6 compatible avec le niveau            94.5     1.3 compatible avec le niveau
  96-105  288      75.4 1.2            sous le niveau            94.5     1.3 compatible avec le niveau
 106-109  288       0.6 0.2            sous le niveau            93.8     1.4 compatible avec le niveau
   Loi vraie manquée, moyenne de la méthode couverte (96-105 ans ; 106-109 ans) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Sans dispersion, hors des tranches : 110-120 ans, 288 portefeuilles sur 298 ; valeur fixée par un paramètre déclaré ou par la fin de la table : ni intervalle, ni couverture.
   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)
                     rente    risque    p jeux refus loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy facteur_moyen EMC_facteur sens_contraire
          viagère à 65 ans longevite 0.75  288    10      82.6 2.2 compatible avec le niveau            76.7     2.5 compatible avec le niveau        0.9673      0.0002            0.0
          viagère à 65 ans longevite 0.95  288    10      95.5 1.2 compatible avec le niveau            93.8     1.4 compatible avec le niveau        0.9216      0.0003            0.0
          viagère à 65 ans     deces 0.75  288    10      68.4 2.7 compatible avec le niveau            75.7     2.5 compatible avec le niveau        1.0315      0.0002            0.0
          viagère à 65 ans     deces 0.95  288    10      93.1 1.5 compatible avec le niveau            96.5     1.1 compatible avec le niveau        1.0774      0.0003            0.0
          viagère à 85 ans longevite 0.75  288    10      84.4 2.1       au-dessus du niveau            75.3     2.5 compatible avec le niveau        0.9228      0.0005            0.0
          viagère à 85 ans longevite 0.95  288    10      97.6 0.9 compatible avec le niveau            93.8     1.4 compatible avec le niveau        0.8194      0.0008            0.0
          viagère à 85 ans     deces 0.75  288    10      62.2 2.9            sous le niveau            77.8     2.5 compatible avec le niveau        1.0795      0.0006            0.0
          viagère à 85 ans     deces 0.95  288    10      88.9 1.9            sous le niveau            94.8     1.3 compatible avec le niveau        1.1973      0.0011            0.0
 temporaire de 45 à 64 ans longevite 0.75  288    10      74.7 2.6 compatible avec le niveau            75.3     2.5 compatible avec le niveau        0.9218      0.0005            0.0
 temporaire de 45 à 64 ans longevite 0.95  288    10      94.4 1.4 compatible avec le niveau            94.4     1.4 compatible avec le niveau        0.8188      0.0009            0.0
 temporaire de 45 à 64 ans     deces 0.75  288    10      72.6 2.6 compatible avec le niveau            71.5     2.7 compatible avec le niveau        1.0731      0.0006            0.0
 temporaire de 45 à 64 ans     deces 0.95  288    10      92.7 1.5 compatible avec le niveau            92.0     1.6 compatible avec le niveau        1.1863      0.0010            0.0
   Rentes, loi vraie / moyenne de la méthode : viagère à 65 ans 15.848 / 15.900 ; viagère à 85 ans 6.932 / 7.121 ; temporaire de 45 à 64 ans 16.125 / 16.123
   Loi vraie manquée, moyenne de la méthode couverte (viagère à 85 ans, deces, 0.75 ; viagère à 85 ans, deces, 0.95) : l'écart vient de la méthode ou de la loi de fermeture, non du tirage.
   Marges refusées par motif (12 par portefeuille) : fermeture/marge_quantile_sans_intervalle 120

=== P1 (TH 00-02 ; wh_poisson, lambda = 1e6) : 300 portefeuilles sur 300 ===
   Construction d'origine refusée : 0 portefeuilles sur 300
   Événements : 809 en moyenne (737 à 892) ; part de réplications refusées : moyenne 0.0 %, maximum 1.8 % ; sans intervalle : 0 portefeuilles sur 300
   Réplications refusées par motif : lissage/lissage_plage_bornee_sans_exposition 29
   Couverture des intervalles à 95 % (%)
  ages jeux loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy
 20-24  300      79.0 2.2            sous le niveau            92.5     1.5 compatible avec le niveau
 25-29  300      91.5 1.4 compatible avec le niveau            93.7     1.3 compatible avec le niveau
 30-39  300      90.0 1.5            sous le niveau            94.4     1.1 compatible avec le niveau
 40-64  300      91.3 1.0            sous le niveau            93.4     1.0 compatible avec le niveau
 65-84  300      93.2 0.9 compatible avec le niveau            93.4     0.9 compatible avec le niveau
 85-90  300      94.9 1.1 compatible avec le niveau            95.2     1.2 compatible avec le niveau
   Loi vraie manquée, moyenne de la méthode couverte (20-24 ans ; 30-39 ans ; 40-64 ans) : l'écart vient de la méthode de lissage, non du tirage.
   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)
                                                rente    risque    p jeux refus loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy facteur_moyen EMC_facteur sens_contraire
 viagère à 65 ans, arrêtée à 90 ans (fin de la table) longevite 0.75  300     0      72.0 2.6 compatible avec le niveau            73.7     2.5 compatible avec le niveau        0.9741      0.0001            0.0
 viagère à 65 ans, arrêtée à 90 ans (fin de la table) longevite 0.95  300     0      94.0 1.4 compatible avec le niveau            94.7     1.3 compatible avec le niveau        0.9372      0.0003            0.0
 viagère à 65 ans, arrêtée à 90 ans (fin de la table)     deces 0.75  300     0      76.0 2.5 compatible avec le niveau            73.7     2.5 compatible avec le niveau        1.0267      0.0002            0.0
 viagère à 65 ans, arrêtée à 90 ans (fin de la table)     deces 0.95  300     0      93.0 1.5 compatible avec le niveau            92.7     1.5 compatible avec le niveau        1.0652      0.0002            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table) longevite 0.75  300     0      75.7 2.5 compatible avec le niveau            76.3     2.5 compatible avec le niveau        0.9272      0.0004            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table) longevite 0.95  300     0      94.7 1.3 compatible avec le niveau            94.7     1.3 compatible avec le niveau        0.8295      0.0007            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table)     deces 0.75  300     0      74.3 2.5 compatible avec le niveau            73.0     2.6 compatible avec le niveau        1.0802      0.0005            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table)     deces 0.95  300     0      94.7 1.3 compatible avec le niveau            94.3     1.3 compatible avec le niveau        1.2017      0.0010            0.0
                            temporaire de 45 à 64 ans longevite 0.75  300     0      85.7 2.0       au-dessus du niveau            72.7     2.6 compatible avec le niveau        0.9495      0.0003            0.0
                            temporaire de 45 à 64 ans longevite 0.95  300     0      98.3 0.7 compatible avec le niveau            96.0     1.1 compatible avec le niveau        0.8810      0.0005            0.0
                            temporaire de 45 à 64 ans     deces 0.75  300     0      57.3 2.9            sous le niveau            72.3     2.6 compatible avec le niveau        1.0503      0.0003            0.0
                            temporaire de 45 à 64 ans     deces 0.95  300     0      88.7 1.8            sous le niveau            93.3     1.4 compatible avec le niveau        1.1246      0.0005            0.0
   Rentes, loi vraie / moyenne de la méthode : viagère à 65 ans, arrêtée à 90 ans (fin de la table) 14.107 / 14.096 ; viagère à 85 ans, arrêtée à 90 ans (fin de la table) 4.541 / 4.536 ; temporaire de 45 à 64 ans 15.770 / 15.794
   Loi vraie manquée, moyenne de la méthode couverte (temporaire de 45 à 64 ans, deces, 0.75 ; temporaire de 45 à 64 ans, deces, 0.95) : l'écart vient de la méthode de lissage, non du tirage.

=== P2 (TH 00-02 ; wh_poisson, lambda = 1e10) : 300 portefeuilles sur 300 ===
   Construction d'origine refusée : 0 portefeuilles sur 300
   Événements : 803 en moyenne (730 à 873) ; part de réplications refusées : moyenne 0.0 %, maximum 4.5 % ; sans intervalle : 0 portefeuilles sur 300
   Réplications refusées par motif : lissage/lissage_plage_bornee_sans_exposition 37
   Couverture des intervalles à 95 % (%)
  ages jeux loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy
 20-24  300      88.0 1.6            sous le niveau            94.3     1.3 compatible avec le niveau
 25-29  300      92.6 1.3 compatible avec le niveau            94.4     1.3 compatible avec le niveau
 30-39  300      83.3 2.0            sous le niveau            94.9     1.2 compatible avec le niveau
 40-64  300      79.2 1.4            sous le niveau            94.4     1.0 compatible avec le niveau
 65-84  300      91.7 0.9            sous le niveau            93.8     0.9 compatible avec le niveau
 85-90  300      87.8 1.8            sous le niveau            94.4     1.3 compatible avec le niveau
   Loi vraie manquée, moyenne de la méthode couverte (20-24 ans ; 30-39 ans ; 40-64 ans ; 65-84 ans ; 85-90 ans) : l'écart vient de la méthode de lissage, non du tirage.
   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)
                                                rente    risque    p jeux refus loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy facteur_moyen EMC_facteur sens_contraire
 viagère à 65 ans, arrêtée à 90 ans (fin de la table) longevite 0.75  300     0      72.3 2.6 compatible avec le niveau            72.3     2.6 compatible avec le niveau        0.9744      0.0001            0.0
 viagère à 65 ans, arrêtée à 90 ans (fin de la table) longevite 0.95  300     0      96.0 1.1 compatible avec le niveau            96.0     1.1 compatible avec le niveau        0.9379      0.0002            0.0
 viagère à 65 ans, arrêtée à 90 ans (fin de la table)     deces 0.75  300     0      74.3 2.5 compatible avec le niveau            75.3     2.5 compatible avec le niveau        1.0261      0.0002            0.0
 viagère à 65 ans, arrêtée à 90 ans (fin de la table)     deces 0.95  300     0      92.3 1.5 compatible avec le niveau            92.7     1.5 compatible avec le niveau        1.0643      0.0003            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table) longevite 0.75  300     0      91.7 1.6       au-dessus du niveau            72.7     2.6 compatible avec le niveau        0.9385      0.0004            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table) longevite 0.95  300     0      99.3 0.5       au-dessus du niveau            93.3     1.4 compatible avec le niveau        0.8560      0.0006            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table)     deces 0.75  300     0      44.7 2.9            sous le niveau            71.7     2.6 compatible avec le niveau        1.0630      0.0004            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table)     deces 0.95  300     0      77.3 2.4            sous le niveau            94.7     1.3 compatible avec le niveau        1.1602      0.0008            0.0
                            temporaire de 45 à 64 ans longevite 0.75  300     0      96.7 1.0       au-dessus du niveau            76.0     2.5 compatible avec le niveau        0.9564      0.0003            0.0
                            temporaire de 45 à 64 ans longevite 0.95  300     0      99.3 0.5       au-dessus du niveau            94.7     1.3 compatible avec le niveau        0.8987      0.0004            0.0
                            temporaire de 45 à 64 ans     deces 0.75  300     0      25.7 2.5            sous le niveau            74.0     2.5 compatible avec le niveau        1.0399      0.0002            0.0
                            temporaire de 45 à 64 ans     deces 0.95  300     0      61.7 2.8            sous le niveau            93.0     1.5 compatible avec le niveau        1.1013      0.0004            0.0
   Rentes, loi vraie / moyenne de la méthode : viagère à 65 ans, arrêtée à 90 ans (fin de la table) 14.107 / 14.109 ; viagère à 85 ans, arrêtée à 90 ans (fin de la table) 4.541 / 4.645 ; temporaire de 45 à 64 ans 15.770 / 15.834
   Loi vraie manquée, moyenne de la méthode couverte (viagère à 85 ans, arrêtée à 90 ans (fin de la table), deces, 0.75 ; viagère à 85 ans, arrêtée à 90 ans (fin de la table), deces, 0.95 ; temporaire de 45 à 64 ans, deces, 0.75 ; temporaire de 45 à 64 ans, deces, 0.95) : l'écart vient de la méthode de lissage, non du tirage.

=== P3 (Gompertz-Makeham ; wh_poisson, lambda = 1e6) : 300 portefeuilles sur 300 ===
   Construction d'origine refusée : 0 portefeuilles sur 300
   Événements : 629 en moyenne (551 à 683) ; part de réplications refusées : moyenne 0.0 %, maximum 0.0 % ; sans intervalle : 0 portefeuilles sur 300
   Couverture des intervalles à 95 % (%)
  ages jeux loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy
 20-24  300      84.5 2.1            sous le niveau            85.5     2.0            sous le niveau
 25-29  300      87.3 1.9            sous le niveau            88.5     1.8            sous le niveau
 30-39  300      92.8 1.2 compatible avec le niveau            92.9     1.2 compatible avec le niveau
 40-64  300      93.0 1.0 compatible avec le niveau            93.4     1.0 compatible avec le niveau
 65-84  300      94.8 0.8 compatible avec le niveau            95.0     0.8 compatible avec le niveau
 85-90  300      96.6 0.9 compatible avec le niveau            96.7     0.9 compatible avec le niveau
   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)
                                                rente    risque    p jeux refus loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy facteur_moyen EMC_facteur sens_contraire
 viagère à 65 ans, arrêtée à 90 ans (fin de la table) longevite 0.75  300     0      78.0 2.4 compatible avec le niveau            77.7     2.4 compatible avec le niveau        0.9711      0.0002            0.0
 viagère à 65 ans, arrêtée à 90 ans (fin de la table) longevite 0.95  300     0      94.3 1.3 compatible avec le niveau            94.3     1.3 compatible avec le niveau        0.9305      0.0003            0.0
 viagère à 65 ans, arrêtée à 90 ans (fin de la table)     deces 0.75  300     0      74.3 2.5 compatible avec le niveau            76.0     2.5 compatible avec le niveau        1.0295      0.0002            0.0
 viagère à 65 ans, arrêtée à 90 ans (fin de la table)     deces 0.95  300     0      93.7 1.4 compatible avec le niveau            94.3     1.3 compatible avec le niveau        1.0720      0.0003            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table) longevite 0.75  300     0      75.7 2.5 compatible avec le niveau            75.7     2.5 compatible avec le niveau        0.9228      0.0005            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table) longevite 0.95  300     0      96.3 1.1 compatible avec le niveau            96.3     1.1 compatible avec le niveau        0.8200      0.0007            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table)     deces 0.75  300     0      75.0 2.5 compatible avec le niveau            75.0     2.5 compatible avec le niveau        1.0834      0.0006            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table)     deces 0.95  300     0      97.3 0.9 compatible avec le niveau            97.3     0.9 compatible avec le niveau        1.2120      0.0010            0.0
                            temporaire de 45 à 64 ans longevite 0.75  300     0      77.0 2.4 compatible avec le niveau            75.7     2.5 compatible avec le niveau        0.9393      0.0004            0.0
                            temporaire de 45 à 64 ans longevite 0.95  300     0      96.7 1.0 compatible avec le niveau            96.3     1.1 compatible avec le niveau        0.8567      0.0006            0.0
                            temporaire de 45 à 64 ans     deces 0.75  300     0      71.7 2.6 compatible avec le niveau            73.0     2.6 compatible avec le niveau        1.0601      0.0004            0.0
                            temporaire de 45 à 64 ans     deces 0.95  300     0      92.0 1.6 compatible avec le niveau            93.3     1.4 compatible avec le niveau        1.1498      0.0007            0.0
   Rentes, loi vraie / moyenne de la méthode : viagère à 65 ans, arrêtée à 90 ans (fin de la table) 15.230 / 15.238 ; viagère à 85 ans, arrêtée à 90 ans (fin de la table) 5.013 / 5.013 ; temporaire de 45 à 64 ans 16.125 / 16.127

=== M1 (Gompertz-Makeham ; SMR sur la loi vraie) : 1000 portefeuilles sur 1000 ===
   Construction d'origine refusée : 0 portefeuilles sur 1000
   Événements : 110 en moyenne (81 à 142) ; part de réplications refusées : moyenne 0.0 %, maximum 0.0 % ; sans intervalle : 0 portefeuilles sur 1000
   Couverture des intervalles à 95 % (%)
  ages jeux loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy
 20-90 1000      93.8 0.8 compatible avec le niveau            93.8     0.8 compatible avec le niveau
   Marge par quantile : part des portefeuilles où la rente après marge atteint la cible (%)
                                                rente    risque    p jeux refus loi_vraie EMC                   lecture moyenne_methode EMC_moy               lecture_moy facteur_moyen EMC_facteur sens_contraire
 viagère à 65 ans, arrêtée à 90 ans (fin de la table) longevite 0.75 1000     0      74.5 1.4 compatible avec le niveau            73.8     1.4 compatible avec le niveau        0.9355      0.0002            0.0
 viagère à 65 ans, arrêtée à 90 ans (fin de la table) longevite 0.95 1000     0      94.2 0.7 compatible avec le niveau            93.8     0.8 compatible avec le niveau        0.8483      0.0004            0.0
 viagère à 65 ans, arrêtée à 90 ans (fin de la table)     deces 0.75 1000     0      72.3 1.4 compatible avec le niveau            73.2     1.4 compatible avec le niveau        1.0641      0.0002            0.0
 viagère à 65 ans, arrêtée à 90 ans (fin de la table)     deces 0.95 1000     0      94.1 0.7 compatible avec le niveau            94.4     0.7 compatible avec le niveau        1.1609      0.0004            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table) longevite 0.75 1000     0      74.5 1.4 compatible avec le niveau            74.2     1.4 compatible avec le niveau        0.9355      0.0002            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table) longevite 0.95 1000     0      94.2 0.7 compatible avec le niveau            94.2     0.7 compatible avec le niveau        0.8483      0.0004            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table)     deces 0.75 1000     0      72.3 1.4 compatible avec le niveau            72.7     1.4 compatible avec le niveau        1.0641      0.0002            0.0
 viagère à 85 ans, arrêtée à 90 ans (fin de la table)     deces 0.95 1000     0      94.1 0.7 compatible avec le niveau            94.2     0.7 compatible avec le niveau        1.1609      0.0004            0.0
                            temporaire de 45 à 64 ans longevite 0.75 1000     0      74.5 1.4 compatible avec le niveau            74.9     1.4 compatible avec le niveau        0.9355      0.0002            0.0
                            temporaire de 45 à 64 ans longevite 0.95 1000     0      94.2 0.7 compatible avec le niveau            94.3     0.7 compatible avec le niveau        0.8483      0.0004            0.0
                            temporaire de 45 à 64 ans     deces 0.75 1000     0      72.3 1.4 compatible avec le niveau            72.1     1.4 compatible avec le niveau        1.0641      0.0002            0.0
                            temporaire de 45 à 64 ans     deces 0.95 1000     0      94.1 0.7 compatible avec le niveau            94.0     0.8 compatible avec le niveau        1.1609      0.0004            0.0
   Rentes, loi vraie / moyenne de la méthode : viagère à 65 ans, arrêtée à 90 ans (fin de la table) 15.230 / 15.239 ; viagère à 85 ans, arrêtée à 90 ans (fin de la table) 5.013 / 5.015 ; temporaire de 45 à 64 ans 16.125 / 16.124

=== Contrôle : portefeuilles communs ===

=== Règle d'arrêt (fixée d'avance) ===
    p    risque jeux couverture  EMC reference EMC_ref ecart seuil arret
 0.75 longevite 1000      74.50 1.38      77.0     0.7 -2.50  4.64   non
 0.75     deces 1000      72.30 1.42      75.0     0.7 -2.70  4.74   non
 0.95 longevite 1000      94.20 0.74      95.7     0.3 -1.50  2.39   non
 0.95     deces 1000      94.10 0.75      94.6     0.4 -0.50  2.54   non
 scenario                      grandeur jeux couverture  EMC EMC_regle c_plus_3_EMC_regle plancher arret
       F1                     86-90 ans  291      95.88 1.17      1.17              99.38       90   non
       F1                     91-95 ans  291      95.88 1.17      1.17              99.38       90   non
       F1                    96-105 ans  291      95.88 1.17      1.17              99.38       90   non
       F1                   106-119 ans  291      95.88 1.17      1.17              99.38       90   non
       F1 marge 0,95, 65 ans, longevite  291      94.85 1.30      1.28              98.68       90   non
       F1     marge 0,95, 65 ans, deces  291      95.53 1.21      1.21              99.17       90   non
       F2                     86-90 ans  291      94.85 1.27      1.27              98.65       90   non
       F2                     91-95 ans  291      94.36 1.30      1.28              98.20       90   non
       F2                    96-105 ans  291      93.81 1.39      1.28              97.65       90   non
       F2                   106-119 ans  291      93.89 1.38      1.28              97.72       90   non
       F2 marge 0,95, 65 ans, longevite  291      94.50 1.34      1.28              98.33       90   non
       F2     marge 0,95, 65 ans, deces  291      95.53 1.21      1.21              99.17       90   non
       F3                     86-90 ans  291      95.53 1.17      1.17              99.03       90   non
       F3                     91-95 ans  291      94.71 1.29      1.28              98.54       90   non
       F3                    96-105 ans  291      94.16 1.38      1.28              97.99       90   non
       F3                   106-119 ans  291      93.59 1.35      1.28              97.43       90   non
       F3 marge 0,95, 65 ans, longevite  291      93.13 1.49      1.28              96.96       90   non
       F3     marge 0,95, 65 ans, deces  291      95.88 1.17      1.17              99.38       90   non
       F4                     86-90 ans  291      94.78 1.27      1.27              98.59       90   non
       F4                     91-95 ans  291      94.16 1.34      1.28              97.99       90   non
       F4                    96-105 ans  291      93.44 1.42      1.28              97.27       90   non
       F4                   106-109 ans  291      92.78 1.52      1.28              96.62       90   non
       F4 marge 0,95, 65 ans, longevite  291      94.50 1.34      1.28              98.33       90   non
       F4     marge 0,95, 65 ans, deces  291      95.19 1.26      1.26              98.96       90   non
       F5                     86-90 ans  288      92.36 1.57      1.28              96.21       90   non
       F5                     91-95 ans  288      92.36 1.57      1.28              96.21       90   non
       F5                    96-105 ans  288      92.33 1.57      1.28              96.18       90   non
       F5                   106-119 ans  288      92.01 1.60      1.28              95.87       90   non
       F5 marge 0,95, 65 ans, longevite  288      94.44 1.35      1.28              98.30       90   non
       F5     marge 0,95, 65 ans, deces  288      95.49 1.23      1.23              99.16       90   non
       F6                     86-90 ans  288      94.79 1.26      1.26              98.56       90   non
       F6                     91-95 ans  288      94.72 1.29      1.28              98.57       90   non
       F6                    96-105 ans  288      94.20 1.36      1.28              98.05       90   non
       F6                   106-119 ans  288      93.40 1.43      1.28              97.26       90   non
       F6 marge 0,95, 65 ans, longevite  288      93.06 1.50      1.28              96.91       90   non
       F6     marge 0,95, 65 ans, deces  288      95.49 1.23      1.23              99.16       90   non
       F7                     86-90 ans  288      95.97 1.10      1.10              99.27       90   non
       F7                     91-95 ans  288      95.49 1.23      1.23              99.16       90   non
       F7                    96-105 ans  288      95.59 1.20      1.20              99.18       90   non
       F7                   106-119 ans  288      94.97 1.28      1.28              98.80       90   non
       F7 marge 0,95, 65 ans, longevite  288      93.40 1.47      1.28              97.26       90   non
       F7     marge 0,95, 65 ans, deces  288      96.53 1.08      1.08              99.77       90   non
       F8                     86-90 ans  288      94.79 1.26      1.26              98.56       90   non
       F8                     91-95 ans  288      94.51 1.32      1.28              98.37       90   non
       F8                    96-105 ans  288      94.51 1.33      1.28              98.37       90   non
       F8                   106-109 ans  288      93.84 1.41      1.28              97.69       90   non
       F8 marge 0,95, 65 ans, longevite  288      93.75 1.43      1.28              97.60       90   non
       F8     marge 0,95, 65 ans, deces  288      96.53 1.08      1.08              99.77       90   non
Lectures à citer « ..., dans ce scénario ». Ni classement des fermetures, ni extension à un autre portefeuille, une autre loi,
un autre paramètre de lissage ou un autre niveau de marge.
Statut : constat de simulation ; EMC due au nombre de portefeuilles. Aucune couverture n'est garantie.

Bilan : R version 4.3.3 (2024-02-29) ; 5 tests ; 0 échec(s) ; 0 échec(s) attendu(s) ; 0 succès inattendu(s)
OK
```
