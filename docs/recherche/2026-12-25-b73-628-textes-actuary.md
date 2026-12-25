# #628 : deux textes remplacés après l'audit de l'étape (5)

> *Avis de l'agent `actuary-approfondi` (IA), 25 décembre 2026, transcrit par la session principale, abrégé sans changement de fond. Il remplace, dans `2026-12-24-b73-corrections-specification-actuary.md`, § 6, les textes C13 (`tete_segment_incoherent`) et C12 (`table_du_moment`).*

## 1. Orientation du refus `tete_segment_incoherent`

Le texte visé demandait de déclarer le recodage par couple tête et segment « dans la provenance ». *Lu* et *mesuré* (`audit`) : `controler_provenance()` n'admet que `fichier`, `empreinte` et `algorithme` ; tout autre champ est refusé (`provenance_invalide`). Ces champs identifient le fichier lu, ils ne décrivent pas un recodage. Fin du texte remplacée :

> « Former avant l'outil un identifiant de tête par couple tête et segment et consigner ce recodage dans le rapport sur le nettoyage des données, établi hors de l'outil, ou renoncer à cette segmentation (documentation, section de l'unité d'observation). »

Le rapport sur le nettoyage des données est celui des Lignes directrices mortalité (2006), chap. 1, IV. Les deux avertissements `exclusion_segments_multiples` et l'orientation `unite_segment_incoherent`, qui ne parlent pas de provenance, sont gardés.

## 2. Mention `table_du_moment`

La voie `par_annee` ne disait qu'une condition sur trois. *Lu* : refus `lissage_par_annee` ; `par_annee_sans_annee` ; `binomial_par_annee` et `kaplan_meier_par_annee`. *Mesuré*, hors plateforme de référence : 18 plans de référence sans lissage refaits avec `par_annee = TRUE` et le seul estimateur `poisson` ; 17 construits, seul R13 (agrégats sans `annee`) refusé. Phrase remplacée :

> « Le découpage par année (paramètre par_annee de l'étape exposition) donne les taux bruts par âge et par année et, si l'étape validation est au plan, un rapport observé / attendu par année, tous segments réunis : ces éléments aident à la vérification sans la remplacer. Il demande une construction sans étape lissage, avec le seul estimateur poisson et, si les données sont agrégées, avec le rôle annee. »

Les citations des Lignes directrices (chap. 1, I) et du règlement délégué (UE) 2015/35 (art. 29) sont inchangées, mot pour mot : pas de nouvelle revue de `regulatory`, à informer.

Aucun taux, table, verdict ni référence ne change.
