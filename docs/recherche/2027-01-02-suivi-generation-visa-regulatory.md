# Visa réglementaire de #663, étape (3b) (`regulatory-approfondi`, 02/01/2027, lecture seule)

> *Rédigé par l'agent `regulatory-approfondi` (IA), consigné par la session principale le 02/01/2027 sans changement de fond ; les fichiers de mesure cités sont hors dépôt.*


## Conclusions

1. **Textes** : aucun des douze ne contredit un texte réglementaire ni ne promet une conformité. Huit sont visés sans changement, un avec une retouche conseillée. Trois sont à corriger : `table_par_sexe` et les deux mentions de l'architecte, dont une phrase est fausse, mesure à l'appui.
2. **Table de l'autre sexe** : l'usage est prévu par un texte en vigueur, et l'ANC nomme expressément TGF05 pour tous. Aucun texte lu n'oblige l'outil à le produire : le refus en v1 est acceptable, à deux conditions. Le message doit dire que c'est une limite de l'outil, et l'écart à E2.18 doit être nommé.
3. **Table unique 2024** : aucun texte n'exige d'en rappeler le champ au rapport. Je le recommande ; texte au § 3.

## 1. Visa des textes

Aucun texte réglementaire ne fixe le contenu de ce document (notes des 30 et 31/12/2026, non refaites). Le visa porte donc sur l'exactitude et l'absence de promesse.

| Texte | Verdict |
|---|---|
| (a) hypothèse, (b) `ages`, (c) `tests` | **visés** |
| (d) définition des attendus ; `table_generation` | **visés**, voir la note |
| `exposition_generation`, `non_compares_generation`, `ages_generation` | **visés** |
| `tests_generation` | **visé**, retouche conseillée : « de chaque cellule **comparée** ». Une cellule non comparée n'a pas d'attendus. |
| `table_par_sexe` | **à corriger** |
| `exposition_generation_structure` | **à corriger** |
| `cellules_generation` | **à corriger** |

**Note sur la génération.** Les annexes impriment des années en tête de colonne, sans dire « génération » ni « année de naissance ». Pour la table unique, c'est une interprétation consignée dans son fichier de provenance. Les textes décrivent la règle de lecture de l'outil, sans l'attribuer au JO : rien à changer.

### `table_par_sexe`
A132-18, 2°, b), admet des tables « établies ou non par sexe » et certifiées. Deux tables peuvent donc avoir deux certifications, alors que le plan n'a qu'un champ de date et un d'échéance.

> Deux tables suivies, une par sexe (suivi/parametres/cle) : chaque sexe est comparé à la table donnée pour lui. Les lignes qui réunissent les sexes, dont le total, additionnent les décès attendus des deux tables. La marge, le recouvrement, la période de construction et les dates de certification et d'échéance ne se déclarent qu'une fois, pour les deux tables ; si elles diffèrent sur l'un de ces points, ce document ne le montre pas.

### `exposition_generation_structure`
« La plupart des lignes […] sont vides » est faux sur une période courte (*mesuré*, 20 000 têtes, copie de l'architecte) :

| Période | Lignes vides |
|---|---|
| 1 an | 0 sur 298 |
| 2 ans | 297 sur 890 |
| 3 ans (durée de R39) | 885 sur 1 770, soit la moitié |
| 5 ans | 2 913 sur 4 370 |
| 5 ans, `par_annee = FALSE` | 0 sur 874 |

Le rapport écrit aussi « volume croissant avec la base » à côté de ce chemin. Ce n'est pas la raison ici, d'où l'incise « quelle que soit la taille de la base ».

> Table de génération : l'exposition est découpée par année de naissance, et etapes/exposition/resultat/exposition peut porter beaucoup de lignes sans exposition ni décès, d'autant plus que la période est longue. Cette table est donc citée en structure seule (chemin, type et dimension), quelle que soit la taille de la base ; ses valeurs, dont les colonnes exposition_jours et sorties_concurrentes, restent dans l'objet. L'exposition centrale et les décès de chaque cellule qui a une exposition ou un décès sont dans suivi/resultat/cellules.

### `cellules_generation`
« Les autres n'entrent dans aucun nombre de ce document » est faux. Sur 5 ans, le rapport écrit deux fois 4 370 (dimension de la table et `etapes/exposition/diagnostics/cellules`), pour 1 457 cellules restituées.

> Table de génération : seules figurent ici les cellules qui ont une exposition ou un décès. Les autres lignes de la table d'exposition n'ajoutent rien à l'exposition ni aux décès de ce document ; elles ne sont comptées que dans la dimension de cette table et dans etapes/exposition/diagnostics/cellules.

Ces deux mentions dépendent de l'accord du mainteneur sur (b) et (c). E3.6 reste tenue.

**Expressions proscrites** : 33 essayées, aucune frappe sur les dix textes d'`actuary`, ni sur mes six textes (les trois ci-dessus, `tests_generation` retouché, le message du § 2 et la mention du § 3).

## 2. Suivre un sexe sous la table de l'autre (§ 3.4, point 1)

### Ce que disent les textes

| Point | Source | Statut |
|---|---|---|
| Avec les tables homologuées, « dès lors qu'est retenue une table unique pour tous les assurés, celle-ci correspond à la table appropriée conduisant au tarif le plus prudent » | A132-18, septième alinéa (JO n° 301 du 29/12/2015, texte 35, p. 5 de l'extrait versé) | vérifié, image |
| Même règle ; la seconde écrit « la table **par sexe** appropriée » | A223-8 (mutualité) et A932-3-11 (sécurité sociale), extraits DILA versés | vérifié, texte |
| Différences de primes et de prestations selon le sexe interdites ; dérogation pour les seuls contrats et adhésions conclus au plus tard le 20/12/2012, reconductions tacites comprises | L111-7, I et II bis, extrait DILA versé | vérifié, texte |
| Table la plus prudente : « c'est-à-dire la table de mortalité féminine (TGF) – ce qui induirait une diminution immédiate des rentes à liquider des hommes » | Avis ANC n° 2024-05 du 22/10/2024, p. 1 ; empreinte égale à celle consignée au fichier de provenance de la table unique | vérifié, image ; **avis, non texte réglementaire** |
| Provisions calculées selon « les TGH et TGF » (avis, sur l'art. 142-4) | même avis, p. 1 | vérifié |
| TGF05 « concernant les assurés de sexe féminin », TGH05 « de sexe masculin » | arrêté du 1er août 2006, art. 2 (JO n° 197 du 26/08/2006, texte 11) ; il vise A335-1, abrogé, cité à titre historique | vérifié, texte |

**Usage.** Pour le tarif de rentes sans distinction de sexe établi sur les tables homologuées, appliquer TGF05 aux hommes est la règle selon l'ANC. Exception : les contrats de l'article L. 911-1, où la table unique 2024 est aussi permise. « Courant » en pratique reste *incertain* : je n'ai vu que des extraits de presse.

**Mesure**, prudence des facteurs de rente (6 720 couples âge-génération, 20 à 110 ans)
- Rente viagère, taux de 0, 1 et 2 % : TGF05 n'est jamais au-dessous de TGH05.
- Rente temporaire à 1 % : TGF05 est au-dessous de TGH05 dans 1 154 couples sur 5 ans, 1 120 sur 10 ans et 1 034 sur 20 ans, tous entre 20 et 62 ans.

**Deux lectures du septième alinéa**, sans choix de ma part
- **(a)** La table se choisit une fois pour les rentes : TGF05 (avis ANC).
- **(b)** Elle se juge tarif par tarif : pour certaines rentes temporaires, ce serait TGH05, appliquée alors aux femmes.

Dans les deux, un sexe relève de la table de l'autre : la conclusion n'en dépend pas.

### Le refus en v1 est-il acceptable ?
**Oui, sous conditions.** Aucun texte lu n'impose de suivre une table homologuée pour son seul usage tarifaire. Si TGF05 sert d'hypothèse de meilleure estimation pour des hommes, la comparaison reste due par l'entreprise (directive 2009/138/CE, art. 83 ; règlement délégué (UE) 2015/35, art. 264). Un refus de l'outil ne l'en dispense pas, ce qu'E2.18 dit déjà.

1. **Corriger le message.** Celui proposé ne parle pas d'interdiction, mais ne dit ni que la limite vient de l'outil, ni quelle voie suivre :
   > Suivi d'expérience : la table de clé « … », donnée pour le sexe « H », ne porte pas cette modalité (modalités lues : …). L'appariement se fait sur la clé exacte, sans déduction : vérifier que les clés de H et de F ne sont pas inversées. Cette version de l'outil ne suit pas un sexe sous une table embarquée établie pour l'autre ; c'est une limite de l'outil, et non une règle de droit. Pour le faire, passer ces taux dans une table importée (table_reference(), statut importee), dont la colonne sexe porte la modalité voulue. Une table qui ne distingue pas les sexes se donne par sa seule clé, sans nom.
2. **Nommer l'écart** à « n'importe quelle table » dans E2.18, point (4), et dans l'encadré « Écart nommé à E2.18 ». Phrase proposée : « Une table embarquée établie pour un sexe ne peut être suivie pour l'autre ; cet usage, prévu pour les tarifs (A132-18, septième alinéa), passe par une table importée, que le rapport ne présente pas comme homologuée. » Accord du mainteneur requis.

**La voie « table importée » marche** (essai, 20 000 têtes, valeurs de TGF05 pour tous). Les rapports sont identiques, le décompte des intervalles non.

| Modalité déclarée | Global | F | H | Intervalles non comptés |
|---|---|---|---|---|
| H et F | 1,298 | 1,023 | 1,616 | 0 sur 21 |
| « ensemble » | 1,298 | 1,023 | 1,616 | 14 sur 21 |

- Sous « ensemble », l'avertissement dit que 1 n'est pas la valeur attendue par sexe. C'est inexact pour les femmes sous TGF05.
- Sous H et F, aucun texte ne dit que 1 n'est pas la valeur attendue pour les hommes.
- **Question pour `actuary`** : quelle modalité conseiller, et que dire au lecteur ?

**Autre solution, pour le mainteneur** : admettre le cas avec un avertissement. C'est ce que fait déjà l'étape de comparaison de `construire_table()` (mention `comparaison_sexe_rente_viagere_2006`). Plus fidèle à E2.18, mais plus long à coder.

## 3. Champ de la table unique 2024 (§ 3.4, point 3)

**Aucun texte lu n'exige ce rappel.** A132-18-1 ne vise que « les tarifs ». **Je le recommande** : sous cette table, le rapport actuel n'écrit que son nom et « embarquee », cite A132-18 et jamais A132-18-1 ni L. 911-1 (*mesuré*). Un lecteur peut la croire homologuée, ou d'emploi général.

Mention `table_unique_2024`, section `table_suivie`, après `table_embarquee`, pour la seule table embarquée de règle propre `table_unique` :

> Table unique pour tous les assurés, annexée à l'article A132-18-1 du Code des assurances (arrêté du 18 novembre 2024, JO n° 276 du 22 novembre 2024, texte 17). Selon cet article, les tarifs des contrats conclus dans les conditions prévues à l'article L. 911-1 du code de la sécurité sociale peuvent être établis d'après cette table ; les articles A223-8-1 du code de la mutualité et A932-3-12 du code de la sécurité sociale y renvoient pour les tarifs des mêmes contrats. Aucun article de cet arrêté n'emploie le mot « homologation » ni ne traite du suivi d'expérience. L'outil ne vérifie pas que le portefeuille suivi relève de ces contrats.

- **Appui** : `docs/sources/jo_2024-11-22_n276_texte17.pdf`, p. 1, art. 1er, 1°, art. 2 et 3 (vérifié, image) ; art. 4, p. 2 (couche texte). Le mot « homologuées » n'apparaît que dans la notice.
- **Deux lectures du champ** : (i) le dispositif vise tous les contrats « conclus dans les conditions prévues à l'article L. 911-1 » ; (ii) la notice parle des seuls contrats « de retraite collective ». La mention suit la lettre du dispositif, déjà retenue par le mainteneur (M486).
- **Pour `coder`** : la fiche du suivi ne porte pas la règle propre de la table. Elle se reconnaît par `regle_comparaison_table()` ou par le champ `source`. R37 et R38 ne sont pas touchées, si la mention reste conditionnelle.

## 4. Matrice de conformité

| Élément | Texte | Verdict |
|---|---|---|
| Douze textes | aucun contenu prescrit | huit **conformes**, un conforme avec retouche conseillée, trois à corriger pour exactitude |
| Refus de la table de l'autre sexe | A132-18, septième alinéa | **pas d'écart à un texte** ; **écart à E2.18** à nommer |
| Message de ce refus | idem | **à corriger** |
| Sens du septième alinéa (rentes temporaires) | idem | **interprétation**, deux lectures |
| Table importée non présentée comme homologuée | E2.26 | **conforme** |
| Champ de la table unique | A132-18-1, A223-8-1, A932-3-12 | rappel **non exigé**, recommandé |

Aucune issue à créer : tout tient dans #663.

## Retour

**Statut** : `complet` sur les trois questions ; `revue requise` pour les décisions ci-dessous.

**Résultat** : (3b) peut être codée avec les textes corrigés des § 1 et 2. La mention du § 3 s'y ajoute si le mainteneur l'accepte.

**Preuves**
- *Vérifié* : les sources du tableau du § 2 et la pièce du § 3 ; les mesures et essais des § 1 à 3 ; les expressions proscrites.
- *Repris, non relu ce jour* : directive, art. 83 ; règlement délégué, art. 264 ; silence des textes sur le contenu du rapport (notes des 30 et 31/12/2026) ; M486.
- *Interprétation* : portée de l'avis de l'ANC sur le septième alinéa.
- *Non vérifié* : version consolidée de A132-18 et de A132-18-1 au 02/01/2027 (Légifrance répond 403). *[02/01/2027, plus tard : réserve levée. Lue dans la base LEGI de la DILA (archive du 08/11/2026 et ses mises à jour jusqu'au 01/01/2027) : septième alinéa de A132-18 identique au JO de 2015 (LEGIARTI000035514715) ; A132-18-1, LEGIARTI000050653202.]*
- Scripts : un dossier de travail hors dépôt (`m2.R` à `m5.R`, `p.R`, `t.txt`). Dépôt non modifié.

**Informations manquantes** : deux réponses ministérielles (Assemblée nationale, 15e législature, questions 14295 et 41093) traitent peut-être de TGF05 pour tous. L'hôte est refusé par le réseau de la session ; je ne les ai pas lues et ne les cite pas comme appui.

**Décisions non résolues**
- *Mainteneur* : refus en v1 avec écart nommé dans E2.18 (acceptable, je le recommande), ou admission avec avertissement ; mention `table_unique_2024` ; accord déjà demandé par `architect` sur (b) et (c).
- *`actuary`* : modalité à conseiller (§ 2) ; relecture des trois textes corrigés.

**Critères déclenchés** : deux lectures d'un texte (septième alinéa de A132-18, sans effet sur (3b)). Pas de désaccord avec l'ADR 0029 ni avec `actuary`. Les deux textes d'`architect` sont corrigés sur mesure.

**Prochaine action recommandée** : poser les questions au mainteneur, faire relire les textes corrigés par `actuary`, puis lancer (3b).
