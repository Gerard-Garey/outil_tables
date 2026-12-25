# R33 avant sa création sur la CI : avis d'`actuary` (#633, critère 16)

> *Avis de l'agent `actuary-approfondi` (IA), 25 décembre 2026, transcrit par la session principale, abrégé sans changement de fond. Lecture seule du plan de R33 et de son relevé, hors plateforme de référence. Valeurs de la spécification, § 8, retrouvées par le moteur à cinq chiffres significatifs.*

## 1. Recopies de q en classe exacte : limite acceptée

Dans `coherence_regularite`, `ages/qx`, `g_superieure` et `g_inferieure` recopient des q_x calculés à partir de θ^w ; ils bougent de 9e-16 sous permutation des lignes. Pas de précédent : R15, R18 à R21, R25 et R26 sont lissées, R10 n'a pas cette étape. Ne pas reclasser, la clé étant commune à toutes les références ; ne pas étendre la règle des constats hors plateforme (ADR 0009, point 9.3) sans écart constaté. Sur la CI, la comparaison reste stricte. Contrôle à faire après la création : `test_reproductibilite.R` sur un autre poste ; si ces trois chemins, et eux seuls, sont en écart d'arrondi, étendre la règle à R33 par annotation datée.

## 2. Classe 1e-10 des quatre bornes de sous-groupes : confirmée

La marge de 740 à 1e-12 est propre à R33. Une perturbation des entrées de 2e-14 déplace une borne de 2,1e-13 : des sommes admises à 1e-12 peuvent la déplacer d'environ 1e-11.

## 3. `concentration_montant` supérieure à 1 : valeur conforme, statut complété

14,9 aux âges extrapolés des hommes : w_M = 200 000 est exposé sans être le montant d'un décès, V vient de 11 décès de montants plus petits. Statut des montants agrégés complété avant la création, le texte entrant dans la référence : « descriptif : w_M^2 / V ; d'autant plus petit que le régime asymptotique est proche ; peut dépasser 1 (plus grand montant exposé sans événement) ; aucun seuil ; NA à D = 0 ».

## 4. Avis pour le visa du mainteneur : favorable

La table finale est cohérente et reproduit les valeurs prévues. Elle est croissante à tous les âges, et la mortalité des hommes n'est jamais inférieure à celle des femmes sur la plage contrôlée.

Aux âges estimés, elle suit la loi vraie du jeu simulé : 0,4 % en dessous pour les hommes, 7 à 9 % en dessous pour les femmes, écart que couvrent les deux intervalles.

Chez les hommes de 86 à 90 ans, le rapport de 0,503 n'est pas une erreur de calcul. Le jeu compte par hasard peu de décès à ces âges : 89, pour 112 attendus sous la loi vraie. Quelques gros montants pèsent beaucoup : ces 89 décès n'en valent que 12,5 en précision. La fermeture relève les taux de 6 à 17 %. L'intervalle log-normal exclut 1 et celui de Fay-Feuer le contient : désaccord attendu quand quelques montants dominent, dont l'outil ne tire aucun verdict.

Les sauts au raccordement (+21,4 % pour les femmes, +16,3 % pour les hommes, contre environ 9 % par an juste avant) viennent de la méthode de fermeture, non de la pondération : R18, sans pondération, donne +23,4 % et +17,2 %. La table fermée dépasse la loi vraie de 26 à 30 % vers 100 ans.

R33 sert à détecter une régression ; ses paramètres de fermeture sont illustratifs, elle n'est pas une table à employer.

Variante Kannisto K1 : exécutée, sans recalcul indépendant ; elle allonge l'espérance de vie complète à 60 ans de 0,82 an (femmes) et de 0,32 an (hommes).
