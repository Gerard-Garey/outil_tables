# Suivi d'expérience (E2.18) : spécification amont de `claude/suivi-experience`

> *Rédigé par l'agent actuary-approfondi (IA), le 30 décembre 2026, étape (2) de B77 (M1280). Lecture seule. Code mesuré : `7abee2f`, extrait par `git archive`, R 4.3.3. La forme du point d'entrée et de l'objet relève de l'ADR à venir ; les noms de codes et de grandeurs sont indicatifs.*

Exigences XS et lectures LS : `docs/recherche/2026-12-30-suivi-experience-textes-regulatory.md`.

**Statuts** : **[V]** vérifié (code lu, ou commande exécutée, § 12) ; **[D]** dérivation donnée ici ; **[R]** rapporté du dépôt, non refait ; **[H]** hypothèse ; **[LS1]** dépend de la notice ACPR du 17/12/2015, non relue : ne pas figer.

**Notations** : O décès observés, A décès attendus sous la table, E exposition centrale, par cellule ou par somme de cellules. H0 : dans chaque cellule, O ~ Poisson(A), cellules indépendantes, table tenue pour vraie.

> *Annotation du 31/12/2026 (session, à la demande d'actuary, avis cité ci-dessous, § 6.3)* : pour le **X²**, le « niveau garanti » du § 3 et le statut « asymptotique sous le modèle de survie » des § 4.1 et 4.2 ne valent qu'à exposition tenue pour fixe. Sur des portefeuilles individuels, il rejette trop souvent une table vraie quand des cellules ont très peu de décès attendus : `2026-12-31-suivi-experience-khi2-niveau-reel-actuary.md`, #667, M1316. Signes, suites et intervalles : inchangés.

## 0. Conclusions

1. **Le calcul central existe déjà.** `construire_table()`, avec une table fixée et la relation `independante`, rend O, A, O − A, O/A et leurs intervalles exacts. Il manque surtout l'exposition par sous-groupe, les tables de génération, le décompte de ce qui n'est pas comparé, l'identité de la table suivie et le rapport dédié.
2. **Le résultat principal est le rapport O/A avec son intervalle exact.** Cet intervalle reste valable quand la table porte une marge, et quand l'écart varie d'un âge à l'autre.
3. **Les tests des signes et des suites ne doivent être lus que par leur p de Monte-Carlo.** Avec la loi « une chance sur deux », le test des signes rejette une table juste dans 63 % des cas avec 50 décès, et dans 99,6 % des cas si les cellules sont détaillées par année.
4. **Suivre les mêmes têtes sur une période postérieure à la construction est admis.** Ce qui fausse les tests, c'est de compter deux fois les mêmes décès.
5. **La table suivie est elle-même incertaine, et les tests n'en tiennent pas compte.** Si le suivi compte autant de décès que la construction, un test à 5 % rejette une table correctement construite dans 14 à 16 % des cas.
6. **Aucun seuil, aucun verdict.**

## 1. Ce que le moteur fait aujourd'hui [V]

Jeu simulé de 20 000 têtes, 2020-2024, comparé à sa loi vraie (script s1).

| Point | Constat |
|---|---|
| O, A, écart, O/A, intervalle, global et par segment, tranche et année | rendus |
| Exposition dans `sous_groupes` | absente |
| Année × segment ; sexe seul quand un segment est aussi déclaré | absents |
| Table de génération (TGH05, TGF05, table unique 2024) | refusée |
| Table dont q = 1 à un âge exposé | refusée (`taux_table_egal_un`) |
| Plage d'âges plus large que la table | refusée (`plage_ages_hors_table`) |
| Détail par année | les tests portent sur 680 cellules au lieu de 140 : le cumul par âge n'est pas testé |
| Même table vraie : signes, p « une chance sur deux » / p de Monte-Carlo | 0,00025 / 0,23 |
| Suites, p exacte conditionnelle / p de Monte-Carlo | 0,033 / 0,093 |

**Écart avec E2.18** : « n'importe quelle table (construite, homologuée, certifiée) » n'est pas tenu.
- Les tables de génération sont refusées par la validation.
- TF 00-02 est refusée au catalogue. Elle ne peut entrer que comme table importée, déclarée non homologuée. Le rapport de suivi doit le dire.

## 2. Grandeurs à restituer

### 2.1 Définitions
- A = somme de E·μ, avec μ = −ln(1 − q). C'est la définition de `attendus_cellules()`.
- Écart O − A et rapport O/A. Le SMR **est** ce rapport : un seul nom dans les sorties, « rapport O/A (SMR) ».
- Intervalle du rapport : [quantile Gamma(α/2 ; O) / A ; quantile Gamma(1 − α/2 ; O + 1) / A], borne basse nulle si O = 0. Même formule que `smr_poisson()`, recoupée par `poisson.test()` [V, s9].
- Intervalle de l'écart : bornes du rapport × A, moins A.
- Le niveau est déclaré, sans valeur par défaut.

### 2.2 Ce que mesure l'intervalle [D]
Si la vraie mortalité vaut θ_c fois la table dans chaque cellule c, O suit une loi de Poisson de moyenne Σ θ_c A_c. L'intervalle porte donc sur la **moyenne des θ_c pondérée par les attendus**. Il ne suppose ni un écart uniforme, ni une table sans marge.

**Ordre de grandeur** (O = A, niveau 95 %, calcul exact, s3)

| Décès observés | Intervalle du rapport |
|---|---|
| 10 | 0,48 à 1,84 |
| 50 | 0,74 à 1,32 |
| 100 | 0,81 à 1,22 |
| 400 | 0,90 à 1,10 |
| 1 000 | 0,94 à 1,06 |

### 2.3 Ordre et ventilations (XS1 à XS5)

| Ordre | Regroupement | v1 |
|---|---|---|
| 1 | Global, toutes têtes, cumul | requis |
| 2 | Global, par année | requis |
| 3 | Tranches d'âges, cumul | requis |
| 4 | Sexe | requis |
| 5 | Segment déclaré, qui peut être le groupe de risques homogène (XS3) | requis |
| 6 | Année × sexe, année × segment, segment × tranche | requis |
| 7 | État de l'âge dans la table (§ 5) | requis si la table le porte |
| 8 | Durée écoulée depuis l'adhésion | reporté, signalé « non produit » |

- **Chaque ligne** porte E, O, A, l'écart, le rapport, l'intervalle, le nombre de cellules et un état.
- **Années** : années civiles. Une année incomplète est signalée. Le cumul est la somme des années.
- **Structure (XS9)** : part de E et de A par âge, sexe et segment. La comparaison à la structure de construction n'est faite que si la table vient d'un objet `construction`.
- **Statistiques demandées par le certificateur (XS4)** : liste déclarée en texte libre, reportée telle quelle. L'outil ne l'interprète pas ; le rapport dit ce qu'il produit et ce qu'il ne produit pas.
- **Usage déclaré (XS20)** : il change les mentions, jamais les calculs.

## 3. Statistiques de `R/validation.R` : réemploi

| Statistique | Décision | Motif |
|---|---|---|
| O, A, écart, SMR, bornes exactes | **telles quelles** | § 2 |
| Sous-groupes, relation `independante` | **à adapter** | ajouter E et les croisements du § 2.3 ; ne pas afficher les p |
| Signes, `p_monte_carlo` | **telle quelle** | niveau garanti, même à attendus infimes |
| Suites, `p_monte_carlo` | **telle quelle** | même motif |
| X², `p_monte_carlo` | **telle quelle** | voit des écarts qui se compensent, que le global ne voit pas |
| Signes et suites, `p_exacte` et `p_asymptotique` | **à écarter** du suivi | § 4.2 |
| X², p asymptotique | **à écarter** | jusqu'à 16 % de rejets à tort pour 5 % |
| G², Wilcoxon | **à écarter** | n'ajoutent rien d'utile à X² et aux signes, multiplient les tests |
| MAPE, R², distance des probabilités | **à écarter** | critères d'ajustement d'une table à ses propres données |
| z « racine cubique » | **à écarter** | approximation d'un calcul disponible en exact |
| Intervalles de fluctuation par âge | **tels quels** | tracé et table par âge |
| Rapports en montants | **reportés** | § 7 |

**Réemploi du cœur [V, s9].** `statistiques_validation()` reçoit q, μ et A séparément. Des cellules réunies sur plusieurs années ou générations y entrent avec μ = A/E, sans changer la fonction. La règle de l'ADR 0015, point 7.5 (une seule implémentation), est donc tenable.

**Cellules des tests** : âge × segment, **années et générations réunies**. Jamais âge × année.

**Pas de p par sous-groupe.** L'intervalle exclut 1 si et seulement si la p centrale est inférieure ou égale à α [D] : la p n'apporte rien de plus.

## 4. Lois sous l'hypothèse nulle et statuts

### 4.1 Table fixée d'avance, observations nouvelles

| Énoncé | Statut |
|---|---|
| E[O − A] = 0 si la mortalité est celle de la table, même quand l'exposition est aléatoire | exact [D] : O − A est une martingale compensée, sous troncature et censure indépendantes |
| Intervalle du rapport | exact et conservateur sous O ~ Poisson, exposition tenue pour fixe ; asymptotique sous le modèle de survie |
| p de Monte-Carlo (signes, suites, X²) | niveau au plus α, exact sous H0, exposition fixe ; asymptotique sous le modèle de survie. L'erreur de Monte-Carlo est donnée à part |
| O, A, E, écart, rapport | descriptifs |
| Unité contrat sans identifiant de tête | intervalles trop étroits, mention existante à reprendre |

**Constat de simulation** (s5, 8 000 portefeuilles individuels de 6 000 têtes, 153 décès attendus en moyenne) :
- moyenne de O − A : −0,12, erreur Monte-Carlo 0,14 ;
- couverture de l'intervalle à 95 % : 95,1 %, erreur 0,24 point ;
- rejets d'une table vraie à 5 % : 4,9 %.

### 4.2 Attendus faibles (lien avec #650)

Rejets à 5 % d'une table **vraie** (s2 : 2 000 jeux et 499 réplications par ligne, erreur ± 0,5 point ; 1 000 jeux pour la dernière ligne, erreur ± 0,7 point).

| Cas | Signes, une chance sur deux | Signes, Monte-Carlo | Suites, conditionnelle | Suites, Monte-Carlo | X² asymptotique | X² Monte-Carlo |
|---|---|---|---|---|---|---|
| 60 âges, 50 décès | **63 %** | 3,4 % | **23 %** | 4,0 % | **16 %** | 5,4 % |
| 60 âges, 500 décès | 8,1 % | 3,7 % | 5,8 % | 3,7 % | 7,5 % | 5,4 % |
| 60 âges, 5 000 décès | 2,6 % | 3,3 % | 3,7 % | 3,4 % | 6,0 % | 5,2 % |
| 40 cellules à 25 attendus, 20 infimes | **80 %** | 4,6 % | **47 %** | 3,8 % | 1,8 % | 5,0 % |
| 500 décès, 60 âges × 5 années | **99,6 %** | 4,4 % | **38 %** | 5,2 % | 12,5 % | 4,5 % |

**Pourquoi** : si un âge n'attend que 0,1 décès, on en observe presque toujours zéro, et l'écart est presque toujours négatif. Le test y voit une série de signes négatifs.

**Règle du suivi** : p de Monte-Carlo seules. Aucun regroupement automatique d'âges, aucun seuil d'attendus. #650 ne bloque donc pas le suivi.

**Limite à écrire** : signes et suites réagissent aussi au niveau général. Si O/A s'écarte nettement de 1, les signes sont presque tous les mêmes et les deux p sont petites. Elles ne signalent alors rien de plus que le rapport global.

### 4.3 Incertitude de la table

Soit O₀ les décès de la construction et A₁ les attendus du suivi. À mortalité inchangée et structures semblables, la variance de O − A vaut environ A₁ × (1 + A₁/O₀) [D].

| Construction / suivi (décès) | Rejets réels d'un test à 5 % (somme numérique, s3) |
|---|---|
| 5 000 / 1 000 | 7,1 % |
| 1 000 / 200 | 6,9 % |
| 1 000 / 600 | 11,8 % |
| 1 000 / 1 000 | 16,3 % |

Constat sur données individuelles (s5, 182 et 153 décès) : 14,3 %, erreur ± 0,4 point.

**v1** : aucun intervalle corrigé. Mention fixe : « L'intervalle ne mesure que l'aléa des décès du suivi. Il tient la table pour exacte et ne comprend pas l'incertitude de son estimation. » Le nombre de décès de la construction est restitué quand il est connu.

**Reporté** : le test à deux échantillons, O₁ sachant O₀ + O₁ ~ binomiale. Son niveau réel va de 4,3 à 4,8 % dans les cas de s3. Il suppose une table égale à une référence multipliée par un seul coefficient ; il ne vaut pas tel quel pour une table lissée.

### 4.4 Suivis répétés

Probabilité d'au moins un rejet à 5 %, table vraie, 100 décès attendus par an (s3, 200 000 tirages, erreur ≤ 0,1 point).

| Suivis | 1 | 2 | 3 | 5 | 10 |
|---|---|---|---|---|---|
| Cumul retesté chaque année | 4,5 % | 7,7 % | 10,1 % | 13,4 % | 18,6 % |
| Chaque année testée seule | 4,5 % | 8,9 % | 13,1 % | 20,8 % | 37,2 % |

**v1** : aucune correction, car aucun texte lu n'en fixe. Le rapport écrit :
- le nombre d'intervalles affichés, combien excluent 1, et le plafond attendu sous H0, nombre × α (exact, par linéarité) ;
- que les tests répétés d'année en année augmentent ce risque.

Les tests ne portent que sur le cumul ; les années n'ont que des intervalles.

## 5. Âges non comparés et zone fermée (XS15, A10)

**Identité contrôlée** : décès et exposition reçus = comparés + non comparés, motif par motif.

| Motif | Traitement |
|---|---|
| Âge avant le premier ou après le dernier âge à valeur | compté, non comparé |
| Génération ou âge sans valeur dans une table de génération | compté, non comparé |
| q = 1 avec exposition (ω, ou 116 à 119 ans dans la table unique 2024 [V, s6]) | compté, non comparé : l'attendu serait infini |
| q = 0 avec un décès | compté, non comparé |
| Sexe présent dans les données, absent de la table | **refus** |
| Aucune cellule comparable | **refus** |

**Zone fermée** : un rapport distinct par état de l'âge, soit `estimee`, `remplacee` et `extrapolee`.
- La définition est celle d'`observations_zone_fermee()`.
- Le global est donné **avec** la zone fermée, puis **sans** elle.
- Les âges extrapolés auront souvent trop peu de décès pour conclure. Le sous-groupe utile est celui des âges remplacés.
- Sur une table importée, l'état des âges est inconnu : l'écrire.

## 6. Table suivie

### 6.1 Avant ou après marge (LS5)
- **Table principale** : celle qui est réellement employée, donc après marge.
- **À côté** : le rapport sur la table avant marge, si elle est connue. L'objet `construction` la porte déjà (`qx_avant`) [V].
- **Tests des signes, des suites et X²** : sur la table avant marge seulement. Après une marge, l'hypothèse testée est fausse par construction. L'intervalle reste valable (§ 2.2).
- Un facteur k sur l'intensité divise O/A par k exactement. Un facteur sur q, non : pour 0,9, le facteur sur μ vaut 0,8995 à q = 0,01 et 0,8625 à q = 0,5 [V, s3].
- Table importée : l'utilisateur déclare « sans marge », « avec marge » ou « non déclaré ». Dans ce dernier cas, les tests sont produits avec une mention.

### 6.2 Tables de génération (XS16)
- La convention `dernier_anniversaire` compte l'exposition entre deux anniversaires. Pour une année de naissance donnée, elle correspond au q par âge et génération **sans approximation** [D].
- **Contre-calcul [V, s6]** : attendus sous TGH05 de 2 000 têtes, d'une part par le moteur avec l'année de naissance en segment, d'autre part par un calcul individuel en jours, sans code du package. 66,8614901631 des deux côtés, écart relatif 7e-15.
- La génération se lit dans la date de naissance. Sous la recette `agregats`, elle manque : refus.
- TGH05 et TGF05 sont deux tables d'un seul sexe. Un portefeuille mixte demande **une table par sexe** : besoin pour l'ADR.
- Table par année calendaire : refusée, objet de la v2.

### 6.3 Table unique
- D'abord hommes et femmes réunis, puis par sexe.
- Par sexe, 1 n'est pas la valeur attendue. Le rapport global dépend aussi de la répartition entre sexes du portefeuille. Mention fixe.

## 7. Suivi en montants : reporté
- E2.18 ne le demande pas ; les Lignes directrices le disent seulement « intéressant » (XS17).
- `rapports_montants()` donne déjà le rapport en montants sous `independante`. `construire_table()` le rend donc aujourd'hui, table de génération exceptée [V, lecture du code].
- v1 : refus nommé du rôle `montant` dans le suivi, qui renvoie à cette voie.
- À revoir après lecture de la notice (« sinistres prévus », LS2) **[LS1]**.

## 8. Recouvrement avec la construction (XS7)

| Situation | Effet | Production |
|---|---|---|
| Autre population | aucun | tout |
| Mêmes têtes, suivi **postérieur** à la période de construction | aucun : les écarts des deux périodes ne sont pas corrélés [D] ; corrélation mesurée 0,009, erreur 0,011 (s5) | tout |
| Mêmes têtes, périodes qui se chevauchent | l'écart est **tiré vers zéro** : 0,6 % de rejets au lieu de 5 % quand le suivi est inclus dans la construction (s5). La table paraît meilleure qu'elle n'est | O, A, E, écart, rapport ; ni intervalle, ni test |
| Inconnu | impossible à dire | comme le chevauchement (question 1) |

- **Déclaration requise**, sans défaut : `aucun`, `chevauchement`, `inconnu`.
- **Contrôle** : si la table vient d'un objet `construction`, comparer les périodes et l'empreinte des données. Même empreinte et périodes qui se chevauchent, avec `aucun` déclaré : **refus**. Chevauchement des seules périodes : **avertissement**, car les portefeuilles peuvent différer.
- La relation `ajustee_hors_outil` a déjà le comportement voulu. Son texte parle d'une table ajustée hors de l'outil : il faut un état et un texte propres.

## 9. Données du suivi

### 9.1 Contrôles (XS14)
- **À restituer** : période, date d'extraction déclarée, délai de déclaration, unité, exclusions par motif.
- **Avertissements** : délai nul ; période qui n'est pas un multiple de douze mois ; unité contrat.
- **Décès déclarés tard** : si une part π des décès n'est pas encore connue, O/A est multiplié par 1 − π en moyenne. La dernière année est la plus touchée.

### 9.2 Exclusions qui dépendent de l'issue (#459)
Sous une table vraie, O − A est centré sur l'ensemble des lignes. L'écart moyen des lignes conservées est donc l'opposé de celui des lignes exclues [D].

| Motif | Sens du biais sur O/A (transition vers le décès) |
|---|---|
| `en_cours_avant_fin` | à la hausse : seuls des survivants sont retirés |
| `sortie_manquante`, décès | à la baisse |
| `sortie_manquante`, autre cause | à la hausse : exposition retirée sans décès |
| `cause_manquante`, `cause_hors_modalites` | non établi : dépend de la part de décès parmi ces lignes |

Exemple (s10, un seul jeu de 60 000 têtes) : 10 % des dates de décès effacées, lignes exclues. O/A passe de 1,005 à 0,914.

**v1** : restituer, à côté du global, les décès déclarés sur les lignes exclues, datés dans la période ou sans date. L'outil ne corrige rien.

### 9.3 Exposition postérieure au décès (#640)
- **Lignes conservées** : une tête observée après son décès est refusée ou exclue par `tete_observee_apres_deces`. Exception connue [R, M1222] : décès et observation postérieure portés par deux lignes exclues sous des motifs différents.
- **#640 ne touche que l'exposition des lignes exclues.** Le suivi v1 ne la restitue pas : il n'en dépend donc pas.

**Règle proposée pour #640**, une seule pour les deux unités :
1. Lire, sur **toutes** les lignes de la tête, exclues comprises, son premier décès daté dans la période effective.
2. Si une ligne quelconque montre la tête observée après cette date, sa trajectoire est contradictoire.
3. Toute ligne de cette tête est alors indéterminée, dans **tout** ensemble d'exclusions. Aucun jour n'est tronqué.

- La règle est symétrique : elle couvre le cas inverse laissé ouvert par l'issue.
- En unité contrat, elle s'applique si `id_tete` est déclaré. `lignes_indeterminees` est alors renseigné ; aujourd'hui il vaut `NA` [V]. Sans `id_tete`, une mention le dit.
- Non prototypée ; effet sur R1 à R36 non mesuré.

## 10. Refus, avertissements, textes

**Refus** (indicatifs) : table par année calendaire ; sexe absent de la table ; aucune cellule comparable ; recouvrement contredit ; génération sans date de naissance ; convention `age_atteint_annee` (déjà refusée) ; rôle `montant` ; transition autre que vivant → décédé en v1.

**Avertissements** : âges non comparés avec décès ; délai nul ; durée non multiple de douze mois ; année incomplète ; chevauchement possible ; unité contrat ; table avec marge ; table unique lue par sexe.

**Mentions proposées**
- Sens : « La table donne plus (moins) de décès que le nombre observé. » Aucun qualificatif. L'effet financier dépend de la garantie.
- Portée : « Ce document compare des décès observés et attendus. Il ne porte ni sur les montants de sinistres, ni sur les provisions, ni sur l'évolution future de la mortalité, ni sur les causes de l'écart. »
- Jugement : « Le maintien de la certification, le caractère systématique d'un écart et l'ajustement d'une hypothèse ne relèvent pas de l'outil. »
- Sélection : « Un changement de sélection ou de segmentation commerciale ne se voit pas dans ces données. Déclaration de l'utilisateur : … »
- Orientation 87 : aucune phrase avant relecture de la notice **[LS1]**. Ne pas écrire que l'écart exigé « est calculé ».

**À proscrire**, en plus de la liste de `regulatory` : « la table est rejetée », « écart significatif » sans niveau ni nombre de comparaisons, « probabilité que la table soit juste », « intervalle de confiance de la table ».

## 11. Validation de la méthode

| Contrôle | Critère |
|---|---|
| Table vraie, 2 000 jeux individuels au moins | couverture au moins égale au nominal, à l'erreur Monte-Carlo près |
| Facteur 1,2 sur un seul segment | l'intervalle de ce segment couvre 1,2 au niveau attendu |
| Table estimée, périodes disjointes, puis chevauchantes | taux proches du § 4.3 et du § 8 |
| Table de génération | attendus égaux au calcul individuel, écart relatif < 1e-12 |
| Identité comparés + non comparés | exacte |
| Même calcul par `construire_table()` et par le suivi, table du moment | valeurs `identical()` |

**Contre-vérification externe** : `survival::pyears()` avec une table de taux (attendus) ; `stats::poisson.test()` (bornes). `survival` n'a pas pu être installé dans cette session : son emploi reste à confirmer, notamment sa convention de durée d'année face aux années d'âge de 365 ou 366 jours.

**Graines** : plage proposée 22 700 000 à 22 719 999. Aucune occurrence trouvée au dépôt. Mes scripts y emploient 22 700 001 à 22 709 000 ; réserver à la branche 22 710 000 et au-delà.

## 12. Scripts et commandes

Commande : `Rscript <dossier>/<script>`. Les scripts lisent une installation de `7abee2f` dont le chemin est écrit en tête.

| Script | Objet |
|---|---|
| `s1_existant.R` | § 1 |
| `s2_niveaux.R`, `s2b.R` | § 4.2 ; niveau exact du test du rapport global, 4,7 à 5,0 % |
| `s3_calculs.R` | § 2.2, 4.3, 4.4, 6.1 |
| `s5_survie.R` (arguments `1 3000`, puis `3001 8000`), `s5_lecture.R` | § 4.1, 4.3, 8 |
| `s6_generation.R` | § 5, 6.2 |
| `s8_brass.R` | #650 |
| `s9_reemploi.R` | § 3 |
| `s10_exclusions.R` | § 9.2 |

*Anomalie examinée* : dans s2, le test global rejette 6,5 % des jeux du cas à 5 000 décès, pour un niveau exact de 4,93 %. Cinq séries de 20 000 jeux donnent 4,7 à 5,1 % : c'est l'aléa de ce tirage.

## 13. Requis pour la v1, ou reporté

| Requis | Reporté |
|---|---|
| Global, années, cumul, ventilations, intervalles | Durée écoulée depuis l'adhésion |
| Signes, suites, X² par Monte-Carlo, sur le cumul | Incertitude de la table dans l'intervalle |
| Âges non comparés, zone fermée | Correction pour tests répétés |
| Recouvrement déclaré | Test d'évolution du rapport entre années |
| Table avant et après marge | Montants |
| Tables de génération (question 2) | Rachat et autres transitions |
| Rapport figé et rejeu | #640 |

## 14. Ce dont l'ADR aura besoin

1. **Entrée de la table** : objet `construction`, ou table de référence. `x$table` n'est pas une `table_reference` ; ses segments, ses états et sa marge doivent survivre (ADR 0015, annotation du 01/12/2026, (b)).
2. **Plusieurs tables** : une par sexe ; avant et après marge.
3. **Axe génération** : à prévoir dans l'objet dès la première branche.
4. **Exposition** : une cellule âge × année × génération, et ses réunions, sans changer les résultats de `construire_table()`.
5. **Déclarations** : recouvrement, marge, date d'extraction, période de construction, dates de certification (reprises, jamais calculées), statistiques demandées, changement de sélection.
6. **Graine** : requise par les p de Monte-Carlo.
7. **Refus actuels à assouplir pour le suivi seul** : q = 1 et âges hors table deviennent des décomptes. La validation garde ses refus.
8. **Fiche, empreintes et rejeu** propres au suivi ; lieu du rapport figé (ADR 0012, condition de réouverture).

## 15. Réserves
- Notice ACPR non relue : § 7, § 10 et tout texte sur l'orientation 87 **[LS1]**.
- Propriété de martingale : dérivée et confirmée par simulation. Andersen, Borgan, Gill et Keiding, déjà cités dans la documentation, n'ont pas été relus pour ce point.
- Formules d'intervalle et de tests données sans attribution d'auteur, selon la règle du dépôt (M50, repli (b)).

*Note du 30/12/2026.* Le § 3 est corrigé : les cellules des tests sont âge × **clés que porte la table**, et non âge × segment, car sous une table unique des tests par sexe rejettent une table juste (`docs/recherche/2026-12-30-suivi-experience-adr0029-avis-actuary.md`, C3). L'ADR 0029, point 5.4, l'emporte sur ce paragraphe.
