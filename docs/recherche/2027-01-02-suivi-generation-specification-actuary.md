# Spécification complémentaire de #663, entre (3a) et (3b) — `actuary`, 02/01/2027

> *Rédigé par l'agent `actuary-approfondi` (IA), consigné par la session principale le 02/01/2027 sans changement de fond ; les fichiers de mesure cités sont hors dépôt.* *Le § 6 et le visa de `regulatory-approfondi` (`2027-01-02-suivi-generation-visa-regulatory.md`) remplacent les textes du § 2 qu'ils nomment.*


**En bref**
- L'étape (3a) est bonne sur le fond. Le motif codé est le bon.
- Aucun texte commun n'a besoin de changer : tout passe sous l'axe de génération. R37 et R38 restent inchangées.
- **Un constat à traiter avant ou dans (3b)** : sous une table de génération, la plupart des cellules restituées sont vides, et le rapport figé grossit beaucoup (§ 4 bis).
- Trois points du § 3 ne sont pas fixés par l'ADR 0029.

Mesures : code de (3a) réinstallé à part, R de la session, un cœur partagé. Dossier : un dossier de travail hors dépôt. Table unique de génération et filtre du § 4 bis : essayés sur des copies modifiées (`src2`, `src3`), jamais dans le clone.

## 1. Motif : `generation_hors_table` (le code est juste)

**Règle** : l'année de naissance est jugée d'abord, l'âge ensuite, à l'intérieur de cette année de naissance.

- **Définition unique.** `age_hors_table` veut dire : « la table a des valeurs pour cette année de naissance, mais pas à cet âge ». Avec l'ordre inverse, il prendrait un second sens (« cet âge n'existe nulle part »), et le classement d'une cellule dépendrait des autres générations.
- **L'ADR ne dit pas le contraire.** Les deux motifs y sont au même rang 2 : c'est une liste, non un ordre. L'avis du 30/12/2026 (C6) écrit « clé, génération ou âge sans valeur ».
- **Portée presque nulle.** Aucun total ne change. TGH05, TGF05 et la table unique 2024 couvrent toutes les générations 1900 à 2005 et les âges 0 à 119 : il faut une génération hors de 1900-2005 **et** 120 ans ou plus.
- Vérifié : tête née en 1900, 121 ans, table de la seule génération 1950 → `generation_hors_table` ; têtes nées en 1950, 66 à 69 ans, table à partir de 70 ans → `age_hors_table`.

À porter dans l'annotation de l'ADR 0029 (point 7.3).

## 2. Textes, sous l'axe de génération seulement

**Condition** : `suivi/parametres/axe_table` vaut `generation`. Les dix textes passent les 33 expressions proscrites (niveau 2). Ils restent à viser par `regulatory-approfondi`, comme le prévoit le plan.

### 2.1 Module `validation`

**(a) Hypothèse des tests** : remplace `HYPOTHESE_TESTS_SUIVI`. Le texte actuel devient **faux** sous l'axe : la table distingue la génération, et les tests la réunissent. `HYPOTHESE_SEXES_REUNIS_SUIVI` s'ajoute toujours à la suite si la table ne distingue pas les sexes, sans changement.
> Hypothèse testée : pour chaque âge, et pour chaque sexe si la table les distingue, toutes années et toutes années de naissance réunies, le nombre de décès observés suit une loi de Poisson dont la moyenne est le nombre de décès attendus sous la table testée, somme des décès attendus de chaque année de naissance ; les nombres des différentes cellules testées sont indépendants, l'exposition et la table sont tenues pour fixes. Dans les statuts des tests, « modalité que la table distingue » désigne un sexe, non une année de naissance.

La dernière phrase évite de réécrire `GRANDEURS_TESTS_SUIVI`.

**(b) Statut `ages`** (remplace)
> descriptif : exposition, décès observés, décès attendus, écart et rapport, par âge, et par sexe si la table les distingue, sur les cellules comparées, toutes années et toutes années de naissance réunies

**(c) Statut `tests`** (remplace)
> tests sur le cumul des années et des années de naissance, cellules comparées de la table testée ; statut de chaque grandeur dans la colonne statut. L'erreur de Monte-Carlo ne mesure que l'effet du nombre fini de réplications, non l'aléa des décès

**(d) Définition des attendus** : phrase ajoutée à `DEFINITION_ATTENDUS_SUIVI`, après une espace
> Sous cette table de génération, le taux q est lu à l'âge et à l'année de naissance de la cellule, sans déduction ; l'année de naissance est l'année civile de la date de naissance.

### 2.2 Module `rapport` : cinq mentions nouvelles

**`table_generation`**, section `table_suivie`, après `table_reference` et le statut de la table
> Table de génération : ses taux dépendent de l'âge et de l'année de naissance. Ils sont lus à l'âge atteint au dernier anniversaire et à l'année civile de la date de naissance. Si la table n'a pas de valeur pour ce couple, la cellule n'est pas comparée : aucun taux n'est repris d'un autre âge ou d'une autre année de naissance. Si ces taux viennent d'une projection, ni les intervalles ni les tests ne mesurent l'incertitude de cette projection.

**`exposition_generation`**, section `etape_exposition`. Nécessaire : le rapport y montre la segmentation « sexe, generation », alors que le plan dit « sexe ».
> Table de génération : le suivi ajoute l'année de naissance (generation) aux clés de segmentation de cette étape. Elle ne figure donc pas dans la segmentation du plan.

**`non_compares_generation`**, section `non_compares`, juste après `non_compares_lecture`
> Table de génération : une cellule réunit un âge, une année de naissance et, si l'exposition est découpée par année, une année civile. generation_hors_table : la table n'a de valeur à aucun âge pour cette année de naissance (et pour ce sexe, si elle les distingue). age_hors_table : elle en a pour cette année de naissance, mais pas à cet âge. Les cellules sont plus fines que sous une table du moment ; le motif evenement_sans_exposition peut donc y compter plus de décès. Il naît quand un décès survient le jour même où la personne entre dans une cellule (anniversaire, premier jour d'observation, 1er janvier si l'exposition est découpée par année) et que la cellule n'a aucune autre exposition.

**`tests_generation`**, section `tests`, après les mentions d'état, si des tests sont produits
> Table de génération : les tests réunissent, à chaque âge, toutes les années de naissance. Des écarts de sens opposés entre années de naissance, au même âge, peuvent s'y compenser : ces tests ne les montrent pas. Ni test, ni intervalle, ni ligne de résultat n'est produit par année de naissance ; les décès observés et attendus de chaque cellule sont dans suivi/resultat/cellules.

**`ages_generation`**, section `tests`, après les mentions `ages_*`, même sans test
> Table par âge, sous une table de génération : une ligne réunit toutes les années de naissance observées à cet âge. Ses décès attendus divisés par son exposition donnent une moyenne, pondérée par l'exposition, des forces de mortalité de ces années de naissance, et non le taux de l'une d'elles.

### 2.3 Une mention pour deux tables, quel que soit l'axe

**`table_par_sexe`**, section `table_suivie`, si `suivi/parametres/cle` a deux valeurs
> Deux tables suivies, une par sexe (suivi/parametres/cle) : chaque sexe est comparé à la table donnée pour lui. Les lignes qui réunissent les sexes, dont le total, additionnent les décès attendus des deux tables. La marge, le recouvrement et la période de construction déclarés au plan valent pour les deux.

### 2.4 Textes examinés et laissés sous toutes les tables

| Texte | Pourquoi |
|---|---|
| `tests_produite` | « toutes années réunies » reste vrai ; complété par (a), affichée juste avant, et par `tests_generation` |
| `non_compares_lecture` | reste vrai ; précisé par `non_compares_generation` |
| `HYPOTHESE_SEXES_REUNIS_SUIVI`, `table_sans_sexe`, `lignes_sens`, `suivi_table_unique_par_sexe` | vrais aussi pour la table unique 2024 |
| `table_reference`, `table_embarquee`, `table_importee`, `marge_*`, `recouvrement_*`, `structure_*`, `plafond_*`, `non_produit`, `rejeu_*`, titres | vrais ; rien à ajouter |
| autres statuts, avertissements | vrais ; `suivi_ages_non_compares` cite déjà le motif |

Aucun texte du suivi ne renvoie à une section « ci-dessus » ou « ci-dessous » : le nouvel ordre (M1327) n'en rend aucun faux.

## 3. Fond de (3b)

### 3.1 Une table par sexe

**Fixé** (ADR 0029, 2.1, 3.1 à 3.3) : vecteur de clés nommé `H`, `F` ; forme interne de clé `sexe` ; `avant_marge` de même forme que `cle` ; une seule valeur de `marge`.

**À admettre**
- Exactement deux noms, `H` et `F`. L'ordre n'a aucun effet sur les résultats ; le plan canonique les range.
- Les deux axes : deux tables de génération, ou deux tables du moment.
- **Des âges et des générations différents entre les deux tables.** C'est le cas de TGH05 et de TGF05 (7 815 et 7 986 lignes ; dernier âge 112 à 119 contre 116 à 119). Exiger l'égalité les refuserait.

**À refuser** (codes existants seulement)

| Cas | Code | Message proposé |
|---|---|---|
| un seul nom | `cle_table_invalide` | Plan de suivi : « suivi/table/cle » doit donner une table pour chaque sexe (H et F). Si une seule table est suivie, donner sa clé, chaîne unique sans nom. |
| `avant_marge` d'une autre forme que `cle` | `cle_table_invalide` | Plan de suivi : « suivi/table/avant_marge » doit avoir la même forme que « suivi/table/cle » : une clé, ou une clé par sexe ; character(0) si une table avant marge n'est pas connue. |
| la table donnée pour H ne porte pas H (F seule, ou « ensemble ») | `table_modalite_absente` | Suivi d'expérience : la table de clé « … », donnée pour le sexe « H », ne porte pas cette modalité (modalités lues : …). L'appariement se fait sur la clé exacte, sans déduction. |
| la table donnée pour H porte aussi une autre modalité | `table_sexes_ambigus` | Suivi d'expérience : la table de clé « … », donnée pour le sexe « H », porte aussi … : ces valeurs ne seraient pas lues. Donner une table d'un seul sexe, ou la clé de la table à deux sexes, sans nom. |
| un axe différent entre les deux | `table_generation_non_admise` | Suivi d'expérience : la table de clé « … » est une table de génération et celle de clé « … » ne l'est pas ; les deux tables d'un suivi par sexe doivent avoir le même axe. |
| `cle` et `avant_marge` identiques pour les deux sexes | `marge_incoherente` | texte actuel, avec les deux clés |

- `table_par_sexe_non_produite` disparaît. `table_generation_non_admise` ne sert plus qu'au cas mixte.
- **Point technique** : `etats_cellules_suivi()` et l'avertissement de marge citent **une** clé ; `cle` devient un vecteur. Citer celle du sexe concerné, ou les deux.

### 3.2 Table unique 2024 et toute table « ensemble » de génération

- **À admettre** sans condition nouvelle, avec ou sans sexe dans la segmentation.
- **« Ensemble, puis par sexe » est déjà l'ordre de `lignes`** : aucune ligne nouvelle.
- Les trois protections existantes fonctionnent sous l'axe (vérifié sur le prototype) : avertissement `suivi_table_unique_par_sexe` ; lignes par sexe rendues mais non comptées au plafond (14) ; tests par âge, sexes réunis, avec la seconde phrase d'hypothèse.

**Ce que les tests et le rapport doivent dire, et disent** : par sexe, 1 n'est pas la valeur attendue ; le total dépend de la répartition. Ordre de grandeur si la mortalité était celle de TGH05 et de TGF05 (calcul sur les expositions de quatre portefeuilles simulés) :

| Part d'hommes dans les têtes simulées | Rapport attendu, total | Hommes | Femmes |
|---|---|---|---|
| 30 % | 0,893 | 1,17 | 0,78 |
| 50 % | 0,968 | 1,17 | 0,78 |
| 60 % | 1,006 | 1,17 | 0,78 |
| 70 % | 1,043 | 1,17 | 0,78 |

Sur le jeu à 30 %, les trois p valent 0,007, 0,036 et 0,04 (un seul jeu) : la mention sur la répartition est nécessaire. Ces chiffres ne vont pas dans le rapport.

- Les taux égaux à 1 de la table unique (116 à 119 ans, générations 1900 à 1940) restent comptés `taux_table_egal_un` : rien à changer.

### 3.3 Table avant marge

- **Par sexe** : chaque table avant marge se compare à la table suivie **du même sexe** (mêmes modalité, générations et âges), sinon `avant_marge_discordante`.
- **Marge sur un seul sexe** : admettre la même clé des deux côtés pour l'autre sexe. L'avertissement ne cite que la table modifiée.
- **Table unique** : les contrôles de (3a) suffisent ; les tests portent sur la table avant marge, sexes réunis.

### 3.4 Ce que ni l'ADR ni l'issue ne fixent

1. **Appliquer à un sexe la table de l'autre** (TGF05 aux hommes, par exemple). Je propose le refus en v1 ; voie restante : table importée, déclarée sous le sexe voulu ou « ensemble ». `regulatory` doit dire si un texte rend cet usage courant.
2. **Une seule période de construction déclarée pour deux tables** : non traité ; la mention `table_par_sexe` le dit.
3. **Le champ d'emploi légal de la table unique 2024** (A132-18-1) n'est pas rappelé au rapport. À `regulatory` de dire si une mention s'impose.

### 3.5 Critères d'acceptation pour (3b)

- Suivi sous `c(H = "tgh", F = "tgf")` et suivi sous une table réunie des deux sexes : `suivi/resultat` `identical()`.
- Chaque refus du § 3.1 avec son test ; marge sur un seul sexe ; table unique avec et sans sexe dans la segmentation.
- Mentions présentes sous l'axe, **absentes** ailleurs ; R1 à R38 inchangées.
- Nouvel ordre des sections, sommaire concordant.

## 4. `evenement_sans_exposition` : acceptable

**Mécanisme vérifié.** Un décès le jour d'ouverture d'une cellule n'y apporte aucune exposition. Si personne d'autre n'y est exposé, il n'a pas d'attendu. La génération n'ouvre aucune cellule de plus pour une même tête ; elle réduit le nombre de têtes qui partagent la cellule.

**Mesures** (portefeuilles simulés, 10 ans, 40 à 90 ans à l'entrée, exposition par année)

| Têtes | Jeux | Décès | Sous TGH05/TGF05 | Même jeu, table du moment |
|---|---|---|---|---|
| 300 | 60 | 1 779 | 1 | 0 |
| 1 000 | 60 | 6 056 | 5 (0,083 %) | 3 |
| 5 000 | 40 | 20 133 | 4 (0,020 %) | 2 |
| 50 000 | 6 | 30 209 | 0 | 0 |
| 300 000 | 1 | 30 068 | 0 | 0 |

- Les cinq décès du cas à 1 000 têtes sont tous expliqués : 93 à 98 ans, un 1er janvier ou le jour de l'anniversaire.
- **Borne de fait** : 39 décès sur 6 056 (0,64 %) tombent un jour d'ouverture. L'effet resterait de cet ordre même si chaque tête était seule dans sa cellule.
- **Comparaison avec l'aléa** : 0,083 % sur 6 056 décès, pour un écart type relatif de 1,3 %. Pour les 2 décès sur 1,12 million du codeur : 0,0002 % contre 0,09 %.
- **Sens** : le rapport baisse, très peu. `non_compares_lecture` le dit déjà.

**Verdict** : acceptable, sans correction. Ne pas réunir ces cellules ni leur prêter un attendu. Le rapport le dit par `non_compares_generation`. Le nombre « 2 » reste hors du rapport.

## 4 bis. Constat non demandé : cellules vides

L'en-tête de `cellules_generation_suivi()` dit éviter une grille dense « dont presque toutes les cellules seraient vides ». C'est vrai à moitié : la table d'exposition garde, pour chaque couple (génération, âge), **toutes les années**.

| Jeu de 100 000 têtes | Cellules | Dont exposées |
|---|---|---|
| 3 ans | 1 836 | 918 |
| 30 ans (1995-2024) | 130 140 | 8 396 |

Le rapport figé écrit toutes les cellules. Autre jeu, 30 ans (1997-2026), deux sexes, sans autre segment :

| | Cellules | Rapport | Suivi |
|---|---|---|---|
| (3a) | 129 210 | 37,4 Mo | 4,6 s |
| lignes sans exposition ni décès retirées | 8 337 | 16,1 Mo | 3,4 s |

- Le reste de `suivi` est `identical()` dans les deux cas.
- Avec 10 segments sur 30 ans, le codeur relève 1 152 180 cellules : le rapport serait bien plus lourd (non mesuré).
- **Proposition** : retirer ces lignes dans `cellules_generation_suivi()` (une ligne de code), avant que R39 ne fige la forme.
- Les 16 Mo restants viennent sans doute surtout de la table de l'étape `exposition`, elle aussi écrite en entier (non vérifié) : à trancher séparément.
- **Gravité : mineur pour les valeurs, à traiter pour l'usage.**

## 5. R39 : plan de référence proposé

**Objet** : portefeuille mixte sous TGH05 et TGF05 embarquées, une table par sexe.

| Élément | Valeur |
|---|---|
| Identifiant, nature | `R39`, `suivi`, `construction_suivie = NULL` |
| Entrée | nouvelle, `suivi_generation_reference` |
| Têtes | 100 000, mode `uniforme`, 50 % d'hommes, 20 à 75 ans à l'entrée, origine 01/01/2005, rachat 5 % |
| Loi vraie des décès | coupe 2026 de TGH05 et de TGF05 : q à l'âge x lu à la génération min(2026 − x, 2005) ; dernière valeur (112 ans H, 116 ans F) répétée jusqu'à 120 ans ; facteurs 1 ; table calculée depuis les tables embarquées |
| Période, délai | `PERIODE_SUIVI_REFERENCE` (2025 à 2027), 0 |
| Exclusions, segmentation, exposition | comme R37 ; `sexe` ; `dernier_anniversaire`, `par_annee = TRUE` |
| Table | `cle = c(H = "tgh", F = "tgf")`, `sans_marge`, `avant_marge = character(0)` |
| Recouvrement, niveau, tranches, B | `aucun` ; 0,95 ; 20, 50, 70 ; 999 |
| Déclarations | vides, comme R37 |
| Graines | jeu **22 960 000** ; tests **22 960 001** |

**Pourquoi cette loi.** Le simulateur refuse une table de génération comme loi vraie. Avec les observations de R37, le rapport vaut 1,88 et les p de X² et des suites sont à leur minimum (0,001) : la référence protégerait mal les tests. Avec la loi de Gompertz-Makeham réduite (facteurs 0,5 et 0,35), deux p sur trois restent à 0,001.

**Essai sous la loi proposée** (graines 22 999 300 et 22 999 301, hors de R39)
- 1 002 décès observés, 1 002,0 attendus ; femmes 1,010, hommes 0,993.
- p : X² 0,94, signes 0,81, suites 0,76.
- 1 827 cellules dont 913 exposées ; 155 lignes par âge.
- 8 cellules `generation_hors_table` (nés en 2006 et 2007), 115,5 années d'exposition, aucun décès.
- Rapport : 0,68 Mo. Un jeu voisin de même taille se calcule en 1,5 s environ.

**Non couvert par R39, laissé aux tests unitaires** : `age_hors_table`, table unique, marge, décès non comparés. Je n'ai pas tiré le jeu de la graine 22 960 000 : ses valeurs restent inconnues avant le visa.

---

## Retour

**Statut** : `complet` pour 1, 2, 4 et 5 ; `revue requise` pour les points 1 et 3 du § 3.4, et pour le § 4 bis.

**Résultat** : (3a) validée sur le fond, avec une réserve mineure (§ 4 bis). (3b) peut être codée ; les points ouverts ne bloquent que le cas « table de l'autre sexe ».

**Preuves**
- *Vérifié* : plages des trois tables (`tables.R`) ; motif du § 1 et mécanisme du § 4 (`m6.R`) ; tableau du § 4 (`m3.R`) ; essais de R39 et table unique (`m1.R`, `m2.R`, `m4.R`) ; cellules vides et poids du rapport (`m2.R`, `m8_2.R`, `m8_3.R`) ; expressions proscrites (`txt.R`, `textes.txt`) ; textes du rapport relus sur un document rendu (`m5.R`).
- *Constat de simulation, petit effectif* : 60 jeux de 10 000 têtes, loi proche de la table ; rejets à 5 % : 3, 2 et 3 sur 60 ; intervalle couvrant 1 dans 98 % des jeux (`m7.R`). Cohérent avec le niveau annoncé, sans l'établir.
- *Dérivé* : une somme de lois de Poisson sur les générations reste une loi de Poisson ; l'hypothèse (a) est donc juste si la table est vraie dans chaque cellule.
- *Rapporté, non refait* : 2 décès sur 1,12 million, et 1 152 180 cellules avec 10 segments (`cout30.txt` du codeur). J'attribue ces 2 décès au mécanisme du § 4 par analogie.
- *Non vérifié* : refus et messages du § 3.1, non prototypés.
- *Graines de mes essais* : 22 999 001 à 22 999 701 et, sur R37, 22 710 800. La graine 22 960 001 a servi de graine de tests à `m1.R`, `m3.R` et `m6.R`, sur d'autres jeux que celui de R39.

**Informations manquantes** : lecture réglementaire sur l'emploi de TGF05 pour les hommes, et sur une mention du champ de la table unique 2024.

**Décisions non résolues**
- Refus de la table de l'autre sexe ; mention du champ légal : `regulatory`, puis le mainteneur si un texte l'exige.
- Retrait des cellules vides : `architect` (annotation du point 4.4), de préférence avant R39.
- Visa de R39, avec sa loi vraie : mainteneur.

**Critères déclenchés** : aucun désaccord avec l'ADR 0029 ; précisions à annoter aux points 3.2, 4.3, 7.3 et 7.4. Aucun changement de résultat sur R1 à R38.

**Prochaine action recommandée** : ajouter le retrait des cellules vides à (3a) ou en tête de (3b) ; faire viser les dix textes et les points 1 et 3 du § 3.4 par `regulatory-approfondi` ; lancer (3b) avec les § 2, 3 et 5.

## 6. Compléments, après le visa de `regulatory`

- **Textes corrigés par `regulatory`** : `table_par_sexe`, `tests_generation` et `exposition_generation_structure` exacts. `cellules_generation`, seconde phrase à retoucher, une ligne sans exposition ni décès pouvant porter une sortie concurrente (4 cas sur 20 petits jeux simulés) :
  > Les autres lignes de la table d'exposition n'ajoutent rien à l'exposition ni aux décès de ce document ; leur nombre n'entre que dans la dimension de cette table et dans etapes/exposition/diagnostics/cellules.
- **Table d'un seul sexe appliquée à tous** (TGF05, par exemple) : la déclarer « ensemble », non sous H et F. Sous H et F, l'outil tiendrait 1 pour la valeur attendue du rapport de chaque sexe et testerait une hypothèse fausse par construction, sans le dire. Phrase à joindre au refus `table_modalite_absente` :
  > Pour appliquer cette table à tous les assurés, la faire entrer par table_reference(), de statut « importee », sous un autre nom et sous la seule modalité « ensemble », et donner sa clé sans nom de sexe.
- **Phrase pour la documentation** :
  > Une table d'un seul sexe appliquée à tous les assurés se déclare sous la modalité « ensemble », non sous H et F : sous H et F, l'outil tiendrait 1 pour la valeur attendue du rapport de chaque sexe. Sous « ensemble », le rapport global et les tests dépendent de la répartition entre sexes, et peuvent s'écarter de ce qui est attendu sans que la mortalité ait changé. Pour comparer la table au sexe qu'elle décrit, faire un second suivi, sur les seules observations de ce sexe, sous la table d'origine.
- **« En général »** à ajouter dans `table_sans_sexe` (« 1 n'est en général pas la valeur attendue de leur rapport ») et dans l'avertissement `suivi_table_unique_par_sexe` (« par sexe, 1 n'est en général pas la valeur attendue du rapport »). Sans effet sur R1 à R38.

## 7. Annotation du 02/01/2027, après lecture du code de (3b)

- **Correction du § 4 bis** : « le reste de `suivi` est `identical()` dans les deux cas » n'est vrai que si chaque année de la période est exposée. Retirer les cellules vides en tête de `cellules_generation_suivi()` fait disparaître de `lignes` une année sans aucune observation (essai : 21 lignes au lieu de 24, l'année 2016 absente au lieu de l'état `aucune_cellule_comparee`). Le retrait se fait donc **après tous les calculs**.
- **Empreinte d'une table** : la phrase de `R/rapport.R` sur les tables synthétiques (« âge, sexe, année si présente ») omet la génération. Laissée telle quelle dans #663 ; aucune référence ne la porte.
