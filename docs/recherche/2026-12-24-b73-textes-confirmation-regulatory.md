# Textes finals de B73 : confirmation de `regulatory`

> *Rapport de l'agent `regulatory-approfondi` (IA), 24 décembre 2026, pour #628, #632 et #633. Relit `docs/recherche/2026-12-24-b73-textes-visa-actuary.md` (`b5ca8c8`). Aucune écriture dans le dépôt.*

**Les trois points sont conformes. Aucun texte n'est à corriger.** Une remarque facultative porte sur la documentation (point 3).

## 1. Comparaison : conforme, scission acceptée

- **Phrase sur l'arrêté de 2006 : exacte.** L'art. 2 (JO n° 197 du 26/08/2006, texte 11, p. 2, lu sur l'image) désigne TGF05 « concernant les assurés de sexe féminin » et TGH05 « concernant les assurés de sexe masculin », puis les homologue. Il ne dit rien de leur construction.
- **Le reste de l'arrêté est muet aussi.** Les mots « pondér… », « montants » et « effectif » sont absents des 38 pages de l'extrait (couche texte). Limiter la phrase à l'art. 2 est donc juste et prudent. Mon texte (« les textes qui désignent les tables homologuées ») était plus large que ma vérification.
- **Scission : conforme.** `comparaison_table_ponderee` ne cite aucun texte et vaut pour toute nature de comparaison. `comparaison_rente_ponderee` reste liée aux rentes viagères, seul objet du neuvième alinéa d'A132-18. Sa condition couvre aussi le domaine « provisions », ce qui convient : A223-8 et A932-3-11 visent « les tarifs et les provisions techniques ».
- « L'étape comparaison ne mesure pas cette part » corrige à juste titre mon « l'outil ne mesure pas ».

## 2. Fin de `table_du_moment` : conforme sous T1 et sous T2

| Lecture de l'art. 29 | Le texte y répond-il ? |
|---|---|
| **T1** : la table doit porter elle-même l'évolution importante | Oui. Le texte dit que la table n'en comporte aucune, hors marge, puis cite l'obligation. Rien ne laisse croire que la table suffit. |
| **T2** : l'obligation pèse sur le calcul, et l'évolution peut être ajoutée hors de la table | Oui. Le sujet cité est « ce calcul », et la prise en compte est laissée à l'utilisateur, sans dire où. |

- **Remplacement accepté.** « La table seule n'y répond pas » contredisait la réserve sur la marge et supposait une évolution importante. Or l'art. 29 ne vise que les évolutions « susceptibles d'avoir une incidence importante ». L'orientation 25 révisée de l'EIOPA (§ 21) admet une méthode qui néglige les changements futurs si elle est proportionnée.
- « Leur appréciation […] incombe[nt] à l'utilisateur » correspond à cette évaluation.
- Les deux citations (art. 29 ; Lignes directrices, chap. 1, I, p. 4/40) restent exactes au mot près.
- La correction sur l'étape `lissage` est de fait, non de texte. Elle s'appuie sur la mesure d'`actuary`, que je n'ai pas refaite.

## 3. `exclusion_segments_multiples` : les deux textes sont conformes

- Chacun nomme le motif, le nombre de lignes et de décès, le biais et une voie sans exclusion. Cela répond aux Lignes directrices, chap. 1, IV, p. 6/40 (proportion éliminée et raisons), et au règlement délégué, art. 19, § 1, b), même sous la lecture exigeante J2.
- **La distinction par motif est nécessaire** : nommer pour `unite_segment_incoherent` une voie que le moteur refuse aurait été faux.
- **Elle est cohérente avec le code** (`R/donnees.R`, `evaluer_motifs_stocks()`, lu) : sous les stocks, les motifs de tête ne sont évalués que sur les contrats sans motif d'unité. Une ligne ne reçoit donc pas les deux motifs, et chaque texte vise des lignes différentes.
- Les deux compléments du refus sont conformes pour les mêmes raisons.

**Remarque facultative, pour la documentation seulement.** « Renoncer à cette segmentation » évite l'exclusion mais réunit des segments. L'utilisateur doit alors justifier l'homogénéité du groupe (règlement délégué, art. 19, § 1, b), « groupes de risques homogènes » ; E2.9). Phrase possible dans la section de l'unité d'observation :

> Renoncer à la segmentation évite cette exclusion, mais réunit des segments dont la mortalité peut différer : l'homogénéité du groupe ainsi formé est à justifier par l'utilisateur.

## Retour

- **Statut** : `complet`.
- **Résultat** : `comparaison_table_ponderee`, `comparaison_rente_ponderee`, `table_du_moment`, `table_ponderee_*`, les deux avertissements et les deux compléments du refus sont conformes tels quels. `table_ponderee_certification` reste soumise à Q-R1.
- **Preuves** :
  - *vérifiées sur la source* : arrêté du 01/08/2006, art. 2 (image) ; silence du reste de l'extrait (couche texte) ; citations de l'art. 29 et des Lignes directrices, déjà lues pour l'avis (0′) ;
  - *vérifiée par lecture du code, non par exécution* : évaluation séparée des motifs d'unité et de tête ;
  - *non refaites* : mesures d'`actuary` sur `par_annee` et sur la voie du couple tête et segment.
- **Informations manquantes** : aucune nouvelle. La notice ACPR du 01/12/2023 reste non lue.
- **Décisions non résolues** : Q-R1 (mainteneur), inchangée. Aucune question nouvelle.
- **Critères déclenchés** : aucun. Aucun désaccord avec `actuary`.
- **Prochaine action recommandée** : `architect` porte à (0″) les deux clés de comparaison et le motif corrigé de F7 ; `docwriter` reprend la remarque du point 3 à l'étape (7) si elle est retenue.
