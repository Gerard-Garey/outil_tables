# Orientation 87 et notice ACPR du 17/12/2015 : complément à la lecture des textes du suivi d'expérience

> *Rédigé par l'agent regulatory-approfondi (IA), le 30 décembre 2026, étape (0′) de B78.*

**Objet.** Compléter `docs/recherche/2026-12-30-suivi-experience-textes-regulatory.md` (« la note du matin »). La notice n'avait pas pu y être lue. Les lectures LS1 et LS2 y étaient ouvertes.

**Statuts**
- **[V]** vérifiée : lue sur la source ce jour. « image » : rendu de la page ; « texte » : couche texte seule.
- **[H]** hypothèse : déduction ou interprétation. Le raisonnement est donné.
- **[NV]** non vérifiée.

## 0. Conclusions

1. **Le document lu est bien la notice du 17/12/2015.** Son empreinte est celle qui était annoncée. Il compte **45 pages, et non 130** (§ 1). [V]
2. **L'orientation 87 ne définit ni « sources principales », ni « sinistres ».** La notice et EIOPA non plus. Deux lectures subsistent pour LS1 et pour LS2. [V]
3. **LS1.** Les textes voisins appuient surtout la lecture « facteurs explicatifs ». Une ventilation par âge, sexe, segment ou année dit **où** se situe l'écart. Elle ne dit pas **d'où il vient**. [H]
4. **LS2.** « Sinistres » n'est limité ni au nombre, ni au montant. Pour contrôler l'hypothèse de mortalité elle-même, une comparaison en nombre a un appui direct : règlement délégué, art. 272, § 4. [V pour le texte, H pour la portée]
5. **Point nouveau : l'exposition.** L'outil applique la table à l'exposition **observée**. Les sinistres « prévus » d'une meilleure estimation reposent sur une exposition **projetée**. Même en nombre, les deux écarts diffèrent, et peuvent être de signes contraires (§ 5.3). [H]
6. **Aucun texte lu n'oblige l'outil à produire un suivi en montants.** M1291 peut rester, si le rapport dit ce qu'il ne mesure pas. [H]
7. **Une seule mention suffit au rapport figé** (§ 6.1). Elle reste vraie dans toutes les lectures. Trancher LS1 et LS2 n'est donc pas un préalable à #661. [H]
8. **E2.18 dit plus que ce que l'outil fait.** Elle écrit que l'outil fournit « l'écart total entre sinistres prévus et observés, global et ventilé, qu'exige l'orientation 87 ». C'est un écart de rédaction à traiter (§ 7). [V pour la phrase, H pour la qualification]

## 1. Identité de la notice

| Contrôle | Résultat | Statut |
|---|---|---|
| Empreinte SHA-256 | `cdc88bcaf29ab2c4b1af3c62dae3082f876a153c4eb5b853574628c6a1fde524` | [V] |
| Adresse | `https://acpr.banque-france.fr/system/files/import/acpr/media/2020/08/07/9._notice-solvabilite2-provisions-techniques.pdf`, celle du rapport de cadrage | [V] |
| Second téléchargement, 30/12/2026 | code 200, 735 011 octets, même empreinte | [V] |
| Titre et date, p. 1 | « NOTICE « Solvabilité II » — Provisions techniques (y compris mesures « branches longues ») — 2015 — (Version en date du 17/12/2015) » | [V, image] |
| Pages | **45** (`pdfinfo` ; la pagination imprimée concorde aux pages lues) | [V] |
| Toujours publiée | la page de l'ACPR propose un PDF de 717,78 Ko, soit 735 011 octets ; elle porte « Mise à jour le 24 Septembre 2026 » | [V] |
| Abrogation ou remplacement | aucun trouvé | [NV] : absence non démontrée |

**Cause du « 130 pages ».** La commande `file` affiche 130, `pdfinfo` 45. Le fichier contient bien un compteur interne à 130, qui ne compte pas des pages. À corriger dans `docs/feuille-de-route.md` (occurrences de « 130 pages »).

**Citer la section par son numéro réel.** Le § 9 (p. 7) annonce la validation en « section 5 ». Elle est en **section 6** (p. 35). [V, image]

## 2. Orientation 87 : le texte et ses versions

### 2.1 Notice, § 161 et 162, p. 36 [V, image]

> 6.5. Comparaison avec les données tirées de l'expérience – mise en évidence d'écarts (Orientation 87)
>
> 161. Les entreprises veillent à ce que la fonction actuarielle :
> a) mette en évidence l'écart total entre les sinistres prévus et les sinistres effectivement observés ;
> b) ventile l'écart total par sources principales et analyse les raisons à l'origine de l'écart ;
> c) si l'écart ne semble pas être une aberration provisoire, émette des recommandations sur les changements à apporter au modèle ou aux hypothèses retenues.
>
> 162. Les entreprises s'assurent que les données de marché et les tendances pertinentes sont considérées comme partie intégrante de la comparaison avec les données empiriques.

### 2.2 EIOPA, version anglaise [V, texte ; version de 2026 aussi sur l'image]

> a) identifies the total deviation between expected and actual claims experience;
> b) splits the total deviation into its main sources and analyses the reasons behind the deviation;
> c) if the deviation does not appear to be a temporary aberration, makes recommendations on the changes to the model or assumptions used.
>
> Undertakings should ensure that relevant market data and trends are considered as a part of the comparison against experience.

### 2.3 Correspondance des versions

| Version | Paragraphes | Page |
|---|---|---|
| Notice ACPR, 17/12/2015 | 161 et 162 | 36 |
| EIOPA-BoS-14/166 FR | 1.145 et 1.146 | 31/42 [image] |
| EIOPA-BoS-14/166 EN | 1.145 et 1.146 | 29/40 |
| Consolidée EN, 2023 | 166 et 167 | 32/43 |
| EIOPA-BoS-14/166rev2 EN, « Amended on 23 June 2026 » | 197 et 198 | 31/40 [image] |

- Le texte anglais de l'orientation 87 est **identique** dans les trois versions, numéros de paragraphe mis à part [V, comparaison par script].
- La révision applicable au 30/01/2027 (EIOPA-BoS-26/285) porte sur les orientations 50, 61, 62 et 63. Elle ne touche pas la 87 [V, texte, p. 3 et 4].
- **Toujours citer la version avec le paragraphe.** Le « § 166 » d'EIOPA n'est pas celui de la notice.

### 2.4 Force

- EIOPA écrit « devraient veiller » (« should ensure »). La notice écrit « veillent » [V].
- La notice se dit « destinée à préciser les exigences règlementaires » (§ 1, p. 7) [V, image].
- L'ACPR s'est déclarée conforme à ces orientations. Une notice postérieure le rappelle (« Modalités de calcul des ratios prudentiels », version du 17/07/2023, § 2, p. 3) [V, texte].
- L'obligation elle-même vient de la directive (art. 48 et 83) et du règlement délégué (art. 264 et 272). Mieux vaut donc ne pas écrire que l'orientation 87 « exige » [H].

### 2.5 Texte explicatif d'EIOPA (rapport final de 2014, en anglais)

- **Sur l'orientation 87**, § 2.165, p. 95/95 [V, image] : « Experience analysis and analysis of change may be used to assess the validity of this underlying assumption. » L'hypothèse visée : le passé est un bon indicateur de l'avenir.
- **Sur l'orientation 84**, § 2.164, 4, p. 93 et 94 [V, texte ; p. 94 sur l'image] : exemple d'« analysis of movement ». Elle se groupe selon les « drivers of surplus » : ajustements initiaux, affaires nouvelles, écarts économiques et d'assurance, mouvements inexpliqués.
- Même passage : l'entreprise doit pouvoir démontrer qu'elle comprend « the causes of any deviation from expected experience and the underlying drivers of this deviation ». Et changer l'ordre des étapes change la taille de chaque effet.
- Ce texte explique. Il n'est pas l'orientation. Il ne définit pas « main sources ».

## 3. Autres passages de la notice utiles au suivi

| § (orientation), page | Contenu | Effet sur l'outil | Statut |
|---|---|---|---|
| 31 (1), p. 11 | Données sur « une période d'observations suffisamment longue et caractéristique du phénomène observé » | restituer la période, sans la juger | [V, image] |
| 37 (3), p. 12 | Évaluer les données « à un niveau de détail approprié » | ventilations déclarées | [V, image] |
| 40 (5), p. 12 | Analyser si les données corroborent les hypothèses des méthodes | statistiques utiles, jugement hors de l'outil | [V, image] |
| 41 (5), p. 12 | Apprécier « l'adéquation et la suffisance du nombre d'observations et du niveau de granularité » | montrer effectifs, exposition et incertitude | [V, image] |
| 58 et 61 (15 et 16), p. 15 | Tenir compte des références externes pertinentes ; « Tout écart important doit être détecté et compris par la fonction actuarielle » ; leur analyse « peut renvoyer aux spécificités du groupe de risques homogènes » | non traité ; indice pour LS1 | [V, image] |
| 73 à 75 (25), p. 17 et 18 | Modélisation des risques biométriques, évolutions futures | hors d'un suivi rétrospectif | [V, image p. 17, texte p. 18] |
| 157 (83), p. 35 | Validation proportionnée à l'effet sur les provisions | relève de l'entreprise | [V, image] |
| 158 (84), p. 35 | La fonction actuarielle recherche les approches appropriées « compte tenu des caractéristiques du passif » | le choix nombre ou montant lui revient [H] | [V, image] |
| **159 (85), p. 35** | La validation va « au-delà d'une simple comparaison entre les estimations et les résultats » et couvre des aspects qualitatifs | **le rapport du suivi ne vaut pas validation** | [V, image] |
| 160 (86), p. 35 | Processus « régulier et dynamique » | aucune périodicité chiffrée | [V, image] |

**Silence.** La notice ne fixe pour cette comparaison ni seuil, ni test, ni niveau de confiance, ni périodicité chiffrée [V, texte]. Le rythme annuel vient de l'art. 264, § 1, du règlement délégué.

**Notices ACPR plus récentes** [V, texte ; recherche de mots]
- « Exigences en matière de qualité des données » (version du 08/11/2023) : rien sur la comparaison des décès. Le § 42, p. 9, laisse à l'entreprise la responsabilité d'importer sans altération des tables de mortalité externes.
- « Modalités de calcul des ratios prudentiels » (version du 17/07/2023) : rien sur la comparaison d'une hypothèse biométrique à l'expérience.
- « Modèle interne » (01/12/2023) : non lue [NV].

## 4. LS1 : que sont les « sources principales » ?

**Lecture (a) : sous-groupes.** Les sources sont les parties du portefeuille où naît l'écart : âge, sexe, segment, année.

**Lecture (b) : facteurs explicatifs.** Les sources sont les causes chiffrées de l'écart : fréquence des décès, exposition, montants, composition du portefeuille, autres.

| Indice | Va vers | Statut |
|---|---|---|
| Aucune définition ; l'expression n'apparaît qu'une fois dans la notice | aucune | [V] |
| « splits the total deviation **into its** main sources » : le total se décompose en ses sources | (b), sans exclure (a) : les écarts des sous-groupes d'un même axe s'additionnent aussi | [V], portée [H] |
| Le point b) joint la ventilation et l'analyse des « raisons à l'origine de l'écart » | (b) | [V], portée [H] |
| Texte explicatif de 2014 : « analysis of change », « drivers » (§ 2.5) | (b) | [V], portée [H] |
| Règlement d'exécution (UE) 2023/894, annexe II, S.29.03 : ventilation de la variation de la meilleure estimation « par source de variation (nouvelles affaires, changements d'hypothèses, expérience, etc.) » ; anglais : « by sources of changes » | (b) ; mais il s'agit d'un autre objet, la variation annuelle | [V, texte], portée [H] |
| Directive, art. 123 : « les origines et les causes des profits et pertes » (« causes and sources »), expliquées par la catégorisation des risques | (b) ; ne vaut que pour les modèles internes | [V, texte], portée [H] |
| Notice, § 61 : l'analyse des écarts « peut renvoyer aux spécificités du groupe de risques homogènes » | (a) ; mais il s'agit de la qualité des données | [V, image], portée [H] |
| Règlement délégué, art. 264, § 3 : validation séparée par groupe de risques homogène | aucune : exigence distincte | [V, image], portée [H] |

**Bilan.** (b) est mieux appuyée. (a) n'est pas exclue. Aucun texte ne tranche. [H]

**Les ventilations par âge, sexe, segment ou année répondent-elles à l'orientation 87 ?**
- **Sous (a)** : oui pour l'écart en nombre de décès, axe par axe. On n'additionne pas les axes entre eux.
- **Sous (b)** : non. Elles alimentent l'analyse. Elles ne remplacent pas la ventilation demandée.
- **Dans les deux cas** : l'analyse des raisons reste à la fonction actuarielle.

| | Effet de (a) | Effet de (b) |
|---|---|---|
| Calculs v1 | aucun changement | aucun changement ; l'outil donne la part « mortalité » en nombre |
| Rapport | pourrait dire que les tableaux ventilent l'écart en nombre | doit dire qu'ils situent l'écart sans l'expliquer |
| Reste à l'entreprise | les raisons | les sources autres que la mortalité, et les raisons |
| Évolution possible | aucune | décomposition exposition, mortalité, montant ; demanderait l'exposition prévue et les montants |

## 5. LS2 : « sinistres prévus » et « sinistres effectivement observés »

### 5.1 Nombre ou montant

**Lecture (a) : nombre.** Décès attendus et décès observés.
**Lecture (b) : charge.** Prestations prévues et prestations observées.

| Indice | Va vers | Statut |
|---|---|---|
| « expected and actual **claims experience** » : la sinistralité, sans la limiter au nombre | fréquence et coût, donc (b) au moins en partie | [V], portée [H] |
| La notice précise quand elle veut l'un ou l'autre : « nombre de sinistres déclarés et leur coût moyen » (§ 140, p. 31, texte), « l'incidence et […] coût des sinistres futurs attendus » (§ 145, p. 32, image), « coût total des sinistres » (§ 32, p. 11, image). Le § 161 ne précise rien | aucune exclue | [V], portée [H] |
| La meilleure estimation porte sur des flux de trésorerie (directive, art. 77, § 2) | (b) | [V, texte], portée [H] |
| Règlement délégué, art. 272, § 4 : comparer les « valeurs observées avec les estimations entrant dans le calcul » ; anglais : « the estimates **underlying** the calculation » | (a) admise : le taux de décès est une telle estimation | [V, image], portée [H] |
| Orientation 24 sexies : analyser les « écarts des résultats par rapport aux hypothèses importantes » ; anglais : « deviations of **realisations** from material assumptions » (consolidée, § 59, p. 10/43) | (a) admise, au niveau de l'hypothèse | [V, texte], portée [H] |
| Directive, art. 105, § 3, a) et b) : le risque de mortalité et celui de longévité portent sur les taux de mortalité | (a) pour un risque biométrique | [V, texte], portée [H] |

### 5.2 Ce qu'il faut pour un risque biométrique [H]

- **Pour juger l'hypothèse de mortalité** : décès observés, exposition, décès attendus. Le nombre suffit pour poser la question du taux.
- **Pour l'écart total de sinistralité** : aussi l'exposition prévue et les montants. L'écart de montant peut différer si la mortalité varie avec le capital assuré.
- **Pour une rente** : le décès n'est pas le sinistre. Le sinistre est l'arrérage versé aux survivants. Moins de décès que prévu donne plus de prestations. « Décès attendus » n'y équivaut jamais à « sinistres prévus ».
- **Unité** : un décès peut donner plusieurs sinistres si la personne a plusieurs contrats. L'unité tête ou contrat doit donc être dite.

### 5.3 Exposition prévue ou observée : une distinction à ajouter [H]

L'outil calcule les attendus sur l'exposition **observée** : il isole ainsi l'écart de mortalité. Une meilleure estimation prévoit les sinistres à partir d'une exposition **projetée**, avec ses rachats et ses échéances.

Exemple (chiffres inventés ; taux 1 %) :

| | Prévu à l'ouverture | Observé |
|---|---|---|
| Exposition | 10 000 | 9 000 |
| Décès | 100 | 95 |
| Prestation moyenne | 50 000 | 40 000 |

- **Ce que l'outil affiche** : 90 décès attendus, 95 observés ; écart **+5** ; O/A = 1,056.
- **Écart au nombre prévu** : 95 − 100 = **−5**. Le signe s'inverse.
- **Écart en montant** : 3 800 000 − 5 000 000 = **−1 200 000**. Il se décompose, dans cet ordre, en −500 000 (exposition), +250 000 (mortalité) et −950 000 (montant).
- L'écart de l'outil est donc **un terme** de l'écart total, pas l'écart total.

### 5.4 Effet de chaque lecture

| | Effet de (a), nombre | Effet de (b), charge |
|---|---|---|
| Calculs v1 | aucun changement | aucun changement |
| M1291 (montants après la v1) | sans objet | tenable : l'obligation pèse sur l'entreprise, non sur l'outil |
| Ce qui manque à l'écart total | l'effet de l'exposition prévue | l'exposition prévue et les montants |
| Rapport | dire « à exposition observée » | dire aussi « en nombre, non en montant » |

## 6. Rapport figé du suivi (#661)

### 6.1 Mention proposée

Elle est vraie sous (a) comme sous (b), pour LS1 et LS2. À afficher quand l'usage déclaré comprend « best estimate ».

> Pour la meilleure estimation, la comparaison avec les données tirées de l'expérience revient à l'entreprise et à sa fonction actuarielle (directive 2009/138/CE, articles 48 et 83 ; règlement délégué (UE) 2015/35, articles 264 et 272 ; orientation 87 de l'EIOPA sur la valorisation des provisions techniques, reprise aux paragraphes 161 et 162, page 36, de la notice de l'ACPR du 17 décembre 2015). Ce document leur fournit des éléments de calcul : un écart en nombre de décès, à exposition observée. Il ne mesure ni l'effet d'une exposition différente de celle qui était prévue, ni l'écart en montant de prestations. Il montre où se situe l'écart, sans en donner les causes. Il ne tient compte ni des données de marché, ni des tendances, et ne formule aucune recommandation.

**Phrase de définition, pour tout usage :**

> Les décès attendus sont obtenus en appliquant la table à l'exposition observée pendant la période de suivi.

**Phrase facultative, à viser par `actuary` :**

> Pour une garantie versée en cas de vie, un nombre de décès inférieur au nombre attendu augmente les prestations.

**Source à joindre** (M1300) : adresse, date de consultation, empreinte du § 1, page 36.

### 6.2 Phrases interdites

| Formulation | Motif |
|---|---|
| « L'écart exigé par l'orientation 87 est calculé » | l'outil n'en donne qu'un terme (§ 5.3) |
| « Écart total entre sinistres prévus et observés », comme libellé de O − A | exposition et montants absents |
| « Sinistres prévus », pour les décès attendus | faux pour une rente ; ambigu ailleurs |
| « Ventilation par sources », pour les tableaux par âge, sexe, segment ou année | suppose LS1 (a) |
| « Cause », « raison » ou « origine » de l'écart, attribuée à un résultat | revient à la fonction actuarielle (§ 161, b) |
| « Aberration provisoire », « écart passager », « écart durable » | jugement du § 161, c |
| « Répond à », « satisfait » ou « conforme à » l'orientation 87 ou la notice | § 159 : la validation va au-delà de la comparaison |
| « Valide les provisions techniques », « valide l'hypothèse » | même motif |
| « La notice impose un suivi annuel » | le rythme vient de l'art. 264, § 1 |
| « Seuil de l'ACPR », « seuil de l'EIOPA » | aucun seuil dans ces textes |
| « Les données de marché ont été prises en compte » | l'outil ne le fait pas (§ 162) |
| « Il convient de modifier l'hypothèse » | recommandation réservée (§ 161, c) |

**Pour le test automatique.** La mention du § 6.1 n'emploie aucune de ces formulations. Elle contient en revanche les mots « causes », « données de marché » et « recommandation », en tournure négative. Le test doit donc chercher les formulations, non les mots isolés, ou s'exécuter hors mention fixe.

## 7. Contenu réglementaire de la note de lecture d'E2.18 (#664)

Texte proposé, hors points d'`actuary` (SMR et O/A, TF 00-02) :

> *Note de lecture (#664), sans changement des calculs.*
> (1) L'écart fourni par le suivi est l'écart entre décès observés et décès attendus sous la table, en nombre, à exposition observée. Ce n'est pas l'écart total entre sinistres prévus et observés de l'orientation 87 : l'effet de l'exposition prévue et les montants n'y figurent pas (montants : après la v1, M1291).
> (2) « Ventilé » se lit : par âge, sexe, segment et année. L'orientation 87 parle de « sources principales », sans les définir. Deux lectures sont possibles : sous-groupes, ou facteurs explicatifs. L'outil ne prétend pas satisfaire la seconde.
> (3) Restent à la fonction actuarielle : l'analyse des raisons (§ 161, b) et les recommandations, si l'écart ne semble pas être une aberration provisoire (§ 161, c). Restent à l'entreprise les données de marché et les tendances (§ 162).
> (4) L'obligation de comparer vient de la directive 2009/138/CE (art. 48, § 1, d), et 83) et du règlement délégué (UE) 2015/35 (art. 264, § 1 et 3, et 272, § 4). L'orientation 87 et la notice en précisent l'exécution.
> (5) Sources : notice ACPR du 17/12/2015, section 6, § 161 et 162, p. 36 ; EIOPA-BoS-14/166 FR, § 1.145 et 1.146, p. 31. Lecture : `docs/recherche/` (la présente note).

**Une note ne suffit pas tout à fait** [H]. La phrase d'E2.18 « il fournit […] l'écart total […] qu'exige l'orientation 87 » reste inexacte. Deux voies pour le mainteneur :
- (i) corriger la phrase dans #664 même ;
- (ii) nommer l'écart dans la note, puis corriger la phrase avec #656, déjà prévue avec #637.

*Avis* : (ii) respecte les décisions prises. Dans ce cas, #656 doit mentionner aussi cette phrase, et pas seulement les articles manquants.

## 8. Corrections à la note du matin

| Endroit | Correction |
|---|---|
| § 0, point 6 | Confirmé. Ajouter que les textes voisins appuient surtout les facteurs explicatifs |
| § 4, « Non relue ce jour » | Lue. § 161, a, b et c : texte exact au § 2.1. Les statuts [D] deviennent [V] |
| § 4, § 161, c | Les recommandations sont **conditionnelles** : « si l'écart ne semble pas être une aberration provisoire » |
| § 4, § 162 | Contenu établi : données de marché et tendances. [I] devient [V] |
| § 4, périodicité et seuil | La notice n'en fixe aucun. [I] devient [V] |
| § 4, version consolidée anglaise | § 166 et 167 confirmés sur le document. [I] devient [V]. Dans la version de 2026 : 197 et 198 |
| § 4, « Notice ACPR du 01/12/2023 » | L'ACPR a plusieurs notices de 2023. Deux sont lues, sans effet ici (§ 3) ; celle sur le modèle interne ne l'est pas |
| § 5.2, art. 264, § 1 | L'énumération omettait (b), (d) et **(g), le niveau des provisions techniques**. Le suivi n'éclaire directement que (e), et en partie (a) |
| § 5.3, 24 sexies, § 16 | « écarts des résultats » se lit « écarts des réalisations » (anglais : « realisations ») |
| § 7, ligne « Grandeurs » | L'écart en nombre s'appuie sur l'art. 272, § 4. L'écart total de l'orientation 87 est plus large |
| § 9, XS1 | Retirer l'orientation 87 de l'origine, ou la qualifier ; l'art. 272, § 4, est l'appui juste |
| § 9, XS21 | Données de marché : [V]. Ajouter « effet de l'exposition prévue » à ce que le document ne couvre pas |
| § 10, LS1 et LS2 | Remplacés par les § 4 et 5 ci-dessus. LS2 omettait l'exposition prévue et le cas des rentes |
| § 11, « Non lus » | Retirer la notice de 2015, les orientations EIOPA consolidées et la notice sur la qualité des données. Le site d'EIOPA répond quand les requêtes sont espacées |

Le reste de la note du matin n'a pas été relu ligne à ligne. Rien de ce qui est lu ici ne contredit ses conclusions 1 à 5.

## 9. Ce que les textes demandent et que l'outil ne fait pas

| Demande | Texte | À qui |
|---|---|---|
| Comparer les **meilleures estimations** elles-mêmes, et pas seulement l'hypothèse | Directive, art. 83, premier alinéa | entreprise |
| Établir l'écart total des sinistres, exposition prévue et montants compris | Orientation 87, a) (§ 161, a) | fonction actuarielle |
| Le ventiler par sources principales et en analyser les raisons | § 161, b) | fonction actuarielle |
| Juger s'il est provisoire, puis recommander | § 161, c) | fonction actuarielle |
| Intégrer données de marché et tendances | § 162 | entreprise |
| Ajuster méthodes ou hypothèses si l'écart est systématique | Directive, art. 83, second alinéa | entreprise |
| Comparer au moins une fois par an, et sur signe d'alerte | Règlement délégué, art. 264, § 1 | entreprise |
| Définir les groupes de risques homogènes ; séparer brut et réassurance | Art. 264, § 3 | entreprise ; l'outil suit les segments déclarés |
| Valider aussi le niveau des provisions et les aspects qualitatifs | Art. 264, § 1, g) ; notice, § 159 | entreprise, fonction actuarielle |
| Évaluer la qualité des meilleures estimations passées et en tirer les enseignements | Art. 272, § 4 | fonction actuarielle |
| Documenter la validation, justifier les changements d'hypothèses, estimer leur effet | Art. 265 | entreprise |
| Rapport écrit au moins annuel | Art. 272, § 8 | fonction actuarielle |

## 10. Sources

Toutes consultées le 30/12/2026.

| Source | Empreinte SHA-256 |
|---|---|
| Notice ACPR du 17/12/2015, 45 p. | § 1 |
| EIOPA-BoS-14/166 FR, 42 p. : `https://www.eiopa.europa.eu/document/download/d362668c-e692-4059-b07f-2660d29a3ba9_fr` | `23db927489d3006ff95a21455c36b112aa3c9e79c2b49c222d682cf98e518a69` |
| Idem EN, 40 p. : `…/d362668c-e692-4059-b07f-2660d29a3ba9_en` | `2281feb2cb047f27b9ebad46644b33a7fa8071c5537f02c7d0c193d4ff5b43bc` |
| Version consolidée EN, 2023, 43 p. : `…/09a8f0a5-663a-405a-9d53-974c4c70b3f4_en` | `594fbc4c5ed57a875899c9360ec890fcda11e142b94dfc8a32c5edefc5f9e485` |
| EIOPA-BoS-14/166rev2 EN, 40 p. : `…/dec39b30-4aa3-4e06-aef8-4d06f7ee548a_en` | `40c7a3292a9535607c2527d05e08e5fcedc8c1f75bf21c03a808597ffbf1e3da` |
| Rapport final de 2014 (consultation 14/036), 95 p. : `…/81b8d9ae-70e0-4da9-b866-fbe0441071ab_en` | `4fe81f374d8c4f5c7ca89d5a2592f896f7ace232304b49381ffc12881b7f6730` |
| Rapport final EIOPA-BoS-26/285, 26 p. : `…/a271f458-db2f-4c41-85d4-1e8cdebfa29a_en` | `98073ac329e0d9074dbf91909b665824366ea7ae71bb72104575cd7c048dca17` |
| Règlement délégué, JO L 12 FR, p. 166 et 170 sur l'image | `bdd6c697f1c73da9e44f68152f3efde0d92f44c3b3b8db66e2ae9b8603d77aac` |
| Idem, consolidation du 14/11/2024, EN (Cellar) | `26b612368f48b5b5869d2aaee8c4850007f6e3b2cb654ad798e1cacd8be7da61` |
| Idem, FR | `111bbd6d52a7b5ad82515b01b00d5ea3520202aaacd06b993b78a22740fec5bb` |
| Directive, consolidation du 17/01/2025, EN (Cellar) | `b4b875d2f17aa5c8744c8606bdcbda5780b683247c73e8abf3780b3681e660ec` |
| Idem, FR | `cbacf9e2ae0c6148b1ddd2e12253dbc4a2d9b44478ccfd3c1ef29b9579bb9a1b` |
| Règlement d'exécution (UE) 2023/894, JO L 120, FR (Cellar) ; modifications ultérieures non recherchées | `48824ffa5932cf8fdf2aa0b87517e155f0756cd3b566fdd7cfdf14b4acedd1f7` |
| Idem, EN | `32618507f2b66c56eeacb5270b1695c05687265e65d61464c7f569553c7fc552` |
| Notice ACPR « qualité des données », version du 08/11/2023, 14 p. : `https://acpr.banque-france.fr/sites/default/files/media/2023/12/01/20231201_notice_qdd_s2.pdf` | `4fa9a891330904ee062fc984d8eea317e490bd67bb6ea1d8e3196e1d31ab5257` |
| Notice ACPR « ratios prudentiels », version du 17/07/2023, 40 p. : `https://acpr.banque-france.fr/system/files/2025-11/20251114_Modalites_calcul_ratios_prudentiels_assurance_soumis_Solvabilite_2.pdf` | `12985e44f51153bea41f418e5279766560589d6cb56105c6e7302314f5fba3e2` |

**Non lus ou non recherchés** : notice ACPR sur le modèle interne ; transposition française des art. 48 et 83 ; document de consultation EIOPA-CP-14/036 (accès refusé) ; orientations sur le système de gouvernance.

**Pièces du dépôt.** M1300 fixe la citation par lien pour la notice. Appliquer la même règle aux documents d'EIOPA reste à confirmer par le mainteneur.

## 11. Complément du 30/12/2026, après l'avis d'`actuary`

> *Conclusions de regulatory-approfondi (IA), mises en forme par la session principale (IA).* Avis examiné : `2026-12-30-suivi-experience-notice-avis-actuary.md`. En cas d'écart avec les § 4 à 8, le présent paragraphe l'emporte.

**Les cinq écarts sont acceptés.**

| Point | Correction de la présente note |
|---|---|
| § 4, lecture « sous-groupes » | la réponse à l'orientation 87 reste partielle : l'écart est à exposition observée [H] |
| § 5.3, « un terme de l'écart total » | ne vaut que pour une prestation due au décès, pas pour une rente en cours |
| § 6.1, mention unique | remplacée par les mentions P, D, B et F de l'avis, B corrigée ci-dessous |
| § 6.1, phrase facultative | retirée : le contre-exemple de l'avis est confirmé par recalcul |
| § 7, voie (i) ou (ii) | corriger la phrase d'E2.18 dans #664 (à accepter par le mainteneur : #664 s'en trouve élargie) |

**Visa des mentions** : P, D et F visées. B visée avec deux corrections :
- références : « directive 2009/138/CE, art. 48, § 1, d), et 83 » ;
- la phrase « Il n'intègre ni données de marché, ni analyse des tendances, et ne formule aucune recommandation » peut être fausse, car la table suivie peut venir de données externes. L'écrire : « Il ne remplace pas l'examen des données de marché et des tendances pertinentes, et ne formule aucune recommandation. »

**Phrase proposée pour E2.18** (#664), à la place de celle du § 7 de l'avis :

> et l'écart entre décès observés et décès attendus sous la table, en nombre, à exposition observée et sur les cellules comparées, global et par sous-groupes ; pour la meilleure estimation, l'écart total entre sinistres prévus et observés, sa ventilation par sources principales, l'analyse des raisons et, si l'écart ne semble pas être une aberration provisoire, les recommandations reviennent à la fonction actuarielle (orientation 87 ; notice ACPR du 17/12/2015, § 161, a à c), et la prise en compte des données de marché et des tendances à l'entreprise (§ 162).

La phrase s'écarte de Q26 (« suivi annuel de certification = backtesting de l'orientation 87 ») : citer Q26 et la décision qui la précise.

**Table pondérée par les montants** : aucun texte lu ne s'oppose à son refus. Nommer l'écart avec E2.18 (« n'importe quelle table »). Le message ne doit pas laisser croire que la comparaison n'est plus due par l'entreprise (règlement délégué, art. 264).

**Point (7) de #664** : écrire « une TF 00-02 **corrigée** n'entre que comme table importée, déclarée non homologuée » (E2.26).

**Transposition française**, à traiter avec #656 [NV] : la recherche désigne R351-14 (art. 83) et R354-6 (art. 48) du Code des assurances. Extraits de recherche seulement : à vérifier sur un extrait DILA avant toute citation.

**Trois expressions à ajouter aux 23 de l'avis** : elles refusent les sept phrases fautives qui passaient, et ne frappent aucune des 13 mentions testées. Suite du script `formulations.R` (`2026-12-30-suivi-experience-notice-scripts-actuary.md`), dont elle emploie `hit()`, `RET` et `L` ; locale UTF-8 :

```r
N<-list(
N1="\\b(?:exigée?s?|imposée?s?|prescrite?s?|requise?s?|fixée?s?) par (?:la notice|l'orientation|l'acpr|l'eiopa)\\b",
N2="\\b(?:vaut|valent|tient lieu de|tiennent lieu de) (?:validation|rapport)\\b|\\bvalidation (?:de l'hypothèse|des hypothèses|de la table|des provisions|de la meilleure estimation)\\b",
N3="\\bobligations? (?:annuelles? )?(?:de (?:suivi|comparaison) )?(?:est |sont )?(?:remplies?|satisfaites?|respectées?)\\b")
B2<-"Ce document leur fournit des éléments de calcul. Il ne remplace pas l'examen des données de marché et des tendances pertinentes, et ne formule aucune recommandation."
x<-c("Suivi exigé par la notice ACPR.","Comparaison prescrite par l'orientation 87.","Ce suivi est imposé par l'EIOPA.","Ce document tient lieu de validation des provisions techniques.","Validation de l'hypothèse de mortalité : satisfaite.","Ce document vaut rapport de la fonction actuarielle.","L'obligation annuelle de comparaison est remplie.")
for(s in x) cat(names(N)[sapply(N,hit,x=s)],"|",s,"\n")
cat("mentions frappees :",sum(sapply(N,function(p) hit(p,c(RET,B2)))),"sur",length(RET)+1,"\n")
cat("B2 frappee par la liste :",sum(sapply(L,function(l) hit(l[2],B2))),"\n")

```
