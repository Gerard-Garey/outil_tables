# Tests aux attendus faibles : spécification commune de #667 et #650 (B79, étape (0′))

> *Rédigé par l'agent actuary-approfondi (IA), le 1er janvier 2027, avant tout code. Lecture seule du dépôt ; mesures sur `fca2f95`, extrait par `git archive`.*

**Statuts.** **[E]** résultat exact, dérivé ici ; **[As]** asymptotique ; **[N]** approximation numérique ; **[S]** constat de simulation de ce jour ; **[L]** lu dans le code ou un document. Une conclusion sans réserve est vérifiée ; sinon elle est marquée *hypothèse* ou *non vérifiée*. Les ± sont des erreurs de Monte-Carlo (un écart type), dues au nombre de jeux.

## 0. Conclusions

1. **#667 : juger X² et G² sur des âges regroupés.** Dans chaque séquence, on réunit les cellules de l'âge le plus élevé au plus bas, jusqu'à 10 décès attendus par groupe. Rejets d'une table vraie à 5 % : 4,6 à 5,5 % avec le regroupement, contre 5,3 à 60 % aujourd'hui. [S]
2. **Le seuil compte peu pour le niveau** : 1, 2, 5 et 10 respectent tous les 6 % de l'issue. Il règle la puissance. La règle fixée d'avance désigne 10, d'une courte tête devant 5. [S]
3. **Aucune source lue ne fonde ce seuil** : « non retrouvée » (§ 12). Il faut donc rouvrir M360 en connaissance de cause.
4. **Une voie sans seuil existe et tient son niveau** (test de surdispersion, 4,4 à 5,4 %), mais elle est moins puissante et remplace le X² par une statistique moins connue. [S]
5. **Wilcoxon n'est pas regroupé** : le regroupement lui ferait perdre trop de puissance. Sa limite s'écrit dans son statut (M1319). Elle est plus forte que je ne l'avais dit : jusqu'à 21 % de rejets d'une table vraie. [S]
6. **#650 touche bien `lissee`, sur un vrai lissage** : avec 30 cellules infimes sur 70, les signes rejettent une table juste dans 100 % des cas et les suites dans 57 à 60 %, sous Whittaker-Henderson de Poisson. Correction proposée pour les trois relations ajustées. [S]
7. **Suites : même test qu'aujourd'hui, avec la probabilité propre à chaque cellule.** 2,8 % au plus de rejets d'une table juste, même puissance qu'aujourd'hui quand il n'y a pas de cellule infime. Ni seuil, ni tirage. [S]
8. **Signes après ajustement : ne plus rendre de p.** Aucune loi essayée ne distingue une table fausse d'une table juste. Restituer le nombre de signes positifs et son espérance. [S]
9. **L'homogénéité est touchée** quand des segments sont petits : 10 à 12 % de rejets à tort dans la tranche des 90 ans et plus. Issue proposée (§ 7). [S]
10. **Aucune table finale ne change** dans les dix-neuf références, d'après un prototype exécuté hors du dépôt (§ 11).

**Corrections de mes avis antérieurs**
- « Signes et suites ne sont pas touchés » : vrai pour les suites. Les signes dépassent un peu 5 % quand presque toutes les cellules sont infimes (6,1 et 7,2 % avec six segments).
- « La piste mesurée, attendu d'au moins 5, perd peu de puissance » : chez les rentiers, elle manque le critère de puissance de l'issue de 2 points (§ 3.2).
- La règle que j'avais proposée pour les suites (#650, loi non conditionnelle) est remplacée par une loi conditionnelle, plus puissante (§ 5).

## 1. Cause et cadre

- Cause [E, L] : inchangée (avis du 31/12/2026, § 1). Un décès interrompt l'exposition ; dans une cellule d'une ou deux têtes, il réduit l'attendu auquel il est comparé, et (D − A)²/A devient très grand. Les réplications, à exposition fixe, ne le voient pas.
- **Pourquoi regrouper corrige** : si A ≥ s, le terme (D − A)²/A reste borné, pour un nombre de décès donné, par une quantité d'ordre 1/s au lieu de diverger. C'est une explication ; que le niveau soit tenu est un constat [S], non un théorème.
- **Ce que le regroupement garde d'exact [E]**. Il ne dépend que des A_c. À exposition fixe, les D_g sont donc de Poisson de moyennes A_g, indépendants, et la p de Monte-Carlo garde P(p ≤ α) ≤ α. Sous `positionnee`, A_c = θ̂_s Ã_c ne dépend des décès que par O_s : le regroupement est fixé quand on raisonne sachant les O_s, et la p garde son niveau conditionnel.

**Banc de mesure.** Têtes simulées une à une, en temps continu, force constante par année d'âge (H0 exacte), suivi de deux ans, 499 réplications. Deux portefeuilles : *ordinaire* (entrées de 40 à 80 ans, rachats) et *rentiers* (population stationnaire de 60 ans et plus). Grilles : cumul par âge (suivi) ; âge × année × segment, à 2 segments égaux ou à 6 segments inégaux (50, 25, 12, 8, 3 et 2 %). R 4.3.3, machine de session, hors plateforme de référence.

**Recoupement par le moteur.** Sur 40 jeux, X², G², z de Wilcoxon et p binomiale des signes sont égaux à ceux de `statistiques_validation()` (écart nul) ; les p de Monte-Carlo diffèrent comme le veulent deux flux de tirages.

**Critères de lecture**, écrits avant les passages décisifs (les pilotes, de 200 à 2 000 jeux, étaient déjà lus et ont servi à choisir les options) :
- **N1** : au plus 6,0 % de rejets à 5 % sous table vraie, dans chaque configuration ;
- **P1** (issue) : puissance au moins égale à celle du X² actuel, à 2 points près, sur des écarts qui se compensent ; cumul, 500 décès ;
- **P2** : même comparaison, chaque test étant lu au seuil qui lui donne 5 % de rejets sous table vraie ; P2 décide si P1 échoue ;
- **seuil** : plus petit niveau maximal ; à moins de 0,5 point, plus grande puissance moyenne à niveau égal ;
- **#650** : au plus 5 % sous table vraie ; suites : la loi la plus puissante sur « alterné », ou, à moins de 2 points, celle sans seuil ; signes : le test informe si sa puissance dépasse son niveau de 5 points sur un écart au moins.

Deux compléments ont été ajoutés en cours de route, chacun écrit avant son passage : puissance à 150 et 2 000 décès pour départager 5 et 10 ; G² et Wilcoxon au seuil 10.

## 2. #667 : options et niveau

| Option | Statistique |
|---|---|
| X² actuel | somme des (D − A)²/A, par cellule |
| X² regroupé, seuil s | la même, par groupe d'attendu ≥ s |
| **Surdispersion** (sans seuil) | somme des (D − A)² − D. Son espérance est nulle sous le modèle de survie, quelle que soit la taille des cellules [E] : D − A est une martingale, de variation quadratique D |
| Freeman-Tukey (sans seuil) | somme des (√D + √(D+1) − √(4A+1))² ; terme borné quand A tend vers 0 |
| Dénominateur ≥ 1 | somme des (D − A)²/max(A, 1) |

**Rejets d'une table vraie au seuil de 5 %, en %** [S]. Erreur : 0,22 point pour 5 % à 10 000 jeux ; 0,28 à 6 000 ; 0,40 à 3 000 ; 0,5 point au plus sur tout le tableau, 0,6 pour 3 000 jeux.

| Grille | Relation | Portefeuille, attendus | Jeux | Cellules | X² actuel | ≥ 1 | ≥ 2 | ≥ 5 | ≥ 10 | Surdisp. | F.-T. | max(A,1) | G² | G² ≥ 5 | Wilc. | Wilc. ≥ 5 | Signes | Suites |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| cumul | `independante` | ordinaire, 153 | 10 000 | 53 | 6,4 | 5,2 | 5,1 | 5,3 | 4,9 | 5,2 | 5,2 | 5,3 | 5,5 | 5,5 | 4,4 | 4,5 | 3,1 | 3,3 |
| cumul | `independante` | ordinaire, 511 | 10 000 | 53 | 5,5 | 5,1 | 5,1 | 4,8 | 4,8 | 4,9 | 5,2 | 5,3 | 5,1 | 4,9 | 5,1 | 4,9 | 3,2 | 3,9 |
| cumul | `independante` | rentiers, 147 | 10 000 | 46 | 14,8 | 5,7 | 5,3 | 4,9 | 4,6 | 4,5 | 5,5 | 5,7 | 6,7 | 4,7 | 5,8 | 4,2 | 3,4 | 3,2 |
| cumul | `independante` | rentiers, 500 | 10 000 | 48 | 13,2 | 5,3 | 5,1 | 5,0 | 4,9 | 5,2 | 6,0 | 5,3 | 6,7 | 5,2 | 5,9 | 5,1 | 3,6 | 3,8 |
| cumul | `independante` | rentiers, 5 006 | 3 000 | 50 | 11,2 | 5,8 | 5,4 | 5,5 | 5,3 | 5,4 | 5,2 | 5,7 | 5,9 | 5,2 | 6,0 | 5,2 | 4,1 | 3,4 |
| 2 segments | `independante` | ordinaire, 153 | 10 000 | 207 | 8,1 | 5,0 | 5,0 | 5,2 | 5,1 | 4,4 | 5,9 | 5,1 | 5,9 | 5,2 | 5,0 | 4,4 | 3,9 | 4,2 |
| 2 segments | `positionnee` | ordinaire, 153 | 10 000 | 207 | 8,1 | 5,3 | 5,0 | 5,1 | 4,8 | 4,8 | 5,9 | 5,5 | 6,3 | 5,1 | 5,3 | 4,4 | 3,5 | 4,2 |
| 2 segments | `independante` | ordinaire, 511 | 6 000 | 209 | 6,8 | 5,1 | 4,8 | 4,3 | 4,6 | 4,5 | 4,9 | 4,9 | 5,1 | 4,2 | 5,4 | 5,6 | 4,2 | 4,2 |
| 2 segments | `independante` | rentiers, 147 | 10 000 | 171 | 30,0 | 5,5 | 5,4 | 5,3 | 5,2 | 4,6 | 9,6 | 6,1 | 12,4 | 5,4 | 7,6 | 4,9 | 4,7 | 3,6 |
| 2 segments | `positionnee` | rentiers, 147 | 10 000 | 171 | 34,0 | 4,8 | 5,1 | 4,6 | 5,0 | 4,5 | 9,2 | 5,8 | 12,2 | 4,8 | 12,3 | 4,3 | 4,8 | 3,6 |
| 2 segments | `positionnee` | rentiers, 500 | 6 000 | 181 | 27,8 | 5,6 | 5,8 | 5,1 | 5,1 | 4,5 | 5,9 | 5,9 | 7,8 | 5,1 | 10,1 | 4,8 | 4,9 | 3,8 |
| 6 segments | `independante` | rentiers, 147 | 10 000 | 441 | 54,1 | 5,5 | 4,8 | 5,0 | 5,1 | 4,5 | 13,6 | 5,0 | 28,9 | 4,9 | 8,5 | 4,7 | 6,1 | 3,1 |
| 6 segments | `positionnee` | rentiers, 147 | 10 000 | 441 | 60,0 | 4,8 | 5,2 | 4,9 | 4,9 | 4,6 | 17,9 | 5,2 | 39,5 | 5,1 | 21,1 | 4,7 | 7,2 | 2,8 |
| 6 segments | `positionnee` | ordinaire, 153 | 10 000 | 590 | 16,2 | 5,4 | 5,2 | 5,0 | 5,2 | 4,8 | 8,1 | 5,2 | 13,0 | 5,2 | 6,2 | 4,2 | 3,9 | 3,9 |
| **maximum** | | | | | 60,0 | 5,8 | 5,8 | 5,5 | 5,3 | 5,4 | 17,9 | 6,1 | 39,5 | 5,5 | 21,1 | 5,6 | 7,2 | 4,2 |

G² au seuil de 10, mesuré à part (5 000 à 10 000 jeux, huit configurations) : 4,6 à 5,1 %. Seuil de 10 à environ 2 000 décès : 5,5 ± 0,4 % (ordinaire) et 5,1 ± 0,3 % (rentiers).

**Lecture de N1**
- *Passent* : les quatre seuils de regroupement, la surdispersion, G² regroupé. Avec 3 000 ou 4 000 jeux, l'écart à 6 % est de moins de deux erreurs types : sur ces seules lignes, le critère est respecté sans être conclu.
- *Échouent* : X², G² et Wilcoxon actuels ; Freeman-Tukey (jusqu'à 17,9 %) ; max(A, 1) (6,1 %, non conclu).

## 3. #667 : puissance et choix

### 3.1 Mesures

Écarts : *alterné*, force multipliée puis divisée par 1,2 tous les cinq ans d'âge ; *niveau*, × 1,1 ; *fin*, × 1,8 dès 88 ans ; *segments*, × 1,15 et ÷ 1,15. Jeux : 5 000 (cumul), 3 000 (segments). Erreur : 0,7 et 1,0 point au plus.

**Rejets à 5 %, en %, environ 500 décès attendus** [S]

| Grille | Portefeuille | Écart | X² actuel | ≥ 1 | ≥ 2 | ≥ 5 | ≥ 10 | Surdisp. |
|---|---|---|---|---|---|---|---|---|
| cumul | ordinaire | *table vraie* | 5,5 | 5,1 | 5,1 | 4,8 | 4,8 | 4,9 |
| | | alterné | 37,6 | 45,0 | 47,6 | 51,3 | **53,9** | 57,1 |
| | | niveau | 20,7 | 23,3 | 24,4 | 24,8 | 25,2 | 17,1 |
| | | fin | 32,3 | 36,8 | 37,3 | 39,5 | 37,9 | 12,4 |
| cumul | rentiers | *table vraie* | **13,2** | 5,3 | 5,1 | 5,0 | 4,9 | 5,2 |
| | | alterné | 54,8 | 50,4 | 51,0 | 50,8 | **54,3** | 52,1 |
| | | niveau | 33,8 | 25,0 | 25,7 | 25,8 | 27,0 | 15,8 |
| | | fin | 100 | 100 | 100 | 100 | 100 | 100 |
| 2 segments, `positionnee` | rentiers | *table vraie* | **27,8** | 5,6 | 5,8 | 5,1 | 5,1 | 4,5 |
| | | alterné | 51,8 | 25,8 | 26,0 | 24,5 | 22,0 | 24,7 |
| | | fin | 93,8 | 85,9 | 85,6 | 93,3 | 98,0 | 79,6 |
| 2 segments, `independante` | ordinaire | *table vraie* | 6,8 | 5,1 | 4,8 | 4,3 | 4,6 | 4,5 |
| | | alterné | 16,3 | 25,0 | 24,4 | 27,2 | 27,3 | 29,1 |
| | | segments | 11,6 | 15,5 | 16,6 | 21,3 | 28,1 | 16,0 |

**Puissance moyenne à niveau égal, en %** (P2)

| Ensemble | X² actuel | ≥ 1 | ≥ 2 | ≥ 5 | ≥ 10 | Surdisp. |
|---|---|---|---|---|---|---|
| cumul, 500 décès, 6 cas | 36,6 | 45,9 | 47,1 | 48,7 | **50,0** | 42,3 |
| cumul, 150 décès, 6 cas | 17,7 | — | 26,5 | **28,0** | 27,6 | — |
| cumul, 2 000 décès, 5 cas | 79,2 | — | 84,8 | 85,4 | **86,2** | — |
| 2 segments, `positionnee`, 2 cas | 0 | 53,6 | 53,2 | 58,4 | **59,8** | 53,4 |
| 2 segments, `independante`, 2 cas | 10,0 | 19,8 | 20,9 | 25,7 | **29,0** | 23,6 |

Sur la quatrième ligne, le X² actuel n'atteint pas 5 % de rejets d'une table vraie, même lu au plus petit p possible : aucun seuil ne le rattrape.

### 3.2 Lecture

- **P1 (critère de l'issue), cumul.** Seuil 10 : +16,3 ± 0,7 point (ordinaire), −0,6 ± 0,6 (rentiers) : **respecté**. Seuil 5 : +13,6, puis **−4,1 ± 0,6** : **non respecté** chez les rentiers. Seuils 1 et 2 : −4,4 et −3,8. Surdispersion : −2,8 ± 0,6, non respecté.
- **Par année et segment, P1 est hors d'atteinte de toutes les statistiques essayées qui tiennent leur niveau** : −25 à −30 points sur « alterné » chez les rentiers, parce que le X² actuel y rejette déjà 28 % des tables vraies. Le critère de l'issue ne précisait pas la grille : je propose de le lire sur le cumul, et de juger les cellules fines à niveau égal (P2).
- **P2** : respecté partout par le regroupement, avec 17 à 29 points de gain sur « alterné » à 500 décès, pour le seuil de 10.

### 3.3 Choix

- **Famille : le regroupement.** À niveau égal, il dépasse la surdispersion de 8 points en moyenne sur le cumul. Sur le cumul, celle-ci ne le bat que sur « alterné » ordinaire ; par année et segment, sur « alterné », de 2 à 4 points. Elle voit mal un écart limité aux grands âges (12 % contre 38 %). Le regroupement garde aussi le X², que le lecteur connaît.
- **Seuil : 10.** Les niveaux sont à égalité ; la puissance moyenne départage : 52,8 contre 52,2 pour 5 sur les 17 cas du cumul. L'avance est mince. Deux raisons de plus : seul 10 respecte P1, et c'est lui qui gagne sur les cellules fines. *Contrepartie* : à 150 décès, il ne reste que 11 ou 12 groupes (22 au seuil de 5), et un écart limité aux derniers âges se voit un peu moins (11,2 contre 14,2 % à niveau égal, ordinaire).
- **5 reste défendable** : niveau équivalent, meilleure localisation sur un petit portefeuille. Il manque P1 chez les rentiers.

**Options écartées**
- Freeman-Tukey et max(A, 1) : niveau non tenu.
- Regrouper du plus jeune au plus âgé (seuil 5) : même niveau (4,6 à 5,3 %, quatorze configurations) ; sans avantage, et le dernier groupe incomplet tomberait aux grands âges.
- Seuil de 20 : mesuré sur le cumul seulement, pour information ; 55,0 contre 54,3 pour 10 sur les 11 cas à 150 et 2 000 décès, mais 6 groupes à 150 décès.
- Pondérer par l'exposition initiale, que le décès n'interrompt pas : impossible sur des agrégats. Non mesuré.
- Répliquer les têtes une à une : écarté le 31/12/2026.

## 4. #667 : spécification codable

### 4.1 Constante
`SEUIL_ATTENDUS_REGROUPEMENT <- 10` (`R/validation.R`), restituée dans `etapes/validation/parametres/seuil_attendus_regroupement` et `suivi/parametres/seuil_attendus_regroupement`. Ce n'est pas un paramètre du plan : `VERSION_FICHE` reste à 8.

### 4.2 Regroupement : `regrouper_cellules(A, sequence, seuil)`
Entrée : attendus des cellules retenues, rangées par séquence puis par âge croissant, comme dans `statistiques_validation()`. Rend un entier par cellule, de 1 à G.
1. **Dans chaque séquence**, parcourir de l'âge le plus élevé au plus bas en cumulant A. Dès que le cumul est **supérieur ou égal** au seuil, fermer le groupe et repartir de zéro.
2. **Dernier groupe incomplet** (les âges les plus jeunes) : le joindre au dernier groupe fermé de la même séquence.
3. **Séquence tout entière sous le seuil** : la mettre de côté, entière.
4. **Séquences mises de côté** : les réunir, entières, dans l'ordre des séquences, avec la même règle (fermer dès que le cumul atteint le seuil ; un reste rejoint le dernier groupe ainsi fermé).
5. **Reste encore incomplet, sans groupe fermé à l'étape 4** : le joindre au dernier groupe formé à l'étape 1. S'il n'en existe aucun, toutes les cellules forment un seul groupe, seul cas où un groupe peut être sous le seuil.

| Cas limite | Règle |
|---|---|
| âges non contigus | deux cellules retenues qui se suivent dans la séquence sont voisines, même si des âges manquent entre elles |
| attendu nul | sans objet sous `independante` et `positionnee` après `smr` : une cellule d'attendu nul n'est pas retenue (`taux_table_nul`, `sans_exposition`) |
| une seule cellule, ou un seul groupe | `independante` : test produit, sur le total ; il ne dit alors rien de plus que le SMR |
| `positionnee`, chaque segment entier dans un seul groupe | D_g = A_g toujours : p de X² et de G² et erreurs à `NA`, état `contraint_par_positionnement` (état existant, même raison que n − S = 0) |
| groupe qui réunit des segments | admis ; la loi conditionnelle aux O_s reste celle des réplications |

### 4.3 Statistiques
D_g et A_g, sommes par groupe. X²_r = Σ (D_g − A_g)²/A_g ; G²_r = 2 Σ [D_g ln(D_g/A_g) − (D_g − A_g)], avec 0 ln 0 = 0. L'observé et les répliques passent par la même fonction, sur le **même flux de tirages** qu'aujourd'hui. Les p de Monte-Carlo des signes, des suites et de Wilcoxon restent donc `identical()` (vérifié pour les signes et les suites sur R8, R9, R10, R37 et R38).

**Espérance de X²_r [E]**, exposition fixe : `independante`, G ; `positionnee`, Σ_g (1/A_g) Σ_s O_s P_gs (1 − P_gs), P_gs étant la part des attendus du segment s dans le groupe g, soit G − S quand aucun groupe ne réunit deux segments.

### 4.4 Ce qui change dans le résultat

| Grandeur | Décision |
|---|---|
| X² et G² affichés, ddl, variance, p asymptotique | **inchangés** : ils portent sur les cellules |
| `khi2_pearson/groupes`, `/statistique_regroupee`, `/esperance_regroupee_h0` ; `deviance/statistique_regroupee` | **quatre lignes nouvelles**, avant `p_monte_carlo` de chaque statistique ; 62 lignes → 66 |
| `khi2_pearson/p_monte_carlo`, `deviance/p_monte_carlo`, leurs erreurs | calculées sur la statistique regroupée |
| suivi, table `tests` | `khi2_pearson/statistique` et `/esperance_h0` remplacées par les trois lignes nouvelles ; 13 lignes → 14 |
| statuts et mentions | § 9 |

**Pourquoi des lignes nouvelles** : une p doit renvoyer à une statistique que le lecteur voit (E3.7). Sans elles, la p ne correspondrait plus au X² affiché à côté.

**Références touchées par #667** : valeurs dans R8, R9, R10, R37 et R38. Les quatre lignes, sans valeur, apparaissent aussi dans les autres références qui valident, R33 comprise. Comme #650 touche déjà treize d'entre elles, le coût réel est R33 seule : **dix-neuf références au total**.

**Coût** [N] : sur 710 cellules et 999 réplications, `statistiques_validation()` passe de 0,24 à 0,31 s avec le prototype, qui calcule aussi Wilcoxon regroupé.

### 4.5 G², Wilcoxon, signes, suites
- **G² : corrigé** par le même regroupement. Niveau 4,6 à 5,1 % au seuil 10 ; puissance moyenne à niveau égal, 47,5 contre 42,4 % (8 cas).
- **Wilcoxon : non corrigé, limite écrite.** Regroupé à 10, il tient son niveau (3,7 à 5,1 %), mais sa puissance moyenne à niveau égal tombe de 33,6 à 26,1 %, et de 67 à 26 % sur un écart en fin de table. Le critère fixé (2 points) n'est pas tenu. Niveau actuel : 4,4 à 6,0 % sur le cumul, jusqu'à 12,3 % à deux segments et 21,1 % à six.
- **Signes et suites de Monte-Carlo : valeurs inchangées**, comme le veut #650. Les suites tiennent leur niveau partout. Seul un texte de statut change pour les signes, qui dépassent un peu leur niveau quand presque toutes les cellules sont infimes.

## 5. #650 : signes et suites après ajustement

Relations : `positionnee` après `brass` ou `glm_reference`, et `lissee`. Aucune réplication n'y existe ; seules les lois usuelles sont rendues.

**Lois comparées**
- *Actuelle* : signes, une chance sur deux ; suites, tous les ordres équiprobables sachant (n+, n−).
- *Attendus, non conditionnelle* : chaque signe est positif avec la probabilité π_c = P(X_c > A_c), X_c de Poisson de moyenne A_c (règle proposée le 30/12/2026).
- *Attendus, conditionnelle* (suites) : la même, sachant (n+, n−).
- *Signes corrigés de l'estimation* : variance réduite de l'effet de la constante ajustée [As].
- *Regroupé à 5* : lois actuelles sur des cellules regroupées.

**Scénarios.** *Sans infime* : 40 âges, 50 à 89 ans, attendus tous au-dessus de 0,5. *Avec infimes* : les mêmes, et 30 âges de 20 à 49 ans à 5 années-têtes chacun. *Rentiers* : portefeuille individuel de 500 décès. Ajustements par les fonctions du package : Brass, GLM avec référence, Whittaker-Henderson de Poisson (λ = 10⁷ déclaré, ou choisi par la LAML). 10 000 jeux sous table juste (1 000 pour la LAML), 4 000 sinon. Erreur : 0,2 point sous table juste (0,5 au plus ; 1,6 pour la LAML), 0,8 au plus sinon.

**Rejets à 5 %, en %** [S]

| Ajustement | Scénario | Signes actuels | Signes, attendus | Signes, corrigés | Suites actuelles | Suites, attendus, non cond. | **Suites, attendus, cond.** | Suites, regroupé |
|---|---|---|---|---|---|---|---|---|
| *Table juste* | | | | | | | | |
| GLM avec référence | sans infime | 0,0 | 0,0 | 2,5 | 2,5 | 1,2 | **2,5** | 2,4 |
| | avec infimes | **100** | 0,0 | 2,3 | **61,8** | 1,7 | **2,0** | 2,3 |
| | rentiers | 0,2 | 0,2 | 2,9 | 2,2 | 1,6 | **2,2** | 2,3 |
| Brass | sans infime | 0,1 | 0,0 | 2,8 | 2,8 | 1,3 | **2,8** | 2,8 |
| | avec infimes | **100** | 0,0 | 2,7 | **64,8** | 2,4 | **2,4** | 3,2 |
| | rentiers | 0,3 | 0,2 | 3,5 | 2,4 | 1,7 | **2,3** | 2,5 |
| `lissee`, Poisson, λ déclaré | sans infime | 0,1 | 0,0 | 2,9 | 2,1 | 1,0 | **2,1** | 2,1 |
| | avec infimes | **100** | 0,0 | 2,9 | **60,0** | 1,5 | **1,6** | 2,0 |
| | rentiers | 0,2 | 0,0 | 2,3 | 1,9 | 1,4 | **1,9** | 1,9 |
| `lissee`, Poisson, LAML | avec infimes | **100** | 0,1 | 3,0 | **56,5** | 0,8 | **1,0** | 1,3 |
| *Écarts alternés* | | | | | | | | |
| GLM avec référence | sans infime | 0,1 | 0,1 | 2,3 | 31,6 | 23,4 | **31,5** | 31,7 |
| | avec infimes | 100 | 0,0 | 2,2 | 92,8 | 28,2 | **29,1** | 32,4 |
| | rentiers | 0,3 | 0,1 | 2,4 | 13,7 | 11,2 | **13,5** | 13,7 |
| Brass | sans infime | 0,1 | 0,0 | 2,7 | 30,6 | 21,7 | **30,4** | 30,6 |
| | avec infimes | 100 | 0,0 | 3,5 | 92,2 | 23,9 | **23,5** | 27,8 |
| `lissee`, Poisson, λ déclaré | sans infime | 0,1 | 0,0 | 2,4 | 36,7 | 27,8 | **36,6** | 36,7 |
| | avec infimes | 100 | 0,0 | 2,1 | 94,3 | 30,1 | **31,5** | 36,5 |
| *Autres écarts, avec infimes, GLM* | niveau × 1,1 | 100 | 0,0 | 2,5 | 62,2 | 1,8 | **2,1** | 2,5 |
| | pente 2 % par an | 100 | 0,0 | 2,5 | 63,3 | 2,2 | **2,3** | 2,5 |
| | × 1,3 de 60 à 69 ans | 100 | 0,1 | 2,6 | 79,1 | 6,2 | **6,3** | 9,7 |
| | × 1,5 dès 80 ans | 100 | 0,0 | 1,9 | 84,0 | 11,2 | **13,4** | 11,8 |

### 5.1 Signes : aucune loi n'informe
- La loi calculée sur les attendus ne rejette jamais, ou presque (0,3 % au plus), table juste ou fausse.
- Corrigée de l'estimation, elle retrouve un niveau de 1 à 3,5 %, mais sa puissance ne le dépasse que de 2,4 points au plus. Le critère de 5 points n'est tenu sur aucun écart.
- Sans cellule infime, le test actuel ne rejette pas davantage. **On ne perd donc rien à le retirer : ses seuls rejets sont faux.**
- *Raison* [As] : l'ajustement impose aux écarts une somme nulle, ou presque ; leur nombre de signes positifs varie alors peu, quelle que soit la forme de l'écart.
- **Recommandation** : `signes/statistique`, `p_asymptotique` et `p_exacte` à `NA`, état `non_etabli_sous_positionnement` ou `non_etabli_sous_lissage` (états existants) ; `signes/esperance_positifs_h0`, non produite aujourd'hui, devient produite, à lire à côté de `positifs`.

### 5.2 Suites : loi conditionnelle sur les attendus
- Elle passe le niveau partout (2,8 % au plus).
- Sur « alterné », neuf cas : 24,7 % en moyenne, contre 26,4 % pour le regroupement et 20,9 % pour la loi non conditionnelle. L'écart moyen avec le regroupement est de 1,7 point, sous les 2 points fixés : la voie **sans seuil** l'emporte. *Réserve* : ma règle ne disait pas comment réunir les cas ; au plus défavorable, l'écart est de 5 points.
- Elle **généralise** la loi actuelle : quand tous les π_c sont égaux, elle la redonne (écart de 1e-16) [E, N]. Sans cellule infime, les p changent donc peu.

**Spécification.** Pour chaque séquence, sur ses n cellules d'écart non nul, par âge croissant :
- l_c = ln P(X_c > A_c) − ln P(X_c < A_c), à la tolérance 1e-10 A_c de `signe_residu()`, par `ppois(log.p = TRUE)` ;
- n+ = 0 ou n+ = n : une seule suite, avec certitude ;
- sinon, choisir λ tel que Σ plogis(l_c + λ) = n+ (`uniroot`). Ajouter une même constante aux l_c ne change pas la loi sachant n+ [E] ; ce choix évite un dénominateur nul en double précision ;
- récurrence sur les cellules, état (signe de la dernière cellule, nombre de suites, nombre de positifs) ; lire la colonne n+, la ramener à une somme de 1 ;
- convoluer les lois des séquences, comme `loi_runs()`.

Alors `runs/p_exacte` = P(R ≤ r) ; `esperance` et `variance`, moments de cette loi ; `statistique` = (R − espérance)/√variance ; `p_asymptotique` = Φ(statistique). `variance_nulle` et `effectif_au_dela_n_max` : règles actuelles. Une cellule d'attendu nul en double reste un résidu nul, retiré (#605).

*Vérifié* : égalité avec l'énumération complète sur de petits cas (1e-16) ; 30 cellules à log-cote −300 sans perte de précision ; 40 séquences de 110 âges en 0,2 s.

**Puissance à écrire.** Un statut ne porte pas de taux simulé (les statuts actuels n'en portent aucun) : il dit « peu puissante, et presque sans puissance quand l'ajustement est souple ». Les taux vont dans la présente note et, par exception à E3.4, dans la documentation.

## 6. `lissee`

- **Whittaker-Henderson de Poisson** : même défaut, même correction (§ 5).
- **Whittaker-Henderson quadratique** (h = 10⁴), 25 cellules en moyenne sous 0,5 décès attendu, sur 70 : signes actuels, 37,2 % de rejets d'une table juste ; suites, 0,1 %. *Réserve* : 90 % des jeux de ce scénario ont été écartés, le lissage y donnant un taux hors de ]0 ; 1[ ; le chiffre ne vaut que pour les autres.
- **Lissage souple** (9 à 16 degrés de liberté) : aucun test des suites ne rejette, table juste ou fausse (1,5 % au plus). L'ajustement suit les écarts. Le statut le dit.
- **Recommandation : étendre la correction à `lissee`.** C'est la relation la plus courante, et le signal faux y est aussi fort. Effet : onze références de plus (R15 à R21, R25, R26, R35, R36), sans aucune table finale modifiée.

**Deux défauts voisins, vus en passant, sur les trois relations ajustées** [S]
1. **Wilcoxon** : avec des cellules infimes, 74 à 80 % de rejets d'une table juste ; sans elles, 0,5 % au plus, table juste ou fausse. Même situation que les signes. **Proposé** : même traitement (`statistique`, `variance`, `p_asymptotique`, `p_exacte` à `NA`), dans les mêmes références. À défaut, limite écrite (§ 9.4).
2. **p asymptotique de X²** : 14 à 16 % de rejets d'une table juste chez les rentiers (10 % sous lissage quadratique), 11 à 16 % avec des cellules infimes, où sa puissance s'effondre aussi (15 % sur « alterné », contre 76 % une fois regroupé). Un regroupement à 5 donne 5,3 % au plus, sauf sous un lissage quadratique souple (9,4 %, sur les jeux non écartés). Non spécifié ici : les degrés de liberté après regroupement d'une table ajustée sur les cellules demandent une étude. **Proposé** : limite écrite maintenant, issue à part (§ 7).

## 7. Homogénéité et issues proposées

**Mesure** : tests du score de `calculer_homogeneite()`, par `score_homogeneite()` du package ; table vraie commune à tous les segments ; 4 000 jeux, 499 réplications ; tranches à 40, 70 et 90 ans. Erreur : 0,6 point au plus sur les p de Monte-Carlo. Portefeuille ordinaire, 90 ans et plus : test produit dans 2 982 jeux seulement.

**Rejets à 5 %, en %** [S]

| Portefeuille, décès | Segments | Cellules | Global, M.-C. | 90 ans et plus, M.-C. | Somme des tranches, M.-C. | 90 ans et plus, asympt. |
|---|---|---|---|---|---|---|
| rentiers, 147 | 2 égaux | âge | 4,4 | 5,1 | 5,6 | 6,0 |
| rentiers, 147 | 90 et 10 % | âge | 4,9 | 4,9 | 6,4 | 6,1 |
| rentiers, 147 | 6 inégaux | âge | 6,3 | **11,0** | **9,4** | 12,5 |
| rentiers, 147 | 6 inégaux | âge × année | 6,8 | **11,5** | **10,4** | 12,7 |
| ordinaire, 153 | 6 inégaux | âge × année | 5,5 | **10,3** | **11,1** | 19,4 |
| rentiers, 501 | 6 inégaux | âge | 5,1 | 6,9 | 6,0 | 7,3 |

**Lecture** : touchée, d'après le critère fixé. Le test global l'est à peine ; les tranches âgées et leur somme, nettement, quand des segments sont très petits. La cause est la même *(hypothèse, non vérifiée par un témoin)* : un décès réduit l'exposition de son segment, donc sa part attendue. R11 et R12 ne sont pas concernées par B79.

**Issues proposées, à créer sur accord** (`bug`, `needs-triage`) ; corps à commencer par `> *Rédigé par l'agent actuary (IA).*`
1. **« Homogénéité : les p des tranches âgées et de leur somme rejettent trop souvent des segments identiques quand certains sont très petits »**. Contexte : tableau ci-dessus. À faire : spécification (regroupement des strates, ou limite écrite dans les statuts), sur au moins 10 000 jeux. Critère : au plus 6 % de rejets, global, tranches et somme. Résultats possibles à modifier : R11, R12.
2. **« Validation après ajustement : la p asymptotique de X² rejette trop une table juste et perd sa puissance quand des cellules ont très peu de décès attendus »**. Contexte : § 6, point 2. À faire : spécification du regroupement et des degrés de liberté sous `brass`, `glm_reference` et `lissee`. Critère : au plus 6 % sur les scénarios du § 5.

## 8. Chiffres de M1318

| Passage ou tableau de la documentation | Décision | Passage |
|---|---|---|
| `tab:constat-suivi`, 5 lignes X² | **refaire** | `constat_suivi_portefeuilles.R`, **mêmes graines et mêmes portefeuilles** (22 720 000 à 22 844 999), 20 000 jeux par cas, B = 499 |
| `tab:constat-suivi`, 21 autres lignes | **garder** | contrôle : elles doivent ressortir identiques au relevé du 31/12/2026 |
| « L'écart admis », et la réserve sur la dispersion des cinq écarts du X² | **retirer** : ils portent sur l'ancienne statistique | — |
| `tab:khi2-niveau-suivi` | **refaire** : X² sur les cellules, X² regroupé, signes, suites ; témoin retiré | script nouveau ; cumul, deux portefeuilles, quatre tailles ; 20 000, 10 000, 6 000 et 3 000 jeux |
| « Niveau réel de X² » (`sec:validation-monte-carlo`) | **refaire**, et dire pourquoi l'on regroupe : X², G² et Wilcoxon, actuels et rendus, à 2 et à 6 segments, sous `independante` et `positionnee` | même script, 10 000 jeux |
| `tab:puissance-suivi` et ses renvois | **refaire** les 5 lignes, colonne X² regroupé | même script, 5 000 jeux |
| « Trois tests, un même jeu de décès » (11,6 et 19,6 %) | **refaire** ; mon banc donne 10,5 et 10,9 % au seuil 10 | même script, 10 000 jeux |
| `tab:lois-usuelles-suivi` | **garder** signes et suites ; **retirer** les deux colonnes X², qui ne compareraient plus la même statistique | — |
| « Niveau des trois tests » (3,2 à 5,8 %) | **refaire** | `constat_niveau_tests_suivi.R`, mêmes graines, 4 000 jeux, règle inchangée ; signes et suites identiques au relevé |
| « Exemple calculé » (B = 99) | **recalculer** X² | calcul déterministe |
| **à ajouter** : signes et suites après ajustement (#650) | **nouveau**, même exception à demander : taux du § 5 pour la loi actuelle et la loi retenue | script nouveau, 10 000 jeux (niveau), 4 000 (puissance) |

**Règle de lecture, à commiter avant le passage (S)**
1. Effectifs et graines fixés d'avance ; aucune relance sous une autre graine.
2. *Niveau de X² et G² regroupés* : au plus 6,0 %, dans chaque configuration d'au moins 10 000 jeux. En dessous de 10 000 jeux : au plus 6,0 % + 2 erreurs types.
3. *Puissance* : écart apparié d'au moins −2 points avec le X² par cellule, sur « alterné », cumul.
4. *Constat de portefeuilles* : les 21 lignes sans X² sont identiques, chiffre pour chiffre, au relevé du 31/12/2026 ; sinon arrêt, car rien d'autre que le X² ne doit changer. Pour les 5 lignes X² : valeur attendue refaite d'avance par la référence indépendante du script, sur la statistique regroupée, 20 000 jeux ; bande à 3 erreurs types et marge de 1 point, comme aujourd'hui ; **nominal de 5 % rétabli** sous `vraie` et `sexe`, avec la tolérance de l'issue (6 %).
5. *Concordance avec la présente note* : un écart de plus de 3 erreurs types avec le § 2 ou le § 3 est consigné et revient à `actuary`.
6. Tout manquement à 2, 3 ou 4 : arrêt, tableau rendu tel quel.

**Graines** : 22 900 000 à 22 919 999 pour le script de #667, 22 920 000 à 22 929 999 pour celui de #650, à déclarer dans `graines_admises.csv`. **Durée** : 5 h 25 pour le constat de portefeuilles (mesurée le 31/12/2026), 2 à 3 h pour le reste (estimation, d'après mes passages).

## 9. Textes exacts

Conventions : `SEUIL` est `SEUIL_ATTENDUS_REGROUPEMENT` (10 proposé), collé par `paste()` ; les accolades renvoient aux phrases du § 9.1 ; `indep(x)` est `mention_independance(x, etat_de = etat_de)`. Aucun texte ne porte de taux simulé : les taux sont dans la présente note et, par exception à E3.4, dans la documentation.

### 9.1 `PHRASES_ATTENDUS_FAIBLES`

- `petits` : inchangée.
- `fin_x2` :
  > le niveau réel du test fondé sur cette p n'est pas établi en général et dépasse le niveau nominal dans les constats de simulation du projet ; seule p_monte_carlo, calculée sur des cellules regroupées, a un niveau garanti sous H0 (i), E^c tenue pour fixe
- `g2` : dernière proposition, « seule p_monte_carlo a un niveau garanti sous H0 (i) », remplacée par :
  > seule p_monte_carlo, calculée sur des cellules regroupées, a un niveau garanti sous H0 (i), E^c tenue pour fixe
- `regroupement` (élément nouveau) :
  > cellules retenues regroupées dans chaque séquence, de l'âge le plus élevé au plus bas, jusqu'à SEUIL attendus au moins par groupe (etapes/validation/parametres/seuil_attendus_regroupement) ; seuil choisi sur des constats de simulation du projet, sans source
- `survie` (élément nouveau) :
  > sous le modèle de survie, un décès interrompt l'exposition et réduit l'attendu auquel il est comparé : le niveau n'y est pas un résultat établi ; le regroupement le ramène près du seuil dans les constats de simulation du projet

### 9.2 `STATUTS_VALIDATION_PAR_ETAT_DE` (relations `independante`, `ajustee_hors_outil`)

| Ligne | Statut |
|---|---|
| `khi2_pearson/statistique` | descriptif : X2 = somme sur C+ de (D - A)^2 / A, cellule par cellule ; une cellule d'attendu très faible, où un décès interrompt l'exposition, peut en faire l'essentiel |
| `khi2_pearson/groupes` (nouvelle, `sous_h0` TRUE) | descriptif : nombre G de groupes ; {regroupement} |
| `khi2_pearson/statistique_regroupee` (nouvelle, TRUE) | descriptif : somme sur les groupes de (D_g - A_g)^2 / A_g, D_g et A_g sommes des décès et des attendus du groupe ; {regroupement} |
| `khi2_pearson/esperance_regroupee_h0` (nouvelle, TRUE) | exact sous H0 (i), E^c tenue pour fixe : E[statistique_regroupee] = G ; {survie} ; indep("valeur_h0") |
| `khi2_pearson/p_monte_carlo` | p de statistique_regroupee ; niveau exact sous H0 (i), E^c tenue pour fixe : P_H0(p_MC <= alpha) <= alpha, le regroupement ne dépendant que des A_c ; {survie} ; e est l'erreur due au nombre fini de réplications, distincte de l'erreur d'estimation ; queue supérieure ; indep("tests") |
| `deviance/statistique_regroupee` (nouvelle, TRUE) | descriptif : 2 somme sur les groupes de [D_g ln(D_g / A_g) - (D_g - A_g)] ; {regroupement} |
| `deviance/p_monte_carlo` | texte de `khi2_pearson/p_monte_carlo` |
| `wilcoxon/p_monte_carlo` | texte actuel, puis : « ; calculée cellule par cellule : sous le modèle de survie, elle est trop souvent petite quand beaucoup de cellules ont très peu de décès attendus, où un décès interrompt l'exposition (constat de simulation du projet) » |
| `signes/p_monte_carlo` | texte actuel, puis : « ; calculée cellule par cellule : sous le modèle de survie, son niveau dépasse un peu le seuil quand presque toutes les cellules ont très peu de décès attendus (constat de simulation du projet) » |
| `runs/p_monte_carlo` | inchangé |

Les lignes `erreur_monte_carlo`, `variance_h0`, `ddl` et les p asymptotiques gardent leur texte, à `fin_x2` et `g2` près.

### 9.3 `STATUTS_VALIDATION_POSITIONNEE_PAR_ETAT_DE` (méthode `smr`)

| Ligne | Statut |
|---|---|
| `khi2_pearson/esperance_regroupee_h0` | exact sous H0 (i) conditionnellement aux O_s, E^c tenue pour fixe, quel que soit theta : somme sur les groupes de Var(D_g \| O_s) / A_g, égale à G - S quand aucun groupe ne réunit deux segments ; {survie} ; indep("valeur_h0") |
| `khi2_pearson/p_monte_carlo`, `deviance/p_monte_carlo` | p de statistique_regroupee ; niveau exact sous H0 (i) conditionnellement aux O_s, E^c tenue pour fixe, quel que soit theta : P_H0(p_MC <= alpha \| O_s) <= alpha ; réplications multinomiales (O_s ; pi_c) par segment, le regroupement ne dépendant que des A_c, fixés par les O_s ; {survie} ; e est l'erreur due au nombre fini de réplications, distincte de l'erreur d'estimation ; queue supérieure ; non produite si chaque segment ne forme qu'un groupe (état contraint_par_positionnement) ; indep("tests") |
| `wilcoxon/p_monte_carlo`, `signes/p_monte_carlo` | texte actuel, puis les deux mêmes ajouts qu'au § 9.2 |

### 9.4 Relations ajustées : `lissee`, `positionnee` après `brass` ou `glm_reference`

- Lignes `groupes`, `statistique_regroupee` (deux) et `esperance_regroupee_h0` : non produites ; état `non_etabli_sous_lissage` ou `non_etabli_sous_positionnement`, texte `mc` de la relation (« non produite : aucune réplication… »).
- `signes/esperance_positifs_h0` (produite) :
  > descriptif : somme sur C+ de P(X_c - A_c > 1e-10 A_c), X_c de loi de Poisson de moyenne A_c, attendus tenus pour connus ; à comparer à positifs ; très inférieure à la moitié des cellules quand beaucoup d'attendus sont faibles
- `signes/statistique`, `signes/p_asymptotique`, `signes/p_exacte` (non produites) :
  > non produite : la table est ajustée sur ces observations ; la loi « une chance sur deux » rejette une table juste quand des attendus sont très faibles, et la loi calculée sur les attendus ne rejette presque jamais, que la table soit juste ou non (constats de simulation du projet) ; lire positifs et esperance_positifs_h0, et le test des suites ; état non_etabli_sous_lissage

  (ou `non_etabli_sous_positionnement`).
- `runs/esperance`, `runs/variance` :
  > moments de la loi de runs/p_exacte, somme sur les séquences : résultat exact pour des attendus connus d'avance, approximation ici, la table étant ajustée sur ces observations
- `runs/statistique`, `runs/p_asymptotique` :
  > asymptotique pour des attendus connus d'avance : (R - esperance) / sqrt(variance), loi normale centrée réduite, queue inférieure ; approximation ici, la table étant ajustée sur ces observations ; état variance_nulle (NA) quand R est certain
- `runs/p_exacte` :
  > P(R <= r), conditionnellement à (n+, n-) par séquence, signes indépendants de probabilité P(X_c > A_c), X_c de loi de Poisson de moyenne A_c : loi exacte pour des attendus connus d'avance (récurrence sur les cellules, convolution par séquence, arithmétique flottante) ; elle redonne la loi des ordres équiprobables quand ces probabilités sont égales ; approximation ici, la table étant ajustée sur ces observations : niveau non établi, inférieur au seuil dans les constats de simulation du projet ; peu puissante, et presque sans puissance quand l'ajustement est souple ; produite si la somme des n est au plus N_MAX_RUNS_EXACT

  Sous `lissee`, ajouter aux cinq lignes `runs` : « ; si n - somme des leviers retenus < 1 : non produit (état contraint_par_lissage) ».
- `wilcoxon/variance`, `wilcoxon/statistique`, `wilcoxon/p_asymptotique`, `wilcoxon/p_exacte`, si P6 (a) (non produites) :
  > non produite : la table est ajustée sur ces observations ; l'hypothèse de différences symétriques rejette une table juste quand des attendus sont très faibles, et le test ne rejette presque jamais sinon (constats de simulation du projet) ; état non_etabli_sous_lissage

  (ou `non_etabli_sous_positionnement`). `effectif`, `nuls`, `groupes_ex_aequo` et `w_plus` restent produits. Les deux mentions `validation_hypotheses_tests_*` et les hypothèses nulles du § 9.6 perdent alors leur membre sur Wilcoxon, et « les signes » y devient « les signes et Wilcoxon ».
- Les mêmes, si P6 (b) : ajouter en fin de texte de `p_asymptotique` et de `p_exacte` :
  > ; cette hypothèse est fausse quand des attendus sont très faibles : le test rejette alors une table juste bien plus souvent que le seuil (constat de simulation du projet)
- `khi2_pearson/p_asymptotique` : ajouter en fin de texte :
  > ; elle est trop petite quand des cellules ont très peu de décès attendus, où un décès interrompt l'exposition (constat de simulation du projet)

### 9.5 Suivi : `GRANDEURS_TESTS_SUIVI`

`khi2_pearson/statistique` et `khi2_pearson/esperance_h0` disparaissent ; quatorze lignes au lieu de treize.

| Ligne | Statut |
|---|---|
| `khi2_pearson/cellules` | inchangé |
| `khi2_pearson/groupes` | descriptif : nombre de groupes. Dans chaque modalité que la table distingue, les âges sont réunis, du plus élevé au plus bas, jusqu'à SEUIL décès attendus au moins par groupe ; seuil choisi sur des simulations du projet, sans source |
| `khi2_pearson/statistique_regroupee` | descriptif : somme sur les groupes de (observés − attendus)² / attendus |
| `khi2_pearson/esperance_regroupee_h0` | exact sous l'hypothèse testée, exposition tenue pour fixe : espérance de la statistique regroupée, égale au nombre de groupes ; sous le modèle de survie, approximation |
| `khi2_pearson/p_monte_carlo` | Monte-Carlo : proportion des réplications, observation comprise, dont la statistique regroupée est au moins aussi grande que celle observée ; sous l'hypothèse testée, exposition tenue pour fixe, p est inférieure ou égale à un seuil α dans une proportion α des cas au plus. Sous le modèle de survie, un décès interrompt l'exposition : cette proportion n'est qu'approchée, et le regroupement la ramène près de α (constat de simulation). Plus petite valeur possible : 1/(B + 1), B étant le nombre de réplications. Le test réagit aussi au niveau général : si le rapport global s'éloigne nettement de 1, une petite valeur de p ne dit rien de plus que lui |

### 9.6 Mentions du rapport (`R/rapport.R`)

**`tests_produite`**, texte entier :

> État produite. Les tests des signes, des suites et du X² portent sur la table que nomme suivi/parametres/table_testee, toutes années réunies ; leurs p viennent d'une simulation de Monte-Carlo sous l'hypothèse testée, qui tient l'exposition pour fixe. Le X² porte sur des âges regroupés, pour que chaque groupe ait assez de décès attendus : sans cela, aux âges où il ne reste que quelques têtes, un décès interrompt l'exposition et réduit le nombre attendu auquel il est comparé, ce qui rendrait la p trop souvent petite. Une grande valeur de p n'établit pas l'hypothèse testée. Les trois tests portent sur les mêmes décès et ne sont pas indépendants. Si chacun est lu au seuil α, la probabilité qu'un au moins donne une p inférieure ou égale à α peut dépasser α, sans dépasser 3 α, sous cette hypothèse. Les trois tests réagissent aussi au niveau général : si le rapport global s'éloigne nettement de 1, une petite valeur de p ne dit rien de plus que lui. L'outil ne propose aucun seuil.

**`validation_monte_carlo`** et **`validation_monte_carlo_positionnee`** : ajouter, avant « Erreur de Monte-Carlo e = » :

> Pour X² et G², la statistique est formée sur des cellules regroupées par âge dans chaque séquence, jusqu'à etapes/validation/parametres/seuil_attendus_regroupement décès attendus au moins (lignes statistique_regroupee) ; les signes, les suites et Wilcoxon restent jugés cellule par cellule. Le niveau est exact à exposition tenue pour fixe. Sous le modèle de survie, un décès interrompt l'exposition : le niveau est approché pour X² et G² ; la p de Wilcoxon, et plus faiblement celle des signes, sont trop souvent petites quand beaucoup de cellules ont très peu de décès attendus.

(sous une transition autre que le décès : « événements attendus », par `vt("pluriel")`.) Dans les mêmes textes, « Niveau exact : » devient « Niveau exact, exposition tenue pour fixe : », et « Niveau exact conditionnellement aux O_s » devient « Niveau exact conditionnellement aux O_s, exposition tenue pour fixe ».

**`validation_hypotheses_tests`** : « seules les p-valeurs de Monte-Carlo ont un niveau garanti sous H0 (i) » devient « seules les p-valeurs de Monte-Carlo ont un niveau garanti sous H0 (i), exposition tenue pour fixe ».

**`validation_hypotheses_tests_lissee`**, texte entier :

> Sous la relation « lissee », aucune p-valeur n'a de niveau établi, la table étant ajustée sur ces mêmes décès : ni les p-valeurs asymptotiques de X² et G², ni celles des suites, calculées comme si les attendus étaient connus d'avance, ni celles de Wilcoxon, calculées sous leur hypothèse propre (colonne statut). Aucune p-valeur n'est produite pour les signes : le nombre de signes positifs se lit à côté de son espérance. Aucune p-valeur de Monte-Carlo n'est produite.

**`validation_hypotheses_tests_positionnee_ajustee`**, texte entier :

> Sous la relation « positionnee » après un positionnement ajusté par maximum de vraisemblance, les p-valeurs de X² et G² sont asymptotiques (loi du khi-deux à n - p S degrés de liberté), leur niveau réel à exposition finie n'étant pas établi. Celles des suites, calculées comme si les attendus étaient connus d'avance, et celles de Wilcoxon, calculées sous leur hypothèse propre (colonne statut), n'ont pas de niveau établi, la table étant ajustée sur ces mêmes cellules. Aucune p-valeur n'est produite pour les signes : le nombre de signes positifs se lit à côté de son espérance. Aucune p-valeur de Monte-Carlo n'est produite.

**Hypothèses nulles** (`HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE`, `HYPOTHESE_VALIDATION_POSITIONNEE_AJUSTEE_PAR_ETAT_DE` et leurs copies `validation_h0_*`, tenues égales par un test) :
- `lissee` : « et les p des signes, des suites et de Wilcoxon sous leurs hypothèses propres, au statut d'approximation non établie » devient « et les p des suites (attendus tenus pour connus) et de Wilcoxon (hypothèse propre), au statut d'approximation non établie ; aucune p des signes ».
- `positionnee` ajustée : « signes, suites, Wilcoxon : sous leurs hypothèses propres, niveau non établi » devient « suites : attendus tenus pour connus, Wilcoxon : hypothèse propre, niveau non établi ; signes : aucune p ».

### 9.7 Statut `lignes_exclues` du suivi (#667, complément)
« un agrégat pour ses événements. » devient « un agrégat pour ses événements, sauf si leur nombre est illisible ou hors de la plage des entiers : la ligne est alors d'issue inconnue. »

## 10. Tests attendus du codeur

**Regroupement** (valeurs à la main)
- A = (6 ; 4 ; 8 ; 9 ; 3 ; 5 ; 7), une séquence, seuil 10 : groupes (3, 3, 3, 2, 2, 1, 1). Avec D = (8 ; 3 ; 9 ; 5 ; 4 ; 6 ; 8) : X²_r = 4/18 + 9/12 + 4/12 = 1,30555555555556 ; G²_r = 1,35236235734423.
- Égalité au seuil : (10 ; 4 ; 6) → (2, 1, 1).
- Jeu J1, A = (0,5 ; 2 ; 4 ; 3,5), total 10 : un seul groupe, X²_r = 0,4, G²_r = 0,37571736305491.
- Seconde séquence sous le seuil : (6 ; 6 ; 12 | 2 ; 3) → (2, 2, 1, 2, 2).
- Trois séquences sous le seuil, réunies : (3 ; 4 | 2 ; 3 | 1 ; 1 | 15) → (2, 2, 2, 2, 2, 2, 1).
- Tout sous le seuil : (1 ; 1 | 2 ; 2) → un groupe. Une cellule à 0,3 → un groupe.
- Propriétés sur des tirages : numéros contigus ; tout groupe ≥ seuil, sauf groupe unique ; ajouter des cellules non retenues ne change rien.

**Validation et suivi**
- p et erreurs de X² et G² refaites par le test sur le même flux de tirages, sous `independante` et `positionnee`.
- `esperance_regroupee_h0` sous `positionnee` : égale à G − S sans groupe commun à deux segments ; égale à la moyenne des réplications, à son erreur près, avec un groupe commun.
- `positionnee`, un groupe par segment : `NA`, `contraint_par_positionnement`, pour X² et G² ; signes, suites et Wilcoxon toujours produits.
- Toutes les autres lignes, dont X², G², leurs p asymptotiques, et les p de Monte-Carlo des signes, suites et Wilcoxon : `identical()` avant et après.
- Statistiques et p du suivi `identical()` à celles de `construire_table()` sur les mêmes agrégats (ADR 0015, point 7.5) : une seule implémentation.
- 66 lignes dans `statistiques` sous chaque relation, pondération comprise (R33 : `non_calcule_sous_ponderation`) ; 14 dans `tests`.
- Mutations à détecter : parcours par âge croissant ; `>` au lieu de `>=` ; reste laissé seul ; statistique regroupée sur l'observé seulement.

**Suites et signes après ajustement**
- A = (0,01 ; 0,01 ; 25 ; 25 ; 25 ; 25), D = (0 ; 0 ; 30 ; 20 ; 30 ; 20) : n+ = 2, R = 5, P(R ≤ 3) = 0,496511722487881, contre 0,4 avec la loi actuelle. Égalité avec l'énumération des 64 suites de signes.
- Probabilités égales : loi égale à `loi_runs()` à 1e-14.
- n+ = 0 et n+ = n : p = 1, `variance_nulle`.
- Attendus de 1e-100, et attendu nul en double : ni `NaN`, ni erreur.
- Signes : trois `NA` avec l'état de la relation ; `esperance_positifs_h0` produite, égale à la somme des P(X_c > A_c) ; `contraint_par_positionnement` et `contraint_par_lissage` l'emportent comme aujourd'hui.
- Sous `independante` et `positionnee` après `smr` : lois usuelles des signes et des suites inchangées.

**Niveau, dans la batterie** : le test actuel à 200 jeux du suivi garde sa borne (au plus 23 rejets). Ajouter un cas après `glm_reference` avec 30 cellules infimes : au plus 23 rejets des suites sur 200 jeux d'une table juste. Il échoue aujourd'hui (plus de 100 attendus).

**Autres** : statuts sans marque non remplacée, copies du rapport égales à leurs sources, expressions proscrites, `TOLERANCES` pour les clés nouvelles (`seuil_attendus_regroupement` exact ; valeurs de `statistiques` et de `tests` sous leurs classes actuelles), `graines_admises.csv`.

## 11. Ébauche du tableau avant / après

**Prototype** hors du dépôt, plans et entrées des références, même machine avant et après. Table finale, cellules, sous-groupes et séquences : `identical()` dans les dix-neuf références pour la première version du prototype ; dans les douze rejouées avec les lois retenues (R8 à R10, R15 à R18, R28, R29, R33, R37, R38). *Non vérifié sur la plateforme de référence.*

**#667, seuil 10** (entre parenthèses, seuil 5)

| Référence | Grandeur | Avant | Après | Écart | Explication |
|---|---|---|---|---|---|
| R8 | p M.-C. de X² | 0,854 | 0,497 (0,749) | −0,357 | 142 cellules, dont 60 sous 10 attendus, réunies en 97 groupes ; X²_r = 96,58 pour 97 attendu |
| R8 | p M.-C. de G² | 0,759 | 0,460 (0,735) | −0,299 | même regroupement ; G²_r = 98,63 |
| R9 | p M.-C. de X² | 0,846 | 0,467 (0,739) | −0,379 | 97 groupes ; X²_r = 97,13 |
| R9 | p M.-C. de G² | 0,758 | 0,433 (0,733) | −0,325 | G²_r = 99,10 |
| R10 | p M.-C. de X² | 0,835 | 0,465 (0,685) | −0,370 | 97 groupes ; X²_r = 95,47 pour 95 attendu (G − S) |
| R10 | p M.-C. de G² | 0,784 | 0,497 (0,730) | −0,287 | G²_r = 94,93 |
| R37 | p M.-C. de X² | 0,601 | 0,672 (0,474) | +0,071 | 142 cellules en 76 groupes ; X²_r = 69,69 |
| R38 | p M.-C. de X² | 0,452 | 0,763 (0,191) | +0,311 | 155 cellules en 79 groupes ; X²_r = 70,49 |
| les cinq | erreur de Monte-Carlo de ces p | — | recalculée | — | fonction de p |
| R37, R38 | `statistique`, `esperance_h0` de X² | 133,2 et 142 ; 155,7 et 155 | retirées | — | remplacées par les lignes regroupées |
| dix-sept références | quatre lignes, un paramètre | — | nouveaux | — | § 4.4 |

*Lecture* : une p change beaucoup parce que la statistique n'est plus la même, non parce que la table serait meilleure ou moins bonne. Aucune de ces p ne passe sous 0,05, à l'un ou l'autre seuil.

**#650**

| Référence | Signes, p exacte | Espérance des positifs (observés) | Suites, p exacte | Suites, espérance | Suites, variance | Suites, p asympt. |
|---|---|---|---|---|---|---|
| R28 | 0,1105 → `NA` | 67,05 (61) | 0,0718 → 0,0746 | 70,90 → 70,79 | 32,95 → 32,91 | 0,0605 → 0,0628 |
| R29 | 0,4502 → `NA` | 66,24 (66) | 0,5051 → 0,5573 | 72,42 → 71,65 | 34,42 → 34,46 | 0,4713 → 0,5237 |
| R15, R18 | 0,9332 → `NA` | 66,83 (70) | 0,2241 → 0,2607 | 72,99 → 72,30 | 34,98 → 35,06 | 0,1996 → 0,2340 |
| R16 | 0,2752 → `NA` | 65,69 (64) | 0,1606 → 0,2057 | 72,31 → 71,32 | 34,31 → 34,41 | 0,1407 → 0,1823 |
| R17 | 0,2752 → `NA` | 65,19 (64) | 0,1628 → 0,2180 | 72,25 → 71,07 | 34,25 → 34,44 | 0,1426 → 0,1937 |

- *Explication* : signes, aucune p rendue après ajustement ; suites, probabilité propre à chaque cellule. Les attendus étant rarement infimes dans ces jeux, les p bougent peu.
- R19, R20, R21, R25, R26, R35 et R36 portent le même lissage que R15, et avaient les mêmes valeurs que R15 avant et avec la première version du prototype. *Hypothèse* : elles auront celles de R15.
- Si Wilcoxon est traité comme les signes : ses quatre grandeurs passent à `NA` dans les mêmes treize références.

## 12. Source du seuil

**Non retrouvée.**
- *Lu* : `stats::chisq.test()` de R 4.3.3 avertit quand un attendu est inférieur à 5 (`if (any(E < 5) && is.finite(PARAMETER)) warning("Chi-squared approximation may be incorrect")`). C'est l'usage d'un logiciel ; E2.20 dit qu'il ne justifie rien. Il porte en outre sur la loi du khi-deux, non sur une p de Monte-Carlo.
- *Lu, sans résultat* : la note II1291-12 v1.7 de `docs/sources/` ne contient aucune règle de regroupement (recherche par mots).
- *Non lus* : la note II1291-14 et les articles de Cochran (1954), de Forfar, McCutcheon et Wilkie (1988) et de Renshaw (1991). Les hôtes essayés sont hors du réseau autorisé de la session. Un moteur de recherche résume Renshaw (1991) ainsi : les données sont regroupées, au besoin, pour que les décès attendus d'âges voisins dépassent « 5, say ». C'est une **piste, non une source** : texte non ouvert.
- **Même retrouvée, une telle règle ne fonderait pas notre choix.** Elle vise la validité de la loi du khi-deux. Ici, la p vient de réplications ; le regroupement corrige l'exposition interrompue par le décès. Notre appui est un constat de simulation, et les statuts le disent.
- *Pour lire ces sources* : autoriser `www.ressources-actuarielles.net` ou `100-datascience.institutdesactuaires.com` (note II1291-14), ou déposer l'article de Renshaw sous `docs/sources/`.

> *Annotation de la session principale (IA), 01/01/2027, après la remise ; le texte ci-dessus n'est pas réécrit.* `www.ressources-actuarielles.net` répond depuis la session. La note II1291-14 v1.4 a été téléchargée (`…/$FILE/II1291-14_v1.4.pdf`, HTTP 200, SHA-256 `1c653faf3f13e0d626cb7e7929eb46974cf773ccf65a12c7630b6bf51baba301`, identique au relevé du 05/11/2026) et lue dans sa couche texte : le χ² y est un indicateur de qualité d'ajustement (p. 4/29, « On privilégiera le modèle ayant la valeur du χ2 la plus faible »), calculé par âge et année, sans p-valeur, sans regroupement ni seuil sur les attendus (recherche par mots : « regroup », « agrég », « au moins », « cinq »). Le statut « non retrouvée » est donc maintenu. Cochran, Forfar et al. et Renshaw restent non lus.

## 13. Limites et points non vérifiés
- Une seule loi de mortalité, deux portefeuilles, deux années, au plus six segments. Un contrat par tête, temps continu. Le regroupement n'a pas été éprouvé sur des montants, des agrégats sans année ni plusieurs contrats par tête.
- Passages repris après une interruption de la session : le programme repart du dernier lot écrit, avec la graine du lot suivant ; aucun jeu n'est perdu ni compté deux fois. Le passage « 6 segments, `independante` » est le seul concerné.
- Graines : une par lot. Deux lots du passage « ordinaire, 511, table vraie » partagent leur graine avec deux lots du passage « alterné » ; les populations et les forces y diffèrent ; effet supposé négligeable (*hypothèse*).
- Le niveau à 2 000 décès et plus repose sur 3 000 à 5 000 jeux.
- Prototype : code d'essai, sans contrôle d'entrée ni statuts définitifs ; il n'est pas à recopier.
- La branche a avancé pendant la mesure (M1325 à M1330) : aucun fichier de `R/` ni de `tests/` n'a changé (`git diff --stat`).

## 14. Scripts
Dossier `/tmp/claude-0/s/853369257971/scratchpad/actuary_b79_spec/` : `CRITERES.md` (critères datés), `surv.R`, `tests667.R`, `tests667b.R`, `passe667b.R`, `passe667d.R` (#667), `comp667.R` (150 et 2 000 décès), `tests650.R`, `passe650.R` (#650), `homog.R`, `recoupe.R` (recoupement par le moteur), `patch.py` (prototype), `limites.R`, `exemples.R` (cas à la main), `refs.R`, `comparer.R` (avant / après), sorties dans `out/`. Graines employées : 22 850 000 à 22 889 001.

## 15. Décisions à soumettre au mainteneur (étape P)

**P1. Comment corriger le test du X² ?** Il signale trop souvent un écart quand la table est juste, à cause des âges où il ne reste que quelques têtes.
- **(a), recommandé** : réunir ces âges en groupes ayant assez de décès attendus. Fausses alertes ramenées à environ 5 %, contre 5 à 60 % aujourd'hui selon le portefeuille et le découpage. Le G² est corrigé en même temps.
- (b) Un autre test, sans regroupement ni seuil. Fausses alertes aussi à 5 %, mais il manque plus d'écarts réels (42 % détectés en moyenne, contre 50 %) et il remplace le X², que tout actuaire connaît.
- (c) Garder le calcul et écrire la limite.

**P2. Quel seuil de regroupement ?** Cela rouvre M360 : je n'ai pu lire aucune source, et le seuil se fonde sur nos simulations. Les textes le diront.
- **(a), recommandé : 10 décès attendus.** Même taux de fausses alertes que 5, un peu plus d'écarts détectés (52,8 contre 52,2 %), et seul à respecter le critère de puissance de #667.
- (b) 5 : valeur au-dessous de laquelle R avertit pour le test du khi-deux, groupes plus fins sur un petit portefeuille ; manque ce critère de 2 points chez les rentiers.

**P3. Montrer la statistique regroupée ?**
- **(a), recommandé** : oui, quatre lignes de plus dans la validation, et trois à la place de deux dans le suivi. Chaque p renvoie à un chiffre visible. Une référence de plus à régénérer (R33), si P5 (a) est retenu ; douze sinon.
- (b) Non : la p changerait à côté d'un X² auquel elle ne correspond plus.

**P4. Après un lissage ou un positionnement ajusté, que faire du test des signes ?** Il donne 100 % de fausses alertes quand beaucoup d'âges n'ont presque pas de décès ; corrigé, il ne détecte rien.
- **(a), recommandé** : ne plus donner de p ; donner le nombre de signes positifs et le nombre attendu.
- (b) Donner une p corrigée, qui ne signale jamais rien, avec cet avertissement.

**P5. Le test des suites, et l'extension au lissage ?** Même défaut : 57 à 65 % de fausses alertes. Corrigé : 3 % au plus, sans perte de puissance ailleurs.
- **(a), recommandé** : corriger pour les trois relations ajustées, lissage compris. Onze références de plus, aucune table finale modifiée.
- (b) Corriger pour `brass` et `glm_reference` seulement, comme l'issue le demande ; le défaut reste sous le lissage, la méthode la plus courante.

**P6. Le test de Wilcoxon ?**
- **(a), recommandé** : sous `independante` et `positionnee` après `smr`, garder et écrire la limite (jusqu'à 21 % de fausses alertes), car le regrouper lui ôterait trop de puissance ; après ajustement, ne plus donner de p, comme pour les signes (74 à 80 % de fausses alertes avec des âges presque sans décès, aucune détection sinon).
- (b) Écrire la limite partout, sans rien retirer.

**P7. Créer deux issues, hors de cette branche ?** L'homogénéité (10 à 12 % de fausses alertes aux grands âges, quand des segments sont petits), et la p asymptotique du X² après ajustement (14 à 16 % chez les rentiers).
- **(a), recommandé** : oui, les deux. Les limites sont écrites en attendant pour la seconde, dans des textes déjà modifiés ici.
- (b) Traiter la seconde dans B79 : une seule régénération, mais une étude de plus avant le code.

**P8. Les chiffres simulés de la documentation (M1318) ?**
- **(a), recommandé** : suivre le § 8 : refaire ceux du X², retirer ceux qui portent sur l'ancienne statistique, et étendre l'exception à E3.4 au tableau des signes et des suites après ajustement.
- (b) La même chose, sans tableau nouveau pour #650 : la documentation dirait la limite sans chiffre.

## 16. Compléments du 01/01/2027 (A1 à A4)

> *Rédigé par l'agent actuary-approfondi (IA), avant tout code, après l'accord du mainteneur sur P1 à P8 (M1331 à M1338). Les textes ci-dessous remplacent ceux du § 9 qu'ils nomment. `SEUIL` vaut 10 ; `{…}` renvoie aux phrases du § 9.1, ainsi corrigées.*

### 16.1 Regroupement : textes corrigés (A1)

Le défaut signalé est réel : les textes du § 9 oubliaient les séquences réunies entières et le groupe unique sous le seuil (§ 4.2, étapes 4 et 5).

**`PHRASES_ATTENDUS_FAIBLES$regroupement`** :
> cellules retenues réunies, dans chaque séquence, de l'âge le plus élevé au plus bas, jusqu'à SEUIL attendus au moins par groupe (etapes/validation/parametres/seuil_attendus_regroupement) ; les séquences dont le total est inférieur sont réunies entières ; un reste rejoint un groupe déjà formé ; un seul groupe, sous ce seuil, si le total général lui est inférieur ; seuil choisi sur des constats de simulation du projet, sans source

Les lignes `groupes` et `statistique_regroupee` des § 9.2 et 9.3 la reprennent par `{regroupement}` : rien d'autre n'y change.

**Suivi, `khi2_pearson/groupes`** (§ 9.5) :
> descriptif : nombre de groupes. Dans chaque modalité que la table distingue, les âges sont réunis, du plus élevé au plus bas, jusqu'à SEUIL décès attendus au moins par groupe. Les modalités qui n'en ont pas autant sont réunies entières ; un reste rejoint un groupe déjà formé. Si le total n'atteint pas SEUIL, il n'y a qu'un groupe. Seuil choisi sur des simulations du projet, sans source

**`tests_produite`** (§ 9.6) : même défaut. La phrase « Le X² porte sur des âges regroupés… trop souvent petite. » devient :
> Le X² porte sur des âges regroupés, et au besoin sur des modalités entières réunies, pour que chaque groupe ait au moins le nombre de décès attendus que donne suivi/parametres/seuil_attendus_regroupement ; si le total ne l'atteint pas, il n'y a qu'un groupe, et le X² ne dit rien de plus que le rapport global. Sans ce regroupement, aux âges où il ne reste que quelques têtes, un décès interrompt l'exposition et réduit le nombre attendu auquel il est comparé, ce qui rendrait la p trop souvent petite.

**`validation_monte_carlo`** : même défaut. Le passage ajouté devient :
> Pour X² et G², la statistique est formée sur des cellules regroupées (lignes statistique_regroupee) : dans chaque séquence, de l'âge le plus élevé au plus bas, jusqu'à etapes/validation/parametres/seuil_attendus_regroupement attendus au moins par groupe ; les séquences dont le total est inférieur sont réunies entières ; si le total général est inférieur, il n'y a qu'un groupe, et ces deux tests ne disent rien de plus que le SMR global. Les signes, les suites et Wilcoxon restent jugés cellule par cellule. Le niveau est exact à exposition tenue pour fixe. Sous le modèle de survie, un événement interrompt l'exposition : le niveau est approché pour X² et G² ; la p de Wilcoxon, et plus faiblement celle des signes, sont trop souvent petites quand beaucoup de cellules ont des attendus très faibles.

**`validation_monte_carlo_positionnee`** : le même passage, où « si le total général est inférieur, il n'y a qu'un groupe, et ces deux tests ne disent rien de plus que le SMR global » devient :
> si chaque segment tient dans un seul groupe, ces deux p ne sont pas produites (état contraint_par_positionnement)

**Vocabulaire, même occasion.** Les phrases de `PHRASES_ATTENDUS_FAIBLES` et les ajouts des § 9.2 à 9.4 servent aussi une transition du contrat (rachat), où « décès » est faux. Écrire partout, dans ces textes de la validation :

| Au lieu de | Écrire |
|---|---|
| « un décès interrompt l'exposition » | « un événement interrompt l'exposition » |
| « très peu de décès attendus » | « des attendus A_c très faibles » |
| « D_g et A_g sommes des décès et des attendus du groupe » | « D_g et A_g sommes des D_c et des A_c du groupe » |

Les textes du suivi gardent « décès » : il ne suit que la transition vivant → décédé *(hypothèse, d'après ses textes actuels)*.

### 16.2 Sous `smr`, un seul groupe par segment (A2)

**La proposition de l'ADR 0015, (c), convient.** D_g = A_g dans chaque groupe : les deux statistiques regroupées valent 0, leur espérance aussi, quels que soient les décès [E]. Une espérance de 0 serait exacte, mais ferait croire à un test ; `NA` suit la règle déjà appliquée à `variance_h0`.

| Ligne | Un seul groupe par segment, n > S | n = S |
|---|---|---|
| `khi2_pearson/groupes` | produite | produite |
| `khi2_pearson/statistique_regroupee`, `deviance/statistique_regroupee` | produites, 0 à l'arrondi près | idem |
| `khi2_pearson/esperance_regroupee_h0` | `NA`, `contraint_par_positionnement` | idem |
| p de Monte-Carlo de X² et de G², et leurs erreurs | `NA`, `contraint_par_positionnement` | idem |
| signes, suites, Wilcoxon | **produits** | `NA`, `contraint_par_positionnement` (règle actuelle) |
| X² et G² par cellule, `variance_h0`, p asymptotiques | inchangés | inchangés |

La condition se juge segment par segment : toutes ses cellules retenues dans le même groupe. Elle reste vraie quand un groupe réunit plusieurs segments entiers.

*Mesuré* : mon prototype est faux sur ces cas, à ne pas suivre. À n = S, il rend les quatre lignes sous `aucune_cellule_retenue`, car le regroupement n'y est calculé que s'il y a tirage. Avec trois segments réunis en un groupe, il rend p = 1. Regrouper avant ce branchement ; trois cas à tester : un groupe par segment, n = S, plusieurs segments dans un groupe.

**`khi2_pearson/esperance_regroupee_h0`** (§ 9.3), texte entier :
> exact sous H0 (i) conditionnellement aux O_s, E^c tenue pour fixe, quel que soit theta : somme sur les groupes de Var(D_g | O_s) / A_g, égale à G - S quand aucun groupe ne réunit deux segments ; {survie} ; non produite si chaque segment tient dans un seul groupe, n = S compris : D_g = A_g par construction, statistiques regroupées nulles (état contraint_par_positionnement) ; indep("valeur_h0")

**`khi2_pearson/statistique_regroupee`, `deviance/statistique_regroupee`** sous `smr` : ajouter en fin de texte
> ; nulle par construction, à l'arrondi près, si chaque segment tient dans un seul groupe

Dans les statuts de p_monte_carlo (§ 9.3), « si chaque segment ne forme qu'un groupe » devient « si chaque segment tient dans un seul groupe ». `groupes` : texte du § 9.2.

### 16.3 Relations ajustées, version P6 (a) : quatre textes entiers (A3)

`vt("pluriel")` et `vocabulaire_transition("pluriel", …)` rendent « décès » ou « événements de la transition ».

**`validation_hypotheses_tests_lissee`** :
> Sous la relation « lissee », aucune p-valeur n'a de niveau établi, la table étant ajustée sur ces mêmes {vt("pluriel")} : ni les p-valeurs asymptotiques de X² et G², ni celles des suites, calculées comme si les attendus étaient connus d'avance (colonne statut). Aucune p-valeur n'est produite pour les signes ni pour Wilcoxon ; le nombre de signes positifs se lit à côté de son espérance. Aucune p-valeur de Monte-Carlo n'est produite.

**`validation_hypotheses_tests_positionnee_ajustee`** :
> Sous la relation « positionnee » après un positionnement ajusté par maximum de vraisemblance, les p-valeurs de X² et G² sont asymptotiques (loi du khi-deux à n - p S degrés de liberté), leur niveau réel à exposition finie n'étant pas établi. Celles des suites, calculées comme si les attendus étaient connus d'avance (colonne statut), n'ont pas de niveau établi, la table étant ajustée sur ces mêmes cellules. Aucune p-valeur n'est produite pour les signes ni pour Wilcoxon ; le nombre de signes positifs se lit à côté de son espérance. Aucune p-valeur de Monte-Carlo n'est produite.

**`HYPOTHESE_VALIDATION_LISSEE_PAR_ETAT_DE`**, et sa copie `validation_h0_lissee` :
> Aucune loi exacte sous hypothèse nulle : A_c = E^c_c mu_c, mu_c = -ln(1 - g_c), g_c taux de la table lissée de cette construction, ajustée sur ces {pluriel} (nu_s degrés de liberté effectifs par segment) ; seules sont produites les p asymptotiques de X2 et G2 à n - somme des leviers des cellules retenues degrés de liberté (= n - somme des nu_s en arithmétique exacte, quand toute cellule pondérée par le lissage est retenue) et les p des suites, attendus tenus pour connus d'avance, au statut d'approximation non établie ; aucune p des signes ni de Wilcoxon ; aucune p n'est produite si n - somme des leviers des cellules retenues < 1 (état contraint_par_lissage) ; unités d'observation indépendantes ; cellule [x, x+1) de la convention dernier_anniversaire.

(Le « 1 » reste collé depuis `DDL_MIN_TESTS_LISSAGE` dans la constante.)

**`HYPOTHESE_VALIDATION_POSITIONNEE_AJUSTEE_PAR_ETAT_DE`** ; sa copie `validation_h0_positionnee_ajustee` est la même sans `{parenthese}`, c'est-à-dire sans `parenthese_unite_validation(etat_de)` :
> H0 : D_c ~ Poisson(E^c_c mu_c) indépendants, mu_c de la forme du positionnement (etapes/positionnement/parametres/methode), p paramètres inconnus par segment (etapes/positionnement/parametres/parametres_estimes) estimés par maximum de vraisemblance sur ces mêmes cellules ; A_c = E^c_c mu^_c (colonne taux_positionne de etapes/positionnement/resultat/cellules) ; aucune loi exacte ; X2 et G2 : loi du khi-deux à n - p S degrés de liberté, asymptotique ; suites : attendus tenus pour connus d'avance, niveau non établi ; signes et Wilcoxon : aucune p ; unités d'observation indépendantes {parenthese} ; cellule [x, x+1) de la convention dernier_anniversaire.

### 16.4 p asymptotiques de X² et de G² après ajustement (A4)

**Le G² n'a pas le même défaut : il faut deux textes.** Aucune mesure nouvelle : les passages du § 5 portaient déjà le G².

| Rejets à 5 %, en % [S] | X² | G² |
|---|---|---|
| Table juste, sans cellule infime (GLM, Brass, lissage de Poisson) | 5,3 à 5,4 | 5,6 à 5,9 |
| Table juste, 30 cellules infimes sur 70 | **11,3 à 16,4** | **0,0** |
| Écarts alternés, sans cellule infime | 70 à 84 | 72 à 85 |
| Écarts alternés, 30 cellules infimes | 13 à 20 | **3 à 9** |
| Table juste, rentiers, 500 décès | **14,8 à 15,7** | 8,0 à 8,3 |
| Table juste, lissage quadratique : sans infime / rentiers | 2,7 / 10,1 | 3,2 / 5,7 |

10 000 jeux sous table juste, 4 000 sinon ; erreur : 0,4 point au plus sous table juste, 0,8 sinon. Lissage de Poisson à λ déclaré.

- **Cellules infimes** : la p du G² est trop *grande*. Chacune compte pour un degré de liberté sans presque rien ajouter ; le test ne signale plus rien. C'est l'inverse du X².
- **Rentiers** : la p du G² est trop souvent petite, comme celle du X², mais bien moins.

**Correction de mon texte du § 9.4.** Il donnait l'exposition interrompue pour cause unique. Or, dans le scénario à cellules infimes, l'exposition est fixe, et le X² rejette quand même trop : un seul événement y suffit à donner un terme énorme. Les textes ci-dessous n'affirment plus de cause.

Ajouts en fin de statut, sous `lissee` et sous `positionnee` après `brass` ou `glm_reference` :

- `khi2_pearson/p_asymptotique` :
  > ; constats de simulation du projet : quand des attendus A_c sont très faibles, cette p est souvent trop petite pour une table juste, et le test voit mal une table fausse
- `deviance/p_asymptotique` :
  > ; constats de simulation du projet : quand beaucoup d'attendus A_c sont très faibles, cette p est trop grande et le test ne signale presque plus rien, que la table soit juste ou fausse ; quand les cellules les plus âgées ne comptent que quelques unités d'observation, elle est un peu trop souvent petite pour une table juste

**Test à modifier** (`tests/unitaires/test_validation_lissee.R:141`) : comparer les deux statuts **une fois ces ajouts retirés** : le corps commun reste identique, et le test garde son objet. `startsWith()`, `endsWith()` et `grepl()` portent sur ce corps. Ajouter : chaque statut finit par son ajout, et les deux diffèrent. Même contrôle pour `brass` et `glm_reference`.

**#671** : son titre et son texte ne visent que le X². Complément proposé, sur accord du mainteneur : le G² a un autre défaut (tableau ci-dessus), que le regroupement peut corriger aussi *(non mesuré après ajustement)*.

### 16.5 Effondrement intérieur du lissage (#408, ADR 0017, (vii))

Je ne vois pas d'erreur de fond dans l'annotation : les rejets perdus frappaient aussi une table juste, et ne désignaient pas la cause. Il faut toutefois le dire au lecteur, non dans un statut (aucune grandeur n'est en cause) mais dans la mention `validation_hypotheses_tests_lissee`, affichée sous toute table lissée, en y ajoutant à la fin :

> Ces tests peuvent ne rien signaler quand le lissage donne des taux presque nuls entre deux âges à {vt("pluriel")} : lire aussi les colonnes qx et borne_sup_credibilite de la table lissée.

### 16.6 Statuts et preuves
- **Vérifié** : textes et test actuels lus à `11c2e58` ; taux du § 16.4 relus dans les sorties du § 5 ; cas du § 16.2 exécutés sur le prototype (`a2.R`).
- **Rapporté** : valeurs de l'ADR 0017, (c), non refaites.
- **Graines** : plage 22 890 000 à 22 894 999, une seule employée (22 890 001), pour les cas du § 16.2.

## 17. Annotation du 01/01/2027 : corrections de texte T1 à T5, après lecture du code de #667

> *Consignée par la session principale (IA) d'après l'avis d'un second agent `actuary-approfondi`, qui n'a pas rédigé cette spécification (validation avant le visa V1). Les textes ci-dessous remplacent ceux des § 9 et 16 qu'ils nomment ; le reste n'est pas réécrit.*

**Avis** : favorable, aucune valeur à corriger. Chaque écart du § 11 est retrouvé et expliqué. Niveau du code livré (et non du prototype), table vraie, seuil de 5 % : X² regroupé, 4,63 à 5,26 % ; G² regroupé, 4,32 à 5,34 % ; douze configurations de 4 000 à 30 000 jeux, graines 22 895 100 à 22 898 010 [S]. Une configuration (cumul ordinaire) a été prolongée : 5,67 ± 0,23 % sur 10 000 jeux, puis 4,69 ± 0,15 % sur 20 000 autres ; 5,02 ± 0,13 % en tout.

- **T1, `khi2_pearson/statistique`** (§ 9.2), sous toutes les relations. L'exposition interrompue n'est pas la seule cause d'un grand terme : la division par A_c suffit.
  > descriptif : X2 = somme sur C+ de (D - A)^2 / A, cellule par cellule ; un seul événement dans une cellule d'attendu A_c très faible peut en faire l'essentiel
- **T2, `khi2_pearson/esperance_regroupee_h0`** (§ 9.2, 9.3 et 16.2). `{survie}` parle de niveau, ce qu'une espérance n'a pas. Élément nouveau `survie_esperance`, qui le remplace dans ces deux statuts :
  > approximation sous le modèle de survie, où un événement interrompt l'exposition et réduit l'attendu auquel il est comparé
- **T3, limites de `signes/p_monte_carlo` et `wilcoxon/p_monte_carlo`** : sous `independante`, placées avant la mention d'indépendance, qui reste en fin de ligne. Sous `smr`, rien à déplacer.
- **T4, mot « seuil »**, ambigu avec les 10 attendus par groupe. `survie` : « le ramène près de alpha ». Limite des signes : « son niveau dépasse un peu alpha ».
- **T5, mention `tests_produite`** : après « … ce qui rendrait la p trop souvent petite. », ajouter :
  > Même ainsi, la p du X² n'est qu'approchée, un décès interrompant toujours l'exposition (colonne statut).

**Ajout au § 4.2, après l'audit de #667 (constat C1).**
> Le seuil est atteint dès que le cumul est au moins égal à seuil × (1 − 1e-10) (`TOLERANCE_SEUIL_REGROUPEMENT`), aux étapes 1 et 4. Sous `positionnee` après `smr`, les attendus d'un segment totalisent O_s, entier : sans cette tolérance, un total de 10 tomberait d'un côté ou de l'autre du seuil selon l'arrondi.

Aucun groupe de R8, R9, R10, R37 et R38 ne change (écart minimal au seuil : 0,028), ni aucun texte rendu. Le niveau n'était pas en cause, les deux regroupements ne dépendant que des A_c ; la reproductibilité l'était.

**Précision au § 11** : pour R8 à R10, 62 cellules sont réunies en 17 groupes et 80 restent seules, soit 97 groupes ; 60 cellules sont sous 10 attendus.

**À dire dans la documentation (étape (4))** : sous `smr`, un petit portefeuille n'a souvent ni p de X² ni p de G² (17 décès et deux segments : 5 987 jeux sur 6 000 [S]).

## 18. Annotation du 01/01/2027 : validation de #650 avant le visa V2

> *Consignée par la session principale (IA) d'après l'avis de l'agent `actuary-approfondi`. Les textes ci-dessous remplacent ceux des § 9.4, 16.3 et 16.5 qu'ils nomment ; le reste n'est pas réécrit.*

**Avis** : favorable, aucune valeur à corriger. Les 36 constructions et les deux suivis ont été rejoués avant et après : treize références changent, sur les treize mêmes lignes de `statistiques` et sur `hypothese_nulle` ; les autres sont identiques. Un recalcul indépendant redonne les valeurs nouvelles à 3e-15 près. L'hypothèse du § 11 est confirmée : R18 à R21, R25, R26, R35 et R36 ont les valeurs de R15.

**Niveau du code livré** [S], table juste, seuil de 5 %, p exacte des suites. Neuf couples ajustement × scénario, 10 000 jeux chacun : 2,0 à 3,0 % (maximum 3,04 ± 0,17 %, `brass` sans cellule infime). Ce maximum remplace les « 2,8 % au plus » du § 5.2 ; l'écart tient à l'erreur de Monte-Carlo. Deux segments de 71 âges : 0,4 % sous `wh_quadratique` (43 % des jeux écartés), 0,6 % sous `wh_poisson`, 1,5 % avec λ choisi par la LAML. Six petits segments : 0,4 %. La p reste inférieure à alpha à 1, 5, 10 et 20 %. Graines 22 935 011 à 22 935 032 et 22 935 101 à 22 935 107.

**Puissance** [S]. Blocs de cinq ans, × 1,15 et ÷ 1,15 : 8,5 à 13,5 % sur une série ; 4 à 5 % sur deux segments lissés à environ six degrés de liberté chacun. Les 24 à 37 % du § 5 valent pour × 1,2 et ÷ 1,2. × 1,5 dès 80 ans : 11 % sous `glm_reference` comme sous `wh_poisson`.

**Niveau et pente.** Un écart de niveau ou de pente (log-linéaire en l'âge) à la référence est absorbé par l'ajustement, exactement sous `glm_reference` et à moins de 1 % près sous `brass` dans le cas mesuré ; un lissage de Poisson d'ordre 2 ou plus ne le pénalise pas. La table ajustée n'en est pas moins juste : les taux de 2 % du § 5 sur ces écarts sont des niveaux, non une puissance manquante. Les suites ne jugent que la forme qui reste après l'ajustement.

**Ajouts du codeur, acceptés.** (a) Les moments de la loi des suites sont pris autour de la valeur la plus probable : même quantité, sans la perte d'arrondi qui donnait une variance fausse ou nulle quand R est presque certain. (b) Un attendu nul en double qui porte un événement est une erreur de programmation : ce cas ne peut pas sortir d'un ajustement convergé, dont la déviance serait infinie.

**Portée de `N_MAX_RUNS_EXACT` après ajustement** (constat de l'audit). Cette borne ne porte que sur la convolution des séquences, donc sur `runs/p_exacte`. Les lois par séquence sont calculées dans tous les cas, car l'espérance, la variance et la p asymptotique en dépendent. Leur coût est borné par séquence : 130 cellules au plus, de 0 à 129 ans, une donnée d'âge supérieur ou égal à `AGE_ABERRANT` étant écartée. Il croît ensuite en proportion du nombre de séquences : 0,7 s pour 77 séquences de 130 cellules, 4,2 s pour 500 (mesure du 01/01/2027, R 4.3.3, un cœur, hors plateforme de référence). Aucune borne supplémentaire n'est posée.

**Corrections de texte**
- **T6, `runs/p_exacte`** (§ 9.4), suite de T4 : « niveau non établi, inférieur à alpha dans les constats de simulation du projet ».
- **T7, `validation_hypotheses_tests_lissee`** (§ 16.3 et 16.5) : `borne_sup_credibilite` n'existe que sous `wh_poisson`. La fin devient :
  > Ces tests peuvent ne rien signaler quand le lissage donne des taux presque nuls entre deux âges à {vt("pluriel")} : lire aussi la colonne qx de la table lissée et, sous la méthode wh_poisson, sa colonne borne_sup_credibilite.
- **T8, `validation_positionnee_ajustee`**, que les § 9 et 16 avaient oubliée : « aucune espérance ni variance sous H0, aucun intervalle de fluctuation n'est produit ; si le ddl vaut 0, aucune p n'est produite (contraint_par_positionnement). » devient :
  > et ni la variance de X² sous H0 ni aucun intervalle de fluctuation n'est produit. Les seuls moments produits, l'espérance du nombre de signes positifs et l'espérance et la variance du nombre de suites, sont calculés comme si les attendus étaient connus d'avance (colonne statut). Si le ddl vaut 0, aucune p n'est produite (contraint_par_positionnement).
- **T9, réserve du ddl contraint** (§ 9.4), constat de l'audit. Quand le ddl est contraint, l'état `contraint_par_*` l'emporte, et les statuts ne l'annonçaient pas partout. Ajouts en fin de texte :
  - `lissee`, `signes/statistique`, `p_asymptotique`, `p_exacte` et `wilcoxon/variance`, `statistique`, `p_asymptotique`, `p_exacte` :
    > ; si n - somme des leviers retenus < 1 : état contraint_par_lissage
  - `positionnee` après `brass` ou `glm_reference`, les mêmes sept lignes :
    > ; si n - p S = 0 : état contraint_par_positionnement
  - `positionnee` après `brass` ou `glm_reference`, les cinq lignes `runs/esperance`, `variance`, `statistique`, `p_asymptotique`, `p_exacte` :
    > ; si n - p S = 0 : non produit (état contraint_par_positionnement)

  Les cinq lignes `runs` sous `lissee` portent déjà la leur. `signes/esperance_positifs_h0` n'est pas concernée : elle reste produite.

**À dire dans la documentation (étape (4))** : le tableau de niveau et de puissance ; l'absorption du niveau et de la pente ; la loi entière, c'est-à-dire que la probabilité d'un signe positif est prise sachant que le résidu n'est pas nul, ce qui ne joue que pour un attendu entier ; à ddl nul, l'espérance des signes positifs reste affichée à côté de zéro positif, tous les résidus étant nuls.

## 19. Annotation du 01/01/2027 : compléments à la règle de lecture du § 8, avant tout passage

> *Consignée par la session principale (IA) d'après l'avis de l'agent `actuary-approfondi`.*

- **Critère de #650**, que le § 8 omettait : p exacte des suites, loi retenue, au plus 5 % + 2 erreurs types (5,44 % à 10 000 jeux) dans chaque cas de table juste ; aucune p des signes. C'est le critère du § 1, avec l'erreur de Monte-Carlo fixée avant les mesures du § 5. La p asymptotique est imprimée sans critère.
- **X² des cas `vraie` et `sexe`** : au-dessus de 6 %, « ECART », même dans la bande.
- **LAML** : 10 000 jeux, comme le dit le § 8 ; les 1 000 du § 5 tenaient au temps de calcul.
- **« Un au moins des trois tests »** : 10 000 premiers jeux des deux cas à 150 décès.
- **Écarts alternés** : × 1,2 et ÷ 1,2. Les taux du § 18, à × 1,15, ne vont pas dans la documentation.
- **Arrêt** : il porte sur le script en cause. Les autres peuvent aller à leur terme ; aucun chiffre de l'étape n'entre dans la documentation avant l'avis d'`actuary`.
- **Concordance** : un « A CONSIGNER » n'écarte aucun chiffre ; la documentation porte celui du passage.
- **Manquement fortuit d'un critère bloquant** : le plus probable est l'écart de puissance sous `rentiers`, environ 5 % (mesure : −0,54 point, erreur type 0,62, pour −2 admis). Le critère n'est pas modifié.
