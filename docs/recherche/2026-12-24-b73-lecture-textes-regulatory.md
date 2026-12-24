# Table pondérée par les montants, mentions de limite et article 29 : lecture des textes (B73, étape (0′))

> *Rapport de l'agent `regulatory-approfondi` (IA), 24 décembre 2026, pour #632, #633 et #628 (plan : `docs/feuille-de-route.md`, § 1.76). Lecture seule, commencée sur `eb10c2a`. Les textes d'`actuary-approfondi` relus ici sont ceux du commit `31dd28c` (`docs/recherche/2026-12-24-b73-specification-actuary.md`, § 7.5 et § 9). Les intervalles ne sont pas traités.*

Statuts : **[V]** vérifié sur la source, **[I]** incertain, **[NT]** non trouvé.

L'avis antérieur de `regulatory` (commentaire 7967853980) se trouve sur la **PR #624**, non sur #623 [V].

## 0. Conclusions

1. **Certification et rentes.** Aucun texte lu n'interdit ni n'autorise expressément une table pondérée par les montants. A132-18 admet deux lectures (§ 1.2). L'outil se comporte de la même façon sous les deux s'il restitue la pondération, sans verdict. La règle des rentes ne distingue pas selon la pondération.
2. **Textes.** C3 est conforme. L'art. 29 est inchangé depuis 2015, y compris dans la consolidation du 30 janvier 2027. La mention 1 est conforme. La mention « table du moment » d'`actuary` demande deux compléments, et la mention « table pondérée » une phrase et une retouche.
3. **Portée.** F7 est conforme et je ne maintiens **aucun désaccord**. En revanche, le **motif** de F7 tiré d'E3.8 est faux : il reprend une lecture que le mainteneur a écartée (M1038).

## 1. Question 1 : certification et règle des rentes

### 1.1 Ce que disent les textes

| Source | Passage | Portée pour la pondération | Statut |
|---|---|---|---|
| A132-18, 2°, b) (JO n° 301 du 29/12/2015, texte 35, p. 5) | « Tables établies ou non par sexe par l'entreprise d'assurance et certifiées par un actuaire indépendant de cette entreprise » | Muet | [V], image |
| A132-18, sixième alinéa (même page) | « établies d'après des données d'expérience de l'entreprise d'assurance, ou des données d'expérience démographiquement équivalentes » | Fixe l'origine des données, non l'estimateur | [V], image |
| A132-18, neuvième alinéa (même page) | « le tarif déterminé en utilisant les tables mentionnées au b ne peut être inférieur à celui qui résulterait de l'utilisation des tables appropriées mentionnées au a » | Compare deux tarifs. Vise toute table du b), sans distinguer sa construction | [V], image |
| A132-19 (même page) | « taux de mortalité annuel à un âge donné » | Vocabulaire seul (décalages d'âge) | [V], image |
| A223-8 (mutualité) et A932-3-11 (sécurité sociale) | Même structure ; plancher sur « les tarifs et les provisions techniques » | Muets | [V], extraits DILA versés |
| Règlement ANC 2015-11, art. 142-3 et 142-4 (recueil 2025, folio 18) | Tables « en vigueur à l'époque de l'application du tarif » ; tables « appropriées » | Muet | [V], couche texte |
| Arrêté du 01/08/2006, art. 2 (JO n° 197 du 26/08/2006, texte 11) | Désigne TGF05 et TGH05 par le sexe des assurés | Ne dit pas si ces tables sont pondérées | [V], couche texte ; pondération [NT] |
| Lignes directrices (LD) 2006, chap. 1, I et note 2, p. 5/40 | « analyses de mortalité en montants », « études où chaque observation est pondérée par le montant assuré » | **Connaissent la pratique** et la placent dans le travail du certificateur | [V], image |
| LD, chap. 1, II.1, p. 5/40 | « Le niveau de mortalité sera en général différent selon que l'on affecte à chaque contrat le montant total assuré ou le montant net de réassurance. Dans ce dernier cas, un changement du programme de réassurance peut rendre la table de mortalité d'expérience caduque. » | **Appui le plus proche** : suppose une table d'expérience établie en montants | [V], image |
| LD, chap. 1, II et V, p. 5 et 7/40 | Fichier « représentatif du portefeuille pour lequel la table de mortalité sera utilisée » ; le montant assuré est parmi les critères « les plus éprouvés » ; le certificateur contrôle « l'assiette d'application » | La répartition des montants fait partie de ce qu'il apprécie (ma lecture) | [V], texte |
| LD, chap. 4, III.2.b, p. 39/40 | Le ratio O/A en nombres est conseillé « systématiquement » ; en montants, il « peut aussi être intéressant » et est « souvent sensiblement plus variable » | Le ratio en montants ne remplace pas le ratio en nombres | [V], texte |
| Commission d'agrément 2015, p. 17 | « vérifier les hypothèses de travail et les modalités utilisées » ; « définir précisément les conditions d'application et de validité des éléments certifiés » | L'appréciation revient au certificateur | [V], texte |

Les Lignes directrices sont une recommandation insérée dans les règles professionnelles. Elles n'ont pas la force d'A132-18.

### 1.2 Deux lectures d'A132-18, sans choix

- **P1, littérale.** Le b) et le sixième alinéa n'exigent que l'origine des données et la certification. Une table pondérée établie sur le portefeuille y répond. Son adéquation aux contrats relève du certificateur. Appui : LD, chap. 1, II.1.
- **P2, plus exigeante.** « Démographiquement équivalentes » et « taux de mortalité annuel » visent la mortalité de personnes. Une moyenne pondérée par les montants n'en est pas une par elle-même. Elle ne serait certifiable qu'accompagnée d'une justification, par exemple un rapprochement avec la table par têtes.

**Effet sur l'outil : aucun.** Il ne certifie pas et ne rend pas de verdict. Il dit la pondération et restitue à côté les taux et le SMR non pondérés, ce qui sert P2. La mention du § 1.4 convient aux deux lectures.

### 1.3 Règle des rentes (E2.17)

- Le neuvième alinéa vise « les tables mentionnées au b » sans distinction. Une table pondérée **certifiée** est donc soumise au même plancher. La comparaison d'E2.17 est restituée de la même façon, sans verdict.
- La seule question ouverte est en amont : la table est-elle « mentionnée au b » (P1 ou P2) ?
- Aucun texte lu ne dit si TGF05 et TGH05 sont pondérées [NT]. Un écart peut donc tenir en partie à la pondération : c'est à dire au lecteur. Le sens attendu de cet écart relève d'`actuary`.

### 1.4 Textes conformes

**(a) Mention `table_ponderee`** : texte d'`actuary` (§ 7.5), avec une retouche et une phrase ajoutée.

- *Retouche.* « elle ne se transpose ni […] ni […] ni […] » énonce une impossibilité. Pour le best estimate, le règlement délégué, art. 22, § 1, a), demande que l'entreprise soit « en mesure d'expliquer et de justifier » son hypothèse ; il n'interdit pas la transposition. J'écrirais « sans justification ». Le fond reste à `actuary`.

> Table pondérée par les montants (table/ponderation), et non par têtes : les taux rapportent les montants des décès aux montants exposés. Montant déclaré : nature *[valeur]*, date de mesure « *[valeur]* », montant *[brut ou net]* de réassurance. La table dépend de la répartition des montants entre les assurés du portefeuille observé : elle ne se transpose pas, sans justification, à une autre définition du montant, à un portefeuille dont les montants sont répartis autrement, ni à un calcul en nombre de têtes. Le moteur ne vérifie pas la définition déclarée.

- *Phrase à joindre, pour la certification* (clé proposée : `table_ponderee_certification`) :

> Les articles A132-18 du Code des assurances, A223-8 du code de la mutualité et A932-3-11 du code de la sécurité sociale, qui demandent qu'une table d'expérience soit établie d'après des données d'expérience et certifiée par un actuaire indépendant agréé, ne disent rien d'une pondération par les montants : l'outil ne conclut pas sur ce point. Pour une table certifiée, il revient au certificateur d'apprécier cette pondération et de définir les conditions d'application et de validité de la table. Les Lignes directrices mortalité de l'Institut des actuaires (2006, chap. 1, II.1) signalent que, pour des montants nets de réassurance, « un changement du programme de réassurance peut rendre la table de mortalité d'expérience caduque ».

La dernière phrase est conditionnelle par sa rédaction. Aucune branche de code n'est nécessaire.

**(b) Étape `comparaison`** : mention si la table finale est pondérée et si une comparaison est de nature rente viagère (clé proposée : `comparaison_table_ponderee`).

> Table d'expérience pondérée par les montants (table/ponderation) : la règle des rentes viagères (A132-18, neuvième alinéa, du Code des assurances ; A223-8 du code de la mutualité ; A932-3-11 du code de la sécurité sociale) ne distingue pas selon la pondération de la table certifiée ; la comparaison est restituée comme pour une table non pondérée, sans verdict. Les textes qui désignent les tables homologuées ne disent pas si elles sont pondérées : un écart peut tenir en partie à la pondération, ce que l'outil ne mesure pas.

## 2. Question 2 : relectures

### 2.1 Article 29 du règlement délégué (UE) 2015/35

Titre : « Évolutions futures attendues de l'environnement extérieur ». Article sans paragraphe numéroté :

> « Le calcul de la meilleure estimation tient compte des évolutions futures attendues susceptibles d'avoir une incidence importante sur les entrées et sorties de trésorerie nécessaires pour régler les engagements d'assurance et de réassurance sur toute leur durée de vie. À cette fin, les évolutions futures comprennent les évolutions démographiques, légales, médicales, technologiques, sociales, environnementales et économiques, y compris l'inflation telle que visée à l'article 78, point 2), de la directive 2009/138/CE. »

| Version | Constat | Source | Statut |
|---|---|---|---|
| JO L 12 du 17.1.2015, p. L 12/35 | Texte ci-dessus | Cellar, SHA-256 `bdd6c697…77aac`, identique au dépôt | [V], image |
| Consolidation du **14/11/2024** (02015R0035-20241114), applicable au 24/12/2026 | Identique au JO (comparaison par script) | `http://publications.europa.eu/resource/celex/02015R0035-20241114`, SHA-256 `111bbd6d52a7b5ad82515b01b00d5ea3520202aaacd06b993b78a22740fec5bb` | [V] |
| Consolidation du **30/01/2027** (02015R0035-20270130), après le règlement délégué (UE) 2026/269, applicable à partir du 30 janvier 2027 | Art. 29 inchangé | `https://publications.europa.eu/resource/celex/02015R0035-20270130`, SHA-256 `09ed8907a2a97cde8070600bfa28d4dfda271135f062d21d84ef70db39565241` | [V] |

- La liste des consolidations servie par le Cellar ne contient rien entre ces deux dernières dates [V].
- Les art. 19, 22, 30, 34 et 35 sont aussi identiques entre ces deux consolidations [V]. Cela lève une réserve de l'avis du 22/12/2026.
- Une consolidation n'a pas d'effet juridique, elle le dit elle-même. La citation se fait donc sur le JO.

**Deux lectures, déjà décrites (T1, T2), non tranchées.** T1 : l'hypothèse biométrique porte elle-même l'évolution importante. T2 : l'obligation pèse sur le calcul, et la tendance peut être ajoutée hors de la table.

**Orientation 25 révisée de l'EIOPA : lue** [V]. C'est le document déjà cité en E3.8 (SHA-256 `d898bcba…9936f0`), § 21 :

> « Les entreprises d'assurance et de réassurance devraient tenir compte de la durée des passifs lorsqu'elles évaluent si une méthode négligeant les changements futurs attendus des facteurs de risques biométriques est proportionnée, notamment pour évaluer l'erreur introduite dans le résultat par la méthode. »

Le fond est celui du § 74 de la notice ACPR du 17/12/2015 [V], qui écrit « duration ». Une table du moment reste donc admissible, sous évaluation de proportionnalité par l'entreprise. Le point « orientation 25 révisée […] à fournir » du § 1.76 peut être levé.

**Texte proposé pour E2.23** (étape (7)), après « art. 22, § 1 (…) » :

> art. 29 (le calcul de la meilleure estimation tient compte des évolutions futures attendues, démographiques et médicales comprises, susceptibles d'avoir une incidence importante) et art. 30, d) (incertitude sur ces évolutions), inchangés dans les consolidations du 14/11/2024 et du 30/01/2027

### 2.2 Complément C3 : conforme

Les deux passages sont exacts, et la citation est au mot près (LD, p. 5/40, image) [V]. L'affirmation « L'outil ne fait ni ce contrôle ni cette correction » concorde avec le code : aucune occurrence de ces notions sur les montants dans `R/` (recherche par mots) [V]. J'ajoute la phrase sur le montant brut ou net et la finalité de la correction, utiles dès qu'une table finale existe. Texte pour `sec:ponderation-montants`, après « Définition déclarée du montant » :

> Les Lignes directrices (chap. 1, I, p. 5/40) demandent, pour une période d'observation relativement longue, de contrôler dans les analyses en montants l'évolution du taux d'intérêt technique et de l'inflation et, si nécessaire, de corriger les données pour en éliminer l'effet sur les estimations. Elles notent aussi (chap. 1, II.1, p. 5/40) que le niveau de mortalité « sera en général différent » selon que l'on retient le montant total assuré ou le montant net de réassurance, et qu'avec des montants nets un changement du programme de réassurance « peut rendre la table de mortalité d'expérience caduque ». L'outil ne fait ni ce contrôle ni cette correction : ils reviennent à l'utilisateur.

### 2.3 Mention 1 : exclusion des têtes à plusieurs segments

**Texte d'`actuary` (`exclusion_segments_multiples`) : conforme sans modification.**

- Règlement délégué, art. 19, § 1, b) : « aucune donnée pertinente n'est exclue de ce calcul sans justification » [V]. Sous la lecture exigeante J2 (exclusion injustifiable quand une voie sans exclusion existe), l'avertissement nomme le biais et renvoie à cette voie.
- LD, chap. 1, IV, p. 6/40 : le rapport de nettoyage « indique la proportion de polices éliminées et précise pour quelles raisons elles n'ont pas été conservées » [V]. Les quatre nombres y répondent.
- Je ne recommande pas d'y ajouter une phrase sur l'entreprise ou le certificateur : M259 l'a écartée pour la mention voisine d'`importance_exclusions`. L'art. 19 se cite dans la documentation.
- *Facultatif* : nommer la voie dans l'avertissement, car le CSV circule sans la documentation. « Voie sans cette exclusion : former avant l'outil un identifiant de tête par couple tête et segment (documentation, section de l'unité d'observation). »
- **Export** : `avertissements` figure dans `CHAMPS_FICHE_EXPORT` (`R/rapport.R`, l. 4226 et suivantes) [V, lu]. La forme retenue par F7 porte donc la mention au rapport **et** au CSV, ce que demande #628.
- **À tester** : `unite_segment_incoherent` n'a pas de condition sur l'état de départ (`R/donnees.R`, l. 514) [V, lu]. Le code doit vérifier lui-même qu'il s'agit d'une transition de la personne.

**Complément du refus (`orientation_refus`) : conforme.** Il nomme la voie sans biais.

### 2.4 Mention 2 : table du moment

Le texte d'`actuary` est juste, avec deux compléments demandés.

- **Marge.** « ne comporte aucune évolution future » peut être faux quand une marge est déclarée. Le facteur est libre (toute valeur strictement positive) et sa provenance est un texte que l'outil n'interprète pas (`R/fermeture.R`, motifs `marge_facteur_invalide` et `marge_provenance_absente`) [V, lu]. Un abattement peut donc représenter une baisse future.
- **Art. 29.** « si l'usage la demande » ne dit pas quel usage. #628 veut des mentions rédigées selon la lecture la plus exigeante. Il faut nommer la meilleure estimation.

Le premier texte d'`actuary` (commentaire 7967853606, § 2.8 : « Son emploi pour des engagements futurs **demande** une hypothèse d'évolution ») ne doit pas être repris. Il va au-delà des textes, qui visent les évolutions d'« incidence importante » et admettent une méthode qui les néglige si elle est proportionnée.

Passage cité des LD, exact (chap. 1, I, p. 4/40) [V] : « Dans tous les cas, il conviendra de vérifier qu'il n'y a pas d'évolution sensible de la mortalité sur la période retenue. »

**Texte conforme** (`table_du_moment`) :

> Table du moment : elle décrit la mortalité de la période d'observation déclarée (fiche/plan/periode) et ne comporte aucune évolution future de la mortalité, hors ce qu'une marge déclarée (table/marge) représenterait. L'outil suppose la mortalité stable sur cette période et ne le teste pas ; les Lignes directrices mortalité de l'Institut des actuaires (2006, chap. 1, I) demandent de vérifier « qu'il n'y a pas d'évolution sensible de la mortalité sur la période retenue ». Un découpage par année (paramètre par_annee de l'étape exposition) donne des taux et, à l'étape validation, un rapport observé / attendu par année, qui aident à cette vérification sans la remplacer. Quand la table sert au calcul d'une meilleure estimation, ce calcul « tient compte des évolutions futures attendues susceptibles d'avoir une incidence importante sur les entrées et sorties de trésorerie nécessaires pour régler les engagements d'assurance et de réassurance sur toute leur durée de vie » (règlement délégué (UE) 2015/35, article 29) : la table seule n'y répond pas. L'appréciation de ces évolutions et leur prise en compte incombent à l'utilisateur de la table.

« La table seule n'y répond pas » vaut sous T1 et sous T2 : l'évolution manque dans la table, quel que soit l'endroit où on l'ajoute. La phrase sur le découpage par année est d'`actuary` ; je ne l'ai pas vérifiée par exécution.

## 3. Question 3 : portée de la mention 2

**F7 est conforme, et je retire la condition d'usage de mon avis antérieur.**

- La mention énonce un fait, vrai pour tout usage. Aucun texte ne s'y oppose.
- Un usage peut n'être « non déclaré » (E3.8). Une mention liée à l'usage manquerait alors, justement quand le lecteur en a le plus besoin.
- La vérification demandée par les LD vaut « dans tous les cas », donc aussi pour la tarification.
- Le cas propre au best estimate est traité par la phrase « Quand la table sert… », sans drapeau.

**La clause d'E3.8 est respectée.** Selon la note de lecture du 16/12/2026 (M1038), « aucune mention pour les autres usages » se lit « aucune mention **L111-7** pour les autres usages » (lecture P1 de cette note). La mention 2 n'est pas concernée. Elle est dans la section « Table finale », non dans « Validité et usage déclarés », que la pratique du projet réserve à L111-7.

**Écart à corriger au plan (mineur, `architect`, étape (0″)).** F7 écarte la mention liée à l'usage au motif « E3.8 : "aucune mention pour les autres usages" ». C'est la lecture P3, **écartée par M1038**. Le précédent `zone_fermee_best_estimate` montre qu'une mention liée à l'usage est permise. La décision de F7 tient, mais son motif doit être remplacé :

> mention 2 liée à l'usage déclaré (écartée : le fait énoncé vaut pour tout usage, et la mention manquerait quand l'usage est « non déclaré » ; E3.8 ne l'interdirait pas, M1038)

## 4. Matrice de conformité

| Élément | Emplacement | Verdict |
|---|---|---|
| Table pondérée au regard d'A132-18, 2°, b) | `table_ponderee` + `table_ponderee_certification` | **interprétation** (P1, P2) ; outil neutre sous les deux |
| Règle des rentes sur table pondérée | étape `comparaison`, E2.17 | **conforme** avec la mention du § 1.4 (b) |
| Texte `table_ponderee` d'`actuary` | spécification, § 7.5 | **conforme** après retouche « sans justification » |
| C3 | documentation, `sec:ponderation-montants` | **conforme**, complété |
| Art. 29 | E2.23 | **conforme** au JO ; à ajouter à E2.23 |
| Mention 1 et refus | avertissement de `donnees` | **conforme** |
| Mention 2, texte d'`actuary` | `mentions_table_finale()` | **à compléter** (marge, art. 29) |
| Mention 2, portée F7 | § 1.76 | **conforme** |
| Motif de F7 tiré d'E3.8 | § 1.76 | **écart mineur** (contredit M1038) |
| Citations des LD dans #633 | corps de l'issue | **conformes** |

Aucune issue `bug` proposée : tout se règle dans le périmètre de B73.

## 5. Pièces et accès

- **Lues dans le dépôt** : `docs/sources/jo_2015-12-29_n301_texte35.pdf` (p. 5, image) ; `jo_2017-09-06_n208_texte8.pdf` (p. 2) ; `jo_2024-11-22_n276_texte17.pdf` (p. 1) ; `jo_2006-08-26_n197_texte11.pdf` (art. 2) ; extraits DILA d'A223-8 et A932-3-11.
- **Téléchargées le 24/12/2026** :
  - empreintes identiques à celles déjà consignées : LD 2006 (`70ba7463…`), Commission d'agrément 2015 (`8e663a99…`), JO L 12 (`bdd6c697…`), notice ACPR 2015 (`cdc88bca…`), orientations EIOPA (`d898bcba…`), recueil ANC 2025 (`0d7fb3c8…`) ;
  - nouvelles : les deux consolidations (§ 2.1) et le règlement délégué (UE) 2026/269 (SHA-256 `446982c686db9fbd46de401156505473ae03ca4d98b00a50ae6c8400385aff61`).
- **Version d'A132-18** : lue au JO de 2015, avec l'insertion de 2017 au premier alinéa (sans effet ici). L'arrêté de 2024 crée A132-18-1 sans modifier A132-18 [V]. Aucune des 49 livraisons quotidiennes LEGI du 08/11 au 23/12/2026 ne contient A132-18, A132-18-1, A132-19, A223-8 ni A932-3-11 (contrôle par script) [V]. La version consolidée elle-même n'a pas été relue : Légifrance répond HTTP 403, et le téléchargement de l'archive complète a été interrompu [I].
- **Notice ACPR du 01/12/2023** (modalités de calcul des ratios) : non lue. L'hôte `gcaf.banque-france.fr` est refusé par le réseau de la session ; je n'ai pas essayé ailleurs. On ignore si elle modifie la notice de 2015 [I].
- **Recherche web** (deux requêtes) sur une table certifiée pondérée par les montants : aucune source trouvée [NT]. Absence non démontrée.

## Retour

- **Statut** : `revue requise`, pour la seule question ci-dessous. Les trois questions ont une réponse.
- **Résultat** : matrice du § 4. Textes à employer aux § 1.4, 2.1, 2.2 et 2.4 ; mention 1 et refus inchangés.
- **Preuves** :
  - *vérifiées sur les sources* : toutes les citations, au statut indiqué ;
  - *vérifiées par lecture du code, non par exécution* : export des avertissements, facteur de marge libre, condition de `unite_segment_incoherent` ;
  - *lectures de ma part* : P1 et P2, et l'idée que la répartition des montants relève de l'assiette d'application.
- **Informations manquantes** : notice ACPR du 01/12/2023 ; version consolidée d'A132-18 ; pondération éventuelle de TGF05 et TGH05.
- **Critères déclenchés (§ 4 du routage)** : un texte à deux lectures (A132-18, P1 et P2) ; contradiction entre le motif de F7 et M1038. Aucun désaccord de fond avec `actuary` ni avec un ADR.
- **Prochaine action recommandée** : verser cet avis ; `actuary` vise les retouches des § 1.4 et 2.4 ; `architect` corrige le motif de F7 à (0″) et place les deux clés nouvelles.

### Question qui exige le mainteneur (au point P)

**Q-R1. Faut-il que l'outil prenne parti sur la certification d'une table pondérée par les montants ?** Le Code des assurances n'en parle pas. On peut comprendre qu'elle est admise si elle vient des données de l'entreprise, ou qu'elle demande une justification de plus parce qu'elle décrit une moyenne en euros et non la mortalité des personnes.
- **(a) Recommandé** : ne pas prendre parti. Le rapport dit que les textes sont muets et que l'appréciation revient au certificateur. Rien ne change dans les calculs.
- (b) Retenir une des deux lectures et l'écrire. Le rapport serait plus affirmatif, sans texte pour l'appuyer.

### Pour information, sans décision bloquante

Pour lever le dernier point non lu, déposer la notice ACPR du 01/12/2023 ou autoriser l'hôte `gcaf.banque-france.fr`. Le code peut avancer sans elle.
