# Étape (0″) de B80 : spécification de #666 et #673

> *Rédigé par l'agent actuary-approfondi (IA), le 2 janvier 2027, avant tout code ; rapport versé tel quel par la session principale. Les fichiers cités sous `/tmp/` étaient propres à la session et ne sont pas conservés.*

**Décision du mainteneur, 02/01/2027** (fin du document) : (a), issue à part pour `brass` et `glm_reference`, en B81.

Mesures sur une copie de `a065d91d` (`R/` et `tests/reference/` identiques à `407e9ab1`, *vérifié* par `git diff --stat`). Rien n'a été écrit dans le dépôt. Les modifications ci-dessous ont été appliquées à la copie et exécutées. Patchs d'essai : `/tmp/claude-0/s/078305995142/scratchpad/scr/patch666.py` et `patch673.py`. Tests d'essai : `/tmp/claude-0/s/078305995142/scratchpad/t_neufs/test_b80.R`.

---

## 1. #666

### 1.1 Formule : confirmée
**Dérivation.** Une queue vaut P = (1 + K)/(B + 1), avec K ~ Bin(B, π). Son écart type est √(Bπ(1 − π))/(B + 1).
- **p unilatérale** : π est estimé par p, d'où √(B p (1 − p))/(B + 1).
- **p centrale** : p = 2P, donc l'écart type est doublé et π est estimé par p/2. On obtient 2√(B (p/2)(1 − p/2))/(B + 1) = **√(B p (2 − p))/(B + 1)**.
- **Statut** : approximation (estimation par substitution). Elle ignore le minimum des deux queues et le plafond à 1.

**Loi binomiale exacte, B = 999, sans ex aequo** (*vérifié*). Chaque rapport est l'erreur moyenne affichée divisée par l'écart type réel.

| p vraie | Écart type réel | Ancienne | Nouvelle |
|---|---|---|---|
| 0,002 | 0,0020 | 0,97 | 1,37 |
| 0,01 | 0,0045 | 0,76 | 1,07 |
| 0,05 | 0,0099 | 0,71 | 1,01 |
| 0,40 | 0,0253 | 0,61 | 1,00 |
| 0,80 | 0,0310 | 0,41 | 1,00 |
| 0,94 | 0,0302 | 0,24 | 1,05 |
| 0,98 | 0,0222 | 0,22 | 1,42 |
| 1 | 0,0190 | 0,23 | 1,66 |

- **p voisine de 1** : la nouvelle formule surestime, à partir de 0,95 environ. Le rapport limite sans ex aequo est 1/√(1 − 2/π) = 1,66.
- **p plafonnée à 1** : avec beaucoup d'ex aequo, p vaut 1 à chaque tirage et l'écart type réel tend vers 0. L'erreur affichée reste √B/(B + 1) = 0,0316. L'ancienne formule donnait 0.
- **Effet du +1** : il ne change pas l'écart type. Il empêche l'erreur de s'annuler : pour K = 0, p = 2/(B + 1) et e = 2B/(B + 1)². Près de ce plancher, e est aussi surestimée ; cela vient du +1, comme pour une p unilatérale près de 1/(B + 1). Je ne l'ajoute pas au texte.
- **Correction du corps de l'issue** : « sauf quand p est voisine de 1 » est inexact. L'ancienne formule sous-estime là aussi, d'un facteur 4 à 5.

### 1.2 Code
- **`pvaleur_monte_carlo()`** :
  `c(p = p, e = sqrt(B * p * ((if (sens == "centrale") 2 else 1) - p)) / (B + 1))`
  Garder cet ordre des opérations : l'identité au bit près en dépend. Mettre à jour le commentaire d'en-tête.
- **`tests_suivi()`** : supprimer le bloc de `# La p des signes est le double…` jusqu'à l'affectation de `tests$erreur_monte_carlo[signes]` comprise.

**La valeur de `tests_suivi()` est redonnée au bit près** (*vérifié*) :
- 3 501 cas (tous les K pour B = 99, 199, 200, 999 et 1999, B entier ou double) : 0 différence ;
- R37, R38 et R39 : toutes les valeurs comparées sont `identical()` ;
- sans résidu non nul : `NA`, état `aucun_residu_non_nul`, avant comme après.

### 1.3 Textes
**Les deux statuts** (`signes/erreur_monte_carlo`, `wilcoxon/erreur_monte_carlo`) : constante `e_mc_centrale` à côté de `e_mc`, qui reste pour X², G² et les suites :

> erreur de Monte-Carlo e = sqrt(B p_MC (2 - p_MC)) / (B + 1), écart type approché d'une p qui est le double d'une proportion, due au nombre fini de réplications, distincte de l'erreur d'estimation ; surestimée quand p_MC est voisine de 1

**Les deux mentions** (`validation_monte_carlo`, `validation_monte_carlo_positionnee`) : même remplacement de la fin, à partir de « Erreur de Monte-Carlo e = » :

> Erreur de Monte-Carlo, due au nombre fini de réplications, distincte de l'erreur d'estimation : e = sqrt(B p_MC (1 - p_MC)) / (B + 1) pour X², G² et les suites ; e = sqrt(B p_MC (2 - p_MC)) / (B + 1) pour les signes et Wilcoxon, dont la p est le double d'une proportion ; cette dernière est surestimée quand p_MC est voisine de 1.

Ne pas toucher au statut de l'homogénéité (`R/validation.R:3310`) : sa p est unilatérale.

### 1.4 Tests
Exécutés : en échec sur le code actuel, verts sur la copie corrigée.

| Nom proposé | Attendu |
|---|---|
| « #666 a. erreur de la p centrale » (étend le test M253 de `test_validation.R`) ; B = 999, 49 répliques au-delà | e supérieure 0,00688857750192302 ; inférieure 0,00682293199438482 ; **centrale 0,013777155003846** (p = 0,1), double de la supérieure ; tolérance 1e-14 |
| « #666 b. bornes » | toutes les répliques égales à l'observé : p = 1, e = √999/1000, et 0 en sens supérieur ; K = 0 : p = 0,002, e = 0,001998 |
| « #666 c. 400 graines » | rapport moyenne(e)/écart type des 400 p entre 0,9 et 1,1, sur les quatre cas ci-dessous |
| `test_suivi.R:729-732` | fusionner `erreurs` et `erreur_signes` : `identical()` avec la validation sur les lignes 5, 11 et 14 ; retirer le commentaire « Seule valeur qui diffère » |

**Protocole des 400 graines**
- B = 199 (comme le test J5), E^c = 100 par cellule, par `statistiques_validation()`. Environ 8 s au total.
- **Cas 1, `independante`** : D = (8, 3, 9, 5, 4, 6, 8), A = (6, 4, 8, 9, 3, 5, 7), graines 22 940 001 à 22 940 400.
- **Cas 2, `positionnee` sous `smr`** : segments (1×5, 2×5), D = (1, 2, 5, 10, 16, 12, 11, 8, 6, 5), A = (3, 4, 6, 8, 13, 13, 12, 9, 5, 3), graines 22 940 401 à 22 940 800.

| Rapport mesuré | Avant | Après |
|---|---|---|
| Cas 1, signes (p moyenne 0,256) | 0,661 | 1,013 |
| Cas 1, Wilcoxon (0,626) | 0,534 | 1,032 |
| Cas 2, signes (0,445) | 0,568 | 0,955 |
| Cas 2, Wilcoxon (0,441) | 0,602 | 1,008 |

- À B = 999, cas 1 : 0,995 et 1,019 après, contre 0,652 et 0,534 avant (environ 13 s). X² reste à 0,990, inchangé.
- L'écart type estimé sur 400 graines porte une erreur d'environ 3,5 % (approximation normale) : la bande 0,9 à 1,1 convient.
- « p loin de 1 » doit aussi vouloir dire **loin du plancher 2/(B + 1)**. À B = 199, j'ai mesuré 1,19 pour p ≈ 0,026 et 1,13 pour p ≈ 0,92. Ne pas changer les cas sans remesurer.
- Ajouter à `tests/controles/graines_admises.csv` une ligne `22940000,1000,plage` pour le fichier de test.

---

## 2. #673

### 2.1 Liste : 23 lignes confirmées
Mesuré quand n = S, sous `tete` et `contrat` : 33 lignes de `statistiques` prennent l'état, et 23 ne le nomment pas.
- **X² et G² (5)** : `khi2_pearson/variance_h0`, `khi2_pearson/p_asymptotique`, `khi2_pearson/erreur_monte_carlo`, `deviance/p_asymptotique`, `deviance/erreur_monte_carlo`
- **Signes (5)** : `statistique`, `p_asymptotique`, `p_exacte`, `p_monte_carlo`, `erreur_monte_carlo`
- **Suites (7)** : `esperance`, `variance`, `statistique`, `p_asymptotique`, `p_exacte`, `p_monte_carlo`, `erreur_monte_carlo`
- **Wilcoxon (6)** : `variance`, `statistique`, `p_asymptotique`, `p_exacte`, `p_monte_carlo`, `erreur_monte_carlo`

**Point non vu par l'issue** : les erreurs de X² et de G² prennent aussi cet état quand n > S, si chaque segment tient dans un seul groupe. Il leur faut donc un autre complément que les 21 autres lignes.

### 2.2 Textes, ajoutés en fin de statut
- **21 lignes** :
  ` ; si ddl = 0 (une cellule retenue par segment) : non produite (état contraint_par_positionnement)`
- **`khi2_pearson/erreur_monte_carlo` et `deviance/erreur_monte_carlo`** :
  ` ; non produite si chaque segment tient dans un seul groupe (état contraint_par_positionnement)`

**Pourquoi « ddl = 0 » et non « n - S = 0 »** : dans les lignes des signes et de Wilcoxon, n est le nombre de résidus non nuls, pas celui des cellules retenues. « n - S = 0 » s'y lirait de travers. La parenthèse reprend la ligne `ddl` mot pour mot, et le second texte reprend celui de la ligne `p_monte_carlo`.

**Où** : dans `STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE`, par `completer()`, après les derniers `remplacer()` des lignes visées. Les deux compléments doivent passer par `texte_moteur()`, comme `nc`, à cause de la locale C.

### 2.3 Test « #673 toute ligne contrainte nomme son état »
Exécuté : en échec avant, vert après. Il se place dans `test_validation_positionnee.R`, sous `tete` et `contrat`.
- **n = S** : D = A = (11, 12), segments 1 et 2. Exactement 33 lignes à l'état, et **toutes** le nomment.
- **n > S, un groupe par segment** : D = (8, 6, 4, 8), A = (6, 8, 5, 7), segments (1, 1, 2, 2). Toutes les lignes à l'état le nomment, et elles sont incluses dans les 33.
- **Réciproque** : quand n = S, les seules lignes qui citent l'état sans le porter sont `khi2_pearson/ddl` et `deviance/ddl`.

---

## 3. Tableau avant / après attendu
Les 39 plans ont été construits sur les trois versions (`a065d91d`, #666, #666 + #673). Seules R8, R9 et R10 ont des valeurs comparées qui changent, et seulement `statistiques/valeur` et `statistiques/statut`.

| Réf. | Grandeur | Avant | Après | Écart | Cause |
|---|---|---|---|---|---|
| R8 | signes, erreur (p = 0,268) | 0,013999279410026789 | 0,021533969072142740 | +0,00753 | #666 |
| R8 | Wilcoxon, erreur (p = 0,074) | 0,0082737824481913958 | 0,011932370929534497 | +0,00366 | #666 |
| R9 | signes, erreur (p = 0,276) | 0,014128841990764850 | 0,021802480959744009 | +0,00767 | #666 |
| R9 | Wilcoxon, erreur (p = 0,120) | 0,010271046684734716 | 0,015012474812634990 | +0,00474 | #666 |
| R10 | signes, erreur (p = 0,930) | 0,0080644218639652002 | 0,031529429109960108 | +0,02347 | #666 |
| R10 | Wilcoxon, erreur (p = 0,368) | 0,015242815487960222 | 0,024494395767195403 | +0,00925 | #666 |
| R8, R9, R10 | statut, positions 40 et 59 | ancienne formule | texte du § 1.3 | texte | #666 |
| R10 | statut, 23 positions | état non nommé | texte du § 2.2 | texte | #673 |
| R8, R9, R10 | empreinte du résultat (en-tête) | — | change | — | conséquence |

Aucune p, aucun état, aucun verdict, aucune table finale ne change.

**Valeur finale du vecteur `statut` de R10** (66 éléments)
- **Positions modifiées** : 7, 8, 13, 16, 19, 35, 36, 37, 39, 40, 43 à 49, 54 à 59.
- **Positions 40 et 59** : texte de #666 suivi du complément de #673.
- **MD5** (`paste(collapse = "\n")`, UTF-8) :

| Version | R10 | R8 et R9 |
|---|---|---|
| Avant | `b6e7f9d15fff82f77b5aa94bef30aa3b` | `c6a91dbb51bea443f501184ab1efc354` |
| Après #666 | `2e8c906236954fb1fb504e23f9880bca` | `0f8e9e725b0256174783706c8460f365` |
| **Final** | **`6cc4f18eb1a5c044ae4be8c2823f176d`** | **`0f8e9e725b0256174783706c8460f365`** |

*[Note de la session principale, 02/01/2027 : la valeur finale de R10 est `c998b6b03ca6c3d012c5ac9d3fb0beef`, et non `6cc4f18eb1a5c044ae4be8c2823f176d`, qui venait d'une installation du paquet sous la locale C, où six textes étaient altérés (positions 7, 8, 16, 39, 48 et 58). Confirmé par `actuary` et par l'audit ; `completer()` marque désormais ces textes, et les deux installations donnent la même valeur.]*

Au commit de #673, les transitions des deux issues déclarent cette valeur finale pour R10. Au commit de #666 seul, la valeur est l'intermédiaire.

**R38** : l'empreinte de son résultat change aussi, sans qu'aucune valeur comparée ne bouge. Elle couvre l'empreinte du code de la construction suivie (`CHEMINS_HORS_RESULTAT` ne l'exclut pas) et change donc à tout commit du moteur. Elle est masquée dans la comparaison : R38 n'est pas à régénérer.

### Empreintes épinglées à mettre à jour
Relevées en lançant 13 fichiers de tests existants sur la copie (1 096 tests, 6 échecs, tous de ce type) :
- `test_rejeu.R:288`, `MD5_MENTIONS_RAPPORT` : `826556a316e740695d7c810a28378376` → `7c5b0b8e14c12bebc8307460e2c23443` après #666 (3 tests). À remesurer après #674.
- `test_validation_positionnee.R`, statuts `independante` : `e3acb6250f31ec9d32f32a3ec78fcfc4` → `7170cc2cc7a945b62fd2bce3b0c84d89`.
- `test_vocabulaire_rapport.R`, test #479 T2 : les deux mentions, lignes 263 et 264, à remesurer.
- `test_vocabulaire_transition.R`, test #460 : jeu `positionnee`, `tete` et `contrat_avant`, à remesurer après #666 puis #673.

### Surface documentaire
`docs/latex/doc_outil_tables.tex` :
- l. 34399 : calcul propre du suivi, à retirer ;
- l. 36477 : formule générale, à scinder ;
- l. 43529 : « L'étape `validation` donne encore… », à retirer.

La l. 37286 (homogénéité) reste juste. L'annotation (x) de l'ADR 0029 dit que `tests_suivi()` calcule cette erreur : à annoter par `architect`.

---

## Retour
- **Statut** : `complet`.
- **Résultat** : formule de #666 validée ; textes, tests et tableau prêts à coder pour #666 et #673.
- **Vérifié** : tout ce qui est donné comme mesuré ci-dessus.
- **Hypothèse** : les valeurs finales sont mesurées sur ce poste, pas sur la CI ; les derniers chiffres peuvent y différer dans la tolérance.
- **Non vérifié** : les fichiers de tests hors des 13 lancés ; les contrôles sous locale C et latin-1 ; aucune publication citée, la dérivation se suffit.
- **Informations manquantes** : aucune.
- **Décision non résolue (mainteneur)** : le même défaut existe après un positionnement par `brass` ou `glm_reference`. Quand ddl = 0, 15 lignes n'y nomment pas le bon état (*vérifié* sous les deux méthodes) ; 13 d'entre elles annoncent même un autre état, `non_etabli_sous_positionnement`. Aucune valeur n'est fausse. #673 ne vise que `smr`.
  - **(a) Issue à part, pour B81 (recommandé)** : B80 garde son périmètre, mais R28 et R29 seront régénérées plus tard.
  - **(b) L'inclure dans #673** : un seul passage, mais R28 et R29 s'ajoutent à la régénération de B80.
- **Critères déclenchés** : changement de résultat sur R8, R9 et R10, sans table finale ni verdict. Le visa relève d'`actuary`, sur le tableau réel du commit.
- **Prochaine action** : `coder-approfondi` code #666, puis #673 dans un commit distinct. Confronter ensuite le tableau obtenu à celui du § 3 ; une ligne de plus est un arrêt.
