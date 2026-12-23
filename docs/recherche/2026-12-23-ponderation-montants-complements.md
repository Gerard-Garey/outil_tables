# Tables pondérées par les montants : compléments de la spécification de #623 et solution de #622 (B72, étape (0′))

> *Rapport de l'agent `actuary-approfondi` (IA), rendu le 23 décembre 2026 à la session de B72 (`claude/ponderation-montants`, PR #629) ; versé tel quel par la session, avec quatre de ses scripts en annexe (les autres, cités par leur nom, restent hors du dépôt). Complète et corrige la spécification du commentaire 7967852906 de #623. Lecture seule sur `499d5a3`.*


Lecture seule respectée : rien n'est modifié dans le dépôt ni sur GitHub. Mesures sur `git archive 499d5a3`, R 4.3.3, hors plateforme de référence.
Marques : **[V]** vérifié (source lue ou mesure exécutée), **[D]** démontré ici, **[H]** hypothèse ou convention proposée, **[NV]** non vérifié. EMC = erreur de Monte-Carlo.

## 0. Conclusions

**Contrôle de M1183 et M1184 : les chiffres qui portent les deux décisions sont retrouvés. Mon avis : ne pas les rouvrir.** Trois points à connaître :

- **Un point de contrôle s'écarte de la spécification au-delà de 2 EMC.** À montants égaux et 100 décès attendus, elle annonce Fay-Feuer 95,7 et log-normal 95,2. Les valeurs exactes, par sommation, sont 95,47 et 94,91, soit des écarts de 2,2 et 2,6 EMC. C'est le plus grand écart sur 18 comparaisons. Il ne porte aucune des deux décisions, car le log-normal n'est en défaut qu'à montants dispersés.
- **« Jamais sous 95,0 % » n'est vrai que dans l'étude.** Nonomiya (2026, prop. 1 (i)) prouve un cas à moins de 94,93 %, et une limite proche de 94,47 %. La spécification le dit au § 2.4, mais pas dans la question posée au mainteneur.
- **« 21 % » vaut 20,8 % ou 20,4 %** selon que 5 % est un taux continu ou annuel composé.

**Réponses**

1. Rachat : refus en v1 confirmé.
2. Bornes : la règle de la spécification est à corriger. Un contrat souscrit le jour du décès **ne compte pas** dans D^w, sauf si la tête n'a aucun contrat antérieur ce jour-là.
3. Tolérance : égalité stricte pour les grandeurs entières, 1e-12 en relatif pour l'exposition centrale. Le plus grand montant devient un **maximum instantané**.
4. #622 : relevé rendu à `NA`, ou à sa valeur quand les têtes sont connues ; aucun texte de statut ne change. Contrainte vérifiée sur les 31 références. Un piège de code est à éviter.
5. Fay-Feuer : on cite Nonomiya (2026), éq. (1)-(2), et le package `asht` 1.0.3, écrit par M. P. Fay. L'original n'est cité qu'au travers d'eux.
6. Le jeu du § 1.4 est **introuvable**. Un jeu neuf est donné au § 6, calculé à la main et recoupé.
7. Statut : **résultat asymptotique**. E2.20 n'est pas à amender.
8. Montant invalide : exclure **la ligne**, pas la tête.
9. Date de mesure : **modalité fermée**, avec refus nommé de « à la sortie ou à l'extraction ».

## 1. Rachat : refus en v1 confirmé (M1187)

- **La variance n'est pas spécifiée.** Sous l'unité contrat, les carrés se somment par contrat, donc en supposant indépendants les contrats d'une même tête. **[V]** (`par_tete.R`, 2,5 contrats par tête, 4 000 réplications) Variance estimée / variance réelle :

| Part des têtes qui rachètent tout ensemble | Rapport |
|---|---|
| 0 % | 1,11 (tirage binomial) |
| 30 % | 0,75 |
| 100 % | 0,45 |

- **Un montant constant y est peu réaliste [H].** L'épargne évolue, et un rachat partiel est un événement en montant que le moteur ne représente pas.
- Aucune source lue ne fonde une forme pour ce cas.

Texte du refus `ponderation_transition_contrat` : « Rôle « montant » non pris en charge sous une transition du contrat (en cours -> racheté) : la variance d'un taux de rachat pondéré n'est pas spécifiée quand les contrats d'une même tête sont dépendants, et le montant y varie en général au cours du contrat. »

## 2. Bornes : règle exacte

**Ce que fait le moteur [V]** (`R/exposition.R`, `fenetres_observations()` ; `bornes.R`)
- L'exposition porte sur [max(entrée, début), min(sortie, B)).
- Le décès compte si début ≤ s < B, même sans exposition.
- Une ligne dont l'entrée égale la sortie est admise : seul sortie < entrée est un motif.
- Après les refus en vigueur, aucune ligne d'une tête dont le décès est compté ne finit après s.

**Règle proposée.** e_k : entrée. f_k : sortie, +∞ si en cours. s_h : date du décès compté.
- A_h = { k : e_k < s_h ≤ f_k }.
- Si A_h est vide, A_h = { k : e_k = s_h }.
- W_h = Σ_{k ∈ A_h} w_k. D^w = Σ_h W_h. V̂ = Σ_h W_h².

**Justification [D]**
- W_h est le montant en vigueur **juste avant** le décès, limite à gauche du montant exposé. C'est la condition de prévisibilité sur laquelle repose la variance (§ 2.1 de la spécification).
- Le repli garde la convention du moteur, qui compte D = 1 pour une tête entrée le jour de son décès. Sans lui, on aurait D = 1 et D^w = 0.

**Défaut de la règle à bornes fermées [V]**

| Cas | D | D^w proposé | D^w bornes fermées |
|---|---|---|---|
| Contrat remplacé le jour du décès, montants 1 | 1 | 1 | **2** |
| K9 (70) souscrit le jour du décès de T1 (150) | 1 | 150 | **220** |
| Seul contrat, entrée = décès, montant 1 | 1 | 1 | 1 |
| Second contrat (5) clos le jour du décès, premier de 1 | 1 | 6 | 6 |
| Second contrat (5) clos la veille | 1 | 1 | 1 |

Avec des contrats annuels renouvelés à date fixe, les bornes fermées doubleraient les décès du jour d'échéance, soit environ 1/365 des décès **[D, décès uniformes dans l'année]**.

**Décès le jour de l'anniversaire [V]** : le décès tombe dans la cellule suivante, où la tête n'a aucune exposition. Le plus grand montant doit donc aussi couvrir les têtes décédées dans la cellule (§ 3).

## 3. Tolérance et plus grand montant

**[V]** `tolerance.R` : 100 000 têtes, un contrat coupé en deux contrats successifs, 49 cellules.

| Grandeur, à montants 1 et un contrat à la fois | Critère | Mesure |
|---|---|---|
| Exposition pondérée en jours, D^w, V̂, w_M | égalité stricte des valeurs | jours identiques |
| Exposition centrale pondérée | 1e-12 en relatif | écart maximal 8,7e-15 ; 3 cellules sur 49 égales au bit |

- Un seul contrat par tête, même ordre des lignes : identique au bit. Lignes permutées : 4,9e-15. Le critère « sans tolérance » de la spécification dépend donc de l'ordre de sommation ; 1e-12 vaut pour tous les cas.
- Montants × 2¹⁰ : taux et bornes identiques au bit **[V]**. × 100 : 5,6e-16.

**w_M à redéfinir.** La spécification prend le total des contrats exposés dans la cellule. Une tête à deux contrats successifs de 1 aurait alors w_M = 2, et l'identité des bornes serait fausse. Définition proposée :

> w_M(c) = max( plus grand montant en vigueur à un même instant, sur les têtes et les jours exposés de la cellule c ; plus grand W_h des têtes décédées dans c ).

- **Appui [D]** : une tête est une suite de paliers de montant constant ; chaque palier est un terme de la somme pondérée de Poisson. Le « plus grand poids » de la formule est donc le plus grand palier.
- **Effet possible sur le coût [H]** : le maximum par cellule se lit sur les paliers, sans regroupement tête × cellule.

## 4. #622 : rendre le relevé

**Décision : le relevé est présent sous les trois recettes.** C'est déjà la règle sous les lignes, où il vaut `NA` sans `id_tete`. Retirer la citation obligerait à faire dépendre de la recette des textes formés à l'installation, dans cinq modules.

| Configuration | `tetes_multi_contrats` |
|---|---|
| Lignes, avec ou sans `id_tete` | inchangé (valeur ou `NA`) |
| Stocks, décès, deux identifiants | inchangé (valeur) |
| Stocks, rachat, deux identifiants | **valeur** (têtes d'au moins deux contrats conservés) |
| Stocks, `id_contrat` seul, deux transitions | **`NA_integer_`** |
| Stocks, `id_tete` seul, décès | **`NA_integer_`** (contrats non identifiés) |
| Stocks, `id_tete` seul, rachat | sans objet : refus `identifiant_inadapte` |
| Agrégats | **`NA_integer_`** |

**Textes de statut : inchangés dans toutes les configurations.** Exemple : « … ; relevé tetes_multi_contrats de l'étape donnees) ». Commentaire de code et documentation à ajouter : « `NA` : nombre de têtes à plusieurs contrats non déterminable avec les identifiants déclarés. »

**Piège [V].** Ajouter ce seul relevé change des avertissements. `releves$tetes` (`R/donnees.R:3011` et `:3110`) est lu avec correspondance partielle, donc trouve `tetes_multi_contrats`. « unité(s) vue(s) » devient alors « contrat(s) vu(s) » sous un seul identifiant et sous le rachat. Il faut écrire `releves[["tetes"]]` aux deux endroits. Ne pas ajouter le relevé `tetes`, qui sert de marqueur de réunion par tête.

**Contrainte vérifiée [V]** (`refs.R`, `comparer.R` ; prototype dans ma copie)
- R1 à R31 construites avec et sans la correction : 28 identiques au bit.
- **R13, R14 et R17 seules changent** : une ligne ajoutée, `etapes/donnees/diagnostics/releves/tetes_multi_contrats = NA` (entier), et `releves/@noms` avec un nom de plus. Aucune autre valeur ne diffère. Les empreintes `resultat` et `code`, masquées dans les références, sont hors comparaison.
- Quatre fichiers de tests concernés, 1 175 tests : 0 échec avant, **2 après**. Ce sont deux tests #190 de `test_stocks_successifs.R`, à adapter (liste des noms de relevés ; égalité des relevés sous le rachat, hors relevés de têtes).
- La batterie unitaire entière n'a pas abouti (arrêt à 580 s) : **[NV]**.

**Visa d'`actuary` : accordé sur cette forme**, sous réserve du tableau avant / après produit sur la CI.

> *Commentaire prêt pour #622 — Rédigé par l'agent actuary (IA).*
> Solution : `tetes_multi_contrats` est rendu sous les trois recettes. Valeur si les deux identifiants sont déclarés (rachat compris) ; `NA_integer_` sous un seul identifiant et sous les agrégats. Aucun texte de statut ne change. `tetes` n'est pas ajouté. Lire `releves[["tetes"]]` et non `releves$tetes` (`R/donnees.R:3011`, `:3110`) : la correspondance partielle changerait des avertissements.
> Critères : (1) sous les trois recettes, les deux transitions et chaque jeu d'identifiants admis, le relevé existe dès qu'un texte le cite ; (2) avertissements inchangés, testés sous `id_tete` seul, `id_contrat` seul et rachat à deux identifiants ; (3) R13, R14 et R17 seules changent, d'une ligne et d'un nom, sans aucun nombre d'estimation.

## 5. Fay-Feuer : sources et formule

| Source | Statut | Ce qu'on peut lui faire dire |
|---|---|---|
| Nonomiya, arXiv:2612.07978v2, éq. (1)-(2), p. 2 ; SHA-256 `a8edaf19…84ed4c` | **lue** ; prépublication | formule ; maximum pris sur toutes les cellules, « including those with zero counts » ; borne inférieure 0 si y = 0 ; égalité avec Garwood à poids égaux ; prudence réfutée |
| `asht` 1.0.3, CRAN, 20/08/2025, `wspoissonTest`, `wmtype = "max"` ; auteur M. P. Fay ; SHA-256 de l'archive `58057bbd…f89c6` | **aide et code lus**, fonction exécutée | mise en œuvre de référence |
| Fay et Feuer (1997), *Statistics in Medicine* 16, 791-801 | **non lue** (hôte refusé par le réseau) | « cité d'après » seulement |
| Fay et Kim (2017), Tiwari et al. (2006), Ng et al. (2008) | **non lues** | rien, hors ce qu'en dit l'aide d'`asht` |

- **Ne pas reprendre** la phrase de l'aide selon laquelle la méthode paraît tenir le niveau quels que soient les poids : Nonomiya la réfute.
- **Java [V]** : 64 dépendances récursives d'`asht`, dont `ggplot2` et `testthat` ; `rJava` n'y figure pas. La version courante de `codetools`, dans cette chaîne, exige R ≥ 4.7 : le relevé se produira sur un R récent.
- J'ai évalué la seule fonction `wspoissonTest`, dans mon bloc-notes, sans installer le package ni produire de relevé du projet.

**Formule retenue.** Niveau 1 − α. y = D^w, v = V̂ = Σ W_h², w = w_M, E = E^w > 0. G⁻¹(p ; a, b) : quantile d'ordre p de la loi gamma de forme a et d'échelle b (moyenne ab, variance ab²).

- Borne inférieure = G⁻¹(α/2 ; y²/v, v/y) / E si D ≥ 1 ; **0 si D = 0**.
- Borne supérieure = G⁻¹(1 − α/2 ; (y + w)²/(v + w²), (v + w²)/(y + w)) / E.
- **D = 0** : borne supérieure = −ln(α/2) · w_M / E, soit 3,6889 w_M / E à 95 %.
- **E = 0** : aucun taux ni borne ; états existants `exposition_nulle` ou `evenement_sans_exposition`.
- Probabilité et ses bornes : image par 1 − exp(−·).
- En R : `qgamma(alpha/2, …, lower.tail = FALSE)` pour la borne supérieure, comme `R/brut.R:474`.

**Asymptotique log-normal** : (y/E) · exp(∓ z √v / y) ; non défini à D = 0.

**[V]** À montants égaux, les bornes sont celles du moteur (écart 0 sur le jeu du § 6). À montants inégaux, elles sont recoupées par la forme khi-deux, par intégration de la densité et par `asht` : écarts relatifs ≤ 1,6e-15.

## 6. Jeu d'exemple

**Le jeu d'origine ne peut pas être retrouvé** : il n'est ni dans le dépôt, ni dans l'issue, ni dans les fichiers de la session. Ses valeurs (38,486 et 42,401) ne sont donc plus vérifiables et doivent sortir des critères. **Le jeu ci-dessous est neuf.**

Toutes les naissances au 01/01/1970. Période 01/01/2021 – 31/12/2022, délai 0, transition vivant → décédé, `plus_fine`, sans `par_annee`. L'âge 51 est donc l'année 2021 et l'âge 52 l'année 2022, de 365 jours chacune.

```r
JEU <- data.frame(
  contrat = c("K1","K2","K3","K4","K5","K6","K7","K8"),
  tete = c("T1","T1","T2","T2","T3","T4","T5","T6"),
  naissance = as.Date(rep("1970-01-01", 8)),
  entree = as.Date(c("2021-01-01","2021-07-01","2021-01-01","2021-10-01",
                     "2021-01-01","2021-04-01","2022-01-01","2021-01-01")),
  sortie = as.Date(c("2022-07-01","2022-07-01","2021-10-01",NA,NA,
                     "2021-09-01","2022-10-01","2022-04-01")),
  cause = c("deces","deces","rachat","en_cours","en_cours","deces","deces","rachat"),
  montant = c(100, 50, 200, 80, 10, 40, 1000, 240))
```

**Calcul à la main, en jours**

| | Âge 51 | Âge 52 |
|---|---|---|
| Par tête | 365+365+365+153+365 = **1 613** | 181+365+365+273+90 = **1 274** |
| Montants 1, par contrat | 365+184+273+92+365+153+365 = **1 797** | 181+181+365+365+273+90 = **1 455** |
| Montants du jeu | 36 500+9 200+54 600+7 360+3 650+6 120+87 600 = **205 030** | 18 100+9 050+29 200+3 650+273 000+21 600 = **354 600** |
| D | 1 (T4) | 2 (T1, T5) |
| D^w, montants 1 | 1 | 2 + 1 = 3 |
| D^w | 40 | 150 + 1 000 = 1 150 |
| Σ carrés **par tête** | 1 600 | 22 500 + 1 000 000 = **1 022 500** (1 012 500 par contrat : faux) |
| w_M instantané | **240** (T6 ; la somme de T2 donnerait 280 : faux) | 1 000 |

Totaux : D = 3 ; E^c = 2 887/365 = 7,909589 ; à montants 1, D^w = 4 et E^w = 3 252/365 = 8,909589. **[V]** 1 613, 1 274 et D = 1, 2 sont rendus par `construire_table()`.

| Attendu (95 %) | Âge 51 | Âge 52 |
|---|---|---|
| Taux | 14 600/205 030 = 0,0712090913525 | 419 750/354 600 = 1,18372814439 |
| Probabilité | 0,0687328481393 | 0,693864708112 |
| Fay-Feuer, inf. | 0,0018028581016 | 0,06108092825 |
| Fay-Feuer, sup. | 1,63386770051 | 5,86699558391 |
| Log-normal, inf. | 0,0100307614191 | 0,211249683294 |
| Log-normal, sup. | 0,505518422718 | 6,63296767109 |

**Variante, jour du décès** : ajouter K9, tête T1, entrée et sortie le 01/07/2022, décès, montant 70. Rien ne change.

## 7. Statut : résultat asymptotique, E2.20 inchangée

**[D]** Pour des décès de Poisson indépendants à exposition fixe, soit Var = Σ W² μE. Si w_M²/Var → 0 :
- le théorème central limite s'applique (rapport de Lyapunov ≤ w_M/√Var) ;
- V̂/Var → 1, car Var(V̂) ≤ w_M² · Var ;
- v/y² → 0, car Var ≤ w_M · E[y], donc la loi gamma devient normale ;
- la correction w_M/√Var disparaît.

La couverture tend donc vers le niveau nominal. L'extension au modèle de survie, par le théorème central limite des martingales, est esquissée et non rédigée **[H]**.

**[V]** `divers.R`, 1 % de montants 100 et 99 % de montants 1, 400 000 réplications, EMC ≈ 0,03 (jusqu'à 0,08 à 61 %) :

| Décès attendus | w_M²/Var | Fay-Feuer | Log-normal |
|---|---|---|---|
| 100 | 0,99 | 99,50 | 61,24 |
| 1 000 | 0,099 | 96,06 | 93,85 |
| 10 000 | 0,010 | 95,47 | 94,84 |
| 100 000 | 0,001 | 95,11 | 94,92 |

**À dire au rapport : ce régime peut n'être jamais atteint.** Avec des montants de Pareto 1,2 et 5 % de décès, w_M²/Var reste entre 8 et 11 de 10⁴ à 10⁶ têtes **[V]**. Les deux colonnes ont donc le même statut et la même condition, mais des défauts opposés à effectif fini. Restituer **w_M²/v** par cellule, sans seuil **[H]** : le nombre effectif de décès y²/v est trompeur tant qu'aucun gros montant n'est décédé.

**Textes de statut prêts**
- *Taux pondéré* : « estimateur des moments (équation d'estimation) : D^w / E^w ; convergent pour la moyenne des intensités pondérée par les montants exposés ; ce n'est pas un maximum de vraisemblance ».
- *Fay-Feuer* : « asymptotique (plus grand montant au carré négligeable devant la variance de D^w) : quantiles gamma de mêmes moyenne et variance estimées, borne supérieure augmentée du plus grand montant ; à montants égaux, coïncide avec l'intervalle de Poisson usuel ; hors de ce régime, couverture non garantie, le plus souvent supérieure au niveau en simulation, des cas de couverture inférieure étant connus ; têtes supposées indépendantes ».
- *Log-normal* : « asymptotique (même condition) ; non défini à D = 0 ; hors de ce régime, l'intervalle peut être beaucoup trop étroit quand les montants sont dispersés (constat de simulation) ; têtes supposées indépendantes ».
- *Sans `id_tete`*, à ajouter : « carrés sommés par contrat : variance sous-estimée si une tête a plusieurs contrats ».

Noms de colonnes conseillés : `borne_inf_fay_feuer` et `borne_sup_fay_feuer`. « approchee » opposerait à tort cette borne à une borne asymptotique.

**Annotation d'E2.8 (après acceptation de l'ADR)** : « Pour un taux pondéré par les montants, deux intervalles sont restitués côte à côte, tous deux de statut asymptotique (E2.20) : gamma de Fay-Feuer et log-normal (M1183). Aucun n'est dit exact ni de couverture au moins égale au niveau. Les carrés sont sommés par tête. »

## 8. Montant invalide : exclure la ligne

**[D]** Si l'invalidité est sans lien avec le décès, au taux p par ligne, exclure la ligne multiplie D^w et E^w par (1 − p) en espérance : la cible ne change pas. Exclure la tête garde une tête à k contrats avec la probabilité (1 − p)^k : les têtes à plusieurs contrats sont sous-représentées.

**[V]** `exclusion.R`, 40 × 200 000 têtes, intensité décroissante avec le nombre de contrats. Taux / cible :

| Invalidité | Sans exclusion | Ligne | Tête | Exposition perdue (ligne / tête) |
|---|---|---|---|---|
| 5 % au hasard | 0,997 | 0,998 | 1,008 | 5,0 % / 8,7 % |
| 30 % des contrats décédés, 2 % des autres | 0,994 | **0,713** | **0,630** | 2,4 % / 4,1 % |

EMC de 0,003 à 0,004.

**Conséquences**
- Le vrai danger est un montant invalide **lié au décès**, par exemple remis à zéro au règlement du sinistre. Aucune des deux règles ne le corrige. Le moteur doit donc restituer, par motif de montant, les lignes exclues et celles qui finissent par un décès, face aux mêmes nombres sur toutes les lignes.
- **Avertissement `exclusion_montant`** : « Exclusion sur le montant : %d ligne(s) sur %d, dont %d terminée(s) par un décès sur %d. Si les montants invalides sont plus fréquents parmi les contrats dont l'assuré est décédé, les taux pondérés et non pondérés sont sous-estimés ; l'étape importance_exclusions, refusée sous le rôle montant, ne le mesure pas. »
- **Contrôles de tête** : une ligne sans autre défaut que son montant doit **rester dans l'évaluation des motifs de tête**, car ses dates et sa cause sont valides. Sinon une incohérence devient invisible. **[V]** (`bornes.R`) Un contrat décédé et un second encore en cours sont refusés. Si la ligne du décès porte un motif de ligne exclu, la construction passe, D = 0, et la tête reste exposée après son décès.
- Ce dernier comportement existe déjà pour les autres motifs de ligne. Je n'ai pas cherché s'il a été décidé **[NV]**.

## 9. Date de mesure : modalité fermée

Définition au plan, sans valeur par défaut :
- `nature` : texte libre non vide (capital décès, rente annuelle…).
- `reassurance` : `brut` ou `net`.
- `date_mesure` :

| Valeur | Sens | Sort |
|---|---|---|
| `constant` | montant qui ne varie pas pendant le contrat | admis |
| `entree_contrat` | montant à la date d'entrée du contrat | admis |
| `debut_observation` | montant à la plus tardive de l'entrée et du début de la période | admis |
| `sortie_ou_extraction` | montant à la sortie, au décès ou à l'extraction | **refus `montant_mesure_apres_debut`** |
| autre | — | refus `date_mesure_inconnue` |

Les trois valeurs admises sont connues au plus tard au début de l'exposition : c'est la condition de prévisibilité. M1184 est respectée. Le moteur **ne peut pas vérifier** la déclaration : l'inscrire en « hypothèse déclarée, non vérifiable par le moteur ».

Texte du refus : « Montant mesuré à la sortie ou à l'extraction : le montant dépend alors de la durée observée et le taux pondéré est biaisé (de l'ordre de −20 % pour des montants revalorisés de 5 % par an sur dix ans, +29 % s'ils baissent de 5 % par an, à intensité 0,02). Déclarer le montant à l'entrée du contrat ou au début de l'observation ; si le montant ne varie pas, déclarer « constant ». »

## 10. Mesures de contrôle

**Couverture à 95 %** (`couverture.R`, `medianes.R`) : 40 000 réplications, 20 000 têtes, taux indépendant du montant, deux graines.

| Montants, décès attendus | FF spéc. | FF remesuré | LOG spéc. | LOG remesuré | EMC FF / LOG |
|---|---|---|---|---|---|
| égaux, 100 (valeurs exactes) | 95,7 | **95,47** | 95,2 | **94,91** | 0 |
| log-normaux σ = 1, 10 | 99,3 | 99,26 ; 99,26 | 89,8 | 89,84 ; 89,70 | 0,04 / 0,15 |
| σ = 1, 100 | 98,9 | 98,74 ; 98,78 | 93,9 | 93,73 ; 93,91 | 0,06 / 0,12 |
| σ = 1, 1 000 | 98,0 | 98,10 | 94,9 | 94,90 | 0,07 / 0,11 |
| σ = 2, 100 | 99,7 | 99,77 ; 99,75 | 80,6 | 80,68 ; 80,91 | 0,02 / 0,20 |
| σ = 2, 1 000 | 99,6 | 99,64 ; 99,60 | 88,4 | 88,41 ; 88,59 | 0,03 / 0,16 |
| **Pareto 1,2, 100** | 99,9 | 99,89 ; 99,93 | **65,1** | 64,70 ; 65,06 | 0,02 / 0,24 |
| Pareto 1,2, 1 000 | 99,9 | 99,94 ; 99,91 | 71,3 | 70,68 ; 71,00 | 0,01 / 0,23 |
| **1 % à 100, 30** | 99,7 | 99,66 ; 99,67 | **22,5** | 22,88 ; 22,63 | 0,03 / 0,21 |

- **Minimum de 95,0 % [V]** : retrouvé à montants égaux, 95,04 % exact à 300 décès attendus.
- **Deux montants dans un rapport 1 à 100 jusqu'à 1 à 10 000** : minimum 95,22 % (sommation, `couv_exact.R`).
- **Taux croissant avec le montant (g = 0,3), 20 000 réplications** : Fay-Feuer au minimum 95,8 (spéc. 96,0, EMC 0,14). Version étroite écartée : 78,2 (spéc. 78,2).
- **Largeurs** : celles de la spécification sont des **médianes**, ce qu'elle ne dit pas. La moyenne du log-normal est de 1,95 pour Pareto à 100 décès, contre 0,69 en médiane.

**Montant relevé à la sortie** (`montant_date.R`, `variantes_date.R`)

| 5 % par an | Taux / μ, théorie | Biais |
|---|---|---|
| taux continu (retrouve le 0,792 de la spécification) | 0,7921 | −20,8 % |
| taux annuel composé | 0,7964 ; simulation 0,7963 (EMC 0,0008) | −20,4 % |

Montant à l'entrée ou courant : 0,9999 (EMC 0,001).

**Carrés par contrat** (`par_tete.R`, plan de simulation différent de la spécification) : variance estimée / réelle 0,39 et couverture log-normale 78,2 % ; par tête, 1,01 et 95,2 %. Même sens que la spécification (0,55 et 83,7 %).

## 11. Textes de remplacement pour les issues

**#626**
- *À faire*, plus grand montant : définition du § 3. Événements pondérés : règle du § 2. Définition du montant : § 9. Refus : §§ 1 et 9.
- *Critère 2* : « Jeu du § 6 de l'avis (0′), qui remplace celui de la spécification, perdu : D = 1 et 2 ; à montants 1, exposition pondérée 1 797 et 1 455 jours, D^w = 1 et 3 ; aux montants du jeu, 205 030 et 354 600 jours, D^w = 40 et 1 150, somme des carrés 1 600 et 1 022 500, plus grand montant 240 et 1 000. »
- *Critère 2 bis* : « Les cinq cas du tableau du § 2, plus un décès le jour de l'anniversaire : plus grand montant au moins égal à celui de la tête décédée. »
- *Critère 3* : « Un contrat par tête à la fois, contrats successifs compris, montant 1 : jours pondérés, D^w, somme des carrés et plus grand montant strictement égaux en valeur (D, D et 1 pour les trois derniers, dans une cellule exposée) ; exposition centrale pondérée à 1e-12 en relatif. »
- *Critère 7* : « La règle d'exclusion écarte la ligne seule ; les autres contrats de la tête restent. Une ligne dont le seul défaut est le montant reste dans l'évaluation des motifs de tête. Avertissement `exclusion_montant` avec ses quatre nombres. »

**#627**
- Statuts et noms de colonnes : § 7. Formule : § 5. Ajouter w_M²/v aux grandeurs restituées.
- *Critère 1* : « Montant 1, un contrat par tête **à la fois** : … à 1e-12 en relatif. »
- *Critères 3 et 4* : valeurs du § 6 ; somme des carrés 1 022 500, et non 1 012 500.
- *Critère 5* : « borne supérieure égale à −ln(α/2) · w_M / E^w ».
- *Critère 6* : remplacer « exact » par « dit exact pour un taux pondéré ».
- *Critère 7* : comparer aux valeurs du § 10. Un écart n'arrête la tâche que s'il dépasse 3 EMC de la différence : au seuil de 2, un écart fortuit est probable sur une vingtaine de points.

**ADR 0027** : §§ 2, 3, 5, 7, 8 et 9. Il doit aussi décider du port de l'identifiant de tête et des paliers de montant.

## 12. Question pour le mainteneur (non bloquante)

**Verser l'article original de Fay et Feuer (1997) ?** Il est au catalogue du CDC (`wonder.cdc.gov/controller/pdf/FayFeuerConfidenceIntervals.pdf`), mais le réseau de la session refuse cet hôte.
- (a) Vous le téléchargez et le déposez *(recommandé)* : la documentation pourra le citer directement.
- (b) On s'en passe : citation « d'après Nonomiya (2026) et le package `asht` ».

Le code peut avancer dans les deux cas.

## 13. Limites

- Niveau 95 % seulement, cellules isolées, têtes indépendantes.
- Les cas de #622 autres que la base et l'étape `brut` (homogénéité, validation sous rachat) ne sont pas exécutés ; ils citent le même relevé, désormais présent.
- Temps de calcul des paliers non mesuré.
- Aide d'`asht` : elle dit que son exemple vient du tableau II de l'article. Égalité avec l'article non vérifiée.

## Retour

- **Statut** : `complet` pour les neuf questions et le contrôle ; l'original de Fay et Feuer reste non lu.
- **Résultat** : M1183, M1184 et M1187 confirmées. Trois corrections de la spécification : bornes, plus grand montant, jeu d'exemple. #622 tranchée et visée. E2.20 inchangée.
- **Preuves**
  - *Vérifiées* : toutes les mesures marquées [V] ; Nonomiya p. 1-2 ; aide et code d'`asht` ; dépendances d'`asht`.
  - *Hypothèses* : convention du § 2 (choix justifié, sans source citée) ; w_M²/v restitué ; extension du § 7 au modèle de survie ; effet des paliers sur le coût.
  - *Non vérifiées* : batterie unitaire complète avec la correction de #622 ; décision antérieure sur les motifs de tête ; effet sur la plateforme de référence.
- **Informations manquantes** : Fay et Feuer (1997) ; scripts et jeu d'origine de la spécification.
- **Décisions non résolues** : question du § 12 (mainteneur) ; port des paliers et lieu des hypothèses déclarées (ADR 0027, `architect`).
- **Critères déclenchés** : changement de résultat (R13, R14 et R17, structure seule, visa donné) ; un point de contrôle à 2,6 EMC, signalé au § 0 ; source primaire non disponible (problème de documentation, pas de double lecture).
- **Prochaine action recommandée** : porter les textes du § 11 dans #626 et #627 et le commentaire du § 4 dans #622, puis lancer l'ADR 0027.

**Commandes** : `LC_ALL=C.UTF-8 Rscript <script>`, scripts dans `/tmp/claude-0/s/865431576882/scratchpad/actuary0/scripts/` : `ff.R`, `couverture.R`, `couv_exact.R`, `medianes.R`, `spd.R`, `montant_date.R`, `variantes_date.R`, `par_tete.R`, `exclusion.R`, `base.R`, `jeu.R`, `bornes.R`, `tolerance.R`, `divers.R`, `deps_asht.R`, `m622_lib.R`, `avert622.R`, `refs.R`, `comparer.R`. Prototype de #622 : `/tmp/claude-0/s/865431576882/scratchpad/actuary0/src1/R/donnees.R`. **Ces fichiers disparaissent avec le conteneur** : verser au moins `ff.R`, `couverture.R`, `couv_exact.R` et `montant_date.R` sous `tests/mesures/` à l'étape (4), pour ne pas répéter la perte de la spécification.

Sources :
- [Nonomiya (2026), arXiv:2612.07978](https://arxiv.org/pdf/2612.07978)
- [Package asht, CRAN](https://cloud.r-project.org/web/packages/asht/index.html)
- [Fay et Feuer (1997), notice PubMed, repérée et non lue](https://pubmed.ncbi.nlm.nih.gov/9131766/)

## Annexe : scripts

### `ff.R`

```r
# Fay-Feuer et log-normal asymptotique ; y, v, wM vectoriels ; bornes de la somme (a diviser par E^w)
qg <- function(p, m, s2) qgamma(p, shape = m^2/s2, scale = s2/m)
ff <- function(y, v, wM, niv = .95) { a <- (1 - niv)/2
  cbind(inf = ifelse(y > 0, qg(a, ifelse(y > 0, y, 1), ifelse(y > 0, v, 1)), 0), sup = qgamma(a, shape = (y+wM)^2/(v+wM^2), scale = (v+wM^2)/(y+wM), lower.tail = FALSE)) }
lg <- function(y, v, niv = .95) { z <- qnorm((1-niv)/2, lower.tail = FALSE); cbind(inf = y*exp(-z*sqrt(v)/y), sup = y*exp(z*sqrt(v)/y)) }

```

### `couverture.R`

```r
source("/tmp/claude-0/s/865431576882/scratchpad/actuary0/scripts/ff.R")
set.seed(62301L, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
n <- 20000L; u <- (seq_len(n) - .5)/n; R <- 40000L
W <- list(egaux = rep(1, n), ln1 = qlnorm(u, 0, 1), ln2 = qlnorm(u, 0, 2), pareto1.2 = (1 - u)^(-1/1.2),
          un_pct_100 = ifelse(seq_len(n) > .99*n, 100, 1))
for (nm in names(W)) cat(sprintf("%-11s CV = %.2f  wM/moyenne = %.0f\n", nm, sqrt(mean((W[[nm]]-mean(W[[nm]]))^2))/mean(W[[nm]]), max(W[[nm]])/mean(W[[nm]])))
pts <- list(c("egaux",100), c("ln1",10), c("ln1",100), c("ln1",1000), c("ln2",100), c("ln2",1000), c("pareto1.2",100), c("pareto1.2",1000), c("un_pct_100",30))
cat("Poisson, exposition fixe, taux independant du montant,", R, "replications, niveau 95 %\n")
for (p in pts) { w <- W[[p[1]]]; lam <- as.numeric(p[2]); mu <- lam*mean(w); wM <- max(w)
  y <- v <- numeric(R)
  for (b in split(seq_len(R), ceiling(seq_len(R)/2000))) { N <- rpois(length(b), lam); s <- w[sample.int(n, sum(N), TRUE)]; id <- rep.int(seq_along(b), N)
    k <- which(N > 0); r <- rowsum(cbind(s, s^2), id); y[b[k]] <- r[,1]; v[b[k]] <- r[,2] }
  F <- ff(y, v, wM); d <- y > 0; L <- matrix(NA_real_, R, 2); L[d,] <- lg(y[d], v[d])
  cf <- mean(F[,1] <= mu & mu <= F[,2]); cl <- mean(d & L[,1] <= mu & mu <= L[,2], na.rm = TRUE)
  e <- function(c) 100*sqrt(c*(1-c)/R)
  V <- lam*mean(w^2)
  cat(sprintf("%-11s lambda=%5.0f  FF %.2f (EMC %.2f)  LOG %.2f (EMC %.2f)  largeur FF %.2f LOG %.2f  wM^2/Var=%.3f\n", p[1], lam, 100*cf, e(cf), 100*cl, e(cl), mean(F[,2]-F[,1])/mu, mean((L[,2]-L[,1])[d])/mu, wM^2/V)) }

```

### `couv_exact.R`

```r
# Couverture bilaterale EXACTE (sommation) de FF : montants egaux, puis deux montants r et 1
source("/tmp/claude-0/s/865431576882/scratchpad/actuary0/scripts/ff.R")
for (l in c(3,10,30,100,300,1000)) { x <- 0:(l+20*sqrt(l)+40); F <- ff(x, x, 1); cat(sprintf("egaux lambda=%4d couverture %.3f %%\n", l, 100*sum(dpois(x,l)*(F[,1]<=l & l<=F[,2])))) }
c2 <- function(r, tS, tM, niv=.95) { a <- qpois(1e-12,tS):qpois(1-1e-12,tS); b <- 0:qpois(1-1e-13,tM); if (length(a) > 6000) { a <- unique(round(seq(min(a),max(a),length.out=6000))); pa <- diff(c(0,ppois(a,tS))) } else pa <- dpois(a,tS)
  y <- outer(r*a,b,"+"); v <- outer(r^2*a,b,"+"); F <- ff(as.vector(y),as.vector(v),1,niv); mu <- r*tS+tM; P <- as.vector(outer(pa,dpois(b,tM)))
  c(couv=100*sum(P*(F[,1]<=mu & mu<=F[,2])), nc_sup=sum(P*(F[,2]<mu))) }
print(c2(.01,300,3.45)); print(c2(.01,300,4.35,.99))
g <- c(2.5,2.8,2.95,3,3.1,3.2,3.3,3.45,3.6)
for (z in list(c(.01,300),c(.01,1000),c(.001,1000),c(.001,1e4),c(.001,3e4),c(1e-4,1e5))) { m <- sapply(g, function(t) c2(z[1],z[2],t)[1]); cat(sprintf("rapport 1:%g, %g petits deces attendus : min couverture %.2f %% (gros deces attendus %.2f)\n", 1/z[1], z[2], min(m), g[which.min(m)])) }

```

### `montant_date.R`

```r
# Biais selon la date de mesure du montant : revalorisation g, observation T ans, intensite mu, cellule unique
mu <- .02; g <- .05; T <- 10
num <- function(f) integrate(f, 0, T, rel.tol = 1e-12)$value; k <- log(1+g)
surv <- exp(-mu*T)
# sortie : poids (1+g)^min(tau,T) ; entree : 1 ; courant : (1+g)^t
th_sortie <- num(function(t) mu*exp((k-mu)*t)) / (num(function(t) mu*exp((k-mu)*t)*t) + surv*exp(k*T)*T) / mu
cat(sprintf("theorie, sortie/mu = %.4f (biais %.1f %%)\n", th_sortie, 100*(th_sortie-1)))
for (gg in c(.01,.02,.03,.05,-.05)) { kk <- log(1+gg); cat(sprintf("  revalorisation %+.0f %%/an : %.3f\n", 100*gg, num(function(t) mu*exp((kk-mu)*t))/(num(function(t) mu*exp((kk-mu)*t)*t)+surv*exp(kk*T)*T)/mu)) }
set.seed(62302L); n <- 400000L
r <- sapply(1:20, function(i) { tau <- rexp(n, mu); D <- tau < T; S <- pmin(tau, T)
  c(entree = sum(D)/sum(S), courant = sum(D*exp(k*S))/sum((exp(k*S)-1)/k), sortie = sum(D*exp(k*S))/sum(exp(k*S)*S))/mu })
cat("simulation, 20 x 400 000 tetes, taux/mu : moyenne (EMC) [ecart type d'une replication]\n")
print(round(cbind(moyenne = rowMeans(r), EMC = apply(r,1,sd)/sqrt(20), ecart_type_1 = apply(r,1,sd)), 4))

```
