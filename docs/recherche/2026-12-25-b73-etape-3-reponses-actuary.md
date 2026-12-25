# Étape (3) de #632 : réponses à `coder-approfondi` et à `audit`

> *Avis de l'agent `actuary-approfondi` (IA), 25 décembre 2026, transcrit par la session principale, abrégé sans changement de fond. Lecture seule de l'arbre de travail (code de l'étape (3), non commité, sur `f53e36e`). Il complète les corrections de la spécification, § 1.3, § 2.2 et § 2.3, et l'emporte sur elles pour ces points.*

## 1. Critère 15 : statut de `exposition_centrale_ponderee`

Une ligne est requise : oubli des corrections, § 2.2. À la fermeture, la colonne est une somme calculée, non une recopie comme dans `cellules_montants`. Texte : « descriptif : E^w, somme des montants en vigueur, chacun multiplié par sa durée d'exposition centrale à l'âge ; sommée sur les années sous une table par année et, pour un groupe, sur ses âges ». Aucun complément sans `id_tete` : les carrés n'y entrent pas.

- Couvertes sous un autre nom : `rapport_oa`, par `rapport_oa_pondere` ; les quatre bornes, par `bornes_*_ponderees`.
- Aucune ligne requise : `age`, `etat`, `etat_observation`, `groupe`, `ages`, `age_min`, `age_max` (clés, états, décomptes d'âges).

Deux textes précisés :

- `au_dela_fin_table_pondere` : « montants des décès et montants exposés aux âges supérieurs à ω, restitués sans attendu ni verdict ; rapport, bornes, concentration_montant et deces_effectifs non calculés, NA ; un montant exposé au-delà de ω contredit q_ω = 1 » ;
- sommes de la fermeture : « de l'âge ou des âges du groupe », le texte servant aussi à la table par âge.

## 2. Groupe `attendus_nuls` avec événement

`concentration_montant` et `deces_effectifs` sont gardés : w_M² / V et (D^w)² / V ne dépendent pas de A^w. Une garde s'ajoute, (D^w)² pouvant déborder : refus `ponderation_hors_plage`, module `fermeture`, grandeur `evenements_ponderes`, quand (D^w)² n'est pas fini. *Mesuré* par `construire_table()` : cinq décès de durée nulle, de 86 à 90 ans, de montant 3,9e153, rendaient `deces_effectifs = Inf` sans refus ; même constat d'`audit`, indépendamment. `concentration_montant` n'a pas besoin de garde (sans exposition, w_M² ≤ V, *démontré*). Le critère 13 est respecté : l'absence d'exposition ne provoque aucun refus, seule une valeur hors plage en provoque un.

## 3. Sommes non finies à ω et au-delà

Refus conforme aux corrections, § 1.3. Il ne peut pas se produire par `construire_table()`, l'étape `exposition` bornant déjà chaque total : contrôle de sécurité, éprouvé en appel direct.

## 4. `comparaison_rente_ponderee`

Phrase sans nom de table confirmée (ADR 0023, annotation du 25/12/2026), sans perte de sens : l'art. 2 de l'arrêté du 1er août 2006 désigne ces tables « pour les contrats de rente viagère ». Confirmée aussi par `regulatory` le même jour, sur l'image du JO (`docs/sources/jo_2006-08-26_n197_texte11.pdf`, p. 2).

Aucun taux, table ni verdict ne change. Aucune décision du mainteneur.
