# Tables pondérées par les montants : textes du moteur pour #626 et #627 (B72)

> *Rapport de l'agent `actuary-approfondi` (IA), rendu le 23 décembre 2026 à la session de B72 (`claude/ponderation-montants`, PR #629), versé tel quel par la session. Complète l'ADR 0027 (« Ce que l'ADR ne règle pas ») ; porte aussi le visa de #622.*
>
> *Retouche du même agent, 23/12/2026 : au § 3.1, « » retirés autour de la nature (`ponderation_definition_1` et `_2`), écrite avec ses guillemets droits par l'écrivain du rapport.*


> *Rédigé par l'agent `actuary` (IA), 23/12/2026. Lu à `499d5a3` pour le moteur, à `ff840fa` pour l'ADR 0027, plus l'arbre de travail de #622 (`R/donnees.R`, MD5 `bf9d2d32…`). Les blocs R sont prêts à copier ; ils ont été analysés et évalués (§ 5). Les noms de clés et de constantes nouveaux sont indicatifs.*

Règles suivies partout : aucun texte n'emploie « exact » ni « couverture au moins égale au niveau » ; les deux intervalles pondérés ont le statut asymptotique ; « événement » est employé dans les textes communs aux deux transitions, « décès » seulement par `vt()`.

## 1. Libellés des motifs, commit (2a)

À ajouter à `LIBELLES_MOTIFS` (`R/donnees.R`) :

```r
  montant_manquant = "montant manquant (rôle montant déclaré)",
  montant_non_fini = "montant infini (rôle montant déclaré)",
  montant_non_positif = "montant nul ou négatif (rôle montant déclaré)",
```

- Proposition d'`architect` retenue, avec la précision « (rôle … déclaré) » des autres rôles facultatifs (`sexe_manquant`, `sexe_hors_modalites`, `segment_manquant`). Elle est utile ici : les trois motifs figurent au tableau même sans le rôle.
- « infini » et non « non fini » : `NaN` va avec « manquant » (précédent : `exposition_non_finie`, « exposition déclarée infinie »).
- `-Inf` lève les deux derniers motifs ; les deux libellés sont alors vrais.

## 2. Lignes `poisson_pondere` de `STATUTS_BRUT`, commit (3a)

### 2.1. Lignes à ajouter

> ***Annotation du 24/12/2026 (même agent).*** *Dans la ligne « gamma de Fay-Feuer » du taux, « à montants par tête tous égaux » est faux sans `id_tete` ; le texte codé est « à montants par unité d'observation tous égaux » (`docs/recherche/2026-12-24-taux-pondere-avis-3a.md`, § 1, C1).*

Huit lignes, **après** les treize existantes, dont ni l'ordre ni le texte ne changent.

```r
  # Taux pondérés par les montants (E2.8 ; ADR 0027, point 8.4) : jamais le
  # vocabulaire des intervalles de l'estimateur poisson. Marqueur
  # d'indépendance sans la suite de mention_independance("brut_intervalle"),
  # établie à grand nombre d'événements, non sous le régime des montants.
  regime_pond <- "asymptotique (plus grand montant au carré négligeable devant la variance de D^w)"
  indep_pond <- "unités d'observation indépendantes (les têtes ; les contrats, sans identifiant de tête)"
  loi_pond <- c(
    paste("D^w somme des montants d'événements de Poisson indépendants, de loi approchée par une loi gamma de",
          "mêmes moyenne et variance estimées"),
    paste("D^w somme des montants d'événements de Poisson indépendants, ln(D^w / E^w) de loi approchée par une",
          "loi normale"))
  pondere <- data.frame(
    estimateur = rep("poisson_pondere", 8L),
    grandeur = c(rep("taux", 3L), rep("probabilite", 3L), "concentration_montant", "deces_effectifs"),
    intervalle = c(rep(c("sans objet (estimation ponctuelle)", "gamma de Fay-Feuer", "asymptotique"), 2L),
                   rep("sans objet (grandeur descriptive)", 2L)),
    statut = c(
      paste("estimateur des moments (équation d'estimation) : D^w / E^w ; convergent pour la moyenne des",
            "intensités pondérée par les montants exposés ; ce n'est pas un maximum de vraisemblance"),
      paste(regime_pond, ": quantiles gamma de mêmes moyenne et variance estimées, borne supérieure augmentée",
            "du plus grand montant ; à montants par tête tous égaux, coïncide avec l'intervalle par quantiles",
            "gamma de l'estimateur poisson ; hors de ce régime, couverture non garantie, le plus souvent",
            "supérieure au niveau (constat de simulation), des cas de couverture inférieure étant connus ;",
            indep_pond),
      paste(regime_pond, "; non défini à D = 0 ; hors de ce régime, l'intervalle peut être beaucoup trop",
            "étroit quand les montants sont dispersés (constat de simulation) ;", indep_pond),
      paste("estimateur des moments : image du taux pondéré par q = 1 - exp(-mu), force constante sur la",
            "cellule entière ; probabilité associée à la moyenne pondérée des intensités, supérieure ou égale",
            "à la moyenne, de mêmes poids, des probabilités individuelles (égalité si les intensités sont",
            "égales) ; ce n'est pas un maximum de vraisemblance"),
      paste("asymptotique (transformation croissante des bornes de Fay-Feuer du taux : même couverture, même",
            "régime, mêmes réserves) ;", indep_pond),
      paste("asymptotique (transformation croissante des bornes log-normales du taux : même couverture, même",
            "régime, mêmes réserves) ; non défini à D = 0 ;", indep_pond),
      paste("descriptif : carré du plus grand montant de la cellule rapporté à la variance estimée de D^w ;",
            "d'autant plus petit que le régime asymptotique des deux intervalles est proche ; peut dépasser 1",
            "(plus grand montant exposé sans événement) ; aucun seuil ; non défini à D = 0"),
      paste("descriptif : nombre d'événements de même montant qui donnerait à D^w le même coefficient de",
            "variation estimé ; trompeur tant qu'aucun des plus grands montants exposés n'est celui d'un",
            "événement (lire concentration_montant) ; aucun seuil ; non défini à D = 0")),
    loi_supposee = c(
      paste("aucune loi ; montants connus avant l'exposition qu'ils pondèrent, troncature à gauche et censure",
            "non informatives ; intensités pouvant différer d'une tête à l'autre"),
      loi_pond,
      paste("aucune loi ; hypothèses du taux pondéré, et force de chaque tête constante dans la cellule"),
      loi_pond,
      rep("sans objet", 2L)),
    calcul = c(
      "D^w / E^w",
      paste("[G^-1(alpha/2 ; y^2/v, v/y), G^-1(1 - alpha/2 ; (y + w)^2/(v + w^2), (v + w^2)/(y + w))] / E^w,",
            "G^-1(p ; a, b) quantile d'ordre p de la loi gamma de forme a et d'échelle b, y = D^w,",
            "v = somme_carres_montants, w = montant_maximal ; borne inférieure 0 si D = 0, la borne supérieure",
            "valant alors -ln(alpha/2) w / E^w ; approximation numérique (qgamma)"),
      paste("taux exp(-+ z sqrt(v) / y), y = D^w, v = somme_carres_montants : normal sur l'échelle de log mu ;",
            "z = qnorm(alpha/2, lower.tail = FALSE)"),
      "-expm1(-taux)",
      "1 - exp(-borne), par -expm1(-borne)",
      "1 - exp(-borne), par -expm1(-borne)",
      "w^2 / v, w = montant_maximal, v = somme_carres_montants",
      "(D^w)^2 / v, v = somme_carres_montants"),
    stringsAsFactors = FALSE)
```

### 2.2. Variante sans `id_tete`

Suffixe collé, à l'exécution, en fin de `statut` (après `paste(statut, suffixe)`), selon la ligne ; les colonnes `loi_supposee` et `calcul` ne changent pas.

```r
AJOUT_PONDERE_SANS_TETE <- c(
  intervalle = "; carrés sommés par contrat : variance sous-estimée si une tête a plusieurs contrats",
  concentration_montant = paste("; carrés et plus grand montant pris par contrat : si une tête a plusieurs contrats,",
                                "valeur différente de celle par tête, dans un sens non établi en général"),
  deces_effectifs = "; carrés sommés par contrat : valeur surestimée si une tête a plusieurs contrats")
```

- `intervalle` : les quatre lignes d'intervalle, taux et probabilité.
- Lignes ponctuelles (taux, probabilité) : aucun ajout, les carrés n'y entrent pas.
- Fondement : (Σw)² ≥ Σw², donc la somme des carrés par contrat est au plus celle par tête, et `deces_effectifs` au moins égal. Pour `concentration_montant`, les deux sens existent : contrats 1 et 1 d'une tête décédée, 1 par tête contre 0,5 par contrat ; avec, en plus, une tête exposée d'un seul contrat de 10, 25 contre 50.

### 2.3. Deux écarts aux textes de l'avis (0′), § 7

| Avis (0′) | Ici | Raison |
|---|---|---|
| « têtes supposées indépendantes » | « unités d'observation indépendantes (les têtes ; les contrats, sans identifiant de tête) » | marqueur commun du projet (`CONTEXT.md`, « Mention d'indépendance des unités ») ; la forme d'origine est fausse sans `id_tete` |
| « l'intervalle de Poisson usuel » | « l'intervalle par quantiles gamma de l'estimateur poisson » | « usuel » pouvait désigner l'intervalle asymptotique |

### 2.4. À savoir pour `coder`

- « descriptif : » suit le précédent de `STATUTS_VALIDATION`. Ce n'est pas un cinquième statut d'E2.20 : c'est l'absence d'inférence.
- `HYPOTHESES_BRUT` ne reçoit pas d'entrée : la colonne `loi_supposee` porte les hypothèses, et la mention `ponderation_brut` (§ 3) dit que `hypotheses` ne vise que les taux non pondérés. Le texte `probabilite` existant contient « exactement » et « exact » : il porte sur la table `poisson`. Le test du critère 6 de #627 doit donc viser les lignes `poisson_pondere`, les mentions du § 3 et les noms de colonnes, non toutes les chaînes de l'objet.
- Tests existants à adapter : `test_independance_unites.R` (13 lignes ; positions du marqueur, à étendre à 15, 16, 18 et 19 ; le décompte `brut_intervalle = 7` ne change pas) ; `test_appellations.R` (« égaux à STATUTS_BRUT », à restreindre aux estimateurs retenus).

## 3. Phrases du rapport figé

Entrées de `MENTIONS_RAPPORT_PAR_ETAT_DE` (`R/rapport.R`), rendues seulement si `fiche/plan/definition_montant` n'est pas `NULL` (équivalent au rôle déclaré, ADR 0027, point 5.1).

### 3.1. Commit (2c), section `etape_donnees`, avant les tables

Un paragraphe assemblé : `_1`, nature, `_2`, date de mesure, `_3`, `brut` ou `net`, `_4` ; puis `ponderation_paliers`.

```r
  ponderation_definition_1 = paste(
    "Construction pondérée par les montants (E2.8). Définition du montant déclarée au plan",
    "(fiche/plan/definition_montant) : nature "),
  ponderation_definition_2 = ", date de mesure « ",
  ponderation_definition_3 = " », montant ",
  ponderation_definition_4 = paste(
    " de réassurance. Le moteur ne peut pas vérifier cette définition ; les résultats pondérés ne valent que pour",
    "elle. Les décomptes de cette étape (lignes, exclusions, relevés) ne sont pas pondérés."),
  ponderation_paliers = paste(
    "etapes/donnees/resultat/paliers : montant en vigueur de chaque observation, palier par palier. Un palier va",
    "d'une date d'entrée ou de fin de contrat à la suivante ; son montant est la somme des montants des contrats",
    "de l'observation alors en vigueur. Deux paliers voisins peuvent avoir le même montant : leur nombre n'est",
    "pas un nombre de changements de montant."),
```

**À ajouter au même commit** : `etapes/donnees/resultat/paliers` dans `CHEMINS_STRUCTURE_SEULE`. Le volume de cette table croît avec la base ; sans cela, le rapport écrirait tous les paliers. Ni l'ADR 0027 ni #626 ne le disent. `lecture_5` couvre déjà le cas, sans changement de texte.

### 3.2. Commit (2d), section `etape_exposition`, avant les tables

```r
  ponderation_exposition = paste(
    "Pondération par les montants : cinq colonnes s'ajoutent à etapes/exposition/resultat/exposition.",
    "exposition_jours_ponderee et exposition_centrale_ponderee (E^w) : somme des montants en vigueur, chacun",
    "multiplié par sa durée d'exposition dans la cellule. evenements_ponderes (D^w) : somme des montants des",
    "événements de la cellule, chacun pris juste avant l'événement. somme_carres_montants : somme des carrés de",
    "ces montants, estimation de la variance de D^w. montant_maximal : plus grand montant en vigueur à un même",
    "instant dans la cellule, ou d'un de ses événements ; 0 si la cellule n'a ni exposition ni événement. Les",
    "autres colonnes ne sont pas pondérées : ce sont celles d'une construction sans le rôle « montant » sur les",
    "mêmes lignes. Les montants sont dans l'unité de la colonne reçue, que l'objet ne porte pas."),
  ponderation_hypotheses = paste(
    "Hypothèses de la pondération (définition du montant, date de mesure, montant tenu constant, réunion par",
    "tête) : fiche/hypotheses_recette. Un montant relevé après le début de l'exposition, à la sortie ou à",
    "l'extraction, biaise le taux pondéré ; si la date de mesure déclarée est fausse, le moteur ne le détecte",
    "pas."),
```

### 3.3. Commit (3b), section `etape_brut`

- `ponderation_brut` : après `brut_note`.
- `ponderation_intervalles` : après `brut_legende`, sous le tableau des statuts.
- `ponderation_concentration` : sous la table `etapes/brut/resultat/poisson_pondere` (argument `apres` de `lignes_racines()`).

```r
  ponderation_brut = paste(
    "Taux pondérés par les montants (etapes/brut/resultat/poisson_pondere) : la colonne taux porte D^w / E^w,",
    "estimation de la moyenne des forces de transition pondérée par les montants exposés, et probabilite vaut",
    "1 - exp(-taux). Ce taux dépend de la répartition des montants : il ne se transpose pas à un portefeuille de répartition",
    "différente. Le taux non pondéré et ses intervalles sont restitués à côté, sur les mêmes lignes",
    "(etapes/brut/resultat/poisson). Les deux taux n'estiment pas la même grandeur si", vt("force"), "dépend du",
    "montant ; leur écart peut aussi ne tenir qu'au hasard, et l'outil ne le teste pas.",
    "etapes/brut/parametres/hypotheses ne décrit que les taux non pondérés ; les hypothèses des taux pondérés",
    "sont dans la colonne loi_supposee du tableau des statuts."),
  ponderation_intervalles = paste(
    "Intervalles des taux pondérés : deux intervalles côte à côte, tous deux de statut asymptotique, gamma de",
    "Fay-Feuer (borne_inf_fay_feuer, borne_sup_fay_feuer) et log-normal (borne_inf_asymptotique,",
    "borne_sup_asymptotique). Leur couverture tend vers le niveau quand le carré du plus grand montant devient",
    "négligeable devant la variance de D^w. Ce régime peut n'être pas atteint, même sur une grande base, quand",
    "quelques montants dominent. La couverture n'est alors garantie pour aucun des deux, et leurs défauts sont",
    "opposés (constats de simulation) : l'intervalle de Fay-Feuer est le plus souvent trop large, l'intervalle",
    "log-normal peut être beaucoup trop étroit. Lire concentration_montant avant les bornes."),
  ponderation_concentration = paste(
    "concentration_montant : carré du plus grand montant de la cellule rapporté à la variance estimée de D^w ;",
    "plus il est petit, plus le régime asymptotique est proche ; aucun seuil n'est proposé. deces_effectifs :",
    "nombre d'événements de même montant qui donnerait la même précision relative ; il est trompeur tant",
    "qu'aucun des plus grands montants exposés n'est celui d'un événement. Dans ces deux colonnes, NA se lit",
    "« non défini : aucun", vt("singulier"), "dans la cellule » : c'est le cas le moins favorable, non l'absence",
    "de difficulté. Dans une cellule exposée sans événement, la borne inférieure de Fay-Feuer vaut 0, sa borne",
    "supérieure ne dépend que du niveau, du plus grand montant et de E^w, et l'intervalle log-normal n'est pas",
    "défini."),
```

« non défini : aucun décès dans la cellule » est une légende, non un contenu de cellule : le rapport écrit chaque valeur telle qu'elle est dans l'objet (ADR 0012), donc `NA`.

### 3.4. Commit (3b), section `etape_homogeneite`

Rendue après la phrase « Étape « homogeneite » : non demandée par le plan », si la segmentation du plan n'est pas vide. Sans elle, cette phrase laisserait croire que l'étape pouvait être demandée.

```r
  ponderation_homogeneite = paste(
    "Segmentation sous une pondération par les montants : l'étape homogeneite est refusée sous le rôle",
    "« montant », la loi de ses statistiques étant établie sur des décomptes. Le test d'homogénéité entre",
    "segments se fait par une construction sans le rôle « montant », sur les mêmes données et avec la même",
    "segmentation. Il porte alors sur les taux non pondérés ; une ligne exclue ici pour son seul montant y est",
    "conservée. Comparer les intervalles pondérés de deux segments n'est pas un test."),
```

### 3.5. À savoir pour `coder`

- Onze entrées nouvelles. Neuf sont identiques sous `tete` et `contrat` ; `ponderation_brut` et `ponderation_concentration` portent `vt()` (`test_vocabulaire_rapport.R` : liste des entrées, décompte de 172, substitutions).
- Sans `id_tete`, aucune phrase propre : l'avertissement `ponderation_unite_contrat` et les statuts du § 2.2 le disent.

## 4. Visa de #622

**Visé.** Le code réalise la solution de l'avis (0′), § 4, sans écart :

- `tetes_multi_contrats` rendu sous les trois recettes, `NA_integer_` quand il n'est pas déterminable ;
- lecture par `releves[["tetes"]]` aux deux endroits, donc avertissements inchangés ;
- `tetes` non ajouté, aucun texte de statut modifié.

**Contrôle propre** (moteur `499d5a3` contre arbre de travail, trois recettes, deux transitions, chaque jeu d'identifiants : 16 cas) :

| Configuration | Avant | Après |
|---|---|---|
| Lignes, 8 cas | valeur ou `NA` | identique |
| Stocks, décès, deux identifiants | 1 | 1 |
| Stocks, `id_contrat` seul (décès, rachat) ; `id_tete` seul (décès) | absent | `NA` |
| Stocks, rachat, deux identifiants | absent | 1 |
| Stocks, rachat, `id_tete` seul | refus | même refus |
| Agrégats (décès, rachat) | absent | `NA` |

Dans chaque cas, tout le reste de l'objet est `identical()`, avertissements compris (hors `execution`, empreintes et versions).

### Tableau avant / après : **visé**

Établi sur les relevés de `coder` (31 références, avant et après, en-têtes exclus). Seules R13, R14 et R17 diffèrent.

| Référence | Grandeur (`etapes/donnees/diagnostics/releves/…`) | Avant | Après | Écart | Explication |
|---|---|---|---|---|---|
| R13 | `@noms` | 4 noms | 5 noms, `tetes_multi_contrats` en dernier | un nom | #622 : relevé cité par les statuts, absent sous les agrégats |
| R13 | `tetes_multi_contrats` | absent | `NA` (`integer`) | ligne ajoutée | agrégats : non déterminable |
| R14 | `@noms` | 12 noms | 13 noms, `tetes_multi_contrats` après `intervalles` | un nom | #622 : relevé absent sous les stocks sans réunion par tête |
| R14 | `tetes_multi_contrats` | absent | `NA` (`integer`) | ligne ajoutée | un seul identifiant : non déterminable |
| R17 | `@noms` | 4 noms | 5 noms, `tetes_multi_contrats` en dernier | un nom | comme R13 (même entrée) |
| R17 | `tetes_multi_contrats` | absent | `NA` (`integer`) | ligne ajoutée | comme R13 |

- Aucun nombre d'estimation, aucune table finale, aucun verdict ne change : le visa d'`actuary` suffit, celui du mainteneur n'est pas requis.
- Les trois échecs de reproductibilité sont ces six lignes, et rien d'autre : 354, 306 et 437 grandeurs comparées, toutes identiques au bit, deux écarts structurels par référence, sous les deux locales.
- **Portée** : le visa vaut pour la régénération sur la CI si elle montre ces six lignes et elles seules. Une ligne de plus le fait tomber.
- **Reste à faire** : la documentation (`docwriter`, fin de branche) doit dire « `NA` : nombre de têtes à plusieurs contrats non déterminable avec les identifiants déclarés ».

## 5. Contrôles des textes

Exécutés sur les blocs de ce fichier, extraits tels quels (R 4.3.3, moteur de l'arbre de travail) :

- **Forme** : les sept blocs s'analysent et s'évaluent ; huit lignes de statut, clés (estimateur, grandeur, intervalle) uniques, mêmes colonnes que `STATUTS_BRUT` ; libellés et codes de motifs uniques dans l'union des recettes ; onze clés de mention absentes du jeu actuel.
- **Mots interdits**, casse ignorée, dans tous les textes : « exact » 0, « couverture au moins » 0, « au moins égale » 0, « fixe » 0 (réservé par `test_brut.R` aux intervalles de la loi supposée non pondérée), « wald » et « garwood » 0.
- **Marqueur d'indépendance** : une fois sur chacune des quatre lignes d'intervalle, jamais ailleurs, jamais dans `loi_supposee`.
- **Vocabulaire** : sous `contrat`, aucune mention ne porte « décès » ni « mortalité ».
- **Colonne `calcul`** : les formules rendent les taux, probabilités et bornes du § 6 de l'avis (0′) aux douze chiffres donnés ; `concentration_montant` 36 et 0,977995110024 ; `deces_effectifs` 1 et 1,293398533007 (âges 51 et 52). Sans décès, `qgamma` et −ln(α/2) w concordent.
- **Probabilité** : intensités 0,1 et 0,3 à poids égaux, image de la moyenne 0,1813, moyenne des probabilités 0,1772 ; l'inégalité générale est celle de Jensen (concavité de 1 − exp(−μ)).

**Non contrôlé** : le rendu dans `ecrire_rapport()` et la locale C, faute de code ; ils relèvent des tests de (2c), (2d) et (3b). Les constats de simulation cités sont ceux de l'avis (0′), § 7 et § 10, non refaits ici. L'existence de cas de couverture inférieure au niveau vient de Nonomiya (arXiv:2612.07978v2, prépublication), lue pour l'avis (0′), non relue ici.

## Complément : cellule exposée d'exposition pondérée nulle ou infime, commit (3a) de #627

> *Avis du même agent, 23/12/2026, sur un constat de l'audit de (2d) (contrat d'un jour, montant 5e-324). À coder au début de (3a) ; la phrase destinée à l'ADR 0027 reste à y porter.*

**(b) : étendre `ponderation_hors_plage`, en `exposition`, aux cellules exposées dont E^w est nulle ou sous-normale.** J'y ajoute un second cas, de même nature : un rapport à E^w trop grand pour rester fini. L'état de `poisson_pondere` reste fondé sur E^w (ADR 0027, point 8.3).

### Raison
- **Pas (a)** : la cellule serait `defini`, mais avec E^w = 0 et D^w = 0 le taux et la borne de Fay-Feuer valent `NaN` (mesuré). L'état serait juste et les nombres faux.
- **Pas (c)** : l'état dirait « exposition nulle » pour une cellule exposée. Une E^w sous-normale perd aussi sa précision : pour 1e-320 exposé un jour, l'écart mesuré est de 8 %.
- **Second cas** : avec D^w = 1e150 et E^w = 1e-200, le taux et les deux bornes hautes valent `Inf` sous l'état `defini` (mesuré).
- **Aucune base plausible n'est refusée** : il faut un montant de l'ordre de 1e-305, ou un rapport au-delà de 1e154.

### Règle exacte
Dans `controler_plage_ponderation()`, **après** les trois contrôles existants, pour que leurs refus ne changent pas. La fonction reçoit en plus `exposition_jours`, par cellule. Pour les cellules où `exposition_jours > 0`, refuser si :

1. `exposition_centrale_ponderee < .Machine$double.xmin` ; ou
2. `((evenements_ponderes + montant_maximal) / exposition_centrale_ponderee)^2` n'est pas fini.

- **Motif et module** : `ponderation_hors_plage`, `exposition`.
- **`details`** : `colonne = "exposition_centrale_ponderee"`, `valeur` = plus petite E^w des cellules en cause.
- **Le carré** laisse la marge voulue pour les bornes : elles dépassent (D^w + w_M) / E^w d'un facteur d'au plus quelques milliers, même pour un niveau de 1 - 1e-12 (majoration du log-normal : 1 249).
- **Conséquence** : après ce contrôle, E^w = 0 équivaut à `exposition_jours = 0`. `exposition_nulle` et `evenement_sans_exposition` sont donc justes, sans autre changement en (3a).

### Texte exact
Le texte visé, inchangé :

> Total de « exposition_centrale_ponderee » hors de la plage de calcul du moteur ; vérifier la colonne du rôle « montant » et son unité ; la construction est refusée.

### Tests attendus
1. Un contrat d'un jour, montant 5e-324 : refus, colonne `exposition_centrale_ponderee`, valeur 0.
2. Un contrat d'un jour, montant 1e-306 (E^w sous-normale, non nulle) : même refus.
3. Appel direct, D^w = w_M = 1e150, carrés à 1e300, E^w = 1e-200, `exposition_jours = 1` : même refus.
4. Cellule sans exposition (`exposition_jours = 0`, E^w = 0), avec ou sans décès : admise.
5. Les refus et les cas admis des tests actuels ne changent pas.

### ADR 0027
Phrase à ajouter au point 7.2, par `architect` :

> Le même refus vaut pour une cellule exposée (`exposition_jours` > 0) dont E^w est inférieure à `.Machine$double.xmin`, ou dont le carré de (D^w + w_M) / E^w n'est pas fini ; colonne citée : `exposition_centrale_ponderee`. E^w = 0 équivaut alors à une cellule sans exposition.

## Annexe : script de contrôle de l'étape (R)

> *Script `cmp.py` d'`actuary-approfondi` (visa de (2a), 23/12/2026), versé par la session. Usage : `python3 cmp.py <dossier des références commitées>/ <dossier des références régénérées>/` (barres finales requises). Attendu à (R), avant la création de R32 : « total 138 » et trois chemins ajoutés (`tetes_multi_contrats` de R13, R14 et R17), soit 141 lignes ; plus, au plus, des écarts d'arrondi classés « sous tolérance » sur les six chemins de plateforme : `poisson/probabilite_borne_sup_asymptotique` de R4, R5 et R12, et `facteur_apres`, `ecart` et `rapport` de `etapes/marge/resultat/facteurs` de R26. Tout autre écart fait tomber le visa.*

```python
import sys,os
def lire(p):
    d={};o=[];h={}
    for l in open(p,encoding='utf-8',newline=''):
        l=l.rstrip('\n')
        if l.startswith('#'):
            if ' : ' in l: k,v=l[2:].split(' : ',1); h[k]=v
            continue
        k,*v=l.split('\t'); assert k not in d; d[k]=v;o.append(k)
    return d,o,h
A,B=sys.argv[1:3]
P='etapes/donnees/diagnostics/motifs/'
tot=0
for i in range(1,32):
    f=f'R{i}.tsv'
    if not (os.path.exists(A+f) and os.path.exists(B+f)): continue
    a,oa,ha=lire(A+f);b,ob,hb=lire(B+f)
    e=[k for k in a if k in b and a[k]!=b[k]]; tot+=len(e)
    print(f'R{i}',len(a),'ordre',oa==ob,'retirés',[k for k in oa if k not in b],'ajoutés',[k for k in ob if k not in a],'écarts',[k.replace(P,'M/') for k in e])
    hors=[k for k in e if not k.startswith(P)]
    for k in hors: print('   hors motifs:',k,[(x,y) for x,y in zip(a[k],b[k]) if x!=y][:3],len(a[k]),len(b[k]))
    if any(k.startswith(P) for k in e):
        for c in ('motif','nature','nombre','exclu'):
            x,y=a[P+c],b[P+c]
            n0=len(x)-20;n1=len(y)-23
            vx,vy=x[n0:],y[n1:]
            assert vy[:16]==vx[:16] and vy[19:]==vx[16:],(i,c)
            assert vy[16:19]=={'motif':['"montant_manquant"','"montant_non_fini"','"montant_non_positif"'],'nature':['"ligne"']*3,'nombre':['0']*3,'exclu':['FALSE']*3}[c],(i,c,vy)
            assert vx[15 if c=='motif' else 0] and (c!='motif' or vx[15]=='"contrat_duplique"')
        print('   insertion 17-19 conforme ;',a[P+'@lignes'],b[P+'@lignes'])
print('total',tot)
```
