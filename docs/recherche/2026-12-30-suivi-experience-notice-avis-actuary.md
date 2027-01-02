# Avis sur la lecture de la notice ACPR (orientation 87) pour le suivi d'expérience

> *Rédigé par l'agent actuary-approfondi (IA), le 30 décembre 2026, étape (0′) de B78.*

**Objet.** Avis de fond sur `docs/recherche/2026-12-30-suivi-experience-notice-acpr-regulatory.md` (« la note »). Il complète et corrige `docs/recherche/2026-12-30-suivi-experience-specification-actuary.md` (« la spécification »).

**Statuts** : **[V]** vérifié (source lue ce jour, code lu ou calcul exécuté) ; **[D]** dérivation donnée ici ; **[H]** hypothèse ou interprétation ; **[NV]** non vérifié.

## 0. Conclusions

1. **Le mainteneur n'a pas à trancher LS1 ni LS2.** Dans toutes les lectures, l'outil ne donne qu'une partie de ce que vise l'orientation 87. Les textes du rapport peuvent donc être les mêmes. [D]
2. **La mention du § 6.1 est bien orientée, mais inexacte sur trois points** : cellules non comparées, unité contrat, « tendances ». Une rédaction corrigée et plus courte est au § 3. [D]
3. **La décomposition du § 5.3 est juste pour une prestation due au décès.** Elle ne vaut pas pour une rente. [D]
4. **La phrase facultative est à écarter** : elle peut être fausse (§ 4). [V, contre-exemple]
5. **Liste unique : 23 formulations**, essayées. Aucune ne frappe les mentions retenues (§ 5). [V]
6. **M1291 reste tenable**, à deux conditions : corriger la phrase d'E2.18, et traiter le cas d'une **table pondérée par les montants**, que ni la note ni la spécification ne voyaient (§ 6).

## 1. LS1 et LS2

**Textes relus** [V] : notice, § 161 et 162, p. 36, sur l'image (empreinte identique, 45 pages) ; § 32, 58, 61, 140 et 145, couche texte ; EIOPA-BoS-14/166 EN, § 1.145 et 1.146, texte ; règlement délégué, art. 264 et 272, § 4, texte du JO.

### LS1, « sources principales »
- **Bien posée. Accord** : la lecture « facteurs explicatifs » est la mieux appuyée [H].
- **Précision** : les deux lectures ne s'excluent pas. Un sous-groupe dit *où*, un facteur dit *par quoi* ; chaque facteur peut lui-même se répartir par sous-groupe [D].
- **Désaccord 1 (§ 4)**. La note écrit que, sous la lecture « sous-groupes », les tableaux répondent à l'orientation « pour l'écart en nombre ». C'est trop : ils répartissent l'écart *à exposition observée*, qui n'est pas l'écart total. Même sous cette lecture, la réponse est partielle [D].

### LS2, « sinistres prévus »
- **À poser en trois grandeurs, non en deux.** La lecture « nombre » en confond deux [D] :

| Grandeur | Formule | Donnée par l'outil |
|---|---|---|
| Décès à exposition observée | Σ E μ | oui |
| Décès prévus à l'avance | Σ Ê μ, avec Ê l'exposition projetée | non |
| Charge prévue | prestations projetées | non |

- « Prévus » désigne plus naturellement les deux dernières [H].
- L'appui direct de l'outil est l'art. 272, § 4 : comparer les « valeurs observées avec les estimations entrant dans le calcul ». Le taux de décès est une telle estimation. **Accord** [V pour le texte, H pour la portée].

### Pourquoi ne pas trancher
Quelle que soit la lecture, il manque au moins l'exposition prévue. Aucune ne change un calcul, une mention ou un refus de la v1 [D].

> *Annotation du 02/01/2027, par `architect-approfondi`, d'après le désaccord levé entre `regulatory-approfondi` et `actuary-approfondi` (feuille de route, § 1.82, (0″)).* La première phrase est **inexacte** si « prévus » vise les hypothèses appliquées à l'exposition observée et « sinistres » un nombre. La conclusion, ne pas choisir de lecture, tient.

## 2. Exposition observée ou projetée (§ 5.3)

**Exemple refait [V]** : tous les chiffres de la note sont justes.

**Identité en nombre [D]** : O − Σ Ê μ = (O − Σ E μ) + Σ (E − Ê) μ.
Le premier terme est l'écart de l'outil ; le second est l'effet de l'exposition, volume et composition réunis.

**Trois compléments**

1. **L'ordre compte.** En commençant par le montant, les mêmes −1 200 000 se partagent en −1 000 000 (montant), −400 000 (exposition) et +200 000 (mortalité) [V]. La note le dit pour le texte d'EIOPA ; il faut le dire aussi de l'exemple.
2. **L'effet de l'exposition contient lui-même de la mortalité.** Une mortalité plus forte que prévu réduit l'exposition. Exemple : 10 000 têtes, 5 ans, aucun rachat, force prévue 0,10 et réelle 0,12. L'écart de l'outil vaut +752, l'effet de l'exposition −175, l'écart au nombre prévu +577 [V, espérances exactes]. Il ne faut donc pas écrire que ce second terme est « autre que la mortalité ». L'écart de l'outil, lui, reste centré sur zéro si la table est juste, même quand l'exposition est aléatoire (spécification, § 4.1).
3. **Désaccord 2 : « l'écart de l'outil est un terme de l'écart total » est faux pour une rente en cours.** Les arrérages de la période sont proportionnels au temps vécu, donc à l'exposition. Leur écart est r (E − Ê), avec r la rente annuelle : c'est le terme que l'outil ne donne pas [D, versement continu]. L'écart en décès renseigne alors sur l'hypothèse et sur les survivants, non sur les prestations de la période.

**À noter** : l'exposition observée peut contenir des contrats souscrits après l'évaluation, absents de la projection [H].

**Phrase de définition retenue** : mention D du § 3. Celle de la note est juste, mais ne dit ni les cellules non comparées, ni l'unité, ni que ce n'est pas une prévision.

## 3. Mentions proposées

### Ce qui n'allait pas dans la mention du § 6.1 (désaccord 3)

| Passage | Cas où il est inexact | Correction |
|---|---|---|
| « un écart en nombre de décès » | âges sans valeur, q = 1 : ces décès sont hors de l'écart ; unité contrat : un décès compte par contrat | « sur les seules cellules comparées » ; unité dite en D |
| « Il ne tient compte […] ni des tendances » | une table par génération contient une tendance ; le rapport montre les années | « ni analyse des tendances » |
| « Il montre où se situe l'écart » | effectifs faibles, table unique lue par sexe : un tableau ne localise pas à lui seul | « Il répartit l'écart entre des sous-groupes » |

### Rédaction
La portée vaut pour **tout** usage : elle quitte la mention « best estimate » et remplace la mention « Portée » de la spécification (§ 10).

**P. Portée, tout usage**
> Ce document compare, sur les seules cellules comparées, le nombre de décès observés au nombre de décès attendus sous la table, à exposition observée. Il ne porte ni sur l'écart entre l'exposition observée et une exposition prévue, ni sur les montants de prestations, ni sur les provisions, ni sur l'évolution future de la mortalité. Il répartit l'écart entre des sous-groupes, sans en établir les causes.

**D. Définition, tout usage**
> Décès attendus : dans chaque cellule comparée, exposition observée pendant la période de suivi, multipliée par la force de mortalité de la table, −ln(1 − q) ; puis somme. Ce nombre n'est pas une prévision faite avant la période. Les décès sont comptés selon l'unité d'observation déclarée. Les cellules non comparées sont décomptées à part.

**B. Seulement si l'usage déclaré comprend le best estimate**
> Meilleure estimation : la comparaison avec les données tirées de l'expérience revient à l'entreprise et à sa fonction actuarielle (directive 2009/138/CE, art. 48 et 83 ; règlement délégué (UE) 2015/35, art. 264 et 272 ; orientation 87 de l'EIOPA sur la valorisation des provisions techniques, reprise par la notice de l'ACPR du 17 décembre 2015, § 161 et 162, p. 36). Ce document leur fournit des éléments de calcul. Il n'intègre ni données de marché, ni analyse des tendances, et ne formule aucune recommandation.

**F. Effet financier, tout usage** : voir § 4.

- **Longueur** : B compte 84 mots au lieu de 128 [V]. P remplace une mention déjà prévue. Toutes les références et tous les contenus du § 6.1 sont gardés.

### Exactitude par cas [D]

| Cas | P, D, B | Mention à ajouter |
|---|---|---|
| Garantie en cas de décès | exactes | — |
| Rente | exactes | — (F suffit) |
| Table du moment ; table par génération | exactes : μ est lu à l'âge et à la génération | — |
| Table avec marge | exactes : l'écart comprend l'effet de la marge | celle de la spécification, § 6.1 |
| Table unique, par sexe | exactes | celle de la spécification, § 6.3 |
| Recouvrement inconnu | exactes | celle de M1289 |
| Unité contrat | exactes grâce à D | mention d'indépendance existante |
| **Table pondérée par les montants** | **insuffisantes** | refus proposé, § 6 |

## 4. Phrase facultative sur la garantie en cas de vie : à écarter

Texte de la note : « Pour une garantie versée en cas de vie, un nombre de décès inférieur au nombre attendu augmente les prestations. »

- **Elle peut être fausse** [V]. Deux groupes de 100 têtes, 10 décès attendus dans chacun, rentes de 10 000 et de 1 000. On observe 15 décès, tous dans le premier groupe. Il y a moins de décès que prévu (15 contre 20), mais les rentes annuelles restant à servir sont **plus faibles** (950 000 contre 990 000).
- **La période ne convient pas** : l'effet porte sur les arrérages suivants, non sur ceux de la période (§ 2).
- **Elle demanderait une déclaration de plus**, la nature de la garantie. « Rente » ne suffirait pas : une rente de conjoint se déclenche au décès de l'assuré.

**F, sans condition** :
> L'effet financier d'un écart dépend de la garantie : il peut être de sens opposé selon que la prestation est due au décès ou versée tant que l'assuré est en vie. Le nombre de décès ne suffit pas à l'établir.

Elle garde la règle de la spécification et reste vraie dans tous les cas.

## 5. Formulations interdites : liste unique

Elle remplace la liste du § 6.2 de la note, celle du § 8 de la première note de `regulatory` et celle du § 10 de la spécification.

| N° | Formulation interdite | Exemple refusé | Origine |
|---|---|---|---|
| I01 | table validée ; « valide » la table, l'hypothèse, les provisions | « Le suivi valide l'hypothèse de mortalité. » | R1, R2 |
| I02 | table rejetée, rejet de la table | « La table est rejetée. » | A |
| I03 | table juste, exacte, confirmée, adaptée, pertinente | « La table reste adaptée. » | ajout |
| I04 | probabilité que la table soit… | « La probabilité que la table soit juste est de 0,23. » | A |
| I05 | intervalle de confiance de la table | « Intervalle de confiance de la table : 0,90 à 1,10. » | A |
| I06 | certification maintenue, abandonnée, échue, valable | « La certification est maintenue. » | R1 |
| I07 | table, hypothèse, marge ou provision prudente, suffisante, réaliste, et contraires | « La table est prudente. » | R1, étendu |
| I08 | suivi, résultat ou écart satisfaisant, acceptable, favorable | « Le suivi est satisfaisant. » | R1, étendu |
| I09 | écart systématique, durable, passager, provisoire ; aberration provisoire | « L'écart est systématique. » | R1, R2 |
| I10 | écart significatif, ou non significatif | « Écart significatif chez les femmes. » | A, durci |
| I11 | seuil réglementaire ; seuil de l'ACPR, de l'EIOPA | « Le seuil réglementaire est dépassé. » | R1, R2 |
| I12 | répond à, satisfait à, conforme à un texte ; suivi conforme | « Ce document répond à l'orientation 87. » | R1, R2 |
| I13 | écart exigé par l'orientation 87 | « L'écart exigé par l'orientation 87 est calculé. » | R2, A |
| I14 | la notice, l'orientation 87, l'ACPR ou l'EIOPA impose, exige, fixe | « La notice impose un suivi annuel. » | R2 |
| I15 | sinistres prévus ; écart total entre sinistres | « Sinistres prévus : 90. » | R2 |
| I16 | décès prévus, projetés, prédits | « Décès prévus : 90. » | ajout, § 2 |
| I17 | ventilation par sources ; source de l'écart | « Ventilation de l'écart par sources principales. » | R2 |
| I18 | l'écart est dû à, provient de ; cause de l'écart : … | « L'écart est dû au segment A. » | R2 |
| I19 | données de marché prises en compte ; tient compte des tendances | « Les données de marché ont été prises en compte. » | R2 |
| I20 | il convient de… ; la table ou l'hypothèse doit être modifiée | « La table doit être révisée. » | R2 |
| I21 | augmente ou diminue les prestations, les provisions ; gain ou perte technique | « Moins de décès que prévu augmente les prestations. » | ajout, § 4 |
| I22 | rapport de suivi (titre du document de l'actuaire) | « Rapport de suivi 2026. » | R1 |
| I23 | backtesting, monitoring | « Backtesting de la table. » | `CONTEXT.md` |

R1 : première note de `regulatory`, § 8. R2 : la note, § 6.2. A : spécification, § 10.

**Changements de fond**
- « Conforme », « cause », « raison », « origine » ne sont plus interdits comme mots isolés.
- « Écart significatif » est interdit sans exception. Le rapport écrit : « l'intervalle au niveau déclaré exclut 1 ».

**Essai [V]** (`formulations.R`, 23 expressions régulières, minuscules, espaces insécables et apostrophes normalisées)
- 46 exemples sur 46 refusés ; 30 formulations sur 30 tirées des trois listes refusées.
- Aucune des mentions essayées n'est frappée : P, D, B, F, le § 6.1 et sa phrase de définition, et celles de la spécification sur le sens, le jugement, la sélection et l'intervalle.
- La phrase facultative de la note est refusée (I21).
- Sur les textes fixes de `R/rapport.R` : 4 textes frappés sur 368, tous propres au rapport de construction (« la table validée est la table positionnée » ; Lignes directrices, « rejeter la table »). **Le test ne doit donc viser que le rapport du suivi.**

**Consignes pour #661**
- Chercher dans le texte rendu, balises retirées, avec des déclarations de test neutres. Les textes libres de l'utilisateur sont reportés tels quels : ils sont hors du test.
- Un test par motif, avec son exemple refusé ; un test par mention retenue.
- Une liste ne détecte pas une paraphrase. La relecture des textes par `regulatory` et `actuary` reste nécessaire.

## 6. M1291 (montants après la v1)

**Avis : tenable.**
- Aucun texte lu n'oblige l'outil lui-même à un suivi en montants. **Accord** [H].
- **Argument de plus** : ajouter les montants ne donnerait pas l'écart total. L'exposition prévue manquerait encore, et c'est elle qui compte pour une rente (§ 2) [D].
- **Limite à garder écrite** : si la mortalité varie avec le montant, le rapport en nombre et le rapport en montants peuvent aller en sens contraires. Dans l'exemple du § 4, le capital des personnes décédées serait de 150 000 pour 110 000 attendus, avec moins de décès que prévu [V]. P le couvre par « ni sur les montants ».

**Condition 1. Le motif de M1291 « E2.18 ne le demande pas » n'est vrai que si E2.18 est corrigée.** Aujourd'hui, elle promet « l'écart total entre sinistres prévus et observés » (§ 7).

**Condition 2. Table suivie pondérée par les montants (oubli de ma spécification et de la note).**
- `construire_table()` peut produire une telle table (ADR 0027). Son rapport dit déjà qu'elle « ne se transpose pas, sans justification, […] à un calcul en nombre de têtes » (`R/rapport.R`, `table_ponderee_4`) [V].
- La comparer à des nombres de décès donnerait un faux écart. Exemple : deux groupes de même exposition, capitaux 1 et 10, taux 0,02 et 0,01. Rien n'a changé, et O/A vaut pourtant 1,375 [V].
- L'ADR 0027 a déjà la règle pour la validation d'une table positionnée et pour la fermeture : aucun attendu en nombres sous une table pondérée [V].
- **Proposition** : en v1, **refus nommé** quand l'objet `construction` suivi porte une pondération. Pour une table importée, l'outil ne peut pas le savoir : mention.
- À porter à l'ADR 0029 et à #658. C'est la seule question au mainteneur (§ 9).

## 7. Note de lecture d'E2.18 (#664)

- Points (1) à (5) de la note : **accord**, avec deux retouches.
  - (1) Ajouter « sur les cellules comparées, selon l'unité déclarée ».
  - (2) Ajouter que, même sous la lecture « sous-groupes », la ventilation porte sur l'écart à exposition observée.
- **Points d'`actuary` à ajouter**
  - (6) Le SMR et le ratio observés / attendus sont ici une seule grandeur, nommée « rapport O/A (SMR) ».
  - (7) TF 00-02 n'entre que comme table importée, déclarée non homologuée ; les tables par génération et la table unique 2024 entrent avec #663.
- **Désaccord 4 (§ 7, voies (i) et (ii))**. La note préfère corriger la phrase plus tard, avec #656. Je recommande de la corriger **dans #664** :
  - une note qui contredit l'exigence qu'elle commente laisse deux textes opposés dans le cahier des charges ;
  - #664 porte sur cette phrase, et son texte est de toute façon soumis au mainteneur ;
  - M1303 garde son objet : les articles manquants restent à #656.
- **Phrase proposée**, à la place de « et l'écart total […] (§ 161, b et c) restent à la fonction actuarielle » :

> et, pour la meilleure estimation, l'écart entre décès observés et décès attendus sous la table, en nombre et à exposition observée, global et par sous-groupes ; l'écart total entre sinistres prévus et observés, sa ventilation par sources principales, l'analyse des raisons et les recommandations (orientation 87 ; notice ACPR du 17/12/2015, § 161, a à c) reviennent à la fonction actuarielle (Q26).

## 8. Corrections à la spécification et aux exigences XS

| Endroit | Correction |
|---|---|
| Statut **[LS1]**, § 7, 10 et 15 | **Levé** : notice lue, aucune lecture à choisir |
| § 6 et § 10, refus | Ajouter : table suivie pondérée par les montants (§ 6 ci-dessus) |
| § 7, « À revoir après lecture de la notice » | Revu : reporté, confirmé. Ajouter que les montants ne suffiraient pas à l'écart total |
| § 10, Portée | Remplacée par P ; « sinistres » devient « prestations » |
| § 10, « L'effet financier dépend de la garantie » | Complétée : F |
| § 10, « Orientation 87 : aucune phrase » | Remplacée par B |
| § 10, « À proscrire » | Remplacé par le § 5 ci-dessus |
| § 2.1 | Ajouter la définition D |
| Issues proposées, S4 et S7 | S4 : lever « aucune phrase sur l'orientation 87 » ; S7 : voir § 7 |
| **XS1** | **Accord** : origine « orientation 87 » remplacée par l'art. 272, § 4 |
| **XS21** | **Accord** : ajouter « effet de l'exposition prévue » ; données de marché [V] |
| XS18 | « s'inverse » devient « peut s'inverser » (§ 4) |
| **LS1, LS2** | **Closes sans choix** ; LS2 reformulée en trois grandeurs (§ 1) |

Aucun calcul, estimateur, test ou critère de simulation de la spécification ne change, hors le refus ajouté.

## 9. Question au mainteneur (à joindre à l'accord sur l'ADR 0029)

**Une table construite en pondérant par les montants peut-elle être suivie en v1 ?** Le suivi compte des décès ; cette table ne décrit pas des décès, mais des montants. La comparaison peut montrer un écart alors que rien n'a changé.
- **(a) Non : l'outil refuse, avec un message clair, jusqu'au suivi en montants. Recommandé.** Un refus vaut mieux qu'un faux écart, et c'est la règle déjà suivie ailleurs dans l'outil.
- (b) Oui, avec un avertissement.

La correction de la phrase d'E2.18 sera soumise avec le texte de #664. Elle ne bloque pas B78.

## 10. Calculs

`calculs.R` (§ 2, 4 et 6) et `formulations.R` (§ 5), R 4.3.3, sans aléa. Le rapport 1,375 du § 6 : taux pondéré (1 × 0,02 + 10 × 0,01) / 11 = 0,010909 ; taux par tête 0,015.

**Non relus** : directive, art. 48 et 83, et indices tirés des art. 105 et 123, du règlement 2023/894 et du texte explicatif d'EIOPA. Repris de la note.
