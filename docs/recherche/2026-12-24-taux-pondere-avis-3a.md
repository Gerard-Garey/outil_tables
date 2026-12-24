# Taux de Poisson pondéré, commit (3a) de #627 : avis de fond, critère 8 et constat de couverture (B72)

> *Rapport de l'agent `actuary-approfondi` (IA), rendu le 24 décembre 2026 à la session de B72 (`claude/ponderation-montants`, PR #629), versé tel quel par la session, titre excepté. Les scripts cités, sous le bloc-notes de la session, ne sont pas versés.*

**Verdict : visa accordé sous deux corrections (C1 et C2), à faire avant le commit.** Aucun nombre produit sur une base plausible ne change. Si elles sont faites à la lettre, je n'ai pas à revoir (3a).

Marques : **[V]** mesuré, **[D]** démontré, **[NV]** non vérifié. Mesures sous R 4.3.3, sur le moteur de la copie installé à part, hors plateforme de référence. Le dépôt n'a pas été modifié.

## 1. Valeurs et textes

**Valeurs : justes [V]**
- **Appels directs** : 5 000 cellules tirées, 5 niveaux (0,5 à 1 − 1e-9), contre une écriture par khi-deux. Écart relatif ≤ 7e-16 pour Fay-Feuer et ≤ 2,5e-15 pour le log-normal. `concentration_montant` et `deces_effectifs` sont identiques. À D = 0 (1 007 cellules), ces deux colonnes valent `NA`, jamais `NaN`.
- **Jeu du § 6, avec `id_tete`** : les valeurs de l'avis (0′) sont retrouvées.
- **Jeu du § 6, sans `id_tete`, âge 52** : D = 3, somme des carrés 1 012 500, taux inchangé, bornes 0,06254 et 5,85638, `deces_effectifs` 1,3062 (contre 1,2934). Les ajouts de statut et l'avertissement `ponderation_unite_contrat` disent vrai.
- **États** : conformes à l'ADR 0027, point 8.3.

**Textes**
- Les huit lignes de `STATUTS_BRUT` sont identiques au texte visé, et le mot « exact » n'y figure pas [V].
- Les refus et l'avertissement reprennent les textes de l'examen (lecture).
- La phrase « des cas de couverture inférieure étant connus » est maintenant établie par sommation sur le code du moteur : 98,601 % pour un niveau de 99 %, et une non-couverture supérieure de 0,02893 pour 0,025 [V].

**Une affirmation est fausse sans `id_tete`. L'erreur vient de mon texte, pas du codeur.** « À montants par tête tous égaux, coïncide avec l'intervalle par quantiles gamma de l'estimateur poisson » [V] :

| Montants égaux | Avec `id_tete` | Sans `id_tete` |
|---|---|---|
| par tête (un contrat de 100, ou deux de 50) | écart 0 | **écart 41 %** sur la borne supérieure |
| par contrat | écart 50 % | écart 0 |

### C1 (exigée)
Ligne « taux, gamma de Fay-Feuer » : remplacer « à montants par tête tous égaux » par **« à montants par unité d'observation tous égaux »**. Le reste de la phrase ne change pas.

Test à ajouter :
- Données : naissances au 01/01/1970, période 2021-2022. T1 a deux contrats de 50, du 01/01/2021 au décès le 01/07/2022. T4 a 100, du 01/04/2021 au décès le 01/09/2021. T5 a 100, depuis le 01/01/2021, en cours.
- Avec `id_tete`, les bornes de Fay-Feuer égalent `borne_*_exacte` de `poisson` à 1e-12.
- Sans `id_tete`, elles en diffèrent. Avec tous les montants à 100, elles les égalent à nouveau.

## 2. `concentration_montant` infini : étendre le refus (C2, exigée)

**Je tranche pour le refus**, pour trois raisons :
- L'issue et l'ADR (point 8.2) disent « jamais `Inf` ».
- Il faut un rapport d'au moins 1e151 environ entre montants d'une même cellule : c'est toujours une colonne corrompue [V]. ***Correction du même agent, 24/12/2026** (validation de la documentation) : 1e151 est le montant w_M de l'exemple, non un rapport ; le refus demande un rapport de montants supérieur à √(1,797e308) = 1,34e154.*
- La règle écarte aussi des taux sous-normaux sous l'état `defini` (8 cas dans ma grille, 0 après) [V].

Sur 86 400 cellules extrêmes, 78 896 passent la règle actuelle, dont 3 720 avec `Inf`. Avec la règle étendue, il ne reste aucune valeur non finie, aux deux niveaux essayés (0,95 et 1 − 2⁻⁵²) [V].

**Règle**, en dernier dans `controler_plage_ponderation()`, après le contrôle sur E^w, pour ne déplacer aucun refus existant. J'ai essayé ce code dans une copie :

```r
hors <- colonnes$evenements_ponderes > 0 &
  !is.finite(colonnes$montant_maximal^2 / colonnes$somme_carres_montants)
if (any(hors)) refuser_colonne("somme_carres_montants", min(colonnes$somme_carres_montants[hors]))
```

- **Emplacement** : module `exposition`, motif `ponderation_hors_plage`, message inchangé.
- **Colonne citée** : `somme_carres_montants`. Elle est un total de cellule, donc le message reste vrai ; il serait faux avec `montant_maximal`.
- **`valeur`** : plus petite somme des carrés des cellules en cause.
- **Commentaire de tête à compléter** : « ; cellule à événement dont w_M² / somme des carrés n'est pas fini (somme_carres_montants) ».

**Tests** (résultats obtenus avec la règle)

| Cas | Attendu |
|---|---|
| Appel direct, V = 1e-8, D^w = 1e-4, E^w = 1e150, w_M = 1e150 | admis |
| Même cas, w_M = 1e151 | refus, valeur 1e-8 |
| Trois cellules : le cas refusé ; une sans événement, w_M = 1e153 ; une ordinaire, V = 1e-10 | refus, valeur 1e-8 |
| Construction, décès à 1e-153 et montant exposé 1e153, même cellule | refus, valeur 1e-306 |
| Construction, `un_jour(1e-150)` et `temoin(1)` | admis, concentration 1e300 |

**Un test existant change.** « Valeurs juste dans la plage admises par construction » emploie `rbind(un_jour(1e-150), temoin(1e100))`, qui rend aujourd'hui `Inf` et sera refusé. Y remplacer `temoin(1e100)` par `temoin(1)`, et ajouter l'ancien cas aux refus (valeur 1e-300).

**Phrase pour l'ADR 0027, point 7.2** (`architect`) :

> Le même refus vaut pour une cellule qui compte un événement et dont le rapport w_M² / somme des carrés n'est pas fini ; colonne citée : `somme_carres_montants`. `concentration_montant` est alors fini dans toute cellule à événement.

La phrase précédente sur E^w ne figure pas non plus au point 7.2 de la copie. Porter les deux ensemble.

## 3. Borne supérieure à D = 0 : d'accord

- **Exact [D]** : à D = 0, la forme vaut 1 et l'échelle w_M. C'est une loi exponentielle, de quantile −ln(α/2)·w_M.
- **Plus sûr que la formule générale [V]** : celle-ci se dégrade avant de rendre `NaN`. Son écart relatif est de 1,1e-5 à w_M = 1e-160, de 1,2 % à 1e-161, et elle rend `NaN` à 1e-170.
- **Même valeur que `qgamma(α/2, 1)`** à 6e-16 près : l'égalité avec `poisson` à montants 1 est conservée [V].

## 4. Critère 8 de #627, à coder en (3b)

**Emplacement** : `tests/unitaires/test_ponderation_montants.R`, un seul jeu, environ 2 s [V].

**Jeu** (`GRAINES_LOI_VRAIE <- c(jeu = 22510201L, montants = 22510202L)`)
- **Loi** : décès `table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120)`, facteurs H = 1 et F = 0,6 ; rachat constant 5 %, facteurs 1.
- **Portefeuille** : `uniforme_multi`, n = 6e4, `proportion_hommes` 0,5, âges 40 à 85, origine 2005-01-01, `loi_contrats` c(0.5, 0.3, 0.2). Période 2015-01-01 à 2024-12-31.
- **Montants, par contrat** : `sous_graine(graine, sample(c(50, 100, 200, 400), nrow(jeu), TRUE, c(.3, .3, .25, .15)))`. Le tirage ne lit aucune colonne du jeu.
- **Plan** : rôles `id_contrat`, `id_tete`, `sexe` et `montant` ; segmentation par sexe, `plus_fine`, `par_annee = FALSE`, délai 0, `poisson` à 0,95.

**Cible** : mu = −log1p(−f·q_x), f = 1 (H) ou 0,6 (F). L'effet des dates entières est de l'ordre de m/(2 × 365), soit moins de 1e-3 en relatif (m : somme des forces). C'est moins de 0,1 écart-type de Z.

**Tests**

| Statistique | Région admise | Fausse alarme |
|---|---|---|
| Z = Σ(D^w − mu·E^w) / √Σ `somme_carres_montants`, toutes cellules | \|Z\| ≤ qnorm(1 − 5e-5) = 3,8906 | 1e-4, nominale (asymptotique) |
| Nombre de cellules où mu sort de l'intervalle de Fay-Feuer, parmi les K cellules `defini` à mu·E^c ≥ 30 (sélection sur l'exposition seule) | ≤ `qbinom(1 - 1e-4, K, 0.05)` | 1e-4, nominale |
| Témoin de puissance : Z recalculé avec 1,1·mu, puis 0,9·mu | hors région dans les deux cas | puissance d'environ 99,9 % (approchée) |

- **Justification** : D^w − ∫W·mu est une martingale si le montant est connu avant l'exposition et indépendant de la mortalité. Σ W² estime sa variance, à raison d'un carré par tête.
- **Calibrage [V]**, 250 jeux de 2e4 têtes sous d'autres graines : Z de moyenne 0,12 et d'écart-type 1,04 ; |Z| > 1,96 dans 4,4 % des jeux ; 2,1 % de cellules hors de Fay-Feuer.
- **Pas de test sur l'intervalle log-normal** : son régime n'est pas atteint partout (concentration jusqu'à 1,9). Écrire son décompte sans seuil.
- **Valeurs obtenues avec ces graines, après avoir fixé la règle** : D = 8 563, K = 74, Z = −0,134, 2 cellules hors Fay-Feuer pour une limite de 12, témoins −7,47 et 7,20. Elles servent à vérifier que le jeu est le bon. Seul K peut être écrit en dur. ***Correction du même agent, 24/12/2026** : Z = −0,133 (−0,13346), le −0,134 venant d'un second arrondi.*
- **Écrire dans le test** : « constat de simulation (E2.19), une réplication ; ni résultat exact ni mesure de couverture », ainsi que le rapport ΣD^w / Σmu·E^w et `(ΣD^w)² / Σ somme_carres_montants`.

## 5. Critère 7 de #627, étape (4)

**Fichier** : `tests/mesures/constat_couverture_ponderation.R`, avec l'en-tête et le harnais des autres `constat_*.R`. Les intervalles viennent toujours de `tablexp:::taux_poisson_pondere()` : on mesure le code du moteur. Niveau 95 %. Mon prototype complet a duré environ 100 s, machine chargée [V].

**Graines** : `GRAINE_BASE <- 22511000L`, scénario k sous `GRAINE_BASE + k`, par `sous_graine()`. Ligne de classe `plage` dans `graines_admises.csv` : valeur 22511000, étendue 1000. Ne reprendre ni 62301 ni 62302 : le passage doit être indépendant du § 10.

**Montants**, aux quantiles u = (i − 0,5)/n : `egaux` = 1 ; `ln1` = `qlnorm(u, 0, 1)` ; `ln2` = `qlnorm(u, 0, 2)` ; `pareto` = (1 − u)^(−1/1,2) ; `un_pct` = 100 si i > 0,99 n, sinon 1. w_M est le maximum du portefeuille.

**Conventions**
- Un intervalle log-normal non défini (D = 0) compte comme non couvrant ; leur nombre est imprimé.
- EMC = 100·√(c(1 − c)/R).
- Largeurs : médiane de la largeur divisée par la cible.

### Partie E : sommation, sans aléa
1. **Montants égaux** : y = v = D, w = 1, D ~ Poisson(λ).

| λ | 3 | 10 | 30 | 100 | 300 | 1 000 |
|---|---|---|---|---|---|---|
| Fay-Feuer | 98,810 | 97,539 | 95,602 | 95,468 | 95,041 | 95,192 |
| Log-normal | 91,670 | 96,262 | 94,582 | 94,912 | 94,700 | 94,823 |

2. **Contre-exemple à deux montants** (0,01 et 1, w_M = 1) :
 - moyennes 300 et 3,45, niveau 95 % : couverture 96,140 %, non-couverture supérieure 0,02893 ;
 - moyennes 300 et 4,35, niveau 99 % : couverture **98,601 %**.

Ces valeurs viennent du moteur [V]. Un écart de plus de 0,01 point (1e-4 pour la probabilité) arrête la tâche.

### Partie A : Poisson à exposition fixe, taux indépendant du montant
n = 20 000 têtes, **R = 40 000**, E^w = 1, cible λ·moyenne(w). N ~ Poisson(λ), puis N montants tirés avec remise. C'est **la seule partie simulée soumise à la règle d'arrêt**.

| Montants, λ | Fay-Feuer | Log-normal | R_ref |
|---|---|---|---|
| egaux, 100 | 95,468 | 94,912 | exact (∞) |
| ln1, 10 | 99,26 | 89,77 | 80 000 |
| ln1, 100 | 98,76 | 93,82 | 80 000 |
| ln1, 1 000 | 98,10 | 94,90 | 40 000 |
| ln2, 100 | 99,76 | 80,795 | 80 000 |
| ln2, 1 000 | 99,62 | 88,50 | 80 000 |
| pareto, 100 | 99,91 | 64,88 | 80 000 |
| pareto, 1 000 | 99,925 | 70,84 | 80 000 |
| un_pct, 30 | 99,665 | 22,755 | 80 000 |

Ce sont les valeurs du § 10, moyennées sur les deux graines quand il y en a deux.

**Règle d'arrêt**
- Arrêt si |c − c_ref| > 3·√(c_ref(100 − c_ref)(1/R + 1/R_ref)), en points.
- Il y a 18 comparaisons : la probabilité d'au moins un dépassement fortuit est d'au plus 4,9 % environ.
- R est fixé d'avance, sans arrêt anticipé. En cas de dépassement : rapporter le tableau entier à `actuary`, sans relancer sous une autre graine.

Mon prototype, sous d'autres graines, ne dépasse nulle part. Le plus grand écart est à `pareto` 1 000 : 71,60 contre 70,84, soit 2,7 EMC de la différence. Quatre passages de plus donnent 71,14 à 71,41, d'accord avec la spécification (71,3) : ce point sera le plus près du seuil.

### Partie A′ : taux lié au montant, descriptive
- Intensité proportionnelle à w^g, g = −0,3 et +0,3 : montants tirés avec les probabilités w^g/Σw^g, cible λ·Σp·w.
- `ln1`, `ln2`, `pareto`, `un_pct` × λ = 3, 10, 30, 100, 300, 1 000, **R = 20 000**.
- Restituer le minimum par g, en rappelant les valeurs antérieures à titre indicatif : g = +0,3, Fay-Feuer 95,8 à 96,0 et log-normal 3,2 ; g = −0,3, 98,2 et 48,5. Mon prototype donne 95,85 et 2,92, puis 98,25 et 49,06.
- **Aucun arrêt** : un minimum sur une grille n'a pas d'EMC simple.

### Partie B : modèle de survie, descriptive
- Deux configurations : n = 5 000, mu = 0,02 ; n = 500, mu = 0,30. **R = 10 000**.
- Durée d'observation fixée c_i : 1 si i est impair, sinon la partie fractionnaire de i(√5 − 1)/2.
- mu_i = mu·w_i^g·Σc / Σ(c·w^g), avec g = −0,3, 0, +0,3 (0 seul pour `egaux`), soit 26 scénarios.
- T_i ~ Exp(mu_i), D_i = (T_i < c_i), E_i = min(T_i, c_i). Simuler par blocs d'environ 2e6 tirages.
- **Cible, par réplication** : Σ w·mu_i·E_i / Σ w·E_i, la moyenne des intensités pondérée par les montants exposés que nomme le statut du taux.
- Restituer : D moyen, deux couvertures et EMC, largeurs, biais relatif du taux et son EMC, rapport moyenne(Σ carrés) / variance empirique de D^w − cible·E^w, w_M²/Var.
- **Aucun arrêt** : aucune valeur publiée ne porte sur ce plan. Ordres de grandeur du prototype : Fay-Feuer 95,7 à 99,96 ; log-normal 48,7 à 95,2 ; rapport des variances 0,97 à 1,04 ; biais jusqu'à +4,8 % (`un_pct`, 500 têtes, g = +0,3).

### Conclusions permises
- Dire « constat de simulation », jamais « couverture garantie ».
- Une couverture de Fay-Feuer sous 95 % en A′ ou en B serait à signaler, mais ce ne serait pas une erreur de code : de tels cas existent.

## Retour

- **Statut** : `complet` pour les cinq questions.
- **Résultat** : (3a) visé sous C1 et C2. Point 3 accepté. Critère 8 placé en (3b). Étape (4) spécifiée.
- **Preuves**
- *Vérifiées* : tout ce qui est marqué [V]. Scripts dans `/tmp/claude-0/s/133691449169/scratchpad/actuary_3a/w/` : `a.R` (valeurs), `b.R` (extrêmes), `p.R` (règle C2 et C1), `stat.R` (textes), `cr8f.R` et `cr8b.R` (critère 8), `couv.R`, `ex2.R` et `c3.R` (couverture).
- *Hypothèses* : fausses alarmes nominales du critère 8 ; indépendance entre cellules pour le décompte de Fay-Feuer.
- *Non vérifiées* : batteries avec C1 et C2, non relancées comme demandé ; rendu des textes au rapport, qui relève de (3b) ; durées sur la CI.
- **Informations manquantes** : article original de Fay et Feuer (1997), toujours non lu.
- **Décisions non résolues** : aucune pour le mainteneur.
- **Critères déclenchés** : contrat partagé touché (un refus de plus dans l'ADR 0027, point 7.2) ; aucun résultat existant ne change.
- **Prochaine action recommandée** :
1. `coder-approfondi` applique C1 et C2 avec leurs tests, puis `audit` relit ce seul diff.
2. `architect` porte au point 7.2 les deux phrases dues (E^w et w_M²).
3. (3b) reçoit le critère 8, puis l'étape (4) suit le § 5.
4. `docwriter` part du texte de statut corrigé par C1, non de celui de `2026-12-23-ponderation-montants-textes.md`, § 2.1.
