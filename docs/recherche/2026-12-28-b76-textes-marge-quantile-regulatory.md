# Visa de `regulatory` : textes de la marge par quantile (#531, B76, avant l'étape (4c))

> *Rédigé par l'agent regulatory-approfondi (IA)*, 28/12/2026 ; versé tel quel par la session. D-b : le versement de l'article 29 est déjà l'objet de #637 (note de la session).

## Verdict

Aucun texte n'est refusé et aucun ne contredit une source. **Tous demandent une correction avant d'être codés.** La variante de `marge_usage` n'était rédigée nulle part : je la propose.

- **Cadre** : l'avertissement sans refus (E2.16) et la règle « l'outil ne juge pas » (M69) restent conformes.
- **Ce qui manque** : aucun texte ne dit que cette marge n'est pas la marge de risque, alors qu'ils emploient « marge », « risque » et un niveau de 95 %.
- **Table certifiée** : aucune mention de plus n'est exigée.
- **À trancher par le mainteneur** : deux points, D-a et D-b, plus bas.

Lu sur `8302ad0`. La branche a avancé pendant ma lecture (`7824e52`, acceptation des annotations) ; seul le statut des annotations change.

## 1. Tableau

| Texte | Verdict | Raison principale |
|---|---|---|
| `marge_usage` (variante) | **visé après correction** (texte proposé, 2.1) | Le texte actuel serait faux : « convention de l'utilisateur », « si la marge n'est pas neutre ». |
| `zone_fermee_best_estimate` (variante) | **visé après correction** (2.2) | Il ne cite que la loi, alors que ses âges et ses paramètres déclarés sont aussi ignorés. |
| `table_du_moment` (variante) | **visé après correction** (2.3) | Après marge, la table ne « décrit » plus la mortalité observée. « N'en représente aucune » peut se rapporter à l'incertitude. |
| `marge_usage_best_estimate` (parenthèse) | **visé après correction** (2.4) | « quantile 0,95 … risque de décès » est faux : c'est le quantile 0,05. |
| `marge_quantile_zone_fermee` | **visé après correction** (2.5) | « Paramètres » est trop large, car les paramètres ajustés sont réestimés à chaque réplication. Le constat ne dit pas ses conditions. |
| `marge_quantile_sens_contraire` | **visé après correction** (2.6) | Exact, mais il ne dit pas l'effet sur la rente. |
| Statut du facteur | **visé après correction** (2.7) | Faux sous LAML et sous tirage par contrats ; quantile ambigu en décès ; limites incomplètes. |
| Statut de la table après marge | **visé après correction** (2.8) | Exact, à compléter. |
| Liste « à ne pas écrire » | **visée, à compléter** (2.9) | Elle ignore les confusions avec les textes prudentiels. |

## 2. Textes corrigés, mot à mot

### 2.1 `marge_usage`
> Marge et usage déclaré. La marge par quantile est un choix de l'utilisateur : il en déclare, dans le plan, le niveau, le risque et la rente de calage ; l'outil en calcule le facteur d'après les réplications du bootstrap. Elle ne tient compte que de l'incertitude d'estimation, conditionnellement au plan : elle n'est pas la marge de risque de Solvabilité II, que l'outil ne calcule pas, et le niveau déclaré n'est pas celui des provisions. L'outil ne juge pas si elle convient à l'emploi de la table : cette appréciation incombe à l'utilisateur de la table et, pour une table certifiée, au certificateur. L'outil ne rapproche la marge que de l'usage déclaré (fiche/validite_usage/usage_declare) : un avertissement de code marge_usage_best_estimate est inscrit si et seulement si l'usage déclaré comprend le best estimate, quel que soit le facteur calculé. Quand l'usage déclaré est vide (« non déclaré »), ce rapprochement n'a pas d'objet : aucun avertissement n'est inscrit, et son absence ne dit rien de l'emploi de la table.

Ce texte ne contient aucun des motifs de source du test T11 : il n'entre pas dans sa liste déclarée.

### 2.2 `zone_fermee_best_estimate`
Le fragment remplacé devient :
> sous la marge par quantile, elles portent en plus un facteur calculé (table/marge) d'après le niveau, le risque et la rente déclarés (fiche/plan/etapes/marge), appliqué à l'intensité, et qui ne tient compte ni du choix de la loi de fermeture, ni de celui de ses âges et de ses paramètres déclarés

- Le reste est inchangé. Les citations de l'article 22, § 1, introduction, a) et b), sont conformes au JO.
- Pour `coder` : le test M25 épingle le texte actuel par son MD5. Les deux variantes existantes doivent rester aux mêmes octets.

### 2.3 `table_du_moment`
La première phrase devient :
> Table du moment : avant marge, elle décrit la mortalité de la période d'observation déclarée (fiche/plan/periode). Elle ne comporte aucune évolution future de la mortalité, et la marge par quantile (table/marge) n'en représente aucune : elle ne tient compte que de l'incertitude d'estimation.

Le reste est inchangé et **conforme**. J'ai comparé par script les deux citations à leur source : article 29 du règlement délégué, et Lignes directrices, chap. 1, I, p. 4/40.

### 2.4 `marge_usage_best_estimate`
Parenthèse :
> (forme : quantile de l'incertitude d'estimation, sur la rente déclarée, risque de %s ; paramètre : %s)

Le second `%s` donne, pour chaque table : « niveau %s, facteur calculé %s (table %s) ».

La phrase « L'outil ne calcule pas la marge de risque. » devient, sous cette forme seulement :
> L'outil ne calcule pas la marge de risque, et la marge par quantile n'en tient pas lieu.

Le reste est inchangé. Une phrase de plus est soumise au mainteneur (D-a).

### 2.5 `marge_quantile_zone_fermee`
> Marge par quantile calée sur une rente qui lit la zone fermée : le quantile ne tient compte ni du choix de la loi de fermeture, ni de celui de ses âges et de ses paramètres déclarés. Constat de simulation, sous des lois vraies connues : selon la loi de fermeture, une marge au niveau de 95 % n'a pas atteint la vraie valeur de la rente dans une part des portefeuilles bien supérieure à 5 %.

- **Réserve** : ce constat ne repose aujourd'hui que sur le prototype (97 portefeuilles, une seule loi vraie ; § 9.6 de la note). Avec ce seul appui, écrire « sous une loi vraie connue ».
- **À relire sur les résultats de #648** avant la sortie du brouillon. Si #648 ne confirme pas, la seconde phrase tombe.

### 2.6 `marge_quantile_sens_contraire`
> Table(s) %s : le facteur calculé va à l'encontre du risque déclaré ; la marge diminue la rente déclarée sous le risque de longévité, ou l'augmente sous le risque de décès. Les réplications sont décalées par rapport à la table estimée ; aucun plancher n'est appliqué.

### 2.7 Statut du facteur
> k, facteur calculé par l'outil : il multiplie l'intensité de la table de sorte que la rente déclarée (âge %s, durée %s, taux %s) atteigne, après marge, son quantile de niveau p sous le risque de longévité, 1 − p sous le risque de décès, dans les réplications utiles du bootstrap par têtes (contrats à défaut) ; p est le niveau déclaré de la table, le risque déclaré est : %s. La rente ainsi atteinte est une borne percentile unilatérale. Statut asymptotique quand le nombre de têtes croît, à méthode, plage et paramètre de lissage fixés ; calculé par simulation, erreur Monte-Carlo restituée à part ; niveau non garanti. Le quantile ne vaut que pour cette rente et pour cette table : ni pour une autre rente, ni âge par âge, ni pour l'ensemble des tables. Il est conditionnel à l'acceptation du plan, aux exclusions et aux contrôles des données ; il suppose les têtes indépendantes et la censure non informative. Il ne couvre pas : le biais de lissage ; l'écart de forme du positionnement et l'erreur de la table de référence ; le choix de la loi de fermeture, de ses âges et de ses paramètres déclarés ; l'écart entre le portefeuille observé et les engagements auxquels la table s'applique ; l'évolution future des taux ; les fluctuations futures des décès. Ce facteur n'est ni la marge de risque, ni un choc du capital de solvabilité requis.

- **Sous LAML** : ajouter `COMPLEMENT_STATUT_LAML`, comme pour les bornes. Sans lui, « statut asymptotique » contredit l'étape `incertitude` du même rapport.
- **Origine des ajouts** : `STATUTS_INCERTITUDE` pour les hypothèses ; article 22, § 1, c), pour l'écart au portefeuille ; articles 137 et 138 pour le choc. « Risque de longévité » est le nom exact du sous-module de l'article 138.

### 2.8 Statut de la table après marge
> transformation déterministe de la table avant marge par un facteur calculé, lui-même affecté d'une erreur Monte-Carlo ; ce n'est ni une estimation de la loi de la transition, ni une borne des q_x âge par âge.

### 2.9 « À ne pas écrire » : à ajouter
- « marge de risque », ou « couvre le risque de longévité » ;
- « meilleure estimation prudente », « best estimate au quantile » ;
- « hypothèse réaliste », « conforme », « certifiable », « provisions suffisantes et prudentes » ;
- « choc », « stress » ; tout rapprochement d'un niveau de 99,5 % avec le capital de solvabilité requis. Ce capital est une valeur en risque des fonds propres de base à un an, un autre objet ;
- « paramètre propre à l'entreprise » (l'article 218 n'en admet aucun sur la mortalité) ;
- « tient compte de la tendance », ou « de la dérive ».

## 3. Réponses aux questions

**Les textes sont-ils exacts ?** Oui après correction. La notice ACPR (orientations 25 et 87, § 73 à 75, 161 et 162) ne traite pas d'une marge sur les tables. Elle demande de juger si négliger les changements futurs attendus est proportionné à la duration (§ 74) : `table_du_moment` y est fidèle.

**La marge est-elle distinguée du best estimate ?** Pas assez dans le projet.
- La meilleure estimation est une **moyenne** : « la moyenne pondérée par leur probabilité des flux de trésorerie futurs » (directive, art. 77, § 2, premier alinéa).
- L'avertissement ne cite que le deuxième alinéa (« hypothèses réalistes »).

**Et de la marge de risque ?** Non, d'où les ajouts.
- Elle vise le montant qu'un repreneur demanderait (art. 77, § 3).
- Elle se calcule par le coût d'immobilisation de fonds propres (§ 5), non par un quantile.

**Deux lectures d'un texte (interprétation).** L'article 22, § 1, e), et l'article 30 demandent de tenir compte de l'incertitude dans la meilleure estimation.
- **L1** : cette prise en compte se fait dans la moyenne ; une marge volontaire en est exclue.
- **L2** : un ajustement justifié par l'entreprise est admissible.
- L'outil avertit sans conclure : il est conforme sous les deux lectures. Ne pas citer ces articles à l'appui de la marge.

**Table certifiée : faut-il une autre mention ?** Non.
- A132-18, 2°, b), et sixième alinéa, ne parlent pas de marge : ils ne l'exigent pas et ne l'interdisent pas. Les tables sont « établies d'après des données d'expérience ».
- Les Lignes directrices de 2006 n'en traitent pas non plus (recherche par mots dans la couche texte).
- Le rapport 2015 (p. 17) demande au certificateur de « s'assurer que les principes de prudence communément admis ont été respectés ». La phrase « au certificateur » de `marge_usage` y répond.

**Deux points à écrire dans la documentation**, non dans les mentions (pour `docwriter`) :
- le niveau atteint ne dispense pas, pour les rentes viagères, du plancher de tarif d'A132-18, neuvième alinéa ;
- le suivi annuel doit dire s'il compare les décès à la table avant ou après marge : après marge, un rapport observé / attendu de 1 n'est plus la valeur attendue.

## 4. À trancher par le mainteneur

**D-a. Ajouter à l'avertissement `marge_usage_best_estimate` la phrase sur la moyenne ?** La spécification prévoyait que seule la parenthèse change.
> Même paragraphe, premier alinéa : « La meilleure estimation correspond à la moyenne pondérée par leur probabilité des flux de trésorerie futurs […] » ; la marge par quantile est calée sur un quantile, non sur une moyenne.

- **(a) Oui, recommandé.** C'est le passage qui explique le mieux à l'ACPR pourquoi l'avertissement est émis. La pièce est versée (p. 3 de l'extrait), mais le relevé figé ne contient pas cet alinéa : il faut l'étendre par son script hors CI, et adapter le test M16. Placer la phrase après le renvoi à l'article 22.
- **(b) Non.** Le texte 2.4 reste exact sans elle.

**D-b. Verser l'extrait de l'article 29 du règlement délégué ?** Le code le cite mot à mot depuis #628, sans pièce ni relevé. La proposition figure déjà dans `docs/recherche/2026-12-25-fin-b73-validation-documentation.md` (vers la ligne 222) ; je n'ai pas vérifié si l'issue a été créée. Recommandation : ne pas bloquer #531.

Je ne propose aucune issue nouvelle.

## 5. Sources

| Source | Lecture |
|---|---|
| Directive 2009/138/CE, art. 76, § 4, et 77 (JO L 335, p. 45-46) | pièce versée ; p. 46 lue sur l'image, p. 45 en couche texte. Art. 77, § 1 à 4, identiques dans les consolidations du 17/01/2025 et du 30/01/2027. Au § 5, seule la formule du coût change au 30/01/2027. |
| Directive, art. 101, § 3 (99,5 %) | **non versé** ; consolidation du 17/01/2025 |
| Règlement délégué, art. 22 (JO L 12, p. 32) | pièce versée, couche texte. Art. 22, § 1 et 2, inchangés dans les consolidations du 14/11/2024 et du 30/01/2027. |
| Règlement délégué, art. 29 et 30 (p. 35) | **non versés** ; téléchargés, empreinte `bdd6c697…` égale à celle du README ; image. Inchangés dans les deux consolidations. |
| Règlement délégué, art. 137, 138, 218 | **non versés** ; même fichier, couche texte |
| A132-18 (JO n° 301 du 29/12/2015, texte 35, p. 5) | pièce versée, image |
| Lignes directrices 2006 | par lien, empreinte `70ba7463…` identique ; p. 4 sur l'image |
| Rapport de la Commission d'agrément 2015, p. 17 | par lien, empreinte `8e663a99…` identique ; image |
| Notice ACPR du 17/12/2015 | **non versée** ; empreinte `cdc88bca…` identique à celle déjà consignée ; couche texte |

**Non lus** :
- notice ACPR du 01/12/2023 : l'hôte `gcaf.banque-france.fr` est refusé par le réseau de la session ;
- orientations EIOPA révisées, non relues ici.
