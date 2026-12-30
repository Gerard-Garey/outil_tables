# Confirmation de fond des textes de la marge par quantile (#531, avant l'étape (4c))

> *Agent actuary-approfondi (IA)*, 28/12/2026, sur `7824e52`. Aucune écriture dans le dépôt.

**Verdict : 2.1 à 2.4 confirmés. 2.5 à 2.8 à corriger, mots ci-dessous.** Deux désaccords limités avec `regulatory` : le complément LAML (2.7) et la phrase « ni une borne des q_x âge par âge » (2.8). Aucun ne touche à la lecture d'un texte réglementaire.

## Textes 2.1 à 2.4 : confirmés mot à mot

- **2.1 `marge_usage`** : exact.
- **2.2 `zone_fermee_best_estimate`** : exact. « Paramètres déclarés » est meilleur que mon texte, car les paramètres ajustés sont bien réestimés à chaque réplication.
- **2.3 `table_du_moment`** : exact. « Avant marge, elle décrit » est juste.
- **2.4 `marge_usage_best_estimate`** : exact ; « niveau » lève l'ambiguïté sous le risque de décès.
- **D-a** (phrase sur la moyenne) : exacte sur le fond, la marge étant calée sur un quantile de la rente. J'appuie l'option (a).

## 2.5 `marge_quantile_zone_fermee` : corrigé

> Marge par quantile calée sur une rente qui lit la zone fermée : le quantile ne tient compte ni du choix de la loi de fermeture, ni de celui de ses âges et de ses paramètres déclarés. Constat de simulation, sous une loi vraie connue : pour l'une des lois de fermeture essayées, une marge au niveau de 95 % n'a pas couvert la vraie valeur de la rente dans bien plus de 5 % des portefeuilles.

- **« Pour l'une des lois »** : « selon la loi de fermeture, une marge […] n'a pas atteint » se lit comme vrai de toutes les lois. C'est faux : en longévité, la rente à 65 ans est manquée dans 39 % des portefeuilles sous Denuit-Goderniaux, dans aucun sous Kannisto K1.
- **« N'a pas couvert »** : « atteint » ne convient qu'au risque de longévité.
- **« Sous une loi vraie connue »**, au singulier, tant que #648 n'est pas passé : le prototype n'en a qu'une. D'accord avec la réserve de `regulatory` : à relire sur les résultats de #648, et la seconde phrase tombe s'ils ne confirment pas.

## 2.6 `marge_quantile_sens_contraire` : corrigé

> Table(s) %s : le facteur calculé va à l'encontre du risque déclaré ; la marge diminue la rente déclarée sous le risque de longévité, ou l'augmente sous le risque de décès. Au moins la moitié des réplications donnent une rente plus petite (longévité) ou plus grande (décès) que la table estimée : les réplications sont décalées ou, pour un niveau proche de 50 %, l'erreur Monte-Carlo suffit à l'expliquer. Aucun plancher n'est appliqué.

- La première phrase de `regulatory` est exacte.
- **« Les réplications sont décalées » n'est pas la seule cause.** Mesure sur 97 portefeuilles fermés par Denuit-Goderniaux, 400 réplications : facteur à l'envers dans 31 % des cas à p = 0,51, 3 % à 0,55, aucun à 0,60 ni 0,75.

## 2.7 Statut du facteur : corrigé

> k, facteur calculé par l'outil : il multiplie l'intensité de la table de sorte que la rente déclarée (âge %s, durée %s, taux %s, convention de paiement %s) atteigne, après marge, son quantile de niveau p sous le risque de longévité, 1 − p sous le risque de décès, dans les réplications utiles du bootstrap par têtes (contrats à défaut) ; p est le niveau déclaré de la table, le risque déclaré est : %s. La rente ainsi atteinte est une borne percentile unilatérale. Statut asymptotique quand le nombre d'unités tirées croît, à méthode, plage et paramètre de lissage fixés ; calculé par simulation, erreur Monte-Carlo restituée à part ; niveau non garanti. Le quantile n'est calé que pour cette rente et pour cette table : en général, il ne se transpose ni à une autre rente, ni âge par âge, ni à l'ensemble des tables. Il est conditionnel à l'acceptation du plan, aux exclusions et aux contrôles des données ; il suppose les unités tirées (têtes, contrats à défaut) indépendantes et la censure non informative. Il ne couvre pas : le biais de lissage ; l'écart de forme du positionnement et l'erreur de la table de référence ; le choix de la loi de fermeture, de ses âges et de ses paramètres déclarés ; l'écart entre le portefeuille observé et les engagements auxquels la table s'applique ; l'évolution future des taux ; les fluctuations futures des décès. Ce facteur n'est ni la marge de risque, ni un choc du capital de solvabilité requis. Sens neutre : facteur égal à 1, table inchangée ; la marge par quantile reste non neutre au sens d'E2.16.

Ce qui change :
- **Convention de paiement ajoutée.** Elle change le facteur d'une rente temporaire : 0,818 à échoir, 0,828 échue (45 ans, 20 ans, 2 %). À échoir et échue donnent le même facteur pour une rente viagère. Mesure sur un portefeuille.
- **« Unités tirées indépendantes »** : quand les contrats sont tirés, c'est leur indépendance qui est supposée, non celle des têtes.
- **« En général »** : même raison qu'en 2.8.
- **Dernière phrase** : elle vient de l'ADR 0024, (e), accepté, et manquait.

**« À méthode, plage et paramètre de lissage fixés »** : exact, même clause que pour les bornes. Sans objet, mais sans erreur, sous un positionnement.

**Désaccord : ne pas reprendre `COMPLEMENT_STATUT_LAML`.** Il dit que « seul un constat de simulation l'appuie ». Aucune simulation n'a porté sur la marge sous LAML, et #648 n'en prévoit pas. Complément propre à la marge, sous LAML :
> Paramètre de lissage rechoisi à chaque réplication : aucun résultat asymptotique n'est invoqué, et la couverture de la marge n'a pas été mesurée sous ce réglage.

## 2.8 Statut de la table après marge : corrigé

> transformation déterministe de la table avant marge par un facteur calculé, lui-même affecté d'une erreur Monte-Carlo ; ce n'est ni une estimation de la loi de la transition, ni, en général, une borne des q_x âge par âge.

**Désaccord sur « ni une borne »** sans réserve. C'est faux sous un SMR sans fermeture : au niveau 0,975, la table après marge y est la borne à 95 % de l'étape `incertitude`, à 1,5e-14 près. Un test de #531 l'exige. « En général » suffit.

## 2.9 « À ne pas écrire » : confirmée, avec deux ajouts

- Ajouter « couvre le risque de décès », pendant de la longévité.
- Préciser : « ces mots restent admis dans une négation », puisque 2.1, 2.4 et 2.7 écrivent eux-mêmes « n'est pas la marge de risque » ou « ni un choc ».

## Les deux variantes laissées à `actuary`

### `marge_echelle_intensite`
> Échelle intensite, facteur calculé : m'_x = k m_x, soit q'_x = 1 − (1 − q_x)^k, calculé −expm1(k log1p(−q_x)). L'outil calcule un facteur k par table de la table finale, uniforme sur tous ses âges, zone fermée comprise, de sorte que la rente déclarée atteigne, après marge, son quantile dans les réplications utiles du bootstrap : au niveau déclaré p sous le risque de longévité, 1 − p sous le risque de décès. La rente (âge, durée, taux, convention de paiement), ses valeurs avant et après marge, le facteur et leurs erreurs Monte-Carlo sont dans etapes/marge/resultat/quantile ; la règle de calcul est dans etapes/marge/parametres/regles. Aucun plafonnement n'est nécessaire. q_x = 1 est conservé (état un_conserve) ; un q'_x égal à 1 par arrondi en double précision prend l'état arrondie_un et donne lieu à l'avertissement marge_qx_arrondi_un. Si le facteur calculé vaut exactement 1, la table est rendue à l'identique, par copie (état inchangee), et la marge par quantile reste non neutre.

### `table_apres_marge`
> Table après marge : les valeurs de table/valeurs sont celles de la table après la marge par quantile (table/marge : échelle, facteur calculé par l'outil, provenance déclarée et âges portés à 1, par table) ; le niveau, le risque et la rente déclarés sont dans fiche/plan/etapes/marge ; la colonne etat dit d'où vient la valeur avant marge ; table/zone_fermee décrit la fermeture de la table avant marge. La table avant marge et l'effet de la marge sont restitués dans la section Étape marge (etapes/marge).

Ces deux textes ne citent aucun texte réglementaire : pas de visa de `regulatory` à attendre.

## Écarts d'`architect`

- **Règle `echelle_intensite_quantile`** : « arrêtée à l'égalité en double précision ou à une largeur de 1e-14 » est exact, et meilleur que mon texte.
- **`table_du_moment` au test T11** : sans objection de fond.

---

# Relecture de `regulatory` et textes retenus

> *Consigné par la session principale (IA)*, 28/12/2026, d'après la seconde consultation de `regulatory-approfondi`, lecture courte sur `7824e52`.

**Textes à coder en (4c)** : 2.1 à 2.4 du visa de `regulatory` (`2026-12-28-b76-textes-marge-quantile-regulatory.md`) ; 2.6, 2.7, 2.8, complément LAML, `marge_echelle_intensite` et `table_apres_marge` ci-dessus, visés tels quels ; 2.5 et 2.9 avec les corrections suivantes.

**2.5, seconde phrase**, remplacée par :
> Constat de simulation, sous une loi vraie connue : pour certaines des combinaisons essayées de loi de fermeture, de risque et de rente, une marge au niveau de 95 % n'a pas couvert la vraie valeur de la rente dans bien plus de 5 % des portefeuilles.

Motif : le prototype (spécification de #531, § 9.6) montre aussi des manques sous Kannisto K1 au risque de décès, 16 % des portefeuilles pour la rente à 65 ans et 24 % à 85 ans. Phrase à relire par `actuary` et `regulatory` sur les résultats de #648.

**2.9, précision sur les négations**, remplacée par :
> Ces mots restent admis dans une négation ou dans la citation d'un texte. Exception : les mots qui jugent la table ou l'hypothèse (« hypothèse réaliste », « meilleure estimation prudente », « best estimate au quantile », « conforme », « certifiable », « provisions suffisantes et prudentes ») ne sont admis qu'en citation, car leur négation serait aussi un jugement de l'outil (E2.16, M69).

**D-a, tranchée par le mainteneur le 28/12/2026** (*rapporté*, questionnaire de la session) : **oui**, la phrase de la directive 2009/138/CE, art. 77, § 2, premier alinéa, est ajoutée à l'avertissement `marge_usage_best_estimate`, après le renvoi à l'article 22 ; le relevé figé est étendu par son script hors CI et le test M16 adapté. Numéro de décision à attribuer à la prochaine mise à jour de la feuille de route.
