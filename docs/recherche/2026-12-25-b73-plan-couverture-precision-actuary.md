# Constat de couverture de B73 (étape (6)) : précision au plan

> *Avis de l'agent `actuary-approfondi` (IA), 25 décembre 2026, transcrit par la session principale. Il précise les corrections de la spécification (`2026-12-24-b73-corrections-specification-actuary.md`), § 4, et l'emporte sur elles pour ces points. Arrêté avant tout passage du script `tests/mesures/constat_couverture_rapport_pondere.R` sous les graines définitives.*

- **w_M, parties B et B+** : plus grand montant exposé du groupe (sous-groupe, reste du segment) dans la réplication, comme le calcule le moteur ; pour le SMR agrégé, le plus grand des deux. En B+, le montant est le palier de la tête. Cette définition porte les règles R2 et R3. Elle remplace, en B+, « plus grand palier du portefeuille », erreur de rédaction contraire à la forme F1 et au prototype. La correction va dans le sens sévère : un w_M plus grand élargit l'intervalle de Fay-Feuer (constat numérique sur 195 446 cas, non démontré). La variante du portefeuille reste imprimée, hors règle.
- **R0**, sans aléa, s'applique aussi à l'essai court ; R1 à R3 ne s'y appliquent pas.
- **Repris du prototype** : ordre des scénarios, âges d'entrée, répartition « croissant » (log-normale de σ 0,7, multipliée par exp(0,08 (âge d'entrée − plus petit âge d'entrée))).
- **Cibles, partie B** : par réplication, sur l'exposition réalisée ; (Λ_b / A_b) / (Λ_s / A_s) pour le rapport, Λ_s / A_s pour le SMR agrégé, Λ étant le montant d'événements espéré sous la loi vraie.
- **c_réf à montants égaux** : les quatre valeurs exactes, 1/R_réf = 0.

Scénarios, graines, nombres de réplications, seuils et suites des règles : inchangés.

Limite relevée : le prototype prenait le maximum sur les paliers prévus, fixe d'une réplication à l'autre ; le moteur prend les paliers exposés dans la réplication. Les valeurs du prototype restent un repère, non une référence.
