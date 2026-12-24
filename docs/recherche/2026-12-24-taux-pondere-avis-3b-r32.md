# Taux pondérés au rapport figé, commit (3b) de #627, et plan R32 : avis de fond (B72)

> *Rapport de l'agent `actuary-approfondi` (IA), rendu le 24 décembre 2026 à la session de B72 (`claude/ponderation-montants`, PR #629), versé tel quel par la session, titre excepté. Les scripts cités, sous le bloc-notes de la session, ne sont pas versés.*

**Verdict**
- **(3b) : visa accordé sous une correction, C3.** Elle remplace une mention du rapport. Aucun nombre ne change, et je n'ai pas à revoir (3b) si le texte est repris à la lettre.
- **R32 : loi des montants, 23 clés à 1e-12 et trois exceptions confirmées**, sous une correction de commentaire, C4. Le visa de la référence elle-même se donne sur le fichier produit par la CI.

Marques : **[V]** mesuré, **[D]** démontré. Mesures sous R 4.3.3, sur les moteurs installés à part, hors plateforme de référence. Aucune batterie relancée, dépôt non modifié.

## 1. (3b) : les quatre mentions du rapport

J'ai rendu quatre rapports du jeu du § 6 : segmenté par sexe ou non, avec et sans `id_tete`. Chaque mention apparaît une fois et à sa place [V]. `ponderation_homogeneite` n'apparaît que sous segmentation.

| Mention | Verdict |
|---|---|
| `ponderation_brut` | vraie dans les quatre cas |
| `ponderation_intervalles` | **fausse sans `id_tete`** dès qu'une tête a plusieurs contrats : C3 |
| `ponderation_concentration` | vraie dans les quatre cas |
| `ponderation_homogeneite` | vraie. Sans le rôle, `homogeneite` s'exécute avec et sans `id_tete`, et l'exclusion `montant_manquant` reste admise au plan [V] |

### C3 (exigée)
La mention dit sans condition que la couverture tend vers le niveau. Ce n'est vrai que pour des unités indépendantes. Mon texte d'origine avait ce défaut ; le codeur l'a repris fidèlement.

Mesure [V] : montants égaux, deux contrats par tête clos par le même décès, 100 000 réplications, niveau 95 %.

| Têtes décédées attendues | Carrés par contrat : Fay-Feuer / log-normal | Carrés par tête |
|---|---|---|
| 100 | 83,9 / 82,4 | 95,5 / 95,0 |
| 1 000 | 83,7 / 83,2 | 95,2 / 94,9 |
| 10 000 | **83,6 / 83,4** | 95,2 / 95,0 |

La couverture ne remonte pas quand la base grandit. Texte complet de remplacement :

```r
  ponderation_intervalles = paste(
    "Intervalles des taux pondérés : deux intervalles côte à côte, tous deux de statut asymptotique, gamma de",
    "Fay-Feuer (borne_inf_fay_feuer, borne_sup_fay_feuer) et log-normal (borne_inf_asymptotique,",
    "borne_sup_asymptotique). Si les unités d'observation sont indépendantes, leur couverture tend vers le niveau",
    "quand le carré du plus grand montant devient négligeable devant la variance de D^w. Ce régime peut n'être pas",
    "atteint, même sur une grande base, quand quelques montants dominent. La couverture n'est alors garantie pour",
    "aucun des deux, et leurs défauts sont opposés (constats de simulation) : l'intervalle de Fay-Feuer est le plus",
    "souvent trop large, l'intervalle log-normal peut être beaucoup trop étroit. Lire concentration_montant avant",
    "les bornes. Sans identifiant de tête, les carrés sont sommés par contrat : si une tête a plusieurs contrats,",
    "les deux intervalles sont trop étroits, même dans ce régime."),
```

- Seuls `MD5_MENTIONS_RAPPORT` et son commentaire sont à recalculer. Le nombre d'entrées reste 183.
- Le texte n'emploie ni le marqueur « unités d'observation indépendantes » ni un mot interdit.

## 2. Critère 8 : conforme à la spécification

- Le jeu, les graines, le plan, la cible, la sélection des cellules, les seuils et le témoin sont ceux que j'ai fixés. Seul K = 74 est écrit en dur, comme prévu.
- **Z : le codeur a raison.** La valeur est −0,13346, donc −0,133. Mon −0,134 venait d'un second arrondi, fait sur −0,1335. À corriger par une note dans l'avis versé (`7155ee6`).
- Les autres valeurs sont retrouvées [V] : 8 563 décès, 2 cellules hors de Fay-Feuer, 4 hors du log-normal, témoins −7,47 et 7,20.

## 3. R32

### Loi des montants : elle convient
Construction du prototype, environ 2 s [V] :

| Constat | Valeur |
|---|---|
| Cellules ; sans événement ; décès | 149 ; 12 ; 4 228 |
| `concentration_montant` | de 0,18 à 40 000 ; 80 cellules au-dessus de 1, 56 au-dessous, 1 égale à 1 |
| `deces_effectifs` | de 1 à 25,5 |
| `montant_maximal` | 10 000, 50 000 ou 200 000 selon la cellule |
| Total des jours pondérés | 2,15e12, très loin de 2^53 |
| Total D^w ; total des carrés | 51 110 000 ; 4,41313e12 |
| Loi vraie retrouvée | Z = −0,78 |

- Les deux régimes, les `NA` à D = 0 et la conversion d'une colonne `integer` sont couverts.
- La table `poisson` est `identical()` à celle de la construction sans le rôle, sur ce jeu [V].
- **Non couverts par R32, et à écrire dans l'annotation** : la somme par tête (un contrat par tête dans ce jeu) et les états `exposition_nulle` et `evenement_sans_exposition`. Les tests unitaires les couvrent. Changer de jeu ne se justifie pas.

### 23 clés à 1e-12 : confirmées
- Les 23 clés du prototype sont les 23 chemins `double` pondérés, et aucun chemin n'est sans tolérance [V].
- **12 permutations des lignes** : écart relatif maximal **4,9e-15**, soit une marge d'environ 200 sous la tolérance. 11 grandeurs sont identiques au bit : jours pondérés, D^w, carrés, plus grand montant, concentration, nombre effectif et les deux totaux [V].
- **Pourquoi pas la classe exacte** pour ces 11 grandeurs : leur identité tient aux montants entiers de R32, pas au calcul. La clé vaut pour tout plan futur.
- **Rien n'est masqué dans les cellules de R32** : 1e-12 du plus grand total de jours d'une cellule (2,1e10) vaut 0,02, donc un écart d'une unité est vu.

### Trois exceptions de dénombrement : confirmées
Ces trois chemins `evenements_ponderes` portent des sommes de montants, en `double`, que seul leur nom fait ressembler à un décompte :
- `etapes/exposition/resultat/exposition/…`
- `etapes/exposition/diagnostics/…`
- `etapes/brut/resultat/poisson_pondere/…`

### C4 (exigée, commentaire seul)
Le prototype insère les 23 clés sous le commentaire de #496, qui les attribuerait à une décision du mainteneur et à une mesure qui ne les concernent pas. Remettre ce commentaire au-dessus de `brut/resultat/poisson/exposition_centrale`, et placer les 23 clés avant lui, sous celui-ci :

```r
  # 1e-12 : grandeurs pondérées par les montants (R32, #627 ; ADR 0027, point
  # 11.2 ; avis d'actuary-approfondi des 23 et 24/12/2026) : sommes d'un grand
  # nombre de termes et fonctions spéciales. Sous des montants entiers, onze de
  # ces grandeurs sont exactes ; la clé vaut aussi pour des montants non entiers.
```

### Conditions du visa de R32 à (R)
- 279 grandeurs, 149 cellules, 4 228 décès, et les deux totaux du tableau (D^w et carrés).
- Total des jours pondérés : 2 152 127 475 000 exactement.
- `fiche/version_fiche` = 8, aucune table finale, seul avertissement attendu : `fenetres_vides`.
- R1 à R31 : aucun autre écart que ceux déjà visés (script `cmp.py`).

## 4. Annotation de l'ADR 0009 à (R)

Texte pour `architect`. Les champs entre crochets se remplissent après l'exécution.

> ## Annotation du [date] — points 3.4, 4.3 et 9.6, (f) : plan R32 (taux bruts pondérés par les montants) ; 23 clés nouvelles de `TOLERANCES` (466 → 489) ; trois exceptions de dénombrement ; `paliers` écrit par empreinte (#627)
>
> **(a) Point 4.3 : un plan nouveau.** **R32** : jeu de `jeu_reference()` (R1), auquel s'ajoute une colonne de montants entiers, 1 000, 5 000, 10 000, 50 000 et 200 000, de probabilités 0,4, 0,3, 0,2, 0,08 et 0,02, tirée sous la graine 22510001 sans lire les durées ni les causes de sortie ; étapes `donnees`, `exposition` et `brut`, estimateur `poisson` ; ni table finale, ni verdict. R32 fige les cinq colonnes pondérées de l'exposition et la table `poisson_pondere`, dans des cellules où `concentration_montant` va de 0,18 à 40 000 et dans 12 cellules sans événement. Elle ne fige ni la somme des montants par tête (un contrat par tête dans ce jeu), ni les états `exposition_nulle` et `evenement_sans_exposition` : les tests unitaires les couvrent.
>
> **(b) Point 3.4 : `TOLERANCES`, 466 → 489 clés**, 23 nouvelles, toutes à 1e-12, 0 retirée, 0 reclassée : les cinq colonnes pondérées de `exposition/resultat/exposition` ; les totaux `exposition_jours_ponderee` et `evenements_ponderes` de `exposition/diagnostics` ; les seize colonnes `double` de `brut/resultat/poisson_pondere`. Décompte : exacte 161, 1e-14 41, 1e-12 181, 1e-10 29, `optimisation` 77. Motif : sommes d'un grand nombre de termes, dont l'ordre suit celui des lignes reçues, et fonctions spéciales. **Constat de mesure**, hors plateforme de référence, non une borne : sur 12 permutations des lignes de R32, écart relatif maximal 4,9e-15 ; onze des 23 grandeurs sont identiques au bit, parce que les montants de R32 sont entiers. Elles ne sont pas mises en classe exacte : la clé vaut pour tout plan, montants non entiers compris. `ECHELLES_ABSOLUES` et `CONSTATS_HORS_PLATEFORME` inchangés.
>
> **(c) Point 9.6, (f) : trois exceptions de plus à `EXCEPTIONS_DENOMBREMENT`** : `evenements_ponderes` dans la table d'exposition, dans ses diagnostics et dans `poisson_pondere`. Leur nom suit le motif des dénombrements, mais ce sont des sommes de montants, en `double`, qui peuvent n'être pas entières. La colonne `evenements` des mêmes tables reste un décompte `integer`, contrôlé.
>
> **(d) `RESUMES_PAR_EMPREINTE`** gagne `paliers`, table de volume croissant avec la base (ADR 0027, point 11.2). Les montants de R32 sont entiers pour que cette empreinte ne dépende pas de la plateforme.
>
> **(e) Création sur la CI** : exécution [n°], mode `creation`, sur `[SHA]` ; commit de référence `[SHA]` ; `SANS_REFERENCE` = `c(R32 = "#627")` à `[SHA]`, vide ensuite. Visa d'`actuary-approfondi` du [date] ; visa du mainteneur non requis (aucune table finale, aucun verdict, aucune valeur de table homologuée).
>
> **Effet sur les résultats** : aucun sur R1 à R31 du fait de R32 et de ses clés ; R32 est nouvelle. **Contrat partagé** : critère de non-régression (clés ajoutées, aucune classe existante changée).

Les régénérations de R13, R14 et R17 (#622) et des 27 références en lignes (#626) appellent leur propre paragraphe, d'après leurs tableaux déjà visés.

## Retour

- **Statut** : `complet` pour les deux points.
- **Résultat** : (3b) visé sous C3 ; critère 8 conforme ; R32 acceptée sous C4 ; annotation rédigée.
- **Preuves**
  - *Vérifiées* : tout ce qui est marqué [V]. Scripts dans `/tmp/claude-0/s/133691449169/scratchpad/actuary_3b/w/` : `r.R` et `lire.py` (rapports), `r32.R` et `f.R` (R32, couverture par contrat, permutations), `z.R` (critère 8).
  - *Hypothèses* : aucune nouvelle.
  - *Non vérifiées* : batteries avec C3 et C4 ; R32 sur la plateforme de référence ; décomptes par classe (161, 41, 181, 29, 77), repris du test du prototype et non recomptés.
- **Informations manquantes** : numéros d'exécution et SHA de l'annotation.
- **Décisions non résolues** : aucune pour le mainteneur.
- **Critères déclenchés** : contrat partagé touché (critère de non-régression, par ajout de clés). Aucun résultat existant ne change.
- **Prochaine action recommandée** :
  1. `coder-approfondi` applique C3, recalcule le MD5, puis (3b) est commité.
  2. Le prototype R32 entre à (R) avec C4 ; la CI crée la référence et je vise le fichier.
  3. `architect` porte l'annotation, et la session note la correction de Z (−0,133) dans l'avis versé.
  4. `docwriter` reprend la condition d'indépendance de C3 partout où il écrit que la couverture tend vers le niveau.
